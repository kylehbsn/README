--!strict
-- Builds the seafront: sand, sea, promenade, beach huts, bunting and the
-- six empty plot pads. Everything is made from plain parts at start-up.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)
local Scenery = require(script.Parent.Scenery)
local Town = require(script.Parent.Town)
local Seaside = require(script.Parent.Seaside)
local Buildings = require(script.Parent.Buildings)

local World = {}

World.PlotSpacing = 88
World.PlotSize = Vector3.new(64, 1, 40)

-- Plot i (1..6) centre. Plots sit behind the promenade, facing the sea (+Z).
function World.plotCFrame(i: number): CFrame
	local x = (i - (Config.MaxPlayers + 1) / 2) * World.PlotSpacing
	return CFrame.new(x, 0, -20)
end

-- Steps down from the promenade to the beach (world x of each flight's
-- middle): in the middle, between each pair of plots, and near each end.
World.StepXs = { -270, -176, -88, 0, 88, 176, 270 }
World.StepWidth = 8

-- Is the stretch x0..x1 (world) clear of every plot's pier? "walk" checks
-- against the ramp and walkway (and the beach steps), "platform" against
-- the wide end.
function World.clearOfPiers(x0: number, x1: number, part: string): boolean
	local P = Buildings.Pier
	local a, b = if part == "platform" then P.platX0 else P.x0, if part == "platform" then P.platX1 else P.x1
	for i = 1, Config.MaxPlayers do
		local px = World.plotCFrame(i).X
		if x1 > px + a - 1.5 and x0 < px + b + 1.5 then
			return false
		end
	end
	if part == "walk" then
		for _, sx in World.StepXs do
			if x1 > sx - World.StepWidth / 2 - 1.5 and x0 < sx + World.StepWidth / 2 + 1.5 then
				return false
			end
		end
	end
	return true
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
	local hut = Build.part(parent, {
		Name = "Hut",
		Size = Vector3.new(6, 7, 6),
		CFrame = CFrame.new(pos + Vector3.new(0, 3.5, 0)),
		Color = colour,
		Material = Enum.Material.WoodPlanks,
	})
	-- painted boards, tinted the hut's colour
	Build.texture(hut, "planks", 6, 6, Build.SIDE_FACES, colour)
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
				* CFrame.Angles(0, if side == 1 then math.pi else 0, 0),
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
	local street = Build.part(folder, {
		Name = "Street",
		Size = Vector3.new(length, 1, 40),
		CFrame = CFrame.new(0, -0.5, -60),
		Color = Color3.fromRGB(95, 95, 105),
		Material = Enum.Material.Asphalt,
	})
	Build.texture(street, "asphalt", 16, 16, { Enum.NormalId.Top })
	-- Strip the plots sit on
	local strip = Build.part(folder, {
		Name = "PlotStrip",
		Size = Vector3.new(length, 1, 40),
		CFrame = CFrame.new(0, -0.5, -20),
		Color = Color3.fromRGB(200, 200, 190),
		Material = Enum.Material.Pavement,
	})
	Build.texture(strip, "paving", 8, 8, { Enum.NormalId.Top })
	-- Promenade
	local prom = Build.part(folder, {
		Name = "Promenade",
		Size = Vector3.new(length, 1, 16),
		CFrame = CFrame.new(0, -0.5, 8),
		Color = Build.rgb(Config.Colours.Promenade),
		Material = Enum.Material.Pavement,
	})
	Build.texture(prom, "paving", 8, 8, { Enum.NormalId.Top })
	-- Railings at the front of the promenade, with a gap at each flight of steps
	do
		local x = -length / 2
		local function run(x1: number)
			Build.part(folder, {
				Name = "Railing",
				Size = Vector3.new(x1 - x, 0.4, 0.4),
				CFrame = CFrame.new((x + x1) / 2, 3, 16),
				Color = Color3.fromRGB(40, 150, 140),
				Material = Enum.Material.Metal,
			})
		end
		for _, sx in World.StepXs do
			run(sx - World.StepWidth / 2)
			x = sx + World.StepWidth / 2
			for _, ex in { sx - World.StepWidth / 2, sx + World.StepWidth / 2 } do
				Build.part(folder, {
					Name = "RailPost",
					Size = Vector3.new(0.5, 3.4, 0.5),
					CFrame = CFrame.new(ex, 1.7, 16),
					Color = Color3.fromRGB(40, 150, 140),
					Material = Enum.Material.Metal,
				})
			end
		end
		run(length / 2)
	end
	for x = -length / 2 + 4, length / 2 - 4, 8 do
		local inGap = false
		for _, sx in World.StepXs do
			if math.abs(x - sx) < World.StepWidth / 2 + 0.6 then
				inGap = true
			end
		end
		if not inGap then
			Build.part(folder, {
				Name = "RailPost",
				Size = Vector3.new(0.4, 3, 0.4),
				CFrame = CFrame.new(x, 1.5, 16),
				Color = Color3.fromRGB(40, 150, 140),
				Material = Enum.Material.Metal,
			})
		end
	end
	-- Beach (slightly lower) with steps down
	local beach = Build.part(folder, {
		Name = "Beach",
		Size = Vector3.new(length, 1, 50),
		CFrame = CFrame.new(0, -2.5, 41),
		Color = Build.rgb(Config.Colours.Sand),
		Material = Enum.Material.Sand,
	})
	Build.texture(beach, "sand", 16, 16, { Enum.NormalId.Top })
	-- Stone sea wall under the promenade's front edge, so there's no gap
	-- between the promenade and the (lower) beach
	Build.part(folder, {
		Name = "PromenadeWall",
		Size = Vector3.new(length, 2.5, 1),
		CFrame = CFrame.new(0, -1.27, 16),
		Color = Color3.fromRGB(165, 160, 150),
		Material = Enum.Material.Cobblestone,
	})
	for _, sx in World.StepXs do
		for i = 1, 3 do
			Build.part(folder, {
				Name = "Step",
				Size = Vector3.new(World.StepWidth, 1, 2),
				CFrame = CFrame.new(sx, -0.5 - (i * 0.67), 16 + i * 2),
				Color = Build.rgb(Config.Colours.Promenade),
			})
		end
	end
	-- Sea (terrain water with gentle waves) and the sunny-day look
	Scenery.lighting()
	Scenery.sea(length, 66)
	-- Invisible wall so nobody wanders into the sea. It has a gap in front
	-- of each plot where a pier can go; each plot fills its own gap (see
	-- Plot) until it has a pier.
	do
		local P = Buildings.Pier
		local cuts = {}
		for i = 1, Config.MaxPlayers do
			local px = World.plotCFrame(i).X
			table.insert(cuts, { px + P.x0, px + P.x1 })
		end
		local x = -length / 2
		for _, c in cuts do
			Build.part(folder, { Name = "SeaWall", Size = Vector3.new(c[1] - x, 20, 1), CFrame = CFrame.new((x + c[1]) / 2, 8, 66), Transparency = 1 })
			x = c[2]
		end
		Build.part(folder, { Name = "SeaWall", Size = Vector3.new(length / 2 - x, 20, 1), CFrame = CFrame.new((x + length / 2) / 2, 8, 66), Transparency = 1 })
	end

	-- Beach huts along the sand
	local huts = Instance.new("Folder")
	huts.Name = "BeachHuts"
	huts.Parent = folder
	local n = 0
	for x = -length / 2 + 20, length / 2 - 20, 16 do
		n += 1
		if World.clearOfPiers(x - 4, x + 4, "walk") then -- leave the steps and piers clear
			beachHut(huts, Vector3.new(x, -2, 52), HUT_COLOURS[(n % #HUT_COLOURS) + 1])
		end
	end

	-- Lamp posts with bunting along the promenade
	local deco = Instance.new("Folder")
	deco.Name = "Bunting"
	deco.Parent = folder
	local prev: Vector3? = nil
	local lampXs = {}
	for x = -length / 2 + 10, length / 2 - 10, 24 do
		if not World.clearOfPiers(x - 1, x + 1, "walk") then
			continue -- no lamp in the way of a pier's ramp
		end
		table.insert(lampXs, x)
		Build.part(deco, {
			Name = "Lamp",
			Size = Vector3.new(0.7, 14, 0.7), -- about 4.8 m, like a real promenade lamp
			CFrame = CFrame.new(x, 7, 14.5),
			Color = Color3.fromRGB(40, 150, 140),
			Material = Enum.Material.Metal,
		})
		local lampTop = Build.part(deco, {
			Name = "LampTop",
			shape = "Ball",
			Size = Vector3.new(1.8, 1.8, 1.8),
			CFrame = CFrame.new(x, 14.6, 14.5),
			Color = Color3.fromRGB(255, 250, 220),
			Material = Enum.Material.Neon,
		})
		-- glows at night (DayNight switches these on) and flashes in a rush
		local glow = Instance.new("PointLight")
		glow.Range = 18
		glow.Brightness = 1.6
		glow.Color = Color3.fromRGB(255, 220, 160)
		glow.Enabled = false
		glow.Parent = lampTop
		CollectionService:AddTag(glow, "NightLight")
		CollectionService:AddTag(lampTop, "RushLamp")
		local top = Vector3.new(x, 13.6, 14.5)
		if prev then
			bunting(deco, prev, top, 8)
		end
		prev = top
	end

	Scenery.props(folder, length, World.clearOfPiers)
	Scenery.promenade(folder, length, lampXs, World.clearOfPiers)
	Scenery.beachDetails(folder, length)
	Scenery.shore(folder, length, World.clearOfPiers)
	Scenery.landmarks(folder, length)
	Scenery.seaLife(folder, length, World.clearOfPiers)
	-- zebra crossings in the gaps between the plots
	local crossings = {}
	for i = 1, Config.MaxPlayers - 1 do
		table.insert(crossings, World.plotCFrame(i).X + World.PlotSpacing / 2)
	end
	Town.build(folder, length, crossings)
	Town.welcome(folder)
	Seaside.build(folder)

	-- Puddles: invisible until it drizzles (see Weather)
	local r = Random.new(11)
	for _ = 1, 22 do
		local puddle = Build.part(folder, {
			Name = "Puddle",
			shape = "Cylinder",
			Size = Vector3.new(0.05, r:NextNumber(2.5, 5), r:NextNumber(2.5, 5)),
			CFrame = CFrame.new(r:NextNumber(-length / 2 + 10, length / 2 - 10), 0.03, r:NextNumber(1, 14)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(120, 150, 170),
			Material = Enum.Material.Glass,
			Reflectance = 0.3,
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
		})
		CollectionService:AddTag(puddle, "Puddle")
	end

	-- Spawn on the promenade
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 6)
	spawn.CFrame = CFrame.new(0, -0.45, 8) -- under the mosaic, which is what you see
	spawn.Transparency = 1
	spawn.Color = Color3.fromRGB(255, 220, 80)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = folder

	folder.Parent = workspace
	return folder
end

return World
