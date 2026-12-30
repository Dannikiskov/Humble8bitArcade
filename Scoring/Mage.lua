local _, AIO = ...
if not AIO.Scoring then return end

-- BETA: MAGE (Frost — Wowhead Classic #1 Leveling Spec)
local SHATTER_SPELLS = {
    ["frostbolt"] = true, ["cone of cold"] = true, ["fire blast"] = true,
}

AIO.Scoring:RegisterClass("MAGE", {
    spec = "Frost",
    beta = false,
    usesNoHitMod = true,
    summary = "Untouched Kiter x1.25, Frost Nova Shatter Burst x1.15",
    ccFreeze = { ["frost nova"] = 4.0, ["polymorph"] = 6.0, ["counterspell"] = 3.0 },
    cooldowns = {
        ["arcane power"]     = { label = ">> ARCANE POWER! <<",    r = 0.68, g = 0.42, b = 1.00 },
        ["presence of mind"] = { label = "** PRESENCE OF MIND! **",r = 0.42, g = 0.88, b = 1.00 },
        ["icy veins"]        = { label = ">> ICY VEINS! <<",       r = 0.28, g = 0.90, b = 1.00 },
        ["combustion"]       = { label = ">> COMBUSTION! <<",      r = 1.00, g = 0.42, b = 0.16 },
        ["ice block"]        = { label = "** ICE BLOCK! **",       r = 0.56, g = 0.94, b = 1.00 },
        ["cold snap"]        = { label = "** COLD SNAP! **",       r = 0.34, g = 0.88, b = 1.00 },
    },
    finishers = {
        ["pyroblast"] = true, ["fire blast"] = true, ["cone of cold"] = true,
    },
    abilities = {
        ["frostbolt"] = true, ["fireball"] = true, ["arcane missiles"] = true,
        ["arcane explosion"] = true, ["scorch"] = true, ["blizzard"] = true,
    },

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
