--!strict
-- Cars driving up and down the back street (on the left, as in Britain),
-- and the Belisha beacons blinking at the zebra crossings. Every player's
-- screen runs its own traffic: cars slow down and wait for anyone on the
-- road ahead of them, and always give way at a zebra crossing when someone
-- is on it or about to step onto it.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Traffic = {}

local ROAD = { z0 = -79.2, z1 = -40.8 }
local LANES = { { z = -69.5, dir = 1 }, { z = -50.5, dir = -1 } } -- +x on the far side, -x on the near side
local CARS_PER_LANE = 5
local CRUISE = 22 -- studs per second
local ACCEL = 14
local BRAKE = 30
local CAR_LENGTH = 12.4 -- about 4.2 m

local COLOURS = {
	Color3.fromRGB(210, 50, 50),
	Color3.fromRGB(40, 110, 210),
	Color3.fromRGB(245, 245, 240),
	Color3.fromRGB(250, 200, 40),
	Color3.fromRGB(60, 170, 90),
	Color3.fromRGB(40, 40, 46),
	Color3.fromRGB(150, 160, 175),
	Color3.fromRGB(240, 140, 170),
}

type Piece = { part: BasePart, offset: CFrame }
type Car = { x: number, speed: number, lane: number, pieces: { Piece } }

local cars: { Car } = {}
local parts: { BasePart } = {}
local cframes: { CFrame } = {}
local crossings: { number } = {}
local halfLength = 300

local function piece(folder: Instance, car: Car, props: { [string]: any }, offset: CFrame)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = props.CanCollide ~= false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Size = props.Size
	p.Color = props.Color
	p.Transparency = props.Transparency or 0
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Name = props.Name
	p.Parent = folder
	table.insert(car.pieces, { part = p, offset = offset })
	table.insert(parts, p)
end

