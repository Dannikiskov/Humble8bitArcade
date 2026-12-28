local _, AIO = ...
local UF = AIO:RegisterModule("UnitFrames")

UF.Frames = {}

local POWER_COLORS = {
    MANA         = { 0.12, 0.48, 1.00 },
    RAGE         = { 0.94, 0.16, 0.18 },
    FOCUS        = { 1.00, 0.54, 0.14 },
    ENERGY       = { 1.00, 0.86, 0.14 },
    COMBO_POINTS = { 0.96, 0.30, 0.26 },
    RUNIC_POWER  = { 0.12, 0.86, 1.00 },
    SOUL_SHARDS  = { 0.62, 0.34, 0.92 },
    LUNAR_POWER  = { 0.36, 0.52, 1.00 },
    HOLY_POWER   = { 0.96, 0.88, 0.36 },
    MAELSTROM    = { 0.10, 0.62, 1.00 },
    INSANITY     = { 0.58, 0.22, 0.96 },
    FURY         = { 0.80, 0.24, 0.98 },
    PAIN         = { 1.00, 0.44, 0.12 },
}

local POWER_TYPE_TO_TOKEN = {
    [0]  = "MANA",
    [1]  = "RAGE",
    [2]  = "FOCUS",
    [3]  = "ENERGY",
    [6]  = "RUNIC_POWER",
    [8]  = "LUNAR_POWER",
    [11] = "MAELSTROM",
    [13] = "INSANITY",
    [17] = "FURY",
    [18] = "PAIN",
}

local POWER_LABELS = {
    MANA        = "MANA",
    RAGE        = "RAGE",
    FOCUS       = "FOCUS",
    ENERGY      = "ENERGY",
    RUNIC_POWER = "RUNIC",
    LUNAR_POWER = "ASTRAL",
    MAELSTROM   = "MAELSTROM",
    INSANITY    = "INSANITY",
    FURY        = "FURY",
    PAIN        = "PAIN",
}

local CLASS_POWER_MAP = {
    ROGUE   = { type = Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4,   color = { 0.98, 0.32, 0.26 } },
    DRUID   = { type = Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4,   color = { 0.98, 0.52, 0.18 }, catOnly = true },
    WARLOCK = { type = Enum and Enum.PowerType and Enum.PowerType.SoulShards or 7,    color = { 0.68, 0.38, 0.96 } },
    PALADIN = { type = Enum and Enum.PowerType and Enum.PowerType.HolyPower or 9,     color = { 0.98, 0.86, 0.32 } },
    MAGE    = { type = Enum and Enum.PowerType and Enum.PowerType.ArcaneCharges or 16,color = { 0.32, 0.72, 1.00 } },
    MONK    = { type = Enum and Enum.PowerType and Enum.PowerType.Chi or 12,          color = { 0.20, 0.92, 0.62 } },
}

local vignetteFrame
local lowHealthActive = false

local function getInterpImmediate()
    return Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate or nil
end

local function getInterpSmooth()
    return Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut or nil
end

local function safeFormattedHealth(fs, unit, compact)
    local isDead = AIO.Readable(UnitIsDeadOrGhost(unit))
    if isDead then
        fs:SetText(compact and "DEAD" or (AIO.Readable(UnitIsGhost(unit)) and "GHOST" or "DEAD"))
        return
    end
    local isConn = AIO.Readable(UnitIsConnected(unit))
    if isConn == false then
        fs:SetText(compact and "OFF" or "OFFLINE")
        return
    end

    local cur = UnitHealth(unit)
    local max = UnitHealthMax(unit)

    if AIO.IsSecret(cur) or AIO.IsSecret(max) then
        if compact then
            if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
                local ok = pcall(function()
                    fs:SetFormattedText("%.0f%%", UnitHealthPercent(unit, false, CurveConstants.ScaleTo100))
                end)
                if ok then return end
            end
            fs:SetText("")
            return
        end

        if AbbreviateNumbers and UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
            local ok = pcall(function()
                fs:SetFormattedText("%s  |cFF9AA2B2(%.0f%%)|r",
                    AbbreviateNumbers(cur),
                    UnitHealthPercent(unit, false, CurveConstants.ScaleTo100))
            end)
            if ok then return end
        end
        if AbbreviateNumbers then
            local ok = pcall(function()
                fs:SetFormattedText("%s", AbbreviateNumbers(cur))
            end)
            if ok then return end
        end
        fs:SetText("")
        return
    end

    if type(cur) == "number" and type(max) == "number" and max > 0 then
        local pct = math.floor((cur / max) * 100 + 0.5)
        if compact then
            fs:SetFormattedText("%d%%", pct)
        elseif cur == max then
            fs:SetText(AIO:FormatNumber(cur))
        else
            fs:SetFormattedText("%s  |cFF9AA2B2%d%%|r", AIO:FormatNumber(cur), pct)
        end
    else
        fs:SetText("")
    end
end

