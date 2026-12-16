--!strict
-- One player's plot: the rusty van, the till, the upgrade buttons and the
-- props for whatever they have bought. Plot space: van in the middle,
-- serving hatch facing +Z (the promenade and the sea).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Build = require(script.Parent.Build)
local World = require(script.Parent.World)
local UpgradeVisuals = require(script.Parent.UpgradeVisuals)

local Plot = {}
Plot.__index = Plot

export type Plot = typeof(setmetatable(
	{} :: {
		index: number,
		cf: CFrame,
		model: Model,
		owner: Player?,
		upgradesFolder: Folder,
		built: { [string]: Folder },
		slots: { BasePart },
		slotLabels: { TextLabel },
		tillPad: BasePart,
		tillLabel: TextLabel,
		ownerLabel: TextLabel,
		menuLabel: TextLabel,
		onButton: ((Player, string) -> ())?,
		onTill: ((Player) -> ())?,
	},
	Plot
))

local BUTTON_X = { -12, 0, 12 }
local BUTTON_Z = -10

function Plot.at(self: Plot, x: number, y: number, z: number): CFrame
	return self.cf * CFrame.new(x, y, z)
end

-- Ground points (world space) customers walk between.
function Plot.point(self: Plot, x: number, z: number): Vector3
	return (self.cf * CFrame.new(x, 0, z)).Position
end

local function playerFromHit(hit: BasePart): Player?
	local character = hit:FindFirstAncestorOfClass("Model")
	if not character then
		return nil
	end
	return Players:GetPlayerFromCharacter(character)
end

