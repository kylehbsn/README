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
local function roof(parent: Instance, cx: number, cz: number, top: number, w: number, d: number, h: number, colour: Color3)
	for side = -1, 1, 2 do
		-- each half rises towards the ridge in the middle (wedge high side = +Z)
		solid(parent, {
			Name = "Roof",
			shape = "Wedge",
			Size = Vector3.new(w + 1, h, d / 2 + 0.6),
			CFrame = CFrame.new(cx, top + h / 2, cz + side * (d / 4 + 0.3)) * CFrame.Angles(0, if side == 1 then math.pi else 0, 0),
			Color = colour,
			Material = Enum.Material.Slate,
		})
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
	-- white trim between houses and along the top
	solid(parent, { Name = "Trim", Size = Vector3.new(w + 0.4, 0.8, d + 0.4), CFrame = CFrame.new(x, h - 0.5, z), Color = Color3.fromRGB(250, 250, 245) })
	roof(parent, x, z, h - 0.1, w, d, r:NextNumber(5, 7), ROOFS[(index % #ROOFS) + 1])
	-- chimney
	solid(parent, {
		Name = "Chimney",
		Size = Vector3.new(2.2, 5, 2.2),
		CFrame = CFrame.new(x + (r:NextNumber() - 0.5) * (w - 5), h + 3.5, z - 3),
		Color = Color3.fromRGB(165, 85, 65),
		Material = Enum.Material.Brick,
	})
	-- windows: a bay window downstairs, sash windows above
	local glass = Color3.fromRGB(70, 110, 150)
	local frame = Color3.fromRGB(250, 250, 245)
	local shop = SHOPS[(index * 7 % #SHOPS) + 1]
	local isShop = index % 3 == 0
	if isShop then
		-- shop front: big window, awning and a sign
		solid(parent, { Name = "ShopWindow", Size = Vector3.new(w - 6, 4.2, 0.3), CFrame = CFrame.new(x - 1.5, 2.8, frontZ + 0.1), Color = glass, Material = Enum.Material.Glass, Transparency = 0.15 })
		solid(parent, { Name = "Door", Size = Vector3.new(2.4, 4.8, 0.3), CFrame = CFrame.new(x + w / 2 - 2.6, 1.9, frontZ + 0.1), Color = shop.colour })
		solid(parent, {
			Name = "Awning",
			shape = "Wedge",
			Size = Vector3.new(w - 1, 1.4, 2.6),
			-- slopes down and out over the pavement
			CFrame = CFrame.new(x, 5.9, frontZ + 1.3) * CFrame.Angles(0, math.pi, 0),
			Color = shop.colour,
		})
		local sign = solid(parent, { Name = "ShopSign", Size = Vector3.new(w - 3, 1.6, 0.3), CFrame = CFrame.new(x, 7.6, frontZ + 0.2), Color = Color3.fromRGB(30, 40, 60) })
		Build.label(sign, Enum.NormalId.Back, shop.text, Color3.fromRGB(255, 230, 140))
	else
		solid(parent, { Name = "Bay", Size = Vector3.new(6, 4.4, 1.6), CFrame = CFrame.new(x - w / 4, 2.6, frontZ + 0.8), Color = frame })
		solid(parent, { Name = "BayGlass", Size = Vector3.new(5, 3.2, 1.7), CFrame = CFrame.new(x - w / 4, 2.8, frontZ + 0.85), Color = glass, Material = Enum.Material.Glass, Transparency = 0.1 })
		solid(parent, { Name = "Door", Size = Vector3.new(2.4, 4.8, 0.3), CFrame = CFrame.new(x + w / 4, 1.9, frontZ + 0.1), Color = ROOFS[(index % #ROOFS) + 1] })
		solid(parent, { Name = "DoorStep", Size = Vector3.new(3.4, 0.4, 1.2), CFrame = CFrame.new(x + w / 4, -0.3, frontZ + 0.6), Color = Color3.fromRGB(200, 200, 195) })
	end
	for storey = 1, storeys - 1 do
		local y = storey * 7 + 3
		for k = -1, 1, 2 do
			local wx = x + k * w / 4
			solid(parent, { Name = "Sash", Size = Vector3.new(3.4, 4, 0.3), CFrame = CFrame.new(wx, y, frontZ + 0.1), Color = frame })
			solid(parent, { Name = "SashGlass", Size = Vector3.new(2.6, 3.2, 0.35), CFrame = CFrame.new(wx, y, frontZ + 0.12), Color = glass, Material = Enum.Material.Glass, Transparency = 0.1 })
		end
	end
	return h
end

local function tree(parent: Instance, at: Vector3, r: Random)
	local s = r:NextNumber(0.8, 1.3)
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
		local off = Vector3.new(r:NextNumber(-1.6, 1.6), 0, r:NextNumber(-1.6, 1.6)) * s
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
		local h = r:NextNumber(36, 43) -- rock tops at y 32..39, under the plateau
		local depth = r:NextNumber(60, 74)
		solid(parent, {
			Name = "CliffRock",
			Size = Vector3.new(r:NextNumber(20, 30), h, depth),
			CFrame = CFrame.new(x, h / 2 - 4, centre.Z + r:NextNumber(-5, 5)) * CFrame.Angles(math.rad(r:NextNumber(-4, 4)), math.rad(r:NextNumber(-12, 12)), math.rad(r:NextNumber(-3, 3))),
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
	solid(parent, {
		Name = "CliffTop",
		Size = Vector3.new(width + 20, 3, 74),
		CFrame = CFrame.new(centre.X, 37.5, centre.Z),
		Color = Color3.fromRGB(105, 180, 85),
		Material = Enum.Material.Grass,
	})
	solid(parent, {
		Name = "CliffHill",
		shape = "Ball",
		Size = Vector3.new(width * 0.6, 30, 60),
		CFrame = CFrame.new(centre.X, 40, centre.Z + 18),
		Color = Color3.fromRGB(95, 172, 78),
		Material = Enum.Material.Grass,
	})
end

-- Zebra crossings over the back street: white stripes, give-way lines,
-- zig-zags and a flashing Belisha beacon at each end. The client's Traffic
-- makes cars stop for anyone on (or about to step onto) one.
Town.CrossingWidth = 5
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
			for k = 0, 7 do
				solid(folder, {
					Name = "BeaconPole",
					shape = "Cylinder",
					Size = Vector3.new(0.75, 0.35, 0.35),
					CFrame = CFrame.new(x, 0.375 + k * 0.75, z) * CFrame.Angles(0, 0, math.pi / 2),
					Color = if k % 2 == 0 then Color3.fromRGB(30, 30, 32) else white,
				})
			end
			local globe = solid(folder, {
				Name = "Beacon",
				shape = "Ball",
				Size = Vector3.new(1.1, 1.1, 1.1),
				CFrame = CFrame.new(x, 6.5, z),
				Color = Color3.fromRGB(255, 160, 30),
				Material = Enum.Material.Neon,
			})
			CollectionService:AddTag(globe, "Beacon")
		end
	end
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
	-- nobody wanders off into the town
	Build.part(folder, { Name = "TownWall", Size = Vector3.new(length + 200, 20, 1), CFrame = CFrame.new(0, 9, -80.5), Transparency = 1 })

	-- Terraces along the far side of the street
	local x = -length / 2 - 90
	local index = 0
	while x < length / 2 + 90 do
		local w = r:NextInteger(16, 22)
		index += 1
		house(folder, x + w / 2, w, r, index)
		x += w
	end

	-- Fields and hills behind the town, and land beyond the ends
	solid(folder, { Name = "Fields", Size = Vector3.new(2000, 1, 900), CFrame = CFrame.new(0, -0.6, -560), Color = Color3.fromRGB(110, 175, 85), Material = Enum.Material.Grass })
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
		solid(folder, { Name = "Park", Size = Vector3.new(120, 1, 100), CFrame = CFrame.new(cx, -0.5, -32), Color = Color3.fromRGB(115, 185, 90), Material = Enum.Material.Grass })
		solid(folder, { Name = "ParkWall", Size = Vector3.new(1.2, 2.4, 100), CFrame = CFrame.new(side * (length / 2 + 0.6), 0.7, -32), Color = Color3.fromRGB(215, 205, 185), Material = Enum.Material.Limestone })
		for _ = 1, 9 do
			tree(folder, Vector3.new(cx + r:NextNumber(-50, 50), 0, r:NextNumber(-75, 10)), r)
		end
		-- invisible edge so nobody walks off the end
		Build.part(folder, { Name = "EndWall", Size = Vector3.new(1, 20, 160), CFrame = CFrame.new(side * (length / 2 + 2), 9, -12), Transparency = 1 })
	end
	-- a few street trees on the far pavement
	for tx = -length / 2 + 30, length / 2 - 30, 60 do
		local treeX = tx + r:NextNumber(-6, 6)
		if not onCrossing(treeX, 6) then -- keep the beacons clear
			tree(folder, Vector3.new(treeX, 0, -84.5), r)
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
