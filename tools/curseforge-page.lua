-- Prints a module's CurseForge text from its README (docs/rules.md, "Project page"), for the page's Markdown editor.
--   lua tools/curseforge-page.lua <README or -> <summary|description>
-- Take the README from the release tag, so the page matches what players download:
--   git show <tag>:README.md | lua tools/curseforge-page.lua - description
-- Exit 1, printing nothing, when the README is not in the template's form (tests/readme-template.md).

local path, part = arg[1], arg[2]
if not path or (part ~= "summary" and part ~= "description") then
	io.stderr:write("usage: lua tools/curseforge-page.lua <README or -> <summary|description>\n")
	os.exit(1)
end

local file = path == "-" and io.stdin or io.open(path)
if not file then
	io.stderr:write("curseforge-page: cannot read " .. path .. "\n")
	os.exit(1)
end
local lines = {}
for line in file:lines() do lines[#lines + 1] = (line:gsub("\r$", "")) end
if file ~= io.stdin then file:close() end

local function Fail(why)
	io.stderr:write("curseforge-page: " .. why .. "\n")
	os.exit(1)
end

-- The brief description is the first line after the title that is neither a badge nor blank.
local first
for index = 2, #lines do
	local line = lines[index]
	if line ~= "" and not line:match("^%[!%[") then
		first = index
		break
	end
end
if not lines[1] or not lines[1]:match("^# ") or not first or lines[first]:match("^[#!>]") then
	Fail("no title and brief description at the top")
end
if part == "summary" then
	print(lines[first])
	return
end
local last = #lines
while last > first and lines[last] == "" do last = last - 1 end
if not lines[last]:match("[Pp]art of %[Jig Boltgrip's Toolkit%]%([^)]+%)%.$") then Fail("the last line is not the toolkit link") end

local out, skipping, install = {}, false, false
for index = first, last do
	local line = lines[index]
	if line == "<details>" then
		skipping = true
	elseif skipping then
		if line == "</details>" then skipping = false end
	elseif line:match("^## ") then
		install = line == "## Install"
		if not install then out[#out + 1] = line end
	elseif not install and not line:match("^!%[") then
		out[#out + 1] = line
	end
end
-- What was left out leaves runs of blank lines; one keeps the Markdown the same.
local text = table.concat(out, "\n"):gsub("\n\n\n+", "\n\n")
print(text)
