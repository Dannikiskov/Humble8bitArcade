local _, AIO = ...

-- Reusable Options UI Widget Toolkit (Normal WoW Font + 8-Bit Panel Chrome + Auto Search Indexing)
local UI = {}
AIO.UI = UI

local CLASSIC_UI_FONT = (GameFontNormal and select(1, GameFontNormal:GetFont())) or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local refreshCallbacks = {}
local searchIndex = {}
local currentBuildTab = nil
local currentBuildSubTab = nil
local currentBuildSubLabel = nil
local currentBuildSF = nil
local dropdownPopup
local dropdownOwner

UI.TabLabels = {
    UnitFrames = "Unit Frames",
    Nameplates = "Nameplates",
    CombatText = "Damage Numbers",
    Scores     = "High Scores",
    StyleFX    = "8-Bit Style & FX",
    Profiles   = "Profiles",
}

function UI:StyleFont(fs, size, flags, colorKey)
    if not fs then return end
    pcall(fs.SetFont, fs, CLASSIC_UI_FONT, size or 12, flags or "")
    if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0.9) end
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    if colorKey and AIO.Theme and AIO.Theme.Get then
        local pal = AIO.Theme:Get()
        local c = pal and pal[colorKey]
        if c then fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end
    end
end

function UI:RegisterRefresh(fn)
    refreshCallbacks[#refreshCallbacks + 1] = fn
end

function UI:RefreshAllControls()
    for i = 1, #refreshCallbacks do
        pcall(refreshCallbacks[i])
    end
end

function UI:CreateButton(parent, label, w, h, onClick)
    local b = AIO.Theme:CreateButton(parent, label, w, h, onClick)
    if b and b.Text then
        self:StyleFont(b.Text, 11, "OUTLINE", "text")
        self:RegisterRefresh(function() self:StyleFont(b.Text, 11, "OUTLINE", "text") end)
    end
    return b
end

function UI:RegisterSearchItem(title, y, widget)
    if not currentBuildTab or not title or title == "" then return end
    local baseLabel = self.TabLabels[currentBuildTab] or currentBuildTab
    local fullLabel = currentBuildSubLabel and (baseLabel .. " > " .. currentBuildSubLabel) or baseLabel
    searchIndex[#searchIndex + 1] = {
        tab      = currentBuildTab,
        subTab   = currentBuildSubTab,
        tabLabel = fullLabel,
        sf       = currentBuildSF,
        title    = title,
        lower    = string.lower(title),
        y        = math.abs(y or 0),
        widget   = widget,
    }
end

function UI:GetSearchIndex()
    return searchIndex
end

function UI:ClearBuildContext()
    currentBuildTab = nil
    currentBuildSubTab = nil
    currentBuildSubLabel = nil
    currentBuildSF = nil
end

function UI:MakeScrollPage(parent, name, topInset, tabKey, subKey, subLabel)
    local sf = CreateFrame("ScrollFrame", "H8AConfigScroll_" .. name, parent, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -(topInset or 10))
    sf:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -28, 10)
    local content = CreateFrame("Frame", nil, sf)
    content:SetWidth(520)
    content:SetHeight(600)
    sf:SetScrollChild(content)
    sf.Content = content
    sf:Hide()
    currentBuildTab = tabKey or name
    currentBuildSubTab = subKey
    currentBuildSubLabel = subLabel
    currentBuildSF = sf
    return sf
end

