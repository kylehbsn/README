--!strict
-- The main building for each stage: rusty Van -> Kiosk -> proper Shop.
-- All three share the same front line (z = 7.5) and serving counter spot,
-- so the queue, till and buttons never move. Plot space: +Z faces the sea.
-- Every building is hollow and can be walked into: the van has open back
-- doors, the kiosk a side door and the shop a front door. The kitchen is
-- inside, behind a real serving hatch (an invisible pane stops people
-- climbing through it). Kitchen upgrades stand where Info.spots says.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)

export type At = (x: number, y: number, z: number) -> CFrame

-- Where things attach for each stage (used by upgrade props).
-- A place inside for a kitchen upgrade: for equipment, z is where its back
-- touches the back wall; for staff, z is where they stand.
export type Spot = { x: number, z: number }

export type Info = {
	roofY: number, -- top of the roof
	halfWidth: number, -- half the width of the front
	frontZ: number, -- the front face
	trayX: number, -- where the chip tray sits on the counter
	floorY: number, -- the inside floor
	spots: { [string]: { Spot } },
	hide: { [string]: boolean }, -- old kit replaced at this stage
}

local Buildings = {}

Buildings.Info = {
	Van = {
		roofY = 8.5,
		halfWidth = 7,
		frontZ = 7.5,
		trayX = -3,
		floorY = 1.3,
		spots = {
			fryer1 = { { x = -2.4, z = -1.15 } },
			fryer2 = { { x = 2.4, z = -1.15 } },
			dave = { { x = 0, z = 4.3 } },
		},
		hide = {},
	},
	Kiosk = {
		roofY = 10,
		halfWidth = 10,
		frontZ = 7.5,
		trayX = -5.6,
		floorY = 1.5,
		spots = {
			fryer2 = { { x = -6.6, z = -4.15 } },
			fryer3 = { { x = -2.2, z = -4.15 }, { x = 2, z = -4.15 } },
			fryer4 = { { x = 6.8, z = -4.15 } },
			dave = { { x = -4, z = 3 } },
			pat = { { x = 3.5, z = 3 } },
		},
		hide = { fryer1 = true },
	},
	Shop = {
		roofY = 15.5,
		halfWidth = 12,
		frontZ = 7.5,
		trayX = -6.6,
		floorY = 0.3,
		spots = {
			fryer4 = { { x = -1.6, z = -6.15 } },
			range = { { x = 3.4, z = -6.15 } },
			megafryer = { { x = 9.6, z = -6.15 } },
			dave = { { x = -1.6, z = 2.2 } },
			barry = { { x = 3.6, z = 3.4 } },
			pat = { { x = 9.6, z = 1.6 } },
		},
		hide = { fryer1 = true, fryer2 = true, fryer3 = true },
	},
} :: { [string]: Info }
-- The Pier stage keeps the Shop as it is and adds the pier out front.
Buildings.Info.Pier = Buildings.Info.Shop

-- The pier, in plot space. A ramp on the promenade climbs over the railing
-- onto a walkway that runs between the beach huts and out over the sea to
-- a wide platform. The beach and sea around it are kept clear (see World).
Buildings.Pier = {
	y = 3.8, -- top of the deck
	x0 = -6, -- the walkway (and ramp) between these: about 5 m wide
	x1 = 9,
	rampZ0 = 30, -- ramp foot on the promenade
	walkZ0 = 35.6, -- top of the ramp, just short of the railing
	platZ0 = 92, -- the platform at the end
	platZ1 = 162, -- the platform is about 27 m by 23 m, room for life-size rides
	platX0 = -38,
	platX1 = 41,
	shoreZ = 86, -- where the sand meets the sea (the sea wall)
}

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
		local stripe = Build.part(folder, {
			Name = "Awning",
			Size = Vector3.new(w, 0.3, 2.6),
			CFrame = at(-width / 2 + w * (i + 0.5), y, z) * CFrame.Angles(math.rad(-18), 0, 0),
			Color = if i % 2 == 0 then a else b,
			CanCollide = false,
		})
		stripe:SetAttribute("Stripe", i % 2) -- 0 = the colour you pick, 1 = white
	end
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

-- A gap in a wall (door, hatch or window), as a range along the wall.
type Hole = { a: number, b: number, y0: number, y1: number }

-- One straight wall, built in pieces around its holes. axis "x" runs along
-- X at z = c; axis "z" runs along Z at x = c.
local function wall(folder: Instance, at: At, axis: string, c: number, a: number, b: number, y0: number, y1: number, t: number, holes: { Hole }, props: Build.PartProps): { BasePart }
	local cuts = { a, b }
	for _, h in holes do
		table.insert(cuts, h.a)
		table.insert(cuts, h.b)
	end
	table.sort(cuts)
	local parts = {}
	local function piece(p0: number, p1: number, q0: number, q1: number)
		if p1 - p0 < 0.01 or q1 - q0 < 0.01 then
			return
		end
		local mid, len, midY = (p0 + p1) / 2, p1 - p0, (q0 + q1) / 2
		local spec = table.clone(props)
		if axis == "x" then
			spec.Size = Vector3.new(len, q1 - q0, t)
			spec.CFrame = at(mid, midY, c)
		else
			spec.Size = Vector3.new(t, q1 - q0, len)
			spec.CFrame = at(c, midY, mid)
		end
		table.insert(parts, Build.part(folder, spec))
	end
	for i = 1, #cuts - 1 do
		local p0, p1 = cuts[i], cuts[i + 1]
		if p1 - p0 > 0.01 then
			local hole: Hole? = nil
			for _, h in holes do
				if h.a <= p0 + 1e-6 and h.b >= p1 - 1e-6 then
					hole = h
				end
			end
			if hole then
				piece(p0, p1, y0, hole.y0)
				piece(p0, p1, hole.y1, y1)
			else
				piece(p0, p1, y0, y1)
			end
		end
	end
	return parts
end

local function skin(parts: { BasePart }, face: Enum.NormalId, texture: string, studs: number, colour: Color3?, name: string?)
	for _, p in parts do
		for _, t in Build.texture(p, texture, studs, studs, { face }, colour) do
			if name then
				t.Name = name
			end
		end
	end
