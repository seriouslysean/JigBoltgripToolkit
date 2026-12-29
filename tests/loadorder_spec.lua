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
	LibStub, UIParent = nil, nil
	dofile(LIBSTUB)
	SlashCmdList = {}
	InCombatLockdown = function() return false end
	NORMAL_FONT_COLOR = { WrapTextInColorCode = function(_, text) return "|cffffd100" .. text .. "|r" end }
	GRAY_FONT_COLOR = { WrapTextInColorCode = function(_, text) return "|cff808080" .. text .. "|r" end }
	LIGHTGRAY_FONT_COLOR = { r = 0.75, g = 0.75, b = 0.75, WrapTextInColorCode = function(_, text) return "|cffbfbfbf" .. text .. "|r" end }
	GREEN_FONT_COLOR = { WrapTextInColorCode = function(_, text) return "<green>" .. text .. "</green>" end }
	HIGHLIGHT_FONT_COLOR = { WrapTextInColorCode = function(_, text) return "<white>" .. text .. "</white>" end }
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
	GetServerTime = os.time -- released work files read it at load
	GetFramerate, Screenshot = function() return 60 end, function() end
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

	-- The corner's code. A small client of its own: two working builds and a player's, on stand-in logs.
	do
		local core, code, list, logins, frames, label, versions
		local function AddLog(addon, title, working)
			core.logs[addon] = { module = { addon = addon, title = title, workingSection = working }, lines = {}, saved = {}, tester = not working or nil }
			core.logOrder[#core.logOrder + 1] = addon
		end
		local function BuildLines(addon)
			local found = {}
			for _, line in ipairs(core.logs[addon].lines) do
				if line:find("builds code=", 1, true) then found[#found + 1] = line end
			end
			return found
		end
		local function Frame()
			local waiting = frames
			frames = {}
			for _, callback in ipairs(waiting) do callback() end
		end
		local function Login()
			local waiting = logins
			logins = nil
			for _, callback in ipairs(waiting) do callback() end
			Frame()
		end
		local function BuildClient()
			NewClient()
			date = date or os.date
			logins, frames, label = {}, {}, { points = {} }
			C_Timer.After = function(_, callback) frames[#frames + 1] = callback end
			function label:ClearAllPoints() self.points = {} end
			function label:SetPoint(point) self.points[#self.points + 1] = point end
			function label:SetText(text) self.text = text end
			versions = { One = "a81c4ef@08 full hash", Two = "7bd31fa+@42 full hash", Late = "48d4852@11 full hash", Player = "v1.0.0" }
			C_AddOns.GetAddOnMetadata = function(addon) return versions[addon] end
			EventUtil.ContinueOnPlayerLogin = function(callback)
				if logins then logins[#logins + 1] = callback else callback() end
			end
			UIParent = { CreateFontString = function() return label end }
			Load(CURRENT)
			core = LibStub("JigBoltgripToolkit-2.0")
			AddLog("Two", "Sparklescope", true)
			AddLog("Player", "Player", nil)
			AddLog("One", "Recipe Vacuum", true)
		end
		setfenv(BuildClient, G)
		local function InEachWorkingLog(count, addons)
			code, list = core:Builds()
			assert(label.text == code, tostring(label.text) .. " is on the screen, not " .. code)
			for _, addon in ipairs(addons) do
				local lines = BuildLines(addon)
				assert(#lines == count and lines[count]:find(("builds code=%s list=\"%s\""):format(code, list), 1, true),
					("%s has %d lines, the last %s"):format(addon, #lines, tostring(lines[#lines])))
			end
			assert(#core.logs.Player.lines == 0, "a player's build has a line")
		end
		-- Fails if a screenshot of a working build can't be traced: the code on it is in no log, or two sets of builds share one.
		it("the corner shows one code, and every working log keeps it once beside the list", function()
			BuildClient()
			core:ShowBuilds()
			core:ShowBuilds()
			assert(#label.points == 1 and label.points[1] == "BOTTOMLEFT", table.concat(label.points, " "))
			assert(#BuildLines("One") == 0, "a line before login, when addons are still loading")
			Login()
			InEachWorkingLog(1, { "One", "Two" })
			assert(list == "rv.a81c4ef@08 s.7bd31fa+@42", list)
			assert(code:match("^jbg(%d+)%.%x%x%x%x$") == tostring(CURRENT), code)
			core.logOrder = { "One", "Two", "Player" }
			assert(core:Builds() == code, "the load order changed the code")
			versions.Two = "7bd31fa+@43 full hash"
			assert(core:Builds() ~= code, "another copy has the same code")
		end)
		-- Fails if the list takes the place of a late addon's session line, which a clear and a full log keep as the first.
		it("an addon that starts its log after login is in the code and in every working log, under its session line", function()
			BuildClient()
			core:ShowBuilds()
			Login()
			AddLog("Late", "Tackletron", true)
			core:ShowBuilds()
			core.logs.Late.lines[1] = "session"
			Frame()
			InEachWorkingLog(2, { "One", "Two" })
			assert(#BuildLines("Late") == 1 and list:find("t.48d4852@11", 1, true), list)
			assert(core.logs.Late.lines[1] == "session", core.logs.Late.lines[1])
			SlashCmdList.BOLTGRIP("log clear")
			assert(#core.logs.Late.lines == 2 and core.logs.Late.lines[1] == "session" and #BuildLines("Late") == 1, "the cleared log lost a line")
		end)
		-- "rv.a81c4ef@08" and "rv.a81c4ef@08 tt.41c529d@11" share a code.
		it("a list that changes is logged though its code does not", function()
			BuildClient()
			core.logs, core.logOrder = {}, {}
			AddLog("Player", "Player", nil)
			AddLog("One", "Recipe Vacuum", true)
			core:ShowBuilds()
			Login()
			local before = core:Builds()
			versions.Late = "41c529d@11 full hash"
			AddLog("Late", "Tackle Tron", true)
			core:ShowBuilds()
			Frame()
			InEachWorkingLog(2, { "One" })
			assert(code == before and #BuildLines("Late") == 1, code .. " and " .. before)
		end)
		-- Fails if a player's build from an older kit, which calls itself a working one, brings the code to a player's screen or log,
		-- or if /boltgrip builds answers a player.
		it("a player's build with an older kit is never in the list, and alone shows nothing", function()
			BuildClient()
			core.logs.Player.module.workingSection = true
			core:ShowBuilds()
			code, list = core:Builds()
			assert(label.text == code and not list:find("v1.0.0", 1, true), list)
			core.logs.One, core.logs.Two = nil, nil
			core:ShowBuilds()
			assert(label.text == "", "the last copy's code stays: " .. label.text)
			label.text = nil
			core:ShowBuilds()
			assert(label.text == nil, "a player gets the label")
			Login()
			assert(#core.logs.Player.lines == 0, "a player's log has the code")
			SlashCmdList.BOLTGRIP("")
			SlashCmdList.BOLTGRIP("builds")
			local said = table.concat(chat, "\n")
			assert(#chat > 0 and not said:find("boltgrip builds", 1, true), "help names a command a player does not have")
			assert(not said:find((core:Builds()), 1, true), "a player gets the list")
		end)
		it("/boltgrip builds prints the list", function()
			BuildClient()
			core:ShowBuilds()
			code, list = core:Builds()
			SlashCmdList.BOLTGRIP("builds")
			assert(#chat == 1 and chat[1]:find(code .. ": " .. list, 1, true), tostring(chat[1]))
		end)
		-- A copy up to MINOR 159 wrote every version along the top. Fails if its text stays when only a player's build brings the
		-- newer copy, which never asks for the corner itself.
		it("a newer copy moves an older one's text and logs its code", function()
			BuildClient()
			core.buildText = label
			label.points, label.text = { "TOPLEFT" }, "jbg159 / s.7bd31fa+@42 / rv.a81c4ef@08"
			Load(CURRENT + 1)
			assert(#label.points == 1 and label.points[1] == "BOTTOMLEFT", table.concat(label.points, " "))
			Login()
			InEachWorkingLog(1, { "One", "Two" })
		end)
	end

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
		assert(tk.NewShare == nil)
		local module = tk:RegisterModule("Alpha")
		tk:BuildOptions(module, {}, {})
		local went
		tk:RegisterCommands(module, "alpha", { { action = "go", description = "Go", run = function() went = true end } })
		tk:FinishModule(module)
		tk:Dispatch("alpha", "go")
		assert(went and #tk.commands.alpha.entries == 3, "a command is missing, or one for sharing was added")
	end)

	-- Fails if two modules that keep finds could differ in keys, defaults or whose finds a level shows.
	it("the source rows are the kit's", function()
		NewClient()
		Load(CURRENT)
		local tk = LoadWork("Alpha")
		local options = { sourceLevel = 3 }
		local level, second = tk:SourceRows({ addon = "Alpha" }, options, { self = "Only track things you find yourself.", friends = "Track things you, your party, your guild and your friends find.",
			label = "Track Things From", shareTooltip = "Sends things.", shareNote = "Others can tell." })
		assert(options.sourceLevel == tk.SOURCE_LEVEL.FRIENDS, "a saved level that is not offered becomes the nearest below it")
		options.sourceLevel = 0
		tk:SourceRows({ addon = "Alpha" }, options, { self = "Only track things you find yourself.", friends = "Track things you, your party, your guild and your friends find." })
		assert(options.sourceLevel == tk.SOURCE_LEVEL.SELF, "a saved level below every offered one becomes the lowest")
		assert(level.key == "sourceLevel" and level.default == tk.SOURCE_LEVEL.FRIENDS and second == nil, "one row, under the kit's key and default")
		assert(level.note == "Sends things. Others can tell.", "the one row does not say finds are sent: " .. tostring(level.note))
		for _, value in ipairs({ tk.SOURCE_LEVEL.SELF, tk.SOURCE_LEVEL.FRIENDS }) do
			options.sourceLevel = value
			assert(tk.TakesFriends(options) == (value == tk.SOURCE_LEVEL.FRIENDS), "level " .. value .. " shows the wrong finds")
		end
	end)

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

	-- A client whose frames keep their events and script, for an addon of the given version, after what before() loads. Returns
	-- the frames.
	local function Watched(version, before)
		NewClient()
		local frames = {}
		C_AddOns.GetAddOnMetadata = function(_, field) return field == "Title" and "Alpha title" or field == "Version" and version or nil end
		C_CVar = { GetCVar = function() return "0.4" end, SetTempCVar = function(name) frames.set = name end }
		CreateFrame = function()
			local frame = { events = {}, SetScript = function(self, _, fn) self.script = fn end, Show = function() end, Hide = function() end }
			frame.RegisterEvent = function(self, event) self.events[event] = true end
			frame.UnregisterAllEvents = function(self) self.events = {} end
			frames[#frames + 1] = frame
			return frame
		end
		frames.fire = function(event, ...)
			for _, frame in ipairs(frames) do if frame.events[event] and frame.script then frame.script(frame, event, ...) end end
		end
		frames.hears = function(event)
			for _, frame in ipairs(frames) do if frame.events[event] then return true end end
			return false
		end
		GetBuildInfo = function() return "1.60.1", "71139" end
		UnitName, UnitLevel, UnitGUID = function() return "Corvus" end, function() return 30 end, function() return "Player-1-00000001" end
		UnitClass, UnitRace = function() return "Warrior", "WARRIOR", 1 end, function() return "Gnome", "Gnome", 7 end
		GetProfessions = function() return 2, 1 end
		GetProfessionInfo = function(index) return "x", 1, index * 100, 300, 0, 0, index == 1 and 202 or 185 end
		GetPhysicalScreenSize, GetLocale = function() return 1280, 800 end, function() return "enUS" end
		C_Map = { GetBestMapForUnit = function() return 1429 end, GetMapInfo = function() return { name = "Elwynn" } end,
			GetPlayerMapPosition = function() return { GetXY = function() return 0.5, 0.25 end } end }
		C_MapExplorationInfo = { GetExploredAreaIDsAtPosition = function() return { 42 } end }
		IsInInstance = function() return false end
		GetSubZoneText, debugstack, hooksecurefunc = function() return "" end, function() return "" end, function() end
		date = function(format) return format:find("%Y", 1, true) and "2026-12-21 12:00:00 " or "12:00:00 " end
		if before then before() end
		Load(CURRENT)
		return frames, LoadWork("Alpha")
	end
	setfenv(Watched, G)
	local function LogText() return table.concat(LibStub("JigBoltgripToolkit-2.0").logs.Alpha.lines, "\n") end
	setfenv(LogText, G)

	-- Fails if a player's build changes a setting, writes a name, or keeps another addon's fault.
	it("a beta changes no setting, names nobody and keeps only our own faults", function()
		local frames, tk = Watched("0.1.0-beta.5")
		local core, module = LibStub("JigBoltgripToolkit-2.0"), tk:RegisterModule("Alpha")
		local saved, own, probed, failing = {}, {}, false, false
		module.saved, module.characterSaved = saved, own
		tk:RegisterCommands(module, { { action = "probe", description = "Probe", troubleshooting = true, run = function() probed = true end } })
		tk:Dispatch(module.command, "probe")
		assert(not probed, "a development command is not there to run")
		module.state, module.stateCVars = function() return "key", "F", "lure", nil end, { "Sound_SFXVolume" }
		tk:StartLog(module, saved, { beta = { LOOT_READY = function() if failing then error("Corvus failed") end end } })
		module.log.beta("drop kept", "item", 5, "name", "Thrall")
		core:LogAll("pad move", "dir", "UP")
		core:OnLuaError("Corvus broke", "Interface/AddOns/Alpha/Core.lua:1: x\nInterface/AddOns/Other/Other.lua:9: y")
		core:OnLuaError("elsewhere", "Interface/AddOns/Other/Other.lua:9: y")
		-- The world loads twice: the state and the character are each written once, while they do not change.
		frames.fire("PLAYER_ENTERING_WORLD")
		frames.fire("PLAYER_ENTERING_WORLD")
		failing = true
		frames.fire("LOOT_READY")
		local text = LogText()
		assert(not frames.set, "a setting was changed")
		assert(select(2, text:gsub("state key=F lure=%- sound_sfxvolume=0.4", "")) == 1, "the module's state is one line, written again only when it changes")
		assert(not text:find("Corvus", 1, true) and text:find("character=me-1", 1, true), "no name is kept")
		assert(not text:find("Thrall", 1, true) and text:find("drop kept item=5 name=peer-1", 1, true), "another player in a module's line is a label")
		assert(not text:find("pad move", 1, true), "a working build's line is not a player's")
		assert(not text:find("Player-1", 1, true) and saved.characters == 1 and own.character == 1, "the account's table holds no character ID")
		assert(text:find("class=1 race=7", 1, true) and select(2, text:gsub("character level=30 skills=185:200,202:100", "")) == 1,
			"the session says class and race, and one line the level and skills")
		assert(text:find("Alpha/Core.lua", 1, true) and not text:find("Other", 1, true) and not text:find("elsewhere", 1, true),
			"only our own faults are kept")
		assert(text:find("handler error event=LOOT_READY", 1, true), "a handler's error is kept")
		assert(tk.LogLine("x", tk:Place(module)) == "x map=1429 pos=0.500,0.250 instance=false", tk.LogLine("x", tk:Place(module)))
	end)

	-- Fails if a line in chat leaves no trace in a beta's log, if a name given to it does, or if a release keeps it.
	for _, case in ipairs({ { version = "0.1.0-beta.5", kept = true }, { version = "0.2.0", kept = false } }) do
		it(("a chat line is %s in the log of %s"):format(case.kept and "kept" or "not kept", case.version), function()
			local _, tk = Watched(case.version)
			local module = tk:NewModule("Alpha")
			AlphaDB = { schema = 9 } -- a newer build's, so LoadSaved speaks before the page and the log exist
			tk:LoadSaved(module, "AlphaDB", { schema = 1 })
			AlphaDB = nil
			tk:RegisterModule("Alpha")
			tk:StartLog(module, {}, {})
			tk:Say(module, { noise = "clicks", report = "Danger! %s is a target!", notice = "Buffing them will flag you." }, "Thrall")
			tk:Print("Macro created.")
			tk:RegisterCommands(module, { { action = "probe", description = "Probe", run = function() end } })
			tk:Dispatch(module.command, "what")
			local pad = InputUtil
			ADDONS, InputUtil = "AddOns", { IsGamepadUIEnabled = function() return true end }
			tk:OpenOptions(module)
			ADDONS, InputUtil = nil, pad
			local text = LogText()
			local voiced = 'said line="Danger! %s is a target!" notice="Buffing them will flag you."'
			assert((text:find(voiced, 1, true) ~= nil) == case.kept, text)
			for _, notice in ipairs({ '"Alpha title is out of date. Update it to use your saved data."', '"Macro created."', '"Alpha title commands:"', '"Find it in Options, then' }) do
				assert((text:find("said notice=" .. notice, 1, true) ~= nil) == case.kept, notice .. " in " .. text)
			end
			assert(select(2, text:gsub(" said ", "")) == (case.kept and 5 or 0), text)
			assert(not text:find("Thrall", 1, true), text)
		end)
	end

	-- Fails if the UI scale is read before the game has set it.
	it("the UI scale is read once the world has loaded", function()
		local frames, tk = Watched("0.1.0-beta.5")
		local module, scale = tk:RegisterModule("Alpha"), 1
		UIParent = { GetEffectiveScale = function() return scale end }
		tk:StartLog(module, {}, {})
		scale = 0.6
		frames.fire("PLAYER_ENTERING_WORLD")
		local text = LogText()
		assert(text:find("character level=30 skills=185:200,202:100 ui_scale=0.6", 1, true) and not text:find("ui_scale=1", 1, true), text)
	end)

	-- Fails if a slow load uses up login's seconds before the world is there, or if its frames then use up a session's lines.
	-- A log may start in PLAYER_LOGIN, where IsLoggedIn already says yes.
	for from, case in pairs({ ["as the addon loads"] = { 100, false }, ["in PLAYER_LOGIN"] = { 111, true } }) do
		it("login's seconds count from the world's first load, with a log begun " .. from, function()
			local kept = { debugprofilestop = debugprofilestop, GetTime = GetTime, RunNextFrame = RunNextFrame }
			local clock, now = 0, case[1]
			debugprofilestop, GetTime, RunNextFrame = function() return clock end, function() return now end, function(fn) fn() end
			local frames, tk = Watched("0.1.0-beta.5")
			IsLoggedIn = function() return case[2] end
			local module = tk:RegisterModule("Alpha")
			tk:StartLog(module, {}, {})
			local function Slow(at, name)
				now, clock = at, clock + 20
				tk:FrameWork(module, name, clock - 20)
			end
			Slow(112, "loading")
			now = 114
			frames.fire("PLAYER_ENTERING_WORLD", true, false)
			Slow(123, "login")
			Slow(125, "play")
			now = 300
			frames.fire("PLAYER_ENTERING_WORLD", false, false) -- into a dungeon
			Slow(301, "dungeon")
			for name, value in pairs(kept) do _G[name] = value end
			RunNextFrame = kept.RunNextFrame
			local marks = {}
			for part, login in LogText():gmatch("ran=(%l+):20%.0 login=(%S+)") do marks[#marks + 1] = part .. "=" .. login end
			assert(table.concat(marks, " ") == "loading=true login=true play=- dungeon=-", table.concat(marks, " "))
		end)
	end

	-- Fails if a player's log can't say how smooth the whole game ran, or counts the frames of before a reload.
	it("the cpu line has the whole game's frames since the log's start", function()
		local kept, counts = { C_AddOnProfiler = C_AddOnProfiler, Enum = Enum }, { 0, 0 }
		Enum = { AddOnProfilerMetric = { SessionAverageTime = 0, RecentAverageTime = 1, PeakTime = 4, CountTimeOver50Ms = 8, CountTimeOver100Ms = 9 } }
		C_AddOnProfiler = { IsEnabled = function() return true end, GetAddOnMetric = function() return 1 end, GetOverallMetric = function() return 2 end,
			GetApplicationMetric = function(metric) return ({ [0] = 16.7, [1] = 16.6, [4] = 312, [8] = counts[1], [9] = counts[2] })[metric] end }
		local frames, tk = Watched("1.0.0")
		counts = { 40, 5 }
		local saved = {}
		tk:StartLog(tk:RegisterModule("Alpha"), saved, {})
		counts = { 52, 6 }
		frames.fire("PLAYER_LOGOUT")
		C_AddOnProfiler, Enum = kept.C_AddOnProfiler, kept.Enum
		assert(saved.log[1]:find("game_avg_ms=16.7 game_peak_ms=312.0 game_over_50ms=12 game_over_100ms=1", 1, true), saved.log[1])
	end)

	-- Fails if a build reads its level wrong from its version, writes a fuller level's line, or listens for its events.
	for _, case in ipairs({
		{ version = "0.1.0-beta.5", level = "beta" },
		{ version = "v1.0.0-ALPHA2", level = "beta" },
		{ version = "1.2.3.4-beta1", level = "beta" },
		{ version = "0.2.0", level = "release" },
		{ version = "v0.2.0-rc1", level = "release" },
		{ version = "1.0.0-1", level = "release" },
		{ version = "827c1ef@08 827c1ef0 2026-12-09T12:00:00Z", level = "working" },
		{ version = "1234567+@08 1234567+ 2026-12-09T12:00:00Z", level = "working" },
		{ version = "@project-version@", level = "working" },
		{ level = "working" },
	}) do
		it(("version %s is a %s build and logs as one"):format(tostring(case.version), case.level), function()
			local frames, tk = Watched(case.version)
			local module, saved = tk:RegisterModule("Alpha"), {}
			local beta, working = case.level ~= "release", case.level == "working"
			assert(module.log.BETA == beta and module.log.WORKING == working, "the level's flags")
			assert((module.tester or false) == not working and (module.release or false) == not beta, "the record an older core reads")
			tk:StartLog(module, saved, { release = { BAG_UPDATE = function() error("bag") end }, beta = { LOOT_READY = function() end },
				working = { NAME_PLATE_UNIT_ADDED = function() end } })
			module.log.release("release line")
			module.log.beta("beta line")
			module.log.working("working line")
			tk:TimeMs(module, "build", 4)
			frames.fire("ZONE_CHANGED")
			frames.fire("GAME_PAD_ACTIVE_CHANGED", true)
			frames.fire("BAG_UPDATE")
			frames.fire("PLAYER_LOGOUT")
			local text = saved.log[1]
			local function Has(what) return text:find(what, 1, true) ~= nil end
			assert(Has("release line") and Has("input device=gamepad") and Has("handler error event=BAG_UPDATE") and Has("build_kind=" .. case.level), text)
			assert(Has("beta line") == beta and Has("\n12:00:00 zone map=1429") == beta, text)
			assert(Has("working line") == working and Has("timing name=build") == working, text)
			assert(Has("session client=1.60.1") and Has(" zone=Elwynn") == beta, "the session line gives the place above a release: " .. text)
			assert(frames.hears("LOOT_READY") == beta and frames.hears("NAME_PLATE_UNIT_ADDED") == working and frames.hears("BAG_UPDATE"),
				"the events listened for")
			assert((tk.LogLine("x", tk:Place(module)) == "x instance=false") == not beta, "a release's lines give no place")
		end)
	end

	-- Fails if a player sees the corner code, or a test copy loses it, by whether the log or the options page comes first.
	for _, case in ipairs({ { "1.0.0-beta.1", false }, { "1.0.0", false }, { nil, true } }) do
		it(("version %s shows a corner code: %s, whichever starts first"):format(tostring(case[1]), tostring(case[2])), function()
			for _, first in ipairs({ "log", "page" }) do
				local _, tk = Watched(case[1])
				local module, shown, core = tk:RegisterModule("Alpha"), false, LibStub("JigBoltgripToolkit-2.0")
				core.ShowBuilds = function() shown = true end
				if first == "page" then tk:FinishModule(module) end
				tk:StartLog(module, {}, {})
				if first == "log" then tk:FinishModule(module) end
				local _, list = core:Builds()
				assert(shown == case[2] and (list ~= "") == case[2], ("the %s first, shown=%s list=%q"):format(first, tostring(shown), list))
			end
		end)
	end

	-- Fails if timing a function costs a player anything, or if a wrapped function's arguments or returns, nils among them, change.
	it("a timed function is itself in a release, and passes everything through above one", function()
		local function Call(...) return select("#", ...), nil, ... end
		local _, tk = Watched("1.0.0")
		assert(tk:Timed(tk:RegisterModule("Alpha"), "call", Call) == Call, "a release got a wrapper")
		_, tk = Watched(nil)
		local module = tk:RegisterModule("Alpha")
		tk:StartLog(module, {}, {})
		local timed = tk:Timed(module, "call", Call)
		local results = { n = select("#", timed("a", nil)), timed("a", nil) }
		assert(results.n == 4 and results[1] == 2 and results[2] == nil and results[3] == "a" and results[4] == nil, "the values changed")
		assert(tk:TimingLines(module)[1]:find("timing name=call runs=2", 1, true), "the runs were not timed")
	end)

	-- Fails if an addon that started its log on an older kit, as one does that loads before the addon with the newer kit, cannot
	-- write or save a line once the newer core is in, or stops the others' logs from being saved.
	for line in io.lines("tests/released.txt") do
		local commit, minor, releases = line:match("^(%x+) (%d+) (.+)$")
		local work = commit and Released(commit, "Work.lua")
		for _, first in ipairs(work and { "released", "current" } or {}) do
			it(("the log of an addon with the kit of %s (MINOR %s) goes on beside the current kit's, %s first"):format(releases, minor, first), function()
				local older, olderModule, olderSaved = nil, nil, { devLog = { "an earlier session" } }
				-- Up to MINOR 155 a line was written with Trace.
				local function OlderLine(...)
					if older.Trace then return older:Trace(olderModule, ...) end
					olderModule.log.release(...)
				end
				local function StartOlder()
					assert(loadstring(Released(commit, "JigBoltgripToolkit.lua"), "JigBoltgripToolkit@released"))()
					older = LoadWork("Older", work, nil, Released(commit, "Share.lua"))
					olderModule = older:RegisterModule("Older")
					older:StartLog(olderModule, olderSaved, {})
					OlderLine("early line", "stack", "one\ntwo")
				end
				local frames, tk = Watched(nil, first == "released" and StartOlder or nil)
				local module, saved = tk:RegisterModule("Alpha"), {}
				tk:StartLog(module, saved, {})
				if first == "current" then StartOlder() end
				OlderLine("late line")
				module.log.working("own line")
				frames.fire("PLAYER_LOGOUT")
				local text = olderSaved.log[1]
				-- The first dated line: up to MINOR 128 a run began after its session line.
				assert(#olderSaved.log == 1 and text:find("^2026%-12%-21 12:00:00 %l") and text:find("early line", 1, true)
					and text:find("late line", 1, true) and not text:find("earlier session", 1, true), text)
				assert(olderSaved.devLog == nil and olderSaved.logLevel == "working", "the older kit's log stays in the save")
				assert(saved.log[1]:find("own line", 1, true), "the current addon's log")
			end)
		end
	end

	-- Fails if the saved sessions grow past their size, which the game reads at every login, or the newest is not kept whole.
	it("the oldest sessions go once the save is full", function()
		local frames, tk = Watched(nil)
		local module, saved = tk:RegisterModule("Alpha"), { log = { ("a"):rep(900000), ("b"):rep(900000), ("c"):rep(900000) }, logLevel = "working" }
		tk:StartLog(module, saved, {})
		frames.fire("PLAYER_LOGOUT")
		assert(#saved.log == 3 and saved.log[1]:sub(1, 1) == "b" and saved.log[3]:find("session client", 1, true), #saved.log .. " sessions")
		saved.log = { "small", ("d"):rep(3000000) }
		LibStub("JigBoltgripToolkit-2.0").logs.Alpha.savedAt = nil
		frames.fire("PLAYER_LOGOUT")
		assert(#saved.log == 1 and saved.log[1]:find("session client", 1, true), "a session over the size stayed beside the newest")
	end)

	it("handlers are listed by level", function()
		local _, tk = Watched("0.1.0")
		assert(not pcall(tk.StartLog, tk, tk:RegisterModule("Alpha"), {}, { LOOT_READY = function() end }), "handlers outside a level were taken")
	end)

	-- Fails if the log is not one text for each session, loses a line written after the save, or keeps more sessions than it says.
	it("logout saves the session as one text, with the lines that come after, and the oldest session goes", function()
		local frames, tk = Watched(nil)
		local core, module, saved = LibStub("JigBoltgripToolkit-2.0"), tk:RegisterModule("Alpha"), { log = {} }
		for index = 1, 20 do saved.log[index] = "session " .. index end
		tk:StartLog(module, saved, {})
		module.log.working("step", "stack", "one\ntwo")
		assert(#saved.log == 20 and not saved.log[20]:find("step", 1, true), "nothing is saved during play")
		core.logFrame.script(core.logFrame, "PLAYER_LOGOUT")
		module.log.working("last words")
		core.logFrame.script(core.logFrame, "PLAYER_LOGOUT")
		assert(#saved.log == 20 and saved.log[1] == "session 2" and saved.log[19] == "session 20", "the sessions kept")
		assert(saved.log[20]:find("^2026%-12%-21 12:00:00 session client=") and saved.log[20]:find("step stack=\"one\n\ttwo\"", 1, true)
			and saved.log[20]:find("\n12:00:00 last words$"), saved.log[20])
		assert(frames.hears("PLAYER_LOGOUT"), "the core hears logout")
	end)

	-- Fails if a player's log keeps what a fuller build wrote: a working build's names, or a beta's places after its release;
	-- or if the log an older kit kept as a table of lines stays in the save.
	it("a build empties a log a fuller one wrote, keeps its own, and drops the old kit's", function()
		for _, case in ipairs({ { "working", "1.0.0-beta.1", false, "beta" }, { "working", "1.0.0", false, "release" },
			{ "beta", "1.0.0", false, "release" }, { "beta", "1.0.0-beta.2", true, "beta" }, { "release", "1.0.1", true, "release" },
			{ "release", "1.1.0-beta.1", true, "beta" }, { "beta", nil, true, "working" }, { nil, "1.0.0", true, "release" } }) do
			local _, tk = Watched(case[2])
			local saved = { log = { "old session" }, logLevel = case[1], devLog = { "old line" }, devLogRun = 1, devLogKind = "tester", watch = false }
			tk:StartLog(tk:RegisterModule("Alpha"), saved, {})
			assert((saved.log[1] == "old session") == case[3] and saved.logLevel == case[4],
				("%s then %s: %s %s"):format(tostring(case[1]), tostring(case[2]), tostring(saved.log[1]), saved.logLevel))
			assert(saved.devLog == nil and saved.devLogRun == nil and saved.devLogKind == nil and saved.watch == nil, "the old kit's log stayed")
		end
		local _, tk = Watched(nil)
		local damaged = { log = "damaged" }
		tk:StartLog(tk:RegisterModule("Alpha"), damaged, {})
		assert(type(damaged.log) == "table" and #damaged.log == 0, "a log that is not a table")
	end)

	-- Fails if what a load found, a share's reset counter among it, is lost because the log starts after the save is read.
	it("lines from before the log starts are written as it starts, up to ten", function()
		local _, tk = Watched("1.0.0")
		local module = tk:RegisterModule("Alpha")
		module.log.release("share counter reset", "renumbered", 3)
		module.log.beta("a beta's line")
		for _ = 1, 30 do module.log.release("flood") end
		tk:StartLog(module, {}, {})
		local text = LogText()
		assert(text:find("share counter reset renumbered=3", 1, true) and not text:find("a beta's line", 1, true), text)
		assert(select(2, text:gsub("flood", "")) == 9, "the early lines have no bound")
	end)

	-- Fails if a player who reports a refused action sends a log that shows none, or one that names the addon behind it.
	it("a player's log counts the refusals no toolkit addon is behind, once, at logout", function()
		for _, version in ipairs({ "0.1.0-beta.5", "1.0.0" }) do
			local frames, tk = Watched(version)
			local core, module, saved = LibStub("JigBoltgripToolkit-2.0"), tk:RegisterModule("Alpha"), {}
			tk:StartLog(module, saved, {})
			core:OnBlocked("ADDON_ACTION_BLOCKED", "Overlay", "Refused()")
			core:OnLuaError("elsewhere", "Interface/AddOns/Overlay/Loot.lua:9: y")
			assert(not LogText():find("refus", 1, true), "it is one count, not a line each")
			frames.fire("PLAYER_LOGOUT")
			local text = saved.log[1]
			assert(text:find("unowned refusals count=1", 1, true) and not text:find("Overlay", 1, true) and not text:find("Refused()", 1, true), text)
		end
	end)

	-- Fails if the log window shows a cleared line, or clearing loses the line that says which build and session it is.
	it("clearing the log empties its window and keeps the session's first line", function()
		local _, tk = Watched(nil)
		local core, module, saved, shown = LibStub("JigBoltgripToolkit-2.0"), tk:RegisterModule("Alpha"), { log = { "an older session" } }, nil
		module.state = function() return "key", "F" end
		tk:StartLog(module, saved, {})
		core:LogState(module)
		module.log.working("drop kept")
		core.textFrame = { IsShown = function() return true end, Show = function() end, Title = { SetText = function() end },
			ScrollingEditBox = { SetText = function(_, value) shown = value end } }
		core:ShowAllLogs(false, true)
		assert(shown:find("drop kept", 1, true) and not shown:find("an older session", 1, true), "the window shows this session")
		core:ShowAllLogs(true, true)
		assert(shown:find("drop kept", 1, true) and shown:find("an older session", 1, true), "all shows the saved sessions too")
		SlashCmdList.BOLTGRIP("log clear")
		assert(not shown:find("drop kept", 1, true) and not shown:find("an older session", 1, true) and shown:find("session client=", 1, true)
			and #saved.log == 0, "after a clear: " .. shown)
		core:OnLuaError("broke", "Interface/AddOns/Alpha/Core.lua:1: x")
		assert(LogText():find("state key=F", 1, true), "a fault after a clear lost the settings beside it")
		core:ShowText("Other", "report", true)
		SlashCmdList.BOLTGRIP("log clear")
		assert(shown == "report", "another window's text is replaced")
	end)

	-- Fails if memory, a walk of every addon in one frame, is read in play or in a player's build.
	it("memory is read once, at a working build's logout", function()
		for _, version in ipairs({ "1.0.0", "1.0.0-beta.1", "@project-version@" }) do
			local reads, kept = 0, { UpdateAddOnMemoryUsage, GetAddOnMemoryUsage }
			UpdateAddOnMemoryUsage = function() reads = reads + 1 end
			GetAddOnMemoryUsage = function() return 101.4 end
			local frames, tk = Watched(version)
			local saved = {}
			tk:StartLog(tk:RegisterModule("Alpha"), saved, {})
			frames.fire("PLAYER_ENTERING_WORLD")
			local during = reads
			frames.fire("PLAYER_LOGOUT")
			UpdateAddOnMemoryUsage, GetAddOnMemoryUsage = kept[1], kept[2]
			local working = version == "@project-version@"
			assert(during == 0 and reads == (working and 1 or 0), version .. ": " .. during .. " in play, " .. reads .. " in all")
			assert((saved.log[1]:find("memory own_kb=101 all_lua_mb=", 1, true) ~= nil) == working, saved.log[1])
		end
	end)

	-- Fails if a clean move is written, or a tainted one is not.
	it("a pad move is written only when the cursor is tainted", function()
		NewClient()
		local hooked, realCVar, realDate = nil, C_CVar, date
		EventUtil.ContinueOnAddOnLoaded = function(addon, callback) if addon == "Blizzard_GamepadSmartNavigation" then callback() end end
		hooksecurefunc = function(t, name, fn) if t == SmartNavigation and name == "HandleNavigationInput" then hooked = fn end end
		SmartNavigation, SMART_NAV_INPUT_DIRECTION = {}, { UP = 1, DOWN = 2 }
		C_CVar = { GetCVar = function() end, SetTempCVar = function() end }
		date = function() return "" end
		Load(CURRENT)
		local tk = LoadWork("Alpha")
		tk:StartLog(tk:RegisterModule("Alpha"), {}, {})
		local lines, tainted = LibStub("JigBoltgripToolkit-2.0").logs.Alpha.lines, false
		issecurevariable = function() if tainted then return false, "Tackletron" end return true end
		local button = { IsForbidden = function() return false end, GetDebugName = function() return "Row" end }
		local before = #lines
		hooked({ currentButton = button }, false, 1)
		local clean = #lines - before
		tainted = true
		hooked({ currentButton = button }, true, 1)
		hooked({ currentButton = button }, false, 1)
		local bad = lines[#lines]
		-- A button of the trade window: the client raises an error for any method but IsForbidden.
		local function Refuse() error("Attempt to access forbidden object from code tainted by an AddOn") end
		hooked({ currentButton = { IsForbidden = function() return true end, GetDebugName = Refuse } }, false, 2)
		local forbidden, written = lines[#lines], #lines - before
		issecurevariable, hooksecurefunc, SmartNavigation, SMART_NAV_INPUT_DIRECTION = nil, nil, nil, nil
		C_CVar, date = realCVar, realDate
		assert(clean == 0 and written == 2, "clean moves wrote " .. clean .. " lines, all moves " .. written)
		assert(bad == "pad move dir=UP to=Row cursor=tainted tainted_by=Tackletron", "a tainted move: " .. tostring(bad))
		assert(forbidden == "pad move dir=DOWN to=forbidden cursor=tainted tainted_by=Tackletron", "a forbidden button: " .. tostring(forbidden))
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

	-- Fails if the closed vendor window still redraws with each bag change while a module wants it quiet, stays deaf once it is
	-- open, or if an event another addon stopped is started for it (Grab-o-Matic v0.1.0-beta.1 has hooks of its own).
	it("the closed vendor window hears no bag change while a module wants that, and hears them again once open", function()
		NewClient()
		Load(CURRENT)
		local hooks, events, wants = { OnHide = {}, OnShow = {} }, { BAG_UPDATE = "any", UNIT_INVENTORY_CHANGED = "player" }, {}
		MerchantFrame = {
			HookScript = function(_, name, fn) table.insert(hooks[name], fn) end,
			IsEventRegistered = function(_, event) return events[event] ~= nil end,
			UnregisterEvent = function(_, event) events[event] = nil end,
			RegisterEvent = function(_, event) events[event] = "any" end,
			RegisterUnitEvent = function(_, event, unit) events[event] = unit end,
		}
		local function Heard(script)
			for _, fn in ipairs(hooks[script]) do fn(MerchantFrame) end
			return tostring(events.BAG_UPDATE) .. " " .. tostring(events.UNIT_INVENTORY_CHANGED)
		end
		for _, addon in ipairs({ "Alpha", "Beta" }) do
			local tk, module = StartAddon(addon, addon:lower())
			tk:QuietVendor(module, function() return wants[addon] end)
		end
		local got = { Heard("OnHide"), Heard("OnShow") }
		wants.Beta = true
		got[3], got[4] = Heard("OnHide"), Heard("OnShow")
		events.BAG_UPDATE = nil
		got[5], got[6] = Heard("OnHide"), Heard("OnShow")
		MerchantFrame = nil
		local text = table.concat(got, ", ")
		assert(text == "any player, any player, nil nil, any player, nil nil, nil player", text)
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
		local fields = LibStub("JigBoltgripToolkit-2.0"):ScanTaint()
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
		local fields = LibStub("JigBoltgripToolkit-2.0"):ScanTaint()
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
		local ok, fields = pcall(LibStub("JigBoltgripToolkit-2.0").ScanTaint)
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
		local fields = LibStub("JigBoltgripToolkit-2.0"):ScanTaint()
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

	-- Fails if the kit's log line drifts from logfmt: key order, quoting, nil, booleans, the ms rounding, a count or a secret value.
	it("the kit writes logfmt lines", function()
		NewClient()
		Load(CURRENT)
		local tk = LoadWork("Alpha")
		local line = tk.LogLine("list shown", "id", 171, "name", "Mana Well", "kept", true, "gone", nil, "ms", 1.44, "tiny_ms", 0.044,
			"rate", 2.5, "big", 1795795181)
		assert(line == 'list shown id=171 name="Mana Well" kept=true gone=- ms=1.4 tiny_ms=0.04 rate=2.5 big=1795795181',
			"the kit writes logfmt lines: " .. line)
		line = tk.LogLine("counts", "items", 2, "over_50ms", 1, "max_ms", 2)
		assert(line == "counts items=2 over_50ms=1 max_ms=2.0", "a count reads as a time: " .. line)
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
			-- Blizzard's ignores a modify predicate, and leaves a setting with no default alone (Blizzard_Setting.lua).
			function setting:SetValueToDefault()
				if self:GetDefaultValueDerived() == nil then return false end
				self:SetValue(self:GetDefaultValueDerived())
				return true
			end
			function setting:NotifyUpdate() if self.callback then self.callback(self, self:GetValueDerived()) end end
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
				{ kind = "checkbox", key = "pick", label = "Pick Things", tooltip = "t", default = true, note = "Why.",
					lines = { { label = "Target", description = "You wave at %s." }, { label = "No Target", description = "You wave." } } },
				{ kind = "choice", key = "kind", label = "Kind", tooltip = "t", default = 1, under = "pick",
					values = { { value = 1, label = "One" }, { value = 2, label = "Two" } } },
			} },
			{ heading = "Thing Sources", place = "sources", rows = {
				{ kind = "choice", key = "level", label = "Thing Sources", default = 1,
					values = tk:SourceChoices({ self = "Only track things you find yourself." }) },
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
	-- Fails if a working build's section is not the very last on the page, after Commands, or a player's build may show one.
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
		C_AddOns.GetAddOnMetadata = function(_, field) return field == "Version" and "1.0.0" or nil end
		local ok = pcall(tk.BuildOptions, tk, tk:RegisterModule("ZetaReleased"), {}, { { heading = "Working Build", place = "working", rows = {} } })
		C_AddOns.GetAddOnMetadata = metadata
		assert(not ok, "a player's build refuses a working section")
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
			{ kind = "choice", key = "late", label = "Late Sources", default = 1, values = tk:SourceChoices({ self = "Only track things you find yourself." }) } } } })
		assert(not choiceSecond, "a sources section starts with its source choice")
	end)
	-- Fails if hand-built source choices pass, a level beyond Self Found and Friends is offered, or a sentence is not the module's own.
	it("source choices come only from the kit, Self Found and Friends, in the module's sentences", function()
		local handBuilt = pcall(tk.BuildOptions, tk, m, {}, { { heading = "Hand Sources", place = "sources", rows = {
			{ kind = "choice", key = "hand", label = "Hand Sources", default = 1, values = { { value = 1, label = "Self Found", description = "Mine." } } } } } })
		local alone = tk:SourceChoices({ self = "Only track fish you find yourself." })
		local both = tk:SourceChoices({ self = "Only track recipes you find yourself.",
			friends = "Track recipes you, your party, your guild and your friends find.", public = "Track recipes people link in chat." })
		assert(not handBuilt and #alone == 1 and alone[1].description == "Only track fish you find yourself."
			and #both == 2 and both[1].value == 1 and both[1].description == "Only track recipes you find yourself."
			and both[2].value == 2 and both[2].description == "Track recipes you, your party, your guild and your friends find.", "the choices")
		assert(not pcall(tk.SourceChoices, tk, { self = "Only track fish you find yourself.", friends = true }), "a sentence is missing")
	end)
	it("a setting is named after the addon and saved under its key", function()
		assert(registered.record.variable == "Delta_record" and registered.record.varType == "boolean" and registered.mode.varType == "number",
			"a setting is named after the addon and saved under its key")
	end)
	-- Fails if a tooltip's parts run together: Blizzard sets a blank line above each option and above its extra line, the
	-- option's name in white and the extra line in green (Blizzard_Settings.lua, CreateOptionsInitTooltip).
	it("a tooltip is laid out as Blizzard's, with a blank line above each option and above the note", function()
		assert(made.record.tooltip == "t\n\n<green>Why.</green>", tostring(made.record.tooltip))
		assert(made.pick.tooltip == "t\n\n<white>Target</white>: You wave at %s.\n\n<white>No Target</white>: You wave.\n\n<green>Why.</green>",
			tostring(made.pick.tooltip))
		assert(made.mode.tooltip == "t\n\n<white>One</white>: The first.", tostring(made.mode.tooltip))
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
	-- Fails if the rows an addon's Enable checkbox turns off are indented, or a row under one of them stays live once the
	-- addon is off: guild repairs could be changed with Grab-o-Matic turned off.
	it("rows under Enable grey in line with it, and what is under them greys with it too", function()
		local golf = tk:RegisterModule("Golf")
		tk:BuildOptions(golf, {}, { { place = "lead", rows = {
			{ kind = "checkbox", key = "enabled", label = "Enable Golf", tooltip = "t", default = true },
			{ kind = "checkbox", key = "fix", label = "Fix", tooltip = "t", default = true, under = "enabled" },
			{ kind = "checkbox", key = "fixFirst", label = "Fix First", tooltip = "t", default = true, under = "fix" } } } })
		local function Live(row)
			for _, predicate in ipairs(row.predicates) do if not predicate() then return false end end
			return true
		end
		assert(not made.enabled.indented and not made.fix.indented and made.fixFirst.indented, "only the option's own option is indented")
		assert(Live(made.fix) and Live(made.fixFirst), "a row is grey while everything is on")
		-- An open page greys only by what a row listens for.
		assert(made.fix.variables[1] == "Golf_enabled" and #made.fix.variables == 1, "the row hears Enable")
		table.sort(made.fixFirst.variables)
		assert(table.concat(made.fixFirst.variables, ",") == "Golf_enabled,Golf_fix", table.concat(made.fixFirst.variables, ","))
		registered.enabled:SetValue(false)
		assert(not Live(made.fix) and not Live(made.fixFirst), "a row stays live with the addon off")
		registered.enabled:SetValue(true)
		registered.fix:SetValue(false)
		assert(Live(made.fix) and not Live(made.fixFirst), "a row follows only its own parents")
	end)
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
	-- Fails if a changed option goes unlogged, is logged before the module acted on it or as the slider's position, or the
	-- page's Defaults button, which reports every row, logs one that did not move.
	it("each option that changes is one log line, after the module's own handler", function()
		local owner, order = tk:RegisterModule("Foxtrot"), {}
		owner.log.beta = function(event, ...)
			local key, name, given, value = ...
			order[#order + 1] = table.concat({ event, key, name, given, tostring(value) }, " ")
		end
		local settings = tk:BuildOptions(owner, {}, { { heading = "Things", place = "features", rows = {
			{ kind = "checkbox", key = "loud", label = "Loud", tooltip = "t", default = true },
			{ kind = "choice", key = "mode", label = "Mode", tooltip = "t", default = "one",
				values = { { value = "one", label = "One" }, { value = "all", label = "All" } },
				onChange = function(value) order[#order + 1] = "told " .. value end } } } })
		settings.loud:SetValue(false)
		settings.mode:SetValue(2)
		settings.loud:SetValueToDefault()
		settings.loud:SetValueToDefault()
		local lines = table.concat(order, ", ")
		assert(lines == "setting changed key loud value false, told all, setting changed key mode value all, "
			.. "setting changed key loud value true", lines)
	end)
	-- One login of a character in an addon that shares its options. Returns the table the addon reads, its page's settings,
	-- the rows in order and every value the addon was told of, by key.
	local logins = 0
	local function Login(account, character, schema, beforePage)
		logins = logins + 1
		local owner = tk:RegisterModule("Own" .. logins)
		_G.OwnDB, _G.OwnChar = account, character
		local spec = schema or { schema = 1 }
		spec.character = "OwnChar"
		local db = tk:LoadSaved(owner, "OwnDB", spec)
		local saved, own = _G.OwnDB, _G.OwnChar
		_G.OwnDB, _G.OwnChar = nil, nil
		local options = tk:CharacterSettings(owner, db)
		if beforePage then beforePage(options) end
		local told = {}
		local function Tell(key) return function(value) told[key] = told[key] or {}; table.insert(told[key], value) end end
		buttons = {}
		local settings = tk:BuildOptions(owner, options, {
			{ heading = "Things", place = "features", rows = {
				{ kind = "choice", key = "mode", label = "Mode", tooltip = "t", default = "one", onChange = Tell("mode"),
					values = { { value = "none", label = "None" }, { value = "one", label = "One" }, { value = "all", label = "All" } } },
				{ kind = "checkbox", key = "loud", label = "Loud", tooltip = "t", default = true, onChange = Tell("loud") } } },
			{ heading = "Working Build", place = "working", rows = {
				{ kind = "checkbox", key = "probe", label = "Probe", tooltip = "t", default = false } } },
		})
		tk:RegisterCommands(owner, "own" .. logins, {})
		tk:FinishModule(owner)
		return { options = options, settings = settings, told = told, rows = buttons, account = saved, own = own }
	end
	setfenv(Login, G)
	-- Fails if one character's own options reach the account or another character, the first turn-on changes anything, or
	-- the addon is not told the values that moved, as its own values.
	it("a character with its own settings keeps them apart from the account's", function()
		local account, one, two = { schema = 1, loud = true, mode = "all" }, { schema = 1 }, { schema = 1 }
		local first = Login(account, one)
		first.settings.characterSettings:SetValue(true)
		assert(next(first.told) == nil and first.options.mode == "all" and first.options.loud == true, "turning it on changes no option")
		first.settings.loud:SetValue(false)
		first.settings.mode:SetValue(1)
		assert(first.options.loud == false and first.options.mode == "none", "the addon reads the character's")
		assert(account.loud == true and account.mode == "all", "the account's are not touched")
		local second = Login(account, two)
		assert(second.options.loud == true and second.options.mode == "all" and two.characterSettings == false, "another character has the account's")
		second.settings.loud:SetValue(false)
		second.settings.mode:SetValue(2)
		assert(account.loud == false and account.mode == "one" and one.settings.mode == "none", "and changes them")
		second.settings.mode:SetValue(3)
		local again = Login(account, one)
		assert(again.options.mode == "none" and again.settings.mode:GetValue() == 1, "the character's own are there at its next login")
		again.settings.characterSettings:SetValue(false)
		assert(again.options.mode == "all" and again.settings.mode:GetValue() == 3, "turning it off goes back to the account's")
		assert(#again.told.mode == 1 and again.told.mode[1] == "all" and again.told.loud == nil, "the addon hears only what moved, once")
		again.settings.characterSettings:SetValue(true)
		assert(again.options.mode == "none" and again.told.mode[2] == "none" and #again.told.mode == 2, "and its own are kept for the next time")
	end)
	-- Fails if two characters with their own settings share them.
	it("two characters each keep their own", function()
		local account, one, two = { schema = 1, mode = "all" }, { schema = 1 }, { schema = 1 }
		for value, character in ipairs({ one, two }) do
			local login = Login(account, character)
			login.settings.characterSettings:SetValue(true)
			login.settings.mode:SetValue(value)
		end
		assert(one.settings.mode == "none" and two.settings.mode == "one" and account.mode == "all")
	end)
	-- Fails if an account step reads a character's value, or a character's own step cannot reach its kept one.
	it("a step for the account sees the account's values while a character has its own", function()
		local account, one = { schema = 1, old = "all" }, { schema = 1, characterSettings = true, settings = { old = "none" } }
		local login = Login(account, one, { schema = 2,
			migrations = { [2] = function(db) db.mode, db.old = db.old, nil end },
			characterMigrations = { [2] = function(own) own.settings.mode, own.settings.old = own.settings.old, nil end } })
		assert(login.account.mode == "all" and login.account.old == nil)
		assert(login.options.mode == "none" and login.own.settings.old == nil)
	end)
	-- Fails if a write lands in the account's set because the character's has no value yet: before the page is built for an
	-- option added since, or after one is cleared.
	it("a write while a character has its own never reaches the account", function()
		local account = { schema = 1, loud = false, mode = "all" }
		local login = Login(account, { schema = 1, characterSettings = true }, nil, function(options)
			assert(options.loud == false, "a read gives the account's")
			options.loud = true
		end)
		assert(account.loud == false and login.own.settings.loud == true)
		login.options.mode = nil
		login.settings.mode:SetValueToDefault()
		login.settings.mode:SetValue(1)
		assert(account.mode == "all" and login.own.settings.mode == "none")
	end)
	-- Fails if a sharing level no longer offered is put right only in the set in use.
	it("a sharing level not offered is put right in both sets", function()
		local owner = tk:RegisterModule("OwnLevel")
		_G.OwnDB, _G.OwnChar = { schema = 1, sourceLevel = 0 }, { schema = 1, settings = { sourceLevel = 0 } }
		local db, own = tk:LoadSaved(owner, "OwnDB", { schema = 1, character = "OwnChar" })
		_G.OwnDB, _G.OwnChar = nil, nil
		tk:SourceRows(owner, tk:CharacterSettings(owner, db), { label = "Track Things From",
			self = "Only track things you find yourself.", friends = "Track things you, your party, your guild and your friends find." })
		assert(db.sourceLevel == 1 and own.settings.sourceLevel == 1, tostring(own.settings.sourceLevel))
	end)
	-- Fails if an account with no saved values has nothing to go back to: Blizzard's panel fails on a setting with no value.
	it("the account has every checkbox's value to go back to, and an unset choice stays unset", function()
		local login = Login({ schema = 1 }, { schema = 1, characterSettings = true, settings = { loud = false, mode = "all" } })
		assert(login.account.loud == true and login.account.mode == nil)
		login.settings.characterSettings:SetValue(false)
		login.settings.characterSettings:SetValue(true)
		assert(login.told.loud[2] == false, "a value that is off is told too")
		login.settings.characterSettings:SetValue(false)
		assert(login.settings.loud:GetValue() == true and login.settings.mode:GetValue() == 2 and login.told.loud[1] == true)
		assert(login.account.mode == nil, "looking at a choice saves nothing")
	end)
	-- Fails if a choice the character never made follows a later change to the account's.
	it("a choice never made is the character's own from the turn-on", function()
		local account, one = { schema = 1 }, { schema = 1 }
		local first = Login(account, one)
		first.settings.characterSettings:SetValue(true)
		assert(next(first.told) == nil, "the default is no change")
		account.mode = "all"
		assert(Login(account, one).options.mode == "one")
	end)
	-- Fails if an option added later has no value of the character's own, or one whose row is gone is still read.
	it("an option added later starts from the account's, and one that is gone goes", function()
		local account = { schema = 1, loud = false, probe = false, gone = "account" }
		local login = Login(account, { schema = 1, characterSettings = true, settings = { mode = "all", gone = "own", probe = true } })
		assert(login.options.loud == false and login.options.mode == "all" and login.options.gone == "account" and login.options.probe == false)
		login.settings.loud:SetValue(true)
		login.settings.probe:SetValue(true)
		assert(account.loud == false and login.own.settings.gone == nil, "it is kept apart from then on")
		assert(account.probe == true and login.own.settings.probe == nil, "a working build's rows stay the account's")
	end)
	-- Fails if the Defaults button swaps the set in use, or resets the other one.
	it("the Defaults button resets the set in use and leaves the character's checkbox alone", function()
		for _, on in ipairs({ true, false }) do
			local login = Login({ schema = 1, loud = false }, { schema = 1, characterSettings = on, settings = { loud = false } })
			for _, setting in pairs(login.settings) do setting:SetValueToDefault() end
			assert(login.settings.characterSettings:GetValue() == on and login.options.loud == true)
			assert(login.account.loud == not on and login.own.settings.loud == on)
		end
	end)
	-- Fails if the row leaves the top of the page, takes a default or loses its type, or hides what is wrong with a lead block.
	it("the character's checkbox is first on the page, above the lead block's own rows", function()
		local login = Login({ schema = 1 }, { schema = 1 })
		assert(login.rows[1].checkbox == "characterSettings" and login.rows[2].header == "Things", "alone above the rest")
		assert(registered.characterSettings.varType == "boolean" and registered.characterSettings:GetDefaultValue() == nil)
		local owner = tk:RegisterModule("OwnLead")
		_G.OwnDB, _G.OwnChar = nil, nil
		local options = tk:CharacterSettings(owner, (tk:LoadSaved(owner, "OwnDB", { schema = 1, character = "OwnChar" })))
		_G.OwnDB, _G.OwnChar = nil, nil
		local function Build(lead)
			lead.place, lead.rows = "lead", { { kind = "checkbox", key = "enabled", label = "Enable", tooltip = "t", default = true } }
			buttons = {}
			return pcall(tk.BuildOptions, tk, owner, options, { lead })
		end
		assert(Build({}) and buttons[1].checkbox == "characterSettings" and buttons[2].checkbox == "enabled", "above the Enable checkbox")
		assert(not Build({ heading = "Lead" }) and not Build({ tooltip = "Never shown." }), "a headed lead block is still refused")
		assert(not pcall(tk.BuildOptions, tk, owner, {}, {}), "the page needs the table CharacterSettings returned")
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
		local level = tk:SourceRows(mf, {}, { self = "Alone.", friends = "Friends too.", label = "Track Things", shareNote = "Shared." })
		Foxtrot = {}
		tk:BuildOptions(mf, Foxtrot, { { heading = "Foxtrot Sources", place = "sources", rows = { level } } })
		local slider = made.sourceLevel
		local function Text(row) return type(row.tooltip) == "function" and row.tooltip() or row.tooltip end
		local function Changeable(row)
			for _, predicate in ipairs(row.predicates) do if not predicate() then return false end end
			return true
		end
		-- The whole text of a row with no tooltip of its own: a blank line above each stop, above the note and above the reason.
		local whole = "\n<white>Self Found</white>: Alone.\n\n<white>Friends</white>: Friends too.\n\n<green>Shared.</green>"
		assert(Changeable(slider) and Text(slider) == whole, tostring(Text(slider)))
		for _, case in ipairs({ { "disabled", { disabled = true }, RESTRICT_CHAT_MESSAGE_SUPPRESSED },
			{ "muted", { muted = true }, ERR_PARENTAL_CONTROLS_CHAT_MUTED }, { "age restricted minor", { age = "minor" }, "Minors" },
			{ "age restricted unverified", { age = "adult" }, "Verify your age" }, { "trial", { trial = true }, "No trials" },
			{ "veteran trial", { veteran = true }, "No trials" } }) do
			state = case[2]
			assert(Changeable(slider) and Text(slider) == whole .. "\n\n<red>" .. case[3] .. "</red>", case[1] .. ": the level row was greyed or gave no reason")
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
	it("a command's button says its help line with a period, then its note", function()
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
		assert(tips["/epsilon go"] == "Go.\n\n<green>Goes somewhere.</green>" and tips["/epsilon stop"] == "Stop.", tostring(tips["/epsilon go"]))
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
		UIParent = { CreateFontString = function() return { ClearAllPoints = function() end, SetPoint = function() end, SetText = function() end } end }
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
	-- Fails if the game's side of a line gets a line of its own, loses its grey or its parentheses, or shows without one.
	it("a line's notice ends it in grey parentheses", function()
		chat = {}
		local line = { noise = "sputters", report = "Lens lost %d times!", reportOne = "Lens lost!", notice = "The key must be enabled." }
		toolkit:Say({ title = "Plain" }, line, 2)
		toolkit:Say({ title = "Plain" }, line, 1)
		toolkit:Say({ title = "Plain" }, "hums", "Ready!", "not a notice")
		toolkit:Say({ title = "Plain" }, { noise = "hums", report = "Ready!" })
		assert(#chat == 4 and chat[1] == MARK .. " Boltgrip's Plain sputters. Lens lost 2 times! |cffbfbfbf(The key must be enabled.)|r", chat[1])
		assert(chat[2] == MARK .. " Boltgrip's Plain sputters. Lens lost! |cffbfbfbf(The key must be enabled.)|r", chat[2])
		assert(chat[3] == MARK .. " Boltgrip's Plain hums. Ready!" and chat[4] == chat[3], chat[4])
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
		local one, two = toolkit:NewModule("One"), toolkit:NewModule("Two")
		toolkit:TimeMs(one, "build", 4); toolkit:TimeMs(one, "build", 2); toolkit:TimeMs(two, "scan", 1)
		local lines = toolkit:TimingLines(one)
		assert(#lines == 1 and lines[1]:find("runs=2", 1, true) ~= nil
			and lines[1]:find("max_ms=4.0", 1, true) ~= nil and #toolkit:TimingLines(two) == 1,
			"timings are kept per module")
	end)

	-- Fails if a full log loses its order, its newest lines or the first, which says what build and session it is.
	local module, freshLog, freshCore, fresh
	it("a full log keeps its first line and the newest, in order, never more than its cap", function()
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
		module = toolkit:NewModule("Logger")
		local realCreateFrame = CreateFrame
		CreateFrame = function()
			local frame = { RegisterEvent = function() end, UnregisterAllEvents = function() end }
			frame.SetScript = function(self, _, fn) self.script = fn end
			return frame
		end
		toolkit:StartLog(module, {})
		CreateFrame = realCreateFrame
		local core = LibStub("JigBoltgripToolkit-2.0")
		local cap, trim = tonumber(source:match("WORKING_LINES, PLAYER_LINES, LOG_TRIM = %d+, (%d+)")), tonumber(source:match("LOG_TRIM = %d+, %d+, %d+, (%d+)"))
		local lines, most = core.logs.Logger.lines, 0
		local first = lines[1]
		for index = #lines + 1, cap + 1 do
			core:Log(module, "line " .. index, true)
			most = math.max(most, #lines)
		end
		assert(first:find(" session client=", 1, true) and lines[1] == first and most == cap and #lines == cap + 1 - trim,
			("first %s, most %d, now %d"):format(tostring(lines[1]), most, #lines))
		assert(lines[2] == "line " .. (trim + 2) and lines[#lines] == "line " .. (cap + 1), lines[2] .. " to " .. lines[#lines])
	end)
	-- Fails if a module that started a log is not logging, or its events don't reach it.
	local otherLog, seen
	it("every module that starts a log is logging, and gets its own events", function()
		seen = {}
		local other = toolkit:NewModule("Other")
		local realCreateFrame, listener = CreateFrame, nil
		CreateFrame = function()
			local frame = { UnregisterAllEvents = function() end }
			frame.RegisterEvent = function(self, event) if event == "LOOT_READY" then listener = self end end
			frame.SetScript = function(self, _, fn) self.script = fn end
			return frame
		end
		toolkit:StartLog(other, {}, { working = { LOOT_READY = function(slot) seen[#seen + 1] = slot end } })
		otherLog = LibStub("JigBoltgripToolkit-2.0").logs.Other
		CreateFrame = realCreateFrame
		listener.script(listener, "LOOT_READY", 7)
		assert(LibStub("JigBoltgripToolkit-2.0"):IsLogging(other) and seen[1] == 7,
			"every module that starts a log is logging, and gets its own events")
	end)
	-- Fails if a log's own handler is left out of its frame's sum, so a slow frame line could not name the log's work.
	it("times a log's handlers toward their frame, by event", function()
		local other, counted = toolkit:NewModule("Timed"), {}
		local realCreateFrame, realFrameWork, listener = CreateFrame, toolkit.FrameWork, nil
		CreateFrame = function()
			local frame = { UnregisterAllEvents = function() end }
			frame.RegisterEvent = function(self, event) if event == "LOOT_READY" then listener = self end end
			frame.SetScript = function(self, _, fn) self.script = fn end
			return frame
		end
		toolkit:StartLog(other, {}, { working = { LOOT_READY = function() error("bag") end } })
		CreateFrame = realCreateFrame
		toolkit.FrameWork = function(_, whose, name) if whose == other then counted[#counted + 1] = name end end
		local ok, problem = pcall(listener.script, listener, "LOOT_READY")
		toolkit.FrameWork = realFrameWork
		assert(ok, tostring(problem))
		assert(counted[1] == "log LOOT_READY" and #counted == 1, "the handler's time is counted once, by its event, even when it fails")
	end)
	-- Errors and blocks go once, to the module the stack names, not to every log, and not to whichever module's kit
	-- copy the game blamed (the Deck, 2026-11-27: AutoOmniadjustor blamed for kit code).
	local function Holds(log, text)
		for _, line in ipairs(log.lines) do if line:find(text, 1, true) then return true end end
		return false
	end
	it("an error goes once, to the module whose own file is in its stack", function()
		fresh = toolkit:NewModule("Fresh")
		toolkit:StartLog(fresh, {})
		local core = LibStub("JigBoltgripToolkit-2.0")
		freshLog, freshCore = core.logs.Fresh, core
		core:OnLuaError("boom one", "Interface/AddOns/Other/Libs/JigBoltgripToolkit/JigBoltgripToolkit.lua:10: in x\n"
			.. "Interface/AddOns/Fresh/Core.lua:42: in y")
		assert(Holds(freshLog, "lua error message=\"boom one\" owner=Fresh") and not Holds(otherLog, "boom one") and not Holds(core.logs.Logger, "boom one"),
			"an error goes once, to the module whose own file is in its stack")
	end)
	-- Fails if an addon is blamed for a library it holds that another addon's code ran (one copy serves them all), or a
	-- toolkit module for an error further up its stack in another addon.
	it("a library's frame names nobody, and an error is the first addon's on its stack", function()
		local core = LibStub("JigBoltgripToolkit-2.0")
		core:OnLuaError("in a library", "Interface/AddOns/Other/Libs/AceComm-3.0/AceComm-3.0.lua:5: in x\nInterface/AddOns/Fresh/Core.lua:42: in y")
		assert(Holds(freshLog, 'message="in a library" owner=Fresh') and not Holds(otherLog, "in a library"), "the library's holder was blamed")
		core:OnLuaError("their fault", "Interface/AddOns/Overlay/Loot.lua:5: in x\nInterface/AddOns/Fresh/Core.lua:42: in y")
		assert(not Holds(freshLog, 'message="their fault" owner=Fresh') and Holds(core.logs[core.logOrder[1]], 'message="their fault" owner=unknown blamed=- stack_addon=Overlay'),
			"another addon's error was ours")
		-- What set off a block can lie under the code that was refused.
		debugstack = function() return "Interface/AddOns/Overlay/Loot.lua:5: in x\nInterface/AddOns/Fresh/Core.lua:42: in y" end
		core:OnBlocked("ADDON_ACTION_BLOCKED", "Overlay", "Under()")
		debugstack = function() return "" end
		assert(Holds(freshLog, "call=Under() owner=Fresh"), "a block with ours on its stack is ours")
	end)
	it("an error through kit code only goes to the module whose copy ran it, tagged as the kit's", function()
		LibStub("JigBoltgripToolkit-2.0"):OnLuaError("boom two", "Interface/AddOns/Other/Libs/JigBoltgripToolkit/Work.lua:10: in x")
		assert(Holds(otherLog, "message=\"boom two\" owner=kit copy=Other") and not Holds(freshLog, "boom two"),
			"an error through kit code only goes to the module whose copy ran it, tagged as the kit's")
		-- The kit's hook ran in another addon's call.
		LibStub("JigBoltgripToolkit-2.0"):OnLuaError("boom three", "Interface/AddOns/Other/Libs/JigBoltgripToolkit/JigBoltgripToolkit.lua:10: in x\n"
			.. "Interface/AddOns/Overlay/Chat.lua:5: in y")
		assert(Holds(otherLog, "message=\"boom three\" owner=kit copy=Other"), "the kit's own error was taken for the addon's that called")
		local kitFrame = "Interface/AddOns/Other/Libs/JigBoltgripToolkit/JigBoltgripToolkit.lua:10: in x\n"
		LibStub("JigBoltgripToolkit-2.0"):OnLuaError("boom four", "Interface/AddOns/Overlay/Libs/Queue/Queue.lua:5: in y\n" .. kitFrame
			.. "Interface/AddOns/Overlay/Chat.lua:5: in z")
		assert(Holds(otherLog, "message=\"boom four\" owner=kit copy=Other"), "a library the kit called hid the kit")
		LibStub("JigBoltgripToolkit-2.0"):OnLuaError("boom five", kitFrame .. "Interface/AddOns/Overlay/Chat.lua:5: in z\n"
			.. "Interface/AddOns/Fresh/Core.lua:42: in w")
		assert(Holds(otherLog, "message=\"boom five\" owner=kit copy=Other") and not Holds(freshLog, "boom five"), "an addon below another's was blamed")
	end)
	-- Fails if an error in an update, one a frame, pushes everything else out of the log, or keeps a surname.
	it("a repeated error is one report and a count that doubles, and a name loses both its parts", function()
		local core, clock, name = LibStub("JigBoltgripToolkit-2.0"), GetTime, UnitName
		GetTime = function() return 7000 end
		UnitName = function() return "Corvus", "Nightfall" end
		for _ = 1, 40 do core:OnLuaError("loop broke", "Interface/AddOns/Fresh/Core.lua:9: in x") end
		local full, again = 0, 0
		for _, line in ipairs(freshLog.lines) do
			if line:find('lua error message="loop broke"', 1, true) then full = full + 1 end
			if line:find("lua error again count=", 1, true) then again = again + 1 end
		end
		local scrubbed = core.Scrub("Corvus Nightfall broke")
		GetTime, UnitName = clock, name
		assert(full == 1 and again == 5, ("full=%d again=%d"):format(full, again))
		assert(scrubbed == "me me broke", scrubbed)
	end)
	-- Fails if an error whose words change each time adds a count that stays for the session, or if clearing them ends one that
	-- still goes on.
	it("a burst that has ended is dropped as the next begins", function()
		local core, clock, now = LibStub("JigBoltgripToolkit-2.0"), GetTime, 8000
		GetTime = function() return now end
		for index = 1, 30 do
			now = now + 4
			core:OnLuaError("row " .. index .. " broke", "Interface/AddOns/Fresh/Core.lua:9: in x")
			core:OnLuaError("steady broke", "Interface/AddOns/Fresh/Core.lua:9: in y")
		end
		GetTime = clock
		local kept, steady = 0, 0
		for _ in pairs(core.blockBursts) do kept = kept + 1 end
		for _, line in ipairs(freshLog.lines) do if line:find('lua error message="steady broke"', 1, true) then steady = steady + 1 end end
		assert(kept <= 4 and steady == 1, ("kept=%d steady=%d"):format(kept, steady))
	end)
	it("a block with no addon file in its stack goes to the module the game blamed", function()
		debugstack = function() return "" end
		LibStub("JigBoltgripToolkit-2.0"):OnBlocked("ADDON_ACTION_FORBIDDEN", "Fresh", "Thing()")
		assert(Holds(freshLog, "call=Thing() owner=Fresh source=game") and not Holds(otherLog, "Thing()"),
			"a block with no addon file in its stack goes to the module the game blamed")
	end)

	local function Lines(log, text)
		local n = 0
		for _, line in ipairs(log.lines) do if line:find(text, 1, true) then n = n + 1 end end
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
		local fullLines, counted, last = Lines(freshLog, "blocked event=ADDON_ACTION_BLOCKED addon=Fresh call=Burst()"),
			Lines(freshLog, "blocked again"), Holds(freshLog, "blocked again count=64 addon=Fresh call=Burst()")
		now = now + 60
		core:OnBlocked("ADDON_ACTION_BLOCKED", "Fresh", "Burst()")
		local after = Lines(freshLog, "blocked event=ADDON_ACTION_BLOCKED addon=Fresh call=Burst()")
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
		assert(Holds(otherLog, "call=OtherFault() owner=Other") and not Holds(freshLog, "OtherFault()"),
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
		assert(blocked and refused and Holds(otherLog, "call=Hidden() owner=Other source=game") and Holds(otherLog, "stack hidden by the game"),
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
		assert(not Holds(freshLog, "in_a_fight") and Holds(freshLog, "taint scan why=options_closed paths=8 capped=false")
			and Holds(freshLog, "by=Fresh:8")
			and Lines(freshLog, "taint scan path addon=Fresh times=1 path=GamepadSharedUtility.InputBindingManager.activeBindings.PAD") == 5
			and not Holds(freshLog, "taint scan path addon=Other"),
			table.concat(freshLog.lines, "\n", #freshLog.lines - 8))
	end)

	-- Fails if a client that hides its bindings from addons, as 1.60.2 does, gets "paths=0" or a bare field count: both read
	-- as bindings no addon wrote, when nobody looked.
	it("a scan says the gamepad's bindings are hidden, never that they are clean", function()
		local core = LibStub("JigBoltgripToolkit-2.0")
		local full, lockdown, secure = core.fullBuild, InCombatLockdown, issecurevariable
		core.fullBuild, InCombatLockdown, issecurevariable = true, function() return false end, function() return true end
		GamepadSharedUtility = { BindingStack = {} }
		core:WatchTaint("bindings_gone")
		local hidden = core:TaintReport()[1]
		GamepadSharedUtility = { InputBindingManager = {} }
		core:WatchTaint("bindings_back")
		local read = core:TaintReport()[1]
		GamepadSharedUtility = nil
		core.fullBuild, InCombatLockdown, issecurevariable = full, lockdown, secure
		local gone = table.concat(freshLog.lines, "\n"):match("(taint scan why=bindings_gone[^\n]*)")
		assert(gone == "taint scan why=bindings_gone bindings=hidden", gone)
		assert(Holds(freshLog, "taint scan why=bindings_back paths=0"), "a table that can be read is counted")
		assert(hidden == "tainted fields count=0 capped=false bindings=hidden", hidden)
		assert(read == "tainted fields count=0 capped=false bindings=read", read)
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
		local kit = LoadWork("Alpha")
		kit:StartLog(kit:RegisterModule("Alpha"), {}, {})
		local scanLog = LibStub("JigBoltgripToolkit-2.0").logs.Alpha
		C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
		if closed then closed() end
		for _, frame in ipairs(frames) do
			if frame.events.GAME_PAD_ACTIVE_CHANGED then
				for flip = 1, 6 do frame.script(frame, "GAME_PAD_ACTIVE_CHANGED", flip % 2 == 0) end
			end
		end
		for _, fn in ipairs(timers) do fn() end
		CreateFrame, C_Timer, C_CVar, InCombatLockdown = makeFrame, timer, cvar, lockdown
		assert(Lines(scanLog, "taint scan why=options_closed") == 1 and Lines(scanLog, "taint scan why=device_changed") == 1,
			table.concat(scanLog.lines, "\n"))
	end)

	-- A full build on a client of its own, with what it made: fire(event, ...) reaches its listener.
	local function FullBuild(body)
		NewClient()
		local kept = { CreateFrame = CreateFrame, C_Timer = C_Timer, C_CVar = C_CVar, InCombatLockdown = InCombatLockdown,
			hooksecurefunc = hooksecurefunc, GetTime = GetTime, debugstack = debugstack }
		local frames, makeFrame, client = {}, CreateFrame, { now = 500 }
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
			kit:StartLog(kit:RegisterModule("Alpha"), {}, {})
			client.core, client.kit = LibStub("JigBoltgripToolkit-2.0"), kit
			client.log = client.core.logs.Alpha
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
		assert(ok, tostring(problem) .. "\n" .. table.concat(client.log and client.log.lines or {}, "\n"))
	end

	setfenv(FullBuild, G)

	-- Fails if a refusal after the session's first goes unlogged, a run of them fills the log, or the bindings are not
	-- looked at after one, or are looked at in the fight and not as it ends.
	it("each burst of refused interface actions is logged, and the bindings are looked at once the fight ends", function()
		FullBuild(function(client)
			client.fighting = true
			for _ = 1, 20 do DisplayInterfaceActionBlockedMessage() end
			assert(Lines(client.log, "interface blocked text=refused") == 1 and Lines(client.log, "interface blocked again") == 4, "one burst")
			assert(Lines(client.log, "taint scan") == 0, "no scan in the fight")
			client.fighting = false
			client.fire("PLAYER_REGEN_ENABLED")
			client.fire("PLAYER_REGEN_ENABLED")
			assert(Lines(client.log, "taint scan why=interface_blocked") == 1, "one scan as the fight ends")
			client.now = client.now + 60
			client.stack = "[Interface/AddOns/Blizzard_Game/Mainline/EventImplementation.lua]:377: in function 'HandleActionBlocked'"
			DisplayInterfaceActionBlockedMessage()
			client.core:OnInterfaceBlocked("refused", "") -- an older copy's hook on the chat line
			assert(Lines(client.log, "interface blocked") == 5, "a blocked call's own message, or its chat line, is not a refusal")
			client.stack = "[Interface/AddOns/Blizzard_GamepadSmartNavigation/SecureHelper.lua]:77: in function 'x'"
			DisplayInterfaceActionBlockedMessage()
			assert(Lines(client.log, "interface blocked text=refused") == 2 and Lines(client.log, "taint scan why=interface_blocked") == 2,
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
			assert(Holds(client.log, "interface blocked text=refused owner=unknown blamed=- stack_addon=Overlay"),
				table.concat(client.log.lines, "\n"))
			assert(client.bottom and client.bottom > 0, "the stack's bottom is kept")
			client.now = client.now + 60
			client.stack = "[Interface/AddOns/Blizzard_GamepadSmartNavigation/SecureHelper.lua]:19: in function 'x'"
			DisplayInterfaceActionBlockedMessage()
			assert(Holds(client.log, "interface blocked text=refused owner=unknown blamed=- stack_addon=-"), "Blizzard alone names no addon")
			client.now = client.now + 60
			client.stack = "[Interface/AddOns/Overlay/Loot.lua]:33: in function 'func'\n[Interface/AddOns/Alpha/Core.lua]:5: in function 'w'"
			DisplayInterfaceActionBlockedMessage()
			assert(Holds(client.log, "interface blocked text=refused owner=Alpha"), "ours on the stack is the owner")
		end)
	end)

	-- Fails if whoever is testing has to press a key for a fault or a test step, if a run of them freezes the game with a
	-- picture each, if a fight gets one, or if a player's build takes any.
	it("a working build takes the picture itself, a few at most and none in a fight", function()
		local taken = 0
		FullBuild(function(client)
			Screenshot = function() taken = taken + 1 end
			local function Break(text) client.core:OnLuaError(text, "Interface/AddOns/Alpha/Core.lua:1: x") end
			Break("one")
			assert(taken == 1 and Lines(client.log, "picture why=lua_error count=1 frame_ms=") == 1, table.concat(client.log.lines, "\n"))
			Break("two")
			assert(taken == 1 and Lines(client.log, "picture skipped why=lua_error reason=just_taken") == 1, "a picture for each of a run")
			client.now, client.fighting = client.now + 10, true
			Break("three")
			assert(taken == 1 and Lines(client.log, "reason=fight") == 1, "a picture in a fight")
			client.fighting = false
			client.fire("ADDON_ACTION_BLOCKED", "Alpha", "Thing()")
			assert(taken == 2 and Lines(client.log, "picture why=blocked") == 1, "no picture of a block")
			local alpha = client.log.module
			client.kit:PictureWhen(alpha, { { "al-focus", "loot closed", focus = true, bag = 2 }, { "al-end", "work done" } })
			alpha.log.working("loot closed", "bag", 2, "focus", false)
			alpha.log.working("loot opened", "bag", 2, "focus", true)
			assert(Lines(client.log, "al-focus") == 0, "a picture of another moment")
			alpha.log.working("loot closed", "bag", 2, "focus", true)
			assert(taken == 2 and Lines(client.log, "picture skipped why=al-focus reason=just_taken") == 1, "the gap does not hold a step's picture")
			-- The fight starts between the line and its picture.
			local frame
			C_Timer = { After = function(_, fn) frame = fn end }
			client.now = client.now + 10
			alpha.log.working("loot closed", "bag", 2, "focus", true)
			client.core:TakePicture(alpha, "same frame")
			assert(Lines(client.log, 'why="same frame" reason=just_taken') == 1, "two pictures in one frame")
			client.fighting = true
			frame()
			assert(taken == 2 and Lines(client.log, "picture skipped why=al-focus reason=fight") == 1, "a picture in a fight that had just begun")
			client.fighting, C_Timer = false, { After = function(_, fn) fn() end }
			for _ = 1, 2 do
				client.now = client.now + 10
				alpha.log.beta("loot closed", "bag", 2, "focus", true)
			end
			assert(taken == 3 and Lines(client.log, "picture why=al-focus") == 1, "a step held back once is lost, or taken twice")
			for _ = 1, 30 do
				client.now = client.now + 10
				client.core:TakePicture(alpha, "more")
			end
			assert(taken == 20, "no end to a session's pictures")
			client.log.tester, taken, client.core.pictures.count = true, 0, 0
			client.now = client.now + 10
			client.core:TakePicture(alpha, "a player's")
			assert(taken == 0, "a player's build took a picture")
		end)
	end)

	-- Fails if an older copy's listener, which hears the NPC windows too, has one read as a blocked action.
	it("an older copy's other events are not blocks", function()
		FullBuild(function(client)
			local before = #client.log.lines
			local listener = client.core.blockedListener
			listener.script(listener, "TRAINER_SHOW")
			listener.script(listener, "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 7)
			assert(#client.log.lines == before, table.concat(client.log.lines, "\n", before + 1))
			listener.script(listener, "ADDON_ACTION_BLOCKED", "Alpha", "Thing()")
			assert(Holds(client.log, "blocked event=ADDON_ACTION_BLOCKED addon=Alpha call=Thing()"), "a block was not heard")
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

	-- A release's module on a name of its own, so its record and its log are new.
	local shipped = 0
	local function Shipped(title)
		shipped = shipped + 1
		local realMetadata = C_AddOns.GetAddOnMetadata
		C_AddOns.GetAddOnMetadata = function(_, field) return field == "Title" and (title or "Tell") or field == "Version" and "1.0.0" or nil end
		local record = toolkit:NewModule("Shipped" .. shipped)
		C_AddOns.GetAddOnMetadata = realMetadata
		return record
	end
	setfenv(Shipped, G)
	-- What LoadSaved told the player, and the module's log once it started.
	local function LoadAndLog(tell, spec)
		chat = {}
		toolkit:LoadSaved(tell, "TellDB", spec)
		local told = table.concat(chat, " | ")
		toolkit:StartLog(tell, {})
		return told, table.concat(freshCore.logs[tell.addon].lines, "\n")
	end
	setfenv(LoadAndLog, G)

	-- Fails if a save from a newer build is rewritten: lowering its schema number makes the next upgrade run
	-- the migration steps again on migrated data (found in Tackletron and Buffulator).
	it("a save from a newer build is left unchanged, and the module runs on an empty copy", function()
		local newerSave = { schema = 9, kept = true }
		_G.NewerDB = newerSave
		local steps = {}
		local migrations = { [2] = function() steps[#steps + 1] = 2 end, [3] = function() steps[#steps + 1] = 3 end }
		local db = toolkit:LoadSaved(Shipped(), "NewerDB", { schema = 3, oldest = 1, defaults = { shown = true }, migrations = migrations })
		assert(_G.NewerDB == newerSave and newerSave.schema == 9 and newerSave.kept and #steps == 0
			and db ~= newerSave and db.shown and db.schema == 3,
			"a save from a newer build is left unchanged, and the module runs on an empty copy")
		_G.OlderDB = { schema = 1, kept = true }
		db = toolkit:LoadSaved(Shipped(), "OlderDB", { schema = 3, oldest = 1, migrations = migrations })
		assert(db == _G.OlderDB and db.schema == 3 and db.kept and table.concat(steps, ",") == "2,3", "an older save runs each later step in order")
	end)

	-- Fails if a per-character table is migrated only when the account's own schema moves: the first character to log
	-- in raised the account's number and every other character's table was read as current.
	it("a character table runs the steps above its own schema number", function()
		local steps = {}
		_G.CharRunDB, _G.CharRunChar = { schema = 2 }, { schema = 1, keep = true }
		local _, characterDb = toolkit:LoadSaved(Shipped(), "CharRunDB", { schema = 2, oldest = 1, character = "CharRunChar",
			migrations = {}, characterMigrations = { [2] = function(character) steps[#steps + 1] = character.keep end } })
		assert(#steps == 1 and steps[1] and characterDb.schema == 2, "the character table ran its own step 2")
	end)

	-- Fails if an account step cannot move a character's options to the account: it gets the table of the character logged in.
	it("an account step gets the character's table", function()
		_G.MoveDB, _G.MoveChar = { schema = 1 }, { schema = 1, options = { shown = false } }
		local db, characterDb = toolkit:LoadSaved(Shipped(), "MoveDB", { schema = 2, oldest = 1, character = "MoveChar",
			migrations = { [2] = function(account, character) account.options, character.options = character.options, nil end } })
		_G.MoveDB, _G.MoveChar = nil, nil
		assert(db.options.shown == false and characterDb.options == nil and characterDb.schema == 2, "the options moved")
	end)

	-- Fails if a newer build's save is touched or shared, or the player and the log are not told it was held.
	it("a newer build's save is left unchanged and held, and the log says why", function()
		_G.TellDB = { schema = 9 }
		local tell = Shipped()
		local told, text = LoadAndLog(tell, { schema = 2 })
		local schema = _G.TellDB.schema
		_G.TellDB = nil
		assert(schema == 9 and tell.savedHeld == "newer" and told:find("Tell is out of date. Update it to use your saved data.", 1, true),
			"the player was told: " .. told)
		assert(text:find("saved held reason=newer sharing=false", 1, true), "the release's log: " .. text)
	end)

	-- Fails if a save the steps cannot bring up is used, runs a step, stops the module sharing or is told again at the next
	-- login: one from before the oldest shape the steps reach, one with no number, or one that is not a table. The account and
	-- the character are each judged and named.
	for _, case in ipairs({
		{ account = "damaged", why = "account=unreadable character=-" },
		{ account = false, why = "account=unreadable character=-" },
		{ account = { schema = 1, kept = true }, why = "account=old character=-" },
		{ account = { kept = true }, why = "account=old character=-" },
		{ character = 7, why = "account=- character=unreadable" },
		{ account = "damaged", character = { schema = 1, kept = true }, why = "account=unreadable character=old" },
	}) do
		it("a save that can't be brought up is started again, told once: " .. case.why, function()
			local account, steps = { schema = 3, kept = "mine" }, 0
			if case.account ~= nil then account = case.account end
			_G.TellDB, _G.TellChar = account, case.character or { schema = 3, kept = "mine" }
			local function Step() steps = steps + 1 end
			local spec = { schema = 3, oldest = 2, defaults = { shown = true }, character = "TellChar", characterDefaults = { mine = true },
				migrations = { [2] = Step, [3] = Step }, characterMigrations = { [2] = Step, [3] = Step } }
			local tell = Shipped()
			local told, text = LoadAndLog(tell, spec)
			local db, characterDb = _G.TellDB, _G.TellChar
			chat = {}
			toolkit:LoadSaved(Shipped(), "TellDB", spec)
			local again = #chat
			_G.TellDB, _G.TellChar = nil, nil
			assert(steps == 0 and tell.savedHeld == nil and tell.saved == db and tell.characterSaved == characterDb, "after " .. steps .. " steps")
			assert(db.schema == 3 and db.shown and db.kept == (case.account == nil and "mine" or nil), "the account's table")
			assert(characterDb.schema == 3 and characterDb.mine and characterDb.kept == (case.character == nil and "mine" or nil), "the character's table")
			assert(told:find("Your Tell data has been reset.", 1, true) and again == 0,
				"the player was told: " .. told .. ", then " .. again .. " lines")
			assert(text:find("saved fresh " .. case.why, 1, true), "the release's log: " .. text)
		end)
	end

	-- Fails if an alt last played on an old beta is told the account's data was reset, or a reset account is not told of it.
	for _, case in ipairs({ { account = 1, said = true }, { account = 3, said = false } }) do
		it(("a module's own reset line is about the account's table (%s)"):format(case.said and "reset" or "kept"), function()
			_G.TellDB, _G.TellChar = { schema = case.account }, { schema = 1 }
			local told, text = LoadAndLog(Shipped(), { schema = 3, oldest = 2, character = "TellChar",
				fresh = { noise = "Whirr!", report = "The finds were reset." } })
			_G.TellDB, _G.TellChar = nil, nil
			assert((told:find("The finds were reset.", 1, true) ~= nil) == case.said, "the player was told: " .. told)
			assert(text:find("character=old", 1, true), "the release's log: " .. text)
		end)
	end

	it("a first login, and a save within the steps' reach, tell the player nothing", function()
		for _, account in ipairs({ {}, { schema = 2, kept = true }, { schema = 3, kept = true } }) do
			_G.TellDB = account
			local told, text = LoadAndLog(Shipped(), { schema = 3, oldest = 2 })
			assert(_G.TellDB.schema == 3 and _G.TellDB.kept == account.kept and told == "" and not text:find("saved fresh", 1, true), told .. text)
		end
		_G.TellDB = nil
		assert(LoadAndLog(Shipped(), { schema = 3 }) == "" and _G.TellDB.schema == 3, "no save at all")
		_G.TellDB = nil
	end)

	-- Fails if a character save that is not a table is replaced beside a newer account save: the two would pair data of two
	-- builds. The newer rule holds both, untouched.
	for _, case in ipairs({ { account = { schema = 9 }, character = "damaged" }, { account = "damaged", character = { schema = 9 } } }) do
		it(("a newer save beside one that is not a table holds both and touches neither (%s newer)"):format(
			type(case.account) == "table" and "account" or "character"), function()
			_G.TellDB, _G.TellChar = case.account, case.character
			local tell = Shipped()
			local told = LoadAndLog(tell, { schema = 2, character = "TellChar" })
			local account, character = _G.TellDB, _G.TellChar
			_G.TellDB, _G.TellChar = nil, nil
			assert(account == case.account and character == case.character and tell.savedHeld == "newer"
				and told:find("is out of date", 1, true) and not told:find("has been reset", 1, true), "held: " .. told)
			assert((case.account.schema or case.character.schema) == 9, "the newer save is untouched")
		end)
	end

	-- Fails if a module's own line for a held or a started-again save is not said in its voice, or is said for the other cause.
	it("a module's voiced line is told for its own cause", function()
		local spec = { schema = 2, newer = { noise = "whirs", report = "Newer." }, fresh = { noise = "clanks", report = "Fresh." } }
		for _, case in ipairs({ { { schema = 9 }, "whirs. Newer." }, { "damaged", "clanks. Fresh." } }) do
			_G.TellDB = case[1]
			local told = LoadAndLog(Shipped(), spec)
			assert(#chat == 1 and told:find("Boltgrip's", 1, true) and told:find(case[2], 1, true), "the player was told: " .. told)
		end
		_G.TellDB = nil
	end)

	-- Fails if a module that does not say how far back it reads loses a save: an older one runs the steps there are, and one with
	-- no number, from before the kit kept it, is current.
	it("without oldest no save is started again", function()
		local steps = {}
		local function Step(name) return function() steps[#steps + 1] = name end end
		_G.KeepDB, _G.KeepChar = { schema = 1, kept = true }, { kept = true }
		local db, characterDb = toolkit:LoadSaved(Shipped(), "KeepDB", { schema = 3, character = "KeepChar",
			migrations = { [3] = Step("account 3") }, characterMigrations = { [3] = Step("character 3") } })
		_G.KeepDB, _G.KeepChar = nil, nil
		assert(db.kept and characterDb.kept and db.schema == 3 and characterDb.schema == 3 and table.concat(steps, ",") == "account 3",
			"the steps run: " .. table.concat(steps, ","))
	end)

	-- Fails if a step that fails half way leaves a half-changed save: the next login would run it again on data it had moved.
	-- The character's save may already be current when an account step takes something out of it.
	for _, characterSchema in ipairs({ 1, 3 }) do
		it("a step that fails leaves both saves as they were, the character's at schema " .. characterSchema, function()
			local account, character = { schema = 1, options = { shown = false } }, { schema = characterSchema, found = { 5 } }
			_G.HalfDB, _G.HalfChar = account, character
			local ok = pcall(toolkit.LoadSaved, toolkit, Shipped(), "HalfDB", { schema = 3, character = "HalfChar",
				migrations = { [2] = function(db, characterDb) db.options.shown, db.found, characterDb.found[1] = nil, characterDb.found[1], nil end,
					[3] = function() error("step failed") end } })
			local kept = _G.HalfDB == account and _G.HalfChar == character
			_G.HalfDB, _G.HalfChar = nil, nil
			assert(not ok and kept and account.schema == 1 and account.options.shown == false and account.found == nil
				and character.schema == characterSchema and character.found[1] == 5, "the saves were changed")
		end)
	end

	-- Fails if a step that fails leaves the player untold: the next login finds a table and says nothing.
	it("a save started again is told before any step runs", function()
		chat = {}
		_G.StepDB, _G.StepChar = "damaged", { schema = 1 }
		local ok = pcall(toolkit.LoadSaved, toolkit, Shipped(), "StepDB", { schema = 2, oldest = 1, character = "StepChar",
			characterMigrations = { [2] = function() error("step failed") end } })
		_G.StepDB, _G.StepChar = nil, nil
		assert(not ok and #chat == 1 and chat[1]:find("has been reset", 1, true), "the player was told: " .. table.concat(chat, " | "))
	end)

	-- Fails if a newer character save is rewritten while the account save is older (stamp, defaults and an account step
	-- given a stand-in character table), or the reverse.
	it("when either save is newer, neither is written in that load", function()
		local steps = {}
		local spec = { schema = 3, oldest = 2, character = "BothChar", defaults = { shown = true }, characterDefaults = { mine = true },
			migrations = { [3] = function(_, character) steps[#steps + 1] = character end } }
		local account, character = { schema = 2 }, { schema = 9, kept = true }
		_G.BothDB, _G.BothChar = account, character
		local db, characterDb = toolkit:LoadSaved(Shipped(), "BothDB", spec)
		assert(_G.BothDB == account and account.schema == 2 and account.shown == nil and #steps == 0
			and _G.BothChar == character and character.schema == 9 and character.mine == nil
			and db ~= account and characterDb ~= character and db.shown and characterDb.mine, "a newer character save leaves both alone")
		account, character = { schema = 9 }, { schema = 2 }
		_G.BothDB, _G.BothChar = account, character
		toolkit:LoadSaved(Shipped(), "BothDB", spec)
		assert(account.schema == 9 and character.schema == 2 and character.mine == nil, "a newer account save leaves both alone")
	end)

	-- Fails if a key added to a nested defaults table never reaches a save that already has the table, or if a
	-- player's shorter list is topped up from the defaults.
	it("nested defaults are filled key by key and lists are left as saved", function()
		_G.NestDB = { schema = 1, colors = { red = 1 }, list = { "a" } }
		local db = toolkit:LoadSaved(Shipped(), "NestDB", { schema = 1,
			defaults = { colors = { red = 0, blue = 2 }, list = { "a", "b" } } })
		assert(db.colors.red == 1 and db.colors.blue == 2 and #db.list == 1, "nested keys fill and a list stays")
	end)

	-- An event frame of a build's, and what its frame hears; the stand-ins are put back at once.
	local function HeardBy(whose, handlers, options)
		local realCreateFrame, heard = CreateFrame, {}
		CreateFrame = function()
			local frame = { RegisterEvent = function(_, event) heard[event] = true end, RegisterUnitEvent = function(_, event, unit) heard[event] = unit end }
			frame.SetScript = function(self, _, fn) self.script = fn end
			return frame
		end
		local frame = toolkit:EventFrame(whose, handlers, options)
		CreateFrame = realCreateFrame
		return frame, heard
	end
	setfenv(HeardBy, G)

	-- Fails if a working build does not count each event a frame receives, writes the counts during play or on more than one
	-- line, or counts them again.
	it("a working build's logout writes how often each event came, on one line", function()
		local realClock = debugprofilestop
		debugprofilestop = os.clock
		local got
		local frame = HeardBy(fresh, { PLAYER_LOGIN = function(arg) got = arg end, BAG_UPDATE = function() end })
		local before = #freshLog.lines
		frame.script(frame, "PLAYER_LOGIN", 5)
		frame.script(frame, "BAG_UPDATE")
		frame.script(frame, "PLAYER_LOGIN", 6)
		local during = #freshLog.lines - before
		toolkit:FlushEvents(fresh)
		toolkit:FlushEvents(fresh)
		debugprofilestop = realClock
		assert(got == 6 and during == 0 and #freshLog.lines == before + 1
			and freshLog.lines[#freshLog.lines]:find("events names=BAG_UPDATE:1,PLAYER_LOGIN:2$"), freshLog.lines[#freshLog.lines])
	end)

	-- Fails if a release pays for timing or counting on every event.
	it("a release's event frame calls its handler and nothing else", function()
		local realClock, read, got = debugprofilestop, 0, nil
		debugprofilestop = function() read = read + 1 return 0 end
		local whose = Shipped()
		local frame, heard = HeardBy(whose, { UNIT_AURA = function(unit, info) got = unit .. info end, BAG_UPDATE = function() end },
			{ unit = { UNIT_AURA = "player" }, later = { BAG_UPDATE = true } })
		frame.script(frame, "UNIT_AURA", "player", "x")
		debugprofilestop = realClock
		assert(got == "playerx" and read == 0 and toolkit.eventCounts[whose.addon] == nil, "read the clock " .. read .. " times")
		assert(heard.UNIT_AURA == "player" and not heard.BAG_UPDATE, "the events asked for")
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

	-- Fails if an addon that needs a narrow value gets another's wide one, or loses the reach it asked for itself.
	it("at most beats at least, lowers the player's own value while it is held, and gives it back", function()
		SharedHold(function(client)
			local kit = client.kit
			local function Is(value, why) assert(C_CVar.GetCVar("Range") == value, why .. ": " .. tostring(C_CVar.GetCVar("Range"))) end
			client.own.Range = "0"
			kit:HoldCVar(client.beta, "Range", 2)
			kit:HoldCVar(client.alpha, "Range", 1)
			Is("2", "the higher of two at least")
			assert(kit:HoldCVar(client.alpha, "Range", 1, "at most") == nil, "a lowered value was said to be raised")
			Is("1", "at most, beside another's at least")
			kit:HoldCVar(client.beta, "Range", 2)
			Is("1", "the other asking again")
			kit:ReleaseCVar(client.beta, "Range")
			Is("1", "the module's own at least")
			kit:HoldCVar(client.beta, "Range", 2)
			kit:ReleaseCVar(client.alpha, "Range")
			Is("2", "the other's, once at most is let go")
			kit:ReleaseCVar(client.beta, "Range")
			assert(client.temp.Range == nil, "the last release left a value")

			client.own.Range = "3"
			assert(kit:HoldCVar(client.alpha, "Range", 2, "at most") == nil, "a lowered value was said to be raised")
			Is("2", "the player's own was not lowered")
			kit:HoldCVar(client.beta, "Range", 1, "at most")
			Is("1", "the lowest at most")
			C_CVar.SetTempCVar("Range", "5") -- another addon
			Is("1", "another addon's value above it stood")
			kit:ReleaseCVar(client.beta, "Range")
			Is("2", "the at most left")
			kit:ReleaseCVar(client.alpha, "Range")
			assert(client.temp.Range == nil and client.own.Range == "3", "the player's own did not come back")

			kit:HoldCVar(client.alpha, "Range", 1, "at most")
			assert(kit:HoldCVar(client.alpha, "Range", 3, "at most") == nil, "the player's own coming back was said to be raised")
			assert(client.temp.Range == nil, "the player's own, which fits again, stayed covered")

			client.own.Range = "1"
			kit:HoldCVar(client.alpha, "Range", 2, "at most")
			assert(client.temp.Range == nil, "a value that fits was covered")
			C_CVar.SetTempCVar("Range", "0") -- another addon's, which fits
			kit:ReleaseCVar(client.alpha, "Range")
			assert(client.temp.Range == "0", "a release took another addon's value")
		end)
	end)

	-- Fails if a value lowered in one session stays for the next, or a fight's end leaves it.
	it("a lowered value waits for a fight's end, and a reload in one gives it back", function()
		SharedHold(function(client)
			client.own.Range, client.fighting = "3", true
			client.kit:HoldCVar(client.alpha, "Range", 1, "at most")
			assert(client.temp.Range == nil and client.refused == 0, "a secure value was tried in a fight")
			client.fighting = false
			client.fire("PLAYER_REGEN_ENABLED")
			assert(client.temp.Range == "1", "the waiting value was not set")
			client.fighting = true
			client.fire("PLAYER_LOGOUT")
			client.start(true)
			client.fighting = false
			client.fire("PLAYER_REGEN_ENABLED")
			assert(client.temp.Range == nil, "a lowered value nobody wants stayed after the reload")
			-- Let go in the fight, with another addon's lower need left.
			client.kit:HoldCVar(client.alpha, "Range", 1, "at most")
			client.kit:HoldCVar(client.beta, "Range", 2)
			client.fighting = true
			client.kit:ReleaseCVar(client.alpha, "Range")
			client.fire("PLAYER_LOGOUT")
			client.start(true)
			client.kit:HoldCVar(client.beta, "Range", 2)
			client.fighting = false
			client.fire("PLAYER_REGEN_ENABLED")
			assert(C_CVar.GetCVar("Range") == "3", "the player's own did not come back: " .. C_CVar.GetCVar("Range"))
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

	-- Fails if settings the game loads after world entry leave the holds dropped, or only a frame this copy made hears it.
	it("a hold comes back when the game's settings load late, on an older copy's frame too", function()
		SharedHold(function(client)
			client.kit:HoldCVar(client.alpha, "Interact", 2)
			client.temp.Interact = nil -- Blizzard's keyboard setup, which raises nothing
			client.fire("VARIABLES_LOADED")
			assert(client.temp.Interact == "2", "the hold stayed dropped")
			LibStub("JigBoltgripToolkit-2.0").cvarFrame.events.VARIABLES_LOADED = nil
			Load(CURRENT + 1)
			client.temp.Interact = nil
			client.fire("VARIABLES_LOADED")
			assert(client.temp.Interact == "2", "a newer copy did not listen on the older one's frame")
		end)
	end)

	-- Fails if a creature or a hidden GUID passes for an object, so a mob beside the line is taken for the bobber.
	it("an object's ID comes from its GUID, and from nothing else's", function()
		SharedHold(function(client)
			local kit = client.kit
			strsplit = function(_, text) return text:match("^(%a+)%-(%d+)%-(%d+)%-(%d+)%-(%d+)%-(%d+)") end
			local bobber = ("GameObject-0-1-1-1-%d-0000000001"):format(kit.BOBBER_ID)
			local object, creature = kit.ObjectID(bobber), kit.ObjectID((bobber:gsub("GameObject", "Creature")))
			issecretvalue = function(value) return value == bobber end
			local hidden = kit.ObjectID(bobber)
			strsplit, issecretvalue = nil, nil
			assert(object == kit.BOBBER_ID and creature == nil and hidden == nil, "read as " .. table.concat({ tostring(object), tostring(creature), tostring(hidden) }, " "))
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

	-- Fails if an addon keeps a pad button while a menu needs it, or raises where the game has no gamepad bars.
	it("a gamepad menu is open when the game's own bars can't be used, and while a layout or a bar is edited", function()
		SharedHold(function(client)
			local usable, open = true, {}
			open[1] = client.kit.GamepadMenuOpen()
			GamepadMainActionBarFrame = { GetActionBars = function()
				return { topBar = { IsActionBarUsable = function() return usable end } }
			end }
			open[2] = client.kit.GamepadMenuOpen()
			usable = false
			open[3] = client.kit.GamepadMenuOpen()
			usable, GamepadMainActionBarFrame.editModeActive = true, true
			open[4] = client.kit.GamepadMenuOpen()
			GamepadMainActionBarFrame.editModeActive = false
			local editing = true
			GamepadActionBarEditFrame = { IsVisible = function() return editing end }
			open[5] = client.kit.GamepadMenuOpen()
			editing = false
			open[6] = client.kit.GamepadMenuOpen()
			GamepadMainActionBarFrame, GamepadActionBarEditFrame = nil, nil
			for index, want in ipairs({ false, false, true, true, true, false }) do
				assert(open[index] == want, "case " .. index .. " answered " .. tostring(open[index]))
			end
		end)
	end)

	-- The gamepad's keys on a stand-in for the client: a press and its release go to what the key's override named at the press,
	-- else to the game, whose action slots act on the press. A secure button acts on the press unless told not to, as Cast on Key
	-- Down is on by default (SecureTemplates.lua). pad.did is what happened, in order. Only pad.frame draws a frame.
	local function PadHold(body)
		SharedHold(function(client)
			local names = { "CreateFrame", "GetTime", "GetBindingKey", "GetBindingAction", "SetOverrideBinding", "SetOverrideBindingClick",
				"ClearOverrideBindings", "IsKeyDown", "Enum", "GamepadMode", "GamepadMainActionBarFrame", "C_AddOns", "EventUtil", "hooksecurefunc",
				"C_GamePad", "Pole", "Lure", "Wheel" }
			local kept, over, down, named, watch = {}, {}, {}, {}, nil
			for _, name in ipairs(names) do kept[name] = _G[name] end
			local pad = { now = 0, did = {}, before = {}, clicks = {}, menuButton = {}, refused = {} }
			local function Did(what) pad.did[#pad.did + 1] = what end
			local makeFrame = CreateFrame
			CreateFrame = function(kind, name)
				local frame = makeFrame(kind, name)
				frame.scripts, frame.attributes, frame.shown = {}, {}, true
				local setScript = frame.SetScript
				frame.SetScript = function(self, script, fn)
					self.scripts[script] = fn
					if script == "OnEvent" then setScript(self, script, fn) elseif script == "OnUpdate" then watch = self end
				end
				frame.RegisterForClicks = function() end
				frame.SetShown = function(self, shown) self.shown = shown end
				frame.Show = function(self) self.shown = true end
				frame.Hide = function(self) self.shown = false end
				frame.SetAttribute = function(self, key, value)
					assert(not client.fighting, "an attribute was set in a fight")
					self.attributes[key] = value
				end
				if name then named[name] = frame end
				return frame
			end
			local function Override(_, _, key, target, mouseButton)
				assert(not client.fighting, "a key was taken in a fight")
				assert(not down[key], "a held key was bound anew")
				over[key] = target and { target, mouseButton or "LeftButton" } or nil
			end
			SetOverrideBinding, SetOverrideBindingClick = Override, Override
			ClearOverrideBindings = function() over = {} end
			GetTime = function() return pad.now end
			GetBindingKey = function(action) local key = "PAD" .. action:match("%d$") return not over[key] and key or nil end
			GetBindingAction = function(key) return pad.own == key and "CLICK OwnButton:LeftButton" or "" end
			IsKeyDown = function(key)
				if pad.refused[key] then error("bad argument #1 to 'IsKeyDown'") end
				return down[key] ~= nil
			end
			C_GamePad = { IsEnabled = function() return true end, GetActiveDeviceID = function() return 1 end }
			Enum = { BindingContext = {} }
			C_AddOns = setmetatable({ IsAddOnLoaded = function() return false end }, { __index = kept.C_AddOns })
			EventUtil = setmetatable({ ContinueOnAddOnLoaded = function(_, fn) fn() end }, { __index = kept.EventUtil })
			hooksecurefunc = function(object, name, hook)
				if type(object) ~= "table" then return end
				local original = object[name]
				object[name] = function(...) original(...) hook(...) end
			end
			local topBar, otherBar = { IsActionBarUsable = function() return not pad.menu end, Right = { ActionButton2 = pad.menuButton } }, {}
			GamepadMode = { IsTargetingModifierDown = function() return false end, IsHUDBindingModifierDown = function() return false end,
				OnCrossBarModifierChanged = function(_, held) pad.other = held end, SetTargetModifier = function() end, SetHUDBindingModifier = function() end }
			GamepadMainActionBarFrame = { GetActionBars = function() return { topBar = topBar } end,
				PageUnit = { GetActiveBar = function() return pad.other and otherBar or topBar end } }
			for _, name in ipairs({ "Pole", "Lure", "Wheel" }) do
				_G[name] = { HookScript = function(_, script, fn)
					if script == "PreClick" then pad.before[name] = fn return end
					local own = pad.clicks[name]
					pad.clicks[name] = function() own() fn() end
				end }
				pad.before[name], pad.clicks[name] = function() end, function() Did(name) end
			end
			local function Click(bound, isDown)
				local frame, mouseButton = named[bound[1]], bound[2]
				if not frame then
					if isDown then pad.before[bound[1]]() pad.clicks[bound[1]]() end
					return
				end
				frame.scripts.PreClick(frame, mouseButton, isDown)
				local onPress = frame.attributes.useOnKeyDown ~= false
				if isDown == onPress and mouseButton == "LeftButton" and frame.attributes.type1 == "click" then
					assert(frame.attributes.clickbutton1 == pad.menuButton, "the tap was passed to another button")
					Did("menu")
				end
			end
			pad.frame = function(seconds)
				pad.now = pad.now + (seconds or 0.02)
				if watch.shown then watch.scripts.OnUpdate(watch, seconds or 0.02) end
			end
			pad.press = function(...)
				for _, key in ipairs({ ... }) do
					down[key] = over[key] or "game"
					if down[key] ~= "game" then Click(down[key], true) else Did("game" .. key:match("%d")) end
				end
			end
			pad.release = function(...)
				for _, key in ipairs({ ... }) do
					local bound = down[key]
					down[key] = nil
					if bound ~= "game" then Click(bound, false) end
				end
			end
			-- The controller goes away under a held key: no release comes, and the client no longer knows the key.
			pad.lose = function(key) down[key], pad.refused[key] = nil, true end
			pad.hold = function() pad.press("PAD6") pad.frame(0.5) pad.frame() end
			pad.taken = function(key) return over[key] ~= nil end
			pad.saw = function() local did = table.concat(pad.did, " ") pad.did = {} return did end
			pad.watching = function() return watch.shown end
			client.pad = true
			local ok, problem = xpcall(function()
				client.kit:StartLog(client.alpha, {}, {}) -- its own d-pad hook runs beside the hold in every addon
				body(client, pad)
			end, debug.traceback)
			for _, name in ipairs(names) do _G[name] = kept[name] end
			assert(ok, problem)
		end)
	end
	setfenv(PadHold, G)

	-- Fails if letting go after a hold opens the target's menu, a tap no longer does, or the d-pad does the wrong thing around it.
	it("a tap of Y stays the game's, and only a full hold gives the directions to the addons", function()
		PadHold(function(client, pad)
			client.kit:SetPadChoice(client.alpha, "up", "Pole")
			assert(client.kit:SetPadChoice(client.beta, "down", "Wheel"), "the second addon was refused its own direction")
			assert(not client.kit:SetPadChoice(client.beta, "up", "Wheel"), "two addons were given one direction")
			pad.frame()
			for _, case in ipairs({
				{ "a tap", "menu", function() pad.press("PAD6") pad.release("PAD6") end },
				{ "a direction pressed with Y", "menu", function() pad.press("PAD6", "PAD4") pad.release("PAD4", "PAD6") end },
				{ "a hold with nothing picked", "", function() pad.hold() pad.release("PAD6") end },
				{ "a hold and down", "Wheel", function() pad.hold() pad.press("PAD4") pad.release("PAD4", "PAD6") end },
				{ "a hold and left, which nobody asked for", "game1", function() pad.hold() pad.press("PAD1") pad.release("PAD1", "PAD6") end },
				{ "left, first offered during the hold", "", function()
					pad.hold()
					client.kit:SetPadChoice(client.alpha, "left", "Lure")
					pad.frame()
					pad.press("PAD1") pad.release("PAD1", "PAD6")
					client.kit:SetPadChoice(client.alpha, "left", nil)
				end },
				{ "down right after a hold", "game4", function() pad.hold() pad.release("PAD6") pad.press("PAD4") pad.release("PAD4") end },
				{ "down right after a tap", "menu game4", function() pad.press("PAD6") pad.release("PAD6") pad.press("PAD4") pad.release("PAD4") end },
			}) do
				case[3]()
				local did = pad.saw()
				assert(did == case[2], case[1] .. " did " .. did)
				pad.frame(0.1)
			end
			pad.hold()
			assert(client.kit.PadKey(6) == "PAD6" and client.kit.PadKey(4) == "PAD4", "a key taken here could not be told")
		end)
	end)

	-- Fails if a second press in the same hold acts, whether it is the same direction, another one before the next frame, or one
	-- that the first click offered, or if an addon goes on showing directions after one is used.
	it("one hold does one thing", function()
		PadHold(function(client, pad)
			local heard = {}
			client.kit:SetPadChoice(client.beta, "down", "Wheel", function(phase) heard[#heard + 1] = phase end)
			client.kit:SetPadChoice(client.alpha, "up", "Pole")
			pad.frame()
			pad.hold()
			pad.press("PAD2") pad.release("PAD2") pad.press("PAD4") pad.release("PAD4")
			assert(table.concat(heard, " ") == "begin full end", "the addon heard " .. table.concat(heard, " "))
			pad.frame()
			pad.press("PAD2") pad.release("PAD2", "PAD6")
			local did = pad.saw()
			assert(did == "Pole" and #heard == 3, "one hold did " .. did .. ", and the addon heard " .. table.concat(heard, " "))
			pad.clicks.Pole = (function(click)
				return function()
					client.kit:SetPadChoice(client.alpha, "up", nil)
					client.kit:SetPadChoice(client.alpha, "left", "Lure")
					click()
				end
			end)(pad.clicks.Pole)
			pad.frame(0.1)
			pad.hold()
			pad.press("PAD2") pad.release("PAD2")
			pad.frame()
			pad.press("PAD2") pad.release("PAD2")
			pad.press("PAD1") pad.release("PAD1", "PAD6")
			did = pad.saw()
			assert(did == "Pole", "the hold that put the pole on did " .. did)
			pad.frame(0.1)
			pad.hold()
			pad.press("PAD1") pad.release("PAD1", "PAD6")
			did = pad.saw()
			assert(did == "Lure", "the next hold did " .. did)
		end)
	end)

	-- Fails if a menu that the picked action itself opens ends the hold before the pick is known, as a lure's /use did on the
	-- Deck by opening the bags, or if the addon then hears a second end or a direction stays taken.
	it("a direction whose own click opens a menu is the hold's pick", function()
		PadHold(function(client, pad)
			local heard = {}
			client.kit:SetPadChoice(client.alpha, "left", "Lure", function(phase) heard[#heard + 1] = phase end)
			client.kit:SetPadChoice(client.beta, "down", "Wheel")
			pad.frame()
			pad.clicks.Lure = (function(click)
				return function()
					pad.menu = true
					GamepadMode.SetTargetModifier() -- as the game's own menus do, which the kit hears
					pad.menu = nil
					click()
				end
			end)(pad.clicks.Lure)
			pad.hold()
			pad.press("PAD1") pad.release("PAD1")
			pad.frame()
			assert(pad.saw() == "Lure" and table.concat(heard, " ") == "begin full end", "the addon heard " .. table.concat(heard, " "))
			assert(not pad.taken("PAD1") and not pad.taken("PAD4"), "a direction was kept")
			local ends = {}
			for _, line in ipairs(LibStub("JigBoltgripToolkit-2.0").logs.Alpha.lines) do ends[#ends + 1] = line:match("pad hold end why=menu.* (picked=%S+)") end
			assert(table.concat(ends, " ") == "picked=left", "the log said " .. table.concat(ends, " "))
		end)
	end)

	-- Fails if the kit has Y where the game or the player needs it, does not have it right after, or works through a fight.
	it("Y is the game's in a fight, on another bar, with nothing offered and under the player's own binding", function()
		PadHold(function(client, pad)
			local heard = {}
			local function Hears(phase) heard[#heard + 1] = phase end
			client.kit:SetPadChoice(client.alpha, "up", "Pole", Hears)
			client.kit:SetPadChoice(client.alpha, "left", "Lure", Hears)
			pad.frame()
			pad.press("PAD6") pad.release("PAD6")
			pad.press("PAD6")
			client.fire("PLAYER_REGEN_DISABLED")
			client.fighting = true
			pad.release("PAD6")
			assert(pad.saw() == "menu" and not pad.taken("PAD6"), "a fight during a hold opened the menu, or left Y taken")
			assert(table.concat(heard, " ") == "begin end begin end", "the addon heard " .. table.concat(heard, " "))
			assert(not pad.watching(), "every frame of the fight did work")
			client.fighting = false
			client.fire("PLAYER_REGEN_ENABLED")
			assert(pad.taken("PAD6"), "Y was not taken as the fight ended")
			GamepadMode.OnCrossBarModifierChanged("left", true)
			assert(not pad.taken("PAD6"), "Y was kept as a trigger was pressed")
			GamepadMode.OnCrossBarModifierChanged("left", false)
			assert(pad.taken("PAD6"), "Y was not taken as the trigger was let go")
			pad.own = "PAD6"
			pad.frame(0.1)
			assert(not pad.taken("PAD6"), "Y was taken from the player's own binding")
			pad.own = nil
			pad.frame(0.1)
			heard = {}
			pad.press("PAD6")
			client.kit:SetPadChoice(client.alpha, "up", nil)
			client.kit:SetPadChoice(client.alpha, "left", nil)
			pad.frame()
			pad.release("PAD6")
			assert(pad.saw() == "menu" and table.concat(heard, " ") == "begin end", "taking back the last choice lost the tap or its end")
			pad.frame(0.1)
			assert(not pad.taken("PAD6") and not pad.watching(), "Y was kept with nothing offered")
		end)
	end)

	-- Fails if a key the client refuses raises its error at each read (a player's report, Tackletron v0.1.0-beta.5), is taken from
	-- the game, or is still promised to an addon.
	it("a button the client can't read stays the game's, and is logged once", function()
		for _, case in ipairs({
			{ key = "PAD6", press = function(pad) pad.press("PAD6", "PAD2") pad.release("PAD2", "PAD6") end, did = "game6 game2", heard = "" },
			{ key = "PAD2", press = function(pad) pad.hold() pad.press("PAD2", "PAD4") pad.release("PAD4", "PAD2", "PAD6") end, did = "game2 Wheel", heard = "" },
		}) do
			PadHold(function(client, pad)
				local heard = {}
				pad.refused[case.key] = true
				client.kit:SetPadChoice(client.alpha, "up", "Pole", function(phase) heard[#heard + 1] = phase end)
				client.kit:SetPadChoice(client.beta, "down", "Wheel")
				for _ = 1, 3 do pad.frame(0.1) end
				assert(not pad.taken(case.key), case.key .. " was taken")
				case.press(pad)
				local did = pad.saw()
				assert(did == case.did, "with " .. case.key .. " refused the pad did " .. did)
				assert(table.concat(heard, " ") == case.heard, "the addon heard " .. table.concat(heard, " "))
				local refusals = Lines(LibStub("JigBoltgripToolkit-2.0").logs.Alpha, "key refused key=" .. case.key)
				assert(refusals == 1, "the refusal was logged " .. refusals .. " times")
			end)
		end
	end)

	-- Fails if a hold whose Y or direction can no longer be read goes on, or keeps any of the pad's buttons.
	it("a hold ends and gives its buttons back when the client can't read one any more", function()
		for _, case in ipairs({
			{ "Y in a full hold", function(pad) pad.hold() pad.lose("PAD6") end, "begin full end" },
			{ "a direction before the hold is full", function(pad) pad.press("PAD6") pad.frame() pad.lose("PAD2") pad.frame(0.5) pad.release("PAD6") end, "begin end" },
			{ "a direction in a full hold", function(pad) pad.hold() pad.lose("PAD2") end, "begin full end" },
			{ "a direction down before Y", function(pad)
				pad.press("PAD2") pad.saw() pad.press("PAD6") pad.frame() pad.lose("PAD2") pad.frame(0.5)
			end, "begin end" },
			{ "a direction as the last choice is taken back", function(pad, client)
				pad.press("PAD6") pad.frame()
				client.kit:SetPadChoice(client.alpha, "up", nil) client.kit:SetPadChoice(client.beta, "down", nil)
				pad.lose("PAD2")
			end, "begin end" },
		}) do
			PadHold(function(client, pad)
				local heard = {}
				client.kit:SetPadChoice(client.alpha, "up", "Pole", function(phase) heard[#heard + 1] = phase end)
				client.kit:SetPadChoice(client.beta, "down", "Wheel")
				pad.frame()
				case[2](pad, client)
				pad.frame()
				assert(table.concat(heard, " ") == case[3], case[1] .. ": the addon heard " .. table.concat(heard, " "))
				assert(not pad.taken("PAD2") and not pad.taken("PAD4"), case[1] .. ": a direction was kept")
				assert(not (pad.refused.PAD6 and pad.taken("PAD6")), case[1] .. ": Y was kept")
				assert(pad.saw() == "", case[1] .. ": something ran")
			end)
		end
	end)

	-- Fails if the first block of a fight walks every table (about 200 ms, decision 0122), or the report is lost with it.
	it("a block in a fight is reported at once and its tables walked as the fight ends", function()
		FullBuild(function(client)
			local scans = 0
			client.core.ScanTaint = function() scans = scans + 1 return { "tainted field path=X.y addon=Alpha" } end
			client.fighting = true
			client.core:OnBlocked("ADDON_ACTION_BLOCKED", "Alpha", "Fight()")
			assert(scans == 0 and Holds(client.log, "call=Fight()"), "walked in the fight, or not reported")
			client.fighting = false
			client.fire("PLAYER_REGEN_ENABLED")
			client.fire("PLAYER_REGEN_ENABLED")
			assert(scans == 1 and Lines(client.log, "tainted field path=X.y") == 1, "not walked once as the fight ended")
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

	-- Slow frames of one module, on a clock the body sets: at(frame, event, ...) runs the event in the given frame, work(ms) is
	-- time passing in a handler, written() the lines so far. The stand-ins are put back even when an assertion fails.
	local function SlowFrames(whose, handlers, body)
		local kept = { debugprofilestop = debugprofilestop, GetTime = GetTime, RunNextFrame = RunNextFrame, IsLoggedIn = IsLoggedIn }
		local clock, now, later = 0, 0, {}
		IsLoggedIn = function() return true end -- so login's seconds count from the first work below
		debugprofilestop, GetTime = function() return clock end, function() return now end
		RunNextFrame = function(fn) later[#later + 1] = fn end
		local log = freshCore.logs[whose.addon]
		local before = #log.lines
		toolkit.frameWork[whose.addon] = nil
		local frame = HeardBy(whose, handlers(function(ms) clock = clock + ms end))
		local ok, problem = xpcall(function()
			toolkit:FrameWork(whose, "first", clock)
			body(function(at, event, ...)
				now = at
				frame.script(frame, event, ...)
			end, function()
				for _, fn in ipairs(later) do fn() end
				later = {}
				local lines = {}
				for index = before + 1, #log.lines do
					if log.lines[index]:find("slow frame", 1, true) then lines[#lines + 1] = log.lines[index] end
				end
				return lines
			end)
		end, debug.traceback)
		toolkit.frameWork[whose.addon] = nil
		for name, value in pairs(kept) do _G[name] = value end
		RunNextFrame = kept.RunNextFrame
		assert(ok, tostring(problem))
	end
	setfenv(SlowFrames, G)

	-- Fails if a frame whose work ran over the bar leaves no line naming it, or a frame under it leaves one.
	it("a frame whose work ran over the bar is one line naming it", function()
		SlowFrames(fresh, function(work) return { SLOW = function() work(6) end, QUICK = function() work(1) end } end, function(at, written)
			at(100, "QUICK")
			at(101, "SLOW")
			at(101, "QUICK")
			-- The next frame's own work can come before the line is written: the line still names only its own frame's.
			at(102, "QUICK")
			local lines = written()
			assert(#lines == 1 and lines[1]:find("work_ms=7", 1, true) and lines[1]:find("ran=SLOW:6.0,QUICK:1.0", 1, true)
				and not lines[1]:find("login=true", 1, true), "wrote " .. #lines .. ": " .. tostring(lines[1]))
			at(103, "SLOW")
			assert(#written() == 2, "a later slow frame")
		end)
	end)

	-- Fails if work inside work is counted twice: a handler that sets off another event, and a part of a handler timed on its
	-- own (work:Time), both ran inside it.
	it("work that ran inside other work is counted once", function()
		local inner
		SlowFrames(fresh, function(work)
			return { INNER = function() work(4) end, PART = function()
				work(1)
				local started = debugprofilestop()
				work(5)
				toolkit:Time(fresh, "scan", started)
			end, OUTER = function()
				work(1)
				inner()
				inner()
				work(1)
			end }
		end, function(at, written)
			inner = function() at(100, "INNER") end
			at(100, "OUTER")
			at(101, "PART")
			at(101, "INNER")
			local lines = written()
			assert(#lines == 2 and lines[1]:find("work_ms=10", 1, true) and lines[1]:find("ran=INNER:8.0,OUTER:2.0", 1, true), tostring(lines[1]))
			assert(lines[2]:find("work_ms=10", 1, true) and lines[2]:find("ran=scan:5.0,INNER:4.0,PART:1.0", 1, true), tostring(lines[2]))
		end)
	end)

	-- Fails if a beta writes the frames a player cannot feel, or more than ten a session, or if login's frames use those up.
	it("a beta writes frames of 10 ms or more, ten a session, login's apart", function()
		local realMetadata = C_AddOns.GetAddOnMetadata
		C_AddOns.GetAddOnMetadata = function(_, field) return field == "Version" and "1.0.0-beta.1" or nil end
		local beta = toolkit:NewModule("SlowBeta")
		C_AddOns.GetAddOnMetadata = realMetadata
		toolkit:StartLog(beta, {})
		SlowFrames(beta, function(work) return { WORK = function(ms) work(ms) end } end, function(at, written)
			at(5, "WORK", 60)
			at(100, "WORK", 9.5)
			for index = 1, 15 do at(100 + index, "WORK", 12) end
			local lines = written()
			assert(#lines == 11 and lines[1]:find("tier=hitch", 1, true) and lines[1]:find("login=true", 1, true)
				and lines[2]:find("work_ms=12", 1, true) and lines[11]:find("capped=true", 1, true), #lines .. " lines, the last " .. tostring(lines[#lines]))
		end)
	end)

	-- Fails if a slow frame line carries the wrong tier at a boundary of the game's profiler buckets (5, 10, 50, 100 ms), or
	-- one under 5 ms is written, so a performance pass cannot bucket the lines.
	it("a slow frame line carries its tier at each boundary", function()
		SlowFrames(fresh, function(work) return { WORK = function(ms) work(ms) end } end, function(at, written)
			local tiers = { 4.75, false, 5, "watch", 9.75, "watch", 10, "slow", 49.75, "slow", 50, "hitch", 99.75, "hitch", 100, "freeze" }
			local expected = 0
			for index = 1, #tiers, 2 do
				at(200 + index, "WORK", tiers[index])
				local lines = written()
				if tiers[index + 1] then expected = expected + 1 end
				assert(#lines == expected and (not tiers[index + 1] or lines[#lines]:find(" tier=" .. tiers[index + 1] .. " ", 1, true)),
					tiers[index] .. " ms: " .. tostring(lines[#lines]))
			end
		end)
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
				for _, line in ipairs(freshLog.lines) do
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
