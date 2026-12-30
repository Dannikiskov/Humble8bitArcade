local _, AIO = ...
if not AIO.Scoring then return end

-- BETA: WARLOCK (Affliction Drain Tanking — Wowhead Classic #1 Leveling Spec)
local AFFLICTION_DOTS = {
    ["corruption"] = true, ["curse of agony"] = true, ["siphon life"] = true, ["immolate"] = true,
}

AIO.Scoring:RegisterClass("WARLOCK", {
    spec = "Affliction (Drain)",
    beta = false,
    usesNoHitMod = false, -- Drain Tanking facetanks mobs!
    summary = "2-3 DoT Stack x1.10-1.20, Drain Life + Life Tap x1.10",
    ccFreeze = { ["fear"] = 5.0, ["howl of terror"] = 5.0, ["death coil"] = 3.0 },
    cooldowns = {
        ["amplify curse"]  = { label = "** AMPLIFY CURSE! **",  r = 0.78, g = 0.36, b = 1.00 },
        ["fel domination"] = { label = "** FEL DOMINATION! **", r = 0.42, g = 0.96, b = 0.48 },
        ["death coil"]     = { label = ">> DEATH COIL! <<",     r = 0.36, g = 0.96, b = 0.56 },
    },
    finishers = {
        ["shadowburn"] = true, ["soul fire"] = true, ["conflagrate"] = true,
    },
    abilities = {
        ["shadow bolt"] = true, ["searing pain"] = true, ["immolate"] = true,
        ["drain life"] = true, ["drain soul"] = true, ["incinerate"] = true,
    },

    OnSpellCast = function(_, fight, sName, _, api)
        if not fight then return false end
        fight.flags = fight.flags or {}
        local fl = fight.flags

        if AFFLICTION_DOTS[sName] then
            fight.dotsApplied = fight.dotsApplied or {}
            if not fight.dotsApplied[sName] then
                fight.dotsApplied[sName] = true
                local nDots = 0
                for _ in pairs(fight.dotsApplied) do nDots = nDots + 1 end
                if nDots >= 3 then
                    AIO.Scoring:GrantBonus(fight, 1.20, "3 DOTS", api, { 0.78, 0.36, 1.00 })
                elseif nDots == 2 then
                    AIO.Scoring:GrantBonus(fight, 1.10, "2 DOTS", api, { 0.66, 0.36, 0.96 })
                end
            end
            api.AddScore(1.2, false, nil, 100)
        elseif sName == "drain life" then
            fl.hasDrainLife = true
            api.AddScore(1.2, false, nil, 100)
        elseif sName == "life tap" or sName == "dark pact" then
            fl.hasLifeTap = true
        elseif sName == "drain soul" then
            api.AddScore(1.6, true, 0.3, 180)
            api.PopMod("+SOUL HARVEST!", 0.74, 0.42, 1.00)
        end

        if fl.hasDrainLife and fl.hasLifeTap then
            AIO.Scoring:GrantBonus(fight, 1.10, "DRAIN TAP", api, { 0.36, 0.96, 0.56 })
        end
        return true
    end,
})
