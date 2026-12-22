--!strict
-- Owner-only test menu (the server re-checks every tap). Its menu button
-- only appears for the owner; everyone else never sees it.

local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Modal = require(script.Parent.Modal)
local Responsive = require(script.Parent.Responsive)

local TestMenu = {}

local C = Style.Colour

function TestMenu.start(root: Frame, menuButton: GuiButton)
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

	local panel = Modal.create(root, {
		name = "TestPanel",
		title = "Owner test menu",
		icon = "flask",
		accent = C.purple,
		max = Vector2.new(680, 640),
	})
	local body = panel.body
	local holder = Style.make("Frame", {
		Name = "Grid",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
	}, body)
	local grid = Style.make("UIGridLayout", {
		CellPadding = UDim2.fromOffset(10, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, holder)
	local function sizeGrid()
		local width = body.AbsoluteSize.X / Responsive.info().scale
		local cols = if width >= 480 then 2 else 1
		grid.CellSize = UDim2.new(1 / cols, if cols == 2 then -5 else 0, 0, Style.TAP)
	end
	body:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeGrid)
	sizeGrid()

	local order = 0
	local function add(text: string, icon: string, colour: Color3): TextButton
		order += 1
		return Style.button(holder, { text = text, icon = icon, colour = colour, order = order, textSize = Style.Text.body })
	end

	for _, amount in Config.TestMenu.CashAmounts do
		add("Give " .. Economy.formatCash(amount), "coin", C.green).Activated:Connect(function()
			Ctx.send("TestAction", "giveCash", amount)
		end)
	end
	local resetButton = add("Reset my save", "close", C.orange)
	local armed = false
	resetButton.Activated:Connect(function()
		if not armed then
			-- first tap only asks; a second tap within 4 seconds does it
			armed = true
			Style.setButton(resetButton, "Tap again to wipe!", C.red)
			task.delay(4, function()
				armed = false
				Style.setButton(resetButton, "Reset my save", C.orange)
			end)
			return
		end
		armed = false
		Style.setButton(resetButton, "Reset my save", C.orange)
		Ctx.send("TestAction", "resetSave", "confirmed")
	end)
	add("Start a gull raid", "gull", C.blue).Activated:Connect(function()
		panel.close()
		Ctx.send("TestAction", "raid")
	end)
	add("Start a rush", "flame", C.orange).Activated:Connect(function()
		Ctx.send("TestAction", "rush")
	end)
	local passButton = add("", "crown", C.goldDeep)
	local PASS_LABELS = {
		real = "Passes: REAL",
		on = "Passes: ALL ON",
		off = "Passes: ALL OFF",
	}
	local function showPassMode()
		local mode = Ctx.attr("PassTestMode")
		Style.setButton(passButton, PASS_LABELS[if type(mode) == "string" then mode else "real"] or PASS_LABELS.real)
	end
	Ctx.watch({ "PassTestMode" }, showPassMode)
	showPassMode()
	passButton.Activated:Connect(function()
		Ctx.send("TestAction", "pretend")
	end)
	add("Day / night", "clock", Color3.fromRGB(70, 70, 150)).Activated:Connect(function()
		Ctx.send("TestAction", "night")
	end)
	add("Next weather", "rain", Color3.fromRGB(90, 130, 170)).Activated:Connect(function()
		Ctx.send("TestAction", "weather")
	end)
	add("Rival van", "van", Color3.fromRGB(120, 30, 45)).Activated:Connect(function()
		panel.close()
		Ctx.send("TestAction", "rival")
	end)
	add("Coach party", "bolt", C.blue).Activated:Connect(function()
		Ctx.send("TestAction", "event", "coach")
	end)
	add("Sunny spell", "star", C.goldDeep).Activated:Connect(function()
		Ctx.send("TestAction", "event", "sunny")
	end)
	add("Boss gull", "gull", C.red).Activated:Connect(function()
		panel.close()
		Ctx.send("TestAction", "event", "boss")
	end)
	local errorsButton = add("Show recent errors", "flask", C.red)

	local log = Style.make("TextLabel", {
		Name = "Log",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(26, 28, 40),
		TextColor3 = Color3.fromRGB(230, 230, 230),
		Font = Enum.Font.Code,
		TextSize = 14,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		LayoutOrder = 2,
		Visible = false,
	}, body)
	Style.corner(log, Style.Radius.md)
	Style.pad(log, 10)

	errorsButton.Activated:Connect(function()
		Ctx.send("TestAction", "errors")
	end)
	Ctx.on("TestErrors", function(lines: unknown)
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

	menuButton.Activated:Connect(function()
		panel.toggle()
	end)
	local function refresh()
		local tester = Ctx.attr("Tester") == true
		menuButton.Visible = tester
		if not tester then
			panel.close()
		end
	end
	Ctx.watch({ "Tester" }, refresh)
	refresh()
	return panel
end

return TestMenu
