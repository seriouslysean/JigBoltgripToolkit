-- Conformance's list rules (docs/rules.md, "README", "Changelog"), run on pages made up for each case.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$") or "."
local conformance = assert(io.popen("cd " .. here .. " && pwd")):read("*l") .. "/conformance.lua"
local lua = assert(io.popen("command -v lua5.1 || command -v lua")):read("*l")

-- Runs the list check on a README and a CHANGELOG; true when it passes, and the output.
local function Passes(readme, changelog)
	local paths = {}
	for index, text in ipairs({ readme, changelog }) do
		paths[index] = os.tmpname()
		local file = assert(io.open(paths[index], "w"))
		file:write(text)
		file:close()
	end
	local pipe = assert(io.popen(("%q %q --lists %q %q 2>&1; echo \"exit $?\""):format(lua, conformance, paths[1], paths[2])))
	local output = pipe:read("*a")
	pipe:close()
	for _, path in ipairs(paths) do os.remove(path) end
	return output:find("exit 0") ~= nil, output
end

local page = "Question?\n\n> Story ends here.\n\n## Features\n\n- %s\n\n## Settings\n\n- %s\n\n## Bugs, Suggestions?\n\n- %s\n"

describe("the list check", function()
	-- Fragment bullets ending in a period reached the project pages of two modules, and a Settings bullet used a colon.
	for _, case in ipairs({
		{ what = "fragments with no period pass", passes = true,
			readme = page:format("Marks items", "**Enable** turns it on or off", "Other sections are free."),
			changelog = "## v0.1.0 (2026-12-20)\n\n### Added\n\n- Marks items\n" },
		{ what = "a Features bullet ending in a period fails", passes = false,
			readme = page:format("Marks items.", "**Enable** turns it on or off", "x"), changelog = "" },
		{ what = "a Settings bullet with a colon after its option fails", passes = false,
			readme = page:format("Marks items", "**Enable**: turns it on or off", "x"), changelog = "" },
		{ what = "a Settings bullet with a period fails in a file with Windows line ends", passes = false,
			readme = page:format("Marks items", "**Enable** turns it on or off.", "x"):gsub("\n", "\r\n"), changelog = "" },
		{ what = "a CHANGELOG bullet ending in a period fails", passes = false,
			readme = page:format("Marks items", "**Enable** turns it on or off", "x"),
			changelog = "## v0.1.0 (2026-12-20)\n\n- Marks items.\n" },
	}) do
		it(case.what, function()
			local passes, output = Passes(case.readme, case.changelog)
			assert(passes == case.passes, case.what .. ": " .. output)
		end)
	end
end)
