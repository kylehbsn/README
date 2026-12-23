--!nocheck
-- Real-server check of the customer types: surfers (surfboard), pensioners
-- (walking stick, slower) and school trips (a teacher in hi-vis and small
-- children with backpacks). Forces each type on, runs a queue and looks at
-- who turned up and what they're wearing.
--   tools/cloud_run.sh tests/cloud/customers.luau 200

local LogService = game:GetService("LogService")
local RS = game:GetService("ReplicatedStorage")
local S = game:GetService("ServerScriptService").Server

local logs = {}
LogService.MessageOut:Connect(function(m, t)
	if t == Enum.MessageType.MessageError or t == Enum.MessageType.MessageWarning then
		table.insert(logs, m)
	end
end)

local Config = require(RS.Shared.Config)
local Rigs = require(S.Rigs)
local World = require(S.World)
local Plot = require(S.Plot)
local Customers = require(S.Customers)

local out = {}
local function step(name, fn)
	local ok, err = pcall(fn)
	table.insert(out, (if ok then "OK   " else "FAIL ") .. name .. (if ok then "" else ": " .. tostring(err)))
end

Rigs.init()
World.build()
local p = Plot.new(2)

local function seen(seconds)
	local found = {}
	local t0 = os.clock()
	while os.clock() - t0 < seconds do
		for _, m in workspace:GetChildren() do
			if m:IsA("Model") and m.Name == "Customer" then
				local kind = m:GetAttribute("Kind") or "anyone"
				local shown = {}
				for _, c in m:GetChildren() do
					if c:IsA("BasePart") and c:GetAttribute("Acc") and c.Transparency < 1 then
						shown[c:GetAttribute("Acc")] = true
					end
				end
				local list = {}
				for k in shown do
					table.insert(list, k)
				end
				table.sort(list)
				local scale = m:GetScale()
				found[m] = { kind = kind, acc = table.concat(list, "+"), scale = scale }
			end
		end
		task.wait(0.25)
	end
	return found
end

local function run(types, seconds)
	local saved = table.clone(Config.Customers.Types)
	for k, v in types do
		Config.Customers.Types[k] = v
	end
	local q = Customers.start({
		spawn = p:point(-30, 30),
		entry = p:point(0, 26),
		exitVia = p:point(6, 22),
		exit = p:point(30, 30),
		queue = { p:point(0, 10), p:point(0, 13), p:point(0, 16) },
	}, function()
		return 5
	end, function()
		return 0.6
	end)
	local found = seen(seconds)
	q:stop()
	Config.Customers.Types = saved
	task.wait(3)
	return found
end

step("surfers carry surfboards", function()
	local found = run({ Surfer = 1, Pensioner = 0, SchoolTrip = 0 }, 4)
	local n = 0
	for _, f in found do
		assert(f.kind == "surfer", "kind " .. f.kind)
		assert(string.find(f.acc, "surfboard"), "no board: " .. f.acc)
		n += 1
	end
	assert(n > 0, "no surfers came")
	table.insert(out, "     surfers: " .. n)
end)

step("pensioners have walking sticks", function()
	local found = run({ Surfer = 0, Pensioner = 1, SchoolTrip = 0 }, 4)
	local n = 0
	for _, f in found do
		assert(f.kind == "pensioner", "kind " .. f.kind)
		assert(string.find(f.acc, "stick"), "no stick: " .. f.acc)
		n += 1
	end
	assert(n > 0, "no pensioners came")
	table.insert(out, "     pensioners: " .. n)
end)

step("a school trip: teacher in hi-vis, small children with backpacks", function()
	local found = run({ Surfer = 0, Pensioner = 0, SchoolTrip = 1 }, 6)
	local teachers, pupils = 0, 0
	for _, f in found do
		if f.kind == "teacher" then
			teachers += 1
			assert(string.find(f.acc, "hivis"), "teacher without hi-vis: " .. f.acc)
		elseif f.kind == "pupil" then
			pupils += 1
			assert(string.find(f.acc, "backpack"), "pupil without backpack: " .. f.acc)
			assert(f.scale < 0.8, "pupil too big: " .. f.scale)
		end
	end
	assert(teachers >= 1 and pupils >= 3, ("teachers %d, pupils %d"):format(teachers, pupils))
	table.insert(out, ("     teachers %d, pupils %d"):format(teachers, pupils))
end)

table.insert(out, "--- warnings/errors (" .. #logs .. ")")
for i = 1, math.min(#logs, 20) do
	table.insert(out, logs[i])
end
return table.concat(out, "\n")
