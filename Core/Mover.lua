local _, AIO = ...

local Mover = {}
AIO.Mover = Mover

Mover.Frames = {}
Mover.Order = {}
Mover.LockedFrames = {}
Mover.Unlocked = false
Mover.GridSize = 16
Mover.Selected = nil

local gridFrame
local controlBar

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

local function createControlBar()
    if controlBar then return controlBar end
    controlBar = CreateFrame("Frame", "Humble8BitMoverControl", UIParent)
    controlBar:SetSize(470, 80)
    controlBar:SetPoint("TOP", UIParent, "TOP", 0, -48)
    controlBar:SetFrameStrata("FULLSCREEN_DIALOG")
    controlBar:EnableMouse(true)
    controlBar:SetMovable(true)
    controlBar:RegisterForDrag("LeftButton")
    controlBar:SetScript("OnDragStart", controlBar.StartMoving)
    controlBar:SetScript("OnDragStop", controlBar.StopMovingOrSizing)
    AIO.Theme:StylePanel(controlBar, { accentRim = true, accentBorder = true })

    local title = controlBar:CreateFontString(nil, "OVERLAY")
    title:SetPoint("TOPLEFT", controlBar, "TOPLEFT", 14, -10)
    AIO.Theme:StyleFont(title, 13, "OUTLINE", "accent")
    title:SetText("Humble8Bit HUD Mover")

    local info = controlBar:CreateFontString(nil, "OVERLAY")
    info:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    AIO.Theme:StyleFont(info, 11, "", "textMuted")
    info:SetText("Drag frames | Shift+Drag snaps to grid | Right-click resets | ESC locks")
    controlBar.Info = info

    local lockBtn = AIO.Theme:CreateButton(controlBar, "Lock & Save", 110, 24, function()
        Mover:Lock()
    end)
    lockBtn:SetPoint("BOTTOMLEFT", controlBar, "BOTTOMLEFT", 14, 10)

    local gridBtn = AIO.Theme:CreateButton(controlBar, "Toggle Grid", 100, 24, function()
        if gridFrame then gridFrame:SetShown(not gridFrame:IsShown()) end
    end)
    gridBtn:SetPoint("LEFT", lockBtn, "RIGHT", 8, 0)

    local resetBtn = AIO.Theme:CreateButton(controlBar, "Reset All", 95, 24, function()
        Mover:ResetAll()
    end)
    resetBtn:SetPoint("LEFT", gridBtn, "RIGHT", 8, 0)

    local cfgBtn = AIO.Theme:CreateButton(controlBar, "Settings", 95, 24, function()
        Mover:Lock()
        local cfg = AIO:GetModule("ConfigUI")
        if cfg and cfg.Open then cfg:Open() end
    end)
    cfgBtn:SetPoint("LEFT", resetBtn, "RIGHT", 8, 0)

    controlBar:EnableKeyboard(true)
    if not InCombatLockdown() then controlBar:SetPropagateKeyboardInput(true) end
    controlBar:SetScript("OnKeyDown", function(self, key)
        if not Mover.Unlocked then
            if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
            return
        end
        if key == "ESCAPE" then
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

function Mover:Init()
    AIO:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        if self.Unlocked then
            self:Lock()
            AIO:Print("HUD Mover auto-locked for combat.")
        end
    end)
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
        ov:SetFrameStrata("DIALOG")
        ov:SetFrameLevel(100)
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
                    x = math.floor(x / Mover.GridSize + 0.5) * Mover.GridSize
                    y = math.floor(y / Mover.GridSize + 0.5) * Mover.GridSize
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

function Mover:Unlock()
    if InCombatLockdown() then
        AIO:Print("|cFFFF5555Cannot unlock HUD frames during combat.|r")
        return
    end
    self.Unlocked = true
    createGridOverlay():Show()
    createControlBar():Show()
    for i = 1, #self.Order do
        local key = self.Order[i]
        local entry = self.Frames[key]
        if entry and entry.overlay then
            local enabled = (not entry.disabled) and (not entry.isEnabled or entry.isEnabled())
            if not enabled or (entry.onlyWhenShown and entry.frame and not entry.frame:IsShown()) then
                entry.overlay:Hide()
            else
                self:ApplyOne(key)
                entry.overlay:Show()
            end
        end
    end
    AIO:Print("HUD Unlocked - drag frames or hold |cFFFFFFFFShift|r to snap to grid.")
end

function Mover:Lock()
    self.Unlocked = false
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
    if self.Unlocked then self:Lock() else self:Unlock() end
end
