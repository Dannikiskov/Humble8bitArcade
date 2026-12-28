local _, AIO = ...
local MI = AIO:RegisterModule("MobIndex")

-- Persistent Mob Index integrations:
--   1. Color-matched Mob High Score appended to enemy Unit Tooltips ("H8A HS  <score> (<rank>)")
--   2. Highest-value loot drop scanner on LOOT_READY / LOOT_OPENED
-- Uses weak external table (zero custom fields written onto Blizzard's GameTooltip!).

local tooltipMarked = setmetatable({}, { __mode = "k" })

local function appendMobHighScoreToTooltip(tooltip)
    if not tooltip or tooltip ~= GameTooltip or tooltipMarked[tooltip] then return end
    local unit
    if tooltip.GetUnit then
        local okU, _, u = pcall(tooltip.GetUnit, tooltip)
        if okU then unit = AIO.Readable(u) end
    end
    if not unit and AIO.Readable(UnitExists("mouseover")) == true then
        unit = "mouseover"
    end
    if not unit or AIO.Readable(UnitIsPlayer(unit)) == true then return end

    local mobName = AIO.Readable(UnitName(unit))
    if not mobName or mobName == "" then return end

    local sbSolo = AIO:GetScoreboard("single")
    local sbMulti = AIO:GetScoreboard("multi")
    local solo = sbSolo and sbSolo[mobName]
    local multi = sbMulti and sbMulti[mobName]
    local hasSolo = solo and (solo.bestScore or 0) > 0
    local hasMulti = multi and (multi.bestScore or 0) > 0
    if not hasSolo and not hasMulti then return end

    tooltipMarked[tooltip] = true
    if hasSolo then
        local rank = solo.bestRank or "C"
        local rc = AIO:GetRankColor(rank)
        pcall(tooltip.AddDoubleLine, tooltip,
            hasMulti and "H8A HS (Solo)" or "H8A HS",
            string.format("%s (%s)", AIO:FormatScore(solo.bestScore), rank),
            rc[1], rc[2], rc[3],
            rc[1], rc[2], rc[3]
        )
    end
    if hasMulti then
        local rank = multi.bestRank or "C"
        local rc = AIO:GetRankColor(rank)
        pcall(tooltip.AddDoubleLine, tooltip,
            "H8A HS (Multi)",
            string.format("%s (%s)", AIO:FormatScore(multi.bestScore), rank),
            rc[1], rc[2], rc[3],
            rc[1], rc[2], rc[3]
        )
    end
end

local function scanLootForBestDrop()
    if not GetNumLootItems or not GetLootSlotLink then return end
    local mobName
    if AIO.Readable(UnitExists("target")) == true and AIO.Readable(UnitIsDeadOrGhost("target")) == true then
        mobName = AIO.Readable(UnitName("target"))
    end
    if (not mobName or mobName == "") then mobName = AIO.LastKilledEnemyName end
    if not mobName or mobName == "" then return end

    local n = AIO.SafeNumber(GetNumLootItems(), 0) or 0
    for slot = 1, n do
        local okL, link = pcall(GetLootSlotLink, slot)
        if okL and link and not AIO.IsSecret(link) and type(link) == "string" then
            local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
            if getInfo then
                local okI, itemName, _, quality, _, _, _, _, _, _, _, sellPrice = pcall(getInfo, link)
                if okI and itemName and not AIO.IsSecret(itemName) then
                    local price = AIO.SafeNumber(sellPrice, 0) or 0
                    if price > 0 then
                        AIO:RecordEnemyLoot(mobName, itemName, link, price, AIO.SafeNumber(quality, 1), AIO.LastKilledWasMulti == true)
                    end
                end
            end
        end
    end
end

function MI:Init()
    if GameTooltip and GameTooltip.HookScript then
        pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipCleared", function(tt)
            tooltipMarked[tt] = nil
        end)
    end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
        pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Unit, function(tooltip)
            appendMobHighScoreToTooltip(tooltip)
        end)
    elseif GameTooltip and GameTooltip.HookScript then
        pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetUnit", function(tooltip)
            appendMobHighScoreToTooltip(tooltip)
        end)
    end

    AIO:RegisterEvent("LOOT_READY", scanLootForBestDrop)
    AIO:RegisterEvent("LOOT_OPENED", scanLootForBestDrop)
end
