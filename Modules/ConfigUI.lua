local _, AIO = ...
local CFG = AIO:RegisterModule("ConfigUI")

local mainFrame
local pages = {}
local navButtons = {}
local activeTab = "UnitFrames"
local searchPage
local searchBox

local function styleUIFont(fs, size, flags, colorKey) return AIO.UI:StyleFont(fs, size, flags, colorKey) end
local function registerRefresh(fn) AIO.UI:RegisterRefresh(fn) end
local function refreshAllControls() AIO.UI:RefreshAllControls() end
local function makeUIButton(parent, label, w, h, onClick) return AIO.UI:CreateButton(parent, label, w, h, onClick) end
local function makeScrollPage(parent, name) return AIO.UI:MakeScrollPage(parent, name) end
local function finalizePage(sf, y) AIO.UI:FinalizePage(sf, y) end
local function addSectionHeader(parent, y, title, subtitle) return AIO.UI:AddSectionHeader(parent, y, title, subtitle) end
local function addToggle(parent, y, label, desc, getFn, setFn) return AIO.UI:AddToggle(parent, y, label, desc, getFn, setFn) end
local function addSlider(parent, y, label, minV, maxV, step, getFn, setFn, fmt) return AIO.UI:AddSlider(parent, y, label, minV, maxV, step, getFn, setFn, fmt) end
local function addDropdown(parent, y, label, choices, getFn, setFn) return AIO.UI:AddDropdown(parent, y, label, choices, getFn, setFn) end
local function closeDropdown() AIO.UI:CloseDropdown() end
local function flashSearchTarget(widget) AIO.UI:FlashSearchTarget(widget) end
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

    -- TAB 1: UNIT FRAMES (Clean Top Sub-Panes: General | Portraits | Player | Target | Target Auras)
    local pUF = AIO.UI:CreateTabbedPage(contentArea, "UnitFrames", {
        { key = "General",     label = "General" },
        { key = "Portraits",   label = "Portraits" },
        { key = "Player",      label = "Player" },
        { key = "Target",      label = "Target" },
        { key = "TargetAuras", label = "Target Auras" },
    })

    -- Sub-pane 1.1: General
    local sfUFGen = pUF.SubPages.General
    AIO.UI:SetBuildContext("UnitFrames", "General", "General", sfUFGen)
    local c = sfUFGen.Content
    local y = addSectionHeader(c, -4, "Texture & Typography", "Bar texture and typography for all H8A unit frames.")
    y = addDropdown(c, y, "Unit Frame Bar Texture", AIO.Theme.BarTextures,
        function() return AIO.db.general.barTexture or "Bar_Pixel_Tactile" end,
        function(v) AIO.db.general.barTexture = v end)
    y = addDropdown(c, y, "Unit Frame Font Mode", AIO.Theme.FontModes,
        function() return AIO.db.general.fontMode or "PixelRPG" end,
        function(v) AIO.db.general.fontMode = v end)

    y = y - 8
    y = addSectionHeader(c, y, "Bars, Health & Visual Toggles", "Power bar strip, colors, 10-heart container row & combat feedback.")
    y = addToggle(c, y, "Show Distinct Power Bar Strip", "Adds a beveled power-colored Energy/Rage/Mana/Focus bar below Health.",
        function() return AIO.db.unitFrames.showPowerBar == true end,
        function(v) AIO.db.unitFrames.showPowerBar = v end)
    y = addToggle(c, y, "Class-Colored Health Bars", "Color health bars by class/reaction instead of classic emerald green.",
        function() return AIO.db.unitFrames.classColorHealth end,
        function(v) AIO.db.unitFrames.classColorHealth = v end)
    y = addToggle(c, y, "10-Heart 8-Bit Pixel Heart Row", "Displays 10 pixel hearts beneath Player & Target frames.",
        function() return AIO.db.unitFrames.showPixelHearts ~= false end,
        function(v) AIO.db.unitFrames.showPixelHearts = v end)
    y = addToggle(c, y, "Health Damage Cutaway Trail", "Fighting-game ghost trail showing incoming damage chunks.",
        function() return AIO.db.unitFrames.damageTrail end,
        function(v) AIO.db.unitFrames.damageTrail = v end)
    y = addToggle(c, y, "Low-Health Cinematic Vignette", "Pulses a red edge glow when your health drops below 30%.",
        function() return AIO.db.unitFrames.showLowHealthVignette end,
        function(v) AIO.db.unitFrames.showLowHealthVignette = v end)

    y = y - 8
    y = addSectionHeader(c, y, "Global Scales & Castbar", "Overall scale multipliers for Player/Target, ToT/Focus & default Castbar.")
    y = addSlider(c, y, "Player & Target Scale", 0.65, 1.50, 0.05,
        function() return AIO.db.unitFrames.scale end,
        function(v) AIO.db.unitFrames.scale = v end, "%.2fx")
    y = addSlider(c, y, "Target-of-Target & Focus Scale", 0.65, 1.50, 0.05,
        function() return AIO.db.unitFrames.secondaryScale or 1.0 end,
        function(v) AIO.db.unitFrames.secondaryScale = v end, "%.2fx")
    y = addSlider(c, y, "Player Castbar Scale", 0.60, 2.00, 0.05,
        function() return AIO.db.unitFrames.castbarScale or 1.0 end,
        function(v) AIO.db.unitFrames.castbarScale = v end, "%.2fx")
    finalizePage(sfUFGen, y)

    -- Sub-pane 1.2: Portraits
    local sfUFPort = pUF.SubPages.Portraits
    AIO.UI:SetBuildContext("UnitFrames", "Portraits", "Portraits", sfUFPort)
    c = sfUFPort.Content
    y = addSectionHeader(c, -4, "Portrait Style & Pixel Filter", "Choose pixelated 2D or 3D portraits.")
    y = addDropdown(c, y, "Portrait Style", {
        { key = "2D",  label = "2D Pixel Portrait" },
        { key = "3D",  label = "3D Model" },
        { key = "Off", label = "Off" },
    }, function() return AIO.db.unitFrames.portraitStyle or "2D" end,
       function(v) AIO.db.unitFrames.portraitStyle = v end)
    y = addDropdown(c, y, "2D Portrait Pixel Filter", {
        { key = "TruePixel", label = "True Pixel" },
        { key = "GameBoy",   label = "Game Boy" },
        { key = "RetroWash", label = "Sepia 8-Bit" },
        { key = "CRTColor",  label = "Pixel CRT" },
        { key = "Clean",     label = "Smooth" },
    }, function() return AIO.db.unitFrames.portrait2DFilter or "CRTColor" end,
       function(v) AIO.db.unitFrames.portrait2DFilter = v end)
    y = addDropdown(c, y, "2D Pixel Resolution", {
        { key = 8,  label = "8x8 (Chunky)" },
        { key = 12, label = "12x12 (Retro)" },
        { key = 16, label = "16x16 (16-Bit)" },
        { key = 24, label = "24x24 (Crisp)" },
        { key = 32, label = "32x32 (Hi-Res Pixel)" },
    }, function() return AIO.db.unitFrames.portraitPixelRes or 24 end,
       function(v) AIO.db.unitFrames.portraitPixelRes = v end)

    y = y - 8
    y = addSectionHeader(c, y, "Portrait Ring & Level Badge", "Medallion ring size, X/Y placement & level badge typography.")
    y = addSlider(c, y, "Portrait Circle Ring Size", 0.60, 1.60, 0.05,
        function() return AIO.db.unitFrames.portraitRingScale or 1.0 end,
        function(v) AIO.db.unitFrames.portraitRingScale = v end, "%.2fx")
    y = addSlider(c, y, "Portrait Ring X Offset (Outward / Inward)", -40, 40, 1,
        function() return AIO.db.unitFrames.portraitRingX or 0 end,
        function(v) AIO.db.unitFrames.portraitRingX = v end, "%d px")
    y = addSlider(c, y, "Portrait Ring Y Offset (Up / Down)", -40, 40, 1,
        function() return AIO.db.unitFrames.portraitRingY or 0 end,
        function(v) AIO.db.unitFrames.portraitRingY = v end, "%d px")
    y = addSlider(c, y, "Level Badge Font Size", 6, 18, 1,
        function() return AIO.db.unitFrames.levelFontSize or 9 end,
        function(v) AIO.db.unitFrames.levelFontSize = v end, "%d pt")
    y = addSlider(c, y, "Level Badge X Offset (Outward / Inward)", -40, 40, 1,
        function() return AIO.db.unitFrames.levelBadgeX or 0 end,
        function(v) AIO.db.unitFrames.levelBadgeX = v end, "%d px")
    y = addSlider(c, y, "Level Badge Y Offset (Up / Down)", -40, 40, 1,
        function() return AIO.db.unitFrames.levelBadgeY or 0 end,
        function(v) AIO.db.unitFrames.levelBadgeY = v end, "%d px")
    y = addToggle(c, y, "Classic Round Gold Portrait Medallions", "8-bit gold portrait rings with tucked level badges.",
        function() return AIO.db.unitFrames.classicMedallion ~= false end,
        function(v) AIO.db.unitFrames.classicMedallion = v end)
    y = addToggle(c, y, "Golden Elite & Silver Rare Pixel Dragons", "Wraps the Target medallion with an 8-bit dragon on Elites, Rares & Bosses.",
        function() return AIO.db.unitFrames.showEliteDragon ~= false end,
        function(v) AIO.db.unitFrames.showEliteDragon = v end)
    finalizePage(sfUFPort, y)

    -- Sub-pane 1.3: Player Frame
    local sfUFPlayer = pUF.SubPages.Player
    AIO.UI:SetBuildContext("UnitFrames", "Player", "Player", sfUFPlayer)
    c = sfUFPlayer.Content
    y = addSectionHeader(c, -4, "Player Frame & Combo Points", "Size, typography & Combo Point bar height for your Player frame.")
    y = addSlider(c, y, "Player Frame Width", 140, 420, 4,
        function() return AIO.db.unitFrames.player.width end,
        function(v) AIO.db.unitFrames.player.width = v end, "%d px")
    y = addSlider(c, y, "Player Frame Height", 24, 84, 2,
        function() return AIO.db.unitFrames.player.height end,
        function(v) AIO.db.unitFrames.player.height = v end, "%d px")
    y = addSlider(c, y, "Player Frame Font Size", 6, 20, 1,
        function() return AIO.db.unitFrames.player.fontSize or 12 end,
        function(v) AIO.db.unitFrames.player.fontSize = v end, "%d pt")
    y = addToggle(c, y, "Show Combo Points / Class Power Pips", "Displays 8-bit crystal pips above the Player frame.",
        function() return AIO.db.unitFrames.player.showClassPower end,
        function(v) AIO.db.unitFrames.player.showClassPower = v end)
    y = addSlider(c, y, "Combo Points / Class Power Height", 6, 28, 1,
        function() return AIO.db.unitFrames.player.classPowerHeight or 10 end,
        function(v) AIO.db.unitFrames.player.classPowerHeight = v end, "%d px")
    finalizePage(sfUFPlayer, y)

    -- Sub-pane 1.4: Target Frame
    local sfUFTarget = pUF.SubPages.Target
    AIO.UI:SetBuildContext("UnitFrames", "Target", "Target", sfUFTarget)
    c = sfUFTarget.Content
    y = addSectionHeader(c, -4, "Target Frame", "Dimensions & typography for your Target unit frame.")
    y = addSlider(c, y, "Target Frame Width", 140, 420, 4,
        function() return AIO.db.unitFrames.target.width end,
        function(v) AIO.db.unitFrames.target.width = v end, "%d px")
    y = addSlider(c, y, "Target Frame Height", 24, 84, 2,
        function() return AIO.db.unitFrames.target.height end,
        function(v) AIO.db.unitFrames.target.height = v end, "%d px")
    y = addSlider(c, y, "Target Frame Font Size", 6, 20, 1,
        function() return AIO.db.unitFrames.target.fontSize or 12 end,
        function(v) AIO.db.unitFrames.target.fontSize = v end, "%d pt")
    finalizePage(sfUFTarget, y)

    -- Sub-pane 1.5: Target Auras
    local sfUFAuras = pUF.SubPages.TargetAuras
    AIO.UI:SetBuildContext("UnitFrames", "TargetAuras", "Target Auras", sfUFAuras)
    c = sfUFAuras.Content
    y = addSectionHeader(c, -4, "Target Debuffs & Buffs", "Size, anchor, X/Y offset, icons per row, max rows & combat buff filtering.")
    y = addToggle(c, y, "Show Target Debuffs & Buffs", "Displays target debuffs & buffs docked to your Target unit frame.",
        function() return AIO.db.unitFrames.target.showAuras ~= false end,
        function(v) AIO.db.unitFrames.target.showAuras = v end)
    y = addToggle(c, y, "Show Target Buffs Only Out of Combat", "Hides target buffs while in combat so only debuffs show; shows buffs again out of combat.",
        function() return AIO.db.unitFrames.target.auraBuffsOutOfCombatOnly == true end,
        function(v) AIO.db.unitFrames.target.auraBuffsOutOfCombatOnly = v end)
    y = addSlider(c, y, "Target Aura Icon Size", 14, 44, 1,
        function() return AIO.db.unitFrames.target.auraSize or 22 end,
        function(v) AIO.db.unitFrames.target.auraSize = v end, "%d px")
    y = addDropdown(c, y, "Target Aura Anchor", {
        { key = "TOPLEFT",     label = "Above Target (Left)" },
        { key = "TOPRIGHT",    label = "Above Target (Right)" },
        { key = "BOTTOMLEFT",  label = "Below Target (Left)" },
        { key = "BOTTOMRIGHT", label = "Below Target (Right)" },
        { key = "LEFT",        label = "Left of Target" },
        { key = "RIGHT",       label = "Right of Target" },
    }, function() return AIO.db.unitFrames.target.auraAnchor or "TOPLEFT" end,
       function(v) AIO.db.unitFrames.target.auraAnchor = v end)
    y = addSlider(c, y, "Target Aura X Offset", -150, 150, 1,
        function() return AIO.db.unitFrames.target.auraX or 2 end,
        function(v) AIO.db.unitFrames.target.auraX = v end, "%d px")
    y = addSlider(c, y, "Target Aura Y Offset", -150, 150, 1,
        function() return AIO.db.unitFrames.target.auraY or 8 end,
        function(v) AIO.db.unitFrames.target.auraY = v end, "%d px")
    y = addSlider(c, y, "Target Auras Per Row", 1, 12, 1,
        function() return AIO.db.unitFrames.target.auraPerLine or 6 end,
        function(v) AIO.db.unitFrames.target.auraPerLine = v end, "%d / row")
    y = addSlider(c, y, "Target Aura Max Rows", 1, 6, 1,
        function() return AIO.db.unitFrames.target.auraMaxLines or 3 end,
        function(v) AIO.db.unitFrames.target.auraMaxLines = v end, "%d rows")
    finalizePage(sfUFAuras, y)
    pages.UnitFrames = pUF

    -- TAB 2: STANDARD-PRESERVING 8-BIT NAMEPLATES (Top Sub-Panes: General | Visuals & FX)
    local pNP = AIO.UI:CreateTabbedPage(contentArea, "Nameplates", {
        { key = "General", label = "General & Scaling" },
        { key = "Visuals", label = "Pointers, Trail & Castbar" },
    })
    local sfNPGen = pNP.SubPages.General
    AIO.UI:SetBuildContext("Nameplates", "General", "General", sfNPGen)
    local cNP = sfNPGen.Content
    y = addSectionHeader(cNP, -4, "Core & Scaling", "Skins Blizzard's standard nameplates in 8-bit RPG style while keeping 100% of native buffs, debuffs, quest icons & castbars intact.")
    y = addToggle(cNP, y, "Enable 8-Bit Nameplate Styling", "Toggle ON for 8-bit borders, elite dragons, combat FX & pointers; toggle OFF anytime to restore vanilla nameplates.",
        function() return AIO.db.nameplates.enabled == true end,
        function(v) AIO.db.nameplates.enabled = v end)
    y = addSlider(cNP, y, "Nameplate Name Font Size", 4, 18, 1,
        function() return AIO.db.nameplates.fontSize or 11 end,
        function(v) AIO.db.nameplates.fontSize = v end, "%d pt")
    y = addSlider(cNP, y, "Nameplate Global Scale", 0.65, 1.60, 0.05,
        function() return AIO.db.nameplates.globalScale or 1.0 end,
        function(v) AIO.db.nameplates.globalScale = v end, "%.2fx")
    y = addSlider(cNP, y, "Active Target Nameplate Scale", 1.00, 1.50, 0.05,
        function() return AIO.db.nameplates.selectedScale or 1.15 end,
        function(v) AIO.db.nameplates.selectedScale = v end, "%.2fx")
    finalizePage(sfNPGen, y)

    local sfNPVis = pNP.SubPages.Visuals
    AIO.UI:SetBuildContext("Nameplates", "Visuals", "Visuals", sfNPVis)
    cNP = sfNPVis.Content
    y = addSectionHeader(cNP, -4, "Pointers, Trail & Castbar", "Active target indicators, damage trail & castbar skinning.")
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
    finalizePage(sfNPVis, y)
    pages.Nameplates = pNP

    -- TAB 3: DAMAGE NUMBERS (Top Sub-Panes: Arcade Mode | World Numbers | Banners & Feed)
    local pDmg = AIO.UI:CreateTabbedPage(contentArea, "CombatText", {
        { key = "Arcade",  label = "Arcade Mode" },
        { key = "World",   label = "World Numbers" },
        { key = "Banners", label = "Banners & Feed" },
    })
    local sfDmgArc = pDmg.SubPages.Arcade
    AIO.UI:SetBuildContext("CombatText", "Arcade", "Arcade Mode", sfDmgArc)
    local cDmg = sfDmgArc.Content
    y = addSectionHeader(cDmg, -4, "Arcade Minigame & Class Mode", "Left = Dmg on you, Right = Dmg on them + Arcade Combo Rank (C -> SS) & High Scores.")
    local _, locClass, isRogue, _, specInfo = AIO:GetArcadeClassInfo()
    local specLabel = specInfo and specInfo.spec or "General"
    local specSum = specInfo and specInfo.summary or "Pace, Blitz & Crowd Modifiers"
    local modeLine = isRogue
        and ("Active Class: |cFFFFF468" .. locClass .. "|r - |cFF44FF88FULL v1 SUPPORT|r (" .. specSum .. ")")
        or ("Active Class: |cFF66D9FF" .. locClass .. " (" .. specLabel .. ")|r - |cFFFFB84DBETA|r (" .. specSum .. ")")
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
    finalizePage(sfDmgArc, y)

    local sfDmgWorld = pDmg.SubPages.World
    AIO.UI:SetBuildContext("CombatText", "World", "World Numbers", sfDmgWorld)
    cDmg = sfDmgWorld.Content
    y = addSectionHeader(cDmg, -4, "World Floating Text & Filters", "Preset motion & visibility for world combat numbers.")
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
    finalizePage(sfDmgWorld, y)

    local sfDmgBan = pDmg.SubPages.Banners
    AIO.UI:SetBuildContext("CombatText", "Banners", "Banners & Feed", sfDmgBan)
    cDmg = sfDmgBan.Content
    y = addSectionHeader(cDmg, -4, "Banners, Feed & Alerts", "Combat start/victory banners, personal event feed & low-resource warnings.")
    y = addToggle(cDmg, y, "Show Personal Event Feed", "Stepped 8-bit scrolling feed for crits, dodges, parries & incoming hits.",
        function() return AIO.db.combatText.showEventFeed ~= false end,
        function(v) AIO.db.combatText.showEventFeed = v end)
    y = addToggle(cDmg, y, "Show Combat Start / End Banners", "Classic RPG '>> COMBAT! <<', '>> VICTORY! <<', '>> DRAW <<' & '>> DEFEAT! <<' banners.",
        function() return AIO.db.combatText.showCombatBanners ~= false end,
        function(v) AIO.db.combatText.showCombatBanners = v end)
    y = addToggle(cDmg, y, "Show Low Health / Resource Alerts", "Alert when health or resource drops critically low.",
        function() return AIO.db.combatText.showLowResourceAlerts ~= false end,
        function(v) AIO.db.combatText.showLowResourceAlerts = v end)
    finalizePage(sfDmgBan, y)
    pages.CombatText = pDmg

    -- TAB 4: PERSISTENT MOB INDEX & ARCADE HIGH SCORES (5 Top Sub-Panes: Solo | Solo Multi | Group | Group Multi | PvP)
    local pSc = AIO.UI:CreateTabbedPage(contentArea, "Scores", {
        { key = "Single",      label = "Solo (1v1)" },
        { key = "Multi",       label = "Solo Multi" },
        { key = "GroupSingle", label = "Group (1v1)" },
        { key = "GroupMulti",  label = "Group Multi" },
        { key = "PvP",         label = "PvP" },
    })

    local BOARD_LABELS = {
        single       = "Solo (1v1)",
        multi        = "Solo Multi (2+)",
        group_single = "Group (1v1)",
        group_multi  = "Group Multi (2+)",
        pvp          = "PvP",
    }

    local rankColors = AIO.RANK_COLORS
    local qualColors = AIO.QUALITY_COLORS
    local function fmtScore(n) return AIO:FormatScore(n) end
    local function fmtCopper(copper) return AIO:FormatCopperShort(copper) end

    local clearConfirmFrame
    local pendingClearMode
    local function showClearConfirm(mode)
        pendingClearMode = mode
        local modeLabel = BOARD_LABELS[mode] or "Solo (1v1)"
        if not clearConfirmFrame then
            local cf = CreateFrame("Frame", "H8AClearScoresConfirm", UIParent)
            cf:SetSize(340, 132)
            cf:SetPoint("CENTER")
            cf:SetFrameStrata("FULLSCREEN_DIALOG")
            cf:EnableMouse(true)
            AIO.Theme:StylePanel(cf, { accentRim = true, alpha = 1.0 })
            if UISpecialFrames then
                tinsert(UISpecialFrames, "H8AClearScoresConfirm")
            end

            local hdr = cf:CreateFontString(nil, "OVERLAY")
            hdr:SetPoint("TOP", cf, "TOP", 0, -14)
            styleUIFont(hdr, 14, "OUTLINE", "accent")
            hdr:SetText("Confirm Clear High Scores")

            local msg = cf:CreateFontString(nil, "OVERLAY")
            msg:SetPoint("TOPLEFT", cf, "TOPLEFT", 18, -42)
            msg:SetPoint("TOPRIGHT", cf, "TOPRIGHT", -18, -42)
            msg:SetJustifyH("CENTER")
            styleUIFont(msg, 11, "OUTLINE", "text")
            cf.Msg = msg

            local yesBtn = makeUIButton(cf, "Yes, Clear", 120, 26, function()
                cf:Hide()
                if pendingClearMode then
                    local lbl = BOARD_LABELS[pendingClearMode] or pendingClearMode
                    AIO:ClearScoreboard(pendingClearMode)
                    AIO:Print("Cleared " .. lbl .. " high scores.")
                    pendingClearMode = nil
                end
            end)
            yesBtn:SetPoint("BOTTOMLEFT", cf, "BOTTOMLEFT", 36, 16)
            AIO.Theme:SetBorderColor(yesBtn, 0.95, 0.28, 0.24, 1, true)

            local noBtn = makeUIButton(cf, "Cancel", 120, 26, function()
                pendingClearMode = nil
                cf:Hide()
            end)
            noBtn:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", -36, 16)

            clearConfirmFrame = cf
        end
        clearConfirmFrame.Msg:SetText("Clear all saved |cFFFFD63D" .. modeLabel .. "|r high scores?\nThis cannot be undone.")
        clearConfirmFrame:Show()
        if AIO.FX and AIO.FX.MenuPop then AIO.FX:MenuPop(clearConfirmFrame) end
    end

    local multiDetailsFrame
    local function showMultiPullDetails(entry)
        if not entry then return end
        if not multiDetailsFrame then
            local mf = CreateFrame("Frame", "H8AMultiPullDetails", UIParent)
            mf:SetSize(340, 220)
            mf:SetPoint("CENTER")
            mf:SetFrameStrata("FULLSCREEN_DIALOG")
            mf:EnableMouse(true)
            AIO.Theme:StylePanel(mf, { accentRim = true, alpha = 1.0 })
            if UISpecialFrames then
                tinsert(UISpecialFrames, "H8AMultiPullDetails")
            end

            local hdr = mf:CreateFontString(nil, "OVERLAY")
            hdr:SetPoint("TOPLEFT", mf, "TOPLEFT", 16, -14)
            hdr:SetPoint("TOPRIGHT", mf, "TOPRIGHT", -40, -14)
            hdr:SetJustifyH("LEFT")
            hdr:SetWordWrap(false)
            styleUIFont(hdr, 14, "OUTLINE", "accent")
            mf.Header = hdr

            local closeB = makeUIButton(mf, "X", 22, 22, function() mf:Hide() end)
            closeB:SetPoint("TOPRIGHT", mf, "TOPRIGHT", -10, -10)

            local sub = mf:CreateFontString(nil, "OVERLAY")
            sub:SetPoint("TOPLEFT", mf, "TOPLEFT", 16, -36)
            sub:SetPoint("TOPRIGHT", mf, "TOPRIGHT", -16, -36)
            sub:SetJustifyH("LEFT")
            styleUIFont(sub, 10, "OUTLINE", "textMuted")
            mf.Sub = sub

            local div = mf:CreateTexture(nil, "ARTWORK")
            div._aioKeep = true
            div:SetPoint("TOPLEFT", mf, "TOPLEFT", 14, -54)
            div:SetPoint("TOPRIGHT", mf, "TOPRIGHT", -14, -54)
            div:SetHeight(2)
            local p = AIO.Theme:Get()
            div:SetColorTexture(p.accent[1], p.accent[2], p.accent[3], 0.45)

            local body = mf:CreateFontString(nil, "OVERLAY")
            body:SetPoint("TOPLEFT", mf, "TOPLEFT", 18, -64)
            body:SetPoint("TOPRIGHT", mf, "TOPRIGHT", -18, -64)
            body:SetJustifyH("LEFT")
            body:SetSpacing(4)
            styleUIFont(body, 11, "OUTLINE", "text")
            mf.Body = body

            local okB = makeUIButton(mf, "Close", 100, 24, function() mf:Hide() end)
            okB:SetPoint("BOTTOM", mf, "BOTTOM", 0, 12)

            multiDetailsFrame = mf
        end

        multiDetailsFrame.Header:SetText(entry.name .. " (Multi-Kill)")
        multiDetailsFrame.Sub:SetText(string.format(
            "Best Score: |cFFFFD63D%s (%s)|r   |   Peak Pull: x%d enemies",
            fmtScore(entry.bestScore or 0), entry.bestRank or "C", entry.maxFoes or 2
        ))

        local mobs = entry.bestPullMobs or entry.lastPullMobs
        local lines = {}
        if type(mobs) == "table" and #mobs > 0 then
            local counts, order = {}, {}
            for i = 1, #mobs do
                local mn = tostring(mobs[i])
                if not counts[mn] then
                    counts[mn] = 1
                    order[#order + 1] = mn
                else
                    counts[mn] = counts[mn] + 1
                end
            end
            lines[#lines + 1] = "|cFFFFD63DMobs in this pull (" .. tostring(#mobs) .. " total):|r"
            for i = 1, #order do
                local mn = order[i]
                local cnt = counts[mn]
                if cnt > 1 then
                    lines[#lines + 1] = string.format("  - |cFFFFAE3D%dx|r %s", cnt, mn)
                else
                    lines[#lines + 1] = "  - " .. mn
                end
            end
        else
            lines[#lines + 1] = "|cFFB5A894No mob list recorded for this entry yet.|r"
            lines[#lines + 1] = "Complete another multi-pull with this enemy to record every mob in the fight."
        end
        multiDetailsFrame.Body:SetText(table.concat(lines, "\n"))
        local h = math.max(175, math.min(360, 116 + #lines * 18))
        multiDetailsFrame:SetHeight(h)
        multiDetailsFrame:Show()
        if AIO.FX and AIO.FX.MenuPop then AIO.FX:MenuPop(multiDetailsFrame) end
    end

    local function getClassColorRGB(classFile)
        if classFile then
            if C_ClassColor and C_ClassColor.GetClassColor then
                local ok, cObj = pcall(C_ClassColor.GetClassColor, classFile)
                if ok and cObj and cObj.GetRGB then
                    return cObj:GetRGB()
                end
            end
            local rc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
            if rc then return rc.r, rc.g, rc.b end
        end
        return 0.96, 0.94, 0.88
    end

    local function buildScorePane(sf, mode, hdrTitle, hdrSub, clearLabel)
        local isMultiBoard = (mode == "multi" or mode == "group_multi")
        local isPvPBoard = (mode == "pvp")
        local cSc = sf.Content
        local sy = addSectionHeader(cSc, -4, hdrTitle, hdrSub)

        local summaryFS = cSc:CreateFontString(nil, "OVERLAY")
        summaryFS:SetPoint("TOPLEFT", cSc, "TOPLEFT", 6, sy)
        styleUIFont(summaryFS, 10, "OUTLINE", "accent")

        local clearBtn = makeUIButton(cSc, clearLabel, 104, 22, function()
            showClearConfirm(mode)
        end)
        clearBtn:SetPoint("TOPRIGHT", cSc, "TOPRIGHT", -10, sy + 4)
        sy = sy - 26

        local mobFilter = ""
        local mobSort = "score"

        local mBox = CreateFrame("EditBox", "H8AMobIndexSearch_" .. mode, cSc, BackdropTemplateMixin and "BackdropTemplate" or nil)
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
        mPh:SetText(isPvPBoard and "Filter player/class..." or "Filter mob...")

        local rebuildScoreRows
        local sortBtns = {}
        local sortDefs = isPvPBoard and {
            { key = "score",   label = "Score", w = 54 },
            { key = "fastest", label = "Fast",  w = 46 },
            { key = "hits",    label = "Hits",  w = 46 },
            { key = "level",   label = "Lvl",   w = 42 },
            { key = "class",   label = "Class", w = 52 },
        } or {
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
        if isPvPBoard then
            mkCol(hdrRow,   4,  22, "#",       "LEFT")
            mkCol(hdrRow,  28, 114, "PLAYER",  "LEFT")
            mkCol(hdrRow, 144,  66, "CLASS",   "LEFT")
            mkCol(hdrRow, 212,  30, "LVL",     "CENTER")
            mkCol(hdrRow, 244,  44, "W-L",     "CENTER")
            mkCol(hdrRow, 290,  62, "SCORE",   "RIGHT")
            mkCol(hdrRow, 354,  30, "RNK",     "CENTER")
            mkCol(hdrRow, 386,  46, "FAST",    "RIGHT")
            mkCol(hdrRow, 434,  42, "HITS",    "RIGHT")
        else
            mkCol(hdrRow,   4,  24, "#",        "LEFT")
            mkCol(hdrRow,  30, 140, "ENEMY",    "LEFT")
            mkCol(hdrRow, 172,  66, "SCORE",    "RIGHT")
            mkCol(hdrRow, 240,  32, "RNK",      "CENTER")
            mkCol(hdrRow, 274,  48, "FAST",     "RIGHT")
            mkCol(hdrRow, 324,  48, "HITS",     "RIGHT")
            mkCol(hdrRow, 376, 118, "BEST LOOT","RIGHT")
        end
        sy = sy - 22

        local scoreRows = {}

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

            local sb = AIO:GetScoreboard(mode)
            local list = {}
            local totalKills, topScore, totalMobs = 0, 0, 0
            local q = strtrim(string.lower(mobFilter or ""))
            for name, e in pairs(sb) do
                if type(e) == "table" and ((e.bestScore or 0) > 0 or (e.bestLootValue or 0) > 0 or (isPvPBoard and (e.losses or 0) > 0)) then
                    totalMobs = totalMobs + 1
                    totalKills = totalKills + (e.kills or 0)
                    if (e.bestScore or 0) > topScore then topScore = e.bestScore end
                    local ename = e.name or name
                    local clsText = e.pvpClassName or e.pvpClass or ""
                    local matchQ = (q == "")
                        or (string.find(string.lower(ename), q, 1, true) ~= nil)
                        or (isPvPBoard and clsText ~= "" and string.find(string.lower(clsText), q, 1, true) ~= nil)
                    if matchQ then
                        list[#list + 1] = {
                            name = ename,
                            bestScore = e.bestScore or 0,
                            bestRank = e.bestRank or (isPvPBoard and (e.bestScore or 0) == 0 and "-" or "C"),
                            kills = e.kills or 0,
                            losses = e.losses or 0,
                            rival = e.rival == true,
                            revengeKills = e.revengeKills or 0,
                            fastestSec = e.fastestSec,
                            minHitsTaken = e.minHitsTaken,
                            maxHitsTaken = e.maxHitsTaken,
                            maxFoes = e.maxFoes,
                            bestPullMobs = e.bestPullMobs,
                            lastPullMobs = e.lastPullMobs,
                            pvpClass = e.pvpClass,
                            pvpClassName = e.pvpClassName,
                            pvpLevel = e.pvpLevel,
                            lastDate = e.lastDate,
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
            elseif mobSort == "level" then
                table.sort(list, function(a, b) return (a.pvpLevel or 0) > (b.pvpLevel or 0) end)
            elseif mobSort == "class" then
                table.sort(list, function(a, b)
                    local ca, cb = string.lower(a.pvpClassName or a.pvpClass or ""), string.lower(b.pvpClassName or b.pvpClass or "")
                    if ca ~= cb then return ca < cb end
                    return a.bestScore > b.bestScore
                end)
            elseif mobSort == "loot" then
                table.sort(list, function(a, b) return (a.bestLootValue or 0) > (b.bestLootValue or 0) end)
            elseif mobSort == "name" then
                table.sort(list, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
            else
                table.sort(list, function(a, b) return a.bestScore > b.bestScore end)
            end

            local lblPrefix = BOARD_LABELS[mode] or "Solo"
            summaryFS:SetText(string.format("%s: %d   |   Top Score: %s   |   K.O.s: %d", lblPrefix, totalMobs, fmtScore(topScore), totalKills))

            local maxShow = math.min(60, #list)
            for i = 1, maxShow do
                local e = list[i]
                local row = scoreRows[i]
                if not row then
                    row = CreateFrame(isMultiBoard and "Button" or "Frame", nil, cSc)
                    row:SetHeight(22)
                    row:SetPoint("TOPLEFT", cSc, "TOPLEFT", 4, sy - (i - 1) * 24)
                    row:SetPoint("TOPRIGHT", cSc, "TOPRIGHT", -8, sy - (i - 1) * 24)
                    row:EnableMouse(true)
                    local rbg = row:CreateTexture(nil, "BACKGROUND")
                    rbg._aioKeep = true
                    rbg:SetAllPoints(row)
                    rbg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0.08)
                    if isMultiBoard then
                        local hl = row:CreateTexture(nil, "HIGHLIGHT")
                        hl._aioKeep = true
                        hl:SetAllPoints(row)
                        hl:SetColorTexture(1.0, 0.86, 0.22, 0.14)
                        row:SetScript("OnClick", function(selfRow)
                            if selfRow._entry then showMultiPullDetails(selfRow._entry) end
                        end)
                    end
                    if isPvPBoard then
                        row.Num   = mkCol(row,   4,  22, "", "LEFT",   "accent")
                        row.Name  = mkCol(row,  28, 114, "", "LEFT",   "text")
                        row.Class = mkCol(row, 144,  66, "", "LEFT",   "text")
                        row.Level = mkCol(row, 212,  30, "", "CENTER", "accent")
                        row.WL    = mkCol(row, 244,  44, "", "CENTER", "text")
                        row.Score = mkCol(row, 290,  62, "", "RIGHT",  "accent")
                        row.Rank  = mkCol(row, 354,  30, "", "CENTER", "accent")
                        row.Time  = mkCol(row, 386,  46, "", "RIGHT",  "textMuted")
                        row.Hits  = mkCol(row, 434,  42, "", "RIGHT",  "text")
                    else
                        row.Num   = mkCol(row,   4,  24, "", "LEFT",   "accent")
                        row.Name  = mkCol(row,  30, 140, "", "LEFT",   "text")
                        row.Score = mkCol(row, 172,  66, "", "RIGHT",  "accent")
                        row.Rank  = mkCol(row, 240,  32, "", "CENTER", "accent")
                        row.Time  = mkCol(row, 274,  48, "", "RIGHT",  "textMuted")
                        row.Hits  = mkCol(row, 324,  48, "", "RIGHT",  "text")
                        row.Loot  = mkCol(row, 376, 118, "", "RIGHT",  "text")
                    end
                    row:SetScript("OnEnter", function(selfRow)
                        local d = selfRow._entry
                        if not d then return end
                        GameTooltip:SetOwner(selfRow, "ANCHOR_RIGHT")
                        if isPvPBoard then
                            local cr, cg, cb = getClassColorRGB(d.pvpClass)
                            GameTooltip:AddLine(d.name .. (d.rival and " |cFFFF4433[BOUNTY!]|r" or ""), cr, cg, cb)
                            local lvlStr = (d.pvpLevel and d.pvpLevel > 0) and ("Level " .. tostring(d.pvpLevel)) or "Level ??"
                            GameTooltip:AddLine(lvlStr .. " " .. (d.pvpClassName or d.pvpClass or "Player"), 0.92, 0.92, 0.94)
                            GameTooltip:AddLine(string.format("Record: %dW - %dL", d.kills or 0, d.losses or 0), 1, 0.86, 0.30)
                            if (d.revengeKills or 0) > 0 then
                                GameTooltip:AddLine("Revenge Kills: " .. tostring(d.revengeKills), 1.00, 0.42, 0.24)
                            end
                            if d.rival then
                                GameTooltip:AddLine("Active Rival! Defeat them for REVENGE x1.25!", 1.00, 0.30, 0.24)
                            end
                            if d.lastDate and d.lastDate ~= "" then
                                GameTooltip:AddLine("Last Fought: " .. tostring(d.lastDate), 0.72, 0.72, 0.76)
                            end
                        elseif d.bestLootLink then
                            pcall(GameTooltip.SetHyperlink, GameTooltip, d.bestLootLink)
                            GameTooltip:AddLine(" ")
                            GameTooltip:AddLine("Dropped by: " .. d.name .. " (" .. tostring(d.kills) .. " K.O.s)", 0.96, 0.82, 0.30)
                            GameTooltip:AddLine("Vendor Value: " .. fmtCopper(d.bestLootValue), 1, 0.92, 0.45)
                        else
                            GameTooltip:AddLine(d.name, 1, 0.86, 0.25)
                            GameTooltip:AddLine("K.O.s: " .. tostring(d.kills), 0.9, 0.9, 0.92)
                            GameTooltip:AddLine("No item loot recorded yet.", 0.65, 0.65, 0.68)
                        end
                        if d.maxFoes and d.maxFoes >= 2 then
                            GameTooltip:AddLine(string.format("Peak Multi-Pull: x%d enemies", d.maxFoes), 1.00, 0.68, 0.24)
                        end
                        if d.minHitsTaken ~= nil then
                            GameTooltip:AddLine(string.format("Hits Taken: %d best / %d worst", d.minHitsTaken, d.maxHitsTaken or d.minHitsTaken), 0.78, 0.84, 0.94)
                        end
                        if isMultiBoard then
                            GameTooltip:AddLine("Click to list all mobs in this pull.", 0.65, 0.92, 0.65)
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
                if isPvPBoard then
                    local cr, cg, cb = getClassColorRGB(e.pvpClass)
                    row.Name:SetText((e.rival and "|cFFFF4433[!]|r " or "") .. e.name)
                    row.Name:SetTextColor(cr, cg, cb)
                    row.Class:SetText(e.pvpClassName or e.pvpClass or "-")
                    row.Class:SetTextColor(cr, cg, cb)
                    row.Level:SetText((e.pvpLevel and e.pvpLevel > 0) and tostring(e.pvpLevel) or "??")
                    row.WL:SetText(string.format("%d-%d", e.kills or 0, e.losses or 0))
                    if e.rival then
                        row.WL:SetTextColor(1.00, 0.30, 0.24)
                    elseif (e.kills or 0) > (e.losses or 0) then
                        row.WL:SetTextColor(0.32, 0.96, 0.44)
                    else
                        row.WL:SetTextColor(0.92, 0.86, 0.42)
                    end
                else
                    local displayName = (isMultiBoard and e.maxFoes and e.maxFoes >= 2)
                        and (e.name .. " |cFFFFAE3D(x" .. e.maxFoes .. ")|r")
                        or e.name
                    row.Name:SetText(displayName)
                end
                row.Score:SetText(fmtScore(e.bestScore))
                local rc = rankColors[e.bestRank] or rankColors.C
                row.Rank:SetText(e.bestRank)
                row.Rank:SetTextColor(rc[1], rc[2], rc[3])
                row.Time:SetText(e.fastestSec and string.format("%.1fs", e.fastestSec) or "-")
                if e.minHitsTaken ~= nil then
                    row.Hits:SetText(tostring(e.minHitsTaken))
                    if e.minHitsTaken == 0 then
                        row.Hits:SetTextColor(0.32, 0.96, 0.44)
                    elseif e.minHitsTaken <= 2 then
                        row.Hits:SetTextColor(1.00, 0.84, 0.22)
                    else
                        row.Hits:SetTextColor(1.00, 0.28, 0.24)
                    end
                else
                    row.Hits:SetText("-")
                    row.Hits:SetTextColor(0.65, 0.65, 0.68)
                end
                if row.Loot then
                    if (e.bestLootValue or 0) > 0 and e.bestLootName then
                        local qc = qualColors[e.bestLootQuality] or qualColors[1]
                        row.Loot:SetText(fmtCopper(e.bestLootValue) .. " " .. e.bestLootName)
                        row.Loot:SetTextColor(qc[1], qc[2], qc[3])
                    else
                        row.Loot:SetText("-")
                        row.Loot:SetTextColor(0.55, 0.55, 0.58)
                    end
                end
                row:Show()
            end
            for i = maxShow + 1, #scoreRows do
                scoreRows[i]:Hide()
            end
            finalizePage(sf, sy - maxShow * 24 - 24)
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
    end

    AIO.UI:SetBuildContext("Scores", "Single", "Solo (1v1)", pSc.SubPages.Single)
    buildScorePane(
        pSc.SubPages.Single,
        "single",
        "Solo High Scores (1v1)",
        "Solo 1v1 duels (also shown on enemy tooltips): Best Score, Shortest Kill, Fewest Hits & Best Loot.",
        "Clear Solo"
    )
    AIO.UI:SetBuildContext("Scores", "Multi", "Solo Multi", pSc.SubPages.Multi)
    buildScorePane(
        pSc.SubPages.Multi,
        "multi",
        "Solo Multi-Kill High Scores (2+ Enemies)",
        "Solo crowd pulls & chained K.O.s. Click any row to view all mobs in that pull.",
        "Clear Multi"
    )
    AIO.UI:SetBuildContext("Scores", "GroupSingle", "Group (1v1)", pSc.SubPages.GroupSingle)
    buildScorePane(
        pSc.SubPages.GroupSingle,
        "group_single",
        "Group High Scores (1v1)",
        "Single-target fights while in a party or raid (tracked separately from solo records).",
        "Clear Group"
    )
    AIO.UI:SetBuildContext("Scores", "GroupMulti", "Group Multi", pSc.SubPages.GroupMulti)
    buildScorePane(
        pSc.SubPages.GroupMulti,
        "group_multi",
        "Group Multi-Kill High Scores (2+ Enemies)",
        "Party/raid multi-pulls & dungeon packs. Click any row to view all mobs in that pull.",
        "Clear Grp Multi"
    )
    AIO.UI:SetBuildContext("Scores", "PvP", "PvP", pSc.SubPages.PvP)
    buildScorePane(
        pSc.SubPages.PvP,
        "pvp",
        "PvP High Scores (Players)",
        "Tracks every enemy player you defeat with their Class, Level, Best Score, Fastest Kill & Hits Taken.",
        "Clear PvP"
    )
    pages.Scores = pSc

    -- TAB 5: 8-BIT STYLE & FX (Top Sub-Panes: Typography | Combat FX)
    local p2 = AIO.UI:CreateTabbedPage(contentArea, "StyleFX", {
        { key = "Typography", label = "Textures & Typography" },
        { key = "CombatFX",   label = "Combat & Visual FX" },
    })
    local sfStyleTyp = p2.SubPages.Typography
    AIO.UI:SetBuildContext("StyleFX", "Typography", "Typography", sfStyleTyp)
    local c2 = sfStyleTyp.Content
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
    finalizePage(sfStyleTyp, y)

    local sfStyleFX = p2.SubPages.CombatFX
    AIO.UI:SetBuildContext("StyleFX", "CombatFX", "Combat FX", sfStyleFX)
    c2 = sfStyleFX.Content
    y = addSectionHeader(c2, -4, "Combat & Visual FX", "Pick a quick FX preset from the dropdown or fine-tune individual effects below.")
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
    y = addSlider(c2, y, "Hit, Sinister & Eviscerate Flash/Burst Intensity", 0.00, 1.00, 0.05,
        function() return AIO.db.fx.fxIntensity ~= nil and AIO.db.fx.fxIntensity or 1.0 end,
        function(v) AIO.db.fx.fxIntensity = v end, "%.2fx")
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

    y = addSectionHeader(c2, y - 6, "8-Bit Chiptune SFX Pack (Optional)", "Synthesized retro arcade sound effects for rank-ups, finishers, high scores, and PvP bounties. Off by default.")
    y = addToggle(c2, y, "Enable 8-Bit Chiptune SFX", "Play retro chiptune sound effects on Rank Up, Finishers, New High Score, Victory/Defeat, and PvP Revenge.",
        function() return AIO.db.fx.sfxEnabled == true end,
        function(v) AIO.db.fx.sfxEnabled = v end)
    y = addDropdown(c2, y, "Chiptune SFX Audio Channel", {
        { value = "SFX",      label = "Sound Effects (SFX)" },
        { value = "Master",   label = "Master" },
        { value = "Dialog",   label = "Dialog" },
        { value = "Ambience", label = "Ambience" },
    }, function() return AIO.db.fx.sfxChannel or "SFX" end,
       function(v) AIO.db.fx.sfxChannel = v end)

    local testSfxBtn = makeUIButton(c2, "Test Chiptune SFX", 170, 26, function()
        if AIO.FX and AIO.FX.PlaySFX then
            AIO.FX:PlaySFX("high_score", true)
        end
    end)
    testSfxBtn:SetPoint("TOPLEFT", c2, "TOPLEFT", 6, y)
    y = y - 36
    finalizePage(sfStyleFX, y)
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
    AIO.UI:ClearBuildContext()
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
        local idxList = AIO.UI:GetSearchIndex()
        for i = 1, #idxList do
            local item = idxList[i]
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
                row.TabTag:SetWidth(175)
                row.TabTag:SetJustifyH("LEFT")
                row.TabTag:SetWordWrap(false)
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
                local pg = pages[item.tab]
                if item.subTab and pg and pg.SelectSubTab then
                    pg:SelectSubTab(item.subTab)
                end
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