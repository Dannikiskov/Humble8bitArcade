local _, AIO = ...

local Theme = {}
AIO.Theme = Theme

Theme.Palettes = {
    ClassicWoW8Bit = {
        label = "Classic 8-Bit Azeroth",
        subtitle = "Original WoW forged stone, bronze bevels & gold trim in 8-bit",
        bg = { 0.105, 0.092, 0.112 },
        bgAlt = { 0.155, 0.136, 0.152 },
        header = { 0.185, 0.132, 0.088 },
        border = { 0.84, 0.66, 0.28, 1.0 },
        accent = { 1.00, 0.84, 0.24 },
        accentHex = "FFD63D",
        accentSoft = { 1.00, 0.84, 0.24, 0.28 },
        text = { 1.00, 0.96, 0.86 },
        textMuted = { 0.72, 0.66, 0.56 },
        danger = { 0.94, 0.20, 0.22 },
        success = { 0.22, 0.84, 0.34 },
        health = { 0.14, 0.78, 0.24 },
        cast = { 0.98, 0.72, 0.16 },
        castUnint = { 0.68, 0.20, 0.24 },
    },
    RetroDungeon = {
        label = "8-Bit Dark Dungeon",
        subtitle = "Classic SNES/NES midnight-plum RPG box with pixel gold bevels",
        bg = { 0.055, 0.045, 0.112 },
        bgAlt = { 0.098, 0.080, 0.178 },
        header = { 0.078, 0.062, 0.148 },
        border = { 0.78, 0.62, 0.28, 1.0 },
        accent = { 0.96, 0.78, 0.30 },
        accentHex = "F5C74D",
        accentSoft = { 0.96, 0.78, 0.30, 0.25 },
        text = { 0.98, 0.95, 0.86 },
        textMuted = { 0.66, 0.62, 0.56 },
        danger = { 0.92, 0.22, 0.28 },
        success = { 0.28, 0.86, 0.44 },
        health = { 0.85, 0.18, 0.24 },
        cast = { 0.96, 0.70, 0.22 },
        castUnint = { 0.62, 0.18, 0.26 },
    },
    NESClassic = {
        label = "NES Pitch-Black",
        subtitle = "Pure 1986 Dragon Quest / FF1 black dialog box & stark white trim",
        bg = { 0.025, 0.025, 0.040 },
        bgAlt = { 0.058, 0.058, 0.088 },
        header = { 0.042, 0.042, 0.068 },
        border = { 0.96, 0.96, 0.98, 1.0 },
        accent = { 1.00, 0.86, 0.22 },
        accentHex = "FFDB38",
        accentSoft = { 1.00, 0.86, 0.22, 0.26 },
        text = { 1.00, 1.00, 1.00 },
        textMuted = { 0.68, 0.70, 0.76 },
        danger = { 1.00, 0.24, 0.28 },
        success = { 0.28, 0.96, 0.46 },
        health = { 0.92, 0.20, 0.24 },
        cast = { 1.00, 0.78, 0.20 },
        castUnint = { 0.68, 0.20, 0.28 },
    },
    ClassicBlueRPG = {
        label = "16-Bit Midnight Blue",
        subtitle = "Iconic oldschool JRPG royal-blue menu with crisp white pixel border",
        bg = { 0.045, 0.088, 0.235 },
        bgAlt = { 0.078, 0.142, 0.340 },
        header = { 0.060, 0.115, 0.290 },
        border = { 0.88, 0.91, 0.98, 1.0 },
        accent = { 1.00, 0.84, 0.28 },
        accentHex = "FFD647",
        accentSoft = { 1.00, 0.84, 0.28, 0.24 },
        text = { 0.98, 0.99, 1.00 },
        textMuted = { 0.66, 0.74, 0.90 },
        danger = { 0.98, 0.28, 0.34 },
        success = { 0.30, 0.92, 0.52 },
        health = { 0.88, 0.22, 0.28 },
        cast = { 1.00, 0.76, 0.24 },
        castUnint = { 0.64, 0.22, 0.32 },
    },
    CastlevaniaBlood = {
        label = "8-Bit Vampire Keep",
        subtitle = "Gothic 8-bit cathedral shadow, blood-ruby pixel trim & bone text",
        bg = { 0.072, 0.032, 0.052 },
        bgAlt = { 0.124, 0.052, 0.082 },
        header = { 0.098, 0.042, 0.068 },
        border = { 0.82, 0.24, 0.30, 1.0 },
        accent = { 0.96, 0.30, 0.36 },
        accentHex = "F54D5C",
        accentSoft = { 0.96, 0.30, 0.36, 0.25 },
        text = { 0.97, 0.92, 0.90 },
        textMuted = { 0.70, 0.54, 0.56 },
        danger = { 1.00, 0.20, 0.24 },
        success = { 0.36, 0.86, 0.48 },
        health = { 0.84, 0.16, 0.22 },
        cast = { 0.96, 0.38, 0.24 },
        castUnint = { 0.48, 0.16, 0.22 },
    },
    GameBoyDMG = {
        label = "Game Boy DMG",
        subtitle = "Authentic 4-shade classic pocket handheld dot-matrix olive LCD",
        bg = { 0.055, 0.135, 0.065 },
        bgAlt = { 0.105, 0.225, 0.110 },
        header = { 0.080, 0.180, 0.090 },
        border = { 0.56, 0.72, 0.12, 1.0 },
        accent = { 0.72, 0.86, 0.18 },
        accentHex = "B8DB2E",
        accentSoft = { 0.72, 0.86, 0.18, 0.25 },
        text = { 0.82, 0.92, 0.36 },
        textMuted = { 0.46, 0.62, 0.24 },
        danger = { 0.88, 0.42, 0.24 },
        success = { 0.62, 0.92, 0.24 },
        health = { 0.54, 0.76, 0.14 },
        cast = { 0.76, 0.86, 0.22 },
        castUnint = { 0.42, 0.54, 0.16 },
    },
    CryptGBC = {
        label = "Cursed 8-Bit Crypt",
        subtitle = "Retro handheld dungeon obsidian with phosphor emerald & brass",
        bg = { 0.032, 0.072, 0.050 },
        bgAlt = { 0.060, 0.124, 0.086 },
        header = { 0.046, 0.098, 0.068 },
        border = { 0.38, 0.74, 0.48, 1.0 },
        accent = { 0.56, 0.94, 0.58 },
        accentHex = "8FF094",
        accentSoft = { 0.56, 0.94, 0.58, 0.24 },
        text = { 0.90, 0.98, 0.90 },
        textMuted = { 0.54, 0.72, 0.58 },
        danger = { 0.94, 0.30, 0.30 },
        success = { 0.36, 0.96, 0.56 },
        health = { 0.26, 0.78, 0.44 },
        cast = { 0.86, 0.80, 0.32 },
        castUnint = { 0.56, 0.24, 0.28 },
    },
    DiabloTristram = {
        label = "Tristram Stone Crypt",
        subtitle = "Oldschool grimdark ironstone, forged steel & hellfire ember",
        bg = { 0.064, 0.052, 0.052 },
        bgAlt = { 0.112, 0.088, 0.084 },
        header = { 0.088, 0.070, 0.068 },
        border = { 0.64, 0.44, 0.28, 1.0 },
        accent = { 0.94, 0.48, 0.20 },
        accentHex = "F07A33",
        accentSoft = { 0.94, 0.48, 0.20, 0.24 },
        text = { 0.95, 0.90, 0.82 },
        textMuted = { 0.66, 0.58, 0.52 },
        danger = { 0.96, 0.22, 0.22 },
        success = { 0.38, 0.82, 0.44 },
        health = { 0.78, 0.18, 0.18 },
        cast = { 0.96, 0.54, 0.20 },
        castUnint = { 0.48, 0.20, 0.22 },
    },
    NocturneGrimoire = {
        label = "Nocturne Grimoire",
        subtitle = "Candlelit obsidian vellum, tarnished brass & aged parchment",
        bg = { 0.055, 0.044, 0.068 },
        bgAlt = { 0.095, 0.076, 0.112 },
        header = { 0.078, 0.062, 0.094 },
        border = { 0.38, 0.30, 0.19, 1.0 },
        accent = { 0.78, 0.61, 0.29 },
        accentHex = "C79C4A",
        accentSoft = { 0.78, 0.61, 0.29, 0.22 },
        text = { 0.93, 0.89, 0.80 },
        textMuted = { 0.60, 0.55, 0.47 },
        danger = { 0.82, 0.20, 0.24 },
        success = { 0.34, 0.72, 0.46 },
        health = { 0.64, 0.16, 0.20 },
        cast = { 0.82, 0.58, 0.22 },
        castUnint = { 0.52, 0.17, 0.22 },
    },
}

