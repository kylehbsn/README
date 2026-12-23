--!strict
-- Cooking, offline earnings, decorating and the v5 save fields.
local Test = require("./Test")
local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Economy")
local Decor = require("../src/shared/Decor")
local SaveLogic = require("../src/shared/SaveLogic")

local it, eq, ok = Test.it, Test.eq, Test.ok

it("cooking: golden window is perfect, early is soggy, late is burnt", function()
	local c = Config.Cooking
	eq(Economy.cookQuality(c.GoldenAfter - 0.1), "soggy")
	eq(Economy.cookQuality(c.GoldenAfter), "perfect")
	eq(Economy.cookQuality(c.BurntAfter), "perfect")
	eq(Economy.cookQuality(c.BurntAfter + 0.1), "burnt")
end)

it("cooking: perfect pays most, burnt pays nothing, minimum applies", function()
	local s = Economy.newState()
	local c = Config.Cooking
	eq(Economy.cookReward(s, "perfect"), math.floor(math.max(c.PerfectMin, Economy.incomePerSecond(s) * c.PerfectSeconds)))
	eq(Economy.cookReward(s, "burnt"), 0)
	s.cash = 1e9
	for _, u in Config.Upgrades do
		s.owned[u.id] = true
	end
	ok(Economy.cookReward(s, "perfect") > Economy.cookReward(s, "soggy"), "perfect should beat soggy")
end)

it("offline: nothing for new players or short breaks", function()
	local s = Economy.newState()
	eq((Economy.offlineEarnings(s, 1e9)), 0)
	s.lastSeen = 1000
	eq((Economy.offlineEarnings(s, 1000 + Config.Offline.MinAwaySeconds - 1)), 0)
end)

it("offline: pays a share of income and is capped", function()
	local s = Economy.newState()
	s.lastSeen = 1000
	local o = Config.Offline
	local amount, secs = Economy.offlineEarnings(s, 1000 + 3600)
	eq(secs, 3600)
	eq(amount, math.floor(Economy.incomePerSecond(s) * 3600 * o.Rate))
	local capped, capSecs = Economy.offlineEarnings(s, 1000 + o.MaxSeconds * 10)
	eq(capSecs, o.MaxSeconds)
	eq(capped, math.floor(Economy.incomePerSecond(s) * o.MaxSeconds * o.Rate))
end)

it("decor: free colours can be chosen, locked ones can't", function()
	local s = Economy.newState()
	ok(Decor.choose(s, "tiles", "sky"))
	eq(s.look.tiles, "sky")
	local okLocked, why = Decor.choose(s, "tiles", "lilac")
	ok(not okLocked and why == "locked")
	eq(s.look.tiles, "sky")
	ok(not Decor.choose(s, "tiles", "nonsense"))
	ok(not Decor.choose(s, "roof", "white"))
end)

it("decor: unlocks by stage stay unlocked after a branch", function()
	local s = Economy.newState()
	ok(not Decor.isUnlocked(s, { stage = 3 }))
	s.branches = 1
	ok(Decor.isUnlocked(s, { stage = 3 }))
	ok(Decor.toggle(s, "scooter", true))
end)

it("decor: tampered saves fall back to free choices", function()
	local s = Economy.newState()
	s.look.tiles = "lilac" -- locked
	s.look.floor = "made-up"
	s.look.items.surfboard = true -- locked
	s.look.items.planters = true
	local look = Decor.effective(s)
	eq(look.tiles, "white")
	eq(look.floor, "classic")
	eq(look.items.surfboard, nil)
	eq(look.items.planters, true)
end)

it("decor: view lists every slot and item", function()
	local v = Decor.view(Economy.newState())
	eq(#v.slots, 3)
	eq(#v.items, #Decor.Items)
	ok(v.items[1].locked == false and v.items[#v.items].locked == true)
end)

it("save v5: new fields survive a round trip", function()
	local s = Economy.newState()
	s.lastSeen = 12345
	s.stats.perfectFries = 7
	s.stats.likes = 3
	s.look.tiles = "mint"
	s.look.items.planters = true
	s.likesGiven = { day = 20000, ids = { 1, 2 } }
	local back = SaveLogic.deserialize(SaveLogic.serialize(s))
	eq(back.lastSeen, 12345)
	eq(back.stats.perfectFries, 7)
	eq(back.stats.likes, 3)
	eq(back.look.tiles, "mint")
	eq(back.look.items.planters, true)
	eq(back.likesGiven.day, 20000)
	eq(#back.likesGiven.ids, 2)
end)

it("save v5: a v4 save upgrades with empty new fields", function()
	local rec = SaveLogic.migrate({ version = 4, data = { cash = 50, stats = {}, goals = {} } })
	eq(rec.version, Config.Save.DataVersion)
	local st = SaveLogic.deserialize(rec.data)
	eq(st.lastSeen, 0)
	eq(st.look.tiles, "white")
	eq(st.stats.likes, 0)
end)

it("likes: once a day per chippy, never your own", function()
	local a, b = Economy.newState(), Economy.newState()
	eq(Economy.giveLike(a, 1, a, 1, 100), "self")
	eq(Economy.giveLike(a, 1, b, 2, 100), "ok")
	eq(b.stats.likes, 1)
	eq(Economy.giveLike(a, 1, b, 2, 100), "already")
	eq(b.stats.likes, 1)
	eq(Economy.giveLike(a, 1, b, 2, 101), "ok", "a new day")
	eq(b.stats.likes, 2)
end)
