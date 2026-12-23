-- Several players in one Lua state for the sharing specs: each has its own globals and its own copy of the real core, work
-- file and sharing file; the clock, the chat server and ChatThrottleLib are stand-ins.
--   local World = dofile("tests/shareworld.lua")
--   local world = World.New()
--   local ana = world:Login({ name = "Ana", guild = "g" })
--   ana:Find("v1", "2") world:Run(30)
-- A player table is kept across logins: guild, party, raid, battleground, friends (a set of names, of Battle.net with
-- battleNet), away (why no whisper reaches them from Battle.net: "game", "project", "realm" or "faction", or "unknown" when the
-- client does not say), noFriendList (the client never has it), saved (its saved variables), addons (names, one by default),
-- version, chatOff, lockdown, hidden (a text the client gives as a secret value).
local LIBRARY = os.getenv("JBT_LIBRARY") or "JigBoltgripToolkit.lua"
local WORK = os.getenv("JBT_WORK") or "Work.lua"
local SHARE = os.getenv("JBT_SHARE") or "Share.lua"
local LIBSTUB = os.getenv("JBT_LIBSTUB") or "tests/LibStub.lua"

local G = getfenv(0)
local STANDARD = "assert collectgarbage debug dofile error getfenv getmetatable io ipairs loadstring math next os pairs pcall print rawequal "
	.. "rawget rawset select setfenv setmetatable string table tonumber tostring type unpack xpcall"
local LATENCY, REALM = 0.3, "-Home"

local files = {}
local function Read(path)
	if not files[path] then
		local file = assert(io.open(path))
		files[path] = file:read("*a")
		file:close()
	end
	return files[path]
end
local strings = dofile("tests/globalstrings.lua")

local function Copy(value)
	if type(value) ~= "table" then return value end
	local copy = {}
	for key, item in pairs(value) do copy[key] = Copy(item) end
	return copy
end

local Player, World = {}, {}
Player.__index, World.__index = Player, World
World.Copy = Copy

function World.New()
	-- sent: every message that left a client, { from, prefix, text, channel, target }. Lose(message, to) true drops it on
	-- its way to one player. listLate: the seconds before the others' friend lists show that a player logged in.
	return setmetatable({ now = 1000, epoch = 1800000000, listLate = 0, queue = {}, players = {}, sent = {}, Lose = function() end }, World)
end

function World:At(delay, fn, player)
	table.insert(self.queue, { at = self.now + delay, fn = fn, player = player, session = player and player.session })
end

-- Time passes in frames of a tenth of a second.
function World:Run(seconds)
	for _ = 1, math.floor(seconds * 10 + 0.5) do
		self.now = self.now + 0.1
		local due, later = {}, {}
		for _, entry in ipairs(self.queue) do table.insert(entry.at <= self.now and due or later, entry) end
		self.queue = later
		for _, entry in ipairs(due) do
			if not entry.player or entry.player.online and entry.player.session == entry.session then entry.fn() end
		end
		for _, player in ipairs(self.players) do
			for _, frame in ipairs(player.online and player.frames or {}) do
				if frame.shown and frame.scripts.OnUpdate then frame.scripts.OnUpdate(frame, 0.1) end
			end
		end
	end
end

local function Hears(player, from, channel, target)
	if channel == "WHISPER" then return player.name == target end
	if channel == "GUILD" then return player.guild and player.guild == from.guild end
	if channel == "INSTANCE_CHAT" then return player.battleground and player.battleground == from.battleground end
	return player.party and player.party == from.party and (channel == "RAID") == (from.raid == true)
end

-- The server: hands a message to whoever the channel reaches, the sender among them, and tells a whisperer who is not there.
function World:Send(from, prefix, text, channel, target)
	local message = { from = from.name, prefix = prefix, text = text, channel = channel, target = target, at = self.now }
	table.insert(self.sent, message)
	local reached = false
	for _, player in ipairs(self.players) do
		if player.online and Hears(player, from, channel, target) then
			reached = true
			if not self.Lose(message, player) then
				self:At(LATENCY, function()
					if player.prefixes[prefix] and not player.lockdown then player:Fire("CHAT_MSG_ADDON", prefix, text, channel, from.name .. REALM) end
				end, player)
			end
		end
	end
	if channel == "WHISPER" and not reached then
		self:At(LATENCY, function() from:Fire("CHAT_MSG_SYSTEM", strings.ERR_CHAT_PLAYER_NOT_FOUND_S:format(target)) end, from)
	end
