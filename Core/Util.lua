local _, AIO = ...

-------------------------------------------------------------------------------
-- Shared Formatting & Safe WoW API Helpers
-------------------------------------------------------------------------------
function AIO:FormatScore(n)
    n = math.floor(tonumber(n) or 0)
    local s = tostring(n)
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    if out:sub(1, 1) == "," then out = out:sub(2) end
    return out
end

function AIO:FormatCopperShort(copper)
    local c = math.floor(tonumber(copper) or 0)
    if c <= 0 then return "-" end
    local g = math.floor(c / 10000)
    local s = math.floor((c % 10000) / 100)
    local cp = c % 100
    if g > 0 then
        return string.format("%dg %ds", g, s)
    elseif s > 0 then
        return string.format("%ds %dc", s, cp)
    else
        return string.format("%dc", cp)
    end
end

function AIO:GetRankColor(rank)
    local map = AIO.RANK_COLORS
    return (map and map[rank]) or (map and map.C) or { 0.96, 0.94, 0.86 }
end

function AIO:GetSpellNameSafe(spellID)
    if not spellID or AIO.IsSecret(spellID) then return nil end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
        if ok and info and not AIO.IsSecret(info.name) and type(info.name) == "string" then
            return string.lower(info.name)
        end
    end
    if GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, spellID)
        if ok and not AIO.IsSecret(name) and type(name) == "string" then
            return string.lower(name)
        end
    end
    return nil
end

function AIO:ReadComboPoints()
    local cpType = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4
    local cur = AIO.SafeNumber(UnitPower("player", cpType), nil)
    if cur == nil and GetComboPoints then
        cur = AIO.SafeNumber(GetComboPoints("player", "target"), 0)
    end
    return cur or 0
end

function AIO:SetCVarSafe(name, value)
    if C_CVar and C_CVar.SetCVar then
        pcall(C_CVar.SetCVar, name, tostring(value))
    elseif SetCVar then
        pcall(SetCVar, name, tostring(value))
    end
end
