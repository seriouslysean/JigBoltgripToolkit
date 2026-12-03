-- GPL-3.0 with additional terms under section 7: README.md, "License".

-- Conformance's client check, run as a module's checks run it, on files made up to the shape of addon code.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$") or "."
local conformance = assert(io.popen("cd " .. here .. " && pwd")):read("*l") .. "/conformance.lua"
local lua = assert(io.popen("command -v lua5.1 || command -v lua")):read("*l")

-- Runs the check on one file of code beside a .luacheckrc, and a library when given; true when it passes, and the output.
local function Passes(code, lint, library, interpreter)
	local dir = assert(io.popen("mktemp -d")):read("*l")
	for name, text in pairs({ ["Code.lua"] = code, [".luacheckrc"] = lint or "", ["Lib.lua"] = library or "" }) do
		local file = assert(io.open(dir .. "/" .. name, "w"))
		file:write(text)
		file:close()
	end
	local output = dir .. "/output"
	local status = os.execute(("cd %q && %q %q --client Code.lua %s >%q 2>&1"):format(dir, interpreter and interpreter(dir) or lua,
		conformance, library and "--libraries Lib.lua" or "", output))
	local text = assert(io.open(output)):read("*a")
	os.execute(("rm -rf %q"):format(dir))
	return status == 0, text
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
		-- A call guarded by a test of the same name is how code meets a client that lacks it (`if C_X.Y then C_X.Y() end`).
		{ what = "a call guarded by an if on the same name passes", passes = true,
			code = "if C_Item.MadeUpClientFunction then C_Item.MadeUpClientFunction() end" },
		{ what = "a call guarded by an and on the same name passes", passes = true,
			code = "local link = MadeUpClientFunction and MadeUpClientFunction()" },
		{ what = "a call guarded by a test of another name fails", passes = false,
			code = "if C_Item.GetItemCount then C_Item.MadeUpClientFunction() end" },
		{ what = "a namespaced name read but never called passes", passes = true, code = "local probe = C_Item.MadeUpClientFunction" },
		-- Each call is resolved from the instructions that feed it, not from the names the file reads anywhere.
		{ what = "a call through a local alias fails", passes = false, code = "local call = MadeUpClientFunction\ncall()" },
		{ what = "a call through an alias made in an outer function fails", passes = false,
			code = "local call = MadeUpClientFunction\nlocal function Run() call() end\nRun()" },
		{ what = "a call through an alias made two functions out, in a function of one parameter, fails", passes = false,
			code = "local call = MadeUpClientFunction\nlocal function Outer() return function(one) call(one) end end\nOuter()(1)" },
		{ what = "a local function called where the same name is read as a global elsewhere passes", passes = true,
			code = "do local function MadeUpClientFunction() end MadeUpClientFunction() end\nprint(MadeUpClientFunction)" },
		-- A call is checked only when its function's origin is certain; an uncertain one is never named.
		{ what = "a call through an upvalue set again later names nothing", passes = true,
			code = "local call = MadeUpClientFunction\nlocal function Run() call() end\ncall = GetTime\nRun()" },
		{ what = "a call through a local set on two branches names nothing", passes = true,
			code = "local call\nif flag then call = MadeUpClientFunction else call = GetTime end\ncall()" },
		{ what = "a call through a local set again inside a loop names nothing", passes = true,
			code = "local call = GetTime\nfor _ = 1, 2 do call() call = MadeUpClientFunction end" },
		{ what = "a call through a local set on two branches, the made-up one last, names nothing", passes = true,
			code = "local call\nif flag then call = GetTime else call = MadeUpClientFunction end\ncall()" },
		{ what = "a call through a local set again inside a loop, the made-up one first, names nothing", passes = true,
			code = "local call = MadeUpClientFunction\nfor _ = 1, 2 do call() call = GetTime end" },
		{ what = "a capture in a numeric for body, set again after, names nothing", passes = true,
			code = "for i = 1, 1 do\n\tlocal f = MadeUpClientFunction\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tf = GetTime\n\trun()\nend" },
		{ what = "a capture in a numeric for body, set again after, the made-up one last, names nothing", passes = true,
			code = "for i = 1, 1 do\n\tlocal f = GetTime\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tf = MadeUpClientFunction\n\trun()\nend" },
		{ what = "a capture in a numeric for body, set again by a second closure, names nothing", passes = true,
			code = "for i = 1, 1 do\n\tlocal f = MadeUpClientFunction\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tlocal function set() f = GetTime end\n\tset()\n\trun()\nend" },
		{ what = "a capture in a numeric for body, set again by a second closure, the made-up one last, names nothing", passes = true,
			code = "for i = 1, 1 do\n\tlocal f = GetTime\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tlocal function set() f = MadeUpClientFunction end\n\tset()\n\trun()\nend" },
		{ what = "a capture in a generic for body, set again after, names nothing", passes = true,
			code = "for _ in pairs({ 1 }) do\n\tlocal f = MadeUpClientFunction\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tf = GetTime\n\trun()\nend" },
		{ what = "a capture in a generic for body, set again after, the made-up one last, names nothing", passes = true,
			code = "for _ in pairs({ 1 }) do\n\tlocal f = GetTime\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tf = MadeUpClientFunction\n\trun()\nend" },
		{ what = "a capture in a generic for body, set again by a second closure, names nothing", passes = true,
			code = "for _ in pairs({ 1 }) do\n\tlocal f = MadeUpClientFunction\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tlocal function set() f = GetTime end\n\tset()\n\trun()\nend" },
		{ what = "a capture in a generic for body, set again by a second closure, the made-up one last, names nothing", passes = true,
			code = "for _ in pairs({ 1 }) do\n\tlocal f = GetTime\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tlocal function set() f = MadeUpClientFunction end\n\tset()\n\trun()\nend" },
		{ what = "a call whose arguments branch still fails", passes = false, code = "MadeUpClientFunction(flag or 1)" },
		-- A library's own globals count as the addon's, and only those it sets.
		{ what = "a global a library sets through a computed key passes", passes = true, code = "MadeUpLibrary()",
			library = "local NAME = 'MadeUpLibrary'\n_G[NAME] = function() end" },
		{ what = "a name a library only holds as a string fails", passes = false, code = "MadeUpClientFunction()",
			library = "local name = 'MadeUpClientFunction'\nprint(name)" },
	}) do
		it(case.what, function()
			local passes, output = Passes(case.code, case.lint, case.library)
			assert(passes == case.passes, case.what .. ": " .. output)
		end)
	end

	-- What the listing names, pinned: a load and a call in one run, or a capture written only at its declaration, is named;
	-- a value that depends on a branch, or a capture written later, is not.
	local listing = dofile(here .. "/listing.lua")
	local luac = listing.Compiler(lua)
	local function Calls(code)
		local path = os.tmpname()
		local file = assert(io.open(path, "w"))
		file:write(code)
		file:close()
		local names = {}
		for _, call in ipairs(listing.Read(luac, path).calls) do names[#names + 1] = call.name end
		os.remove(path)
		table.sort(names)
		return table.concat(names, " ")
	end
	for _, case in ipairs({
		{ what = "a load and call inside a numeric for", names = "Made", code = "for i = 1, 2 do Made(i) end" },
		{ what = "a load and call inside a generic for", names = "Made pairs", code = "for k in pairs(t) do Made(k) end" },
		{ what = "a load and call inside a while", names = "Made", code = "while flag do Made() end" },
		{ what = "a load and call inside a repeat", names = "Made", code = "repeat Made() until flag" },
		{ what = "a repeat wholly between the load and the call", names = "Made",
			code = "local f = Made\nrepeat local x = 1 until x\nf()" },
		{ what = "a call of an or", names = "", code = "(A or B)()" },
		{ what = "a call through a local set to an or", names = "", code = "local f = A or B\nf()" },
		{ what = "a capture declared nil and set once later", names = "",
			code = "local f\nf = Made\nlocal function run() f() end\nrun()" },
		{ what = "two scopes that reuse a register", names = "A B", code = "do local f = A f() end\ndo local g = B g() end" },
		{ what = "recursion through a local function with an unchanged nested capture", names = "Made",
			code = "local f = Made\nlocal function walk(n)\n\tlocal function inner() f() end\n"
				.. "\tif n > 0 then inner() walk(n - 1) end\nend\nwalk(1)" },
		{ what = "a straight-line reassignment", names = "B", code = "local f = A\nf = B\nf()" },
		{ what = "a capture in a numeric for body set to A, then to B after", names = "",
			code = "for i = 1, 1 do\n\tlocal f = A\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tf = B\n\trun()\nend" },
		{ what = "a capture in a numeric for body set to A, then to B by a second closure", names = "",
			code = "for i = 1, 1 do\n\tlocal f = A\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tlocal function set() f = B end\n\tset()\n\trun()\nend" },
		{ what = "a capture in a generic for body set to A, then to B after", names = "pairs",
			code = "for _ in pairs({ 1 }) do\n\tlocal f = A\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tf = B\n\trun()\nend" },
		{ what = "a capture in a generic for body set to A, then to B by a second closure", names = "pairs",
			code = "for _ in pairs({ 1 }) do\n\tlocal f = A\n\tlocal run\n\tdo local a, b = 0, 0 run = function() f() end end\n\tlocal function set() f = B end\n\tset()\n\trun()\nend" },
	}) do
		it("names " .. (case.names == "" and "nothing" or case.names) .. " for " .. case.what, function()
			local names = Calls(case.code)
			assert(names == case.names, case.what .. ": " .. names)
		end)
	end

	-- Another version's compiler lists other instructions, so the check would read them wrong.
	it("refuses a compiler that is not Lua 5.1's, saying so", function()
		local passes, output = Passes("local now = GetTime()", nil, nil, function(dir)
			os.execute(("ln -s %q %q/lua && printf '#!/bin/sh\\necho Lua 5.4.6\\n' >%q/luac && chmod +x %q/luac"):format(lua, dir, dir, dir))
			return dir .. "/lua"
		end)
		assert(not passes and output:find("is not Lua 5.1's compiler", 1, true), output)
	end)

	-- The list holds what this client loads: a vanilla-only FrameXML function is out, a mainline loot call is in.
	it("lists only what Forever's TOCs load", function()
		local api = dofile(here .. "/clientapi.lua")
		assert(api.used.BankFrameBagButton_OnLoad == nil and api.used.GetLootRollItemLink ~= nil
			and api.used.GetTrainerServiceInfo ~= nil)
	end)
end)
