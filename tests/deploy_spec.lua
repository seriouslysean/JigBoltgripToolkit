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

local function Deploy(module, addons)
	return Sh(("cd %q && JBT_DECK_CONFIG=/dev/null JBT_MAC_ADDONS=%q bash %q/tests/deploy.sh mac"):format(module, addons, kit))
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
