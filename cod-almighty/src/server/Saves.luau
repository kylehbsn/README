--!strict
-- Connects SaveLogic to Roblox's DataStoreService: load on join, autosave,
-- save on leave and on server shutdown. A player whose save failed to load
-- can still play, but nothing is written for them (so their old save is safe).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local SaveLogic = require(ReplicatedStorage.Shared.SaveLogic)

local Saves = {}

local store: DataStore? = nil
local storeError: string? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.Save.StoreName)
	end)
	if ok then
		store = result
	else
		storeError = tostring(result)
		warn("[Saves] Could not open the data store: " .. storeError)
	end
end

local function keyFor(userId: number): string
	return "player_" .. userId
end

local function userIdFromKey(key: string): number?
	return tonumber(key:match("^player_(%d+)$"))
end

local backend: SaveLogic.Backend = {
	update = function(key: string, transform: (any) -> any): (boolean, string?)
		local ds = store
		if not ds then
			return false, storeError or "no data store"
		end
		local userId = userIdFromKey(key)
		local ok, err = pcall(function()
			ds:UpdateAsync(key, function(old: any)
				local new = transform(old)
				if new == nil then
					return nil
				end
				-- link the save to the player (helps with data-removal requests)
				return new, if userId then { userId } else nil
			end)
		end)
		if not ok then
			warn("[Saves] Data store error for " .. key .. ": " .. tostring(err))
			return false, tostring(err)
		end
		return true, nil
	end,
}

local saver = SaveLogic.new({
	backend = backend,
	jobId = if game.JobId ~= "" then game.JobId else "studio",
	now = function()
		return os.time()
	end,
	wait = function(seconds: number)
		task.wait(seconds)
	end,
})

-- Who can be saved right now. Only players whose load worked are here.
local active: { [Player]: Economy.State } = {}
-- Saves still being written, by UserId, so a quick rejoin waits for them.
local writing: { [number]: boolean } = {}
local onLostLock: ((Player) -> ())? = nil

function Saves.setLostLockHandler(fn: (Player) -> ())
	onLostLock = fn
end

-- Load a player's save. Yields. On failure returns nil and a reason.
function Saves.load(player: Player): (Economy.State?, string?)
	local waited = 0
	while writing[player.UserId] and waited < 30 do
		task.wait(0.5)
		waited += 0.5
	end
	local result = saver:load(keyFor(player.UserId))
	if not result.ok or not result.state then
		return nil, result.reason or "error"
	end
	local state = result.state
	state.stats.joins += 1
	if player.Parent then
		active[player] = state
	else
		-- they left while we were loading: let go of the lock straight away
		task.spawn(function()
			saver:save(keyFor(player.UserId), state, true)
		end)
		return nil, "left"
	end
	return state, nil
end

-- Save one player. release = true when they are leaving.
function Saves.save(player: Player, release: boolean): boolean
	local userId = player.UserId
	-- one save at a time per player, so an autosave can't re-lock after leaving
	while writing[userId] do
		task.wait(0.1)
	end
	local state = active[player]
	if not state then
		return false -- never loaded properly (or already saved on leave): never write
	end
	if not release and not player.Parent then
		return false -- they're leaving; the leave save will handle it
	end
	writing[userId] = true
	local ok, why = saver:save(keyFor(userId), state, release)
	writing[userId] = nil
	if release then
		active[player] = nil
	end
	if not ok and why == "lost-lock" then
		-- another server owns this save now; stop writing from here
		active[player] = nil
		if onLostLock and not release then
			onLostLock(player)
		end
	end
	return ok
end

-- Replace a player's whole save with a fresh one (test menu).
function Saves.replaceState(player: Player, state: Economy.State): boolean
	if not active[player] then
		return false
	end
	active[player] = state
	return Saves.save(player, false)
end

function Saves.isSaving(player: Player): boolean
	return active[player] ~= nil
end

function Saves.start()
	-- Autosave
	task.spawn(function()
		while true do
			task.wait(Config.Save.AutosaveSeconds)
			for player in active do
				task.spawn(Saves.save, player, false)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		if active[player] then
			Saves.save(player, true)
		end
	end)

	-- Server shutting down: save everyone at once, within Roblox's 30 seconds.
	game:BindToClose(function()
		local left = 0
		for player in active do
			left += 1
			task.spawn(function()
				Saves.save(player, true)
				left -= 1
			end)
		end
		local waited = 0
		while left > 0 and waited < 25 do
			task.wait(0.25)
			waited += 0.25
		end
	end)
end

return Saves
