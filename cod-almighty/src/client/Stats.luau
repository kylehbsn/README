--!strict
-- Stats panel: your chippy's lifetime numbers, straight from your save.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Modal = require(script.Parent.Modal)
local Responsive = require(script.Parent.Responsive)

local Stats = {}

local C = Style.Colour

local function duration(seconds: number): string
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	if h > 0 then
		return string.format("%dh %dm", h, m)
	end
	return string.format("%dm", m)
end

local function tile(parent: Instance, icon: string, colour: Color3, value: string, label: string, order: number)
	local f = Style.card(parent, "Stat", order)
	local badge = Style.make("Frame", {
		Name = "Badge",
		Size = UDim2.fromOffset(44, 44),
		Position = UDim2.new(0, 12, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = colour,
	}, f)
	Style.corner(badge, 12)
	local ic = Style.icon(badge, icon, 26)
	ic.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Position = UDim2.fromScale(0.5, 0.5)
	local v = Style.text(f, {
		name = "Value",
		text = value,
		font = Style.Font.display,
		colour = C.ink,
		scaled = { min = 14, max = 24 },
		box = UDim2.new(1, -72, 0, 28),
	})
	v.Position = UDim2.fromOffset(66, 10)
	local l = Style.text(f, {
		name = "Label",
		text = label,
		size = Style.Text.small,
		font = Style.Font.medium,
		colour = C.muted,
		box = UDim2.new(1, -72, 0, 20),
	})
	l.Position = UDim2.fromOffset(66, 38)
	l.TextTruncate = Enum.TextTruncate.AtEnd
end

function Stats.start(root: Frame, menuButton: GuiButton)
	local panel = Modal.create(root, {
		name = "StatsPanel",
		title = "Your Chippy",
		icon = "chart",
		accent = C.blue,
		max = Vector2.new(640, 520),
	})
	local body = panel.body
	local grid: UIGridLayout? = nil

	local function sizeGrid()
		if grid then
			local width = body.AbsoluteSize.X / Responsive.info().scale
			local cols = if width >= 520 then 2 else 1
			grid.CellSize = UDim2.new(1 / cols, if cols == 2 then -6 else 0, 0, 70)
		end
	end
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeGrid)

	local function fill()
		Modal.clear(body)
		local ok, s = Ctx.invoke("GetStats")
		if not ok or type(s) ~= "table" or s.totalEarned == nil then
			Style.text(body, {
				text = "Still counting the takings... try again in a moment.",
				size = Style.Text.label,
				colour = C.muted,
				align = Enum.TextXAlignment.Center,
				autoY = true,
			})
			return
		end
		local holder = Style.make("Frame", {
			Name = "Grid",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}, body)
		grid = Style.make("UIGridLayout", {
			CellPadding = UDim2.fromOffset(12, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, holder)
		local function n(key: string): number
			local v = s[key]
			return if type(v) == "number" then v else 0
		end
		tile(holder, "coin", C.gold, Economy.formatCash(n("totalEarned")), "Earned all time", 1)
		tile(holder, "home", C.purple, tostring(n("branches")) .. " (+" .. n("bonus") .. "%)", "Branches opened", 2)
		tile(holder, "star", C.orange, tostring(n("upgradesBought")), "Upgrades bought", 3)
		tile(holder, "gull", C.blue, tostring(n("gullsShooed")), "Gulls shooed", 4)
		tile(holder, "crown", C.goldDeep, tostring(n("vipsServed")), "VIPs served", 5)
		tile(holder, "clock", C.slate, duration(n("playSeconds")), "Time frying", 6)
		tile(holder, "gift", C.green, tostring(n("streak")) .. " days", "Daily streak", 7)
		sizeGrid()
	end
	panel.onOpen(fill)
	menuButton.Activated:Connect(function()
		panel.toggle()
	end)
	return panel
end

return Stats
