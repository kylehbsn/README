--!strict
-- Sunny-day dressing: lighting, sky, a real rippling sea, and beach clutter
-- (deckchairs, umbrellas, sandcastles, lifebuoys, distant cliffs).
-- All plain parts and built-in effects, so it stays cheap on phones
-- (Roblox scales the effects down on low graphics settings by itself).

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)
local Town = require(script.Parent.Town)

local Scenery = {}

local INK = Color3.fromRGB(30, 40, 60)
local STRIPES = {
	Color3.fromRGB(240, 80, 80),
	Color3.fromRGB(60, 150, 230),
	Color3.fromRGB(255, 200, 50),
	Color3.fromRGB(90, 190, 110),
}

local function effect<T>(className: string, props: { [string]: any }): T
	local e = Instance.new(className)
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = Lighting
	return e :: any
end

function Scenery.lighting()
	Lighting.ExposureCompensation = 0.1
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 0.7
	effect("Atmosphere", {
		Density = 0.28,
		Offset = 0.1,
		Color = Color3.fromRGB(200, 225, 255),
		Decay = Color3.fromRGB(120, 160, 210),
		Glare = 0.2,
		Haze = 1.2,
	})
	Lighting.ShadowSoftness = 0.2
	Lighting.GeographicLatitude = 52 -- a British seaside sun
	effect("BloomEffect", { Intensity = 0.45, Size = 24, Threshold = 1.5 })
	-- the far hills and town soften a touch, like on a hazy summer's day
	effect("DepthOfFieldEffect", { FarIntensity = 0.12, FocusDistance = 90, InFocusRadius = 160, NearIntensity = 0 })
	effect("SunRaysEffect", { Intensity = 0.04, Spread = 0.6 })
	effect("ColorCorrectionEffect", {
		Saturation = 0.15,
		Contrast = 0.06,
		Brightness = 0.02,
		TintColor = Color3.fromRGB(255, 250, 240),
	})
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.45
	clouds.Density = 0.6
	clouds.Color = Color3.fromRGB(255, 255, 255)
	clouds.Parent = workspace.Terrain
end

-- A proper sea with little waves, using Roblox terrain water.
function Scenery.sea(length: number, shoreZ: number)
	local terrain = workspace.Terrain
	terrain.WaterColor = Build.rgb(Config.Colours.Sea)
	terrain.WaterTransparency = 0.5
	terrain.WaterReflectance = 0.5
	terrain.WaterWaveSize = 0.22
	terrain.WaterWaveSpeed = 11
	local depth = 12
	local top = -2.6 -- just below the sand, so the beach meets the water
	local size = Vector3.new(length + 600, depth, 360)
	terrain:FillBlock(CFrame.new(0, top - depth / 2, shoreZ - 6 + size.Z / 2), size, Enum.Material.Water)
	-- sea bed so the water isn't bottomless-looking
	Build.part(workspace.Terrain, {
		Name = "SeaBed",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = CFrame.new(0, top - depth - 0.5, shoreZ - 6 + size.Z / 2),
		Color = Color3.fromRGB(200, 185, 130),
		Material = Enum.Material.Sand,
		CanCollide = false,
		CastShadow = false,
	})
end

local function deckchair(parent: Instance, at: CFrame, colour: Color3)
	local wood = Color3.fromRGB(190, 140, 90)
	Build.part(parent, { Name = "Seat", Size = Vector3.new(2.4, 0.2, 2.6), CFrame = at * CFrame.new(0, 0.9, 0) * CFrame.Angles(math.rad(-12), 0, 0), Color = colour })
	Build.part(parent, { Name = "Back", Size = Vector3.new(2.4, 2.6, 0.2), CFrame = at * CFrame.new(0, 1.9, 1.4) * CFrame.Angles(math.rad(-25), 0, 0), Color = colour })
	for side = -1, 1, 2 do
		Build.part(parent, { Name = "Leg", Size = Vector3.new(0.2, 2.6, 0.2), CFrame = at * CFrame.new(side * 1.25, 1.2, 0.6) * CFrame.Angles(math.rad(30), 0, 0), Color = wood })
	end
end

