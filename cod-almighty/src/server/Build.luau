--!strict
-- Small helpers for building chunky low-poly things out of plain parts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Images = require(ReplicatedStorage.Shared.Images)

local Build = {}

local ALL_FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }
local SIDE_FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }
Build.ALL_FACES = ALL_FACES
Build.SIDE_FACES = SIDE_FACES

export type PartProps = { [string]: any }

-- PBR surfaces. MaterialService (default.project.json, written by
-- tools/pbr_project.py) swaps each of these base materials for our own
-- MaterialVariant with colour, normal and roughness maps, everywhere. The
-- old flat textures with the same look are no longer laid over the top: a
-- part asking for one of them just takes the material instead.
local PBR = {
	[Enum.Material.Brick] = true,
	[Enum.Material.Limestone] = true,
	[Enum.Material.Cobblestone] = true,
	[Enum.Material.Slate] = true,
	[Enum.Material.Plaster] = true,
	[Enum.Material.Pavement] = true,
	[Enum.Material.Asphalt] = true,
	[Enum.Material.Grass] = true,
	[Enum.Material.Sand] = true,
	[Enum.Material.WoodPlanks] = true,
	[Enum.Material.Wood] = true,
	[Enum.Material.Concrete] = true,
	[Enum.Material.Metal] = true,
	[Enum.Material.Ground] = true,
	[Enum.Material.Granite] = true,
}
Build.PBR = PBR
type Surface = { material: Enum.Material, variant: string? }
local SURFACES: { [string]: Surface } = {
	brick = { material = Enum.Material.Brick },
	render = { material = Enum.Material.Plaster },
	stone = { material = Enum.Material.Limestone },
	slate = { material = Enum.Material.Slate },
	roof_tiles = { material = Enum.Material.Slate, variant = "CodClayTiles" },
	paving = { material = Enum.Material.Pavement },
	asphalt = { material = Enum.Material.Asphalt },
	grass = { material = Enum.Material.Grass },
	hedge = { material = Enum.Material.Grass, variant = "CodHedge" },
	sand = { material = Enum.Material.Sand },
	planks = { material = Enum.Material.WoodPlanks },
	steel = { material = Enum.Material.Metal },
}
local WHITE = Color3.new(1, 1, 1)

-- Natural rock was built with Slate or Limestone back when those were plain
-- grey; now they are roof slates and dressed stone, so rocks, pebbles and
-- the chalk cliffs use Roblox's own rock instead, and a menu board stays a
-- smooth board.
local NATURAL: { [string]: Enum.Material } = {
	CliffRock = Enum.Material.Rock,
	Boulder = Enum.Material.Rock,
	Rock = Enum.Material.Rock,
	Breakwater = Enum.Material.Rock,
	Pebble = Enum.Material.Basalt,
	MenuBoard = Enum.Material.SmoothPlastic,
}

-- Brick's colour map has its own reds and pale mortar, so a brick part's
-- colour only lightly tints it (otherwise the mortar turns red too).
local function brickTint(p: BasePart)
	if p.Material == Enum.Material.Brick and p.MaterialVariant == "" then
		p.Color = p.Color:Lerp(WHITE, 0.7)
	end
end

function Build.rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Make an anchored part. props can set any Part property, plus:
--   shape = "Ball" | "Cylinder" | "Wedge"
function Build.part(parent: Instance, props: PartProps): BasePart
	local p: BasePart
	if props.shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		local part = Instance.new("Part")
		if props.shape == "Ball" then
			part.Shape = Enum.PartType.Ball
		elseif props.shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
		end
		p = part
	end
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		if k ~= "shape" then
			(p :: any)[k] = v
		end
	end
	-- Roblox always draws a Ball part as a sphere the size of its smallest
	-- side, so a stretched ball (a fish body, a scoop of floss) needs a sphere
	-- mesh instead, which stretches to fit the part.
	if props.shape == "Ball" then
		local size = p.Size
		if math.abs(size.X - size.Y) > 0.01 or math.abs(size.Y - size.Z) > 0.01 then
			(p :: Part).Shape = Enum.PartType.Block
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
	end
	local natural = NATURAL[p.Name]
	if natural and (p.Material == Enum.Material.Slate or p.Material == Enum.Material.Limestone) then
		p.Material = natural
	end
	brickTint(p)
	p.Parent = parent
	return p
end

-- Tile one of our textures (art/textures) over some faces of a part.
-- studs = how big one copy of the picture is. colour tints it (multiplies).
-- Does nothing if that texture hasn't been uploaded.
function Build.texture(part: BasePart, name: string, studsU: number, studsV: number, faces: { Enum.NormalId }?, colour: Color3?): { Texture }
	local made = {}
	local surface = SURFACES[name]
	if surface then
		-- a PBR material does the job, on every face (keep a material that
		-- is already one of ours: a stone-textured cobble stays cobble)
		if surface.variant then
			part.Material = surface.material
			part.MaterialVariant = surface.variant
		elseif not PBR[part.Material] then
			part.Material = surface.material
			brickTint(part)
		end
		return made
	end
	local image = Images.get(Images.textures, name)
	if image == "" then
		return made
	end
	for _, face in faces or SIDE_FACES do
		local t = Instance.new("Texture")
		t.Name = "Tex_" .. name
		t.Texture = image
		t.Face = face
		t.StudsPerTileU = studsU
		t.StudsPerTileV = studsV
		t.Color3 = colour or Color3.new(1, 1, 1)
		t.Parent = part
		table.insert(made, t)
	end
	return made
end

