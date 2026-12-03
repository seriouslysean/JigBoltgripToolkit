-- GPL-3.0 with additional terms under section 7: README.md, "License".

-- Conformance's client check, run as a module's checks run it, on files made up to the shape of addon code.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$") or "."
local conformance = assert(io.popen("cd " .. here .. " && pwd")):read("*l") .. "/conformance.lua"
local lua = assert(io.popen("command -v lua5.1 || command -v lua")):read("*l")

-- Runs the check on one file of code beside a .luacheckrc; true when it passes.
local function Passes(code, lint)
	local dir = assert(io.popen("mktemp -d")):read("*l")
	for name, text in pairs({ ["Code.lua"] = code, [".luacheckrc"] = lint or "" }) do
		local file = assert(io.open(dir .. "/" .. name, "w"))
		file:write(text)
		file:close()
	end
	local status = os.execute(("cd %q && %q %q --client Code.lua >/dev/null 2>&1"):format(dir, lua, conformance))
	os.execute(("rm -rf %q"):format(dir))
	return status == 0
end

describe("the client check", function()
	-- A call to a function the client lacks passed every check and failed in the game. GetLootSourceInfo stands for a
	-- native neither the docs nor Blizzard's own Lua name: only a declaration with a reason lets it pass.
	for _, case in ipairs({
		{ what = "a call to a made-up function fails", passes = false, code = "MadeUpClientFunction()" },
		{ what = "a call to a documented function passes", passes = true, code = "local now = GetTime()" },
		{ what = "a call to a native only Blizzard's own Lua makes passes", passes = true, code = "CreateFrame('Frame')" },
		{ what = "a documented namespaced function passes", passes = true, code = "C_Timer.After(1, print)" },
		{ what = "a made-up namespaced function fails", passes = false, code = "C_Timer.MadeUp(1)" },
		{ what = "a local function named like no client function passes", passes = true,
			code = "local function MadeUpClientFunction() end\nMadeUpClientFunction()" },
		{ what = "an undocumented native fails undeclared", passes = false, code = "GetLootSourceInfo(1)" },
		{ what = "an undocumented native passes declared with a reason", passes = true, code = "GetLootSourceInfo(1)",
			lint = "-- undocumented: GetLootSourceInfo, seen in game" },
		{ what = "a declaration without a reason fails", passes = false, code = "GetLootSourceInfo(1)",
			lint = "-- undocumented: GetLootSourceInfo" },
		{ what = "a declaration no call needs fails", passes = false, code = "local now = GetTime()",
			lint = "-- undocumented: GetLootSourceInfo, seen in game" },
	}) do
		it(case.what, function()
			assert(Passes(case.code, case.lint) == case.passes, case.what)
		end)
	end
end)
