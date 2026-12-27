local _, AIO = ...
if not AIO.Scoring then return end

-- BETA: MAGE (Frost — Wowhead Classic #1 Leveling Spec)
local SHATTER_SPELLS = {
    ["frostbolt"] = true, ["cone of cold"] = true, ["fire blast"] = true,
}

AIO.Scoring:RegisterClass("MAGE", {
    spec = "Frost",
    beta = true,
    usesNoHitMod = true,
    summary = "Untouched Kiter x1.25, Frost Nova Shatter Burst x1.15",
    ccFreeze = { ["frost nova"] = 4.0, ["polymorph"] = 6.0 },

    OnSpellCast = function(_, fight, sName, now, api)
        if not fight then return false end
        fight.flags = fight.flags or {}
        local fl = fight.flags

        if sName == "frost nova" then
            fl.frostNovaAt = now
            api.PopMod("+NOVA FREEZE!", 0.28, 0.92, 1.00)
        elseif SHATTER_SPELLS[sName] and fl.frostNovaAt and (now - fl.frostNovaAt) <= 4.5 then
            AIO.Scoring:GrantBonus(fight, 1.15, "SHATTER", api, { 0.34, 0.92, 1.00 })
            api.AddScore(2.2, true, 0.4, 240)
        elseif sName == "blizzard" or sName == "cone of cold" then
            api.AddScore(1.4, false, nil, 110)
        end
        return true
    end,
})
