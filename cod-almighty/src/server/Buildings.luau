--!strict
-- The main building for each stage: rusty Van -> Kiosk -> proper Shop.
-- All three share the same front line (z = 7.5) and serving counter spot,
-- so the queue, till and buttons never move. Plot space: +Z faces the sea.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)

export type At = (x: number, y: number, z: number) -> CFrame

-- Where things attach for each stage (used by upgrade props).
export type Info = {
	roofY: number, -- top of the roof
	halfWidth: number, -- half the width of the front
	frontZ: number, -- the front face
	trayX: number, -- where the chip tray sits on the counter
}

local Buildings = {}

Buildings.Info = {
	Van = { roofY = 8.5, halfWidth = 7, frontZ = 7.5, trayX = -3 },
	Kiosk = { roofY = 10, halfWidth = 10, frontZ = 7.5, trayX = -5.6 },
	Shop = { roofY = 15.5, halfWidth = 12, frontZ = 7.5, trayX = -6.6 },
} :: { [string]: Info }

local WHITE = Color3.new(1, 1, 1)

-- Windows glow warmly at night (see Weather).
local function glowAtNight(part: BasePart): BasePart
	CollectionService:AddTag(part, "NightGlow")
	return part
end

local function stripes(folder: Instance, at: At, width: number, y: number, z: number, a: Color3, b: Color3)
	local n = math.floor(width / 2)
	local w = width / n
	for i = 0, n - 1 do
		Build.part(folder, {
			Name = "Awning",
			Size = Vector3.new(w, 0.3, 2.6),
			CFrame = at(-width / 2 + w * (i + 0.5), y, z) * CFrame.Angles(math.rad(-18), 0, 0),
			Color = if i % 2 == 0 then a else b,
			CanCollide = false,
		})
	end
end

-- Tiled back wall seen through the serving hatch.
local function tileHatch(hatch: BasePart)
	Build.texture(hatch, "tiles", 2, 2, { Enum.NormalId.Back })
end

-- A poster stuck on the front (+Z) at (x, y, z).
local function poster(folder: Instance, at: At, name: string, x: number, y: number, z: number, w: number, h: number)
	local p = Build.part(folder, {
		Name = "Poster",
		Size = Vector3.new(w, h, 0.05),
		CFrame = at(x, y, z),
		Color = Color3.fromRGB(255, 248, 225),
		CanCollide = false,
		CastShadow = false,
	})
	Build.decal(p, name, Enum.NormalId.Back)
end

-- A glowing neon OPEN sign (flickers now and then on each device).
local function openSign(folder: Instance, at: At, x: number, y: number, z: number)
	local board = Build.part(folder, {
		Name = "OpenSign",
		Size = Vector3.new(2.4, 0.9, 0.1),
		CFrame = at(x, y, z) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(20, 15, 30),
		CanCollide = false,
		CastShadow = false,
	})
	local label = Build.label(board, Enum.NormalId.Front, "OPEN", Color3.fromRGB(255, 80, 170))
	local gui = label.Parent :: SurfaceGui
	gui.LightInfluence = 0
	gui.Brightness = 2.5
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 160, 220)
	stroke.Thickness = 2
	stroke.Parent = label
	CollectionService:AddTag(label, "NeonFlicker")
end

local function counter(folder: Instance, at: At, width: number)
	Build.part(folder, {
		Name = "Counter",
		Size = Vector3.new(width, 0.3, 2),
		CFrame = at(0, 3.9, 8.5),
		Color = Color3.fromRGB(170, 120, 70),
		Material = Enum.Material.WoodPlanks,
	})
end

