-- Offline specs for the wire: a player on a released kit (tests/released.txt) and a player on the current work file. A
-- kit whose prefixes match the current one's must read the same messages; one whose prefixes differ must hear nothing of
-- it. Players on the current kit exchange their rows through crashes and relaunches. Every share runs in one Lua state;
-- AceComm, the client's encoding calls and its timers are stand-ins, so the exchange checks headers, kinds and
-- revisions, not bytes.
-- busted        (JBT_LIBRARY defaults to JigBoltgripToolkit.lua, JBT_WORK to Work.lua, JBT_SHARE to Share.lua,
--               JBT_LIBSTUB to tests/LibStub.lua)
local LIBRARY = os.getenv("JBT_LIBRARY") or "JigBoltgripToolkit.lua"
local WORK = os.getenv("JBT_WORK") or "Work.lua"
local SHARE = os.getenv("JBT_SHARE") or "Share.lua"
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
	-- Which friends a refresh greets sits among the limits and never goes on the wire.
	text = text:gsub("local FRIENDS_ALL[^\n]*\n", "")
	local pieces = { text:match("local MAX_WIRE_NUMBER.-\nlocal SHARE_EVENTS") }
	for _, name in ipairs({ "Encode", "Decode", "ParseHeader" }) do
		pieces[#pieces + 1] = text:match("local function " .. name .. "%(.-\nend\n")
	end
	assert(#pieces == 4, "the wire-format code was not found")
	return (table.concat(pieces, "\n"):gsub("%s+", " "))
end

describe("wire exchange", function()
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
			return { SetScript = function() end, RegisterEvent = function() end, UnregisterEvent = function() end, UnregisterAllEvents = function() end,
			Show = function() end, Hide = function() end }
		end
		C_AddOns = { GetAddOnMetadata = function() end }
		EventRegistry = { RegisterCallback = function() end }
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
		Ambiguate = function(name) return name end
		UnitInParty = function(name) return name == "Mallory" end
		UnitInRaid, IsInGuild, IsInGroup, IsInRaid = function() end, function() return false end, function() return false end, function() return false end
		BNGetNumFriends = function() return 0 end
		C_FriendList = { GetNumFriends = function() return 0 end, ShowFriends = function() end }
		C_ChatInfo = { InChatMessagingLockdown = function() return false end, IsAddonMessagePrefixRegistered = function() return true end }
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

	-- One player: a toolkit that is the released kit's or the current one's, and a share on it holding `found` entries,
	-- or the saved table and found entries given.
	local function Peer(which, commit, found, db, entries)
		local tk
		if which == "current" then
			assert(loadstring(Read(LIBRARY), "JigBoltgripToolkit"))()
			local ns = {}
			assert(loadstring(Read(WORK), "Work"))("Alpha", ns)
			assert(loadstring(Read(SHARE), "Share"))("Alpha", ns)
			tk = ns.toolkit
		else
			local core = assert(Released(commit, "JigBoltgripToolkit.lua"), "no kit at " .. commit .. ": the checkout needs the repository's history")
			assert(loadstring(core, "JigBoltgripToolkit@released"))()
			local work = Released(commit, "Work.lua")
			if work then
				local ns = {}
				assert(loadstring(work, "Work@released"))("Alpha", ns)
				local sharing = Released(commit, "Share.lua")
				if sharing then assert(loadstring(sharing, "Share@released"))("Alpha", ns) end
				tk = ns.toolkit
			else
				tk = LibStub(core:match('"(JigBoltgripToolkit%-%d%.0)", %d+'))
			end
		end
		local peer = { merged = {} }
		peer.share = tk:NewShare(which == "current" and tk:NewModule("Alpha") or { addon = "Alpha" }, { protocol = 1, kinds = { thing = true },
			wire = function(entry) return { k = "thing", n = entry.n, v = entry.v } end,
			validate = function() return true end,
			merge = function(rows) for _, row in ipairs(rows) do peer.merged[#peer.merged + 1] = row end return #rows > 0 end,
			sending = function() return true end, receiving = function() return true end })
		peer.db = db or {}
		if not entries then
			entries = {}
			for index = 1, found do entries[index] = { n = index } end
		end
		peer.entries = entries
		peer.share:Load(peer.db, function(add) for _, entry in ipairs(entries) do add(entry) end end)
		peer.share:Connect(true)
		return peer
	end
	setfenv(Peer, G)

	-- The peer's handler for a prefix.
	local function Handler(peer, prefix) return peer.share.comm.handlers[prefix] end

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

	-- Fails if a first sync stalls: a receiver takes 64 replies for one request, then waits for a probe that may not
	-- come that session, and one-message replies make a first sync of 300 revisions about 150 replies.
	it("a first sync of 300 revisions in one-message replies completes", function()
		NewClient()
		rowBytes = 100
		local server, client = Peer("current", nil, 300), Peer("current", nil, 0)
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
		assert(#client.merged == 300 and client.db.exchange.received[server.db.exchange.id] == 300,
			"the receiver stopped at revision " .. tostring(client.db.exchange.received[server.db.exchange.id]) .. " after " .. replies .. " replies")
	end)

	-- Fails if a save holding one revision twice is sent as it is: two saves merged by hand, each numbered from 1, made
	-- replies of 64 rows over 32 revisions, which every receiver refused and moved past; 834 of 998 rows never arrived.
	it("a collection holding revisions twice syncs whole, again from 0", function()
		NewClient()
		rowBytes = 100
		local server, client = Peer("current", nil, 0), Peer("current", nil, 0)
		local entries = {}
		for index = 1, 60 do entries[index] = { n = index, rev = math.ceil(index / 2) } end
		server.db = { exchange = { id = "1700000000-1", revision = 30, received = {}, reread = 1 } }
		server.share:Load(server.db, function(add) for _, entry in ipairs(entries) do add(entry) end end)
		-- The receiver already moved past every refused reply of the old collection.
		client.db.exchange.received["1700000000-1"] = 30
		Handler(client, client.share.prefix)(nil, server.share:Offer("O"), "PARTY", "Mallory")
		Deliver(server, client)
		for _, message in ipairs(sent) do
			local after, through, token = message.text:match("^D %S+ %S+ (%d+) (%d+) T(%d+)")
			if token then
				assert(#store[tonumber(token)] <= through - after, "a reply holds " .. #store[tonumber(token)] .. " rows over " .. (through - after) .. " revisions")
			end
		end
		assert(server.db.exchange.id ~= "1700000000-1" and #client.merged == 60,
			"the receiver took " .. #client.merged .. " of 60 rows under " .. server.db.exchange.id)
	end)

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
			-- A player left out of the list crashed: what it had queued never leaves.
			for _, to in ipairs(from and peers or {}) do
				if (message.channel ~= "WHISPER" or to.name == message.target) and not (lost and lost(message, to)) then
					local handler = Handler(to, message.prefix)
					if handler then handler(nil, message.text, message.channel, from.name) end
				end
			end
		end
	end

	-- Players by name, each `{ name, kit, commit, found }`, in one home party; the first switched to group when `group`
	-- is set. Every player joins the party's channel, which sends its hello.
	local function Party(group, ...)
		local peers, names = {}, {}
		routed = 0
		LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
		IsInGroup = function(category) return category == LE_PARTY_CATEGORY_HOME end
		UnitInParty = function(name) return names[name] == true end
		C_AddOns = { GetAddOnMetadata = function() end }
		for index, player in ipairs({ ... }) do
			local peer = Peer(player[2], player[3], player[4])
			peer.name, names[player[1]] = player[1], true
			if index == 1 and group then peer.share:SetWay("group") end
			peers[index] = peer
		end
		-- The refresh of the next frame, then the hello's hold-off over; a released kit sends its hello with the refresh.
		for _, peer in ipairs(peers) do
			peer.share:Refresh()
			if peer.share.SendHellos then peer.share:SendHellos() end
		end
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

	for line in io.lines("tests/released.txt") do
		local commit, minor, releases = line:match("^(%x+) (%d+) (.+)$")
		if commit then
			-- Fails if a released kit on other prefixes and the current one take anything from each other: the released kit has
			-- no generation, so its revisions say nothing of a crash, and a current receiver would skip rows. A released kit on
			-- the current prefixes is not exchanged with: its wire-format source must read as the current one's, so to change
			-- the format, change the prefixes.
			it(("a player on the released kit (%s, MINOR %s) on other prefixes takes nothing from one on the current kit, or on the same prefixes has the same wire-format source"):format(releases, minor), function()
				NewClient()
				rowBytes = 100
				local old, new = unpack(Party(false, { "Ann", "released", commit, 30 }, { "Bob", "current", nil, 30 }))
				if old.share.prefix == new.share.prefix or old.share.dataPrefix == new.share.dataPrefix then
					local theirs = assert(Released(commit, "Share.lua") or Released(commit, "Work.lua") or Released(commit, "JigBoltgripToolkit.lua"))
					assert(WireText(Read(SHARE)) == WireText(theirs), "the released kit shares the prefixes and reads another wire format")
					return
				end
				Route({ old, new })
				for _, peer in ipairs({ old, new }) do
					assert(#peer.merged == 0 and next(peer.db.exchange.received) == nil and #Kinds(peer, "G") == 0,
						peer.name .. " asked for or took " .. #peer.merged .. " rows")
				end
				assert(#Kinds(old, "H") > 0 and #Kinds(new, "H") > 0, "the two players did not both say hello")
			end)
		end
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
			if not request and to == ann and message.from == cid.share.comm and message.text:match("^Q %S+ %S+ 20$") then
				request = true
				return true
			end
			-- The first group batch Cid would take with no request open.
			if not batch and to == cid and message.text:sub(1, 1) == "B" and not cid.share.active then
				batch = message.text:match("^B %S+ %S+ (%d+)")
				return true
			end
		end)
		assert(request and batch, "the losses did not happen")
		for _, peer in ipairs({ bob, cid }) do
			local have = peer.db.exchange.received[ann.db.exchange.id]
			assert(have == 300, peer.name .. " stopped at " .. tostring(have) .. ", the batch from " .. batch .. " lost")
		end
	end)

	-- Generations. A player's save is its saved table and found layer, and a receiver's merged rows, as the game wrote
	-- them; a session on a copy of one is a relaunch, which loads the work file again and makes a new generation.
	local function Copy(value)
		if type(value) ~= "table" then return value end
		local copy = {}
		for key, field in pairs(value) do copy[key] = Copy(field) end
		return copy
	end
	local function Saved(peer) return Copy({ db = peer.db, entries = peer.entries, merged = peer.merged }) end
	local function Session(name, save)
		local copy = Copy(save)
		local peer = Peer("current", nil, 0, copy.db, copy.entries)
		peer.name, peer.merged = name, copy.merged
		return peer
	end
	-- Two players on the current kit who trust each other, the first holding `found` entries.
	local function Pair(found)
		NewClient()
		rowBytes, routed = 100, 0
		UnitInParty = function() return true end
		local server, client = Peer("current", nil, found), Peer("current", nil, 0)
		server.name, client.name = "Ann", "Bob"
		return server, client
	end
	setfenv(Pair, G)
	-- A new or changed find, with a value to tell versions of one row apart.
	local function Find(peer, n, v)
		local entry
		for _, held in ipairs(peer.entries) do
			if held.n == n then entry = held end
		end
		if not entry then
			entry = { n = n }
			peer.entries[#peer.entries + 1] = entry
		end
		entry.v = v
		peer.share:Mark(entry)
	end
	local function Offer(server, client, peers, lost)
		Handler(client, client.share.prefix)(nil, server.share:Offer("O"), "PARTY", server.name)
		Settle(peers or { server, client }, lost)
	end
	-- The value a receiver holds for each row: the one merged last.
	local function Holds(peer)
		local held = {}
		for _, row in ipairs(peer.merged) do held[row.n] = row.v or true end
		return held
	end
	-- The revisions a player's requests started from, in order, from message `first` on.
	local function Asked(peer, first)
		local found = {}
		for index = first or 1, #sent do
			local message = sent[index]
			local after = message.from == peer.share.comm and message.text:match("^[GQ] %S+ %S+ (%d+)$")
			if after then found[#found + 1] = tonumber(after) end
		end
		return found
	end

	-- Fails if a receiver skips rows after its sender crashed: the save rolls the counter back, and the next session gave
	-- revisions 1 to 300 the receiver had read to 300 other rows. Fails too if a /reload, which saves, makes the receiver
	-- pull everything again. Each pull is longer than one request's 64 replies.
	it("after the sender's /reload a receiver continues from its cursor; after its crash it takes reused revisions again", function()
		for _, case in ipairs({ { "reload", 300 }, { "crash", 0 } }) do
			local zero, client = Pair(0)
			local before = Saved(zero)
			local first = Session("Ann", before)
			for n = 1, 300 do Find(first, n, "first") end
			Offer(first, client)
			assert(#client.merged == 300, case[1] .. ": the first sync merged " .. #client.merged .. " rows")
			local second = Session("Ann", case[1] == "reload" and Saved(first) or before)
			for n = 301, 600 do Find(second, n, "second") end
			assert(case[1] == "reload" or second.share.revisions[300].rev == 300, "the crash did not reuse the revisions")
			local from = #sent + 1
			Offer(second, client)
			local held, asked = Holds(client), Asked(client, from)
			for n = 301, 600 do assert(held[n] == "second", case[1] .. ": row " .. n .. " never arrived") end
			assert(asked[1] == case[2] and #asked > 64, case[1] .. ": the receiver asked " .. #asked .. " times, first from " .. tostring(asked[1]))
		end
	end)

	-- A known gap (docs/sharing.md): two sessions that draw the same generation look like one, so a crash between them
	-- is not seen and the reused revisions are skipped, as before generations.
	it("a generation drawn twice hides a crash: the receiver keeps its cursor and misses the reused revisions", function()
		local zero, client = Pair(0)
		local before, random = Saved(zero), math.random
		math.random = function() return 7 end
		local ok, first = pcall(Session, "Ann", before)
		math.random = random
		assert(ok, first)
		for n = 1, 300 do Find(first, n, "first") end
		Offer(first, client)
		math.random = function() return 7 end
		local second
		ok, second = pcall(Session, "Ann", before)
		math.random = random
		assert(ok, second)
		assert(second.db.exchange.generation == first.db.exchange.generation, "the two sessions drew different generations")
		for n = 301, 600 do Find(second, n, "second") end
		local from = #sent + 1
		Offer(second, client)
		assert(#Asked(client, from) == 0 and Holds(client)[301] == nil, "the receiver asked after the collision")
	end)

	-- Fails if a session that only served rows it already had, with no new find, leaves no ledger entry: its receivers
	-- would pull everything again next session.
	it("a session with no new find still serves its rows, and the next session continues from where they were read", function()
		local zero, client = Pair(300)
		Offer(zero, client)
		assert(#client.merged == 300, "the first session served " .. #client.merged .. " rows")
		local next = Session("Ann", Saved(zero))
		Find(next, 301, "new")
		local from = #sent + 1
		Offer(next, client)
		local asked = Asked(client, from)
		assert(#asked == 1 and asked[1] == 300 and Holds(client)[301] == "new", "the next session's receiver asked from " .. tostring(asked[1]))
	end)

	-- Fails if one sender cannot serve two receivers in different states after a crash: one holds a generation the
	-- ledger kept, the other one that crashed.
	it("after a crash two receivers each continue or start again, as their generations allow", function()
		local zero, bob = Pair(300)
		local cid = Peer("current", nil, 0)
		cid.name = "Cid"
		Offer(zero, bob, { zero, bob, cid })
		local save = Saved(zero)
		local first = Session("Ann", save)
		for n = 301, 350 do Find(first, n, "first") end
		Offer(first, cid, { first, bob, cid })
		assert(#cid.merged == 350, "Cid took " .. #cid.merged .. " rows")
		local second = Session("Ann", save)
		for n = 351, 400 do Find(second, n, "second") end
		local from = #sent + 1
		Handler(bob, bob.share.prefix)(nil, second.share:Offer("O"), "PARTY", "Ann")
		Offer(second, cid, { second, bob, cid })
		for _, case in ipairs({ { bob, 300 }, { cid, 0 } }) do
			local held, asked = Holds(case[1]), Asked(case[1], from)
			for n = 351, 400 do assert(held[n] == "second", case[1].name .. " missed row " .. n) end
			assert(asked[1] == case[2], case[1].name .. " first asked from " .. tostring(asked[1]))
		end
	end)

	-- Fails if a receiver that crashed mid-pull loses its place, or saved a cursor past the rows it saved.
	it("a receiver that crashed mid-pull continues from its last save", function()
		local server, client = Pair(300)
		local save, crashed
		Offer(server, client, nil, function(_, to)
			if to ~= client then return false end
			if not save and #client.merged >= 100 then save = Saved(client) end
			crashed = crashed or #client.merged >= 200
			return crashed
		end)
		local cursor = save.db.exchange.received[server.db.exchange.id]
		assert(cursor and #save.merged == cursor, "the save holds " .. #save.merged .. " rows and the cursor " .. tostring(cursor))
		local again = Session("Bob", save)
		local from = #sent + 1
		Offer(server, again, { server, again })
		local held = Holds(again)
		for n = 1, 300 do assert(held[n], "row " .. n .. " never arrived") end
		assert(Asked(again, from)[1] == cursor, "the relaunched receiver first asked from " .. tostring(Asked(again, from)[1]))
	end)

	-- Fails if a receiver that asked a sender to validate its cursor, and saw that sender crash before it answered, is
	-- left waiting, or starts again from 0 when the next session can vouch for its cursor.
	it("a sender that crashes between a validation request and its answer: the next session answers it", function()
		local zero, client = Pair(300)
		Offer(zero, client)
		local save = Saved(zero)
		local first = Session("Ann", save)
		Handler(client, client.share.prefix)(nil, first.share:Offer("O"), "PARTY", "Ann")
		assert(sent[#sent].text:match("^V "), "the receiver sent " .. sent[#sent].text)
		routed = #sent
		local second = Session("Ann", save)
		Find(second, 301, "second")
		local from = #sent + 1
		Offer(second, client)
		assert(Holds(client)[301] == "second" and Asked(client, from)[1] == 300, "the receiver first asked from " .. tostring(Asked(client, from)[1]))
	end)

	-- Fails if a row that moved to a new revision in a session that then crashed is lost: the receiver read the session
	-- through 300 with the row's old revision 1 stale, and the next session restores the row at 1.
	it("a row moved from revision 1 to 301 and back by a crash reaches a receiver that read through 300", function()
		local zero, client = Pair(300)
		-- One row a reply, so a reply ends at revision 300.
		rowBytes = 150
		local save = Saved(zero)
		local first = Session("Ann", save)
		Find(first, 1, "moved")
		Offer(first, client, nil, function(message, to)
			return to == client and tonumber(message.text:match("^D %S+ %S+ %d+ (%d+)") or 0) > 300
		end)
		assert(client.db.exchange.received[zero.db.exchange.id] == 300 and Holds(client)[1] == nil,
			"the receiver read through " .. tostring(client.db.exchange.received[zero.db.exchange.id]))
		local second = Session("Ann", save)
		Offer(second, client)
		assert(Holds(client)[1] == true, "the row restored at revision 1 never arrived")
	end)
end)
