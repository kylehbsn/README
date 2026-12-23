--!strict
-- Hired bikes, tandems, scooters and pedalos, on this player's screen:
--  * each "Rent a ..." prompt shows your price
--  * while you ride: your walk animation is paused, and a "Hop off" button
--    sits above the jump button (getting on a ride hops you off too)
--  * every rider (players and townsfolk cyclists) is posed on every screen:
--    hips on the saddle, hands on the grips, feet on the pedals (RideRig),
--    pedalling and turning the wheels as fast as they're going

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local RideRig = require(ReplicatedStorage.Shared.RideRig)
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Responsive = require(script.Parent.Responsive)

local Bikes = {}

local player = Players.LocalPlayer
-- how far one turn of the wheels carries you, by what you're on
local ROLL: { [string]: number } = { bike = 2.2 * math.pi, tandem = 2.2 * math.pi, scooter = math.pi, pedalo = 2.5 }
local RANGE = 220 -- studs from the camera: further riders aren't posed

type Rider = {
	wheel: number,
	crank: number,
	last: Vector3?,
	body: RideRig.Body?,
	-- a townsperson's anchored bike: its parts, where each sits on it, and
	-- the axle and kind of turn of the turning ones
	parts: { BasePart }?,
	rests: { CFrame }?,
	spins: { { centre: Vector3, kind: string }? }?,
	cframes: { CFrame }?,
}
local riders: { [Model]: Rider } = {}

-- the vehicle: your own, or the tandem you're sat on the back of
local function vehicleOf(character: Model): Model?
	local own = character:FindFirstChild("HireBike")
	if own and own:IsA("Model") then
		return own
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local bike = seat and seat.Parent
	return if bike and bike:IsA("Model") then bike else nil
end

