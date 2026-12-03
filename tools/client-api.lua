-- Generates tests/clientapi.lua: the functions and widget methods the client has, for conformance and the test stand-ins
-- to refuse a name it lacks. The rule is the one the generated header states.
-- Source: a Gethe/wow-ui-source clone on its forever branch; the generated header pins its commit and its version.txt.
--   lua tools/client-api.lua [clone, default ~/.cache/wow-ui-source] [out, default tests/clientapi.lua]
local clone = (arg[1] ~= "" and arg[1]) or (os.getenv("HOME") .. "/.cache/wow-ui-source")
local outPath = arg[2] or "tests/clientapi.lua"
local addons = clone .. "/Interface/AddOns"
local here = arg[0]:match("^(.*)/[^/]*$") or "."
local listing = dofile(here .. "/../tests/listing.lua")
local luac = listing.Compiler(arg[-1])

local function Run(command)
	local pipe = assert(io.popen(command))
	local text = pipe:read("*a")
	pipe:close()
	return text
end
local commit = Run(("git -C %q rev-parse HEAD"):format(clone)):match("%x+")
local version, number = Run(("git -C %q show HEAD:version.txt"):format(clone)):match("^(%d+%.%d+%.%d+)%.(%d+)")
assert(commit and version, "no commit or version.txt in " .. clone)
local build = ("%s (%s)"):format(version, number)

-- Documented: every function Blizzard_APIDocumentationGenerated lists, global or namespaced, and each widget system's methods.
local documented, widgets = {}, {}
for key, fn in pairs(dofile(here .. "/api-docs.lua")(addons).functions) do
	if fn.scriptObject then
		local system = key:match("^(.-):")
		widgets[system] = widgets[system] or {}
		table.insert(widgets[system], fn.Name)
	else
		documented[key] = true
	end
end

-- What this client loads, read from each addon's TOC the way the client resolves it for Forever's game type, camelot.
-- camelot is one of the mainline game types: 84 TOC lines read `[AllowLoadGameType mainline] [ExcludeLoadGameType
-- camelot]` (Blizzard_InspectUI.toc), which would need no exclusion otherwise. [Family] is the Mainline folder
-- (Blizzard_TrainerUI.toc loads `[Family]\Blizzard_TrainerUI_Camelot.lua [AllowLoadGameType camelot]`, which exists only
-- in Mainline/) and [Game] the Camelot folder (Blizzard_UIPanels_Game.toc loads `[Game]\CharacterFrame.lua
-- [AllowLoadGameType camelot]` from Camelot/).
local GAME_TYPES = { camelot = true, mainline = true }
local FOLDERS = { Family = "Mainline", Game = "Camelot" }
local function Loads(conditions)
	for kind, names in conditions:gmatch("%[(%a+)%s+([^]]*)%]") do
		local listed = false
		for name in names:lower():gmatch("[%a]+") do listed = listed or GAME_TYPES[name] or false end
		if kind == "AllowLoadGameType" and not listed then return false end
		if kind == "ExcludeLoadGameType" and listed then return false end
		if kind == "AllowLoad" and names:lower():find("^%s*glue") then return false end
	end
	return true
