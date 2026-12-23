--!strict
-- The one and only interface scaler.
--
-- Every screen is designed on a 1280 x 720 "design canvas". A single root
-- frame fills the safe area of the screen and carries one UIScale, so the
-- whole interface grows or shrinks together:
--   scale = min(width / 1280, height / 720), kept between 0.8 and 1.5
--   (portrait screens measure against 720 x 1280 instead).
-- The floor keeps buttons thumb-sized on phones (a 56-unit button never
-- drops below 44 points), and the ceiling stops huge monitors getting
-- giant buttons. The root is sized at 1/scale, so it always fills the
-- screen exactly in design units.
--
-- Screens also get a layout class so they can rearrange, not just shrink:
--   "short"  - landscape phones (little height): one row along the top
--   "narrow" - portrait phones (little width): stacked, full-width panels
--   "wide"   - everything else
-- Modules call Responsive.onChange to lay themselves out again.

local Responsive = {}

Responsive.DESIGN = Vector2.new(1280, 720)
Responsive.MIN_SCALE = 0.8
Responsive.MAX_SCALE = 1.5
Responsive.SHORT_BELOW = 560 -- design-unit height
Responsive.NARROW_BELOW = 760 -- design-unit width

export type Info = {
	scale: number,
	size: Vector2, -- usable area in design units
	layout: "wide" | "short" | "narrow",
}

local listeners: { (Info) -> () } = {}
local current: Info = { scale = 1, size = Responsive.DESIGN, layout = "wide" }
local rootFrame: Frame? = nil

function Responsive.compute(screen: Vector2): Info
	-- portrait screens use the canvas turned on its side (720 x 1280)
	local design = if screen.Y > screen.X then Vector2.new(Responsive.DESIGN.Y, Responsive.DESIGN.X) else Responsive.DESIGN
	local raw = math.min(screen.X / design.X, screen.Y / design.Y)
	local scale = math.clamp(raw, Responsive.MIN_SCALE, Responsive.MAX_SCALE)
	local size = Vector2.new(screen.X / scale, screen.Y / scale)
	local layout: "wide" | "short" | "narrow" = "wide"
	if size.X < Responsive.NARROW_BELOW then
		layout = "narrow"
	elseif size.Y < Responsive.SHORT_BELOW then
		layout = "short"
	end
	return { scale = scale, size = size, layout = layout }
end

-- Builds the root inside `container` (a ScreenGui, or a fixed-size frame in
-- the layout test) and keeps it scaled. Returns the root frame.
function Responsive.attach(container: GuiBase2d): Frame
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.BackgroundTransparency = 1
	root.Parent = container
	local uiScale = Instance.new("UIScale")
	uiScale.Parent = root
	rootFrame = root

	local function update()
		local screen = container.AbsoluteSize
		if screen.X < 2 or screen.Y < 2 then
			return
		end
		local info = Responsive.compute(screen)
		uiScale.Scale = info.scale
		root.Size = UDim2.fromScale(1 / info.scale, 1 / info.scale)
		local changed = info.layout ~= current.layout or info.size ~= current.size
		current = info
		if changed then
			for _, fn in listeners do
				task.spawn(fn, info)
			end
		end
	end
	container:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	update()
	-- lay out again when Roblox's top bar settles (the HUD may sit in it)
	local function relayout()
		for _, fn in listeners do
			task.spawn(fn, current)
		end
	end
	pcall(function()
		game:GetService("GuiService"):GetPropertyChangedSignal("TopbarInset"):Connect(relayout)
	end)
	task.delay(1, relayout)
	return root
end

-- The free part of Roblox's own top bar (the row with the Roblox menu and
-- chat buttons), measured from the root's top-left in screen points:
-- `left` is where the free space starts, `height` how tall the bar is (the
-- root starts just under it). nil when there's no such bar. The layout test
-- sets `topbarOverride` because a test server has no top bar.
Responsive.topbarOverride = nil :: { left: number, right: number, height: number }?

function Responsive.topbar(): { left: number, right: number, height: number }?
	if Responsive.topbarOverride then
		return Responsive.topbarOverride
	end
	local root = rootFrame
	local ok, inset = pcall(function()
		return game:GetService("GuiService").TopbarInset
	end)
	if not ok or not root or inset.Width < 40 or inset.Max.Y < 30 then
		return nil
	end
	local x = root.AbsolutePosition.X
	return { left = inset.Min.X - x, right = inset.Max.X - x, height = inset.Max.Y }
end

function Responsive.info(): Info
	return current
end

function Responsive.root(): Frame?
	return rootFrame
end

-- Runs fn now and every time the screen size or layout class changes.
function Responsive.onChange(fn: (Info) -> ())
	table.insert(listeners, fn)
	fn(current)
end

-- Forget listeners (layout test rebuilds the interface per screen size).
function Responsive.reset()
	table.clear(listeners)
	current = { scale = 1, size = Responsive.DESIGN, layout = "wide" }
	rootFrame = nil
end

return Responsive
