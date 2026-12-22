--!strict
-- The rival chippy van. Every so often Greasy Gary's van drives along the
-- cycle lane and parks in front of someone's chippy. While it's there it
-- pinches customers (yours come more slowly) and sells its own chips.
--
-- It's a race: every customer you serve scores 1, a perfect basket 2 and a
-- VIP 3, while Gary scores one sale every so often. Get far enough ahead and
-- Gary gives up and drives off early (a cash prize and a boost to your star
-- rating); if time runs out, whoever sold more wins.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)
local Rigs = require(script.Parent.Rigs)

local Rival = {}

export type Hooks = {
	-- players who could get a visit (settled in, not new)
	candidates: () -> { Player },
	-- where their chippy is (the plot's CFrame: front faces +Z)
	plotCFrame: (player: Player) -> CFrame?,
	-- their customer interval right now, in seconds
	interval: (player: Player) -> number,
	-- the visit is over: `won` if the player out-sold Gary
	finished: (player: Player, won: boolean, yours: number, gary: number) -> (),
	notify: (player: Player, kind: string, text: string) -> (),
}

type Visit = {
	player: Player,
	van: Model,
	yours: number,
	gary: number, -- whole sales
	garySales: number, -- running total, with the part-made sale
	endsAt: number,
	startedAt: number,
	label: TextLabel,
	leaving: boolean,
	led: boolean,
}

local visits: { [Player]: Visit } = {}
local hooks: Hooks? = nil

local MAROON = Color3.fromRGB(120, 30, 45)
local MUSTARD = Color3.fromRGB(235, 180, 40)
local CREAM = Color3.fromRGB(245, 236, 210)
local BLACK = Color3.fromRGB(25, 25, 28)
local CHROME = Color3.fromRGB(200, 205, 210)

-- Gary's van, in its own space: ground at y = 0, the hatch on the +Z side,
-- the cab at -X.
local function buildVan(at: CFrame): (Model, { BasePart }, TextLabel)
	local model = Instance.new("Model")
	model.Name = "RivalVan"
	local parts: { BasePart } = {}
	local function part(props: { [string]: any }, local_: CFrame): BasePart
		props.CFrame = at * local_
		local p = Build.part(model, props :: any)
		table.insert(parts, p)
		return p
	end
	-- body and cab
	local body = part({ Name = "VanBody", Size = Vector3.new(7, 4.9, 3.8), Color = MAROON, Material = Enum.Material.SmoothPlastic }, CFrame.new(0.6, 3.45, 0))
	Build.texture(body, "metal", 6, 6)
	part({ Name = "VanStripe", Size = Vector3.new(7.02, 0.5, 3.82), Color = MUSTARD, Material = Enum.Material.SmoothPlastic }, CFrame.new(0.6, 1.6, 0))
	part({ Name = "VanRoof", Size = Vector3.new(7.2, 0.3, 4), Color = CREAM, Material = Enum.Material.SmoothPlastic }, CFrame.new(0.6, 6.05, 0))
	part({ Name = "VanCab", Size = Vector3.new(2.6, 3, 3.7), Color = MAROON, Material = Enum.Material.SmoothPlastic }, CFrame.new(-4, 2.5, 0))
	part({ Name = "VanBonnet", Size = Vector3.new(1, 1.4, 3.7), Color = MAROON, Material = Enum.Material.SmoothPlastic }, CFrame.new(-5.75, 1.7, 0))
	part({ Name = "Windscreen", Size = Vector3.new(0.1, 1.3, 3.3), Color = Color3.fromRGB(150, 190, 210), Material = Enum.Material.Glass, Transparency = 0.35 }, CFrame.new(-5.2, 3.4, 0) * CFrame.Angles(0, 0, math.rad(-18)))
	for _, side in { -1, 1 } do
		part({ Name = "CabWindow", Size = Vector3.new(1.6, 1.2, 0.08), Color = Color3.fromRGB(150, 190, 210), Material = Enum.Material.Glass, Transparency = 0.35 }, CFrame.new(-4, 3.3, side * 1.86))
		part({ Name = "Headlight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 0.5, 0.5), Color = Color3.fromRGB(255, 250, 220), Material = Enum.Material.Neon }, CFrame.new(-6.27, 1.9, side * 1.3))
	end
	part({ Name = "Grille", Size = Vector3.new(0.08, 0.6, 1.6), Color = CHROME, Material = Enum.Material.Metal }, CFrame.new(-6.27, 1.6, 0))
	part({ Name = "Bumper", Size = Vector3.new(0.3, 0.35, 3.9), Color = CHROME, Material = Enum.Material.Metal }, CFrame.new(-6.35, 0.95, 0))
	part({ Name = "Bumper", Size = Vector3.new(0.3, 0.35, 3.9), Color = CHROME, Material = Enum.Material.Metal }, CFrame.new(4.2, 0.95, 0))
	-- wheels
	for _, x in { -4.6, 2.8 } do
		for _, side in { -1, 1 } do
			part({ Name = "VanWheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 1.7, 1.7), Color = BLACK, Material = Enum.Material.Rubber }, CFrame.new(x, 0.85, side * 1.75) * CFrame.Angles(0, math.pi / 2, 0))
			part({ Name = "Hubcap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.62, 0.8, 0.8), Color = CHROME, Material = Enum.Material.Metal }, CFrame.new(x, 0.85, side * 1.75) * CFrame.Angles(0, math.pi / 2, 0))
		end
	end
	-- the serving hatch on the promenade side, its awning and counter
	part({ Name = "Hatch", Size = Vector3.new(4, 2.2, 0.1), Color = Color3.fromRGB(30, 25, 25), Material = Enum.Material.SmoothPlastic }, CFrame.new(1.2, 3.9, 1.91))
	part({ Name = "HatchCounter", Size = Vector3.new(4.2, 0.18, 0.8), Color = CHROME, Material = Enum.Material.Metal }, CFrame.new(1.2, 2.65, 2.3))
	for i = 0, 5 do
		part({
			Name = "VanAwning",
			Size = Vector3.new(4.4 / 6, 0.08, 1.3),
			Color = if i % 2 == 0 then MUSTARD else CREAM,
			Material = Enum.Material.Fabric,
		}, CFrame.new(1.2 - 2.2 + 4.4 / 12 + i * 4.4 / 6, 5.3, 2.45) * CFrame.Angles(math.rad(-22), 0, 0))
	end
	-- a chimney with greasy smoke
	local chimney = part({ Name = "Chimney", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 0.35, 0.35), Color = CHROME, Material = Enum.Material.Metal }, CFrame.new(3, 6.7, -1) * CFrame.Angles(0, 0, math.pi / 2))
	local smoke = Instance.new("ParticleEmitter")
	smoke.Rate = 4
	smoke.Lifetime = NumberRange.new(2, 3)
	smoke.Speed = NumberRange.new(2, 3)
	smoke.Size = NumberSequence.new(0.4, 1.8)
	smoke.Transparency = NumberSequence.new(0.5, 1)
	smoke.Color = ColorSequence.new(Color3.fromRGB(150, 145, 140))
	smoke.EmissionDirection = Enum.NormalId.Right
	smoke.Parent = chimney
	-- the name board on the roof and a menu on the side
	local sign = part({ Name = "RivalSign", Size = Vector3.new(6, 1.2, 0.2), Color = MUSTARD, Material = Enum.Material.SmoothPlastic }, CFrame.new(0.6, 6.85, 0.6) * CFrame.Angles(0, math.pi, 0))
	local signText = Build.label(sign, Enum.NormalId.Front, "GREASY GARY'S", MAROON)
	signText.Font = Enum.Font.GothamBlack
	local menu = part({ Name = "RivalMenu", Size = Vector3.new(1.4, 1.6, 0.08), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Slate }, CFrame.new(-1.75, 3.5, 1.92) * CFrame.Angles(0, math.pi, 0))
	local menuText = Build.label(menu, Enum.NormalId.Front, "CHIPS\nSORT OF\n£££", CREAM)
	menuText.Font = Enum.Font.PermanentMarker
	for _, p in parts do
		p.Anchored = true
		p.CanCollide = false
	end
	-- the score, above the van
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "RivalScore"
	billboard.Size = UDim2.fromScale(12, 2.6)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	billboard.MaxDistance = 220
	billboard.LightInfluence = 0
	billboard.Parent = sign
	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = Color3.fromRGB(25, 20, 30)
	label.BackgroundTransparency = 0.25
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.RichText = true
	label.Text = ""
	label.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.PaddingTop = UDim.new(0.08, 0)
	pad.PaddingBottom = UDim.new(0.08, 0)
	pad.Parent = label
	model.PrimaryPart = body
	return model, parts, label
end

-- Gary at the hatch and a couple of his customers (if rigs are ready).
local function people(van: Model, at: CFrame)
	local function place(look: Rigs.Look, cf: CFrame, name: string)
		local rig = Rigs.rig(look)
		if not rig then
			return
		end
		rig.Name = name
		rig:PivotTo(cf * CFrame.new(0, Rigs.rootHeight(rig), 0))
		for _, p in rig:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanCollide = false
			end
		end
		rig.Parent = van
	end
	-- Gary, behind the counter (stood on a crate inside), facing the promenade
	place({ skin = Color3.fromRGB(240, 200, 170), shirt = Color3.fromRGB(240, 240, 235), trousers = Color3.fromRGB(40, 40, 50), build = 3 }, at * CFrame.new(1.2, 0.55, 0.9), "Gary")
	place({ skin = Color3.fromRGB(200, 150, 110), shirt = Color3.fromRGB(60, 130, 200), trousers = Color3.fromRGB(50, 55, 70) }, at * CFrame.new(-0.3, 0, 3.2) * CFrame.Angles(0, math.rad(10), 0), "GaryCustomer")
	place({ skin = Color3.fromRGB(250, 215, 190), shirt = Color3.fromRGB(230, 120, 160), trousers = Color3.fromRGB(70, 60, 50) }, at * CFrame.new(2.7, 0, 3.4) * CFrame.Angles(0, math.rad(-15), 0), "GaryCustomer")
end

local function clock(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function refresh(v: Visit)
	local ahead = v.yours >= v.gary
	local you = if ahead then "#7CFF8A" else "#FFFFFF"
	local gary = if ahead then "#FFFFFF" else "#FF8A7C"
	v.label.Text = string.format(
		'<font color="%s">YOU %d</font>  –  <font color="%s">%d GARY</font>\n<font size="18">%s  ·  get %d ahead to see him off</font>',
		you,
		v.yours,
		gary,
		v.gary,
		clock(v.endsAt - os.clock()),
		Config.Rival.WinLead
	)
end

-- Where the van parks for this plot: on the cycle lane in front of the
-- right-hand lawn, facing along the promenade.
function Rival.parkingSpot(plotCF: CFrame): CFrame
	local p = plotCF.Position
	return CFrame.new(p.X + Config.Rival.ParkX, 0, Config.Rival.ParkZ)
end

local function driveAway(v: Visit)
	if v.leaving then
		return
	end
	v.leaving = true
	visits[v.player] = nil
	local van = v.van
	local from = van:GetPivot()
	local goal = from * CFrame.new(-90, 0, 0)
	local t = 0
	task.spawn(function()
		while t < 1 and van.Parent do
			t += task.wait() / 5
			local e = t * t
			van:PivotTo(from:Lerp(goal, math.min(1, e)))
		end
		van:Destroy()
	end)
end

local function finish(v: Visit, won: boolean)
	if v.leaving then
		return
	end
	local h = hooks
	driveAway(v)
	if h then
		h.finished(v.player, won, v.yours, v.gary)
	end
end

-- Send Gary to this player's chippy now. Returns false if he can't go.
function Rival.visit(player: Player): boolean
	local h = hooks
	if not h or visits[player] then
		return false
	end
	local plotCF = h.plotCFrame(player)
	if not plotCF then
		return false
	end
	local spot = Rival.parkingSpot(plotCF)
	local start = spot * CFrame.new(90, 0, 0)
	local van, _, label = buildVan(start)
	local pivot = Instance.new("Part")
	pivot.Name = "RivalPivot"
	pivot.Anchored = true
	pivot.CanCollide = false
	pivot.Transparency = 1
	pivot.Size = Vector3.new(0.2, 0.2, 0.2)
	pivot.CFrame = start
	pivot.Parent = van
	van.PrimaryPart = pivot
	van.Parent = workspace
	CollectionService:AddTag(van, "RivalVan")
	local v: Visit = {
		player = player,
		van = van,
		yours = 0,
		gary = 0,
		garySales = 0,
		endsAt = os.clock() + Config.Rival.Seconds + 6,
		startedAt = os.clock(),
		label = label,
		leaving = false,
		led = false,
	}
	visits[player] = v
	h.notify(player, "warn", "🚐 Greasy Gary's van has parked outside and is pinching your customers! Out-serve him: perfect chips count double.")
	-- drive in and slow to a stop
	task.spawn(function()
		local t = 0
		while t < 1 and van.Parent do
			t += task.wait() / 5
			local e = 1 - (1 - math.min(1, t)) ^ 2
			van:PivotTo(start:Lerp(spot, e))
		end
		if van.Parent then
			van:PivotTo(spot)
			people(van, spot)
			for _, p in van:GetChildren() do
				if p:IsA("BasePart") and p.Name ~= "RivalPivot" then
					p.CanCollide = true
				end
			end
		end
	end)
	refresh(v)
	return true
end

-- Points for the player (a customer served, perfect chips, a VIP).
function Rival.score(player: Player, points: number)
	local v = visits[player]
	if not v or v.leaving then
		return
	end
	v.yours += points
	if not v.led and v.yours > v.gary then
		v.led = true
		if hooks then
			(hooks :: Hooks).notify(player, "cash", "You're ahead of Gary! Keep serving!")
		end
	end
	refresh(v)
	if v.yours - v.gary >= Config.Rival.WinLead then
		finish(v, true)
	end
end

-- How much slower this player's customers come while Gary is here.
function Rival.slowdown(player: Player): number
	local v = visits[player]
	return if v and not v.leaving then Config.Rival.Slowdown else 1
end

function Rival.isVisiting(player: Player): boolean
	return visits[player] ~= nil
end

function Rival.start(h: Hooks)
	hooks = h
	local rng = Random.new()
	local nextAt = os.clock() + rng:NextNumber(Config.Rival.FirstMin, Config.Rival.FirstMax)
	local last = os.clock()
	task.spawn(function()
		while true do
			task.wait(0.5)
			local now = os.clock()
			local dt = now - last
			last = now
			-- Gary sells a little slower than your customers come
			for player, v in visits do
				if not player.Parent then
					v.van:Destroy()
					visits[player] = nil
					continue
				end
				if now - v.startedAt > 6 then
					v.garySales += dt / (h.interval(player) * Config.Rival.GaryPace)
					v.gary = math.floor(v.garySales)
				end
				if now >= v.endsAt then
					finish(v, v.yours > v.gary)
				else
					refresh(v)
				end
			end
			if Config.Rival.Enabled and now >= nextAt then
				nextAt = now + rng:NextNumber(Config.Rival.MinGap, Config.Rival.MaxGap)
				local pool = {}
				for _, p in h.candidates() do
					if not visits[p] then
						table.insert(pool, p)
					end
				end
				if #pool > 0 then
					Rival.visit(pool[rng:NextInteger(1, #pool)])
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		local v = visits[player]
		if v then
			v.van:Destroy()
			visits[player] = nil
		end
	end)
end

return Rival
