--!nocheck
-- Cloud layout test: builds the real interface on a Roblox server at one
-- screen size, opens every screen in turn, and reports where every piece
-- landed (as measured by the Roblox engine) plus any problems found:
--   offscreen   - part of something visible is off the screen
--   overlap     - two HUD blocks cover each other
--   textcut     - text doesn't fit its box (and isn't deliberately shortened)
--   tinytext    - text smaller than 11 pixels on screen
--   smalltap    - a button smaller than 44 points on a touch screen
--   thumbzone   - a HUD block sits where thumbs rest on a touch screen
-- tools/ui_test.sh puts a line in front of this script that sets SCREEN.


local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextService = game:GetService("TextService")

-- selene: allow(undefined_variable)
local S = SCREEN -- { name, w, h, top, bottom, left, right, touch }
require(game.ServerScriptService.Server.Remotes)
local Config = require(ReplicatedStorage.Shared.Config)
local Client = game.StarterPlayer.StarterPlayerScripts.Client
local Ctx = require(Client.Ctx)
local Responsive = require(Client.Responsive)
local Interface = require(Client.Interface)

-- Fake player and server answers ---------------------------------------------
local fake = Instance.new("Folder")
fake.Name = "FakePlayer"
local ATTRS = {
	-- late-game numbers: the longest text the money card has to fit
	Cash = 36388400,
	Till = 35187,
	Income = 17306,
	Stage = "Kiosk",
	StageOwned = 7,
	StageTotal = 12,
	NextStage = "Shop",
	Branches = 1,
	Tester = true,
	TutorialDone = false,
	Setting_music = true,
	Setting_sound = false,
	PassTestMode = "real",
}
for k, v in ATTRS do
	fake:SetAttribute(k, v)
end
Ctx.player = fake
Ctx.userId = 1
Ctx.live = false
Ctx.touch = S.touch
Ctx.replies.GetShop = function()
	local list = {}
	for i, p in Config.Passes do
		table.insert(list, { key = p.key, kind = "pass", id = p.id, name = p.name, description = p.description, owned = i == 2 })
	end
	for _, p in Config.Products do
		table.insert(list, { key = p.key, kind = p.kind, id = p.id, name = p.name, description = p.description, amount = if p.kind == "cash" then 25000 else nil })
	end
	return list
end
Ctx.replies.GetGoals = function()
	local list = {}
	for i, g in Config.Goals.List do
		table.insert(list, { text = g.text, progress = math.floor(g.target * ((i * 0.23) % 1)), target = g.target, done = i % 4 == 0, reward = 500 * i })
	end
	return list
end
Ctx.replies.GetStats = function()
	return { totalEarned = 4825000, branches = 1, bonus = 25, upgradesBought = 58, gullsShooed = 143, vipsServed = 12, playSeconds = 15300, streak = 4, perfectFries = 31, likes = 7 }
end
Ctx.replies.GetLook = function()
	-- a Kiosk-stage player: some choices still locked
	local Decor = require(ReplicatedStorage.Shared.Decor)
	local Economy = require(ReplicatedStorage.Shared.Economy)
	local state = Economy.newState()
	for _, u in Config.Upgrades do
		if u.kind == "stage" and u.unlocks == "Kiosk" then
			state.owned[u.id] = true
		end
	end
	state.look.items.planters = true
	return Decor.view(state)
end
Ctx.replies.SetLook = Ctx.replies.GetLook

-- Screen ---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "LayoutTest"
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = StarterGui
local screen = Instance.new("Frame")
screen.Name = "Screen"
screen.BackgroundTransparency = 1
screen.Position = UDim2.fromOffset(S.left, S.top)
screen.Size = UDim2.fromOffset(S.w - S.left - S.right, S.h - S.top - S.bottom)
screen.Parent = gui

-- Roblox's top bar: its buttons take the left ~175 points of the safe area,
-- the rest of the bar is free (landscape phones put the HUD there)
local ROBLOX_BUTTONS = 175
if S.touch and S.w > S.h then
	Responsive.topbarOverride = { left = ROBLOX_BUTTONS, right = S.w - S.left - S.right, height = S.top }
