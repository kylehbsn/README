--!strict
-- Friday Night Rush: the whole server earns double for a few minutes.
-- One every 15 minutes on its own; a bought or test rush starts at once, or
-- adds time to one that is already running. Clients read the times from
-- workspace attributes (server clock), so every countdown matches.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)

local Rush = {}

local endsAt = 0
local nextAt = 0

local function now(): number
	return workspace:GetServerTimeNow()
end

local function publish()
	workspace:SetAttribute("RushEndsAt", endsAt)
	workspace:SetAttribute("NextRushAt", nextAt)
end

function Rush.isActive(): boolean
	return now() < endsAt
end

-- Earnings multiplier right now.
function Rush.multiplier(): number
	return if Rush.isActive() then Config.Rush.Multiplier else 1
end

-- Start a rush, or add time to the current one. byName = who bought it.
function Rush.start(seconds: number, byName: string?)
	local t = now()
	local extending = t < endsAt
	if extending then
		endsAt += seconds
	else
		endsAt = t + seconds
	end
	publish()
	local message
	if byName then
		message = if extending
			then byName .. " added " .. math.floor(seconds / 60) .. " minutes to the Friday Night Rush! Cheers!"
			else byName .. " started a Friday Night Rush! Double cash for everyone!"
	else
		message = "It's the Friday Night Rush! Double cash for " .. math.floor(seconds / 60) .. " minutes!"
	end
	for _, p in Players:GetPlayers() do
		Remotes.Notify:FireClient(p, "rush", message)
	end
end

function Rush.startSchedule()
	nextAt = now() + Config.Rush.IntervalSeconds
	publish()
	task.spawn(function()
		while true do
			task.wait(1)
			if now() >= nextAt then
				nextAt += Config.Rush.IntervalSeconds
				Rush.start(Config.Rush.DurationSeconds, nil)
			end
		end
	end)
end

return Rush
