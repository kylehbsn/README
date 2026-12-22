--!strict
-- Pure economy rules. No Roblox services here, so the same code runs in
-- the game and in the offline tests.

local Config = require("./Config")

export type State = {
	cash: number, -- banked money (safe from gulls)
	till: number, -- collected from customers, not yet picked up
	pending: number, -- cooked and waiting for a customer to pay
	owned: { [string]: boolean },
	branches: number,
	totalEarned: number, -- lifetime, kept through branches (for the leaderboard)
	stats: Stats,
	settings: Settings,
	daily: Daily,
	receipts: { string }, -- recent developer product PurchaseIds (newest last)
	goals: { [string]: boolean }, -- goals already claimed
	lastSeen: number, -- os.time() of the last tick (0 = never), for offline earnings
	look: Look, -- how the chippy is decorated
	likesGiven: LikesGiven, -- who this player liked today
	rating: number, -- customers' star rating, 1..5 (kept through branches)
}

export type Look = {
	tiles: string,
	floor: string,
	awning: string,
	items: { [string]: boolean },
}

export type LikesGiven = {
	day: number, -- day number those likes were given on
	ids: { number }, -- owners' UserIds liked that day
}

export type Daily = {
	lastDay: number, -- day number (days since 1970, UTC) last claimed; -1 = never
	streak: number,
}

export type Stats = {
	upgradesBought: number,
	playSeconds: number,
	joins: number,
	gullsShooed: number,
	vipsServed: number,
	tutorialDone: boolean,
	perfectFries: number,
	likes: number, -- likes received from other players
}

export type Settings = {
	music: boolean,
	sound: boolean,
}

local Economy = {}

local byId: { [string]: Config.Upgrade } = {}
for _, u in Config.Upgrades do
	assert(byId[u.id] == nil, "Duplicate upgrade id: " .. u.id)
	byId[u.id] = u
end

function Economy.getUpgrade(id: string): Config.Upgrade?
	return byId[id]
end

function Economy.newState(): State
	return {
		cash = Config.Start.Cash,
		till = 0,
		pending = 0,
		owned = {},
		branches = 0,
		totalEarned = 0,
		stats = {
			upgradesBought = 0,
			playSeconds = 0,
			joins = 0,
			gullsShooed = 0,
			vipsServed = 0,
			tutorialDone = false,
			perfectFries = 0,
			likes = 0,
		},
		settings = { music = true, sound = true },
		daily = { lastDay = -1, streak = 0 },
		receipts = {},
		goals = {},
		lastSeen = 0,
		look = { tiles = "white", floor = "classic", awning = "classic", items = {} },
		likesGiven = { day = -1, ids = {} },
		rating = Config.Rating.Start,
	}
end

-- Star rating ------------------------------------------------------------------

-- Something happened that customers notice (a key of Config.Rating.Change).
-- Returns the new rating.
function Economy.rate(state: State, what: string): number
	local change = Config.Rating.Change[what] or 0
	state.rating = math.clamp(state.rating + change, 1, 5)
	return state.rating
end

-- Time passes: the rating drifts back towards its resting level.
function Economy.settleRating(state: State, dt: number)
	local r = Config.Rating
	local step = r.SettlePerMinute * dt / 60
	if state.rating > r.Settle then
		state.rating = math.max(r.Settle, state.rating - step)
	elseif state.rating < r.Settle then
		state.rating = math.min(r.Settle, state.rating + step)
	end
end

-- Cash multiplier from the rating (3 stars = 1).
function Economy.ratingMultiplier(state: State): number
	return 1 + Config.Rating.CashPerStar * (state.rating - 3)
end

-- Whole stars to show (1..5), rounded to the nearest half for the label.
function Economy.stars(state: State): number
	return math.clamp(math.floor(state.rating + 0.5), 1, 5)
end