local function createLowHealthVignette()
    if vignetteFrame then return vignetteFrame end
    vignetteFrame = CreateFrame("Frame", "Humble8BitLowHealthVignette", UIParent)
    vignetteFrame:SetAllPoints(UIParent)
    vignetteFrame:SetFrameStrata("BACKGROUND")
    vignetteFrame:SetFrameLevel(0)

    local tex = vignetteFrame:CreateTexture(nil, "BACKGROUND")
    tex:SetAllPoints(vignetteFrame)
    tex:SetTexture(AIO.Theme:Media("Vignette_Edge"))
    tex:SetVertexColor(0.92, 0.08, 0.14, 0.80)
    vignetteFrame.Tex = tex

    -- Classic NES stepped [! LOW HP !] warning badge
    local warnBadge = CreateFrame("Frame", nil, vignetteFrame)
    warnBadge:SetSize(148, 24)
    warnBadge:SetPoint("TOP", UIParent, "TOP", 0, -44)
    warnBadge:SetFrameStrata("HIGH")
    AIO.Theme:StylePanel(warnBadge, { accentBorder = true, noShadow = true, noSheen = true, borderSize = 2 })
    AIO.Theme:SetBorderColor(warnBadge, 1.0, 0.20, 0.24, 1, true)
    local wTxt = warnBadge:CreateFontString(nil, "OVERLAY")
    wTxt:SetPoint("CENTER", warnBadge, "CENTER", 0, 0)
    AIO.Theme:StyleDisplayFont(wTxt, 11, "OUTLINE", "danger")
    wTxt:SetText("! LOW HP !")
    vignetteFrame.WarnBadge = warnBadge

    -- Stepped 8-bit NES brightness flash (hard jumps instead of smooth fade!)
    local flashAcc, flashPhase = 0, 0
    local steps = { 0.85, 0.25, 0.65, 0.15 }
    vignetteFrame:SetScript("OnUpdate", function(_, dt)
        flashAcc = flashAcc + dt
        if flashAcc >= 0.22 then
            flashAcc = 0
            flashPhase = (flashPhase % #steps) + 1
            tex:SetAlpha(steps[flashPhase])
            warnBadge:SetShown((flashPhase % 2) == 1)
        end
    end)

    vignetteFrame:Hide()
    return vignetteFrame
end

local function updateLowHealthVignette()
    if not AIO.db or not AIO.db.unitFrames.showLowHealthVignette then
        if vignetteFrame then vignetteFrame:Hide() end
        lowHealthActive = false
        return
    end
    local cur = AIO.SafeNumber(UnitHealth("player"), nil)
    local max = AIO.SafeNumber(UnitHealthMax("player"), nil)
    local isDead = AIO.Readable(UnitIsDeadOrGhost("player"))
    local thresh = AIO.db.unitFrames.lowHealthThreshold or 0.30
    local shouldShow = (not isDead) and cur and max and max > 0 and (cur / max) <= thresh

    if shouldShow and not lowHealthActive then
        lowHealthActive = true
        local vf = createLowHealthVignette()
        vf:Show()
    elseif not shouldShow and lowHealthActive then
        lowHealthActive = false
        if vignetteFrame then
            vignetteFrame:Hide()
        end
    end
end

-------------------------------------------------------------------------------
-- Portrait Chamber Builder (3D Animated Model or Masked 2D Portrait)
-------------------------------------------------------------------------------
local PIXEL_CLASS_PORTRAITS = {
    WARRIOR     = "Portrait_WARRIOR",
    ROGUE       = "Portrait_ROGUE",
    MAGE        = "Portrait_MAGE",
    PRIEST      = "Portrait_PRIEST",
    WARLOCK     = "Portrait_WARLOCK",
    HUNTER      = "Portrait_HUNTER",
    PALADIN     = "Portrait_PALADIN",
    DRUID       = "Portrait_DRUID",
    SHAMAN      = "Portrait_SHAMAN",
    DEATHKNIGHT = "Portrait_DEATHKNIGHT",
    MONK        = "Portrait_MONK",
    DEMONHUNTER = "Portrait_DEMONHUNTER",
    EVOKER      = "Portrait_EVOKER",
}

local CREATURE_TYPE_PORTRAITS = {
    ["beast"]          = { tex = "Portrait_TYPE_Beast",      bg = { 0.16, 0.11, 0.05 } },
    ["demon"]          = { tex = "Portrait_TYPE_Demon",      bg = { 0.22, 0.04, 0.14 } },
    ["dragonkin"]      = { tex = "Portrait_TYPE_Dragonkin",  bg = { 0.26, 0.07, 0.04 } },
    ["elemental"]      = { tex = "Portrait_TYPE_Elemental",  bg = { 0.24, 0.09, 0.03 } },
    ["giant"]          = { tex = "Portrait_TYPE_Giant",      bg = { 0.10, 0.13, 0.15 } },
    ["mechanical"]     = { tex = "Portrait_TYPE_Mechanical", bg = { 0.18, 0.14, 0.06 } },
    ["undead"]         = { tex = "Portrait_TYPE_Undead",     bg = { 0.11, 0.06, 0.20 } },
    ["critter"]        = { tex = "Portrait_TYPE_Critter",    bg = { 0.06, 0.17, 0.08 } },
    ["aberration"]     = { tex = "Portrait_TYPE_Aberration", bg = { 0.15, 0.04, 0.24 } },
    ["totem"]          = { tex = "Portrait_TYPE_Totem",      bg = { 0.04, 0.15, 0.19 } },
    ["non-combat pet"] = { tex = "Portrait_TYPE_Companion",  bg = { 0.08, 0.15, 0.26 } },
    ["wild pet"]       = { tex = "Portrait_TYPE_Companion",  bg = { 0.08, 0.15, 0.26 } },
    ["companion"]      = { tex = "Portrait_TYPE_Companion",  bg = { 0.08, 0.15, 0.26 } },
    ["gas cloud"]      = { tex = "Portrait_TYPE_Companion",  bg = { 0.08, 0.16, 0.18 } },
}

-- Also map localized Blizzard creature type globals if defined on non-English clients
local LOCALIZED_TYPE_BINDINGS = {
    { _G.CREATURE_TYPE_BEAST,          "beast" },
    { _G.CREATURE_TYPE_DEMON,          "demon" },
    { _G.CREATURE_TYPE_DRAGONKIN,      "dragonkin" },
    { _G.CREATURE_TYPE_ELEMENTAL,      "elemental" },
    { _G.CREATURE_TYPE_GIANT,          "giant" },
    { _G.CREATURE_TYPE_MECHANICAL,     "mechanical" },
    { _G.CREATURE_TYPE_UNDEAD,         "undead" },
    { _G.CREATURE_TYPE_CRITTER,        "critter" },
    { _G.CREATURE_TYPE_ABERRATION,     "aberration" },
    { _G.CREATURE_TYPE_TOTEM,          "totem" },
    { _G.CREATURE_TYPE_NON_COMBAT_PET, "non-combat pet" },
    { _G.CREATURE_TYPE_WILD_PET,       "wild pet" },
    { _G.CREATURE_TYPE_GAS_CLOUD,      "gas cloud" },
}
for i = 1, #LOCALIZED_TYPE_BINDINGS do
    local loc, key = LOCALIZED_TYPE_BINDINGS[i][1], LOCALIZED_TYPE_BINDINGS[i][2]
    if type(loc) == "string" and loc ~= "" and CREATURE_TYPE_PORTRAITS[key] then
        CREATURE_TYPE_PORTRAITS[string.lower(loc)] = CREATURE_TYPE_PORTRAITS[key]
    end
end

function UF:GetPixelPortraitInfo(unit)
    -- 1. Player Units: assign exact 8-Bit Player Class sprite (all 13 classes!)
    local isPlayer = AIO.Readable(UnitIsPlayer(unit)) == true
    if isPlayer then
        local _, cf = UnitClass(unit)
        cf = AIO.Readable(cf)
        local tex = (cf and PIXEL_CLASS_PORTRAITS[cf]) or "Portrait_TYPE_Friendly"
        local r, g, b = AIO:GetClassColor(unit)
        return tex, r * 0.26, g * 0.26, b * 0.26
    end

    -- 2. Non-Player Units: inspect Creature Type first (Beast, Demon, Dragonkin, Elemental, Giant, Mechanical, Undead, Critter, Aberration, Totem, Companion, Humanoid)
    local rawType = AIO.Readable(UnitCreatureType and UnitCreatureType(unit))
    local typeKey = (type(rawType) == "string" and rawType ~= "") and string.lower(rawType) or nil
    if typeKey then
        local matched = CREATURE_TYPE_PORTRAITS[typeKey]
        if matched then
            return matched.tex, matched.bg[1], matched.bg[2], matched.bg[3]
        end
    end

    -- 3. Battle / Companion Pet fallback
    if (UnitIsWildBattlePet and AIO.Readable(UnitIsWildBattlePet(unit)) == true)
       or (UnitIsBattlePetCompanion and AIO.Readable(UnitIsBattlePetCompanion(unit)) == true) then
        return "Portrait_TYPE_Companion", 0.08, 0.15, 0.26
    end

    -- 4. Humanoid (Hostile vs Friendly) or Boss / Generic fallback
    local isHumanoid = (typeKey == "humanoid")
        or (type(_G.CREATURE_TYPE_HUMANOID) == "string" and typeKey == string.lower(_G.CREATURE_TYPE_HUMANOID))
    local canAtk = AIO.Readable(UnitCanAttack("player", unit)) == true
    local react = AIO.SafeNumber(UnitReaction(unit, "player"), 5) or 5

    if isHumanoid then
        if canAtk or react <= 4 then
            return "Portrait_TYPE_Humanoid", 0.22, 0.06, 0.06
        else
            return "Portrait_TYPE_Friendly", 0.06, 0.12, 0.24
        end
    end

    local cls = AIO.Readable(UnitClassification(unit)) or ""
    local lvl = AIO.SafeNumber(UnitLevel(unit), 1) or 1
    if cls == "worldboss" or lvl < 0 or cls == "rareelite" then
        return "Portrait_BOSS", 0.26, 0.04, 0.08
    end
    if canAtk or react <= 4 then
        return "Portrait_TYPE_Humanoid", 0.22, 0.06, 0.06
    end
    return "Portrait_TYPE_Friendly", 0.06, 0.12, 0.24
end

local function isLeftMedallionUnit(unit)
    return unit == "player" or unit == "pet" or unit == "focus"
end

local function buildPortraitChamber(frame, unit, height, isCompact)
    local isMajor = (unit == "player" or unit == "target")
    local medSize = isMajor and (height + 10) or (height + 4)
    local leftSide = isLeftMedallionUnit(unit)

    local chamber = CreateFrame("Frame", nil, frame)
    chamber:SetSize(medSize, medSize)
    chamber:SetFrameLevel(frame:GetFrameLevel() + 8)
    chamber.isMajor = isMajor
    chamber.leftSide = leftSide
    if leftSide then
        chamber:SetPoint("RIGHT", frame, "LEFT", isMajor and 8 or 4, 0)
    else
        chamber:SetPoint("LEFT", frame, "RIGHT", isMajor and -8 or -4, 0)
    end

    -- Solid pitch-black shadow behind the round medallion for tactile depth
    local medShadow = chamber:CreateTexture(nil, "BACKGROUND", nil, -4)
    medShadow._aioKeep = true
    medShadow:SetPoint("TOPLEFT", chamber, "TOPLEFT", 3, -3)
    medShadow:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", 3, -3)
    medShadow:SetTexture(AIO.Theme:Media("Portrait_Medallion_Mask"))
    medShadow:SetVertexColor(0.01, 0.01, 0.02, 0.90)
    chamber.MedShadow = medShadow

    local maskTex = AIO.Theme:Media("Portrait_Medallion_Mask")
    local mask = chamber:CreateMaskTexture()
    mask:SetPoint("TOPLEFT", chamber, "TOPLEFT", 2, -2)
    mask:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -2, 2)
    mask:SetTexture(maskTex, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    chamber.RoundMask = mask

    local pixelBg = chamber:CreateTexture(nil, "BACKGROUND", nil, -1)
    pixelBg._aioKeep = true
    pixelBg:SetPoint("TOPLEFT", chamber, "TOPLEFT", 4, -4)
    pixelBg:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -4, 4)
    pixelBg:SetColorTexture(0.08, 0.09, 0.16, 1)
    pixelBg:AddMaskTexture(mask)
    chamber.PixelBg = pixelBg

    local spritePad = isMajor and 8 or 5
    local pixelSprite = chamber:CreateTexture(nil, "ARTWORK", nil, 2)
    pixelSprite._aioKeep = true
    pixelSprite:SetPoint("TOPLEFT", chamber, "TOPLEFT", spritePad, -spritePad)
    pixelSprite:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -spritePad, spritePad)
    if pixelSprite.SetSnapToPixelGrid then
        pixelSprite:SetSnapToPixelGrid(false)
        pixelSprite:SetTexelSnappingBias(0)
    end
    pixelSprite:Hide()
    chamber.PixelSprite = pixelSprite

    if isMajor then
        local model = CreateFrame("PlayerModel", nil, chamber)
        model:SetPoint("TOPLEFT", chamber, "TOPLEFT", 6, -6)
        model:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -6, 6)
        chamber.Model = model
    end

    local tex2D = chamber:CreateTexture(nil, "ARTWORK")
    tex2D._aioKeep = true
    tex2D:SetPoint("TOPLEFT", chamber, "TOPLEFT", 4, -4)
    tex2D:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -4, 4)
    tex2D:AddMaskTexture(mask)
    tex2D:Hide()
    chamber.Tex2D = tex2D

    -- Dramatic 8-Bit 2D Portrait Filter Layers (Pixel Mosaic Grid / Heavy CRT / Crosshatch Ink!)
    local fDither = chamber:CreateTexture(nil, "ARTWORK", nil, 3)
    fDither._aioKeep = true
    fDither:SetPoint("TOPLEFT", chamber, "TOPLEFT", 4, -4)
    fDither:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -4, 4)
    fDither:SetTexture(AIO.Theme:Media("Filter_PixelGrid"))
    fDither:AddMaskTexture(mask)
    fDither:Hide()
    chamber.FilterDither = fDither

    local fScan = chamber:CreateTexture(nil, "ARTWORK", nil, 4)
    fScan._aioKeep = true
    fScan:SetPoint("TOPLEFT", chamber, "TOPLEFT", 4, -4)
    fScan:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -4, 4)
    fScan:SetTexture(AIO.Theme:Media("Filter_CRTHeavy"))
    fScan:AddMaskTexture(mask)
    fScan:Hide()
    chamber.FilterScan = fScan

    local fWash = chamber:CreateTexture(nil, "ARTWORK", nil, 5)
    fWash._aioKeep = true
    fWash:SetPoint("TOPLEFT", chamber, "TOPLEFT", 4, -4)
    fWash:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -4, 4)
    fWash:SetColorTexture(0.14, 0.10, 0.06, 0.22)
    fWash:AddMaskTexture(mask)
    fWash:Hide()
    chamber.FilterWash = fWash

    -- Classic WoW Round Forged-Gold Riveted Portrait Ring!
    local rim = chamber:CreateTexture(nil, "OVERLAY", nil, 5)
    rim._aioKeep = true
    rim:SetAllPoints(chamber)
    rim:SetTexture(AIO.Theme:Media("Portrait_Medallion_8Bit"))
    chamber.Rim = rim

    -- Classic WoW Golden Elite / Silver Rare Pixel Dragon wrapping around Target & Boss Portraits!
    if unit == "target" or string.sub(unit, 1, 4) == "boss" then
        local dragon = chamber:CreateTexture(nil, "OVERLAY", nil, 6)
        dragon._aioKeep = true
        local extra = isMajor and 34 or 22
        dragon:SetSize(medSize + extra, medSize + extra)
        dragon:SetPoint("CENTER", chamber, "CENTER", isMajor and 11 or 7, 2)
        dragon:SetTexture(AIO.Theme:Media("Dragon_PixelElite"))
        dragon:Hide()
        chamber.EliteDragon = dragon
    end

    -- Iconic Classic WoW Golden Level Badge tucked into the outer-bottom corner of Player & Target medallions!
    if isMajor then
        local lvlFrame = CreateFrame("Frame", nil, chamber)
        lvlFrame:SetSize(26, 26)
        lvlFrame:SetFrameLevel(chamber:GetFrameLevel() + 6)
        if unit == "player" then
            lvlFrame:SetPoint("BOTTOMLEFT", chamber, "BOTTOMLEFT", -5, -5)
        else
            lvlFrame:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", 5, -5)
        end
        local lvlBg = lvlFrame:CreateTexture(nil, "ARTWORK")
        lvlBg._aioKeep = true
        lvlBg:SetAllPoints(lvlFrame)
        lvlBg:SetTexture(AIO.Theme:Media("Badge_PixelLevel"))

        local lvlTxt = lvlFrame:CreateFontString(nil, "OVERLAY", nil, 4)
        lvlTxt:SetPoint("CENTER", lvlFrame, "CENTER", 1, -1)
        lvlTxt:SetJustifyH("CENTER")
        AIO.Theme:StyleDisplayFont(lvlTxt, 9, "OUTLINE", "accent")
        lvlTxt:SetText("60")
        lvlFrame.Text = lvlTxt

        local lvlSkull = lvlFrame:CreateTexture(nil, "OVERLAY", nil, 5)
        lvlSkull._aioKeep = true
        lvlSkull:SetSize(16, 16)
        lvlSkull:SetPoint("CENTER", lvlFrame, "CENTER", 0, 0)
        lvlSkull:SetTexture(AIO.Theme:Media("Icon_RareSkull"))
        lvlSkull:Hide()
        lvlFrame.Skull = lvlSkull

        chamber.LevelBadge = lvlFrame
    end

    chamber:Hide()
    frame.PortraitChamber = chamber
    if AIO.FX and AIO.FX.RegisterLivingPortrait then
        AIO.FX:RegisterLivingPortrait(chamber)
    end
end

