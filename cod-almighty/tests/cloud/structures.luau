--!nocheck
-- Real-server check of the small buildings: you can walk up the lifeguard
-- lookout's stairs onto its balcony, in through the rock shop's door and
-- into an open beach hut; huts stand clear of each other and of the
-- lookout.
--   tools/cloud_run.sh tests/cloud/structures.luau 200

local S = game:GetService("ServerScriptService").Server
local World = require(S.World)
local Seaside = require(S.Seaside)

local out = {}
local function step(name, fn)
	local ok, err = pcall(fn)
	table.insert(out, (if ok then "OK   " else "FAIL ") .. name .. (if ok then "" else ": " .. tostring(err)))
end

World.build()
local seafront = workspace:WaitForChild("Seafront")

local params = OverlapParams.new()
params.RespectCanCollide = true
local down = RaycastParams.new()
down.RespectCanCollide = true
-- a person-sized box standing on whatever is under (x, z) near height y
local function standAt(x, y, z)
	local hit = workspace:Raycast(Vector3.new(x, y + 2, z), Vector3.new(0, -12, 0), down)
	assert(hit, string.format("nothing to stand on at (%.1f, %.1f, %.1f)", x, y, z))
	local feet = hit.Position.Y
	local box = workspace:GetPartBoundsInBox(CFrame.new(x, feet + 0.6 + 2.3, z), Vector3.new(1.6, 4.6, 1.2), params)
	local names = {}
	for _, p in box do
		if not string.find(p.Name, "Ramp") then
			table.insert(names, p.Name)
		end
	end
	assert(#names == 0, string.format("blocked at (%.1f, %.1f) by %s", x, z, table.concat(names, ",")))
	return feet
end

step("walk up the lifeguard lookout's stairs onto the balcony", function()
	local x = Seaside.LifeguardX
	local top
	for z = 50 - 4.6, 50 + 1.4, 0.5 do
		top = standAt(x + 4.35, 4, z)
	end
	assert(top > 2.5, "stairs don't reach the deck " .. top)
	for dx = 3.4, 0, -0.5 do
		standAt(x + dx, 4, 50 + 1.3)
	end
end)

step("walk in through the rock shop's door to the counter", function()
	for dx = 8, -1, -0.5 do
		standAt(336 + dx, 1, 30)
	end
end)

step("step into an open beach hut", function()
	local hut
	for _, m in seafront.BeachHuts:GetChildren() do
		if m:FindFirstChild("HutDeckchair") then
			hut = m
			break
		end
	end
	assert(hut, "no open hut")
	local base = hut:FindFirstChild("HutFloor").Position
	for dz = -6, 1, 0.5 do
		standAt(base.X, 0, base.Z + dz)
	end
end)

step("huts stand clear of each other and of the lookout", function()
	local boxes = {}
	for _, m in seafront.BeachHuts:GetChildren() do
		local cf, size = m:GetBoundingBox()
		table.insert(boxes, { cf.X - size.X / 2, cf.X + size.X / 2 })
	end
	table.sort(boxes, function(a, b)
		return a[1] < b[1]
	end)
	for i = 2, #boxes do
		assert(boxes[i][1] > boxes[i - 1][2] + 2, "huts too close near x " .. boxes[i][1])
	end
	for _, b in boxes do
		assert(b[2] < Seaside.LifeguardX - 4 or b[1] > Seaside.LifeguardX + 6, "hut against the lookout at " .. b[1])
	end
	table.insert(out, string.format("     %d huts, %d parts", #boxes, #seafront.BeachHuts:GetDescendants()))
end)

return table.concat(out, "\n")
