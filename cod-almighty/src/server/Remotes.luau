--!strict
-- RemoteEvents live in ReplicatedStorage.Remotes. The server creates them.
-- Anything the client sends is checked on the server before it does anything.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function event(name: string): RemoteEvent
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = folder
	return e
end

-- Notify:FireClient(player, kind, text)
--   kind: "buy" | "cash" | "info" | "warn"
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

folder.Parent = ReplicatedStorage

return Remotes