function UI:CreateTabbedPage(parent, tabKey, subDefs)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetAllPoints(parent)
    holder:Hide()

    local bar = CreateFrame("Frame", nil, holder)
    bar:SetPoint("TOPLEFT", holder, "TOPLEFT", 10, -8)
    bar:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -10, -8)
    bar:SetHeight(30)

    local sep = holder:CreateTexture(nil, "ARTWORK")
    sep._aioKeep = true
    sep:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -4)
    sep:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -4)
    sep:SetHeight(2)
    local palInit = AIO.Theme:Get()
    sep:SetColorTexture(palInit.accent[1], palInit.accent[2], palInit.accent[3], 0.40)

    local subPages = {}
    local subBtns = {}
    local activeSub = subDefs[1] and subDefs[1].key

    local function selectSub(key)
        UI:CloseDropdown()
        activeSub = key
        local p = AIO.Theme:Get()
        for k, sf in pairs(subPages) do
            sf:SetShown(k == key)
        end
        for k, b in pairs(subBtns) do
            b._aioActive = (k == key)
            if k == key then
                AIO.Theme:SetBorderColor(b, p.accent[1], p.accent[2], p.accent[3], 1, true)
                if b.Text then UI:StyleFont(b.Text, 11, "OUTLINE", "accent") end
            else
                AIO.Theme:SetBorderColor(b, p.border[1], p.border[2], p.border[3], 0.70, true)
                if b.Text then UI:StyleFont(b.Text, 11, "OUTLINE", "text") end
            end
        end
    end

    local count = #subDefs
    local gap = 5
    local availW = 540
    local btnW = math.floor((availW - gap * (count - 1)) / math.max(1, count))
    for i = 1, count do
        local def = subDefs[i]
        local b = self:CreateButton(bar, def.label, btnW, 26, function()
            selectSub(def.key)
        end)
        if b._aioHoverHand then b._aioHoverHand:Hide(); b._aioHoverHand = nil end
        b._aioTextPadL = 4
        if b.Text then
            b.Text:ClearAllPoints()
            b.Text:SetPoint("LEFT", b, "LEFT", 4, 0)
            b.Text:SetPoint("RIGHT", b, "RIGHT", -4, 0)
            b.Text:SetJustifyH("CENTER")
        end
        b:SetPoint("LEFT", bar, "LEFT", (i - 1) * (btnW + gap), 0)
        subBtns[def.key] = b

        local sf = self:MakeScrollPage(holder, tabKey .. "_" .. def.key, 48, tabKey, def.key, def.label)
        subPages[def.key] = sf
    end

    holder.SubPages = subPages
    holder.SelectSubTab = function(_, key)
        if subPages[key] then selectSub(key) end
    end
    self:RegisterRefresh(function()
        if activeSub then selectSub(activeSub) end
    end)

    if activeSub then selectSub(activeSub) end
    return holder
end

function UI:SetBuildContext(tabKey, subKey, subLabel, sf)
    currentBuildTab = tabKey
    currentBuildSubTab = subKey
    currentBuildSubLabel = subLabel
    currentBuildSF = sf
end

function UI:FinalizePage(sf, y)
    sf.Content:SetHeight(math.max(460, math.abs(y) + 32))
end

function UI:AddSectionHeader(parent, y, title, subtitle)
    local h = parent:CreateFontString(nil, "OVERLAY")
    h:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, y)
    self:StyleFont(h, 14, "OUTLINE", "accent")
    h:SetText(title)

    local line = parent:CreateTexture(nil, "ARTWORK")
    line._aioKeep = true
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, y - 20)
    line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, y - 20)
    line:SetHeight(2)
    local p = AIO.Theme:Get()
    line:SetColorTexture(p.accent[1], p.accent[2], p.accent[3], 0.45)

    local nextY = y - 28
    if subtitle then
        local sub = parent:CreateFontString(nil, "OVERLAY")
        sub:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, nextY)
        sub:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, nextY)
        sub:SetJustifyH("LEFT")
        self:StyleFont(sub, 10, "OUTLINE", "textMuted")
        sub:SetText(subtitle)
        nextY = nextY - 22
    end
    return nextY
end

function UI:AddToggle(parent, y, label, desc, getFn, setFn)
    local row = CreateFrame("Button", nil, parent)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 4, y)
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, y)
    row:SetHeight(desc and 36 or 24)

    local box = CreateFrame("Frame", nil, row)
    box:SetSize(38, 18)
    box:SetPoint("LEFT", row, "LEFT", 2, 0)
    AIO.Theme:StylePanel(box, { alt = true, noShadow = true, noSheen = true, borderSize = 2 })
    box._aioCustomBorder = true

    local txt = box:CreateFontString(nil, "OVERLAY")
    txt:SetPoint("CENTER", box, "CENTER", 0, 0)
    self:StyleFont(txt, 9, "OUTLINE")

    local lbl = row:CreateFontString(nil, "OVERLAY")
    lbl:SetPoint("LEFT", box, "RIGHT", 10, desc and 6 or 0)
    lbl:SetJustifyH("LEFT")
    self:StyleFont(lbl, 11, "OUTLINE", "text")
    lbl:SetText(label)

    if desc then
        local d = row:CreateFontString(nil, "OVERLAY")
        d:SetPoint("TOPLEFT", lbl, "BOTTOMLEFT", 0, -2)
        d:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        d:SetJustifyH("LEFT")
        self:StyleFont(d, 9, "OUTLINE", "textMuted")
        d:SetText(desc)
    end

    local function sync()
        local on = getFn() == true
        if on then
            txt:SetText("ON")
            txt:SetTextColor(0.32, 0.96, 0.44)
            AIO.Theme:SetBorderColor(box, 0.32, 0.96, 0.44, 0.95, true)
        else
            txt:SetText("OFF")
            txt:SetTextColor(0.76, 0.40, 0.40)
            AIO.Theme:SetBorderColor(box, 0.45, 0.30, 0.30, 0.85, true)
        end
    end

    row:SetScript("OnClick", function()
        setFn(getFn() ~= true)
        sync()
        AIO:RefreshAll()
    end)

    sync()
    self:RegisterRefresh(sync)
    self:RegisterSearchItem(label, y, row)
    return y - (desc and 40 or 28)
