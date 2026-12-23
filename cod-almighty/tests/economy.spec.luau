--!strict
local Test = require("./Test")
local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Economy")

local it, eq, ok = Test.it, Test.eq, Test.ok

it("new players start with starting cash and nothing owned", function()
	local s = Economy.newState()
	eq(s.cash, Config.Start.Cash)
	eq(s.till, 0)
	eq(next(s.owned), nil)
	eq(Economy.currentStage(s), "Van")
end)

it("has at least 30 purchases with unique ids and positive prices", function()
	ok(#Config.Upgrades >= 30, "only " .. #Config.Upgrades)
	local seen = {}
	for _, u in Config.Upgrades do
		ok(not seen[u.id], "duplicate " .. u.id)
		seen[u.id] = true
		ok(u.cost > 0 and u.income > 0, u.id .. " needs cost and income")
	end
end)

it("milestone 1 has exactly 10 Van upgrades, ending with the Kiosk", function()
	local van = {}
	for _, u in Config.Upgrades do
		if u.stage == "Van" then
			table.insert(van, u)
		end
	end
	eq(#van, 10, "van upgrades")
	eq(van[#van].id, "kiosk")
end)

it("prices rise within each stage", function()
	local last: { [string]: number } = {}
	for _, u in Config.Upgrades do
		ok((last[u.stage] or 0) < u.cost, u.id .. " should cost more than the one before")
		last[u.stage] = u.cost
	end
end)

it("shows three buttons at a time, cheapest first", function()
	local s = Economy.newState()
	local a = Economy.available(s)
	eq(#a, 3)
	eq(a[1].id, "fryer1")
	eq(a[2].id, "shakers")
	eq(a[3].id, "cod")
end)

it("refuses to buy without enough cash and changes nothing", function()
	local s = Economy.newState()
	s.cash = 10
	local done, why = Economy.buy(s, "fryer1")
	eq(done, false)
	eq(why, "cash")
	eq(s.cash, 10)
	eq(s.owned.fryer1, nil)
end)

it("buys an upgrade, takes the price and adds income", function()
	local s = Economy.newState()
	s.cash = 100
	local before = Economy.incomePerSecond(s)
	local done = Economy.buy(s, "fryer1")
	eq(done, true)
	eq(s.cash, 80)
	eq(Economy.incomePerSecond(s), before + 2)
end)

it("cannot buy the same thing twice", function()
	local s = Economy.newState()
	s.cash = 1000
	eq(Economy.buy(s, "fryer1"), true)
	local done, why = Economy.buy(s, "fryer1")
	eq(done, false)
	eq(why, "owned")
	eq(s.cash, 980)
end)

it("cannot buy unknown or locked upgrades", function()
	local s = Economy.newState()
	s.cash = 1e9
	eq((Economy.buy(s, "not-a-thing")), false)
	eq((Economy.buy(s, "bunting")), false, "bunting is not showing yet")
	eq((Economy.buy(s, "kiosk")), false, "kiosk only after all van items")
	eq((Economy.buy(s, "peas")), false, "kiosk items locked in the van")
	eq(s.cash, 1e9)
end)

it("the Kiosk button appears only after every other Van item", function()
	local s = Economy.newState()
	s.cash = 1e9
	for _, u in Config.Upgrades do
		if u.stage == "Van" and u.kind ~= "stage" then
			eq(Economy.buy(s, u.id), true, "buy " .. u.id)
		end
	end
	local a = Economy.available(s)
	eq(#a, 1)
	eq(a[1].id, "kiosk")
	eq(Economy.buy(s, "kiosk"), true)
	eq(Economy.currentStage(s), "Kiosk")
end)

it("no buttons for stages that are switched off", function()
	local s = Economy.newState()
	s.owned.kiosk = true
	local saved = Config.EnabledStages.Kiosk
	Config.EnabledStages.Kiosk = nil
	eq(#Economy.available(s), 0)
	Config.EnabledStages.Kiosk = saved
end)

it("money flows kitchen -> customer -> till -> bank", function()
	local s = Economy.newState()
	s.cash = 0
	Economy.cook(s, 10) -- £1/s for 10s
	eq(s.till, 0, "nothing in the till until a customer pays")
	eq(Economy.customerPays(s), 10)
	eq(s.till, 10)
	eq(s.totalEarned, 10)
	eq(Economy.collectTill(s), 10)
	eq(s.till, 0)
	eq(s.cash, 10)
end)

it("customers only pay whole pounds and keep the change for next time", function()
	local s = Economy.newState()
	Economy.cook(s, 2.5)
	eq(Economy.customerPays(s), 2)
	Economy.cook(s, 0.5)
	eq(Economy.customerPays(s), 1)
end)

it("ignores negative cooking time", function()
	local s = Economy.newState()
	Economy.cook(s, -100)
	eq(s.pending, 0)
end)

it("branches add 25% each", function()
	local s = Economy.newState()
	s.branches = 2
	eq(Economy.incomePerSecond(s), Config.Start.BaseIncome * 1.5)
end)

it("shows earnings with pence so the branch bonus is visible", function()
	local s = Economy.newState()
	s.branches = 1
	eq(Economy.formatRate(Economy.incomePerSecond(s)), "£1.25")
	eq(Economy.formatRate(1), "£1")
	eq(Economy.formatRate(2.5), "£2.50")
	eq(Economy.formatRate(87.555), "£87.55")
	eq(Economy.formatRate(1234.5), "£1,234")
end)

it("shortens big money for small spaces, never rounding up", function()
	eq(Economy.formatShort(9999), "£9,999")
	eq(Economy.formatShort(35187), "£35.1K")
	eq(Economy.formatShort(17306), "£17.3K")
	eq(Economy.formatShort(100000), "£100K")
	eq(Economy.formatShort(36388400), "£36.3M")
	eq(Economy.formatShort(1999999), "£1.99M")
	eq(Economy.formatShort(2000000), "£2M")
	eq(Economy.formatShort(4.5e9), "£4.5B")
end)

it("formats cash the British way", function()
	eq(Economy.formatCash(0), "£0")
	eq(Economy.formatCash(999), "£999")
	eq(Economy.formatCash(1000), "£1,000")
	eq(Economy.formatCash(1234567.9), "£1,234,567")
	eq(Economy.formatCash(-2500), "-£2,500")
end)

local function buyAll(s, stage: string)
	for _, u in Config.Upgrades do
		if u.stage == stage and u.kind ~= "stage" then
			assert(Economy.buy(s, u.id), "buy " .. u.id)
		end
	end
	for _, u in Config.Upgrades do
		if u.stage == stage and u.kind == "stage" then
			assert(Economy.buy(s, u.id), "buy " .. u.id)
		end
	end
end

it("every stage can be bought through in order", function()
	local s = Economy.newState()
	s.cash = 1e12
	buyAll(s, "Van")
	eq(Economy.currentStage(s), "Kiosk")
	buyAll(s, "Kiosk")
	eq(Economy.currentStage(s), "Shop")
	eq(Economy.canOpenBranch(s), false, "not until the Shop is complete")
	buyAll(s, "Shop")
	eq(Economy.currentStage(s), "Pier")
	eq(Economy.canOpenBranch(s), false, "not until the Pier is complete")
	buyAll(s, "Pier")
	eq(#Economy.available(s), 0)
	eq(s.stats.upgradesBought, #Config.Upgrades)
end)

it("a new branch resets cash and upgrades but keeps +25% and lifetime earnings", function()
	local s = Economy.newState()
	s.cash = 1e12
	s.totalEarned = 5000
	eq(Economy.openBranch(s), false, "locked at the start")
	eq(s.branches, 0)
	buyAll(s, "Van")
	buyAll(s, "Kiosk")
	buyAll(s, "Shop")
	buyAll(s, "Pier")
	eq(Economy.canOpenBranch(s), true)
	eq(Economy.openBranch(s), true)
	eq(s.branches, 1)
	eq(s.cash, Config.Start.Cash)
	eq(s.till, 0)
	eq(next(s.owned), nil)
	eq(s.totalEarned, 5000)
	eq(Economy.currentStage(s), "Van")
	eq(Economy.incomePerSecond(s), Config.Start.BaseIncome * 1.25)
	eq(Economy.openBranch(s), false, "cannot open another straight away")
end)

it("a rush doubles earnings", function()
	local s = Economy.newState()
	eq(Economy.incomePerSecond(s, Config.Rush.Multiplier), Config.Start.BaseIncome * 2)
	Economy.cook(s, 10, 2)
	eq(Economy.customerPays(s), 20)
end)

it("gulls only take a capped bit of the till, never banked cash", function()
	local s = Economy.newState()
	s.cash = 100000
	s.till = 1000 -- income £1/s, so the cap is max(£5, 15s) = £15
	local took = Economy.gullSteal(s)
	eq(took, 15)
	eq(s.till, 985)
	eq(s.cash, 100000, "banked cash untouched")
	s.till = 40 -- 10% of a small till
	eq(Economy.gullSteal(s), 4)
	s.till = 0
	eq(Economy.gullSteal(s), 0, "empty till, nothing to nick")
	eq(s.till, 0)
end)

it("shooing pays a few seconds of earnings, at least the minimum", function()
	local s = Economy.newState()
	eq(Economy.shooBonus(s), Config.Gulls.ShooBonusMin)
	s.owned.fryer1 = true
	s.owned.shakers = true
	s.owned.cod = true -- £9/s
	eq(Economy.shooBonus(s), 36)
end)

it("daily reward: once a day, streak grows, missing a day resets it", function()
	local s = Economy.newState()
	local can, streak, amount = Economy.dailyOffer(s, 100)
	eq(can, true)
	eq(streak, 1)
	eq(amount, 120) -- £1/s for 2 minutes
	eq(Economy.claimDaily(s, 100, amount), true)
	eq(s.cash, Config.Start.Cash + amount)
	eq(Economy.claimDaily(s, 100, amount), false, "not twice in a day")
	local _, streak2 = Economy.dailyOffer(s, 101)
	eq(streak2, 2)
	Economy.claimDaily(s, 101, 1)
	local _, streak3 = Economy.dailyOffer(s, 105)
	eq(streak3, 1, "missed days reset the streak")
end)

it("daily reward scales with progress and streak", function()
	local s = Economy.newState()
	s.cash = 1e12
	buyAll(s, "Van") -- £75/s
	s.daily.lastDay = 99
	s.daily.streak = 2
	local _, streak, amount = Economy.dailyOffer(s, 100)
	eq(streak, 3)
	eq(amount, math.floor(75 * 120 * 1.4))
	s.daily.streak = 50
	local _, capped = Economy.dailyOffer(s, 100)
	eq(capped, Config.Daily.MaxStreak)
end)

it("VIP tips are a few seconds of earnings, never below the minimum", function()
	local s = Economy.newState()
	eq(Economy.vipTip(s), Config.Vip.TipMin)
	s.cash = 1e12
	buyAll(s, "Van") -- £75/s
	eq(Economy.vipTip(s), math.max(Config.Vip.TipMin, 75 * Config.Vip.TipSeconds))
end)

it("goals pay once each, as soon as they're done", function()
	local s = Economy.newState()
	eq(#Economy.claimGoals(s), 0, "nothing done yet")
	s.cash = 1e9
	assert(Economy.buy(s, "fryer1"))
	local got = Economy.claimGoals(s)
	eq(#got, 1)
	eq(got[1].goal.id, "first")
	ok(got[1].amount >= Config.Goals.MinReward)
	eq(#Economy.claimGoals(s), 0, "never twice")
	s.stats.gullsShooed = 5
	s.stats.vipsServed = 3
	local ids = {}
	for _, c in Economy.claimGoals(s) do
		table.insert(ids, c.goal.id)
	end
	eq(table.concat(ids, ","), "shoo5,vip3")
end)

it("stage goals count as done after a branch, even back in a van", function()
	local s = Economy.newState()
	local kiosk = Config.Goals.List[4]
	eq(kiosk.id, "kiosk")
	eq(Economy.goalProgress(s, kiosk), 1)
	s.branches = 1
	eq(Economy.goalProgress(s, kiosk), #Config.Stages)
end)

it("every goal has a unique id, a known stat and a positive target", function()
	local seen = {}
	local stats = { upgradesBought = true, gullsShooed = true, vipsServed = true, branches = true, totalEarned = true, stage = true }
	for _, g in Config.Goals.List do
		ok(not seen[g.id], "duplicate " .. g.id)
		seen[g.id] = true
		ok(stats[g.stat], g.id .. " stat")
		ok(g.target > 0 and g.seconds > 0, g.id)
	end
end)

it("the arcade light runs along the fish and back", function()
	local a = Config.Arcade
	local seen = {}
	for k = 0, 2 * a.Lights - 3 do
		table.insert(seen, Economy.arcadeLight((k + 0.5) * a.StepSeconds))
	end
	eq(table.concat(seen, ","), "1,2,3,4,5,6,7,8,9,8,7,6,5,4,3,2")
	eq(Economy.arcadeLight((2 * a.Lights - 2 + 0.5) * a.StepSeconds), 1)
	eq(Economy.arcadeLight(-5), 1)
end)

it("the arcade prize is a few seconds of earnings, with a minimum", function()
	local s = Economy.newState()
	eq(Economy.arcadePrize(s), Config.Arcade.PrizeMin)
	local ips = Economy.incomePerSecond(s)
	ok(Economy.arcadePrize(s) >= math.floor(ips * Config.Arcade.PrizeSeconds))
end)

it("bike hire costs 20 seconds of earnings, at least £25", function()
	local s = Economy.newState()
	eq(Economy.bikePrice(s), Config.Bikes.MinPrice)
	for _, u in Config.Upgrades do
		if u.stage == "Van" or u.stage == "Kiosk" then
			s.owned[u.id] = true
		end
	end
	local want = math.floor(Economy.incomePerSecond(s) * Config.Bikes.PriceSeconds)
	ok(want > Config.Bikes.MinPrice, "income too low to test")
	eq(Economy.bikePrice(s), want)
end)

it("other hires cost a share of the bike price, the same on both sides", function()
	local s = Economy.newState()
	local bike = Economy.bikePrice(s)
	for kind, k in Config.Bikes.Kinds do
		eq(Economy.bikePrice(s, kind), math.floor(bike * k.Price))
		eq(Economy.hirePrice(bike, kind), Economy.bikePrice(s, kind))
	end
	ok(Economy.bikePrice(s, "pedalo") > bike, "pedalo dearer than a bike")
	ok(Economy.bikePrice(s, "scooter") < bike, "scooter cheaper than a bike")
end)

it("the star rating moves with service and stays between 1 and 5", function()
	local s = Economy.newState()
	eq(s.rating, Config.Rating.Start)
	eq(Economy.ratingMultiplier(s), 1)
	for _ = 1, 100 do
		Economy.rate(s, "perfect")
	end
	eq(s.rating, 5)
	eq(Economy.stars(s), 5)
	ok(math.abs(Economy.ratingMultiplier(s) - (1 + 2 * Config.Rating.CashPerStar)) < 1e-9, "5 stars pays more")
	for _ = 1, 100 do
		Economy.rate(s, "burnt")
	end
	eq(s.rating, 1)
	ok(Economy.ratingMultiplier(s) < 1, "1 star pays less")
	Economy.rate(s, "nonsense")
	eq(s.rating, 1)
end)

it("the rating drifts back to 3 stars, never past it", function()
	local s = Economy.newState()
	s.rating = 4
	Economy.settleRating(s, 60)
	ok(s.rating < 4 and s.rating > 3, "drifted down a little")
	Economy.settleRating(s, 1e6)
	eq(s.rating, Config.Rating.Settle)
	s.rating = 1.5
	Economy.settleRating(s, 1e6)
	eq(s.rating, Config.Rating.Settle)
end)

it("reviews match the stars", function()
	local s = Economy.newState()
	for stars = 1, 5 do
		s.rating = stars
		for _, roll in { 0, 0.5, 0.999 } do
			local text = Economy.review(s, roll)
			ok(table.find(Config.Rating.Reviews[stars], text) ~= nil, "review for " .. stars)
		end
	end
end)

it("weather settings cover every kind", function()
	local total = 0
	for _, kind in { "sunny", "fair", "drizzle", "storm" } do
		total += Config.Weather.Chance[kind]
		ok(Config.Weather.Cash[kind] >= 1, "weather never cuts cash: " .. kind)
		ok(Config.Weather.Customers[kind] > 0, kind)
		ok(Config.Weather.Label[kind] ~= nil, kind)
	end
	ok(math.abs(total - 1) < 1e-9, "chances add up to 1")
end)

return nil