Theme.PaletteOrder = {
    "ClassicWoW8Bit",
    "RetroDungeon",
    "NESClassic",
    "ClassicBlueRPG",
    "CastlevaniaBlood",
    "GameBoyDMG",
    "CryptGBC",
    "DiabloTristram",
}

Theme.BarTextures = {
    { key = "Bar_Pixel_Tactile",  label = "8-Bit Bevel" },
    { key = "Bar_Pixel_Segments", label = "8-Bit Cells" },
    { key = "Bar_Pixel_Dither",   label = "8-Bit Dither" },
    { key = "Bar_Pixel_Blocks",   label = "8-Bit Bricks" },
    { key = "Bar_Pixel_Energy",   label = "8-Bit Potion" },
}

Theme.FontModes = {
    { key = "PixelRPG",   label = "8-Bit Pixel RPG" },
    { key = "ArcadeBold", label = "Bold Arcade 8x8" },
    { key = "Silkscreen", label = "Micro Pixel HUD (Silkscreen)" },
    { key = "Jersey10",   label = "16-Bit Action RPG (Jersey 10)" },
    { key = "VT323",      label = "CRT Arcade Terminal (VT323)" },
    { key = "Classic",    label = "Classic Smooth" },
}

local ORIG_STD_FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local ORIG_DMG_FONT = DAMAGE_TEXT_FONT or ORIG_STD_FONT
local ORIG_UNIT_FONT = UNIT_NAME_FONT or ORIG_STD_FONT
local ORIG_NP_FONT = NAMEPLATE_FONT or ORIG_STD_FONT

Theme.FontPaths = {
    PixelRPG   = AIO.MediaPath .. "PixelRPG.ttf",
    Arcade8Bit = AIO.MediaPath .. "Arcade8Bit.ttf",
    Silkscreen = AIO.MediaPath .. "Silkscreen.ttf",
    Jersey10   = AIO.MediaPath .. "Jersey10.ttf",
    VT323      = AIO.MediaPath .. "VT323.ttf",
    Classic    = ORIG_STD_FONT,
}

Theme.Font = Theme.FontPaths.PixelRPG
Theme.FontDisplay = Theme.FontPaths.Arcade8Bit
Theme.FontMono = Theme.FontPaths.PixelRPG

local themedPanels = setmetatable({}, { __mode = "k" })
local themedBars = setmetatable({}, { __mode = "k" })
local themedTexts = setmetatable({}, { __mode = "k" })
local themedFontMeta = setmetatable({}, { __mode = "k" }) -- { baseSize, rawFlags, isDisplay }
local themedWidgets = setmetatable({}, { __mode = "k" })
local origBlizzFonts = {}

