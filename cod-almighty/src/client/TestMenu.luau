--!strict
-- Owner-only test menu (the server re-checks every tap).
-- A "TEST" button sits on the left edge, under SHOP, GOALS and SETTINGS.
-- Buttons for features not built yet are left out.

local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)

local TestMenu = {}

local FONT = Enum.Font.FredokaOne

local function corner(parent: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 14)
	c.Parent = parent
end

local function button(parent: Instance, text: string, colour: Color3, order: number): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 56) -- big enough for a thumb
	b.BackgroundColor3 = colour
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.Font = FONT
	b.Text = text
	b.LayoutOrder = order
	b.AutoButtonColor = true
	corner(b)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = b
	b.Parent = parent
	return b
end

function TestMenu.start(gui: ScreenGui, closeOthers: () -> ()): Frame
	local player = Players.LocalPlayer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local action = remotes:WaitForChild("TestAction") :: RemoteEvent
	local errorsEvent = remotes:WaitForChild("TestErrors") :: RemoteEvent

	-- This device's own errors, so client problems show up too.
	local localErrors: { string } = {}
	LogService.MessageOut:Connect(function(message, messageType)
		if messageType == Enum.MessageType.MessageError then
			for _, ignored in Config.IgnoredErrors do
				if string.find(message, ignored, 1, true) then
					return
				end
			end
			table.insert(localErrors, DateTime.now():FormatUniversalTime("HH:mm:ss", "en-gb") .. " DEVICE ERROR: " .. message)
			while #localErrors > Config.TestMenu.MaxErrors do
				table.remove(localErrors, 1)
			end
		end
	end)

	local open = button(gui, "🧪 TEST", Color3.fromRGB(120, 90, 200), 0)
	open.Name = "TestButton"
	-- left edge, above the thumbstick, so it never covers SHOO! or jump
	open.Position = UDim2.new(0, 10, 0.2, 3 * 62)
	open.Size = UDim2.new(0, 120, 0, 54)
	open.Visible = false

	local panel = Instance.new("Frame")
	panel.Name = "TestPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.52)
	panel.Size = UDim2.new(0.8, 0, 0.66, 0)
	panel.BackgroundColor3 = Color3.fromRGB(255, 250, 235)
	panel.Visible = false
	panel.Parent = gui
	corner(panel)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(460, 560)
	limit.Parent = panel
	local padding = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(padding :: any)[side] = UDim.new(0, 12)
	end
	padding.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.fromScale(1, 1)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollBarThickness = 6
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 40)
	title.BackgroundTransparency = 1
	title.Font = FONT
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(120, 90, 200)
	title.Text = "Owner test menu"
	title.LayoutOrder = 0
	title.Parent = list

	local order = 1
	for _, amount in Config.TestMenu.CashAmounts do
		local b = button(list, "Give " .. Economy.formatCash(amount), Color3.fromRGB(70, 180, 90), order)
		b.Activated:Connect(function()
			action:FireServer("giveCash", amount)
		end)
		order += 1
	end
	local resetButton = button(list, "Reset my save", Color3.fromRGB(230, 140, 40), order)
	order += 1
	local armed = false
	resetButton.Activated:Connect(function()
		if not armed then
			-- first tap only asks; a second tap within 4 seconds does it
			armed = true
			resetButton.Text = "Tap again to wipe EVERYTHING"
			task.delay(4, function()
				armed = false
				resetButton.Text = "Reset my save"
			end)
			return
		end
		armed = false
		resetButton.Text = "Reset my save"
		action:FireServer("resetSave", "confirmed")
	end)
	local raidButton = button(list, "Start a gull raid", Color3.fromRGB(60, 150, 220), order)
	order += 1
	raidButton.Activated:Connect(function()
		panel.Visible = false
		action:FireServer("raid")
	end)
	local rushButton = button(list, "Start a rush", Color3.fromRGB(240, 150, 20), order)
	order += 1
	rushButton.Activated:Connect(function()
		action:FireServer("rush")
	end)
	local pretendButton = button(list, "", Color3.fromRGB(200, 160, 30), order)
	order += 1
	local PASS_LABELS = {
		real = "Passes: REAL (tap: all on)",
		on = "Passes: ALL ON (tap: all off)",
		off = "Passes: ALL OFF (tap: real)",
	}
	local function showPassMode()
		local mode = player:GetAttribute("PassTestMode")
		pretendButton.Text = PASS_LABELS[if type(mode) == "string" then mode else "real"] or PASS_LABELS.real
	end
	player:GetAttributeChangedSignal("PassTestMode"):Connect(showPassMode)
	showPassMode()
	pretendButton.Activated:Connect(function()
		action:FireServer("pretend")
	end)
	local nightButton = button(list, "Day / night", Color3.fromRGB(70, 70, 140), order)
	order += 1
	nightButton.Activated:Connect(function()
		action:FireServer("night")
	end)
	local drizzleButton = button(list, "Start a drizzle", Color3.fromRGB(100, 140, 170), order)
	order += 1
	drizzleButton.Activated:Connect(function()
		action:FireServer("drizzle")
	end)
	local errorsButton = button(list, "Show recent errors", Color3.fromRGB(225, 80, 70), order)
	order += 1
	local close = button(list, "Close", Color3.fromRGB(90, 90, 110), order)
	order += 1

	local log = Instance.new("TextLabel")
	log.Size = UDim2.new(1, 0, 0, 0)
	log.AutomaticSize = Enum.AutomaticSize.Y
	log.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	log.TextColor3 = Color3.fromRGB(230, 230, 230)
	log.Font = Enum.Font.Code
	log.TextSize = 14
	log.TextWrapped = true
	log.TextXAlignment = Enum.TextXAlignment.Left
	log.TextYAlignment = Enum.TextYAlignment.Top
	log.LayoutOrder = order
	log.Visible = false
	log.Parent = list
	corner(log)

	errorsButton.Activated:Connect(function()
		action:FireServer("errors")
	end)
	errorsEvent.OnClientEvent:Connect(function(lines: unknown)
		local out = {}
		if type(lines) == "table" then
			for _, l in lines :: { any } do
				if type(l) == "string" then
					table.insert(out, "SERVER " .. l)
				end
			end
		end
		for i = #localErrors, 1, -1 do
			table.insert(out, localErrors[i])
		end
		log.Text = if #out == 0 then "No errors. Lovely jubbly." else table.concat(out, "\n\n")
		log.Visible = true
	end)

	open.Activated:Connect(function()
		local show = not panel.Visible
		closeOthers()
		panel.Visible = show
	end)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	local function refresh()
		local tester = player:GetAttribute("Tester") == true
		open.Visible = tester
		if not tester then
			panel.Visible = false
		end
	end
	player:GetAttributeChangedSignal("Tester"):Connect(refresh)
	refresh()
	return panel
end

return TestMenu
