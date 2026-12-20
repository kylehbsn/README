--!strict
-- Likes: walk up to someone else's chippy sign and tap "Like". Each player
-- can like each chippy once a day (remembered in the liker's save). The
-- owner's total is saved too, shown on their sign and on the Best Chippies
-- board on the promenade.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)

local Likes = {}

-- The board: a list of { name, likes } sorted by likes, refreshed on a loop.
export type Row = { name: string, likes: number }

function Likes.startBoard(rows: () -> { Row })
	local board = Build.part(workspace, {
		Name = "LikesBoard",
		Size = Vector3.new(12, 9, 0.5),
		CFrame = CFrame.new(-35.5, 6.5, 15.2),
		Color = Color3.fromRGB(220, 70, 120),
	})
	for _, x in { -40.5, -30.5 } do
		Build.part(workspace, {
			Name = "LikesBoardLeg",
			Size = Vector3.new(0.6, 2.2, 0.6),
			CFrame = CFrame.new(x, 1.1, 15.2),
			Color = Color3.fromRGB(40, 150, 140),
		})
	end
	local label = Build.label(board, Enum.NormalId.Front, "", Color3.new(1, 1, 1))
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingTop = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.Parent = label
	task.spawn(function()
		while board.Parent do
			local list = rows()
			table.sort(list, function(a: Row, b: Row): boolean
				return a.likes > b.likes
			end)
			local lines = { "BEST CHIPPIES (likes)" }
			for i = 1, math.min(#list, Config.Likes.BoardRows) do
				table.insert(lines, i .. ". " .. list[i].name .. "  ♥ " .. list[i].likes)
			end
			if #list == 0 then
				table.insert(lines, "Visit a chippy and like it!")
			end
			table.insert(lines, "Like a chippy at its sign")
			label.Text = table.concat(lines, "\n")
			task.wait(Config.Leaderboard.RefreshSeconds)
		end
	end)
end

return Likes
