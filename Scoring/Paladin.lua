local _, AIO = ...
if not AIO.Scoring then return end

-- BETA: PALADIN (Retribution — Wowhead Classic #1 Leveling Spec)
AIO.Scoring:RegisterClass("PALADIN", {
    spec = "Retribution",
    beta = false,
    usesNoHitMod = false,
    summary = "Hammer of Justice -> Judgement x1.20, Hammer of Wrath x1.15",
    ccFreeze = { ["hammer of justice"] = 4.5, ["repentance"] = 5.0 },
    cooldowns = {
        ["avenging wrath"]         = { label = ">> AVENGING WRATH! <<", r = 1.00, g = 0.86, b = 0.20 },
        ["divine shield"]          = { label = "** DIVINE SHIELD! **",  r = 1.00, g = 0.94, b = 0.48 },
        ["blessing of protection"] = { label = "** PROTECTION! **",     r = 1.00, g = 0.88, b = 0.36 },
        ["lay on hands"]           = { label = "** LAY ON HANDS! **",   r = 0.42, g = 1.00, b = 0.56 },
    },
    finishers = {
        ["hammer of wrath"] = true, ["judgement"] = true,
    },
    abilities = {
        ["consecration"] = true, ["exorcism"] = true, ["holy shock"] = true, ["crusader strike"] = true,
    },

    OnSpellCast = function(_, fight, sName, now, api)
        if not fight then return false end
        fight.flags = fight.flags or {}
        local fl = fight.flags

        if sName == "hammer of justice" then
            fl.hojAt = now
            api.PopMod("+STUN FREEZE!", 0.28, 0.92, 1.00)
        elseif sName == "judgement" then
            api.AddScore(1.6, false, nil, 140)
            if fl.hojAt and (now - fl.hojAt) <= 5.5 then
                AIO.Scoring:GrantBonus(fight, 1.20, "STUN JUDGE", api, { 1.00, 0.88, 0.24 })
                api.AddScore(2.2, true, 0.4, 240)
            end
        elseif sName == "hammer of wrath" then
            AIO.Scoring:GrantBonus(fight, 1.15, "WRATH", api, { 1.00, 0.82, 0.22 })
            api.AddScore(2.5, true, 0.5, 300)
        elseif sName == "consecration" or sName == "exorcism" then
            api.AddScore(1.4, false, nil, 120)
        end
        return true
    end,
})
