--!strict
-- Blocky NPC customers. They are only for show: the money they "pay" is the
-- food the kitchen has cooked since the last customer (see Economy.cook).
-- Customers are pooled and capped per plot so cheap phones stay smooth.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)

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
}

-- One shared pool for the whole server.
local pool: { Npc } = {}
local storage = Instance.new("Folder")
storage.Name = "CustomerPool"

local function makeNpc(): Npc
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
	table.insert(parts, bit("Hair", { Size = Vector3.new(1.9, 0.6, 1.9), CFrame = CFrame.new(0, 5.75, 0.1) }))
	-- a cone of chips, only shown once they've been served
	table.insert(parts, bit("Cone", { shape = "Wedge", Size = Vector3.new(0.6, 0.9, 0.6), CFrame = CFrame.new(1.55, 2.3, -0.7) * CFrame.Angles(math.pi, 0, 0), Color = Color3.fromRGB(240, 80, 70), Transparency = 1 }))
	table.insert(parts, bit("ConeChips", { Size = Vector3.new(0.5, 0.4, 0.5), CFrame = CFrame.new(1.55, 2.95, -0.7), Color = Color3.fromRGB(255, 215, 90), Transparency = 1 }))
	Build.weldTo(root, parts)
	model.PrimaryPart = root
	local tag = Build.billboard(head, "", 2.5, 4, 1.5)
	tag.TextColor3 = Color3.fromRGB(120, 255, 120);
	(tag.Parent :: BillboardGui).Enabled = false
	model.Parent = storage
	return { model = model, root = root, tag = tag, busy = false }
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
	npc.root.Color = SHIRTS[r:NextInteger(1, #SHIRTS)];
	(npc.model:FindFirstChild("Head") :: BasePart).Color = SKINS[r:NextInteger(1, #SKINS)]
	local hat = npc.model:FindFirstChild("Hat") :: BasePart
	local showHat = r:NextNumber() < 0.5
	hat.Transparency = if showHat then 0 else 1
	hat.Color = HATS[r:NextInteger(1, #HATS)]
	local hair = npc.model:FindFirstChild("Hair") :: BasePart
	hair.Transparency = if showHat then 1 else 0
	hair.Color = HAIRS[r:NextInteger(1, #HAIRS)]
	for _, child in npc.model:GetChildren() do
		if child.Name == "Arm" and child:IsA("BasePart") then
			child.Color = npc.root.Color
		end
	end
	Customers.showChips(npc, false)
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
	npc.model.Parent = storage
	npc.busy = false
end

-- Walk in a straight line, facing where we go. Yields until there.
local function walkTo(npc: Npc, ground: Vector3)
	local target = ground + Vector3.new(0, ROOT_HEIGHT, 0)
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
	stop: (self: Queue) -> (),
}

local function indexOf(list: { Npc }, npc: Npc): number?
	return table.find(list, npc)
end

local function runCustomer(q: Queue, npc: Npc)
	dress(npc)
	npc.root.CFrame = CFrame.new(q.points.spawn + Vector3.new(0, ROOT_HEIGHT, 0))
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
			task.wait(Config.Customers.ServeSeconds)
			if not q.running then
				break
			end
			local paid = q.onPay()
			Customers.showChips(npc, true)
			if paid > 0 then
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
		stop = function(self: Queue)
			self.running = false
		end,
	}
	task.spawn(function()
		while q.running do
			if #q.line < Config.Customers.MaxPerPlot then
				task.spawn(runCustomer, q, takeNpc())
			end
			task.wait(intervalOf())
		end
	end)
	return q
end

storage.Parent = ServerStorage

return Customers
