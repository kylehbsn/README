--!strict
-- Cod Almighty: every number you might want to change lives here.
-- Cash is shown as £. Times are in seconds.

local Config = {}

Config.GameName = "Cod Almighty"
Config.MaxPlayers = 6

-- Starting state ---------------------------------------------------------
Config.Start = {
	Cash = 15, -- enough that the first upgrade comes within about 15 seconds
	BaseIncome = 1, -- £ per second from the rusty van with no upgrades
}

-- Economy ----------------------------------------------------------------
Config.Economy = {
	TickSeconds = 1, -- how often the kitchen adds money
	MaxUnpaidSeconds = 10, -- if no customer has paid for this long, money goes into the till anyway
	BranchBonus = 0.25, -- +25% earnings per branch (used from milestone 2)
	VisibleButtons = 3, -- how many next upgrade buttons show at once
}

-- Customers (all visual: money is worked out by the server economy) --------
Config.Customers = {
	MaxPerPlot = 4, -- cap so cheap phones stay smooth
	SpawnInterval = { Van = 3.5, Kiosk = 2.5, Shop = 1.8, Pier = 1.5 } :: { [string]: number },
	WalkSpeed = 10, -- studs per second
	ServeSeconds = 1.2,
	-- who turns up (share of ordinary customers; the rest are anyone)
	Types = {
		Surfer = 0.12, -- wetsuit and surfboard
		Pensioner = 0.12, -- cardigan, walking stick, takes their time
		SchoolTrip = 0.05, -- a teacher in hi-vis and a line of children
		TripSize = 4,
	},
}

-- Buttons and till --------------------------------------------------------
Config.Touch = {
	ButtonCooldown = 0.6, -- per player
	TillCooldown = 0.5,
	MaxTouchDistance = 12, -- studs from the pad centre, stops odd touches
}

-- Stages, in order --------------------------------------------------------
Config.Stages = { "Van", "Kiosk", "Shop", "Pier" }

-- Upgrades ---------------------------------------------------------------
-- Bought in list order within each stage, a few at a time (VisibleButtons).
-- The "stage" kind moves you to the next stage and only appears last.
-- income = extra £ per second.
export type Upgrade = {
	id: string,
	name: string,
	stage: string,
	kind: string,
	cost: number,
	income: number,
	unlocks: string?,
}

