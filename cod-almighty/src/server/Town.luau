--!strict
-- The town behind the seafront, so the world doesn't end at the back street:
--   * road markings, a far pavement and kerbs
--   * a row of colourful seaside terraces (guesthouses, a rock shop, an
--     arcade, a tearoom) with pitched roofs, chimneys and bay windows
--   * green fields and rolling hills on the horizon
--   * a little park with trees at each end of the promenade
-- Scenery only: nothing here can be walked into (the far side of the street
-- has an invisible wall) and nothing moves, so it costs the server nothing.
-- Roblox wedges rise towards their back (+Z): roofs below are built with that.

local CollectionService = game:GetService("CollectionService")
local Build = require(script.Parent.Build)
local Structures = require(script.Parent.Structures)

local Town = {}

local PASTELS = {
	Color3.fromRGB(250, 210, 215), -- pink
	Color3.fromRGB(200, 230, 250), -- sky
	Color3.fromRGB(255, 240, 190), -- butter
	Color3.fromRGB(205, 240, 210), -- mint
	Color3.fromRGB(230, 215, 250), -- lilac
	Color3.fromRGB(255, 225, 195), -- peach
	Color3.fromRGB(245, 245, 240), -- white
}
local ROOFS = {
	Color3.fromRGB(80, 85, 100),
	Color3.fromRGB(150, 75, 60),
	Color3.fromRGB(95, 70, 60),
}
local SHOPS = {
	{ text = "B&B", colour = Color3.fromRGB(40, 120, 200) },
	{ text = "ROCK SHOP", colour = Color3.fromRGB(230, 70, 120) },
	{ text = "ARCADE", colour = Color3.fromRGB(130, 80, 220) },
	{ text = "TEAROOM", colour = Color3.fromRGB(60, 150, 90) },
	{ text = "GIFTS", colour = Color3.fromRGB(240, 140, 30) },
	{ text = "SEA VIEW", colour = Color3.fromRGB(30, 140, 160) },
}

local function solid(parent: Instance, props: Build.PartProps): BasePart
	props.CanCollide = if props.CanCollide == nil then false else props.CanCollide
	props.CanQuery = false
	props.CanTouch = false
	return Build.part(parent, props)
end

-- A pitched roof along X over a box `w` wide and `d` deep whose top is at `top`.
local function roof(parent: Instance, cx: number, cz: number, top: number, w: number, d: number, h: number, colour: Color3, tiles: string)
	for side = -1, 1, 2 do
		-- each half rises towards the ridge in the middle (wedge high side = +Z)
		local half = solid(parent, {
			Name = "Roof",
			shape = "Wedge",
			Size = Vector3.new(w + 1, h, d / 2 + 0.6),
			CFrame = CFrame.new(cx, top + h / 2, cz + side * (d / 4 + 0.3)) * CFrame.Angles(0, if side == 1 then math.pi else 0, 0),
			Color = colour,
			Material = Enum.Material.Slate,
		})
		-- the sloping face of a wedge is its Top
		Build.texture(half, tiles, 6, 6, { Enum.NormalId.Top }, colour:Lerp(Color3.new(1, 1, 1), 0.25))
	end
	-- ridge tiles along the top
	solid(parent, {
		Name = "Ridge",
		Size = Vector3.new(w + 1.2, 0.7, 0.9),
		CFrame = CFrame.new(cx, top + h + 0.05, cz),
		Color = colour:Lerp(Color3.new(0, 0, 0), 0.25),
	})
end

local DOOR_COLOURS = {
	Color3.fromRGB(40, 70, 130),
	Color3.fromRGB(150, 40, 50),
	Color3.fromRGB(40, 110, 80),
	Color3.fromRGB(40, 40, 48),
	Color3.fromRGB(230, 180, 40),
}
local STONE = Color3.fromRGB(225, 220, 205)

local function trimPart(parent: Instance, props: { [string]: any }): BasePart
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	return Build.part(parent, props)
end

