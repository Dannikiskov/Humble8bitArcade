local _, AIO = ...
local BH = AIO:RegisterModule("BlizzardHider")

-- Edit Mode-Safe Blizzard Unit Frame Hiding & Default Player Castbar Preservation
local preservedCastbars = {}
local castbarMoverReg = {}
local castbarPosGuarded = {}
local castbarMoverLock = {}
local castbarPosQueued = {}
local castbarParentLock = {}
local castbarParentQueued = {}
local auraContainerHooked = false
local auraAnchorLock = false
local auraLayoutQueued = false
local origBuffFilter = nil

local function getTargetAuraContainer()
    local tf = _G.TargetFrame
    if tf and tf.GetAuraContainer then
        local ok, ac = pcall(tf.GetAuraContainer, tf)
        if ok and ac then return ac end
    end
    return nil
end

function BH:HasNativeTargetAuras()
    if not (AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.enabled ~= false and AIO.db.unitFrames.hideBlizzard ~= false) then
        return false
    end
    return getTargetAuraContainer() ~= nil
end

local AURA_ANCHOR_MAP = {
    TOPLEFT     = { myPt = "BOTTOMLEFT",  relPt = "TOPLEFT",     mirrorV = true  },
    TOPRIGHT    = { myPt = "BOTTOMRIGHT", relPt = "TOPRIGHT",    mirrorV = true  },
    BOTTOMLEFT  = { myPt = "TOPLEFT",     relPt = "BOTTOMLEFT",  mirrorV = false },
    BOTTOMRIGHT = { myPt = "TOPRIGHT",    relPt = "BOTTOMRIGHT", mirrorV = false },
    LEFT        = { myPt = "TOPRIGHT",    relPt = "TOPLEFT",     mirrorV = false },
    RIGHT       = { myPt = "TOPLEFT",     relPt = "TOPRIGHT",    mirrorV = false },
}

-- Pure frame positioning only (touches ZERO ManagedAuraContainer dirty flags — safe inside ProcessDirtyFlags callbacks!)
local function reanchorTargetAuraContainer(ac, targetFrame, tdb)
    if AIO.PreservedBlizzardChildren then
        AIO.PreservedBlizzardChildren[ac] = true
    end
    if ac.SetIgnoreParentAlpha then pcall(ac.SetIgnoreParentAlpha, ac, true) end
    if ac.SetIgnoreParentScale then pcall(ac.SetIgnoreParentScale, ac, true) end
    if ac.SetAlpha then pcall(ac.SetAlpha, ac, 1) end
    if ac.SetScale then pcall(ac.SetScale, ac, (targetFrame:GetScale() or 1)) end
    if ac.SetFrameStrata then pcall(ac.SetFrameStrata, ac, "MEDIUM") end

    local anchorSpec = AURA_ANCHOR_MAP[tdb.auraAnchor or "TOPLEFT"] or AURA_ANCHOR_MAP.TOPLEFT
    local ox = tonumber(tdb.auraX) or 2
    local oy = tonumber(tdb.auraY) or 8
    auraAnchorLock = true
    pcall(ac.ClearAllPoints, ac)
    pcall(ac.SetPoint, ac, anchorSpec.myPt, targetFrame, anchorSpec.relPt, ox, oy)
    auraAnchorLock = false
    return anchorSpec
end

-- Layout config setters (MUST only run outside ManagedAuraContainer:ProcessDirtyFlags!)
local function applyTargetAuraLayout(ac, tdb, inCombat)
    local iconSize = math.max(12, math.min(48, tonumber(tdb.auraSize) or 22))
    local smallSize = math.max(12, iconSize - 2)
    local perLine = math.max(1, math.min(12, math.floor(tonumber(tdb.auraPerLine) or 6)))
    local maxLines = math.max(1, math.min(6, math.floor(tonumber(tdb.auraMaxLines) or 3)))
    local spacing = 4
    local lineWidth = perLine * iconSize + math.max(0, perLine - 1) * spacing + 1
    local maxTotal = perLine * maxLines
    local hideBuffs = (tdb.auraBuffsOutOfCombatOnly == true) and (inCombat == true)
    local anchorSpec = AURA_ANCHOR_MAP[tdb.auraAnchor or "TOPLEFT"] or AURA_ANCHOR_MAP.TOPLEFT

    if ac.SetLargeAuraSize then pcall(ac.SetLargeAuraSize, ac, iconSize) end
    if ac.SetSmallAuraSize then pcall(ac.SetSmallAuraSize, ac, smallSize) end
    if ac.SetFlowLayoutSpacing then pcall(ac.SetFlowLayoutSpacing, ac, spacing, spacing) end
    -- Constrain all visible rows to exact lineWidth so N icons/row wraps accurately!
    if ac.SetConstrainedFlowLayoutLineSize then pcall(ac.SetConstrainedFlowLayoutLineSize, ac, lineWidth) end
    if ac.SetNumConstrainedFlowLayoutLines then pcall(ac.SetNumConstrainedFlowLayoutLines, ac, maxLines) end
    if ac.SetFlowLayoutMaximumLineSize then pcall(ac.SetFlowLayoutMaximumLineSize, ac, lineWidth) end
    if ac.SetFlowLayoutMirroredVertically then pcall(ac.SetFlowLayoutMirroredVertically, ac, anchorSpec.mirrorV) end
    if ac.SetMaxDebuffs then pcall(ac.SetMaxDebuffs, ac, maxTotal) end
    if ac.SetMaxBuffs then
        pcall(ac.SetMaxBuffs, ac, hideBuffs and 0 or maxTotal)
    elseif ac.SetBuffFilterString then
        if origBuffFilter == nil and ac.GetBuffFilterString then
            local okF, fStr = pcall(ac.GetBuffFilterString, ac)
            if okF then origBuffFilter = fStr or "HELPFUL" end
        end
        pcall(ac.SetBuffFilterString, ac, hideBuffs and "NONE" or (origBuffFilter or "HELPFUL"))
    end
    if ac.SetMaxAuras then pcall(ac.SetMaxAuras, ac, maxTotal) end
    if ac.SetMaximumFlowLayoutLines then pcall(ac.SetMaximumFlowLayoutLines, ac, maxLines) end
