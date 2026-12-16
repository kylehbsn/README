--!strict
-- RemoteEvents live in ReplicatedStorage.Remotes. The server creates them.
-- Milestone 1 only sends messages server -> client; the client never asks
-- the server for anything yet, so there is nothing to cheat with.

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

folder.Parent = ReplicatedStorage

return Remotes