end

export type RoomSpec = {
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y0: number,
	y1: number,
	t: number,
	props: Build.PartProps,
	front: { Hole }?,
	back: { Hole }?,
	left: { Hole }?,
	right: { Hole }?,
	outside: string?, -- texture on the outside faces
	outsideStuds: number?,
	tiled: boolean?, -- white tiles inside, like a proper chippy
}

-- Four walls with their outer faces exactly on the box edges, so posters
-- and signs stuck on the outside still sit flush.
local function room(folder: Instance, at: At, r: RoomSpec)
	local t = r.t
	type Side = { parts: { BasePart }, outer: Enum.NormalId, inner: Enum.NormalId }
	local function side(parts: { BasePart }, outer: Enum.NormalId, inner: Enum.NormalId): Side
		return { parts = parts, outer = outer, inner = inner }
	end
	local walls: { Side } = {
		side(wall(folder, at, "x", r.z1 - t / 2, r.x0, r.x1, r.y0, r.y1, t, r.front or {}, r.props), Enum.NormalId.Back, Enum.NormalId.Front),
		side(wall(folder, at, "x", r.z0 + t / 2, r.x0, r.x1, r.y0, r.y1, t, r.back or {}, r.props), Enum.NormalId.Front, Enum.NormalId.Back),
		side(wall(folder, at, "z", r.x0 + t / 2, r.z0 + t, r.z1 - t, r.y0, r.y1, t, r.left or {}, r.props), Enum.NormalId.Left, Enum.NormalId.Right),
		side(wall(folder, at, "z", r.x1 - t / 2, r.z0 + t, r.z1 - t, r.y0, r.y1, t, r.right or {}, r.props), Enum.NormalId.Right, Enum.NormalId.Left),
	}
	for _, w in walls do
		if r.outside then
			skin(w.parts, w.outer, r.outside, r.outsideStuds or 8)
			-- weathering: streaks run down from the eaves, lined up across
			-- the pieces of wall between windows
			local top = at(0, r.y1, 0).Y
			for _, p in w.parts do
				for _, tex in Build.texture(p, "grime", 14, r.y1 - r.y0, { w.outer }, Color3.fromRGB(45, 40, 35)) do
					tex.Transparency = 0.7
					tex.OffsetStudsV = top - (p.Position.Y + p.Size.Y / 2)
				end
			end
		end
		if r.tiled then
			skin(w.parts, w.inner, "tiles", 2, Color3.fromRGB(245, 248, 250), "InnerTiles") -- recoloured by Plot.applyLook
		end
	end
end

-- A warm strip light on the ceiling, so the inside isn't gloomy.
local function ceilingLight(folder: Instance, at: At, x: number, y: number, z: number, length: number)
	local tube = Build.part(folder, {
		Name = "CeilingLight",
		Size = Vector3.new(length, 0.2, 0.6),
		CFrame = at(x, y, z),
		Color = Color3.fromRGB(255, 250, 235),
		Material = Enum.Material.Neon,
		CanCollide = false,
		CastShadow = false,
	})
	local light = Instance.new("PointLight")
	light.Range = 16
	light.Brightness = 1.3
	light.Color = Color3.fromRGB(255, 236, 200)
	light.Parent = tube
end

-- Inside floor, the counter behind the hatch, and an invisible pane in the
-- hatch so people use the door (VIP prompts still work through it).
local function kitchen(folder: Instance, at: At, o: { x0: number, x1: number, z0: number, z1: number, floorY: number, hatchX0: number, hatchX1: number, hatchTop: number, counterX0: number, counterX1: number, floorColour: Color3 })
	Build.part(folder, {
		Name = "InsideFloor",
		Size = Vector3.new(o.x1 - o.x0, 0.1, o.z1 - o.z0),
		CFrame = at((o.x0 + o.x1) / 2, o.floorY - 0.04, (o.z0 + o.z1) / 2),
		Color = o.floorColour,
		Material = Enum.Material.SmoothPlastic,
	})
	local w = o.counterX1 - o.counterX0
	local cx = (o.counterX0 + o.counterX1) / 2
	Build.part(folder, {
		Name = "InsideCounter",
		Size = Vector3.new(w, 3.75 - o.floorY, 1.1),
		CFrame = at(cx, (3.75 + o.floorY) / 2, 6.75),
		Color = Color3.fromRGB(235, 238, 242),
		Material = Enum.Material.Metal,
	})
	Build.part(folder, {
		Name = "InsideCounterTop",
		-- stops just inside the front wall, so its end never shows on the
		-- outside as a stripe
		Size = Vector3.new(w, 0.3, 1.4),
		CFrame = at(cx, 3.9, 6.7),
		Color = Color3.fromRGB(170, 120, 70),
		Material = Enum.Material.WoodPlanks,
	})
	Build.part(folder, {
		Name = "HatchPane",
		Size = Vector3.new(o.hatchX1 - o.hatchX0, o.hatchTop - 4.05, 0.2),
		CFrame = at((o.hatchX0 + o.hatchX1) / 2, (o.hatchTop + 4.05) / 2, 7.4),
		Transparency = 1,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	})
end

-- A door left wide open: hinged at (x, z), turned `angle` about the hinge
-- (0 = pointing along +X).
local function openDoor(folder: Instance, at: At, x: number, z: number, y0: number, height: number, width: number, angle: number, props: Build.PartProps): BasePart
	local spec = table.clone(props)
	spec.Name = spec.Name or "Door"
	spec.Size = Vector3.new(width, height, 0.2)
	spec.CFrame = at(x, y0 + height / 2, z) * CFrame.Angles(0, angle, 0) * CFrame.new(width / 2, 0, 0)
	spec.CanCollide = false
	return Build.part(folder, spec)
end

