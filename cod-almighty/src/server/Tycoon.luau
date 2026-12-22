--!strict
-- Glues players, plots, customers, saving and the economy together.
-- The server decides everything: the client only shows what it is told.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Folk = require(script.Parent.Folk)
local World = require(script.Parent.World)
local Plot = require(script.Parent.Plot)
local Customers = require(script.Parent.Customers)
local Remotes = require(script.Parent.Remotes)
local TestMenu = require(script.Parent.TestMenu)
local ErrorLog = require(script.Parent.ErrorLog)
local Saves = require(script.Parent.Saves)
local RateLimit = require(script.Parent.RateLimit)
local Rush = require(script.Parent.Rush)
local Gulls = require(script.Parent.Gulls)
local Leaderboard = require(script.Parent.Leaderboard)
local Shop = require(script.Parent.Shop)
local Rigs = require(script.Parent.Rigs)
local Weather = require(script.Parent.Weather)
local Cooking = require(script.Parent.Cooking)
local Likes = require(script.Parent.Likes)
local Events = require(script.Parent.Events)
local Arcade = require(script.Parent.Arcade)
local Bikes = require(script.Parent.Bikes)
local Rival = require(script.Parent.Rival)
local Badges = require(script.Parent.Badges)
local Decor = require(ReplicatedStorage.Shared.Decor)

type Session = {
	player: Player,
	state: Economy.State,
	plot: Plot.Plot,
	queue: Customers.Queue?,
	lastPay: number,
	lastTooDear: number,
	branchOfferedAt: number,
	nextRaidAt: number,
	nextVipAt: number,
	dailyOffer: { today: number, amount: number }?,
	lastAutoCollect: number,
	ratingNoteAt: number?, -- when we last told them their stars changed
	connections: { RBXScriptConnection },
}

local Tycoon = {}

local plots: { Plot.Plot } = {}
local sessions: { [Player]: Session } = {}

local SAVE_MESSAGES = {
	locked = "Your chippy is still open on another server. Your progress is safe, but this visit WON'T be saved. Please leave and rejoin in a minute or two.",
	error = "Roblox couldn't load your save just now. Your old progress is safe, but this visit WON'T be saved. Please rejoin later.",
	corrupt = "Your save looks damaged, so we haven't touched it. This visit WON'T be saved. Please tell the game owner.",
	newer = "Your save is from a newer version of the game. This visit WON'T be saved. Please rejoin to get the latest version.",
	["lost-lock"] = "Your chippy was opened on another server, so this one has stopped saving. Please rejoin.",
}

local function notify(player: Player, kind: string, text: string)
	Remotes.Notify:FireClient(player, kind, text)
end

-- Everything that multiplies this player's cooking right now.
local function boostFor(player: Player): number
	local b = Rush.multiplier() * Events.multiplier() * Weather.cash()
	local s = sessions[player]
	if s then
		b *= Economy.ratingMultiplier(s.state)
	end
	if Shop.has(player, "DoubleCash") then
		b *= Config.PassEffects.DoubleCashMultiplier
	end
	return b
end

local function publish(s: Session)
	local p = s.player
	p:SetAttribute("Cash", math.floor(s.state.cash))
	p:SetAttribute("Till", math.floor(s.state.till))
	p:SetAttribute("Income", Economy.incomePerSecond(s.state, boostFor(p)))
	p:SetAttribute("BikePrice", Economy.bikePrice(s.state))
	p:SetAttribute("Rating", math.floor(s.state.rating * 10 + 0.5) / 10)
	p:SetAttribute("Stage", Economy.currentStage(s.state))
	local owned, total, nextStage = Economy.stageProgress(s.state)
	p:SetAttribute("StageOwned", owned)
	p:SetAttribute("StageTotal", total)
	p:SetAttribute("NextStage", nextStage)
	p:SetAttribute("Branches", s.state.branches)
	p:SetAttribute("TotalEarned", math.floor(s.state.totalEarned))
	p:SetAttribute("TutorialDone", s.state.stats.tutorialDone)
	Leaderboard.set(p, s.state.totalEarned)
end

local function nextRaidDelay(): number
	local g = Config.Gulls
	return Random.new():NextNumber(g.MinInterval, g.MaxInterval) + g.WarningSeconds + g.CircleSeconds
end

