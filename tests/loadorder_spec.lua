-- Offline specs: the core and the work file loaded more than once through the real LibStub, as happens when two addons
-- embed copies. Client functions are stubs.
-- busted        (JBT_LIBRARY defaults to JigBoltgripToolkit.lua, JBT_WORK to Work.lua, JBT_SHARE to Share.lua,
--               JBT_LIBSTUB to tests/LibStub.lua)
-- The specs build one client step by step, so `it` blocks run in file order and later ones read what
-- earlier ones set up.
local LIBRARY = os.getenv("JBT_LIBRARY") or "JigBoltgripToolkit.lua"
local WORK = os.getenv("JBT_WORK") or "Work.lua"
local SHARE = os.getenv("JBT_SHARE") or "Share.lua"
-- LibStub (public domain) is kept in tests/ so the library's checks need nothing beside it.
local LIBSTUB = os.getenv("JBT_LIBSTUB") or "tests/LibStub.lua"

local source, workSource, shareSource, CURRENT, toolkit, ran

-- The client's globals must be the real ones: the library is loaded through the real LibStub and reads
-- them from there, while busted gives each spec function a private environment that would hide them.
local G = getfenv(0)
local function real(fn)
	return function(...) setfenv(fn, G); return fn(...) end
end

-- A fresh client: globals the library reads, and a record of what it shows the player.
local chat, buttons, epsilonText
local function NewClient()
	chat, buttons = {}, {}
	LibStub = nil
	dofile(LIBSTUB)
	SlashCmdList = {}
	InCombatLockdown = function() return false end
	NORMAL_FONT_COLOR = { WrapTextInColorCode = function(_, text) return "|cffffd100" .. text .. "|r" end }
	GRAY_FONT_COLOR = { WrapTextInColorCode = function(_, text) return "|cff808080" .. text .. "|r" end }
	ChatTypeInfo = { SYSTEM = { r = 1, g = 1, b = 0, id = 1 }, MONSTER_SAY = { r = 1, g = 1, b = 0.5, id = 12 } }
	DEFAULT_CHAT_FRAME = { AddMessage = function(_, text, r, g, b) table.insert(chat, text); chat.color = { r, g, b } end }
	RAID_CLASS_COLORS = { MAGE = { r = 0, g = 0, b = 1 } }
	FRIENDS = "Friends" -- Blizzard's global string, enUS
	IsLoggedIn = function() return false end
	CreateFrame = function()
		return { SetScript = function() end, RegisterEvent = function() end, UnregisterEvent = function() end, UnregisterAllEvents = function() end,
			Show = function() end, Hide = function() end }
	end
	EventRegistry = { RegisterCallback = function() end }
	debugprofilestop = debugprofilestop or function() return 0 end
	EventUtil = { ContinueOnPlayerLogin = function(callback) callback() end, ContinueOnAddOnLoaded = function() end }
	C_Timer = { After = function() end }
	GetTime = GetTime or os.clock -- the kit's frame sum tells frames apart by it
	GetServerTime = os.time -- the work file makes its share's generation at load
	-- Blizzard's Settings page order (GameplaySettingsGroup.lua), enUS titles.
	CUSTOM_GAMEPLAY_SETTINGS_ORDER = { ["Combat"] = 10, ["Keybindings"] = 14 }
	SETTINGS_KEYBINDINGS_LABEL = "Keybindings"
	CONTEXT_ACTION_LABEL_OPEN = "Open"
	function strtrim(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end
	C_AddOns = { GetAddOnMetadata = function(addon, field)
		if field == "Title" then return addon .. " title" end
	end }
	local function Category()
		return { GetID = function() return 1 end, SetExpanded = function() end }, { AddInitializer = function(_, row) table.insert(buttons, row) end,
			GetInitializers = function() return buttons end }
	end
	Settings = {
		RegisterVerticalLayoutCategory = Category,
		RegisterCanvasLayoutCategory = function(frame, title)
			table.insert(buttons, { canvas = title })
			return (Category())
		end,
		RegisterVerticalLayoutSubcategory = Category,
		RegisterAddOnCategory = function() end,
		OpenToCategory = function() end,
	}
	MinimalSliderWithSteppersMixin = { Label = { Right = 1 } }
	function CreateSettingsListSectionHeaderInitializer(title) return { header = title } end
	function CreateSettingsButtonInitializer(title, _, click, tooltip) return { button = title, click = click, tooltip = tooltip } end
end
setfenv(NewClient, G)

-- Loads the core as a copy with the given MINOR.
local function Load(minor)
	local copy = source:gsub('("JigBoltgripToolkit%-2%.0", )%d+', "%1" .. minor, 1)
	assert(loadstring(copy, "JigBoltgripToolkit@" .. minor))()
end

-- An addon's work file in its own namespace, as the client loads each file of a TOC.
local function LoadWork(addon, text, alone, sharing)
	local ns = {}
	assert(loadstring(text or workSource, "Work@" .. addon))(addon, ns)
	if not (text or alone) then sharing = shareSource end
	if sharing then assert(loadstring(sharing, "Share@" .. addon))(addon, ns) end
	return ns.toolkit, ns
end

local function Count(list, field, value)
	local count = 0
	for _, row in ipairs(list) do
		if row[field] == value then count = count + 1 end
	end
	return count
end

-- An addon's startup: load its work file, register the module and one command that records its argument.
local function StartAddon(addon, slash)
	local tk = LoadWork(addon)
	local module = tk:RegisterModule(addon)
	tk:RegisterCommands(module, slash, {
		{ action = "go", description = "Go", run = function(arguments) ran = addon .. ":" .. arguments end },
	})
	tk:FinishModule(module)
	return tk, module
end

describe("load order", function()
	local busted_it, busted_setup = it, setup
	local function it(name, fn) busted_it(name, real(fn)) end
	local function setup(fn) busted_setup(real(fn)) end

	setup(function()
		source = assert(io.open(LIBRARY)):read("*a")
		workSource, shareSource = assert(io.open(WORK)):read("*a"), assert(io.open(SHARE)):read("*a")
		CURRENT = tonumber(source:match('"JigBoltgripToolkit%-2%.0", (%d+)'))
	end)

	-- Each row: the MINOR of the copy the first addon embeds, then of the second addon's copy.
	local orders = {
		{ name = "same copy twice", first = 0, second = 0 },
		{ name = "newer copy loads second", first = 0, second = 1 },
		{ name = "older copy loads second", first = 1, second = 0 },
	}
	for _, order in ipairs(orders) do
		local first, second
		it(order.name .. ": newest copy is the one in use", function()
			first, second = CURRENT + order.first, CURRENT + order.second
			NewClient()
			Load(first)
			StartAddon("Alpha", "alpha")
			Load(second)
			StartAddon("Beta", "beta")
			local _, minor = LibStub("JigBoltgripToolkit-2.0")
			assert(minor == math.max(first, second), order.name .. ": newest copy is the one in use")
		end)
		it(order.name .. ": first addon's own command still runs", function()
			ran = nil
			SlashCmdList.BOLTGRIP_ALPHA("go one")
			assert(ran == "Alpha:one", order.name .. ": first addon's own command still runs")
		end)
		it(order.name .. ": /boltgrip reaches the second addon", function()
			ran = nil
			SlashCmdList.BOLTGRIP("beta go two")
			assert(ran == "Beta:two", order.name .. ": /boltgrip reaches the second addon")
		end)
		it(order.name .. ": /boltgrip reaches the first addon", function()
			ran = nil
			SlashCmdList.BOLTGRIP("alpha go three")
			assert(ran == "Alpha:three", order.name .. ": /boltgrip reaches the first addon")
		end)
		it(order.name .. ": no Open row per addon", function()
			assert(Count(buttons, "button", "Alpha title") == 0 and Count(buttons, "button", "Beta title") == 0,
				order.name .. ": no Open row per addon")
		end)
		it(order.name .. ": no canvas page", function()
			assert(Count(buttons, "canvas", "Jig Boltgrip's Toolkit") == 0, order.name .. ": no canvas page")
		end)
	end

	-- Each kit commit that a module release has put in players' hands is loaded beside the current core and work file, in both
	-- orders (tests/released.txt). Guards: a kit change that breaks a released module. A commit with one file is a whole kit
	-- under its own name; one with a work file has its core beside it, and from MINOR 137 a sharing file.
	local function Released(commit, file)
		local pipe = assert(io.popen("git show " .. commit .. ":" .. file .. " 2>/dev/null"))
		local text = pipe:read("*a")
		pipe:close()
		return text ~= "" and text or nil
	end
	local function StartReleased(commit, addon, slash, loadCore)
		local core = assert(Released(commit, "JigBoltgripToolkit.lua"), "no kit at " .. commit .. ": the checkout needs the repository's history")
		local work = Released(commit, "Work.lua")
		if loadCore then assert(loadstring(core, "JigBoltgripToolkit@released"))() end
		local tk = work and LoadWork(addon, work, nil, Released(commit, "Share.lua")) or LibStub(core:match('"(JigBoltgripToolkit%-%d%.0)", %d+'))
		local module = tk:RegisterModule(addon)
		tk:RegisterCommands(module, slash, {
			{ action = "go", description = "Go", run = function(arguments) ran = addon .. ":" .. arguments end },
		})
		tk:FinishModule(module)
		return tk, module
	end
	-- A module's options page is built by its own work file: a section with a heading of its own shows whether it still is.
	local function BuildsOwnRows(tk, module, heading)
		buttons = {}
		tk:BuildOptions(module, {}, { { heading = heading, place = "features", rows = {} } })
		return Count(buttons, "header", heading) == 1
	end
	local function Frozen()
		local names = {}
		for line in io.lines("tests/public-api.txt") do
			if not line:find("^#") and line ~= "" then names[#names + 1] = line end
		end
		return names
	end
	for line in io.lines("tests/released.txt") do
		local commit, minor, releases = line:match("^(%x+) (%d+) (.+)$")
		-- The generation is the one the copy registers with LibStub. A copy that cannot be read fails inside its specs.
		local text = Released(commit or "", "JigBoltgripToolkit.lua")
		local sameGeneration = text and text:match('"(JigBoltgripToolkit%-%d%.0)", %d+') == "JigBoltgripToolkit-2.0"
		if commit and sameGeneration then
			-- One core is kept by LibStub (the higher MINOR, the first loaded when equal), so the two modules share its page,
			-- its /boltgrip and its registry, and each keeps the work file it shipped with.
			for _, first in ipairs({ "released", "current" }) do
				local name = ("the kit of %s (MINOR %s) and the current kit, %s first"):format(releases, minor, first)
				it(name .. ": both modules run on the one core, with one page and one /boltgrip", function()
					NewClient()
					local pages = 0
					Settings.RegisterAddOnCategory = function() pages = pages + 1 end
					local alpha, alphaModule, beta, betaModule
					local function Released_() alpha, alphaModule = StartReleased(commit, "Alpha", "alpha", true) end
					local function Current_() Load(CURRENT) beta, betaModule = StartAddon("Beta", "beta") end
					if first == "released" then Released_() Current_() else Current_() Released_() end
					local core, coreMinor = LibStub("JigBoltgripToolkit-2.0")
					assert(coreMinor == math.max(tonumber(minor), CURRENT), "the newer copy is the core in use")
					for _, call in ipairs(Frozen()) do
						assert(core[call] ~= nil, "the core in use lacks the frozen call " .. call)
					end
					assert(#core.modules == 2 and Count(core.modules, "addon", "Alpha") == 1 and Count(core.modules, "addon", "Beta") == 1,
						"each module is registered once on the one core")
					assert(pages == 1 and Count(buttons, "canvas", "Jig Boltgrip's Toolkit") == 0, "one toolkit page")
					ran = nil
					SlashCmdList.BOLTGRIP_ALPHA("go one")
					assert(ran == "Alpha:one", "the released module's own command runs")
					SlashCmdList.BOLTGRIP_BETA("go two")
					assert(ran == "Beta:two", "the current module's own command runs")
					SlashCmdList.BOLTGRIP("alpha go three")
					assert(ran == "Alpha:three", "/boltgrip reaches the released module")
					SlashCmdList.BOLTGRIP("beta go four")
					assert(ran == "Beta:four", "/boltgrip reaches the current module")
					assert(alpha ~= beta, "each module has its own work file")
					assert(BuildsOwnRows(alpha, alphaModule, "Alpha rows") and BuildsOwnRows(beta, betaModule, "Beta rows"),
						"each module's work file still builds its options")
				end)
			end
		elseif commit then
			for _, first in ipairs({ "released", "current" }) do
				local name = ("the kit of %s (MINOR %s) and the current kit, %s first"):format(releases, minor, first)
				it(name .. ": both modules run, each generation has its own page and /boltgrip", function()
					NewClient()
					local pages = 0
					Settings.RegisterAddOnCategory = function() pages = pages + 1 end
					local function Released_() StartReleased(commit, "Alpha", "alpha", true) end
					local function Current_() Load(CURRENT) StartAddon("Beta", "beta") end
					if first == "released" then Released_() Current_() else Current_() Released_() end
					ran = nil
					SlashCmdList.BOLTGRIP_ALPHA("go one")
					assert(ran == "Alpha:one", "the released module's own command runs")
					ran = nil
					SlashCmdList.BOLTGRIP_BETA("go two")
					assert(ran == "Beta:two", "the current module's own command runs")
					ran = nil
					SlashCmdList.BOLTGRIP(first == "released" and "beta go three" or "alpha go three")
					assert(ran == (first == "released" and "Beta:three" or "Alpha:three"), "/boltgrip reaches the generation loaded last")
					assert(pages == 2 and Count(buttons, "canvas", "Jig Boltgrip's Toolkit") == 0, "one toolkit page for each generation")
				end)
			end
		end
	end

	-- A call of the core is never removed or renamed: a work file at an older version would call into nothing
	-- (tests/public-api.txt). The work file may call only the listed ones.
	local function Declared(text)
		local declared = {}
		for name in ("\n" .. text):gmatch("\nfunction lib[:.]([%w_]+)%s*%(") do declared[name] = true end
		for name, value in ("\n" .. text):gmatch("\nlib%.([%a_][%w_]*) = ([^\n]*)") do
			if not value:find("^lib%.") then declared[name] = true end
		end
		return declared
	end
	local function Listed()
		local listed = {}
		for line in io.lines("tests/public-api.txt") do
			if not line:find("^#") and line ~= "" then listed[line] = true end
		end
		return listed
	end
	it("every declared call is listed, and every listed call is still declared", function()
		local declared, listed, problems = Declared(source), Listed(), {}
		for name in pairs(listed) do
			if not declared[name] then problems[#problems + 1] = "removed: " .. name end
		end
		for name in pairs(declared) do
			if not listed[name] then problems[#problems + 1] = "not listed: " .. name end
		end
		table.sort(problems)
		assert(#problems == 0, table.concat(problems, ", "))
	end)
	it("the work and sharing files call only calls of the core that are listed", function()
		local listed, problems = Listed(), {}
		for name in ((workSource .. shareSource):gsub("%-%-[^\n]*", "")):gmatch("%f[%w_]core[:.]([%a_][%w_]*)") do
			if not listed[name] then problems[#problems + 1] = name end
		end
		table.sort(problems)
		assert(#problems == 0, "the work or sharing file calls what the core does not list: " .. table.concat(problems, ", "))
	end)

	-- These specs run without AceLocale, where an unlisted string still reads; with it, as in the game, reading one is an error.
	-- Each file has its own list.
	for _, path in ipairs({ LIBRARY, WORK }) do
		it("every string " .. path .. " says is in its own list", function()
			local text = assert(io.open(path)):read("*a")
			local listed = {}
			for entry in text:match("for _, text in ipairs%(%{(.-)%}%) do\n%s*english%[text%] = true"):gmatch('"(.-)"') do listed[entry] = true end
			local missing = {}
			for used in text:gmatch('L%["(.-)"%]') do
				if not listed[used] then missing[#missing + 1] = used end
			end
			assert(next(listed) and #missing == 0, "not in the file's string list: " .. table.concat(missing, "; "))
		end)
	end

	-- Every module loaded the sharing code, shared or not. Fails if the work file needs it, so a module without it breaks.
	it("a module that does not load the sharing file gets its page and commands", function()
		NewClient()
		Load(CURRENT)
		local tk = LoadWork("Alpha", nil, true)
		assert(tk.NewShare == nil and tk.wire == nil)
		local module = tk:RegisterModule("Alpha")
		tk:BuildOptions(module, {}, {})
		local went
		tk:RegisterCommands(module, "alpha", { { action = "go", description = "Go", run = function() went = true end } })
		tk:FinishModule(module)
		tk:Dispatch("alpha", "go")
		assert(went and #tk.commands.alpha.entries == 3, "a command is missing, or one for sharing was added")
	end)

	-- Fails if two modules that keep finds could differ in keys, defaults or the rules of sending and taking in.
	it("the source rows and the share's rules are the kit's", function()
		NewClient()
		Load(CURRENT)
		local tk = LoadWork("Alpha")
		local options = { sourceLevel = 3 }
		local level, second = tk:SourceRows({ addon = "Alpha" }, options, { self = "Tracks only things you see.", friends = true,
			label = "Track Things From", shareTooltip = "Sends things.", shareNote = "Others can tell." })
		assert(options.sourceLevel == tk.SOURCE_LEVEL.FRIENDS, "a saved level that is not offered becomes the nearest below it")
		options.sourceLevel = 0
		tk:SourceRows({ addon = "Alpha" }, options, { self = "Tracks only things you see.", friends = true })
		assert(options.sourceLevel == tk.SOURCE_LEVEL.SELF, "a saved level below every offered one becomes the lowest")
		assert(level.key == "sourceLevel" and level.default == tk.SOURCE_LEVEL.FRIENDS and second == nil, "one row, under the kit's key and default")
		assert(level.note == "Sends things. Others can tell.", "the one row does not say finds are sent: " .. tostring(level.note))
		-- An answer saved by the switch that is gone stops nothing.
		local spec = {}
		pcall(tk.NewShare, tk, { addon = "Alpha", saved = { shareFinds = false }, characterSaved = { shareFinds = false } }, spec)
		for _, value in ipairs({ tk.SOURCE_LEVEL.SELF, tk.SOURCE_LEVEL.FRIENDS }) do
			options.sourceLevel = value
			assert(spec.sending() == true and spec.receiving() == true, "level " .. value .. " stopped sending or taking in")
			assert(tk.TakesFriends(options) == (value == tk.SOURCE_LEVEL.FRIENDS), "level " .. value .. " shows the wrong finds")
		end
	end)

	-- Fails if a build handed to other players changes a setting, keeps a name, writes a line or runs a handler that is not listed for it.
	-- Fails if a line ignores the player's chat settings: it goes to each window that shows System messages, and to the
	-- default window only when none does, so it is never lost.
	it("a chat line goes to the windows that show System messages, else to the default one", function()
		NewClient()
		Load(CURRENT)
		local core = LibStub("JigBoltgripToolkit-2.0")
		local got = { general = 0, loot = 0, combat = 0, default = 0 }
		local function Window(key, system)
			return { AddMessage = function() got[key] = got[key] + 1 end, ContainsMessageGroup = function(_, group) return system and group == "SYSTEM" end }
		end
		local defaultWindow = DEFAULT_CHAT_FRAME
		DEFAULT_CHAT_FRAME = { AddMessage = function() got.default = got.default + 1 end }
		CHAT_FRAMES = { "TestChatGeneral", "TestChatLoot", "TestChatCombat" }
		TestChatGeneral, TestChatLoot, TestChatCombat = Window("general", true), Window("loot", true), Window("combat", false)
		core:Print("one")
		local placed = ("%d %d %d %d"):format(got.general, got.loot, got.combat, got.default)
		TestChatGeneral, TestChatLoot = Window("general", false), Window("loot", false)
		core:Print("two")
		local fallback = ("%d %d %d %d"):format(got.general, got.loot, got.combat, got.default)
		CHAT_FRAMES, TestChatGeneral, TestChatLoot, TestChatCombat, DEFAULT_CHAT_FRAME = nil, nil, nil, nil, defaultWindow
		assert(placed == "1 1 0 0", "general, loot, combat, default got " .. placed)
		assert(fallback == "1 1 0 1", "with System on no window: " .. fallback)
	end)
	it("a tester build changes no setting, keeps no name, logs only what is listed and runs only listed handlers", function()
		NewClient()
		local set, frames, watched = {}, {}, {}
		debugstack = function() return "" end
		C_AddOns.GetAddOnMetadata = function(_, field)
			return field == "X-Toolkit-Build" and "tester" or field == "Title" and "Alpha title" or field == "Version" and "0.1.0-beta.5" or nil
		end
		C_CVar = { GetCVar = function() return "0.4" end, SetTempCVar = function(name) set[#set + 1] = name end }
		CreateFrame = function()
			local frame = { SetScript = function(self, _, fn) self.script = fn end, Show = function() end, Hide = function() end,
				UnregisterAllEvents = function() end }
			frame.RegisterEvent = function(self, event) watched[event] = true; self.events = self.events or {}; self.events[event] = true end
			frames[#frames + 1] = frame
			return frame
		end
		GetBuildInfo = function() return "1.60.1", "71139" end
		UnitName, UnitLevel, UnitGUID = function() return "Corvus" end, function() return 30 end, function() return "Player-1-00000001" end
		UnitClass, UnitRace = function() return "Warrior", "WARRIOR", 1 end, function() return "Gnome", "Gnome", 7 end
		GetPhysicalScreenSize, GetLocale = function() return 1280, 800 end, function() return "enUS" end
		C_Map = { GetBestMapForUnit = function() return 1429 end, GetMapInfo = function() return { name = "Elwynn" } end,
			GetPlayerMapPosition = function() return { GetXY = function() return 0.5, 0.25 end } end }
		C_MapExplorationInfo = { GetExploredAreaIDsAtPosition = function() return { 42 } end }
		IsInInstance = function() return false end
		GetSubZoneText, date = function() return "" end, function() return "12:00:00 " end
		hooksecurefunc = function() end
		Load(CURRENT)
		local core = LibStub("JigBoltgripToolkit-2.0")
		local tk = LoadWork("Alpha")
		local module = tk:RegisterModule("Alpha")
		module.testerKeep = { ["drop kept"] = true }
		module.testerWatch = { LOOT_READY = true }
		GetProfessions = function() return 2, 1 end
		GetProfessionInfo = function(index) return "x", 1, index * 100, 300, 0, 0, index == 1 and 202 or 185 end
		-- A working build ran here before: its log names the character.
		local saved, own = { devLog = { "12:00:00 session character=Corvus" }, devLogRun = 1 }, {}
		module.saved, module.characterSaved = saved, own
		local probed = false
		tk:RegisterCommands(module, { { action = "probe", description = "Probe", troubleshooting = true, run = function() probed = true end } })
		tk:Dispatch(module.command, "probe")
		assert(not probed, "a development command is not there to run")
		assert(tk.LogLine("x", tk:Place(module)) == "x instance=false", "a module that takes no place says none")
		module.testerFacts = { place = true }
		module.state, module.stateCVars = function() return "key", "F", "lure", nil end, { "Sound_SFXVolume" }
		local failing = false
		tk:StartLog(module, saved, { LOOT_READY = function() if failing then error("Corvus failed") end end, NAME_PLATE_UNIT_ADDED = function() end })
		tk:Trace(module, "drop kept", "item", 5, "name", "Thrall")
		tk:Trace(module, "pool slice", "rows", 5)
		core:LogAll("pad move", "dir", "UP")
		core:OnLuaError("Corvus broke", "Interface/AddOns/Alpha/Core.lua:1: x\nInterface/AddOns/Other/Other.lua:9: y")
		core:OnLuaError("elsewhere", "Interface/AddOns/Other/Other.lua:9: y")
		-- The world loads twice: the state and the character are each written once, while they do not change.
		local watch
		for _, frame in ipairs(frames) do if frame.events and frame.events.PLAYER_LOGOUT then watch = frame end end
		watch.script(watch, "PLAYER_ENTERING_WORLD")
		watch.script(watch, "PLAYER_ENTERING_WORLD")
		local text = table.concat(saved.devLog, "\n")
		assert(#set == 0, "no setting is changed")
		assert(text:find("build_kind=tester map=1429", 1, true) and tk.LogLine("x", tk:Place(module)) == "x map=1429 instance=false",
			"a module that takes the place gets the map, and no spot it did not take")
		local _, states = text:gsub("state key=F lure=%- sound_sfxvolume=0.4", "")
		assert(states == 1, "the module's state is one line, written again only when it changes")
		assert(text:find("drop kept", 1, true) and not text:find("pool slice", 1, true) and not text:find("pad move", 1, true),
			"only listed lines are kept")
		assert(not text:find("Corvus", 1, true) and text:find("character=me-1", 1, true), "no name is kept")
		assert(not text:find("Thrall", 1, true) and text:find("name=peer-1", 1, true), "another player in a module's line is a label")
		assert(watched.LOOT_READY and not watched.NAME_PLATE_UNIT_ADDED, "only listed handlers run")
		assert(not text:find("Player-1", 1, true) and saved.characters == 1 and own.character == 1 and saved.testerCharacters == nil,
			"the account's table holds no character ID")
		local _, characters = text:gsub("character level=30 skills=185:200,202:100", "")
		assert(text:find("class=1 race=7", 1, true) and characters == 1, "the session says class and race, and one line the level and skills")
		assert(text:find("Alpha/Core.lua", 1, true) and not text:find("Other", 1, true) and not text:find("elsewhere", 1, true),
			"only our own faults are kept")
		failing = true
		watch.script(watch, "LOOT_READY")
		text = table.concat(saved.devLog, "\n")
		assert(text:find("handler error event=LOOT_READY", 1, true) and not text:find("Corvus", 1, true), "a handler's error keeps no name")
		-- The next login is the same tester build: its own log stays.
		tk:StartLog(module, saved, {})
		assert(table.concat(saved.devLog, "\n"):find("drop kept", 1, true), "a tester build keeps the log it wrote")
		-- Cleared lines stayed in an open log window. A window showing other text is left alone.
		local shown
		core.textFrame = { IsShown = function() return true end, Show = function() end, Title = { SetText = function() end },
			ScrollingEditBox = { SetText = function(_, value) shown = value end } }
		core:ShowAllLogs(true, true)
		assert(shown:find("drop kept", 1, true), "the window shows the log")
		SlashCmdList.BOLTGRIP("log clear")
		assert(not shown:find("drop kept", 1, true), "the cleared lines are still shown")
		core:ShowText("Other", "report", true)
		SlashCmdList.BOLTGRIP("log clear")
		assert(shown == "report", "another window's text is replaced")
	end)

	-- Fails if a release keeps a beta's lines (the module's testerKeep, a routine share step, the zone, timings) or runs a
	-- handler it does not list, if a beta is read as a release and loses them, or if a beta lacks what a release keeps.
	for _, case in ipairs({
		{ version = "0.1.0-beta.5", release = false },
		{ version = "v1.0.0-ALPHA2", release = false },
		{ version = "v0.2.0-rc1", release = true },
		{ version = "0.2.0", release = true },
		{ version = "827c1ef@08 827c1ef0 2026-12-09T12:00:00Z", release = true },
		{ release = true },
		-- Not semver words: a numeric pre-release part and a fourth number are releases; only alpha or beta makes a beta.
		{ version = "1.0.0-1", release = true },
		{ version = "1.2.3.4", release = true },
		{ version = "1.2.3.4-beta1", release = false },
	}) do
		it(("a tester build versioned %s keeps %s lines"):format(tostring(case.version), case.release and "a release's" or "a beta's"), function()
			NewClient()
			local frames, watched = {}, {}
			C_AddOns.GetAddOnMetadata = function(_, field)
				return field == "X-Toolkit-Build" and "tester" or field == "Version" and case.version or nil
			end
			C_CVar = C_CVar or { GetCVar = function() end, SetTempCVar = function() end }
			CreateFrame = function()
				local frame = { SetScript = function(self, _, fn) self.script = fn end, Show = function() end, Hide = function() end,
				UnregisterAllEvents = function() end }
				frame.RegisterEvent = function(self, event) watched[event] = true; self.events = self.events or {}; self.events[event] = true end
				frames[#frames + 1] = frame
				return frame
			end
			Load(CURRENT)
			local tk = LoadWork("Alpha")
			local module = tk:RegisterModule("Alpha")
			module.testerKeep, module.testerWatch, module.testerFacts = { ["beta line"] = true }, { LOOT_READY = true }, { place = true }
			module.releaseKeep, module.releaseWatch = { ["release line"] = true }, { BAG_UPDATE = true }
			local saved = {}
			tk:StartLog(module, saved, { LOOT_READY = function() end, BAG_UPDATE = function() error("bag") end })
			tk:Trace(module, "beta line")
			tk:Trace(module, "release line")
			tk:Trace(module, "share request", "after", 0)
			tk:Trace(module, "share gave up")
			for _, event in ipairs({ "share connected", "share chat", "share restrictions", "share prefixes", "share session",
				"share validation", "share validated" }) do
				tk:Trace(module, event, "kept", true)
			end
			tk:TimeMs(module, "build", 4)
			assert((#tk:TimingLines(module) == 0) == case.release, "a release keeps no timing, a beta keeps it")
			local watch
			for _, frame in ipairs(frames) do if frame.events and frame.events.PLAYER_LOGOUT then watch = frame end end
			watch.script(watch, "ZONE_CHANGED")
			tk:Trace(module, "share gave up")
			watch.script(watch, "GAME_PAD_ACTIVE_CHANGED", true)
			watch.script(watch, "BAG_UPDATE")
			watch.script(watch, "PLAYER_LOGOUT")
			local text = table.concat(saved.devLog, "\n")
			local function Has(what) return text:find(what, 1, true) ~= nil end
			-- A line whose event is `event`: after its time, not inside another line's text.
			local function HasEvent(event)
				for _, line in ipairs(saved.devLog) do
					if line:match("^[%d:]+ " .. event:gsub("%s", "%%s") .. " ") then return true end
				end
				return false
			end
			local beta = not case.release
			assert(Has("beta line") == beta and Has("share request") == beta and HasEvent("zone") == beta and Has("timing name=build") == beta,
				"the beta's lines: " .. text)
			assert(Has("release line") and Has("share gave up") and Has("share connected kept") and Has("share chat kept")
				and Has("share restrictions kept") and Has("share prefixes kept") and Has("share session kept")
				and Has("share validation kept") and Has("share validated kept")
				and Has("input device=gamepad") and Has("handler error event=BAG_UPDATE"),
				"the release's lines, which a beta keeps too: " .. text)
			assert(watched.LOOT_READY == (beta or nil) and watched.BAG_UPDATE, "the handlers run")
		end)
	end

	-- Fails if a player's log keeps what a fuller build wrote: a working build's names, or a beta's places after its release.
	it("a build empties a log a fuller kind wrote, and keeps its own", function()
		NewClient()
		Load(CURRENT)
		local version, tester
		C_AddOns.GetAddOnMetadata = function(_, field)
			return field == "X-Toolkit-Build" and tester or field == "Version" and version or nil
		end
		local function After(was, stamp, number)
			tester, version = stamp, number
			local core = LibStub("JigBoltgripToolkit-2.0")
			core.logs, core.logOrder = {}, {}
			local tk = LoadWork("Alpha")
			local saved = { devLog = { "old line" }, devLogKind = was }
			tk:StartLog(tk:RegisterModule("Alpha"), saved, {})
			return saved.devLog[1] == "old line", saved.devLogKind
		end
		for _, case in ipairs({ { nil, "tester", "1.0.0-beta.1", false, "tester" }, { "working", "tester", "1.0.0", false, "release" },
			{ "tester", "tester", "1.0.0", false, "release" }, { "tester", "tester", "1.0.0-beta.2", true, "tester" },
			{ "release", "tester", "1.0.1", true, "release" }, { "release", "tester", "1.1.0-beta.1", true, "tester" },
			{ "release", nil, "1.0.0", true, "working" } }) do
			local kept, kind = After(case[1], case[2], case[3])
			assert(kept == case[4] and kind == case[5], ("%s then %s %s: kept=%s kind=%s"):format(tostring(case[1]), tostring(case[2]),
				case[3], tostring(kept), tostring(kind)))
		end
	end)

	-- Fails if what a load found, a share's reset counter among it, is lost because the log starts after the save is read.
	it("lines from before the log starts are written as it starts, in a build that keeps them", function()
		NewClient()
		Load(CURRENT)
		local tk = LoadWork("Alpha")
		local module, saved = tk:RegisterModule("Alpha"), {}
		tk:Trace(module, "share counter reset", "renumbered", 3)
		assert(not tk:Keeps(module, "share counter reset"), "a log that has not started takes nothing")
		for _ = 1, 30 do tk:Trace(module, "flood") end
		tk:StartLog(module, saved, {})
		local text = table.concat(saved.devLog, "\n")
		assert(text:find("share counter reset renumbered=3", 1, true), "the early line was lost: " .. text)
		assert(select(2, text:gsub("flood", "")) == 9, "the early lines have no bound")
		assert(tk:Keeps(module, "anything"), "a working build keeps every line")
	end)

	-- Fails if a player's build walks every addon's memory during play, or a working build does it untimed, so the frame it
	-- costs has no name, reads it in a fight, or makes one walk per module each round.
	for _, tester in ipairs({ true, false }) do
		it(tester and "a tester build reads memory only at logout"
			or "a working build reads memory after login and every round outside a fight, once for all modules, and times it", function()
			NewClient()
			local kept = { C_Timer = C_Timer, debugprofilestop = debugprofilestop, GetTime = GetTime, RunNextFrame = RunNextFrame,
				UpdateAddOnMemoryUsage = UpdateAddOnMemoryUsage, GetAddOnMemoryUsage = GetAddOnMemoryUsage,
				InCombatLockdown = InCombatLockdown }
			local ok, problem = xpcall(function()
				local frames, timers, tickers, reads, clock, now, fighting = {}, {}, {}, 0, 0, 100, false
				C_AddOns.GetAddOnMetadata = function(_, field) return field == "X-Toolkit-Build" and tester and "tester" or nil end
				C_CVar = C_CVar or { GetCVar = function() end, SetTempCVar = function() end }
				CreateFrame = function()
					local frame = { SetScript = function(self, _, fn) self.script = fn end, Show = function() end, Hide = function() end,
				UnregisterAllEvents = function() end }
					frame.RegisterEvent = function(self, event) self.events = self.events or {}; self.events[event] = true end
					frames[#frames + 1] = frame
					return frame
				end
				C_Timer = { After = function(delay, fn) timers[#timers + 1] = { delay = delay, fn = fn } end,
					NewTicker = function(every, fn) tickers[#tickers + 1] = { every = every, fn = fn } end }
				InCombatLockdown = function() return fighting end
				RunNextFrame = function(fn) fn() end
				debugprofilestop = function() return clock end
				GetTime = function() return now end
				UpdateAddOnMemoryUsage = function() reads, clock = reads + 1, clock + 40 end
				GetAddOnMemoryUsage = function() return 100 + reads end
				Load(CURRENT)
				local tk = LoadWork("Alpha")
				local module = tk:RegisterModule("Alpha")
				local saved = {}
				tk:StartLog(module, saved, {})
				now = 110
				local other, otherSaved = tk:RegisterModule("Beta"), {}
				tk:StartLog(other, otherSaved, {})
				for _, timer in ipairs(timers) do if timer.delay == 10 then timer.fn() end end
				assert(#tk:TimingLines(other) == 0, "a module whose call made no walk times none")
				assert(reads == (tester and 0 or 1), "readings in play: " .. reads)
				assert(#tickers == (tester and 0 or 2), "rounds started: " .. #tickers)
				local function Round()
					for _, ticker in ipairs(tickers) do
						assert(ticker.every == 600, "round length: " .. ticker.every)
						ticker.fn()
						now = now + 1 -- modules' rounds fall in different frames
					end
				end
				now, fighting = 710, true
				Round()
				assert(reads == (tester and 0 or 1), "a round in a fight read memory")
				now, fighting = 720, false
				Round()
				assert(reads == (tester and 0 or 2), "one walk serves every module's round: " .. reads)
				if not tester then
					local text = table.concat(otherSaved.devLog, "\n")
					assert(text:find("memory own_kb=102 login_kb=101", 1, true), "the module that made no walk logs its round: " .. text)
				end
				now = 1400
				for _, frame in ipairs(frames) do if frame.events and frame.events.PLAYER_LOGOUT then frame.script(frame, "PLAYER_LOGOUT") end end
				local text = table.concat(saved.devLog, "\n")
				if tester then
					assert(reads == 1 and text:find("memory own_kb=101 login_kb=- login_after_s=- growth_kb=-", 1, true), text)
				else
					assert(text:find("memory own_kb=103 login_kb=101 login_after_s=10 growth_kb=2", 1, true), text)
					assert(text:find("ran=\"memory reading:40.0\"", 1, true) and text:find("timing name=\"memory reading\" runs=2", 1, true), text)
				end
			end, debug.traceback)
			for _, name in ipairs({ "C_Timer", "debugprofilestop", "GetTime", "RunNextFrame", "UpdateAddOnMemoryUsage", "GetAddOnMemoryUsage",
				"InCombatLockdown" }) do
				_G[name] = kept[name]
			end
			assert(ok, tostring(problem))
		end)
	end

	-- Fails if a working build is read as a release by its version, or holds its zone lines as a tester build does.
	it("a working build with a release's version keeps every line and writes each zone line at once", function()
		NewClient()
		local frames, realMap = {}, C_Map
		C_AddOns.GetAddOnMetadata = function(_, field) return field == "Version" and "0.2.0" or nil end
		C_CVar = C_CVar or { GetCVar = function() end, SetTempCVar = function() end }
		CreateFrame = function()
			local frame = { SetScript = function(self, _, fn) self.script = fn end, Show = function() end, Hide = function() end,
				UnregisterAllEvents = function() end }
			frame.RegisterEvent = function(self, event) self.events = self.events or {}; self.events[event] = true end
			frames[#frames + 1] = frame
			return frame
		end
		C_Map = { GetBestMapForUnit = function() return 1430 end, GetMapInfo = function() return { name = "Map" } end,
			GetPlayerMapPosition = function() return nil end }
		Load(CURRENT)
		local tk = LoadWork("Alpha")
		local module = tk:RegisterModule("Alpha")
		local saved = {}
		tk:StartLog(module, saved, {})
		local watch
		for _, frame in ipairs(frames) do if frame.events and frame.events.PLAYER_LOGOUT then watch = frame end end
		tk:Trace(module, "pool slice", "rows", 5)
		watch.script(watch, "ZONE_CHANGED")
		C_Map = realMap
		assert(not tk.IsRelease(module) and not module.tester and saved.devLog[#saved.devLog - 1]:find("pool slice rows=5", 1, true)
			and saved.devLog[#saved.devLog]:find("zone map=1430", 1, true), "the working build's last lines: " .. table.concat(saved.devLog, " | "))
	end)

	-- A beta that takes the place, logging, with its watch frame; the map the player stands on is set through the returned
	-- function, and its lines are read from `saved`.
	local function PlacedBeta()
		NewClient()
		local frames = {}
		C_AddOns.GetAddOnMetadata = function(_, field)
			return field == "X-Toolkit-Build" and "tester" or field == "Version" and "0.1.0-beta.5" or nil
		end
		C_CVar = C_CVar or { GetCVar = function() end, SetTempCVar = function() end }
		CreateFrame = function()
			local frame = { SetScript = function(self, _, fn) self.script = fn end, Show = function() end, Hide = function() end,
				UnregisterAllEvents = function() end }
			frame.RegisterEvent = function(self, event) self.events = self.events or {}; self.events[event] = true end
			frames[#frames + 1] = frame
			return frame
		end
		local map = 1429
		C_Map = { GetBestMapForUnit = function() return map end, GetMapInfo = function() return { name = "Map" } end,
			GetPlayerMapPosition = function() return nil end }
		Load(CURRENT)
		local tk = LoadWork("Alpha")
		local module = tk:RegisterModule("Alpha")
		module.testerKeep, module.testerFacts = { ["drop kept"] = true }, { place = true }
		local saved = {}
		tk:StartLog(module, saved, {})
		local watch
		for _, frame in ipairs(frames) do if frame.events and frame.events.PLAYER_LOGOUT then watch = frame end end
		return tk, module, saved, function(event, ...) watch.script(watch, event, ...) end, function(value) map = value end
	end
	setfenv(PlacedBeta, G)

	-- Fails if a tester build writes a zone change no kept line follows, or a kept line lacks the zone it happened in.
	it("a tester build writes the latest zone only just before its next kept line", function()
		local realMap = C_Map
		local tk, module, saved, Fire, SetMap = PlacedBeta()
		local before = #saved.devLog
		SetMap(1430)
		Fire("ZONE_CHANGED_NEW_AREA")
		SetMap(1431)
		Fire("ZONE_CHANGED")
		local held = #saved.devLog - before
		tk:Trace(module, "drop kept", "item", 5)
		SetMap(1432)
		Fire("ZONE_CHANGED")
		C_Map = realMap
		local written = { unpack(saved.devLog, before + 1) }
		assert(held == 0 and #written == 2 and written[1]:find("zone map=1431", 1, true) and written[2]:find("drop kept item=5", 1, true),
			"zone changes then a kept line wrote: " .. table.concat(written, " | "))
	end)

	-- Fails if a held zone is written after a later input line, or a zone nothing followed is written by the logout lines,
	-- outside its session.
	it("a held zone goes before a later input line, and one held at logout is dropped", function()
		local realMap = C_Map
		local tk, module, saved, Fire, SetMap = PlacedBeta()
		local before = #saved.devLog
		SetMap(1430)
		Fire("ZONE_CHANGED")
		Fire("GAME_PAD_ACTIVE_CHANGED", true)
		SetMap(1431)
		Fire("ZONE_CHANGED")
		tk:TimeMs(module, "build", 4)
		Fire("PLAYER_LOGOUT")
		C_Map = realMap
		local written = { unpack(saved.devLog, before + 1) }
		local text = table.concat(written, " | ")
		assert(written[1]:find("zone map=1430", 1, true) and written[2]:find("input device=gamepad", 1, true), "zone then input: " .. text)
		assert(not text:find("map=1431", 1, true) and text:find("timing name=build", 1, true), "the zone held at logout: " .. text)
	end)

	-- Fails if a clean move carries cursor= or tainted_by=, or a tainted move or a recipe is left out.
	it("a pad move writes the cursor's taint only when it is tainted", function()
		NewClient()
		local hooked, realCVar, realDate = nil, C_CVar, date
		EventUtil.ContinueOnAddOnLoaded = function(addon, callback) if addon == "Blizzard_GamepadSmartNavigation" then callback() end end
		hooksecurefunc = function(t, name, fn) if t == SmartNavigation and name == "HandleNavigationInput" then hooked = fn end end
		SmartNavigation, SMART_NAV_INPUT_DIRECTION = {}, { UP = 1, DOWN = 2 }
		C_CVar = { GetCVar = function() end, SetTempCVar = function() end }
		CreateFrame = function()
			return { SetScript = function() end, RegisterEvent = function() end, UnregisterAllEvents = function() end,
				Show = function() end, Hide = function() end }
		end
		date = function() return "" end
		Load(CURRENT)
		local tk = LoadWork("Alpha")
		local module = tk:RegisterModule("Alpha")
		local saved = {}
		tk:StartLog(module, saved, {})
		local tainted
		issecurevariable = function() if tainted then return false, "Tackletron" end return true end
		local function Move(direction, data)
			local button = { IsForbidden = function() return false end, GetDebugName = function() return "Row" end,
				GetElementData = function() return data end }
			hooked({ currentButton = button }, false, direction)
			return saved.devLog[#saved.devLog]
		end
		local clean, recipe = Move(1), Move(2, { recipeInfo = { recipeID = 2549 } })
		tainted = true
		local bad = Move(1)
		tainted = false
		-- A button of the trade window: the client raises an error for any method but IsForbidden.
		local function Refuse() error("Attempt to access forbidden object from code tainted by an AddOn") end
		hooked({ currentButton = { IsForbidden = function() return true end, GetDebugName = Refuse, GetElementData = Refuse } }, false, 1)
		local forbidden = saved.devLog[#saved.devLog]
		issecurevariable, hooksecurefunc, SmartNavigation, SMART_NAV_INPUT_DIRECTION = nil, nil, nil, nil
		C_CVar, date = realCVar, realDate
		assert(clean == "pad move dir=UP to=Row", "a clean move: " .. tostring(clean))
		assert(recipe == "pad move dir=DOWN to=Row recipe=2549", "a clean move on a recipe: " .. tostring(recipe))
		assert(bad == "pad move dir=UP to=Row cursor=tainted tainted_by=Tackletron", "a tainted move: " .. tostring(bad))
		assert(forbidden == "pad move dir=UP to=forbidden", "a move onto a forbidden button: " .. tostring(forbidden))
	end)

	-- Fails if the d-pad hook builds its line itself: a copy that hooked first would keep its own line shape, and no newer
	-- copy's change could reach it. The hook must call the method, which the newest copy replaces.
	it("the d-pad hook calls the core's method, so the newest copy's line reaches an older copy's hook", function()
		NewClient()
		local hooked
		EventUtil.ContinueOnAddOnLoaded = function(addon, callback) if addon == "Blizzard_GamepadSmartNavigation" then callback() end end
		hooksecurefunc = function(t, name, fn) if t == SmartNavigation and name == "HandleNavigationInput" then hooked = fn end end
		SmartNavigation = {}
		C_CVar = C_CVar or { GetCVar = function() end, SetTempCVar = function() end }
		CreateFrame = function()
			return { SetScript = function() end, RegisterEvent = function() end, UnregisterAllEvents = function() end,
				Show = function() end, Hide = function() end }
		end
		Load(CURRENT)
		local core = LibStub("JigBoltgripToolkit-2.0")
		core:StartLog({ addon = "Alpha", title = "Alpha" }, {})
		local got
		core.PadMove = function(_, nav, isDown, direction) got = { nav, isDown, direction } end
		hooked("nav", false, 3)
		hooksecurefunc, SmartNavigation = nil, nil
		assert(got and got[1] == "nav" and got[2] == false and got[3] == 3, "the hook did not call the method")
	end)

	-- Fails if a working-build line reads like a player's line: it must be grey and tagged.
	it("a debug line is grey and tagged [Debug]", function()
		NewClient()
		Load(CURRENT)
		LoadWork("Alpha"):Debug("probe")
		local line = chat[#chat]
		assert(line:find("|cff808080[Debug] probe|r", 1, true) ~= nil, "a debug line is grey and tagged [Debug]")
	end)

	-- Fails if a blocked action's scan misses a gamepad field an addon wrote, so the writer stays unnamed.
	it("a blocked action names gamepad fields an addon tainted", function()
		NewClient()
		Load(CURRENT)
		toolkit = LoadWork("Alpha")
		local manager = { RemoveSet = function() end, coreSet = {} }
		GamepadSharedUtility = { InputBindingManager = manager }
		issecurevariable = function(t, key) if t == manager and key == "RemoveSet" then return false, "Tackletron" end return true end
		local fields = toolkit:ScanTaint()
		GamepadSharedUtility, issecurevariable = nil, nil
		assert(#fields == 1 and fields[1] == "tainted field path=GamepadSharedUtility.InputBindingManager.RemoveSet addon=Tackletron",
			"a blocked action names gamepad fields an addon tainted")
	end)

	-- Made up to the shape of a client frame: its table holds a userdata at key 0, and a forbidden frame answers only
	-- IsForbidden.
	local function Frame(name, forbidden)
		local frame = { [0] = newproxy(), IsForbidden = function() return forbidden end }
		frame.GetName = function() if forbidden then error("forbidden frame") end return name end
		return frame
	end
	-- issecurevariable as the client takes it: a string key only. Each field listed in `tainted` is written on its table
	-- and named as an addon's.
	local function SecureVariable(tainted)
		for t, keys in pairs(tainted) do
			for key in pairs(keys) do t[key] = t[key] or true end
		end
		return function(t, key)
			if type(key) ~= "string" then error('Usage: issecurevariable([table,] "variable")') end
			if tainted[t] and tainted[t][key] then return false, "Tackletron" end
			return true
		end
	end

	-- Fails if a blocked action's scan misses a field on a frame kept as a key of a set (the action bar's event frames
	-- key their buttons; a frame pool keys its active frames to true), names a frame by its table's address, or hands a
	-- key that is not a string to issecurevariable.
	it("a blocked action names a tainted field on a frame kept as a set's key", function()
		NewClient()
		Load(CURRENT)
		toolkit = LoadWork("Alpha")
		local button, tip = Frame("OverrideActionBarButton3"), Frame(nil)
		ActionBarActionEventsFrame = { frames = { [button] = button } }
		HelpTip = { framePool = { activeObjects = { [tip] = true } } }
		issecurevariable = SecureVariable({ [button] = { UpdatePressAndHoldAction = true }, [tip] = { info = true } })
		local fields = toolkit:ScanTaint()
		ActionBarActionEventsFrame, HelpTip, issecurevariable = nil, nil, nil
		table.sort(fields)
		assert(#fields == 2
			and fields[1] == "tainted field path=HelpTip.framePool.activeObjects[table].info addon=Tackletron"
			and fields[2] == "tainted field path=OverrideActionBarButton3.UpdatePressAndHoldAction addon=Tackletron",
			"a blocked action names a tainted field on a frame kept as a set's key: " .. table.concat(fields, " | "))
	end)

	-- Fails if the scan reads a forbidden frame, whose methods error in the client, or stops before the frames after it.
	it("a blocked action skips a forbidden frame", function()
		NewClient()
		Load(CURRENT)
		toolkit = LoadWork("Alpha")
		local hidden, button = Frame(nil, true), Frame("ActionButton1")
		ActionBarButtonEventsFrame = { frames = { hidden, button } }
		issecurevariable = SecureVariable({ [hidden] = { OnEvent = true }, [button] = { OnEvent = true } })
		local ok, fields = pcall(toolkit.ScanTaint, toolkit)
		ActionBarButtonEventsFrame, issecurevariable = nil, nil
		assert(ok and #fields == 1 and fields[1] == "tainted field path=ActionButton1.OnEvent addon=Tackletron",
			"a blocked action skips a forbidden frame: " .. tostring(ok and table.concat(fields, " | ") or fields))
	end)

	-- Fails if an action bar full of tainted fields crowds the gamepad tables out of the capped list.
	it("a blocked action names gamepad fields first and stops at the cap", function()
		NewClient()
		Load(CURRENT)
		toolkit = LoadWork("Alpha")
		local manager, tainted = { RemoveSet = function() end }, {}
		tainted[manager] = { RemoveSet = true }
		local bar = {}
		for index = 1, 60 do
			local frame = Frame("ActionButton" .. index)
			bar[index], tainted[frame] = frame, { OnEvent = true }
		end
		ActionBarButtonEventsFrame = { frames = bar }
		GamepadSharedUtility = { InputBindingManager = manager }
		issecurevariable = SecureVariable(tainted)
		local fields = toolkit:ScanTaint()
		ActionBarButtonEventsFrame, GamepadSharedUtility, issecurevariable = nil, nil, nil
		assert(#fields == 40 and fields[1] == "tainted field path=GamepadSharedUtility.InputBindingManager.RemoveSet addon=Tackletron",
			"a blocked action names gamepad fields first and stops at the cap: " .. #fields .. " " .. tostring(fields[1]))
	end)

	-- Fails if a working build's reset leaves a once-only line silenced, or misses a module's own flag.
	it("the once-only reset clears every module's once-ever flags", function()
		NewClient()
		Load(CURRENT)
		local tk = LoadWork("Alpha")
		local one, two = tk:RegisterModule("One"), tk:RegisterModule("Two")
		local dbOne, dbTwo = {}, { tipShown = true }
		tk:SayOnce(one, dbOne, "told", "noise", "Report!")
		tk:RememberOnce(two, dbTwo, "tipShown")
		local cleared = LibStub("JigBoltgripToolkit-2.0"):ResetOnce()
		assert(cleared == 2 and dbOne.told == nil and dbTwo.tipShown == nil and tk:SayOnce(one, dbOne, "told", "noise", "Report!"),
			"the once-only reset clears every module's once-ever flags")
	end)

	-- Fails if the kit's log line drifts from logfmt: key order, quoting, nil, booleans, the ms rounding or a secret value.
	it("the kit writes logfmt lines", function()
		NewClient()
		Load(CURRENT)
		local tk = LoadWork("Alpha")
		local line = tk.LogLine("list shown", "id", 171, "name", "Mana Well", "kept", true, "gone", nil, "ms", 1.44, "tiny_ms", 0.044,
			"rate", 2.5, "big", 1795795181)
		assert(line == 'list shown id=171 name="Mana Well" kept=true gone=- ms=1.4 tiny_ms=0.04 rate=2.5 big=1795795181',
			"the kit writes logfmt lines: " .. line)
		assert(not pcall(tk.LogLine, "bad", "NotSnake", 1), "a key that is not snake_case is refused")
		-- Stands in for a secret value: reading it errors, as comparing a real one does.
		local secret, was = newproxy(true), issecretvalue
		getmetatable(secret).__tostring = function() error("read a secret value") end
		issecretvalue = function(value) return value == secret end
		local wrote, secretLine = pcall(tk.LogLine, "layout", "mana_bar", secret, "scale", 1)
		issecretvalue = was
		assert(wrote and secretLine == "layout mana_bar=<secret> scale=1", "a secret value breaks the line: " .. tostring(secretLine))
	end)

	-- Fails if a chat line names an item by plain text when its link is known, or breaks before the item is cached.
	it("an item in a chat line is its link, else its name, else its ID", function()
		NewClient()
		Load(CURRENT)
		local tk = LoadWork("Alpha")
		local cached = { [1] = { "Shiny Bauble", "|cff1eff00|Hitem:6529|h[Shiny Bauble]|h|r" } }
		C_Item = { GetItemInfo = function(id) local item = cached[id] if item then return item[1], item[2] end end,
			RequestLoadItemDataByID = function() end, GetItemNameByID = function(id) return id == 2 and "Aquadynamic Fish Attractor" or nil end }
		local link, name, unknown = tk.ItemText(1), tk.ItemText(2), tk.ItemText(3)
		C_Item = nil
		assert(link:find("|Hitem:6529|", 1, true) and name == "Aquadynamic Fish Attractor" and unknown == "item:3",
			"an item in a chat line is its link, else its name, else its ID")
	end)

	-- Starting the same addon twice (a module file loaded again) adds nothing.
	it("registering a module again returns the same module", function()
		NewClient()
		Load(CURRENT)
		toolkit = StartAddon("Alpha", "alpha")
		local rows = #buttons
		local modules = LibStub("JigBoltgripToolkit-2.0").modules
		assert(toolkit:RegisterModule("Alpha") == modules[1] and #modules == 1 and #buttons == rows,
			"registering a module again returns the same module")
	end)

	-- An unknown command prints the help, which names every command.
	it("unknown command prints the help", function()
		chat = {}
		SlashCmdList.BOLTGRIP_ALPHA("nonsense")
		local help = table.concat(chat, "\n")
		assert(help:find("/alpha go", 1, true) and not help:find("/alpha help", 1, true) and true or false,
			"unknown command prints the help")
	end)

	-- A troubleshooting section: a gold heading, its commands one step further in. Fails if the heading
	-- reads like a command row or its commands lose the extra step.
	local SPACER = "|TInterface\\Common\\spacer:0|t "
	local heading, probe
	it("a troubleshooting heading is gold and not a command row", function()
		local tk = toolkit
		local m = tk:RegisterModule("Gamma")
		tk:RegisterCommands(m, "gamma", { { action = "go", description = "Go", run = function() end },
			{ action = "probe", description = "Probe", run = function() end, troubleshooting = true } })
		chat = {}
		SlashCmdList.BOLTGRIP_GAMMA("nonsense")
		for _, line in ipairs(chat) do
			if line:find("Troubleshooting", 1, true) then heading = line end
			if line:find("/gamma probe", 1, true) then probe = line end
		end
		assert(heading == SPACER .. "|cffffd100Troubleshooting|r", "a troubleshooting heading is gold and not a command row")
	end)
	it("troubleshooting commands sit one step in", function()
		assert(probe ~= nil and probe:sub(1, 2 * #SPACER) == SPACER .. SPACER, "troubleshooting commands sit one step in")
	end)

	-- Options built from data. Fails if a setting loses its derived name or saved key, a note leaves its
	-- row's tooltip, an indented checkbox loses its parent, or a change stops reaching onChange.
	local registered, made, changed, built, m, tk, optionsSaved
	it("sections follow the toolkit's order whatever order a module lists them in", function()
		registered, made, changed = {}, {}, nil
		-- Blizzard's child: indented, greyed by its predicates, asked again when a variable it names changes. Setting a parent
		-- writes a field Options search reads unprotected, so nothing here may.
		local function Child(row)
			row.predicates, row.variables = {}, {}
			function row:SetParentInitializer() error("a row of ours sets no parent initializer") end
			function row:Indent() self.indented = true end
			function row:AddModifyPredicate(fn) table.insert(self.predicates, fn) end
			function row:AddEvaluateStateCVar(variable) table.insert(self.variables, variable) end
			row.frameEvents = {}
			function row:AddEvaluateStateFrameEvent(event) table.insert(self.frameEvents, event) end
		end
		Settings.VarType = { Boolean = "boolean", Number = "number", String = "string" }
		-- As Blizzard's settings do. The add-on setting's inbound call refuses a function in any argument
		-- (Blizzard_SettingsInbound.lua, ErrorIfFunctionArgs). The proxy setting's takes them, but its Init calls a function
		-- default or name unprotected and taints SettingsPanel.settings (Blizzard_Setting.lua), so it is refused here too.
		-- A setting resets through GetDefaultValueDerived. Same as tests/stubs.lua.
		-- The returned setting is Blizzard's: a write of a field on it is refused, and methods run on the real one.
		local function ReadOnly(setting)
			return setmetatable({}, {
				__index = function(_, field)
					local value = setting[field]
					if type(value) == "function" then return function(_, ...) return value(setting, ...) end end
					return value
				end,
				__newindex = function(_, field) error("a field was written on a setting Blizzard owns: " .. tostring(field), 2) end,
			})
		end
		local function Setting(kind, ...)
			local setting
			if kind == "addon" then
				for index = 1, select("#", ...) do
					assert(type(select(index, ...)) ~= "function", "Function values are not allowed for settings APIs")
				end
				local _, variable, key, store, varType, _, default = ...
				if store[key] == nil then store[key] = default end -- the setting's own seed of an empty saved value
				setting = { variable = variable, key = key, varType = varType }
				function setting:GetValueDerived() return store[key] end
				function setting:SetValueDerived(value) store[key] = value end
				function setting:GetDefaultValueDerived() return default end
			else
				local _, variable, varType, name, default, getValue, setValue = ...
				assert(type(name) ~= "function" and type(default) ~= "function",
					"a proxy setting's default or name is a function: Blizzard calls it unprotected at creation")
				setting = { variable = variable, key = variable:match("^[^_]*_(.*)$"), varType = varType }
				function setting:GetValueDerived() return getValue() end
				function setting:SetValueDerived(value) setValue(value) end
				function setting:GetDefaultValueDerived() return default end
			end
			function setting:GetValue() return self:GetValueDerived() end
			function setting:GetDefaultValue() return self:GetDefaultValueDerived() end
			function setting:SetValue(value)
				if self:GetValueDerived() ~= value then self:SetValueDerived(value) end
				if self.callback then self.callback(self, value) end
			end
			function setting:SetValueToDefault() self:SetValue(self:GetDefaultValueDerived()) end -- Blizzard's ignores a modify predicate
			function setting:SetValueChangedCallback(fn) self.callback = fn end
			local view = ReadOnly(setting)
			registered[setting.key] = view
			return view
		end
		Settings.RegisterAddOnSetting = function(...) return Setting("addon", ...) end
		Settings.RegisterProxySetting = function(...) return Setting("proxy", ...) end
		Settings.CreateCheckbox = function(_, setting, tooltip)
			local row = { checkbox = setting.key, tooltip = tooltip }
			Child(row)
			table.insert(buttons, row); made[setting.key] = row
			return row
		end
		Settings.CreateSliderOptions = function(minimum, maximum)
			local options = { minimum = minimum, maximum = maximum }
			function options:SetLabelFormatter(_, formatter) self.formatter = formatter end
			return options
		end
		Settings.CreateSlider = function(_, setting, options, tooltip)
			local row = { slider = setting.key, options = options, tooltip = tooltip }
			Child(row)
			table.insert(buttons, row); made[setting.key] = row
			return row
		end
		tk = toolkit
		m = tk:RegisterModule("Delta")
		buttons = {}
		optionsSaved = {}
		built = tk:BuildOptions(m, optionsSaved, {
			{ heading = "Audio", place = "blizzard", rows = {} },
			{ heading = "Keybindings", place = "blizzard", rows = {} },
			{ heading = "Combat", place = "blizzard", rows = {} },
			{ heading = "Things", place = "features", rows = {
				{ kind = "checkbox", key = "record", label = "Record Things", tooltip = "t", default = true, note = "Why." },
				{ kind = "checkbox", key = "announce", label = "Announce Things", tooltip = "t", default = true, under = "record" },
				{ kind = "choice", key = "mode", label = "Mode", tooltip = "t", default = 20,
					values = { { value = 10, label = "One", description = "The first." }, { value = 20, label = "Two" },
						{ value = 30, label = "Three" } }, onChange = function(value) changed = value end },
				{ kind = "checkbox", key = "pick", label = "Pick Things", tooltip = "t", default = true },
				{ kind = "choice", key = "kind", label = "Kind", tooltip = "t", default = 1, under = "pick",
					values = { { value = 1, label = "One" }, { value = 2, label = "Two" } } },
			} },
			{ heading = "Thing Sources", place = "sources", rows = {
				{ kind = "choice", key = "level", label = "Thing Sources", default = 1,
					values = tk:SourceChoices({ self = "Tracks only things you see for yourself.", public = "Also tracks things people link in chat.", openings = false }) },
			} },
		})
		-- Fails if a module's sections are not put in the toolkit's one order: sources, features, Blizzard's, key bindings.
		local headings = {}
		for _, row in ipairs(buttons) do if row.header then headings[#headings + 1] = row.header end end
		assert(table.concat(headings, ",") == "Thing Sources,Things,Combat,Audio,Keybindings",
			"sections follow the toolkit's order whatever order a module lists them in")
	end)
	-- Fails if the lead block gets a header or loses first place, or if a second unheaded block is let through.
	it("the lead section comes first with no header, and only one section may go without", function()
		buttons = {}
		tk:BuildOptions(m, {}, {
			{ heading = "Things", place = "features", rows = {} },
			{ place = "lead", rows = { { kind = "checkbox", key = "main", label = "Main Thing", tooltip = "t", default = true } } },
		})
		local shown = {}
		for _, row in ipairs(buttons) do shown[#shown + 1] = row.header or row.checkbox or "?" end
		assert(table.concat(shown, ",") == "main,Things", "the lead rows come first, under no header: " .. table.concat(shown, ","))
		for name, sections in pairs({
			["two lead sections"] = { { place = "lead", rows = {} }, { place = "lead", rows = {} } },
			["a headed lead section"] = { { heading = "Lead", place = "lead", rows = {} } },
			["a lead section with a tooltip"] = { { tooltip = "Never shown.", place = "lead", rows = {} } },
			["an unheaded features section"] = { { place = "features", rows = {} } },
		}) do
			assert(not pcall(tk.BuildOptions, tk, m, {}, sections), name .. " is refused")
		end
	end)
	-- Fails if a working build's section is not the very last on the page, after Commands, or a tester build may show one.
	it("a working section goes at the very bottom, after Commands, and only in a working build", function()
		local module = tk:RegisterModule("Epsilon")
		buttons = {}
		local settings = tk:BuildOptions(module, {}, {
			{ heading = "Working Build", place = "working", rows = {
				{ kind = "checkbox", key = "probe", label = "Probe Things", tooltip = "t", default = false } } },
			{ heading = "Things", place = "features", rows = {} },
		})
		tk:RegisterCommands(module, "epsilon", { { action = "go", description = "Go", run = function() end } })
		tk:FinishModule(module)
		local shown = {}
		for _, row in ipairs(buttons) do shown[#shown + 1] = row.header or row.checkbox or row.button or "?" end
		local text = table.concat(shown, ",")
		assert(text:find("^Things,Commands,.*,Working Build,probe$"), "the working section is last: " .. text)
		assert(settings.probe ~= nil, "a working row's setting joins the returned table")
		local metadata = C_AddOns.GetAddOnMetadata
		C_AddOns.GetAddOnMetadata = function(_, field) return field == "X-Toolkit-Build" and "tester" or nil end
		local ok = pcall(tk.BuildOptions, tk, tk:RegisterModule("Zeta"), {}, { { heading = "Working Build", place = "working", rows = {} } })
		C_AddOns.GetAddOnMetadata = metadata
		assert(not ok, "a tester build refuses a working section")
	end)
	-- Fails if the game's addon menu cannot reach a module through the core's functions: a press opens another module's page
	-- or acts in a fight, or hovering names no module.
	it("the addon menu opens the pressed module's options out of combat, and its tooltip names the module", function()
		local kept = { sub = Settings.RegisterVerticalLayoutSubcategory, open = Settings.OpenToCategory, fight = InCombatLockdown }
		local ids, opened, fighting = 0, {}, false
		Settings.RegisterVerticalLayoutSubcategory = function()
			ids = ids + 1
			local id = ids
			return { GetID = function() return id end, SetExpanded = function() end }, { AddInitializer = function() end }
		end
		Settings.OpenToCategory = function(id) opened[#opened + 1] = id end
		InCombatLockdown = function() return fighting end
		local first, second = tk:RegisterModule("MenuOne"), tk:RegisterModule("MenuTwo")
		JigBoltgripToolkit_OnAddonCompartmentClick("MenuTwo")
		fighting = true
		JigBoltgripToolkit_OnAddonCompartmentClick("MenuOne")
		local tip = {}
		GameTooltip = { SetOwner = function(_, owner, anchor) tip.owner, tip.anchor = owner, anchor end, Show = function() tip.shown = true end }
		GameTooltip_SetTitle = function(_, title) tip.title = title end
		JigBoltgripToolkit_OnAddonCompartmentEnter("MenuOne", "button")
		Settings.RegisterVerticalLayoutSubcategory, Settings.OpenToCategory, InCombatLockdown = kept.sub, kept.open, kept.fight
		GameTooltip, GameTooltip_SetTitle = nil, nil
		assert(#opened == 1 and opened[1] == second.category:GetID() and first.category:GetID() ~= second.category:GetID(),
			"a press opens only the pressed module's page, and none in a fight: " .. table.concat(opened, ","))
		assert(tip.owner == "button" and tip.anchor == "ANCHOR_RIGHT" and tip.title == first.title and tip.shown,
			"the tooltip names the hovered module")
	end)
	-- Fails if a sources section may put another row above its source choice.
	it("a sources section starts with its source choice", function()
		local choiceSecond = pcall(tk.BuildOptions, tk, m, {}, { { heading = "Late Sources", place = "sources", rows = {
			{ kind = "checkbox", key = "early", label = "Early", default = true },
			{ kind = "choice", key = "late", label = "Late Sources", default = 1, values = tk:SourceChoices({ self = "Tracks only things you see for yourself." }) } } } })
		assert(not choiceSecond, "a sources section starts with its source choice")
	end)
	-- Fails if hand-built source choices pass, a level beyond Self Found and Friends is offered, or a module's choice to drop the range openings is ignored.
	it("source choices come only from the kit, Self Found and Friends, in one sentence shape, with or without the range openings", function()
		local handBuilt = pcall(tk.BuildOptions, tk, m, {}, { { heading = "Hand Sources", place = "sources", rows = {
			{ kind = "choice", key = "hand", label = "Hand Sources", default = 1, values = { { value = 1, label = "Self Found", description = "Mine." } } } } } })
		local choices = tk:SourceChoices({ self = "Tracks only fish you see for yourself.", openings = false })
		local withOpenings = tk:SourceChoices({ self = "Tracks only recipes you see for yourself.", friends = true,
			solo = "Tracks only recipes this character sees.", public = "Also tracks recipes people link in chat." })
		assert(not handBuilt
			and #choices == 1 and choices[1].description == "Tracks only fish you see for yourself."
			and #withOpenings == 2 and withOpenings[1].value == 1 and withOpenings[1].description == "Short range. Tracks only recipes you see for yourself."
			and withOpenings[2].value == 2 and withOpenings[2].description == "Medium range. Also tracks what your party, guild and friends find.",
			"source choices come only from the kit, Self Found and Friends, in one sentence shape, with or without the range openings")
	end)
	it("a setting is named after the addon and saved under its key", function()
		assert(registered.record.variable == "Delta_record" and registered.record.varType == "boolean" and registered.mode.varType == "number",
			"a setting is named after the addon and saved under its key")
	end)
	it("a note joins its row's tooltip", function()
		assert(made.record.tooltip == "t\nWhy.", "a note joins its row's tooltip")
	end)
	-- Fails if a checkbox or a choice under a checkbox stops greying with it, or stops hearing it change; a choice ignored
	-- under and stayed live while its checkbox was off.
	for _, case in ipairs({ { what = "checkbox", child = "announce", parent = "record" }, { what = "choice", child = "kind", parent = "pick" } }) do
		it("a " .. case.what .. " under a checkbox is indented, greys with it and hears it change", function()
			local row, parent = made[case.child], registered[case.parent]
			assert(row.indented and #row.predicates == 1 and row.variables[1] == "Delta_" .. case.parent)
			parent:SetValue(false)
			local off = row.predicates[1]()
			parent:SetValue(true)
			assert(off == false and row.predicates[1]() == true)
		end)
	end
	it("a row with no under is not indented and never greys", function()
		assert(not made.record.indented and #made.record.predicates == 0 and #made.mode.predicates == 0)
	end)
	-- Fails if a row may name a parent below it, or one that is not a checkbox.
	it("under names a checkbox listed above the row", function()
		for _, parent in ipairs({ "later", "level" }) do
			local ok = pcall(tk.BuildOptions, tk, m, {}, { { heading = "Odd", place = "features", rows = {
				{ kind = "choice", key = "level", label = "Level", tooltip = "t", default = 1, values = { { value = 1, label = "A" }, { value = 2, label = "B" } } },
				{ kind = "checkbox", key = "odd" .. parent, label = "Odd", tooltip = "t", default = true, under = parent },
				{ kind = "checkbox", key = "later", label = "Later", tooltip = "t", default = true } } } })
			assert(not ok, "under " .. parent)
		end
	end)
	-- Fails if the key binding row is built by the Blizzard helper whose replaced functions taint Options search.
	it("a key binding row carries none of our functions", function()
		local helper, element, index = CreateKeybindingEntryInitializer, Settings.CreateElementInitializer, C_KeyBindings
		local template, data
		CreateKeybindingEntryInitializer = function() error("the helper taints search") end
		Settings.CreateElementInitializer = function(made_, given) template, data = made_, given return { keybinding = true } end
		C_KeyBindings = { GetBindingIndex = function() return 7 end }
		tk:BuildOptions(m, {}, { { heading = "Keybindings", place = "blizzard", rows = { { kind = "keybinding", binding = "CLICK X:LeftButton" } } } })
		CreateKeybindingEntryInitializer, Settings.CreateElementInitializer, C_KeyBindings = helper, element, index
		assert(template == "KeyBindingFrameBindingTemplate" and data.bindingIndex == 7 and data.search == true)
	end)
	-- Fails if a choice row stops mapping the slider's position to the module's saved value and back, or an
	-- unknown saved value (a removed option) no longer reads as the default.
	it("a choice row maps position to saved value both ways, and an unknown saved value reads as the default", function()
		optionsSaved.mode = 30
		local reads = registered.mode:GetValue()
		registered.mode:SetValue(1)
		local writes = optionsSaved.mode
		optionsSaved.mode = 99
		local unknown = registered.mode:GetValue()
		assert(reads == 3 and writes == 10 and unknown == 2 and made.mode.options.maximum == 3,
			"a choice row maps position to saved value both ways, and an unknown saved value reads as the default")
		optionsSaved.mode = nil
	end)
	it("a change reaches the row's onChange", function()
		built.mode:SetValue(3)
		assert(changed == 30, "a change reaches the row's onChange")
	end)

	-- Fails if the share's rows stay changeable while the player cannot chat, or give no reason: Blizzard greys a row it cannot
	-- change (a modify predicate) and gives the reason in its tooltip, in its own words, and asks again when chat changes.
	it("while chat is unavailable Share My Finds is unavailable with Blizzard's reason, the level row keeps its steps and says why, and both follow the change event", function()
		local Foxtrot
		local keptSocial, keptRed = C_SocialRestrictions, RED_FONT_COLOR
		local function Has(list, value)
			for _, item in ipairs(list) do if item == value then return true end end
		end
		RED_FONT_COLOR = { WrapTextInColorCode = function(_, text) return "<red>" .. text .. "</red>" end }
		RESTRICT_CHAT_MESSAGE_SUPPRESSED = "You can't send or receive messages while chat is disabled."
		ERR_PARENTAL_CONTROLS_CHAT_MUTED = "Chat is disabled due to parental controls"
		OPTION_TOOLTIP_DISABLE_CHAT_AGE_RESTRICTED_MINOR, OPTION_TOOLTIP_DISABLE_CHAT_AGE_RESTRICTED_UNVERIFIED = "Minors", "Verify your age"
		ERR_FEATURE_RESTRICTED_TRIAL = "No trials"
		local state = {}
		IsTrialAccount, IsVeteranTrialAccount = function() return state.trial == true end, function() return state.veteran == true end
		C_SocialRestrictions = { IsChatDisabled = function() return state.disabled == true end, IsMuted = function() return state.muted == true end,
			IsAgeVerificationRestricted = function() return state.age ~= nil end, IsAgeVerificationRestrictedMinor = function() return state.age == "minor" end }
		local mf = tk:RegisterModule("Foxtrot")
		buttons = {}
		local level = tk:SourceRows(mf, {}, { self = "Alone.", friends = "Friends too.", label = "Track Things" })
		Foxtrot = {}
		tk:BuildOptions(mf, Foxtrot, { { heading = "Foxtrot Sources", place = "sources", rows = { level } } })
		local slider = made.sourceLevel
		local function Text(row) return type(row.tooltip) == "function" and row.tooltip() or row.tooltip end
		local function Changeable(row)
			for _, predicate in ipairs(row.predicates) do if not predicate() then return false end end
			return true
		end
		assert(Changeable(slider) and not tostring(Text(slider)):find("chat is disabled", 1, true), "an open chat gave a reason")
		for _, case in ipairs({ { "disabled", { disabled = true }, RESTRICT_CHAT_MESSAGE_SUPPRESSED },
			{ "muted", { muted = true }, ERR_PARENTAL_CONTROLS_CHAT_MUTED }, { "age restricted minor", { age = "minor" }, "Minors" },
			{ "age restricted unverified", { age = "adult" }, "Verify your age" }, { "trial", { trial = true }, "No trials" },
			{ "veteran trial", { veteran = true }, "No trials" } }) do
			state = case[2]
			assert(Changeable(slider) and Text(slider):find("<red>" .. case[3] .. "</red>", 1, true), case[1] .. ": the level row was greyed or gave no reason")
		end
		state = {}
		assert(not Text(slider):find("<red>", 1, true), "an open chat left the reason")
		assert(Has(slider.frameEvents, "CHAT_DISABLED_CHANGED") and Has(slider.frameEvents, "CHAT_DISABLED_CHANGE_FAILED"),
			"the row does not follow the change event")
		-- A client without the minor call reads an age restriction as unverified, not as an error.
		C_SocialRestrictions.IsAgeVerificationRestrictedMinor, state = nil, { age = "adult" }
		assert(tk.ChatBlock() == "Verify your age", "a missing minor call was not guarded")
		C_SocialRestrictions, RED_FONT_COLOR = keptSocial, keptRed
		IsTrialAccount, IsVeteranTrialAccount, ERR_FEATURE_RESTRICTED_TRIAL = nil, nil, nil
	end)

	-- Fails if a command on the options page loses the note that explains it, or gets another row's note.
	local goRow
	it("a command's note joins its button's tooltip, and one without a note repeats nothing", function()
		buttons = {}
		local epsilon = toolkit:RegisterModule("Epsilon")
		toolkit:RegisterCommands(epsilon, "epsilon", {
			{ action = "go", description = "Go", note = "Goes somewhere.", run = function(text) epsilonText = text end },
			{ action = "stop", description = "Stop", run = function() end },
		})
		toolkit:FinishModule(epsilon)
		local tips = {}
		for _, row in ipairs(buttons) do
			if row.button then tips[row.button] = row.tooltip end
			if row.button == "/epsilon go" then goRow = row end
		end
		assert(tips["/epsilon go"] == "Go\nGoes somewhere." and tips["/epsilon stop"] == "Stop",
			"a command's note joins its button's tooltip, and one without a note repeats nothing")
	end)
	-- Fails if a module's page shows more of the kit's rows than its commands: a row for help, whose label is a slash
	-- command, a button for a development command, or a Links section from the TOC's addresses.
	it("a module's page gets its commands' rows, and no help row, development command or Links section", function()
		buttons = {}
		local metadata = C_AddOns.GetAddOnMetadata
		C_AddOns.GetAddOnMetadata = function(addon, field)
			return field == "X-Website" and "https://example.invalid" or field == "X-Curse-Project-ID" and "1" or metadata(addon, field)
		end
		-- A working build writes its stamp on the screen.
		local parent = UIParent
		UIParent = { CreateFontString = function() return { SetPoint = function() end, SetText = function() end } end }
		local zeta = toolkit:RegisterModule("Zeta")
		toolkit:RegisterCommands(zeta, "zeta", {
			{ action = "go", description = "Go", run = function() end },
			{ action = "probe", description = "Probe", troubleshooting = true, run = function() end },
		})
		toolkit:FinishModule(zeta)
		C_AddOns.GetAddOnMetadata, UIParent = metadata, parent
		local shown = {}
		for _, row in ipairs(buttons) do shown[row.header and ("[" .. row.header .. "]") or row.button or ""] = true end
		assert(shown["[Commands]"] and shown["/zeta go"], "the command's row is missing")
		assert(not shown["/zeta help"], "help has a row")
		assert(not shown["/zeta probe"], "a development command has a button")
		assert(not shown["[Links]"], "the page has a Links section")
	end)
	-- Fails if Run hands the command the clicked button, where typed words would go.
	it("Run runs the command as if typed with nothing after it", function()
		goRow.click({ IsObjectType = function() return true end }, "LeftButton", false)
		assert(epsilonText == "", "Run runs the command as if typed with nothing after it")
	end)
	it("help rows sit under the header text", function()
		chat = {}
		toolkit:Dispatch("alpha", "nonsense")
		assert(chat[2] ~= nil and chat[2]:sub(1, #"|TInterface\\Common\\spacer") == "|TInterface\\Common\\spacer",
			"help rows sit under the header text")
	end)

	-- Chat: one shape for the whole family. Fails if the mark or the shared word goes missing, the device
	-- color reaches beyond the name, or rows under a header carry their own mark.
	local MARK = "|TInterface\\WorldMap\\GEAR_64GREY:0|t"
	it("a voiced line is the mark, the shared word, the class-colored name, the noise and the report", function()
		local blue = toolkit:RegisterModule("Alpha", "MAGE")
		chat = {}
		toolkit:Say(blue, "whirs and rattles", "Intake complete!")
		-- The class color (0, 0, 1) with 25% of the line color (91, 217, 222): 23, 54, 247.
		assert(chat[1] == MARK .. " Boltgrip's |cff1736f7Alpha title|r whirs and rattles. Intake complete!",
			"a voiced line is the mark, the shared word, the class-colored name, the noise and the report")
	end)
	-- Fails if the line stops being the family's own teal.
	it("a line is printed in the family's color", function()
		assert(math.abs(chat.color[1] - 91 / 255) < 0.001 and math.abs(chat.color[2] - 217 / 255) < 0.001 and math.abs(chat.color[3] - 222 / 255) < 0.001,
			"a line is printed in the family's color")
	end)
	it("a block marks its header and aligns its rows under the header text", function()
		chat = {}
		LibStub("JigBoltgripToolkit-2.0"):PrintBlock("Header", { "one", "two" })
		local ALIGN = "|TInterface\\Common\\spacer:0|t "
		assert(chat[1] == MARK .. " Header" and chat[2] == ALIGN .. "one" and chat[3] == ALIGN .. "two",
			"a block marks its header and aligns its rows under the header text")
	end)
	it("a module without a class keeps the line color", function()
		chat = {}
		toolkit:Say({ title = "Plain" }, "hums", "Ready!")
		assert(chat[1] == MARK .. " Boltgrip's Plain hums. Ready!", "a module without a class keeps the line color")
	end)

	-- Working builds. Fails if a second call makes a second listener, or timings mix between modules.
	it("a working build shows Lua errors and listens once", function()
		local cvars, frames = {}, 0
		C_CVar = { GetCVar = function(name) return cvars[name] end, SetTempCVar = function(name, value) cvars[name] = value end }
		local realCreateFrame = CreateFrame
		CreateFrame = function()
			frames = frames + 1
			return { RegisterEvent = function() end, SetScript = function() end }
		end
		EventUtil = EventUtil or { ContinueOnAddOnLoaded = function() end }
		local core = LibStub("JigBoltgripToolkit-2.0")
		core:StartLog({ addon = "A", title = "A" }, {})
		core:StartLog({ addon = "B", title = "B" }, {})
		CreateFrame = realCreateFrame
		assert(cvars.scriptErrors == "1" and cvars.taintLog == "2" and frames == 1, "a working build shows Lua errors and listens once")
	end)
	it("timings are kept per module", function()
		local one, two = { addon = "One" }, { addon = "Two" }
		toolkit:TimeMs(one, "build", 4); toolkit:TimeMs(one, "build", 2); toolkit:TimeMs(two, "scan", 1)
		local lines = toolkit:TimingLines(one)
		assert(#lines == 1 and lines[1]:find("runs=2", 1, true) ~= nil
			and lines[1]:find("max_ms=4.0", 1, true) ~= nil and #toolkit:TimingLines(two) == 1,
			"timings are kept per module")
	end)

	-- Working-build log. Fails if lines go to another module's log, lose their order, or the cap drops the newest.
	local saved, module, freshSaved, fresh
	it("the log keeps the newest lines, in order, per module, never more than its cap", function()
		date = date or os.date
		GetBuildInfo = GetBuildInfo or function() return "1.60.1", "71091" end
		C_AddOns = C_AddOns or {}
		C_AddOns.GetAddOnMetadata = C_AddOns.GetAddOnMetadata or function() return "test" end
		UnitName = UnitName or function() return "Tester" end
		UnitLevel = UnitLevel or function() return 1 end
		UnitClass, UnitRace = function() return "Warrior", "WARRIOR", 1 end, function() return "Gnome", "Gnome", 7 end
		GetProfessions, GetProfessionInfo = function() end, function() end
		C_Map = C_Map or { GetBestMapForUnit = function() return 1429 end, GetMapInfo = function() return { name = "Elwynn Forest" } end }
		GetSubZoneText = GetSubZoneText or function() return "" end
		GetPhysicalScreenSize = GetPhysicalScreenSize or function() return 1280, 800 end
		GetLocale = GetLocale or function() return "enUS" end
		C_Map.GetPlayerMapPosition = C_Map.GetPlayerMapPosition or function() return nil end
		C_MapExplorationInfo = C_MapExplorationInfo or { GetExploredAreaIDsAtPosition = function() return nil end }
		saved = {}
		module = { addon = "Logger", title = "Logger" }
		local realCreateFrame = CreateFrame
		CreateFrame = function()
			local frame = { RegisterEvent = function() end, UnregisterAllEvents = function() end }
			frame.SetScript = function(self, _, fn) self.script = fn end
			return frame
		end
		toolkit:StartLog(module, saved)
		CreateFrame = realCreateFrame
		local core = LibStub("JigBoltgripToolkit-2.0")
		local cap, trim = tonumber(source:match("local LOG_LINES, LOG_TRIM = (%d+), %d+")), tonumber(source:match("local LOG_LINES, LOG_TRIM = %d+, (%d+)"))
		saved.devLog = {} -- without the session header, so the count is exact
		local most = 0
		for index = 1, cap + trim + 1 do
			core:Log(module, "line " .. index, true)
			most = math.max(most, #saved.devLog)
		end
		assert(#saved.devLog == cap
			and most == cap
			and saved.devLog[1] == "line " .. (trim + 2) and saved.devLog[cap] == "line " .. (cap + trim + 1),
			"the log keeps the newest lines, in order, per module, never more than its cap")
	end)
	-- Fails if a module that started a log is not logging, or its events don't reach it.
	local otherSaved, seen
	it("every module that starts a log is logging, and gets its own events", function()
		otherSaved, seen = {}, {}
		local other = { addon = "Other", title = "Other" }
		local realCreateFrame, listener = CreateFrame, nil
		CreateFrame = function()
			local frame = { UnregisterAllEvents = function() end }
			frame.RegisterEvent = function(self, event) if event == "LOOT_READY" then listener = self end end
			frame.SetScript = function(self, _, fn) self.script = fn end
			return frame
		end
		toolkit:StartLog(other, otherSaved, { LOOT_READY = function(slot) seen[#seen + 1] = slot end })
		CreateFrame = realCreateFrame
		listener.script(listener, "LOOT_READY", 7)
		assert(toolkit:IsLogging(other) and seen[1] == 7,
			"every module that starts a log is logging, and gets its own events")
	end)
	-- Fails if a log's own handler is left out of its frame's sum, so a slow frame line could not name the log's work.
	it("times a log's handlers toward their frame, by event", function()
		local other, counted = { addon = "Timed", title = "Timed" }, {}
		local realCreateFrame, realFrameWork, listener = CreateFrame, toolkit.FrameWork, nil
		CreateFrame = function()
			local frame = { UnregisterAllEvents = function() end }
			frame.RegisterEvent = function(self, event) if event == "LOOT_READY" then listener = self end end
			frame.SetScript = function(self, _, fn) self.script = fn end
			return frame
		end
		toolkit:StartLog(other, {}, { LOOT_READY = function() error("bag") end })
		CreateFrame = realCreateFrame
		toolkit.FrameWork = function(_, whose, name) if whose == other then counted[#counted + 1] = name end end
		local ok, problem = pcall(listener.script, listener, "LOOT_READY")
		toolkit.FrameWork = realFrameWork
		assert(ok, tostring(problem))
		assert(counted[1] == "log LOOT_READY" and #counted == 1, "the handler's time is counted once, by its event, even when it fails")
	end)
	-- Fails if a log an older build left off (watch = false in its saved table) stays off, or the unread flag is kept or written.
	it("a working build always logs, even after an older build turned it off", function()
		freshSaved = { watch = false }
		fresh = { addon = "Fresh", title = "Fresh" }
		toolkit:StartLog(fresh, freshSaved)
		toolkit:Trace(fresh, "offer sent")
		assert(freshSaved.watch == nil and toolkit:IsLogging(fresh) and freshSaved.devLog[#freshSaved.devLog]:find("offer sent", 1, true) ~= nil,
			"a working build always logs, even after an older build turned it off")
	end)
	-- Fails if a hand-edited or damaged log stops the working build at load: StartLog indexed a devLog that was not a
	-- table, and the first line written past the cap did arithmetic on a devLogRun that was not a number.
	for _, case in ipairs({
		{ what = "a log that is not a table", saved = { devLog = "damaged" } },
		{ what = "a full log whose run start is not a number", full = true, saved = { devLogRun = { "damaged" } } },
	}) do
		it("a working build loads with " .. case.what .. ", writing a fresh session", function()
			local cap = tonumber(source:match("local LOG_LINES, LOG_TRIM = (%d+), %d+"))
			if case.full then
				case.saved.devLog = {}
				for index = 1, cap do case.saved.devLog[index] = "line " .. index end
			end
			local damaged = { addon = "Damaged " .. case.what, title = "Damaged" }
			local ok, message = pcall(toolkit.StartLog, toolkit, damaged, case.saved)
			local lines, header = case.saved.devLog, false
			for _, line in ipairs(type(lines) == "table" and lines or {}) do
				header = header or line:find(" session client=", 1, true) ~= nil
			end
			assert(ok and toolkit:IsLogging(damaged) and type(lines) == "table" and #lines <= cap and header
				and tostring(lines[case.saved.devLogRun]):find(" session client=", 1, true) ~= nil,
				"a working build loads with " .. case.what .. ": " .. tostring(message))
		end)
	end

	-- Errors and blocks go once, to the module the stack names, not to every log, and not to whichever module's kit
	-- copy the game blamed (the Deck, 2026-11-27: AutoOmniadjustor blamed for kit code).
	local function Holds(t, text)
		for _, line in ipairs(t.devLog) do if line:find(text, 1, true) then return true end end
		return false
	end
	it("an error goes once, to the module whose own file is in its stack", function()
		LibStub("JigBoltgripToolkit-2.0"):OnLuaError("boom one", "Interface/AddOns/Other/Libs/JigBoltgripToolkit/JigBoltgripToolkit.lua:10: in x\n"
			.. "Interface/AddOns/Fresh/Core.lua:42: in y")
		assert(Holds(freshSaved, "lua error message=\"boom one\" owner=Fresh") and not Holds(otherSaved, "boom one") and not Holds(saved, "boom one"),
			"an error goes once, to the module whose own file is in its stack")
	end)
	it("an error through kit code only goes to the module whose copy ran it, tagged as the kit's", function()
		LibStub("JigBoltgripToolkit-2.0"):OnLuaError("boom two", "Interface/AddOns/Other/Libs/JigBoltgripToolkit/Work.lua:10: in x")
		assert(Holds(otherSaved, "message=\"boom two\" owner=kit copy=Other") and not Holds(freshSaved, "boom two"),
			"an error through kit code only goes to the module whose copy ran it, tagged as the kit's")
	end)
	-- Fails if an error in an update, one a frame, pushes everything else out of the log, or keeps a surname.
	it("a repeated error is one report and a count that doubles, and a name loses both its parts", function()
		local core, clock, name = LibStub("JigBoltgripToolkit-2.0"), GetTime, UnitName
		GetTime = function() return 7000 end
		UnitName = function() return "Corvus", "Nightfall" end
		for _ = 1, 40 do core:OnLuaError("loop broke", "Interface/AddOns/Fresh/Core.lua:9: in x") end
		local full, again = 0, 0
		for _, line in ipairs(freshSaved.devLog) do
			if line:find('lua error message="loop broke"', 1, true) then full = full + 1 end
			if line:find("lua error again count=", 1, true) then again = again + 1 end
		end
		local scrubbed = core.Scrub("Corvus Nightfall broke")
		GetTime, UnitName = clock, name
		assert(full == 1 and again == 5, ("full=%d again=%d"):format(full, again))
		assert(scrubbed == "me me broke", scrubbed)
	end)
	it("a block with no addon file in its stack goes to the module the game blamed", function()
		debugstack = function() return "" end
		LibStub("JigBoltgripToolkit-2.0"):OnBlocked("ADDON_ACTION_FORBIDDEN", "Fresh", "Thing()")
		assert(Holds(freshSaved, "call=Thing() owner=Fresh source=game") and not Holds(otherSaved, "Thing()"),
			"a block with no addon file in its stack goes to the module the game blamed")
	end)

	local function Lines(t, text)
		local n = 0
		for _, line in ipairs(t.devLog) do if line:find(text, 1, true) then n = n + 1 end end
		return n
	end
	-- Fails if every block of a burst is reported in full (the Deck, 2026-12-13: 453 blocks froze the game and pushed the
	-- log's earlier lines out), or if the next fault after a quiet spell is only counted.
	it("a burst of blocks gets one full report and a count that doubles", function()
		local core, now, scans = LibStub("JigBoltgripToolkit-2.0"), 5000, 0
		local clock, scan, full = GetTime, core.ScanTaint, core.fullBuild
		GetTime = function() return now end
		debugstack = function() return "" end
		core.fullBuild = true
		core.ScanTaint = function() scans = scans + 1; return {} end
		for _ = 1, 100 do
			now = now + 0.1
			core:OnBlocked("ADDON_ACTION_BLOCKED", "Fresh", "Burst()")
		end
		local fullLines, counted, last = Lines(freshSaved, "blocked event=ADDON_ACTION_BLOCKED addon=Fresh call=Burst()"),
			Lines(freshSaved, "blocked again"), Holds(freshSaved, "blocked again count=64 addon=Fresh call=Burst()")
		now = now + 60
		core:OnBlocked("ADDON_ACTION_BLOCKED", "Fresh", "Burst()")
		local after = Lines(freshSaved, "blocked event=ADDON_ACTION_BLOCKED addon=Fresh call=Burst()")
		GetTime, core.ScanTaint, core.fullBuild = clock, scan, full
		assert(fullLines == 1 and counted == 6 and last and after == 2 and scans == 2,
			("full=%d counted=%d last=%s after=%d scans=%d"):format(fullLines, counted, tostring(last), after, scans))
	end)

	-- Fails if a burst takes another module's fault for its own because the game blamed the same addon for both.
	it("a block inside another module's burst is filed by its own stack", function()
		local core, clock = LibStub("JigBoltgripToolkit-2.0"), GetTime
		GetTime = function() return 9000 end
		debugstack = function() return "Interface/AddOns/Fresh/Core.lua:1: in x" end
		core:OnBlocked("ADDON_ACTION_BLOCKED", "Fresh", "FreshFault()")
		debugstack = function() return "Interface/AddOns/Other/Core.lua:1: in x" end
		core:OnBlocked("ADDON_ACTION_BLOCKED", "Fresh", "OtherFault()")
		GetTime = clock
		debugstack = function() return "" end
		assert(Holds(otherSaved, "call=OtherFault() owner=Other") and not Holds(freshSaved, "OtherFault()"),
			"a block inside another module's burst is filed by its own stack")
	end)

	-- Fails if a stack the client hands back as a secret is read: 67 errors of the module's own in one fault (the Deck, 2026-12-13).
	it("a block or refused interface action with a secret stack is logged without reading it", function()
		local core = LibStub("JigBoltgripToolkit-2.0")
		local secret, was = newproxy(), issecretvalue -- stands in for a secret string
		issecretvalue = function(value) return value == secret end
		debugstack = function() return secret end
		local blocked, blockedError = pcall(core.OnBlocked, core, "ADDON_ACTION_BLOCKED", "Other", "Hidden()")
		local refused, refusedError = pcall(core.OnInterfaceBlocked, core, "refused text", secret)
		issecretvalue = was
		debugstack = function() return "" end
		assert(blocked and refused and Holds(otherSaved, "call=Hidden() owner=Other source=game") and Holds(otherSaved, "stack hidden by the game"),
			tostring(blockedError) .. " | " .. tostring(refusedError))
	end)

	-- Fails if a scan while nothing is wrong runs in a fight, misses a tainted binding, or walks the rest of the interface,
	-- which froze a frame and filled the log with other addons' own frames.
	it("a scan between fights names who wrote the gamepad's bindings, in a few lines, and none runs in a fight", function()
		local core = LibStub("JigBoltgripToolkit-2.0")
		local full, lockdown, secure, fighting = core.fullBuild, InCombatLockdown, issecurevariable, true
		InCombatLockdown = function() return fighting end
		core.fullBuild = true
		local active, row, owner = {}, { tooltipFunc = true }, {}
		for index = 1, 8 do active["PAD" .. index] = {} end
		owner[active], owner[row] = "Fresh", "Other"
		GamepadSharedUtility, SmartNavigation = { InputBindingManager = { activeBindings = active } }, { hookedButtons = { [row] = true } }
		issecurevariable = function(t) return owner[t] == nil, owner[t] end
		core:WatchTaint("in_a_fight")
		core.scanAfterFight = nil
		fighting = false
		core:WatchTaint("options_closed")
		GamepadSharedUtility, SmartNavigation = nil, nil
		core.fullBuild, InCombatLockdown, issecurevariable = full, lockdown, secure
		assert(not Holds(freshSaved, "in_a_fight") and Holds(freshSaved, "taint scan why=options_closed paths=8 capped=false")
			and Holds(freshSaved, "by=Fresh:8")
			and Lines(freshSaved, "taint scan path addon=Fresh times=1 path=GamepadSharedUtility.InputBindingManager.activeBindings.PAD") == 5
			and not Holds(freshSaved, "taint scan path addon=Other"),
			table.concat(freshSaved.devLog, "\n", #freshSaved.devLog - 8))
	end)

	-- Fails if the scan is never asked for: the options close or the input device changes and no line is written,
	-- or if a trackpad that flips the device over and over gets a scan each time.
	it("a working build scans as the options close, and once for a run of device changes", function()
		NewClient()
		local closed, frames, timers = nil, {}, {}
		local makeFrame, timer, cvar, lockdown = CreateFrame, C_Timer, C_CVar, InCombatLockdown
		CreateFrame = function()
			local frame = makeFrame()
			frame.events = {}
			frame.SetScript = function(self, _, fn) self.script = fn end
			frame.RegisterEvent = function(self, event) self.events[event] = true end
			frames[#frames + 1] = frame
			return frame
		end
		EventRegistry = { RegisterCallback = function(_, event, fn) if event == "SettingsPanel.OnHide" then closed = fn end end }
		C_CVar = C_CVar or { GetCVar = function() end, SetTempCVar = function() end }
		InCombatLockdown = function() return false end
		Load(CURRENT)
		local kit, scanSaved = LoadWork("Alpha"), {}
		kit:StartLog(kit:RegisterModule("Alpha"), scanSaved, {})
		C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
		if closed then closed() end
		for _, frame in ipairs(frames) do
			if frame.events.GAME_PAD_ACTIVE_CHANGED then
				for flip = 1, 6 do frame.script(frame, "GAME_PAD_ACTIVE_CHANGED", flip % 2 == 0) end
			end
		end
		for _, fn in ipairs(timers) do fn() end
		CreateFrame, C_Timer, C_CVar, InCombatLockdown = makeFrame, timer, cvar, lockdown
		assert(Lines(scanSaved, "taint scan why=options_closed") == 1 and Lines(scanSaved, "taint scan why=device_changed") == 1,
			table.concat(scanSaved.devLog, "\n"))
	end)

	-- A full build on a client of its own, with what it made: fire(event, ...) reaches its listener.
	local function FullBuild(body)
		NewClient()
		local kept = { CreateFrame = CreateFrame, C_Timer = C_Timer, C_CVar = C_CVar, InCombatLockdown = InCombatLockdown,
			hooksecurefunc = hooksecurefunc, GetTime = GetTime, debugstack = debugstack }
		local frames, makeFrame, client = {}, CreateFrame, { saved = {}, now = 500 }
		CreateFrame = function()
			local frame = makeFrame()
			frame.events = {}
			frame.SetScript = function(self, _, fn) self.script = fn end
			frame.RegisterEvent = function(self, event) self.events[event] = true end
			frame.Show = function(self) self.shown = true end
			frame.Hide = function(self) self.shown = false end
			frames[#frames + 1] = frame
			return frame
		end
		C_CVar = C_CVar or { GetCVar = function() end, SetTempCVar = function() end }
		C_Timer = { After = function(_, fn) fn() end }
		InCombatLockdown = function() return client.fighting end
		GetTime = function() return client.now end
		debugstack = function(_, _, bottom) client.bottom = bottom return client.stack or "" end
		hooksecurefunc = function(name, fn)
			if type(name) ~= "string" then return end
			local was = _G[name]
			_G[name] = function(...) was(...) fn(...) end
		end
		DisplayInterfaceActionBlockedMessage, INTERFACE_ACTION_BLOCKED = function() end, "refused"
		local ok, problem = xpcall(function()
			Load(CURRENT)
			local kit = LoadWork("Alpha")
			kit:StartLog(kit:RegisterModule("Alpha"), client.saved, {})
			client.core = LibStub("JigBoltgripToolkit-2.0")
			client.fire = function(event, ...)
				for _, frame in ipairs(frames) do
					if frame.events[event] and frame.script then frame.script(frame, event, ...) end
				end
			end
			body(client)
		end, debug.traceback)
		for _, name in ipairs({ "CreateFrame", "C_Timer", "C_CVar", "InCombatLockdown", "hooksecurefunc", "GetTime", "debugstack" }) do
			_G[name] = kept[name]
		end
		DisplayInterfaceActionBlockedMessage, INTERFACE_ACTION_BLOCKED = nil, nil
		assert(ok, tostring(problem) .. "\n" .. table.concat(client.saved.devLog or {}, "\n"))
	end

	setfenv(FullBuild, G)

	-- Fails if a refusal after the session's first goes unlogged, a run of them fills the log, or the bindings are not
	-- looked at after one, or are looked at in the fight and not as it ends.
	it("each burst of refused interface actions is logged, and the bindings are looked at once the fight ends", function()
		FullBuild(function(client)
			client.fighting = true
			for _ = 1, 20 do DisplayInterfaceActionBlockedMessage() end
			assert(Lines(client.saved, "interface blocked text=refused") == 1 and Lines(client.saved, "interface blocked again") == 4, "one burst")
			assert(Lines(client.saved, "taint scan") == 0, "no scan in the fight")
			client.fighting = false
			client.fire("PLAYER_REGEN_ENABLED")
			client.fire("PLAYER_REGEN_ENABLED")
			assert(Lines(client.saved, "taint scan why=interface_blocked") == 1, "one scan as the fight ends")
			client.now = client.now + 60
			client.stack = "[Interface/AddOns/Blizzard_Game/Mainline/EventImplementation.lua]:377: in function 'HandleActionBlocked'"
			DisplayInterfaceActionBlockedMessage()
			client.core:OnInterfaceBlocked("refused", "") -- an older copy's hook on the chat line
			assert(Lines(client.saved, "interface blocked") == 5, "a blocked call's own message, or its chat line, is not a refusal")
			client.stack = "[Interface/AddOns/Blizzard_GamepadSmartNavigation/SecureHelper.lua]:77: in function 'x'"
			DisplayInterfaceActionBlockedMessage()
			assert(Lines(client.saved, "interface blocked text=refused") == 2 and Lines(client.saved, "taint scan why=interface_blocked") == 2,
				"a later burst is its own")
		end)
	end)

	-- Fails if a refusal with no toolkit addon on its stack leaves out the addon that is there, names a Blizzard folder
	-- instead, or keeps only the top of the stack, where the addon that set it off is seldom found.
	it("a refusal names the first other addon on its stack, and keeps the stack's bottom", function()
		FullBuild(function(client)
			client.stack = "[Interface/AddOns/Blizzard_GamepadSmartNavigation/SecureHelper.lua]:19: in function 'x'\n"
				.. "[Interface/AddOns/Blizzard_GamepadSmartNavigation/SmartNavigation.lua]:262: in function 'y'\n"
				.. "[Interface/AddOns/Overlay/Loot.lua]:33: in function 'func'\n"
				.. "[Interface/AddOns/Later/Core.lua]:1: in function 'z'"
			DisplayInterfaceActionBlockedMessage()
			assert(Holds(client.saved, "interface blocked text=refused owner=unknown blamed=- stack_addon=Overlay"),
				table.concat(client.saved.devLog, "\n"))
			assert(client.bottom and client.bottom > 0, "the stack's bottom is kept")
			client.now = client.now + 60
			client.stack = "[Interface/AddOns/Blizzard_GamepadSmartNavigation/SecureHelper.lua]:19: in function 'x'"
			DisplayInterfaceActionBlockedMessage()
			assert(Holds(client.saved, "interface blocked text=refused owner=unknown blamed=- stack_addon=-"), "Blizzard alone names no addon")
			client.now = client.now + 60
			client.stack = "[Interface/AddOns/Overlay/Loot.lua]:33: in function 'func'\n[Interface/AddOns/Alpha/Core.lua]:5: in function 'w'"
			DisplayInterfaceActionBlockedMessage()
			assert(Holds(client.saved, "interface blocked text=refused owner=Alpha"), "ours on the stack is the owner")
		end)
	end)

	-- Fails if a slow window leaves no line saying whose time it was, a quiet one fills the log, or the watch runs on.
	it("an NPC window's first seconds are watched: long frames with their addons, then one line of the whole", function()
		FullBuild(function(client)
			local addons, enum, profiler = 2, Enum, C_AddOnProfiler
			Enum = { PlayerInteractionType = { Trainer = 7, Merchant = 5 }, AddOnProfilerMetric = { LastTime = 3 } }
			C_AddOnProfiler = { IsEnabled = function() return true end, GetOverallMetric = function() return addons end,
				GetApplicationMetric = function() return 120 end,
				GetTopKAddOnsForMetric = function() return { { addOnName = "Alpha", metricValue = 90 }, { addOnName = "Beta", metricValue = 4 } } end }
			local before = client.core.windowFrame
			client.fire("TRAINER_SHOW")
			client.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 7) -- both for the one window
			local frame = client.core.windowFrame
			local during = frame.shown
			frame.script(frame, 0.9) -- still in the opening frame: the length of the one before it
			client.now = client.now + 0.02
			frame.script(frame, 0.02)
			addons = 94
			frame.script(frame, 0.12)
			addons = 31
			frame.script(frame, 0.06)
			addons = 2
			for _ = 1, 6 do frame.script(frame, 0.06) end
			for _ = 1, 200 do
				if frame.shown then frame.script(frame, 0.02) end
			end
			-- Opened after the frame's own updates ran: the first call is the next frame's, and gives the opening one.
			client.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 5)
			client.now = client.now + 0.4
			frame.script(frame, 0.4)
			client.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 7) -- ends that watch
			Enum, C_AddOnProfiler = enum, profiler
			assert(Holds(client.saved, "long frame window=Merchant after_s=0.4 frame_ms=400.0"), "the frame that opened the window")
			client.core.windowWatch = nil
			frame:Hide()
			assert(not before and during and not frame.shown, "the frame runs only while a window is watched")
			assert(Lines(client.saved, "long frame window=Trainer") == 5
				and Holds(client.saved, "long frame window=Trainer after_s=0.1 frame_ms=120.0 game_ms=120.0 addons_ms=94.0 top=Alpha:90.0,Beta:4.0"),
				"the long frame, with the addons' part of it")
			assert(Lines(client.saved, "window frames window=Trainer") == 1 and Holds(client.saved, " long=8 worst_ms=120.0 addons_ms="), "the whole")
		end)
	end)

	-- Fails if either file holds a packager token, even in a comment: the packager turns "--@debug@" into the
	-- start of a block comment, so everything after it would vanish from release builds.
	for _, path in ipairs({ LIBRARY, WORK, SHARE }) do
		it(path .. " holds no packager tokens", function()
			local file = assert(io.open(path))
			local text = file:read("*a")
			file:close()
			assert(not text:find("%-%-@[%a%-]+@"), path .. " holds no packager tokens")
		end)
	end

	-- Fails if a save from a newer build is rewritten: lowering its schema number makes the next upgrade run
	-- the migration steps again on migrated data (found in Tackletron and Buffulator).
	it("a save from a newer build is left unchanged, and the module runs on an empty copy", function()
		local newerSave = { schema = 9, kept = true }
		_G.NewerDB = newerSave
		local steps = {}
		local db = toolkit:LoadSaved({ title = "Newer" }, "NewerDB", { schema = 3, defaults = { shown = true },
			migrations = { [2] = function() steps[#steps + 1] = 2 end, [3] = function() steps[#steps + 1] = 3 end } })
		assert(_G.NewerDB == newerSave and newerSave.schema == 9 and newerSave.kept and #steps == 0
			and db ~= newerSave and db.shown and db.schema == 3,
			"a save from a newer build is left unchanged, and the module runs on an empty copy")
		_G.OlderDB = { schema = 1 }
		toolkit:LoadSaved({ title = "Older" }, "OlderDB", { schema = 3, migrations = {
			[2] = function() steps[#steps + 1] = 2 end, [3] = function() steps[#steps + 1] = 3 end } })
		assert(_G.OlderDB.schema == 3 and #steps == 2, "an older save runs each later step in order")
	end)

	-- Fails if a per-character table is migrated only when the account's own schema moves: the first character to log
	-- in raised the account's number and every other character's table was read as current.
	it("a character table runs the steps above its own schema number", function()
		local steps = {}
		_G.CharRunDB, _G.CharRunChar = { schema = 2 }, { schema = 1, keep = true }
		local _, characterDb = toolkit:LoadSaved({ title = "Char" }, "CharRunDB", { schema = 2, character = "CharRunChar",
			migrations = {}, characterMigrations = { [2] = function(character) steps[#steps + 1] = character.keep end } })
		assert(#steps == 1 and steps[1] and characterDb.schema == 2, "the character table ran its own step 2")
	end)

	-- Fails if an unnumbered character table takes its number from the account's: a later character's table skipped its
	-- steps once the first login had raised the account, and an old account made the table run steps it was never owed.
	it("an unnumbered character table is current and runs no step, whatever the account's number is", function()
		local steps = {}
		local spec = { schema = 3, character = "CharFloorChar", migrations = {},
			characterMigrations = { [2] = function() steps[#steps + 1] = 2 end, [3] = function() steps[#steps + 1] = 3 end } }
		_G.CharFloorDB, _G.CharFloorChar = { schema = 1 }, {}
		local _, characterDb = toolkit:LoadSaved({ title = "Floor" }, "CharFloorDB", spec)
		assert(#steps == 0 and characterDb.schema == 3, "an old account does not give an unnumbered character table steps")
		_G.CharFloorDB, _G.CharFloorChar = { schema = 3 }, {}
		_, characterDb = toolkit:LoadSaved({ title = "Floor" }, "CharFloorDB", spec)
		assert(#steps == 0 and characterDb.schema == 3, "a current account does not change that")
	end)

	-- A release's log after LoadSaved and StartLog for the module, with what the player was told.
	local function LoadAndLog(tell, spec)
		chat = {}
		toolkit:LoadSaved(tell, "TellDB", spec)
		local told = table.concat(chat, " | ")
		local realMetadata = C_AddOns.GetAddOnMetadata
		C_AddOns.GetAddOnMetadata = function(_, field) return field == "X-Toolkit-Build" and "tester" or nil end
		local log = {}
		toolkit:StartLog(tell, log)
		C_AddOns.GetAddOnMetadata = realMetadata
		return told, log.devLog[#log.devLog]
	end
	setfenv(LoadAndLog, G)

	-- Fails if a newer build's save is touched or shared, or the player and the log are not told it was held.
	it("a newer build's save is left unchanged and held, and the log says why", function()
		_G.TellDB = { schema = 9 }
		local tell = { addon = "Tell", title = "Tell" }
		local told, last = LoadAndLog(tell, { schema = 2 })
		local schema = _G.TellDB.schema
		_G.TellDB = nil
		assert(schema == 9 and tell.savedHeld == "newer" and told:find("Saved data is from a newer version of Tell; it was left unchanged.", 1, true),
			"the player was told: " .. told)
		assert(tell.release and last:find("saved held reason=newer sharing=false", 1, true), "the release's log ends: " .. tostring(last))
	end)

	-- Fails if a saved variable that is not a table is left as it is (the module then ran on an empty copy every session and
	-- did not share), loses the old value, keeps a value it cannot bound, runs a step on the fresh table (a legacy reading of
	-- 1 would run step 2 without the current stamp), or tells the player again once it is a table. The account, the
	-- character table and both are each repaired and named.
	for _, case in ipairs({
		{ value = "damaged", kept = "damaged" },
		{ value = ("x"):rep(70000), kept = ("x"):rep(65536) },
		{ value = 7, kept = 7 },
		{ value = false, kept = false },
		{ character = "damaged", kept = "damaged", which = "character" },
		{ value = "damaged", character = 7, kept = "damaged", which = "account,character" },
	}) do
		local what = case.which or type(case.value) .. " " .. #tostring(case.value)
		it(("a saved variable that is %s is set aside and started again, told once"):format(what), function()
			_G.TellDB, _G.TellChar = case.value, case.character or { schema = 2 }
			if case.value == nil then _G.TellDB = { schema = 2 } end
			local steps = 0
			local function Step() steps = steps + 1 end
			local spec = { schema = 2, defaults = { shown = true }, character = "TellChar", characterDefaults = { mine = true },
				legacy = function() return 1 end, migrations = { [2] = Step }, characterMigrations = { [2] = Step } }
			local tell = { addon = "Tell", title = "Tell" }
			local told, last = LoadAndLog(tell, spec)
			local account, character = _G.TellDB, _G.TellChar
			chat = {}
			toolkit:LoadSaved({ addon = "Tell", title = "Tell" }, "TellDB", spec)
			local again = #chat
			_G.TellDB, _G.TellChar = nil, nil
			local repaired = case.value ~= nil and account or character
			assert(type(repaired) == "table" and repaired.setAside == case.kept and repaired.schema == 2 and steps == 0
				and account.shown == true and character.mine == true and tell.saved == account and tell.characterSaved == character
				and tell.savedHeld == nil, "the repaired save, after " .. steps .. " steps")
			assert(case.character == nil or character.setAside == case.character, "the character table kept its value")
			assert(told:find("Saved data for Tell could not be read; it was set aside and started again.", 1, true) and again == 0,
				"the player was told: " .. told .. ", then " .. again .. " lines")
			assert(last:find("saved repaired which=" .. (case.which or "account") .. "$"), "the release's log ends: " .. tostring(last))
		end)
	end

	-- Fails if an older character table beside a repaired or missing account is left without its own steps: an account step
	-- reaches only the character that logs in when the account runs it, so a character's setup lives in its own steps, and
	-- a repaired account, like a missing one, runs none.
	for _, account in ipairs({ "x", false }) do
		it(("an older character table beside a %s account runs its own steps and no account step"):format(account and "repaired" or "missing"), function()
			_G.StepDB, _G.StepChar = account or nil, { schema = 1 }
			local spec = { schema = 2, character = "StepChar",
				migrations = { [1] = function(_, character) character.bag = {} end, [2] = function(_, character) character.bag = {} end },
				characterMigrations = { [2] = function(character) character.pouch = {} end } }
			local ok, failure = pcall(toolkit.LoadSaved, toolkit, { addon = "Step", title = "Step" }, "StepDB", spec)
			local character = _G.StepChar
			_G.StepDB, _G.StepChar = nil, nil
			assert(ok, "the load stopped: " .. tostring(failure))
			assert(character.schema == 2 and character.pouch and character.bag == nil, "the character table after the load")
		end)
	end

	-- Fails if a character save that is not a table is repaired beside a newer account save: the two would pair data of two
	-- builds. The newer rule holds both, untouched.
	for _, case in ipairs({ { account = { schema = 9 }, character = "damaged" }, { account = "damaged", character = { schema = 9 } } }) do
		it(("a newer save beside one that is not a table holds both and touches neither (%s newer)"):format(
			type(case.account) == "table" and "account" or "character"), function()
			_G.TellDB, _G.TellChar = case.account, case.character
			local tell = { addon = "Tell", title = "Tell" }
			local told = LoadAndLog(tell, { schema = 2, character = "TellChar" })
			local account, character = _G.TellDB, _G.TellChar
			_G.TellDB, _G.TellChar = nil, nil
			assert(account == case.account and character == case.character and tell.savedHeld == "newer" and tell.savedRepaired == nil
				and told:find("from a newer version", 1, true) and not told:find("could not be read", 1, true), "held: " .. told)
			assert((case.account.schema or case.character.schema) == 9 and (case.account.setAside or case.character.setAside) == nil,
				"the newer save is untouched")
		end)
	end

	-- Fails if a module's own line for a held or repaired save is not said in its voice, is said for the other cause, or if a
	-- string, the form released kits take, or a voiced line that fails Say's check stops the load instead of giving a plain
	-- line; for a damaged save that came after the saved variable was replaced. Any other value gives the kit's own line.
	local broken = { noise = "" }
	for _, case in ipairs({
		{ what = "a newer build's", value = { schema = 9 }, said = "whirs. Newer.", voiced = true },
		{ what = "a damaged", value = "damaged", said = "clanks. Unreadable.", voiced = true },
		{ what = "a newer build's", value = { schema = 9 }, said = "Newer, plain.", newer = "Newer, plain.", unreadable = "Unreadable, plain." },
		{ what = "a damaged", value = "damaged", said = "Unreadable, plain.", newer = "Newer, plain.", unreadable = "Unreadable, plain." },
		{ what = "a newer build's", value = { schema = 9 }, said = "from a newer version of Tell", newer = 5, unreadable = 5 },
		{ what = "a damaged", value = "damaged", said = "Saved data for Tell could not be read", newer = 5, unreadable = 5 },
		{ what = "a newer build's", value = { schema = 9 }, said = "from a newer version of Tell", newer = broken, unreadable = broken, failed = true },
		{ what = "a damaged", value = "damaged", said = "Saved data for Tell could not be read", newer = broken, unreadable = broken, failed = true },
	}) do
		local shape = case.voiced and "voiced" or case.failed and "broken voiced" or type(case.newer)
		it(("a module's %s line is told for %s save"):format(shape, case.what), function()
			_G.TellDB = case.value
			local newer, unreadable = case.newer, case.unreadable
			if case.voiced then newer, unreadable = { noise = "whirs", report = "Newer." }, { noise = "clanks", report = "Unreadable." } end
			local tell = { addon = "Tell", title = "Tell" }
			local ok, told, last = pcall(LoadAndLog, tell, { schema = 2, defaults = { shown = true }, newer = newer, unreadable = unreadable })
			local after = _G.TellDB
			_G.TellDB = nil
			assert(ok, "the load stopped: " .. tostring(told))
			assert(#chat == 1 and (told:find("Boltgrip's", 1, true) ~= nil) == (case.voiced == true) and told:find(case.said, 1, true),
				"the player was told: " .. told)
			assert(case.value ~= "damaged" or (after.shown == true and after.setAside == "damaged"), "the repaired save is whole")
			assert(last:find(case.value == "damaged" and "saved repaired" or "saved held", 1, true), "the log's saved line: " .. last)
		end)
	end

	-- Fails if a fault in the kit's own saying is blamed on the module's line and hidden: only a line without a noise and a
	-- report falls back, so a whole line whose saying fails still raises.
	it("a whole voiced line whose saying fails raises", function()
		local realSay = toolkit.Say
		toolkit.Say = function() error("kit fault") end
		_G.TellDB = "damaged"
		local ok, failure = pcall(toolkit.LoadSaved, toolkit, { addon = "Tell", title = "Tell" }, "TellDB",
			{ schema = 2, unreadable = { noise = "clanks", report = "Unreadable." } })
		toolkit.Say, _G.TellDB = realSay, nil
		assert(not ok and tostring(failure):find("kit fault", 1, true), "the load went on: " .. tostring(failure))
	end)

	-- Fails if the player is told before the module's tables exist (a held save's empty copies, a repair's stamped table).
	it("a save's line is said once its tables exist", function()
		local realPrint, toldWith = toolkit.Print, {}
		for _, case in ipairs({ { value = { schema = 9 }, cause = "newer" }, { value = "damaged", cause = "unreadable" } }) do
			local tell = { addon = "Tell", title = "Tell" }
			_G.TellDB = case.value
			toolkit.Print = function(self, text)
				local db = tell.saved
				-- A held save's copies are whole; a repaired table is in place and stamped, before any step or default.
				toldWith[case.cause] = db ~= nil and db.schema == 2
					and (case.cause == "newer" and db.shown == true or _G.TellDB == db and db.setAside == "damaged")
				return realPrint(self, text)
			end
			toolkit:LoadSaved(tell, "TellDB", { schema = 2, defaults = { shown = true } })
			toolkit.Print = realPrint
		end
		_G.TellDB = nil
		assert(toldWith.newer and toldWith.unreadable, "told before the tables existed: newer " .. tostring(toldWith.newer) .. ", unreadable "
			.. tostring(toldWith.unreadable))
	end)

	-- Fails if a step that fails after a repair leaves the player untold: the next login finds a table and says nothing.
	it("a repair is told before any step runs", function()
		chat = {}
		_G.StepDB, _G.StepChar = "damaged", { schema = 1 }
		local ok = pcall(toolkit.LoadSaved, toolkit, { addon = "Step", title = "Step" }, "StepDB", { schema = 2, character = "StepChar",
			characterMigrations = { [2] = function() error("step failed") end } })
		_G.StepDB, _G.StepChar = nil, nil
		assert(not ok and #chat == 1 and chat[1]:find("could not be read", 1, true), "the player was told: " .. table.concat(chat, " | "))
	end)

	-- Fails if a newer character save is rewritten while the account save is older (stamp, defaults and an account step
	-- given a stand-in character table), or the reverse.
	it("when either save is newer, neither is written in that load", function()
		local steps = {}
		local spec = { schema = 3, character = "BothChar", defaults = { shown = true }, characterDefaults = { mine = true },
			migrations = { [3] = function(_, character) steps[#steps + 1] = character end } }
		local account, character = { schema = 2 }, { schema = 9, kept = true }
		_G.BothDB, _G.BothChar = account, character
		local db, characterDb = toolkit:LoadSaved({ title = "Both" }, "BothDB", spec)
		assert(_G.BothDB == account and account.schema == 2 and account.shown == nil and #steps == 0
			and _G.BothChar == character and character.schema == 9 and character.mine == nil
			and db ~= account and characterDb ~= character and db.shown and characterDb.mine, "a newer character save leaves both alone")
		account, character = { schema = 9 }, { schema = 2 }
		_G.BothDB, _G.BothChar = account, character
		toolkit:LoadSaved({ title = "Both" }, "BothDB", spec)
		assert(account.schema == 9 and character.schema == 2 and character.mine == nil, "a newer account save leaves both alone")
	end)

	-- Fails if a key added to a nested defaults table never reaches a save that already has the table, or if a
	-- player's shorter list is topped up from the defaults.
	it("nested defaults are filled key by key and lists are left as saved", function()
		_G.NestDB = { schema = 1, colors = { red = 1 }, list = { "a" } }
		local db = toolkit:LoadSaved({ title = "Nest" }, "NestDB", { schema = 1,
			defaults = { colors = { red = 0, blue = 2 }, list = { "a", "b" } } })
		assert(db.colors.red == 1 and db.colors.blue == 2 and #db.list == 1, "nested keys fill and a list stays")
	end)

	-- Fails if a frame's event count rides on a hook a module's own SetScript("OnEvent") can drop (found in
	-- Tackletron: WatchEvents before SetScript logged no EVENT lines).
	it("an event frame counts its events in its own dispatcher", function()
		local realCreateFrame, realTimer, realClock, realTime = CreateFrame, C_Timer, debugprofilestop, GetTime
		local flush
		debugprofilestop, GetTime = os.clock, os.clock -- the dispatcher times its handler in a working build
		C_Timer = { After = function(_, fn) flush = fn end }
		CreateFrame = function()
			local frame = { RegisterEvent = function() end }
			frame.SetScript = function(self, _, fn) self.script = fn end
			return frame
		end
		local got
		local frame = toolkit:EventFrame(fresh, { PLAYER_LOGIN = function(arg) got = arg end })
		CreateFrame = realCreateFrame
		frame.script(frame, "PLAYER_LOGIN", 5)
		C_Timer, debugprofilestop, GetTime = realTimer, realClock, realTime
		flush()
		assert(got == 5 and freshSaved.devLog[#freshSaved.devLog]:find("events names=PLAYER_LOGIN:1", 1, true),
			"an event frame counts its events in its own dispatcher")
	end)

	-- Fails if a flush writes a line per event name, or drops a name or its count.
	it("a flush writes every event's count on one line", function()
		local realCreateFrame, realTimer, realClock, realTime = CreateFrame, C_Timer, debugprofilestop, GetTime
		local flush, delay
		debugprofilestop, GetTime = os.clock, os.clock
		C_Timer = { After = function(seconds, fn) flush, delay = fn, seconds end }
		CreateFrame = function()
			local frame = { RegisterEvent = function() end }
			frame.SetScript = function(self, _, fn) self.script = fn end
			return frame
		end
		local frame = toolkit:EventFrame(fresh, { PLAYER_LOGIN = function() end, BAG_UPDATE = function() end })
		CreateFrame = realCreateFrame
		frame.script(frame, "PLAYER_LOGIN")
		frame.script(frame, "BAG_UPDATE")
		frame.script(frame, "PLAYER_LOGIN")
		C_Timer, debugprofilestop, GetTime = realTimer, realClock, realTime
		local before = #freshSaved.devLog
		flush()
		local written = #freshSaved.devLog - before
		assert(written == 1 and freshSaved.devLog[#freshSaved.devLog]:find("events names=BAG_UPDATE:1,PLAYER_LOGIN:2$"),
			"one flush wrote " .. written .. " lines, the last " .. tostring(freshSaved.devLog[#freshSaved.devLog]))
		assert(delay == 10, "event counts flush every " .. tostring(delay) .. " seconds")
	end)

	-- Fails if counts still waiting for their timer at logout are lost.
	it("logout writes the event counts still waiting", function()
		local realCreateFrame, realTimer, realClock, realTime = CreateFrame, C_Timer, debugprofilestop, GetTime
		debugprofilestop, GetTime = os.clock, os.clock
		C_Timer = { After = function() end }
		CreateFrame = function()
			local frame = { RegisterEvent = function() end }
			frame.SetScript = function(self, _, fn) self.script = fn end
			return frame
		end
		local frame = toolkit:EventFrame(fresh, { BAG_UPDATE = function() end })
		CreateFrame = realCreateFrame
		frame.script(frame, "BAG_UPDATE")
		C_Timer, debugprofilestop, GetTime = realTimer, realClock, realTime
		toolkit:FlushEvents(fresh)
		local found = false
		for _, line in ipairs(freshSaved.devLog) do
			if line:find("events names=BAG_UPDATE:1$") then found = true end
		end
		assert(found, "the waiting counts were not written")
		local before = #freshSaved.devLog
		toolkit:FlushEvents(fresh)
		assert(#freshSaved.devLog == before, "a flush with nothing counted wrote a line")
	end)

	-- The shared hold, on a client of its own: `own` is the player's saved values, `temp` the temporary ones. Removing a
	-- temporary value raises nothing, as in game, and the client refuses a secure change in a fight.
	local function SharedHold(body)
		NewClient()
		local kept = { CreateFrame = CreateFrame, C_Timer = C_Timer, C_CVar = C_CVar, InCombatLockdown = InCombatLockdown, InputUtil = InputUtil }
		local client = { own = { Interact = "0", Range = "10", Plates = "0" }, temp = {}, refused = 0, saved = { Alpha = {}, Beta = {} } }
		local frames, makeFrame = {}, CreateFrame
		CreateFrame = function()
			local frame = makeFrame()
			frame.events = {}
			frame.SetScript = function(self, _, fn) self.script = fn end
			frame.RegisterEvent = function(self, event) self.events[event] = true end
			frame.UnregisterEvent = function(self, event) self.events[event] = nil end
			frames[#frames + 1] = frame
			return frame
		end
		C_Timer = { After = function(_, fn) fn() end }
		InCombatLockdown = function() return client.fighting == true end
		InputUtil = { IsGamepadUIEnabled = function() return client.pad == true end }
		client.fire = function(event, ...)
			for _, frame in ipairs(frames) do
				if frame.events[event] and frame.script then frame.script(frame, event, ...) end
			end
		end
		local function Allowed(name)
			if client.fighting and name ~= "Plates" then client.refused = client.refused + 1 return false end
			return true
		end
		C_CVar = { GetCVar = function(name) return client.temp[name] or client.own[name] end,
			GetCVarInfo = function(name) return client.temp[name] or client.own[name], "0", false, false, false, name ~= "Plates", false end,
			SetTempCVar = function(name, value)
				if Allowed(name) then client.temp[name] = value client.fire("CVAR_UPDATE", name:lower(), value) end
			end,
			RemoveTempCVar = function(name) if Allowed(name) then client.temp[name] = nil end end }
		-- A reload: new Lua state, the saved tables and the client's temporary values stay.
		client.start = function(reloading)
			frames = {}
			LibStub = nil
			dofile(LIBSTUB)
			Load(CURRENT)
			client.kit = LoadWork("Alpha")
			client.alpha, client.beta = client.kit:RegisterModule("Alpha"), LoadWork("Beta"):RegisterModule("Beta")
			client.alpha.saved, client.beta.saved = client.saved.Alpha, client.saved.Beta
			client.fire("PLAYER_ENTERING_WORLD", not reloading, reloading)
		end
		local ok, problem = xpcall(function() client.start(false) body(client) end, debug.traceback)
		for _, name in ipairs({ "CreateFrame", "C_Timer", "C_CVar", "InCombatLockdown", "InputUtil" }) do _G[name] = kept[name] end
		assert(ok, problem)
	end
	setfenv(SharedHold, G)

	-- Fails if one addon's release takes a value another still wants: unequipping a pole turned off the Interact Key that
	-- another addon's checked option asked for.
	it("a temporary CVar two addons want goes with the last of them", function()
		SharedHold(function(client)
			local kit = client.kit
			assert(kit:HoldCVar(client.alpha, "Interact", 2) == 0, "the value before was not given")
			assert(kit:HoldCVar(client.beta, "Interact", 3) == 2 and client.temp.Interact == "3", "the higher demand did not win")
			assert(kit:HoldCVar(client.beta, "Interact", 3) == nil, "asking again raised it again")
			kit:ReleaseCVar(client.beta, "Interact")
			assert(client.temp.Interact == "2", "the lower demand left was not put back: " .. tostring(client.temp.Interact))
			kit:HoldCVar(client.beta, "Interact", 2)
			kit:ReleaseCVar(client.alpha, "Interact")
			assert(client.temp.Interact == "2", "one release took the value the other wants")
			kit:ReleaseCVar(client.beta, "Interact")
			assert(client.temp.Interact == nil and C_CVar.GetCVar("Interact") == "0", "the last release left the value")
		end)
	end)

	it("a hold never lowers the player's own value, and takes back one another addon changed or removed", function()
		SharedHold(function(client)
			local kit = client.kit
			client.own.Range = "40"
			kit:HoldCVar(client.alpha, "Range", 20)
			assert(client.temp.Range == nil, "the player's higher value was covered")
			kit:ReleaseCVar(client.alpha, "Range")
			client.own.Range = "10"
			kit:HoldCVar(client.alpha, "Range", 20)
			C_CVar.SetTempCVar("Range", "5") -- another addon, which raises CVAR_UPDATE
			assert(client.temp.Range == "20", "another addon's lower value stood")
			C_CVar.SetTempCVar("Range", "30")
			assert(client.temp.Range == "30", "another addon's higher value was lowered")
			kit:ReleaseCVar(client.alpha, "Range")
			assert(client.temp.Range == "30", "a release took another addon's value")
			kit:HoldCVar(client.alpha, "Range", 20)
			client.temp.Range = nil -- removed, which raises nothing
			kit:HoldCVar(client.alpha, "Range", 20)
			assert(client.temp.Range == "20", "asking again did not put back a removed value")
		end)
	end)

	it("a secure value waits for the fight to end, and a reload in one is taken back from the save", function()
		SharedHold(function(client)
			client.fighting = true
			client.kit:HoldCVar(client.alpha, "Interact", 2)
			client.kit:HoldCVar(client.alpha, "Plates", 1)
			assert(client.temp.Interact == nil and client.temp.Plates == "1" and client.refused == 0, "a secure value was tried in a fight")
			client.fighting = false
			client.fire("PLAYER_REGEN_ENABLED")
			assert(client.temp.Interact == "2", "the waiting value was not set")
			client.fighting = true
			client.fire("PLAYER_LOGOUT")
			assert(client.temp.Interact == "2" and client.temp.Plates == nil and client.refused == 0, "logout in a fight")
			client.start(true)
			assert(client.temp.Interact == "2" and client.refused == 0 and client.saved.Alpha.heldCVars == nil, "the claim was not read once")
			client.fighting = false
			client.fire("PLAYER_REGEN_ENABLED")
			assert(client.temp.Interact == nil, "a value nobody wants after the reload was left for the session")
			-- The holder runs on the copy of a newer build's save, which is never written.
			client.kit:HoldCVar(client.alpha, "Interact", 2)
			client.alpha.savedHeld, client.fighting = "newer", true
			client.fire("PLAYER_LOGOUT")
			client.start(true)
			client.fighting = false
			client.fire("PLAYER_REGEN_ENABLED")
			assert(client.temp.Interact == nil, "a holder with no written save lost the claim")
			-- A value another addon set is not the kit's to remove after a reload.
			client.temp.Range = "30"
			client.fire("PLAYER_LOGOUT")
			client.start(true)
			assert(client.temp.Range == "30", "a reload removed a value the kit never set")
		end)
	end)

	it("on the gamepad interface nothing is held or removed, and the keyboard's return puts it back", function()
		SharedHold(function(client)
			client.kit:HoldCVar(client.alpha, "Interact", 2)
			client.pad, client.temp.Interact = true, "1" -- Blizzard's own
			client.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
			client.kit:HoldCVar(client.beta, "Range", 20)
			client.kit:ReleaseCVar(client.beta, "Range")
			assert(client.temp.Interact == "1" and client.temp.Range == nil, "the kit touched a value on the gamepad interface")
			client.pad, client.temp.Interact = false, nil
			client.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
			assert(client.temp.Interact == "2", "the hold did not come back with the keyboard")
			client.pad = true
			client.kit:ReleaseCVar(client.alpha, "Interact")
			client.pad = false
			client.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
			assert(client.temp.Interact == nil, "a value let go on the gamepad interface stayed")
		end)
	end)

	it("a key counts only for the device in use", function()
		SharedHold(function(client)
			IsBindingForGamePad = function(key) return key:find("^PAD") ~= nil end
			local function Here() return table.concat(client.kit.KeysHere("E", "PAD1", nil, "SHIFT-F"), " ") end
			local keyboard = Here()
			client.pad = true
			local pad = Here()
			IsBindingForGamePad = nil
			assert(keyboard == "E SHIFT-F" and pad == "PAD1", keyboard .. " | " .. pad)
		end)
	end)

	-- Fails if the first block of a fight walks every table (about 200 ms, decision 0122), or the report is lost with it.
	it("a block in a fight is reported at once and its tables walked as the fight ends", function()
		FullBuild(function(client)
			local scans = 0
			client.core.ScanTaint = function() scans = scans + 1 return { "tainted field path=X.y addon=Alpha" } end
			client.fighting = true
			client.core:OnBlocked("ADDON_ACTION_BLOCKED", "Alpha", "Fight()")
			assert(scans == 0 and Holds(client.saved, "call=Fight()"), "walked in the fight, or not reported")
			client.fighting = false
			client.fire("PLAYER_REGEN_ENABLED")
			client.fire("PLAYER_REGEN_ENABLED")
			assert(scans == 1 and Lines(client.saved, "tainted field path=X.y") == 1, "not walked once as the fight ended")
		end)
	end)

	-- Fails if a binding an addon wrote is missed because the manager was first reached by its longer name.
	it("the walk after a block finds a tainted gamepad binding, whichever name reaches it first", function()
		NewClient()
		Load(CURRENT)
		local core, secure, frames = LibStub("JigBoltgripToolkit-2.0"), issecurevariable, GamepadSharedUtility
		local manager = { activeBindings = { PAD1 = { key = "PAD1" } } }
		GamepadSharedUtility = { BindingStack = { InputBindingManager = manager }, InputBindingManager = manager }
		issecurevariable = function(t, key) return not (t == manager.activeBindings.PAD1 and key == "key"), "Fresh" end
		local lines = table.concat(core:ScanTaint(), "\n")
		issecurevariable, GamepadSharedUtility = secure, frames
		assert(lines:find("InputBindingManager.activeBindings.PAD1.key", 1, true), "the binding was not found: " .. lines)
	end)

	-- Fails if a frame whose work ran over the bar leaves no line naming it, a frame under it leaves one, or a tester
	-- build times anything. The stand-ins are put back even when an assertion fails.
	it("a frame whose work ran over the bar is one line naming it, in a working build only", function()
		local kept = { CreateFrame = CreateFrame, C_Timer = C_Timer, debugprofilestop = debugprofilestop, GetTime = GetTime,
			RunNextFrame = RunNextFrame }
		local ok, problem = xpcall(function()
			local later = {}
			C_Timer = { After = function() end }
			RunNextFrame = function(fn) later[#later + 1] = fn end
			CreateFrame = function()
				local frame = { RegisterEvent = function() end }
				frame.SetScript = function(self, _, fn) self.script = fn end
				return frame
			end
			local clock, frameAt = 0, 100 -- past the login seconds
			debugprofilestop = function() return clock end
			GetTime = function() return frameAt end
			toolkit.frameWork.Fresh = { frame = { total = 0, topMs = 0, parts = {} }, lines = 0, since = 0, seen = 0 }
			local frame = toolkit:EventFrame(fresh, { SLOW = function() clock = clock + 6 end, QUICK = function() clock = clock + 1 end })
			frame.script(frame, "QUICK")
			frameAt = 101
			frame.script(frame, "SLOW")
			frame.script(frame, "QUICK")
			-- The next frame's own work can come before the line is written: the line still names only its own frame's.
			frameAt = 102
			frame.script(frame, "QUICK")
			for _, fn in ipairs(later) do fn() end
			local slow = 0
			for _, line in ipairs(freshSaved.devLog) do
				if line:find("slow frame", 1, true) then
					slow = slow + 1
					assert(line:find("work_ms=7", 1, true) and line:find("ran=SLOW:6.0,QUICK:1.0", 1, true), "the line names what ran: " .. line)
				end
			end
			assert(slow == 1 and #later == 1, "one line for the one frame over the bar, none for the frames under it")
			fresh.tester = true
			frameAt = 103
			frame.script(frame, "SLOW")
			fresh.tester = nil
			assert(#later == 1, "a tester build times nothing")
		end, debug.traceback)
		for _, name in ipairs({ "CreateFrame", "C_Timer", "debugprofilestop", "GetTime", "RunNextFrame" }) do _G[name] = kept[name] end
		assert(ok, tostring(problem))
	end)

	-- Fails if a slow frame line carries the wrong tier at a boundary of the game's profiler buckets (5, 10, 50, 100 ms), or
	-- one under 5 ms is written, so a performance pass cannot bucket the lines.
	it("a slow frame line carries its tier at each boundary", function()
		local kept = { CreateFrame = CreateFrame, C_Timer = C_Timer, debugprofilestop = debugprofilestop, GetTime = GetTime,
			RunNextFrame = RunNextFrame }
		local ok, problem = xpcall(function()
			local later = {}
			C_Timer = { After = function() end }
			RunNextFrame = function(fn) later[#later + 1] = fn end
			CreateFrame = function()
				local frame = { RegisterEvent = function() end }
				frame.SetScript = function(self, _, fn) self.script = fn end
				return frame
			end
			local clock, frameAt = 0, 200
			debugprofilestop = function() return clock end
			GetTime = function() return frameAt end
			toolkit.frameWork.Fresh = { frame = { total = 0, topMs = 0, parts = {} }, lines = 0, since = 0, seen = 0 }
			local cases = { { 4.75 }, { 5, "watch" }, { 9.75, "watch" }, { 10, "slow" }, { 49.75, "slow" }, { 50, "hitch" },
				{ 99.75, "hitch" }, { 100, "freeze" } }
			local lines = {}
			local frame = toolkit:EventFrame(fresh, { WORK = function() clock = clock + lines.ms end })
			for index, case in ipairs(cases) do
				lines.ms = case[1]
				frameAt = 200 + index
				for _, fn in ipairs(later) do fn() end
				later = {}
				local before = #freshSaved.devLog
				frame.script(frame, "WORK")
				for _, fn in ipairs(later) do fn() end
				later = {}
				local line = freshSaved.devLog[#freshSaved.devLog]
				if case[2] then
					assert(#freshSaved.devLog > before and line:find("slow frame", 1, true) and line:find(" tier=" .. case[2] .. " ", 1, true),
						("%s ms is tier %s: %s"):format(case[1], case[2], tostring(line)))
				else
					assert(not tostring(line):find("slow frame", 1, true) or #freshSaved.devLog == before, case[1] .. " ms writes no line")
				end
			end
		end, debug.traceback)
		for _, name in ipairs({ "CreateFrame", "C_Timer", "debugprofilestop", "GetTime", "RunNextFrame" }) do _G[name] = kept[name] end
		assert(ok, tostring(problem))
	end)

	-- Fails if the peak watch writes a line each second the peak stays, never writes one for a rise, or reports a timed_ms
	-- other than the largest frame the kit's own timing saw (Deck: peak 76 ms with no slow frame line of that size).
	it("a rise of the game's peak is one line beside what the kit timed, and not again while it stays", function()
		local kept = { C_Timer = C_Timer, C_AddOnProfiler = C_AddOnProfiler, Enum = Enum, debugprofilestop = debugprofilestop,
			GetTime = GetTime, RunNextFrame = RunNextFrame, CreateFrame = CreateFrame }
		local ok, problem = xpcall(function()
			local tick, peak = nil, 3
			C_Timer = { After = function() end, NewTicker = function(_, fn) tick = fn end }
			RunNextFrame = function() end
			Enum = { AddOnProfilerMetric = { PeakTime = 4 } }
			C_AddOnProfiler = { IsEnabled = function() return true end, GetAddOnMetric = function() return peak end }
			local clock, frameAt = 0, 300
			debugprofilestop = function() return clock end
			GetTime = function() return frameAt end
			CreateFrame = function()
				local frame = { RegisterEvent = function() end }
				frame.SetScript = function(self, _, fn) self.script = fn end
				return frame
			end
			toolkit.frameWork.Fresh = nil
			toolkit.peakWatch.Fresh = nil
			toolkit:StartPeakWatch(fresh)
			assert(tick, "the watch starts a ticker")
			local frame = toolkit:EventFrame(fresh, { SMALL = function() clock = clock + 2 end, BIG = function() clock = clock + 3 end })
			local function PeakLines()
				local found = {}
				for _, line in ipairs(freshSaved.devLog) do
					if line:find("peak rose", 1, true) then found[#found + 1] = line end
				end
				return found
			end
			tick()
			assert(#PeakLines() == 0, "no line while the peak has not risen")
			frame.script(frame, "SMALL")
			frame.script(frame, "BIG")
			peak = 76.1
			tick()
			local lines = PeakLines()
			assert(#lines == 1 and lines[1]:find("to_ms=76.1 tier=hitch timed_ms=5.0 timed_part=BIG login=true", 1, true), "one line for the rise: " .. tostring(lines[1]))
			tick()
			tick()
			assert(#PeakLines() == 1, "no line again while the peak stays")
			peak = 7
			tick()
			assert(#PeakLines() == 1, "a peak under 10 ms is not written")
		end, debug.traceback)
		for _, name in ipairs({ "C_Timer", "C_AddOnProfiler", "Enum", "debugprofilestop", "GetTime", "RunNextFrame", "CreateFrame" }) do _G[name] = kept[name] end
		toolkit.peakWatch.Fresh = nil
		toolkit.frameWork.Fresh = nil
		assert(ok, tostring(problem))
	end)
end)
