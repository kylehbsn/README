--!nocheck
-- Real-server check that each stage's chippy can be walked into: a
-- player-sized box is moved along a path from outside, through the door,
-- to behind the counter, and must never touch anything solid (stairs are
-- allowed under its feet). Also checks the kitchen kit is inside the walls.
--   tools/cloud_run.sh tests/cloud/walk_in.luau 200

local RS = game:GetService("ReplicatedStorage")
local S = game:GetService("ServerScriptService").Server

local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Rigs = require(S.Rigs)
local World = require(S.World)
local Plot = require(S.Plot)
local Buildings = require(S.Buildings)

local out = {}
local function step(name, fn)
	local ok, err = pcall(fn)
	table.insert(out, (if ok then "OK   " else "FAIL ") .. name .. (if ok then "" else ": " .. tostring(err)))
end

pcall(Rigs.init)
World.build()
local order = { Van = 1, Kiosk = 2, Shop = 3, Pier = 4 }
local function plotAt(i, stage)
	local plot = Plot.new(i)
	local state = Economy.newState()
	for _, u in Config.Upgrades do
		if order[u.stage] <= order[stage] and (u.unlocks == nil or order[u.unlocks] <= order[stage]) then
			state.owned[u.id] = true
		end
	end
	plot:refresh(state)
	return plot
end

-- Player-ish box: 2.2 wide, 1.4 deep, from 1.2 above the floor (so steps
-- up to 1.2 high don't count) to 5.6 above it (a tall avatar's head).
local params = OverlapParams.new()
params.RespectCanCollide = true
local function blockedAt(plot, x, floorY, z)
	local cf = plot:at(x, floorY + 1.2 + 2.2, z)
	local hits = workspace:GetPartBoundsInBox(cf, Vector3.new(2.2, 4.4, 1.4), params)
	local names = {}
	for _, h in hits do
		if h.Name ~= "PierRamp" then -- a slope you walk up, not a wall
			table.insert(names, h.Name)
		end
	end
	return #names > 0, table.concat(names, ",")
end

local function walk(plot, path)
	-- path = { {x, floorY, z}, ... }; check every 0.5 studs along it
	for i = 1, #path - 1 do
		local a, b = path[i], path[i + 1]
		local dist = math.sqrt((b[1] - a[1]) ^ 2 + (b[3] - a[3]) ^ 2)
		local n = math.max(1, math.ceil(dist / 0.5))
		for k = 0, n do
			local t = k / n
			local x, z = a[1] + (b[1] - a[1]) * t, a[3] + (b[3] - a[3]) * t
			local y = a[2] + (b[2] - a[2]) * t -- going up the steps
			local blocked, what = blockedAt(plot, x, y, z)
			if blocked then
				error(string.format("blocked at (%.1f, %.1f) by %s", x, z, what))
			end
		end
	end
end

local van, kiosk, shop, pier = plotAt(1, "Van"), plotAt(2, "Kiosk"), plotAt(3, "Shop"), plotAt(4, "Pier")
local vf, kf, sf = Buildings.Info.Van.floorY, Buildings.Info.Kiosk.floorY, Buildings.Info.Shop.floorY

