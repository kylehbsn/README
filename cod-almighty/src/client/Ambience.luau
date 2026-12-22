--!strict
-- Little bits of life drawn on each device only (so they cost the server
-- nothing): bobbing boats and buoys, foam washing in, the lighthouse beam,
-- flickering neon, drizzle, Friday Night Rush sparkle, and effects for
-- banking the till and shooing gulls.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Sounds = require(script.Parent.Sounds)

local Ambience = {}

-- Roblox's own built-in particle pictures (shipped with every client)
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function anchoredPart(name: string, cf: CFrame): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CFrame = cf
	p.Parent = workspace
	return p
end

-- Things on the sea ----------------------------------------------------------
type Bobber = { model: Model, base: CFrame, amount: number, seed: number }
local bobbers: { [Model]: Bobber } = {}
local foam: { [BasePart]: CFrame } = {}
local beams: { BasePart } = {}
local neon: { TextLabel } = {}

local function track(tag: string, fn: (Instance) -> ())
	for _, inst in CollectionService:GetTagged(tag) do
		fn(inst)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
end

local function startSea()
	track("Bob", function(inst)
		if inst:IsA("Model") then
			local amount = inst:GetAttribute("BobAmount")
			bobbers[inst] = {
				model = inst,
				base = inst:GetPivot(),
				amount = if type(amount) == "number" then amount else 0.4,
				seed = math.random() * 10,
			}
		end
	end)
	track("Foam", function(inst)
		if inst:IsA("BasePart") then
			foam[inst] = inst.CFrame
		end
	end)
	track("LighthouseBeam", function(inst)
		if inst:IsA("BasePart") then
			table.insert(beams, inst)
		end
	end)
	track("NeonFlicker", function(inst)
		if inst:IsA("TextLabel") then
			table.insert(neon, inst)
		end
	end)
	local nextFlicker = 0
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for model, b in bobbers do
			if model.Parent then
				local y = math.sin(t * 1.1 + b.seed) * b.amount
				local roll = math.sin(t * 0.8 + b.seed * 2) * 0.05
				model:PivotTo(b.base * CFrame.new(0, y, 0) * CFrame.Angles(roll * 0.5, 0, roll))
			end
		end
		local wash = math.sin(t * 0.7)
		-- the foam follows the tide up and down the beach (see Sky)
		local tide = workspace:GetAttribute("TideZ")
		local tideShift = if type(tide) == "number" then tide - 65.5 else 0
		for part, base in foam do
			part.CFrame = (base + Vector3.new(0, 0, tideShift)) * CFrame.new(0, 0, wash * 1.6)
			part.Transparency = 0.35 + 0.4 * (wash * 0.5 + 0.5)
		end
		local isNight = workspace:GetAttribute("Night") == true
		for _, beam in beams do
			local pivot = beam:GetAttribute("Pivot")
			if typeof(pivot) == "Vector3" then
				beam.CFrame = CFrame.new(pivot) * CFrame.Angles(0, t * 0.6, 0) * CFrame.new(0, 0, beam.Size.Z / 2)
				beam.Transparency = if isNight then 0.55 else 0.88
			end
		end
		-- now and then one neon sign stutters
		if t > nextFlicker and #neon > 0 then
			nextFlicker = t + math.random() * 6 + 2
			local label = neon[math.random(1, #neon)]
			if label.Parent then
				task.spawn(function()
					for _ = 1, 3 do
						label.TextTransparency = 0.7
						task.wait(0.06)
						label.TextTransparency = 0
						task.wait(0.09)
					end
				end)
			end
		end
	end)
end

-- Drizzle --------------------------------------------------------------------
local function startRain()
	local holder = anchoredPart("RainCloud", CFrame.new(0, 60, 0))
	holder.Size = Vector3.new(80, 1, 80)
	local rain = Instance.new("ParticleEmitter")
	rain.Texture = SPARK
	rain.Rate = 0
	rain.Lifetime = NumberRange.new(0.9, 1.1)
	rain.Speed = NumberRange.new(60, 70)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Size = NumberSequence.new(0.15)
	rain.Squash = NumberSequence.new(3)
	rain.Transparency = NumberSequence.new(0.45)
	rain.Color = ColorSequence.new(Color3.fromRGB(200, 215, 235))
	rain.LightInfluence = 0.8
	rain.Parent = holder
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "DrizzleTint"
	tint.Saturation = 0
	tint.Brightness = 0
	tint.Parent = Lighting
	RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		if camera then
			holder.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 45, 0))
		end
	end)
	local function update()
		local weather = workspace:GetAttribute("Weather")
		local storm = weather == "storm"
		local on = workspace:GetAttribute("Raining") == true
		-- a storm: heavy rain, slanting in the wind
		rain.Rate = if storm then 900 elseif on then 260 else 0
		rain.Speed = if storm then NumberRange.new(80, 95) else NumberRange.new(60, 70)
		rain.Acceleration = if storm then Vector3.new(45, 0, 18) else Vector3.zero
		rain.Transparency = NumberSequence.new(if storm then 0.3 else 0.45)
		local saturation = if storm then -0.4 elseif on then -0.25 elseif weather == "sunny" then 0.06 else 0
		local brightness = if storm then -0.1 elseif on then -0.05 elseif weather == "sunny" then 0.02 else 0
		TweenService:Create(tint, TweenInfo.new(6), { Saturation = saturation, Brightness = brightness }):Play()
	end
	workspace:GetAttributeChangedSignal("Raining"):Connect(update)
	workspace:GetAttributeChangedSignal("Weather"):Connect(update)
	update()

	-- lightning: two quick flashes, then thunder a moment later (sound
	-- travels slower than light)
	local flash = Instance.new("ColorCorrectionEffect")
	flash.Name = "LightningFlash"
	flash.Parent = Lighting
	workspace:GetAttributeChangedSignal("Lightning"):Connect(function()
		task.spawn(function()
			for _, b in { 0.55, 0, 0.35, 0 } do
				flash.Brightness = b
				task.wait(if b > 0 then 0.06 else 0.09)
			end
		end)
		task.delay(0.6 + math.random() * 1.6, Sounds.play, "Thunder")
	end)
