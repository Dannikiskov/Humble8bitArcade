local _, AIO = ...

local FX = {}
AIO.FX = FX

local burstPool = {}
local activeBursts = {}
local flameSparks = {}
local livingPortraits = {}
local targetBlinkers = {}

local animDriver = CreateFrame("Frame", "AIORetroFXDriver", UIParent)
local flameAcc = 0
local flameFrame = 0
local portraitAcc = 0
local portraitStep = 0
local blinkAcc = 0
local blinkPhase = false

function FX:GetIntensity()
    local v = AIO.db and AIO.db.fx and tonumber(AIO.db.fx.fxIntensity)
    if v == nil then return 1.0 end
    return math.max(0.0, math.min(1.0, v))
end

function FX:IsEnabled(subKey)
    local tbl = AIO.db and (AIO.db.fx or AIO.db.retroFX)
    if not tbl then return true end
    if tbl.enabled == false then return false end
    if subKey and tbl[subKey] == false then return false end
    return true
end

-------------------------------------------------------------------------------
-- Optional 8-Bit Chiptune SFX Pack (OFF by default)
-------------------------------------------------------------------------------
local SFX_FILES = {
    rank_up    = "Interface\\AddOns\\Humble8BitArcade\\Media\\SFX\\rank_up.wav",
    high_score = "Interface\\AddOns\\Humble8BitArcade\\Media\\SFX\\high_score.wav",
    finisher   = "Interface\\AddOns\\Humble8BitArcade\\Media\\SFX\\finisher.wav",
    revenge    = "Interface\\AddOns\\Humble8BitArcade\\Media\\SFX\\revenge.wav",
    bounty     = "Interface\\AddOns\\Humble8BitArcade\\Media\\SFX\\bounty.wav",
    victory    = "Interface\\AddOns\\Humble8BitArcade\\Media\\SFX\\victory.wav",
    defeat     = "Interface\\AddOns\\Humble8BitArcade\\Media\\SFX\\defeat.wav",
}
local sfxLastPlayed = {}

function FX:PlaySFX(key, force)
    local path = key and SFX_FILES[key]
    if not path or not PlaySoundFile then return false end
    local tbl = AIO.db and AIO.db.fx
    if (not force) and not (tbl and tbl.sfxEnabled == true) then
        return false
    end
    local now = GetTime()
    if (not force) and sfxLastPlayed[key] and (now - sfxLastPlayed[key]) < 0.12 then
        return false
    end
    sfxLastPlayed[key] = now
    local channel = (tbl and tbl.sfxChannel) or "SFX"
    pcall(PlaySoundFile, path, channel)
    return true
end

