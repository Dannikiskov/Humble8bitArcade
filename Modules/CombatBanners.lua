local _, AIO = ...
local CB = AIO:RegisterModule("CombatBanners")
AIO.CombatBanners = CB

-- World Combat Text CVars, Motion Presets, Combat State Banners, Personal Event Feed,
-- XP / Level-Up Announcements & Low-Resource Alerts.
CB.Presets = {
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

function CB:ApplyCVars()
    if not (AIO.db and AIO.db.combatText and AIO.db.combatText.enabled) then return end
    local db = AIO.db.combatText
    local pr = self.Presets[db.preset] or self.Presets.CrispPop

    AIO:DeferOutOfCombat("ct_cvars", function()
        local hideWorld = (db.hideBlizzWorldText ~= false) and (db.damageRace ~= false)
        local dmg = (not hideWorld and db.showDamage) and "1" or "0"
        local per = (not hideWorld and db.showPeriodic) and "1" or "0"
        local heal = (not hideWorld and db.showHealing) and "1" or "0"
        local pet = (not hideWorld and db.showPetDamage) and "1" or "0"

        AIO:SetCVarSafe("floatingCombatTextCombatDamage_v2", dmg)
        AIO:SetCVarSafe("floatingCombatTextCombatLogPeriodicSpells_v2", per)
        AIO:SetCVarSafe("floatingCombatTextCombatHealing_v2", heal)
        AIO:SetCVarSafe("floatingCombatTextPetMeleeDamage_v2", pet)
        AIO:SetCVarSafe("floatingCombatTextPetSpellDamage_v2", pet)

        AIO:SetCVarSafe("floatingCombatTextCombatDamage", dmg)
        AIO:SetCVarSafe("floatingCombatTextCombatLogPeriodicSpells", per)
        AIO:SetCVarSafe("floatingCombatTextCombatHealing", heal)

        AIO:SetCVarSafe("WorldTextScale", string.format("%.2f", db.worldTextScale or pr.worldTextScale))
        AIO:SetCVarSafe("WorldTextRampDuration", string.format("%.2f", pr.rampDuration))
        AIO:SetCVarSafe("WorldTextGravity", string.format("%.2f", pr.gravity))
        AIO:SetCVarSafe("floatingCombatTextFloatMode", tostring(db.floatMode or pr.floatMode))
        AIO:SetCVarSafe("floatingCombatTextCombatDamageDirectionalScale", string.format("%.2f", db.directionalScale or pr.directionalScale))
    end)
end

function CB:ApplyPreset(key)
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

local function getBannerTextYOffset()
    if AIO.Theme and AIO.Theme.FontDisplay == AIO.Theme.FontPaths.Arcade8Bit then
        return -3
    end
    return -1
end

local function buildBanner()
    if bannerFrame then return bannerFrame end
    bannerFrame = CreateFrame("Frame", "H8ACombatBanner", UIParent)
    bannerFrame:SetSize(300, 36)
    bannerFrame:SetFrameStrata("HIGH")
    AIO.Theme:StylePanel(bannerFrame, { accentRim = true, alpha = 0.88 })
    bannerFrame._aioCustomBorder = true

    local icon = bannerFrame:CreateTexture(nil, "OVERLAY")
    icon._aioKeep = true
    icon:SetSize(18, 18)
    icon:SetPoint("LEFT", bannerFrame, "LEFT", 14, 0)
    icon:SetTexture(AIO.Theme:Media("Icon_Combat"))
    bannerFrame.Icon = icon

    local iconR = bannerFrame:CreateTexture(nil, "OVERLAY")
    iconR._aioKeep = true
    iconR:SetSize(18, 18)
    iconR:SetPoint("RIGHT", bannerFrame, "RIGHT", -14, 0)
    iconR:SetTexture(AIO.Theme:Media("Icon_Combat"))
    iconR:SetTexCoord(1, 0, 0, 1)
    bannerFrame.IconRight = iconR

    local txt = bannerFrame:CreateFontString(nil, "OVERLAY")
    txt:SetPoint("CENTER", bannerFrame, "CENTER", 0, getBannerTextYOffset())
    txt:SetJustifyH("CENTER")
    txt:SetJustifyV("MIDDLE")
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

function CB:ShowBanner(text, r, g, b, isLevelUp)
    if not (AIO.db and AIO.db.combatText and AIO.db.combatText.showCombatBanners) then return end
    local bf = buildBanner()
    bf.Text:ClearAllPoints()
    bf.Text:SetPoint("CENTER", bf, "CENTER", 0, getBannerTextYOffset())
    bf.Text:SetTextColor(r, g, b, 1)
    bf.Icon:SetVertexColor(r, g, b, 1)
    if bf.IconRight then bf.IconRight:SetVertexColor(r, g, b, 1) end
    AIO.Theme:SetBorderColor(bf, r, g, b, 1.0, true)
    bf.Anim:Stop()
    bf:SetAlpha(1)
    bf:Show()
    bf.Text:SetText(text)
    local textW = bf.Text:GetStringWidth() or 0
    bf:SetWidth(math.max(280, math.floor(textW + 84)))
    bf.Anim:Play()
    if AIO.FX then
        AIO.FX:MenuPop(bf)
        AIO.FX:Typewriter(bf.Text, text, { speed = 0.022, cursor = "_" })
        if isLevelUp then
            AIO.FX:TriggerLevelUpFanfare(bf)
        end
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
    if #activeFloaters == 0 then
        self:SetScript("OnUpdate", nil)
    end
end

local function buildFeedFrame()
    if feedFrame then return feedFrame end
    feedFrame = CreateFrame("Frame", "H8ACombatFeed", UIParent)
    feedFrame:SetSize(260, 140)
    feedFrame:SetFrameStrata("MEDIUM")
    AIO.Mover:Register("CombatFeed", feedFrame, "Combat & Event Feed", { "CENTER", "CENTER", 0, 105 })
    return feedFrame
end

function CB:PushFloater(text, r, g, b, size, isSecretPassThrough)
    if not (AIO.db and AIO.db.combatText and AIO.db.combatText.showEventFeed) then return end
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

function CB:Init()
    if not (AIO.db and AIO.db.combatText and AIO.db.combatText.enabled) then return end
    self:ApplyCVars()
    buildBanner()
    buildFeedFrame()
    lastXP = AIO.SafeNumber(UnitXP("player"), nil)

    AIO:RegisterEvent("PLAYER_XP_UPDATE", function(_, unit)
        if not AIO.db.combatText.enabled or (unit and unit ~= "player") then return end
        local cur = AIO.SafeNumber(UnitXP("player"), nil)
        if cur and lastXP and cur > lastXP then
            CB:PushFloater("+" .. AIO:FormatNumber(cur - lastXP) .. " XP", 0.72, 0.45, 1.0, 14)
        end
        if cur then lastXP = cur end
    end)

    AIO:RegisterEvent("PLAYER_LEVEL_UP", function(_, newLevel)
        if not AIO.db.combatText.enabled then return end
        local lvl = AIO.SafeNumber(newLevel, nil) or "?"
        local p = AIO.Theme:Get()
        CB:ShowBanner("* LEVEL UP! - LV." .. tostring(lvl) .. " *", p.accent[1], p.accent[2], p.accent[3], true)
        lastXP = nil
    end)

    AIO:RegisterEvent("UNIT_HEALTH", function(_, unit)
        if unit ~= "player" or not AIO.db.combatText.enabled or not AIO.db.combatText.showLowResourceAlerts then return end
        local pct = getPlayerHPPct()
        if pct ~= nil and pct < 25 and not AIO.Readable(UnitIsDeadOrGhost("player")) then
            local now = GetTime()
            if now - lastLowHealthAlert > 6 then
                lastLowHealthAlert = now
                CB:PushFloater("LOW HEALTH!", 1.0, 0.22, 0.26, 17)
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
                CB:PushFloater("LOW MANA", 0.24, 0.62, 1.0, 15)
            end
        end
    end)
end

function CB:Refresh()
    local enabled = AIO.db and AIO.db.combatText and AIO.db.combatText.enabled ~= false
    if AIO.Mover then
        AIO.Mover:SetEnabled("CombatBanner", enabled)
        AIO.Mover:SetEnabled("CombatFeed", enabled)
    end
    if not enabled then
        if bannerFrame then bannerFrame:Hide() end
        return
    end
    if not bannerFrame then
        self:Init()
        return
    end
    self:ApplyCVars()
end
