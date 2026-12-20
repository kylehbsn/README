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
	for _, dx in { -2, 2 } do
		part(folder, { Name = "Leg", Size = Vector3.new(0.3, 2.6, 4.6), CFrame = at(x + dx, 1.3, z), Color = colour })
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
			local lamp = part(folder, { Name = "Uplight", Size = Vector3.new(0.8, 0.5, 0.8), CFrame = at(19 + dx, 0.25, -12.5), Color = Color3.fromRGB(40, 40, 45), Material = Enum.Material.Metal })
			local light = Instance.new("SpotLight")
			light.Face = Enum.NormalId.Top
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
}

local UpgradeVisuals = {}

UpgradeVisuals.person = person
UpgradeVisuals.fish = fish

-- True if an upgrade has its own look (otherwise it gets a labelled crate).
function UpgradeVisuals.has(id: string): boolean
	return builders[id] ~= nil
end

-- Build the look for one upgrade inside its own folder.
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
	folder.Parent = parent
	return folder
end

return UpgradeVisuals
