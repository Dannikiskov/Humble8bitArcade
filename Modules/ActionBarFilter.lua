local _, AIO = ...
local ABF = AIO:RegisterModule("ActionBarFilter")

-- True Point-Sampled 8-Bit Hardware Pixel Mosaic — Zero-Combat-Loop Edition!
-- Optimizations to eliminate combat FPS drops:
--   1. Defaults to 8x8 (64 tiles/icon — 2.25x fewer textures than 12x12, chunkier 8-bit look!).
--   2. Uses a SINGLE 1-texture tintOverlay for out-of-range/OOM/unusable colors (1 C++ call instead of 288!).
--   3. Strict fast-path: if icon texture ID hasn't changed, does ZERO work.
--   4. Zero full-bar scans during combat (icons update individually only when their texture actually changes).
-- Independently toggleable for Action Bars, Blizzard Cooldown Manager, and Player Buffs & Debuffs.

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
local iconMosaics = {}      -- [iconTex] = state (never writes custom fields onto Blizzard textures!)
local iconSuppressAlpha = {} -- [iconTex] = true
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
    if st and st.active then
        for i = 1, st.lastCount do
            local t = st.tiles[i]
            if t then t:Hide() end
        end
        if st.tint then st.tint:Hide() end
        if st.scan then st.scan:Hide() end
        st.active = false
    end
    if iconSuppressAlpha[icon] == nil then
        iconSuppressAlpha[icon] = true
        pcall(icon.SetAlpha, icon, 1)
        iconSuppressAlpha[icon] = nil
    end
end

-- O(1) single-texture tint for Out-of-Range (red), Out-of-Mana (blue), or Unusable (dark)!
-- Zero tile loops during combat usability ticks!
local function updateFastTint(st)
    if not st or not st.active or not st.tint then return end
    local vr, vg, vb = st.vr or 1, st.vg or 1, st.vb or 1
    local desat = st.desat == true
    if (not desat) and vr > 0.92 and vg > 0.92 and vb > 0.92 then
        st.tint:Hide()
    elseif vr > 0.70 and vg < 0.35 and vb < 0.35 then
        -- Out of range: crisp red wash
        st.tint:SetColorTexture(0.85, 0.12, 0.12, 0.45)
        st.tint:Show()
    elseif vb > 0.70 and vr < 0.55 and vg < 0.65 then
        -- Out of mana / energy: crisp blue wash
        st.tint:SetColorTexture(0.16, 0.32, 0.88, 0.45)
        st.tint:Show()
    else
        -- Unusable / desaturated: crisp dark dim
        st.tint:SetColorTexture(0.06, 0.06, 0.08, 0.55)
        st.tint:Show()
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

    local st = iconMosaics[icon]
    local db = AIO.db and AIO.db.actionBarFilter
    local gridN = math.max(6, math.min(12, tonumber(db and db.pixelRes) or 8))
    local fMode = (db and db.filter) or "TruePixel"

    -- ULTRA-FAST PATH: if already active with the exact same texture, grid, and filter, do NOTHING!
    if st and st.active and (not forceLayout) and st.lastTex == tex and st.lastGrid == gridN and st.lastFilter == fMode then
        return
    end

    local total = gridN * gridN
    local host = (icon.GetParent and icon:GetParent()) or button
    if not st then
        local tint = host:CreateTexture(nil, "ARTWORK", nil, 2)
        tint._aioKeep = true
        tint:SetAllPoints(icon)
        tint:Hide()
        st = {
            tiles = {},
            tint = tint,
            scan = nil,
            lastGrid = 0,
            lastFilter = nil,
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
    local needFilter = needLayout or (st.lastFilter ~= fMode) or (not st.active)

    local fDesat, fr, fg, fb, showCRT = getFilterParams()
    local tileW = w / gridN
    local tileH = h / gridN
    local uvMin, uvSpan = 0.07, 0.86
    local eps = 0.0001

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
            t:SetSize(tileW + 0.4, tileH + 0.4)
            local u = uvMin + ((col + 0.5) / gridN) * uvSpan
            local v = uvMin + ((row + 0.5) / gridN) * uvSpan
            t:SetTexCoord(u - eps, u + eps, v - eps, v + eps)
        end
        if needTex then
            pcall(t.SetTexture, t, tex)
        end
        if needFilter then
            t:SetDesaturated(fDesat)
            t:SetVertexColor(fr, fg, fb, 1)
        end
        t:Show()
    end
    for idx = total + 1, #st.tiles do
        st.tiles[idx]:Hide()
    end

    st.lastGrid = gridN
    st.lastFilter = fMode
    st.lastW = w
    st.lastH = h
    st.lastTex = tex
    st.lastCount = total

    if showCRT then
        if not st.scan then
            local sc = host:CreateTexture(nil, "ARTWORK", nil, 3)
            sc._aioKeep = true
            sc:SetAllPoints(icon)
            sc:SetTexture(AIO.Theme:Media("Filter_CRTHeavy"))
            sc:SetAlpha(0.60)
            st.scan = sc
        end
        st.scan:Show()
    elseif st.scan then
        st.scan:Hide()
    end

    iconSuppressAlpha[icon] = true
    pcall(icon.SetAlpha, icon, 0)
    iconSuppressAlpha[icon] = nil

    st.active = true
    updateFastTint(st)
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
    -- O(1) tint hook: NEVER loops over tiles! Just updates 1 single tint texture!
    hooksecurefunc(icon, "SetVertexColor", function(selfIcon, r, g, b)
        local st = iconMosaics[selfIcon]
        if not st or not st.active then return end
        local nr = AIO.SafeNumber(r, 1) or 1
        local ng = AIO.SafeNumber(g, 1) or 1
        local nb = AIO.SafeNumber(b, 1) or 1
        if math.abs(nr - (st.vr or 1)) < 0.04 and math.abs(ng - (st.vg or 1)) < 0.04 and math.abs(nb - (st.vb or 1)) < 0.04 then
            return
        end
        st.vr, st.vg, st.vb = nr, ng, nb
        updateFastTint(st)
    end)
    if icon.SetDesaturated then
        hooksecurefunc(icon, "SetDesaturated", function(selfIcon, d)
            local st = iconMosaics[selfIcon]
            if not st or not st.active then return end
            local nd = (AIO.Readable(d) == true or AIO.SafeNumber(d, 0) == 1)
            if nd == (st.desat == true) then return end
            st.desat = nd
            updateFastTint(st)
        end)
    end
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
                if type(viewer.OnAcquireItemFrame) == "function" then
                    hooksecurefunc(viewer, "OnAcquireItemFrame", function(_, item)
                        if item then
                            hookIconFrame(item, "cooldowns")
                            local ic = resolveIconTexture(item)
                            if ic then updateIconEntry(item, ic, "cooldowns", false) end
                        end
                    end)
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
        updateIconEntry(e.button, e.icon, e.category, true)
    end
end

function ABF:Init()
    scanAll()

    -- Only re-scan on entering world or out-of-combat buff/page changes (individual icons self-update on SetTexture!)
    AIO:RegisterEvent("PLAYER_ENTERING_WORLD", function()
        scanAll()
        C_Timer.After(0.2, function() ABF:Refresh() end)
    end)

    AIO:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        scanCooldownViewers()
        scanBuffFrames()
    end)

    C_Timer.After(0.5, function() ABF:Refresh() end)
    C_Timer.After(2.0, function() ABF:Refresh() end)
end