local BLIZZ_BODY_FONTS = {
    "GameFontNormal", "GameFontNormalSmall", "GameFontNormalLarge", "GameFontNormalMed3",
    "GameFontHighlight", "GameFontHighlightSmall", "GameFontHighlightMedium", "GameFontHighlightLarge",
    "GameFontWhite", "GameFontWhiteSmall", "GameFontDisable", "GameFontDisableSmall",
    "SystemFont_Tiny", "SystemFont_Small", "SystemFont_Small2",
    "SystemFont_Med1", "SystemFont_Med2", "SystemFont_Med3", "SystemFont_Large",
    "SystemFont_Shadow_Small", "SystemFont_Shadow_Small2",
    "SystemFont_Shadow_Med1", "SystemFont_Shadow_Med2", "SystemFont_Shadow_Med3",
    "SystemFont_Shadow_Large", "SystemFont_Shadow_Large2",
    "SystemFont_Outline_Small", "SystemFont_Outline",
    "ChatFontNormal", "ChatFontSmall",
    "GameTooltipText", "GameTooltipTextSmall", "Tooltip_Med", "Tooltip_Small",
    "QuestFont", "QuestFontNormalSmall", "QuestFontHighlight",
    "FriendsFont_Normal", "FriendsFont_Small", "FriendsFont_UserText",
    "Game11Font", "Game12Font", "Game13Font", "Game15Font", "Game16Font", "Game18Font",
    "NumberFontNormal", "NumberFontNormalSmall", "NumberFontNormalLarge", "NumberFontNormalHuge",
    "NumberFont_Shadow_Small", "NumberFont_Shadow_Med",
    "NumberFont_Outline_Med", "NumberFont_Outline_Large", "NumberFont_Outline_Huge",
}

local BLIZZ_DISPLAY_FONTS = {
    "GameTooltipHeaderText", "Tooltip_Header",
    "QuestTitleFont", "QuestTitleFontBlackShadow",
    "ZoneTextFont", "SubZoneTextFont", "PVPInfoTextFont",
    "CombatTextFont", "ErrorFont", "WorldMapTextFont",
    "BossEmoteNormalHuge",
    "SystemFont_Huge1", "SystemFont_Huge1_Outline",
    "SystemFont_Shadow_Huge1", "SystemFont_Shadow_Huge2", "SystemFont_Shadow_Huge3",
    "Fancy16Font", "Fancy20Font", "Fancy24Font", "Fancy30Font",
}

function Theme:GetFontMode()
    return (AIO.db and AIO.db.general and AIO.db.general.fontMode) or "PixelRPG"
end

function Theme:ResolveFonts()
    local mode = self:GetFontMode()
    if mode == "Classic" then
        self.Font = self.FontPaths.Classic
        self.FontDisplay = self.FontPaths.Classic
        self.FontMono = "Fonts\\ARIALN.TTF"
        self.BodySizeMult = 1.0
        self.DisplaySizeMult = 1.0
    elseif mode == "ArcadeBold" then
        self.Font = self.FontPaths.Arcade8Bit
        self.FontDisplay = self.FontPaths.Arcade8Bit
        self.FontMono = self.FontPaths.Arcade8Bit
        self.BodySizeMult = 0.76
        self.DisplaySizeMult = 0.78
    elseif mode == "Silkscreen" then
        self.Font = self.FontPaths.Silkscreen
        self.FontDisplay = self.FontPaths.Silkscreen
        self.FontMono = self.FontPaths.Silkscreen
        self.BodySizeMult = 0.84
        self.DisplaySizeMult = 0.86
    elseif mode == "Jersey10" then
        self.Font = self.FontPaths.Jersey10
        self.FontDisplay = self.FontPaths.Jersey10
        self.FontMono = self.FontPaths.Jersey10
        self.BodySizeMult = 1.05
        self.DisplaySizeMult = 1.05
    elseif mode == "VT323" then
        self.Font = self.FontPaths.VT323
        self.FontDisplay = self.FontPaths.VT323
        self.FontMono = self.FontPaths.VT323
        self.BodySizeMult = 1.10
        self.DisplaySizeMult = 1.08
    else
        self.Font = self.FontPaths.PixelRPG
        self.FontDisplay = self.FontPaths.Arcade8Bit
        self.FontMono = self.FontPaths.PixelRPG
        self.BodySizeMult = 0.88
        self.DisplaySizeMult = 0.80
    end
end

local function computeFontFlags(rawFlags, isDisplay)
    local mode = Theme:GetFontMode()
    local mono = (mode ~= "Classic") and (AIO.db and AIO.db.general and AIO.db.general.monochromeFont == true)
    local base = rawFlags or "OUTLINE"
    if isDisplay and base ~= "" then
        base = "THICKOUTLINE"
    elseif isDisplay then
        base = "OUTLINE"
    end
    if mono then
        if base == "" then return "MONOCHROME" end
        if not string.find(base, "MONOCHROME", 1, true) then
            return "MONOCHROME, " .. base
        end
    end
    return base
end

function Theme:ApplyGlobalFonts()
    -- Standalone Unit Frames + Damage Numbers fork: resolve our own 8-bit fonts + floating damage font only.
    -- NEVER modify Blizzard's Spellbook, Chat, Quest, or UI fonts!
    self:ResolveFonts()
    if AIO.db and AIO.db.combatText and AIO.db.combatText.enabled ~= false then
        _G.DAMAGE_TEXT_FONT = self.FontDisplay
    else
        _G.DAMAGE_TEXT_FONT = ORIG_DMG_FONT
    end
end

local crtOverlayFrame

function Theme:UpdateFullScreenCRT()
    local want = AIO.db and AIO.db.general and AIO.db.general.fullScreenCRT == true
    if not want then
        if crtOverlayFrame then crtOverlayFrame:Hide() end
        return
    end
    if not crtOverlayFrame then
        crtOverlayFrame = CreateFrame("Frame", "Humble8BitCRTOverlay", UIParent)
        crtOverlayFrame:SetAllPoints(UIParent)
        crtOverlayFrame:SetFrameStrata("BACKGROUND")
        crtOverlayFrame:SetFrameLevel(1)
        crtOverlayFrame:EnableMouse(false)

        local scan = crtOverlayFrame:CreateTexture(nil, "BACKGROUND")
        scan._aioKeep = true
        scan:SetAllPoints(crtOverlayFrame)
        scan:SetTexture(self:Media("Panel_Scanlines"), "REPEAT", "REPEAT")
        scan:SetHorizTile(true)
        scan:SetVertTile(true)
        scan:SetAlpha(0.24)

        local edge = crtOverlayFrame:CreateTexture(nil, "BORDER")
        edge._aioKeep = true
        edge:SetAllPoints(crtOverlayFrame)
        edge:SetTexture(self:Media("FX_CRTBezel"))
        edge:SetVertexColor(1, 1, 1, 0.85)
    end
    crtOverlayFrame:Show()