end
local ui = Interface.build(screen)
task.wait(0.5)
local origin = screen.AbsolutePosition - Vector2.new(S.left, S.top) -- top-left of the whole device

-- Measuring ------------------------------------------------------------------
local function hex(c)
	return string.format("%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function r1(n)
	return math.floor(n * 10 + 0.5) / 10
end

local function visible(o)
	local x = o
	while x and x ~= screen do
		if x:IsA("GuiObject") and not x.Visible then
			return false
		end
		x = x.Parent
	end
	return true
end

local function intersect(a, b)
	if not a then
		return b
	end
	local x0, y0 = math.max(a[1], b[1]), math.max(a[2], b[2])
	local x1, y1 = math.min(a[1] + a[3], b[1] + b[3]), math.min(a[2] + a[4], b[2] + b[4])
	return { x0, y0, math.max(0, x1 - x0), math.max(0, y1 - y0) }
end

local function dump(stateName)
	local els, problems = {}, {}
	local scale = Responsive.info().scale
	local function rect(o)
		local p, s = o.AbsolutePosition - origin, o.AbsoluteSize
		return { r1(p.X), r1(p.Y), r1(s.X), r1(s.Y) }
	end
	local function walk(parent, clip)
		local kids = {}
		for i, c in parent:GetChildren() do
			if c:IsA("GuiObject") and c.Visible then
				table.insert(kids, { c = c, i = i })
			end
		end
		table.sort(kids, function(a, b)
			if a.c.ZIndex ~= b.c.ZIndex then
				return a.c.ZIndex < b.c.ZIndex
			end
			return a.i < b.i
		end)
		for _, k in kids do
			local o = k.c
			local e = { n = o.Name, k = o.ClassName, r = rect(o), clip = clip }
			if o.BackgroundTransparency < 1 then
				e.bg = hex(o.BackgroundColor3)
				e.bt = r1(o.BackgroundTransparency)
			end
			local corner = o:FindFirstChildOfClass("UICorner")
			if corner then
				e.cr = corner.CornerRadius.Offset * scale + corner.CornerRadius.Scale * math.min(o.AbsoluteSize.X, o.AbsoluteSize.Y)
			end
			for _, st in o:GetChildren() do
				if st:IsA("UIStroke") and st.Enabled then
					local entry = { hex(st.Color), r1(st.Thickness * scale), r1(st.Transparency) }
					if st.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
						e.st = entry
					else
						e.ts = entry
					end
				end
			end
			local g = o:FindFirstChildOfClass("UIGradient")
			if g and g.Enabled then
				local kp = g.Color.Keypoints
				e.gr = { hex(kp[1].Value), hex(kp[#kp].Value), g.Rotation }
			end
			if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
				if o.Text ~= "" and o.TextTransparency < 1 then
					e.t = o.Text
					e.tc = hex(o.TextColor3)
					e.tt = r1(o.TextTransparency)
					e.ff = string.match(o.FontFace.Family, "families/(%w+)") or "?"
					e.fw = o.FontFace.Weight.Value
					e.ax = o.TextXAlignment.Name
					e.ay = o.TextYAlignment.Name
					e.wr = o.TextWrapped
					local tb = o.TextBounds
					e.tb = { r1(tb.X), r1(tb.Y) }
					local pad = o:FindFirstChildOfClass("UIPadding")
					if pad then
						local sx, sy = o.AbsoluteSize.X / scale, o.AbsoluteSize.Y / scale
						e.pd = {
							r1((pad.PaddingTop.Offset + pad.PaddingTop.Scale * sy) * scale),
							r1((pad.PaddingRight.Offset + pad.PaddingRight.Scale * sx) * scale),
							r1((pad.PaddingBottom.Offset + pad.PaddingBottom.Scale * sy) * scale),
							r1((pad.PaddingLeft.Offset + pad.PaddingLeft.Scale * sx) * scale),
						}
					end
					local size = if o.TextScaled then nil else o.TextSize * scale
					if o.TextScaled then
						-- find the size the engine chose: the biggest that fits the box
						local box = o.AbsoluteSize / scale
						if pad then
							box -= Vector2.new(pad.PaddingLeft.Offset + pad.PaddingRight.Offset, pad.PaddingTop.Offset + pad.PaddingBottom.Offset)
						end
						local limit = o:FindFirstChildOfClass("UITextSizeConstraint")
						local lo, hi = 1, if limit then limit.MaxTextSize else 100
						while lo < hi do
							local mid = math.ceil((lo + hi) / 2)
							local params = Instance.new("GetTextBoundsParams")
							params.Text = o.Text
							params.Font = o.FontFace
							params.Size = mid
							params.Width = if o.TextWrapped then box.X else 100000
							local ok, b = pcall(TextService.GetTextBoundsAsync, TextService, params)
							if ok and b.X <= box.X + 0.5 and b.Y <= box.Y + 0.5 then
								lo = mid
							else
								hi = mid - 1
							end
						end
						size = lo * scale
					end
					e.sz = r1(size)
					if o.TextTransparency < 1 then
						if not o.TextFits and o.TextTruncate == Enum.TextTruncate.None then
							table.insert(problems, { "textcut", o:GetFullName(), o.Text })
						elseif not o.TextFits then
							e.trunc = true
						end
						if size < 11 and string.len(o.Text) > 0 then
							table.insert(problems, { "tinytext", o:GetFullName(), r1(size) })
						end
					end
				end
			end
			if o:IsA("ImageLabel") or o:IsA("ImageButton") then
				if o.Image ~= "" and o.ImageTransparency < 1 then
					e.im = string.match(o.Image, "%d+")
					e.ic = hex(o.ImageColor3)
				end
			end
			if o:IsA("GuiButton") and S.touch and o.Active ~= false then
				local s = o.AbsoluteSize
				if math.min(s.X, s.Y) < 43.5 and o.Name ~= "Root" and not string.find(o.Name, "Backdrop") then
					table.insert(problems, { "smalltap", o:GetFullName(), r1(s.X) .. "x" .. r1(s.Y) })
				end
			end
			-- offscreen (ignore full-screen layers and things clipped away)
			local rr = e.r
			local shown = intersect(clip, rr)
			if
				not string.find(o.Name, "Backdrop") -- deliberately reaches past the edges
				and shown[3] > 1
				and shown[4] > 1
				and (shown[1] < -0.5 or shown[2] < -0.5 or shown[1] + shown[3] > S.w + 0.5 or shown[2] + shown[4] > S.h + 0.5)
			then
				table.insert(problems, { "offscreen", o:GetFullName(), table.concat(rr, ",") })
			end
			table.insert(els, e)
			local childClip = clip
			if o:IsA("ScrollingFrame") or o.ClipsDescendants then
				childClip = intersect(clip, rr)
			end
			walk(o, childClip)
		end
	end
	walk(screen, nil)

	-- HUD blocks must not cover each other
	local blocks = {}
	for _, d in screen:GetDescendants() do
		if d:IsA("GuiObject") and d:GetAttribute("HudBlock") and visible(d) then
			table.insert(blocks, { d.Name, rect(d), d })
		end
	end
	for i = 1, #blocks do
		for j = i + 1, #blocks do
			local a, b = blocks[i][2], blocks[j][2]
			local o = intersect(a, b)
			local nested = blocks[i][3]:IsAncestorOf(blocks[j][3]) or blocks[j][3]:IsAncestorOf(blocks[i][3])
			if o[3] > 1 and o[4] > 1 and not nested then
				table.insert(problems, { "overlap", blocks[i][1] .. " / " .. blocks[j][1], table.concat(o, ",") })
			end
		end
	end
	-- nothing may spill out of a HUD block or a panel
	for _, d in screen:GetDescendants() do
		if d:IsA("GuiObject") and visible(d) and d.AbsoluteSize.X > 0 then
			local box = d.Parent
			while box and box ~= screen and not (box:IsA("GuiObject") and (box:GetAttribute("HudBlock") or box:FindFirstChild("Header"))) do
				box = box.Parent
			end
			if box and box ~= screen and box ~= d then
				local a, b = rect(d), rect(box)
				local slack = 2
				if a[1] < b[1] - slack or a[2] < b[2] - slack or a[1] + a[3] > b[1] + b[3] + slack or a[2] + a[4] > b[2] + b[4] + slack then
					-- scrolled-away rows inside a panel body are fine
					local inScroll = d:FindFirstAncestorWhichIsA("ScrollingFrame") ~= nil
					-- mid-pulse (a deliberate little grow) doesn't count
					local fx = d:FindFirstChild("FxScale")
					local stroked = fx ~= nil and math.abs(fx.Scale - 1) > 0.001
					if not inScroll and not stroked and not string.find(d.Name, "Backdrop") then
						table.insert(problems, { "spill", d:GetFullName(), table.concat(a, ",") .. " outside " .. box.Name })
					end
				end
			end
		end
	end
	-- thumbs: Roblox's thumbstick (bottom-left) and jump button (bottom-right)
	if S.touch then
		-- Roblox's own sizes: jump 70 at (-95, -90) on small screens,
		-- 120 at (-170, -140) otherwise (plus a little room around it)
		local small = math.min(S.w, S.h) <= 500
		local js = if small then 70 else 120
		local jx = S.w - S.right - (if small then 95 else 170)
		local jy = S.h - S.bottom - (if small then 90 else 140)
		local zones = {
			{ "roblox buttons", { 0, 0, S.left + ROBLOX_BUTTONS, S.top } },
			{ "thumbstick", { 0, S.h - 200, math.min(S.w * 0.4, 260), 200 } },
			{ "jump", { jx - 10, jy - 10, js + 20, js + 20 } },
		}
		for _, b in blocks do
			for _, z in zones do
				local o = intersect(b[2], z[2])
				if o[3] > 1 and o[4] > 1 then
					table.insert(problems, { "thumbzone", b[1] .. " / " .. z[1], table.concat(o, ",") })
				end
			end
		end
	end
	return { state = stateName, els = els, problems = problems }
end

-- Screens to visit ----------------------------------------------------------
local states = {}
local function capture(name)
	task.wait(0.45) -- let tweens settle
	table.insert(states, dump(name))
end

local now = 1000
workspace:SetAttribute("NextRushAt", now + 754)
workspace:SetAttribute("RushEndsAt", nil)
ui.hud.setRush(now)
ui.hud.toast("Bought a Second Fryer!", Color3.fromRGB(56, 186, 98), "check")
ui.hud.toast("A VIP tipped you £1,200. Smashing!", Color3.fromRGB(255, 200, 50), "coin")
capture("hud")

workspace:SetAttribute("RushEndsAt", now + 179)
ui.hud.setRush(now)
ui.gulls.warn()
ui.gulls.showShoo(true)
capture("rush+gulls")
ui.gulls.showShoo(false)
workspace:SetAttribute("RushEndsAt", nil)
ui.hud.setRush(now)

for _, key in { "shop", "goals", "stats", "style", "settings", "test" } do
	ui.panels[key].open()
	task.wait(0.6) -- shop asks Roblox for prices
	capture(key)
	ui.panels[key].close()
end
Ctx.fire("DailyOffer", 4, 2500)
capture("daily")
ui.dialogs.daily.hide()
Ctx.fire("BranchPrompt", 25)
capture("branch")
ui.dialogs.branch.hide()
Ctx.fire("OfflineEarnings", 18250, 3 * 3600 + 20 * 60)
capture("away")
ui.dialogs.away.hide()
task.wait(0.3)
ui.celebrate.stage("Shop")
Ctx.fire("SaveStatus", "Roblox couldn't load your save just now. Your old progress is safe, but this visit WON'T be saved. Please rejoin later.")
capture("stage+save")

local info = Responsive.info()
return HttpService:JSONEncode({
	screen = S,
	scale = info.scale,
	layout = info.layout,
	design = { info.size.X, info.size.Y },
	states = states,
})
