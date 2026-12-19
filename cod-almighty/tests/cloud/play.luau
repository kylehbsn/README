--!nocheck
-- Real-server play test: plays a whole game from a fresh save to a second
-- branch using the game's own rules, saving to a REAL data store (a separate
-- test store, never player saves) along the way. Checks session locking
-- between two "servers", a reload matches what was saved, a paid cash pack
-- is given exactly once, and the remote rate limiter.
-- Not run by check.sh (it needs Roblox):
--   tools/cloud_run.sh tests/cloud/play.luau 200

local DataStoreService = game:GetService("DataStoreService")
local RS = game:GetService("ReplicatedStorage")
local S = game:GetService("ServerScriptService").Server

local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local SaveLogic = require(RS.Shared.SaveLogic)
local Purchases = require(RS.Shared.Purchases)
local RateLimit = require(S.RateLimit)

local out = {}
local function step(name, fn)
	local ok, err = pcall(fn)
	table.insert(out, (if ok then "OK   " else "FAIL ") .. name .. (if ok then "" else ": " .. tostring(err)))
end

local store = DataStoreService:GetDataStore("CodAlmightyCloudTest")
local key = "playtest_" .. os.time()
local function backend()
	return {
		update = function(k, transform)
			local ok, err = pcall(function()
				store:UpdateAsync(k, transform)
			end)
			return ok, if ok then nil else tostring(err)
		end,
	}
end
local function saverFor(jobId)
	return SaveLogic.new({ backend = backend(), jobId = jobId, now = os.time, wait = function() end })
end
local serverA = saverFor("server-A")
local serverB = saverFor("server-B")

local state
step("fresh save loads", function()
	local r = serverA:load(key)
	assert(r.ok and r.isNew, "expected a new save, got " .. tostring(r.reason))
	state = r.state
	assert(state.cash > 0, "no starting cash")
end)

step("second server is locked out", function()
	local r = serverB:load(key)
	assert(not r.ok and r.reason == "locked", "expected locked, got " .. tostring(r.ok) .. " " .. tostring(r.reason))
end)

-- Play: cook, a customer pays every 3 s, collect the till every few seconds, buy the cheapest upgrade
-- on offer, and open a branch when the shop is complete.
local played = 0
local timeline = {}
step("play to a second branch", function()
	local lastStage = Economy.currentStage(state)
	local dt = 1
	while played < 4 * 3600 and state.branches < 1 do
		Economy.cook(state, dt)
		played += dt
		if played % 3 == 0 then
			Economy.customerPays(state) -- a customer at the hatch
		end
		if played % 5 == 0 then
			Economy.collectTill(state)
		end
		local cheapest
		for _, u in Economy.available(state) do
			if not cheapest or u.cost < cheapest.cost then
				cheapest = u
			end
		end
		if cheapest and state.cash >= cheapest.cost then
			local ok, why = Economy.buy(state, cheapest.id)
			assert(ok, "couldn't buy " .. cheapest.id .. ": " .. tostring(why))
		end
		local stage = Economy.currentStage(state)
		if stage ~= lastStage then
			table.insert(timeline, stage .. " at " .. math.floor(played / 60 * 10) / 10 .. " min")
			lastStage = stage
		end
		if Economy.canOpenBranch(state) then
			table.insert(timeline, "shop complete at " .. math.floor(played / 60 * 10) / 10 .. " min")
			assert(Economy.openBranch(state), "openBranch failed")
		end
	end
	assert(state.branches == 1, "never reached a branch in 4 hours")
	assert(Economy.currentStage(state) == "Van", "branch didn't reset to the van")
	assert(Economy.multiplier(state) > 1, "branch bonus missing")
end)

step("buying something twice or too dear is refused", function()
	local u = Economy.available(state)[1]
	state.cash = 0
	local ok, why = Economy.buy(state, u.id)
	assert(not ok and why == "cash", "bought with no cash")
	assert(not Economy.buy(state, "not-a-real-upgrade"), "bought a made-up upgrade")
	state.cash = 1e12
	assert(Economy.buy(state, u.id))
	assert(not Economy.buy(state, u.id), "bought the same upgrade twice")
	state.cash = 1000
end)

step("save, release and reload on the other server", function()
	local ok, why = serverA:save(key, state, true)
	assert(ok, "save failed: " .. tostring(why))
	local r = serverB:load(key)
	assert(r.ok, "reload failed: " .. tostring(r.reason))
	local a, b = SaveLogic.serialize(state), SaveLogic.serialize(r.state)
	for k, v in a do
		if type(v) ~= "table" then
			assert(b[k] == v, "mismatch in " .. k .. ": " .. tostring(v) .. " vs " .. tostring(b[k]))
		end
	end
	assert(#r.state.owned == #state.owned, "owned upgrades differ")
	state = r.state
end)

step("old server can't overwrite after losing the lock", function()
	local ok, why = serverA:save(key, state, false)
	assert(not ok and why == "lost-lock", "expected lost-lock, got " .. tostring(ok) .. " " .. tostring(why))
end)

step("cash pack is given once, even if Roblox asks twice", function()
	local pack
	for _, p in Config.Products do
		if p.kind == "cash" and p.id ~= 0 then
			pack = p
			break
		end
	end
	assert(pack, "no cash pack configured")
	local before = state.cash
	local env = {
		getState = function()
			return state
		end,
		save = function()
			return (serverB:save(key, state, false))
		end,
		quote = function()
			return nil
		end,
		afterGrant = function() end,
	}
	local receipt = { PurchaseId = "test-" .. os.time(), PlayerId = 1, ProductId = pack.id }
	assert(Purchases.handleReceipt(receipt, env) == "granted", "first receipt not granted")
	local gained = state.cash - before
	assert(gained > 0, "no cash given")
	assert(Purchases.handleReceipt(receipt, env) == "granted", "repeat receipt not confirmed")
	assert(state.cash - before == gained, "cash given twice")
	-- a failed save means no cash and Roblox will try again later
	local failing = table.clone(env)
	failing.save = function()
		return false
	end
	local cash = state.cash
	local r2 = { PurchaseId = "test2-" .. os.time(), PlayerId = 1, ProductId = pack.id }
	assert(Purchases.handleReceipt(r2, failing) == "notyet", "granted without a save")
	assert(state.cash == cash, "cash kept after a failed save")
end)

step("rate limiter blocks spam", function()
	local limit = RateLimit.new(5, 10)
	local fake = { UserId = 1 } :: any
	local allowed = 0
	for _ = 1, 50 do
		if limit(fake) then
			allowed += 1
		end
	end
	assert(allowed == 5, "allowed " .. allowed .. " of 50")
end)

pcall(function()
	store:RemoveAsync(key)
end)

return table.concat(out, "\n") .. "\n\nTimeline:\n" .. table.concat(timeline, "\n")
