--!strict
-- Townsfolk who are just there for the atmosphere (looks only, nobody
-- here buys anything or touches money):
--  * Standing still or sitting, made here: people on the benches eating
--    chips, sunbathers on towels, children by their sandcastles, the
--    lifeguard, the fishmonger and shoppers, golfers and a couple on the
--    cliff-top bench.
--  * Walking about, made on each device by client/Life from the dressed
--    templates put in ReplicatedStorage.FolkTemplates here.
-- They use the same Roblox-style bodies as the customers (see Rigs).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bikes = require(script.Parent.Bikes)
local Rigs = require(script.Parent.Rigs)

local Folk = {}

local SKINS = { Color3.fromRGB(255, 220, 190), Color3.fromRGB(230, 185, 145), Color3.fromRGB(190, 135, 95), Color3.fromRGB(120, 80, 55) }
local SHIRTS = {
	Color3.fromRGB(240, 90, 90),
	Color3.fromRGB(90, 160, 240),
	Color3.fromRGB(250, 200, 70),
	Color3.fromRGB(120, 200, 110),
	Color3.fromRGB(200, 120, 220),
	Color3.fromRGB(255, 150, 70),
	Color3.fromRGB(245, 245, 240),
	Color3.fromRGB(40, 60, 110),
}
local TROUSERS = { Color3.fromRGB(50, 60, 90), Color3.fromRGB(70, 70, 75), Color3.fromRGB(110, 85, 60), Color3.fromRGB(40, 90, 140), Color3.fromRGB(200, 190, 160) }
local HAIRS = { Color3.fromRGB(60, 40, 25), Color3.fromRGB(230, 190, 110), Color3.fromRGB(25, 25, 30), Color3.fromRGB(170, 70, 40) }
local GREY = { Color3.fromRGB(200, 200, 205), Color3.fromRGB(235, 235, 235) }
local SWIM = { Color3.fromRGB(240, 70, 90), Color3.fromRGB(40, 120, 220), Color3.fromRGB(250, 200, 40), Color3.fromRGB(30, 30, 40) }

export type Kind = "adult" | "child" | "old" | "swim" | "staff"

