--!strict
-- A bit of fun: confetti when you buy something, and a big banner when your
-- chippy grows to a new stage. Pieces are reused so cheap phones stay smooth.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Ui)

local Celebrate = {}

local PIECES = 24
local COLOURS = {
	Color3.fromRGB(240, 80, 70),
	Color3.fromRGB(255, 200, 40),
	Color3.fromRGB(70, 180, 90),
	Color3.fromRGB(60, 150, 230),
	Color3.fromRGB(240, 130, 200),
}

function Celebrate.start(gui: ScreenGui)
	local player = Players.LocalPlayer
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

	-- stage banner
	local banner = Ui.label(gui, "", 70, Color3.new(1, 1, 1))
	banner.Name = "StageBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.4)
	banner.Size = UDim2.new(0.8, 0, 0, 70)
	banner.BackgroundColor3 = Color3.fromRGB(240, 150, 20)
	banner.BackgroundTransparency = 0
	banner.TextStrokeTransparency = 0.3
	banner.Visible = false
	banner.ZIndex = 9
	Ui.corner(banner, 18)
	Ui.pad(banner, 8)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(560, 70)
	limit.Parent = banner
	local scale = Instance.new("UIScale")
	scale.Parent = banner

	local lastStage = player:GetAttribute("Stage")
	player:GetAttributeChangedSignal("Stage"):Connect(function()
		local stage = player:GetAttribute("Stage")
		local was = lastStage
		lastStage = stage
		-- only when growing (not on join or after a branch/reset)
		if type(stage) ~= "string" or stage == "Van" or was == nil or was == stage then
			return
		end
		banner.Text = "Your chippy is now a " .. string.upper(stage) .. "!"
		banner.Visible = true
		scale.Scale = 0.3
		TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		confetti(PIECES)
		task.delay(3, function()
			banner.Visible = false
		end)
	end)

	local notify = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notify") :: RemoteEvent
	notify.OnClientEvent:Connect(function(kind: unknown)
		if kind == "buy" then
			confetti(12)
		end
	end)
end

return Celebrate
