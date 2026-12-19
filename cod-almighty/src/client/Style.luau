--!strict
-- The design kit: colours, fonts, sizes and the building blocks every screen
-- is made from, so the whole interface looks like one game.
--
-- Look: deep-sea navy "glass" for the always-on HUD, warm cream panels for
-- menus, gold for money. Rounded corners, soft top-lit gradients, a darker
-- "lip" under buttons for depth, and quick springy animations.
-- All sizes are design units (see Responsive): 56 is the smallest thing you
-- can tap, which stays at least 44 points on any phone.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Images = require(ReplicatedStorage.Shared.Images)

local Style = {}

local BUILDER = "rbxasset://fonts/families/BuilderSans.json"
Style.Font = {
	display = Font.fromEnum(Enum.Font.FredokaOne), -- money, titles
	heavy = Font.new(BUILDER, Enum.FontWeight.ExtraBold),
	bold = Font.new(BUILDER, Enum.FontWeight.Bold),
	medium = Font.new(BUILDER, Enum.FontWeight.Medium),
}

Style.Colour = {
	navy = Color3.fromRGB(16, 30, 56),
	navyLight = Color3.fromRGB(34, 58, 98),
	ink = Color3.fromRGB(28, 36, 54),
	muted = Color3.fromRGB(104, 112, 130),
	cream = Color3.fromRGB(250, 246, 236),
	card = Color3.fromRGB(255, 255, 255),
	line = Color3.fromRGB(228, 220, 204),
	white = Color3.new(1, 1, 1),
	gold = Color3.fromRGB(255, 200, 50),
	goldDeep = Color3.fromRGB(214, 140, 10),
	green = Color3.fromRGB(56, 186, 98),
	mint = Color3.fromRGB(150, 245, 170),
	red = Color3.fromRGB(226, 72, 66),
	blue = Color3.fromRGB(52, 140, 230),
	orange = Color3.fromRGB(246, 140, 30),
	purple = Color3.fromRGB(128, 92, 220),
	slate = Color3.fromRGB(92, 104, 132),
	grey = Color3.fromRGB(160, 164, 176),
}

Style.Radius = { sm = 8, md = 12, lg = 18, xl = 24 }
Style.Space = { xs = 4, sm = 8, md = 12, lg = 16, xl = 24 }
Style.TAP = 56 -- smallest tappable size (design units)
Style.Text = { tiny = 14, small = 16, body = 18, label = 20, title = 26, big = 34 }

local QUICK = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SPRING = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- Helpers ---------------------------------------------------------------------

function Style.tween(obj: Instance, info: TweenInfo | number, props: { [string]: any }): Tween
	local ti = if typeof(info) == "number" then TweenInfo.new(info, Enum.EasingStyle.Quad) else info
	local t = TweenService:Create(obj, ti :: TweenInfo, props)
	t:Play()
	return t
end

function Style.lighten(c: Color3, amount: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), amount)
end

function Style.darken(c: Color3, amount: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), amount)
end

function Style.make(class: string, props: { [string]: any }, parent: Instance?): any
	local obj = Instance.new(class)
	for k, v in props do
		(obj :: any)[k] = v
	end
	if parent then
		obj.Parent = parent
	end
	return obj
end

function Style.corner(parent: Instance, radius: number?): UICorner
	return Style.make("UICorner", { CornerRadius = UDim.new(0, radius or Style.Radius.md) }, parent)
end

