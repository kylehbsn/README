--!strict
-- What each upgrade looks like once bought. Positions are in plot space:
-- the van sits at the middle, serving hatch facing +Z (towards the sea).
-- Upgrades with no builder yet get a simple labelled crate.

local Build = require(script.Parent.Build)

type At = (x: number, y: number, z: number) -> CFrame
type Builder = (folder: Instance, at: At) -> ()

local STEEL = Color3.fromRGB(190, 195, 205)
local OIL = Color3.fromRGB(255, 200, 60)

local function fryer(folder: Instance, at: At, x: number, z: number, colour: Color3, sparkly: boolean)
	Build.part(folder, { Name = "FryerBody", Size = Vector3.new(4, 3.5, 3), CFrame = at(x, 1.75, z), Color = colour })
	Build.part(folder, {
		Name = "Oil",
		Size = Vector3.new(3.2, 0.2, 2.2),
		CFrame = at(x, 3.55, z),
		Color = OIL,
		Material = Enum.Material.Neon,
	})
	-- chip basket handle
	Build.part(folder, { Name = "Handle", Size = Vector3.new(0.3, 0.3, 2), CFrame = at(x, 4, z + 1.6), Color = STEEL })
	local steam = Instance.new("ParticleEmitter")
	steam.Rate = 4
	steam.Lifetime = NumberRange.new(1, 1.6)
	steam.Speed = NumberRange.new(2, 3)
	steam.Size = NumberSequence.new(0.6, 1.6)
	steam.Transparency = NumberSequence.new(0.4, 1)
	steam.Color = ColorSequence.new(Color3.new(1, 1, 1))
	steam.LightEmission = 0.2
	steam.Parent = folder:FindFirstChild("Oil")
	if sparkly then
		local s = Instance.new("Sparkles")
		s.SparkleColor = Color3.fromRGB(255, 240, 120)
		s.Parent = folder:FindFirstChild("FryerBody")
	end
end

local function person(folder: Instance, at: At, x: number, z: number, shirt: Color3, name: string)
	Build.part(folder, { Name = "Legs", Size = Vector3.new(2, 2, 1), CFrame = at(x, 1, z), Color = Color3.fromRGB(50, 60, 90) })
	Build.part(folder, { Name = "Body", Size = Vector3.new(2.4, 2.2, 1.2), CFrame = at(x, 3.1, z), Color = shirt })
	Build.part(folder, {
		Name = "Apron",
		Size = Vector3.new(1.8, 2, 0.1),
		CFrame = at(x, 2.9, z + 0.65),
		Color = Color3.new(1, 1, 1),
	})
	local head = Build.part(folder, {
		Name = "Head",
		shape = "Ball",
		Size = Vector3.new(1.8, 1.8, 1.8),
		CFrame = at(x, 5.1, z),
		Color = Color3.fromRGB(240, 195, 160),
	})
	Build.part(folder, {
		Name = "Hat",
		Size = Vector3.new(1.9, 0.6, 1.9),
		CFrame = at(x, 6, z),
		Color = Color3.new(1, 1, 1),
	})
	local tag = Build.billboard(head, name, 2.2, 5, 1.4)
	tag.TextColor3 = Color3.fromRGB(255, 240, 200)
end

local function fish(folder: Instance, at: At, x: number, y: number, z: number, scale: number, colour: Color3)
	Build.part(folder, {
		Name = "FishBody",
		shape = "Ball",
		Size = Vector3.new(4, 2, 1) * scale,
		CFrame = at(x, y, z),
		Color = colour,
	})
	Build.part(folder, {
		Name = "FishTail",
		shape = "Wedge",
		Size = Vector3.new(0.6, 1.8, 1.4) * scale,
		CFrame = at(x + 2.4 * scale, y, z) * CFrame.Angles(0, math.pi / 2, 0),
		Color = colour,
	})
	Build.part(folder, {
		Name = "FishEye",
		shape = "Ball",
		Size = Vector3.new(0.4, 0.4, 0.4) * scale,
		CFrame = at(x - 1.3 * scale, y + 0.3 * scale, z + 0.45 * scale),
		Color = Color3.new(0, 0, 0),
	})
end

