--!strict
-- Game passes and developer products.
--   * Passes: checked on join, and again the moment a purchase finishes,
--     so they work straight away and on every rejoin.
--   * Products: one ProcessReceipt callback (see Purchases for the rules).
--   * Items whose ID is 0 show "Coming soon" and can't be bought.
-- The client only asks; every request is checked here.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Purchases = require(ReplicatedStorage.Shared.Purchases)
local Remotes = require(script.Parent.Remotes)
local RateLimit = require(script.Parent.RateLimit)

export type Hooks = {
	getState: (player: Player) -> Economy.State?, -- nil if not loaded/saving
	save: (player: Player) -> boolean,
	passChanged: (player: Player) -> (),
	grantedProduct: (player: Player, product: Config.ProductDef, amount: number) -> (),
}

local Shop = {}

local owned: { [Player]: { [string]: boolean } } = {}
-- Owner test: "on" acts as if every pass is owned, "off" as if none are.
-- No entry means real ownership.
local pretend: { [Player]: string } = {}
local quotes: { [Player]: { [string]: { amount: number, at: number } } } = {}
local hooks: Hooks? = nil

function Shop.has(player: Player, key: string): boolean
	local mode = pretend[player]
	if mode == "on" then
		return true
	elseif mode == "off" then
		return false
	end
	return Shop.reallyOwns(player, key)
end

-- Ownership as Roblox says, ignoring the owner test switch.
function Shop.reallyOwns(player: Player, key: string): boolean
	local o = owned[player]
	return o ~= nil and o[key] == true
end

-- Test menu (owner only, checked by TestMenu): mode is "on", "off" or nil
-- for real passes. Shown to the client as the PassTestMode attribute.
function Shop.setPretend(player: Player, mode: string?)
	pretend[player] = if mode == "on" or mode == "off" then mode else nil
	player:SetAttribute("PassTestMode", pretend[player] or "real")
	if hooks then
		hooks.passChanged(player)
	end
end

function Shop.pretendMode(player: Player): string?
	return pretend[player]
end

local function checkPass(player: Player, pass: Config.PassDef): boolean
	if pass.id == 0 then
		return false
	end
	local ok, result = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
	end)
	if not ok then
		warn("[Shop] Couldn't check pass " .. pass.key .. ": " .. tostring(result))
		return false
	end
	return result == true
end

local function loadPasses(player: Player)
	local o: { [string]: boolean } = {}
	owned[player] = o
	for _, pass in Config.Passes do
		if checkPass(player, pass) then
			o[pass.key] = true
		end
	end
	if hooks then
		hooks.passChanged(player)
	end
end

local function quoteFor(player: Player, key: string): number?
	local q = quotes[player] and quotes[player][key]
	if q and os.clock() - q.at < Config.Purchases.QuoteSeconds then
		return q.amount
	end
	return nil
end

-- What the shop screen shows. Prices are fetched by the client from Roblox.
local function catalogue(player: Player): { any }
	local list = {}
	local state = hooks and hooks.getState(player)
	for _, p in Config.Passes do
		table.insert(list, {
			key = p.key,
			kind = "pass",
			id = p.id,
			name = p.name,
			description = p.description,
			owned = Shop.reallyOwns(player, p.key),
		})
	end
	for _, p in Config.Products do
		local amount = nil
		if p.kind == "cash" and state then
			amount = Purchases.packAmount(state, p)
		end
		table.insert(list, {
			key = p.key,
			kind = p.kind,
			id = p.id,
			name = p.name,
			description = p.description,
			amount = amount,
		})
	end
	return list
end

function Shop.start(h: Hooks)
	hooks = h

	Players.PlayerAdded:Connect(loadPasses)
	for _, p in Players:GetPlayers() do
		task.spawn(loadPasses, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		owned[p] = nil
		pretend[p] = nil
		quotes[p] = nil
	end)

	-- A pass purchase finished: check with Roblox, then switch it on now.
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		local pass = Purchases.passById(passId)
		if not wasPurchased or not pass then
			return
		end
		if checkPass(player, pass) then
			local o = owned[player] or {}
			owned[player] = o
			o[pass.key] = true
			if hooks then
				hooks.passChanged(player)
			end
			Remotes.Notify:FireClient(player, "buy", "Thank you! " .. pass.name .. " is now on.")
		end
	end)

	-- Shop screen data
	local shopLimit = RateLimit.new(10, 10)
	Remotes.GetShop.OnServerInvoke = function(player: Player)
		if not shopLimit(player) then
			return {}
		end
		return catalogue(player)
	end

	-- Buy button: check it, then Roblox shows its own purchase prompt.
	local buyLimit = RateLimit.new(5, 10)
	Remotes.Buy.OnServerEvent:Connect(function(player: Player, key: unknown)
		if type(key) ~= "string" or not buyLimit(player) then
			return
		end
		local pass = Purchases.passByKey(key)
		if pass then
			if pass.id == 0 then
				Remotes.Notify:FireClient(player, "info", pass.name .. " is coming soon!")
			elseif not Shop.reallyOwns(player, key) then
				MarketplaceService:PromptGamePassPurchase(player, pass.id)
			end
			return
		end
		local product = Purchases.productByKey(key)
		if not product then
			return
		end
		if product.id == 0 then
			Remotes.Notify:FireClient(player, "info", product.name .. " is coming soon!")
			return
		end
		local state = hooks and hooks.getState(player)
		if not state then
			-- we couldn't record the purchase safely, so don't take their Robux
			Remotes.Notify:FireClient(player, "warn", "Your save isn't loaded, so the shop is off for now.")
			return
		end
		if product.kind == "cash" then
			-- remember the amount they were shown, so that's what they get
			quotes[player] = quotes[player] or {}
			quotes[player][key] = { amount = Purchases.packAmount(state, product), at = os.clock() }
		end
		MarketplaceService:PromptProductPurchase(player, product.id)
	end)

	-- The one and only receipt handler for developer products.
	MarketplaceService.ProcessReceipt = function(receipt)
		local ok, result = pcall(function()
			return Purchases.handleReceipt(receipt, {
				getState = function(userId: number)
					local player = Players:GetPlayerByUserId(userId)
					return if player and hooks then hooks.getState(player) else nil
				end,
				save = function(userId: number): boolean
					local player = Players:GetPlayerByUserId(userId)
					return player ~= nil and hooks ~= nil and hooks.save(player)
				end,
				quote = function(userId: number, key: string): number?
					local player = Players:GetPlayerByUserId(userId)
					return if player then quoteFor(player, key) else nil
				end,
				afterGrant = function(userId: number, product: Config.ProductDef, amount: number)
					local player = Players:GetPlayerByUserId(userId)
					if player then
						if quotes[player] then
							quotes[player][product.key] = nil
						end
						if hooks then
							hooks.grantedProduct(player, product, amount)
						end
					end
				end,
			})
		end)
		if not ok then
			warn("[Shop] Receipt error: " .. tostring(result))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if result == "granted" then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return Shop