local function nextVipDelay(): number
	return Random.new():NextNumber(Config.Vip.MinInterval, Config.Vip.MaxInterval)
end

local function today(): number
	return math.floor(os.time() / 86400)
end

-- Offer today's daily reward if there is one. The amount is fixed now, so
-- the player sees exactly what they'll get.
local function offerDaily(s: Session)
	local day = today()
	local can, streak, amount = Economy.dailyOffer(s.state, day)
	if can then
		s.dailyOffer = { today = day, amount = amount }
		Remotes.DailyOffer:FireClient(s.player, streak, amount)
	else
		s.dailyOffer = nil
	end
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
	if id == Plot.BRANCH_ID then
		-- ask again after a few seconds (in case the box was missed or closed)
		local now = os.clock()
		if Economy.canOpenBranch(s.state) and now - s.branchOfferedAt > 4 then
			s.branchOfferedAt = now
			local next = s.state.branches + 1
			Remotes.BranchPrompt:FireClient(player, math.floor(next * Config.Economy.BranchBonus * 100 + 0.5))
		end
		return
	end
	local ok, reason = Economy.buy(s.state, id)
	if ok then
		local u = Economy.getUpgrade(id)
		s.plot:refresh(s.state)
		publish(s)
		if u then
			if u.kind == "stage" and u.unlocks then
				notify(player, "buy", "Welcome to your new " .. u.unlocks .. "! Get frying!")
			else
				notify(player, "buy", "Bought " .. u.name .. "!")
			end
		end
		if Economy.canOpenBranch(s.state) then
			notify(player, "info", "Shop complete! Step on the gold button to open a new branch.")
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
		Remotes.Fx:FireClient(player, "coins", s.plot.tillPad.Position, amount)
	end
end

local branchLimit = RateLimit.new(3, 10)

-- The player said yes in the confirmation box. Check everything again.
local function onOpenBranch(player: Player, confirmed: unknown)
	local s = sessions[player]
	if not s or not branchLimit(player) then
		return
	end
	if confirmed ~= true then
		return
	end
	if not Economy.openBranch(s.state) then
		return
	end
	s.plot:refresh(s.state)
	publish(s)
	notify(player, "buy", "New branch open! You now earn +" .. math.floor(Economy.multiplier(s.state) * 100 - 100 + 0.5) .. "% for good.")
	task.spawn(Saves.save, player, false) -- a big moment: save straight away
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

-- Customers noticed something (a key of Config.Rating.Change): move the
-- star rating, and say so when it crosses a whole star.
-- Customers come a bit faster to a well-rated chippy (and slower to a poor one).
local function ratingSpeedUp(s: Session): number
	return 1 + Config.Rating.CustomersPerStar * (s.state.rating - 3)
end

-- Seconds between customers for this chippy right now.
local function customerInterval(s: Session): number
	local interval = Config.Customers.SpawnInterval[Economy.currentStage(s.state)] or Config.Customers.SpawnInterval.Van
	interval /= Events.customerSpeedUp() * Weather.customers() * ratingSpeedUp(s)
	interval *= Rival.slowdown(s.player)
	return if Rush.isActive() then interval / Config.Rush.CustomerSpeedUp else interval
end

local function rate(s: Session, what: string)
	local before = Economy.stars(s.state)
	Economy.rate(s.state, what)
	local after = Economy.stars(s.state)
	-- tell them when it crosses a whole star (not more than once a minute)
	local noted = s.ratingNoteAt
	if after ~= before and (noted == nil or os.clock() - noted >= 60) then
		s.ratingNoteAt = os.clock()
		if after > before then
			notify(s.player, "buy", "⭐ Customers now rate your chippy " .. after .. " stars! +" .. math.floor(Config.Rating.CashPerStar * 100 + 0.5) .. "% cash per star over 3.")
		else
			notify(s.player, "warn", "Your rating slipped to " .. after .. " stars. Perfect chips and quick service win them back!")
		end
	end
	s.plot:setRating(s.state.rating)
	publish(s)
end

