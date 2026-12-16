--!strict
local Test = require("./Test")
local Config = require("../src/shared/Config")
local Economy = require("../src/shared/Economy")
local Purchases = require("../src/shared/Purchases")
local SaveLogic = require("../src/shared/SaveLogic")

local it, eq, ok = Test.it, Test.eq, Test.ok

-- Give the products pretend IDs for these tests, then put them back.
local function withIds(fn: () -> ())
	local saved = {}
	for i, p in Config.Products do
		saved[i] = p.id
		p.id = 1000 + i
	end
	local okRun, err = pcall(fn)
	for i, p in Config.Products do
		p.id = saved[i]
	end
	if not okRun then
		error(err, 0)
	end
end

local function env(state: Economy.State?, saveWorks: boolean)
	local log = { saves = 0, granted = {} :: { string } }
	local e: Purchases.Env = {
		getState = function()
			return state
		end,
		save = function()
			log.saves += 1
			return saveWorks
		end,
		quote = function()
			return nil
		end,
		afterGrant = function(_, product)
			table.insert(log.granted, product.key)
		end,
	}
	return e, log
end

local function productId(key: string): number
	return (Purchases.productByKey(key) :: Config.ProductDef).id
end

it("every paid item starts with ID 0 (Coming soon) and has a name", function()
	for _, p in Config.Passes do
		eq(p.id, 0, p.key)
		ok(#p.name > 0)
	end
	for _, p in Config.Products do
		eq(p.id, 0, p.key)
	end
	eq(#Config.Passes, 4)
	eq(#Config.Products, 4)
end)

it("an ID of 0 never matches a purchase", function()
	eq(Purchases.productById(0), nil)
	eq(Purchases.passById(0), nil)
end)

it("cash pack grants once, saves, and confirms", function()
	withIds(function()
		local s = Economy.newState()
		local e, log = env(s, true)
		local r = { PurchaseId = "abc", PlayerId = 1, ProductId = productId("CashSmall") }
		eq(Purchases.handleReceipt(r, e), "granted")
		eq(s.cash, Config.Start.Cash + 120, "£1/s x 120s")
		eq(log.saves, 1)
		eq(log.granted[1], "CashSmall")
	end)
end)

it("the same receipt twice is confirmed but never granted twice", function()
	withIds(function()
		local s = Economy.newState()
		local e, log = env(s, true)
		local r = { PurchaseId = "abc", PlayerId = 1, ProductId = productId("CashLarge") }
		eq(Purchases.handleReceipt(r, e), "granted")
		local cash = s.cash
		eq(Purchases.handleReceipt(r, e), "granted")
		eq(s.cash, cash, "no extra cash")
		eq(#log.granted, 1)
	end)
end)

it("if saving fails: not confirmed, reward taken back, can be granted later", function()
	withIds(function()
		local s = Economy.newState()
		local e = env(s, false)
		local r = { PurchaseId = "x1", PlayerId = 1, ProductId = productId("CashMedium") }
		eq(Purchases.handleReceipt(r, e), "notyet")
		eq(s.cash, Config.Start.Cash)
		eq(#s.receipts, 0)
		local e2 = env(s, true)
		eq(Purchases.handleReceipt(r, e2), "granted")
		eq(s.cash, Config.Start.Cash + 420)
	end)
end)

it("player not here or save not loaded: not confirmed", function()
	withIds(function()
		local e = env(nil, true)
		eq(Purchases.handleReceipt({ PurchaseId = "a", PlayerId = 1, ProductId = productId("ServerRush") }, e), "notyet")
	end)
end)

it("unknown product: not confirmed, nothing changes", function()
	local s = Economy.newState()
	local e, log = env(s, true)
	eq(Purchases.handleReceipt({ PurchaseId = "a", PlayerId = 1, ProductId = 999 }, e), "notyet")
	eq(log.saves, 0)
	eq(s.cash, Config.Start.Cash)
end)

it("server rush: receipt saved first, then the rush starts", function()
	withIds(function()
		local s = Economy.newState()
		local e, log = env(s, true)
		eq(Purchases.handleReceipt({ PurchaseId = "r", PlayerId = 1, ProductId = productId("ServerRush") }, e), "granted")
		eq(s.cash, Config.Start.Cash, "a rush gives no cash")
		eq(log.granted[1], "ServerRush")
		eq(s.receipts[1], "r")
	end)
end)

it("uses the amount the player was shown", function()
	withIds(function()
		local s = Economy.newState()
		local e = env(s, true)
		e.quote = function()
			return 777
		end
		Purchases.handleReceipt({ PurchaseId = "q", PlayerId = 1, ProductId = productId("CashSmall") }, e)
		eq(s.cash, Config.Start.Cash + 777)
	end)
end)

it("cash packs scale with progress but stay a few minutes' worth", function()
	local s = Economy.newState()
	local large = Purchases.productByKey("CashLarge") :: Config.ProductDef
	eq(Purchases.packAmount(s, large), 1500, "minimum at the start")
	s.cash = 1e12
	for _, u in Config.Upgrades do
		if u.stage == "Van" and u.kind ~= "stage" then
			Economy.buy(s, u.id)
		end
	end
	Economy.buy(s, "kiosk") -- £75/s
	eq(Purchases.packAmount(s, large), 75 * 1200)
	ok(Purchases.packAmount(s, large) < 1e12)
end)

it("only the last 100 receipts are kept", function()
	withIds(function()
		local s = Economy.newState()
		local e = env(s, true)
		for i = 1, 105 do
			Purchases.handleReceipt({ PurchaseId = "p" .. i, PlayerId = 1, ProductId = productId("ServerRush") }, e)
		end
		eq(#s.receipts, Config.Purchases.MaxReceipts)
		eq(s.receipts[1], "p6")
	end)
end)

it("receipts are saved and loaded with the rest of the save", function()
	local s = Economy.newState()
	table.insert(s.receipts, "keep-me")
	local back = SaveLogic.deserialize(SaveLogic.serialize(s))
	eq(back.receipts[1], "keep-me")
end)

return nil
