--!strict
-- Small helpers so every panel looks the same: chunky, rounded, thumb-sized.

local Ui = {}

Ui.FONT = Enum.Font.FredokaOne
Ui.CREAM = Color3.fromRGB(255, 250, 235)
Ui.INK = Color3.fromRGB(30, 40, 60)

function Ui.corner(parent: Instance, px: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px or 14)
	c.Parent = parent
end

function Ui.pad(parent: Instance, px: number)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.Parent = parent
end

function Ui.label(parent: Instance, text: string, height: number, colour: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 0, height)
	t.BackgroundTransparency = 1
	t.Font = Ui.FONT
	t.TextScaled = true
	t.TextColor3 = colour
	t.Text = text
	t.Parent = parent
	return t
end

function Ui.button(parent: Instance, text: string, colour: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 56) -- big enough for a thumb
	b.BackgroundColor3 = colour
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.Font = Ui.FONT
	b.Text = text
	b.AutoButtonColor = true
	Ui.corner(b)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, 8)
	p.PaddingBottom = UDim.new(0, 8)
	p.PaddingLeft = UDim.new(0, 6)
	p.PaddingRight = UDim.new(0, 6)
	p.Parent = b
	b.Parent = parent
	return b
end

-- A button on the left edge of the screen. Slot 0, 1, 2... stack downwards,
-- above the thumbstick and well away from the jump and SHOO! buttons.
function Ui.edgeButton(gui: ScreenGui, text: string, colour: Color3, slot: number): TextButton
	local b = Ui.button(gui, text, colour)
	b.AnchorPoint = Vector2.new(0, 0)
	b.Position = UDim2.new(0, 10, 0.2, slot * 62)
	b.Size = UDim2.new(0, 120, 0, 54)
	return b
end

-- A centred pop-up panel with a scrolling list inside. Returns (panel, list).
function Ui.panel(gui: ScreenGui, name: string, maxSize: Vector2): (Frame, ScrollingFrame)
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.54)
	panel.Size = UDim2.new(0.86, 0, 0.72, 0)
	panel.BackgroundColor3 = Ui.CREAM
	panel.Visible = false
	panel.ZIndex = 5
	panel.Parent = gui
	Ui.corner(panel, 18)
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Ui.INK
	s.Parent = panel
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = maxSize
	limit.Parent = panel
	Ui.pad(panel, 12)

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.fromScale(1, 1)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollBarThickness = 6
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	return panel, list
end

return Ui