local function makeCar(folder: Instance, lane: number, x: number, colour: Color3, tall: boolean): Car
	local car: Car = { x = x, speed = CRUISE, lane = lane, pieces = {} }
	local glass = Color3.fromRGB(150, 200, 230)
	-- life size: about 4.2 m long, 1.8 m wide and 1.5 m tall (1.9 m for a
	-- people carrier)
	local W = 5.3
	local h = if tall then 3 else 1.9
	-- body, cabin and windows (the car's front is +x in its own space)
	piece(folder, car, { Name = "CarBody", Size = Vector3.new(CAR_LENGTH, 1.7, W), Color = colour }, CFrame.new(0, 1.75, 0))
	piece(folder, car, { Name = "CarCabin", Size = Vector3.new(CAR_LENGTH * 0.58, h, W - 0.5), Color = colour }, CFrame.new(-0.8, 2.6 + h / 2, 0))
	piece(folder, car, { Name = "CarWindows", Size = Vector3.new(CAR_LENGTH * 0.58 + 0.1, h * 0.7, W - 0.4), Color = glass, Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false }, CFrame.new(-0.8, 2.6 + h * 0.55, 0))
	piece(folder, car, { Name = "CarBumper", Size = Vector3.new(0.4, 0.6, W + 0.1), Color = Color3.fromRGB(60, 60, 64) }, CFrame.new(CAR_LENGTH / 2, 1.1, 0))
	piece(folder, car, { Name = "CarBumper", Size = Vector3.new(0.4, 0.6, W + 0.1), Color = Color3.fromRGB(60, 60, 64) }, CFrame.new(-CAR_LENGTH / 2, 1.1, 0))
	for _, side in { -1, 1 } do
		piece(folder, car, { Name = "Headlight", Size = Vector3.new(0.2, 0.6, 1.1), Color = Color3.fromRGB(255, 250, 220), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(CAR_LENGTH / 2 + 0.05, 2, side * 1.9))
		piece(folder, car, { Name = "TailLight", Size = Vector3.new(0.2, 0.5, 0.9), Color = Color3.fromRGB(220, 30, 30), Material = Enum.Material.Neon, CanCollide = false }, CFrame.new(-CAR_LENGTH / 2 - 0.05, 2, side * 1.95))
		piece(folder, car, { Name = "Mirror", Size = Vector3.new(0.4, 0.4, 0.5), Color = colour, CanCollide = false }, CFrame.new(1.9, 3, side * (W / 2 + 0.2)))
		for _, fx in { -CAR_LENGTH * 0.32, CAR_LENGTH * 0.32 } do
			piece(folder, car, {
				Name = "Wheel",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.8, 1.9, 1.9),
				Color = Color3.fromRGB(25, 25, 28),
				CanCollide = false,
			}, CFrame.new(fx, 0.95, side * (W / 2 - 0.2)) * CFrame.Angles(0, math.pi / 2, 0))
		end
	end
	return car
end

-- Anyone (a player's character) on the road, as {x, z} points.
local function people(): { Vector3 }
	local out = {}
	for _, p in Players:GetPlayers() do
		local character = p.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local pos = root.Position
			if pos.Z > ROAD.z0 - 3 and pos.Z < ROAD.z1 + 3 and pos.Y < 12 then
				table.insert(out, pos)
			end
		end
	end
	return out
end

-- How far the car can go before it must stop (math.huge if the road is clear).
local function room(car: Car, walkers: { Vector3 }): number
	local lane = LANES[car.lane]
	local front = car.x + lane.dir * CAR_LENGTH / 2
	local best = math.huge
	local function consider(ahead: number)
		if ahead > -1 and ahead < best then
			best = ahead
		end
	end
	-- the car in front in the same lane
	for _, other in cars do
		if other ~= car and other.lane == car.lane then
			local back = other.x - lane.dir * CAR_LENGTH / 2
			consider((back - front) * lane.dir - 2.5)
		end
	end
	for _, pos in walkers do
		-- someone in this lane in front of the car
		if math.abs(pos.Z - lane.z) < 5 then
			consider((pos.X - front) * lane.dir - 3)
		end
		-- someone on (or stepping onto) a zebra crossing: stop at the line
		for _, cx in crossings do
			if math.abs(pos.X - cx) < 6 then
				local line = cx - lane.dir * 5.5
				consider((line - front) * lane.dir)
			end
		end
	end
	return best
end

local function step(dt: number)
	local walkers = people()
	local i = 0
	for _, car in cars do
		local lane = LANES[car.lane]
		local gap = room(car, walkers)
		-- the speed you could still stop from within the gap
		local safe = if gap == math.huge then CRUISE else math.sqrt(math.max(0, 2 * BRAKE * math.max(0, gap - 0.5)))
		local want = math.min(CRUISE, safe)
		if car.speed < want then
			car.speed = math.min(want, car.speed + ACCEL * dt)
		else
			car.speed = math.max(want, car.speed - BRAKE * 2 * dt)
		end
		car.x += lane.dir * car.speed * dt
		-- round the ends of the town and back in at the other end
		if car.x > halfLength - 5 then
			car.x -= 2 * halfLength - 10
		elseif car.x < -halfLength + 5 then
			car.x += 2 * halfLength - 10
		end
		local base = CFrame.new(car.x, 0, lane.z) * (if lane.dir == 1 then CFrame.identity else CFrame.Angles(0, math.pi, 0))
		for _, pc in car.pieces do
			i += 1
			cframes[i] = base * pc.offset
		end
	end
	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

local function blinkBeacons()
	while true do
		for _, on in { true, false } do
			for _, b in CollectionService:GetTagged("Beacon") do
				if b:IsA("BasePart") then
					b.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
					b.Color = if on then Color3.fromRGB(255, 170, 30) else Color3.fromRGB(190, 110, 30)
				end
			end
			task.wait(0.6)
		end
	end
end

function Traffic.start()
	local seafront = workspace:WaitForChild("Seafront", 60)
	local street = seafront and seafront:WaitForChild("Street", 30)
	if not street or not street:IsA("BasePart") then
		return
	end
	halfLength = street.Size.X / 2
	for _, m in CollectionService:GetTagged("ZebraCrossing") do
		if m:IsA("BasePart") then
			table.insert(crossings, m.Position.X)
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "Traffic"
	folder.Parent = workspace
	local r = Random.new(99)
	for laneIndex = 1, #LANES do
		for k = 1, CARS_PER_LANE do
			local x = -halfLength + (k - 0.5 + r:NextNumber(-0.2, 0.2)) * (2 * halfLength / CARS_PER_LANE)
			table.insert(cars, makeCar(folder, laneIndex, x, COLOURS[r:NextInteger(1, #COLOURS)], r:NextNumber() < 0.3))
		end
	end
	RunService.Heartbeat:Connect(step)
	task.spawn(blinkBeacons)
end

return Traffic
