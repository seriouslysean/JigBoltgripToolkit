-- tools/curseforge-page.lua runs for real on the README template, filled in as a module fills it.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$") or "."
local kit = assert(io.popen("cd " .. here .. "/.. && pwd")):read("*l")
local lua = assert(io.popen("command -v lua5.1 || command -v lua")):read("*l")

local function Run(readme, part)
	local path = os.tmpname()
	local file = assert(io.open(path, "w"))
	file:write(readme)
	file:close()
	local pipe = assert(io.popen(("%q %q %q %s 2>&1; echo \"exit $?\""):format(lua, kit .. "/tools/curseforge-page.lua", path, part)))
	local out = pipe:read("*a")
	pipe:close()
	os.remove(path)
	return out:gsub("exit (%d+)\n$", ""), tonumber(out:match("exit (%d+)\n$"))
end

local function Template()
	local file = assert(io.open(kit .. "/tests/readme-template.md"))
	local text = file:read("*a")
	file:close()
	return (text:gsub("<Brief description>", "Tired of the dark? Gadget lights it."):gsub("<Story>", "A cave wasted my day.")
		:gsub("<Features>", "- Lights things"):gsub("<Settings>", "**Show Lights** turns it on or off."))
end

describe("tools/curseforge-page.lua", function()
	-- Fails if the summary is not the brief description word for word.
	it("gives the brief description as the summary", function()
		local out, code = Run(Template(), "summary")
		assert(code == 0 and out == "Tired of the dark? Gadget lights it.\n", out)
	end)

	-- Fails if the description keeps the title, badges, images or Install, loses a part the page shows, or leaves a run
	-- of blank lines where a part was cut.
	it("gives the README from the brief description to the toolkit link, without badges, images or Install", function()
		local out, code = Run(Template(), "description")
		assert(code == 0, out)
		assert(out:sub(1, 36) == "Tired of the dark? Gadget lights it.", "it starts at the brief description: " .. out)
		assert(not out:find("img.shields.io", 1, true) and not out:find("![", 1, true) and not out:find("<details>", 1, true)
			and not out:find("## Install", 1, true) and not out:find("Interface/AddOns", 1, true), "cut parts are gone: " .. out)
		assert(out:find("> A cave wasted my day.", 1, true) and out:find("## Features\n\n- Lights things", 1, true)
			and out:find("**Show Lights**", 1, true) and out:find("`_forever_\\WTF\\Account\\<account>\\SavedVariables\\<Folder>.lua`", 1, true),
			"the story, features, settings and saved-file path stay as written: " .. out)
		assert(out:match("\n<Title> is a World of Warcraft Forever addon for [^\n]+, part of %[Jig Boltgrip's Toolkit%]%([^)]+%)%.\n$"),
			"it ends at the plain line with the toolkit link")
		assert(not out:find("\n\n\n", 1, true), "no run of blank lines")
	end)

	-- Fails if a README out of the template's form prints a page anyway.
	it("prints nothing and fails for a README out of the template's form", function()
		for _, readme in ipairs({
			"No title here.\n",
			(Template():gsub("[^\n]*%[Jig Boltgrip's Toolkit%][^\n]*\n$", "")),
			(Template():gsub("part of %[Jig", "part of ![Jig")), -- an image, which the page leaves out
			(Template():gsub("(JigBoltgripToolkit)%)%.\n$", "%1\n")), -- a link never closed
		}) do
			local out, code = Run(readme, "description")
			assert(code == 1 and out:match("^curseforge%-page: "), out)
		end
	end)
end)
