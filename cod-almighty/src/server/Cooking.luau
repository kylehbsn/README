--!strict
-- Hands-on cooking. Every fryer (and the range) in your kitchen has a
-- prompt: "Drop basket", then "Lift basket" when the chips turn golden.
-- Golden = a perfect basket and a cash bonus; too early = soggy (a little);
-- too late = burnt (nothing). One basket at a time per player. Only the
-- plot's owner can cook (the client also hides other people's prompts).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)

export type Hooks = {
	canCook: (player: Player, fryer: BasePart) -> boolean,
	cooked: (player: Player, quality: string, where: Vector3) -> (),
}

local Cooking = {}

Cooking.TAG = "Fryer"

local PALE = Color3.fromRGB(250, 238, 190)
local GOLDEN = Color3.fromRGB(255, 190, 50)
local BURNT = Color3.fromRGB(90, 55, 30)

type Fryer = {
	body: BasePart,
	basket: BasePart,
	chips: BasePart,
	prompt: ProximityPrompt,
	up: CFrame,
	down: CFrame,
	cook: Player?, -- who dropped the basket
	droppedAt: number?,
	cooldownUntil: number,
	token: number,
}

local hooks: Hooks? = nil
local fryers: { [BasePart]: Fryer } = {}
local busy: { [Player]: Fryer } = {} -- the basket each player has in the oil

local function move(f: Fryer, to: CFrame)
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad)
	TweenService:Create(f.basket, info, { CFrame = to }):Play()
	TweenService:Create(f.chips, info, { CFrame = to * CFrame.new(0, 0.05, 0) }):Play()
end

local function reset(f: Fryer)
	f.cook = nil
	f.droppedAt = nil
	f.token += 1
	f.prompt.ActionText = "Drop basket"
	f.prompt.ObjectText = "Fryer"
	move(f, f.up)
end

local function lift(f: Fryer, player: Player)
	local started = f.droppedAt
	if not started then
		return
	end
	local quality = Economy.cookQuality(os.clock() - started)
	if busy[player] == f then
		busy[player] = nil
	end
	f.cooldownUntil = os.clock() + Config.Cooking.CooldownSeconds
	reset(f)
	local token = f.token
	task.delay(1.2, function()
		if f.token == token then
			f.chips.Color = PALE
		end
	end)
	if hooks then
		hooks.cooked(player, quality, f.body.Position)
	end
end

local function drop(f: Fryer, player: Player)
	if os.clock() < f.cooldownUntil then
		return
	end
	if busy[player] and busy[player] ~= f then
		Cooking.say(player, "One basket at a time! Lift your other one first.")
		return
	end
	busy[player] = f
	f.cook = player
	f.droppedAt = os.clock()
	f.token += 1
	local token = f.token
	f.chips.Color = PALE
	f.prompt.ActionText = "Lift basket"
	f.prompt.ObjectText = "Frying..."
	move(f, f.down)
	local c = Config.Cooking
	task.delay(c.GoldenAfter, function()
		if f.token == token then
			f.chips.Color = GOLDEN
			f.prompt.ObjectText = "GOLDEN! Lift now!"
		end
	end)
	task.delay(c.BurntAfter, function()
		if f.token == token then
			f.chips.Color = BURNT
			f.prompt.ObjectText = "Burnt!"
		end
	end)
	task.delay(c.BurntAfter + 6, function()
		-- forgotten: lift it out for them (burnt, no pay)
		if f.token == token and f.cook then
			lift(f, f.cook)
		end
	end)
end

Cooking.say = function(_player: Player, _text: string) end

local function setup(body: BasePart)
	if fryers[body] or not body:IsDescendantOf(workspace) then
		return
	end
	local size = body.Size
	local top = body.CFrame * CFrame.new(0, size.Y / 2, 0)
	local w, d = math.min(2.4, size.X - 1), math.min(1.8, size.Z - 1)
	local basket = Instance.new("Part")
	basket.Name = "Basket"
	basket.Size = Vector3.new(w, 0.7, d)
	basket.Color = Color3.fromRGB(200, 205, 212)
	basket.Material = Enum.Material.Metal
	basket.Transparency = 0.45
	basket.Anchored = true
	basket.CanCollide = false
	basket.CanQuery = false
	basket.CanTouch = false
	basket.CastShadow = false
	local chips = basket:Clone()
	chips.Name = "BasketChips"
	chips.Size = Vector3.new(w - 0.3, 0.45, d - 0.3)
	chips.Color = PALE
	chips.Material = Enum.Material.SmoothPlastic
	chips.Transparency = 0
	local up = top * CFrame.new(0, 1.1, 0)
	local down = top * CFrame.new(0, 0.15, 0)
	basket.CFrame = up
	chips.CFrame = up * CFrame.new(0, 0.05, 0)
	basket.Parent = body
	chips.Parent = body
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CookPrompt"
	prompt.ActionText = "Drop basket"
	prompt.ObjectText = "Fryer"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.Cooking.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt:SetAttribute("PromptKind", "cook")
	prompt.Parent = body
	local f: Fryer = {
		body = body,
		basket = basket,
		chips = chips,
		prompt = prompt,
		up = up,
		down = down,
		cook = nil,
		droppedAt = nil,
		cooldownUntil = 0,
		token = 0,
	}
	fryers[body] = f
	prompt.Triggered:Connect(function(player: Player)
		local h = hooks
		if not h or not h.canCook(player, body) then
			return
		end
		if f.droppedAt then
			if f.cook == player then
				lift(f, player)
			end
		else
			drop(f, player)
		end
	end)
	body.AncestryChanged:Connect(function()
		if not body:IsDescendantOf(workspace) then
			fryers[body] = nil
			f.token += 1
			if f.cook and busy[f.cook] == f then
				busy[f.cook] = nil
			end
		end
	end)
end

function Cooking.start(h: Hooks, say: (Player, string) -> ())
	hooks = h
	Cooking.say = say
	CollectionService:GetInstanceAddedSignal(Cooking.TAG):Connect(function(inst)
		if inst:IsA("BasePart") then
			-- wait a moment: the fryer is tagged before it's put in the world
			task.defer(setup, inst)
		end
	end)
	for _, inst in CollectionService:GetTagged(Cooking.TAG) do
		if inst:IsA("BasePart") then
			task.defer(setup, inst)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		local f = busy[p]
		busy[p] = nil
		if f then
			reset(f)
		end
	end)
end

-- For tests: run one fryer as if `player` tapped it.
Cooking._fryers = fryers
Cooking._tap = function(body: BasePart, player: Player)
	local f = fryers[body]
	if f and hooks and hooks.canCook(player, body) then
		if f.droppedAt then
			lift(f, player)
		else
			drop(f, player)
		end
	end
end

return Cooking
