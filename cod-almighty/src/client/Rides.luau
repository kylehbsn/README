--!strict
-- The pier's rides and arcade, on this player's screen:
--  * Big wheels turn, all in step with the server clock, so every player sees
--    the same gondola at the same spot. "Ride" sits you in the gondola at the
--    bottom for one full turn (jump to get off early).
--  * "Slide down" takes you up inside the helter skelter and round and round
--    the slide to the bottom.
--  * "Play" on an arcade machine opens Catch the Cod: stop the light on the
--    golden fish. The server keeps the clock and pays any prize.
-- Rides are just for fun and move only your own character, so the server
-- doesn't need to be involved; your movement replicates as usual.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Ctx = require(script.Parent.Ctx)
local Style = require(script.Parent.Style)
local Modal = require(script.Parent.Modal)
local Sounds = require(script.Parent.Sounds)

local Rides = {}

local WHEEL_PERIOD = 36 -- seconds for one turn of the big wheel
local UP = Vector3.new(0, 1, 0)

local player = Players.LocalPlayer

-- Big wheels ------------------------------------------------------------------

type Spinner = { part: BasePart, rel: CFrame }
-- A car part hangs from its pivot (on the rim) and stays upright: it sits
-- `offset` from the pivot wherever the wheel has turned it to.
type Hanger = { part: BasePart, anchor: Vector3, rot: CFrame, offset: Vector3 }
type Wheel = {
	hub: BasePart,
	hubCF: CFrame,
	spinners: { Spinner },
	gondolas: { Hanger },
	parts: { BasePart },
	cframes: { CFrame },
	dirty: boolean,
}

local wheels: { [BasePart]: Wheel } = {}

local function wheelAngle(t: number): number
	return (t % WHEEL_PERIOD) / WHEEL_PERIOD * math.pi * 2
end

-- Collects the wheel's turning parts from where the server built them
-- (each part carries its resting place as attributes, so this gives the
-- same answer however often it runs, even after parts stream out and in).
local function collect(w: Wheel)
	local folder = w.hub.Parent
	w.spinners, w.gondolas, w.parts, w.cframes = {}, {}, {}, {}
	if not folder then
		return
	end
	for _, p in folder:GetChildren() do
		if not p:IsA("BasePart") then
			continue
		end
		local rest = p:GetAttribute("Rest")
		local pivot = p:GetAttribute("Pivot")
		local hang = p:GetAttribute("Hang")
		if typeof(rest) == "CFrame" then
			table.insert(w.spinners, { part = p, rel = rest })
			table.insert(w.parts, p)
		elseif typeof(pivot) == "Vector3" and typeof(hang) == "Vector3" then
			table.insert(w.gondolas, {
				part = p,
				anchor = w.hubCF:PointToObjectSpace(pivot),
				rot = CFrame.identity,
				offset = hang,
			})
			table.insert(w.parts, p)
		end
	end
end

local function addWheel(inst: Instance)
	if not inst:IsA("BasePart") or wheels[inst] then
		return
	end
	local hub = inst :: BasePart
	local folder = hub.Parent
	if not folder then
		return
	end
	local w: Wheel = { hub = hub, hubCF = hub.CFrame, spinners = {}, gondolas = {}, parts = {}, cframes = {}, dirty = true }
	wheels[hub] = w
	-- parts arriving or leaving (streaming): gather them again
	local function mark()
		w.dirty = true
	end
	folder.ChildAdded:Connect(mark)
	folder.ChildRemoved:Connect(mark)
end

local function gondolaPos(w: Wheel, g: Hanger, angle: number): Vector3
	return (w.hubCF * CFrame.Angles(angle, 0, 0) * CFrame.new(g.anchor)).Position + g.offset
end

