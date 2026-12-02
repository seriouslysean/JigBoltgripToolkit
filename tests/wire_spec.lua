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

	-- Fails if group delivery adds a kind other than these four or reuses a released letter: a released kit reads its own
	-- letters and refuses only letters it does not know (the exchange below). The extension stays outside the block above.
	it("group delivery adds exactly the kinds W, F, Q and B, none a released kit's", function()
		local group = Read(WORK):match("local GROUP_KIND = (%b{})")
		assert(group == '{ WAY = "W", FOLLOW = "F", GET = "Q", DATA = "B" }', "the group kinds are " .. tostring(group))
		for line in io.lines("tests/released.txt") do
			local commit = line:match("^(%x+) ")
			if commit then
				local theirs = assert(Released(commit, "Work.lua") or Released(commit, "JigBoltgripToolkit.lua"))
				local kinds = assert(theirs:match("local KIND = (%b{})"), "no kinds at " .. commit)
				for letter in group:gmatch('"(%u)"') do
					assert(not kinds:find('"' .. letter .. '"', 1, true), letter .. " is a kind of the kit at " .. commit)
				end
			end
		end
	end)
end)

describe("wire exchange with the released kit", function()
	local busted_it = it
	local function it(name, fn) busted_it(name, real(fn)) end

	local sent, store, rowBytes, timers

	-- A fresh client: every share has its own AceComm object, and what it sends is kept for the spec to deliver.
	-- With rowBytes, each row lengthens the encoded text by that many bytes: made up to the shape of a real reply.
	local function NewClient()
		sent, store, rowBytes = {}, {}, 0
		LibStub = nil
		dofile(LIBSTUB)
		SlashCmdList = {}
		IsLoggedIn = function() return true end
		CreateFrame = function()
			return { SetScript = function() end, RegisterEvent = function() end, UnregisterEvent = function() end, UnregisterAllEvents = function() end }
		end
		EventUtil = { ContinueOnPlayerLogin = function() end, ContinueOnAddOnLoaded = function() end }
		-- Timers are kept, never run on their own: a spec runs them (RunTimers).
		timers = {}
		C_Timer = { After = function() end, NewTimer = function(_, fn)
			local timer = { fn = fn, Cancel = function(timer) timer.cancelled = true end }
			timers[#timers + 1] = timer
			return timer
		end }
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
			SerializeCBOR = function(value)
				store[#store + 1] = value
				local bytes = rowBytes * (type(value) == "table" and #value or 0)
				return "T" .. #store .. (bytes > 0 and (":" .. ("x"):rep(bytes)) or "")
			end,
			DeserializeCBOR = function(token) return store[tonumber(token:match("^T(%d+)"))] end,
			CompressString = function(text) return text end, DecompressString = function(text) return text end,
			EncodeBase64 = function(text) return text end, DecodeBase64 = function(text) return text end,
		}
		local comm = LibStub:NewLibrary("AceComm-3.0", 1)
		function comm:Embed(target)
			target.handlers = {}
			target.RegisterComm = function(owner, prefix, handler) owner.handlers[prefix] = handler end
			target.UnregisterComm = function(owner, prefix) owner.handlers[prefix] = nil end
			target.SendCommMessage = function(owner, prefix, text, channel, name, _, callback, argument)
				sent[#sent + 1] = { from = owner, prefix = prefix, text = text, channel = channel, target = name,
					callback = callback, argument = argument }
			end
		end
	end
	setfenv(NewClient, G)

	-- One player: a toolkit that is the released kit's or the current one's, and a share on it holding `found` entries.
	-- With `save`, the entries were numbered before, 1 to `found`, as an existing collection's are.
	local function Peer(which, commit, found, save)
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
		peer.db = save or {}
		local entries = {}
		for index = 1, found do entries[index] = { n = index, rev = save and index or nil } end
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
		assert(reply and tonumber(reply:match("^D %d+%-%d+ 0 (%d+) T%d+$")) == server.db.exchange.revision,
			"the server replies in the form the client reads: " .. tostring(reply))
		Handler(client, client.share.dataPrefix)(nil, reply, "WHISPER", "Mallory")
	end

	-- Every message sent goes to the other player in order, its send callback first, as ChatThrottleLib reports a
	-- message sent before the other client reads it.
	local function Deliver(a, b)
		local index = 0
		while index < #sent and index < 10000 do
			index = index + 1
			local message = sent[index]
			if message.callback then message.callback(message.argument, #message.text, #message.text, true) end
			local to = message.from == a.share.comm and b or a
			local handler = Handler(to, message.prefix)
			if handler then handler(nil, message.text, message.channel, "Mallory") end
		end
	end

	local receivers = { { kit = "current", label = "current kit" } }
	for line in io.lines("tests/released.txt") do
		local commit, minor, releases = line:match("^(%x+) (%d+) (.+)$")
		if commit then receivers[#receivers + 1] = { kit = "released", commit = commit, label = ("released kit (%s, MINOR %s)"):format(releases, minor) } end
	end
	for _, receiver in ipairs(receivers) do
		-- Fails if a first sync stalls: a receiver takes 64 replies for one request, then waits for a probe that may not
		-- come that session, and one-message replies make a first sync of 300 revisions about 150 replies.
		it(("a first sync of 300 revisions in one-message replies completes against a receiver on the %s"):format(receiver.label), function()
			NewClient()
			rowBytes = 100
			local server, client = Peer("current", nil, 300), Peer(receiver.kit, receiver.commit, 0)
			Handler(client, client.share.prefix)(nil, server.share:Offer("O"), "PARTY", "Mallory")
			Deliver(server, client)
			local replies = 0
			for _, message in ipairs(sent) do
				if message.from == server.share.comm and message.prefix == server.share.dataPrefix then
					replies = replies + 1
					assert(#message.text <= 255, "a reply is " .. #message.text .. " bytes")
				end
			end
			assert(replies > 128, "the sync took " .. replies .. " replies, too few to pass the receiver's cap twice")
			assert(#client.merged == 300 and client.db.exchange.received[server.db.exchange.id] == server.db.exchange.revision,
				"the receiver stopped at revision " .. tostring(client.db.exchange.received[server.db.exchange.id]) .. " after " .. replies .. " replies")
		end)
	end

	for _, receiver in ipairs(receivers) do
		-- Fails if a save holding one revision twice is sent as it is: two saves merged by hand, each numbered from 1, made
		-- replies of 64 rows over 32 revisions, which every receiver refused and moved past; 834 of 998 rows never arrived.
		it(("a collection holding revisions twice syncs whole, again from 0, to a receiver on the %s"):format(receiver.label), function()
			NewClient()
			rowBytes = 100
			local server, client = Peer("current", nil, 0), Peer(receiver.kit, receiver.commit, 0)
			local entries = {}
			for index = 1, 60 do entries[index] = { n = index, rev = math.ceil(index / 2) } end
			server.db = { exchange = { id = "1700000000-1", revision = 30, received = {}, reread = 1 } }
			server.share:Load(server.db, function(add) for _, entry in ipairs(entries) do add(entry) end end)
			-- The receiver already moved past every refused reply of the old collection.
			client.db.exchange.received["1700000000-1"] = 30
			Handler(client, client.share.prefix)(nil, server.share:Offer("O"), "PARTY", "Mallory")
			Deliver(server, client)
			for _, message in ipairs(sent) do
				local after, through, token = message.text:match("^D %S+ (%d+) (%d+) T(%d+)")
				if token then
					assert(#store[tonumber(token)] <= through - after, "a reply holds " .. #store[tonumber(token)] .. " rows over " .. (through - after) .. " revisions")
				end
			end
			assert(server.db.exchange.id ~= "1700000000-1" and #client.merged == 60,
				"the receiver took " .. #client.merged .. " of 60 rows under " .. server.db.exchange.id)
		end)
	end

	local function Copy(value)
		if type(value) ~= "table" then return value end
		local copy = {}
		for key, field in pairs(value) do copy[key] = Copy(field) end
		return copy
	end

	for _, receiver in ipairs(receivers) do
		-- Fails if a revision is given twice: a save lost in a crash, or restored from a backup, numbered the next finds from
		-- its saved counter again, and a receiver that had read the lost finds never asked for the new ones.
		it(("finds made after the sender's save rolled back reach a receiver on the %s that read the lost ones"):format(receiver.label), function()
			NewClient()
			local server, client = Peer("current", nil, 5), Peer(receiver.kit, receiver.commit, 0)
			local save, entries = Copy(server.db), {}
			for _, row in ipairs(server.share.revisions) do entries[#entries + 1] = Copy(row.entry) end
			for n = 6, 15 do server.share:Mark({ n = n }) end
			Handler(client, client.share.prefix)(nil, server.share:Offer("O"), "PARTY", "Mallory")
			Deliver(server, client)
			assert(#client.merged == 15, "the first sync merged " .. #client.merged .. " rows")
			-- The game closed before saving; the sender loads the save a minute later and finds ten others.
			wipe(sent)
			GetServerTime = function() return 1700000060 end
			local restarted = Peer("current", nil, 0)
			restarted.db = save
			restarted.share:Load(save, function(add) for _, entry in ipairs(entries) do add(entry) end end)
			for n = 16, 25 do restarted.share:Mark({ n = n }) end
			Handler(client, client.share.prefix)(nil, restarted.share:Offer("O"), "PARTY", "Mallory")
			Deliver(restarted, client)
			local taken = {}
			for _, row in ipairs(client.merged) do taken[row.n] = true end
			for n = 16, 25 do assert(taken[n], "find " .. n .. " never reached the receiver") end
			assert(client.db.exchange.received[save.exchange.id] == save.exchange.revision, "the receiver stopped short of the tip")
		end)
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
						assert(client.db.exchange.received[server.db.exchange.id] == server.db.exchange.revision, "the client kept how far it has read")
					end)
			end
		end
	end

	-- A party of named players: every message goes to its whisper target, or to everyone on the channel, its sender
	-- included, as the game echoes a group's addon messages. Send callbacks first, as in Deliver. `lost(message, to)`
	-- names a message a player never receives. Starts after the messages already routed.
	local routed = 0
	local function Route(peers, lost)
		while routed < #sent and routed < 40000 do
			routed = routed + 1
			local message = sent[routed]
			if message.callback then message.callback(message.argument, #message.text, #message.text, true) end
			local from
			for _, peer in ipairs(peers) do
				if peer.share.comm == message.from then from = peer end
			end
			for _, to in ipairs(peers) do
				if (message.channel ~= "WHISPER" or to.name == message.target) and not (lost and lost(message, to)) then
					local handler = Handler(to, message.prefix)
					if handler then handler(nil, message.text, message.channel, from.name) end
				end
			end
		end
	end

	-- Players by name, each `{ name, kit, commit, found, save }`, in one home party; the first switched to group when `group`
	-- is set. Every player joins the party's channel, which sends its hello.
	local function Party(group, ...)
		local peers, names = {}, {}
		routed = 0
		LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
		IsInGroup = function(category) return category == LE_PARTY_CATEGORY_HOME end
		UnitInParty = function(name) return names[name] == true end
		C_AddOns = { GetAddOnMetadata = function() end }
		for index, player in ipairs({ ... }) do
			local peer = Peer(player[2], player[3], player[4], player[5])
			peer.name, names[player[1]] = player[1], true
			if index == 1 and group then peer.share:SetWay("group") end
			peers[index] = peer
		end
		for _, peer in ipairs(peers) do peer.share:Refresh() end
		return peers
	end
	setfenv(Party, G)

	-- The messages one player sent whose first letter is `kind`.
	local function Kinds(peer, kind)
		local found = {}
		for _, message in ipairs(sent) do
			if message.from == peer.share.comm and message.text:sub(1, 1) == kind then found[#found + 1] = message end
		end
		return found
	end

	local newest
	for line in io.lines("tests/released.txt") do
		local commit, minor, releases = line:match("^(%x+) (%d+) (.+)$")
		if commit then
			newest = { commit = commit, label = ("%s, MINOR %s"):format(releases, minor) }
			-- Fails if a released kit acts on a group delivery message: each must end on a refusal it already has (a bad
			-- header, data not by whisper, an unknown whispered kind), with its request, cursor and rows as they were.
			it(("every group delivery message leaves a player on the released kit (%s) as it was"):format(newest.label), function()
				NewClient()
				local ann, bob, cid = unpack(Party(true, { "Ann", "current", nil, 30 }, { "Bob", "current", nil, 0 },
					{ "Cid", "released", commit, 0 }))
				-- Bob follows Ann and is sent to on the party; Cid's own request to Ann waits.
				Handler(bob, bob.share.prefix)(nil, Kinds(ann, "W")[1].text, "PARTY", "Ann")
				Handler(ann, ann.share.prefix)(nil, Kinds(bob, "F")[1].text, "WHISPER", "Bob")
				Handler(bob, bob.share.prefix)(nil, ann.share:Offer("O"), "PARTY", "Ann")
				Handler(ann, ann.share.dataPrefix)(nil, Kinds(bob, "Q")[1].text, "WHISPER", "Bob")
				Handler(cid, cid.share.prefix)(nil, ann.share:Offer("O"), "PARTY", "Ann")
				local before, active = #sent, cid.share.active
				local after = active and active.after
				assert(active and Kinds(cid, "G")[1], "Cid asked nothing")
				for _, case in ipairs({
					{ Kinds(ann, "W")[1].text, "prefix", "PARTY" }, { Kinds(ann, "W")[1].text, "prefix", "GUILD" },
					{ Kinds(bob, "F")[1].text, "prefix", "WHISPER" }, { Kinds(bob, "Q")[1].text, "dataPrefix", "WHISPER" },
					{ Kinds(ann, "B")[1].text, "dataPrefix", "PARTY" },
				}) do
					Handler(cid, cid.share[case[2]])(nil, case[1], case[3], "Ann")
					assert(#sent == before and #cid.merged == 0 and next(cid.db.exchange.received) == nil
						and cid.share.active == active and active.after == after, case[1]:sub(1, 1) .. " on " .. case[3] .. " changed Cid's state")
				end
				Route({ ann, bob, cid })
				assert(#cid.merged == 30 and #Kinds(cid, "Q") == 0 and #Kinds(cid, "F") == 0, "Cid took " .. #cid.merged .. " rows")
			end)
		end
	end

	-- Fails if a party that mixes kits stops syncing either way: a group sender must still whisper a released kit, and a
	-- released sender is followed by whisper.
	for _, case in ipairs({ { "a group sender on the current kit", true, "current", "released" },
		{ "a sender on the released kit", false, "released", "current" } }) do
		it(("%s syncs a party of current and released kits (%s)"):format(case[1], newest.label), function()
			NewClient()
			rowBytes = 100
			local function Player(name, which, found) return { name, which, which == "released" and newest.commit or nil, found } end
			local ann, bob, cid = unpack(Party(case[2], Player("Ann", case[3], 30), Player("Bob", "current", 0), Player("Cid", case[4], 0)))
			Route({ ann, bob, cid })
			for _, peer in ipairs({ bob, cid }) do
				local have = peer.db.exchange.received[ann.db.exchange.id]
				assert(have == ann.db.exchange.revision, peer.name .. " stopped at " .. tostring(have))
			end
			assert((#Kinds(ann, "B") > 0) == case[2] and (#Kinds(bob, "Q") > 0) == case[2],
				#Kinds(ann, "B") .. " group sends and " .. #Kinds(bob, "Q") .. " group requests")
		end)
	end

	-- Routes, then runs every timer still waiting, as time passing would, until nothing more is sent.
	local function Settle(peers, lost)
		for _ = 1, 50 do
			Route(peers, lost)
			-- Only timers already waiting: one started by another's run waits for the next pass.
			local ran = false
			for index = 1, #timers do
				local timer = timers[index]
				if not (timer.cancelled or timer.ran) then
					timer.ran, ran = true, true
					timer.fn()
				end
			end
			if not ran and routed == #sent then return end
		end
	end

	-- Fails if a follower stalls behind its sender: one took 64 group batches, some sent for another follower's requests,
	-- so the sender's count of its requests had not reached 64; its hello for a fresh offer went unanswered, and one lost
	-- group batch left it at 128 of 300 with nothing to ask again.
	it("a follower whose request was lost, then a group batch, still reaches the sender's tip", function()
		NewClient()
		rowBytes = 100
		local ann, bob, cid = unpack(Party(true, { "Ann", "current", nil, 300 }, { "Bob", "current", nil, 0 },
			{ "Cid", "current", nil, 0 }))
		-- Ann has just heard Cid's answer on the party, so she answers no hello from Cid within the next 3 seconds; the
		-- stand-in clock never moves.
		Handler(ann, ann.share.prefix)(nil, cid.share:Offer("A"), "PARTY", "Cid")
		local request, batch
		Settle({ ann, bob, cid }, function(message, to)
			-- One of Cid's group requests never reaches Ann; Bob's request brings the batch, and Ann's count for Cid starts again.
			if not request and to == ann and message.from == cid.share.comm and message.text:match("^Q %S+ " .. ann.share.revisions[20].rev .. "$") then
				request = true
				return true
			end
			-- The first group batch Cid would take with no request open.
			if not batch and to == cid and message.text:sub(1, 1) == "B" and not cid.share.active then
				batch = message.text:match("^B %S+ (%d+)")
				return true
			end
		end)
		assert(request and batch, "the losses did not happen")
		for _, peer in ipairs({ bob, cid }) do
			local have = peer.db.exchange.received[ann.db.exchange.id]
			assert(have == ann.db.exchange.revision, peer.name .. " stopped at " .. tostring(have) .. ", the batch from " .. batch .. " lost")
		end
	end)

	-- Fails if a sender left on whisper sends anything a released kit would not: the same exchange from the same save on
	-- both kits makes the same messages, byte for byte, starts as many timers and saves the same exchange fields. The save
	-- is numbered already: a new entry's revision differs by design, as the clock gives it.
	it(("whisper delivery sends, times and saves what the released kit (%s) does"):format(newest.label), function()
		local runs = {}
		for _, which in ipairs({ "released", "current" }) do
			NewClient()
			rowBytes = 100
			math.randomseed(1)
			local commit = which == "released" and newest.commit or nil
			local save = { exchange = { id = "1700000000-1", revision = 30, received = {}, reread = 1 } }
			local peers = Party(false, { "Ann", which, commit, 30, save }, { "Bob", which, commit, 0 })
			Route(peers)
			local run = {}
			for index, message in ipairs(sent) do
				run[index] = table.concat({ message.prefix, message.channel, tostring(message.target), message.text }, " ")
			end
			local fields = {}
			for _, peer in ipairs(peers) do
				for key in pairs(peer.db.exchange) do fields[#fields + 1] = peer.name .. "." .. key end
			end
			table.sort(fields)
			run[#run + 1] = "timers " .. #timers .. ", saved " .. table.concat(fields, " ")
			assert(peers[2].db.exchange.received[peers[1].db.exchange.id] == 30, which .. ": the sync did not finish")
			runs[which] = run
		end
		assert(#runs.current == #runs.released, #runs.current .. " messages against " .. #runs.released)
		for index, text in ipairs(runs.released) do
			assert(runs.current[index] == text, "message " .. index .. " was " .. runs.current[index] .. ", not " .. text)
		end
	end)
end)
