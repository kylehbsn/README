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
	Build.weldTo(root, { legs, head, hat })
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

-- Start customers for a plot. `stageOf` says how busy it should be.
function Customers.start(points: PlotPoints, onPay: () -> number, stageOf: () -> string): Queue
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
			local interval = Config.Customers.SpawnInterval[stageOf()] or Config.Customers.SpawnInterval.Van
			task.wait(interval)
		end
	end)
	return q
end

storage.Parent = ServerStorage

return Customers
