--!strict
-- A tutorial under 60 seconds for brand-new players. A glowing line points
-- from you to the next thing to do. Skip any time. Tells the server once
-- it's done (that only sets a "seen it" flag).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tutorial = {}

local FONT = Enum.Font.FredokaOne

type Step = {
	text: string,
	target: string?, -- part name in your plot to point at
	waitFor: string?, -- "collect" | "buy"; otherwise moves on by itself
	seconds: number?,
}

local STEPS: { Step } = {
	{ text = "Customers buy your chips. Their money goes in the till.", target = "TillPad", seconds = 6 },
	{ text = "Walk onto the golden pad to collect your till.", target = "TillPad", waitFor = "collect" },
	{ text = "Now step on a green button to buy an upgrade.", target = "Button1", waitFor = "buy" },
	{ text = "Seagulls will try to nick your till money. Tap them to shoo them off!", seconds = 6 },
	{ text = "Champion! Now turn that rusty van into a proper chippy.", seconds = 4 },
}

local function myPlot(player: Player): Model?
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("OwnerUserId") == player.UserId then
			return m
		end
	end
	return nil
end

function Tutorial.start(gui: ScreenGui)
	local player = Players.LocalPlayer
	local done = (ReplicatedStorage:WaitForChild("Remotes")):WaitForChild("TutorialDone") :: RemoteEvent

	-- wait until the server has said whether we've seen it
	while player:GetAttribute("TutorialDone") == nil do
		player:GetAttributeChangedSignal("TutorialDone"):Wait()
	end
	if player:GetAttribute("TutorialDone") == true then
		return
	end

	-- Card at the bottom middle, between the thumbstick and the jump button
	local card = Instance.new("Frame")
	card.Name = "Tutorial"
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -96)
	card.Size = UDim2.new(0.5, 0, 0, 96)
	card.BackgroundColor3 = Color3.fromRGB(255, 250, 235)
	card.Parent = gui
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 16)
	c.Parent = card
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.fromRGB(60, 150, 230)
	st.Parent = card
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(260, 0)
	limit.MaxSize = Vector2.new(520, 96)
	limit.Parent = card

	local text = Instance.new("TextLabel")
	text.Size = UDim2.new(0.74, 0, 1, -12)
	text.Position = UDim2.new(0, 10, 0, 6)
	text.BackgroundTransparency = 1
	text.Font = FONT
	text.TextScaled = true
	text.TextWrapped = true
	text.TextColor3 = Color3.fromRGB(40, 40, 60)
	text.Parent = card

	local skip = Instance.new("TextButton")
	skip.AnchorPoint = Vector2.new(1, 0.5)
	skip.Position = UDim2.new(1, -8, 0.5, 0)
	skip.Size = UDim2.new(0.22, 0, 0, 56)
	skip.BackgroundColor3 = Color3.fromRGB(110, 110, 130)
	skip.TextColor3 = Color3.new(1, 1, 1)
	skip.Font = FONT
	skip.TextScaled = true
	skip.Text = "Skip"
	skip.Parent = card
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 12)
	sc.Parent = skip

	-- Guide line from you to the target
	local beam = Instance.new("Beam")
	beam.Width0 = 0.6
	beam.Width1 = 0.6
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 220, 60))
	beam.Transparency = NumberSequence.new(0.2)
	beam.Enabled = false
	beam.Parent = workspace.Terrain
	local fromAtt = Instance.new("Attachment")
	local toAtt = Instance.new("Attachment")
	toAtt.Parent = workspace.Terrain
	beam.Attachment0 = fromAtt
	beam.Attachment1 = toAtt

	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		card:Destroy()
		beam:Destroy()
		fromAtt:Destroy()
		toAtt:Destroy()
		done:FireServer()
	end
	skip.Activated:Connect(finish)

	local function pointAt(name: string?)
		local plot = myPlot(player)
		local target = if plot and name then plot:FindFirstChild(name, true) else nil
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if target and target:IsA("BasePart") and root then
			fromAtt.Parent = root
			toAtt.WorldPosition = target.Position + Vector3.new(0, 1, 0)
			beam.Enabled = true
		else
			beam.Enabled = false
		end
	end

	task.spawn(function()
		for _, step in STEPS do
			if finished then
				return
			end
			text.Text = step.text
			local startCash = player:GetAttribute("Cash")
			local startIncome = player:GetAttribute("Income")
			local started = os.clock()
			while not finished do
				pointAt(step.target)
				if step.waitFor == "collect" then
					local cash = player:GetAttribute("Cash")
					if type(cash) == "number" and type(startCash) == "number" and cash > startCash then
						break
					end
				elseif step.waitFor == "buy" then
					local income = player:GetAttribute("Income")
					if type(income) == "number" and type(startIncome) == "number" and income > startIncome then
						break
					end
				elseif os.clock() - started >= (step.seconds or 5) then
					break
				end
				task.wait(0.2)
			end
		end
		finish()
	end)
end

return Tutorial
