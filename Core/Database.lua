local _, AIO = ...

AIO.Defaults = {
    general = {
        theme = "ClassicWoW8Bit",
        barTexture = "Bar_Pixel_Tactile",
        stoneTexture = true,
        fontMode = "PixelRPG", -- "PixelRPG", "ArcadeBold", "Classic"
        globalPixelFont = false, -- Standalone Unit Frames: NEVER override Blizzard global UI fonts!
        monochromeFont = true,
        scanlines = true,
        fullScreenCRT = false,
        fontSizeScale = 1.0,
        panelAlpha = 1.0,
        showShadows = true,
        ornateCorners = true,
        rpHeraldry = true,
        gameMenuButton = true,
        debug = false,
    },
    fx = {
        hitFlash        = true,
        fxIntensity     = 1.0,
        sparkleBursts   = true,
        livingPortraits = true,
        animatedSparks  = true,
        comboFlames     = true,
        targetBlink     = true,
        typewriter      = true,
        menuPop         = true,
        sfxEnabled      = false, -- Optional 8-Bit Chiptune SFX Pack (OFF by default)
        sfxChannel      = "SFX",
    },
    unitFrames = {
        enabled = true,
        hideBlizzard = true,
        classColorHealth = false,
        showPowerBar = true,
        smoothBars = true,
        damageTrail = true,
        portraitStyle = "2D", -- "2D" (2D Pixel Portrait), "3D", "Off"
        portrait2DFilter = "CRTColor", -- "TruePixel", "GameBoy", "RetroWash", "CRTColor", "Clean"
        portraitPixelRes = 24, -- 8, 12, 16, 24, or 32 true pixel mosaic resolution
        classicMedallion = true,
        showEliteDragon = true,
        showPixelHearts = true,
        showLowHealthVignette = true,
        lowHealthThreshold = 0.30,
        scale = 1.0,
        secondaryScale = 1.0, -- TargetTarget & Focus
        castbarScale = 1.0,
        portraitRingScale = 1.0,
        portraitRingX = 0,
        portraitRingY = 0,
        levelFontSize = 9,
        levelBadgeX = 0,
        levelBadgeY = 0,
        player = { width = 258, height = 52, powerHeight = 13, fontSize = 12, classPowerHeight = 10, showClassPower = true },
        target = {
            width = 258, height = 52, powerHeight = 13, fontSize = 12, showAuras = true,
            auraSize = 22, auraAnchor = "TOPLEFT", auraX = 2, auraY = 8, auraPerLine = 6, auraMaxLines = 3,
            auraBuffsOutOfCombatOnly = false,
        },
        targettarget = { enabled = true, width = 142, height = 30 },
        focus = { enabled = true, width = 196, height = 38 },
    },
    combatText = {
        enabled = true,
        preset = "CrispPop",
        worldTextScale = 1.38,
        showDamage = true,
        showPeriodic = true,
        showHealing = true,
        showPetDamage = true,
        floatMode = 1,
        directionalScale = 0.0,
        showEventFeed = true,
        showCombatBanners = true,
        showLowResourceAlerts = true,
        damageRace = true,
        raceScale = 1.0,
        hideBlizzWorldText = true,
    },
    nameplates = {
        enabled = true,
        fontSize = 11,
        damageTrail = true,
        targetArrows = true,
        targetBlink = true,
        skinCastbar = true,
        globalScale = 1.0,
        selectedScale = 1.15,
    },
    movers = {},
}

local function deepCopy(src)
    if type(src) ~= "table" then return src end
    local dst = {}
    for k, v in pairs(src) do
        dst[k] = deepCopy(v)
    end
    return dst
end

local function mergeDefaults(dst, defaults)
    if type(dst) ~= "table" then dst = {} end
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then
                dst[k] = deepCopy(v)
            else
                mergeDefaults(dst[k], v)
            end
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end