end

function UI:AddSlider(parent, y, label, minV, maxV, step, getFn, setFn, fmt)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, y)
    holder:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, y)
    holder:SetHeight(42)

    local lbl = holder:CreateFontString(nil, "OVERLAY")
    lbl:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
    self:StyleFont(lbl, 11, "OUTLINE", "text")
    lbl:SetText(label)

    local valFS = holder:CreateFontString(nil, "OVERLAY")
    valFS:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, 0)
    self:StyleFont(valFS, 11, "OUTLINE", "accent")

    local sl = CreateFrame("Slider", nil, holder, "BackdropTemplate")
    sl:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -18)
    sl:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, -18)
    sl:SetHeight(16)
    sl:SetOrientation("HORIZONTAL")
    sl:SetMinMaxValues(minV, maxV)
    sl:SetValueStep(step)
    sl:SetObeyStepOnDrag(true)
    AIO.Theme:StylePanel(sl, { alt = true, noShadow = true, noSheen = true, borderSize = 2 })

    local fill = sl:CreateTexture(nil, "ARTWORK")
    fill._aioKeep = true
    fill:SetPoint("TOPLEFT", sl, "TOPLEFT", 2, -2)
    fill:SetPoint("BOTTOMLEFT", sl, "BOTTOMLEFT", 2, 2)
    fill:SetTexture(AIO.Theme:Media("Bar_Pixel_Tactile"))
    local p = AIO.Theme:Get()
    fill:SetVertexColor(p.accent[1], p.accent[2], p.accent[3], 0.92)

    local thumb = sl:CreateTexture(nil, "OVERLAY")
    thumb._aioKeep = true
    thumb:SetSize(12, 18)
    thumb:SetColorTexture(1, 0.96, 0.80, 1)
    sl:SetThumbTexture(thumb)

    local function updateVisual(v)
        valFS:SetText(string.format(fmt or "%.2f", v))
        local frac = (maxV > minV) and ((v - minV) / (maxV - minV)) or 0
        local w = sl:GetWidth()
        if w and w > 6 then
            fill:SetWidth(math.max(2, (w - 4) * frac))
        end
    end

    local ignore = false
    local function sync()
        ignore = true
        local v = tonumber(getFn()) or minV
        v = math.max(minV, math.min(maxV, v))
        sl:SetValue(v)
        updateVisual(v)
        ignore = false
    end

    sl:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v / step + 0.5) * step
        updateVisual(v)
        if ignore then return end
        setFn(v)
        AIO:RefreshAll()
    end)
    sl:SetScript("OnSizeChanged", function() updateVisual(sl:GetValue()) end)

    sync()
    self:RegisterRefresh(sync)
    self:RegisterSearchItem(label, y, holder)
    return y - 46
end

function UI:CloseDropdown()
    if dropdownPopup then dropdownPopup:Hide() end
    dropdownOwner = nil
end

local function ensureDropdownPopup()
    if dropdownPopup then return dropdownPopup end
    local pop = CreateFrame("Frame", "H8AConfigDropdownPopup", UIParent)
    pop:SetFrameStrata("TOOLTIP")
    pop:SetClampedToScreen(true)
    pop:EnableMouse(true)
    AIO.Theme:StylePanel(pop, { accentRim = true, alpha = 0.98, borderSize = 2 })
    pop.Buttons = {}
    pop:Hide()
    dropdownPopup = pop
    return pop
end

