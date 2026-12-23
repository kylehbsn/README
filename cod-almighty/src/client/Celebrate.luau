--!strict
-- A bit of fun: confetti when you buy something, and a big banner when your
-- chippy grows to a new stage. Pieces are reused so cheap phones stay smooth.

local TweenService = game:GetService("TweenService")

local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)

local Celebrate = {}

local PIECES = 24
local COLOURS = {
	Color3.fromRGB(240, 80, 70),
	Color3.fromRGB(255, 200, 40),
	Color3.fromRGB(70, 180, 90),
	Color3.fromRGB(60, 150, 230),
	Color3.fromRGB(240, 130, 200),
}

export type Celebrate = { stage: (name: string) -> (), confetti: (count: number) -> () }

function Celebrate.start(gui: Frame): Celebrate
	local layer = Instance.new("Frame")
	layer.Name = "Confetti"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.ZIndex = 8
	layer.Parent = gui
	local rng = Random.new()
	local pool: { Frame } = {}
	for i = 1, PIECES do
		local f = Instance.new("Frame")
		f.Size = UDim2.new(0, 10, 0, 14)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = COLOURS[(i % #COLOURS) + 1]
		f.Visible = false
		f.ZIndex = 8
		f.Parent = layer
		pool[i] = f
	end

	local function confetti(count: number)
		for i = 1, math.min(count, PIECES) do
			local f = pool[i]
			local x = rng:NextNumber(0.25, 0.75)
			f.Position = UDim2.fromScale(x, 0.12)
			f.Rotation = rng:NextNumber(0, 360)
			f.BackgroundTransparency = 0
			f.Visible = true
			local tween = TweenService:Create(
				f,
				TweenInfo.new(rng:NextNumber(1.1, 1.8), Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{
					Position = UDim2.fromScale(x + rng:NextNumber(-0.2, 0.2), rng:NextNumber(0.7, 1.0)),
					Rotation = f.Rotation + rng:NextNumber(-540, 540),
					BackgroundTransparency = 1,
				}
			)
			tween.Completed:Once(function()
				f.Visible = false
			end)
			tween:Play()
		end
	end

	-- stage banner: a big gold ribbon with a star
	local banner = Style.make("Frame", {
		Name = "StageBanner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.38),
		Size = UDim2.fromOffset(560, 96),
		BackgroundColor3 = Style.Colour.orange,
		Visible = false,
		ZIndex = 9,
	}, gui)
	Style.corner(banner, 24)
	Style.gradient(banner, Color3.fromRGB(255, 214, 90), Color3.fromRGB(240, 130, 20))
	Style.stroke(banner, Color3.fromRGB(255, 245, 200), 3, 0)
	local limit = Style.make("UISizeConstraint", { MaxSize = Vector2.new(560, 96) }, banner)
	limit.Name = "Limit"
	local star = Style.icon(banner, "star", 56)
	star.AnchorPoint = Vector2.new(0, 0.5)
	star.Position = UDim2.new(0, 18, 0.5, 0)
	star.ZIndex = 9
	local label = Style.text(banner, {
		name = "Text",
		font = Style.Font.display,
		colour = Style.Colour.white,
		scaled = { min = 16, max = 34 },
		box = UDim2.new(1, -100, 1, -20),
	})
	label.Position = UDim2.fromOffset(86, 10)
	label.ZIndex = 9
	Style.make("UIStroke", { Color = Color3.fromRGB(150, 70, 0), Thickness = 2, Transparency = 0.2 }, label)
	-- never wider than the screen
	banner.Size = UDim2.new(1, -32, 0, 96)

	local function stage(name: string)
		label.Text = "Your chippy is now a " .. string.upper(name) .. "!"
		banner.Visible = true
		Style.popIn(banner)
		confetti(PIECES)
		task.delay(3, function()
			banner.Visible = false
		end)
	end

	local lastStage = Ctx.attr("Stage")
	Ctx.watch({ "Stage" }, function()
		local now = Ctx.attr("Stage")
		local was = lastStage
		lastStage = now
		-- only when growing (not on join or after a branch/reset)
		if type(now) ~= "string" or now == "Van" or was == nil or was == now then
			return
		end
		stage(now)
	end)

	Ctx.on("Notify", function(kind: unknown)
		if kind == "buy" then
			confetti(12)
		end
	end)
	return { stage = stage, confetti = confetti }
end

return Celebrate
