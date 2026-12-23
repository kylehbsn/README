--!strict
-- The "are you sure?" box for opening a new branch, the daily reward, and
-- the red banner shown when this visit can't be saved.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Modal = require(script.Parent.Modal)

local Dialogs = {}

local C = Style.Colour

export type Dialogs = {
	branch: Modal.Dialog,
	daily: Modal.Dialog,
	away: Modal.Dialog,
	banner: Frame,
}

function Dialogs.start(root: Frame, toastArea: Frame): Dialogs
	-- New branch confirmation -------------------------------------------------
	local branch = Modal.dialog(root, "BranchConfirm", "home", C.goldDeep, {
		{
			text = "Not yet",
			colour = C.slate,
			onTap = function()
				Ctx.send("OpenBranch", false)
			end,
		},
		{
			text = "Open it!",
			colour = C.green,
			onTap = function()
				Ctx.send("OpenBranch", true)
			end,
		},
	})
	Ctx.on("BranchPrompt", function(bonus: unknown)
		if type(bonus) ~= "number" then
			return
		end
		branch.show(
			"Open a New Branch?",
			"You'll start again with a rusty van and £15, and lose your upgrades. "
				.. "But you'll earn +"
				.. math.floor(bonus)
				.. "% on everything, for good."
		)
	end)

	-- Daily reward ------------------------------------------------------------------
	local daily = Modal.dialog(root, "DailyReward", "gift", C.green, {
		{
			text = "Claim",
			colour = C.green,
			onTap = function()
				Ctx.send("ClaimDaily")
			end,
		},
	})
	Ctx.on("DailyOffer", function(streak: unknown, amount: unknown)
		if type(streak) ~= "number" or type(amount) ~= "number" then
			return
		end
		daily.show(
			"Daily reward!",
			"Day " .. math.floor(streak) .. " in a row: " .. Economy.formatCash(amount) .. "\nCome back tomorrow for a bigger one!"
		)
	end)

	-- While you were away ---------------------------------------------------------
	local away = Modal.dialog(root, "AwayEarnings", "clock", C.blue, {
		{ text = "Lovely!", colour = C.green, onTap = function() end },
	})
	Ctx.on("OfflineEarnings", function(amount: unknown, seconds: unknown)
		if type(amount) ~= "number" or type(seconds) ~= "number" then
			return
		end
		local h = seconds // 3600
		local m = (seconds % 3600) // 60
		local time = if h > 0 then string.format("%dh %dm", h, m) else string.format("%d minutes", m)
		away.show(
			"While you were away...",
			"Your staff kept frying for " .. time .. " and took " .. Economy.formatCash(amount) .. ".\nIt's in your bank!"
		)
	end)

	-- Save problem banner (stays until they leave) -------------------------------
	-- It sits at the top of the message column, above any toasts.
	local banner = Style.make("Frame", {
		Name = "SaveBanner",
		BackgroundColor3 = C.red,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = -1,
		Visible = false,
		ZIndex = 16,
	}, toastArea)
	Style.corner(banner, 14)
	Style.stroke(banner, Style.darken(C.red, 0.4), 2)
	Style.pad(banner, 10, 14)
	local text = Style.text(banner, {
		name = "Message",
		size = Style.Text.body,
		font = Style.Font.bold,
		colour = C.white,
		autoY = true,
	})
	text.ZIndex = 16
	Ctx.on("SaveStatus", function(message: unknown)
		if type(message) == "string" then
			text.Text = "⚠  " .. message
			banner.Visible = true
		end
	end)

	return { branch = branch, daily = daily, away = away, banner = banner }
end

return Dialogs
