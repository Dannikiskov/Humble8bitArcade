local _, AIO = ...

-------------------------------------------------------------------------------
-- Single Source of Truth: Arcade Ranks, Colors, Quality Colors & Class Specs
-------------------------------------------------------------------------------
AIO.COMBO_RANKS = {
    { minHeat =  1.5, maxHeat =  9.0, grade = "C",  tag = "WARM",     r = 0.96, g = 0.94, b = 0.86, decay = 1.15, mult = 1.0, minScore =     0, maxScore = 2499 },
    { minHeat =  9.0, maxHeat = 19.0, grade = "B",  tag = "CHAIN!",   r = 1.00, g = 0.86, b = 0.22, decay = 1.90, mult = 1.5, minScore =  2500, maxScore = 4999 },
    { minHeat = 19.0, maxHeat = 32.0, grade = "A",  tag = "FIERCE!",  r = 1.00, g = 0.56, b = 0.14, decay = 2.85, mult = 2.0, minScore =  5000, maxScore = 7499 },
    { minHeat = 32.0, maxHeat = 48.0, grade = "S",  tag = "SAVAGE!",  r = 1.00, g = 0.26, b = 0.18, decay = 4.10, mult = 3.0, minScore =  7500, maxScore = 9999 },
    { minHeat = 48.0, maxHeat = 60.0, grade = "SS", tag = "GODLIKE!", r = 1.00, g = 0.92, b = 0.34, decay = 5.60, mult = 5.0, minScore = 10000, maxScore = nil  },
}

AIO.RANK_COLORS = {}
for i = 1, #AIO.COMBO_RANKS do
    local rk = AIO.COMBO_RANKS[i]
    AIO.RANK_COLORS[rk.grade] = { rk.r, rk.g, rk.b }
end

AIO.QUALITY_COLORS = {
    [0] = { 0.62, 0.62, 0.62 },
    [1] = { 0.96, 0.96, 0.96 },
    [2] = { 0.18, 0.96, 0.26 },
    [3] = { 0.20, 0.56, 1.00 },
    [4] = { 0.68, 0.28, 0.96 },
    [5] = { 1.00, 0.52, 0.12 },
}

AIO.RANGED_NOHIT_CLASSES = {
    MAGE   = true,
    HUNTER = true,
    PRIEST = true,
}

AIO.ClassArcadeSpecs = {
    ROGUE   = { spec = "Combat / Leveling",    beta = false, summary = "Dmg/Sec Cadence, 5CP Eviscerate, Stealth x1.1, CC Freeze" },
    WARRIOR = { spec = "Arms (2H)",            beta = true,  summary = "Rage Spenders x1.15, Execute x1.15, Sweeping Cleave x1.15" },
    PALADIN = { spec = "Retribution",          beta = true,  summary = "Hammer of Justice -> Judgement x1.20, Hammer of Wrath x1.15" },
    HUNTER  = { spec = "Beast Mastery",        beta = true,  summary = "Untouched Sniper x1.25, Mark+Sting x1.10, Bestial Wrath x1.15" },
    PRIEST  = { spec = "Shadow (Wand/Spirit)", beta = true,  summary = "Untouched/Shielded x1.25, Mind Blast+SW:P+Wand Weave x1.15" },
    SHAMAN  = { spec = "Enhancement",          beta = true,  summary = "Stormstrike->Shock/LB x1.15, Flurry Crit Tempo x1.15" },
    MAGE    = { spec = "Frost",                beta = true,  summary = "Untouched Kiter x1.25, Frost Nova Shatter Burst x1.15" },
    WARLOCK = { spec = "Affliction (Drain)",   beta = true,  summary = "2-3 DoT Stack x1.10-1.20, Drain Life + Life Tap x1.10" },
    DRUID   = { spec = "Feral Combat",         beta = true,  summary = "Prowl/Ravage/Pounce x1.15, Ferocious Bite/Rip CP Finishers" },
}
