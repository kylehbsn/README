--!strict
-- The shop. Only opens when you tap SHOP: no pop-ups, no pressure.
-- Prices and icons come live from Roblox. Items with ID 0 say "Coming soon".
-- Cash packs show the exact amount you'd get before you buy.
-- Cards sit in a grid: two across on big screens, one on phones.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Modal = require(script.Parent.Modal)
local Responsive = require(script.Parent.Responsive)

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

type Info = { price: number?, icon: number? }
local infos: { [string]: Info } = {}

local C = Style.Colour
local ACCENT = { pass = C.orange, rush = C.red, cash = C.green }
local FALLBACK_ICON = {
	DoubleCash = "bolt",
	AutoCollect = "till",
	GoldenChippy = "crown",
	Bodyguard = "shield",
	ServerRush = "flame",
}
local SECTIONS = {
	{ kinds = { pass = true }, title = "Game passes", note = "Yours for good, on every visit." },
	{ kinds = { rush = true }, title = "Boosts", note = "Everyone in the server gets it. Nice!" },
	{ kinds = { cash = true }, title = "Cash packs", note = "Grows with your chippy." },
}

-- Live price and icon from Roblox (cached; nil fields if Roblox didn't answer).
local function liveInfo(item: Item): Info
	if item.id == 0 then
		return {}
	end
	local cacheKey = item.kind .. ":" .. item.id
	if infos[cacheKey] then
		return infos[cacheKey]
	end
	local infoType = if item.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(item.id, infoType)
	end)
	if not ok or type(info) ~= "table" then
		return {}
	end
	local result: Info = {
		price = if type(info.PriceInRobux) == "number" then info.PriceInRobux else nil,
		icon = if type(info.IconImageAssetId) == "number" and info.IconImageAssetId ~= 0
			then info.IconImageAssetId
			else nil,
	}
	infos[cacheKey] = result
	return result
end

local CARD_H = 184

local function card(parent: Instance, item: Item, order: number)
	local accent = ACCENT[item.kind] or C.orange
	local f = Style.card(parent, "Item_" .. item.key, order)
	Style.pad(f, 12)

	local art = Style.make("Frame", {
		Name = "Art",
		Size = UDim2.fromOffset(76, 76),
		BackgroundColor3 = accent,
	}, f)
	Style.corner(art, 16)
	Style.gradient(art, Style.lighten(accent, 0.25), accent)
	local glyph = Style.icon(art, if item.kind == "cash" then "coin" else FALLBACK_ICON[item.key] or "star", 46)
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	local photo = Style.make("ImageLabel", {
		Name = "Photo_" .. item.key, -- (the layout test uses the key to find the picture)
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Image = "",
		Visible = false,
	}, art)
	Style.corner(photo, 16)

	local name = Style.text(f, {
		name = "Name",
		text = item.name,
		size = Style.Text.label,
		font = Style.Font.display,
		colour = Style.darken(accent, 0.15),
		box = UDim2.new(1, -88, 0, 26),
	})
	name.Position = UDim2.fromOffset(88, 0)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local desc = Style.text(f, {
		name = "Description",
		text = item.description,
		size = Style.Text.small,
		font = Style.Font.medium,
		colour = C.muted,
		wrap = true,
		valign = Enum.TextYAlignment.Top,
		box = UDim2.new(1, -88, 0, 70),
	})
	desc.Position = UDim2.fromOffset(88, 28)
	desc.TextTruncate = Enum.TextTruncate.AtEnd

	local b = Style.button(f, {
		name = "Buy",
		text = "...",
		colour = accent,
		size = UDim2.new(1, 0, 0, Style.TAP),
		textSize = Style.Text.body,
	})
	b.AnchorPoint = Vector2.new(0, 1)
	b.Position = UDim2.fromScale(0, 1)

	if item.kind == "cash" then
		local get = Style.text(f, {
			name = "Amount",
			text = if item.amount then "You get " .. Economy.formatCash(item.amount) else "Amount shows once your save loads",
			size = Style.Text.small,
			font = Style.Font.heavy,
			colour = C.green,
			box = UDim2.new(1, -88, 0, 20),
		})
		get.AnchorPoint = Vector2.new(0, 1)
		get.Position = UDim2.new(0, 88, 1, -Style.TAP - 8)
		desc.Size = UDim2.new(1, -88, 0, 46)
	end

	task.spawn(function()
		local info = liveInfo(item)
		if info.icon and photo.Parent then
			photo.Image = "rbxassetid://" .. info.icon
			photo.Visible = true
			glyph.Visible = false
		end
	end)

	if item.id == 0 then
		Style.setButton(b, "Coming soon", C.grey)
		b.Active = false
		return
	end
	if item.owned then
		Style.setButton(b, "Owned · thank you!", C.green)
		b.Active = false
		return
	end
	if item.kind == "cash" and not item.amount then
		Style.setButton(b, "Not available right now", C.grey)
		b.Active = false
		return
	end
	task.spawn(function()
		local info = liveInfo(item)
		if b.Parent then
			Style.setButton(b, if info.price then "R$ " .. info.price else "Buy")
		end
	end)
	b.Activated:Connect(function()
		Ctx.send("Buy", item.key)
	end)
