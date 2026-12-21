--!strict
-- Server leaderboard for lifetime earnings: shown in Roblox's player list
-- (leaderstats) and on a big board on the promenade.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Build = require(script.Parent.Build)

local Leaderboard = {}

local values: { [Player]: IntValue } = {}

-- Called by the game whenever a player's lifetime earnings change.
function Leaderboard.set(player: Player, totalEarned: number)
	local v = values[player]
	if not v then
		local stats = Instance.new("Folder")
		stats.Name = "leaderstats" -- must be lowercase for Roblox to show it
		v = Instance.new("IntValue")
		v.Name = "Earned"
		v.Parent = stats
		stats.Parent = player
		values[player] = v
	end
	local value = math.floor(totalEarned)
	if v.Value ~= value then
		v.Value = value
	end
end

local function buildBoard(): TextLabel
	local board = Build.part(workspace, {
		Name = "LeaderboardBoard",
		Size = Vector3.new(12, 9, 0.5),
		CFrame = CFrame.new(106, 6.5, 15.2),
		Color = Color3.fromRGB(30, 90, 170),
	})
	for _, x in { 101, 111 } do
		Build.part(workspace, {
			Name = "LeaderboardLeg",
			Size = Vector3.new(0.6, 2.2, 0.6),
			CFrame = CFrame.new(x, 1.1, 15.2),
			Color = Color3.fromRGB(40, 150, 140),
		})
	end
	-- Front face (-Z) faces the plots and the promenade walkers
	local label = Build.label(board, Enum.NormalId.Front, "", Color3.new(1, 1, 1))
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingTop = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.Parent = label
	return label
end

function Leaderboard.start()
	Players.PlayerRemoving:Connect(function(p)
		values[p] = nil
	end)
	local label = buildBoard()
	task.spawn(function()
		while true do
			local rows: { { name: string, earned: number } } = {}
			for p, v in values do
				if p.Parent then
					table.insert(rows, { name = p.DisplayName, earned = v.Value })
				end
			end
			table.sort(rows, function(a: { name: string, earned: number }, b: { name: string, earned: number })
				return a.earned > b.earned
			end)
			local lines = { "TOP CHIPPIES (total earned)" }
			for i = 1, math.min(#rows, Config.Leaderboard.Rows) do
				table.insert(lines, i .. ". " .. rows[i].name .. "  " .. Economy.formatCash(rows[i].earned))
			end
			if #rows == 0 then
				table.insert(lines, "Nobody yet. Get frying!")
			end
			label.Text = table.concat(lines, "\n")
			task.wait(Config.Leaderboard.RefreshSeconds)
		end
	end)
end

return Leaderboard
