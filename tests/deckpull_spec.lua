-- tools/deck-pull.sh, deck-session.sh and perf-deck run for real against a temporary game folder, through a stand-in ssh
-- that runs the remote command here. Its path has the spaces and brackets of the Deck's.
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
	os.execute(("mkdir -p %q"):format(path:gsub("/[^/]*$", "")))
	local file = assert(io.open(path, "w"))
	file:write(text)
	file:close()
end
local function Sh(command)
	local pipe = assert(io.popen(command .. " 2>&1; echo \"exit $?\""))
	local out = pipe:read("*a")
	pipe:close()
	return out:gsub("exit (%d+)\n$", ""), tonumber(out:match("exit (%d+)\n$"))
end

describe("tools/deck-pull.sh", function()
	local root, game, saved, pulls, env

	local function Save(lines, open)
		local out = { "\nModDB = {", '["enabled"] = true,', '["devLog"] = {' }
		for _, line in ipairs(lines) do out[#out + 1] = '"' .. line:gsub('"', '\\"') .. '",' end
		if not open then out[#out + 1] = "},\n}" end
		Write(saved .. "/Mod.lua", table.concat(out, "\n") .. "\n")
	end
	local function Run(tool) return Sh(env .. kit .. "/tools/" .. tool) end
	local function Kept() return Read(pulls .. "/logs/Mod.log") end
	local function Numbered(first, last)
		local lines = {}
		for index = first, last do lines[#lines + 1] = ("10:%02d:%02d step n=%d"):format(index / 60, index % 60, index) end
		return lines
	end

	before_each(function()
		root = assert(io.popen("mktemp -d")):read("*l")
		game = root .. "/Program Files (x86)/_forever_"
		saved = game .. "/WTF/Account/1#1/SavedVariables"
		pulls = root .. "/pulls"
		Write(root .. "/mods/Mod/Mod.toc", "## Title: Mod\n")
		-- rsync calls: ssh -o X -o Y host command...
		Write(root .. "/bin/ssh", '#!/bin/sh\necho login >>"' .. root .. '/logins"\nshift 5\nexec sh -c "$*"\n')
		os.execute(("chmod +x %q; mkdir -p %q"):format(root .. "/bin/ssh", game .. "/Interface/AddOns"))
		env = ("PATH=%q:$PATH JBT_DECK_CONFIG=/none JBT_DECK_HOST=deck JBT_DECK_ADDONS=%q JBT_DECK_SAVED=%q JBT_DECK_PULLS=%q TOOLKIT_MODULES=%q "):format(
			root .. "/bin", game .. "/Interface/AddOns", saved, pulls, root .. "/mods/Mod")
	end)
	after_each(function() os.execute(("rm -rf %q"):format(root)) end)

	it("copies the module's file, taint.log and screenshots in one login, and nothing else", function()
		Save({ "2026-12-12 10:00:00 session client=1" })
		Write(saved .. "/Other.lua", "OtherDB = {}\n")
		Write(game .. "/Logs/taint.log", "taint\n")
		Write(game .. "/Logs/Client.log", "client\n")
		Write(game .. "/Screenshots/a.jpg", "picture")
		local out, code = Run("deck-pull.sh")
		assert.equal(0, code, out)
		local copy = pulls .. "/game"
		assert.equal("picture", Read(copy .. "/Screenshots/a.jpg"))
		assert.equal("taint\n", Read(copy .. "/Logs/taint.log"))
		assert.is_nil(Read(copy .. "/Logs/Client.log"))
		assert.is_nil(Read(copy .. "/WTF/Account/1#1/SavedVariables/Other.lua"))
		assert.equal("login\n", Read(root .. "/logins"))
		assert.matches("pull seconds=%d+ files=3 Mod:added=1,gap=no,undated=0", Read(pulls .. "/pulls.log"))
	end)

	it("adds only new lines, dates each, and keeps those the game has dropped", function()
		Save({ "09:00:00 step n=0", "", "2026-12-12 23:59:58 session client=1", "23:59:59 said text=\"hi\"" })
		Run("deck-pull.sh")
		Save({ "23:59:59 said text=\"hi\"", "00:00:01 step n=2" })
		-- A run of one line is too short to trust while the last copy held more, so this reads as a gap.
		assert.matches("gap=yes", (Run("deck-pull.sh")))

		os.execute(("rm -rf %q"):format(pulls))
		local lines = Numbered(1, 30)
		table.insert(lines, 1, "2026-12-11 10:00:00 session client=1")
		Save(lines)
		Run("deck-pull.sh")
		lines = Numbered(6, 30)
		lines[#lines + 1] = "23:59:59 late"
		lines[#lines + 1] = "00:00:01 next"
		Save(lines)
		assert.matches("added=2 gap=no undated=0", (Run("deck-pull.sh")))
		assert.matches("added=0 gap=no", (Run("deck-pull.sh")))
		local kept = Kept()
		assert.equal(33, select(2, kept:gsub("\n", "")))
		assert.matches("2026%-12%-11 10:00:01 step n=1\n", kept)
		assert.matches("2026%-12%-11 23:59:59 late\n2026%-12%-12 00:00:01 next\n$", kept)
	end)

	it("does not guess the day of a line from before the first dated one", function()
		Save({ "09:00:00 step n=0", "2026-12-12 10:00:00 session client=1" })
		assert.matches("added=2 gap=no undated=1", (Run("deck-pull.sh")))
		assert.equal("0000-00-00 09:00:00 step n=0\n2026-12-12 10:00:00 session client=1\n", Kept())
	end)

	it("keeps what it has when the saved file is cut short, and catches up after", function()
		Save({ "2026-12-12 10:00:00 session client=1" })
		Run("deck-pull.sh")
		Save({ "2026-12-12 10:00:00 session client=1", "10:00:01 step n=1" }, true)
		local out, code = Run("deck-pull.sh")
		assert.equal(1, code)
		assert.matches("Mod unreadable", out)
		Save({ "2026-12-12 10:00:00 session client=1", "10:00:01 step n=1" })
		assert.matches("added=1 gap=no", (Run("deck-pull.sh")))
		assert.equal("2026-12-12 10:00:00 session client=1\n2026-12-12 10:00:01 step n=1\n", Kept())
	end)

	it("the readers work from the folder with no login, names masked", function()
		Save({ '2026-12-12 10:00:00 session client=1 addon="abc1234@01 x" character="Some One"',
			"10:05:00 cpu avg_ms=0.1 peak_ms=60.5 over_5ms=3 over_10ms=2 over_50ms=1",
			"10:05:00 memory own_kb=10 login_kb=8 growth_kb=2 all_lua_mb=1",
			'11:00:00 lua error message="x"', "11:00:00 [Mod.lua]:1\\n[Mod.lua]:2" })
		Run("deck-pull.sh")
		os.execute(("rm %q"):format(root .. "/logins"))
		local out, code = Run("deck-session.sh Mod abc")
		assert.equal(0, code, out)
		assert.matches("character=<masked>", out)
		assert.not_matches("Some One", out)
		assert.matches("%[Mod.lua%]:1\n      %[Mod.lua%]:2", out)
		out, code = Run("perf-deck")
		assert.equal(1, code) -- the 50 ms frame
		assert.matches("Mod +2026%-12%-12 10:05:00 +0.1 +60.5 +3 +2 +1\n", out)
		assert.matches("Mod +10 +8 +2 +1\n", out)
		Save({ "2026-12-12 12:00:00 session client=1", "12:05:00 cpu avg_ms=0.1 peak_ms=9.5 over_5ms=3.0 over_10ms=0.0 over_50ms=0.0" })
		Run("deck-pull.sh")
		assert.equal(0, select(2, Run("perf-deck 1"))) -- the newest session has none
		os.execute(("rm %q"):format(root .. "/logins"))
		assert.is_nil(Read(root .. "/logins"))
	end)
end)
