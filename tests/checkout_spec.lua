-- conformance.lua run for real on a module whose embedded kit is compared with the toolkit's checkout beside its clone, at
-- the commit the module's workflows pin (decision 0131 for the worktree).
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$") or "."
local kit = assert(io.popen("cd " .. here .. "/.. && pwd")):read("*l")
local lua = assert(io.popen("command -v lua5.1 || command -v lua")):read("*l")
local GIT = "git -c user.name=t -c user.email=t@t -c commit.gpgsign=false"

local function Sh(command)
	local pipe = assert(io.popen(command .. " 2>&1"))
	local out = pipe:read("*a")
	pipe:close()
	return out
end

local function Line(command)
	return (Sh(command):gsub("%s+$", ""))
end

-- A toolkit checkout of the kit's files as they are now, with two commits: `old`, then `new` with a changed core. Made once,
-- because no run changes it and it costs more than all of them.
local root, toolkit, commits
setup(function()
	root = Line("mktemp -d")
	toolkit = root .. "/JigBoltgripToolkit"
	Sh(("mkdir -p %q && cd %q && git ls-files -z | xargs -0 tar -cf - | tar -xf - -C %q"):format(toolkit, kit, toolkit))
	Sh(("cd %q && git init -q && git add -A && %s commit -q -m old"):format(toolkit, GIT))
	commits = { old = Line(("git -C %q rev-parse HEAD"):format(toolkit)) }
	Sh(("cd %q && echo '-- newer' >> JigBoltgripToolkit.lua && %s commit -q -am new"):format(toolkit, GIT))
	commits.new = Line(("git -C %q rev-parse HEAD"):format(toolkit))
	commits.unknown = ("0"):rep(40)
end)
teardown(function() os.execute(("rm -rf %q"):format(root)) end)

-- A module in a worktree inside its clone embeds the files of `embeds` and pins `pins` in its workflows. Its TOC lists
-- `sharing`, if given, after Work.lua, and `prose` is a line of its docs and a comment in its code.
local function Run(embeds, pins, stale, sharing, prose)
	local clone, worktree = root .. "/Mod", root .. "/Mod/.claude/worktrees/w"
	Sh(("mkdir -p %q && git -C %q init -q && %s -C %q commit -q --allow-empty -m x && git -C %q worktree add -q %q")
		:format(clone, clone, GIT, clone, clone, worktree))
	-- A module made from the kit's skeleton, as tools/new-module.sh starts one, its workflows pinned.
	Sh(("cp -R %q/skeleton/. %q/ && mv %q/__ADDON__.toc %q/w.toc"):format(toolkit, worktree, worktree, worktree))
	Sh(("sed -i.bak 's/__KIT_COMMIT__/%s/' %q/.github/workflows/*.yml && rm %q/.github/workflows/*.bak")
		:format(commits[pins], worktree, worktree))
	local lib = worktree .. "/Libs/JigBoltgripToolkit"
	Sh(("mkdir -p %q && git -C %q archive %s JigBoltgripToolkit.lua Work.lua Share.lua tests | tar -xf - -C %q")
		:format(lib, toolkit, commits[embeds], lib))
	-- The libraries the skeleton lists; an empty locale library is enough for the client check to read.
	Sh(("mkdir -p %q/Libs/LibStub %q/Libs/AceLocale-3.0 && cp %q/tests/LibStub.lua %q/Libs/LibStub/ && touch %q/Libs/AceLocale-3.0/AceLocale-3.0.lua")
		:format(worktree, worktree, kit, worktree, worktree))
	if sharing then
		Sh(("echo 'ChatThrottleLib = {}' > %q/Libs/ChatThrottleLib.lua"):format(worktree))
		local file = assert(io.open(worktree .. "/w.toc"))
		local toc = file:read("*a")
		file:close()
		file = assert(io.open(worktree .. "/w.toc", "w"))
		file:write((toc:gsub("Work%.lua", "Work.lua\n" .. sharing)))
		file:close()
	end
	if stale then Sh(("echo '# stale' >> %q/tests/module-check.sh"):format(lib)) end
	if prose then
		Sh(("echo %q > %q/docs/note.md && echo %q >> %q/Core.lua && git -C %q add docs Core.lua")
			:format(prose, worktree, "-" .. prose, worktree, worktree))
	end
	local out = Sh(("cd %q && %q Libs/JigBoltgripToolkit/tests/conformance.lua ."):format(worktree, lua))
	os.execute(("rm -rf %q"):format(clone))
	return out