local builders: { [string]: Builder } = {
	fryer1 = function(folder, at)
		fryer(folder, at, -12, 4, Color3.fromRGB(150, 150, 150), false)
	end,
	fryer2 = function(folder, at)
		fryer(folder, at, -12, -1.5, Color3.fromRGB(255, 120, 170), true)
	end,
	shakers = function(folder, at)
		Build.part(folder, {
			Name = "Salt",
			shape = "Cylinder",
			Size = Vector3.new(0.9, 0.5, 0.5),
			CFrame = at(-1.5, 4.5, 8.8) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.new(1, 1, 1),
		})
		Build.part(folder, {
			Name = "Vinegar",
			shape = "Cylinder",
			Size = Vector3.new(1.4, 0.5, 0.5),
			CFrame = at(-0.6, 4.75, 8.8) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(150, 80, 40),
			Transparency = 0.2,
		})
	end,
	cod = function(folder, at)
		fish(folder, at, 2, 11.2, 4, 1.2, Color3.fromRGB(230, 160, 60))
	end,
	sausage = function(folder, at)
		Build.part(folder, {
			Name = "Sausage",
			shape = "Cylinder",
			Size = Vector3.new(3, 0.8, 0.8),
			CFrame = at(-4, 11, 4) * CFrame.Angles(0, 0, math.rad(20)),
			Color = Color3.fromRGB(190, 95, 60),
		})
	end,
	vansign = function(folder, at)
		local board = Build.part(folder, {
			Name = "Sign",
			Size = Vector3.new(12, 2.4, 0.4),
			CFrame = at(0, 10.2, 7.2),
			Color = Color3.fromRGB(30, 90, 170),
		})
		Build.label(board, Enum.NormalId.Front, "COD ALMIGHTY", Color3.fromRGB(255, 230, 90))
		-- Front face of a part is -Z, so face the sign towards the sea
		board.CFrame = board.CFrame * CFrame.Angles(0, math.pi, 0)
	end,
	deckchairs = function(folder, at)
		local stripes = { Color3.fromRGB(240, 70, 70), Color3.fromRGB(70, 130, 240), Color3.fromRGB(70, 190, 110) }
		for i, pos in { { 15, 1 }, { 19, -3 }, { 15, -7 } } do
			local x, z = pos[1], pos[2]
			Build.part(folder, {
				Name = "ChairSeat",
				Size = Vector3.new(2.4, 0.3, 2.2),
				CFrame = at(x, 1.2, z),
				Color = stripes[i],
			})
			Build.part(folder, {
				Name = "ChairBack",
				Size = Vector3.new(2.4, 2.6, 0.3),
				CFrame = at(x, 2.2, z - 1.2) * CFrame.Angles(math.rad(-25), 0, 0),
				Color = stripes[i],
			})
			Build.part(folder, {
				Name = "ChairFrame",
				Size = Vector3.new(2.6, 1.1, 0.2),
				CFrame = at(x, 0.55, z + 0.9),
				Color = Color3.fromRGB(170, 120, 70),
			})
		end
	end,
	dave = function(folder, at)
		person(folder, at, -9.5, 8, Color3.fromRGB(60, 160, 220), "Dave")
	end,
	bunting = function(folder, at)
		local colours = {
			Color3.fromRGB(255, 90, 90),
			Color3.fromRGB(255, 220, 80),
			Color3.fromRGB(90, 180, 255),
			Color3.fromRGB(120, 220, 120),
		}
		for side = -1, 1, 2 do
			Build.part(folder, {
				Name = "Pole",
				Size = Vector3.new(0.5, 12, 0.5),
				CFrame = at(side * 11, 6, 16),
				Color = Color3.new(1, 1, 1),
			})
		end
		for i = 0, 9 do
			local x = -10 + i * 2.2
			local sag = math.sin((i + 0.5) / 10 * math.pi) * 1.2
			Build.part(folder, {
				Name = "Flag",
				Size = Vector3.new(0.1, 1, 1),
				CFrame = at(x, 11 - sag, 16) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 4, 0, 0),
				Color = colours[(i % #colours) + 1],
				CanCollide = false,
			})
		end
	end,
	kiosk = function(folder, at)
		-- Milestone 1: the Kiosk itself arrives in milestone 2
		local board = Build.part(folder, {
			Name = "ComingSoon",
			Size = Vector3.new(10, 4, 0.4),
			CFrame = at(0, 3, -17) * CFrame.Angles(0, math.pi, 0),
			Color = Color3.fromRGB(255, 210, 60),
		})
		Build.label(board, Enum.NormalId.Front, "KIOSK UNDER CONSTRUCTION\nMind the cones!", Color3.fromRGB(40, 40, 40))
		for i = -1, 1 do
			Build.part(folder, {
				Name = "Cone",
				shape = "Cylinder",
				Size = Vector3.new(1.6, 1, 1),
				CFrame = at(i * 4, 0.8, -15) * CFrame.Angles(0, 0, math.pi / 2),
				Color = Color3.fromRGB(255, 130, 30),
			})
		end
	end,
}

local UpgradeVisuals = {}

local CRATE_SPOTS = {
	{ -18, -6 },
	{ -18, -12 },
	{ 18, -12 },
	{ -6, -2 },
	{ 6, -2 },
}

-- Build the look for one upgrade inside its own folder.
function UpgradeVisuals.build(parent: Instance, plotCF: CFrame, id: string, name: string, index: number): Folder
	local folder = Instance.new("Folder")
	folder.Name = id
	local function at(x: number, y: number, z: number): CFrame
		return plotCF * CFrame.new(x, y, z)
	end
	local builder = builders[id]
	if builder then
		builder(folder, at)
	else
		local spot = CRATE_SPOTS[(index % #CRATE_SPOTS) + 1]
		local crate = Build.part(folder, {
			Name = "Crate",
			Size = Vector3.new(3, 3, 3),
			CFrame = at(spot[1], 1.5, spot[2]),
			Color = Color3.fromRGB(200, 150, 90),
			Material = Enum.Material.WoodPlanks,
		})
		Build.billboard(crate, name, 3, 6, 1.5)
	end
	folder.Parent = parent
	return folder
end

return UpgradeVisuals
