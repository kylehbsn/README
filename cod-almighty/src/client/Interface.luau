--!strict
-- Builds the whole interface inside a container: the game's ScreenGui, or a
-- fixed-size frame in the cloud layout test. Returns handles so the test can
-- open each screen and measure it.

local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Responsive = require(script.Parent.Responsive)
local Hud = require(script.Parent.Hud)
local Modal = require(script.Parent.Modal)

local Interface = {}

local C = Style.Colour

local TOAST_STYLE: { [string]: { colour: Color3, icon: string } } = {
	rush = { colour = C.orange, icon = "flame" },
	buy = { colour = C.green, icon = "check" },
	cash = { colour = C.gold, icon = "coin" },
	info = { colour = C.blue, icon = "star" },
	warn = { colour = C.red, icon = "gull" },
	cook = { colour = C.goldDeep, icon = "flame" },
	like = { colour = Color3.fromRGB(230, 80, 140), icon = "heart" },
	event = { colour = C.purple, icon = "bolt" },
}

export type Handles = {
	root: Frame,
	hud: Hud.Hud,
	panels: { [string]: Modal.Panel },
	dialogs: any,
	celebrate: any,
	gulls: any,
}

function Interface.build(container: GuiBase2d): Handles
	local root = Responsive.attach(container)
	local hud = Hud.create(root)

	local shopButton = hud.addMenu("ShopButton", "cart", "SHOP", C.orange, 1)
	local goalsButton = hud.addMenu("GoalsButton", "target", "GOALS", C.green, 2)
	local statsButton = hud.addMenu("StatsButton", "chart", "STATS", C.blue, 3)
	local styleButton = hud.addMenu("StyleButton", "brush", "STYLE", C.purple, 4)
	local settingsButton = hud.addMenu("SettingsButton", "gear", "SETTINGS", C.slate, 5)
	local testButton = hud.addMenu("TestButton", "flask", "TEST", C.purple, 6)

	local panels = {
		shop = require(script.Parent.Shop).start(root, shopButton),
		goals = require(script.Parent.Goals).start(root, goalsButton),
		stats = require(script.Parent.Stats).start(root, statsButton),
		style = require(script.Parent.StylePanel).start(root, styleButton, hud.toast),
		settings = require(script.Parent.Settings).start(root, settingsButton),
		test = require(script.Parent.TestMenu).start(root, testButton),
	}
	local celebrate = require(script.Parent.Celebrate).start(root)
	local dialogs = require(script.Parent.Dialogs).start(root, hud.toastArea)
	local gulls = require(script.Parent.GullControls).start(root, hud.toastArea, hud.toast)
	task.spawn(require(script.Parent.Tutorial).start, root, hud.toastArea)
	require(script.Parent.Rides).start(root, hud.toast)
	require(script.Parent.Bikes).start(root)

	Ctx.on("Notify", function(kind: unknown, text: unknown)
		if type(kind) ~= "string" or type(text) ~= "string" then
			return
		end
		local s = TOAST_STYLE[kind] or TOAST_STYLE.info
		hud.toast(text, s.colour, s.icon)
	end)

	if Ctx.live then
		task.spawn(function()
			while true do
				hud.setRush(workspace:GetServerTimeNow())
				task.wait(0.25)
			end
		end)
	end

	return { root = root, hud = hud, panels = panels, dialogs = dialogs, celebrate = celebrate, gulls = gulls }
end

return Interface