-- Weathering: faint rain streaks and grime laid over a part's walls (a
-- second, see-through texture), one copy tall so the streaks run from the
-- top down. strength 0..1.
function Build.grime(part: BasePart, faces: { Enum.NormalId }?, strength: number?)
	local made = Build.texture(part, "grime", 14, part.Size.Y, faces or SIDE_FACES, Color3.fromRGB(45, 40, 35))
	for _, t in made do
		t.Transparency = 1 - (strength or 0.45)
	end
end

-- Stretch one picture once over a single face (posters, signs, decals).
function Build.decal(part: BasePart, name: string, face: Enum.NormalId, folder: { [string]: number }?): Decal?
	local image = Images.get(folder or Images.textures, name)
	if image == "" then
		return nil
	end
	local d = Instance.new("Decal")
	d.Name = "Decal_" .. name
	d.Texture = image
	d.Face = face
	d.Parent = part
	return d
end

-- A thin flat part lying on the ground with a picture on top (shells, footprints...).
function Build.groundDecal(parent: Instance, name: string, cf: CFrame, w: number, l: number): BasePart
	local p = Build.part(parent, {
		Name = "Ground_" .. name,
		Size = Vector3.new(w, 0.05, l),
		CFrame = cf,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	})
	Build.decal(p, name, Enum.NormalId.Top)
	return p
end

-- A text label painted on one face of a part.
function Build.label(part: BasePart, face: Enum.NormalId, text: string, colour: Color3?, bg: Color3?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.3
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = if bg then 0 else 1
	t.BackgroundColor3 = bg or Color3.new(1, 1, 1)
	t.TextColor3 = colour or Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.Text = text
	t.Parent = gui
	gui.Parent = part
	return t
end

-- A floating billboard above a part. Returns the label.
function Build.billboard(adornee: BasePart, text: string, height: number, sizeX: number?, sizeY: number?): TextLabel
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(sizeX or 8, sizeY or 3)
	bb.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	bb.Adornee = adornee
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.2
	t.Text = text
	t.Parent = bb
	bb.Parent = adornee
	return t
end

-- A thin string through a list of points (for bunting and fairy lights).
function Build.rope(parent: Instance, points: { Vector3 }, colour: Color3?)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local length = (b - a).Magnitude
		if length > 0.01 then
			Build.part(parent, {
				Name = "String",
				Size = Vector3.new(0.12, 0.12, length),
				CFrame = CFrame.lookAt((a + b) / 2, b),
				Color = colour or Color3.fromRGB(245, 245, 245),
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
			})
		end
	end
end

-- Proper bunting: a cord that sags between `a` and `b`, with triangular
-- fabric pennants (two mirrored wedges each) whose top edge sits on the
-- cord and follows its slope, each turned a touch as if in the breeze.
-- `opts`: size (pennant width, default 1.1), spacing (gap between pennant
-- centres, default 1.6), sag (default 4% of the span), colours, cord colour.
export type BuntingOpts = { size: number?, spacing: number?, sag: number?, colours: { Color3 }?, cord: Color3? }
local BUNTING_COLOURS = {
	Color3.fromRGB(225, 45, 55),
	Color3.fromRGB(250, 250, 245),
	Color3.fromRGB(35, 90, 185),
	Color3.fromRGB(250, 195, 40),
	Color3.fromRGB(60, 165, 90),
}
function Build.bunting(parent: Instance, a: Vector3, b: Vector3, opts: BuntingOpts?)
	local o: BuntingOpts = opts or {}
	local span = (b - a).Magnitude
	if span < 0.5 then
		return
	end
	local sag = o.sag or span * 0.04
	local w = o.size or 1.1
	local h = w * 1.15
	local spacing = o.spacing or w * 1.45
	local colours = o.colours or BUNTING_COLOURS
	local function at(t: number): Vector3
		return a:Lerp(b, t) - Vector3.new(0, 4 * sag * t * (1 - t), 0)
	end
	local segments = math.max(4, math.floor(span / 2))
	local cord = {}
	for i = 0, segments do
		table.insert(cord, at(i / segments))
	end
	Build.rope(parent, cord, o.cord or Color3.fromRGB(235, 232, 220))
	local count = math.max(1, math.floor((span - w) / spacing))
	local start = (span - (count - 1) * spacing) / 2
	local r = Random.new(math.floor(a.X * 7 + a.Z * 13 + b.X))
	for i = 0, count - 1 do
		local t = (start + i * spacing) / span
		local top = at(t) - Vector3.new(0, 0.07, 0)
		local u = (at(math.min(1, t + 0.01)) - at(math.max(0, t - 0.01))).Unit
		local v = (Vector3.yAxis - u * u:Dot(Vector3.yAxis)).Unit
		-- swing a little about the cord
		local swing = CFrame.fromAxisAngle(u, math.rad(r:NextNumber(-14, 14)))
		v = swing:VectorToWorldSpace(v)
		local colour = colours[(i % #colours) + 1]
		for side = -1, 1, 2 do
			-- wedge: right angle at its bottom-back edge, legs along -Z and +Y
			local zAxis = u * -side
			local yAxis = -v
			local xAxis = yAxis:Cross(zAxis)
			local centre = top + yAxis * (h / 2) - zAxis * (w / 4)
			local half = Instance.new("WedgePart")
			half.Name = "Pennant"
			half.Anchored = true
			half.CanCollide = false
			half.CanQuery = false
			half.CanTouch = false
			half.CastShadow = false
			half.Material = Enum.Material.Fabric
			half.Color = colour
			half.Size = Vector3.new(0.04, h, w / 2)
			half.CFrame = CFrame.fromMatrix(centre, xAxis, yAxis, zAxis)
			half.Parent = parent
		end
	end
end

-- Weld every BasePart in a model to its root so the whole thing moves together.
function Build.weldTo(root: BasePart, parts: { BasePart })
	for _, p in parts do
		if p ~= root then
			p.Anchored = false
			p.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = p
			w.Parent = p
		end
	end
end

return Build