function UF:UpdatePortrait(frame)
    local chamber = frame.PortraitChamber
    if not chamber then return end
    local style = AIO.db.unitFrames.portraitStyle or "Pixel"
    if style == "Off" or not AIO.Readable(UnitExists(frame.unit)) then
        chamber:Hide()
        return
    end

    local useMedallion = AIO.db.unitFrames.classicMedallion ~= false
    local h = frame:GetHeight()
    local isMajor = chamber.isMajor
    local ringSc = isMajor and (AIO.db.unitFrames.portraitRingScale or 1.0) or 1.0
    local baseMed = useMedallion and (isMajor and (h + 10) or (h + 4)) or h
    local medSize = math.max(24, math.floor(baseMed * ringSc + 0.5))
    local ringX = isMajor and (AIO.db.unitFrames.portraitRingX or 0) or 0
    local ringY = isMajor and (AIO.db.unitFrames.portraitRingY or 0) or 0
    chamber:SetSize(medSize, medSize)
    chamber:ClearAllPoints()
    if chamber.leftSide then
        local baseX = useMedallion and (isMajor and 8 or 4) or -4
        chamber:SetPoint("RIGHT", frame, "LEFT", baseX - ringX, ringY)
    else
        local baseX = useMedallion and (isMajor and -8 or -4) or 4
        chamber:SetPoint("LEFT", frame, "RIGHT", baseX + ringX, ringY)
    end

    if chamber.LevelBadge then
        local lvlSz = AIO.db.unitFrames.levelFontSize or 9
        local badgeSz = math.max(22, math.floor(lvlSz * 2.3 + 5))
        local lbX = AIO.db.unitFrames.levelBadgeX or 0
        local lbY = AIO.db.unitFrames.levelBadgeY or 0
        chamber.LevelBadge:SetSize(badgeSz, badgeSz)
        chamber.LevelBadge:ClearAllPoints()
        if chamber.leftSide then
            chamber.LevelBadge:SetPoint("BOTTOMLEFT", chamber, "BOTTOMLEFT", -5 - lbX, -5 + lbY)
        else
            chamber.LevelBadge:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", 5 + lbX, -5 + lbY)
        end
        if chamber.LevelBadge.Text then
            AIO.Theme:StyleDisplayFont(chamber.LevelBadge.Text, lvlSz, "OUTLINE", "accent")
        end
        if chamber.LevelBadge.Skull then
            local skSz = math.max(14, math.floor(badgeSz * 0.62))
            chamber.LevelBadge.Skull:SetSize(skSz, skSz)
        end
    end

    local p = AIO.Theme:Get()
    if useMedallion then
        chamber.Rim:SetTexture(AIO.Theme:Media("Portrait_Medallion_8Bit"))
        chamber.Rim:SetVertexColor(1, 1, 1, 1)
        if chamber.MedShadow then chamber.MedShadow:Show() end
    else
        chamber.Rim:SetTexture(AIO.Theme:Media("Portrait_Frame_Pixel"))
        chamber.Rim:SetVertexColor(p.accent[1], p.accent[2], p.accent[3], 0.98)
        if chamber.MedShadow then chamber.MedShadow:Hide() end
    end
    if chamber.EliteDragon then
        local extra = math.floor((isMajor and 34 or 22) * ringSc + 0.5)
        chamber.EliteDragon:SetSize(medSize + extra, medSize + extra)
    end
    chamber:Show()

    local function hide2DFilters()
        if chamber.FilterDither then chamber.FilterDither:Hide() end
        if chamber.FilterScan then chamber.FilterScan:Hide() end
        if chamber.FilterWash then chamber.FilterWash:Hide() end
        if chamber.MosaicHolder then chamber.MosaicHolder:Hide() end
    end

    local function updateTruePixelMosaic(unit, gridN, desat, cr, cg, cb)
        if not chamber.MosaicHolder then
            local mh = CreateFrame("Frame", nil, chamber)
            mh:SetPoint("TOPLEFT", chamber, "TOPLEFT", 4, -4)
            mh:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -4, 4)
            mh:SetFrameLevel(chamber:GetFrameLevel() + 1)
            mh.Tiles = {}
            chamber.MosaicHolder = mh
        end
        local mh = chamber.MosaicHolder
        local total = gridN * gridN
        local areaSize = math.max(16, (chamber:GetWidth() or 56) - 8)
        local tileSz = areaSize / gridN
        local eps = 0.0001

        for idx = 1, total do
            local tile = mh.Tiles[idx]
            if not tile then
                tile = mh:CreateTexture(nil, "ARTWORK", nil, 2)
                tile._aioKeep = true
                if chamber.RoundMask then tile:AddMaskTexture(chamber.RoundMask) end
                if tile.SetSnapToPixelGrid then
                    tile:SetSnapToPixelGrid(false)
                    tile:SetTexelSnappingBias(0)
                end
                mh.Tiles[idx] = tile
            end
            local col = (idx - 1) % gridN
            local row = math.floor((idx - 1) / gridN)
            local u = 0.08 + ((col + 0.5) / gridN) * 0.84
            local v = 0.08 + ((row + 0.5) / gridN) * 0.84

            tile:ClearAllPoints()
            tile:SetSize(tileSz + 0.35, tileSz + 0.35)
            tile:SetPoint("TOPLEFT", mh, "TOPLEFT", col * tileSz, -row * tileSz)
            pcall(SetPortraitTexture, tile, unit)
            tile:SetTexCoord(u, u + eps, v, v + eps)
            if tile.SetDesaturated then pcall(tile.SetDesaturated, tile, desat == true) end
            tile:SetVertexColor(cr or 1, cg or 1, cb or 1, 1)
            tile:Show()
        end
        for idx = total + 1, #mh.Tiles do
            mh.Tiles[idx]:Hide()
        end
        mh:Show()
    end

    if style == "Pixel" then
        if chamber.Model then chamber.Model:Hide() end
        chamber.Tex2D:Hide()
        hide2DFilters()
        local texName, br, bg, bb = self:GetPixelPortraitInfo(frame.unit)
        chamber.PixelBg:SetColorTexture(br, bg, bb, 1)
        chamber.PixelBg:Show()
        chamber.PixelSprite:SetTexture(AIO.Theme:Media(texName))
        chamber.PixelSprite:Show()
        return
    end

    chamber.PixelSprite:Hide()
    chamber.PixelBg:Hide()

    local visible = AIO.Readable(UnitIsVisible(frame.unit)) == true
    local connected = AIO.Readable(UnitIsConnected(frame.unit)) ~= false

    if style == "3D" and chamber.Model and visible and connected then
        chamber.Tex2D:Hide()
        hide2DFilters()
        chamber.Model:Show()
        pcall(function()
            chamber.Model:ClearModel()
            chamber.Model:SetUnit(frame.unit)
            chamber.Model:SetPortraitZoom(1)
            chamber.Model:SetCamDistanceScale(1.15)
            chamber.Model:SetFacing(frame.unit == "player" and 0.25 or -0.25)
        end)
    else
        if chamber.Model then chamber.Model:Hide() end

        -- True Point-Sampled Hardware Pixelation for 2D Portraits!
        local fMode = AIO.db.unitFrames.portrait2DFilter or "TruePixel"
        local baseRes = AIO.db.unitFrames.portraitPixelRes or 12
        local gridN = isMajor and baseRes or math.max(8, math.min(16, baseRes))

        if fMode == "Clean" then
            hide2DFilters()
            chamber.Tex2D:Show()
            pcall(SetPortraitTexture, chamber.Tex2D, frame.unit)
            if chamber.Tex2D.SetDesaturated then pcall(chamber.Tex2D.SetDesaturated, chamber.Tex2D, false) end
            chamber.Tex2D:SetVertexColor(1, 1, 1, 1)
        elseif fMode == "GameBoy" then
            -- True pixelated Game Boy Camera (DMG olive green!)
            chamber.Tex2D:Hide()
            if chamber.FilterDither then chamber.FilterDither:Hide() end
            if chamber.FilterWash then chamber.FilterWash:Hide() end
            updateTruePixelMosaic(frame.unit, gridN, true, 0.58, 0.90, 0.24)
            if chamber.FilterScan then
                chamber.FilterScan:SetTexture(AIO.Theme:Media("Filter_CRTHeavy"))
                chamber.FilterScan:SetAlpha(0.45)
                chamber.FilterScan:Show()
            end
        elseif fMode == "RetroWash" then
            -- True pixelated warm dark-RPG sepia/amber wash
            chamber.Tex2D:Hide()
            if chamber.FilterDither then chamber.FilterDither:Hide() end
            if chamber.FilterScan then chamber.FilterScan:Hide() end
            if chamber.FilterWash then chamber.FilterWash:Hide() end
            updateTruePixelMosaic(frame.unit, gridN, true, 0.96, 0.84, 0.60)
        elseif fMode == "CRTColor" then
            -- True full-color pixelation + heavy Arcade CRT scanlines
            chamber.Tex2D:Hide()
            if chamber.FilterDither then chamber.FilterDither:Hide() end
            if chamber.FilterWash then chamber.FilterWash:Hide() end
            updateTruePixelMosaic(frame.unit, gridN, false, 1.0, 0.98, 0.96)
            if chamber.FilterScan then
                chamber.FilterScan:SetTexture(AIO.Theme:Media("Filter_CRTHeavy"))
                chamber.FilterScan:SetAlpha(0.75)
                chamber.FilterScan:Show()
            end
        else
            -- "TruePixel" (Default): Crisp full-color true hardware pixel art of the real 2D portrait!
            chamber.Tex2D:Hide()
            if chamber.FilterDither then chamber.FilterDither:Hide() end
            if chamber.FilterScan then chamber.FilterScan:Hide() end
            if chamber.FilterWash then chamber.FilterWash:Hide() end
            updateTruePixelMosaic(frame.unit, gridN, false, 1.0, 1.0, 1.0)
        end
    end
end