local function spinWheels()
	local camera = workspace.CurrentCamera
	local t = workspace:GetServerTimeNow()
	local angle = wheelAngle(t)
	local turn = CFrame.Angles(angle, 0, 0)
	for hub, w in wheels do
		if not hub:IsDescendantOf(workspace) then
			wheels[hub] = nil
			continue
		end
		if camera and (camera.CFrame.Position - w.hubCF.Position).Magnitude > 350 then
			continue
		end
		if w.dirty then
			w.dirty = false
			collect(w)
		end
		local i = 0
		for _, s in w.spinners do
			i += 1
			w.cframes[i] = w.hubCF * turn * s.rel
		end
		for _, g in w.gondolas do
			i += 1
			w.cframes[i] = g.rot + gondolaPos(w, g, angle)
		end
		workspace:BulkMoveTo(w.parts, w.cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Riding ----------------------------------------------------------------------

local riding = false

local function body(): (Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

-- Moves your character along `path(elapsed)` until it returns nil, the
-- character goes, or (if `jumpOff`) you jump. Then puts you down at `exit`.
local function ride(path: (number) -> CFrame?, exit: () -> CFrame, seated: boolean, jumpOff: boolean)
	local humanoid, root = body()
	if riding or not humanoid or not root then
		return
	end
	riding = true
	local started = os.clock()
	local jumped = false
	local jumpConn = humanoid:GetPropertyChangedSignal("Jump"):Connect(function()
		if jumpOff and humanoid.Jump and os.clock() - started > 0.5 then
			jumped = true
		end
	end)
	local conn: RBXScriptConnection
	local function finish()
		conn:Disconnect()
		jumpConn:Disconnect()
		if root:IsDescendantOf(workspace) then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = exit()
		end
		humanoid.Sit = false
		riding = false
	end
	conn = RunService.PreSimulation:Connect(function()
		if not root:IsDescendantOf(workspace) or humanoid.Health <= 0 then
			finish()
			return
		end
		local cf = if jumped then nil else path(os.clock() - started)
		if not cf then
			finish()
			return
		end
		if seated and not humanoid.Sit then
			humanoid.Sit = true
		end
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = cf
	end)
end

local function rideWheel(prompt: ProximityPrompt)
	local folder = prompt.Parent and prompt.Parent.Parent
	local w: Wheel? = nil
	for hub, wheel in wheels do
		if hub.Parent == folder then
			w = wheel
		end
	end
	if not w then
		return
	end
	local wheel = w :: Wheel
	if wheel.dirty then
		wheel.dirty = false
		collect(wheel)
	end
	-- board the gondola nearest the bottom right now
	local angle0 = wheelAngle(workspace:GetServerTimeNow())
	local best: Hanger? = nil
	local lowest = math.huge
	for _, g in wheel.gondolas do
		if g.part.Name ~= "Gondola" then
			continue -- board the car itself, not its roof or arms
		end
		local y = gondolaPos(wheel, g, angle0).Y
		if y < lowest then
			lowest = y
			best = g
		end
	end
	if not best then
		return
	end
	local g = best :: Hanger
	local step = (prompt.Parent :: BasePart).CFrame
	local facing = CFrame.lookAt(Vector3.zero, -wheel.hubCF.RightVector)
	local t0 = workspace:GetServerTimeNow()
	ride(function(elapsed: number): CFrame?
		if elapsed > WHEEL_PERIOD then
			return nil
		end
		local pos = gondolaPos(wheel, g, wheelAngle(t0 + elapsed))
		return facing + pos + UP * 1.9
	end, function(): CFrame
		return step + UP * 3
	end, true, true)
end

local function slide(prompt: ProximityPrompt)
	local tower = prompt.Parent
	if not tower or not tower:IsA("BasePart") then
		return
	end
	-- the ride's shape comes from attributes on the part with the prompt
	-- (the door at the foot of the tower), with the old small tower's
	-- numbers as a fallback
	local function num(name: string, default: number): number
		local v = tower:GetAttribute(name)
		return if type(v) == "number" then v else default
	end
	local nTurns = num("Turns", 2.5)
	local topY = num("Top", 12)
	local R = num("SlideR", 3.1)
	local start = num("Start", 0)
	local CLIMB, SLIDE = num("Climb", 1.2), num("Slide", 4.2)
	local exitR = num("ExitR", 4.6)
	local c = tower:GetAttribute("Centre")
	local centre: Vector3, deck: number
	if typeof(c) == "Vector3" then
		centre, deck = c, c.Y
	else
		centre = tower.Position
		deck = centre.Y - tower.Size.X / 2
	end
	local function at(s: number): Vector3
		local a = start + s * nTurns * math.pi * 2
		local h = topY - 1 - s * (topY - 2)
		return Vector3.new(centre.X + math.cos(a) * R, deck + h + 1.6, centre.Z + math.sin(a) * R)
	end
	local played = false
	ride(function(elapsed: number): CFrame?
		if elapsed < CLIMB then
			-- up the stairs inside the tower
			local y = deck + 3 + (topY - 2) * (elapsed / CLIMB)
			return CFrame.new(centre.X, y, centre.Z)
		end
		local s = (elapsed - CLIMB) / SLIDE
		if s >= 1 then
			return nil
		end
		if not played then
			played = true
			Sounds.play("Whoosh")
		end
		-- ease in, so you pick up speed
		local e = s * s * (3 - 2 * s) * 0.4 + s * 0.6
		local pos = at(e)
		local ahead = at(math.min(1, e + 0.02))
		local dir = Vector3.new(ahead.X - pos.X, 0, ahead.Z - pos.Z)
		if dir.Magnitude < 1e-3 then
			return CFrame.new(pos)
		end
		return CFrame.lookAt(pos, pos + dir)
	end, function(): CFrame
		local a = start + nTurns * math.pi * 2
		local out = Vector3.new(centre.X + math.cos(a) * exitR, deck + 3, centre.Z + math.sin(a) * exitR)
		return CFrame.new(out)
	end, true, false)
end

-- Catch the Cod -----------------------------------------------------------------

type ArcadeUi = { open: () -> () }

local function arcadeUi(root: GuiObject, toast: (string, Color3, string?) -> ()): ArcadeUi
	local C = Style.Colour
	local a = Config.Arcade
	local panel = Modal.create(root, {
		name = "Arcade",
		title = "Catch the Cod",
		icon = "star",
		accent = C.purple,
		max = Vector2.new(560, 330),
		scroll = false,
	})
	local info = Style.text(panel.body, {
		name = "Info",
		text = "Stop the light on the golden fish!",
		size = Style.Text.label,
		font = Style.Font.bold,
		align = Enum.TextXAlignment.Center,
		order = 1,
	})
	local row = Style.make("Frame", {
		Name = "Lights",
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundTransparency = 1,
		LayoutOrder = 2,
	}, panel.body)
	Style.list(row, true, 6, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
	local lamps: { Frame } = {}
	for i = 1, a.Lights do
		local gold = i == a.Gold
		local lamp = Style.make("Frame", {
			Name = "Fish" .. i,
			Size = UDim2.new(1 / a.Lights, -6, 1, 0),
			BackgroundColor3 = if gold then C.goldDeep else C.slate,
			LayoutOrder = i,
		}, row)
		Style.corner(lamp, 26)
		Style.stroke(lamp, if gold then C.gold else C.navyLight, 3)
		lamps[i] = lamp
	end
	local button = Style.button(panel.body, { text = "STOP!", colour = C.red, order = 3, name = "Stop" })

	local game: { started: number, step: number }? = nil
	local frozen: number? = nil
	local busy = false

	local function light(n: number)
		for i, lamp in lamps do
			local gold = i == a.Gold
			local on = i == n
			lamp.BackgroundColor3 = if on then (if gold then C.gold else C.mint) elseif gold then C.goldDeep else C.slate
		end
	end

	local function begin()
		if busy then
			return
		end
		busy = true
		local ok, answer = Ctx.invoke("Arcade", "start")
		busy = false
		if not ok or answer == nil then
			return
		end
		if type(answer) == "string" then
			info.Text = answer
			return
		end
		game = { started = answer.started, step = answer.step }
		frozen = nil
		info.Text = "Stop the light on the golden fish!"
		Style.setButton(button, "STOP!", C.red)
	end

	local function stop()
		local g = game
		if busy or not g then
			return
		end
		local tapped = workspace:GetServerTimeNow()
		frozen = Economy.arcadeLight(tapped - g.started)
		game = nil
		busy = true
		local ok, result = Ctx.invoke("Arcade", "stop", tapped)
		busy = false
		if ok and type(result) == "table" then
			frozen = result.light
			if result.won and result.prize > 0 then
				info.Text = "You caught the golden cod! +" .. Economy.formatCash(result.prize)
				Sounds.play("ArcadeWin")
				toast("Arcade prize: +" .. Economy.formatCash(result.prize), C.gold, "star")
			elseif result.won then
				info.Text = "Golden! (Prizes again in " .. tostring(result.wait) .. "s)"
				Sounds.play("ArcadeWin")
			elseif math.abs(result.light - a.Gold) == 1 then
				info.Text = "So close! Have another go."
				Sounds.play("ArcadeMiss")
			else
				info.Text = "Missed! Have another go."
				Sounds.play("ArcadeMiss")
			end
		end
		Style.setButton(button, "PLAY AGAIN", C.green)
	end

	button.Activated:Connect(function()
		if game then
			stop()
		else
			begin()
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not panel.isOpen() then
			return
		end
		local g = game
		if g then
			light(Economy.arcadeLight(workspace:GetServerTimeNow() - g.started))
		elseif frozen then
			light(frozen)
		end
	end)

	panel.onClose(function()
		game = nil
	end)

	return {
		open = function()
			if not panel.isOpen() then
				panel.open()
			end
			begin()
		end,
	}
end

function Rides.start(root: GuiObject, toast: (string, Color3, string?) -> ())
	if not Ctx.live then
		return
	end
	for _, hub in CollectionService:GetTagged("BigWheel") do
		addWheel(hub)
	end
	CollectionService:GetInstanceAddedSignal("BigWheel"):Connect(addWheel)
	CollectionService:GetInstanceRemovedSignal("BigWheel"):Connect(function(hub)
		wheels[hub :: BasePart] = nil
	end)
	RunService.RenderStepped:Connect(spinWheels)

	local arcade = arcadeUi(root, toast)
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if who ~= player then
			return
		end
		local kind = prompt:GetAttribute("PromptKind")
		if kind == "wheel" then
			rideWheel(prompt)
		elseif kind == "helter" then
			slide(prompt)
		elseif kind == "arcade" then
			arcade.open()
		end
	end)
end

return Rides
