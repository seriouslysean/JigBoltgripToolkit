local addonName, ns = ...
-- The toolkit's work file (Libs/JigBoltgripToolkit/Work.lua) has set ns.toolkit by now; the locale is looked up once.
ns.L = LibStub("AceLocale-3.0"):GetLocale(addonName)

-- The module's record, from file load on: every file names the module to the kit with ns.module. The class
-- is the one whose color the name takes in chat.
ns.module = ns.toolkit:NewModule(addonName, "WARRIOR", "__COMMAND__")

-- Saved data is read here only, once the game has loaded it. The kit runs the migrations, one function per schema
-- step, in order. InitSettings runs next, before anything reads an option. The game saves a checkbox's default as its row is
-- made, and a choice's only once changed (toolkit docs/options.md, "Kit gaps"). `defaults` is for fields with no row.
EventUtil.ContinueOnAddOnLoaded(addonName, function()
	ns.db = ns.toolkit:LoadSaved(ns.module, addonName .. "DB", { schema = 1, migrations = {}, defaults = {}, character = addonName .. "CharDB" })
	-- Every option is read here. They are the account's, and one checkbox lets a character keep its own (toolkit
	-- docs/rules.md, "Saved data").
	ns.options = ns.toolkit:CharacterSettings(ns.module, ns.db)
	ns.InitSettings()
	-- What the log hears of the game besides the kit's own lines, by level: { release = { EVENT = function }, beta = ..., working = ... }
	-- (toolkit docs/rules.md, "Working build").
	ns.toolkit:StartLog(ns.module, ns.db, {})
end)