function AIO:InitDatabase()
    if type(Humble8BitArcadeDB) ~= "table" then
        Humble8BitArcadeDB = {}
    end
    if type(Humble8BitArcadeCharDB) ~= "table" then
        Humble8BitArcadeCharDB = {}
    end

    if not Humble8BitArcadeDB.profiles then
        Humble8BitArcadeDB.profiles = {
            Default = deepCopy(AIO.Defaults),
        }
    end
    if not Humble8BitArcadeCharDB.profileName then
        Humble8BitArcadeCharDB.profileName = "Default"
    end

    local pname = Humble8BitArcadeCharDB.profileName
    if not Humble8BitArcadeDB.profiles[pname] then
        Humble8BitArcadeDB.profiles[pname] = deepCopy(AIO.Defaults)
    end

    Humble8BitArcadeDB.profiles[pname] = mergeDefaults(Humble8BitArcadeDB.profiles[pname], AIO.Defaults)
    -- Standalone guarantee: never override Blizzard's global UI fonts
    Humble8BitArcadeDB.profiles[pname].general.globalPixelFont = false
    -- Migrate removed static "Pixel" sprite portrait mode to "2D" Pixel Portrait
    if Humble8BitArcadeDB.profiles[pname].unitFrames.portraitStyle == "Pixel" then
        Humble8BitArcadeDB.profiles[pname].unitFrames.portraitStyle = "2D"
    end
    if type(Humble8BitArcadeDB.scoreboard) ~= "table" then
        Humble8BitArcadeDB.scoreboard = {}
    end
    if type(Humble8BitArcadeDB.multiScoreboard) ~= "table" then
        Humble8BitArcadeDB.multiScoreboard = {}
    end
    if type(Humble8BitArcadeDB.groupScoreboard) ~= "table" then
        Humble8BitArcadeDB.groupScoreboard = {}
    end
    if type(Humble8BitArcadeDB.groupMultiScoreboard) ~= "table" then
        Humble8BitArcadeDB.groupMultiScoreboard = {}
    end
    if type(Humble8BitArcadeDB.pvpScoreboard) ~= "table" then
        Humble8BitArcadeDB.pvpScoreboard = {}
    end
    AIO.db = Humble8BitArcadeDB.profiles[pname]
    AIO.charDB = Humble8BitArcadeCharDB
end

local SCOREBOARD_KEYS = {
    single       = "scoreboard",
    multi        = "multiScoreboard",
    group_single = "groupScoreboard",
    group_multi  = "groupMultiScoreboard",
    pvp          = "pvpScoreboard",
}

function AIO:GetScoreboard(mode)
    if type(Humble8BitArcadeDB) ~= "table" then Humble8BitArcadeDB = {} end
    local dbKey = SCOREBOARD_KEYS[mode] or "scoreboard"
    if type(Humble8BitArcadeDB[dbKey]) ~= "table" then Humble8BitArcadeDB[dbKey] = {} end
    return Humble8BitArcadeDB[dbKey]
end

function AIO:RecordEnemyScore(enemyName, score, peakRank, durationSec, isKill, hitsTaken, modeOrIsMulti, foeCount, pullMobs, pvpInfo)
    if not enemyName or enemyName == "" or AIO.IsSecret(enemyName) then return false end
    score = math.floor(tonumber(score) or 0)
    if score <= 0 then return false end

    local mode
    if type(modeOrIsMulti) == "string" and SCOREBOARD_KEYS[modeOrIsMulti] then
        mode = modeOrIsMulti
    else
        mode = (modeOrIsMulti == true) and "multi" or "single"
    end
    local isMulti = (mode == "multi" or mode == "group_multi")
    local isPvP = (mode == "pvp")

    local hits = (type(hitsTaken) == "number") and math.max(0, math.floor(hitsTaken)) or nil
    local cleanDur = (type(durationSec) == "number" and durationSec >= 0) and math.max(0.1, durationSec) or nil
    local foes = (isMulti and math.max(2, math.floor(tonumber(foeCount) or 2))) or 1
    local mobsCopy = nil
    if isMulti and type(pullMobs) == "table" and #pullMobs > 0 then
        mobsCopy = {}
        for i = 1, #pullMobs do
            mobsCopy[i] = tostring(pullMobs[i])
        end
    end

    local sb = self:GetScoreboard(mode)
    local entry = sb[enemyName]
    local isNewRecord = false
    local wasRevenge = false
    if not entry then
        entry = {
            name = enemyName,
            bestScore = score,
            bestRank = peakRank or "C",
            kills = isKill and 1 or 0,
            losses = isPvP and 0 or nil,
            rival = isPvP and false or nil,
            revengeKills = isPvP and 0 or nil,
            fastestSec = (isKill and cleanDur) or nil,
            minHitsTaken = (isKill and hits) or nil,
            maxHitsTaken = hits,
            maxFoes = isMulti and foes or nil,
            bestPullMobs = mobsCopy,
            lastPullMobs = mobsCopy,
            pvpClass = isPvP and pvpInfo and pvpInfo.classFile or nil,
            pvpClassName = isPvP and pvpInfo and pvpInfo.className or nil,
            pvpLevel = isPvP and pvpInfo and pvpInfo.level or nil,
            lastScore = score,
            lastDate = date and date("%m/%d") or "",
        }
        sb[enemyName] = entry
        isNewRecord = true
    else
        if score > (entry.bestScore or 0) then
            entry.bestScore = score
            entry.bestRank = peakRank or entry.bestRank or "C"
            if mobsCopy then entry.bestPullMobs = mobsCopy end
            isNewRecord = true
        elseif mobsCopy and not entry.bestPullMobs then
            entry.bestPullMobs = mobsCopy
        end
        if isPvP and pvpInfo then
            if pvpInfo.classFile then entry.pvpClass = pvpInfo.classFile end
            if pvpInfo.className then entry.pvpClassName = pvpInfo.className end
            if pvpInfo.level ~= nil then entry.pvpLevel = pvpInfo.level end
        end
        if mobsCopy then entry.lastPullMobs = mobsCopy end
        if isMulti and foes > (entry.maxFoes or 0) then
            entry.maxFoes = foes
        end
        if hits ~= nil and (entry.maxHitsTaken == nil or hits > entry.maxHitsTaken) then
            entry.maxHitsTaken = hits
        end
        if isKill then
            entry.kills = (entry.kills or 0) + 1
            if isPvP and entry.rival then
                entry.rival = false
                entry.revengeKills = (entry.revengeKills or 0) + 1
                wasRevenge = true
            end
            if cleanDur and (not entry.fastestSec or cleanDur < entry.fastestSec) then
                entry.fastestSec = cleanDur
            end
            if hits ~= nil and (entry.minHitsTaken == nil or hits < entry.minHitsTaken) then
                entry.minHitsTaken = hits
            end
        end
        entry.lastScore = score
        entry.lastDate = date and date("%m/%d") or ""
    end
    AIO:FireCallback("SCOREBOARD_UPDATED")
    return isNewRecord, entry, wasRevenge