-------------------------------------------------------------------------------
-- Unit Frame Factory
-------------------------------------------------------------------------------
local function buildUnitFrame(unit, cfgKey, opts)
    local db = AIO.db.unitFrames[cfgKey] or {}
    local width = db.width or opts.width or 220
    local height = db.height or opts.height or 42
    local powerH = db.powerHeight or opts.powerHeight or 7
    local isCompact = opts.compact

    local frame = CreateFrame("Button", "H8BUnit_" .. cfgKey, UIParent, "SecureUnitButtonTemplate")
    frame:SetSize(width, height)
    frame.unit = unit
    frame.cfgKey = cfgKey
    frame.isCompact = isCompact
    frame.opts = opts
    if unit ~= "player" then frame:Hide() end

    AIO.Theme:StylePanel(frame, { accentRim = (unit == "player" or unit == "target"), borderSize = 2 })
    frame._aioCustomBorder = (unit == "player" or unit == "target")

    frame.menu = function(self)
        local u = self.unit
        if not u or AIO.Readable(UnitExists(u)) ~= true then return end
        local which
        if u == "player" then
            which = "SELF"
        elseif u == "focus" then
            which = "FOCUS"
        elseif AIO.Readable(UnitIsUnit(u, "player")) == true then
            which = "SELF"
        elseif AIO.Readable(UnitIsPlayer(u)) == true then
            if UnitInParty and AIO.Readable(UnitInParty(u)) == true then
                which = "PARTY"
            elseif UnitInRaid and AIO.Readable(UnitInRaid(u)) then
                which = "RAID_PLAYER"
            else
                which = "PLAYER"
            end
        elseif u == "target" then
            which = "TARGET"
        else
            which = "TARGET"
        end
        if UnitPopup_OpenMenu then
            local contextData = {
                unit = u,
                name = AIO.Readable(UnitName(u)),
                fromPlayerFrame = (u == "player"),
                fromTargetFrame = (u == "target"),
            }
            pcall(UnitPopup_OpenMenu, which, contextData)
        elseif ToggleDropDownMenu then
            local dd = (u == "player" and _G.PlayerFrameDropDown)
                or (u == "target" and _G.TargetFrameDropDown)
                or (u == "focus" and _G.FocusFrameDropDown)
            if dd then
                pcall(ToggleDropDownMenu, 1, nil, dd, "cursor", 0, 0)
            end
        end
    end

    AIO:DeferOutOfCombat("uf_sec_" .. cfgKey, function()
        frame:SetAttribute("unit", unit)
        frame:SetAttribute("*type1", "target")
        frame:SetAttribute("*type2", "togglemenu")
        frame:RegisterForClicks("AnyUp")
        if unit ~= "player" then
            RegisterUnitWatch(frame)
        end
    end)

    local hover = frame:CreateTexture(nil, "HIGHLIGHT")
    hover._aioKeep = true
    hover:SetAllPoints(frame)
    hover:SetTexture(AIO.Theme:Media("Button_Highlight"))
    hover:SetVertexColor(1, 1, 1, 0.22)

    frame:SetScript("OnEnter", function(self)
        local ok = false
        if UnitFrame_OnEnter then
            ok = pcall(UnitFrame_OnEnter, self)
        end
        if not ok then
            GameTooltip_SetDefaultAnchor(GameTooltip, self)
            GameTooltip:SetUnit(self.unit)
            GameTooltip:Show()
        end
    end)
    frame:SetScript("OnLeave", function(self)
        if UnitFrame_OnLeave then
            pcall(UnitFrame_OnLeave, self)
        else
            GameTooltip:Hide()
        end
    end)

    -- Full-Height 8-Bit Health Bar (entire bar is Health; optional Power strip toggleable live!)
    local isMajorUF = (unit == "player" or unit == "target")
    local padL = (unit == "player") and 14 or 8
    local padR = (unit == "target") and 14 or 8
    local effPowerH = isCompact and math.max(8, powerH) or math.max(13, powerH)
    frame.powerH = effPowerH
    frame.isMajorUF = isMajorUF

    local function applyBarGeometry()
        local showPwr = AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.showPowerBar == true
        local botOff = showPwr and (effPowerH + 7) or 3
        frame.HealthBg:ClearAllPoints()
        frame.HealthBg:SetPoint("TOPLEFT", frame, "TOPLEFT", 3, -3)
        frame.HealthBg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, botOff)

        frame.HealthTrail:ClearAllPoints()
        frame.HealthTrail:SetPoint("TOPLEFT", frame, "TOPLEFT", 3, -3)
        frame.HealthTrail:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, botOff)

        frame.Health:ClearAllPoints()
        frame.Health:SetPoint("TOPLEFT", frame, "TOPLEFT", 3, -3)
        frame.Health:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, botOff)

        frame.Divider:SetShown(showPwr)
        if frame.DividerGold then frame.DividerGold:SetShown(showPwr) end
        frame.PowerBg:SetShown(showPwr)
        frame.Power:SetShown(showPwr)
        if frame.PowerText then frame.PowerText:SetShown(showPwr) end

        -- Non-overlapping 2-row text layout: Name on Line 1 (top), Health (+ SubText) on Line 2 (bottom)
        if frame.NameText and frame.HealthText then
            local curH = frame:GetHeight() or height
            local hpH = math.max(12, curH - 3 - botOff)
            if (not isCompact) and hpH >= 18 then
                local padY = (hpH >= 36) and 5 or ((hpH >= 26) and 3 or 1)
                frame.NameText:ClearAllPoints()
                frame.NameText:SetPoint("TOPLEFT", frame.Health, "TOPLEFT", padL, -padY)
                frame.NameText:SetPoint("TOPRIGHT", frame.Health, "TOPRIGHT", -padR, -padY)
                frame.NameText:SetJustifyH("LEFT")

                frame.HealthText:ClearAllPoints()
                frame.HealthText:SetPoint("BOTTOMRIGHT", frame.Health, "BOTTOMRIGHT", -padR, padY)
                frame.HealthText:SetJustifyH("RIGHT")

                if frame.SubText then
                    frame.SubText:ClearAllPoints()
                    frame.SubText:SetPoint("BOTTOMLEFT", frame.Health, "BOTTOMLEFT", padL, padY)
                    if frame.HeartIcon then
                        frame.SubText:SetPoint("RIGHT", frame.HeartIcon, "LEFT", -6, 0)
                    else
                        frame.SubText:SetPoint("RIGHT", frame.HealthText, "LEFT", -6, 0)
                    end
                    frame.SubText:SetJustifyH("LEFT")
                    frame.SubText:Show()
                end
            else
                -- Single-row layout for compact or short bars: Name bounded before Heart/HP, SubText hidden
                frame.HealthText:ClearAllPoints()
                frame.HealthText:SetPoint("RIGHT", frame.Health, "RIGHT", -padR, 0)
                frame.HealthText:SetJustifyH("RIGHT")

                frame.NameText:ClearAllPoints()
                frame.NameText:SetPoint("LEFT", frame.Health, "LEFT", padL, 0)
                if frame.HeartIcon then
                    frame.NameText:SetPoint("RIGHT", frame.HeartIcon, "LEFT", -6, 0)
                else
                    frame.NameText:SetPoint("RIGHT", frame.HealthText, "LEFT", -6, 0)
                end
                frame.NameText:SetJustifyH("LEFT")

                if frame.SubText then
                    frame.SubText:Hide()
                end
            end
        end
    end
    frame.ApplyBarGeometry = applyBarGeometry

    local function applyFontSizes()
        local cfg = AIO.db and AIO.db.unitFrames and AIO.db.unitFrames[unit]
        local fsz = (cfg and cfg.fontSize) or (isCompact and 11 or 12)
        if frame.NameText then
            if isMajorUF then
                AIO.Theme:StyleDisplayFont(frame.NameText, fsz, "OUTLINE", "text")
            else
                AIO.Theme:StyleFont(frame.NameText, fsz, "OUTLINE", "text")
            end
        end
        if frame.HealthText then
            if isCompact then
                AIO.Theme:StyleFont(frame.HealthText, math.max(6, fsz - 1), "OUTLINE", "text")
            else
                AIO.Theme:StyleDisplayFont(frame.HealthText, fsz, "OUTLINE", "text")
            end
        end
        if frame.SubText then
            AIO.Theme:StyleFont(frame.SubText, math.max(6, fsz - 3), "OUTLINE", "text")
        end
        if frame.HeartIcon then
            local hSz = math.max(10, math.min(18, math.floor(fsz + 2)))
            frame.HeartIcon:SetSize(hSz, hSz)
        end
    end
    frame.ApplyFontSizes = applyFontSizes

    -- Health Background (Carved recessed inner pixel trough)
    local hpBg = frame:CreateTexture(nil, "ARTWORK", nil, -2)
    hpBg._aioKeep = true
    hpBg:SetColorTexture(0.04, 0.04, 0.06, 1.0)
    frame.HealthBg = hpBg

    -- Health Damage Cutaway Trail (renders directly behind Health, smooth C++ decay!)
    local trail = CreateFrame("StatusBar", nil, frame)
    trail:SetStatusBarTexture(AIO.Theme:Media("Bar_Flat"))
    trail:SetStatusBarColor(1.0, 0.84, 0.62, 0.90)
    trail:SetFrameLevel(frame:GetFrameLevel() + 1)
    trail:SetMinMaxValues(0, 1)
    trail:SetValue(1)
    frame.HealthTrail = trail

    -- Primary Health Bar (fills the ENTIRE frame!)
    local hp = CreateFrame("StatusBar", nil, frame)
    hp:SetFrameLevel(frame:GetFrameLevel() + 2)
    AIO.Theme:StyleStatusBar(hp)
    hp:SetMinMaxValues(0, 1)
    hp:SetValue(1)
    frame.Health = hp

    -- Incoming Heal Prediction Bar (secret-safe)
    local healPred = CreateFrame("StatusBar", nil, hp)
    healPred:SetAllPoints(hp)
    healPred:SetStatusBarTexture(AIO.Theme:Media("Bar_Flat"))
    healPred:SetStatusBarColor(0.22, 0.92, 0.50, 0.26)
    healPred:SetFrameLevel(hp:GetFrameLevel() + 1)
    healPred:SetMinMaxValues(0, 1)
    healPred:SetValue(0)
    frame.HealPred = healPred

    -- Absorb Shield Overlay Bar (secret-safe)
    local absorb = CreateFrame("StatusBar", nil, hp)
    absorb:SetAllPoints(hp)
    absorb:SetStatusBarTexture(AIO.Theme:Media("Bar_Flat"))
    absorb:SetStatusBarColor(0.55, 0.88, 1.0, 0.30)
    absorb:SetFrameLevel(hp:GetFrameLevel() + 2)
    absorb:SetMinMaxValues(0, 1)
    absorb:SetValue(0)
    frame.Absorb = absorb

    -- Chunky 4px beveled carved-obsidian & gold divider between Health & Power
    local div = frame:CreateTexture(nil, "OVERLAY")
    div._aioKeep = true
    div:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, effPowerH + 3)
    div:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, effPowerH + 3)
    div:SetHeight(4)
    div:SetColorTexture(0.02, 0.01, 0.03, 1)
    frame.Divider = div

    local divGold = frame:CreateTexture(nil, "OVERLAY", nil, 1)
    divGold._aioKeep = true
    divGold:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 3, effPowerH + 5)
    divGold:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, effPowerH + 5)
    divGold:SetHeight(1)
    divGold:SetColorTexture(0.84, 0.66, 0.24, 0.92)
    frame.DividerGold = divGold

    -- Optional Power Bar (distinct smooth glowing liquid tube with dark recessed trough)
    local pwrBg = frame:CreateTexture(nil, "ARTWORK", nil, -1)
    pwrBg._aioKeep = true
    pwrBg:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 3, 3)
    pwrBg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, 3)
    pwrBg:SetHeight(effPowerH)
    pwrBg:SetColorTexture(0.03, 0.03, 0.05, 1.0)
    frame.PowerBg = pwrBg

    local pwr = CreateFrame("StatusBar", nil, frame)
    pwr:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 3, 3)
    pwr:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, 3)
    pwr:SetHeight(effPowerH)
    pwr:SetStatusBarTexture(AIO.Theme:Media("Bar_Flat"))
    pwr:SetMinMaxValues(0, 1)
    pwr:SetValue(1)
    frame.Power = pwr

    local pwrHi = pwr:CreateTexture(nil, "OVERLAY")
    pwrHi._aioKeep = true
    pwrHi:SetPoint("TOPLEFT", pwr, "TOPLEFT", 0, 0)
    pwrHi:SetPoint("TOPRIGHT", pwr, "TOPRIGHT", 0, 0)
    pwrHi:SetHeight(2)
    pwrHi:SetColorTexture(1, 1, 1, 0.26)

    local pwrLo = pwr:CreateTexture(nil, "OVERLAY")
    pwrLo._aioKeep = true
    pwrLo:SetPoint("BOTTOMLEFT", pwr, "BOTTOMLEFT", 0, 0)
    pwrLo:SetPoint("BOTTOMRIGHT", pwr, "BOTTOMRIGHT", 0, 0)
    pwrLo:SetHeight(2)
    pwrLo:SetColorTexture(0, 0, 0, 0.34)

    -- Overlay layer
    local overlay = CreateFrame("Frame", nil, frame)
    overlay:SetAllPoints(frame)
    overlay:SetFrameLevel(hp:GetFrameLevel() + 5)
    frame.Overlay = overlay

    local nameFS = overlay:CreateFontString(nil, "OVERLAY")
    nameFS:SetJustifyH("LEFT")
    nameFS:SetWordWrap(false)
    frame.NameText = nameFS

    if not isCompact then
        local subFS = overlay:CreateFontString(nil, "OVERLAY")
        subFS:SetJustifyH("LEFT")
        subFS:SetWordWrap(false)
        frame.SubText = subFS
    end

    local hpFS = overlay:CreateFontString(nil, "OVERLAY")
    hpFS:SetJustifyH("RIGHT")
    hpFS:SetWordWrap(false)
    frame.HealthText = hpFS

    if not isCompact then
        local heart = overlay:CreateTexture(nil, "OVERLAY")
        heart._aioKeep = true
        heart:SetSize(14, 14)
        heart:SetPoint("RIGHT", hpFS, "LEFT", -4, 0)
        heart:SetTexture(AIO.Theme:Media("Icon_Heart"))
        frame.HeartIcon = heart
    end

    if not isCompact then
        local pwrFS = overlay:CreateFontString(nil, "OVERLAY")
        pwrFS:SetPoint("RIGHT", pwr, "RIGHT", -padR, 0)
        pwrFS:SetJustifyH("RIGHT")
        AIO.Theme:StyleFont(pwrFS, 9, "OUTLINE", "text")
        frame.PowerText = pwrFS
    end

    applyFontSizes()
    applyBarGeometry()

    local rt = overlay:CreateTexture(nil, "OVERLAY")
    rt._aioKeep = true
    rt:SetSize(18, 18)
    rt:SetPoint("TOP", frame, "TOP", 0, 9)
    rt:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    rt:Hide()
    frame.RaidIcon = rt

    -- Build 8-Bit Class & Creature-Type Portrait Medallion for ALL Unit Frames (Player, Target, Pet, Focus, ToT, Boss1-5)!
    buildPortraitChamber(frame, unit, height, isCompact)

    if unit == "player" or unit == "target" then
        -- Iconic Zelda / Castlevania 10-Heart 8-Bit Pixel Container Strip!
        local heartBar = CreateFrame("Frame", nil, frame)
        heartBar:SetSize(152, 14)
        if unit == "player" then
            heartBar:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 2, -4)
        else
            heartBar:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", -2, -4)
        end
        heartBar.Hearts = {}
        for i = 1, 10 do
            local ht = heartBar:CreateTexture(nil, "OVERLAY")
            ht._aioKeep = true
            ht:SetSize(13, 13)
            ht:SetPoint("LEFT", heartBar, "LEFT", (i - 1) * 15, 0)
            ht:SetTexture(AIO.Theme:Media("Icon_HeartFull"))
            heartBar.Hearts[i] = ht
        end
        frame.HeartBar = heartBar

        local leader = overlay:CreateTexture(nil, "OVERLAY")
        leader._aioKeep = true
        leader:SetSize(14, 14)
        leader:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, 8)
        leader:SetTexture(AIO.Theme:Media("Icon_Leader"))
        leader:SetVertexColor(1, 0.84, 0.25, 1)
        leader:Hide()
        frame.LeaderIcon = leader
    end

    if unit == "player" then
        local combat = overlay:CreateTexture(nil, "OVERLAY")
        combat._aioKeep = true
        combat:SetSize(16, 16)
        combat:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, 8)
        combat:SetTexture(AIO.Theme:Media("Icon_Combat"))
        combat:SetVertexColor(1.0, 0.28, 0.24, 1)
        combat:Hide()
        frame.CombatIcon = combat

        local rested = overlay:CreateTexture(nil, "OVERLAY")
        rested._aioKeep = true
        rested:SetSize(14, 14)
        rested:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, 8)
        rested:SetTexture(AIO.Theme:Media("Icon_Rested"))
        rested:SetVertexColor(0.46, 0.78, 1.0, 1)
        rested:Hide()
        frame.RestedIcon = rested

        -- Crystalline Class Power Pips (Pip_Gem.tga!)
        local cpBar = CreateFrame("Frame", nil, frame)
        cpBar:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 4)
        cpBar:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 4)
        cpBar:SetHeight((AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.player and AIO.db.unitFrames.player.classPowerHeight) or 10)
        cpBar.Pips = {}
        for i = 1, 6 do
            local pip = CreateFrame("Frame", nil, cpBar)
            AIO.Theme:StylePanel(pip, { alt = true, noShadow = true, noSheen = true })
            local fill = pip:CreateTexture(nil, "ARTWORK")
            fill._aioKeep = true
            fill:SetPoint("TOPLEFT", pip, "TOPLEFT", 1, -1)
            fill:SetPoint("BOTTOMRIGHT", pip, "BOTTOMRIGHT", -1, 1)
            fill:SetTexture(AIO.Theme:Media("Pip_PixelGem"))
            pip.Fill = fill
            pip:Hide()
            cpBar.Pips[i] = pip
        end
        cpBar:Hide()
        frame.ClassPower = cpBar
    end

    -- Target Debuffs & Buffs Strip (displayed directly OVER the Target Unit Frame!)
    if unit == "target" then
        local auraHolder = CreateFrame("Frame", nil, frame)
        auraHolder:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 2, 8)
        auraHolder:SetSize(width, 60)
        auraHolder:SetFrameLevel(frame:GetFrameLevel() + 10)
        auraHolder.Icons = {}
        for i = 1, 16 do
            local btn = CreateFrame("Frame", nil, auraHolder)
            btn:SetSize(26, 26)
            local col = (i - 1) % 8
            local row = math.floor((i - 1) / 8)
            btn:SetPoint("BOTTOMLEFT", auraHolder, "BOTTOMLEFT", col * 29, row * 29)
            AIO.Theme:StylePanel(btn, { alt = true, noShadow = true, noSheen = true, borderSize = 2 })
            btn._aioCustomBorder = true

            local icon = btn:CreateTexture(nil, "ARTWORK")
            icon._aioKeep = true
            icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, -2)
            icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            btn.Icon = icon

            local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
            cd:SetAllPoints(icon)
            cd:SetDrawEdge(false)
            cd:SetReverse(true)
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end
            btn.Cooldown = cd

            local count = btn:CreateFontString(nil, "OVERLAY")
            count:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
            AIO.Theme:StyleDisplayFont(count, 9, "OUTLINE", "text")
            btn.Count = count

            btn:EnableMouse(true)
            btn:SetScript("OnEnter", function(selfBtn)
                if not selfBtn.auraInstanceID then return end
                GameTooltip:SetOwner(selfBtn, "ANCHOR_TOP")
                if GameTooltip.SetUnitAuraByAuraInstanceID then
                    pcall(GameTooltip.SetUnitAuraByAuraInstanceID, GameTooltip, "target", selfBtn.auraInstanceID)
                end
                GameTooltip:Show()
            end)
            btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

            btn:Hide()
            auraHolder.Icons[i] = btn
        end
        frame.TargetAuras = auraHolder
    end

    UF.Frames[cfgKey] = frame
    AIO.Mover:Register("UF_" .. cfgKey, frame, opts.label, opts.defaultPoint)
    if unit == "target" and AIO.FX and AIO.FX.RegisterTargetBlink then
        AIO.FX:RegisterTargetBlink(frame, function()
            return AIO.Readable(UnitExists("target")) == true
        end)
    end
    return frame
