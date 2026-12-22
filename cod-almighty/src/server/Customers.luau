--!strict
-- Blocky NPC customers. They are only for show: the money they "pay" is the
-- food the kitchen has cooked since the last customer (see Economy.cook).
-- Customers are pooled and capped per plot so cheap phones stay smooth.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)
local Rigs = require(script.Parent.Rigs)
local Images = require(ReplicatedStorage.Shared.Images)

local Customers = {}

local SHIRTS = {
	Color3.fromRGB(240, 90, 90),
	Color3.fromRGB(90, 160, 240),
	Color3.fromRGB(250, 200, 70),
	Color3.fromRGB(120, 200, 110),
	Color3.fromRGB(200, 120, 220),
	Color3.fromRGB(255, 150, 70),
}
local SKINS = {
	Color3.fromRGB(255, 220, 190),
	Color3.fromRGB(230, 185, 145),
	Color3.fromRGB(190, 135, 95),
	Color3.fromRGB(120, 80, 55),
}
local HATS = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(240, 70, 70),
	Color3.fromRGB(60, 120, 220),
}

local HAIRS = {
	Color3.fromRGB(60, 40, 25),
	Color3.fromRGB(230, 190, 110),
	Color3.fromRGB(25, 25, 30),
	Color3.fromRGB(200, 200, 205),
	Color3.fromRGB(170, 70, 40),
}

local SCHOOL_COLOURS = { Color3.fromRGB(180, 30, 40), Color3.fromRGB(30, 60, 140), Color3.fromRGB(30, 110, 60), Color3.fromRGB(110, 40, 120) }

local ROOT_HEIGHT = 3 -- body centre above the ground

type Npc = {
	model: Model,
	root: BasePart,
	tag: TextLabel,
	busy: boolean,
	vip: string?, -- name, if this one is a VIP
	prompt: ProximityPrompt,
	onServe: ((player: Player) -> ())?,
	rootHeight: number, -- root centre above the ground
	rig: boolean, -- a proper character (true) or the old block person
	small: boolean, -- child-sized (school trips)
	kind: string?, -- "surfer" | "pensioner" | "pupil" | "teacher", or nil for anyone
	uniform: Color3?, -- a school trip's jumper colour
	speed: number, -- walking speed multiplier
}

local TROUSERS = {
	Color3.fromRGB(50, 60, 90),
	Color3.fromRGB(70, 70, 75),
	Color3.fromRGB(110, 85, 60),
	Color3.fromRGB(40, 90, 140),
	Color3.fromRGB(200, 190, 160),
}

-- One shared pool for the whole server.
local pool: { Npc } = {}
local storage = Instance.new("Folder")
storage.Name = "CustomerPool"

local function finishNpc(model: Model, root: BasePart, tag: TextLabel, rootHeight: number, rig: boolean, small: boolean?): Npc
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = Color3.fromRGB(255, 210, 60)
	sparkles.Enabled = false
	sparkles.Parent = root
	-- VIPs are served with a prompt (tap on phones, F on keyboard, Y on a controller)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Serve"
	prompt.ObjectText = "VIP"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.Vip.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.Enabled = false
	prompt.Parent = root
	model.Parent = storage
	local npc: Npc = {
		model = model,
		root = root,
		tag = tag,
		busy = false,
		vip = nil,
		prompt = prompt,
		onServe = nil,
		rootHeight = rootHeight,
		rig = rig,
		small = small == true,
		kind = nil,
		uniform = nil,
		speed = 1,
	}
	prompt.Triggered:Connect(function(player)
		local fn = npc.onServe
		if fn then
			fn(player)
		end
	end)
	return npc
end

