--!strict
-- Sunny-day dressing: lighting, sky, a real rippling sea, and beach clutter
-- (deckchairs, umbrellas, sandcastles, lifebuoys, distant cliffs).
-- All plain parts and built-in effects, so it stays cheap on phones
-- (Roblox scales the effects down on low graphics settings by itself).

local Lighting = game:GetService("Lighting")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)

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
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	effect("Atmosphere", {
		Density = 0.28,
		Offset = 0.1,
		Color = Color3.fromRGB(200, 225, 255),
		Decay = Color3.fromRGB(120, 160, 210),
		Glare = 0.2,
		Haze = 1.2,
	})
	effect("BloomEffect", { Intensity = 0.4, Size = 24, Threshold = 1.6 })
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
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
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
	-- distant green cliffs with white chalk faces
	Build.part(parent, { Name = "Cliff", Size = Vector3.new(160, 40, 80), CFrame = CFrame.new(x, 14, z), Color = Color3.fromRGB(240, 238, 225), Material = Enum.Material.Limestone, CanCollide = false })
	Build.part(parent, { Name = "Grass", Size = Vector3.new(164, 6, 84), CFrame = CFrame.new(x, 36, z), Color = Color3.fromRGB(110, 190, 90), Material = Enum.Material.Grass, CanCollide = false })
	Build.part(parent, { Name = "Hill", shape = "Ball", Size = Vector3.new(90, 40, 70), CFrame = CFrame.new(x, 38, z + 10), Color = Color3.fromRGB(100, 180, 80), Material = Enum.Material.Grass, CanCollide = false })
end

-- Beach and promenade clutter. Nothing here can be stood in front of a plot.
function Scenery.props(parent: Instance, length: number)
	local folder = Instance.new("Folder")
	folder.Name = "BeachProps"
	folder.Parent = parent
	local r = Random.new(42) -- same layout every time
	local i = 0
	for x = -length / 2 + 30, length / 2 - 30, 40 do
		i += 1
		if math.abs(x) > 14 then -- keep the steps clear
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
		lifebuoy(folder, Vector3.new(x, 2.2, 16.4))
	end
	headland(folder, -length / 2 - 60, 200)
	headland(folder, length / 2 + 80, 230)
end

return Scenery