step("walk into the van", function()
	walk(van, { { -11, 0, 3.2 }, { -8.6, 0, 3.2 }, { -6.2, vf, 3.2 }, { -5, vf, 3.4 }, { 5, vf, 3.4 } })
end)
step("walk into the kiosk", function()
	walk(kiosk, { { -14, 0, 2 }, { -12.4, 0, 2 }, { -8.6, kf, 2 }, { -7, kf, 1 }, { 0, kf, 1 }, { 8, kf, 1.5 } })
end)
step("walk into the shop", function()
	walk(shop, { { -9.1, 0, 12 }, { -9.1, 0, 8.6 }, { -9.1, sf, 5.5 }, { -9.1, sf, 4.4 }, { -4.2, sf, 4.4 }, { -1, sf, 4.6 }, { 1, sf, 2.2 }, { 12, sf, 2.2 } })
end)
step("sit-in side of the shop is reachable", function()
	walk(shop, { { -9.1, sf, 5.5 }, { -9.1, sf, 1 } })
end)
step("walk out along the pier", function()
	local P = Buildings.Pier
	local y, x = P.y, (P.x0 + P.x1) / 2
	walk(pier, { { x, 0, 24 }, { x, 0, P.rampZ0 }, { x, y, P.walkZ0 }, { x, y, P.platZ0 }, { x, y, 150 } })
	-- round the platform: to the kiosk and ice cream hatches, the wheel's
	-- boarding platform, the helter skelter door, the arcade, the benches
	-- and the telescopes
	walk(pier, { { x, y, 100 }, { 8.5, y, 99.5 } })
	walk(pier, { { x, y, 100 }, { -4.5, y, 100.5 } })
	walk(pier, { { x, y, 128 }, { -14, y, 128 }, { -14.6, y, 128 }, { -16.6, y + 1.2, 128 }, { -24, y + 1.2, 128 } })
	walk(pier, { { x, y, 106 }, { 28, y, 107 } })
	walk(pier, { { x, y, 132 }, { 27, y, 134 }, { 27, y, 152 } })
	walk(pier, { { x, y, 150 }, { -12.5, y, 156 } })
	walk(pier, { { x, y, 150 }, { 6, y, 157.5 } })
end)
step("the pier's sea gate is open only on a pier", function()
	assert(pier.seaGate.CanCollide == false, "pier plot's sea gate is shut")
	for _, p in { van, kiosk, shop } do
		assert(p.seaGate.CanCollide == true, "sea gate open on plot " .. p.index)
	end
end)
step("the pier has a fryer", function()
	local n = 0
	for _, d in pier.upgradesFolder:GetDescendants() do
		if d.Name == "FryerBody" and game:GetService("CollectionService"):HasTag(d, "Fryer") then
			n += 1
		end
	end
	assert(n > 0, "no cooking fryer on the pier")
	table.insert(out, "     Pier: " .. n .. " fryers")
end)
step("pier rides are set up and swing clear", function()
	local CS = game:GetService("CollectionService")
	local kinds = {}
	for _, d in pier.upgradesFolder:GetDescendants() do
		if d:IsA("ProximityPrompt") and d:GetAttribute("PromptKind") then
			kinds[d:GetAttribute("PromptKind")] = true
		end
	end
	assert(kinds.wheel and kinds.helter and kinds.arcade, "missing ride prompts")
	local hub
	for _, h in CS:GetTagged("BigWheel") do
		if pier.model:IsAncestorOf(h) then
			hub = h
		end
	end
	assert(hub, "no wheel hub")
	local folder = hub.Parent
	local qp = OverlapParams.new()
	qp.FilterType = Enum.RaycastFilterType.Exclude
	qp.FilterDescendantsInstances = { folder }
	local function clash(cf, size, what)
		for _, h in workspace:GetPartBoundsInBox(cf, size, qp) do
			if h.Transparency < 1 then
				error(what .. " hits " .. h:GetFullName())
			end
		end
	end
	-- same maths as the client's Rides: turn about the hub's own X axis
	local hubCF = hub.CFrame
	for _, g in folder:GetChildren() do
		if string.sub(g.Name, 1, 7) == "Gondola" then
			local pivot = g:GetAttribute("Pivot")
			local anchor = hubCF:PointToObjectSpace(pivot)
			local offset = g.Position - pivot
			for k = 0, 47 do
				local a = k / 48 * math.pi * 2
				local pos = (hubCF * CFrame.Angles(a, 0, 0) * CFrame.new(anchor)).Position + offset
				clash(CFrame.new(pos), g.Size * 0.95, "gondola")
				if g.Name == "Gondola" then
					clash(CFrame.new(pos + Vector3.new(0, 1.9, 0)), Vector3.new(1.8, 2.6, 1.2), "rider")
				end
			end
		end
	end
	-- helter skelter rider (same path as the client, from the door's numbers)
	local tower
	for _, t in CS:GetTagged("HelterSkelter") do
		if pier.model:IsAncestorOf(t) then
			tower = t
		end
	end
	assert(tower, "no helter skelter")
	local qp2 = OverlapParams.new()
	qp2.FilterType = Enum.RaycastFilterType.Exclude
	qp2.FilterDescendantsInstances = { tower.Parent }
	local c = tower:GetAttribute("Centre")
	local deck = c.Y
	local turns, top, R, start = tower:GetAttribute("Turns"), tower:GetAttribute("Top"), tower:GetAttribute("SlideR"), tower:GetAttribute("Start")
	for k = 0, 160 do
		local s = k / 160
		local a = start + s * turns * math.pi * 2
		local pos = Vector3.new(c.X + math.cos(a) * R, deck + top - 1 - s * (top - 2) + 1.6, c.Z + math.sin(a) * R)
		for _, h in workspace:GetPartBoundsInBox(CFrame.new(pos), Vector3.new(1.6, 2.4, 1.6), qp2) do
			if h.Transparency < 1 and h.Name ~= "PierPlatform" then
				error("slider hits " .. h:GetFullName() .. " at " .. tostring(s))
			end
		end
	end
end)
step("hatches can't be climbed through", function()
	for _, p in { van, kiosk, shop, pier } do
		local cf = p:at(0, 5, 7.4)
		local hits = workspace:GetPartBoundsInBox(cf, Vector3.new(1, 1, 1), params)
		assert(#hits > 0, "no pane in the hatch of plot " .. p.index)
	end
end)

-- every fryer and the range must be inside its building's walls
local bounds = { Van = { -7, 7, -1.5, 7.5 }, Kiosk = { -10, 10, -4.5, 7.5 }, Shop = { -14, 14, -6.5, 7.5 } }
step("kitchen kit is indoors", function()
	for stage, p in { Van = van, Kiosk = kiosk, Shop = shop } do
		local b = bounds[stage]
		local count = 0
		for _, d in p.upgradesFolder:GetDescendants() do
			if d:IsA("BasePart") and (d.Name == "FryerBody" or d.Name == "Range") then
				count += 1
				local lp = p.cf:PointToObjectSpace(d.Position)
				local half = d.Size / 2
				assert(lp.X - half.X >= b[1] and lp.X + half.X <= b[2] and lp.Z - half.Z >= b[3] and lp.Z + half.Z <= b[4], stage .. " " .. d.Name .. " outside at " .. tostring(lp))
			end
		end
		assert(count > 0, "no fryers in the " .. stage)
		table.insert(out, "     " .. stage .. ": " .. count .. " fryers/ranges inside")
	end
end)
step("staff are indoors", function()
	for stage, p in { Van = van, Kiosk = kiosk, Shop = shop } do
		local b = bounds[stage]
		for _, m in p.upgradesFolder:GetDescendants() do
			if m:IsA("Model") and m:GetAttribute("Staff") == "chef" and m.Name ~= "Priya" then -- (Priya waits on tables outside)
				local lp = p.cf:PointToObjectSpace(m:GetPivot().Position)
				assert(lp.X > b[1] and lp.X < b[2] and lp.Z > b[3] and lp.Z < b[4], stage .. " " .. m.Name .. " outside")
			end
		end
	end
end)

-- The seaside beyond the plots (world coordinates)
local function walkWorld(path)
	for i = 1, #path - 1 do
		local a, b = path[i], path[i + 1]
		local dist = math.sqrt((b[1] - a[1]) ^ 2 + (b[3] - a[3]) ^ 2)
		local n = math.max(1, math.ceil(dist / 0.5))
		for k = 0, n do
			local t = k / n
			local x, z = a[1] + (b[1] - a[1]) * t, a[3] + (b[3] - a[3]) * t
			local y = a[2] + (b[2] - a[2]) * t
			local hits = workspace:GetPartBoundsInBox(CFrame.new(x, y + 3.4, z), Vector3.new(2.2, 4.4, 1.4), params)
			if #hits > 0 then
				local names = {}
				for _, h in hits do
					table.insert(names, h.Name)
				end
				error(string.format("blocked at (%.1f, %.1f, %.1f) by %s", x, y, z, table.concat(names, ",")))
			end
			-- and there's ground underfoot
			local down = workspace:Raycast(Vector3.new(x, y + 1, z), Vector3.new(0, -3, 0))
			if not down then
				error(string.format("nothing underfoot at (%.1f, %.1f, %.1f)", x, y, z))
			end
		end
	end
end
step("walk into the funfair and up the cliff walk", function()
	walkWorld({ { -318, 0, 8 }, { -338, 0, 12 }, { -338, 0, 26 }, { -459, 0, 26 }, { -459, 0, 146 }, { -459, 0, 150.5 } })
	walkWorld({ { -452, 0, 150.5 }, { -408, 9.75, 150.5 }, { -402, 9.75, 150.5 }, { -402, 9.75, 155.9 }, { -408, 9.75, 155.9 } })
	walkWorld({ { -408, 9.75, 155.9 }, { -452, 19.5, 155.9 }, { -459, 19.5, 155.9 }, { -459, 19.5, 150.5 }, { -452, 19.5, 150.5 } })
	walkWorld({ { -452, 19.5, 150.5 }, { -408, 29.25, 150.5 }, { -402, 29.25, 150.5 }, { -402, 29.25, 155.9 }, { -408, 29.25, 155.9 } })
	walkWorld({ { -408, 29.25, 155.9 }, { -452, 39, 155.9 }, { -459, 39, 155.9 }, { -459, 39, 168 }, { -432, 39, 174 } })
end)
step("walk to the harbour, the shops and the golf", function()
	walkWorld({ { 318, 0, 8 }, { 330, 0, 8 }, { 346, 0, 18 }, { 362, 0, 18 }, { 395, 0, 18 }, { 400, 0, 52 }, { 420, 0, 62 } })
	walkWorld({ { 330, 0, 8 }, { 340, 0, 8 }, { 376, 0, -26 } })
end)
step("no walking off the ends into the sea", function()
	for _, x in { -400, 400 } do
		local hits = workspace:GetPartBoundsInBox(CFrame.new(x, 3, 67.5), Vector3.new(2, 2, 1), params)
		assert(#hits > 0, "the sea edge is open at x " .. x)
	end
	for _, side in { -1, 1 } do
		local hits = workspace:GetPartBoundsInBox(CFrame.new(side * 471, 3, 40), Vector3.new(1, 2, 2), params)
		assert(#hits > 0, "the end of the plaza is open on side " .. side)
	end
end)

return table.concat(out, "\n")
