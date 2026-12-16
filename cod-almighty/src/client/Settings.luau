--!strict
-- Settings panel: music and sound on/off. Saved on the server with your game.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(script.Parent.Ui)

local Settings = {}

local ON = Color3.fromRGB(70, 180, 90)
local OFF = Color3.fromRGB(150, 150, 160)

function Settings.start(gui: ScreenGui, closeOthers: () -> ())
	local player = Players.LocalPlayer
	local setSetting = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SetSetting") :: RemoteEvent

	local open = Ui.edgeButton(gui, "⚙️ SETTINGS", Color3.fromRGB(60, 150, 220), 2)
	open.Name = "SettingsButton"
	local panel, list = Ui.panel(gui, "SettingsPanel", Vector2.new(400, 330))
	panel.Size = UDim2.new(0.8, 0, 0.6, 0)
	local title = Ui.label(list, "Settings", 40, Color3.fromRGB(60, 150, 220))
	title.LayoutOrder = 0

	local function toggle(name: string, label: string, order: number)
		local b = Ui.button(list, "", OFF)
		b.LayoutOrder = order
		local function show()
			local on = player:GetAttribute("Setting_" .. name) ~= false
			b.Text = label .. ": " .. (if on then "ON" else "OFF")
			b.BackgroundColor3 = if on then ON else OFF
		end
		b.Activated:Connect(function()
			local on = player:GetAttribute("Setting_" .. name) ~= false
			setSetting:FireServer(name, not on)
			-- show it straight away; the server's answer follows
			player:SetAttribute("Setting_" .. name, not on)
		end)
		player:GetAttributeChangedSignal("Setting_" .. name):Connect(show)
		show()
	end
	toggle("music", "Music", 1)
	toggle("sound", "Sound effects", 2)

	local close = Ui.button(list, "Close", Color3.fromRGB(90, 90, 110))
	close.LayoutOrder = 3
	close.Activated:Connect(function()
		panel.Visible = false
	end)
	open.Activated:Connect(function()
		local show = not panel.Visible
		closeOthers()
		panel.Visible = show
	end)
	return panel
end

return Settings
