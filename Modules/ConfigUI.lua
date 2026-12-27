local _, AIO = ...
local CFG = AIO:RegisterModule("ConfigUI")

local mainFrame
local pages = {}
local navButtons = {}
local refreshCallbacks = {}
local activeTab = "UnitFrames"

local function registerRefresh(fn)
    refreshCallbacks[#refreshCallbacks + 1] = fn
end

local CLASSIC_UI_FONT = (GameFontNormal and select(1, GameFontNormal:GetFont())) or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local function styleUIFont(fs, size, flags, colorKey)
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

local function makeUIButton(parent, label, w, h, onClick)
    local b = AIO.Theme:CreateButton(parent, label, w, h, onClick)
    if b and b.Text then
        styleUIFont(b.Text, 11, "OUTLINE", "text")
        registerRefresh(function() styleUIFont(b.Text, 11, "OUTLINE", "text") end)
    end
    return b
end
local searchIndex = {}
local currentBuildTab = nil
local currentBuildSF = nil
local searchPage
local searchBox

local TAB_LABELS = {
    UnitFrames = "Unit Frames",
    Nameplates = "Nameplates",
    CombatText = "Damage Numbers",
    Scores     = "High Scores",
    StyleFX    = "8-Bit Style & FX",
    Profiles   = "Profiles",
}

local function registerSearchItem(title, y, widget)
    if not currentBuildTab or not title or title == "" then return end
    searchIndex[#searchIndex + 1] = {
        tab      = currentBuildTab,
        tabLabel = TAB_LABELS[currentBuildTab] or currentBuildTab,
        sf       = currentBuildSF,
        title    = title,
        lower    = string.lower(title),
        y        = math.abs(y or 0),
        widget   = widget,
    }
end

local function refreshAllControls()
    for i = 1, #refreshCallbacks do
        pcall(refreshCallbacks[i])
    end
end

local function makeScrollPage(parent, name)
    local sf = CreateFrame("ScrollFrame", "H8BUFConfigScroll_" .. name, parent, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, -10)
    sf:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -28, 10)
    local content = CreateFrame("Frame", nil, sf)
    content:SetWidth(520)
    content:SetHeight(600)
    sf:SetScrollChild(content)
    sf.Content = content
    sf:Hide()
    currentBuildTab = name
    currentBuildSF = sf
    return sf
end

local function finalizePage(sf, y)
    sf.Content:SetHeight(math.max(460, math.abs(y) + 32))
end

local function addSectionHeader(parent, y, title, subtitle)
    local h = parent:CreateFontString(nil, "OVERLAY")
    h:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, y)
    styleUIFont(h, 14, "OUTLINE", "accent")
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
        styleUIFont(sub, 10, "OUTLINE", "textMuted")
        sub:SetText(subtitle)
        nextY = nextY - 22
    end
    return nextY
end

local function addToggle(parent, y, label, desc, getFn, setFn)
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
    styleUIFont(txt, 9, "OUTLINE")

    local lbl = row:CreateFontString(nil, "OVERLAY")
    lbl:SetPoint("LEFT", box, "RIGHT", 10, desc and 6 or 0)
    lbl:SetJustifyH("LEFT")
    styleUIFont(lbl, 11, "OUTLINE", "text")
    lbl:SetText(label)

    if desc then
        local d = row:CreateFontString(nil, "OVERLAY")
        d:SetPoint("TOPLEFT", lbl, "BOTTOMLEFT", 0, -2)
        d:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        d:SetJustifyH("LEFT")
        styleUIFont(d, 9, "OUTLINE", "textMuted")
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
        setFn(not (getFn() == true))
        sync()
        AIO:RefreshAll()
    end)

    sync()
    registerRefresh(sync)
    registerSearchItem(label, y, row)
    return y - (desc and 40 or 28)
end

local function addSlider(parent, y, label, minV, maxV, step, getFn, setFn, fmt)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, y)
    holder:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, y)
    holder:SetHeight(42)

    local lbl = holder:CreateFontString(nil, "OVERLAY")
    lbl:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
    styleUIFont(lbl, 11, "OUTLINE", "text")
    lbl:SetText(label)

    local valFS = holder:CreateFontString(nil, "OVERLAY")
    valFS:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, 0)
    styleUIFont(valFS, 11, "OUTLINE", "accent")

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
    registerRefresh(sync)
    registerSearchItem(label, y, holder)
    return y - 46
end

local dropdownPopup
local dropdownOwner

local function closeDropdown()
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

local function addDropdown(parent, y, label, choices, getFn, setFn)
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, y)
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, y)
    row:SetHeight(28)

    local lbl = row:CreateFontString(nil, "OVERLAY")
    lbl:SetPoint("LEFT", row, "LEFT", 0, 0)
    lbl:SetWidth(245)
    lbl:SetJustifyH("LEFT")
    lbl:SetWordWrap(false)
    styleUIFont(lbl, 11, "OUTLINE", "text")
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
    styleUIFont(valFS, 11, "OUTLINE", "accent")

    local arrowFS = btn:CreateFontString(nil, "OVERLAY")
    arrowFS:SetPoint("RIGHT", btn, "RIGHT", -8, 0)
    styleUIFont(arrowFS, 10, "OUTLINE", "textMuted")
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
            closeDropdown()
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
            styleUIFont(b.Text, 11, "OUTLINE", isSel and "accent" or "text")
            b.Text:SetText((isSel and "> " or "  ") .. c.label)
            b:SetScript("OnClick", function()
                setFn(c.key)
                closeDropdown()
                AIO:RefreshAll()
                refreshAllControls()
            end)
            b:Show()
        end
        for i = #choices + 1, #pop.Buttons do
            pop.Buttons[i]:Hide()
        end
        pop:Show()
    end)

    sync()
    registerRefresh(sync)
    registerSearchItem(label, y, row)
    return y - 34
end

local function addChoiceRow(parent, y, title, choices, getFn, setFn)
    return addDropdown(parent, y, title, choices, getFn, setFn)
end

local function flashSearchTarget(widget)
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

local function selectTab(key)
    closeDropdown()
    activeTab = key
    if searchPage then searchPage:Hide() end
    for k, sf in pairs(pages) do
        sf:SetShown(k == key)
    end
    local p = AIO.Theme:Get()
    for k, b in pairs(navButtons) do
        if k == key then
            AIO.Theme:SetBorderColor(b, p.accent[1], p.accent[2], p.accent[3], 1, true)
        else
            AIO.Theme:SetBorderColor(b, p.border[1], p.border[2], p.border[3], 0.75, true)
        end
    end
end

