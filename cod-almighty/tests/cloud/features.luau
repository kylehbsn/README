--!nocheck
-- Real-server check of the newer features: fryer baskets (perfect and
-- soggy), decorating (colours change, decorations don't clash with the
-- building at any stage, resetting clears them), events (coach party
-- multiplier and coach), the boss gull's size, and the badge rules.
--   tools/cloud_run.sh tests/cloud/features.luau 200

local RS = game:GetService("ReplicatedStorage")
local S = game:GetService("ServerScriptService").Server

local Config = require(RS.Shared.Config)
local Economy = require(RS.Shared.Economy)
local Rigs = require(S.Rigs)
local World = require(S.World)
local Plot = require(S.Plot)
local Cooking = require(S.Cooking)
local Events = require(S.Events)
local Gulls = require(S.Gulls)
local Badges = require(S.Badges)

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
local plots = { Van = plotAt(1, "Van"), Kiosk = plotAt(2, "Kiosk"), Shop = plotAt(3, "Shop"), Pier = plotAt(4, "Pier") }

local cooked = {}
Cooking.start({
	canCook = function()
		return true
	end,
	cooked = function(_, quality)
		table.insert(cooked, quality)
	end,
}, function() end)
task.wait(0.5)

step("every stage has fryers with prompts", function()
	for stage, p in plots do
		local n = 0
		for body in Cooking._fryers do
			if p.model:IsAncestorOf(body) then
				assert(body:FindFirstChild("CookPrompt"), stage .. " fryer has no prompt")
				assert(body:FindFirstChild("Basket"), stage .. " fryer has no basket")
				n += 1
			end
		end
		assert(n >= 1, stage .. " has no fryers")
		table.insert(out, "     " .. stage .. ": " .. n .. " fryers")
	end
end)

step("perfect and soggy baskets", function()
	local fake = { Name = "Tester" }
	local list = {}
	for body in Cooking._fryers do
		if plots.Shop.model:IsAncestorOf(body) then
			table.insert(list, body)
		end
	end
	Cooking._tap(list[1], fake)
	task.wait(Config.Cooking.GoldenAfter + 0.5)
	Cooking._tap(list[1], fake)
	Cooking._tap(list[2], fake)
	task.wait(0.5)
	Cooking._tap(list[2], fake)
	assert(cooked[1] == "perfect", "first basket was " .. tostring(cooked[1]))
	assert(cooked[2] == "soggy", "second basket was " .. tostring(cooked[2]))
end)

local ALL = { tiles = "pink", floor = "charcoal", awning = "blue", items = {} }
for _, it in require(RS.Shared.Decor).Items do
	ALL.items[it.key] = true
end

step("colours change and decorations appear", function()
	local p = plots.Shop
	local floorBefore
	for _, d in p.building:GetDescendants() do
		if d.Name == "InsideFloor" then
			floorBefore = d.Color
		end
	end
	p:applyLook(ALL)
	local tiles, floor, stripe = 0, nil, nil
	for _, d in p.building:GetDescendants() do
		if d:IsA("Texture") and d.Name == "InnerTiles" then
			assert(d.Color3 == Color3.fromRGB(255, 205, 225), "tile colour " .. tostring(d.Color3))
			tiles += 1
		elseif d.Name == "InsideFloor" then
			floor = d.Color
		elseif d:GetAttribute("Stripe") == 0 then
			stripe = d.Color
		end
	end
	assert(tiles > 0, "no InnerTiles")
	assert(floor == Color3.fromRGB(70, 72, 80), "floor " .. tostring(floor))
	assert(stripe == Color3.fromRGB(50, 90, 180), "stripe " .. tostring(stripe))
	assert(#p.decorFolder:GetChildren() > 20, "decorations missing")
	p:applyLook(nil)
	for _, d in p.building:GetDescendants() do
		if d.Name == "InsideFloor" then
			assert(d.Color == floorBefore, "floor not restored")
		end
	end
	assert(#p.decorFolder:GetChildren() == 0, "decorations left behind")
end)

step("decorations don't clash at any stage", function()
	local params = OverlapParams.new()
	params.RespectCanCollide = false
	local problems = {}
	for stage, p in plots do
		p:applyLook(ALL)
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { p.decorFolder }
		for _, part in p.decorFolder:GetDescendants() do
			if part:IsA("BasePart") then
				for _, hit in workspace:GetPartsInPart(part, params) do
					local n = hit.Name
					if n ~= "Floor" and n ~= "PlotStrip" and n ~= "Grass" and not string.find(n, "Path") and hit.Transparency < 1 then
						problems[stage .. ": " .. part.Name .. " hits " .. n .. " (" .. hit:GetFullName():sub(-50) .. ")"] = true
					end
				end
			end
		end
		-- moving up a stage keeps the look
		p:setStage(if stage == "Van" then "Kiosk" else "Van")
		assert(#p.decorFolder:GetChildren() > 20, stage .. " lost decorations on stage change")
	end
	local list = {}
	for k in problems do
		table.insert(list, k)
	end
	table.sort(list)
	assert(#list == 0, table.concat(list, "; "))
end)

step("coach party event", function()
	Events.startSchedule({
		isRushActive = function()
			return false
		end,
		bossRaid = function()
			return nil
		end,
		length = Config.MaxPlayers * World.PlotSpacing + 120,
	})
	assert(Events.start("coach"), "coach didn't start")
	assert(Events.multiplier() == Config.Events.Coach.Multiplier, "multiplier " .. Events.multiplier())
	assert(Events.customerSpeedUp() > 1, "no speed-up")
	assert(workspace:GetAttribute("EventName") == "coach", "attribute not set")
	assert(not Events.start("sunny"), "two events at once")
	task.wait(6.5)
	local coach = workspace:FindFirstChild("Coach")
	assert(coach, "no coach")
	local pos = coach:GetPivot().Position
	assert(math.abs(pos.X) < 2 and math.abs(pos.Z + 66) < 2, "coach parked at " .. tostring(pos))
end)

step("boss gull is big", function()
	Gulls.start({
		steal = function()
			return 0
		end,
		shooed = function() end,
		isProtected = function()
			return true
		end,
	})
	local owner = { Parent = workspace, UserId = 1, DisplayName = "Test" }
	Gulls.raid(owner, plots.Van, "Van", true)
	task.wait(Config.Gulls.WarningSeconds + 1)
	local boss
	for _, m in workspace.Gulls:GetChildren() do
		if m:GetAttribute("Boss") then
			boss = m
		end
	end
	assert(boss, "no boss gull")
	assert(boss.Body.Size.Z > 6, "boss body " .. tostring(boss.Body.Size))
end)

step("badge rules", function()
	local s = Economy.newState()
	assert(Badges.earned("welcome", s) and not Badges.earned("kiosk", s), "fresh")
	s.stats.perfectFries = 25
	s.stats.likes = 10
	s.totalEarned = 1e6
	s.branches = 1
	for _, k in { "perfect", "liked", "millionaire", "branch", "kiosk", "shop" } do
		assert(Badges.earned(k, s), k)
	end
end)

return table.concat(out, "\n")
