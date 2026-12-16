--!strict
-- Builds the seafront: sand, sea, promenade, beach huts, bunting and the
-- six empty plot pads. Everything is made from plain parts at start-up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)
local Scenery = require(script.Parent.Scenery)

local World = {}

World.PlotSpacing = 64
World.PlotSize = Vector3.new(48, 1, 40)

-- Plot i (1..6) centre. Plots sit behind the promenade, facing the sea (+Z).
function World.plotCFrame(i: number): CFrame
	local x = (i - (Config.MaxPlayers + 1) / 2) * World.PlotSpacing
	return CFrame.new(x, 0, -20)
end

local HUT_COLOURS = {
	Color3.fromRGB(255, 120, 150),
	Color3.fromRGB(110, 200, 255),
	Color3.fromRGB(255, 220, 80),
	Color3.fromRGB(140, 220, 120),
	Color3.fromRGB(190, 140, 255),
	Color3.fromRGB(255, 160, 80),
}

local function beachHut(parent: Instance, pos: Vector3, colour: Color3)
	Build.part(parent, {
		Name = "Hut",
		Size = Vector3.new(6, 7, 6),
		CFrame = CFrame.new(pos + Vector3.new(0, 3.5, 0)),
		Color = colour,
		Material = Enum.Material.WoodPlanks,
	})
	Build.part(parent, {
		Name = "Door",
		Size = Vector3.new(2.6, 5, 0.3),
		CFrame = CFrame.new(pos + Vector3.new(0, 2.5, -3.05)),
		Color = Color3.new(1, 1, 1),
		Material = Enum.Material.Wood,
	})
	-- pitched roof: two wedges
	for side = -1, 1, 2 do
		Build.part(parent, {
			Name = "Roof",
			shape = "Wedge",
			Size = Vector3.new(7, 2.5, 3.5),
			CFrame = CFrame.new(pos + Vector3.new(0, 8.25, side * 1.75))
				* CFrame.Angles(0, if side == 1 then 0 else math.pi, 0),
			Color = Color3.fromRGB(250, 250, 250),
		})
	end
end

local function bunting(parent: Instance, a: Vector3, b: Vector3, flags: number)
	local colours = HUT_COLOURS
	-- the string the flags hang from (each flag's top corner touches it)
	local points = {}
	for i = 0, flags * 2 do
		local t = i / (flags * 2)
		table.insert(points, a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * 1.5, 0))
	end
	Build.rope(parent, points)
	for i = 0, flags - 1 do
		local t = (i + 0.5) / flags
		local sag = math.sin(t * math.pi) * 1.5
		local pos = a:Lerp(b, t) - Vector3.new(0, sag + 0.7, 0)
		Build.part(parent, {
			Name = "Flag",
			Size = Vector3.new(0.1, 1, 1),
			-- a diamond hanging in the line of the string
			CFrame = CFrame.lookAt(pos, pos + (b - a).Unit) * CFrame.Angles(math.pi / 4, 0, 0),
			Color = colours[(i % #colours) + 1],
			CanCollide = false,
			CastShadow = false,
		})
	end
end

function World.build(): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Seafront"

	local length = Config.MaxPlayers * World.PlotSpacing + 120

	-- Back street behind the plots
	Build.part(folder, {
		Name = "Street",
		Size = Vector3.new(length, 1, 40),
		CFrame = CFrame.new(0, -0.5, -60),
		Color = Color3.fromRGB(95, 95, 105),
		Material = Enum.Material.Asphalt,
	})
	-- Strip the plots sit on
	Build.part(folder, {
		Name = "PlotStrip",
		Size = Vector3.new(length, 1, 40),
		CFrame = CFrame.new(0, -0.5, -20),
		Color = Color3.fromRGB(200, 200, 190),
		Material = Enum.Material.Pavement,
	})
	-- Promenade
	Build.part(folder, {
		Name = "Promenade",
		Size = Vector3.new(length, 1, 16),
		CFrame = CFrame.new(0, -0.5, 8),
		Color = Build.rgb(Config.Colours.Promenade),
		Material = Enum.Material.Pavement,
	})
	-- Railings at the front of the promenade
	Build.part(folder, {
		Name = "Railing",
		Size = Vector3.new(length, 0.4, 0.4),
		CFrame = CFrame.new(0, 3, 16),
		Color = Color3.fromRGB(40, 150, 140),
		Material = Enum.Material.Metal,
	})
	for x = -length / 2 + 4, length / 2 - 4, 8 do
		Build.part(folder, {
			Name = "RailPost",
			Size = Vector3.new(0.4, 3, 0.4),
			CFrame = CFrame.new(x, 1.5, 16),
			Color = Color3.fromRGB(40, 150, 140),
			Material = Enum.Material.Metal,
		})
	end
	-- Beach (slightly lower) with steps down
	Build.part(folder, {
		Name = "Beach",
		Size = Vector3.new(length, 1, 50),
		CFrame = CFrame.new(0, -2.5, 41),
		Color = Build.rgb(Config.Colours.Sand),
		Material = Enum.Material.Sand,
	})
	for i = 1, 3 do
		Build.part(folder, {
			Name = "Step",
			Size = Vector3.new(12, 1, 2),
			CFrame = CFrame.new(0, -0.5 - (i * 0.67), 16 + i * 2),
			Color = Build.rgb(Config.Colours.Promenade),
		})
	end
	-- Sea (terrain water with gentle waves) and the sunny-day look
	Scenery.lighting()
	Scenery.sea(length, 66)
	-- Invisible wall so nobody wanders into the sea
	Build.part(folder, {
		Name = "SeaWall",
		Size = Vector3.new(length, 20, 1),
		CFrame = CFrame.new(0, 8, 66),
		Transparency = 1,
	})

	-- Beach huts along the sand
	local huts = Instance.new("Folder")
	huts.Name = "BeachHuts"
	huts.Parent = folder
	local n = 0
	for x = -length / 2 + 20, length / 2 - 20, 16 do
		n += 1
		if math.abs(x) > 10 then -- leave the steps clear
			beachHut(huts, Vector3.new(x, -2, 52), HUT_COLOURS[(n % #HUT_COLOURS) + 1])
		end
	end

	-- Lamp posts with bunting along the promenade
	local deco = Instance.new("Folder")
	deco.Name = "Bunting"
	deco.Parent = folder
	local prev: Vector3? = nil
	for x = -length / 2 + 10, length / 2 - 10, 24 do
		Build.part(deco, {
			Name = "Lamp",
			Size = Vector3.new(0.6, 10, 0.6),
			CFrame = CFrame.new(x, 5, 14.5),
			Color = Color3.fromRGB(40, 150, 140),
			Material = Enum.Material.Metal,
		})
		Build.part(deco, {
			Name = "LampTop",
			shape = "Ball",
			Size = Vector3.new(1.6, 1.6, 1.6),
			CFrame = CFrame.new(x, 10.5, 14.5),
			Color = Color3.fromRGB(255, 250, 220),
			Material = Enum.Material.Neon,
		})
		local top = Vector3.new(x, 9.6, 14.5)
		if prev then
			bunting(deco, prev, top, 8)
		end
		prev = top
	end

	Scenery.props(folder, length)

	-- Spawn on the promenade
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 6)
	spawn.CFrame = CFrame.new(0, -0.4, 8)
	spawn.Color = Color3.fromRGB(255, 220, 80)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = folder

	folder.Parent = workspace
	return folder
end

return World