local function buildConfigUI()
    if mainFrame then return mainFrame end

    local f = CreateFrame("Frame", "Humble8BitArcadeConfigFrame", UIParent)
    f:SetSize(720, 560)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetClampedToScreen(true)
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetScript("OnHide", closeDropdown)
    AIO.Theme:StylePanel(f, { accentRim = true, alpha = 1.0 })
    if UISpecialFrames then
        tinsert(UISpecialFrames, "Humble8BitArcadeConfigFrame")
    end

    -- Header
    local header = CreateFrame("Frame", nil, f)
    header:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -4)
    header:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4)
    header:SetHeight(42)
    AIO.Theme:StylePanel(header, { alt = true, noShadow = true, borderSize = 2 })

    local title = header:CreateFontString(nil, "OVERLAY")
    title:SetPoint("LEFT", header, "LEFT", 14, 0)
    styleUIFont(title, 15, "OUTLINE", "accent")
    title:SetText("HUMBLE 8BIT ARCADE")

    -- Live Option Search Bar (indexes every option title across all tabs!)
    local sBox = CreateFrame("EditBox", "H8AConfigSearchBox", header, BackdropTemplateMixin and "BackdropTemplate" or nil)
    sBox:SetSize(210, 24)
    sBox:SetPoint("LEFT", title, "RIGHT", 16, 0)
    sBox:SetAutoFocus(false)
    sBox:SetMaxLetters(40)
    sBox:SetTextInsets(8, 22, 0, 0)
    AIO.Theme:StylePanel(sBox, { alt = false, noShadow = true, noSheen = true, borderSize = 2 })
    styleUIFont(sBox, 11, "OUTLINE", "text")
    searchBox = sBox

    local placeholder = sBox:CreateFontString(nil, "OVERLAY")
    placeholder:SetPoint("LEFT", sBox, "LEFT", 8, 0)
    styleUIFont(placeholder, 10, "OUTLINE", "textMuted")
    placeholder:SetText("Search options...")

    local clearSearchBtn = CreateFrame("Button", nil, sBox)
    clearSearchBtn:SetSize(18, 18)
    clearSearchBtn:SetPoint("RIGHT", sBox, "RIGHT", -3, 0)
    local clearTxt = clearSearchBtn:CreateFontString(nil, "OVERLAY")
    clearTxt:SetPoint("CENTER")
    styleUIFont(clearTxt, 9, "OUTLINE", "textMuted")
    clearTxt:SetText("x")
    clearSearchBtn:Hide()
    clearSearchBtn:SetScript("OnClick", function()
        sBox:SetText("")
        sBox:ClearFocus()
    end)

    local moveBtn = makeUIButton(header, "Move Frames", 112, 24, function()
        f:Hide()
        if AIO.Mover then AIO.Mover:Unlock() end
    end)
    moveBtn:SetPoint("RIGHT", header, "RIGHT", -38, 0)

    local closeBtn = makeUIButton(header, "X", 24, 24, function()
        f:Hide()
    end)
    closeBtn:SetPoint("RIGHT", header, "RIGHT", -8, 0)

    -- Left Nav
    local nav = CreateFrame("Frame", nil, f)
    nav:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -6)
    nav:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 4, 4)
    nav:SetWidth(148)
    AIO.Theme:StylePanel(nav, { alt = true, noShadow = true, borderSize = 2 })

    local tabs = {
        { key = "UnitFrames",  label = "Unit Frames" },
        { key = "Nameplates",  label = "Nameplates" },
        { key = "CombatText",  label = "Damage Numbers" },
        { key = "Scores",      label = "High Scores" },
        { key = "StyleFX",     label = "8-Bit Style & FX" },
        { key = "Profiles",    label = "Profiles" },
    }
    for i = 1, #tabs do
        local t = tabs[i]
        local b = makeUIButton(nav, t.label, 134, 30, function()
            if searchBox and searchBox:GetText() ~= "" then
                searchBox:SetText("")
                searchBox:ClearFocus()
            end
            selectTab(t.key)
        end)
        b:SetPoint("TOPLEFT", nav, "TOPLEFT", 7, -10 - (i - 1) * 36)
        navButtons[t.key] = b
    end

    -- Content Area
    local contentArea = CreateFrame("Frame", nil, f)
    contentArea:SetPoint("TOPLEFT", nav, "TOPRIGHT", 6, 0)
    contentArea:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 4)
    AIO.Theme:StylePanel(contentArea, { noShadow = true, borderSize = 2 })

    -- TAB 1: UNIT FRAMES (Streamlined with Dropdowns & Clean Groups!)
    local p1 = makeScrollPage(contentArea, "UnitFrames")
    local c1 = p1.Content
    local y = addSectionHeader(c1, -4, "Texture, Font & Portrait Style", "Quick dropdowns for unit frame bar texture, typography & 8-bit/32x32 portraits.")
    y = addDropdown(c1, y, "Unit Frame Bar Texture", AIO.Theme.BarTextures,
        function() return AIO.db.general.barTexture or "Bar_Pixel_Tactile" end,
        function(v) AIO.db.general.barTexture = v end)
    y = addDropdown(c1, y, "Unit Frame Font Mode", AIO.Theme.FontModes,
        function() return AIO.db.general.fontMode or "PixelRPG" end,
        function(v) AIO.db.general.fontMode = v end)
    y = addDropdown(c1, y, "Portrait Style", {
        { key = "Pixel", label = "8-Bit Sprite" },
        { key = "2D",    label = "2D Pixel Portrait" },
        { key = "3D",    label = "3D Model" },
        { key = "Off",   label = "Off" },
    }, function() return AIO.db.unitFrames.portraitStyle or "Pixel" end,
       function(v) AIO.db.unitFrames.portraitStyle = v end)
    y = addDropdown(c1, y, "2D Portrait Pixel Filter", {
        { key = "TruePixel", label = "True Pixel" },
        { key = "GameBoy",   label = "Game Boy" },
        { key = "RetroWash", label = "Sepia 8-Bit" },
        { key = "CRTColor",  label = "Pixel CRT" },
        { key = "Clean",     label = "Smooth" },
    }, function() return AIO.db.unitFrames.portrait2DFilter or "TruePixel" end,
       function(v) AIO.db.unitFrames.portrait2DFilter = v end)
    y = addDropdown(c1, y, "2D Pixel Resolution", {
        { key = 8,  label = "8x8 (Chunky)" },
        { key = 12, label = "12x12 (Retro)" },
        { key = 16, label = "16x16 (16-Bit)" },
        { key = 24, label = "24x24 (Crisp)" },
        { key = 32, label = "32x32 (Hi-Res Pixel)" },
    }, function() return AIO.db.unitFrames.portraitPixelRes or 12 end,
       function(v) AIO.db.unitFrames.portraitPixelRes = v end)

    y = y - 8
    y = addSectionHeader(c1, y, "Portrait Ring & Level Badge", "Medallion ring size, X/Y placement & level badge typography.")
    y = addSlider(c1, y, "Portrait Circle Ring Size", 0.60, 1.60, 0.05,
        function() return AIO.db.unitFrames.portraitRingScale or 1.0 end,
        function(v) AIO.db.unitFrames.portraitRingScale = v end, "%.2fx")
    y = addSlider(c1, y, "Portrait Ring X Offset (Outward / Inward)", -40, 40, 1,
        function() return AIO.db.unitFrames.portraitRingX or 0 end,
        function(v) AIO.db.unitFrames.portraitRingX = v end, "%d px")
    y = addSlider(c1, y, "Portrait Ring Y Offset (Up / Down)", -40, 40, 1,
        function() return AIO.db.unitFrames.portraitRingY or 0 end,
        function(v) AIO.db.unitFrames.portraitRingY = v end, "%d px")
    y = addSlider(c1, y, "Level Badge Font Size", 6, 18, 1,
        function() return AIO.db.unitFrames.levelFontSize or 9 end,
        function(v) AIO.db.unitFrames.levelFontSize = v end, "%d pt")
    y = addSlider(c1, y, "Level Badge X Offset (Outward / Inward)", -40, 40, 1,
        function() return AIO.db.unitFrames.levelBadgeX or 0 end,
        function(v) AIO.db.unitFrames.levelBadgeX = v end, "%d px")
    y = addSlider(c1, y, "Level Badge Y Offset (Up / Down)", -40, 40, 1,
        function() return AIO.db.unitFrames.levelBadgeY or 0 end,
        function(v) AIO.db.unitFrames.levelBadgeY = v end, "%d px")
    y = addToggle(c1, y, "Classic Round Gold Portrait Medallions", "8-bit gold portrait rings with tucked level badges.",
        function() return AIO.db.unitFrames.classicMedallion ~= false end,
        function(v) AIO.db.unitFrames.classicMedallion = v end)
    y = addToggle(c1, y, "Golden Elite & Silver Rare Pixel Dragons", "Wraps the Target medallion with an 8-bit dragon on Elites, Rares & Bosses.",
        function() return AIO.db.unitFrames.showEliteDragon ~= false end,
        function(v) AIO.db.unitFrames.showEliteDragon = v end)

    y = y - 10
    y = addSectionHeader(c1, y, "Player Frame & Combo Points", "Size, typography & Combo Point bar height for your Player frame.")
    y = addSlider(c1, y, "Player Frame Width", 140, 420, 4,
        function() return AIO.db.unitFrames.player.width end,
        function(v) AIO.db.unitFrames.player.width = v end, "%d px")
    y = addSlider(c1, y, "Player Frame Height", 24, 84, 2,
        function() return AIO.db.unitFrames.player.height end,
        function(v) AIO.db.unitFrames.player.height = v end, "%d px")
    y = addSlider(c1, y, "Player Frame Font Size", 6, 20, 1,
        function() return AIO.db.unitFrames.player.fontSize or 12 end,
        function(v) AIO.db.unitFrames.player.fontSize = v end, "%d pt")
    y = addToggle(c1, y, "Show Combo Points / Class Power Pips", "Displays 8-bit crystal pips above the Player frame.",
        function() return AIO.db.unitFrames.player.showClassPower end,
        function(v) AIO.db.unitFrames.player.showClassPower = v end)
    y = addSlider(c1, y, "Combo Points / Class Power Height", 6, 28, 1,
        function() return AIO.db.unitFrames.player.classPowerHeight or 10 end,
        function(v) AIO.db.unitFrames.player.classPowerHeight = v end, "%d px")

    y = y - 10
    y = addSectionHeader(c1, y, "Target Frame & Auras", "Size, typography & debuff/buff display for your Target frame.")
    y = addSlider(c1, y, "Target Frame Width", 140, 420, 4,
        function() return AIO.db.unitFrames.target.width end,
        function(v) AIO.db.unitFrames.target.width = v end, "%d px")
    y = addSlider(c1, y, "Target Frame Height", 24, 84, 2,
        function() return AIO.db.unitFrames.target.height end,
        function(v) AIO.db.unitFrames.target.height = v end, "%d px")
    y = addSlider(c1, y, "Target Frame Font Size", 6, 20, 1,
        function() return AIO.db.unitFrames.target.fontSize or 12 end,
        function(v) AIO.db.unitFrames.target.fontSize = v end, "%d pt")
    y = addToggle(c1, y, "Show Target Debuffs & Buffs Above Target", "Displays your debuffs first, then other debuffs & buffs directly over Target.",
        function() return AIO.db.unitFrames.target.showAuras end,
        function(v) AIO.db.unitFrames.target.showAuras = v end)

    y = y - 10
    y = addSectionHeader(c1, y, "Bars, Health & Visual Toggles", "Power bar strip, colors, 10-heart container row & combat feedback.")
    y = addToggle(c1, y, "Show Distinct Power Bar Strip", "Adds a beveled power-colored Energy/Rage/Mana/Focus bar below Health.",
        function() return AIO.db.unitFrames.showPowerBar == true end,
        function(v) AIO.db.unitFrames.showPowerBar = v end)
    y = addToggle(c1, y, "Class-Colored Health Bars", "Color health bars by class/reaction instead of classic emerald green.",
        function() return AIO.db.unitFrames.classColorHealth end,
        function(v) AIO.db.unitFrames.classColorHealth = v end)
    y = addToggle(c1, y, "10-Heart 8-Bit Pixel Heart Row", "Displays 10 pixel hearts beneath Player & Target frames.",
        function() return AIO.db.unitFrames.showPixelHearts ~= false end,
        function(v) AIO.db.unitFrames.showPixelHearts = v end)
    y = addToggle(c1, y, "Health Damage Cutaway Trail", "Fighting-game ghost trail showing incoming damage chunks.",
        function() return AIO.db.unitFrames.damageTrail end,
        function(v) AIO.db.unitFrames.damageTrail = v end)
    y = addToggle(c1, y, "Low-Health Cinematic Vignette", "Pulses a red edge glow when your health drops below 30%.",
        function() return AIO.db.unitFrames.showLowHealthVignette end,
        function(v) AIO.db.unitFrames.showLowHealthVignette = v end)

    y = y - 10
    y = addSectionHeader(c1, y, "Global Scales & Castbar", "Overall scale multipliers for Player/Target, ToT/Focus & default Castbar.")
    y = addSlider(c1, y, "Player & Target Scale", 0.65, 1.50, 0.05,
        function() return AIO.db.unitFrames.scale end,
        function(v) AIO.db.unitFrames.scale = v end, "%.2fx")
    y = addSlider(c1, y, "Target-of-Target & Focus Scale", 0.65, 1.50, 0.05,
        function() return AIO.db.unitFrames.secondaryScale or 1.0 end,
        function(v) AIO.db.unitFrames.secondaryScale = v end, "%.2fx")
    y = addSlider(c1, y, "Player Castbar Scale", 0.60, 2.00, 0.05,
        function() return AIO.db.unitFrames.castbarScale or 1.0 end,
        function(v) AIO.db.unitFrames.castbarScale = v end, "%.2fx")
    finalizePage(p1, y)
    pages.UnitFrames = p1

    -- TAB 2: STANDARD-PRESERVING 8-BIT NAMEPLATES
    local pNP = makeScrollPage(contentArea, "Nameplates")
    local cNP = pNP.Content
    y = addSectionHeader(cNP, -4, "Core & Scaling", "Skins Blizzard's standard nameplates in 8-bit RPG style while keeping 100% of native buffs, debuffs, quest icons & castbars intact.")
    y = addToggle(cNP, y, "Enable 8-Bit Nameplate Styling", "Toggle ON for 8-bit borders, elite dragons, combat FX & pointers; toggle OFF anytime to restore vanilla nameplates.",
        function() return AIO.db.nameplates.enabled == true end,
        function(v) AIO.db.nameplates.enabled = v end)
    y = addSlider(cNP, y, "Nameplate Name Font Size", 8, 18, 1,
        function() return AIO.db.nameplates.fontSize or 11 end,
        function(v) AIO.db.nameplates.fontSize = v end, "%d pt")
    y = addSlider(cNP, y, "Nameplate Global Scale", 0.65, 1.60, 0.05,
        function() return AIO.db.nameplates.globalScale or 1.0 end,
        function(v) AIO.db.nameplates.globalScale = v end, "%.2fx")
    y = addSlider(cNP, y, "Active Target Nameplate Scale", 1.00, 1.50, 0.05,
        function() return AIO.db.nameplates.selectedScale or 1.15 end,
        function(v) AIO.db.nameplates.selectedScale = v end, "%.2fx")

    y = y - 8
    y = addSectionHeader(cNP, y, "Pointers, Trail & Castbar", "Active target indicators, damage trail & castbar skinning.")
    y = addToggle(cNP, y, "Active Target 8-Bit Pointing Gauntlet & Arrow", "Bobs an 8-bit RPG cursor hand on the left and pixel arrow on the right of your target's nameplate.",
        function() return AIO.db.nameplates.targetArrows ~= false end,
        function(v) AIO.db.nameplates.targetArrows = v end)
    y = addToggle(cNP, y, "Blinking Gold Active-Target Border", "Classic 2-color RPG selection blink around your active target's nameplate.",
        function() return AIO.db.nameplates.targetBlink ~= false end,
        function(v) AIO.db.nameplates.targetBlink = v end)
    y = addToggle(cNP, y, "Health Damage Cutaway Trail", "Smooth fighting-game ghost trail behind enemy nameplate health bars.",
        function() return AIO.db.nameplates.damageTrail ~= false end,
        function(v) AIO.db.nameplates.damageTrail = v end)
    y = addToggle(cNP, y, "8-Bit Castbar Skin on Nameplates", "Applies 8-bit pixel border, bar texture & pixel font to native nameplate castbars.",
        function() return AIO.db.nameplates.skinCastbar ~= false end,
        function(v) AIO.db.nameplates.skinCastbar = v end)
    finalizePage(pNP, y)
    pages.Nameplates = pNP

    -- TAB 3: DAMAGE NUMBERS
    local pDmg = makeScrollPage(contentArea, "CombatText")
    local cDmg = pDmg.Content
    y = addSectionHeader(cDmg, -4, "Arcade Minigame & Class Mode", "Left = Dmg on you, Right = Dmg on them + Arcade Combo Rank (C -> SS) & High Scores.")
    local _, locClass, isRogue, _, specInfo = AIO:GetArcadeClassInfo()
    local specLabel = specInfo and specInfo.spec or "General"
    local specSum = specInfo and specInfo.summary or "Pace, Blitz & Crowd Modifiers"
    local modeLine = isRogue
        and ("Active Class: |cFFFFF468" .. locClass .. "|r — |cFF44FF88FULL v1 SUPPORT|r (" .. specSum .. ")")
        or ("Active Class: |cFF66D9FF" .. locClass .. " (" .. specLabel .. ")|r — |cFFFFB84DBETA|r (" .. specSum .. ")")
    local modeFS = cDmg:CreateFontString(nil, "OVERLAY")
    modeFS:SetPoint("TOPLEFT", cDmg, "TOPLEFT", 6, y)
    modeFS:SetWidth(500)
    modeFS:SetJustifyH("LEFT")
    styleUIFont(modeFS, 10, "OUTLINE", "text")
    modeFS:SetText(modeLine)
    y = y - 24

    y = addToggle(cDmg, y, "Enable 8-Bit Damage Numbers", "Applies 8-bit floating combat text scale, font & combat event feed.",
        function() return AIO.db.combatText.enabled ~= false end,
        function(v) AIO.db.combatText.enabled = v end)
    y = addToggle(cDmg, y, "Enable 8-Bit Floating Numbers & Combo Rank Minigame", "Left = Dmg on you, Right = Dmg on them + Arcade Combo Rank (C -> B -> A -> S -> SS)!",
        function() return AIO.db.combatText.damageRace ~= false end,
        function(v) AIO.db.combatText.damageRace = v end)
    y = addToggle(cDmg, y, "Hide Default Blizzard World Damage Numbers", "Turns off Blizzard's default floating numbers over mobs so only our 8-bit numbers & Combo Rank show.",
        function() return AIO.db.combatText.hideBlizzWorldText ~= false end,
        function(v) AIO.db.combatText.hideBlizzWorldText = v end)
    y = addSlider(cDmg, y, "Damage Race Lanes Scale", 0.50, 1.50, 0.05,
        function() return AIO.db.combatText.raceScale or 1.0 end,
        function(v) AIO.db.combatText.raceScale = v end, "%.2fx")

    local testRaceBtn = makeUIButton(cDmg, "Test 8-Bit Damage Race!", 220, 26, function()
        local ct = AIO:GetModule("CombatText")
        if ct and ct.TestRace then ct:TestRace() end
    end)
    testRaceBtn:SetPoint("TOPLEFT", cDmg, "TOPLEFT", 6, y)
    y = y - 38

    y = addSectionHeader(cDmg, y, "World Floating Text & Filters", "Preset motion & visibility for world combat numbers.")
    y = addDropdown(cDmg, y, "Combat Text Motion Preset", {
        { key = "CrispPop",       label = "Crisp Vertical Pop" },
        { key = "ArcadeFountain", label = "Arcade Fountain" },
        { key = "SubtleClean",    label = "Subtle Clean" },
        { key = "Classic",        label = "Blizzard Classic" },
    }, function() return AIO.db.combatText.preset or "CrispPop" end,
       function(v)
           local ct = AIO:GetModule("CombatText")
           if ct and ct.ApplyPreset then ct:ApplyPreset(v) else AIO.db.combatText.preset = v end
       end)
    y = addSlider(cDmg, y, "World Damage Number Scale", 0.60, 2.40, 0.05,
        function() return AIO.db.combatText.worldTextScale or 1.38 end,
        function(v) AIO.db.combatText.worldTextScale = v end, "%.2fx")
    y = addToggle(cDmg, y, "Show Damage Numbers", "Show outgoing damage on enemies.",
        function() return AIO.db.combatText.showDamage ~= false end,
        function(v) AIO.db.combatText.showDamage = v end)
    y = addToggle(cDmg, y, "Show Periodic (DoT) Damage", "Show damage-over-time ticks.",
        function() return AIO.db.combatText.showPeriodic ~= false end,
        function(v) AIO.db.combatText.showPeriodic = v end)
    y = addToggle(cDmg, y, "Show Healing Numbers", "Show outgoing healing numbers.",
        function() return AIO.db.combatText.showHealing ~= false end,
        function(v) AIO.db.combatText.showHealing = v end)

    y = y - 8
    y = addSectionHeader(cDmg, y, "Banners, Feed & Alerts", "Combat start/victory banners, personal event feed & low-resource warnings.")
    y = addToggle(cDmg, y, "Show Personal Event Feed", "Stepped 8-bit scrolling feed for crits, dodges, parries & incoming hits.",
        function() return AIO.db.combatText.showEventFeed ~= false end,
        function(v) AIO.db.combatText.showEventFeed = v end)
    y = addToggle(cDmg, y, "Show Combat Start / End Banners", "Classic RPG '>> BATTLE START! <<' and '>> VICTORY! <<' banners.",
        function() return AIO.db.combatText.showCombatBanners ~= false end,
        function(v) AIO.db.combatText.showCombatBanners = v end)
    y = addToggle(cDmg, y, "Show Low Health / Resource Alerts", "Alert when health or resource drops critically low.",
        function() return AIO.db.combatText.showLowResourceAlerts ~= false end,
        function(v) AIO.db.combatText.showLowResourceAlerts = v end)
    finalizePage(pDmg, y)
    pages.CombatText = pDmg

    -- TAB 3: PERSISTENT MOB INDEX & ARCADE HIGH SCORES
    local pSc = makeScrollPage(contentArea, "Scores")
    local cSc = pSc.Content
    local sy = addSectionHeader(cSc, -4, "Mob Index & High Scores", "Tracks every enemy: Best Score, Shortest Kill, Fewest Hits Taken & Highest-Value Loot (/h8a scores).")

    local summaryFS = cSc:CreateFontString(nil, "OVERLAY")
    summaryFS:SetPoint("TOPLEFT", cSc, "TOPLEFT", 6, sy)
    styleUIFont(summaryFS, 10, "OUTLINE", "accent")

    local clearBtn = makeUIButton(cSc, "Clear Index", 96, 22, function()
        AIO:ClearScoreboard()
    end)
    clearBtn:SetPoint("TOPRIGHT", cSc, "TOPRIGHT", -10, sy + 4)
    sy = sy - 26

    -- Mob Filter Box + Sort Buttons
    local mobFilter = ""
    local mobSort = "score" -- "score", "fastest", "hits", "loot", "name"

    local mBox = CreateFrame("EditBox", "H8AMobIndexSearch", cSc, BackdropTemplateMixin and "BackdropTemplate" or nil)
    mBox:SetSize(156, 22)
    mBox:SetPoint("TOPLEFT", cSc, "TOPLEFT", 6, sy)
    mBox:SetAutoFocus(false)
    mBox:SetMaxLetters(32)
    mBox:SetTextInsets(6, 6, 0, 0)
    AIO.Theme:StylePanel(mBox, { alt = true, noShadow = true, noSheen = true, borderSize = 1 })
    styleUIFont(mBox, 10, "OUTLINE", "text")

    local mPh = mBox:CreateFontString(nil, "OVERLAY")
    mPh:SetPoint("LEFT", mBox, "LEFT", 6, 0)
    styleUIFont(mPh, 9, "OUTLINE", "textMuted")
    mPh:SetText("Filter mob...")

    local rebuildScoreRows
    local sortBtns = {}
    local sortDefs = {
        { key = "score",    label = "Score",    w = 56 },
        { key = "fastest",  label = "Fast",     w = 48 },
        { key = "hits",     label = "Hits",     w = 50 },
        { key = "loot",     label = "Loot",     w = 48 },
        { key = "name",     label = "A-Z",      w = 40 },
    }
    local sx = 168
    for i = 1, #sortDefs do
        local sd = sortDefs[i]
        local sbBtn = makeUIButton(cSc, sd.label, sd.w, 22, function()
            mobSort = sd.key
            if rebuildScoreRows then rebuildScoreRows() end
        end)
        sbBtn:SetPoint("TOPLEFT", cSc, "TOPLEFT", sx, sy)
        sbBtn._sortKey = sd.key
        sortBtns[i] = sbBtn
        sx = sx + sd.w + 4
    end
    sy = sy - 28

    -- Table Column Headers
    local hdrRow = CreateFrame("Frame", nil, cSc)
    hdrRow:SetPoint("TOPLEFT", cSc, "TOPLEFT", 4, sy)
    hdrRow:SetPoint("TOPRIGHT", cSc, "TOPRIGHT", -8, sy)
    hdrRow:SetHeight(20)
    local function mkCol(parent, x, w, txt, just, colKey)
        local fs = parent:CreateFontString(nil, "OVERLAY")
        fs:SetPoint("LEFT", parent, "LEFT", x, 0)
        fs:SetWidth(w)
        fs:SetJustifyH(just or "LEFT")
        fs:SetWordWrap(false)
        styleUIFont(fs, 9, "OUTLINE", colKey or "textMuted")
        fs:SetText(txt)
        return fs
    end
    mkCol(hdrRow,   4,  24, "#",        "LEFT")
    mkCol(hdrRow,  30, 140, "ENEMY",    "LEFT")
    mkCol(hdrRow, 172,  66, "SCORE",    "RIGHT")
    mkCol(hdrRow, 240,  32, "RNK",      "CENTER")
    mkCol(hdrRow, 274,  48, "FAST",     "RIGHT")
    mkCol(hdrRow, 324,  48, "HITS",     "RIGHT")
    mkCol(hdrRow, 376, 118, "BEST LOOT","RIGHT")
    sy = sy - 22

    local scoreRows = {}
    local rankColors = {
        SS = { 1.00, 0.92, 0.34 },
        S  = { 1.00, 0.26, 0.18 },
        A  = { 1.00, 0.56, 0.14 },
        B  = { 1.00, 0.86, 0.22 },
        C  = { 0.96, 0.94, 0.86 },
    }
    local qualColors = {
        [0] = { 0.62, 0.62, 0.62 },
        [1] = { 0.96, 0.96, 0.96 },
        [2] = { 0.18, 0.96, 0.26 },
        [3] = { 0.20, 0.56, 1.00 },
        [4] = { 0.68, 0.28, 0.96 },
        [5] = { 1.00, 0.52, 0.12 },
    }

    local function fmtScore(n)
        local s = tostring(math.floor(tonumber(n) or 0))
        local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
        if out:sub(1, 1) == "," then out = out:sub(2) end
        return out
    end

    local function fmtCopper(c)
        c = math.floor(tonumber(c) or 0)
        if c <= 0 then return "-" end
        local g = math.floor(c / 10000)
        local s = math.floor((c % 10000) / 100)
        local cp = c % 100
        if g > 0 then return string.format("%dg %ds", g, s)
        elseif s > 0 then return string.format("%ds %dc", s, cp)
        else return string.format("%dc", cp) end
    end

    rebuildScoreRows = function()
        local p = AIO.Theme:Get()
        for i = 1, #sortBtns do
            local b = sortBtns[i]
            if b._sortKey == mobSort then
                AIO.Theme:SetBorderColor(b, p.accent[1], p.accent[2], p.accent[3], 1, true)
            else
                AIO.Theme:SetBorderColor(b, p.border[1], p.border[2], p.border[3], 0.75, true)
            end
        end

        local sb = AIO:GetScoreboard()
        local list = {}
        local totalKills, topScore, totalMobs = 0, 0, 0
        local q = strtrim(string.lower(mobFilter or ""))
        for name, e in pairs(sb) do
            if type(e) == "table" and ((e.bestScore or 0) > 0 or (e.bestLootValue or 0) > 0) then
                totalMobs = totalMobs + 1
                totalKills = totalKills + (e.kills or 0)
                if (e.bestScore or 0) > topScore then topScore = e.bestScore end
                local ename = e.name or name
                if q == "" or string.find(string.lower(ename), q, 1, true) then
                    list[#list + 1] = {
                        name = ename,
                        bestScore = e.bestScore or 0,
                        bestRank = e.bestRank or "C",
                        kills = e.kills or 0,
                        fastestSec = e.fastestSec,
                        minHitsTaken = e.minHitsTaken,
                        maxHitsTaken = e.maxHitsTaken,
                        bestLootValue = e.bestLootValue or 0,
                        bestLootName = e.bestLootName,
                        bestLootLink = e.bestLootLink,
                        bestLootQuality = e.bestLootQuality or 1,
                    }
                end
            end
        end

        if mobSort == "fastest" then
            table.sort(list, function(a, b) return (a.fastestSec or 99999) < (b.fastestSec or 99999) end)
        elseif mobSort == "hits" then
            table.sort(list, function(a, b) return (a.minHitsTaken or 999) < (b.minHitsTaken or 999) end)
        elseif mobSort == "loot" then
            table.sort(list, function(a, b) return (a.bestLootValue or 0) > (b.bestLootValue or 0) end)
        elseif mobSort == "name" then
            table.sort(list, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
        else
            table.sort(list, function(a, b) return a.bestScore > b.bestScore end)
        end

        summaryFS:SetText(string.format("Mobs Indexed: %d   |   Top Score: %s   |   Total K.O.s: %d", totalMobs, fmtScore(topScore), totalKills))

        local maxShow = math.min(60, #list)
        for i = 1, maxShow do
            local e = list[i]
            local row = scoreRows[i]
            if not row then
                row = CreateFrame("Frame", nil, cSc)
                row:SetHeight(22)
                row:SetPoint("TOPLEFT", cSc, "TOPLEFT", 4, sy - (i - 1) * 24)
                row:SetPoint("TOPRIGHT", cSc, "TOPRIGHT", -8, sy - (i - 1) * 24)
                row:EnableMouse(true)
                local rbg = row:CreateTexture(nil, "BACKGROUND")
                rbg._aioKeep = true
                rbg:SetAllPoints(row)
                rbg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0.08)
                row.Num   = mkCol(row,   4,  24, "", "LEFT",   "accent")
                row.Name  = mkCol(row,  30, 140, "", "LEFT",   "text")
                row.Score = mkCol(row, 172,  66, "", "RIGHT",  "accent")
                row.Rank  = mkCol(row, 240,  32, "", "CENTER", "accent")
                row.Time  = mkCol(row, 274,  48, "", "RIGHT",  "textMuted")
                row.Hits  = mkCol(row, 324,  48, "", "RIGHT",  "text")
                row.Loot  = mkCol(row, 376, 118, "", "RIGHT",  "text")
                row:SetScript("OnEnter", function(selfRow)
                    local d = selfRow._entry
                    if not d then return end
                    GameTooltip:SetOwner(selfRow, "ANCHOR_RIGHT")
                    if d.bestLootLink then
                        pcall(GameTooltip.SetHyperlink, GameTooltip, d.bestLootLink)
                        GameTooltip:AddLine(" ")
                        GameTooltip:AddLine("Dropped by: " .. d.name .. " (" .. tostring(d.kills) .. " K.O.s)", 0.96, 0.82, 0.30)
                        GameTooltip:AddLine("Vendor Value: " .. fmtCopper(d.bestLootValue), 1, 0.92, 0.45)
                    else
                        GameTooltip:AddLine(d.name, 1, 0.86, 0.25)
                        GameTooltip:AddLine("K.O.s: " .. tostring(d.kills), 0.9, 0.9, 0.92)
                        GameTooltip:AddLine("No item loot recorded yet.", 0.65, 0.65, 0.68)
                    end
                    if d.minHitsTaken ~= nil then
                        GameTooltip:AddLine(string.format("Hits Taken: %d best / %d worst", d.minHitsTaken, d.maxHitsTaken or d.minHitsTaken), 0.78, 0.84, 0.94)
                    end
                    GameTooltip:Show()
                end)
                row:SetScript("OnLeave", function() GameTooltip:Hide() end)
                scoreRows[i] = row
            end
            row._entry = e
            row.Num:SetText("#" .. i)
            if i == 1 then row.Num:SetTextColor(1.00, 0.88, 0.22)
            elseif i == 2 then row.Num:SetTextColor(0.84, 0.88, 0.94)
            elseif i == 3 then row.Num:SetTextColor(0.86, 0.54, 0.26)
            else row.Num:SetTextColor(0.68, 0.66, 0.62) end
            row.Name:SetText(e.name)
            row.Score:SetText(fmtScore(e.bestScore))
            local rc = rankColors[e.bestRank] or rankColors.C
            row.Rank:SetText(e.bestRank)
            row.Rank:SetTextColor(rc[1], rc[2], rc[3])
            row.Time:SetText(e.fastestSec and string.format("%.1fs", e.fastestSec) or "-")
            if e.minHitsTaken ~= nil then
                row.Hits:SetText(tostring(e.minHitsTaken))
                if e.minHitsTaken == 0 then
                    row.Hits:SetTextColor(0.32, 0.96, 0.44) -- Flawless / Untouched!
                elseif e.minHitsTaken <= 2 then
                    row.Hits:SetTextColor(1.00, 0.84, 0.22) -- Clean!
                else
                    row.Hits:SetTextColor(1.00, 0.28, 0.24) -- Rough fight!
                end
            else
                row.Hits:SetText("-")
                row.Hits:SetTextColor(0.65, 0.65, 0.68)
            end
            if (e.bestLootValue or 0) > 0 and e.bestLootName then
                local qc = qualColors[e.bestLootQuality] or qualColors[1]
                row.Loot:SetText(fmtCopper(e.bestLootValue) .. " " .. e.bestLootName)
                row.Loot:SetTextColor(qc[1], qc[2], qc[3])
            else
                row.Loot:SetText("-")
                row.Loot:SetTextColor(0.55, 0.55, 0.58)
            end
            row:Show()
        end
        for i = maxShow + 1, #scoreRows do
            scoreRows[i]:Hide()
        end
        finalizePage(pSc, sy - maxShow * 24 - 24)
    end

    mBox:SetScript("OnTextChanged", function(self)
        mobFilter = self:GetText() or ""
        mPh:SetShown(mobFilter == "")
        rebuildScoreRows()
    end)
    mBox:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)

    rebuildScoreRows()
    registerRefresh(rebuildScoreRows)
    AIO:RegisterCallback("SCOREBOARD_UPDATED", rebuildScoreRows)
    pages.Scores = pSc

    -- TAB 4: 8-BIT STYLE & FX (Streamlined with Dropdowns & Clean Groups!)
    local p2 = makeScrollPage(contentArea, "StyleFX")
    local c2 = p2.Content
    y = addSectionHeader(c2, -4, "8-Bit Textures & Typography", "Applies strictly to Humble 8Bit Arcade HUD (never overrides Blizzard global fonts).")
    y = addDropdown(c2, y, "Health Bar Pixel Texture", AIO.Theme.BarTextures,
        function() return AIO.db.general.barTexture or "Bar_Pixel_Tactile" end,
        function(v) AIO.db.general.barTexture = v end)
    y = addDropdown(c2, y, "Unit Frame Font Mode", AIO.Theme.FontModes,
        function() return AIO.db.general.fontMode or "PixelRPG" end,
        function(v) AIO.db.general.fontMode = v end)
    y = addSlider(c2, y, "Unit Frame Font Scale", 0.50, 1.50, 0.05,
        function() return AIO.db.general.fontSizeScale or 1.0 end,
        function(v) AIO.db.general.fontSizeScale = v end, "%.2fx")
    y = addToggle(c2, y, "Crisp Monochrome Pixel Edges", "Disables anti-aliasing for sharp NES/SNES pixel letters.",
        function() return AIO.db.general.monochromeFont ~= false end,
        function(v) AIO.db.general.monochromeFont = v end)

    y = y - 8
    y = addSectionHeader(c2, y, "Combat & Visual FX", "Pick a quick FX preset from the dropdown or fine-tune individual effects below.")
    y = addDropdown(c2, y, "FX Quick Preset", {
        { key = "Full",    label = "Full Arcade FX (All On)" },
        { key = "Tactile", label = "Clean Tactile (Flash + Blink)" },
        { key = "Off",     label = "Minimal / Performance (All Off)" },
    }, function()
        local fx = AIO.db.fx
        if fx.hitFlash and fx.livingPortraits and fx.comboFlames and fx.sparkleBursts and fx.targetBlink then
            return "Full"
        elseif (not fx.hitFlash) and (not fx.livingPortraits) and (not fx.comboFlames) and (not fx.sparkleBursts) and (not fx.targetBlink) then
            return "Off"
        elseif fx.hitFlash and fx.targetBlink and (not fx.comboFlames) and (not fx.sparkleBursts) and (not fx.livingPortraits) then
            return "Tactile"
        end
        return "Custom"
    end, function(v)
        local fx = AIO.db.fx
        if v == "Full" then
            fx.hitFlash, fx.livingPortraits, fx.comboFlames, fx.sparkleBursts, fx.targetBlink = true, true, true, true, true
        elseif v == "Tactile" then
            fx.hitFlash, fx.livingPortraits, fx.comboFlames, fx.sparkleBursts, fx.targetBlink = true, false, false, false, true
        elseif v == "Off" then
            fx.hitFlash, fx.livingPortraits, fx.comboFlames, fx.sparkleBursts, fx.targetBlink = false, false, false, false, false
        end
    end)
    y = addToggle(c2, y, "Hit-Flash, Portrait Shake & Wild Target K.O. Explosion", "White NES damage blinks, sword slashes & boss K.O. shatter explosion on kill.",
        function() return AIO.db.fx.hitFlash ~= false end,
        function(v) AIO.db.fx.hitFlash = v end)
    y = addToggle(c2, y, "Living 2-Frame Breathing Portraits", "Subtle 1px stepped idle/combat bob on 8-bit class & monster portraits.",
        function() return AIO.db.fx.livingPortraits ~= false end,
        function(v) AIO.db.fx.livingPortraits = v end)
    y = addToggle(c2, y, "Combo Point Flame Aura (0-5 CP)", "Gradually builds subtle 8-bit flames & rising embers around your Player frame as Combo Points stack.",
        function() return AIO.db.fx.comboFlames ~= false end,
        function(v) AIO.db.fx.comboFlames = v end)
    y = addToggle(c2, y, "8-Bit Sparkle & Combo Point Bursts", "4-frame pixel bursts on full Combo Points and Target K.O. blasts.",
        function() return AIO.db.fx.sparkleBursts ~= false end,
        function(v) AIO.db.fx.sparkleBursts = v end)
    y = addToggle(c2, y, "Blinking Active-Target Border", "2-color classic RPG selection blink around your Target frame.",
        function() return AIO.db.fx.targetBlink ~= false end,
        function(v) AIO.db.fx.targetBlink = v end)

    y = y - 8
    y = addSectionHeader(c2, y, "8-Bit Icon Pixel Filter", "True point-sampled 8-bit pixel mosaic for icons (8x8 recommended for best combat FPS).")
    y = addToggle(c2, y, "Action Bar Spell Icons", "Pixelates spell icons on your action bars while keeping cooldowns, keybinds, range tints & proc glows native.",
        function() return AIO.db.actionBarFilter.enabled == true end,
        function(v) AIO.db.actionBarFilter.enabled = v end)
    y = addToggle(c2, y, "Blizzard Cooldown Manager Icons", "Pixelates icons in Blizzard's native Essential, Utility & Tracked Buff Cooldown Viewers.",
        function() return AIO.db.actionBarFilter.cooldownManager == true end,
        function(v) AIO.db.actionBarFilter.cooldownManager = v end)
    y = addToggle(c2, y, "Blizzard Player Buffs & Debuffs", "Pixelates your native top-right Buff & Debuff icons while keeping timers, stacks & tooltips native.",
        function() return AIO.db.actionBarFilter.buffs == true end,
        function(v) AIO.db.actionBarFilter.buffs = v end)
    y = addDropdown(c2, y, "Icon Pixel Resolution", {
        { key = 6,  label = "6x6 (Ultra-Fast / Chunky NES)" },
        { key = 8,  label = "8x8 (Recommended / Fast 8-Bit)" },
        { key = 10, label = "10x10 (Balanced 8-Bit)" },
        { key = 12, label = "12x12 (Detailed / Heavier)" },
    }, function() return AIO.db.actionBarFilter.pixelRes or 8 end,
       function(v) AIO.db.actionBarFilter.pixelRes = v end)
    y = addDropdown(c2, y, "Icon Pixel Filter", {
        { key = "TruePixel", label = "True Pixel" },
        { key = "GameBoy",   label = "Game Boy" },
        { key = "RetroWash", label = "Sepia 8-Bit" },
        { key = "CRTColor",  label = "Pixel CRT" },
    }, function()
        local f = AIO.db.actionBarFilter.filter or "TruePixel"
        return (f == "PixelGrid" or f == "BorderOnly") and "TruePixel" or f
    end, function(v) AIO.db.actionBarFilter.filter = v end)
    finalizePage(p2, y)
    pages.StyleFX = p2

    -- TAB 3: PROFILES
    local p3 = makeScrollPage(contentArea, "Profiles")
    local c3 = p3.Content
    y = addSectionHeader(c3, -4, "Profiles & Positions", "Manage per-character unit frame profiles or reset frame positions.")

    local curLbl = c3:CreateFontString(nil, "OVERLAY")
    curLbl:SetPoint("TOPLEFT", c3, "TOPLEFT", 6, y)
    styleUIFont(curLbl, 11, "OUTLINE", "accent")
    local function syncProf() curLbl:SetText("Active Profile: " .. AIO:GetProfileName()) end
    syncProf()
    registerRefresh(syncProf)
    y = y - 28

    local resetPos = makeUIButton(c3, "Reset Frame Positions", 200, 28, function()
        if AIO.Mover then AIO.Mover:ResetAll() end
        AIO:Print("Unit frame positions reset to defaults.")
    end)
    resetPos:SetPoint("TOPLEFT", c3, "TOPLEFT", 6, y)

    local resetProf = makeUIButton(c3, "Reset Profile to Defaults", 200, 28, function()
        AIO:ResetProfile()
        refreshAllControls()
    end)
    resetProf:SetPoint("LEFT", resetPos, "RIGHT", 12, 0)
    y = y - 44

    finalizePage(p3, y)
    pages.Profiles = p3

    -- LIVE SEARCH RESULTS PAGE (click any match to jump straight to its tab & scroll to it!)
    currentBuildTab = nil
    currentBuildSF = nil
    searchPage = makeScrollPage(contentArea, "SearchResults")
    local cSearch = searchPage.Content
    local srHdr = cSearch:CreateFontString(nil, "OVERLAY")
    srHdr:SetPoint("TOPLEFT", cSearch, "TOPLEFT", 6, -6)
    styleUIFont(srHdr, 13, "OUTLINE", "accent")
    local srEmpty = cSearch:CreateFontString(nil, "OVERLAY")
    srEmpty:SetPoint("TOPLEFT", cSearch, "TOPLEFT", 6, -34)
    styleUIFont(srEmpty, 11, "OUTLINE", "textMuted")
    srEmpty:SetText("No matching options found.")
    srEmpty:Hide()
    local srRows = {}

    local function runSearch(query)
        query = strtrim(string.lower(query or ""))
        placeholder:SetShown(query == "")
        clearSearchBtn:SetShown(query ~= "")
        if query == "" then
            searchPage:Hide()
            selectTab(activeTab)
            return
        end

        for _, sf in pairs(pages) do sf:Hide() end
        searchPage:Show()

        local matches = {}
        for i = 1, #searchIndex do
            local item = searchIndex[i]
            if string.find(item.lower, query, 1, true) then
                matches[#matches + 1] = item
            end
        end

        srHdr:SetText(string.format("Search Results (%d)", #matches))
        srEmpty:SetShown(#matches == 0)

        for i = 1, #matches do
            local item = matches[i]
            local row = srRows[i]
            if not row then
                row = CreateFrame("Button", nil, cSearch)
                row:SetHeight(28)
                row:SetPoint("TOPLEFT", cSearch, "TOPLEFT", 4, -30 - (i - 1) * 32)
                row:SetPoint("TOPRIGHT", cSearch, "TOPRIGHT", -8, -30 - (i - 1) * 32)
                AIO.Theme:StylePanel(row, { alt = true, noShadow = true, noSheen = true, borderSize = 1 })
                row.TabTag = row:CreateFontString(nil, "OVERLAY")
                row.TabTag:SetPoint("LEFT", row, "LEFT", 8, 0)
                row.TabTag:SetWidth(118)
                row.TabTag:SetJustifyH("LEFT")
                styleUIFont(row.TabTag, 9, "OUTLINE", "accent")
                row.Title = row:CreateFontString(nil, "OVERLAY")
                row.Title:SetPoint("LEFT", row.TabTag, "RIGHT", 6, 0)
                row.Title:SetPoint("RIGHT", row, "RIGHT", -8, 0)
                row.Title:SetJustifyH("LEFT")
                row.Title:SetWordWrap(false)
                styleUIFont(row.Title, 11, "OUTLINE", "text")
                srRows[i] = row
            end
            row.TabTag:SetText("[" .. item.tabLabel .. "]")
            row.Title:SetText(item.title)
            row:SetScript("OnClick", function()
                sBox:SetText("")
                sBox:ClearFocus()
                selectTab(item.tab)
                if item.sf and item.sf.SetVerticalScroll then
                    local maxSc = math.max(0, (item.sf.Content:GetHeight() or 500) - (item.sf:GetHeight() or 460))
                    local targetY = math.max(0, math.min(maxSc, item.y - 40))
                    pcall(item.sf.SetVerticalScroll, item.sf, targetY)
                end
                flashSearchTarget(item.widget)
            end)
            row:Show()
        end
        for i = #matches + 1, #srRows do
            srRows[i]:Hide()
        end
        finalizePage(searchPage, -30 - #matches * 32 - 20)
    end

    sBox:SetScript("OnTextChanged", function(self) runSearch(self:GetText()) end)
    sBox:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)

    selectTab("UnitFrames")
    f:Hide()
    mainFrame = f
    return f
end

function CFG:Open()
    local f = buildConfigUI()
    refreshAllControls()
    f:Show()
    if AIO.FX and AIO.FX.MenuPop then AIO.FX:MenuPop(f) end
end

function CFG:OpenTab(tabKey)
    local f = buildConfigUI()
    if pages[tabKey] then selectTab(tabKey) end
    refreshAllControls()
    f:Show()
    if AIO.FX and AIO.FX.MenuPop then AIO.FX:MenuPop(f) end
end

function CFG:Close()
    closeDropdown()
    if mainFrame then mainFrame:Hide() end
end

function CFG:Toggle()
    if mainFrame and mainFrame:IsShown() then
        self:Close()
    else
        self:Open()
    end
end

-------------------------------------------------------------------------------
-- ESC Game Menu Button (Uses Blizzard's AddButton + positions right below Polestar!)
-------------------------------------------------------------------------------
local gameMenuBtn
local gameMenuHooked = false

local function findShopOrOptionsIndex(menu)
    local pool = menu and menu.buttonPool
    if not (pool and pool.EnumerateActive) then return nil end
    local byText, indexes = {}, {}
    for b in pool:EnumerateActive() do
        if b ~= gameMenuBtn then
            local t = b.GetText and b:GetText()
            if t ~= nil then byText[t] = b end
            if type(b.layoutIndex) == "number" then indexes[#indexes + 1] = b.layoutIndex end
        end
    end
    local after = (_G.BLIZZARD_STORE ~= nil and byText[_G.BLIZZARD_STORE])
        or byText["Shop"]
        or (_G.GAMEMENU_OPTIONS ~= nil and byText[_G.GAMEMENU_OPTIONS])
        or byText["Options"]
    if not (after and type(after.layoutIndex) == "number") then return nil end
    local nextIndex = after.layoutIndex + 1
    for _, i in ipairs(indexes) do
        if i > after.layoutIndex and i < nextIndex then nextIndex = i end
    end
    return after.layoutIndex, nextIndex
end

local function positionGameMenuButton(menu, btn)
    if not menu or not btn then return end
    local polestarBtn = _G.PolestarGameMenuButton
    if polestarBtn and polestarBtn:IsShown() and type(polestarBtn.layoutIndex) == "number" then
        btn.layoutIndex = polestarBtn.layoutIndex + 0.05
        btn.topPadding = nil
    else
        local idx, nextIdx = findShopOrOptionsIndex(menu)
        if idx and nextIdx then
            btn.layoutIndex = idx + (nextIdx - idx) * 0.65
            btn.topPadding = 20
        end
    end
    if menu.Layout then pcall(menu.Layout, menu) end
end

function CFG:Init()
    if GameMenuFrame and GameMenuFrame.InitButtons and not gameMenuHooked then
        gameMenuHooked = true
        hooksecurefunc(GameMenuFrame, "InitButtons", function(gm)
            if not gm or not gm.AddButton then return end
            if AIO.db and AIO.db.general and AIO.db.general.gameMenuButton == false then return end
            local ok, btn = pcall(gm.AddButton, gm, "H8A", function()
                if HideUIPanel then HideUIPanel(GameMenuFrame) end
                CFG:Toggle()
            end)
            if ok and btn then
                gameMenuBtn = btn
                C_Timer.After(0, function()
                    if gameMenuBtn == btn and btn:IsShown() then
                        positionGameMenuButton(gm, btn)
                    end
                end)
            end
        end)
    end
end

function CFG:Refresh()
    refreshAllControls()
end