-- a townsperson's bike: note where each part sits so we can carry it along
local function npcParts(rider: Rider, vehicle: Model)
	local parts, rests, spins = {}, {}, {}
	for _, p in vehicle:GetDescendants() do
		local rest = p:GetAttribute("Rest")
		if p:IsA("BasePart") and typeof(rest) == "CFrame" then
			table.insert(parts, p)
			table.insert(rests, rest)
			local centre, kind = p:GetAttribute("Centre"), p:GetAttribute("Spin")
			spins[#parts] = if typeof(centre) == "Vector3" and type(kind) == "string" then { centre = centre, kind = kind } else nil
		end
	end
	rider.parts, rider.rests, rider.spins, rider.cframes = parts, rests, spins, {}
end

local function animate(dt: number)
	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	for character, rider in riders do
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local kind = character:GetAttribute("Riding")
		local vehicle = vehicleOf(character)
		if not root or not vehicle or not character.Parent or type(kind) ~= "string" then
			continue
		end
		local pos = root.Position
		local last = rider.last or pos
		rider.last = pos
		if (pos - eye).Magnitude > RANGE then
			continue
		end
		local vkind = (vehicle:GetAttribute("Kind") :: string?) or kind
		local f = (vehicle:GetAttribute("Scale") :: number?) or 1
		local moved = Vector3.new(pos.X - last.X, 0, pos.Z - last.Z).Magnitude
		local speed = if dt > 0 then math.min(moved / dt, 80) else 0
		local turn = speed * dt / ((ROLL[vkind] or ROLL.bike) * f) * math.pi * 2
		rider.wheel += turn
		rider.crank += turn * (if vkind == "pedalo" then 1 else 0.45)
		-- where the vehicle is
		local vehicleCF: CFrame
		local offset = character:GetAttribute("RideOffset")
		local weld = vehicle.PrimaryPart and vehicle.PrimaryPart:FindFirstChild("BikeWeld")
		if kind == "passenger" then
			vehicleCF = (vehicle.PrimaryPart :: BasePart).CFrame
		elseif weld and weld:IsA("Weld") then
			vehicleCF = root.CFrame * weld.C0
		elseif typeof(offset) == "CFrame" then
			vehicleCF = root.CFrame * offset
		else
			continue
		end
		if kind ~= "passenger" then
			if typeof(offset) == "CFrame" then
				-- a townsperson's bike: carry every part along, turning the wheels
				if not rider.parts then
					npcParts(rider, vehicle)
				end
				local parts, rests, spins, cframes = rider.parts :: { BasePart }, rider.rests :: { CFrame }, rider.spins :: { any }, rider.cframes :: { CFrame }
				for i, rest in rests do
					local spin = spins[i]
					if spin then
						local a = if spin.kind == "crank" then rider.crank else rider.wheel
						cframes[i] = vehicleCF * CFrame.new(spin.centre) * CFrame.Angles(-a, 0, 0) * CFrame.new(-spin.centre) * rest
					else
						cframes[i] = vehicleCF * rest
					end
				end
				workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
			else
				for _, d in vehicle:GetDescendants() do
					if d:IsA("Motor6D") then
						d.Transform = CFrame.Angles(if d.Name == "CrankMotor" then -rider.crank else -rider.wheel, 0, 0)
					end
				end
			end
		end
		-- the body: hips on the saddle, hands on the bars, feet on the pedals
		if not rider.body then
			rider.body = RideRig.measure(character)
		end
		local body = rider.body
		local spec = RideRig.KINDS[vkind]
		local place = if spec then (if kind == "passenger" then spec.passenger else spec.rider) else nil
		if body and place then
			-- a passenger pedals in step with the rider in front
			local crank = rider.crank
			if kind == "passenger" then
				local front = vehicle.Parent
				local ahead = if front and front:IsA("Model") then riders[front] else nil
				crank = if ahead then ahead.crank else crank
			end
			local pose = RideRig.pose(body, root.CFrame, vehicleCF, place, f, crank)
			for joint, cf in pose.transforms do
				RideRig.set(joint, cf)
			end
		end
	end
end

local function watchRider(character: Instance)
	if character:IsA("Model") and not riders[character] then
		riders[character] = { wheel = 0, crank = 0 }
	end
end

local function stopRider(character: Instance)
	if character:IsA("Model") then
		local rider = riders[character]
		riders[character] = nil
		-- stand back up
		local body = rider and rider.body
		if body then
			for _, j in RideRig.joints(body) do
				RideRig.set(j, CFrame.identity)
			end
		end
	end
end

function Bikes.start(root: GuiObject)
	if not Ctx.live then
		return
	end
	for _, c in CollectionService:GetTagged("BikeRider") do
		watchRider(c)
	end
	CollectionService:GetInstanceAddedSignal("BikeRider"):Connect(watchRider)
	CollectionService:GetInstanceRemovedSignal("BikeRider"):Connect(stopRider)
	-- after Roblox's own animation step, so the pose sticks
	RunService.Stepped:Connect(function(_, dt)
		animate(dt)
	end)

	-- Hop off button --------------------------------------------------------
	local C = Style.Colour
	local button = Style.make("TextButton", {
		Name = "HopOffButton",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(110, 54),
		BackgroundColor3 = C.blue,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 9,
	}, root)
	button:SetAttribute("HudBlock", true)
	Style.corner(button, 27)
	Style.gradient(button, Color3.fromRGB(110, 220, 220), Color3.fromRGB(30, 140, 150))
	Style.stroke(button, Color3.fromRGB(10, 70, 75), 3)
	Style.text(button, {
		name = "Label",
		text = "Hop off",
		font = Style.Font.display,
		colour = Color3.new(1, 1, 1),
		size = 24,
		align = Enum.TextXAlignment.Center,
		box = UDim2.fromScale(1, 1),
	}).ZIndex = 9
	Style.interact(button)
	button.Activated:Connect(function()
		Ctx.send("Bike", "off")
	end)
	Responsive.onChange(function(info)
		-- left of the jump button on touch screens (the SHOO! button sits above it)
		local small = info.size.Y * info.scale <= 500 or info.size.X * info.scale <= 500
		if Ctx.touch then
			local jumpLeft = if small then 100 else 170
			button.Position = UDim2.new(1, -math.ceil(jumpLeft / info.scale) - 8, 1, -24)
		else
			button.Position = UDim2.new(1, -24, 1, -160)
		end
	end)

	-- your own ride: pause the walk animation while you pedal
	local function onCharacter(character: Model)
		local function update()
			local on = character:GetAttribute("Riding") ~= nil
			button.Visible = on
			local walker = character:FindFirstChild("Animate")
			if walker and walker:IsA("LocalScript") then
				walker.Enabled = not on
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
			if on and animator then
				for _, track in animator:GetPlayingAnimationTracks() do
					track:Stop(0.1)
				end
			end
		end
		character:GetAttributeChangedSignal("Riding"):Connect(update)
		update()
	end
	if player.Character then
		onCharacter(player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)

	-- getting on a ride (or into anything else with a prompt) hops you off
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if who ~= player then
			return
		end
		local kind = prompt:GetAttribute("PromptKind")
		if (kind == "wheel" or kind == "helter") and player.Character and player.Character:GetAttribute("Riding") then
			Ctx.send("Bike", "off")
		end
	end)

	-- each prompt shows your price
	local function price()
		local base = Ctx.number("BikePrice")
		for _, prompt in CollectionService:GetTagged("BikeHirePrompt") do
			local kind = prompt:GetAttribute("Vehicle")
			local k = if type(kind) == "string" then Config.Bikes.Kinds[kind] else nil
			if prompt:IsA("ProximityPrompt") and k then
				prompt.ActionText = "Rent a " .. k.Label .. " (" .. Economy.formatCash(Economy.hirePrice(base, kind :: string)) .. ")"
			end
		end
	end
	Ctx.watch({ "BikePrice" }, price)
	CollectionService:GetInstanceAddedSignal("BikeHirePrompt"):Connect(price)
	price()
end

return Bikes
