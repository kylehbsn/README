--!strict
-- Style panel: pick colours for your kitchen tiles, floor and awning, and
-- put out decorations. Everything is checked on the server, which sends
-- back the new list; locked choices say how to unlock them.

local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Modal = require(script.Parent.Modal)
local Responsive = require(script.Parent.Responsive)

local StylePanel = {}

local C = Style.Colour

local function rgb(c: any): Color3
	if type(c) == "table" and type(c[1]) == "number" then
		return Color3.fromRGB(c[1], c[2] or 0, c[3] or 0)
	end
	return C.grey
end

function StylePanel.start(root: Frame, menuButton: GuiButton, toast: (string, Color3, string?) -> ())
	local panel = Modal.create(root, {
		name = "StylePanel",
		title = "Style your chippy",
		icon = "brush",
		accent = C.purple,
		max = Vector2.new(640, 600),
	})
	local body = panel.body
	local grids: { UIGridLayout } = {}

	local function sizeGrids()
		local width = body.AbsoluteSize.X / Responsive.info().scale
		local cols = math.clamp(math.floor((width + 10) / 96), 3, 7)
		for _, g in grids do
			g.CellSize = UDim2.new(1 / cols, -10 + 10 / cols, 0, 96)
		end
	end
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeGrids)

	local render: (view: any) -> ()

	local function send(kind: string, key: string, value: any)
		local ok, view = Ctx.invoke("SetLook", kind, key, value)
		if ok and type(view) == "table" then
			render(view)
		end
	end

	local function heading(text: string, order: number)
		Style.text(body, {
			name = "Heading",
			text = text,
			size = Style.Text.label,
			font = Style.Font.heavy,
			order = order,
		})
	end

	local function swatches(slot: any, order: number)
		local holder = Style.make("Frame", {
			Name = "Slot_" .. tostring(slot.slot),
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order,
		}, body)
		table.insert(grids, Style.make("UIGridLayout", { CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, holder))
		for i, o in slot.options or {} do
			local selected = o.key == slot.selected
			local b = Style.make("TextButton", {
				Name = "Option_" .. tostring(o.key),
				BackgroundColor3 = C.card,
				AutoButtonColor = false,
				Text = "",
				LayoutOrder = i,
			}, holder)
			Style.corner(b, Style.Radius.md)
			Style.stroke(b, if selected then C.purple else C.line, if selected then 3 else 1.5)
			Style.interact(b)
			local chip = Style.make("Frame", {
				Name = "Colour",
				Size = UDim2.fromOffset(48, 48),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 8),
				BackgroundColor3 = rgb(o.colour),
				BackgroundTransparency = if o.locked then 0.6 else 0,
			}, b)
			Style.corner(chip, 24)
			Style.stroke(chip, Style.darken(rgb(o.colour), 0.3), 1.5)
			if selected then
				local tick = Style.icon(chip, "check", 26, C.white)
				tick.AnchorPoint = Vector2.new(0.5, 0.5)
				tick.Position = UDim2.fromScale(0.5, 0.5)
			elseif o.locked then
				local lock = Style.icon(chip, "lock", 24, C.ink)
				lock.AnchorPoint = Vector2.new(0.5, 0.5)
				lock.Position = UDim2.fromScale(0.5, 0.5)
			end
			local name = Style.text(b, {
				name = "Name",
				text = tostring(o.name),
				size = Style.Text.tiny,
				font = Style.Font.bold,
				colour = if o.locked then C.muted else C.ink,
				align = Enum.TextXAlignment.Center,
				box = UDim2.new(1, -6, 0, 32),
				wrap = true,
			})
			name.AnchorPoint = Vector2.new(0.5, 1)
			name.Position = UDim2.new(0.5, 0, 1, -4)
			b.Activated:Connect(function()
				if o.locked then
					toast("Locked: " .. tostring(o.lockText), C.slate, "lock")
				elseif not selected then
					send("slot", slot.slot, o.key)
				end
			end)
		end
	end

	local function itemRow(it: any, order: number)
		local f = Style.make("TextButton", {
			Name = "Item_" .. tostring(it.key),
			BackgroundColor3 = C.card,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 76),
		}, body)
		Style.corner(f, Style.Radius.md)
		Style.stroke(f, C.line, 1.5)
		Style.interact(f)
		local t = Style.text(f, {
			name = "Label",
			text = tostring(it.name),
			size = Style.Text.label,
			font = Style.Font.heavy,
			colour = if it.locked then C.muted else C.ink,
			box = UDim2.new(1, -120, 0, 24),
		})
		t.Position = UDim2.fromOffset(16, 12)
		local h = Style.text(f, {
			name = "Hint",
			text = if it.locked then "Locked: " .. tostring(it.lockText) else tostring(it.description),
			size = Style.Text.small,
			font = Style.Font.medium,
			colour = C.muted,
			box = UDim2.new(1, -120, 0, 20),
		})
		h.Position = UDim2.fromOffset(16, 40)
		h.TextTruncate = Enum.TextTruncate.AtEnd
		local sw, set = Style.switch(f)
		sw.AnchorPoint = Vector2.new(1, 0.5)
		sw.Position = UDim2.new(1, -14, 0.5, 0)
		sw.BackgroundTransparency = if it.locked then 0.6 else 0
		set(it.on == true)
		f.Activated:Connect(function()
			if it.locked then
				toast("Locked: " .. tostring(it.lockText), C.slate, "lock")
			else
				set(not it.on)
				send("item", it.key, not it.on)
			end
		end)
	end

	render = function(view: any)
		Modal.clear(body)
		table.clear(grids)
		local order = 0
		for _, slot in view.slots or {} do
			order += 1
			heading(tostring(slot.name), order)
			order += 1
			swatches(slot, order)
		end
		order += 1
		heading("Decorations", order)
		for _, it in view.items or {} do
			order += 1
			itemRow(it, order)
		end
		sizeGrids()
	end

	local function fill()
		local ok, view = Ctx.invoke("GetLook")
		if not ok or type(view) ~= "table" or view.slots == nil then
			Modal.clear(body)
			Style.text(body, {
				text = "Fetching the paint pots... try again in a moment.",
				size = Style.Text.label,
				colour = C.muted,
				align = Enum.TextXAlignment.Center,
				autoY = true,
			})
			return
		end
		render(view)
	end
	panel.onOpen(fill)
	menuButton.Activated:Connect(function()
		panel.toggle()
	end)
	return panel
end

return StylePanel