local function piece(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

-- A dressed person, or nil if Roblox couldn't make the body.
local function person(r: Random, kind: Kind, colour: Color3?): Model?
	local skin = SKINS[r:NextInteger(1, #SKINS)]
	local shirt = colour or SHIRTS[r:NextInteger(1, #SHIRTS)]
	local trousers = TROUSERS[r:NextInteger(1, #TROUSERS)]
	local hair = HAIRS[r:NextInteger(1, #HAIRS)]
	if kind == "swim" then
		shirt = skin
		trousers = SWIM[r:NextInteger(1, #SWIM)]
	elseif kind == "old" then
		hair = GREY[r:NextInteger(1, #GREY)]
	end
	local model = Rigs.rig({
		skin = skin,
		shirt = shirt,
		trousers = trousers,
		scale = if kind == "child" then r:NextNumber(0.62, 0.72) else r:NextNumber(0.95, 1.05),
	})
	if not model then
		return nil
	end
	model.Name = "Townsfolk"
	local head = Rigs.size(model, "Head")
	-- hair: a rounded cap on the head
	local hairPart = piece({ Name = "Hair", Size = Vector3.new(head.X * 1.06, head.Y * 0.55, head.Z * 1.08), Color = hair })
	local turn = Rigs.shape(hairPart, "dome")
	Rigs.attach(model, "Head", hairPart, CFrame.new(0, head.Y * 0.22, 0.04) * turn)
	if kind ~= "swim" and kind ~= "staff" and r:NextNumber() < 0.35 then
		-- a sun hat
		local hat = piece({ Name = "SunHat", Size = Vector3.new(0.25, head.X * 1.7, head.X * 1.7), Color = if r:NextNumber() < 0.5 then Color3.fromRGB(245, 235, 200) else SHIRTS[r:NextInteger(1, #SHIRTS)] })
		Rigs.attach(model, "Head", hat, CFrame.new(0, head.Y * 0.42, 0) * Rigs.shape(hat, "cylinder"))
	end
	return model
end

local function joint(model: Model, partName: string, jointName: string): Motor6D?
	local p = model:FindFirstChild(partName)
	local j = p and p:FindFirstChild(jointName)
	return if j and j:IsA("Motor6D") then j else nil
end

-- Bend a joint (turning its C0, so the pose sticks).
local function bend(model: Model, partName: string, jointName: string, angles: CFrame)
	local j = joint(model, partName, jointName)
	if j then
		j.C0 = j.C0 * angles
	end
end

-- Root height above the hips' bottom, from the body as made.
local function hipDrop(model: Model): number
	local root = model.PrimaryPart
	local lower = model:FindFirstChild("LowerTorso")
	if not root or not lower or not lower:IsA("BasePart") then
		return 0.6
	end
	return root.Position.Y - (lower.Position.Y - lower.Size.Y / 2)
end

local function sitPose(model: Model)
	for _, side in { "Left", "Right" } do
		bend(model, side .. "UpperLeg", side .. "Hip", CFrame.Angles(math.pi / 2, 0, 0))
		bend(model, side .. "LowerLeg", side .. "Knee", CFrame.Angles(-math.pi / 2, 0, 0))
	end
end

-- A cone of chips in the right hand.
local function chips(model: Model)
	local cone = piece({ Name = "Cone", Size = Vector3.new(0.5, 0.8, 0.5), Color = Color3.fromRGB(240, 235, 220) })
	Rigs.attach(model, "RightHand", cone, CFrame.new(0, -0.1, -0.35))
	local inside = piece({ Name = "ConeChips", Size = Vector3.new(0.45, 0.3, 0.45), Color = Color3.fromRGB(255, 205, 90) })
	Rigs.attach(model, "RightHand", inside, CFrame.new(0, 0.35, -0.35))
	model:SetAttribute("Eating", true)
end

local function place(model: Model, cf: CFrame, parent: Instance)
	model:PivotTo(cf)
	model.Parent = parent
end

-- Standing at `at` (ground), facing `toward`.
local function stand(parent: Instance, r: Random, kind: Kind, at: Vector3, toward: Vector3, colour: Color3?): Model?
	local m = person(r, kind, colour)
	if not m then
		return nil
	end
	local h = Rigs.rootHeight(m)
	local p = at + Vector3.new(0, h, 0)
	place(m, CFrame.lookAt(p, Vector3.new(toward.X, p.Y, toward.Z)), parent)
	return m
end

-- Sitting on a seat whose top is at `seat`, facing along `facing`.
local function sit(parent: Instance, r: Random, kind: Kind, seat: Vector3, facing: Vector3, eating: boolean): Model?
	local m = person(r, kind)
	if not m then
		return nil
	end
	local drop = hipDrop(m)
	sitPose(m)
	if eating then
		chips(m)
	end
	local p = seat + Vector3.new(0, drop + 0.35, 0) - facing.Unit * 0.3
	place(m, CFrame.lookAt(p, p + Vector3.new(facing.X, 0, facing.Z)), parent)
	return m
end

-- Lying on a beach towel, face up, head towards `head`.
local function sunbathe(parent: Instance, r: Random, at: Vector3, angle: number)
	local towel = piece({
		Name = "Towel",
		Size = Vector3.new(3.4, 0.08, 6.6),
		CFrame = CFrame.new(at + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, angle, 0),
		Color = SHIRTS[r:NextInteger(1, #SHIRTS)],
		Material = Enum.Material.Fabric,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	towel.Parent = parent
	local stripe = towel:Clone()
	stripe.Name = "TowelStripe"
	stripe.Size = Vector3.new(3.42, 0.09, 1)
	stripe.Color = Color3.fromRGB(250, 250, 245)
	stripe.Parent = parent
	local m = person(r, "swim")
	if not m then
		return
	end
	-- arms by the sides, lying flat (the body's front faces the sky)
	local depth = Rigs.size(m, "UpperTorso").Z
	local cf = CFrame.new(at + Vector3.new(0, depth / 2 + 0.1, 0)) * CFrame.Angles(0, angle, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	place(m, cf, parent)
	-- a pair of sunglasses
	local head = Rigs.size(m, "Head")
	local shades = piece({ Name = "Sunglasses", Size = Vector3.new(head.X * 0.8, 0.2, 0.08), Color = Color3.fromRGB(20, 20, 25) })
	Rigs.attach(m, "Head", shades, CFrame.new(0, head.Y * 0.08, -head.Z / 2 - 0.02))
end

-- A child sitting on the sand by a sandcastle, with a bucket and spade.
local function sandcastleKid(parent: Instance, r: Random, at: Vector3)
	local sand = Color3.fromRGB(225, 195, 130)
	local castle = at + Vector3.new(0, 0, -2.6)
	for k, s in { 2.4, 1.7, 1 } do
		local tier = piece({ Name = "Castle", Size = Vector3.new(s, 0.8, s), CFrame = CFrame.new(castle + Vector3.new(0, k * 0.8 - 0.4, 0)), Color = sand, Material = Enum.Material.Sand, Anchored = true, CanCollide = false, CanQuery = false })
		tier.Parent = parent
	end
	local flag = piece({ Name = "CastleFlag", Size = Vector3.new(0.05, 0.4, 0.5), CFrame = CFrame.new(castle + Vector3.new(0, 3, 0.25)), Color = Color3.fromRGB(240, 70, 70), Anchored = true, CanCollide = false, CanQuery = false })
	flag.Parent = parent
	local stick = piece({ Name = "CastleFlagStick", Size = Vector3.new(0.05, 1, 0.05), CFrame = CFrame.new(castle + Vector3.new(0, 2.8, 0)), Color = Color3.fromRGB(200, 170, 120), Anchored = true, CanCollide = false, CanQuery = false })
	stick.Parent = parent
	local bucket = piece({ Name = "Bucket", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 0.8, 0.8), CFrame = CFrame.new(at + Vector3.new(1.6, 0.45, -1)) * CFrame.Angles(0, 0, math.pi / 2), Color = SWIM[r:NextInteger(1, #SWIM)], Anchored = true, CanCollide = false, CanQuery = false })
	bucket.Parent = parent
	local m = person(r, "child")
	if not m then
		return
	end
	local drop = hipDrop(m)
	sitPose(m)
	-- reaching forward to pat the sand
	for _, side in { "Left", "Right" } do
		bend(m, side .. "UpperArm", side .. "Shoulder", CFrame.Angles(1.1, 0, 0))
	end
	local p = at + Vector3.new(0, drop - 0.05, 0)
	place(m, CFrame.lookAt(p, Vector3.new(castle.X, p.Y, castle.Z)), parent)
end

local function benchesIn(folder: Instance?): { BasePart }
	local out = {}
	if folder then
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "BenchSeat" then
				table.insert(out, d)
			end
		end
	end
	return out
end

local BIKE_COLOURS = { Color3.fromRGB(40, 170, 170), Color3.fromRGB(230, 80, 70), Color3.fromRGB(250, 200, 50), Color3.fromRGB(70, 130, 220) }

-- Dressed bodies for the walkers that client/Life moves about.
local function templates(r: Random)
	local folder = Instance.new("Folder")
	folder.Name = "FolkTemplates"
	type Entry = { kind: Kind, role: string }
	local kinds: { Entry } = {}
	for _ = 1, 6 do
		table.insert(kinds, { kind = "adult", role = "stroll" } :: Entry)
	end
	for _ = 1, 3 do
		table.insert(kinds, { kind = "adult", role = "eat" } :: Entry)
	end
	for _ = 1, 3 do
		table.insert(kinds, { kind = "old", role = "stroll" } :: Entry)
	end
	for _ = 1, 3 do
		table.insert(kinds, { kind = "child", role = "stroll" } :: Entry)
	end
	for _ = 1, 3 do
		table.insert(kinds, { kind = "adult", role = "dog" } :: Entry)
	end
	for _ = 1, 2 do
		table.insert(kinds, { kind = "adult", role = "pram" } :: Entry)
	end
	for _ = 1, 4 do
		table.insert(kinds, { kind = "swim", role = "paddle" } :: Entry)
	end
	for _ = 1, 3 do
		table.insert(kinds, { kind = "adult", role = "cycle" } :: Entry)
	end
	for i, k in kinds do
		local m = person(r, k.kind)
		if m then
			m.Name = "Folk" .. i
			m:SetAttribute("Role", k.role)
			if k.role == "eat" then
				chips(m)
			elseif k.role == "pram" then
				for _, side in { "Left", "Right" } do
					bend(m, side .. "UpperArm", side .. "Shoulder", CFrame.Angles(1.2, 0, 0))
				end
			elseif k.role == "cycle" then
				-- a proper hire bike, sized to them; every screen poses them on it
				Bikes.npcVehicle(m, "bike", BIKE_COLOURS[(i % #BIKE_COLOURS) + 1])
				m:SetAttribute("Riding", "bike")
			end
			m:SetAttribute("RootHeight", Rigs.rootHeight(m))
			m:SetAttribute("HipDrop", hipDrop(m))
			-- the device tags its own copies, so the templates aren't animated
			CollectionService:RemoveTag(m, Rigs.TAG)
			m.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
end

function Folk.build(seafront: Instance)
	if not Rigs.ready() then
		return
	end
	local r = Random.new(2024)
	local folder = Instance.new("Folder")
	folder.Name = "Townsfolk"
	folder.Parent = seafront

	-- people on the promenade benches, eating chips and looking at the sea
	local seats = benchesIn(seafront:FindFirstChild("PromenadeLife"))
	for i, seat in seats do
		if i % 2 == 1 then
			local top = seat.Position + Vector3.new(0, seat.Size.Y / 2, 0)
			sit(folder, r, if i % 3 == 0 then "old" else "adult", top + Vector3.new(-1.1, 0, 0), Vector3.new(0, 0, 1), true)
			if i % 4 == 1 then
				sit(folder, r, "child", top + Vector3.new(1.2, 0, 0), Vector3.new(0, 0, 1), true)
			end
		end
	end
	local seaside = seafront:FindFirstChild("Seaside")
	-- the funfair benches, the cliff top and the harbour benches
	for i, seat in benchesIn(seaside) do
		if i % 2 == 1 then
			local top = seat.Position + Vector3.new(0, seat.Size.Y / 2, 0)
			sit(folder, r, "old", top + Vector3.new(-1.1, 0, 0), Vector3.new(0, 0, 1), i % 3 == 0)
			sit(folder, r, "adult", top + Vector3.new(1.1, 0, 0), Vector3.new(0, 0, 1), false)
		end
	end

	-- sunbathers and children on the beach (clear of steps, piers and pools)
	local spots = {
		{ -300, 40, 0.2 },
		{ -246, 44, -0.3 },
		{ -160, 36, 0.1 },
		{ -100, 42, 0.4 },
		{ -20, 38, -0.2 },
		{ 22, 44, 0.3 },
		{ 64, 50, -0.1 },
		{ 152, 36, 0.2 },
		{ 196, 42, -0.4 },
		{ 250, 40, 0.1 },
		{ 306, 44, -0.2 },
	}
	for _, s in spots do
		sunbathe(folder, r, Vector3.new(s[1], -2, s[2]), s[3])
	end
	for _, at in { Vector3.new(-140, -2, 50), Vector3.new(30, -2, 54), Vector3.new(118, -2, 44), Vector3.new(258, -2, 54) } do
		sandcastleKid(folder, r, at)
	end

	-- the lifeguard, keeping an eye on the water from the hut
	stand(folder, r, "staff", Vector3.new(100, 3.2, 51.8), Vector3.new(100, 3, 90), Color3.fromRGB(230, 50, 50))

	-- the harbour: the fishmonger behind the stall and two customers
	stand(folder, r, "staff", Vector3.new(400, 0, 60.4), Vector3.new(400, 0, 40), Color3.fromRGB(245, 245, 245))
	stand(folder, r, "old", Vector3.new(398, 0, 55.2), Vector3.new(398, 0, 70))
	stand(folder, r, "adult", Vector3.new(402.4, 0, 55.4), Vector3.new(401, 0, 70))
	-- golfers on the crazy golf
	stand(folder, r, "adult", Vector3.new(341.5, 0.3, -15), Vector3.new(350, 0.3, -15))
	stand(folder, r, "child", Vector3.new(352.5, 0.3, 3), Vector3.new(362, 0.3, 3))
	-- funfair: people at the stalls and waiting by the carousel
	stand(folder, r, "child", Vector3.new(-440, 0, 53.6), Vector3.new(-440, 0, 60))
	stand(folder, r, "adult", Vector3.new(-377, 0, 53.8), Vector3.new(-377, 0, 60))
	stand(folder, r, "adult", Vector3.new(-335, 0, 53.8), Vector3.new(-335, 0, 60))
	stand(folder, r, "child", Vector3.new(-362, 0, 30), Vector3.new(-350, 0, 42))
	stand(folder, r, "adult", Vector3.new(-364, 0, 29), Vector3.new(-350, 0, 42))
	-- people on the cliff top admiring the view
	stand(folder, r, "adult", Vector3.new(-412, 39, 169.6), Vector3.new(-412, 39, 150))

	templates(r)
end

return Folk
