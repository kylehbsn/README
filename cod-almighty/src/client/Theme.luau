--!strict
-- One look for every button on screen: a glossy chunky finish, a dark
-- outline and a little squish when pressed. Applied to everything in the
-- HUD, including buttons made later, so the whole interface matches.

local TweenService = game:GetService("TweenService")

local Theme = {}

local INK = Color3.fromRGB(30, 40, 60)
local SHEEN = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(245, 245, 245)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(205, 205, 215)),
})
local PRESS = TweenInfo.new(0.08, Enum.EasingStyle.Quad)
local RELEASE = TweenInfo.new(0.18, Enum.EasingStyle.Back)

local function styleButton(b: TextButton)
	if b:GetAttribute("Themed") then
		return
	end
	b:SetAttribute("Themed", true)
	if not b:FindFirstChildOfClass("UIGradient") then
		local g = Instance.new("UIGradient")
		g.Color = SHEEN
		g.Rotation = 90
		g.Parent = b
	end
	if not b:FindFirstChildOfClass("UIStroke") then
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = INK
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = b
	end
	b.TextStrokeTransparency = 0.55
	b.TextStrokeColor3 = INK
	local scale = b:FindFirstChildOfClass("UIScale")
	if not scale then
		local created = Instance.new("UIScale")
		created.Parent = b
		scale = created
	end
	local sc = scale :: UIScale
	b.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
			TweenService:Create(sc, PRESS, { Scale = 0.92 }):Play()
		end
	end)
	b.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
			TweenService:Create(sc, RELEASE, { Scale = 1 }):Play()
		end
	end)
end

function Theme.apply(gui: ScreenGui)
	for _, d in gui:GetDescendants() do
		if d:IsA("TextButton") then
			styleButton(d)
		end
	end
	gui.DescendantAdded:Connect(function(d)
		if d:IsA("TextButton") then
			-- wait a frame so the maker has finished setting it up
			task.defer(styleButton, d)
		end
	end)
end

return Theme