local function buildVan(self: Plot, parent: Instance)
	local cream = Build.rgb(Config.Colours.VanCream)
	local rust = Build.rgb(Config.Colours.VanRust)
	local function at(x, y, z)
		return self:at(x, y, z)
	end
	Build.part(parent, { Name = "VanBody", Size = Vector3.new(14, 7, 7), CFrame = at(0, 4.5, 4), Color = cream })
	Build.part(parent, {
		Name = "VanRoof",
		Size = Vector3.new(14.4, 0.5, 7.4),
		CFrame = at(0, 8.25, 4),
		Color = Color3.fromRGB(120, 200, 220),
	})
	Build.part(parent, {
		Name = "VanCab",
		Size = Vector3.new(3, 5, 6.6),
		CFrame = at(8.5, 3.5, 4),
		Color = Color3.fromRGB(120, 200, 220),
	})
	Build.part(parent, {
		Name = "Windscreen",
		Size = Vector3.new(0.2, 2, 5.6),
		CFrame = at(10.05, 4.5, 4),
		Color = Color3.fromRGB(170, 220, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.3,
	})
	for _, w in { { -4.5, 0.4 }, { -4.5, 7.6 }, { 7.5, 0.4 }, { 7.5, 7.6 } } do
		Build.part(parent, {
			Name = "Wheel",
			shape = "Cylinder",
			Size = Vector3.new(0.8, 2.2, 2.2),
			CFrame = at(w[1], 1.1, w[2]) * CFrame.Angles(0, math.pi / 2, 0),
			Color = Color3.fromRGB(40, 40, 40),
		})
	end
	-- rust patches, because it has seen things
	for _, r in { { -5.5, 2.2, 1.2 }, { 5, 6.8, 0.8 }, { -2, 1.6, 0.9 }, { 4.5, 2, 1.3 } } do
		Build.part(parent, {
			Name = "Rust",
			Size = Vector3.new(r[3] * 1.6, r[3], 0.1),
			CFrame = at(r[1], r[2], 7.55),
			Color = rust,
		})
	end
	Build.part(parent, {
		Name = "Hatch",
		Size = Vector3.new(8, 3.5, 0.1),
		CFrame = at(0, 5, 7.55),
		Color = Color3.fromRGB(60, 45, 40),
	})
	Build.part(parent, {
		Name = "Awning",
		Size = Vector3.new(9, 0.3, 2.4),
		CFrame = at(0, 7.2, 8.6) * CFrame.Angles(math.rad(-15), 0, 0),
		Color = Color3.fromRGB(230, 70, 70),
	})
	Build.part(parent, {
		Name = "Counter",
		Size = Vector3.new(8, 0.3, 2),
		CFrame = at(0, 3.9, 8.5),
		Color = Color3.fromRGB(170, 120, 70),
	})
end

function Plot.new(index: number): Plot
	local cf = World.plotCFrame(index)
	local model = Instance.new("Model")
	model.Name = "Plot" .. index

	local self = setmetatable({
		index = index,
		cf = cf,
		model = model,
		owner = nil,
		built = {},
		slots = {},
		slotLabels = {},
	}, Plot) :: any

	Build.part(model, {
		Name = "Floor",
		Size = Vector3.new(World.PlotSize.X, 0.2, World.PlotSize.Z),
		CFrame = cf * CFrame.new(0, 0.1, 0),
		Color = Build.rgb(Config.Colours.Plot),
		Material = Enum.Material.Grass,
	})
	buildVan(self, model)

	-- A-board menu
	local menu = Build.part(model, {
		Name = "MenuBoard",
		Size = Vector3.new(3.2, 4, 0.3),
		CFrame = self:at(-5.5, 2, 13) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(30, 30, 30),
	})
	self.menuLabel = Build.label(menu, Enum.NormalId.Front, "MENU\nChips", Color3.new(1, 1, 1))

	-- Till and the golden collect pad
	Build.part(model, {
		Name = "TillStand",
		Size = Vector3.new(4, 3, 2),
		CFrame = self:at(15, 1.5, 7.5),
		Color = Color3.fromRGB(170, 120, 70),
	})
	Build.part(model, {
		Name = "Till",
		Size = Vector3.new(2.4, 1.4, 1.6),
		CFrame = self:at(15, 3.7, 7.5),
		Color = Build.rgb(Config.Colours.Till),
	})
	local pad = Build.part(model, {
		Name = "TillPad",
		Size = Vector3.new(5, 0.3, 4),
		CFrame = self:at(15, 0.25, 11),
		Color = Build.rgb(Config.Colours.Till),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	self.tillPad = pad
	self.tillLabel = Build.billboard(pad, "Till: £0", 6, 9, 2.6)
	local lastTill: { [Player]: number } = {}
	pad.Touched:Connect(function(hit)
		local player = playerFromHit(hit)
		if not player or player ~= self.owner or not self.onTill then
			return
		end
		if (hit.Position - pad.Position).Magnitude > Config.Touch.MaxTouchDistance then
			return
		end
		local now = os.clock()
		if (lastTill[player] or 0) + Config.Touch.TillCooldown > now then
			return
		end
		lastTill[player] = now
		self.onTill(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastTill[p] = nil
	end)

	-- Upgrade buttons: three pads reused for whatever is next
	local lastPress: { [Player]: number } = {}
	for i, x in BUTTON_X do
		local slot = Build.part(model, {
			Name = "Button" .. i,
			Size = Vector3.new(6, 0.4, 6),
			CFrame = self:at(x, 0.3, BUTTON_Z),
			Color = Build.rgb(Config.Colours.ButtonAfford),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Transparency = 1,
			CanTouch = false,
		})
		local label = Build.billboard(slot, "", 4.5, 9, 3)
		local labelGui = label.Parent :: BillboardGui
		labelGui.Enabled = false
		self.slots[i] = slot
		self.slotLabels[i] = label
		slot.Touched:Connect(function(hit)
			local player = playerFromHit(hit)
			if not player or player ~= self.owner or not self.onButton then
				return
			end
			if (hit.Position - slot.Position).Magnitude > Config.Touch.MaxTouchDistance then
				return
			end
			local id = slot:GetAttribute("UpgradeId")
			if type(id) ~= "string" then
				return
			end
			local now = os.clock()
			if (lastPress[player] or 0) + Config.Touch.ButtonCooldown > now then
				return
			end
			lastPress[player] = now
			self.onButton(player, id)
		end)
	end
	Players.PlayerRemoving:Connect(function(p)
		lastPress[p] = nil
	end)

	-- Owner sign at the entrance
	local post = Build.part(model, {
		Name = "OwnerSign",
		Size = Vector3.new(8, 2.4, 0.4),
		CFrame = self:at(-17, 5, 19) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(255, 255, 255),
	})
	Build.part(model, {
		Name = "OwnerPost",
		Size = Vector3.new(0.5, 4, 0.5),
		CFrame = self:at(-17, 2, 19),
		Color = Color3.fromRGB(40, 150, 140),
	})
	self.ownerLabel = Build.label(post, Enum.NormalId.Front, "Free plot", Color3.fromRGB(30, 90, 170))

	local upgrades = Instance.new("Folder")
	upgrades.Name = "Upgrades"
	upgrades.Parent = model
	self.upgradesFolder = upgrades

	model.Parent = workspace
	return self
end

-- True if the player's character is standing on the till pad. Used so that
-- standing still on the pad keeps collecting (Touched only fires once).
function Plot.isStandingOnTill(self: Plot, player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local offset = self.tillPad.CFrame:PointToObjectSpace(root.Position)
	local half = self.tillPad.Size / 2
	return math.abs(offset.X) <= half.X + 1 and math.abs(offset.Z) <= half.Z + 1 and offset.Y < 6
end

-- Where the owner appears when they spawn.
function Plot.spawnCFrame(self: Plot): CFrame
	return self:at(6, 4, 16) * CFrame.Angles(0, 0, 0)
end

function Plot.assign(self: Plot, player: Player)
	self.owner = player
	self.ownerLabel.Text = player.DisplayName .. "'s Chippy"
	self.model:SetAttribute("OwnerUserId", player.UserId)
end

-- Clear everything the last owner bought so the plot is fresh.
function Plot.release(self: Plot)
	self.owner = nil
	self.ownerLabel.Text = "Free plot"
	self.model:SetAttribute("OwnerUserId", nil)
	for id, folder in self.built do
		folder:Destroy()
		self.built[id] = nil
	end
	for i, slot in self.slots do
		slot:SetAttribute("UpgradeId", nil)
		slot.Transparency = 1
		slot.CanTouch = false
		local label = self.slotLabels[i];
		(label.Parent :: BillboardGui).Enabled = false
	end
	self.tillLabel.Text = "Till: £0"
	self.menuLabel.Text = "MENU\nChips"
end

-- Returns the ids that were newly built (so the caller can celebrate).
function Plot.refresh(self: Plot, state: Economy.State): { string }
	local fresh = {}
	-- props for owned upgrades
	local menu = { "MENU", "Chips" }
	for i, u in Config.Upgrades do
		if state.owned[u.id] then
			if not self.built[u.id] then
				self.built[u.id] = UpgradeVisuals.build(self.upgradesFolder, self.cf, u.id, u.name, i)
				table.insert(fresh, u.id)
			end
			if u.kind == "menu" then
				table.insert(menu, u.name)
			end
		end
	end
	self.menuLabel.Text = table.concat(menu, "\n")
	self:refreshButtons(state)
	self:refreshTill(state)
	return fresh
end

function Plot.refreshButtons(self: Plot, state: Economy.State)
	local available = Economy.available(state)
	for i, slot in self.slots do
		local u = available[i]
		local label = self.slotLabels[i]
		local gui = label.Parent :: BillboardGui
		if u then
			local canAfford = state.cash >= u.cost
			slot:SetAttribute("UpgradeId", u.id)
			slot.Transparency = 0.15
			slot.CanTouch = true
			slot.Color = Build.rgb(if canAfford then Config.Colours.ButtonAfford else Config.Colours.ButtonTooDear)
			label.Text = u.name .. "\n" .. Economy.formatCash(u.cost)
			gui.Enabled = true
		else
			slot:SetAttribute("UpgradeId", nil)
			slot.Transparency = 1
			slot.CanTouch = false
			gui.Enabled = false
		end
	end
end

function Plot.refreshTill(self: Plot, state: Economy.State)
	self.tillLabel.Text = "Till: " .. Economy.formatCash(state.till) .. "\nStep here to collect"
end

return Plot
