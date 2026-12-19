--!strict
-- Proper Roblox-style characters (R15 bodies) for customers and staff.
-- One template is made when the server starts; everyone else is a quick
-- copy of it, recoloured and resized, so nothing waits on Roblox later.
-- If the template can't be made, rig() returns nil and the game falls back
-- to the old block people, so it never breaks.
--
-- Walking and idle arm/leg swings are done on each player's device
-- (client/NpcAnimator), driven by the "CodWalker" tag.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local Rigs = {}

Rigs.TAG = "CodWalker"

export type Look = {
	skin: Color3,
	shirt: Color3,
	trousers: Color3,
	shoes: Color3?,
	scale: number?,
}

local template: Model? = nil

-- Staff and customers never block players (Humanoids can switch their
-- torso collisions back on, so a collision group makes sure).
local NPC_GROUP = "Npc"
pcall(function()
	local PhysicsService = game:GetService("PhysicsService")
	if not PhysicsService:IsCollisionGroupRegistered(NPC_GROUP) then
		PhysicsService:RegisterCollisionGroup(NPC_GROUP)
	end
	PhysicsService:CollisionGroupSetCollidable(NPC_GROUP, "Default", false)
end)

local function quiet(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CollisionGroup = NPC_GROUP
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.BreakJointsOnDeath = false
		humanoid.EvaluateStateMachine = false -- no physics brain needed: we move them ourselves
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = true
		root.Transparency = 1
		model.PrimaryPart = root
	end
end

-- Make the template. Call once at start-up (it waits for Roblox).
function Rigs.init()
	local ok, result = pcall(function()
		local desc = Instance.new("HumanoidDescription")
		desc.UseAvatarSettings = false
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or typeof(result) ~= "Instance" or not (result :: Instance):IsA("Model") then
		warn("[Rigs] Couldn't make character template, using block people: " .. tostring(result))
		return
	end
	local model = result :: Model
	model.Name = "CodPerson"
	quiet(model)
	-- we colour each body part ourselves
	local bc = model:FindFirstChildOfClass("BodyColors")
	if bc then
		bc:Destroy()
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		-- Strip whatever face Roblox gave the default head (it can come with
		-- extra eyebrow/expression bits that show as stray lines), heads are
		-- left blank on purpose.
		for _, d in head:GetChildren() do
			if d:IsA("Decal") or d:IsA("SurfaceAppearance") or d:IsA("FaceControls") or d:IsA("WrapTarget") then
				d:Destroy()
			end
		end
		if head:IsA("MeshPart") then
			pcall(function()
				head.TextureID = ""
			end)
		end
	end
	model.Parent = ServerStorage
	template = model
end

function Rigs.ready(): boolean
	return template ~= nil
end

local SHIRT = { "UpperTorso", "LeftUpperArm", "RightUpperArm" }
local SKIN = { "Head", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand" }
local TROUSERS = { "LowerTorso", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg" }
local SHOES = { "LeftFoot", "RightFoot" }

local function paint(model: Model, names: { string }, colour: Color3)
	for _, n in names do
		local p = model:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			p.Color = colour
		end
	end
end

function Rigs.dress(model: Model, look: Look)
	paint(model, SHIRT, look.shirt)
	paint(model, SKIN, look.skin)
	paint(model, TROUSERS, look.trousers)
	paint(model, SHOES, look.shoes or Color3.fromRGB(45, 40, 40))
end

-- A new character, or nil if the template isn't available.
function Rigs.rig(look: Look): Model?
	local t = template
	if not t then
		return nil
	end
	local model = t:Clone()
	Rigs.dress(model, look)
	if look.scale and look.scale ~= 1 then
		model:ScaleTo(look.scale)
	end
	CollectionService:AddTag(model, Rigs.TAG)
	return model
end

-- Height of the root part's centre above the ground, for placing a rig.
function Rigs.rootHeight(model: Model): number
	local root = model.PrimaryPart
	if not root then
		return 3
	end
	-- measured from the feet, so it's right at any size
	local lowest = math.huge
	for _, name in { "LeftFoot", "RightFoot" } do
		local foot = model:FindFirstChild(name)
		if foot and foot:IsA("BasePart") then
			lowest = math.min(lowest, foot.Position.Y - foot.Size.Y / 2)
		end
	end
	if lowest == math.huge then
		return 3
	end
	return root.Position.Y - lowest
end

-- Stick an accessory part onto a body part, offset from it.
function Rigs.attach(model: Model, partName: string, piece: BasePart, offset: CFrame)
	local base = model:FindFirstChild(partName)
	if not base or not base:IsA("BasePart") then
		piece:Destroy()
		return
	end
	piece.Anchored = false
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.Massless = true
	piece.CFrame = base.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = base
	weld.Part1 = piece
	weld.Parent = piece
	piece.Parent = model
end

-- Round shapes for hats and hair, so nothing boxy pokes through the
-- rounded head. Returns the extra turn a cylinder needs to stand upright.
-- For "cylinder", size is (height, diameter, diameter).
function Rigs.shape(p: Part, kind: string?): CFrame
	if kind == "cylinder" then
		p.Shape = Enum.PartType.Cylinder
		return CFrame.Angles(0, 0, math.pi / 2)
	elseif kind == "dome" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	return CFrame.identity
end

-- Size of a body part (for fitting hats to heads).
function Rigs.size(model: Model, partName: string): Vector3
	local p = model:FindFirstChild(partName)
	return if p and p:IsA("BasePart") then p.Size else Vector3.new(1.2, 1.2, 1.2)
end

return Rigs
