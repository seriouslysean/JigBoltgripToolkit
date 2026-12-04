-- GPL-3.0 with additional terms under section 7: README.md, "License".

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
	-- values, the proxy setting's takes them.
	it("refuse a function for an add-on setting and take one for a proxy setting", function()
		local store = {}
		assert(not pcall(Settings.RegisterAddOnSetting, {}, "V_a", "a", store, "boolean", "A", function() return true end),
			"an add-on setting took a function default")
		local value = true
		local setting = Settings.RegisterProxySetting({}, "V_b", "boolean", "B", function() return value end,
			function() return value end, function(v) value = v end)
		assert(not pcall(function() setting.GetDefaultValueDerived = function() return true end end),
			"a field was written on a setting Blizzard owns")
		value = false
		setting:SetValueToDefault()
		assert(value == false and client.settings.V_b == setting, "a proxy setting did not keep its value on Defaults")
	end)
end)
