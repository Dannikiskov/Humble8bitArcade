local _, AIO = ...
local CT = AIO:RegisterModule("CombatText")

CT.Presets = {
    CrispPop = {
        label = "Crisp Vertical Pop",
        worldTextScale = 1.38,
        rampDuration = 0.25,
        gravity = 0.45,
        floatMode = 1,
        directionalScale = 0.0,
    },
    ArcadeFountain = {
        label = "Arcade Fountain",
        worldTextScale = 1.55,
        rampDuration = 0.35,
        gravity = 0.85,
        floatMode = 3,
        directionalScale = 1.2,
    },
    SubtleClean = {
        label = "Subtle Clean",
        worldTextScale = 1.12,
        rampDuration = 0.22,
        gravity = 0.35,
        floatMode = 1,
        directionalScale = 0.0,
    },
    Classic = {
        label = "Blizzard Classic",
        worldTextScale = 1.00,
        rampDuration = 0.30,
        gravity = 0.50,
        floatMode = 1,
        directionalScale = 1.0,
    },
}

local bannerFrame
local feedFrame
local activeFloaters = {}
local floaterPool = {}
local lastXP = nil
local lastLowHealthAlert = 0
local lastLowManaAlert = 0

-------------------------------------------------------------------------------
-- 8-BIT ARCADE DAMAGE RACE MINIGAME (Left = DMG ON ME | Right = DMG ON THEM)
-------------------------------------------------------------------------------
local raceLeft, raceRight
local raceDrops = {}
local racePoolLeft = {}
local racePoolRight = {}
local lastKnownCP = 0
local lastKilledEnemyName = nil
local pendingAbility = nil -- { kind = "SINISTER"|"EVIS", cp = 1..5, expires = GetTime() + 0.65 }
local scoringAPI = nil     -- Wired to AIO.Scoring modular per-class files in CT:Init()

local function getSpellNameSafe(spellID)
    if not spellID or AIO.IsSecret(spellID) then return nil end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
        if ok and info and not AIO.IsSecret(info.name) and type(info.name) == "string" then
            return string.lower(info.name)
        end
    end
    if GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, spellID)
        if ok and not AIO.IsSecret(name) and type(name) == "string" then
            return string.lower(name)
        end
    end
    return nil
end

local function readCurrentComboPoints()
    local cpType = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4
    local cur = AIO.SafeNumber(UnitPower("player", cpType), nil)
    if cur == nil and GetComboPoints then
        cur = AIO.SafeNumber(GetComboPoints("player", "target"), 0)
    end
    return cur or 0
end
local raceState = {
    inTotal = 0,
    outTotal = 0,
    inHits = 0,
    outHits = 0,
    inPct = 100,     -- Player HP remaining % (100 -> 0)
    outPct = 100,    -- Target HP remaining % (100 -> 0)
    inProgress = 0,  -- 0..1 race progress toward Finish Line (1 - inPct/100)
    outProgress = 0, -- 0..1 race progress toward Finish Line (1 - outPct/100)
    startTime = 0,
    lastActivity = 0,
    active = false,
    winnerShown = false,
}

local LANE_W = 140
local LANE_H = 160
local TRACK_TOP = -6

local activeFights = {} -- Per-mob GUID combat table so tab-swapping never wipes a mob's score/timer!
local combatKills = 0   -- Kills chained in the current combat pull for Multi-K.O. bonus!

local function getPlayerHPPct()
    local pCur = AIO.SafeNumber(UnitHealth("player"), nil)
    local pMax = AIO.SafeNumber(UnitHealthMax("player"), nil)
    if pCur and pMax and pMax > 0 then
        return math.max(0, math.min(100, (pCur / pMax) * 100))
    end
    if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
        local ok, pct = pcall(UnitHealthPercent, "player", false, CurveConstants.ScaleTo100)
        if ok and not AIO.IsSecret(pct) and type(pct) == "number" then
            return math.max(0, math.min(100, pct))
        end
    end
    return nil
end

local function sampleLowestHPForActiveFights()
    local pct = getPlayerHPPct()
    if pct == nil then return nil end
    raceState.inPct = pct
    for _, f in pairs(activeFights) do
        if not f.recorded and pct < (f.lowestHP or 100) then
            f.lowestHP = pct
        end
    end
    return pct
end

local function getCurrentTargetKeyAndName()
    local name = AIO.Readable(UnitName("target"))
    if not name or name == "" then return nil, nil end
    local guid = AIO.Readable(UnitGUID and UnitGUID("target"))
    return (guid and guid ~= "") and guid or name, name
end

local function countActiveEnemies()
    local n = 0
    for _, f in pairs(activeFights) do
        if not f.recorded then n = n + 1 end
    end
    return math.max(1, n)
end

local HEAT_WINDOW = 4.0 -- Rolling window for live events/sec calculation
local comboState = {
    hits = 0,
    heat = 0,          -- Live continuously decaying arcade heat score (0..60)
    rankIdx = 0,
    peakRankIdx = 0,
    rawPoints = 0,
    score = 0,         -- Live pace-normalized arcade score of currently targeted mob
    liveMod = 1.0,     -- Live combined modifier (Rank x Blitz x Clean x Crowd)
    activeKey = nil,
    enemyName = nil,
    fightStart = 0,
    fightLowestHP = 100,
    recorded = false,
    frozenUntil = 0,   -- Rogue CC Time-Freeze timestamp!
    tallyUntil = 0,    -- Post-kill Stage Clear tally display timer
    eventTimes = {},   -- Timestamps of recent combat events for live events/sec
    lastHitTime = 0,
}

local COMBO_RANKS = {
    { minHeat =  1.5, maxHeat =  9.0, grade = "C",  tag = "WARM",     r = 0.96, g = 0.94, b = 0.86, decay = 1.15, mult = 1.0 },
    { minHeat =  9.0, maxHeat = 19.0, grade = "B",  tag = "CHAIN!",   r = 1.00, g = 0.86, b = 0.22, decay = 1.90, mult = 1.5 },
    { minHeat = 19.0, maxHeat = 32.0, grade = "A",  tag = "FIERCE!",  r = 1.00, g = 0.56, b = 0.14, decay = 2.85, mult = 2.0 },
    { minHeat = 32.0, maxHeat = 48.0, grade = "S",  tag = "SAVAGE!",  r = 1.00, g = 0.26, b = 0.18, decay = 4.10, mult = 3.0 },
    { minHeat = 48.0, maxHeat = 60.0, grade = "SS", tag = "GODLIKE!", r = 1.00, g = 0.92, b = 0.34, decay = 5.60, mult = 5.0 },
}

local function getBlitzMultiplier(elapsed)
    if elapsed < 4.0 then return 2.00, "BLITZ"
    elseif elapsed < 7.0 then return 1.60, "FAST"
    elseif elapsed < 11.0 then return 1.30, "QUICK"
    elseif elapsed <= 18.0 then return 1.00, nil
    else return 0.85, nil end
end

local function computeLiveScoreAndMod(fight, now)
    local elapsed = (fight and fight.startTime and fight.startTime > 0) and math.max(0.1, now - fight.startTime) or 2.0
    local rawPts = (fight and fight.rawPoints) or comboState.rawPoints or 0
    local paceBase = (rawPts / math.max(2.0, elapsed)) * 10

    local rankIdx = math.max(1, (fight and fight.peakRankIdx) or comboState.rankIdx or 1)
    local rankMult = (COMBO_RANKS[rankIdx] and COMBO_RANKS[rankIdx].mult) or 1.0
    local blitzMult, blitzTag = getBlitzMultiplier(elapsed)

    -- No-Hit kiting modifier applies to ranged/kiting Beta classes (Mage/Hunter/Priest), NOT melee Rogues or Drain-Tank Warlocks.
    local _, _, _, usesNoHitMod = AIO:GetArcadeClassInfo()
    local cleanMult, cleanTag = 1.0, nil
    if usesNoHitMod then
        local hitsTaken = (fight and fight.hitsTaken) or raceState.inHits or 0
        if hitsTaken == 0 then
            cleanMult, cleanTag = 1.25, "UNTOUCHED"
        elseif hitsTaken == 1 then
            cleanMult, cleanTag = 1.10, "CLEAN"
        end
    end

    -- Modular Per-Class Modifier (Rogue STEALTH x1.1 or Beta Class Spec Modifier!)
    local classMult, classTag = 1.0, nil
    if AIO.Scoring and fight then
        classMult, classTag = AIO.Scoring:GetFightModifier(fight)
        classMult = classMult or 1.0
    end

    local nFoes = countActiveEnemies()
    local crowdMult = (nFoes >= 3) and 1.50 or ((nFoes == 2) and 1.25 or 1.0)

    local totalMod = rankMult * blitzMult * cleanMult * classMult * crowdMult
    local score = math.floor(paceBase * totalMod + 0.5)
    return score, totalMod, blitzMult, blitzTag, cleanMult, cleanTag, rankMult, classMult, classTag
end

local function isValidHostileTarget()
    if AIO.Readable(UnitExists("target")) ~= true then return false end
    if AIO.Readable(UnitIsDeadOrGhost("target")) == true then return false end
    if AIO.Readable(UnitIsUnit("target", "player")) == true then return false end
    if UnitCanAttack and AIO.Readable(UnitCanAttack("player", "target")) ~= true then return false end
    return true
end