end

function World:Count(kind, channel)
	local count = 0
	for _, message in ipairs(self.sent) do
		if message.text:sub(1, 1) == kind and (not channel or message.channel == channel) then count = count + 1 end
	end
	return count
end

-- Everyone else's client hears that one player came or went.
function World:Changed(who)
	for _, player in ipairs(self.players) do
		if player.online and player ~= who then
			if player.guild then player:Fire("GUILD_ROSTER_UPDATE") end
			if player.party then player:Fire("GROUP_ROSTER_UPDATE") end
			-- The place is of the friend who changed, then.
			if player.friends then player:Fire(player.battleNet and "BN_FRIEND_INFO_CHANGED" or "FRIENDLIST_UPDATE", 1) end
		end
	end
end

function World:Login(player)
	if not player.world then
		setmetatable(player, Player)
		player.world, player.session, player.saved = self, 0, player.saved or {}
		table.insert(self.players, player)
	end
	player:Start()
	player.listedAt = self.now + self.listLate
	self:Changed(player)
	if self.listLate > 0 then self:At(self.listLate + 0.1, function() self:Changed(player) end, player) end
	return player
end

-- Whether a friend list shows this player online.
function World:Listed(name)
	local player = self:Named(name)
	return player.online and self.now >= player.listedAt or false
end

function Player:Fire(event, ...)
	for _, frame in ipairs(self.frames) do
		local handler = frame.events[event] and frame.scripts.OnEvent
		if handler then handler(frame, event, ...) end
	end
end

