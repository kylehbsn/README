--!strict
-- Bike hire on the promenade. A little stand with a hire hut and a rack of
-- seaside bikes. "Rent a bike" costs a few seconds of your earnings
-- (Economy.bikePrice); you then ride a bike of your own anywhere on the map,
-- faster than walking, until you tap "Hop off", sit down, get on a ride or
-- reset.
--
-- The bike is welded under the character (no physics vehicle to tip over),
-- the rider sits up with hands on the bars, and every player's screen pedals
-- the legs and turns the wheels (see client/Bikes).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)

local Bikes = {}

-- Where the stand is: on the promenade, west of the plots, facing the sea.
Bikes.STAND = CFrame.new(-271, 0, 6)

local COLOURS = {
	Color3.fromRGB(40, 170, 170),
	Color3.fromRGB(230, 80, 70),
	Color3.fromRGB(250, 200, 50),
	Color3.fromRGB(70, 130, 220),
}
local BLACK = Color3.fromRGB(25, 25, 28)
local CHROME = Color3.fromRGB(200, 205, 210)

-- Bike geometry, in the bike's own space: ground at y = 0, front is -Z.
local WHEEL = 2.2
local FRONT = Vector3.new(0, WHEEL / 2, -1.75)
local BACK = Vector3.new(0, WHEEL / 2, 1.75)
local CRANK = Vector3.new(0, 0.85, 0.1)
local SEAT = Vector3.new(0, 2.45, 0.5)
local HEAD = Vector3.new(0, 2.35, -1.25)
local BAR = Vector3.new(0, 3.3, -1.1)

type Kit = {
	tube: (name: string, a: Vector3, b: Vector3, width: number, colour: Color3, material: Enum.Material?) -> BasePart,
	block: (name: string, size: Vector3, cf: CFrame, colour: Color3, material: Enum.Material?, shape: string?) -> BasePart,
}