end

describe("the embedded kit check", function()
	-- Fails if a module in <clone>/.claude/worktrees/<name> skips the comparison with the kit's checkout beside its clone.
	it("compares a worktree's embedded files with the kit beside its clone", function()
		local out = Run("new", "new", true)
		assert.truthy(out:find("FAIL the embedded tests/module-check.sh is the toolkit's", 1, true), out)
		assert.falsy(out:find("SKIP the embedded", 1, true), out)
	end)

	-- Fails if a kit commit newer than the module's pin turns the module's check red, as it did before the pin was read.
	it("passes a module on its pinned kit while the toolkit's checkout is ahead, with a notice", function()
		local out = Run("old", "old")
		assert.truthy(out:find("PASS the embedded JigBoltgripToolkit.lua is the toolkit's", 1, true), out)
		assert.falsy(out:find("FAIL the embedded [%w%./%-]+ is the toolkit's"), out)
		assert.truthy(out:find("NOTE the toolkit's checkout differs from the pinned kit", 1, true), out)
	end)

	-- Fails if embedded files older than the pin pass, which the release would then refuse.
	it("fails embedded files that are not the pinned commit's", function()
		local out = Run("old", "new")
		assert.truthy(out:find("FAIL the embedded JigBoltgripToolkit.lua is the toolkit's", 1, true), out)
		assert.falsy(out:find("NOTE the toolkit's checkout differs", 1, true), out)
	end)

	-- Fails if a pin the toolkit's checkout does not have passes unchecked.
	it("fails a pin the toolkit's checkout does not have", function()
		local out = Run("new", "unknown")
		assert.truthy(out:find("FAIL the toolkit's checkout has the pinned commit", 1, true), out)
	end)
end)

describe("the sharing file's place in the TOC", function()
	-- Fails if a module passes whose sharing file finds no ChatThrottleLib as it loads: it could send nothing in the game.
	for sharing, verdict in pairs({
		["Libs/ChatThrottleLib.lua\nLibs/JigBoltgripToolkit/Share.lua"] = "PASS",
		["Libs/JigBoltgripToolkit/Share.lua\nLibs/ChatThrottleLib.lua"] = "FAIL",
		["Libs/JigBoltgripToolkit/Share.lua"] = "FAIL",
	}) do
		it("gets a " .. verdict .. " for " .. sharing:gsub("\n", ", then "), function()
			local out = Run("new", "new", false, sharing)
			assert.truthy(out:find(verdict .. " ChatThrottleLib loads before the kit's sharing file", 1, true), out)
		end)
	end
end)

describe("the person words of a module's docs", function()
	-- Fails if a module's docs may say who acts, or may not tell the module's own frame from Blizzard's.
	for prose, verdict in pairs({
		["- Label a find by how near its finder is to me."] = "FAIL",
		["- Run it when the owner asks."] = "FAIL",
		["- Hide it once we're done."] = "FAIL",
		["- Anchor our frame to the hint, which moves to its owner."] = "PASS",
	}) do
		it("get a " .. verdict .. " for " .. prose, function()
			local out = Run("new", "new", false, nil, prose)
			assert.truthy(out:find(verdict .. " docs and comments hold no person word", 1, true), out)
			assert.truthy(out:find("PASS Core.lua: comments carry no history", 1, true), out)
		end)
	end
end)