end

function Theme:Init()
    self:UpdatePixelScale()
    self:ApplyGlobalFonts()
    self:UpdateFullScreenCRT()
end

function Theme:UpdatePixelScale()
    local _, screenH = GetPhysicalScreenSize()
    local uiScale = UIParent and UIParent:GetEffectiveScale() or 1
    if screenH and screenH > 0 and uiScale > 0 then
        self.pixel = 768 / screenH / uiScale
    else
        self.pixel = 1
    end
end

function Theme:Px(n)
    n = n or 1
    if PixelUtil and PixelUtil.GetNearestPixelSize then
        return PixelUtil.GetNearestPixelSize(n, UIParent:GetEffectiveScale(), n)
    end
    return (self.pixel or 1) * n
end

function Theme:Get()
    local key = AIO.db and AIO.db.general and AIO.db.general.theme or "ClassicWoW8Bit"
    return self.Palettes[key] or self.Palettes.ClassicWoW8Bit
end

function Theme:GetAccentHex()
    return self:Get().accentHex or "FFD63D"
end

function Theme:GetBarTexture()
    local key = AIO.db and AIO.db.general and AIO.db.general.barTexture or "Bar_Pixel_Tactile"
    return AIO.MediaPath .. key
end

function Theme:Media(name)
    return AIO.MediaPath .. name
end

function Theme:SetTheme(key)
    if not self.Palettes[key] then return end
    AIO.db.general.theme = key
    self:Broadcast()
end

function Theme:SetBarTexture(key)
    AIO.db.general.barTexture = key
    self:Broadcast()
end

function Theme:SetFontMode(modeKey)
    AIO.db.general.fontMode = modeKey
    self:Broadcast()
end

-------------------------------------------------------------------------------
-- Authentic 8-Bit Multi-Ring RPG Dialog Box Builder (Live-Themed!)
-------------------------------------------------------------------------------
local function setBevelBorder(frame, bc, ba, recessed)
    if not frame or not frame._aioBorders then return end
    if recessed then
        -- Carved-in recessed trough (dark top/left shadow, lit bottom/right inner lip!)
        frame._aioBorders[1]:SetColorTexture(bc[1] * 0.34, bc[2] * 0.34, bc[3] * 0.34, ba)
        frame._aioBorders[3]:SetColorTexture(bc[1] * 0.38, bc[2] * 0.38, bc[3] * 0.38, ba)
        frame._aioBorders[2]:SetColorTexture(math.min(1, bc[1] * 1.15), math.min(1, bc[2] * 1.15), math.min(1, bc[3] * 1.15), ba)
        frame._aioBorders[4]:SetColorTexture(math.min(1, bc[1] * 1.10), math.min(1, bc[2] * 1.10), math.min(1, bc[3] * 1.10), ba)
    else
        -- Raised 3D tactile pixel bevel (sunlit bright top/left, deep bronze/iron bottom/right!)
        frame._aioBorders[1]:SetColorTexture(math.min(1, bc[1] * 1.28), math.min(1, bc[2] * 1.28), math.min(1, bc[3] * 1.28), ba)
        frame._aioBorders[3]:SetColorTexture(math.min(1, bc[1] * 1.20), math.min(1, bc[2] * 1.20), math.min(1, bc[3] * 1.20), ba)
        frame._aioBorders[2]:SetColorTexture(bc[1] * 0.52, bc[2] * 0.52, bc[3] * 0.52, ba)
        frame._aioBorders[4]:SetColorTexture(bc[1] * 0.58, bc[2] * 0.58, bc[3] * 0.58, ba)
    end
end

local function applyPanelPalette(frame, opts)
    local p = Theme:Get()
    local globalAlpha = (AIO.db and AIO.db.general and AIO.db.general.panelAlpha) or 1.0
    local optAlpha = opts and opts.alpha
    local alpha
    if optAlpha ~= nil and optAlpha <= 0 then
        alpha = 0
    elseif opts and opts.forceAlpha ~= nil then
        alpha = opts.forceAlpha
    elseif optAlpha ~= nil and optAlpha < 0.75 then
        -- Preserve intentionally translucent overlays (Mover boxes, Keybind hover, etc.)
        alpha = optAlpha
    elseif optAlpha ~= nil then
        -- Normal window panel: follow globalAlpha (default 1.0 solid opaque cartridge!)
        alpha = math.min(1.0, math.max(0, globalAlpha * (optAlpha / 0.94)))
    else
        alpha = globalAlpha
    end
    local bgCol = (opts and opts.alt) and p.bgAlt or ((opts and opts.header) and p.header or p.bg)
    local useStone = (AIO.db and AIO.db.general and AIO.db.general.stoneTexture ~= false) and not (opts and opts.noStone)

    if frame._aioBg then
        if alpha <= 0 or (opts and opts.noBg) then
            frame._aioBg:Hide()
        else
            frame._aioBg:SetTexture(Theme:Media(useStone and "Panel_Stone8Bit" or "Panel_PixelRP"))
            frame._aioBg:SetVertexColor(bgCol[1], bgCol[2], bgCol[3], alpha)
            frame._aioBg:Show()
        end
    end
    if frame._aioScanlines then
        local showScan = (AIO.db and AIO.db.general and AIO.db.general.scanlines ~= false) and not (opts and opts.noScanlines)
        frame._aioScanlines:SetShown(showScan)
    end
    if frame._aioTopSheen then
        local a = (opts and opts.accentRim) and 0.95 or 0.48
        local c = (opts and opts.accentRim) and p.accent or { 1.0, 0.98, 0.90 }
        frame._aioTopSheen:SetColorTexture(c[1], c[2], c[3], a)
    end
    if frame._aioBorders and not frame._aioCustomBorder then
        local bc = (opts and opts.accentBorder) and p.accent or p.border
        local ba = (opts and opts.accentBorder) and 1.0 or (bc[4] or 1.0)
        setBevelBorder(frame, bc, ba, opts and opts.recessed == true)
    end
    if frame._aioCorners then
        local showC = (AIO.db and AIO.db.general and AIO.db.general.ornateCorners ~= false)
        for i = 1, 4 do
            frame._aioCorners[i]:SetTexture(Theme:Media(useStone and "Border_TactileCorner" or "Border_PixelCorner"))
            if useStone then
                frame._aioCorners[i]:SetVertexColor(1, 1, 1, 1)
            else
                frame._aioCorners[i]:SetVertexColor(p.accent[1], p.accent[2], p.accent[3], 1.0)
            end
            frame._aioCorners[i]:SetShown(showC)
        end
    end
    if frame._aioShadow then
        local show = not (AIO.db and AIO.db.general and AIO.db.general.showShadows == false)
        if opts and opts.noShadow then show = false end
        frame._aioShadow:SetShown(show)
    end
