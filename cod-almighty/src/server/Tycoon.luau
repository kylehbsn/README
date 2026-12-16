--!strict
-- Glues players, plots, customers and the economy together.
-- The server decides everything: the client only shows what it is told.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local World = require(script.Parent.World)
local Plot = require(script.Parent.Plot)
local Customers = require(script.Parent.Customers)
local Remotes = require(script.Parent.Remotes)
local TestMenu = require(script.Parent.TestMenu)
local ErrorLog = require(script.Parent.ErrorLog)

type Session = {
	player: Player,
	state: Economy.State,
	plot: Plot.Plot,
	queue: Customers.Queue?,
	lastPay: number,
	lastTooDear: number,
	connections: { RBXScriptConnection },
}

local Tycoon = {}

local plots: { Plot.Plot } = {}
local sessions: { [Player]: Session } = {}

local function notify(player: Player, kind: string, text: string)
	Remotes.Notify:FireClient(player, kind, text)
end

local function publish(s: Session)
	local p = s.player
	p:SetAttribute("Cash", math.floor(s.state.cash))
	p:SetAttribute("Till", math.floor(s.state.till))
	p:SetAttribute("Income", Economy.incomePerSecond(s.state))
	p:SetAttribute("Stage", Economy.currentStage(s.state))
end

local function freePlot(): Plot.Plot?
	for _, plot in plots do
		if plot.owner == nil then
			return plot
		end
	end
	return nil
end

local function onButton(player: Player, id: string)
	local s = sessions[player]
	if not s then
		return
	end
	local ok, reason = Economy.buy(s.state, id)
	if ok then
		local u = Economy.getUpgrade(id)
		s.plot:refresh(s.state)
		publish(s)
		if u then
			notify(player, "buy", "Bought " .. u.name .. "!")
			if u.kind == "stage" and u.unlocks and not Config.EnabledStages[u.unlocks] then
				notify(player, "info", "The " .. u.unlocks .. " arrives in the next update. Champion!")
			end
		end
	elseif reason == "cash" then
		local now = os.clock()
		if now - s.lastTooDear > 3 then
			s.lastTooDear = now
			notify(player, "warn", "Not enough cash yet. Pop to the till!")
		end
	end
end

local function onTill(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	local amount = Economy.collectTill(s.state)
	if amount > 0 then
		s.plot:refreshButtons(s.state)
		s.plot:refreshTill(s.state)
		publish(s)
		notify(player, "cash", "+" .. Economy.formatCash(amount))
	end
end

local function placeCharacter(plot: Plot.Plot, character: Model)
	task.spawn(function()
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root and character.Parent then
			task.wait() -- let Roblox finish its own spawn placement first
			character:PivotTo(plot:spawnCFrame())
		end
	end)
end

local function onPlayerAdded(player: Player)
	local plot = freePlot()
	if not plot then
		notify(player, "warn", "All the chippies are taken! Try another server.")
		return
	end
	plot:assign(player)
	local state = Economy.newState()

	local s: Session = {
		player = player,
		state = state,
		plot = plot,
		queue = nil,
		lastPay = os.clock(),
		lastTooDear = 0,
		connections = {},
	}
	sessions[player] = s

	local points = {
		spawn = plot:point(-34, 28),
		entry = plot:point(0, 27),
		exitVia = plot:point(5, 25),
		exit = plot:point(34, 28),
		queue = {
			plot:point(0, 10.5),
			plot:point(0, 13.5),
			plot:point(0, 16.5),
			plot:point(0, 19.5),
			plot:point(0, 22.5),
		},
	}
	s.queue = Customers.start(points, function()
		local paid = Economy.customerPays(s.state)
		s.lastPay = os.clock()
		s.plot:refreshTill(s.state)
		publish(s)
		return paid
	end, function()
		return Economy.currentStage(s.state)
	end)

	table.insert(
		s.connections,
		player.CharacterAdded:Connect(function(character)
			placeCharacter(plot, character)
		end)
	)
	if player.Character then
		placeCharacter(plot, player.Character)
	end

	plot:refresh(state)
	publish(s)
	notify(player, "info", "Welcome to Cod Almighty! Step on the green button to buy your first fryer.")
end

local function onPlayerRemoving(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	sessions[player] = nil
	if s.queue then
		s.queue:stop()
	end
	for _, c in s.connections do
		c:Disconnect()
	end
	s.plot:release()
end

local function tick(dt: number)
	local now = os.clock()
	for _, s in sessions do
		Economy.cook(s.state, dt)
		if now - s.lastPay > Config.Economy.MaxUnpaidSeconds then
			Economy.customerPays(s.state)
			s.lastPay = now
		end
		if s.state.till > 0 and s.plot:isStandingOnTill(s.player) then
			onTill(s.player)
		end
		s.plot:refreshButtons(s.state)
		s.plot:refreshTill(s.state)
		publish(s)
	end
end

-- Test menu: add cash straight to the bank.
local function giveCash(player: Player, amount: number): boolean
	local s = sessions[player]
	if not s then
		return false
	end
	s.state.cash += amount
	s.plot:refreshButtons(s.state)
	publish(s)
	return true
end

function Tycoon.start()
	ErrorLog.start()
	TestMenu.start({ giveCash = giveCash })
	World.build()
	for i = 1, Config.MaxPlayers do
		local plot = Plot.new(i)
		plot.onButton = onButton
		plot.onTill = onTill
		plots[i] = plot
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end

	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(Config.Economy.TickSeconds)
			local now = os.clock()
			tick(now - last)
			last = now
		end
	end)
end

return Tycoon
