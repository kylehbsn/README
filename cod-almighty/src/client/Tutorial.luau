--!strict
-- A tutorial under 60 seconds for brand-new players. A glowing line points
-- from you to the next thing to do. Skip any time. Tells the server once
-- it's done (that only sets a "seen it" flag).

local Players = game:GetService("Players")
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Responsive = require(script.Parent.Responsive)

local Tutorial = {}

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

local function myPlot(): Model?
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("OwnerUserId") == Ctx.userId then
			return m
		end
	end
	return nil
end

function Tutorial.start(gui: Frame, toastArea: Frame)
	-- wait until the server has said whether we've seen it
	while Ctx.attr("TutorialDone") == nil do
		Ctx.player:GetAttributeChangedSignal("TutorialDone"):Wait()
	end
	if Ctx.attr("TutorialDone") == true then
		return
	end

	-- Card at the bottom middle, between the thumbstick and the jump button
	local C = Style.Colour
	local card = Style.make("Frame", {
		Name = "Tutorial",
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = C.cream,
		Size = UDim2.fromOffset(540, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 12,
	}, gui)
	card:SetAttribute("HudBlock", true)
	Style.corner(card, 18)
	Style.stroke(card, C.blue, 3)
	Style.pad(card, 12, 14)
	local badge = Style.make("Frame", {
		Name = "Badge",
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = C.blue,
		ZIndex = 12,
	}, card)
	Style.corner(badge, 22)
	local stepText = Style.text(badge, {
		name = "Step",
		text = "1",
		font = Style.Font.display,
		colour = C.white,
		size = 22,
		align = Enum.TextXAlignment.Center,
		box = UDim2.fromScale(1, 1),
	})
	stepText.ZIndex = 12
	local text = Style.text(card, {
		name = "Text",
		size = Style.Text.body,
		font = Style.Font.bold,
		colour = C.ink,
		wrap = true,
		box = UDim2.new(1, -56 - 110, 0, 0),
	})
	text.AutomaticSize = Enum.AutomaticSize.Y
	text.Position = UDim2.fromOffset(56, 0)
	text.ZIndex = 12
	Style.make("UISizeConstraint", { MinSize = Vector2.new(0, 56) }, text)
	local skip = Style.button(card, { text = "Skip", colour = C.slate, size = UDim2.fromOffset(100, Style.TAP), textSize = Style.Text.body })
	skip.Name = "Skip"
	skip.AnchorPoint = Vector2.new(1, 0.5)
	skip.Position = UDim2.new(1, 0, 0.5, 0)
	for _, d in skip:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 12
		end
	end
	skip.ZIndex = 12
	Responsive.onChange(function(info)
		-- Keep clear of Roblox's thumbstick (bottom-left) and jump button
		-- (bottom-right) on touch screens.
		if info.layout ~= "wide" then
			-- phones: the bottom belongs to the thumbs, so join the message column
			card.Parent = toastArea
			card.LayoutOrder = -2
			card.AnchorPoint = Vector2.new(0, 0)
			card.Position = UDim2.new()
			card.Size = UDim2.new(1, 0, 0, 0)
		else
			local side = if Ctx.touch then math.ceil(270 / info.scale) else 40
			card.Parent = gui
			card.AnchorPoint = Vector2.new(0.5, 1)
			card.Size = UDim2.fromOffset(math.min(560, info.size.X - side * 2), 0)
			card.Position = UDim2.new(0.5, 0, 1, -24)
		end
	end)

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
		Ctx.send("TutorialDone")
	end
	skip.Activated:Connect(finish)

	local function pointAt(name: string?)
		local plot = myPlot()
		local target = if plot and name then plot:FindFirstChild(name, true) else nil
		local character = if Players.LocalPlayer then Players.LocalPlayer.Character else nil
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
		for i, step in STEPS do
			if finished then
				return
			end
			text.Text = step.text
			stepText.Text = tostring(i)
			Style.popIn(card)
			local startCash = Ctx.attr("Cash")
			local startIncome = Ctx.attr("Income")
			local started = os.clock()
			while not finished do
				pointAt(step.target)
				if step.waitFor == "collect" then
					local cash = Ctx.attr("Cash")
					if type(cash) == "number" and type(startCash) == "number" and cash > startCash then
						break
					end
				elseif step.waitFor == "buy" then
					local income = Ctx.attr("Income")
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
