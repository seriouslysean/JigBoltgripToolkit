-- Conformance's word list on a command's text (docs/rules.md, "Plain text" 1), run on entries made up to the shape a
-- module hands RegisterCommands.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$") or "."
local conformance = assert(io.popen("cd " .. here .. " && pwd")):read("*l") .. "/conformance.lua"
local lua = assert(io.popen("command -v lua5.1 || command -v lua")):read("*l")

-- Runs the command text check on one entry; true when it passes, and the output.
local function Passes(entry)
	local path = os.tmpname()
	local file = assert(io.open(path, "w"))
	file:write("return { { action = \"spec\", run = function() end")
	for field, value in pairs(entry) do
		file:write((type(value) == "string" and ", %s = %q" or ", %s = %s"):format(field, tostring(value)))
	end
	file:write(" } }")
	file:close()
	local pipe = assert(io.popen(("%q %q --commands %q 2>&1; echo \"exit $?\""):format(lua, conformance, path)))
	local output = pipe:read("*a")
	pipe:close()
	os.remove(path)
	return output:find("exit 0") ~= nil, output
end

describe("the command text check", function()
	-- A command's label and button become an options row the player reads, and the word list checked only its
	-- description and note, so "Export" on a button passed.
	for _, case in ipairs({
		{ what = "a command in the game's words passes", passes = true,
			entry = { label = "Recipe Sources", button = "Copy", description = "Copy the recipe sources you know" } },
		{ what = "a command's label naming the addon's machinery fails", passes = false,
			entry = { label = "Export Recipe Sources", button = "Copy", description = "Copy the recipe sources you know" } },
		{ what = "a command's button naming the addon's machinery fails", passes = false,
			entry = { label = "Recipe Sources", button = "Export", description = "Copy the recipe sources you know" } },
		{ what = "a troubleshooting command's button is the working build's and passes", passes = true,
			entry = { label = "Recipe Sources", button = "Export", description = "Export the recipe sources", troubleshooting = true } },
		{ what = "a troubleshooting command's description over one chat line fails", passes = false,
			entry = { description = ("Show the recipe sources "):rep(4), troubleshooting = true } },
		{ what = "a description as long as most of Blizzard's own help lines passes", passes = true,
			entry = { description = "Update your action bars with your best food, drink, potions and bandages" } },
		{ what = "a description that ends in a period fails, as the kit adds it to the button's tooltip", passes = false,
			entry = { description = "Copy the recipe sources you know." } },
	}) do
		it(case.what, function()
			local passes, output = Passes(case.entry)
			assert(passes == case.passes, case.what .. ": " .. output)
		end)
	end
end)
