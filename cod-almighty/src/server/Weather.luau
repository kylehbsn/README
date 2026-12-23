--!strict
-- Day and night, and the weather (sunny, fair, drizzle, storm). Day and
-- night are looks only; the weather also changes cash and customers (see
-- Weather.cash/customers). Clocks and flags are shared with every device
-- through Lighting and workspace attributes ("Night", "Weather", "Raining").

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

-- Weather spells -------------------------------------------------------------
-- Sunny, fair, drizzle or storm, a few minutes each. Shared through
-- workspace attributes: "Weather" (the kind), "WeatherEndsAt", "Raining"
-- (drizzle or storm) and "Lightning" (server time of the latest flash).
-- Each kind changes cash and how fast customers come (Config.Weather).
local current: string = "fair"
local endsAt = 0
local rng = Random.new()

local CLOUDS = {
	sunny = { Cover = 0.3, Density = 0.45, Color = Color3.new(1, 1, 1) },
	fair = { Cover = 0.5, Density = 0.6, Color = Color3.fromRGB(245, 245, 248) },
	drizzle = { Cover = 0.85, Density = 0.8, Color = Color3.fromRGB(190, 195, 205) },
	storm = { Cover = 0.97, Density = 1, Color = Color3.fromRGB(120, 125, 138) },
}
local SEA = {
	sunny = { WaterWaveSize = 0.18, WaterWaveSpeed = 9 },
	fair = { WaterWaveSize = 0.22, WaterWaveSpeed = 11 },
	drizzle = { WaterWaveSize = 0.3, WaterWaveSpeed = 13 },
	storm = { WaterWaveSize = 0.75, WaterWaveSpeed = 22 },
}
local WIND = {
	sunny = Vector3.new(3, 0, 1),
	fair = Vector3.new(5, 0, 2),
	drizzle = Vector3.new(8, 0, 3),
	storm = Vector3.new(30, 0, 12),
}
local NEWS = {
	sunny = "☀️ The sun's out! The beach is packed: +10% cash.",
	fair = "⛅ Clouds rolling in. Nice enough for a stroll.",
	drizzle = "☔ Typical British summer! Everyone wants hot chips: +15% cash.",
	storm = "⛈️ A storm's blowing in! The gulls are hiding: no raids till it passes.",
}

local function fadePuddles(on: boolean)
	for _, p in CollectionService:GetTagged("Puddle") do
		if p:IsA("BasePart") then
			TweenService:Create(p, TweenInfo.new(6), { Transparency = if on then 0.35 else 1 }):Play()
		end
	end
end

function Weather.current(): string
	return current
end

-- Cash multiplier for the weather right now.
function Weather.cash(): number
	return Config.Weather.Cash[current] or 1
end

-- How much faster customers come (more than 1 = faster).
function Weather.customers(): number
	return Config.Weather.Customers[current] or 1
end

function Weather.gullsAway(): boolean
	return current == "storm"
end

function Weather.set(kind: string, seconds: number?, quiet: boolean?)
	if not CLOUDS[kind] then
		return
	end
	local was = current
	current = kind
	endsAt = workspace:GetServerTimeNow() + (seconds or rng:NextNumber(Config.Weather.MinSeconds, Config.Weather.MaxSeconds))
	workspace:SetAttribute("Weather", kind)
	workspace:SetAttribute("WeatherEndsAt", endsAt)
	local wet = kind == "drizzle" or kind == "storm"
	workspace:SetAttribute("Raining", wet)
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		TweenService:Create(clouds, TweenInfo.new(10), CLOUDS[kind]):Play()
	end
	TweenService:Create(workspace.Terrain, TweenInfo.new(12), SEA[kind]):Play()
	workspace.GlobalWind = WIND[kind]
	if wet then
		fadePuddles(true)
	elseif was == "drizzle" or was == "storm" then
		task.delay(20, function()
			if current ~= "drizzle" and current ~= "storm" then
				fadePuddles(false)
			end
		end)
	end
	if not quiet and was ~= kind then
		for _, player in Players:GetPlayers() do
			Remotes.Notify:FireClient(player, "info", NEWS[kind])
		end
	end
end

local function pick(): string
	local roll = rng:NextNumber()
	local total = 0
	for _, kind in { "sunny", "fair", "drizzle", "storm" } do
		total += Config.Weather.Chance[kind] or 0
		if roll < total then
			-- no two storms in a row, and don't repeat the same weather
			if kind == current then
				return if kind == "sunny" then "fair" else "sunny"
			end
			return kind
		end
	end
	return "fair"
end

-- Test menu: on to the next kind of weather (sunny, fair, drizzle, storm).
function Weather.next(): string
	local order = { "sunny", "fair", "drizzle", "storm" }
	local i = table.find(order, current) or 0
	local kind = order[i % #order + 1]
	Weather.set(kind, 150)
	return Config.Weather.Label[kind]
end

-- Test menu: start a drizzle (or a storm if already wet).
function Weather.drizzle()
	Weather.set(if current == "drizzle" then "storm" else "drizzle", 120)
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
	workspace:SetAttribute("Mist", false)
	Weather.set("sunny", rng:NextNumber(Config.Weather.MinSeconds, Config.Weather.MaxSeconds), true)
	for _, tag in { "NightLight", "NightGlow" } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(applyNight)
	end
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
			local now = workspace:GetServerTimeNow()
			if Config.Weather.Enabled and now >= endsAt then
				Weather.set(pick())
			end
			-- lightning now and then in a storm (screens flash, then thunder)
			if current == "storm" and rng:NextNumber() < 0.5 * 0.08 then
				workspace:SetAttribute("Lightning", now)
			end
			task.wait(0.5)
		end
	end)
end

return Weather