end

function Theme:StylePanel(frame, opts)
    opts = opts or {}
    if not frame._aioBg then
        -- Layer 0: Chunky 4x4 Bayer-Dithered 8-Bit RPG Dialog Slate
        local bg = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
        bg._aioKeep = true
        bg:SetAllPoints(frame)
        bg:SetTexture(self:Media("Panel_PixelRP"))
        if bg.SetSnapToPixelGrid then
            bg:SetSnapToPixelGrid(false)
            bg:SetTexelSnappingBias(0)
        end
        frame._aioBg = bg

        local px = self:Px(1)
        local isMajor = (opts.ornate or opts.accentRim or opts.accentBorder)
        local borderThick = self:Px(opts.borderSize or (isMajor and 3 or 2))

        -- Layer 0.5: Authentic Retro CRT Pixel Scanlines on major RPG windows
        if isMajor and not opts.noScanlines then
            local scan = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
            scan._aioKeep = true
            scan:SetAllPoints(frame)
            scan:SetTexture(self:Media("Panel_Scanlines"), "REPEAT", "REPEAT")
            scan:SetHorizTile(true)
            scan:SetVertTile(true)
            scan:SetAlpha(0.55)
            frame._aioScanlines = scan
        end

        -- Ring 1: Thick Outer Pitch-Black NES Pixel Cutout
        local outPad = px * (isMajor and 2 or 1)
        local oTop = frame:CreateTexture(nil, "BORDER", nil, 3)
        local oBot = frame:CreateTexture(nil, "BORDER", nil, 3)
        local oLeft = frame:CreateTexture(nil, "BORDER", nil, 3)
        local oRight = frame:CreateTexture(nil, "BORDER", nil, 3)
        oTop._aioKeep, oBot._aioKeep, oLeft._aioKeep, oRight._aioKeep = true, true, true, true
        oTop:SetColorTexture(0.01, 0.01, 0.02, 1); oBot:SetColorTexture(0.01, 0.01, 0.02, 1)
        oLeft:SetColorTexture(0.01, 0.01, 0.02, 1); oRight:SetColorTexture(0.01, 0.01, 0.02, 1)

        oTop:SetPoint("TOPLEFT", frame, "TOPLEFT", -outPad, outPad)
        oTop:SetPoint("TOPRIGHT", frame, "TOPRIGHT", outPad, outPad)
        oTop:SetHeight(outPad)

        oBot:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -outPad, -outPad)
        oBot:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", outPad, -outPad)
        oBot:SetHeight(outPad)

        oLeft:SetPoint("TOPLEFT", frame, "TOPLEFT", -outPad, outPad)
        oLeft:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -outPad, -outPad)
        oLeft:SetWidth(outPad)

        oRight:SetPoint("TOPRIGHT", frame, "TOPRIGHT", outPad, outPad)
        oRight:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", outPad, -outPad)
        oRight:SetWidth(outPad)

        -- Ring 2: Chunky 3px Beveled 8-Bit Cartridge Pixel Wall
        local top = frame:CreateTexture(nil, "BORDER", nil, 5)
        local bot = frame:CreateTexture(nil, "BORDER", nil, 5)
        local left = frame:CreateTexture(nil, "BORDER", nil, 5)
        local right = frame:CreateTexture(nil, "BORDER", nil, 5)
        top._aioKeep, bot._aioKeep, left._aioKeep, right._aioKeep = true, true, true, true

        top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
        top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
        top:SetHeight(borderThick)

        bot:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
        bot:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
        bot:SetHeight(borderThick)

        left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
        left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
        left:SetWidth(borderThick)

        right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
        right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
        right:SetWidth(borderThick)

        frame._aioBorders = { top, bot, left, right }

        -- Ring 3: Authentic NES/SNES 2px Inner Pitch-Black Trench (iconic Dragon Quest / FF double border!)
        if isMajor then
            local trench = px * 2
            local iTop = frame:CreateTexture(nil, "BORDER", nil, 6)
            local iBot = frame:CreateTexture(nil, "BORDER", nil, 6)
            local iLeft = frame:CreateTexture(nil, "BORDER", nil, 6)
            local iRight = frame:CreateTexture(nil, "BORDER", nil, 6)
            iTop._aioKeep, iBot._aioKeep, iLeft._aioKeep, iRight._aioKeep = true, true, true, true
            iTop:SetColorTexture(0.02, 0.01, 0.04, 1); iBot:SetColorTexture(0.02, 0.01, 0.04, 1)
            iLeft:SetColorTexture(0.02, 0.01, 0.04, 1); iRight:SetColorTexture(0.02, 0.01, 0.04, 1)

            iTop:SetPoint("TOPLEFT", frame, "TOPLEFT", borderThick, -borderThick)
            iTop:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -borderThick, -borderThick)
            iTop:SetHeight(trench)

            iBot:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", borderThick, borderThick)
            iBot:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -borderThick, borderThick)
            iBot:SetHeight(trench)

            iLeft:SetPoint("TOPLEFT", frame, "TOPLEFT", borderThick, -borderThick)
            iLeft:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", borderThick, borderThick)
            iLeft:SetWidth(trench)

            iRight:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -borderThick, -borderThick)
            iRight:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -borderThick, borderThick)
            iRight:SetWidth(trench)
        end

        -- Ring 4: Crisp top inner pixel glint
        if not opts.noSheen then
            local inset = borderThick + (isMajor and (px * 2) or 0)
            local sheen = frame:CreateTexture(nil, "BORDER", nil, 7)
            sheen._aioKeep = true
            sheen:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
            sheen:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -inset, -inset)
            sheen:SetHeight(px)
            frame._aioTopSheen = sheen
        end

        -- Chunky Stair-Stepped 8-Bit NES RPG Pixel Corners!
        if (opts.ornate or opts.accentRim) and not opts.noCorners then
            local cSize = opts.cornerSize or 16
            local cTex = self:Media("Border_PixelCorner")
            local tl = frame:CreateTexture(nil, "OVERLAY", nil, 4)
            local tr = frame:CreateTexture(nil, "OVERLAY", nil, 4)
            local bl = frame:CreateTexture(nil, "OVERLAY", nil, 4)
            local br = frame:CreateTexture(nil, "OVERLAY", nil, 4)
            tl._aioKeep, tr._aioKeep, bl._aioKeep, br._aioKeep = true, true, true, true

            tl:SetTexture(cTex); tl:SetSize(cSize, cSize); tl:SetPoint("TOPLEFT", frame, "TOPLEFT", -3, 3); tl:SetTexCoord(0, 1, 0, 1)
            tr:SetTexture(cTex); tr:SetSize(cSize, cSize); tr:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 3, 3); tr:SetTexCoord(1, 0, 0, 1)
            bl:SetTexture(cTex); bl:SetSize(cSize, cSize); bl:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -3, -3); bl:SetTexCoord(0, 1, 1, 0)
            br:SetTexture(cTex); br:SetSize(cSize, cSize); br:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 3, -3); br:SetTexCoord(1, 0, 1, 0)

            frame._aioCorners = { tl, tr, bl, br }
        end

        -- Hard opaque 8-bit RPG pixel block shadow (zero blur!)
        if not opts.noShadow then
            local shadow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
            shadow._aioKeep = true
            local off = opts.shadowPad or 5
            shadow:SetPoint("TOPLEFT", frame, "TOPLEFT", off, -off)
            shadow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", off, -off)
            shadow:SetColorTexture(0.01, 0.01, 0.02, 0.90)
            frame._aioShadow = shadow
        end
    end

    frame._aioPanelOpts = opts
    themedPanels[frame] = opts
    applyPanelPalette(frame, opts)
    return frame