end

function AIO:RecordPvPLoss(enemyName, pvpInfo)
    if not enemyName or enemyName == "" or AIO.IsSecret(enemyName) then return nil end
    local sb = self:GetScoreboard("pvp")
    local entry = sb[enemyName]
    if not entry then
        entry = {
            name = enemyName,
            bestScore = 0,
            bestRank = "-",
            kills = 0,
            losses = 1,
            rival = true,
            revengeKills = 0,
            pvpClass = pvpInfo and pvpInfo.classFile or nil,
            pvpClassName = pvpInfo and pvpInfo.className or nil,
            pvpLevel = pvpInfo and pvpInfo.level or nil,
            lastScore = 0,
            lastDate = date and date("%m/%d") or "",
        }
        sb[enemyName] = entry
    else
        entry.losses = (entry.losses or 0) + 1
        entry.rival = true
        if pvpInfo then
            if pvpInfo.classFile then entry.pvpClass = pvpInfo.classFile end
            if pvpInfo.className then entry.pvpClassName = pvpInfo.className end
            if pvpInfo.level ~= nil then entry.pvpLevel = pvpInfo.level end
        end
        entry.lastDate = date and date("%m/%d") or ""
    end
    AIO:FireCallback("SCOREBOARD_UPDATED")
    return entry
end

function AIO:IsPvPRival(enemyName)
    if not enemyName or enemyName == "" or AIO.IsSecret(enemyName) then return false, nil end
    local sb = self:GetScoreboard("pvp")
    local entry = sb and sb[enemyName]
    return (entry and entry.rival == true) or false, entry
end

function AIO:RecordEnemyLoot(enemyName, itemName, itemLink, copperVal, quality, modeOrIsMulti)
    if not enemyName or enemyName == "" or AIO.IsSecret(enemyName) then return false end
    copperVal = math.floor(tonumber(copperVal) or 0)
    if copperVal <= 0 or not itemName or itemName == "" then return false end

    local primaryMode
    if type(modeOrIsMulti) == "string" and SCOREBOARD_KEYS[modeOrIsMulti] then
        primaryMode = modeOrIsMulti
    else
        primaryMode = (modeOrIsMulti == true) and "multi" or "single"
    end

    local function applyLoot(sb, createIfMissing)
        local entry = sb[enemyName]
        if not entry then
            if not createIfMissing then return false end
            entry = {
                name = enemyName,
                bestScore = 0,
                bestRank = "C",
                kills = 0,
            }
            sb[enemyName] = entry
        end
        if copperVal > (entry.bestLootValue or 0) then
            entry.bestLootValue = copperVal
            entry.bestLootName = itemName
            entry.bestLootLink = itemLink
            entry.bestLootQuality = tonumber(quality) or 1
            return true
        end
        return false
    end

    local anyUpdated = applyLoot(self:GetScoreboard(primaryMode), true)
    -- Also update best loot on any other board where this mob is already indexed
    for m in pairs(SCOREBOARD_KEYS) do
        if m ~= primaryMode then
            if applyLoot(self:GetScoreboard(m), false) then
                anyUpdated = true
            end
        end
    end
    if anyUpdated then
        AIO:FireCallback("SCOREBOARD_UPDATED")
        return true
    end
    return false
end

