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
end)