end

-------------------------------------------------------------------------------
-- Update Routines (100% Secret-Value Safe)
-------------------------------------------------------------------------------
function UF:UpdateHealth(frame)
    local unit = frame.unit
    if not AIO.Readable(UnitExists(unit)) then return end

    local maxHP = UnitHealthMax(unit)
    local curHP = UnitHealth(unit)

    local useTrail = AIO.db.unitFrames.damageTrail ~= false
    local smooth = AIO.db.unitFrames.smoothBars ~= false

    AIO.SafeSetMinMax(frame.Health, 0, maxHP)
    if useTrail then
        -- Foreground snaps fast on damage while HealthTrail glides down behind!
        AIO.SafeSetValue(frame.Health, curHP, getInterpImmediate())
        frame.HealthTrail:Show()
        AIO.SafeSetMinMax(frame.HealthTrail, 0, maxHP)
        AIO.SafeSetValue(frame.HealthTrail, curHP, getInterpSmooth())
    else
        frame.HealthTrail:Hide()
        AIO.SafeSetValue(frame.Health, curHP, smooth and getInterpSmooth() or getInterpImmediate())
    end

    -- Health Bar Color
    local p = AIO.Theme:Get()
    if AIO.db.unitFrames.classColorHealth then
        local r, g, b = AIO:GetReactionColor(unit)
        if AIO.Readable(UnitIsTapDenied(unit)) then
            r, g, b = 0.52, 0.52, 0.54
        end
        frame.Health:SetStatusBarColor(r, g, b, 1)
    else
        frame.Health:SetStatusBarColor(p.health[1], p.health[2], p.health[3], 1)
    end

    -- Absorbs (100% secret-safe: never evaluate `abs or 0` outside pcall!)
    if frame.Absorb and UnitGetTotalAbsorbs then
        AIO.SafeSetMinMax(frame.Absorb, 0, maxHP)
        local ok = pcall(function()
            local abs = UnitGetTotalAbsorbs(unit)
            if abs ~= nil then
                frame.Absorb:SetValue(abs)
            else
                frame.Absorb:SetValue(0)
            end
        end)
        if not ok then pcall(frame.Absorb.SetValue, frame.Absorb, 0) end
    end

    -- Incoming Heal Prediction (secret-safe)
    if frame.HealPred and UnitGetIncomingHeals then
        AIO.SafeSetMinMax(frame.HealPred, 0, maxHP)
        local ok = pcall(function()
            local inc = UnitGetIncomingHeals(unit)
            if inc ~= nil then
                frame.HealPred:SetValue(inc)
            else
                frame.HealPred:SetValue(0)
            end
        end)
        if not ok then pcall(frame.HealPred.SetValue, frame.HealPred, 0) end
    end

    safeFormattedHealth(frame.HealthText, unit, frame.isCompact)

    -- Update 8-Bit Zelda/Castlevania Pixel Heart Container Row (secret-safe!)
    if frame.HeartBar then
        if AIO.db.unitFrames.showPixelHearts ~= false then
            local isDead = AIO.Readable(UnitIsDeadOrGhost(unit)) == true
            local pct
            if isDead then
                pct = 0
            elseif not AIO.IsSecret(curHP) and not AIO.IsSecret(maxHP) and type(curHP) == "number" and type(maxHP) == "number" and maxHP > 0 then
                pct = math.max(0, math.min(1, curHP / maxHP))
            end
            if pct ~= nil then
                local halves = math.floor(pct * 20 + 0.5)
                if pct > 0 and halves == 0 then halves = 1 end
                local fullTex = AIO.Theme:Media("Icon_HeartFull")
                local halfTex = AIO.Theme:Media("Icon_HeartHalf")
                local emptyTex = AIO.Theme:Media("Icon_HeartEmpty")
                for i = 1, 10 do
                    local ht = frame.HeartBar.Hearts[i]
                    if halves >= i * 2 then
                        ht:SetTexture(fullTex)
                    elseif halves == i * 2 - 1 then
                        ht:SetTexture(halfTex)
                    else
                        ht:SetTexture(emptyTex)
                    end
                end
                frame.HeartBar:Show()
            else
                frame.HeartBar:Hide()
            end
        else
            frame.HeartBar:Hide()
        end
    end

    if unit == "player" then
        updateLowHealthVignette()
    elseif unit == "target" then
        local isDead = AIO.Readable(UnitIsDeadOrGhost("target")) == true
        local exists = AIO.Readable(UnitExists("target")) == true
        if frame.PortraitChamber and frame.PortraitChamber.PixelSprite then
            local sp = frame.PortraitChamber.PixelSprite
            if sp.SetDesaturated then pcall(sp.SetDesaturated, sp, isDead) end
            if isDead then
                sp:SetVertexColor(0.68, 0.42, 0.42, 1)
            else
                sp:SetVertexColor(1, 1, 1, 1)
            end
        end
        if exists and isDead and frame._aioTargetWasAlive then
            frame._aioTargetWasAlive = false
            if AIO.FX and AIO.FX.TargetDeathExplosion then
                local cls = AIO.Readable(UnitClassification("target"))
                local isBoss = (cls == "worldboss" or cls == "elite" or cls == "rareelite" or cls == "rare")
                AIO.FX:TargetDeathExplosion(frame, frame.PortraitChamber, isBoss)
            end
        elseif exists and not isDead then
            frame._aioTargetWasAlive = true
        end
    end
end

function UF:UpdatePower(frame)
    local unit = frame.unit
    if not AIO.Readable(UnitExists(unit)) then return end

    local pType, pToken = UnitPowerType(unit)
    local safeType = AIO.SafeNumber(pType, 0)
    local safeToken = AIO.Readable(pToken)
    if type(safeToken) == "string" then
        safeToken = string.upper(safeToken)
    else
        safeToken = POWER_TYPE_TO_TOKEN[safeType]
    end
    local cur = UnitPower(unit, safeType)
    local max = UnitPowerMax(unit, safeType)

    -- Use Immediate 1:1 interpolation on Player Power so Energy never lags!
    local pInterp = (unit == "player") and getInterpImmediate() or (AIO.db.unitFrames.smoothBars and getInterpSmooth() or getInterpImmediate())
    AIO.SafeSetMinMax(frame.Power, 0, max)
    AIO.SafeSetValue(frame.Power, cur, pInterp)

    local col = (safeToken and POWER_COLORS[safeToken])
        or (POWER_TYPE_TO_TOKEN[safeType] and POWER_COLORS[POWER_TYPE_TO_TOKEN[safeType]])
        or (PowerBarColor and safeToken and PowerBarColor[safeToken] and { PowerBarColor[safeToken].r, PowerBarColor[safeToken].g, PowerBarColor[safeToken].b })
        or (PowerBarColor and PowerBarColor[safeType] and { PowerBarColor[safeType].r, PowerBarColor[safeType].g, PowerBarColor[safeType].b })
        or { 0.12, 0.48, 1.00 }
    frame.Power:SetStatusBarColor(col[1], col[2], col[3], 1)

    if frame.PowerText then
        if AIO.IsSecret(cur) or AIO.IsSecret(max) then
            if AbbreviateNumbers then
                pcall(function() frame.PowerText:SetFormattedText("%s", AbbreviateNumbers(cur)) end)
            else
                frame.PowerText:SetText("")
            end
        elseif type(cur) == "number" and type(max) == "number" and max > 0 then
            frame.PowerText:SetText(AIO:FormatNumber(cur))
        else
            frame.PowerText:SetText("")
        end
    end
