--!strict
-- Hired bikes, tandems, scooters and pedalos, on this player's screen:
--  * each "Rent a ..." prompt shows your price
--  * while you ride: your walk animation is paused, and a "Hop off" button
--    sits above the jump button (getting on a ride hops you off too)
--  * every rider's legs pedal and wheels turn as fast as they're going

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Responsive = require(script.Parent.Responsive)

local Bikes = {}

local player = Players.LocalPlayer
-- how far one turn of the wheels carries you, by what you're on
local ROLL: { [string]: number } = { bike = 2.2 * math.pi, tandem = 2.2 * math.pi, passenger = 2.2 * math.pi, scooter = math.pi, pedalo = 2.5 }

type Rider = { wheel: number, crank: number }
type Pose = { { any } }

local function r(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- poses (R15), by what you're on: bikes lean in and reach for the bars,
-- the scooter sits up straight, the pedalo leans back
local LEAN: Pose = {
	{ "UpperTorso", "Waist", r(-12) },
	{ "RightUpperArm", "RightShoulder", r(50, 0, 8) },
	{ "LeftUpperArm", "LeftShoulder", r(50, 0, -8) },
	{ "RightLowerArm", "RightElbow", r(15) },
	{ "LeftLowerArm", "LeftElbow", r(15) },
}
local POSES: { [string]: Pose } = {
	bike = LEAN,
	tandem = LEAN,
	passenger = {
		{ "UpperTorso", "Waist", r(-10) },
		{ "RightUpperArm", "RightShoulder", r(42, 0, 6) },
		{ "LeftUpperArm", "LeftShoulder", r(42, 0, -6) },
		{ "RightLowerArm", "RightElbow", r(25) },
		{ "LeftLowerArm", "LeftElbow", r(25) },
	},
	scooter = {
		{ "RightUpperArm", "RightShoulder", r(40, 0, 6) },
		{ "LeftUpperArm", "LeftShoulder", r(40, 0, -6) },
		{ "RightLowerArm", "RightElbow", r(30) },
		{ "LeftLowerArm", "LeftElbow", r(30) },
		{ "RightUpperLeg", "RightHip", r(85, 0, -4) },
		{ "LeftUpperLeg", "LeftHip", r(85, 0, 4) },
		{ "RightLowerLeg", "RightKnee", r(-85) },
		{ "LeftLowerLeg", "LeftKnee", r(-85) },
	},
	pedalo = {
		{ "UpperTorso", "Waist", r(8) },
		{ "RightUpperArm", "RightShoulder", r(20, 0, 10) },
		{ "LeftUpperArm", "LeftShoulder", r(10, 0, -12) },
		{ "RightLowerArm", "RightElbow", r(30) },
		{ "LeftLowerArm", "LeftElbow", r(20) },
	},
}
-- every joint any pose touches (to stand back up afterwards)
local JOINTS = {
	{ "UpperTorso", "Waist" },
	{ "RightUpperArm", "RightShoulder" },
	{ "LeftUpperArm", "LeftShoulder" },
	{ "RightLowerArm", "RightElbow" },
	{ "LeftLowerArm", "LeftElbow" },
	{ "RightUpperLeg", "RightHip" },
	{ "LeftUpperLeg", "LeftHip" },
	{ "RightLowerLeg", "RightKnee" },
	{ "LeftLowerLeg", "LeftKnee" },
}
local riders: { [Model]: Rider } = {}

local function motor(model: Instance, partName: string, jointName: string): Motor6D?
	local p = model:FindFirstChild(partName)
	local j = p and p:FindFirstChild(jointName)
	return if j and j:IsA("Motor6D") then j else nil
end

-- the vehicle: your own, or the tandem you're sat on the back of
local function vehicleOf(character: Model): Instance?
	local own = character:FindFirstChild("HireBike")
	if own then
		return own
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return seat and seat.Parent
end

local function animate(dt: number)
	for character, rider in riders do
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local kind = character:GetAttribute("Riding")
		local vehicle = vehicleOf(character)
		if not root or not vehicle or not character.Parent or type(kind) ~= "string" then
			continue
		end
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		local turn = speed * dt / (ROLL[kind :: string] or ROLL.bike) * math.pi * 2
		rider.wheel += turn
		rider.crank += turn * (if kind == "pedalo" then 1 else 0.45)
		if kind ~= "passenger" then
			for _, d in vehicle:GetDescendants() do
				if d:IsA("Motor6D") then
					d.Transform = CFrame.Angles(if d.Name == "CrankMotor" then -rider.crank else -rider.wheel, 0, 0)
				end
			end
		end
		for _, pose in POSES[kind] or LEAN do
			local j = motor(character, pose[1] :: string, pose[2] :: string)
			if j then
				j.Transform = pose[3] :: CFrame
			end
		end
		if kind == "scooter" then
			continue
		end
		-- legs follow the pedals: thighs forward, knees bending in turn
		local reclined = kind == "pedalo"
		for _, side in { "Right", "Left" } do
			local a = rider.crank + (if side == "Left" then math.pi else 0)
			local hip = motor(character, side .. "UpperLeg", side .. "Hip")
			local knee = motor(character, side .. "LowerLeg", side .. "Knee")
			if hip then
				hip.Transform = if reclined then r(62 + 16 * math.sin(a)) else r(38 + 18 * math.sin(a))
			end
			if knee then
				knee.Transform = if reclined then r(-30 - 26 * math.sin(a + 1.2)) else r(-50 - 28 * math.sin(a + 1.2))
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
		for _, pair in JOINTS do
			local j = motor(character, pair[1], pair[2])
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
			local on = character:GetAttribute("Riding") ~= nil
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

	-- each prompt shows your price
	local function price()
		local base = Ctx.number("BikePrice")
		for _, prompt in CollectionService:GetTagged("BikeHirePrompt") do
			local kind = prompt:GetAttribute("Vehicle")
			local k = if type(kind) == "string" then Config.Bikes.Kinds[kind] else nil
			if prompt:IsA("ProximityPrompt") and k then
				prompt.ActionText = "Rent a " .. k.Label .. " (" .. Economy.formatCash(Economy.hirePrice(base, kind :: string)) .. ")"
			end
		end
	end
	Ctx.watch({ "BikePrice" }, price)
	CollectionService:GetInstanceAddedSignal("BikeHirePrompt"):Connect(price)
	price()
end

return Bikes
