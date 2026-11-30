-- Offline specs for the wire: a player on a released kit (tests/released.txt) and a player on the current work file share
-- under one prefix and protocol, so each must read what the other sends. Both shares run in one Lua state; AceComm, the
-- client's encoding calls and its timers are stand-ins, so the exchange checks headers, kinds and revisions, not bytes.
-- The bytes are held by the first spec: the wire-format code must read the same as the released kit's.
-- busted        (JBT_LIBRARY defaults to JigBoltgripToolkit.lua, JBT_WORK to Work.lua, JBT_LIBSTUB to tests/LibStub.lua)
local LIBRARY = os.getenv("JBT_LIBRARY") or "JigBoltgripToolkit.lua"
local WORK = os.getenv("JBT_WORK") or "Work.lua"
local LIBSTUB = os.getenv("JBT_LIBSTUB") or "tests/LibStub.lua"

local G = getfenv(0)
local function real(fn)
	return function(...) setfenv(fn, G); return fn(...) end
end

local function Read(path)
	local file = assert(io.open(path))
	local text = file:read("*a")
	file:close()
	return text
end

-- A file of a released commit, or nil when the commit has none.
local function Released(commit, file)
	local pipe = assert(io.popen("git show " .. commit .. ":" .. file .. " 2>/dev/null"))
	local text = pipe:read("*a")
	pipe:close()
	return text ~= "" and text or nil
end

