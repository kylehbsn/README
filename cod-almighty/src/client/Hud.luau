--!strict
-- The on-screen display. Built in code so it is easy to tweak.
-- Phone first: everything sits top-centre, away from the thumbstick
-- (bottom-left) and jump button (bottom-right).

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Hud = {}

export type Hud = {
	gui: ScreenGui,
	cash: TextLabel,
	till: TextLabel,
	income: TextLabel,
	stage: TextLabel,
	rushBar: TextLabel,
	toast: (text: string, colour: Color3) -> (),
}

local FONT = Enum.Font.FredokaOne

local function corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

local function stroke(parent: Instance, thickness: number)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = Color3.fromRGB(30, 40, 60)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

local function text(parent: Instance, name: string, size: UDim2, pos: UDim2, colour: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.Size = size
	t.Position = pos
	t.BackgroundTransparency = 1
	t.Font = FONT
	t.TextScaled = true
	t.TextColor3 = colour
	t.TextStrokeTransparency = 0.3
	t.TextStrokeColor3 = Color3.fromRGB(20, 30, 50)
	t.Text = ""
	t.Parent = parent
	return t
end

function Hud.create(playerGui: PlayerGui): Hud
	local gui = Instance.new("ScreenGui")
	gui.Name = "CodHud"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- Top panel
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 6)
	panel.Size = UDim2.new(0.5, 0, 0, 78)
	panel.BackgroundColor3 = Color3.new(1, 1, 1)
	panel.Parent = gui
	corner(panel, 18)
	stroke(panel, 3)
	-- seaside blue, lighter at the top
	local sky = Instance.new("UIGradient")
	sky.Rotation = 90
	sky.Color = ColorSequence.new(Color3.fromRGB(70, 185, 240), Color3.fromRGB(25, 105, 190))
	sky.Parent = panel
	-- a strip of bunting along the top edge
	local flags = Instance.new("Frame")
	flags.Name = "Bunting"
	flags.BackgroundTransparency = 1
	flags.Size = UDim2.new(1, -24, 0, 8)
	flags.Position = UDim2.new(0, 12, 0, 0)
	flags.Parent = panel
	local flagLayout = Instance.new("UIListLayout")
	flagLayout.FillDirection = Enum.FillDirection.Horizontal
	flagLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	flagLayout.Padding = UDim.new(0, 6)
	flagLayout.Parent = flags
	local flagColours = {
		Color3.fromRGB(240, 80, 80),
		Color3.fromRGB(255, 220, 60),
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(120, 220, 110),
	}
	for i = 1, 16 do
		local f = Instance.new("Frame")
		f.Size = UDim2.new(0, 10, 0, 8)
		f.BackgroundColor3 = flagColours[(i % #flagColours) + 1]
		f.BorderSizePixel = 0
		f.LayoutOrder = i
		f.Parent = flags
		corner(f, 3)
	end
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(250, 0)
	limit.MaxSize = Vector2.new(420, math.huge)
	limit.Parent = panel

	-- gold coin badge
	local coin = text(panel, "Coin", UDim2.new(0, 34, 0, 34), UDim2.new(0, 10, 0, 12), Color3.fromRGB(190, 120, 0))
	coin.BackgroundTransparency = 0
	coin.BackgroundColor3 = Color3.fromRGB(255, 210, 60)
	coin.TextStrokeTransparency = 1
	coin.Text = "£"
	corner(coin, 17)
	stroke(coin, 2)
	local cash = text(panel, "Cash", UDim2.new(0.62, -40, 0.58, 0), UDim2.new(0, 50, 0.08, 0), Color3.fromRGB(255, 225, 80))
	cash.TextXAlignment = Enum.TextXAlignment.Left
	local scale = Instance.new("UIScale")
	scale.Parent = cash

	local income = text(panel, "Income", UDim2.new(0.34, 0, 0.36, 0), UDim2.new(0.62, 0, 0.1, 0), Color3.fromRGB(170, 255, 160))
	income.TextXAlignment = Enum.TextXAlignment.Right
	local stage = text(panel, "Stage", UDim2.new(0.34, 0, 0.3, 0), UDim2.new(0.62, 0, 0.52, 0), Color3.new(1, 1, 1))
	stage.TextXAlignment = Enum.TextXAlignment.Right
	local till = text(panel, "Till", UDim2.new(0.6, 0, 0.28, 0), UDim2.new(0.04, 0, 0.66, 0), Color3.fromRGB(255, 245, 215))
	till.TextXAlignment = Enum.TextXAlignment.Left

	-- Rush bar under the panel: "Rush in 12:34", or a gold banner during one
	local rushBar = text(gui, "RushBar", UDim2.new(0, 260, 0, 34), UDim2.new(0.5, 0, 0, 90), Color3.new(1, 1, 1))
	rushBar.AnchorPoint = Vector2.new(0.5, 0)
	rushBar.BackgroundTransparency = 0.2
	rushBar.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
	corner(rushBar, 12)
	stroke(rushBar, 2)
	local rpad = Instance.new("UIPadding")
	rpad.PaddingTop = UDim.new(0, 4)
	rpad.PaddingBottom = UDim.new(0, 4)
	rpad.Parent = rushBar

	-- Toast stack under the rush bar
	local toasts = Instance.new("Frame")
	toasts.Name = "Toasts"
	toasts.AnchorPoint = Vector2.new(0.5, 0)
	toasts.Position = UDim2.new(0.5, 0, 0, 132)
	toasts.Size = UDim2.new(0.7, 0, 0, 160)
	toasts.BackgroundTransparency = 1
	toasts.Parent = gui
	local tl = Instance.new("UISizeConstraint")
	tl.MaxSize = Vector2.new(520, math.huge)
	tl.Parent = toasts
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = toasts

	local order = 0
	local function toast(message: string, colour: Color3)
		-- keep at most 3 on screen
		local live: { TextLabel } = {}
		for _, c in toasts:GetChildren() do
			if c:IsA("TextLabel") then
				table.insert(live, c)
			end
		end
		table.sort(live, function(a: TextLabel, b: TextLabel)
			return a.LayoutOrder < b.LayoutOrder
		end)
		while #live >= 3 do
			local oldest = table.remove(live, 1)
			if oldest then
				oldest:Destroy()
			end
		end
		order += 1
		local t = text(toasts, "Toast", UDim2.new(1, 0, 0, 40), UDim2.new(), Color3.new(1, 1, 1))
		t.LayoutOrder = order
		t.BackgroundTransparency = 0.05
		t.BackgroundColor3 = colour
		t.Text = message
		corner(t, 12)
		stroke(t, 2)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 10)
		pad.PaddingRight = UDim.new(0, 10)
		pad.PaddingTop = UDim.new(0, 4)
		pad.PaddingBottom = UDim.new(0, 4)
		pad.Parent = t
		task.delay(2.6, function()
			if t.Parent then
				TweenService:Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
		end)
		Debris:AddItem(t, 3.1)
	end

	gui.Parent = playerGui
	return {
		gui = gui,
		cash = cash,
		till = till,
		income = income,
		stage = stage,
		rushBar = rushBar,
		toast = toast,
	}
end

return Hud
