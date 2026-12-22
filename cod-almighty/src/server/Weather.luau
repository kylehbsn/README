--!strict
-- Day and night, and the odd British drizzle. Looks only: nothing here
-- touches money. Clocks and flags are shared with every device through
-- Lighting and workspace attributes ("Night", "Raining").

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)

local Weather = {}

local DAY_START, DAY_END = 6.5, 17.5
local NIGHT_START, NIGHT_END = 19.5, 4.5 -- (wraps past midnight)

-- Where we are in the day (0..1) -> clock time. 70% sunny day, then a
-- sunset, a short night and a sunrise.
function Weather.clockAt(t: number): number
	t = t % 1
	if t < 0.7 then
		return DAY_START + (DAY_END - DAY_START) * (t / 0.7)
	elseif t < 0.8 then
		return DAY_END + (NIGHT_START - DAY_END) * ((t - 0.7) / 0.1)
	elseif t < 0.9 then
		return (NIGHT_START + (24 - NIGHT_START + NIGHT_END) * ((t - 0.8) / 0.1)) % 24
	end
	return NIGHT_END + (DAY_START - NIGHT_END) * ((t - 0.9) / 0.1)
end

function Weather.isNight(clock: number): boolean
	return clock >= 18.6 or clock < 5.6
end

-- Things that change at night ------------------------------------------------
local night = false

local function applyNight(inst: Instance)
	if inst:IsA("Light") and CollectionService:HasTag(inst, "NightLight") then
		inst.Enabled = night
	elseif inst:IsA("BasePart") and CollectionService:HasTag(inst, "NightGlow") then
		-- windows: glass by day, warm glow by night
		if inst:GetAttribute("DayColour") == nil then
			inst:SetAttribute("DayColour", inst.Color)
		end
		inst.Material = if night then Enum.Material.Neon else Enum.Material.Glass
		inst.Color = if night then Color3.fromRGB(255, 205, 120) else inst:GetAttribute("DayColour") :: Color3
	end
end

local function setNight(on: boolean)
	if on == night then
		return
	end
	night = on
	workspace:SetAttribute("Night", on)
	-- the lights come on (and go off) one by one along the front, west to
	-- east, over a few seconds, rather than all at once
	for _, tag in { "NightLight", "NightGlow" } do
		for _, inst in CollectionService:GetTagged(tag) do
			local holder = if inst:IsA("BasePart") then inst else inst.Parent
			local x = if holder and holder:IsA("BasePart") then holder.Position.X else 0
			task.delay(math.clamp((x + 480) / 960, 0, 1) * 8 + math.random() * 0.4, function()
				if night == on then
					applyNight(inst)
				end
			end)
		end
	end
end

-- Misty mornings: on some mornings a sea mist rolls in at dawn and lifts by
-- mid-morning (the lighthouse sounds its foghorn; see client/Sky).
local mistDay = -1
local mistToday = false
local function updateMist(cycle: number, clock: number)
	if cycle ~= mistDay then
		mistDay = cycle
		mistToday = math.random() < 0.6
	end
	local on = mistToday and clock >= 4.4 and clock < 8.4
	if workspace:GetAttribute("Mist") ~= on then
		workspace:SetAttribute("Mist", on)
	end
end

-- The odd drizzle ------------------------------------------------------------
local raining = false
local nextDrizzleAt = 0

local function fadePuddles(on: boolean)
	for _, p in CollectionService:GetTagged("Puddle") do
		if p:IsA("BasePart") then
			TweenService:Create(p, TweenInfo.new(6), { Transparency = if on then 0.35 else 1 }):Play()
		end
	end
end

function Weather.drizzle()
	if raining then
		return
	end
	raining = true
	workspace:SetAttribute("Raining", true)
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		TweenService:Create(clouds, TweenInfo.new(8), { Cover = 0.85, Density = 0.8, Color = Color3.fromRGB(190, 195, 205) }):Play()
	end
	fadePuddles(true)
	for _, player in Players:GetPlayers() do
		Remotes.Notify:FireClient(player, "info", "☔ Typical British summer! Just a drizzle...")
	end
	task.delay(Config.Ambience.DrizzleSeconds, function()
		raining = false
		workspace:SetAttribute("Raining", false)
		if clouds then
			TweenService:Create(clouds, TweenInfo.new(10), { Cover = 0.45, Density = 0.6, Color = Color3.new(1, 1, 1) }):Play()
		end
		task.delay(20, function()
			if not raining then
				fadePuddles(false)
			end
		end)
	end)
end

-- Test menu: jump the clock to the evening (or back to midday).
local offset = 0
function Weather.toggleNight(): boolean
	local cycle = Config.Ambience.CycleSeconds
	local t = (os.clock() + offset) / cycle
	if night then
		offset += (1 - (t % 1)) * cycle + 0.2 * cycle -- next midday
	else
		offset += ((0.83 - (t % 1)) % 1) * cycle -- just after nightfall
	end
	return not night
end

function Weather.start()
	workspace:SetAttribute("Night", false)
	workspace:SetAttribute("Raining", false)
	workspace:SetAttribute("Mist", false)
	for _, tag in { "NightLight", "NightGlow" } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(applyNight)
	end
	local rng = Random.new()
	nextDrizzleAt = os.clock() + rng:NextNumber(Config.Ambience.DrizzleMinGap, Config.Ambience.DrizzleMaxGap)
	task.spawn(function()
		while true do
			if Config.Ambience.DayNightEnabled then
				local t = (os.clock() + offset) / Config.Ambience.CycleSeconds
				local clock = Weather.clockAt(t)
				Lighting.ClockTime = clock
				setNight(Weather.isNight(clock))
				-- a "day" starts at nightfall here, so a misty morning
				-- follows the night before it
				updateMist(math.floor(t + 0.2), clock)
			end
			if Config.Ambience.DrizzleEnabled and os.clock() >= nextDrizzleAt then
				nextDrizzleAt = os.clock() + Config.Ambience.DrizzleSeconds + rng:NextNumber(Config.Ambience.DrizzleMinGap, Config.Ambience.DrizzleMaxGap)
				Weather.drizzle()
			end
			task.wait(0.5)
		end
	end)
end

return Weather
