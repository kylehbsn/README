--!strict
-- How player saves are loaded and written, with session locking.
-- No Roblox services here: the real data store is passed in as `backend`,
-- so the tests can use a fake one and check every failure case.
--
-- Safety rules:
--   * A save is only ever written by the server that holds its lock.
--   * If loading fails for any reason, nothing is written (so an old save is
--     never replaced by blank data) and the caller is told why.
--   * Saves from a newer game version are never touched.

local Config = require("./Config")
local Economy = require("./Economy")

export type Backend = {
	-- Like DataStore:UpdateAsync. `transform` gets the current value and returns
	-- the new value, or nil to cancel. It may be called more than once.
	-- Returns false and a message if the data store had an error.
	update: (key: string, transform: (old: any) -> any) -> (boolean, string?),
}

export type Deps = {
	backend: Backend,
	jobId: string, -- this server's id
	now: () -> number, -- seconds (os.time)
	wait: (seconds: number) -> (),
}

export type LoadResult = {
	ok: boolean,
	reason: string?, -- "locked" | "error" | "corrupt" | "newer"
	state: Economy.State?,
	isNew: boolean?,
}

local SaveLogic = {}
SaveLogic.__index = SaveLogic

export type Saver = typeof(setmetatable({} :: { deps: Deps }, SaveLogic))

function SaveLogic.new(deps: Deps): Saver
	return setmetatable({ deps = deps }, SaveLogic)
end

-- State -> plain table that a data store can hold (no sets, only lists).
function SaveLogic.serialize(state: Economy.State): { [string]: any }
	local owned = {}
	for _, u in Config.Upgrades do
		if state.owned[u.id] then
			table.insert(owned, u.id)
		end
	end
	local goals = {}
	for _, g in Config.Goals.List do
		if state.goals[g.id] then
			table.insert(goals, g.id)
		end
	end
	local items = {}
	for key, on in state.look.items do
		if on then
			table.insert(items, key)
		end
	end
	table.sort(items)
	return {
		cash = math.floor(state.cash),
		till = math.floor(state.till),
		owned = owned,
		branches = state.branches,
		totalEarned = math.floor(state.totalEarned),
		stats = {
			upgradesBought = state.stats.upgradesBought,
			playSeconds = math.floor(state.stats.playSeconds),
			joins = state.stats.joins,
			gullsShooed = state.stats.gullsShooed,
			vipsServed = state.stats.vipsServed,
			tutorialDone = state.stats.tutorialDone,
			perfectFries = state.stats.perfectFries,
			likes = state.stats.likes,
		},
		settings = { music = state.settings.music, sound = state.settings.sound },
		daily = { lastDay = state.daily.lastDay, streak = state.daily.streak },
		receipts = table.clone(state.receipts),
		goals = goals,
		lastSeen = math.floor(state.lastSeen),
		look = {
			tiles = state.look.tiles,
			floor = state.look.floor,
			awning = state.look.awning,
			items = items,
		},
		likesGiven = { day = state.likesGiven.day, ids = table.clone(state.likesGiven.ids) },
		rating = math.floor(state.rating * 100 + 0.5) / 100,
	}
end

local function num(v: any, default: number): number
	if type(v) == "number" and v == v and v >= 0 and v < math.huge then
		return v
	end
	return default
end

local function bool(v: any, default: boolean): boolean
	if type(v) == "boolean" then
		return v
	end
	return default
end

