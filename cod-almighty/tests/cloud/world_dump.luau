--!nocheck
-- Cloud world dump: builds the seafront and all six plots on a Roblox server
-- (plot 1 fully upgraded to the Shop, plot 2 a Kiosk, plot 3 a Van, the rest
-- free) with customers, then lists every visible part so tools/world_render.cjs
-- can draw it from any angle. Also reports floating parts: anchored parts
-- with nothing under them that aren't meant to hover.

local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local S = game:GetService("ServerScriptService").Server

local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Rigs = require(S.Rigs)
local World = require(S.World)
local Plot = require(S.Plot)

Rigs.init()
World.build()
require(S.Folk).build(workspace:WaitForChild("Seafront"))
require(S.Leaderboard).start()
require(S.Likes).startBoard(function()
	return { { name = "Kyle", likes = 3 } }
end)
local plots = {}
for i = 1, 6 do
	plots[i] = Plot.new(i)
end
local function ownUpTo(plot, stage)
	local order = { Van = 1, Kiosk = 2, Shop = 3, Pier = 4 }
	local st = Economy.newState()
	for _, u in Config.Upgrades do
		if order[u.stage] <= order[stage] and (u.unlocks == nil or order[u.unlocks] <= order[stage]) then
			st.owned[u.id] = true
		end
	end
	st.till = 400
	plot:refresh(st)
	plot:setPasses(stage ~= "Van", stage ~= "Van")
end
ownUpTo(plots[1], "Shop")
ownUpTo(plots[4], "Pier")
ownUpTo(plots[2], "Kiosk")
ownUpTo(plots[3], "Van")
-- the bike stand, and someone riding along the promenade (posed as the
-- client would show them)
local Bikes = require(S.Bikes)
Bikes.start(workspace.Seafront, Instance.new("RemoteEvent"), {
	pay = function()
		return 25
	end,
	notify = function() end,
})
-- someone on each hire, posed the way every screen poses them (turning the
-- joints' C0, which the server applies so the dump shows it)
local RideRig = require(RS.Shared.RideRig)
local function posed(r, place, vehicle, crank)
	local body = RideRig.measure(r)
	if not body or not vehicle then
		return
	end
	local pose = RideRig.pose(body, r.HumanoidRootPart.CFrame, vehicle.PrimaryPart.CFrame, place, vehicle:GetAttribute("Scale") or 1, crank)
	for j, t in pose.transforms do
		j.C0 = j.C0 * t
	end
end
for i, demo in { { "bike", Vector3.new(-258, 0, 9), -80 }, { "tandem", Vector3.new(-246, 0, 10), -90 }, { "scooter", Vector3.new(-262, 0, 12.5), 160 }, { "pedalo", Vector3.new(0, 0, 0), 0 } } do
	local r = Rigs.rig({ skin = Color3.fromRGB(200, 150, 110), shirt = if i % 2 == 0 then Color3.fromRGB(60, 160, 120) else Color3.fromRGB(240, 120, 60), trousers = Color3.fromRGB(60, 60, 70), build = 2 })
	if r then
		local hum = r:FindFirstChildOfClass("Humanoid")
		local root = r:FindFirstChild("HumanoidRootPart")
		r:PivotTo(CFrame.new(demo[2] + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0)) * CFrame.Angles(0, math.rad(demo[3]), 0))
		r.Name = if demo[1] == "bike" then "BikeRiderDemo" else "RiderDemo_" .. demo[1]
		r.Parent = workspace
		root.Anchored = true
		Bikes.mountCharacter(r, r, demo[1])
		local at = root.CFrame
		-- settle to the riding hip height (the test rig is anchored)
		local floorY = if demo[1] == "pedalo" then -2.3 else 0
		r:PivotTo(CFrame.new(at.X, floorY + hum.HipHeight + root.Size.Y / 2, at.Z) * at.Rotation)
		local v = r:FindFirstChild("HireBike")
		task.wait(0.1)
		posed(r, RideRig.KINDS[demo[1]].rider, v, 0.7)
		if demo[1] == "tandem" and v then
			local friend = Rigs.rig({ skin = Color3.fromRGB(240, 200, 170), shirt = Color3.fromRGB(90, 140, 230), trousers = Color3.fromRGB(40, 40, 50), build = 1 })
			if friend then
				friend.Name = "RiderDemo_passenger"
				friend:PivotTo(at * CFrame.new(0, 0, 3))
				friend.Parent = workspace
				v.BackSeat:Sit(friend:FindFirstChildOfClass("Humanoid"))
				task.wait(0.4)
				friend.HumanoidRootPart.Anchored = true
				posed(friend, RideRig.KINDS.tandem.passenger, v, 0.7)
			end
		end
	end
