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
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Responsive = require(script.Parent.Responsive)

local GullControls = {}

export type Controls = { warn: () -> (), showShoo: (boolean) -> () }

function GullControls.start(gui: Frame, toastArea: Frame, toast: (string, Color3, string?) -> ()): Controls
	local C = Style.Colour
	local gullFolder = workspace:WaitForChild("Gulls", if Ctx.live then 30 else 1) or Instance.new("Folder")

	local function myRoot(): BasePart?
		local c = if Players.LocalPlayer then Players.LocalPlayer.Character else nil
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
				Ctx.send("Shoo", id)
			end
		end
	end

	-- Big warning banner -------------------------------------------------------
	-- It heads the message column, so it never lands on top of other things.
	local banner = Style.make("Frame", {
		Name = "GullWarning",
		LayoutOrder = -3,
		Size = UDim2.new(1, 0, 0, 76),
		BackgroundColor3 = C.red,
		Visible = false,
		ZIndex = 10,
	}, toastArea)
	Style.corner(banner, 22)
	Style.gradient(banner, Color3.fromRGB(255, 120, 100), Color3.fromRGB(205, 40, 40))
	Style.stroke(banner, Color3.fromRGB(255, 220, 210), 3)
	local gullIcon = Style.icon(banner, "gull", 52)
	gullIcon.AnchorPoint = Vector2.new(0, 0.5)
	gullIcon.Position = UDim2.new(0, 16, 0.5, 0)
	gullIcon.ZIndex = 10
	local warnText = Style.text(banner, {
		name = "Text",
		text = "SEAGULLS! Tap them to shoo!",
		font = Style.Font.display,
		colour = C.white,
		scaled = { min = 14, max = 30 },
		box = UDim2.new(1, -96, 1, -16),
	})
	warnText.Position = UDim2.fromOffset(80, 8)
	warnText.ZIndex = 10

	local warnToken = 0
	local function warn()
		warnToken += 1
		local token = warnToken
		banner.Visible = true
		Style.popIn(banner)
		-- a gentle pulse while it's up
		task.spawn(function()
			while token == warnToken and banner.Visible do
				Style.bump(banner, 0.04)
				task.wait(0.6)
			end
		end)
		task.delay(Config.Gulls.WarningSeconds + 1.5, function()
			if token == warnToken then
				banner.Visible = false
			end
		end)
	end

	Ctx.on("GullWarning", function(ownerUserId: unknown, ownerName: unknown, plotPos: unknown)
		if ownerUserId == Ctx.userId then
			warn()
		elseif type(ownerName) == "string" and typeof(plotPos) == "Vector3" then
			local root = myRoot()
			if root and (root.Position - (plotPos :: Vector3)).Magnitude < 120 then
				toast("Gulls are raiding " .. ownerName .. "'s chippy! Help shoo them!", C.red, "gull")
			end
		end
	end)

	-- SHOO! button: right side, above the jump button, only when gulls are close
	local button = Style.make("TextButton", {
		Name = "ShooButton",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(120, 120),
		BackgroundColor3 = C.gold,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 10,
	}, gui)
	button:SetAttribute("HudBlock", true)
	Style.corner(button, 60)
	Style.gradient(button, Color3.fromRGB(255, 240, 150), Color3.fromRGB(245, 170, 20))
	Style.stroke(button, Color3.fromRGB(120, 70, 0), 4)
	local shooIcon = Style.icon(button, "gull", 46, Color3.fromRGB(90, 50, 0))
	shooIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	shooIcon.Position = UDim2.fromScale(0.5, 0.36)
	shooIcon.ZIndex = 10
	local shooText = Style.text(button, {
		name = "Label",
		text = "SHOO!",
		font = Style.Font.display,
		colour = Color3.fromRGB(90, 50, 0),
		size = 26,
		align = Enum.TextXAlignment.Center,
		box = UDim2.new(1, 0, 0, 30),
	})
	shooText.AnchorPoint = Vector2.new(0.5, 0)
	shooText.Position = UDim2.fromScale(0.5, 0.58)
	shooText.ZIndex = 10
	Style.interact(button)
	button.Activated:Connect(function()
		shooModel(nearestGull())
	end)
	Responsive.onChange(function(info)
		-- above Roblox's jump button on touch screens; bottom-right otherwise
		-- Roblox's jump button: 70 points, 90 up from the bottom on small
		-- screens; 120 points, 140 up on bigger ones. Sit just above it.
		local small = info.size.Y * info.scale <= 500 or info.size.X * info.scale <= 500
		local jumpTop = if small then 90 else 140
		local size = if info.layout == "short" then 96 else 120
		button.Size = UDim2.fromOffset(size, size)
		local corner = button:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = UDim.new(0, size / 2)
		end
		if Ctx.touch then
			button.Position = UDim2.new(1, -16, 1, -math.ceil(jumpTop / info.scale) - 12)
		else
			button.Position = UDim2.new(1, -24, 1, -24)
		end
	end)

	local function showShoo(on: boolean)
		if on and not button.Visible then
			button.Visible = true
			Style.popIn(button)
		elseif not on then
			button.Visible = false
		end
	end

	if Ctx.live then
		task.spawn(function()
			while true do
				showShoo(nearestGull() ~= nil)
				task.wait(0.25)
			end
		end)
	end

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
	if not Ctx.live then
		return { warn = warn, showShoo = showShoo }
	end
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
	return { warn = warn, showShoo = showShoo }
end

return GullControls