function FX:ClearCombatFX(playerFrame)
    -- Immediately clear any active bursts, cooldown overlays & combo flames when leaving combat
    for i = #activeBursts, 1, -1 do
        local bf = activeBursts[i]
        bf:Hide()
        table.remove(activeBursts, i)
        burstPool[#burstPool + 1] = bf
    end
    if _G.Humble8BitUFRogueCDOverlay then _G.Humble8BitUFRogueCDOverlay:Hide() end
    if playerFrame and self.SetComboFlameLevel then
        self:SetComboFlameLevel(playerFrame, 0, 5)
    end
end

-------------------------------------------------------------------------------
-- 1. Recycled 4-Frame 8-Bit Sprite Sheet Bursts (SparkBurst & HitSlash)
-------------------------------------------------------------------------------
local function acquireBurst()
    local f = table.remove(burstPool)
    if not f then
        f = CreateFrame("Frame", nil, UIParent)
        f:SetFrameStrata("HIGH")
        f:SetFrameLevel(90)
        f:EnableMouse(false)
        local tex = f:CreateTexture(nil, "OVERLAY")
        tex._aioKeep = true
        tex:SetAllPoints(f)
        tex:SetBlendMode("ADD")
        f.Tex = tex
    end
    return f
end

function FX:SpawnBurst(anchor, kind, r, g, b, size, offX, offY)
    if not anchor or not self:IsEnabled("sparkBursts") then return end
    if anchor.IsVisible and not anchor:IsVisible() then return end
    local inten = self:GetIntensity()
    if inten <= 0.01 then return end

    local f = acquireBurst()
    local sz = math.max(12, math.floor((size or 48) * (0.45 + 0.55 * inten) + 0.5))
    f:SetSize(sz, sz)
    f:ClearAllPoints()
    f:SetPoint("CENTER", anchor, "CENTER", offX or 0, offY or 0)

    local texName = (kind == "slash") and "FX_HitSlash" or "FX_SparkBurst"
    f.Tex:SetTexture(AIO.Theme:Media(texName))
    local cr = type(r) == "number" and r or 1.0
    local cg = type(g) == "number" and g or 0.90
    local cb = type(b) == "number" and b or 0.45
    f.Tex:SetVertexColor(cr, cg, cb, 0.78 * inten)
    f.Tex:SetTexCoord(0, 0.25, 0, 1)

    f._step = 0
    f._acc = 0
    f._stepDur = (kind == "slash") and 0.055 or 0.068
    f:Show()
    activeBursts[#activeBursts + 1] = f
end

-------------------------------------------------------------------------------
-- 2. Classic NES Hit-Flash & Non-Protected Pixel Portrait Shake (Zero Taint!)
-------------------------------------------------------------------------------
local SHAKE_OFFSETS = {
    { -3,  1 },
    {  3, -1 },
    { -2, -1 },
    {  2,  1 },
    {  0,  0 },
}

local function ensureFlashTex(frame)
    if frame._aioHitFlash then return frame._aioHitFlash end
    local flash = frame:CreateTexture(nil, "OVERLAY", nil, 7)
    flash._aioKeep = true
    flash:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    flash:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    flash:SetTexture(AIO.Theme:Media("FX_WhiteFlash"))
    flash:SetBlendMode("ADD")
    flash:Hide()
    frame._aioHitFlash = flash
    return flash
end

function FX:HitFlash(frame, chamber, withSlash)
    if not frame or not self:IsEnabled("hitFlash") then return end
    if frame.IsVisible and not frame:IsVisible() then return end

    -- Rate-limit per frame so fast DoTs look crisp, not strobe-blinding
    local now = GetTime()
    if frame._aioLastHitFX and (now - frame._aioLastHitFX) < 0.16 then return end
    frame._aioLastHitFX = now

    local flash = ensureFlashTex(frame)
    local token = (frame._aioFlashToken or 0) + 1
    frame._aioFlashToken = token

    -- 3-step chunky NES white damage blink!
    local inten = self:GetIntensity()
    local alphas = { 0.88 * inten, 0.0, 0.52 * inten, 0.0 }
    for i = 1, #alphas do
        C_Timer.After((i - 1) * 0.055, function()
            if frame._aioFlashToken ~= token then return end
            local a = alphas[i]
            if a > 0.01 then
                flash:SetAlpha(a)
                flash:Show()
            else
                flash:Hide()
            end
        end)
    end

    -- Stepped pixel shake on portrait sprite (pure non-protected texture offset: 100% combat-safe!)
    if chamber and chamber.PixelSprite and chamber.PixelSprite:IsShown() then
        local sp = chamber.PixelSprite
        local pad = chamber.isMajor and 8 or 5
        local pToken = (chamber._aioShakeToken or 0) + 1
        chamber._aioShakeToken = pToken
        for i = 1, #SHAKE_OFFSETS do
            local ox, oy = SHAKE_OFFSETS[i][1], SHAKE_OFFSETS[i][2]
            C_Timer.After((i - 1) * 0.042, function()
                if chamber._aioShakeToken ~= pToken then return end
                sp:ClearAllPoints()
                sp:SetPoint("TOPLEFT", chamber, "TOPLEFT", pad + ox, -pad + oy)
                sp:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -pad + ox, pad + oy)
            end)
        end
    end

    if withSlash then
        self:SpawnBurst(chamber or frame, "slash", 1.0, 0.96, 0.72, 64, 0, 0)
    end
end

-------------------------------------------------------------------------------
-- 2B. WILD 8-BIT BOSS / ENEMY K.O. DEATH EXPLOSION! (Mega Man / Castlevania)
-------------------------------------------------------------------------------
local DEATH_QUAKE_OFFSETS = {
    { -8,  4 }, {  8, -4 }, { -7, -5 }, {  7,  5 }, { -6,  3 },
    {  6, -3 }, { -4, -3 }, {  4,  3 }, { -2,  1 }, {  0,  0 },
}

local SHARD_COLORS = {
    { 1.00, 0.96, 0.70 }, -- Blazing White-Gold
    { 1.00, 0.62, 0.12 }, -- Arcade Fire Orange
    { 0.98, 0.20, 0.18 }, -- Boss Crimson Red
    { 1.00, 0.86, 0.18 }, -- 8-Bit Gold
    { 0.92, 0.88, 0.82 }, -- Bone / Spark White
}

local koOverlay
local koShards = {}
local activeShards = {}
local koStampFS

local function ensureKOOverlay()
    if koOverlay then return koOverlay end
    koOverlay = CreateFrame("Frame", "Humble8BitTargetKOOverlay", UIParent)
    koOverlay:SetFrameStrata("DIALOG")
    koOverlay:SetFrameLevel(90)
    koOverlay:EnableMouse(false)
    koOverlay:SetSize(320, 120)
    koOverlay:Hide()

    -- Pool of 20 chunky 8-bit pixel debris shards
    for i = 1, 20 do
        local sq = koOverlay:CreateTexture(nil, "OVERLAY", nil, 6)
        sq._aioKeep = true
        sq:SetColorTexture(1, 1, 1, 1)
        sq:Hide()
        koShards[i] = sq
    end

    koStampFS = koOverlay:CreateFontString(nil, "OVERLAY", nil, 7)
    koStampFS:SetPoint("CENTER", koOverlay, "CENTER", 0, 4)
    AIO.Theme:StyleDisplayFont(koStampFS, 20, "THICKOUTLINE", "accent")
    koStampFS:Hide()

    -- Stepped 15fps 8-bit arcade physics ticker for flying pixel debris
    local shardAcc = 0
    koOverlay:SetScript("OnUpdate", function(_, dt)
        if #activeShards == 0 then return end
        shardAcc = shardAcc + dt
        if shardAcc < 0.045 then return end -- crisp ~22fps stepped retro motion
        local stepDt = shardAcc
        shardAcc = 0
        for i = #activeShards, 1, -1 do
            local s = activeShards[i]
            s.age = s.age + stepDt
            if s.age >= s.life then
                s.tex:Hide()
                table.remove(activeShards, i)
            else
                s.vy = s.vy - 420 * stepDt
                s.x = s.x + s.vx * stepDt
                s.y = s.y + s.vy * stepDt
                -- Quantize to 2px 8-bit grid
                local qx = math.floor(s.x * 0.5 + 0.5) * 2
                local qy = math.floor(s.y * 0.5 + 0.5) * 2
                s.tex:ClearAllPoints()
                s.tex:SetPoint("CENTER", koOverlay, "CENTER", qx, qy)
                -- Blink out during final 30% of life like NES sprites!
                local frac = s.age / s.life
                if frac > 0.68 then
                    s.blink = not s.blink
                    s.tex:SetAlpha(s.blink and 1 or 0)
                else
                    s.tex:SetAlpha(1)
                end
            end
        end
    end)

    return koOverlay
end

function FX:TargetDeathExplosion(frame, chamber, isEliteOrBoss)
    if not frame or not self:IsEnabled("hitFlash") then return end
    if frame.IsVisible and not frame:IsVisible() then return end

    local now = GetTime()
    if frame._aioLastKO and (now - frame._aioLastKO) < 0.50 then return end
    frame._aioLastKO = now

    -- Anchor non-protected KO overlay at Target frame's exact screen center
    -- (continues playing smoothly even if player clears target!)
    local ov = ensureKOOverlay()
    local cx, cy = frame:GetCenter()
    local sc = (frame.GetEffectiveScale and frame:GetEffectiveScale()) or 1
    local uSc = (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    local fw = (frame:GetWidth() or 258) * (sc / uSc)
    local fh = (frame:GetHeight() or 52) * (sc / uSc)
    ov:SetSize(math.max(200, fw + 80), math.max(90, fh + 60))
    ov:ClearAllPoints()
    if cx and cy then
        ov:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * (sc / uSc), cy * (sc / uSc))
    else
        ov:SetPoint("CENTER", UIParent, "CENTER", 260, -160)
    end
    ov:Show()

    local koToken = (ov._aioKOToken or 0) + 1
    ov._aioKOToken = koToken

    -- 1. Violent 6-step NES boss-death strobe (white / crimson / gold) on Target frame
    local flash = ensureFlashTex(frame)
    local fToken = (frame._aioFlashToken or 0) + 1
    frame._aioFlashToken = fToken
    local strobe = {
        { 1.00, 1.00, 1.00, 0.95 },
        { 1.00, 0.16, 0.16, 0.85 },
        { 1.00, 0.96, 0.72, 0.90 },
        { 1.00, 0.22, 0.14, 0.75 },
        { 1.00, 0.84, 0.20, 0.65 },
        { 1.00, 1.00, 1.00, 0.00 },
    }
    for i = 1, #strobe do
        C_Timer.After((i - 1) * 0.055, function()
            if frame._aioFlashToken ~= fToken then return end
            local c = strobe[i]
            if c[4] > 0 then
                flash:SetVertexColor(c[1], c[2], c[3], 1)
                flash:SetAlpha(c[4])
                flash:Show()
            else
                flash:SetVertexColor(1, 1, 1, 1)
                flash:Hide()
            end
        end)
    end

    -- 2. Wild 10-step stepped pixel earthquake on Portrait Sprite!
    if chamber and chamber.PixelSprite and chamber.PixelSprite:IsShown() then
        local sp = chamber.PixelSprite
        local pad = chamber.isMajor and 8 or 5
        local pToken = (chamber._aioShakeToken or 0) + 1
        chamber._aioShakeToken = pToken
        chamber._aioQuaking = true
        for i = 1, #DEATH_QUAKE_OFFSETS do
            local ox, oy = DEATH_QUAKE_OFFSETS[i][1], DEATH_QUAKE_OFFSETS[i][2]
            C_Timer.After((i - 1) * 0.045, function()
                if chamber._aioShakeToken ~= pToken then return end
                sp:ClearAllPoints()
                sp:SetPoint("TOPLEFT", chamber, "TOPLEFT", pad + ox, -pad + oy)
                sp:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -pad + ox, pad + oy)
                if i == #DEATH_QUAKE_OFFSETS then
                    chamber._aioQuaking = false
                end
            end)
        end
    end

    -- 3. Double crossed 8-bit X-Slash + 7 Chain-Reaction Boss Explosions across the bar!
    self:SpawnBurst(ov, "slash", 1.00, 0.95, 0.65, 80, 0, 0)
    C_Timer.After(0.08, function()
        self:SpawnBurst(ov, "slash", 1.00, 0.30, 0.22, 74, 24, 4)
    end)

    local halfW = math.floor(fw * 0.45)
    local blasts = {
        { t = 0.02, dx = -halfW + 10, dy =   6, sz = 52, r = 1.00, g = 0.88, b = 0.25 },
        { t = 0.09, dx =  halfW + 12, dy =  -4, sz = 64, r = 1.00, g = 0.36, b = 0.16 },
        { t = 0.16, dx =           0, dy =  10, sz = 68, r = 1.00, g = 0.96, b = 0.68 },
        { t = 0.23, dx = -halfW * 0.4, dy = -8, sz = 56, r = 1.00, g = 0.48, b = 0.14 },
        { t = 0.30, dx =  halfW * 0.5, dy =  8, sz = 60, r = 1.00, g = 0.22, b = 0.20 },
        { t = 0.38, dx = -halfW * 0.8, dy =  2, sz = 54, r = 1.00, g = 0.86, b = 0.26 },
        { t = 0.46, dx =  halfW + 16, dy =   6, sz = 72, r = 1.00, g = 0.98, b = 0.80 },
    }
    for i = 1, #blasts do
        local b = blasts[i]
        C_Timer.After(b.t, function()
            self:SpawnBurst(ov, "sparkle", b.r, b.g, b.b, b.sz, b.dx, b.dy)
        end)
    end

    -- 4. 18-Chunk 8-Bit Pixel Shatter Debris Fountain!
    wipe(activeShards)
    for i = 1, 18 do
        local sq = koShards[i]
        local col = SHARD_COLORS[((i - 1) % #SHARD_COLORS) + 1]
        local sz = (i % 3 == 0) and 9 or ((i % 2 == 0) and 7 or 5)
        local startX = math.random(-halfW, halfW + 18)
        local startY = math.random(-14, 14)
        local angle = (i / 18) * math.pi * 2 + (math.random() - 0.5) * 0.4
        local speed = math.random(95, 220)
        sq:SetSize(sz, sz)
        sq:SetColorTexture(col[1], col[2], col[3], 1)
        sq:ClearAllPoints()
        sq:SetPoint("CENTER", ov, "CENTER", startX, startY)
        sq:SetAlpha(1)
        sq:Show()
        activeShards[#activeShards + 1] = {
            tex  = sq,
            x    = startX,
            y    = startY,
            vx   = math.cos(angle) * speed,
            vy   = math.sin(angle) * speed * 0.7 + math.random(80, 175),
            age  = 0,
            life = 0.55 + math.random() * 0.32,
            blink = true,
        }
    end

    -- 5. Arcade ★ K.O.! ★ / ★ SLAIN! ★ Pixel Stamp Slam!
    if koStampFS then
        koStampFS:SetText(isEliteOrBoss and "* SLAIN! *" or "* K.O.! *")
        koStampFS:ClearAllPoints()
        koStampFS:SetPoint("CENTER", ov, "CENTER", 0, 6)
        koStampFS:SetAlpha(1)
        koStampFS:Show()

        local stampFrames = {
            { t = 0.00, sz = 26, dy =  4, r = 1.00, g = 1.00, b = 1.00, a = 1 },
            { t = 0.07, sz = 22, dy =  8, r = 1.00, g = 0.86, b = 0.16, a = 1 },
            { t = 0.14, sz = 19, dy = 12, r = 1.00, g = 0.28, b = 0.20, a = 1 },
            { t = 0.24, sz = 19, dy = 16, r = 1.00, g = 0.94, b = 0.36, a = 1 },
            { t = 0.38, sz = 19, dy = 22, r = 1.00, g = 0.32, b = 0.22, a = 1 },
            { t = 0.54, sz = 19, dy = 28, r = 1.00, g = 0.88, b = 0.24, a = 1 },
            { t = 0.68, sz = 19, dy = 34, r = 1.00, g = 0.88, b = 0.24, a = 0 },
            { t = 0.76, sz = 19, dy = 38, r = 1.00, g = 0.96, b = 0.72, a = 1 },
            { t = 0.86, sz = 19, dy = 42, r = 1.00, g = 0.96, b = 0.72, a = 0 },
        }
        for i = 1, #stampFrames do
            local sf = stampFrames[i]
            C_Timer.After(0.06 + sf.t, function()
                if ov._aioKOToken ~= koToken then return end
                AIO.Theme:StyleDisplayFont(koStampFS, sf.sz, "THICKOUTLINE")
                koStampFS:SetTextColor(sf.r, sf.g, sf.b, 1)
                koStampFS:ClearAllPoints()
                koStampFS:SetPoint("CENTER", ov, "CENTER", 0, sf.dy)
                koStampFS:SetAlpha(sf.a)
                if i == #stampFrames then
                    koStampFS:Hide()
                end
            end)
        end
    end

    C_Timer.After(1.05, function()
        if ov._aioKOToken == koToken then
            ov:Hide()
        end
    end)
end

-- Non-colliding 8-Bit Nameplate Death Burst & Eviscerate Finisher (runs directly on nameplate border!)
function FX:NameplateDeathBurst(frame, isEliteOrBoss)
    if not frame or not self:IsEnabled("hitFlash") then return end
    if frame.IsVisible and not frame:IsVisible() then return end

    local now = GetTime()
    if frame._aioLastNPKO and (now - frame._aioLastNPKO) < 0.60 then return end
    frame._aioLastNPKO = now

    local flash = ensureFlashTex(frame)
    local fToken = (frame._aioFlashToken or 0) + 1
    frame._aioFlashToken = fToken
    local strobe = {
        { 1.00, 1.00, 1.00, 0.92 },
        { 1.00, 0.20, 0.16, 0.80 },
        { 1.00, 0.92, 0.45, 0.82 },
        { 1.00, 0.26, 0.18, 0.60 },
        { 1.00, 1.00, 1.00, 0.00 },
    }
    for i = 1, #strobe do
        C_Timer.After((i - 1) * 0.055, function()
            if frame._aioFlashToken ~= fToken then return end
            local c = strobe[i]
            if c[4] > 0 then
                flash:SetVertexColor(c[1], c[2], c[3], 1)
                flash:SetAlpha(c[4])
                flash:Show()
            else
                flash:SetVertexColor(1, 1, 1, 1)
                flash:Hide()
            end
        end)
    end

    local sz = isEliteOrBoss and 56 or 44
    self:SpawnBurst(frame, "slash", 1.00, 0.95, 0.60, sz, 0, 0)
    C_Timer.After(0.06, function()
        self:SpawnBurst(frame, "slash", 1.00, 0.28, 0.20, sz - 4, 12, 2)
    end)
    self:SpawnBurst(frame, "sparkle", 1.00, 0.88, 0.24, sz, -16, 4)
    C_Timer.After(0.10, function()
        self:SpawnBurst(frame, "sparkle", 1.00, 0.36, 0.16, sz + 4, 16, -2)
    end)
    C_Timer.After(0.20, function()
        self:SpawnBurst(frame, "sparkle", 1.00, 0.96, 0.72, sz + 8, 0, 6)
    end)
end

function FX:NameplateEviscerate(frame, cp)
    if not frame or not self:IsEnabled("hitFlash") then return end
    if frame.IsVisible and not frame:IsVisible() then return end
    cp = math.max(1, math.min(5, tonumber(cp) or 1))

    local inten = self:GetIntensity()
    local flash = ensureFlashTex(frame)
    local fToken = (frame._aioFlashToken or 0) + 1
    frame._aioFlashToken = fToken
    local steps = {
        { 1.00, 1.00, 1.00, 0.92 * inten },
        { 1.00, (cp >= 4) and 0.22 or 0.45, 0.16, 0.78 * inten },
        { 1.00, 0.90, 0.35, 0.55 * inten },
        { 1.00, 1.00, 1.00, 0.00 },
    }
    for i = 1, #steps do
        C_Timer.After((i - 1) * 0.05, function()
            if frame._aioFlashToken ~= fToken then return end
            local c = steps[i]
            if c[4] > 0.01 then
                flash:SetVertexColor(c[1], c[2], c[3], 1)
                flash:SetAlpha(c[4])
                flash:Show()
            else
                flash:SetVertexColor(1, 1, 1, 1)
                flash:Hide()
            end
        end)
    end

    local sz = 38 + cp * 6
    self:SpawnBurst(frame, "slash", 1.00, 0.26, 0.18, sz, 0, 0)
    if cp >= 3 then
        C_Timer.After(0.06, function()
            self:SpawnBurst(frame, "slash", 1.00, 0.92, 0.34, sz, 10, 2)
        end)
    end
    for i = 1, cp do
        local dx = (i - (cp + 1) * 0.5) * 14
        C_Timer.After((i - 1) * 0.045, function()
            self:SpawnBurst(frame, "sparkle", 1.00, (cp >= 4) and 0.32 or 0.78, 0.18, 32 + cp * 4, dx, 2)
        end)
    end
end

-------------------------------------------------------------------------------
-- 2C. ROGUE COMBAT JUICE: Cooldown Overdrive, Sinister Strike & 1-5 CP Eviscerate!
-------------------------------------------------------------------------------
local cdOverlay
local cdStampFS

local function ensureCDOverlay()
    if cdOverlay then return cdOverlay end
    cdOverlay = CreateFrame("Frame", "Humble8BitUFRogueCDOverlay", UIParent)
    cdOverlay:SetFrameStrata("DIALOG")
    cdOverlay:SetFrameLevel(92)
    cdOverlay:EnableMouse(false)
    cdOverlay:SetSize(320, 110)
    cdOverlay:Hide()

    cdStampFS = cdOverlay:CreateFontString(nil, "OVERLAY", nil, 7)
    cdStampFS:SetPoint("CENTER", cdOverlay, "CENTER", 0, 18)
    AIO.Theme:StyleDisplayFont(cdStampFS, 20, "THICKOUTLINE", "accent")
    cdStampFS:Hide()
    return cdOverlay
end

function FX:RogueCooldownPop(playerFrame, chamber, label, r, g, b)
    if not playerFrame or not self:IsEnabled("hitFlash") then return end
    r, g, b = r or 1.0, g or 0.86, b or 0.20

    -- 1. 4-step power-up color strobe on Player Frame
    local flash = ensureFlashTex(playerFrame)
    local fToken = (playerFrame._aioFlashToken or 0) + 1
    playerFrame._aioFlashToken = fToken
    local strobe = {
        { 1.0, 1.0, 1.0, 0.90 },
        { r,   g,   b,   0.85 },
        { 1.0, 1.0, 1.0, 0.65 },
        { r,   g,   b,   0.55 },
        { 1.0, 1.0, 1.0, 0.00 },
    }
    for i = 1, #strobe do
        C_Timer.After((i - 1) * 0.06, function()
            if playerFrame._aioFlashToken ~= fToken then return end
            local c = strobe[i]
            if c[4] > 0 then
                flash:SetVertexColor(c[1], c[2], c[3], 1)
                flash:SetAlpha(c[4])
                flash:Show()
            else
                flash:SetVertexColor(1, 1, 1, 1)
                flash:Hide()
            end
        end)
    end

    -- 2. Portrait power-up hop!
    if chamber and chamber.PixelSprite and chamber.PixelSprite:IsShown() then
        local sp = chamber.PixelSprite
        local pad = chamber.isMajor and 8 or 5
        local pToken = (chamber._aioShakeToken or 0) + 1
        chamber._aioShakeToken = pToken
        chamber._aioQuaking = true
        local hops = { { 0, 5 }, { 0, 8 }, { 0, 4 }, { 0, 0 } }
        for i = 1, #hops do
            C_Timer.After((i - 1) * 0.055, function()
                if chamber._aioShakeToken ~= pToken then return end
                sp:ClearAllPoints()
                sp:SetPoint("TOPLEFT", chamber, "TOPLEFT", pad + hops[i][1], -pad + hops[i][2])
                sp:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -pad + hops[i][1], pad + hops[i][2])
                if i == #hops then chamber._aioQuaking = false end
            end)
        end
    end

    -- 3. 5 staggered 8-bit sparkle power bursts around Player Frame + Portrait!
    local ov = ensureCDOverlay()
    local cx, cy = playerFrame:GetCenter()
    local sc = (playerFrame.GetEffectiveScale and playerFrame:GetEffectiveScale()) or 1
    local uSc = (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    local fw = (playerFrame:GetWidth() or 258) * (sc / uSc)
    ov:ClearAllPoints()
    if cx and cy then
        ov:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * (sc / uSc), cy * (sc / uSc))
    else
        ov:SetPoint("CENTER", UIParent, "CENTER", -255, -175)
    end
    ov:Show()

    local tok = (ov._aioCDTok or 0) + 1
    ov._aioCDTok = tok
    local halfW = math.floor(fw * 0.42)
    -- Toned-down 3 crisp bursts (no variable shadowing on blue channel `b`!)
    local bursts = {
        { t = 0.00, dx = -halfW - 10, dy =  4, sz = 36 },
        { t = 0.09, dx =           0, dy = 10, sz = 38 },
        { t = 0.18, dx =  halfW,      dy =  4, sz = 34 },
    }
    for i = 1, #bursts do
        local br = bursts[i]
        C_Timer.After(br.t, function()
            if ov._aioCDTok ~= tok or not ov:IsShown() then return end
            self:SpawnBurst(ov, "sparkle", r, g, b, br.sz, br.dx, br.dy)
        end)
    end

    -- 4. Arcade Power-Up Stamp Slam above Player Frame!
    if cdStampFS then
        cdStampFS:SetText(label or "* OVERDRIVE! *")
        cdStampFS:Show()
        local frames = {
            { t = 0.00, sz = 23, dy = 24, rr = 1.0, gg = 1.0, bb = 1.0, a = 1 },
            { t = 0.07, sz = 19, dy = 28, rr = r,   gg = g,   bb = b,   a = 1 },
            { t = 0.16, sz = 17, dy = 32, rr = 1.0, gg = 1.0, bb = 1.0, a = 1 },
            { t = 0.28, sz = 17, dy = 36, rr = r,   gg = g,   bb = b,   a = 1 },
            { t = 0.52, sz = 17, dy = 42, rr = r,   gg = g,   bb = b,   a = 1 },
            { t = 0.72, sz = 17, dy = 46, rr = r,   gg = g,   bb = b,   a = 0 },
            { t = 0.80, sz = 17, dy = 50, rr = 1.0, gg = 1.0, bb = 1.0, a = 1 },
            { t = 0.90, sz = 17, dy = 54, rr = 1.0, gg = 1.0, bb = 1.0, a = 0 },
        }
        for i = 1, #frames do
            local sf = frames[i]
            C_Timer.After(sf.t, function()
                if ov._aioCDTok ~= tok then return end
                AIO.Theme:StyleDisplayFont(cdStampFS, sf.sz, "THICKOUTLINE")
                cdStampFS:SetTextColor(sf.rr, sf.gg, sf.bb, 1)
                cdStampFS:ClearAllPoints()
                cdStampFS:SetPoint("CENTER", ov, "CENTER", 0, sf.dy)
                cdStampFS:SetAlpha(sf.a)
                if i == #frames then cdStampFS:Hide() end
            end)
        end
    end

    C_Timer.After(1.05, function()
        if ov._aioCDTok == tok then ov:Hide() end
    end)
end

function FX:SinisterStrikeHit(targetFrame, chamber)
    if not targetFrame or not self:IsEnabled("hitFlash") then return end
    if targetFrame.IsVisible and not targetFrame:IsVisible() then return end

    -- Punchy amber-white 2-step flash on Target
    local inten = self:GetIntensity()
    local flash = ensureFlashTex(targetFrame)
    local fToken = (targetFrame._aioFlashToken or 0) + 1
    targetFrame._aioFlashToken = fToken
    local steps = {
        { 1.00, 0.92, 0.55, 0.85 * inten },
        { 1.00, 0.65, 0.18, 0.50 * inten },
        { 1.00, 1.00, 1.00, 0.00 },
    }
    for i = 1, #steps do
        C_Timer.After((i - 1) * 0.05, function()
            if targetFrame._aioFlashToken ~= fToken then return end
            local c = steps[i]
            if c[4] > 0.01 then
                flash:SetVertexColor(c[1], c[2], c[3], 1)
                flash:SetAlpha(c[4])
                flash:Show()
            else
                flash:SetVertexColor(1, 1, 1, 1)
                flash:Hide()
            end
        end)
    end

    -- Crisp diagonal sword slash + sparkle directly across Target!
    self:SpawnBurst(chamber or targetFrame, "slash", 1.00, 0.92, 0.45, 72, 0, 0)
    self:SpawnBurst(targetFrame, "sparkle", 1.00, 0.78, 0.22, 48, 0, 0)

    -- Quick portrait recoil
    if chamber and chamber.PixelSprite and chamber.PixelSprite:IsShown() then
        local sp = chamber.PixelSprite
        local pad = chamber.isMajor and 8 or 5
        local pToken = (chamber._aioShakeToken or 0) + 1
        chamber._aioShakeToken = pToken
        chamber._aioQuaking = true
        local recoil = { { -5, 2 }, { 4, -2 }, { -2, 1 }, { 0, 0 } }
        for i = 1, #recoil do
            C_Timer.After((i - 1) * 0.04, function()
                if chamber._aioShakeToken ~= pToken then return end
                sp:ClearAllPoints()
                sp:SetPoint("TOPLEFT", chamber, "TOPLEFT", pad + recoil[i][1], -pad + recoil[i][2])
                sp:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -pad + recoil[i][1], pad + recoil[i][2])
                if i == #recoil then chamber._aioQuaking = false end
            end)
        end
    end
