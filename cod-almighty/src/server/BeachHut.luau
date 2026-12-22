--!strict
-- A proper painted timber beach hut, about 2 m wide and 2.3 m to the eaves
-- (1 stud ≈ 0.33 m). Built facing -Z (towards the promenade, where people
-- see it from).
--
-- Every hut has: concrete pads and a raised timber floor, a small front deck
-- with a step, board walls with white corner boards, framed double doors
-- with strap hinges, knobs and a padlocked hasp, a gable with a vent and the
-- hut's number, a felt roof with white bargeboards, a ridge and a finial, and
-- a gutter with a downpipe. Huts vary in colour, door colour, roof felt,
-- windows and whether their owners are in (doors open, a deckchair out, the
-- inside fitted out with a shelf, a fold-down table and a kettle).

local Build = require(script.Parent.Build)

local BeachHut = {}

-- soft heritage paints, not toy-box primaries
local WALLS = {
	Color3.fromRGB(240, 150, 160), -- rose
	Color3.fromRGB(130, 190, 225), -- sky
	Color3.fromRGB(245, 215, 120), -- primrose
	Color3.fromRGB(150, 200, 150), -- sage
	Color3.fromRGB(175, 160, 215), -- lavender
	Color3.fromRGB(245, 175, 120), -- apricot
	Color3.fromRGB(110, 175, 170), -- sea green
	Color3.fromRGB(235, 235, 225), -- white with coloured doors
}
local DOORS = {
	Color3.fromRGB(250, 250, 245),
	Color3.fromRGB(40, 80, 140),
	Color3.fromRGB(200, 60, 60),
	Color3.fromRGB(60, 120, 90),
}
local FELT = { Color3.fromRGB(60, 65, 70), Color3.fromRGB(70, 85, 75), Color3.fromRGB(85, 60, 55) }
local WHITE = Color3.fromRGB(248, 248, 242)
local CONCRETE = Color3.fromRGB(170, 168, 160)
local TIMBER = Color3.fromRGB(150, 115, 80)
local IRON = Color3.fromRGB(35, 35, 38)
local BRASS = Color3.fromRGB(200, 165, 80)

-- sizes (local space: x across, y up from the sand, z front (-) to back (+))
local W, D = 6, 6 -- walls
local FLOOR = 0.7 -- floor top above the sand
local EAVES = FLOOR + 6.8
local RISE = 2.2 -- eaves to ridge
local DECK = 1.6 -- front deck depth
local DOOR_W, DOOR_H = 2.8, 5.4
local T = 0.25 -- wall thickness

-- decorative parts: no collisions, touches, queries or shadows
local function trim(parent: Instance, props: Build.PartProps): BasePart
	local p = Build.part(parent, props)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	if p.Size.Magnitude < 2.5 then
		p.CastShadow = false
	end
	return p
end
local function solid(parent: Instance, props: Build.PartProps): BasePart
	local p = Build.part(parent, props)
	p.CanTouch = false
	return p
end