Config.Upgrades = {
	-- Van (milestone 1) --------------------------------------------------
	{ id = "fryer1", name = "Second-hand Fryer", stage = "Van", kind = "fryer", cost = 20, income = 2 },
	{ id = "shakers", name = "Salt & Vinegar Shakers", stage = "Van", kind = "decor", cost = 60, income = 2 },
	{ id = "cod", name = "Battered Cod", stage = "Van", kind = "menu", cost = 120, income = 4 },
	{ id = "vansign", name = "Hand-painted Sign", stage = "Van", kind = "sign", cost = 220, income = 4 },
	{ id = "sausage", name = "Sausages", stage = "Van", kind = "menu", cost = 380, income = 6 },
	{ id = "deckchairs", name = "Stripy Deckchairs", stage = "Van", kind = "seating", cost = 600, income = 6 },
	{ id = "fryer2", name = "Sparkly Fryer", stage = "Van", kind = "fryer", cost = 900, income = 10 },
	{ id = "dave", name = "Helper: Dave", stage = "Van", kind = "staff", cost = 1300, income = 10 },
	{ id = "bunting", name = "Bunting", stage = "Van", kind = "decor", cost = 1800, income = 10 },
	{
		id = "kiosk",
		name = "Upgrade to Kiosk",
		stage = "Van",
		kind = "stage",
		cost = 2600,
		income = 20,
		unlocks = "Kiosk",
	},

	-- Kiosk (built in milestone 2) ------------------------------------------
	{ id = "peas", name = "Mushy Peas", stage = "Kiosk", kind = "menu", cost = 3900, income = 18 },
	{ id = "fryer3", name = "Twin Fryer", stage = "Kiosk", kind = "fryer", cost = 5100, income = 22 },
	{ id = "curry", name = "Curry Sauce", stage = "Kiosk", kind = "menu", cost = 6600, income = 24 },
	{ id = "neonsign", name = "Neon Fish Sign", stage = "Kiosk", kind = "sign", cost = 8600, income = 26 },
	{ id = "benches", name = "Picnic Benches", stage = "Kiosk", kind = "seating", cost = 11000, income = 30 },
	{ id = "pat", name = "Staff: Auntie Pat", stage = "Kiosk", kind = "staff", cost = 14300, income = 36 },
	{ id = "umbrellas", name = "Beach Umbrellas", stage = "Kiosk", kind = "decor", cost = 18200, income = 40 },
	{ id = "tubs", name = "Flower Tubs", stage = "Kiosk", kind = "decor", cost = 20500, income = 42 },
	{ id = "eggs", name = "Pickled Eggs", stage = "Kiosk", kind = "menu", cost = 23100, income = 44 },
	{ id = "fryer4", name = "Turbo Fryer", stage = "Kiosk", kind = "fryer", cost = 29200, income = 52 },
	{ id = "baskets", name = "Hanging Baskets", stage = "Kiosk", kind = "decor", cost = 36300, income = 56 },
	{ id = "borders", name = "Flower Borders", stage = "Kiosk", kind = "decor", cost = 40500, income = 58 },
	{ id = "pebbles", name = "Pebble Path", stage = "Kiosk", kind = "decor", cost = 45100, income = 60 },
	{
		id = "shop",
		name = "Upgrade to Shop",
		stage = "Kiosk",
		kind = "stage",
		cost = 57200,
		income = 90,
		unlocks = "Shop",
	},

	-- Shop (built in milestone 2) -------------------------------------------
	{ id = "gravy", name = "Gravy", stage = "Shop", kind = "menu", cost = 89700, income = 90 },
	{ id = "range", name = "Industrial Range", stage = "Shop", kind = "fryer", cost = 113200, income = 110 },
	{ id = "barry", name = "Chef: Big Barry", stage = "Shop", kind = "staff", cost = 143500, income = 120 },
	{ id = "booths", name = "Booth Seating", stage = "Shop", kind = "seating", cost = 179400, income = 130 },
	{ id = "statue", name = "Giant Cod Statue", stage = "Shop", kind = "decor", cost = 227700, income = 140 },
	{ id = "palms", name = "Seaside Palms", stage = "Shop", kind = "decor", cost = 254000, income = 145 },
	{ id = "lights", name = "Fairy Lights", stage = "Shop", kind = "decor", cost = 282900, income = 150 },
	{ id = "priya", name = "Waiter: Priya", stage = "Shop", kind = "staff", cost = 351900, income = 170 },
	{ id = "floor", name = "Chequered Floor", stage = "Shop", kind = "decor", cost = 441600, income = 180 },
	{ id = "jukebox", name = "Jukebox", stage = "Shop", kind = "decor", cost = 552000, income = 190 },
	{ id = "patio", name = "Patio Terrace", stage = "Shop", kind = "decor", cost = 618000, income = 205 },
	{ id = "megafryer", name = "Mega Fryer", stage = "Shop", kind = "fryer", cost = 690000, income = 220 },
	{ id = "display", name = "Window Display", stage = "Shop", kind = "decor", cost = 855600, income = 230 },
	{ id = "fountain", name = "Cod Fountain", stage = "Shop", kind = "decor", cost = 960000, income = 245 },
	{ id = "goldsign", name = "Golden Fish Sign", stage = "Shop", kind = "sign", cost = 1076400, income = 260 },
	{
		id = "pier",
		name = "Build a Pier",
		stage = "Shop",
		kind = "stage",
		cost = 1250000,
		income = 300,
		unlocks = "Pier",
	},

	-- Pier: a walkway out over the sea with a platform at the end ----------
	{ id = "pierlamps", name = "Pier Lamps", stage = "Pier", kind = "decor", cost = 750000, income = 320 },
	{ id = "pierkiosk", name = "Pier-End Kiosk", stage = "Pier", kind = "fryer", cost = 850000, income = 340 },
	{ id = "sam", name = "Staff: Seaside Sam", stage = "Pier", kind = "staff", cost = 950000, income = 360 },
	{ id = "candyfloss", name = "Candy Floss Cart", stage = "Pier", kind = "menu", cost = 1080000, income = 390 },
	{ id = "pierbenches", name = "Pier Benches", stage = "Pier", kind = "seating", cost = 1200000, income = 420 },
	{ id = "telescopes", name = "Telescopes", stage = "Pier", kind = "decor", cost = 1350000, income = 450 },
	{ id = "icecream", name = "Ice Cream Parlour", stage = "Pier", kind = "menu", cost = 1530000, income = 480 },
	{ id = "fishing", name = "Fishing Spot", stage = "Pier", kind = "decor", cost = 1700000, income = 520 },
	{ id = "arcade", name = "Penny Arcade", stage = "Pier", kind = "decor", cost = 1900000, income = 560 },
	{ id = "helter", name = "Helter Skelter", stage = "Pier", kind = "decor", cost = 2150000, income = 600 },
	{ id = "bigwheel", name = "Big Wheel", stage = "Pier", kind = "decor", cost = 2400000, income = 650 },
	{ id = "piersign", name = "Pier Lights Sign", stage = "Pier", kind = "sign", cost = 2700000, income = 700 },
} :: { Upgrade }