end

function Theme:SetBorderColor(frame, r, g, b, a, persistCustom, recessed)
    if not frame or not frame._aioBorders then return end
    if persistCustom ~= nil then
        frame._aioCustomBorder = persistCustom
    end
    local safeA = (a == nil) and 1 or a
    if type(r) == "number" and type(g) == "number" and type(b) == "number" and not AIO.AnySecret(r, g, b) then
        setBevelBorder(frame, { r, g, b }, safeA, recessed == true)
    else
        for i = 1, 4 do
            pcall(frame._aioBorders[i].SetColorTexture, frame._aioBorders[i], r, g, b, safeA)
        end
    end
end

function Theme:StyleStatusBar(bar, customTex)
    local tex = customTex or self:GetBarTexture()
    bar:SetStatusBarTexture(tex)
    local sbTex = bar:GetStatusBarTexture()
    if sbTex then
        sbTex._aioKeep = true
        if sbTex.SetSnapToPixelGrid then
            sbTex:SetSnapToPixelGrid(false)
            sbTex:SetTexelSnappingBias(0)
        end
    end
    if not customTex then
        themedBars[bar] = true
    end
    return bar
end

function Theme:StyleFont(fs, size, flags, colorKey)
    self:ResolveFonts()
    local scale = (AIO.db and AIO.db.general and AIO.db.general.fontSizeScale) or 1.0
    local base = size or 12
    local rawFlags = flags or "OUTLINE"
    local fl = computeFontFlags(rawFlags, false)
    local mult = self.BodySizeMult or 0.88
    local finalSize = math.max(5, math.floor(base * mult * scale + 0.5))
    fs:SetFont(self.Font, finalSize, fl)
    fs:SetShadowColor(0.02, 0.01, 0.04, 1.0)
    fs:SetShadowOffset(2, -2)
    themedFontMeta[fs] = { base, rawFlags, false }
    if colorKey then
        themedTexts[fs] = colorKey
        local p = self:Get()
        local c = p[colorKey] or p.text
        fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    else
        themedTexts[fs] = nil
    end
    return fs
end

-- Bold Retro 8-Bit Arcade Display Font (chunky NES headers, HP/Energy counters, banners!)
function Theme:StyleDisplayFont(fs, size, flags, colorKey)
    self:ResolveFonts()
    local scale = (AIO.db and AIO.db.general and AIO.db.general.fontSizeScale) or 1.0
    local base = size or 15
    local rawFlags = flags or "OUTLINE"
    local fl = computeFontFlags(rawFlags, true)
    local mult = self.DisplaySizeMult or 0.80
    local finalSize = math.max(6, math.floor(base * mult * scale + 0.5))
    fs:SetFont(self.FontDisplay, finalSize, fl)
    fs:SetShadowColor(0.02, 0.01, 0.04, 1.0)
    fs:SetShadowOffset(2, -2)
    themedFontMeta[fs] = { base, rawFlags, true }
    if colorKey then
        themedTexts[fs] = colorKey
        local p = self:Get()
        local c = p[colorKey] or p.accent
        fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    else
        themedTexts[fs] = nil
    end
    return fs
end

