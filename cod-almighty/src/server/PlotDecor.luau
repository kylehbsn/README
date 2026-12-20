--!strict
-- Shows a plot's chosen look: recolours the kitchen tiles, the inside floor
-- and the awning, and puts out the decorations the owner switched on.
-- Decorations sit in free corners of the plot that no stage or upgrade uses
-- (clear of the queue, till, buttons, benches and statue).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Decor = require(ReplicatedStorage.Shared.Decor)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Build = require(script.Parent.Build)

local PlotDecor = {}

type At = (x: number, y: number, z: number) -> CFrame

local WHITE = Color3.new(1, 1, 1)

local function colourOf(slot: string, key: string): Color3?
	if key == "classic" then
		return nil -- keep the building's own colour
	end
	local o = Decor.option(slot, key)
	return if o then Build.rgb(o.colour) else nil
end

local function bit(folder: Instance, props: Build.PartProps): BasePart
	if props.CanCollide == nil then
		props.CanCollide = false
	end
	return Build.part(folder, props)
end

local builders: { [string]: (Folder, At) -> () } = {
	planters = function(f, at)
		-- a long flower bed along the left fence
		bit(f, { Name = "Bed", Size = Vector3.new(2.4, 1.2, 10), CFrame = at(-22, 0.6, -1), Color = Color3.fromRGB(150, 100, 60), Material = Enum.Material.WoodPlanks, CanCollide = true })
		bit(f, { Name = "Soil", Size = Vector3.new(2, 0.2, 9.6), CFrame = at(-22, 1.25, -1), Color = Color3.fromRGB(90, 60, 40), Material = Enum.Material.Ground })
		local colours = { Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 210, 60), Color3.fromRGB(150, 110, 255), Color3.fromRGB(255, 255, 255) }
		for i = 0, 8 do
			local z = -5.2 + i * 1.05
			bit(f, { Name = "Stem", Size = Vector3.new(0.15, 1, 0.15), CFrame = at(-22 + (i % 2) * 0.5 - 0.25, 1.8, z), Color = Color3.fromRGB(70, 150, 60) })
			bit(f, { Name = "Flower", shape = "Ball", Size = Vector3.new(0.8, 0.8, 0.8), CFrame = at(-22 + (i % 2) * 0.5 - 0.25, 2.4, z), Color = colours[i % #colours + 1] })
		end
	end,
	flag = function(f, at)
		bit(f, { Name = "FlagPole", Size = Vector3.new(0.4, 14, 0.4), CFrame = at(-21.5, 7, 9.5), Color = WHITE, Material = Enum.Material.Metal, CanCollide = true })
		bit(f, { Name = "PoleTop", shape = "Ball", Size = Vector3.new(0.8, 0.8, 0.8), CFrame = at(-21.5, 14.2, 9.5), Color = Color3.fromRGB(255, 200, 40), Material = Enum.Material.Metal })
		local flag = bit(f, { Name = "Flag", Size = Vector3.new(4, 2.6, 0.1), CFrame = at(-19.3, 12.4, 9.5), Color = Color3.fromRGB(40, 120, 200) })
		local label = Build.label(flag, Enum.NormalId.Back, "><>", Color3.fromRGB(255, 220, 80))
		label.Font = Enum.Font.FredokaOne
	end,
	lobsterpots = function(f, at)
		local wood = Color3.fromRGB(160, 110, 65)
		for i, p in { { -20, 0, -16 }, { -17.6, 0, -16.5 }, { -18.8, 1, -16.2 } } do
			local cf = at(p[1], 0.9 + p[2] * 1.8, p[3]) * CFrame.Angles(0, math.rad(i * 25), 0)
			bit(f, { Name = "PotBase", Size = Vector3.new(2.2, 0.2, 1.6), CFrame = cf * CFrame.new(0, -0.8, 0), Color = wood, Material = Enum.Material.Wood, CanCollide = true })
			bit(f, { Name = "PotNet", shape = "Cylinder", Size = Vector3.new(2.2, 1.6, 1.6), CFrame = cf, Color = Color3.fromRGB(60, 90, 120), Transparency = 0.35, Material = Enum.Material.Fabric })
		end
		bit(f, { Name = "Buoy", shape = "Ball", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = at(-16.5, 0.6, -14.8), Color = Color3.fromRGB(255, 120, 40) })
		bit(f, { Name = "Rope", shape = "Cylinder", Size = Vector3.new(0.3, 1.6, 1.6), CFrame = at(-21.5, 0.15, -14.5) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(220, 200, 150) })
	end,
	surfboard = function(f, at)
		local board = bit(f, {
			Name = "Surfboard",
			Size = Vector3.new(0.3, 7, 2),
			CFrame = at(22.9, 3.3, -9) * CFrame.Angles(0, 0, math.rad(-10)),
			Color = Color3.fromRGB(80, 200, 230),
			Material = Enum.Material.SmoothPlastic,
		})
		bit(f, { Name = "BoardStripe", Size = Vector3.new(0.32, 7.02, 0.4), CFrame = board.CFrame, Color = Color3.fromRGB(255, 120, 60) })
		bit(f, { Name = "Fin", Size = Vector3.new(0.6, 0.6, 0.1), CFrame = board.CFrame * CFrame.new(-0.4, -3, 0), Color = Color3.fromRGB(40, 40, 50) })
	end,
	scooter = function(f, at)
		local red = Color3.fromRGB(220, 50, 50)
		local base = at(-20, 0, -9)
		bit(f, { Name = "Deck", Size = Vector3.new(1.4, 0.5, 4), CFrame = base * CFrame.new(0, 1, 0), Color = red, CanCollide = true })
		for _, z in { -1.6, 1.6 } do
			bit(f, { Name = "Wheel", shape = "Cylinder", Size = Vector3.new(0.5, 1.4, 1.4), CFrame = base * CFrame.new(0, 0.7, z), Color = Color3.fromRGB(30, 30, 30), Material = Enum.Material.Rubber })
		end
		bit(f, { Name = "Seat", Size = Vector3.new(1.2, 0.4, 1.8), CFrame = base * CFrame.new(0, 1.9, 0.6), Color = Color3.fromRGB(40, 40, 45) })
		bit(f, { Name = "Stem", Size = Vector3.new(0.3, 2.4, 0.3), CFrame = base * CFrame.new(0, 2.2, -1.6), Color = Color3.fromRGB(190, 195, 200), Material = Enum.Material.Metal })
		bit(f, { Name = "Bars", Size = Vector3.new(2, 0.25, 0.25), CFrame = base * CFrame.new(0, 3.4, -1.6), Color = Color3.fromRGB(40, 40, 45) })
		local box = bit(f, { Name = "ChipBox", Size = Vector3.new(1.6, 1.4, 1.4), CFrame = base * CFrame.new(0, 2.6, 1.9), Color = Color3.fromRGB(255, 200, 40) })
		Build.label(box, Enum.NormalId.Back, "CHIPS", Color3.fromRGB(200, 40, 40))
	end,
}

-- Recolour the building and rebuild the decorations folder.
function PlotDecor.apply(model: Model, building: Instance?, at: At, look: Economy.Look, existing: Folder?): Folder
	if building then
		local tiles = colourOf("tiles", look.tiles) or Color3.fromRGB(245, 248, 250)
		local floor = colourOf("floor", look.floor)
		local awning = colourOf("awning", look.awning)
		for _, d in building:GetDescendants() do
			if d:IsA("Texture") and d.Name == "InnerTiles" then
				d.Color3 = tiles
			elseif d:IsA("BasePart") and (d.Name == "InsideFloor" or d:GetAttribute("Stripe") ~= nil) then
				-- remember the building's own colour the first time we touch it
				if d:GetAttribute("ClassicColour") == nil then
					d:SetAttribute("ClassicColour", d.Color)
				end
				local classic = d:GetAttribute("ClassicColour") :: Color3
				if d.Name == "InsideFloor" then
					d.Color = floor or classic
				elseif awning then
					d.Color = if d:GetAttribute("Stripe") == 0 then awning else WHITE
				else
					d.Color = classic
				end
			end
		end
	end
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Decor"
	for _, it in Decor.Items do
		local build = builders[it.key]
		if look.items[it.key] and build then
			build(folder, at)
		end
	end
	folder.Parent = model
	return folder
end

return PlotDecor