function UI:AddDropdown(parent, y, label, choices, getFn, setFn)
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, y)
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, y)
    row:SetHeight(28)

    local lbl = row:CreateFontString(nil, "OVERLAY")
    lbl:SetPoint("LEFT", row, "LEFT", 0, 0)
    lbl:SetWidth(245)
    lbl:SetJustifyH("LEFT")
    lbl:SetWordWrap(false)
    self:StyleFont(lbl, 11, "OUTLINE", "text")
    lbl:SetText(label)

    local btn = CreateFrame("Button", nil, row)
    btn:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    btn:SetSize(230, 24)
    AIO.Theme:StylePanel(btn, { alt = true, noShadow = true, noSheen = true, borderSize = 2 })
    btn._aioCustomBorder = true

    local valFS = btn:CreateFontString(nil, "OVERLAY")
    valFS:SetPoint("LEFT", btn, "LEFT", 10, 0)
    valFS:SetPoint("RIGHT", btn, "RIGHT", -24, 0)
    valFS:SetJustifyH("LEFT")
    valFS:SetWordWrap(false)
    self:StyleFont(valFS, 11, "OUTLINE", "accent")

    local arrowFS = btn:CreateFontString(nil, "OVERLAY")
    arrowFS:SetPoint("RIGHT", btn, "RIGHT", -8, 0)
    self:StyleFont(arrowFS, 10, "OUTLINE", "textMuted")
    arrowFS:SetText("v")

    local function sync()
        local cur = getFn()
        local found
        for i = 1, #choices do
            if choices[i].key == cur then
                found = choices[i].label
                break
            end
        end
        valFS:SetText(found or tostring(cur or "Custom"))
        local p = AIO.Theme:Get()
        AIO.Theme:SetBorderColor(btn, p.border[1], p.border[2], p.border[3], 0.9, true)
    end

    btn:SetScript("OnClick", function()
        local pop = ensureDropdownPopup()
        if pop:IsShown() and dropdownOwner == btn then
            UI:CloseDropdown()
            return
        end
        dropdownOwner = btn
        local cur = getFn()
        local itemH = 24
        local pad = 6
        pop:SetSize(btn:GetWidth(), #choices * itemH + pad * 2)
        pop:ClearAllPoints()
        pop:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -2)

        for i = 1, #choices do
            local c = choices[i]
            local b = pop.Buttons[i]
            if not b then
                b = CreateFrame("Button", nil, pop)
                b:SetHeight(itemH)
                local hl = b:CreateTexture(nil, "HIGHLIGHT")
                hl._aioKeep = true
                hl:SetAllPoints(b)
                hl:SetColorTexture(1.0, 0.86, 0.22, 0.18)
                b.Text = b:CreateFontString(nil, "OVERLAY")
                b.Text:SetPoint("LEFT", b, "LEFT", 10, 0)
                b.Text:SetPoint("RIGHT", b, "RIGHT", -10, 0)
                b.Text:SetJustifyH("LEFT")
                b.Text:SetWordWrap(false)
                pop.Buttons[i] = b
            end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", pop, "TOPLEFT", pad, -pad - (i - 1) * itemH)
            b:SetPoint("TOPRIGHT", pop, "TOPRIGHT", -pad, -pad - (i - 1) * itemH)
            local isSel = (c.key == cur)
            UI:StyleFont(b.Text, 11, "OUTLINE", isSel and "accent" or "text")
            b.Text:SetText((isSel and "> " or "  ") .. c.label)
            b:SetScript("OnClick", function()
                setFn(c.key)
                UI:CloseDropdown()
                AIO:RefreshAll()
                UI:RefreshAllControls()
            end)
            b:Show()
        end
        for i = #choices + 1, #pop.Buttons do
            pop.Buttons[i]:Hide()
        end
        pop:Show()
    end)

    sync()
    self:RegisterRefresh(sync)
    self:RegisterSearchItem(label, y, row)
    return y - 34
end

function UI:FlashSearchTarget(widget)
    if not widget or not widget.CreateTexture then return end
    if not widget._h8aSearchFlash then
        local fl = widget:CreateTexture(nil, "BACKGROUND")
        fl._aioKeep = true
        fl:SetAllPoints(widget)
        fl:SetColorTexture(1.0, 0.86, 0.22, 0.28)
        fl:Hide()
        widget._h8aSearchFlash = fl
    end
    local fl = widget._h8aSearchFlash
    local tok = (widget._h8aFlashTok or 0) + 1
    widget._h8aFlashTok = tok
    fl:SetAlpha(1)
    fl:Show()
    C_Timer.After(0.9, function()
        if widget._h8aFlashTok == tok then fl:SetAlpha(0.45) end
    end)
    C_Timer.After(1.35, function()
        if widget._h8aFlashTok == tok then fl:Hide() end
    end)
end