end

function BH:SyncTargetAuras(applyLayout, inCombatOverride)
    local ac = getTargetAuraContainer()
    if not ac then return end
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end

    local uf = AIO:GetModule("UnitFrames")
    local targetFrame = uf and uf.Frames and uf.Frames.target
    local tdb = AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.target
    local want = self:HasNativeTargetAuras()
        and tdb
        and tdb.showAuras ~= false
        and targetFrame ~= nil

    if want then
        reanchorTargetAuraContainer(ac, targetFrame, tdb)
        if applyLayout then
            local inCombat = inCombatOverride
            if inCombat == nil then
                inCombat = (AIO.Readable(UnitAffectingCombat("player")) == true) or InCombatLockdown()
            end
            applyTargetAuraLayout(ac, tdb, inCombat)
        end
    else
        if ac.SetIgnoreParentAlpha then pcall(ac.SetIgnoreParentAlpha, ac, false) end
        if ac.SetIgnoreParentScale then pcall(ac.SetIgnoreParentScale, ac, false) end
        if not InCombatLockdown() and _G.TargetFrame then
            auraAnchorLock = true
            if _G.TargetFrame.ConfigureAuraContainer then pcall(_G.TargetFrame.ConfigureAuraContainer, _G.TargetFrame) end
            if _G.TargetFrame.AnchorAuraContainer then pcall(_G.TargetFrame.AnchorAuraContainer, _G.TargetFrame) end
            auraAnchorLock = false
        end
    end
end

local function queueDeferredAuraLayout()
    if auraLayoutQueued then return end
    auraLayoutQueued = true
    C_Timer.After(0, function()
        auraLayoutQueued = false
        BH:SyncTargetAuras(true)
    end)
end

local function hookTargetAuraContainer()
    if auraContainerHooked then return end
    local tf = _G.TargetFrame
    if not (tf and tf.GetAuraContainer) then return end
    auraContainerHooked = true
    local function onAnchorOnly()
        if auraAnchorLock then return end
        BH:SyncTargetAuras(false)
    end
    local function onConfigure()
        if auraAnchorLock then return end
        BH:SyncTargetAuras(false)
        queueDeferredAuraLayout()
    end
    if tf.ConfigureAuraContainer then hooksecurefunc(tf, "ConfigureAuraContainer", onConfigure) end
    if tf.AnchorAuraContainer then hooksecurefunc(tf, "AnchorAuraContainer", onAnchorOnly) end
    if tf.UpdateAuraContainerAnchors then hooksecurefunc(tf, "UpdateAuraContainerAnchors", onAnchorOnly) end
end

local function ensureCastbarParent(cb)
    if not cb or (EditModeManagerFrame and EditModeManagerFrame:IsShown()) then return end
    if InCombatLockdown() then
        AIO:DeferOutOfCombat("uf_castbar_parent", function() ensureCastbarParent(cb) end)
        return
    end
    local par = cb.GetParent and cb:GetParent()
    if par and par ~= UIParent then
        castbarParentLock[cb] = true
        pcall(cb.SetParent, cb, UIParent)
        castbarParentLock[cb] = nil
    end
    if cb.SetIgnoreParentAlpha then pcall(cb.SetIgnoreParentAlpha, cb, true) end
    if cb.SetIgnoreParentScale then pcall(cb.SetIgnoreParentScale, cb, true) end
    if cb.SetAlpha then pcall(cb.SetAlpha, cb, 1) end
    if cb.SetScale then
        pcall(cb.SetScale, cb, (AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.castbarScale) or 1.0)
    end
    if AIO.Mover and AIO.Mover.Frames and AIO.Mover.Frames.DefaultCastbar then
        AIO.Mover:ApplyOne("DefaultCastbar")
    end
