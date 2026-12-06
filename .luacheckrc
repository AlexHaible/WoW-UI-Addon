std = "lua51"
max_line_length = 140
exclude_files = { "tools/", "ReforgedUI/Libs/" }
ignore = {
	"212", -- unused argument (event handlers)
}
globals = {
	"ReforgedUI", "ReforgedUIDB", "ReforgedUISpokenDB", "SlashCmdList", "SLASH_REFORGEDUI1", "SLASH_REFORGEDUI2", "GetMinimapShape",
}
read_globals = {
	-- WoW API and frames (Retail and Classic-based clients)
	"DamageMeter", "DamageMeterEntryMixin", "AddonCompartmentFrame", "BACKPACK_TOOLTIP", "C_Container", "C_PvP", "ClearOverrideBindings",
	"CreateUnitHealPredictionCalculator", "UnitGetDetailedHealPrediction", "UnitGetIncomingHeals",
	"ContainerFrameCombinedBags", "ContainerIDToInventoryID", "CreateColor", "CreateFontFamily", "CreateFrame", "GameFontHighlight",
	"EQUIP_CONTAINER", "ExpansionLandingPageMinimapButton", "FCF_SavePositionAndDimensions",
	"C_Calendar", "C_DateAndTime", "C_GameRules", "CalendarFrame", "Calendar_LoadUI", "Calendar_Show", "ToggleCalendar",
	"GameTimeFrame", "GameTooltip", "GameTooltip_Hide", "GameTooltip_SetDefaultAnchor", "SharedTooltip_SetBackdropStyle",
	"GarrisonLandingPageMinimapButton", "GetBindingKey", "GetContainerNumFreeSlots", "GetContainerNumSlots",
	"GetInventoryItemTexture", "GetMaxPlayerLevel", "GetMinimapZoneText", "GetXPExhaustion",
	"GetZonePVPInfo", "IsPlayerAtEffectiveMaxLevel", "InCombatLockdown", "LEVEL", "MAX_PLAYER_LEVEL_TEXT",
	"MiniMapInstanceDifficulty", "MiniMapMailFrame", "MiniMapTracking", "MiniMapTrackingButton",
	"MiniMapWorldMapButton", "Minimap", "MinimapBackdrop", "MinimapBorder", "MinimapBorderTop",
	"MinimapCluster", "MinimapCompassTexture", "MinimapZoneTextButton", "MinimapZoomIn", "MinimapZoomOut",
	"NUM_CHAT_WINDOWS", "NUM_CONTAINER_FRAMES", "PickupBagFromSlot", "PowerBarColor", "PutItemInBackpack",
	"PutItemInBag", "RAID_CLASS_COLORS", "RegisterStateDriver", "SetOverrideBindingClick",
	"TimeManagerClockButton", "ToggleBackpack", "ToggleBag", "UIParent", "UnitClass", "UnitFactionGroup",
	"UnitHealth", "UnitHealthMax", "UnitLevel", "UnitName", "UnitPower", "UnitPowerMax", "UnitPowerType",
	"UnitRace", "UnitXP", "UnitXPMax", "UpdateContainerFrameAnchors", "updateContainerFrameAnchors",
	"ActionButton_UpdateAction", "BreakUpLargeNumbers", "PlayerFrame", "GetGameTime", "GetFramerate", "GetNetStats", "GetInventoryItemDurability", "GetMoney",
	"MAINMENU_BUTTON", "QUESTLOG_BUTTON", "SOCIAL_BUTTON", "TIMEMANAGER_TOOLTIP_TITLE", "WORLD_MAP", "XP", "ChatFrame1", "geterrorhandler", "hooksecurefunc", "strsplit", "strtrim",
	"AMMOSLOT", "ARMOR", "BAGSLOT", "BLOCK", "BOSS", "C_Item", "C_PaperDollInfo", "C_Timer", "DAMAGE", "DURABILITY",
	"C_DurationUtil", "C_StringUtil", "ELITE", "Enum", "FACTION_BAR_COLORS", "GetBlockChance", "GetCoinTextureString", "GetComboPoints",
	"GetInventoryItemCount", "GetInventoryItemID", "GetItemInfoInstant", "GetShieldBlock", "GetSpellBonusDamage",
	"GetSpellBonusHealing", "IsAltKeyDown", "IsShiftKeyDown", "KEYRING", "KEYRING_CONTAINER", "KeyRingButton", "LibStub", "MenuUtil",
	"PutKeyInKeyRing", "RegisterUnitWatch", "UnregisterUnitWatch", "SetPortraitTexture", "TargetFrame", "ToggleAllBags", "ToggleKeyRing",
	"UnitArmor", "UnitStat", "GetCritChance", "GetRangedCritChance", "GetSpellCritChance", "UnitAttackPower", "UnitRangedAttackPower", "UnitResistance", "GetDodgeChance", "GetParryChance",
	"C_SkillInfo", "UnitDefenseSkill", "GetShapeshiftForm",
	"UnitClassification", "UnitDetailedThreatSituation", "GetThreatStatusColor", "UnitCreatureType", "UnitDamage", "UnitExists", "UnitIsPlayer",
	"UnitIsTapDenied", "UnitRangedDamage", "UnitReaction", "tContains", "C_EditMode", "C_InputInterfaceStyle", "ToggleGameMenu", "ToggleCharacter", "ToggleQuestLog", "ToggleFriendsFrame", "ToggleWorldMap", "GetUnitName", "GetActionBarToggles", "SetActionBarToggles", "BuffFrame", "DebuffFrame", "MainMenuBarBackpackButton", "CharacterReagentBag0Slot",
	-- The minimap bar (own action buttons, key bindings)
	"C_ActionBar", "GetCVarBool", "GetBindingText", "LOCK_ACTIONBAR", "IsModifiedClick", "SetBinding", "SaveBindings", "GetCurrentBindingSet",
	"QuickKeybindFrame", "NOT_BOUND", "PRESS_KEY_TO_BIND", "GetBindingFromClick", "GetConvertedKeyOrButton",
	"IsKeyPressIgnoredForBinding", "CreateKeyChordStringUsingMetaKeyState",
	-- Console port (hero screen, action bars, options menu)
	"ClearCursor", "ColorPickerFrame", "ContainerFrame1", "CurveConstants", "GetCursorInfo", "GetRealmName",
	"GetShapeshiftFormID", "HasAction", "HasNewMail", "IsResting", "MiniMapMailBorder", "MiniMapTrackingFrame",
	"PaperDollFrame_GetArmorReduction", "PlaceAction", "ReloadUI", "Settings", "issecurevariable", "UISpecialFrames", "UnitAffectingCombat",
	"UnitAttackSpeed", "UnitHealthPercent", "UnitIsGroupLeader", "UnitIsPVP", "UnitIsPVPFreeForAll", "UnitPowerPercent",
	"issecretvalue", "tinsert", "CreateFont", "date", "GetZoneText", "GetRealZoneText", "GetSubZoneText", "ZONE",
	-- target display
	"AbbreviateLargeNumbers", "GetTime", "TargetFrameToT", "UnitCanAttack", "UnitCastingInfo", "UnitChannelInfo",
	"UnitIsUnit",
	-- totem timers
	"GetTotemDuration", "GetTotemInfo", "GetTotemTimeLeft",
	-- reputation feed
	"C_Reputation", "C_GossipInfo", "GetWatchedFactionInfo", "REPUTATION", "AT_WAR",
	-- loot method feed
	"C_PartyInfo", "GetLootMethod", "SetLootMethod", "GetLootThreshold", "SetLootThreshold", "IsInGroup", "IsInRaid",
	"GetNumGroupMembers",
	-- the group finder's eye (named differently per client)
	"QueueStatusButton", "QueueStatusMinimapButton", "MiniMapLFGFrame",
	-- Spoken (Reforged UI: Spoken)
	"Spoken",
}