-- Someone served a VIP on `owner`'s plot. A helper splits the tip.
local function vipServed(owner: Player, server: Player, name: string): number
	local o = sessions[owner]
	if not o then
		return 0
	end
	local tip = Economy.vipTip(o.state)
	rate(o, "vip")
	Rival.score(owner, Config.Rival.Points.vip)
	local helper = if server ~= owner then sessions[server] else nil
	if helper then
		local helperShare = math.floor(tip * Config.Vip.HelperShare)
		helper.state.cash += helperShare
		helper.state.stats.vipsServed += 1
		o.state.cash += tip - helperShare
		publish(helper)
		publish(o)
		notify(server, "cash", "You served " .. name .. " for " .. owner.DisplayName .. ": +" .. Economy.formatCash(helperShare))
		notify(owner, "cash", server.DisplayName .. " served your VIP: +" .. Economy.formatCash(tip - helperShare))
	else
		o.state.cash += tip
		o.state.stats.vipsServed += 1
		o.plot:refreshButtons(o.state)
		publish(o)
		notify(owner, "cash", name .. " tipped you " .. Economy.formatCash(tip) .. "!")
	end
	return tip
end

-- Pay out any goals that are now done.
local function checkGoals(s: Session)
	for _, c in Economy.claimGoals(s.state) do
		notify(s.player, "buy", "🎯 Goal done: " .. c.goal.text .. "! +" .. Economy.formatCash(c.amount))
	end
end

-- Turn pass looks and effects on/off. Called on join and when a pass changes.
local sparkleName = "GoldenChippySparkles"
local function applyCharacterLook(player: Player, character: Model?)
	if not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local existing = root:FindFirstChild(sparkleName)
	local golden = Shop.has(player, "GoldenChippy")
	if golden and not existing then
		local sp = Instance.new("Sparkles")
		sp.Name = sparkleName
		sp.SparkleColor = Color3.fromRGB(255, 205, 60)
		sp.Parent = root
	elseif not golden and existing then
		existing:Destroy()
	end
end

local function applyPasses(player: Player)
	player:SetAttribute("GoldenChippy", Shop.has(player, "GoldenChippy"))
	player:SetAttribute("DoubleCash", Shop.has(player, "DoubleCash"))
	player:SetAttribute("AutoCollect", Shop.has(player, "AutoCollect"))
	player:SetAttribute("Bodyguard", Shop.has(player, "Bodyguard"))
	applyCharacterLook(player, player.Character)
	local s = sessions[player]
	if s then
		s.plot:setPasses(Shop.has(player, "GoldenChippy"), Shop.has(player, "Bodyguard"))
		publish(s)
	end
end

local function onPlayerAdded(player: Player)
	notify(player, "info", "Opening your chippy...")
	local loaded, reason = Saves.load(player)
	if not player.Parent then
		return -- left while loading
	end
	local state: Economy.State
	if loaded then
		state = loaded
	else
		state = Economy.newState()
		Remotes.SaveStatus:FireClient(player, SAVE_MESSAGES[reason or "error"] or SAVE_MESSAGES.error)
	end
	local plot = freePlot()
	if not plot then
		notify(player, "warn", "All the chippies are taken! Try another server.")
		return
	end
	plot:assign(player)

	local s: Session = {
		player = player,
		state = state,
		plot = plot,
		queue = nil,
		lastPay = os.clock(),
		lastTooDear = 0,
		branchOfferedAt = -math.huge,
		nextRaidAt = os.clock() + nextRaidDelay(),
		nextVipAt = os.clock() + nextVipDelay(),
		dailyOffer = nil,
		lastAutoCollect = os.clock(),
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
		Rival.score(player, Config.Rival.Points.customer)
		return paid
	end, function()
		return customerInterval(s)
	end)

	if s.queue then
		s.queue.onVip = function(server: Player, name: string): number
			return vipServed(player, server, name)
		end
		s.queue.onVipLost = function()
			rate(s, "vipLost")
		end
		-- now and then a customer leaves a review on the way out
		s.queue.review = function(): string?
			if Random.new():NextNumber() > Config.Rating.ReviewChance then
				return nil
			end
			local text = Economy.review(s.state, Random.new():NextNumber())
			s.plot:setRating(s.state.rating, text)
			return text
		end
	end
	s.plot:setRating(s.state.rating)

	table.insert(
		s.connections,
		player.CharacterAdded:Connect(function(character)
			placeCharacter(plot, character)
			task.delay(1, applyCharacterLook, player, character)
		end)
	)
	if player.Character then
		placeCharacter(plot, player.Character)
	end

	plot:refresh(state)
	plot:applyLook(Decor.effective(state))
	plot:setLikes(state.stats.likes)
	applyPasses(player)
	player:SetAttribute("Setting_music", state.settings.music)
	player:SetAttribute("Setting_sound", state.settings.sound)
	publish(s)
	if state.stats.upgradesBought == 0 and state.branches == 0 then
		notify(player, "info", "Welcome to Cod Almighty! Step on the green button to buy your first fryer.")
	else
		notify(player, "info", "Welcome back! Your chippy missed you.")
	end
	offerDaily(s)
	-- "While you were away": only for a real save (never a stand-in state)
	if loaded then
		local amount, seconds = Economy.offlineEarnings(state, os.time())
		if amount > 0 then
			state.cash += amount
			state.totalEarned += amount
			plot:refreshButtons(state)
			publish(s)
			Remotes.OfflineEarnings:FireClient(player, amount, seconds)
		end
	end
	state.lastSeen = os.time()
	Badges.check(player, state)
