--!nocheck
-- Real-server check of bike hire: the stand and prompt exist, a rider gets
-- a bike whose wheels sit on the ground under them, the ride pose and speed
-- apply, and hopping off puts everything back.
--   tools/cloud_run.sh tests/cloud/bikes.luau 200

local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local S = game:GetService("ServerScriptService").Server

local Config = require(RS.Shared.Config)
local Rigs = require(S.Rigs)
local World = require(S.World)
local Bikes = require(S.Bikes)

local out = {}
local function step(name, fn)
	local ok, err = pcall(fn)
	table.insert(out, (if ok then "OK   " else "FAIL ") .. name .. (if ok then "" else ": " .. tostring(err)))
end

pcall(Rigs.init)
World.build()
local remote = Instance.new("RemoteEvent")
Bikes.start(workspace:WaitForChild("Seafront"), remote, {
	pay = function()
		return 25
	end,
	notify = function() end,
})

step("hire stand with prompt and parked bikes", function()
	local stand = workspace.Seafront:FindFirstChild("BikeHire")
	assert(stand, "no stand")
	local prompts = CollectionService:GetTagged("BikeHirePrompt")
	assert(#prompts == 1, "prompts " .. #prompts)
	local parked = 0
	for _, c in stand:GetChildren() do
		if c.Name == "ParkedBike" then
			parked += 1
			-- wheels touch the promenade
			local lowest = math.huge
			for _, p in c:GetDescendants() do
				if p:IsA("BasePart") and p.Name == "Wheel" then
					lowest = math.min(lowest, p.Position.Y - p.Size.Y / 2)
				end
			end
			assert(math.abs(lowest - Bikes.STAND.Y) < 0.2, "parked wheel bottom " .. lowest)
		end
	end
	assert(parked == 4, "parked " .. parked)
end)

local dummy = Rigs.rig({ skin = Color3.new(1, 0.8, 0.6), shirt = Color3.new(1, 0, 0), trousers = Color3.new(0, 0, 1) })
step("rider gets a bike on the ground", function()
	assert(dummy, "no rig")
	local hum = dummy:FindFirstChildOfClass("Humanoid")
	local root = dummy:FindFirstChild("HumanoidRootPart")
	-- stand it on a test floor
	local floor = Instance.new("Part")
	floor.Anchored = true
	floor.Size = Vector3.new(40, 1, 40)
	floor.CFrame = CFrame.new(0, 499.5, 0)
	floor.Parent = workspace
	local ground = hum.HipHeight + root.Size.Y / 2
	dummy:PivotTo(CFrame.new(0, 500 + ground, 0))
	root.Anchored = true
	dummy.Parent = workspace
	local shoulder = dummy.RightUpperArm.RightShoulder.C0
	assert(Bikes.mountCharacter(dummy, dummy), "mount failed")
	local bike = dummy:FindFirstChild("HireBike")
	assert(bike, "no bike")
	task.wait(0.2)
	local lowest = math.huge
	for _, p in bike:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Wheel" then
			lowest = math.min(lowest, p.Position.Y - p.Size.Y / 2)
		end
	end
	assert(math.abs(lowest - 500) < 0.25, "wheel bottom " .. lowest .. " (ground 500)")
	local saddle = bike:FindFirstChild("Saddle")
	assert((saddle.Position - root.Position).Magnitude < 2, "saddle far from hips")
	assert(hum.WalkSpeed == Config.Bikes.RideSpeed, "speed " .. hum.WalkSpeed)
	assert(dummy.RightUpperArm.RightShoulder.C0 ~= shoulder, "arms not posed")
	assert(CollectionService:HasTag(dummy, "BikeRider"), "no tag")
	local motors = 0
	for _, d in bike:GetDescendants() do
		if d:IsA("Motor6D") then
			motors += 1
		end
	end
	assert(motors >= 10, "motors " .. motors)
	table.insert(out, string.format("     bike parts %d, wheel bottom %.2f", #bike:GetDescendants(), lowest - 500))
	Bikes.hopOff(dummy)
	assert(dummy:FindFirstChild("HireBike") == nil, "bike left behind")
	assert(dummy.RightUpperArm.RightShoulder.C0 == shoulder, "arms not reset")
	assert(hum.WalkSpeed == 16, "speed not reset " .. hum.WalkSpeed)
	assert(not CollectionService:HasTag(dummy, "BikeRider"), "tag left")
end)

return table.concat(out, "\n")