-- The wire-format code of a kit file: Encode, Decode and ParseHeader, and the block of limits, kinds and ID bounds, with
-- comments dropped and the library table named `work`.
local function WireText(text)
	text = text:gsub("%-%-[^\n]*", ""):gsub("%f[%w_]lib%f[^%w_]", "work")
	local pieces = { text:match("local MAX_WIRE_NUMBER.-\nlocal SHARE_EVENTS") }
	for _, name in ipairs({ "Encode", "Decode", "ParseHeader" }) do
		pieces[#pieces + 1] = text:match("local function " .. name .. "%(.-\nend\n")
	end
	assert(#pieces == 4, "the wire-format code was not found")
	return (table.concat(pieces, "\n"):gsub("%s+", " "))
end

describe("wire format against the released kit", function()
	local busted_it = it
	local function it(name, fn) busted_it(name, real(fn)) end

	for line in io.lines("tests/released.txt") do
		local commit, minor, releases = line:match("^(%x+) (%d+) (.+)$")
		if commit then
			-- Fails if a change to Encode, Decode, the header parse, the message kinds or a size or count limit lands without a
			-- decision: players on the released kit read the same messages. To change the format, raise the share's protocol
			-- number (it is in both prefixes) and list the new kit here.
			it(("the wire-format code reads as the released kit's (%s, MINOR %s)"):format(releases, minor), function()
				local theirs = assert(Released(commit, "Work.lua") or Released(commit, "JigBoltgripToolkit.lua"),
					"no kit at " .. commit .. ": the checkout needs the repository's history")
				assert(WireText(Read(WORK)) == WireText(theirs), "the wire format differs from the released kit's")
			end)
		end
	end
end)

describe("wire exchange with the released kit", function()
	local busted_it = it
	local function it(name, fn) busted_it(name, real(fn)) end

	local sent, store

	-- A fresh client: every share has its own AceComm object, and what it sends is kept for the spec to deliver.
	local function NewClient()
		sent, store = {}, {}
		LibStub = nil
		dofile(LIBSTUB)
		SlashCmdList = {}
		IsLoggedIn = function() return true end
		CreateFrame = function()
			return { SetScript = function() end, RegisterEvent = function() end, UnregisterEvent = function() end, UnregisterAllEvents = function() end }
		end
		EventUtil = { ContinueOnPlayerLogin = function() end, ContinueOnAddOnLoaded = function() end }
		C_Timer = { After = function() end, NewTimer = function() return { Cancel = function() end } end }
		function wipe(t) for key in pairs(t) do t[key] = nil end return t end
		issecretvalue = function() return false end
		debugprofilestop, GetTime, GetServerTime = function() return 0 end, function() return 1000 end, function() return 1700000000 end
		UnitName = function() return "Tester" end
		UnitInParty = function(name) return name == "Mallory" end
		UnitInRaid, IsInGuild, IsInGroup, IsInRaid = function() end, function() return false end, function() return false end, function() return false end
		BNGetNumFriends = function() return 0 end
		C_FriendList = { GetNumFriends = function() return 0 end, ShowFriends = function() end }
		C_ChatInfo = { InChatMessagingLockdown = function() return false end }
		Enum = { CompressionMethod = { Deflate = 1 } }
		C_EncodingUtil = {
			SerializeCBOR = function(value) store[#store + 1] = value return "T" .. #store end,
			DeserializeCBOR = function(token) return store[tonumber(token:match("^T(%d+)$"))] end,
			CompressString = function(text) return text end, DecompressString = function(text) return text end,
			EncodeBase64 = function(text) return text end, DecodeBase64 = function(text) return text end,
		}
		local comm = LibStub:NewLibrary("AceComm-3.0", 1)
		function comm:Embed(target)
			target.handlers = {}
			target.RegisterComm = function(owner, prefix, handler) owner.handlers[prefix] = handler end
			target.UnregisterComm = function(owner, prefix) owner.handlers[prefix] = nil end
			target.SendCommMessage = function(owner, prefix, text, channel, name)
				sent[#sent + 1] = { from = owner, prefix = prefix, text = text, channel = channel, target = name }
			end
		end
	end
	setfenv(NewClient, G)

	-- One player: a toolkit that is the released kit's or the current one's, and a share on it holding `found` entries.
	local function Peer(which, commit, found)
		local tk
		if which == "current" then
			assert(loadstring(Read(LIBRARY), "JigBoltgripToolkit"))()
			local ns = {}
			assert(loadstring(Read(WORK), "Work"))("Alpha", ns)
			tk = ns.toolkit
		else
			local core = assert(Released(commit, "JigBoltgripToolkit.lua"), "no kit at " .. commit .. ": the checkout needs the repository's history")
			assert(loadstring(core, "JigBoltgripToolkit@released"))()
			local work = Released(commit, "Work.lua")
			if work then
				local ns = {}
				assert(loadstring(work, "Work@released"))("Alpha", ns)
				tk = ns.toolkit
			else
				tk = LibStub(core:match('"(JigBoltgripToolkit%-%d%.0)", %d+'))
			end
		end
		local peer = { merged = {} }
		peer.share = tk:NewShare({ addon = "Alpha" }, { protocol = 1, kinds = { thing = true },
			wire = function(entry) return { k = "thing", n = entry.n } end,
			validate = function() return true end,
			merge = function(rows) for _, row in ipairs(rows) do peer.merged[#peer.merged + 1] = row end return #rows > 0 end,
			sending = function() return true end, receiving = function() return true end })
		peer.db = {}
		local entries = {}
		for index = 1, found do entries[index] = { n = index } end
		peer.share:Load(peer.db, function(add) for _, entry in ipairs(entries) do add(entry) end end)
		peer.share:Connect(true)
		return peer
	end
	setfenv(Peer, G)

	-- What the last message `from` sent on `prefix`, and the peer's handler for a prefix.
	local function LastSent(peer, prefix)
		for index = #sent, 1, -1 do
			if sent[index].from == peer.share.comm and sent[index].prefix == prefix then return sent[index].text end
		end
	end
	local function Handler(peer, prefix) return peer.share.comm.handlers[prefix] end

	-- The server offers what it holds; the client asks for it by the header the server's kit reads; the server replies
	-- in the form the client's kit reads; the client merges the rows.
	local function Transfer(server, client)
		Handler(client, client.share.prefix)(nil, server.share:Offer("O"), "PARTY", "Mallory")
		local request = LastSent(client, client.share.dataPrefix)
		assert(request and request:match("^G %d+%-%d+ 0$"), "the client asks with a request the other kit reads: " .. tostring(request))
		Handler(server, server.share.dataPrefix)(nil, request, "WHISPER", "Mallory")
		local reply = LastSent(server, server.share.dataPrefix)
		assert(reply and reply:match("^D %d+%-%d+ 0 3 T%d+$"), "the server replies in the form the client reads: " .. tostring(reply))
		Handler(client, client.share.dataPrefix)(nil, reply, "WHISPER", "Mallory")
	end

	for line in io.lines("tests/released.txt") do
		local commit, minor, releases = line:match("^(%x+) (%d+) (.+)$")
		if commit then
			for _, case in ipairs({ { server = "released", client = "current" }, { server = "current", client = "released" } }) do
				it(("headers, kinds and revisions: a player on the %s kit gives three finds to a player on the %s kit (%s, MINOR %s)"):format(case.server, case.client, releases, minor),
					function()
						NewClient()
						local server, client = Peer(case.server, commit, 3), Peer(case.client, commit, 0)
						assert(server.share.prefix == client.share.prefix and server.share.dataPrefix == client.share.dataPrefix,
							"both kits name the share's prefixes alike")
						Transfer(server, client)
						assert(#client.merged == 3 and client.merged[1].n == 1 and client.merged[3].n == 3, "the client merged " .. #client.merged .. " rows")
						assert(client.db.exchange.received[server.db.exchange.id] == 3, "the client kept how far it has read")
					end)
			end
		end
	end
end)