function AIO:ClearScoreboard(mode)
    if type(Humble8BitArcadeDB) == "table" then
        local dbKey = mode and SCOREBOARD_KEYS[mode]
        if dbKey then
            Humble8BitArcadeDB[dbKey] = {}
        else
            for _, k in pairs(SCOREBOARD_KEYS) do
                Humble8BitArcadeDB[k] = {}
            end
        end
    end
    AIO:FireCallback("SCOREBOARD_UPDATED")
end

function AIO:GetProfileName()
    return (AIO.charDB and AIO.charDB.profileName) or "Default"
end

function AIO:GetProfileList()
    local list = {}
    if Humble8BitArcadeDB and Humble8BitArcadeDB.profiles then
        for name in pairs(Humble8BitArcadeDB.profiles) do
            list[#list + 1] = name
        end
    end
    table.sort(list)
    return list
end

function AIO:CreateProfile(name, cloneCurrent)
    name = strtrim(tostring(name or ""))
    if name == "" then
        AIO:Print("|cFFFF5555Enter a valid profile name.|r")
        return false
    end
    if Humble8BitArcadeDB.profiles[name] then
        AIO:Print("Profile |cFFFFFFFF" .. name .. "|r already exists - switching to it.")
        self:SwitchProfile(name)
        return true
    end
    if cloneCurrent and AIO.db then
        Humble8BitArcadeDB.profiles[name] = mergeDefaults(deepCopy(AIO.db), AIO.Defaults)
    else
        Humble8BitArcadeDB.profiles[name] = deepCopy(AIO.Defaults)
    end
    Humble8BitArcadeCharDB.profileName = name
    AIO.db = Humble8BitArcadeDB.profiles[name]
    AIO:RefreshAll()
    AIO:Print("Created and activated profile: |cFFFFFFFF" .. name .. "|r")
    return true
end

function AIO:SwitchProfile(name)
    if not name or name == "" then return end
    if not Humble8BitArcadeDB.profiles[name] then
        Humble8BitArcadeDB.profiles[name] = deepCopy(AIO.Defaults)
    else
        Humble8BitArcadeDB.profiles[name] = mergeDefaults(Humble8BitArcadeDB.profiles[name], AIO.Defaults)
    end
    Humble8BitArcadeCharDB.profileName = name
    AIO.db = Humble8BitArcadeDB.profiles[name]
    AIO:RefreshAll()
    AIO:Print("Switched to profile: |cFFFFFFFF" .. name .. "|r")
end

function AIO:CopyProfile(sourceName)
    if not Humble8BitArcadeDB.profiles[sourceName] then return end
    local cur = AIO:GetProfileName()
    if cur == sourceName then return end
    Humble8BitArcadeDB.profiles[cur] = mergeDefaults(deepCopy(Humble8BitArcadeDB.profiles[sourceName]), AIO.Defaults)
    AIO.db = Humble8BitArcadeDB.profiles[cur]
    AIO:RefreshAll()
    AIO:Print("Copied settings from |cFFFFFFFF" .. sourceName .. "|r into |cFFFFFFFF" .. cur .. "|r.")
end

function AIO:DeleteProfile(name)
    if not name or name == "Default" then
        AIO:Print("|cFFFF5555Cannot delete the Default profile.|r")
        return false
    end
    if not Humble8BitArcadeDB.profiles[name] then return false end
    if AIO:GetProfileName() == name then
        Humble8BitArcadeCharDB.profileName = "Default"
        AIO.db = mergeDefaults(Humble8BitArcadeDB.profiles.Default, AIO.Defaults)
    end
    Humble8BitArcadeDB.profiles[name] = nil
    AIO:RefreshAll()
    AIO:Print("Deleted profile: |cFFFFFFFF" .. name .. "|r")
    return true
end

function AIO:ResetProfile()
    local cur = AIO:GetProfileName()
    Humble8BitArcadeDB.profiles[cur] = deepCopy(AIO.Defaults)
    AIO.db = Humble8BitArcadeDB.profiles[cur]
    AIO:RefreshAll()
    AIO:Print("Profile |cFFFFFFFF" .. cur .. "|r reset to defaults.")
end

function AIO:RefreshAll()
    if AIO.Theme and AIO.Theme.Broadcast then
        -- Pass true so modules don't run Refresh() twice (once via ApplyTheme and again below)
        AIO.Theme:Broadcast(true)
    end
    if AIO.Mover and AIO.Mover.ApplyAll then
        AIO.Mover:ApplyAll()
    end
    for i = 1, #AIO.ModuleOrder do
        local mod = AIO.Modules[AIO.ModuleOrder[i]]
        if mod and mod.Refresh then
            local ok, err = pcall(mod.Refresh, mod)
            if not ok then
                AIO:DebugError("Refresh [" .. mod.Name .. "]: " .. tostring(err))
            end
        end
    end
    AIO:FireCallback("PROFILE_OR_SETTINGS_CHANGED")
end
