--!strict
-- Hired bikes, on this player's screen:
--  * the "Rent a bike" prompt shows your price
--  * while you ride: your walk animation is paused, and a "Hop off" button
--    sits above the jump button (getting on a ride hops you off too)
--  * every rider's legs pedal and wheels turn as fast as they're going

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Responsive = require(script.Parent.Responsive)

local Bikes = {}

local player = Players.LocalPlayer
local WHEEL_CIRCUMFERENCE = 2.2 * math.pi

type Rider = { wheel: number, crank: number }

-- the riding pose (R15): lean in and reach for the bars
local POSE = {
	{ "UpperTorso", "Waist", CFrame.Angles(math.rad(-12), 0, 0) },
	{ "RightUpperArm", "RightShoulder", CFrame.Angles(math.rad(50), 0, math.rad(8)) },
	{ "LeftUpperArm", "LeftShoulder", CFrame.Angles(math.rad(50), 0, math.rad(-8)) },
	{ "RightLowerArm", "RightElbow", CFrame.Angles(math.rad(15), 0, 0) },
	{ "LeftLowerArm", "LeftElbow", CFrame.Angles(math.rad(15), 0, 0) },
}
local riders: { [Model]: Rider } = {}

local function motor(model: Instance, partName: string, jointName: string): Motor6D?
	local p = model:FindFirstChild(partName)
	local j = p and p:FindFirstChild(jointName)
	return if j and j:IsA("Motor6D") then j else nil
end

local function animate(dt: number)
	for character, r in riders do
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local bike = character:FindFirstChild("HireBike")
		if not root or not bike or not character.Parent then
			riders[character] = nil
			continue
		end
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		r.wheel += speed * dt / WHEEL_CIRCUMFERENCE * math.pi * 2
		r.crank += speed * dt / WHEEL_CIRCUMFERENCE * math.pi * 2 * 0.45
		for _, d in bike:GetDescendants() do
			if d:IsA("Motor6D") then
				d.Transform = CFrame.Angles(if d.Name == "CrankMotor" then -r.crank else -r.wheel, 0, 0)
			end
		end
		for _, pose in POSE do
			local j = motor(character, pose[1] :: string, pose[2] :: string)
			if j then
				j.Transform = pose[3] :: CFrame
			end
		end
		-- legs follow the pedals: thighs forward, knees bending in turn
		for _, side in { "Right", "Left" } do
			local a = r.crank + (if side == "Left" then math.pi else 0)
			local hip = motor(character, side .. "UpperLeg", side .. "Hip")
			local knee = motor(character, side .. "LowerLeg", side .. "Knee")
			if hip then
				hip.Transform = CFrame.Angles(math.rad(38 + 18 * math.sin(a)), 0, 0)
			end
			if knee then
				knee.Transform = CFrame.Angles(math.rad(-50 - 28 * math.sin(a + 1.2)), 0, 0)
			end
		end
	end
end

local function watchRider(character: Instance)
	if character:IsA("Model") then
		riders[character] = { wheel = 0, crank = 0 }
	end
end

local function stopRider(character: Instance)
	if character:IsA("Model") then
		riders[character] = nil
		-- stand back up
		for _, side in { "Right", "Left" } do
			for _, pair in { { "UpperLeg", "Hip" }, { "LowerLeg", "Knee" } } do
				local j = motor(character, side .. pair[1], side .. pair[2])
				if j then
					j.Transform = CFrame.identity
				end
			end
		end
		for _, pose in POSE do
			local j = motor(character, pose[1] :: string, pose[2] :: string)
			if j then
				j.Transform = CFrame.identity
			end
		end
	end
end

function Bikes.start(root: GuiObject)
	if not Ctx.live then
		return
	end
	for _, c in CollectionService:GetTagged("BikeRider") do
		watchRider(c)
	end
	CollectionService:GetInstanceAddedSignal("BikeRider"):Connect(watchRider)
	CollectionService:GetInstanceRemovedSignal("BikeRider"):Connect(stopRider)
	RunService.RenderStepped:Connect(animate)

	-- Hop off button --------------------------------------------------------
	local C = Style.Colour
	local button = Style.make("TextButton", {
		Name = "HopOffButton",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(110, 54),
		BackgroundColor3 = C.blue,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 9,
	}, root)
	button:SetAttribute("HudBlock", true)
	Style.corner(button, 27)
	Style.gradient(button, Color3.fromRGB(110, 220, 220), Color3.fromRGB(30, 140, 150))
	Style.stroke(button, Color3.fromRGB(10, 70, 75), 3)
	Style.text(button, {
		name = "Label",
		text = "Hop off",
		font = Style.Font.display,
		colour = Color3.new(1, 1, 1),
		size = 24,
		align = Enum.TextXAlignment.Center,
		box = UDim2.fromScale(1, 1),
	}).ZIndex = 9
	Style.interact(button)
	button.Activated:Connect(function()
		Ctx.send("Bike", "off")
	end)
	Responsive.onChange(function(info)
		-- left of the jump button on touch screens (the SHOO! button sits above it)
		local small = info.size.Y * info.scale <= 500 or info.size.X * info.scale <= 500
		if Ctx.touch then
			local jumpLeft = if small then 100 else 170
			button.Position = UDim2.new(1, -math.ceil(jumpLeft / info.scale) - 8, 1, -24)
		else
			button.Position = UDim2.new(1, -24, 1, -160)
		end
	end)

	-- your own ride: pause the walk animation while you pedal
	local function onCharacter(character: Model)
		local function update()
			local on = character:GetAttribute("Riding") == true
			button.Visible = on
			local walker = character:FindFirstChild("Animate")
			if walker and walker:IsA("LocalScript") then
				walker.Enabled = not on
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
			if on and animator then
				for _, track in animator:GetPlayingAnimationTracks() do
					track:Stop(0.1)
				end
			end
		end
		character:GetAttributeChangedSignal("Riding"):Connect(update)
		update()
	end
	if player.Character then
		onCharacter(player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)

	-- getting on a ride (or into anything else with a prompt) hops you off
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if who ~= player then
			return
		end
		local kind = prompt:GetAttribute("PromptKind")
		if (kind == "wheel" or kind == "helter") and player.Character and player.Character:GetAttribute("Riding") then
			Ctx.send("Bike", "off")
		end
	end)

	-- the prompt shows your price
	local function price()
		for _, prompt in CollectionService:GetTagged("BikeHirePrompt") do
			if prompt:IsA("ProximityPrompt") then
				prompt.ActionText = "Rent a bike (" .. Economy.formatCash(Ctx.number("BikePrice")) .. ")"
			end
		end
	end
	Ctx.watch({ "BikePrice" }, price)
	CollectionService:GetInstanceAddedSignal("BikeHirePrompt"):Connect(price)
	price()
end

return Bikes
