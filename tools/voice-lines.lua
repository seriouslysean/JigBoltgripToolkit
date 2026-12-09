-- Prints the player lines of the modules named, so a new line is drafted against the register they already use
-- (tools/voice-check.sh runs it): every voiced line in Voice.lua, grouped by noise, then every plain notice.
--   lua tools/voice-lines.lua <module dir>...
-- Exit 2 when no module is named, 3 when a Voice.lua does not load, so an empty register never reads as complete.
-- Voice.lua runs as the release build ships it, with L returning its key, the English, and Blizzard's global strings
-- from tests/globalstrings.lua. A notice is found only where its text is written in the call, `:Print(L["..."])` or
-- `:Print(NAME)`, outside comments and debug blocks.
local here = arg[0]:match("^(.*)/[^/]*$") or "."
local strings = dofile(here .. "/../tests/globalstrings.lua")
local ENGLISH = setmetatable({}, { __index = function(_, key) return key end })

local function say(...) io.write(...) io.write("\n") end

-- Every { noise, report } table under t, as conformance walks a namespace for them, with the keys that reach it.
local function Collect(t, path, seen, found)
	if seen[t] then return end
	seen[t] = true
	if type(t.noise) == "string" and type(t.report) == "string" then
		found[#found + 1] = { path = path, noise = t.noise, report = t.report, reportOne = t.reportOne }
	end
	for key, value in pairs(t) do
		if type(value) == "table" and getmetatable(value) == nil then
			Collect(value, path == "" and tostring(key) or (path .. "." .. tostring(key)), seen, found)
		end
	end
end

-- A file's code as the release build ships it: lines between --@debug@ markers blanked, so line numbers hold. With
-- comments set, each comment is cut too (a "--" inside a string cuts the line short; enough to find a Print call).
local function Released(text, comments)
	local kept, open = {}, false
	for line in (text .. "\n"):gmatch("(.-)\n") do
		local marker = line:match("^%s*%-%-@([%a%-]+)@%s*$")
		if marker == "debug" then open = true elseif marker == "end-debug" then open = false end
		kept[#kept + 1] = (open or marker) and "" or (comments and line:gsub("%-%-.*$", "") or line)
	end
	return table.concat(kept, "\n")
end
local function Read(path)
	local file = io.open(path)
	if not file then return nil end
	local text = file:read("*a")
	file:close()
	return text
end
-- One shell word, so no folder name is read as shell syntax.
local function Quote(text) return "'" .. text:gsub("'", "'\\''") .. "'" end

local byNoise, noises, notices, failed = {}, {}, {}, {}
for _, dir in ipairs(arg) do
	local module = dir:match("([^/]+)/*$")
	local text = Read(dir .. "/Voice.lua")
	if text then
		local chunk, problem = loadstring(Released(text), "@" .. dir .. "/Voice.lua")
		local ns = { L = ENGLISH }
		if chunk then
			setfenv(chunk, setmetatable({}, { __index = function(_, name) return strings[name] or _G[name] end }))
			local ok, err = pcall(chunk, module, ns)
			problem = not ok and tostring(err) or nil
		end
		if problem then failed[#failed + 1] = module .. ": Voice.lua did not load: " .. problem end
		local found = {}
		Collect(ns, "", {}, found)
		for _, line in ipairs(found) do
			if not byNoise[line.noise] then
				byNoise[line.noise] = {}
				noises[#noises + 1] = line.noise
			end
			line.module = module
			table.insert(byNoise[line.noise], line)
		end
	end
	for path in assert(io.popen("git -C " .. Quote(dir) .. " ls-files -- '*.lua' 2>/dev/null")):lines() do
		if not path:find("^Libs/") and not path:find("^tests/") then
			local code = Released(Read(dir .. "/" .. path) or "", true)
			for key in code:gmatch(':Print%(%s*L%["(.-)"%]') do notices[#notices + 1] = module .. ": " .. key end
			for name in code:gmatch(":Print%(%s*([%u_]+)%s*%)") do
				notices[#notices + 1] = ("%s: %s (%s)"):format(module, strings[name] or "?", name)
			end
		end
	end
end

if #arg == 0 then
	io.stderr:write("No modules found: name their roots in TOOLKIT_MODULES, or clone them beside the kit.\n")
	os.exit(2)
end
say("Modules read: ", table.concat(arg, ", "))
say("")
table.sort(noises, function(a, b) return #byNoise[a] > #byNoise[b] or (#byNoise[a] == #byNoise[b] and a < b) end)
say("## Voiced lines beside the kit, by noise")
for _, problem in ipairs(failed) do say("- ", problem) end
for _, noise in ipairs(noises) do
	say("")
	say("### ", noise, " (", #byNoise[noise], ")")
	table.sort(byNoise[noise], function(a, b) return a.module .. a.path < b.module .. b.path end)
	for _, line in ipairs(byNoise[noise]) do
		say("- ", line.module, " ", line.path, ": ", line.report, line.reportOne and (" | one: " .. line.reportOne) or "")
	end
end
say("")
say("## Plain notices beside the kit")
say("")
for _, notice in ipairs(notices) do say("- ", notice) end
if #failed > 0 then
	say("")
	say(#failed, " Voice.lua did not load: the register above is incomplete")
	os.exit(3)
end
