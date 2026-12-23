--!strict
-- Pop-up panels (shop, goals, stats, settings, test menu) and small dialogs
-- (daily reward, new branch). One panel is open at a time.
--
-- A panel: a dimmed backdrop (tap it to close), a coloured header with an
-- icon, title and round close button, and a scrolling cream body. It sizes
-- itself from the screen: as large as it can be up to its maximum, always
-- leaving a margin, so it fits a landscape phone and a 4K monitor alike.

local Style = require(script.Parent.Style)
local Responsive = require(script.Parent.Responsive)

local Modal = {}

export type Panel = {
	frame: Frame,
	body: ScrollingFrame,
	open: () -> (),
	close: () -> (),
	toggle: () -> (),
	isOpen: () -> boolean,
	onOpen: ((() -> ()) -> ()),
	onClose: ((() -> ()) -> ()),
	setTitle: (string) -> (),
}

export type Opts = {
	name: string,
	title: string,
	icon: string,
	accent: Color3,
	max: Vector2, -- largest size in design units
	scroll: boolean?, -- default true
}

local current: Panel? = nil
local HEADER = 64

function Modal.closeAll()
	if current then
		current.close()
	end
end

function Modal.isAnyOpen(): boolean
	return current ~= nil
end

function Modal.create(root: GuiObject, o: Opts): Panel
	local backdrop = Style.make("TextButton", {
		Name = o.name .. "Backdrop",
		-- reaches past the safe area so the notch and top bar dim too
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 400, 1, 400),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 20,
	}, root)

	local frame = Style.make("Frame", {
		Name = o.name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Style.Colour.cream,
		Visible = false,
		ZIndex = 21,
	}, root)
	Style.corner(frame, Style.Radius.xl)
	Style.stroke(frame, Style.Colour.white, 3, 0.2)
	local limit = Style.make("UISizeConstraint", { MaxSize = o.max }, frame)

	-- header
	local header = Style.make("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, HEADER),
		BackgroundColor3 = o.accent,
		ZIndex = 21,
	}, frame)
	Style.corner(header, Style.Radius.xl)
	-- square off the header's bottom corners (same solid colour, so no seam)
	Style.make("Frame", {
		Name = "Square",
		Size = UDim2.new(1, 0, 0, Style.Radius.xl),
		Position = UDim2.new(0, 0, 1, -Style.Radius.xl),
		BackgroundColor3 = o.accent,
		BorderSizePixel = 0,
		ZIndex = 21,
	}, header)
	-- soft light across the top half
	local shine = Style.make("Frame", {
		Name = "Shine",
		Size = UDim2.new(1, 0, 0.5, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.86,
		BorderSizePixel = 0,
		ZIndex = 21,
	}, header)
	Style.corner(shine, Style.Radius.xl)
	local badge = Style.make("Frame", {
		Name = "Badge",
		Size = UDim2.fromOffset(44, 44),
		Position = UDim2.new(0, 14, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Style.Colour.white,
		BackgroundTransparency = 0.78,
		ZIndex = 22,
	}, header)
	Style.corner(badge, 22)
	local ic = Style.icon(badge, o.icon, 28)
	ic.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Position = UDim2.fromScale(0.5, 0.5)
	ic.ZIndex = 22
	local title = Style.text(header, {
		name = "Title",
		text = o.title,
		size = Style.Text.title,
		font = Style.Font.display,
		colour = Style.Colour.white,
		box = UDim2.new(1, -140, 1, 0),
	})
	title.Position = UDim2.fromOffset(70, 0)
	title.ZIndex = 22
	title.TextTruncate = Enum.TextTruncate.AtEnd
	local closeButton = Style.iconButton(header, "close", Style.darken(o.accent, 0.25), Style.TAP)
	closeButton.Name = "Close"
	closeButton.AnchorPoint = Vector2.new(1, 0.5)
	closeButton.Position = UDim2.new(1, -6, 0.5, 0)
	closeButton.ZIndex = 23
	for _, d in closeButton:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 23
		end
	end

	-- body
	local body = Style.make("ScrollingFrame", {
		Name = "Body",
		Position = UDim2.fromOffset(0, HEADER),
		Size = UDim2.new(1, 0, 1, -HEADER),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Style.Colour.slate,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		ZIndex = 21,
	}, frame)
	Style.pad(body, 14, 16, 16, 16)
	local bodyList = Style.list(body, false, 10, Enum.HorizontalAlignment.Center)
	if o.scroll == false then
		body.ScrollingEnabled = false
	end

	-- Fit the screen: fill it minus margins, up to the panel's maximum, and
	-- no taller than its contents (short panels don't leave empty space).
	local function fit()
		local scale = Responsive.info().scale
		local content = bodyList.AbsoluteContentSize.Y / scale
		local wanted = if content > 0 then content + 30 + HEADER + 2 else o.max.Y
		limit.MaxSize = Vector2.new(o.max.X, math.min(o.max.Y, math.max(wanted, HEADER + 80)))
	end
	Responsive.onChange(function(info)
		local margin = if info.layout == "wide" then 40 else 12
		frame.Size = UDim2.new(1, -margin * 2, 1, -margin * 2)
		fit()
	end)
	bodyList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)

	local openHandlers: { () -> () } = {}
	local closeHandlers: { () -> () } = {}
	local panel: Panel
	local isOpen = false
	local closing = 0

	local function close()
		if not isOpen then
			return
		end
		isOpen = false
		if current == panel then
			current = nil
		end
		closing += 1
		local token = closing
		for _, fn in closeHandlers do
			task.spawn(fn)
		end
		Style.tween(backdrop, 0.15, { BackgroundTransparency = 1 })
		Style.tween(Style.scaleOf(frame), TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.9 })
		task.delay(0.14, function()
			if token == closing and not isOpen then
				frame.Visible = false
				backdrop.Visible = false
			end
		end)
	end

	local function open()
		if isOpen then
			return
		end
		if current then
			current.close()
		end
		isOpen = true
		current = panel
		closing += 1
		backdrop.Visible = true
		frame.Visible = true
		backdrop.BackgroundTransparency = 1
		Style.tween(backdrop, 0.18, { BackgroundTransparency = 0.45 })
		Style.popIn(frame)
		body.CanvasPosition = Vector2.zero
		for _, fn in openHandlers do
			task.spawn(fn)
		end
	end

	closeButton.Activated:Connect(close)
	backdrop.Activated:Connect(close)

	panel = {
		frame = frame,
		body = body,
		open = open,
		close = close,
		toggle = function()
			if isOpen then
				close()
			else
				open()
			end
		end,
		isOpen = function()
			return isOpen
		end,
		onOpen = function(fn: () -> ())
			table.insert(openHandlers, fn)
		end,
		onClose = function(fn: () -> ())
			table.insert(closeHandlers, fn)
		end,
		setTitle = function(text: string)
			title.Text = text
		end,
	}
	return panel
end

-- Clears a panel body except its layout and padding.
function Modal.clear(body: Instance)
	for _, c in body:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- A small centred message with one or two buttons (daily reward, branch).
-- The first button is the "safe" answer: it is also what closing it means.
export type Dialog = {
	frame: Frame,
	show: (title: string, body: string) -> (),
	hide: () -> (),
}

function Modal.dialog(
	root: GuiObject,
	name: string,
	icon: string,
	accent: Color3,
	buttons: { { text: string, colour: Color3, onTap: () -> () } }
): Dialog
	local panel = Modal.create(root, {
		name = name,
		title = "",
		icon = icon,
		accent = accent,
		max = Vector2.new(500, 330),
		scroll = true,
	})
	local message = Style.text(panel.body, {
		name = "Message",
		text = "",
		size = Style.Text.label,
		font = Style.Font.bold,
		colour = Style.Colour.ink,
		align = Enum.TextXAlignment.Center,
		autoY = true,
		order = 1,
	})
	local row = Style.make("Frame", {
		Name = "Buttons",
		Size = UDim2.new(1, 0, 0, Style.TAP),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
	}, panel.body)
	Style.list(row, true, 12, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local share = 1 / #buttons
	local answered = true
	for i, spec in buttons do
		local b = Style.button(row, {
			text = spec.text,
			colour = spec.colour,
			size = UDim2.new(share, -(12 * (#buttons - 1)) / #buttons, 1, 0),
			order = i,
		})
		b.Activated:Connect(function()
			if answered then
				return
			end
			answered = true
			panel.close()
			spec.onTap()
		end)
	end
	-- Closing it any other way (the X, tapping outside, another panel opening)
	-- counts as the first button, so the server is never left waiting.
	panel.onClose(function()
		if not answered then
			answered = true
			buttons[1].onTap()
		end
	end)
	return {
		frame = panel.frame,
		show = function(titleText: string, bodyText: string)
			panel.setTitle(titleText)
			message.Text = bodyText
			answered = false
			panel.open()
		end,
		hide = panel.close,
	}
end

return Modal
