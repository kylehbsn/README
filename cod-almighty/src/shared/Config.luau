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
	SpawnInterval = { Van = 3.5, Kiosk = 2.5, Shop = 1.8 } :: { [string]: number },
	WalkSpeed = 10, -- studs per second
	ServeSeconds = 1.2,
}

-- Buttons and till --------------------------------------------------------
Config.Touch = {
	ButtonCooldown = 0.6, -- per player
	TillCooldown = 0.5,
	MaxTouchDistance = 12, -- studs from the pad centre, stops odd touches
}

-- Stages, in order --------------------------------------------------------
Config.Stages = { "Van", "Kiosk", "Shop" }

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
	{ id = "peas", name = "Mushy Peas", stage = "Kiosk", kind = "menu", cost = 3500, income = 18 },
	{ id = "fryer3", name = "Twin Fryer", stage = "Kiosk", kind = "fryer", cost = 4600, income = 22 },
	{ id = "curry", name = "Curry Sauce", stage = "Kiosk", kind = "menu", cost = 6000, income = 24 },
	{ id = "neonsign", name = "Neon Fish Sign", stage = "Kiosk", kind = "sign", cost = 7800, income = 26 },
	{ id = "benches", name = "Picnic Benches", stage = "Kiosk", kind = "seating", cost = 10000, income = 30 },
	{ id = "pat", name = "Staff: Auntie Pat", stage = "Kiosk", kind = "staff", cost = 13000, income = 36 },
	{ id = "umbrellas", name = "Beach Umbrellas", stage = "Kiosk", kind = "decor", cost = 16500, income = 40 },
	{ id = "eggs", name = "Pickled Eggs", stage = "Kiosk", kind = "menu", cost = 21000, income = 44 },
	{ id = "fryer4", name = "Turbo Fryer", stage = "Kiosk", kind = "fryer", cost = 26500, income = 52 },
	{ id = "baskets", name = "Hanging Baskets", stage = "Kiosk", kind = "decor", cost = 33000, income = 56 },
	{ id = "pebbles", name = "Pebble Path", stage = "Kiosk", kind = "decor", cost = 41000, income = 60 },
	{
		id = "shop",
		name = "Upgrade to Shop",
		stage = "Kiosk",
		kind = "stage",
		cost = 52000,
		income = 90,
		unlocks = "Shop",
	},

	-- Shop (built in milestone 2) -------------------------------------------
	{ id = "gravy", name = "Gravy", stage = "Shop", kind = "menu", cost = 78000, income = 90 },
	{ id = "range", name = "Industrial Range", stage = "Shop", kind = "fryer", cost = 98400, income = 110 },
	{ id = "barry", name = "Chef: Big Barry", stage = "Shop", kind = "staff", cost = 124800, income = 120 },
	{ id = "booths", name = "Booth Seating", stage = "Shop", kind = "seating", cost = 156000, income = 130 },
	{ id = "statue", name = "Giant Cod Statue", stage = "Shop", kind = "decor", cost = 198000, income = 140 },
	{ id = "lights", name = "Fairy Lights", stage = "Shop", kind = "decor", cost = 246000, income = 150 },
	{ id = "priya", name = "Waiter: Priya", stage = "Shop", kind = "staff", cost = 306000, income = 170 },
	{ id = "floor", name = "Chequered Floor", stage = "Shop", kind = "decor", cost = 384000, income = 180 },
	{ id = "jukebox", name = "Jukebox", stage = "Shop", kind = "decor", cost = 480000, income = 190 },
	{ id = "megafryer", name = "Mega Fryer", stage = "Shop", kind = "fryer", cost = 600000, income = 220 },
	{ id = "display", name = "Window Display", stage = "Shop", kind = "decor", cost = 744000, income = 230 },
	{ id = "goldsign", name = "Golden Fish Sign", stage = "Shop", kind = "sign", cost = 936000, income = 260 },
} :: { Upgrade }

-- Stages switched on in this build.
Config.EnabledStages = { Van = true, Kiosk = true, Shop = true } :: { [string]: boolean }

-- New branches -------------------------------------------------------------
-- Unlocks once every Shop upgrade is bought. Resets cash and upgrades and
-- adds Config.Economy.BranchBonus earnings for good.
Config.Branch = {
	Enabled = true,
	ButtonName = "Open a New Branch",
}

-- Saving --------------------------------------------------------------------
Config.Save = {
	StoreName = "CodAlmighty_PlayerData_v1", -- changing this starts everyone afresh
	DataVersion = 1, -- bump when the save layout changes, and add a migration
	AutosaveSeconds = 60,
	LockExpirySeconds = 240, -- a crashed server's lock is ignored after this
	LoadAttempts = 7, -- tries while another server still holds the lock
	LockRetrySeconds = 5,
	ErrorRetries = 3, -- tries when Roblox's data stores have an error
	ErrorRetrySeconds = 2,
}

-- Owner-only test menu. The server checks every request.
-- The game's owner always gets it; add other tester UserIds here.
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

-- Sounds and images: 0 means "not set yet", and the game stays silent / plain.
Config.Sounds = {
	Purchase = 0,
	CashCollect = 0,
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
