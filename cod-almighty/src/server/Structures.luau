--!strict
-- Small street and beach structures, built properly: the red telephone
-- kiosk and the lifeguard lookout.

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)

local Structures = {}

local WHITE = Color3.fromRGB(248, 248, 242)
local IRON = Color3.fromRGB(35, 35, 38)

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

-- A cast-iron red telephone kiosk (about 2.5 m tall) standing on the ground
-- at `cf`, its door facing cf's -Z. Glazed on three sides in small panes,
-- lit TELEPHONE panels under a rounded roof, and the phone on the back wall.
function Structures.phoneBox(parent: Instance, cf: CFrame): Model
	local red = Color3.fromRGB(196, 28, 32)
	local model = Instance.new("Model")
	model.Name = "PhoneBox"
	model.Parent = parent
	local function at(x: number, y: number, z: number): CFrame
		return cf * CFrame.new(x, y, z)
	end
	local s, h = 3.2, 7.4 -- width, height to the frieze
	solid(model, { Name = "PhonePlinth", Size = Vector3.new(s + 0.4, 0.3, s + 0.4), CFrame = at(0, 0.15, 0), Color = Color3.fromRGB(150, 148, 140), Material = Enum.Material.Concrete })
	solid(model, { Name = "PhoneBase", Size = Vector3.new(s, 0.7, s), CFrame = at(0, 0.65, 0), Color = red, Material = Enum.Material.Metal })
	-- the back is solid, with the phone and a shelf for the directory
	solid(model, { Name = "PhoneBack", Size = Vector3.new(s - 0.4, h - 1, 0.15), CFrame = at(0, 1 + (h - 1) / 2, s / 2 - 0.1), Color = red, Material = Enum.Material.Metal })
	trim(model, { Name = "PhoneUnit", Size = Vector3.new(0.9, 1.2, 0.4), CFrame = at(0, 4.6, s / 2 - 0.37), Color = Color3.fromRGB(60, 62, 66), Material = Enum.Material.Metal })
	trim(model, { Name = "PhoneHandset", Size = Vector3.new(0.2, 0.9, 0.22), CFrame = at(-0.6, 4.7, s / 2 - 0.4), Color = Color3.fromRGB(25, 25, 28) })
	trim(model, { Name = "PhoneShelf", Size = Vector3.new(1.6, 0.1, 0.6), CFrame = at(0, 3.3, s / 2 - 0.45), Color = Color3.fromRGB(70, 60, 50), Material = Enum.Material.Wood })
	-- corner posts
	for _, x in { -s / 2 + 0.15, s / 2 - 0.15 } do
		for _, z in { -s / 2 + 0.15, s / 2 - 0.15 } do
			solid(model, { Name = "PhonePost", Size = Vector3.new(0.34, h - 1, 0.34), CFrame = at(x, 1 + (h - 1) / 2, z), Color = red, Material = Enum.Material.Metal })
		end
	end
	-- three glazed sides: the door at the front and the two sides
	local paneW = s - 0.6
	local function glazed(side: CFrame, isDoor: boolean)
		local y0, y1 = 1, h - 0.4
		local mid = (y0 + y1) / 2
		local glass = trim(model, { Name = "PhoneGlass", Size = Vector3.new(paneW, y1 - y0 - 0.3, 0.06), CFrame = side * CFrame.new(0, mid, 0), Color = Color3.fromRGB(200, 225, 235), Material = Enum.Material.Glass, Transparency = 0.35, Reflectance = 0.1 })
		glass.CanCollide = true
		glass.CanQuery = true
		CollectionService:AddTag(glass, "NightGlow")
		-- frame, two upright glazing bars and six across
		trim(model, { Name = "PhoneRail", Size = Vector3.new(paneW, 0.3, 0.14), CFrame = side * CFrame.new(0, y0 + 0.15, 0), Color = red, Material = Enum.Material.Metal })
		trim(model, { Name = "PhoneRail", Size = Vector3.new(paneW, 0.3, 0.14), CFrame = side * CFrame.new(0, y1 - 0.15, 0), Color = red, Material = Enum.Material.Metal })
		for _, x in { -paneW / 6, paneW / 6 } do
			trim(model, { Name = "PhoneBar", Size = Vector3.new(0.08, y1 - y0 - 0.3, 0.1), CFrame = side * CFrame.new(x, mid, 0), Color = red, Material = Enum.Material.Metal })
		end
		for k = 1, 7 do
			trim(model, { Name = "PhoneBar", Size = Vector3.new(paneW, 0.08, 0.1), CFrame = side * CFrame.new(0, y0 + 0.15 + k * (y1 - y0 - 0.3) / 8, 0), Color = red, Material = Enum.Material.Metal })
		end
		if isDoor then
			trim(model, { Name = "PhoneDoorHandle", Size = Vector3.new(0.12, 0.9, 0.14), CFrame = side * CFrame.new(paneW / 2 - 0.25, mid - 0.3, -0.1), Color = Color3.fromRGB(70, 60, 50), Material = Enum.Material.Wood })
		end
	end
	glazed(at(0, 0, -s / 2 + 0.1), true)
	glazed(at(-s / 2 + 0.1, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), false)
	glazed(at(s / 2 - 0.1, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0), false)
	-- the frieze with a lit TELEPHONE panel on every side
	solid(model, { Name = "PhoneFrieze", Size = Vector3.new(s, 0.9, s), CFrame = at(0, h + 0.45, 0), Color = red, Material = Enum.Material.Metal })
	for k = 0, 3 do
		local face = at(0, h + 0.45, 0) * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(0, 0, -s / 2 - 0.02)
		local panel = trim(model, { Name = "PhoneSign", Size = Vector3.new(s - 0.6, 0.5, 0.04), CFrame = face, Color = Color3.fromRGB(245, 245, 235), Material = Enum.Material.Neon })
		Build.label(panel, Enum.NormalId.Front, "TELEPHONE", Color3.fromRGB(20, 20, 20))
	end
	-- the rounded roof: stepped mouldings and a shallow dome
	solid(model, { Name = "PhoneRoof", Size = Vector3.new(s + 0.3, 0.25, s + 0.3), CFrame = at(0, h + 1.02, 0), Color = red, Material = Enum.Material.Metal })
	trim(model, { Name = "PhoneDome", shape = "Cylinder", Size = Vector3.new(s + 0.2, 1, 1), CFrame = at(0, h + 1.15, 0), Color = red, Material = Enum.Material.Metal })
	trim(model, { Name = "PhoneDome", shape = "Cylinder", Size = Vector3.new(s + 0.2, 1, 1), CFrame = at(0, h + 1.15, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = red, Material = Enum.Material.Metal })
	trim(model, { Name = "PhoneCrest", Size = Vector3.new(0.6, 0.5, 0.06), CFrame = at(0, h + 1.15, -s / 2 - 0.12), Color = Color3.fromRGB(215, 180, 70), Material = Enum.Material.Metal })
	return model
end

-- The lifeguard lookout on the beach: a timber cabin on braced stilts with
-- a railed balcony facing the sea, stairs up from the land side, a rescue
-- board, binoculars and a first-aid box, and the red and yellow flags
-- marking where to swim.
function Structures.lifeguardHut(parent: Instance, x: number, z: number)
	local folder = Instance.new("Folder")
	folder.Name = "Lifeguard"
	folder.Parent = parent
	local RED = Color3.fromRGB(205, 45, 40)
	local YELLOW = Color3.fromRGB(255, 205, 50)
	local TIMBER = Color3.fromRGB(165, 125, 85)
	local ground = -2
	local deck = ground + 5 -- top of the platform
	local function at(dx: number, y: number, dz: number): CFrame
		return CFrame.new(x + dx, y, z + dz)
	end
	-- stilts on concrete pads, braced corner to corner
	for _, dx in { -3, 3 } do
		for _, dz in { -3, 3 } do
			trim(folder, { Name = "HutPad", Size = Vector3.new(1, 0.4, 1), CFrame = at(dx, ground + 0.1, dz), Color = Color3.fromRGB(165, 162, 155), Material = Enum.Material.Concrete })
			solid(folder, { Name = "HutStilt", Size = Vector3.new(0.5, 5, 0.5), CFrame = at(dx, ground + 2.5, dz), Color = WHITE, Material = Enum.Material.Wood })
		end
	end
	local function brace(a: Vector3, b: Vector3)
		trim(folder, { Name = "HutBrace", Size = Vector3.new(0.25, 0.25, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b), Color = WHITE, Material = Enum.Material.Wood })
	end
	for _, dz in { -3, 3 } do
		brace(Vector3.new(x - 3, ground + 0.6, z + dz), Vector3.new(x + 3, deck - 0.6, z + dz))
		brace(Vector3.new(x + 3, ground + 0.6, z + dz), Vector3.new(x - 3, deck - 0.6, z + dz))
	end
	local floor = solid(folder, { Name = "HutFloor", Size = Vector3.new(7, 0.4, 7), CFrame = at(0, deck - 0.2, 0), Color = TIMBER, Material = Enum.Material.WoodPlanks })
	Build.texture(floor, "planks", 3, 3, { Enum.NormalId.Top }, TIMBER)
	-- the cabin at the back of the platform, open to the balcony
	local cz0, cz1, ch = -3.3, 0.3, 5.4
	local wallC = Color3.fromRGB(245, 240, 230)
	local function wall(size: Vector3, cf: CFrame, faces: { Enum.NormalId })
		local w = solid(folder, { Name = "HutWall", Size = size, CFrame = cf, Color = wallC, Material = Enum.Material.WoodPlanks })
		Build.texture(w, "planks", 7, 2.4, faces, wallC)
		Build.grime(w, faces, 0.2)
	end
	wall(Vector3.new(6.4, ch, 0.25), at(0, deck + ch / 2, cz0), { Enum.NormalId.Back, Enum.NormalId.Front })
	for _, s in { -1, 1 } do
		wall(Vector3.new(0.25, 1.8, cz1 - cz0), at(s * 3.1, deck + 0.9, (cz0 + cz1) / 2), { Enum.NormalId.Left, Enum.NormalId.Right })
		wall(Vector3.new(0.25, 1, cz1 - cz0), at(s * 3.1, deck + ch - 0.3, (cz0 + cz1) / 2), { Enum.NormalId.Left, Enum.NormalId.Right })
		trim(folder, { Name = "HutWindow", Size = Vector3.new(0.08, ch - 2.6, cz1 - cz0 - 0.3), CFrame = at(s * 3.1, deck + 1.8 + (ch - 2.6) / 2, (cz0 + cz1) / 2), Color = Color3.fromRGB(150, 185, 205), Material = Enum.Material.Glass, Transparency = 0.3, Reflectance = 0.15 })
	end
	-- a red band with the sign, and the cabin's front: posts and a sill
	local band = trim(folder, { Name = "HutBand", Size = Vector3.new(6.5, 0.9, 0.12), CFrame = at(0, deck + ch - 0.45, cz1 + 0.05), Color = RED, Material = Enum.Material.Wood })
	Build.label(band, Enum.NormalId.Back, "LIFEGUARD", WHITE)
	for _, s in { -1, 1 } do
		solid(folder, { Name = "HutPost", Size = Vector3.new(0.3, ch + 0.2, 0.3), CFrame = at(s * 3.1, deck + (ch + 0.2) / 2, cz1), Color = WHITE, Material = Enum.Material.Wood })
	end
	-- the roof: one slope, falling to the back, overhanging the balcony
	local roofLen = 8.2
	local tilt = math.rad(8)
	solid(folder, { Name = "HutRoof", Size = Vector3.new(7.6, 0.3, roofLen), CFrame = at(0, deck + ch + 0.3, -0.2) * CFrame.Angles(-tilt, 0, 0), Color = RED, Material = Enum.Material.Metal })
	trim(folder, { Name = "HutFascia", Size = Vector3.new(7.6, 0.4, 0.1), CFrame = at(0, deck + ch + 0.3, -0.2) * CFrame.Angles(-tilt, 0, 0) * CFrame.new(0, -0.1, roofLen / 2), Color = YELLOW, Material = Enum.Material.Wood })
	for _, s in { -1, 1 } do
		-- the roof's front corners rest on posts at the balcony's edge
		solid(folder, { Name = "HutPost", Size = Vector3.new(0.25, ch + 0.65, 0.25), CFrame = at(s * 3.3, deck + (ch + 0.65) / 2, 3.3), Color = WHITE, Material = Enum.Material.Wood })
	end
	-- inside: a high stool, a shelf and the first-aid box
	solid(folder, { Name = "HutStool", Size = Vector3.new(1, 0.2, 1), CFrame = at(0, deck + 2.4, -1.4), Color = RED })
	solid(folder, { Name = "HutStoolLeg", Size = Vector3.new(0.2, 2.3, 0.2), CFrame = at(0, deck + 1.15, -1.4), Color = IRON, Material = Enum.Material.Metal })
	local aid = trim(folder, { Name = "FirstAidBox", Size = Vector3.new(1.2, 1, 0.4), CFrame = at(-1.8, deck + 3.2, cz0 + 0.35), Color = Color3.fromRGB(40, 150, 70) })
	Build.label(aid, Enum.NormalId.Front, "+", WHITE)
	trim(folder, { Name = "HutShelf", Size = Vector3.new(2.4, 0.1, 0.6), CFrame = at(1.5, deck + 3.4, cz0 + 0.42), Color = TIMBER, Material = Enum.Material.Wood })
	trim(folder, { Name = "Whistle", Size = Vector3.new(0.3, 0.2, 0.2), CFrame = at(1, deck + 3.56, cz0 + 0.42), Color = YELLOW })
	-- railings round the balcony, with a gap at the stair head (+X, back)
	local function rail(a: Vector3, b: Vector3)
		local d = b - a
		trim(folder, { Name = "HutRail", Size = Vector3.new(0.18, 0.18, d.Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b), Color = WHITE, Material = Enum.Material.Wood })
		trim(folder, { Name = "HutRail", Size = Vector3.new(0.12, 0.12, d.Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b) - Vector3.new(0, 1.3, 0), Color = WHITE, Material = Enum.Material.Wood })
		local n = math.max(1, math.floor(d.Magnitude / 1.2))
		for k = 0, n do
			local p = a:Lerp(b, k / n)
			solid(folder, { Name = "HutBaluster", Size = Vector3.new(0.14, 2.6, 0.14), CFrame = CFrame.new(p - Vector3.new(0, 1.3, 0)), Color = WHITE, Material = Enum.Material.Wood })
		end
	end
	local ry = deck + 2.6
	rail(Vector3.new(x - 3.4, ry, z + 3.4), Vector3.new(x + 3.4, ry, z + 3.4))
	rail(Vector3.new(x - 3.4, ry, z + 0.4), Vector3.new(x - 3.4, ry, z + 3.4))
	rail(Vector3.new(x + 3.4, ry, z + 2.4), Vector3.new(x + 3.4, ry, z + 3.4))
	-- binoculars on the front rail
	trim(folder, { Name = "Binoculars", Size = Vector3.new(0.6, 0.3, 0.5), CFrame = at(1.4, ry + 0.24, 3.3), Color = IRON })
	-- stairs up the +X side from the land, landing by the balcony
	local stairX = x + 4.35
	local steps = 11
	local rise = (deck - ground) / steps
	local run = 0.6
	local topZ = z + 1.4
	for k = 1, steps do
		local y = ground + k * rise
		local sz = topZ - (steps - k) * run
		solid(folder, { Name = "HutStep", Size = Vector3.new(1.6, 0.18, run + 0.05), CFrame = CFrame.new(stairX, y - 0.09, sz), Color = TIMBER, Material = Enum.Material.WoodPlanks })
	end
	local bottomZ = topZ - (steps - 1) * run
	for _, sx in { stairX - 0.85, stairX + 0.85 } do
		local a, b = Vector3.new(sx, ground + 0.2, bottomZ - 0.5), Vector3.new(sx, deck - 0.1, topZ + 0.3)
		trim(folder, { Name = "HutStringer", Size = Vector3.new(0.15, 0.5, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b), Color = WHITE, Material = Enum.Material.Wood })
		local ha, hb = a + Vector3.new(0, 3, 0.2), b + Vector3.new(0, 2.6, 0)
		trim(folder, { Name = "HutHandrail", Size = Vector3.new(0.15, 0.15, (hb - ha).Magnitude), CFrame = CFrame.lookAt((ha + hb) / 2, hb), Color = WHITE, Material = Enum.Material.Wood })
		for _, k in { 0.05, 0.5, 0.95 } do
			local p = a:Lerp(b, k)
			local top = ha:Lerp(hb, k)
			trim(folder, { Name = "HutStairPost", Size = Vector3.new(0.14, top.Y - p.Y, 0.14), CFrame = CFrame.new((p + top) / 2), Color = WHITE, Material = Enum.Material.Wood })
		end
	end
	-- an invisible slope so the stairs are easy to walk up
	local sa, sb = Vector3.new(stairX, ground, bottomZ - run), Vector3.new(stairX, deck, topZ + 0.3)
	local ramp = Build.part(folder, { Name = "HutStairRamp", Size = Vector3.new(1.6, 0.2, (sb - sa).Magnitude), CFrame = CFrame.lookAt((sa + sb) / 2, sb) * CFrame.new(0, -0.1, 0), Transparency = 1 })
	ramp.CanTouch = false
	-- the rescue board stood on its tail against the stilts, under cover
	trim(folder, { Name = "RescueBoard", Size = Vector3.new(0.3, 8, 1.8), CFrame = at(-3.55, ground + 4, 0.8) * CFrame.Angles(0, 0, math.rad(-6)), Color = YELLOW })
	trim(folder, { Name = "RescueBoardStripe", Size = Vector3.new(0.32, 1.2, 1.82), CFrame = at(-3.55, ground + 4, 0.8) * CFrame.Angles(0, 0, math.rad(-6)), Color = RED })
	trim(folder, { Name = "RescueTube", shape = "Cylinder", Size = Vector3.new(2.4, 0.5, 0.5), CFrame = at(-2.6, ground + 1.6, 3.2) * CFrame.Angles(0, 0, math.rad(80)), Color = RED })
	-- swim between the flags
	for _, fx in { x - 14, x + 14 } do
		solid(folder, { Name = "FlagPole", Size = Vector3.new(0.25, 9, 0.25), CFrame = CFrame.new(fx, ground + 4.5, 60), Color = WHITE })
		local flag = trim(folder, { Name = "BeachFlag", Size = Vector3.new(0.08, 2, 3), CFrame = CFrame.new(fx, ground + 8, 61.5), Color = RED })
		trim(folder, { Name = "BeachFlag", Size = Vector3.new(0.09, 1, 3), CFrame = CFrame.new(fx, ground + 7.5, 61.5), Color = YELLOW })
		CollectionService:AddTag(flag, "Flutter")
	end
end

return Structures