local function makeBlockNpc(): Npc
	local model = Instance.new("Model")
	model.Name = "Customer"
	local root = Build.part(model, {
		Name = "Root",
		Size = Vector3.new(2.4, 2.2, 1.2),
		CFrame = CFrame.new(0, ROOT_HEIGHT, 0),
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	})
	local legs = Build.part(model, {
		Name = "Legs",
		Size = Vector3.new(2, 1.9, 1),
		CFrame = CFrame.new(0, 0.95, 0),
		Color = Color3.fromRGB(50, 60, 90),
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	local head = Build.part(model, {
		Name = "Head",
		shape = "Ball",
		Size = Vector3.new(1.8, 1.8, 1.8),
		CFrame = CFrame.new(0, 5, 0),
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	local hat = Build.part(model, {
		Name = "Hat",
		Size = Vector3.new(1.9, 0.5, 1.9),
		CFrame = CFrame.new(0, 5.9, 0),
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	local function bit(name: string, props: Build.PartProps): BasePart
		props.Name = name
		props.CanCollide = false
		props.CanQuery = false
		props.CanTouch = false
		props.CastShadow = false
		return Build.part(model, props)
	end
	local parts = { legs, head, hat }
	for side = -1, 1, 2 do
		table.insert(parts, bit("Arm", { Size = Vector3.new(0.7, 2, 0.8), CFrame = CFrame.new(side * 1.55, ROOT_HEIGHT, 0) }))
		table.insert(parts, bit("Eye", { shape = "Ball", Size = Vector3.new(0.28, 0.28, 0.28), CFrame = CFrame.new(side * 0.35, 5.2, -0.82), Color = Color3.fromRGB(20, 20, 30) }))
	end
	table.insert(parts, bit("Smile", { Size = Vector3.new(0.6, 0.12, 0.1), CFrame = CFrame.new(0, 4.6, -0.86), Color = Color3.fromRGB(120, 40, 40) }))
	table.insert(parts, bit("VipHat", { Size = Vector3.new(1.3, 1.5, 1.3), CFrame = CFrame.new(0, 6.5, 0), Color = Color3.fromRGB(25, 25, 30), Transparency = 1 }))
	table.insert(parts, bit("VipBand", { Size = Vector3.new(1.4, 0.35, 1.4), CFrame = CFrame.new(0, 5.95, 0), Color = Color3.fromRGB(255, 200, 40), Material = Enum.Material.Neon, Transparency = 1 }))
	table.insert(parts, bit("Hair", { Size = Vector3.new(1.9, 0.6, 1.9), CFrame = CFrame.new(0, 5.75, 0.1) }))
	-- a cone of chips, only shown once they've been served
	table.insert(parts, bit("Cone", { shape = "Wedge", Size = Vector3.new(0.6, 0.9, 0.6), CFrame = CFrame.new(1.55, 2.3, -0.7) * CFrame.Angles(math.pi, 0, 0), Color = Color3.fromRGB(240, 80, 70), Transparency = 1 }))
	table.insert(parts, bit("ConeChips", { Size = Vector3.new(0.5, 0.4, 0.5), CFrame = CFrame.new(1.55, 2.95, -0.7), Color = Color3.fromRGB(255, 215, 90), Transparency = 1 }))
	Build.weldTo(root, parts)
	model.PrimaryPart = root
	local tag = Build.billboard(head, "", 2.5, 4, 1.5)
	tag.TextColor3 = Color3.fromRGB(120, 255, 120);
	(tag.Parent :: BillboardGui).Enabled = false
	return finishNpc(model, root, tag, ROOT_HEIGHT, false)
end

-- A proper character, with hats, hair and a chip cone fitted to it.
local function makeRigNpc(small: boolean?): Npc?
	local r = Random.new()
	local scales = { 0.86, 1, 1, 1.08 }
	local scale = if small then 0.72 else scales[r:NextInteger(1, #scales)]
	local model = Rigs.rig({
		skin = SKINS[1],
		shirt = SHIRTS[1],
		trousers = TROUSERS[1],
		scale = scale,
	})
	if not model then
		return nil
	end
	model.Name = "Customer"
	local root = model.PrimaryPart :: BasePart
	local head = model:FindFirstChild("Head") :: BasePart
	local hs = Rigs.size(model, "Head")
	local function piece(name: string, size: Vector3, colour: Color3, onPart: string, offset: CFrame, hidden: boolean, material: Enum.Material?, kind: string?)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = colour
		p.Material = material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CastShadow = false
		p.Transparency = if hidden then 1 else 0
		Rigs.attach(model, onPart, p, offset * Rigs.shape(p, kind))
		return p
	end
	-- an optional extra (hats, glasses, bags...), switched on by dress()
	local function extra(group: string, name: string, size: Vector3, colour: Color3, onPart: string, offset: CFrame, kind: string?, keepColour: boolean?): BasePart
		local p = piece(name, size, colour, onPart, offset, true, nil, kind)
		p:SetAttribute("Acc", group)
		p:SetAttribute("KeepColour", keepColour == true)
		return p
	end
	local ts = Rigs.size(model, "UpperTorso")
	-- all round, and sitting on top of the head so nothing cuts across the face
	-- flat cap, tipped forward a touch
	piece("Hat", Vector3.new(hs.Y * 0.2, hs.X * 1.12, hs.Z * 1.12), HATS[1], "Head", CFrame.new(0, hs.Y * 0.5, hs.Z * 0.02) * CFrame.Angles(math.rad(-8), 0, 0), true, nil, "cylinder"):SetAttribute(
		"Acc",
		"hat:flat"
	)
	-- baseball cap (brim at the front, which is -Z)
	extra("hat:cap", "CapCrown", Vector3.new(hs.X * 1.05, hs.Y * 0.5, hs.Z * 1.05), HATS[1], "Head", CFrame.new(0, hs.Y * 0.38, 0), "dome")
	extra("hat:cap", "CapBrim", Vector3.new(hs.X * 0.8, hs.Y * 0.06, hs.Z * 0.5), HATS[1], "Head", CFrame.new(0, hs.Y * 0.34, -hs.Z * 0.62))
	-- bucket hat
	extra("hat:bucket", "BucketTop", Vector3.new(hs.Y * 0.36, hs.X * 1.02, hs.Z * 1.02), HATS[1], "Head", CFrame.new(0, hs.Y * 0.56, 0), "cylinder")
	extra("hat:bucket", "BucketBrim", Vector3.new(hs.Y * 0.06, hs.X * 1.45, hs.Z * 1.45), HATS[1], "Head", CFrame.new(0, hs.Y * 0.4, 0), "cylinder")
	-- big floppy sun hat with a ribbon
	extra("hat:sun", "SunBrim", Vector3.new(hs.Y * 0.05, hs.X * 2, hs.Z * 2), Color3.fromRGB(240, 220, 160), "Head", CFrame.new(0, hs.Y * 0.42, 0), "cylinder", true)
	extra("hat:sun", "SunTop", Vector3.new(hs.X * 1.02, hs.Y * 0.55, hs.Z * 1.02), Color3.fromRGB(240, 220, 160), "Head", CFrame.new(0, hs.Y * 0.45, 0), "dome", true)
	extra("hat:sun", "SunRibbon", Vector3.new(hs.Y * 0.1, hs.X * 1.04, hs.Z * 1.04), HATS[2], "Head", CFrame.new(0, hs.Y * 0.5, 0), "cylinder")
	-- sunglasses, a scarf, a backpack and a shopping bag
	extra("glasses", "Sunglasses", Vector3.new(hs.X * 0.9, hs.Y * 0.16, 0.08), Color3.fromRGB(20, 20, 28), "Head", CFrame.new(0, hs.Y * 0.08, -hs.Z * 0.5 - 0.04), nil, true)
	extra("scarf", "ScarfRing", Vector3.new(ts.Y * 0.2, ts.X * 0.62, ts.Z * 1.1), HATS[2], "UpperTorso", CFrame.new(0, ts.Y * 0.46, 0), "cylinder")
	extra("scarf", "ScarfTail", Vector3.new(ts.X * 0.18, ts.Y * 0.5, 0.1), HATS[2], "UpperTorso", CFrame.new(ts.X * 0.18, ts.Y * 0.18, -ts.Z * 0.5 - 0.06))
	extra("backpack", "Backpack", Vector3.new(ts.X * 0.7, ts.Y * 0.75, ts.Z * 0.5), HATS[3], "UpperTorso", CFrame.new(0, -ts.Y * 0.02, ts.Z * 0.5 + ts.Z * 0.25))
	extra("bag", "ShoppingBag", Vector3.new(0.75, 0.85, 0.35), Color3.fromRGB(250, 250, 245), "LeftHand", CFrame.new(0, -0.6, 0), nil, true)
	extra("bag", "BagHandle", Vector3.new(0.08, 0.35, 0.3), Color3.fromRGB(250, 250, 245), "LeftHand", CFrame.new(0, -0.05, 0), nil, true)
	-- a surfboard on the back, a walking stick, and a hi-vis tabard
	extra("surfboard", "Surfboard", Vector3.new(ts.X * 0.75, ts.Y * 3.4, 0.22), Color3.fromRGB(80, 200, 230), "UpperTorso", CFrame.new(0, ts.Y * 0.1, ts.Z * 0.5 + 0.2) * CFrame.Angles(0, 0, math.rad(12)), "dome", true)
	extra("surfboard", "SurfStripe", Vector3.new(ts.X * 0.18, ts.Y * 3.1, 0.24), Color3.fromRGB(255, 140, 60), "UpperTorso", CFrame.new(0, ts.Y * 0.1, ts.Z * 0.5 + 0.21) * CFrame.Angles(0, 0, math.rad(12)), nil, true)
	extra("stick", "WalkingStick", Vector3.new(0.14, 2.4, 0.14), Color3.fromRGB(110, 70, 40), "LeftHand", CFrame.new(0, -1.15, -0.1), "cylinder", true)
	extra("stick", "StickHandle", Vector3.new(0.14, 0.14, 0.5), Color3.fromRGB(110, 70, 40), "LeftHand", CFrame.new(0, 0, -0.2), nil, true)
	extra("hivis", "HiVis", Vector3.new(ts.X * 1.04, ts.Y * 0.9, ts.Z * 1.08), Color3.fromRGB(215, 255, 40), "UpperTorso", CFrame.new(0, -ts.Y * 0.02, 0), nil, true)
	extra("hivis", "HiVisStripe", Vector3.new(ts.X * 1.06, ts.Y * 0.1, ts.Z * 1.1), Color3.fromRGB(220, 220, 225), "UpperTorso", CFrame.new(0, -ts.Y * 0.2, 0), nil, true)
	-- shirt patterns (tinted the shirt's colour in dress())
	local torso = model:FindFirstChild("UpperTorso") :: BasePart
	for _, face in Build.SIDE_FACES do
		local t = Instance.new("Texture")
		t.Name = "ShirtPattern"
		t.Face = face
		t.StudsPerTileU = if face == Enum.NormalId.Left or face == Enum.NormalId.Right then ts.Z else ts.X
		t.StudsPerTileV = ts.Y
		t.Transparency = 1
		t.Parent = torso
	end
	-- hair: a dome over the top and back of the head
	piece("Hair", Vector3.new(hs.X * 1.06, hs.Y * 0.55, hs.Z * 1.08), HAIRS[1], "Head", CFrame.new(0, hs.Y * 0.36, hs.Z * 0.08), true, nil, "dome")
	piece("VipHat", Vector3.new(hs.Y * 0.95, hs.X * 0.8, hs.Z * 0.8), Color3.fromRGB(25, 25, 30), "Head", CFrame.new(0, hs.Y * 0.95, 0), true, nil, "cylinder")
	piece("VipBand", Vector3.new(hs.Y * 0.16, hs.X * 0.84, hs.Z * 0.84), Color3.fromRGB(255, 200, 40), "Head", CFrame.new(0, hs.Y * 0.6, 0), true, Enum.Material.Neon, "cylinder")
	local cone = Instance.new("WedgePart")
	cone.Name = "Cone"
	cone.Size = Vector3.new(0.5, 0.8, 0.5)
	cone.Color = Color3.fromRGB(240, 80, 70)
	cone.Transparency = 1
	cone.CastShadow = false
	Rigs.attach(model, "RightHand", cone, CFrame.new(0, 0.1, -0.45) * CFrame.Angles(math.pi, 0, 0))
	Build.texture(cone, "chip_paper", 0.6, 0.6, Build.ALL_FACES) -- wrapped in chip paper
	piece("ConeChips", Vector3.new(0.45, 0.35, 0.45), Color3.fromRGB(255, 215, 90), "RightHand", CFrame.new(0, 0.65, -0.45), true)
	local tag = Build.billboard(head, "", 2.5, 4, 1.5)
	tag.TextColor3 = Color3.fromRGB(120, 255, 120);
	(tag.Parent :: BillboardGui).Enabled = false
	return finishNpc(model, root, tag, Rigs.rootHeight(model), true, small)
end

local function makeNpc(small: boolean?): Npc
	local npc = makeRigNpc(small) or makeBlockNpc()
	npc.small = small == true
	return npc
end

local function takeNpc(small: boolean?): Npc
	for _, npc in pool do
		if not npc.busy and npc.small == (small == true) then
			npc.busy = true
			return npc
		end
	end
	local npc = makeNpc(small)
	npc.busy = true
	table.insert(pool, npc)
	return npc
end

local PATTERNS = { "", "", "", "shirt_stripes", "shirt_hawaiian", "shirt_hoodie", "shirt_football" }
local ACC_COLOURS = {
	Color3.fromRGB(240, 70, 70),
	Color3.fromRGB(60, 120, 220),
	Color3.fromRGB(255, 200, 50),
	Color3.fromRGB(90, 190, 110),
	Color3.fromRGB(250, 250, 250),
	Color3.fromRGB(40, 40, 50),
}

-- Pick this customer's outfit: shirt pattern, hat or hair, and extras.
local function dressRig(npc: Npc, r: Random, shirt: Color3)
	local torso = npc.model:FindFirstChild("UpperTorso")
	local pattern = if npc.kind == nil then PATTERNS[r:NextInteger(1, #PATTERNS)] else ""
	local image = Images.get(Images.textures, pattern)
	if torso then
		for _, t in torso:GetChildren() do
			if t:IsA("Texture") and t.Name == "ShirtPattern" then
				-- the hoodie pocket is only on the front
				local show = image ~= "" and (pattern ~= "shirt_hoodie" or t.Face == Enum.NormalId.Front)
				t.Texture = image
				t.Color3 = shirt
				t.Transparency = if show then 0 else 1
			end
		end
	end
	local hats = { "hat:flat", "hat:cap", "hat:bucket", "hat:sun" }
	local on: { [string]: boolean } = {}
	local kind = npc.kind
	local colours: { [string]: Color3 } = {}
	if kind == "surfer" then
		on.glasses = r:NextNumber() < 0.6
		on.surfboard = true
	elseif kind == "pensioner" then
		if r:NextNumber() < 0.5 then
			on["hat:flat"] = true
		end
		on.stick = true
		on.scarf = r:NextNumber() < 0.4
	elseif kind == "pupil" then
		on.backpack = true
		if r:NextNumber() < 0.5 then
			on["hat:cap"] = true
			colours["hat:cap"] = npc.uniform
		end
	elseif kind == "teacher" then
		on.hivis = true
		on.glasses = r:NextNumber() < 0.4
	else
		if npc.vip == nil and r:NextNumber() < 0.55 then
			on[hats[r:NextInteger(1, #hats)]] = true
		end
		on.glasses = r:NextNumber() < 0.25
		on.scarf = r:NextNumber() < 0.15
		on.backpack = r:NextNumber() < 0.15
		on.bag = r:NextNumber() < 0.2
	end
	for _, p in npc.model:GetChildren() do
		local group = p:GetAttribute("Acc")
		if p:IsA("BasePart") and type(group) == "string" then
			p.Transparency = if on[group] then 0 else 1
			if on[group] and p:GetAttribute("KeepColour") ~= true then
				colours[group] = colours[group] or ACC_COLOURS[r:NextInteger(1, #ACC_COLOURS)]
				p.Color = colours[group]
			end
		end
	end
	local hatOn = false
	for _, h in hats do
		hatOn = hatOn or on[h] == true
	end
	return hatOn
end

local WETSUITS = { Color3.fromRGB(25, 30, 40), Color3.fromRGB(20, 50, 90), Color3.fromRGB(30, 30, 30) }
local CARDIGANS = { Color3.fromRGB(150, 60, 70), Color3.fromRGB(190, 170, 130), Color3.fromRGB(90, 110, 80), Color3.fromRGB(120, 140, 180) }
local GREY_HAIR = { Color3.fromRGB(215, 215, 220), Color3.fromRGB(180, 180, 185), Color3.fromRGB(240, 240, 240) }

local function dress(npc: Npc)
	local r = Random.new()
	local shirt = SHIRTS[r:NextInteger(1, #SHIRTS)]
	local trousers = TROUSERS[r:NextInteger(1, #TROUSERS)]
	local hairColour = HAIRS[r:NextInteger(1, #HAIRS)]
	local kind = npc.kind
	if kind == "surfer" then
		shirt = WETSUITS[r:NextInteger(1, #WETSUITS)]
		trousers = shirt
		hairColour = Color3.fromRGB(235, 200, 120)
	elseif kind == "pensioner" then
		shirt = CARDIGANS[r:NextInteger(1, #CARDIGANS)]
		trousers = Color3.fromRGB(110, 110, 115)
		hairColour = GREY_HAIR[r:NextInteger(1, #GREY_HAIR)]
	elseif kind == "pupil" then
		shirt = npc.uniform or Color3.fromRGB(180, 30, 40)
		trousers = Color3.fromRGB(45, 50, 70)
	elseif kind == "teacher" then
		trousers = Color3.fromRGB(45, 50, 70)
	end
	npc.model:SetAttribute("Kind", kind)
	local skin = SKINS[r:NextInteger(1, #SKINS)]
	local hat = npc.model:FindFirstChild("Hat") :: BasePart
	local hair = npc.model:FindFirstChild("Hair") :: BasePart
	local showHat
	if npc.rig then
		Rigs.dress(npc.model, { skin = skin, shirt = shirt, trousers = trousers })
		showHat = dressRig(npc, r, shirt)
	else
		npc.root.Color = shirt;
		(npc.model:FindFirstChild("Head") :: BasePart).Color = skin
		showHat = r:NextNumber() < 0.5
		hat.Transparency = if showHat then 0 else 1
		hat.Color = HATS[r:NextInteger(1, #HATS)]
	end
	local isVip = npc.vip ~= nil
	hair.Transparency = if showHat or isVip then 1 else 0
	hair.Color = hairColour
	for _, child in npc.model:GetChildren() do
		if child.Name == "Arm" and child:IsA("BasePart") then
			child.Color = shirt
		end
	end
	Customers.showChips(npc, false)
	for _, name in { "VipHat", "VipBand" } do
		(npc.model:FindFirstChild(name) :: BasePart).Transparency = if isVip then 0 else 1
	end
	if isVip then
		hat.Transparency = 1
	end
	(npc.root:FindFirstChildOfClass("Sparkles") :: Sparkles).Enabled = isVip
	if isVip then
		npc.tag.Text = "⭐ " .. (npc.vip :: string)
		npc.tag.TextColor3 = Color3.fromRGB(255, 215, 60);
		(npc.tag.Parent :: BillboardGui).Enabled = true
	else
		npc.tag.TextColor3 = Color3.fromRGB(120, 255, 120)
	end
end

function Customers.showChips(npc: Npc, on: boolean)
	-- walking off munching (animated on each device by NpcAnimator)
	npc.model:SetAttribute("Eating", on)
	for _, name in { "Cone", "ConeChips" } do
		local p = npc.model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p.Transparency = if on then 0 else 1
		end
	end
end

local function releaseNpc(npc: Npc)
	(npc.tag.Parent :: BillboardGui).Enabled = false
	npc.prompt.Enabled = false
	npc.onServe = nil
	npc.vip = nil
	npc.kind = nil
	npc.uniform = nil
	npc.speed = 1
	npc.model.Parent = storage
	npc.busy = false
end

-- Walk in a straight line, facing where we go. Yields until there.
local function walkTo(npc: Npc, ground: Vector3)
	local target = ground + Vector3.new(0, npc.rootHeight, 0)
	local from = npc.root.Position
	local flat = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
	local dist = flat.Magnitude
	if dist < 0.05 then
		return
	end
	local look = CFrame.lookAt(from, from + flat)
	npc.root.CFrame = look
	local tween = TweenService:Create(
		npc.root,
		TweenInfo.new(dist / (Config.Customers.WalkSpeed * npc.speed), Enum.EasingStyle.Linear),
		{ CFrame = CFrame.lookAt(target, target + flat) }
	)
	tween:Play()
	tween.Completed:Wait()
end

-- A queue for one plot. `getPoints` gives world ground points:
--   spawn, entry, exitVia, exit and queue spots (first is at the hatch).
export type PlotPoints = {
	spawn: Vector3,
	entry: Vector3, -- on the promenade, in line with the hatch
	exitVia: Vector3, -- just off the queue, so leavers do not clip props
	exit: Vector3,
	queue: { Vector3 },
}

export type Queue = {
	running: boolean,
	line: { Npc },
	points: PlotPoints,
	onPay: () -> number,
	-- a VIP was served by `player`; returns the tip shown above their head
	onVip: ((player: Player, name: string) -> number)?,
	onVipLost: (() -> ())?,
	review: (() -> string?)?, -- a review to show over a customer's head, sometimes
	pendingVip: string?,
	callVip: (self: Queue, name: string) -> (),
	stop: (self: Queue) -> (),
}

-- At the hatch, a VIP waits a while to be served. Returns once served or
-- out of patience.
local function waitForService(q: Queue, npc: Npc)
	local name = npc.vip :: string
	local served = false
	npc.prompt.ObjectText = name
	npc.prompt.Enabled = true
	npc.onServe = function(player: Player)
		if served or not q.running then
			return
		end
		-- belt and braces: they must really be standing close by
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or (root.Position - npc.root.Position).Magnitude > Config.Vip.PromptDistance + 6 then
			return
		end
		served = true
		npc.prompt.Enabled = false
		local tip = if q.onVip then q.onVip(player, name) else 0
		npc.tag.Text = "Tip +£" .. tip .. "! Splendid!"
	end
	local deadline = os.clock() + Config.Vip.PatienceSeconds
	while not served and q.running and os.clock() < deadline do
		npc.tag.Text = "⭐ " .. name .. ": serve me! " .. math.ceil(deadline - os.clock())
		task.wait(0.25)
	end
	npc.prompt.Enabled = false
	npc.onServe = nil
	if not served then
		npc.tag.Text = "Hmph! Too slow."
		npc.tag.TextColor3 = Color3.fromRGB(255, 140, 120)
		if q.onVipLost then
			q.onVipLost()
		end
	end
end

local function indexOf(list: { Npc }, npc: Npc): number?
	return table.find(list, npc)
end

local function runCustomer(q: Queue, npc: Npc)
	dress(npc)
	npc.root.CFrame = CFrame.new(q.points.spawn + Vector3.new(0, npc.rootHeight, 0))
	npc.model.Parent = workspace
	table.insert(q.line, npc)
	walkTo(npc, q.points.entry)
	while q.running do
		local i = indexOf(q.line, npc)
		if not i then
			break
		end
		walkTo(npc, q.points.queue[math.min(i, #q.points.queue)])
		if not q.running then
			break
		end
		if indexOf(q.line, npc) == 1 then
			if npc.vip then
				waitForService(q, npc)
			end
			task.wait(Config.Customers.ServeSeconds)
			if not q.running then
				break
			end
			local paid = q.onPay()
			Customers.showChips(npc, true)
			if paid > 0 and not npc.vip then
				npc.tag.Text = "+£" .. paid;
				(npc.tag.Parent :: BillboardGui).Enabled = true
				-- some leave a review as they go
				local said = if q.review then q.review() else nil
				if said then
					local tag = npc.tag
					task.delay(1.3, function()
						if tag.Parent then
							tag.Text = "“" .. said .. "”"
						end
					end)
				end
			end
			table.remove(q.line, 1)
			break
		end
		task.wait(0.3)
	end
	local i = indexOf(q.line, npc)
	if i then
		table.remove(q.line, i)
	end
	if q.running then
		walkTo(npc, q.points.exitVia)
		walkTo(npc, q.points.exit)
	end
	releaseNpc(npc)
end

-- Start customers for a plot. `intervalOf` says how often a new one comes.
function Customers.start(points: PlotPoints, onPay: () -> number, intervalOf: () -> number): Queue
	local q: Queue = {
		running = true,
		line = {},
		points = points,
		onPay = onPay,
		onVip = nil,
		pendingVip = nil,
		callVip = function(self: Queue, name: string)
			self.pendingVip = name
		end,
		stop = function(self: Queue)
			self.running = false
		end,
	}
	local r = Random.new()
	local types = Config.Customers.Types
	task.spawn(function()
		while q.running do
			if #q.line < Config.Customers.MaxPerPlot then
				if q.pendingVip == nil and #q.line == 0 and r:NextNumber() < types.SchoolTrip then
					-- a school trip: a teacher and a line of children in
					-- matching jumpers. Then a breather, so on average it
					-- brings no more customers than usual.
					local jumper = SCHOOL_COLOURS[r:NextInteger(1, #SCHOOL_COLOURS)]
					local group = { "teacher" }
					for _ = 1, types.TripSize do
						table.insert(group, "pupil")
					end
					for _, kind in group do
						if not q.running then
							break
						end
						local npc = takeNpc(kind == "pupil")
						npc.kind = kind
						npc.uniform = jumper
						npc.speed = if kind == "pupil" then 1.1 else 1
						task.spawn(runCustomer, q, npc)
						task.wait(0.9)
					end
					task.wait(intervalOf() * #group)
					continue
				end
				local npc = takeNpc()
				npc.vip = q.pendingVip
				q.pendingVip = nil
				if npc.vip == nil then
					local roll = r:NextNumber()
					if roll < types.Surfer then
						npc.kind = "surfer"
					elseif roll < types.Surfer + types.Pensioner then
						npc.kind = "pensioner"
						npc.speed = 0.65
					end
				end
				task.spawn(runCustomer, q, npc)
			end
			task.wait(intervalOf())
		end
	end)
	return q
end

storage.Parent = ServerStorage

return Customers
