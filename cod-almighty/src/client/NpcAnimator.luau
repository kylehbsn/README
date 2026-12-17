--!strict
-- Makes the game's characters (customers, staff, Big Ron) swing their arms
-- and legs as they walk, and breathe gently when standing. Done on each
-- device by nudging the body joints, so it costs the server nothing.
-- Only characters near the camera are animated, to keep phones smooth.
-- Customers with chips munch as they walk off; chefs toss chips about and
-- Big Ron folds his arms.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local NpcAnimator = {}

local TAG = "CodWalker"
local RANGE = 160 -- studs from the camera

type Walker = {
	model: Model,
	root: BasePart,
	joints: { [string]: Motor6D },
	last: Vector3,
	phase: number,
	swing: number,
	seed: number,
	staff: string?, -- "chef" or "guard" for staff
	lastToss: number,
}

local walkers: { [Model]: Walker } = {}

local JOINTS: { [string]: string } = {
	LeftHip = "LeftUpperLeg",
	RightHip = "RightUpperLeg",
	LeftShoulder = "LeftUpperArm",
	RightShoulder = "RightUpperArm",
	LeftKnee = "LeftLowerLeg",
	RightKnee = "RightLowerLeg",
}

local function add(model: Instance)
	if not model:IsA("Model") or walkers[model] then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 5)
	if not root or not root:IsA("BasePart") or not model.Parent then
		return
	end
	local joints: { [string]: Motor6D } = {}
	for jointName, partName in JOINTS do
		local part = model:FindFirstChild(partName)
		local joint = part and part:FindFirstChild(jointName)
		if joint and joint:IsA("Motor6D") then
			joints[jointName] = joint
		end
	end
	walkers[model] = {
		model = model,
		root = root,
		joints = joints,
		last = root.Position,
		phase = 0,
		swing = 0,
		seed = math.random() * 10,
		staff = model:GetAttribute("Staff") :: string?,
		lastToss = 0,
	}
end

local function set(w: Walker, name: string, cf: CFrame)
	local j = w.joints[name]
	if j then
		j.Transform = cf
	end
end

-- smooth 0 -> 1 -> 0 bump for the first `width` of each cycle
local function pulse(t: number, width: number): number
	local c = t % 1
	if c > width then
		return 0
	end
	return math.sin(c / width * math.pi)
end

-- A chip flicked up from a chef's hand into the air and back down.
local function flickChip(from: Vector3)
	local chip = Instance.new("Part")
	chip.Name = "TossedChip"
	chip.Size = Vector3.new(0.18, 0.18, 0.8)
	chip.Color = Color3.fromRGB(255, 210, 90)
	chip.Anchored = true
	chip.CanCollide = false
	chip.CanQuery = false
	chip.CanTouch = false
	chip.CastShadow = false
	chip.CFrame = CFrame.new(from)
	chip.Parent = workspace
	local up = TweenService:Create(chip, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.new(from + Vector3.new(0, 2.2, 0)) * CFrame.Angles(math.pi, 0.6, 0),
	})
	local down = TweenService:Create(chip, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		CFrame = CFrame.new(from) * CFrame.Angles(math.pi * 2, 1.2, 0),
	})
	up.Completed:Once(function()
		down:Play()
	end)
	up:Play()
	Debris:AddItem(chip, 0.7)
end

function NpcAnimator.start()
	for _, m in CollectionService:GetTagged(TAG) do
		task.spawn(add, m)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(function(m)
		task.spawn(add, m)
	end)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(m)
		walkers[m :: Model] = nil
	end)

	-- after Roblox's own animation step, so our pose sticks
	RunService.Stepped:Connect(function(time: number, dt: number)
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		for model, w in walkers do
			if not model.Parent then
				continue
			end
			local pos = w.root.Position
			if (pos - eye).Magnitude > RANGE then
				w.last = pos
				continue
			end
			local moved = Vector3.new(pos.X - w.last.X, 0, pos.Z - w.last.Z).Magnitude
			w.last = pos
			local speed = if dt > 0 then moved / dt else 0
			-- ease the swing in and out so starting and stopping look natural
			local target = math.clamp(speed / 10, 0, 1)
			w.swing += (target - w.swing) * math.min(1, dt * 8)
			w.phase += dt * (2 + speed * 0.9)
			local s = math.sin(w.phase) * 0.7 * w.swing
			local breathe = math.sin(time * 1.6 + w.seed) * 0.05 * (1 - w.swing)
			set(w, "LeftHip", CFrame.Angles(s, 0, 0))
			set(w, "RightHip", CFrame.Angles(-s, 0, 0))
			set(w, "LeftKnee", CFrame.Angles(-math.max(0, s) * 0.8, 0, 0))
			set(w, "RightKnee", CFrame.Angles(-math.max(0, -s) * 0.8, 0, 0))
			local left = CFrame.Angles(-s * 0.8 + breathe, 0, 0.05)
			local right = CFrame.Angles(s * 0.8 + breathe, 0, -0.05)
			if w.staff == "guard" then
				-- arms folded, looking hard
				left = CFrame.Angles(1.25 + breathe, 0, -0.55)
				right = CFrame.Angles(1.25 + breathe, 0, 0.55)
			elseif w.staff == "chef" then
				-- a quick toss every few seconds
				local toss = pulse(time / 3.5 + w.seed, 0.18)
				left = CFrame.Angles(0.5 + toss * 0.9 + breathe, 0, 0.05)
				right = CFrame.Angles(0.5 + toss * 0.9 + breathe, 0, -0.05)
				if toss > 0.95 and time - w.lastToss > 2 and (pos - eye).Magnitude < 70 then
					w.lastToss = time
					local hand = model:FindFirstChild("RightHand")
					if hand and hand:IsA("BasePart") then
						flickChip(hand.Position)
					end
				end
			elseif model:GetAttribute("Eating") == true then
				-- munching: bring the cone up to the mouth now and then
				local munch = pulse(time / 2.2 + w.seed, 0.4)
				right = CFrame.Angles(s * 0.8 * (1 - munch) + munch * 2.2, 0, -0.05 - munch * 0.3)
			end
			set(w, "LeftShoulder", left)
			set(w, "RightShoulder", right)
		end
	end)
end

return NpcAnimator
