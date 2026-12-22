--!strict
local Test = require("./Test")
local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Economy")
local SaveLogic = require("../src/shared/SaveLogic")

local it, eq, ok = Test.it, Test.eq, Test.ok

-- A pretend data store. `failNext` makes the next N calls error.
local function fakeStore()
	local store = { data = {} :: { [string]: any }, failNext = 0, calls = 0, writes = 0 }
	store.backend = {
		update = function(key: string, transform: (any) -> any): (boolean, string?)
			store.calls += 1
			if store.failNext > 0 then
				store.failNext -= 1
				return false, "502: pretend Roblox wobble"
			end
			local new = transform(store.data[key])
			if new ~= nil then
				store.data[key] = new
				store.writes += 1
			end
			return true, nil
		end,
	}
	return store
end

local function saver(store, jobId: string, clock: { t: number })
	return SaveLogic.new({
		backend = store.backend,
		jobId = jobId,
		now = function()
			return clock.t
		end,
		wait = function(s: number)
			clock.t += s
		end,
	})
end

it("a new player gets a fresh save, locked to this server", function()
	local store, clock = fakeStore(), { t = 1000 }
	local r = saver(store, "A", clock):load("p1")
	eq(r.ok, true)
	eq(r.isNew, true)
	eq((r.state :: any).cash, Config.Start.Cash)
	eq(store.data.p1.lock.jobId, "A")
	eq(store.data.p1.version, Config.Save.DataVersion)
end)

it("saves and loads back cash, upgrades, branches, stats and settings", function()
	local store, clock = fakeStore(), { t = 1000 }
	local a = saver(store, "A", clock)
	local s = (a:load("p1").state :: any) :: Economy.State
	s.cash = 12345
	s.till = 50
	s.owned.fryer1 = true
	s.owned.cod = true
	s.branches = 2
	s.totalEarned = 99999
	s.stats.upgradesBought = 7
	s.settings.music = false
	eq(a:save("p1", s, true), true)
	eq(store.data.p1.lock, nil, "lock released on leave")
	local back = (saver(store, "B", clock):load("p1").state :: any) :: Economy.State
	eq(back.cash, 12345)
	eq(back.till, 50)
	eq(back.owned.fryer1, true)
	eq(back.owned.cod, true)
	eq(back.owned.sausage, nil)
	eq(back.branches, 2)
	eq(back.totalEarned, 99999)
	eq(back.stats.upgradesBought, 7)
	eq(back.settings.music, false)
	eq(back.settings.sound, true)
end)

it("waits for another server's lock, then loads once it is released", function()
	local store, clock = fakeStore(), { t = 1000 }
	local a = saver(store, "A", clock)
	local s = (a:load("p1").state :: any) :: Economy.State
	s.cash = 500
	-- server A releases the lock while B is waiting
	local b = SaveLogic.new({
		backend = store.backend,
		jobId = "B",
		now = function()
			return clock.t
		end,
		wait = function(sec: number)
			clock.t += sec
			a:save("p1", s, true)
		end,
	})
	local r = b:load("p1")
	eq(r.ok, true)
	eq((r.state :: any).cash, 500, "gets A's latest save, not stale data")
	eq(store.data.p1.lock.jobId, "B")
end)

it("gives up if another live server keeps the lock, and writes nothing", function()
	local store, clock = fakeStore(), { t = 1000 }
	saver(store, "A", clock):load("p1")
	local writes = store.writes
	local r = saver(store, "B", clock):load("p1")
	eq(r.ok, false)
	eq(r.reason, "locked")
	eq(store.writes, writes, "no write while locked")
	eq(store.data.p1.lock.jobId, "A")
end)

it("takes over a lock left by a crashed server once it expires", function()
	local store, clock = fakeStore(), { t = 1000 }
	saver(store, "A", clock):load("p1")
	clock.t += Config.Save.LockExpirySeconds + 1
	local r = saver(store, "B", clock):load("p1")
	eq(r.ok, true)
	eq(store.data.p1.lock.jobId, "B")
end)

it("retries data store errors and succeeds", function()
	local store, clock = fakeStore(), { t = 1000 }
	store.failNext = Config.Save.ErrorRetries - 1
	local r = saver(store, "A", clock):load("p1")
	eq(r.ok, true)
end)

it("if loading keeps failing, reports an error and never overwrites the old save", function()
	local store, clock = fakeStore(), { t = 1000 }
	store.data.p1 = { version = 1, data = { cash = 777, owned = { "fryer1" } }, savedAt = 1 }
	store.failNext = 99
	local r = saver(store, "A", clock):load("p1")
	eq(r.ok, false)
	eq(r.reason, "error")
	eq(store.data.p1.data.cash, 777)
	eq(store.writes, 0)
end)

it("refuses corrupt saves without touching them", function()
	local store, clock = fakeStore(), { t = 1000 }
	store.data.p1 = "not a table"
	local r = saver(store, "A", clock):load("p1")
	eq(r.ok, false)
	eq(r.reason, "corrupt")
	eq(store.data.p1, "not a table")
end)

it("refuses saves from a newer game version", function()
	local store, clock = fakeStore(), { t = 1000 }
	store.data.p1 = { version = Config.Save.DataVersion + 1, data = { cash = 5 } }
	local r = saver(store, "A", clock):load("p1")
	eq(r.ok, false)
	eq(r.reason, "newer")
	eq(store.data.p1.data.cash, 5)
end)

