local addonName, AIO = ...
_G.Humble8BitArcade = AIO

AIO.Name = addonName
AIO.Version = "1.0.0"
AIO.MediaPath = "Interface\\AddOns\\" .. addonName .. "\\Media\\"

local _, _, _, buildInterface = GetBuildInfo()
AIO.InterfaceVersion = buildInterface or 16001
AIO.IsForever = (AIO.InterfaceVersion == 16001)

-------------------------------------------------------------------------------
-- Secret Value & Safe Access Helpers (WoW: Forever 16001 / 12.0 Midnight)
-------------------------------------------------------------------------------
local _issecretvalue = issecretvalue
local _issecrettable = issecrettable

function AIO.IsSecret(v)
    if _issecretvalue and _issecretvalue(v) == true then
        return true
    end
    if _issecrettable and _issecrettable(v) == true then
        return true
    end
    return false
end

function AIO.AnySecret(...)
    if not _issecretvalue and not _issecrettable then return false end
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if (_issecretvalue and _issecretvalue(v) == true) or (_issecrettable and _issecrettable(v) == true) then
            return true
        end
    end
    return false
end

function AIO.Readable(v)
    if AIO.IsSecret(v) then return nil end
    if v == nil then return nil end
    return v
end

function AIO.SafeNumber(v, fallback)
    if AIO.IsSecret(v) or v == nil then
        return fallback
    end
    if type(v) == "number" then
        return v
    end
    return tonumber(v) or fallback
end

function AIO.SafeString(v, fallback)
    if AIO.IsSecret(v) or v == nil then
        return fallback
    end
    if type(v) == "string" then
        return v
    end
    return tostring(v)
end

function AIO.SafeCall(fn, ...)
    if type(fn) ~= "function" then return false end
    return pcall(fn, ...)
end

-- Helper to invoke C++ sinks that accept secret values without Lua boolean tests
function AIO.SafeSetValue(bar, val, interp)
    if not bar then return end
    if interp ~= nil then
        local ok = pcall(bar.SetValue, bar, val, interp)
        if ok then return end
    end
    pcall(bar.SetValue, bar, val)
end

function AIO.SafeSetMinMax(bar, minV, maxV)
    if not bar then return end
    pcall(bar.SetMinMaxValues, bar, minV, maxV)
end

function AIO:GetFullPlayerName()
    local name, surnameOrRealm = UnitName("player")
    name = AIO.Readable(name) or "Hero"
    surnameOrRealm = AIO.Readable(surnameOrRealm)
    local realm = AIO.Readable(GetRealmName and GetRealmName())
    if surnameOrRealm and surnameOrRealm ~= "" then
        return name .. " " .. surnameOrRealm
    elseif realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

function AIO:FormatNumber(n)
    if AIO.IsSecret(n) then
        if AbbreviateNumbers then
            local ok, res = pcall(AbbreviateNumbers, n)
            if ok then return res end
        end
        return ""
    end
    if type(n) ~= "number" then return tostring(n or "") end
    local abs = math.abs(n)
    if abs >= 1000000 then
        return string.format("%.2fM", n / 1000000)
    elseif abs >= 10000 then
        return string.format("%.1fK", n / 1000)
    elseif abs >= 1000 then
        return string.format("%.2fK", n / 1000)
    end
    return string.format("%d", n)
end

function AIO:FormatTime(sec)
    if AIO.IsSecret(sec) or type(sec) ~= "number" then return "" end
    if sec >= 86400 then
        return string.format("%dd", math.floor(sec / 86400 + 0.5))
    elseif sec >= 3600 then
        return string.format("%dh", math.floor(sec / 3600 + 0.5))
    elseif sec >= 60 then
        return string.format("%dm", math.floor(sec / 60 + 0.5))
    elseif sec >= 10 then
        return string.format("%d", math.floor(sec + 0.5))
    elseif sec > 0 then
        return string.format("%.1f", sec)
    end
    return ""
