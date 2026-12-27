local _, AIO = ...
local ABF = AIO:RegisterModule("ActionBarFilter")

-- Ultra-Lightweight, Zero-FPS-Drop 8-Bit Icon Skin (2 textures per icon, ZERO per-frame hooks!)
-- Independently toggleable for:
--   1. Blizzard Action Bars (enabled)
--   2. Native Blizzard Cooldown Manager (cooldownManager)
--   3. Native Blizzard Player Buffs & Debuffs (buffs)
-- Never moves, resizes, reparents, or taints Blizzard frames.

local BUTTON_GROUPS = {
    { prefix = "ActionButton",              count = 12 },
    { prefix = "MultiBarBottomLeftButton",  count = 12 },
    { prefix = "MultiBarBottomRightButton", count = 12 },
    { prefix = "MultiBarRightButton",       count = 12 },
    { prefix = "MultiBarLeftButton",        count = 12 },
    { prefix = "MultiBar5Button",           count = 12 },
    { prefix = "MultiBar6Button",           count = 12 },
    { prefix = "MultiBar7Button",           count = 12 },
    { prefix = "StanceButton",              count = 10 },
    { prefix = "PetActionButton",           count = 10 },
}

local COOLDOWN_VIEWER_NAMES = {
    "EssentialCooldownViewer",
    "UtilityCooldownViewer",
    "BuffIconCooldownViewer",
    "BuffBarCooldownViewer",
}

local hookedIcons = {}      -- [iconTex] = true
local hookedContainers = {} -- [containerFrame] = true
local iconSkins = {}        -- [iconTex] = { border, overlay, wash, active }
local trackedEntries = {}   -- list of { button = b, icon = iconTex, category = cat }

local function isCategoryEnabled(category)
    local db = AIO.db and AIO.db.actionBarFilter
    if not db then return false end
    if category == "cooldowns" then
        return db.cooldownManager == true
    elseif category == "buffs" then
        return db.buffs == true
    else
        return db.enabled == true
    end
end

local function resolveIconTexture(frame)
    if not frame then return nil end
    local cand = frame.Icon or frame.icon
    if cand then
        if cand.IsObjectType and cand:IsObjectType("Texture") then
            return cand
        elseif cand.Icon and cand.Icon.IsObjectType and cand.Icon:IsObjectType("Texture") then
            return cand.Icon
        elseif cand.icon and cand.icon.IsObjectType and cand.icon:IsObjectType("Texture") then
            return cand.icon
        end
    end
    local name = frame.GetName and frame:GetName()
    if name then
        local g = _G[name .. "Icon"]
        if g and g.IsObjectType and g:IsObjectType("Texture") then
            return g
        end
    end
    return nil
end

local function hideSkin(icon)
    if not icon then return end
    local st = iconSkins[icon]
    if st then
        if st.border then st.border:Hide() end
        if st.overlay then st.overlay:Hide() end
        if st.wash then st.wash:Hide() end
        if st.active then
            pcall(icon.SetTexCoord, icon, 0, 1, 0, 1)
            st.active = false
        end
    end
end

