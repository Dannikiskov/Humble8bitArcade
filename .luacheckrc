std = "lua51"

ignore = {
    "212", -- unused argument (common in WoW event/script callbacks)
    "611", -- trailing whitespace
    "612", -- trailing whitespace on comment line
    "613", -- trailing whitespace in string
    "614", -- trailing whitespace in comment
    "631", -- line is too long
}

read_globals = {
    -- WoW Core & Frame APIs
    "CreateFrame", "UIParent", "DEFAULT_CHAT_FRAME", "GameTooltip", "GameTooltip_SetDefaultAnchor",
    "GameMenuFrame", "EditModeManagerFrame", "UISpecialFrames", "EventRegistry",
    "PlayerFrame", "TargetFrame", "FocusFrame", "TargetFrameToT", "FocusFrameToT",
    "PlayerCastingBarFrame", "CastingBarFrame", "TargetFrameSpellBar", "FocusFrameSpellBar",
    "OverlayPlayerCastingBarFrame", "GameFontNormal", "STANDARD_TEXT_FONT", "DAMAGE_TEXT_FONT",
    "UNIT_NAME_FONT", "NAMEPLATE_FONT", "RAID_CLASS_COLORS", "SOUNDKIT", "Enum", "CurveConstants",
    "BackdropTemplateMixin", "TooltipDataProcessor", "SlashCmdList", "ReloadUI", "HideUIPanel",
    "RegisterUnitWatch", "UnregisterUnitWatch", "UnitFrame_OnEnter", "UnitFrame_OnLeave",
    "UnitPopup_OpenMenu", "ToggleDropDownMenu", "CompactUnitFrame_UpdateHealthColor",
    "UIParent_ManageFramePositions", "SetPortraitTexture", "SetPortraitToTexture",
    "AbbreviateNumbers", "PlaySound", "GetTime", "GetBuildInfo", "GetRealmName",
    "GetScreenWidth", "GetScreenHeight", "InCombatLockdown", "IsShiftKeyDown", "IsStealthed",
    "GetComboPoints", "GetSpellInfo", "GetItemInfo", "GetNumLootItems", "GetLootSlotLink",
    "SetCVar", "hooksecurefunc", "wipe", "strtrim", "tinsert", "date", "issecretvalue", "issecrettable",

    -- WoW Unit APIs
    "UnitName", "UnitGUID", "UnitClass", "UnitHealth", "UnitHealthMax", "UnitHealthPercent",
    "UnitPower", "UnitPowerMax", "UnitPowerType", "UnitLevel", "UnitClassification",
    "UnitReaction", "UnitIsPlayer", "UnitIsUnit", "UnitIsFriend", "UnitIsEnemy", "UnitCanAttack",
    "UnitExists", "UnitIsDeadOrGhost", "UnitAffectingCombat", "UnitXP", "UnitXPMax",
    "UnitIsResting", "UnitInParty", "UnitInRaid", "UnitIsGroupLeader", "UnitCreatureType",
    "UnitCastingInfo", "UnitChannelInfo", "UnitCastingDuration", "UnitChannelDuration",
    "GetRaidTargetIndex", "SetRaidTargetIconTexture",

    -- WoW C_* Namespaces
    "C_Timer", "C_Spell", "C_Item", "C_CVar", "C_ClassColor", "C_NamePlate", "C_UnitAuras",
    "AuraUtil",

    -- SavedVariables
    "Humble8BitArcadeDB", "Humble8BitArcadeCharDB",
    "SLASH_HUMBLE8BITARCADE1", "SLASH_HUMBLE8BITARCADE2", "SLASH_HUMBLE8BITARCADE3",
}
