-- The stand-ins every module's specs run on.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$") or "."
local client = dofile(here .. "/stubs.lua")

describe("stand-ins", function()
	-- A hook set after a script was dropped, so a module's hook never ran in its specs and always ran in the game.
	it("run a hook after the script already set", function()
		local frame, order = CreateFrame("Frame"), {}
		frame:SetScript("OnClick", function() order[#order + 1] = "script" end)
		frame:HookScript("OnClick", function() order[#order + 1] = "hook" end)
		frame:GetScript("OnClick")()
		assert(table.concat(order, " ") == "script hook")
	end)

	-- A stub in place of the game's gamepad key names dropped out of a joined binding key, so a module wrote the keys out.
	it("give the game's gamepad key names as strings", function()
		assert.equals("CTRL-PAD1", GAMEPAD_MOD_RIGHT .. "-" .. GAMEPAD_FACE_BOTTOM)
		assert.equals("PADRSTICK", GAMEPAD_STICK_RIGHT_PRESS)
	end)

	-- With no chat windows named, the kit's line went to a stub window and a module's spec read no chat lines.
	it("give a printed line to client.chat once", function()
		local G = getfenv(0)
		setfenv(1, G)
		dofile(here .. "/LibStub.lua")
		dofile(here .. "/../JigBoltgripToolkit.lua")
		local before = #client.chat
		LibStub("JigBoltgripToolkit-2.0"):Print("a line")
		assert(#client.chat == before + 1 and client.chat[#client.chat]:find("a line", 1, true))
	end)

	-- The setting kept its default and value in a field of its own, so a saved table read in a spec lacked the default
	-- the client writes there, and a value set through the row never reached the table.
	it("keep an add-on setting's value in the addon's table, writing the default only where none is saved", function()
		local saved = { kept = false }
		local fresh = Settings.RegisterAddOnSetting(nil, "Spec_fresh", "fresh", saved, "boolean", "Fresh", true)
		local kept = Settings.RegisterAddOnSetting(nil, "Spec_kept", "kept", saved, "boolean", "Kept", true)
		assert(saved.fresh == true and kept:GetValue() == false)
		fresh:SetValue(false)
		saved.kept = true
		assert(saved.fresh == false and kept:GetValue() == true)
	end)

	-- Every frame answered any method name, so a call to a method the client lacks passed every spec and failed in the game.
	-- A template adds methods the client's docs never list, so only a frame or region made without one is held to them.
	for _, case in ipairs({
		{ what = "a frame made without a template refuses a method the client lacks", passes = false,
			call = function() CreateFrame("Frame"):SetMadeUpThing() end },
		{ what = "a frame made without a template answers a documented widget method", passes = true,
			call = function() CreateFrame("Button"):SetPoint("CENTER"):SetSize(1, 1) end },
		{ what = "a region it makes refuses a method the client lacks", passes = false,
			call = function() CreateFrame("Frame"):CreateTexture():SetMadeUpThing() end },
		{ what = "a frame from a template answers any name", passes = true,
			call = function() CreateFrame("Frame", nil, nil, "SomeTemplate"):SetMadeUpThing() end },
		{ what = "a frame of a type the docs give no system of its own answers any name", passes = true,
			call = function() CreateFrame("GameTooltip"):SetMadeUpThing() end },
		{ what = "a mixin's methods reach a frame made without a template", passes = true,
			call = function() assert(Mixin(CreateFrame("Frame"), { Ready = function() return true end }):Ready() == true) end },
	}) do
		it(case.what, function()
			assert(pcall(case.call) == case.passes, case.what)
		end)
	end

	-- A function default passed the stand-in and threw in the game: the add-on setting's inbound call refuses function
	-- values. A proxy setting took one, and in the game its creation called it unprotected, tainting Blizzard's settings
	-- table until action buttons were blocked. Fails if either registration takes a function default or name, or the
	-- refusal does not say why.
	it("refuse a function default or name for a setting, saying why for a proxy setting", function()
		local function Proxy(name, default)
			return pcall(Settings.RegisterProxySetting, {}, "V_" .. tostring(name), "boolean", name, default,
				function() return true end, function() end)
		end
		assert(not pcall(Settings.RegisterAddOnSetting, {}, "V_a", "a", {}, "boolean", "A", function() return true end),
			"an add-on setting took a function default")
		local ok, problem = Proxy("B", function() return true end)
		assert(not ok and tostring(problem):find("unprotected", 1, true), "a proxy setting took a function default")
		assert(not Proxy(function() return "C" end, true), "a proxy setting took a function name")
		local value = true
		local setting = Settings.RegisterProxySetting({}, "V_d", "boolean", "D", true,
			function() return value end, function(v) value = v end)
		assert(not pcall(function() setting.GetDefaultValueDerived = function() return true end end),
			"a field was written on a setting Blizzard owns")
		value = false
		setting:SetValueToDefault()
		assert(value == true and client.settings.V_d == setting, "a proxy setting did not take its default on Defaults")
	end)

	-- Every module was checked as a warrior alone, so a page another class sees was never built.
	it("answer the class JBT_CLASS names, a warrior with none, and refuse a class the client lacks", function()
		local lua = assert(io.popen("command -v lua5.1 || command -v lua")):read("*l")
		local function Player(class)
			local pipe = assert(io.popen(("%s %q -e 'dofile(%q) print(UnitClassBase(\"player\")) print(UnitClass(\"player\"))' 2>&1"):format(
				class and "JBT_CLASS=" .. class or "env -u JBT_CLASS", lua, here .. "/stubs.lua")))
			local said = pipe:read("*a")
			pipe:close()
			return said
		end
		assert(Player("DRUID") == "DRUID\t11\nDruid\tDRUID\t11\n", Player("DRUID"))
		assert(Player() == "WARRIOR\t1\nWarrior\tWARRIOR\t1\n", Player())
		assert(C_Spell.GetSpellName(1243):find("^" .. client.SPELL_NAME .. "$"), "conformance would not know a spell's name")
		assert(Player("MONK"):find("JBT_CLASS names no class", 1, true), Player("MONK"))
	end)
end)