end

function FX:EviscerateFinisher(targetFrame, chamber, cp)
    if not targetFrame or not self:IsEnabled("hitFlash") then return end
    if targetFrame.IsVisible and not targetFrame:IsVisible() then return end
    cp = math.max(1, math.min(5, tonumber(cp) or 1))

    local ov = ensureKOOverlay()
    local cx, cy = targetFrame:GetCenter()
    local sc = (targetFrame.GetEffectiveScale and targetFrame:GetEffectiveScale()) or 1
    local uSc = (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    local fw = (targetFrame:GetWidth() or 258) * (sc / uSc)
    local fh = (targetFrame:GetHeight() or 52) * (sc / uSc)
    ov:SetSize(math.max(200, fw + 80), math.max(90, fh + 60))
    ov:ClearAllPoints()
    if cx and cy then
        ov:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * (sc / uSc), cy * (sc / uSc))
    else
        ov:SetPoint("CENTER", UIParent, "CENTER", 255, -175)
    end
    ov:Show()

    local tok = (ov._aioKOToken or 0) + 1
    ov._aioKOToken = tok
    local halfW = math.floor(fw * 0.44)

    -- 1. Strobe intensity scales with Combo Points (2 steps at 1CP -> 5 violent steps at 5CP!)
    local flash = ensureFlashTex(targetFrame)
    local fToken = (targetFrame._aioFlashToken or 0) + 1
    targetFrame._aioFlashToken = fToken
    local strobeCount = cp + 1
    for i = 1, strobeCount do
        C_Timer.After((i - 1) * 0.05, function()
            if targetFrame._aioFlashToken ~= fToken then return end
            if i == strobeCount then
                flash:SetVertexColor(1, 1, 1, 1)
                flash:Hide()
            else
                if i % 2 == 1 then
                    flash:SetVertexColor(1.0, 0.96, 0.72, 1)
                else
                    flash:SetVertexColor(1.0, 0.18, 0.16, 1)
                end
                flash:SetAlpha(0.65 + cp * 0.06)
                flash:Show()
            end
        end)
    end

    -- 2. Portrait quake amplitude & duration scale with Combo Points!
    if chamber and chamber.PixelSprite and chamber.PixelSprite:IsShown() then
        local sp = chamber.PixelSprite
        local pad = chamber.isMajor and 8 or 5
        local pToken = (chamber._aioShakeToken or 0) + 1
        chamber._aioShakeToken = pToken
        chamber._aioQuaking = true
        local amp = 2 + cp * 1.4 -- 3.4px at 1CP up to 9px at 5CP!
        local steps = 3 + cp
        for i = 1, steps do
            C_Timer.After((i - 1) * 0.042, function()
                if chamber._aioShakeToken ~= pToken then return end
                local ox, oy = 0, 0
                if i < steps then
                    local sign = (i % 2 == 1) and -1 or 1
                    ox = math.floor(sign * amp * (1 - (i - 1) / steps))
                    oy = math.floor(((i % 3 == 0) and 1 or -1) * (amp * 0.55))
                end
                sp:ClearAllPoints()
                sp:SetPoint("TOPLEFT", chamber, "TOPLEFT", pad + ox, -pad + oy)
                sp:SetPoint("BOTTOMRIGHT", chamber, "BOTTOMRIGHT", -pad + ox, pad + oy)
                if i == steps then chamber._aioQuaking = false end
            end)
        end
    end

    -- 3. Slashes & Explosions scale from 1 slash (1-2CP) to TRIPLE X-SLASH + 6 Blasts (5CP)!
    self:SpawnBurst(ov, "slash", 1.00, 0.92, 0.45, 62 + cp * 6, 0, 0)
    if cp >= 3 then
        C_Timer.After(0.06, function()
            self:SpawnBurst(ov, "slash", 1.00, 0.24, 0.18, 68 + cp * 5, 18, 4)
        end)
    end
    if cp >= 5 then
        C_Timer.After(0.12, function()
            self:SpawnBurst(ov, "slash", 1.00, 0.98, 0.80, 96, -16, -2)
        end)
    end

    local numBlasts = cp + 1 -- 2 blasts at 1CP -> 6 blasts at 5CP!
    for i = 1, numBlasts do
        C_Timer.After((i - 1) * 0.065, function()
            local dx = math.random(-halfW, halfW + 14)
            local dy = math.random(-10, 12)
            local sz = 44 + cp * 6
            local col = SHARD_COLORS[((i - 1) % #SHARD_COLORS) + 1]
            self:SpawnBurst(ov, "sparkle", col[1], col[2], col[3], sz, dx, dy)
        end)
    end

    -- 4. Flying 8-Bit Pixel Debris Shards (3CP+ spawns 6 -> 10 -> 14 shards!)
    if cp >= 3 then
        local numShards = (cp == 3) and 6 or ((cp == 4) and 10 or 14)
        for i = 1, numShards do
            local sq = koShards[i]
            if sq then
                local col = SHARD_COLORS[((i - 1) % #SHARD_COLORS) + 1]
                local sz = (cp >= 5 and i % 2 == 0) and 9 or 6
                local startX = math.random(-halfW, halfW + 14)
                local startY = math.random(-10, 10)
                local angle = (i / numShards) * math.pi * 2 + (math.random() - 0.5) * 0.35
                local speed = math.random(90, 160 + cp * 20)
                sq:SetSize(sz, sz)
                sq:SetColorTexture(col[1], col[2], col[3], 1)
                sq:ClearAllPoints()
                sq:SetPoint("CENTER", ov, "CENTER", startX, startY)
                sq:SetAlpha(1)
                sq:Show()
                activeShards[#activeShards + 1] = {
                    tex = sq, x = startX, y = startY,
                    vx = math.cos(angle) * speed,
                    vy = math.sin(angle) * speed * 0.7 + math.random(70, 145),
                    age = 0, life = 0.45 + cp * 0.07, blink = true,
                }
            end
        end
    end

    -- 5. CP-Scaled Arcade Stamp Slam for 3-5 CP Eviscerate!
    if cp >= 3 and koStampFS then
        local text = (cp >= 5) and "** 5CP EVISCERATE! **" or ("* " .. cp .. "CP EVIS! *")
        local baseSz = (cp >= 5) and 24 or (16 + cp * 2)
        koStampFS:SetText(text)
        koStampFS:Show()
        local stampSteps = {
            { t = 0.00, sz = baseSz + 5, dy = 14, r = 1.0, g = 1.0,  b = 1.0,  a = 1 },
            { t = 0.07, sz = baseSz,     dy = 18, r = 1.0, g = 0.24, b = 0.18, a = 1 },
            { t = 0.16, sz = baseSz - 2, dy = 22, r = 1.0, g = 0.88, b = 0.18, a = 1 },
            { t = 0.34, sz = baseSz - 2, dy = 28, r = 1.0, g = 0.26, b = 0.18, a = 1 },
            { t = 0.56, sz = baseSz - 2, dy = 34, r = 1.0, g = 0.92, b = 0.24, a = 0 },
            { t = 0.64, sz = baseSz - 2, dy = 38, r = 1.0, g = 0.96, b = 0.72, a = 1 },
            { t = 0.74, sz = baseSz - 2, dy = 42, r = 1.0, g = 0.96, b = 0.72, a = 0 },
        }
        for i = 1, #stampSteps do
            local sf = stampSteps[i]
            C_Timer.After(sf.t, function()
                if ov._aioKOToken ~= tok then return end
                AIO.Theme:StyleDisplayFont(koStampFS, sf.sz, "THICKOUTLINE")
                koStampFS:SetTextColor(sf.r, sf.g, sf.b, 1)
                koStampFS:ClearAllPoints()
                koStampFS:SetPoint("CENTER", ov, "CENTER", 0, sf.dy)
                koStampFS:SetAlpha(sf.a)
                if i == #stampSteps then koStampFS:Hide() end
            end)
        end
    end

    C_Timer.After(0.95, function()
        if ov._aioKOToken == tok then ov:Hide() end
    end)
end

-------------------------------------------------------------------------------
-- 2D. GRADUAL 0 -> 5 COMBO POINT 8-BIT FLAME AURA & RISING EMBERS!
-------------------------------------------------------------------------------
local cpFlameRig
local cpEmbers = {}
local cpActiveEmbers = {}
local cpFlameLevel = 0
local cpEmberAcc = 0
local cpPulseAcc = 0
local cpPulsePhase = 0

local EMBER_COLORS = {
    { 1.00, 0.96, 0.62 }, -- White-Hot Gold
    { 1.00, 0.68, 0.14 }, -- Bright Flame Orange
    { 0.98, 0.28, 0.14 }, -- Molten Crimson
    { 1.00, 0.86, 0.22 }, -- Arcade Yellow
}

local FLAME_SLOTS = {
    -- Tasteful, toned-down 1 -> 5 CP flame positions & sizes
    { xFrac =  0.00, yOff = 6, minCP = 1, sz = 12, r = 1.00, g = 0.78, b = 0.24 },
    { xFrac = -0.32, yOff = 5, minCP = 2, sz = 14, r = 1.00, g = 0.64, b = 0.18 },
    { xFrac =  0.32, yOff = 5, minCP = 3, sz = 15, r = 1.00, g = 0.52, b = 0.16 },
    { xFrac = -0.52, yOff = 4, minCP = 4, sz = 17, r = 1.00, g = 0.44, b = 0.14 }, -- Portrait Medallion flame
    { xFrac =  0.46, yOff = 5, minCP = 5, sz = 19, r = 1.00, g = 0.34, b = 0.14 },
}

local function onCPFlameUpdate(self, dt)
    if cpFlameLevel <= 0 then
        self:SetScript("OnUpdate", nil)
        return
    end

    -- 1. Gentle stepped 8-bit fire aura breathing
    cpPulseAcc = cpPulseAcc + dt
    local pulseInterval = (cpFlameLevel >= 5) and 0.24 or 0.32
    if cpPulseAcc >= pulseInterval then
        cpPulseAcc = 0
        cpPulsePhase = 1 - cpPulsePhase
        if self.Glow then
            local baseA = 0.08 + cpFlameLevel * 0.07
            local boost = (cpPulsePhase == 1) and (cpFlameLevel * 0.015) or 0
            self.Glow:SetAlpha(math.min(0.48, baseA + boost))
        end
        if cpFlameLevel >= 5 and self.OwnerFrame then
            if cpPulsePhase == 1 then
                AIO.Theme:SetBorderColor(self.OwnerFrame, 1.00, 0.78, 0.24, 1.0, true)
            else
                AIO.Theme:SetBorderColor(self.OwnerFrame, 0.98, 0.42, 0.16, 1.0, true)
            end
        end
    end

    -- 2. Subtle stepped rising 8-bit pixel embers (3 CP -> 5 CP)
    cpEmberAcc = cpEmberAcc + dt
    if cpEmberAcc < 0.07 then return end
    local step = cpEmberAcc
    cpEmberAcc = 0

    local fw = (self.OwnerFrame and self.OwnerFrame:GetWidth()) or 258
    if cpFlameLevel >= 3 then
        local spawnChance = (cpFlameLevel == 3 and 0.16) or (cpFlameLevel == 4 and 0.30) or 0.48
        if math.random() < spawnChance and #cpActiveEmbers < 6 then
            local sq = table.remove(cpEmbers)
            if sq then
                local col = EMBER_COLORS[math.random(1, #EMBER_COLORS)]
                local sz = (cpFlameLevel >= 5 and math.random() < 0.35) and 3 or 2
                local sx = math.random(-math.floor(fw * 0.50), math.floor(fw * 0.44))
                local sy = math.random(-4, 8)
                sq:SetSize(sz, sz)
                sq:SetColorTexture(col[1], col[2], col[3], 0.9)
                sq:ClearAllPoints()
                sq:SetPoint("TOP", self, "TOP", sx, sy)
                sq:SetAlpha(0.9)
                sq:Show()
                cpActiveEmbers[#cpActiveEmbers + 1] = {
                    tex = sq, x = sx, y = sy,
                    vx = math.random(-10, 10),
                    vy = math.random(20, 30 + cpFlameLevel * 4),
                    age = 0,
                    life = 0.40 + math.random() * 0.28,
                    blink = true,
                }
            end
        end
    end

    for i = #cpActiveEmbers, 1, -1 do
        local e = cpActiveEmbers[i]
        e.age = e.age + step
        if e.age >= e.life then
            e.tex:Hide()
            table.remove(cpActiveEmbers, i)
            cpEmbers[#cpEmbers + 1] = e.tex
        else
            e.x = e.x + e.vx * step
            e.y = e.y + e.vy * step
            local qx = math.floor(e.x * 0.5 + 0.5) * 2
            local qy = math.floor(e.y * 0.5 + 0.5) * 2
            e.tex:ClearAllPoints()
            e.tex:SetPoint("TOP", self, "TOP", qx, qy)
            if (e.age / e.life) > 0.65 then
                e.blink = not e.blink
                e.tex:SetAlpha(e.blink and 1 or 0)
            end
        end
    end
end

local function ensureCPFlameRig(playerFrame)
    if cpFlameRig then return cpFlameRig end
    local rig = CreateFrame("Frame", "Humble8BitUFCPFlames", playerFrame)
    rig:SetAllPoints(playerFrame)
    rig:SetFrameLevel(playerFrame:GetFrameLevel() + 8)
    rig:EnableMouse(false)
    rig.OwnerFrame = playerFrame

    -- Warm fiery aura glow behind the Player Frame
    local glow = playerFrame:CreateTexture(nil, "BACKGROUND", nil, -6)
    glow._aioKeep = true
    glow:SetPoint("TOPLEFT", playerFrame, "TOPLEFT", -12, 12)
    glow:SetPoint("BOTTOMRIGHT", playerFrame, "BOTTOMRIGHT", 12, -10)
    glow:SetTexture(AIO.Theme:Media("Border_Glow"))
    glow:SetBlendMode("ADD")
    glow:Hide()
    rig.Glow = glow

    -- 8 animated 4-frame 8-bit pixel flames registered with RetroFX's 10fps flame animator!
    rig.Flames = {}
    for i = 1, #FLAME_SLOTS do
        local fl = rig:CreateTexture(nil, "OVERLAY", nil, 5)
        fl._aioKeep = true
        fl:SetTexture(AIO.Theme:Media("FX_FlameSpark"))
        fl:SetBlendMode("ADD")
        fl:Hide()
        FX:RegisterFlameSpark(fl)
        rig.Flames[i] = fl
    end

    -- Pool of 14 chunky 8-bit rising ember pixels
    for i = 1, 14 do
        local sq = rig:CreateTexture(nil, "OVERLAY", nil, 6)
        sq._aioKeep = true
        sq:SetColorTexture(1, 0.7, 0.2, 1)
        sq:Hide()
        cpEmbers[i] = sq
    end

    cpFlameRig = rig
    return rig
end

function FX:SetComboFlameLevel(playerFrame, cp, maxCP)
    if not playerFrame then return end
    local inCombat = AIO.Readable(UnitAffectingCombat("player")) == true
    if (not inCombat) or (not self:IsEnabled("comboFlames")) or (not self:IsEnabled("animatedSparks")) then
        cp = 0
    end
    cp = math.max(0, math.min(5, tonumber(cp) or 0))
    if maxCP and maxCP > 0 and cp >= maxCP then
        cp = 5 -- Treat max CP (e.g., 5/5) as full level 5!
    end
    cpFlameLevel = cp

    local rig = ensureCPFlameRig(playerFrame)
    local fw = playerFrame:GetWidth() or 258
    local cpBar = playerFrame.ClassPower
    local topY = (cpBar and cpBar:IsShown()) and ((cpBar:GetHeight() or 10) + 6) or 4

    if cp <= 0 then
        rig.Glow:Hide()
        for i = 1, #rig.Flames do rig.Flames[i]:Hide() end
        for i = #cpActiveEmbers, 1, -1 do
            cpActiveEmbers[i].tex:Hide()
            cpEmbers[#cpEmbers + 1] = cpActiveEmbers[i].tex
            table.remove(cpActiveEmbers, i)
        end
        rig:SetScript("OnUpdate", nil)
        -- Restore normal theme border on Player Frame
        local p = AIO.Theme:Get()
        AIO.Theme:SetBorderColor(playerFrame, p.accent[1], p.accent[2], p.accent[3], 1, true)
        return
    end

    -- Toned-down aura glow from subtle amber (1 CP) -> warm fiery orange (5 CP)
    local glowCols = {
        [1] = { 1.00, 0.72, 0.20, 0.10 },
        [2] = { 1.00, 0.60, 0.16, 0.18 },
        [3] = { 1.00, 0.48, 0.14, 0.26 },
        [4] = { 1.00, 0.34, 0.12, 0.36 },
        [5] = { 1.00, 0.28, 0.10, 0.46 },
    }
    local gc = glowCols[cp]
    rig.Glow:SetVertexColor(gc[1], gc[2], gc[3], 1)
    rig.Glow:SetAlpha(gc[4])
    rig.Glow:Show()

    -- Warm up the Player Frame border gradually with CP!
    local borderCols = {
        [1] = { 0.94, 0.78, 0.30 },
        [2] = { 0.98, 0.68, 0.22 },
        [3] = { 1.00, 0.56, 0.18 },
        [4] = { 1.00, 0.44, 0.16 },
        [5] = { 1.00, 0.36, 0.14 },
    }
    local bc = borderCols[cp]
    AIO.Theme:SetBorderColor(playerFrame, bc[1], bc[2], bc[3], 1.0, true)

    -- Show & scale 5 tasteful animated 8-bit flames based on CP tier!
    local sizeMult = 0.85 + cp * 0.06
    for i = 1, #FLAME_SLOTS do
        local slot = FLAME_SLOTS[i]
        local fl = rig.Flames[i]
        if cp >= slot.minCP then
            local sz = math.floor(slot.sz * sizeMult)
            fl:SetSize(sz, math.floor(sz * 1.12))
            fl:ClearAllPoints()
            fl:SetPoint("BOTTOM", playerFrame, "TOP", math.floor(fw * slot.xFrac), topY + slot.yOff - 9)
            fl:SetVertexColor(slot.r, slot.g, slot.b, 0.78)
            fl:Show()
        else
            fl:Hide()
        end
    end

    if not rig:GetScript("OnUpdate") then
        rig:SetScript("OnUpdate", onCPFlameUpdate)
    end
end

-------------------------------------------------------------------------------
-- 3. Classic JRPG Typewriter Banner Text (Escape-Sequence Safe!)
-------------------------------------------------------------------------------
local function tokenizeWoWText(str)
    local tokens = {}
    local i = 1
    local len = #str
    while i <= len do
        local c = string.sub(str, i, i)
        if c == "|" then
            local nxt = string.sub(str, i + 1, i + 1)
            if nxt == "c" and i + 9 <= len then
                tokens[#tokens + 1] = { code = true, s = string.sub(str, i, i + 9) }
                i = i + 10
            elseif nxt == "r" then
                tokens[#tokens + 1] = { code = true, s = "|r" }
                i = i + 2
            else
                tokens[#tokens + 1] = { code = false, s = c }
                i = i + 1
            end
        else
            -- Handle UTF-8 multi-byte characters cleanly (e.g. ★)
            local byte = string.byte(str, i)
            local charLen = 1
            if byte >= 240 then charLen = 4
            elseif byte >= 224 then charLen = 3
            elseif byte >= 192 then charLen = 2 end
            tokens[#tokens + 1] = { code = false, s = string.sub(str, i, math.min(len, i + charLen - 1)) }
            i = i + charLen
        end
    end
    return tokens
end

function FX:Typewriter(fs, fullText, opts)
    if not fs then return end
    fullText = tostring(fullText or "")
    if not self:IsEnabled("typewriter") or fullText == "" then
        fs:SetText(fullText)
        return
    end

    opts = opts or {}
    local stepDelay = opts.speed or 0.022
    local cursor = opts.cursor or "_"
    local tokens = tokenizeWoWText(fullText)
    local tokenID = (fs._aioTypeToken or 0) + 1
    fs._aioTypeToken = tokenID

    local built = ""
    local idx = 0
    local function step()
        if fs._aioTypeToken ~= tokenID then return end
        -- Consume any leading color escape codes along with the next visible glyph
        repeat
            idx = idx + 1
            if idx > #tokens then
                fs:SetText(fullText)
                return
            end
            built = built .. tokens[idx].s
        until not tokens[idx].code

        if idx < #tokens then
            fs:SetText(built .. cursor)
            C_Timer.After(stepDelay, step)
        else
            fs:SetText(fullText)
        end
    end
    step()
end

-------------------------------------------------------------------------------
-- 4. Classic 3-Frame Stepped SNES Menu Pop-Open!
-------------------------------------------------------------------------------
function FX:MenuPop(frame)
    if not frame or not self:IsEnabled("menuPop") then return end
    if InCombatLockdown() and frame.IsProtected and frame:IsProtected() then return end

    local baseScale = frame._aioPopBaseScale or frame:GetScale() or 1.0
    if baseScale <= 0 then baseScale = 1.0 end
    frame._aioPopBaseScale = baseScale

    local token = (frame._aioPopToken or 0) + 1
    frame._aioPopToken = token

    local steps = { 0.86, 0.94, 1.00 }
    for i = 1, #steps do
        C_Timer.After((i - 1) * 0.032, function()
            if frame._aioPopToken ~= token then return end
            if InCombatLockdown() and frame.IsProtected and frame:IsProtected() then return end
            pcall(frame.SetScale, frame, baseScale * steps[i])
        end)
    end
end

-------------------------------------------------------------------------------
-- 5. Shared Lightweight Retro Animation Registries (Flame Sparks, Living Portraits, Target Blink)
-------------------------------------------------------------------------------
function FX:RegisterFlameSpark(tex)
    if not tex or tex._aioFlameReg then return end
    tex._aioFlameReg = true
    tex:SetTexture(AIO.Theme:Media("FX_FlameSpark"))
    tex:SetTexCoord(0, 0.25, 0, 1)
    flameSparks[#flameSparks + 1] = tex
end

function FX:RegisterLivingPortrait(chamber)
    if not chamber or chamber._aioLivingReg then return end
    chamber._aioLivingReg = true
    livingPortraits[#livingPortraits + 1] = chamber
end

function FX:RegisterTargetBlink(frame, isActiveFn)
    if not frame or frame._aioBlinkReg then return end
    frame._aioBlinkReg = true
    targetBlinkers[#targetBlinkers + 1] = { frame = frame, isActive = isActiveFn }
end

-------------------------------------------------------------------------------
-- 6. 8-Bit Level-Up Fanfare Celebration!
-------------------------------------------------------------------------------
function FX:TriggerLevelUpFanfare(bannerFrame, newLevel)
    if not bannerFrame or not self:IsEnabled("sparkBursts") then return end
    local offsets = { { -115, 4 }, { 0, 12 }, { 115, 4 }, { -58, -8 }, { 58, -8 } }
    for i = 1, #offsets do
        local ox, oy = offsets[i][1], offsets[i][2]
        C_Timer.After((i - 1) * 0.14, function()
            if bannerFrame:IsShown() then
                FX:SpawnBurst(bannerFrame, "spark", 1.0, 0.88, 0.28, 66, ox, oy)
            end
        end)
    end
    -- Stepped arcade gold/white border flash!
    local colors = {
        { 1.00, 1.00, 1.00 },
        { 1.00, 0.84, 0.22 },
        { 0.36, 0.94, 1.00 },
        { 1.00, 0.84, 0.22 },
        { 1.00, 1.00, 1.00 },
        { 1.00, 0.84, 0.22 },
    }
    for i = 1, #colors do
        local c = colors[i]
        C_Timer.After((i - 1) * 0.16, function()
            if bannerFrame:IsShown() then
                AIO.Theme:SetBorderColor(bannerFrame, c[1], c[2], c[3], 1.0, true)
            end
        end)
    end
end

-------------------------------------------------------------------------------
-- Single Shared Driver Loop (Zero Idle Overhead, Chunky Stepped Retro Timings!)
-------------------------------------------------------------------------------
animDriver:SetScript("OnUpdate", function(_, dt)
    -- 1. Active 4-frame sprite bursts
    local bi = 1
    while bi <= #activeBursts do
        local f = activeBursts[bi]
        f._acc = f._acc + dt
        if f._acc >= f._stepDur then
            f._acc = f._acc - f._stepDur
            f._step = f._step + 1
            if f._step >= 4 then
                f:Hide()
                table.remove(activeBursts, bi)
                burstPool[#burstPool + 1] = f
            else
                f.Tex:SetTexCoord(f._step * 0.25, (f._step + 1) * 0.25, 0, 1)
                bi = bi + 1
            end
        else
            bi = bi + 1
        end
    end

    if not FX:IsEnabled() then return end

    -- 2. Animated 4-frame pixel flame sparks (Energy bar & Castbars, ~11 FPS)
    if FX:IsEnabled("animatedSparks") and #flameSparks > 0 then
        flameAcc = flameAcc + dt
        if flameAcc >= 0.09 then
            flameAcc = 0
            flameFrame = (flameFrame + 1) % 4
            local u0, u1 = flameFrame * 0.25, (flameFrame + 1) * 0.25
            for i = 1, #flameSparks do
                local t = flameSparks[i]
                if t:IsVisible() then
                    t:SetTexCoord(u0, u1, 0, 1)
                end
            end
        end
    end

    -- 3. 2-frame Living 8-Bit Portrait Idle / Combat Bob!
    if FX:IsEnabled("livingPortraits") and #livingPortraits > 0 then
        local inCombat = AIO.Readable(UnitAffectingCombat("player")) == true
        local interval = inCombat and 0.24 or 0.52
        portraitAcc = portraitAcc + dt
        if portraitAcc >= interval then
            portraitAcc = 0
            portraitStep = 1 - portraitStep
            local dy = (portraitStep == 1) and 1 or 0
            for i = 1, #livingPortraits do
                local ch = livingPortraits[i]
                if ch:IsVisible() and not ch._aioQuaking and ch.PixelSprite and ch.PixelSprite:IsShown() then
                    local pad = ch.isMajor and 8 or 5
                    ch.PixelSprite:ClearAllPoints()
                    ch.PixelSprite:SetPoint("TOPLEFT", ch, "TOPLEFT", pad, -pad + dy)
                    ch.PixelSprite:SetPoint("BOTTOMRIGHT", ch, "BOTTOMRIGHT", -pad, pad + dy)
                end
            end
        end
    end

    -- 4. Stepped 2-Color Blinking Active-Target Border!
    if FX:IsEnabled("targetBlink") and #targetBlinkers > 0 then
        blinkAcc = blinkAcc + dt
        if blinkAcc >= 0.36 then
            blinkAcc = 0
            blinkPhase = not blinkPhase
            local p = AIO.Theme:Get()
            for i = 1, #targetBlinkers do
                local entry = targetBlinkers[i]
                if entry.frame and entry.frame:IsVisible() and entry.isActive and entry.isActive(entry.frame) then
                    if blinkPhase then
                        AIO.Theme:SetBorderColor(entry.frame, 1.0, 0.98, 0.86, 1.0, true)
                    else
                        AIO.Theme:SetBorderColor(entry.frame, p.accent[1], p.accent[2], p.accent[3], 1.0, true)
                    end
                end
            end
        end
    end
end)