-- Plain table -> State. Anything missing or odd falls back to a safe default.
function SaveLogic.deserialize(data: { [string]: any }): Economy.State
	local state = Economy.newState()
	state.cash = num(data.cash, state.cash)
	state.till = num(data.till, 0)
	state.branches = math.floor(num(data.branches, 0))
	state.totalEarned = num(data.totalEarned, 0)
	if type(data.owned) == "table" then
		for _, id in data.owned do
			if type(id) == "string" and Economy.getUpgrade(id) then
				state.owned[id] = true
			end
		end
	end
	-- Upgrades added to a stage after a player had already moved past it
	-- come free, so nobody misses out on them.
	local passed: { [string]: boolean } = {}
	for _, u in Config.Upgrades do
		if u.kind == "stage" and state.owned[u.id] then
			passed[u.stage] = true
		end
	end
	for _, u in Config.Upgrades do
		if passed[u.stage] then
			state.owned[u.id] = true
		end
	end
	local stats: { [string]: any } = if type(data.stats) == "table" then data.stats :: any else {}
	state.stats.upgradesBought = math.floor(num(stats.upgradesBought, 0))
	state.stats.playSeconds = num(stats.playSeconds, 0)
	state.stats.joins = math.floor(num(stats.joins, 0))
	state.stats.gullsShooed = math.floor(num(stats.gullsShooed, 0))
	state.stats.vipsServed = math.floor(num(stats.vipsServed, 0))
	state.stats.tutorialDone = bool(stats.tutorialDone, false)
	state.stats.perfectFries = math.floor(num(stats.perfectFries, 0))
	state.stats.likes = math.floor(num(stats.likes, 0))
	state.lastSeen = num(data.lastSeen, 0)
	state.rating = math.clamp(num(data.rating, Config.Rating.Start), 1, 5)
	local look: { [string]: any } = if type(data.look) == "table" then data.look :: any else {}
	for _, slot in { "tiles", "floor", "awning" } do
		if type(look[slot]) == "string" and #look[slot] <= 30 then
			(state.look :: any)[slot] = look[slot]
		end
	end
	if type(look.items) == "table" then
		for _, key in look.items do
			if type(key) == "string" and #key <= 30 then
				state.look.items[key] = true
			end
		end
	end
	local given: { [string]: any } = if type(data.likesGiven) == "table" then data.likesGiven :: any else {}
	if type(given.day) == "number" and given.day == given.day and type(given.ids) == "table" then
		state.likesGiven.day = math.floor(given.day)
		for _, id in given.ids do
			if type(id) == "number" and #state.likesGiven.ids < 50 then
				table.insert(state.likesGiven.ids, id)
			end
		end
	end
	local daily: { [string]: any } = if type(data.daily) == "table" then data.daily :: any else {}
	state.daily.lastDay = if type(daily.lastDay) == "number" and daily.lastDay == daily.lastDay
		then math.floor(daily.lastDay)
		else -1
	state.daily.streak = math.floor(num(daily.streak, 0))
	if type(data.receipts) == "table" then
		for _, id in data.receipts do
			if type(id) == "string" then
				table.insert(state.receipts, id)
			end
		end
	end
	if type(data.goals) == "table" then
		for _, id in data.goals do
			if type(id) == "string" then
				state.goals[id] = true
			end
		end
	end
	local settings: { [string]: any } = if type(data.settings) == "table" then data.settings :: any else {}
	state.settings.music = bool(settings.music, true)
	state.settings.sound = bool(settings.sound, true)
	return state
end

-- Bring an older save up to date. Add a step here whenever DataVersion goes up.
function SaveLogic.migrate(record: { [string]: any }): { [string]: any }
	local data = table.clone(record.data)
	record.data = data
	if record.version < 2 then
		-- v2 added the daily reward and tutorial. Anyone who had already
		-- played has seen the basics, so skip the tutorial for them.
		data.daily = { lastDay = -1, streak = 0 }
		data.stats = if type(data.stats) == "table" then table.clone(data.stats) else {}
		data.stats.tutorialDone = true
		data.stats.gullsShooed = 0
		record.version = 2
	end
	if record.version < 3 then
		-- v3 remembers developer product receipts
		data.receipts = {}
		record.version = 3
	end
	if record.version < 4 then
		-- v4 adds VIP customers and goals
		data.stats = if type(data.stats) == "table" then table.clone(data.stats) else {}
		data.stats.vipsServed = 0
		data.goals = {}
		record.version = 4
	end
	if record.version < 5 then
		-- v5 adds cooking, likes, decorating and offline earnings: all start
		-- empty (deserialize fills in the defaults), so nothing to change
		record.version = 5
	end
	record.version = Config.Save.DataVersion
	return record
