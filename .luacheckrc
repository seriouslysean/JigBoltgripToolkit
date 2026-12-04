-- Lint on the client's Lua (5.1). The library's two files list every game global they read, so a misspelled
-- game function fails lint (113 on); writing a global is reported everywhere, so the only globals the files set are
-- listed here. Both add to SlashCmdList; the core alone sets the /boltgrip word and the binding header, and the work
-- file sets nothing else.
std = "lua51"
globals = { "SlashCmdList" }
max_line_length = false
ignore = { "113", "21./self", "212" }

files["JigBoltgripToolkit.lua"] = {
	enable = { "113" },
	globals = { "SLASH_BOLTGRIP1", "BINDING_HEADER_JIGBOLTGRIPTOOLKIT" },
	read_globals = { "C_AddOns", "C_CVar", "C_Timer", "ChatFrameUtil", "CreateFrame", "CreateSettingsButtonInitializer",
		"CreateSettingsListSectionHeaderInitializer", "date", "debugstack", "CHAT_FRAMES", "DEFAULT_CHAT_FRAME", "EventUtil", "GetTime",
		"GRAY_FONT_COLOR", "hooksecurefunc", "InputUtil", "INTERFACE_ACTION_BLOCKED", "issecretvalue", "issecurevariable",
		"LibStub", "LIGHTGRAY_FONT_COLOR", "RESET", "ScriptErrorsFrame", "ScrollUtil", "Settings",
		"SMART_NAV_INPUT_DIRECTION", "SmartNavigation", "strtrim", "UIParent", "UISpecialFrames", "UnitName",
		"UpdateAddOnMemoryUsage" },
}

files["Work.lua"] = {
	enable = { "113" },
	read_globals = { "ADDONS", "Ambiguate", "Constants", "BNET_CLIENT_WOW", "BNGetNumFriends", "C_AddOnProfiler", "C_AddOns",
		"C_BattleNet", "C_ChatInfo", "C_EncodingUtil", "C_EventUtils", "C_FriendList", "C_GamePad", "C_GuildInfo", "C_Item",
		"C_KeyBindings", "C_Map", "C_MapExplorationInfo", "C_SocialRestrictions", "C_Timer", "CreateFrame", "CreateSettingsButtonInitializer",
		"CreateSettingsListSectionHeaderInitializer", "CUSTOM_GAMEPLAY_SETTINGS_ORDER", "date", "debugprofilestop", "Enum",
		"ERR_CHAT_PLAYER_NOT_FOUND_S", "ERR_PARENTAL_CONTROLS_CHAT_MUTED", "OPTION_TOOLTIP_DISABLE_CHAT_AGE_RESTRICTED_MINOR",
		"OPTION_TOOLTIP_DISABLE_CHAT_AGE_RESTRICTED_UNVERIFIED", "RED_FONT_COLOR", "RESTRICT_CHAT_MESSAGE_SUPPRESSED", "EventUtil", "FRIENDS", "GetAddOnMemoryUsage", "GetBuildInfo", "GetInstanceInfo",
		"GetLocale", "GetNumGuildMembers", "GetNormalizedRealmName", "GetPhysicalScreenSize", "GetProfessionInfo", "GetProfessions", "GetRealmID",
		"GetServerTime", "GetSubZoneText", "GetTime", "IsInGroup", "IsInGuild", "IsInInstance", "IsInRaid", "IsLoggedIn",
		"IsRestrictedAccount", "IsTrialAccount", "IsVeteranTrialAccount", "issecretvalue", "LE_PARTY_CATEGORY_HOME", "LE_PARTY_CATEGORY_INSTANCE", "LibStub", "MinimalSliderWithSteppersMixin",
		"NORMAL_FONT_COLOR", "RAID_CLASS_COLORS", "RunNextFrame", "Settings", "SETTINGS_KEYBINDINGS_LABEL", "strsplit",
		"strtrim", "UIParent", "UnitClass", "UnitFactionGroup", "UnitInParty", "UnitInRaid", "UnitLevel", "UnitName",
		"UnitFullName", "UnitNameUnmodified", "UnitRace", "UpdateAddOnMemoryUsage", "wipe", "WOW_PROJECT_ID" },
}

-- The offline test stands in for the client, so it defines its globals on purpose.
files["tests"] = { std = "+busted", ignore = { "111", "112", "121", "122", "142", "143", "211" } }

-- The new-module skeleton names its saved variables with a placeholder that tools/new-module.sh replaces.
files["skeleton"] = { globals = { "__ADDON__DB" } }

-- The throwaway control-test addon owns its saved variables.
files["tools/ControlTest"] = { globals = { "JigBoltgripControlTestDB", "SLASH_JBCONTROLTEST1" } }

-- Natives the client's docs and Blizzard's own Lua and XML never name, so conformance's client list lacks them.
-- undocumented: issecurevariable, the working build's taint scan calls it on each blocked action