-- Stages switched on in this build.
Config.EnabledStages = { Van = true, Kiosk = true, Shop = true, Pier = true } :: { [string]: boolean }

-- New branches -------------------------------------------------------------
-- Unlocks once every Shop upgrade is bought. Resets cash and upgrades and
-- adds Config.Economy.BranchBonus earnings for good.
Config.Branch = {
	Enabled = true,
	ButtonName = "Open a New Branch",
}

-- Bike hire on the promenade -----------------------------------------------
-- Rent a bike for a few seconds of your earnings and ride it anywhere.
Config.Bikes = {
	PriceSeconds = 20, -- costs 20 seconds of your earnings...
	MinPrice = 25, -- ...but at least £25
	MaxPrice = 50000, -- and never a silly amount
	RideSpeed = 30, -- walking is 16
	-- what's on offer at the stand: price (times a bike's) and top speed
	Kinds = {
		bike = { Label = "bike", Price = 1, Speed = 30 },
		tandem = { Label = "tandem", Price = 1.5, Speed = 28, DuoSpeed = 36 }, -- faster with a friend pedalling too
		scooter = { Label = "mobility scooter", Price = 0.6, Speed = 21 },
		pedalo = { Label = "pedalo", Price = 2, Speed = 15 },
	} :: { [string]: { Label: string, Price: number, Speed: number, DuoSpeed: number? } },
}

-- Seagulls -------------------------------------------------------------------
Config.Gulls = {
	MinInterval = 60, -- seconds between raids on a plot (random in this range)
	MaxInterval = 120,
	NewPlayerGraceSeconds = 120, -- no raids in a new player's first 2 minutes
	WarningSeconds = 3, -- squawk and warning before they arrive
	CountByStage = { Van = 2, Kiosk = 3, Shop = 3, Pier = 4 } :: { [string]: number },
	CircleSeconds = 9, -- time to shoo a gull before it nicks something
	StealFraction = 0.1, -- takes up to 10% of the uncollected till...
	StealCapSeconds = 15, -- ...but never more than 15 seconds of earnings
	StealMin = 5, -- (the cap is at least £5)
	ShooBonusSeconds = 4, -- shooing pays 4 seconds of the plot's earnings
	ShooBonusMin = 5,
	HelperShare = 0.5, -- a helper and the plot owner split the bonus
	ShooRange = 90, -- studs from the gull
	ShoosPerSecond = 6,
	MaxActive = 18, -- whole server, to keep phones smooth
}

-- Friday Night Rush ---------------------------------------------------------
Config.Rush = {
	IntervalSeconds = 15 * 60,
	DurationSeconds = 3 * 60,
	Multiplier = 2,
	CustomerSpeedUp = 1.6, -- customers arrive this much faster
	PurchaseAddSeconds = 3 * 60, -- a bought rush starts now, or adds this
}

-- Daily reward ---------------------------------------------------------------
Config.Daily = {
	RewardSeconds = 120, -- worth 2 minutes of your current earnings...
	MinReward = 50, -- ...and at least £50
	StreakBonus = 0.2, -- +20% per day in a row
	MaxStreak = 7,
}

