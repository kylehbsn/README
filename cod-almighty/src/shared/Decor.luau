--!strict
-- Decorating your chippy: colours for the kitchen tiles, the floor and the
-- awning, and a few decorations around the plot. Some unlock as you grow.
-- "classic" keeps the building's own colours (each stage has its own).
-- Pure rules (no Roblox services), so the offline tests can check them.

local Economy = require("./Economy")

export type Unlock = { stage: number?, upgrades: number?, branches: number? }
export type Option = { key: string, name: string, colour: { number }, unlock: Unlock? }
export type Item = { key: string, name: string, description: string, unlock: Unlock? }

local Decor = {}

Decor.Slots = { "tiles", "floor", "awning" }
Decor.SlotNames = { tiles = "Kitchen tiles", floor = "Floor", awning = "Awning" } :: { [string]: string }

local KIOSK: Unlock = { stage = 2 }
local SHOP: Unlock = { stage = 3 }

Decor.Options = {
	tiles = {
		{ key = "white", name = "Classic white", colour = { 245, 248, 250 } },
		{ key = "sky", name = "Sky blue", colour = { 190, 225, 250 } },
		{ key = "mint", name = "Mint", colour = { 195, 240, 215 } },
		{ key = "lemon", name = "Lemon", colour = { 255, 243, 175 }, unlock = KIOSK },
		{ key = "pink", name = "Candy pink", colour = { 255, 205, 225 }, unlock = KIOSK },
		{ key = "lilac", name = "Lilac", colour = { 222, 208, 250 }, unlock = SHOP },
	},
	floor = {
		{ key = "classic", name = "Classic", colour = { 205, 208, 212 } },
		{ key = "grey", name = "Lino grey", colour = { 215, 210, 200 } },
		{ key = "cream", name = "Cream", colour = { 245, 235, 210 } },
		{ key = "terracotta", name = "Terracotta", colour = { 205, 120, 90 }, unlock = KIOSK },
		{ key = "mint", name = "Mint", colour = { 170, 220, 190 }, unlock = KIOSK },
		{ key = "charcoal", name = "Charcoal", colour = { 70, 72, 80 }, unlock = SHOP },
	},
	awning = {
		{ key = "classic", name = "Classic", colour = { 230, 70, 70 } },
		{ key = "red", name = "Pillar-box red", colour = { 230, 70, 70 } },
		{ key = "blue", name = "Navy blue", colour = { 50, 90, 180 } },
		{ key = "green", name = "Seaweed green", colour = { 60, 170, 100 } },
		{ key = "orange", name = "Sunset orange", colour = { 245, 150, 40 }, unlock = KIOSK },
		{ key = "purple", name = "Purple", colour = { 150, 90, 220 }, unlock = KIOSK },
		{ key = "pink", name = "Rock pink", colour = { 240, 110, 170 }, unlock = SHOP },
	},
} :: { [string]: { Option } }

Decor.Items = {
	{ key = "planters", name = "Flower Bed", description = "Bright flowers along the fence." },
	{ key = "flag", name = "Fish Flag", description = "A tall flag with a fish on it.", unlock = KIOSK },
	{ key = "lobsterpots", name = "Lobster Pots", description = "A stack of old lobster pots.", unlock = { upgrades = 20 } },
	{ key = "surfboard", name = "Surfboard", description = "Leaning on the fence, ready for a wave.", unlock = SHOP },
	{ key = "scooter", name = "Delivery Scooter", description = "Chips delivered, hot and fast.", unlock = { branches = 1 } },
} :: { Item }

local STAGE_INDEX = { Van = 1, Kiosk = 2, Shop = 3, Pier = 4 }

-- Stage unlocks stay unlocked after opening a branch (which resets you to
-- the van); upgrade counts are lifetime totals, so they never go down.
function Decor.isUnlocked(state: Economy.State, unlock: Unlock?): boolean
	if not unlock then
		return true
	end
	if unlock.stage then
		local stage = STAGE_INDEX[Economy.currentStage(state)] or 1
		if stage < unlock.stage and state.branches < 1 then
			return false
		end
	end
	if unlock.upgrades and state.stats.upgradesBought < unlock.upgrades then
		return false
	end
	if unlock.branches and state.branches < unlock.branches then
		return false
	end
	return true
end

function Decor.lockText(unlock: Unlock?): string
	if not unlock then
		return ""
	elseif unlock.stage == 2 then
		return "Open your Kiosk"
	elseif unlock.stage == 3 then
		return "Open your Shop"
	elseif unlock.upgrades then
		return "Buy " .. unlock.upgrades .. " upgrades"
	elseif unlock.branches then
		return "Open a new branch"
	end
	return "Locked"
end

function Decor.option(slot: string, key: string): Option?
	for _, o in Decor.Options[slot] or {} do
		if o.key == key then
			return o
		end
	end
	return nil
end

function Decor.item(key: string): Item?
	for _, it in Decor.Items do
		if it.key == key then
			return it
		end
	end
	return nil
end

-- The look to actually show: anything unknown or locked falls back to the
-- first (free) choice, and locked items are left out.
function Decor.effective(state: Economy.State): Economy.Look
	local look: Economy.Look = { tiles = "", floor = "", awning = "", items = {} }
	for _, slot in Decor.Slots do
		local key = (state.look :: any)[slot]
		local o = Decor.option(slot, key)
		if not o or not Decor.isUnlocked(state, o.unlock) then
			o = Decor.Options[slot][1]
		end
		(look :: any)[slot] = (o :: Option).key
	end
	for key, on in state.look.items do
		local it = Decor.item(key)
		if on and it and Decor.isUnlocked(state, it.unlock) then
			look.items[key] = true
		end
	end
	return look
end

-- Pick a colour. Returns false and a reason if it isn't allowed.
function Decor.choose(state: Economy.State, slot: string, key: string): (boolean, string?)
	local o = Decor.option(slot, key)
	if not o then
		return false, "unknown"
	end
	if not Decor.isUnlocked(state, o.unlock) then
		return false, "locked"
	end
	(state.look :: any)[slot] = key
	return true, nil
end

-- Put out or put away a decoration.
function Decor.toggle(state: Economy.State, key: string, on: boolean): (boolean, string?)
	local it = Decor.item(key)
	if not it then
		return false, "unknown"
	end
	if on and not Decor.isUnlocked(state, it.unlock) then
		return false, "locked"
	end
	state.look.items[key] = if on then true else nil
	return true, nil
end

-- Everything the Style panel needs, as plain data.
function Decor.view(state: Economy.State): { [string]: any }
	local look = Decor.effective(state)
	local slots = {}
	for i, slot in Decor.Slots do
		local options = {}
		for _, o in Decor.Options[slot] do
			local unlocked = Decor.isUnlocked(state, o.unlock)
			table.insert(options, {
				key = o.key,
				name = o.name,
				colour = o.colour,
				locked = not unlocked,
				lockText = if unlocked then "" else Decor.lockText(o.unlock),
			})
		end
		slots[i] = { slot = slot, name = Decor.SlotNames[slot], selected = (look :: any)[slot], options = options }
	end
	local items = {}
	for _, it in Decor.Items do
		local unlocked = Decor.isUnlocked(state, it.unlock)
		table.insert(items, {
			key = it.key,
			name = it.name,
			description = it.description,
			on = look.items[it.key] == true,
			locked = not unlocked,
			lockText = if unlocked then "" else Decor.lockText(it.unlock),
		})
	end
	return { slots = slots, items = items }
end

return Decor
