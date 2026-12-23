--!strict
-- Owner-only test menu. The client only shows the button; every request is
-- checked here: owner, known action, valid arguments and a rate limit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local RateLimit = require(script.Parent.RateLimit)
local ErrorLog = require(script.Parent.ErrorLog)

local TestMenu = {}

export type Hooks = {
	giveCash: (player: Player, amount: number) -> boolean,
	resetSave: (player: Player) -> boolean,
	startRaid: (player: Player) -> boolean,
	startRush: (player: Player) -> boolean,
	cyclePasses: (player: Player) -> string, -- returns the new mode
	toggleNight: () -> boolean, -- returns true if it's now night
	drizzle: () -> (),
	nextWeather: () -> string, -- returns the new weather
	rival: (player: Player) -> boolean,
	startEvent: (player: Player, kind: string) -> boolean, -- "coach" | "sunny" | "boss"
}

function TestMenu.isTester(player: Player): boolean
	if not Config.TestMenu.Enabled then
		return false
	end
	if game.CreatorType == Enum.CreatorType.User and game.CreatorId ~= 0 and player.UserId == game.CreatorId then
		return true
	end
	return table.find(Config.TestMenu.ExtraUserIds, player.UserId) ~= nil
end

function TestMenu.start(hooks: Hooks)
	local allowed = RateLimit.new(Config.TestMenu.RequestsPerMinute, 60)

	local function onJoin(player: Player)
		-- Tells the client to show the button. Not trusted for anything.
		player:SetAttribute("Tester", TestMenu.isTester(player))
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		onJoin(p)
	end

	Remotes.TestAction.OnServerEvent:Connect(function(player: Player, action: unknown, arg: unknown)
		if not TestMenu.isTester(player) then
			return -- not the owner: ignore silently
		end
		if not allowed(player) then
			Remotes.Notify:FireClient(player, "warn", "Steady on! Too many test taps.")
			return
		end
		if action == "giveCash" then
			if type(arg) ~= "number" or not table.find(Config.TestMenu.CashAmounts, arg) then
				return
			end
			if hooks.giveCash(player, arg) then
				Remotes.Notify:FireClient(player, "cash", "TEST: +£" .. arg)
			end
		elseif action == "resetSave" then
			if arg ~= "confirmed" then
				return
			end
			if hooks.resetSave(player) then
				Remotes.Notify:FireClient(player, "info", "TEST: save reset. Fresh rusty van!")
			else
				Remotes.Notify:FireClient(player, "warn", "TEST: reset failed. Check recent errors.")
			end
		elseif action == "raid" then
			if hooks.startRaid(player) then
				Remotes.Notify:FireClient(player, "info", "TEST: gulls on their way!")
			end
		elseif action == "rush" then
			hooks.startRush(player)
		elseif action == "pretend" then
			local mode = hooks.cyclePasses(player)
			local text = if mode == "on"
				then "TEST: every pass ON."
				elseif mode == "off" then "TEST: every pass OFF (normal free play)."
				else "TEST: back to your real passes."
			Remotes.Notify:FireClient(player, "info", text)
		elseif action == "night" then
			local isNight = hooks.toggleNight()
			Remotes.Notify:FireClient(player, "info", if isNight then "TEST: skipping to nightfall..." else "TEST: back to a sunny afternoon.")
		elseif action == "drizzle" then
			hooks.drizzle()
		elseif action == "weather" then
			Remotes.Notify:FireClient(player, "info", "TEST: weather is now " .. hooks.nextWeather() .. ".")
		elseif action == "rival" then
			if not hooks.rival(player) then
				Remotes.Notify:FireClient(player, "warn", "TEST: Gary's already here (or you have no chippy).")
			end
		elseif action == "event" then
			if arg ~= "coach" and arg ~= "sunny" and arg ~= "boss" then
				return
			end
			if not hooks.startEvent(player, arg :: string) then
				Remotes.Notify:FireClient(player, "warn", "TEST: can't start that now (rush or another event on).")
			end
		elseif action == "errors" then
			Remotes.TestErrors:FireClient(player, ErrorLog.recent())
		end
	end)
end

return TestMenu
