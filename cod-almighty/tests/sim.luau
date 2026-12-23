--!strict
-- Economy pacing simulation. Run with:  lune run tests/sim
-- A pretend player who walks to the till, collects, walks to the cheapest
-- button and buys. All stages are switched on here so we can see the
-- whole run, even the bits not built yet.

local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Economy")

local WALK_TO_TILL = 4 -- seconds
local WALK_TO_BUTTON = 4
-- Server rushes run on their own clock, so a player joins part-way through
-- the cycle. We assume the first rush starts 7.5 minutes after joining.
local FIRST_RUSH = Config.Rush.IntervalSeconds / 2
local withRushes = true
local withVips = false -- does the player serve every VIP?
local VIP_EVERY = (Config.Vip.MinInterval + Config.Vip.MaxInterval) / 2

local function rushBoost(t: number): number
	if not withRushes or t < FIRST_RUSH then
		return 1
	end
	local intoCycle = (t - FIRST_RUSH) % Config.Rush.IntervalSeconds
	return if intoCycle < Config.Rush.DurationSeconds then Config.Rush.Multiplier else 1
end

for _, stage in Config.Stages do
	Config.EnabledStages[stage] = true
end

local function simulate(cashMultiplier: number, branches: number): { [string]: number }
	local s = Economy.newState()
	s.branches = branches
	local t = 0
	local nextCustomer = 6 -- first customer needs about 6s to walk up
	local nextVip = Config.Vip.GraceSeconds + VIP_EVERY
	local times: { [string]: number } = {}

	local function advance(seconds: number)
		local step = 0.5
		local done = 0
		while done < seconds do
			local dt = math.min(step, seconds - done)
			Economy.cook(s, dt * cashMultiplier, rushBoost(t))
			t += dt
			done += dt
			if withVips and t >= nextVip then
				s.cash += Economy.vipTip(s)
				s.stats.vipsServed += 1
				nextVip += VIP_EVERY
			end
			if t >= nextCustomer then
				Economy.customerPays(s)
				nextCustomer = t + (Config.Customers.SpawnInterval[Economy.currentStage(s)] or 3)
			end
		end
	end

	while true do
		local options = Economy.available(s)
		if #options == 0 then
			break
		end
		local cheapest = options[1]
		for _, u in options do
			if u.cost < cheapest.cost then
				cheapest = u
			end
		end
		-- wait until the till plus the bank covers it (check every second)
		while s.cash + s.till < cheapest.cost do
			advance(1)
		end
		if s.cash < cheapest.cost then
			advance(WALK_TO_TILL)
			Economy.collectTill(s)
		end
		advance(WALK_TO_BUTTON)
		assert(Economy.buy(s, cheapest.id), "could not buy " .. cheapest.id)
		Economy.claimGoals(s) -- goals pay out by themselves
		times[cheapest.id] = t
	end
	times.__end = t
	return times
end

local function mins(sec: number): string
	if sec < 120 then
		return string.format("%ds", math.floor(sec + 0.5))
	end
	return string.format("%.1f min", sec / 60)
end

local lastId = Config.Upgrades[#Config.Upgrades].id
print("Includes Friday Night Rushes (first one 7.5 min in) and goal rewards.")
print("Milestone            Target        Free play    With 2x Cash")
local free, double = simulate(1, 0), simulate(2, 0)
local rows = {
	{ "First upgrade", "under 20s", "fryer1" },
	{ "Kiosk", "about 5 min", "kiosk" },
	{ "Shop", "about 20 min", "shop" },
	{ "Shop complete", "60-90 min", "goldsign" },
	{ "Pier", "about 65 min", "pier" },
	{ "Pier complete", "100-130 min", lastId },
}
for _, r in rows do
	print(string.format("%-20s %-13s %-12s %s", r[1], r[2], mins(free[r[3]]), mins(double[r[3]])))
end
local b1, b1d = simulate(1, 1), simulate(2, 1)
withRushes = false
local nr = simulate(1, 0)
withRushes = true
print(string.format("%-20s %-13s %-12s %s", "2nd branch complete", "(+25%)", mins(b1[lastId]), mins(b1d[lastId])))
withVips = true
local v = simulate(1, 0)
withVips = false
print(string.format("Serving every VIP too: Kiosk %s, Shop %s, Pier complete %s", mins(v.kiosk), mins(v.shop), mins(v[lastId])))
print(string.format("No rushes at all: Kiosk %s, Shop %s, Pier complete %s", mins(nr.kiosk), mins(nr.shop), mins(nr[lastId])))
