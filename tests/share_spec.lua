-- Offline specs for sharing between players: what a friend ends up holding, through crashes, lockdowns, lost messages and
-- messages meant to harm. Every player runs the real files on the simulated server of tests/shareworld.lua.
-- busted        (JBT_LIBRARY, JBT_WORK, JBT_SHARE and JBT_LIBSTUB as in tests/shareworld.lua)
local World = dofile("tests/shareworld.lua")

describe("sharing", function()
	local world
	before_each(function() world = World.New() end)

	-- Finds of a few recipes from each vendor, as a player makes them.
	local made
	local function Finds(player, count, addon)
		for _ = 1, count do
			made = (made or 0) + 1
			player:Find("v" .. math.floor(made / 5) .. ".3j.13t.h", tostring(made), addon)
		end
	end
	local function Agree(...)
		local players = { ... }
		for _, player in ipairs(players) do
			for _, other in ipairs(players) do
				if player ~= other then
					local holds, lacks = player:Holds(other)
					assert(holds, ("%s lacks %s of %s's"):format(player.name, tostring(lacks), other.name))
				end
			end
		end
	end

	-- Fails if a way two players can meet is no longer listened to or greeted.
	for how, sides in pairs({
		guild = { { guild = "g" }, { guild = "g" } },
		party = { { party = 1 }, { party = 1 } },
		raid = { { party = 1, raid = true }, { party = 1, raid = true } },
		friend = { { friends = { Bo = true } }, { friends = { Ana = true } } },
		["Battle.net friend"] = { { friends = { Bo = true }, battleNet = true }, { friends = { Ana = true }, battleNet = true } },
	}) do
		it("two players who meet by " .. how .. " end up with each other's finds, those made later too", function()
			local ana, bo = sides[1], sides[2]
			ana.name, bo.name = "Ana", "Bo"
			world:Login(ana)
			Finds(ana, 150)
			world:Login(bo)
			Finds(bo, 40)
			world:Run(60)
			Agree(ana, bo)
			if not ana.friends then assert.are.equal(0, world:Count("D", "WHISPER"), "a group's answers went to one player") end
			Finds(ana, 1)
			world:Run(10)
			Agree(ana, bo)
		end)
	end

	-- Fails if a hello or a find goes to a battleground's group, or a player met only there is whispered to or answered.
	it("teammates met in a battleground are sent nothing, and get no answer", function()
		local ana = world:Login({ name = "Ana", battleground = 1 })
		local bo = world:Login({ name = "Bo", battleground = 1, friends = { Cy = true } })
		world:Login({ name = "Cy", friends = { Bo = true } })
		Finds(ana, 3)
		Finds(bo, 3)
		world:Run(30)
		ana:Say("Hana 0 ", "WHISPER", "Bo")
		world:Run(20)
		assert(world:Count("H", "WHISPER") > 1, "no friend was greeted")
		for _, message in ipairs(world.sent) do
			assert.are.equal("WHISPER", message.channel, "a battleground's group was sent something")
			assert.are_not.equal("Ana", message.target)
		end
	end)

	-- Fails if the battleground's group hides the party or raid a player came with.
	for how, raid in pairs({ party = false, raid = true }) do
		it("a " .. how .. " that enters a battleground together goes on sharing", function()
			local ana = world:Login({ name = "Ana", party = 1, raid = raid, battleground = 1 })
			Finds(ana, 30)
			world:Run(10)
			local bo = world:Login({ name = "Bo", party = 1, raid = raid, battleground = 1 })
			world:Run(30)
			Finds(bo, 3)
			world:Run(10)
			Agree(ana, bo)
			assert.are.equal(0, world:Count("D", "WHISPER") + world:Count("D", "INSTANCE_CHAT"), "finds did not go to the group they came with")
		end)
	end

	-- Fails if a friend list the client has not read yet, which has no count, stops the rest of the share.
	it("a Battle.net friend is found while the game's own friend list is not there yet", function()
		local ana = world:Login({ name = "Ana", friends = { Bo = true }, battleNet = true, noFriendList = true })
		local bo = world:Login({ name = "Bo", friends = { Ana = true }, battleNet = true })
		Finds(ana, 3)
		world:Run(20)
		Agree(ana, bo)
	end)

	-- Fails if the friend's place in the list, which moves as others come and go, is taken for the friend.
	it("a Battle.net friend stays one when another comes online", function()
		local bo = world:Login({ name = "Bo", friends = { Amy = true, Cy = true }, battleNet = true })
		local cy = world:Login({ name = "Cy", friends = { Bo = true }, battleNet = true })
		world:Run(10)
		world:Login({ name = "Amy", friends = { Bo = true }, battleNet = true })
		world:Run(10)
		Finds(cy, 3)
		world:Run(10)
		Agree(bo, cy)
	end)

	-- Fails if a friend no whisper reaches gets one: the game says so in the player's chat each time.
	it("no Battle.net friend offline, in another game, or on another realm or side is whispered to", function()
		for _, away in ipairs({ "game", "project", "realm", "faction" }) do world:Login({ name = "On" .. away, away = away }) end
		world:Login({ name = "Off" }):Leave()
		local ana = world:Login({ name = "Ana", battleNet = true,
			friends = { Ongame = true, Onproject = true, Onrealm = true, Onfaction = true, Off = true } })
		Finds(ana, 1)
		world:Run(20)
		assert.are.equal(0, #world.sent)
	end)

	-- Fails if each player who is behind is answered on their own, or a friend who is in the guild too is told twice.
	it("a page goes to a guild once however many ask for it, and a new find is one message", function()
		local ana = world:Login({ name = "Ana", guild = "g", friends = { Bo1 = true } })
		Finds(ana, 300)
		for index = 1, 8 do world:Login({ name = "Bo" .. index, guild = "g" }) end
		world:Run(60)
		Agree(unpack(world.players))
		local pages = {}
		for _, message in ipairs(world.sent) do
			if message.text:sub(1, 1) == "D" then
				assert(not pages[message.text], "the same page went out twice")
				pages[message.text] = true
			end
		end
		local before = #world.sent
		Finds(ana, 3)
		world:Run(30)
		Agree(unpack(world.players))
		assert.are.equal(1, #world.sent - before)
	end)

	-- Fails if two sides in one group answer hellos that crossed: a raid of 40 would whisper 1,560 answers.
	it("players who greet a group at the same time do not answer each other", function()
		for index = 1, 10 do world:Login({ name = "Bo" .. index, party = 1 }) end
		world:Run(30)
		assert.are.equal(10, world:Count("H"))
		assert(world:Count("A") <= 9, world:Count("A") .. " answers")
	end)

	-- Fails if the group before is taken for this one, whose channel has the same name, or a group already left is still greeted.
	it("a player who moves from one party into another greets the new one, and none they have left", function()
		local bo, cy = world:Login({ name = "Bo", party = 1 }), world:Login({ name = "Cy", party = 2 })
		Finds(cy, 3)
		world:Run(20)
		bo.party = 2
		bo:Fire("GROUP_JOINED")
		world:Run(20)
		Agree(bo, cy)
		local dan = world:Login({ name = "Dan" })
		dan.party = 2
		dan:Fire("GROUP_JOINED")
		world:Run(1)
		dan.party = nil
		dan:Fire("GROUP_ROSTER_UPDATE")
		world:Run(20)
		for _, message in ipairs(world.sent) do assert(message.from ~= "Dan", "a party already left was greeted") end
	end)

	-- Fails if one long list is taken to its end first.
	it("a player with a long list does not hold up another's finds", function()
		local ana, cy = { name = "Ana", friends = { Bo = true } }, { name = "Cy", friends = { Bo = true } }
		local bo = { name = "Bo", friends = { Ana = true, Cy = true } }
		world:Login(ana)
		Finds(ana, 3000)
		world:Login(bo)
		world:Run(10)
		world:Login(cy)
		Finds(cy, 400)
		world:Run(40)
		assert(bo:Holds(cy) and not bo:Holds(ana), "Cy's finds waited for the last of Ana's")
	end)

	-- Fails if a message is built past the client's limit, or a find that just fits is left out.
	it("no message is over the client's 255 bytes, and finds of any length arrive", function()
		local ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g" })
		for length = 1, 60 do
			for index = 1, 6 do ana:Find(("s"):rep(length) .. index, ("f"):rep(61 - length) .. index) end
		end
		for index = 1, 300 do ana:Find("v", tostring(index)) end
		world:Run(200)
		Agree(ana, bo)
		local longest = 0
		for _, message in ipairs(world.sent) do longest = math.max(longest, #message.text) end
		assert(longest <= 255 and longest > 250, "the longest message is " .. longest .. " bytes")
	end)

	-- Fails if finds made after a crash take numbers friends already hold: they would never be asked for.
	it("finds made after the finder's crash reach friends who heard what the crash lost", function()
		local ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g" })
		Finds(ana, 5)
		world:Run(10)
		ana:Leave()
		world:Login(ana)
		world:Run(10)
		Finds(ana, 20)
		world:Run(10)
		ana:Leave("crash")
		world:Run(60)
		world:Login(ana)
		Finds(ana, 4)
		world:Run(30)
		Agree(ana, bo)
		-- So many at once that their numbers run ahead of the clock.
		Finds(ana, 500)
		world:Run(60)
		ana:Leave("crash")
		world:Login(ana)
		world:Run(10)
		Finds(ana, 4)
		world:Run(30)
		Agree(ana, bo)
	end)

	-- Fails if what came in is not saved with the number it reached: the rest would be skipped, or all sent again.
	it("a friend who crashes halfway through starts again and ends up with everything", function()
		local ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g" })
		world:Run(10)
		Finds(ana, 400)
		world:Run(6)
		assert(not bo:Holds(ana) and next(bo.got.Alpha), "the crash was not halfway")
		bo:Leave("crash")
		world:Run(30)
		world:Login(bo)
		world:Run(60)
		Agree(ana, bo)
	end)

	-- Fails if the save is not read at login, or a reload has everything sent again.
	it("a reload keeps friends' finds and has none sent again", function()
		local ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g" })
		Finds(ana, 700)
		world:Run(90)
		Agree(ana, bo)
		local pages = world:Count("D")
		bo:Leave()
		world:Login(bo)
		world:Run(60)
		Agree(ana, bo)
		assert.are.equal(pages, world:Count("D"))
	end)

	-- Fails if the save is read in another order than it came in: what one friend saw since would lose to what another saw before.
	it("after a reload the friend heard from last still has the last word", function()
		local bo = { name = "Bo", guild = "g" }
		world:Login(bo)
		local players = {}
		for index = 1, 30 do players["p" .. index] = { last = 1, size = 5, heard = world.epoch - index, "v" .. index .. ":1" } end
		bo.shares.Alpha.db.exchange.players = players
		bo:Leave()
		bo.readings = {}
		world:Login(bo)
		world:Run(10)
		for index = 1, 30 do assert.are.equal("v" .. 31 - index, bo.readings[index]) end
	end)

	-- Fails if the end of a lockdown is not a fresh start, for either side of the find.
	it("finds told or made in a chat lockdown arrive when it ends", function()
		local ana, bo = world:Login({ name = "Ana", friends = { Bo = true } }), world:Login({ name = "Bo", friends = { Ana = true } })
		world:Run(10)
		bo.lockdown = true
		Finds(ana, 3)
		world:Run(20)
		bo:Unlock()
		world:Run(20)
		Agree(ana, bo)
		ana.lockdown = true
		Finds(ana, 3)
		world:Run(20)
		assert(not bo:Holds(ana))
		ana:Unlock()
		world:Run(20)
		Agree(ana, bo)
	end)

	-- Fails if each player who comes out of a lockdown greets the whole guild: a raid does so together, again and again.
	it("a raid that comes out of a lockdown leaves the rest of the guild alone", function()
		local raid = {}
		for index = 1, 5 do raid[index] = world:Login({ name = "Ana" .. index, guild = "g", party = 1, raid = true }) end
		for index = 1, 5 do world:Login({ name = "Bo" .. index, guild = "g" }) end
		world:Run(20)
		for _, player in ipairs(raid) do player.lockdown = true end
		world:Run(10)
		local before = #world.sent
		for _, player in ipairs(raid) do player:Unlock() end
		world:Run(20)
		assert.are.equal(5, #world.sent - before)
	end)

	-- Fails if a reconnect to the chat server is not a fresh start: what was told meanwhile never came.
	it("finds told while the chat server was away arrive when it is back", function()
		local ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g" })
		world:Run(10)
		world.Lose = function() return true end
		Finds(ana, 3)
		world:Run(10)
		world.Lose = function() end
		bo:Fire("CHAT_SERVER_RECONNECTED")
		world:Run(20)
		Agree(ana, bo)
	end)

	-- Fails if new finds wait for someone to be heard from first: one lost hello would then keep two players apart all session.
	it("a new find reaches a guild member whose hello was lost", function()
		local ana = world:Login({ name = "Ana", guild = "g" })
		world.Lose = function(message) return message.text:sub(1, 1) == "H" end
		local bo = world:Login({ name = "Bo", guild = "g" })
		Finds(ana, 30)
		world:Run(20)
		assert(bo:Holds(ana))
	end)

	-- Fails if a gap in the numbers is taken as if nothing were missing.
	it("a find whose message was lost comes with the next one", function()
		local ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g" })
		world:Run(10)
		world.Lose = function(message, to) return message.text:sub(1, 1) == "D" and to == bo end
		Finds(ana, 2)
		world:Run(10)
		assert(not bo:Holds(ana))
		world.Lose = function() end
		Finds(ana, 1)
		world:Run(20)
		Agree(ana, bo)
	end)

	-- Fails if a request that got no answer ends the sync, or holds up everyone else's.
	it("a request that is lost is asked again, and one nobody answers makes way for the next player", function()
		local ana, cy = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Cy", guild = "g" })
		Finds(ana, 100)
		Finds(cy, 100)
		world:Run(20)
		local bo = world:Login({ name = "Bo", guild = "g" })
		local lost = 0
		world.Lose = function(message, to)
			if to == cy and message.text:sub(1, 1) == "G" then return true end
			if to == ana and message.text:sub(1, 1) == "G" and lost < 2 then
				lost = lost + 1
				return true
			end
		end
		world:Run(120)
		assert(lost == 2 and bo:Holds(ana), "Ana's finds did not come after two lost requests")
		assert.are.equal(1, #bo:Log("gave up"))
	end)

	-- Fails if someone who left is asked again: each whisper puts the game's "no player" line in the player's chat.
	it("a player who has left is whispered to once", function()
		local ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g" })
		world:Run(10)
		local whispers = #world.sent
		ana:Say("A" .. ana:ID() .. " " .. ana:Number(60), "GUILD")
		ana:Leave("crash")
		world:Run(120)
		assert.are.equal(2, #world.sent - whispers)
		assert(bo:Log("gave up")[1]:find("reason=gone", 1, true))
	end)

	-- Fails if a find that says something else now is left out, sent as it was, or keeps its old place in a list built before.
	it("finds that changed are sent as they now are", function()
		local ana = world:Login({ name = "Ana", guild = "g" })
		Finds(ana, 100)
		world:Run(10)
		local bo = world:Login({ name = "Bo", guild = "g" })
		world:Run(20)
		local found, before = ana.shares.Alpha.db.found, {}
		for index = #found, 1, -1 do
			local entry = found[index]
			before[index] = entry.source .. ":" .. entry.find
			entry.find = entry.find .. ".1e"
			ana.shares.Alpha.share:Mark(entry)
		end
		local cy = world:Login({ name = "Cy", guild = "g" })
		world:Run(20)
		Agree(ana, bo, cy)
		for _, key in ipairs(before) do assert(not cy.got.Alpha[key], "Cy got a find as it was") end
	end)

	-- Fails if finds that changed push others out of the save for good.
	it("a friend's finds are whole after a reload, however often they changed", function()
		local ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g" })
		Finds(ana, 600)
		world:Run(60)
		local found = ana.shares.Alpha.db.found
		for round = 1, 30 do
			for index = 101, 600 do
				found[index].find = found[index].find:match("^%w+") .. "." .. round
				ana.shares.Alpha.share:Mark(found[index])
			end
			world:Run(600)
			if round % 10 == 0 then
				bo:Leave()
				world:Login(bo)
				world:Run(20)
			end
		end
		bo:Leave()
		world:Login(bo)
		world.Lose = function() return true end
		world:Run(20)
		Agree(ana, bo)
	end)

	-- Fails if an entry the module keeps to itself is sent, or stops those after it.
	it("an entry the module does not share stays at home", function()
		local ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g" })
		world:Run(10)
		for index = 1, 3 do ana:Find(nil, "own" .. index) end
		Finds(ana, 1)
		world:Run(10)
		Agree(ana, bo)
		for _, message in ipairs(world.sent) do assert(not message.text:find("own", 1, true)) end
	end)

	-- Fails if two shares take each other's messages or keep anything in one place.
	it("two addons in one client each share their own finds", function()
		local both = { "Alpha", "Beta" }
		local ana, bo = world:Login({ name = "Ana", guild = "g", addons = both }), world:Login({ name = "Bo", guild = "g", addons = both })
		local cy = world:Login({ name = "Cy", guild = "g", addons = { "Beta" } })
		Finds(ana, 60)
		Finds(ana, 60, "Beta")
		Finds(bo, 1, "Beta")
		world:Run(60)
		assert(bo:Holds(ana) and bo:Holds(ana, "Beta") and ana:Holds(bo, "Beta") and cy:Holds(ana, "Beta") and cy:Holds(bo, "Beta"))
		for _, entry in ipairs(ana.shares.Alpha.db.found) do
			assert(not bo.got.Beta[entry.source .. ":" .. entry.find], "a find of one addon reached the other")
		end
	end)

	-- Fails if a share of another format is read as this one, a find is lost or changed over it, or it is dropped again later; or
	-- finds of one visit are spread over messages, which doubled them on a real save.
	it("a saved share of another format is dropped once, and the player's own finds all go out again", function()
		local found = { { source = "v1", find = "1", rev = 9, price = 5 }, { source = "v2", find = "2", rev = 4 }, { source = "v3", find = "3" } }
		local ana = world:Login({ name = "Ana", guild = "g", saved = { Alpha = { found = World.Copy(found), exchange = { id = "17-3", revision = 9,
			received = { ["18-4"] = 7 } } } } })
		local id = ana:ID()
		world:Run(10)
		ana:Leave()
		world:Login(ana)
		local bo = world:Login({ name = "Bo", guild = "g" })
		world:Run(20)
		Agree(ana, bo)
		assert(id ~= "17-3" and ana:ID() == id and ana.saved.Alpha.exchange.received == nil)
		assert(world.sent[#world.sent].text:find("v3:3;v2:2;v1:1", 1, true), "the finds did not go out in the order they were made")
		for index, entry in ipairs(ana.shares.Alpha.db.found) do
			assert(entry.source == found[index].source and entry.find == found[index].find and entry.price == found[index].price)
		end
	end)

	-- Fails if anything is sent while the player cannot chat, or from the empty copies a newer build's save is held with.
	it("nothing is sent while chat is off or the save is held, and sharing starts when chat is back", function()
		local ana, bo = world:Login({ name = "Ana", guild = "g", chatOff = true }), world:Login({ name = "Bo", guild = "g", savedHeld = "newer" })
		Finds(ana, 3)
		Finds(bo, 3)
		world:Run(30)
		assert.are.equal(0, #world.sent)
		local cy = world:Login({ name = "Cy", guild = "g" })
		world:Run(30)
		ana.chatOff = false
		ana:Fire("CHAT_DISABLED_CHANGED")
		world:Run(30)
		Agree(ana, cy)
	end)

	describe("against messages meant to harm", function()
		local ana, bo, eve
		before_each(function()
			ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g", version = "v1.0.0-beta.1" })
			Finds(ana, 20)
			world:Run(30)
			eve = world:Login({ name = "Eve" })
		end)

		-- Fails if the message is taken: Bo's save must be as it was, and Ana's next find must still arrive.
		for name, row in pairs({
			["a stranger's finds"] = { stranger = true, text = function() return "Deve 0 " .. eve:Number(0) .. " v1:1" end },
			["a number ahead of the server's clock, in another's name"] = { text = function() return "D" .. ana:ID() .. " 0 " .. eve:Number(7200) .. " v1:1" end },
			["a number ahead of the clock said to be held"] = { text = function() return "A" .. ana:ID() .. " " .. eve:Number(7200) end },
			["finds with other characters in them"] = { text = function() return "Deve 0 " .. eve:Number(0) .. " v1:|cffff0000" end },
			["a long ID"] = { text = function() return "D" .. ("e"):rep(40) .. " 0 " .. eve:Number(0) .. " v1:1" end },
			["no message at all"] = { text = function() return "hello" end },
		}) do
			it(name .. " is refused", function()
				if not row.stranger then eve.guild = "g" end
				local before = World.Copy(bo.shares.Alpha.db.exchange.players)
				eve:Say(row.text(), "WHISPER", "Bo")
				world:Run(60)
				assert.are.same(before, bo.shares.Alpha.db.exchange.players)
				assert.are.equal(1, #bo:Log("batch rejected"))
				Finds(ana, 1)
				world:Run(10)
				Agree(ana, bo)
			end)
		end

		-- Fails if one word in another's name has all of that player's finds sent again.
		it("a number below the one held, in another's name, has nothing sent again", function()
			eve.guild = "g"
			world:Run(30)
			local pages = world:Count("D")
			eve:Say("A" .. ana:ID() .. " 1 ", "WHISPER", "Bo")
			world:Run(10)
			bo:Fire("CHAT_SERVER_RECONNECTED")
			world:Run(30)
			assert.are.equal(pages, world:Count("D"))
		end)

		-- Fails if finds take the number after the last instead of the clock's: one claim would then hide all that player finds.
		it("a number claimed in another's name hides none of the finds made once its time has passed", function()
			eve.guild = "g"
			eve:Say("D" .. ana:ID() .. " 0 " .. eve:Number(600) .. " v1:1", "WHISPER", "Bo")
			world:Run(700)
			Finds(ana, 5)
			world:Run(20)
			Agree(ana, bo)
		end)

		-- Fails if one player can fill the save under new IDs or without end under one.
		it("one player takes up no more than their part of the save", function()
			eve.guild = "g"
			for _ = 1, 2 do -- the first time over 64 KB has all of it asked for once more
				for index = 1, 400 do
					local after, reached = eve:Number(index - 1001), eve:Number(index - 1000)
					eve:Say(("Deve1 %s %s v%d:%s"):format(index == 1 and "0" or after, reached, index, ("f"):rep(200)), "WHISPER", "Bo")
				end
				world:Run(1)
			end
			for index = 2, 10 do eve:Say("Deve" .. index .. " 0 " .. eve:Number(0) .. " v1:1", "WHISPER", "Bo") end
			world:Run(10)
			local players, eves = bo.shares.Alpha.db.exchange.players, 0
			assert(#table.concat(players.eve1) > 60000, "Eve's text was not taken")
			for id, player in pairs(players) do
				if id ~= ana:ID() then
					eves = eves + 1
					assert(#table.concat(player) <= 65536 and player.size == #table.concat(player), "over 64 KB of one player's")
				end
			end
			assert.are.equal(3, eves)
			assert(bo:Holds(ana))
		end)

		-- Fails if someone who says they have more, and never sends it, keeps the others from their turn.
		it("a player who promises finds and sends none does not hold up anyone else's", function()
			eve.guild = "g"
			local cy = world:Login({ name = "Cy", guild = "g" })
			for _ = 1, 200 do
				eve:Say("Aeve " .. eve:Number(0), "GUILD")
				world:Run(1)
			end
			assert(cy:Holds(ana))
		end)

		-- Fails if an ID is taken for a field of the share's own.
		it("no ID breaks the reading of the next message", function()
			eve.guild = "g"
			for _, id in ipairs({ "answered", "ids", "count" }) do
				eve:Say("H" .. id .. " 0 ", "GUILD")
				world:Run(5)
			end
			local cy = world:Login({ name = "Cy", guild = "g" })
			world:Run(20)
			assert(cy:Holds(ana))
		end)

		-- Fails if a client can be made to send without end.
		it("hellos without end get an answer every 3 seconds", function()
			eve.guild = "g"
			world:Run(10)
			local before = world:Count("A")
			for _ = 1, 50 do
				eve:Say("Heve 0 ", "WHISPER", "Bo")
				world:Run(0.1)
			end
			world:Run(5)
			assert.are.equal(2, world:Count("A") - before)
		end)
	end)

	-- Fails if a full save drops someone who is here: each would be asked for again as the other was, for as long as both are.
	it("the players heard from longest ago make room, never one heard from this session", function()
		local bo = { name = "Bo", guild = "g" }
		world:Login(bo)
		for index = 1, 49 do bo.shares.Alpha.db.exchange.players["old" .. index] = { last = 1, size = 0, heard = world.epoch - index } end
		bo:Leave()
		for index = 1, 52 do Finds(world:Login({ name = "Ana" .. index, guild = "g" }), 1) end
		world:Run(60)
		world:Login(bo)
		world:Run(200)
		local count = 0
		for id in pairs(bo.shares.Alpha.db.exchange.players) do
			count = count + 1
			assert(not id:find("old", 1, true), "an old one was kept")
		end
		assert.are.equal(50, count)
		local asked = 0
		for _, message in ipairs(world.sent) do
			if message.from == "Bo" and message.text:sub(1, 1) == "G" then asked = asked + 1 end
		end
		assert(asked <= 50, "asked " .. asked .. " times for the finds of 52 players")
	end)

	-- Fails if the finds of someone not heard from in half a year stay in the save for good, or being heard from with nothing new
	-- does not count.
	it("a player not heard from in 180 days is forgotten", function()
		local ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g" })
		Finds(ana, 1)
		world:Run(20)
		local function DaysLater(days, ...)
			for _, player in ipairs(world.players) do
				if player.online then player:Leave() end
			end
			world.epoch = world.epoch + days * 86400
			for _, player in ipairs({ ... }) do world:Login(player) end
			world:Run(10)
			return next(bo.shares.Alpha.db.exchange.players) ~= nil
		end
		assert(DaysLater(179, bo, ana), "forgotten too soon")
		assert(DaysLater(100, bo), "Ana was heard from 100 days ago")
		assert(not DaysLater(100, bo), "Ana was not heard from in 200 days")
	end)

	-- Fails if a number changes on its way, or one the client's own calls refuse is handed on.
	it("whole numbers read back as they were written, up to the client's largest", function()
		local toolkit = world:Login({ name = "Ana" }).shares.Alpha.toolkit
		for _, number in ipairs({ 0, 1, 35, 36, 1001001, 1800000000, 2 ^ 31 - 1 }) do
			assert.are.equal(number, toolkit.FromBase36(toolkit.Base36(number)))
		end
		for _, text in ipairs({ "", "zzzzzz", "10000000", "-1", "1.5" }) do assert.is_nil(toolkit.FromBase36(text)) end
		assert.is_nil(toolkit.FromBase36(nil))
	end)

	describe("for the module's chat lines", function()
		-- Fails if finds read again at login, or already held, are said to be new.
		it("counts each find of friends once, and none again after a reload", function()
			local ana, bo = world:Login({ name = "Ana", guild = "g" }), world:Login({ name = "Bo", guild = "g" })
			Finds(ana, 5)
			ana:Find("t1", "1")
			ana:Find("t1", "2")
			world:Run(20)
			assert.are.same({ 7, 2, false }, { bo.shares.Alpha.share:News() })
			assert.are.same({ 0, 0, false }, { bo.shares.Alpha.share:News() })
			bo:Leave()
			world:Login(bo)
			world:Run(20)
			assert(bo:Holds(ana))
			assert.are.equal(0, (bo.shares.Alpha.share:News()))
		end)

		-- Fails if the module redraws for each message, or is never told.
		it("the module hears once that a player's finds came in, and once at login", function()
			local ana = world:Login({ name = "Ana", guild = "g" })
			Finds(ana, 400)
			local bo = world:Login({ name = "Bo", guild = "g" })
			world:Run(40)
			assert(bo:Holds(ana))
			assert.are.equal(1, bo.changed)
			bo:Leave()
			world:Login(bo)
			world:Run(20)
			assert.are.equal(1, bo.changed)
		end)

		-- Fails if versions compare as text, or the line would come more than once a session.
		for _, row in ipairs({ { "v1.0.1", "v1.0.0", true }, { "v1.0.0", "v1.0.0-beta.2", true }, { "v1.0.0-beta.10", "v1.0.0-beta.9", true },
			{ "v1.0.0-beta.2", "v1.0.0", false }, { "v0.9.9", "v1.0.0", false }, { "working", "v1.0.0", false }, { "v2.0.0", "working", false } }) do
			it(("a friend on %s %s news to a player on %s"):format(row[1], row[3] and "is" or "is no", row[2]), function()
				world:Login({ name = "Ana", guild = "g", version = row[1] })
				local bo = world:Login({ name = "Bo", guild = "g", version = row[2] })
				world:Run(10)
				assert.are.equal(row[3], (select(3, bo.shares.Alpha.share:News())))
				world:Login({ name = "Cy", guild = "g", version = row[1] })
				world:Run(10)
				assert.is_false((select(3, bo.shares.Alpha.share:News())))
			end)
		end
	end)

	-- Fails if a player's log lacks what is needed to see why finds did not come, a failure that repeats fills it, or it names
	-- another player.
	for kind, version in pairs({ working = "abc1234", beta = "v1.0.0-beta.1", release = "v1.0.0" }) do
		it("a " .. kind .. " build's log has the session, and each failure once", function()
			local bo = world:Login({ name = "Bo", guild = "g" })
			Finds(bo, 5)
			world:Run(20)
			local ana = world:Login({ name = "Ana", guild = "g", version = version })
			world:Run(20)
			ana.refused = true
			for _ = 1, 3 do
				Finds(ana, 1)
				world:Run(10)
			end
			bo:Say("hello", "GUILD")
			world:Run(1)
			ana:Leave()
			assert.are.equal(1, #ana:Log("send failed"))
			assert.are.equal(kind == "release" and 0 or 1, #ana:Log("batch rejected"))
			assert.are.equal(kind == "working" and 1 or 0, #ana:Log("synced"))
			local session = ana:Log("session")
			assert.are.equal(1, #session)
			for _, count in ipairs({ "open=true", "met=1", "players=1", "finds=5", "refused=1", "gave_up=0", "send_failed=3" }) do
				assert(session[1]:find(count, 1, true), "no " .. count .. " in " .. session[1])
			end
			for _, line in ipairs(ana:Log("")) do assert(kind == "working" or not line:find("name=Bo", 1, true), line) end
		end)
	end
end)
