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
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Joints = require(ReplicatedStorage.Shared.Joints)

local Rigs = {}

Rigs.TAG = "CodWalker"

export type Look = {
	skin: Color3,
	shirt: Color3,
	trousers: Color3,
	shoes: Color3?,
	scale: number?,
	build: number?, -- 1 slim, 2 average, 3 sturdy (random if not given)
}

-- Three body shapes, so a crowd isn't all one size: slimmer, longer limbs
-- and a smaller head than Roblox's chunky default reads as a real person.
local BUILDS = {
	{ HeightScale = 1.02, WidthScale = 0.82, DepthScale = 0.84, HeadScale = 0.88 },
	{ HeightScale = 1, WidthScale = 0.9, DepthScale = 0.9, HeadScale = 0.9 },
	{ HeightScale = 0.97, WidthScale = 1, DepthScale = 1, HeadScale = 0.92 },
}
local templates: { Model } = {}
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

-- Clothing details stuck onto a body: a shirt collar and placket, sleeve
-- hems, a belt with a buckle, trouser turn-ups and shoe soles. dress()
-- colours them to match the clothes.
local function detail(model: Model)
	local function add(name: string, onPart: string, size: Vector3, offset: CFrame, cylinder: boolean?)
		local base = model:FindFirstChild(onPart)
		if not base or not base:IsA("BasePart") then
			return
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CastShadow = false
		local turn = CFrame.identity
		if cylinder then
			p.Shape = Enum.PartType.Cylinder
			turn = CFrame.Angles(0, 0, math.pi / 2)
		end
		Rigs.attach(model, onPart, p, offset * turn)
	end
	local function sz(n: string): Vector3
		local p = model:FindFirstChild(n)
		return if p and p:IsA("BasePart") then p.Size else Vector3.one
	end
	local ts, ls = sz("UpperTorso"), sz("LowerTorso")
	add("Collar", "UpperTorso", Vector3.new(0.16, ts.X * 0.48, ts.Z * 0.78), CFrame.new(0, ts.Y / 2 - 0.02, 0), true)
	add("Placket", "UpperTorso", Vector3.new(0.16, ts.Y * 0.6, 0.04), CFrame.new(0, ts.Y * 0.15, -ts.Z / 2 - 0.01))
	for _, side in { "Left", "Right" } do
		local a = sz(side .. "UpperArm")
		add("SleeveHem", side .. "UpperArm", Vector3.new(a.X * 1.08, 0.14, a.Z * 1.08), CFrame.new(0, -a.Y / 2 + 0.1, 0))
		local l = sz(side .. "LowerLeg")
		add("TrouserHem", side .. "LowerLeg", Vector3.new(l.X * 1.08, 0.16, l.Z * 1.08), CFrame.new(0, -l.Y / 2 + 0.1, 0))
		local f = sz(side .. "Foot")
		add("Sole", side .. "Foot", Vector3.new(f.X * 1.06, 0.1, f.Z * 1.08), CFrame.new(0, -f.Y / 2 + 0.04, -0.02))
	end
	add("Belt", "LowerTorso", Vector3.new(ls.X * 1.04, 0.16, ls.Z * 1.06), CFrame.new(0, ls.Y / 2 - 0.08, 0))
	add("Buckle", "LowerTorso", Vector3.new(0.26, 0.2, 0.06), CFrame.new(0, ls.Y / 2 - 0.08, -ls.Z * 0.53 - 0.02))
end

-- Make the templates. Call once at start-up (it waits for Roblox).
function Rigs.init()
	for i, scales in BUILDS do
		local ok, result = pcall(function()
			local desc = Instance.new("HumanoidDescription")
			desc.UseAvatarSettings = false
			for k, v in scales do
				(desc :: any)[k] = v
			end
			return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
		end)
		if not ok or typeof(result) ~= "Instance" or not (result :: Instance):IsA("Model") then
			warn("[Rigs] Couldn't make character template, using block people: " .. tostring(result))
			continue
		end
		local model = result :: Model
		model.Name = "CodPerson"
		Joints.classic(model) -- so our poses and walk cycles can turn the joints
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
		detail(model)
		model.Name = "CodPerson" .. i
		model.Parent = ServerStorage
		templates[i] = model
		template = template or model
	end
end

-- Players' bodies too, so riders can be posed on every screen.
function Rigs.watchPlayers()
	local function onPlayer(player: Player)
		if player.Character then
			Joints.keepClassic(player.Character)
		end
		player.CharacterAdded:Connect(Joints.keepClassic)
	end
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerAdded:Connect(onPlayer)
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

local function cloth(model: Model, names: { string }, variant: string)
	for _, n in names do
		local p = model:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			p.Material = Enum.Material.Fabric
			p.MaterialVariant = variant
		end
	end
end

local function shade(c: Color3, by: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), by)
end

function Rigs.dress(model: Model, look: Look)
	paint(model, SHIRT, look.shirt)
	paint(model, SKIN, look.skin)
	paint(model, TROUSERS, look.trousers)
	local shoes = look.shoes or Color3.fromRGB(45, 40, 40)
	paint(model, SHOES, shoes)
	-- woven cloth for clothes (cotton tops, twill trousers), leather shoes
	cloth(model, SHIRT, "")
	cloth(model, TROUSERS, "CodDenim")
	for _, n in SHOES do
		local p = model:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			p.Material = Enum.Material.Leather
		end
	end
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") then
			if d.Name == "Collar" or d.Name == "SleeveHem" or d.Name == "Placket" then
				d.Color = shade(look.shirt, 0.18)
				d.Material = Enum.Material.Fabric
			elseif d.Name == "TrouserHem" then
				d.Color = shade(look.trousers, 0.15)
				d.Material = Enum.Material.Fabric
				d.MaterialVariant = "CodDenim"
			elseif d.Name == "Belt" then
				d.Color = Color3.fromRGB(55, 38, 28)
				d.Material = Enum.Material.Leather
			elseif d.Name == "Buckle" then
				d.Color = Color3.fromRGB(200, 180, 120)
				d.Material = Enum.Material.Metal
			elseif d.Name == "Sole" then
				d.Color = if shoes.R + shoes.G + shoes.B > 1.5 then Color3.fromRGB(70, 65, 60) else Color3.fromRGB(230, 228, 220)
				d.Material = Enum.Material.Rubber
			end
		end
	end
end

-- A new character, or nil if the template isn't available.
function Rigs.rig(look: Look): Model?
	local t = templates[look.build or math.random(1, math.max(1, #templates))] or template
	if not t then
		return nil
	end
	local model = t:Clone()
	model.Name = "CodPerson"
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
