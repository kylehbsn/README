--!strict
-- Seagull raids. After a warning, a few gulls fly in from the sea and circle
-- the till. Anyone nearby can shoo them (tap, click or controller button).
-- A gull nobody shoos dives in and nicks a small capped amount from the
-- uncollected till, never banked cash. The server decides every result.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Build = require(script.Parent.Build)
local Remotes = require(script.Parent.Remotes)
local RateLimit = require(script.Parent.RateLimit)

export type PlotLike = {
	at: (self: any, x: number, y: number, z: number) -> CFrame,
}

export type Hooks = {
	steal: (owner: Player, factor: number) -> number, -- takes from the till, returns amount
	shooed: (shooer: Player, owner: Player, factor: number) -> (),
	isProtected: (owner: Player) -> boolean, -- Seagull Bodyguard pass
}

type Gull = {
	id: number,
	model: Model,
	root: BasePart,
	tag: TextLabel,
	chip: BasePart,
	owner: Player?,
	state: string, -- "idle" | "incoming" | "circling" | "leaving"
	boss: boolean,
	hits: number, -- taps still needed to shoo it (boss only)
}

local Gulls = {}

local pool: { Gull } = {}
local active: { [number]: Gull } = {}
local activeCount = 0
local nextId = 0
local hooks: Hooks? = nil

local folder = Instance.new("Folder")
folder.Name = "Gulls"
folder.Parent = workspace
local storage = Instance.new("Folder")
storage.Name = "GullPool"
storage.Parent = ServerStorage

local WHITE = Color3.fromRGB(250, 250, 250)
local GREY = Color3.fromRGB(170, 175, 185)
local ORANGE = Color3.fromRGB(255, 160, 40)

local function makeGull(): Gull
	local model = Instance.new("Model")
	model.Name = "Seagull"
	local function bit(props: Build.PartProps): BasePart
		props.CanCollide = false
		props.CanQuery = false
		props.CanTouch = false
		props.CastShadow = false
		return Build.part(model, props)
	end
	local root = bit({ Name = "Body", shape = "Ball", Size = Vector3.new(1.6, 1.4, 3), CFrame = CFrame.new(), Color = WHITE })
	local parts = {
		bit({ Name = "Head", shape = "Ball", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(0, 0.6, -1.5), Color = WHITE }),
		bit({ Name = "Beak", Size = Vector3.new(0.35, 0.3, 0.9), CFrame = CFrame.new(0, 0.5, -2.4), Color = ORANGE }),
		bit({
			Name = "WingL",
			shape = "Wedge",
			Size = Vector3.new(0.2, 0.8, 2.4),
			CFrame = CFrame.new(-2, 0.3, 0) * CFrame.Angles(0, 0, math.rad(-80)),
			Color = GREY,
		}),
		bit({
			Name = "WingR",
			shape = "Wedge",
			Size = Vector3.new(0.2, 0.8, 2.4),
			CFrame = CFrame.new(2, 0.3, 0) * CFrame.Angles(0, 0, math.rad(80)),
			Color = GREY,
		}),
		bit({ Name = "EyeL", shape = "Ball", Size = Vector3.new(0.25, 0.25, 0.25), CFrame = CFrame.new(-0.45, 0.85, -1.9), Color = Color3.new(0, 0, 0) }),
		bit({ Name = "EyeR", shape = "Ball", Size = Vector3.new(0.25, 0.25, 0.25), CFrame = CFrame.new(0.45, 0.85, -1.9), Color = Color3.new(0, 0, 0) }),
		bit({ Name = "Chip", Size = Vector3.new(0.25, 0.25, 1.4), CFrame = CFrame.new(0, 0.4, -3), Color = Color3.fromRGB(255, 215, 90) }),
	}
	-- a big invisible box so the gull is easy to tap on a small screen
	local hitbox = Build.part(model, {
		Name = "Hitbox",
		Size = Vector3.new(7, 4, 6),
		CFrame = CFrame.new(),
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = true,
	})
	table.insert(parts, hitbox)
	Build.weldTo(root, parts)
	model.PrimaryPart = root
	local tag = Build.billboard(root, "", 3, 6, 1.6)
	model.Parent = storage
	return {
		id = 0,
		model = model,
		root = root,
		tag = tag,
		chip = parts[7],
		owner = nil,
		state = "idle",
		boss = false,
		hits = 1,
	}
end

local function take(): Gull
	for _, g in pool do
		if g.state == "idle" then
			return g
		end
	end
	local g = makeGull()
	table.insert(pool, g)
	return g
end

local function release(g: Gull)
	if active[g.id] then
		active[g.id] = nil
		activeCount -= 1
	end
	g.state = "idle"
	g.owner = nil
	if g.boss then
		g.boss = false
		g.model:ScaleTo(1)
		g.model:SetAttribute("Boss", nil)
	end
	g.model.Parent = storage
end

local function flyTo(g: Gull, target: Vector3, seconds: number)
	local from = g.root.Position
	local dir = target - from
	if dir.Magnitude < 0.05 then
		return
	end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	-- straight up or down: keep facing the same way (avoids a broken rotation)
	local look = if flat.Magnitude < 0.05
		then CFrame.new(target) * g.root.CFrame.Rotation
		else CFrame.lookAt(target, target + flat.Unit)
	local tween = TweenService:Create(g.root, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { CFrame = look })
	tween:Play()
	tween.Completed:Wait()
end

local function say(g: Gull, text: string, colour: Color3)
	g.tag.Text = text
	g.tag.TextColor3 = colour;
	(g.tag.Parent :: BillboardGui).Enabled = true