-- Leaderboard board on the promenade
-- VIP customers: now and then a special customer joins your queue. Walk
-- up and tap Serve before they lose patience for a tip. Anyone can serve;
-- a helper on someone else's plot splits the tip like gull bonuses.
Config.Vip = {
	Enabled = true,
	MinInterval = 60, -- seconds between VIPs on one plot
	MaxInterval = 120,
	GraceSeconds = 60, -- no VIPs in a new player's first minute
	PatienceSeconds = 12, -- how long they wait at the hatch to be served
	TipSeconds = 6, -- tip = this many seconds of your earnings...
	TipMin = 20, -- ...and at least £20
	HelperShare = 0.5,
	PromptDistance = 14,
	Names = {
		"The Mayor",
		"A Very Posh Lady",
		"Grandad Bert",
		"A Hungry Pirate",
		"The Vicar",
		"Lifeguard Lou",
		"A Famous Food Critic",
		"The Ice Cream Man (on his day off)",
	},
}

-- Goals: one-off targets with a cash reward worth some seconds of your
-- earnings (so they stay worth having at every stage). Claimed goals are
-- saved and never pay twice. stat is one of: upgradesBought, gullsShooed,
-- vipsServed, branches, totalEarned, stage (1 Van, 2 Kiosk, 3 Shop).
export type GoalDef = { id: string, text: string, stat: string, target: number, seconds: number }
Config.Goals = {
	MinReward = 25,
	List = {
		{ id = "first", text = "Buy your first upgrade", stat = "upgradesBought", target = 1, seconds = 15 },
		{ id = "up10", text = "Buy 10 upgrades", stat = "upgradesBought", target = 10, seconds = 20 },
		{ id = "shoo5", text = "Shoo 5 seagulls", stat = "gullsShooed", target = 5, seconds = 30 },
		{ id = "kiosk", text = "Open your Kiosk", stat = "stage", target = 2, seconds = 30 },
		{ id = "vip3", text = "Serve 3 VIPs", stat = "vipsServed", target = 3, seconds = 30 },
		{ id = "up25", text = "Buy 25 upgrades", stat = "upgradesBought", target = 25, seconds = 30 },
		{ id = "shop", text = "Open your Shop", stat = "stage", target = 3, seconds = 45 },
		{ id = "shoo25", text = "Shoo 25 seagulls", stat = "gullsShooed", target = 25, seconds = 45 },
		{ id = "vip15", text = "Serve 15 VIPs", stat = "vipsServed", target = 15, seconds = 45 },
		{ id = "million", text = "Earn £1,000,000 in total", stat = "totalEarned", target = 1000000, seconds = 60 },
		{ id = "branch1", text = "Open your first branch", stat = "branches", target = 1, seconds = 90 },
		{ id = "shoo100", text = "Shoo 100 seagulls", stat = "gullsShooed", target = 100, seconds = 60 },
		{ id = "vip50", text = "Serve 50 VIPs", stat = "vipsServed", target = 50, seconds = 60 },
		{ id = "branch3", text = "Open 3 branches", stat = "branches", target = 3, seconds = 90 },
		{ id = "hundredmillion", text = "Earn £100,000,000 in total", stat = "totalEarned", target = 100000000, seconds = 90 },
	} :: { GoalDef },
}

Config.Leaderboard = {
	RefreshSeconds = 5,
	Rows = 6,
}

-- Hands-on cooking: walk up to any fryer in your kitchen and tap "Drop
-- basket", then "Lift basket" when the chips turn golden.
Config.Cooking = {
	GoldenAfter = 4, -- seconds after dropping: golden from here...
	BurntAfter = 7, -- ...until here; after this they're burnt
	PerfectSeconds = 5, -- a perfect basket pays this many seconds of earnings
	PerfectMin = 5,
	SoggySeconds = 1, -- lifted too early: soggy chips, small pay
	-- one basket at a time per player, so cooking adds roughly +90% while
	-- you're actively at it (like a mini rush), never more
	CooldownSeconds = 1.5, -- per fryer, after lifting
	PromptDistance = 8,
}

