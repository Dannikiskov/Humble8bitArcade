local _, AIO = ...

-- Modular Arcade Scoring Engine (Full v1 for Rogue, lightweight Beta per-class files for all other Classic classes)
local Scoring = {}
AIO.Scoring = Scoring

Scoring.Classes = {}

-- Universal CC & Interrupt spells that award INTERRUPT x1.1 when used on a casting target!
Scoring.InterruptSpells = {
    ["kick"] = true, ["gouge"] = true, ["blind"] = true, ["cheap shot"] = true, ["kidney shot"] = true, ["sap"] = true,
    ["pummel"] = true, ["shield bash"] = true, ["intimidating shout"] = true, ["concussion blow"] = true, ["charge"] = true, ["intercept"] = true,
    ["hammer of justice"] = true, ["repentance"] = true,
    ["counterspell"] = true, ["polymorph"] = true,
    ["earth shock"] = true,
    ["silence"] = true, ["psychic scream"] = true,
    ["fear"] = true, ["death coil"] = true, ["howl of terror"] = true, ["spell lock"] = true, ["seduction"] = true,
    ["scatter shot"] = true, ["intimidation"] = true, ["freezing trap"] = true, ["wyvern sting"] = true,
    ["bash"] = true, ["feral charge"] = true, ["pounce"] = true, ["hibernate"] = true, ["war stomp"] = true,
}

function Scoring:IsInterruptOrCC(spellNameLower)
    return spellNameLower and self.InterruptSpells[spellNameLower] == true
end

function Scoring:RegisterClass(classFile, def)
    if not classFile or type(def) ~= "table" then return end
    def.classFile = classFile
    self.Classes[classFile] = def
    if AIO.ClassArcadeSpecs then
        AIO.ClassArcadeSpecs[classFile] = {
            spec    = def.spec or "General",
            beta    = (def.beta ~= false),
            summary = def.summary or "Pace, Blitz & Crowd Modifiers",
        }
    end
end

function Scoring:GetClass(classFile)
    return classFile and self.Classes[classFile] or nil
end

function Scoring:GrantBonus(fight, mult, tag, api, popColor)
    if not fight or not mult or mult <= 1.0 or not tag then return false end
    fight._classMods = fight._classMods or {}
    -- If upgrading a tiered bonus (e.g. 2 DOTS -> 3 DOTS, SHADOW -> WAND WEAVE), replace the lower tier cleanly
    if tag == "3 DOTS" then fight._classMods["2 DOTS"] = nil end
    if tag == "WAND WEAVE" then fight._classMods["SHADOW"] = nil end

    if fight._classMods[tag] and fight._classMods[tag] >= mult then
        return false
    end

    fight._classMods[tag] = mult
    local total = 1.0
    local tags = {}
    for k, v in pairs(fight._classMods) do
        total = total * v
        tags[#tags + 1] = k
    end
    fight.classBonusMult = total
    fight.classBonusTag = (#tags == 1) and tags[1] or table.concat(tags, "+")

    if api and api.PopMod then
        fight._poppedTags = fight._poppedTags or {}
        if not fight._poppedTags[tag] then
            fight._poppedTags[tag] = true
            local c = popColor or { 1.00, 0.88, 0.24 }
            api.PopMod(string.format("+%s x%.2f!", tag, mult), c[1], c[2], c[3])
        end
    end
    return true
end

function Scoring:InitActiveClass(api)
    local classFile = AIO:GetArcadeClassInfo()
    local def = self:GetClass(classFile)
    if def and type(def.OnInit) == "function" then
        pcall(def.OnInit, def, api)
    end
end

function Scoring:OnFightCreated(fight, now, api)
    if not fight then return end
    local classFile = AIO:GetArcadeClassInfo()
    local def = self:GetClass(classFile)
    if def and type(def.OnFightCreated) == "function" then
        def:OnFightCreated(fight, now, api)
    end
end

function Scoring:OnSpellCast(fight, sName, now, api)
    local classFile = AIO:GetArcadeClassInfo()
    local def = self:GetClass(classFile)
    if not def then return false end

    -- Shared CC Time-Freeze lookup for classes (Rogue handles its own labeled CC freeze)
    if def.ccFreeze and def.ccFreeze[sName] and api and api.TriggerCCFreeze then
        api.TriggerCCFreeze(def.ccFreeze[sName], "* CC FREEZE! *")
    end

    -- Shared Cooldown Pop lookup for cross-class signature cooldowns
    if def.cooldowns and def.cooldowns[sName] and api and api.TriggerCooldownPop then
        local cd = def.cooldowns[sName]
        api.TriggerCooldownPop(cd.label, cd.r, cd.g, cd.b)
        if api.AddScore then api.AddScore(1.5, false, nil, 220) end
    end

    -- Shared Finisher & Ability color/FX tagging (crimson-orange finishers, yellow abilities)
    if api and api.SetPendingAbility then
        if def.finishers and def.finishers[sName] then
            api.SetPendingAbility("FINISHER", nil, 0.85)
        elseif def.abilities and def.abilities[sName] then
            api.SetPendingAbility("ABILITY", nil, 0.65)
        end
    end

    if type(def.OnSpellCast) == "function" then
        return def:OnSpellCast(fight, sName, now, api) == true
    end
    return false
end

function Scoring:OnTargetCrit(fight, now, api)
    if not fight then return end
    local classFile = AIO:GetArcadeClassInfo()
    local def = self:GetClass(classFile)
    if def and type(def.OnTargetCrit) == "function" then
        def:OnTargetCrit(fight, now, api)
    end
end

function Scoring:GetFightModifier(fight)
    if not fight then return 1.0, nil end
    local classFile = AIO:GetArcadeClassInfo()
    local def = self:GetClass(classFile)
    if def and type(def.GetFightModifier) == "function" then
        return def:GetFightModifier(fight)
    end
    return fight.classBonusMult or 1.0, fight.classBonusTag
end
