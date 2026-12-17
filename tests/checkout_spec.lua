-- conformance.lua run for real on a module checked out in a worktree inside its clone (decision 0131).
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$") or "."
local kit = assert(io.popen("cd " .. here .. "/.. && pwd")):read("*l")
local lua = assert(io.popen("command -v lua5.1 || command -v lua")):read("*l")

local function Sh(command)
	local pipe = assert(io.popen(command .. " 2>&1"))
	local out = pipe:read("*a")
	pipe:close()
	return out
end

describe("the embedded kit check", function()
	-- Fails if a module in <clone>/.claude/worktrees/<name> skips the comparison with the kit's checkout beside its clone.
	it("compares a worktree's embedded files with the kit beside its clone", function()
		local root = assert(io.popen("mktemp -d")):read("*l")
		local clone, worktree = root .. "/Mod", root .. "/Mod/.claude/worktrees/w"
		Sh(("ln -s %q %q/JigBoltgripToolkit && mkdir -p %q && git -C %q init -q && git -C %q -c user.name=t -c user.email=t@t commit -q --allow-empty -m x && git -C %q worktree add -q %q")
			:format(kit, root, clone, clone, clone, clone, worktree))
		-- A module made from the kit's skeleton, as tools/new-module.sh starts one.
		Sh(("cp -R %q/skeleton/. %q/ && mv %q/__ADDON__.toc %q/w.toc"):format(kit, worktree, worktree, worktree))
		local lib = worktree .. "/Libs/JigBoltgripToolkit"
		Sh(("mkdir -p %q/tests && cp %q/*.lua %q/ && cp %q/tests/*.lua %q/tests/*.sh %q/tests/*.md %q/tests/"):format(lib, kit, lib, kit, kit, kit, lib))
		-- The libraries the skeleton lists; an empty locale library is enough for the client check to read.
		Sh(("mkdir -p %q/Libs/LibStub %q/Libs/AceLocale-3.0 && cp %q/tests/LibStub.lua %q/Libs/LibStub/ && touch %q/Libs/AceLocale-3.0/AceLocale-3.0.lua")
			:format(worktree, worktree, kit, worktree, worktree))
		Sh(("echo '# stale' >> %q/tests/module-check.sh"):format(lib))
		local out = Sh(("cd %q && %q Libs/JigBoltgripToolkit/tests/conformance.lua ."):format(worktree, lua))
		os.execute(("rm -rf %q"):format(root))
		assert.truthy(out:find("FAIL the embedded tests/module-check.sh is the toolkit's", 1, true), out)
		assert.falsy(out:find("SKIP the embedded", 1, true), out)
	end)
end)