local function van(folder: Instance, at: At)
	local cream = Build.rgb(Config.Colours.VanCream)
	local rust = Build.rgb(Config.Colours.VanRust)
	local teal = Color3.fromRGB(120, 200, 220)
	local body = Build.part(folder, { Name = "VanBody", Size = Vector3.new(14, 7, 7), CFrame = at(0, 4.5, 4), Color = cream })
	-- two-tone paint with rust and grime (our own texture), stretched over each long side
	Build.texture(body, "van_side", 14, 7, { Enum.NormalId.Front, Enum.NormalId.Back })
	Build.part(folder, {
		Name = "VanRoof",
		Size = Vector3.new(14.4, 0.5, 7.4),
		CFrame = at(0, 8.25, 4),
		Color = teal,
		Material = Enum.Material.Metal,
	})
	-- chrome trim line, bumpers and lights so it looks like a real van
	local chrome = Color3.fromRGB(200, 205, 210)
	Build.part(folder, { Name = "Trim", Size = Vector3.new(14.2, 0.3, 0.1), CFrame = at(0, 1.6, 7.56), Color = chrome, Material = Enum.Material.Metal })
	Build.part(folder, { Name = "BumperFront", Size = Vector3.new(0.5, 0.7, 7.2), CFrame = at(10.3, 1.4, 4), Color = chrome, Material = Enum.Material.Metal })
	Build.part(folder, { Name = "BumperBack", Size = Vector3.new(0.5, 0.7, 7.2), CFrame = at(-7.2, 1.4, 4), Color = chrome, Material = Enum.Material.Metal })
	for _, z in { 1.6, 6.4 } do
		Build.part(folder, { Name = "Headlight", shape = "Ball", Size = Vector3.new(0.9, 0.9, 0.9), CFrame = at(10.25, 2.4, z), Color = Color3.fromRGB(255, 250, 210), Material = Enum.Material.Neon })
	end
	for _, z in { 0.9, 7.1 } do
		Build.part(folder, { Name = "TailLight", Size = Vector3.new(0.2, 0.8, 0.6), CFrame = at(-7.05, 2.6, z), Color = Color3.fromRGB(230, 50, 50), Material = Enum.Material.Neon })
	end
	glowAtNight(Build.part(folder, {
		Name = "CabWindow",
		Size = Vector3.new(2.2, 1.8, 0.1),
		CFrame = at(8.6, 4.6, 7.31),
		Color = Color3.fromRGB(170, 220, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.3,
	}))
	Build.part(folder, {
		Name = "Exhaust",
		shape = "Cylinder",
		Size = Vector3.new(1, 0.35, 0.35),
		CFrame = at(-7.4, 0.9, 1.5),
		Color = Color3.fromRGB(90, 90, 95),
		Material = Enum.Material.Metal,
	})
	Build.part(folder, { Name = "VanCab", Size = Vector3.new(3, 5, 6.6), CFrame = at(8.5, 3.5, 4), Color = teal })
	Build.part(folder, {
		Name = "Windscreen",
		Size = Vector3.new(0.2, 2, 5.6),
		CFrame = at(10.05, 4.5, 4),
		Color = Color3.fromRGB(170, 220, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.3,
	})
	for _, w in { { -4.5, 0.4 }, { -4.5, 7.6 }, { 7.5, 0.4 }, { 7.5, 7.6 } } do
		Build.part(folder, {
			Name = "Wheel",
			shape = "Cylinder",
			Size = Vector3.new(0.8, 2.2, 2.2),
			CFrame = at(w[1], 1.1, w[2]) * CFrame.Angles(0, math.pi / 2, 0),
			Color = Color3.fromRGB(40, 40, 40),
			Material = Enum.Material.Rubber,
		})
		local outward = if w[2] > 4 then 0.45 else -0.45
		Build.part(folder, {
			Name = "Hubcap",
			shape = "Cylinder",
			Size = Vector3.new(0.1, 1.1, 1.1),
			CFrame = at(w[1], 1.1, w[2] + outward) * CFrame.Angles(0, math.pi / 2, 0),
			Color = chrome,
			Material = Enum.Material.Metal,
		})
	end
	-- (the rust patches are painted into the van_side texture now)
	local _ = rust
	tileHatch(Build.part(folder, {
		Name = "Hatch",
		Size = Vector3.new(8, 3.5, 0.1),
		CFrame = at(0, 5, 7.55),
		Color = Color3.fromRGB(60, 45, 40),
	}))
	poster(folder, at, "poster_fresh", -5.6, 4.6, 7.58, 2, 2.67)
	poster(folder, at, "poster_prices", 5.5, 4.8, 7.58, 2.6, 1.95)
	openSign(folder, at, 5.5, 6.75, 7.6)
	Build.part(folder, {
		Name = "Awning",
		Size = Vector3.new(9, 0.3, 2.4),
		CFrame = at(0, 7.2, 8.6) * CFrame.Angles(math.rad(-15), 0, 0),
		Color = Color3.fromRGB(230, 70, 70),
		CanCollide = false,
	})
	counter(folder, at, 8)
end

local function kiosk(folder: Instance, at: At)
	local blue = Color3.fromRGB(70, 150, 230)
	-- body: 20 wide, 10 deep, 9.5 tall, front at z = 7.5
	local body = Build.part(folder, {
		Name = "Body",
		Size = Vector3.new(20, 9.5, 10),
		CFrame = at(0, 4.75, 2.5),
		Color = WHITE,
		Material = Enum.Material.WoodPlanks,
	})
	Build.texture(body, "planks", 8, 8)
	Build.part(folder, {
		Name = "Base",
		Size = Vector3.new(20.4, 1.5, 10.4),
		CFrame = at(0, 0.75, 2.5),
		Color = blue,
		Material = Enum.Material.Slate,
	})
	Build.part(folder, { Name = "Roof", Size = Vector3.new(21, 0.5, 11), CFrame = at(0, 9.75, 2.5), Color = blue })
	-- a little scalloped trim under the roof edge, seaside-pier style
	for i = 0, 9 do
		Build.part(folder, {
			Name = "Scallop",
			shape = "Ball",
			Size = Vector3.new(0.8, 0.8, 0.8),
			CFrame = at(-9.45 + i * 2.1, 9.4, 7.55),
			Color = if i % 2 == 0 then blue else WHITE,
			CanCollide = false,
		})
	end
	-- side door with a porthole window
	Build.part(folder, { Name = "SideDoor", Size = Vector3.new(0.2, 7, 3.4), CFrame = at(-10.05, 3.5 + 1.5, 1), Color = blue, Material = Enum.Material.WoodPlanks })
	glowAtNight(Build.part(folder, {
		Name = "Porthole",
		shape = "Cylinder",
		Size = Vector3.new(0.3, 1.4, 1.4),
		CFrame = at(-10.15, 6, 1),
		Color = Color3.fromRGB(170, 220, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.2,
	}))
	-- rolled-up shutter above the hatch
	Build.part(folder, {
		Name = "Shutter",
		shape = "Cylinder",
		Size = Vector3.new(14.2, 0.7, 0.7),
		CFrame = at(0, 7.4, 7.75),
		Color = Color3.fromRGB(180, 185, 190),
		Material = Enum.Material.Metal,
	})
	-- corner posts
	for _, x in { -10, 10 } do
		Build.part(folder, {
			Name = "Post",
			Size = Vector3.new(0.8, 9.5, 0.8),
			CFrame = at(x, 4.75, 7.5),
			Color = blue,
			Material = Enum.Material.Wood,
		})
	end
	tileHatch(Build.part(folder, {
		Name = "Hatch",
		Size = Vector3.new(14, 3.8, 0.1),
		CFrame = at(0, 5.3, 7.55),
		Color = Color3.fromRGB(60, 45, 40),
	}))
	poster(folder, at, "poster_fresh", -8.45, 4.4, 7.58, 2, 2.67)
	poster(folder, at, "poster_prices", 8.45, 4.6, 7.58, 2, 1.5)
	openSign(folder, at, -8.45, 6.6, 7.6)
	stripes(folder, at, 16, 7.9, 8.8, Color3.fromRGB(230, 70, 70), WHITE)
	-- side window
	glowAtNight(Build.part(folder, {
		Name = "SideWindow",
		Size = Vector3.new(0.1, 3, 5),
		CFrame = at(10.05, 5.5, 2.5),
		Color = Color3.fromRGB(170, 220, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.3,
	}))
	counter(folder, at, 14)
end

local function shop(folder: Instance, at: At)
	local brick = Color3.fromRGB(190, 85, 70)
	local cream = Color3.fromRGB(250, 240, 215)
	local navy = Color3.fromRGB(30, 60, 120)
	local glass = Color3.fromRGB(170, 220, 255)
	-- body: 24 wide, 11.5 deep, 15 tall, front at z = 7.5
	local body = Build.part(folder, {
		Name = "Body",
		Size = Vector3.new(24, 15, 11.5),
		CFrame = at(0, 7.5, 1.75),
		Color = brick,
		Material = Enum.Material.Brick,
	})
	Build.texture(body, "brick", 8, 8)
	Build.part(folder, {
		Name = "Parapet",
		Size = Vector3.new(25, 1, 12.5),
		CFrame = at(0, 15, 1.75),
		Color = cream,
		Material = Enum.Material.Limestone,
	})
	-- shopfront panel, with cream pillars and a cornice like a proper old chippy
	Build.part(folder, {
		Name = "Shopfront",
		Size = Vector3.new(24, 7.5, 0.3),
		CFrame = at(0, 3.75, 7.6),
		Color = navy,
		Material = Enum.Material.WoodPlanks,
	})
	for _, x in { -11.6, 11.6 } do
		Build.part(folder, {
			Name = "Pillar",
			Size = Vector3.new(1, 7.8, 0.7),
			CFrame = at(x, 3.9, 7.85),
			Color = cream,
			Material = Enum.Material.Limestone,
		})
	end
	Build.part(folder, {
		Name = "Cornice",
		Size = Vector3.new(25, 0.6, 0.9),
		CFrame = at(0, 7.65, 7.9),
		Color = cream,
		Material = Enum.Material.Limestone,
	})
	Build.part(folder, {
		Name = "Doorstep",
		Size = Vector3.new(12, 0.4, 1.2),
		CFrame = at(0, 0.2, 8.3),
		Color = Color3.fromRGB(150, 150, 155),
		Material = Enum.Material.Slate,
	})
	-- drainpipe down the side
	Build.part(folder, {
		Name = "Drainpipe",
		shape = "Cylinder",
		Size = Vector3.new(15, 0.4, 0.4),
		CFrame = at(12.3, 7.5, 7) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(40, 40, 45),
		Material = Enum.Material.Metal,
	})
	tileHatch(Build.part(folder, {
		Name = "Hatch",
		Size = Vector3.new(10, 3.8, 0.1),
		CFrame = at(0, 5.3, 7.8),
		Color = Color3.fromRGB(60, 45, 40),
	}))
	-- posters stuck inside the shop windows
	poster(folder, at, "poster_fresh", -9.9, 4.1, 7.88, 1.8, 2.4)
	poster(folder, at, "poster_prices", 9.7, 4.3, 7.88, 2.4, 1.8)
	openSign(folder, at, -8.3, 5.85, 7.9)
	for _, x in { -8.5, 8.5 } do
		Build.part(folder, {
			Name = "Window",
			Size = Vector3.new(5, 4.5, 0.1),
			CFrame = at(x, 4.2, 7.8),
			Color = glass,
			Material = Enum.Material.Glass,
			Transparency = 0.25,
		})
	end
	-- upstairs windows with white frames
	for _, x in { -7, 0, 7 } do
		Build.part(folder, { Name = "Frame", Size = Vector3.new(3.4, 3.4, 0.2), CFrame = at(x, 11, 7.55), Color = cream })
		Build.part(folder, { Name = "Sill", Size = Vector3.new(3.8, 0.3, 0.6), CFrame = at(x, 9.2, 7.75), Color = cream, Material = Enum.Material.Limestone })
		glowAtNight(Build.part(folder, {
			Name = "UpWindow",
			Size = Vector3.new(2.8, 2.8, 0.1),
			CFrame = at(x, 11, 7.7),
			Color = glass,
			Material = Enum.Material.Glass,
			Transparency = 0.2,
		}))
	end
	stripes(folder, at, 24, 8, 8.9, navy, WHITE)
	-- chimney with a puff of smoke
	Build.texture(Build.part(folder, {
		Name = "Chimney",
		Size = Vector3.new(2, 4, 2),
		CFrame = at(-8, 17, -1),
		Color = brick,
		Material = Enum.Material.Brick,
	}), "brick", 8, 8)
	local smoke = Instance.new("Smoke")
	smoke.Size = 2
	smoke.RiseVelocity = 3
	smoke.Opacity = 0.15
	smoke.Color = Color3.fromRGB(230, 230, 230)
	smoke.Parent = folder:FindFirstChild("Chimney")
	counter(folder, at, 16)
end

local builders: { [string]: (Instance, At) -> () } = {
	Van = van,
	Kiosk = kiosk,
	Shop = shop,
}

function Buildings.build(parent: Instance, at: At, stage: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Building_" .. stage
	local builder = builders[stage] or van
	builder(folder, at)
	folder.Parent = parent
	return folder
end

return Buildings
