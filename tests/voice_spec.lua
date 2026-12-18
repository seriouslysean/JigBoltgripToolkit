-- tests/conformance.lua --voice runs for real on one-line files: the person-word check of docs and comments.
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/[^/]*$") or "."
local kit = assert(io.popen("cd " .. here .. "/.. && pwd")):read("*l")
local lua = assert(io.popen("command -v lua5.1 || command -v lua")):read("*l")

-- The check's exit for one file named `name` holding `text`, in its own temporary folder.
local function Exit(name, text)
	local dir = assert(io.popen("mktemp -d")):read("*l")
	local file = assert(io.open(dir .. "/" .. name, "w"))
	file:write(text .. "\n")
	file:close()
	local pipe = assert(io.popen(("cd %q && %q %q --voice %q >/dev/null 2>&1; echo $?"):format(dir, lua, kit .. "/tests/conformance.lua", name)))
	local code = tonumber(pipe:read("*l"))
	pipe:close()
	os.execute(("rm -r %q"):format(dir))
	return code
end

describe("the voice check", function()
	-- Fails if a person word passes, or if a setting label, an API term, a quote or Jig's story fails.
	local rows = {
		{ "doc.md", "- Make our panel a child of a Blizzard window.", 1 },
		{ "code.lua", "local x = 1 " .. ("-"):rep(2) .. " the cursor we keep for it", 1 }, -- built, so this file passes
		{ "doc.md", "- Run it when the owner asks.", 1 },
		{ "doc.md", "- I check the log first.", 1 },
		{ "doc.md", "- Turn \"Share My Finds\" off, or Share My Finds in the panel.", 0 },
		{ "doc.md", "- A refusal reads `owner=unknown` in the log.", 0 },
		{ "doc.md", "- Write the report with no \"I\" and no subject.", 0 },
		{ "doc.md", "- I: Iron Buckle; Iron Grenade.", 0 },
		{ "README.md", "> The name's Jig Boltgrip! I make gadgets to make my life easier.", 0 },
		{ "doc.md", "> The name's Jig Boltgrip! I make gadgets to make my life easier.", 1 },
	}
	for _, row in ipairs(rows) do
		it(("exits %d on %s %q"):format(row[3], row[1], row[2]), function()
			assert.are.equal(row[3], Exit(row[1], row[2]))
		end)
	end
end)
