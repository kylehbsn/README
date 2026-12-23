--!nocheck
-- Real-server smoke test: builds the seafront, all six plots, every upgrade
-- at every stage, customers (with a VIP) and a drizzle, then reports any
-- failures, warnings or errors. Not run by check.sh (it needs Roblox):
-- run it with tools/cloud_run.sh tests/cloud/smoke.luau 200

local LogService = game:GetService("LogService")
local RS = game:GetService("ReplicatedStorage")
local S = game:GetService("ServerScriptService").Server

local logs = {}
LogService.MessageOut:Connect(function(m, t)
	if t == Enum.MessageType.MessageError or t == Enum.MessageType.MessageWarning then
		table.insert(logs, tostring(t) .. ": " .. m)
	end
end)

local out = {}
local function step(name, fn)
	local ok, err = pcall(fn)
	table.insert(out, (if ok then "OK   " else "FAIL ") .. name .. (if ok then "" else ": " .. tostring(err)))
end

local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Rigs, World, Plot
step("require", function()
	Rigs = require(S.Rigs)
	World = require(S.World)
	Plot = require(S.Plot)
end)
step("Rigs.init", function()
	Rigs.init()
	assert(Rigs.ready(), "no rig template")
end)
step("World.build", function()
	World.build()
end)
local plots = {}
step("Plot.new x6", function()
	for i = 1, 6 do
		plots[i] = Plot.new(i)
	end
end)
local ORDER = { Van = 1, Kiosk = 2, Shop = 3, Pier = 4 }
for _, stage in { "Van", "Kiosk", "Shop", "Pier" } do
	step("all upgrades " .. stage, function()
		-- own everything up to and including this stage (stage upgrades too)
		local st = Economy.newState()
		for _, u in Config.Upgrades do
			if ORDER[u.stage] <= ORDER[stage] and (u.unlocks == nil or ORDER[u.unlocks] <= ORDER[stage]) then
				st.owned[u.id] = true
			end
		end
		st.till = 500
		plots[1]:refresh(st)
		plots[1]:setPasses(true, true)
		assert(Economy.currentStage(st) == stage, "stage is " .. Economy.currentStage(st))
	end)
end
step("customers", function()
	local Customers = require(S.Customers)
	local p = plots[2]
	local q = Customers.start({
		spawn = p:point(-30, 30),
		entry = p:point(0, 26),
		exitVia = p:point(6, 22),
		exit = p:point(30, 30),
		queue = { p:point(0, 10), p:point(0, 13), p:point(0, 16) },
	}, function()
		return 5
	end, function()
		return 1
	end)
	q:callVip("Lady Test")
	task.wait(4)
	q:stop()
end)
step("PBR materials installed", function()
	local ms = game:GetService("MaterialService")
	local n = 0
	for _, v in ms:GetChildren() do
		if v:IsA("MaterialVariant") then
			n += 1
		end
	end
	assert(n >= 17, "only " .. n .. " material variants")
	for material, name in { Brick = "CodBrick", Grass = "CodGrass", Plaster = "CodRender", Slate = "CodSlate", Pavement = "CodPaving" } do
		local got = ms:GetBaseMaterialOverride((Enum.Material :: any)[material])
		assert(got == name, material .. " uses '" .. tostring(got) .. "'")
	end
end)
step("weather", function()
	local W = require(S.Weather)
	assert(W.isNight(W.clockAt(0.85)) and not W.isNight(W.clockAt(0.3)), "clock maths")
	W.drizzle()
end)

local parts, textures, decals = 0, 0, 0
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
	elseif d:IsA("Texture") then
		textures += 1
	elseif d:IsA("Decal") then
		decals += 1
	end
end
table.insert(out, ("parts %d, textures %d, decals %d"):format(parts, textures, decals))
table.insert(out, "--- warnings/errors (" .. #logs .. ")")
for i = 1, math.min(#logs, 40) do
	table.insert(out, logs[i])
end
return table.concat(out, "\n")
