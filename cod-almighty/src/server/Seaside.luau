--!strict
-- The seaside beyond the plots, to wander round (looks only: nothing here
-- touches money or the tycoon):
--  * West end: a funfair by the park (carousel, bumper cars, stalls) and
--    a cliff walk out over the water and up to a viewpoint on the cliff top.
--  * East end: a little fishing harbour (moored boats, a fish stall, lobster
--    pots, a lifeboat station with a slipway), a rock shop and a souvenir
--    stall, and crazy golf and a putting green in the park.
--  * On the main beach: a lifeguard hut with red and yellow flags.
-- Moving bits (carousel, bumper cars, windmill, lifeboat, washing) are
-- animated on each device by client/Life, from tags set here.
-- Sizes are life size: 1 stud is about 0.34 m.

local CollectionService = game:GetService("CollectionService")

local Build = require(script.Parent.Build)
local Structures = require(script.Parent.Structures)

local Seaside = {}

local WHITE = Color3.fromRGB(250, 250, 245)
local RED = Color3.fromRGB(220, 60, 60)
local YELLOW = Color3.fromRGB(255, 205, 50)
local BLUE = Color3.fromRGB(60, 120, 220)
local TEAL = Color3.fromRGB(40, 150, 140)
local GOLD = Color3.fromRGB(230, 185, 80)
local NAVY = Color3.fromRGB(30, 40, 80)
local WOOD = Color3.fromRGB(150, 110, 75)
local DARKWOOD = Color3.fromRGB(95, 70, 50)
local STONE = Color3.fromRGB(200, 195, 182)
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- cylinders lie along X

-- solid: you can walk on it or bump into it
local function solid(parent: Instance, props: Build.PartProps): BasePart
	return Build.part(parent, props)
end

-- trim: looks only (no collisions, clicks or touches)
local function trim(parent: Instance, props: Build.PartProps): BasePart
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	return Build.part(parent, props)
end

-- an invisible wall so nobody walks off the edge (or into the sea)
local function guard(parent: Instance, x0: number, z0: number, x1: number, z1: number, y0: number?, y1: number?)
	local lo, hi = y0 or -6, y1 or 30
	Build.part(parent, {
		Name = "Guard",
		Size = Vector3.new(math.max(1, math.abs(x1 - x0)), hi - lo, math.max(1, math.abs(z1 - z0))),
		CFrame = CFrame.new((x0 + x1) / 2, (lo + hi) / 2, (z0 + z1) / 2),
		Transparency = 1,
		CanQuery = false,
		CastShadow = false,
	})
end

local function glow(p: BasePart): BasePart
	CollectionService:AddTag(p, "NightGlow")
	return p
end

local function bulb(parent: Instance, pos: Vector3, colour: Color3?)
	glow(trim(parent, { Name = "Bulb", shape = "Ball", Size = Vector3.new(0.4, 0.4, 0.4), CFrame = CFrame.new(pos), Color = colour or YELLOW, Material = Enum.Material.Neon }))
end

-- A railing (teal iron, chest high) from a to b on ground at height y.
-- Only the top rail collides.
local function railing(parent: Instance, a: Vector3, b: Vector3)
	local len = (b - a).Magnitude
	if len < 0.5 then
		return
	end
	local mid = (a + b) / 2
	local look = CFrame.lookAt(mid, b)
	solid(parent, { Name = "Rail", Size = Vector3.new(0.3, 0.3, len), CFrame = look + Vector3.new(0, 3, 0), Color = TEAL, Material = Enum.Material.Metal })
	trim(parent, { Name = "RailMid", Size = Vector3.new(0.2, 0.2, len), CFrame = look + Vector3.new(0, 1.5, 0), Color = TEAL, Material = Enum.Material.Metal })
	local n = math.max(1, math.floor(len / 4))
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		trim(parent, { Name = "RailPost", Size = Vector3.new(0.3, 3, 0.3), CFrame = CFrame.new(p + Vector3.new(0, 1.5, 0)), Color = TEAL, Material = Enum.Material.Metal })
	end
end

-- A striped awning roof made of slats (rises towards -Z in `cf` space).
local function awning(parent: Instance, cf: CFrame, w: number, d: number, a: Color3, b: Color3)
	local n = math.max(2, math.floor(w / 1.2))
	for i = 0, n - 1 do
		trim(parent, {
			Name = "Awning",
			Size = Vector3.new(w / n + 0.02, 0.2, d),
			CFrame = cf * CFrame.new(-w / 2 + (i + 0.5) * w / n, 0, 0) * CFrame.Angles(math.rad(-15), 0, 0),
			Color = if i % 2 == 0 then a else b,
			Material = Enum.Material.Fabric,
		})
	end
end

-- A seated bench (seat 45 cm), facing along `cf`'s look direction.
local function bench(parent: Instance, cf: CFrame)
	solid(parent, { Name = "BenchSeat", Size = Vector3.new(5, 0.3, 1.5), CFrame = cf * CFrame.new(0, 1.35, 0), Color = WOOD, Material = Enum.Material.WoodPlanks })
	trim(parent, { Name = "BenchBack", Size = Vector3.new(5, 1.3, 0.25), CFrame = cf * CFrame.new(0, 2.2, 0.72) * CFrame.Angles(math.rad(10), 0, 0), Color = WOOD, Material = Enum.Material.WoodPlanks })
	for _, dx in { -2.2, 2.2 } do
		trim(parent, { Name = "BenchLeg", Size = Vector3.new(0.25, 1.35, 1.4), CFrame = cf * CFrame.new(dx, 0.67, 0), Color = Color3.fromRGB(40, 45, 45), Material = Enum.Material.Metal })
	end
end

-- The plaza at each end of the promenade (level with it), with a sea wall
-- on the sea side and a railing and steps down to the beach.
local function plaza(parent: Instance, side: number, material: Enum.Material, texture: string)
	local inner, outer = side * 324, side * 470
	local x0, x1 = math.min(inner, outer), math.max(inner, outer)
	local slab = solid(parent, {
		Name = "Plaza",
		Size = Vector3.new(x1 - x0, 1, 48),
		CFrame = CFrame.new((x0 + x1) / 2, -0.5, 42),
		Color = Color3.fromRGB(215, 210, 200),
		Material = material,
	})
	Build.texture(slab, texture, 8, 8, { Enum.NormalId.Top })
	-- sea wall face, down into the water
	local face = solid(parent, { Name = "SeaWallFace", Size = Vector3.new(x1 - x0, 16, 1.2), CFrame = CFrame.new((x0 + x1) / 2, -8, 66.6), Color = STONE, Material = Enum.Material.Limestone })
	Build.texture(face, "stone", 6, 6, nil, Color3.fromRGB(230, 225, 210))
	Build.grime(face, nil, 0.5)
	trim(parent, { Name = "Coping", Size = Vector3.new(x1 - x0, 0.3, 1.6), CFrame = CFrame.new((x0 + x1) / 2, 0.1, 66.4), Color = Color3.fromRGB(180, 175, 165), Material = Enum.Material.Granite })
	-- the end wall of the plaza, down to the water too
	solid(parent, { Name = "SeaWallFace", Size = Vector3.new(1.2, 16, 49), CFrame = CFrame.new(outer + side * 0.6, -8, 42.4), Color = STONE, Material = Enum.Material.Limestone })
	-- the beach side: a retaining wall, a railing and steps down at z 38..44
	solid(parent, { Name = "RetainingWall", Size = Vector3.new(1, 2.2, 50), CFrame = CFrame.new(inner + side * 0.5 - side * 1, -1.1, 41), Color = STONE, Material = Enum.Material.Limestone })
	local rx = inner - side * 0.3
	railing(parent, Vector3.new(rx, 0, 18.5), Vector3.new(rx, 0, 37.6))
	railing(parent, Vector3.new(rx, 0, 44.4), Vector3.new(rx, 0, 65.8))
	for k = 1, 4 do
		-- steps go down onto the beach side of the wall
		local top = -0.5 * k
		solid(parent, {
			Name = "BeachStep",
			Size = Vector3.new(1, 2 + top, 6.4),
			CFrame = CFrame.new(inner - side * (k - 0.5), (-2 + top) / 2, 41),
			Color = Color3.fromRGB(205, 200, 190),
			Material = Enum.Material.Concrete,
		})
	end
	-- lamps along the sea wall
	for x = x0 + 12, x1 - 12, 24 do
		trim(parent, { Name = "PlazaLampPost", shape = "Cylinder", Size = Vector3.new(13, 0.5, 0.5), CFrame = CFrame.new(x, 6.5, 64.5) * UPRIGHT, Color = TEAL, Material = Enum.Material.Metal })
		local top = trim(parent, { Name = "PlazaLamp", shape = "Ball", Size = Vector3.new(1.6, 1.6, 1.6), CFrame = CFrame.new(x, 13.6, 64.5), Color = Color3.fromRGB(255, 250, 220), Material = Enum.Material.Neon })
		local light = Instance.new("PointLight")
		light.Range = 20
		light.Brightness = 1.2
		light.Color = Color3.fromRGB(255, 220, 160)
		light.Enabled = false
		light.Parent = top
		CollectionService:AddTag(light, "NightLight")
	end
end

-- Bounds round each end: the park, the plaza and the sea edge.
local function bounds(parent: Instance, side: number, seaGap: { number }?)
	local function sx(x: number): number
		return side * x
	end
	-- along the street and the plots, as before (nobody walks into the park
	-- that way: the way in is from the promenade)
	guard(parent, sx(326), -82, sx(327), 0)
	guard(parent, sx(424), -82.5, sx(447), -83.5) -- behind the park
	guard(parent, sx(446), -83, sx(447), 18.5) -- the far side of the park
	guard(parent, sx(470.5), 18, sx(471.5), 67.5) -- the far end of the plaza
	guard(parent, sx(445), 17.5, sx(471), 18.5) -- the gap between them
	-- the sea edge, with an optional gap (the cliff walk)
	if seaGap then
		local g0, g1 = seaGap[1], seaGap[2]
		guard(parent, sx(324), 67, g1, 68)
		guard(parent, g0, 67, sx(471), 68)
	else
		guard(parent, sx(324), 67, sx(471), 68)
	end
end

-- West: the funfair -----------------------------------------------------------