-- A review a customer might write for this rating.
function Economy.review(state: State, roll: number): string
	local list = Config.Rating.Reviews[Economy.stars(state)]
	return list[math.clamp(math.floor(roll * #list) + 1, 1, #list)]
end

-- Earnings for time away: a share of normal income, capped. Returns the
-- amount and the seconds it covers (0, 0 if the break was too short).
function Economy.offlineEarnings(state: State, now: number): (number, number)
	local o = Config.Offline
	if state.lastSeen <= 0 then
		return 0, 0
	end
	local away = now - state.lastSeen
	if away < o.MinAwaySeconds then
		return 0, 0
	end
	local seconds = math.min(away, o.MaxSeconds)
	return math.floor(Economy.incomePerSecond(state) * seconds * o.Rate), seconds
end

-- A like from one player for another's chippy: once a day per chippy.
-- Returns "ok" | "self" | "already".
function Economy.giveLike(likerState: State, likerId: number, ownerState: State, ownerId: number, day: number): string
	if likerId == ownerId then
		return "self"
	end
	local given = likerState.likesGiven
	if given.day ~= day then
		given.day = day
		given.ids = {}
	end
	if table.find(given.ids, ownerId) or #given.ids >= 50 then
		return "already"
	end
	table.insert(given.ids, ownerId)
	ownerState.stats.likes += 1
	return "ok"
end

-- Pay for a basket of chips. quality: "perfect" | "soggy" | "burnt".
function Economy.cookReward(state: State, quality: string): number
	local c = Config.Cooking
	local ips = Economy.incomePerSecond(state)
	if quality == "perfect" then
		return math.floor(math.max(c.PerfectMin, ips * c.PerfectSeconds))
	elseif quality == "soggy" then
		return math.floor(ips * c.SoggySeconds)
	end
	return 0
end

-- The arcade prize: a few seconds of earnings (with a small minimum).
function Economy.arcadePrize(state: State): number
	local a = Config.Arcade
	return math.floor(math.max(a.PrizeMin, Economy.incomePerSecond(state) * a.PrizeSeconds))
end

-- Which fish the arcade light is on, `t` seconds after the game started.
-- It runs 1..n then back down n-1..2, over and over.
function Economy.arcadeLight(t: number): number
	local a = Config.Arcade
	local n = a.Lights
	local step = math.floor(math.max(0, t) / a.StepSeconds) % (2 * n - 2)
	return if step < n then step + 1 else 2 * n - 1 - step
end

-- How a basket turned out after `seconds` in the oil.
function Economy.cookQuality(seconds: number): string
	local c = Config.Cooking
	if seconds < c.GoldenAfter then
		return "soggy"
	elseif seconds <= c.BurntAfter then
		return "perfect"
	end
	return "burnt"
end

-- The stage you are on: the last stage whose unlocking upgrade you own.
function Economy.currentStage(state: State): string
	local stage = Config.Stages[1]
	for _, u in Config.Upgrades do
		if u.kind == "stage" and u.unlocks and state.owned[u.id] then
			stage = u.unlocks
		end
	end
	return stage
end

-- How far through the current stage you are: upgrades owned of the stage's
-- total (its stage-up upgrade included), and the next stage's name ("" at the end).
function Economy.stageProgress(state: State): (number, number, string)
	local stage = Economy.currentStage(state)
	local owned, total, nextStage = 0, 0, ""
	for _, u in Config.Upgrades do
		if u.stage == stage then
			total += 1
			if state.owned[u.id] then
				owned += 1
			end
			if u.kind == "stage" and u.unlocks then
				nextStage = u.unlocks
			end
		end
	end
	return owned, total, nextStage
end

function Economy.multiplier(state: State): number
	return 1 + Config.Economy.BranchBonus * state.branches
end

-- boost: extra multiplier from a Friday Night Rush (1 when there isn't one).
function Economy.incomePerSecond(state: State, boost: number?): number
	local income = Config.Start.BaseIncome
	for id in state.owned do
		local u = byId[id]
		if u then
			income += u.income
		end
	end
	return income * Economy.multiplier(state) * (boost or 1)
end

-- Upgrades that currently have a button: the next few unbought ones in this
-- stage. The stage upgrade only appears once everything else is bought.
function Economy.available(state: State): { Config.Upgrade }
	local stage = Economy.currentStage(state)
	local list = {}
	if not Config.EnabledStages[stage] then
		return list
	end
	local stageUpgrade: Config.Upgrade? = nil
	local othersLeft = 0
	for _, u in Config.Upgrades do
		if u.stage == stage and not state.owned[u.id] then
			if u.kind == "stage" then
				stageUpgrade = u
			else
				othersLeft += 1
				if #list < Config.Economy.VisibleButtons then
					table.insert(list, u)
				end
			end
		end
	end
	if othersLeft == 0 and stageUpgrade then
		table.insert(list, stageUpgrade)
	end
	return list
end

-- What a bike (or another hire, by kind) costs right now.
function Economy.bikePrice(state: State, kind: string?): number
	local b = Config.Bikes
	local base = math.clamp(math.floor(Economy.incomePerSecond(state) * b.PriceSeconds), b.MinPrice, b.MaxPrice)
	return Economy.hirePrice(base, kind)
end

-- A hire's price from the bike price (the client shows these from the
-- "BikePrice" attribute, so both sides must work it out the same way).
function Economy.hirePrice(bikePrice: number, kind: string?): number
	local k = Config.Bikes.Kinds[kind or "bike"]
	return math.floor(bikePrice * (if k then k.Price else 1))
end

function Economy.isAvailable(state: State, id: string): boolean
	for _, u in Economy.available(state) do
		if u.id == id then
			return true
		end
	end
	return false
end

-- Returns true, or false and a short reason. Changes state only on success.
function Economy.buy(state: State, id: string): (boolean, string?)
	local u = byId[id]
	if not u then
		return false, "unknown"
	end
	if state.owned[id] then
		return false, "owned"
	end
	if not Economy.isAvailable(state, id) then
		return false, "locked"
	end
	if state.cash < u.cost then
		return false, "cash"
	end
	state.cash -= u.cost
	state.owned[id] = true
	state.stats.upgradesBought += 1
	return true, nil
end

-- Every upgrade in the last stage (the Pier) bought: a new branch can be opened.
function Economy.canOpenBranch(state: State): boolean
	if not Config.Branch.Enabled then
		return false
	end
	local last = Config.Stages[#Config.Stages]
	if Economy.currentStage(state) ~= last then
		return false
	end
	for _, u in Config.Upgrades do
		if u.stage == last and not state.owned[u.id] then
			return false
		end
	end
	return true
end

-- Start again with a rusty van, but earn more for good. Keeps lifetime
-- earnings, stats and settings.
function Economy.openBranch(state: State): boolean
	if not Economy.canOpenBranch(state) then
		return false
	end
	state.branches += 1
	state.cash = Config.Start.Cash
	state.till = 0
	state.pending = 0
	state.owned = {}
	return true
end

-- Kitchen cooks for dt seconds: money waits for a customer to pay it.
function Economy.cook(state: State, dt: number, boost: number?)
	if dt > 0 then
		state.pending += Economy.incomePerSecond(state, boost) * dt
	end
end

-- A gull that wasn't shooed nicks a little from the UNCOLLECTED till only.
-- Banked cash is never touched. Returns the amount taken.
function Economy.gullSteal(state: State): number
	local g = Config.Gulls
	if state.till <= 0 then
		return 0
	end
	local cap = math.max(g.StealMin, Economy.incomePerSecond(state) * g.StealCapSeconds)
	local amount = math.floor(math.min(state.till * g.StealFraction, cap, state.till))
	state.till -= amount
	return amount
end

-- What shooing a gull off this plot is worth (before any sharing).
function Economy.shooBonus(ownerState: State): number
	local g = Config.Gulls
	return math.max(g.ShooBonusMin, math.floor(Economy.incomePerSecond(ownerState) * g.ShooBonusSeconds))
end

-- VIP tip: a few seconds of the owner's earnings.
function Economy.vipTip(ownerState: State): number
	local v = Config.Vip
	return math.max(v.TipMin, math.floor(Economy.incomePerSecond(ownerState) * v.TipSeconds))
end

-- Goals ---------------------------------------------------------------------
function Economy.goalProgress(state: State, goal: Config.GoalDef): number
	local stat = goal.stat
	if stat == "stage" then
		if state.branches > 0 then
			return #Config.Stages -- you've done every stage at least once
		end
		return table.find(Config.Stages, Economy.currentStage(state)) or 1
	elseif stat == "branches" then
		return state.branches
	elseif stat == "totalEarned" then
		return state.totalEarned
	end
	local v = (state.stats :: any)[stat]
	return if type(v) == "number" then v else 0
end

function Economy.goalReward(state: State, goal: Config.GoalDef): number
	return math.max(Config.Goals.MinReward, math.floor(Economy.incomePerSecond(state) * goal.seconds))
end

-- Pays out every goal that's done but not yet claimed. Returns what was
-- claimed (in list order) so the server can say so.
function Economy.claimGoals(state: State): { { goal: Config.GoalDef, amount: number } }
	local claimed = {}
	for _, goal in Config.Goals.List do
		if not state.goals[goal.id] and Economy.goalProgress(state, goal) >= goal.target then
			local amount = Economy.goalReward(state, goal)
			state.goals[goal.id] = true
			state.cash += amount
			table.insert(claimed, { goal = goal, amount = amount })
		end
	end
	return claimed
end

-- Daily reward -------------------------------------------------------------
-- today = whole days since 1970 (UTC). Returns can-claim, the streak it
-- would be, and the amount.
function Economy.dailyOffer(state: State, today: number): (boolean, number, number)
	local d = Config.Daily
	if state.daily.lastDay >= today then
		return false, state.daily.streak, 0
	end
	local streak = if state.daily.lastDay == today - 1 then math.min(state.daily.streak + 1, d.MaxStreak) else 1
	local amount = Economy.incomePerSecond(state) * d.RewardSeconds * (1 + d.StreakBonus * (streak - 1))
	return true, streak, math.max(d.MinReward, math.floor(amount))
end

function Economy.claimDaily(state: State, today: number, amount: number): boolean
	local can, streak = Economy.dailyOffer(state, today)
	if not can then
		return false
	end
	state.daily.lastDay = today
	state.daily.streak = streak
	state.cash += amount
	return true
end

-- A customer pays: everything cooked so far goes into the till.
function Economy.customerPays(state: State): number
	local amount = math.floor(state.pending)
	state.pending -= amount
	state.till += amount
	state.totalEarned += amount
	return amount
end

-- Player touches the till: till moves to banked cash.
function Economy.collectTill(state: State): number
	local amount = state.till
	state.till = 0
	state.cash += amount
	return amount
end

function Economy.formatCash(n: number): string
	n = math.floor(n)
	local s = tostring(math.abs(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return (if n < 0 then "-£" else "£") .. out
end

-- Short money for small spaces: full up to £9,999, then £12.3K, £4.56M, £1.2B.
function Economy.formatShort(n: number): string
	local a = math.abs(n)
	if a < 10000 then
		return Economy.formatCash(n)
	end
	local sign = if n < 0 then "-£" else "£"
	for _, unit in { { size = 1e12, tag = "T" }, { size = 1e9, tag = "B" }, { size = 1e6, tag = "M" }, { size = 1e3, tag = "K" } } do
		if a >= unit.size then
			local v = a / unit.size
			-- 3 significant figures, rounded down so it never overstates
			local digits = if v >= 100 then 0 elseif v >= 10 then 1 else 2
			local m = 10 ^ digits
			local text = string.format("%." .. digits .. "f", math.floor(v * m) / m)
			if digits > 0 then
				text = text:gsub("0+$", ""):gsub("%.$", "")
			end
			return sign .. text .. unit.tag
		end
	end
	return Economy.formatCash(n)
end

-- Earnings per second keep their pence when small (£1.25), so bonuses show.
function Economy.formatRate(n: number): string
	if n >= 100 or n == math.floor(n) then
		return Economy.formatCash(n)
	end
	return string.format("£%.2f", math.floor(n * 100) / 100)
end

return Economy
