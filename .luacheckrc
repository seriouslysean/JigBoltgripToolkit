-- Lint on the client's Lua (5.1). The library's three files list every game global they read, so a misspelled
-- game function fails lint (113 on); writing a global is reported everywhere, so the only globals the files set are
-- listed here. The core and the work file add to SlashCmdList; the core alone sets the /boltgrip word, the
-- binding header and the three addon menu functions every module's TOC names, and nothing else is set.
std = "lua51"
globals = { "SlashCmdList" }
max_line_length = false
ignore = { "113", "21./self", "212" }

files["JigBoltgripToolkit.lua"] = {
	enable = { "113" },
	globals = { "SLASH_BOLTGRIP1", "BINDING_HEADER_JIGBOLTGRIPTOOLKIT", "JigBoltgripToolkit_OnAddonCompartmentClick",
		"JigBoltgripToolkit_OnAddonCompartmentEnter", "JigBoltgripToolkit_OnAddonCompartmentLeave" },
	read_globals = { "C_AddOnProfiler", "C_AddOns", "C_CVar", "C_Timer", "ChatFrameUtil", "CreateFrame", "CreateSettingsButtonInitializer",
		"CreateSettingsListSectionHeaderInitializer", "date", "debugprofilestop", "debugstack", "CHAT_FRAMES", "DEFAULT_CHAT_FRAME", "DisplayInterfaceActionBlockedMessage", "Enum",
		"EventRegistry", "EventUtil", "GamepadSharedUtility", "GameTooltip", "GameTooltip_Hide", "GameTooltip_SetTitle", "GetTime", "InCombatLockdown",
		"GRAY_FONT_COLOR", "hooksecurefunc", "InputUtil", "INTERFACE_ACTION_BLOCKED", "issecretvalue", "issecurevariable",
		"LibStub", "LIGHTGRAY_FONT_COLOR", "RESET", "ScriptErrorsFrame", "ScrollUtil", "Settings",
		"SMART_NAV_INPUT_DIRECTION", "SmartNavigation", "strtrim", "UIParent", "UISpecialFrames", "UnitName",
		"UpdateAddOnMemoryUsage" },
}

files["Work.lua"] = {
	enable = { "113" },
	read_globals = { "ADDONS", "C_AddOnProfiler", "C_AddOns", "C_EventUtils", "C_GamePad", "C_Item", "C_KeyBindings", "C_Map",
		"C_MapExplorationInfo", "C_SocialRestrictions", "C_Timer", "CreateFrame", "CreateSettingsButtonInitializer",
		"CreateSettingsListSectionHeaderInitializer", "CUSTOM_GAMEPLAY_SETTINGS_ORDER", "date", "debugprofilestop", "Enum",
		"ERR_FEATURE_RESTRICTED_TRIAL", "ERR_PARENTAL_CONTROLS_CHAT_MUTED", "EventUtil", "FRIENDS", "GetAddOnMemoryUsage", "GetBuildInfo",
		"GetInstanceInfo", "GetLocale", "GetPhysicalScreenSize", "GetProfessionInfo", "GetProfessions", "GetSubZoneText",
		"GetTime", "InCombatLockdown", "IsBindingForGamePad", "IsInInstance", "issecretvalue", "IsTrialAccount", "IsVeteranTrialAccount", "LibStub", "MinimalSliderWithSteppersMixin", "NORMAL_FONT_COLOR",
		"OPTION_TOOLTIP_DISABLE_CHAT_AGE_RESTRICTED_MINOR", "OPTION_TOOLTIP_DISABLE_CHAT_AGE_RESTRICTED_UNVERIFIED",
		"RAID_CLASS_COLORS", "RED_FONT_COLOR", "RESTRICT_CHAT_MESSAGE_SUPPRESSED", "RunNextFrame", "Settings",
		"SETTINGS_KEYBINDINGS_LABEL", "strsplit", "strtrim", "UIParent", "UnitClass", "UnitFactionGroup", "UnitLevel",
		"UnitName", "UnitRace", "UpdateAddOnMemoryUsage" },
}

files["Share.lua"] = {
	enable = { "113" },
	read_globals = { "Ambiguate", "BNET_CLIENT_WOW", "BNGetNumFriends", "C_BattleNet", "C_ChatInfo", "C_EncodingUtil", "C_FriendList",
		"C_GuildInfo", "C_SocialRestrictions", "C_Timer", "Constants", "debugprofilestop", "Enum",
		"ERR_CHAT_PLAYER_NOT_FOUND_S", "geterrorhandler", "GetNormalizedRealmName", "GetNumGuildMembers", "GetRealmID", "GetServerTime",
		"GetTime", "IsInGroup", "IsInGuild", "IsInRaid", "IsLoggedIn", "IsRestrictedAccount", "issecretvalue",
		"IsTrialAccount", "IsVeteranTrialAccount", "LE_PARTY_CATEGORY_HOME", "LE_PARTY_CATEGORY_INSTANCE", "LibStub",
		"UnitFactionGroup", "UnitFullName", "UnitInParty", "UnitInRaid", "UnitLevel", "UnitName", "UnitNameUnmodified",
		"wipe", "WOW_PROJECT_ID" },
}

-- The offline test stands in for the client, so it defines its globals on purpose.
files["tests"] = { std = "+busted", ignore = { "111", "112", "121", "122", "142", "143", "211" } }

-- The new-module skeleton names its saved variables with a placeholder that tools/new-module.sh replaces.
files["skeleton"] = { globals = { "__ADDON__DB" } }

-- The throwaway control-test addon owns its saved variables.
files["tools/ControlTest"] = { globals = { "JigBoltgripControlTestDB", "SLASH_JBCONTROLTEST1" } }

-- Natives the client's docs and Blizzard's own Lua and XML never name, so conformance's client list lacks them.
-- undocumented: issecurevariable, the working build's taint scan calls it on each blocked action
