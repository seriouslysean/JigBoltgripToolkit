-- Offline specs for sharing between players: the real work file's share, fed the messages a hostile friend, guild
-- or group member could send. AceComm, the client's encoding calls and its timers are stand-ins.
-- busted        (JBT_LIBRARY defaults to JigBoltgripToolkit.lua, JBT_WORK to Work.lua, JBT_SHARE to Share.lua,
--               JBT_LIBSTUB to tests/LibStub.lua)
local LIBRARY = os.getenv("JBT_LIBRARY") or "JigBoltgripToolkit.lua"
local WORK = os.getenv("JBT_WORK") or "Work.lua"
local SHARE = os.getenv("JBT_SHARE") or "Share.lua"
local LIBSTUB = os.getenv("JBT_LIBSTUB") or "tests/LibStub.lua"

-- The client's globals must be the real ones: the library reads them from there, while busted gives each spec
-- function a private environment that would hide them.
local G = getfenv(0)
local function real(fn)
	return function(...) setfenv(fn, G); return fn(...) end
end

describe("sharing", function()
	local busted_it = it
	local function it(name, fn) busted_it(name, real(fn)) end

	-- What a test reads back: messages sent, values the encoder holds, rows the module merged, the setting, the
	-- tester build's saved log, the timers started; and what a test sets: the party's members, a tagged build.
	local sent, store, merged, sending, receiving, saved, timers, members, tagged
	-- The clock, the next frame's calls and timers (each with the time it is due), the prefixes the client took, the one prefix
	-- ending it refuses, and the friends online.
	local heard = {} -- the handler of each prefix, by prefix
	local clock, afters, prefixes, refusing, friendsOnline, surname, made
	local holding -- a test that delivers requests itself
	local probe, data, share, db, toolkit

	-- A fresh client with one share connected, Mallory in the party, and the player's own entries to send: `found` of them, or
	-- the list given, each `{ s = bytes }` standing for a row of that encoded size. With `beta`, the module is a beta from
	-- the start, so its log keeps only a beta's lines.
	local function Connect(found, beta)
		sent, store, merged, sending, receiving, timers, members, tagged = {}, {}, {}, true, true, {}, { Mallory = true, Tester = true }, false
		clock, afters, prefixes, friendsOnline, surname, made = 1000, {}, {}, {}, nil, {}
		holding = false
		LibStub = nil
		dofile(LIBSTUB)
		SlashCmdList = {}
		IsLoggedIn = function() return true end
		-- A frame keeps the events it is registered for; Fire reaches only those.
		CreateFrame = function()
			local frame = { events = {}, shown = true }
			made[#made + 1] = frame
			function frame:SetScript(name, script) self[name] = script end
			function frame:RegisterEvent(event) self.events[event] = true end
			function frame:UnregisterEvent(event) self.events[event] = nil end
			function frame:UnregisterAllEvents() self.events = {} end
			function frame:Show() self.shown = true end
			function frame:Hide() self.shown = false end
			return frame
		end
		date = os.date
		EventRegistry = { RegisterCallback = function() end }
		EventUtil = { ContinueOnPlayerLogin = function() end, ContinueOnAddOnLoaded = function() end }
		C_Timer = { After = function(delay, fn) afters[#afters + 1] = { due = clock + delay, fn = fn } end, NewTimer = function(delay, fn)
			local timer = { delay = delay, due = clock + delay, fn = fn, Cancel = function(timer) timer.cancelled = true end }
			timers[#timers + 1] = timer
			return timer
		end }
		C_AddOns = { GetAddOnMetadata = function() return tagged and "tester" or nil end }
		function wipe(t) for key in pairs(t) do t[key] = nil end return t end
		issecretvalue = function() return false end
		debugprofilestop, GetTime, GetServerTime = function() return 0 end, function() return clock end, function() return 1700000000 end
		UnitName = function() return "Tester" end
		-- Forever's UnitNameUnmodified answers the name and a second part, which its chat joins to the name with a hyphen.
		UnitNameUnmodified = function() return "Tester", surname end
		GetNormalizedRealmName = function() return "Realm" end
		UnitLevel = function() return 31 end
		-- Restrictions as the client documents them (SocialRestrictionsDocumentation.lua, ExpansionDocumentation.lua); one call
		-- is left out, as a client may lack it.
		C_SocialRestrictions = { IsChatDisabled = function() return false end, CanSendChat = function() return true end,
			CanReceiveChat = function() return true end, IsMuted = function() return false end, IsSilenced = function() return false end,
			IsSquelched = function() return true end, IsAgeVerificationRestricted = function() return false end,
			IsAgeVerificationRestrictedMinor = function() return false end }
		-- Blizzard's strings for why chat is unavailable (tests/globalstrings.lua).
		RESTRICT_CHAT_MESSAGE_SUPPRESSED, ERR_PARENTAL_CONTROLS_CHAT_MUTED = "suppressed", "muted"
		OPTION_TOOLTIP_DISABLE_CHAT_AGE_RESTRICTED_MINOR, OPTION_TOOLTIP_DISABLE_CHAT_AGE_RESTRICTED_UNVERIFIED = "minor", "unverified"
		IsTrialAccount, IsVeteranTrialAccount, IsRestrictedAccount = function() return false end, nil, function() return true end
		Ambiguate = function(name) return name end
		UnitInParty = function(name) return members[name] == true end
		UnitInRaid, IsInGuild, IsInGroup, IsInRaid = function() end, function() return false end, function() return false end, function() return false end
		BNGetNumFriends = function() return 0 end
		C_BattleNet = {}
		C_FriendList = { GetNumFriends = function() return #friendsOnline end, ShowFriends = function() end,
			GetFriendInfoByIndex = function(index) return { name = friendsOnline[index], connected = true } end }
		C_ChatInfo = { InChatMessagingLockdown = function() return false end,
			IsAddonMessagePrefixRegistered = function(prefix) return prefixes[prefix] == true end }
		Enum = { CompressionMethod = { Deflate = 1 }, AddOnRestrictionType = { Combat = 0, Chat = 5 },
			AddOnRestrictionState = { Inactive = 0, Activating = 1, Active = 2 } }
		-- The encoder keeps each value and hands back a token, so a test can make a reply decode to any value. Rows with a
		-- size `s` lengthen the token by that many bytes: made up to the shape of a real reply, longer for more rows.
		C_EncodingUtil = {
			SerializeCBOR = function(value)
				store[#store + 1] = value
				local bytes = 0
				for _, row in ipairs(type(value) == "table" and value or {}) do bytes = bytes + (type(row) == "table" and row.s or 0) end
				return ("T%06d"):format(#store) .. (bytes > 0 and (":" .. ("x"):rep(bytes)) or "")
			end,
			DeserializeCBOR = function(token) return store[tonumber(token:match("^T(%d+)"))] end,
			CompressString = function(text) return text end, DecompressString = function(text) return text end,
			EncodeBase64 = function(text) return text end, DecodeBase64 = function(text) return text end,
		}
		local handlers = {}
		local comm = LibStub:NewLibrary("AceComm-3.0", 1)
		function comm:Embed(target)
			target.RegisterComm = function(_, prefix, handler)
				-- AceComm asks the client to take the prefix, which can refuse it.
				if not (refusing and prefix:sub(-#refusing) == refusing) then prefixes[prefix] = true end
				handlers[prefix], heard[prefix] = handler, handler
			end
			target.UnregisterComm = function(_, prefix) handlers[prefix] = nil end
			-- The send's callback is kept, not called: a message stays in the send queue until a test delivers it. A request
			-- leaves at once unless a test holds it, since its wait for an answer starts as it leaves.
			target.SendCommMessage = function(_, prefix, text, channel, name, _, callback, argument)
				sent[#sent + 1] = { prefix = prefix, text = text, channel = channel, target = name,
					delivered = callback and function() callback(argument, #text, #text) end,
					-- AceComm's fourth argument is ChatThrottleLib's didSend.
					failed = function() callback(argument, #text, #text, false) end,
					-- One chunk's callback: the bytes AceComm has sent so far and its didSend.
					chunk = function(bytes, didSend) callback(argument, bytes, #text, didSend) end }
				if not holding and text:find("^[GQV] ") then callback(argument, #text, #text, true) end
			end
		end
		assert(loadstring(assert(io.open(LIBRARY)):read("*a"), "JigBoltgripToolkit"))()
		local ns = {}
		assert(loadstring(assert(io.open(WORK)):read("*a"), "Work"))("Alpha", ns)
		assert(loadstring(assert(io.open(SHARE)):read("*a"), "Share"))("Alpha", ns)
		toolkit = ns.toolkit
		-- A working build's log, which keeps every step; C_CVar takes the settings a working build turns on.
		C_CVar = { GetCVar = function() end, SetTempCVar = function() end }
		local module = { addon = "Alpha", tester = beta or nil }
		saved = {}
		LibStub("JigBoltgripToolkit-2.0"):StartLog(module, saved)
		share = toolkit:NewShare(module, { protocol = 1, kinds = { thing = true },
			wire = function(entry) return { k = "thing", n = entry.n, s = entry.s } end,
			validate = function(row) return row.n ~= 0 end,
			merge = function(rows) for _, row in ipairs(rows) do merged[#merged + 1] = row end return #rows > 0 end,
			sending = function() return sending end, receiving = function() return receiving end })
		share.window = math.huge -- most tests deliver nothing; those of the window set it
		db = {}
		local entries = type(found) == "table" and found or {}
		for index = 1, type(found) == "number" and found or #entries do
			entries[index] = entries[index] or {}
			entries[index].n = index
		end
		share:Load(db, function(add) for _, entry in ipairs(entries) do add(entry) end end)
		share:Connect(true)
		probe, data = handlers[share.prefix], handlers[share.dataPrefix]
	end
	setfenv(Connect, G)

	-- The next frame's refresh, then the hello's hold-off over: the hellos the refresh marked go out.
	local function Refreshed()
		share:Refresh()
		share:SendHellos()
	end

	-- Time passes: each next-frame call and timer runs once its time is due, in the order due.
	local function RunDue()
		local ran = true
		while ran do
			ran = false
			for _, list in ipairs({ afters, timers }) do
				for _, item in ipairs(list) do
					if not (item.cancelled or item.ran) and item.due <= clock then
						item.ran, ran = true, true
						item.fn()
					end
				end
			end
			-- Then the shown frames' OnUpdate, where the kit runs a module's delayed work.
			for _, frame in ipairs(made) do
				if frame.shown and frame.OnUpdate then
					ran = true
					frame:OnUpdate(0)
				end
			end
		end
	end
	local function Advance(seconds)
		local target = clock + seconds
		RunDue()
		while clock < target do
			clock = math.min(target, clock + 0.5)
			RunDue()
		end
	end
	-- The client delivers an event to a frame only if it is registered for it.
	local function Fire(event, ...)
		if share.frame.events[event] then share.frame:OnEvent(event, ...) end
	end

	-- Mallory's reply to the player's request: `value` is what its payload decodes to.
	local function Reply(id, after, through, value, sender)
		store[#store + 1] = value
		data(nil, ("D %s PeerGeneration01 %d %d T%d"):format(id, after, through, #store), "WHISPER", sender or "Mallory")
	end
	-- The saved log's lines for one share event, each as its key=value text.
	local function Logged(event)
		local found = {}
		for _, line in ipairs(saved.devLog) do
			local facts = line:match("^%S+ share " .. event .. " (.*)$")
			if facts then found[#found + 1] = " " .. facts end
		end
		return found
	end
	local function Field(facts, key) return facts and facts:match(" " .. key .. "=(%S+)") end

	local function Rows(count)
		local rows = {}
		for index = 1, count do rows[index] = { k = "thing", n = index } end
		return rows
	end

	-- The requests for one collection from one revision that were sent.
	local function Asks(id, after)
		local count = 0
		for _, message in ipairs(sent) do
			if message.prefix == share.dataPrefix and message.text == ("G %s PeerGeneration01 %d"):format(id, after) then count = count + 1 end
		end
		return count
	end

	-- Fails if the log cannot say why a reply was unreadable, or if one raises in the listener or moves the cursor: a
	-- friend's two-chunk reply was unreadable and its revisions were never asked for again.
	it("an unreadable reply logs the step that failed, keeps the cursor and is asked for again", function()
		local cases = {
			{ "too_big", payload = ("A"):rep(6001) },
			{ "base64", setup = function() C_EncodingUtil.DecodeBase64 = function() return nil end end },
			{ "inflate", setup = function() C_EncodingUtil.DecompressString = function() error("corrupt stream") end end },
			{ "cbor", payload = "X" },
			{ "not_table", value = 5 },
			{ "not_table", value = true },
		}
		for _, case in ipairs(cases) do
			Connect()
			if case.setup then case.setup() end
			probe(nil, "O 1700000000-1 PeerGeneration01 10", "PARTY", "Mallory")
			if case.value ~= nil then
				Reply("1700000000-1", 0, 10, case.value)
			else
				data(nil, "D 1700000000-1 PeerGeneration01 0 10 " .. (case.payload or "X"), "WHISPER", "Mallory")
			end
			local line = Logged("received")[1]
			assert(Field(line, "result") == "unreadable" and Field(line, "step") == case[1],
				case[1] .. " was logged as result=" .. tostring(Field(line, "result")) .. " step=" .. tostring(Field(line, "step")))
			assert(db.exchange.received["1700000000-1"] == nil, case[1] .. " moved the cursor")
			assert(Asks("1700000000-1", 0) == 2, case[1] .. " was not asked for again")
		end
	end)

	-- Fails if a tester build keeps no line for a reply that does not decode (its only line was the routine "received"), or
	-- counts a second one as it counts unasked group data: each reply to this player's own request is written.
	for _, release in ipairs({ false, true }) do
		it(("a %s logs each unreadable reply as a rejected batch with its step"):format(release and "release" or "beta"), function()
			Connect()
			share.module.tester, share.module.release = true, release or nil
			probe(nil, "O 1700000000-1 PeerGeneration01 10", "PARTY", "Mallory")
			for _ = 1, 2 do data(nil, "D 1700000000-1 PeerGeneration01 0 10 X", "WHISPER", "Mallory") end
			local lines = Logged("batch rejected")
			assert(#lines == 2 and Field(lines[2], "reason") == "unreadable" and Field(lines[2], "step") == "cbor"
				and #Logged("received") == 0, #lines .. " lines; the unreadable reply was logged as " .. tostring(lines[1]))
		end)
	end

	-- Fails if an unreadable reply is asked for without end, or if giving up moves the cursor so the next probe skips it.
	it("an unreadable reply is given up after its tries, and the next probe asks from the same place", function()
		Connect()
		probe(nil, "O 1700000000-1 PeerGeneration01 10", "PARTY", "Mallory")
		for _ = 1, 3 do Reply("1700000000-1", 0, 10, 5) end
		assert(Asks("1700000000-1", 0) == 3 and share.active == nil and #Logged("gave up") == 1,
			"three unreadable replies made " .. Asks("1700000000-1", 0) .. " asks and " .. #Logged("gave up") .. " gave up lines")
		assert(db.exchange.received["1700000000-1"] == nil, "giving up moved the cursor")
		probe(nil, "O 1700000000-1 PeerGeneration01 10", "PARTY", "Mallory")
		assert(Asks("1700000000-1", 0) == 4, "the next probe did not ask from revision 0")
		Reply("1700000000-1", 0, 10, Rows(3))
		assert(db.exchange.received["1700000000-1"] == 10 and #merged == 3, "the reply asked for again was not merged")
	end)

	-- Fails if cursors that skipped a never-read reply are kept, or if every load empties them and asks every peer again.
	it("a save's peer cursors are emptied once, and not again", function()
		Connect()
		local old = { exchange = { id = "1700000000-9", revision = 0, received = { ["1700000000-1"] = 54 } } }
		share:Load(old, function() end)
		assert(next(old.exchange.received) == nil, "a cursor saved before the reset was kept")
		old.exchange.received["1700000000-1"] = 54
		share:Load(old, function() end)
		assert(old.exchange.received["1700000000-1"] == 54, "a cursor was emptied on a second load")
	end)

	-- The three 32-bit words a generation's base64url text holds.
	local function Words(generation)
		local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
		local bytes = {}
		for index = 1, #generation, 4 do
			local group = 0
			for offset = 0, 3 do group = group * 64 + alphabet:find(generation:sub(index + offset, index + offset), 1, true) - 1 end
			bytes[#bytes + 1], bytes[#bytes + 2], bytes[#bytes + 3] = math.floor(group / 65536), math.floor(group / 256) % 256, group % 256
		end
		local words = {}
		for index = 1, #bytes, 4 do
			words[#words + 1] = ((bytes[index] * 256 + bytes[index + 1]) * 256 + bytes[index + 2]) * 256 + bytes[index + 3]
		end
		return words
	end

	-- Fails if a generation loses a word's low bits, as three words packed into one Lua number would, or is not 16
	-- characters of unpadded base64url.
	it("a session's generation holds the server time and two random draws, each whole, in 16 base64url characters", function()
		local random, draws = math.random, { 2147483647, 1 }
		math.random = function() return table.remove(draws, 1) or 1 end
		local ok, problem = pcall(Connect)
		math.random = random
		assert(ok, problem)
		local generation = db.exchange.generation
		assert(type(generation) == "string" and #generation == 16 and generation:match("^[%w%-_]+$"), "the generation is " .. tostring(generation))
		local words = Words(generation)
		assert(#words == 3 and words[1] == 1700000000 and words[2] == 2147483647 and words[3] == 1,
			"the generation holds " .. table.concat(words, " "))
	end)

	-- Fails if a relaunch forgets the generation peers read under, so each receiver pulls everything again, or if a
	-- session no peer heard grows the save, or a second load in one session adds its own generation.
	it("a saved generation enters the ledger with its tip only when peers heard it, and only once", function()
		for _, case in ipairs({ { "heard", true, 1 }, { "not heard", nil, 0 } }) do
			Connect()
			local save = { exchange = { id = "1700000000-1", revision = 30, received = {}, reread = 1,
				generation = "OlderGeneration1", exposed = case[2] } }
			share:Load(save, function() end)
			local exchange = save.exchange
			local ledger = exchange.ledger or {}
			assert(#ledger == case[3] and (case[3] == 0 or (ledger[1][1] == "OlderGeneration1" and ledger[1][2] == 30)),
				case[1] .. ": the ledger holds " .. #ledger .. " entries")
			assert(exchange.generation ~= "OlderGeneration1" and exchange.exposed == nil, case[1] .. ": the old generation was kept as the session's")
			exchange.exposed = true
			share:Load(save, function() end)
			assert(#(exchange.ledger or {}) == case[3] and exchange.exposed, case[1] .. ": a second load in the session changed the ledger")
		end
	end)

	-- Mallory's validation request to this player: her cursor `cursor`, saved under `generation`. Returns the answer sent, once
	-- it has gone.
	local function Validate(generation, cursor, from)
		local exchange, before = share.exchange, #sent
		data(nil, ("V %s %s %s %d"):format(exchange.id, exchange.generation, generation, cursor), "WHISPER", from or "Mallory")
		if #sent == before then return nil end
		sent[#sent].delivered()
		return sent[#sent].text
	end

	-- Fails if the ledger grows by one entry a session without end, or evicts the newest, or still vouches for a
	-- cursor under an evicted generation.
	it("the ledger keeps the newest 4096 generations, and a cursor under an evicted one starts again from 0", function()
		Connect()
		local save = { exchange = { id = "1700000000-1", revision = 0, received = {}, reread = 1 } }
		for index = 1, 4097 do
			save.exchange.generation, save.exchange.exposed, save.exchange.revision = ("G%015d"):format(index), true, index
			share:Load(save, function() end)
		end
		local ledger = save.exchange.ledger
		assert(#ledger == 4096 and ledger[1][1] == ("G%015d"):format(2) and ledger[4096][1] == ("G%015d"):format(4097),
			"the ledger holds " .. #ledger .. " entries, from " .. ledger[1][1])
		local prefix = ("R %s %s "):format(save.exchange.id, save.exchange.generation)
		assert(Validate(("G%015d"):format(1), 1) == prefix .. "0", "a cursor under the evicted generation was kept")
		assert(Validate(("G%015d"):format(2), 2) == prefix .. "2", "a cursor under the oldest generation kept was refused")
	end)

	-- Fails if a cursor is vouched for past the tip its generation saved: the revisions after it were numbered in a
	-- session that crashed, and the next session gives them to other rows.
	it("a validation request is accepted only under a generation in the ledger, at or below the tip it saved", function()
		for _, case in ipairs({
			{ "below the tip", "OlderGeneration1", 280, 280 },
			{ "at the tip", "OlderGeneration1", 300, 300 },
			{ "past the tip", "OlderGeneration1", 301, 0 },
			{ "unknown generation", "CrashedSession01", 50, 0 },
		}) do
			Connect(3)
			local save = { exchange = { id = "1700000000-1", revision = 300, received = {}, reread = 1,
				generation = "OlderGeneration1", exposed = true } }
			share:Load(save, function() end)
			local answer = Validate(case[2], case[3])
			assert(answer == ("R %s %s %d"):format(save.exchange.id, save.exchange.generation, case[4]),
				case[1] .. ": the answer was " .. tostring(answer))
		end
	end)

	-- Fails if a trusted peer can fill a tester build's log by repeating a validation request (each answer frees the next) or by
	-- changing generation while asked (each change a new validation and a dropped request), or if the reset that makes a
	-- receiver ask again from 0 leaves no line: each sender's first reset is written, confirmations and later resets are
	-- counted. A working build writes every one.
	for _, build in ipairs({ "beta", "release", "working build" }) do
		it(("a %s writes each peer's first reset validation, on both sides, and counts the rest"):format(build), function()
			local tester = build ~= "working build"
			Connect(3, tester)
			share.module.release = build == "release" or nil
			members.Bob = true
			share:Load({ exchange = { id = "1700000000-1", revision = 300, received = {}, reread = 1, generation = "OlderGeneration1",
				exposed = true } }, function() end)
			for _ = 1, 2 do Validate("OlderGeneration1", 280) end
			for _ = 1, 3 do Validate("CrashedSession01", 50) end
			Validate("CrashedSession01", 50, "Bob")
			-- This player's own cursor for Mallory's collection, saved under a generation she no longer runs: each new one she
			-- offers is validated, and she answers from 0.
			local exchange = share.exchange
			exchange.received["1700000000-5"] = 280
			exchange.receivedGeneration = exchange.receivedGeneration or {}
			exchange.receivedGeneration["1700000000-5"] = "OlderGeneration1"
			for index = 1, 3 do
				local generation = ("PeerGeneration0%d"):format(index)
				probe(nil, ("O 1700000000-5 %s 300"):format(generation), "PARTY", "Mallory")
				data(nil, ("R 1700000000-5 %s 0"):format(generation), "WHISPER", "Mallory")
			end
			share.frame:OnEvent("PLAYER_LOGOUT")
			local answered = {}
			for _, facts in ipairs(Logged("validation")) do if not facts:find("^ ignored ") then answered[#answered + 1] = facts end end
			local session, validated, dropped = Logged("session")[1], Logged("validated"), Logged("request dropped")
			if not tester then
				assert(#answered == 6 and #validated == 3 and #dropped == 2 and Field(session, "validations_counted") == "-",
					("a working build wrote %d, %d and %d lines"):format(#answered, #validated, #dropped))
				return
			end
			assert(#answered == 2 and Field(answered[1], "accepted") == "0" and Field(answered[2], "accepted") == "0",
				#answered .. " validation lines: " .. table.concat(answered, " |"))
			assert(#validated == 1 and Field(validated[1], "from") == "0" and #dropped == 1 and Field(dropped[1], "reason") == "new_generation",
				#validated .. " validated and " .. #dropped .. " request dropped lines")
			assert(Field(session, "validations_counted") == "kept:2,reset:2" and Field(session, "validated_counted") == "reset:2"
				and Field(session, "request_dropped") == "new_generation:2", "the session line: " .. tostring(session))
		end)
	end

	-- Fails if a line a tester build now writes (a refusal's first, a reset on either side, a request dropped for a new
	-- generation, a refused passive batch) carries a peer's name instead of its label (decision 0101).
	for _, release in ipairs({ false, true }) do
		it(("a %s's new share lines name no peer"):format(release and "release" or "beta"), function()
			Connect(3, true)
			share.module.release = release or nil
			members.Bob = true
			data(nil, ("G 1700000000-7 %s 0"):format(db.exchange.generation), "WHISPER", "Mallory")
			Validate("CrashedSession01", 50)
			Validate("CrashedSession01", 50, "Bob")
			share.exchange.received["1700000000-5"] = 280
			share.exchange.receivedGeneration = share.exchange.receivedGeneration or {}
			share.exchange.receivedGeneration["1700000000-5"] = "OlderGeneration1"
			for index = 1, 2 do
				local generation = ("PeerGeneration0%d"):format(index)
				probe(nil, ("O 1700000000-5 %s 300"):format(generation), "PARTY", "Mallory")
				data(nil, ("R 1700000000-5 %s 0"):format(generation), "WHISPER", "Mallory")
			end
			for _, message in ipairs({ "\001" .. ("x"):rep(254), "\003" .. ("x"):rep(54) }) do
				share.frame:OnEvent("CHAT_MSG_ADDON", share.dataPrefix, message, "WHISPER", "Mallory")
			end
			data(nil, "D 1700000000-5 PeerGeneration02 0 300 X", "WHISPER", "Mallory")
			share.frame:OnEvent("PLAYER_LOGOUT")
			local text = table.concat(saved.devLog, "\n")
			for _, event in ipairs({ "request ignored", "validation", "validated", "request dropped", "batch rejected" }) do
				assert(#Logged(event) > 0, "no " .. event .. " line to check")
			end
			assert(not text:find("Mallory", 1, true) and not text:find("Bob", 1, true), "a line names a peer:\n" .. text)
		end)
	end

	-- Fails if the save can name a generation peers never heard, which costs a ledger entry, or a generation peers did
	-- hear is not flagged before its first message is queued, so a crash right after loses it from the ledger.
	it("a generation is flagged heard before the first message that carries it is queued, and only then", function()
		for _, case in ipairs({
			{ "a hello while sharing", function() IsInGroup = function() return true end Refreshed() end, true },
			{ "a hello with sharing off", function() sending = false IsInGroup = function() return true end Refreshed() end, nil },
			{ "a reply", function() data(nil, ("G %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory") end, true },
		}) do
			Connect(3)
			local queue, flagged = share.comm.SendCommMessage, {}
			share.comm.SendCommMessage = function(...)
				flagged[#flagged + 1] = db.exchange.exposed or false
				return queue(...)
			end
			assert(db.exchange.exposed == nil, case[1] .. ": flagged before anything was sent")
			case[2]()
			assert(flagged[1] == (case[3] or false) and db.exchange.exposed == case[3],
				case[1] .. ": flagged " .. tostring(db.exchange.exposed) .. ", and " .. tostring(flagged[1]) .. " as the first message was queued")
		end
	end)

	-- Fails if one sender can queue a reply per request: each is a full encode and up to 4000 bytes waiting in the
	-- send queue, so 500 requests queued 500 replies.
	it("a sender gets one reply at a time", function()
		Connect(300)
		local before = #sent
		for request = 1, 500 do data(nil, ("G %s %s %d"):format(db.exchange.id, db.exchange.generation, request % 299), "WHISPER", "Mallory") end
		assert(#sent - before == 1, "500 requests queued " .. (#sent - before) .. " replies")
		sent[#sent].delivered()
		data(nil, ("G %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		assert(#sent - before == 2, "the next request is answered once the reply has gone out")
		-- A reply still queued at the timeout: the request after it is answered, and the old reply's last chunk
		-- must not free the sender while the new reply waits.
		local old = sent[#sent]
		GetTime = function() return 1031 end
		data(nil, ("G %s %s 1"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		old.delivered()
		data(nil, ("G %s %s 2"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		assert(#sent - before == 3, "a late reply freed its sender: " .. (#sent - before - 2) .. " replies queued after the timeout")
	end)

	-- Fails if a peer can stretch one request without end: it offered the highest revision there is, then moved one
	-- revision per reply of 64 rows, and after 200 replies the request was still running.
	it("a reply with more rows than the revisions it covers is refused", function()
		Connect()
		probe(nil, "O 1700000000-2 PeerGeneration01 4294967295", "PARTY", "Mallory")
		Reply("1700000000-2", 0, 1, Rows(64))
		assert(#merged == 0 and share.active == nil, "64 rows for one revision merged " .. #merged .. " rows")
		assert(db.exchange.received["1700000000-2"] == 1, "a refused batch was not moved past")
	end)

	-- Fails if the peer's own claim of how much it has is what ends a request. The cap ends a turn, not the sync: a sender
	-- that keeps answering is asked on, as one that offered after each cap always was.
	it("a request ends after a fixed number of replies, and its sender waits a turn", function()
		Connect()
		probe(nil, "O 1700000000-3 PeerGeneration01 4294967295", "PARTY", "Mallory")
		local first = share.active
		for _ = 1, 64 do Reply("1700000000-3", share.active.after, share.active.after + 64, Rows(64)) end
		assert(first.replies == 64 and share.active ~= first, "the request went on past " .. first.replies .. " replies")
		assert(share.active and share.active.sender == "Mallory" and (share.active.replies or 0) == 0, "its sender was not asked again in a new request")
	end)

	-- Fails if a sync waits at the cap for an offer that never comes: two players in one group for an hour, nothing found
	-- and no one joining, sent no offer, and the sync sat idle until a reload.
	it("a sync goes on past the cap with no offer heard, up to the sender's tip", function()
		Connect()
		probe(nil, "O 1700000000-7 PeerGeneration01 200", "PARTY", "Mallory")
		local replies = 0
		while share.active and replies < 400 do
			Reply("1700000000-7", share.active.after, share.active.after + 1, Rows(1))
			replies = replies + 1
		end
		assert(replies == 200 and db.exchange.received["1700000000-7"] == 200,
			"the sync stopped at revision " .. tostring(db.exchange.received["1700000000-7"]) .. " after " .. replies .. " replies")
	end)

	-- Fails if a sync stops at the cap when the sender's offer came during the request and not after it: a receiver
	-- that reloaded 30 batches into the sender's count heard each offer 34 batches into its own request, was capped at
	-- 64, and asked nothing more that session (Recipe Vacuum, Mac, 2026-12-11).
	it("a request capped after its sender offered during it is followed by another", function()
		Connect()
		probe(nil, "O 1700000000-4 PeerGeneration01 4294967295", "PARTY", "Mallory")
		for reply = 1, 64 do
			if reply == 34 then probe(nil, "O 1700000000-4 PeerGeneration01 4294967295", "WHISPER", "Mallory") end
			Reply("1700000000-4", share.active.after, share.active.after + 64, Rows(64))
		end
		assert(share.active and share.active.after == 64 * 64 and (share.active.replies or 0) == 0,
			"the sync stopped at the cap, though the sender had offered")
	end)

	-- Fails if a capped sender is asked again ahead of a player already waiting: two long syncs would keep a third out.
	it("a peer waiting when a request is capped is asked before the capped sender", function()
		Connect()
		members.Bob = true
		probe(nil, "O 1700000000-5 PeerGeneration01 4294967295", "PARTY", "Mallory")
		probe(nil, "O 1700000000-6 PeerGeneration02 9", "PARTY", "Bob")
		for reply = 1, 64 do
			if reply == 34 then probe(nil, "O 1700000000-5 PeerGeneration01 4294967295", "WHISPER", "Mallory") end
			Reply("1700000000-5", share.active.after, share.active.after + 64, Rows(64))
		end
		assert(share.active and share.active.sender == "Bob", "the capped sender was asked again first")
		assert(share.waiting.Mallory ~= nil, "the capped sender does not wait its turn")
	end)

	-- Fails if waiting players are asked in any order but the one they queued in: with two long syncs each queued again
	-- at its cap, a third player was never asked.
	it("three senders with more than a request holds are asked in turn", function()
		Connect()
		members.Bob, members.Carol = true, true
		local ids = { Mallory = "1700000000-8", Bob = "1700000000-9", Carol = "1700000001-0" }
		for _, name in ipairs({ "Mallory", "Bob", "Carol" }) do
			probe(nil, ("O %s PeerGeneration01 4294967295"):format(ids[name]), "PARTY", name)
		end
		local turns = {}
		for _ = 1, 6 do
			local name = share.active.sender
			turns[#turns + 1] = name
			for _ = 1, 64 do Reply(ids[name], share.active.after, share.active.after + 64, Rows(64), name) end
		end
		assert(table.concat(turns, " ") == "Mallory Bob Carol Mallory Bob Carol", "the turns went " .. table.concat(turns, " "))
	end)

	-- Fails if a save holding one revision twice keeps it, or is renumbered on every load: peers would start again
	-- from 0 at each login.
	it("entries sharing a revision are numbered again once, under a new collection ID", function()
		Connect()
		local entries = {}
		for index = 1, 6 do entries[index] = { n = index, rev = math.ceil(index / 2) } end
		local save = { exchange = { id = "1700000000-1", revision = 3, received = {}, reread = 1 } }
		local function Load() share:Load(save, function(add) for _, entry in ipairs(entries) do add(entry) end end) end
		Load()
		local revisions = {}
		for _, entry in ipairs(entries) do
			assert(not revisions[entry.rev], "revision " .. entry.rev .. " is held twice")
			revisions[entry.rev] = true
		end
		local id = save.exchange.id
		assert(id ~= "1700000000-1" and save.exchange.revision == 6, "renumbered under " .. id .. " to " .. save.exchange.revision)
		Load()
		assert(save.exchange.id == id and save.exchange.revision == 6, "a second load renumbered again")
	end)

	-- Fails if a player who turned "Share My Finds" off still sends the account's collection ID, which tells a guild
	-- or group which characters are one player. Their own probe, echoed by the channel, must still get no answer.
	it("a player who does not share sends no collection ID", function()
		Connect(3)
		sending = false
		local offer = share:Offer("H")
		assert(offer == "H 0-0 AAAAAAAAAAAAAAAA 0", "sharing off sent " .. offer)
		local before = #sent
		probe(nil, offer, "PARTY", "Tester")
		assert(share.replyTimers.PARTY == nil and #sent == before, "its own probe was answered")
	end)

	-- Fails if every refused request logs one lumped reason: the player's log cannot say whether sharing was off or
	-- the peer was already up to date. Fails too if a request under another generation is answered: its revisions may
	-- name other rows.
	it("a refused request logs which of the five causes refused it", function()
		for _, case in ipairs({
			{ "sending_off", function(id) sending = false return ("G %s %s 0"):format(id, db.exchange.generation) end },
			{ "malformed", function(id) return ("G %s %s 0 extra"):format(id, db.exchange.generation) end },
			{ "other_collection", function() return "G 1700000000-9 PeerGeneration01 0" end },
			{ "other_generation", function(id) return ("G %s PeerGeneration01 0"):format(id) end },
			{ "nothing_newer", function(id) return ("G %s %s 3"):format(id, db.exchange.generation) end },
		}) do
			Connect(3)
			data(nil, case[2](db.exchange.id), "WHISPER", "Mallory")
			local lines = Logged("request ignored")
			assert(Field(lines[#lines], "reason") == case[1], case[1] .. " logged " .. tostring(Field(lines[#lines], "reason")))
		end
	end)

	-- Fails if a send the client refused leaves no line: the sender's log showed the reply as sent and the
	-- receiver's showed no answer. Fails too if the line cannot say which chunk of a split reply was not sent.
	it("a chunk not sent writes one line with its index, and the message's line says not all were sent", function()
		Connect(3)
		data(nil, ("G %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		sent[#sent].failed()
		sent[#sent].failed()
		local lines = Logged("send failed")
		assert(#lines == 1 and Field(lines[1], "kind") == "D" and Field(lines[1], "channel") == "WHISPER"
			and Field(lines[1], "chunk") == "1", #lines .. " send failed lines for one message")
		local finished = Logged("data sent")
		for _, line in ipairs(finished) do assert(Field(line, "all_sent") == "false", "a failed reply was logged as sent") end
		assert(#finished > 0, "a failed reply wrote no line when it finished")
		-- A reply of one row too large for one message goes in three chunks; the second is not sent.
		Connect({ { s = 10 }, { s = 600 } })
		data(nil, ("G %s %s 1"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		local reply = sent[#sent]
		reply.chunk(254, true)
		reply.chunk(508, false)
		reply.chunk(#reply.text, true)
		lines, finished = Logged("send failed"), Logged("data sent")
		assert(#lines == 1 and Field(lines[1], "chunk") == "2" and Field(lines[1], "chunks") == "3",
			"the chunk not sent was logged as " .. tostring(lines[1]))
		assert(#finished == 1 and Field(finished[1], "chunks") == "3" and Field(finished[1], "all_sent") == "false",
			"the reply's line was " .. tostring(finished[1]))
	end)

	-- Sends every request a peer would make, from `after` to the tip, each reply leaving before the next request; returns
	-- the replies' texts and the rows each held.
	local function Sync(after)
		local replies, rows = {}, {}
		while after < db.exchange.revision and #replies < 1000 do
			data(nil, ("G %s %s %d"):format(db.exchange.id, db.exchange.generation, after), "WHISPER", "Mallory")
			local reply = sent[#sent]
			reply.delivered()
			replies[#replies + 1], rows[#rows + 1] = reply.text, store[tonumber(reply.text:match(" T(%d+)"))]
			after = tonumber(reply.text:match("^D %S+ %S+ %d+ (%d+)"))
		end
		return replies, rows
	end

	-- Fails if a reply is more than one message: AceComm glues the chunks around a lost one into a shorter message, and
	-- one reply in seven of five or six chunks arrived unreadable. Fails too if a reply holds fewer rows than fit:
	-- halving from 64 rows gave 4 where 7 fit, nearly doubling a first sync's replies.
	it("a reply is one message holding as many rows as fit, for every mix of row sizes", function()
		for _, case in ipairs({
			{ "small rows", { 3 } },
			{ "large rows", { 100 } },
			{ "middling rows", { 7 } },
			{ "mixed rows", { 5, 120, 40, 2, 90 } },
		}) do
			local found = {}
			for index = 1, 200 do found[index] = { s = case[2][index % #case[2] + 1] } end
			Connect(found)
			local replies, rows = Sync(0)
			local held = 0
			for index, text in ipairs(replies) do
				held = held + #rows[index]
				assert(#text <= 255, case[1] .. ": reply " .. index .. " is " .. #text .. " bytes")
				local nextRow = found[held + 1]
				-- One more row would not fit; the header may grow by a digit with it.
				assert(not nextRow or #rows[index] == 64 or #text + nextRow.s + 1 > 255,
					case[1] .. ": reply " .. index .. " holds " .. #rows[index] .. " rows, and the next would fit")
			end
			assert(held == 200, case[1] .. ": the replies held " .. held .. " of 200 rows")
		end
	end)

	-- Fails if a reply's header leaves its rows less room than counted: the generation takes 17 bytes of each reply, so at
	-- the largest collection ID a session makes (10 digits, a dash, 10 digits) and the largest revisions the rows get 192.
	-- At the 32 characters a header may name, the rows get 181 and every other message stays one message: the offer, the
	-- validation answer and a request 62 bytes, a validation request 79.
	it("at the largest headers a reply's rows get 192 bytes of the one message, or 181 at the longest ID accepted", function()
		local top, longest = 4294967295, "1234567890123456-123456789012345"
		-- The stand-in encodes a row of size s as 8 + s bytes.
		for _, case in ipairs({
			{ 184, 255, 0, "4294967295-1000000000" }, { 185, 256, 1, "4294967295-1000000000" },
			{ 173, 255, 0, longest }, { 174, 256, 1, longest },
		}) do
			Connect()
			db = { exchange = { id = case[4], revision = top, received = {}, reread = 1 } }
			share:Load(db, function(add) add({ n = 1, s = case[1], rev = top }) end)
			data(nil, ("G %s %s %d"):format(db.exchange.id, db.exchange.generation, top - 1), "WHISPER", "Mallory")
			local reply = sent[#sent].text
			assert(#reply == case[2] and #Logged("reply split") == case[3],
				"a row of " .. case[1] .. " bytes made a reply of " .. #reply .. " bytes and " .. #Logged("reply split") .. " split lines")
		end
		Connect()
		local theirs = "6543210987654321-543210987654321"
		db = { exchange = { id = longest, revision = top, received = { [theirs] = top - 1 }, receivedGeneration = { [theirs] = "OlderGeneration1" },
			reread = 1, generation = "OlderGeneration1", exposed = true } }
		share:Load(db, function() end)
		local answer = Validate("OlderGeneration1", top - 1)
		probe(nil, ("O %s PeerGeneration01 %d"):format(theirs, top), "PARTY", "Mallory")
		local request = sent[#sent].text
		data(nil, ("R %s PeerGeneration01 %d"):format(theirs, top - 1), "WHISPER", "Mallory")
		local sizes = { #share:Offer("O"), #answer, #request, #sent[#sent].text }
		assert(sizes[1] == 62 and sizes[2] == 62 and sizes[3] == 79 and sizes[4] == 62,
			"offer, answer, validation request and request were " .. table.concat(sizes, ", ") .. " bytes")
	end)

	-- Fails if a row too large for one message stops a sync, as a reply that never fits would.
	it("a row too large for one message is sent alone, split, and the log says so", function()
		local found = {}
		for index = 1, 20 do found[index] = { s = index == 7 and 400 or 10 } end
		Connect(found)
		local replies, rows = Sync(0)
		local split, held = Logged("reply split"), 0
		for index, text in ipairs(replies) do
			held = held + #rows[index]
			assert(#text <= 255 or (#rows[index] == 1 and rows[index][1].n == 7), "reply " .. index .. " is " .. #text .. " bytes")
		end
		assert(held == 20 and #split == 1 and Field(split[1], "to") == "7" and Field(split[1], "chunks") == "2",
			"the large row's reply was logged as " .. tostring(split[1]) .. ", and " .. held .. " of 20 rows were sent")
	end)

	-- Fails if the receiver's log cannot say how many chunks of a split reply came: one reply arrived as 308 bytes,
	-- a first and a last chunk with the middle lost, and the log showed only that it was unreadable. A working build writes
	-- both lines: they are the other side of the sender's data sent chunks=.
	it("the data prefix's chunks: each split message and each one AceComm drops writes its line", function()
		local first, middle, last = "\001" .. ("x"):rep(254), "\002" .. ("x"):rep(254), "\003" .. ("x"):rep(54)
		for _, case in ipairs({
			{ { first, last }, "chunks heard", nil, "2", "308", 1 },
			{ { middle, last }, "chunks dropped", "no_first", "2", "308", 1 },
			{ { first, first, middle, last }, "chunks dropped", "first_again", "1", "254", 2 },
		}) do
			Connect()
			probe(nil, "O 1700000000-1 PeerGeneration01 10", "PARTY", "Mallory")
			for _, message in ipairs(case[1]) do share.frame:OnEvent("CHAT_MSG_ADDON", share.dataPrefix, message, "WHISPER", "Mallory") end
			share.frame:OnEvent("CHAT_MSG_ADDON", share.dataPrefix, "D 1700000000-1 PeerGeneration01 0 10 T1", "WHISPER", "Mallory")
			local line = Logged(case[2])[1]
			assert(line and Field(line, "reason") == case[3] and Field(line, "chunks_seen") == case[4] and Field(line, "bytes") == case[5],
				case[2] .. " " .. tostring(case[3]) .. " was logged as " .. tostring(line))
			assert(#Logged("chunks heard") + #Logged("chunks dropped") == case[6],
				"a single-chunk message or a finished one wrote a chunks line")
		end
	end)

	-- Fails if a tester build reads chunks: any trusted player's split messages, a guild sync's included, would give a line
	-- each.
	it("a tester build writes no chunks line", function()
		local first, middle, last = "\001" .. ("x"):rep(254), "\002" .. ("x"):rep(254), "\003" .. ("x"):rep(54)
		Connect(nil, true)
		probe(nil, "O 1700000000-1 PeerGeneration01 10", "PARTY", "Mallory")
		for _, message in ipairs({ middle, last, first, first }) do
			share.frame:OnEvent("CHAT_MSG_ADDON", share.dataPrefix, message, "WHISPER", "Mallory")
		end
		assert(#Logged("chunks heard") + #Logged("chunks dropped") == 0 and next(share.chunks) == nil, "a tester build read chunks")
	end)

	-- Fails if a zone held at logout is written by the share's session line when the share's frame hears logout before the
	-- log's own frame: the zone would land after the session it belongs to.
	it("a zone held at logout is dropped before the share's session line", function()
		Connect(nil, true)
		LibStub("JigBoltgripToolkit-2.0"):LogContext(share.module, "zone map=1431", true)
		share.frame:OnEvent("PLAYER_LOGOUT")
		local text = table.concat(saved.devLog, " | ")
		assert(#Logged("session") == 1 and not text:find("zone map=1431", 1, true), "the log: " .. text)
	end)

	-- Fails if the logout line's counts drift from what the exchange did, which the two players' files are read by.
	it("the session line counts what the exchange did", function()
		Connect(3)
		probe(nil, "O 1700000000-4 PeerGeneration01 3", "PARTY", "Mallory")
		local rows = Rows(3)
		rows[2].n = 0
		Reply("1700000000-4", 0, 3, rows)
		data(nil, ("G %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		share.frame:OnEvent("PLAYER_LOGOUT")
		local line = Logged("session")[1]
		for key, value in pairs({ offers_heard = "1", batches_received = "1", rows_received = "3", rows_rejected = "1",
			batches_changed = "1", requests_answered = "1", peers = "1" }) do
			assert(Field(line, key) == value, key .. " is " .. tostring(Field(line, key)) .. ", not " .. value)
		end
	end)

	-- Fails if the session line cannot tell a silent party from one whose messages were refused, or lets guild traffic stand
	-- for the party's: a hello heard in the guild must not count on the party. Fails if the arrivals do not come through the
	-- frame's registration, or are counted with the log off.
	it("the session line counts arrivals by channel through the registered event, own echoes apart, and the sends the client refused", function()
		Connect()
		assert(share.frame.events.CHAT_MSG_ADDON, "the working build does not listen for addon messages")
		Fire("CHAT_MSG_ADDON", share.prefix, "not a header", "PARTY", "Mallory")
		Fire("CHAT_MSG_ADDON", share.prefix, "O 1700000000-1 PeerGeneration01 3", "GUILD", "Mallory")
		probe(nil, "O 1700000000-1 PeerGeneration01 3", "GUILD", "Mallory")
		Fire("CHAT_MSG_ADDON", share.dataPrefix, "not a header", "WHISPER", "Mallory")
		Fire("CHAT_MSG_ADDON", share.dataPrefix, "not a header", "WHISPER", "Mallory")
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Tester")
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "GUILD", "Tester")
		Fire("CHAT_MSG_ADDON", "SomeoneElse", "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Mallory")
		share:Send("H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY")
		sent[#sent].failed()
		Fire("PLAYER_LOGOUT")
		local line = Logged("session")[1]
		for key, value in pairs({ probe_party = "1", probe_guild = "1", probe_raid = "0", probe_instance = "0", probe_whisper = "0",
			own_party = "1", own_guild = "1", own_raid = "0", own_instance = "0", data_arrived = "2", sends_refused = "1",
			hellos_heard = "0", offers_heard = "1" }) do
			assert(Field(line, key) == value, key .. " is " .. tostring(Field(line, key)) .. ", not " .. value)
		end
	end)

	-- Fails if a tester build keeps the share's routine lines (one sync filled its 4,000 lines), drops a request or a failed
	-- send, writes a line for each ignored message any sender can cause, or keeps a share line no list names.
	it("a tester build keeps requests and failures, drops routine lines and counts ignored messages", function()
		Connect(3, true)
		probe(nil, "H 1700000000-9 PeerGeneration01 3", "WHISPER", "Stranger")
		probe(nil, "not a header", "PARTY", "Mallory")
		data(nil, "D 1700000000-9 PeerGeneration01 0 3 T1", "PARTY", "Mallory")
		data(nil, ("G %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		sent[#sent].delivered()
		data(nil, ("G %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		sent[#sent].failed()
		share.frame:OnEvent("PLAYER_LOGOUT")
		local session = Logged("session")[1]
		assert(#Logged("probe ignored") + #Logged("data ignored") == 0
			and Field(session, "probe_ignored") == "bad_header:1,not_friend_guild_or_group:1" and Field(session, "data_ignored") == "not_whisper:1",
			"ignored messages: " .. #Logged("probe ignored") + #Logged("data ignored") .. " lines, session " .. tostring(session))
		assert(#Logged("request") == 2 and #Logged("data queued") == 0 and #Logged("heard") == 0, "a routine line was kept")
		local finished = Logged("data sent")
		assert(#finished == 1 and Field(finished[1], "all_sent") == "false", #finished .. " data sent lines, not the failed one alone")
		for _, line in ipairs(saved.devLog) do
			local event = line:match("^%S+ (share [a-z ]-) %l[%l_]*=")
			assert(not event or event == "share session" or event == "share request" or event == "share data sent"
				or event == "share send failed" or event == "share loaded" or event == "share connected"
				or event == "share chat" or event == "share restrictions" or event == "share prefixes",
				"a tester build kept " .. tostring(event))
		end
	end)

	-- Fails if a tester build drops a send that took more than one message, which a lost middle chunk is read against.
	it("a tester build keeps a send of more than one message", function()
		Connect({ { s = 10 }, { s = 600 } })
		share.module.tester = true
		data(nil, ("G %s %s 1"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		sent[#sent].delivered()
		local finished = Logged("data sent")
		assert(#finished == 1 and Field(finished[1], "all_sent") == "true" and tonumber(Field(finished[1], "chunks")) > 1,
			"the split send was logged as " .. tostring(finished[1]))
	end)

	-- Fails if a trusted peer can fill a tester build's log with one failure line per whisper or per row, or if a copy taken
	-- before logout has no line for a refusal: each reason is written the first time, then counted on the session line.
	for _, release in ipairs({ false, true }) do
		it(("a %s writes each refusal reason once and counts the rest on the session line"):format(release and "release" or "beta"), function()
			Connect(3, true)
			share.module.release = release or nil
			for _ = 1, 3 do data(nil, ("G 1700000000-7 %s 0"):format(db.exchange.generation), "WHISPER", "Mallory") end
			data(nil, ("V 1700000000-7 %s PeerGeneration01 2"):format(db.exchange.generation), "WHISPER", "Mallory")
			probe(nil, "O 1700000000-1 PeerGeneration01 2", "PARTY", "Mallory")
			local rows = Rows(2)
			rows[1].n, rows[2].n = 0, 0
			Reply("1700000000-1", 0, 2, rows)
			local requests, validations, refusedRows = Logged("request ignored"), Logged("validation ignored"), Logged("row rejected")
			assert(#requests == 1 and Field(requests[1], "reason") == "other_collection" and #validations == 1 and #refusedRows == 1
				and Field(refusedRows[1], "reason") == "failed_checks", ("before logout: %d, %d and %d lines"):format(#requests,
				#validations, #refusedRows))
			share.frame:OnEvent("PLAYER_LOGOUT")
			local session = Logged("session")[1]
			assert(Field(session, "request_ignored") == "other_collection:3" and Field(session, "validation_ignored") == "other_collection:1"
				and Field(session, "row_rejected") == "failed_checks:2" and Field(session, "data_ignored") == "-",
				"the session line: " .. tostring(session))
		end)
	end

	-- Fails if a module's reason for refusing a row breaks the log: a number beside a string made the sort raise at logout and
	-- the session line was lost, a "," or ":" read back as two names, a "|" began a chat escape, a newline split a line, a
	-- table was written as its address, a long one was written whole. Each reason is written once, two for one event both.
	it("a module's reasons are written once each as safe text, and counted on the session line", function()
		Connect(4, true)
		local reasons = { "bad area, instance or count", 7, {}, "line\nbreak:a|b", ("y"):rep(40) }
		share.spec.validate = function(row) return false, reasons[row.n] end
		probe(nil, "O 1700000000-1 PeerGeneration01 6", "PARTY", "Mallory")
		Reply("1700000000-1", 0, 6, { { k = "thing", n = 1 }, { k = "thing", n = 2 }, { k = "thing", n = 3 }, { k = "thing", n = 4 },
			{ k = "thing", n = 5 }, { k = "thing", n = 1 } })
		share.frame:OnEvent("PLAYER_LOGOUT")
		local written = {}
		for _, line in ipairs(saved.devLog) do
			assert(not line:find("\n"), "a line holds a newline: " .. line)
			local reason = line:match(" share row rejected reason=(.-) index=")
			if reason then written[#written + 1] = reason end
		end
		table.sort(written)
		local session = Logged("session")[1]
		local long = ("y"):rep(32)
		assert(table.concat(written, "|") == '"bad area; instance or count"|7|line;break;a;b|not_text|' .. long, "written: " .. table.concat(written, "|"))
		assert(session:find(' row_rejected="7:1,bad area; instance or count:2,line;break;a;b:1,not_text:1,' .. long .. ':1"', 1, true),
			"the session line: " .. session)
	end)

	-- Fails if reasons built from row data give a line each without end: past 64 reasons for one event, the most one batch can
	-- give, the rest are counted under one name with no line, in a working build too.
	for _, beta in ipairs({ true, false }) do
		it(("past 64 reasons for one event the rest are counted as other, with no line, in a %s"):format(beta and "beta" or "working build"), function()
			Connect(66, beta)
			share.spec.validate = function(row) return false, "r" .. row.n end
			probe(nil, "O 1700000000-1 PeerGeneration01 66", "PARTY", "Mallory")
			local rows = Rows(66)
			Reply("1700000000-1", 0, 64, { unpack(rows, 1, 64) })
			Reply("1700000000-1", 64, 66, { unpack(rows, 65, 66) })
			share.frame:OnEvent("PLAYER_LOGOUT")
			local session = Logged("session")[1]
			assert(#Logged("row rejected") == 64 and session:find(" row_rejected=other:2,r1:1,", 1, true), #Logged("row rejected") .. " lines, session " .. session)
		end)
	end

	-- Fails if a module running on empty copies of a newer build's save shares: the copy's collection is new each session,
	-- so every peer would be asked for everything again. A first run, and a save that was not a table and is repaired, share.
	for _, case in ipairs({ { what = "a newer build's", value = { schema = 9 } }, { what = "a damaged", value = "damaged", shares = true },
		{ what = "no", shares = true } }) do
		it(("a module running on %s save shares only when it can use it"):format(case.what), function()
			Connect(3)
			_G.HeldDB, DEFAULT_CHAT_FRAME = case.value, { AddMessage = function() end }
			local module = { addon = "Held", title = "Held" }
			local copy = toolkit:LoadSaved(module, "HeldDB", { schema = 2 })
			local held = toolkit:NewShare(module, { protocol = 1, kinds = { thing = true }, wire = function() end,
				validate = function() return true end, merge = function() end,
				sending = function() return true end, receiving = function() return true end })
			held:Load(copy, function() end)
			held:Update()
			_G.HeldDB, DEFAULT_CHAT_FRAME = nil, nil
			assert((held.enabled or false) == (case.shares or false), "the share connected: " .. tostring(held.enabled))
		end)
	end

	-- Fails if a module held on a newer save stays held once a later load finds a save it can use: its share would stay off.
	it("a held module shares again once a later load can use its save", function()
		Connect(3)
		DEFAULT_CHAT_FRAME = { AddMessage = function() end }
		local module, spec = { addon = "Held", title = "Held" }, { schema = 2 }
		local function Shares(copy)
			local held = toolkit:NewShare(module, { protocol = 1, kinds = { thing = true }, wire = function() end,
				validate = function() return true end, merge = function() end,
				sending = function() return true end, receiving = function() return true end })
			held:Load(copy, function() end)
			held:Update()
			return held.enabled or false
		end
		_G.HeldDB = { schema = 9 }
		local before = Shares(toolkit:LoadSaved(module, "HeldDB", spec))
		_G.HeldDB = { schema = 2 }
		local after = Shares(toolkit:LoadSaved(module, "HeldDB", spec))
		_G.HeldDB, DEFAULT_CHAT_FRAME = nil, nil
		assert(before == false and after == true and module.savedHeld == nil, "held, then usable: " .. tostring(before) .. ", " .. tostring(after))
	end)

	-- Fails if the player's own echo is counted as another player's: the client's sender for it carries a second part after a hyphen,
	-- and a comparison with the name alone missed it, so a party of two read as one hearing the other.
	it("our own echo is ours whatever the sender's form, and another player's is not", function()
		for _, case in ipairs({ { "the name alone", nil, "Tester", "own_party" }, { "the name and its second part", "Smith", "Tester-Smith", "own_party" },
			{ "another player's name and the same second part", "Smith", "Mallory-Smith", "probe_party" },
			-- Blizzard's rule needs both parts (NameUtil.IsPlayerMe): a player of ours' name on another realm is another player.
			{ "our name and another second part", "Smith", "Tester-Realm", "probe_party" },
			-- A sender with no second part has nothing to compare the player's name with: it is the player's when it is the name's first part.
			{ "our name alone while we have a second part", "Smith", "Tester", "own_party" },
			-- This client's chat joins the two parts with a space, as its own full-name code does (NameUtil).
			{ "the two parts joined by a space", "Smith", "Tester Smith", "own_party" },
			{ "our first part and another second part, joined by a space", "Smith", "Tester Jones", "probe_party" } }) do
			Connect()
			surname = case[2]
			Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", case[3])
			assert(share.counts[case[4]] == 1, case[1] .. " did not count as " .. case[4])
		end
	end)

	-- Fails if the share's own check and its count disagree on who is the player: with sending off, the player's own hello coming back as
	-- "Tester-Smith" was counted as the player's and still read as a peer's, answered and kept as a peer.
	it("one test of who is me serves the probe, the way announce and the count", function()
		Connect()
		surname = "Smith"
		sending = false
		share.counts.hellos_heard = 0
		probe(nil, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Tester-Smith")
		probe(nil, "W 1700000000-9 1 group", "PARTY", "Tester-Smith")
		assert(share.counts.hellos_heard == 0 and next(share.peersSeen) == nil, "our own hello was read as a peer's")
		assert(next(share.follows) == nil, "our own announce was taken as a peer's")
		assert(share.replyTimers.PARTY == nil, "our own hello was answered")
	end)

	-- Fails if a sender, a missing name call or a secret value stops the shape line or reads a secret as a name.
	it("the shape line reads no secret value and runs without the name call that Forever has", function()
		Connect()
		issecretvalue = function(value) return value == "SECRET" end
		UnitNameUnmodified = function() return "SECRET", "SECRET" end
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Mallory-Smith")
		local line = Logged("arrival shape")[1]
		assert(Field(line, "head_is_name") == "n/a" and Field(line, "own") == "false", "a secret name was compared: " .. tostring(line))
		Connect()
		UnitNameUnmodified = nil
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Tester")
		assert(share.counts.own_party == 1, "the name call missing broke the own test")
		-- UnitName may hold the two parts already joined.
		UnitName = function() return "Tester-Smith" end
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Tester-Smith")
		assert(share.counts.own_party == 2, "a joined name was not split before the comparison")
	end)

	-- Fails if the log cannot say which form of the player's name a sender takes, or whether a message that carries the player's own
	-- collection ID was also taken as the player's: an echo counted as another player's gave no reason.
	it("the shape line says which of the client's forms of our name the sender equals, and own id says what the test made of it", function()
		Connect()
		surname = "Smith"
		UnitFullName = function() return "Tester", "Realm" end
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Tester Smith")
		local line = Logged("arrival shape")[1]
		for key, value in pairs({ has_space = "true", is_unit_name = "false", is_unmodified = "false", is_first_space_second = "true",
			is_full_name = "false" }) do
			assert(Field(line, key) == value, key .. " is " .. tostring(Field(line, key)))
		end
		probe(nil, ("H %s PeerGeneration01 0"):format(db.exchange.id), "PARTY", "Tester Smith")
		probe(nil, ("H %s PeerGeneration01 0"):format(db.exchange.id), "PARTY", "Tester Smith")
		local own = Logged("own id")
		assert(#own == 1 and Field(own[1], "own_id") == "true" and Field(own[1], "own_sender") == "true", "own id line: " .. tostring(own[1]))
	end)

	-- Fails if a realm the client does not give reads as a mismatch.
	it("the shape line says n/a for a realm the client does not give", function()
		Connect()
		GetNormalizedRealmName = nil
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Mallory-Smith")
		assert(Field(Logged("arrival shape")[1], "tail_is_realm") == "n/a", "a missing realm read as " .. tostring(Field(Logged("arrival shape")[1], "tail_is_realm")))
	end)

	-- Fails if the log cannot show whether the game's party, raid and guild lookups take this client's sender: IsTrusted
	-- would then refuse a peer without a line saying why.
	it("the log shows once per kind whether the party and guild lookups take the sender as received, as Ambiguate gives it and by its first part", function()
		Connect()
		IsInGuild = function() return true end
		C_GuildInfo = { MemberExistsByName = function(name) return name == "Mallory" end }
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Tester")
		assert(#Logged("arrival lookups") == 0, "our own echo was looked up")
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Mallory-Smith")
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Bob-Smith")
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "GUILD", "Mallory-Smith")
		local lines = Logged("arrival lookups")
		assert(#lines == 2, #lines .. " lookup lines")
		for key, value in pairs({ channel = "PARTY", party_received = "false", party_plain = "false", party_head = "true", raid_head = "n/a" }) do
			assert(Field(lines[1], key) == value, key .. " is " .. tostring(Field(lines[1], key)))
		end
		for key, value in pairs({ channel = "GUILD", guild_received = "false", guild_head = "true" }) do
			assert(Field(lines[2], key) == value, key .. " is " .. tostring(Field(lines[2], key)))
		end
		assert(not lines[1]:find("Mallory") and not lines[2]:find("Mallory"), "a line holds a name")
	end)

	-- Fails if the log cannot show how the first sender is shaped, without a name in it: an own echo that is counted as
	-- another player's cannot be told from a form of sender the comparison misses.
	it("the log shows the shape of the first sender once a session, with no name in it", function()
		Connect()
		surname = "Smith"
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Tester-Smith")
		Fire("CHAT_MSG_ADDON", share.prefix, "H 0-0 AAAAAAAAAAAAAAAA 0", "PARTY", "Mallory")
		local lines = Logged("arrival shape")
		assert(#lines == 1, #lines .. " shape lines")
		for key, value in pairs({ has_separator = "true", head_is_name = "true", tail_is_second_part = "true", tail_is_realm = "false",
			ambiguate_changed = "false", own = "true" }) do
			assert(Field(lines[1], key) == value, key .. " is " .. tostring(Field(lines[1], key)))
		end
		assert(not lines[1]:find("Tester") and not lines[1]:find("Smith") and not lines[1]:find("Realm"), "the line holds a name")
	end)

	-- Fails if the log does not say what the client reports about restrictions on messages: a character that cannot send
	-- looks the same as one whose messages never come back.
	it("the log says once per session what the client reports about restrictions, n/a for a call the client lacks", function()
		Connect()
		share:Connect(false)
		share:Connect(true)
		local lines = Logged("restrictions")
		assert(#lines == 1, #lines .. " restrictions lines")
		for key, value in pairs({ chat_disabled = "false", can_send_chat = "true", squelched = "true", trial = "false",
			veteran_trial = "n/a", restricted = "true", lockdown = "false", level = "31" }) do
			assert(Field(lines[1], key) == value, key .. " is " .. tostring(Field(lines[1], key)))
		end
	end)

	-- Fails if a Battle.net friend the client says is on the player's realm gets no hello, as when realm IDs were compared and
	-- the player's is 0; if one it says is elsewhere gets one; or if the log does not count them, so a friend never whispered
	-- looks the same as one with nothing to share.
	-- A call that errors, as a client that refuses it to an addon might, whispers no one, is counted, and stops nothing.
	for _, row in ipairs({ { friend = 7, same = true, zero = "0", equal = "0", counted = "1", failed = "0" },
		{ friend = 7, same = false, zero = "0", equal = "0", counted = "0", failed = "0" },
		{ friend = 0, same = false, zero = "1", equal = "1", counted = "0", failed = "0" },
		{ friend = 7, same = false, refused = true, zero = "0", equal = "0", counted = "0", failed = "1" } }) do
		it("a Battle.net friend gets a hello when the client says same realm (" .. (row.refused and "refused" or tostring(row.same))
			.. "), and the log counts realm " .. row.friend .. " against our 0 with no name", function()
			Connect()
			BNET_CLIENT_WOW, WOW_PROJECT_ID = "WoW", 1
			GetRealmID, UnitFactionGroup = function() return 0 end, function() return "Alliance" end
			BNGetNumFriends = function() return 1 end
			C_BattleNet = { GetFriendNumGameAccounts = function() return 1 end, GetFriendGameAccountInfo = function()
				return { isOnline = true, isInCurrentRegion = true, clientProgram = "WoW", wowProjectID = 1, characterName = "Carol",
					realmID = row.friend, factionName = "Alliance", gameAccountID = 42 }
			end, IsGameAccountOnSameRealm = function(id)
				if row.refused then error("refused") end
				return id == 42 and row.same
			end }
			share:OnEvent("FRIENDLIST_UPDATE")
			Advance(0)
			share:OnEvent("FRIENDLIST_UPDATE")
			Advance(0)
			local lines = Logged("realm")
			local last = lines[#lines] or ""
			for key, value in pairs({ own_zero = "true", accounts = "1", account_zero = row.zero, account_equal = row.equal,
				account_same = row.counted, same_failed = row.failed }) do
				assert(Field(last, key) == value, key .. " is " .. tostring(Field(last, key)))
			end
			local hello = false
			for _, message in ipairs(sent) do
				if message.channel == "WHISPER" and message.target == "Carol" then hello = true end
			end
			assert(hello == row.same, "a hello to the friend: " .. tostring(hello))
			local withFriend = 0
			for _, line in ipairs(lines) do
				if Field(line, "accounts") == "1" then withFriend = withFriend + 1 end
				assert(not line:find("Carol"), "the line holds a name")
			end
			assert(withFriend == 1, withFriend .. " realm lines with a friend")
		end)
	end

	-- Fails if the client is asked for every addon's messages outside a working build, or after the share disconnects.
	it("no addon message is listened for with the log off or the share disconnected, and none is counted", function()
		Connect()
		share:Connect(false)
		assert(not share.frame.events.CHAT_MSG_ADDON, "a disconnected share still listens")
		local logs = LibStub("JigBoltgripToolkit-2.0").logs
		local log = logs.Alpha
		logs.Alpha = nil
		share:Connect(true)
		assert(not share.frame.events.CHAT_MSG_ADDON, "a share with the log off listens")
		Fire("CHAT_MSG_ADDON", share.prefix, "not a header", "PARTY", "Mallory")
		assert(share.counts.probe_party == 0, "a message was counted with the log off")
		-- A release keeps a log for a player to send, and counts nothing.
		share:Connect(false)
		logs.Alpha, share.module.release = log, true
		share:Connect(true)
		assert(not share.frame.events.CHAT_MSG_ADDON, "a release listens to every addon's messages")
	end)

	-- Fails if the log does not say whether the client took each prefix, which tells a registration that failed from a
	-- message that never came; once a session, however often the share connects.
	it("the log says once per session whether each prefix is registered, as the client reports it", function()
		refusing = "D"
		Connect()
		refusing = nil
		share:Connect(false)
		share:Connect(true)
		local lines = Logged("prefixes")
		assert(#lines == 1 and Field(lines[1], "prefix_registered") == "true" and Field(lines[1], "data_prefix_registered") == "false",
			#lines .. " prefix lines: " .. tostring(lines[1]))
	end)

	-- Fails if a receiver continues past a crash on its sender's word alone: an answer above the saved cursor would
	-- skip rows. Fails too if the new generation is saved before any row under it, so a crash then would keep a cursor
	-- no sender vouched for.
	it("a receiver continues from its saved cursor only on that answer, else from 0, and saves the new generation with its rows", function()
		for _, case in ipairs({ { "accepted", 280, 280 }, { "refused", 0, 0 }, { "past the cursor", 330, 0 } }) do
			Connect()
			db.exchange.received["1700000000-1"], db.exchange.receivedGeneration["1700000000-1"] = 280, "OlderGeneration1"
			probe(nil, "O 1700000000-1 PeerGeneration01 300", "PARTY", "Mallory")
			assert(sent[#sent].text == "V 1700000000-1 PeerGeneration01 OlderGeneration1 280", case[1] .. ": asked " .. sent[#sent].text)
			data(nil, ("R 1700000000-1 PeerGeneration01 %d"):format(case[2]), "WHISPER", "Mallory")
			assert(sent[#sent].text == ("G 1700000000-1 PeerGeneration01 %d"):format(case[3]), case[1] .. ": then asked " .. sent[#sent].text)
			assert(db.exchange.receivedGeneration["1700000000-1"] == "OlderGeneration1" and db.exchange.received["1700000000-1"] == 280,
				case[1] .. ": the answer alone changed the saved cursor")
			Reply("1700000000-1", case[3], 300, Rows(3))
			assert(#merged == 3 and db.exchange.receivedGeneration["1700000000-1"] == "PeerGeneration01" and db.exchange.received["1700000000-1"] == 300,
				case[1] .. ": the rows were saved under " .. tostring(db.exchange.receivedGeneration["1700000000-1"]))
		end
	end)

	-- Fails if a validation answer is taken from anyone but the sender asked, for another collection, a second time, or
	-- after the request gave up: each would move a cursor no sender vouched for.
	it("a validation answer is taken once, from the sender asked, for the collection asked, while its request is open", function()
		for _, case in ipairs({
			{ "twice", function() data(nil, "R 1700000000-1 PeerGeneration01 280", "WHISPER", "Mallory") end, 1 },
			{ "late", function()
				for _ = 1, 3 do share.active.timer.fn() end
				assert(share.active == nil, "the request did not give up")
			end, 0 },
			{ "wrong sender", function() members.Bob = true end, 0, "Bob" },
			{ "wrong collection", function() end, 0, "Mallory", "1700000000-9" },
		}) do
			Connect()
			db.exchange.received["1700000000-1"], db.exchange.receivedGeneration["1700000000-1"] = 280, "OlderGeneration1"
			probe(nil, "O 1700000000-1 PeerGeneration01 300", "PARTY", "Mallory")
			case[2]()
			local before, active = #sent, share.active
			data(nil, ("R %s PeerGeneration01 280"):format(case[5] or "1700000000-1"), "WHISPER", case[4] or "Mallory")
			local ignored = Logged("data ignored")
			assert(#sent == before and share.active == active and (not active or active.validate == (case[3] == 0 or nil))
				and Field(ignored[#ignored], "reason") == "not_our_request", case[1] .. ": the answer was taken")
			assert(db.exchange.received["1700000000-1"] == 280 and db.exchange.receivedGeneration["1700000000-1"] == "OlderGeneration1",
				case[1] .. ": the saved cursor moved")
		end
	end)

	-- Fails if a reply delayed past its sender's relaunch is taken: under the new generation the same revisions may name
	-- other rows.
	it("data under a generation other than the one asked of is dropped", function()
		Connect()
		probe(nil, "O 1700000000-1 PeerGeneration01 10", "PARTY", "Mallory")
		probe(nil, "O 1700000000-1 PeerGeneration02 10", "PARTY", "Mallory")
		assert(sent[#sent].text == "G 1700000000-1 PeerGeneration02 0", "after the relaunch the receiver asked " .. sent[#sent].text)
		store[#store + 1] = Rows(3)
		data(nil, ("D 1700000000-1 PeerGeneration01 0 10 T%d"):format(#store), "WHISPER", "Mallory")
		assert(#merged == 0 and db.exchange.received["1700000000-1"] == nil, "the old generation's reply was taken")
		store[#store + 1] = Rows(2)
		data(nil, ("D 1700000000-1 PeerGeneration02 0 10 T%d"):format(#store), "WHISPER", "Mallory")
		assert(#merged == 2 and db.exchange.receivedGeneration["1700000000-1"] == "PeerGeneration02", "the new generation's reply was not taken")
	end)

	-- Fails if a find the module forgot is still sent: a quest crate learned as a chest stayed in every reply
	-- until the next login.
	it("a forgotten entry is in no later reply", function()
		Connect(3)
		data(nil, ("G %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		sent[#sent].delivered()
		share:Forget(share.revisions[2].entry)
		data(nil, ("G %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		local rows = store[#store]
		assert(#rows == 2 and rows[1].n == 1 and rows[2].n == 3, "the reply after a forget holds " .. #rows .. " rows")
	end)

	-- Fails if a connected player who turns receiving on only offers: peers answer a hello, so an idle peer's
	-- finds waited for its next find.
	it("a sharing setting change says hello to the channels already joined", function()
		Connect()
		IsInGroup = function() return true end
		Refreshed()
		local before = #sent
		receiving = false
		share:Update()
		receiving = true
		share:Update()
		Refreshed()
		local hello = sent[before + 1]
		assert(hello and hello.text:match("^H ") and hello.channel == "PARTY", "the change sent no hello to the party")
	end)

	-- Group delivery (docs/sharing.md, "Group delivery"): this player as a sender with peers that answer its announce, or
	-- as a receiver that follows Mallory's group sends.
	local MALLORY_ID = "1700000000-1"

	-- A home party, not an instance group.
	local function InParty()
		LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
		IsInGroup = function(category) return category == LE_PARTY_CATEGORY_HOME end
		share:OnEvent("GROUP_ROSTER_UPDATE")
		Refreshed()
	end

	local function LeaveParty()
		IsInGroup = function() return false end
		share:OnEvent("GROUP_ROSTER_UPDATE")
		Refreshed()
	end
	setfenv(InParty, G)
	setfenv(LeaveParty, G)

	-- The messages sent whose text matches a pattern, in order.
	local function Sends(pattern)
		local found = {}
		for _, message in ipairs(sent) do
			if message.text:match(pattern) then found[#found + 1] = message end
		end
		return found
	end

	local function PartyHellos() return #Sends("^H ") end
	-- A connected player outside any group, the connect-time hello already sent.
	local function Settled()
		Connect()
		Advance(20)
	end
	-- The home party, as the client reports it at the next frame.
	local function PartyFormed()
		LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
		IsInGroup = function(category) return category == LE_PARTY_CATEGORY_HOME end
	end
	setfenv(PartyFormed, G)

	-- Fails if a hello goes out on the frame of a roster event, before the group has stopped changing: a party of two
	-- sent its hello in the second it formed, before the other client was in it, and neither heard the other. Fails too if a
	-- roster event during the wait leaves its end where it was.
	it("a burst of roster events sends one hello once the changes have stopped for 3 seconds, and each event restarts the wait", function()
		Settled()
		PartyFormed()
		share:OnEvent("GROUP_JOINED")
		for _ = 1, 5 do share:OnEvent("GROUP_ROSTER_UPDATE") end
		Advance(2.5)
		share:OnEvent("GROUP_ROSTER_UPDATE")
		Advance(2.5)
		assert(PartyHellos() == 0, "a hello went out before the changes had stopped for 3 seconds")
		Advance(1)
		assert(PartyHellos() == 1, "the burst sent " .. PartyHellos() .. " hellos")
	end)

	-- Fails if friend notifications hold up the channels or friends: with one every 2 seconds, the home channel, the friends
	-- cache and the trust of a friend who came online were stale for a minute and no hello went out.
	it("friend notifications every 2 seconds do not delay the group hello, nor the channels and friends read at the next frame", function()
		Settled()
		PartyFormed()
		share:OnEvent("GROUP_JOINED")
		friendsOnline = { "Bob" }
		share:OnEvent("FRIENDLIST_UPDATE")
		Advance(0)
		assert(share.home == "PARTY" and share.friends.Bob and share:IsTrusted("Bob"),
			"the home channel and the friends were not read at the next frame")
		assert(#Sends("^H ") == 1 and Sends("^H ")[1].channel == "WHISPER", "the friend was not greeted at once")
		for _ = 1, 30 do
			share:OnEvent("FRIENDLIST_UPDATE")
			Advance(2)
		end
		local hellos = Sends("^H ")
		assert(#hellos == 2 and hellos[2].channel == "PARTY", "the group hello was sent " .. #hellos - 1 .. " times in a minute")
	end)

	-- Fails if a roster that never settles gets no hello: the wait is capped after the first change.
	it("steady roster events still send a hello by the longest wait", function()
		Settled()
		PartyFormed()
		share:OnEvent("GROUP_JOINED")
		for second = 1, 14 do
			Advance(1)
			if second % 2 == 0 then share:OnEvent("GROUP_ROSTER_UPDATE") end
			assert(PartyHellos() == 0, "a hello went out at " .. second .. " s while the roster kept changing")
		end
		Advance(0.5)
		assert(PartyHellos() == 0, "a hello went out before the longest wait of 15 seconds")
		Advance(0.5)
		assert(PartyHellos() == 1, "the roster changing every 2 seconds sent " .. PartyHellos() .. " hellos by 15 s")
	end)

	-- Fails if a disconnect leaves the burst's deadline running: a share that reconnected half a second after 14 seconds
	-- of roster events sent its hello at once.
	it("a reconnect starts a new hello wait", function()
		Settled()
		PartyFormed()
		share:OnEvent("GROUP_JOINED")
		for second = 1, 14 do
			Advance(1)
			if second % 2 == 0 then share:OnEvent("GROUP_ROSTER_UPDATE") end
		end
		share:Connect(false)
		Advance(0.5)
		share:Connect(true)
		Advance(2.5)
		assert(PartyHellos() == 0, "the new connection's hello went out on the old deadline")
		Advance(1.5)
		assert(PartyHellos() == 1, "the new connection sent " .. PartyHellos() .. " hellos")
	end)

	-- Fails if an Update that changed nothing says hello: Blizzard's settings call the changed callback on every SetValue,
	-- the same value included, and 51 hellos went out in 2 seconds while the options changed.
	it("an Update that changes nothing says no hello", function()
		Settled()
		PartyFormed()
		share:OnEvent("GROUP_JOINED")
		Advance(5)
		local before = PartyHellos()
		for _ = 1, 51 do
			share:Update()
			Advance(0.04)
		end
		Advance(5)
		assert(PartyHellos() == before, "51 unchanged updates sent " .. PartyHellos() - before .. " hellos")
	end)

	-- Fails if each change of a setting says hello on its own, a frame apart.
	it("a burst of setting changes sends one hello", function()
		Settled()
		PartyFormed()
		share:OnEvent("GROUP_JOINED")
		Advance(5)
		local before = PartyHellos()
		for _ = 1, 52 do
			receiving = not receiving
			share:Update()
			Advance(0.04)
		end
		Advance(5)
		assert(PartyHellos() == before + 1, "the burst sent " .. PartyHellos() - before .. " hellos")
	end)

	-- Fails if the share connects, says hello, offers or asks while the player cannot chat, or does not come back when chat is
	-- turned on: one account's silence was chat disabled, and nothing in the log or on the page said so.
	it("nothing is sent while chat is unavailable, the saved choice stays, and the share connects on the change event with no reload", function()
		for _, case in ipairs({ { "disabled", "IsChatDisabled" }, { "muted", "IsMuted" }, { "age restricted", "IsAgeVerificationRestricted" } }) do
			Connect({ { s = 10 } })
			PartyFormed()
			share:Connect(false)
			C_SocialRestrictions[case[2]] = function() return true end
			share:Update()
			assert(not share.enabled, case[1] .. ": the share connected")
			share:OnEvent("GROUP_JOINED")
			share:Mark({ n = 99 }, {})
			Advance(30)
			assert(#sent == 0 and sending == true and receiving == true, case[1] .. ": " .. #sent .. " messages sent, or a setting changed")
			C_SocialRestrictions[case[2]] = function() return false end
			Fire("CHAT_DISABLED_CHANGED")
			assert(share.enabled, case[1] .. ": the share did not connect on the change event")
			Advance(30)
			assert(PartyHellos() == 1, case[1] .. ": " .. PartyHellos() .. " hellos after chat came back")
			Fire("CHAT_DISABLED_CHANGE_FAILED")
			assert(share.enabled, "the share dropped on a change event that left chat open")
		end
	end)

	-- Fails if a change of chat leaves no line in the log: the connect-time line said chat disabled after it was turned on.
	it("the log says each time chat becomes unavailable or available, and reads the restrictions again", function()
		Connect()
		share:Connect(false)
		C_SocialRestrictions.IsChatDisabled = function() return true end
		share:Update()
		C_SocialRestrictions.IsChatDisabled = function() return false end
		Fire("CHAT_DISABLED_CHANGED")
		Fire("CHAT_DISABLED_CHANGED")
		local lines = Logged("chat")
		assert(#lines == 2 and Field(lines[1], "chat_available") == "false" and Field(lines[2], "chat_available") == "true",
			#lines .. " chat lines")
		assert(#Logged("restrictions") == 3, #Logged("restrictions") .. " restriction lines")
	end)

	-- A group send of `value` on a channel, by default Mallory's on the party.
	local function GroupReply(after, through, value, channel, from)
		store[#store + 1] = value
		data(nil, ("B %s PeerGeneration01 %d %d T%d"):format(MALLORY_ID, after, through, #store), channel or "PARTY", from or "Mallory")
	end

	local function GroupSender(found, peers)
		Connect(found)
		InParty()
		share:SetWay("group")
		for _, name in ipairs(peers) do
			members[name] = true
			probe(nil, ("F %s 1 group PARTY"):format(db.exchange.id), "WHISPER", name)
		end
	end

	local function Follower(tip)
		Connect()
		InParty()
		probe(nil, ("W %s 1 group"):format(MALLORY_ID), "PARTY", "Mallory")
		probe(nil, ("O %s PeerGeneration01 %d"):format(MALLORY_ID, tip), "PARTY", "Mallory")
	end

	-- Fails if the same rows go out once per requester when they can go once to the party (three peers made 266 requests
	-- each for the same revisions), or if a peer that answered the announce with whisper, or a plain request, gets
	-- anything but a whisper.
	it("group requests queued together are one send on the party; a plain request and a peer that answered whisper get whispers", function()
		local found = {}
		for index = 1, 30 do found[index] = { s = 40 } end
		GroupSender(found, { "Mallory", "Bob" })
		local id = db.exchange.id
		local announce = Sends("^W ")
		assert(#announce == 1 and announce[1].text == ("W %s 1 group"):format(id) and announce[1].channel == "PARTY"
			and announce[1].prefix == share.prefix and db.exchange.delivery == "group", "the announce was " .. tostring(announce[1] and announce[1].text))
		members.Carol = true
		probe(nil, ("F %s 1 whisper PARTY"):format(id), "WHISPER", "Carol")
		for _, name in ipairs({ "Mallory", "Bob", "Carol" }) do data(nil, ("Q %s %s 0"):format(id, db.exchange.generation), "WHISPER", name) end
		local group, whispers = Sends("^B "), Sends("^D ")
		assert(#group == 1 and group[1].channel == "PARTY" and group[1].target == nil and group[1].prefix == share.dataPrefix,
			#group .. " group sends for three requests of one range")
		assert(group[1].text:sub(2) == share:Reply(0):sub(2), "the group send differs from the whispered reply")
		assert(#whispers == 1 and whispers[1].target == "Carol", "the peer that answered whisper got no whisper")
		-- The one send served both requesters: once it has gone, each is answered again.
		local through = tonumber(group[1].text:match("^B %S+ %S+ 0 (%d+)"))
		group[1].delivered()
		data(nil, ("Q %s %s %d"):format(id, db.exchange.generation, through), "WHISPER", "Mallory")
		data(nil, ("G %s %s %d"):format(id, db.exchange.generation, through), "WHISPER", "Bob")
		group, whispers = Sends("^B "), Sends("^D ")
		assert(#group == 2 and #whispers == 2 and whispers[2].target == "Bob", "a follower's plain request was not whispered")
	end)

	-- Fails if peers at different revisions are served by one send that only one of them can take.
	it("two followers at different revisions each get a group send of their own range", function()
		GroupSender(30, { "Mallory", "Bob" })
		data(nil, ("Q %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		data(nil, ("Q %s %s 10"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Bob")
		local group = Sends("^B ")
		assert(#group == 2 and group[1].text:match("^B %S+ %S+ 0 ") and group[2].text:match("^B %S+ %S+ 10 "), #group .. " group sends")
	end)

	-- Fails if a group send that outlasts the timeout frees its requester while a newer send for it waits.
	it("a late group send does not free a requester whose newer send waits", function()
		GroupSender(30, { "Mallory" })
		data(nil, ("Q %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		local old = Sends("^B ")[1]
		GetTime = function() return 1031 end
		data(nil, ("Q %s %s 10"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		old.delivered()
		data(nil, ("Q %s %s 20"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		assert(#Sends("^B ") == 2, "a late send freed its requester: " .. #Sends("^B ") .. " group sends")
	end)

	-- Fails if a lost group send is never repaired, or if group data at another revision sets off a request: across a
	-- guild every follower would whisper at once.
	it("a lost group send is asked for again by whisper, and group data at another revision asks nothing", function()
		Follower(10)
		assert(sent[#sent].text == "Q 1700000000-1 PeerGeneration01 0" and sent[#sent].target == "Mallory", "the first try was " .. sent[#sent].text)
		local before = #sent
		GroupReply(4, 10, Rows(6))
		local ignored = Logged("data ignored")
		assert(#sent == before and #merged == 0 and Field(ignored[#ignored], "reason") == "other_position",
			"group data at another revision was taken or asked after")
		share.active.timer.fn()
		assert(sent[#sent].text == "G 1700000000-1 PeerGeneration01 0" and sent[#sent].channel == "WHISPER", "the retry was " .. sent[#sent].text)
		Reply(MALLORY_ID, 0, 10, Rows(3))
		assert(db.exchange.received[MALLORY_ID] == 10 and #merged == 3, "the whispered repair was not merged")
	end)

	-- Fails if group data no one asked for that does not decode writes a line each time: it leaves the position, so a peer
	-- can send it again at will. The first is written, the rest counted; the reply to this player's own request stays written.
	for _, release in ipairs({ false, true }) do
		it(("a %s writes the first refused passive batch of each reason and counts the rest"):format(release and "release" or "beta"), function()
			Connect()
			share.module.tester, share.module.release = true, release or nil
			InParty()
			members.Bob = true
			probe(nil, ("W %s 1 group"):format(MALLORY_ID), "PARTY", "Mallory")
			probe(nil, "O 1700000000-5 PeerGeneration01 6", "PARTY", "Bob")
			probe(nil, ("O %s PeerGeneration01 10"):format(MALLORY_ID), "PARTY", "Mallory")
			-- Two causes of an unreadable batch, which leave the position; then batches that decode but are refused, each moving it.
			-- A list with a hole in it (gaps), and more rows than a batch may carry over enough revisions (too_many_rows). A batch
			-- that decodes is always a table, so not_a_list cannot come this way.
			local holed = { { k = "thing", n = 1 }, nil, { k = "thing", n = 3 } }
			for _, batch in ipairs({ { 0, 10, 5 }, { 0, 10, 5 }, { 0, 10 }, { 0, 10, Rows(11) }, { 10, 20, Rows(11) }, { 20, 30, { 7 } },
				{ 30, 40, holed }, { 40, 140, Rows(65) } }) do
				if batch[3] then
					GroupReply(batch[1], batch[2], batch[3])
				else
					data(nil, ("B %s PeerGeneration01 %d %d X"):format(MALLORY_ID, batch[1], batch[2]), "PARTY", "Mallory")
				end
			end
			share.frame:OnEvent("PLAYER_LOGOUT")
			local reasons, session = {}, Logged("session")[1]
			for _, facts in ipairs(Logged("batch rejected")) do reasons[#reasons + 1] = Field(facts, "reason") end
			table.sort(reasons)
			assert(table.concat(reasons, ",") == "gaps,more_rows_than_revisions,not_a_table,too_many_rows,unreadable_cbor,unreadable_not_table",
				"batch rejected lines: " .. table.concat(reasons, ","))
			assert(Field(session, "passive_rejected")
				== "gaps:1,more_rows_than_revisions:2,not_a_table:1,too_many_rows:1,unreadable_cbor:1,unreadable_not_table:2",
				"the session line: " .. tostring(session))
		end)
	end

	-- Fails if data a follower did not ask for ends or moves a request it has open with another player.
	it("passive group data moves its collection and leaves a request with another player as it was", function()
		Connect()
		InParty()
		members.Bob = true
		probe(nil, ("W %s 1 group"):format(MALLORY_ID), "PARTY", "Mallory")
		probe(nil, "O 1700000000-5 PeerGeneration01 6", "PARTY", "Bob")
		probe(nil, ("O %s PeerGeneration01 10"):format(MALLORY_ID), "PARTY", "Mallory")
		local before, active = #sent, share.active
		GroupReply(0, 10, Rows(4))
		local received = Logged("received")
		assert(db.exchange.received[MALLORY_ID] == 10 and #merged == 4 and Field(received[#received], "passive") == "true",
			"passive group data was not merged")
		assert(share.active == active and active.sender == "Bob" and active.after == 0 and not active.timer.cancelled
			and #sent == before, "passive group data disturbed the request with Bob")
		assert(share.waiting.Mallory == nil, "the caught-up wait for Mallory was kept")
		store[#store + 1] = Rows(2)
		data(nil, ("D 1700000000-5 PeerGeneration01 0 6 T%d"):format(#store), "WHISPER", "Bob")
		assert(db.exchange.received["1700000000-5"] == 6 and #sent == before, "Bob's reply was not taken, or Mallory was asked")
	end)

	-- Fails if a module cannot tell whose rows it merges: a guild or group member's find would count as a friend's, or a
	-- passive group batch would count for nobody.
	it("the module's merge is told who sent the rows, and whether a friend did", function()
		Connect()
		InParty()
		members.Bob = true
		friendsOnline[1] = "Bob"
		share:RefreshFriends()
		local reports = {}
		share.spec.merge = function(rows, reporter)
			reports[#reports + 1] = ("%s friend=%s at=%d rows=%d"):format(reporter.id, tostring(reporter.friend), reporter.at, #rows)
			return true
		end
		probe(nil, ("W %s 1 group"):format(MALLORY_ID), "PARTY", "Mallory")
		probe(nil, "O 1700000000-5 PeerGeneration01 6", "PARTY", "Bob")
		probe(nil, ("O %s PeerGeneration01 10"):format(MALLORY_ID), "PARTY", "Mallory")
		GroupReply(0, 10, Rows(4))
		Reply("1700000000-5", 0, 6, Rows(2), "Bob")
		assert(table.concat(reports, "; ") == MALLORY_ID .. " friend=false at=1700000000 rows=4; 1700000000-5 friend=true at=1700000000 rows=2",
			table.concat(reports, "; "))
	end)

	-- Fails if anyone in the group can push rows as another player's collection, or on a channel not agreed.
	it("group data from a member who did not offer the collection, or on a channel not followed, is refused", function()
		for _, case in ipairs({ { "not_offering_sender", "PARTY", "Bob" }, { "not_followed", "RAID", "Mallory" } }) do
			Follower(10)
			members.Bob = true
			GroupReply(0, 10, Rows(3), case[2], case[3])
			local ignored = Logged("data ignored")
			assert(#merged == 0 and db.exchange.received[MALLORY_ID] == nil and Field(ignored[#ignored], "reason") == case[1],
				case[1] .. " was logged as " .. tostring(Field(ignored[#ignored], "reason")))
		end
	end)

	-- Fails if another member can take over a collection: its announce, an offer of the same ID and an empty group batch
	-- moved the position past the sender's rows, which were then never asked for.
	it("another member's announce and offer of a collection do not let its group data move that collection", function()
		Follower(10)
		members.Bob = true
		probe(nil, ("W %s 1 group"):format(MALLORY_ID), "PARTY", "Bob")
		probe(nil, ("O %s PeerGeneration01 20"):format(MALLORY_ID), "PARTY", "Bob")
		GroupReply(0, 20, {}, "PARTY", "Bob")
		local ignored = Logged("data ignored")
		assert(db.exchange.received[MALLORY_ID] == nil and Field(ignored[#ignored], "reason") == "not_offering_sender",
			"Bob's batch moved Mallory's collection to " .. tostring(db.exchange.received[MALLORY_ID]))
		GroupReply(0, 10, Rows(3))
		assert(db.exchange.received[MALLORY_ID] == 10 and #merged == 3, "Mallory's own batch was not taken")
	end)

	-- Fails if a way announce owed to a channel is lost to a later refresh before the hello that carries it: peers kept the
	-- old way.
	it("an owed way announce survives a refresh before the hello goes out", function()
		GroupSender(30, { "Mallory" })
		sent[#sent].delivered() -- the announce of group has gone out
		C_ChatInfo.InChatMessagingLockdown = function() return true end
		share:SetWay("whisper")
		C_ChatInfo.InChatMessagingLockdown = function() return false end
		share:OnEvent("GROUP_ROSTER_UPDATE")
		share:Refresh()
		receiving = false
		share:Update()
		receiving = true
		share:Update()
		Refreshed()
		local announce = Sends("^W ")
		assert(#announce == 2 and announce[2].text == ("W %s 1 whisper"):format(db.exchange.id), "the hello went without the announce")
	end)

	-- Fails if a disconnect loses the way announce a switch owes: the last announce on the party was group, the new hello
	-- carried none, and peers kept the old way.
	it("an owed way announce survives a disconnect before the hello goes out", function()
		GroupSender(30, { "Mallory" })
		sent[#sent].delivered() -- the announce of group has gone out
		C_ChatInfo.InChatMessagingLockdown = function() return true end
		share:SetWay("whisper")
		C_ChatInfo.InChatMessagingLockdown = function() return false end
		share:OnEvent("GROUP_ROSTER_UPDATE")
		share:Refresh()
		share:Connect(false)
		share:Connect(true)
		Refreshed()
		local announce = Sends("^W ")
		assert(#announce == 2 and announce[2].text == ("W %s 1 whisper"):format(db.exchange.id), "the new hello went without the announce")
	end)

	-- Fails if an announce the client refused counts as announced: peers kept the old way, and the next hello did not say it.
	it("a refused way announce is owed again at the next hello on the channel", function()
		GroupSender(30, { "Mallory" })
		sent[#sent].delivered()
		for _ = 1, 2 do
			C_ChatInfo.InChatMessagingLockdown = function() return true end
			share:SetWay("whisper")
			C_ChatInfo.InChatMessagingLockdown = function() return false end
			share:OnEvent("GROUP_ROSTER_UPDATE")
			Refreshed()
			if _ == 1 then sent[#sent].failed() end
		end
		local announce = Sends("^W ")
		assert(#announce == 3 and announce[3].text == ("W %s 1 whisper"):format(db.exchange.id),
			"the refused announce was not sent again; " .. #announce .. " announces in all")
	end)

	-- Fails if a second announce of the same way is queued while the first is in flight, or a late success is recorded for a
	-- channel the player has left.
	it("an announce in flight is not queued again, and a late success after leaving the channel records nothing", function()
		GroupSender(30, { "Mallory" })
		share:Announce("PARTY", "group")
		assert(#Sends("^W ") == 1, "a second announce of the same way was queued")
		local announce = sent[#sent]
		LeaveParty()
		announce.delivered()
		assert(share.announced.PARTY == nil and share.announcing.PARTY == nil, "a late success recorded a channel no longer joined")
	end)

	-- Fails if the way recorded as announced is not that of the last announce the client confirmed sent on the channel, in
	-- send order: a success whose replacement failed was dropped, and the correction was never owed.
	it("the announced way is the last announce confirmed sent, whatever order the sends finish and fail in", function()
		for _, case in ipairs({
			{ "group ok then whisper refused", { "group", "whisper" }, { true, false }, "group", true },
			{ "group refused then whisper ok", { "group", "whisper" }, { false, true }, "whisper", false },
			{ "group ok, whisper ok", { "group", "whisper" }, { true, true }, "whisper", false },
			{ "group, whisper, group in flight together", { "group", "whisper", "group" }, { true, true, true }, "group", true },
		}) do
			Connect()
			InParty()
			db.exchange.delivery = nil
			local before = #Sends("^W ")
			for _, way in ipairs(case[2]) do share:Announce("PARTY", way) end
			local announces = Sends("^W ")
			assert(#announces - before == #case[2], case[1] .. ": " .. #announces - before .. " announces queued")
			for index, ok in ipairs(case[3]) do
				local message = announces[before + index]
				if ok then message.delivered() else message.failed() end
			end
			assert(share.announced.PARTY == case[4], case[1] .. ": announced " .. tostring(share.announced.PARTY))
			assert(share:AnnounceOwed("PARTY") == case[5], case[1] .. ": owed " .. tostring(share:AnnounceOwed("PARTY")))
		end
	end)

	-- Fails if a success from before the channel was left and joined again records a way on the new one.
	it("a send that finishes after the channel was left and joined again records nothing", function()
		Connect()
		InParty()
		share:Announce("PARTY", "group")
		local announce = sent[#sent]
		LeaveParty()
		InParty()
		announce.delivered()
		assert(share.announced.PARTY == nil, "a success from before the rejoin recorded " .. tostring(share.announced.PARTY))
	end)

	-- Fails if a switch made while sends are blocked is never announced: followers kept asking for group sends.
	it("a switch back to whisper in chat lockdown is announced once lockdown lifts", function()
		GroupSender(30, { "Mallory" })
		sent[#sent].delivered() -- the announce of group has gone out
		C_ChatInfo.InChatMessagingLockdown = function() return true end
		share:SetWay("whisper")
		C_ChatInfo.InChatMessagingLockdown = function() return false end
		share:OnEvent("GROUP_ROSTER_UPDATE")
		Refreshed()
		local announce = Sends("^W ")
		assert(#announce == 2 and announce[2].text == ("W %s 1 whisper"):format(db.exchange.id) and announce[2].channel == "PARTY",
			"after lockdown the party heard " .. tostring(announce[#announce].text))
	end)

	-- Fails if chat lockdown lets group data in or a group send out.
	it("in chat lockdown group data is dropped unread and a group request is not answered", function()
		Follower(10)
		C_ChatInfo.InChatMessagingLockdown = function() return true end
		GroupReply(0, 10, Rows(3))
		assert(#merged == 0 and db.exchange.received[MALLORY_ID] == nil and share.counts.dropped == 1, "lockdown took group data")
		GroupSender(30, { "Mallory" })
		C_ChatInfo.InChatMessagingLockdown = function() return true end
		data(nil, ("Q %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		assert(#Sends("^[BD] ") == 0, "lockdown sent a reply")
	end)

	-- Fails if a follower stalls at its cap: the sender's chain offer counts requests, not the batches a follower takes,
	-- and a sender that heard the follower's answer within 3 seconds answers no hello. The sender's side, with a lost
	-- batch: tests/wire_spec.lua.
	it("a follower that reaches its cap of batches asks for a fresh offer, and asks again by whisper when none comes", function()
		for _, answered in ipairs({ true, false }) do
			Follower(4294967295)
			local replies = 0
			while share.active and replies < 200 do
				GroupReply(share.active.after, share.active.after + 64, Rows(64))
				replies = replies + 1
			end
			local hello = sent[#sent]
			assert(replies == 64 and hello.prefix == share.prefix and hello.text:match("^H ") and hello.channel == "WHISPER"
				and hello.target == "Mallory", "after " .. replies .. " batches the follower sent " .. hello.text)
			if answered then
				probe(nil, ("A %s PeerGeneration01 4294967295"):format(MALLORY_ID), "WHISPER", "Mallory")
				assert(sent[#sent].text == ("Q %s PeerGeneration01 %d"):format(MALLORY_ID, 64 * 64), "the fresh offer was not asked after")
			else
				share.catchUp.Mallory.timer.fn()
				assert(sent[#sent].text == ("G %s PeerGeneration01 %d"):format(MALLORY_ID, 64 * 64), "with no answer the follower asked " .. sent[#sent].text)
			end
		end
	end)

	-- Fails if a follower's catch-up timer, set under the sender's old generation, fires during the validation for its
	-- new one: it replaced the new request with one the sender refuses, and the new generation was never pulled.
	it("a catch-up timer set under an old generation leaves a validation for the new one to finish", function()
		Follower(10)
		GroupReply(0, 10, Rows(2))
		GroupReply(15, 20, Rows(2))
		local stale = timers[#timers]
		probe(nil, ("O %s PeerGeneration02 30"):format(MALLORY_ID), "PARTY", "Mallory")
		assert(sent[#sent].text == ("V %s PeerGeneration02 PeerGeneration01 10"):format(MALLORY_ID), "the relaunch sent " .. sent[#sent].text)
		if not stale.cancelled then stale.fn() end
		data(nil, ("R %s PeerGeneration02 10"):format(MALLORY_ID), "WHISPER", "Mallory")
		assert(sent[#sent].text:sub(2) == (" %s PeerGeneration02 10"):format(MALLORY_ID), "after the answer the follower asked " .. sent[#sent].text)
		store[#store + 1] = Rows(3)
		data(nil, ("D %s PeerGeneration02 10 30 T%d"):format(MALLORY_ID, #store), "WHISPER", "Mallory")
		assert(db.exchange.received[MALLORY_ID] == 30 and db.exchange.receivedGeneration[MALLORY_ID] == "PeerGeneration02" and #merged == 5,
			"the new generation's pull stopped at " .. tostring(db.exchange.received[MALLORY_ID]))
	end)

	-- Fails if a sender switched back to whisper still sends to the group, or peers keep following it.
	it("switching back to whisper is announced and every request is then whispered", function()
		GroupSender(30, { "Mallory" })
		share:SetWay("whisper")
		local announce = Sends("^W ")
		assert(#announce == 2 and announce[2].text == ("W %s 1 whisper"):format(db.exchange.id) and announce[2].channel == "PARTY"
			and db.exchange.delivery == nil, "switching back was announced as " .. tostring(announce[2] and announce[2].text))
		data(nil, ("Q %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		assert(#Sends("^B ") == 0 and #Sends("^D ") == 1, "a request after switching back went to the group")
		Follower(10)
		probe(nil, ("W %s 1 whisper"):format(MALLORY_ID), "PARTY", "Mallory")
		local answers = Sends("^F ")
		assert(#answers == 2 and answers[1].text == "F 1700000000-1 1 group PARTY" and answers[2].text == "F 1700000000-1 1 whisper PARTY"
			and answers[2].target == "Mallory", "the follower answered " .. tostring(answers[2] and answers[2].text))
		Reply(MALLORY_ID, 0, 5, Rows(2))
		assert(sent[#sent].text == "G 1700000000-1 PeerGeneration01 5", "the next range was asked as " .. sent[#sent].text)
	end)

	-- Fails if what was agreed on a channel outlives it: a group send would go to a party the peer is no longer in.
	it("leaving or changing the party ends what was agreed there, and rejoining announces again", function()
		GroupSender(30, { "Mallory" })
		LeaveParty()
		InParty()
		data(nil, ("Q %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		assert(#Sends("^W ") == 2 and #Sends("^B ") == 0 and #Sends("^D ") == 1, "a group send went out on an old agreement")
		Follower(10)
		share:OnEvent("GROUP_JOINED")
		Reply(MALLORY_ID, 0, 5, Rows(2))
		assert(sent[#sent].text == "G 1700000000-1 PeerGeneration01 5", "after a new group the next range was asked as " .. sent[#sent].text)
	end)

	-- Fails if a tagged build sends to the group, which only a working build may try, even on a save a working build
	-- switched to group.
	it("a tagged build keeps sending by whisper and still follows a group sender", function()
		Connect(30)
		tagged = true
		InParty()
		assert(share:SetWay("group") == "whisper" and #Sends("^W ") == 0, "a tagged build announced group")
		db.exchange.delivery = "group"
		probe(nil, ("F %s 1 group PARTY"):format(db.exchange.id), "WHISPER", "Mallory")
		data(nil, ("Q %s %s 0"):format(db.exchange.id, db.exchange.generation), "WHISPER", "Mallory")
		assert(#Sends("^B ") == 0 and #Sends("^D ") == 1, "a tagged build sent to the group")
		probe(nil, ("W %s 1 group"):format(MALLORY_ID), "PARTY", "Mallory")
		assert(sent[#sent].text == "F 1700000000-1 1 group PARTY", "a tagged build did not follow")
	end)
	-- Fails if a player who logs out while asked keeps the one request: every player waiting started 90 seconds late
	-- (Recipe Vacuum, Mac, 2026-12-11).
	it("a request to a player the game says is not playing ends at once, and the next player waiting is asked", function()
		Connect()
		G.ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
		members.Bob, members.Carol = true, true
		for index, name in ipairs({ "Mallory", "Bob", "Carol" }) do
			probe(nil, ("O 1700000002-%d PeerGeneration01 9"):format(index), "PARTY", name)
		end
		sent[#sent].delivered()
		-- Carol is waiting when a whisper to her fails too.
		share:Send("Z ping", "WHISPER", "Carol")
		sent[#sent].delivered()
		share.bnetPresence[1] = "\nCarola\nCarol"
		Fire("CHAT_MSG_SYSTEM", "No player named 'Carol' is currently playing.")
		assert(share.active and share.active.sender == "Mallory", "another player's failure ended the request")
		Fire("CHAT_MSG_SYSTEM", "No player named 'Mallory' is currently playing.")
		assert(share.active and share.active.sender == "Bob", "Bob waits behind a player who logged out")
		local paused = Logged("whisper paused")
		assert(#paused == 2 and paused[1]:find("battle_net=true", 1, true) and paused[2]:find("battle_net=false", 1, true),
			"the log does not say which name came from Battle.net: " .. table.concat(paused, " | "))
		Reply("1700000002-2", 0, 9, Rows(1), "Bob")
		assert(share.active == nil, "a player who is not playing took the request")
		-- The line was late: Mallory is playing, and the reply already on its way to the player still counts.
		Reply("1700000002-1", 0, 4, Rows(1))
		assert(db.exchange.received["1700000002-1"] == 4, "a reply in flight when the line came was lost")
		assert(share.active and share.active.sender == "Mallory" and share.active.after == 4, "a player heard from again was not asked on")
	end)

	-- Fails if each hello puts the channel's answer off again: hellos every 2 seconds for 2 minutes got none.
	it("hellos that keep coming on a channel are answered 3 seconds after the first", function()
		Connect(1)
		InParty()
		local function Answers() return #Sends("^A ") end
		for _ = 1, 6 do
			probe(nil, "H 1700000000-1 PeerGeneration01 0", "PARTY", "Mallory")
			Advance(2)
		end
		assert(Answers() == 3, Answers() .. " answers to six hellos over 12 seconds")
	end)

	-- Fails if each lockdown that lifts whispers every friend online: most have no copy of the addon, and 30 friends and 5
	-- lifts made 150 whispers.
	it("a lockdown that lifts greets the friends who have answered and those who came online, a reconnect every friend", function()
		Connect(1)
		friendsOnline = { "Bob", "Carol" }
		share.friendDirty = true
		Refreshed()
		probe(nil, "A 1700000000-1 PeerGeneration01 0", "WHISPER", "Bob")
		local function Greeted(event)
			local from, names = #sent, {}
			share:OnEvent(event)
			Refreshed()
			for index = from + 1, #sent do
				if sent[index].channel == "WHISPER" and sent[index].text:find("^H ") then names[#names + 1] = sent[index].target end
			end
			table.sort(names)
			return table.concat(names, " ")
		end
		C_ChatInfo.InChatMessagingLockdown = function() return true end
		friendsOnline = { "Bob", "Carol", "Dave" }
		Greeted("FRIENDLIST_UPDATE")
		C_ChatInfo.InChatMessagingLockdown = function() return false end
		local names = Greeted("PLAYER_REGEN_ENABLED")
		assert(names == "Bob Dave", "the lift greeted: " .. names)
		names = Greeted("CHAT_SERVER_RECONNECTED")
		assert(names == "Bob Carol Dave", "the reconnect greeted: " .. names)
		-- Carol's hello is dropped in lockdown, then one whose sender is secret, then one whose channel is too. A hello on a
		-- channel is no friend's, and one hidden outside lockdown or before a disconnect is not this lockdown's.
		local function Lift(locked, secret, channel, between)
			C_ChatInfo.InChatMessagingLockdown = function() return locked end
			issecretvalue = function(value) return secret[value] == true end
			probe(nil, "H 1700000000-1 PeerGeneration01 5", channel, "Carol")
			issecretvalue = function() return false end
			if between then between() end
			C_ChatInfo.InChatMessagingLockdown = function() return false end
			share.deferred = share.deferred or between ~= nil or not locked
			return Greeted("PLAYER_REGEN_ENABLED")
		end
		for _, secret in ipairs({ {}, { Carol = true }, { Carol = true, HIDDEN = true } }) do
			names = Lift(true, secret, secret.HIDDEN and "HIDDEN" or "WHISPER")
			assert(names == "Bob Carol Dave", "after a friend's dropped hello the lift greeted: " .. names)
		end
		local trusted = share.IsTrusted
		share.IsTrusted = function(_, name) return name ~= "Carol" end
		names = Lift(true, {}, "WHISPER")
		share.IsTrusted = trusted
		assert(names == "Bob", "after a stranger's dropped whisper the lift greeted: " .. names)
		names = Lift(true, {}, "PARTY")
		assert(names == "Bob", "after a channel's dropped hello the lift greeted: " .. names)
		names = Lift(false, { Carol = true }, "WHISPER")
		assert(names == "Bob", "after a hello hidden outside lockdown the lift greeted: " .. names)
		names = Lift(true, {}, "WHISPER", function()
			share:Connect(false)
			C_ChatInfo.InChatMessagingLockdown = function() return false end
			share:Connect(true)
			Refreshed()
			share.replied.Bob = clock
		end)
		assert(names == "Bob", "a hello dropped before a disconnect made the next lift greet: " .. names)
		-- A reconnect and a lift before one refresh: the reconnect's greeting of everyone stands.
		share:OnEvent("CHAT_SERVER_RECONNECTED")
		share.deferred = true
		names = Greeted("PLAYER_REGEN_ENABLED")
		assert(names == "Bob Carol Dave", "a lift after a reconnect greeted: " .. names)
	end)

	-- Fails if a roster event with no hello due starts the hello's wait: 100 events made 100 timers and no message.
	it("a roster event starts the hello's wait only while a hello is due", function()
		Connect(1)
		InParty()
		Advance(20)
		local started, hellos = #timers + #afters, #Sends("^H ")
		local holds, Hold = 0, share.HoldHello
		share.HoldHello = function(...) holds = holds + 1 return Hold(...) end
		for _ = 1, 10 do
			Fire("GROUP_ROSTER_UPDATE")
			Advance(1)
		end
		assert(holds == 0 and #Sends("^H ") == hellos, holds .. " waits started with no hello due")
		assert(#timers + #afters > started, "no refresh ran, so the spec proves nothing")
		share.helloDue.PARTY = true
		Fire("GROUP_ROSTER_UPDATE")
		assert(holds == 1, "a change while a hello is due did not restart its wait")
		share.helloDue.PARTY = nil
		Fire("GROUP_JOINED")
		assert(holds == 1, "joining a group started the wait before the refresh read the channel")
		Refreshed()
		assert(holds == 2, "the refresh after joining a group did not start the wait")
	end)

	-- Fails if a message dropped in lockdown leaves its sender paused: they are playing, whatever this player may read.
	it("a player heard from in lockdown is no longer paused", function()
		Connect(1)
		share.unreachable.Mallory = true
		C_ChatInfo.InChatMessagingLockdown = function() return true end
		probe(nil, "H 1700000000-1 PeerGeneration01 0", "PARTY", "Mallory")
		assert(share.unreachable.Mallory == nil and share.counts.dropped == 1, "the pause outlasted a message heard in lockdown")
		share.unreachable.Mallory = true
		data(nil, "G 1700000000-1 PeerGeneration01 0", "WHISPER", "Mallory")
		assert(share.unreachable.Mallory == nil and share.counts.dropped == 2, "the pause outlasted data heard in lockdown")
	end)

	-- Fails if a player who can be heard on a channel and not whispered is asked at every message: party batches every 2
	-- seconds made 30 whispers and 30 of the game's lines a minute.
	it("a paused player heard on a channel is asked at their next offer, and after a lockdown when it lifts", function()
		Connect()
		InParty()
		G.ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
		local function Pause()
			sent[#sent].delivered()
			Fire("CHAT_MSG_SYSTEM", "No player named 'Mallory' is currently playing.")
			assert(share.active == nil and share.waiting.Mallory, "the request did not end and wait")
		end
		probe(nil, "O 1700000003-1 PeerGeneration01 9", "PARTY", "Mallory")
		Pause()
		local asks = Asks("1700000003-1", 0)
		for _ = 1, 5 do data(nil, "B 1700000003-9 PeerGeneration01 0 1 T1", "PARTY", "Mallory") end
		assert(Asks("1700000003-1", 0) == asks, "a channel message asked a player no whisper reaches")
		probe(nil, "O 1700000003-1 PeerGeneration01 9", "PARTY", "Mallory")
		assert(Asks("1700000003-1", 0) == asks + 1, "the next offer did not ask")
		Pause()
		C_ChatInfo.InChatMessagingLockdown = function() return true end
		probe(nil, "O 1700000003-1 PeerGeneration01 9", "PARTY", "Mallory")
		C_ChatInfo.InChatMessagingLockdown = function() return false end
		Fire("PLAYER_REGEN_ENABLED")
		assert(Asks("1700000003-1", 0) == asks + 2, "a player heard from in lockdown was not asked when it lifted")
		-- Mallory is a friend in the party too, so coming online sends no hello whose answer would ask.
		Pause()
		friendsOnline = { "Mallory" }
		share:RefreshFriends()
		assert(Asks("1700000003-1", 0) == asks + 3, "a friend who came online was left waiting")
	end)

	-- Fails if a friend refresh ends the pause on a player who is no friend: a guild or group member who logged out was
	-- whispered again every 30 seconds, each raising the game's "No player named" line (Recipe Vacuum, Mac, 2026-12-11).
	it("a whisper the game could not deliver pauses that player through a friend refresh, until they are heard from", function()
		Connect(1)
		G.ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
		local function Whispers()
			local count = 0
			for _, message in ipairs(sent) do
				if message.channel == "WHISPER" and message.target == "Mallory" and message.text == "Z ping" then count = count + 1 end
			end
			return count
		end
		share:Send("Z ping", "WHISPER", "Mallory")
		sent[#sent].delivered()
		Fire("CHAT_MSG_SYSTEM", "No player named 'Mallory' is currently playing.")
		share:RefreshFriends()
		share:Send("Z ping", "WHISPER", "Mallory")
		assert(Whispers() == 1, "a friend refresh ended the pause on a player who is no friend")
		probe(nil, ("W %s 1 group"):format(MALLORY_ID), "PARTY", "Mallory")
		share:Send("Z ping", "WHISPER", "Mallory")
		assert(Whispers() == 2, "a player heard from again was still paused")
		-- A friend is tried again when the friends list shows them come online, and not while it shows them offline.
		friendsOnline = { "Bob" }
		share:RefreshFriends()
		local function ToBob()
			share:Send("Z ping", "WHISPER", "Bob")
			return sent[#sent].target == "Bob" and sent[#sent].text == "Z ping"
		end
		assert(ToBob(), "a friend online was not whispered")
		sent[#sent].delivered()
		Fire("CHAT_MSG_SYSTEM", "No player named 'Bob' is currently playing.")
		sent[#sent + 1] = { text = "mark" }
		assert(not ToBob(), "a friend the game could not reach was whispered again")
		friendsOnline = {}
		share:RefreshFriends()
		assert(not ToBob(), "a friend the list shows offline was whispered")
		friendsOnline = { "Bob" }
		share:RefreshFriends()
		assert(ToBob(), "a friend who came online was still paused")
		-- The pause is kept under the name as whispered, so a sender in chat's long form ends it too.
		local ambiguate = G.Ambiguate
		G.Ambiguate = function(name) return (name:gsub("%-.*", "")) end
		members["Mallory-Smith"] = true
		share:Send("Z ping", "WHISPER", "Mallory-Smith")
		sent[#sent].delivered()
		Fire("CHAT_MSG_SYSTEM", "No player named 'Mallory-Smith' is currently playing.")
		local before = #sent
		share:Send("Z ping", "WHISPER", "Mallory-Smith")
		assert(#sent == before, "a long-form name the game could not reach was whispered again")
		probe(nil, ("W %s 1 group"):format(MALLORY_ID), "PARTY", "Mallory-Smith")
		before = #sent
		share:Send("Z ping", "WHISPER", "Mallory-Smith")
		G.Ambiguate = ambiguate
		assert(#sent == before + 1, "a long-form sender heard from was still paused")
	end)

	-- Fails if finds still waiting to go leave after the player withdrew, or after the group they were meant for ended:
	-- ChatThrottleLib sends whatever it was given.
	it("a message still waiting is dropped when sharing stops, the channel is left or the friend is gone", function()
		Connect(1)
		InParty()
		members.Bob = true
		for _, message in ipairs(sent) do
			if message.delivered then message.delivered() end
		end
		share.window = 1
		share:Send("Z first", "PARTY")
		share:Send("Z party", "PARTY")
		share:Send("Z bob", "WHISPER", "Bob")
		share:Send(share:Offer("O"), "PARTY")
		share:Send("Z last", "PARTY")
		local from = #sent
		assert(sent[from].text == "Z first", "more than the window was handed on: " .. sent[from].text)
		members.Bob, sending = nil, false
		sent[from].delivered()
		assert(sent[from + 1].text == "Z party", "the next message did not follow")
		sent[from + 1].delivered()
		assert(#sent == from + 2 and sent[from + 2].text == "Z last", "a whisper to a player no longer trusted, or our own offer, still left")
		share:Send("Z after", "PARTY")
		share.home = nil
		sent[from + 2].delivered()
		assert(#sent == from + 2, "a message left for a channel no longer joined")
		share.home = "PARTY"
		share:Send("Z one", "PARTY")
		share:Send("Z two", "PARTY")
		share:Connect(false)
		sent[#sent].delivered()
		assert(sent[#sent].text == "Z one", "a waiting message left after disconnecting")
		assert(share.posted == 0, "the window kept a slot for a message that has gone")
	end)

	-- Fails if two sends that raise, whose callbacks never come, stop all sharing for the session.
	it("a send that raises is reported and gives its place back, and so does a reconnect", function()
		Connect(1)
		InParty()
		share.window = 2
		share.posted = 0
		local send, handler, errors = share.comm.SendCommMessage, geterrorhandler, 0
		geterrorhandler = function() return function() errors = errors + 1 end end
		share.comm.SendCommMessage = function() error("refused") end
		for _ = 1, 3 do share:Send("Z raises", "PARTY") end
		share.comm.SendCommMessage, geterrorhandler = send, handler
		share:Send("Z works", "PARTY")
		assert(errors == 3 and sent[#sent].text == "Z works", "errors " .. errors .. ", last sent " .. sent[#sent].text)
		share:Send("Z lost", "PARTY") -- neither reports back
		local lost = sent[#sent]
		share:Connect(false)
		lost.delivered()
		assert(share.posted == 0, "a disconnect kept " .. share.posted .. " places")
	end)

	-- Fails if a request's tries run out while it waits behind others, before it was ever sent.
	it("the wait for an answer starts when the request has gone", function()
		Connect()
		holding = true
		probe(nil, ("O %s PeerGeneration01 5"):format(MALLORY_ID), "PARTY", "Mallory")
		Advance(100)
		assert(Asks(MALLORY_ID, 0) == 1 and share.active, "an unsent request was asked again or given up")
		sent[#sent].delivered()
		Advance(31)
		assert(Asks(MALLORY_ID, 0) == 2, "a request that had gone was not asked again after its wait")
	end)

	-- Fails if a friend met only in a group gets no offer once the group ends.
	it("a friend heard only on a channel still gets offers after the group", function()
		Connect(1)
		friendsOnline = { "Bob" }
		members.Bob = true
		share:RefreshFriends()
		InParty()
		probe(nil, ("H %s PeerGeneration01 0"):format(MALLORY_ID), "PARTY", "Bob")
		members.Bob, share.home = nil, nil
		local from = #sent
		share:Broadcast("O")
		assert(sent[from + 1] and sent[from + 1].target == "Bob", "Bob was not offered our finds")
	end)

	-- Fails if sharing waits for some unrelated event once the game allows addon messages again.
	it("the end of a chat lockdown is heard from the client's own event", function()
		Connect(1)
		InParty()
		C_ChatInfo.InChatMessagingLockdown = function() return true end
		share:Ready()
		Fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 1)
		assert(share.deferred, "a lockdown beginning was taken for its end")
		C_ChatInfo.InChatMessagingLockdown = function() return false end
		Fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
		assert(share.deferred, "the end of a fight was taken for the lockdown's")
		Fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 0)
		assert(not share.deferred, "the lockdown's end was not heard")
	end)

	it("what a request brought is shown even when sharing stops before it ends", function()
		Connect()
		local shown = 0
		share.spec.changed = function() shown = shown + 1 end
		probe(nil, ("O %s PeerGeneration01 9"):format(MALLORY_ID), "PARTY", "Mallory")
		Reply(MALLORY_ID, 0, 4, Rows(1))
		assert(shown == 0 and share.changedDirty, "the request should still be open")
		share:Connect(false)
		assert(shown == 1, "shown " .. shown .. " times")
	end)

	it("a malformed batch's key is logged by its type, never as sent", function()
		Connect()
		share:Merge({ ["a name someone sent"] = { k = "thing" } })
		local line = Logged("batch rejected")[1]
		assert(Field(line, "row") == "string", tostring(line))
	end)

	it("a share that starts the session off says so once, with what the client reports", function()
		Connect(1)
		share.enabled, share.restrictionsTraced, sending, receiving = nil, nil, false, false
		local before, reported = #Logged("disconnected"), #Logged("restrictions")
		share:Update()
		share:Update()
		assert(#Logged("disconnected") == before + 1 and #Logged("restrictions") == reported + 1, "off from the start left no line, or one each time")
	end)

	it("a release gives no count for arrivals it does not listen for", function()
		Connect(1)
		share.module.release = true
		share:LogSession()
		local lines = Logged("session")
		assert(Field(lines[#lines], "hellos_sent") and Field(lines[#lines], "probe_party") == "-", lines[#lines])
	end)

	it("a find made with sharing off sends no empty offer", function()
		Connect(1)
		InParty()
		sending = false
		local from = #sent
		share:Mark({ n = 5 }, {})
		Advance(10)
		assert(#sent == from, "sent " .. tostring(sent[#sent] and sent[#sent].text))
	end)

	it("counts the time of received data toward its frame, so a slow frame line can name it", function()
		Connect(1)
		local counted
		toolkit.FrameWork = function(_, module, name) counted = module == share.module and name end
		share:OnData("not a message", "WHISPER", "Mallory")
		assert(counted == "share data", tostring(counted))
	end)

	-- One module wrote its own test commands and the other had none, so only one could be tested without a second player.
	it("gives a sharing module the test commands in a working build, its own kept, and a tagged build none", function()
		local said = {}
		local function Register(entries)
			InputUtil = { IsGamepadUIEnabled = function() return false end }
			strtrim = function(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end
			toolkit.Debug = function(_, line) said[#said + 1] = line end
			toolkit:RegisterCommands(share.module, "alpha", entries)
			local count = {}
			for _, entry in ipairs(entries) do count[entry.action] = (count[entry.action] or 0) + 1 end
			return count
		end
		Connect(3)
		local count = Register({})
		assert(count.sharetest == 1 and count.shareway == 1, "a command is missing")
		local before = #sent
		toolkit:Dispatch("alpha", "sharetest")
		assert(table.concat(said, "\n"):find("3 of this player's 3 finds pass the receiver's checks", 1, true), table.concat(said, "\n"))
		assert(#sent > before and sent[#sent].target == "Tester" and #merged == 0, "the test wrote to the module's data")
		-- A second run while the first waits took its replies, and the first then failed.
		toolkit:Dispatch("alpha", "sharetest")
		assert(said[#said] == "A test is still running", said[#said])
		timers[#timers].fn()
		toolkit:Dispatch("alpha", "sharetest")
		assert(said[#said]:find("the result follows", 1, true), "no test ran after the last one ended")
		toolkit:Dispatch("alpha", "shareway")
		assert(said[#said] == "share way=whisper", said[#said])
		toolkit:Dispatch("alpha", "shareway Group")
		assert(said[#said] == "share way=group" and share:Way() == "group", said[#said])
		toolkit:Dispatch("alpha", "shareway loud")
		assert(said[#said] == "share way needs=group_or_whisper" and share:Way() == "group", said[#said])

		Connect(1)
		local ran
		count = Register({ { action = "sharetest", description = "Own", troubleshooting = true, run = function() ran = true end } })
		toolkit:Dispatch("alpha", "sharetest")
		assert(count.sharetest == 1 and ran, "the module's own command was replaced")

		-- A row the module's own check refuses fails the test.
		Connect({ {}, {} })
		share.spec.validate = function(row) return row.n ~= 2 end
		said = {}
		Register({})
		toolkit:Dispatch("alpha", "sharetest")
		assert(said[1] and said[1]:find("FAIL: the receiver refuses", 1, true), said[1])
		assert(said[1]:find(": row %d, kind %w+, failed_checks$"), said[1])
		share.spec.validate = function(row) return row.n ~= 2, "wrong_side" end
		toolkit:Dispatch("alpha", "sharetest")
		assert(said[#said]:find(", wrong_side$"), said[#said])
		assert(next(share.ignored["row rejected"]) == nil, "the test's rows were counted as a peer's")

		-- The game finds nobody by the first name alone, and a whole collection would take minutes to whisper.
		Connect(1000)
		surname = "Smith"
		said, before = {}, #sent
		Register({})
		toolkit:Dispatch("alpha", "sharetest")
		assert(#sent - before == 10, #sent - before .. " replies whispered")
		assert(sent[#sent].target == "Tester Smith", sent[#sent].target)
		assert(said[#said]:find("^Whispering 10 of %d+ replies to yourself"), said[#said])
		assert(not table.concat(said, "\n"):find("Smith", 1, true), "the test wrote the player's name")
		local first, last = before + 1, 0
		for index = first, #sent do
			local from, through = sent[index].text:match("^%S+ %S+ %S+ (%d+) (%d+) ")
			assert(tonumber(from) >= last, "the sample repeats a reply or is out of order")
			last = tonumber(through)
		end
		assert(sent[first].text:match("^%S+ %S+ %S+ (%d+) ") == "0" and last == 1000, "the sample leaves out the first or last reply")
		local function Arrive(text) heard[share.testPrefix](share.testPrefix, text, "WHISPER", "Tester Smith") end
		for index = first, #sent do Arrive(sent[index].text) end
		assert(said[#said]:find("10 of 10 replies arrived unchanged", 1, true), said[#said])
		toolkit:Dispatch("alpha", "sharetest")
		Arrive(sent[#sent].text)
		assert(said[#said] == "FAIL: reply 1 arrived changed", said[#said])
		-- A name the game gives whole is used as it is.
		surname = nil
		UnitNameUnmodified = function() return "Tester-Smith" end
		toolkit:Dispatch("alpha", "sharetest")
		assert(sent[#sent].target == "Tester-Smith", sent[#sent].target)

		-- A module's merge may say only that something changed, and its reason may be any value.
		share.testing = nil
		share:SelfTest(function(line) said[#said + 1] = line end, function() return true end)
		assert(said[#said]:find("^Whispering"), said[#said])
		share:SelfTest(function(line) said[#said + 1] = line end, function() return false, 1, true end)
		assert(said[#said]:find("revision 0: true$"), said[#said])

		Connect(1)
		tagged = true
		count = Register({})
		assert(not count.sharetest and not count.shareway, "a tagged build has a development command")
	end)
end)
