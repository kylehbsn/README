--!strict
-- Roblox badges for milestones. Badge IDs live in Config.Badges (0 = not
-- made yet, so it's skipped). Checked on join and every few seconds; each
-- badge is only asked about once per visit, and every call is wrapped so a
-- Roblox hiccup never breaks the game.

local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)

local Badges = {}

local STAGE_INDEX = { Van = 1, Kiosk = 2, Shop = 3, Pier = 4 }

-- Has this save earned the badge? (pure, so tests can check it)
function Badges.earned(key: string, state: Economy.State): boolean
	local stage = STAGE_INDEX[Economy.currentStage(state)] or 1
	if key == "welcome" then
		return true
	elseif key == "kiosk" then
		return stage >= 2 or state.branches >= 1
	elseif key == "shop" then
		return stage >= 3 or state.branches >= 1
	elseif key == "pier" then
		return stage >= 4
	elseif key == "branch" then
		return state.branches >= 1
	elseif key == "millionaire" then
		return state.totalEarned >= 1e6
	elseif key == "gulls" then
		return state.stats.gullsShooed >= 100
	elseif key == "perfect" then
		return state.stats.perfectFries >= 25
	elseif key == "liked" then
		return state.stats.likes >= 10
	end
	return false
end

local done: { [Player]: { [number]: boolean } } = {}

function Badges.check(player: Player, state: Economy.State)
	local mine = done[player]
	if not mine then
		mine = {}
		done[player] = mine
	end
	for _, b in Config.Badges do
		if b.id ~= 0 and not mine[b.id] and Badges.earned(b.key, state) then
			mine[b.id] = true -- don't ask again this visit, even if it fails
			task.spawn(function()
				local okHas, has = pcall(BadgeService.UserHasBadgeAsync, BadgeService, player.UserId, b.id)
				if okHas and not has and player.Parent then
					pcall(BadgeService.AwardBadgeAsync, BadgeService, player.UserId, b.id)
				end
			end)
		end
	end
end

function Badges.forget(player: Player)
	done[player] = nil
end

return Badges
