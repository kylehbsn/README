--!strict
-- One player's plot: the rusty van, the till, the upgrade buttons and the
-- props for whatever they have bought. Plot space: van in the middle,
-- serving hatch facing +Z (the promenade and the sea).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Images = require(ReplicatedStorage.Shared.Images)
local Build = require(script.Parent.Build)
local World = require(script.Parent.World)
local UpgradeVisuals = require(script.Parent.UpgradeVisuals)
local Buildings = require(script.Parent.Buildings)
local PlotDecor = require(script.Parent.PlotDecor)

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
		building: Folder?,
		builtStage: string?,
		extras: Folder?,
		trayChips: { BasePart },
		golden: boolean,
		bodyguard: boolean,
		slots: { BasePart },
		slotLabels: { TextLabel },
		slotIcons: { ImageLabel },
		tillPad: BasePart,
		tillLabel: TextLabel,
		ownerLabel: TextLabel,
		ratingLabel: TextLabel,
		reviewLabel: TextLabel,
		menuLabel: TextLabel,
		onButton: ((Player, string) -> ())?,
		onTill: ((Player) -> ())?,
		onLike: ((Player) -> ())?,
		likePrompt: ProximityPrompt,
		decorFolder: Folder?,
		seaGate: BasePart,
		look: Economy.Look?,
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
		slotIcons = {},
		trayChips = {},
		golden = false,
		bodyguard = false,
	}, Plot) :: any

	local floor = Build.part(model, {
		Name = "Floor",
		Size = Vector3.new(World.PlotSize.X, 0.2, World.PlotSize.Z),
		CFrame = cf * CFrame.new(0, 0.1, 0),
		Color = Build.rgb(Config.Colours.Plot),
		Material = Enum.Material.Grass,
	})
	-- a mown lawn: grass blades, plus faint stripes from the mower
	Build.texture(floor, "grass", 8, 8, { Enum.NormalId.Top }, Color3.fromRGB(200, 235, 170))
	for i = -3, 3, 2 do
		Build.part(model, {
			Name = "MowStripe",
			Size = Vector3.new(World.PlotSize.X / 8, 0.02, World.PlotSize.Z - 1),
			CFrame = cf * CFrame.new(i * World.PlotSize.X / 8, 0.21, 0),
			Color = Color3.fromRGB(150, 200, 115),
			Material = Enum.Material.Grass,
			Transparency = 0.7,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
		})
	end

	-- Paved path from the promenade to the serving hatch, for the queue
	local path = Build.part(model, {
		Name = "Path",
		Size = Vector3.new(7, 0.2, 12),
		CFrame = cf * CFrame.new(0, 0.15, 14),
		Color = Color3.fromRGB(215, 205, 185),
		Material = Enum.Material.Pavement,
		CanCollide = false,
	})
	Build.texture(path, "paving", 4, 4, { Enum.NormalId.Top })
	-- White picket fence down the sides and across the back
	local fenceWhite = Color3.fromRGB(250, 250, 245)
	local half = World.PlotSize / 2
	local function fenceRun(from: Vector3, to: Vector3)
		local dir = to - from
		local len = dir.Magnitude
		local mid = from:Lerp(to, 0.5)
		for _, y in { 1.2, 2.4 } do
			Build.part(model, {
				Name = "FenceRail",
				Size = Vector3.new(0.25, 0.3, len),
				CFrame = cf * CFrame.lookAt(mid + Vector3.new(0, y, 0), to + Vector3.new(0, y, 0)),
				Color = fenceWhite,
				Material = Enum.Material.Wood,
			})
		end
		local posts = math.floor(len / 2)
		for i = 0, posts do
			local p = from:Lerp(to, i / posts)
			Build.part(model, {
				Name = "Picket",
				Size = Vector3.new(0.4, 3, 0.3),
				CFrame = cf * CFrame.new(p + Vector3.new(0, 1.5, 0)),
				Color = fenceWhite,
				Material = Enum.Material.Wood,
			})
		end
	end
	fenceRun(Vector3.new(-half.X + 0.3, 0, -half.Z + 0.3), Vector3.new(half.X - 0.3, 0, -half.Z + 0.3))
	fenceRun(Vector3.new(-half.X + 0.3, 0, -half.Z + 0.3), Vector3.new(-half.X + 0.3, 0, half.Z - 6))
	fenceRun(Vector3.new(half.X - 0.3, 0, -half.Z + 0.3), Vector3.new(half.X - 0.3, 0, half.Z - 6))

	-- A-board menu
	local menu = Build.part(model, {
		Name = "MenuBoard",
		Size = Vector3.new(3.2, 4, 0.3),
		CFrame = self:at(-5.5, 2, 13) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(30, 30, 30),
		Material = Enum.Material.Slate,
	})
	-- chalk on a real-looking blackboard
	Build.decal(menu, "chalkboard", Enum.NormalId.Front)
	self.menuLabel = Build.label(menu, Enum.NormalId.Front, "MENU\nChips", Color3.fromRGB(245, 245, 235))
	self.menuLabel.Font = Enum.Font.PermanentMarker
	local menuPad = Instance.new("UIPadding")
	menuPad.PaddingTop = UDim.new(0.08, 0)
	menuPad.PaddingBottom = UDim.new(0.08, 0)
	menuPad.PaddingLeft = UDim.new(0.1, 0)
	menuPad.PaddingRight = UDim.new(0.1, 0)
	menuPad.Parent = self.menuLabel

	-- Till: a panelled wooden counter with a stone worktop, and on it a
	-- proper cash register (drawer, sloped keypad, customer display),
	-- a receipt printer, a card reader and a tip jar.
	local gold = Build.rgb(Config.Colours.Till)
	local dark = Color3.fromRGB(35, 35, 40)
	local function till(name: string, size: Vector3, place: CFrame, colour: Color3, material: Enum.Material?, extra: { [string]: any }?): BasePart
		local props: { [string]: any } = { Name = name, Size = size, CFrame = place, Color = colour, Material = material or Enum.Material.SmoothPlastic }
		for k, v in extra or {} do
			props[k] = v
		end
		return Build.part(model, props :: any)
	end
	local function tat(x: number, y: number, z: number): CFrame
		-- (x 17: clear of the shop's corner pillar and drainpipe at every stage)
		return self:at(17 + x, y, 7.5 + z)
	end
	local stand = till("TillStand", Vector3.new(4.4, 2.8, 2.2), tat(0, 1.5, 0), Color3.fromRGB(150, 100, 60), Enum.Material.WoodPlanks)
	Build.texture(stand, "planks", 4, 4)
	till("TillPlinth", Vector3.new(4.2, 0.3, 2.0), tat(0, 0.15, 0.05), dark, Enum.Material.Wood)
	-- raised panels on the customer side (+Z)
	for _, x in { -1.05, 1.05 } do
		till("TillPanel", Vector3.new(1.7, 1.8, 0.08), tat(x, 1.6, 1.12), Color3.fromRGB(165, 112, 68), Enum.Material.Wood)
		till("TillPanelEdge", Vector3.new(1.9, 2.0, 0.05), tat(x, 1.6, 1.1), Color3.fromRGB(120, 80, 45), Enum.Material.Wood)
	end
	till("Worktop", Vector3.new(4.8, 0.2, 2.6), tat(0, 3.0, 0), Color3.fromRGB(70, 72, 78), Enum.Material.Granite)
	-- the register: a gold enamelled drawer base...
	till("Till", Vector3.new(2.4, 0.55, 1.7), tat(-0.5, 3.38, 0), gold, Enum.Material.Metal)
	till("TillDrawer", Vector3.new(2.1, 0.4, 0.05), tat(-0.5, 3.36, 0.87), gold:Lerp(Color3.new(1, 1, 1), 0.25), Enum.Material.Metal)
	till("DrawerHandle", Vector3.new(0.8, 0.08, 0.08), tat(-0.5, 3.4, 0.92), Color3.fromRGB(210, 210, 215), Enum.Material.Metal)
	till("DrawerLock", Vector3.new(0.1, 0.1, 0.05), tat(0.4, 3.45, 0.9), dark, Enum.Material.Metal, { shape = "Cylinder" })
	-- ...a sloped keypad housing facing the owner (-Z)...
	till("TillKeys", Vector3.new(2.2, 0.45, 1.1), tat(-0.5, 3.88, -0.25), dark, Enum.Material.SmoothPlastic, { shape = "Wedge" })
	for row = 0, 2 do
		for col = 0, 3 do
			local key = till("TillKey", Vector3.new(0.3, 0.08, 0.22), tat(-1.2 + col * 0.45, 3.78 + row * 0.11, -0.6 + row * 0.27) * CFrame.Angles(math.rad(-22), 0, 0), if col == 3 then Color3.fromRGB(220, 70, 60) else Color3.fromRGB(235, 232, 220))
			key.CanCollide = false
		end
	end
	-- ...and the display on a short post, readable from both sides
	till("DisplayPost", Vector3.new(0.14, 0.7, 0.14), tat(0.55, 3.95, 0.35), dark, Enum.Material.Metal)
	till("TillDisplay", Vector3.new(1.2, 0.5, 0.14), tat(0.55, 4.45, 0.35), dark, Enum.Material.SmoothPlastic)
	till("TillScreen", Vector3.new(1.05, 0.36, 0.02), tat(0.55, 4.45, 0.43), Color3.fromRGB(120, 230, 160), Enum.Material.Neon, { CanCollide = false })
	-- receipt printer with a curl of paper
	till("Printer", Vector3.new(0.7, 0.4, 0.8), tat(1.6, 3.3, -0.3), Color3.fromRGB(225, 225, 228), Enum.Material.SmoothPlastic)
	till("Receipt", Vector3.new(0.45, 0.4, 0.02), tat(1.6, 3.58, 0.05) * CFrame.Angles(math.rad(-25), 0, 0), Color3.fromRGB(250, 250, 245), Enum.Material.SmoothPlastic, { CanCollide = false })
	-- card reader on a little cradle, facing the customer
	till("CardCradle", Vector3.new(0.5, 0.15, 0.5), tat(1.6, 3.18, 0.75), dark, Enum.Material.SmoothPlastic)
	till("CardReader", Vector3.new(0.4, 0.7, 0.12), tat(1.6, 3.55, 0.8) * CFrame.Angles(math.rad(-15), 0, 0), Color3.fromRGB(40, 45, 55), Enum.Material.SmoothPlastic)
	till("CardScreen", Vector3.new(0.3, 0.22, 0.02), tat(1.6, 3.7, 0.87) * CFrame.Angles(math.rad(-15), 0, 0), Color3.fromRGB(110, 180, 255), Enum.Material.Neon, { CanCollide = false })
	-- tip jar with a few coins
	till("TipJar", Vector3.new(0.6, 0.45, 0.45), tat(-1.95, 3.4, 0.7) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(225, 240, 245), Enum.Material.Glass, { shape = "Cylinder", Transparency = 0.5 })
	till("TipCoins", Vector3.new(0.2, 0.38, 0.38), tat(-1.95, 3.2, 0.7) * CFrame.Angles(0, 0, math.pi / 2), gold, Enum.Material.Metal, { shape = "Cylinder" })
	-- collect mat: a dark rubber surround with the glowing golden pad inside
	till("TillMat", Vector3.new(5.6, 0.2, 4.6), self:at(17, 0.15, 11), Color3.fromRGB(45, 42, 40), Enum.Material.Rubber, { CanCollide = false })
	local pad = Build.part(model, {
		Name = "TillPad",
		Size = Vector3.new(4.8, 0.3, 3.8),
		CFrame = self:at(17, 0.25, 11),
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
		local label = Build.billboard(slot, "", 4.5, 11, 3)
		local labelGui = label.Parent :: BillboardGui
		labelGui.Enabled = false
		-- a picture of the upgrade on the left, the name and price on the right
		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.fromScale(0.27, 1)
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Parent = labelGui
		self.slots[i] = slot
		self.slotLabels[i] = label
		self.slotIcons[i] = icon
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
	-- the star rating hangs under the name, with the latest review below it
	local starBoard = Build.part(model, {
		Name = "RatingBoard",
		Size = Vector3.new(6.4, 1.1, 0.25),
		CFrame = self:at(-17, 3.05, 19.2) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(25, 60, 55),
		Material = Enum.Material.Wood,
	})
	self.ratingLabel = Build.label(starBoard, Enum.NormalId.Front, "", Color3.fromRGB(255, 205, 60))
	self.ratingLabel.Font = Enum.Font.GothamBlack
	local card = Build.part(model, {
		Name = "ReviewCard",
		Size = Vector3.new(6.4, 0.9, 0.2),
		CFrame = self:at(-17, 1.95, 19.2) * CFrame.Angles(0, math.pi, 0),
		Color = Color3.fromRGB(250, 246, 235),
		Material = Enum.Material.SmoothPlastic,
	})
	self.reviewLabel = Build.label(card, Enum.NormalId.Front, "", Color3.fromRGB(60, 60, 70))
	self.reviewLabel.Font = Enum.Font.GothamMedium
	for _, x in { -19.8, -14.2 } do
		Build.part(model, { Name = "RatingChain", Size = Vector3.new(0.08, 0.25, 0.08), CFrame = self:at(x, 2.47, 19.2), Color = Color3.fromRGB(150, 150, 155), Material = Enum.Material.Metal })
	end
	-- other players like this chippy here (the client hides it from the owner)
	local like = Instance.new("ProximityPrompt")
	like.Name = "LikePrompt"
	like.ActionText = "Like ♥"
	like.ObjectText = "Chippy"
	like.HoldDuration = 0
	like.MaxActivationDistance = Config.Likes.PromptDistance
	like.RequiresLineOfSight = false
	like.KeyboardKeyCode = Enum.KeyCode.F
	like.GamepadKeyCode = Enum.KeyCode.ButtonY
	like.Enabled = false
	like:SetAttribute("PromptKind", "like")
	like.Parent = post
	self.likePrompt = like
	like.Triggered:Connect(function(player: Player)
		local handler: ((Player) -> ())? = (self :: any).onLike
		if self.owner and handler then
			handler(player)
		end
	end)

	-- fills this plot's gap in the sea wall until the plot has a pier (the
	-- low part stays, so nobody walks into the sea under the pier)
	do
		local P = Buildings.Pier
		local cx, w = (P.x0 + P.x1) / 2, P.x1 - P.x0
		Build.part(model, { Name = "SeaGateLow", Size = Vector3.new(w, 7.4, 1), CFrame = cf * CFrame.new(cx, -0.3, P.shoreZ), Transparency = 1, CanQuery = false })
		self.seaGate = Build.part(model, { Name = "SeaGate", Size = Vector3.new(w, 14.6, 1), CFrame = cf * CFrame.new(cx, 10.7, P.shoreZ), Transparency = 1, CanQuery = false })
	end

	local upgrades = Instance.new("Folder")
	upgrades.Name = "Upgrades"
	upgrades.Parent = model
	self.upgradesFolder = upgrades
	self:setStage("Van")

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
	self.likePrompt.ObjectText = player.DisplayName .. "'s Chippy"
	self.likePrompt.Enabled = true
end

-- Show the owner's likes on their sign.
function Plot.setLikes(self: Plot, likes: number)
	if self.owner then
		self.ownerLabel.Text = self.owner.DisplayName .. "'s Chippy" .. (if likes > 0 then "  ♥" .. likes else "")
	end
end

-- Show the star rating (1..5) and, if given, a customer's latest review.
function Plot.setRating(self: Plot, rating: number, review: string?)
	if not self.owner then
		return
	end
	local whole = math.clamp(math.floor(rating + 0.5), 1, 5)
	self.ratingLabel.Text = string.rep("★", whole) .. string.rep("☆", 5 - whole) .. string.format("  %.1f", rating)
	if review then
		self.reviewLabel.Text = "“" .. review .. "”"
	end
end

-- Clear everything the last owner bought so the plot is fresh.
function Plot.release(self: Plot)
	self.owner = nil
	self.ownerLabel.Text = "Free plot"
	self.ratingLabel.Text = ""
	self.reviewLabel.Text = ""
	self.likePrompt.Enabled = false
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
	self:setPasses(false, false)
	self:setStage("Van")
	self:applyLook(nil) -- back to the plain colours, no decorations
end

-- Swap the main building. All upgrade props are rebuilt to fit it.
function Plot.setStage(self: Plot, stage: string)
	if self.builtStage == stage then
		return
	end
	if self.building then
		self.building:Destroy()
	end
	for id, folder in self.built do
		folder:Destroy()
		self.built[id] = nil
	end
	self.building = Buildings.build(self.model, function(x, y, z)
		return self:at(x, y, z)
	end, stage)
	self.builtStage = stage
	self.seaGate.CanCollide = stage ~= "Pier"
	self:buildTray()
	self:buildExtras()
	if self.look then
		self:applyLook(self.look)
	end
end

-- Paint the chippy in the owner's chosen colours and put out decorations.
function Plot.applyLook(self: Plot, look: Economy.Look?)
	self.look = look
	local shown: Economy.Look = look or { tiles = "white", floor = "classic", awning = "classic", items = {} }
	self.decorFolder = PlotDecor.apply(self.model, self.building, function(x, y, z)
		return self:at(x, y, z)
	end, shown, self.decorFolder)
end

-- A tray of chips on the counter that piles up as the till fills.
function Plot.buildTray(self: Plot)
	local building = self.building :: Folder
	local x = Buildings.Info[self.builtStage or "Van"].trayX
	Build.part(building, {
		Name = "ChipTray",
		Size = Vector3.new(1.8, 0.25, 1.2),
		CFrame = self:at(x, 4.18, 8.7),
		Color = Color3.fromRGB(200, 205, 210),
		Material = Enum.Material.Metal,
		CanCollide = false,
	})
	local chips = {}
	local r = Random.new(self.index)
	for i = 1, 18 do
		local layer = (i - 1) // 6
		chips[i] = Build.part(building, {
			Name = "TrayChip",
			Size = Vector3.new(0.18, 0.18, 0.9),
			CFrame = self:at(x + r:NextNumber(-0.65, 0.65), 4.42 + layer * 0.17, 8.7 + r:NextNumber(-0.2, 0.2))
				* CFrame.Angles(0, r:NextNumber(-0.5, 0.5), r:NextNumber(-0.3, 0.3)),
			Color = Color3.fromRGB(255, 210, 90),
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
			Transparency = 1,
		})
	end
	self.trayChips = chips
end

-- Paid-pass looks: Golden Chippy crown and glitter, and Big Ron the bodyguard.
function Plot.buildExtras(self: Plot)
	if self.extras then
		self.extras:Destroy()
		self.extras = nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "PassExtras"
	local ctx = self:ctx()
	local gold = Color3.fromRGB(255, 200, 40)
	if self.golden then
		local y = ctx.info.roofY
		local base = Build.part(folder, {
			Name = "CrownBand",
			shape = "Cylinder",
			Size = Vector3.new(1.4, 5, 5),
			CFrame = self:at(-ctx.info.halfWidth + 3, y + 0.7, 2) * CFrame.Angles(0, 0, math.pi / 2),
			Color = gold,
			Material = Enum.Material.Neon,
		})
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			Build.part(folder, {
				Name = "CrownPoint",
				shape = "Ball",
				Size = Vector3.new(0.9, 0.9, 0.9),
				CFrame = self:at(-ctx.info.halfWidth + 3 + math.cos(a) * 2.2, y + 1.9, 2 + math.sin(a) * 2.2),
				Color = Color3.fromRGB(255, 80, 120),
				Material = Enum.Material.Neon,
			})
		end
		local glitter = Instance.new("Sparkles")
		glitter.SparkleColor = gold
		glitter.Parent = base
		self.ownerLabel.TextColor3 = Color3.fromRGB(170, 120, 0)
	else
		self.ownerLabel.TextColor3 = Color3.fromRGB(30, 90, 170)
	end
	if self.bodyguard then
		UpgradeVisuals.person(folder, ctx, 20, 10.5, Color3.fromRGB(220, 40, 40), "Big Ron (Bodyguard)", 1.4, "guard")
	end
	folder.Parent = self.model
	self.extras = folder
end

function Plot.setPasses(self: Plot, golden: boolean, bodyguard: boolean)
	if self.golden ~= golden or self.bodyguard ~= bodyguard then
		self.golden = golden
		self.bodyguard = bodyguard
		self:buildExtras()
	end
end

function Plot.ctx(self: Plot): UpgradeVisuals.Ctx
	return {
		at = function(x, y, z)
			return self:at(x, y, z)
		end,
		info = Buildings.Info[self.builtStage or "Van"],
	}
end

-- Returns the ids that were newly built (so the caller can celebrate).
function Plot.refresh(self: Plot, state: Economy.State): { string }
	local fresh = {}
	self:setStage(Economy.currentStage(state))
	-- forget props for things no longer owned (after a new branch)
	for id, folder in self.built do
		if not state.owned[id] then
			folder:Destroy()
			self.built[id] = nil
		end
	end
	-- props for owned upgrades
	local menu = { "MENU", "Chips" }
	local ctx = self:ctx()
	for _, u in Config.Upgrades do
		if state.owned[u.id] then
			if not self.built[u.id] then
				self.built[u.id] = UpgradeVisuals.build(self.upgradesFolder, ctx, u.id, u.name)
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

Plot.BRANCH_ID = "__branch"

-- Show a picture next to a button's text, or just the text if there's none.
function Plot.setIcon(self: Plot, i: number, image: string)
	local icon = self.slotIcons[i]
	local label = self.slotLabels[i]
	icon.Image = image
	icon.Visible = image ~= ""
	label.Size = if image ~= "" then UDim2.fromScale(0.73, 1) else UDim2.fromScale(1, 1)
	label.Position = if image ~= "" then UDim2.fromScale(0.27, 0) else UDim2.fromScale(0, 0)
end

function Plot.refreshButtons(self: Plot, state: Economy.State)
	local available = Economy.available(state)
	local branch = Economy.canOpenBranch(state)
	for i, slot in self.slots do
		local u = available[i]
		local label = self.slotLabels[i]
		local gui = label.Parent :: BillboardGui
		self:setIcon(i, if u and not (branch and i == 2) then Images.get(Images.upgrades, u.id) else "")
		if branch and i == 2 then
			-- the middle button becomes the new-branch button
			local bonus = math.floor((state.branches + 1) * Config.Economy.BranchBonus * 100 + 0.5)
			slot:SetAttribute("UpgradeId", Plot.BRANCH_ID)
			slot.Transparency = 0.1
			slot.CanTouch = true
			slot.Color = Color3.fromRGB(255, 200, 40)
			label.Text = Config.Branch.ButtonName .. "\nEarn +" .. bonus .. "% for good"
			gui.Enabled = true
		elseif u then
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
	-- the chip tray fills up as the till does (measured in seconds of earnings)
	local seconds = state.till / math.max(Economy.incomePerSecond(state), 1)
	local shown = math.clamp(math.floor(seconds / 4), 0, #self.trayChips)
	for i, chip in self.trayChips do
		chip.Transparency = if i <= shown then 0 else 1
	end
end

return Plot
