--!strict
-- Cod Almighty client: shows cash, till and earnings, and pops up messages.
-- It only displays what the server says. It never decides money.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Economy = require(ReplicatedStorage.Shared.Economy)

local player = Players.LocalPlayer
local Hud = require(script.Hud)

local hud = Hud.create(player:WaitForChild("PlayerGui") :: PlayerGui)
-- Left-edge buttons: SHOP, GOALS, SETTINGS, TEST. Opening one closes the others.
local panels: { Frame } = {}
local function closeOthers()
	for _, p in panels do
		p.Visible = false
	end
end
table.insert(panels, require(script.Shop).start(hud.gui, closeOthers))
table.insert(panels, require(script.Goals).start(hud.gui, closeOthers))
table.insert(panels, require(script.Settings).start(hud.gui, closeOthers))
table.insert(panels, require(script.TestMenu).start(hud.gui, closeOthers))
require(script.Sounds).start()
require(script.ChatTag).start()
require(script.Celebrate).start(hud.gui)
require(script.NpcAnimator).start()
require(script.Ambience).start()
require(script.Dialogs).start(hud.gui)
require(script.Theme).apply(hud.gui)
require(script.GullControls).start(hud.gui, hud.toast)
task.spawn(require(script.Tutorial).start, hud.gui)

local function update()
	local cash = player:GetAttribute("Cash")
	local till = player:GetAttribute("Till")
	local income = player:GetAttribute("Income")
	local stage = player:GetAttribute("Stage")
	hud.cash.Text = Economy.formatCash(if type(cash) == "number" then cash else 0)
	hud.till.Text = "Till: " .. Economy.formatCash(if type(till) == "number" then till else 0)
	hud.income.Text = "+" .. Economy.formatRate(if type(income) == "number" then income else 0) .. "/s"
	hud.stage.Text = if type(stage) == "string" then stage else "Van"
end

for _, name in { "Cash", "Till", "Income", "Stage" } do
	player:GetAttributeChangedSignal(name):Connect(update)
end
update()

-- Toasts --------------------------------------------------------------------
-- Rush bar ---------------------------------------------------------------------
local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

task.spawn(function()
	while true do
		local now = workspace:GetServerTimeNow()
		local endsAt = workspace:GetAttribute("RushEndsAt")
		local nextAt = workspace:GetAttribute("NextRushAt")
		if type(endsAt) == "number" and now < endsAt then
			hud.rushBar.Size = UDim2.new(0, 380, 0, 40)
			hud.rushBar.BackgroundColor3 = Color3.fromRGB(240, 160, 20)
			hud.rushBar.Text = "FRIDAY NIGHT RUSH! 2x CASH  " .. clock(endsAt - now)
		elseif type(nextAt) == "number" then
			hud.rushBar.Size = UDim2.new(0, 220, 0, 30)
			hud.rushBar.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
			hud.rushBar.Text = "Next rush in " .. clock(nextAt - now)
		end
		task.wait(0.25)
	end
end)

local COLOURS = {
	rush = Color3.fromRGB(240, 150, 20),
	buy = Color3.fromRGB(70, 205, 95),
	cash = Color3.fromRGB(255, 200, 40),
	info = Color3.fromRGB(60, 150, 230),
	warn = Color3.fromRGB(225, 80, 70),
}

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local notify = remotes:WaitForChild("Notify") :: RemoteEvent

notify.OnClientEvent:Connect(function(kind: unknown, text: unknown)
	if type(kind) ~= "string" or type(text) ~= "string" then
		return
	end
	hud.toast(text, COLOURS[kind] or COLOURS.info)
	if kind == "cash" then
		-- little bounce on the cash display
		local s = hud.cash:FindFirstChildOfClass("UIScale")
		if s then
			s.Scale = 1.15
			TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end
end)
