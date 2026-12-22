--!strict
-- What each upgrade looks like once bought. Positions are in plot space:
-- the building sits in the middle with its front at z = 7.5, facing +Z.
-- Kitchen things (fryers, the range, chefs) stand INSIDE the building, at
-- the spots each stage lists in Buildings.Info (old fryers retire when a
-- bigger building has better ones). Booths, the jukebox and the chequered
-- floor are inside the Shop's sit-in side.
-- Kept clear outside: the queue (x = 0, z 9..23), the till (x 12..18,
-- z 6..13), the buttons (z -13..-7) and the menu board (-5.5, 13).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Images = require(ReplicatedStorage.Shared.Images)
local Build = require(script.Parent.Build)
local Rigs = require(script.Parent.Rigs)
local Buildings = require(script.Parent.Buildings)

export type Ctx = {
	at: Buildings.At,
	info: Buildings.Info,
}
type Builder = (folder: Instance, ctx: Ctx) -> ()

local WHITE = Color3.new(1, 1, 1)
local STEEL = Color3.fromRGB(190, 195, 205)
local OIL = Color3.fromRGB(255, 200, 60)
local GOLD = Color3.fromRGB(255, 200, 40)

local function part(folder: Instance, props: Build.PartProps): BasePart
	return Build.part(folder, props)
end

local function steam(parent: Instance, rate: number)
	local e = Instance.new("ParticleEmitter")
	e.Rate = rate
	e.Lifetime = NumberRange.new(1, 1.6)
	e.Speed = NumberRange.new(2, 3)
	e.Size = NumberSequence.new(0.6, 1.6)
	e.Transparency = NumberSequence.new(0.4, 1)
	e.Color = ColorSequence.new(WHITE)
	e.LightEmission = 0.2
	e.Parent = parent
end

local function fryer(folder: Instance, ctx: Ctx, x: number, z: number, size: number, colour: Color3, sparkly: boolean)
	local floorY = ctx.info.floorY
	local function at(px: number, py: number, pz: number): CFrame
		return ctx.at(px, py + floorY, pz)
	end
	local w, h, d = 4 * size, 3.5 * size, 3 * size
	local body = part(folder, { Name = "FryerBody", Size = Vector3.new(w, h, d), CFrame = at(x, h / 2, z), Color = colour, Material = Enum.Material.Metal })
	CollectionService:AddTag(body, "Fryer") -- hands-on cooking (see Cooking)
	Build.texture(body, "steel", 4, 4, Build.SIDE_FACES, colour:Lerp(Color3.new(1, 1, 1), 0.25))
	local oil = part(folder, {
		Name = "Oil",
		Size = Vector3.new(w - 0.8, 0.2, d - 0.8),
		CFrame = at(x, h + 0.05, z),
		Color = OIL,
		Material = Enum.Material.Neon,
	})
	part(folder, { Name = "Handle", Size = Vector3.new(0.3, 0.3, 2), CFrame = at(x, h + 0.15, z + d / 2 + 0.1), Color = STEEL, CanCollide = false })
	steam(oil, 3 + size * 2)
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Rate = 6
	bubbles.Lifetime = NumberRange.new(0.3, 0.6)
	bubbles.Speed = NumberRange.new(0.5, 1.2)
	bubbles.SpreadAngle = Vector2.new(40, 40)
	bubbles.Size = NumberSequence.new(0.18, 0.05)
	bubbles.Color = ColorSequence.new(Color3.fromRGB(255, 235, 150))
	bubbles.LightEmission = 0.4
	bubbles.Parent = oil
	if sparkly then
		local s = Instance.new("Sparkles")
		s.SparkleColor = Color3.fromRGB(255, 240, 120)
		s.Parent = body
	end
end

local STAFF_SKINS = {
	Color3.fromRGB(255, 220, 190),
	Color3.fromRGB(230, 185, 145),
	Color3.fromRGB(190, 135, 95),
	Color3.fromRGB(120, 80, 55),
}