end
-- a townsperson cycling along the cycle lane (as client/Life places them)
local templates = RS:FindFirstChild("FolkTemplates")
for _, m in (if templates then templates:GetChildren() else {}) do
	if m:GetAttribute("Role") == "cycle" then
		local c = m:Clone()
		local root = c.HumanoidRootPart
		local cf = CFrame.lookAt(Vector3.new(-236, c:GetAttribute("RideHeight"), 1.7), Vector3.new(-237, c:GetAttribute("RideHeight"), 1.7))
		root.Anchored = true
		root.CFrame = cf
		c.Name = "CyclistDemo"
		c.Parent = workspace
		local v = c.HireBike
		local vcf = cf * c:GetAttribute("RideOffset")
		for _, p in v:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame = vcf * p:GetAttribute("Rest")
			end
		end
		task.wait(0.1)
		posed(c, RideRig.KINDS.bike.rider, v, 2.2)
		break
	end
end
task.wait(0.3)
-- Greasy Gary parked outside plot 2, and the rating board on plot 1
local Rival = require(S.Rival)
local fake = { Name = "Fake", DisplayName = "Fake", Parent = game, UserId = -2 }
Rival.start({
	candidates = function()
		return {}
	end,
	plotCFrame = function()
		return World.plotCFrame(2)
	end,
	interval = function()
		return 3
	end,
	finished = function() end,
	notify = function() end,
})
Rival.visit(fake)
plots[1]:assign({ DisplayName = "Kyle", UserId = 1 })
plots[1]:setRating(4.3, "Best chips on the coast!")
task.wait(6.5)
task.wait(1)

