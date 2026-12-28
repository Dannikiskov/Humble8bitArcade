local _, AIO = ...
local NP = AIO:RegisterModule("Nameplates")

-- Standard-preserving 8-Bit Nameplate skinning (Atlas-safe live toggle, zero custom fields on Blizzard CompactUnitFrames!)
local skinnedUnits = setmetatable({}, { __mode = "k" }) -- [unitFrame] = true
local plateState = setmetatable({}, { __mode = "k" })   -- [unitFrame] = { decor, castDecor, origHPBarAtlas, ... }
local activePlates = {}                                 -- [unitToken] = plate

local function getPlateState(uf)
    if not uf then return nil end
    local st = plateState[uf]
    if not st then
        st = {}
        plateState[uf] = st
    end
    return st
end

local function getInterpSmooth()
    return Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut or nil
end

local function getHealthBar(uf)
    if not uf then return nil end
    return uf.healthBar or (uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar) or uf.HealthBar
end

local function getCastBar(uf)
    if not uf then return nil end
    return uf.castBar or uf.CastBar
end

local function getNameText(uf)
    if not uf then return nil end
    return uf.name or uf.Name
end

local function isPlayerPersonalPlate(unit)
    if not unit then return false end
    local ok, same = pcall(UnitIsUnit, unit, "player")
    return ok and AIO.Readable(same) == true
end

