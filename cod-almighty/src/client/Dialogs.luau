--!strict
-- The "are you sure?" box for opening a new branch, and the red banner shown
-- when this visit can't be saved. Big buttons for thumbs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)

local Dialogs = {}

local FONT = Enum.Font.FredokaOne

local function corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

local function label(parent: Instance, text: string, size: UDim2, pos: UDim2, colour: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = size
	t.Position = pos
	t.BackgroundTransparency = 1
	t.Font = FONT
	t.TextScaled = true
	t.TextWrapped = true
	t.TextColor3 = colour
	t.Text = text
	t.Parent = parent
	return t
end

local function button(parent: Instance, text: string, colour: Color3, pos: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0.44, 0, 0, 60)
	b.AnchorPoint = Vector2.new(0, 1)
	b.Position = pos
	b.BackgroundColor3 = colour
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = FONT
	b.TextScaled = true
	b.Text = text
	corner(b, 14)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = b
	b.Parent = parent
	return b
end

function Dialogs.start(gui: ScreenGui)
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local prompt = remotes:WaitForChild("BranchPrompt") :: RemoteEvent
	local openBranch = remotes:WaitForChild("OpenBranch") :: RemoteEvent
	local saveStatus = remotes:WaitForChild("SaveStatus") :: RemoteEvent

	-- New branch confirmation -------------------------------------------------
	local box = Instance.new("Frame")
	box.Name = "BranchConfirm"
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.new(0.8, 0, 0, 300)
	box.BackgroundColor3 = Color3.fromRGB(255, 250, 235)
	box.Visible = false
	box.ZIndex = 10
	box.Parent = gui
	corner(box, 20)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = Color3.fromRGB(255, 200, 40)
	stroke.Parent = box
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(480, 300)
	limit.Parent = box
	local pad = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(pad :: any)[side] = UDim.new(0, 16)
	end
	pad.Parent = box

	label(box, "Open a New Branch?", UDim2.new(1, 0, 0, 44), UDim2.new(), Color3.fromRGB(200, 120, 0))
	local body = label(
		box,
		"",
		UDim2.new(1, 0, 0, 120),
		UDim2.new(0, 0, 0, 52),
		Color3.fromRGB(50, 50, 60)
	)
	local yes = button(box, "Yes, open it!", Color3.fromRGB(70, 180, 90), UDim2.new(0, 0, 1, 0))
	local no = button(box, "Not yet", Color3.fromRGB(110, 110, 130), UDim2.new(0.56, 0, 1, 0))

	local function answer(ok: boolean)
		box.Visible = false
		openBranch:FireServer(ok)
	end
	yes.Activated:Connect(function()
		answer(true)
	end)
	no.Activated:Connect(function()
		answer(false)
	end)
	prompt.OnClientEvent:Connect(function(bonus: unknown)
		if type(bonus) ~= "number" then
			return
		end
		body.Text = "You'll start again with a rusty van and £15, and lose your upgrades. "
			.. "But you'll earn +"
			.. math.floor(bonus)
			.. "% on everything, for good."
		box.Visible = true
	end)

	-- Daily reward ----------------------------------------------------------------
	local dailyOffer = remotes:WaitForChild("DailyOffer") :: RemoteEvent
	local claimDaily = remotes:WaitForChild("ClaimDaily") :: RemoteEvent
	local daily = box:Clone()
	daily.Name = "DailyReward"
	for _, c in daily:GetChildren() do
		if c:IsA("TextLabel") or c:IsA("TextButton") then
			c:Destroy()
		end
	end
	daily.Visible = false
	daily.Parent = gui
	label(daily, "Daily reward!", UDim2.new(1, 0, 0, 44), UDim2.new(), Color3.fromRGB(40, 150, 70))
	local dailyBody =
		label(daily, "", UDim2.new(1, 0, 0, 120), UDim2.new(0, 0, 0, 52), Color3.fromRGB(50, 50, 60))
	local claim = button(daily, "Claim", Color3.fromRGB(70, 180, 90), UDim2.new(0.28, 0, 1, 0))
	claim.Activated:Connect(function()
		daily.Visible = false
		claimDaily:FireServer()
	end)
	dailyOffer.OnClientEvent:Connect(function(streak: unknown, amount: unknown)
		if type(streak) ~= "number" or type(amount) ~= "number" then
			return
		end
		dailyBody.Text = "Day "
			.. math.floor(streak)
			.. " in a row: "
			.. Economy.formatCash(amount)
			.. "\nCome back tomorrow for a bigger one!"
		daily.Visible = true
	end)

	-- Save problem banner (stays until they leave) ------------------------------
	local banner = Instance.new("TextLabel")
	banner.Name = "SaveBanner"
	banner.AnchorPoint = Vector2.new(0.5, 1)
	banner.Position = UDim2.new(0.5, 0, 1, -12)
	banner.Size = UDim2.new(0.5, 0, 0, 70) -- clear of the thumbstick and jump button
	banner.BackgroundColor3 = Color3.fromRGB(200, 40, 40)
	banner.TextColor3 = Color3.new(1, 1, 1)
	banner.Font = FONT
	banner.TextScaled = true
	banner.TextWrapped = true
	banner.Visible = false
	banner.Parent = gui
	corner(banner, 12)
	local bpad = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(bpad :: any)[side] = UDim.new(0, 6)
	end
	bpad.Parent = banner
	saveStatus.OnClientEvent:Connect(function(message: unknown)
		if type(message) == "string" then
			banner.Text = "⚠ " .. message
			banner.Visible = true
		end
	end)
end

return Dialogs
