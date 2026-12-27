local _, AIO = ...
local ABF = AIO:RegisterModule("ActionBarFilter")

-- Non-destructive, zero-taint 8-Bit Point-Sampled Icon Filter for:
--   1. Blizzard Action Bars (enabled)
--   2. Native Blizzard Cooldown Manager (cooldownManager)
--   3. Native Blizzard Player Buffs & Debuffs (buffs)
-- Never moves, resizes, reparents, or modifies secure frames!
-- Places N x N pixel mosaic textures in ARTWORK sublevel 1 directly over each icon texture,
-- keeping cooldown spirals, keybinds, durations, stack counts, range tints & proc glows 100% native.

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

local hookedIcons = {} -- [iconTex] = true
local hookedContainers = {} -- [containerFrame] = true
local iconMosaics = {} -- [iconTex] = state table (never writes custom fields onto Blizzard textures!)
local iconSuppressAlpha = {} -- [iconTex] = true
local trackedEntries = {} -- list of { button = b, icon = iconTex, category = cat }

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

local function getFilterParams()
    local db = AIO.db and AIO.db.actionBarFilter
    local fMode = (db and db.filter) or "TruePixel"
    if fMode == "GameBoy" then
        return true, 0.58, 0.78, 0.34, false
    elseif fMode == "RetroWash" then
        return true, 0.92, 0.80, 0.56, false
    elseif fMode == "CRTColor" then
        return false, 1.00, 0.98, 0.96, true
    else
        return false, 1.00, 1.00, 1.00, false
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

local function hideIconMosaic(icon)
    if not icon then return end
    local st = iconMosaics[icon]
    if st then
        for i = 1, #st.tiles do
            st.tiles[i]:Hide()
        end
        if st.scan then st.scan:Hide() end
        st.active = false
    end
    iconSuppressAlpha[icon] = true
    pcall(icon.SetAlpha, icon, 1)
    iconSuppressAlpha[icon] = nil
end

local function applyMosaicColor(st)
    if not st or not st.active then return end
    local fDesat, fr, fg, fb = getFilterParams()
    local useDesat = fDesat or (st.desat == true)
    local r = fr * (st.vr or 1)
    local g = fg * (st.vg or 1)
    local b = fb * (st.vb or 1)
    local n = st.lastCount or 0
    for i = 1, n do
        local t = st.tiles[i]
        if t then
            t:SetDesaturated(useDesat)
            t:SetVertexColor(r, g, b, 1)
        end
    end
end

