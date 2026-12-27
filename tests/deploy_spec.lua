-- tests/deploy.sh run for real with the mac target, on a module in a temporary git repository (decision 0133).
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$") or "."
local kit = assert(io.popen("cd " .. here .. "/.. && pwd")):read("*l")

local function Sh(command)
	local pipe = assert(io.popen(command .. " 2>&1; echo \"exit=$?\""))
	local out = pipe:read("*a")
	pipe:close()
	return out, tonumber(out:match("exit=(%d+)%s*$"))
end

-- A module with a TOC, a passing scripts/check and a tests folder the copy must leave out, and an AddOns folder.
local function Setup()
	local root = (Sh("mktemp -d")):match("^(%S+)")
	local module, addons = root .. "/Mod", root .. "/AddOns"
	Sh(("mkdir -p %q/scripts %q/tests %q && cd %q && printf '## Title: Mod\\n## Version: @project-version@\\n' > Mod.toc")
		:format(module, module, addons, module))
	Sh(("cd %q && printf '#!/bin/sh\\nexit 0\\n' > scripts/check && chmod +x scripts/check && touch tests/x_spec.lua Core.lua")
		:format(module))
	Sh(("cd %q && git init -q && git add -A && git -c user.name=t -c user.email=t@t commit -q -m x"):format(module))
	return root, module, addons
end

local function Deploy(module, addons, flags)
	return Sh(("cd %q && JBT_DECK_CONFIG=/dev/null JBT_MAC_ADDONS=%q bash %q/tests/deploy.sh mac %s")
		:format(module, addons, kit, flags or ""))
end

describe("the Mac copy", function()
	-- Fails if the Mac copy leaves the TOC's token, so the corner line and the log name no commit.
	it("copies what the game loads and stamps the TOC with the commit", function()
		local root, module, addons = Setup()
		local out, code = Deploy(module, addons)
		local toc = assert(io.open(addons .. "/Mod/Mod.toc")):read("*a")
		local tests = io.open(addons .. "/Mod/tests/x_spec.lua")
		os.execute(("rm -rf %q"):format(root))
		assert.are.equal(0, code, out)
		assert.truthy(toc:find("\n## Version: %x%x%x%x%x%x%x@%d%d %x+ %d"), toc)
		assert.is_nil(tests)
	end)

	-- Fails if a player's copy loads a working build's file, or its version names the wrong level: a look at a beta that ran
	-- as a release, or as a working build, says nothing of what players get.
	it("drops the TOC's debug block from a release or beta copy and gives it that level's version", function()
		local root, module, addons = Setup()
		Sh(("cd %q && printf 'Core.lua\\n#@debug@\\nTroubleshooting.lua\\n#@end-debug@\\nSettings.lua\\n' >> Mod.toc && git add -A && "
			.. "git -c user.name=t -c user.email=t@t commit -q -m y"):format(module))
		local out, code = Deploy(module, addons, "--release")
		local released = assert(io.open(addons .. "/Mod/Mod.toc")):read("*a")
		local betaOut, betaCode = Deploy(module, addons, "--beta")
		local beta = assert(io.open(addons .. "/Mod/Mod.toc")):read("*a")
		local _, bothCode = Deploy(module, addons, "--beta --release")
		Deploy(module, addons)
		local working = assert(io.open(addons .. "/Mod/Mod.toc")):read("*a")
		os.execute(("rm -rf %q"):format(root))
		assert.are.equal(0, code, out)
		assert.truthy(released:find("\n## Version: 0%.0%.0%-%x%x%x%x%x%x%x@%d%d%.?%d? %x+ [%d:TZ-]+\nCore%.lua\nSettings%.lua\n$"), released)
		assert.are.equal(0, betaCode, betaOut)
		assert.truthy(beta:find("\n## Version: 0%.0%.0%-beta%-%x%x%x%x%x%x%x@%d%d%.?%d? %x+ [%d:TZ-]+\nCore%.lua\nSettings%.lua\n$"), beta)
		assert.are.equal(2, bothCode)
		assert.truthy(working:find("\nTroubleshooting.lua\n", 1, true), working)
	end)

	-- Fails if a flag the script doesn't know, or a second level, is taken for the Deck's host.
	it("takes no flag for the Deck's host", function()
		local root, module = Setup()
		for _, flags in ipairs({ "--beta --release", "--beta -v", "-v" }) do
			local out, code = Sh(("cd %q && JBT_DECK_CONFIG=/dev/null JBT_DECK_ADDONS=/none bash %q/tests/deploy.sh deck %s")
				:format(module, kit, flags))
			assert.are.equal(2, code, flags .. ": " .. out)
			assert.truthy(out:find("Unknown arguments", 1, true), out)
		end
		os.execute(("rm -rf %q"):format(root))
	end)

	-- Fails if a copy goes through a link into the checkout it points at.
	it("refuses a link in the AddOns folder", function()
		local root, module, addons = Setup()
		Sh(("ln -s %q %q/Mod"):format(module, addons))
		local out, code = Deploy(module, addons)
		local toc = assert(io.open(module .. "/Mod.toc")):read("*a")
		os.execute(("rm -rf %q"):format(root))
		assert.are.equal(2, code, out)
		assert.truthy(out:find("is a link", 1, true), out)
		assert.truthy(toc:find("@project-version@", 1, true), toc)
	end)
end)