-- Catch the Cod: the pier arcade's free skill game. A light runs back and
-- forth along a row of fish; stop it on the gold one to win a prize. No
-- chance involved and nothing to pay, just timing.
Config.Arcade = {
	Lights = 9,
	Gold = 5, -- the middle fish
	StepSeconds = 0.11, -- how long the light stays on each fish
	PrizeSeconds = 12, -- a win pays this many seconds of earnings
	PrizeMin = 50,
	WinCooldown = 45, -- seconds before you can win again
	TryCooldown = 2, -- seconds between goes
	Reach = 14, -- studs from a machine
}

-- While you were away: your staff keep frying at a slower rate.
Config.Offline = {
	MinAwaySeconds = 5 * 60, -- shorter breaks don't count
	MaxSeconds = 4 * 60 * 60, -- paid for at most 4 hours away
	Rate = 0.25, -- a quarter of your normal earnings
}

-- Likes: walk up to someone else's chippy sign and like it (once a day each).
Config.Likes = {
	PromptDistance = 10,
	BoardRows = 5,
}

-- Random events every few minutes (never during a Friday Night Rush).
Config.Events = {
	Enabled = true,
	FirstAfter = 5 * 60,
	MinGap = 6 * 60,
	MaxGap = 10 * 60,
	Coach = { Seconds = 90, Multiplier = 1.5, CustomerSpeedUp = 1.8 },
	Sunny = { Seconds = 120, Multiplier = 1.25 },
	BossGull = { Hits = 6, StealFactor = 3, BonusFactor = 5, GraceSeconds = 180 },
}

