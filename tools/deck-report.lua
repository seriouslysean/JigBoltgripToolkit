-- Writes the facts of the play not yet reported, from the logs tools/deck-pull.sh keeps, so whoever writes the rundown
-- starts from counted numbers (tools/deck-report.sh runs it; .claude/skills/wow-addon-playtest/SKILL.md says how to read them).
--   lua tools/deck-report.lua <pull folder> <since, "YYYY-MM-DD HH:MM:SS", or "-"> <log>... < <captures and taint lines>
-- With "-" it takes each log from the line it last got to (reports/read.txt), so lines an addon delivers late still count,
-- writes reports/<time of the last line>.facts.md, or -2 and on if that is there, and moves those places on. With a time it
-- counts again from then, into reports/recounts, and moves nothing. Prints the file's path. Exit 3, with nothing written, when there is nothing new.
-- waiting.txt in the pull folder, if there, names the lines a check waits for, one a line:
-- <Module>|^<Lua pattern, from the line's name on>|<what it shows when it is right>.
-- JBT_PULLED is what the pull said, kept in the file.
local SAME_LOGIN = 60 -- modules write their session line within seconds of each other
local NEAR = 3 -- a picture's file is named within this of the log line that asked for it
local FIRST_RUN = 24 * 3600 -- with nothing reported yet, the logins begun this long before the last line
local SLOW_SHOWN, NAMES_SHOWN, WIDTH = 12, 14, 420
-- At login is what the line marks as login, and the first 20 seconds whatever it marks. In a week of play the work of a login
-- went on that long, up to 50 ms a frame, and stayed under 13 ms after that.
local AT_LOGIN = 20
local NO_DATE = "^0000" -- deck-collate.lua, a line whose day is not known

local folder, since = arg[1], arg[2] ~= "-" and arg[2] or nil
assert(arg[3], 'usage: lua tools/deck-report.lua <pull folder> <since or "-"> <log>... < <captures and taint lines>')

-- What goes wrong, by the names JigBoltgripToolkit.lua, Work.lua and Share.lua give it. A module's own "blocked" lines are
-- not among them. Each also comes with "again" and a count, when a burst of it goes on.
local FAULTS = { ["blocked"] = true, ["interface blocked"] = true, ["unowned refusals"] = true, ["lua error"] = true,
	["handler error"] = true, ["tainted fields"] = true, ["share send failed"] = true }
-- Lines every module writes, or that a section of their own covers.
local COMMON = { ["builds"] = true, ["character"] = true, ["character settings"] = true, ["cpu"] = true, ["events"] = true, ["input"] = true,
	["memory"] = true, ["picture"] = true, ["screenshot"] = true, ["session"] = true, ["slow frame"] = true, ["state"] = true,
	["taint scan"] = true, ["timing"] = true, ["zone"] = true }