end

function UF:UpdateClassPower(frame)
    if not frame.ClassPower or frame.unit ~= "player" then return end
    if not AIO.db.unitFrames.player.showClassPower then
        frame.ClassPower:Hide()
        return
    end
    local _, classFile = UnitClass("player")
    classFile = AIO.Readable(classFile)
    local info = classFile and CLASS_POWER_MAP[classFile]
    if not info then
        frame.ClassPower:Hide()
        return
    end
    if info.catOnly then
        local pType = AIO.SafeNumber(UnitPowerType("player"), 0)
        if pType ~= (Enum and Enum.PowerType and Enum.PowerType.Energy or 3) then
            frame.ClassPower:Hide()
            return
        end
    end

    local maxP = AIO.SafeNumber(UnitPowerMax("player", info.type), 0)
    local curP = AIO.SafeNumber(UnitPower("player", info.type), 0)
    if not maxP or maxP <= 0 then
        frame.ClassPower:Hide()
        return
    end
    maxP = math.min(maxP, 6)

    local totalW = frame:GetWidth()
    local cpH = (AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.player and AIO.db.unitFrames.player.classPowerHeight) or 10
    local gap = 3
    local pipW = (totalW - gap * (maxP - 1)) / maxP
    frame.ClassPower:SetHeight(cpH)
    frame.ClassPower:Show()

    for i = 1, 6 do
        local pip = frame.ClassPower.Pips[i]
        if i <= maxP then
            pip:ClearAllPoints()
            pip:SetSize(pipW, cpH)
            pip:SetPoint("LEFT", frame.ClassPower, "LEFT", (i - 1) * (pipW + gap), 0)
            local active = curP and (i <= curP)
            if active then
                local bright = (curP >= maxP) and 1.0 or 0.92
                pip.Fill:SetVertexColor(info.color[1], info.color[2], info.color[3], bright)
                pip.Fill:Show()
                AIO.Theme:SetBorderColor(pip, info.color[1], info.color[2], info.color[3], 0.95, true)
            else
                pip.Fill:Hide()
                local p = AIO.Theme:Get()
                AIO.Theme:SetBorderColor(pip, p.border[1], p.border[2], p.border[3], 0.6, true)
            end
            pip:Show()
        else
            pip:Hide()
        end
    end
    if curP and curP >= maxP and (frame._lastClassPower or 0) < maxP and AIO.FX then
        AIO.FX:SpawnBurst(frame.ClassPower, "spark", info.color[1], info.color[2], info.color[3], 56, 0, 0)
    end
    if AIO.FX and AIO.FX.SetComboFlameLevel then
        AIO.FX:SetComboFlameLevel(frame, curP or 0, maxP)
    end
    frame._lastClassPower = curP or 0
end

function UF:UpdateIdentity(frame)
    local unit = frame.unit
    if not AIO.Readable(UnitExists(unit)) then return end

    local name, surname = UnitName(unit)
    if AIO.IsSecret(name) then
        pcall(frame.NameText.SetText, frame.NameText, name)
    else
        local display = name or ""
        local safeSur = AIO.Readable(surname)
        if safeSur and safeSur ~= "" and not frame.isCompact then
            display = display .. " " .. safeSur
        end
        frame.NameText:SetText(display)
    end

    local cls = AIO.Readable(UnitClassification(unit)) or ""
    local lvl = AIO.SafeNumber(UnitLevel(unit), nil)
    local isBossSkull = (cls == "worldboss") or (lvl and lvl < 0)

    -- Update Iconic Classic WoW Golden Level Badge on Portrait Medallion!
    if frame.PortraitChamber and frame.PortraitChamber.LevelBadge then
        local lb = frame.PortraitChamber.LevelBadge
        if isBossSkull then
            lb.Text:Hide()
            lb.Skull:Show()
        else
            lb.Skull:Hide()
            lb.Text:SetText((lvl and lvl > 0) and tostring(lvl) or "??")
            if unit == "target" and lvl and lvl > 0 and GetQuestDifficultyColor then
                local ok, dc = pcall(GetQuestDifficultyColor, lvl)
                if ok and dc and dc.r then
                    lb.Text:SetTextColor(dc.r, dc.g, dc.b, 1)
                end
            else
                local pal = AIO.Theme:Get()
                lb.Text:SetTextColor(pal.accent[1], pal.accent[2], pal.accent[3], 1)
            end
            lb.Text:Show()
        end
    end

    -- Update Iconic Classic WoW Golden Elite / Silver Rare Pixel Dragon around Target Portrait!
    if frame.PortraitChamber and frame.PortraitChamber.EliteDragon then
        local dr = frame.PortraitChamber.EliteDragon
        if AIO.db.unitFrames.showEliteDragon ~= false then
            if cls == "worldboss" or cls == "elite" then
                dr:SetTexture(AIO.Theme:Media("Dragon_PixelElite"))
                dr:Show()
            elseif cls == "rare" or cls == "rareelite" then
                dr:SetTexture(AIO.Theme:Media("Dragon_PixelRare"))
                dr:Show()
            else
                dr:Hide()
            end
        else
            dr:Hide()
        end
    end

    -- Classic WoW Reaction-Tinted Top Name Banner!
    if frame.NameBannerBg then
        local p = AIO.Theme:Get()
        if unit == "player" then
            frame.NameBannerBg:SetColorTexture(p.header[1], p.header[2], p.header[3], 0.98)
        else
            local r, g, b = AIO:GetReactionColor(unit)
            frame.NameBannerBg:SetColorTexture(r * 0.42, g * 0.42, b * 0.42, 0.98)
        end
    end

    if frame.SubText then
        local lvlStr = (lvl and lvl > 0) and tostring(lvl) or "??"
        if cls == "worldboss" then lvlStr = "BOSS"
        elseif cls == "elite" then lvlStr = lvlStr .. "+"
        elseif cls == "rareelite" then lvlStr = lvlStr .. "R+"
        elseif cls == "rare" then lvlStr = lvlStr .. "R" end

        local detail
        if AIO.Readable(UnitIsPlayer(unit)) then
            local className = AIO.Readable(UnitClass(unit)) or ""
            detail = className
        else
            detail = AIO.Readable(UnitCreatureType(unit)) or ""
        end
        if frame.isMajorUF then
            frame.SubText:SetText(detail)
        else
            frame.SubText:SetText(string.format("LV.%s  %s", lvlStr, detail))
        end
    end

    if frame.RaidIcon then
        local idx = AIO.SafeNumber(GetRaidTargetIndex(unit), nil)
        if idx and idx >= 1 and idx <= 8 then
            SetRaidTargetIconTexture(frame.RaidIcon, idx)
            frame.RaidIcon:Show()
        else
            frame.RaidIcon:Hide()
        end
    end

    if frame.LeaderIcon then
        frame.LeaderIcon:SetShown(AIO.Readable(UnitIsGroupLeader(unit)) == true)
    end

    local p = AIO.Theme:Get()
    if unit == "player" then
        local inCombat = AIO.Readable(UnitAffectingCombat("player")) == true
        if frame.CombatIcon then frame.CombatIcon:SetShown(inCombat) end
        if frame.RestedIcon then frame.RestedIcon:SetShown((not inCombat) and (AIO.Readable(IsResting()) == true)) end
        if inCombat then
            AIO.Theme:SetBorderColor(frame, p.danger[1], p.danger[2], p.danger[3], 0.96, true)
        else
            AIO.Theme:SetBorderColor(frame, p.border[1], p.border[2], p.border[3], p.border[4] or 0.92, true)
        end
    elseif unit == "target" then
        local aggroOnMe = AIO.Readable(UnitCanAttack("player", "target")) == true
            and AIO.Readable(UnitIsUnit("targettarget", "player")) == true
        if aggroOnMe then
            AIO.Theme:SetBorderColor(frame, p.danger[1], p.danger[2], p.danger[3], 0.96, true)
        elseif cls == "worldboss" or cls == "rareelite" or cls == "elite" then
            AIO.Theme:SetBorderColor(frame, p.accent[1], p.accent[2], p.accent[3], 0.96, true)
        else
            AIO.Theme:SetBorderColor(frame, p.border[1], p.border[2], p.border[3], p.border[4] or 0.92, true)
        end
    end
end

local TARGET_DEBUFF_COLORS = {
    Magic   = { 0.24, 0.62, 1.00 },
    Curse   = { 0.72, 0.28, 0.98 },
    Disease = { 0.68, 0.48, 0.20 },
    Poison  = { 0.22, 0.86, 0.32 },
}

function UF:UpdateTargetAuras(frame)
    if not frame.TargetAuras or not AIO.db.unitFrames.target.showAuras then
        if frame.TargetAuras then frame.TargetAuras:Hide() end
        return
    end
    if not AIO.Readable(UnitExists("target")) then
        frame.TargetAuras:Hide()
        return
    end
    frame.TargetAuras:Show()

    local icons = frame.TargetAuras.Icons
    local shown = 0
    local seenIDs = {}

    local function applyAuraSlot(aura, isDebuff, isPlayerCast)
        if shown >= #icons then return end
        if AIO.IsSecret(aura) or not aura then return end
        local instID = aura.auraInstanceID
        if not AIO.IsSecret(instID) and instID ~= nil then
            if seenIDs[instID] then return end
            seenIDs[instID] = true
        end

        shown = shown + 1
        local btn = icons[shown]
        btn.auraInstanceID = instID
        pcall(btn.Icon.SetTexture, btn.Icon, aura.icon)

        local cdApplied = false
        if instID ~= nil and C_UnitAuras and C_UnitAuras.GetAuraDuration and btn.Cooldown.SetCooldownFromDurationObject then
            local okD, dur = pcall(C_UnitAuras.GetAuraDuration, "target", instID)
            if okD and dur ~= nil then
                local okSet = pcall(btn.Cooldown.SetCooldownFromDurationObject, btn.Cooldown, dur)
                if okSet then
                    btn.Cooldown:Show()
                    cdApplied = true
                end
            end
        end
        if not cdApplied then
            local d = AIO.SafeNumber(aura.duration, 0) or 0
            local exp = AIO.SafeNumber(aura.expirationTime, 0) or 0
            if d > 0 and exp > 0 then
                pcall(btn.Cooldown.SetCooldown, btn.Cooldown, exp - d, d)
                btn.Cooldown:Show()
            else
                btn.Cooldown:Hide()
            end
        end

        if instID ~= nil and C_UnitAuras and C_UnitAuras.GetAuraApplicationDisplayCount then
            local okC = pcall(function()
                local cnt = C_UnitAuras.GetAuraApplicationDisplayCount("target", instID, 2, 99)
                if cnt ~= nil then btn.Count:SetText(cnt) else btn.Count:SetText("") end
            end)
            if not okC then btn.Count:SetText("") end
        else
            local apps = AIO.SafeNumber(aura.applications, 0) or 0
            btn.Count:SetText(apps > 1 and tostring(apps) or "")
        end

        if isDebuff then
            local dtype = AIO.Readable(aura.dispelName)
            local dc = dtype and TARGET_DEBUFF_COLORS[dtype]
            if dc then
                AIO.Theme:SetBorderColor(btn, dc[1], dc[2], dc[3], 1.0, true)
            elseif isPlayerCast then
                AIO.Theme:SetBorderColor(btn, 1.0, 0.28, 0.24, 1.0, true)
            else
                AIO.Theme:SetBorderColor(btn, 0.76, 0.20, 0.24, 0.95, true)
            end
        else
            local p = AIO.Theme:Get()
            AIO.Theme:SetBorderColor(btn, p.accent[1], p.accent[2], p.accent[3], 0.90, true)
        end
        btn:Show()
    end

    local function fill(filter, maxSlots, isDebuff, isPlayerCast)
        if not C_UnitAuras then return end
        local usedBatch = false
        if C_UnitAuras.GetUnitAuras then
            local ok, auras = pcall(C_UnitAuras.GetUnitAuras, "target", filter, maxSlots)
            if ok and not AIO.IsSecret(auras) and type(auras) == "table" then
                usedBatch = true
                for i = 1, #auras do
                    if shown >= #icons then break end
                    applyAuraSlot(auras[i], isDebuff, isPlayerCast)
                end
            end
        end
        if not usedBatch and C_UnitAuras.GetAuraDataByIndex then
            for i = 1, maxSlots do
                if shown >= #icons then break end
                local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "target", i, filter)
                if not ok or (not AIO.IsSecret(aura) and aura == nil) then break end
                applyAuraSlot(aura, isDebuff, isPlayerCast)
            end
        end
    end

    -- Prioritize player's own debuffs first, then all other target debuffs, then buffs!
    fill("HARMFUL|PLAYER", 12, true, true)
    fill("HARMFUL", 16, true, false)
    fill("HELPFUL", 8, false, false)

    for i = shown + 1, #icons do
        icons[i].auraInstanceID = nil
        icons[i]:Hide()
    end
