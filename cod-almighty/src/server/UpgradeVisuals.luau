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
	part(folder, { Name = "Handle", Size = Vector3.new(0.3, 0.3, 2), CFrame = at(x, h + 0.5, z + d / 2 + 0.1), Color = STEEL, CanCollide = false })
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
	local model = Rigs.rig({
		skin = skin,
		shirt = shirt,
		trousers = Color3.fromRGB(45, 50, 70),
		scale = scale,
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
	if style == "guard" then
		piece(Vector3.new(hs.X * 0.9, hs.Y * 0.18, 0.1), Color3.fromRGB(15, 15, 20), "Head", CFrame.new(0, hs.Y * 0.08, -hs.Z * 0.5 - 0.03))
		-- hi-vis jacket with reflective stripes
		local hiVis = Color3.fromRGB(215, 255, 40)
		piece(Vector3.new(ts.X * 1.06, ts.Y * 0.98, ts.Z * 1.1), hiVis, "UpperTorso", CFrame.new(0, -ts.Y * 0.02, 0))
		for _, y in { -0.18, 0.12 } do
			piece(Vector3.new(ts.X * 1.08, ts.Y * 0.08, ts.Z * 1.12), Color3.fromRGB(220, 225, 230), "UpperTorso", CFrame.new(0, ts.Y * y, 0), nil, Enum.Material.Neon)
		end
		local vest = piece(Vector3.new(ts.X * 0.5, ts.Y * 0.2, 0.05), Color3.fromRGB(20, 20, 25), "UpperTorso", CFrame.new(0, ts.Y * 0.33, ts.Z * 0.56 + 0.03))
		local back = Build.label(vest, Enum.NormalId.Back, "SECURITY", Color3.new(1, 1, 1))
		back.Font = Enum.Font.GothamBlack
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
	end,
	sausage = function(folder, ctx)
		part(folder, {
			Name = "Sausage",
			shape = "Cylinder",
			Size = Vector3.new(3, 0.8, 0.8),
			CFrame = ctx.at(-4, ctx.info.roofY + 2.5, 4) * CFrame.Angles(0, 0, math.rad(20)),
			Color = Color3.fromRGB(190, 95, 60),
		})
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
		-- string from pole top to pole top; flag corners touch it
		local points = {}
		for i = 0, 20 do
			local t = i / 20
			table.insert(points, ctx.at(-11 + 22 * t, 11.7 - math.sin(t * math.pi) * 1.2, 16).Position)
		end
		Build.rope(folder, points)
		for i = 0, 9 do
			local x = -10 + i * 2.2
			local sag = math.sin((x + 11) / 22 * math.pi) * 1.2
			part(folder, {
				Name = "Flag",
				Size = Vector3.new(0.1, 1, 1),
				CFrame = ctx.at(x, 11 - sag, 16) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 4, 0, 0),
				Color = colours[(i % #colours) + 1],
				CanCollide = false,
			})
		end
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
		bench(folder, ctx, -13, 14.5, Color3.fromRGB(170, 120, 70))
		bench(folder, ctx, 20.5, 15.5, Color3.fromRGB(170, 120, 70))
	end,
	pat = function(folder, ctx)
		chef(folder, ctx, "pat", Color3.fromRGB(230, 90, 150), "Auntie Pat", 1)
	end,
	umbrellas = function(folder, ctx)
		umbrella(folder, ctx, -13, 14.5, Color3.fromRGB(240, 80, 80))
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
		-- Victorian double lamps on the railing line, about 3 m tall:
		-- a fluted iron column on a foot, gilt collars, a crossarm along the
		-- rail and a lantern at each end (warm glass that glows at night)
		local P = Buildings.Pier
		local function lamp(x: number, z: number)
			local base = ctx.at(x, P.y, z)
			trimPart(folder, { Name = "PierLampFoot", Size = Vector3.new(0.8, 0.6, 0.8), CFrame = base * CFrame.new(0, 0.3, 0), Color = IRON_DARK, Material = Enum.Material.Metal })
			part(folder, { Name = "PierLampPost", shape = "Cylinder", Size = Vector3.new(8, 0.4, 0.4), CFrame = base * CFrame.new(0, 4, 0) * UPRIGHT, Color = IRON_TEAL, Material = Enum.Material.Metal })
			for _, y in { 0.8, 4.2, 7.6 } do
				trimPart(folder, { Name = "PierLampCollar", shape = "Cylinder", Size = Vector3.new(0.25, 0.6, 0.6), CFrame = base * CFrame.new(0, y, 0) * UPRIGHT, Color = GILT, Material = Enum.Material.Metal })
			end
			trimPart(folder, { Name = "PierLampArm", Size = Vector3.new(0.18, 0.18, 2.2), CFrame = base * CFrame.new(0, 7.9, 0), Color = IRON_TEAL, Material = Enum.Material.Metal })
			trimPart(folder, { Name = "PierLampFinial", shape = "Ball", Size = Vector3.new(0.45, 0.45, 0.45), CFrame = base * CFrame.new(0, 8.25, 0), Color = GILT, Material = Enum.Material.Metal })
			for k, dz in { -1.1, 1.1 } do
				local lantern = base * CFrame.new(0, 7.2, dz)
				trimPart(folder, { Name = "PierLampHanger", Size = Vector3.new(0.1, 0.5, 0.1), CFrame = base * CFrame.new(0, 7.65, dz), Color = IRON_TEAL, Material = Enum.Material.Metal })
				trimPart(folder, { Name = "PierLampCap", Size = Vector3.new(0.75, 0.15, 0.75), CFrame = lantern * CFrame.new(0, 0.45, 0), Color = IRON_TEAL, Material = Enum.Material.Metal })
				local glass = trimPart(folder, {
					Name = "PierLampGlobe",
					Size = Vector3.new(0.55, 0.75, 0.55),
					CFrame = lantern,
					Color = Color3.fromRGB(255, 240, 200),
					Material = Enum.Material.Neon,
				})
				CollectionService:AddTag(glass, "NightGlow")
				trimPart(folder, { Name = "PierLampBase", Size = Vector3.new(0.6, 0.12, 0.6), CFrame = lantern * CFrame.new(0, -0.43, 0), Color = IRON_TEAL, Material = Enum.Material.Metal })
				if k == 1 then
					local light = Instance.new("PointLight")
					light.Range = 14
					light.Brightness = 0.8
					light.Color = Color3.fromRGB(255, 220, 160)
					light.Parent = glass
				end
			end
		end
		for z = 44, 88, 14 do
			lamp(P.x0 + 0.15, z)
			if z + 7 < P.platZ0 - 2 then -- the last one would stand in the pier sign
				lamp(P.x1 - 0.15, z + 7)
			end
		end
		for _, c in { { P.platX0 + 0.15, P.platZ0 + 1.4 }, { P.platX1 - 0.15, P.platZ0 + 1.4 }, { P.platX0 + 0.15, P.platZ1 - 1.4 }, { P.platX1 - 0.15, P.platZ1 - 1.4 } } do
			lamp(c[1], c[2])
		end
	end,
	pierkiosk = function(folder, ctx)
		-- a little white hut at the front right of the platform, serving
		-- through a hatch towards the middle; its fryer cooks like any other
		local P = Buildings.Pier
		local y = P.y
		local white = Color3.fromRGB(245, 245, 240)
		local x0, x1, z0, z1, h = 9.5, 14.5, 93.5, 99.5, 6.8
		local function wallPart(name: string, cx: number, cy: number, cz: number, sx: number, sy: number, sz: number)
			part(folder, { Name = name, Size = Vector3.new(sx, sy, sz), CFrame = ctx.at(cx, y + cy, cz), Color = white, Material = Enum.Material.WoodPlanks })
		end
		wallPart("KioskBack", x1 - 0.2, h / 2, (z0 + z1) / 2, 0.4, h, z1 - z0)
		wallPart("KioskSide", (x0 + x1) / 2, h / 2, z0 + 0.2, x1 - x0, h, 0.4)
		wallPart("KioskSide", (x0 + x1) / 2, h / 2, z1 - 0.2, x1 - x0, h, 0.4)
		-- front: solid below and above a wide serving hatch
		wallPart("KioskFront", x0 + 0.2, 1.4, (z0 + z1) / 2, 0.4, 2.8, z1 - z0)
		wallPart("KioskFront", x0 + 0.2, (4.8 + h) / 2, (z0 + z1) / 2, 0.4, h - 4.8, z1 - z0)
		part(folder, { Name = "KioskCounter", Size = Vector3.new(1.2, 0.3, z1 - z0), CFrame = ctx.at(x0 - 0.2, y + 2.9, (z0 + z1) / 2), Color = Color3.fromRGB(40, 150, 140) })
		part(folder, { Name = "KioskRoof", Size = Vector3.new(x1 - x0 + 1, 0.5, z1 - z0 + 1), CFrame = ctx.at((x0 + x1) / 2, y + h + 0.25, (z0 + z1) / 2), Color = Color3.fromRGB(40, 150, 140) })
		-- trim: teal corner boards, a white fascia round the roof, a menu board
		for _, cx in { x0, x1 } do
			for _, cz in { z0, z1 } do
				trimPart(folder, { Name = "KioskCorner", Size = Vector3.new(0.3, h, 0.3), CFrame = ctx.at(cx, y + h / 2, cz), Color = IRON_TEAL })
			end
		end
		trimPart(folder, { Name = "KioskFascia", Size = Vector3.new(x1 - x0 + 1.1, 0.35, z1 - z0 + 1.1), CFrame = ctx.at((x0 + x1) / 2, y + h + 0.05, (z0 + z1) / 2), Color = WHITE })
		trimPart(folder, { Name = "KioskHatchFrame", Size = Vector3.new(0.5, 0.2, z1 - z0), CFrame = ctx.at(x0 + 0.2, y + 4.85, (z0 + z1) / 2), Color = IRON_TEAL })
		local menuBoard = trimPart(folder, { Name = "KioskMenu", Size = Vector3.new(0.1, 1.6, 1.3), CFrame = ctx.at(x0 - 0.05, y + 1.4, z0 + 1.2), Color = Color3.fromRGB(40, 40, 40) })
		Build.decal(menuBoard, "chalkboard", Enum.NormalId.Left)
		-- striped awning over the hatch
		for i = 0, 5 do
			part(folder, {
				Name = "KioskAwning",
				Size = Vector3.new(1.6, 0.2, 1),
				CFrame = ctx.at(x0 - 0.7, y + 5, z0 + 0.5 + i) * CFrame.Angles(0, 0, math.rad(-20)),
				Color = if i % 2 == 0 then Color3.fromRGB(230, 70, 70) else WHITE,
				CanCollide = false,
			})
		end
		local sign = part(folder, { Name = "KioskSign", Size = Vector3.new(0.2, 1.2, 4.6), CFrame = ctx.at(x0 - 0.05, y + h + 0.9, (z0 + z1) / 2), Color = Color3.fromRGB(30, 60, 120) })
		Build.label(sign, Enum.NormalId.Left, "CHIPS", Color3.fromRGB(255, 220, 80))
		local inside = { at = ctx.at, info = table.clone(ctx.info) }
		inside.info.floorY = y
		fryer(folder, inside, 12.6, 95.6, 0.6, Color3.fromRGB(70, 160, 200), false)
	end,
	sam = function(folder, ctx)
		person(folder, ctx, 11.4, 98, Color3.fromRGB(70, 160, 200), "Seaside Sam", 1, nil, Buildings.Pier.y)
	end,
	candyfloss = function(folder, ctx)
		-- a seaside candy floss cart, counter at about 1 m, on proper wheels
		local y = Buildings.Pier.y
		local pink = Color3.fromRGB(255, 150, 200)
		local cx, cz = -7.5, 96.5
		part(folder, { Name = "CartBody", Size = Vector3.new(3.4, 2.2, 2), CFrame = ctx.at(cx, y + 1.8, cz), Color = pink })
		trimPart(folder, { Name = "CartTrim", Size = Vector3.new(3.5, 0.15, 2.1), CFrame = ctx.at(cx, y + 0.75, cz), Color = WHITE })
		trimPart(folder, { Name = "CartTop", Size = Vector3.new(3.6, 0.15, 2.2), CFrame = ctx.at(cx, y + 2.95, cz), Color = WHITE })
		trimPart(folder, { Name = "CartPanel", Size = Vector3.new(2.6, 1.2, 0.05), CFrame = ctx.at(cx, y + 1.85, cz - 1.03), Color = Color3.fromRGB(255, 225, 240) })
		trimPart(folder, { Name = "FlossDrum", shape = "Cylinder", Size = Vector3.new(0.6, 1.3, 1.3), CFrame = ctx.at(cx + 0.6, y + 3.3, cz) * UPRIGHT, Color = Color3.fromRGB(230, 230, 235), Material = Enum.Material.Metal })
		for _, dx in { -1.2, 1.2 } do
			-- wheels turn the right way now (axle across the cart, along Z)
			trimPart(folder, { Name = "CartWheel", shape = "Cylinder", Size = Vector3.new(0.25, 1.4, 1.4), CFrame = ctx.at(cx + dx, y + 0.7, cz + 1.05) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(40, 40, 45) })
			trimPart(folder, { Name = "CartHub", shape = "Cylinder", Size = Vector3.new(0.3, 0.4, 0.4), CFrame = ctx.at(cx + dx, y + 0.7, cz + 1.1) * CFrame.Angles(0, math.pi / 2, 0), Color = GILT, Material = Enum.Material.Metal })
		end
		trimPart(folder, { Name = "CartHandle", Size = Vector3.new(0.15, 0.15, 1.6), CFrame = ctx.at(cx - 2, y + 2.4, cz), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood })
		part(folder, { Name = "CartPole", Size = Vector3.new(0.2, 3, 0.2), CFrame = ctx.at(cx - 1.4, y + 4.4, cz), Color = WHITE })
		trimPart(folder, { Name = "CartCanopyRib", Size = Vector3.new(0.12, 0.12, 3.6), CFrame = ctx.at(cx - 0.2, y + 5.75, cz), Color = WHITE })
		trimPart(folder, { Name = "CartCanopyRib", Size = Vector3.new(1.3, 0.12, 0.12), CFrame = ctx.at(cx - 0.8, y + 5.75, cz), Color = WHITE })
		-- a striped canopy
		for i = 0, 5 do
			trimPart(folder, {
				Name = "CartCanopy",
				Size = Vector3.new(4, 0.15, 0.6),
				CFrame = ctx.at(cx - 0.2, y + 5.95 - math.abs(i - 2.5) * 0.12, cz - 1.5 + i * 0.6),
				Color = if i % 2 == 0 then Color3.fromRGB(255, 150, 200) else WHITE,
				Material = Enum.Material.Fabric,
			})
		end
		for i = 0, 2 do
			local x = cx - 1.1 + i * 1.1
			trimPart(folder, { Name = "FlossStick", Size = Vector3.new(0.1, 1, 0.1), CFrame = ctx.at(x, y + 3.5, cz - 0.6), Color = WHITE })
			trimPart(folder, { Name = "Floss", shape = "Ball", Size = Vector3.new(1, 1.1, 1), CFrame = ctx.at(x, y + 4.3, cz - 0.6), Color = if i == 1 then Color3.fromRGB(150, 200, 255) else pink, Material = Enum.Material.Fabric })
		end
	end,
	pierbenches = function(folder, ctx)
		-- classic seaside benches (1.8 m long, seat at about 45 cm) with
		-- cast-iron ends, wooden slats and arms, and a litter bin between them
		local y = Buildings.Pier.y
		local wood = Color3.fromRGB(160, 110, 65)
		local function seasideBench(z: number)
			local o = ctx.at(-10.6, y, z) -- faces the middle of the platform (+X)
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
		seasideBench(100.2)
		seasideBench(106.8)
		-- litter bin: about 90 cm tall, on a little plinth, gilt band
		local b = ctx.at(-11, y, 103.5)
		trimPart(folder, { Name = "BinPlinth", Size = Vector3.new(1.4, 0.2, 1.4), CFrame = b * CFrame.new(0, 0.1, 0), Color = Color3.fromRGB(190, 185, 175), Material = Enum.Material.Concrete })
		part(folder, { Name = "PierBin", shape = "Cylinder", Size = Vector3.new(2.2, 1.2, 1.2), CFrame = b * CFrame.new(0, 1.3, 0) * UPRIGHT, Color = IRON_DARK, Material = Enum.Material.Metal })
		trimPart(folder, { Name = "PierBinBand", shape = "Cylinder", Size = Vector3.new(0.2, 1.26, 1.26), CFrame = b * CFrame.new(0, 1.9, 0) * UPRIGHT, Color = GILT, Material = Enum.Material.Metal })
		trimPart(folder, { Name = "PierBinLid", shape = "Cylinder", Size = Vector3.new(0.25, 1.35, 1.35), CFrame = b * CFrame.new(0, 2.5, 0) * UPRIGHT, Color = IRON_DARK, Material = Enum.Material.Metal })
		trimPart(folder, { Name = "PierBinKnob", shape = "Ball", Size = Vector3.new(0.3, 0.3, 0.3), CFrame = b * CFrame.new(0, 2.7, 0), Color = GILT, Material = Enum.Material.Metal })
	end,
	telescopes = function(folder, ctx)
		-- coin-operated binoculars on pedestals, eyepieces at about 1.4 m,
		-- looking out to sea
		local y = Buildings.Pier.y
		for _, x in { 10, 13.2 } do
			local o = ctx.at(x, y, 122.4)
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
		local y = Buildings.Pier.y
		local mint = Color3.fromRGB(170, 235, 210)
		part(folder, { Name = "IceCounter", Size = Vector3.new(2.4, 3, 5), CFrame = ctx.at(11, y + 1.5, 104.5), Color = mint })
		part(folder, { Name = "IceTop", Size = Vector3.new(2.6, 0.3, 5.2), CFrame = ctx.at(11, y + 3.15, 104.5), Color = WHITE })
		part(folder, { Name = "IceBack", Size = Vector3.new(0.4, 5, 5), CFrame = ctx.at(13.8, y + 2.5, 104.5), Color = mint })
		-- a glass display front and a striped canopy
		trimPart(folder, { Name = "IceGlass", Size = Vector3.new(0.6, 0.8, 4.8), CFrame = ctx.at(10.1, y + 3.6, 104.5) * CFrame.Angles(0, 0, math.rad(20)), Color = Color3.fromRGB(200, 230, 240), Material = Enum.Material.Glass, Transparency = 0.4 })
		trimPart(folder, { Name = "IceTrim", Size = Vector3.new(2.5, 0.15, 5.1), CFrame = ctx.at(11, y + 0.3, 104.5), Color = WHITE })
		for i = 0, 5 do
			trimPart(folder, {
				Name = "IceCanopy",
				Size = Vector3.new(3.6, 0.12, 0.85),
				CFrame = ctx.at(11.9, y + 5.2, 102.4 + i * 0.85) * CFrame.Angles(0, 0, math.rad(12)),
				Color = if i % 2 == 0 then Color3.fromRGB(255, 160, 190) else WHITE,
				Material = Enum.Material.Fabric,
			})
		end
		-- a giant cone on top
		part(folder, { Name = "GiantCone", shape = "Wedge", Size = Vector3.new(1.6, 2.6, 1.6), CFrame = ctx.at(13.8, y + 6.3, 104.5) * CFrame.Angles(math.pi, 0, 0), Color = Color3.fromRGB(220, 170, 100), CanCollide = false })
		part(folder, { Name = "GiantScoop", shape = "Ball", Size = Vector3.new(2, 2, 2), CFrame = ctx.at(13.8, y + 7.9, 104.5), Color = Color3.fromRGB(255, 190, 210), CanCollide = false })
		for i, c in { Color3.fromRGB(255, 240, 200), Color3.fromRGB(255, 160, 190), Color3.fromRGB(150, 90, 60) } do
			part(folder, { Name = "Tub", shape = "Cylinder", Size = Vector3.new(0.5, 1, 1), CFrame = ctx.at(11, y + 3.45, 102.9 + i * 0.8) * CFrame.Angles(0, 0, math.pi / 2), Color = c, CanCollide = false })
		end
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
		local y = Buildings.Pier.y
		local x0, x1, z0, z1, h = -11.6, -4.6, 109.5, 121.5, 7
		local red = Color3.fromRGB(200, 50, 70)
		part(folder, { Name = "ArcadeBack", Size = Vector3.new(0.4, h, z1 - z0), CFrame = ctx.at(x0 + 0.2, y + h / 2, (z0 + z1) / 2), Color = red })
		for _, z in { z0 + 0.2, z1 - 0.2 } do
			part(folder, { Name = "ArcadeSide", Size = Vector3.new(x1 - x0, h, 0.4), CFrame = ctx.at((x0 + x1) / 2, y + h / 2, z), Color = red })
		end
		part(folder, { Name = "ArcadeRoof", Size = Vector3.new(x1 - x0 + 0.6, 0.5, z1 - z0 + 0.6), CFrame = ctx.at((x0 + x1) / 2, y + h + 0.25, (z0 + z1) / 2), Color = Color3.fromRGB(255, 200, 40) })
		local sign = part(folder, { Name = "ArcadeSign", Size = Vector3.new(0.3, 1.6, 9), CFrame = ctx.at(x1 + 0.1, y + h - 0.4, (z0 + z1) / 2), Color = Color3.fromRGB(30, 30, 60) })
		Build.label(sign, Enum.NormalId.Right, "AMUSEMENTS", Color3.fromRGB(255, 220, 80))
		-- machines along the back wall, glowing
		local glow = { Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 120, 200), Color3.fromRGB(150, 255, 120) }
		for i = 0, 3 do
			local z = z0 + 2 + i * 2.7
			local machine = part(folder, { Name = "Machine", Size = Vector3.new(1.6, 3.6, 2), CFrame = ctx.at(x0 + 1.3, y + 1.8, z), Color = Color3.fromRGB(40, 40, 50) })
			CollectionService:AddTag(machine, "ArcadeMachine")
			ridePrompt(machine, "Play", "Catch the Cod", "arcade")
			local screen = part(folder, { Name = "MachineScreen", Size = Vector3.new(0.1, 1.2, 1.4), CFrame = ctx.at(x0 + 2.15, y + 2.6, z), Color = glow[(i % #glow) + 1], Material = Enum.Material.Neon })
			CollectionService:AddTag(screen, "NightGlow")
		end
		-- bulbs along the open front
		for i = 0, 7 do
			part(folder, { Name = "ArcadeBulb", shape = "Ball", Size = Vector3.new(0.4, 0.4, 0.4), CFrame = ctx.at(x1 + 0.3, y + h - 1.4, z0 + 0.8 + i * 1.5), Color = if i % 2 == 0 then GOLD else WHITE, Material = Enum.Material.Neon, CanCollide = false })
		end
	end,
	helter = function(folder, ctx)
		local y = Buildings.Pier.y
		local cx, cz = 11.5, 115
		local tower = part(folder, { Name = "HelterTower", shape = "Cylinder", Size = Vector3.new(13, 3, 3), CFrame = ctx.at(cx, y + 6.5, cz) * CFrame.Angles(0, 0, math.pi / 2), Color = WHITE })
		tower.CanCollide = true
		tower:SetAttribute("Turns", 2.5)
		tower:SetAttribute("Top", 12)
		CollectionService:AddTag(tower, "HelterSkelter")
		ridePrompt(tower, "Slide down", "Helter Skelter", "helter")
		part(folder, { Name = "HelterRoof", shape = "Wedge", Size = Vector3.new(3.6, 3, 3.6), CFrame = ctx.at(cx, y + 14.5, cz), Color = Color3.fromRGB(230, 70, 70), CanCollide = false })
		part(folder, { Name = "HelterFlag", Size = Vector3.new(0.1, 1, 1.6), CFrame = ctx.at(cx, y + 16.5, cz + 0.8), Color = GOLD, CanCollide = false })
		-- the slide: red and yellow bands spiralling down
		local n = 28
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2 * 2.5
			local hgt = 12 - i * (11 / n)
			part(folder, {
				Name = "Slide",
				Size = Vector3.new(1.4, 0.25, 1.4),
				CFrame = ctx.at(cx + math.cos(a) * 2.3, y + hgt, cz + math.sin(a) * 2.3) * CFrame.Angles(0, -a, 0),
				Color = if i % 4 < 2 then Color3.fromRGB(230, 70, 70) else Color3.fromRGB(255, 210, 60),
				CanCollide = false,
			})
		end
	end,
	bigwheel = function(folder, ctx)
		-- The wheel turns on each player's screen (see the client's Rides),
		-- all in step with the server clock, and you can ride a gondola.
		local y = Buildings.Pier.y
		local cx, cz, r, hang = 2.8, 121.5, 5.5, 1.4
		local cy = y + r + hang + 2.1
		local white = Color3.fromRGB(245, 245, 250)
		-- A-frame legs either side of the wheel (you can walk through them)
		for _, dz in { -1.2, 1.2 } do
			for _, dx in { -1, 1 } do
				local foot = Vector3.new(cx + dx * 3.4, y, cz + dz)
				local top = Vector3.new(cx, cy, cz + dz)
				local mid = (foot + top) / 2
				local len = (top - foot).Magnitude
				part(folder, {
					Name = "WheelLeg",
					Size = Vector3.new(0.4, len, 0.4),
					CFrame = ctx.at(mid.X, mid.Y, mid.Z) * CFrame.Angles(0, 0, math.atan2(-(top.X - foot.X), top.Y - foot.Y)),
					Color = white,
					Material = Enum.Material.Metal,
					CanCollide = false,
				})
			end
		end
		local hub = part(folder, { Name = "WheelHub", shape = "Cylinder", Size = Vector3.new(2.4, 1, 1), CFrame = ctx.at(cx, cy, cz) * CFrame.Angles(0, math.pi / 2, 0), Color = GOLD, Material = Enum.Material.Metal, CanCollide = false })
		hub:SetAttribute("Radius", r)
		hub:SetAttribute("Hang", hang)
		CollectionService:AddTag(hub, "BigWheel")
		local n = 10
		local colours = { Color3.fromRGB(230, 70, 70), Color3.fromRGB(80, 170, 230), Color3.fromRGB(255, 210, 60), Color3.fromRGB(120, 210, 120) }
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2
			local ex, ey = math.cos(a) * r, math.sin(a) * r
			part(folder, { Name = "Spoke", Size = Vector3.new(0.2, r, 0.2), CFrame = ctx.at(cx + ex / 2, cy + ey / 2, cz) * CFrame.Angles(0, 0, a - math.pi / 2), Color = white, CanCollide = false })
			local a2 = (i + 0.5) / n * math.pi * 2
			part(folder, { Name = "Rim", Size = Vector3.new(0.25, 2 * r * math.sin(math.pi / n), 0.25), CFrame = ctx.at(cx + math.cos(a2) * r * math.cos(math.pi / n), cy + math.sin(a2) * r * math.cos(math.pi / n), cz) * CFrame.Angles(0, 0, a2), Color = white, CanCollide = false })
			local bulb = part(folder, { Name = "WheelBulb", shape = "Ball", Size = Vector3.new(0.4, 0.4, 0.4), CFrame = ctx.at(cx + ex, cy + ey, cz), Color = GOLD, Material = Enum.Material.Neon, CanCollide = false })
			CollectionService:AddTag(bulb, "NightGlow")
			-- a gondola hanging under each spoke end, big enough to sit in
			part(folder, { Name = "Gondola", Size = Vector3.new(2.2, 1.2, 1.6), CFrame = ctx.at(cx + ex, cy + ey - hang, cz), Color = colours[(i % #colours) + 1], CanCollide = false })
		end
		local step = part(folder, { Name = "WheelStep", Size = Vector3.new(2.4, 0.2, 1.4), CFrame = ctx.at(cx, y + 0.1, cz - 2.6), Color = GOLD, CanCollide = false })
		ridePrompt(step, "Ride", "Big Wheel", "wheel")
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
		local cw = 0.6
		local inner0, inner1 = x0 + cw / 2, x1 - cw / 2
		local bw = inner1 - inner0
		local top = y + 11
		for _, x in { x0, x1 } do
			trimPart(folder, { Name = "SignPlinth", Size = Vector3.new(1.1, 0.6, 1.1), CFrame = ctx.at(x, y + 0.3, z), Color = IRON_DARK, Material = Enum.Material.Metal })
			part(folder, { Name = "SignPost", Size = Vector3.new(cw, top - y, cw), CFrame = ctx.at(x, (y + top) / 2, z), Color = cream, Material = Enum.Material.Metal })
			for _, cy in { y + 1, y + 7.3, top - 0.15 } do
				trimPart(folder, { Name = "SignCollar", Size = Vector3.new(cw + 0.2, 0.25, cw + 0.2), CFrame = ctx.at(x, cy, z), Color = GILT, Material = Enum.Material.Metal })
			end
			trimPart(folder, { Name = "SignFinial", shape = "Ball", Size = Vector3.new(0.7, 0.7, 0.7), CFrame = ctx.at(x, top + 0.35, z), Color = GILT, Material = Enum.Material.Metal })
		end
		-- the board fills the gap between the columns exactly (no overlap)
		local by = y + 9
		local board = part(folder, { Name = "PierSign", Size = Vector3.new(bw, 2.8, 0.35), CFrame = ctx.at((inner0 + inner1) / 2, by, z), Color = navy })
		for _, dy in { -1.5, 1.5 } do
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
		trimPart(folder, { Name = "SignCrown", shape = "Cylinder", Size = Vector3.new(0.3, 2.4, 2.4), CFrame = ctx.at((x0 + x1) / 2, by + 1.6, z) * CFrame.Angles(0, math.pi / 2, 0), Color = navy })
		trimPart(folder, { Name = "SignCrownStar", shape = "Ball", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = ctx.at((x0 + x1) / 2, by + 2.95, z), Color = GILT, Material = Enum.Material.Neon })
		-- bulbs along the bottom of the frame on both faces
		for _, face in { -1, 1 } do
			for i = 0, 7 do
				local bulb = trimPart(folder, {
					Name = "SignBulb",
					shape = "Ball",
					Size = Vector3.new(0.3, 0.3, 0.3),
					CFrame = ctx.at(inner0 + bw * (i + 0.5) / 8, by - 1.5, z + face * 0.3),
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
local PIER_IDS: { [string]: boolean } = {}
for _, u in Config.Upgrades do
	if u.stage == "Pier" then
		PIER_IDS[u.id] = true
	end
end

spreadOut = function(folder: Folder, ctx: Ctx, id: string)
	if PIER_IDS[id] then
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
