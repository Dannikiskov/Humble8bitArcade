local _, AIO = ...
if not AIO.Scoring then return end

-- BETA: HUNTER (Beast Mastery — Wowhead Classic #1 Leveling Spec)
AIO.Scoring:RegisterClass("HUNTER", {
    spec = "Beast Mastery",
    beta = false,
    usesNoHitMod = true,
    summary = "Untouched Sniper x1.25, Mark+Sting x1.10, Bestial Wrath x1.15",
    ccFreeze = { ["intimidation"] = 3.0, ["freezing trap"] = 6.0, ["scatter shot"] = 4.0 },
    cooldowns = {
        ["bestial wrath"] = { label = ">> BESTIAL WRATH! <<", r = 1.00, g = 0.36, b = 0.16 },
        ["rapid fire"]    = { label = ">> RAPID FIRE! <<",    r = 1.00, g = 0.84, b = 0.22 },
        ["deterrence"]    = { label = "** DETERRENCE! **",    r = 0.42, g = 0.94, b = 0.48 },
        ["readiness"]     = { label = "** READINESS! **",     r = 0.56, g = 0.96, b = 0.42 },
    },
    finishers = {
        ["aimed shot"] = true, ["kill shot"] = true,
    },
    abilities = {
        ["multi-shot"] = true, ["arcane shot"] = true, ["raptor strike"] = true,
        ["mongoose bite"] = true, ["serpent sting"] = true,
    },

    OnSpellCast = function(_, fight, sName, now, api)
        if not fight then return false end
        fight.flags = fight.flags or {}
        local fl = fight.flags

        if sName == "hunter's mark" then
            fl.hasMark = true
        elseif sName == "serpent sting" then
            fl.hasSting = true
            api.AddScore(1.2, false, nil, 100)
        elseif sName == "bestial wrath" or sName == "rapid fire" then
            AIO.Scoring:GrantBonus(fight, 1.15, "OVERDRIVE", api, { 1.00, 0.46, 0.16 })
            api.AddScore(1.8, false, nil, 220)
        elseif sName == "aimed shot" or sName == "multi-shot" or sName == "arcane shot" then
            api.AddScore(1.4, false, nil, 110)
        end

        if fl.hasMark and fl.hasSting then
            AIO.Scoring:GrantBonus(fight, 1.10, "MARKED", api, { 0.42, 0.96, 0.44 })
        end
        return true
    end,
})