local function getOrCreateFight(key, name, now)
    if not key then return nil end
    local tNow = now or GetTime()
    local f = activeFights[key]
    if not f then
        if not isValidHostileTarget() then return nil end
        f = {
            key = key,
            name = name or key,
            rawPoints = 0,
            score = 0,
            startTime = tNow,
            hitsTaken = 0,
            peakRankIdx = math.max(1, comboState.rankIdx or 0),
            recorded = false,
            hits = 0,
        }
        activeFights[key] = f
        if AIO.Scoring then
            AIO.Scoring:OnFightCreated(f, tNow, scoringAPI)
        end
        local nFoes = countActiveEnemies()
        if nFoes == 2 and scoringAPI and scoringAPI.PopMod then
            scoringAPI.PopMod("+CROWD x1.25!", 1.00, 0.72, 0.18)
        elseif nFoes == 3 and scoringAPI and scoringAPI.PopMod then
            scoringAPI.PopMod("+CROWD x1.50!", 1.00, 0.36, 0.16)
        end
    elseif name and name ~= "" then
        f.name = name
    end
    return f
end

local function formatArcadeScore(n)
    n = math.floor(tonumber(n) or 0)
    local s = tostring(n)
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if out:sub(1, 1) == "," then out = out:sub(2) end
    return out
end

local function getRankForHeat(h)
    local idx = 0
    for i = 1, #COMBO_RANKS do
        if h >= COMBO_RANKS[i].minHeat then idx = i end
    end
    return idx, COMBO_RANKS[idx]
end

local function computeEventsPerSec(now)
    local times = comboState.eventTimes
    local cutoff = now - HEAT_WINDOW
    while #times > 0 and times[1] < cutoff do
        table.remove(times, 1)
    end
    if #times == 0 then return 0 end
    local span = math.max(1.0, math.min(HEAT_WINDOW, now - times[1] + 0.35))
    return #times / span
end

local function buildRaceLane(side)
    local isLeft = (side == "LEFT")
    local name = isLeft and "H8BUFRaceLeft" or "H8BUFRaceRight"
    local lane = CreateFrame("Frame", name, UIParent)
    lane:SetSize(LANE_W, LANE_H)
    lane:SetFrameStrata("MEDIUM")
    lane:EnableMouse(false)

    -- Borderless Arcade Combo Rank & 2px Fuse Timer on the Right lane!
    if not isLeft then
        local gradeFS = lane:CreateFontString(nil, "OVERLAY", nil, 6)
        gradeFS:SetPoint("BOTTOM", lane, "TOP", 0, 10)
        AIO.Theme:StyleDisplayFont(gradeFS, 18, "THICKOUTLINE")
        gradeFS:Hide()
        lane.GradeText = gradeFS

        local subFS = lane:CreateFontString(nil, "OVERLAY", nil, 3)
        subFS:SetPoint("TOP", gradeFS, "BOTTOM", 0, -2)
        AIO.Theme:StyleDisplayFont(subFS, 9, "OUTLINE", "accent")
        subFS:Hide()
        lane.SubText = subFS

        local scoreFS = lane:CreateFontString(nil, "OVERLAY", nil, 2)
        scoreFS:SetPoint("BOTTOM", gradeFS, "TOP", 0, 8)
        AIO.Theme:StyleDisplayFont(scoreFS, 11, "OUTLINE", "text")
        scoreFS:Hide()
        lane.ScoreText = scoreFS

        -- Live In-Combat Arcade Style / Modifier Pop Feed (+STEALTH x1.1!, +5CP FINISHER!, +SHATTER x1.15!, etc.)
        local modPopFS = lane:CreateFontString(nil, "OVERLAY", nil, 5)
        modPopFS:SetPoint("BOTTOM", scoreFS, "TOP", 0, 5)
        AIO.Theme:StyleDisplayFont(modPopFS, 11, "THICKOUTLINE", "accent")
        modPopFS:Hide()
        lane.ModPopText = modPopFS

        -- Sleek 2px depleting combo fuse bar (zero box/backdrop!)
        local fuseBg = lane:CreateTexture(nil, "ARTWORK")
        fuseBg._aioKeep = true
        fuseBg:SetPoint("TOP", subFS, "BOTTOM", 0, -3)
        fuseBg:SetSize(88, 2)
        fuseBg:SetColorTexture(0, 0, 0, 0.55)
        fuseBg:Hide()
        lane.FuseBg = fuseBg

        local fuseFill = lane:CreateTexture(nil, "OVERLAY")
        fuseFill._aioKeep = true
        fuseFill:SetPoint("LEFT", fuseBg, "LEFT", 0, 0)
        fuseFill:SetSize(88, 2)
        fuseFill:SetColorTexture(1.0, 0.86, 0.22, 0.95)
        fuseFill:Hide()
        lane.FuseFill = fuseFill

        -- Fighting-Game Arcade Prompt right beneath the fuse bar (>> FINISH! << / K.O. RANGE! / ! DANGER !)
        local promptFS = lane:CreateFontString(nil, "OVERLAY")
        promptFS:SetPoint("TOP", fuseBg, "BOTTOM", 0, -4)
        AIO.Theme:StyleDisplayFont(promptFS, 11, "THICKOUTLINE")
        promptFS:Hide()
        lane.PromptText = promptFS

        -- Post-Kill Borderless "STAGE CLEAR" Score Breakdown (auto-fades after 3.6s)
        local tally = CreateFrame("Frame", nil, lane)
        tally:SetPoint("CENTER", lane, "CENTER", 0, 16)
        tally:SetSize(230, 86)
        tally:EnableMouse(false)
        local tTitle = tally:CreateFontString(nil, "OVERLAY")
        tTitle:SetPoint("TOP", tally, "TOP", 0, 0)
        AIO.Theme:StyleDisplayFont(tTitle, 14, "THICKOUTLINE", "accent")
        local tPace = tally:CreateFontString(nil, "OVERLAY")
        tPace:SetPoint("TOP", tTitle, "BOTTOM", 0, -3)
        AIO.Theme:StyleFont(tPace, 10, "OUTLINE")
        tPace:SetTextColor(0.42, 0.92, 1.0)
        local tBonus = tally:CreateFontString(nil, "OVERLAY")
        tBonus:SetPoint("TOP", tPace, "BOTTOM", 0, -2)
        AIO.Theme:StyleFont(tBonus, 9, "OUTLINE")
        tBonus:SetTextColor(1.00, 0.86, 0.36)
        local tTotal = tally:CreateFontString(nil, "OVERLAY")
        tTotal:SetPoint("TOP", tBonus, "BOTTOM", 0, -3)
        AIO.Theme:StyleDisplayFont(tTotal, 12, "OUTLINE")
        tTotal:SetTextColor(0.32, 0.98, 0.46)
        local tPrev = tally:CreateFontString(nil, "OVERLAY")
        tPrev:SetPoint("TOP", tTotal, "BOTTOM", 0, -2)
        AIO.Theme:StyleFont(tPrev, 9, "OUTLINE", "textMuted")
        tally.Title = tTitle
        tally.Pace  = tPace
        tally.Bonus = tBonus
        tally.Total = tTotal
        tally.Prev  = tPrev
        tally:Hide()
        lane.Tally = tally
    end

    lane:SetAlpha(1)
    lane:Hide()

    local moverKey = isLeft and "DamageRaceLeft" or "DamageRaceRight"
    local moverLabel = isLeft and "8-Bit Numbers: DMG ON ME (Left)" or "8-Bit Numbers & Combo Rank (Right)"
    local defPt = isLeft and { "CENTER", "CENTER", -195, -10 } or { "CENTER", "CENTER", 195, -10 }
    AIO.Mover:Register(moverKey, lane, moverLabel, defPt)
    return lane
end

local function ensureRaceLanes()
    if not raceLeft then raceLeft = buildRaceLane("LEFT") end
    if not raceRight then raceRight = buildRaceLane("RIGHT") end
    local sc = (AIO.db and AIO.db.combatText and AIO.db.combatText.raceScale) or 1.0
    raceLeft:SetScale(sc)
    raceRight:SetScale(sc)
    return raceLeft, raceRight
end

local function hideComboRank(keepTally)
    comboState.hits = 0
    comboState.heat = 0
    comboState.rankIdx = 0
    comboState.peakRankIdx = 0
    comboState.rawPoints = 0
    comboState.score = 0
    comboState.liveMod = 1.0
    comboState.activeKey = nil
    comboState.enemyName = nil
    comboState.fightStart = 0
    comboState.fightLowestHP = 100
    comboState.recorded = false
    comboState.frozenUntil = 0
    wipe(comboState.eventTimes)
    wipe(activeFights)
    combatKills = 0
    if raceRight then
        if raceRight.GradeText then raceRight.GradeText:Hide() end
        if raceRight.SubText then raceRight.SubText:Hide() end
        if raceRight.ScoreText then raceRight.ScoreText:Hide() end
        if raceRight.ModPopText then raceRight.ModPopText:Hide() end
        if raceRight.FuseBg then raceRight.FuseBg:Hide() end
        if raceRight.FuseFill then raceRight.FuseFill:Hide() end
        if raceRight.PromptText then raceRight.PromptText:Hide() end
        if (not keepTally) and raceRight.Tally then raceRight.Tally:Hide() end
    end
end

