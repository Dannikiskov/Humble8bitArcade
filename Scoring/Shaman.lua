local _, AIO = ...
if not AIO.Scoring then return end

-- BETA: SHAMAN (Enhancement — Wowhead Classic #1 Leveling Spec)
AIO.Scoring:RegisterClass("SHAMAN", {
    spec = "Enhancement",
    beta = true,
    usesNoHitMod = false,
    summary = "Stormstrike->Shock/LB x1.15, Flurry Crit Tempo x1.15",

    OnSpellCast = function(_, fight, sName, now, api)
        if not fight then return false end
        fight.flags = fight.flags or {}
        local fl = fight.flags

        if sName == "stormstrike" then
            fl.stormstrikeAt = now
            api.AddScore(1.8, false, nil, 160)
        elseif (sName == "earth shock" or sName == "lightning bolt") and fl.stormstrikeAt and (now - fl.stormstrikeAt) <= 12.0 then
            AIO.Scoring:GrantBonus(fight, 1.15, "STORMSURGE", api, { 0.28, 0.82, 1.00 })
            api.AddScore(2.0, true, 0.35, 200)
        elseif sName == "flame shock" or sName == "searing totem" then
            api.AddScore(1.2, false, nil, 100)
        end
        return true
    end,

    OnTargetCrit = function(_, fight, _, api)
        fight.critCount = (fight.critCount or 0) + 1
        if fight.critCount >= 2 then
            AIO.Scoring:GrantBonus(fight, 1.15, "FLURRY", api, { 1.00, 0.86, 0.24 })
        end
    end,
})
