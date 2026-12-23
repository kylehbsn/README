--!strict
-- The sky and the sea through the day, on each device (looks only):
--  * Sunsets and sunrises: the haze and the light turn warm orange, then
--    a cool blue at night.
--  * Misty mornings (workspace "Mist", set by server/Weather): the sea
--    mist thickens and the lighthouse sounds its foghorn.
--  * The moon's path glittering across the sea at night.
--  * The tide: shallow water creeps up the beach and back again over the
--    day, with the foam following it (workspace "TideZ" is where it is).

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Sounds = require(script.Parent.Sounds)

local Sky = {}

-- the daytime look (as set by server/Scenery.lighting)
local DAY = {
	atmosphere = Color3.fromRGB(200, 225, 255),
	decay = Color3.fromRGB(120, 160, 210),
	tint = Color3.fromRGB(255, 250, 240),
	density = 0.28,
	haze = 1.2,
}
local SUNSET = {
	atmosphere = Color3.fromRGB(255, 175, 120),
	decay = Color3.fromRGB(210, 110, 90),
	tint = Color3.fromRGB(255, 226, 196),
}
local NIGHT = {
	atmosphere = Color3.fromRGB(70, 85, 130),
	decay = Color3.fromRGB(40, 50, 90),
	tint = Color3.fromRGB(215, 225, 255),
}
local MIST = { colour = Color3.fromRGB(215, 222, 230), density = 0.62, haze = 3.2 }

local TIDE_LOW, TIDE_HIGH = 65.5, 56 -- z of the water's edge on the beach
local TIDE_PERIOD = 900 -- seconds from high tide to high tide

-- 0..1: how much "sunset" there is at this clock time (also sunrise)
local function sunsetAmount(clock: number): number
	local function bump(c: number, centre: number, width: number): number
		return math.max(0, 1 - math.abs(c - centre) / width)
	end
	return math.max(bump(clock, 18.3, 1.6), bump(clock, 5.4, 1.2))
end

-- 0..1: how dark it is
local function nightAmount(clock: number): number
	if clock >= 19.4 or clock < 4.4 then
		return 1
	elseif clock >= 18 then
		return (clock - 18) / 1.4
	elseif clock < 6 then
		return 1 - (clock - 4.4) / 1.6
	end
	return 0
end

local function blend(a: Color3, b: Color3, k: number): Color3
	return a:Lerp(b, math.clamp(k, 0, 1))
end

local function part(name: string, size: Vector3, colour: Color3, material: Enum.Material, transparency: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = colour
	p.Material = material
	p.Transparency = transparency
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = workspace
	return p
end

function Sky.start()
	local atmosphere = Lighting:WaitForChild("Atmosphere", 30) :: Atmosphere?
	local grade: ColorCorrectionEffect? = nil
	for _, e in Lighting:GetChildren() do
		if e:IsA("ColorCorrectionEffect") and e.Name ~= "DrizzleTint" then
			grade = e
		end
	end
	local mist = 0 -- eased 0..1

	-- the moon's path on the water
	local glitter = part("MoonPath", Vector3.new(7, 0.05, 260), Color3.fromRGB(235, 240, 255), Enum.Material.Neon, 1)

	-- the tide: a sheet of shallow water over the lower beach
	local seafront = workspace:WaitForChild("Seafront", 60)
	local beach = seafront and seafront:FindFirstChild("Beach", true)
	local halfLength = if beach and beach:IsA("BasePart") then beach.Size.X / 2 else 324
	local shallows = part("Shallows", Vector3.new(halfLength * 2, 0.1, 10), Color3.fromRGB(90, 175, 205), Enum.Material.Glass, 0.35)
	shallows.Reflectance = 0.15

	-- somewhere at the lighthouse to sound the foghorn from
	local horn: BasePart? = nil
	if seafront then
		local beam = seafront:FindFirstChild("LighthouseBeam", true)
		local pivot = beam and beam:GetAttribute("Pivot")
		if typeof(pivot) == "Vector3" then
			horn = part("Foghorn", Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
			;(horn :: BasePart).CFrame = CFrame.new(pivot)
		end
	end
	local nextHorn = 0

	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.1 then
			return
		end
		local step = acc
		acc = 0
		local clock = Lighting.ClockTime
		local dusk = sunsetAmount(clock)
		local dark = nightAmount(clock)
		local wantMist = if workspace:GetAttribute("Mist") == true then 1 else 0
		mist += (wantMist - mist) * math.min(1, step * 0.15)

		-- colour of the air and the light
		if atmosphere then
			local colour = blend(blend(DAY.atmosphere, SUNSET.atmosphere, dusk), NIGHT.atmosphere, dark - dusk * 0.5)
			local decay = blend(blend(DAY.decay, SUNSET.decay, dusk), NIGHT.decay, dark - dusk * 0.5)
			atmosphere.Color = blend(colour, MIST.colour, mist)
			atmosphere.Decay = blend(decay, MIST.colour, mist * 0.7)
			atmosphere.Density = DAY.density + (MIST.density - DAY.density) * mist + dusk * 0.06
			atmosphere.Haze = DAY.haze + (MIST.haze - DAY.haze) * mist + dusk * 0.8
			atmosphere.Glare = 0.2 + dusk * 1.2
		end
		if grade then
			local raining = workspace:GetAttribute("Raining") == true
			local tint = blend(blend(DAY.tint, SUNSET.tint, dusk), NIGHT.tint, dark - dusk * 0.5)
			grade.TintColor = if raining then blend(tint, Color3.fromRGB(235, 238, 245), 0.5) else tint
		end

		-- the foghorn, every half a minute while it's misty
		if horn and wantMist == 1 and mist > 0.5 and os.clock() > nextHorn then
			nextHorn = os.clock() + 30
			Sounds.at("Foghorn", horn, 1200, 0.9)
		end

		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero

		-- moonlight on the sea, from in front of you out towards the moon
		local moon = Lighting:GetMoonDirection()
		local flat = Vector3.new(moon.X, 0, moon.Z)
		if dark > 0.6 and moon.Y > 0.02 and flat.Magnitude > 0.05 and flat.Unit.Z > 0.2 then
			local dir = flat.Unit
			local startZ = math.max(eye.Z, 90)
			local from = Vector3.new(eye.X + dir.X / dir.Z * (startZ - eye.Z), -2.35, startZ)
			local mid = from + dir * (glitter.Size.Z / 2)
			glitter.CFrame = CFrame.lookAt(mid, mid + dir)
			glitter.Transparency = 0.55 + 0.1 * math.sin(os.clock() * 3)
		else
			glitter.Transparency = 1
		end

		-- the tide (everyone sees the same tide, from the server's clock)
		local phase = (workspace:GetServerTimeNow() % TIDE_PERIOD) / TIDE_PERIOD
		local edge = TIDE_LOW + (TIDE_HIGH - TIDE_LOW) * (0.5 + 0.5 * math.cos(phase * math.pi * 2))
		-- small waves washing in and out at the edge
		edge += math.sin(os.clock() * 0.7) * 0.8
		workspace:SetAttribute("TideZ", edge)
		local deep = 67
		shallows.Size = Vector3.new(halfLength * 2, 0.1, deep - edge)
		shallows.CFrame = CFrame.new(0, -1.99, (edge + deep) / 2)
	end)
end

return Sky