end

function Shop.start(root: Frame, menuButton: GuiButton)
	local panel = Modal.create(root, {
		name = "ShopPanel",
		title = "Chippy Shop",
		icon = "cart",
		accent = C.orange,
		max = Vector2.new(820, 640),
	})
	local body = panel.body
	local grids: { UIGridLayout } = {}

	local function columns(): number
		local width = body.AbsoluteSize.X / Responsive.info().scale
		return if width >= 640 then 2 else 1
	end
	local function sizeGrids()
		local cols = columns()
		for _, g in grids do
			g.CellSize = UDim2.new(1 / cols, if cols == 2 then -6 else 0, 0, CARD_H)
		end
	end
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeGrids)

	local busy = false
	local function fill()
		if busy then
			return
		end
		busy = true
		Modal.clear(body)
		table.clear(grids)
		local intro = Style.text(body, {
			name = "Intro",
			text = "Everything here is optional. You can do it all for free!",
			size = Style.Text.body,
			font = Style.Font.bold,
			colour = C.muted,
			align = Enum.TextXAlignment.Center,
			autoY = true,
			order = 0,
		})
		intro.Name = "Intro"
		local ok, items = Ctx.invoke("GetShop")
		if not ok or type(items) ~= "table" or #items == 0 then
			Style.text(body, {
				name = "Error",
				text = "The shop's having a cuppa. Try again in a moment.",
				size = Style.Text.label,
				colour = C.red,
				align = Enum.TextXAlignment.Center,
				autoY = true,
				order = 1,
			})
			busy = false
			return
		end
		for s, section in SECTIONS do
			local mine = {}
			for _, raw in items :: { any } do
				if type(raw) == "table" and type(raw.key) == "string" and type(raw.id) == "number" and section.kinds[raw.kind] then
					table.insert(mine, raw :: Item)
				end
			end
			if #mine > 0 then
				local head = Style.make("Frame", {
					Name = "Section" .. s,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 44),
					LayoutOrder = s * 10,
				}, body)
				local t = Style.text(head, {
					text = section.title,
					size = Style.Text.title,
					font = Style.Font.display,
					colour = C.ink,
					box = UDim2.new(1, 0, 0, 28),
				})
				t.Name = "Title"
				local n = Style.text(head, {
					text = section.note,
					size = Style.Text.small,
					font = Style.Font.medium,
					colour = C.muted,
					box = UDim2.new(1, 0, 0, 18),
				})
				n.Name = "Note"
				n.Position = UDim2.fromOffset(0, 26)
				local gridFrame = Style.make("Frame", {
					Name = "Grid" .. s,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = s * 10 + 1,
				}, body)
				local grid = Style.make("UIGridLayout", {
					CellPadding = UDim2.fromOffset(12, 12),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}, gridFrame)
				table.insert(grids, grid)
				for i, item in mine do
					card(gridFrame, item, i)
				end
			end
		end
		sizeGrids()
		busy = false
	end

	panel.onOpen(fill)
	menuButton.Activated:Connect(function()
		panel.toggle()
	end)
	-- refresh "Owned" straight after a pass purchase
	Ctx.watch({ "DoubleCash", "AutoCollect", "GoldenChippy", "Bodyguard" }, function()
		if panel.isOpen() then
			task.spawn(fill)
		end
	end)
	return panel
end

return Shop
