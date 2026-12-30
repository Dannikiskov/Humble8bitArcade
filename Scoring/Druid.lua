local _, AIO = ...
if not AIO.Scoring then return end

-- BETA: DRUID (Feral Combat — Wowhead Classic #1 Leveling Spec)
local FERAL_OPENERS = {
    ["ravage"] = true, ["pounce"] = true, ["faerie fire (feral)"] = true,
}
local FERAL_FINISHERS = {
    ["ferocious bite"] = true, ["rip"] = true,
}

AIO.Scoring:RegisterClass("DRUID", {
    spec = "Feral Combat",
    beta = false,
    usesNoHitMod = false,
    summary = "Prowl/Ravage/Pounce x1.15, Ferocious Bite/Rip CP Finishers",
    ccFreeze = { ["pounce"] = 3.0, ["bash"] = 4.0 },
    cooldowns = {
        ["tiger's fury"]       = { label = ">> TIGER'S FURY! <<",      r = 1.00, g = 0.62, b = 0.16 },
        ["barkskin"]           = { label = "** BARKSKIN! **",          r = 0.56, g = 0.88, b = 0.36 },
        ["innervate"]          = { label = "** INNERVATE! **",         r = 0.34, g = 0.86, b = 1.00 },
        ["nature's swiftness"] = { label = "** NATURE'S SWIFTNESS! **",r = 0.34, g = 0.96, b = 0.56 },
    },
    finishers = {
        ["ravage"] = true, ["starfire"] = true,
    },
    abilities = {
        ["claw"] = true, ["shred"] = true, ["rake"] = true, ["maul"] = true,
        ["swipe"] = true, ["wrath"] = true, ["moonfire"] = true,
    },

    OnSpellCast = function(_, fight, sName, _, api)
        if not fight then return false end
        if FERAL_OPENERS[sName] then
            AIO.Scoring:GrantBonus(fight, 1.15, "PROWL", api, { 1.00, 0.54, 0.14 })
            api.AddScore(1.6, false, nil, 150)
        elseif FERAL_FINISHERS[sName] then
            local usedCP = api.ConsumeCP()
            AIO.Scoring:GrantBonus(fight, 1.10, "FERAL", api, { 1.00, 0.42, 0.14 })
            if sName == "ferocious bite" then
                api.SetPendingAbility("EVIS", usedCP, 0.65)
            else
                api.AddScore(1.8, usedCP >= 4, usedCP / 5, 130 * usedCP)
                if usedCP >= 4 then
                    api.PopMod(string.format("+%dCP FINISHER!", usedCP), 1.00, 0.50, 0.14)
                end
            end
        elseif sName == "tiger's fury" or sName == "claw" or sName == "shred" or sName == "rake" or sName == "maul" then
            api.AddScore(1.3, false, nil, 110)
        end
        return true
    end,
})
