--!strict
-- Cod Almighty client: builds the interface and starts the little extras.
-- It only displays what the server says. It never decides money.

local Players = game:GetService("Players")

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "CodHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

require(script.Interface).build(gui)

require(script.Sounds).start()
require(script.ChatTag).start()
require(script.NpcAnimator).start()
require(script.Ambience).start()
require(script.PromptFilter).start()
task.spawn(require(script.Traffic).start)
task.spawn(require(script.Wildlife).start)
task.spawn(require(script.Life).start)
task.spawn(require(script.Sky).start)