end

-- Friday Night Rush sparkle --------------------------------------------------
local RUSH_COLOURS = {
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(255, 210, 60),
	Color3.fromRGB(90, 200, 255),
	Color3.fromRGB(120, 230, 120),
	Color3.fromRGB(240, 120, 255),
}

local function startRush()
	local glow = Instance.new("ColorCorrectionEffect")
	glow.Name = "RushGlow"
	glow.Parent = Lighting
	local lamps: { [BasePart]: Color3 } = {}
	track("RushLamp", function(inst)
		if inst:IsA("BasePart") then
			lamps[inst] = inst.Color
		end
	end)
	local confettiHolder = anchoredPart("RushConfetti", CFrame.new(0, 40, 0))
	local confetti = Instance.new("ParticleEmitter")
	confetti.Rate = 0
	confetti.Lifetime = NumberRange.new(3, 4)
	confetti.Speed = NumberRange.new(14, 24)
	confetti.SpreadAngle = Vector2.new(70, 70)
	confetti.Acceleration = Vector3.new(0, -12, 0)
	confetti.RotSpeed = NumberRange.new(-300, 300)
	confetti.Rotation = NumberRange.new(0, 360)
	confetti.Size = NumberSequence.new(0.35)
	confetti.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, RUSH_COLOURS[1]),
		ColorSequenceKeypoint.new(0.33, RUSH_COLOURS[2]),
		ColorSequenceKeypoint.new(0.66, RUSH_COLOURS[3]),
		ColorSequenceKeypoint.new(1, RUSH_COLOURS[5]),
	})
	confetti.EmissionDirection = Enum.NormalId.Top
	confetti.Parent = confettiHolder
	local wasOn = false
	local nextBurst = 0
	RunService.Heartbeat:Connect(function()
		local endsAt = workspace:GetAttribute("RushEndsAt")
		local on = type(endsAt) == "number" and workspace:GetServerTimeNow() < endsAt
		local t = os.clock()
		if on ~= wasOn then
			wasOn = on
			TweenService:Create(glow, TweenInfo.new(1.5), {
				TintColor = if on then Color3.fromRGB(255, 238, 200) else Color3.new(1, 1, 1),
				Saturation = if on then 0.2 else 0,
			}):Play()
			if not on then
				for lamp, colour in lamps do
					lamp.Color = colour
				end
			end
		end
		if on then
			-- lamps chase through party colours
			local i = 0
			for lamp in lamps do
				i += 1
				lamp.Color = RUSH_COLOURS[((i + math.floor(t * 3)) % #RUSH_COLOURS) + 1]
			end
			if t > nextBurst then
				nextBurst = t + 4
				local camera = workspace.CurrentCamera
				local character = Players.LocalPlayer.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local centre = if root then root.Position elseif camera then camera.Focus.Position else Vector3.zero
				confettiHolder.CFrame = CFrame.new(centre + Vector3.new(0, 14, 0))
				confetti:Emit(40)
			end
		end
	end)
end

-- One-off effects from the server --------------------------------------------
local function burst(position: Vector3, props: { [string]: any }, count: number)
	local holder = anchoredPart("Fx", CFrame.new(position))
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = holder
	e:Emit(count)
	Debris:AddItem(holder, 4)
end

local function coins(position: Vector3, amount: number)
	-- a little fountain of coins that bounce on the ground
	for i = 1, 8 do
		local coin = Instance.new("Part")
		coin.Name = "FxCoin"
		coin.Shape = Enum.PartType.Cylinder
		coin.Size = Vector3.new(0.15, 0.7, 0.7)
		coin.Color = Color3.fromRGB(255, 205, 50)
		coin.Material = Enum.Material.Neon
		coin.Anchored = true
		coin.CanCollide = false
		coin.CanQuery = false
		coin.CanTouch = false
		local start = CFrame.new(position + Vector3.new(0, 0.5, 0))
		coin.CFrame = start
		coin.Parent = workspace
		local a = i / 8 * math.pi * 2 + math.random()
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local peak = start.Position + out * 1.6 + Vector3.new(0, 4 + math.random() * 2, 0)
		local land = Vector3.new(start.X, position.Y - 0.05, start.Z) + out * 3.2
		local up = TweenService:Create(coin, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(peak) * CFrame.Angles(math.random() * 6, 0, math.random() * 6),
		})
		local down = TweenService:Create(coin, TweenInfo.new(0.7, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(land) * CFrame.Angles(0, a, math.pi / 2),
		})
		up.Completed:Once(function()
			down:Play()
		end)
		up:Play()
		Debris:AddItem(coin, 1.8)
	end
	burst(position + Vector3.new(0, 1, 0), {
		Texture = SPARK,
		Color = ColorSequence.new(Color3.fromRGB(255, 220, 90)),
		Lifetime = NumberRange.new(0.6, 1),
		Speed = NumberRange.new(8, 14),
		SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new(0.8, 0),
		LightEmission = 1,
	}, 20)
	-- a bouncy "+£" over the till
	local holder = anchoredPart("FxCash", CFrame.new(position + Vector3.new(0, 3, 0)))
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(8, 2.4)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = holder
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 225, 80)
	label.TextStrokeTransparency = 0
	label.Text = "+" .. Economy.formatCash(amount)
	label.Parent = bb
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = label
	bb.Parent = holder
	TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(holder, TweenInfo.new(1.6, Enum.EasingStyle.Quad), { CFrame = holder.CFrame * CFrame.new(0, 4, 0) }):Play()
	task.delay(0.9, function()
		TweenService:Create(label, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	Debris:AddItem(holder, 1.8)
end

local function startFx()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx") :: RemoteEvent
	remote.OnClientEvent:Connect(function(kind: unknown, position: unknown, amount: unknown)
		if typeof(position) ~= "Vector3" then
			return
		end
		local camera = workspace.CurrentCamera
		if camera and (camera.CFrame.Position - position).Magnitude > 220 then
			return -- too far away to see
		end
		if kind == "coins" and type(amount) == "number" then
			coins(position, amount)
		elseif kind == "feathers" then
			burst(position, {
				Texture = SPARK,
				Color = ColorSequence.new(Color3.fromRGB(245, 245, 250)),
				Lifetime = NumberRange.new(1.2, 2),
				Speed = NumberRange.new(4, 9),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, -4, 0),
				Drag = 2,
				RotSpeed = NumberRange.new(-200, 200),
				Size = NumberSequence.new(0.6, 0.3),
				Squash = NumberSequence.new(-0.6),
			}, 16)
		elseif kind == "dust" then
			burst(position, {
				Texture = SMOKE,
				Color = ColorSequence.new(Color3.fromRGB(225, 210, 180)),
				Lifetime = NumberRange.new(0.8, 1.3),
				Speed = NumberRange.new(3, 6),
				SpreadAngle = Vector2.new(90, 20),
				Size = NumberSequence.new(1, 3),
				Transparency = NumberSequence.new(0.4, 1),
			}, 14)
		end
	end)
end

function Ambience.start()
	startSea()
	startRain()
	startRush()
	startFx()
end

return Ambience