local function steps(folder: Instance, at: At, x: number, z: number, top: number, n: number, dir: number, width: number, colour: Color3)
	-- n steps down from `top` to the ground, going away from the door along X
	for i = 1, n do
		local h = top * (n - i + 1) / (n + 1)
		Build.part(folder, {
			Name = "Step",
			Size = Vector3.new(0.9, h, width),
			CFrame = at(x + dir * (i - 0.5) * 0.9, h / 2, z),
			Color = colour,
			Material = Enum.Material.Concrete,
		})
	end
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
	local teal = Color3.fromRGB(120, 200, 220)
	local chrome = Color3.fromRGB(200, 205, 210)
	-- hollow box: 14 wide, 9 deep, floor at 1.3; back doors at x = -7
	local floorY = Buildings.Info.Van.floorY
	room(folder, at, {
		x0 = -7,
		x1 = 7,
		z0 = -1.5,
		z1 = 7.5,
		y0 = 1,
		y1 = 8,
		t = 0.3,
		props = { Name = "VanBody", Color = cream, Material = Enum.Material.Metal },
		front = { { a = -4, b = 4, y0 = 4.05, y1 = 7 } },
		left = { { a = 1.2, b = 5.2, y0 = floorY, y1 = 7.2 } },
		tiled = true,
	})
	-- the back wall gets the van paint (rust and grime, our own texture)
	Build.part(folder, { Name = "VanFloor", Size = Vector3.new(14, 0.6, 9), CFrame = at(0, 0.95, 3), Color = teal, Material = Enum.Material.Metal })
	Build.part(folder, {
		Name = "VanRoof",
		Size = Vector3.new(14.4, 0.5, 9.4),
		CFrame = at(0, 8.25, 3),
		Color = teal,
		Material = Enum.Material.Metal,
	})
	-- chrome trim line, bumpers and lights so it looks like a real van
	-- (the trim stops either side of the wheel, rather than running through it)
	for _, run in { { -7.1, -5.75 }, { -3.25, 6.25 } } do
		Build.part(folder, { Name = "Trim", Size = Vector3.new(run[2] - run[1], 0.3, 0.1), CFrame = at((run[1] + run[2]) / 2, 1.6, 7.56), Color = chrome, Material = Enum.Material.Metal })
	end
	-- dark wheel arches over the side wheels
	for _, ax in { -4.5, 7.5 } do
		if ax < 7 then
			Build.part(folder, { Name = "WheelArch", Size = Vector3.new(2.9, 0.35, 0.12), CFrame = at(ax, 2.45, 7.58), Color = Color3.fromRGB(45, 50, 55), Material = Enum.Material.Metal, CanCollide = false })
		end
	end
	Build.part(folder, { Name = "Stripe", Size = Vector3.new(14.2, 0.5, 0.1), CFrame = at(0, 2.6, 7.56), Color = teal, Material = Enum.Material.Metal })
	Build.part(folder, { Name = "BumperFront", Size = Vector3.new(0.5, 0.7, 9.2), CFrame = at(10.3, 1.4, 3), Color = chrome, Material = Enum.Material.Metal })
	for _, z in { -1.05, 7.05 } do
		Build.part(folder, { Name = "BumperBack", Size = Vector3.new(0.6, 0.7, 1.2), CFrame = at(-7.3, 1.4, z), Color = chrome, Material = Enum.Material.Metal })
	end
	for _, z in { 0.6, 5.4 } do
		Build.part(folder, { Name = "Headlight", shape = "Ball", Size = Vector3.new(0.9, 0.9, 0.9), CFrame = at(10.25, 2.4, z), Color = Color3.fromRGB(255, 250, 210), Material = Enum.Material.Neon })
	end
	for _, z in { -0.9, 6.9 } do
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
		CFrame = at(-7.4, 0.9, -0.6),
		Color = Color3.fromRGB(90, 90, 95),
		Material = Enum.Material.Metal,
	})
	Build.part(folder, { Name = "VanCab", Size = Vector3.new(3, 5, 8.6), CFrame = at(8.5, 3.5, 3), Color = teal })
	Build.part(folder, {
		Name = "Windscreen",
		Size = Vector3.new(0.2, 2, 7.6),
		CFrame = at(10.05, 4.5, 3),
		Color = Color3.fromRGB(170, 220, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.3,
	})
	for _, w in { { -4.5, -1.6 }, { -4.5, 7.6 }, { 7.5, -1.6 }, { 7.5, 7.6 } } do
		Build.part(folder, {
			Name = "Wheel",
			shape = "Cylinder",
			Size = Vector3.new(0.8, 2.2, 2.2),
			CFrame = at(w[1], 1.1, w[2]) * CFrame.Angles(0, math.pi / 2, 0),
			Color = Color3.fromRGB(40, 40, 40),
			Material = Enum.Material.Rubber,
		})
		local outward = if w[2] > 3 then 0.45 else -0.45
		Build.part(folder, {
			Name = "Hubcap",
			shape = "Cylinder",
			Size = Vector3.new(0.1, 1.1, 1.1),
			CFrame = at(w[1], 1.1, w[2] + outward) * CFrame.Angles(0, math.pi / 2, 0),
			Color = chrome,
			Material = Enum.Material.Metal,
		})
	end
	-- back doors swung wide open, and a step up
	openDoor(folder, at, -7, 1.2, floorY, 5.9, 2, math.rad(170), { Name = "BackDoor", Color = cream, Material = Enum.Material.Metal })
	openDoor(folder, at, -7, 5.2, floorY, 5.9, 2, math.rad(-170), { Name = "BackDoor", Color = cream, Material = Enum.Material.Metal })
	steps(folder, at, -7, 3.2, floorY, 1, -1, 3.6, Color3.fromRGB(150, 150, 155))
	-- the back of the van gets the painted panel (rust and grime)
	local panel = Build.part(folder, { Name = "VanPanel", Size = Vector3.new(14, 7, 0.05), CFrame = at(0, 4.5, -1.53), Color = cream, CanCollide = false })
	Build.texture(panel, "van_side", 14, 7, { Enum.NormalId.Front })
	poster(folder, at, "poster_fresh", -5.6, 4.6, 7.58, 2, 2.67)
	poster(folder, at, "poster_prices", 5.5, 4.8, 7.58, 2.6, 1.95)
	openSign(folder, at, 5.5, 6.75, 7.6)
	Build.part(folder, {
		Name = "Awning",
		-- just wider than the hatch, clear of the OPEN sign beside it
		Size = Vector3.new(8.3, 0.3, 2.4),
		CFrame = at(0, 7.2, 8.6) * CFrame.Angles(math.rad(-15), 0, 0),
		Color = Color3.fromRGB(230, 70, 70),
		CanCollide = false,
	}):SetAttribute("Stripe", 0)
	counter(folder, at, 8)
	kitchen(folder, at, {
		x0 = -6.7,
		x1 = 6.7,
		z0 = -1.2,
		z1 = 7.2,
		floorY = floorY,
		hatchX0 = -4,
		hatchX1 = 4,
		hatchTop = 7,
		counterX0 = -6.7,
		counterX1 = 6.7,
		floorColour = Color3.fromRGB(200, 200, 205),
	})
	ceilingLight(folder, at, 0, 7.85, 3, 8)
end

local function kiosk(folder: Instance, at: At)
	local blue = Color3.fromRGB(70, 150, 230)
	local glass = Color3.fromRGB(170, 220, 255)
	local floorY = Buildings.Info.Kiosk.floorY
	-- hollow: 20 wide, 12 deep, on a 1.5 base; side door on the left
	room(folder, at, {
		x0 = -10,
		x1 = 10,
		z0 = -4.5,
		z1 = 7.5,
		y0 = 1.5,
		y1 = 9.5,
		t = 0.4,
		props = { Name = "Body", Color = WHITE, Material = Enum.Material.WoodPlanks },
		front = { { a = -7, b = 7, y0 = 4.05, y1 = 7 } },
		left = { { a = 0, b = 4, y0 = floorY, y1 = 8 } },
		right = { { a = -2, b = 4, y0 = 4, y1 = 7.2 } },
		outside = "planks",
		tiled = true,
	})
	Build.part(folder, {
		Name = "Base",
		Size = Vector3.new(20.4, 1.5, 12.4),
		CFrame = at(0, 0.75, 1.5),
		Color = blue,
		Material = Enum.Material.Slate,
	})
	Build.part(folder, { Name = "Roof", Size = Vector3.new(21, 0.5, 13), CFrame = at(0, 9.75, 1.5), Color = blue })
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
	-- side door, open, with a porthole window; steps down to the grass
	local door = openDoor(folder, at, -10, 4, floorY, 6.5, 4, math.rad(160), { Name = "SideDoor", Color = blue, Material = Enum.Material.WoodPlanks })
	glowAtNight(Build.part(folder, {
		Name = "Porthole",
		shape = "Cylinder",
		Size = Vector3.new(0.3, 1.4, 1.4),
		CFrame = door.CFrame * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, math.pi / 2, 0),
		Color = glass,
		Material = Enum.Material.Glass,
		Transparency = 0.2,
		CanCollide = false,
	}))
	steps(folder, at, -10.2, 2, floorY, 2, -1, 4, blue)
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
	poster(folder, at, "poster_fresh", -8.45, 4.4, 7.58, 2, 2.67)
	poster(folder, at, "poster_prices", 8.45, 4.6, 7.58, 2, 1.5)
	openSign(folder, at, -8.45, 6.6, 7.6)
	stripes(folder, at, 16, 7.9, 8.8, Color3.fromRGB(230, 70, 70), WHITE)
	-- side window (a real one now: you can see in and out)
	glowAtNight(Build.part(folder, {
		Name = "SideWindow",
		Size = Vector3.new(0.1, 3.2, 6),
		CFrame = at(9.85, 5.6, 1),
		Color = glass,
		Material = Enum.Material.Glass,
		Transparency = 0.5,
	}))
	counter(folder, at, 14)
	kitchen(folder, at, {
		x0 = -9.6,
		x1 = 9.6,
		z0 = -4.1,
		z1 = 7.1,
		floorY = floorY,
		hatchX0 = -7,
		hatchX1 = 7,
		hatchTop = 7,
		counterX0 = -7.5,
		counterX1 = 7.5,
		floorColour = Color3.fromRGB(190, 215, 235),
	})
	ceilingLight(folder, at, -4, 9.35, 1.5, 6)
	ceilingLight(folder, at, 4, 9.35, 1.5, 6)
