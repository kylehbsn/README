--!strict
-- Makes the game's characters (customers, staff, Big Ron) swing their arms
-- and legs as they walk, and breathe gently when standing. Done on each
-- device by nudging the body joints, so it costs the server nothing.
-- Only characters near the camera are animated, to keep phones smooth.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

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
	}
end

local function set(w: Walker, name: string, cf: CFrame)
	local j = w.joints[name]
	if j then
		j.Transform = cf
	end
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
			set(w, "LeftShoulder", CFrame.Angles(-s * 0.8 + breathe, 0, 0.05))
			set(w, "RightShoulder", CFrame.Angles(s * 0.8 + breathe, 0, -0.05))
		end
	end)
end

return NpcAnimator