local function showStageClearTally(enemyName, finalScore, peakRank, paceLine, modLine, multiTag, prevBest, isNewRecord)
    ensureRaceLanes()
    if not raceRight or not raceRight.Tally then return end
    local t = raceRight.Tally
    local tok = (t._tok or 0) + 1
    t._tok = tok
    comboState.tallyUntil = GetTime() + 3.7

    raceRight:SetAlpha(1)
    raceRight:Show()
    t:SetAlpha(1)
    t:Show()

    if isNewRecord then
        t.Title:SetText("* NEW RECORD! *")
        t.Title:SetTextColor(1.00, 0.92, 0.22)
        if AIO.FX then
            AIO.FX:SpawnBurst(raceRight, "sparkle", 1.0, 0.92, 0.22, 54, 0, 18)
        end
    else
        t.Title:SetText(multiTag or "* STAGE CLEAR *")
        t.Title:SetTextColor(multiTag and 1.00 or 0.96, multiTag and 0.62 or 0.94, multiTag and 0.16 or 0.86)
    end

    if t.Pace then t.Pace:SetText(paceLine or "") end
    t.Bonus:SetText(modLine or ("RANK " .. peakRank))
    t.Total:SetText("FINAL: " .. formatArcadeScore(finalScore) .. " (" .. peakRank .. ")")
    if prevBest and prevBest > 0 then
        t.Prev:SetText("PREV BEST: " .. formatArcadeScore(prevBest))
    else
        t.Prev:SetText(enemyName or "")
    end

    -- Retro blink-out after 3.2s
    C_Timer.After(3.15, function()
        if t._tok ~= tok then return end
        t:SetAlpha(0.35)
    end)
    C_Timer.After(3.35, function()
        if t._tok ~= tok then return end
        t:SetAlpha(1.0)
    end)
    C_Timer.After(3.55, function()
        if t._tok ~= tok then return end
        t:Hide()
        comboState.tallyUntil = 0
        if AIO.Readable(UnitAffectingCombat("player")) ~= true and comboState.heat <= 0 and #raceDrops == 0 then
            raceRight:Hide()
        end
    end)
end

local function updateArcadePrompt(now)
    if not raceRight or not raceRight.PromptText then return end
    local inCombat = isTestingRace or (AIO.Readable(UnitAffectingCombat("player")) == true)
    if not inCombat or not (AIO.db and AIO.db.combatText and AIO.db.combatText.damageRace ~= false) then
        raceRight.PromptText:Hide()
        return
    end

    local text, r, g, b
    local pCur = AIO.SafeNumber(UnitHealth("player"), nil)
    local pMax = AIO.SafeNumber(UnitHealthMax("player"), nil)
    local tCur = AIO.SafeNumber(UnitHealth("target"), nil)
    local tMax = AIO.SafeNumber(UnitHealthMax("target"), nil)
    local tDead = AIO.Readable(UnitIsDeadOrGhost("target")) == true
    local cp = readCurrentComboPoints()

    if pCur and pMax and pMax > 0 and (pCur / pMax) < 0.25 then
        text, r, g, b = "! DANGER !", 1.00, 0.20, 0.20
    elseif (not tDead) and tCur and tMax and tMax > 0 and (tCur / tMax) <= 0.20 then
        text, r, g, b = ">> K.O. RANGE! <<", 1.00, 0.42, 0.16
    elseif cp >= 5 then
        text, r, g, b = ">> FINISH! <<", 1.00, 0.90, 0.22
    end

    if text then
        local blink = (math.floor(now * 5) % 2 == 0)
        raceRight.PromptText:SetText(text)
        raceRight.PromptText:SetTextColor(blink and 1 or r, blink and 1 or g, blink and 1 or b, 1)
        raceRight.PromptText:Show()
    else
        raceRight.PromptText:Hide()
    end
end