it("a server that lost the lock cannot overwrite the new owner's save", function()
	local store, clock = fakeStore(), { t = 1000 }
	local a = saver(store, "A", clock)
	local sa = (a:load("p1").state :: any) :: Economy.State
	clock.t += Config.Save.LockExpirySeconds + 1
	local b = saver(store, "B", clock)
	local sb = (b:load("p1").state :: any) :: Economy.State
	sb.cash = 4242
	eq(b:save("p1", sb, false), true)
	sa.cash = 1
	local done, why = a:save("p1", sa, true)
	eq(done, false)
	eq(why, "lost-lock")
	eq(store.data.p1.data.cash, 4242)
end)

it("cleans up odd values in a save", function()
	local s = SaveLogic.deserialize({
		cash = -50,
		till = 0 / 0,
		owned = { "fryer1", "made-up", 42 },
		branches = "lots",
		settings = { music = "yes" },
	})
	eq(s.cash, Config.Start.Cash, "negative cash ignored")
	eq(s.till, 0, "NaN ignored")
	eq(s.owned.fryer1, true)
	eq(s.owned["made-up"], nil)
	eq(s.branches, 0)
	eq(s.settings.music, true)
end)

it("saves the star rating, and fixes a bad one", function()
	local s = Economy.newState()
	s.rating = 4.567
	local t = SaveLogic.serialize(s)
	eq(t.rating, 4.57)
	eq(SaveLogic.deserialize(t).rating, 4.57)
	eq(SaveLogic.deserialize({ rating = 9 }).rating, 5)
	eq(SaveLogic.deserialize({ rating = "great" }).rating, Config.Rating.Start)
	eq(SaveLogic.deserialize({}).rating, Config.Rating.Start, "old saves start at 3 stars")
end)

it("saving only stores whole numbers and a list of upgrade ids", function()
	local s = Economy.newState()
	s.cash = 10.7
	s.owned.cod = true
	local t = SaveLogic.serialize(s)
	eq(t.cash, 10)
	eq(#t.owned, 1)
	eq(t.owned[1], "cod")
	ok(t.pending == nil, "pending food is not saved")
end)

it("upgrades a version 1 save: keeps progress, adds daily, skips the tutorial", function()
	local store, clock = fakeStore(), { t = 1000 }
	store.data.p1 = {
		version = 1,
		data = { cash = 321, owned = { "fryer1" }, branches = 1, stats = { joins = 4 } },
		savedAt = 1,
	}
	local r = saver(store, "A", clock):load("p1")
	eq(r.ok, true)
	local st = r.state :: any
	eq(st.cash, 321)
	eq(st.branches, 1)
	eq(st.stats.joins, 4)
	eq(st.stats.tutorialDone, true)
	eq(st.daily.lastDay, -1)
	eq(#st.receipts, 0)
	eq(store.data.p1.version, Config.Save.DataVersion)
end)

it("new players have the tutorial to do and a daily reward waiting", function()
	local store, clock = fakeStore(), { t = 1000 }
	local st = saver(store, "A", clock):load("p1").state :: any
	eq(st.stats.tutorialDone, false)
	eq(st.daily.lastDay, -1)
end)

it("daily reward and tutorial survive a save and load", function()
	local store, clock = fakeStore(), { t = 1000 }
	local a = saver(store, "A", clock)
	local s = (a:load("p1").state :: any) :: Economy.State
	s.daily.lastDay = 20000
	s.daily.streak = 3
	s.stats.tutorialDone = true
	s.stats.gullsShooed = 9
	a:save("p1", s, true)
	local back = saver(store, "B", clock):load("p1").state :: any
	eq(back.daily.lastDay, 20000)
	eq(back.daily.streak, 3)
	eq(back.stats.tutorialDone, true)
	eq(back.stats.gullsShooed, 9)
end)

it("upgrades a version 3 save: adds VIPs served and goals, keeps everything else", function()
	local store, clock = fakeStore(), { t = 1000 }
	store.data.p1 = {
		version = 3,
		data = { cash = 50, owned = { "fryer1" }, stats = { gullsShooed = 7, tutorialDone = true }, receipts = { "r1" } },
		savedAt = 1,
	}
	local st = saver(store, "A", clock):load("p1").state :: any
	eq(st.stats.gullsShooed, 7)
	eq(st.stats.vipsServed, 0)
	eq(st.receipts[1], "r1")
	eq(next(st.goals), nil, "no goals claimed yet")
	eq(store.data.p1.version, Config.Save.DataVersion)
end)

it("VIPs served and claimed goals survive a save and load", function()
	local store, clock = fakeStore(), { t = 1000 }
	local a = saver(store, "A", clock)
	local s = (a:load("p1").state :: any) :: Economy.State
	s.stats.vipsServed = 12
	s.goals.first = true
	s.goals.kiosk = true
	a:save("p1", s, true)
	local back = saver(store, "B", clock):load("p1").state :: any
	eq(back.stats.vipsServed, 12)
	eq(back.goals.first, true)
	eq(back.goals.kiosk, true)
	eq(back.goals.shop, nil)
end)

return nil