-------------------------------------------------------------------------------
-- 8-Bit Retro RPG Widget Factories (with Classic Pointing Gauntlet Cursor!)
-------------------------------------------------------------------------------
function Theme:CreateButton(parent, label, width, height, onClick)
    local w = width or 120
    local h = height or 26
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(w, h)
    self:StylePanel(btn, { alt = true, noShadow = true, borderSize = 2 })

    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl._aioKeep = true
    hl:SetAllPoints(btn)
    hl:SetTexture(self:Media("Button_Highlight"))
    local p = self:Get()
    hl:SetVertexColor(p.accent[1], p.accent[2], p.accent[3], 0.55)
    btn._aioHighlight = hl

    -- Classic 8-Bit RPG Pointing Gauntlet Hand Cursor on hover for standard/wide buttons!
    local showHand = (w >= 86)
    local hand
    if showHand then
        hand = btn:CreateTexture(nil, "OVERLAY", nil, 6)
        hand._aioKeep = true
        hand:SetSize(16, 16)
        hand:SetPoint("LEFT", btn, "LEFT", 4, 0)
        hand:SetTexture(self:Media("Icon_CursorHand"))
        hand:Hide()
        btn._aioHoverHand = hand
    end

    btn._aioTextPadL = showHand and 14 or 4
    local fs = btn:CreateFontString(nil, "OVERLAY")
    fs:SetPoint("LEFT", btn, "LEFT", btn._aioTextPadL, 0)
    fs:SetPoint("RIGHT", btn, "RIGHT", -4, 0)
    fs:SetJustifyH("CENTER")
    fs:SetWordWrap(false)
    self:StyleFont(fs, 12, "OUTLINE", "text")
    fs:SetText(label or "")
    btn.Text = fs

    btn:SetScript("OnEnter", function(selfBtn)
        local pal = Theme:Get()
        Theme:SetBorderColor(selfBtn, pal.accent[1], pal.accent[2], pal.accent[3], 1, nil, false)
        if selfBtn._aioHighlight then
            selfBtn._aioHighlight:SetVertexColor(pal.accent[1], pal.accent[2], pal.accent[3], 0.55)
        end
        if selfBtn._aioHoverHand and not selfBtn._aioHideHoverHand then
            selfBtn._aioHoverHand:Show()
        end
    end)
    btn:SetScript("OnLeave", function(selfBtn)
        local pal = Theme:Get()
        local bc = selfBtn._aioActive and pal.accent or pal.border
        Theme:SetBorderColor(selfBtn, bc[1], bc[2], bc[3], bc[4] or 1.0, nil, false)
        if selfBtn._aioHoverHand then selfBtn._aioHoverHand:Hide() end
        if selfBtn._aioBg then
            selfBtn._aioBg:SetVertexColor(pal.bgAlt[1], pal.bgAlt[2], pal.bgAlt[3], 1.0)
        end
        if selfBtn.Text then
            local padL = selfBtn._aioTextPadL or 4
            selfBtn.Text:ClearAllPoints()
            selfBtn.Text:SetPoint("LEFT", selfBtn, "LEFT", padL, 0)
            selfBtn.Text:SetPoint("RIGHT", selfBtn, "RIGHT", -4, 0)
        end
    end)
    -- TRUE TACTILE 8-BIT KEYCAP PRESS: inverts 3D pixel bevel inward + shifts label (+2,-2) + mechanical click!
    btn:SetScript("OnMouseDown", function(selfBtn)
        local pal = Theme:Get()
        local bc = selfBtn._aioActive and pal.accent or pal.border
        Theme:SetBorderColor(selfBtn, bc[1], bc[2], bc[3], 1.0, nil, true)
        if selfBtn._aioBg then
            selfBtn._aioBg:SetVertexColor(pal.bg[1] * 0.78, pal.bg[2] * 0.78, pal.bg[3] * 0.78, 1.0)
        end
        if selfBtn.Text then
            local padL = selfBtn._aioTextPadL or 4
            selfBtn.Text:ClearAllPoints()
            selfBtn.Text:SetPoint("LEFT", selfBtn, "LEFT", padL + 2, -2)
            selfBtn.Text:SetPoint("RIGHT", selfBtn, "RIGHT", -2, -2)
        end
    end)
    btn:SetScript("OnMouseUp", function(selfBtn)
        local pal = Theme:Get()
        local hovered = (selfBtn.IsMouseOver and selfBtn:IsMouseOver()) or false
        local bc = (hovered or selfBtn._aioActive) and pal.accent or pal.border
        Theme:SetBorderColor(selfBtn, bc[1], bc[2], bc[3], 1.0, nil, false)
        if selfBtn._aioBg then
            selfBtn._aioBg:SetVertexColor(pal.bgAlt[1], pal.bgAlt[2], pal.bgAlt[3], 1.0)
        end
        if selfBtn.Text then
            local padL = selfBtn._aioTextPadL or 4
            selfBtn.Text:ClearAllPoints()
            selfBtn.Text:SetPoint("LEFT", selfBtn, "LEFT", padL, 0)
            selfBtn.Text:SetPoint("RIGHT", selfBtn, "RIGHT", -4, 0)
        end
    end)
    if onClick then
        btn:SetScript("OnClick", function(selfBtn, mouseBtn)
            pcall(PlaySound, SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
            onClick(selfBtn, mouseBtn)
        end)
    end
    return btn
end

function Theme:CreateToggle(parent, label, desc, getVal, setVal)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(500, desc and 44 or 28)

    local hand = row:CreateTexture(nil, "OVERLAY")
    hand._aioKeep = true
    hand:SetSize(14, 14)
    hand:SetPoint("LEFT", row, "LEFT", -2, 0)
    hand:SetTexture(self:Media("Icon_CursorHand"))
    hand:Hide()

    local box = CreateFrame("Frame", nil, row)
    box:SetSize(38, 20)
    box:SetPoint("LEFT", row, "LEFT", 14, 0)
    self:StylePanel(box, { alt = true, noShadow = true, noSheen = true, borderSize = 2 })
    box._aioCustomBorder = true

    local chkIcon = box:CreateTexture(nil, "OVERLAY")
    chkIcon._aioKeep = true
    chkIcon:SetSize(14, 14)
    chkIcon:SetPoint("LEFT", box, "LEFT", 3, 0)
    chkIcon:SetTexture(self:Media("Icon_Check"))

    local stateFS = box:CreateFontString(nil, "OVERLAY")
    stateFS:SetPoint("RIGHT", box, "RIGHT", -4, 0)
    self:StyleFont(stateFS, 9, "OUTLINE", "accent")

    local lbl = row:CreateFontString(nil, "OVERLAY")
    lbl:SetPoint("LEFT", box, "RIGHT", 10, desc and 7 or 0)
    lbl:SetWidth(438)
    lbl:SetJustifyH("LEFT")
    self:StyleFont(lbl, 12, "OUTLINE", "text")
    lbl:SetText(label)

    if desc then
        local sub = row:CreateFontString(nil, "OVERLAY")
        sub:SetPoint("TOPLEFT", lbl, "BOTTOMLEFT", 0, -2)
        sub:SetWidth(438)
        sub:SetJustifyH("LEFT")
        sub:SetWordWrap(true)
        self:StyleFont(sub, 10, "", "textMuted")
        sub:SetText(desc)
    end

    local function sync()
        local on = getVal()
        local p = Theme:Get()
        if on then
            chkIcon:Show()
            stateFS:ClearAllPoints()
            stateFS:SetPoint("RIGHT", box, "RIGHT", -3, 0)
            stateFS:SetText("ON")
            stateFS:SetTextColor(p.success[1], p.success[2], p.success[3], 1)
            Theme:SetBorderColor(box, p.accent[1], p.accent[2], p.accent[3], 1, true)
        else
            chkIcon:Hide()
            stateFS:ClearAllPoints()
            stateFS:SetPoint("CENTER", box, "CENTER", 0, 0)
            stateFS:SetText("OFF")
            stateFS:SetTextColor(0.55, 0.52, 0.58, 0.9)
            Theme:SetBorderColor(box, p.border[1], p.border[2], p.border[3], 0.75, true)
        end
    end

    row:SetScript("OnEnter", function() hand:Show() end)
    row:SetScript("OnLeave", function() hand:Hide() end)

    row.Sync = sync
    themedWidgets[row] = true
    row:SetScript("OnClick", function()
        setVal(not getVal())
        sync()
        PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
    end)
    sync()
    return row
end

function Theme:CreateSlider(parent, label, minV, maxV, step, getVal, setVal, fmt)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(490, 46)

    local lbl = holder:CreateFontString(nil, "OVERLAY")
    lbl:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
    self:StyleFont(lbl, 12, "OUTLINE", "text")
    lbl:SetText(label)

    local valFS = holder:CreateFontString(nil, "OVERLAY")
    valFS:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, 0)
    self:StyleDisplayFont(valFS, 12, "OUTLINE", "accent")

    local slider = CreateFrame("Slider", nil, holder, BackdropTemplateMixin and "BackdropTemplate" or nil)
    slider:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -21)
    slider:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, -21)
    slider:SetHeight(16)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(minV, maxV)
    slider:SetValueStep(step or 1)
    slider:SetObeyStepOnDrag(true)
    self:StylePanel(slider, { alt = true, noShadow = true, noSheen = true, borderSize = 2 })

    local fill = slider:CreateTexture(nil, "ARTWORK")
    fill._aioKeep = true
    fill:SetPoint("TOPLEFT", slider, "TOPLEFT", 2, -2)
    fill:SetPoint("BOTTOMLEFT", slider, "BOTTOMLEFT", 2, 2)
    fill:SetTexture(self:GetBarTexture())

    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb._aioKeep = true
    thumb:SetSize(16, 18)
    thumb:SetTexture(self:Media("Slider_Thumb_Pixel"))
    slider:SetThumbTexture(thumb)

    local function updateVisual(v)
        local p = Theme:Get()
        fill:SetTexture(Theme:GetBarTexture())
        fill:SetVertexColor(p.accent[1], p.accent[2], p.accent[3], 0.94)
        local pct = (maxV > minV) and ((v - minV) / (maxV - minV)) or 0
        pct = math.max(0, math.min(1, pct))
        local sw = slider:GetWidth()
        if not sw or sw < 10 then sw = 488 end
        fill:SetWidth(math.max(1, (sw - 4) * pct))
        if fmt then
            valFS:SetText(string.format(fmt, v))
        elseif step and step < 1 then
            valFS:SetText(string.format("%.2f", v))
        else
            valFS:SetText(string.format("%d", math.floor(v + 0.5)))
        end
    end

    local cur = getVal() or minV
    slider:SetValue(cur)
    updateVisual(cur)

    slider:SetScript("OnSizeChanged", function() updateVisual(slider:GetValue()) end)
    slider:SetScript("OnShow", function() updateVisual(slider:GetValue()) end)
    slider:SetScript("OnValueChanged", function(_, v, userInput)
        if step and step > 0 then
            v = math.floor((v / step) + 0.5) * step
        end
        updateVisual(v)
        if userInput then setVal(v) end
    end)

    holder.Sync = function()
        local v = getVal() or minV
        slider:SetValue(v)
        updateVisual(v)
    end
    themedWidgets[holder] = true
    return holder
