local _, AIO = ...
if not AIO.Scoring then return end

-- FULL v1 SUPPORT: ROGUE (Combat / Leveling)
local ROGUE_COOLDOWNS = {
    ["adrenaline rush"]  = { label = ">> ADRENALINE RUSH! <<", r = 1.00, g = 0.86, b = 0.14 },
    ["blade flurry"]     = { label = ">> BLADE FLURRY! <<",    r = 1.00, g = 0.56, b = 0.16 },
    ["slice and dice"]   = { label = ">> SLICE & DICE! <<",    r = 0.30, g = 0.96, b = 0.44 },
    ["cold blood"]       = { label = "** COLD BLOOD! **",      r = 0.22, g = 0.88, b = 1.00 },
    ["evasion"]          = { label = "** EVASION! **",         r = 0.34, g = 0.92, b = 1.00 },
    ["sprint"]           = { label = ">> SPRINT! <<",          r = 1.00, g = 0.92, b = 0.26 },
    ["vanish"]           = { label = "** VANISH! **",          r = 0.74, g = 0.36, b = 1.00 },
    ["preparation"]      = { label = "** PREPARATION! **",     r = 0.92, g = 0.72, b = 1.00 },
    ["cloak of shadows"] = { label = "** CLOAK OF SHADOWS! **",r = 0.66, g = 0.34, b = 0.98 },
    ["shadowstep"]       = { label = ">> SHADOWSTEP! <<",      r = 0.62, g = 0.30, b = 0.98 },
    ["killing spree"]    = { label = ">> KILLING SPREE! <<",   r = 1.00, g = 0.26, b = 0.20 },
    ["shadow dance"]     = { label = "** SHADOW DANCE! **",    r = 0.58, g = 0.28, b = 0.98 },
    ["shadow blades"]    = { label = ">> SHADOW BLADES! <<",   r = 0.72, g = 0.30, b = 1.00 },
    ["vendetta"]         = { label = "** VENDETTA! **",        r = 1.00, g = 0.22, b = 0.22 },
}

local SINISTER_BUILDERS = {
    ["sinister strike"] = true, ["backstab"] = true, ["ambush"] = true,
    ["hemorrhage"] = true, ["mutilate"] = true, ["ghostly strike"] = true, ["saber slash"] = true,
}

local EVIS_FINISHERS = {
    ["eviscerate"] = true, ["envenom"] = true, ["dispatch"] = true,
}

local ROGUE_CC_FREEZE = {
    ["blind"]       = { dur = 8.0, label = "* BLIND FREEZE! *" },
    ["sap"]         = { dur = 8.0, label = "* SAP FREEZE! *" },
    ["gouge"]       = { dur = 4.5, label = "* GOUGE FREEZE! *" },
    ["cheap shot"]  = { dur = 4.0, label = "* STUN FREEZE! *" },
    ["kidney shot"] = { dur = 2.0, perCP = 1.0, label = "* KIDNEY FREEZE! *" },
    ["kick"]        = { dur = 3.0, label = "* KICK FREEZE! *" },
    ["distract"]    = { dur = 3.5, label = "* FREEZE! *" },
}

local STEALTH_OPENERS = {
    ["cheap shot"] = true, ["ambush"] = true, ["garrote"] = true, ["sap"] = true,
}

local wasStealthed = false
local lastStealthExitTime = 0

local function inStealthWindow(now)
    if IsStealthed and AIO.Readable(IsStealthed()) == true then return true end
    return (now - (lastStealthExitTime or 0)) <= 1.8
end

AIO.Scoring:RegisterClass("ROGUE", {
    spec = "Combat / Leveling",
    beta = false,
    usesNoHitMod = false,
    summary = "Dmg/Sec Cadence, 5CP Eviscerate, Stealth x1.1, CC Freeze",

    OnInit = function()
        wasStealthed = (IsStealthed and AIO.Readable(IsStealthed()) == true) or false
        AIO:RegisterEvent("UPDATE_STEALTH", function()
            local nowSt = (IsStealthed and AIO.Readable(IsStealthed()) == true) or false
            if wasStealthed and not nowSt then
                lastStealthExitTime = GetTime()
            elseif nowSt then
                lastStealthExitTime = 0
            end
            wasStealthed = nowSt
        end)
    end,

    OnFightCreated = function(_, fight, now, api)
        if inStealthWindow(now) then
            fight.stealthOpener = true
            fight._poppedTags = fight._poppedTags or {}
            if not fight._poppedTags.STEALTH and api and api.PopMod then
                fight._poppedTags.STEALTH = true
                api.PopMod("+STEALTH x1.1!", 0.78, 0.46, 1.00)
            end
        end
    end,

    GetFightModifier = function(_, fight)
        if fight and fight.stealthOpener then
            return 1.10, "STEALTH"
        end
        return 1.0, nil
    end,

    OnSpellCast = function(_, fight, sName, now, api)
        if STEALTH_OPENERS[sName] then
            lastStealthExitTime = now
            if fight and not fight.stealthOpener then
                fight.stealthOpener = true
                fight._poppedTags = fight._poppedTags or {}
                if not fight._poppedTags.STEALTH and api.PopMod then
                    fight._poppedTags.STEALTH = true
                    api.PopMod("+STEALTH x1.1!", 0.78, 0.46, 1.00)
                end
            end
        end

        local ccInfo = ROGUE_CC_FREEZE[sName]
        if ccInfo then
            local dur = ccInfo.dur or 4.0
            if ccInfo.perCP then
                local usedCP = api.ConsumeCP()
                dur = dur + usedCP * ccInfo.perCP
            end
            api.TriggerCCFreeze(dur, ccInfo.label, 150)
            api.PopMod("+CC FREEZE!", 0.28, 0.92, 1.00)
            return true
        end

        local cdInfo = ROGUE_COOLDOWNS[sName]
        if cdInfo then
            api.TriggerCooldownPop(cdInfo.label, cdInfo.r, cdInfo.g, cdInfo.b)
            api.AddScore(1.5, false, nil, 250)
            return true
        end

        if SINISTER_BUILDERS[sName] then
            api.SetPendingAbility("SINISTER", nil, 0.60)
            api.TriggerSinisterFX()
            return true
        end

        if EVIS_FINISHERS[sName] then
            local usedCP = api.ConsumeCP()
            api.SetPendingAbility("EVIS", usedCP, 0.65)
            api.TriggerEviscerateFX(usedCP)
            if usedCP >= 4 then
                api.PopMod(string.format("+%dCP FINISHER!", usedCP), 1.00, 0.36, 0.16)
            end
            return true
        end
        return false
    end,
})
