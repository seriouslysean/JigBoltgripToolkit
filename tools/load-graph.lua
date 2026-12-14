-- Reads what this client loads from each Blizzard addon's TOC, the way the client resolves it for Forever's game type.
--   local loaded = dofile("tools/load-graph.lua")("<Interface/AddOns dir>", function(folder) return true end)
-- Returns { lua = { path }, xml = { path }, skipped = lines, skippedAddOns = addons }, paths relative to the AddOns dir and
-- sorted; only the addon folders the second argument accepts are read.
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

return function(addons, include)
	local loaded, result = {}, { lua = {}, xml = {}, skipped = 0, skippedAddOns = 0 }
	local function Add(path)
		path = path:gsub("\\", "/"):gsub("/%./", "/")
		if loaded[path] then return end
		local handle = io.open(addons .. "/" .. path)
		if not handle then return end
		loaded[path] = true
		if path:lower():find("%.lua$") then
			result.lua[#result.lua + 1] = path
		elseif path:lower():find("%.xml$") then
			result.xml[#result.xml + 1] = path
			local folder = path:match("^(.*)/") or ""
			for file in handle:read("*a"):gsub("<!%-%-.-%-%->", ""):gmatch("<%a+%s+file=\"([^\"]+)\"") do
				Add(folder .. "/" .. file)
			end
		end
		handle:close()
	end
	for folder in assert(io.popen(("cd %q && ls | LC_ALL=C sort"):format(addons))):lines() do
		-- Two addons name their TOC for the family alone: Blizzard_SharedMapDataProviders and Blizzard_WorldMap.
		local base = ("%s/%s/%s"):format(addons, folder, folder)
		local toc = include(folder) and (io.open(base .. ".toc") or io.open(base .. "_Mainline.toc"))
		if toc then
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
						result.skipped = result.skipped + 1
					end
				end
				-- The client loads an addon's key bindings file itself, without a TOC line; Blizzard_FrameXML's is per game type.
				Add(folder .. "/Bindings.xml")
				Add(folder .. "/Bindings_Camelot.xml")
			else
				result.skippedAddOns = result.skippedAddOns + 1
			end
		end
	end
	table.sort(result.lua)
	table.sort(result.xml)
	return result
end
