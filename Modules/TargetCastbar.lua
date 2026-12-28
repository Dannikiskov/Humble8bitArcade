local _, AIO = ...
local TCB = AIO:RegisterModule("TargetCastbar")

-- Integrated 8-Bit Tactile Target Castbar (docked below Target frame, movable in /h8a move!)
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
    TCB.Frame = holder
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

local function onTargetCastUpdate(frame)
    if not (frame._casting or frame._channeling) then
        frame:SetScript("OnUpdate", nil)
        return
    end
    if frame._useDurationObj then return end
    local now = GetTime()
    local dur = math.max(0.05, (frame._endSec or now) - (frame._startSec or now))
    local rem = (frame._endSec or now) - now
    if rem <= 0 then
        stopTargetCastbar(false)
        return
    end
    local val = frame._channeling and rem or (now - (frame._startSec or now))
    frame.Bar:SetMinMaxValues(0, dur)
    frame.Bar:SetValue(math.max(0, math.min(dur, val)))
    frame.TimeText:SetText(string.format("%.1fs", rem))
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

function TCB:Init()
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
    self:Refresh()
end

function TCB:Refresh()
    if not targetCB then return end
    local on = AIO.db.unitFrames.enabled ~= false
    local mainSc = AIO.db.unitFrames.scale or 1.0
    local tw = (AIO.db.unitFrames.target and AIO.db.unitFrames.target.width) or 258
    targetCB:SetSize(tw, 20)
    targetCB:SetScale(mainSc)
    targetCB.Bar:SetStatusBarTexture(AIO.Theme:GetBarTexture())
    if AIO.Mover then AIO.Mover:SetEnabled("TargetCastbar", on) end
    if not on then stopTargetCastbar(false) end
end

function TCB:ApplyTheme()
    self:Refresh()
end
