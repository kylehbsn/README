--!strict
-- RemoteEvents live in ReplicatedStorage.Remotes. The server creates them.
-- Anything the client sends is checked on the server before it does anything.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function func(name: string): RemoteFunction
	local f = Instance.new("RemoteFunction")
	f.Name = name
	f.Parent = folder
	return f
end

local function event(name: string): RemoteEvent
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = folder
	return e
end

-- Notify:FireClient(player, kind, text)
--   kind: "buy" | "cash" | "info" | "warn" | "rush" | "cook" | "like" | "event"
Remotes.Notify = event("Notify")

-- Client -> server: TestAction(action, arg). Owner only, checked in TestMenu.
Remotes.TestAction = event("TestAction")

-- Server -> client: TestErrors(lines) for the test menu.
Remotes.TestErrors = event("TestErrors")

-- Server -> client: BranchPrompt(bonusPercent) asks "are you sure?".
Remotes.BranchPrompt = event("BranchPrompt")

-- Client -> server: OpenBranch(yes: boolean). Checked again on the server.
Remotes.OpenBranch = event("OpenBranch")

-- Server -> client: SaveStatus(message) when this visit can't be saved.
Remotes.SaveStatus = event("SaveStatus")

-- Server -> all clients: GullWarning(ownerUserId, ownerName, plotPosition).
Remotes.GullWarning = event("GullWarning")

-- Client -> server: Shoo(gullId). Checked: gull exists, close enough, rate limit.
Remotes.Shoo = event("Shoo")

-- Server -> client: DailyOffer(streak, amount). Client -> server: ClaimDaily().
Remotes.DailyOffer = event("DailyOffer")
Remotes.ClaimDaily = event("ClaimDaily")

-- Client -> server: TutorialDone(). Only ever sets a "seen it" flag.
Remotes.TutorialDone = event("TutorialDone")

-- Client -> server: GetShop() returns what the shop shows (rate limited).
Remotes.GetShop = func("GetShop")

-- Client -> server: GetGoals() returns the goal list with progress (rate limited).
Remotes.GetGoals = func("GetGoals")

-- Client -> server: GetStats() returns this player's lifetime numbers (rate limited).
Remotes.GetStats = func("GetStats")

-- Client -> server: Buy(key). Checked, then Roblox shows its own prompt.
Remotes.Buy = event("Buy")

-- Client -> server: SetSetting(name, on). Only "music" or "sound", true/false.
Remotes.SetSetting = event("SetSetting")

-- Server -> client: Fx(kind, position, amount?) for little effects:
--   "coins" (banked the till), "feathers" (gull shooed), "dust" (gull dived)
Remotes.Fx = event("Fx")

-- Server -> client: OfflineEarnings(amount, seconds) "while you were away".
Remotes.OfflineEarnings = event("OfflineEarnings")

-- Client -> server: GetLook() returns the Style panel data (Decor.view).
Remotes.GetLook = func("GetLook")

-- Client -> server: SetLook(kind, key, value) where kind is "slot" (key =
-- slot name, value = option key) or "item" (key = item, value = on/off).
-- Checked on the server; returns the new Style panel data.
Remotes.SetLook = func("SetLook")

-- Client -> server: Arcade("start") -> game, or Arcade("stop", serverTime) -> result.
-- The server keeps the game's clock and judges the stop itself (see Arcade).
Remotes.Arcade = func("Arcade")
-- client -> server: "off" to hop off a hired bike
Remotes.Bike = event("Bike")

folder.Parent = ReplicatedStorage

return Remotes
