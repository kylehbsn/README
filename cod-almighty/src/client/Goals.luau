--!strict
-- Goals panel: targets with progress bars. Rewards pay out by themselves on
-- the server the moment a goal is done. Finished goals sink to the bottom.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Modal = require(script.Parent.Modal)

local Goals = {}

local C = Style.Colour

local function short(n: number): string
	if n >= 1e6 then
		return string.format("%.3gm", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.3gk", n / 1e3)
	end
	return tostring(math.floor(n))
end

local function row(parent: Instance, g: { [string]: any }, order: number)
	local f = Style.card(parent, "Goal", order)
	f.Size = UDim2.new(1, 0, 0, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	if g.done then
		f.BackgroundColor3 = Color3.fromRGB(234, 250, 238)
	end
	Style.pad(f, 12, 14)
	Style.list(f, false, 8)

	local top = Style.make("Frame", {
		Name = "Top",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
	}, f)
	local badge = Style.make("Frame", {
		Name = "Badge",
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = if g.done then C.green else C.gold,
	}, top)
	Style.corner(badge, 18)
	local ic = Style.icon(badge, if g.done then "check" else "target", 22)
	ic.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Position = UDim2.fromScale(0.5, 0.5)
	local title = Style.text(top, {
		name = "Title",
		text = tostring(g.text),
		size = Style.Text.body,
		font = Style.Font.bold,
		colour = C.ink,
		wrap = true,
		box = UDim2.new(1, -150, 0, 0),
	})
	title.AutomaticSize = Enum.AutomaticSize.Y
	title.Position = UDim2.fromOffset(48, 6)
	local reward = Style.text(top, {
		name = "Reward",
		text = if g.done then "Done!" else "+" .. Economy.formatCash(g.reward),
		size = Style.Text.body,
		font = Style.Font.display,
		colour = C.green,
		align = Enum.TextXAlignment.Right,
		box = UDim2.fromOffset(96, 24),
	})
	reward.AnchorPoint = Vector2.new(1, 0)
	reward.Position = UDim2.new(1, 0, 0, 6)
	reward.TextScaled = true
	Style.make("UITextSizeConstraint", { MaxTextSize = Style.Text.body, MinTextSize = 12 }, reward)

	local barRow = Style.make("Frame", {
		Name = "BarRow",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 20),
		LayoutOrder = 2,
	}, f)
	local bar, set = Style.progress(barRow, C.green, 20, Color3.fromRGB(232, 226, 212))
	set(if g.done then 1 else g.progress / math.max(1, g.target), Ctx.live)
	local count = Style.text(bar, {
		name = "Count",
		text = short(g.progress) .. " / " .. short(g.target),
		size = Style.Text.tiny,
		font = Style.Font.heavy,
		colour = C.ink,
		align = Enum.TextXAlignment.Center,
		box = UDim2.fromScale(1, 1),
	})
	count.ZIndex = 3
end

function Goals.start(root: Frame, menuButton: GuiButton)
	local panel = Modal.create(root, {
		name = "GoalsPanel",
		title = "Goals",
		icon = "target",
		accent = C.green,
		max = Vector2.new(620, 640),
	})
	local body = panel.body
	local busy = false
	local function fill()
		if busy then
			return
		end
		busy = true
		Modal.clear(body)
		Style.text(body, {
			name = "Intro",
			text = "Rewards pay out by themselves when a goal is done.",
			size = Style.Text.body,
			font = Style.Font.bold,
			colour = C.muted,
			align = Enum.TextXAlignment.Center,
			autoY = true,
			order = 0,
		})
		local ok, items = Ctx.invoke("GetGoals")
		if ok and type(items) == "table" then
			local list = {}
			for _, g in items :: { any } do
				if type(g) == "table" and type(g.text) == "string" and type(g.progress) == "number" and type(g.target) == "number" then
					table.insert(list, g)
				end
			end
			for i, g in list do
				row(body, g, (if g.done then 1000 else 0) + i)
			end
		end
		busy = false
	end
	panel.onOpen(fill)
	menuButton.Activated:Connect(function()
		panel.toggle()
	end)
	return panel
end

return Goals
