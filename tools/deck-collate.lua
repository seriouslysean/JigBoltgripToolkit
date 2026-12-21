-- Adds the new lines of one module's saved log to the log kept on the Mac (tools/deck-pull.sh runs it once for each module).
--   lua tools/deck-collate.lua <saved file> <the saved file as last collated> <kept log>
-- The saved log grows a session at its end and loses one at its start (JigBoltgripToolkit.lua, SaveLogs), so the new lines
-- are those after the longest run that ends the last copy and starts this one. Every kept line carries its date: the saved
-- log writes one only on a session's first line.
-- Prints "added=<n> gap=<yes|no> undated=<n>". Exit 1, with nothing written, when the saved log does not read whole.
local MIN_OVERLAP = 20 -- a shorter run could match by chance, unless it is all the last copy held or has a dated line in it
local NO_DATE = "0000-00-00" -- a line from before the first dated one: its day is not known
local TURNED_BACK = 2 * 3600 -- further back than the end of summer time sets the clock, so midnight has passed

local savedPath, seenPath, keptPath = arg[1], arg[2], arg[3]
assert(keptPath, "usage: lua tools/deck-collate.lua <saved file> <last copy> <kept log>")

-- A session's lines from its one saved string. The game writes a backslash as two, so "\\n" is no line break; a line that
-- starts with a tab goes on from the one above (a stack) and stays with it.
local function Session(text, lines)
	text = text:gsub('\\\\', "\1"):gsub("\\t", "\t"):gsub("\\n\t", "\2"):gsub("\\n", "\n")
	for line in (text .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = (line:gsub("\2", "\\n"):gsub("\1", "\\\\")) end
end

-- The saved log's lines; nil when its closing brace is missing. A module on a kit before MINOR 156 keeps them in devLog,
-- one string to a line.
local function Entries(path)
	local file = io.open(path)
	if not file then return {} end
	local lines, open, closed, whole = {}, false, false, false
	for raw in file:lines() do
		local line = raw:gsub("\r$", "")
		if open then
			if line:match("^},?$") then
				closed = true
				break
			end
			local text = line:match('^"(.*)",?$')
			if text then
				text = text:gsub('\\"', '"')
				if whole then Session(text, lines) else lines[#lines + 1] = text end
			end
		elseif line == '["log"] = {' or line == '["devLog"] = {' then
			open, whole = true, line == '["log"] = {'
		end
	end
	file:close()
	if open and not closed then return nil end
	return lines
end

local function Overlap(old, new)
	for length = math.min(#old, #new), 1, -1 do
		local same = true
		for index = length, 1, -1 do
			if old[#old - length + index] ~= new[index] then
				same = false
				break
			end
		end
		if same then return length end
	end
	return 0
end

local function Seconds(clock)
	local hours, minutes, seconds = clock:match("(%d+):(%d+):(%d+)")
	return hours * 3600 + minutes * 60 + seconds
end

local function DayAfter(day)
	local year, month, date = day:match("(%d+)-(%d+)-(%d+)")
	return os.date("%Y-%m-%d", os.time({ year = year, month = month, day = date + 1, hour = 12 }))
end

-- The date and clock of the last line kept, so the first new line goes on from them.
local function LastKept()
	local file = io.open(keptPath)
	if not file then return nil end
	local last
	for line in file:lines() do last = line end
	file:close()
	if not last then return nil end
	return last:match("^(%d+%-%d+%-%d+) (%d+:%d+:%d+)")
end

local new = Entries(savedPath)
if not new then
	io.stderr:write(savedPath, " does not read whole\n")
	os.exit(1)
end
local old = Entries(seenPath) or {}
local overlap = Overlap(old, new)
local dated = false
for index = 1, overlap do dated = dated or new[index]:find("^%d+%-%d+%-%d+ ") ~= nil end
local gap = #old > 0 and not dated and overlap < math.min(MIN_OVERLAP, #old)
if gap then overlap = 0 end

local day, clock
if overlap > 0 then day, clock = LastKept() end
local out, added, undated = {}, 0, 0
if gap then out[1] = "-- gap: the game dropped lines before they were copied, or the log was cleared\n" end
for index = overlap + 1, #new do
	local text = new[index]
	local date, at, rest = text:match("^(%d%d%d%d%-%d%d%-%d%d) (%d%d:%d%d:%d%d) (.*)$")
	if date then
		day, clock = date, at
	else
		at, rest = text:match("^(%d%d:%d%d:%d%d) (.*)$")
		if at then
			if day and day ~= NO_DATE and clock and Seconds(clock) - Seconds(at) > TURNED_BACK then day = DayAfter(day) end
			clock = at
		end
	end
	if text ~= "" then
		if (day or NO_DATE) == NO_DATE then undated = undated + 1 end
		out[#out + 1] = ("%s %s %s\n"):format(day or NO_DATE, clock or "00:00:00", rest or text)
		added = added + 1
	end
end

if #out > 0 then
	local file = assert(io.open(keptPath, "a"))
	assert(file:write(table.concat(out)))
	assert(file:close())
end
print(("added=%d gap=%s undated=%d"):format(added, gap and "yes" or "no", undated))
