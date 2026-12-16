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

local function finishNpc(model: Model, root: BasePart, tag: TextLabel, rootHeight: number, rig: boolean): Npc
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
local function makeRigNpc(): Npc?
	local r = Random.new()
	local scales = { 0.8, 1, 1, 1.08 }
	local model = Rigs.rig({
		skin = SKINS[1],
		shirt = SHIRTS[1],
		trousers = TROUSERS[1],
		scale = scales[r:NextInteger(1, #scales)],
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
	end
	-- all round, and sitting on top of the head so nothing cuts across the face
	-- flat cap, tipped forward a touch
	piece("Hat", Vector3.new(hs.Y * 0.2, hs.X * 1.12, hs.Z * 1.12), HATS[1], "Head", CFrame.new(0, hs.Y * 0.5, hs.Z * 0.02) * CFrame.Angles(math.rad(-8), 0, 0), true, nil, "cylinder")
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
	piece("ConeChips", Vector3.new(0.45, 0.35, 0.45), Color3.fromRGB(255, 215, 90), "RightHand", CFrame.new(0, 0.65, -0.45), true)
	local tag = Build.billboard(head, "", 2.5, 4, 1.5)
	tag.TextColor3 = Color3.fromRGB(120, 255, 120);
	(tag.Parent :: BillboardGui).Enabled = false
	return finishNpc(model, root, tag, Rigs.rootHeight(model), true)
end

local function makeNpc(): Npc
	return makeRigNpc() or makeBlockNpc()
end

local function takeNpc(): Npc
	for _, npc in pool do
		if not npc.busy then
			npc.busy = true
			return npc
		end
	end
	local npc = makeNpc()
	npc.busy = true
	table.insert(pool, npc)
	return npc
end

local function dress(npc: Npc)
	local r = Random.new()
	local shirt = SHIRTS[r:NextInteger(1, #SHIRTS)]
	local skin = SKINS[r:NextInteger(1, #SKINS)]
	if npc.rig then
		Rigs.dress(npc.model, { skin = skin, shirt = shirt, trousers = TROUSERS[r:NextInteger(1, #TROUSERS)] })
	else
		npc.root.Color = shirt;
		(npc.model:FindFirstChild("Head") :: BasePart).Color = skin
	end
	local hat = npc.model:FindFirstChild("Hat") :: BasePart
	local showHat = r:NextNumber() < 0.5
	hat.Transparency = if showHat then 0 else 1
	hat.Color = HATS[r:NextInteger(1, #HATS)]
	local hair = npc.model:FindFirstChild("Hair") :: BasePart
	hair.Transparency = if showHat then 1 else 0
	hair.Color = HAIRS[r:NextInteger(1, #HAIRS)]
	for _, child in npc.model:GetChildren() do
		if child.Name == "Arm" and child:IsA("BasePart") then
			child.Color = shirt
		end
	end
	Customers.showChips(npc, false)
	local isVip = npc.vip ~= nil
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
		TweenInfo.new(dist / Config.Customers.WalkSpeed, Enum.EasingStyle.Linear),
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
	task.spawn(function()
		while q.running do
			if #q.line < Config.Customers.MaxPerPlot then
				local npc = takeNpc()
				npc.vip = q.pendingVip
				q.pendingVip = nil
				task.spawn(runCustomer, q, npc)
			end
			task.wait(intervalOf())
		end
	end)
	return q
end

storage.Parent = ServerStorage

return Customers
