--!strict
-- Per-player rate limit: at most `limit` calls per `window` seconds.

local Players = game:GetService("Players")

local RateLimit = {}

export type Limiter = (player: Player) -> boolean

function RateLimit.new(limit: number, window: number): Limiter
	local hits: { [Player]: { number } } = {}
	Players.PlayerRemoving:Connect(function(p)
		hits[p] = nil
	end)
	return function(player: Player): boolean
		local now = os.clock()
		local list = hits[player] or {}
		hits[player] = list
		while list[1] and now - list[1] > window do
			table.remove(list, 1)
		end
		if #list >= limit then
			return false
		end
		table.insert(list, now)
		return true
	end
end

return RateLimit
