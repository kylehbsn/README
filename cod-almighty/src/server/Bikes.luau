--!strict
-- Hire on the promenade. A little stand with a hire hut, a rack of seaside
-- bikes, a tandem, a mobility scooter and a swan pedalo. Hiring costs a few
-- seconds of your earnings (Economy.bikePrice); you then ride anywhere until
-- you tap "Hop off", sit down, get on a ride or reset.
--   bike     quick, anywhere on land
--   tandem   a friend can hop on the back; with two pedalling it's faster
--   scooter  a comfy mobility scooter (a gentle cruise)
--   pedalo   out on the sea, between the beach and the buoys
--
-- The vehicle is welded under the character (no physics vehicle to tip
-- over), and every player's screen poses the rider and turns the wheels
-- (see client/Bikes). Out on the sea, pedalo riders float on an invisible
-- deck that only they touch (collision group "Pedalo").

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RideRig = require(ReplicatedStorage.Shared.RideRig)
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

-- Bike geometry, in the bike's own space: ground at y = 0, front is -Z
-- (shared with RideRig, which knows where the rider's hands and feet go).
local WHEEL = RideRig.BIKE.wheel
local FRONT = RideRig.BIKE.front
local BACK = RideRig.BIKE.back
local CRANK = RideRig.BIKE.crank
local SEAT = RideRig.BIKE.seat
local HEAD = RideRig.BIKE.head
local BAR = RideRig.BIKE.bar

type Kit = {
	tube: (name: string, a: Vector3, b: Vector3, width: number, colour: Color3, material: Enum.Material?) -> BasePart,
	block: (name: string, size: Vector3, cf: CFrame, colour: Color3, material: Enum.Material?, shape: string?) -> BasePart,
}

-- A new vehicle model with a kit of part makers (positions in the vehicle's
-- own space, placed relative to `at`) and its root: an invisible part at the
-- origin that everything else is welded to.
local function newKit(at: CFrame): (Model, Kit, BasePart)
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
	local root = kit.block("BikeRoot", Vector3.new(0.2, 0.2, 0.2), CFrame.identity, Color3.new(1, 1, 1))
	root.Transparency = 1
	model.PrimaryPart = root
	return model, kit, root
end

-- Builds one bike. Returns the model, its root (an invisible part at the
-- bike's origin) and the spinning bits (wheels and cranks), each still
-- unattached so the caller can anchor or weld them.
local function makeBike(at: CFrame, colour: Color3): (Model, BasePart, { BasePart }, { BasePart })
	local model, kit, root = newKit(at)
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
		kit.tube("Bars", BAR, BAR + Vector3.new(side * 0.75, 0.05, 0.15), 0.1, CHROME)
		kit.tube("Grip", BAR + Vector3.new(side * 0.75, 0.05, 0.15), BAR + Vector3.new(side * 0.95, 0.05, 0.35), 0.14, BLACK, Enum.Material.Rubber)
	end
	kit.block("Bell", Vector3.new(0.2, 0.2, 0.2), CFrame.new(BAR + Vector3.new(0.35, 0.12, 0.12)), CHROME, Enum.Material.Metal, "Ball")
	-- wicker basket on the front and a rack over the back wheel
	local wicker = Color3.fromRGB(180, 135, 80)
	kit.block("Basket", Vector3.new(1.1, 0.75, 0.8), CFrame.new(HEAD + Vector3.new(0, 0.5, -0.8)), wicker, Enum.Material.Wood)
	kit.block("BasketRim", Vector3.new(1.18, 0.08, 0.88), CFrame.new(HEAD + Vector3.new(0, 0.89, -0.8)), wicker:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Wood)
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

-- A turning wheel: tyre, rim and spokes around `centre`, axle along X.
local function wheel(kit: Kit, centre: Vector3, size: number, width: number, hubColour: Color3, spinners: { BasePart })
	local tyre = kit.block("Wheel", Vector3.new(width, size, size), CFrame.new(centre), BLACK, Enum.Material.Rubber, "Cylinder")
	tyre:SetAttribute("Centre", centre)
	table.insert(spinners, tyre)
	local rim = kit.block("Rim", Vector3.new(width + 0.02, size * 0.62, size * 0.62), CFrame.new(centre), hubColour, Enum.Material.Metal, "Cylinder")
	rim:SetAttribute("Centre", centre)
	table.insert(spinners, rim)
	for k = 0, 2 do
		local spoke = kit.block("Spoke", Vector3.new(width + 0.04, size * 0.55, 0.06), CFrame.new(centre) * CFrame.Angles(k * math.pi / 3, 0, 0), CHROME, Enum.Material.Metal)
		spoke:SetAttribute("Centre", centre)
		table.insert(spinners, spoke)
	end
end

-- Pedals and a chain ring turning about `centre`.
local function cranks(kit: Kit, centre: Vector3, list: { BasePart })
	local ring = kit.block("ChainRing", Vector3.new(0.08, 0.7, 0.7), CFrame.new(centre + Vector3.new(0.22, 0, 0)), CHROME, Enum.Material.Metal, "Cylinder")
	ring:SetAttribute("Centre", centre)
	table.insert(list, ring)
	for _, side in { -1, 1 } do
		local arm = kit.block("Crank", Vector3.new(0.08, 0.75, 0.12), CFrame.new(centre + Vector3.new(side * 0.3, side * 0.3, 0)), CHROME, Enum.Material.Metal)
		arm:SetAttribute("Centre", centre)
		table.insert(list, arm)
		local pedal = kit.block("Pedal", Vector3.new(0.4, 0.08, 0.25), CFrame.new(centre + Vector3.new(side * 0.48, side * 0.62, 0)), BLACK, Enum.Material.Rubber)
		pedal:SetAttribute("Centre", centre)
		table.insert(list, pedal)
	end
end

local LEATHER = Color3.fromRGB(70, 45, 30)
local WICKER = Color3.fromRGB(180, 135, 80)

-- A tandem: the hirer pedals at the front; a friend can hop on the back
-- (the back saddle is a Seat). Front is -Z.
local T_FRONT = RideRig.TANDEM.front
local T_BACK = RideRig.TANDEM.back
local T_SEAT = RideRig.TANDEM.seat
local T_SEAT2 = RideRig.TANDEM.seat2
local T_CRANK = RideRig.TANDEM.crank
local T_CRANK2 = RideRig.TANDEM.crank2
local T_HEAD = RideRig.TANDEM.head
local T_BAR = RideRig.TANDEM.bar
local function makeTandem(at: CFrame, colour: Color3): (Model, BasePart, { BasePart }, { BasePart })
	local model, kit, root = newKit(at)
	model:SetAttribute("Kind", "tandem")
	local up = Vector3.new(0, 1, 0)
	kit.tube("Frame", T_HEAD, T_CRANK + Vector3.new(0, 0.1, -0.1), 0.24, colour)
	kit.tube("Frame", T_HEAD - up * 0.35, T_SEAT - up * 0.35, 0.2, colour)
	kit.tube("Frame", T_SEAT - up * 0.35, T_SEAT2 - up * 0.35, 0.2, colour)
	kit.tube("Frame", T_CRANK, T_SEAT - up * 0.25, 0.24, colour)
	kit.tube("Frame", T_CRANK, T_CRANK2, 0.2, colour)
	kit.tube("Frame", T_CRANK2, T_SEAT2 - up * 0.25, 0.24, colour)
	kit.tube("Frame", T_CRANK2, T_BACK, 0.14, colour)
	kit.tube("Frame", T_SEAT2 - up * 0.35, T_BACK, 0.13, colour)
	kit.tube("HeadTube", T_HEAD + Vector3.new(0, -0.3, 0.05), T_HEAD + Vector3.new(0, 0.3, -0.05), 0.28, colour)
	for _, side in { -1, 1 } do
		kit.tube("Fork", T_HEAD + Vector3.new(side * 0.18, -0.2, 0), T_FRONT + Vector3.new(side * 0.18, 0, 0), 0.1, CHROME)
	end
	-- front saddle and bars
	kit.tube("SeatPost", T_SEAT - up * 0.3, T_SEAT, 0.1, CHROME)
	kit.block("Saddle", Vector3.new(0.6, 0.18, 0.95), CFrame.new(T_SEAT + Vector3.new(0, 0.1, 0.05)), LEATHER, Enum.Material.Leather)
	kit.tube("Stem", T_HEAD + up * 0.25, T_BAR, 0.12, CHROME)
	for _, side in { -1, 1 } do
		kit.tube("Bars", T_BAR, T_BAR + Vector3.new(side * 0.75, 0.05, 0.15), 0.1, CHROME)
		kit.tube("Grip", T_BAR + Vector3.new(side * 0.75, 0.05, 0.15), T_BAR + Vector3.new(side * 0.95, 0.05, 0.35), 0.14, BLACK, Enum.Material.Rubber)
	end
	kit.block("Bell", Vector3.new(0.2, 0.2, 0.2), CFrame.new(T_BAR + Vector3.new(0.35, 0.12, 0.12)), CHROME, Enum.Material.Metal, "Ball")
	-- the back rider's bars hang off the front seat post
	local stoker = RideRig.TANDEM.stoker
	kit.tube("StokerStem", T_SEAT + Vector3.new(0, -0.15, 0.25), stoker + Vector3.new(0, 0, 0.1), 0.1, CHROME)
	kit.tube("StokerBars", stoker + Vector3.new(-0.5, 0, 0.1), stoker + Vector3.new(0.5, 0, 0.1), 0.1, CHROME)
	for _, side in { -1, 1 } do
		kit.tube("Grip", stoker + Vector3.new(side * 0.4, 0, 0.1), stoker + Vector3.new(side * 0.55, 0, 0.1), 0.14, BLACK, Enum.Material.Rubber)
	end
	-- the back saddle is a real Seat (touching it does nothing; the prompt sits you down)
	kit.tube("SeatPost", T_SEAT2 - up * 0.3, T_SEAT2, 0.1, CHROME)
	local seat = Instance.new("Seat")
	seat.Name = "BackSeat"
	seat.Size = Vector3.new(0.6, 0.18, 0.95)
	seat.CFrame = at * CFrame.new(T_SEAT2 + Vector3.new(0, 0.1, 0.05))
	seat.Color = LEATHER
	seat.Material = Enum.Material.Leather
	seat.CanCollide = false
	seat.CanTouch = false
	seat.Massless = true
	seat.TopSurface = Enum.SurfaceType.Smooth
	seat.BottomSurface = Enum.SurfaceType.Smooth
	seat.Parent = model
	-- basket, rack and plate
	kit.block("Basket", Vector3.new(1.1, 0.75, 0.8), CFrame.new(T_HEAD + Vector3.new(0, 0.5, -0.8)), WICKER, Enum.Material.Wood)
	kit.block("BasketRim", Vector3.new(1.18, 0.08, 0.88), CFrame.new(T_HEAD + Vector3.new(0, 0.89, -0.8)), WICKER:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Wood)
	kit.block("Rack", Vector3.new(0.7, 0.08, 1.0), CFrame.new(T_BACK + Vector3.new(0, WHEEL / 2 + 0.2, 0.1)), BLACK, Enum.Material.Metal)
	local plate = kit.block("HirePlate", Vector3.new(0.8, 0.45, 0.04), CFrame.new(T_BACK + Vector3.new(0, WHEEL / 2 + 0.05, 0.62)), Color3.fromRGB(250, 250, 245))
	Build.label(plate, Enum.NormalId.Back, "HIRE", Color3.fromRGB(30, 30, 35)).Font = Enum.Font.GothamBlack
	local spinners: { BasePart } = {}
	wheel(kit, T_FRONT, WHEEL, 0.2, CHROME, spinners)
	wheel(kit, T_BACK, WHEEL, 0.2, CHROME, spinners)
	local turning: { BasePart } = {}
	cranks(kit, T_CRANK, turning)
	cranks(kit, T_CRANK2, turning)
	kit.tube("Chain", T_CRANK + Vector3.new(0.22, 0.3, 0), T_CRANK2 + Vector3.new(0.22, 0.3, 0), 0.05, Color3.fromRGB(60, 60, 65))
	kit.tube("Chain", T_CRANK2 + Vector3.new(0.22, 0.3, 0), T_BACK + Vector3.new(0.22, 0.15, 0), 0.05, Color3.fromRGB(60, 60, 65))
	return model, root, spinners, turning
end

-- A mobility scooter: four little wheels, a comfy seat with arms, a tiller
-- with a basket, and the tall orange flag. Front is -Z.
local S_SEAT = RideRig.SCOOTER.seat
local function makeScooter(at: CFrame, colour: Color3): (Model, BasePart, { BasePart }, { BasePart })
	local model, kit, root = newKit(at)
	model:SetAttribute("Kind", "scooter")
	local spinners: { BasePart } = {}
	for _, w in { Vector3.new(0.72, 0.5, -1.35), Vector3.new(-0.72, 0.5, -1.35), Vector3.new(0.8, 0.5, 1.35), Vector3.new(-0.8, 0.5, 1.35) } do
		wheel(kit, w, 1, 0.34, Color3.fromRGB(150, 155, 160), spinners)
	end
	local trim = Color3.fromRGB(40, 40, 45)
	kit.block("Deck", Vector3.new(1.3, 0.25, 3.3), CFrame.new(0, 0.72, 0), trim, Enum.Material.Rubber)
	kit.block("Shroud", Vector3.new(1.75, 0.75, 0.95), CFrame.new(0, 1.0, -1.45), colour, Enum.Material.SmoothPlastic)
	kit.block("ShroudNose", Vector3.new(1.75, 0.5, 0.5), CFrame.new(0, 1.12, -2.1) * CFrame.Angles(0, math.pi, 0), colour, Enum.Material.SmoothPlastic, "Wedge")
	kit.block("Bumper", Vector3.new(1.6, 0.22, 0.2), CFrame.new(0, 0.55, -2.4), trim, Enum.Material.Rubber)
	kit.block("Headlight", Vector3.new(0.4, 0.3, 0.1), CFrame.new(0, 1.25, -1.96), Color3.fromRGB(255, 250, 220), Enum.Material.Neon)
	kit.block("RearBody", Vector3.new(1.85, 0.85, 1.05), CFrame.new(0, 1.1, 1.4), colour, Enum.Material.SmoothPlastic)
	for _, side in { -1, 1 } do
		kit.block("Reflector", Vector3.new(0.3, 0.18, 0.06), CFrame.new(side * 0.6, 1.2, 1.94), Color3.fromRGB(220, 40, 30), Enum.Material.Neon)
	end
	-- the seat: a padded cushion and back on a post, with armrests
	kit.tube("SeatPost", Vector3.new(0, 0.8, S_SEAT.Z), Vector3.new(0, S_SEAT.Y - 0.2, S_SEAT.Z), 0.25, CHROME)
	local cushion = Color3.fromRGB(45, 50, 60)
	kit.block("Saddle", Vector3.new(1.4, 0.32, 1.15), CFrame.new(S_SEAT - Vector3.new(0, 0.12, 0)), cushion, Enum.Material.Leather)
	kit.block("Backrest", Vector3.new(1.35, 1.25, 0.28), CFrame.new(0, S_SEAT.Y + 0.6, S_SEAT.Z + 0.62) * CFrame.Angles(math.rad(-8), 0, 0), cushion, Enum.Material.Leather)
	for _, side in { -1, 1 } do
		kit.block("Armrest", Vector3.new(0.16, 0.14, 0.95), CFrame.new(side * 0.74, S_SEAT.Y + 0.38, S_SEAT.Z - 0.05), cushion, Enum.Material.Leather)
		kit.tube("ArmPost", Vector3.new(side * 0.74, S_SEAT.Y - 0.1, S_SEAT.Z + 0.35), Vector3.new(side * 0.74, S_SEAT.Y + 0.32, S_SEAT.Z + 0.35), 0.08, CHROME)
	end
	-- tiller, handlebar, dashboard, mirrors
	local top = RideRig.SCOOTER.tiller
	kit.tube("Tiller", Vector3.new(0, 1.2, -1.6), top, 0.22, colour)
	kit.tube("Handlebar", top + Vector3.new(-0.65, 0.05, 0.1), top + Vector3.new(0.65, 0.05, 0.1), 0.12, trim)
	for _, side in { -1, 1 } do
		kit.tube("Grip", top + Vector3.new(side * 0.5, 0.05, 0.1), top + Vector3.new(side * 0.68, 0.05, 0.1), 0.17, BLACK, Enum.Material.Rubber)
		kit.tube("MirrorArm", top + Vector3.new(side * 0.55, 0.05, 0.1), top + Vector3.new(side * 0.8, 0.45, 0), 0.05, trim)
		kit.block("Mirror", Vector3.new(0.3, 0.2, 0.06), CFrame.new(top + Vector3.new(side * 0.82, 0.52, 0)), CHROME, Enum.Material.Glass)
	end
	kit.block("Dashboard", Vector3.new(0.55, 0.22, 0.4), CFrame.new(top + Vector3.new(0, 0.12, -0.05)), trim, Enum.Material.SmoothPlastic)
	kit.block("BatteryLight", Vector3.new(0.3, 0.05, 0.12), CFrame.new(top + Vector3.new(0, 0.24, -0.05)), Color3.fromRGB(80, 255, 120), Enum.Material.Neon)
	kit.block("Basket", Vector3.new(1.0, 0.55, 0.6), CFrame.new(0, 2.15, -1.8), WICKER, Enum.Material.Wood)
	kit.block("BasketRim", Vector3.new(1.06, 0.07, 0.66), CFrame.new(0, 2.44, -1.8), WICKER:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.Wood)
	-- the tall flag, so everyone can see you coming
	kit.tube("FlagPole", Vector3.new(0.72, 1.5, 1.8), Vector3.new(0.72, 5, 1.8), 0.06, Color3.fromRGB(240, 240, 240))
	kit.block("Flag", Vector3.new(0.04, 0.55, 0.8), CFrame.new(0.72, 4.68, 2.22), Color3.fromRGB(255, 120, 30), Enum.Material.Fabric)
	local plate = kit.block("HirePlate", Vector3.new(0.7, 0.3, 0.04), CFrame.new(0, 0.95, 1.95), Color3.fromRGB(250, 250, 245))
	Build.label(plate, Enum.NormalId.Back, "HIRE", Color3.fromRGB(30, 30, 35)).Font = Enum.Font.GothamBlack
	return model, root, spinners, {}
end

-- A swan pedalo: two floats under a white swan, a bench seat and a paddle
-- wheel under the tail. Its origin is the waterline deck; front is -Z.
local P_SEAT = RideRig.PEDALO.seat
local P_CRANK = RideRig.PEDALO.crank
local P_PADDLE = Vector3.new(0, -0.05, 2.25)
local function makePedalo(at: CFrame, colour: Color3): (Model, BasePart, { BasePart }, { BasePart })
	local model, kit, root = newKit(at)
	model:SetAttribute("Kind", "pedalo")
	local white = Color3.fromRGB(248, 248, 245)
	local along = CFrame.Angles(0, math.pi / 2, 0) -- cylinders along Z
	for _, x in { -1.15, 1.15 } do
		kit.block("Float", Vector3.new(4.4, 0.9, 0.9), CFrame.new(x, -0.25, 0.1) * along, colour, Enum.Material.SmoothPlastic, "Cylinder")
		kit.block("FloatNose", Vector3.new(0.9, 0.9, 0.9), CFrame.new(x, -0.25, -2.1), colour, Enum.Material.SmoothPlastic, "Ball")
		kit.block("FloatStripe", Vector3.new(4.41, 0.18, 0.18), CFrame.new(x, -0.05, 0.1) * along * CFrame.new(0, 0, 0), white, Enum.Material.SmoothPlastic)
	end
	-- the swan's body: a tub with raised wings either side
	kit.block("Body", Vector3.new(2.6, 0.55, 3.6), CFrame.new(0, 0.32, 0.25), white, Enum.Material.SmoothPlastic)
	kit.block("Footwell", Vector3.new(1.8, 0.1, 1.2), CFrame.new(0, 0.62, -0.85), Color3.fromRGB(70, 140, 190), Enum.Material.Rubber)
	for _, side in { -1, 1 } do
		kit.block("Wing", Vector3.new(0.3, 0.95, 2.9), CFrame.new(side * 1.3, 0.95, 0.45) * CFrame.Angles(0, 0, math.rad(side * -8)), white, Enum.Material.SmoothPlastic)
		kit.block("WingTip", Vector3.new(0.3, 0.6, 0.9), CFrame.new(side * 1.3, 1.25, 2.1) * CFrame.Angles(math.rad(-25), 0, math.rad(side * -8)), white, Enum.Material.SmoothPlastic)
		for k = 0, 2 do
			kit.block("Feather", Vector3.new(0.05, 0.12, 0.7), CFrame.new(side * 1.47, 1.1 - k * 0.22, 0.6 + k * 0.4) * CFrame.Angles(math.rad(-12), 0, math.rad(side * -8)), Color3.fromRGB(225, 228, 232))
		end
	end
	kit.block("Tail", Vector3.new(1.8, 0.9, 0.8), CFrame.new(0, 0.95, 2.35), white, Enum.Material.SmoothPlastic, "Wedge")
	-- neck and head, curving up from the front
	local neck = { Vector3.new(0, 0.6, -1.65), Vector3.new(0, 1.35, -2.2), Vector3.new(0, 2.2, -2.4), Vector3.new(0, 2.95, -2.2) }
	for i = 1, #neck - 1 do
		kit.tube("Neck", neck[i], neck[i + 1], 0.55 - i * 0.05, white, Enum.Material.SmoothPlastic)
		kit.block("NeckJoint", Vector3.new(0.55 - i * 0.05, 0.55 - i * 0.05, 0.55 - i * 0.05), CFrame.new(neck[i + 1]), white, Enum.Material.SmoothPlastic, "Ball")
	end
	local head = Vector3.new(0, 3.15, -2.35)
	kit.block("Head", Vector3.new(0.62, 0.55, 0.75), CFrame.new(head), white, Enum.Material.SmoothPlastic, "Ball")
	kit.block("BeakBase", Vector3.new(0.3, 0.25, 0.2), CFrame.new(head + Vector3.new(0, -0.05, -0.38)), Color3.fromRGB(30, 30, 30))
	kit.block("Beak", Vector3.new(0.26, 0.2, 0.5), CFrame.new(head + Vector3.new(0, -0.08, -0.7)) * CFrame.Angles(math.rad(10), math.pi, 0), Color3.fromRGB(255, 140, 40), Enum.Material.SmoothPlastic, "Wedge")
	for _, side in { -1, 1 } do
		kit.block("Eye", Vector3.new(0.1, 0.1, 0.1), CFrame.new(head + Vector3.new(side * 0.27, 0.08, -0.15)), Color3.fromRGB(20, 20, 20), Enum.Material.SmoothPlastic, "Ball")
	end
	-- bench seat and backrest
	kit.block("Saddle", Vector3.new(2.1, 0.25, 0.85), CFrame.new(P_SEAT - Vector3.new(0, 0.12, 0)), Color3.fromRGB(60, 120, 200), Enum.Material.Leather)
	kit.block("Backrest", Vector3.new(2.1, 0.9, 0.2), CFrame.new(0, P_SEAT.Y + 0.4, P_SEAT.Z + 0.5) * CFrame.Angles(math.rad(-15), 0, 0), Color3.fromRGB(60, 120, 200), Enum.Material.Leather)
	-- a steering lever beside the seat
	local knob = RideRig.PEDALO.lever
	kit.tube("Lever", Vector3.new(knob.X, 0.7, -0.1), knob - Vector3.new(0, 0.03, -0.01), 0.08, CHROME)
	kit.block("LeverKnob", Vector3.new(0.18, 0.18, 0.18), CFrame.new(knob), Color3.fromRGB(220, 50, 40), Enum.Material.SmoothPlastic, "Ball")
	local plate = kit.block("HirePlate", Vector3.new(0.9, 0.35, 0.04), CFrame.new(0, 0.55, 2.08), Color3.fromRGB(250, 250, 245))
	Build.label(plate, Enum.NormalId.Back, "PEDALO 7", Color3.fromRGB(30, 30, 35)).Font = Enum.Font.GothamBlack
	-- pedals in the footwell and the paddle wheel under the tail: these turn
	local turning: { BasePart } = {}
	for _, side in { -1, 1 } do
		local arm = kit.block("Crank", Vector3.new(0.08, 0.6, 0.12), CFrame.new(P_CRANK + Vector3.new(side * 0.3, side * 0.25, 0)), CHROME, Enum.Material.Metal)
		arm:SetAttribute("Centre", P_CRANK)
		table.insert(turning, arm)
		local pedal = kit.block("Pedal", Vector3.new(0.4, 0.08, 0.25), CFrame.new(P_CRANK + Vector3.new(side * 0.45, side * 0.5, 0)), BLACK, Enum.Material.Rubber)
		pedal:SetAttribute("Centre", P_CRANK)
		table.insert(turning, pedal)
	end
	local spinners: { BasePart } = {}
	for k = 0, 3 do
		local blade = kit.block("Paddle", Vector3.new(1.2, 1.2, 0.08), CFrame.new(P_PADDLE) * CFrame.Angles(k * math.pi / 4, 0, 0), Color3.fromRGB(230, 70, 60), Enum.Material.SmoothPlastic)
		blade:SetAttribute("Centre", P_PADDLE)
		table.insert(spinners, blade)
	end
	return model, root, spinners, turning
end

type Maker = (at: CFrame, colour: Color3) -> (Model, BasePart, { BasePart }, { BasePart })
local KINDS: { [string]: { make: Maker } } = {
	bike = { make = makeBike },
	tandem = { make = makeTandem },
	scooter = { make = makeScooter },
	pedalo = { make = makePedalo },
}
Bikes.KINDS = { "bike", "tandem", "scooter", "pedalo" }

-- Builds `kind` at `at`, scaled by `f` about its origin. Returns the model,
-- its root, the wheels and the cranks. Each turning part keeps its axle
-- ("Centre", scaled) and what turns it ("Spin": "wheel" or "crank").
local function build(kind: string, at: CFrame, colour: Color3, f: number): (Model, BasePart, { BasePart }, { BasePart })
	local model, root, spinners, turning = KINDS[kind].make(at, colour)
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Scale", f)
	if math.abs(f - 1) > 1e-3 then
		model:ScaleTo(f)
	end
	for _, list in { spinners, turning } do
		for _, p in list do
			local centre = p:GetAttribute("Centre")
			if typeof(centre) == "Vector3" then
				p:SetAttribute("Centre", centre * f)
			end
			p:SetAttribute("Spin", if list == turning then "crank" else "wheel")
		end
	end
	return model, root, spinners, turning
end

-- A vehicle for a townsperson to ride: everything anchored and placed under
-- `character` (as it stands), each part remembering where it sits on the
-- vehicle ("Rest") so screens can move it along and turn the wheels. Sets
-- the character's "RideOffset" (root to vehicle) and "RideHeight" (root
-- above the ground). Returns nil if the body can't be measured.
function Bikes.npcVehicle(character: Model, kind: string, colour: Color3): Model?
	local body = RideRig.measure(character)
	local place = RideRig.KINDS[kind] and RideRig.KINDS[kind].rider
	if not body or not place then
		return nil
	end
	local f = RideRig.scale(body, kind)
	local rootIn = RideRig.rootIn(body, place, f)
	local at = body.root.CFrame * rootIn:Inverse()
	local model, root = build(kind, at, colour, f)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p:SetAttribute("Rest", root.CFrame:ToObjectSpace(p.CFrame))
		end
	end
	local seat = model:FindFirstChild("BackSeat")
	if seat and seat:IsA("Seat") then
		seat.Disabled = true
	end
	character:SetAttribute("RideOffset", rootIn:Inverse())
	character:SetAttribute("RideHeight", rootIn.Y)
	model.Parent = character
	return model
end

-- The sea for pedalos: where you launch (beside the jetty, facing out to
-- sea) and where you come back to on the sand.
local WATER_DECK = -2.3 -- a little above the water, so the floats sit in it
local LAUNCH = CFrame.new(-258.5, WATER_DECK, 76) * CFrame.Angles(0, math.pi, 0)
local LANDING = Vector3.new(-264, -2, 52) -- on the sand between two beach huts
local SEA_X = 320
local SEA_NEAR, SEA_FAR = 67.5, 205

type Ride = {
	bike: Model,
	kind: string,
	speed: number,
	hip: number,
	jump: number,
	ground: number,
	group: string, -- the character's collision group before a pedalo
	conns: { RBXScriptConnection },
}
local riding: { [any]: Ride } = {}
local seatPassenger: (seat: Seat, bikeRoot: BasePart, character: Model) -> ()

function Bikes.isRiding(player: Player): boolean
	return riding[player] ~= nil
end

local function setGroup(character: Model, group: string)
	local vehicle = character:FindFirstChild("HireBike")
	for _, p in character:GetDescendants() do
		if p:IsA("BasePart") and (vehicle == nil or not p:IsDescendantOf(vehicle)) then
			p.CollisionGroup = group
		end
	end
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
	local character = ride.bike.Parent
	ride.bike:Destroy()
	if character and character:IsA("Model") then
		CollectionService:RemoveTag(character, "BikeRider")
		character:SetAttribute("Riding", nil)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = ride.speed
			humanoid.JumpPower = ride.jump
			if humanoid.RigType == Enum.HumanoidRigType.R15 then
				humanoid.HipHeight = ride.hip
			end
		end
		if ride.kind == "pedalo" then
			-- back to the beach by the jetty
			setGroup(character, ride.group)
			if humanoid and humanoid.Health > 0 and character:IsDescendantOf(workspace) then
				character:PivotTo(CFrame.new(LANDING + Vector3.new(0, ride.ground, 0)) * CFrame.Angles(0, math.pi, 0))
			end
		end
	end
end

-- Sits a tandem's back rider with their hips on the back saddle, facing
-- forward (rather than wherever Roblox's seat would put them).
seatPassenger = function(seat: Seat, bikeRoot: BasePart, character: Model)
	local body = RideRig.measure(character)
	local place = RideRig.KINDS.tandem.passenger
	local bike = seat.Parent
	if not body or not place or not bike then
		return
	end
	local f = (bike:GetAttribute("Scale") :: number?) or 1
	local rootIn = RideRig.rootIn(body, place, f)
	local function fix()
		local weld = seat:FindFirstChild("SeatWeld")
		if weld and weld:IsA("Weld") then
			weld.C0 = bikeRoot.CFrame:ToObjectSpace(seat.CFrame):Inverse() * rootIn
			weld.C1 = CFrame.identity
		end
	end
	fix()
	task.defer(fix)
end

-- Puts this player on a hire (a bike unless `kind` says). Returns false if
-- they can't ride just now.
function Bikes.mount(player: Player, kind: string?): boolean
	return Bikes.mountCharacter(player, player.Character, kind)
end

-- (`key` is the player, or the character itself for a test dummy)
function Bikes.mountCharacter(player: Player | Model, character: Model?, kind: string?): boolean
	local k = kind or "bike"
	local spec = KINDS[k]
	if riding[player] or not spec then
		return false
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 or humanoid.Sit or not root or not root:IsA("BasePart") then
		return false
	end
	local ride: Ride = {
		bike = nil :: any,
		kind = k,
		speed = humanoid.WalkSpeed,
		hip = humanoid.HipHeight,
		jump = humanoid.JumpPower,
		ground = 0,
		group = root.CollisionGroup,
		conns = {},
	}
	local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
	-- how far the root is above the ground when standing
	ride.ground = if r15 then humanoid.HipHeight + root.Size.Y / 2 else root.Size.Y / 2 + 2
	-- sized to the rider's legs, with the hips on the saddle: where the
	-- root sits on the vehicle, and so how high it rides
	local body = RideRig.measure(character)
	local place = RideRig.KINDS[k].rider
	local f = if body then RideRig.scale(body, k) else 1
	local rootIn = if body then RideRig.rootIn(body, place, f) else CFrame.new(place.seat + Vector3.new(0, 1.2, 0))
	if r15 then
		humanoid.HipHeight = rootIn.Y - root.Size.Y / 2
	end
	if k == "pedalo" then
		setGroup(character, "Pedalo")
		character:PivotTo(LAUNCH * rootIn * CFrame.new(0, 0.1, 0))
	end
	local colour = COLOURS[math.random(1, #COLOURS)]
	local at = root.CFrame * rootIn:Inverse()
	local bike, bikeRoot, spinners, turning = build(k, at, colour, f)
	for _, p in bike:GetDescendants() do
		if p:IsA("BasePart") and p ~= bikeRoot then
			local isSpinner = table.find(spinners, p) ~= nil or table.find(turning, p) ~= nil
			if isSpinner then
				-- a Motor6D about the axle, so screens can spin it
				local centre = p:GetAttribute("Centre") :: Vector3
				local m = Instance.new("Motor6D")
				m.Name = if table.find(turning, p) then "CrankMotor" else "WheelMotor"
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
	weld.C0 = rootIn:Inverse()
	weld.Parent = bikeRoot
	bike.Parent = character
	ride.bike = bike

	local kinds = Config.Bikes.Kinds
	humanoid.WalkSpeed = kinds[k].Speed
	if k == "scooter" or k == "pedalo" then
		humanoid.JumpPower = 0 -- no hopping about in a scooter or a boat
	end
	character:SetAttribute("Riding", k)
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
	-- a tandem: a friend can hop on the back (and you both go faster)
	local back = bike:FindFirstChild("BackSeat")
	if back and back:IsA("Seat") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "HopOnBack"
		prompt.ActionText = "Hop on the back"
		prompt.ObjectText = "Tandem"
		prompt.HoldDuration = 0.2
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("PromptKind", "tandem")
		prompt.Parent = back
		local passenger: Model? = nil
		table.insert(
			ride.conns,
			prompt.Triggered:Connect(function(who)
				local c = who.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				if (who :: any) == player or riding[who] or back.Occupant or not h or h.Health <= 0 or h.Sit then
					return
				end
				back:Sit(h)
			end)
		)
		table.insert(
			ride.conns,
			back:GetPropertyChangedSignal("Occupant"):Connect(function()
				local occupant = back.Occupant
				if passenger then
					CollectionService:RemoveTag(passenger, "BikeRider")
					passenger:SetAttribute("Riding", nil)
					passenger = nil
				end
				local sat = occupant and occupant.Parent
				if sat and sat:IsA("Model") then
					passenger = sat
					sat:SetAttribute("Riding", "passenger")
					CollectionService:AddTag(sat, "BikeRider")
					seatPassenger(back, bikeRoot, sat)
				end
				prompt.Enabled = occupant == nil
				humanoid.WalkSpeed = if occupant then kinds.tandem.DuoSpeed or kinds.tandem.Speed else kinds.tandem.Speed
			end)
		)
		table.insert(ride.conns, {
			Disconnect = function()
				if passenger then
					CollectionService:RemoveTag(passenger, "BikeRider")
					passenger:SetAttribute("Riding", nil)
				end
			end,
		} :: any)
	end
	return true
end

-- Off the back of a tandem (the passenger tapped Hop off).
local function leaveBackSeat(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if humanoid and seat and seat.Name == "BackSeat" then
		local w = seat:FindFirstChild("SeatWeld")
		if w then
			w:Destroy()
		end
		humanoid.Sit = false
	end
end

-- The sea for pedalos: an invisible floor on the water that only pedalo
-- riders touch, fenced in between the beach and a line of buoys.
local function buildSea(parent: Instance)
	if not PhysicsService:IsCollisionGroupRegistered("Pedalo") then
		PhysicsService:RegisterCollisionGroup("Pedalo")
	end
	if not PhysicsService:IsCollisionGroupRegistered("PedaloDeck") then
		PhysicsService:RegisterCollisionGroup("PedaloDeck")
	end
	PhysicsService:CollisionGroupSetCollidable("PedaloDeck", "Default", false)
	PhysicsService:CollisionGroupSetCollidable("PedaloDeck", "Pedalo", true)
	local folder = Instance.new("Folder")
	folder.Name = "PedaloSea"
	folder.Parent = parent
	local function invisible(name: string, size: Vector3, cf: CFrame)
		local p = Build.part(folder, { Name = name, Size = size, CFrame = cf, Transparency = 1, CastShadow = false })
		p.CollisionGroup = "PedaloDeck"
		p.CanTouch = false
	end
	local mid = (SEA_NEAR + SEA_FAR) / 2
	local depth = SEA_FAR - SEA_NEAR
	invisible("PedaloWater", Vector3.new(SEA_X * 2, 1, depth), CFrame.new(0, WATER_DECK - 0.5, mid))
	invisible("PedaloFence", Vector3.new(SEA_X * 2, 14, 1), CFrame.new(0, WATER_DECK + 6, SEA_NEAR - 0.5))
	invisible("PedaloFence", Vector3.new(SEA_X * 2, 14, 1), CFrame.new(0, WATER_DECK + 6, SEA_FAR + 0.5))
	invisible("PedaloFence", Vector3.new(1, 14, depth), CFrame.new(-SEA_X - 0.5, WATER_DECK + 6, mid))
	invisible("PedaloFence", Vector3.new(1, 14, depth), CFrame.new(SEA_X + 0.5, WATER_DECK + 6, mid))
	-- the buoys along the far edge, red and white
	for x = -SEA_X + 10, SEA_X - 10, 40 do
		local at = CFrame.new(x, -2.55, SEA_FAR)
		Build.part(folder, { Name = "Buoy", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = at, Color = if (x // 40) % 2 == 0 then Color3.fromRGB(230, 60, 50) else Color3.fromRGB(250, 250, 245), CanCollide = false })
		Build.part(folder, { Name = "BuoyTop", Size = Vector3.new(0.15, 1.2, 0.15), CFrame = at * CFrame.new(0, 1.2, 0), Color = Color3.fromRGB(40, 40, 40), Material = Enum.Material.Metal, CanCollide = false })
	end
	-- a wooden jetty from the beach out past the shallows
	local wood = Color3.fromRGB(125, 95, 70)
	local jx = LANDING.X
	local deck = Build.part(folder, { Name = "JettyDeck", Size = Vector3.new(3, 0.3, 36), CFrame = CFrame.new(jx, -1.15, 62), Color = wood, Material = Enum.Material.WoodPlanks })
	Build.texture(deck, "planks", 3, 3, { Enum.NormalId.Top })
	for z = 45, 79, 4 do
		for _, side in { -1, 1 } do
			Build.part(folder, { Name = "JettyPost", Shape = Enum.PartType.Cylinder, Size = Vector3.new(5, 0.4, 0.4), CFrame = CFrame.new(jx + side * 1.45, -3.2, z) * CFrame.Angles(0, 0, math.pi / 2), Color = wood:Lerp(Color3.new(0, 0, 0), 0.25), Material = Enum.Material.Wood })
		end
	end
	Build.part(folder, { Name = "JettyStep", Size = Vector3.new(3, 0.8, 1.4), CFrame = CFrame.new(jx, -1.7, 43.4), Color = wood, Material = Enum.Material.WoodPlanks })
	-- a mooring ring and a lifebuoy on a post at the end
	local post = Build.part(folder, { Name = "LifebuoyPost", Size = Vector3.new(0.3, 3, 0.3), CFrame = CFrame.new(jx - 1.2, 0.5, 79), Color = wood, Material = Enum.Material.Wood })
	local _ = post
	Build.part(folder, { Name = "Lifebuoy", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1.3, 1.3), CFrame = CFrame.new(jx - 1.2, 1.2, 78.8) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(255, 120, 40), CanCollide = false })
	-- the sign at the beach end, with its own hire prompt
	local sign = Build.part(folder, { Name = "PedaloSign", Size = Vector3.new(2.4, 1.1, 0.2), CFrame = CFrame.new(jx + 2.9, 0.8, 45), Color = Color3.fromRGB(250, 245, 230) })
	Build.label(sign, Enum.NormalId.Front, "PEDALOS", Color3.fromRGB(30, 110, 110)).Font = Enum.Font.GothamBlack
	Build.part(folder, { Name = "PedaloSignPost", Size = Vector3.new(0.25, 2.8, 0.25), CFrame = CFrame.new(jx + 2.9, -0.8, 45.2), Color = wood, Material = Enum.Material.Wood })
	return sign
end

local function hirePrompt(parent: BasePart, kind: string, distance: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Rent_" .. kind
	prompt.ActionText = "Rent a " .. Config.Bikes.Kinds[kind].Label
	prompt.ObjectText = "Seaside Hire"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("PromptKind", "bike")
	prompt:SetAttribute("Vehicle", kind)
	prompt.Parent = parent
	CollectionService:AddTag(prompt, "BikeHirePrompt")
	return prompt
end

-- A parked one to look at (anchored, no prompt of its own).
local function parked(folder: Instance, name: string, kind: string, at: CFrame, colour: Color3): Model
	local model = build(kind, at, colour, if kind == "bike" or kind == "tandem" then 0.85 else 1)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	local seat = model:FindFirstChild("BackSeat")
	if seat and seat:IsA("Seat") then
		seat.Disabled = true
	end
	model.Name = name
	model.Parent = folder
	return model
end

-- The hire stand: a hut with a counter, a sign, a rack of bikes, a tandem,
-- a scooter and a pedalo on its trailer. Returns the prompts.
local function buildStand(parent: Instance): { ProximityPrompt }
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
	local chalk = Build.label(post, Enum.NormalId.Front, "Bikes · Tandems\nScooters · Pedalos", Color3.fromRGB(245, 245, 235))
	chalk.Font = Enum.Font.PermanentMarker
	-- rack: a low steel rail with hoops, bikes parked with front wheels in it
	part({ Name = "RackRail", Size = Vector3.new(11, 0.15, 0.15), CFrame = at * CFrame.new(-1, 0.4, -2.4), Color = CHROME, Material = Enum.Material.Metal })
	for i = 0, 4 do
		local x = -5.5 + i * 2.2
		part({ Name = "RackHoop", Size = Vector3.new(0.12, 1.4, 0.12), CFrame = at * CFrame.new(x, 0.7, -2.4), Color = CHROME, Material = Enum.Material.Metal })
		if i < 4 then
			parked(folder, "ParkedBike", "bike", at * CFrame.new(x + 1.1, 0, -0.65) * CFrame.Angles(0, math.rad(if i % 2 == 0 then 3 else -3), 0), COLOURS[i + 1])
		end
	end
	-- a tandem along the front of the rack, the scooter by the hut, and a
	-- pedalo on its trailer at the far end
	local tandem = parked(folder, "ParkedTandem", "tandem", at * CFrame.new(-10.5, 0, 0.6) * CFrame.Angles(0, math.rad(90), 0), COLOURS[2])
	local scooter = parked(folder, "ParkedScooter", "scooter", at * CFrame.new(13.6, 0, 0.2) * CFrame.Angles(0, math.rad(200), 0), Color3.fromRGB(170, 30, 45))
	local trailerAt = at * CFrame.new(-18.5, 0, -0.4)
	local steel = Color3.fromRGB(90, 95, 100)
	part({ Name = "TrailerBed", Size = Vector3.new(3.2, 0.2, 5.4), CFrame = trailerAt * CFrame.new(0, 1.05, 0), Color = steel, Material = Enum.Material.DiamondPlate })
	part({ Name = "TrailerBar", Size = Vector3.new(0.2, 0.2, 2.2), CFrame = trailerAt * CFrame.new(0, 0.9, -3.6), Color = steel, Material = Enum.Material.Metal })
	part({ Name = "TrailerJockey", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 0.6, 0.25), CFrame = trailerAt * CFrame.new(0, 0.3, -4.5), Color = Color3.fromRGB(25, 25, 28), Material = Enum.Material.Rubber })
	part({ Name = "TrailerLeg", Size = Vector3.new(0.12, 0.6, 0.12), CFrame = trailerAt * CFrame.new(0, 0.6, -4.5), Color = steel, Material = Enum.Material.Metal })
	for _, side in { -1, 1 } do
		part({ Name = "TrailerWheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 1.4, 1.4), CFrame = trailerAt * CFrame.new(side * 1.75, 0.7, 0.4), Color = Color3.fromRGB(25, 25, 28), Material = Enum.Material.Rubber })
		part({ Name = "TrailerGuard", Size = Vector3.new(0.5, 0.1, 1.8), CFrame = trailerAt * CFrame.new(side * 1.75, 1.5, 0.4), Color = steel, Material = Enum.Material.Metal })
	end
	local pedalo = parked(folder, "ParkedPedalo", "pedalo", trailerAt * CFrame.new(0, 1.85, 0.2), COLOURS[1])
	-- prompts: one on each, and the counter for bikes
	local prompts: { ProximityPrompt } = {}
	local function anchorAt(name: string, model: Model, height: number): BasePart
		local cf = model:GetPivot()
		return part({ Name = name, Size = Vector3.new(1, 1, 1), CFrame = cf * CFrame.new(0, height, 0), Transparency = 1, CanCollide = false })
	end
	table.insert(prompts, hirePrompt(anchorAt("TandemPrompt", tandem, 2.5), "tandem", 7))
	table.insert(prompts, hirePrompt(anchorAt("ScooterPrompt", scooter, 2.5), "scooter", 7))
	table.insert(prompts, hirePrompt(anchorAt("PedaloPrompt", pedalo, 1.5), "pedalo", 7))
	local counter = folder:FindFirstChild("HireCounter") :: BasePart
	table.insert(prompts, hirePrompt(counter, "bike", 10))
	return prompts
end

export type Hooks = {
	-- takes the price if the player can afford it; returns the price paid, or nil
	pay: (player: Player, kind: string) -> number?,
	notify: (player: Player, kind: string, text: string) -> (),
}

function Bikes.start(parent: Instance, remote: RemoteEvent, hooks: Hooks)
	local prompts = buildStand(parent)
	local sign = buildSea(parent)
	table.insert(prompts, hirePrompt(sign, "pedalo", 8))
	for _, prompt in prompts do
		local kind = prompt:GetAttribute("Vehicle") :: string
		prompt.Triggered:Connect(function(player)
			if riding[player] then
				hooks.notify(player, "info", "Hop off first, then hire another.")
				return
			end
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 or humanoid.Sit then
				return
			end
			local label = Config.Bikes.Kinds[kind].Label
			local paid = hooks.pay(player, kind)
			if not paid then
				hooks.notify(player, "warn", "Not enough cash to hire a " .. label .. " yet.")
				return
			end
			if Bikes.mount(player, kind) then
				local tips = {
					bike = "Enjoy the ride! Tap Hop off when you're done.",
					tandem = "Tandem time! A friend can hop on the back to go faster.",
					scooter = "Off you pootle! Tap Hop off when you're done.",
					pedalo = "Pedal away! Stay inside the buoys. Hop off to come ashore.",
				}
				hooks.notify(player, "buy", tips[kind])
			end
		end)
	end
	remote.OnServerEvent:Connect(function(player, what)
		if what == "off" then
			if riding[player] then
				Bikes.hopOff(player)
			else
				leaveBackSeat(player)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		Bikes.hopOff(player)
	end)
end

return Bikes
