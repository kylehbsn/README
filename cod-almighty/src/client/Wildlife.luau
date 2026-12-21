--!strict
-- Scenery wildlife drawn on each device only: seagulls gliding in lazy
-- circles high over the beach, and butterflies fluttering over the park
-- flower beds. Pure decoration: nothing can be touched, clicked or bumped
-- into, and it has nothing to do with the gulls that try to pinch chips.

local RunService = game:GetService("RunService")

local Wildlife = {}

local function bit(parent: Instance, name: string, size: Vector3, colour: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = colour
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

type Flier = {
	parts: { Part },
	offsets: { CFrame },
	wings: { number }, -- which parts flap: index -> side (-1 left, 1 right)
	centre: Vector3,
	radius: number,
	height: number,
	speed: number,
	phase: number,
	flap: number,
	span: number,
}

local fliers: { Flier } = {}

local function gull(folder: Instance, centre: Vector3, r: Random)
	local white = Color3.fromRGB(245, 245, 245)
	local grey = Color3.fromRGB(170, 175, 185)
	local body = bit(folder, "SkyGullBody", Vector3.new(0.7, 0.6, 2), white)
	local head = bit(folder, "SkyGullHead", Vector3.new(0.5, 0.5, 0.5), white)
	local beak = bit(folder, "SkyGullBeak", Vector3.new(0.15, 0.15, 0.4), Color3.fromRGB(250, 190, 40))
	local left = bit(folder, "SkyGullWing", Vector3.new(2.2, 0.1, 0.9), grey)
	local right = bit(folder, "SkyGullWing", Vector3.new(2.2, 0.1, 0.9), grey)
	table.insert(fliers, {
		parts = { body, head, beak, left, right },
		offsets = { CFrame.new(), CFrame.new(0, 0.2, -1.1), CFrame.new(0, 0.15, -1.5), CFrame.new(-1.3, 0.1, 0), CFrame.new(1.3, 0.1, 0) },
		wings = { [4] = -1, [5] = 1 },
		centre = centre,
		radius = r:NextNumber(18, 40),
		height = r:NextNumber(0, 10),
		speed = r:NextNumber(0.08, 0.16) * (if r:NextNumber() < 0.5 then -1 else 1),
		phase = r:NextNumber(0, math.pi * 2),
		flap = r:NextNumber(3, 4.5),
		span = 0.35,
	})
end

local BUTTERFLY = { Color3.fromRGB(255, 200, 60), Color3.fromRGB(240, 120, 160), Color3.fromRGB(150, 190, 255), Color3.fromRGB(255, 255, 250) }

local function butterfly(folder: Instance, centre: Vector3, r: Random)
	local colour = BUTTERFLY[r:NextInteger(1, #BUTTERFLY)]
	local left = bit(folder, "ButterflyWing", Vector3.new(0.45, 0.05, 0.4), colour)
	local right = bit(folder, "ButterflyWing", Vector3.new(0.45, 0.05, 0.4), colour)
	table.insert(fliers, {
		parts = { left, right },
		offsets = { CFrame.new(-0.22, 0, 0), CFrame.new(0.22, 0, 0) },
		wings = { [1] = -1, [2] = 1 },
		centre = centre,
		radius = r:NextNumber(1.5, 4),
		height = r:NextNumber(0, 1.5),
		speed = r:NextNumber(0.4, 0.8) * (if r:NextNumber() < 0.5 then -1 else 1),
		phase = r:NextNumber(0, math.pi * 2),
		flap = r:NextNumber(10, 14),
		span = 1.1,
	})
end

function Wildlife.start()
	local folder = Instance.new("Folder")
	folder.Name = "Wildlife"
	folder.Parent = workspace
	local r = Random.new()
	-- gulls high over the beach and the sea
	for k = 1, 10 do
		gull(folder, Vector3.new(-300 + k * 55 + r:NextNumber(-20, 20), 38 + r:NextNumber(0, 14), r:NextNumber(30, 120)), r)
	end
	-- butterflies over the park flower beds at each end
	local town = workspace:WaitForChild("Seafront", 30)
	local beds = {}
	if town then
		for _, inst in town:GetDescendants() do
			if inst:IsA("BasePart") and inst.Name == "FlowerBed" then
				table.insert(beds, inst.Position)
			end
		end
	end
	for i, at in beds do
		if i % 2 == 0 then
			butterfly(folder, at + Vector3.new(0, 2, 0), r)
		end
	end

	local camera = workspace.CurrentCamera
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		local view = camera.CFrame.Position
		local parts, frames = {}, {}
		for _, f in fliers do
			local a = f.phase + t * f.speed
			local pos = f.centre + Vector3.new(math.cos(a) * f.radius, f.height + math.sin(t * 0.7 + f.phase) * 1.2, math.sin(a) * f.radius)
			if (pos - view).Magnitude > 450 then
				continue -- too far away to see: don't bother moving it
			end
			-- face along the circle, banking a little into the turn
			local ahead = Vector3.new(-math.sin(a), 0, math.cos(a)) * math.sign(f.speed)
			local cf = CFrame.lookAt(pos, pos + ahead) * CFrame.Angles(0, 0, -0.25 * math.sign(f.speed))
			-- gulls mostly glide, with a few flaps now and then
			local beat = math.sin(t * f.flap + f.phase)
			local flapping = f.span > 0.5 or math.sin(t * 0.5 + f.phase) > 0.4
			local angle = if flapping then beat * f.span else 0.08
			for i, part in f.parts do
				local side = f.wings[i]
				local off = f.offsets[i]
				if side then
					-- hinge each wing at the body
					local hinge = CFrame.new(side * 0.1, off.Y, off.Z)
					off = hinge * CFrame.Angles(0, 0, side * angle) * CFrame.new(off.X - side * 0.1, 0, 0)
				end
				table.insert(parts, part)
				table.insert(frames, cf * off)
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Wildlife
