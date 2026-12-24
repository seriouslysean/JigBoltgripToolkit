-- tools/sync-modules.sh run for real against temporary fake modules: what it copies, what it leaves alone, and its exit.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$") or "."
local kit = assert(io.popen("cd " .. here .. "/.. && pwd")):read("*l")

local function Read(path)
	local file = io.open(path)
	if not file then return nil end
	local text = file:read("*a")
	file:close()
	return text
end
local function Write(path, text)
	local file = io.open(path, "w")
	if not file then -- a folder is made only when it is missing, since each one starts a program
		os.execute(("mkdir -p %q"):format(path:gsub("/[^/]*$", "")))
		file = assert(io.open(path, "w"))
	end
	file:write(text)
	file:close()
end
local function Sh(command)
	local pipe = assert(io.popen(command .. " 2>&1; echo \"exit $?\""))
	local out = pipe:read("*a")
	pipe:close()
	return out:gsub("exit (%d+)\n$", ""), tonumber(out:match("exit (%d+)\n$"))
end

-- The names the script copies are the ones conformance lists, read here from the same place.
local function Names(list)
	local names = {}
	for name in (Read(kit .. "/tests/conformance.lua"):match("local " .. list .. " = (%b{})")):gmatch('"([^"]+)"') do
		names[#names + 1] = name
	end
	return names
end
local files = Names("KIT_FILES")
for _, name in ipairs(Names("SHARED")) do files[#files + 1] = "tests/" .. name end
local kitMinor = Read(kit .. "/JigBoltgripToolkit.lua"):match('MAJOR, MINOR = "[^"]+", (%d+)')

describe("tools/sync-modules.sh", function()
	local root, mods

	-- A module with stale embedded files, an AGENTS.md whose first section is old, and a check that exits `code`.
	local function Module(name, opts)
		opts = opts or {}
		local dir = root .. "/" .. name
		local lib = dir .. "/Libs/JigBoltgripToolkit"
		for _, file in ipairs(files) do Write(lib .. "/" .. file, "old " .. file .. "\n") end
		Write(lib .. "/JigBoltgripToolkit.lua", ('local MAJOR, MINOR = "JigBoltgripToolkit-2.0", %s\nold\n'):format(opts.minor or kitMinor - 1))
		if opts.oneFile then
			os.remove(lib .. "/Work.lua")
			Write(lib .. "/JigBoltgripToolkit.lua", 'local MAJOR, MINOR = "JigBoltgripToolkit-1.0", 110\n')
		end
		Write(lib .. "/tests/stray.lua", "left alone\n")
		Write(dir .. "/AGENTS.md", "# Title\n\nintro\n\n## Toolkit\n\nold opening\n\n## Own rules\n\nmine\n")
		Write(dir .. "/Core.lua", "own code\n")
		Write(dir .. "/scripts/check", ("#!/usr/bin/env bash\necho ran >>%s/ran\n[ %d = 0 ] || echo 'FAIL specs (0 s)'\nexit %d\n"):format(root, opts.exit or 0, opts.exit or 0))
		os.execute(("chmod +x %q"):format(dir .. "/scripts/check"))
		mods[#mods + 1] = dir
		return dir, lib
	end
	local function Run(flag)
		return Sh(("TOOLKIT_MODULES=%q %q/tools/sync-modules.sh %s"):format(table.concat(mods, " "), kit, flag or ""))
	end

	before_each(function()
		root = assert(io.popen("mktemp -d")):read("*l")
		mods = {}
	end)
	after_each(function() os.execute(("rm -rf %q"):format(root)) end)

	it("copies the kit's files and opening, touches nothing else, and runs the check", function()
		local dir, lib = Module("alpha")
		local out, code = Run()
		assert.are.equal(0, code)
		assert.truthy(out:find("alpha: synced", 1, true))
		assert.truthy(out:find("scripts/check exit 0", 1, true))
		for _, file in ipairs(files) do
			assert.are.equal(Read(kit .. "/" .. file), Read(lib .. "/" .. file), file)
		end
		local opening = Read(kit .. "/tests/agents-opening.md"):gsub("%s+$", "")
		assert.are.equal("# Title\n\nintro\n\n" .. opening .. "\n\n## Own rules\n\nmine\n", Read(dir .. "/AGENTS.md"))
		assert.are.equal("left alone\n", Read(lib .. "/tests/stray.lua"))
		assert.are.equal("own code\n", Read(dir .. "/Core.lua"))
		-- Fails if a new copy script from the skeleton never reaches a module, or arrives unable to run.
		for _, script in ipairs({ "scripts/deploy-deck", "scripts/deploy-mac" }) do
			assert.are.equal(Read(kit .. "/skeleton/" .. script), Read(dir .. "/" .. script), script)
			assert.are.equal(0, select(2, Sh(("test -x %q"):format(dir .. "/" .. script))), script)
		end
		assert.are.equal("ran\n", Read(root .. "/ran"))
		out = Run()
		assert.truthy(out:find("alpha: unchanged; scripts/check exit 0", 1, true))
	end)

	it("lists what differs and changes nothing with --dry-run", function()
		local dir, lib = Module("alpha")
		local out, code = Run("--dry-run")
		assert.are.equal(0, code)
		assert.truthy(out:find("alpha: differs", 1, true))
		assert.truthy(out:find("AGENTS.md", 1, true))
		assert.are.equal("old Work.lua\n", Read(lib .. "/Work.lua"))
		assert.truthy(Read(dir .. "/AGENTS.md"):find("old opening", 1, true))
		assert.is_nil(Read(root .. "/ran"))
	end)

	it("skips a module on the one-file kit and one whose core is newer, and syncs the rest", function()
		local _, oldLib = Module("one", { oneFile = true })
		local _, newLib = Module("newer", { minor = kitMinor + 1 })
		Module("plain")
		local out, code = Run()
		assert.are.equal(0, code)
		assert.truthy(out:find("one: skipped, it embeds the one-file kit", 1, true))
		assert.truthy(out:find("newer: skipped, its core MINOR " .. kitMinor + 1, 1, true))
		assert.truthy(out:find("plain: synced", 1, true))
		assert.is_nil(Read(oldLib .. "/Work.lua"))
		assert.are.equal("old Work.lua\n", Read(newLib .. "/Work.lua"))
		assert.are.equal("ran\n", Read(root .. "/ran"))
	end)

	-- Fails if a module's workflows keep calling the kit's at another commit than the one its embedded files come from, so
	-- the release job's compare would fail, or if the dry run hides the module's kit, pin or released kit.
	it("points every module's workflows at this checkout's commit, and the dry run says each module's kit, pin and release", function()
		local dir = Module("Alpha")
		local old, other = ("a"):rep(40), ("b"):rep(40)
		local ci = "jobs:\n  test:\n    uses: seriouslysean/JigBoltgripToolkit/.github/workflows/module-ci.yml@" .. old .. "\n"
		local release = "jobs:\n  release:\n    uses: seriouslysean/JigBoltgripToolkit/.github/workflows/module-release.yml@" .. other
			.. "\n    with: { note: other@" .. old .. " }\n"
		Write(dir .. "/.github/workflows/ci.yml", ci)
		Write(dir .. "/.github/workflows/release.yml", release)
		local out = Run("--dry-run")
		assert.truthy(out:find("Alpha: differs[^\n]*%.github/workflows/ci%.yml[^\n]*%.github/workflows/release%.yml"), out)
		assert.truthy(out:find(("; kit %d, pin aaaaaaa,bbbbbbb, released none"):format(kitMinor - 1), 1, true), out)
		assert.are.equal(ci, Read(dir .. "/.github/workflows/ci.yml"))
		Run()
		local head = assert(io.popen(("git -C %q rev-parse HEAD"):format(kit))):read("*l")
		assert.are.equal(ci:gsub(old, head), Read(dir .. "/.github/workflows/ci.yml"))
		assert.are.equal((release:gsub("module%-release%.yml@" .. other, "module-release.yml@" .. head)), Read(dir .. "/.github/workflows/release.yml"),
			"only the kit's calls change")
		out = Run("--dry-run")
		assert.truthy(out:find(("Alpha: unchanged; kit %s, pin %s, released none"):format(kitMinor, head:sub(1, 7)), 1, true), out)
	end)

	-- Fails if a module's TOC keeps its own addon menu functions, or never gets the core's, so the menu skips the module or
	-- conformance fails on the next sync.
	local MENU = "## AddonCompartmentFunc: JigBoltgripToolkit_OnAddonCompartmentClick\n"
		.. "## AddonCompartmentFuncOnEnter: JigBoltgripToolkit_OnAddonCompartmentEnter\n"
		.. "## AddonCompartmentFuncOnLeave: JigBoltgripToolkit_OnAddonCompartmentLeave\n"
	for _, case in ipairs({
		{ what = "replaces its own menu lines", toc = "## Version: x\n## IconTexture: i\n## AddonCompartmentFunc: Mine_Click\n"
			.. "## AddonCompartmentFuncOnEnter: Mine_Enter\n\nCore.lua\n", want = "## Version: x\n## IconTexture: i\n" .. MENU .. "\nCore.lua\n" },
		{ what = "adds them after the icon", toc = "## Version: x\n## IconTexture: i\n\nCore.lua\n",
			want = "## Version: x\n## IconTexture: i\n" .. MENU .. "\nCore.lua\n" },
		{ what = "adds them after the version with no icon", toc = "## Version: x\n## X-License: GPL-3.0\n\nCore.lua\n",
			want = "## Version: x\n" .. MENU .. "## X-License: GPL-3.0\n\nCore.lua\n" },
	}) do
		it("points a module's TOC at the core's addon menu functions: " .. case.what, function()
			local dir = Module("Alpha")
			Write(dir .. "/Alpha.toc", case.toc)
			Run()
			assert.are.equal(case.want, Read(dir .. "/Alpha.toc"))
			assert.truthy(Run():find("Alpha: unchanged", 1, true))
		end)
	end

	it("exits non-zero and shows the check's code when a module's check fails", function()
		Module("alpha", { exit = 3 })
		Module("beta")
		local out, code = Run()
		assert.are.equal(1, code)
		assert.truthy(out:find("alpha: synced[^\n]*scripts/check exit 3"))
		assert.truthy(out:find("FAIL specs", 1, true))
		assert.truthy(out:find("beta: synced[^\n]*scripts/check exit 0"))
	end)
end)