end

local function onPlayerRemoving(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	sessions[player] = nil
	Badges.forget(player)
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
		Economy.cook(s.state, dt, boostFor(s.player))
		Economy.settleRating(s.state, dt)
		if now >= s.nextRaidAt then
			s.nextRaidAt = now + nextRaidDelay()
			if s.state.stats.playSeconds >= Config.Gulls.NewPlayerGraceSeconds and not Weather.gullsAway() then
				Gulls.raid(s.player, s.plot, Economy.currentStage(s.state))
			end
		end
		if Config.Vip.Enabled and now >= s.nextVipAt then
			s.nextVipAt = now + nextVipDelay()
			if s.queue and s.state.stats.playSeconds >= Config.Vip.GraceSeconds then
				local names = Config.Vip.Names
				local name = names[Random.new():NextInteger(1, #names)]
				s.queue:callVip(name)
				notify(s.player, "info", "⭐ " .. name .. " is in your queue! Serve them at the hatch for a tip.")
			end
		end
		s.state.stats.playSeconds += dt
		s.state.lastSeen = os.time()
		Badges.check(s.player, s.state)
		checkGoals(s)
		if now - s.lastPay > Config.Economy.MaxUnpaidSeconds then
			Economy.customerPays(s.state)
			s.lastPay = now
		end
		if s.state.till > 0 and s.plot:isStandingOnTill(s.player) then
			onTill(s.player)
		elseif
			s.state.till > 0
			and Shop.has(s.player, "AutoCollect")
			and now - s.lastAutoCollect >= Config.PassEffects.AutoCollectSeconds
		then
			s.lastAutoCollect = now
			if Economy.collectTill(s.state) > 0 then
				s.plot:refreshButtons(s.state)
			end
		end
		s.plot:refreshButtons(s.state)
		s.plot:refreshTill(s.state)
		publish(s)
	end
end

-- A gull got through: it takes a capped bit of the till, never banked cash.
local function gullSteal(owner: Player, factor: number): number
	local s = sessions[owner]
	if not s then
		return 0
	end
	local took = 0
	for _ = 1, factor do -- a boss gull takes several bites (still only from the till)
		took += Economy.gullSteal(s.state)
	end
	if took > 0 then
		rate(s, "gullStole")
		s.plot:refreshTill(s.state)
		publish(s)
		notify(owner, "warn", "A gull nicked " .. Economy.formatCash(took) .. " from your till!")
	end
	return took
end

-- Someone shooed a gull. Helping on someone else's plot splits the bonus.
local function gullShooed(shooer: Player, owner: Player, factor: number)
	local os_ = sessions[owner]
	if not os_ then
		return
	end
	local bonus = Economy.shooBonus(os_.state) * factor
	rate(os_, "gullShooed")
	local helper = if shooer ~= owner then sessions[shooer] else nil
	if helper then
		local helperShare = math.floor(bonus * Config.Gulls.HelperShare)
		local ownerShare = bonus - helperShare
		helper.state.cash += helperShare
		helper.state.stats.gullsShooed += 1
		os_.state.cash += ownerShare
		publish(helper)
		publish(os_)
		notify(shooer, "cash", "Shoo! You helped " .. owner.DisplayName .. ": +" .. Economy.formatCash(helperShare))
		notify(owner, "cash", shooer.DisplayName .. " shooed a gull for you: +" .. Economy.formatCash(ownerShare))
	else
		os_.state.cash += bonus
		os_.state.stats.gullsShooed += 1
		publish(os_)
		notify(owner, "cash", "Shoo! +" .. Economy.formatCash(bonus))
	end
end

local dailyLimit = RateLimit.new(3, 10)
local function onClaimDaily(player: Player)
	local s = sessions[player]
	if not s or not dailyLimit(player) then
		return
	end
	local offer = s.dailyOffer
	if not offer then
		return
	end
	s.dailyOffer = nil
	if Economy.claimDaily(s.state, offer.today, offer.amount) then
		s.plot:refreshButtons(s.state)
		publish(s)
		notify(player, "cash", "Daily reward: +" .. Economy.formatCash(offer.amount) .. ". Ta very much!")
		task.spawn(Saves.save, player, false)
	end
end

local tutorialLimit = RateLimit.new(2, 10)
local function onTutorialDone(player: Player)
	local s = sessions[player]
	if s and tutorialLimit(player) and not s.state.stats.tutorialDone then
		s.state.stats.tutorialDone = true
		publish(s)
	end
end

-- A developer product was paid for and saved.
local function grantedProduct(player: Player, product: Config.ProductDef, amount: number)
	local s = sessions[player]
	if product.kind == "rush" then
		Rush.start(Config.Rush.PurchaseAddSeconds, player.DisplayName)
	elseif s then
		s.plot:refreshButtons(s.state)
		publish(s)
		notify(player, "buy", "Thank you! +" .. Economy.formatCash(amount) .. " added to your bank.")
	end
end

local settingLimit = RateLimit.new(10, 10)
local function onSetSetting(player: Player, name: unknown, value: unknown)
	local s = sessions[player]
	if not s or not settingLimit(player) or type(value) ~= "boolean" then
		return
	end
	if name == "music" then
		s.state.settings.music = value
	elseif name == "sound" then
		s.state.settings.sound = value
	else
		return
	end
	player:SetAttribute("Setting_" .. (name :: string), value)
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

-- Test menu: wipe this player's save and start again from scratch.
local function resetSave(player: Player): boolean
	local s = sessions[player]
	if not s then
		return false
	end
	local fresh = Economy.newState()
	fresh.settings = s.state.settings
	fresh.receipts = s.state.receipts -- so a paid pack is never granted twice
	s.state = fresh
	s.plot:refresh(fresh)
	s.plot:applyLook(Decor.effective(fresh))
	s.plot:setLikes(0)
	publish(s)
	offerDaily(s)
	if Saves.isSaving(player) then
		return Saves.replaceState(player, fresh)
	end
	return true
end

-- A basket of chips came out of the fryer.
local function cooked(player: Player, quality: string, where: Vector3)
	local s = sessions[player]
	if not s then
		return
	end
	local reward = Economy.cookReward(s.state, quality)
	if quality == "perfect" then
		s.state.stats.perfectFries += 1
		Rival.score(player, Config.Rival.Points.perfect)
	end
	rate(s, quality)
	if reward > 0 then
		s.state.cash += reward
		s.state.totalEarned += reward
		s.plot:refreshButtons(s.state)
		publish(s)
		Remotes.Fx:FireClient(player, "coins", where, reward)
	end
	if quality == "perfect" then
		notify(player, "cook", "Perfect golden chips! +" .. Economy.formatCash(reward))
	elseif quality == "soggy" then
		notify(player, "warn", "A bit soggy... lift when they're golden. +" .. Economy.formatCash(reward))
	else
		notify(player, "warn", "Burnt to a crisp! Lift them sooner next time.")
	end
end

-- `liker` tapped Like on `plot`'s sign.
local likeLimit = RateLimit.new(5, 10)
local function onLike(plot: Plot.Plot, liker: Player)
	local owner = plot.owner
	local l = sessions[liker]
	local o = owner and sessions[owner]
	if not owner or not l or not o or not likeLimit(liker) then
		return
	end
	local result = Economy.giveLike(l.state, liker.UserId, o.state, owner.UserId, today())
	if result == "ok" then
		plot:setLikes(o.state.stats.likes)
		notify(liker, "like", "You liked " .. owner.DisplayName .. "'s chippy ♥")
		notify(owner, "like", liker.DisplayName .. " liked your chippy! ♥ " .. o.state.stats.likes)
	elseif result == "already" then
		notify(liker, "info", "You've already liked this chippy today. Come back tomorrow!")
	end
end

-- Style panel: look at or change this player's decorations.
local lookLimit = RateLimit.new(20, 10)
local function onGetLook(player: Player): { [string]: any }?
	local s = sessions[player]
	if not s or not lookLimit(player) then
		return nil
	end
	return Decor.view(s.state)
end

local function onSetLook(player: Player, kind: unknown, key: unknown, value: unknown): { [string]: any }?
	local s = sessions[player]
	if not s or not lookLimit(player) or type(key) ~= "string" or #key > 20 then
		return nil
	end
	local ok = false
	if kind == "slot" and type(value) == "string" and #value <= 20 and table.find(Decor.Slots, key) then
		ok = Decor.choose(s.state, key, value)
	elseif kind == "item" and type(value) == "boolean" then
		ok = Decor.toggle(s.state, key, value)
	end
	if ok then
		s.plot:applyLook(Decor.effective(s.state))
	end
	return Decor.view(s.state)
end

-- A Boss Gull picks a chippy whose owner has played a little while.
local function bossRaid(): string?
	local choices = {}
	for _, s in sessions do
		if s.state.stats.playSeconds >= Config.Events.BossGull.GraceSeconds then
			table.insert(choices, s)
		end
	end
	if #choices == 0 then
		return nil
	end
	local s = choices[Random.new():NextInteger(1, #choices)]
	Gulls.raid(s.player, s.plot, Economy.currentStage(s.state), true)
	return s.player.DisplayName
end

function Tycoon.start()
	ErrorLog.start()
	Rigs.watchPlayers()
	Rigs.init() -- make the character template first (waits briefly for Roblox)
	Saves.setLostLockHandler(function(player)
		Remotes.SaveStatus:FireClient(player, SAVE_MESSAGES["lost-lock"])
	end)
	Saves.start()
	Weather.start()
	TestMenu.start({
		toggleNight = Weather.toggleNight,
		drizzle = Weather.drizzle,
		nextWeather = Weather.next,
		rival = Rival.visit,
		giveCash = giveCash,
		resetSave = resetSave,
		startRaid = function(player: Player): boolean
			local s = sessions[player]
			if not s then
				return false
			end
			Gulls.raid(player, s.plot, Economy.currentStage(s.state))
			return true
		end,
		startRush = function(player: Player): boolean
			Rush.start(Config.Rush.DurationSeconds, player.DisplayName .. " (test)")
			return true
		end,
		startEvent = function(player: Player, kind: string): boolean
			if kind == "boss" then
				-- for testing: straight at the tester's own chippy
				local s = sessions[player]
				if s then
					Gulls.raid(player, s.plot, Economy.currentStage(s.state), true)
				end
				return s ~= nil
			end
			return Events.start(kind)
		end,
		cyclePasses = function(player: Player): string
			-- real -> all on -> all off -> real
			local now = Shop.pretendMode(player)
			local nextMode = if now == nil then "on" elseif now == "on" then "off" else nil
			Shop.setPretend(player, nextMode)
			return nextMode or "real"
		end,
	})
	Shop.start({
		getState = function(player: Player): Economy.State?
			local s = sessions[player]
			-- only when this visit is actually being saved
			return if s and Saves.isSaving(player) then s.state else nil
		end,
		save = function(player: Player): boolean
			return Saves.save(player, false)
		end,
		passChanged = applyPasses,
		grantedProduct = grantedProduct,
	})
	Gulls.start({
		steal = gullSteal,
		shooed = gullShooed,
		isProtected = function(owner: Player): boolean
			return Shop.has(owner, "Bodyguard")
		end,
	})
	Rush.startSchedule()
	Leaderboard.start()
	World.build()
	Folk.build(workspace:WaitForChild("Seafront"))
	for i = 1, Config.MaxPlayers do
		local plot = Plot.new(i)
		plot.onButton = onButton
		plot.onTill = onTill
		plot.onLike = function(player: Player)
			onLike(plot, player)
		end
		plots[i] = plot
	end
	Cooking.start({
		canCook = function(player: Player, fryer: BasePart): boolean
			local s = sessions[player]
			return s ~= nil and s.plot.model:IsAncestorOf(fryer)
		end,
		cooked = cooked,
	}, function(player: Player, text: string)
		notify(player, "info", text)
	end)
	Arcade.startRemote(Remotes.Arcade, {
		prize = function(player: Player): number?
			local s = sessions[player]
			if not s then
				return nil
			end
			local prize = Economy.arcadePrize(s.state)
			s.state.cash += prize
			s.state.totalEarned += prize
			s.plot:refreshButtons(s.state)
			publish(s)
			return prize
		end,
	})
	Bikes.start(workspace:WaitForChild("Seafront"), Remotes.Bike, {
		pay = function(player: Player, kind: string): number?
			local s = sessions[player]
			if not s then
				return nil
			end
			local price = Economy.bikePrice(s.state, kind)
			if s.state.cash < price then
				return nil
			end
			s.state.cash -= price
			s.plot:refreshButtons(s.state)
			publish(s)
			return price
		end,
		notify = notify,
	})
	Rival.start({
		candidates = function(): { Player }
			local list = {}
			for p, s in sessions do
				if s.state.stats.playSeconds >= Config.Rival.MinPlaySeconds then
					table.insert(list, p)
				end
			end
			return list
		end,
		plotCFrame = function(player: Player): CFrame?
			local s = sessions[player]
			return if s then s.plot.cf else nil
		end,
		interval = function(player: Player): number
			local s = sessions[player]
			-- Gary's pace ignores his own slowdown on you
			return if s then customerInterval(s) / Rival.slowdown(player) else 4
		end,
		finished = function(player: Player, won: boolean, yours: number, gary: number)
			local s = sessions[player]
			if not s then
				return
			end
			if won then
				local prize = math.max(Config.Rival.PrizeMin, math.floor(Economy.incomePerSecond(s.state) * Config.Rival.PrizeSeconds))
				s.state.cash += prize
				s.state.totalEarned += prize
				s.plot:refreshButtons(s.state)
				rate(s, "rivalBeaten")
				notify(player, "buy", string.format("🏆 You out-served Greasy Gary %d to %d! He's driven off in a huff. +%s", yours, gary, Economy.formatCash(prize)))
			else
				rate(s, "rivalWon")
				notify(player, "warn", string.format("Gary out-sold you %d to %d and drove off smug. Perfect chips count double next time!", gary, yours))
			end
		end,
		notify = notify,
	})
	Likes.startBoard(function()
		local rows = {}
		for _, s in sessions do
			table.insert(rows, { name = s.player.DisplayName, likes = s.state.stats.likes })
		end
		return rows
	end)
	Events.startSchedule({
		isRushActive = Rush.isActive,
		bossRaid = bossRaid,
		length = Config.MaxPlayers * World.PlotSpacing + 120,
	})

	Remotes.OpenBranch.OnServerEvent:Connect(onOpenBranch)
	Remotes.ClaimDaily.OnServerEvent:Connect(onClaimDaily)
	Remotes.TutorialDone.OnServerEvent:Connect(onTutorialDone)
	Remotes.SetSetting.OnServerEvent:Connect(onSetSetting)
	Remotes.GetLook.OnServerInvoke = onGetLook
	Remotes.SetLook.OnServerInvoke = onSetLook
	local goalsLimit = RateLimit.new(10, 10)
	Remotes.GetGoals.OnServerInvoke = function(player: Player)
		local s = sessions[player]
		if not s or not goalsLimit(player) then
			return {}
		end
		local list = {}
		for _, g in Config.Goals.List do
			table.insert(list, {
				text = g.text,
				progress = math.min(Economy.goalProgress(s.state, g), g.target),
				target = g.target,
				done = s.state.goals[g.id] == true,
				reward = Economy.goalReward(s.state, g),
			})
		end
		return list
	end
	local statsLimit = RateLimit.new(10, 10)
	Remotes.GetStats.OnServerInvoke = function(player: Player)
		local s = sessions[player]
		if not s or not statsLimit(player) then
			return {}
		end
		local st = s.state
		return {
			totalEarned = math.floor(st.totalEarned),
			branches = st.branches,
			bonus = math.floor((Economy.multiplier(st) - 1) * 100 + 0.5),
			upgradesBought = st.stats.upgradesBought,
			gullsShooed = st.stats.gullsShooed,
			vipsServed = st.stats.vipsServed,
			playSeconds = math.floor(st.stats.playSeconds),
			streak = st.daily.streak,
			perfectFries = st.stats.perfectFries,
			likes = st.stats.likes,
		}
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