local function hex(c)
	return string.format("%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function r2(n)
	return math.floor(n * 100 + 0.5) / 100
end

local parts = {}
local shapes = { [Enum.PartType.Ball] = "ball", [Enum.PartType.Cylinder] = "cyl", [Enum.PartType.Wedge] = "wedge", [Enum.PartType.CornerWedge] = "cwedge" }
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") and d.Transparency < 0.98 and d.Name ~= "Terrain" then
		local cf = d.CFrame
		local p = {
			n = d.Name,
			s = { r2(d.Size.X), r2(d.Size.Y), r2(d.Size.Z) },
			c = { r2(cf.X), r2(cf.Y), r2(cf.Z), r2(cf.XVector.X), r2(cf.XVector.Y), r2(cf.XVector.Z), r2(cf.YVector.X), r2(cf.YVector.Y), r2(cf.YVector.Z) },
			col = hex(d.Color),
			m = d.Material.Name,
			t = r2(d.Transparency),
		}
		if d.MaterialVariant ~= "" then
			p.mv = d.MaterialVariant
		end
		if d:IsA("Part") then
			p.sh = shapes[d.Shape]
		elseif d:IsA("WedgePart") then
			p.sh = "wedge"
		elseif d:IsA("MeshPart") then
			p.sh = "mesh"
		end
		local mesh = d:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			p.mesh = mesh.MeshType.Name
			p.ms = { r2(mesh.Scale.X), r2(mesh.Scale.Y), r2(mesh.Scale.Z) }
		end
		local tex = {}
		for _, t in d:GetChildren() do
			if (t:IsA("Texture") or t:IsA("Decal")) and t.Transparency < 0.98 then
				local id = string.match(t.Texture, "%d+")
				if id then
					local e = { t.Face.Name, id, hex(t.Color3), r2(t.Transparency) }
					if t:IsA("Texture") then
						table.insert(e, r2(t.StudsPerTileU))
						table.insert(e, r2(t.StudsPerTileV))
					end
					table.insert(tex, e)
				end
			end
		end
		if #tex > 0 then
			p.tx = tex
		end
		if d:FindFirstChildOfClass("SurfaceGui") then
			local sg = d:FindFirstChildOfClass("SurfaceGui")
			-- the top text label (styled signs put a shadow copy beneath it)
			local label = nil
			for _, l in sg:GetDescendants() do
				if l:IsA("TextLabel") and (label == nil or l.ZIndex > label.ZIndex) then
					label = l
				end
			end
			local backing = sg:FindFirstChildOfClass("Frame")
			if label and label.Text ~= "" then
				local bg = if label.BackgroundTransparency < 1
					then hex(label.BackgroundColor3)
					elseif backing and backing.BackgroundTransparency < 1 then hex(backing.BackgroundColor3)
					else nil
				local family = string.match(label.FontFace.Family, "([%w]+)%.json") or ""
				local outline = label:FindFirstChildOfClass("UIStroke")
				local fx = (if outline and outline.Transparency < 0.5 then "o" else "")
					.. (if outline and outline.Transparency >= 0.5 then "g" else "")
					.. (if label:FindFirstChildOfClass("UIGradient") then "s" else "")
					.. (if #sg:GetChildren() > 2 then "b" else "")
					.. (if label.Rotation ~= 0 then "t" else "")
				p.sg = { sg.Face.Name, label.Text, hex(label.TextColor3), bg or false, family, fx }
			end
		end
		local light = d:FindFirstChildWhichIsA("Light")
		if light and light.Enabled then
			p.li = { hex(light.Color), r2(light.Brightness), r2(light.Range) }
		end
		table.insert(parts, p)
	end
end

-- Floating check: anchored, collidable-looking parts whose bottom has empty
-- space under it, ignoring things meant to hover (lights, signs, flags...).
local floating = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local HOVER = { "Buoy", "Bunting", "Pennant", "Leaf", "Bloom", "Fountain", "Flag", "Cloud", "Gull", "Beam", "Light", "Glow", "Sign", "Wire", "Lamp", "Rope", "Sky", "Balloon", "Kite", "Bird" }
local checked = 0
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") and d.Anchored and d.Transparency < 0.5 and d.Size.Magnitude > 1.5 and checked < 6000 then
		local skip = false
		for _, w in HOVER do
			if string.find(d.Name, w) or (d.Parent and string.find(d.Parent.Name, w)) then
				skip = true
			end
		end
		if not skip and d.Position.Y > 1 then
			checked += 1
			params.FilterDescendantsInstances = { d }
			local bottom = d.Position - Vector3.new(0, d.Size.Y / 2 + 0.05, 0)
			local hit = workspace:Raycast(bottom, Vector3.new(0, -3, 0), params)
			-- also try the corners (a table on four legs has nothing under its middle)
			if not hit then
				local half = d.Size / 2
				for _, o in { Vector3.new(half.X, 0, half.Z), Vector3.new(-half.X, 0, half.Z), Vector3.new(half.X, 0, -half.Z), Vector3.new(-half.X, 0, -half.Z) } do
					hit = hit or workspace:Raycast(bottom + d.CFrame:VectorToWorldSpace(o) * 0.9, Vector3.new(0, -3, 0), params)
				end
			end
			-- and something touching its sides or top holding it up
			if not hit then
				local touching = workspace:GetPartBoundsInBox(d.CFrame, d.Size + Vector3.new(0.3, 0.3, 0.3))
				for _, t in touching do
					if t ~= d and t.Transparency < 1 then
						hit = true
						break
					end
				end
			end
			if not hit then
				table.insert(floating, d:GetFullName() .. " @ " .. tostring(Vector3.new(math.floor(d.Position.X), math.floor(d.Position.Y), math.floor(d.Position.Z))))
			end
		end
	end
end

local plotCF = {}
for i = 1, 6 do
	local cf = World.plotCFrame(i)
	plotCF[i] = { cf.X, cf.Y, cf.Z }
end

return HttpService:JSONEncode({
	lighting = {
		clock = Lighting.ClockTime,
		ambient = hex(Lighting.Ambient),
		outdoor = hex(Lighting.OutdoorAmbient),
		brightness = Lighting.Brightness,
		water = hex(workspace.Terrain.WaterColor),
	},
	plots = plotCF,
	count = #parts,
	parts = parts,
	floating = floating,
})
