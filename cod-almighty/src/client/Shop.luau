--!strict
-- The shop screen. Only opens when you tap SHOP: no pop-ups, no pressure.
-- Prices come live from Roblox. Items with ID 0 say "Coming soon".
-- Cash packs show the exact amount you'd get before you buy.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Ui = require(script.Parent.Ui)

local Shop = {}

type Item = {
	key: string,
	kind: string,
	id: number,
	name: string,
	description: string,
	owned: boolean?,
	amount: number?,
}

local prices: { [string]: number } = {} -- "pass:123" -> Robux

local function livePrice(item: Item): number?
	if item.id == 0 then
		return nil
	end
	local cacheKey = (if item.kind == "pass" then "pass:" else "product:") .. item.id
	if prices[cacheKey] then
		return prices[cacheKey]
	end
	local infoType = if item.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(item.id, infoType)
	end)
	if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
		prices[cacheKey] = info.PriceInRobux
		return info.PriceInRobux
	end
	return nil
end

local COLOURS = {
	pass = Color3.fromRGB(240, 170, 30),
	rush = Color3.fromRGB(240, 120, 40),
	cash = Color3.fromRGB(70, 180, 90),
}

function Shop.start(gui: ScreenGui, closeOthers: () -> ())
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local getShop = remotes:WaitForChild("GetShop") :: RemoteFunction
	local buy = remotes:WaitForChild("Buy") :: RemoteEvent

	local open = Ui.edgeButton(gui, "SHOP", Color3.fromRGB(240, 150, 20), 0)
	open.Name = "ShopButton"
	local panel, list = Ui.panel(gui, "ShopPanel", Vector2.new(520, 620))

	local busy = false
	local function card(item: Item, order: number)
		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, -8, 0, 0)
		frame.AutomaticSize = Enum.AutomaticSize.Y
		frame.BackgroundColor3 = Color3.new(1, 1, 1)
		frame.LayoutOrder = order
		frame.Parent = list
		Ui.corner(frame)
		Ui.pad(frame, 10)
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = frame

		local name = Ui.label(frame, item.name, 30, COLOURS[item.kind] or COLOURS.pass)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.LayoutOrder = 1
		local desc = Ui.label(frame, item.description, 0, Ui.INK)
		desc.TextScaled = false
		desc.TextSize = 18
		desc.TextWrapped = true
		desc.AutomaticSize = Enum.AutomaticSize.Y
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.LayoutOrder = 2
		if item.kind == "cash" then
			local get = Ui.label(
				frame,
				if item.amount then "You get exactly " .. Economy.formatCash(item.amount) else "Amount shows once your save loads",
				26,
				Color3.fromRGB(40, 150, 60)
			)
			get.TextXAlignment = Enum.TextXAlignment.Left
			get.LayoutOrder = 3
		end

		local b = Ui.button(frame, "...", COLOURS[item.kind] or COLOURS.pass)
		b.LayoutOrder = 4
		if item.id == 0 then
			b.Text = "Coming soon"
			b.BackgroundColor3 = Color3.fromRGB(150, 150, 160)
			b.AutoButtonColor = false
			return
		end
		if item.owned then
			b.Text = "Owned - thank you!"
			b.BackgroundColor3 = Color3.fromRGB(70, 180, 90)
			b.AutoButtonColor = false
			return
		end
		if item.kind == "cash" and not item.amount then
			b.Text = "Not available right now"
			b.BackgroundColor3 = Color3.fromRGB(150, 150, 160)
			b.AutoButtonColor = false
			return
		end
		task.spawn(function()
			local price = livePrice(item)
			if b.Parent then
				b.Text = if price then "Buy for R$ " .. price else "Buy"
			end
		end)
		b.Activated:Connect(function()
			buy:FireServer(item.key)
		end)
	end

	local function fill()
		if busy then
			return
		end
		busy = true
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local title = Ui.label(list, "Chippy Shop", 40, Color3.fromRGB(240, 150, 20))
		title.LayoutOrder = 0
		local note = Ui.label(list, "Everything here is optional. You can do it all for free!", 22, Ui.INK)
		note.LayoutOrder = 1
		local close = Ui.button(list, "Close", Color3.fromRGB(90, 90, 110))
		close.LayoutOrder = 999
		close.Activated:Connect(function()
			panel.Visible = false
		end)

		local ok, items = pcall(function()
			return getShop:InvokeServer()
		end)
		if not ok or type(items) ~= "table" or #items == 0 then
			local err = Ui.label(list, "The shop's having a cuppa. Try again in a moment.", 30, Color3.fromRGB(200, 70, 60))
			err.LayoutOrder = 2
			busy = false
			return
		end
		for i, raw in items :: { any } do
			if type(raw) == "table" and type(raw.key) == "string" and type(raw.id) == "number" then
				card(raw :: Item, 10 + i)
			end
		end
		busy = false
	end

	open.Activated:Connect(function()
		local show = not panel.Visible
		closeOthers()
		panel.Visible = show
		if show then
			task.spawn(fill)
		end
	end)
	-- refresh "Owned" straight after a pass purchase
	local player = game:GetService("Players").LocalPlayer
	for _, attr in { "DoubleCash", "AutoCollect", "GoldenChippy", "Bodyguard" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			if panel.Visible then
				task.spawn(fill)
			end
		end)
	end
	return panel
end

return Shop
