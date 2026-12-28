local _, AIO = ...

-- Portrait Chamber Subsystem: 8-Bit Class/Monster Sprites, 3D Models, True 2D Point-Sampled Pixel Mosaic,
-- Round Gold Medallions, Elite/Rare Pixel Dragons & Adjustable Level Badges.
local Portrait = {}
AIO.Portrait = Portrait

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

function Portrait:GetPixelPortraitInfo(unit)
    local isPlayer = AIO.Readable(UnitIsPlayer(unit)) == true
    if isPlayer then
        local _, cf = UnitClass(unit)
        cf = AIO.Readable(cf)
        local tex = (cf and PIXEL_CLASS_PORTRAITS[cf]) or "Portrait_TYPE_Friendly"
        local r, g, b = AIO:GetClassColor(unit)
        return tex, r * 0.26, g * 0.26, b * 0.26
    end

    local rawType = AIO.Readable(UnitCreatureType and UnitCreatureType(unit))
    local typeKey = (type(rawType) == "string" and rawType ~= "") and string.lower(rawType) or nil
    if typeKey then
        local matched = CREATURE_TYPE_PORTRAITS[typeKey]
        if matched then
            return matched.tex, matched.bg[1], matched.bg[2], matched.bg[3]
        end
    end

    if (UnitIsWildBattlePet and AIO.Readable(UnitIsWildBattlePet(unit)) == true)
       or (UnitIsBattlePetCompanion and AIO.Readable(UnitIsBattlePetCompanion(unit)) == true) then
        return "Portrait_TYPE_Companion", 0.08, 0.15, 0.26
    end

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

function Portrait:Attach(frame, unit, height)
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

    local rim = chamber:CreateTexture(nil, "OVERLAY", nil, 5)
    rim._aioKeep = true
    rim:SetAllPoints(chamber)
    rim:SetTexture(AIO.Theme:Media("Portrait_Medallion_8Bit"))
    chamber.Rim = rim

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

function Portrait:Update(frame)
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
            chamber.Tex2D:Hide()
            if chamber.FilterDither then chamber.FilterDither:Hide() end
            if chamber.FilterScan then chamber.FilterScan:Hide() end
            if chamber.FilterWash then chamber.FilterWash:Hide() end
            updateTruePixelMosaic(frame.unit, gridN, true, 0.96, 0.84, 0.60)
        elseif fMode == "CRTColor" then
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
            chamber.Tex2D:Hide()
            if chamber.FilterDither then chamber.FilterDither:Hide() end
            if chamber.FilterScan then chamber.FilterScan:Hide() end
            if chamber.FilterWash then chamber.FilterWash:Hide() end
            updateTruePixelMosaic(frame.unit, gridN, false, 1.0, 1.0, 1.0)
        end
    end
end
