--!strict
-- Seaside life drawn on each device only (so it costs the server nothing
-- and nothing here can be bumped into or touches money):
--  * People strolling the promenade: some eating chips, dog walkers,
--    prams, children, and cyclists in the cycle lane. Paddlers at the
--    water's edge. Now and then a gull swoops down and pinches a chip.
--  * Sea traffic: sailing boats, a trawler with gulls in tow, a jet ski,
--    and the lifeboat launching down its slipway now and again.
--  * The funfair turning (carousel, dodgems, windmills), washing and
--    flags in the breeze, flashing harbour and lifeboat lights.
--  * The ice cream van's chime, sandy footprints behind you on the beach
--    and a bit of litter blowing along the prom.
-- Bodies come from ReplicatedStorage.FolkTemplates (made by server/Folk).

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Sounds = require(script.Parent.Sounds)

local Life = {}

local RANGE = 260 -- only move things this close to the camera
local WALKER_TAG = "CodWalker"

local folder: Folder

local function bit(name: string, size: Vector3, colour: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = colour
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

local function cameraPos(): Vector3
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

-- Walkers ---------------------------------------------------------------------

type Prop = { part: BasePart, offset: CFrame }
type Walker = {
	model: Model,
	root: BasePart,
	height: number,
	role: string,
	-- walks to and fro along x between x0 and x1 on lane z
	x: number,
	z: number,
	x0: number,
	x1: number,
	dir: number,
	speed: number,
	y: number,
	pause: number,
	props: { Prop },
	dog: { Prop }?,
	bob: number,
}

local walkers: { Walker } = {}

local function addProp(w: Walker, part: BasePart, offset: CFrame)
	table.insert(w.props, { part = part, offset = offset })
end

local function dogFor(w: Walker, r: Random)
	local coats = { Color3.fromRGB(240, 230, 210), Color3.fromRGB(60, 45, 35), Color3.fromRGB(190, 130, 70), Color3.fromRGB(30, 30, 30) }
	local coat = coats[r:NextInteger(1, #coats)]
	local s = r:NextNumber(0.8, 1.2)
	local list: { Prop } = {}
	local function add(p: BasePart, off: CFrame)
		table.insert(list, { part = p, offset = off })
	end
	-- a dog about 40-50 cm tall, trotting at the walker's side
	local side = CFrame.new(2.2, 0, -1.2)
	add(bit("Dog", Vector3.new(0.9, 0.9, 2.2) * s, coat), side * CFrame.new(0, 1.3 * s, 0))
	add(bit("Dog", Vector3.new(0.8, 0.8, 0.9) * s, coat), side * CFrame.new(0, 1.9 * s, -1.3 * s))
	add(bit("Dog", Vector3.new(0.4, 0.35, 0.5) * s, Color3.fromRGB(30, 25, 25)), side * CFrame.new(0, 1.75 * s, -1.95 * s))
	add(bit("Dog", Vector3.new(0.2, 0.2, 0.9) * s, coat), side * CFrame.new(0, 1.8 * s, 1.3 * s) * CFrame.Angles(0.7, 0, 0))
	for _, dz in { -0.75, 0.75 } do
		for _, dx in { -0.3, 0.3 } do
			add(bit("DogLeg", Vector3.new(0.25, 0.9 * s, 0.25), coat), side * CFrame.new(dx * s, 0.45 * s, dz * s))
		end
	end
	w.dog = list
	-- the lead, from the hand to the collar
	local lead = bit("Lead", Vector3.new(0.08, 0.08, 2.6), Color3.fromRGB(200, 40, 40))
	addProp(w, lead, CFrame.new(1.4, 1.9 - w.height, -0.6) * CFrame.Angles(0.55, 1, 0))
end

local function pramFor(w: Walker)
	local navy = Color3.fromRGB(40, 50, 90)
	addProp(w, bit("Pram", Vector3.new(1.8, 1.6, 2.8), navy), CFrame.new(0, 2.1 - w.height, -2.6))
	addProp(w, bit("PramHood", Vector3.new(1.9, 1.2, 1.2), navy), CFrame.new(0, 3.2 - w.height, -2) * CFrame.Angles(-0.4, 0, 0))
	addProp(w, bit("PramHandle", Vector3.new(1.6, 0.15, 0.15), Color3.fromRGB(200, 200, 205), Enum.Material.Metal), CFrame.new(0, 3.3 - w.height, -1.1))
	for _, dx in { -0.85, 0.85 } do
		for _, dz in { -3.6, -1.6 } do
			addProp(w, bit("PramWheel", Vector3.new(0.15, 1, 1), Color3.fromRGB(30, 30, 30), nil, Enum.PartType.Cylinder), CFrame.new(dx, 0.5 - w.height, dz))
		end
	end
end

local function bikeFor(w: Walker)
	local frame = Color3.fromRGB(40, 120, 200)
	-- the rider sits up on the saddle
	addProp(w, bit("BikeFrame", Vector3.new(0.2, 0.2, 3.2), frame, Enum.Material.Metal), CFrame.new(0, 2 - w.height, -0.4))
	addProp(w, bit("BikeSeatPost", Vector3.new(0.2, 1.4, 0.2), frame, Enum.Material.Metal), CFrame.new(0, 2.5 - w.height, 0.6))
	addProp(w, bit("BikeBars", Vector3.new(1.6, 0.15, 0.15), Color3.fromRGB(40, 40, 40), Enum.Material.Metal), CFrame.new(0, 3.4 - w.height, -1.7))
	addProp(w, bit("BikeFork", Vector3.new(0.15, 2.2, 0.15), frame, Enum.Material.Metal), CFrame.new(0, 2.3 - w.height, -1.8) * CFrame.Angles(0.2, 0, 0))
	for _, dz in { -2, 1.2 } do
		addProp(w, bit("BikeWheel", Vector3.new(0.12, 2.2, 2.2), Color3.fromRGB(25, 25, 25), nil, Enum.PartType.Cylinder), CFrame.new(0, 1.1 - w.height, dz) * CFrame.Angles(0, math.pi / 2, 0))
	end
end

local function spawnWalker(template: Model, r: Random, lane: number, x0: number, x1: number, y: number, speed: number)
	local model = template:Clone()
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		model:Destroy()
		return
	end
	local role = (model:GetAttribute("Role") :: string?) or "stroll"
	local height = (model:GetAttribute("RootHeight") :: number?) or 3
	if role == "cycle" then
		height = ((model:GetAttribute("HipDrop") :: number?) or 1) + 3.1
	end
	local w: Walker = {
		model = model,
		root = root,
		height = height,
		role = role,
		x = r:NextNumber(x0, x1),
		z = lane,
		x0 = x0,
		x1 = x1,
		dir = if r:NextNumber() < 0.5 then 1 else -1,
		speed = speed,
		y = y,
		pause = 0,
		props = {},
		bob = 0,
	}
	if role == "dog" then
		dogFor(w, r)
	elseif role == "pram" then
		pramFor(w)
	elseif role == "cycle" then
		bikeFor(w)
	end
	root.CFrame = CFrame.new(w.x, y + height, lane)
	model.Parent = folder
	CollectionService:AddTag(model, WALKER_TAG)
	table.insert(walkers, w)
end

local function stepWalkers(dt: number, eye: Vector3)
	for _, w in walkers do
		if w.pause > 0 then
			w.pause -= dt
		else
			w.x += w.dir * w.speed * dt
			if w.x > w.x1 then
				w.dir = -1
				w.pause = 1.5
			elseif w.x < w.x0 then
				w.dir = 1
				w.pause = 1.5
			end
		end
		local pos = Vector3.new(w.x, w.y + w.height, w.z)
		if (pos - eye).Magnitude > RANGE then
			continue
		end
		local cf = CFrame.lookAt(pos, pos + Vector3.new(w.dir, 0, 0))
		w.root.CFrame = cf
		for _, p in w.props do
			p.part.CFrame = cf * p.offset
		end
		local dog = w.dog
		if dog then
			local trot = math.abs(math.sin(os.clock() * 9)) * 0.15
			for _, p in dog do
				p.part.CFrame = cf * CFrame.new(0, trot - w.height, 0) * p.offset
			end
		end
	end
end

-- Paddlers in the shallows at the water's edge.
local paddlers: { { model: Model, root: BasePart, base: Vector3, height: number, seed: number } } = {}

local function stepPaddlers(t: number, eye: Vector3, tideZ: number)
	for _, p in paddlers do
		local x = p.base.X + math.sin(t * 0.12 + p.seed) * 14
		local z = tideZ + 1.5 + math.sin(t * 0.3 + p.seed) * 1.2
		local pos = Vector3.new(x, -2.6 + p.height, z)
		if (pos - eye).Magnitude < RANGE then
			local dx = math.cos(t * 0.12 + p.seed)
			p.root.CFrame = CFrame.lookAt(pos, pos + Vector3.new(dx, 0, 0.3))
		end
	end
end

-- A gull swooping on someone's chips ---------------------------------------

local function swoop(target: Walker)
	local white = Color3.fromRGB(245, 245, 245)
	local body = bit("SwoopGull", Vector3.new(0.8, 0.7, 2.2), white)
	local head = bit("SwoopGull", Vector3.new(0.55, 0.55, 0.55), white)
	local beak = bit("SwoopGull", Vector3.new(0.15, 0.15, 0.45), Color3.fromRGB(250, 190, 40))
	local wings = {
		bit("SwoopWing", Vector3.new(2.4, 0.1, 1), Color3.fromRGB(170, 175, 185)),
		bit("SwoopWing", Vector3.new(2.4, 0.1, 1), Color3.fromRGB(170, 175, 185)),
	}
	local chip = bit("StolenChip", Vector3.new(0.18, 0.18, 0.8), Color3.fromRGB(255, 210, 90))
	chip.Transparency = 1
	local hand = target.model:FindFirstChild("RightHand") :: BasePart?
	local startAt = target.root.Position + Vector3.new(-30 * target.dir, 26, 24)
	local endAt = target.root.Position + Vector3.new(40 * target.dir, 30, 40)
	local duration = 3.2
	local t0 = os.clock()
	local grabbed = false
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local s = (os.clock() - t0) / duration
		if s >= 1 or not target.model.Parent then
			conn:Disconnect()
			for _, p in { body, head, beak, chip, wings[1], wings[2] } do
				p:Destroy()
			end
			return
		end
		local grab = if hand then hand.Position else target.root.Position + Vector3.new(0, 1, 0)
		-- down to the hand on a curve, then up and away
		local pos: Vector3
		if s < 0.5 then
			local k = s / 0.5
			pos = startAt:Lerp(grab, k) + Vector3.new(0, math.sin(k * math.pi) * 4, 0)
		else
			local k = (s - 0.5) / 0.5
			pos = grab:Lerp(endAt, k * k)
			if not grabbed then
				grabbed = true
				chip.Transparency = 0
				local chips = target.model:FindFirstChild("ConeChips")
				if chips and chips:IsA("BasePart") then
					chips.Transparency = 1
					task.delay(25, function()
						chips.Transparency = 0
					end)
				end
				Sounds.at("Squawk", body, 60, 0.4)
			end
		end
		local ahead = if s < 0.5 then grab - startAt else endAt - grab
		local cf = CFrame.lookAt(pos, pos + ahead)
		body.CFrame = cf
		head.CFrame = cf * CFrame.new(0, 0.25, -1.2)
		beak.CFrame = cf * CFrame.new(0, 0.2, -1.6)
		chip.CFrame = cf * CFrame.new(0, 0.1, -2) * CFrame.Angles(0, math.pi / 2, 0)
		local flap = math.sin(os.clock() * 14) * 0.6
		wings[1].CFrame = cf * CFrame.new(-0.1, 0.1, 0) * CFrame.Angles(0, 0, -flap) * CFrame.new(-1.2, 0, 0)
		wings[2].CFrame = cf * CFrame.new(0.1, 0.1, 0) * CFrame.Angles(0, 0, flap) * CFrame.new(1.2, 0, 0)
	end)
end

local function gullThief()
	while true do
		task.wait(18 + math.random() * 22)
		local eye = cameraPos()
		local choices: { Walker } = {}
		for _, w in walkers do
			local chips = w.model:FindFirstChild("ConeChips")
			if w.role == "eat" and chips and chips:IsA("BasePart") and chips.Transparency == 0 and (w.root.Position - eye).Magnitude < 90 then
				table.insert(choices, w)
			end
		end
		if #choices > 0 then
			swoop(choices[math.random(1, #choices)])
		end
	end
end

-- Sea traffic ---------------------------------------------------------------

type Boat = { parts: { Prop }, x: number, z: number, speed: number, kind: string, seed: number }
local boats: { Boat } = {}

local function boat(kind: string, z: number, x: number, speed: number, colour: Color3): Boat
	local b: Boat = { parts = {}, x = x, z = z, speed = speed, kind = kind, seed = math.random() * 10 }
	local function add(p: BasePart, off: CFrame)
		table.insert(b.parts, { part = p, offset = off })
	end
	local white = Color3.fromRGB(250, 250, 245)
	if kind == "sail" then
		-- a small yacht, about 8 m long, front along +x
		add(bit("YachtHull", Vector3.new(22, 2.6, 6), white), CFrame.new(0, 0.6, 0))
		add(bit("YachtStripe", Vector3.new(22.05, 0.5, 6.05), colour), CFrame.new(0, 1.2, 0))
		add(bit("YachtBow", Vector3.new(6, 2.6, 4), white, nil, nil), CFrame.new(13, 0.6, 0) * CFrame.Angles(0, math.rad(45), 0))
		add(bit("YachtCabin", Vector3.new(7, 1.6, 4), white), CFrame.new(-2, 2.6, 0))
		add(bit("Mast", Vector3.new(0.4, 26, 0.4), Color3.fromRGB(220, 220, 225), Enum.Material.Metal), CFrame.new(2, 14.5, 0))
		local sail = Instance.new("WedgePart")
		sail.Name = "Sail"
		sail.Size = Vector3.new(0.15, 22, 10)
		sail.Color = Color3.fromRGB(250, 248, 240)
		sail.Material = Enum.Material.Fabric
		sail.Anchored = true
		sail.CanCollide = false
		sail.CanQuery = false
		sail.CanTouch = false
		sail.Parent = folder
		add(sail, CFrame.new(-3.2, 14, 0) * CFrame.Angles(0, -math.pi / 2, 0))
		local jib = sail:Clone()
		jib.Size = Vector3.new(0.15, 18, 7)
		jib.Color = colour
		jib.Parent = folder
		add(jib, CFrame.new(5.6, 12, 0) * CFrame.Angles(0, math.pi / 2, 0))
	elseif kind == "trawler" then
		add(bit("TrawlerHull", Vector3.new(40, 5, 11), colour), CFrame.new(0, 0.5, 0))
		add(bit("TrawlerBand", Vector3.new(40.05, 0.6, 11.05), white), CFrame.new(0, 2.7, 0))
		add(bit("TrawlerBow", Vector3.new(8, 5, 8), colour), CFrame.new(20, 0.5, 0) * CFrame.Angles(0, math.rad(45), 0))
		add(bit("Wheelhouse", Vector3.new(9, 7, 8), white), CFrame.new(8, 6.5, 0))
		add(bit("WheelhouseGlass", Vector3.new(9.05, 1.6, 8.05), Color3.fromRGB(60, 80, 100), Enum.Material.Glass), CFrame.new(8, 8, 0))
		add(bit("Gantry", Vector3.new(0.6, 14, 10), Color3.fromRGB(240, 140, 40), Enum.Material.Metal), CFrame.new(-16, 9, 0))
		add(bit("Mast", Vector3.new(0.5, 16, 0.5), white, Enum.Material.Metal), CFrame.new(3, 12, 0))
		add(bit("Nets", Vector3.new(6, 2, 7), Color3.fromRGB(60, 120, 90), Enum.Material.Fabric), CFrame.new(-10, 4, 0))
		-- gulls circling behind
		for k = 0, 4 do
			add(bit("TrawlerGull", Vector3.new(2.2, 0.15, 0.8), Color3.fromRGB(240, 240, 240)), CFrame.new(-18 - k * 3, 16 + k * 2, (k % 2) * 6 - 3))
		end
	elseif kind == "jetski" then
		add(bit("JetSki", Vector3.new(6, 1.4, 2.6), colour), CFrame.new(0, 0.3, 0))
		add(bit("JetSkiSeat", Vector3.new(2.6, 0.8, 1.6), Color3.fromRGB(30, 30, 30)), CFrame.new(-0.8, 1.3, 0))
		add(bit("JetSkiRider", Vector3.new(1.4, 2.6, 1.6), Color3.fromRGB(30, 30, 40)), CFrame.new(-0.6, 2.8, 0))
		add(bit("JetSkiHead", Vector3.new(1, 1, 1), Color3.fromRGB(250, 200, 40), nil, Enum.PartType.Ball), CFrame.new(-0.4, 4.6, 0))
		local spray = bit("Spray", Vector3.new(0.2, 0.2, 0.2), white)
		spray.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Rate = 30
		e.Lifetime = NumberRange.new(0.5, 0.9)
		e.Speed = NumberRange.new(4, 8)
		e.SpreadAngle = Vector2.new(30, 30)
		e.Size = NumberSequence.new(0.6, 2)
		e.Transparency = NumberSequence.new(0.3, 1)
		e.Color = ColorSequence.new(Color3.fromRGB(240, 250, 255))
		e.EmissionDirection = Enum.NormalId.Back
		e.Parent = spray
		add(spray, CFrame.new(-3.2, 0, 0))
	end
	table.insert(boats, b)
	return b
end

local SEA_Y = -2.4

local function stepBoats(t: number, dt: number, eye: Vector3)
	for _, b in boats do
		local cf: CFrame
		if b.kind == "jetski" then
			-- zipping round in a long loop out past the piers
			local a = t * b.speed + b.seed
			local pos = Vector3.new(b.x + math.cos(a) * 70, SEA_Y + math.sin(t * 6) * 0.15, b.z + math.sin(a * 2) * 25)
			local ahead = Vector3.new(-math.sin(a) * 70, 0, math.cos(a * 2) * 50)
			cf = CFrame.lookAt(pos, pos + ahead) * CFrame.Angles(0, math.pi / 2, math.sin(a) * 0.25)
		else
			b.x += b.speed * dt
			if b.x > 720 then
				b.x = -720
			elseif b.x < -720 then
				b.x = 720
			end
			local bob = math.sin(t * 0.9 + b.seed) * 0.4
			cf = CFrame.new(b.x, SEA_Y + bob, b.z) * (if b.speed < 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity) * CFrame.Angles(math.sin(t * 0.7 + b.seed) * 0.04, 0, math.sin(t * 0.8 + b.seed) * 0.03)
		end
		if (cf.Position - eye).Magnitude > 900 then
			continue
		end
		for i, p in b.parts do
			local off = p.offset
			if p.part.Name == "TrawlerGull" then
				-- wheel about behind the boat
				off = off * CFrame.new(math.sin(t * 1.3 + i) * 4, math.sin(t * 2 + i) * 1.5, math.cos(t * 1.3 + i) * 4) * CFrame.Angles(0, 0, math.sin(t * 8 + i) * 0.3)
			end
			p.part.CFrame = cf * off
		end
	end
end

-- The lifeboat: out of the station, down the slipway and away to sea, then
-- back again later.
local function lifeboat(boatModel: Model)
	local home = boatModel:GetAttribute("Home") :: CFrame?
	local top = boatModel:GetAttribute("SlipTop") :: Vector3?
	local slipEnd = boatModel:GetAttribute("SlipEnd") :: Vector3?
	if not home or not top or not slipEnd then
		return
	end
	local facing = CFrame.Angles(0, math.pi, 0) -- its bow points out to sea (+z)
	local function go(from: Vector3, to: Vector3, seconds: number, tilt: number)
		local t0 = os.clock()
		while true do
			local k = math.min(1, (os.clock() - t0) / seconds)
			local p = from:Lerp(to, k * k * (3 - 2 * k))
			local look = (to - from) * Vector3.new(1, 0, 1)
			local cf = if look.Magnitude > 0.1 then CFrame.lookAt(p, p + look) else CFrame.new(p) * facing
			boatModel:PivotTo(cf * CFrame.Angles(tilt, 0, 0) * CFrame.Angles(0, math.pi, 0))
			if k >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
	end
	local out = Vector3.new(slipEnd.X - 20, SEA_Y + 0.6, slipEnd.Z + 30)
	local far = Vector3.new(slipEnd.X - 120, SEA_Y + 0.6, slipEnd.Z + 260)
	while boatModel.Parent do
		task.wait(240 + math.random() * 180)
		local home3 = home.Position
		go(home3, top, 4, 0)
		local slope = math.atan2(top.Y - slipEnd.Y, slipEnd.Z - top.Z)
		go(top, slipEnd, 5, -slope)
		go(slipEnd, out, 6, 0)
		go(out, far, 30, 0)
		task.wait(40)
		go(far, out, 30, 0)
		go(out, slipEnd, 6, 0)
		-- hauled back up the slip by the winch
		go(slipEnd, top, 10, slope)
		go(top, home3, 4, 0)
		boatModel:PivotTo(home)
	end
end

-- Things that turn, sway and flash ------------------------------------------

type Spinner = { centre: Vector3, axis: string, speed: number, parts: { BasePart }, offsets: { CFrame }, bob: { number }, phase: { number } }
local spinners: { Spinner } = {}
type Dodgem = { model: Model, parts: { BasePart }, offsets: { CFrame }, min: Vector3, max: Vector3, seed: number }
local dodgems: { Dodgem } = {}
local washing: { { part: BasePart, hang: Vector3, seed: number } } = {}
local flutters: { { part: BasePart, base: CFrame, seed: number } } = {}
local flashers: { BasePart } = {}

local function addSpinner(f: Instance)
	local centre = f:GetAttribute("Centre")
	if typeof(centre) ~= "Vector3" then
		return
	end
	local parts: { BasePart }, offsets: { CFrame }, bobs: { number }, phases: { number } = {}, {}, {}, {}
	local s: Spinner = {
		centre = centre,
		axis = (f:GetAttribute("Axis") :: string?) or "Y",
		speed = (f:GetAttribute("Speed") :: number?) or 0.5,
		parts = parts,
		offsets = offsets,
		bob = bobs,
		phase = phases,
	}
	local pivot = CFrame.new(centre)
	for _, d in f:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			table.insert(offsets, (pivot:ToObjectSpace(d.CFrame)))
			local bob = d:GetAttribute("Bob")
			local phase = d:GetAttribute("BobPhase")
			table.insert(bobs, if type(bob) == "number" then bob else 0)
			table.insert(phases, if type(phase) == "number" then phase else 0)
		end
	end
	table.insert(spinners, s)
end

local function addDodgem(m: Instance)
	local primary = if m:IsA("Model") then m.PrimaryPart else nil
	if not m:IsA("Model") or not primary then
		return
	end
	local min, max = m:GetAttribute("ArenaMin"), m:GetAttribute("ArenaMax")
	if typeof(min) ~= "Vector3" or typeof(max) ~= "Vector3" then
		return
	end
	local base = primary.CFrame
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	local d: Dodgem = { model = m, parts = parts, offsets = offsets, min = min, max = max, seed = (m:GetAttribute("Seed") :: number?) or 1 }
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			table.insert(offsets, (base:ToObjectSpace(p.CFrame)))
		end
	end
	table.insert(dodgems, d)
	m:SetAttribute("BaseY", base.Position.Y)
end

local function stepRides(t: number, eye: Vector3)
	local parts, frames = {}, {}
	for _, s in spinners do
		if (s.centre - eye).Magnitude > RANGE then
			continue
		end
		local a = t * s.speed
		local turn = if s.axis == "X" then CFrame.Angles(a, 0, 0) else CFrame.Angles(0, a, 0)
		local pivot = CFrame.new(s.centre) * turn
		for i, p in s.parts do
			local off = s.offsets[i]
			local bob = s.bob[i]
			if bob ~= 0 then
				-- the horses rise and fall as they go round
				off = CFrame.new(0, math.sin(t * 2 + s.phase[i]) * bob * 0.5, 0) * off
			end
			table.insert(parts, p)
			table.insert(frames, pivot * off)
		end
	end
	for _, d in dodgems do
		local mid = (d.min + d.max) / 2
		if (mid - eye).Magnitude > RANGE then
			continue
		end
		local half = (d.max - d.min) / 2
		local k = d.seed
		-- wandering round the track on a looping path (they bump now and then)
		local function at(time: number): Vector3
			return Vector3.new(
				mid.X + half.X * math.sin(time * (0.21 + k * 0.03) + k * 1.7) * math.cos(time * 0.07 + k),
				0,
				mid.Z + half.Z * math.sin(time * (0.33 + k * 0.025) + k * 2.3)
			)
		end
		local p0, p1 = at(t), at(t + 0.1)
		local y = d.model:GetAttribute("BaseY") :: number
		local pos = Vector3.new(p0.X, y, p0.Z)
		local cf = CFrame.lookAt(pos, pos + (p1 - p0) * Vector3.new(1, 0, 1) + Vector3.new(0, 0, 0.0001))
		for i, p in d.parts do
			table.insert(parts, p)
			table.insert(frames, cf * d.offsets[i])
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- washing on the line and flags in the breeze
	for _, w in washing do
		if (w.hang - eye).Magnitude < 200 then
			local h = w.part.Size.Y
			w.part.CFrame = CFrame.new(w.hang) * CFrame.Angles(math.sin(t * 1.7 + w.seed) * 0.28 + 0.12, 0, 0) * CFrame.new(0, -h / 2, 0)
		end
	end
	for _, f in flutters do
		if (f.base.Position - eye).Magnitude < 200 then
			f.part.CFrame = f.base * CFrame.Angles(0, math.sin(t * 5 + f.seed) * 0.15, 0)
		end
	end
	local on = math.floor(t * 1.2) % 2 == 0
	for _, p in flashers do
		p.Transparency = if on then 0 else 0.85
	end
end

-- Footprints in the sand ----------------------------------------------------

local lastPrint: Vector3? = nil
local printSide = 1
local function footprints()
	local player = Players.LocalPlayer
	while true do
		task.wait(0.15)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.FloorMaterial == Enum.Material.Sand then
			local pos = root.Position
			local last = lastPrint
			if not last or (pos - last).Magnitude > 1.6 then
				local dir = if last then (pos - last) * Vector3.new(1, 0, 1) else root.CFrame.LookVector
				if dir.Magnitude > 0.01 then
					lastPrint = pos
					printSide = -printSide
					local hip = humanoid.HipHeight + root.Size.Y / 2
					local ground = pos - Vector3.new(0, hip, 0)
					local cf = CFrame.lookAt(ground, ground + dir) * CFrame.new(printSide * 0.45, 0.03, 0)
					local print = bit("Footprint", Vector3.new(0.5, 0.04, 1), Color3.fromRGB(200, 165, 105), Enum.Material.Sand)
					print.CFrame = cf
					print.Transparency = 0.25
					TweenService:Create(print, TweenInfo.new(14, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
					Debris:AddItem(print, 14.5)
				end
			end
		else
			lastPrint = nil
		end
	end
end

-- Litter: a chip paper and a crisp packet tumbling along the prom.
local litter: { { part: BasePart, x: number, z: number, seed: number } } = {}
local function stepLitter(t: number, dt: number, eye: Vector3)
	for _, l in litter do
		l.x += dt * (2 + math.sin(t * 0.8 + l.seed) * 1.6)
		if l.x > eye.X + 70 then
			l.x = eye.X - 70
		elseif l.x < eye.X - 70 then
			l.x = eye.X + 60
		end
		local hop = math.max(0, math.sin(t * 2.3 + l.seed)) * 0.8
		l.part.CFrame = CFrame.new(l.x, 0.15 + hop, l.z + math.sin(t * 0.5 + l.seed) * 2) * CFrame.Angles(t * 2 + l.seed, t * 1.3, 0)
	end
end

-- Ice cream chime from the van now and then ---------------------------------
local function chime()
	local seafront = workspace:WaitForChild("Seafront", 60)
	if not seafront then
		return
	end
	while true do
		task.wait(70 + math.random() * 50)
		local van = seafront:FindFirstChild("IceVanBody", true)
		if van and van:IsA("BasePart") and (van.Position - cameraPos()).Magnitude < 160 then
			Sounds.at("IceCreamChime", van, 140, 0.5)
		end
	end
end

function Life.start()
	folder = Instance.new("Folder")
	folder.Name = "SeasideLife"
	folder.Parent = workspace
	local r = Random.new()

	-- turning, swaying and flashing things built by the server
	local function track(tag: string, fn: (Instance) -> ())
		for _, inst in CollectionService:GetTagged(tag) do
			fn(inst)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
	end
	track("Spinner", addSpinner)
	track("Dodgem", addDodgem)
	track("Washing", function(inst)
		local hang = inst:GetAttribute("Hang")
		if inst:IsA("BasePart") and typeof(hang) == "Vector3" then
			table.insert(washing, { part = inst, hang = hang, seed = math.random() * 10 })
		end
	end)
	track("Flutter", function(inst)
		if inst:IsA("BasePart") then
			table.insert(flutters, { part = inst, base = inst.CFrame, seed = math.random() * 10 })
		end
	end)
	track("Lifeboat", function(inst)
		if inst:IsA("Model") then
			task.spawn(lifeboat, inst)
		end
	end)
	local seafront = workspace:WaitForChild("Seafront", 60)
	if seafront then
		for _, d in seafront:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Flash") == true then
				table.insert(flashers, d)
			end
		end
	end

	-- sea traffic, well out beyond the piers
	boat("sail", 250, -300, 3.2, Color3.fromRGB(40, 90, 180))
	boat("sail", 330, 200, -2.6, Color3.fromRGB(220, 60, 60))
	boat("sail", 390, -600, 2.2, Color3.fromRGB(250, 200, 40))
	boat("trawler", 300, 500, -4, Color3.fromRGB(40, 70, 130))
	boat("jetski", 200, 120, 0.12, Color3.fromRGB(250, 120, 40))

	-- litter
	for k = 1, 3 do
		local p = bit("Litter", if k == 1 then Vector3.new(0.9, 0.05, 1.1) else Vector3.new(0.6, 0.12, 0.8), if k == 1 then Color3.fromRGB(240, 235, 215) else Color3.fromRGB(220, 60, 60))
		table.insert(litter, { part = p, x = k * 30, z = 5 + k * 2.5, seed = k * 3.1 })
	end

	local templates = ReplicatedStorage:WaitForChild("FolkTemplates", 60)
	if templates then
		local list = templates:GetChildren()
		-- promenade lanes either side of the middle; cyclists in the cycle lane
		-- (clear of the arch posts at z 8 and pier ramps from z 10)
		local lanes = { 5, 6.2, 9.4 }
		local n = 0
		for _, m in list do
			if not m:IsA("Model") then
				continue
			end
			local role = m:GetAttribute("Role")
			if role == "paddle" then
				local clone = m:Clone()
				local root = clone.PrimaryPart
				if root then
					clone.Parent = folder
					CollectionService:AddTag(clone, WALKER_TAG)
					table.insert(paddlers, {
						model = clone,
						root = root,
						base = Vector3.new(r:NextNumber(-280, 280), 0, 0),
						height = (m:GetAttribute("RootHeight") :: number?) or 3,
						seed = r:NextNumber(0, 10),
					})
				end
			elseif role == "cycle" then
				local lane = if n % 2 == 0 then 1.7 else 3.3
				spawnWalker(m, r, lane, -318, 318, 0, 14)
				n += 1
			else
				local lane = lanes[(n % #lanes) + 1] + r:NextNumber(-0.2, 0.2)
				local tall = (m:GetAttribute("RootHeight") :: number?) or 3
				local speed = if role == "dog" then 5.5 elseif tall < 2.4 then 4.2 else r:NextNumber(3.8, 5.6)
				spawnWalker(m, r, lane, -318, 276, 0, speed) -- (stops short of the ice cream van)
				n += 1
			end
		end
	end

	local start = os.clock()
	RunService.Heartbeat:Connect(function(dt: number)
		local t = os.clock() - start
		local eye = cameraPos()
		stepWalkers(dt, eye)
		stepBoats(t, dt, eye)
		stepRides(t, eye)
		stepLitter(t, dt, eye)
		local tide = workspace:GetAttribute("TideZ")
		stepPaddlers(t, eye, if type(tide) == "number" then tide else 62)
	end)
	task.spawn(gullThief)
	task.spawn(footprints)
	task.spawn(chime)
end

return Life