local function updateIconEntry(button, icon, category)
    if not button or not icon then return end
    if not isCategoryEnabled(category) then
        hideSkin(icon)
        return
    end
    if (not button:IsShown()) or (not icon:IsShown()) then
        hideSkin(icon)
        return
    end
    local okT, tex = pcall(icon.GetTexture, icon)
    tex = okT and AIO.Readable(tex) or nil
    if not tex or tex == "" then
        hideSkin(icon)
        return
    end

    local db = AIO.db and AIO.db.actionBarFilter
    local fMode = (db and db.filter) or "PixelGrid"
    if fMode == "TruePixel" then fMode = "PixelGrid" end

    local host = (icon.GetParent and icon:GetParent()) or button
    local st = iconSkins[icon]
    if not st then
        -- 1. Crisp 8-bit pixel keycap frame around the icon
        local border = host:CreateTexture(nil, "ARTWORK", nil, 3)
        border._aioKeep = true
        border:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
        border:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
        border:SetTexture(AIO.Theme:Media("Slot_PixelKeycap"))

        -- 2. Crisp 8-bit pixel grid / CRT scanline overlay right on the icon
        local overlay = host:CreateTexture(nil, "ARTWORK", nil, 2)
        overlay._aioKeep = true
        overlay:SetAllPoints(icon)

        st = { border = border, overlay = overlay, wash = nil, active = false }
        iconSkins[icon] = st
    end

    -- Trim glossy rounded Blizzard icon corners cleanly
    pcall(icon.SetTexCoord, icon, 0.07, 0.93, 0.07, 0.93)

    local p = AIO.Theme:Get()
    st.border:SetVertexColor(p.border[1] * 1.25, p.border[2] * 1.25, p.border[3] * 1.25, 0.95)
    st.border:Show()

    if fMode == "BorderOnly" then
        st.overlay:Hide()
        if st.wash then st.wash:Hide() end
    elseif fMode == "CRTColor" then
        st.overlay:SetTexture(AIO.Theme:Media("Filter_CRTHeavy"))
        st.overlay:SetVertexColor(1, 1, 1, 0.58)
        st.overlay:Show()
        if st.wash then st.wash:Hide() end
    elseif fMode == "GameBoy" or fMode == "RetroWash" then
        st.overlay:SetTexture(AIO.Theme:Media("Filter_PixelGrid"))
        st.overlay:SetVertexColor(1, 1, 1, 0.52)
        st.overlay:Show()
        if not st.wash then
            local w = host:CreateTexture(nil, "ARTWORK", nil, 1)
            w._aioKeep = true
            w:SetAllPoints(icon)
            st.wash = w
        end
        if fMode == "GameBoy" then
            st.wash:SetColorTexture(0.28, 0.56, 0.16, 0.36)
        else
            st.wash:SetColorTexture(0.62, 0.46, 0.22, 0.34)
        end
        st.wash:Show()
    else
        -- Default: "PixelGrid" — crisp 8-bit pixel grid + carved pixel frame
        st.overlay:SetTexture(AIO.Theme:Media("Filter_PixelGrid"))
        st.overlay:SetVertexColor(1, 1, 1, 0.48)
        st.overlay:Show()
        if st.wash then st.wash:Hide() end
    end

    st.active = true
end

