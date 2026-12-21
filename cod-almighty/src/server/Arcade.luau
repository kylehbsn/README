--!strict
-- Catch the Cod, the pier arcade's skill game. The server runs the clock:
-- "start" notes when the light set off, "stop" says when the player tapped
-- (in server time) and the server works out which fish was lit. The tap time
-- must be recent, so you can't pick a winning moment from the past.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local RateLimit = require(script.Parent.RateLimit)

export type Hooks = {
	prize: (player: Player) -> number?, -- pays the prize; nil if they can't be paid
}

local Arcade = {}

type Game = { started: number, done: boolean }
local games: { [Player]: Game } = {}
local nextTry: { [Player]: number } = {}
local nextWin: { [Player]: number } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function nearMachine(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	for _, m in CollectionService:GetTagged("ArcadeMachine") do
		if m:IsA("BasePart") and m:IsDescendantOf(workspace) and (m.Position - root.Position).Magnitude <= Config.Arcade.Reach then
			return true
		end
	end
	return false
end

-- Returns a table for the client, or a string saying why not.
function Arcade.start(player: Player): any
	local t = now()
	if not nearMachine(player) then
		return "Walk up to an arcade machine to play."
	end
	if t < (nextTry[player] or 0) then
		return "Just a sec..."
	end
	local a = Config.Arcade
	games[player] = { started = t, done = false }
	nextTry[player] = t + a.TryCooldown
	return { started = t, step = a.StepSeconds, lights = a.Lights, gold = a.Gold }
end

function Arcade.stop(player: Player, tappedAt: unknown, hooks: Hooks): any
	local g = games[player]
	if not g or g.done or type(tappedAt) ~= "number" or tappedAt ~= tappedAt then
		return nil
	end
	g.done = true
	local t = now()
	-- the tap must be after the start and no older than half a second (lag)
	local at = math.clamp(tappedAt :: number, math.max(g.started, t - 0.5), t)
	local light = Economy.arcadeLight(at - g.started)
	local a = Config.Arcade
	local result = { light = light, won = false, prize = 0, wait = 0 }
	if light == a.Gold then
		if t < (nextWin[player] or 0) then
			result.wait = math.ceil((nextWin[player] :: number) - t)
			result.won = true
		else
			local paid = hooks.prize(player)
			if paid then
				nextWin[player] = t + a.WinCooldown
				result.won = true
				result.prize = paid
			end
		end
	end
	return result
end

function Arcade.startRemote(remote: RemoteFunction, hooks: Hooks)
	local limit = RateLimit.new(12, 10)
	remote.OnServerInvoke = function(player: Player, action: unknown, arg: unknown): any
		if not limit(player) then
			return nil
		end
		if action == "start" then
			return Arcade.start(player)
		elseif action == "stop" then
			return Arcade.stop(player, arg, hooks)
		end
		return nil
	end
	Players.PlayerRemoving:Connect(function(p)
		games[p] = nil
		nextTry[p] = nil
		nextWin[p] = nil
	end)
end

return Arcade