local function Client(player)
	local world, env = player.world, {}
	for name in STANDARD:gmatch("%a+") do env[name] = G[name] end
	env._G = env
	local client = setfenv(assert(loadstring(Read("tests/stubs.lua"), "@tests/stubs.lua")), env)()
	client.GlobalStrings = function() return strings end
	local function Load(path, ...) return setfenv(assert(loadstring(Read(path), "@" .. path)), env)(...) end
	local no, yes = function() return false end, function() return true end
	env.CreateFrame = function()
		local frame = { events = {}, scripts = {}, shown = true }
		function frame:RegisterEvent(event) self.events[event] = true end
		frame.RegisterUnitEvent = frame.RegisterEvent
		function frame:SetScript(name, handler) self.scripts[name] = handler end
		function frame:Show() self.shown = true end
		function frame:Hide() self.shown = false end
		table.insert(player.frames, frame)
		return frame
	end
	env.GetTime, env.GetServerTime = function() return world.now end, function() return world.epoch + math.floor(world.now) end
	env.debugprofilestop = function() return 0 end
	env.C_Timer = { After = function(delay, fn) world:At(delay, fn, player) end, NewTimer = function(delay, fn)
		local timer = { Cancel = function(timer) timer.cancelled = true end }
		world:At(delay, function() if not timer.cancelled then fn() end end, player)
		return timer
	end }
	env.IsLoggedIn, env.UnitName = yes, function() return player.name end
	env.Ambiguate = function(name) return (name:gsub("%" .. REALM .. "$", "")) end
	env.issecretvalue = function(value) return value ~= nil and value == player.hidden end
	local function Named(name) return world:Named(name) end
	local HOME, BATTLEGROUND = 1, 2
	local function Grouped(name, category, raid)
		local other = Named(name)
		return category ~= BATTLEGROUND and (player.raid or false) == raid and player.party and other.party == player.party
			or category ~= HOME and player.battleground and other.battleground == player.battleground
	end
	env.UnitInParty = function(name, category) return Grouped(name, category, false) or false end
	env.UnitInRaid = function(name, category) return Grouped(name, category, true) and 1 or nil end
	env.LE_PARTY_CATEGORY_HOME, env.LE_PARTY_CATEGORY_INSTANCE = HOME, BATTLEGROUND
	-- With no category given, either group counts.
	env.IsInGroup = function(category)
		return category ~= BATTLEGROUND and player.party ~= nil or category ~= HOME and player.battleground ~= nil
	end
	env.IsInRaid = function(category)
		return category ~= BATTLEGROUND and player.raid == true or category ~= HOME and player.battleground ~= nil
	end
	-- The guild's roster comes a second after it is asked for.
	local roster = false
	env.IsInGuild, env.GetNumGuildMembers = function() return player.guild ~= nil end, function() return player.guild and roster and 1 or 0 end
	env.C_GuildInfo = { MemberExistsByName = function(name) return roster and Named(name).guild == player.guild end, GuildRoster = function()
		world:At(1, function()
			roster = true
			player:Fire("GUILD_ROSTER_UPDATE")
		end, player)
	end }
	-- In the client's order: those online first (Blizzard_FriendsFrame/Camelot/FriendsFrame.lua, FriendsList_Update).
	local function Friends()
		local list = {}
		for name in pairs(player.friends or {}) do list[#list + 1] = name end
		table.sort(list, function(a, b)
			local first, second = world:Listed(a), world:Listed(b)
			if first ~= second then return first end
			return a < b
		end)
		return list
	end
	-- The list comes once it is asked for.
	local listed = false
	env.C_FriendList = { ShowFriends = function()
			world:At(0.5, function()
				listed = not player.noFriendList
				player:Fire("FRIENDLIST_UPDATE")
			end, player)
		end, GetNumFriends = function()
			if not listed then return end
			return player.battleNet and 0 or #Friends()
		end,
		GetFriendInfoByIndex = function(index) return { name = Friends()[index], connected = world:Listed(Friends()[index]) } end }
	env.BNET_CLIENT_WOW, env.WOW_PROJECT_ID = "WoW", 1
	env.BNGetNumFriends = function() return player.battleNet and #Friends() or 0 end
	env.C_BattleNet = { GetFriendNumGameAccounts = function() return 1 end,
		IsGameAccountOnSameRealm = function(account)
			local away = Named(Friends()[account]).away
			assert(away ~= "unknown", "refused")
			return away ~= "realm"
		end,
		GetFriendGameAccountInfo = function(index)
			local name = Friends()[index]
			local away = Named(name).away
			return { isOnline = world:Listed(name), clientProgram = away == "game" and "D4" or "WoW", wowProjectID = away == "project" and 2 or 1,
				characterName = name, factionName = away == "faction" and "Horde" or "Alliance", gameAccountID = index }
		end }
	env.C_SocialRestrictions = { IsChatDisabled = function() return player.chatOff == true end, IsMuted = no, IsAgeVerificationRestricted = no,
		IsAgeVerificationRestrictedMinor = no, CanSendChat = yes, CanReceiveChat = yes }
	env.IsTrialAccount, env.IsVeteranTrialAccount = no, no
	env.Enum.AddOnRestrictionType, env.Enum.AddOnRestrictionState = { Combat = 0, Chat = 5 }, { Inactive = 0, Active = 2 }
	env.C_ChatInfo = { InChatMessagingLockdown = function() return player.lockdown == true end,
		RegisterAddonMessagePrefix = function(prefix) player.prefixes[prefix] = true end }
	env.C_AddOns = { IsAddOnLoaded = no, GetAddOnMetadata = function(addon, field)
		return field == "Title" and addon or field == "Version" and (player.version or "v1.0.0") or nil
	end }
	-- One message at a time, as the real one hands them on; a message past the client's limit is an error there too.
	env.ChatThrottleLib = { SendAddonMessage = function(_, _, prefix, text, channel, target, _, done)
		assert(#text <= 255, "a message of " .. #text .. " bytes")
		player.leaves = math.max(player.leaves or 0, world.now) + 0.1
		world:At(player.leaves - world.now, function()
			local sent = not (player.lockdown or player.refused)
			if sent then world:Send(player, prefix, text, channel, target) end
			done(nil, sent, sent and 0 or 11)
		end, player)
	end }
	Load(LIBSTUB)
	return env, Load
end

function World:Named(name)
	for _, player in ipairs(self.players) do
		if player.name == name then return player end
	end
	return {}
end

-- The addons load, each with its saved variables, and the player enters the world. A module's finds are { source, find }
-- pairs in its saved variables, one with no source kept to itself. Alpha's come with their source as the context, another
-- addon's with none. What it read of others' is in player.got[addon], as
-- "source:find" = times read; a trainer's are counted apart. player.changed counts the calls of spec.changed, and
-- player.readings, a table a spec sets, lists the sources in the order they were read.
function Player:Start()
	self.session, self.online, self.frames, self.prefixes = self.session + 1, true, {}, {}
	self.leaves, self.got, self.shares, self.changed = 0, {}, {}, 0
	local env, Load = Client(self)
	Load(LIBRARY)
	for _, addon in ipairs(self.addons or { "Alpha" }) do
		local ns, db, got = {}, Copy(self.saved[addon]) or { found = {} }, {}
		Load(WORK, addon, ns)
		Load(SHARE, addon, ns)
		self.got[addon] = got
		local module = ns.toolkit:NewModule(addon)
		module.savedHeld = self.savedHeld
		self.core = env.LibStub("JigBoltgripToolkit-2.0")
		self.core:StartLog(module, db)
		local share = ns.toolkit:NewShare(module, { format = self.format or 1,
			write = function(entry, context) return entry.source and (addon == "Alpha" and context or entry.source), entry.find end,
			read = function(source, finds)
				local new, apart = 0, 0
				if self.readings then self.readings[#self.readings + 1] = source end
				for _, find in ipairs(finds) do
					local key = source .. ":" .. find
					if not got[key] then new, apart = new + 1, apart + (source:find("^t") and 1 or 0) end
					got[key] = (got[key] or 0) + 1
				end
				if new == 0 then return false end
				return true, new, apart
			end,
			changed = function() self.changed = self.changed + 1 end })
		self.shares[addon] = { share = share, db = db, toolkit = ns.toolkit }
		share:Load(db, function(add) for _, entry in ipairs(db.found) do add(entry, addon == "Alpha" and entry.source or nil) end end)
	end
	self:Fire("PLAYER_ENTERING_WORLD", true, false)
end

function Player:Find(source, find, addon)
	local own = self.shares[addon or "Alpha"]
	local context = own == self.shares.Alpha and source or nil
	local entry = { source = source, find = find }
	table.insert(own.db.found, entry)
	own.share:Mark(entry, context)
end

-- Whether this player holds every find of another's, and which one not.
function Player:Holds(other, addon)
	addon = addon or "Alpha"
	for _, entry in ipairs(other.shares[addon].db.found) do
		local key = entry.source and entry.source .. ":" .. entry.find
		if key and not self.got[addon][key] then return false, key end
	end
	return true
end

-- This player's ID, and a number so many seconds ahead of the server's clock, as messages hold them.
function Player:ID() return self.shares.Alpha.db.exchange.id end
function Player:Number(ahead) return self.shares.Alpha.toolkit.Base36(self.world.epoch + math.floor(self.world.now) + ahead) end

-- The lines of the module's log that name an event of the share's.
function Player:Log(event)
	local lines = {}
	for _, line in ipairs(self.core.logs.Alpha.lines) do
		if line:find("share " .. event, 1, true) then lines[#lines + 1] = line end
	end
	return lines
end

-- Logging out and reloading save; a crash does not.
function Player:Leave(crash)
	if not crash then
		self:Fire("PLAYER_LOGOUT")
		for addon, own in pairs(self.shares) do self.saved[addon] = Copy(own.db) end
	end
	self.online = false
	self.world:Changed(self)
end

function Player:Unlock()
	self.lockdown = false
	self:Fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 0)
end

-- A message as another copy of the addon, or someone who writes their own, would send it.
function Player:Say(text, channel, target)
	self.world:Send(self, self.shares.Alpha.share.prefix, text, channel, target)
end

return World