local function hookIconFrame(button, category)
    if not button then return end
    local icon = resolveIconTexture(button)
    if not icon or hookedIcons[icon] then return end

    hookedIcons[icon] = true
    trackedEntries[#trackedEntries + 1] = { button = button, icon = icon, category = category }

    -- Lightweight hooks ONLY on icon texture/visibility changes (NEVER on SetVertexColor!)
    hooksecurefunc(icon, "SetTexture", function()
        updateIconEntry(button, icon, category)
    end)
    hooksecurefunc(icon, "Show", function()
        updateIconEntry(button, icon, category)
    end)
    hooksecurefunc(icon, "Hide", function()
        hideSkin(icon)
    end)
end

local pendingCats = {}
local refreshScheduled = false
local function scheduleRefresh(category)
    if category then
        pendingCats[category] = true
    else
        pendingCats.actionbar = true
        pendingCats.cooldowns = true
        pendingCats.buffs = true
    end
    if refreshScheduled then return end
    refreshScheduled = true
    C_Timer.After(0.10, function()
        refreshScheduled = false
        local doAB = pendingCats.actionbar
        local doCD = pendingCats.cooldowns
        local doBF = pendingCats.buffs
        pendingCats.actionbar = nil
        pendingCats.cooldowns = nil
        pendingCats.buffs = nil
        for i = 1, #trackedEntries do
            local e = trackedEntries[i]
            if (e.category == "actionbar" and doAB)
                or (e.category == "cooldowns" and doCD)
                or (e.category == "buffs" and doBF) then
                updateIconEntry(e.button, e.icon, e.category)
            end
        end
    end)
end

local function scanActionBars()
    for g = 1, #BUTTON_GROUPS do
        local grp = BUTTON_GROUPS[g]
        for i = 1, grp.count do
            local btn = _G[grp.prefix .. i]
            if btn then hookIconFrame(btn, "actionbar") end
        end
    end
end

local function scanCooldownViewers()
    for i = 1, #COOLDOWN_VIEWER_NAMES do
        local viewer = _G[COOLDOWN_VIEWER_NAMES[i]]
        if viewer then
            if viewer.GetChildren then
                local children = { viewer:GetChildren() }
                for c = 1, #children do
                    hookIconFrame(children[c], "cooldowns")
                end
            end
            if viewer.itemFramePool and viewer.itemFramePool.EnumerateActive then
                for item in viewer.itemFramePool:EnumerateActive() do
                    hookIconFrame(item, "cooldowns")
                end
            end
            if not hookedContainers[viewer] then
                hookedContainers[viewer] = true
                for _, method in ipairs({ "RefreshLayout", "Layout", "OnAcquireItemFrame", "UpdateLayout" }) do
                    if type(viewer[method]) == "function" then
                        hooksecurefunc(viewer, method, function()
                            if not isCategoryEnabled("cooldowns") then return end
                            scanCooldownViewers()
                            scheduleRefresh("cooldowns")
                        end)
                    end
                end
            end
        end
    end
end

local function scanBuffFrames()
    for _, container in ipairs({ _G.BuffFrame, _G.DebuffFrame }) do
        if container then
            if type(container.auraFrames) == "table" then
                for i = 1, #container.auraFrames do
                    hookIconFrame(container.auraFrames[i], "buffs")
                end
            end
            if container.AuraContainer and container.AuraContainer.GetChildren then
                local kids = { container.AuraContainer:GetChildren() }
                for i = 1, #kids do
                    hookIconFrame(kids[i], "buffs")
                end
            end
            if not hookedContainers[container] then
                hookedContainers[container] = true
                for _, method in ipairs({ "Update", "UpdateAuras", "UpdateAuraButtons" }) do
                    if type(container[method]) == "function" then
                        hooksecurefunc(container, method, function()
                            if not isCategoryEnabled("buffs") then return end
                            scanBuffFrames()
                            scheduleRefresh("buffs")
                        end)
                    end
                end
            end
        end
    end
    for i = 1, 32 do
        local b = _G["BuffButton" .. i]
        if b then hookIconFrame(b, "buffs") end
    end
    for i = 1, 16 do
        local d = _G["DebuffButton" .. i]
        if d then hookIconFrame(d, "buffs") end
    end
end

local function scanAll()
    scanActionBars()
    scanCooldownViewers()
    scanBuffFrames()
end

function ABF:Refresh()
    scanAll()
    for i = 1, #trackedEntries do
        local e = trackedEntries[i]
        updateIconEntry(e.button, e.icon, e.category)
    end
end

function ABF:Init()
    scanAll()

    local abEvs = {
        "ACTIONBAR_SLOT_CHANGED",
        "ACTIONBAR_PAGE_CHANGED",
        "UPDATE_BONUS_ACTIONBAR",
        "UPDATE_SHAPESHIFT_FORM",
        "UPDATE_STEALTH",
        "PET_BAR_UPDATE",
    }
    for i = 1, #abEvs do
        AIO:RegisterEvent(abEvs[i], function()
            if isCategoryEnabled("actionbar") then
                scheduleRefresh("actionbar")
            end
        end)
    end

    AIO:RegisterEvent("PLAYER_ENTERING_WORLD", function()
        scanAll()
        scheduleRefresh(nil)
    end)

    AIO:RegisterEvent("UNIT_AURA", function(_, unit)
        if unit == "player" and isCategoryEnabled("buffs") then
            scheduleRefresh("buffs")
        end
    end)

    C_Timer.After(0.5, function() ABF:Refresh() end)
    C_Timer.After(2.0, function() ABF:Refresh() end)
end