end

function UF:UpdateFrame(frame)
    if not frame then return end
    self:UpdateIdentity(frame)
    self:UpdateHealth(frame)
    self:UpdatePower(frame)
    self:UpdatePortrait(frame)
    if frame.unit == "player" then
        self:UpdateClassPower(frame)
    elseif frame.unit == "target" then
        self:UpdateTargetAuras(frame)
    end
end

function UF:HideBlizzardFrames()
    if not AIO.db.unitFrames.hideBlizzard then return end
    -- Standalone Unit Frames: ONLY hide Blizzard Player, Target, Target-of-Target & Focus!
    AIO:SoftHideGlobals({
        "PlayerFrame",
        "TargetFrame",
        "TargetFrameToT",
        "FocusFrame",
        "FocusFrameToT",
    })
    if TargetFrame and TargetFrame.totFrame then AIO:SoftHideFrame(TargetFrame.totFrame) end
    if FocusFrame and FocusFrame.totFrame then AIO:SoftHideFrame(FocusFrame.totFrame) end
    -- Soft-hide Blizzard's native Target castbar since H8A renders our integrated 8-bit Target Castbar!
    if _G.TargetFrameSpellBar then AIO:SoftHideFrame(_G.TargetFrameSpellBar) end
    if TargetFrame and TargetFrame.spellbar then AIO:SoftHideFrame(TargetFrame.spellbar) end

    -- Keep Blizzard's default Player, Target & Focus castbars 100% visible without writing ANY tainting fields onto Blizzard EditMode frames!
    local preservedCastbars = {}
    local castbarMoverReg = {}
    local castbarPosGuarded = {}
    local castbarMoverLock = {}
    local castbarPosQueued = {}

    local function preserveCastbar(cb, reparentToUI)
        if not cb then return end
        if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
        if reparentToUI and not InCombatLockdown() then
            local par = cb.GetParent and cb:GetParent()
            if par and par ~= UIParent then
                pcall(cb.SetParent, cb, UIParent)
            end
        end
        if cb.SetIgnoreParentAlpha then pcall(cb.SetIgnoreParentAlpha, cb, true) end
        if cb.SetIgnoreParentScale then pcall(cb.SetIgnoreParentScale, cb, true) end
        if cb.SetAlpha then pcall(cb.SetAlpha, cb, 1) end
        if not preservedCastbars[cb] and cb.HookScript then
            preservedCastbars[cb] = true
            cb:HookScript("OnShow", function(self)
                if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
                if self.SetIgnoreParentAlpha then pcall(self.SetIgnoreParentAlpha, self, true) end
                if self.SetAlpha then pcall(self.SetAlpha, self, 1) end
            end)
        end
    end
    local function preserveAllCastbars()
        if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
        local playerCB = _G.PlayerCastingBarFrame or _G.CastingBarFrame
        preserveCastbar(_G.PlayerCastingBarFrame, true)
        preserveCastbar(_G.CastingBarFrame, true)
        if playerCB and playerCB.SetScale and not InCombatLockdown() then
            pcall(playerCB.SetScale, playerCB, (AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.castbarScale) or 1.0)
        end
        preserveCastbar(_G.OverlayPlayerCastingBarFrame, false)
        preserveCastbar(_G.FocusFrameSpellBar, false)
        preserveCastbar(FocusFrame and FocusFrame.spellbar, false)

        -- Allow moving the default Player Castbar inside /h8a move without mutating Blizzard EditMode attributes!
        if playerCB and AIO.Mover and not castbarMoverReg[playerCB] then
            castbarMoverReg[playerCB] = true
            AIO.Mover:Register("DefaultCastbar", playerCB, "Player Castbar", { "CENTER", "CENTER", 0, -220 }, {
                keepDefaultPosition = true,
            })
            if not castbarPosGuarded[playerCB] then
                castbarPosGuarded[playerCB] = true
                local function applyCastbarPosNow()
                    if not (AIO.db and AIO.db.movers and AIO.db.movers.DefaultCastbar) then return end
                    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
                    local isProt = playerCB.IsProtected and playerCB:IsProtected()
                    if InCombatLockdown() and isProt then
                        AIO:DeferOutOfCombat("mover_DefaultCastbar", function()
                            AIO.Mover:ApplyOne("DefaultCastbar")
                        end)
                        return
                    end
                    local pt = AIO.db.movers.DefaultCastbar
                    castbarMoverLock[playerCB] = true
                    pcall(playerCB.ClearAllPoints, playerCB)
                    pcall(playerCB.SetPoint, playerCB, pt[1], UIParent, pt[2], pt[3], pt[4])
                    castbarMoverLock[playerCB] = nil
                end
                local function guardCastbarPos(selfCB)
                    if castbarMoverLock[selfCB] or (AIO.Mover and AIO.Mover.LockedFrames and AIO.Mover.LockedFrames[selfCB]) then return end
                    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
                    if not (AIO.db and AIO.db.movers and AIO.db.movers.DefaultCastbar) then return end
                    if castbarPosQueued[selfCB] then return end
                    castbarPosQueued[selfCB] = true
                    C_Timer.After(0, function()
                        castbarPosQueued[selfCB] = nil
                        applyCastbarPosNow()
                    end)
                end
                hooksecurefunc(playerCB, "SetPoint", guardCastbarPos)
                if playerCB.SetPointBase then hooksecurefunc(playerCB, "SetPointBase", guardCastbarPos) end
                if playerCB.AdjustPosition then hooksecurefunc(playerCB, "AdjustPosition", guardCastbarPos) end
                playerCB:HookScript("OnShow", function() applyCastbarPosNow() end)
                if UIParent_ManageFramePositions then
                    hooksecurefunc("UIParent_ManageFramePositions", function() guardCastbarPos(playerCB) end)
                end
            end
        end
    end
    preserveAllCastbars()
    C_Timer.After(0.5, preserveAllCastbars)
    if EventRegistry and EventRegistry.RegisterCallback then
        pcall(EventRegistry.RegisterCallback, EventRegistry, "EditMode.Exit", function()
            C_Timer.After(0.1, preserveAllCastbars)
        end)
    end
end