local function updateIconEntry(button, icon, category, forceLayout)
    if not button or not icon then return end
    if not isCategoryEnabled(category) then
        hideIconMosaic(icon)
        return
    end

    if (not button:IsShown()) or (not icon:IsShown()) then
        hideIconMosaic(icon)
        return
    end

    local okT, tex = pcall(icon.GetTexture, icon)
    tex = okT and AIO.Readable(tex) or nil
    if not tex or tex == "" then
        hideIconMosaic(icon)
        return
    end

    local db = AIO.db and AIO.db.actionBarFilter
    local gridN = math.max(8, math.min(16, tonumber(db and db.pixelRes) or 12))
    local total = gridN * gridN

    local host = (icon.GetParent and icon:GetParent()) or button
    local st = iconMosaics[icon]
    if not st then
        st = {
            tiles = {},
            scan = nil,
            lastGrid = 0,
            lastW = 0,
            lastH = 0,
            lastTex = nil,
            lastCount = 0,
            vr = 1, vg = 1, vb = 1,
            desat = false,
            active = false,
            category = category,
        }
        iconMosaics[icon] = st
    else
        st.category = category
    end

    local w = icon:GetWidth() or button:GetWidth() or 32
    local h = icon:GetHeight() or button:GetHeight() or 32
    if w < 10 then w = 32 end
    if h < 10 then h = 32 end

    local needLayout = forceLayout or (st.lastGrid ~= gridN) or (math.abs((st.lastW or 0) - w) > 0.5) or (math.abs((st.lastH or 0) - h) > 0.5)
    local needTex = needLayout or (st.lastTex ~= tex) or (not st.active)

    local tileW = w / gridN
    local tileH = h / gridN
    local uvMin, uvSpan = 0.07, 0.86
    local eps = 0.0001

    if needLayout or needTex then
        for idx = 1, total do
            local t = st.tiles[idx]
            if not t then
                t = host:CreateTexture(nil, "ARTWORK", nil, 1)
                t._aioKeep = true
                st.tiles[idx] = t
            end
            if needLayout then
                local row = math.floor((idx - 1) / gridN)
                local col = (idx - 1) % gridN
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", icon, "TOPLEFT", col * tileW, -row * tileH)
                t:SetSize(tileW + 0.35, tileH + 0.35)
                local u = uvMin + ((col + 0.5) / gridN) * uvSpan
                local v = uvMin + ((row + 0.5) / gridN) * uvSpan
                t:SetTexCoord(u - eps, u + eps, v - eps, v + eps)
            end
            if needTex then
                pcall(t.SetTexture, t, tex)
            end
            t:Show()
        end
        for idx = total + 1, #st.tiles do
            st.tiles[idx]:Hide()
        end
        st.lastGrid = gridN
        st.lastW = w
        st.lastH = h
        st.lastTex = tex
        st.lastCount = total
    end

    -- Optional CRT Scanline overlay for "CRTColor" preset
    local _, _, _, _, showCRT = getFilterParams()
    if showCRT then
        if not st.scan then
            local sc = host:CreateTexture(nil, "ARTWORK", nil, 2)
            sc._aioKeep = true
            sc:SetAllPoints(icon)
            sc:SetTexture(AIO.Theme:Media("Filter_CRTHeavy"))
            sc:SetAlpha(0.65)
            st.scan = sc
        end
        st.scan:Show()
    elseif st.scan then
        st.scan:Hide()
    end

    -- Hide original smooth icon via alpha=0 (keeps Blizzard's IsShown() logic 100% intact!)
    iconSuppressAlpha[icon] = true
    pcall(icon.SetAlpha, icon, 0)
    iconSuppressAlpha[icon] = nil

    st.active = true
    applyMosaicColor(st)
end

local function hookIconFrame(button, category)
    if not button then return end
    local icon = resolveIconTexture(button)
    if not icon or hookedIcons[icon] then return end

    hookedIcons[icon] = true
    trackedEntries[#trackedEntries + 1] = { button = button, icon = icon, category = category }

    hooksecurefunc(icon, "SetTexture", function()
        updateIconEntry(button, icon, category, false)
    end)
    hooksecurefunc(icon, "Show", function()
        updateIconEntry(button, icon, category, false)
    end)
    hooksecurefunc(icon, "Hide", function()
        hideIconMosaic(icon)
    end)
    hooksecurefunc(icon, "SetAlpha", function(selfIcon, a)
        if iconSuppressAlpha[selfIcon] then return end
        local st = iconMosaics[selfIcon]
        if st and st.active and isCategoryEnabled(category) then
            local num = AIO.SafeNumber(a, 1)
            if num and num > 0 then
                iconSuppressAlpha[selfIcon] = true
                pcall(selfIcon.SetAlpha, selfIcon, 0)
                iconSuppressAlpha[selfIcon] = nil
            end
        end
    end)
    hooksecurefunc(icon, "SetVertexColor", function(selfIcon, r, g, b)
        local st = iconMosaics[selfIcon]
        if not st or not st.active then return end
        local nr = AIO.SafeNumber(r, 1) or 1
        local ng = AIO.SafeNumber(g, 1) or 1
        local nb = AIO.SafeNumber(b, 1) or 1
        -- CRITICAL PERF: Blizzard calls SetVertexColor(1,1,1) on every energy/range tick in combat!
        -- Bail immediately when color hasn't actually changed.
        if math.abs(nr - (st.vr or 1)) < 0.02 and math.abs(ng - (st.vg or 1)) < 0.02 and math.abs(nb - (st.vb or 1)) < 0.02 then
            return
        end
        st.vr, st.vg, st.vb = nr, ng, nb
        applyMosaicColor(st)
    end)
    if icon.SetDesaturated then
        hooksecurefunc(icon, "SetDesaturated", function(selfIcon, d)
            local st = iconMosaics[selfIcon]
            if not st or not st.active then return end
            local nd = (AIO.Readable(d) == true or AIO.SafeNumber(d, 0) == 1)
            if nd == (st.desat == true) then return end
            st.desat = nd
            applyMosaicColor(st)
        end)
    end
end

local pendingCats = {}
local refreshScheduled = false
local function scheduleRefresh(category, forceLayout)
    if category then
        pendingCats[category] = true
    else
        pendingCats.actionbar = true
        pendingCats.cooldowns = true
        pendingCats.buffs = true
    end
    if refreshScheduled and not forceLayout then return end
    refreshScheduled = true
    C_Timer.After(0.08, function()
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
                updateIconEntry(e.button, e.icon, e.category, forceLayout)
            end
        end
    end)
end

local function scanActionBars()
    for g = 1, #BUTTON_GROUPS do
        local grp = BUTTON_GROUPS[g]
        for i = 1, grp.count do
            local btn = _G[grp.prefix .. i]
            if btn then
                hookIconFrame(btn, "actionbar")
            end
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
                            scheduleRefresh("cooldowns", false)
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
                            scheduleRefresh("buffs", false)
                        end)
                    end
                end
            end
        end
    end
    -- Classic fallback button names if present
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
        updateIconEntry(e.button, e.icon, e.category, true)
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
                scheduleRefresh("actionbar", false)
            end
        end)
    end

    AIO:RegisterEvent("PLAYER_ENTERING_WORLD", function()
        scanAll()
        scheduleRefresh(nil, false)
    end)

    AIO:RegisterEvent("UNIT_AURA", function(_, unit)
        if unit == "player" and isCategoryEnabled("buffs") then
            scheduleRefresh("buffs", false)
        end
    end)

    C_Timer.After(0.5, function()
        ABF:Refresh()
    end)
    C_Timer.After(2.0, function()
        ABF:Refresh()
    end)
end