local function carousel(parent: Instance, c: Vector3)
	local model = Instance.new("Model")
	model.Name = "Carousel"
	model.Parent = parent
	local r = 9
	-- the floor you can stand on (it stays put; the horses go round)
	local floor = solid(model, { Name = "CarouselFloor", shape = "Cylinder", Size = Vector3.new(1, r * 2, r * 2), CFrame = CFrame.new(c + Vector3.new(0, 0.5, 0)) * UPRIGHT, Color = Color3.fromRGB(150, 40, 50), Material = Enum.Material.WoodPlanks })
	Build.texture(floor, "planks", 3, 3, { Enum.NormalId.Right }, Color3.fromRGB(190, 70, 70))
	trim(model, { Name = "CarouselStep", shape = "Cylinder", Size = Vector3.new(0.5, r * 2 + 2, r * 2 + 2), CFrame = CFrame.new(c + Vector3.new(0, 0.25, 0)) * UPRIGHT, Color = GOLD, Material = Enum.Material.Metal })
	local spin = Instance.new("Folder")
	spin.Name = "Spinner"
	spin.Parent = model
	spin:SetAttribute("Centre", c)
	spin:SetAttribute("Speed", 0.35)
	CollectionService:AddTag(spin, "Spinner")
	trim(spin, { Name = "CarouselCore", shape = "Cylinder", Size = Vector3.new(11, 4, 4), CFrame = CFrame.new(c + Vector3.new(0, 6.5, 0)) * UPRIGHT, Color = Color3.fromRGB(240, 220, 170) })
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local mirror = trim(spin, { Name = "CarouselMirror", Size = Vector3.new(1.4, 3, 0.1), CFrame = CFrame.new(c + Vector3.new(math.cos(a) * 2.05, 7, math.sin(a) * 2.05)) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = Color3.fromRGB(200, 220, 240), Material = Enum.Material.Glass, Reflectance = 0.4 })
		mirror.Transparency = 0.1
	end
	-- the canopy: a striped cone of rings and a scalloped rim with bulbs
	for i = 0, 5 do
		local rr = r + 1 - i * 1.7
		trim(spin, { Name = "CarouselRoof", shape = "Cylinder", Size = Vector3.new(0.9, rr * 2, rr * 2), CFrame = CFrame.new(c + Vector3.new(0, 12.4 + i * 0.8, 0)) * UPRIGHT, Color = if i % 2 == 0 then RED else WHITE })
	end
	trim(spin, { Name = "CarouselTop", shape = "Ball", Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(c + Vector3.new(0, 17.6, 0)), Color = GOLD, Material = Enum.Material.Metal })
	for k = 0, 23 do
		local a = k / 24 * math.pi * 2
		local p = c + Vector3.new(math.cos(a) * (r + 0.6), 11.6, math.sin(a) * (r + 0.6))
		trim(spin, { Name = "CarouselRim", Size = Vector3.new(0.3, 1.6, 2.6), CFrame = CFrame.lookAt(p, c + Vector3.new(0, 11.6, 0)) * CFrame.Angles(0, math.pi / 2, 0), Color = if k % 2 == 0 then GOLD else NAVY })
		bulb(spin, p + (p - Vector3.new(c.X, p.Y, c.Z)).Unit * 0.3, if k % 2 == 0 then WHITE else YELLOW)
	end
	-- horses on twisted brass poles, in two rings, bobbing up and down
	local colours = { WHITE, Color3.fromRGB(240, 230, 200), Color3.fromRGB(70, 50, 40), Color3.fromRGB(150, 150, 160) }
	local saddles = { RED, BLUE, Color3.fromRGB(70, 160, 90), Color3.fromRGB(150, 80, 180) }
	for ring, rad in { 4.6, 7.4 } do
		local n = if ring == 1 then 6 else 10
		for k = 0, n - 1 do
			local a = (k + ring * 0.25) / n * math.pi * 2
			local p = c + Vector3.new(math.cos(a) * rad, 0, math.sin(a) * rad)
			trim(spin, { Name = "CarouselPole", shape = "Cylinder", Size = Vector3.new(11, 0.25, 0.25), CFrame = CFrame.new(p + Vector3.new(0, 6.5, 0)) * UPRIGHT, Color = GOLD, Material = Enum.Material.Metal })
			-- a horse about 1.8 m long, facing along the way round
			local face = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a)))
			local base = face + Vector3.new(0, 3.6, 0)
			local colour = colours[((k + ring) % #colours) + 1]
			local bits = {
				trim(spin, { Name = "Horse", Size = Vector3.new(1.3, 1.6, 3.6), CFrame = base, Color = colour }),
				trim(spin, { Name = "Horse", Size = Vector3.new(1, 1, 2), CFrame = base * CFrame.new(0, 1.3, -1.9) * CFrame.Angles(math.rad(50), 0, 0), Color = colour }),
				trim(spin, { Name = "Horse", Size = Vector3.new(0.9, 0.9, 1.5), CFrame = base * CFrame.new(0, 2, -2.6), Color = colour }),
				trim(spin, { Name = "Horse", Size = Vector3.new(1.4, 0.3, 1.6), CFrame = base * CFrame.new(0, 0.9, 0), Color = saddles[((k + ring) % #saddles) + 1] }),
				trim(spin, { Name = "Horse", Size = Vector3.new(0.3, 0.9, 1.4), CFrame = base * CFrame.new(0, 1.9, -1.3), Color = GOLD }),
			}
			for _, dz in { -1.2, 1.2 } do
				for _, dx in { -0.4, 0.4 } do
					table.insert(bits, trim(spin, { Name = "Horse", Size = Vector3.new(0.3, 2.2, 0.3), CFrame = base * CFrame.new(dx, -1.6, dz) * CFrame.Angles(math.rad(if dz < 0 then -25 else 25), 0, 0), Color = colour }))
				end
			end
			for _, b in bits do
				b:SetAttribute("Bob", 0.9)
				b:SetAttribute("BobPhase", (k + ring) * 1.3)
			end
		end
	end
	glow(trim(model, { Name = "CarouselSign", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(c), Transparency = 1 }))
end

local function bumperCars(parent: Instance, c: Vector3)
	local model = Instance.new("Model")
	model.Name = "BumperCars"
	model.Parent = parent
	local w, d, h = 32, 20, 11
	local floor = solid(model, { Name = "DodgemFloor", Size = Vector3.new(w, 0.4, d), CFrame = CFrame.new(c + Vector3.new(0, 0.2, 0)), Color = Color3.fromRGB(70, 75, 85), Material = Enum.Material.DiamondPlate })
	floor.CastShadow = false
	trim(model, { Name = "DodgemCeiling", Size = Vector3.new(w, 0.2, d), CFrame = CFrame.new(c + Vector3.new(0, h - 0.6, 0)), Color = Color3.fromRGB(50, 50, 60), Material = Enum.Material.DiamondPlate })
	solid(model, { Name = "DodgemRoof", Size = Vector3.new(w + 3, 0.6, d + 3), CFrame = CFrame.new(c + Vector3.new(0, h, 0)), Color = BLUE })
	local sign = solid(model, { Name = "DodgemSign", Size = Vector3.new(16, 2.6, 0.4), CFrame = CFrame.new(c + Vector3.new(0, h + 1.6, -d / 2 - 1.3)), Color = NAVY })
	Build.label(sign, Enum.NormalId.Front, "DODGEMS", YELLOW)
	for _, dx in { -w / 2, w / 2 } do
		for _, dz in { -d / 2, d / 2 } do
			solid(model, { Name = "DodgemPost", Size = Vector3.new(0.6, h, 0.6), CFrame = CFrame.new(c + Vector3.new(dx, h / 2, dz)), Color = WHITE, Material = Enum.Material.Metal })
		end
	end
	for i = 0, 15 do
		local x = c.X - w / 2 + (i + 0.5) * w / 16
		bulb(model, Vector3.new(x, c.Y + h - 0.5, c.Z - d / 2 - 1.5), if i % 2 == 0 then RED else YELLOW)
		bulb(model, Vector3.new(x, c.Y + h - 0.5, c.Z + d / 2 + 1.5), if i % 2 == 0 then YELLOW else RED)
	end
	-- a padded barrier round the track, open at the front middle
	local function barrier(a: Vector3, b: Vector3)
		local len = (b - a).Magnitude
		local mid = (a + b) / 2
		solid(model, { Name = "DodgemBarrier", Size = Vector3.new(0.6, 1.4, len), CFrame = CFrame.lookAt(mid, b) + Vector3.new(0, 0.7, 0), Color = YELLOW })
	end
	local x0, x1, z0, z1 = c.X - w / 2, c.X + w / 2, c.Z - d / 2, c.Z + d / 2
	barrier(Vector3.new(x0, c.Y, z0), Vector3.new(c.X - 3, c.Y, z0))
	barrier(Vector3.new(c.X + 3, c.Y, z0), Vector3.new(x1, c.Y, z0))
	barrier(Vector3.new(x0, c.Y, z1), Vector3.new(x1, c.Y, z1))
	barrier(Vector3.new(x0, c.Y, z0), Vector3.new(x0, c.Y, z1))
	barrier(Vector3.new(x1, c.Y, z0), Vector3.new(x1, c.Y, z1))
	-- the cars (driven round on each device by client/Life)
	local carColours = { RED, BLUE, YELLOW, Color3.fromRGB(70, 180, 90), Color3.fromRGB(240, 120, 200), Color3.fromRGB(255, 140, 40) }
	for i, colour in carColours do
		local car = Instance.new("Model")
		car.Name = "Dodgem"
		local start = Vector3.new(x0 + 4 + (i - 1) * 4.8, c.Y + 0.4, c.Z + (if i % 2 == 0 then 3 else -3))
		local body = trim(car, { Name = "DodgemBody", Size = Vector3.new(3.2, 1.2, 4.6), CFrame = CFrame.new(start + Vector3.new(0, 1, 0)), Color = colour })
		trim(car, { Name = "DodgemBumper", Size = Vector3.new(3.8, 0.6, 5.2), CFrame = CFrame.new(start + Vector3.new(0, 0.5, 0)), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Rubber })
		trim(car, { Name = "DodgemSeat", Size = Vector3.new(2.4, 1.4, 0.5), CFrame = CFrame.new(start + Vector3.new(0, 2, 1.4)), Color = Color3.fromRGB(30, 30, 30) })
		trim(car, { Name = "DodgemPole", Size = Vector3.new(0.15, h - 2.6, 0.15), CFrame = CFrame.new(start + Vector3.new(0, 2 + (h - 2.6) / 2, 1.9)), Color = Color3.fromRGB(180, 180, 190), Material = Enum.Material.Metal })
		local wheelAt = start + Vector3.new(0, 2.1, -0.6)
		local dash = start + Vector3.new(0, 1.55, -1.1)
		trim(car, { Name = "DodgemColumn", Size = Vector3.new(0.15, 0.15, (wheelAt - dash).Magnitude + 0.1), CFrame = CFrame.lookAt((wheelAt + dash) / 2, wheelAt), Color = Color3.fromRGB(60, 60, 65), Material = Enum.Material.Metal })
		trim(car, { Name = "DodgemWheel", shape = "Cylinder", Size = Vector3.new(0.2, 1, 1), CFrame = CFrame.new(start + Vector3.new(0, 2.1, -0.6)) * CFrame.Angles(math.rad(60), 0, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(20, 20, 20) })
		car.PrimaryPart = body
		car:SetAttribute("ArenaMin", Vector3.new(x0 + 2.8, 0, z0 + 2.8))
		car:SetAttribute("ArenaMax", Vector3.new(x1 - 2.8, 0, z1 - 2.8))
		car:SetAttribute("Seed", i)
		CollectionService:AddTag(car, "Dodgem")
		car.Parent = model
	end
end

-- A fairground stall: counter, back wall, striped roof, sign and its game.
local function stall(parent: Instance, c: Vector3, title: string, colour: Color3, game: string)
	local model = Instance.new("Model")
	model.Name = "Stall"
	model.Parent = parent
	local w = 10
	-- faces -Z (towards the middle of the plaza)
	-- A proper fairground booth on a timber floor: panelled walls in the
	-- stall's colour with white corner posts banded in gold, a panelled
	-- counter with gold rondels and a plank top, a striped awning with a
	-- scalloped valance and festoon bulbs, a crested name board held on the
	-- front posts, a painted medallion on each side and a chalk price board.
	local gold = GOLD
	local floor = solid(model, { Name = "StallFloor", Size = Vector3.new(w + 0.6, 0.4, 7), CFrame = CFrame.new(c + Vector3.new(0, 0.2, 0)), Color = DARKWOOD, Material = Enum.Material.WoodPlanks })
	Build.texture(floor, "planks", 3, 3, { Enum.NormalId.Top }, WOOD)
	local function panel(size: Vector3, cf: CFrame, faces: { Enum.NormalId })
		local p = solid(model, { Name = "StallWall", Size = size, CFrame = cf, Color = colour, Material = Enum.Material.WoodPlanks })
		Build.texture(p, "planks", 1.4, 8, faces, colour:Lerp(WHITE, 0.25))
		Build.grime(p, faces, 0.15)
		return p
	end
	panel(Vector3.new(w, 7.6, 0.4), CFrame.new(c + Vector3.new(0, 4.2, 3)), { Enum.NormalId.Front, Enum.NormalId.Back })
	for _, dx in { -w / 2, w / 2 } do
		panel(Vector3.new(0.4, 7.6, 6), CFrame.new(c + Vector3.new(dx, 4.2, 0)), { Enum.NormalId.Left, Enum.NormalId.Right })
		-- a gold-rimmed medallion with a star on the outside of each side
		local out = if dx < 0 then -1 else 1
		trim(model, { Name = "StallMedallion", shape = "Cylinder", Size = Vector3.new(0.1, 3, 3), CFrame = CFrame.new(c + Vector3.new(dx + out * 0.22, 5, 0)), Color = gold, Material = Enum.Material.Metal })
		trim(model, { Name = "StallMedallion", shape = "Cylinder", Size = Vector3.new(0.12, 2.5, 2.5), CFrame = CFrame.new(c + Vector3.new(dx + out * 0.24, 5, 0)), Color = NAVY })
		local star = trim(model, { Name = "StallStar", Size = Vector3.new(0.05, 1.6, 1.6), CFrame = CFrame.new(c + Vector3.new(dx + out * 0.29, 5, 0)), Color = NAVY, Transparency = 1 })
		Build.label(star, if out < 0 then Enum.NormalId.Left else Enum.NormalId.Right, "★", YELLOW, nil, "plate")
	end
	-- trim bands: gold at the waist and the cornice, all the way round
	for _, y in { 3.3, 7.8 } do
		trim(model, { Name = "StallBand", Size = Vector3.new(w + 0.5, 0.25, 0.5), CFrame = CFrame.new(c + Vector3.new(0, y, 3)), Color = gold, Material = Enum.Material.Metal })
		for _, dx in { -w / 2, w / 2 } do
			trim(model, { Name = "StallBand", Size = Vector3.new(0.5, 0.25, 6.4), CFrame = CFrame.new(c + Vector3.new(dx, y, 0)), Color = gold, Material = Enum.Material.Metal })
		end
	end
	-- white corner posts banded in gold, the front pair rising to hold the board
	for _, dx in { -w / 2, w / 2 } do
		for _, dz in { -3.3, 3 } do
			local tall = if dz < 0 then 10.6 else 8.2
			solid(model, { Name = "StallPost", Size = Vector3.new(0.5, tall, 0.5), CFrame = CFrame.new(c + Vector3.new(dx, 0.4 + tall / 2, dz)), Color = WHITE, Material = Enum.Material.Wood })
			for k = 1, 4 do
				trim(model, { Name = "StallPostBand", Size = Vector3.new(0.56, 0.15, 0.56), CFrame = CFrame.new(c + Vector3.new(dx, 0.4 + k * tall / 5, dz)), Color = gold, Material = Enum.Material.Metal })
			end
			if dz < 0 then
				trim(model, { Name = "StallFinial", shape = "Ball", Size = Vector3.new(0.7, 0.7, 0.7), CFrame = CFrame.new(c + Vector3.new(dx, 0.4 + tall + 0.3, dz)), Color = gold, Material = Enum.Material.Metal })
			end
		end
	end
	-- the counter: panelled front, a darker kick board, gold rondels, plank top
	local counter = solid(model, { Name = "StallCounter", Size = Vector3.new(w - 0.5, 2.7, 0.8), CFrame = CFrame.new(c + Vector3.new(0, 1.75, -2.8)), Color = WHITE, Material = Enum.Material.Wood })
	Build.texture(counter, "planks", 1.2, 2.7, { Enum.NormalId.Front }, Color3.fromRGB(245, 240, 230))
	trim(model, { Name = "StallKick", Size = Vector3.new(w - 0.5, 0.5, 0.85), CFrame = CFrame.new(c + Vector3.new(0, 0.65, -2.8)), Color = colour:Lerp(Color3.new(0, 0, 0), 0.35), Material = Enum.Material.Wood })
	local top = solid(model, { Name = "StallCounterTop", Size = Vector3.new(w - 0.2, 0.25, 1.3), CFrame = CFrame.new(c + Vector3.new(0, 3.2, -2.85)), Color = WOOD, Material = Enum.Material.WoodPlanks })
	Build.texture(top, "planks", 3, 1.3, { Enum.NormalId.Top }, WOOD)
	for k = -3, 3 do
		trim(model, { Name = "StallRondel", shape = "Cylinder", Size = Vector3.new(0.08, 0.7, 0.7), CFrame = CFrame.new(c + Vector3.new(k * 1.3, 2, -3.22)) * CFrame.Angles(0, math.pi / 2, 0), Color = if k % 2 == 0 then gold else colour, Material = Enum.Material.Metal })
	end
	-- the awning, its scalloped valance, and festoon bulbs along it
	awning(model, CFrame.new(c + Vector3.new(0, 8.6, -1.2)), w + 1, 7, colour, WHITE)
	local n = 10
	for i = 0, n - 1 do
		local x = -w / 2 + (i + 0.5) * w / n
		trim(model, { Name = "StallValance", shape = "Wedge", Size = Vector3.new(0.06, 0.55, w / n), CFrame = CFrame.new(c + Vector3.new(x, 7.55, -4.42)) * CFrame.Angles(math.pi, math.pi / 2, 0), Color = if i % 2 == 0 then colour else WHITE, Material = Enum.Material.Fabric })
	end
	for i = 0, 6 do
		bulb(model, c + Vector3.new(-w / 2 + 0.7 + i * (w - 1.4) / 6, 7.65, -4.45), if i % 2 == 0 then WHITE else YELLOW)
	end
	-- the name board across the front posts, with a crest and a bulb border
	local sign = solid(model, { Name = "StallSign", Size = Vector3.new(w - 0.5, 1.6, 0.3), CFrame = CFrame.new(c + Vector3.new(0, 9.9, -3.3)), Color = NAVY })
	Build.label(sign, Enum.NormalId.Front, title, YELLOW)
	trim(model, { Name = "StallCrest", shape = "Cylinder", Size = Vector3.new(0.3, 2.4, 2.4), CFrame = CFrame.new(c + Vector3.new(0, 10.8, -3.3)) * CFrame.Angles(0, math.pi / 2, 0), Color = NAVY })
	trim(model, { Name = "StallCrestRim", shape = "Cylinder", Size = Vector3.new(0.28, 2.7, 2.7), CFrame = CFrame.new(c + Vector3.new(0, 10.8, -3.28)) * CFrame.Angles(0, math.pi / 2, 0), Color = gold, Material = Enum.Material.Metal })
	trim(model, { Name = "StallSignRim", Size = Vector3.new(w - 0.3, 0.15, 0.34), CFrame = CFrame.new(c + Vector3.new(0, 10.75, -3.3)), Color = gold, Material = Enum.Material.Metal })
	trim(model, { Name = "StallSignRim", Size = Vector3.new(w - 0.3, 0.15, 0.34), CFrame = CFrame.new(c + Vector3.new(0, 9.05, -3.3)), Color = gold, Material = Enum.Material.Metal })
	for i = 0, 8 do
		bulb(model, c + Vector3.new(-w / 2 + 1 + i * (w - 2) / 8, 10.95, -3.5), if i % 2 == 0 then WHITE else YELLOW)
	end
	-- a chalk price board propped on the counter's end
	local board = solid(model, { Name = "StallPrice", Size = Vector3.new(1.6, 1.2, 0.1), CFrame = CFrame.new(c + Vector3.new(w / 2 - 1.2, 3.95, -3.1)) * CFrame.Angles(math.rad(-12), 0, 0), Color = Color3.fromRGB(35, 38, 38), Material = Enum.Material.Slate })
	Build.label(board, Enum.NormalId.Front, if game == "doughnuts" then "5 for £2" else "3 goes £2", Color3.fromRGB(245, 245, 235), nil, "chalk")
	if game == "ducks" then
		-- a round pool of water with yellow ducks going round
		trim(model, { Name = "DuckPool", shape = "Cylinder", Size = Vector3.new(1.4, 5, 5), CFrame = CFrame.new(c + Vector3.new(0, 3.2, 0.4)) * UPRIGHT, Color = BLUE })
		trim(model, { Name = "DuckWater", shape = "Cylinder", Size = Vector3.new(0.1, 4.4, 4.4), CFrame = CFrame.new(c + Vector3.new(0, 3.95, 0.4)) * UPRIGHT, Color = Color3.fromRGB(110, 190, 230), Material = Enum.Material.Glass, Transparency = 0.2 })
		local spin = Instance.new("Folder")
		spin.Name = "Spinner"
		spin:SetAttribute("Centre", c + Vector3.new(0, 0, 0.4))
		spin:SetAttribute("Speed", 0.5)
		CollectionService:AddTag(spin, "Spinner")
		spin.Parent = model
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			local p = c + Vector3.new(math.cos(a) * 1.7, 4.25, 0.4 + math.sin(a) * 1.7)
			trim(spin, { Name = "Duck", shape = "Ball", Size = Vector3.new(0.7, 0.5, 0.8), CFrame = CFrame.new(p), Color = YELLOW })
			trim(spin, { Name = "Duck", shape = "Ball", Size = Vector3.new(0.4, 0.4, 0.4), CFrame = CFrame.new(p + Vector3.new(0, 0.35, -0.25)), Color = YELLOW })
		end
	elseif game == "coconuts" then
		for k = -2, 2 do
			local p = c + Vector3.new(k * 1.8, 0, 1.6)
			trim(model, { Name = "ShyPost", Size = Vector3.new(0.25, 4.2, 0.25), CFrame = CFrame.new(p + Vector3.new(0, 2.1, 0)), Color = RED })
			trim(model, { Name = "ShyCup", Size = Vector3.new(0.6, 0.2, 0.6), CFrame = CFrame.new(p + Vector3.new(0, 4.3, 0)), Color = RED })
			trim(model, { Name = "Coconut", shape = "Ball", Size = Vector3.new(0.75, 0.75, 0.75), CFrame = CFrame.new(p + Vector3.new(0, 4.75, 0)), Color = Color3.fromRGB(110, 75, 45) })
		end
		-- prizes hanging up: soft toys
		for k = -3, 3 do
			trim(model, { Name = "Prize", shape = "Ball", Size = Vector3.new(0.9, 1.1, 0.7), CFrame = CFrame.new(c + Vector3.new(k * 1.3, 7, 2.6)), Color = ({ RED, BLUE, YELLOW, WHITE, Color3.fromRGB(240, 130, 200) })[(k + 3) % 5 + 1], Material = Enum.Material.Fabric })
		end
	else
		-- doughnuts: a fryer, a glass case and a heap of sugared rings
		trim(model, { Name = "DoughnutBench", Size = Vector3.new(4.4, 3.1, 1.8), CFrame = CFrame.new(c + Vector3.new(-1.5, 1.55, 0.6)), Color = Color3.fromRGB(200, 200, 205), Material = Enum.Material.DiamondPlate })
		trim(model, { Name = "DoughnutFryer", Size = Vector3.new(4, 0.8, 1.6), CFrame = CFrame.new(c + Vector3.new(-1.5, 3.5, 0.6)), Color = Color3.fromRGB(190, 190, 200), Material = Enum.Material.Metal })
		trim(model, { Name = "DoughnutCase", Size = Vector3.new(3, 1.4, 0.9), CFrame = CFrame.new(c + Vector3.new(2.6, 3.8, -2.6)), Color = Color3.fromRGB(210, 230, 240), Material = Enum.Material.Glass, Transparency = 0.4 })
		for k = 0, 5 do
			trim(model, { Name = "Doughnut", shape = "Cylinder", Size = Vector3.new(0.3, 0.6, 0.6), CFrame = CFrame.new(c + Vector3.new(1.6 + (k % 3) * 0.8, 3.3 + (k // 3) * 0.35, -2.6)) * UPRIGHT, Color = Color3.fromRGB(220, 170, 100) })
		end
	end
end

local function funfairArch(parent: Instance, c: Vector3)
	for _, dx in { -6, 6 } do
		solid(parent, { Name = "ArchPost", Size = Vector3.new(0.8, 12, 0.8), CFrame = CFrame.new(c + Vector3.new(dx, 6, 0)), Color = RED, Material = Enum.Material.Metal })
		trim(parent, { Name = "ArchKnob", shape = "Ball", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(c + Vector3.new(dx, 12.6, 0)), Color = GOLD, Material = Enum.Material.Metal })
	end
	local board = solid(parent, { Name = "ArchSign", Size = Vector3.new(12.8, 2.6, 0.4), CFrame = CFrame.new(c + Vector3.new(0, 10.6, 0)), Color = NAVY })
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		Build.label(board, face, "FUNFAIR", YELLOW)
	end
	for i = 0, 9 do
		bulb(parent, c + Vector3.new(-5.85 + i * 1.3, 9.1, -0.3), if i % 2 == 0 then RED else WHITE)
	end
end

-- The cliff walk: a boardwalk out over the water, then a timber stair
-- climbing the cliff face to a viewpoint on the top.
local function cliffWalk(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "CliffWalk"
	folder.Parent = parent
	local bx0, bx1 = -462, -456 -- the boardwalk
	local function deck(x0: number, x1: number, z0: number, z1: number, y: number)
		local d = solid(folder, { Name = "Boardwalk", Size = Vector3.new(x1 - x0, 0.5, z1 - z0), CFrame = CFrame.new((x0 + x1) / 2, y - 0.25, (z0 + z1) / 2), Color = WOOD, Material = Enum.Material.WoodPlanks })
		Build.texture(d, "planks", 4, 4, { Enum.NormalId.Top }, WOOD)
		return d
	end
	local function post(x: number, z: number, top: number)
		local h = top - -14
		trim(folder, { Name = "Pile", shape = "Cylinder", Size = Vector3.new(h, 0.9, 0.9), CFrame = CFrame.new(x, -14 + h / 2 - 0.5, z) * UPRIGHT, Color = DARKWOOD, Material = Enum.Material.Wood })
	end
	-- out along the boardwalk
	deck(bx0, bx1, 66, 148, 0)
	for z = 70, 146, 8 do
		post(bx0 + 0.4, z, 0)
		post(bx1 - 0.4, z, 0)
	end
	railing(folder, Vector3.new(bx0 + 0.2, 0, 67.5), Vector3.new(bx0 + 0.2, 0, 148))
	railing(folder, Vector3.new(bx1 - 0.2, 0, 67.5), Vector3.new(bx1 - 0.2, 0, 148))
	guard(folder, bx0 - 1, 66, bx0, 148, -6, 12)
	guard(folder, bx1, 66, bx1 + 1, 148, -6, 12)
	local sign = solid(folder, { Name = "WalkSign", Size = Vector3.new(6, 1.4, 0.3), CFrame = CFrame.new((bx0 + bx1) / 2, 6.4, 67.6), Color = Color3.fromRGB(30, 80, 50) })
	Build.label(sign, Enum.NormalId.Front, "CLIFF WALK", WHITE)
	for _, x in { bx0 + 0.2, bx1 - 0.2 } do
		solid(folder, { Name = "WalkSignPost", Size = Vector3.new(0.3, 7.2, 0.3), CFrame = CFrame.new(x, 3.6, 67.6), Color = DARKWOOD })
	end
	-- the stair: four ramps (about 10 degrees) switching back between two
	-- landings, from the water up to the cliff top (y 39)
	local west0, west1 = -466, -452 -- landings at the west end
	local east0, east1 = -408, -396 -- landings at the east end
	local south, north = { 148, 153 }, { 153.4, 158.4 }
	local levels = { 0, 9.75, 19.5, 29.25, 39 }
	local function landing(x0: number, x1: number, y: number)
		deck(x0, x1, 148, 158.4, y)
		for _, x in { x0 + 0.5, x1 - 0.5 } do
			for _, z in { 148.5, 157.9 } do
				post(x, z, y)
			end
		end
	end
	local function ramp(lane: { number }, y0: number, y1: number, fromWest: boolean)
		local xa, xb = west1, east0
		local ya, yb = if fromWest then y0 else y1, if fromWest then y1 else y0
		local a = Vector3.new(xa, ya, (lane[1] + lane[2]) / 2)
		local b = Vector3.new(xb, yb, (lane[1] + lane[2]) / 2)
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b)
		local r = solid(folder, { Name = "Ramp", Size = Vector3.new(lane[2] - lane[1], 0.5, len), CFrame = cf * CFrame.new(0, -0.25, 0), Color = WOOD, Material = Enum.Material.WoodPlanks })
		Build.texture(r, "planks", 4, 4, { Enum.NormalId.Top }, WOOD)
		-- handrails on both sides (the top rail is solid)
		for _, dz in { lane[1] + 0.15, lane[2] - 0.15 } do
			local ra, rb = Vector3.new(xa, ya + 3, dz), Vector3.new(xb, yb + 3, dz)
			solid(folder, { Name = "Handrail", Size = Vector3.new(0.3, 0.3, (rb - ra).Magnitude), CFrame = CFrame.lookAt((ra + rb) / 2, rb), Color = DARKWOOD, Material = Enum.Material.Wood })
			for k = 0, 8 do
				local p = a:Lerp(b, k / 8)
				trim(folder, { Name = "Baluster", Size = Vector3.new(0.25, 3, 0.25), CFrame = CFrame.new(p.X, p.Y + 1.5, dz), Color = DARKWOOD })
			end
		end
		-- trestle legs under the middle of the ramp
		for k = 1, 3 do
			local p = a:Lerp(b, k / 4)
			post(p.X, lane[1] + 0.4, p.Y)
			post(p.X, lane[2] - 0.4, p.Y)
		end
	end
	landing(west0, west1, levels[1])
	for i = 1, 4 do
		local lane = if i % 2 == 1 then south else north
		ramp(lane, levels[i], levels[i + 1], i % 2 == 1)
		if i % 2 == 1 then
			landing(east0, east1, levels[i + 1])
		else
			landing(west0, west1, levels[i + 1])
		end
	end
	-- walls round the stair so nobody drops into the sea
	-- the south side, with the way in from the boardwalk left open
	guard(folder, west0 - 1, 147, bx0, 147.6, -6, 46)
	guard(folder, bx1, 147, east1 + 1, 147.6, -6, 46)
	guard(folder, bx0, 147, bx1, 147.6, 6, 46)
	guard(folder, west0 - 1, 147, west0, 159, -6, 46)
	guard(folder, east1, 147, east1 + 1, 159, -6, 46)
	guard(folder, west1, 158.6, east1 + 1, 159.6, -6, 46)
	guard(folder, west0 - 1, 158.6, west1, 159.6, -6, 38.6)
	-- the bridge from the top landing onto the cliff
	deck(west0, west1, 158.4, 166, 39)
	railing(folder, Vector3.new(west0 + 0.2, 39, 158.4), Vector3.new(west0 + 0.2, 39, 166))
	railing(folder, Vector3.new(west1 - 0.2, 39, 158.4), Vector3.new(west1 - 0.2, 39, 166))
	-- the viewpoint at the top: benches looking back over the town, a
	-- telescope and a sign
	local top = 39
	for _, x in { -430, -420 } do
		bench(folder, CFrame.new(x, top, 168) * CFrame.Angles(0, math.pi, 0))
	end
	trim(folder, { Name = "ScopeStand", shape = "Cylinder", Size = Vector3.new(3.4, 0.4, 0.4), CFrame = CFrame.new(-412, top + 1.7, 167) * UPRIGHT, Color = TEAL, Material = Enum.Material.Metal })
	trim(folder, { Name = "ScopeHead", Size = Vector3.new(1.3, 0.7, 1), CFrame = CFrame.new(-412, top + 3.7, 167) * CFrame.Angles(math.rad(-8), 0, 0), Color = GOLD, Material = Enum.Material.Metal })
	local board = solid(folder, { Name = "ViewSign", Size = Vector3.new(5, 3, 0.3), CFrame = CFrame.new(-440, top + 3.2, 167), Color = Color3.fromRGB(30, 80, 50) })
	Build.label(board, Enum.NormalId.Front, "CLIFF TOP\nVIEWPOINT", WHITE)
	for _, dx in { -2.2, 2.2 } do
		trim(folder, { Name = "ViewSignPost", Size = Vector3.new(0.3, 3.2, 0.3), CFrame = CFrame.new(-440 + dx, top + 1.6, 167), Color = DARKWOOD })
	end
	-- walls round the cliff top (a long drop to the sea)
	guard(folder, -480, 161.5, west0, 162.5, 20, 70)
	guard(folder, west1, 161.5, -288, 162.5, 20, 70)
	guard(folder, -481, 162, -480, 238, 20, 70)
	guard(folder, -289, 162, -288, 238, 20, 70)
	guard(folder, -480, 237.5, -288, 238.5, 20, 70)
end

-- East: the harbour, shops and golf -----------------------------------------

local function fishingBoat(parent: Instance, at: CFrame, hull: Color3, number: string)
	local model = Instance.new("Model")
	model.Name = "FishingBoat"
	local L = 26 -- about 9 m
	local base = trim(model, { Name = "Hull", Size = Vector3.new(7, 3.4, L), CFrame = at * CFrame.new(0, 0.3, 0), Color = hull })
	trim(model, { Name = "HullBow", shape = "Wedge", Size = Vector3.new(7, 3.4, 5), CFrame = at * CFrame.new(0, 0.3, -L / 2 - 2.5) * CFrame.Angles(0, math.pi, 0), Color = hull })
	trim(model, { Name = "Waterline", Size = Vector3.new(7.05, 0.5, L), CFrame = at * CFrame.new(0, -1.2, 0), Color = Color3.fromRGB(150, 40, 40) })
	trim(model, { Name = "Gunwale", Size = Vector3.new(7.2, 0.3, L), CFrame = at * CFrame.new(0, 2.05, 0), Color = WHITE })
	trim(model, { Name = "Deck", Size = Vector3.new(6.4, 0.2, L - 1), CFrame = at * CFrame.new(0, 1.8, 0), Color = WOOD, Material = Enum.Material.WoodPlanks })
	local cabin = trim(model, { Name = "Wheelhouse", Size = Vector3.new(5, 5.6, 6), CFrame = at * CFrame.new(0, 4.7, -3), Color = WHITE })
	Build.texture(cabin, "planks", 3, 2, nil, WHITE)
	trim(model, { Name = "WheelhouseRoof", Size = Vector3.new(5.6, 0.4, 6.6), CFrame = at * CFrame.new(0, 7.7, -3), Color = hull })
	for _, dz in { -5.2, -0.8 } do
		trim(model, { Name = "BoatWindow", Size = Vector3.new(5.05, 1.4, 1.2), CFrame = at * CFrame.new(0, 6, dz + (if dz < -3 then 0.6 else -0.6)), Color = Color3.fromRGB(60, 80, 100), Material = Enum.Material.Glass })
	end
	trim(model, { Name = "Mast", Size = Vector3.new(0.4, 13, 0.4), CFrame = at * CFrame.new(0, 8.3, 3), Color = WHITE })
	trim(model, { Name = "Boom", Size = Vector3.new(0.3, 0.3, 9), CFrame = at * CFrame.new(0, 6, 7) * CFrame.Angles(math.rad(-25), 0, 0), Color = WHITE })
	trim(model, { Name = "Nets", Size = Vector3.new(3, 1.2, 3), CFrame = at * CFrame.new(0, 2.5, 8), Color = Color3.fromRGB(60, 120, 90), Material = Enum.Material.Fabric })
	for _, dx in { -1.4, 1.4 } do
		trim(model, { Name = "FishBox", Size = Vector3.new(1.6, 0.9, 1.2), CFrame = at * CFrame.new(dx, 2.3, 4), Color = Color3.fromRGB(240, 130, 40) })
	end
	local plate = trim(model, { Name = "BoatNumber", Size = Vector3.new(0.1, 1.4, 4), CFrame = at * CFrame.new(3.55, 0.9, -7), Color = hull })
	Build.label(plate, Enum.NormalId.Right, number, WHITE)
	trim(model, { Name = "Flag", Size = Vector3.new(0.1, 1, 1.6), CFrame = at * CFrame.new(0, 14.2, 3.9), Color = BLUE })
	model.PrimaryPart = base
	CollectionService:AddTag(model, "Bob")
	model:SetAttribute("BobAmount", 0.35)
	model.Parent = parent
end

local function lobsterPots(parent: Instance, at: Vector3, n: number)
	for k = 0, n - 1 do
		local row, col = k // 3, k % 3
		local p = at + Vector3.new(col * 2.3, 0.9 + row * 1.8, row * 0.4)
		local pot = trim(parent, { Name = "LobsterPot", Size = Vector3.new(2.1, 1.7, 2.8), CFrame = CFrame.new(p), Transparency = 1 })
		Build.texture(pot, "railing", 1.5, 1.7, Build.ALL_FACES, Color3.fromRGB(40, 60, 50))
		trim(parent, { Name = "PotBase", Size = Vector3.new(2.1, 0.2, 2.8), CFrame = CFrame.new(p - Vector3.new(0, 0.75, 0)), Color = DARKWOOD })
		trim(parent, { Name = "PotFloat", shape = "Ball", Size = Vector3.new(0.6, 0.6, 0.6), CFrame = CFrame.new(p + Vector3.new(0.7, 1.1, 1)), Color = Color3.fromRGB(255, 120, 30) })
	end
end

local function fishStall(parent: Instance, c: Vector3)
	-- The fishmonger's stall on the quay (faces -Z, towards the quay's
	-- middle): a tiled counter with a stainless rim, the catch laid on
	-- crushed ice behind a glass guard with price tags, lemons and parsley,
	-- hanging scales, a chalk board of today's prices, a striped canopy on
	-- a proper frame with a lamp, and stacked slatted fish boxes beside it.
	local model = Instance.new("Model")
	model.Name = "FishStall"
	model.Parent = parent
	local steel = Color3.fromRGB(200, 205, 210)
	local tile = Color3.fromRGB(235, 240, 242)
	local counter = solid(model, { Name = "FishCounter", Size = Vector3.new(10, 3, 3), CFrame = CFrame.new(c + Vector3.new(0, 1.5, 0)), Color = tile, Material = Enum.Material.Marble })
	Build.texture(counter, "paving", 1, 1, { Enum.NormalId.Front, Enum.NormalId.Left, Enum.NormalId.Right }, Color3.fromRGB(255, 255, 255))
	trim(model, { Name = "FishKick", Size = Vector3.new(10.05, 0.4, 3.05), CFrame = CFrame.new(c + Vector3.new(0, 0.2, 0)), Color = NAVY })
	for _, z in { -1.5, 1.5 } do
		trim(model, { Name = "FishRim", Size = Vector3.new(10.2, 0.25, 0.15), CFrame = CFrame.new(c + Vector3.new(0, 3.1, z)), Color = steel, Material = Enum.Material.Metal })
	end
	trim(model, { Name = "FishIce", Size = Vector3.new(9.4, 0.4, 2.6), CFrame = CFrame.new(c + Vector3.new(0, 3.1, 0)) * CFrame.Angles(math.rad(-12), 0, 0), Color = Color3.fromRGB(230, 240, 245), Material = Enum.Material.Ice })
	local fishColours = { Color3.fromRGB(180, 190, 200), Color3.fromRGB(150, 160, 170), Color3.fromRGB(220, 120, 90), Color3.fromRGB(120, 130, 150) }
	local names = { "COD", "HADDOCK", "SALMON", "PLAICE" }
	for k = 0, 11 do
		local p = c + Vector3.new(-4.2 + (k % 6) * 1.65, 3.45, -0.6 + (k // 6) * 1.1)
		trim(model, { Name = "Fish", shape = "Ball", Size = Vector3.new(1.4, 0.35, 0.5), CFrame = CFrame.new(p) * CFrame.Angles(0, 0.3, 0), Color = fishColours[(k % #fishColours) + 1], Material = Enum.Material.Foil })
		trim(model, { Name = "FishTail", shape = "Wedge", Size = Vector3.new(0.05, 0.35, 0.3), CFrame = CFrame.new(p) * CFrame.Angles(0, 0.3, 0) * CFrame.new(0.8, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = fishColours[(k % #fishColours) + 1], Material = Enum.Material.Foil })
	end
	-- lemons and parsley between the rows
	for k = 0, 4 do
		local p = c + Vector3.new(-3.4 + k * 1.65, 3.5, -0.05)
		trim(model, { Name = "Lemon", shape = "Ball", Size = Vector3.new(0.4, 0.3, 0.3), CFrame = CFrame.new(p), Color = Color3.fromRGB(250, 220, 60) })
		trim(model, { Name = "Parsley", shape = "Ball", Size = Vector3.new(0.4, 0.25, 0.4), CFrame = CFrame.new(p + Vector3.new(0.35, 0, 0.1)), Color = Color3.fromRGB(70, 140, 60), Material = Enum.Material.Grass })
	end
	-- price tags on spikes along the front
	for k = 0, 3 do
		local p = c + Vector3.new(-3.75 + k * 2.5, 3.75, -1.35)
		trim(model, { Name = "PriceSpike", Size = Vector3.new(0.05, 0.5, 0.05), CFrame = CFrame.new(p - Vector3.new(0, 0.25, 0)), Color = steel, Material = Enum.Material.Metal })
		local tag = trim(model, { Name = "PriceTag", Size = Vector3.new(1.1, 0.55, 0.04), CFrame = CFrame.new(p + Vector3.new(0, 0.25, 0)) * CFrame.Angles(math.rad(-10), 0, 0), Color = WHITE })
		Build.label(tag, Enum.NormalId.Front, names[k + 1], Color3.fromRGB(30, 40, 80), nil, "civic")
	end
	-- the glass guard on steel brackets
	trim(model, { Name = "FishGuard", Size = Vector3.new(9.6, 1.6, 0.08), CFrame = CFrame.new(c + Vector3.new(0, 4.3, 0.9)) * CFrame.Angles(math.rad(25), 0, 0), Color = Color3.fromRGB(210, 230, 240), Material = Enum.Material.Glass, Transparency = 0.6, Reflectance = 0.1 })
	for _, dx in { -4.7, 0, 4.7 } do
		trim(model, { Name = "GuardBracket", Size = Vector3.new(0.08, 1.4, 0.08), CFrame = CFrame.new(c + Vector3.new(dx, 3.95, 1.1)), Color = steel, Material = Enum.Material.Metal })
	end
	-- the canopy frame: four posts and rails, the striped canopy, a lamp
	for _, dx in { -5, 5 } do
		for _, dz in { -2.45, 1.4 } do
			-- the front pair stand by the walkway, so walkers pass through them as before
			(if dz < 0 then trim else solid)(model, { Name = "FishPost", Size = Vector3.new(0.3, 8.1, 0.3), CFrame = CFrame.new(c + Vector3.new(dx, 4.05, dz)), Color = WHITE, Material = Enum.Material.Metal })
		end
		trim(model, { Name = "FishRail", Size = Vector3.new(0.2, 0.2, 3.85), CFrame = CFrame.new(c + Vector3.new(dx, 8, -0.53)), Color = WHITE, Material = Enum.Material.Metal })
	end
	awning(model, CFrame.new(c + Vector3.new(0, 8.2, 0)), 11, 5, BLUE, WHITE)
	local lamp = trim(model, { Name = "FishLamp", shape = "Cylinder", Size = Vector3.new(0.5, 0.9, 0.9), CFrame = CFrame.new(c + Vector3.new(0, 7.2, -0.6)) * UPRIGHT, Color = Color3.fromRGB(255, 240, 210), Material = Enum.Material.Neon })
	trim(model, { Name = "FishLampFlex", Size = Vector3.new(0.05, 0.75, 0.05), CFrame = CFrame.new(c + Vector3.new(0, 7.85, -0.6)), Color = Color3.fromRGB(40, 40, 40) })
	local _ = lamp
	-- hanging scales from the rail
	trim(model, { Name = "ScaleChain", Size = Vector3.new(0.05, 1.2, 0.05), CFrame = CFrame.new(c + Vector3.new(4, 7.4, 1.4)), Color = steel, Material = Enum.Material.Metal })
	trim(model, { Name = "ScaleDial", shape = "Cylinder", Size = Vector3.new(0.3, 1, 1), CFrame = CFrame.new(c + Vector3.new(4, 6.4, 1.4)) * CFrame.Angles(0, math.pi / 2, 0), Color = WHITE, Material = Enum.Material.Metal })
	trim(model, { Name = "ScalePan", shape = "Cylinder", Size = Vector3.new(0.1, 1.4, 1.4), CFrame = CFrame.new(c + Vector3.new(4, 5.6, 1.4)) * UPRIGHT, Color = steel, Material = Enum.Material.Metal })
	-- the name board on the front posts
	local sign = solid(model, { Name = "FishSign", Size = Vector3.new(10.3, 1.6, 0.3), CFrame = CFrame.new(c + Vector3.new(0, 9.6, -2.45)), Color = NAVY })
	Build.label(sign, Enum.NormalId.Front, "FRESH FISH", WHITE)
	for _, dx in { -5, 5 } do
		trim(model, { Name = "FishSignPost", Size = Vector3.new(0.3, 2.3, 0.3), CFrame = CFrame.new(c + Vector3.new(dx, 9.25, -2.45)), Color = WHITE, Material = Enum.Material.Metal })
	end
	-- today's prices on a chalk board propped at the counter's end
	local board = trim(model, { Name = "FishPrices", Size = Vector3.new(2.2, 3, 0.12), CFrame = CFrame.new(c + Vector3.new(5.5, 1.6, -1.7)) * CFrame.Angles(math.rad(-10), 0, 0), Color = Color3.fromRGB(35, 38, 38), Material = Enum.Material.Slate })
	Build.label(board, Enum.NormalId.Front, "TODAY\nCod £9\nHaddock £8\nCrab £4", Color3.fromRGB(245, 245, 235), nil, "chalk")
	-- stacked fish boxes, slatted, the top one full of ice
	for k = 0, 3 do
		local at = c + Vector3.new(-6.5 - (k % 2) * 0.2, 0.5 + (k // 2) * 1, -1 + (k % 2) * 2)
		trim(model, { Name = "FishCrate", Size = Vector3.new(2.4, 1, 1.6), CFrame = CFrame.new(at), Color = Color3.fromRGB(80, 140, 200) })
		for _, y in { -0.25, 0.25 } do
			trim(model, { Name = "CrateSlot", Size = Vector3.new(1.8, 0.12, 0.04), CFrame = CFrame.new(at + Vector3.new(0, y, -0.81)), Color = Color3.fromRGB(40, 80, 130) })
		end
		if k >= 2 then
			trim(model, { Name = "CrateIce", Size = Vector3.new(2.2, 0.15, 1.4), CFrame = CFrame.new(at + Vector3.new(0, 0.5, 0)), Color = Color3.fromRGB(230, 240, 245), Material = Enum.Material.Ice })
		end
	end
end

local function lifeboatStation(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "LifeboatStation"
	folder.Parent = parent
	local x0, x1, z0, z1, h = 428, 462, 30, 62, 20
	local cx = (x0 + x1) / 2
	local wallColour = Color3.fromRGB(235, 230, 220)
	for _, x in { x0, x1 } do
		local w = solid(folder, { Name = "StationWall", Size = Vector3.new(0.8, h, z1 - z0), CFrame = CFrame.new(x, h / 2, (z0 + z1) / 2), Color = wallColour })
		Build.texture(w, "stone", 6, 6, nil, Color3.fromRGB(245, 240, 230))
		Build.grime(w, nil, 0.35)
	end
	solid(folder, { Name = "StationWall", Size = Vector3.new(x1 - x0, h, 0.8), CFrame = CFrame.new(cx, h / 2, z0), Color = wallColour })
	-- the big doors on the sea side, open
	solid(folder, { Name = "StationFront", Size = Vector3.new(x1 - x0, h - 14, 0.8), CFrame = CFrame.new(cx, 14 + (h - 14) / 2, z1), Color = wallColour })
	for _, x in { x0 + 4, x1 - 4 } do
		solid(folder, { Name = "StationFront", Size = Vector3.new(8, 14, 0.8), CFrame = CFrame.new(x, 7, z1), Color = wallColour })
	end
	for _, side in { -1, 1 } do
		trim(folder, { Name = "StationDoor", Size = Vector3.new(0.4, 14, 9), CFrame = CFrame.new(cx + side * 9, 7, z1 + 4.5), Color = BLUE })
	end
	-- a pitched roof
	for side = -1, 1, 2 do
		trim(folder, {
			Name = "StationRoof",
			shape = "Wedge",
			Size = Vector3.new(z1 - z0 + 2, 6, (x1 - x0) / 2 + 1),
			CFrame = CFrame.new(cx + side * ((x1 - x0) / 4 + 0.5), h + 3, (z0 + z1) / 2) * CFrame.Angles(0, if side > 0 then -math.pi / 2 else math.pi / 2, 0),
			Color = Color3.fromRGB(70, 75, 90),
			Material = Enum.Material.Slate,
		})
	end
	local sign = solid(folder, { Name = "StationSign", Size = Vector3.new(18, 2.2, 0.3), CFrame = CFrame.new(cx, 16.5, z1 + 0.6), Color = BLUE })
	Build.label(sign, Enum.NormalId.Back, "LIFEBOAT STATION", WHITE)
	-- the slipway: from the doors down into the sea
	local s0, s1 = 62, 124
	local a, b = Vector3.new(cx, 0, s0), Vector3.new(cx, -7, s1)
	local slip = solid(folder, { Name = "Slipway", Size = Vector3.new(10, 0.8, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -0.4, 0), Color = Color3.fromRGB(150, 140, 120), Material = Enum.Material.Concrete })
	Build.texture(slip, "planks", 4, 2, { Enum.NormalId.Top }, Color3.fromRGB(170, 150, 120))
	for z = 72, 120, 8 do
		local top = a.Y + (b.Y - a.Y) * ((z - s0) / (s1 - s0)) - 0.8
		trim(folder, { Name = "SlipLeg", Size = Vector3.new(9, top + 16, 1), CFrame = CFrame.new(cx, (top - 16) / 2, z), Color = DARKWOOD })
	end
	-- the lifeboat (launched now and then by client/Life)
	local boat = Instance.new("Model")
	boat.Name = "Lifeboat"
	local at = CFrame.new(cx, 2.2, 46)
	local hull = trim(boat, { Name = "LifeboatHull", Size = Vector3.new(6, 3.6, 18), CFrame = at, Color = BLUE })
	trim(boat, { Name = "LifeboatBow", shape = "Wedge", Size = Vector3.new(6, 3.6, 4), CFrame = at * CFrame.new(0, 0, 11) , Color = BLUE })
	trim(boat, { Name = "LifeboatBand", Size = Vector3.new(6.05, 1, 18), CFrame = at * CFrame.new(0, 1.2, 0), Color = Color3.fromRGB(255, 120, 30) })
	trim(boat, { Name = "LifeboatCabin", Size = Vector3.new(4.6, 3.4, 7), CFrame = at * CFrame.new(0, 3.5, -1), Color = Color3.fromRGB(255, 120, 30) })
	trim(boat, { Name = "LifeboatGlass", Size = Vector3.new(4.65, 1.2, 1), CFrame = at * CFrame.new(0, 4.2, 2.3), Color = Color3.fromRGB(60, 80, 100), Material = Enum.Material.Glass })
	trim(boat, { Name = "LifeboatMast", Size = Vector3.new(0.3, 4, 0.3), CFrame = at * CFrame.new(0, 7, -2), Color = WHITE })
	local beacon = trim(boat, { Name = "LifeboatBeacon", shape = "Ball", Size = Vector3.new(0.6, 0.6, 0.6), CFrame = at * CFrame.new(0, 9.1, -2), Color = Color3.fromRGB(80, 160, 255), Material = Enum.Material.Neon })
	beacon:SetAttribute("Flash", true)
	boat.PrimaryPart = hull
	boat:SetAttribute("Home", at)
	boat:SetAttribute("SlipTop", Vector3.new(cx, 2.2, 64))
	boat:SetAttribute("SlipEnd", Vector3.new(cx, -1.4, 124))
	CollectionService:AddTag(boat, "Lifeboat")
	boat.Parent = folder
end

local function rockShop(parent: Instance, c: Vector3)
	-- A two-storey seaside sweet shop selling sticks of rock (faces +X):
	-- painted render over a stone plinth, a proper timber shopfront with
	-- two display windows either side of a recessed open door, a lit fascia
	-- under a cornice, sash windows above, a parapet and a chimney. Inside:
	-- a counter with a till and scales, and shelves of sweet jars.
	local model = Instance.new("Model")
	model.Name = "RockShop"
	model.Parent = parent
	local w, d, h = 12, 16, 15
	local pink = Color3.fromRGB(240, 165, 195)
	local cream = Color3.fromRGB(245, 238, 220)
	local plum = Color3.fromRGB(150, 40, 90)
	local fx = w / 2 -- the front face
	local function at(dx: number, y: number, dz: number): CFrame
		return CFrame.new(c + Vector3.new(dx, y, dz))
	end
	local function rendered(name: string, size: Vector3, cf: CFrame)
		local p = solid(model, { Name = name, Size = size, CFrame = cf, Color = pink, Material = Enum.Material.Plaster })
		Build.texture(p, "render", 8, 8, nil, pink)
		Build.grime(p, nil, 0.22)
		return p
	end
	-- back and side walls, on a stone plinth
	rendered("ShopBack", Vector3.new(0.6, h, d), at(-w / 2 + 0.3, h / 2, 0))
	for _, s in { -1, 1 } do
		rendered("ShopSide", Vector3.new(w - 0.6, h, 0.6), at(0.3, h / 2, s * (d / 2 - 0.3)))
	end
	for _, s in { -1, 1 } do
		trim(model, { Name = "ShopPlinth", Size = Vector3.new(w + 0.1, 0.9, 0.1), CFrame = at(0, 0.45, s * (d / 2 + 0.02)), Color = STONE, Material = Enum.Material.Limestone })
	end
	-- the upper front wall (above the fascia) with two sash windows
	local fasciaY0, fasciaY1 = 8, 9.8
	rendered("ShopFront", Vector3.new(0.6, h - fasciaY1, d - 1.2), at(fx - 0.3, (h + fasciaY1) / 2, 0))
	for _, dz in { -3.8, 3.8 } do
		local wy = 12.2
		trim(model, { Name = "ShopUpperWindow", Size = Vector3.new(0.1, 2.8, 2.2), CFrame = at(fx + 0.02, wy, dz), Color = Color3.fromRGB(70, 90, 110), Material = Enum.Material.Glass, Reflectance = 0.2 })
		trim(model, { Name = "ShopSash", Size = Vector3.new(0.14, 0.14, 2.2), CFrame = at(fx + 0.06, wy, dz), Color = cream, Material = Enum.Material.Wood })
		trim(model, { Name = "ShopSash", Size = Vector3.new(0.14, 2.8, 0.1), CFrame = at(fx + 0.06, wy, dz), Color = cream, Material = Enum.Material.Wood })
		trim(model, { Name = "ShopWindowSurround", Size = Vector3.new(0.12, 3.2, 2.6), CFrame = at(fx + 0.01, wy, dz), Color = cream, Material = Enum.Material.Wood })
		trim(model, { Name = "ShopSill", Size = Vector3.new(0.4, 0.2, 2.8), CFrame = at(fx + 0.15, wy - 1.7, dz), Color = cream, Material = Enum.Material.Limestone })
	end
	-- parapet, coping and a chimney stack
	solid(model, { Name = "ShopRoof", Size = Vector3.new(w, 0.4, d), CFrame = at(0, h - 0.6, 0), Color = Color3.fromRGB(80, 80, 85), Material = Enum.Material.Slate })
	trim(model, { Name = "ShopCoping", Size = Vector3.new(0.9, 0.3, d + 0.3), CFrame = at(fx - 0.2, h + 0.15, 0), Color = cream, Material = Enum.Material.Limestone })
	trim(model, { Name = "ShopCornice", Size = Vector3.new(0.5, 0.35, d + 0.2), CFrame = at(fx + 0.1, h - 0.9, 0), Color = cream, Material = Enum.Material.Limestone })
	local chimney = solid(model, { Name = "Chimney", Size = Vector3.new(1.6, 3, 2.2), CFrame = at(-w / 2 + 1.2, h + 1.1, d / 2 - 2), Color = Color3.fromRGB(165, 90, 70), Material = Enum.Material.Brick })
	Build.texture(chimney, "brick", 4, 4, nil, Color3.fromRGB(200, 120, 95))
	for _, dz in { -0.45, 0.45 } do
		trim(model, { Name = "ChimneyPot", shape = "Cylinder", Size = Vector3.new(0.9, 0.5, 0.5), CFrame = at(-w / 2 + 1.2, h + 3, d / 2 - 2 + dz) * UPRIGHT, Color = Color3.fromRGB(180, 100, 70) })
	end
	-- the shopfront: pilasters, stallrisers, display windows, the doorway
	local door0, door1 = -1.7, 1.7
	local frontWood = plum
	for _, dz in { -d / 2 + 0.4, door0 - 0.3, door1 + 0.3, d / 2 - 0.4 } do
		solid(model, { Name = "ShopPilaster", Size = Vector3.new(0.7, fasciaY0, 0.6), CFrame = at(fx - 0.1, fasciaY0 / 2, dz), Color = cream, Material = Enum.Material.Wood })
		trim(model, { Name = "ShopConsole", Size = Vector3.new(0.9, 1.9, 0.7), CFrame = at(fx + 0.05, fasciaY0 + 0.9, dz), Color = cream, Material = Enum.Material.Wood })
	end
	local fascia = solid(model, { Name = "ShopSign", Size = Vector3.new(0.4, fasciaY1 - fasciaY0, d - 1.4), CFrame = at(fx + 0.1, (fasciaY0 + fasciaY1) / 2, 0), Color = plum, Material = Enum.Material.Wood })
	Build.label(fascia, Enum.NormalId.Right, "SEASIDE ROCK", Color3.fromRGB(255, 230, 150))
	trim(model, { Name = "ShopFasciaCap", Size = Vector3.new(0.7, 0.25, d - 0.6), CFrame = at(fx + 0.2, fasciaY1 + 0.12, 0), Color = cream, Material = Enum.Material.Wood })
	for _, span in { { -d / 2 + 0.7, door0 - 0.6 }, { door1 + 0.6, d / 2 - 0.7 } } do
		local z0, z1 = span[1], span[2]
		local mz, wz = (z0 + z1) / 2, z1 - z0
		local riser = solid(model, { Name = "ShopStallriser", Size = Vector3.new(0.6, 2, wz), CFrame = at(fx - 0.2, 1, mz), Color = frontWood, Material = Enum.Material.Wood })
		Build.texture(riser, "planks", 1.2, 2, { Enum.NormalId.Right }, frontWood)
		trim(model, { Name = "ShopCill", Size = Vector3.new(0.9, 0.2, wz), CFrame = at(fx, 2.1, mz), Color = cream, Material = Enum.Material.Wood })
		glow(solid(model, { Name = "ShopGlass", Size = Vector3.new(0.12, 5.4, wz), CFrame = at(fx - 0.2, 2.2 + 2.7, mz), Color = Color3.fromRGB(200, 225, 240), Material = Enum.Material.Glass, Transparency = 0.6, Reflectance = 0.1 }))
		-- transom bar and lights over it, and slim glazing bars
		trim(model, { Name = "ShopTransom", Size = Vector3.new(0.25, 0.2, wz), CFrame = at(fx - 0.1, 6.5, mz), Color = frontWood, Material = Enum.Material.Wood })
		trim(model, { Name = "ShopGlazingBar", Size = Vector3.new(0.2, 5.4, 0.12), CFrame = at(fx - 0.1, 4.9, mz), Color = frontWood, Material = Enum.Material.Wood })
		trim(model, { Name = "ShopHead", Size = Vector3.new(0.3, 0.4, wz), CFrame = at(fx - 0.15, 7.8, mz), Color = frontWood, Material = Enum.Material.Wood })
		-- the display: sticks of rock in jars on a stepped shelf
		trim(model, { Name = "WindowShelf", Size = Vector3.new(1.6, 0.2, wz - 0.2), CFrame = at(fx - 1.1, 2.1, mz), Color = WOOD, Material = Enum.Material.Wood })
		trim(model, { Name = "WindowShelf", Size = Vector3.new(0.9, 0.2, wz - 0.2), CFrame = at(fx - 1.7, 3.6, mz), Color = WOOD, Material = Enum.Material.Wood })
		for k = 0, 5 do
			local colour = if k % 2 == 0 then pink else WHITE
			trim(model, { Name = "Rock", shape = "Cylinder", Size = Vector3.new(2.4, 0.35, 0.35), CFrame = at(fx - 1, 3.4, z0 + 0.6 + k * (wz - 1.2) / 5) * UPRIGHT, Color = colour })
			trim(model, { Name = "SweetJar", shape = "Cylinder", Size = Vector3.new(1, 0.7, 0.7), CFrame = at(fx - 1.7, 4.2, z0 + 0.6 + k * (wz - 1.2) / 5) * UPRIGHT, Color = Color3.fromRGB(220, 235, 240), Material = Enum.Material.Glass, Transparency = 0.3 })
		end
	end
	-- the doorway: a recessed lobby, the door folded back inside it, and a
	-- step; the fanlight over it
	trim(model, { Name = "ShopDoorHead", Size = Vector3.new(0.3, 1.6, door1 - door0), CFrame = at(fx - 0.15, 7.2, 0), Color = frontWood, Material = Enum.Material.Wood })
	trim(model, { Name = "ShopFanlight", Size = Vector3.new(0.1, 1.1, door1 - door0 - 0.3), CFrame = at(fx - 0.1, 7.2, 0), Color = Color3.fromRGB(200, 225, 240), Material = Enum.Material.Glass, Transparency = 0.4 })
	local door = solid(model, { Name = "ShopDoor", Size = Vector3.new(door1 - door0 - 0.2, 6.2, 0.2), CFrame = at(fx - 1.6 - (door1 - door0) / 2, 3.1, door1 - 0.15), Color = plum, Material = Enum.Material.Wood })
	trim(model, { Name = "ShopDoorGlass", Size = Vector3.new(door1 - door0 - 0.8, 3, 0.22), CFrame = door.CFrame * CFrame.new(0, 1.2, 0), Color = Color3.fromRGB(200, 225, 240), Material = Enum.Material.Glass, Transparency = 0.4 })
	trim(model, { Name = "ShopDoorKnob", shape = "Ball", Size = Vector3.new(0.22, 0.22, 0.22), CFrame = door.CFrame * CFrame.new(-1.1, -0.2, -0.18), Color = GOLD, Material = Enum.Material.Metal })
	local step = solid(model, { Name = "ShopStep", Size = Vector3.new(1, 0.3, door1 - door0 + 0.6), CFrame = at(fx + 0.5, 0.15, 0), Color = Color3.fromRGB(110, 110, 115), Material = Enum.Material.Slate })
	local _ = step
	-- inside: floor, ceiling, light, counter, shelves of jars
	local floor = solid(model, { Name = "ShopFloor", Size = Vector3.new(w - 1, 0.1, d - 1.2), CFrame = at(0, 0.05, 0), Color = Color3.fromRGB(150, 110, 80), Material = Enum.Material.WoodPlanks })
	Build.texture(floor, "planks", 3, 3, { Enum.NormalId.Top }, Color3.fromRGB(170, 125, 90))
	trim(model, { Name = "ShopCeiling", Size = Vector3.new(w - 1, 0.2, d - 1.2), CFrame = at(0, fasciaY1, 0), Color = cream })
	local lamp = trim(model, { Name = "ShopLamp", shape = "Ball", Size = Vector3.new(1, 1, 1), CFrame = at(0, fasciaY1 - 1, 0), Color = Color3.fromRGB(255, 240, 200), Material = Enum.Material.Neon })
	trim(model, { Name = "ShopLampFlex", Size = Vector3.new(0.06, 0.6, 0.06), CFrame = at(0, fasciaY1 - 0.3, 0), Color = Color3.fromRGB(40, 40, 40) })
	local light = Instance.new("PointLight")
	light.Range = 14
	light.Brightness = 0.8
	light.Color = Color3.fromRGB(255, 225, 180)
	light.Parent = lamp
	solid(model, { Name = "ShopCounter", Size = Vector3.new(1.6, 3.2, 9), CFrame = at(-w / 2 + 3, 1.6, 0), Color = plum, Material = Enum.Material.Wood })
	trim(model, { Name = "ShopCounterTop", Size = Vector3.new(1.9, 0.2, 9.3), CFrame = at(-w / 2 + 3, 3.3, 0), Color = cream, Material = Enum.Material.Marble })
	trim(model, { Name = "ShopTill", Size = Vector3.new(1, 0.8, 1.2), CFrame = at(-w / 2 + 3, 3.8, -2.6), Color = Color3.fromRGB(190, 160, 90), Material = Enum.Material.Metal })
	trim(model, { Name = "ShopScales", shape = "Cylinder", Size = Vector3.new(0.2, 1.1, 1.1), CFrame = at(-w / 2 + 3, 3.5, 2.4) * UPRIGHT, Color = Color3.fromRGB(200, 200, 205), Material = Enum.Material.Metal })
	local jarColours = { pink, Color3.fromRGB(255, 210, 90), Color3.fromRGB(140, 210, 140), Color3.fromRGB(150, 190, 250), Color3.fromRGB(250, 140, 100), WHITE }
	for row = 0, 2 do
		local y = 3.4 + row * 1.6
		trim(model, { Name = "JarShelf", Size = Vector3.new(0.9, 0.15, d - 2), CFrame = at(-w / 2 + 1.05, y, 0), Color = WOOD, Material = Enum.Material.Wood })
		for k = 0, 10 do
			trim(model, { Name = "SweetJar", shape = "Cylinder", Size = Vector3.new(1, 0.6, 0.6), CFrame = at(-w / 2 + 1.05, y + 0.58, -d / 2 + 1.7 + k * 1.26) * UPRIGHT, Color = jarColours[(k + row) % #jarColours + 1], Material = Enum.Material.Glass, Transparency = 0.15 })
		end
	end
	-- a striped awning over the windows, and a downpipe down the side
	awning(model, CFrame.new(c + Vector3.new(fx + 1.5, 7.6, 0)) * CFrame.Angles(0, -math.pi / 2, 0), d - 1.4, 3, pink, WHITE)
	trim(model, { Name = "ShopDownpipe", Size = Vector3.new(0.25, h - 0.5, 0.25), CFrame = at(fx - 0.8, (h - 0.5) / 2, d / 2 + 0.15), Color = Color3.fromRGB(40, 40, 45), Material = Enum.Material.Metal })
	-- a giant stick of rock by the door
	trim(model, { Name = "GiantRock", shape = "Cylinder", Size = Vector3.new(7, 1.2, 1.2), CFrame = CFrame.new(c + Vector3.new(fx + 1.4, 3.5, -d / 2 + 1.2)) * UPRIGHT, Color = pink })
	for k = 0, 5 do
		trim(model, { Name = "GiantRockStripe", shape = "Cylinder", Size = Vector3.new(0.3, 1.25, 1.25), CFrame = CFrame.new(c + Vector3.new(fx + 1.4, 0.7 + k * 1.1, -d / 2 + 1.2)) * UPRIGHT, Color = WHITE })
	end
end

local function souvenirStall(parent: Instance, c: Vector3)
	-- buckets and spades, windmills, rubber rings and postcards (faces +X)
	local model = Instance.new("Model")
	model.Name = "SouvenirStall"
	model.Parent = parent
	-- a painted timber counter with a kick board, plank top and gold beading
	local counter = solid(model, { Name = "StallCounter", Size = Vector3.new(3, 3, 10), CFrame = CFrame.new(c + Vector3.new(0, 1.5, 0)), Color = BLUE, Material = Enum.Material.WoodPlanks })
	Build.texture(counter, "planks", 1.2, 3, { Enum.NormalId.Right, Enum.NormalId.Front, Enum.NormalId.Back }, BLUE:Lerp(WHITE, 0.25))
	trim(model, { Name = "StallKick", Size = Vector3.new(3.05, 0.45, 10.05), CFrame = CFrame.new(c + Vector3.new(0, 0.22, 0)), Color = NAVY, Material = Enum.Material.Wood })
	local top = solid(model, { Name = "StallCounterTop", Size = Vector3.new(3.3, 0.2, 10.3), CFrame = CFrame.new(c + Vector3.new(0.1, 3.1, 0)), Color = WOOD, Material = Enum.Material.WoodPlanks })
	Build.texture(top, "planks", 3, 1.3, { Enum.NormalId.Top }, WOOD)
	trim(model, { Name = "StallBeading", Size = Vector3.new(0.08, 0.15, 10), CFrame = CFrame.new(c + Vector3.new(1.53, 2.6, 0)), Color = GOLD, Material = Enum.Material.Metal })
	for _, dz in { -5, 5 } do
		solid(model, { Name = "StallPost", Size = Vector3.new(0.3, 8, 0.3), CFrame = CFrame.new(c + Vector3.new(-1.4, 4, dz)), Color = WHITE, Material = Enum.Material.Metal })
		trim(model, { Name = "StallFinial", shape = "Ball", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = CFrame.new(c + Vector3.new(-1.4, 10.6, dz)), Color = GOLD, Material = Enum.Material.Metal })
		trim(model, { Name = "StallSignPost", Size = Vector3.new(0.2, 2.4, 0.2), CFrame = CFrame.new(c + Vector3.new(-1.4, 9.2, dz)), Color = WHITE, Material = Enum.Material.Metal })
	end
	-- a name board above the awning, facing the promenade
	local board = solid(model, { Name = "SouvenirSign", Size = Vector3.new(0.3, 1.5, 9.6), CFrame = CFrame.new(c + Vector3.new(-1.4, 9.7, 0)), Color = NAVY })
	Build.label(board, Enum.NormalId.Right, "GIFTS & SOUVENIRS", YELLOW)
	for _, y in { 8.9, 10.5 } do
		trim(model, { Name = "SouvenirSignRim", Size = Vector3.new(0.34, 0.12, 9.8), CFrame = CFrame.new(c + Vector3.new(-1.4, y, 0)), Color = GOLD, Material = Enum.Material.Metal })
	end
	-- sticks of rock in a jar, sunglasses on a stand and a chalk price board
	trim(model, { Name = "RockJar", shape = "Cylinder", Size = Vector3.new(1.1, 0.9, 0.9), CFrame = CFrame.new(c + Vector3.new(0.6, 3.75, 4.3)) * UPRIGHT, Color = Color3.fromRGB(220, 235, 240), Material = Enum.Material.Glass, Transparency = 0.5 })
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		trim(model, { Name = "RockStick", shape = "Cylinder", Size = Vector3.new(1.5, 0.18, 0.18), CFrame = CFrame.new(c + Vector3.new(0.6 + math.cos(a) * 0.22, 4.1, 4.3 + math.sin(a) * 0.22)) * UPRIGHT, Color = if k % 2 == 0 then Color3.fromRGB(240, 110, 160) else WHITE })
	end
	trim(model, { Name = "ShadesStand", Size = Vector3.new(0.12, 1.6, 0.12), CFrame = CFrame.new(c + Vector3.new(0.6, 4, -4.4)), Color = WHITE, Material = Enum.Material.Metal })
	for k = 0, 2 do
		trim(model, { Name = "Shades", Size = Vector3.new(0.1, 0.22, 0.75), CFrame = CFrame.new(c + Vector3.new(0.72, 3.6 + k * 0.4, -4.4)), Color = ({ Color3.fromRGB(20, 20, 25), RED, BLUE })[k + 1] })
	end
	local price = solid(model, { Name = "SouvenirPrices", Size = Vector3.new(0.1, 1.5, 2.2), CFrame = CFrame.new(c + Vector3.new(2.3, 1.5, -3.6)) * CFrame.Angles(0, 0, math.rad(-10)), Color = Color3.fromRGB(35, 38, 38), Material = Enum.Material.Slate })
	Build.label(price, Enum.NormalId.Right, "Buckets £3\nWindmills £2\nRock 99p", Color3.fromRGB(245, 245, 235), nil, "chalk")
	awning(model, CFrame.new(c + Vector3.new(0.6, 8.2, 0)) * CFrame.Angles(0, -math.pi / 2, 0), 11, 4.6, YELLOW, WHITE)
	local colours = { RED, BLUE, YELLOW, Color3.fromRGB(70, 180, 90), Color3.fromRGB(240, 120, 200) }
	for k = 0, 5 do
		local p = c + Vector3.new(0.6, 3.5, -4 + k * 1.6)
		trim(model, { Name = "Bucket", shape = "Cylinder", Size = Vector3.new(1, 0.9, 0.9), CFrame = CFrame.new(p) * UPRIGHT, Color = colours[(k % #colours) + 1] })
		trim(model, { Name = "Spade", Size = Vector3.new(0.12, 1.8, 0.12), CFrame = CFrame.new(p + Vector3.new(0.2, 0.9, 0)) * CFrame.Angles(0, 0, 0.3), Color = colours[((k + 2) % #colours) + 1] })
	end
	-- windmills on sticks, spinning in the breeze (client/Life)
	for k = 0, 3 do
		local p = c + Vector3.new(1.6, 6.2, -3 + k * 2)
		trim(model, { Name = "WindmillStick", Size = Vector3.new(0.1, 3, 0.1), CFrame = CFrame.new(p - Vector3.new(0, 1.5, 0)), Color = WHITE })
		local hub = Instance.new("Folder")
		hub.Name = "Spinner"
		hub:SetAttribute("Centre", p)
		hub:SetAttribute("Axis", "X")
		hub:SetAttribute("Speed", 2 + k * 0.4)
		CollectionService:AddTag(hub, "Spinner")
		hub.Parent = model
		for blade = 0, 3 do
			local a = blade / 4 * math.pi * 2
			trim(hub, { Name = "WindmillBlade", Size = Vector3.new(0.05, 0.9, 0.5), CFrame = CFrame.new(p) * CFrame.Angles(a, 0, 0) * CFrame.new(0.1, 0.45, 0), Color = colours[((k + blade) % #colours) + 1] })
		end
	end
	-- rubber rings hanging on the posts
	for k = 0, 2 do
		trim(model, { Name = "RubberRing", shape = "Cylinder", Size = Vector3.new(0.6, 2.2, 2.2), CFrame = CFrame.new(c + Vector3.new(-1.2, 6.4 - k * 0.2, -4.4 + k * 4.4)) * CFrame.Angles(0, math.pi / 2, 0), Color = colours[(k % #colours) + 1] })
		-- hung by a cord from the awning frame
		local ringTop = 6.4 - k * 0.2 + 1.05
		trim(model, { Name = "RingCord", Size = Vector3.new(0.05, 8.1 - ringTop, 0.05), CFrame = CFrame.new(c + Vector3.new(-1.2, (ringTop + 8.1) / 2, -4.4 + k * 4.4)), Color = Color3.fromRGB(240, 240, 240) })
	end
	-- a spinner rack of postcards: a pole on a round foot, four faces of cards
	local rc = c + Vector3.new(2.6, 0, 5.6)
	trim(model, { Name = "RackFoot", shape = "Cylinder", Size = Vector3.new(0.12, 1.4, 1.4), CFrame = CFrame.new(rc + Vector3.new(0, 0.06, 0)) * UPRIGHT, Color = Color3.fromRGB(60, 60, 65), Material = Enum.Material.Metal })
	trim(model, { Name = "RackPole", Size = Vector3.new(0.12, 4.6, 0.12), CFrame = CFrame.new(rc + Vector3.new(0, 2.3, 0)), Color = Color3.fromRGB(220, 220, 225), Material = Enum.Material.Metal })
	trim(model, { Name = "RackTop", Size = Vector3.new(0.9, 0.5, 0.9), CFrame = CFrame.new(rc + Vector3.new(0, 4.75, 0)), Color = RED })
	local cards = { Color3.fromRGB(90, 170, 220), Color3.fromRGB(250, 210, 90), Color3.fromRGB(110, 190, 120), Color3.fromRGB(240, 140, 110), Color3.fromRGB(200, 160, 230) }
	for face = 0, 3 do
		local turn = CFrame.new(rc) * CFrame.Angles(0, face * math.pi / 2, 0)
		trim(model, { Name = "RackFace", Size = Vector3.new(0.8, 3.2, 0.05), CFrame = turn * CFrame.new(0, 2.6, 0.4), Color = Color3.fromRGB(230, 230, 235), Material = Enum.Material.Metal })
		for row = 0, 3 do
			for col = 0, 1 do
				trim(model, { Name = "Postcard", Size = Vector3.new(0.34, 0.6, 0.02), CFrame = turn * CFrame.new(-0.19 + col * 0.38, 1.3 + row * 0.8, 0.44) * CFrame.Angles(math.rad(-6), 0, 0), Color = cards[(face + row * 2 + col) % #cards + 1] })
			end
		end
	end
end

-- Crazy golf: a felt course with timber edges and six holes, each with an
-- obstacle (the windmill's sails turn).
local function crazyGolf(parent: Instance, x0: number, x1: number, z0: number, z1: number)
	local folder = Instance.new("Folder")
	folder.Name = "CrazyGolf"
	folder.Parent = parent
	local felt = Color3.fromRGB(60, 150, 70)
	local cols, rows = 3, 2
	local cw, rh = (x1 - x0) / cols, (z1 - z0) / rows
	local n = 0
	for row = 0, rows - 1 do
		for col = 0, cols - 1 do
			n += 1
			local cx, cz = x0 + (col + 0.5) * cw, z0 + (row + 0.5) * rh
			local w, d = cw - 3, rh - 4
			trim(folder, { Name = "GolfFelt", Size = Vector3.new(w, 0.3, d), CFrame = CFrame.new(cx, 0.15, cz), Color = felt, Material = Enum.Material.Fabric })
			for _, dz in { -d / 2, d / 2 } do
				trim(folder, { Name = "GolfEdge", Size = Vector3.new(w + 0.4, 0.6, 0.3), CFrame = CFrame.new(cx, 0.3, cz + dz), Color = WOOD })
			end
			for _, dx in { -w / 2, w / 2 } do
				trim(folder, { Name = "GolfEdge", Size = Vector3.new(0.3, 0.6, d), CFrame = CFrame.new(cx + dx, 0.3, cz), Color = WOOD })
			end
			trim(folder, { Name = "GolfHole", shape = "Cylinder", Size = Vector3.new(0.05, 0.5, 0.5), CFrame = CFrame.new(cx + w / 2 - 1.5, 0.32, cz) * UPRIGHT, Color = Color3.fromRGB(20, 20, 20) })
			trim(folder, { Name = "GolfFlag", Size = Vector3.new(0.06, 2.2, 0.06), CFrame = CFrame.new(cx + w / 2 - 1.5, 1.4, cz), Color = WHITE })
			trim(folder, { Name = "GolfFlag", Size = Vector3.new(0.05, 0.5, 0.8), CFrame = CFrame.new(cx + w / 2 - 1.5, 2.25, cz + 0.4), Color = RED })
			trim(folder, { Name = "GolfTee", Size = Vector3.new(0.8, 0.05, 0.8), CFrame = CFrame.new(cx - w / 2 + 1.2, 0.32, cz), Color = Color3.fromRGB(240, 240, 240) })
			local num = trim(folder, { Name = "GolfNumber", Size = Vector3.new(1, 1, 0.1), CFrame = CFrame.new(cx - w / 2 + 0.6, 1.2, cz - d / 2 - 0.2), Color = WHITE })
			Build.label(num, Enum.NormalId.Front, tostring(n), NAVY)
			trim(folder, { Name = "GolfNumberPost", Size = Vector3.new(0.1, 0.7, 0.1), CFrame = CFrame.new(cx - w / 2 + 0.6, 0.35, cz - d / 2 - 0.2), Color = WOOD })
			-- the obstacle in the middle
			if n == 1 then
				-- a windmill with turning sails
				trim(folder, { Name = "GolfWindmill", Size = Vector3.new(2.6, 4.4, 2.6), CFrame = CFrame.new(cx, 2.5, cz), Color = WHITE })
				trim(folder, { Name = "GolfWindmillRoof", shape = "Wedge", Size = Vector3.new(3, 1.8, 3), CFrame = CFrame.new(cx, 5.6, cz), Color = RED })
				local spin = Instance.new("Folder")
				spin.Name = "Spinner"
				local hubAt = Vector3.new(cx - 1.45, 4, cz)
				spin:SetAttribute("Centre", hubAt)
				spin:SetAttribute("Axis", "X")
				spin:SetAttribute("Speed", 0.8)
				CollectionService:AddTag(spin, "Spinner")
				spin.Parent = folder
				for blade = 0, 3 do
					trim(spin, { Name = "GolfSail", Size = Vector3.new(0.1, 3.2, 0.8), CFrame = CFrame.new(hubAt) * CFrame.Angles(blade * math.pi / 2, 0, 0) * CFrame.new(0, 1.6, 0), Color = Color3.fromRGB(200, 170, 120) })
				end
			elseif n == 2 then
				-- a little red and white lighthouse
				for k = 0, 3 do
					trim(folder, { Name = "GolfLighthouse", shape = "Cylinder", Size = Vector3.new(1, 1.6 - k * 0.15, 1.6 - k * 0.15), CFrame = CFrame.new(cx, 0.8 + k, cz) * UPRIGHT, Color = if k % 2 == 0 then RED else WHITE })
				end
				trim(folder, { Name = "GolfLighthouseTop", shape = "Ball", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(cx, 4.6, cz), Color = YELLOW, Material = Enum.Material.Neon })
			elseif n == 3 then
				-- a humpback bridge
				trim(folder, { Name = "GolfBridge", shape = "Wedge", Size = Vector3.new(2, 1, 2.5), CFrame = CFrame.new(cx - 1.25, 0.8, cz) * CFrame.Angles(0, -math.pi / 2, 0), Color = WOOD })
				trim(folder, { Name = "GolfBridge", shape = "Wedge", Size = Vector3.new(2, 1, 2.5), CFrame = CFrame.new(cx + 1.25, 0.8, cz) * CFrame.Angles(0, math.pi / 2, 0), Color = WOOD })
			elseif n == 4 then
				-- a pirate ship
				trim(folder, { Name = "GolfShip", Size = Vector3.new(4, 1.6, 1.8), CFrame = CFrame.new(cx, 1.1, cz - 1.6), Color = DARKWOOD })
				trim(folder, { Name = "GolfShipMast", Size = Vector3.new(0.15, 4, 0.15), CFrame = CFrame.new(cx, 3.6, cz - 1.6), Color = DARKWOOD })
				trim(folder, { Name = "GolfShipSail", Size = Vector3.new(2.4, 2, 0.08), CFrame = CFrame.new(cx, 3.8, cz - 1.5), Color = Color3.fromRGB(240, 235, 220), Material = Enum.Material.Fabric })
			elseif n == 5 then
				-- a castle arch to putt through
				for _, dx in { -1.4, 1.4 } do
					trim(folder, { Name = "GolfCastle", Size = Vector3.new(1.2, 2.6, 1.4), CFrame = CFrame.new(cx + dx, 1.6, cz), Color = STONE })
				end
				trim(folder, { Name = "GolfCastle", Size = Vector3.new(4, 0.8, 1.4), CFrame = CFrame.new(cx, 3.3, cz), Color = STONE })
			else
				-- a whale with a water spout
				trim(folder, { Name = "GolfWhale", shape = "Ball", Size = Vector3.new(4, 2, 2.2), CFrame = CFrame.new(cx, 1.2, cz + 1.6), Color = Color3.fromRGB(70, 110, 170) })
				trim(folder, { Name = "GolfSpout", Size = Vector3.new(0.3, 1.4, 0.3), CFrame = CFrame.new(cx, 2.8, cz + 1.6), Color = Color3.fromRGB(150, 210, 240), Material = Enum.Material.Glass, Transparency = 0.3 })
			end
		end
	end
	local hut = solid(folder, { Name = "GolfHut", Size = Vector3.new(5, 7, 4), CFrame = CFrame.new(x0 + 3, 3.5, z1 + 3), Color = Color3.fromRGB(240, 235, 220) })
	Build.texture(hut, "planks", 3, 2, nil, Color3.fromRGB(240, 235, 220))
	trim(folder, { Name = "GolfHutRoof", Size = Vector3.new(5.8, 0.4, 4.8), CFrame = CFrame.new(x0 + 3, 7.2, z1 + 3), Color = RED })
	local sign = solid(folder, { Name = "GolfSign", Size = Vector3.new(14, 2, 0.3), CFrame = CFrame.new((x0 + x1) / 2, 3.2, z1 + 1.2), Color = Color3.fromRGB(30, 100, 50) })
	Build.label(sign, Enum.NormalId.Back, "CRAZY GOLF", WHITE)
	for _, dx in { -6.5, 6.5 } do
		trim(folder, { Name = "GolfSignPost", Size = Vector3.new(0.3, 3.2, 0.3), CFrame = CFrame.new((x0 + x1) / 2 + dx, 1.6, z1 + 1.2), Color = WOOD })
	end
end

local function puttingGreen(parent: Instance, x0: number, x1: number, z0: number, z1: number)
	local folder = Instance.new("Folder")
	folder.Name = "PuttingGreen"
	folder.Parent = parent
	trim(folder, { Name = "Green", Size = Vector3.new(x1 - x0, 0.1, z1 - z0), CFrame = CFrame.new((x0 + x1) / 2, 0.05, (z0 + z1) / 2), Color = Color3.fromRGB(90, 175, 80), Material = Enum.Material.Grass })
	local r = Random.new(9)
	for k = 1, 6 do
		local p = Vector3.new(r:NextNumber(x0 + 3, x1 - 3), 0, r:NextNumber(z0 + 3, z1 - 3))
		trim(folder, { Name = "PuttHole", shape = "Cylinder", Size = Vector3.new(0.05, 0.5, 0.5), CFrame = CFrame.new(p + Vector3.new(0, 0.11, 0)) * UPRIGHT, Color = Color3.fromRGB(20, 20, 20) })
		trim(folder, { Name = "PuttFlag", Size = Vector3.new(0.06, 3.2, 0.06), CFrame = CFrame.new(p + Vector3.new(0, 1.7, 0)), Color = WHITE })
		local flag = trim(folder, { Name = "PuttFlag", Size = Vector3.new(0.05, 0.7, 1), CFrame = CFrame.new(p + Vector3.new(0, 3, 0.5)), Color = if k % 2 == 0 then RED else YELLOW })
		local num = trim(folder, { Name = "PuttNumber", Size = Vector3.new(0.06, 0.7, 1), CFrame = CFrame.new(p + Vector3.new(0, 3, 0.5)), Transparency = 1 })
		Build.label(num, Enum.NormalId.Right, tostring(k), WHITE)
		flag.CastShadow = false
	end
	for _, x in { x0, x1 } do
		trim(folder, { Name = "GreenEdge", Size = Vector3.new(0.3, 0.3, z1 - z0), CFrame = CFrame.new(x, 0.15, (z0 + z1) / 2), Color = WHITE })
	end
	for _, z in { z0, z1 } do
		trim(folder, { Name = "GreenEdge", Size = Vector3.new(x1 - x0, 0.3, 0.3), CFrame = CFrame.new((x0 + x1) / 2, 0.15, z), Color = WHITE })
	end
end

-- where the lifeguard lookout stands on the beach (World keeps huts clear)
Seaside.LifeguardX = 100

function Seaside.build(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Seaside"
	folder.Parent = parent

	-- West: the funfair plaza and the cliff walk
	local west = Instance.new("Folder")
	west.Name = "Funfair"
	west.Parent = folder
	plaza(west, -1, Enum.Material.Pavement, "paving")
	bounds(west, -1, { -462, -456 })
	funfairArch(west, Vector3.new(-338, 0, 19.5))
	carousel(west, Vector3.new(-350, 0, 42))
	bumperCars(west, Vector3.new(-405, 0, 40))
	stall(west, Vector3.new(-440, 0, 58), "HOOK-A-DUCK", Color3.fromRGB(60, 140, 220), "ducks")
	stall(west, Vector3.new(-378, 0, 58), "COCONUT SHY", RED, "coconuts")
	stall(west, Vector3.new(-336, 0, 58), "DOUGHNUTS", Color3.fromRGB(240, 130, 190), "doughnuts")
	-- bunting criss-crossing the fair
	for _, pair in { { Vector3.new(-462, 9, 22), Vector3.new(-350, 9, 22) }, { Vector3.new(-460, 9, 26), Vector3.new(-448, 9, 52) } } do
		Build.bunting(west, pair[1], pair[2], { sag = 1.2, colours = { RED, YELLOW, BLUE, WHITE } })
	end
	for _, x in { -462, -350 } do
		trim(west, { Name = "BuntingPole", Size = Vector3.new(0.3, 9, 0.3), CFrame = CFrame.new(x, 4.5, 22), Color = WHITE })
	end
	trim(west, { Name = "BuntingPole", Size = Vector3.new(0.3, 9, 0.3), CFrame = CFrame.new(-448, 4.5, 52), Color = WHITE }) -- beside the duck stall, not in front of it
	for _, x in { -380, -420 } do
		bench(west, CFrame.new(x, 0, 24) * CFrame.Angles(0, math.pi, 0))
	end
	cliffWalk(west)

	-- East: the harbour, the shops, and golf in the park
	local east = Instance.new("Folder")
	east.Name = "Harbour"
	east.Parent = folder
	plaza(east, 1, Enum.Material.Cobblestone, "stone")
	bounds(east, 1, nil)
	-- mooring posts (bollards) along the quay edge
	for x = 336, 424, 8 do
		trim(east, { Name = "Bollard", shape = "Cylinder", Size = Vector3.new(1.4, 1.1, 1.1), CFrame = CFrame.new(x, 0.7, 65.2) * UPRIGHT, Color = Color3.fromRGB(40, 40, 45), Material = Enum.Material.Metal })
	end
	-- a breakwater: the far arm of the harbour, with a green light on the end
	local bw = solid(east, { Name = "Breakwater", Size = Vector3.new(8, 18, 90), CFrame = CFrame.new(474, -7, 112), Color = Color3.fromRGB(170, 165, 155), Material = Enum.Material.Slate })
	Build.texture(bw, "stone", 6, 6, nil, Color3.fromRGB(200, 195, 185))
	solid(east, { Name = "Breakwater", Size = Vector3.new(40, 18, 8), CFrame = CFrame.new(458, -7, 160), Color = Color3.fromRGB(170, 165, 155), Material = Enum.Material.Slate })
	trim(east, { Name = "HarbourLightPost", shape = "Cylinder", Size = Vector3.new(6, 1.4, 1.4), CFrame = CFrame.new(440, 5, 160) * UPRIGHT, Color = Color3.fromRGB(60, 160, 90) })
	local harbourLight = trim(east, { Name = "HarbourLight", shape = "Ball", Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(440, 8.6, 160), Color = Color3.fromRGB(80, 255, 120), Material = Enum.Material.Neon })
	harbourLight:SetAttribute("Flash", true)
	local boats: { { any } } = {
		{ CFrame.new(372, -2.2, 92), Color3.fromRGB(40, 70, 130), "FY 21" },
		{ CFrame.new(390, -2.2, 94) * CFrame.Angles(0, 0.1, 0), RED, "PZ 7" },
		{ CFrame.new(408, -2.2, 98) * CFrame.Angles(0, -0.15, 0), Color3.fromRGB(40, 120, 80), "WH 33" },
		{ CFrame.new(380, -2.2, 128) * CFrame.Angles(0, 0.4, 0), Color3.fromRGB(60, 60, 70), "BM 12" },
		{ CFrame.new(416, -2.2, 134) * CFrame.Angles(0, -0.2, 0), BLUE, "LT 5" },
	}
	for _, b in boats do
		fishingBoat(east, b[1], b[2], b[3])
	end
	fishStall(east, Vector3.new(400, 0, 58))
	lobsterPots(east, Vector3.new(370, 0, 58), 7)
	lobsterPots(east, Vector3.new(414, 0, 60), 4)
	for k = 0, 2 do
		trim(east, { Name = "Nets", Size = Vector3.new(4, 0.8 + k * 0.1, 3), CFrame = CFrame.new(386 + k * 0.8, 0.4 + k * 0.6, 60 - k * 0.3) * CFrame.Angles(0, k * 0.4, 0), Color = ({ Color3.fromRGB(60, 120, 90), Color3.fromRGB(200, 80, 60), Color3.fromRGB(60, 100, 160) })[k + 1], Material = Enum.Material.Fabric })
	end
	-- an old ship's anchor on a plinth
	local iron = Color3.fromRGB(70, 55, 45)
	local plinth = solid(east, { Name = "AnchorPlinth", Size = Vector3.new(4, 1.2, 2.4), CFrame = CFrame.new(364, 0.6, 26), Color = STONE, Material = Enum.Material.Granite })
	Build.texture(plinth, "stone", 3, 3, nil, Color3.fromRGB(230, 225, 210))
	local base = CFrame.new(364, 1.2, 26)
	trim(east, { Name = "Anchor", Size = Vector3.new(0.5, 5, 0.5), CFrame = base * CFrame.new(0, 3.1, 0), Color = iron, Material = Enum.Material.CorrodedMetal })
	trim(east, { Name = "Anchor", Size = Vector3.new(2.8, 0.4, 0.4), CFrame = base * CFrame.new(0, 4.9, 0), Color = iron, Material = Enum.Material.CorrodedMetal })
	trim(east, { Name = "AnchorRing", shape = "Cylinder", Size = Vector3.new(0.2, 1.1, 1.1), CFrame = base * CFrame.new(0, 5.9, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = iron, Material = Enum.Material.CorrodedMetal })
	for side = -1, 1, 2 do
		-- the curved arms, sweeping up to pointed flukes
		trim(east, { Name = "Anchor", Size = Vector3.new(1.8, 0.45, 0.45), CFrame = base * CFrame.new(side * 0.8, 0.95, 0) * CFrame.Angles(0, 0, side * 0.35), Color = iron, Material = Enum.Material.CorrodedMetal })
		trim(east, { Name = "Anchor", Size = Vector3.new(0.45, 1.4, 0.45), CFrame = base * CFrame.new(side * 1.75, 1.7, 0) * CFrame.Angles(0, 0, side * -0.25), Color = iron, Material = Enum.Material.CorrodedMetal })
		trim(east, { Name = "AnchorFluke", shape = "Wedge", Size = Vector3.new(0.5, 0.8, 0.9), CFrame = base * CFrame.new(side * 1.95, 2.6, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = iron, Material = Enum.Material.CorrodedMetal })
	end
	lifeboatStation(east)
	rockShop(east, Vector3.new(336, 0, 30))
	souvenirStall(east, Vector3.new(352, 0, 28))
	for _, x in { 380, 410 } do
		bench(east, CFrame.new(x, 0, 24) * CFrame.Angles(0, math.pi, 0))
	end
	crazyGolf(east, 330, 374, -24, 12)
	puttingGreen(east, 404, 440, -18, 12)

	-- The main beach
	Structures.lifeguardHut(folder, Seaside.LifeguardX, 50)

	return folder
end

return Seaside