local function finalizeFightEntry(fight, isKill, forceRecap)
    if isTestingRace or not fight or fight.recorded or (fight.rawPoints or 0) <= 0 then return end
    local name = fight.name
    if not name or name == "" then return end
    fight.recorded = true

    local now = GetTime()
    local sb = AIO:GetScoreboard()
    local prevBest = (sb[name] and sb[name].bestScore) or 0

    local peakIdx = math.max(1, fight.peakRankIdx or comboState.rankIdx or 1)
    local peakRank = COMBO_RANKS[peakIdx] and COMBO_RANKS[peakIdx].grade or "C"
    local dur = (fight.startTime and fight.startTime > 0) and (now - fight.startTime) or nil
    local finalScore, totalMod, blitzMult, blitzTag, cleanMult, cleanTag, rankMult, classMult, classTag = computeLiveScoreAndMod(fight, now)
    local paceBase = math.floor(((fight.rawPoints or 0) / math.max(2.0, dur or 2.0)) * 10 + 0.5)
    local multiBonus, multiTag = 0, nil
    if isKill then
        combatKills = combatKills + 1
        if combatKills == 2 then
            multiBonus, multiTag = 500, "DOUBLE K.O."
        elseif combatKills == 3 then
            multiBonus, multiTag = 1000, "TRIPLE K.O."
        elseif combatKills >= 4 then
            multiBonus, multiTag = 1500, "MULTI K.O."
        end
        finalScore = finalScore + multiBonus
    end

    local paceLine = string.format("BASE %s x%.1f (%.1fs)", formatArcadeScore(paceBase), totalMod, math.max(0.1, dur or 0.1))
    local mParts = {}
    if classTag then mParts[#mParts + 1] = string.format("%s x%.2f", classTag, classMult) end
    if blitzTag then mParts[#mParts + 1] = string.format("%s x%.1f", blitzTag, blitzMult) end
    if cleanTag then mParts[#mParts + 1] = string.format("%s x%.2f", cleanTag, cleanMult) end
    mParts[#mParts + 1] = string.format("RNK %s x%.1f", peakRank, rankMult or 1.0)
    if multiBonus > 0 then mParts[#mParts + 1] = "+" .. multiBonus end
    local modLine = table.concat(mParts, "  ")

    local isNewRecord = AIO:RecordEnemyScore(name, finalScore, peakRank, dur, isKill, fight.hitsTaken or 0)
    if isKill then lastKilledEnemyName = name end
    if isKill or forceRecap then
        showStageClearTally(name, finalScore, peakRank, paceLine, modLine, multiTag or (not isKill and "* COMBAT RECAP *" or nil), prevBest, isKill and isNewRecord)
        if isKill and isNewRecord then
            AIO:Print("|cFFFFD63D* NEW HIGH SCORE *|r vs |cFFFFFFFF" .. name .. "|r: |cFF44FF88" .. formatArcadeScore(finalScore) .. "|r (x" .. string.format("%.1f", totalMod) .. ", Rank " .. peakRank .. ") — type |cFFFFFFFF/h8a scores|r")
        end
    end
end

local function finalizeEnemyScore(isKill, forceRecap)
    if isTestingRace then return end
    local key = getCurrentTargetKeyAndName()
    local fight = (key and activeFights[key]) or (comboState.activeKey and activeFights[comboState.activeKey])
    if fight then
        finalizeFightEntry(fight, isKill, forceRecap)
    end
end

local function finalizeAllRemainingFights(playerAlive)
    if isTestingRace then return end
    local bestUnrecorded = nil
    for _, f in pairs(activeFights) do
        if not f.recorded and (f.rawPoints or 0) > 0 then
            if (not bestUnrecorded) or (f.rawPoints > bestUnrecorded.rawPoints) then
                bestUnrecorded = f
            end
        end
    end
    for _, f in pairs(activeFights) do
        if not f.recorded and (f.rawPoints or 0) > 0 then
            local showRecap = (f == bestUnrecorded) and (GetTime() >= (comboState.tallyUntil or 0))
            finalizeFightEntry(f, playerAlive == true, showRecap)
        end
    end
end

local function refreshComboVisual(now, rankedUp, isFinisherBonus)
    local newIdx, rank = getRankForHeat(comboState.heat)
    if newIdx == 0 or not rank then
        hideComboRank()
        return
    end
    if not raceRight or not raceRight.GradeText then return end

    local changed = (newIdx ~= comboState.rankIdx)
    comboState.rankIdx = newIdx

    local gFS = raceRight.GradeText
    local sFS = raceRight.SubText
    local gSz = (newIdx >= 5) and 26 or (18 + newIdx)
    if rankedUp or changed then
        AIO.Theme:StyleDisplayFont(gFS, rankedUp and (gSz + 5) or gSz, "THICKOUTLINE")
        gFS:SetTextColor(rankedUp and 1 or rank.r, rankedUp and 1 or rank.g, rankedUp and 1 or rank.b, 1)
        gFS:SetText((newIdx >= 5) and ("* " .. rank.grade .. " *") or ("RANK " .. rank.grade))
        if rankedUp then
            local rTok = (gFS._rankPopTok or 0) + 1
            gFS._rankPopTok = rTok
            C_Timer.After(0.07, function()
                if gFS._rankPopTok ~= rTok then return end
                AIO.Theme:StyleDisplayFont(gFS, gSz, "THICKOUTLINE")
                gFS:SetTextColor(rank.r, rank.g, rank.b, 1)
            end)
        end
    end
    gFS:Show()

    local eps = computeEventsPerSec(now)
    local freezeRem = (comboState.frozenUntil or 0) - now
    if freezeRem > 0 then
        sFS:SetTextColor(0.28, 0.92, 1.00, 1)
        sFS:SetText(string.format("* FROZEN %.1fs *", freezeRem))
    else
        sFS:SetTextColor(rank.r, rank.g, rank.b, 1)
        if isFinisherBonus then
            sFS:SetText(string.format("%.1f/s  FINISHER!", eps))
        else
            sFS:SetText(string.format("%.1f/s  %s", eps, rank.tag))
        end
    end
    AIO.Theme:StyleDisplayFont(sFS, 11, "OUTLINE")
    sFS:Show()

    if raceRight.ScoreText then
        local fight = comboState.activeKey and activeFights[comboState.activeKey] or nil
        local liveScore, liveMod = computeLiveScoreAndMod(fight, now)
        comboState.score = liveScore
        comboState.liveMod = liveMod
        raceRight.ScoreText:SetTextColor(1.0, 0.96, 0.80, 1)
        raceRight.ScoreText:SetText(string.format("PTS %s  |cFFFFD63Dx%.1f|r", formatArcadeScore(liveScore), liveMod))
        raceRight.ScoreText:Show()
    end

    -- 2px Heat Bar shows live progress inside current rank tier (turns icy cyan while CC-Frozen!)
    local frac = (comboState.heat - rank.minHeat) / math.max(1, rank.maxHeat - rank.minHeat)
    frac = math.max(0.04, math.min(1, frac))
    raceRight.FuseBg:Show()
    if freezeRem > 0 then
        raceRight.FuseFill:SetColorTexture(0.25, 0.90, 1.00, 0.98)
    else
        raceRight.FuseFill:SetColorTexture(rank.r, rank.g, rank.b, 0.95)
    end
    raceRight.FuseFill:SetWidth(math.max(2, math.floor(88 * frac)))
    raceRight.FuseFill:Show()

    if rankedUp and newIdx >= 2 and AIO.FX then
        AIO.FX:SpawnBurst(raceRight, "sparkle", rank.r, rank.g, rank.b, 36 + newIdx * 4, 0, (LANE_H * 0.5) + 14)
    end
end

local isTestingRace = false

local function addComboScore(pts, isFinisherBonus, tierBump, baseScorePts)
    if not (AIO.db and AIO.db.combatText and AIO.db.combatText.enabled and AIO.db.combatText.damageRace ~= false) then return end
    if (not isTestingRace) and (AIO.Readable(UnitAffectingCombat("player")) ~= true) then return end
    ensureRaceLanes()
    local now = GetTime()

    -- Per-mob GUID fight tracking: tab-swapping preserves each mob's exact score, start time & lowest HP!
    local key, tName = getCurrentTargetKeyAndName()
    local fight
    if key and not isTestingRace then
        fight = getOrCreateFight(key, tName, now)
        comboState.activeKey = key
        comboState.enemyName = tName
    end

    comboState.hits = comboState.hits + 1
    comboState.lastHitTime = now
    comboState.eventTimes[#comboState.eventTimes + 1] = now

    local prevIdx = comboState.rankIdx
    if tierBump and tierBump > 0 then
        -- Exact (cp / 5) rank-tier bump: 5 CP Eviscerate = +1 full rank tier up!
        local curRank = COMBO_RANKS[math.max(1, prevIdx)]
        local tierSpan = (curRank.maxHeat - curRank.minHeat)
        comboState.heat = math.min(60.0, math.max(COMBO_RANKS[1].minHeat, comboState.heat) + tierSpan * tierBump)
    else
        -- Scale heat gain by live dmg events/sec so fast ability cadence climbs higher!
        local eps = computeEventsPerSec(now)
        local cadenceMult = 0.75 + math.min(0.85, eps * 0.22)
        comboState.heat = math.min(60.0, comboState.heat + (pts or 1.0) * cadenceMult)
    end

    local newIdx = getRankForHeat(comboState.heat)
    if newIdx > comboState.peakRankIdx then comboState.peakRankIdx = newIdx end

    -- Accumulate raw combat style points; live Pace Score = (rawPoints / fightSec) * 10 * totalMod!
    local baseAward = math.floor(baseScorePts or 60)
    if fight then
        fight.rawPoints = (fight.rawPoints or 0) + baseAward
        fight.hits = fight.hits + 1
        if newIdx > (fight.peakRankIdx or 0) then fight.peakRankIdx = newIdx end
        local sc, mod = computeLiveScoreAndMod(fight, now)
        fight.score = sc
        comboState.score = sc
        comboState.liveMod = mod
    else
        comboState.rawPoints = (comboState.rawPoints or 0) + baseAward
    end

    refreshComboVisual(now, newIdx > prevIdx, isFinisherBonus)
end

local function updateRaceBars()
    -- Borderless arcade combo rank updates dynamically via addComboScore & onRaceUpdate fuse
end

local function showRaceWinner()
    if comboState.rankIdx >= 3 and raceRight and raceRight.SubText then
        local rank = COMBO_RANKS[comboState.rankIdx]
        if rank then
            raceRight.SubText:SetText("RANK " .. rank.grade .. " K.O.!")
            if AIO.FX then
                AIO.FX:SpawnBurst(raceRight, "sparkle", rank.r, rank.g, rank.b, 52, 0, (LANE_H * 0.5) + 14)
            end
        end
    end
end

local raceTickerFrame
local raceAcc = 0

local function onRaceUpdate(self, dt)
    raceAcc = raceAcc + dt
    if raceAcc < 0.036 then return end -- crisp ~28fps stepped 8-bit arcade gravity!
    local step = raceAcc
    raceAcc = 0

    local now = GetTime()
    for i = #raceDrops, 1, -1 do
        local d = raceDrops[i]
        d.age = d.age + step
        if d.age >= d.life then
            d.fs:Hide()
            table.remove(raceDrops, i)
            local pool = (d.side == "LEFT") and racePoolLeft or racePoolRight
            pool[#pool + 1] = d.fs
        else
            if d.riseUp then
                -- Heals float upward!
                d.y = d.y + 68 * step
            else
                -- Damage drops & accelerates downward toward the Finish Line!
                d.vy = d.vy + 210 * step
                d.y = d.y - d.vy * step
                if d.y <= d.floorY then
                    d.y = d.floorY
                    -- Little 8-bit bounce when slamming into the Finish Line!
                    if not d.bounced then
                        d.bounced = true
                        d.vy = -48
                    else
                        d.vy = 0
                    end
                end
            end
            -- Quantize to 2px 8-bit grid
            local qx = math.floor(d.x * 0.5 + 0.5) * 2
            local qy = math.floor(d.y * 0.5 + 0.5) * 2
            d.fs:ClearAllPoints()
            d.fs:SetPoint("TOP", d.lane, "TOP", qx, qy)

            local frac = d.age / d.life
            -- Arcade 2-frame impact pop-slam: settle from punchy oversized spawn to base size
            if not d.settled and d.age >= 0.065 then
                d.settled = true
                AIO.Theme:StyleDisplayFont(d.fs, d.baseSz, (d.isCrit or d.baseSz >= 20) and "THICKOUTLINE" or "OUTLINE")
            end
            if d.isCrit and d.age < 0.30 then
                -- 3-color retro arcade crit strobe (white -> gold -> crimson-orange)
                local ph = math.floor(d.age / 0.055) % 3
                if ph == 0 then
                    d.fs:SetTextColor(1, 1, 1, 1)
                elseif ph == 1 then
                    d.fs:SetTextColor(1.0, 0.92, 0.22, 1)
                else
                    d.fs:SetTextColor(d.r, d.g, d.b, 1)
                end
            elseif d.settled then
                d.fs:SetTextColor(d.r, d.g, d.b, 1)
            end
            if frac > 0.72 then
                d.blink = not d.blink
                d.fs:SetAlpha(d.blink and 1 or 0)
            else
                d.fs:SetAlpha(1)
            end
        end
    end

    -- Live Continuous Heat Decay (PAUSED while Rogue CC Freeze is active!)
    if comboState.heat > 0 then
        local _, curRank = getRankForHeat(comboState.heat)
        local isFrozen = now < (comboState.frozenUntil or 0)
        local idleTime = now - (comboState.lastHitTime or 0)
        if (not isFrozen) and idleTime > 0.30 then
            local baseDecay = (curRank and curRank.decay) or 1.2
            local idleBoost = (idleTime > 1.5) and 1.75 or 1.0
            comboState.heat = math.max(0, comboState.heat - baseDecay * idleBoost * step)
        end
        if comboState.heat < 1.5 then
            hideComboRank(now < (comboState.tallyUntil or 0))
        else
            refreshComboVisual(now, false, false)
        end
    end

    updateArcadePrompt(now)

    -- Auto-fade lanes cleanly after 3.5s out of combat with no drops (keep visible while Stage Clear tally plays!)
    local inCombat = AIO.Readable(UnitAffectingCombat("player")) == true
    local tallyActive = now < (comboState.tallyUntil or 0)
    if not inCombat and #raceDrops == 0 and comboState.heat <= 0 and not tallyActive and (now - raceState.lastActivity) > 3.5 then
        if raceLeft then raceLeft:Hide() end
        if raceRight then raceRight:Hide() end
        raceState.active = false
        self:SetScript("OnUpdate", nil)
    end
end

local function spawnRaceDrop(side, textOrSecret, r, g, b, isCrit, isSecretVal, riseUp, customSize)
    if not (AIO.db and AIO.db.combatText and AIO.db.combatText.enabled and AIO.db.combatText.damageRace ~= false) then return end
    local lL, lR = ensureRaceLanes()
    lL:SetAlpha(1); lL:Show()
    lR:SetAlpha(1); lR:Show()
    raceState.active = true
    raceState.lastActivity = GetTime()

    local lane = (side == "LEFT") and lL or lR
    local pool = (side == "LEFT") and racePoolLeft or racePoolRight
    local fs = table.remove(pool)
    if not fs then
        fs = lane:CreateFontString(nil, "OVERLAY")
    end

    local sz = customSize or (isCrit and 25 or 18)
    if sz > 32 then sz = 32 end
    local popSz = math.min(36, sz + (isCrit and 6 or 4))
    AIO.Theme:StyleDisplayFont(fs, popSz, (isCrit or sz >= 20) and "THICKOUTLINE" or "OUTLINE")
    fs:SetTextColor(1, 1, 1, 1) -- Crisp 1-frame arcade white impact flash!

    if isSecretVal then
        pcall(fs.SetFormattedText, fs, "%s", textOrSecret)
    else
        fs:SetText(tostring(textOrSecret or ""))
    end

    local startX = math.random(-30, 30)
    local startY = riseUp and -(LANE_H - 20) or (TRACK_TOP - 4)
    fs:ClearAllPoints()
    fs:SetPoint("TOP", lane, "TOP", startX, startY)
    fs:SetAlpha(1)
    fs:Show()

    if isCrit and AIO.FX then
        AIO.FX:SpawnBurst(lane, "sparkle", r, g, b, 38, startX, startY + (LANE_H * 0.5))
    end

    if raceState.startTime == 0 then raceState.startTime = GetTime() end

    raceDrops[#raceDrops + 1] = {
        fs      = fs,
        side    = side,
        lane    = lane,
        x       = startX,
        y       = startY,
        vy      = isCrit and 92 or 68,
        floorY  = -(LANE_H - 12),
        age     = 0,
        life    = isCrit and 1.20 or 0.95,
        r = r, g = g, b = b,
        baseSz  = sz,
        settled = false,
        isCrit  = isCrit,
        riseUp  = riseUp,
        bounced = false,
        blink   = true,
    }

    if not raceTickerFrame then
        raceTickerFrame = CreateFrame("Frame", nil, UIParent)
    end
    if not raceTickerFrame:GetScript("OnUpdate") then
        raceTickerFrame:SetScript("OnUpdate", onRaceUpdate)
    end
end

local function resetRaceState()
    raceState.inTotal = 0
    raceState.outTotal = 0
    raceState.inHits = 0
    raceState.outHits = 0
    raceState.inPct = 100
    raceState.outPct = 100
    raceState.inProgress = 0
    raceState.outProgress = 0
    raceState.startTime = GetTime()
    raceState.winnerShown = false
    updateRaceBars()
end

function CT:TestRace()
    ensureRaceLanes()
    resetRaceState()
    isTestingRace = true
    C_Timer.After(4.5, function() isTestingRace = false end)
    local script = {
        { t = 0.00, side = "RIGHT", dmg = 248, crit = false, hp = 84 },
        { t = 0.25, side = "LEFT",  dmg = 135, crit = false, hp = 91 },
        { t = 0.50, side = "RIGHT", dmg = 612, crit = true,  hp = 60 },
        { t = 0.75, side = "LEFT",  dmg = 290, crit = true,  hp = 72 },
        { t = 1.00, side = "RIGHT", dmg = 310, crit = false, hp = 44 },
        { t = 1.25, side = "RIGHT", dmg = 405, crit = false, hp = 24 },
        { t = 1.50, side = "LEFT",  dmg = 164, crit = false, hp = 61 },
        { t = 1.75, side = "RIGHT", dmg = 845, crit = true,  hp = 0  },
    }
    for i = 1, #script do
        local ev = script[i]
        C_Timer.After(ev.t, function()
            if ev.side == "LEFT" then
                raceState.inTotal = raceState.inTotal + ev.dmg
                raceState.inHits = raceState.inHits + 1
                raceState.inPct = ev.hp
                raceState.inProgress = math.max(0, math.min(1, 1 - ev.hp / 100))
                spawnRaceDrop("LEFT", ev.crit and ("*-" .. ev.dmg .. "!") or ("-" .. ev.dmg), 1.00, ev.crit and 0.20 or 0.34, 0.24, ev.crit, false, false)
            else
                raceState.outTotal = raceState.outTotal + ev.dmg
                raceState.outHits = raceState.outHits + 1
                raceState.outPct = ev.hp
                raceState.outProgress = math.max(0, math.min(1, 1 - ev.hp / 100))
                spawnRaceDrop("RIGHT", ev.crit and ("*" .. ev.dmg .. "!*") or tostring(ev.dmg), 1.00, ev.crit and 0.90 or 0.78, ev.crit and 0.14 or 0.22, ev.crit, false, false)
                addComboScore(ev.crit and 5 or 3, i == #script)
            end
            updateRaceBars()
            if i == #script then
                showRaceWinner()
            end
        end)
    end
end

local function setCVarSafe(name, value)
    if C_CVar and C_CVar.SetCVar then
        pcall(C_CVar.SetCVar, name, tostring(value))
    elseif SetCVar then
        pcall(SetCVar, name, tostring(value))
    end
end

function CT:ApplyCVars()
    if not AIO.db.combatText.enabled then return end
    local db = AIO.db.combatText
    local pr = self.Presets[db.preset] or self.Presets.CrispPop

    AIO:DeferOutOfCombat("ct_cvars", function()
        local hideWorld = (db.hideBlizzWorldText ~= false) and (db.damageRace ~= false)
        local dmg = (not hideWorld and db.showDamage) and "1" or "0"
        local per = (not hideWorld and db.showPeriodic) and "1" or "0"
        local heal = (not hideWorld and db.showHealing) and "1" or "0"
        local pet = (not hideWorld and db.showPetDamage) and "1" or "0"

        setCVarSafe("floatingCombatTextCombatDamage_v2", dmg)
        setCVarSafe("floatingCombatTextCombatLogPeriodicSpells_v2", per)
        setCVarSafe("floatingCombatTextCombatHealing_v2", heal)
        setCVarSafe("floatingCombatTextPetMeleeDamage_v2", pet)
        setCVarSafe("floatingCombatTextPetSpellDamage_v2", pet)

        setCVarSafe("floatingCombatTextCombatDamage", dmg)
        setCVarSafe("floatingCombatTextCombatLogPeriodicSpells", per)
        setCVarSafe("floatingCombatTextCombatHealing", heal)

        setCVarSafe("WorldTextScale", string.format("%.2f", db.worldTextScale or pr.worldTextScale))
        setCVarSafe("WorldTextRampDuration", string.format("%.2f", pr.rampDuration))
        setCVarSafe("WorldTextGravity", string.format("%.2f", pr.gravity))
        setCVarSafe("floatingCombatTextFloatMode", tostring(db.floatMode or pr.floatMode))
        setCVarSafe("floatingCombatTextCombatDamageDirectionalScale", string.format("%.2f", db.directionalScale or pr.directionalScale))
    end)
end

function CT:ApplyPreset(key)
    local pr = self.Presets[key]
    if not pr then return end
    AIO.db.combatText.preset = key
    AIO.db.combatText.worldTextScale = pr.worldTextScale
    AIO.db.combatText.floatMode = pr.floatMode
    AIO.db.combatText.directionalScale = pr.directionalScale
    self:ApplyCVars()
    AIO:FireCallback("PROFILE_OR_SETTINGS_CHANGED")
    AIO:Print("Damage Numbers preset applied: |cFFFFFFFF" .. pr.label .. "|r")
end

local function buildBanner()
    if bannerFrame then return bannerFrame end
    bannerFrame = CreateFrame("Frame", "AIOCombatBanner", UIParent)
    bannerFrame:SetSize(300, 34)
    bannerFrame:SetFrameStrata("HIGH")
    AIO.Theme:StylePanel(bannerFrame, { accentRim = true, alpha = 0.88 })
    bannerFrame._aioCustomBorder = true

    local icon = bannerFrame:CreateTexture(nil, "OVERLAY")
    icon._aioKeep = true
    icon:SetSize(18, 18)
    icon:SetPoint("LEFT", bannerFrame, "LEFT", 14, 0)
    icon:SetTexture(AIO.Theme:Media("Icon_Combat"))
    bannerFrame.Icon = icon

    local txt = bannerFrame:CreateFontString(nil, "OVERLAY")
    txt:SetPoint("CENTER", bannerFrame, "CENTER", 8, 0)
    AIO.Theme:StyleDisplayFont(txt, 17, "OUTLINE")
    bannerFrame.Text = txt

    local ag = bannerFrame:CreateAnimationGroup()
    local fadeIn = ag:CreateAnimation("Alpha")
    fadeIn:SetFromAlpha(0)
    fadeIn:SetToAlpha(1)
    fadeIn:SetDuration(0.18)
    fadeIn:SetOrder(1)

    local hold = ag:CreateAnimation("Alpha")
    hold:SetFromAlpha(1)
    hold:SetToAlpha(1)
    hold:SetDuration(1.0)
    hold:SetOrder(2)

    local fadeOut = ag:CreateAnimation("Alpha")
    fadeOut:SetFromAlpha(1)
    fadeOut:SetToAlpha(0)
    fadeOut:SetDuration(0.42)
    fadeOut:SetOrder(3)

    ag:SetScript("OnFinished", function() bannerFrame:Hide() end)
    bannerFrame.Anim = ag

    bannerFrame:Hide()
    AIO.Mover:Register("CombatBanner", bannerFrame, "Combat State Banner", { "CENTER", "CENTER", 0, 185 })
    return bannerFrame
end

function CT:ShowBanner(text, r, g, b, isLevelUp)
    if not AIO.db.combatText.showCombatBanners then return end
    local bf = buildBanner()
    bf.Text:SetTextColor(r, g, b, 1)
    bf.Icon:SetVertexColor(r, g, b, 1)
    AIO.Theme:SetBorderColor(bf, r, g, b, 1.0, true)
    bf.Anim:Stop()
    bf:SetAlpha(1)
    bf:Show()
    bf.Anim:Play()
    if AIO.FX then
        AIO.FX:MenuPop(bf)
        AIO.FX:Typewriter(bf.Text, text, { speed = 0.022, cursor = "_" })
        if isLevelUp then
            AIO.FX:TriggerLevelUpFanfare(bf)
        end
    else
        bf.Text:SetText(text)
    end
end

local function onFeedUpdate(self, dt)
    local stepped = (AIO.FX and AIO.FX:IsEnabled("steppedMotion"))
    local i = 1
    while i <= #activeFloaters do
        local f = activeFloaters[i]
        f.age = f.age + dt
        if f.age >= f.life then
            f:Hide()
            table.remove(activeFloaters, i)
            floaterPool[#floaterPool + 1] = f
        else
            local prog = f.age / f.life
            local y = f.startY + prog * f.rise
            local x = f.startX + math.sin(prog * math.pi) * f.arc
            if stepped then
                -- Chunky 3px retro NES pixel-grid stepped motion!
                x = math.floor(x / 3 + 0.5) * 3
                y = math.floor(y / 3 + 0.5) * 3
            end
            f:ClearAllPoints()
            f:SetPoint("CENTER", feedFrame, "CENTER", x, y)
            local alpha = 1
            if prog < 0.14 then alpha = prog / 0.14
            elseif prog > 0.72 then alpha = 1 - ((prog - 0.72) / 0.28) end
            if stepped then
                alpha = math.floor(alpha * 4 + 0.5) / 4
            end
            f:SetAlpha(math.max(0, math.min(1, alpha)))
            i = i + 1
        end
    end
    -- Zero idle CPU when no floaters are animating!
    if #activeFloaters == 0 then
        self:SetScript("OnUpdate", nil)
    end
end

local function buildFeedFrame()
    if feedFrame then return feedFrame end
    feedFrame = CreateFrame("Frame", "AIOCombatFeed", UIParent)
    feedFrame:SetSize(260, 140)
    feedFrame:SetFrameStrata("MEDIUM")
    AIO.Mover:Register("CombatFeed", feedFrame, "Combat & Event Feed", { "CENTER", "CENTER", 0, 105 })
    return feedFrame
end

function CT:PushFloater(text, r, g, b, size, isSecretPassThrough)
    if not AIO.db.combatText.showEventFeed then return end
    local ff = buildFeedFrame()

    local fs = table.remove(floaterPool)
    if not fs then
        fs = ff:CreateFontString(nil, "OVERLAY")
    end
    AIO.Theme:StyleDisplayFont(fs, size or 14, "OUTLINE")
    fs:SetTextColor(r or 1, g or 1, b or 1, 1)

    if isSecretPassThrough then
        pcall(fs.SetText, fs, text)
    else
        fs:SetText(tostring(text or ""))
    end

    fs.age = 0
    fs.life = 1.65
    fs.startX = math.random(-28, 28)
    fs.startY = -20 - math.min(40, #activeFloaters * 12)
    fs.rise = 92
    fs.arc = math.random(-14, 14)
    fs:SetAlpha(0)
    fs:ClearAllPoints()
    fs:SetPoint("CENTER", ff, "CENTER", fs.startX, fs.startY)
    fs:Show()

    activeFloaters[#activeFloaters + 1] = fs
    if not ff:GetScript("OnUpdate") then
        ff:SetScript("OnUpdate", onFeedUpdate)
    end
end

function CT:Init()
    if not AIO.db.combatText.enabled then return end

    self:ApplyCVars()
    buildBanner()
    buildFeedFrame()
    ensureRaceLanes()

    lastXP = AIO.SafeNumber(UnitXP("player"), nil)

    AIO:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        if not AIO.db.combatText.enabled then return end
        resetRaceState()
        local p = AIO.Theme:Get()
        local msg = (AIO.db.general.rpHeraldry ~= false) and ">> BATTLE START! <<" or "ENTERING COMBAT"
        CT:ShowBanner(msg, p.danger[1], p.danger[2], p.danger[3])
    end)
    AIO:RegisterEvent("PLAYER_TARGET_CHANGED", function()
        if not AIO.db.combatText.enabled then return end
        raceState.outProgress = 0
        raceState.winnerShown = false
        local key, tn = getCurrentTargetKeyAndName()
        if key and AIO.Readable(UnitAffectingCombat("player")) == true and AIO.Readable(UnitIsDeadOrGhost("target")) ~= true then
            -- Switch to (or create) this mob's independent fight entry — NEVER wiping other mobs!
            local fight = getOrCreateFight(key, tn, GetTime())
            comboState.activeKey = key
            comboState.enemyName = tn
            comboState.score = fight.score
            if comboState.heat > 0 then refreshComboVisual(GetTime(), false, false) end
        end
        updateRaceBars()
    end)
    AIO:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if not AIO.db.combatText.enabled then return end
        local playerAlive = (AIO.Readable(UnitIsDeadOrGhost("player")) ~= true)
        local targetExists = (AIO.Readable(UnitExists("target")) == true)
        local targetDied = targetExists and (AIO.Readable(UnitIsDeadOrGhost("target")) == true)
        -- If player survived combat and target is dead or already cleared, count as kill & always show recap!
        finalizeEnemyScore(playerAlive and (targetDied or not targetExists), true)
        finalizeAllRemainingFights(playerAlive)
        local keepTally = GetTime() < (comboState.tallyUntil or 0)
        -- Immediately clear Combo Rank, prompts & floating drops when leaving combat (keep Stage Clear tally for 2.6s if active!)
        hideComboRank(keepTally)
        for i = #raceDrops, 1, -1 do
            local d = raceDrops[i]
            d.fs:Hide()
            table.remove(raceDrops, i)
            local pool = (d.side == "LEFT") and racePoolLeft or racePoolRight
            pool[#pool + 1] = d.fs
        end
        if raceLeft then raceLeft:Hide() end
        if raceRight and not keepTally then raceRight:Hide() end
        raceState.active = false
        if raceTickerFrame then raceTickerFrame:SetScript("OnUpdate", nil) end

        local p = AIO.Theme:Get()
        local msg = (AIO.db.general.rpHeraldry ~= false) and ">> VICTORY! <<" or "LEAVING COMBAT"
        CT:ShowBanner(msg, p.success[1], p.success[2], p.success[3])
    end)

    AIO:RegisterEvent("PLAYER_XP_UPDATE", function(_, unit)
        if not AIO.db.combatText.enabled or (unit and unit ~= "player") then return end
        local cur = AIO.SafeNumber(UnitXP("player"), nil)
        if cur and lastXP and cur > lastXP then
            CT:PushFloater("+" .. AIO:FormatNumber(cur - lastXP) .. " XP", 0.72, 0.45, 1.0, 14)
        end
        if cur then lastXP = cur end
    end)

    AIO:RegisterEvent("PLAYER_LEVEL_UP", function(_, newLevel)
        if not AIO.db.combatText.enabled then return end
        local lvl = AIO.SafeNumber(newLevel, nil) or "?"
        local p = AIO.Theme:Get()
        CT:ShowBanner("* LEVEL UP! - LV." .. tostring(lvl) .. " *", p.accent[1], p.accent[2], p.accent[3], true)
        lastXP = nil
    end)

    AIO:RegisterEvent("UNIT_HEALTH", function(_, unit)
        if not AIO.db.combatText.enabled then return end
        if unit == "player" then
            local pct = sampleLowestHPForActiveFights()
            if pct ~= nil then
                raceState.inProgress = math.max(0, math.min(1, 1 - (pct / 100)))
                updateRaceBars()
                if AIO.db.combatText.showLowResourceAlerts and pct < 25 and not AIO.Readable(UnitIsDeadOrGhost("player")) then
                    local now = GetTime()
                    if now - lastLowHealthAlert > 6 then
                        lastLowHealthAlert = now
                        CT:PushFloater("LOW HEALTH!", 1.0, 0.22, 0.26, 17)
                    end
                end
            end
        elseif unit == "target" then
            local cur = AIO.SafeNumber(UnitHealth("target"), nil)
            local max = AIO.SafeNumber(UnitHealthMax("target"), nil)
            local isDead = AIO.Readable(UnitIsDeadOrGhost("target")) == true
            if isDead then
                raceState.outPct = 0
                raceState.outProgress = 1
                updateRaceBars()
                finalizeEnemyScore(true)
                if raceState.active and not raceState.winnerShown then
                    raceState.winnerShown = true
                    showRaceWinner("RIGHT", "* WIN! *", 1.0, 0.92, 0.22)
                end
            elseif cur and max and max > 0 then
                raceState.outPct = math.max(0, math.min(100, (cur / max) * 100))
                raceState.outProgress = math.max(0, math.min(1, 1 - (cur / max)))
                updateRaceBars()
            end
        end
    end)

    AIO:RegisterEvent("UNIT_POWER_UPDATE", function(_, unit)
        if not AIO.db.combatText.enabled or unit ~= "player" or not AIO.db.combatText.showLowResourceAlerts then return end
        local pType = AIO.SafeNumber(UnitPowerType("player"), nil)
        if pType ~= 0 then return end
        local cur = AIO.SafeNumber(UnitPower("player", 0), nil)
        local max = AIO.SafeNumber(UnitPowerMax("player", 0), nil)
        if cur and max and max > 0 and (cur / max) < 0.18 and AIO.Readable(UnitAffectingCombat("player")) then
            local now = GetTime()
            if now - lastLowManaAlert > 8 then
                lastLowManaAlert = now
                CT:PushFloater("LOW MANA", 0.24, 0.62, 1.0, 15)
            end
        end
    end)

    -- Secret-safe 8-Bit Damage Race + Event Feed (LEFT = DMG ON ME | RIGHT = DMG ON THEM!)
    AIO:RegisterEvent("UNIT_COMBAT", function(_, unit, action, flags, amount)
        if not AIO.db.combatText.enabled then return end
        if unit ~= "player" and unit ~= "target" then return end
        local safeAction = AIO.Readable(action)
        if not safeAction then return end
        local isCrit = (AIO.Readable(flags) == "CRITICAL")

        if unit == "player" then
            if safeAction == "WOUND" then
                raceState.inHits = raceState.inHits + 1
                for _, f in pairs(activeFights) do
                    if not f.recorded then
                        f.hitsTaken = (f.hitsTaken or 0) + 1
                    end
                end
                if AIO.IsSecret(amount) then
                    raceState.inProgress = math.min(1, raceState.inProgress + 0.08)
                    spawnRaceDrop("LEFT", amount, 1.0, isCrit and 0.18 or 0.34, 0.24, isCrit, true, false)
                elseif type(amount) == "number" and amount > 0 then
                    raceState.inTotal = raceState.inTotal + amount
                    if isCrit and comboState.score > 100 then
                        comboState.score = math.max(0, comboState.score - 100)
                    end
                    local txt = isCrit and ("* -" .. AIO:FormatNumber(amount) .. "! *") or ("-" .. AIO:FormatNumber(amount))
                    spawnRaceDrop("LEFT", txt, 1.0, isCrit and 0.18 or 0.34, 0.24, isCrit, false, false)
                end
                updateRaceBars()
            elseif safeAction == "DODGE" or safeAction == "PARRY" or safeAction == "BLOCK" or safeAction == "MISS" or safeAction == "IMMUNE" or safeAction == "RESIST" then
                spawnRaceDrop("LEFT", "* " .. safeAction .. "! *", 0.42, 0.92, 1.0, false, false, false, 15)
                addComboScore(1.2, false, nil, 150) -- Evading keeps your heat alive & awards +150 style pts!
                if AIO.db.combatText.showEventFeed then
                    CT:PushFloater(safeAction, 0.72, 0.88, 1.0, 13)
                end
            elseif safeAction == "HEAL" then
                if AIO.IsSecret(amount) then
                    spawnRaceDrop("LEFT", amount, 0.28, 0.96, 0.48, isCrit, true, true)
                elseif type(amount) == "number" and amount > 0 then
                    spawnRaceDrop("LEFT", "+" .. AIO:FormatNumber(amount) .. (isCrit and "!" or ""), 0.28, 0.96, 0.48, isCrit, false, true)
                end
            end
        elseif unit == "target" then
            if safeAction == "WOUND" then
                raceState.outHits = raceState.outHits + 1
                local boost = (pendingAbility and GetTime() <= pendingAbility.expires) and pendingAbility or nil
                if boost then pendingAbility = nil end

                local r, g, b = 1.0, isCrit and 0.92 or 0.78, isCrit and 0.14 or 0.22
                local customSz = isCrit and 25 or 18 -- punchy arcade base size
                local prefix, suffix = "", ""
                if boost and boost.kind == "SINISTER" then
                    r, g, b = 1.0, 0.74, 0.14
                    customSz = isCrit and 27 or 22
                    prefix = "> "
                    suffix = isCrit and "!" or ""
                elseif boost and boost.kind == "EVIS" then
                    local cp = boost.cp or 1
                    r, g, b = 1.0, (cp >= 4) and 0.22 or 0.42, 0.16
                    customSz = math.min(32, 19 + cp * 2 + (isCrit and 3 or 0))
                    prefix = (cp >= 4) and ("* " .. cp .. "CP ") or (cp .. "CP ")
                    suffix = (cp >= 4) and "! *" or "!"
                end

                if AIO.IsSecret(amount) then
                    raceState.outProgress = math.min(1, raceState.outProgress + (boost and boost.kind == "EVIS" and (0.06 * (boost.cp or 1)) or 0.10))
                    spawnRaceDrop("RIGHT", amount, r, g, b, isCrit or (boost and boost.kind == "EVIS" and (boost.cp or 1) >= 4), true, false, customSz)
                elseif type(amount) == "number" and amount > 0 then
                    raceState.outTotal = raceState.outTotal + amount
                    local core = AIO:FormatNumber(amount)
                    local txt
                    if prefix ~= "" or suffix ~= "" then
                        txt = prefix .. core .. suffix
                    else
                        txt = isCrit and ("* " .. core .. "! *") or core
                    end
                    spawnRaceDrop("RIGHT", txt, r, g, b, isCrit or (boost and boost.kind == "EVIS" and (boost.cp or 1) >= 3), false, false, customSz)
                end
                local pts = 1.0
                local isFin = false
                local tierBump = nil
                local basePts = (not AIO.IsSecret(amount) and type(amount) == "number" and amount > 0) and math.max(50, math.floor(amount * 0.25)) or 60
                if boost and boost.kind == "EVIS" then
                    local cp = math.max(1, math.min(5, boost.cp or 1))
                    tierBump = cp / 5 -- 5 CP Eviscerate = +1.0 full rank tier up!
                    isFin = (cp >= 4)
                    basePts = 150 * cp
                elseif boost and boost.kind == "SINISTER" then
                    pts = isCrit and 3.0 or 1.8
                    basePts = isCrit and 240 or 120
                elseif isCrit then
                    pts = 2.0
                    basePts = math.floor(basePts * 1.75)
                    if AIO.Scoring and comboState.activeKey and activeFights[comboState.activeKey] then
                        AIO.Scoring:OnTargetCrit(activeFights[comboState.activeKey], GetTime(), scoringAPI)
                    end
                end
                addComboScore(pts, isFin, tierBump, basePts)
                updateRaceBars()
            elseif safeAction == "DODGE" or safeAction == "PARRY" or safeAction == "BLOCK" or safeAction == "MISS" or safeAction == "IMMUNE" or safeAction == "RESIST" then
                spawnRaceDrop("RIGHT", safeAction, 0.72, 0.74, 0.82, false, false, false)
            end
        end
    end)

    -- Append color-matched Mob High Score to enemy unit tooltips!
    local TOOLTIP_RANK_COLORS = {
        SS = { 1.00, 0.92, 0.34 },
        S  = { 1.00, 0.26, 0.18 },
        A  = { 1.00, 0.56, 0.14 },
        B  = { 1.00, 0.86, 0.22 },
        C  = { 0.96, 0.94, 0.86 },
    }
    local function appendMobHighScoreToTooltip(tooltip)
        if not tooltip or tooltip ~= GameTooltip or tooltip._h8aScoreAdded then return end
        local unit
        if tooltip.GetUnit then
            local okU, _, u = pcall(tooltip.GetUnit, tooltip)
            if okU then unit = AIO.Readable(u) end
        end
        if not unit and AIO.Readable(UnitExists("mouseover")) == true then
            unit = "mouseover"
        end
        if not unit or AIO.Readable(UnitIsPlayer(unit)) == true then return end

        local mobName = AIO.Readable(UnitName(unit))
        if not mobName or mobName == "" then return end

        local sb = AIO:GetScoreboard()
        local entry = sb and sb[mobName]
        if not entry or (entry.bestScore or 0) <= 0 then return end

        local rank = entry.bestRank or "C"
        local rc = TOOLTIP_RANK_COLORS[rank] or TOOLTIP_RANK_COLORS.C
        tooltip._h8aScoreAdded = true
        pcall(tooltip.AddDoubleLine, tooltip,
            "H8A HS",
            string.format("%s (%s)", formatArcadeScore(entry.bestScore), rank),
            rc[1], rc[2], rc[3],
            rc[1], rc[2], rc[3]
        )
    end
    if GameTooltip and GameTooltip.HookScript then
        pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipCleared", function(self)
            self._h8aScoreAdded = nil
        end)
    end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
        pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Unit, function(tooltip)
            appendMobHighScoreToTooltip(tooltip)
        end)
    elseif GameTooltip and GameTooltip.HookScript then
        pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetUnit", function(tooltip)
            appendMobHighScoreToTooltip(tooltip)
        end)
    end

    -- Track highest-value loot dropped by each mob when looting!
    local function scanLootForBestDrop()
        if not GetNumLootItems or not GetLootSlotLink then return end
        local mobName
        if AIO.Readable(UnitExists("target")) == true and AIO.Readable(UnitIsDeadOrGhost("target")) == true then
            mobName = AIO.Readable(UnitName("target"))
        end
        if (not mobName or mobName == "") then mobName = lastKilledEnemyName end
        if not mobName or mobName == "" then return end

        local n = AIO.SafeNumber(GetNumLootItems(), 0) or 0
        for slot = 1, n do
            local okL, link = pcall(GetLootSlotLink, slot)
            if okL and link and not AIO.IsSecret(link) and type(link) == "string" then
                local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
                if getInfo then
                    local okI, itemName, _, quality, _, _, _, _, _, _, _, sellPrice = pcall(getInfo, link)
                    if okI and itemName and not AIO.IsSecret(itemName) then
                        local price = AIO.SafeNumber(sellPrice, 0) or 0
                        if price > 0 then
                            AIO:RecordEnemyLoot(mobName, itemName, link, price, AIO.SafeNumber(quality, 1))
                        end
                    end
                end
            end
        end
    end
    AIO:RegisterEvent("LOOT_READY", scanLootForBestDrop)
    AIO:RegisterEvent("LOOT_OPENED", scanLootForBestDrop)

    -- Live In-Combat Modifier Pop Feed (+STEALTH x1.1!, +5CP FINISHER!, +SHATTER x1.15!, etc.)
    local function showModifierPop(label, r, g, b)
        if not (AIO.db and AIO.db.combatText and AIO.db.combatText.enabled and AIO.db.combatText.damageRace ~= false) then return end
        ensureRaceLanes()
        if not raceRight or not raceRight.ModPopText then return end
        local fs = raceRight.ModPopText
        local tok = (fs._popTok or 0) + 1
        fs._popTok = tok

        raceRight:SetAlpha(1)
        raceRight:Show()
        AIO.Theme:StyleDisplayFont(fs, 14, "THICKOUTLINE")
        fs:SetTextColor(1, 1, 1, 1)
        fs:SetText(label or "")
        fs:ClearAllPoints()
        fs:SetPoint("BOTTOM", raceRight.ScoreText, "TOP", 0, 5)
        fs:SetAlpha(1)
        fs:Show()

        C_Timer.After(0.065, function()
            if fs._popTok ~= tok then return end
            AIO.Theme:StyleDisplayFont(fs, 11, "THICKOUTLINE")
            fs:SetTextColor(r or 1.0, g or 0.88, b or 0.24, 1)
            fs:ClearAllPoints()
            fs:SetPoint("BOTTOM", raceRight.ScoreText, "TOP", 0, 8)
        end)
        C_Timer.After(1.30, function()
            if fs._popTok ~= tok then return end
            fs:SetAlpha(0.35)
        end)
        C_Timer.After(1.45, function()
            if fs._popTok ~= tok then return end
            fs:SetAlpha(1.0)
        end)
        C_Timer.After(1.60, function()
            if fs._popTok ~= tok then return end
            fs:Hide()
        end)
    end

    -- Track Combo Points continuously so finishers know exact CP even if WoW spends them before UNIT_SPELLCAST_SUCCEEDED!
    local function cacheCP()
        local cp = readCurrentComboPoints()
        if cp > 0 then lastKnownCP = cp end
    end
    AIO:RegisterEvent("UNIT_POWER_FREQUENT", function(_, u) if u == "player" then cacheCP() end end)
    AIO:RegisterEvent("UNIT_POWER_UPDATE", function(_, u) if u == "player" then cacheCP() end end)

    -- Modular Scoring API bridge passed into Scoring/*.lua class modules!
    scoringAPI = {
        PopMod = showModifierPop,
        AddScore = function(pts, isFin, tierBump, basePts)
            addComboScore(pts, isFin, tierBump, basePts)
        end,
        ConsumeCP = function()
            local curCP = readCurrentComboPoints()
            local usedCP = (curCP > 0) and curCP or math.max(1, lastKnownCP)
            lastKnownCP = 0
            return usedCP
        end,
        SetPendingAbility = function(kind, cp, dur)
            pendingAbility = { kind = kind, cp = cp, expires = GetTime() + (dur or 0.60) }
        end,
        TriggerCCFreeze = function(dur, label, bonusPts)
            local now = GetTime()
            comboState.frozenUntil = math.max(comboState.frozenUntil or 0, now + (dur or 4.0))
            comboState.lastHitTime = now
            if AIO.db.combatText.damageRace ~= false then
                ensureRaceLanes()
                local key, tName = getCurrentTargetKeyAndName()
                if key then
                    local fight = getOrCreateFight(key, tName, now)
                    comboState.activeKey = key
                    comboState.enemyName = tName
                    if bonusPts and bonusPts > 0 then
                        fight.rawPoints = (fight.rawPoints or 0) + bonusPts
                    end
                    local sc, mod = computeLiveScoreAndMod(fight, now)
                    fight.score = sc
                    comboState.score = sc
                    comboState.liveMod = mod
                end
                if comboState.heat < COMBO_RANKS[1].minHeat then
                    comboState.heat = COMBO_RANKS[1].minHeat + 1.0
                end
                spawnRaceDrop("RIGHT", label or "* CC FREEZE! *", 0.28, 0.92, 1.00, true, false, false, 16)
                refreshComboVisual(now, false, false)
            end
        end,
        TriggerCooldownPop = function(label, r, g, b)
            local uf = AIO:GetModule("UnitFrames")
            local pf = uf and uf.Frames and uf.Frames.player
            if AIO.FX and pf then
                AIO.FX:RogueCooldownPop(pf, pf.PortraitChamber, label, r, g, b)
            end
            if AIO.db.combatText.damageRace ~= false then
                spawnRaceDrop("RIGHT", label, r, g, b, true, false, false, 16)
            end
        end,
        TriggerSinisterFX = function()
            local uf = AIO:GetModule("UnitFrames")
            local tf = uf and uf.Frames and uf.Frames.target
            if AIO.FX and tf then
                AIO.FX:SinisterStrikeHit(tf, tf.PortraitChamber)
            end
            local np = AIO:GetModule("Nameplates")
            local npBorder = np and np.GetTargetPlateBorder and np:GetTargetPlateBorder()
            if AIO.FX and npBorder then
                AIO.FX:SinisterStrikeHit(npBorder)
            end
        end,
        TriggerEviscerateFX = function(usedCP)
            local uf = AIO:GetModule("UnitFrames")
            local tf = uf and uf.Frames and uf.Frames.target
            if AIO.FX and tf then
                AIO.FX:EviscerateFinisher(tf, tf.PortraitChamber, usedCP)
            end
            local np = AIO:GetModule("Nameplates")
            local npBorder = np and np.GetTargetPlateBorder and np:GetTargetPlateBorder()
            if AIO.FX and npBorder and AIO.FX.NameplateEviscerate then
                AIO.FX:NameplateEviscerate(npBorder, usedCP)
            end
        end,
    }

    if AIO.Scoring then
        AIO.Scoring:InitActiveClass(scoringAPI)
    end

    -- Track whether Target is casting/channeling so CC or Interrupting a cast awards INTERRUPT x1.1!
    local targetCastingActive = false
    local targetCastGraceUntil = 0

    local function isTargetCurrentlyCasting(now)
        if targetCastingActive or now <= targetCastGraceUntil then return true end
        if UnitCastingInfo then
            local ok, n = pcall(UnitCastingInfo, "target")
            if ok and n ~= nil then return true end
        end
        if UnitChannelInfo then
            local ok, n = pcall(UnitChannelInfo, "target")
            if ok and n ~= nil then return true end
        end
        return false
    end

    AIO:RegisterEvent("UNIT_SPELLCAST_START", function(_, u)
        if u == "target" then targetCastingActive = true; targetCastGraceUntil = GetTime() + 10.0 end
    end)
    AIO:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START", function(_, u)
        if u == "target" then targetCastingActive = true; targetCastGraceUntil = GetTime() + 10.0 end
    end)
    AIO:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED", function(_, u)
        if u == "target" then targetCastingActive = false; targetCastGraceUntil = GetTime() + 0.80 end
    end)
    AIO:RegisterEvent("UNIT_SPELLCAST_STOP", function(_, u)
        if u == "target" then targetCastingActive = false; targetCastGraceUntil = GetTime() + 0.55 end
    end)
    AIO:RegisterEvent("UNIT_SPELLCAST_FAILED", function(_, u)
        if u == "target" then targetCastingActive = false; targetCastGraceUntil = GetTime() + 0.55 end
    end)
    AIO:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP", function(_, u)
        if u == "target" then targetCastingActive = false; targetCastGraceUntil = GetTime() + 0.55 end
    end)
    AIO:RegisterEvent("PLAYER_TARGET_CHANGED", function()
        targetCastingActive = false
        targetCastGraceUntil = 0
        if UnitCastingInfo then
            local ok, n = pcall(UnitCastingInfo, "target")
            if ok and n ~= nil then targetCastingActive = true; targetCastGraceUntil = GetTime() + 10.0 end
        end
        if (not targetCastingActive) and UnitChannelInfo then
            local ok, n = pcall(UnitChannelInfo, "target")
            if ok and n ~= nil then targetCastingActive = true; targetCastGraceUntil = GetTime() + 10.0 end
        end
    end)

    -- Delegate spell-driven combat juice & scoring cleanly to Scoring/<Class>.lua!
    AIO:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, _, spellID)
        if unit ~= "player" or not AIO.db.combatText.enabled then return end
        local sName = getSpellNameSafe(spellID)
        if not sName or not AIO.Scoring then return end
        if sName == "stealth" or sName == "prowl" then return end

        local now = GetTime()
        local inCombat = (AIO.Readable(UnitAffectingCombat("player")) == true)
        local key, tName = getCurrentTargetKeyAndName()
        local fight = (key and activeFights[key]) or (comboState.activeKey and activeFights[comboState.activeKey])
        if (not fight) and key and (inCombat or sName == "cheap shot" or sName == "ambush" or sName == "garrote" or sName == "sap" or sName == "ravage" or sName == "pounce") then
            fight = getOrCreateFight(key, tName, now)
        end

        -- Universal INTERRUPT x1.1 modifier when using ANY CC or Interrupt while target is casting!
        local didInterrupt = false
        if AIO.Scoring:IsInterruptOrCC(sName) and isTargetCurrentlyCasting(now) then
            didInterrupt = true
            targetCastingActive = false
            targetCastGraceUntil = 0
            if fight then
                AIO.Scoring:GrantBonus(fight, 1.10, "INTERRUPT", scoringAPI, { 0.28, 0.96, 1.00 })
                addComboScore(2.0, true, 0.25, 250)
            end
        end

        scoringAPI.DidInterruptCast = didInterrupt
        AIO.Scoring:OnSpellCast(fight, sName, now, scoringAPI)
        scoringAPI.DidInterruptCast = false
    end)
end

function CT:Refresh()
    local enabled = AIO.db.combatText.enabled ~= false
    local raceOn = enabled and (AIO.db.combatText.damageRace ~= false)
    if AIO.Mover then
        AIO.Mover:SetEnabled("CombatBanner", enabled)
        AIO.Mover:SetEnabled("CombatFeed", enabled)
        AIO.Mover:SetEnabled("DamageRaceLeft", raceOn)
        AIO.Mover:SetEnabled("DamageRaceRight", raceOn)
    end
    if not enabled then
        if bannerFrame then bannerFrame:Hide() end
        if raceLeft then raceLeft:Hide() end
        if raceRight then raceRight:Hide() end
        return
    end
    if not bannerFrame then
        self:Init()
        return
    end
    ensureRaceLanes()
    if not raceOn then
        if raceLeft then raceLeft:Hide() end
        if raceRight then raceRight:Hide() end
    end
    self:ApplyCVars()
end