end

local function preserveCastbar(cb, reparentToUI)
    if not cb then return end
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
    if reparentToUI then
        ensureCastbarParent(cb)
    else
        if cb.SetIgnoreParentAlpha then pcall(cb.SetIgnoreParentAlpha, cb, true) end
        if cb.SetIgnoreParentScale then pcall(cb.SetIgnoreParentScale, cb, true) end
        if cb.SetAlpha then pcall(cb.SetAlpha, cb, 1) end
    end
    if not preservedCastbars[cb] and cb.HookScript then
        preservedCastbars[cb] = true
        cb:HookScript("OnShow", function(bar)
            if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
            if reparentToUI and not InCombatLockdown() then
                local par = bar.GetParent and bar:GetParent()
                if par and par ~= UIParent then
                    castbarParentLock[bar] = true
                    pcall(bar.SetParent, bar, UIParent)
                    castbarParentLock[bar] = nil
                end
            end
            if bar.SetIgnoreParentAlpha then pcall(bar.SetIgnoreParentAlpha, bar, true) end
            if bar.SetAlpha then pcall(bar.SetAlpha, bar, 1) end
        end)
        if reparentToUI and cb.SetParent then
            hooksecurefunc(cb, "SetParent", function(bar, newParent)
                if castbarParentLock[bar] or newParent == UIParent then return end
                if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
                if castbarParentQueued[bar] then return end
                castbarParentQueued[bar] = true
                C_Timer.After(0, function()
                    castbarParentQueued[bar] = nil
                    ensureCastbarParent(bar)
                end)
            end)
        end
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

function BH:Init()
    if not (AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.enabled and AIO.db.unitFrames.hideBlizzard) then
        return
    end
    -- Preserve TargetFrame's native secret-safe AuraContainer before SoftHide disables mouse on children!
    local targetAC = getTargetAuraContainer()
    if targetAC and AIO.PreservedBlizzardChildren then
        AIO.PreservedBlizzardChildren[targetAC] = true
    end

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

    hookTargetAuraContainer()
    preserveAllCastbars()
    AIO:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        if AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.target and AIO.db.unitFrames.target.auraBuffsOutOfCombatOnly then
            BH:SyncTargetAuras(true, true)
        end
    end)
    AIO:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        if AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.target and AIO.db.unitFrames.target.auraBuffsOutOfCombatOnly then
            BH:SyncTargetAuras(true, false)
        end
    end)
    local function restoreCastbarAfterTransit()
        C_Timer.After(0.2, preserveAllCastbars)
    end
    AIO:RegisterEvent("PLAYER_CONTROL_GAINED", restoreCastbarAfterTransit)
    AIO:RegisterEvent("UNIT_EXITED_VEHICLE", function(_, unit)
        if unit == "player" then restoreCastbarAfterTransit() end
    end)
    AIO:RegisterEvent("PLAYER_ENTERING_WORLD", restoreCastbarAfterTransit)
    C_Timer.After(0.5, function()
        preserveAllCastbars()
        BH:SyncTargetAuras(true)
    end)
    if EventRegistry and EventRegistry.RegisterCallback then
        pcall(EventRegistry.RegisterCallback, EventRegistry, "EditMode.Enter", function()
            local ac = getTargetAuraContainer()
            if ac then
                if ac.SetIgnoreParentAlpha then pcall(ac.SetIgnoreParentAlpha, ac, false) end
                if ac.SetIgnoreParentScale then pcall(ac.SetIgnoreParentScale, ac, false) end
                if not InCombatLockdown() and _G.TargetFrame then
                    auraAnchorLock = true
                    if _G.TargetFrame.ConfigureAuraContainer then pcall(_G.TargetFrame.ConfigureAuraContainer, _G.TargetFrame) end
                    if _G.TargetFrame.AnchorAuraContainer then pcall(_G.TargetFrame.AnchorAuraContainer, _G.TargetFrame) end
                    auraAnchorLock = false
                end
            end
        end)
        pcall(EventRegistry.RegisterCallback, EventRegistry, "EditMode.Exit", function()
            C_Timer.After(0.1, function()
                preserveAllCastbars()
                BH:SyncTargetAuras(true)
            end)
        end)
    end
end

function BH:Refresh()
    local cbSc = (AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.castbarScale) or 1.0
    local playerCB = _G.PlayerCastingBarFrame or _G.CastingBarFrame
    if playerCB and playerCB.SetScale then
        AIO:DeferOutOfCombat("uf_castbar_scale", function()
            pcall(playerCB.SetScale, playerCB, cbSc)
            if AIO.Mover and AIO.Mover.Frames and AIO.Mover.Frames.DefaultCastbar then
                AIO.Mover:ApplyOne("DefaultCastbar")
            end
        end)
    end
    self:SyncTargetAuras(true)
end