end

local function shop(folder: Instance, at: At)
	local brick = Color3.fromRGB(190, 85, 70)
	local cream = Color3.fromRGB(250, 240, 215)
	local navy = Color3.fromRGB(30, 60, 120)
	local glass = Color3.fromRGB(170, 220, 255)
	local floorY = Buildings.Info.Shop.floorY
	-- hollow: 28 wide, 14 deep. Front door on the left (seating side), the
	-- serving hatch in the middle and a big window on the right. Upstairs is
	-- just the outside of the building (the ceiling is at 9.5).
	local doorX0, doorX1 = -10.9, -7.3
	room(folder, at, {
		x0 = -14,
		x1 = 14,
		z0 = -6.5,
		z1 = 7.5,
		y0 = 0,
		y1 = 15,
		t = 0.4,
		props = { Name = "Body", Color = brick, Material = Enum.Material.Brick },
		front = {
			{ a = doorX0, b = doorX1, y0 = 0, y1 = 7 },
			{ a = -5, b = 5, y0 = 4.05, y1 = 7 },
			{ a = 6, b = 11, y0 = 2, y1 = 6.4 },
		},
		right = { { a = -3, b = 3, y0 = 3, y1 = 7 } },
		outside = "brick",
		tiled = true,
	})
	-- navy shopfront over the bottom of the front wall (kept clear of the holes)
	for _, seg in { { -14, doorX0 }, { doorX1, -5 }, { 5, 6 }, { 11, 14 } } do
		Build.part(folder, {
			Name = "Shopfront",
			Size = Vector3.new(seg[2] - seg[1], 7.5, 0.1),
			CFrame = at((seg[1] + seg[2]) / 2, 3.75, 7.55),
			Color = navy,
			Material = Enum.Material.WoodPlanks,
			CanCollide = false,
		})
	end
	for _, seg in { { -5, 5, 0, 4.05 }, { 6, 11, 0, 2 }, { 6, 11, 6.4, 7.5 }, { -5, 5, 7, 7.5 }, { doorX0, doorX1, 7, 7.5 } } do
		Build.part(folder, {
			Name = "Shopfront",
			Size = Vector3.new(seg[2] - seg[1], seg[4] - seg[3], 0.1),
			CFrame = at((seg[1] + seg[2]) / 2, (seg[3] + seg[4]) / 2, 7.55),
			Color = navy,
			Material = Enum.Material.WoodPlanks,
			CanCollide = false,
		})
	end
	Build.part(folder, {
		Name = "Parapet",
		Size = Vector3.new(29, 1, 14.5),
		CFrame = at(0, 15, 0.5),
		Color = cream,
		Material = Enum.Material.Limestone,
	})
	Build.part(folder, { Name = "RoofTop", Size = Vector3.new(28, 0.4, 14), CFrame = at(0, 14.6, 0.5), Color = Color3.fromRGB(90, 90, 95) })
	Build.part(folder, { Name = "Ceiling", Size = Vector3.new(27.2, 0.5, 13.2), CFrame = at(0, 9.75, 0.5), Color = cream })
	for _, x in { -13.5, 13.5 } do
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
		Size = Vector3.new(29, 0.6, 0.9),
		CFrame = at(0, 7.65, 7.9),
		Color = cream,
		Material = Enum.Material.Limestone,
	})
	Build.part(folder, {
		Name = "Doorstep",
		Size = Vector3.new(doorX1 - doorX0 + 1, 0.4, 1.2),
		CFrame = at((doorX0 + doorX1) / 2, 0.2, 8.1),
		Color = Color3.fromRGB(150, 150, 155),
		Material = Enum.Material.Slate,
	})
	-- glass front door, propped open into the shop
	glowAtNight(openDoor(folder, at, doorX0, 7.1, floorY, 6.6, doorX1 - doorX0, math.rad(90), {
		Name = "FrontDoor",
		Color = glass,
		Material = Enum.Material.Glass,
		Transparency = 0.4,
	}))
	-- drainpipe down the side
	Build.part(folder, {
		Name = "Drainpipe",
		shape = "Cylinder",
		Size = Vector3.new(15, 0.4, 0.4),
		CFrame = at(14.25, 7.5, 6.8) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(40, 40, 45),
		Material = Enum.Material.Metal,
	})
	-- big window with posters stuck inside it, and a side window
	Build.part(folder, {
		Name = "Window",
		Size = Vector3.new(5, 4.4, 0.1),
		CFrame = at(8.5, 4.2, 7.3),
		Color = glass,
		Material = Enum.Material.Glass,
		Transparency = 0.45,
	})
	poster(folder, at, "poster_fresh", 7.2, 3.7, 7.22, 1.6, 2.1)
	poster(folder, at, "poster_prices", 9.9, 3.9, 7.22, 1.8, 1.35)
	openSign(folder, at, 8.5, 5.75, 7.4)
	glowAtNight(Build.part(folder, {
		Name = "SideWindow",
		Size = Vector3.new(0.1, 4, 6),
		CFrame = at(13.8, 5, 0),
		Color = glass,
		Material = Enum.Material.Glass,
		Transparency = 0.45,
	}))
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
	-- the joinery and stonework that make it read as a real building:
	-- glazing bars and a meeting rail in the upstairs sashes, lintels with
	-- keystones, quoins up the front corners and a deeper cornice
	local function trim(props: Build.PartProps)
		props.CanCollide = false
		props.CanQuery = false
		props.CanTouch = false
		Build.part(folder, props)
	end
	for _, x in { -7, 0, 7 } do
		trim({ Name = "MeetingRail", Size = Vector3.new(2.8, 0.2, 0.15), CFrame = at(x, 11, 7.78), Color = cream })
		trim({ Name = "GlazingBar", Size = Vector3.new(0.12, 2.8, 0.12), CFrame = at(x, 11, 7.77), Color = cream })
		trim({ Name = "Lintel", Size = Vector3.new(4, 0.5, 0.35), CFrame = at(x, 13, 7.68), Color = cream, Material = Enum.Material.Limestone })
		trim({ Name = "Keystone", Size = Vector3.new(0.7, 0.75, 0.45), CFrame = at(x, 13.05, 7.73), Color = Color3.fromRGB(240, 235, 220), Material = Enum.Material.Limestone })
		trim({ Name = "SillDrip", Size = Vector3.new(3.7, 0.12, 0.12), CFrame = at(x, 8.98, 8.02), Color = cream:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.Limestone })
	end
	for _, side in { -1, 1 } do
		local y, k = 9.4, 0
		while y < 13.8 do
			local long = k % 2 == 0
			local bw = if long then 1.8 else 1.1
			trim({ Name = "Quoin", Size = Vector3.new(bw, 1.05, 0.2), CFrame = at(side * (14 - bw / 2), y + 0.5, 7.6), Color = cream, Material = Enum.Material.Limestone })
			y += 1.2
			k += 1
		end
	end
	trim({ Name = "CorniceMould", Size = Vector3.new(28.6, 0.3, 0.5), CFrame = at(0, 14.15, 7.75), Color = cream, Material = Enum.Material.Limestone })
	trim({ Name = "CorniceMould", Size = Vector3.new(28.2, 0.25, 0.3), CFrame = at(0, 13.9, 7.65), Color = cream:Lerp(Color3.new(0, 0, 0), 0.08), Material = Enum.Material.Limestone })
	stripes(folder, at, 26, 8, 8.9, navy, WHITE)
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
	counter(folder, at, 12)
	kitchen(folder, at, {
		x0 = -13.6,
		x1 = 13.6,
		z0 = -6.1,
		z1 = 7.1,
		floorY = floorY,
		hatchX0 = -5,
		hatchX1 = 5,
		hatchTop = 7,
		counterX0 = -5.2,
		counterX1 = 13.6,
		floorColour = Color3.fromRGB(215, 210, 200),
	})
	-- a half wall between the kitchen and the sit-in side (walk round its end)
	Build.part(folder, {
		Name = "KitchenWall",
		Size = Vector3.new(0.4, 3.6, 8.6),
		CFrame = at(-5.5, floorY + 1.8, -1.8),
		Color = Color3.fromRGB(235, 238, 242),
		Material = Enum.Material.Metal,
	})
	Build.part(folder, {
		Name = "KitchenWallTop",
		Size = Vector3.new(0.8, 0.25, 8.6),
		CFrame = at(-5.5, floorY + 3.7, -1.8),
		Color = Color3.fromRGB(170, 120, 70),
		Material = Enum.Material.WoodPlanks,
	})
	-- a menu board on the back wall of the sit-in side
	local board = Build.part(folder, {
		Name = "InsideMenu",
		Size = Vector3.new(6, 3, 0.2),
		CFrame = at(-9.7, 6.3, -6.05),
		Color = Color3.fromRGB(30, 35, 40),
	})
	Build.label(board, Enum.NormalId.Back, "FISH & CHIPS\nEAT IN OR TAKE AWAY", Color3.fromRGB(255, 230, 140))
	ceilingLight(folder, at, -9.5, 9.4, 0.5, 6)
	ceilingLight(folder, at, 0, 9.4, 0.5, 6)
	ceilingLight(folder, at, 9, 9.4, 0.5, 6)
