--!strict
-- Goals panel: a list of targets with progress bars. Rewards pay out by
-- themselves on the server the moment a goal is done.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Ui = require(script.Parent.Ui)

local Goals = {}

local GREEN = Color3.fromRGB(70, 180, 90)
local TRACK = Color3.fromRGB(225, 220, 205)

local function short(n: number): string
	if n >= 1e6 then
		return string.format("%.3gm", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.3gk", n / 1e3)
	end
	return tostring(math.floor(n))
end

function Goals.start(gui: ScreenGui, closeOthers: () -> ())
	local getGoals = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GetGoals") :: RemoteFunction

	local open = Ui.edgeButton(gui, "🎯 GOALS", Color3.fromRGB(70, 180, 90), 1)
	open.Name = "GoalsButton"
	local panel, list = Ui.panel(gui, "GoalsPanel", Vector2.new(480, 600))

	local busy = false
	local function row(g: { [string]: any }, order: number)
		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, -8, 0, 64)
		frame.BackgroundColor3 = if g.done then Color3.fromRGB(225, 250, 225) else Color3.new(1, 1, 1)
		frame.LayoutOrder = order
		frame.Parent = list
		Ui.corner(frame)
		Ui.pad(frame, 8)
		local title = Ui.label(frame, (if g.done then "✅ " else "") .. tostring(g.text), 24, Ui.INK)
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Size = UDim2.new(0.68, 0, 0, 24)
		local reward = Ui.label(frame, if g.done then "Done!" else "+" .. Economy.formatCash(g.reward), 22, GREEN)
		reward.TextXAlignment = Enum.TextXAlignment.Right
		reward.Size = UDim2.new(0.3, 0, 0, 22)
		reward.Position = UDim2.new(0.7, 0, 0, 1)
		local track = Instance.new("Frame")
		track.Size = UDim2.new(1, 0, 0, 16)
		track.Position = UDim2.new(0, 0, 1, -16)
		track.BackgroundColor3 = TRACK
		track.Parent = frame
		Ui.corner(track, 8)
		local fill = Instance.new("Frame")
		local share = math.clamp(g.progress / math.max(1, g.target), 0, 1)
		fill.Size = UDim2.new(if g.done then 1 else share, 0, 1, 0)
		fill.BackgroundColor3 = GREEN
		fill.Parent = track
		Ui.corner(fill, 8)
		local count = Ui.label(track, short(g.progress) .. " / " .. short(g.target), 16, Color3.new(1, 1, 1))
		count.Size = UDim2.fromScale(1, 1)
		count.TextStrokeTransparency = 0.3
	end

	local function fill()
		if busy then
			return
		end
		busy = true
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local title = Ui.label(list, "Goals", 40, Color3.fromRGB(70, 180, 90))
		title.LayoutOrder = 0
		local note = Ui.label(list, "Rewards pay out by themselves when a goal is done.", 20, Ui.INK)
		note.LayoutOrder = 1
		local close = Ui.button(list, "Close", Color3.fromRGB(90, 90, 110))
		close.LayoutOrder = 999
		close.Activated:Connect(function()
			panel.Visible = false
		end)
		local ok, items = pcall(function()
			return getGoals:InvokeServer()
		end)
		if ok and type(items) == "table" then
			for i, g in items :: { any } do
				if type(g) == "table" and type(g.text) == "string" and type(g.progress) == "number" and type(g.target) == "number" then
					row(g, 10 + i)
				end
			end
		end
		busy = false
	end

	open.Activated:Connect(function()
		local show = not panel.Visible
		closeOthers()
		panel.Visible = show
		if show then
			task.spawn(fill)
		end
	end)
	return panel
end

return Goals