function Style.stroke(parent: Instance, colour: Color3, thickness: number?, transparency: number?): UIStroke
	return Style.make("UIStroke", {
		Color = colour,
		Thickness = thickness or 2,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

function Style.pad(parent: Instance, top: number, right: number?, bottom: number?, left: number?): UIPadding
	local r = right or top
	return Style.make("UIPadding", {
		PaddingTop = UDim.new(0, top),
		PaddingRight = UDim.new(0, r),
		PaddingBottom = UDim.new(0, bottom or top),
		PaddingLeft = UDim.new(0, left or r),
	}, parent)
end

function Style.gradient(parent: Instance, top: Color3, bottom: Color3, rotation: number?): UIGradient
	return Style.make("UIGradient", {
		Color = ColorSequence.new(top, bottom),
		Rotation = rotation or 90,
	}, parent)
end

function Style.list(parent: Instance, horizontal: boolean, gap: number, align: Enum.HorizontalAlignment?, valign: Enum.VerticalAlignment?): UIListLayout
	return Style.make("UIListLayout", {
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		VerticalAlignment = valign or Enum.VerticalAlignment.Top,
	}, parent)
end

-- Text ----------------------------------------------------------------------------

export type TextOpts = {
	text: string?,
	size: number?,
	font: Font?,
	colour: Color3?,
	align: Enum.TextXAlignment?,
	valign: Enum.TextYAlignment?,
	wrap: boolean?,
	autoY: boolean?, -- grow downwards to fit (wrapped paragraphs)
	scaled: { min: number, max: number }?, -- shrink to fit a fixed box
	order: number?,
	name: string?,
	box: UDim2?,
}

function Style.text(parent: Instance, o: TextOpts): TextLabel
	local t = Style.make("TextLabel", {
		Name = o.name or "Text",
		BackgroundTransparency = 1,
		FontFace = o.font or Style.Font.bold,
		Text = o.text or "",
		TextColor3 = o.colour or Style.Colour.ink,
		TextSize = o.size or Style.Text.body,
		TextXAlignment = o.align or Enum.TextXAlignment.Left,
		TextYAlignment = o.valign or Enum.TextYAlignment.Center,
		TextWrapped = o.wrap == true or o.autoY == true,
		LayoutOrder = o.order or 0,
		Size = o.box or UDim2.new(1, 0, 0, math.ceil((o.size or Style.Text.body) * 1.3)),
	}, parent)
	if o.autoY then
		t.AutomaticSize = Enum.AutomaticSize.Y
		t.Size = o.box or UDim2.new(1, 0, 0, 0)
	end
	if o.scaled then
		t.TextScaled = true
		Style.make("UITextSizeConstraint", { MinTextSize = o.scaled.min, MaxTextSize = o.scaled.max }, t)
	end
	return t
end

-- Icons -----------------------------------------------------------------------------

function Style.iconId(name: string): string
	return Images.get(Images.ui, name)
end

function Style.icon(parent: Instance, name: string, size: number, colour: Color3?): ImageLabel
	return Style.make("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = Style.iconId(name),
		ImageColor3 = colour or Style.Colour.white,
		Size = UDim2.fromOffset(size, size),
		ScaleType = Enum.ScaleType.Fit,
	}, parent)
end

-- One UIScale per object, shared by hover, press, pop and bump (Roblox only
-- honours one UIScale per object, so they must not each add their own).
function Style.scaleOf(obj: GuiObject): UIScale
	local s = obj:FindFirstChild("FxScale") :: UIScale?
	if not s then
		s = Style.make("UIScale", { Name = "FxScale" }, obj)
	end
	return s :: UIScale
end

-- Interaction feel ---------------------------------------------------------------
-- Every tappable thing gets the same feel: lifts a touch on hover (mouse),
-- squashes when pressed, springs back on release.

function Style.interact(button: GuiButton, target: GuiObject?)
	local s = Style.scaleOf(target or button)
	local hovering = false
	button.MouseEnter:Connect(function()
		hovering = true
		Style.tween(s, QUICK, { Scale = 1.04 })
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		Style.tween(s, QUICK, { Scale = 1 })
	end)
	button.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
			Style.tween(s, QUICK, { Scale = 0.94 })
		end
	end)
	button.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
			Style.tween(s, SPRING, { Scale = if hovering then 1.04 else 1 })
		end
	end)
end

-- Buttons -------------------------------------------------------------------------

export type ButtonOpts = {
	text: string?,
	icon: string?,
	colour: Color3?,
	textColour: Color3?,
	size: UDim2?,
	textSize: number?,
	order: number?,
	name: string?,
}

