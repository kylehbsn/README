--!strict
-- The always-on display: money, stage progress, the rush timer, the menu
-- buttons and pop-up messages. It only shows what the server says.
--
-- Layouts (see Responsive):
--   wide   - money top-left, stage top-right, rush top-centre, menu down the left
--   short  - landscape phones: money, then the menu as a row, all along the top,
--            rush under the stage card; the bottom stays clear for thumbs
--   narrow - portrait phones: money and stage share the top, then the rush
--            timer, then the menu as a row; the bottom stays clear for thumbs

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Responsive = require(script.Parent.Responsive)

local Hud = {}

export type Hud = {
	root: Frame,
	toast: (text: string, colour: Color3, icon: string?) -> (),
	toastArea: Frame,
	addMenu: (name: string, icon: string, label: string, colour: Color3, order: number) -> TextButton,
	cashCard: Frame,
	refresh: () -> (),
	setRush: (now: number) -> (),
}

local C = Style.Colour
local M = 16 -- screen margin

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function Hud.create(root: Frame): Hud
	------------------------------------------------------------------ money card
	local cashCard = Style.glass(root, "CashCard")
	cashCard:SetAttribute("HudBlock", true)
	local coin = Style.icon(cashCard, "coin", 52)
	coin.Name = "Coin"
	coin.Position = UDim2.fromOffset(12, 12)
	local cash = Style.text(cashCard, {
		name = "Cash",
		text = "£0",
		font = Style.Font.display,
		colour = C.gold,
		scaled = { min = 18, max = 36 },
		box = UDim2.new(1, -86, 0, 40),
	})
	cash.Position = UDim2.fromOffset(74, 8)
	local cashStroke = Style.make("UIStroke", { Color = Style.darken(C.goldDeep, 0.5), Thickness = 1.5, Transparency = 0.3 }, cash)
	cashStroke.Name = "TextStroke"
	-- row under the money: income and till
	local row = Style.make("Frame", {
		Name = "Row",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(74, 50),
		Size = UDim2.new(1, -84, 0, 26),
	}, cashCard)
	-- the chips sit in a holder that shrinks to fit when the numbers get long,
	-- so they never spill out of the card on small screens
	local holder = Style.make("Frame", {
		Name = "Chips",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
	}, row)
	Style.list(holder, true, 8, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
	local fit = Style.make("UIScale", { Name = "Fit" }, holder)
	local function refit()
		local natural = holder.AbsoluteSize.X / fit.Scale
		if natural > 0 and row.AbsoluteSize.X > 0 then
			-- whole 5% steps keep the text crisp (odd scales can clip a pixel)
			local want = math.min(1, math.floor(row.AbsoluteSize.X / natural * 20) / 20)
			if math.abs(want - fit.Scale) > 0.005 then
				fit.Scale = want
			end
		end
	end
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	local function chip(name: string, icon: string, colour: Color3, order: number): TextLabel
		local f = Style.make("Frame", {
			Name = name,
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.65,
			Size = UDim2.fromOffset(0, 26),
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = order,
		}, holder)
		Style.corner(f, 13)
		Style.pad(f, 0, 10, 0, 6)
		Style.list(f, true, 4, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
		local ic = Style.icon(f, icon, 16, colour)
		ic.LayoutOrder = 1
		local t = Style.text(f, {
			name = "Value",
			size = Style.Text.small,
			font = Style.Font.heavy,
			colour = colour,
			box = UDim2.fromOffset(0, 26),
			order = 2,
		})
		t.AutomaticSize = Enum.AutomaticSize.X
		return t
	end
	local income = chip("Income", "bolt", C.mint, 1)
	local till = chip("Till", "till", Color3.fromRGB(255, 236, 200), 2)
	local stars = chip("Rating", "star", C.gold, 3)

	------------------------------------------------------------------ stage card
	local stageCard = Style.glass(root, "StageCard")
	stageCard:SetAttribute("HudBlock", true)
	stageCard.AnchorPoint = Vector2.new(1, 0)
	local stageBadge = Style.make("Frame", {
		Name = "Badge",
		BackgroundColor3 = C.orange,
		Size = UDim2.fromOffset(44, 44),
		Position = UDim2.fromOffset(12, 12),
	}, stageCard)
	Style.corner(stageBadge, 12)
	Style.gradient(stageBadge, Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200))
	local stageIcon = Style.icon(stageBadge, "shop", 28)
	stageIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	stageIcon.Position = UDim2.fromScale(0.5, 0.5)
	local stageName = Style.text(stageCard, {
		name = "Stage",
		text = "VAN",
		font = Style.Font.display,
		colour = C.white,
		size = 24,
		box = UDim2.new(1, -78, 0, 28),
	})
	stageName.Position = UDim2.fromOffset(66, 8)
	stageName.TextTruncate = Enum.TextTruncate.AtEnd
	local stageNext = Style.text(stageCard, {
		name = "Next",
		text = "",
		font = Style.Font.bold,
		colour = Color3.fromRGB(200, 214, 236),
		size = Style.Text.tiny,
		box = UDim2.new(1, -78, 0, 18),
	})
	stageNext.Position = UDim2.fromOffset(66, 36)
	stageNext.TextTruncate = Enum.TextTruncate.AtEnd
	local barHolder = Style.make("Frame", {
		Name = "BarHolder",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 1, -22),
		Size = UDim2.new(1, -24, 0, 12),
	}, stageCard)
	local _, setStage = Style.progress(barHolder, C.gold, 12)

	------------------------------------------------------------------ rush pill
	local rush = Style.make("Frame", {
		Name = "RushPill",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = C.navy,
		BackgroundTransparency = 0.18,
		Size = UDim2.fromOffset(230, 44),
	}, root)
	rush:SetAttribute("HudBlock", true)
	Style.corner(rush, 22)
	local rushStroke = Style.stroke(rush, C.white, 1.5, 0.82)
	local rushGrad = Style.gradient(rush, Color3.new(1, 1, 1), Color3.fromRGB(170, 180, 200))
	local rushInner = Style.make("Frame", { Name = "Inner", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, rush)
	Style.list(rushInner, true, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local rushIcon = Style.icon(rushInner, "clock", 22, C.gold)
	rushIcon.LayoutOrder = 1
	local rushText = Style.text(rushInner, {
		name = "RushText",
		text = "Rush soon",
		size = Style.Text.body,
		font = Style.Font.heavy,
		colour = C.white,
		box = UDim2.fromOffset(0, 44),
		order = 2,
	})
	rushText.AutomaticSize = Enum.AutomaticSize.X

	------------------------------------------------------------------ menu
	local menu = Style.make("Frame", {
		Name = "Menu",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.new(),
	}, root)
	menu:SetAttribute("HudBlock", true)
	local menuLayout = Style.list(menu, false, 10, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Top)
	local menuButtons: { TextButton } = {}
	local tileSize = 76
	local maxTile = 76
	local rowSpace: number? = nil -- room for a row of tiles (nil = a column)

	local fitMenu: () -> ()

	local function styleTile(b: TextButton)
		b.Size = UDim2.fromOffset(tileSize, tileSize)
		local label = b:FindFirstChild("Label") :: TextLabel?
		local icon = b:FindFirstChild("Icon") :: ImageLabel?
		local compact = tileSize < 70
		if label then
			label.Visible = not compact
		end
		if icon then
			icon.Size = UDim2.fromOffset(if compact then 30 else 34, if compact then 30 else 34)
			icon.Position = UDim2.new(0.5, 0, if compact then 0.5 else 0.42, 0)
		end
	end

	-- Shrink the tiles so a row of them always fits (phones have little room).
	fitMenu = function()
		local n = 0
		for _, b in menuButtons do
			if b.Visible then
				n += 1
			end
		end
		tileSize = maxTile
		local gap = if maxTile < 70 then 8 else 10
		if rowSpace and n > 0 then
			tileSize = math.min(maxTile, math.floor((rowSpace - (n - 1) * gap) / n))
			gap = if tileSize < 70 then 8 else 10
			tileSize = math.min(maxTile, math.floor((rowSpace - (n - 1) * gap) / n))
		end
		menuLayout.Padding = UDim.new(0, gap)
		for _, b in menuButtons do
			styleTile(b)
		end
	end

	local function addMenu(name: string, icon: string, label: string, colour: Color3, order: number): TextButton
		local b = Style.make("TextButton", {
			Name = name,
			BackgroundColor3 = colour,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = order,
		}, menu)
		Style.corner(b, 18)
		Style.gradient(b, Color3.new(1, 1, 1), Color3.fromRGB(205, 205, 205))
		Style.stroke(b, Style.darken(colour, 0.4), 2, 0.1)
		local ic = Style.icon(b, icon, 34)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		local t = Style.text(b, {
			name = "Label",
			text = label,
			size = Style.Text.tiny,
			font = Style.Font.heavy,
			colour = C.white,
			align = Enum.TextXAlignment.Center,
			box = UDim2.new(1, -6, 0, 18),
		})
		t.AnchorPoint = Vector2.new(0.5, 1)
		t.Position = UDim2.new(0.5, 0, 1, -6)
		t.TextScaled = true
		t.TextWrapped = false
		Style.make("UITextSizeConstraint", { MaxTextSize = Style.Text.tiny, MinTextSize = 12 }, t)
		Style.interact(b)
		table.insert(menuButtons, b)
		b:GetPropertyChangedSignal("Visible"):Connect(fitMenu)
		fitMenu()
		return b
	end

	------------------------------------------------------------------ toasts
	local toasts = Style.make("Frame", {
		Name = "Toasts",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(440, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 15,
	}, root)
	toasts:SetAttribute("HudBlock", true)
	Style.list(toasts, false, 8, Enum.HorizontalAlignment.Center)

	local order = 0
	local maxToasts = 3 -- fewer on short screens
	local function toast(message: string, colour: Color3, icon: string?)
		local live: { GuiObject } = {}
		for _, c in toasts:GetChildren() do
			if c:IsA("GuiObject") and c.Name == "Toast" and c:GetAttribute("Gone") ~= true then
				table.insert(live, c)
			end
		end
		table.sort(live, function(a: GuiObject, b: GuiObject)
			return a.LayoutOrder < b.LayoutOrder
		end)
		while #live >= maxToasts do
			local oldest = table.remove(live, 1)
			if oldest then
				oldest:Destroy()
			end
		end
		order += 1
		local t = Style.make("Frame", {
			Name = "Toast",
			BackgroundColor3 = C.navy,
			BackgroundTransparency = 0.08,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order,
			ZIndex = 15,
		}, toasts)
		Style.corner(t, 14)
		Style.stroke(t, colour, 2, 0.1)
		Style.pad(t, 8, 14, 8, 10)
		Style.list(t, true, 10, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
		local dot = Style.make("Frame", {
			Name = "Dot",
			Size = UDim2.fromOffset(30, 30),
			BackgroundColor3 = colour,
			LayoutOrder = 1,
			ZIndex = 15,
		}, t)
		Style.corner(dot, 15)
		local ic = Style.icon(dot, icon or "star", 18)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.fromScale(0.5, 0.5)
		ic.ZIndex = 15
		local label = Style.text(t, {
			name = "Message",
			text = message,
			size = Style.Text.body,
			font = Style.Font.bold,
			colour = C.white,
			wrap = true,
			box = UDim2.new(1, -40, 0, 0),
			order = 2,
		})
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.ZIndex = 15
		Style.popIn(t)
		task.delay(3.2, function()
			if t.Parent then
				t:SetAttribute("Gone", true)
				Style.tween(t, 0.3, { BackgroundTransparency = 1 })
				Style.tween(label, 0.3, { TextTransparency = 1 })
				Style.tween(dot, 0.3, { BackgroundTransparency = 1 })
				Style.tween(ic, 0.3, { ImageTransparency = 1 })
				task.delay(0.32, function()
					t:Destroy()
				end)
			end
		end)
	end

	------------------------------------------------------------------ layout
	-- Cards keep their inside layout and just shrink on small screens.
	local hudScales: { UIScale } = {}
	for _, card in { cashCard, stageCard, rush } do
		table.insert(hudScales, Style.make("UIScale", { Name = "HudScale" }, card))
	end
	local function setHudScale(k: number)
		for _, sc in hudScales do
			sc.Scale = k
		end
	end
	Responsive.onChange(function(info)
		local w = info.size.X
		local bar = if info.layout == "short" then Responsive.topbar() else nil
		if bar then
			-- landscape phones: the money and the menu buttons go up into the
			-- empty part of Roblox's top bar, next to its own buttons; the stage
			-- card and rush timer sit tight in the top-right corner below it
			local scale = info.scale
			local barH = bar.height / scale -- in design units
			local k = math.min(0.72, (bar.height - 10) / (84 * scale))
			setHudScale(k)
			local h = 84 * k
			local cashW = 270 * k
			local left = bar.left / scale + 8
			local right = math.min(w, bar.right / scale) - 4
			local rowY = -barH + (barH - h) / 2 + 2 -- level with Roblox's buttons
			cashCard.Size = UDim2.fromOffset(270, 84)
			cashCard.Position = UDim2.fromOffset(left, rowY)
			maxTile = math.min(56, math.floor(h))
			rowSpace = right - (left + cashW + 8)
			menuLayout.FillDirection = Enum.FillDirection.Horizontal
			menu.Position = UDim2.fromOffset(left + cashW + 8, rowY + (h - maxTile) / 2)
			local edge = 6
			stageCard.Size = UDim2.fromOffset(250, 84)
			stageCard.AnchorPoint = Vector2.new(1, 0)
			stageCard.Position = UDim2.new(1, -edge, 0, edge)
			rush.Size = UDim2.fromOffset(250, 44)
			rush.AnchorPoint = Vector2.new(1, 0)
			rush.Position = UDim2.new(1, -edge, 0, edge + h + 4)
			toasts.Position = UDim2.new(0.5, 0, 0, edge)
			toasts.Size = UDim2.fromOffset(math.clamp(w - 2 * (250 * k + edge + 12), 280, 380), 0)
			maxToasts = if info.size.Y < 400 then 1 else 2
		elseif info.layout == "short" then
			-- landscape phones: one slim strip along the top: money, the menu
			-- buttons, then the stage; the rush pill tucked under the stage
			local k = 0.72
			setHudScale(k)
			local h = 84 * k
			local cashW, stageW = 270 * k, 250 * k
			cashCard.Size = UDim2.fromOffset(270, 84)
			cashCard.Position = UDim2.fromOffset(M, M)
			stageCard.Size = UDim2.fromOffset(250, 84)
			stageCard.AnchorPoint = Vector2.new(1, 0)
			stageCard.Position = UDim2.new(1, -M, 0, M)
			rush.Size = UDim2.fromOffset(250, 44)
			rush.AnchorPoint = Vector2.new(1, 0)
			rush.Position = UDim2.new(1, -M, 0, M + h + 6)
			maxTile = 56
			rowSpace = w - 2 * M - cashW - stageW - 20
			menuLayout.FillDirection = Enum.FillDirection.Horizontal
			menu.Position = UDim2.fromOffset(M + cashW + 10, M + (h - 56) / 2)
			toasts.Position = UDim2.new(0.5, 0, 0, M + h + 10)
			-- narrow enough to stay clear of the thumbstick on the left
			toasts.Size = UDim2.fromOffset(math.clamp(w - 560, 320, 380), 0)
			-- very short screens only have room for one message at a time
			maxToasts = if info.size.Y < 400 then 1 else 2
		elseif info.layout == "narrow" then
			-- portrait phones: money and stage side by side in one slim row,
			-- the menu in a row under them, then the rush pill
			local k = 0.8
			setHudScale(k)
			local h = 84 * k
			local full = w - M * 2
			local half = (full - 8) / 2
			cashCard.Size = UDim2.fromOffset(half / k, 84)
			cashCard.Position = UDim2.fromOffset(M, M)
			stageCard.Size = UDim2.fromOffset(half / k, 84)
			stageCard.AnchorPoint = Vector2.new(1, 0)
			stageCard.Position = UDim2.new(1, -M, 0, M)
			local rowY = M + h + 8
			maxTile = 60
			rowSpace = full
			menuLayout.FillDirection = Enum.FillDirection.Horizontal
			menu.Position = UDim2.fromOffset(M, rowY)
			rush.AnchorPoint = Vector2.new(0.5, 0)
			rush.Size = UDim2.fromOffset(220, 44)
			rush.Position = UDim2.new(0.5, 0, 0, rowY + 60 + 8)
			toasts.Position = UDim2.new(0.5, 0, 0, rowY + 60 + 8 + 44 * k + 8)
			toasts.Size = UDim2.fromOffset(full, 0)
			maxToasts = 3
		else
			setHudScale(1)
			maxToasts = 3
			cashCard.Size = UDim2.fromOffset(290, 84)
			cashCard.Position = UDim2.fromOffset(M, M)
			stageCard.Size = UDim2.fromOffset(260, 84)
			stageCard.AnchorPoint = Vector2.new(1, 0)
			stageCard.Position = UDim2.new(1, -M, 0, M)
			rush.Size = UDim2.fromOffset(250, 44)
			rush.AnchorPoint = Vector2.new(0.5, 0)
			rush.Position = UDim2.new(0.5, 0, 0, M)
			maxTile = 76
			rowSpace = nil
			menuLayout.FillDirection = Enum.FillDirection.Vertical
			menu.Position = UDim2.fromOffset(M, M + 84 + 24)
			toasts.Position = UDim2.new(0.5, 0, 0, M + 44 + 12)
			toasts.Size = UDim2.fromOffset(math.min(460, w - 2 * (M + 300)), 0)
		end
		fitMenu()
	end)

	------------------------------------------------------------------ values
	-- Money counts up smoothly rather than jumping.
	local shownCash = 0
	local cashGoal = 0
	local counting = false
	local function countCash()
		if counting then
			return
		end
		counting = true
		task.spawn(function()
			local from = shownCash
			local start = os.clock()
			local goal = cashGoal
			while true do
				local t = math.min(1, (os.clock() - start) / 0.35)
				local eased = 1 - (1 - t) ^ 3
				shownCash = from + (goal - from) * eased
				cash.Text = Economy.formatCash(math.floor(shownCash + 0.5))
				if t >= 1 then
					if goal ~= cashGoal then
						from, goal, start = shownCash, cashGoal, os.clock()
					else
						break
					end
				end
				task.wait()
			end
			counting = false
		end)
	end

	local STAGE_COLOURS = { Van = C.orange, Kiosk = C.blue, Shop = C.purple, Pier = Color3.fromRGB(30, 160, 150) }
	local lastCash: number? = nil
	local function refresh()
		local value = Ctx.number("Cash")
		cashGoal = value
		if lastCash == nil or not Ctx.live then
			shownCash = value
			cash.Text = Economy.formatCash(value)
		elseif value ~= lastCash then
			countCash()
			if value > lastCash then
				Style.bump(cashCard, 0.05)
			end
		end
		lastCash = value
		-- short forms (£17.3K) so the chips always fit inside the money card
		local rate = Ctx.number("Income")
		income.Text = "+" .. (if rate < 10000 then Economy.formatRate(rate) else Economy.formatShort(rate)) .. "/s"
		till.Text = "Till " .. Economy.formatShort(Ctx.number("Till"))
		local rating = Ctx.attr("Rating")
		stars.Text = string.format("%.1f", if type(rating) == "number" then rating else 3)

		local stage = Ctx.attr("Stage")
		local stageText = if type(stage) == "string" then stage else "Van"
		stageName.Text = string.upper(stageText)
		stageBadge.BackgroundColor3 = STAGE_COLOURS[stageText] or C.orange
		local owned, total = Ctx.number("StageOwned"), Ctx.number("StageTotal")
		local nextStage = Ctx.attr("NextStage")
		local branches = Ctx.number("Branches")
		if type(nextStage) == "string" and nextStage ~= "" then
			stageNext.Text = string.format("%d/%d upgrades · next: %s", owned, math.max(total, 1), nextStage)
		elseif total > 0 then
			stageNext.Text = string.format("%d/%d upgrades · top stage", owned, total)
		else
			stageNext.Text = ""
		end
		if branches > 0 then
			stageName.Text ..= "  ·  BRANCH " .. (branches + 1)
		end
		setStage(if total > 0 then owned / total else 0, Ctx.live)
	end
	Ctx.watch({ "Cash", "Till", "Income", "Rating", "Stage", "StageOwned", "StageTotal", "NextStage", "Branches" }, refresh)
	refresh()

	local EVENT_NAMES: { [string]: string } = { coach = "COACH PARTY", sunny = "SUNNY +25%" }
	local rushOn: boolean? = nil
	local shownWeather: unknown = nil
	local WEATHER_ICONS: { [string]: string } = { sunny = "sun", fair = "cloud", drizzle = "rain", storm = "storm" }
	local function setRush(now: number)
		local endsAt = workspace:GetAttribute("RushEndsAt")
		local nextAt = workspace:GetAttribute("NextRushAt")
		local active = type(endsAt) == "number" and now < endsAt
		local event = workspace:GetAttribute("EventName")
		local eventEnds = workspace:GetAttribute("EventEndsAt")
		if active then
			rushText.Text = "2× RUSH!  " .. clock((endsAt :: number) - now)
		elseif type(event) == "string" and EVENT_NAMES[event] and type(eventEnds) == "number" and now < eventEnds then
			rushText.Text = EVENT_NAMES[event] .. "  " .. clock(eventEnds - now)
		elseif type(nextAt) == "number" then
			rushText.Text = "Rush in " .. clock(nextAt - now)
		else
			rushText.Text = "Rush soon"
		end
		-- between rushes the icon shows the weather
		local weather = workspace:GetAttribute("Weather")
		if active ~= rushOn or weather ~= shownWeather then
			local started = active and not rushOn
			rushOn = active
			shownWeather = weather
			rush.BackgroundColor3 = if active then C.orange else C.navy
			rush.BackgroundTransparency = if active then 0 else 0.18
			rushStroke.Color = if active then C.gold else C.white
			rushStroke.Transparency = if active then 0 else 0.82
			rushStroke.Thickness = if active then 2.5 else 1.5
			rushGrad.Color = if active
				then ColorSequence.new(Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 170, 60))
				else ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 180, 200))
			rushIcon.Image = Style.iconId(if active then "flame" else (if type(weather) == "string" then WEATHER_ICONS[weather] else nil) or "clock")
			rushIcon.ImageColor3 = if active then C.white else C.gold
			if started then
				Style.popIn(rush)
			end
		end
	end

	return {
		root = root,
		toast = toast,
		toastArea = toasts,
		addMenu = addMenu,
		cashCard = cashCard,
		refresh = refresh,
		setRush = setRush,
	}
end

return Hud