end

function AIO:FormatMoney(copper)
    copper = AIO.SafeNumber(copper, 0) or 0
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local cop = copper % 100
    local parts = {}
    if gold > 0 then
        parts[#parts + 1] = string.format("|cFFFFD700%d|r|cFFD4AF37g|r", gold)
    end
    if silver > 0 or gold > 0 then
        parts[#parts + 1] = string.format("|cFFC7C7CF%d|r|cFF9A9AA6s|r", silver)
    end
    parts[#parts + 1] = string.format("|cFFEDA55F%d|r|cFFC77C3Ec|r", cop)
    return table.concat(parts, " ")
end

function AIO:GetClassColor(unitOrClass)
    local classFile
    if not AIO.IsSecret(unitOrClass) and type(unitOrClass) == "string" then
        if RAID_CLASS_COLORS and RAID_CLASS_COLORS[unitOrClass] then
            classFile = unitOrClass
        else
            local _, cf = UnitClass(unitOrClass)
            classFile = AIO.Readable(cf)
        end
    end
    if classFile then
        if C_ClassColor and C_ClassColor.GetClassColor then
            local c = C_ClassColor.GetClassColor(classFile)
            if c then return c.r, c.g, c.b end
        end
        if RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile] then
            local c = RAID_CLASS_COLORS[classFile]
            return c.r, c.g, c.b
        end
    end
    return 0.85, 0.85, 0.88
end

local RANGED_NOHIT_CLASSES = {
    MAGE    = true,
    HUNTER  = true,
    PRIEST  = true,
}

AIO.ClassArcadeSpecs = {
    ROGUE   = { spec = "Combat / Leveling",    beta = false, summary = "Dmg/Sec Cadence, 5CP Eviscerate, Stealth x1.1, CC Freeze" },
    WARRIOR = { spec = "Arms (2H)",            beta = true,  summary = "Rage Spenders x1.15, Execute x1.15, Sweeping Cleave x1.15" },
    PALADIN = { spec = "Retribution",          beta = true,  summary = "Hammer of Justice -> Judgement x1.20, Hammer of Wrath x1.15" },
    HUNTER  = { spec = "Beast Mastery",        beta = true,  summary = "Untouched Sniper x1.25, Mark+Sting x1.10, Bestial Wrath x1.15" },
    PRIEST  = { spec = "Shadow (Wand/Spirit)", beta = true,  summary = "Untouched/Shielded x1.25, Mind Blast+SW:P+Wand Weave x1.15" },
    SHAMAN  = { spec = "Enhancement",          beta = true,  summary = "Stormstrike->Shock/LB x1.15, Flurry Crit Tempo x1.15" },
    MAGE    = { spec = "Frost",                beta = true,  summary = "Untouched Kiter x1.25, Frost Nova Shatter Burst x1.15" },
    WARLOCK = { spec = "Affliction (Drain)",   beta = true,  summary = "2-3 DoT Stack x1.10-1.20, Drain Life + Life Tap x1.10" },
    DRUID   = { spec = "Feral Combat",         beta = true,  summary = "Prowl/Ravage/Pounce x1.15, Ferocious Bite/Rip CP Finishers" },
}

function AIO:GetArcadeClassInfo()
    local locClass, classFile = UnitClass("player")
    locClass = AIO.Readable(locClass) or "Adventurer"
    classFile = AIO.Readable(classFile) or "UNKNOWN"
    local isRogue = (classFile == "ROGUE")
    local usesNoHitMod = (not isRogue) and (RANGED_NOHIT_CLASSES[classFile] == true)
    local specInfo = AIO.ClassArcadeSpecs[classFile] or { spec = "General", beta = true, summary = "Pace, Blitz & Crowd Modifiers" }
    return classFile, locClass, isRogue, usesNoHitMod, specInfo
end

function AIO:GetReactionColor(unit)
    local isPlayer = AIO.Readable(UnitIsPlayer(unit))
    if isPlayer then
        return AIO:GetClassColor(unit)
    end
    local reaction = AIO.SafeNumber(UnitReaction(unit, "player"), nil)
    if reaction then
        if reaction <= 2 then
            return 0.88, 0.24, 0.24
        elseif reaction == 3 then
            return 0.90, 0.42, 0.22
        elseif reaction == 4 then
            return 0.94, 0.80, 0.25
        else
            return 0.24, 0.82, 0.44
        end
    end
    return 0.65, 0.70, 0.78
end

-------------------------------------------------------------------------------
-- Taint-Safe Frame Helpers (Forever Gamepad UI & Combat Lockdown compliant)
-------------------------------------------------------------------------------
function AIO:CreateFrameUnder(frameType, name, parent, template)
    local f = CreateFrame(frameType, name, UIParent, template)
    if parent and parent ~= UIParent then
        f:SetParent(parent)
    end
    return f
end

local combatQueue = {}
local combatOrder = {}
local passThroughQueue = {}

function AIO:DeferOutOfCombat(key, fn)
    if type(fn) ~= "function" then return end
    if not InCombatLockdown() then
        local ok, err = pcall(fn)
        if not ok then
            AIO:DebugError("DeferOutOfCombat(" .. tostring(key) .. "): " .. tostring(err))
        end
        return
    end
    if not combatQueue[key] then
        combatOrder[#combatOrder + 1] = key
    end
    combatQueue[key] = fn
end

function AIO:SafeSetPassThroughButtons(frame, ...)
    if not frame or not frame.SetPassThroughButtons then return end
    local args = { ... }
    if InCombatLockdown() then
        passThroughQueue[frame] = args
    else
        pcall(frame.SetPassThroughButtons, frame, unpack(args))
    end
end

AIO.Hider = CreateFrame("Frame", "Humble8BitHider", UIParent)
AIO.Hider:Hide()

local function disableMouseRecursive(frame, depth)
    if not frame or depth > 3 then return end
    if frame.EnableMouse and not (frame.IsProtected and frame:IsProtected()) then
        pcall(frame.EnableMouse, frame, false)
    end
    if frame.GetChildren then
        for _, child in ipairs({ frame:GetChildren() }) do
            disableMouseRecursive(child, depth + 1)
        end
    end
end

local softHiddenFrames = {}
local suppressAlphaHook = {}

function AIO:SoftHideFrame(frame, hideVisualsOnly)
    if not frame or softHiddenFrames[frame] then return end
    softHiddenFrames[frame] = true

    local function isEditModeOpen()
        return _G.EditModeManagerFrame and _G.EditModeManagerFrame:IsShown()
    end

    local function apply()
        if isEditModeOpen() then return end
        if frame.SetAlpha then
            suppressAlphaHook[frame] = true
            pcall(frame.SetAlpha, frame, 0)
            suppressAlphaHook[frame] = nil
        end
        if not hideVisualsOnly and not InCombatLockdown() then
            if frame.EnableMouse then pcall(frame.EnableMouse, frame, false) end
            disableMouseRecursive(frame, 1)
        end
    end

    apply()
    if frame.SetAlpha then
        hooksecurefunc(frame, "SetAlpha", function(self, alpha)
            if softHiddenFrames[self] and not suppressAlphaHook[self] and not isEditModeOpen() then
                local a = AIO.SafeNumber(alpha, nil)
                if a == nil or a > 0 then
                    suppressAlphaHook[self] = true
                    pcall(self.SetAlpha, self, 0)
                    suppressAlphaHook[self] = nil
                end
            end
        end)
    end
    if frame.Show then
        hooksecurefunc(frame, "Show", function(self)
            if softHiddenFrames[self] and not isEditModeOpen() then
                suppressAlphaHook[self] = true
                pcall(self.SetAlpha, self, 0)
                suppressAlphaHook[self] = nil
            end
        end)
    end
end

function AIO:SoftHideGlobals(names, hideVisualsOnly)
    for i = 1, #names do
        local f = _G[names[i]]
        if f then
            self:SoftHideFrame(f, hideVisualsOnly)
        end
    end
end

function AIO:StripTextures(frame, kill, preserveSet)
    if not frame or not frame.GetNumRegions then return end
    for i = 1, frame:GetNumRegions() do
        local region = select(i, frame:GetRegions())
        if region and region.IsObjectType and region:IsObjectType("Texture") and not region._aioKeep then
            local rName = region.GetName and region:GetName()
            if not (preserveSet and ((rName and preserveSet[rName]) or preserveSet[region])) then
                if kill then
                    region:SetTexture(nil)
                    region:Hide()
                else
                    region:SetAlpha(0)
                end
            end
        end
    end
end

function AIO:Print(msg)
    local c = AIO.Theme and AIO.Theme:GetAccentHex() or "D4AF37"
    DEFAULT_CHAT_FRAME:AddMessage("|cFF" .. c .. "[H8A]|r " .. tostring(msg))
end

function AIO:DebugError(msg)
    if AIO.db and AIO.db.general and AIO.db.general.debug then
        AIO:Print("|cFFFF5555Error:|r " .. tostring(msg))
    end
end

-------------------------------------------------------------------------------
-- Module & Event Lifecycle Bus
-------------------------------------------------------------------------------
AIO.Modules = {}
AIO.ModuleOrder = {}
AIO.Callbacks = {}

function AIO:RegisterModule(name, mod)
    mod = mod or {}
    mod.Name = name
    AIO.Modules[name] = mod
    AIO.ModuleOrder[#AIO.ModuleOrder + 1] = name
    return mod
end

function AIO:GetModule(name)
    return AIO.Modules[name]
end

function AIO:RegisterCallback(event, fn)
    if not AIO.Callbacks[event] then
        AIO.Callbacks[event] = {}
    end
    AIO.Callbacks[event][#AIO.Callbacks[event] + 1] = fn
end

function AIO:FireCallback(event, ...)
    local list = AIO.Callbacks[event]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], ...)
        if not ok then
            AIO:DebugError("Callback " .. tostring(event) .. ": " .. tostring(err))
        end
    end
end

local eventFrame = CreateFrame("Frame", "Humble8BitArcadeEventFrame", UIParent)
-- Always register PLAYER_REGEN_ENABLED unconditionally so combat queues always flush!
pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_REGEN_ENABLED")
local eventHandlers = {}

function AIO:RegisterEvent(event, handler)
    if not eventHandlers[event] then
        eventHandlers[event] = {}
        pcall(eventFrame.RegisterEvent, eventFrame, event)
    end
    eventHandlers[event][#eventHandlers[event] + 1] = handler
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_REGEN_ENABLED" then
        for i = 1, #combatOrder do
            local key = combatOrder[i]
            local fn = combatQueue[key]
            combatQueue[key] = nil
            if fn then
                local ok, err = pcall(fn)
                if not ok then AIO:DebugError("CombatQueue(" .. tostring(key) .. "): " .. tostring(err)) end
            end
        end
        wipe(combatOrder)
        for frame, args in pairs(passThroughQueue) do
            pcall(frame.SetPassThroughButtons, frame, unpack(args))
            passThroughQueue[frame] = nil
        end
    end

    local handlers = eventHandlers[event]
    if handlers then
        for i = 1, #handlers do
            local ok, err = pcall(handlers[i], event, ...)
            if not ok then
                AIO:DebugError("Event " .. tostring(event) .. ": " .. tostring(err))
            end
        end
    end
end)

-------------------------------------------------------------------------------
-- Addon Boot Sequence
-------------------------------------------------------------------------------
local initialized = false

AIO:RegisterEvent("ADDON_LOADED", function(_, loadedName)
    if loadedName ~= addonName then return end
    if AIO.InitDatabase then
        AIO:InitDatabase()
    end
    if AIO.Theme and AIO.Theme.Init then
        AIO.Theme:Init()
    end
end)

AIO:RegisterEvent("PLAYER_LOGIN", function()
    if initialized then return end
    initialized = true

    if AIO.Mover and AIO.Mover.Init then
        pcall(AIO.Mover.Init, AIO.Mover)
    end

    for i = 1, #AIO.ModuleOrder do
        local name = AIO.ModuleOrder[i]
        local mod = AIO.Modules[name]
        if mod and mod.Init then
            local ok, err = pcall(mod.Init, mod)
            if not ok then
                AIO:DebugError("Module Init [" .. name .. "]: " .. tostring(err))
            end
        end
    end

    if AIO.Theme and AIO.Theme.Broadcast then
        AIO.Theme:Broadcast()
    end

    local _, locClass, isRogue, usesNoHitMod = AIO:GetArcadeClassInfo()
    local modeTag = isRogue
        and "|cFF44FF88Rogue (Full v1 Support)|r"
        or ("|cFFFFB84D" .. locClass .. " (Beta Mode)|r")
    AIO:Print("v" .. AIO.Version .. " loaded [" .. modeTag .. "]. Type |cFFFFFFFF/h8a|r (Options), |cFFFFFFFF/h8a move|r (Move Frames), or |cFFFFFFFF/h8a scores|r (High Scores).")

    if type(Humble8BitArcadeDB) == "table" and not Humble8BitArcadeDB.v1SetupShown then
        Humble8BitArcadeDB.v1SetupShown = true
        C_Timer.After(1.2, function()
            if AIO.ShowV1SetupNotice then
                AIO:ShowV1SetupNotice()
            end
        end)
    end
end)

local v1NoticeFrame
function AIO:ShowV1SetupNotice()
    if v1NoticeFrame then
        v1NoticeFrame:Show()
        return
    end
    local _, locClass, isRogue, usesNoHitMod = AIO:GetArcadeClassInfo()

    local f = CreateFrame("Frame", "H8AV1SetupNotice", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(440, 248)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    AIO.Theme:StylePanel(f, { accentRim = true, alpha = 0.96 })
    if UISpecialFrames then
        table.insert(UISpecialFrames, "H8AV1SetupNotice")
    end

    local title = f:CreateFontString(nil, "OVERLAY")
    title:SetPoint("TOP", f, "TOP", 0, -16)
    AIO.Theme:StyleDisplayFont(title, 15, "THICKOUTLINE", "accent")
    title:SetText("HUMBLE 8BIT ARCADE v1.0")

    local sub = f:CreateFontString(nil, "OVERLAY")
    sub:SetPoint("TOP", title, "BOTTOM", 0, -6)
    sub:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    if isRogue then
        sub:SetText("|cFF44FF88Active Class: " .. locClass .. "  -  FULL v1 SUPPORT|r")
    else
        sub:SetText("|cFFFFB84DActive Class: " .. locClass .. "  -  BETA MODE|r")
    end

    local body = f:CreateFontString(nil, "OVERLAY")
    body:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -66)
    body:SetPoint("TOPRIGHT", f, "TOPRIGHT", -20, -66)
    body:SetJustifyH("LEFT")
    body:SetSpacing(4)
    body:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
    body:SetTextColor(0.95, 0.94, 0.90)
    local _, locClass, isRogue, _, specInfo = AIO:GetArcadeClassInfo()
    local betaExtra = (not isRogue and specInfo)
        and ("Your class uses Beta " .. specInfo.spec .. " scoring (" .. specInfo.summary .. ").")
        or "All other classes are in Beta — each has lightweight spec-tuned modifiers based on its recommended Classic leveling spec."
    body:SetText(
        "|cFFFFF468v1 Rogue Focus:|r The arcade minigame is specifically built for Rogue leveling — rewarding damage instances/sec, Sinister Strike & cooldown juice, 5CP Eviscerate rank-tier bumps, and CC Time-Freeze (with melee-friendly Blitz & Crowd modifiers, no 'untouched' penalty).\n\n" ..
        "|cFF66D9FFOther Classes (Beta):|r " .. betaExtra .. "\n\n" ..
        "|cFFFFD63DTip:|r Hover any mob you've fought to see your color-matched High Score right on its tooltip!"
    )

    local okBtn = AIO.Theme:CreateButton(f, "Got It!", 120, 26, function()
        f:Hide()
    end)
    okBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 14)

    local optBtn = AIO.Theme:CreateButton(f, "Open /h8a Options", 150, 26, function()
        f:Hide()
        local cfg = AIO:GetModule("ConfigUI")
        if cfg and cfg.Open then cfg:Open() end
    end)
    optBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 18, 14)

    v1NoticeFrame = f
    f:Show()
end

-------------------------------------------------------------------------------
-- Slash Commands
-------------------------------------------------------------------------------
SLASH_HUMBLE8BITARCADE1 = "/h8a"
SLASH_HUMBLE8BITARCADE2 = "/humble8bitarcade"
SLASH_HUMBLE8BITARCADE3 = "/h8buf"

SlashCmdList["HUMBLE8BITARCADE"] = function(msg)
    msg = string.lower(strtrim(msg or ""))
    local cmd = string.match(msg, "^(%S+)") or ""

    if cmd == "move" or cmd == "unlock" or cmd == "lock" then
        if AIO.Mover then AIO.Mover:Toggle() end
    elseif cmd == "testrace" or cmd == "race" then
        local ct = AIO:GetModule("CombatText")
        if ct and ct.TestRace then ct:TestRace() end
    elseif cmd == "scores" or cmd == "score" or cmd == "board" or cmd == "highscores" then
        local cfg = AIO:GetModule("ConfigUI")
        if cfg and cfg.OpenTab then cfg:OpenTab("Scores") elseif cfg and cfg.Open then cfg:Open() end
    elseif cmd == "castdebug" then
        for _, n in ipairs({ "PlayerCastingBarFrame", "CastingBarFrame", "TargetFrameSpellBar" }) do
            local f = _G[n]
            if f then
                local par = f:GetParent()
                local pt, rel, _, x, y = f:GetPoint(1)
                AIO:Print(string.format("%s: shown=%s vis=%s alpha=%.2f effAlpha=%.2f parent=%s pt=%s(%.0f,%.0f)",
                    n, tostring(f:IsShown()), tostring(f:IsVisible()), f:GetAlpha() or -1, f:GetEffectiveAlpha() or -1,
                    par and (par:GetName() or "anon") or "nil", tostring(pt), x or 0, y or 0))
            else
                AIO:Print(n .. ": nil")
            end
        end
    elseif cmd == "reset" then
        if AIO.Mover then AIO.Mover:ResetAll() end
        AIO:Print("Unit frame positions reset to defaults.")
    elseif cmd == "rl" or cmd == "reload" then
        ReloadUI()
    elseif cmd == "debug" then
        AIO.db.general.debug = not AIO.db.general.debug
        AIO:Print("Debug mode: " .. (AIO.db.general.debug and "|cFF44FF88ON|r" or "|cFFFF6666OFF|r"))
    elseif cmd == "help" then
        AIO:Print("Commands: |cFFFFFFFF/h8a|r (Options), |cFFFFFFFF/h8a move|r (Move Frames), |cFFFFFFFF/h8a scores|r (High Scores), |cFFFFFFFF/h8a testrace|r (Preview), |cFFFFFFFF/h8a reset|r (Reset Positions), |cFFFFFFFF/h8a rl|r (Reload UI)")
    else
        local cfg = AIO:GetModule("ConfigUI")
        if cfg and cfg.Toggle then
            cfg:Toggle()
        else
            AIO:Print("Options panel is loading...")
        end
    end
end
