--!nocheck
-- Real-server check of weather, the rival van, star ratings and the newer
-- hire vehicles:
--  * each weather kind sets the shared flags, clouds and sea, and the cash
--    and customer numbers
--  * Gary's van parks at every plot without hitting anything, his people
--    stay off the customers' path, and a big enough lead sees him off
--  * the plot's rating board shows stars and a review
--  * the tandem, scooter and pedalo sit right (wheels on the ground, floats
--    in the water), a friend can sit on the tandem, and hopping off puts
--    everything back; the stand and jetty don't clash with anything
--   tools/cloud_run.sh tests/cloud/newstuff.luau 200

local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local S = game:GetService("ServerScriptService").Server

local Config = require(RS.Shared.Config)
local Rigs = require(S.Rigs)
local World = require(S.World)
local Plot = require(S.Plot)
local Weather = require(S.Weather)
local Rival = require(S.Rival)
local Bikes = require(S.Bikes)

local out = {}
local function step(name, fn)
	local ok, err = pcall(fn)
	table.insert(out, (if ok then "OK   " else "FAIL ") .. name .. (if ok then "" else ": " .. tostring(err)))
end

pcall(Rigs.init)
World.build()

-- Parts of `group` that overlap anything else in the world (ground surfaces
-- they stand on don't count).
local GROUND = { Promenade = true, Beach = true, WetSand = true, LaneLine = true, Floor = true, Puddle = true, SeaBed = true, Drain = true }
local function clashes(group: Instance): { string }
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { group }
	local found = {}
	for _, p in group:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local size = p.Size - Vector3.new(0.15, 0.15, 0.15)
			if size.X > 0 and size.Y > 0 and size.Z > 0 then
				for _, hit in workspace:GetPartBoundsInBox(p.CFrame, size, params) do
					if not GROUND[hit.Name] and hit.Transparency < 1 and not hit:IsDescendantOf(workspace.Terrain) then
						found[p.Name .. " x " .. hit:GetFullName()] = true
					end
				end
			end
		end
	end
	local list = {}
	for k in found do
		table.insert(list, k)
	end
	table.sort(list)
	return list
end

step("weather: every kind sets flags, sky and sea", function()
	for _, kind in { "sunny", "fair", "drizzle", "storm" } do
		Weather.set(kind, 100, true)
		assert(workspace:GetAttribute("Weather") == kind, "attr " .. kind)
		assert(workspace:GetAttribute("Raining") == (kind == "drizzle" or kind == "storm"), "raining " .. kind)
		assert(Weather.cash() == Config.Weather.Cash[kind], "cash " .. kind)
		assert(Weather.customers() == Config.Weather.Customers[kind], "customers " .. kind)
		assert(Weather.gullsAway() == (kind == "storm"), "gulls " .. kind)
	end
	task.wait(13)
	assert(workspace.Terrain.WaterWaveSize > 0.5, "storm sea too calm " .. workspace.Terrain.WaterWaveSize)
	local label = Weather.next()
	assert(label == "Sunny", "next after storm " .. tostring(label))
end)

step("rating board shows stars and a review", function()
	local plot = Plot.new(2)
	plot:assign({ DisplayName = "Tester", UserId = 1 } :: any)
	plot:setRating(4.24, "Crispy batter, lovely and hot!")
	assert(plot.ratingLabel.Text == "★★★★☆  4.2", "stars '" .. plot.ratingLabel.Text .. "'")
	assert(string.find(plot.reviewLabel.Text, "Crispy", 1, true), "review '" .. plot.reviewLabel.Text .. "'")
	plot:release()
	assert(plot.ratingLabel.Text == "", "not cleared")
	plot.model:Destroy()
end)

-- Rival: a fake player per plot
local finished = {}
local fakes = {}
for i = 1, Config.MaxPlayers do
	fakes[i] = { Name = "Fake" .. i, DisplayName = "Fake" .. i, Parent = game, UserId = -i }
end
Rival.start({
	candidates = function()
		return {}
	end,
	plotCFrame = function(p)
		return World.plotCFrame(-p.UserId)
	end,
	interval = function()
		return 3
	end,
	finished = function(p, won, yours, gary)
		finished[p] = { won = won, yours = yours, gary = gary }
	end,
	notify = function() end,
})
for _, f in fakes do
	Rival.visit(f :: any)
end
task.wait(6.5)

step("Gary parks at every plot without hitting anything", function()
	local vans = CollectionService:GetTagged("RivalVan")
	assert(#vans == Config.MaxPlayers, "vans " .. #vans)
	local bad = {}
	for _, van in vans do
		-- his people are out, and stand clear of the customers' path (z 5..9)
		local rigs = 0
		for _, c in van:GetChildren() do
			if c:IsA("Model") then
				rigs += 1
				local z = c:GetPivot().Position.Z
				if c.Name == "GaryCustomer" then
					assert(z < 6, "Gary's customer on the path at z " .. z)
				end
			end
		end
		assert(rigs >= 1 or not Rigs.ready(), "no people at the van")
		for _, c in clashes(van) do
			table.insert(bad, c)
		end
	end
	assert(#bad == 0, #bad .. " clashes: " .. table.concat(bad, "; ", 1, math.min(#bad, 8)))
end)

step("a big enough lead sees Gary off, with the win reported", function()
	local f = fakes[1]
	assert(Rival.isVisiting(f), "not visiting")
	assert(Rival.slowdown(f) == Config.Rival.Slowdown, "no slowdown")
	Rival.score(f, Config.Rival.WinLead + 2)
	assert(finished[f] and finished[f].won, "not won")
	assert(Rival.slowdown(f) == 1, "still slowing")
	task.wait(6)
	local left = #CollectionService:GetTagged("RivalVan")
	assert(left == Config.MaxPlayers - 1, "van not gone: " .. left)
end)

-- Hire vehicles
local remote = Instance.new("RemoteEvent")
Bikes.start(workspace:WaitForChild("Seafront"), remote, {
	pay = function()
		return 25
	end,
	notify = function() end,
})
task.wait(0.5)

step("stand has a prompt for every kind, and nothing clashes", function()
	local kinds = {}
	for _, p in CollectionService:GetTagged("BikeHirePrompt") do
		kinds[p:GetAttribute("Vehicle")] = (kinds[p:GetAttribute("Vehicle")] or 0) + 1
	end
	for _, k in Bikes.KINDS do
		assert(kinds[k], "no prompt for " .. k)
	end
	local bad = clashes(workspace.Seafront.BikeHire)
	for _, c in clashes(workspace.Seafront.PedaloSea) do
		table.insert(bad, c)
	end
	assert(#bad == 0, #bad .. " clashes: " .. table.concat(bad, "; ", 1, math.min(#bad, 10)))
end)

local function dummyAt(pos: Vector3)
	local d = Rigs.rig({ skin = Color3.new(1, 0.8, 0.6), shirt = Color3.new(1, 0, 0), trousers = Color3.new(0, 0, 1), build = 2 })
	local hum = d:FindFirstChildOfClass("Humanoid")
	local root = d:FindFirstChild("HumanoidRootPart")
	d:PivotTo(CFrame.new(pos + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0)))
	root.Anchored = true
	d.Parent = workspace
	return d, hum, root
end
local floor = Instance.new("Part")
floor.Anchored = true
floor.Size = Vector3.new(60, 1, 60)
floor.CFrame = CFrame.new(0, 499.5, 0)
floor.Parent = workspace

local function lowest(model, names)
	local y = math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and names[p.Name] then
			y = math.min(y, p.Position.Y - p.Size.Y / 2)
		end
	end
	return y
end

for _, kind in { "tandem", "scooter" } do
	step(kind .. ": wheels on the ground, rider on the seat, back to normal after", function()
		local d, hum, root = dummyAt(Vector3.new(if kind == "tandem" then -10 else 10, 500, 0))
		local hip = hum.HipHeight
		assert(Bikes.mountCharacter(d, d, kind), "mount failed")
		local v = d:FindFirstChild("HireBike")
		assert(v and v:GetAttribute("Kind") == kind, "no " .. kind)
		-- the test rig is anchored: settle it to its new hip height, as a
		-- real character's humanoid does
		d:PivotTo(CFrame.new(root.Position.X, 500 + hum.HipHeight + root.Size.Y / 2, root.Position.Z))
		task.wait(0.3)
		local bottom = lowest(v, { Wheel = true })
		local seatTop = lowest(v, { Saddle = true })
		table.insert(out, string.format("     %s parts %d, wheel bottom %.2f, hips %.2f above saddle", kind, #v:GetDescendants(), bottom - 500, root.Position.Y - seatTop))
		assert(math.abs(bottom - 500) < 0.3, "wheel bottom " .. (bottom - 500))
		assert(hum.WalkSpeed == Config.Bikes.Kinds[kind].Speed, "speed " .. hum.WalkSpeed)
		assert(d:GetAttribute("Riding") == kind, "riding attr")
		if kind == "tandem" then
			local friend, fh = dummyAt(Vector3.new(-14, 500, 4))
			local seat = v:FindFirstChild("BackSeat")
			assert(seat and seat:FindFirstChild("HopOnBack"), "no back seat prompt")
			friend:FindFirstChild("HumanoidRootPart").Anchored = false
			seat:Sit(fh)
			task.wait(0.5)
			assert(seat.Occupant == fh, "friend not seated")
			assert(friend:GetAttribute("Riding") == "passenger", "friend not tagged")
			assert(hum.WalkSpeed == Config.Bikes.Kinds.tandem.DuoSpeed, "no duo speed " .. hum.WalkSpeed)
			Bikes.hopOff(d)
			task.wait(0.3)
			assert(friend:GetAttribute("Riding") == nil, "friend still tagged")
			friend:Destroy()
		else
			assert(hum.HipHeight < hip, "scooter seat not lowered")
			Bikes.hopOff(d)
		end
		assert(d:FindFirstChild("HireBike") == nil, "left behind")
		assert(hum.HipHeight == hip, "hip not reset")
		assert(hum.WalkSpeed == 16, "speed not reset " .. hum.WalkSpeed)
		d:Destroy()
	end)
end

step("pedalo: launched onto the water, floats in it, back to the beach after", function()
	local d, hum, root = dummyAt(Vector3.new(0, 500, 10))
	local hip = hum.HipHeight
	local group = root.CollisionGroup
	assert(Bikes.mountCharacter(d, d, "pedalo"), "mount failed")
	local v = d:FindFirstChild("HireBike")
	task.wait(0.3)
	assert(root.Position.Z > 67.5 and root.Position.Z < 205, "not on the sea z " .. root.Position.Z)
	local floatBottom = lowest(v, { Float = true })
	table.insert(out, string.format("     pedalo parts %d, float bottom %.2f (water -2.6), at %s", #v:GetDescendants(), floatBottom, tostring(root.Position)))
	assert(floatBottom < -2.6 and floatBottom > -3.6, "floats not in the water " .. floatBottom)
	assert(root.CollisionGroup == "Pedalo", "group " .. root.CollisionGroup)
	assert(hum.JumpPower == 0, "can jump")
	-- the water floor holds it up
	local params = RaycastParams.new()
	params.CollisionGroup = "Pedalo"
	params.FilterDescendantsInstances = { d }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -10, 0), params)
	assert(hit and hit.Instance.Name == "PedaloWater", "nothing under the pedalo: " .. tostring(hit and hit.Instance:GetFullName()))
	Bikes.hopOff(d)
	task.wait(0.2)
	assert(root.CollisionGroup == group, "group not reset")
	assert(root.Position.Z < 60 and root.Position.Y > -2, "not back on the beach " .. tostring(root.Position))
	assert(hum.HipHeight == hip, "hip not reset")
	d:Destroy()
end)

return table.concat(out, "\n")