end

function Theme:Broadcast()
    self:UpdatePixelScale()
    self:ApplyGlobalFonts()
    self:UpdateFullScreenCRT()

    local p = self:Get()
    local barTex = self:GetBarTexture()
    local scale = (AIO.db and AIO.db.general and AIO.db.general.fontSizeScale) or 1.0

    for frame, opts in pairs(themedPanels) do
        applyPanelPalette(frame, opts)
    end
    for bar in pairs(themedBars) do
        if bar.SetStatusBarTexture then
            bar:SetStatusBarTexture(barTex)
        end
    end
    for fs, info in pairs(themedFontMeta) do
        if fs.SetFont then
            local isDisp = info[3] == true
            local mult = isDisp and (self.DisplaySizeMult or 0.80) or (self.BodySizeMult or 0.88)
            local fontPath = isDisp and self.FontDisplay or self.Font
            local finalSize = math.max(isDisp and 6 or 5, math.floor(info[1] * mult * scale + 0.5))
            local fl = computeFontFlags(info[2], isDisp)
            fs:SetFont(fontPath, finalSize, fl)
        end
    end
    for fs, colorKey in pairs(themedTexts) do
        local c = p[colorKey] or p.text
        fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    end
    for widget in pairs(themedWidgets) do
        if widget.Sync then pcall(widget.Sync) end
    end

    AIO:FireCallback("THEME_CHANGED", p)
    for i = 1, #AIO.ModuleOrder do
        local mod = AIO.Modules[AIO.ModuleOrder[i]]
        if mod and mod.ApplyTheme then
            pcall(mod.ApplyTheme, mod, p)
        end
    end
end