-- A solid, top-lit button with a darker lip underneath. Returns the button;
-- set its text with Style.setButton (it keeps icon and label in step).
function Style.button(parent: Instance, o: ButtonOpts): TextButton
	local colour = o.colour or Style.Colour.green
	local b = Style.make("TextButton", {
		Name = o.name or "Button",
		Size = o.size or UDim2.new(1, 0, 0, Style.TAP),
		BackgroundColor3 = colour,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = o.order or 0,
	}, parent)
	Style.corner(b, Style.Radius.md)
	Style.gradient(b, Color3.new(1, 1, 1), Color3.fromRGB(215, 215, 215))
	local lip = Style.stroke(b, Style.darken(colour, 0.35), 2, 0.1)
	lip.Name = "Lip"
	local content = Style.make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, b)
	Style.pad(content, 6, 12)
	Style.list(content, true, 8, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local textSize = o.textSize or Style.Text.label
	if o.icon then
		local ic = Style.icon(content, o.icon, math.floor(textSize * 1.25), o.textColour)
		ic.LayoutOrder = 1
	end
	local label = Style.text(content, {
		name = "Label",
		text = o.text or "",
		size = textSize,
		font = Style.Font.heavy,
		colour = o.textColour or Style.Colour.white,
		align = Enum.TextXAlignment.Center,
		order = 2,
		box = UDim2.new(0, 0, 1, 0),
	})
	label.AutomaticSize = Enum.AutomaticSize.X
	label.TextTruncate = Enum.TextTruncate.AtEnd
	-- shrink (and cut with "...") rather than spill out of a narrow button
	Style.make("UIFlexItem", { FlexMode = Enum.UIFlexMode.Shrink }, label)
	Style.interact(b)
	return b
end

function Style.setButton(b: TextButton, text: string?, colour: Color3?)
	local label = b:FindFirstChild("Label", true) :: TextLabel?
	if label and text then
		label.Text = text
	end
	if colour then
		b.BackgroundColor3 = colour
		local lip = b:FindFirstChild("Lip") :: UIStroke?
		if lip then
			lip.Color = Style.darken(colour, 0.35)
		end
	end
end

-- Round icon-only button (close, info).
function Style.iconButton(parent: Instance, icon: string, colour: Color3, size: number?): ImageButton
	local s = size or Style.TAP
	local b = Style.make("ImageButton", {
		Name = "IconButton",
		Size = UDim2.fromOffset(s, s),
		BackgroundColor3 = colour,
		AutoButtonColor = false,
		Image = "",
	}, parent)
	Style.corner(b, math.floor(s / 2))
	Style.stroke(b, Style.darken(colour, 0.35), 2, 0.1)
	local ic = Style.icon(b, icon, math.floor(s * 0.42))
	ic.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Position = UDim2.fromScale(0.5, 0.5)
	Style.interact(b)
	return b
end

-- Surfaces -------------------------------------------------------------------------

-- Dark translucent HUD card.
function Style.glass(parent: Instance, name: string): Frame
	local f = Style.make("Frame", {
		Name = name,
		BackgroundColor3 = Style.Colour.navy,
		BackgroundTransparency = 0.18,
	}, parent)
	Style.corner(f, Style.Radius.lg)
	Style.gradient(f, Color3.new(1, 1, 1), Color3.fromRGB(170, 180, 200))
	Style.stroke(f, Style.Colour.white, 1.5, 0.82)
	return f
end

-- White card for inside panels.
function Style.card(parent: Instance, name: string?, order: number?): Frame
	local f = Style.make("Frame", {
		Name = name or "Card",
		BackgroundColor3 = Style.Colour.card,
		LayoutOrder = order or 0,
	}, parent)
	Style.corner(f, Style.Radius.md)
	Style.stroke(f, Style.Colour.line, 1.5)
	return f
end

-- Progress bar. Returns (track, set(fraction, animate?)).
function Style.progress(parent: Instance, colour: Color3, height: number, track: Color3?): (Frame, (number, boolean?) -> ())
	local bar = Style.make("Frame", {
		Name = "Progress",
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = track or Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = if track then 0 else 0.6,
	}, parent)
	Style.corner(bar, math.floor(height / 2))
	local fill = Style.make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = colour,
	}, bar)
	Style.corner(fill, math.floor(height / 2))
	Style.gradient(fill, Style.lighten(colour, 0.25), colour)
	local function set(fraction: number, animate: boolean?)
		local goal = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
		if animate then
			Style.tween(fill, TweenInfo.new(0.45, Enum.EasingStyle.Quart), { Size = goal })
		else
			fill.Size = goal
		end
	end
	return bar, set
end

-- On/off switch. Returns (switch, set(on)).
function Style.switch(parent: Instance, onTap: () -> ()): (TextButton, (boolean) -> ())
	local w, h = 76, 40
	local sw = Style.make("TextButton", {
		Name = "Switch",
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = Style.Colour.grey,
		AutoButtonColor = false,
		Text = "",
	}, parent)
	Style.corner(sw, h // 2)
	local knob = Style.make("Frame", {
		Name = "Knob",
		Size = UDim2.fromOffset(h - 8, h - 8),
		Position = UDim2.fromOffset(4, 4),
		BackgroundColor3 = Style.Colour.white,
	}, sw)
	Style.corner(knob, (h - 8) // 2)
	local function set(on: boolean)
		Style.tween(sw, QUICK, { BackgroundColor3 = if on then Style.Colour.green else Style.Colour.grey })
		Style.tween(knob, SPRING, { Position = UDim2.fromOffset(if on then w - h + 4 else 4, 4) })
	end
	sw.Activated:Connect(onTap)
	Style.interact(sw)
	return sw, set
end

-- Pops a GuiObject in: grows from 85% with a little spring.
function Style.popIn(obj: GuiObject)
	local sc = Style.scaleOf(obj)
	sc.Scale = 0.85
	Style.tween(sc, SPRING, { Scale = 1 })
end

-- A quick "boing" on something that just changed.
function Style.bump(obj: GuiObject, amount: number?)
	local sc = Style.scaleOf(obj)
	sc.Scale = 1 + (amount or 0.12)
	Style.tween(sc, SPRING, { Scale = 1 })
end

return Style