-- A hanging basket of flowers on a little iron bracket from the wall.
local BASKET_FLOWERS = { Color3.fromRGB(255, 100, 160), Color3.fromRGB(255, 200, 40), Color3.fromRGB(180, 110, 255), Color3.fromRGB(255, 255, 250), Color3.fromRGB(240, 70, 70) }
local function hangingBasket(parent: Instance, at: Vector3, index: number)
	trimPart(parent, { Name = "BasketBracket", Size = Vector3.new(0.15, 0.15, 1.1), CFrame = CFrame.new(at + Vector3.new(0, 1, -0.5)), Color = Color3.fromRGB(35, 35, 40), Material = Enum.Material.Metal })
	trimPart(parent, { Name = "BasketChain", Size = Vector3.new(0.06, 0.9, 0.06), CFrame = CFrame.new(at + Vector3.new(0, 0.55, 0)), Color = Color3.fromRGB(35, 35, 40), Material = Enum.Material.Metal })
	trimPart(parent, { Name = "Basket", shape = "Ball", Size = Vector3.new(1.3, 0.9, 1.3), CFrame = CFrame.new(at), Color = Color3.fromRGB(70, 140, 60), Material = Enum.Material.Grass })
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		trimPart(parent, {
			Name = "Flower",
			shape = "Ball",
			Size = Vector3.new(0.4, 0.4, 0.4),
			CFrame = CFrame.new(at + Vector3.new(math.cos(a) * 0.55, 0.3 - (k % 2) * 0.5, math.sin(a) * 0.55)),
			Color = BASKET_FLOWERS[((index + k) % #BASKET_FLOWERS) + 1],
		})
	end
end

-- ---------------------------------------------------------------- facade kit
-- Real 3D joinery for the terraces, built out from a wall whose face is at
-- `wz` and faces +Z (dir = 1) or -Z (dir = -1).

local CURTAINS = { Color3.fromRGB(170, 40, 50), Color3.fromRGB(60, 90, 150), Color3.fromRGB(235, 220, 180), Color3.fromRGB(90, 130, 90), Color3.fromRGB(200, 150, 70) }

-- A Georgian two-over-two sash window: dark reveal, curtains, glass, the
-- sash frames with a meeting rail and glazing bars, a moulded architrave,
-- a stone sill with a drip and a lintel with a keystone.
local function sashWindow(parent: Instance, cx: number, cy: number, wz: number, dir: number, w: number, h: number, frame: Color3, index: number)
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(cx + x, cy + y, wz + dir * z)
	end
	local reveal = Color3.fromRGB(38, 36, 34)
	solid(parent, { Name = "WindowReveal", Size = Vector3.new(w, h, 0.06), CFrame = at(0, 0, 0.03), Color = reveal })
	local curtain = CURTAINS[(index % #CURTAINS) + 1]
	for side = -1, 1, 2 do
		solid(parent, { Name = "Curtain", Size = Vector3.new(w * 0.24, h * 0.92, 0.08), CFrame = at(side * w * 0.36, 0, 0.1), Color = curtain, Material = Enum.Material.Fabric })
	end
	local pane = solid(parent, { Name = "WindowGlass", Size = Vector3.new(w - 0.2, h - 0.2, 0.06), CFrame = at(0, 0, 0.2), Color = Color3.fromRGB(80, 110, 135), Material = Enum.Material.Glass, Transparency = 0.45, Reflectance = 0.12 })
	CollectionService:AddTag(pane, "NightGlow")
	-- sash frames: stiles, rails and the meeting rail, then glazing bars
	local t = 0.22
	solid(parent, { Name = "SashFrame", Size = Vector3.new(t, h, 0.22), CFrame = at(-w / 2 + t / 2, 0, 0.26), Color = frame })
	solid(parent, { Name = "SashFrame", Size = Vector3.new(t, h, 0.22), CFrame = at(w / 2 - t / 2, 0, 0.26), Color = frame })
	solid(parent, { Name = "SashFrame", Size = Vector3.new(w, t, 0.22), CFrame = at(0, h / 2 - t / 2, 0.26), Color = frame })
	solid(parent, { Name = "SashFrame", Size = Vector3.new(w, t * 1.4, 0.22), CFrame = at(0, -h / 2 + t * 0.7, 0.26), Color = frame })
	solid(parent, { Name = "MeetingRail", Size = Vector3.new(w, t, 0.3), CFrame = at(0, 0.05, 0.3), Color = frame })
	solid(parent, { Name = "GlazingBar", Size = Vector3.new(0.1, h - 0.3, 0.16), CFrame = at(0, 0, 0.27), Color = frame })
	-- architrave round the opening, standing proud of the wall
	local a = 0.32
	solid(parent, { Name = "Architrave", Size = Vector3.new(a, h + a * 2, 0.3), CFrame = at(-w / 2 - a / 2, 0, 0.15), Color = frame })
	solid(parent, { Name = "Architrave", Size = Vector3.new(a, h + a * 2, 0.3), CFrame = at(w / 2 + a / 2, 0, 0.15), Color = frame })
	-- stone sill with a drip under its front edge, lintel with a keystone
	solid(parent, { Name = "Sill", Size = Vector3.new(w + 1.2, 0.32, 0.8), CFrame = at(0, -h / 2 - 0.16, 0.4), Color = STONE, Material = Enum.Material.Limestone })
	solid(parent, { Name = "SillDrip", Size = Vector3.new(w + 1.1, 0.12, 0.12), CFrame = at(0, -h / 2 - 0.36, 0.72), Color = STONE:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.Limestone })
	solid(parent, { Name = "Lintel", Size = Vector3.new(w + 1, 0.5, 0.36), CFrame = at(0, h / 2 + a + 0.25, 0.18), Color = STONE, Material = Enum.Material.Limestone })
	solid(parent, { Name = "Keystone", Size = Vector3.new(0.7, 0.75, 0.46), CFrame = at(0, h / 2 + a + 0.3, 0.23), Color = STONE:Lerp(Color3.new(1, 1, 1), 0.2), Material = Enum.Material.Limestone })
end

-- A four-panel front door with raised, moulded panels, a brass knob, letter
-- plate and number, a reeded door case and a fanlight over the top.
local function panelDoor(parent: Instance, cx: number, wz: number, w: number, h: number, colour: Color3, index: number)
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(cx + x, y, wz + z)
	end
	local base = -0.1
	local cy = base + h / 2
	solid(parent, { Name = "DoorReveal", Size = Vector3.new(w + 0.3, h + 2.2, 0.06), CFrame = at(0, base + (h + 2.2) / 2, 0.03), Color = Color3.fromRGB(35, 33, 32) })
	solid(parent, { Name = "Door", Size = Vector3.new(w, h, 0.18), CFrame = at(0, cy, 0.12), Color = colour, Material = Enum.Material.Wood })
	local pw, ph = w * 0.32, h * 0.3
	for _, px in { -w * 0.22, w * 0.22 } do
		for _, py in { h * 0.2, -h * 0.18 } do
			solid(parent, { Name = "DoorPanelMould", Size = Vector3.new(pw + 0.12, ph + 0.12, 0.06), CFrame = at(px, cy + py, 0.23), Color = colour:Lerp(Color3.new(0, 0, 0), 0.25), Material = Enum.Material.Wood })
			solid(parent, { Name = "DoorPanel", Size = Vector3.new(pw - 0.1, ph - 0.1, 0.1), CFrame = at(px, cy + py, 0.26), Color = colour:Lerp(Color3.new(1, 1, 1), 0.06), Material = Enum.Material.Wood })
		end
	end
	local brass = Color3.fromRGB(205, 165, 70)
	solid(parent, { Name = "DoorKnob", shape = "Ball", Size = Vector3.new(0.3, 0.3, 0.3), CFrame = at(w * 0.36, cy - 0.2, 0.32), Color = brass, Material = Enum.Material.Metal, Reflectance = 0.2 })
	solid(parent, { Name = "LetterPlate", Size = Vector3.new(0.9, 0.22, 0.06), CFrame = at(0, cy - 0.05, 0.24), Color = brass, Material = Enum.Material.Metal, Reflectance = 0.2 })
	local number = solid(parent, { Name = "DoorNumber", Size = Vector3.new(0.5, 0.5, 0.05), CFrame = at(0, cy + h * 0.42, 0.24), Color = colour })
	Build.label(number, Enum.NormalId.Back, tostring(index), brass)
	-- fanlight: glass over the door with radiating bars
	local fy = base + h + 0.55
	local fan = solid(parent, { Name = "Fanlight", Size = Vector3.new(w, 0.9, 0.06), CFrame = at(0, fy, 0.15), Color = Color3.fromRGB(80, 110, 135), Material = Enum.Material.Glass, Transparency = 0.4 })
	CollectionService:AddTag(fan, "NightGlow")
	for k = -2, 2 do
		solid(parent, { Name = "FanBar", Size = Vector3.new(0.07, 0.9, 0.08), CFrame = at(k * w / 6, fy, 0.2) * CFrame.Angles(0, 0, -k * 0.3), Color = Color3.fromRGB(250, 250, 245) })
	end
	solid(parent, { Name = "Transom", Size = Vector3.new(w + 0.1, 0.2, 0.24), CFrame = at(0, base + h + 0.1, 0.18), Color = Color3.fromRGB(250, 250, 245) })
	-- door case: pilasters with a cornice hood on top
	for side = -1, 1, 2 do
		solid(parent, { Name = "Pilaster", Size = Vector3.new(0.5, h + 1.2, 0.36), CFrame = at(side * (w / 2 + 0.3), base + (h + 1.2) / 2, 0.18), Color = STONE, Material = Enum.Material.Limestone })
		solid(parent, { Name = "PilasterReed", Size = Vector3.new(0.12, h + 0.6, 0.42), CFrame = at(side * (w / 2 + 0.3), base + (h + 0.6) / 2 + 0.1, 0.2), Color = STONE:Lerp(Color3.new(0, 0, 0), 0.08), Material = Enum.Material.Limestone })
		solid(parent, { Name = "PilasterBase", Size = Vector3.new(0.7, 0.5, 0.5), CFrame = at(side * (w / 2 + 0.3), base + 0.25, 0.25), Color = STONE, Material = Enum.Material.Limestone })
	end
	solid(parent, { Name = "DoorHood", Size = Vector3.new(w + 1.8, 0.35, 0.9), CFrame = at(0, base + h + 1.35, 0.45), Color = STONE, Material = Enum.Material.Limestone })
	solid(parent, { Name = "DoorHood", Size = Vector3.new(w + 1.5, 0.25, 0.7), CFrame = at(0, base + h + 1.1, 0.35), Color = STONE:Lerp(Color3.new(0, 0, 0), 0.06), Material = Enum.Material.Limestone })
end

-- A stepped cornice along the eaves (three mouldings, each further out),
-- with a fascia board and a half-round cast-iron gutter on brackets.
local function cornice(parent: Instance, x: number, w: number, top: number, wz: number, colour: Color3)
	local steps = { { 0.35, 0.3, 0.2 }, { 0.3, 0.55, 0.45 }, { 0.4, 0.85, 0.7 } }
	local y = top - 1.3
	for i, st in steps do
		local hgt, depth = st[1], st[2]
		solid(parent, { Name = "Cornice", Size = Vector3.new(w, hgt, depth), CFrame = CFrame.new(x, y + hgt / 2, wz + depth / 2), Color = colour:Lerp(Color3.new(0, 0, 0), (3 - i) * 0.04), Material = Enum.Material.Limestone })
		y += hgt
	end
	solid(parent, { Name = "Fascia", Size = Vector3.new(w, 0.5, 0.12), CFrame = CFrame.new(x, top - 0.1, wz + 0.95), Color = Color3.fromRGB(250, 250, 245), Material = Enum.Material.Wood })
	solid(parent, {
		Name = "Gutter",
		shape = "Cylinder",
		Size = Vector3.new(w, 0.5, 0.5),
		CFrame = CFrame.new(x, top - 0.3, wz + 1.25),
		Color = Color3.fromRGB(40, 40, 45),
		Material = Enum.Material.Metal,
	})
end

-- Raised party wall between two terraced houses: it follows the roof up to
-- the ridge and is finished with stone coping, like real terraces.
local function partyWall(parent: Instance, x: number, cz: number, top: number, d: number, rise: number, colour: Color3)
	for side = -1, 1, 2 do
		solid(parent, {
			Name = "PartyWall",
			shape = "Wedge",
			Size = Vector3.new(0.7, rise + 0.5, d / 2 + 0.5),
			CFrame = CFrame.new(x, top + (rise + 0.5) / 2, cz + side * (d / 4 + 0.25)) * CFrame.Angles(0, if side == 1 then math.pi else 0, 0),
			Color = colour,
			Material = Enum.Material.Brick,
		})
		local slope = math.atan2(rise, d / 2)
		local len = math.sqrt(rise * rise + (d / 2) ^ 2)
		solid(parent, {
			Name = "PartyCoping",
			Size = Vector3.new(1, 0.3, len + 0.6),
			CFrame = CFrame.new(x, top + rise / 2 + 0.6, cz + side * d / 4) * CFrame.Angles(side * slope, 0, 0),
			Color = STONE,
			Material = Enum.Material.Limestone,
		})
	end
end

-- Stone quoins up a corner: alternating long and short blocks.
local function quoins(parent: Instance, x: number, side: number, wz: number, top: number)
	local y = 0.6
	local k = 0
	while y + 1.2 < top - 1.4 do
		local long = k % 2 == 0
		local bw = if long then 1.8 else 1.1
		solid(parent, { Name = "Quoin", Size = Vector3.new(bw, 1.05, 0.22), CFrame = CFrame.new(x - side * bw / 2, y + 0.55, wz + 0.11), Color = STONE, Material = Enum.Material.Limestone })
		y += 1.2
		k += 1
	end
end

local function house(parent: Instance, x: number, w: number, r: Random, index: number)
	local z = -100 -- front face at about z = -89
	local d = 22
	local storeys = r:NextInteger(2, 3)
	local h = storeys * 7 + 1
	local colour = PASTELS[(index % #PASTELS) + 1]
	local frontZ = z + d / 2
	local body = solid(parent, {
		Name = "House",
		Size = Vector3.new(w, h, d),
		CFrame = CFrame.new(x, h / 2 - 0.5, z),
		Color = colour,
		Material = Enum.Material.Plaster,
	})
	body.CastShadow = true
	-- painted render over the walls, tinted the house's colour
	Build.texture(body, "render", 10, 10, nil, colour)
	Build.grime(body, nil, 0.35)
	-- a rusticated stone plinth along the bottom, a string course at the
	-- first floor, quoins on some corners and a drainpipe with brackets
	solid(parent, { Name = "Plinth", Size = Vector3.new(w + 0.1, 1.2, 0.4), CFrame = CFrame.new(x, 0.1, frontZ + 0.2), Color = STONE:Lerp(Color3.new(0, 0, 0), 0.12), Material = Enum.Material.Limestone })
	solid(parent, { Name = "PlinthCap", Size = Vector3.new(w + 0.1, 0.2, 0.55), CFrame = CFrame.new(x, 0.75, frontZ + 0.27), Color = STONE, Material = Enum.Material.Limestone })
	solid(parent, { Name = "StringCourse", Size = Vector3.new(w + 0.05, 0.45, 0.35), CFrame = CFrame.new(x, 7.1, frontZ + 0.17), Color = STONE, Material = Enum.Material.Limestone })
	solid(parent, { Name = "StringCourse", Size = Vector3.new(w + 0.05, 0.15, 0.5), CFrame = CFrame.new(x, 7.4, frontZ + 0.25), Color = STONE:Lerp(Color3.new(1, 1, 1), 0.2), Material = Enum.Material.Limestone })
	if index % 3 == 1 then
		quoins(parent, x - w / 2, -1, frontZ, h)
		quoins(parent, x + w / 2, 1, frontZ, h)
	end
	solid(parent, {
		Name = "Drainpipe",
		shape = "Cylinder",
		Size = Vector3.new(h, 0.35, 0.35),
		CFrame = CFrame.new(x + w / 2 - 0.5, h / 2 - 0.4, frontZ + 0.45) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(45, 45, 50),
		Material = Enum.Material.Metal,
	})
	for by = 2, h - 2, 4 do
		solid(parent, { Name = "PipeBracket", Size = Vector3.new(0.5, 0.15, 0.45), CFrame = CFrame.new(x + w / 2 - 0.5, by, frontZ + 0.25), Color = Color3.fromRGB(45, 45, 50), Material = Enum.Material.Metal })
	end
	solid(parent, { Name = "Hopper", Size = Vector3.new(0.8, 0.7, 0.8), CFrame = CFrame.new(x + w / 2 - 0.5, h - 1, frontZ + 0.6), Color = Color3.fromRGB(45, 45, 50), Material = Enum.Material.Metal })
	-- moulded stone cornice, fascia and gutter at the eaves; a plain gutter
	-- at the back
	cornice(parent, x, w, h, frontZ, STONE)
	solid(parent, { Name = "Gutter", shape = "Cylinder", Size = Vector3.new(w, 0.5, 0.5), CFrame = CFrame.new(x, h - 0.4, z - d / 2 - 0.45), Color = Color3.fromRGB(40, 40, 45), Material = Enum.Material.Metal })
	local roofColour = ROOFS[(index % #ROOFS) + 1]
	local rise = r:NextNumber(5, 7)
	roof(parent, x, z, h - 0.1, w, d, rise, roofColour, if index % 2 == 0 then "slate" else "roof_tiles")
	-- the party wall up through the roof on this house's west side
	partyWall(parent, x - w / 2, z, h - 0.1, d, rise, Color3.fromRGB(165, 85, 65))
	-- chimney with a stone cap and two pots
	local chimney = solid(parent, {
		Name = "Chimney",
		Size = Vector3.new(2.2, 5, 2.2),
		CFrame = CFrame.new(x + (r:NextNumber() - 0.5) * (w - 5), h + 3.5, z - 3),
		Color = Color3.fromRGB(165, 85, 65),
		Material = Enum.Material.Brick,
	})
	Build.texture(chimney, "brick", 3, 3, nil, Color3.fromRGB(235, 200, 190))
	local cap = chimney.Position + Vector3.new(0, 2.7, 0)
	-- oversailing brick courses under a stone cap, and tapered clay pots
	solid(parent, { Name = "ChimneyOversail", Size = Vector3.new(2.6, 0.35, 2.6), CFrame = CFrame.new(cap - Vector3.new(0, 0.7, 0)), Color = Color3.fromRGB(165, 85, 65), Material = Enum.Material.Brick })
	solid(parent, { Name = "ChimneyOversail", Size = Vector3.new(2.9, 0.3, 2.9), CFrame = CFrame.new(cap - Vector3.new(0, 0.38, 0)), Color = Color3.fromRGB(165, 85, 65), Material = Enum.Material.Brick })
	solid(parent, { Name = "ChimneyCap", Size = Vector3.new(3.1, 0.35, 3.1), CFrame = CFrame.new(cap), Color = STONE, Material = Enum.Material.Concrete })
	solid(parent, { Name = "Flaunching", Size = Vector3.new(2.4, 0.3, 1.6), CFrame = CFrame.new(cap + Vector3.new(0, 0.3, 0)), Color = Color3.fromRGB(150, 145, 140), Material = Enum.Material.Concrete })
	local potColour = Color3.fromRGB(185, 105, 75)
	for k = -1, 1, 2 do
		local pot = cap + Vector3.new(k * 0.6, 0, 0)
		solid(parent, { Name = "ChimneyPot", shape = "Cylinder", Size = Vector3.new(1.2, 0.7, 0.7), CFrame = CFrame.new(pot + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = potColour, Material = Enum.Material.Concrete })
		solid(parent, { Name = "ChimneyPot", shape = "Cylinder", Size = Vector3.new(0.5, 0.55, 0.55), CFrame = CFrame.new(pot + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = potColour, Material = Enum.Material.Concrete })
		solid(parent, { Name = "PotRim", shape = "Cylinder", Size = Vector3.new(0.18, 0.72, 0.72), CFrame = CFrame.new(pot + Vector3.new(0, 1.9, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = potColour:Lerp(Color3.new(0, 0, 0), 0.25), Material = Enum.Material.Concrete })
	end
	-- a wisp of smoke from some chimneys (Roblox's built-in Smoke: no images)
	if index % 4 == 1 then
		local puff = Instance.new("Smoke")
		puff.Color = Color3.fromRGB(235, 235, 235)
		puff.Opacity = 0.06
		puff.RiseVelocity = 2.5
		puff.Size = 1.2
		puff.TimeScale = 0.6
		puff.Parent = chimney
	end
	-- windows: a bay window downstairs, sash windows above
	local glass = Color3.fromRGB(70, 110, 150)
	local frame = Color3.fromRGB(250, 250, 245)
	local shop = SHOPS[(index * 7 % #SHOPS) + 1]
	local isShop = index % 3 == 0
	if isShop then
		-- shop front: big window, awning and a sign
		local shopWindow = solid(parent, { Name = "ShopWindow", Size = Vector3.new(w - 6, 4.2, 0.3), CFrame = CFrame.new(x - 1.5, 2.8, frontZ + 0.1), Color = glass, Material = Enum.Material.Glass, Transparency = 0.15 })
		CollectionService:AddTag(shopWindow, "NightGlow")
		local shopDoor = solid(parent, { Name = "Door", Size = Vector3.new(2.6, 5.6, 0.3), CFrame = CFrame.new(x + w / 2 - 2.6, 2.3, frontZ + 0.1), Color = shop.colour })
		local paint = Build.decal(shopDoor, "front_door", Enum.NormalId.Back)
		if paint then
			paint.Color3 = shop.colour
		end
		solid(parent, { Name = "Stallboard", Size = Vector3.new(w - 6, 0.9, 0.4), CFrame = CFrame.new(x - 1.5, 0.25, frontZ + 0.15), Color = shop.colour:Lerp(Color3.new(0, 0, 0), 0.3) })
		solid(parent, {
			Name = "Awning",
			shape = "Wedge",
			-- fits between the pilasters, slopes down and out over the pavement
			Size = Vector3.new(w - 2.4, 1.4, 2.6),
			CFrame = CFrame.new(x, 5.9, frontZ + 1.3) * CFrame.Angles(0, math.pi, 0),
			Color = shop.colour,
		})
		-- a proper Victorian shop front: pilasters with corbels each side,
		-- a cornice over the fascia and mullions in the window
		for side = -1, 1, 2 do
			local px = x + side * (w / 2 - 0.6)
			solid(parent, { Name = "ShopPilaster", Size = Vector3.new(0.9, 6.8, 0.5), CFrame = CFrame.new(px, 3.3, frontZ + 0.25), Color = shop.colour:Lerp(Color3.new(0, 0, 0), 0.35), Material = Enum.Material.Wood })
			solid(parent, { Name = "ShopCorbel", Size = Vector3.new(1.1, 1.6, 0.8), CFrame = CFrame.new(px, 7.6, frontZ + 0.4), Color = shop.colour:Lerp(Color3.new(0, 0, 0), 0.35), Material = Enum.Material.Wood })
		end
		solid(parent, { Name = "ShopCornice", Size = Vector3.new(w - 0.2, 0.35, 0.9), CFrame = CFrame.new(x, 8.55, frontZ + 0.45), Color = shop.colour:Lerp(Color3.new(0, 0, 0), 0.35), Material = Enum.Material.Wood })
		for k = -1, 1, 2 do
			solid(parent, { Name = "ShopMullion", Size = Vector3.new(0.18, 4.2, 0.25), CFrame = CFrame.new(x - 1.5 + k * (w - 6) / 6, 2.8, frontZ + 0.3), Color = shop.colour:Lerp(Color3.new(0, 0, 0), 0.35), Material = Enum.Material.Wood })
		end
		local sign = solid(parent, { Name = "ShopSign", Size = Vector3.new(w - 3, 1.6, 0.3), CFrame = CFrame.new(x, 7.6, frontZ + 0.2), Color = Color3.fromRGB(30, 40, 60) })
		Build.label(sign, Enum.NormalId.Back, shop.text, Color3.fromRGB(255, 230, 140))
		-- a chalkboard A-board out on the pavement
		local board = CFrame.new(x - w / 4, 0, frontZ + 3.2)
		for side = -1, 1, 2 do
			local face = trimPart(parent, {
				Name = "ABoard",
				Size = Vector3.new(2, 3, 0.15),
				CFrame = board * CFrame.new(0, 1.45, side * 0.4) * CFrame.Angles(-side * 0.26, 0, 0), -- leaning in to meet at the top
				Color = Color3.fromRGB(40, 45, 45),
			})
			if side == 1 then
				Build.label(face, Enum.NormalId.Back, "OPEN\nCome in!", Color3.fromRGB(250, 250, 240))
			end
		end
		trimPart(parent, { Name = "ABoardFrame", Size = Vector3.new(2.2, 0.2, 1), CFrame = board * CFrame.new(0, 2.78, 0), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood })
		hangingBasket(parent, Vector3.new(x - w / 2 + 2.1, 7.6, frontZ + 1), index) -- clear of the corbel
	else
		solid(parent, { Name = "Bay", Size = Vector3.new(6, 4.4, 1.6), CFrame = CFrame.new(x - w / 4, 2.6, frontZ + 0.8), Color = frame })
		local bayGlass = solid(parent, { Name = "BayGlass", Size = Vector3.new(5, 3.2, 1.7), CFrame = CFrame.new(x - w / 4, 2.8, frontZ + 0.85), Color = glass, Material = Enum.Material.Glass, Transparency = 0.1 })
		CollectionService:AddTag(bayGlass, "NightGlow")
		-- bay: stone mullions and a transom over the glass
		for mx = -1, 1, 2 do
			solid(parent, { Name = "BayMullion", Size = Vector3.new(0.35, 3.4, 0.3), CFrame = CFrame.new(x - w / 4 + mx * 1.4, 2.8, frontZ + 1.68), Color = frame })
		end
		solid(parent, { Name = "BayTransom", Size = Vector3.new(5, 0.25, 0.3), CFrame = CFrame.new(x - w / 4, 3.7, frontZ + 1.68), Color = frame })
		local doorColour = DOOR_COLOURS[(index % #DOOR_COLOURS) + 1]
		panelDoor(parent, x + w / 4, frontZ, 2.6, 5.6, doorColour, index)
		solid(parent, { Name = "BayRoof", Size = Vector3.new(6.4, 0.4, 2), CFrame = CFrame.new(x - w / 4, 5, frontZ + 0.9), Color = Color3.fromRGB(60, 62, 70), Material = Enum.Material.Metal })
		solid(parent, { Name = "BayRoofEdge", Size = Vector3.new(6.6, 0.25, 0.25), CFrame = CFrame.new(x - w / 4, 4.75, frontZ + 1.95), Color = frame })
		solid(parent, { Name = "BaySill", Size = Vector3.new(6.4, 0.3, 2), CFrame = CFrame.new(x - w / 4, 0.45, frontZ + 0.9), Color = STONE })
		solid(parent, { Name = "DoorStep", Size = Vector3.new(3.4, 0.4, 1.2), CFrame = CFrame.new(x + w / 4, -0.3, frontZ + 0.6), Color = Color3.fromRGB(200, 200, 195) })
		if index % 2 == 0 then
			hangingBasket(parent, Vector3.new(x + w / 4 + 2.6, 5.6, frontZ + 0.9), index)
		end
	end
	for storey = 1, storeys - 1 do
		local y = storey * 7 + 3
		for k = -1, 1, 2 do
			local wx = x + k * w / 4
			sashWindow(parent, wx, y, frontZ, 1, 2.8, 4.2, frame, index + k)
			-- window boxes on some first floors
			if storey == 1 and (index + k) % 3 == 0 then
				solid(parent, { Name = "WindowBox", Size = Vector3.new(3.2, 0.7, 0.8), CFrame = CFrame.new(wx, y - 1.85, frontZ + 0.55), Color = Color3.fromRGB(110, 75, 50), Material = Enum.Material.Wood })
				for f = -1, 1 do
					solid(parent, {
						Name = "Flower",
						shape = "Ball",
						Size = Vector3.new(0.7, 0.7, 0.7),
						CFrame = CFrame.new(wx + f * 0.9, y - 1.3, frontZ + 0.6),
						Color = if f == 0 then Color3.fromRGB(240, 90, 120) else Color3.fromRGB(255, 200, 60),
					})
				end
			end
		end
	end
	return h
end

-- `lo`..`hi` is the size range: 2 is about 8 m tall, like a real park tree.
local function tree(parent: Instance, at: Vector3, r: Random, lo: number, hi: number)
	local s = r:NextNumber(lo, hi)
	solid(parent, {
		Name = "Trunk",
		shape = "Cylinder",
		Size = Vector3.new(6 * s, 1.2 * s, 1.2 * s),
		CFrame = CFrame.new(at + Vector3.new(0, 3 * s, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(110, 80, 55),
		Material = Enum.Material.Wood,
	})
	local greens = { Color3.fromRGB(80, 160, 70), Color3.fromRGB(95, 175, 80), Color3.fromRGB(70, 145, 65) }
	for k = 1, 3 do
		local off = Vector3.new(r:NextNumber(-1.6, 1.6), 0, r:NextNumber(-1, 1)) * s
		solid(parent, {
			Name = "Leaves",
			shape = "Ball",
			Size = Vector3.new(6, 5.5, 6) * s * r:NextNumber(0.8, 1.1),
			CFrame = CFrame.new(at + Vector3.new(0, (6.5 + k * 0.9) * s, 0) + off),
			Color = greens[k],
			Material = Enum.Material.Grass,
		})
	end
end

-- Rugged chalk cliffs with a grassy top (replaces a single plain block).
function Town.cliff(parent: Instance, centre: Vector3, width: number, r: Random)
	local chalk = { Color3.fromRGB(238, 236, 224), Color3.fromRGB(226, 222, 206), Color3.fromRGB(214, 210, 196) }
	local chunks = math.floor(width / 18)
	for k = 0, chunks do
		local x = centre.X - width / 2 + k * (width / chunks) + r:NextNumber(-4, 4)
		local h = r:NextNumber(47, 54) -- rock tops at y 32..39, under the plateau
		local depth = r:NextNumber(60, 74)
		solid(parent, {
			Name = "CliffRock",
			-- down to the sea bed (y -15), so the cliff stands on something
			Size = Vector3.new(r:NextNumber(20, 30), h, depth),
			CFrame = CFrame.new(x, h / 2 - 15, centre.Z + r:NextNumber(-5, 5)) * CFrame.Angles(math.rad(r:NextNumber(-4, 4)), math.rad(r:NextNumber(-12, 12)), math.rad(r:NextNumber(-3, 3))),
			Color = chalk[r:NextInteger(1, #chalk)],
			Material = Enum.Material.Limestone,
		})
		-- fallen rocks at the foot
		if k % 2 == 0 then
			solid(parent, {
				Name = "Boulder",
				shape = "Ball",
				Size = Vector3.new(6, 4, 5) * r:NextNumber(0.7, 1.4),
				CFrame = CFrame.new(x + r:NextNumber(-6, 6), -2, centre.Z - depth / 2 - r:NextNumber(0, 4)),
				Color = Color3.fromRGB(170, 165, 155),
				Material = Enum.Material.Slate,
			})
		end
	end
	-- one flat grassy top at y = 39 (the lighthouse stands on it)
	local clifftop = solid(parent, {
		Name = "CliffTop",
		CanCollide = true, -- you can walk up here (the cliff walk)
		Size = Vector3.new(width + 20, 3, 74),
		CFrame = CFrame.new(centre.X, 37.5, centre.Z),
		Color = Color3.fromRGB(105, 180, 85),
		Material = Enum.Material.Grass,
	})
	local cliffhill = solid(parent, {
		Name = "CliffHill",
		CanCollide = true, -- you can walk up here (the cliff walk)
		shape = "Ball",
		Size = Vector3.new(width * 0.6, 30, 60),
		CFrame = CFrame.new(centre.X, 40, centre.Z + 18),
		Color = Color3.fromRGB(95, 172, 78),
		Material = Enum.Material.Grass,
	})
	clifftop.CanQuery = true
	cliffhill.CanQuery = true
end

-- Zebra crossings over the back street: white stripes, give-way lines,
-- zig-zags and a flashing Belisha beacon at each end. The client's Traffic
-- makes cars stop for anyone on (or about to step onto) one.
Town.CrossingWidth = 8 -- about 2.7 m, like a real zebra
Town.RoadZ = { -79.2, -40.8 } -- kerb to kerb

local function zebra(folder: Instance, cx: number)
	local white = Color3.fromRGB(250, 250, 245)
	local w = Town.CrossingWidth
	local marker = solid(folder, {
		Name = "ZebraCrossing",
		Size = Vector3.new(w, 0.04, Town.RoadZ[2] - Town.RoadZ[1]),
		CFrame = CFrame.new(cx, 0.01, (Town.RoadZ[1] + Town.RoadZ[2]) / 2),
		Color = Color3.fromRGB(60, 60, 66),
		CastShadow = false,
		CanCollide = false,
		CanQuery = false,
	})
	marker.Transparency = 1
	CollectionService:AddTag(marker, "ZebraCrossing")
	for z = Town.RoadZ[1] + 1, Town.RoadZ[2] - 1, 2 do
		solid(folder, { Name = "ZebraStripe", Size = Vector3.new(w, 0.05, 1), CFrame = CFrame.new(cx, 0.025, z), Color = white, CastShadow = false })
	end
	-- give-way lines either side, and zig-zags along the kerbs
	for _, side in { -1, 1 } do
		solid(folder, { Name = "GiveWay", Size = Vector3.new(0.4, 0.05, Town.RoadZ[2] - Town.RoadZ[1] - 2), CFrame = CFrame.new(cx + side * (w / 2 + 1.5), 0.025, -60), Color = white, CastShadow = false })
		for _, z in { Town.RoadZ[1] + 1.2, Town.RoadZ[2] - 1.2 } do
			for k = 0, 5 do
				local x = cx + side * (w / 2 + 3 + k * 2)
				solid(folder, {
					Name = "ZigZag",
					Size = Vector3.new(2.2, 0.05, 0.3),
					CFrame = CFrame.new(x, 0.025, z) * CFrame.Angles(0, if k % 2 == 0 then 0.35 else -0.35, 0),
					Color = Color3.fromRGB(245, 245, 240),
					CastShadow = false,
				})
			end
		end
	end
	-- Belisha beacons: striped poles with amber globes, on both pavements
	for _, z in { Town.RoadZ[1] - 1.6, Town.RoadZ[2] + 1.4 } do
		for _, side in { -1, 1 } do
			local x = cx + side * (w / 2 + 0.6)
			for k = 0, 9 do -- about 2.7 m tall, like a real Belisha beacon
				solid(folder, {
					Name = "BeaconPole",
					shape = "Cylinder",
					Size = Vector3.new(0.8, 0.4, 0.4),
					CFrame = CFrame.new(x, 0.4 + k * 0.8, z) * CFrame.Angles(0, 0, math.pi / 2),
					Color = if k % 2 == 0 then Color3.fromRGB(30, 30, 32) else white,
				})
			end
			local globe = solid(folder, {
				Name = "Beacon",
				shape = "Ball",
				Size = Vector3.new(1.3, 1.3, 1.3),
				CFrame = CFrame.new(x, 8.6, z),
				Color = Color3.fromRGB(255, 160, 30),
				Material = Enum.Material.Neon,
			})
			CollectionService:AddTag(globe, "Beacon")
		end
	end
end

-- Street furniture on the far pavement (all behind the town wall, so purely
-- something to look at): Victorian lamps that light up at night, bins, a post
-- box, a phone box and a bus shelter.
local IRON = Color3.fromRGB(35, 45, 50)

local function streetLamp(parent: Instance, x: number, z: number)
	solid(parent, { Name = "LampBase", shape = "Cylinder", Size = Vector3.new(1.4, 1, 1), CFrame = CFrame.new(x, 0.7, z) * CFrame.Angles(0, 0, math.pi / 2), Color = IRON, Material = Enum.Material.Metal })
	solid(parent, { Name = "LampPost", shape = "Cylinder", Size = Vector3.new(14, 0.5, 0.5), CFrame = CFrame.new(x, 7.5, z) * CFrame.Angles(0, 0, math.pi / 2), Color = IRON, Material = Enum.Material.Metal })
	solid(parent, { Name = "LampArm", Size = Vector3.new(0.3, 0.3, 1.8), CFrame = CFrame.new(x, 14.2, z + 0.8), Color = IRON, Material = Enum.Material.Metal })
	local lantern = solid(parent, {
		Name = "Lantern",
		Size = Vector3.new(1, 1.3, 1),
		CFrame = CFrame.new(x, 13.6, z + 1.6),
		Color = Color3.fromRGB(255, 240, 200),
		Material = Enum.Material.Neon,
	})
	solid(parent, { Name = "LanternCap", shape = "Wedge", Size = Vector3.new(1.4, 0.5, 1.4), CFrame = CFrame.new(x, 14.5, z + 1.6), Color = IRON, Material = Enum.Material.Metal })
	local glow = Instance.new("PointLight")
	glow.Range = 16
	glow.Brightness = 1.4
	glow.Color = Color3.fromRGB(255, 215, 150)
	glow.Shadows = false
	glow.Enabled = false
	glow.Parent = lantern
	CollectionService:AddTag(glow, "NightLight")
end

local function litterBin(parent: Instance, x: number, z: number)
	local green = Color3.fromRGB(40, 80, 60)
	solid(parent, { Name = "Bin", shape = "Cylinder", Size = Vector3.new(2.4, 1.5, 1.5), CFrame = CFrame.new(x, 1.2, z) * CFrame.Angles(0, 0, math.pi / 2), Color = green, Material = Enum.Material.Metal })
	solid(parent, { Name = "BinBand", shape = "Cylinder", Size = Vector3.new(0.25, 1.6, 1.6), CFrame = CFrame.new(x, 2, z) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(200, 170, 60), Material = Enum.Material.Metal })
end

local function postBox(parent: Instance, x: number, z: number)
	local red = Color3.fromRGB(200, 30, 35)
	solid(parent, { Name = "PostBox", shape = "Cylinder", Size = Vector3.new(4, 1.6, 1.6), CFrame = CFrame.new(x, 1.8, z) * CFrame.Angles(0, 0, math.pi / 2), Color = red })
	solid(parent, { Name = "PostBoxCap", shape = "Ball", Size = Vector3.new(1.75, 1.75, 1.75), CFrame = CFrame.new(x, 3.8, z), Color = red })
	solid(parent, { Name = "PostSlot", Size = Vector3.new(0.9, 0.15, 0.1), CFrame = CFrame.new(x, 3, z + 0.8), Color = Color3.fromRGB(20, 20, 20) })
end

local function busShelter(parent: Instance, x: number, z: number)
	local frame = Color3.fromRGB(40, 60, 70)
	for _, dx in { -4, 4 } do
		solid(parent, { Name = "ShelterPost", Size = Vector3.new(0.3, 7, 0.3), CFrame = CFrame.new(x + dx, 3.5, z + 1.2), Color = frame, Material = Enum.Material.Metal })
		solid(parent, { Name = "ShelterPost", Size = Vector3.new(0.3, 7, 0.3), CFrame = CFrame.new(x + dx, 3.5, z - 1.2), Color = frame, Material = Enum.Material.Metal })
	end
	solid(parent, { Name = "ShelterRoof", Size = Vector3.new(8.8, 0.3, 3.2), CFrame = CFrame.new(x, 7.1, z), Color = frame, Material = Enum.Material.Metal })
	solid(parent, { Name = "ShelterBack", Size = Vector3.new(8, 5.4, 0.1), CFrame = CFrame.new(x, 3.6, z - 1.2), Color = Color3.fromRGB(210, 230, 240), Material = Enum.Material.Glass, Transparency = 0.5 })
	solid(parent, { Name = "ShelterSeat", Size = Vector3.new(5, 0.3, 0.9), CFrame = CFrame.new(x, 1.8, z - 0.7), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood })
	for _, dx in { -2.2, 2.2 } do
		solid(parent, { Name = "ShelterSeatLeg", Size = Vector3.new(0.2, 1.65, 0.2), CFrame = CFrame.new(x + dx, 0.82, z - 0.45), Color = frame, Material = Enum.Material.Metal })
	end
	local pole = solid(parent, { Name = "BusStopPole", Size = Vector3.new(0.25, 8, 0.25), CFrame = CFrame.new(x + 5.4, 4, z + 1.3), Color = Color3.fromRGB(150, 150, 150), Material = Enum.Material.Metal })
	CollectionService:AddTag(pole, "BusStop") -- the bus pulls up here (client/Traffic)
	local sign = solid(parent, { Name = "BusStopSign", shape = "Cylinder", Size = Vector3.new(0.15, 1.8, 1.8), CFrame = CFrame.new(x + 5.4, 8.4, z + 1.3) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(240, 240, 240) })
	Build.label(sign, Enum.NormalId.Right, "BUS", Color3.fromRGB(200, 30, 35))
	Build.label(sign, Enum.NormalId.Left, "BUS", Color3.fromRGB(200, 30, 35))
end

local function hedge(parent: Instance, cf: CFrame, length: number, height: number)
	local h = solid(parent, {
		Name = "Hedge",
		Size = Vector3.new(length, height, 2),
		CFrame = cf * CFrame.new(0, height / 2, 0),
		Color = Color3.fromRGB(70, 130, 60),
		Material = Enum.Material.Grass,
	})
	Build.texture(h, "hedge", 4, 4, Build.ALL_FACES, Color3.fromRGB(150, 210, 130))
	return h
end

local FLOWERS = { Color3.fromRGB(240, 80, 110), Color3.fromRGB(255, 205, 60), Color3.fromRGB(170, 110, 230), Color3.fromRGB(255, 255, 250), Color3.fromRGB(255, 140, 60) }

local function flowerBed(parent: Instance, at: Vector3, w: number, d: number, r: Random)
	solid(parent, { Name = "FlowerBedEdge", Size = Vector3.new(w + 0.6, 0.5, d + 0.6), CFrame = CFrame.new(at + Vector3.new(0, 0.05, 0)), Color = Color3.fromRGB(205, 200, 185), Material = Enum.Material.Concrete })
	solid(parent, { Name = "FlowerBed", Size = Vector3.new(w, 0.55, d), CFrame = CFrame.new(at + Vector3.new(0, 0.1, 0)), Color = Color3.fromRGB(95, 65, 45), Material = Enum.Material.Ground })
	for _ = 1, math.floor(w * d / 3) do
		solid(parent, {
			Name = "Flower",
			shape = "Ball",
			Size = Vector3.new(0.8, 0.8, 0.8),
			CFrame = CFrame.new(at + Vector3.new(r:NextNumber(-w / 2 + 0.5, w / 2 - 0.5), 0.6, r:NextNumber(-d / 2 + 0.5, d / 2 - 0.5))),
			Color = FLOWERS[r:NextInteger(1, #FLOWERS)],
		})
	end
end

-- An ironwork bandstand with a striped roof (about 7.5 m across, posts
-- about 3.3 m).
local function bandstand(parent: Instance, at: Vector3)
	local teal = Color3.fromRGB(40, 150, 140)
	solid(parent, { CanCollide = true, Name = "BandstandBase", shape = "Cylinder", Size = Vector3.new(1.4, 22, 22), CFrame = CFrame.new(at + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(225, 220, 205), Material = Enum.Material.Concrete })
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		local off = Vector3.new(math.cos(a) * 9.9, 0, math.sin(a) * 9.9)
		solid(parent, { CanCollide = true, Name = "BandstandPost", shape = "Cylinder", Size = Vector3.new(9.6, 0.5, 0.5), CFrame = CFrame.new(at + off + Vector3.new(0, 6, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.new(1, 1, 1), Material = Enum.Material.Metal })
	end
	solid(parent, { Name = "BandstandRail", shape = "Cylinder", Size = Vector3.new(0.3, 20, 20), CFrame = CFrame.new(at + Vector3.new(0, 4.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.new(1, 1, 1), Transparency = 0.5 })
	for k = 0, 3 do
		local size = 24 - k * 6
		solid(parent, {
			Name = "BandstandRoof",
			shape = "Cylinder",
			Size = Vector3.new(1, size, size),
			CFrame = CFrame.new(at + Vector3.new(0, 11.3 + k * 0.9, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = if k % 2 == 0 then teal else Color3.new(1, 1, 1),
			Material = Enum.Material.Metal,
		})
	end
	solid(parent, { Name = "BandstandFinial", shape = "Ball", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(at + Vector3.new(0, 15.1, 0)), Color = Color3.fromRGB(255, 200, 50), Material = Enum.Material.Metal })
end

-- The back of a terraced house and its garden: windows, a back door, a
-- drainpipe, sometimes a single-storey kitchen extension; then a fenced
-- lawn with a path, and a washing line, a shed, a bin or a little tree.
-- (The houses' backs face the fields: z = -111.)
local function backOf(parent: Instance, x: number, w: number, h: number, index: number)
	local r = Random.new(index * 31 + 7)
	local backZ = -111
	local frame = Color3.fromRGB(250, 250, 245)
	local storeys = math.floor((h - 1) / 7)
	local extension = index % 2 == 0
	-- upstairs windows
	for storey = 1, storeys - 1 do
		local y = storey * 7 + 3
		for k = -1, 1, 2 do
			local wx = x + k * w / 4
			local sash = solid(parent, { Name = "Sash", Size = Vector3.new(3, 4.4, 0.3), CFrame = CFrame.new(wx, y, backZ - 0.1), Color = frame })
			Build.decal(sash, "sash_window", Enum.NormalId.Front)
			solid(parent, { Name = "Sill", Size = Vector3.new(3.6, 0.3, 0.7), CFrame = CFrame.new(wx, y - 2.35, backZ - 0.3), Color = STONE })
		end
	end
	solid(parent, {
		Name = "Drainpipe",
		shape = "Cylinder",
		Size = Vector3.new(h, 0.35, 0.35),
		CFrame = CFrame.new(x - w / 2 + 0.5, h / 2 - 0.4, backZ - 0.45) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(45, 45, 50),
	})
	local doorX = x + w / 4
	if extension then
		-- a kitchen extension with a sloping roof, its own door and window
		local ew, ed, eh = math.floor(w * 0.5), 6, 7
		local ex = x + w / 2 - ew / 2
		local ext = solid(parent, { Name = "Extension", Size = Vector3.new(ew, eh, ed), CFrame = CFrame.new(ex, eh / 2 - 0.5, backZ - ed / 2), Color = Color3.fromRGB(175, 95, 75), Material = Enum.Material.Brick })
		Build.texture(ext, "brick", 4, 4, nil, Color3.fromRGB(235, 195, 185))
		Build.grime(ext, nil, 0.3)
		solid(parent, { Name = "ExtensionRoof", shape = "Wedge", Size = Vector3.new(ew + 0.6, 1.6, ed + 0.6), CFrame = CFrame.new(ex, eh + 0.3, backZ - ed / 2) * CFrame.Angles(0, math.pi, 0), Color = Color3.fromRGB(70, 72, 80), Material = Enum.Material.Slate })
		local win = solid(parent, { Name = "KitchenWindow", Size = Vector3.new(3, 2.4, 0.3), CFrame = CFrame.new(ex - ew / 4, 3.6, backZ - ed - 0.1), Color = Color3.fromRGB(70, 110, 150), Material = Enum.Material.Glass, Transparency = 0.1 })
		CollectionService:AddTag(win, "NightGlow")
		solid(parent, { Name = "WindowFrame", Size = Vector3.new(3.4, 2.8, 0.2), CFrame = CFrame.new(ex - ew / 4, 3.6, backZ - ed - 0.02), Color = frame })
		doorX = ex + ew / 4
		local door = solid(parent, { Name = "BackDoor", Size = Vector3.new(2.6, 5.8, 0.3), CFrame = CFrame.new(doorX, 2.4, backZ - ed - 0.1), Color = DOOR_COLOURS[(index % #DOOR_COLOURS) + 1] })
		Build.decal(door, "front_door", Enum.NormalId.Front)
	else
		local door = solid(parent, { Name = "BackDoor", Size = Vector3.new(2.6, 5.8, 0.3), CFrame = CFrame.new(doorX, 2.4, backZ - 0.1), Color = DOOR_COLOURS[(index % #DOOR_COLOURS) + 1] })
		Build.decal(door, "front_door", Enum.NormalId.Front)
		local win = solid(parent, { Name = "KitchenWindow", Size = Vector3.new(3.2, 2.6, 0.3), CFrame = CFrame.new(x - w / 4, 3.6, backZ - 0.1), Color = Color3.fromRGB(70, 110, 150), Material = Enum.Material.Glass, Transparency = 0.1 })
		CollectionService:AddTag(win, "NightGlow")
		solid(parent, { Name = "WindowFrame", Size = Vector3.new(3.6, 3, 0.2), CFrame = CFrame.new(x - w / 4, 3.6, backZ - 0.02), Color = frame })
	end
	-- the garden: a lawn behind a low fence, with a paved path to the door
	local g0, g1 = backZ, backZ - 15
	local lawn = solid(parent, { Name = "Lawn", Size = Vector3.new(w - 0.6, 0.1, g0 - g1), CFrame = CFrame.new(x, -0.05, (g0 + g1) / 2), Color = Color3.fromRGB(95, 165, 70), Material = Enum.Material.Grass, CastShadow = false })
	Build.texture(lawn, "grass", 6, 6, { Enum.NormalId.Top }, Color3.fromRGB(170, 225, 140))
	local pathZ0 = if extension then backZ - 6 else backZ
	local path = solid(parent, { Name = "GardenPath", Size = Vector3.new(2.4, 0.12, pathZ0 - g1), CFrame = CFrame.new(doorX, 0, (pathZ0 + g1) / 2), Color = Color3.fromRGB(200, 195, 185), Material = Enum.Material.Pavement, CastShadow = false })
	Build.texture(path, "paving", 2.4, 2.4, { Enum.NormalId.Top })
	local fence = Color3.fromRGB(140, 105, 75)
	local panel = solid(parent, { Name = "GardenFence", Size = Vector3.new(w, 4, 0.25), CFrame = CFrame.new(x, 1.9, g1), Color = fence, Material = Enum.Material.WoodPlanks })
	Build.texture(panel, "planks", 2, 4, { Enum.NormalId.Front, Enum.NormalId.Back }, Color3.fromRGB(200, 160, 120))
	local side = solid(parent, { Name = "GardenFence", Size = Vector3.new(0.25, 4, g0 - g1), CFrame = CFrame.new(x - w / 2 + 0.15, 1.9, (g0 + g1) / 2), Color = fence, Material = Enum.Material.WoodPlanks })
	Build.texture(side, "planks", 2, 4, { Enum.NormalId.Left, Enum.NormalId.Right }, Color3.fromRGB(200, 160, 120))
	-- something different in each garden
	local kind = index % 4
	local cx = x - w / 4
	if kind == 0 or kind == 2 then
		-- washing on the line (it sways in the breeze: client/Life)
		local a, b = Vector3.new(x - w / 2 + 2, 6.2, g1 + 5), Vector3.new(x + w / 2 - 2, 6.2, g1 + 5)
		for _, p in { a, b } do
			solid(parent, { Name = "LinePole", Size = Vector3.new(0.25, 6.4, 0.25), CFrame = CFrame.new(p.X, 3.1, p.Z), Color = Color3.fromRGB(180, 180, 185), Material = Enum.Material.Metal })
		end
		Build.rope(parent, { a, Vector3.new(x, 5.8, a.Z), b }, Color3.fromRGB(230, 230, 230))
		local clothes = { Color3.fromRGB(250, 250, 245), Color3.fromRGB(60, 120, 220), Color3.fromRGB(220, 60, 60), Color3.fromRGB(255, 205, 50), Color3.fromRGB(240, 150, 190), Color3.fromRGB(120, 200, 140), Color3.fromRGB(60, 60, 70) }
		for k = 0, 4 do
			local t = (k + 0.7) / 5.4
			local p = a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * 0.4, 0)
			local tall = r:NextNumber(1.2, 2.4)
			local item = solid(parent, { Name = "Washing", Size = Vector3.new(r:NextNumber(1, 1.8), tall, 0.08), CFrame = CFrame.new(p - Vector3.new(0, tall / 2, 0)), Color = clothes[r:NextInteger(1, #clothes)], Material = Enum.Material.Fabric })
			item:SetAttribute("Hang", p)
			CollectionService:AddTag(item, "Washing")
		end
	end
	if kind == 1 then
		-- a garden shed
		-- a timber garden shed on a concrete base: board walls, white corner
		-- boards, a felted roof sloping to the back, a ledged door on black
		-- strap hinges and a four-pane window
		local paint = ({ Color3.fromRGB(120, 150, 110), Color3.fromRGB(110, 135, 160), Color3.fromRGB(150, 120, 90) })[index % 3 + 1]
		local sz = g1 + 3.2
		solid(parent, { Name = "ShedBase", Size = Vector3.new(6.6, 0.3, 5.6), CFrame = CFrame.new(cx, 0.15, sz), Color = Color3.fromRGB(160, 158, 150), Material = Enum.Material.Concrete })
		local shed = solid(parent, { Name = "Shed", Size = Vector3.new(6, 6.2, 5), CFrame = CFrame.new(cx, 3.4, sz), Color = paint, Material = Enum.Material.WoodPlanks })
		Build.texture(shed, "planks", 1.4, 6.2, nil, paint:Lerp(Color3.new(1, 1, 1), 0.3))
		Build.grime(shed, nil, 0.25)
		for _, dx in { -3, 3 } do
			for _, dz in { -2.5, 2.5 } do
				trimPart(parent, { Name = "ShedCorner", Size = Vector3.new(0.25, 6.2, 0.25), CFrame = CFrame.new(cx + dx, 3.4, sz + dz), Color = Color3.fromRGB(235, 232, 220), Material = Enum.Material.Wood })
			end
		end
		-- pent roof: high at the door, low at the back, overhanging all round
		local slope = math.rad(9)
		solid(parent, { Name = "ShedRoof", Size = Vector3.new(6.9, 0.25, 6.2), CFrame = CFrame.new(cx, 6.85, sz) * CFrame.Angles(slope, 0, 0), Color = Color3.fromRGB(50, 52, 56), Material = Enum.Material.Fabric })
		trimPart(parent, { Name = "ShedFascia", Size = Vector3.new(6.9, 0.4, 0.1), CFrame = CFrame.new(cx, 6.85, sz) * CFrame.Angles(slope, 0, 0) * CFrame.new(0, -0.15, 3.1), Color = Color3.fromRGB(235, 232, 220), Material = Enum.Material.Wood })
		local door = solid(parent, { Name = "ShedDoor", Size = Vector3.new(2.2, 5, 0.12), CFrame = CFrame.new(cx + 1.2, 2.8, sz + 2.56), Color = paint:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.WoodPlanks })
		for _, dy in { -1.8, 1.8 } do
			trimPart(parent, { Name = "ShedHinge", Size = Vector3.new(1, 0.12, 0.04), CFrame = door.CFrame * CFrame.new(0.55, dy, 0.08), Color = Color3.fromRGB(30, 30, 32), Material = Enum.Material.Metal })
		end
		trimPart(parent, { Name = "ShedLatch", Size = Vector3.new(0.4, 0.12, 0.08), CFrame = door.CFrame * CFrame.new(-0.85, 0, 0.09), Color = Color3.fromRGB(30, 30, 32), Material = Enum.Material.Metal })
		trimPart(parent, { Name = "ShedWindowFrame", Size = Vector3.new(1.7, 1.4, 0.08), CFrame = CFrame.new(cx - 1.4, 4.2, sz + 2.53), Color = Color3.fromRGB(235, 232, 220), Material = Enum.Material.Wood })
		trimPart(parent, { Name = "ShedWindow", Size = Vector3.new(1.45, 1.15, 0.05), CFrame = CFrame.new(cx - 1.4, 4.2, sz + 2.58), Color = Color3.fromRGB(80, 100, 115), Material = Enum.Material.Glass, Reflectance = 0.2 })
		trimPart(parent, { Name = "ShedGlazingBar", Size = Vector3.new(0.06, 1.15, 0.04), CFrame = CFrame.new(cx - 1.4, 4.2, sz + 2.62), Color = Color3.fromRGB(235, 232, 220), Material = Enum.Material.Wood })
		trimPart(parent, { Name = "ShedGlazingBar", Size = Vector3.new(1.45, 0.06, 0.04), CFrame = CFrame.new(cx - 1.4, 4.2, sz + 2.62), Color = Color3.fromRGB(235, 232, 220), Material = Enum.Material.Wood })
	elseif kind == 3 then
		tree(parent, Vector3.new(cx, 0, g1 + 5), r, 0.9, 1.1)
	end
	-- a wheelie bin by the back door
	local binX = doorX + (if doorX > x then -2.6 else 2.6)
	local binZ = (if extension then backZ - 6 else backZ) - 1.6
	solid(parent, { Name = "WheelieBin", Size = Vector3.new(1.8, 3.2, 2.1), CFrame = CFrame.new(binX, 1.6, binZ), Color = if index % 3 == 0 then Color3.fromRGB(40, 90, 50) else Color3.fromRGB(45, 50, 60) })
	solid(parent, { Name = "WheelieBinLid", Size = Vector3.new(1.9, 0.2, 2.3), CFrame = CFrame.new(binX, 3.3, binZ), Color = Color3.fromRGB(40, 45, 50) })
	-- flowers along the fence
	for k = 0, math.floor(w / 3) - 1 do
		local fx = x - w / 2 + 1.5 + k * 3
		if math.abs(fx - doorX) > 2 and not (kind == 1 and math.abs(fx - cx) < 4.8) then
			solid(parent, {
				Name = "Shrub",
				shape = "Ball",
				Size = Vector3.new(2, 1.6, 1.6) * r:NextNumber(0.8, 1.2),
				CFrame = CFrame.new(fx, 0.6, g1 + 1.2),
				Color = Color3.fromRGB(70 + r:NextInteger(0, 30), 130 + r:NextInteger(0, 30), 60),
				Material = Enum.Material.Grass,
			})
		end
	end
end

-- Is there room for something about `radius` across at `pos`? Checks the
-- hedges, farm buildings and sheep already built.
local function clearOf(parent: Instance, pos: Vector3, radius: number): boolean
	for _, p in parent:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Hedge" or p.Name == "Farmhouse" or p.Name == "Barn" or p.Name == "Sheep") then
			local lp = p.CFrame:PointToObjectSpace(pos)
			local half = p.Size / 2
			if math.abs(lp.X) < half.X + radius and math.abs(lp.Z) < half.Z + radius then
				return false
			end
		end
	end
	return true
end

-- Rolling countryside behind the town: hedgerows between the fields, a few
-- farmhouses with barns, sheep and a church with a spire.
local function countryside(parent: Instance, r: Random)
	for _, z in { -150, -215, -280 } do
		for k = -6, 6 do
			hedge(parent, CFrame.new(k * 150 + r:NextNumber(-20, 20), -0.1, z + r:NextNumber(-8, 8)), r:NextNumber(90, 130), 3)
		end
	end
	for k = -5, 5 do
		hedge(parent, CFrame.new(k * 150 + 75, -0.1, -215) * CFrame.Angles(0, math.pi / 2, 0), 120, 3)
	end
	-- a patchwork of crops between the hedges: ploughed earth, ripe wheat,
	-- pale hay and a few shades of pasture
	type Crop = { tex: string, base: Color3, tint: Color3, studs: number }
	local crops: { Crop } = {
		{ tex = "furrows", base = Color3.fromRGB(130, 95, 65), tint = Color3.fromRGB(190, 150, 115), studs = 10 },
		{ tex = "wheat", base = Color3.fromRGB(215, 180, 95), tint = Color3.fromRGB(255, 225, 150), studs = 12 },
		{ tex = "grass", base = Color3.fromRGB(150, 175, 90), tint = Color3.fromRGB(215, 225, 150), studs = 24 },
		{ tex = "grass", base = Color3.fromRGB(90, 150, 70), tint = Color3.fromRGB(140, 200, 110), studs = 24 },
	}
	for _, band in { { -158, -207 }, { -223, -272 } } do
		for k = -6, 5 do
			-- mostly crops, some pasture; plain grass round the church
			local roll = r:NextInteger(1, 9)
			local c = if roll <= 3 then crops[1] elseif roll <= 6 then crops[2] elseif roll <= 8 then crops[3] else crops[4]
			local x = k * 150 + 75
			if band[1] == -223 and math.abs(x - 6) < 115 then
				c = crops[4]
			end
			local depth = band[1] - band[2]
			local patch = solid(parent, {
				Name = "Crop",
				Size = Vector3.new(140, 0.1, depth),
				CFrame = CFrame.new(x, -0.05, (band[1] + band[2]) / 2),
				Color = c.base,
				Material = if c.tex == "grass" then Enum.Material.Grass else Enum.Material.Ground,
				CastShadow = false,
			})
			Build.texture(patch, c.tex, c.studs, c.studs, { Enum.NormalId.Top }, c.tint)
		end
	end
	local farms = { Vector3.new(-420, 0, -180), Vector3.new(-160, 0, -250), Vector3.new(260, 0, -175), Vector3.new(480, 0, -245) }
	for i, at in farms do
		-- a two-storey farmhouse (about 10 m wide, 6 m to the eaves) and a
		-- big timber barn (10 m by 9 m, 5.5 m to the eaves)
		local w, d = 30, 20
		local barnX = if i == 1 or i == 4 then -38 else 38 -- the side away from the hedge
		local wall = solid(parent, { Name = "Farmhouse", Size = Vector3.new(w, 18, d), CFrame = CFrame.new(at + Vector3.new(0, 9, 0)), Color = Color3.fromRGB(235, 228, 210), Material = Enum.Material.Plaster })
		Build.texture(wall, "stone", 8, 8, nil, Color3.fromRGB(245, 240, 225))
		roof(parent, at.X, at.Z, 17.9, w, d, 8, Color3.fromRGB(80, 85, 100), "slate")
		local barn = solid(parent, { Name = "Barn", Size = Vector3.new(30, 16, 22), CFrame = CFrame.new(at + Vector3.new(barnX, 8, 2)), Color = Color3.fromRGB(160, 55, 45), Material = Enum.Material.WoodPlanks })
		barn.CastShadow = true
		roof(parent, at.X + barnX, at.Z + 2, 15.9, 30, 22, 7, Color3.fromRGB(70, 70, 75), "slate")
		for _ = 1, 4 + i do
			-- sheep about 1.3 m long, grazing in the fields round the farm,
			-- clear of the hedges, the buildings and each other
			local sheep = at
			for _ = 1, 40 do
				sheep = at + Vector3.new(r:NextNumber(-60, 70), 0, r:NextNumber(-30, 30))
				if clearOf(parent, sheep, 3.5) then
					break
				end
			end
			solid(parent, { Name = "Sheep", shape = "Ball", Size = Vector3.new(4, 2.9, 2.6), CFrame = CFrame.new(sheep + Vector3.new(0, 2, 0)) * CFrame.Angles(0, r:NextNumber(0, 6.28), 0), Color = Color3.fromRGB(245, 245, 240) })
			solid(parent, { Name = "SheepHead", shape = "Ball", Size = Vector3.new(1.3, 1.3, 1.3), CFrame = CFrame.new(sheep + Vector3.new(2, 2.7, 0)), Color = Color3.fromRGB(40, 40, 40) })
		end
	end
	-- the village church: a nave about 17 m long and 6 m to the eaves, and a
	-- tower with a spire about 22 m tall
	local c = Vector3.new(0, 0, -240)
	local stoneC = Color3.fromRGB(205, 200, 185)
	local nave = solid(parent, { Name = "Church", Size = Vector3.new(50, 18, 24), CFrame = CFrame.new(c + Vector3.new(0, 9, 0)), Color = stoneC, Material = Enum.Material.Limestone })
	Build.texture(nave, "stone", 6, 6, nil, Color3.fromRGB(235, 230, 215))
	Build.grime(nave, nil, 0.4)
	local tower = solid(parent, { Name = "ChurchTower", Size = Vector3.new(14, 38, 14), CFrame = CFrame.new(c + Vector3.new(31, 19, 0)), Color = stoneC, Material = Enum.Material.Limestone })
	Build.texture(tower, "stone", 6, 6, nil, Color3.fromRGB(235, 230, 215))
	-- a spire from shrinking blocks
	for k = 0, 7 do
		local s = 13 - k * 1.6
		solid(parent, { Name = "Spire", Size = Vector3.new(s, 3.6, s), CFrame = CFrame.new(c + Vector3.new(31, 39.8 + k * 3.6, 0)), Color = Color3.fromRGB(85, 90, 100), Material = Enum.Material.Slate })
	end
	solid(parent, { Name = "ChurchClock", shape = "Cylinder", Size = Vector3.new(0.3, 5.6, 5.6), CFrame = CFrame.new(c + Vector3.new(31, 30, 7.1)) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(250, 245, 230) })
	-- tall arched windows down the nave and a door in the tower
	-- (lancets with a stone surround, a mullion and a pointed head)
	local dressed = Color3.fromRGB(225, 220, 205)
	for _, face in { 1, -1 } do
		for k = -2, 2 do
			local base = CFrame.new(c + Vector3.new(k * 8.5, 9, face * 12)) * CFrame.Angles(0, if face == 1 then 0 else math.pi, 0)
			solid(parent, { Name = "ChurchWindowReveal", Size = Vector3.new(3, 8, 0.08), CFrame = base * CFrame.new(0, 0, 0.04), Color = Color3.fromRGB(30, 30, 35) })
			solid(parent, { Name = "ChurchWindow", Size = Vector3.new(2.8, 7.8, 0.08), CFrame = base * CFrame.new(0, 0, 0.12), Color = Color3.fromRGB(70, 95, 140), Material = Enum.Material.Glass, Transparency = 0.2, Reflectance = 0.15 })
			solid(parent, { Name = "ChurchMullion", Size = Vector3.new(0.25, 8, 0.3), CFrame = base * CFrame.new(0, 0, 0.2), Color = dressed, Material = Enum.Material.Limestone })
			solid(parent, { Name = "ChurchTransom", Size = Vector3.new(3, 0.2, 0.25), CFrame = base * CFrame.new(0, 1.2, 0.18), Color = dressed, Material = Enum.Material.Limestone })
			for side = -1, 1, 2 do
				solid(parent, { Name = "ChurchJamb", Size = Vector3.new(0.6, 8.4, 0.5), CFrame = base * CFrame.new(side * 1.8, -0.2, 0.25), Color = dressed, Material = Enum.Material.Limestone })
				-- the two halves of the pointed arch
				solid(parent, { Name = "ChurchArch", shape = "Wedge", Size = Vector3.new(0.5, 2.2, 2.1), CFrame = base * CFrame.new(side * 1.05, 5.1, 0.25) * CFrame.Angles(0, side * math.pi / 2, 0), Color = dressed, Material = Enum.Material.Limestone })
			end
			solid(parent, { Name = "ChurchSill", Size = Vector3.new(4.4, 0.4, 0.9), CFrame = base * CFrame.new(0, -4.3, 0.45), Color = dressed, Material = Enum.Material.Limestone })
		end
	end
	-- buttresses between the windows, stepped at the top
	for k = -2.5, 2.5 do
		for _, face in { 1, -1 } do
			local b = c + Vector3.new(k * 8.5, 0, face * 13.2)
			solid(parent, { Name = "Buttress", Size = Vector3.new(1.6, 12, 2.4), CFrame = CFrame.new(b + Vector3.new(0, 6, 0)), Color = stoneC, Material = Enum.Material.Limestone })
			solid(parent, { Name = "Buttress", shape = "Wedge", Size = Vector3.new(1.6, 3, 2.4), CFrame = CFrame.new(b + Vector3.new(0, 13.5, 0)) * CFrame.Angles(0, if face == 1 then math.pi else 0, 0), Color = stoneC, Material = Enum.Material.Limestone })
		end
	end
	solid(parent, { Name = "ChurchDoor", Size = Vector3.new(4.5, 8, 0.2), CFrame = CFrame.new(c + Vector3.new(31, 4, 7.05)), Color = Color3.fromRGB(100, 65, 40), Material = Enum.Material.Wood })
	roof(parent, c.X, c.Z, 17.9, 50, 24, 10, Color3.fromRGB(85, 90, 100), "slate")
end

function Town.build(parent: Instance, length: number, crossings: { number })
	local folder = Instance.new("Folder")
	folder.Name = "Town"
	folder.Parent = parent
	local r = Random.new(2024)

	-- Road markings: a dashed centre line (not across the zebras) and kerbs
	local function onCrossing(x: number, margin: number): boolean
		for _, cx in crossings do
			if math.abs(x - cx) < Town.CrossingWidth / 2 + margin then
				return true
			end
		end
		return false
	end
	for x = -length / 2 + 4, length / 2 - 4, 10 do
		if not onCrossing(x, 4) then
			solid(folder, { Name = "RoadLine", Size = Vector3.new(5, 0.05, 0.6), CFrame = CFrame.new(x, 0.02, -60), Color = Color3.fromRGB(245, 245, 240), CastShadow = false })
		end
	end
	for _, cx in crossings do
		zebra(folder, cx)
	end
	for _, z in { -40.4, -79.6 } do
		solid(folder, { Name = "Kerb", Size = Vector3.new(length, 0.5, 0.8), CFrame = CFrame.new(0, 0.2, z), Color = Color3.fromRGB(190, 190, 185), Material = Enum.Material.Concrete })
	end
	-- Far pavement in front of the houses
	local pave = solid(folder, { Name = "FarPavement", Size = Vector3.new(length + 200, 1, 10), CFrame = CFrame.new(0, -0.4, -85), Color = Color3.fromRGB(205, 205, 198), Material = Enum.Material.Pavement })
	Build.texture(pave, "paving", 8, 8, { Enum.NormalId.Top })
	local d = Random.new(99) -- for the dressing, so the houses keep their layout
	-- double yellow lines along the far kerb (not by the crossings)
	for x = -length / 2 + 2, length / 2 - 6, 4 do
		if not onCrossing(x + 2, 15) then
			for _, dz in { 0, 0.45 } do
				solid(folder, { Name = "YellowLine", Size = Vector3.new(4, 0.05, 0.22), CFrame = CFrame.new(x + 2, 0.025, -78.7 + dz), Color = Color3.fromRGB(245, 200, 40), CastShadow = false })
			end
		end
	end
	-- manhole covers dotted along the road
	for x = -length / 2 + 25, length / 2 - 25, 70 do
		if not onCrossing(x, 4) then
			solid(folder, {
				Name = "Manhole",
				shape = "Cylinder",
				Size = Vector3.new(0.06, 2.2, 2.2),
				CFrame = CFrame.new(x, 0.03, if math.floor(x / 70) % 2 == 0 then -55 else -66) * CFrame.Angles(0, 0, math.pi / 2),
				Color = Color3.fromRGB(70, 70, 76),
				Material = Enum.Material.DiamondPlate,
				CastShadow = false,
			})
		end
	end
	-- lamps, bins and the odd post box, phone box and bus shelter
	local lampN = 0
	-- (halfway between the street trees, nudged off the crossings)
	for x0 = -length / 2 + 60, length / 2 - 30, 60 do
		local lx = if onCrossing(x0, 6) then x0 + 12 else x0
		lampN += 1
		streetLamp(folder, lx, -82)
		if lampN % 2 == 0 then
			litterBin(folder, lx + 3, -82.2)
		end
	end
	postBox(folder, -34, -82)
	Structures.phoneBox(folder, CFrame.new(50, 0, -83) * CFrame.Angles(0, math.pi, 0)) -- door to the road
	busShelter(folder, 228, -84)
	busShelter(folder, -276, -84)
	-- nobody wanders off into the town
	Build.part(folder, { Name = "TownWall", Size = Vector3.new(length + 200, 20, 1), CFrame = CFrame.new(0, 9, -80.5), Transparency = 1 })

	-- Terraces along the far side of the street
	local x = -length / 2 - 90
	local index = 0
	while x < length / 2 + 90 do
		local w = r:NextInteger(16, 22)
		index += 1
		local h = house(folder, x + w / 2, w, r, index)
		backOf(folder, x + w / 2, w, h, index)
		x += w
	end

	-- Fields and hills behind the town, and land beyond the ends
	local fields = solid(folder, { Name = "Fields", Size = Vector3.new(2000, 1, 900), CFrame = CFrame.new(0, -0.6, -560), Color = Color3.fromRGB(110, 175, 85), Material = Enum.Material.Grass })
	Build.texture(fields, "grass", 24, 24, { Enum.NormalId.Top }, Color3.fromRGB(150, 210, 120))
	countryside(folder, d)
	for k = -5, 5 do
		local hx = k * 170 + r:NextNumber(-40, 40)
		local hw = r:NextNumber(260, 380)
		solid(folder, {
			Name = "Hill",
			shape = "Ball",
			Size = Vector3.new(hw, r:NextNumber(70, 130), r:NextNumber(160, 240)),
			CFrame = CFrame.new(hx, -12, -330 - r:NextNumber(0, 120)),
			Color = Color3.fromRGB(85 + r:NextInteger(0, 25), 160 + r:NextInteger(0, 25), 70 + r:NextInteger(0, 15)),
			Material = Enum.Material.Grass,
			CastShadow = false,
		})
	end
	-- Parks at both ends of the seafront, so the edges aren't bare
	for side = -1, 1, 2 do
		local cx = side * (length / 2 + 60)
		-- (you can walk into the parks from the promenade, so the grass is solid)
		local park = solid(folder, { Name = "Park", Size = Vector3.new(120, 1, 100), CFrame = CFrame.new(cx, -0.5, -32), Color = Color3.fromRGB(115, 185, 90), Material = Enum.Material.Grass, CanCollide = true })
		park.CanQuery = true
		Build.texture(park, "grass", 12, 12, { Enum.NormalId.Top }, Color3.fromRGB(160, 215, 130))
		-- a stone path in a cross, a bandstand in the middle, flower beds and hedges
		local band = Vector3.new(cx + side * 8, 0, -32)
		for _, path in { { Vector3.new(120, 0.1, 5), Vector3.new(cx, 0.02, -32) }, { Vector3.new(5, 0.1, 100), Vector3.new(band.X, 0.02, -32) } } do
			local p = solid(folder, { Name = "ParkPath", Size = path[1], CFrame = CFrame.new(path[2]), Color = Color3.fromRGB(215, 205, 185), Material = Enum.Material.Cobblestone, CastShadow = false })
			Build.texture(p, "stone", 4, 4, { Enum.NormalId.Top }, Color3.fromRGB(240, 235, 220))
		end
		bandstand(folder, band)
		for _, off in { Vector3.new(-14, 0, -12), Vector3.new(14, 0, -12), Vector3.new(-14, 0, 12), Vector3.new(14, 0, 12) } do
			flowerBed(folder, band + off, 8, 4, d)
		end
		hedge(folder, CFrame.new(cx, -0.1, -81), 118, 3.5)
		hedge(folder, CFrame.new(cx + side * 59, -0.1, -32) * CFrame.Angles(0, math.pi / 2, 0), 98, 3.5)
		-- the wall stops short of the promenade, so you can stroll into the
		-- park (and on to the funfair or the harbour)
		solid(folder, { Name = "ParkWall", Size = Vector3.new(1.2, 2.4, 80), CFrame = CFrame.new(side * (length / 2 + 0.6), 0.7, -42), Color = Color3.fromRGB(215, 205, 185), Material = Enum.Material.Limestone })
		local planted = 0
		while planted < 12 do
			local at = Vector3.new(cx + d:NextNumber(-52, 52), 0, d:NextNumber(-76, 12))
			-- keep off the paths, the beds and the bandstand
			-- (the east park's south half has the crazy golf and putting green)
			local golf = side == 1 and at.Z > -30
			if not golf and math.abs(at.Z + 32) > 8 and math.abs(at.X - band.X) > 8 and (at - band).Magnitude > 26 then
				tree(folder, at, d, 1.6, 2.2)
				planted += 1
			end
		end
		-- the edges beyond the park are walled by Seaside.bounds
	end
	-- a few street trees on the far pavement, near the kerb so their crowns
	-- clear the house fronts
	for tx = -length / 2 + 30, length / 2 - 30, 60 do
		local treeX = tx + r:NextNumber(-6, 6)
		if not onCrossing(treeX, 6) then -- keep the beacons clear
			tree(folder, Vector3.new(treeX, 0, -81.6), r, 1.35, 1.5)
		end
	end
	return folder
end

-- Welcome arch over the spawn, with arrows to the free plots.
function Town.welcome(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Welcome"
	folder.Parent = parent
	local teal = Color3.fromRGB(40, 150, 140)
	for side = -1, 1, 2 do
		solid(folder, { Name = "ArchPost", Size = Vector3.new(1.2, 13, 1.2), CFrame = CFrame.new(side * 8, 6, 8), Color = teal, Material = Enum.Material.Metal, CanCollide = true })
		solid(folder, { Name = "ArchCap", shape = "Ball", Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(side * 8, 13, 8), Color = Color3.fromRGB(255, 200, 50), Material = Enum.Material.SmoothPlastic })
	end
	local board = solid(folder, {
		Name = "ArchSign",
		Size = Vector3.new(17, 3.4, 0.6),
		CFrame = CFrame.new(0, 11, 8),
		Color = Color3.fromRGB(30, 40, 60),
	})
	-- keep the words clear of the posts (they cover the board's ends)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local t = Build.label(board, face, "COD ALMIGHTY BAY", Color3.fromRGB(255, 210, 70))
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0.1, 0)
		pad.PaddingRight = UDim.new(0.1, 0)
		pad.PaddingTop = UDim.new(0.12, 0)
		pad.PaddingBottom = UDim.new(0.12, 0)
		pad.Parent = t
	end
	local strip = solid(folder, { Name = "ArchTrim", Size = Vector3.new(17.4, 0.4, 0.8), CFrame = CFrame.new(0, 12.9, 8), Color = Color3.fromRGB(255, 200, 50) })
	strip.Material = Enum.Material.SmoothPlastic
	-- arrows: free plots are along both sides
	for side = -1, 1, 2 do
		local arrow = solid(folder, {
			Name = "PlotArrow",
			Size = Vector3.new(5, 1.4, 0.4),
			CFrame = CFrame.new(side * 5, 8.4, 8),
			Color = Color3.fromRGB(56, 186, 98),
		})
		local text = if side == -1 then "◀ PLOTS" else "PLOTS ▶"
		Build.label(arrow, Enum.NormalId.Front, if side == -1 then "PLOTS ▶" else "◀ PLOTS", Color3.new(1, 1, 1))
		Build.label(arrow, Enum.NormalId.Back, text, Color3.new(1, 1, 1))
	end
	-- a mosaic circle on the ground around the spawn
	solid(folder, {
		Name = "Mosaic",
		shape = "Cylinder",
		Size = Vector3.new(0.1, 15, 15),
		CFrame = CFrame.new(0, 0.03, 8) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(60, 140, 200),
		Material = Enum.Material.SmoothPlastic,
		CastShadow = false,
	})
	solid(folder, {
		Name = "MosaicRing",
		shape = "Cylinder",
		Size = Vector3.new(0.12, 12, 12),
		CFrame = CFrame.new(0, 0.04, 8) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(250, 246, 236),
		Material = Enum.Material.SmoothPlastic,
		CastShadow = false,
	})
	-- a gold centre where you appear (each layer a little higher: no flicker)
	solid(folder, {
		Name = "MosaicCentre",
		shape = "Cylinder",
		Size = Vector3.new(0.16, 5, 5),
		CFrame = CFrame.new(0, 0.05, 8) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(255, 205, 60),
		Material = Enum.Material.SmoothPlastic,
		CastShadow = false,
	})
	return folder
end

return Town