end
local loaded, skipped, skippedAddOns, lua, xml = {}, 0, 0, {}, {}
local function Add(path)
	path = path:gsub("\\", "/"):gsub("/%./", "/")
	if loaded[path] then return end
	local handle = io.open(addons .. "/" .. path)
	if not handle then return end
	loaded[path] = true
	if path:lower():find("%.lua$") then
		lua[#lua + 1] = path
	elseif path:lower():find("%.xml$") then
		xml[#xml + 1] = path
		local folder = path:match("^(.*)/") or ""
		for file in handle:read("*a"):gsub("<!%-%-.-%-%->", ""):gmatch("<%a+%s+file=\"([^\"]+)\"") do
			Add(folder .. "/" .. file)
		end
	end
	handle:close()
end
for folder in assert(io.popen(("cd %q && ls | LC_ALL=C sort"):format(addons))):lines() do
	local toc = io.open(("%s/%s/%s.toc"):format(addons, folder, folder))
	-- The documentation is read above, and the Blizzard_Deprecated* shims are tests/deprecated.lua's.
	if toc and not folder:find("^Blizzard_APIDocumentation") and not folder:find("^Blizzard_Deprecated") then
		local text = toc:read("*a")
		toc:close()
		local allow, exclude, place = text:match("\n## AllowLoadGameType:([^\n]*)"), text:match("\n## ExcludeLoadGameType:([^\n]*)"),
			text:match("\n## AllowLoad:%s*(%a+)")
		if Loads((allow and "[AllowLoadGameType " .. allow .. "]" or "") .. (exclude and "[ExcludeLoadGameType " .. exclude .. "]" or ""))
			and not (place and place:lower() == "glue") then
			for line in text:gmatch("[^\r\n]+") do
				local file, conditions = line:match("^%s*([^#%s][^%s]*)%s*(.-)%s*$")
				if file and Loads(conditions) then
					Add(folder .. "/" .. file:gsub("%[(%a+)%]", function(name) return FOLDERS[name] end))
				elseif file then
					skipped = skipped + 1
				end
			end
			-- The client loads an addon's key bindings file itself, without a TOC line; Blizzard_FrameXML's is per game type.
			Add(folder .. "/Bindings.xml")
			Add(folder .. "/Bindings_Camelot.xml")
		else
			skippedAddOns = skippedAddOns + 1
		end
	end
end
table.sort(lua)
table.sort(xml)

-- Used: what the loaded Lua calls or defines that the docs leave out. The docs miss natives the client's own UI calls
-- (CreateFrame, C_TradeSkillUI.GetFilteredRecipeIDs) and every FrameXML function. A name counts when the compiler's listing
-- shows a call to it or a global set to a function under it (tests/listing.lua). Only the names conformance checks are
-- kept: a global, and a field of a global C_ table.
local used = {}
local function Note(name, file)
	if not (name:find("^[%a_][%w_]*$") or name:find("^C_[%w_]+%.[%a_][%w_]*$")) then return end
	if not documented[name] and not used[name] then used[name] = file end
end
for _, file in ipairs(lua) do
	local found = listing.Read(luac, addons .. "/" .. file)
	for _, call in ipairs(found.calls) do Note(call.name, file) end
	for name in pairs(found.defines) do Note(name, file) end
end

-- An XML file's scripts are Lua the compiler never sees alone, so a call there counts by its text: a name followed by "(",
-- or a field of a global C_ table called the same way, not a method, not a keyword. GroupLootFrame.xml alone calls
-- GetLootRollItemLink.
local KEYWORDS = { ["and"] = true, ["elseif"] = true, ["function"] = true, ["if"] = true, ["in"] = true, ["not"] = true,
	["or"] = true, ["return"] = true, ["until"] = true, ["while"] = true }
for _, file in ipairs(xml) do
	local code = assert(io.open(addons .. "/" .. file)):read("*a"):gsub("<!%-%-.-%-%->", ""):gsub("%-%-[^\n]*", "")
	for name in code:gmatch("%f[%w_.:]([%a_][%w_]*)%s*%(") do
		if not KEYWORDS[name] then Note(name, file) end
	end
	for name in code:gmatch("%f[%w_.:](C_[%w_]+%.[%a_][%w_]*)%s*%(") do Note(name, file) end
end

local function Sorted(set)
	local names = {}
	for name in pairs(set) do names[#names + 1] = name end
	table.sort(names)
	return names
end
local usedCount = #Sorted(used)
local out = assert(io.open(outPath, "w"))
out:write("-- Generated by tools/client-api.lua from Gethe/wow-ui-source (forever, ", commit, ", ", build, "); never edited by hand.\n")
out:write(([[
-- What the client has, for conformance and the test stand-ins.
-- documented: every function Blizzard_APIDocumentationGenerated lists, global (GetTime) or namespaced (C_Item.GetItemCount).
-- used: functions the docs leave out that the Lua this client loads calls or defines, with the first file: a global, or a
-- field of a global C_ table. Loaded means named by an addon's TOC, by an XML file it loads, or its Bindings.xml, under
-- Forever's game type (camelot, a mainline type; [Family] is Mainline, [Game] is Camelot), outside Blizzard_Deprecated*:
-- %d Lua and %d XML files. %d addons and %d lines of the rest are another game type's or the login screens'. It holds
-- natives the docs miss (CreateFrame) and FrameXML's own functions (Mixin).
-- widgets: each widget system's methods, as the docs group them (SimpleButtonAPI holds only what a Button adds).
-- Not covered, so absent here is no proof a name is missing: a native neither documented nor called by Blizzard's Lua;
-- methods a template or mixin adds; frames, fonts and constants; a global made at run time. An XML script's call is read
-- from its text, without the compiler, so a local function it calls counts too.
return {
	documented = {
]]):format(#lua, #xml, skippedAddOns, skipped))
for _, name in ipairs(Sorted(documented)) do out:write(("\t\t[%q] = true,\n"):format(name)) end
out:write("\t},\n\tused = {\n")
for _, name in ipairs(Sorted(used)) do out:write(("\t\t[%q] = %q,\n"):format(name, used[name])) end
out:write("\t},\n\twidgets = {\n")
for _, system in ipairs(Sorted(widgets)) do
	table.sort(widgets[system])
	local quoted = {}
	for index, name in ipairs(widgets[system]) do quoted[index] = ("%q"):format(name) end
	out:write(("\t\t%s = { %s },\n"):format(system, table.concat(quoted, ", ")))
end
out:write("\t},\n}\n")
out:close()
print(("%s: %d documented, %d used, from %d Lua and %d XML files"):format(outPath, #Sorted(documented), usedCount, #lua, #xml))
