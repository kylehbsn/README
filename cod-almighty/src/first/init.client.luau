--!strict
-- Our own loading screen: the Cod Almighty banner and a few daft tips,
-- shown until the game has loaded and your chippy is ready. Runs first,
-- before anything else arrives, so it only uses things it carries itself.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local LOADING_IMAGE = require(script:WaitForChild("LoadingImage")) :: number
local MIN_SECONDS = 2.5
local MAX_SECONDS = 15

local TIPS = {
	"Tip: stand on the gold pad to bank your till.",
	"Tip: tap a seagull to shoo it. It'll be back. They always come back.",
	"Tip: the Friday Night Rush means double cash for everyone!",
	"Tip: serve VIPs quickly for a posh tip.",
	"Tip: a new branch gives you +25% for good.",
	"Fact: mushy peas count as one of your five a day. Probably.",
	"Fact: Big Ron has never once smiled. Allegedly.",
	"Tip: gulls only nick cash from the till, never from your bank.",
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ResetOnSpawn = false

local back = Instance.new("Frame")
back.Size = UDim2.fromScale(1, 1)
back.BackgroundColor3 = Color3.fromRGB(58, 166, 234)
back.BorderSizePixel = 0
back.Parent = gui
local gradient = Instance.new("UIGradient")
gradient.Rotation = 90
gradient.Color = ColorSequence.new(Color3.fromRGB(58, 166, 234), Color3.fromRGB(189, 238, 255))
gradient.Parent = back

local banner = Instance.new("ImageLabel")
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.fromScale(0.5, 0.42)
banner.Size = UDim2.fromScale(0.8, 0.55)
banner.BackgroundTransparency = 1
banner.ScaleType = Enum.ScaleType.Fit
banner.Image = if LOADING_IMAGE ~= 0 then "rbxassetid://" .. LOADING_IMAGE else ""
banner.Parent = back

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.42)
title.Size = UDim2.fromScale(0.8, 0.15)
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.TextScaled = true
title.TextColor3 = Color3.fromRGB(255, 214, 70)
title.TextStrokeTransparency = 0
title.Text = "COD ALMIGHTY"
title.Visible = LOADING_IMAGE == 0 -- only if the picture is missing
title.Parent = back

local tip = Instance.new("TextLabel")
tip.AnchorPoint = Vector2.new(0.5, 0)
tip.Position = UDim2.fromScale(0.5, 0.75)
tip.Size = UDim2.fromScale(0.85, 0.08)
tip.BackgroundTransparency = 1
tip.Font = Enum.Font.FredokaOne
tip.TextScaled = true
tip.TextColor3 = Color3.fromRGB(30, 40, 60)
tip.Text = TIPS[math.random(1, #TIPS)]
tip.Parent = back
local tipSize = Instance.new("UITextSizeConstraint")
tipSize.MaxTextSize = 34
tipSize.Parent = tip

local status = Instance.new("TextLabel")
status.AnchorPoint = Vector2.new(0.5, 0)
status.Position = UDim2.fromScale(0.5, 0.86)
status.Size = UDim2.fromScale(0.6, 0.06)
status.BackgroundTransparency = 1
status.Font = Enum.Font.FredokaOne
status.TextScaled = true
status.TextColor3 = Color3.new(1, 1, 1)
status.TextStrokeTransparency = 0.4
status.Text = "Heating the fryers"
status.Parent = back
local statusSize = Instance.new("UITextSizeConstraint")
statusSize.MaxTextSize = 28
statusSize.Parent = status

gui.Parent = playerGui
ReplicatedFirst:RemoveDefaultLoadingScreen()

local started = os.clock()
local function ready(): boolean
	-- loaded, and the server has given us a chippy (our cash shows up)
	return game:IsLoaded() and player:GetAttribute("Cash") ~= nil
end

local steps = 0
local lastTip = os.clock()
while os.clock() - started < MAX_SECONDS and not (ready() and os.clock() - started >= MIN_SECONDS) do
	steps += 1
	status.Text = "Heating the fryers" .. string.rep(".", steps % 4)
	if os.clock() - lastTip > 3.5 then
		lastTip = os.clock()
		tip.Text = TIPS[math.random(1, #TIPS)]
	end
	task.wait(0.35)
end

local fade = TweenInfo.new(0.6)
TweenService:Create(back, fade, { BackgroundTransparency = 1 }):Play()
TweenService:Create(banner, fade, { ImageTransparency = 1 }):Play()
for _, label in { title, tip, status } do
	TweenService:Create(label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end
task.wait(0.7)
gui:Destroy()