local out = {}
local function Say(...) out[#out + 1] = (...):format(select(2, ...)) end
local function Seconds(when)
	local year, month, day, hour, min, sec = when:match("(%d+)-(%d+)-(%d+) (%d+):(%d+):(%d+)")
	return os.time({ year = year, month = month, day = day, hour = hour, min = min, sec = sec })
end
local function Value(text, key)
	local at = " " .. text
	return at:match(" " .. key .. '="([^"]*)"') or at:match(" " .. key .. "=(%S+)")
end
local function Clock(when) return when:sub(12) end
local function Sorted(list)
	local keys = {}
	for key in pairs(list) do keys[#keys + 1] = key end
	table.sort(keys)
	return keys
end
local function Lines(path)
	local file, lines = io.open(path), {}
	if not file then return lines end
	for line in file:lines() do lines[#lines + 1] = line end
	file:close()
	return lines
end
-- Whole or not at all, so a run cut off leaves the last report and its places as they were.
local function Write(path, text)
	local file = assert(io.open(path .. ".new", "w"))
	assert(file:write(text))
	assert(file:close())
	assert(os.rename(path .. ".new", path))
end

local modules, read, now = {}, {}, {}
for _, line in ipairs(Lines(folder .. "/reports/read.txt")) do
	local name, place = line:match("^(%S+) (%S+)$")
	if name then read[name] = place end
end
local reported = next(read) ~= nil

-- The new lines of every log, each with its login's session line; one after a gap has none until the next.
local entries, headers, gaps = {}, {}, {}
for index = 3, #arg do
	local module = arg[index]:match("([^/]+)%.log$")
	local lines, header = Lines(arg[index]), nil
	modules[#modules + 1], now[module] = module, #lines
	local place, from = tonumber(read[module] or 0), since
	if place > #lines then place = 0 end
	local oldest, newest
	for _, line in ipairs(lines) do
		local when = line:match("^%d%d%d%d%-%d%d%-%d%d %d%d:%d%d:%d%d")
		if when and not when:find(NO_DATE) then oldest, newest = oldest or when, when end
	end
	if not since and not reported and newest then from = os.date("%Y-%m-%d %H:%M:%S", Seconds(newest) - FIRST_RUN) end
	-- A line from before the first day known goes with that day, or its fault is never told.
	local new = from and oldest and oldest >= from
	for at, line in ipairs(lines) do
		local when, text = line:match("^(%d%d%d%d%-%d%d%-%d%d %d%d:%d%d:%d%d) (.*)$")
		if text and text:find("^session client=") then header = { module = module, when = when, text = text, level = Value(text, "level") } end
		if not from then
			new = at > place
		elseif when and not when:find(NO_DATE) and (since or header) then
			new = (since and when or header.when) >= from
		end -- a gap, and a line with no day, goes with the line above
		if new and line:find("^%-%- gap") then
			gaps[#gaps + 1], header = module, nil
		elseif new and when then
			entries[#entries + 1] = { module = module, when = when, text = text, header = header, order = #entries }
			if header and not header.new then header.new, headers[#headers + 1] = true, header end
		elseif header and text and text:find("^character level=") then
			header.level = Value(text, "level")
		end
	end
end
table.sort(entries, function(a, b)
	if a.when ~= b.when then return a.when < b.when end
	return a.order < b.order
end)

local captures, taints, unread = {}, {}, 0
for line in io.lines() do
	local path = line:match("^capture (.+)$")
	local written, stamp, part, text = line:match("/(%d+%-%d+)[^/]*%.log:(%d+/%d+ %d+:%d+:%d+)(%.%d+)%s+(.*)$")
	if path then
		local name = path:match("[^/]+$")
		local year, month, day, hour, min, sec = name:match("^(%d%d%d%d)(%d%d)(%d%d)(%d%d)(%d%d)(%d%d)_%d+%.")
		local game = not year
		if game then
			month, day, year, hour, min, sec = name:match("^WoWScrnShot_(%d%d)(%d%d)(%d%d)_(%d%d)(%d%d)(%d%d)%.")
			year = year and "20" .. year
		end
		if year then
			local when = ("%s-%s-%s %s:%s:%s"):format(year, month, day, hour, min, sec)
			captures[#captures + 1] = { when = when, path = path, game = game, key = when:gsub("%D", "") .. "/" .. name }
		else
			unread = unread + 1
		end
	elseif text then
		-- taint.log has no year: a month after the file's own is the year before.
		local year, month = written:match("(%d+)%-(%d+)")
		if stamp:sub(1, 2) > month then year = year - 1 end
		local when = ("%s-%s-%s"):format(year, stamp:sub(1, 2), stamp:sub(4))
		taints[#taints + 1] = { when = when, key = (when .. part):gsub("%D", ""), text = text }
	end
end
-- What no report has, and the place to go on from. The game can write taint.log after the save it belongs to, so its lines
-- have a place of their own. With none kept yet, both start at the first line of a known day.
local function News(list, place)
	table.sort(list, function(a, b) return a.key < b.key end)
	local from, kept = since, {}
	for _, entry in ipairs(not from and not place and entries or {}) do
		if not entry.when:find(NO_DATE) then
			from = entry.when
			break
		end
	end
	for _, item in ipairs(list) do
		if from and item.when >= from or not from and item.key > (place or "") then kept[#kept + 1] = item end
	end
	return kept, list[#list] and list[#list].key or place or "0"
end
local capturesTo, taintsTo
captures, capturesTo = News(captures, read.captures)
taints, taintsTo = News(taints, read.taint)
if #entries == 0 and #captures == 0 and #taints == 0 then os.exit(3) end

-- One login each: the modules' session lines within a minute of each other, for one character, taken in order of time. A
-- module's second is another login, however soon. A released copy writes "me-1" for a name.
local logins = {}
table.sort(headers, function(a, b) return a.when < b.when end)
local function Masked(name) return name:find("^me%-?%d*$") ~= nil end
for _, header in ipairs(headers) do
	local character, login = Value(header.text, "character") or "?", nil
	for index = #logins, 1, -1 do
		local other = logins[index]
		if not other.modules[header.module] and Seconds(header.when) - Seconds(other.start) <= SAME_LOGIN
			and (other.character == character or Masked(character) or Masked(other.character)) then
			login = other
			break
		end
	end
	if not login then
		login = { character = character, start = header.when, level = header.level, client = Value(header.text, "build"),
			kind = Value(header.text, "build_kind"), modules = {}, places = {}, work = {}, slow = {} }
		logins[#logins + 1] = login
	end
	if Masked(login.character) then login.character = character end
	login.modules[header.module] = (Value(header.text, "addon") or "?"):match("^[^@ ]*")
	header.login = login
end

local waiting = {}
for _, line in ipairs(Lines(folder .. "/waiting.txt")) do
	local module, pattern, words = line:match("^([%w_]+)|(%^[^|]+)|(.+)$")
	local ok, empty = pcall(string.find, "", pattern or "")
	if line ~= "" then waiting[#waiting + 1] = { line = line, module = module, pattern = pattern, words = words, count = 0, bad = not ok or empty } end
end

local faults, faultOf, counts, pictures, scanned, scans, loose = {}, {}, {}, {}, {}, { clean = 0, hidden = 0, tainted = 0 }, 0
for _, module in ipairs(modules) do counts[module] = {} end
local function Fault(name, entry)
	local text = entry.text
	-- Every module can log one fault, so it counts once a second, and a burst's own count is at least how many there were.
	-- One call blocked for two addons is two faults.
	local key = name .. (Value(text, "addon") or "") .. (Value(text, "call") or Value(text, "message") or Value(text, "text") or text)
	local fault = faultOf[key]
	if not fault then
		fault = { first = entry.when, count = 0, module = entry.module, text = text }
		faultOf[key], faults[#faults + 1] = fault, fault
	end
	if fault.last ~= entry.when then fault.count = fault.count + 1 end
	-- Here the count is of fields, not of times.
	local times = name ~= "tainted fields" and tonumber(Value(text, "count")) or 1
	fault.last, fault.most = entry.when, math.max(fault.most or 1, times)
end
for _, entry in ipairs(entries) do
	local module, when, text, login = entry.module, entry.when, entry.text, entry.header and entry.header.login
	local name = text:match("^%[") and "(stack)" or text:match("^(.-) [%w_]+=") or text
	local base = name:gsub(" again$", "")
	counts[module][name] = (counts[module][name] or 0) + 1
	if FAULTS[base] then Fault(base, entry) end
	-- Every module logs one scan in the same words, and two scans can share a second.
	if name == "taint scan" and not scanned[when .. text] then
		scanned[when .. text] = true
		local found = tonumber(Value(text, "paths")) or 0
		local kind = found > 0 and "tainted" or (Value(text, "bindings") == "hidden" or not Value(text, "paths")) and "hidden" or "clean"
		scans[kind] = scans[kind] + 1
	elseif name == "picture" then
		pictures[#pictures + 1] = { at = Seconds(when), why = Value(text, "why") }
	end
	if not login then
		loose = loose + 1
	else
		if not when:find(NO_DATE) then login.from, login.last = login.from or when, when end
		if name == "zone" or name == "session" then
			local place = Value(text, "zone")
			if place == "?" then place = Value(text, "instance_type") and "instance " .. (Value(text, "instance_id") or "?") end
			local sub = Value(text, "subzone")
			if place and sub and sub ~= "" and sub ~= place then place = place .. ", " .. sub end
			if place and place ~= login.place then login.places[#login.places + 1], login.place = Clock(when):sub(1, 5) .. " " .. place, place end
		elseif name == "character" then
			login.reached = Value(text, "level") or login.reached
		elseif name == "cpu" and Value(text, "game_avg_ms") then
			-- Each addon writes it, counted from its own log's start, so the log begun first has the most.
			local long = tonumber(Value(text, "game_over_50ms")) or 0
			if not login.game or long > login.long then login.game, login.long = text, long end
		elseif name == "timing" then
			login.work[module] = (login.work[module] or 0) + (tonumber(Value(text, "total_ms")) or 0)
		elseif name == "slow frame" then
			login.slow[#login.slow + 1] = { when = when, module = module, ms = tonumber(Value(text, "work_ms")) or 0,
				ran = (Value(text, "ran") or ""):match("^[^,]*"), start = Value(text, "login") == "true" or Seconds(when) - Seconds(login.start) <= AT_LOGIN, capped = Value(text, "capped") == "true" }
		end
	end
	for _, wait in ipairs(waiting) do
		if not wait.bad and wait.module == module then
			-- Lua reads a pattern only as far as it matches, so a mistake further on shows here.
			local ok, found = pcall(string.find, text, wait.pattern)
			wait.bad = not ok
			if ok and found then wait.count, wait.first, wait.last, wait.text = wait.count + 1, wait.first or when, when, text end
		end
	end
end

local ends = entries[1] and entries or captures[1] and captures or taints
local first, last = #logins > 0 and logins[1].from or ends[1].when, ends[#ends].when
Say("# Play on the Deck, %s to %s", first:sub(1, 16), last:sub(1, 10) == first:sub(1, 10) and last:sub(12, 16) or last:sub(1, 16))
Say("\nCounted by tools/deck-report.sh from the logs in %s/logs, %s.", folder, since and "again from " .. since or "every line not in an earlier report")

Say("\n## Logins\n")
local shownBuilds
for _, login in ipairs(logins) do
	local level = login.reached and login.reached ~= login.level and login.level .. " to " .. login.reached or login.level or "?"
	Say("- **%s to %s**, %.0f min, %s, level %s%s", login.from, Clock(login.last), (Seconds(login.last) - Seconds(login.from)) / 60, login.character,
		level, Seconds(login.from) - Seconds(login.start) > SAME_LOGIN and ", in since " .. login.start or "")
	local builds = {}
	for _, module in ipairs(Sorted(login.modules)) do builds[#builds + 1] = module .. " " .. login.modules[module] end
	builds = ("client %s, %s, %s"):format(login.client or "?", login.kind or "?", table.concat(builds, ", "))
	if builds ~= shownBuilds then Say("  - Builds: %s", builds) end
	shownBuilds = builds
	if #login.places > 0 then Say("  - Places: %s", table.concat(login.places, "; ")) end
	if login.game then
		Say("  - The game's frames: %s ms on average, the longest %s ms, %s over 50 ms, %s of them over 100 ms", Value(login.game, "game_avg_ms"),
			Value(login.game, "game_peak_ms"), Value(login.game, "game_over_50ms") or "?", Value(login.game, "game_over_100ms") or "?")
	end
end
if #gaps > 0 then Say("- **Lines are missing** from %s: the game dropped them before a pull.", table.concat(gaps, ", ")) end
if loose > 0 then Say("- %d lines could not be put under a login. Their faults are below.", loose) end

if #waiting > 0 then
	Say("\n## Checks being waited for\n")
	for _, wait in ipairs(waiting) do
		if wait.bad then
			Say("- Not a check, so not looked for: `%s`", wait.line)
		elseif wait.count > 0 then
			Say("- **Seen %d times**, %s to %s: %s\n  - Last line, %s: `%s`", wait.count, wait.first, wait.last, wait.words, wait.module, wait.text:sub(1, WIDTH))
		else
			Say("- Not seen: %s", wait.words)
		end
	end
end

Say("\n## Faults\n")
for _, fault in ipairs(faults) do
	Say("- %s, at least %d times, last %s, in %s's log: `%s`", fault.first:find(NO_DATE) and "Day not known" or fault.first, math.max(fault.count, fault.most),
		fault.last:sub(1, 10) == fault.first:sub(1, 10) and Clock(fault.last) or fault.last, fault.module, fault.text:sub(1, WIDTH))
end
local refused = {}
for _, taint in ipairs(taints) do
	local line = ("- %s, in the game's taint.log: `%s`"):format(taint.when, taint.text:sub(1, WIDTH))
	if not refused[line] then
		refused[line] = true
		Say("%s", line)
	end
end
if #faults == 0 and not next(refused) and scans.tainted == 0 then Say("None in the logs or in the game's taint.log.") end
Say("\nTaint scans: %d clean, %d found a tainted path, %d could not see the bindings.", scans.clean, scans.tainted, scans.hidden)

Say("\n## Speed\n")
local seconds, work, slow, all = 0, {}, {}, 0
for _, login in ipairs(logins) do
	seconds = seconds + Seconds(login.last) - Seconds(login.from)
	for module, ms in pairs(login.work) do work[module], all = (work[module] or 0) + ms, all + ms end
	for _, frame in ipairs(login.slow) do slow[#slow + 1] = frame end
end
Say("Work the addons timed: %.0f ms in %.0f minutes, about %.3f%% of the time. An estimate: a part timed inside another counts twice, and work no addon times is missing. At login is the first %d seconds.\n",
	all, seconds / 60, seconds > 0 and all / seconds / 10 or 0, AT_LOGIN)
Say("| Addon | Timed work, ms | Slow frames at login | Slow frames in play | Worst in play, ms |\n|---|---|---|---|---|")
for _, module in ipairs(modules) do
	local start, play, worst, more = 0, 0, 0, ""
	for _, frame in ipairs(slow) do
		if frame.module == module then
			if frame.start then start = start + 1 else play, worst = play + 1, math.max(worst, frame.ms) end
			if frame.capped then more = " or more" end
		end
	end
	if work[module] or start + play > 0 then
		Say("| %s | %s | %d | %d%s | %s |", module, work[module] and ("%.0f"):format(work[module]) or "not timed", start, play, more, play > 0 and ("%.1f"):format(worst) .. more or "-")
	end
end
table.sort(slow, function(a, b) return a.ms > b.ms end)
if #slow > 0 then Say("\nSlowest frames logged, each with the part that took longest:\n") end
for index = 1, math.min(#slow, SLOW_SHOWN) do
	local frame = slow[index]
	Say("- %s %s, %.1f ms%s: %s", frame.when, frame.module, frame.ms, frame.start and ", at login" or "", frame.ran)
end

Say("\n## Captures\n")
if #captures == 0 then Say("None.") end
for _, picture in ipairs(pictures) do
	local nearest
	for _, capture in ipairs(captures) do
		local apart = math.abs(Seconds(capture.when) - picture.at)
		if capture.game and apart <= NEAR and (not nearest or apart < nearest.apart) then nearest = { capture = capture, apart = apart } end
	end
	if nearest then nearest.capture.why = picture.why end
end
for _, capture in ipairs(captures) do
	Say("- %s, %s: %s", capture.when, capture.why and "taken by itself for " .. capture.why or "taken by the player", capture.path)
end
if unread > 0 then Say("\n%d files in the capture folders have a name not read as a capture.", unread) end

Say("\n## What each addon logged\n\nEach line's name, and how many of them there are.\n")
for _, module in ipairs(modules) do
	local names, count = {}, counts[module]
	for name in pairs(count) do if not COMMON[name] then names[#names + 1] = name end end
	table.sort(names, function(a, b)
		if count[a] ~= count[b] then return count[a] > count[b] end
		return a < b
	end)
	local shown = {}
	for index = 1, math.min(#names, NAMES_SHOWN) do shown[index] = names[index] .. " " .. count[names[index]] end
	if #names > NAMES_SHOWN then shown[#shown + 1] = ("and %d more"):format(#names - NAMES_SHOWN) end
	if next(count) then Say("- %s: %s", module, #shown > 0 and table.concat(shown, ", ") or "only the lines every addon writes") end
end
Say("\n## Pull\n\n    %s", ((os.getenv("JBT_PULLED") or "?"):gsub("\n", "\n    ")))

local name = last:gsub(" ", "_"):gsub(":", "")
local path = ("%s/reports/%s%s.facts.md"):format(folder, since and "recounts/" or "", name)
-- Two reports can end in one second, and only the first has its faults.
local more = 1
while not since and #Lines(path) > 0 do
	more = more + 1
	path = ("%s/reports/%s-%d.facts.md"):format(folder, name, more)
end
Write(path, table.concat(out, "\n") .. "\n")
if not since then
	local places = {}
	for _, module in ipairs(modules) do places[#places + 1] = module .. " " .. now[module] end
	places[#places + 1] = "captures " .. capturesTo
	places[#places + 1] = "taint " .. taintsTo
	Write(folder .. "/reports/read.txt", table.concat(places, "\n") .. "\n")
end
print(path)
