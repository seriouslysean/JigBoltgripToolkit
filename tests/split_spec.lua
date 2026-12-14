-- Offline specs for the split: two addons each load the work file into their own namespace, over the one core. Each gets
-- its own toolkit and its own state; the toolkit's page list and /boltgrip stay one.
-- busted        (JBT_LIBRARY defaults to JigBoltgripToolkit.lua, JBT_WORK to Work.lua, JBT_SHARE to Share.lua,
--               JBT_LIBSTUB to tests/LibStub.lua)
local LIBRARY = os.getenv("JBT_LIBRARY") or "JigBoltgripToolkit.lua"
local WORK = os.getenv("JBT_WORK") or "Work.lua"
local SHARE = os.getenv("JBT_SHARE") or "Share.lua"
local LIBSTUB = os.getenv("JBT_LIBSTUB") or "tests/LibStub.lua"

local G = getfenv(0)
local function real(fn)
	return function(...) setfenv(fn, G); return fn(...) end
end

local function Read(path)
	local file = assert(io.open(path))
	local text = file:read("*a")
	file:close()
	return text
end

describe("two addons on one core", function()
	local busted_it = it
	local function it(name, fn) busted_it(name, real(fn)) end

	local pages, chat

	local function NewClient()
		pages, chat = 0, {}
		LibStub = nil
		dofile(LIBSTUB)
		SlashCmdList = {}
		DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) chat[#chat + 1] = text end }
		GRAY_FONT_COLOR = { WrapTextInColorCode = function(_, text) return text end }
		IsLoggedIn = function() return true end
		CreateFrame = function()
			return { SetScript = function() end, RegisterEvent = function() end, UnregisterEvent = function() end, UnregisterAllEvents = function() end,
			Show = function() end, Hide = function() end }
		end
		EventRegistry = { RegisterCallback = function() end }
		EventUtil = { ContinueOnPlayerLogin = function() end, ContinueOnAddOnLoaded = function() end }
		C_Timer = { After = function() end, NewTimer = function() return { Cancel = function() end } end }
		function strtrim(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end
		C_AddOns = { GetAddOnMetadata = function(addon, field) if field == "Title" then return addon .. " title" end end }
		local function Category()
			return { GetID = function() return 1 end, SetExpanded = function() end }, { AddInitializer = function() end }
		end
		Settings = {
			RegisterVerticalLayoutCategory = Category,
			RegisterVerticalLayoutSubcategory = Category,
			RegisterAddOnCategory = function() pages = pages + 1 end,
		}
		function CreateSettingsListSectionHeaderInitializer(title) return { header = title } end
		function CreateSettingsButtonInitializer(title) return { button = title } end
		debugprofilestop = function() return 0 end
		UnitName = function() return "Tester" end
		GetServerTime = function() return 1700000000 end
	end
	setfenv(NewClient, G)

	local function Start(addon)
		local ns = {}
		assert(loadstring(Read(WORK), "Work@" .. addon))(addon, ns)
		assert(loadstring(Read(SHARE), "Share@" .. addon))(addon, ns)
		local tk = ns.toolkit
		local module = tk:RegisterModule(addon)
		tk:RegisterCommands(module, addon:lower(), { { action = "go", description = "Go", run = function() end } })
		tk:FinishModule(module)
		tk:LoadSaved(module, addon .. "DB", { schema = 1 })
		return tk, module
	end
	setfenv(Start, G)

	local alpha, beta, alphaModule, betaModule, before

	-- Fails if the work file keeps its state anywhere two addons share: a table of the core, a global, or one table for both.
	it("each addon has its own toolkit, and the core keeps one page list and one /boltgrip", function()
		NewClient()
		assert(loadstring(Read(LIBRARY), "JigBoltgripToolkit"))()
		before = {}
		for name in pairs(G) do before[name] = true end
		alpha, alphaModule = Start("Alpha")
		beta, betaModule = Start("Beta")
		assert(alpha ~= beta, "two addons share one toolkit table")
		assert(pages == 1 and #LibStub("JigBoltgripToolkit-2.0").modules == 2, "one toolkit page with a subpage for each addon")
		chat = {}
		SlashCmdList.BOLTGRIP("")
		local listing = table.concat(chat, "\n")
		assert(listing:find("/alpha - Alpha title", 1, true) and listing:find("/beta - Beta title", 1, true), "one /boltgrip lists both addons")
	end)

	it("timings, once flags and shares of one addon are not the other's", function()
		alpha:TimeMs(alphaModule, "build", 4)
		assert(#alpha:TimingLines(alphaModule) == 1 and #beta:TimingLines(alphaModule) == 0, "timings stay with the addon that took them")
		local db = {}
		alpha:RememberOnce(alphaModule, db, "told")
		assert(alphaModule.once == db and betaModule.once == nil and beta.records.Alpha == nil, "once flags stay with the addon")
		local nothing = function() end
		alpha:NewShare(alphaModule, { protocol = 1, kinds = {}, wire = nothing, validate = nothing, merge = nothing,
			sending = nothing, receiving = nothing })
		assert(alpha.shares.Alpha ~= nil and next(beta.shares) == nil, "a share stays with the addon that made it")
	end)

	-- The allow-list is what the file must write: each addon's slash word and its saved variable.
	it("the work file writes no global beyond its slash words and its saved variables", function()
		local allowed = { SLASH_BOLTGRIP_ALPHA1 = true, SLASH_BOLTGRIP_BETA1 = true, AlphaDB = true, BetaDB = true }
		local extra = {}
		for name in pairs(G) do
			if not before[name] and not allowed[name] then extra[#extra + 1] = name end
		end
		assert(#extra == 0, "globals written: " .. table.concat(extra, ", "))
	end)
end)