local function ensureHealthDecor(uf, hp)
    if not hp then return nil end
    local st = getPlateState(uf)
    if st.decor then return st.decor end

    -- Record Blizzard's original bar Atlas & Texture so toggling OFF restores 100% vanilla look!
    local origTex = hp.GetStatusBarTexture and hp:GetStatusBarTexture()
    if origTex then
        local okA, atlas = pcall(origTex.GetAtlas, origTex)
        if okA and atlas and not AIO.IsSecret(atlas) and atlas ~= "" then
            st.origHPBarAtlas = atlas
        end
        local okT, texPath = pcall(origTex.GetTexture, origTex)
        if okT and texPath and not AIO.IsSecret(texPath) then
            st.origHPBarTex = texPath
        end
    end

    -- Transparent-center 2px carved 8-bit pixel border wrapping Blizzard's native healthBar
    local border = AIO:CreateFrameUnder("Frame", nil, hp)
    border:SetPoint("TOPLEFT", hp, "TOPLEFT", -2, 2)
    border:SetPoint("BOTTOMRIGHT", hp, "BOTTOMRIGHT", 2, -2)
    border:SetFrameLevel(hp:GetFrameLevel() + 1)
    border:EnableMouse(false)
    AIO.Theme:StylePanel(border, { noBg = true, noShadow = true, noSheen = true, borderSize = 2 })
    border._aioCustomBorder = true

    -- Fighting-game Damage Cutaway Trail tucked behind Blizzard's native healthBar (100% secret-safe!)
    local trail = AIO:CreateFrameUnder("StatusBar", nil, hp)
    trail:SetAllPoints(hp)
    trail:SetFrameLevel(math.max(0, hp:GetFrameLevel() - 1))
    trail:SetStatusBarTexture(AIO.Theme:Media("Bar_Flat"))
    trail:SetStatusBarColor(1.0, 0.84, 0.56, 0.88)
    trail:SetMinMaxValues(0, 1)
    trail:SetValue(1)
    trail:EnableMouse(false)

    -- Dark recessed pixel trough BEHIND trail & Blizzard's healthBar
    local trough = trail:CreateTexture(nil, "BACKGROUND", nil, -8)
    trough._aioKeep = true
    trough:SetAllPoints(hp)
    trough:SetColorTexture(0.03, 0.03, 0.05, 0.88)

    -- Iconic 8-Bit Pointing Gauntlet (Left) & Pixel Arrow (Right) for Active Target!
    local leftArrow = border:CreateTexture(nil, "OVERLAY", nil, 6)
    leftArrow._aioKeep = true
    leftArrow:SetSize(18, 18)
    leftArrow:SetPoint("RIGHT", border, "LEFT", -3, 0)
    leftArrow:SetTexture(AIO.Theme:Media("Icon_CursorHand"))
    local handAnim = leftArrow:CreateAnimationGroup()
    handAnim:SetLooping("REPEAT")
    local h1 = handAnim:CreateAnimation("Translation")
    h1:SetOffset(-3, 0); h1:SetDuration(0.28); h1:SetOrder(1)
    local h2 = handAnim:CreateAnimation("Translation")
    h2:SetOffset(3, 0); h2:SetDuration(0.28); h2:SetOrder(2)
    leftArrow.Anim = handAnim
    leftArrow:Hide()

    local rightArrow = border:CreateTexture(nil, "OVERLAY", nil, 6)
    rightArrow._aioKeep = true
    rightArrow:SetSize(12, 12)
    rightArrow:SetPoint("LEFT", border, "RIGHT", 3, 0)
    rightArrow:SetTexture(AIO.Theme:Media("Icon_TargetArrow"))
    rightArrow:SetTexCoord(1, 0, 0, 1)
    rightArrow:Hide()

    -- 8-Bit Elite / Rare Dragon Badge tucked cleanly on the LEFT side (never covered by Blizzard's right-side level box!)
    local eliteBadge = border:CreateTexture(nil, "OVERLAY", nil, 7)
    eliteBadge._aioKeep = true
    eliteBadge:SetSize(22, 22)
    eliteBadge:SetPoint("RIGHT", border, "LEFT", -2, 0)
    eliteBadge:SetTexture(AIO.Theme:Media("Dragon_PixelElite"))
    eliteBadge:Hide()

    local decor = {
        border     = border,
        trail      = trail,
        trough     = trough,
        leftArrow  = leftArrow,
        rightArrow = rightArrow,
        eliteBadge = eliteBadge,
    }
    st.decor = decor

    if AIO.FX and AIO.FX.RegisterTargetBlink then
        AIO.FX:RegisterTargetBlink(border, function(f)
            return f._h8aIsTarget == true and AIO.db and AIO.db.nameplates and AIO.db.nameplates.enabled and AIO.db.nameplates.targetBlink ~= false
        end)
    end
    return decor
end

local function ensureCastDecor(uf, cb)
    if not cb then return nil end
    local st = getPlateState(uf)
    if st.castDecor then return st.castDecor end

    local origTex = cb.GetStatusBarTexture and cb:GetStatusBarTexture()
    if origTex then
        local okA, atlas = pcall(origTex.GetAtlas, origTex)
        if okA and atlas and not AIO.IsSecret(atlas) and atlas ~= "" then
            st.origCastAtlas = atlas
        end
        local okT, texPath = pcall(origTex.GetTexture, origTex)
        if okT and texPath and not AIO.IsSecret(texPath) then
            st.origCastTex = texPath
        end
    end

    local border = AIO:CreateFrameUnder("Frame", nil, cb)
    border:SetPoint("TOPLEFT", cb, "TOPLEFT", -2, 2)
    border:SetPoint("BOTTOMRIGHT", cb, "BOTTOMRIGHT", 2, -2)
    border:SetFrameLevel(cb:GetFrameLevel() + 4)
    border:EnableMouse(false)
    AIO.Theme:StylePanel(border, { noBg = true, noShadow = true, noSheen = true, borderSize = 2 })
    border._aioCustomBorder = true

    local decor = { border = border }
    st.castDecor = decor
    return decor
end

local function updateTrail(uf, unit)
    local st = plateState[uf]
    local decor = st and st.decor
    if not decor or not decor.trail then return end
    local db = AIO.db and AIO.db.nameplates
    if not db or not db.enabled or db.damageTrail == false or not unit then
        decor.trail:Hide()
        return
    end
    local cur = UnitHealth(unit)
    local max = UnitHealthMax(unit)
    AIO.SafeSetMinMax(decor.trail, 0, max)
    AIO.SafeSetValue(decor.trail, cur, getInterpSmooth())
    decor.trail:Show()
end

local function updateTargetHighlight(uf, unit)
    local st = plateState[uf]
    local decor = st and st.decor
    if not decor then return end
    local db = AIO.db and AIO.db.nameplates
    if not db or not db.enabled then
        decor.border._h8aIsTarget = false
        decor.leftArrow:Hide()
        if decor.leftArrow.Anim then decor.leftArrow.Anim:Stop() end
        decor.rightArrow:Hide()
        return
    end

    local isTarget = false
    if unit then
        local ok, eq = pcall(UnitIsUnit, unit, "target")
        isTarget = ok and (AIO.Readable(eq) == true)
    end

    decor.border._h8aIsTarget = isTarget
    local p = AIO.Theme:Get()
    local cls = unit and AIO.Readable(UnitClassification(unit))
    local isElite = (cls == "worldboss" or cls == "elite")
    local isRare = (cls == "rare" or cls == "rareelite")

    -- 8-Bit Elite / Rare Dragon Badge
    if decor.eliteBadge then
        if isElite or isRare then
            decor.eliteBadge:SetTexture(AIO.Theme:Media(isElite and "Dragon_PixelElite" or "Dragon_PixelRare"))
            decor.eliteBadge:Show()
            if uf.ClassificationFrame then pcall(uf.ClassificationFrame.SetAlpha, uf.ClassificationFrame, 0) end
        else
            decor.eliteBadge:Hide()
            if uf.ClassificationFrame then pcall(uf.ClassificationFrame.SetAlpha, uf.ClassificationFrame, 1) end
        end
    end

    -- Offset left pointing gauntlet cleanly past the 8-bit dragon badge if shown; anchor right arrow cleanly past level box if shown!
    if decor.leftArrow then
        decor.leftArrow:ClearAllPoints()
        decor.leftArrow:SetPoint("RIGHT", decor.border, "LEFT", (isElite or isRare) and -26 or -3, 0)
    end
    if decor.rightArrow then
        decor.rightArrow:ClearAllPoints()
        local rightAnchor = (uf.LevelFrame and uf.LevelFrame:IsShown()) and uf.LevelFrame or decor.border
        decor.rightArrow:SetPoint("LEFT", rightAnchor, "RIGHT", 3, 0)
    end

    if isTarget then
        AIO.Theme:SetBorderColor(decor.border, p.accent[1], p.accent[2], p.accent[3], 1.0, true)
        if db.targetArrows ~= false then
            decor.leftArrow:Show()
            if decor.leftArrow.Anim and not decor.leftArrow.Anim:IsPlaying() then
                decor.leftArrow.Anim:Play()
            end
            decor.rightArrow:Show()
        else
            decor.leftArrow:Hide()
            if decor.leftArrow.Anim then decor.leftArrow.Anim:Stop() end
            decor.rightArrow:Hide()
        end
    else
        if isElite then
            AIO.Theme:SetBorderColor(decor.border, 0.86, 0.68, 0.24, 0.95, true)
        elseif isRare then
            AIO.Theme:SetBorderColor(decor.border, 0.72, 0.78, 0.88, 0.95, true)
        else
            AIO.Theme:SetBorderColor(decor.border, p.border[1], p.border[2], p.border[3], 0.95, true)
        end
        decor.leftArrow:Hide()
        if decor.leftArrow.Anim then decor.leftArrow.Anim:Stop() end
        decor.rightArrow:Hide()
    end
end

function NP:StylePlate(plate, unit)
    if not plate then return end
    local uf = plate.UnitFrame
    if not uf then return end
    if isPlayerPersonalPlate(unit) then return end

    local db = AIO.db and AIO.db.nameplates
    local enabled = db and db.enabled == true
    local hp = getHealthBar(uf)
    local cb = getCastBar(uf)
    local nameFS = getNameText(uf)
    local st = plateState[uf]

    if not enabled then
        -- Cleanly restore 100% standard Blizzard nameplate visuals (Atlas-safe)!
        if hp and st then
            local barTex = hp.GetStatusBarTexture and hp:GetStatusBarTexture()
            if st.origHPBarAtlas and barTex and barTex.SetAtlas then
                pcall(barTex.SetAtlas, barTex, st.origHPBarAtlas, false)
            elseif st.origHPBarTex then
                pcall(hp.SetStatusBarTexture, hp, st.origHPBarTex)
            end
            if hp.border then pcall(hp.border.SetAlpha, hp.border, 1) end
            if uf.HealthBarsContainer and uf.HealthBarsContainer.border then
                pcall(uf.HealthBarsContainer.border.SetAlpha, uf.HealthBarsContainer.border, 1)
            end
            if CompactUnitFrame_UpdateHealthColor then
                pcall(CompactUnitFrame_UpdateHealthColor, uf)
            end
        end
        if st and st.decor then
            st.decor.border:Hide()
            st.decor.trail:Hide()
            if st.decor.trough then st.decor.trough:Hide() end
            st.decor.leftArrow:Hide()
            if st.decor.leftArrow.Anim then st.decor.leftArrow.Anim:Stop() end
            st.decor.rightArrow:Hide()
            if st.decor.eliteBadge then st.decor.eliteBadge:Hide() end
        end
        if uf.ClassificationFrame then pcall(uf.ClassificationFrame.SetAlpha, uf.ClassificationFrame, 1) end
        if cb and st then
            local cTex = cb.GetStatusBarTexture and cb:GetStatusBarTexture()
            if st.origCastAtlas and cTex and cTex.SetAtlas then
                pcall(cTex.SetAtlas, cTex, st.origCastAtlas, false)
            elseif st.origCastTex then
                pcall(cb.SetStatusBarTexture, cb, st.origCastTex)
            end
            if st.castDecor then st.castDecor.border:Hide() end
            local cbTxt = cb.Text or cb.text
            if cbTxt and st.origCastFont then
                pcall(cbTxt.SetFont, cbTxt, st.origCastFont[1], st.origCastFont[2], st.origCastFont[3])
            end
        end
        if nameFS and st and st.origNameFont then
            pcall(nameFS.SetFont, nameFS, st.origNameFont[1], st.origNameFont[2], st.origNameFont[3])
        end
        return
    end

    skinnedUnits[uf] = true
    st = getPlateState(uf)

    -- 1. Health Bar: 8-bit bar texture + 2px pixel border + damage trail
    if hp then
        local decor = ensureHealthDecor(uf, hp)
        pcall(hp.SetStatusBarTexture, hp, AIO.Theme:GetBarTexture())
        if hp.border then pcall(hp.border.SetAlpha, hp.border, 0) end
        if uf.HealthBarsContainer and uf.HealthBarsContainer.border then
            pcall(uf.HealthBarsContainer.border.SetAlpha, uf.HealthBarsContainer.border, 0)
        end
        decor.border:Show()
        if decor.trough then decor.trough:Show() end
        updateTrail(uf, unit)
        updateTargetHighlight(uf, unit)
    end

    -- 2. Name Font: crisp 8-bit pixel font (supports tiny sizes down to 4pt!)
    if nameFS and nameFS.GetFont and nameFS.SetFont then
        if not st.origNameFont then
            local ok, p, sz, fl = pcall(nameFS.GetFont, nameFS)
            if ok and p and sz then st.origNameFont = { p, sz, fl or "" } end
        end
        local wantSz = math.max(4, tonumber(db.fontSize) or 11)
        local fontPath = AIO.Theme.Font or AIO.Theme.FontPaths.PixelRPG
        local mono = (AIO.Theme:GetFontMode() ~= "Classic") and (AIO.db and AIO.db.general and AIO.db.general.monochromeFont == true)
        pcall(nameFS.SetFont, nameFS, fontPath, wantSz, mono and "MONOCHROME, OUTLINE" or "OUTLINE")
    end

    -- 3. Castbar: optional 8-bit pixel bar texture + 2px border + pixel font
    if cb then
        local cDecor = ensureCastDecor(uf, cb)
        if db.skinCastbar ~= false then
            pcall(cb.SetStatusBarTexture, cb, AIO.Theme:GetBarTexture())
            cDecor.border:Show()
            local p = AIO.Theme:Get()
            AIO.Theme:SetBorderColor(cDecor.border, p.border[1], p.border[2], p.border[3], 0.95, true)
            local cbTxt = cb.Text or cb.text
            if cbTxt and cbTxt.GetFont and cbTxt.SetFont then
                if not st.origCastFont then
                    local ok, fp, fsz, ffl = pcall(cbTxt.GetFont, cbTxt)
                    if ok and fp and fsz then st.origCastFont = { fp, fsz, ffl or "" } end
                end
                local cbSz = math.max(4, (tonumber(db.fontSize) or 11) - 1)
                local fontPath = AIO.Theme.Font or AIO.Theme.FontPaths.PixelRPG
                local mono = (AIO.Theme:GetFontMode() ~= "Classic") and (AIO.db and AIO.db.general and AIO.db.general.monochromeFont == true)
                pcall(cbTxt.SetFont, cbTxt, fontPath, cbSz, mono and "MONOCHROME, OUTLINE" or "OUTLINE")
            end
        else
            local cTex = cb.GetStatusBarTexture and cb:GetStatusBarTexture()
            if st.origCastAtlas and cTex and cTex.SetAtlas then
                pcall(cTex.SetAtlas, cTex, st.origCastAtlas, false)
            elseif st.origCastTex then
                pcall(cb.SetStatusBarTexture, cb, st.origCastTex)
            end
            cDecor.border:Hide()
        end
    end
end

function NP:ApplyCVars()
    local db = AIO.db and AIO.db.nameplates
    if not db or not db.enabled then return end
    AIO:DeferOutOfCombat("np_cvars", function()
        if db.globalScale then
            AIO:SetCVarSafe("nameplateGlobalScale", string.format("%.2f", db.globalScale))
        end
        if db.selectedScale then
            AIO:SetCVarSafe("nameplateSelectedScale", string.format("%.2f", db.selectedScale))
        end
    end)
end

function NP:RefreshAllPlates()
    if not C_NamePlate or not C_NamePlate.GetNamePlates then return end
    local plates = C_NamePlate.GetNamePlates()
    if type(plates) ~= "table" then return end
    for i = 1, #plates do
        local plate = plates[i]
        local unit = plate and plate.UnitFrame and plate.UnitFrame.unit
        if plate then
            self:StylePlate(plate, unit)
        end
    end
end

function NP:Init()
    AIO:RegisterEvent("NAME_PLATE_UNIT_ADDED", function(_, unit)
        if not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then return end
        local plate = C_NamePlate.GetNamePlateForUnit(unit)
        if plate then
            activePlates[unit] = plate
            NP:StylePlate(plate, unit)
        end
    end)

    AIO:RegisterEvent("NAME_PLATE_UNIT_REMOVED", function(_, unit)
        activePlates[unit] = nil
    end)

    AIO:RegisterEvent("PLAYER_TARGET_CHANGED", function()
        if not (AIO.db and AIO.db.nameplates and AIO.db.nameplates.enabled) then return end
        for unit, plate in pairs(activePlates) do
            if plate and plate.UnitFrame then
                updateTargetHighlight(plate.UnitFrame, unit)
            end
        end
    end)

    AIO:RegisterEvent("UNIT_HEALTH", function(_, unit)
        if not (AIO.db and AIO.db.nameplates and AIO.db.nameplates.enabled) then return end
        local plate = activePlates[unit]
        if plate and plate.UnitFrame then
            updateTrail(plate.UnitFrame, unit)
            local st = plateState[plate.UnitFrame]
            if AIO.Readable(UnitIsDeadOrGhost(unit)) == true and st and st.decor and AIO.FX and AIO.FX.NameplateDeathBurst then
                local cls = AIO.Readable(UnitClassification(unit))
                local isMajor = (cls == "worldboss" or cls == "elite" or cls == "rareelite")
                AIO.FX:NameplateDeathBurst(st.decor.border, isMajor)
            end
        end
    end)

    AIO:RegisterEvent("UNIT_COMBAT", function(_, unit, action, flags)
        if not (AIO.db and AIO.db.nameplates and AIO.db.nameplates.enabled) then return end
        local plate = activePlates[unit]
        local st = plate and plate.UnitFrame and plateState[plate.UnitFrame]
        if not st or not st.decor then return end
        if AIO.Readable(action) == "WOUND" and AIO.FX and AIO.FX.HitFlash then
            local isCrit = (AIO.Readable(flags) == "CRITICAL")
            AIO.FX:HitFlash(st.decor.border, nil, isCrit)
        end
    end)

    -- Keep our 8-bit bar texture intact whenever Blizzard's CompactUnitFrame refreshes a nameplate!
    if CompactUnitFrame_UpdateHealthColor then
        hooksecurefunc("CompactUnitFrame_UpdateHealthColor", function(frame)
            if not (AIO.db and AIO.db.nameplates and AIO.db.nameplates.enabled) then return end
            if frame and skinnedUnits[frame] then
                local hp = getHealthBar(frame)
                if hp then pcall(hp.SetStatusBarTexture, hp, AIO.Theme:GetBarTexture()) end
            end
        end)
    end

    if AIO.db and AIO.db.nameplates and AIO.db.nameplates.enabled then
        self:ApplyCVars()
        C_Timer.After(0.5, function() self:RefreshAllPlates() end)
    end
end

function NP:GetTargetPlateBorder()
    if not (AIO.db and AIO.db.nameplates and AIO.db.nameplates.enabled) then return nil end
    if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, "target")
        local st = ok and plate and plate.UnitFrame and plateState[plate.UnitFrame]
        if st and st.decor then return st.decor.border end
    end
    for unit, plate in pairs(activePlates) do
        local ok, eq = pcall(UnitIsUnit, unit, "target")
        local st = ok and AIO.Readable(eq) == true and plate and plate.UnitFrame and plateState[plate.UnitFrame]
        if st and st.decor then return st.decor.border end
    end
    return nil
end

function NP:Refresh()
    self:ApplyCVars()
    self:RefreshAllPlates()
end

function NP:ApplyTheme()
    self:RefreshAllPlates()
end
