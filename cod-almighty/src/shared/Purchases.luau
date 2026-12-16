--!strict
-- Paid item rules. No Roblox services here, so the tests can check them.
--
-- Receipt rules (developer products):
--   * A PurchaseId already in the player's save is confirmed without granting
--     again, so nothing is ever given twice.
--   * The reward and the PurchaseId are saved together. Only when that save
--     works do we confirm the purchase. If it fails, the reward is taken back
--     out of memory and Roblox will offer the receipt again later.

local Config = require("./Config")
local Economy = require("./Economy")

local Purchases = {}

-- Receipts being saved right now. If Roblox sends the same one again
-- meanwhile, we say "not yet" rather than confirm a grant that might fail.
local inFlight: { [string]: boolean } = {}

function Purchases.passByKey(key: string): Config.PassDef?
	for _, p in Config.Passes do
		if p.key == key then
			return p
		end
	end
	return nil
end

function Purchases.productByKey(key: string): Config.ProductDef?
	for _, p in Config.Products do
		if p.key == key then
			return p
		end
	end
	return nil
end

-- Only items with a real (non-zero) ID can match a purchase.
function Purchases.productById(id: number): Config.ProductDef?
	if id == 0 then
		return nil
	end
	for _, p in Config.Products do
		if p.id == id then
			return p
		end
	end
	return nil
end

function Purchases.passById(id: number): Config.PassDef?
	if id == 0 then
		return nil
	end
	for _, p in Config.Passes do
		if p.id == id then
			return p
		end
	end
	return nil
end

-- Cash from a pack: a few minutes of your current earnings (without rushes
-- or 2x Cash), so it stays useful at every stage but never skips one.
function Purchases.packAmount(state: Economy.State, product: Config.ProductDef): number
	local seconds = product.seconds or 0
	local amount = Economy.incomePerSecond(state) * seconds
	return math.max(product.minimum or 0, math.floor(amount))
end

export type Receipt = { PurchaseId: string, PlayerId: number, ProductId: number }

export type Env = {
	-- the player's live state, or nil if they aren't here or their save
	-- didn't load (then we can't record the receipt safely)
	getState: (userId: number) -> Economy.State?,
	save: (userId: number) -> boolean,
	-- the pack amount we showed them, if recent
	quote: (userId: number, key: string) -> number?,
	-- run after a confirmed grant (start the rush, say thanks)
	afterGrant: (userId: number, product: Config.ProductDef, amount: number) -> (),
}

-- Returns "granted" (tell Roblox PurchaseGranted) or "notyet".
function Purchases.handleReceipt(receipt: Receipt, env: Env): string
	if inFlight[receipt.PurchaseId] then
		return "notyet"
	end
	local state = env.getState(receipt.PlayerId)
	if not state then
		return "notyet"
	end
	if table.find(state.receipts, receipt.PurchaseId) then
		return "granted" -- already given: just confirm again
	end
	local product = Purchases.productById(receipt.ProductId)
	if not product then
		return "notyet" -- not one of ours (or its ID isn't in Config yet)
	end

	local amount = 0
	if product.kind == "cash" then
		amount = env.quote(receipt.PlayerId, product.key) or Purchases.packAmount(state, product)
	end

	-- grant in memory, together with the receipt id
	state.cash += amount
	table.insert(state.receipts, receipt.PurchaseId)
	while #state.receipts > Config.Purchases.MaxReceipts do
		table.remove(state.receipts, 1)
	end

	inFlight[receipt.PurchaseId] = true
	local ok, saved = pcall(env.save, receipt.PlayerId)
	inFlight[receipt.PurchaseId] = nil
	if not ok or not saved then
		-- couldn't save: undo, and let Roblox ask again later
		state.cash -= amount -- (earnings made while saving are kept)
		local i = table.find(state.receipts, receipt.PurchaseId)
		if i then
			table.remove(state.receipts, i)
		end
		return "notyet"
	end
	env.afterGrant(receipt.PlayerId, product, amount)
	return "granted"
end

return Purchases
