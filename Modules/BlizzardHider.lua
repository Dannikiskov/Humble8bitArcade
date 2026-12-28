local _, AIO = ...
local BH = AIO:RegisterModule("BlizzardHider")

-- Edit Mode-Safe Blizzard Unit Frame Hiding & Default Player Castbar Preservation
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
        cb:HookScript("OnShow", function(bar)
            if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
            if bar.SetIgnoreParentAlpha then pcall(bar.SetIgnoreParentAlpha, bar, true) end
            if bar.SetAlpha then pcall(bar.SetAlpha, bar, 1) end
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

function BH:Init()
    if not (AIO.db and AIO.db.unitFrames and AIO.db.unitFrames.enabled and AIO.db.unitFrames.hideBlizzard) then
        return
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

    preserveAllCastbars()
    C_Timer.After(0.5, preserveAllCastbars)
    if EventRegistry and EventRegistry.RegisterCallback then
        pcall(EventRegistry.RegisterCallback, EventRegistry, "EditMode.Exit", function()
            C_Timer.After(0.1, preserveAllCastbars)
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
end
