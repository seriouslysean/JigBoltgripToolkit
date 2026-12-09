-- Prints the player lines of the modules named, so a new line is drafted against the register they already use
-- (tools/voice-check.sh runs it): every voiced line in Voice.lua, grouped by noise, then every plain notice.
--   lua tools/voice-lines.lua <module dir>...
-- Voice.lua runs with L returning its key, the English, and Blizzard's global strings from tests/globalstrings.lua.
-- A notice is found only where its text is written in the call, `:Print(L["..."])` or `:Print(NAME)`.
local here = arg[0]:match("^(.*)/[^/]*$") or "."
local strings = dofile(here .. "/../tests/globalstrings.lua")
local ENGLISH = setmetatable({}, { __index = function(_, key) return key end })

local function say(...) io.write(...) io.write("\n") end

-- Every { noise, report } table under t, as conformance walks a namespace for them, with the keys that reach it.
local function Collect(t, path, seen, found)
	if seen[t] then return end
	seen[t] = true
	if type(t.noise) == "string" and type(t.report) == "string" then
		found[#found + 1] = { path = path, noise = t.noise, report = t.report }
	end
	for key, value in pairs(t) do
		if type(value) == "table" and getmetatable(value) == nil then
			Collect(value, path == "" and tostring(key) or (path .. "." .. tostring(key)), seen, found)
		end
	end
end

local byNoise, noises, notices = {}, {}, {}
for _, dir in ipairs(arg) do
	local module = dir:match("([^/]+)/*$")
	local chunk = loadfile(dir .. "/Voice.lua")
	if chunk then
		local ns = { L = ENGLISH }
		setfenv(chunk, setmetatable({}, { __index = function(_, name) return strings[name] or _G[name] end }))
		local ok, problem = pcall(chunk, module, ns)
		if not ok then say("- ", module, ": Voice.lua did not load: ", tostring(problem)) end
		local found = {}
		Collect(ns.voice or {}, "", {}, found)
		for _, line in ipairs(found) do
			if not byNoise[line.noise] then
				byNoise[line.noise] = {}
				noises[#noises + 1] = line.noise
			end
			line.module = module
			table.insert(byNoise[line.noise], line)
		end
	end
	for path in assert(io.popen('git -C "' .. dir .. '" ls-files -- "*.lua" 2>/dev/null')):lines() do
		if not path:find("^Libs/") and not path:find("^tests/") then
			local file = io.open(dir .. "/" .. path)
			local text = file and file:read("*a") or ""
			if file then file:close() end
			for key in text:gmatch(':Print%(%s*L%["(.-)"%]') do notices[#notices + 1] = module .. ": " .. key end
			for name in text:gmatch(":Print%(%s*([%u_]+)%s*%)") do
				notices[#notices + 1] = ("%s: %s (%s)"):format(module, strings[name] or "?", name)
			end
		end
	end
end

table.sort(noises, function(a, b) return #byNoise[a] > #byNoise[b] or (#byNoise[a] == #byNoise[b] and a < b) end)
say("## Voiced lines beside the kit, by noise")
for _, noise in ipairs(noises) do
	say("")
	say("### ", noise, " (", #byNoise[noise], ")")
	table.sort(byNoise[noise], function(a, b) return a.module .. a.path < b.module .. b.path end)
	for _, line in ipairs(byNoise[noise]) do
		say("- ", line.module, " ", line.path, ": ", line.report)
	end
end
say("")
say("## Plain notices beside the kit")
say("")
for _, notice in ipairs(notices) do say("- ", notice) end
