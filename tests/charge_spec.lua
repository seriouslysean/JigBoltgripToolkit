-- Whose work the game counts: the kit runs a module's delayed work and hears its events from frames made as the addon
-- loads. The stand-in client follows what the game did on the Deck (build 71346, 2026-12-12, docs/decisions/0119): a frame
-- or a timer belongs to the path that made it, an event or a hook to the path that set it off, and an OnUpdate to its frame.
--   busted        (JBT_LIBRARY defaults to JigBoltgripToolkit.lua, JBT_WORK to Work.lua)
local LIBRARY = os.getenv("JBT_LIBRARY") or "JigBoltgripToolkit.lua"
local WORK = os.getenv("JBT_WORK") or "Work.lua"

local function Read(path)
	local file = assert(io.open(path))
	local text = file:read("*a")
	file:close()
	return text
end

describe("the game charges a module's work to its own addon", function()
	local G, owner, frames, timers, clock, loggedIn, ran

	local function As(name, fn, ...)
		local before = owner
		owner = name
		local ok, problem = pcall(fn, ...)
		owner = before
		return ok, problem
	end
	-- One frame of the game: its timers, then the shown frames' OnUpdate.
	local function Frame(seconds)
		clock = clock + (seconds or 0.01)
		local due = timers
		timers = {}
		for _, timer in ipairs(due) do
			if not timer.cancelled then
				if timer.at <= clock then As(timer.owner, timer.fn) else timers[#timers + 1] = timer end
			end
		end
		for _, frame in ipairs(frames) do
			if frame.shown and frame.scripts.OnUpdate then As(frame.owner, frame.scripts.OnUpdate, frame, seconds) end
		end
	end
	local function Work(name)
		return function() ran[#ran + 1] = (name or "work") .. ":" .. tostring(owner) end
	end

	local toolkit, module
	before_each(function()
		owner, frames, timers, clock, loggedIn, ran = nil, {}, {}, 1000, false, {}
		G = setmetatable({}, { __index = _G })
		G._G = G
		local function AddTimer(delay, fn)
			local timer = { at = clock + delay, fn = fn, owner = owner }
			function timer:Cancel() self.cancelled = true end
			timers[#timers + 1] = timer
			return timer
		end
		G.C_Timer = { After = AddTimer, NewTimer = AddTimer }
		G.CreateFrame = function()
			local frame = { owner = owner, scripts = {}, events = {}, shown = true }
			function frame:SetScript(name, fn) self.scripts[name] = fn end
			function frame:RegisterEvent(event) self.events[event] = true end
			function frame:UnregisterEvent(event) self.events[event] = nil end
			function frame:UnregisterAllEvents() self.events = {} end
			function frame:Show() self.shown = true end
			function frame:Hide() self.shown = false end
			frames[#frames + 1] = frame
			return frame
		end
		G.IsLoggedIn = function() return loggedIn end
		G.GetTime = function() return clock end
		G.debugprofilestop = function() return 0 end
		G.GetServerTime = function() return 1700000000 end
		G.SlashCmdList = {}
		G.EventUtil = { ContinueOnPlayerLogin = function() end, ContinueOnAddOnLoaded = function() end }
		G.C_AddOns = { GetAddOnMetadata = function() end }
		local function Run(path, ...)
			local chunk = assert(loadstring(Read(path), path))
			setfenv(chunk, G)
			return chunk(...)
		end
		local libstub = assert(loadfile("tests/LibStub.lua"))
		setfenv(libstub, G)
		libstub()
		local ns = {}
		assert(As("Mod", function()
			Run(LIBRARY)
			Run(WORK, "Mod", ns)
		end))
		toolkit, module = ns.toolkit, { addon = "Mod", title = "Mod" }
	end)

	-- Fails if a burst runs the work once each (Deck: 134 row refreshes in one login frame, 42 ms), or never again after it.
	it("a burst of calls runs the work once, and a later call runs it again", function()
		local refresh = toolkit:Coalesce(module, Work())
		for _ = 1, 134 do refresh() end
		Frame()
		Frame()
		assert.equal(1, #ran)
		refresh()
		Frame()
		assert.equal(2, #ran)
	end)

	for _, case in ipairs({ { path = "Other", what = "another addon's work" }, { what = "Blizzard's code, which the game counts for nobody" } }) do
		it("work put off during " .. case.what .. " is the module's own", function()
			local soon = toolkit:Coalesce(module, Work("soon"))
			local quiet = toolkit:Coalesce(module, Work("quiet"), 1, "quiet", 5)
			As(case.path, function() soon() quiet() end)
			Frame()
			Frame(1)
			assert.same({ "soon:Mod", "quiet:Mod" }, ran)
		end)
	end

	it("a module that starts at login hears the game's events on frames of its own", function()
		loggedIn = true
		local frame
		As(nil, function() frame = toolkit:EventFrame(module, { BAG_UPDATE = Work() }) end)
		assert.equal("Mod", frame.owner)
		assert.is_true(frame.events.BAG_UPDATE)
		-- Every frame handed out is another one, and a fifth is still a frame.
		local seen = { [frame] = true }
		for _ = 1, 4 do
			local other = toolkit:EventFrame(module, { BAG_UPDATE = Work() })
			assert.is_nil(seen[other])
			seen[other] = true
		end
	end)

	it("a run called off between its timer and its frame does not happen, and a call in between adds no second run", function()
		local call, cancel = toolkit:Coalesce(module, Work(), 1, "quiet", 5)
		call()
		clock = clock + 1
		As("Mod", timers[1].fn)
		timers = {}
		call()
		assert.equal(0, #timers)
		cancel()
		Frame()
		assert.equal(0, #ran)
		call()
		Frame(1)
		assert.equal(1, #ran)
	end)

	it("an error in one piece of work leaves the others to run, and the frame stops after them", function()
		local bad = toolkit:Coalesce(module, function() error("boom") end)
		local good = toolkit:Coalesce(module, Work())
		bad()
		good()
		Frame()
		Frame()
		assert.equal(1, #ran)
		for _, frame in ipairs(frames) do
			assert.is_true(not (frame.shown and frame.scripts.OnUpdate), "a frame still runs every frame")
		end
	end)
end)