end

local function runGull(g: Gull, plot: PlotLike, index: number, count: number, guarded: boolean)
	local r = Random.new()
	local start = plot:at(r:NextNumber(-25, 25), 30, 75).Position
	local centre = plot:at(15, 9, 9).Position
	g.root.CFrame = CFrame.new(start)
	g.chip.Transparency = 1;
	(g.tag.Parent :: BillboardGui).Enabled = false
	g.model.Parent = folder
	g.state = "incoming"
	local angle = (index / count) * math.pi * 2
	local radius = if g.boss then 9 else 5
	local function circlePoint(a: number): Vector3
		return centre + Vector3.new(math.cos(a) * radius, math.sin(a * 2) * 0.8 + (if g.boss then 3 else 0), math.sin(a) * radius)
	end
	flyTo(g, circlePoint(angle), 2.5)
	if g.state == "incoming" then
		g.state = "circling"
	end
	local wait = if guarded then Config.PassEffects.BodyguardShooSeconds else Config.Gulls.CircleSeconds
	if g.boss then
		wait *= 2 -- a boss hangs about longer: there's time to rally help
		say(g, "BOSS GULL  " .. g.hits .. " shoos left", Color3.fromRGB(255, 200, 80))
	end
	local deadline = os.clock() + wait
	while g.state == "circling" and os.clock() < deadline do
		angle += 0.9
		flyTo(g, circlePoint(angle), 0.6)
	end
	local away = plot:at(r:NextNumber(-30, 30), 40, 90).Position
	if g.state == "circling" and guarded then
		-- Big Ron sees it off: no theft (and no bonus)
		g.state = "leaving"
		say(g, "Big Ron: NOT TODAY!", Color3.fromRGB(255, 120, 120))
		flyTo(g, away, 1.6)
	elseif g.state == "circling" then
		-- nobody shooed it: dive for the till
		g.state = "leaving"
		flyTo(g, plot:at(15, 5.5, 8).Position, 0.6)
		Remotes.Fx:FireAllClients("dust", plot:at(15, 4.5, 8).Position)
		local owner = g.owner
		local took = 0
		if owner and owner.Parent and hooks then
			took = hooks.steal(owner, if g.boss then Config.Events.BossGull.StealFactor else 1)
		end
		if took > 0 then
			g.chip.Transparency = 0
			say(g, "-" .. Economy.formatCash(took) .. " Cheeky!", Color3.fromRGB(255, 90, 80))
		else
			say(g, "Nothing to nick!", Color3.fromRGB(200, 200, 200))
		end
		flyTo(g, away, 3)
	else
		-- shooed: off it goes, fast
		say(g, "SQUAWK!", Color3.fromRGB(255, 230, 90))
		flyTo(g, away, 1.6)
	end
	release(g)
end

-- Start a raid on this player's plot (after a warning). A boss raid is one
-- huge gull that takes several shoos (and isn't stopped by Big Ron).
function Gulls.raid(owner: Player, plot: PlotLike, stage: string, boss: boolean?)
	local h = hooks
	if not h then
		return
	end
	local guarded = h.isProtected(owner) and not boss
	local count = if boss then 1 else Config.Gulls.CountByStage[stage] or 2
	count = math.min(count, Config.Gulls.MaxActive - activeCount)
	if count <= 0 then
		return
	end
	local plotPos = plot:at(0, 0, 0).Position
	Remotes.GullWarning:FireAllClients(owner.UserId, owner.DisplayName, plotPos)
	task.delay(Config.Gulls.WarningSeconds, function()
		if not owner.Parent then
			return
		end
		-- other raids may have started during the warning: respect the cap
		count = math.min(count, Config.Gulls.MaxActive - activeCount)
		for i = 1, count do
			local g = take()
			nextId += 1
			g.id = nextId
			g.owner = owner
			g.model:SetAttribute("GullId", g.id)
			g.model:SetAttribute("OwnerUserId", owner.UserId)
			if boss then
				g.boss = true
				g.hits = Config.Events.BossGull.Hits
				g.model:ScaleTo(2.5)
				g.model:SetAttribute("Boss", true)
			else
				g.hits = 1
			end
			active[g.id] = g
			activeCount += 1
			task.spawn(runGull, g, plot, i, count, guarded)
		end
	end)
end

-- Send away any gulls on this player's plot (they left).
function Gulls.clear(owner: Player)
	for _, g in active do
		if g.owner == owner and g.state ~= "leaving" then
			g.state = "leaving"
		end
	end
end

function Gulls.start(h: Hooks)
	hooks = h
	local allowed = RateLimit.new(Config.Gulls.ShoosPerSecond, 1)
	Remotes.Shoo.OnServerEvent:Connect(function(player: Player, id: unknown)
		if type(id) ~= "number" or not allowed(player) then
			return
		end
		local g = active[id]
		if not g or (g.state ~= "incoming" and g.state ~= "circling") then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or (root.Position - g.root.Position).Magnitude > Config.Gulls.ShooRange then
			return
		end
		local owner = g.owner
		Remotes.Fx:FireAllClients("feathers", g.root.Position)
		g.hits -= 1
		if g.hits > 0 then
			say(g, "BOSS GULL  " .. g.hits .. " shoos left", Color3.fromRGB(255, 200, 80))
			return
		end
		g.state = "leaving"
		if owner and owner.Parent and hooks then
			hooks.shooed(player, owner, if g.boss then Config.Events.BossGull.BonusFactor else 1)
		end
	end)
	Players.PlayerRemoving:Connect(Gulls.clear)
end

return Gulls