function BeachHut.build(parent: Instance, ground: Vector3, index: number): Model
	local r = Random.new(index * 7919)
	local wall = WALLS[(index - 1) % #WALLS + 1]
	local door = if wall == WALLS[8] then DOORS[2 + (index % 3)] else DOORS[if r:NextNumber() < 0.6 then 1 else r:NextInteger(2, #DOORS)]
	local felt = FELT[r:NextInteger(1, #FELT)]
	local open = index % 3 == 1 -- about one in three is in use today
	-- 0: none, 1: one side, 2: both sides (open doors fold back over them)
	local windows = if open then 0 else r:NextInteger(0, 2)

	local model = Instance.new("Model")
	model.Name = "BeachHut"
	model.Parent = parent
	local base = CFrame.new(ground)
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end

	-- foundations: concrete pads under a timber bearer frame and the floor
	for _, x in { -W / 2 + 0.4, W / 2 - 0.4 } do
		for _, z in { -D / 2 - DECK + 0.4, 0, D / 2 - 0.4 } do
			trim(model, { Name = "HutPad", Size = Vector3.new(0.8, 0.35, 0.8), CFrame = at(x, 0.12, z), Color = CONCRETE, Material = Enum.Material.Concrete })
		end
	end
	solid(model, { Name = "HutBearer", Size = Vector3.new(W, 0.2, D + DECK), CFrame = at(0, 0.4, -DECK / 2), Color = TIMBER:Lerp(Color3.new(0, 0, 0), 0.3), Material = Enum.Material.Wood })
	local deck = solid(model, { Name = "HutDeck", Size = Vector3.new(W, 0.2, DECK), CFrame = at(0, FLOOR - 0.1, -D / 2 - DECK / 2), Color = TIMBER, Material = Enum.Material.WoodPlanks })
	Build.texture(deck, "planks", 2, 2, { Enum.NormalId.Top }, TIMBER)
	solid(model, { Name = "HutStep", Size = Vector3.new(2.4, 0.35, 0.8), CFrame = at(0, 0.18, -D / 2 - DECK - 0.4), Color = TIMBER, Material = Enum.Material.WoodPlanks })

	-- walls: hollow, so open huts can be looked (and stepped) into
	local inner = wall:Lerp(WHITE, 0.55)
	local function wallSlab(name: string, size: Vector3, cf: CFrame, faces: { Enum.NormalId })
		local p = solid(model, { Name = name, Size = size, CFrame = cf, Color = wall, Material = Enum.Material.WoodPlanks })
		Build.texture(p, "planks", 7, 2.4, faces, wall) -- long weatherboards
		Build.grime(p, faces, 0.18)
		return p
	end
	local wallH = EAVES - FLOOR
	local midY = FLOOR + wallH / 2
	wallSlab("HutWall", Vector3.new(W, wallH, T), at(0, midY, D / 2 - T / 2), { Enum.NormalId.Back })
	for _, s in { -1, 1 } do
		wallSlab("HutWall", Vector3.new(T, wallH, D - 2 * T), at(s * (W / 2 - T / 2), midY, 0), { if s < 0 then Enum.NormalId.Left else Enum.NormalId.Right })
	end
	-- front: either side of the doorway, and a lintel over it
	local side = (W - DOOR_W) / 2
	for _, s in { -1, 1 } do
		wallSlab("HutWall", Vector3.new(side, wallH, T), at(s * (DOOR_W / 2 + side / 2), midY, -D / 2 + T / 2), { Enum.NormalId.Front })
	end
	wallSlab("HutWall", Vector3.new(DOOR_W, EAVES - (FLOOR + DOOR_H), T), at(0, (FLOOR + DOOR_H + EAVES) / 2, -D / 2 + T / 2), { Enum.NormalId.Front })
	-- inside: a painted lining, floor and ceiling
	solid(model, { Name = "HutFloor", Size = Vector3.new(W - 2 * T, 0.2, D - 2 * T), CFrame = at(0, FLOOR - 0.1, 0), Color = TIMBER:Lerp(WHITE, 0.2), Material = Enum.Material.WoodPlanks })
	trim(model, { Name = "HutCeiling", Size = Vector3.new(W - 2 * T, 0.1, D - 2 * T), CFrame = at(0, EAVES - 0.05, 0), Color = inner, Material = Enum.Material.WoodPlanks })
	trim(model, { Name = "HutLining", Size = Vector3.new(W - 2 * T - 0.02, wallH - 0.2, 0.05), CFrame = at(0, midY, D / 2 - T - 0.03), Color = inner, Material = Enum.Material.WoodPlanks })

	-- white corner boards and a skirting board
	for _, x in { -W / 2, W / 2 } do
		for _, z in { -D / 2, D / 2 } do
			trim(model, { Name = "HutCornerBoard", Size = Vector3.new(0.32, wallH + 0.1, 0.32), CFrame = at(x, midY, z), Color = WHITE, Material = Enum.Material.Wood })
		end
	end
	trim(model, { Name = "HutSkirting", Size = Vector3.new(W + 0.1, 0.35, 0.08), CFrame = at(0, FLOOR + 0.17, D / 2 + 0.04), Color = WHITE, Material = Enum.Material.Wood })
	for _, s in { -1, 1 } do
		trim(model, { Name = "HutSkirting", Size = Vector3.new(0.08, 0.35, D), CFrame = at(s * (W / 2 + 0.04), FLOOR + 0.17, 0), Color = WHITE, Material = Enum.Material.Wood })
	end

	-- the door frame and the two ledged doors on strap hinges
	local frameZ = -D / 2 - 0.06
	for _, s in { -1, 1 } do
		trim(model, { Name = "HutDoorFrame", Size = Vector3.new(0.22, DOOR_H + 0.2, 0.14), CFrame = at(s * (DOOR_W / 2 + 0.08), FLOOR + (DOOR_H + 0.2) / 2, frameZ), Color = WHITE, Material = Enum.Material.Wood })
	end
	trim(model, { Name = "HutDoorFrame", Size = Vector3.new(DOOR_W + 0.4, 0.22, 0.14), CFrame = at(0, FLOOR + DOOR_H + 0.1, frameZ), Color = WHITE, Material = Enum.Material.Wood })
	local leafW = DOOR_W / 2 - 0.02
	for _, s in { -1, 1 } do
		-- each leaf hangs from its outer edge; open ones swing back flat
		-- against the front wall
		local hinge = at(s * DOOR_W / 2, FLOOR, -D / 2 - 0.08)
		local swing = if open then CFrame.Angles(0, s * math.rad(-172), 0) else CFrame.identity
		local leafCF = hinge * swing * CFrame.new(-s * leafW / 2, DOOR_H / 2, if open then 0.1 else 0)
		local leaf = solid(model, { Name = "HutDoor", Size = Vector3.new(leafW, DOOR_H - 0.06, 0.12), CFrame = leafCF, Color = door, Material = Enum.Material.WoodPlanks })
		Build.texture(leaf, "planks", 1.2, 3, { Enum.NormalId.Front, Enum.NormalId.Back }, door)
		local face = if open then 0.08 else -0.08
		for _, ry in { -DOOR_H / 2 + 0.6, 0, DOOR_H / 2 - 0.6 } do
			trim(model, { Name = "HutDoorLedge", Size = Vector3.new(leafW - 0.15, 0.3, 0.05), CFrame = leafCF * CFrame.new(0, ry, face), Color = door:Lerp(Color3.new(0, 0, 0), 0.08), Material = Enum.Material.Wood })
		end
		for _, ry in { -DOOR_H / 2 + 0.8, DOOR_H / 2 - 0.8 } do
			trim(model, { Name = "HutHinge", Size = Vector3.new(0.9, 0.12, 0.04), CFrame = leafCF * CFrame.new(s * (leafW / 2 - 0.45), ry, face * 1.6), Color = IRON, Material = Enum.Material.Metal })
		end
		trim(model, { Name = "HutDoorKnob", shape = "Ball", Size = Vector3.new(0.16, 0.16, 0.16), CFrame = leafCF * CFrame.new(-s * (leafW / 2 - 0.25), 0.2, face * 2), Color = BRASS, Material = Enum.Material.Metal })
	end
	if not open then
		trim(model, { Name = "HutHasp", Size = Vector3.new(0.6, 0.14, 0.04), CFrame = at(0, FLOOR + DOOR_H / 2 + 0.6, -D / 2 - 0.17), Color = IRON, Material = Enum.Material.Metal })
		trim(model, { Name = "HutPadlock", Size = Vector3.new(0.22, 0.28, 0.1), CFrame = at(0, FLOOR + DOOR_H / 2 + 0.42, -D / 2 - 0.2), Color = BRASS, Material = Enum.Material.Metal })
	end

	-- small four-pane windows either side of the doors
	local function window(x: number)
		local y = FLOOR + 4.1
		trim(model, { Name = "HutWindowFrame", Size = Vector3.new(1.1, 1.4, 0.1), CFrame = at(x, y, -D / 2 - 0.04), Color = WHITE, Material = Enum.Material.Wood })
		trim(model, { Name = "HutWindowGlass", Size = Vector3.new(0.85, 1.15, 0.05), CFrame = at(x, y, -D / 2 - 0.1), Color = Color3.fromRGB(150, 185, 205), Material = Enum.Material.Glass, Transparency = 0.25, Reflectance = 0.15 })
		trim(model, { Name = "HutGlazingBar", Size = Vector3.new(0.06, 1.15, 0.04), CFrame = at(x, y, -D / 2 - 0.13), Color = WHITE, Material = Enum.Material.Wood })
		trim(model, { Name = "HutGlazingBar", Size = Vector3.new(0.85, 0.06, 0.04), CFrame = at(x, y, -D / 2 - 0.13), Color = WHITE, Material = Enum.Material.Wood })
		trim(model, { Name = "HutSill", Size = Vector3.new(1.3, 0.12, 0.3), CFrame = at(x, y - 0.76, -D / 2 - 0.12), Color = WHITE, Material = Enum.Material.Wood })
	end
	if windows >= 1 then
		window(-(DOOR_W / 2 + side / 2))
	end
	if windows >= 2 then
		window(DOOR_W / 2 + side / 2)
	end

	-- gables front and back (two wedges each), with a vent and the number
	local slope = math.sqrt((W / 2) ^ 2 + RISE ^ 2)
	local pitch = math.atan2(RISE, W / 2)
	for _, z in { -D / 2 + T / 2, D / 2 - T / 2 } do
		for _, s in { -1, 1 } do
			local g = solid(model, { Name = "HutGable", shape = "Wedge", Size = Vector3.new(T, RISE, W / 2), CFrame = at(s * W / 4, EAVES + RISE / 2, z) * CFrame.Angles(0, -s * math.pi / 2, 0), Color = wall, Material = Enum.Material.WoodPlanks })
			Build.texture(g, "planks", 7, 2.4, { Enum.NormalId.Left, Enum.NormalId.Right }, wall)
		end
	end
	trim(model, { Name = "HutVent", Size = Vector3.new(0.7, 0.45, 0.06), CFrame = at(0, EAVES + 1.25, -D / 2 - 0.03), Color = IRON, Material = Enum.Material.Metal })
	local plate = trim(model, { Name = "HutNumber", Size = Vector3.new(0.8, 0.55, 0.05), CFrame = at(0, EAVES + 0.45, -D / 2 - 0.03), Color = WHITE })
	Build.label(plate, Enum.NormalId.Front, tostring(index), Color3.fromRGB(30, 50, 90))

	-- the roof: two felted slopes with overhangs, a ridge, bargeboards and
	-- a finial at the front apex
	local over, overFB = 0.45, 0.55
	for _, s in { -1, 1 } do
		local cf = at(s * (W / 4 + over / 2 * math.cos(pitch)), EAVES + RISE / 2 - over / 2 * math.sin(pitch) + 0.15, 0) * CFrame.Angles(0, 0, -s * pitch)
		local slab = solid(model, { Name = "HutRoof", Size = Vector3.new(slope + over, 0.2, D + 2 * overFB), CFrame = cf, Color = felt, Material = Enum.Material.Fabric })
		Build.grime(slab, { Enum.NormalId.Top }, 0.2)
		-- bargeboards along both gable edges
		for _, z in { -D / 2 - overFB + 0.06, D / 2 + overFB - 0.06 } do
			trim(model, { Name = "HutBargeboard", Size = Vector3.new(slope + over, 0.45, 0.12), CFrame = cf * CFrame.new(0, -0.18, z), Color = WHITE, Material = Enum.Material.Wood })
		end
		-- a fascia and a half-round gutter along the eaves
		local eave = cf * CFrame.new(s * (slope + over) / 2, 0, 0)
		trim(model, { Name = "HutFascia", Size = Vector3.new(0.1, 0.4, D + 2 * overFB), CFrame = eave * CFrame.new(0, -0.15, 0), Color = WHITE, Material = Enum.Material.Wood })
		if s == 1 then
			local gx = eave.Position + base:VectorToWorldSpace(Vector3.new(0.12, -0.32, 0))
			trim(model, { Name = "HutGutter", shape = "Cylinder", Size = Vector3.new(D + 2 * overFB, 0.28, 0.28), CFrame = CFrame.new(gx) * base.Rotation * CFrame.Angles(0, math.pi / 2, 0), Color = IRON, Material = Enum.Material.Metal })
			local top = gx + base:VectorToWorldSpace(Vector3.new(0, -0.1, D / 2 + overFB - 0.25))
			local foot = Vector3.new(top.X, ground.Y + FLOOR + 0.25, top.Z)
			trim(model, { Name = "HutDownpipe", Size = Vector3.new(0.18, top.Y - foot.Y, 0.18), CFrame = CFrame.new((top + foot) / 2) * base.Rotation, Color = IRON, Material = Enum.Material.Metal })
			trim(model, { Name = "HutDownpipeShoe", Size = Vector3.new(0.22, 0.2, 0.4), CFrame = CFrame.new(foot) * base.Rotation * CFrame.new(0, -0.05, 0.1), Color = IRON, Material = Enum.Material.Metal })
			for _, k in { 0.3, 0.7 } do
				trim(model, { Name = "HutPipeClip", Size = Vector3.new(0.24, 0.08, 0.24), CFrame = CFrame.new(foot:Lerp(top, k)) * base.Rotation, Color = IRON, Material = Enum.Material.Metal })
			end
		end
	end
	trim(model, { Name = "HutRidge", Size = Vector3.new(0.45, 0.2, D + 2 * overFB), CFrame = at(0, EAVES + RISE + 0.3, 0), Color = felt:Lerp(Color3.new(0, 0, 0), 0.25), Material = Enum.Material.Fabric })
	trim(model, { Name = "HutFinial", Size = Vector3.new(0.18, 1, 0.18), CFrame = at(0, EAVES + RISE + 0.55, -D / 2 - overFB + 0.06), Color = WHITE, Material = Enum.Material.Wood })

	if open then
		-- someone's in: a shelf of beach things, a fold-down table with a
		-- kettle and two mugs, a windbreak rolled up in the corner, and a
		-- deckchair set out beside it
		local shelfY = FLOOR + 3.6
		trim(model, { Name = "HutShelf", Size = Vector3.new(W - 2 * T - 0.2, 0.12, 0.7), CFrame = at(0, shelfY, D / 2 - T - 0.4), Color = WHITE, Material = Enum.Material.Wood })
		local things = { Color3.fromRGB(230, 80, 70), Color3.fromRGB(80, 150, 220), Color3.fromRGB(250, 210, 70), Color3.fromRGB(110, 190, 120) }
		for k = 0, 3 do
			trim(model, { Name = "HutTin", shape = "Cylinder", Size = Vector3.new(0.6, 0.45, 0.45), CFrame = at(-1.8 + k * 1.1, shelfY + 0.36, D / 2 - T - 0.4) * CFrame.Angles(0, 0, math.pi / 2), Color = things[k + 1], Material = Enum.Material.Metal })
		end
		trim(model, { Name = "HutTable", Size = Vector3.new(2.4, 0.12, 1.2), CFrame = at(0.6, FLOOR + 2.4, D / 2 - T - 0.65), Color = TIMBER:Lerp(WHITE, 0.15), Material = Enum.Material.Wood })
		for _, x in { -0.5, 1.7 } do
			trim(model, { Name = "HutTableLeg", Size = Vector3.new(0.1, 2.35, 0.1), CFrame = at(x, FLOOR + 1.18, D / 2 - T - 0.2), Color = IRON, Material = Enum.Material.Metal })
		end
		trim(model, { Name = "HutKettle", shape = "Cylinder", Size = Vector3.new(0.55, 0.6, 0.6), CFrame = at(1.3, FLOOR + 2.74, D / 2 - T - 0.65) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(190, 195, 200), Material = Enum.Material.Metal })
		for _, x in { 0, 0.45 } do
			trim(model, { Name = "HutMug", shape = "Cylinder", Size = Vector3.new(0.35, 0.28, 0.28), CFrame = at(x, FLOOR + 2.63, D / 2 - T - 0.55) * CFrame.Angles(0, 0, math.pi / 2), Color = WHITE })
		end
		trim(model, { Name = "HutWindbreak", shape = "Cylinder", Size = Vector3.new(4.2, 0.5, 0.5), CFrame = at(-W / 2 + T + 0.4, FLOOR + 2.1, D / 2 - T - 0.4) * CFrame.Angles(0, 0, math.pi / 2 - 0.08), Color = Color3.fromRGB(70, 120, 200), Material = Enum.Material.Fabric })
		-- a deckchair out on the sand beside the hut, facing the sea
		local chair = Instance.new("Model")
		chair.Name = "HutDeckchair"
		chair.Parent = model
		local cc = at(W / 2 + 1.7, 0, 0.5) * CFrame.Angles(0, math.rad(if index % 2 == 0 then 12 else -12), 0)
		local stripe = things[(index % #things) + 1]
		trim(chair, { Name = "DeckchairFrame", Size = Vector3.new(0.12, 2.2, 0.12), CFrame = cc * CFrame.new(-0.75, 1.0, 0.25) * CFrame.Angles(math.rad(-25), 0, 0), Color = TIMBER, Material = Enum.Material.Wood })
		trim(chair, { Name = "DeckchairFrame", Size = Vector3.new(0.12, 2.2, 0.12), CFrame = cc * CFrame.new(0.75, 1.0, 0.25) * CFrame.Angles(math.rad(-25), 0, 0), Color = TIMBER, Material = Enum.Material.Wood })
		trim(chair, { Name = "DeckchairFrame", Size = Vector3.new(0.12, 1.1, 0.12), CFrame = cc * CFrame.new(-0.75, 0.5, -0.45) * CFrame.Angles(math.rad(30), 0, 0), Color = TIMBER, Material = Enum.Material.Wood })
		trim(chair, { Name = "DeckchairFrame", Size = Vector3.new(0.12, 1.1, 0.12), CFrame = cc * CFrame.new(0.75, 0.5, -0.45) * CFrame.Angles(math.rad(30), 0, 0), Color = TIMBER, Material = Enum.Material.Wood })
		trim(chair, { Name = "DeckchairCanvas", Size = Vector3.new(1.4, 2.3, 0.04), CFrame = cc * CFrame.new(0, 0.95, 0.15) * CFrame.Angles(math.rad(-40), 0, 0), Color = stripe, Material = Enum.Material.Fabric })
	end
	return model
end

return BeachHut