-- A member of staff standing still, facing the customers.
-- style "guard" = sunglasses, no apron (Big Ron); otherwise a chef.
local function rigPerson(folder: Instance, ctx: Ctx, x: number, z: number, shirt: Color3, name: string, scale: number, style: string?, y0: number): boolean
	local skin = STAFF_SKINS[(#name % #STAFF_SKINS) + 1]
	local guard = style == "guard"
	local model = Rigs.rig({
		skin = skin,
		shirt = if guard then Color3.fromRGB(30, 34, 45) else shirt,
		trousers = if guard then Color3.fromRGB(28, 28, 32) else Color3.fromRGB(45, 50, 70),
		shoes = if guard then Color3.fromRGB(20, 18, 18) else nil,
		scale = scale,
		build = if guard then 3 else nil,
	})
	if not model then
		return false
	end
	model.Name = name
	local hs = Rigs.size(model, "Head")
	local ts = Rigs.size(model, "UpperTorso")
	local function piece(size: Vector3, colour: Color3, onPart: string, offset: CFrame, kind: string?, material: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Size = size
		p.Color = colour
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CastShadow = false
		Rigs.attach(model, onPart, p, offset * Rigs.shape(p, kind))
		return p
	end
	if guard then
		local dark = Color3.fromRGB(18, 18, 22)
		local hiVis = Color3.fromRGB(205, 245, 40)
		local silver = Color3.fromRGB(215, 220, 225)
		-- wraparound shades
		piece(Vector3.new(hs.X * 0.92, hs.Y * 0.15, 0.08), dark, "Head", CFrame.new(0, hs.Y * 0.1, -hs.Z * 0.5 - 0.02), nil, Enum.Material.Glass)
		piece(Vector3.new(0.05, 0.05, hs.Z * 0.6), dark, "Head", CFrame.new(-hs.X * 0.47, hs.Y * 0.1, -hs.Z * 0.2))
		piece(Vector3.new(0.05, 0.05, hs.Z * 0.6), dark, "Head", CFrame.new(hs.X * 0.47, hs.Y * 0.1, -hs.Z * 0.2))
		-- earpiece with its curly wire down to the collar
		piece(Vector3.new(0.12, 0.16, 0.12), dark, "Head", CFrame.new(hs.X * 0.5, 0, 0.05))
		piece(Vector3.new(0.04, ts.Y * 0.45, 0.04), Color3.fromRGB(230, 230, 230), "UpperTorso", CFrame.new(ts.X * 0.3, ts.Y * 0.42, ts.Z * 0.3) * CFrame.Angles(0, 0, math.rad(-10)))
		-- hi-vis waistcoat: a back panel and two front panels open at the zip
		local vestT = 0.06
		local back = piece(Vector3.new(ts.X * 1.04, ts.Y * 0.92, vestT), hiVis, "UpperTorso", CFrame.new(0, -ts.Y * 0.04, ts.Z * 0.5 + vestT / 2), nil, Enum.Material.Fabric)
		for _, side in { -1, 1 } do
			piece(Vector3.new(ts.X * 0.44, ts.Y * 0.92, vestT), hiVis, "UpperTorso", CFrame.new(side * ts.X * 0.29, -ts.Y * 0.04, -ts.Z * 0.5 - vestT / 2), nil, Enum.Material.Fabric)
			piece(Vector3.new(vestT, ts.Y * 0.92, ts.Z * 1.0), hiVis, "UpperTorso", CFrame.new(side * (ts.X * 0.5 + vestT / 2), -ts.Y * 0.04, 0), nil, Enum.Material.Fabric)
			-- reflective braces over the shoulders
			piece(Vector3.new(ts.X * 0.1, ts.Y * 0.95, vestT + 0.02), silver, "UpperTorso", CFrame.new(side * ts.X * 0.22, -ts.Y * 0.02, -ts.Z * 0.5 - vestT / 2), nil, Enum.Material.Foil)
			piece(Vector3.new(ts.X * 0.1, ts.Y * 0.95, vestT + 0.02), silver, "UpperTorso", CFrame.new(side * ts.X * 0.22, -ts.Y * 0.02, ts.Z * 0.5 + vestT / 2), nil, Enum.Material.Foil)
		end
		-- two reflective bands right round
		for _, y in { -0.3, -0.1 } do
			piece(Vector3.new(ts.X * 1.1, ts.Y * 0.07, ts.Z * 1.16), silver, "UpperTorso", CFrame.new(0, ts.Y * y, 0), nil, Enum.Material.Foil)
		end
		-- radio clipped to the chest, with its aerial
		piece(Vector3.new(0.32, 0.5, 0.14), dark, "UpperTorso", CFrame.new(-ts.X * 0.28, ts.Y * 0.18, -ts.Z * 0.5 - 0.14))
		piece(Vector3.new(0.05, 0.35, 0.05), dark, "UpperTorso", CFrame.new(-ts.X * 0.33, ts.Y * 0.18 + 0.42, -ts.Z * 0.5 - 0.14))
		-- SECURITY across the back
		local tag = Build.label(back, Enum.NormalId.Back, "SECURITY", Color3.fromRGB(20, 20, 25))
		tag.Font = Enum.Font.GothamBlack
		-- utility belt with pouches
		local ls = Rigs.size(model, "LowerTorso")
		for _, px in { -0.32, 0.32 } do
			piece(Vector3.new(0.3, 0.35, 0.22), dark, "LowerTorso", CFrame.new(ls.X * px, ls.Y * 0.2, -ls.Z * 0.5 - 0.1), nil, Enum.Material.Leather)
		end
		-- chunky boots
		for _, side in { "Left", "Right" } do
			local f = Rigs.size(model, side .. "Foot")
			piece(Vector3.new(f.X * 1.12, f.Y * 0.9, f.Z * 1.15), dark, side .. "Foot", CFrame.new(0, f.Y * 0.05, -0.05), nil, Enum.Material.Leather)
		end
		-- and his gull-scaring flag on a short pole, held up in his right hand
		local hand = Rigs.size(model, "RightHand")
		piece(Vector3.new(3.2, 0.1, 0.1), Color3.fromRGB(240, 240, 240), "RightHand", CFrame.new(hand.X * 0.75, 1.2, 0), "cylinder")
		piece(Vector3.new(0.04, 0.9, 1.3), Color3.fromRGB(240, 60, 50), "RightHand", CFrame.new(hand.X * 0.75, 2.35, 0.7), nil, Enum.Material.Fabric)
		piece(Vector3.new(0.045, 0.3, 1.3), Color3.fromRGB(250, 250, 245), "RightHand", CFrame.new(hand.X * 0.75, 2.35, 0.7), nil, Enum.Material.Fabric)
		model:SetAttribute("Staff", "guard")
	else
		-- chef's hat: a band, then a puffy top, sitting on the head
		piece(Vector3.new(hs.Y * 0.5, hs.X * 0.92, hs.Z * 0.92), WHITE, "Head", CFrame.new(0, hs.Y * 0.62, 0), "cylinder")
		piece(Vector3.new(hs.X * 1.15, hs.Y * 0.6, hs.Z * 1.15), WHITE, "Head", CFrame.new(0, hs.Y * 0.98, 0), "dome")
		-- apron with the chippy's badge on it
		local apron = piece(Vector3.new(ts.X * 0.75, ts.Y * 1.3, 0.1), WHITE, "UpperTorso", CFrame.new(0, -ts.Y * 0.25, -ts.Z * 0.5 - 0.05))
		local badge = piece(Vector3.new(ts.X * 0.32, ts.X * 0.32, 0.02), WHITE, "UpperTorso", CFrame.new(0, -ts.Y * 0.05, -ts.Z * 0.5 - 0.11))
		badge.Transparency = 1
		Build.decal(badge, "cod", Enum.NormalId.Front, Images.upgrades)
		local _ = apron
		-- red neckerchief: a knot at the collar and a little triangle
		local red = Color3.fromRGB(220, 45, 50)
		piece(Vector3.new(ts.Y * 0.14, ts.X * 0.55, ts.Z * 1.05), red, "UpperTorso", CFrame.new(0, ts.Y * 0.47, 0), "cylinder")
		piece(Vector3.new(0.05, ts.Y * 0.28, ts.X * 0.28), red, "UpperTorso", CFrame.new(0, ts.Y * 0.32, -ts.Z * 0.5 - 0.12) * CFrame.Angles(0, math.pi / 2, math.rad(45)))
		model:SetAttribute("Staff", "chef")
	end
	local head = model:FindFirstChild("Head") :: BasePart
	local tag = Build.billboard(head, name, 2.2 * scale, 5, 1.4)
	tag.TextColor3 = Color3.fromRGB(255, 240, 200)
	local height = Rigs.rootHeight(model)
	-- face the sea (+Z), where the customers are
	model:PivotTo(ctx.at(x, height + y0, z) * CFrame.Angles(0, math.pi, 0))
	model.Parent = folder
	return true
end

local function person(folder: Instance, ctx: Ctx, x: number, z: number, shirt: Color3, name: string, scale: number, style: string?, standOn: number?)
	local y0 = standOn or 0
	if rigPerson(folder, ctx, x, z, shirt, name, scale, style, y0) then
		return
	end
	-- fallback: block person
	local function at(px: number, py: number, pz: number): CFrame
		return ctx.at(px, py + y0, pz)
	end
	local s = scale
	part(folder, { Name = "Legs", Size = Vector3.new(2, 2, 1) * s, CFrame = at(x, 1 * s, z), Color = Color3.fromRGB(50, 60, 90) })
	part(folder, { Name = "Body", Size = Vector3.new(2.4, 2.2, 1.2) * s, CFrame = at(x, 3.1 * s, z), Color = shirt })
	part(folder, {
		Name = "Apron",
		Size = Vector3.new(1.8 * s, 2 * s, 0.1),
		CFrame = at(x, 2.9 * s, z + 0.65 * s),
		Color = WHITE,
	})
	local head = part(folder, {
		Name = "Head",
		shape = "Ball",
		Size = Vector3.new(1.8, 1.8, 1.8) * s,
		CFrame = at(x, 5.1 * s, z),
		Color = Color3.fromRGB(240, 195, 160),
	})
	part(folder, { Name = "Hat", Size = Vector3.new(1.9, 0.6, 1.9) * s, CFrame = at(x, 6 * s, z), Color = WHITE })
	local tag = Build.billboard(head, name, 2.2 * s, 5, 1.4)
	tag.TextColor3 = Color3.fromRGB(255, 240, 200)
end

local function fish(folder: Instance, cf: CFrame, scale: number, colour: Color3, material: Enum.Material?)
	local m = material or Enum.Material.SmoothPlastic
	part(folder, {
		Name = "FishBody",
		shape = "Ball",
		Size = Vector3.new(4, 2, 1) * scale,
		CFrame = cf,
		Color = colour,
		Material = m,
	})
	part(folder, {
		Name = "FishTail",
		shape = "Wedge",
		Size = Vector3.new(0.6, 1.8, 1.4) * scale,
		CFrame = cf * CFrame.new(2.4 * scale, 0, 0) * CFrame.Angles(0, math.pi / 2, 0),
		Color = colour,
		Material = m,
	})
	part(folder, {
		Name = "FishEye",
		shape = "Ball",
		Size = Vector3.new(0.4, 0.4, 0.4) * scale,
		CFrame = cf * CFrame.new(-1.3 * scale, 0.3 * scale, 0.45 * scale),
		Color = Color3.new(0, 0, 0),
	})
end

-- A small item on the serving counter (top of the counter is y = 4.05).
local function onCounter(folder: Instance, ctx: Ctx, x: number, name: string, colour: Color3, height: number)
	part(folder, {
		Name = name,
		shape = "Cylinder",
		Size = Vector3.new(height, 0.9, 0.9),
		CFrame = ctx.at(x, 4.05 + height / 2, 8.8) * CFrame.Angles(0, 0, math.pi / 2),
		Color = colour,
	})
end

-- A sign board on legs on top of the building, facing the sea.
local function roofSign(folder: Instance, ctx: Ctx, text: string, y: number, w: number, h: number, bg: Color3, fg: Color3)
	local board = part(folder, {
		Name = "Sign",
		Size = Vector3.new(w, h, 0.4),
		CFrame = ctx.at(0, ctx.info.roofY + y, 6.8) * CFrame.Angles(0, math.pi, 0),
		Color = bg,
	})
	-- the Front face (-Z) points at the sea after the turn above
	Build.label(board, Enum.NormalId.Front, text, fg)
	for _, x in { -w / 2 + 1, w / 2 - 1 } do
		local legHeight = y - h / 2
		part(folder, {
			Name = "SignLeg",
			Size = Vector3.new(0.3, legHeight, 0.3),
			CFrame = ctx.at(x, ctx.info.roofY + legHeight / 2, 6.8),
			Color = STEEL,
		})
	end
end

-- Garden kit for the outdoor upgrades -------------------------------------
local LEAF = Color3.fromRGB(70, 125, 55)
local SOIL = Color3.fromRGB(70, 50, 35)
local BLOOMS = {
	Color3.fromRGB(235, 60, 90),
	Color3.fromRGB(250, 200, 50),
	Color3.fromRGB(150, 90, 220),
	Color3.fromRGB(250, 250, 245),
	Color3.fromRGB(255, 130, 60),
}
local function stood(cf: CFrame): CFrame
	return cf * CFrame.Angles(0, 0, math.pi / 2)
end
local function flowers(folder: Instance, ctx: Ctx, x: number, y: number, z: number, spread: number, n: number, r: Random)
	part(folder, { Name = "Foliage", shape = "Ball", Size = Vector3.new(spread * 1.6, spread * 0.8, spread * 1.6), CFrame = ctx.at(x, y + spread * 0.25, z), Color = LEAF, Material = Enum.Material.Grass, MaterialVariant = "CodHedge", CanCollide = false })
	local colour = BLOOMS[r:NextInteger(1, #BLOOMS)]
	for _ = 1, n do
		local a = r:NextNumber(0, math.pi * 2)
		local d = r:NextNumber(0, spread * 0.65)
		local b = r:NextNumber(0.28, 0.4)
		part(folder, { Name = "Bloom", shape = "Ball", Size = Vector3.new(b, b * 0.7, b), CFrame = ctx.at(x + math.cos(a) * d, y + spread * 0.5 + r:NextNumber(0, 0.2), z + math.sin(a) * d), Color = colour, CanCollide = false, CastShadow = false })
	end
end
local function tub(folder: Instance, ctx: Ctx, x: number, z: number, r: Random, topiary: boolean)
	local wood = Color3.fromRGB(120, 80, 50)
	part(folder, { Name = "Tub", shape = "Cylinder", Size = Vector3.new(1.5, 2.4, 2.4), CFrame = stood(ctx.at(x, 0.75, z)), Color = wood, Material = Enum.Material.Wood })
	for _, y in { 0.35, 1.2 } do
		part(folder, { Name = "TubHoop", shape = "Cylinder", Size = Vector3.new(0.15, 2.5, 2.5), CFrame = stood(ctx.at(x, y, z)), Color = Color3.fromRGB(50, 50, 55), Material = Enum.Material.Metal })
	end
	part(folder, { Name = "TubSoil", shape = "Cylinder", Size = Vector3.new(0.1, 2.15, 2.15), CFrame = stood(ctx.at(x, 1.45, z)), Color = SOIL, Material = Enum.Material.Ground })
	if topiary then
		part(folder, { Name = "TopiaryStem", shape = "Cylinder", Size = Vector3.new(2.6, 0.18, 0.18), CFrame = stood(ctx.at(x, 2.7, z)), Color = Color3.fromRGB(100, 70, 45), Material = Enum.Material.Wood })
		part(folder, { Name = "Topiary", shape = "Ball", Size = Vector3.new(2.2, 2.2, 2.2), CFrame = ctx.at(x, 4.5, z), Color = Color3.fromRGB(55, 110, 50), Material = Enum.Material.Grass, MaterialVariant = "CodHedge" })
	else
		flowers(folder, ctx, x, 1.45, z, 1.1, 9, r)
	end
end
local function palm(folder: Instance, ctx: Ctx, x: number, z: number, r: Random)
	-- raised brick bed with a stone coping
	part(folder, { Name = "PalmBed", shape = "Cylinder", Size = Vector3.new(1.3, 3.4, 3.4), CFrame = stood(ctx.at(x, 0.65, z)), Color = Color3.fromRGB(175, 95, 70), Material = Enum.Material.Brick })
	part(folder, { Name = "PalmCoping", shape = "Cylinder", Size = Vector3.new(0.18, 3.7, 3.7), CFrame = stood(ctx.at(x, 1.38, z)), Color = Color3.fromRGB(215, 210, 195), Material = Enum.Material.Limestone })
	part(folder, { Name = "PalmSoil", shape = "Cylinder", Size = Vector3.new(0.1, 3.1, 3.1), CFrame = stood(ctx.at(x, 1.42, z)), Color = SOIL, Material = Enum.Material.Ground })
	flowers(folder, ctx, x + 0.9, 1.4, z + 0.6, 0.6, 4, r)
	-- a cabbage palm: a slim leaning trunk (or two) with a burst of spiky leaves
	local heads = if r:NextNumber() < 0.5 then 2 else 1
	for h = 1, heads do
		local lean = CFrame.Angles(math.rad(r:NextNumber(-8, 8)), r:NextNumber(0, math.pi * 2), math.rad(if heads == 2 then (h * 2 - 3) * 12 else r:NextNumber(-6, 6)))
		local height = r:NextNumber(6.5, 8.5) - (h - 1) * 1.5
		local base = ctx.at(x, 1.4, z) * lean
		part(folder, { Name = "PalmTrunk", shape = "Cylinder", Size = Vector3.new(height, 0.5, 0.5), CFrame = stood(base * CFrame.new(0, height / 2, 0)), Color = Color3.fromRGB(125, 105, 80), Material = Enum.Material.Wood })
		local top = base * CFrame.new(0, height, 0)
		local leaves = 16
		for i = 1, leaves do
			local yaw = i / leaves * math.pi * 2 + r:NextNumber(-0.15, 0.15)
			local tilt = if i % 2 == 0 then r:NextNumber(20, 45) else r:NextNumber(-35, -5) -- upright and drooping
			local leaf = CFrame.new(top.Position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(tilt), 0, 0) * CFrame.new(0, 0, -1.1)
			part(folder, { Name = "PalmLeaf", Size = Vector3.new(0.22, 0.05, 2.4), CFrame = leaf, Color = Color3.fromRGB(85 + r:NextInteger(-10, 10), 125 + r:NextInteger(-10, 15), 60), Material = Enum.Material.Grass, CanCollide = false })
		end
	end
end
local function bistro(folder: Instance, ctx: Ctx, x: number, z: number)
	local black = Color3.fromRGB(30, 32, 36)
	part(folder, { Name = "BistroTop", shape = "Cylinder", Size = Vector3.new(0.12, 2.2, 2.2), CFrame = stood(ctx.at(x, 2.6, z)), Color = Color3.fromRGB(200, 170, 120), Material = Enum.Material.Wood })
	part(folder, { Name = "BistroStem", shape = "Cylinder", Size = Vector3.new(2.5, 0.16, 0.16), CFrame = stood(ctx.at(x, 1.3, z)), Color = black, Material = Enum.Material.Metal })
	part(folder, { Name = "BistroFoot", shape = "Cylinder", Size = Vector3.new(0.1, 1.2, 1.2), CFrame = stood(ctx.at(x, 0.35, z)), Color = black, Material = Enum.Material.Metal })
	for _, side in { -1, 1 } do
		local cx = x + side * 1.8
		part(folder, { Name = "BistroSeat", Size = Vector3.new(1.1, 0.12, 1.1), CFrame = ctx.at(cx, 1.6, z), Color = Color3.fromRGB(45, 110, 80), Material = Enum.Material.Metal })
		part(folder, { Name = "BistroBack", Size = Vector3.new(0.1, 1.3, 1.1), CFrame = ctx.at(cx + side * 0.55, 2.3, z) * CFrame.Angles(0, 0, side * math.rad(-8)), Color = Color3.fromRGB(45, 110, 80), Material = Enum.Material.Metal })
		for _, dx in { -0.45, 0.45 } do
			for _, dz in { -0.45, 0.45 } do
				part(folder, { Name = "BistroLeg", Size = Vector3.new(0.08, 1.55, 0.08), CFrame = ctx.at(cx + dx, 0.78 + 0.2, z + dz), Color = black, Material = Enum.Material.Metal })
			end
		end
	end
end

local function bench(folder: Instance, ctx: Ctx, x: number, z: number, colour: Color3)
	local at = ctx.at
	part(folder, { Name = "Table", Size = Vector3.new(5, 0.4, 2.4), CFrame = at(x, 2.6, z), Color = colour })
	for _, dz in { -1.9, 1.9 } do
		part(folder, { Name = "Seat", Size = Vector3.new(5, 0.3, 0.9), CFrame = at(x, 1.5, z + dz), Color = colour })
	end
	-- A-frame legs at each end: two slanted boards and a bar under the seats
	local dark = colour:Lerp(Color3.new(0, 0, 0), 0.15)
	for _, dx in { -2, 2 } do
		for _, side in { -1, 1 } do
			part(folder, {
				Name = "Leg",
				Size = Vector3.new(0.3, 2.9, 0.35),
				CFrame = at(x + dx, 1.25, z + side * 0.85) * CFrame.Angles(-side * math.rad(28), 0, 0), -- tops lean in
				Color = dark,
			})
		end
		part(folder, { Name = "SeatBar", Size = Vector3.new(0.3, 0.3, 4.6), CFrame = at(x + dx, 1.2, z), Color = dark })
	end
end

local function umbrella(folder: Instance, ctx: Ctx, x: number, z: number, colour: Color3)
	local at = ctx.at
	part(folder, { Name = "Pole", Size = Vector3.new(0.3, 8, 0.3), CFrame = at(x, 4, z), Color = WHITE })
	part(folder, {
		Name = "Canopy",
		shape = "Cylinder",
		Size = Vector3.new(0.6, 7, 7),
		CFrame = at(x, 8, z) * CFrame.Angles(0, 0, math.pi / 2),
		Color = colour,
		CanCollide = false,
	})
	part(folder, { Name = "Top", shape = "Ball", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = at(x, 8.5, z), Color = WHITE })
end

-- Where a kitchen upgrade goes at this stage (nil = retired at this stage).
local function spots(ctx: Ctx, id: string): { Buildings.Spot }?
	if ctx.info.hide[id] then
		return nil
	end
	return ctx.info.spots[id]
end

-- A fryer (or several) at its spots; z there is where its back meets the wall.
local function kitchenFryer(folder: Instance, ctx: Ctx, id: string, size: number, colour: Color3, sparkly: boolean)
	for _, spot in spots(ctx, id) or {} do
		fryer(folder, ctx, spot.x, spot.z + 1.5 * size, size, colour, sparkly)
	end
end

-- A member of the kitchen staff, standing behind the counter.
local function chef(folder: Instance, ctx: Ctx, id: string, shirt: Color3, name: string, scale: number)
	for _, spot in spots(ctx, id) or {} do
		person(folder, ctx, spot.x, spot.z, shirt, name, scale, nil, ctx.info.floorY)
	end
end

-- A prompt for a pier ride or game. The client does the riding (see Rides);
-- only the arcade prize goes through the server (see Arcade).
local function ridePrompt(parent: BasePart, action: string, object: string, kind: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt:SetAttribute("PromptKind", kind)
	prompt.Parent = parent
	return prompt
end

local spreadOut: (folder: Folder, ctx: Ctx, id: string) -> ()

-- Pier decoration that never changes how the pier walks or clicks.
local function trimPart(folder: Instance, props: Build.PartProps): BasePart
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	return Build.part(folder, props)
end
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- cylinders lie along X; this stands them up
local IRON_TEAL = Color3.fromRGB(40, 150, 140)
local IRON_DARK = Color3.fromRGB(30, 100, 95)
local GILT = Color3.fromRGB(215, 175, 80)

local builders: { [string]: Builder } = {
	-- Van ------------------------------------------------------------------
	fryer1 = function(folder, ctx)
		kitchenFryer(folder, ctx, "fryer1", 1, Color3.fromRGB(150, 150, 150), false)
	end,
	shakers = function(folder, ctx)
		onCounter(folder, ctx, -1.5, "Salt", WHITE, 0.9)
		onCounter(folder, ctx, -0.6, "Vinegar", Color3.fromRGB(150, 80, 40), 1.4)
	end,
	cod = function(folder, ctx)
		fish(folder, ctx.at(2, ctx.info.roofY + 2.7, 4), 1.2, Color3.fromRGB(230, 160, 60))
	end,
	vansign = function(folder, ctx)
		local board = part(folder, {
			Name = "Sign",
			Size = Vector3.new(12, 3, 0.4),
			CFrame = ctx.at(0, ctx.info.roofY + 2, 7.2) * CFrame.Angles(0, math.pi, 0),
			Color = Color3.fromRGB(30, 90, 170),
		})
		-- hand-painted sign art, or plain text if the picture isn't available
		if not Build.decal(board, "shop_sign", Enum.NormalId.Front) then
			Build.label(board, Enum.NormalId.Front, "COD ALMIGHTY", Color3.fromRGB(255, 230, 90))
		end
		-- bolted to the roof on two steel legs
		for _, x in { -4.5, 4.5 } do
			part(folder, { Name = "SignLeg", Size = Vector3.new(0.3, 0.6, 0.3), CFrame = ctx.at(x, ctx.info.roofY + 0.3, 7.2), Color = STEEL })
		end
	end,
	sausage = function(folder, ctx)
		part(folder, {
			Name = "Sausage",
			shape = "Cylinder",
			Size = Vector3.new(3, 0.8, 0.8),
			CFrame = ctx.at(-4, ctx.info.roofY + 2.5, 4) * CFrame.Angles(0, 0, math.rad(20)),
			Color = Color3.fromRGB(190, 95, 60),
		})
		-- speared on a giant fork stood on the roof
		part(folder, { Name = "SausageFork", Size = Vector3.new(0.25, 2.3, 0.25), CFrame = ctx.at(-4, ctx.info.roofY + 1.15, 4), Color = STEEL })
		for _, dz in { -0.25, 0.25 } do
			part(folder, { Name = "SausageFork", Size = Vector3.new(0.12, 0.9, 0.12), CFrame = ctx.at(-4, ctx.info.roofY + 2.6, 4 + dz), Color = STEEL })
		end
	end,
	deckchairs = function(folder, ctx)
		local at = ctx.at
		local colours = { Color3.fromRGB(240, 70, 70), Color3.fromRGB(70, 130, 240), Color3.fromRGB(70, 190, 110) }
		for i, pos in { { 15, 1 }, { 19, -3 }, { 15, -5 } } do
			local x, z = pos[1], pos[2]
			part(folder, { Name = "ChairSeat", Size = Vector3.new(2.4, 0.3, 2.2), CFrame = at(x, 1.2, z), Color = colours[i] })
			part(folder, {
				Name = "ChairBack",
				Size = Vector3.new(2.4, 2.6, 0.3),
				CFrame = at(x, 2.2, z - 1.2) * CFrame.Angles(math.rad(-25), 0, 0),
				Color = colours[i],
			})
			part(folder, {
				Name = "ChairFrame",
				Size = Vector3.new(2.6, 1.1, 0.2),
				CFrame = at(x, 0.55, z + 0.9),
				Color = Color3.fromRGB(170, 120, 70),
			})
		end
	end,
	fryer2 = function(folder, ctx)
		kitchenFryer(folder, ctx, "fryer2", 1, Color3.fromRGB(255, 120, 170), true)
	end,
	dave = function(folder, ctx)
		chef(folder, ctx, "dave", Color3.fromRGB(60, 160, 220), "Dave", 1)
	end,
	bunting = function(folder, ctx)
		local colours = { Color3.fromRGB(255, 90, 90), GOLD, Color3.fromRGB(90, 180, 255), Color3.fromRGB(120, 220, 120) }
		for side = -1, 1, 2 do
			part(folder, { Name = "Pole", Size = Vector3.new(0.5, 12, 0.5), CFrame = ctx.at(side * 11, 6, 16), Color = WHITE })
		end
		-- cord from pole top to pole top with pennants along it
		Build.bunting(folder, ctx.at(-11, 11.7, 16).Position, ctx.at(11, 11.7, 16).Position, { sag = 1.2, colours = colours, size = 1.2 })
	end,
	kiosk = function() end, -- the Kiosk building itself (see Buildings)

	-- Kiosk ----------------------------------------------------------------
	peas = function(folder, ctx)
		onCounter(folder, ctx, 1.2, "MushyPeas", Color3.fromRGB(110, 190, 60), 0.6)
	end,
	fryer3 = function(folder, ctx)
		kitchenFryer(folder, ctx, "fryer3", 1, STEEL, false)
	end,
	curry = function(folder, ctx)
		onCounter(folder, ctx, 2.3, "CurrySauce", Color3.fromRGB(230, 150, 30), 1)
	end,
	neonsign = function(folder, ctx)
		local at = ctx.at
		local y = ctx.info.roofY + 4.6
		fish(folder, at(-3.5, y, 5.5), 1, Color3.fromRGB(80, 230, 255), Enum.Material.Neon)
		fish(folder, at(3.5, y, 5.5) * CFrame.Angles(0, math.pi, 0), 1, Color3.fromRGB(255, 90, 200), Enum.Material.Neon)
	end,
	benches = function(folder, ctx)
		bench(folder, ctx, -19.5, 14.5, Color3.fromRGB(170, 120, 70)) -- clear of the bunting pole
		bench(folder, ctx, 20.5, 15.5, Color3.fromRGB(170, 120, 70))
	end,
	pat = function(folder, ctx)
		chef(folder, ctx, "pat", Color3.fromRGB(230, 90, 150), "Auntie Pat", 1)
	end,
	umbrellas = function(folder, ctx)
		umbrella(folder, ctx, -19.5, 14.5, Color3.fromRGB(240, 80, 80))
		umbrella(folder, ctx, 20.5, 15.5, Color3.fromRGB(80, 170, 240))
	end,
	eggs = function(folder, ctx)
		local jar = part(folder, {
			Name = "EggJar",
			shape = "Cylinder",
			Size = Vector3.new(1.4, 1.1, 1.1),
			CFrame = ctx.at(3.4, 4.75, 8.8) * CFrame.Angles(0, 0, math.pi / 2),
			Color = Color3.fromRGB(220, 240, 200),
			Material = Enum.Material.Glass,
			Transparency = 0.4,
		})
		for i = 0, 2 do
			part(folder, {
				Name = "Egg",
				shape = "Ball",
				Size = Vector3.new(0.4, 0.5, 0.4),
				CFrame = ctx.at(3.4, 4.45 + i * 0.3, 8.8),
				Color = Color3.fromRGB(250, 245, 230),
			})
		end
		local _ = jar
	end,
	fryer4 = function(folder, ctx)
		kitchenFryer(folder, ctx, "fryer4", 1.15, Color3.fromRGB(240, 70, 60), true)
	end,
	baskets = function(folder, ctx)
		local at = ctx.at
		local x = ctx.info.halfWidth - 0.5
		local y = ctx.info.roofY - 2.5
		for _, side in { -1, 1 } do
			part(folder, {
				Name = "Basket",
				shape = "Ball",
				Size = Vector3.new(1.8, 1.4, 1.8),
				CFrame = at(side * x, y, 8.5),
				Color = Color3.fromRGB(80, 170, 70),
			})
			for i = 0, 3 do
				part(folder, {
					Name = "Flower",
					shape = "Ball",
					Size = Vector3.new(0.5, 0.5, 0.5),
					CFrame = at(side * x + math.cos(i * 1.6) * 0.7, y + 0.6, 8.5 + math.sin(i * 1.6) * 0.7),
					Color = if i % 2 == 0 then Color3.fromRGB(255, 100, 160) else GOLD,
				})
			end
		end
	end,
	pebbles = function(folder, ctx)
		local r = Random.new(42)
		for i = 0, 11 do
			for _, x in { -4.6, 4.6 } do
				part(folder, {
					Name = "Pebble",
					shape = "Ball",
					Size = Vector3.new(0.7, 0.4, 0.6) * r:NextNumber(0.8, 1.4),
					CFrame = ctx.at(x + r:NextNumber(-0.3, 0.3), 0.25, 10 + i * 0.9),
					Color = Color3.fromRGB(150 + r:NextInteger(0, 50), 150 + r:NextInteger(0, 40), 150),
					CanCollide = false,
				})
			end
		end
	end,
	tubs = function(folder, ctx)
		local r = Random.new(11)
		tub(folder, ctx, -8, 19, r, true)
		tub(folder, ctx, 8, 19, r, true)
		tub(folder, ctx, -24.5, 19, r, false)
		tub(folder, ctx, 30, 18, r, false)
	end,
	borders = function(folder, ctx)
		local r = Random.new(23)
		for _, run in { { -30.9, -18, 2 }, { 30.7, -10, 10 } } do
			local x, z0, z1 = run[1], run[2], run[3]
			local len = z1 - z0
			part(folder, { Name = "BorderSoil", Size = Vector3.new(1.6, 0.16, len), CFrame = ctx.at(x, 0.24, (z0 + z1) / 2), Color = SOIL, Material = Enum.Material.Ground, CanCollide = false })
			part(folder, { Name = "BorderEdge", Size = Vector3.new(0.12, 0.35, len), CFrame = ctx.at(x - math.sign(x) * 0.95, 0.3, (z0 + z1) / 2), Color = Color3.fromRGB(110, 80, 55), Material = Enum.Material.Wood, CanCollide = false })
			local z = z0 + 1.2
			local i = 0
			while z < z1 - 1 do
				if i % 2 == 0 then
					part(folder, { Name = "Shrub", shape = "Ball", Size = Vector3.new(1.7, 1.5, 1.7) * r:NextNumber(0.85, 1.15), CFrame = ctx.at(x, 0.85, z), Color = Color3.fromRGB(55, 105 + r:NextInteger(0, 25), 50), Material = Enum.Material.Grass, MaterialVariant = "CodHedge", CanCollide = false })
				else
					flowers(folder, ctx, x, 0.3, z, 0.75, 6, r)
				end
				z += 1.9
				i += 1
			end
		end
	end,
	shop = function() end, -- the Shop building itself (see Buildings)

	-- Shop -----------------------------------------------------------------
	gravy = function(folder, ctx)
		onCounter(folder, ctx, -2.8, "GravyJug", Color3.fromRGB(120, 70, 40), 1.2)
	end,
	range = function(folder, ctx)
		local floorY = ctx.info.floorY
		for _, spot in spots(ctx, "range") or {} do
			local cz = spot.z + 3.5
			local range = part(folder, { Name = "Range", Size = Vector3.new(4, 4, 7), CFrame = ctx.at(spot.x, floorY + 2, cz), Color = STEEL, Material = Enum.Material.Metal })
			Build.texture(range, "steel", 4, 4)
			CollectionService:AddTag(range, "Fryer")
			for _, dz in { -2, 0, 2 } do
				local oil = part(folder, {
					Name = "Oil",
					Size = Vector3.new(3, 0.2, 1.5),
					CFrame = ctx.at(spot.x, floorY + 4.05, cz + dz),
					Color = OIL,
					Material = Enum.Material.Neon,
				})
				steam(oil, 3)
			end
		end
	end,
	barry = function(folder, ctx)
		chef(folder, ctx, "barry", Color3.fromRGB(250, 250, 250), "Big Barry", 1.35)
	end,
	booths = function(folder, ctx)
		-- two red booths side by side in the Shop's sit-in corner
		local function at(x: number, y: number, z: number): CFrame
			return ctx.at(x, y + ctx.info.floorY, z)
		end
		local bz = -3.2
		for _, x in { -11.6, -7.7 } do
			part(folder, { Name = "BoothTable", Size = Vector3.new(3.6, 0.4, 2.4), CFrame = at(x, 2.6, bz), Color = WHITE })
			part(folder, { Name = "TableLeg", Size = Vector3.new(0.4, 2.4, 0.4), CFrame = at(x, 1.2, bz), Color = STEEL })
			for _, dz in { -2.2, 2.2 } do
				part(folder, {
					Name = "BoothSeat",
					Size = Vector3.new(3.6, 1.6, 1.6),
					CFrame = at(x, 0.8, bz + dz),
					Color = Color3.fromRGB(220, 50, 60),
				})
				part(folder, {
					Name = "BoothBack",
					Size = Vector3.new(3.6, 2.4, 0.5),
					CFrame = at(x, 2.8, bz + dz * 1.25),
					Color = Color3.fromRGB(220, 50, 60),
				})
			end
		end
	end,
	statue = function(folder, ctx)
		local at = ctx.at
		local marble = Color3.fromRGB(225, 225, 230)
		-- stepped marble plinth with a plaque
		part(folder, { Name = "PlinthStep", Size = Vector3.new(6, 0.8, 6), CFrame = at(19, 0.4, -16), Color = marble, Material = Enum.Material.Marble })
		local plinth = part(folder, { Name = "Plinth", Size = Vector3.new(4.4, 3, 4.4), CFrame = at(19, 2.3, -16), Color = marble, Material = Enum.Material.Marble })
		local plaque = Build.label(plinth, Enum.NormalId.Back, "OUR\nCOD", Color3.fromRGB(120, 85, 20))
		plaque.Font = Enum.Font.Bodoni
		part(folder, { Name = "PlinthTop", Size = Vector3.new(5, 0.6, 5), CFrame = at(19, 4.1, -16), Color = marble, Material = Enum.Material.Marble })
		-- a big bronze cod leaping off it, tail on the plinth
		local bronze = Color3.fromRGB(190, 140, 70)
		local cf = at(19, 8.6, -16) * CFrame.Angles(0, math.rad(-20), math.rad(-75))
		part(folder, { Name = "CodBody", shape = "Ball", Size = Vector3.new(6.5, 3.2, 2), CFrame = cf, Color = bronze, Material = Enum.Material.Metal })
		part(folder, { Name = "CodHead", shape = "Ball", Size = Vector3.new(2.6, 2.6, 1.9), CFrame = cf * CFrame.new(-2.6, 0.1, 0), Color = bronze, Material = Enum.Material.Metal })
		for side = -1, 1, 2 do
			part(folder, {
				Name = "CodTail",
				shape = "Wedge",
				Size = Vector3.new(0.4, 1.6, 2.4),
				CFrame = cf * CFrame.new(3.9, side * 0.9, 0) * CFrame.Angles(0, math.pi / 2, if side == 1 then 0 else math.pi),
				Color = bronze,
				Material = Enum.Material.Metal,
			})
			part(folder, {
				Name = "CodEye",
				shape = "Ball",
				Size = Vector3.new(0.6, 0.6, 0.3),
				CFrame = cf * CFrame.new(-3.1, 0.5, side * 0.85),
				Color = Color3.fromRGB(30, 25, 20),
			})
		end
		part(folder, { Name = "CodFin", shape = "Wedge", Size = Vector3.new(0.3, 1.2, 2), CFrame = cf * CFrame.new(0.2, 1.8, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = bronze, Material = Enum.Material.Metal })
		-- and a crown, obviously
		local crown = part(folder, {
			Name = "CodCrown",
			shape = "Cylinder",
			Size = Vector3.new(0.9, 2, 2),
			CFrame = cf * CFrame.new(-4.3, 0, 0), -- the body's long axis is nearly upright
			Color = GOLD,
			Material = Enum.Material.Neon,
		})
		local shine = Instance.new("Sparkles")
		shine.SparkleColor = GOLD
		shine.Parent = crown
		-- spotlights on the ground pointing up at it
		for _, dx in { -3.4, 3.4 } do
			-- a flush brass ring set in the grass with a glowing lens
			local upright = CFrame.Angles(0, 0, math.pi / 2) -- cylinders lie along X
			part(folder, {
				Name = "Uplight",
				shape = "Cylinder",
				Size = Vector3.new(0.2, 1.1, 1.1),
				CFrame = at(19 + dx, 0.1, -12.5) * upright,
				Color = Color3.fromRGB(180, 140, 70),
				Material = Enum.Material.Metal,
			})
			local lamp = part(folder, {
				Name = "UplightLens",
				shape = "Cylinder",
				Size = Vector3.new(0.06, 0.75, 0.75),
				CFrame = at(19 + dx, 0.22, -12.5) * upright,
				Color = Color3.fromRGB(255, 240, 200),
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
			local light = Instance.new("SpotLight")
			light.Face = Enum.NormalId.Right -- the cylinder's top after turning it upright
			light.Angle = 50
			light.Range = 14
			light.Brightness = 3
			light.Color = Color3.fromRGB(255, 230, 170)
			light.Parent = lamp
		end
	end,
	lights = function(folder, ctx)
		local w = ctx.info.halfWidth
		local colours = { GOLD, Color3.fromRGB(255, 120, 160), Color3.fromRGB(120, 220, 255), WHITE }
		local n = 14
		for i = 0, n - 1 do
			local x = -w + (2 * w) * (i + 0.5) / n
			local sag = math.sin((i + 0.5) / n * math.pi) * 0.8
			if i == 0 then
				local points = {}
				for k = 0, 20 do
					local t = k / 20
					table.insert(points, ctx.at(-w + 2 * w * t, ctx.info.roofY - 0.55 - math.sin(t * math.pi) * 0.8, 8).Position)
				end
				Build.rope(folder, points, Color3.fromRGB(40, 60, 40))
			end
			part(folder, {
				Name = "Bulb",
				shape = "Ball",
				Size = Vector3.new(0.5, 0.5, 0.5),
				CFrame = ctx.at(x, ctx.info.roofY - 0.8 - sag, 8),
				Color = colours[(i % #colours) + 1],
				Material = Enum.Material.Neon,
				CanCollide = false,
				CastShadow = false,
			})
		end
	end,
	palms = function(folder, ctx)
		local r = Random.new(37)
		palm(folder, ctx, -30.2, 18.2, r)
		palm(folder, ctx, 27, 7, r)
	end,
	patio = function(folder, ctx)
		local x0, x1, z0, z1 = -29.5, -24.6, -18, -4
		local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
		part(folder, { Name = "Patio", Size = Vector3.new(x1 - x0, 0.14, z1 - z0), CFrame = ctx.at(cx, 0.27, cz), Color = Color3.fromRGB(205, 195, 175), Material = Enum.Material.Pavement, CanCollide = false })
		-- a brick kerb round the edge
		local kerb = Color3.fromRGB(165, 90, 65)
		for _, e in { { cx, z0, x1 - x0 + 0.4, 0.4 }, { cx, z1, x1 - x0 + 0.4, 0.4 }, { x0, cz, 0.4, z1 - z0 }, { x1, cz, 0.4, z1 - z0 } } do
			part(folder, { Name = "PatioKerb", Size = Vector3.new(e[3], 0.3, e[4]), CFrame = ctx.at(e[1], 0.3, e[2]), Color = kerb, Material = Enum.Material.Brick, CanCollide = false })
		end
		for _, t in { { -27.2, -15 }, { -27.2, -7.2 } } do
			bistro(folder, ctx, t[1], t[2])
		end
		-- a patio heater: a tall post, a gas bottle base and a reflector hood
		local steel = Color3.fromRGB(150, 155, 160)
		part(folder, { Name = "HeaterBase", shape = "Cylinder", Size = Vector3.new(1.4, 1.2, 1.2), CFrame = stood(ctx.at(-29.1, 1.0, -11.1)), Color = steel, Material = Enum.Material.Metal })
		part(folder, { Name = "HeaterPost", shape = "Cylinder", Size = Vector3.new(5.5, 0.22, 0.22), CFrame = stood(ctx.at(-29.1, 4.4, -11.1)), Color = steel, Material = Enum.Material.Metal })
		part(folder, { Name = "HeaterBurner", shape = "Cylinder", Size = Vector3.new(0.6, 0.6, 0.6), CFrame = stood(ctx.at(-29.1, 7.3, -11.1)), Color = Color3.fromRGB(255, 120, 40), Material = Enum.Material.Neon })
		part(folder, { Name = "HeaterHood", shape = "Cylinder", Size = Vector3.new(0.15, 2.6, 2.6), CFrame = stood(ctx.at(-29.1, 7.75, -11.1)), Color = steel, Material = Enum.Material.Metal })
	end,
	priya = function(folder, ctx)
		person(folder, ctx, 7, 12.5, Color3.fromRGB(40, 40, 40), "Priya", 1)
	end,
	floor = function(folder, ctx)
		-- black and white tiles over the whole inside of the Shop
		local cols, rows = 10, 5
		local x0, x1, z0, z1 = -13.6, 13.6, -6.1, 7.1
		local w, d = (x1 - x0) / cols, (z1 - z0) / rows
		for ix = 0, cols - 1 do
			for iz = 0, rows - 1 do
				part(folder, {
					Name = "Tile",
					Size = Vector3.new(w, 0.05, d),
					CFrame = ctx.at(x0 + w * (ix + 0.5), ctx.info.floorY + 0.02, z0 + d * (iz + 0.5)),
					Color = if (ix + iz) % 2 == 0 then Color3.fromRGB(30, 30, 30) else WHITE,
					CanCollide = false,
					CastShadow = false,
				})
			end
		end
	end,
	jukebox = function(folder, ctx)
		local at = ctx.at
		part(folder, {
			Name = "Jukebox",
			Size = Vector3.new(2.6, 4.5, 2),
			CFrame = at(-12.6, ctx.info.floorY + 2.25, 2.2) * CFrame.Angles(0, math.pi / 2, 0),
			Color = Color3.fromRGB(200, 60, 140),
		})
		local top = part(folder, {
			Name = "JukeboxTop",
			shape = "Cylinder",
			Size = Vector3.new(2, 2.6, 2.6),
			CFrame = at(-12.6, ctx.info.floorY + 4.5, 2.2),
			Color = GOLD,
			Material = Enum.Material.Neon,
		})
		local notes = Instance.new("Sparkles")
		notes.SparkleColor = Color3.fromRGB(255, 150, 220)
		notes.Parent = top
	end,
	megafryer = function(folder, ctx)
		kitchenFryer(folder, ctx, "megafryer", 1.6, Color3.fromRGB(40, 40, 50), true)
	end,
	display = function(folder, ctx)
		local at = ctx.at
		local cabinet = part(folder, { Name = "Cabinet", Size = Vector3.new(3.6, 3, 1.6), CFrame = at(10.5, 1.5, 8.6), Color = STEEL, Material = Enum.Material.Metal })
		Build.texture(cabinet, "steel", 4, 4)
		part(folder, {
			Name = "Glass",
			Size = Vector3.new(3.6, 1.4, 1.6),
			CFrame = at(10.5, 3.7, 8.6),
			Color = Color3.fromRGB(200, 240, 255),
			Material = Enum.Material.Glass,
			Transparency = 0.5,
		})
		fish(folder, at(10.5, 3.4, 8.6), 0.6, Color3.fromRGB(230, 160, 60))
	end,
	fountain = function(folder, ctx)
		local x, z = -28.2, 6.5
		local stone = Color3.fromRGB(215, 210, 198)
		local water = Color3.fromRGB(90, 160, 190)
		part(folder, { Name = "FountainBasin", shape = "Cylinder", Size = Vector3.new(1.2, 5.6, 5.6), CFrame = stood(ctx.at(x, 0.85, z)), Color = stone, Material = Enum.Material.Limestone })
		part(folder, { Name = "FountainRim", shape = "Cylinder", Size = Vector3.new(0.25, 6, 6), CFrame = stood(ctx.at(x, 1.5, z)), Color = stone:Lerp(Color3.new(1, 1, 1), 0.2), Material = Enum.Material.Limestone })
		part(folder, { Name = "FountainWater", shape = "Cylinder", Size = Vector3.new(0.1, 5.2, 5.2), CFrame = stood(ctx.at(x, 1.5, z)), Color = water, Material = Enum.Material.Glass, Transparency = 0.25, CanCollide = false })
		part(folder, { Name = "FountainColumn", shape = "Cylinder", Size = Vector3.new(2.4, 0.9, 0.9), CFrame = stood(ctx.at(x, 2.6, z)), Color = stone, Material = Enum.Material.Limestone })
		part(folder, { Name = "FountainBowl", shape = "Cylinder", Size = Vector3.new(0.5, 2.6, 2.6), CFrame = stood(ctx.at(x, 3.9, z)), Color = stone, Material = Enum.Material.Limestone })
		part(folder, { Name = "FountainBowlWater", shape = "Cylinder", Size = Vector3.new(0.06, 2.3, 2.3), CFrame = stood(ctx.at(x, 4.13, z)), Color = water, Material = Enum.Material.Glass, Transparency = 0.25, CanCollide = false })
		-- a bronze cod leaping out of the top bowl, spouting water
		fish(folder, ctx.at(x, 5.1, z) * CFrame.Angles(0, 0, math.rad(-60)), 0.45, Color3.fromRGB(180, 130, 60), Enum.Material.Metal)
		local spout = part(folder, { Name = "FountainSpout", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = ctx.at(x - 0.5, 6.1, z), Color = water, Transparency = 1, CanCollide = false })
		local spray = Instance.new("ParticleEmitter")
		spray.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
		spray.Size = NumberSequence.new(0.25, 0.05)
		spray.Transparency = NumberSequence.new(0.2, 1)
		spray.Lifetime = NumberRange.new(0.7, 1)
		spray.Rate = 40
		spray.Speed = NumberRange.new(5, 6)
		spray.SpreadAngle = Vector2.new(12, 12)
		spray.Acceleration = Vector3.new(0, -18, 0)
		spray.EmissionDirection = Enum.NormalId.Top
		spray.Parent = spout
		-- and little bubblers around the bowl edge
		for i = 0, 3 do
			local a = i / 4 * math.pi * 2
			local jet = part(folder, { Name = "FountainJet", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = ctx.at(x + math.cos(a) * 2.2, 1.6, z + math.sin(a) * 2.2), Color = water, Transparency = 1, CanCollide = false })
			local p = spray:Clone()
			p.Rate = 12
			p.Speed = NumberRange.new(3, 4)
			p.Parent = jet
		end
	end,
	goldsign = function(folder, ctx)
		roofSign(folder, ctx, "COD ALMIGHTY", 8.5, 16, 3.6, Color3.fromRGB(40, 30, 10), GOLD)
		fish(folder, ctx.at(0, ctx.info.roofY + 12.4, 6.8), 1.6, GOLD, Enum.Material.Neon)
	end,
	-- Pier -------------------------------------------------------------------
	-- Everything stands on the pier's deck (Buildings.Pier); the platform at
	-- the end is x -12..15, z 92..124, and a path down its middle (x -1..4)
	-- is kept clear so you can walk straight to the big wheel.
	pier = function() end, -- the pier itself (see Buildings)
	pierlamps = function(folder, ctx)
		-- Victorian double lamps, about 4 m tall like real promenade lamps:
		-- a fluted iron column on a foot, gilt collars, a crossarm along the
		-- rail and a lantern at each end (warm glass that glows at night)
		local P = Buildings.Pier
		local function lamp(x: number, z: number, alongX: boolean?)
			local base = ctx.at(x, P.y, z) * (if alongX then CFrame.Angles(0, math.pi / 2, 0) else CFrame.identity)
			trimPart(folder, { Name = "PierLampFoot", Size = Vector3.new(1.1, 0.8, 1.1), CFrame = base * CFrame.new(0, 0.4, 0), Color = IRON_DARK, Material = Enum.Material.Metal })
			part(folder, { Name = "PierLampPost", shape = "Cylinder", Size = Vector3.new(11.2, 0.55, 0.55), CFrame = base * CFrame.new(0, 5.6, 0) * UPRIGHT, Color = IRON_TEAL, Material = Enum.Material.Metal })
			for _, y in { 1.1, 5.9, 10.6 } do
				trimPart(folder, { Name = "PierLampCollar", shape = "Cylinder", Size = Vector3.new(0.35, 0.85, 0.85), CFrame = base * CFrame.new(0, y, 0) * UPRIGHT, Color = GILT, Material = Enum.Material.Metal })
			end
			trimPart(folder, { Name = "PierLampArm", Size = Vector3.new(0.25, 0.25, 3.1), CFrame = base * CFrame.new(0, 11.05, 0), Color = IRON_TEAL, Material = Enum.Material.Metal })
			trimPart(folder, { Name = "PierLampFinial", shape = "Ball", Size = Vector3.new(0.6, 0.6, 0.6), CFrame = base * CFrame.new(0, 11.5, 0), Color = GILT, Material = Enum.Material.Metal })
			for k, dz in { -1.55, 1.55 } do
				local lantern = base * CFrame.new(0, 10.1, dz)
				trimPart(folder, { Name = "PierLampHanger", Size = Vector3.new(0.14, 0.7, 0.14), CFrame = base * CFrame.new(0, 10.7, dz), Color = IRON_TEAL, Material = Enum.Material.Metal })
				trimPart(folder, { Name = "PierLampCap", Size = Vector3.new(1.05, 0.2, 1.05), CFrame = lantern * CFrame.new(0, 0.63, 0), Color = IRON_TEAL, Material = Enum.Material.Metal })
				local glass = trimPart(folder, {
					Name = "PierLampGlobe",
					Size = Vector3.new(0.8, 1.05, 0.8),
					CFrame = lantern,
					Color = Color3.fromRGB(255, 240, 200),
					Material = Enum.Material.Neon,
				})
				CollectionService:AddTag(glass, "NightGlow")
				trimPart(folder, { Name = "PierLampBase", Size = Vector3.new(0.85, 0.16, 0.85), CFrame = lantern * CFrame.new(0, -0.6, 0), Color = IRON_TEAL, Material = Enum.Material.Metal })
				if k == 1 then
					local light = Instance.new("PointLight")
					light.Range = 18
					light.Brightness = 0.8
					light.Color = Color3.fromRGB(255, 220, 160)
					light.Parent = glass
				end
			end
		end
		-- down both sides of the walkway, staggered
		for z = 44, 88, 14 do
			lamp(P.x0 + 0.15, z)
			if z + 7 < P.platZ0 - 3 then -- the last one would stand in the pier sign
				lamp(P.x1 - 0.15, z + 7)
			end
		end
		-- round the platform: the corners, then along each rail
		local w0, w1, f, e = P.platX0 + 0.15, P.platX1 - 0.15, P.platZ0 + 0.15, P.platZ1 - 0.15
		for _, c in { { w0, f + 1.8 }, { w1, f + 1.8 }, { w0, e - 1.8 }, { w0, 116 }, { w0, 138 }, { w1, 104 }, { w1, 132 } } do -- (the arcade fills the far right corner)
			lamp(c[1], c[2])
		end
		for _, x in { -22, 25 } do
			lamp(x, f, true)
		end
		for _, x in { -27, -1 } do
			lamp(x, e, true)
		end
	end,
	pierkiosk = function(folder, ctx)
		-- a white timber kiosk (about 3 m square, 3.2 m tall) at the front
		-- right of the platform, serving through a hatch at counter height
		-- towards the middle; its fryer cooks like any other
		local P = Buildings.Pier
		local y = P.y
		local white = Color3.fromRGB(245, 245, 240)
		local x0, x1, z0, z1, h = 11, 20, 95, 104, 9.5
		local hatch0, hatch1 = 3.1, 6.6 -- counter at about 1.05 m, hatch top at 2.2 m
		local function wallPart(name: string, cx: number, cy: number, cz: number, sx: number, sy: number, sz: number)
			local w = part(folder, { Name = name, Size = Vector3.new(sx, sy, sz), CFrame = ctx.at(cx, y + cy, cz), Color = white, Material = Enum.Material.WoodPlanks })
			Build.texture(w, "planks", 4, 2, Build.SIDE_FACES, white)
		end
		wallPart("KioskBack", x1 - 0.25, h / 2, (z0 + z1) / 2, 0.5, h, z1 - z0)
		wallPart("KioskSide", (x0 + x1) / 2, h / 2, z0 + 0.25, x1 - x0, h, 0.5)
		wallPart("KioskSide", (x0 + x1) / 2, h / 2, z1 - 0.25, x1 - x0, h, 0.5)
		-- front: solid below and above a wide serving hatch
		wallPart("KioskFront", x0 + 0.25, hatch0 / 2, (z0 + z1) / 2, 0.5, hatch0, z1 - z0)
		wallPart("KioskFront", x0 + 0.25, (hatch1 + h) / 2, (z0 + z1) / 2, 0.5, h - hatch1, z1 - z0)
		part(folder, { Name = "KioskCounter", Size = Vector3.new(1.6, 0.3, z1 - z0 - 1), CFrame = ctx.at(x0 - 0.1, y + hatch0 + 0.15, (z0 + z1) / 2), Color = IRON_TEAL })
		part(folder, { Name = "KioskRoof", Size = Vector3.new(x1 - x0 + 1.4, 0.6, z1 - z0 + 1.4), CFrame = ctx.at((x0 + x1) / 2, y + h + 0.3, (z0 + z1) / 2), Color = IRON_TEAL })
		-- trim: teal corner boards, a white fascia round the roof, a menu board
		for _, cx in { x0, x1 } do
			for _, cz in { z0, z1 } do
				trimPart(folder, { Name = "KioskCorner", Size = Vector3.new(0.4, h, 0.4), CFrame = ctx.at(cx, y + h / 2, cz), Color = IRON_TEAL })
			end
		end
		trimPart(folder, { Name = "KioskFascia", Size = Vector3.new(x1 - x0 + 1.5, 0.45, z1 - z0 + 1.5), CFrame = ctx.at((x0 + x1) / 2, y + h + 0.05, (z0 + z1) / 2), Color = WHITE })
		trimPart(folder, { Name = "KioskHatchFrame", Size = Vector3.new(0.7, 0.25, z1 - z0), CFrame = ctx.at(x0 + 0.25, y + hatch1 + 0.05, (z0 + z1) / 2), Color = IRON_TEAL })
		local menuBoard = trimPart(folder, { Name = "KioskMenu", Size = Vector3.new(0.1, 2.4, 1.9), CFrame = ctx.at(x0 - 0.05, y + 1.6, z0 + 1.6), Color = Color3.fromRGB(40, 40, 40) })
		Build.decal(menuBoard, "chalkboard", Enum.NormalId.Left)
		-- striped awning over the hatch
		for i = 0, 8 do
			part(folder, {
				Name = "KioskAwning",
				Size = Vector3.new(2.4, 0.2, 1),
				CFrame = ctx.at(x0 - 1, y + hatch1 + 0.6, z0 + 0.5 + i) * CFrame.Angles(0, 0, math.rad(-20)),
				Color = if i % 2 == 0 then Color3.fromRGB(230, 70, 70) else WHITE,
				CanCollide = false,
			})
		end
		local sign = part(folder, { Name = "KioskSign", Size = Vector3.new(0.25, 1.8, 7), CFrame = ctx.at(x0 - 0.2, y + h + 1.5, (z0 + z1) / 2), Color = Color3.fromRGB(30, 60, 120) })
		Build.label(sign, Enum.NormalId.Left, "CHIPS", Color3.fromRGB(255, 220, 80))
		local inside = { at = ctx.at, info = table.clone(ctx.info) }
		inside.info.floorY = y
		fryer(folder, inside, 17.6, 99.5, 0.6, Color3.fromRGB(70, 160, 200), false)
	end,
	sam = function(folder, ctx)
		person(folder, ctx, 13, 101.5, Color3.fromRGB(70, 160, 200), "Seaside Sam", 1, nil, Buildings.Pier.y)
	end,
	candyfloss = function(folder, ctx)
		-- a seaside candy floss cart about 2 m long, counter at about 1 m,
		-- on proper cart wheels, under a striped canopy at 2.4 m
		local y = Buildings.Pier.y
		local pink = Color3.fromRGB(255, 150, 200)
		local cx, cz = -6, 124
		local L, D = 5.6, 2.8
		part(folder, { Name = "CartBody", Size = Vector3.new(L, 2.2, D), CFrame = ctx.at(cx, y + 2, cz), Color = pink })
		trimPart(folder, { Name = "CartTrim", Size = Vector3.new(L + 0.1, 0.2, D + 0.1), CFrame = ctx.at(cx, y + 0.95, cz), Color = WHITE })
		trimPart(folder, { Name = "CartTop", Size = Vector3.new(L + 0.3, 0.2, D + 0.3), CFrame = ctx.at(cx, y + 3.15, cz), Color = WHITE })
		trimPart(folder, { Name = "CartPanel", Size = Vector3.new(L - 1, 1.4, 0.05), CFrame = ctx.at(cx, y + 2, cz - D / 2 - 0.03), Color = Color3.fromRGB(255, 225, 240) })
		trimPart(folder, { Name = "FlossDrum", shape = "Cylinder", Size = Vector3.new(0.8, 2, 2), CFrame = ctx.at(cx + 1, y + 3.65, cz) * UPRIGHT, Color = Color3.fromRGB(230, 230, 235), Material = Enum.Material.Metal })
		for _, dx in { -1.8, 1.8 } do
			for _, side in { -1, 1 } do
				trimPart(folder, { Name = "CartWheel", shape = "Cylinder", Size = Vector3.new(0.3, 2, 2), CFrame = ctx.at(cx + dx, y + 1, cz + side * (D / 2 + 0.2)) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(40, 40, 45) })
				trimPart(folder, { Name = "CartHub", shape = "Cylinder", Size = Vector3.new(0.35, 0.55, 0.55), CFrame = ctx.at(cx + dx, y + 1, cz + side * (D / 2 + 0.25)) * CFrame.Angles(0, math.pi / 2, 0), Color = GILT, Material = Enum.Material.Metal })
			end
		end
		trimPart(folder, { Name = "CartHandle", Size = Vector3.new(0.2, 0.2, 2.4), CFrame = ctx.at(cx - L / 2 - 0.8, y + 3.1, cz), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood })
		for _, dz in { -1, 1 } do
			trimPart(folder, { Name = "CartHandleArm", Size = Vector3.new(0.9, 0.2, 0.2), CFrame = ctx.at(cx - L / 2 - 0.4, y + 3.1, cz + dz), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood })
		end
		-- two poles hold up a striped canopy
		for _, dx in { -L / 2 + 0.3, L / 2 - 0.3 } do
			part(folder, { Name = "CartPole", Size = Vector3.new(0.25, 4, 0.25), CFrame = ctx.at(cx + dx, y + 5.2, cz), Color = WHITE })
		end
		trimPart(folder, { Name = "CartCanopyRib", Size = Vector3.new(L + 0.4, 0.15, 0.15), CFrame = ctx.at(cx, y + 7.25, cz), Color = WHITE })
		for i = 0, 6 do
			trimPart(folder, {
				Name = "CartCanopy",
				Size = Vector3.new(L + 0.8, 0.15, 0.7),
				CFrame = ctx.at(cx, y + 7.4 - math.abs(i - 3) * 0.15, cz - 2.1 + i * 0.7),
				Color = if i % 2 == 0 then pink else WHITE,
				Material = Enum.Material.Fabric,
			})
		end
		for i = 0, 2 do
			local x = cx - 1.8 + i * 1.2
			trimPart(folder, { Name = "FlossStick", Size = Vector3.new(0.12, 1.4, 0.12), CFrame = ctx.at(x, y + 3.9, cz - 0.8), Color = WHITE })
			trimPart(folder, { Name = "Floss", shape = "Ball", Size = Vector3.new(1.1, 1.3, 1.1), CFrame = ctx.at(x, y + 5.1, cz - 0.8), Color = if i == 1 then Color3.fromRGB(150, 200, 255) else pink, Material = Enum.Material.Fabric })
		end
	end,
	pierbenches = function(folder, ctx)
		-- classic seaside benches (1.7 m long, seat at about 45 cm) with
		-- cast-iron ends, wooden slats and arms, backs to the end railing,
		-- and a litter bin between them
		local P = Buildings.Pier
		local y = P.y
		local wood = Color3.fromRGB(160, 110, 65)
		local benchZ = P.platZ1 - 1.4
		local function seasideBench(x: number)
			local o = ctx.at(x, y, benchZ) * CFrame.Angles(0, math.pi / 2, 0) -- faces back up the pier
			local len = 5
			for k = 0, 2 do
				part(folder, { Name = "BenchSeat", Size = Vector3.new(0.42, 0.18, len), CFrame = o * CFrame.new(-0.5 + k * 0.5, 1.35, 0), Color = wood:Lerp(Color3.fromRGB(120, 85, 55), k * 0.15), Material = Enum.Material.WoodPlanks })
			end
			for k = 0, 1 do
				trimPart(folder, {
					Name = "BenchBack",
					Size = Vector3.new(0.15, 0.45, len),
					CFrame = o * CFrame.new(-0.82 - k * 0.1, 1.95 + k * 0.6, 0) * CFrame.Angles(0, 0, math.rad(-12)),
					Color = wood,
					Material = Enum.Material.WoodPlanks,
				})
			end
			for _, dz in { -len / 2 + 0.2, len / 2 - 0.2 } do
				local e = o * CFrame.new(0, 0, dz)
				trimPart(folder, { Name = "BenchFrontLeg", Size = Vector3.new(0.2, 1.3, 0.25), CFrame = e * CFrame.new(0.45, 0.65, 0), Color = IRON_DARK, Material = Enum.Material.Metal })
				trimPart(folder, { Name = "BenchBackLeg", Size = Vector3.new(0.2, 2.9, 0.25), CFrame = e * CFrame.new(-0.75, 1.45, 0) * CFrame.Angles(0, 0, math.rad(-8)), Color = IRON_DARK, Material = Enum.Material.Metal })
				trimPart(folder, { Name = "BenchRail", Size = Vector3.new(1.4, 0.18, 0.25), CFrame = e * CFrame.new(-0.15, 1.2, 0), Color = IRON_DARK, Material = Enum.Material.Metal })
				trimPart(folder, { Name = "BenchArm", Size = Vector3.new(1.3, 0.15, 0.3), CFrame = e * CFrame.new(-0.1, 2.15, 0), Color = wood, Material = Enum.Material.Wood })
				trimPart(folder, { Name = "BenchArmPost", Size = Vector3.new(0.15, 0.8, 0.2), CFrame = e * CFrame.new(0.45, 1.75, 0), Color = IRON_DARK, Material = Enum.Material.Metal })
			end
		end
		seasideBench(-17)
		seasideBench(-8)
		-- litter bin: about 90 cm tall, on a little plinth, gilt band
		local b = ctx.at(-12.5, y, benchZ + 0.2)
		trimPart(folder, { Name = "BinPlinth", Size = Vector3.new(1.4, 0.2, 1.4), CFrame = b * CFrame.new(0, 0.1, 0), Color = Color3.fromRGB(190, 185, 175), Material = Enum.Material.Concrete })
		part(folder, { Name = "PierBin", shape = "Cylinder", Size = Vector3.new(2.2, 1.2, 1.2), CFrame = b * CFrame.new(0, 1.3, 0) * UPRIGHT, Color = IRON_DARK, Material = Enum.Material.Metal })
		trimPart(folder, { Name = "PierBinBand", shape = "Cylinder", Size = Vector3.new(0.2, 1.26, 1.26), CFrame = b * CFrame.new(0, 1.9, 0) * UPRIGHT, Color = GILT, Material = Enum.Material.Metal })
		trimPart(folder, { Name = "PierBinLid", shape = "Cylinder", Size = Vector3.new(0.25, 1.35, 1.35), CFrame = b * CFrame.new(0, 2.5, 0) * UPRIGHT, Color = IRON_DARK, Material = Enum.Material.Metal })
		trimPart(folder, { Name = "PierBinKnob", shape = "Ball", Size = Vector3.new(0.3, 0.3, 0.3), CFrame = b * CFrame.new(0, 2.7, 0), Color = GILT, Material = Enum.Material.Metal })
	end,
	telescopes = function(folder, ctx)
		-- coin-operated binoculars on pedestals at the end railing,
		-- eyepieces at about 1.4 m, looking out to sea
		local P = Buildings.Pier
		local y = P.y
		for _, x in { 4, 8.5 } do
			local o = ctx.at(x, y, P.platZ1 - 1.6)
			trimPart(folder, { Name = "ScopeFoot", Size = Vector3.new(1, 0.2, 1), CFrame = o * CFrame.new(0, 0.1, 0), Color = IRON_DARK, Material = Enum.Material.Metal })
			part(folder, { Name = "ScopeStand", shape = "Cylinder", Size = Vector3.new(3.2, 0.4, 0.4), CFrame = o * CFrame.new(0, 1.7, 0) * UPRIGHT, Color = IRON_TEAL, Material = Enum.Material.Metal })
			trimPart(folder, { Name = "ScopeCollar", shape = "Cylinder", Size = Vector3.new(0.3, 0.6, 0.6), CFrame = o * CFrame.new(0, 3.2, 0) * UPRIGHT, Color = GILT, Material = Enum.Material.Metal })
			local head = o * CFrame.new(0, 3.85, 0) * CFrame.Angles(math.rad(6), 0, 0)
			trimPart(folder, { Name = "ScopeHead", Size = Vector3.new(1.3, 0.7, 0.9), CFrame = head, Color = Color3.fromRGB(200, 170, 60), Material = Enum.Material.Metal })
			trimPart(folder, { Name = "ScopeCoinBox", Size = Vector3.new(0.5, 0.35, 0.2), CFrame = head * CFrame.new(0, -0.15, -0.55), Color = Color3.fromRGB(60, 60, 65), Material = Enum.Material.Metal })
			for _, dx in { -0.35, 0.35 } do
				trimPart(folder, { Name = "Scope", shape = "Cylinder", Size = Vector3.new(0.7, 0.42, 0.42), CFrame = head * CFrame.new(dx, 0.05, 0.75) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(200, 170, 60), Material = Enum.Material.Metal })
				trimPart(folder, { Name = "ScopeEyepiece", shape = "Cylinder", Size = Vector3.new(0.25, 0.3, 0.3), CFrame = head * CFrame.new(dx, 0.1, -0.55) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(30, 30, 35) })
			end
		end
	end,
	icecream = function(folder, ctx)
		-- an ice cream parlour hut (about 2.7 m by 3 m) on the left of the
		-- platform, serving towards the middle, with a giant cone on top
		local y = Buildings.Pier.y
		local mint = Color3.fromRGB(170, 235, 210)
		local x0, x1, z0, z1, h = -16, -8, 96, 105, 9
		local cz = (z0 + z1) / 2
		local function wallPart(name: string, cx: number, cy: number, zc: number, sx: number, sy: number, sz: number)
			part(folder, { Name = name, Size = Vector3.new(sx, sy, sz), CFrame = ctx.at(cx, y + cy, zc), Color = mint, Material = Enum.Material.WoodPlanks })
		end
		wallPart("IceBack", x0 + 0.25, h / 2, cz, 0.5, h, z1 - z0)
		wallPart("IceSide", (x0 + x1) / 2, h / 2, z0 + 0.25, x1 - x0, h, 0.5)
		wallPart("IceSide", (x0 + x1) / 2, h / 2, z1 - 0.25, x1 - x0, h, 0.5)
		wallPart("IceCounter", x1 - 0.25, 1.55, cz, 0.5, 3.1, z1 - z0)
		wallPart("IceFront", x1 - 0.25, (6.6 + h) / 2, cz, 0.5, h - 6.6, z1 - z0)
		part(folder, { Name = "IceTop", Size = Vector3.new(1.4, 0.3, z1 - z0 - 0.6), CFrame = ctx.at(x1 + 0.1, y + 3.25, cz), Color = WHITE })
		part(folder, { Name = "IceRoof", Size = Vector3.new(x1 - x0 + 1.2, 0.5, z1 - z0 + 1.2), CFrame = ctx.at((x0 + x1) / 2, y + h + 0.25, cz), Color = WHITE })
		trimPart(folder, { Name = "IceTrim", Size = Vector3.new(x1 - x0 + 0.1, 0.3, z1 - z0 + 0.1), CFrame = ctx.at((x0 + x1) / 2, y + 0.4, cz), Color = WHITE })
		-- a glass display of tubs inside the hatch
		trimPart(folder, { Name = "IceGlass", Size = Vector3.new(0.1, 1, z1 - z0 - 1.2), CFrame = ctx.at(x1 - 0.6, y + 3.9, cz) * CFrame.Angles(0, 0, math.rad(-20)), Color = Color3.fromRGB(200, 230, 240), Material = Enum.Material.Glass, Transparency = 0.4 })
		for i, c in { Color3.fromRGB(255, 240, 200), Color3.fromRGB(255, 160, 190), Color3.fromRGB(150, 90, 60), Color3.fromRGB(170, 235, 140) } do
			part(folder, { Name = "Tub", shape = "Cylinder", Size = Vector3.new(0.5, 1.1, 1.1), CFrame = ctx.at(x1 - 1.3, y + 3.3, z0 + 1.5 + i * 1.4) * UPRIGHT, Color = c, CanCollide = false })
		end
		for i = 0, 8 do
			trimPart(folder, {
				Name = "IceCanopy",
				Size = Vector3.new(2.4, 0.15, 1),
				CFrame = ctx.at(x1 + 1, y + 7.2, z0 + 0.5 + i) * CFrame.Angles(0, 0, math.rad(20)),
				Color = if i % 2 == 0 then Color3.fromRGB(255, 160, 190) else WHITE,
				Material = Enum.Material.Fabric,
			})
		end
		local sign = part(folder, { Name = "IceSign", Size = Vector3.new(0.25, 1.6, 6.5), CFrame = ctx.at(x1 + 0.2, y + h + 1.3, cz), Color = Color3.fromRGB(255, 160, 190) })
		Build.label(sign, Enum.NormalId.Right, "ICES", WHITE)
		-- a giant cone on the roof
		part(folder, { Name = "GiantCone", shape = "Wedge", Size = Vector3.new(2, 3.4, 2), CFrame = ctx.at(x0 + 2, y + h + 2.2, cz) * CFrame.Angles(math.pi, 0, 0), Color = Color3.fromRGB(220, 170, 100), CanCollide = false })
		part(folder, { Name = "GiantScoop", shape = "Ball", Size = Vector3.new(2.6, 2.6, 2.6), CFrame = ctx.at(x0 + 2, y + h + 4.6, cz), Color = Color3.fromRGB(255, 190, 210), CanCollide = false })
	end,
	fishing = function(folder, ctx)
		-- anglers' kit: rods propped on the rail with the line down to the
		-- sea, a bucket (with today's catch) and a tackle box on the deck
		local P = Buildings.Pier
		local function world(x: number, yy: number, z: number): Vector3
			return ctx.at(x, yy, z).Position
		end
		for _, z in { 62, 76 } do -- clear of the lamps on that side
			local butt = world(P.x1 - 2.4, P.y + 0.08, z)
			local rest = world(P.x1 - 0.15, P.y + 3.1, z) -- where it leans on the handrail
			local dir = (rest - butt).Unit
			local tip = butt + dir * 6.5
			trimPart(folder, { Name = "Rod", Size = Vector3.new(0.1, 0.1, 6.5), CFrame = CFrame.lookAt((butt + tip) / 2, tip), Color = Color3.fromRGB(60, 60, 70) })
			trimPart(folder, { Name = "RodReel", shape = "Cylinder", Size = Vector3.new(0.2, 0.35, 0.35), CFrame = CFrame.lookAt(butt + dir * 0.8, tip) * CFrame.new(0, -0.18, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(190, 190, 200), Material = Enum.Material.Metal })
			local water = Vector3.new(tip.X, -2.4, tip.Z)
			trimPart(folder, { Name = "FishingLine", Size = Vector3.new(0.03, 0.03, (tip - water).Magnitude), CFrame = CFrame.lookAt((tip + water) / 2, water), Color = Color3.fromRGB(235, 235, 235), CastShadow = false })
			trimPart(folder, { Name = "Float", shape = "Ball", Size = Vector3.new(0.3, 0.3, 0.3), CFrame = CFrame.new(water + Vector3.new(0, 0.1, 0)), Color = Color3.fromRGB(240, 80, 60) })
			-- bucket: a tapered pail with a handle
			local b = ctx.at(P.x1 - 0.9, P.y, z + 1.2)
			trimPart(folder, { Name = "Bucket", shape = "Cylinder", Size = Vector3.new(0.85, 0.8, 0.8), CFrame = b * CFrame.new(0, 0.43, 0) * UPRIGHT, Color = Color3.fromRGB(240, 200, 40) })
			trimPart(folder, { Name = "BucketWater", shape = "Cylinder", Size = Vector3.new(0.05, 0.7, 0.7), CFrame = b * CFrame.new(0, 0.75, 0) * UPRIGHT, Color = Color3.fromRGB(70, 130, 160), Material = Enum.Material.Glass, Transparency = 0.2 })
			trimPart(folder, { Name = "BucketHandle", Size = Vector3.new(0.05, 0.05, 0.85), CFrame = b * CFrame.new(0, 1.05, 0) * CFrame.Angles(math.rad(20), 0, 0), Color = Color3.fromRGB(150, 150, 155), Material = Enum.Material.Metal })
			-- tackle box
			trimPart(folder, { Name = "TackleBox", Size = Vector3.new(0.9, 0.5, 0.55), CFrame = ctx.at(P.x1 - 1.1, P.y + 0.25, z - 1.4), Color = Color3.fromRGB(40, 110, 70) })
			trimPart(folder, { Name = "TackleHandle", Size = Vector3.new(0.5, 0.08, 0.08), CFrame = ctx.at(P.x1 - 1.1, P.y + 0.56, z - 1.4), Color = Color3.fromRGB(30, 30, 30) })
		end
		fish(folder, ctx.at(P.x1 - 0.9, P.y + 0.95, 63.2) * CFrame.Angles(0, 0, math.rad(70)), 0.25, Color3.fromRGB(180, 190, 200))
	end,
	arcade = function(folder, ctx)
		-- A proper seaside amusements hall at the far right of the platform,
		-- about 9 m by 8 m and 4.4 m tall: a red and cream front with a
		-- raised, bulb-lit name board, a striped canopy over a wide open
		-- doorway, and inside a carpeted hall of video cabinets, penny
		-- falls, grabber machines, air hockey, a change booth and a prize
		-- counter. Walls meet without overlapping, so no faces fight.
		local y = Buildings.Pier.y
		local x0, x1, z0, z1, h = 14, 40.5, 138, 161.5, 13
		local t = 0.5 -- wall thickness
		local red = Color3.fromRGB(200, 40, 60)
		local cream = Color3.fromRGB(250, 240, 220)
		local navy = Color3.fromRGB(28, 32, 78)
		local yellow = Color3.fromRGB(255, 205, 50)
		local cx = (x0 + x1) / 2
		local door0, door1, doorH = 20, 34.5, 8
		local function at(px: number, py: number, pz: number): CFrame
			return ctx.at(px, y + py, pz)
		end
		-- a box between two corners (pier space, heights above the deck)
		local function slab(name: string, ax: number, ay: number, az: number, bx: number, by: number, bz: number, colour: Color3, material: Enum.Material?, solid: boolean?): BasePart
			local props = {
				Name = name,
				Size = Vector3.new(math.abs(bx - ax), math.abs(by - ay), math.abs(bz - az)),
				CFrame = at((ax + bx) / 2, (ay + by) / 2, (az + bz) / 2),
				Color = colour,
				Material = material or Enum.Material.SmoothPlastic,
			}
			return if solid then part(folder, props) else trimPart(folder, props)
		end
		local function bulb(px: number, py: number, pz: number, colour: Color3, size: number?)
			local s = size or 0.42
			local b = trimPart(folder, { Name = "ArcadeBulb", shape = "Ball", Size = Vector3.new(s, s, s), CFrame = at(px, py, pz), Color = colour, Material = Enum.Material.Neon })
			CollectionService:AddTag(b, "NightGlow")
		end
		local function neon(name: string, ax: number, ay: number, az: number, bx: number, by: number, bz: number, colour: Color3)
			local p = slab(name, ax, ay, az, bx, by, bz, colour, Enum.Material.Neon)
			CollectionService:AddTag(p, "NightGlow")
			return p
		end
		local function sign(name: string, ax: number, ay: number, az: number, bx: number, by: number, bz: number, text: string, colour: Color3, face: Enum.NormalId?)
			local p = slab(name, ax, ay, az, bx, by, bz, navy)
			local l = Build.label(p, face or Enum.NormalId.Front, text, colour)
			l.Font = Enum.Font.FredokaOne
			return p
		end

		-- the shell: back wall full width; side walls between front and back
		-- walls (not overlapping them); front piers either side of the door
		local back = slab("ArcadeBack", x0, 0, z1 - t, x1, h, z1, cream, Enum.Material.SmoothPlastic, true)
		Build.texture(back, "render", 6, 6, { Enum.NormalId.Back }, cream)
		for _, sx in { x0, x1 - t } do
			local side = slab("ArcadeSide", sx, 0, z0 + t, sx + t, h, z1 - t, cream, Enum.Material.SmoothPlastic, true)
			Build.texture(side, "render", 6, 6, { if sx == x0 then Enum.NormalId.Left else Enum.NormalId.Right }, cream)
			-- outside: a red fascia band and a skirting, standing just proud
			local out = if sx == x0 then sx - 0.08 else sx + t + 0.08
			slab("ArcadeFascia", out - 0.06, h - 1.4, z0 + 0.3, out + 0.06, h - 0.2, z1 - 0.3, red)
			slab("ArcadeSkirting", out - 0.06, 0, z0 + 0.3, out + 0.06, 0.9, z1 - 0.3, red)
		end
		slab("ArcadeFront", x0, 0, z0, door0, h, z0 + t, red, Enum.Material.SmoothPlastic, true)
		slab("ArcadeFront", door1, 0, z0, x1, h, z0 + t, red, Enum.Material.SmoothPlastic, true)
		slab("ArcadeFront", door0, doorH, z0, door1, h, z0 + t, red, Enum.Material.SmoothPlastic, true)
		part(folder, { Name = "ArcadeRoof", Size = Vector3.new(x1 - x0 + 1, 0.6, z1 - z0 + 1), CFrame = at(cx, h + 0.3, (z0 + z1) / 2), Color = Color3.fromRGB(70, 70, 80), Material = Enum.Material.Slate })
		-- a cream border round the front and gold corner pilasters
		slab("ArcadeTrim", x0 - 0.1, h - 0.5, z0 - 0.12, x1 + 0.1, h, z0 + 0.02, cream)
		slab("ArcadeTrim", x0 - 0.1, 0, z0 - 0.12, x1 + 0.1, 0.9, z0 + 0.02, Color3.fromRGB(140, 25, 40))
		for _, px in { x0, x1 - 0.7, door0 - 0.7, door1 } do
			slab("ArcadePilaster", px, 0.9, z0 - 0.16, px + 0.7, h - 0.5, z0 + 0.02, yellow)
		end

		-- the raised name board above the roof: a red parapet with a round
		-- top in the middle, the name on navy, a border of bulbs
		slab("ArcadeParapet", x0 - 0.2, h + 0.6, z0, x1 + 0.2, h + 4.4, z0 + t, red, Enum.Material.SmoothPlastic, true)
		slab("ArcadeParapetCap", x0 - 0.35, h + 4.4, z0 - 0.1, x1 + 0.35, h + 4.7, z0 + t + 0.1, cream)
		local crest = trimPart(folder, { Name = "ArcadeCrest", shape = "Cylinder", Size = Vector3.new(t - 0.04, 9, 9), CFrame = at(cx, h + 4.4, z0 + t / 2) * CFrame.Angles(0, math.pi / 2, 0), Color = red })
		local _ = crest
		trimPart(folder, { Name = "ArcadeCrestRim", shape = "Cylinder", Size = Vector3.new(t + 0.08, 9.5, 9.5), CFrame = at(cx, h + 4.4, z0 + t / 2 + 0.04) * CFrame.Angles(0, math.pi / 2, 0), Color = cream })
		local star = trimPart(folder, { Name = "ArcadeCrestDisc", shape = "Cylinder", Size = Vector3.new(0.12, 5.4, 5.4), CFrame = at(cx, h + 5.9, z0 - 0.1) * CFrame.Angles(0, math.pi / 2, 0), Color = yellow, Material = Enum.Material.Neon })
		CollectionService:AddTag(star, "NightGlow")
		local starText = Build.label(star, Enum.NormalId.Right, "PLAY!", red)
		starText.Font = Enum.Font.FredokaOne
		local board = sign("ArcadeSign", cx - 11, h + 1.1, z0 - 0.3, cx + 11, h + 4, z0 - 0.02, "AMUSEMENTS", yellow)
		board.Name = "ArcadeSign"
		for i = 0, 22 do
			local bx = cx - 11 + i
			bulb(bx, h + 4.15, z0 - 0.3, if i % 2 == 0 then GOLD else WHITE)
			bulb(bx, h + 0.95, z0 - 0.3, if i % 2 == 0 then WHITE else GOLD)
		end

		-- the doorway: bulbs round it, a striped canopy over it
		for i = 0, 11 do
			bulb(door0 + 0.6 + i * (door1 - door0 - 1.2) / 11, doorH + 0.35, z0 - 0.15, if i % 2 == 0 then GOLD else WHITE)
		end
		for _, x in { door0 - 0.25, door1 + 0.25 } do
			for i = 0, 5 do
				bulb(x, 1.2 + i * 1.3, z0 - 0.3, if i % 2 == 0 then WHITE else GOLD)
			end
		end
		local slats = 9
		local cw = (door1 - door0 + 2) / slats
		for i = 0, slats - 1 do
			local sx = door0 - 1 + cw * (i + 0.5)
			trimPart(folder, {
				Name = "ArcadeCanopy",
				Size = Vector3.new(cw, 0.12, 3.2),
				CFrame = at(sx, doorH + 1.6, z0 - 1.55) * CFrame.Angles(math.rad(-16), 0, 0),
				Color = if i % 2 == 0 then red else WHITE,
				Material = Enum.Material.Fabric,
			})
			-- a scalloped valance along the front edge
			trimPart(folder, { Name = "ArcadeValance", Size = Vector3.new(cw * 0.96, 0.5, 0.08), CFrame = at(sx, doorH + 0.9, z0 - 3.1), Color = if i % 2 == 0 then red else WHITE, Material = Enum.Material.Fabric })
		end
		for _, sx in { door0 - 0.6, door1 + 0.6 } do
			trimPart(folder, { Name = "ArcadeCanopyStay", Size = Vector3.new(0.1, 0.1, 3.4), CFrame = at(sx, doorH + 2.2, z0 - 1.5) * CFrame.Angles(math.rad(14), 0, 0), Color = Color3.fromRGB(60, 60, 65), Material = Enum.Material.Metal })
		end

		-- display windows on the front piers, each with a lit sign
		for _, wx in { { x0 + 1.2, door0 - 1.6, "PENNY\nFALLS" }, { door1 + 1.6, x1 - 1.2, "PRIZES\nGALORE" } } do
			local ax, bx = wx[1] :: number, wx[2] :: number
			slab("ArcadeWindow", ax, 2.2, z0 - 0.06, bx, 6.6, z0 + 0.02, Color3.fromRGB(30, 25, 60), Enum.Material.Glass)
			neon("ArcadeWindowNeon", ax - 0.15, 6.6, z0 - 0.1, bx + 0.15, 6.75, z0 - 0.02, Color3.fromRGB(255, 90, 190))
			neon("ArcadeWindowNeon", ax - 0.15, 2.05, z0 - 0.1, bx + 0.15, 2.2, z0 - 0.02, Color3.fromRGB(255, 90, 190))
			sign("ArcadeWindowSign", ax + 0.4, 3.4, z0 - 0.14, bx - 0.4, 5.6, z0 - 0.08, wx[3] :: string, Color3.fromRGB(120, 240, 255))
		end

		-- inside ------------------------------------------------------------
		local ix0, ix1, iz0, iz1 = x0 + t, x1 - t, z0 + t, z1 - t
		local carpet = slab("ArcadeCarpet", ix0, 0, iz0, ix1, 0.06, iz1, Color3.fromRGB(45, 25, 80), Enum.Material.Fabric)
		Build.texture(carpet, "tiles", 3, 3, { Enum.NormalId.Top }, Color3.fromRGB(70, 40, 120))
		-- a few glowing stars in the carpet
		local starCols = { Color3.fromRGB(255, 220, 80), Color3.fromRGB(120, 230, 255), Color3.fromRGB(255, 120, 200) }
		for i = 0, 11 do
			local sx = ix0 + 2 + (i * 7.3) % (ix1 - ix0 - 4)
			local sz = iz0 + 2 + (i * 5.1) % (iz1 - iz0 - 4)
			trimPart(folder, { Name = "CarpetStar", shape = "Cylinder", Size = Vector3.new(0.02, 0.7, 0.7), CFrame = at(sx, 0.07, sz) * UPRIGHT, Color = starCols[(i % 3) + 1], Material = Enum.Material.Neon })
		end
		-- a dark lining round the walls with a gold rail, and a ceiling
		slab("ArcadeLining", ix0, 0.06, iz1 - 0.12, ix1, 5.2, iz1, navy)
		slab("ArcadeLining", ix0, 0.06, iz0, ix0 + 0.12, 5.2, iz1 - 0.12, navy)
		slab("ArcadeLining", ix1 - 0.12, 0.06, iz0, ix1, 5.2, iz1 - 0.12, navy)
		slab("ArcadeLining", ix0, 0.06, iz0, door0, 5.2, iz0 + 0.12, navy)
		slab("ArcadeLining", door1, 0.06, iz0, ix1, 5.2, iz0 + 0.12, navy)
		slab("ArcadeRail", ix0, 5.2, iz1 - 0.16, ix1, 5.4, iz1, GOLD, Enum.Material.Metal)
		slab("ArcadeRail", ix0, 5.2, iz0, ix0 + 0.16, 5.4, iz1 - 0.16, GOLD, Enum.Material.Metal)
		slab("ArcadeRail", ix1 - 0.16, 5.2, iz0, ix1, 5.4, iz1 - 0.16, GOLD, Enum.Material.Metal)
		neon("ArcadeWallNeon", ix0, 9.4, iz1 - 0.1, ix1, 9.6, iz1, Color3.fromRGB(255, 90, 190))
		neon("ArcadeWallNeon", ix0, 9.4, iz0, ix0 + 0.1, 9.6, iz1 - 0.1, Color3.fromRGB(90, 220, 255))
		neon("ArcadeWallNeon", ix1 - 0.1, 9.4, iz0, ix1, 9.6, iz1 - 0.1, Color3.fromRGB(90, 220, 255))
		slab("ArcadeCeiling", ix0, h - 0.2, iz0, ix1, h - 0.02, iz1, Color3.fromRGB(25, 22, 40))
		for k, lx in { cx - 8, cx, cx + 8 } do
			local lamp = neon("ArcadeLight", lx - 2.5, h - 0.45, (iz0 + iz1) / 2 - 6, lx + 2.5, h - 0.2, (iz0 + iz1) / 2 - 5, if k == 2 then WHITE else Color3.fromRGB(255, 150, 220))
			local light = Instance.new("PointLight")
			light.Range = 22
			light.Brightness = 0.8
			light.Color = Color3.fromRGB(255, 235, 245)
			light.Parent = lamp
			neon("ArcadeLight", lx - 2.5, h - 0.45, (iz0 + iz1) / 2 + 5, lx + 2.5, h - 0.2, (iz0 + iz1) / 2 + 6, Color3.fromRGB(120, 220, 255))
		end
		local ball = trimPart(folder, { Name = "MirrorBall", shape = "Ball", Size = Vector3.new(1.6, 1.6, 1.6), CFrame = at(cx, h - 1.8, (iz0 + iz1) / 2), Color = Color3.fromRGB(220, 225, 235), Material = Enum.Material.Foil })
		local _ = ball
		trimPart(folder, { Name = "MirrorBallChain", Size = Vector3.new(0.06, 0.95, 0.06), CFrame = at(cx, h - 0.68, (iz0 + iz1) / 2), Color = Color3.fromRGB(150, 150, 155), Material = Enum.Material.Metal })

		-- video cabinets along the back wall, each with a stool
		local glow = { Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 120, 200), Color3.fromRGB(150, 255, 120) }
		local bodies = { Color3.fromRGB(40, 40, 55), Color3.fromRGB(150, 30, 40), Color3.fromRGB(30, 50, 130) }
		for i = 0, 6 do
			local mx = x0 + 3.2 + i * 3.4
			local mz = z1 - 2.1
			local colour = bodies[(i % #bodies) + 1]
			local machine = part(folder, { Name = "Machine", Size = Vector3.new(2.4, 5.6, 2.6), CFrame = at(mx, 2.8, mz), Color = colour })
			CollectionService:AddTag(machine, "ArcadeMachine")
			ridePrompt(machine, "Play", "Catch the Cod", "arcade")
			local accent = glow[(i % #glow) + 1]
			for _, side in { -1, 1 } do
				slab("MachineSideArt", mx + side * 1.2 - 0.04, 0.6, mz - 1.2, mx + side * 1.2 + 0.04, 5.2, mz + 1.2, accent:Lerp(colour, 0.35))
			end
			-- screen in a black bezel, tilted back
			trimPart(folder, { Name = "MachineBezel", Size = Vector3.new(2.15, 1.75, 0.1), CFrame = at(mx, 4, mz - 1.33) * CFrame.Angles(math.rad(-10), 0, 0), Color = Color3.fromRGB(15, 15, 18) })
			local screen = trimPart(folder, { Name = "MachineScreen", Size = Vector3.new(1.8, 1.4, 0.06), CFrame = at(mx, 4, mz - 1.4) * CFrame.Angles(math.rad(-10), 0, 0), Color = accent, Material = Enum.Material.Neon })
			CollectionService:AddTag(screen, "NightGlow")
			trimPart(folder, { Name = "MachinePanel", Size = Vector3.new(2.4, 0.3, 0.9), CFrame = at(mx, 3, mz - 1.6) * CFrame.Angles(math.rad(15), 0, 0), Color = Color3.fromRGB(25, 25, 30) })
			for k = -1, 1 do
				trimPart(folder, { Name = "MachineButton", shape = "Ball", Size = Vector3.new(0.26, 0.26, 0.26), CFrame = at(mx + 0.15 + k * 0.45, 3.22, mz - 1.68), Color = glow[((i + k + 1) % #glow) + 1], Material = Enum.Material.Neon })
			end
			trimPart(folder, { Name = "MachineStick", Size = Vector3.new(0.08, 0.35, 0.08), CFrame = at(mx - 0.75, 3.3, mz - 1.62), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Metal })
			trimPart(folder, { Name = "MachineStickTop", shape = "Ball", Size = Vector3.new(0.24, 0.24, 0.24), CFrame = at(mx - 0.75, 3.5, mz - 1.62), Color = Color3.fromRGB(220, 40, 40) })
			local marquee = trimPart(folder, { Name = "MachineMarquee", Size = Vector3.new(2.4, 0.8, 0.1), CFrame = at(mx, 5.25, mz - 1.33), Color = GOLD, Material = Enum.Material.Neon })
			CollectionService:AddTag(marquee, "NightGlow")
			slab("MachineCoinDoor", mx - 0.35, 1.1, mz - 1.34, mx + 0.35, 1.9, mz - 1.28, Color3.fromRGB(200, 170, 90), Enum.Material.Metal)
			-- a round stool
			trimPart(folder, { Name = "StoolPost", shape = "Cylinder", Size = Vector3.new(1.6, 0.2, 0.2), CFrame = at(mx, 0.8, mz - 3.1) * UPRIGHT, Color = Color3.fromRGB(180, 180, 185), Material = Enum.Material.Metal })
			trimPart(folder, { Name = "StoolSeat", shape = "Cylinder", Size = Vector3.new(0.3, 1.1, 1.1), CFrame = at(mx, 1.7, mz - 3.1) * UPRIGHT, Color = Color3.fromRGB(200, 30, 50), Material = Enum.Material.Leather })
			trimPart(folder, { Name = "StoolBase", shape = "Cylinder", Size = Vector3.new(0.08, 0.9, 0.9), CFrame = at(mx, 0.1, mz - 3.1) * UPRIGHT, Color = Color3.fromRGB(60, 60, 65), Material = Enum.Material.Metal })
		end

		-- penny falls down the left wall: glass cases of coins on shelves
		for i = 0, 2 do
			local pz = iz0 + 5 + i * 4.6
			local px = ix0 + 1.9
			part(folder, { Name = "Pusher", Size = Vector3.new(3, 3.4, 3.6), CFrame = at(px, 1.7, pz), Color = Color3.fromRGB(215, 170, 60) })
			slab("PusherTrim", px - 1.52, 3.1, pz - 1.82, px + 1.52, 3.4, pz + 1.82, red)
			trimPart(folder, { Name = "PusherGlass", Size = Vector3.new(2.6, 2.2, 3.2), CFrame = at(px, 4.5, pz), Color = Color3.fromRGB(200, 230, 240), Material = Enum.Material.Glass, Transparency = 0.55 })
			slab("PusherShelf", px - 1.1, 3.4, pz - 1.4, px + 1.1, 3.5, pz + 1.4, Color3.fromRGB(150, 150, 160), Enum.Material.Metal)
			for c = 0, 8 do
				trimPart(folder, { Name = "Coin", shape = "Cylinder", Size = Vector3.new(0.06, 0.4, 0.4), CFrame = at(px - 0.8 + (c % 3) * 0.8, 3.53 + (c // 3) * 0.06, pz - 0.9 + (c % 4) * 0.5) * UPRIGHT, Color = GOLD, Material = Enum.Material.Metal })
			end
			local top = trimPart(folder, { Name = "PusherTop", Size = Vector3.new(3, 0.7, 3.6), CFrame = at(px, 5.95, pz), Color = navy })
			Build.label(top, Enum.NormalId.Right, "PENNY FALLS", GOLD)
			neon("PusherLight", px - 1.5, 5.6, pz - 1.82, px + 1.5, 5.68, pz + 1.82, Color3.fromRGB(255, 210, 80))
			slab("PusherTray", px + 1.5, 0.9, pz - 0.6, px + 1.8, 1.2, pz + 0.6, Color3.fromRGB(150, 150, 160), Enum.Material.Metal)
		end

		-- grabber machines down the right wall, full of soft toys
		local toyCols = { Color3.fromRGB(255, 120, 160), Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 220, 90), Color3.fromRGB(150, 230, 130), Color3.fromRGB(200, 140, 255) }
		for i = 0, 1 do
			local gz = iz0 + 4.5 + i * 4.4
			local gx = ix1 - 1.9
			part(folder, { Name = "Grabber", Size = Vector3.new(3, 3, 3), CFrame = at(gx, 1.5, gz), Color = if i == 0 then Color3.fromRGB(60, 160, 220) else Color3.fromRGB(230, 90, 150) })
			trimPart(folder, { Name = "GrabberGlass", Size = Vector3.new(2.9, 3.4, 2.9), CFrame = at(gx, 4.7, gz), Color = Color3.fromRGB(210, 235, 245), Material = Enum.Material.Glass, Transparency = 0.6 })
			for k = 0, 8 do
				local s = 0.55 + (k % 3) * 0.1
				trimPart(folder, { Name = "Toy", shape = "Ball", Size = Vector3.new(s, s, s), CFrame = at(gx - 0.9 + (k % 3) * 0.8, 3.3 + (k // 5) * 0.4, gz - 0.9 + (k % 4) * 0.55), Color = toyCols[(k % #toyCols) + 1], Material = Enum.Material.Fabric })
			end
			slab("GrabberGantry", gx - 1.3, 6.1, gz - 0.06, gx + 1.3, 6.2, gz + 0.06, Color3.fromRGB(190, 190, 195), Enum.Material.Metal)
			slab("GrabberCable", gx + 0.2 - 0.02, 5.2, gz - 0.02, gx + 0.2 + 0.02, 6.1, gz + 0.02, Color3.fromRGB(40, 40, 40))
			for _, a in { 0, 2.1, 4.2 } do
				trimPart(folder, { Name = "GrabberClaw", Size = Vector3.new(0.08, 0.55, 0.08), CFrame = at(gx + 0.2, 4.95, gz) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 0.15) * CFrame.Angles(math.rad(25), 0, 0), Color = Color3.fromRGB(200, 200, 205), Material = Enum.Material.Metal })
			end
			local topper = trimPart(folder, { Name = "GrabberTop", Size = Vector3.new(3, 0.9, 3), CFrame = at(gx, 6.85, gz), Color = navy })
			Build.label(topper, Enum.NormalId.Left, "GRAB A PRIZE", Color3.fromRGB(255, 230, 90))
			neon("GrabberLight", gx - 1.5, 6.4, gz - 1.52, gx + 1.5, 6.46, gz + 1.52, toyCols[i + 1])
			slab("GrabberChute", gx - 1.62, 0.6, gz + 0.5, gx - 1.5, 1.6, gz + 1.3, Color3.fromRGB(30, 30, 35))
		end

		-- the prize counter at the back right, teddies on shelves behind it
		local pz0, pz1 = iz0 + 12, iz0 + 17
		slab("PrizeCounter", ix1 - 4.4, 0.06, pz0, ix1 - 3.4, 3, pz1, red, Enum.Material.SmoothPlastic, true)
		slab("PrizeCounterTop", ix1 - 4.6, 3, pz0 - 0.2, ix1 - 3.2, 3.15, pz1 + 0.2, GOLD, Enum.Material.Metal)
		slab("PrizeCounterGlass", ix1 - 4.48, 0.8, pz0 + 0.3, ix1 - 4.4, 2.6, pz1 - 0.3, Color3.fromRGB(200, 230, 240), Enum.Material.Glass)
		for k = 0, 2 do
			local sy = 1.6 + k * 1.6
			slab("PrizeShelf", ix1 - 1.4, sy, pz0, ix1 - 0.12, sy + 0.12, pz1, Color3.fromRGB(240, 235, 225), Enum.Material.Wood)
			for b = 0, 3 do
				local tz = pz0 + 0.7 + b * 1.2
				local col = toyCols[((k + b) % #toyCols) + 1]
				local bx = ix1 - 0.75
				trimPart(folder, { Name = "Teddy", shape = "Ball", Size = Vector3.new(0.75, 0.8, 0.65), CFrame = at(bx, sy + 0.5, tz), Color = col, Material = Enum.Material.Fabric })
				trimPart(folder, { Name = "Teddy", shape = "Ball", Size = Vector3.new(0.55, 0.55, 0.55), CFrame = at(bx - 0.05, sy + 1.08, tz), Color = col, Material = Enum.Material.Fabric })
				for _, e in { -0.2, 0.2 } do
					trimPart(folder, { Name = "TeddyEar", shape = "Ball", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = at(bx - 0.05, sy + 1.33, tz + e), Color = col:Lerp(Color3.new(0, 0, 0), 0.2), Material = Enum.Material.Fabric })
				end
			end
		end
		sign("PrizeSign", ix1 - 0.18, 6.6, pz0, ix1 - 0.11, 8, pz1, "PRIZES", Color3.fromRGB(255, 230, 90), Enum.NormalId.Left)

		-- the change booth by the door
		local kx0, kx1, kz0, kz1 = ix0 + 0.2, ix0 + 4, iz0 + 0.2, iz0 + 2.4
		slab("ChangeBooth", kx0, 0.06, kz0, kx1, 3.2, kz0 + 0.4, Color3.fromRGB(240, 235, 225), Enum.Material.SmoothPlastic, true)
		slab("ChangeBooth", kx1 - 0.4, 0.06, kz0 + 0.4, kx1, 3.2, kz1, Color3.fromRGB(240, 235, 225), Enum.Material.SmoothPlastic, true)
		slab("ChangeCounter", kx0, 3.2, kz0 - 0.1, kx1 + 0.1, 3.35, kz1 + 0.1, GOLD, Enum.Material.Metal)
		sign("ChangeSign", kx0 + 0.4, 5.2, kz1 - 0.08, kx1 - 0.2, 6.2, kz1, "CHANGE", Color3.fromRGB(120, 240, 255), Enum.NormalId.Back)
		for _, rx in { kx0 + 0.7, kx1 - 0.5 } do
			slab("ChangeSignRod", rx - 0.03, 6.2, kz1 - 0.07, rx + 0.03, h - 0.2, kz1 - 0.01, Color3.fromRGB(150, 150, 155), Enum.Material.Metal)
		end
		for c = 0, 3 do
			trimPart(folder, { Name = "CoinStack", shape = "Cylinder", Size = Vector3.new(0.3 + c * 0.08, 0.35, 0.35), CFrame = at(kx0 + 0.6 + c * 0.5, 3.35 + (0.3 + c * 0.08) / 2, kz0 + 0.6) * UPRIGHT, Color = GOLD, Material = Enum.Material.Metal })
		end

		-- air hockey in the middle
		-- (off to the left of the middle aisle, so the way to the back stays clear)
		local hx, hz = cx - 6, iz0 + 9
		slab("HockeyTable", hx - 1.6, 1.0, hz - 3, hx + 1.6, 2.4, hz + 3, Color3.fromRGB(30, 60, 140), Enum.Material.SmoothPlastic, true)
		slab("HockeySurface", hx - 1.4, 2.4, hz - 2.8, hx + 1.4, 2.44, hz + 2.8, Color3.fromRGB(245, 245, 250))
		slab("HockeyLine", hx - 1.4, 2.44, hz - 0.04, hx + 1.4, 2.46, hz + 0.04, red)
		for _, side in { -1, 1 } do
			slab("HockeyRim", hx - 1.6, 2.4, hz + side * 3 - 0.2, hx + 1.6, 2.7, hz + side * 3, Color3.fromRGB(220, 220, 225), Enum.Material.Metal)
			slab("HockeyRim", hx + side * 1.6 - (if side > 0 then 0.2 else 0), 2.4, hz - 2.8, hx + side * 1.6 + (if side < 0 then 0.2 else 0), 2.7, hz + 2.8, Color3.fromRGB(220, 220, 225), Enum.Material.Metal)
			trimPart(folder, { Name = "HockeyMallet", shape = "Cylinder", Size = Vector3.new(0.3, 0.6, 0.6), CFrame = at(hx, 2.6, hz + side * 2.2) * UPRIGHT, Color = if side < 0 then red else Color3.fromRGB(40, 160, 70) })
		end
		trimPart(folder, { Name = "HockeyPuck", shape = "Cylinder", Size = Vector3.new(0.08, 0.45, 0.45), CFrame = at(hx + 0.4, 2.48, hz + 0.7) * UPRIGHT, Color = Color3.fromRGB(20, 20, 20) })
		for _, lx in { -1.3, 1.3 } do
			for _, lz in { -2.6, 2.6 } do
				slab("HockeyLeg", hx + lx - 0.15, 0.06, hz + lz - 0.15, hx + lx + 0.15, 1.0, hz + lz + 0.15, Color3.fromRGB(60, 60, 65), Enum.Material.Metal)
			end
		end
	end,
	helter = function(folder, ctx)
		-- A full-size helter skelter: a 4 m wide striped tower about 12 m
		-- tall with a viewing top and a pointed roof, and a slide 1.3 m wide
		-- winding four times round it to the deck. You go in by the door.
		local y = Buildings.Pier.y
		local cx, cz = 28, 118
		local towerR, top, turns = 6, 36, 4
		local slideR, slideW = towerR + 2.2, 4
		local start = math.pi -- the slide ends facing the middle of the pier
		local red, yellow = Color3.fromRGB(220, 60, 60), Color3.fromRGB(255, 210, 60)
		local tower = part(folder, { Name = "HelterTower", shape = "Cylinder", Size = Vector3.new(top, towerR * 2, towerR * 2), CFrame = ctx.at(cx, y + top / 2, cz) * UPRIGHT, Color = WHITE })
		tower.CanCollide = true
		Build.texture(tower, "planks", 4, 4, Build.SIDE_FACES, WHITE)
		for k = 0, 5 do
			trimPart(folder, { Name = "HelterBand", shape = "Cylinder", Size = Vector3.new(1.2, towerR * 2 + 0.1, towerR * 2 + 0.1), CFrame = ctx.at(cx, y + 3 + k * 6, cz) * UPRIGHT, Color = if k % 2 == 0 then red else Color3.fromRGB(60, 120, 220) })
		end
		-- a viewing gallery and a pointed roof made of rings
		trimPart(folder, { Name = "HelterGallery", shape = "Cylinder", Size = Vector3.new(0.5, 13.6, 13.6), CFrame = ctx.at(cx, y + top + 0.25, cz) * UPRIGHT, Color = yellow })
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			trimPart(folder, { Name = "HelterGalleryPost", Size = Vector3.new(0.25, 3, 0.25), CFrame = ctx.at(cx + math.cos(a) * 6.5, y + top + 2, cz + math.sin(a) * 6.5), Color = WHITE })
		end
		for i = 0, 7 do
			local r = 7.4 - i * 0.9
			trimPart(folder, { Name = "HelterRoof", shape = "Cylinder", Size = Vector3.new(1.05, r * 2, r * 2), CFrame = ctx.at(cx, y + top + 3.6 + i, cz) * UPRIGHT, Color = if i % 2 == 0 then red else WHITE })
		end
		trimPart(folder, { Name = "HelterFlagPole", Size = Vector3.new(0.2, 4, 0.2), CFrame = ctx.at(cx, y + top + 13, cz), Color = WHITE })
		trimPart(folder, { Name = "HelterFlag", Size = Vector3.new(0.1, 1.4, 2.4), CFrame = ctx.at(cx, y + top + 14.2, cz + 1.25), Color = GOLD })
		-- the slide: sections tilted down the slope, with a raised outer lip
		local n = turns * 20
		local drop = (top - 2) / n -- from top - 1 down to 1 (the same path as the client)
		local function slideCF(i: number): CFrame
			local a = start + i / n * turns * math.pi * 2
			local hgt = top - 1 - i * drop
			local radial = Vector3.new(math.cos(a), 0, math.sin(a))
			local along = math.pi * 2 * slideR / 20
			local tangent = Vector3.new(-math.sin(a), -drop / along, math.cos(a)).Unit
			local up = tangent:Cross(radial).Unit
			local pos = ctx.at(cx + radial.X * slideR, y + hgt, cz + radial.Z * slideR).Position
			return CFrame.fromMatrix(pos, radial, up)
		end
		local segLen = math.pi * 2 * (slideR + slideW / 2) / 20 + 0.3
		for i = 0, n do
			local cf = slideCF(i)
			part(folder, { Name = "Slide", Size = Vector3.new(slideW, 0.3, segLen), CFrame = cf, Color = if (i // 2) % 2 == 0 then red else yellow, CanCollide = false })
			trimPart(folder, { Name = "SlideLip", Size = Vector3.new(0.25, 1.4, segLen), CFrame = cf * CFrame.new(slideW / 2 + 0.1, 0.55, 0), Color = WHITE })
			if i % 5 == 0 then
				-- an iron bracket under the slide, fixed to the tower
				trimPart(folder, { Name = "SlideBracket", Size = Vector3.new(slideW + 0.4, 0.35, 0.35), CFrame = cf * CFrame.new(-0.2, -0.35, 0), Color = IRON_DARK, Material = Enum.Material.Metal })
			end
		end
		-- a run-out mat where you land
		local endA = start + turns * math.pi * 2
		local tang = Vector3.new(-math.sin(endA), 0, math.cos(endA))
		local foot = Vector3.new(cx + math.cos(endA) * slideR, 0, cz + math.sin(endA) * slideR) + tang * 3
		trimPart(folder, { Name = "SlideMat", Size = Vector3.new(slideW, 0.12, 4), CFrame = CFrame.lookAt(ctx.at(foot.X, y + 0.06, foot.Z).Position, ctx.at(foot.X + tang.X, y + 0.06, foot.Z + tang.Z).Position), Color = Color3.fromRGB(60, 120, 220) })
		-- the way in: a door on the side facing the pier entrance
		local doorA = endA + math.pi / 2
		local dpos = Vector3.new(cx + math.cos(doorA) * (towerR + 0.1), 0, cz + math.sin(doorA) * (towerR + 0.1))
		local doorCF = CFrame.lookAt(ctx.at(dpos.X, y + 3.3, dpos.Z).Position, ctx.at(cx, y + 3.3, cz).Position)
		local door = part(folder, { Name = "HelterDoor", Size = Vector3.new(3.4, 6.6, 0.3), CFrame = doorCF, Color = Color3.fromRGB(120, 70, 40), Material = Enum.Material.Wood })
		local doorSign = trimPart(folder, { Name = "HelterSign", Size = Vector3.new(4.4, 1.2, 0.2), CFrame = doorCF * CFrame.new(0, 4.1, -0.1), Color = Color3.fromRGB(30, 30, 60) })
		Build.label(doorSign, Enum.NormalId.Back, "HELTER SKELTER", GOLD)
		door:SetAttribute("Centre", ctx.at(cx, y, cz).Position)
		door:SetAttribute("Turns", turns)
		door:SetAttribute("Top", top)
		door:SetAttribute("SlideR", slideR)
		door:SetAttribute("Start", start)
		door:SetAttribute("Climb", 4)
		door:SetAttribute("Slide", 10)
		door:SetAttribute("ExitR", slideR + 4)
		CollectionService:AddTag(door, "HelterSkelter")
		ridePrompt(door, "Slide down", "Helter Skelter", "helter")
	end,
	bigwheel = function(folder, ctx)
		-- A life-size big wheel, like a travelling pier wheel: 14 m across
		-- with sixteen open cars, about 16 m tall overall, on two A-frames.
		-- It turns on each player's screen (see the client's Rides), all in
		-- step with the server clock, and you can ride a car.
		local y = Buildings.Pier.y
		local cx, cz, r, hang, n = -24, 128, 20, 3.6, 16
		local carW, carH, carD = 4.4, 2.2, 3.4
		local deckTop = 1.2 -- the boarding platform
		local cy = y + deckTop + 0.7 + carH / 2 + hang + r
		local rimX = carW / 2 + 0.7 -- the two rims, either side of the cars
		local white = Color3.fromRGB(245, 245, 250)
		local hubCF = ctx.at(cx, cy, cz)
		-- the A-frames, one each side, with a tie across each
		for _, side in { -1, 1 } do
			local x = cx + side * (rimX + 1.5)
			for _, dz in { -15, 15 } do
				-- each leg stands in a shoe bolted to a plinth on the deck; the
				-- leg starts inside the shoe so no cut end shows
				local plinth = 0.5
				trimPart(folder, { Name = "WheelLegPlinth", Size = Vector3.new(2.2, plinth, 2.2), CFrame = ctx.at(x, y + plinth / 2, cz + dz), Color = IRON_DARK, Material = Enum.Material.Metal })
				local foot = ctx.at(x, y + plinth + 0.3, cz + dz).Position
				local topP = ctx.at(x, cy, cz).Position
				local dir = (topP - foot).Unit
				local start = foot - dir * 0.25
				part(folder, { Name = "WheelLeg", Size = Vector3.new(0.7, 0.7, (topP - start).Magnitude), CFrame = CFrame.lookAt((start + topP) / 2, topP), Color = white, Material = Enum.Material.Metal })
				trimPart(folder, { Name = "WheelLegShoe", Size = Vector3.new(1.2, 1.1, 1.2), CFrame = CFrame.lookAt(foot + dir * 0.2, foot + dir * 2) * CFrame.Angles(math.pi / 2, 0, 0), Color = IRON_DARK, Material = Enum.Material.Metal })
				for _, bx in { -0.8, 0.8 } do
					for _, bz in { -0.8, 0.8 } do
						trimPart(folder, { Name = "WheelBolt", shape = "Cylinder", Size = Vector3.new(0.12, 0.22, 0.22), CFrame = ctx.at(x + bx, y + plinth + 0.06, cz + dz + bz) * UPRIGHT, Color = Color3.fromRGB(150, 150, 155), Material = Enum.Material.Metal })
					end
				end
			end
			local tieY = 9
			local half = 15 * (1 - tieY / (cy - y))
			trimPart(folder, { Name = "WheelTie", Size = Vector3.new(0.4, 0.4, half * 2), CFrame = ctx.at(x, y + tieY, cz), Color = white, Material = Enum.Material.Metal })
		end
		local hub = part(folder, { Name = "WheelHub", shape = "Cylinder", Size = Vector3.new((rimX + 1.8) * 2, 1.6, 1.6), CFrame = hubCF, Color = GOLD, Material = Enum.Material.Metal, CanCollide = false })
		hub:SetAttribute("Radius", r)
		hub:SetAttribute("Hang", hang)
		CollectionService:AddTag(hub, "BigWheel")
		local colours = { Color3.fromRGB(230, 70, 70), Color3.fromRGB(80, 170, 230), Color3.fromRGB(255, 210, 60), Color3.fromRGB(120, 210, 120) }
		-- every turning part remembers where it sits on the still wheel, so
		-- screens always turn it from the same place (see client Rides)
		local spin = function(name: string, size: Vector3, cf: CFrame, colour: Color3, material: Enum.Material?)
			local p = part(folder, { Name = name, Size = size, CFrame = cf, Color = colour, Material = material or Enum.Material.Metal, CanCollide = false })
			p:SetAttribute("Rest", hubCF:ToObjectSpace(cf))
			return p
		end
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2
			local a2 = (i + 0.5) / n * math.pi * 2
			local chord = 2 * r * math.sin(math.pi / n)
			for _, sx in { -rimX, rimX } do
				spin("Spoke", Vector3.new(0.3, r, 0.3), hubCF * CFrame.Angles(a, 0, 0) * CFrame.new(sx, r / 2, 0), white)
				spin("Rim", Vector3.new(0.4, 0.4, chord + 0.2), hubCF * CFrame.Angles(a2, 0, 0) * CFrame.new(sx, r * math.cos(math.pi / n), 0), white)
				spin("Rim", Vector3.new(0.25, 0.25, chord * 0.55), hubCF * CFrame.Angles(a2, 0, 0) * CFrame.new(sx, r * 0.55 * math.cos(math.pi / n), 0), white)
				local bulb = spin("WheelBulb", Vector3.new(0.5, 0.5, 0.5), hubCF * CFrame.Angles(a, 0, 0) * CFrame.new(sx, r + 0.35, 0), if i % 2 == 0 then GOLD else Color3.fromRGB(255, 120, 160), Enum.Material.Neon)
				CollectionService:AddTag(bulb, "NightGlow")
			end
			-- the axle each car hangs from, across both rims
			spin("Rim", Vector3.new(rimX * 2 + 0.4, 0.3, 0.3), hubCF * CFrame.Angles(a, 0, 0) * CFrame.new(0, r, 0), white)
			-- a car: an open tub with a bench, a canopy, and arms up to the axle
			local pivot = (hubCF * CFrame.Angles(a, 0, 0) * CFrame.new(0, r, 0)).Position
			local c = pivot - Vector3.new(0, hang, 0)
			local colour = colours[(i % #colours) + 1]
			local function car(name: string, size: Vector3, offset: Vector3, col: Color3, material: Enum.Material?)
				local p = part(folder, { Name = name, Size = size, CFrame = CFrame.new(c + offset), Color = col, Material = material, CanCollide = false })
				p:SetAttribute("Pivot", pivot)
				p:SetAttribute("Hang", c + offset - pivot)
			end
			car("Gondola", Vector3.new(carW, carH, carD), Vector3.zero, colour)
			car("GondolaSeat", Vector3.new(carW - 0.6, 0.3, 1.2), Vector3.new(0, 0.2, 0.9), Color3.fromRGB(240, 235, 220))
			car("GondolaRoof", Vector3.new(carW + 0.2, 0.2, carD + 0.4), Vector3.new(0, hang - 0.9, 0), colour)
			for _, sx in { -carW / 2 + 0.2, carW / 2 - 0.2 } do
				car("GondolaArm", Vector3.new(0.18, hang, 0.18), Vector3.new(sx, hang / 2, 0), white, Enum.Material.Metal)
			end
		end
		-- the boarding platform under the bottom car, with a step up and a booth
		local step = part(folder, { Name = "WheelStep", Size = Vector3.new(14, deckTop, 8), CFrame = ctx.at(cx, y + deckTop / 2, cz), Color = Color3.fromRGB(150, 110, 75), Material = Enum.Material.WoodPlanks })
		Build.texture(step, "planks", 4, 4, { Enum.NormalId.Top }, Color3.fromRGB(150, 110, 75))
		-- a gold band round the platform's edge, just below its top (so the
		-- two never fight over the same surface)
		trimPart(folder, { Name = "WheelStepEdge", Size = Vector3.new(14.12, 0.2, 8.12), CFrame = ctx.at(cx, y + deckTop - 0.14, cz), Color = GOLD })
		-- two shallow steps up onto it from the pier side
		for k, h in { 0.4, 0.8 } do
			local st = part(folder, { Name = "WheelStair", Size = Vector3.new(1, h, 6), CFrame = ctx.at(cx + 9.5 - k, y + h / 2, cz), Color = Color3.fromRGB(150, 110, 75), Material = Enum.Material.WoodPlanks })
			st:SetAttribute("Walkable", true)
		end
		ridePrompt(step, "Ride", "Big Wheel", "wheel")
		local booth = ctx.at(cx + 10, y, cz - 6)
		part(folder, { Name = "WheelBooth", Size = Vector3.new(4, 7, 4), CFrame = booth * CFrame.new(0, 3.5, 0), Color = Color3.fromRGB(240, 235, 220) })
		trimPart(folder, { Name = "WheelBoothRoof", Size = Vector3.new(4.8, 0.4, 4.8), CFrame = booth * CFrame.new(0, 7.2, 0), Color = Color3.fromRGB(230, 70, 70) })
		local boothSign = trimPart(folder, { Name = "WheelBoothSign", Size = Vector3.new(0.2, 1.1, 3.6), CFrame = booth * CFrame.new(2.1, 5.8, 0), Color = Color3.fromRGB(30, 30, 60) })
		Build.label(boothSign, Enum.NormalId.Right, "BIG WHEEL", GOLD)
		trimPart(folder, { Name = "WheelBoothWindow", Size = Vector3.new(0.1, 1.6, 2.4), CFrame = booth * CFrame.new(2.05, 3.8, 0), Color = Color3.fromRGB(200, 230, 240), Material = Enum.Material.Glass, Transparency = 0.3 })
	end,
	piersign = function(folder, ctx)
		-- A proper pier gantry where the walkway meets the platform: two
		-- iron columns standing on the deck, the name board fixed between
		-- them inside a gilt frame, a crown on top, and bulbs that light up
		local P = Buildings.Pier
		local y = P.y
		local navy = Color3.fromRGB(28, 40, 82)
		local cream = Color3.fromRGB(245, 240, 225)
		local z = P.platZ0 + 0.6
		local x0, x1 = P.x0 - 0.8, P.x1 + 0.8 -- column centres, on the platform
		local cw = 0.8
		local inner0, inner1 = x0 + cw / 2, x1 - cw / 2
		local bw = inner1 - inner0
		local top = y + 15 -- about 5 m: the board clears the tallest visitor easily
		for _, x in { x0, x1 } do
			trimPart(folder, { Name = "SignPlinth", Size = Vector3.new(1.4, 0.7, 1.4), CFrame = ctx.at(x, y + 0.35, z), Color = IRON_DARK, Material = Enum.Material.Metal })
			part(folder, { Name = "SignPost", Size = Vector3.new(cw, top - y, cw), CFrame = ctx.at(x, (y + top) / 2, z), Color = cream, Material = Enum.Material.Metal })
			for _, cy in { y + 1, y + 10.2, top - 0.15 } do
				trimPart(folder, { Name = "SignCollar", Size = Vector3.new(cw + 0.2, 0.25, cw + 0.2), CFrame = ctx.at(x, cy, z), Color = GILT, Material = Enum.Material.Metal })
			end
			trimPart(folder, { Name = "SignFinial", shape = "Ball", Size = Vector3.new(0.9, 0.9, 0.9), CFrame = ctx.at(x, top + 0.45, z), Color = GILT, Material = Enum.Material.Metal })
		end
		-- the board fills the gap between the columns exactly (no overlap)
		local by = y + 12.4
		local board = part(folder, { Name = "PierSign", Size = Vector3.new(bw, 4, 0.4), CFrame = ctx.at((inner0 + inner1) / 2, by, z), Color = navy })
		for _, dy in { -2.1, 2.1 } do
			trimPart(folder, { Name = "SignFrame", Size = Vector3.new(bw, 0.2, 0.5), CFrame = ctx.at((inner0 + inner1) / 2, by + dy, z), Color = GILT, Material = Enum.Material.Metal })
		end
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local t = Build.label(board, face, "COD ALMIGHTY\nPIER", GOLD)
			t.LineHeight = 0.9
			local pad = Instance.new("UIPadding")
			pad.PaddingTop = UDim.new(0.08, 0)
			pad.PaddingBottom = UDim.new(0.08, 0)
			pad.PaddingLeft = UDim.new(0.05, 0)
			pad.PaddingRight = UDim.new(0.05, 0)
			pad.Parent = t
			local stroke = Instance.new("UIStroke")
			stroke.Color = Color3.fromRGB(60, 40, 10)
			stroke.Thickness = 2
			stroke.Parent = t
		end
		-- a crown above the board, sitting on its frame
		trimPart(folder, { Name = "SignCrown", shape = "Cylinder", Size = Vector3.new(0.3, 3.4, 3.4), CFrame = ctx.at((x0 + x1) / 2, by + 2.2, z) * CFrame.Angles(0, math.pi / 2, 0), Color = navy })
		trimPart(folder, { Name = "SignCrownStar", shape = "Ball", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = ctx.at((x0 + x1) / 2, by + 4.15, z), Color = GILT, Material = Enum.Material.Neon })
		-- bulbs along the bottom of the frame on both faces
		for _, face in { -1, 1 } do
			for i = 0, 11 do
				local bulb = trimPart(folder, {
					Name = "SignBulb",
					shape = "Ball",
					Size = Vector3.new(0.3, 0.3, 0.3),
					CFrame = ctx.at(inner0 + bw * (i + 0.5) / 12, by - 2.1, z + face * 0.32),
					Color = if i % 2 == 0 then GOLD else Color3.fromRGB(255, 120, 160),
					Material = Enum.Material.Neon,
				})
				CollectionService:AddTag(bulb, "NightGlow")
			end
		end
	end,
}

local UpgradeVisuals = {}

UpgradeVisuals.person = person
UpgradeVisuals.fish = fish

-- True if an upgrade has its own look (otherwise it gets a labelled crate).
function UpgradeVisuals.has(id: string): boolean
	return builders[id] ~= nil
end

-- Build the look for one upgrade inside its own folder.
-- Plots are roomier than the layouts were drawn for, so outdoor things
-- beside the building (tables, the statue, the kids' corner...) are slid
-- this far further out to the side, away from the walls and each other.
UpgradeVisuals.SPREAD = 6
-- Garden upgrades are placed where they go, whatever the building's size.
local FIXED_IDS: { [string]: boolean } = { tubs = true, borders = true, palms = true, patio = true, fountain = true }
local PIER_IDS: { [string]: boolean } = {}
for _, u in Config.Upgrades do
	if u.stage == "Pier" then
		PIER_IDS[u.id] = true
	end
end

spreadOut = function(folder: Folder, ctx: Ctx, id: string)
	if PIER_IDS[id] or FIXED_IDS[id] then
		return
	end
	local origin = ctx.at(0, 0, 0)
	local edge = ctx.info.halfWidth + 1.2
	-- Things made of several touching parts (a bench: top, seats, legs) move
	-- together, judged by the middle of the whole thing, so none is split.
	type Item = { inst: Instance, lo: Vector3, hi: Vector3 }
	local items: { Item } = {}
	for _, child in folder:GetChildren() do
		local cf: CFrame, size: Vector3
		if child:IsA("Model") then
			cf, size = child:GetBoundingBox()
		elseif child:IsA("BasePart") then
			cf, size = child.CFrame, child.Size
		else
			continue
		end
		-- bounds in the plot's own space (plots only turn about Y)
		local c = origin:PointToObjectSpace(cf.Position)
		local half = Vector3.zero
		for _, axis in { cf.RightVector * size.X, cf.UpVector * size.Y, cf.LookVector * size.Z } do
			local a = origin:VectorToObjectSpace(axis)
			half += Vector3.new(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) / 2
		end
		table.insert(items, { inst = child, lo = c - half, hi = c + half })
	end
	local group: { number } = {}
	for i = 1, #items do
		group[i] = i
	end
	local function root(i: number): number
		while group[i] ~= i do
			i = group[i]
		end
		return i
	end
	local touch = 0.05
	for i = 1, #items do
		for j = i + 1, #items do
			local a, b = items[i], items[j]
			if a.lo.X <= b.hi.X + touch and b.lo.X <= a.hi.X + touch and a.lo.Y <= b.hi.Y + touch and b.lo.Y <= a.hi.Y + touch and a.lo.Z <= b.hi.Z + touch and b.lo.Z <= a.hi.Z + touch then
				group[root(i)] = root(j)
			end
		end
	end
	local boxes: { [number]: { lo: Vector3, hi: Vector3 } } = {}
	for i, it in items do
		local g = root(i)
		local box = boxes[g]
		if box then
			box.lo = box.lo:Min(it.lo)
			box.hi = box.hi:Max(it.hi)
		else
			boxes[g] = { lo = it.lo, hi = it.hi }
		end
	end
	for i, it in items do
		local box = boxes[root(i)]
		local mid = (box.lo + box.hi) / 2
		if math.abs(mid.X) >= edge and mid.Z < 24 then
			local shift = origin:VectorToWorldSpace(Vector3.new(math.sign(mid.X) * UpgradeVisuals.SPREAD, 0, 0))
			local child = it.inst
			if child:IsA("Model") then
				child:PivotTo(child:GetPivot() + shift)
			elseif child:IsA("BasePart") then
				child.CFrame += shift
			end
		end
	end
end

function UpgradeVisuals.build(parent: Instance, ctx: Ctx, id: string, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = id
	local builder = builders[id]
	if builder then
		builder(folder, ctx)
	else
		local crate = part(folder, {
			Name = "Crate",
			Size = Vector3.new(3, 3, 3),
			CFrame = ctx.at(-20, 1.5, 14),
			Color = Color3.fromRGB(200, 150, 90),
			Material = Enum.Material.WoodPlanks,
		})
		Build.billboard(crate, name, 3, 6, 1.5)
	end
	spreadOut(folder, ctx, id)
	folder.Parent = parent
	return folder
end

return UpgradeVisuals
