--!strict
-- Settings: music and sound on/off. Saved on the server with your game.

local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Modal = require(script.Parent.Modal)

local Settings = {}

local C = Style.Colour

function Settings.start(root: Frame, menuButton: GuiButton)
	local panel = Modal.create(root, {
		name = "SettingsPanel",
		title = "Settings",
		icon = "gear",
		accent = C.slate,
		max = Vector2.new(520, 360),
	})
	local body = panel.body

	local function toggle(name: string, label: string, hint: string, icon: string, order: number)
		-- the whole row is one big button
		local f = Style.make("TextButton", {
			Name = "Setting_" .. name,
			BackgroundColor3 = C.card,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 76),
		}, body)
		Style.corner(f, Style.Radius.md)
		Style.stroke(f, C.line, 1.5)
		Style.interact(f)
		local badge = Style.make("Frame", {
			Name = "Badge",
			Size = UDim2.fromOffset(44, 44),
			Position = UDim2.new(0, 14, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = C.blue,
		}, f)
		Style.corner(badge, 12)
		local ic = Style.icon(badge, icon, 26)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.fromScale(0.5, 0.5)
		local t = Style.text(f, {
			name = "Label",
			text = label,
			size = Style.Text.label,
			font = Style.Font.heavy,
			box = UDim2.new(1, -170, 0, 24),
		})
		t.Position = UDim2.fromOffset(70, 12)
		local h = Style.text(f, {
			name = "Hint",
			text = hint,
			size = Style.Text.small,
			font = Style.Font.medium,
			colour = C.muted,
			box = UDim2.new(1, -170, 0, 20),
		})
		h.Position = UDim2.fromOffset(70, 38)
		h.TextTruncate = Enum.TextTruncate.AtEnd
		local key = "Setting_" .. name
		local sw, set = Style.switch(f)
		f.Activated:Connect(function()
			local on = Ctx.attr(key) ~= false
			Ctx.send("SetSetting", name, not on)
			-- show it straight away; the server's answer follows
			Ctx.player:SetAttribute(key, not on)
		end)
		sw.AnchorPoint = Vector2.new(1, 0.5)
		sw.Position = UDim2.new(1, -14, 0.5, 0)
		local function show()
			set(Ctx.attr(key) ~= false)
		end
		Ctx.watch({ key }, show)
		show()
	end
	toggle("music", "Music", "The seaside tune", "music", 1)
	toggle("sound", "Sound effects", "Tills, gulls and cheers", "sound", 2)
	menuButton.Activated:Connect(function()
		panel.toggle()
	end)
	return panel
end

return Settings
