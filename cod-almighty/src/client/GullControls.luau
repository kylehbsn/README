--!strict
-- Seagull warnings and shooing. Three ways to shoo, so it works everywhere:
--   * tap or click a gull
--   * the big SHOO! button that appears when gulls are close (phones)
--   * controller button X (or E on a keyboard): shoos the nearest gull
-- The client only asks; the server checks the gull and the distance.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)

local GullControls = {}

local FONT = Enum.Font.FredokaOne

local function corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

function GullControls.start(gui: ScreenGui, toast: (string, Color3) -> ())
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local shoo = remotes:WaitForChild("Shoo") :: RemoteEvent
	local warning = remotes:WaitForChild("GullWarning") :: RemoteEvent
	local gullFolder = workspace:WaitForChild("Gulls")

	local function myRoot(): BasePart?
		local c = player.Character
		return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	end

	-- Gulls still worth shooing, nearest first
	local function nearestGull(): Model?
		local root = myRoot()
		if not root then
			return nil
		end
		local best: Model? = nil
		local bestDist = Config.Gulls.ShooRange
		for _, child in gullFolder:GetChildren() do
			if child:IsA("Model") then
				local m = child :: Model
				local body = m.PrimaryPart
				if body and m:GetAttribute("GullId") then
					local d = (body.Position - root.Position).Magnitude
					if d < bestDist then
						best, bestDist = m, d
					end
				end
			end
		end
		return best
	end

	local function shooModel(m: Model?)
		if m then
			local id = m:GetAttribute("GullId")
			if type(id) == "number" then
				shoo:FireServer(id)
			end
		end
	end

	-- Big warning banner -------------------------------------------------------
	local banner = Instance.new("TextLabel")
	banner.Name = "GullWarning"
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.36)
	banner.Size = UDim2.new(0.7, 0, 0, 80)
	banner.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
	banner.TextColor3 = Color3.new(1, 1, 1)
	banner.Font = FONT
	banner.TextScaled = true
	banner.Text = "SEAGULLS INCOMING! Tap them to shoo!"
	banner.Visible = false
	banner.Parent = gui
	corner(banner, 16)
	local bl = Instance.new("UISizeConstraint")
	bl.MaxSize = Vector2.new(560, 80)
	bl.Parent = banner
	local bp = Instance.new("UIPadding")
	bp.PaddingTop = UDim.new(0, 10)
	bp.PaddingBottom = UDim.new(0, 10)
	bp.PaddingLeft = UDim.new(0, 12)
	bp.PaddingRight = UDim.new(0, 12)
	bp.Parent = banner

	warning.OnClientEvent:Connect(function(ownerUserId: unknown, ownerName: unknown, plotPos: unknown)
		if ownerUserId == player.UserId then
			banner.Visible = true
			task.delay(Config.Gulls.WarningSeconds + 1.5, function()
				banner.Visible = false
			end)
		elseif type(ownerName) == "string" and typeof(plotPos) == "Vector3" then
			local root = myRoot()
			if root and (root.Position - (plotPos :: Vector3)).Magnitude < 120 then
				toast("Gulls are raiding " .. ownerName .. "'s chippy! Help shoo them!", Color3.fromRGB(220, 80, 60))
			end
		end
	end)

	-- SHOO! button: right side, above the jump button, only when gulls are close
	local button = Instance.new("TextButton")
	button.Name = "ShooButton"
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, -24, 1, -190)
	button.Size = UDim2.new(0, 130, 0, 130)
	button.BackgroundColor3 = Color3.fromRGB(255, 210, 50)
	button.TextColor3 = Color3.fromRGB(60, 40, 0)
	button.Font = FONT
	button.TextScaled = true
	button.Text = "SHOO!"
	button.Visible = false
	button.Parent = gui
	corner(button, 65)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = Color3.fromRGB(60, 40, 0)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 30)
	pad.PaddingBottom = UDim.new(0, 30)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = button
	button.Activated:Connect(function()
		shooModel(nearestGull())
	end)

	task.spawn(function()
		while true do
			button.Visible = nearestGull() ~= nil
			task.wait(0.25)
		end
	end)

	-- Tap or click straight on a gull -------------------------------------------
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { gullFolder }

	local function tryScreenPoint(pos: Vector2)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local ray = camera:ScreenPointToRay(pos.X, pos.Y)
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
		if hit then
			shooModel(hit.Instance:FindFirstAncestorOfClass("Model"))
		end
	end

	UserInputService.TouchTapInWorld:Connect(function(pos: Vector2, processedByUI: boolean)
		if not processedByUI then
			tryScreenPoint(pos)
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then
			tryScreenPoint(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)

	-- Controller X / keyboard E: shoo the nearest -------------------------------
	ContextActionService:BindAction("ShooGull", function(_, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			local m = nearestGull()
			if m then
				shooModel(m)
				return Enum.ContextActionResult.Sink
			end
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.ButtonX, Enum.KeyCode.E)
end

return GullControls
