--!strict
-- Small helpers for building chunky low-poly things out of plain parts.

local Build = {}

export type PartProps = { [string]: any }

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
	p.Parent = parent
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
