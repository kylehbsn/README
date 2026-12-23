--!strict
-- Newer Roblox bodies are jointed with AnimationConstraints (plus ball
-- sockets for ragdolls) instead of the classic Motor6Ds. Everything in this
-- game that poses a body (walking townsfolk, people sat on benches, riders
-- on the hire bikes) turns Motor6Ds, so bodies are switched back to them:
-- each AnimationConstraint becomes a Motor6D with the same name, parts and
-- offsets, and its ball socket goes. Looks and moves just the same.

local Joints = {}

-- Swaps one joint. Returns true if it did.
local function swap(c: Instance): boolean
	if not c:IsA("AnimationConstraint") then
		return false
	end
	local a0, a1 = c.Attachment0, c.Attachment1
	local p0 = a0 and a0.Parent
	local p1 = a1 and a1.Parent
	if not a0 or not a1 or not p0 or not p1 or not p0:IsA("BasePart") or not p1:IsA("BasePart") then
		return false
	end
	local m = Instance.new("Motor6D")
	m.Name = c.Name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = a0.CFrame
	m.C1 = a1.CFrame
	local parent = c.Parent
	c:Destroy()
	local socket = p1:FindFirstChild(m.Name .. "BallSocket")
	if socket and socket:IsA("BallSocketConstraint") then
		socket:Destroy()
	end
	m.Parent = parent
	return true
end

-- Switches every joint in `model` to a Motor6D. Returns how many changed.
function Joints.classic(model: Instance): number
	local n = 0
	for _, d in model:GetDescendants() do
		if swap(d) then
			n += 1
		end
	end
	return n
end

-- Keeps a character on Motor6Ds, also when Roblox rebuilds its body
-- (e.g. when its look finishes loading).
function Joints.keepClassic(character: Model)
	Joints.classic(character)
	character.DescendantAdded:Connect(function(d)
		if d:IsA("AnimationConstraint") then
			task.defer(function()
				if d.Parent then
					swap(d)
				end
			end)
		end
	end)
end

return Joints