function UF:Init()
    if not AIO.db.unitFrames.enabled then return end
    self:HideBlizzardFrames()

    buildUnitFrame("player", "player", {
        label = "Player Frame",
        defaultPoint = { "CENTER", "CENTER", -255, -175 },
    })
    buildUnitFrame("target", "target", {
        label = "Target Frame",
        defaultPoint = { "CENTER", "CENTER", 255, -175 },
    })
    if AIO.db.unitFrames.targettarget and AIO.db.unitFrames.targettarget.enabled then
        buildUnitFrame("targettarget", "targettarget", {
            label = "Target of Target",
            compact = true,
            powerHeight = 4,
            defaultPoint = { "CENTER", "CENTER", 320, -222 },
        })
    end
    if AIO.db.unitFrames.focus and AIO.db.unitFrames.focus.enabled then
        buildUnitFrame("focus", "focus", {
            label = "Focus Frame",
            compact = false,
            powerHeight = 6,
            defaultPoint = { "CENTER", "CENTER", -370, 30 },
        })
    end

    local function updateByUnit(unit)
        for _, f in pairs(UF.Frames) do
            if f.unit == unit then UF:UpdateFrame(f) end
        end
    end

    AIO:RegisterEvent("PLAYER_ENTERING_WORLD", function() UF:Refresh() end)
    AIO:RegisterEvent("UNIT_HEALTH", function(_, unit)
        for _, f in pairs(UF.Frames) do if f.unit == unit then UF:UpdateHealth(f) end end
    end)
    AIO:RegisterEvent("UNIT_MAXHEALTH", function(_, unit)
        for _, f in pairs(UF.Frames) do if f.unit == unit then UF:UpdateHealth(f) end end
    end)
    AIO:RegisterEvent("UNIT_ABSORB_AMOUNT_CHANGED", function(_, unit)
        for _, f in pairs(UF.Frames) do if f.unit == unit then UF:UpdateHealth(f) end end
    end)
    AIO:RegisterEvent("UNIT_HEAL_PREDICTION", function(_, unit)
        for _, f in pairs(UF.Frames) do if f.unit == unit then UF:UpdateHealth(f) end end
    end)
    AIO:RegisterEvent("UNIT_POWER_FREQUENT", function(_, unit)
        for _, f in pairs(UF.Frames) do
            if f.unit == unit then
                UF:UpdatePower(f)
                if unit == "player" then UF:UpdateClassPower(f) end
            end
        end
    end)
    AIO:RegisterEvent("UNIT_POWER_UPDATE", function(_, unit)
        for _, f in pairs(UF.Frames) do
            if f.unit == unit then
                UF:UpdatePower(f)
                if unit == "player" then UF:UpdateClassPower(f) end
            end
        end
    end)
    AIO:RegisterEvent("UNIT_MAXPOWER", function(_, unit)
        for _, f in pairs(UF.Frames) do
            if f.unit == unit then
                UF:UpdatePower(f)
                if unit == "player" then UF:UpdateClassPower(f) end
            end
        end
    end)
    AIO:RegisterEvent("UNIT_DISPLAYPOWER", function(_, unit)
        for _, f in pairs(UF.Frames) do
            if f.unit == unit then
                UF:UpdatePower(f)
                if unit == "player" then UF:UpdateClassPower(f) end
            end
        end
    end)
    AIO:RegisterEvent("UNIT_AURA", function(_, unit)
        if unit == "target" and UF.Frames.target then UF:UpdateTargetAuras(UF.Frames.target) end
    end)
    AIO:RegisterEvent("UNIT_PORTRAIT_UPDATE", function(_, unit)
        for _, f in pairs(UF.Frames) do if f.unit == unit then UF:UpdatePortrait(f) end end
    end)
    AIO:RegisterEvent("UNIT_MODEL_CHANGED", function(_, unit)
        for _, f in pairs(UF.Frames) do if f.unit == unit then UF:UpdatePortrait(f) end end
    end)
    AIO:RegisterEvent("PLAYER_TARGET_CHANGED", function()
        if UF.Frames.target then
            local exists = AIO.Readable(UnitExists("target")) == true
            local isDead = AIO.Readable(UnitIsDeadOrGhost("target")) == true
            UF.Frames.target._aioTargetWasAlive = exists and (not isDead)
            UF:UpdateFrame(UF.Frames.target)
        end
        if UF.Frames.targettarget then UF:UpdateFrame(UF.Frames.targettarget) end
    end)
    AIO:RegisterEvent("PLAYER_FOCUS_CHANGED", function()
        if UF.Frames.focus then UF:UpdateFrame(UF.Frames.focus) end
    end)
    AIO:RegisterEvent("UNIT_TARGET", function(_, unit)
        if unit == "target" then
            if UF.Frames.targettarget then UF:UpdateFrame(UF.Frames.targettarget) end
            if UF.Frames.target then UF:UpdateIdentity(UF.Frames.target) end
        end
    end)
    AIO:RegisterEvent("PLAYER_REGEN_DISABLED", function() updateByUnit("player") end)
    AIO:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        updateByUnit("player")
        if AIO.FX and AIO.FX.ClearCombatFX then
            AIO.FX:ClearCombatFX(UF.Frames.player)
        end
    end)
    AIO:RegisterEvent("PLAYER_UPDATE_RESTING", function() updateByUnit("player") end)
    AIO:RegisterEvent("RAID_TARGET_UPDATE", function() UF:Refresh() end)
    AIO:RegisterEvent("UNIT_LEVEL", function(_, unit) updateByUnit(unit) end)
    AIO:RegisterEvent("UNIT_NAME_UPDATE", function(_, unit) updateByUnit(unit) end)

    -- Classic NES White Hit-Flash, Pixel Portrait Shake & Target Sword Slash on Damage (Secret-Safe!)
    AIO:RegisterEvent("UNIT_COMBAT", function(_, unit, action)
        if not AIO.FX or not AIO.db.unitFrames.enabled then return end
        local safeAction = AIO.Readable(action)
        if safeAction ~= "WOUND" then return end
        if unit == "player" and UF.Frames.player then
            AIO.FX:HitFlash(UF.Frames.player, UF.Frames.player.PortraitChamber, false)
        elseif unit == "target" and UF.Frames.target then
            AIO.FX:HitFlash(UF.Frames.target, UF.Frames.target.PortraitChamber, true)
        end
    end)

    -- Integrated 8-Bit Target Castbar (docked cleanly below Target frame, movable in /h8a move!)
    local targetCB
    local function ensureTargetCastbar()
        if targetCB then return targetCB end
        local w = (AIO.db.unitFrames.target and AIO.db.unitFrames.target.width) or 258
        local holder = CreateFrame("Frame", "H8ATargetCastbar", UIParent)
        holder:SetSize(w, 20)
        holder:SetFrameStrata("MEDIUM")
        AIO.Theme:StylePanel(holder, { alt = false, noShadow = false, borderSize = 2 })
        holder._aioCustomBorder = true

        local iconBox = CreateFrame("Frame", nil, holder)
        iconBox:SetSize(20, 20)
        iconBox:SetPoint("RIGHT", holder, "LEFT", -3, 0)
        AIO.Theme:StylePanel(iconBox, { alt = true, noShadow = true, noSheen = true, borderSize = 2 })
        local iconTex = iconBox:CreateTexture(nil, "ARTWORK")
        iconTex._aioKeep = true
        iconTex:SetPoint("TOPLEFT", iconBox, "TOPLEFT", 2, -2)
        iconTex:SetPoint("BOTTOMRIGHT", iconBox, "BOTTOMRIGHT", -2, 2)
        iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        holder.Icon = iconTex

        local bar = CreateFrame("StatusBar", nil, holder)
        bar:SetPoint("TOPLEFT", holder, "TOPLEFT", 2, -2)
        bar:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -2, 2)
        bar:SetStatusBarTexture(AIO.Theme:GetBarTexture())
        bar:SetStatusBarColor(1.00, 0.76, 0.16, 1)
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(0)
        holder.Bar = bar

        local nameFS = bar:CreateFontString(nil, "OVERLAY")
        nameFS:SetPoint("LEFT", bar, "LEFT", 5, 0)
        nameFS:SetPoint("RIGHT", bar, "RIGHT", -44, 0)
        nameFS:SetJustifyH("LEFT")
        nameFS:SetWordWrap(false)
        AIO.Theme:StyleFont(nameFS, 10, "OUTLINE", "text")
        holder.NameText = nameFS

        local timeFS = bar:CreateFontString(nil, "OVERLAY")
        timeFS:SetPoint("RIGHT", bar, "RIGHT", -5, 0)
        timeFS:SetJustifyH("RIGHT")
        AIO.Theme:StyleFont(timeFS, 10, "OUTLINE", "accent")
        holder.TimeText = timeFS

        holder:Hide()
        AIO.Mover:Register("TargetCastbar", holder, "Target 8-Bit Castbar", { "CENTER", "CENTER", 259, -238 })
        targetCB = holder
        UF.TargetCastbar = holder
        return holder
    end

    local function stopTargetCastbar(interrupted)
        if not targetCB then return end
        targetCB._casting = false
        targetCB._channeling = false
        targetCB:SetScript("OnUpdate", nil)
        if interrupted then
            local tok = (targetCB._intTok or 0) + 1
            targetCB._intTok = tok
            targetCB.Bar:SetMinMaxValues(0, 1)
            targetCB.Bar:SetValue(1)
            targetCB.Bar:SetStatusBarColor(1.00, 0.22, 0.18, 1)
            AIO.Theme:SetBorderColor(targetCB, 1.00, 0.22, 0.18, 1, true)
            targetCB.NameText:SetText("* INTERRUPTED! *")
            targetCB.TimeText:SetText("")
            targetCB:Show()
            if AIO.FX and AIO.FX.HitFlash then
                AIO.FX:HitFlash(targetCB, nil, true)
            end
            C_Timer.After(0.65, function()
                if targetCB._intTok == tok and not targetCB._casting and not targetCB._channeling then
                    targetCB:Hide()
                end
            end)
        else
            targetCB:Hide()
        end
    end

    local function onTargetCastUpdate(self)
        if not (self._casting or self._channeling) then
            self:SetScript("OnUpdate", nil)
            return
        end
        if self._useDurationObj then return end
        local now = GetTime()
        local dur = math.max(0.05, (self._endSec or now) - (self._startSec or now))
        local rem = (self._endSec or now) - now
        if rem <= 0 then
            stopTargetCastbar(false)
            return
        end
        local val = self._channeling and rem or (now - (self._startSec or now))
        self.Bar:SetMinMaxValues(0, dur)
        self.Bar:SetValue(math.max(0, math.min(dur, val)))
        self.TimeText:SetText(string.format("%.1fs", rem))
    end

    local function refreshTargetCastbar()
        if not (AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.enabled ~= false) then
            stopTargetCastbar(false)
            return
        end
        local cb = ensureTargetCastbar()
        local name, text, texture, startMS, endMS, notInt, isChan
        if UnitCastingInfo then
            local ok, n, t, tex, s, e, _, _, ni = pcall(UnitCastingInfo, "target")
            if ok and n ~= nil then
                name, text, texture, startMS, endMS, notInt, isChan = n, t, tex, s, e, ni, false
            end
        end
        if name == nil and UnitChannelInfo then
            local ok, n, t, tex, s, e, _, ni = pcall(UnitChannelInfo, "target")
            if ok and n ~= nil then
                name, text, texture, startMS, endMS, notInt, isChan = n, t, tex, s, e, ni, true
            end
        end
        if name == nil then
            stopTargetCastbar(false)
            return
        end

        cb._intTok = (cb._intTok or 0) + 1
        cb._casting = not isChan
        cb._channeling = isChan
        cb._useDurationObj = false

        local p = AIO.Theme:Get()
        cb.Bar:SetStatusBarTexture(AIO.Theme:GetBarTexture())
        local locked = (AIO.Readable(notInt) == true)
        if locked then
            cb.Bar:SetStatusBarColor(0.58, 0.60, 0.68, 1)
            AIO.Theme:SetBorderColor(cb, 0.58, 0.60, 0.68, 1, true)
        elseif isChan then
            cb.Bar:SetStatusBarColor(0.22, 0.88, 0.78, 1)
            AIO.Theme:SetBorderColor(cb, 0.22, 0.88, 0.78, 1, true)
        else
            cb.Bar:SetStatusBarColor(1.00, 0.76, 0.16, 1)
            AIO.Theme:SetBorderColor(cb, p.accent[1], p.accent[2], p.accent[3], 1, true)
        end

        local safeLabel = AIO.Readable(text) or AIO.Readable(name)
        if safeLabel then
            cb.NameText:SetText(locked and ("[LOCKED] " .. safeLabel) or safeLabel)
        else
            pcall(cb.NameText.SetText, cb.NameText, name)
        end
        if texture ~= nil then
            pcall(cb.Icon.SetTexture, cb.Icon, texture)
        end

        local sNum = AIO.SafeNumber(startMS, nil)
        local eNum = AIO.SafeNumber(endMS, nil)
        if sNum and eNum and eNum > sNum then
            cb._startSec = sNum / 1000
            cb._endSec = eNum / 1000
            cb:SetScript("OnUpdate", onTargetCastUpdate)
            onTargetCastUpdate(cb)
        elseif cb.Bar.SetTimerDuration then
            local durFn = isChan and UnitChannelDuration or UnitCastingDuration
            if durFn then
                local okD, durObj = pcall(durFn, "target")
                if okD and durObj then
                    cb._useDurationObj = true
                    pcall(cb.Bar.SetTimerDuration, cb.Bar, durObj)
                    cb.TimeText:SetText("")
                    cb:SetScript("OnUpdate", nil)
                end
            end
        end
        cb:Show()
    end

    ensureTargetCastbar()
    AIO:RegisterEvent("UNIT_SPELLCAST_START", function(_, u) if u == "target" then refreshTargetCastbar() end end)
    AIO:RegisterEvent("UNIT_SPELLCAST_DELAYED", function(_, u) if u == "target" then refreshTargetCastbar() end end)
    AIO:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START", function(_, u) if u == "target" then refreshTargetCastbar() end end)
    AIO:RegisterEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", function(_, u) if u == "target" then refreshTargetCastbar() end end)
    AIO:RegisterEvent("UNIT_SPELLCAST_STOP", function(_, u) if u == "target" then stopTargetCastbar(false) end end)
    AIO:RegisterEvent("UNIT_SPELLCAST_FAILED", function(_, u) if u == "target" then stopTargetCastbar(false) end end)
    AIO:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP", function(_, u) if u == "target" then stopTargetCastbar(false) end end)
    AIO:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED", function(_, u) if u == "target" then stopTargetCastbar(true) end end)
    AIO:RegisterEvent("PLAYER_TARGET_CHANGED", function() refreshTargetCastbar() end)

    C_Timer.NewTicker(0.35, function()
        if UF.Frames.targettarget and AIO.Readable(UnitExists("targettarget")) then
            UF:UpdateFrame(UF.Frames.targettarget)
        end
    end)

    self:Refresh()
end

function UF:Refresh()
    local on = AIO.db.unitFrames.enabled ~= false
    local mainSc = AIO.db.unitFrames.scale or 1.0
    local secSc = AIO.db.unitFrames.secondaryScale or 1.0
    local cbSc = AIO.db.unitFrames.castbarScale or 1.0
    if self.TargetCastbar then
        local tw = (AIO.db.unitFrames.target and AIO.db.unitFrames.target.width) or 258
        self.TargetCastbar:SetSize(tw, 20)
        self.TargetCastbar:SetScale(mainSc)
        self.TargetCastbar.Bar:SetStatusBarTexture(AIO.Theme:GetBarTexture())
        if AIO.Mover then AIO.Mover:SetEnabled("TargetCastbar", on) end
    end
    local playerCB = _G.PlayerCastingBarFrame or _G.CastingBarFrame
    if playerCB and playerCB.SetScale then
        AIO:DeferOutOfCombat("uf_castbar_scale", function()
            pcall(playerCB.SetScale, playerCB, cbSc)
            if AIO.Mover and AIO.Mover.Frames and AIO.Mover.Frames.DefaultCastbar then
                AIO.Mover:ApplyOne("DefaultCastbar")
            end
        end)
    end
    for cfgKey, f in pairs(self.Frames) do
        if AIO.Mover then AIO.Mover:SetEnabled("UF_" .. cfgKey, on) end
        local db = AIO.db.unitFrames[cfgKey]
        local sc = (cfgKey == "player" or cfgKey == "target") and mainSc or secSc
        AIO:DeferOutOfCombat("uf_size_" .. cfgKey, function()
            if not on then
                if f.unit ~= "player" and UnregisterUnitWatch then
                    pcall(UnregisterUnitWatch, f)
                end
                f:Hide()
                return
            end
            if f.unit ~= "player" and RegisterUnitWatch then
                pcall(RegisterUnitWatch, f)
            else
                f:Show()
            end
            f:SetScale(sc)
            if db and db.width and db.height then
                f:SetSize(db.width, db.height)
                if f.TargetAuras then f.TargetAuras:SetWidth(db.width) end
            end
            if f.ApplyFontSizes then f.ApplyFontSizes() end
            if f.ApplyBarGeometry then f.ApplyBarGeometry() end
            if AIO.Mover then AIO.Mover:ApplyOne("UF_" .. cfgKey) end
        end)
        if on then self:UpdateFrame(f) end
    end
end

function UF:ApplyTheme()
    self:Refresh()
end
