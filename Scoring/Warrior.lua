local _, AIO = ...
if not AIO.Scoring then return end

-- BETA: WARRIOR (Arms 2H — Wowhead Classic #1 Leveling Spec)
local RAGE_SPENDERS = {
    ["mortal strike"] = true, ["whirlwind"] = true, ["overpower"] = true,
    ["heroic strike"] = true, ["cleave"] = true, ["sunder armor"] = true, ["rend"] = true,
}

AIO.Scoring:RegisterClass("WARRIOR", {
    spec = "Arms (2H)",
    beta = false,
    usesNoHitMod = false,
    summary = "Rage Spenders x1.15, Execute x1.15, Sweeping Cleave x1.15",
    ccFreeze = { ["intimidating shout"] = 5.0, ["concussion blow"] = 4.0 },
    cooldowns = {
        ["recklessness"]     = { label = ">> RECKLESSNESS! <<",    r = 1.00, g = 0.24, b = 0.18 },
        ["death wish"]       = { label = ">> DEATH WISH! <<",      r = 1.00, g = 0.30, b = 0.18 },
        ["retaliation"]      = { label = "** RETALIATION! **",     r = 1.00, g = 0.72, b = 0.20 },
        ["sweeping strikes"] = { label = ">> SWEEPING STRIKES! <<",r = 1.00, g = 0.64, b = 0.16 },
        ["berserker rage"]   = { label = ">> BERSERKER RAGE! <<",  r = 1.00, g = 0.42, b = 0.22 },
    },
    finishers = {
        ["execute"] = true, ["mortal strike"] = true, ["bloodthirst"] = true,
    },
    abilities = {
        ["whirlwind"] = true, ["overpower"] = true, ["heroic strike"] = true,
        ["cleave"] = true, ["slam"] = true, ["revenge"] = true, ["shield slam"] = true,
    },

    OnSpellCast = function(_, fight, sName, now, api)
        if not fight then return false end
        fight.flags = fight.flags or {}
        local fl = fight.flags

        if RAGE_SPENDERS[sName] then
            fight.rageSpends = (fight.rageSpends or 0) + 1
            api.AddScore(1.4, false, nil, 110)
            if fight.rageSpends >= 3 then
                AIO.Scoring:GrantBonus(fight, 1.15, "RAGE", api, { 1.00, 0.36, 0.22 })
            end
        end
        if sName == "sweeping strikes" then
            fl.sweepingAt = now
            api.AddScore(1.5, false, nil, 180)
            api.PopMod("+SWEEPING!", 1.00, 0.72, 0.18)
        elseif (sName == "whirlwind" or sName == "cleave") and fl.sweepingAt and (now - fl.sweepingAt) <= 12.0 then
            AIO.Scoring:GrantBonus(fight, 1.15, "CLEAVE", api, { 1.00, 0.56, 0.14 })
        elseif sName == "execute" then
            AIO.Scoring:GrantBonus(fight, 1.15, "EXECUTE", api, { 1.00, 0.22, 0.18 })
            api.AddScore(2.5, true, 0.5, 320)
        end
        return true
    end,
})
