--!strict
-- Image IDs for our own uploaded art (textures, upgrade pictures, loading screen).
-- Made by tools/gen_images.py from art/image_ids.json: don't edit by hand.
-- A missing name gives 0, which means "skip it" everywhere it's used.

local Images = {}

Images.store = {
	loading = 138236627934136,
} :: { [string]: number }

Images.textures = {
	asphalt = 85230772166514,
	bike = 128421860343703,
	brick = 118931042000189,
	chalkboard = 88493597460946,
	chip_paper = 77653062463236,
	drain = 86579093160209,
	footprints = 109638426711264,
	front_door = 86831675061931,
	grass = 134829736780797,
	hedge = 95316845262371,
	paving = 92406426375780,
	planks = 78214834998264,
	poster_fresh = 85541540668512,
	poster_prices = 77121322966929,
	railing = 109449296612423,
	render = 76770932679936,
	roof_tiles = 90487481865814,
	sand = 71686002025851,
	sash_window = 116198227661263,
	seaweed = 107601807539385,
	shell = 91305439276007,
	shirt_football = 109619933549059,
	shirt_hawaiian = 72615453224243,
	shirt_hoodie = 107549882294322,
	shirt_stripes = 113719322089860,
	shop_sign = 138177172086465,
	slate = 128459866757568,
	steel = 128805905120518,
	stone = 130025622255042,
	tiles = 73947232192107,
	van_side = 140594238197571,
	wet_sand = 83633862253001,
	grime = 129631640912359, -- see-through dirt streaks laid over walls
	furrows = 93121655452485,
	wheat = 81747000498296,
	gravel = 105574225476006,
} :: { [string]: number }

Images.ui = {
	bolt = 81775262864241,
	brush = 102377278281157,
	cart = 106667084785462,
	chart = 135461144599140,
	check = 75867005985074,
	clock = 120572249668680,
	close = 110579461252117,
	coin = 71226771716453,
	crown = 128526264867213,
	flame = 124082091430727,
	flask = 82579584566622,
	gear = 89580069386842,
	gift = 71896277100812,
	gull = 94354283404146,
	heart = 105430798458614,
	home = 103087605941337,
	lock = 110036880459997,
	music = 139057724002865,
	shield = 107350211294634,
	shop = 133844568756936,
	sound = 81666035789127,
	star = 72175984519973,
	target = 91029979909442,
	till = 86051106692732,
	trophy = 119153392090877,
} :: { [string]: number }

Images.upgrades = {
	barry = 77000131909525,
	baskets = 79411932286371,
	benches = 127490487681387,
	booths = 73469451035889,
	bunting = 72237475622801,
	cod = 77447336383359,
	curry = 105658603561670,
	dave = 72173025931090,
	deckchairs = 109847552408903,
	display = 110477492117218,
	eggs = 137575974055391,
	floor = 83024848481311,
	fryer1 = 93152450102698,
	fryer2 = 117903821354665,
	fryer3 = 138985123318390,
	fryer4 = 137167289858682,
	goldsign = 89518886041212,
	gravy = 137113551228543,
	jukebox = 134139932021373,
	kiosk = 95307806010118,
	lights = 113958509809253,
	megafryer = 86712275865193,
	neonsign = 134164811996639,
	pat = 91886697697153,
	peas = 90854938529167,
	pebbles = 72268387635096,
	priya = 110167412943461,
	range = 113562271911610,
	sausage = 70650114574905,
	shakers = 127216782593237,
	shop = 111798241458844,
	statue = 83226313388631,
	umbrellas = 130582905129122,
	vansign = 103731309591454,
} :: { [string]: number }

-- "rbxassetid://123", or "" if we don't have that one.
function Images.get(folder: { [string]: number }?, name: string): string
	local id = folder and folder[name]
	return if id and id ~= 0 then "rbxassetid://" .. id else ""
end

return Images