end

local function pier(folder: Instance, at: At)
	shop(folder, at)
	local P = Buildings.Pier
	local wood = Color3.fromRGB(165, 120, 80)
	local dark = Color3.fromRGB(95, 70, 50)
	local teal = Color3.fromRGB(40, 150, 140)
	local cx, w = (P.x0 + P.x1) / 2, P.x1 - P.x0
	local deckT = 0.4
	local function deck(name: string, x0: number, x1: number, z0: number, z1: number): BasePart
		local d = Build.part(folder, {
			Name = name,
			Size = Vector3.new(x1 - x0, deckT, z1 - z0),
			CFrame = at((x0 + x1) / 2, P.y - deckT / 2, (z0 + z1) / 2),
			Color = wood,
			Material = Enum.Material.WoodPlanks,
		})
		Build.texture(d, "planks", 4, 4, { Enum.NormalId.Top }, wood)
		return d
	end
	-- ramp up from the promenade (high end towards the sea)
	local ramp = Build.part(folder, {
		Name = "PierRamp",
		shape = "Wedge",
		Size = Vector3.new(w, P.y, P.walkZ0 - P.rampZ0),
		CFrame = at(cx, P.y / 2, (P.rampZ0 + P.walkZ0) / 2),
		Color = wood,
		Material = Enum.Material.WoodPlanks,
	})
	ramp:SetAttribute("Walkable", true)
	deck("PierWalk", P.x0, P.x1, P.walkZ0, P.platZ0)
	deck("PierPlatform", P.platX0, P.platX1, P.platZ0, P.platZ1)
	-- Decoration that must never change how the pier walks: no collisions,
	-- no clicks, no touches.
	local function trim(props: Build.PartProps): BasePart
		props.CanCollide = false
		props.CanQuery = false
		props.CanTouch = false
		return Build.part(folder, props)
	end
	local pile = Color3.fromRGB(88, 68, 52)
	local weed = Color3.fromRGB(52, 72, 48)
	local upright = CFrame.Angles(0, 0, math.pi / 2) -- cylinders lie along X
	-- Round timber piles down into the sand and the sea bed, with a dark
	-- band of weed where the tide washes them.
	local function leg(x: number, z: number)
		local bottom = if z < P.shoreZ then -2 else -10
		local h = P.y - deckT - 0.6 - bottom -- up to the cap beam
		local post = Build.part(folder, {
			Name = "PierLeg",
			shape = "Cylinder",
			Size = Vector3.new(h, 1.4, 1.4), -- about 0.5 m across, like real piles
			CFrame = at(x, bottom + h / 2, z) * upright,
			Color = pile:Lerp(Color3.fromRGB(70, 60, 55), (x * 7 + z) % 3 / 6),
			Material = Enum.Material.Wood,
		})
		post.CastShadow = true
		if bottom < -2 then
			trim({ Name = "PierLegWeed", shape = "Cylinder", Size = Vector3.new(1.4, 1.5, 1.5), CFrame = at(x, -2.6, z) * upright, Color = weed, Material = Enum.Material.Grass })
		end
		-- an iron collar where the pile meets the beam
		trim({ Name = "PierLegCollar", shape = "Cylinder", Size = Vector3.new(0.3, 1.55, 1.55), CFrame = at(x, P.y - deckT - 0.75, z) * upright, Color = Color3.fromRGB(50, 50, 55), Material = Enum.Material.Metal })
	end
	-- a cap beam across the top of each row of piles, carrying the deck
	local function capBeam(x0: number, x1: number, z: number)
		trim({ Name = "PierBeam", Size = Vector3.new(x1 - x0, 0.6, 0.7), CFrame = at((x0 + x1) / 2, P.y - deckT - 0.3, z), Color = dark, Material = Enum.Material.Wood })
	end
	-- diagonal cross bracing between two piles in a row
	local function brace(xa: number, xb: number, z: number, bottom: number)
		local top, low = P.y - 1.2, math.max(bottom + 0.8, -1.6)
		for _, pair in { { xa, top, xb, low }, { xa, low, xb, top } } do
			local a, b = Vector3.new(pair[1], pair[2], z), Vector3.new(pair[3], pair[4], z)
			trim({
				Name = "PierBrace",
				Size = Vector3.new((b - a).Magnitude, 0.35, 0.25),
				CFrame = at((a.X + b.X) / 2, (a.Y + b.Y) / 2, z + 0.5) * CFrame.Angles(0, 0, math.atan2(b.Y - a.Y, b.X - a.X)),
				Color = dark,
				Material = Enum.Material.Wood,
			})
		end
	end
	for z = 40, P.platZ0 - 4, 8 do
		leg(P.x0 + 0.7, z)
		leg(P.x1 - 0.7, z)
		leg((P.x0 + P.x1) / 2, z) -- a middle pile: the walkway is 5 m wide
		capBeam(P.x0 - 0.3, P.x1 + 0.3, z)
		if (z - 40) % 16 == 0 then
			brace(P.x0 + 0.7, P.x1 - 0.7, z, if z < P.shoreZ then -2 else -10)
		end
	end
	for z = P.platZ0 + 2, P.platZ1 - 1, 10 do
		for x = P.platX0 + 1, P.platX1 - 1, 6.5 do
			leg(x, z)
		end
		capBeam(P.platX0 - 0.3, P.platX1 + 0.3, z)
	end
	-- stringers under the walkway, and edge boards (fascia) all round the deck
	for _, x in { P.x0 + 0.7, (P.x0 + P.x1) / 2, P.x1 - 0.7 } do
		trim({ Name = "PierStringer", Size = Vector3.new(0.5, 0.5, P.platZ0 - P.walkZ0), CFrame = at(x, P.y - deckT - 0.25, (P.walkZ0 + P.platZ0) / 2), Color = dark, Material = Enum.Material.Wood })
	end
	local function fascia(x0: number, z0: number, x1: number, z1: number)
		local alongX = math.abs(x1 - x0) > math.abs(z1 - z0)
		local len = math.max(math.abs(x1 - x0), math.abs(z1 - z0))
		local board = trim({
			Name = "PierFascia",
			Size = if alongX then Vector3.new(len, 0.9, 0.2) else Vector3.new(0.2, 0.9, len),
			CFrame = at((x0 + x1) / 2, P.y - 0.4, (z0 + z1) / 2),
			Color = Color3.fromRGB(240, 238, 228),
			Material = Enum.Material.WoodPlanks,
		})
		board.CastShadow = false
	end
	fascia(P.x0 - 0.1, P.walkZ0, P.x0 - 0.1, P.platZ0)
	fascia(P.x1 + 0.1, P.walkZ0, P.x1 + 0.1, P.platZ0)
	fascia(P.platX0, P.platZ0 - 0.1, P.x0, P.platZ0 - 0.1)
	fascia(P.x1, P.platZ0 - 0.1, P.platX1, P.platZ0 - 0.1)
	fascia(P.platX0 - 0.1, P.platZ0, P.platX0 - 0.1, P.platZ1)
	fascia(P.platX1 + 0.1, P.platZ0, P.platX1 + 0.1, P.platZ1)
	fascia(P.platX0, P.platZ1 + 0.1, P.platX1, P.platZ1 + 0.1)
	-- railings: teal iron posts, a wooden handrail at about chest height
	-- (1.1 m), and Victorian ironwork panels between the rails. The top
	-- rail is the solid one, as before; the rest is decoration.
	local railH = 3.1
	local function rail(x0: number, z0: number, x1: number, z1: number)
		local len = math.max(math.abs(x1 - x0), math.abs(z1 - z0))
		local alongX = math.abs(x1 - x0) > math.abs(z1 - z0)
		local function bar(name: string, y: number, thick: number, colour: Color3, material: Enum.Material?, wide: number?)
			local wd = wide or thick
			return trim({
				Name = name,
				Size = if alongX then Vector3.new(len, thick, wd) else Vector3.new(wd, thick, len),
				CFrame = at((x0 + x1) / 2, P.y + y, (z0 + z1) / 2),
				Color = colour,
				Material = material or Enum.Material.Metal,
			})
		end
		local top = Build.part(folder, {
			Name = "PierRail",
			Size = if alongX then Vector3.new(len, 0.3, 0.3) else Vector3.new(0.3, 0.3, len),
			CFrame = at((x0 + x1) / 2, P.y + railH - 0.3, (z0 + z1) / 2),
			Color = teal,
			Material = Enum.Material.Metal,
		})
		top.CastShadow = true
		bar("PierHandrail", railH - 0.05, 0.22, Color3.fromRGB(120, 80, 50), Enum.Material.Wood, 0.5)
		bar("PierMidRail", 0.45, 0.18, teal)
		local panel = trim({
			Name = "PierRailPanel",
			Size = if alongX then Vector3.new(len, railH - 0.9, 0.05) else Vector3.new(0.05, railH - 0.9, len),
			CFrame = at((x0 + x1) / 2, P.y + 0.45 + (railH - 0.9) / 2, (z0 + z1) / 2),
			Transparency = 1,
		})
		panel.CastShadow = false
		Build.texture(panel, "railing", 2.4, railH - 0.9, if alongX then { Enum.NormalId.Front, Enum.NormalId.Back } else { Enum.NormalId.Left, Enum.NormalId.Right }, teal)
		local n = math.max(1, math.floor(len / 3))
		for i = 0, n do
			local t = i / n
			local px, pz = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
			Build.part(folder, {
				Name = "PierPost",
				Size = Vector3.new(0.35, railH, 0.35),
				CFrame = at(px, P.y + railH / 2, pz),
				Color = teal,
				Material = Enum.Material.Metal,
			})
			trim({ Name = "PierPostCap", shape = "Ball", Size = Vector3.new(0.34, 0.34, 0.34), CFrame = at(px, P.y + railH + 0.14, pz), Color = Color3.fromRGB(205, 170, 80), Material = Enum.Material.Metal })
			trim({ Name = "PierPostFoot", Size = Vector3.new(0.6, 0.15, 0.6), CFrame = at(px, P.y + 0.075, pz), Color = Color3.fromRGB(30, 100, 95), Material = Enum.Material.Metal })
		end
	end
	local ex0, ex1 = P.x0 + 0.15, P.x1 - 0.15
	rail(ex0, 37.5, ex0, P.platZ0)
	rail(ex1, 37.5, ex1, P.platZ0)
	local px0, px1, pz0, pz1 = P.platX0 + 0.15, P.platX1 - 0.15, P.platZ0 + 0.15, P.platZ1 - 0.15
	rail(px0, pz0, ex0, pz0)
	rail(ex1, pz0, px1, pz0)
	rail(px0, pz0, px0, pz1)
	rail(px1, pz0, px1, pz1)
	rail(px0, pz1, px1, pz1)
	-- sloping handrails up the ramp
	for _, x in { ex0, ex1 } do
		local a = Vector3.new(x, 2.9, P.rampZ0 + 0.3)
		local b = Vector3.new(x, P.y + railH - 0.05, 37.5)
		local mid = (a + b) / 2
		trim({
			Name = "RampHandrail",
			Size = Vector3.new(0.3, 0.22, (b - a).Magnitude),
			CFrame = at(mid.X, mid.Y, mid.Z) * CFrame.Angles(-math.atan2(b.Y - a.Y, b.Z - a.Z), 0, 0),
			Color = Color3.fromRGB(120, 80, 50),
			Material = Enum.Material.Wood,
		})
		for _, z in { P.rampZ0 + 0.3, (P.rampZ0 + 37.5) / 2 } do
			local t = (z - a.Z) / (b.Z - a.Z)
			local ground = (z - P.rampZ0) / (P.walkZ0 - P.rampZ0) * P.y
			local topY = a.Y + (b.Y - a.Y) * t
			trim({ Name = "RampPost", Size = Vector3.new(0.3, topY - ground, 0.3), CFrame = at(x, (topY + ground) / 2, z), Color = teal, Material = Enum.Material.Metal })
		end
	end
	-- the ramp's sides are boarded like the deck's edge
	for _, x in { P.x0 - 0.1, P.x1 + 0.1 } do
		trim({
			Name = "RampSide",
			shape = "Wedge",
			Size = Vector3.new(0.2, P.y, P.walkZ0 - P.rampZ0),
			CFrame = at(x, P.y / 2, (P.rampZ0 + P.walkZ0) / 2),
			Color = Color3.fromRGB(240, 238, 228),
			Material = Enum.Material.WoodPlanks,
		})
	end
	Build.texture(ramp, "planks", 4, 4, { Enum.NormalId.Top }, wood)
	-- invisible walls over the sea, so nobody tumbles in (jumping included)
	local function guard(x0: number, z0: number, x1: number, z1: number)
		Build.part(folder, {
			Name = "PierGuard",
			Size = Vector3.new(math.max(0.5, math.abs(x1 - x0)), 14, math.max(0.5, math.abs(z1 - z0))),
			CFrame = at((x0 + x1) / 2, P.y + 7, (z0 + z1) / 2),
			Transparency = 1,
			CanQuery = false,
			CastShadow = false,
		})
	end
	guard(P.x0, P.shoreZ - 8, P.x0, P.platZ0)
	guard(P.x1, P.shoreZ - 8, P.x1, P.platZ0)
	guard(P.platX0, P.platZ0, P.x0, P.platZ0)
	guard(P.x1, P.platZ0, P.platX1, P.platZ0)
	guard(P.platX0, P.platZ0, P.platX0, P.platZ1)
	guard(P.platX1, P.platZ0, P.platX1, P.platZ1)
	guard(P.platX0, P.platZ1, P.platX1, P.platZ1)
	-- An entrance arch at the top of the ramp (about 4.5 m to the board):
	-- two iron columns standing on the sand beside the deck, a curved crown with the name, and lanterns.
	local archZ = 37.4 -- just clear of the sea wall below
	local navy = Color3.fromRGB(30, 45, 85)
	local cream = Color3.fromRGB(245, 240, 225)
	local gilt = Color3.fromRGB(215, 175, 80)
	for _, x in { P.x0 - 0.5, P.x1 + 0.5 } do
		local h = P.y + 13.1 + 2 -- from the sand (y -2) up to the crown
		trim({ Name = "PierArchPlinth", Size = Vector3.new(1.3, 1.2, 1.3), CFrame = at(x, -1.4, archZ), Color = Color3.fromRGB(200, 195, 185), Material = Enum.Material.Concrete })
		Build.part(folder, {
			Name = "PierArchPost",
			shape = "Cylinder",
			Size = Vector3.new(h, 0.7, 0.7),
			CFrame = at(x, -2 + h / 2, archZ) * upright,
			Color = cream,
			Material = Enum.Material.Metal,
		})
		for _, y in { P.y + 0.2, P.y + 12.6 } do
			trim({ Name = "PierArchCollar", shape = "Cylinder", Size = Vector3.new(0.3, 0.95, 0.95), CFrame = at(x, y, archZ) * upright, Color = gilt, Material = Enum.Material.Metal })
		end
		trim({ Name = "PierArchFinial", shape = "Ball", Size = Vector3.new(0.8, 0.8, 0.8), CFrame = at(x, P.y + 13.5, archZ), Color = gilt, Material = Enum.Material.Metal })
	end
	local span = w + 1
	local sign = Build.part(folder, {
		Name = "PierArchSign",
		Size = Vector3.new(span, 2.2, 0.3),
		CFrame = at(cx, P.y + 11.9, archZ),
		Color = navy,
	})
	trim({ Name = "PierArchFrame", Size = Vector3.new(span + 0.2, 0.18, 0.4), CFrame = at(cx, P.y + 13.05, archZ), Color = gilt, Material = Enum.Material.Metal })
	trim({ Name = "PierArchFrame", Size = Vector3.new(span + 0.2, 0.18, 0.4), CFrame = at(cx, P.y + 10.75, archZ), Color = gilt, Material = Enum.Material.Metal })
	-- a half-moon crown above the board
	trim({ Name = "PierArchCrown", shape = "Cylinder", Size = Vector3.new(0.25, 4, 4), CFrame = at(cx, P.y + 13.1, archZ) * CFrame.Angles(0, math.pi / 2, 0), Color = navy })
	trim({ Name = "PierArchStar", shape = "Ball", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = at(cx, P.y + 15.15, archZ), Color = gilt, Material = Enum.Material.Neon })
	for _, face in { Enum.NormalId.Back, Enum.NormalId.Front } do
		local t = Build.label(sign, face, "PIER", cream)
		t.Font = Enum.Font.Bodoni
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0.12, 0)
		pad.PaddingBottom = UDim.new(0.12, 0)
		pad.Parent = t
	end
end

local builders: { [string]: (Instance, At) -> () } = {
	Van = van,
	Kiosk = kiosk,
	Shop = shop,
	Pier = pier,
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