-- Builds one bike. Returns the model, its root (an invisible part at the
-- bike's origin) and the spinning bits (wheels and cranks), each still
-- unattached so the caller can anchor or weld them.
local function makeBike(at: CFrame, colour: Color3): (Model, BasePart, { BasePart }, { BasePart })
	local model = Instance.new("Model")
	model.Name = "HireBike"
	local function add(p: BasePart): BasePart
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end
	local kit: Kit = {
		tube = function(name, a, b, width, c, material)
			local p = Instance.new("Part")
			p.Name = name
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new((b - a).Magnitude, width, width)
			-- cylinders run along X: point X from a to b
			p.CFrame = at * CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
			p.Color = c
			p.Material = material or Enum.Material.Metal
			return add(p)
		end,
		block = function(name, size, cf, c, material, shape)
			local p: BasePart
			if shape == "Wedge" then
				p = Instance.new("WedgePart")
			else
				local part = Instance.new("Part")
				if shape == "Cylinder" then
					part.Shape = Enum.PartType.Cylinder
				elseif shape == "Ball" then
					part.Shape = Enum.PartType.Ball
				end
				p = part
			end
			p.Name = name
			p.Size = size
			p.CFrame = at * cf
			p.Color = c
			p.Material = material or Enum.Material.SmoothPlastic
			return add(p)
		end,
	}
	local root = kit.block("BikeRoot", Vector3.new(0.2, 0.2, 0.2), CFrame.identity, colour)
	root.Transparency = 1
	model.PrimaryPart = root

	-- frame: a step-through hire bike
	kit.tube("Frame", HEAD, CRANK + Vector3.new(0, 0.1, -0.1), 0.24, colour)
	kit.tube("Frame", HEAD + Vector3.new(0, -0.35, 0), CRANK + Vector3.new(0, 0.45, -0.35), 0.2, colour)
	kit.tube("Frame", CRANK, SEAT - Vector3.new(0, 0.25, 0), 0.24, colour)
	kit.tube("Frame", CRANK, BACK, 0.14, colour)
	kit.tube("Frame", SEAT - Vector3.new(0, 0.35, 0), BACK, 0.13, colour)
	kit.tube("HeadTube", HEAD + Vector3.new(0, -0.3, 0.05), HEAD + Vector3.new(0, 0.3, -0.05), 0.28, colour)
	kit.tube("Fork", HEAD + Vector3.new(0.18, -0.2, 0), FRONT + Vector3.new(0.18, 0, 0), 0.1, CHROME)
	kit.tube("Fork", HEAD + Vector3.new(-0.18, -0.2, 0), FRONT + Vector3.new(-0.18, 0, 0), 0.1, CHROME)
	-- seat post and a sprung saddle
	kit.tube("SeatPost", SEAT - Vector3.new(0, 0.3, 0), SEAT, 0.1, CHROME)
	kit.block("Saddle", Vector3.new(0.6, 0.18, 0.95), CFrame.new(SEAT + Vector3.new(0, 0.1, 0.05)), Color3.fromRGB(70, 45, 30), Enum.Material.Leather)
	kit.block("SaddleNose", Vector3.new(0.3, 0.15, 0.45), CFrame.new(SEAT + Vector3.new(0, 0.1, -0.55)), Color3.fromRGB(70, 45, 30), Enum.Material.Leather)
	-- stem, swept-back bars and grips
	kit.tube("Stem", HEAD + Vector3.new(0, 0.25, 0), BAR, 0.12, CHROME)
	for _, side in { -1, 1 } do
		kit.tube("Bars", BAR, BAR + Vector3.new(side * 0.75, 0.05, 0.3), 0.1, CHROME)
		kit.tube("Grip", BAR + Vector3.new(side * 0.75, 0.05, 0.3), BAR + Vector3.new(side * 0.95, 0.05, 0.5), 0.14, BLACK, Enum.Material.Rubber)
	end
	kit.block("Bell", Vector3.new(0.2, 0.2, 0.2), CFrame.new(BAR + Vector3.new(0.35, 0.12, 0.12)), CHROME, Enum.Material.Metal, "Ball")
	-- wicker basket on the front and a rack over the back wheel
	local wicker = Color3.fromRGB(180, 135, 80)
	kit.block("Basket", Vector3.new(1.1, 0.75, 0.8), CFrame.new(HEAD + Vector3.new(0, 0.55, -0.6)), wicker, Enum.Material.Wood)
	kit.block("BasketRim", Vector3.new(1.18, 0.08, 0.88), CFrame.new(HEAD + Vector3.new(0, 0.94, -0.6)), wicker:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Wood)
	kit.block("Rack", Vector3.new(0.7, 0.08, 1.2), CFrame.new(BACK + Vector3.new(0, WHEEL / 2 + 0.2, -0.1)), BLACK, Enum.Material.Metal)
	kit.tube("RackStay", BACK + Vector3.new(0.3, 0, 0), BACK + Vector3.new(0.3, WHEEL / 2 + 0.18, 0.3), 0.06, BLACK)
	kit.tube("RackStay", BACK + Vector3.new(-0.3, 0, 0), BACK + Vector3.new(-0.3, WHEEL / 2 + 0.18, 0.3), 0.06, BLACK)
	local plate = kit.block("HirePlate", Vector3.new(0.8, 0.45, 0.04), CFrame.new(BACK + Vector3.new(0, WHEEL / 2 + 0.05, 0.62)), Color3.fromRGB(250, 250, 245))
	local label = Build.label(plate, Enum.NormalId.Back, "HIRE", Color3.fromRGB(30, 30, 35))
	label.Font = Enum.Font.GothamBlack
	-- mudguards (thin arcs made of a few short plates)
	for _, centre in { FRONT, BACK } do
		for i = -2, 2 do
			local a = math.rad(90 + i * 22 + (if centre == FRONT then -10 else 10))
			local r = WHEEL / 2 + 0.12
			local pos = centre + Vector3.new(0, math.sin(a) * r, math.cos(a) * r)
			kit.block("Mudguard", Vector3.new(0.3, 0.05, 0.5), CFrame.new(pos) * CFrame.Angles(a - math.pi / 2, 0, 0), colour)
		end
	end
	-- wheels and the cranks: these turn
	local spinners: { BasePart } = {}
	for _, centre in { FRONT, BACK } do
		local tyre = kit.block("Wheel", Vector3.new(0.2, WHEEL, WHEEL), CFrame.new(centre), BLACK, Enum.Material.Rubber, "Cylinder")
		tyre:SetAttribute("Centre", centre)
		table.insert(spinners, tyre)
		local rim = kit.block("Rim", Vector3.new(0.22, WHEEL - 0.25, WHEEL - 0.25), CFrame.new(centre), CHROME, Enum.Material.Metal, "Cylinder")
		rim.Transparency = 0.15
		rim:SetAttribute("Centre", centre)
		table.insert(spinners, rim)
		local hub = kit.block("Hub", Vector3.new(0.3, 0.3, 0.3), CFrame.new(centre), CHROME, Enum.Material.Metal, "Cylinder")
		local _ = hub
		for k = 0, 3 do
			local spoke = kit.block("Spoke", Vector3.new(0.24, WHEEL - 0.4, 0.05), CFrame.new(centre) * CFrame.Angles(k * math.pi / 4, 0, 0), Color3.fromRGB(120, 125, 130), Enum.Material.Metal)
			spoke:SetAttribute("Centre", centre)
			table.insert(spinners, spoke)
		end
	end
	local cranks: { BasePart } = {}
	local ring = kit.block("ChainRing", Vector3.new(0.08, 0.7, 0.7), CFrame.new(CRANK + Vector3.new(0.22, 0, 0)), CHROME, Enum.Material.Metal, "Cylinder")
	ring:SetAttribute("Centre", CRANK)
	table.insert(cranks, ring)
	kit.tube("Chain", CRANK + Vector3.new(0.22, 0.3, 0), BACK + Vector3.new(0.22, 0.15, 0), 0.05, Color3.fromRGB(60, 60, 65))
	kit.tube("Chain", CRANK + Vector3.new(0.22, -0.3, 0), BACK + Vector3.new(0.22, -0.15, 0), 0.05, Color3.fromRGB(60, 60, 65))
	for _, side in { -1, 1 } do
		local arm = kit.block("Crank", Vector3.new(0.08, 0.75, 0.12), CFrame.new(CRANK + Vector3.new(side * 0.3, side * 0.3, 0)), CHROME, Enum.Material.Metal)
		arm:SetAttribute("Centre", CRANK)
		table.insert(cranks, arm)
		local pedal = kit.block("Pedal", Vector3.new(0.4, 0.08, 0.25), CFrame.new(CRANK + Vector3.new(side * 0.48, side * 0.62, 0)), BLACK, Enum.Material.Rubber)
		pedal:SetAttribute("Centre", CRANK)
		table.insert(cranks, pedal)
	end
	return model, root, spinners, cranks
end

-- Joints posed for riding (R15): lean in and reach for the bars.
local POSE = {
	{ part = "UpperTorso", joint = "Waist", angles = CFrame.Angles(math.rad(-12), 0, 0) },
	{ part = "RightUpperArm", joint = "RightShoulder", angles = CFrame.Angles(math.rad(50), 0, math.rad(8)) },
	{ part = "LeftUpperArm", joint = "LeftShoulder", angles = CFrame.Angles(math.rad(50), 0, math.rad(-8)) },
	{ part = "RightLowerArm", joint = "RightElbow", angles = CFrame.Angles(math.rad(15), 0, 0) },
	{ part = "LeftLowerArm", joint = "LeftElbow", angles = CFrame.Angles(math.rad(15), 0, 0) },
}

type Ride = {
	bike: Model,
	speed: number,
	joints: { [Motor6D]: CFrame },
	conns: { RBXScriptConnection },
}
local riding: { [any]: Ride } = {}

function Bikes.isRiding(player: Player): boolean
	return riding[player] ~= nil
end

function Bikes.hopOff(player: Player | Model)
	local ride = riding[player]
	if not ride then
		return
	end
	riding[player] = nil
	for _, c in ride.conns do
		c:Disconnect()
	end
	for j, c0 in ride.joints do
		if j.Parent then
			j.C0 = c0
		end
	end
	local character = ride.bike.Parent
	ride.bike:Destroy()
	if character and character:IsA("Model") then
		CollectionService:RemoveTag(character, "BikeRider")
		character:SetAttribute("Riding", nil)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = ride.speed
		end
	end
end

-- Puts this player on a bike. Returns false if they can't ride just now.
function Bikes.mount(player: Player): boolean
	return Bikes.mountCharacter(player, player.Character)
end

-- (`key` is the player, or the character itself for a test dummy)
function Bikes.mountCharacter(player: Player | Model, character: Model?): boolean
	if riding[player] then
		return false
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 or humanoid.Sit or not root or not root:IsA("BasePart") then
		return false
	end
	-- how far the root is above the ground when standing
	local ground = if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight + root.Size.Y / 2 else root.Size.Y / 2 + 2
	local colour = COLOURS[math.random(1, #COLOURS)]
	-- saddle under the hips: the bike's origin is `ground` below, a little forward
	local at = root.CFrame * CFrame.new(0, -ground, -SEAT.Z)
	local bike, bikeRoot, spinners, cranks = makeBike(at, colour)
	for _, p in bike:GetDescendants() do
		if p:IsA("BasePart") and p ~= bikeRoot then
			local isSpinner = table.find(spinners, p) ~= nil or table.find(cranks, p) ~= nil
			if isSpinner then
				-- a Motor6D about the axle, so screens can spin it
				local centre = p:GetAttribute("Centre") :: Vector3
				local m = Instance.new("Motor6D")
				m.Name = if table.find(cranks, p) then "CrankMotor" else "WheelMotor"
				m.Part0 = bikeRoot
				m.Part1 = p
				m.C0 = CFrame.new(centre)
				m.C1 = p.CFrame:ToObjectSpace(at * CFrame.new(centre))
				m.Parent = p
			else
				local w = Instance.new("WeldConstraint")
				w.Part0 = bikeRoot
				w.Part1 = p
				w.Parent = p
			end
			p.Anchored = false
		end
	end
	bikeRoot.Anchored = false
	local weld = Instance.new("Weld")
	weld.Name = "BikeWeld"
	weld.Part0 = root
	weld.Part1 = bikeRoot
	weld.C0 = CFrame.new(0, -ground, -SEAT.Z)
	weld.Parent = bikeRoot
	bike.Parent = character

	local ride: Ride = { bike = bike, speed = humanoid.WalkSpeed, joints = {}, conns = {} }
	for _, pose in POSE do
		local p = character:FindFirstChild(pose.part)
		local j = p and p:FindFirstChild(pose.joint)
		if j and j:IsA("Motor6D") then
			ride.joints[j] = j.C0
			j.C0 = j.C0 * pose.angles
		end
	end
	humanoid.WalkSpeed = Config.Bikes.RideSpeed
	character:SetAttribute("Riding", true)
	CollectionService:AddTag(character, "BikeRider")
	riding[player] = ride
	table.insert(
		ride.conns,
		humanoid.Died:Connect(function()
			Bikes.hopOff(player)
		end)
	)
	table.insert(
		ride.conns,
		humanoid.Seated:Connect(function(active)
			if active then
				Bikes.hopOff(player)
			end
		end)
	)
	table.insert(
		ride.conns,
		character.AncestryChanged:Connect(function()
			if not character:IsDescendantOf(workspace) then
				Bikes.hopOff(player)
			end
		end)
	)
	return true
end

-- The hire stand: a hut with a counter, a sign and a rack of bikes.
local function buildStand(parent: Instance): ProximityPrompt
	local folder = Instance.new("Folder")
	folder.Name = "BikeHire"
	folder.Parent = parent
	local at = Bikes.STAND
	local function part(props: { [string]: any }): BasePart
		local p = Build.part(folder, props :: any)
		return p
	end
	-- the hut: painted boards, a striped awning and a serving counter
	local hutX = 8
	local hut = part({ Name = "HireHut", Size = Vector3.new(5, 7, 4.5), CFrame = at * CFrame.new(hutX, 3.5, -1), Color = Color3.fromRGB(40, 150, 150), Material = Enum.Material.WoodPlanks })
	Build.texture(hut, "planks", 4, 4)
	part({ Name = "HireRoof", Size = Vector3.new(5.6, 0.4, 5.2), CFrame = at * CFrame.new(hutX, 7.2, -1), Color = Color3.fromRGB(245, 245, 240), Material = Enum.Material.Wood })
	part({ Name = "HireCounter", Size = Vector3.new(4, 0.25, 1), CFrame = at * CFrame.new(hutX, 3.4, 1.7), Color = Color3.fromRGB(190, 140, 90), Material = Enum.Material.Wood })
	part({ Name = "HireHatch", Size = Vector3.new(3.6, 2.4, 0.1), CFrame = at * CFrame.new(hutX, 4.8, 1.24), Color = Color3.fromRGB(30, 35, 40), Material = Enum.Material.SmoothPlastic })
	for i = 0, 5 do
		part({
			Name = "HireAwning",
			Size = Vector3.new(5.4 / 6, 0.1, 1.6),
			CFrame = at * CFrame.new(hutX - 2.7 + 5.4 / 12 + i * 5.4 / 6, 6.4, 2) * CFrame.Angles(math.rad(-20), 0, 0),
			Color = if i % 2 == 0 then Color3.fromRGB(230, 70, 60) else Color3.fromRGB(250, 250, 245),
			Material = Enum.Material.Fabric,
		})
	end
	-- price board on the hut
	local board = part({ Name = "HireSign", Size = Vector3.new(4.6, 1.2, 0.2), CFrame = at * CFrame.new(hutX, 8.1, 1.1) * CFrame.Angles(0, math.pi, 0), Color = Color3.fromRGB(250, 245, 230) })
	local title = Build.label(board, Enum.NormalId.Front, "BIKE HIRE", Color3.fromRGB(30, 110, 110))
	title.Font = Enum.Font.GothamBlack
	local post = part({ Name = "HirePriceSign", Size = Vector3.new(2.6, 1.6, 0.15), CFrame = at * CFrame.new(hutX - 3.6, 2.2, 1.4) * CFrame.Angles(math.rad(-10), math.pi, 0), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Slate })
	local chalk = Build.label(post, Enum.NormalId.Front, "Ride anywhere!\nHop off any time", Color3.fromRGB(245, 245, 235))
	chalk.Font = Enum.Font.PermanentMarker
	-- rack: a low steel rail with hoops, bikes parked with front wheels in it
	part({ Name = "RackRail", Size = Vector3.new(11, 0.15, 0.15), CFrame = at * CFrame.new(-1, 0.4, -2.4), Color = CHROME, Material = Enum.Material.Metal })
	for i = 0, 4 do
		local x = -5.5 + i * 2.2
		part({ Name = "RackHoop", Size = Vector3.new(0.12, 1.4, 0.12), CFrame = at * CFrame.new(x, 0.7, -2.4), Color = CHROME, Material = Enum.Material.Metal })
		if i < 4 then
			local model = makeBike(at * CFrame.new(x + 1.1, 0, -0.65) * CFrame.Angles(0, math.rad(if i % 2 == 0 then 3 else -3), 0), COLOURS[i + 1])
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") then
					p.Anchored = true
				end
			end
			model.Name = "ParkedBike"
			model.Parent = folder
		end
	end
	-- the prompt lives on the counter
	local counter = folder:FindFirstChild("HireCounter") :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RentBike"
	prompt.ActionText = "Rent a bike"
	prompt.ObjectText = "Bike Hire"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("PromptKind", "bike")
	prompt.Parent = counter
	CollectionService:AddTag(prompt, "BikeHirePrompt")
	return prompt
end

export type Hooks = {
	-- takes the price if the player can afford it; returns the price paid, or nil
	pay: (player: Player) -> number?,
	notify: (player: Player, kind: string, text: string) -> (),
}

function Bikes.start(parent: Instance, remote: RemoteEvent, hooks: Hooks)
	local prompt = buildStand(parent)
	prompt.Triggered:Connect(function(player)
		if riding[player] then
			hooks.notify(player, "info", "You're already on a bike!")
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 or humanoid.Sit then
			return
		end
		local paid = hooks.pay(player)
		if not paid then
			hooks.notify(player, "warn", "Not enough cash to hire a bike yet.")
			return
		end
		if Bikes.mount(player) then
			hooks.notify(player, "buy", "Enjoy the ride! Tap Hop off when you're done.")
		end
	end)
	remote.OnServerEvent:Connect(function(player, what)
		if what == "off" then
			Bikes.hopOff(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		Bikes.hopOff(player)
	end)
end

return Bikes