-- Badges: create them in the Creator Hub and paste the IDs. 0 = not made
-- yet (that badge just isn't awarded).
export type BadgeDef = { key: string, id: number, name: string, description: string }
Config.Badges = {
	{ key = "welcome", id = 0, name = "Fresh Batter", description = "Opened your very first chippy." },
	{ key = "kiosk", id = 0, name = "Moving Up", description = "Swapped the rusty van for a kiosk." },
	{ key = "shop", id = 0, name = "Proper Chippy", description = "Opened a real fish and chip shop." },
	{ key = "pier", id = 0, name = "End of the Pier", description = "Built your own pier out over the sea." },
	{ key = "branch", id = 0, name = "Chain Reaction", description = "Opened a new branch." },
	{ key = "millionaire", id = 0, name = "Chip Millionaire", description = "Earned a million pounds in total." },
	{ key = "gulls", id = 0, name = "Gull Buster", description = "Shooed 100 seagulls." },
	{ key = "perfect", id = 0, name = "Golden Touch", description = "Fried 25 perfect baskets of chips." },
	{ key = "liked", id = 0, name = "Local Favourite", description = "Got 10 likes from other players." },
} :: { BadgeDef }

-- Paid items ------------------------------------------------------------------
-- Paste the IDs from the Creator Dashboard here. 0 = not made yet: the shop
-- shows "Coming soon" and nothing breaks. Prices shown in the game always come
-- live from Roblox; RobuxGuide is only a note of what to set.

export type PassDef = { key: string, id: number, name: string, description: string, RobuxGuide: number }
export type ProductDef = {
	key: string,
	id: number,
	name: string,
	description: string,
	RobuxGuide: number,
	kind: string, -- "rush" | "cash"
	seconds: number?, -- cash packs: worth this many seconds of your earnings
	minimum: number?, -- cash packs: never less than this
}

Config.Passes = {
	{
		key = "DoubleCash",
		id = 2125347699,
		name = "2x Cash",
		description = "Everything you earn is doubled. For good.",
		RobuxGuide = 199,
	},
	{
		key = "AutoCollect",
		id = 2125333747,
		name = "Auto-collect",
		description = "Your till empties into your bank by itself every few seconds.",
		RobuxGuide = 149,
	},
	{
		key = "GoldenChippy",
		id = 2123927314,
		name = "Golden Chippy",
		description = "A gold crown and glitter on your chippy, sparkles on you, and a gold chat tag.",
		RobuxGuide = 249,
	},
	{
		key = "Bodyguard",
		id = 2126662916,
		name = "Seagull Bodyguard",
		description = "Big Ron guards your till and sends every gull packing.",
		RobuxGuide = 99,
	},
} :: { PassDef }

Config.Products = {
	{
		key = "ServerRush",
		id = 3746871613,
		name = "Server Rush",
		description = "Start a Friday Night Rush for everyone now (or add 3 minutes to one).",
		RobuxGuide = 49,
		kind = "rush",
	},
	{
		key = "CashSmall",
		id = 3746871651,
		name = "Bag of Chips",
		description = "Cash worth 2 minutes of your earnings.",
		RobuxGuide = 25,
		kind = "cash",
		seconds = 120,
		minimum = 100,
	},
	{
		key = "CashMedium",
		id = 3746871668,
		name = "Fish Supper",
		description = "Cash worth 7 minutes of your earnings.",
		RobuxGuide = 79,
		kind = "cash",
		seconds = 420,
		minimum = 400,
	},
	{
		key = "CashLarge",
		id = 3746871681,
		name = "Family Feast",
		description = "Cash worth 20 minutes of your earnings.",
		RobuxGuide = 199,
		kind = "cash",
		seconds = 1200,
		minimum = 1500,
	},
} :: { ProductDef }

Config.PassEffects = {
	DoubleCashMultiplier = 2,
	AutoCollectSeconds = 5,
	BodyguardShooSeconds = 2.5, -- Big Ron shoos each gull this fast
}

Config.Purchases = {
	MaxReceipts = 100, -- remembered purchase ids, so nothing is granted twice
	QuoteSeconds = 600, -- a shown pack amount is honoured for 10 minutes
}

-- Saving --------------------------------------------------------------------
Config.Save = {
	StoreName = "CodAlmighty_PlayerData_v1", -- changing this starts everyone afresh
	DataVersion = 5, -- bump when the save layout changes, and add a migration
	AutosaveSeconds = 60,
	LockExpirySeconds = 240, -- a crashed server's lock is ignored after this
	LoadAttempts = 7, -- tries while another server still holds the lock
	LockRetrySeconds = 5,
	ErrorRetries = 3, -- tries when Roblox's data stores have an error
	ErrorRetrySeconds = 2,
}

-- Owner-only test menu. The server checks every request.
-- The game's owner always gets it; add other tester UserIds here.
-- Day and night, and the odd drizzle (looks only: never changes earnings) ---
Config.Ambience = {
	DayNightEnabled = true,
	CycleSeconds = 20 * 60, -- one full day; most of it is sunny daytime
}

-- Weather: it changes every few minutes and it matters.
--   sunny   more people out: customers come faster, +10% cash
--   fair    normal
--   drizzle everyone wants hot chips: +15% cash, customers a bit faster
--   storm   big waves, gulls stay away (no raids), fewer people out
export type WeatherKind = "sunny" | "fair" | "drizzle" | "storm"
Config.Weather = {
	Enabled = true,
	MinSeconds = 3 * 60, -- how long each spell lasts (random in this range)
	MaxSeconds = 6 * 60,
	Chance = { sunny = 0.35, fair = 0.33, drizzle = 0.22, storm = 0.1 } :: { [string]: number },
	Cash = { sunny = 1.1, fair = 1, drizzle = 1.15, storm = 1 } :: { [string]: number },
	Customers = { sunny = 1.3, fair = 1, drizzle = 1.15, storm = 0.75 } :: { [string]: number },
	Label = { sunny = "Sunny", fair = "Fair", drizzle = "Drizzle", storm = "Storm" } :: { [string]: string },
	Effect = {
		sunny = "Busy beach: +10% cash",
		fair = "",
		drizzle = "Hot chip weather: +15% cash",
		storm = "No gull raids",
	} :: { [string]: string },
}

-- The rival van (Greasy Gary's): parks outside someone's chippy now and
-- then and races them for customers.
Config.Rival = {
	Enabled = true,
	FirstMin = 6 * 60, -- first visit in the server (random in this range)
	FirstMax = 10 * 60,
	MinGap = 9 * 60, -- then this long between visits
	MaxGap = 15 * 60,
	MinPlaySeconds = 8 * 60, -- leave brand-new players alone
	Seconds = 120, -- how long he stays if nobody sees him off
	Slowdown = 1.6, -- your customers come this many times slower meanwhile
	GaryPace = 1.15, -- Gary sells one every (your customer interval x this)
	WinLead = 8, -- get this far ahead and he gives up early
	PrizeSeconds = 60, -- beating him pays this many seconds of earnings
	PrizeMin = 100,
	ParkX = 24, -- where he parks: right of the plot's middle...
	ParkZ = 2.3, -- ...on the cycle lane in front
	Points = { customer = 1, perfect = 2, vip = 3 } :: { [string]: number },
}

-- Star rating: how customers rate your chippy, 1 to 5 stars. Good service
-- raises it, slip-ups lower it, and it slowly settles back towards 3 stars.
-- Each star above 3 is +5% cash; each below is -5%.
Config.Rating = {
	Start = 3,
	Settle = 3, -- where it drifts back to when nothing happens
	SettlePerMinute = 0.04, -- how fast it drifts there
	CashPerStar = 0.05,
	CustomersPerStar = 0.06, -- and customers come 6% faster per star over 3
	ReviewChance = 0.3, -- share of customers who leave a review
	-- what moves it
	Change = {
		perfect = 0.12, -- a perfect basket of chips
		good = 0.04,
		soggy = -0.06,
		burnt = -0.1,
		vip = 0.2, -- served a VIP in time
		vipLost = -0.25, -- a VIP gave up waiting
		gullStole = -0.06,
		gullShooed = 0.02,
		rivalBeaten = 0.35,
		rivalWon = -0.3,
	} :: { [string]: number },
	-- what customers write, by star level (1..5)
	Reviews = {
		{ "Gull pinched my chips. Never again.", "Soggy batter. Sad.", "Waited ages, chips were cold." },
		{ "Chips were okay, batter was floppy.", "A bit slow today.", "Bit greasy for my liking." },
		{ "Decent fish supper.", "Nice enough. Good view of the sea.", "Proper chips, fair price." },
		{ "Crispy batter, lovely and hot!", "Friendly staff and quick service.", "Best curry sauce in town." },
		{ "Best chips on the coast!", "Perfect batter, worth the queue!", "Five stars. Would fight a gull for these." },
	} :: { { string } },
}

Config.TestMenu = {
	Enabled = true,
	ExtraUserIds = {} :: { number },
	CashAmounts = { 1000, 100000, 1000000 },
	MaxErrors = 30, -- how many recent errors to keep
	RequestsPerMinute = 30,
}

-- Messages the error list ignores (Roblox noise, not our game)
Config.IgnoredErrors = {
	"SurfaceAppearance", -- avatar textures that fail to load on some devices
}

-- Sounds: 0 means "not set yet" and that sound stays silent. These are
-- original, made by tools/make_audio.py (files in art/audio).
Config.Sounds = {
	Purchase = 109022605500075,
	CashCollect = 82021755048769,
	Squawk = 133269765600623, -- seagull warning
	Rush = 118937343624398, -- Friday Night Rush starting
	Music = 120656786781087, -- background music (loops); must be music you own or that Roblox licenses
	PierMusic = 107626143677546, -- fairground organ waltz, plays while you're out on a pier
	Sizzle = 115399251013575, -- hot oil, loops at every fryer (3D)
	Waves = 107112463332151, -- surf, loops, louder near the sea
	Whoosh = 121277041937711, -- helter skelter
	ArcadeWin = 118785007436248,
	ArcadeMiss = 106928794821044,
	Foghorn = 82398550810513, -- lighthouse horn on misty mornings
	IceCreamChime = 85710959315454, -- the ice cream van's tune
	TownLoop = 129571613379678, -- birdsong and a far-off town hum, by the houses and parks
	HarbourLoop = 89592429722909, -- water on the quay and rigging clinks, at the harbour
	ArcadeLoop = 78175605101014, -- bleeps and coins inside the pier arcades
	RainLoop = 118765370731176, -- drizzle pattering on the prom
	StormLoop = 75152291866444, -- heavy rain and gusting wind
	Thunder = 83131044317872, -- a crack and a long rumble
}

-- Colours (bright seaside palette), as { red, green, blue } from 0 to 255
Config.Colours = {
	Sand = { 241, 214, 151 },
	Sea = { 64, 170, 214 },
	Promenade = { 230, 230, 222 },
	Plot = { 180, 222, 140 },
	ButtonAfford = { 70, 205, 95 },
	ButtonTooDear = { 225, 80, 70 },
	Till = { 255, 200, 40 },
	VanRust = { 176, 110, 70 },
	VanCream = { 245, 236, 210 },
}

return Config
