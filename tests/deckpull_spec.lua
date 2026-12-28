-- tools/deck-pull.sh, deck-session.sh, deck-report.sh and perf-deck run for real against a temporary game folder, through a stand-in ssh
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

describe("tools/deck-pull.sh", function()
	local root, game, saved, pulls, copies, env

	-- As the game writes the kit's saved log: one string a session, from its dated line on, a line break as backslash n.
	local function Save(lines, open)
		local out, sessions = { "\nModDB = {", '["enabled"] = true,', '["logLevel"] = "working",', '["log"] = {' }, {}
		for _, line in ipairs(lines) do
			if #sessions == 0 or line:find("^%d+%-%d+%-%d+ ") then sessions[#sessions + 1] = {} end
			table.insert(sessions[#sessions], (line:gsub('"', '\\"')))
		end
		for _, session in ipairs(sessions) do out[#out + 1] = '"' .. table.concat(session, "\\n") .. '",' end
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
		copies = root .. "/.local/share/jbt-saves"
		os.execute(("mkdir -p %q"):format(root .. "/.local/share"))
		Write(root .. "/mods/Mod/Mod.toc", "## Title: Mod\n")
		-- rsync calls: ssh -o X -o Y host command...
		Write(root .. "/bin/ssh", '#!/bin/sh\necho login >>"' .. root .. '/logins"\nshift 5\ncd "' .. root .. '"\nexec sh -c "$*"\n')
		os.execute(("chmod +x %q; mkdir -p %q"):format(root .. "/bin/ssh", game .. "/Interface/AddOns"))
		env = ("PATH=%q:$PATH JBT_DECK_CONFIG=/none JBT_DECK_HOST=deck JBT_DECK_ADDONS=%q JBT_DECK_SAVED=%q JBT_DECK_PULLS=%q TOOLKIT_MODULES=%q "):format(
			root .. "/bin", game .. "/Interface/AddOns", saved, pulls, root .. "/mods/Mod")
	end)
	after_each(function() os.execute(("rm -rf %q"):format(root)) end)

	it("copies the module's file, taint.log, screenshots and Steam captures in one login, and nothing else", function()
		Save({ "2026-12-12 10:00:00 session client=1" })
		Write(saved .. "/Other.lua", "OtherDB = {}\n")
		Write(game .. "/Logs/taint.log", "taint\n")
		Write(game .. "/Logs/Client.log", "client\n")
		Write(game .. "/Screenshots/a.jpg", "picture")
		local steam = ".local/share/Steam/userdata/1/760/remote/42"
		Write(root .. "/" .. steam .. "/screenshots/20261216225159_1.jpg", "capture")
		Write(root .. "/" .. steam .. "/screenshots/thumbnails/20261216225159_1.jpg", "small")
		local out, code = Sh(env .. "JBT_DECK_STEAM_SHOTS=" .. steam .. " " .. kit .. "/tools/deck-pull.sh")
		assert.equal(0, code, out)
		local copy = pulls .. "/game"
		assert.equal("picture", Read(copy .. "/Screenshots/a.jpg"))
		assert.equal("capture", Read(copy .. "/42/screenshots/20261216225159_1.jpg"))
		assert.is_nil(Read(copy .. "/42/screenshots/thumbnails/20261216225159_1.jpg"))
		assert.equal("taint\n", Read(copy .. "/Logs/taint.log"))
		assert.is_nil(Read(copy .. "/Logs/Client.log"))
		assert.is_nil(Read(copy .. "/WTF/Account/1#1/SavedVariables/Other.lua"))
		assert.equal("login\n", Read(root .. "/logins"))
		assert.matches("pull seconds=%d+ files=4 Mod:added=1,gap=no,undated=0", Read(pulls .. "/pulls.log"))
	end)

	-- Fails if a copy made before main's last commit reads as current, or a branch's own commits go unsaid.
	it("says which commit each copy was made from, against main", function()
		local repo = root .. "/mods/Mod"
		local git = ("cd %q && export GIT_CONFIG_GLOBAL=/dev/null; git -c user.name=t -c user.email=t@t "):format(repo)
		Sh(git .. "init -q")
		local function Commit(name) return (Sh(git .. "commit -q --allow-empty -m " .. name .. " && git rev-parse HEAD"):gsub("%s", "")) end
		local first = Commit("first")
		Commit("second")
		Sh(git .. "update-ref refs/remotes/origin/main HEAD; git checkout -q --detach " .. first)
		local branch = Commit("branch")
		Save({ "2026-12-12 10:00:00 session client=1" })
		local function Copy(version)
			Write(game .. "/Interface/AddOns/Mod/Mod.toc", "## Title: Mod\n## Version: " .. version .. "\n")
			return (Run("deck-pull.sh"))
		end
		assert.matches("undated=0 copy=aaaaaaa behind=1 ahead=0\n", Copy("aaaaaaa@01 " .. first .. " 2026-12-12T10:00:00Z"))
		assert.matches("copy=bbbbbbb%+ behind=1 ahead=1\n", Copy("bbbbbbb+@012 " .. branch .. " 2026-12-12T10:00:00Z"))
		assert.matches("copy=v0.1.0%-beta.8\n", Copy("v0.1.0-beta.8"))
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

	-- Fails if short sessions are taken for a gap and added again as the oldest one goes, or if a session that ran past
	-- midnight after its first lines were dropped is dated a day early.
	it("adds one new session as the oldest goes, however short, and turns the day at midnight", function()
		local lines = {}
		for hour = 1, 20 do lines[hour] = ("2026-12-12 %02d:00:00 session client=1"):format(hour) end
		Save(lines)
		Run("deck-pull.sh")
		table.remove(lines, 1)
		lines[#lines + 1] = "2026-12-12 21:00:00 session client=1"
		lines[#lines + 1] = "10:00:00 step n=1"
		Save(lines)
		assert.matches("added=2 gap=no", (Run("deck-pull.sh")))
		assert.matches("2026%-12%-13 10:00:00 step n=1\n$", Kept())
	end)

	it("keeps a backslash before an n as the game wrote it, and still reads a log from an older kit", function()
		Save({ "2026-12-12 10:00:00 session client=1", "10:00:01 icon path=Interface\\\\new" })
		Run("deck-pull.sh")
		assert.equal("2026-12-12 10:00:00 session client=1\n2026-12-12 10:00:01 icon path=Interface\\\\new\n", Kept())
		os.execute(("rm -rf %q"):format(pulls))
		Write(saved .. "/Mod.lua", 'ModDB = {\n["devLog"] = {\n"2026-12-12 10:00:00 session client=1",\n"10:00:01 step n=1",\n},\n}\n')
		assert.matches("added=2 gap=no", (Run("deck-pull.sh")))
		assert.equal("2026-12-12 10:00:00 session client=1\n2026-12-12 10:00:01 step n=1\n", Kept())
	end)

	-- The Deck's half, run here as its systemd would.
	local function Keep(more)
		return Sh(("JBT_KEEP_SETTLE=0 %s bash %s/tools/deck-keep.sh keep %q %q"):format(more or "", kit, saved, copies))
	end
	local function Copies()
		return tonumber((Sh(("ls %q | grep -c 'tar.gz$'"):format(copies)):match("%d+")))
	end

	it("gets every line from the saves the Deck kept, though the game dropped them since", function()
		Save({ "2026-12-12 10:00:00 session client=1", "10:00:01 step n=1" })
		Run("deck-pull.sh")
		for part = 1, 3 do
			os.execute("sleep 1.1")
			local lines = Numbered(part * 100, part * 100 + 99)
			lines[1] = ("2026-12-12 10:00:00 session part=%d"):format(part)
			Save(lines)
			assert.equal(0, select(2, Keep()))
		end
		assert.equal(3, Copies())
		local out, code = Run("deck-pull.sh")
		assert.equal(0, code, out)
		local kept = Kept()
		for part = 1, 3 do assert.matches("step n=" .. part * 100 + 50 .. "\n", kept) end
		assert.equal("login\nlogin\n", Read(root .. "/logins"))
		Run("deck-pull.sh")
		assert.equal(kept, Kept())
	end)

	it("passes over a kept save older than what it has", function()
		Save({ "2026-12-12 10:00:00 session client=1" })
		Keep()
		os.execute("sleep 1.1")
		Save({ "2026-12-12 11:00:00 session client=2" })
		os.execute(("mv %q %q"):format(copies, copies .. "-late"))
		Run("deck-pull.sh")
		os.execute(("mv %q %q"):format(copies .. "-late", copies))
		Run("deck-pull.sh")
		assert.equal("2026-12-12 11:00:00 session client=2\n", Kept())
	end)

	it("the Deck copies a save once, only files with a log, keeps the newest, and stops when the disk is low", function()
		Write(saved .. "/Other.lua", "OtherDB = {}\n")
		Save({ "2026-12-12 10:00:00 session client=1" })
		assert.equal(0, select(2, Keep()))
		Keep()
		assert.equal(1, Copies())
		assert.equal("Mod.lua\n", (Sh(("cat %q/*.tar.gz | tar -tzf -"):format(copies))))
		for index = 2, 4 do
			os.execute("sleep 1.1")
			Save({ "2026-12-12 10:00:00 session client=" .. index })
			Keep("JBT_KEEP_NEWEST=2")
		end
		assert.equal(2, Copies())
		Save({ "2026-12-12 10:00:00 session client=9" })
		assert.equal(1, select(2, Keep("JBT_KEEP_MIN_FREE_KB=999999999999999")))
		assert.equal(2, Copies())
	end)

	-- The Mac's half, run here as its launchd would.
	it("the Mac keeps every account's saves apart, and all of them", function()
		local other = saved:gsub("1#1", "NAME")
		local archive = root .. "/saves"
		local function Each()
			-- The Deck's limit is set, which the Mac's copies must not take.
			return Sh(("JBT_KEEP_SETTLE=0 JBT_KEEP_NEWEST=2 bash %s/tools/deck-keep.sh keep-each %q %q"):format(kit,
				game .. "/WTF/Account", archive))
		end
		Save({ "2026-12-12 10:00:00 session client=1" })
		os.execute(("mkdir -p %q && cp %q %q"):format(other, saved .. "/Mod.lua", other))
		assert.equal(0, select(2, Each()))
		for index = 2, 3 do
			os.execute("sleep 1.1")
			Save({ "2026-12-12 10:00:00 session client=" .. index })
			Each()
		end
		local function In(account) return (Sh(("ls %q | grep -c 'tar.gz$'"):format(archive .. "/" .. account)):match("%d+")) end
		assert.equal("3", In("1#1"))
		assert.equal("1", In("NAME"))
	end)

	-- Fails if the job waits for a clock, misses an account, is loaded with nothing to watch or runs a command that copies
	-- nothing; and if taking it off leaves the job loaded or takes the copies too.
	it("the Mac's job starts on a save to any account, and removing it leaves the copies", function()
		local home, addons = root .. "/home", game .. "/Interface/AddOns"
		Write(root .. "/bin/launchctl", '#!/bin/sh\necho "$1" >>"' .. root .. '/launchctl"\n[ "$1" != print ]\n')
		os.execute(("chmod +x %q"):format(root .. "/bin/launchctl"))
		local function Mac(verb)
			return Sh(("%s HOME=%q JBT_MAC_ADDONS=%q bash %s/tools/deck-keep.sh mac %s"):format(env, home, addons, kit, verb))
		end
		assert.equal(2, select(2, Mac("install")))
		assert.is_nil(Read(root .. "/launchctl"))
		local other = saved:gsub("1#1", "NAME")
		os.execute(("mkdir -p %q %q"):format(saved, other))
		local out, code = Mac("install")
		assert.equal(0, code, out)
		assert.equal("bootout\nprint\nbootstrap\n", Read(root .. "/launchctl"))
		local unit = home .. "/Library/LaunchAgents/jbt-keep.plist"
		local watched = Read(unit):match("<key>WatchPaths</key><array>(.-)</array>")
		assert.equal(("<string>%s</string><string>%s</string>"):format(saved, other), watched)
		assert.not_matches("Interval", Read(unit))
		Save({ "2026-12-12 10:00:00 session client=1" })
		local command = {}
		for word in Read(unit):match("<key>ProgramArguments</key>%s*<array>(.-)</array>"):gmatch("<string>(.-)</string>") do
			command[#command + 1] = ("%q"):format(word)
		end
		out, code = Sh("JBT_KEEP_SETTLE=0 " .. table.concat(command, " "))
		assert.equal(0, code, out)
		local kept = home .. "/.local/share/jig-boltgrip-toolkit/mac/saves/1#1"
		assert.equal(0, select(2, Mac("remove")))
		assert.is_nil(Read(unit))
		assert.equal("bootout\nprint\nbootstrap\nbootout\n", Read(root .. "/launchctl"))
		assert.truthy((Sh(("cd %q && tar -xzOf *.tar.gz Mod.lua"):format(kept))):find("client=1", 1, true))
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

	local function Login(time, name)
		return ('2026-12-12 %s session client=1 build=2 addon="abc1234@01 x" character=%s level=4 build_kind=working'):format(time, name or "Some")
	end
	local function Log(module, lines) Write(pulls .. "/logs/" .. module .. ".log", table.concat(lines, "\n") .. "\n") end
	local function Report(more)
		local out, code = Run("deck-report.sh " .. (more or ""))
		return code == 0 and Read(out:match("([^\n]+)\n$")) or out, code
	end

	-- Fails if reading goes by the clock: an addon whose lines came late lost them, a fault among them, to the report before.
	it("the report takes what no report has, however late a log delivers it, and once", function()
		Log("Mod", { Login("10:00:00"), "2026-12-12 10:20:00 step n=1" })
		Log("Other", { Login("10:00:01"), "2026-12-12 10:05:00 step n=1" })
		assert.matches("## Faults\n\nNone", (Report("--no-pull")))
		assert.equal(3, select(2, Report("--no-pull")))
		Log("Other", { Login("10:00:01"), "2026-12-12 10:05:00 step n=1", "2026-12-12 10:17:00 blocked event=X addon=Other call=Y()",
			"2026-12-12 10:17:02 blocked again count=8 addon=Other call=Y()", "2026-12-12 10:18:00 action blocked index=0" })
		local facts = Report("--no-pull")
		assert.matches("10:17:00, at least 8 times, last 10:17:02, in Other's log: `blocked", facts)
		assert.matches("%*%*2026%-12%-12 10:17:00 to 10:18:00%*%*, 1 min, Some, level 4, in since 2026%-12%-12 10:00:01", facts)
		assert.not_matches("step", facts)
		assert.not_matches("action blocked index", facts)
		-- A second count of the whole session leaves the reports and what is new alone.
		assert.matches("step 1", (Report('--no-pull --since "2026-12-12 10:00:00"')))
		assert.equal(3, select(2, Report("--no-pull")))
	end)

	-- Fails if a report takes the name of the one before it: both end in one second, and the fault is only in the first.
	it("the report leaves the one before it, though both end in one second", function()
		local lines = { Login("10:00:00"), '2026-12-12 10:20:00 lua error message="x"' }
		Log("Mod", lines)
		Report("--no-pull")
		lines[3] = "2026-12-12 10:20:00 step n=1"
		Log("Mod", lines)
		assert.not_matches("lua error", (Report("--no-pull")))
		assert.matches("lua error", Read(pulls .. "/reports/2026-12-12_102000.facts.md"))
	end)

	-- Fails if the game's taint.log is read only for the time of the new lines: a block it wrote late was in no report.
	it("the report has a block the game's taint.log brings after its login's report, and once", function()
		local function Taint(seconds)
			local lines = {}
			for index, second in ipairs(seconds) do
				lines[index] = ("12/12 10:05:%s.250  An action was blocked because of taint from Mod - Call%s()\n"):format(second, second)
			end
			Write(pulls .. "/taint/2026-12-12_102500.log", table.concat(lines))
		end
		Log("Mod", { Login("10:00:00"), "2026-12-12 10:20:00 step n=1" })
		Taint({ "01" })
		assert.matches("10:05:01, in the game's taint.log: `[^\n]*Call01", (Report("--no-pull")))
		Taint({ "01", "02" })
		local facts = Report("--no-pull")
		assert.matches("10:05:02, in the game's taint.log: `[^\n]*Call02", facts)
		assert.not_matches("Call01", facts)
		assert.equal(3, select(2, Report("--no-pull")))
	end)

	-- Each row is a session an earlier version counted wrong, with what the report has to say.
	for what, case in pairs({
		["two logins half a minute apart, in both logs"] = { "None in the logs",
			{ Login("10:00:00"), Login("10:00:30"), "2026-12-12 10:05:00 step n=1" },
			{ Login("10:00:01"), Login("10:00:31"), "2026-12-12 10:05:00 step n=1" }, 2 },
		["a session past midnight, on the first report"] = { "lua error message",
			{ Login("23:50:00"), '2026-12-12 23:59:59 lua error message="x"', "2026-12-13 00:10:00 step n=1" }, nil, 1 },
		["an error from before the first day known, on the first report"] = { "Day not known, at least 1 times[^\n]*x",
			{ '0000-00-00 09:00:00 lua error message="x"', Login("10:00:00") }, nil, 1 },
		["one call blocked for two addons, and tainted fields as one fault"] = {
			"at least 1 times[^\n]*addon=One.-at least 1 times[^\n]*tainted fields.-at least 1 times[^\n]*addon=Two",
			{ Login("10:00:00"), "2026-12-12 10:05:00 blocked event=X addon=One call=Y()", "2026-12-12 10:05:00 tainted fields count=45 capped=true",
				"2026-12-12 10:05:01 blocked event=X addon=Two call=Y()" }, nil, 1 },
		["two taint scans in one second"] = { "1 clean, 1 found",
			{ Login("10:00:00"), "2026-12-12 10:05:00 taint scan why=a paths=0 ms=1.0", "2026-12-12 10:05:00 taint scan why=b paths=2 ms=1.0" }, nil, 1 },
		["lines the game dropped"] = { "missing%*%* from Mod.-Day not known, at least 1 times",
			{ Login("10:00:00"), "-- gap: lines dropped", '0000-00-00 09:00:00 lua error message="x"' }, nil, 1 },
		["work after a slow load as login work, whatever the line says"] = { "| Mod | not timed | 1 | 1 | 6%.0 |",
			{ Login("10:00:00"), '2026-12-12 10:00:12 slow frame work_ms=17.8 ran="a:17.8" login=- capped=-',
				'2026-12-12 10:05:00 slow frame work_ms=6.0 ran="b:6.0" login=- capped=-' }, nil, 1 },
		["a check with a pattern Lua cannot read, at once or further on"] = {
			"Not a check, so not looked for: `Mod|%^%[|x`.-Not a check, so not looked for: `Mod|%^step %[|y`.-Seen 1 times.-hits",
			{ Login("10:00:00"), "2026-12-12 10:05:00 step n=1" }, nil, 1, "Mod|^[|x\nMod|^step [|y\nMod|^step|hits\n" },
	}) do
		it("the report counts " .. what, function()
			local says, mod, other, logins, wanted = unpack(case, 1, 5)
			Log("Mod", mod)
			if other then Log("Other", other) end
			if wanted then Write(pulls .. "/waiting.txt", wanted) end
			local facts, code = Report("--no-pull")
			assert.equal(0, code, facts)
			assert.matches(says, facts)
			assert.equal(logins, select(2, facts:gsub("min, Some", "")))
		end)
	end

	-- Fails if the game's own frames, which every addon's log has, are left out, said once an addon, or taken from a log
	-- begun late, which missed some.
	it("the report says how the game ran, once a login", function()
		local cpu = "2026-12-12 10:05:00 cpu avg_ms=0.1 peak_ms=9.5 over_50ms=0 game_avg_ms=16.9 game_peak_ms=312.0 game_over_50ms=12 game_over_100ms=1"
		Log("Late", { Login("10:00:30"), (cpu:gsub("game_over_50ms=12", "game_over_50ms=2")) })
		Log("Mod", { Login("10:00:00"), cpu })
		Log("Other", { Login("10:00:01"), cpu })
		local facts = Report("--no-pull")
		local _, said = facts:gsub("The game's frames: 16.9 ms on average, the longest 312.0 ms, 12 over 50 ms, 1 of them over 100 ms\n", "")
		assert.equal(1, said, facts)
	end)

	-- Fails if a pull that failed reads as a Deck with nothing played.
	it("the report says when the Deck was not read", function()
		Log("Mod", { Login("10:00:00") })
		Write(root .. "/bin/ssh", "#!/bin/sh\nexit 255\n")
		assert.matches("The pull failed", (Report()))
		local out, code = Report()
		assert.equal(1, code)
		assert.matches("The pull failed", out)
	end)

	it("the readers work from the folder with no login, names masked", function()
		Save({ '2026-12-12 10:00:00 session client=1 addon="abc1234@01 x" character="Some One"',
			"10:05:00 cpu avg_ms=0.1 peak_ms=60.5 over_5ms=3 over_10ms=2 over_50ms=1",
			"10:05:00 memory own_kb=10 all_lua_mb=1",
			'11:00:00 lua error message="x"', "11:00:00 [Mod.lua]:1\\n\t[Mod.lua]:2" })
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
		assert.matches("Mod +10 +1\n", out)
		Save({ "2026-12-12 12:00:00 session client=1", "12:05:00 cpu avg_ms=0.1 peak_ms=9.5 over_5ms=3.0 over_10ms=0.0 over_50ms=0.0" })
		Run("deck-pull.sh")
		assert.equal(0, select(2, Run("perf-deck 1"))) -- the newest session has none
		-- A release check read every module's log, so one module's freeze failed another's release.
		Write(root .. "/pulls/logs/Other.log",
			"2026-12-12 12:00:00 session client=1\n2026-12-12 12:05:00 cpu avg_ms=0.1 peak_ms=90 over_5ms=1 over_10ms=1 over_50ms=1\n")
		assert.equal(1, select(2, Run("perf-deck 1")))
		out, code = Run("perf-deck 1 Mod")
		assert.equal(0, code, out)
		assert.not_matches("Other", out)
		assert.equal(2, select(2, Run("perf-deck 1 Nope")))
		os.execute(("rm %q"):format(root .. "/logins"))
		assert.is_nil(Read(root .. "/logins"))
	end)
end)

describe("tools/deck-smoke.sh", function()
	local root
	before_each(function() root = assert(io.popen("mktemp -d")):read("*l") end)
	after_each(function() os.execute(("rm -rf %q"):format(root)) end)

	local session = '2026-12-19 06:39:58 session client=1.60.1 build=71542 addon="304f166+@34 304f166 2026-12-19T11:00:00Z"'
	local taintBlock = "12/19 06:40:05.120  An action was blocked because of taint from Mod - SetPreferredGamepadInteractTarget()"
	-- Each row is one way a run is judged: its log lines, its taint.log copies by name, the commit asked for, the exit.
	local cases = {
		{ "a clean run passes", { session, "2026-12-19 06:40:10 pad move dir=UP" }, { ["2026-12-19_064012"] = "12/19 06:40:01.000  Global variable read\n" }, nil, 0 },
		{ "a refusal in the module's log fails, though taint.log never gets it", { session, "2026-12-19 06:40:05 interface blocked text=x owner=unknown" }, { ["2026-12-19_064012"] = "" }, nil, 1 },
		{ "a refusal a player's build only counts fails", { session, "2026-12-19 06:40:10 unowned refusals count=1" }, { ["2026-12-19_064012"] = "" }, nil, 1 },
		{ "a release copy's run is found by its commit", { (session:gsub('addon="', 'addon="0.0.0-')) }, { ["2026-12-19_064012"] = "" }, "304f166", 0 },
		{ "a blocked line in taint.log fails", { session, "2026-12-19 06:40:10 pad move dir=UP" }, { ["2026-12-19_064012"] = taintBlock .. "\n" }, nil, 1 },
		{ "taint.log lines after the module's last line belong to a later session", { session, "2026-12-19 06:40:04 pad move dir=UP" }, { ["2026-12-19_064012"] = taintBlock .. "\n" }, nil, 0 },
		{ "no taint.log copied since the run is inconclusive", { session, "2026-12-19 06:40:10 pad move dir=UP" }, { ["2026-12-19_063000"] = "" }, nil, 2 },
		{ "another build's run is inconclusive", { session }, { ["2026-12-19_064012"] = "" }, "3fed297", 2 },
		{ "a run that ends on an undated, blank or gap line still checks up to its last dated line", { session, "2026-12-19 06:40:10 pad move dir=UP", "-- gap", "0000-00-00 06:41:00 x", "" }, { ["2026-12-19_064012"] = taintBlock .. "\n" }, nil, 1 },
		{ "a run across the new year checks January's lines", { '2026-12-31 23:50:00 session client=1 addon="304f166+@34"', "2027-01-01 00:05:00 pad move dir=UP" }, { ["2027-01-01_000600"] = "01/01 00:02:00.000  An action was blocked because of taint from Mod - X()\n" }, nil, 1 },
	}
	for _, case in ipairs(cases) do
		it(case[1], function()
			Write(root .. "/logs/Mod.log", table.concat(case[2], "\n") .. "\n")
			for name, text in pairs(case[3]) do Write(root .. "/taint/" .. name .. ".log", text) end
			local out, code = Sh(("JBT_DECK_PULLS=%q %s/tools/deck-smoke.sh Mod %s"):format(root, kit, case[4] or ""))
			assert.equals(case[5], code, out)
		end)
	end
end)

describe("tools/captures.sh", function()
	local root, env
	before_each(function()
		root = assert(io.popen("mktemp -d")):read("*l")
		env = ("JBT_DECK_PULLS=%q JBT_MAC_ADDONS=%q JBT_CAPTURES_SEEN=%q "):format(root .. "/pulls",
			root .. "/mac/_forever_/Interface/AddOns", root .. "/seen")
		Write(root .. "/pulls/logs/Mod.log", table.concat({
			'2026-12-19 08:57:04 session client=1 addon="aaa1111@1 x"',
			'2026-12-19 09:06:29 session client=1 addon="bbb2222@2 x"', "" }, "\n"))
		for _, name in ipairs({ "20261219085739_1", "20261219090645_1", "20261219090646_1" }) do
			Write(root .. "/pulls/game/123/screenshots/" .. name .. ".jpg", "")
		end
	end)
	after_each(function() os.execute(("rm -rf %q"):format(root)) end)
	local function Run(args) return Sh(env .. kit .. "/tools/captures.sh " .. args) end

	-- A session that read only the newest run's captures missed the run before it, and a capture taken between a listing
	-- and its mark was marked unread: the mark line names the last capture listed.
	it("lists each capture since the mark under its session, and its mark line leaves a later capture listed", function()
		Write(root .. "/seen/deck-Mod", "20261219085000\n")
		local out = Run("deck Mod")
		assert.matches("08:57:39  session 2026%-12%-19 08:57:04 aaa1111@1 ", out)
		assert.matches("09:06:46  session 2026%-12%-19 09:06:29 bbb2222@2 ", out)
		assert.matches("3 captures since", out)
		local markLine = assert(out:match("(deck Mod %-%-mark %S+)"))
		Write(root .. "/pulls/game/123/screenshots/20261219092449_1.jpg", "")
		Run(markLine)
		out = Run("deck Mod")
		assert.matches("1 captures since 2026%-12%-19 09:06:46", out)
		assert.matches("20261219092449_1.jpg", out)
	end)

	-- With no mark the last session's start hid every earlier run's captures; the day's are listed and the start is said.
	it("lists the whole day of the last session with no mark, and says so", function()
		local out = Run("deck Mod")
		assert.matches("08:57:39", out)
		assert.matches("No mark yet: listing from the start of 2026%-12%-19", out)
	end)

	-- A mark on one second hid a second capture taken in that same second.
	it("keeps a second capture from the marked second, and warns of a name it cannot read", function()
		Write(root .. "/pulls/game/123/screenshots/20261219090646_2.png", "")
		Write(root .. "/pulls/game/123/screenshots/notes.txt", "")
		Write(root .. "/seen/deck-Mod", "20261219090646|20261219090646_1.jpg\n")
		local out = Run("deck Mod")
		assert.matches("20261219090646_2.png", out)
		assert.matches("1 captures since", out)
		assert.matches("1 files in the capture folders have a name not read as a capture", out)
	end)

	-- The Mac keeps its log inside the saved file, each session a Lua string with escaped quotes.
	it("reads every Mac account's sessions from its saved file, and the game's own captures", function()
		Write(root .. "/mac/_forever_/WTF/Account/A/SavedVariables/Mod.lua",
			'Mod = { log = { "2026-12-18 17:16:08 session client=1 addon=\\"ccc3333@3 x\\" level=1" } }\n')
		Write(root .. "/mac/_forever_/WTF/Account/B/SavedVariables/Mod.lua",
			'Mod = { log = { "2026-12-18 17:20:00 session client=1 addon=\\"ddd4444@4 x\\" level=1" } }\n')
		Write(root .. "/mac/_forever_/Screenshots/WoWScrnShot_121826_171946.jpg", "")
		Write(root .. "/mac/_forever_/Screenshots/WoWScrnShot_121826_172046.jpg", "")
		local out = Run("mac Mod")
		assert.matches("2026%-12%-18 17:19:46  session 2026%-12%-18 17:16:08 ccc3333@3 ", out)
		assert.matches("2026%-12%-18 17:20:46  session 2026%-12%-18 17:20:00 ddd4444@4 ", out)
	end)
end)
