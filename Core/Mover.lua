local _, AIO = ...

local Mover = {}
AIO.Mover = Mover

Mover.Frames = {}
Mover.Order = {}
Mover.LockedFrames = {}
Mover.Unlocked = false
Mover.InEditMode = false
Mover.GridSize = 16
Mover.Selected = nil

local gridFrame
local controlBar
local editModeHooked = false
local editModeSnapshot = nil

local function copyMoversTable(src)
    local dst = {}
    if type(src) ~= "table" then return dst end
    for k, v in pairs(src) do
        if type(v) == "table" then
            dst[k] = { v[1], v[2], v[3], v[4] }
        end
    end
    return dst
end

local function getSnapStep()
    if Mover.InEditMode and EditModeManagerFrame and EditModeManagerFrame.GetGridSpacing then
        local ok, sp = pcall(EditModeManagerFrame.GetGridSpacing, EditModeManagerFrame)
        if ok and type(sp) == "number" and sp >= 8 and sp <= 128 then
            return sp
        end
    end
    return Mover.GridSize
end

local function getScaleRatio(frame)
    local uiScale = (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    local fScale = (frame and frame.GetEffectiveScale and frame:GetEffectiveScale()) or uiScale
    if uiScale <= 0 then uiScale = 1 end
    if fScale <= 0 then fScale = uiScale end
    return fScale / uiScale
end

local function captureOrigPoints(entry)
    if not entry or not entry.keepDefaultPosition or entry.origPoints or not entry.frame then return end
    local num = entry.frame.GetNumPoints and entry.frame:GetNumPoints() or 0
    if num > 0 then
        local pts = {}
        for i = 1, num do
            local p1, relTo, p2, ox, oy = entry.frame:GetPoint(i)
            if p1 then
                pts[#pts + 1] = { p1, relTo, p2, ox, oy }
            end
        end
        if #pts > 0 then
            entry.origPoints = pts
        end
    end
end

local function restoreOrigPosition(entry)
    if not entry or not entry.frame or not entry.keepDefaultPosition then return end
    AIO:DeferOutOfCombat("mover_reset_" .. entry.key, function()
        Mover.LockedFrames[entry.frame] = true
        if entry.origPoints and #entry.origPoints > 0 then
            entry.frame:ClearAllPoints()
            for i = 1, #entry.origPoints do
                local pt = entry.origPoints[i]
                pcall(entry.frame.SetPoint, entry.frame, pt[1], pt[2], pt[3], pt[4], pt[5])
            end
        elseif entry.onReset then
            pcall(entry.onReset, entry.frame)
        end
        Mover.LockedFrames[entry.frame] = nil
        if entry.onMoved then pcall(entry.onMoved, entry.frame) end
        Mover:ApplyOne(entry.key)
    end)
end

local function createGridOverlay()
    if gridFrame then return gridFrame end
    gridFrame = CreateFrame("Frame", "Humble8BitMoverGrid", UIParent)
    gridFrame:SetAllPoints(UIParent)
    gridFrame:SetFrameStrata("BACKGROUND")
    gridFrame:Hide()

    local sw, sh = GetScreenWidth(), GetScreenHeight()
    local step = 64

    for x = 0, sw, step do
        local line = gridFrame:CreateTexture(nil, "BACKGROUND")
        line:SetColorTexture(1, 1, 1, 0.06)
        line:SetWidth(1)
        line:SetPoint("TOPLEFT", gridFrame, "TOPLEFT", x, 0)
        line:SetPoint("BOTTOMLEFT", gridFrame, "BOTTOMLEFT", x, 0)
    end
    for y = 0, sh, step do
        local line = gridFrame:CreateTexture(nil, "BACKGROUND")
        line:SetColorTexture(1, 1, 1, 0.06)
        line:SetHeight(1)
        line:SetPoint("BOTTOMLEFT", gridFrame, "BOTTOMLEFT", 0, y)
        line:SetPoint("BOTTOMRIGHT", gridFrame, "BOTTOMRIGHT", 0, y)
    end

    local cx = gridFrame:CreateTexture(nil, "ARTWORK")
    cx:SetColorTexture(0.95, 0.78, 0.25, 0.45)
    cx:SetWidth(1)
    cx:SetPoint("TOP", gridFrame, "TOP", 0, 0)
    cx:SetPoint("BOTTOM", gridFrame, "BOTTOM", 0, 0)

    local cy = gridFrame:CreateTexture(nil, "ARTWORK")
    cy:SetColorTexture(0.95, 0.78, 0.25, 0.45)
    cy:SetHeight(1)
    cy:SetPoint("LEFT", gridFrame, "LEFT", 0, 0)
    cy:SetPoint("RIGHT", gridFrame, "RIGHT", 0, 0)

    return gridFrame
end

local function styleMoverUIFont(fs, size, flags, colorKey)
    if AIO.UI and AIO.UI.StyleFont then
        AIO.UI:StyleFont(fs, size, flags, colorKey)
    else
        local stdFont = (GameFontNormal and select(1, GameFontNormal:GetFont())) or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
        pcall(fs.SetFont, fs, stdFont, size or 11, flags or "OUTLINE")
        if colorKey and AIO.Theme and AIO.Theme.Get then
            local p = AIO.Theme:Get()
            local c = p and p[colorKey]
            if c then fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end
        end
    end
end

local function makeControlButton(parent, label, w, h, onClick)
    local b = AIO.Theme:CreateButton(parent, label, w, h, onClick)
    if b._aioHoverHand then b._aioHoverHand:Hide(); b._aioHoverHand = nil end
    b._aioTextPadL = 4
    if b.Text then
        b.Text:ClearAllPoints()
        b.Text:SetPoint("LEFT", b, "LEFT", 4, 0)
        b.Text:SetPoint("RIGHT", b, "RIGHT", -4, 0)
        b.Text:SetJustifyH("CENTER")
        styleMoverUIFont(b.Text, 11, "OUTLINE", "text")
    end
    return b
end

local function createControlBar()
    if controlBar then return controlBar end
    controlBar = CreateFrame("Frame", "Humble8BitMoverControl", UIParent)
    controlBar:SetSize(496, 82)
    controlBar:SetPoint("TOP", UIParent, "TOP", 0, -48)
    controlBar:SetFrameStrata("DIALOG")
    controlBar:SetFrameLevel(80)
    controlBar:EnableMouse(true)
    controlBar:SetMovable(true)
    controlBar:SetClampedToScreen(true)
    controlBar:RegisterForDrag("LeftButton")
    controlBar:SetScript("OnDragStart", controlBar.StartMoving)
    controlBar:SetScript("OnDragStop", function(selfBar)
        selfBar:StopMovingOrSizing()
        local cx, cy = selfBar:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if cx and cy and ux and uy and AIO.db then
            AIO.db.movers = AIO.db.movers or {}
            local storeKey = Mover.InEditMode and "_editModeBar" or "_moverBar"
            AIO.db.movers[storeKey] = { "CENTER", "CENTER", math.floor((cx - ux) + 0.5), math.floor((cy - uy) + 0.5) }
        end
    end)
    AIO.Theme:StylePanel(controlBar, { accentRim = true, accentBorder = true })

    local title = controlBar:CreateFontString(nil, "OVERLAY")
    title:SetPoint("TOPLEFT", controlBar, "TOPLEFT", 14, -10)
    title:SetPoint("TOPRIGHT", controlBar, "TOPRIGHT", -14, -10)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    styleMoverUIFont(title, 13, "OUTLINE", "accent")
    title:SetText("Humble8Bit HUD Mover")
    controlBar.Title = title

    local info = controlBar:CreateFontString(nil, "OVERLAY")
    info:SetPoint("TOPLEFT", controlBar, "TOPLEFT", 14, -29)
    info:SetPoint("TOPRIGHT", controlBar, "TOPRIGHT", -14, -29)
    info:SetJustifyH("LEFT")
    info:SetWordWrap(false)
    styleMoverUIFont(info, 11, "OUTLINE", "textMuted")
    info:SetText("Drag frames | Shift+Drag snaps to grid | Right-click resets | ESC locks")
    controlBar.Info = info

    local btn1 = makeControlButton(controlBar, "Lock & Save", 112, 24, function()
        if Mover.InEditMode then
            Mover:RevertEditMode()
        else
            Mover:Lock()
        end
    end)
    btn1:SetPoint("BOTTOMLEFT", controlBar, "BOTTOMLEFT", 14, 10)
    controlBar.Btn1 = btn1

    local btn2 = makeControlButton(controlBar, "Toggle Grid", 112, 24, function()
        if Mover.InEditMode then
            if Mover.Selected then
                Mover:ResetOne(Mover.Selected)
            else
                AIO:Print("Click an H8A frame first to reset it.")
            end
        else
            if gridFrame then gridFrame:SetShown(not gridFrame:IsShown()) end
        end
    end)
    btn2:SetPoint("LEFT", btn1, "RIGHT", 8, 0)
    controlBar.Btn2 = btn2

    local btn3 = makeControlButton(controlBar, "Reset All", 112, 24, function()
        Mover:ResetAll()
    end)
    btn3:SetPoint("LEFT", btn2, "RIGHT", 8, 0)
    controlBar.Btn3 = btn3

    local btn4 = makeControlButton(controlBar, "Settings", 112, 24, function()
        if not Mover.InEditMode then Mover:Lock() end
        local cfg = AIO:GetModule("ConfigUI")
        if cfg and cfg.Open then cfg:Open() end
    end)
    btn4:SetPoint("LEFT", btn3, "RIGHT", 8, 0)
    controlBar.Btn4 = btn4

    controlBar:EnableKeyboard(true)
    if not InCombatLockdown() then controlBar:SetPropagateKeyboardInput(true) end
    controlBar:SetScript("OnKeyDown", function(self, key)
        if not Mover.Unlocked then
            if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
            return
        end
        -- In native Edit Mode, let Blizzard's EditModeManagerFrame handle ESCAPE!
        if key == "ESCAPE" then
            if Mover.InEditMode then
                if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
                return
            end
            if not InCombatLockdown() then self:SetPropagateKeyboardInput(false) end
            Mover:Lock()
            return
        end
        if not Mover.Selected then
            if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
            return
        end
        local dx, dy = 0, 0
        local step = IsShiftKeyDown() and 10 or 1
        if key == "LEFT" then dx = -step
        elseif key == "RIGHT" then dx = step
        elseif key == "UP" then dy = step
        elseif key == "DOWN" then dy = -step
        else
            if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
            return
        end
        if not InCombatLockdown() then self:SetPropagateKeyboardInput(false) end
        Mover:Nudge(Mover.Selected, dx, dy)
    end)

    controlBar:Hide()
    return controlBar
end

local function configureControlBarMode(fromEditMode)
    local bar = createControlBar()
    bar:ClearAllPoints()
    local storeKey = fromEditMode and "_editModeBar" or "_moverBar"
    local saved = AIO.db and AIO.db.movers and AIO.db.movers[storeKey]
    if type(saved) == "table" and saved[1] then
        bar:SetPoint(saved[1], UIParent, saved[2] or "CENTER", saved[3] or 0, saved[4] or 0)
    elseif fromEditMode then
        bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 26)
    else
        bar:SetPoint("TOP", UIParent, "TOP", 0, -48)
    end
    if fromEditMode then
        bar.Title:SetText("H8A Frames (Native Edit Mode)")
        bar.Info:SetText("Drag gold H8A frames | Shift snaps | Arrow keys nudge | Right-click resets")
        if bar.Btn1 and bar.Btn1.Text then bar.Btn1.Text:SetText("Revert H8A") end
        if bar.Btn2 and bar.Btn2.Text then bar.Btn2.Text:SetText("Reset Selected") end
        if bar.Btn3 and bar.Btn3.Text then bar.Btn3.Text:SetText("Reset All") end
        if bar.Btn4 and bar.Btn4.Text then bar.Btn4.Text:SetText("H8A Options") end
    else
        bar.Title:SetText("Humble8Bit HUD Mover")
        bar.Info:SetText("Drag frames | Shift+Drag snaps to grid | Right-click resets | ESC locks")
        if bar.Btn1 and bar.Btn1.Text then bar.Btn1.Text:SetText("Lock & Save") end
        if bar.Btn2 and bar.Btn2.Text then bar.Btn2.Text:SetText("Toggle Grid") end
        if bar.Btn3 and bar.Btn3.Text then bar.Btn3.Text:SetText("Reset All") end
        if bar.Btn4 and bar.Btn4.Text then bar.Btn4.Text:SetText("Settings") end
    end
    return bar
end

function Mover:RevertEditMode()
    if not editModeSnapshot or not AIO.db then return end
    AIO.db.movers = copyMoversTable(editModeSnapshot)
    self:ApplyAll()
    if self.Selected then self:Select(self.Selected) end
    AIO:Print("Reverted H8A frame positions to before Edit Mode.")
end

local function enterNativeEditMode()
    if Mover.InEditMode or InCombatLockdown() then return end
    editModeSnapshot = copyMoversTable(AIO.db and AIO.db.movers)
    Mover:Unlock(true)
end

local function exitNativeEditMode()
    if not Mover.InEditMode then return end
    Mover:Lock(true)
    editModeSnapshot = nil
end

function Mover:Init()
    AIO:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        if self.Unlocked then
            self:Lock(true)
            AIO:Print("HUD Mover auto-locked for combat.")
        end
    end)

    -- Native Blizzard Edit Mode Integration (zero taint: observes EditMode events without mutating Blizzard frames!)
    if not editModeHooked then
        editModeHooked = true
        if EventRegistry and EventRegistry.RegisterCallback then
            pcall(EventRegistry.RegisterCallback, EventRegistry, "EditMode.Enter", enterNativeEditMode)
            pcall(EventRegistry.RegisterCallback, EventRegistry, "EditMode.Exit", exitNativeEditMode)
        end
        if EditModeManagerFrame then
            if EditModeManagerFrame.HookScript then
                pcall(EditModeManagerFrame.HookScript, EditModeManagerFrame, "OnShow", enterNativeEditMode)
                pcall(EditModeManagerFrame.HookScript, EditModeManagerFrame, "OnHide", exitNativeEditMode)
            end
            if EditModeManagerFrame.RevertAllChangesButton and EditModeManagerFrame.RevertAllChangesButton.HookScript then
                pcall(EditModeManagerFrame.RevertAllChangesButton.HookScript, EditModeManagerFrame.RevertAllChangesButton, "OnClick", function()
                    if Mover.InEditMode then Mover:RevertEditMode() end
                end)
            end
        end
    end