local function umbrella(parent: Instance, at: Vector3, i: number)
	Build.part(parent, { Name = "Pole", Size = Vector3.new(0.3, 6, 0.3), CFrame = CFrame.new(at + Vector3.new(0, 3, 0)), Color = Color3.new(1, 1, 1) })
	-- chunky parasol: stacked discs, bright on the bottom, white on top
	local colour = STRIPES[(i % #STRIPES) + 1]
	local white = Color3.new(1, 1, 1)
	local discs: { { width: number, height: number, y: number, colour: Color3 } } = {
		{ width = 7, height = 0.5, y = 6.0, colour = colour },
		{ width = 5, height = 0.5, y = 6.45, colour = white },
		{ width = 3, height = 0.5, y = 6.9, colour = colour },
		{ width = 1, height = 0.6, y = 7.3, colour = white },
	}
	for _, d in discs do
		Build.part(parent, {
			Name = "Canopy",
			shape = "Cylinder",
			Size = Vector3.new(d.height, d.width, d.width),
			CFrame = CFrame.new(at + Vector3.new(0, d.y, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = d.colour,
		})
	end
end

local function sandcastle(parent: Instance, at: Vector3)
	local sand = Color3.fromRGB(235, 205, 140)
	Build.part(parent, { Name = "Castle", Size = Vector3.new(3, 1.6, 3), CFrame = CFrame.new(at + Vector3.new(0, 0.8, 0)), Color = sand, Material = Enum.Material.Sand })
	for _, off in { Vector3.new(-1.2, 0, -1.2), Vector3.new(1.2, 0, -1.2), Vector3.new(-1.2, 0, 1.2), Vector3.new(1.2, 0, 1.2) } do
		Build.part(parent, { Name = "Tower", shape = "Cylinder", Size = Vector3.new(2.6, 1, 1), CFrame = CFrame.new(at + off + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = sand, Material = Enum.Material.Sand })
	end
	Build.part(parent, { Name = "FlagPole", Size = Vector3.new(0.1, 1.6, 0.1), CFrame = CFrame.new(at + Vector3.new(1.2, 3.3, -1.2)), Color = INK })
	Build.part(parent, { Name = "Flag", Size = Vector3.new(0.05, 0.5, 0.8), CFrame = CFrame.new(at + Vector3.new(1.2, 3.8, -0.8)), Color = Color3.fromRGB(240, 80, 80) })
end

local function lifebuoy(parent: Instance, at: Vector3)
	-- a ring of chunky blocks, red and white
	local n = 8
	for s = 0, n - 1 do
		local a = s / n * math.pi * 2
		Build.part(parent, {
			Name = "Buoy",
			Size = Vector3.new(0.9, 0.5, 0.5),
			CFrame = CFrame.new(at + Vector3.new(math.cos(a) * 1.1, math.sin(a) * 1.1, 0)) * CFrame.Angles(0, 0, a + math.pi / 2),
			Color = if s % 2 == 0 then Color3.fromRGB(235, 60, 60) else Color3.new(1, 1, 1),
			CanCollide = false,
		})
	end
end

local function headland(parent: Instance, x: number, z: number)
	-- distant green cliffs with rugged white chalk faces
	Town.cliff(parent, Vector3.new(x, 0, z), 170, Random.new(math.floor(x)))
end

-- Things that gently bob on the water (moved on each player's device by
-- client/Ambience, so it costs the server nothing).
local function bob(model: Instance, amount: number)
	CollectionService:AddTag(model, "Bob")
	model:SetAttribute("BobAmount", amount)
end

local function plain(parent: Instance, props: Build.PartProps): BasePart
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	return Build.part(parent, props)
end

local function boat(parent: Instance, at: CFrame, hull: Color3, sail: boolean)
	local m = Instance.new("Model")
	m.Name = "Boat"
	local base = plain(m, { Name = "Hull", Size = Vector3.new(4, 2, 12), CFrame = at * CFrame.new(0, 0.6, 0), Color = hull, Material = Enum.Material.WoodPlanks })
	plain(m, { Name = "Bow", shape = "Wedge", Size = Vector3.new(4, 2, 4), CFrame = at * CFrame.new(0, 0.6, -8) * CFrame.Angles(0, 0, math.pi), Color = hull, Material = Enum.Material.WoodPlanks })
	plain(m, { Name = "Stripe", Size = Vector3.new(4.1, 0.4, 12), CFrame = at * CFrame.new(0, 1.3, 0), Color = Color3.new(1, 1, 1) })
	if sail then
		plain(m, { Name = "Mast", Size = Vector3.new(0.3, 12, 0.3), CFrame = at * CFrame.new(0, 7, -1), Color = Color3.fromRGB(150, 110, 70) })
		plain(m, { Name = "Sail", shape = "Wedge", Size = Vector3.new(0.15, 10, 6), CFrame = at * CFrame.new(0, 7, 2.2), Color = Color3.fromRGB(250, 245, 230) })
	else
		plain(m, { Name = "Cabin", Size = Vector3.new(3, 2.6, 4), CFrame = at * CFrame.new(0, 2.9, 2), Color = Color3.new(1, 1, 1) })
		plain(m, { Name = "Window", Size = Vector3.new(3.1, 0.8, 1), CFrame = at * CFrame.new(0, 3.2, 0.4), Color = Color3.fromRGB(60, 110, 160), Material = Enum.Material.Glass })
		plain(m, { Name = "Funnel", shape = "Cylinder", Size = Vector3.new(1.6, 0.8, 0.8), CFrame = at * CFrame.new(0, 4.9, 3) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(230, 70, 60) })
	end
	m.PrimaryPart = base
	m.Parent = parent
	bob(m, 0.5)
end

local function buoy(parent: Instance, pos: Vector3, colour: Color3)
	local m = Instance.new("Model")
	m.Name = "Buoy"
	local body = plain(m, { Name = "Float", shape = "Ball", Size = Vector3.new(2.4, 2.4, 2.4), CFrame = CFrame.new(pos), Color = colour })
	plain(m, { Name = "Pole", Size = Vector3.new(0.3, 2.4, 0.3), CFrame = CFrame.new(pos + Vector3.new(0, 2, 0)), Color = Color3.fromRGB(40, 40, 45) })
	plain(m, { Name = "Light", shape = "Ball", Size = Vector3.new(0.6, 0.6, 0.6), CFrame = CFrame.new(pos + Vector3.new(0, 3.3, 0)), Color = Color3.fromRGB(255, 230, 120), Material = Enum.Material.Neon })
	m.PrimaryPart = body
	m.Parent = parent
	bob(m, 0.35)
end

-- Boats on the horizon, buoys and a strip of foam that washes in and out.
export type Clear = (x0: number, x1: number, part: string) -> boolean

function Scenery.seaLife(parent: Instance, length: number, clear: Clear)
	local folder = Instance.new("Folder")
	folder.Name = "SeaLife"
	folder.Parent = parent
	boat(folder, CFrame.new(-120, -2.6, 170) * CFrame.Angles(0, math.rad(70), 0), Color3.fromRGB(60, 120, 200), true)
	boat(folder, CFrame.new(60, -2.6, 230) * CFrame.Angles(0, math.rad(-100), 0), Color3.fromRGB(220, 70, 60), false)
	boat(folder, CFrame.new(190, -2.6, 150) * CFrame.Angles(0, math.rad(20), 0), Color3.fromRGB(250, 200, 60), true)
	local colours = { Color3.fromRGB(240, 70, 60), Color3.fromRGB(255, 200, 40) }
	local i = 0
	for x = -length / 2 + 40, length / 2 - 40, 80 do
		i += 1
		if clear(x - 2, x + 2, "platform") then
			buoy(folder, Vector3.new(x, -2.4, 96 + (i % 2) * 14), colours[(i % 2) + 1])
		end
	end
	-- foam along the water's edge, washed in and out on each device
	for x = -length / 2, length / 2 - 1, 63 do
		local foam = plain(folder, {
			Name = "Foam",
			Size = Vector3.new(63, 0.1, 1.6),
			CFrame = CFrame.new(x + 31.5, -2.45, 67.2),
			Color = Color3.new(1, 1, 1),
			Transparency = 0.3,
			CastShadow = false,
		})
		CollectionService:AddTag(foam, "Foam")
	end
end

local function lighthouse(parent: Instance, base: Vector3)
	local white = Color3.fromRGB(250, 250, 245)
	local red = Color3.fromRGB(220, 50, 50)
	for k = 0, 5 do
		local r = 7 - k * 0.35
		plain(parent, {
			Name = "Tower",
			shape = "Cylinder",
			Size = Vector3.new(4, r, r),
			CFrame = CFrame.new(base + Vector3.new(0, 2 + k * 4, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = if k % 2 == 0 then white else red,
		})
	end
	local top = base + Vector3.new(0, 24, 0)
	plain(parent, { Name = "Gallery", shape = "Cylinder", Size = Vector3.new(0.6, 7.5, 7.5), CFrame = CFrame.new(top) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(40, 40, 45) })
	local lamp = plain(parent, {
		Name = "Lamp",
		shape = "Cylinder",
		Size = Vector3.new(3, 4, 4),
		CFrame = CFrame.new(top + Vector3.new(0, 1.8, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(255, 240, 160),
		Material = Enum.Material.Neon,
	})
	plain(parent, { Name = "Dome", shape = "Ball", Size = Vector3.new(4.6, 3, 4.6), CFrame = CFrame.new(top + Vector3.new(0, 3.6, 0)), Color = red })
	-- the sweeping beam (spun on each device; brighter at night)
	local beam = plain(parent, {
		Name = "LighthouseBeam",
		Size = Vector3.new(1.5, 1.5, 70),
		CFrame = CFrame.new(top + Vector3.new(0, 1.8, 35)),
		Color = Color3.fromRGB(255, 245, 190),
		Material = Enum.Material.Neon,
		Transparency = 0.85,
		CastShadow = false,
	})
	beam:SetAttribute("Pivot", lamp.Position)
	CollectionService:AddTag(beam, "LighthouseBeam")
end

-- A long old pier out to sea past the end of the promenade (scenery only).
local function pier(parent: Instance, x: number)
	local wood = Color3.fromRGB(150, 110, 75)
	local deckY = 5
	local z0, z1 = 70, 230
	plain(parent, { Name = "PierDeck", Size = Vector3.new(14, 1, z1 - z0), CFrame = CFrame.new(x, deckY, (z0 + z1) / 2), Color = wood, Material = Enum.Material.WoodPlanks })
	for z = z0 + 4, z1 - 4, 16 do
		for side = -1, 1 do
			plain(parent, { Name = "PierLeg", Size = Vector3.new(1, 16, 1), CFrame = CFrame.new(x + side * 6, deckY - 8, z), Color = Color3.fromRGB(90, 70, 55), Material = Enum.Material.Wood })
		end
	end
	for side = -1, 1, 2 do
		plain(parent, { Name = "PierRail", Size = Vector3.new(0.4, 0.4, z1 - z0), CFrame = CFrame.new(x + side * 6.8, deckY + 3, (z0 + z1) / 2), Color = Color3.fromRGB(40, 150, 140), Material = Enum.Material.Metal })
		-- posts hold the rail up off the deck
		for z = z0 + 1, z1 - 1, 8 do
			plain(parent, { Name = "PierPost", Size = Vector3.new(0.4, 2.6, 0.4), CFrame = CFrame.new(x + side * 6.8, deckY + 1.6, z), Color = Color3.fromRGB(40, 150, 140), Material = Enum.Material.Metal })
		end
	end
	-- pavilion at the end, with a dome and flags
	local pz = z1 - 12
	plain(parent, { Name = "Pavilion", Size = Vector3.new(20, 10, 20), CFrame = CFrame.new(x, deckY + 5.5, pz), Color = Color3.fromRGB(250, 245, 230) })
	plain(parent, { Name = "PavilionBand", Size = Vector3.new(20.4, 1.2, 20.4), CFrame = CFrame.new(x, deckY + 9.5, pz), Color = Color3.fromRGB(40, 150, 140) })
	plain(parent, { Name = "PavilionDome", shape = "Ball", Size = Vector3.new(16, 12, 16), CFrame = CFrame.new(x, deckY + 11, pz), Color = Color3.fromRGB(40, 150, 140), Material = Enum.Material.Metal })
	plain(parent, { Name = "FlagPole", Size = Vector3.new(0.3, 6, 0.3), CFrame = CFrame.new(x, deckY + 19, pz), Color = Color3.new(1, 1, 1) })
	plain(parent, { Name = "Flag", Size = Vector3.new(0.1, 1.6, 2.6), CFrame = CFrame.new(x, deckY + 21, pz + 1.4), Color = Color3.fromRGB(240, 80, 80) })
end

-- Headland lighthouse and the far pier.
function Scenery.landmarks(parent: Instance, length: number)
	local folder = Instance.new("Folder")
	folder.Name = "Landmarks"
	folder.Parent = parent
	lighthouse(folder, Vector3.new(-length / 2 - 40, 39, 168))
	pier(folder, length / 2 + 40)
end

-- Little things that make the sand look lived in: shells, seaweed,
-- footprints and rock pools.
function Scenery.beachDetails(parent: Instance, length: number)
	local folder = Instance.new("Folder")
	folder.Name = "BeachDetails"
	folder.Parent = parent
	local r = Random.new(7)
	for _ = 1, 40 do
		local x = r:NextNumber(-length / 2 + 6, length / 2 - 6)
		local z = r:NextNumber(20, 62)
		Build.groundDecal(folder, "shell", CFrame.new(x, -1.97, z) * CFrame.Angles(0, r:NextNumber(0, 6.28), 0), 1.2, 1.2)
	end
	for _ = 1, 14 do
		local x = r:NextNumber(-length / 2 + 6, length / 2 - 6)
		Build.groundDecal(folder, "seaweed", CFrame.new(x, -1.97, r:NextNumber(60, 64)) * CFrame.Angles(0, r:NextNumber(0, 6.28), 0), 2.5, 2.5)
	end
	for _ = 1, 8 do
		local x = r:NextNumber(-length / 2 + 10, length / 2 - 10)
		Build.groundDecal(folder, "footprints", CFrame.new(x, -1.97, r:NextNumber(56, 62)) * CFrame.Angles(0, r:NextNumber(-0.6, 0.6), 0), 2, 4)
	end
	-- rock pools: a ring of rocks round a shallow pool with a starfish
	for _, x in { -200, -72, 72, 200 } do
		local centre = Vector3.new(x + 6, -2, 45)
		for k = 0, 9 do
			local a = k / 10 * math.pi * 2
			plain(folder, {
				Name = "Rock",
				shape = "Ball",
				Size = Vector3.new(1.8, 1.2, 1.6) * r:NextNumber(0.8, 1.3),
				CFrame = CFrame.new(centre + Vector3.new(math.cos(a) * 3.4, 0.3, math.sin(a) * 2.6)),
				Color = Color3.fromRGB(110 + r:NextInteger(0, 30), 105 + r:NextInteger(0, 25), 100),
				Material = Enum.Material.Slate,
			})
		end
		plain(folder, {
			Name = "Pool",
			shape = "Cylinder",
			Size = Vector3.new(0.2, 6.4, 6.4),
			CFrame = CFrame.new(centre + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(70, 170, 200),
			Material = Enum.Material.Glass,
			Transparency = 0.2,
			CastShadow = false,
		})
		for arm = 0, 4 do
			local a = arm / 5 * math.pi * 2
			plain(folder, {
				Name = "Starfish",
				Size = Vector3.new(0.35, 0.12, 0.9),
				CFrame = CFrame.new(centre + Vector3.new(1, 0.18, 0.5)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 0.35),
				Color = Color3.fromRGB(255, 130, 80),
			})
		end
	end
end

local function bench(parent: Instance, x: number, z: number)
	local wood = Color3.fromRGB(160, 110, 70)
	local iron = Color3.fromRGB(40, 60, 60)
	Build.part(parent, { Name = "BenchSeat", Size = Vector3.new(5, 0.3, 1.6), CFrame = CFrame.new(x, 1.5, z), Color = wood, Material = Enum.Material.WoodPlanks })
	Build.part(parent, { Name = "BenchBack", Size = Vector3.new(5, 1.4, 0.25), CFrame = CFrame.new(x, 2.5, z - 0.8) * CFrame.Angles(math.rad(-12), 0, 0), Color = wood, Material = Enum.Material.WoodPlanks })
	for side = -1, 1, 2 do
		Build.part(parent, { Name = "BenchLeg", Size = Vector3.new(0.3, 1.5, 1.6), CFrame = CFrame.new(x + side * 2.2, 0.75, z), Color = iron, Material = Enum.Material.Metal })
	end
end

local function bin(parent: Instance, x: number, z: number)
	local green = Color3.fromRGB(40, 110, 70)
	Build.part(parent, { Name = "Bin", shape = "Cylinder", Size = Vector3.new(2.6, 1.6, 1.6), CFrame = CFrame.new(x, 1.3, z) * CFrame.Angles(0, 0, math.pi / 2), Color = green, Material = Enum.Material.Metal })
	Build.part(parent, { Name = "BinLid", shape = "Cylinder", Size = Vector3.new(0.3, 1.8, 1.8), CFrame = CFrame.new(x, 2.7, z) * CFrame.Angles(0, 0, math.pi / 2), Color = green, Material = Enum.Material.Metal })
end

local function phoneBox(parent: Instance, x: number, z: number)
	local red = Color3.fromRGB(205, 30, 35)
	local box = Build.part(parent, { Name = "PhoneBox", Size = Vector3.new(3.2, 7.5, 3.2), CFrame = CFrame.new(x, 3.75, z), Color = red })
	Build.part(parent, { Name = "PhoneRoof", Size = Vector3.new(3.6, 0.6, 3.6), CFrame = CFrame.new(x, 7.8, z), Color = red })
	for _, face in { Vector3.new(0, 0, -1.62), Vector3.new(1.62, 0, 0), Vector3.new(-1.62, 0, 0) } do
		local horizontal = face.X == 0
		Build.part(parent, {
			Name = "PhoneGlass",
			Size = if horizontal then Vector3.new(2.4, 4.4, 0.1) else Vector3.new(0.1, 4.4, 2.4),
			CFrame = CFrame.new(Vector3.new(x, 3.8, z) + face),
			Color = Color3.fromRGB(200, 230, 240),
			Material = Enum.Material.Glass,
			Transparency = 0.4,
		})
	end
	local sign = Build.part(parent, { Name = "PhoneSign", Size = Vector3.new(2.6, 0.6, 0.1), CFrame = CFrame.new(x, 6.9, z - 1.65), Color = Color3.fromRGB(30, 30, 30) })
	Build.label(sign, Enum.NormalId.Front, "TELEPHONE", Color3.new(1, 1, 1))
	local _ = box
end

local function iceCreamVan(parent: Instance, x: number, z: number)
	local pink = Color3.fromRGB(255, 170, 200)
	local white = Color3.fromRGB(250, 250, 250)
	Build.part(parent, { Name = "IceVanBody", Size = Vector3.new(12, 6, 6), CFrame = CFrame.new(x, 3.8, z), Color = white })
	Build.part(parent, { Name = "IceVanSkirt", Size = Vector3.new(12.1, 1.6, 6.1), CFrame = CFrame.new(x, 1.6, z), Color = pink })
	Build.part(parent, { Name = "IceVanCab", Size = Vector3.new(3, 4.4, 5.6), CFrame = CFrame.new(x - 7.4, 3, z), Color = pink })
	Build.part(parent, { Name = "IceVanScreen", Size = Vector3.new(0.2, 1.8, 4.8), CFrame = CFrame.new(x - 8.95, 3.8, z), Color = Color3.fromRGB(170, 220, 255), Material = Enum.Material.Glass, Transparency = 0.3 })
	Build.part(parent, { Name = "IceVanHatch", Size = Vector3.new(5, 2.4, 0.1), CFrame = CFrame.new(x + 1, 4.6, z + 3.02), Color = Color3.fromRGB(60, 45, 40) })
	local sign = Build.part(parent, { Name = "IceVanSign", Size = Vector3.new(6, 1.4, 0.1), CFrame = CFrame.new(x + 1, 6.3, z + 3.05) * CFrame.Angles(0, math.pi, 0), Color = pink })
	Build.label(sign, Enum.NormalId.Front, "ICES  99p", Color3.fromRGB(120, 40, 80))
	for _, w in { { -6, -3.05 }, { -6, 3.05 }, { 3.5, -3.05 }, { 3.5, 3.05 } } do
		Build.part(parent, { Name = "Wheel", shape = "Cylinder", Size = Vector3.new(0.6, 1.8, 1.8), CFrame = CFrame.new(x + w[1], 0.9, z + w[2]) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(40, 40, 40) })
	end
	-- giant cone on the roof
	Build.part(parent, { Name = "RoofCone", shape = "Wedge", Size = Vector3.new(1.6, 2.6, 1.6), CFrame = CFrame.new(x + 2, 8.1, z) * CFrame.Angles(math.pi, 0, 0), Color = Color3.fromRGB(220, 170, 100) })
	Build.part(parent, { Name = "RoofScoop", shape = "Ball", Size = Vector3.new(2.2, 2.2, 2.2), CFrame = CFrame.new(x + 2, 9.8, z), Color = Color3.fromRGB(255, 240, 220) })
	Build.part(parent, { Name = "RoofScoop2", shape = "Ball", Size = Vector3.new(1.8, 1.8, 1.8), CFrame = CFrame.new(x + 2, 11.2, z), Color = pink })
end

-- Promenade life: cycle lane, drains, benches, bins, a phone box and an ice
-- cream van at the far end. `lamps` are the lamp x positions (for baskets).
function Scenery.promenade(parent: Instance, length: number, lamps: { number }, clear: Clear)
	local folder = Instance.new("Folder")
	folder.Name = "PromenadeLife"
	folder.Parent = parent
	-- cycle lane: two painted lines with bike symbols
	for _, z in { 0.9, 4.1 } do
		plain(folder, { Name = "LaneLine", Size = Vector3.new(length, 0.02, 0.25), CFrame = CFrame.new(0, 0.01, z), Color = Color3.fromRGB(250, 250, 250), CastShadow = false })
	end
	for x = -length / 2 + 20, length / 2 - 20, 48 do
		Build.groundDecal(folder, "bike", CFrame.new(x, 0.03, 2.5) * CFrame.Angles(0, math.pi / 2, 0), 2.4, 2.4)
	end
	-- drain covers by the railings
	for x = -length / 2 + 32, length / 2 - 32, 48 do
		local drain = plain(folder, { Name = "Drain", Size = Vector3.new(1.6, 0.04, 1.6), CFrame = CFrame.new(x, 0.02, 15), Color = Color3.fromRGB(70, 70, 75), CastShadow = false })
		Build.texture(drain, "drain", 1.6, 1.6, { Enum.NormalId.Top })
	end
	-- benches facing the sea, with a bin beside every other one
	local n = 0
	for _, lx in lamps do
		local x = lx + 12
		if math.abs(x) > 14 and x < length / 2 - 40 and x > -length / 2 + 30 and clear(x - 2.5, x + 5, "walk") then
			n += 1
			local seat = Instance.new("Model")
			seat.Name = "Bench"
			bench(seat, x, 12.6)
			if n % 2 == 0 then
				bin(seat, x + 4, 13.2)
			end
			seat.Parent = folder
		end
	end
	-- hanging flower baskets on the lamp posts
	local flowers = { Color3.fromRGB(255, 100, 160), Color3.fromRGB(255, 200, 40), Color3.fromRGB(180, 110, 255) }
	for i, lx in lamps do
		plain(folder, { Name = "BasketArm", Size = Vector3.new(1.6, 0.2, 0.2), CFrame = CFrame.new(lx - 0.9, 8.2, 14.5), Color = Color3.fromRGB(40, 150, 140) })
		plain(folder, { Name = "Basket", shape = "Ball", Size = Vector3.new(1.5, 1.1, 1.5), CFrame = CFrame.new(lx - 1.6, 7.3, 14.5), Color = Color3.fromRGB(70, 150, 60) })
		for k = 0, 2 do
			plain(folder, {
				Name = "Flower",
				shape = "Ball",
				Size = Vector3.new(0.45, 0.45, 0.45),
				CFrame = CFrame.new(lx - 1.6 + math.cos(k * 2.1) * 0.55, 7.85, 14.5 + math.sin(k * 2.1) * 0.55),
				Color = flowers[((i + k) % #flowers) + 1],
			})
		end
	end
	phoneBox(folder, -length / 2 + 22, 12)
	iceCreamVan(folder, length / 2 - 28, 7)
end

-- The water's edge: a band of darker wet sand, wooden groynes running into
-- the sea, pebbles along the foot of the sea wall and striped windbreaks.
-- Decoration only (nothing here can be bumped into).
function Scenery.shore(parent: Instance, length: number, clear: Clear)
	local folder = Instance.new("Folder")
	folder.Name = "Shore"
	folder.Parent = parent
	local r = Random.new(31)
	local wet = plain(folder, {
		Name = "WetSand",
		Size = Vector3.new(length, 0.05, 9),
		CFrame = CFrame.new(0, -1.985, 62),
		Color = Color3.fromRGB(196, 170, 120),
		Material = Enum.Material.Sand,
		CastShadow = false,
	})
	Build.texture(wet, "wet_sand", 14, 14, { Enum.NormalId.Top }, Color3.fromRGB(205, 180, 135))
	-- groynes: a row of weathered posts with planks, stepping down into the water
	local wood = Color3.fromRGB(105, 85, 65)
	for x = -length / 2 + 28, length / 2 - 20, 96 do
		if clear(x - 3, x + 3, "walk") and clear(x - 3, x + 3, "platform") then
			for k = 0, 9 do
				local z = 57 + k * 2
				local h = 2.4 - k * 0.12
				plain(folder, {
					Name = "GroynePost",
					shape = "Cylinder",
					Size = Vector3.new(h, 0.6, 0.6),
					CFrame = CFrame.new(x, -2 + h / 2 - 0.2, z) * CFrame.Angles(0, 0, math.pi / 2),
					Color = wood:Lerp(Color3.fromRGB(70, 75, 70), r:NextNumber(0, 0.4)),
					Material = Enum.Material.Wood,
				})
			end
			for _, y in { -1.2, -0.4 } do
				plain(folder, {
					Name = "GroynePlank",
					Size = Vector3.new(0.3, 0.6, 19),
					CFrame = CFrame.new(x + 0.35, y, 66) * CFrame.Angles(math.rad(-3), 0, 0),
					Color = wood,
					Material = Enum.Material.WoodPlanks,
				})
			end
		end
	end
	-- pebbles along the foot of the sea wall (not on the steps)
	local greys = { Color3.fromRGB(150, 148, 140), Color3.fromRGB(175, 170, 160), Color3.fromRGB(125, 122, 118), Color3.fromRGB(190, 180, 165) }
	for _ = 1, 160 do
		local x = r:NextNumber(-length / 2 + 2, length / 2 - 2)
		if clear(x - 1, x + 1, "walk") then
			plain(folder, {
				Name = "Pebble",
				shape = "Ball",
				Size = Vector3.new(0.7, 0.45, 0.6) * r:NextNumber(0.7, 1.5),
				CFrame = CFrame.new(x, -1.9, 16.9 + r:NextNumber(0, 1.6)) * CFrame.Angles(0, r:NextNumber(0, 6.28), 0),
				Color = greys[r:NextInteger(1, #greys)],
				Material = Enum.Material.Slate,
				CastShadow = false,
			})
		end
	end
	-- windbreaks: striped cloth between poles, a few in the dry sand
	local i = 0
	for x = -length / 2 + 56, length / 2 - 40, 72 do
		i += 1
		local nearPool = false
		for _, px in { -194, -66, 78, 206 } do -- the rock pools (beachDetails)
			nearPool = nearPool or math.abs(x - px) < 12
		end
		if math.abs(x) > 20 and not nearPool and clear(x - 5, x + 5, "walk") then
			-- between the sandcastles and the beach huts
			local base = CFrame.new(x, -2, 46.5) * CFrame.Angles(0, r:NextNumber(-0.2, 0.2), 0)
			for k = 0, 3 do
				plain(folder, { Name = "WindbreakPole", Size = Vector3.new(0.2, 3.2, 0.2), CFrame = base * CFrame.new(-4.5 + k * 3, 1.6, 0), Color = Color3.fromRGB(150, 115, 75), Material = Enum.Material.Wood })
			end
			for k = 0, 8 do
				plain(folder, {
					Name = "Windbreak",
					Size = Vector3.new(1, 2.2, 0.08),
					CFrame = base * CFrame.new(-4 + k, 1.5, 0),
					Color = if k % 2 == 0 then STRIPES[(i % #STRIPES) + 1] else Color3.fromRGB(250, 248, 240),
					Material = Enum.Material.Fabric,
				})
			end
		end
	end
	return folder
end

-- Beach and promenade clutter. Nothing here can be stood in front of a plot.
function Scenery.props(parent: Instance, length: number, clear: Clear)
	local folder = Instance.new("Folder")
	folder.Name = "BeachProps"
	folder.Parent = parent
	local r = Random.new(42) -- same layout every time
	local i = 0
	for x = -length / 2 + 30, length / 2 - 30, 40 do
		i += 1
		if math.abs(x) > 14 and clear(x - 4.5, x + 11, "walk") then -- keep the steps and piers clear
			local z = 30 + r:NextNumber(-3, 6)
			umbrella(folder, Vector3.new(x, -2, z), i)
			deckchair(folder, CFrame.new(x - 3, -2, z + 1) * CFrame.Angles(0, math.rad(180 + r:NextNumber(-20, 20)), 0), STRIPES[((i + 1) % #STRIPES) + 1])
			if i % 2 == 0 then
				deckchair(folder, CFrame.new(x + 3, -2, z + 1) * CFrame.Angles(0, math.rad(180 + r:NextNumber(-20, 20)), 0), STRIPES[((i + 2) % #STRIPES) + 1])
			end
			if i % 3 == 0 then
				sandcastle(folder, Vector3.new(x + r:NextNumber(6, 10), -2, 40 + r:NextNumber(-4, 4)))
			end
		end
	end
	-- lifebuoys on the railings
	for x = -length / 2 + 22, length / 2 - 22, 48 do
		if clear(x - 1, x + 1, "walk") then
			lifebuoy(folder, Vector3.new(x, 2.2, 16.4))
		end
	end
	headland(folder, -length / 2 - 60, 200)
	headland(folder, length / 2 + 80, 230)
end

return Scenery
