--!strict
-- Seaside events that pop up now and then for the whole server:
--   coach  - a coach party pulls up: customers come faster and pay more
--   sunny  - a sunny spell: everyone earns a bit more
--   boss   - a huge Boss Gull goes for one chippy; shoo it lots for a big bonus
-- Never during a Friday Night Rush. Clients read workspace attributes
-- EventName / EventEndsAt (server clock) for the HUD pill.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)
local Remotes = require(script.Parent.Remotes)
local Weather = require(script.Parent.Weather)

export type Hooks = {
	isRushActive: () -> boolean,
	bossRaid: () -> string?, -- start a boss gull somewhere; returns the owner's name
	length: number, -- street length (for the coach)
}

local Events = {}

Events.KINDS = { "coach", "sunny", "boss" }

local current: string? = nil
local endsAt = 0
local hooks: Hooks? = nil
local coach: Model? = nil

local function now(): number
	return workspace:GetServerTimeNow()
end

local function publish()
	workspace:SetAttribute("EventName", current or "")
	workspace:SetAttribute("EventEndsAt", endsAt)
end

local function tell(text: string)
	for _, p in Players:GetPlayers() do
		Remotes.Notify:FireClient(p, "event", text)
	end
end

function Events.active(): string?
	if current and now() < endsAt then
		return current
	end
	return nil
end

-- Earnings multiplier from the current event.
function Events.multiplier(): number
	local e = Events.active()
	if e == "coach" then
		return Config.Events.Coach.Multiplier
	elseif e == "sunny" then
		return Config.Events.Sunny.Multiplier
	end
	return 1
end

-- How much faster customers arrive.
function Events.customerSpeedUp(): number
	return if Events.active() == "coach" then Config.Events.Coach.CustomerSpeedUp else 1
end

local function makeCoach(): Model
	local m = Instance.new("Model")
	m.Name = "Coach"
	local function bit(props: Build.PartProps): BasePart
		props.CanCollide = false
		props.CanQuery = false
		return Build.part(m, props)
	end
	local body = bit({ Name = "Body", Size = Vector3.new(30, 8, 7), CFrame = CFrame.new(0, 5, 0), Color = Color3.fromRGB(70, 160, 220) })
	local parts = {
		bit({ Name = "Stripe", Size = Vector3.new(30.1, 1.2, 7.1), CFrame = CFrame.new(0, 3.2, 0), Color = Color3.fromRGB(255, 205, 60) }),
		bit({ Name = "Roof", Size = Vector3.new(29, 0.6, 6.6), CFrame = CFrame.new(0, 9.3, 0), Color = Color3.fromRGB(240, 240, 245) }),
		bit({ Name = "Windows", Size = Vector3.new(26, 2.6, 7.15), CFrame = CFrame.new(1, 6.6, 0), Color = Color3.fromRGB(40, 60, 80), Material = Enum.Material.Glass, Transparency = 0.2 }),
		bit({ Name = "Windscreen", Size = Vector3.new(0.3, 4, 6), CFrame = CFrame.new(-15.1, 6, 0), Color = Color3.fromRGB(40, 60, 80), Material = Enum.Material.Glass }),
	}
	for _, x in { -10, 10 } do
		for _, z in { -3.4, 3.4 } do
			table.insert(parts, bit({ Name = "Wheel", shape = "Cylinder", Size = Vector3.new(2.8, 2.8, 1), CFrame = CFrame.new(x, 1.4, z) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Rubber }))
		end
	end
	local sign = bit({ Name = "Sign", Size = Vector3.new(12, 1.6, 0.1), CFrame = CFrame.new(2, 6.6, 3.62), Transparency = 1 })
	Build.label(sign, Enum.NormalId.Front, "SEASIDE TOURS", Color3.fromRGB(255, 255, 255))
	table.insert(parts, sign)
	Build.weldTo(body, parts)
	for _, p in parts do
		p.Anchored = false
	end
	m.PrimaryPart = body
	return m
end

local function driveCoach(arrive: boolean)
	local h = hooks
	if not h then
		return
	end
	local half = h.length / 2 - 10
	local parked = CFrame.new(0, 0, -66) -- the far lane of the back street
	if arrive then
		if coach then
			coach:Destroy()
		end
		local m = makeCoach()
		m:PivotTo(CFrame.new(-half, 0, -66))
		m.Parent = workspace
		coach = m
		local root = m.PrimaryPart :: BasePart
		TweenService:Create(root, TweenInfo.new(6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = parked * CFrame.new(0, 5, 0) }):Play()
	elseif coach then
		local m = coach
		coach = nil
		local root = m.PrimaryPart :: BasePart
		local t = TweenService:Create(root, TweenInfo.new(6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(half, 5, -66) })
		t:Play()
		t.Completed:Once(function()
			m:Destroy()
		end)
	end
end

-- Start an event now. Returns false if it can't start (rush or another event).
function Events.start(kind: string): boolean
	local h = hooks
	if not h or not table.find(Events.KINDS, kind) or Events.active() or h.isRushActive() then
		return false
	end
	if kind == "boss" then
		local name = h.bossRaid()
		if not name then
			return false
		end
		tell("🦅 A BOSS GULL is heading for " .. name .. "'s chippy! Everyone help shoo it!")
		return true
	end
	local seconds = if kind == "coach" then Config.Events.Coach.Seconds else Config.Events.Sunny.Seconds
	current = kind
	endsAt = now() + seconds
	publish()
	if kind == "coach" then
		driveCoach(true)
		tell("🚌 A coach party has arrived! Busy queues and +50% cash for " .. seconds .. "s!")
	else
		Weather.set("sunny", seconds, true) -- clear skies to go with it
		tell("☀️ Sunny spell! Everyone earns +25% for " .. math.floor(seconds / 60) .. " minutes!")
	end
	local myEnd = endsAt
	task.delay(seconds, function()
		if endsAt == myEnd then
			if current == "coach" then
				driveCoach(false)
			end
			current = nil
			endsAt = 0
			publish()
		end
	end)
	return true
end

function Events.startSchedule(h: Hooks)
	hooks = h
	publish()
	if not Config.Events.Enabled then
		return
	end
	task.spawn(function()
		local r = Random.new()
		task.wait(Config.Events.FirstAfter)
		while true do
			if #Players:GetPlayers() > 0 then
				local kind = Events.KINDS[r:NextInteger(1, #Events.KINDS)]
				if not Events.start(kind) and kind == "boss" then
					Events.start("sunny") -- nobody eligible for a boss: have some sun
				end
			end
			task.wait(r:NextNumber(Config.Events.MinGap, Config.Events.MaxGap))
		end
	end)
end

return Events