end

function Mover:Register(key, frame, label, defaultPoint, opts)
    if not key or not frame then return end
    opts = opts or {}
    local entry = self.Frames[key]
    if not entry then
        entry = {
            key = key,
            frame = frame,
            label = label or key,
            defaultPoint = defaultPoint or { "CENTER", "CENTER", 0, 0 },
            keepDefaultPosition = opts.keepDefaultPosition == true,
            onlyWhenShown = opts.onlyWhenShown == true,
            onMoved = opts.onMoved,
            onReset = opts.onReset,
            isEnabled = opts.isEnabled,
            disabled = false,
        }
        self.Frames[key] = entry
        self.Order[#self.Order + 1] = key
    else
        entry.frame = frame
        entry.label = label or entry.label
        if defaultPoint then entry.defaultPoint = defaultPoint end
        if opts.keepDefaultPosition ~= nil then entry.keepDefaultPosition = opts.keepDefaultPosition end
        if opts.onlyWhenShown ~= nil then entry.onlyWhenShown = opts.onlyWhenShown end
        if opts.onMoved then entry.onMoved = opts.onMoved end
        if opts.onReset then entry.onReset = opts.onReset end
        if opts.isEnabled ~= nil then entry.isEnabled = opts.isEnabled end
    end

    captureOrigPoints(entry)

    if not entry.overlay then
        local ov = CreateFrame("Button", "AIOMover_" .. key, UIParent)
        ov:SetFrameStrata("HIGH")
        ov:SetFrameLevel(30)
        ov:SetMovable(true)
        ov:SetClampedToScreen(true)
        ov:RegisterForDrag("LeftButton")
        ov:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        AIO.Theme:StylePanel(ov, { alt = true, alpha = 0.65, accentBorder = true, noShadow = true })

        local txt = ov:CreateFontString(nil, "OVERLAY")
        txt:SetPoint("CENTER", ov, "CENTER", 0, 4)
        AIO.Theme:StyleFont(txt, 11, "OUTLINE", "text")
        txt:SetText(entry.label)
        ov.Label = txt

        local coords = ov:CreateFontString(nil, "OVERLAY")
        coords:SetPoint("TOP", txt, "BOTTOM", 0, -2)
        AIO.Theme:StyleFont(coords, 9, "OUTLINE", "accent")
        ov.Coords = coords

        ov:SetScript("OnClick", function(_, button)
            if button == "RightButton" then
                Mover:ResetOne(key)
            else
                Mover:Select(key)
            end
        end)

        ov:SetScript("OnDragStart", function(selfOv)
            if InCombatLockdown() then return end
            Mover:Select(key)
            selfOv:StartMoving()
        end)

        ov:SetScript("OnDragStop", function(selfOv)
            selfOv:StopMovingOrSizing()
            local cx, cy = selfOv:GetCenter()
            local ux, uy = UIParent:GetCenter()
            if cx and cy and ux and uy then
                local sc = getScaleRatio(entry.frame)
                local x = math.floor(((cx - ux) / sc) + 0.5)
                local y = math.floor(((cy - uy) / sc) + 0.5)
                if IsShiftKeyDown() then
                    local snap = getSnapStep()
                    x = math.floor(x / snap + 0.5) * snap
                    y = math.floor(y / snap + 0.5) * snap
                end
                AIO.db.movers[key] = { "CENTER", "CENTER", x, y }
                Mover:ApplyOne(key)
                Mover:Select(key)
            end
        end)

        ov:Hide()
        entry.overlay = ov
    end

    self:ApplyOne(key)
    return entry
end

function Mover:Select(key)
    self.Selected = key
    local p = AIO.Theme:Get()
    for k, entry in pairs(self.Frames) do
        if entry.overlay then
            if k == key then
                AIO.Theme:SetBorderColor(entry.overlay, 0.25, 1.0, 0.65, 1)
                if controlBar and controlBar.Info then
                    local saved = AIO.db and AIO.db.movers and AIO.db.movers[k]
                    if entry.keepDefaultPosition and not saved then
                        controlBar.Info:SetText(string.format("Selected: |cFFFFFFFF%s|r  (Default)  - Drag or use Arrow keys to move", entry.label))
                    else
                        local pos = saved or entry.defaultPoint
                        controlBar.Info:SetText(string.format("Selected: |cFFFFFFFF%s|r  (X: %d, Y: %d)  - Use Arrow keys to nudge", entry.label, pos[3] or 0, pos[4] or 0))
                    end
                end
            else
                AIO.Theme:SetBorderColor(entry.overlay, p.accent[1], p.accent[2], p.accent[3], 0.9)
            end
        end
    end
end

function Mover:Nudge(key, dx, dy)
    local entry = self.Frames[key]
    if not entry then return end
    local pos = AIO.db.movers[key]
    if not pos then
        if entry.keepDefaultPosition and entry.frame and entry.frame.GetCenter then
            local cx, cy = entry.frame:GetCenter()
            local ux, uy = UIParent:GetCenter()
            local sc = getScaleRatio(entry.frame)
            if cx and cy and ux and uy then
                pos = { "CENTER", "CENTER", math.floor(((cx * sc) - ux) / sc + 0.5), math.floor(((cy * sc) - uy) / sc + 0.5) }
            end
        end
        if not pos then
            local dp = entry.defaultPoint
            pos = { dp[1], dp[2], dp[3] or 0, dp[4] or 0 }
        end
    end
    pos[3] = (pos[3] or 0) + dx
    pos[4] = (pos[4] or 0) + dy
    AIO.db.movers[key] = pos
    self:ApplyOne(key)
    self:Select(key)
end

function Mover:ApplyOne(key)
    local entry = self.Frames[key]
    if not entry or not entry.frame then return end
    local saved = AIO.db and AIO.db.movers and AIO.db.movers[key]

    AIO:DeferOutOfCombat("mover_" .. key, function()
        local x, y = 0, 0
        if saved or not entry.keepDefaultPosition then
            captureOrigPoints(entry)
            local pos = saved or entry.defaultPoint
            local p1, p2 = pos[1] or "CENTER", pos[2] or "CENTER"
            x, y = pos[3] or 0, pos[4] or 0
            Mover.LockedFrames[entry.frame] = true
            entry.frame:ClearAllPoints()
            entry.frame:SetPoint(p1, UIParent, p2, x, y)
            Mover.LockedFrames[entry.frame] = nil
            if entry.onMoved then pcall(entry.onMoved, entry.frame) end
        else
            captureOrigPoints(entry)
        end

        if entry.overlay then
            local sc = getScaleRatio(entry.frame)
            local w = math.max((entry.frame:GetWidth() or 80) * sc, 72)
            local h = math.max((entry.frame:GetHeight() or 32) * sc, 26)
            entry.overlay:SetSize(w, h)
            entry.overlay:ClearAllPoints()
            entry.overlay:SetPoint("CENTER", entry.frame, "CENTER", 0, 0)
            entry.overlay.Coords:SetText(saved and string.format("%d, %d", x, y) or "Default")
        end
    end)
end

function Mover:ApplyAll()
    for i = 1, #self.Order do
        self:ApplyOne(self.Order[i])
    end
end

function Mover:ResetOne(key)
    local entry = self.Frames[key]
    local hadSaved = AIO.db and AIO.db.movers and AIO.db.movers[key] ~= nil
    if AIO.db and AIO.db.movers then
        AIO.db.movers[key] = nil
    end
    if entry and entry.keepDefaultPosition and hadSaved then
        restoreOrigPosition(entry)
    else
        self:ApplyOne(key)
    end
    if self.Selected == key then self:Select(key) end
    AIO:Print("Reset position for |cFFFFFFFF" .. (entry and entry.label or key) .. "|r.")
end

function Mover:ResetAll()
    local prev = AIO.db and AIO.db.movers or {}
    if AIO.db then AIO.db.movers = {} end
    for i = 1, #self.Order do
        local key = self.Order[i]
        local entry = self.Frames[key]
        if entry and entry.keepDefaultPosition and prev[key] ~= nil then
            restoreOrigPosition(entry)
        else
            self:ApplyOne(key)
        end
    end
end

function Mover:SetEnabled(key, isEnabled)
    local entry = self.Frames[key]
    if not entry then return end
    entry.disabled = not isEnabled
    if entry.disabled and entry.overlay then
        entry.overlay:Hide()
    elseif self.Unlocked and entry.overlay then
        if not (entry.onlyWhenShown and entry.frame and not entry.frame:IsShown()) then
            self:ApplyOne(key)
            entry.overlay:Show()
        end
    end
end

function Mover:Unlock(fromEditMode)
    if InCombatLockdown() then
        if not fromEditMode then
            AIO:Print("|cFFFF5555Cannot unlock HUD frames during combat.|r")
        end
        return
    end
    self.Unlocked = true
    self.InEditMode = (fromEditMode == true)
    if self.InEditMode then
        if gridFrame then gridFrame:Hide() end
    else
        createGridOverlay():Show()
    end
    configureControlBarMode(self.InEditMode):Show()

    for i = 1, #self.Order do
        local key = self.Order[i]
        local entry = self.Frames[key]
        if entry and entry.overlay then
            local enabled = (not entry.disabled) and (not entry.isEnabled or entry.isEnabled())
            -- In native Edit Mode, let Blizzard's own Edit Mode move native Blizzard frames (e.g. PlayerCastingBarFrame)!
            local skipInEditMode = self.InEditMode and entry.keepDefaultPosition
            if not enabled or skipInEditMode or (entry.onlyWhenShown and entry.frame and not entry.frame:IsShown()) then
                entry.overlay:Hide()
            else
                if entry.overlay.Label then
                    entry.overlay.Label:SetText(self.InEditMode and ("H8A: " .. entry.label) or entry.label)
                end
                self:ApplyOne(key)
                entry.overlay:Show()
            end
        end
    end
    if not self.InEditMode then
        AIO:Print("HUD Unlocked - drag frames or hold |cFFFFFFFFShift|r to snap to grid.")
    end
end

function Mover:Lock(fromEditMode)
    if self.InEditMode and not fromEditMode then return end
    self.Unlocked = false
    self.InEditMode = false
    self.Selected = nil
    if gridFrame then gridFrame:Hide() end
    if controlBar then controlBar:Hide() end
    for _, entry in pairs(self.Frames) do
        if entry.overlay then
            pcall(entry.overlay.StopMovingOrSizing, entry.overlay)
            entry.overlay:Hide()
        end
    end
end

function Mover:Toggle()
    if self.InEditMode then return end
    if self.Unlocked then self:Lock() else self:Unlock(false) end
end
