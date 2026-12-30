local _, AIO = ...
if not AIO.Scoring then return end

-- BETA: PRIEST (Shadow / Wand + Spirit Tap — Wowhead Classic #1 Leveling Spec)
AIO.Scoring:RegisterClass("PRIEST", {
    spec = "Shadow (Wand/Spirit)",
    beta = false,
    usesNoHitMod = true,
    summary = "Untouched/Shielded x1.25, Mind Blast+SW:P+Wand Weave x1.15",
    ccFreeze = { ["psychic scream"] = 5.0, ["silence"] = 4.0 },
    cooldowns = {
        ["inner focus"]    = { label = "** INNER FOCUS! **",    r = 0.88, g = 0.88, b = 1.00 },
        ["power infusion"] = { label = ">> POWER INFUSION! <<", r = 1.00, g = 0.90, b = 0.36 },
        ["shadowform"]     = { label = "** SHADOWFORM! **",     r = 0.72, g = 0.34, b = 1.00 },
    },
    finishers = {
        ["mind blast"] = true, ["shadow word: death"] = true,
    },
    abilities = {
        ["smite"] = true, ["holy fire"] = true, ["mind flay"] = true,
        ["shadow word: pain"] = true, ["devouring plague"] = true, ["starshards"] = true,
    },

    OnSpellCast = function(_, fight, sName, now, api)
        if not fight then return false end
        fight.flags = fight.flags or {}
        local fl = fight.flags

        if sName == "mind blast" then
            fl.hasMB = true
            api.AddScore(1.6, false, nil, 140)
        elseif sName == "shadow word: pain" then
            fl.hasSWP = true
            api.AddScore(1.3, false, nil, 110)
        elseif sName == "mind flay" then
            api.AddScore(1.2, false, nil, 100)
        elseif sName == "shoot" and fl.hasSWP then
            fl.wandWeave = true
        end

        if fl.hasMB and fl.hasSWP then
            if fl.wandWeave then
                AIO.Scoring:GrantBonus(fight, 1.15, "WAND WEAVE", api, { 0.78, 0.46, 1.00 })
            else
                AIO.Scoring:GrantBonus(fight, 1.10, "SHADOW", api, { 0.72, 0.40, 1.00 })
            end
        end
        return true
    end,
})