end

local function lockedByOther(old: any, jobId: string, now: number): boolean
	local lock = old.lock
	return type(lock) == "table"
		and lock.jobId ~= jobId
		and type(lock.time) == "number"
		and now - lock.time < Config.Save.LockExpirySeconds
end

-- Call the backend, retrying data store errors. Returns ok, error message.
local function updateWithRetry(self: Saver, key: string, transform: (any) -> any): (boolean, string?)
	local lastErr: string? = nil
	for attempt = 1, Config.Save.ErrorRetries do
		local ok, err = self.deps.backend.update(key, transform)
		if ok then
			return true, nil
		end
		lastErr = err
		if attempt < Config.Save.ErrorRetries then
			self.deps.wait(Config.Save.ErrorRetrySeconds * attempt)
		end
	end
	return false, lastErr
end

-- Load a save and take its lock. Never writes anything unless loading worked.
function SaveLogic.load(self: Saver, key: string): LoadResult
	local deps = self.deps
	for attempt = 1, Config.Save.LoadAttempts do
		local outcome = "error"
		local loaded: Economy.State? = nil
		local isNew = false
		local ok = updateWithRetry(self, key, function(old: any): any
			local now = deps.now()
			isNew = false
			if old == nil then
				isNew = true
				loaded = Economy.newState()
				outcome = "ok"
				return {
					version = Config.Save.DataVersion,
					data = SaveLogic.serialize(loaded :: Economy.State),
					lock = { jobId = deps.jobId, time = now },
					savedAt = now,
				}
			end
			if type(old) ~= "table" or type(old.version) ~= "number" or type(old.data) ~= "table" then
				outcome = "corrupt"
				return nil
			end
			if old.version > Config.Save.DataVersion then
				outcome = "newer"
				return nil
			end
			if lockedByOther(old, deps.jobId, now) then
				outcome = "locked"
				return nil
			end
			local record = SaveLogic.migrate(table.clone(old))
			loaded = SaveLogic.deserialize(record.data)
			record.lock = { jobId = deps.jobId, time = now }
			outcome = "ok"
			return record
		end)
		if not ok then
			return { ok = false, reason = "error" }
		end
		if outcome == "ok" then
			return { ok = true, state = loaded, isNew = isNew }
		end
		if outcome ~= "locked" then
			return { ok = false, reason = outcome }
		end
		if attempt < Config.Save.LoadAttempts then
			deps.wait(Config.Save.LockRetrySeconds)
		end
	end
	return { ok = false, reason = "locked" }
end

-- Write the save. release = true also lets go of the lock (leaving or shutdown).
-- Returns false and "lost-lock" if another server owns the save now, or
-- "error" if the data store kept failing.
function SaveLogic.save(self: Saver, key: string, state: Economy.State, release: boolean): (boolean, string?)
	local deps = self.deps
	local lost = false
	local ok = updateWithRetry(self, key, function(old: any): any
		local now = deps.now()
		lost = false
		if type(old) == "table" then
			if lockedByOther(old, deps.jobId, now) then
				lost = true
				return nil
			end
			if type(old.version) == "number" and old.version > Config.Save.DataVersion then
				lost = true
				return nil
			end
		end
		return {
			version = Config.Save.DataVersion,
			data = SaveLogic.serialize(state),
			lock = if release then nil else { jobId = deps.jobId, time = now },
			savedAt = now,
		}
	end)
	if not ok then
		return false, "error"
	end
	if lost then
		return false, "lost-lock"
	end
	return true, nil
end

return SaveLogic
