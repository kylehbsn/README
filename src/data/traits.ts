// Every trait a strain can carry.
// Tier 1 traits come from ingredients (or starter buds). Tiers 2-5 only come from reactions.
// To add a trait: add an entry here, then give it an ingredient (tier 1) or a reaction (tier 2+).

export type Tier = 1 | 2 | 3 | 4 | 5;

/** Visual layers the bud renderer knows how to draw. */
export type Feature =
  | 'flames' | 'ice' | 'drips' | 'sparks' | 'moons' | 'eyes' | 'gold' | 'bubbles'
  | 'stink' | 'stars' | 'smoke' | 'speed' | 'spots' | 'rainbow' | 'ghosts' | 'lightning'
  | 'hearts' | 'scales' | 'fur' | 'halo' | 'tentacles' | 'gears' | 'crown' | 'clouds'
  | 'swirl' | 'glow' | 'cracks' | 'holes' | 'coins' | 'clock' | 'skulls' | 'waves'
  | 'lava' | 'shake' | 'horn' | 'clovers' | 'blast' | 'snow' | 'leaves' | 'stripes';

export interface Trait {
  id: string;
  name: string;
  tier: Tier;
  /** Main colour this trait pushes into the bud. */
  color: string;
  feature?: Feature;
  /** Daft made-up "effect" shown on the reveal. Pure fantasy. */
  effect: string;
  /** Line used in the catalogue description. */
  blurb: string;
  /** Words used to build strain names. */
  words: string[];
}

const t = (
  id: string, name: string, tier: Tier, color: string, feature: Feature | undefined,
  effect: string, blurb: string, words: string[],
): Trait => ({ id, name, tier, color, feature, effect, blurb, words });

export const TRAITS: Trait[] = [
  // ───────────── Tier 1: starter bud traits ─────────────
  t('mellow', 'Mellow', 1, '#9bd36a', undefined, 'Agrees with everything you say', 'Has the energy of a Sunday afternoon in a garden centre.', ['Mellow', 'Easy', 'Sunday']),
  t('giggly', 'Giggly', 1, '#ffb3d9', 'hearts', 'Finds the word "spatula" hilarious', 'Snorts at its own jokes before finishing them.', ['Giggle', 'Chuckle', 'Titter']),
  t('sleepy', 'Sleepy', 1, '#8fa3ff', 'clouds', 'Yawns in a way that spreads to the whole room', 'Last seen nodding off during its own introduction.', ['Snooze', 'Dozy', 'Kip']),

  // ───────────── Tier 1: Garage ─────────────
  t('flammable', 'Flammable', 1, '#ff8a00', 'smoke', 'Keep away from birthday cakes', 'Smells faintly of a petrol station at 3am.', ['Diesel', 'Forecourt', 'Unleaded']),
  t('charged', 'Charged', 1, '#ffe600', 'sparks', 'Makes your hair stand up a bit', 'Hums quietly. Nobody knows why.', ['Volt', 'Amp', 'Buzz']),
  t('greasy', 'Greasy', 1, '#3a3226', 'drips', 'Leaves fingerprints on everything', 'Feels like the inside of a lay-by burger van.', ['Grease', 'Sump', 'Slick']),
  t('painted', 'Painted', 1, '#ff4fa3', 'spots', 'Turns your thoughts a fetching magnolia', 'Two coats. Should have been three.', ['Gloss', 'Emulsion', 'Magnolia']),
  t('toxic', 'Toxic', 1, '#7dff3a', 'drips', 'Glows when it feels judged', 'Comes with a skull sticker it put on itself.', ['Toxic', 'Hazard', 'Sludge']),
  t('smoky', 'Smoky', 1, '#8c8c8c', 'smoke', 'Coughs politely at intervals', 'Smells like a bus that has given up.', ['Exhaust', 'Fume', 'Smog']),
  t('rusty', 'Rusty', 1, '#b5562b', 'spots', 'Creaks when it stands up', 'Has not passed its MOT since 2004.', ['Rust', 'Corroded', 'Scrapyard']),
  t('bouncy', 'Bouncy', 1, '#4a4a58', 'waves', 'Bounces off walls (metaphorically)', 'Retreaded twice. Still optimistic.', ['Boing', 'Rubber', 'Spring']),
  t('sticky', 'Sticky', 1, '#e8d9a0', 'drips', 'Holds onto grudges and fingers', 'You will be finding bits of it for weeks.', ['Sticky', 'Tacky', 'Glue']),
  t('fresh', 'Pine-Fresh', 1, '#00c070', 'leaves', 'Makes everything smell like a taxi', 'Dangles from mirrors. Judges your driving.', ['Pine', 'Fresh', 'Dangler']),
  t('noisy', 'Noisy', 1, '#ff3860', 'waves', 'Goes off for no reason at 2am', 'Nobody has ever checked whether it was being stolen.', ['Alarm', 'Klaxon', 'Racket']),

  // ───────────── Tier 1: Kitchen ─────────────
  t('spicy', 'Spicy', 1, '#ff2a2a', 'flames', 'Makes your ears go red', 'Rated "rather warm" by people who say "rather".', ['Chilli', 'Hot', 'Pepper']),
  t('cheesy', 'Cheesy', 1, '#ffd23f', 'holes', 'Tells puns. Constantly.', 'Matured in a cave. Did not enjoy the cave.', ['Cheddar', 'Cheese', 'Stilton']),
  t('gassy', 'Gassy', 1, '#c88b3a', 'bubbles', 'Blames it on the dog', 'Not to be enjoyed in a lift.', ['Trump', 'Beanz', 'Parp']),
  t('sweet', 'Sweet', 1, '#ffb300', 'drips', 'Calls everyone "pet"', 'Sticky, golden and slightly smug about it.', ['Honey', 'Sugar', 'Syrup']),
  t('jittery', 'Jittery', 1, '#6f4e37', 'shake', 'Vibrates gently during meetings', 'Has had four flat whites and an opinion.', ['Espresso', 'Brew', 'Jitter']),
  t('munchy', 'Munchy', 1, '#e94f37', 'spots', 'Eyes up your crisps', 'Constantly looking in the fridge, hoping.', ['Munch', 'Slice', 'Crust']),
  t('polite', 'Polite', 1, '#c9a27a', undefined, 'Apologises to furniture', 'Will not start eating until everyone is served.', ['Cuppa', 'Brew', 'Biscuit']),
  t('pungent', 'Pungent', 1, '#f5f1d0', 'stink', 'Wards off vampires and friends', 'Can be smelled from the next postcode.', ['Garlic', 'Whiff', 'Honk']),
  t('chilly', 'Chilly', 1, '#9be7ff', 'ice', 'Gives the cold shoulder', 'Straight from the back of the freezer, next to some mystery peas.', ['Frost', 'Ice', 'Nippy']),
  t('sour', 'Sour', 1, '#f4ff52', undefined, 'Pulls a face at everything', 'Has strong opinions about the bins.', ['Lemon', 'Sour', 'Tang']),
  t('wobbly', 'Wobbly', 1, '#ffe58a', 'shake', 'Cannot sit still in a trifle', 'Has a skin on top. Proud of it.', ['Custard', 'Wobble', 'Jelly']),
  t('divisive', 'Divisive', 1, '#3b1f0e', 'drips', 'Splits the room fifty-fifty', 'You either love it or you have taste.', ['Yeast', 'Marmalade', 'Spread']),

  // ───────────── Tier 1: Dodgy ─────────────
  t('speedy', 'Speedy', 1, '#f2f2f2', 'speed', 'Talks very fast about cryptocurrency', 'Went to a party in 1997 and never fully came back.', ['Rocket', 'Zoom', 'Turbo']),
  t('trippy', 'Trippy', 1, '#c04bff', 'swirl', 'The wallpaper starts winking', 'Found growing on a log that knew too much.', ['Shroom', 'Toadstool', 'Spore']),
  t('boozy', 'Boozy', 1, '#d7f3ff', 'bubbles', 'Says "I love you, mate" to a lamppost', 'Lost a shoe somewhere. Does not mind.', ['Vodka', 'Shots', 'Bender']),
  t('hyper', 'Hyper', 1, '#39ff14', 'speed', 'Runs laps of the kitchen', 'Tastes like a battery dipped in squash.', ['Rhino', 'Rave', 'Neon']),
  t('floaty', 'Floaty', 1, '#ffd1f0', 'clouds', 'Speaks in a squeaky voice', 'Drifts off whenever the conversation gets boring.', ['Balloon', 'Helium', 'Float']),
  t('golden', 'Golden', 1, '#ffcc33', 'gold', 'Expects to be addressed as "Your Grace"', 'Fell off the back of a lorry. A very posh lorry.', ['Gold', 'Bullion', 'Gilt']),
  t('tequila', 'Tequila', 1, '#f0b43c', 'shake', 'Licks the salt off everything, including you', 'One tequila, two tequila, three tequila, floor.', ['Slammer', 'Worm', 'Agave']),
  t('lucky', 'Lucky', 1, '#2ecc71', 'clovers', 'Always finds a parking space', 'Won a tenner once and has never shut up about it.', ['Lucky', 'Jackpot', 'Clover']),
  t('smooth', 'Smooth', 1, '#ff6ec7', 'hearts', 'Winks at strangers', 'Wears a shirt unbuttoned one button too far.', ['Smooth', 'Velvet', 'Charmer']),
  t('sparkly', 'Sparkly', 1, '#fff275', 'stars', 'Whistles and goes bang', 'Never to be held in the hand. Says so on the side.', ['Sparkler', 'Rocket', 'Catherine']),
  t('grubby', 'Grubby', 1, '#5a4632', 'spots', 'Sticks to the soles of shoes', 'Has absorbed forty years of spilled lager.', ['Carpet', 'Snug', 'Taproom']),
  t('inky', 'Inky', 1, '#2a2a8e', 'stripes', 'Spells "MUM" in a heart', 'Hurts a bit. Worth it. Probably.', ['Ink', 'Tattoo', 'Sailor']),

  // ───────────── Tier 1: Weird ─────────────
  t('spooky', 'Spooky', 1, '#e8f0ff', 'ghosts', 'Says "woooo" when leaving rooms', 'Rattles chains in the airing cupboard.', ['Ghost', 'Phantom', 'Boo']),
  t('radioactive', 'Radioactive', 1, '#b6ff00', 'glow', 'Makes the Geiger counter cheer', 'Glows. Do not ask it to stop glowing.', ['Uranium', 'Isotope', 'Glow']),
  t('lunar', 'Lunar', 1, '#d9d9e8', 'moons', 'Howls at a lamp', 'Picked up on a very small step.', ['Moon', 'Crater', 'Lunar']),
  t('alien', 'Alien', 1, '#00ff9c', 'eyes', 'Probes things', 'Came in peace. Stayed for the biscuits.', ['Martian', 'Zorg', 'Probe']),
  t('void', 'Void', 1, '#111122', 'swirl', 'Stares back', 'Light goes in. Light does not come out.', ['Void', 'Abyss', 'Null']),
  t('cursed', 'Cursed', 1, '#7a2bbf', 'skulls', 'Makes printers jam', 'Do not open the box. Somebody opened the box.', ['Cursed', 'Hex', 'Jinx']),
  t('magical', 'Magical', 1, '#ff9bf5', 'horn', 'Leaves rainbows on the sofa', 'Plucked from a unicorn who was very understanding.', ['Unicorn', 'Sparkle', 'Mystic']),
  t('stormy', 'Stormy', 1, '#5c6b8a', 'lightning', 'Has a little cloud over its head', 'Bottled from a thunderstorm over Swindon.', ['Storm', 'Thunder', 'Gale']),
  t('scaly', 'Scaly', 1, '#2f9e6b', 'scales', 'Hoards shiny things', 'Shed by a dragon having a mid-life crisis.', ['Dragon', 'Wyrm', 'Scale']),
  t('psychic', 'Psychic', 1, '#ff6b9d', 'eyes', 'Knows what you had for breakfast', 'It saw this description coming.', ['Oracle', 'Seer', 'Eye']),
  t('timeless', 'Timeless', 1, '#7fe0d6', 'clock', 'Arrives before it leaves', 'Was here before you. Will be here after. Sorry.', ['Chrono', 'Epoch', 'Tick']),
  t('hairy', 'Hairy', 1, '#a87b52', 'fur', 'Needs a trim', 'Contains at least one wizard\'s breakfast.', ['Beard', 'Shaggy', 'Wizard']),

  // ───────────── Tier 2 ─────────────
  t('explosive', 'Explosive', 2, '#ff5500', 'blast', 'Goes off at the slightest provocation', 'Banned from three allotments.', ['Kaboom', 'Blast', 'Detonator']),
  t('scorching', 'Scorching', 2, '#ff3300', 'flames', 'Melts nearby ice lollies', 'Rated "nope" on the Scoville scale.', ['Inferno', 'Scorch', 'Blaze']),
  t('slushy', 'Slushy', 2, '#7fd4ff', 'ice', 'Brain freeze, but emotionally', 'Tastes blue. Not blue-raspberry. Just blue.', ['Slush', 'Brainfreeze', 'Polar']),
  t('turbo', 'Turbo', 2, '#ffffff', 'speed', 'Finishes sentences before starting them', 'Breaks the speed limit standing still.', ['Turbo', 'Nitro', 'Overdrive']),
  t('overclocked', 'Overclocked', 2, '#d4ff00', 'sparks', 'Runs hot. Very hot.', 'Fan noise intensifies.', ['Overclock', 'Gigahertz', 'Circuit']),
  t('gooey', 'Gooey', 2, '#ffc21a', 'drips', 'Stretches when pulled apart', 'Toastie-grade melting point.', ['Melt', 'Goo', 'Fondue']),
  t('zingy', 'Zingy', 2, '#e3ff5c', 'stars', 'Makes your face fold in half', 'Sherbet with a grudge.', ['Zing', 'Sherbet', 'Fizz']),
  t('psychedelic', 'Psychedelic', 2, '#ff00d4', 'rainbow', 'Colours have opinions now', 'The pattern on your nan\'s carpet, come alive.', ['Kaleido', 'Groovy', 'Fractal']),
  t('haunted', 'Haunted', 2, '#c9b8ff', 'ghosts', 'Doors close by themselves', 'Previous owner never left.', ['Haunted', 'Poltergeist', 'Spectre']),
  t('battered', 'Battered', 2, '#d9a441', 'spots', 'Asks for salt and vinegar', 'Deep-fried in last Tuesday\'s oil.', ['Chippy', 'Battered', 'Saveloy']),
  t('jackpot', 'Jackpot', 2, '#ffd700', 'coins', 'Spits out coins when hiccuping', 'Three cherries every time.', ['Jackpot', 'Bonanza', 'Payout']),
  t('cosmic', 'Cosmic', 2, '#6a5cff', 'stars', 'Hums the theme to a space documentary', 'Stardust with a bit of fluff on it.', ['Cosmic', 'Nebula', 'Starlight']),
  t('thunderous', 'Thunderous', 2, '#a0b4ff', 'lightning', 'Rumbles in the distance', 'Makes dogs hide under the table.', ['Thunder', 'Bolt', 'Rumble']),
  t('rank', 'Rank', 2, '#9fb02c', 'stink', 'Clears rooms', 'Has been reported to the council.', ['Rank', 'Honker', 'Bin-Day']),
  t('dreamy', 'Dreamy', 2, '#ffc6ff', 'clouds', 'Sighs at sunsets', 'Lives on a cloud and pays no rent.', ['Dream', 'Cloud', 'Daydream']),
  t('enlightened', 'Enlightened', 2, '#fff0a8', 'halo', 'Understands the offside rule', 'Has seen the light. It was a fridge.', ['Zen', 'Guru', 'Chakra']),
  t('cryptid', 'Cryptid', 2, '#6b8f3c', 'fur', 'Only photographed blurrily', 'Spotted near a loch, allegedly.', ['Bigfoot', 'Yeti', 'Nessie']),
  t('mutagenic', 'Mutagenic', 2, '#a6ff4d', 'glow', 'Grows an extra thumb (temporarily)', 'Its lab coat has a lab coat.', ['Mutant', 'Gene', 'Splice']),
  t('gummy', 'Gummy', 2, '#ff7ab8', 'drips', 'Bounces when dropped', 'Chewy enough to remove a filling.', ['Gummy', 'Chewy', 'Bear']),
  t('squiffy', 'Squiffy', 2, '#e6d6ff', 'bubbles', 'Laughs at the wallpaper, politely', 'Has had one sherry and is now "a bit squiffy".', ['Squiffy', 'Sozzled', 'Tipsy']),
  t('couchlocked', 'Couch-Locked', 2, '#7c85d6', 'clouds', 'Becomes one with the settee', 'Has not moved since the last series finale.', ['Sofa', 'Settee', 'Cushion']),
  t('hysterical', 'Hysterical', 2, '#ff8fd2', 'hearts', 'Laughing so hard nothing comes out', 'Wheezing at a joke nobody told.', ['Hysteria', 'Wheeze', 'Cackle']),
  t('campfire', 'Campfire', 2, '#c96d2a', 'smoke', 'Tells ghost stories badly', 'Smells of sausages and wet tents.', ['Bonfire', 'Ember', 'Toast']),
  t('clanky', 'Clanky', 2, '#8a8f99', 'gears', 'Makes a noise on corners', 'Held together with gaffer tape and hope.', ['Clank', 'Gearbox', 'Spanner']),
  t('graffiti', 'Graffiti', 2, '#00e5ff', 'stripes', 'Tags everything it touches', 'Signed "BAZ" on the side. Who is Baz?', ['Spraycan', 'Tag', 'Underpass']),
  t('ancient', 'Ancient', 2, '#c2b280', 'cracks', 'Remembers when this was all fields', 'Carbon-dated to "ages ago".', ['Ancient', 'Relic', 'Fossil']),
  t('passiveaggressive', 'Passive-Aggressive', 2, '#b0a090', 'skulls', 'Leaves notes on the fridge', 'As per its last email.', ['Per-My-Email', 'Fine', 'Noted']),
  t('rowdy', 'Rowdy', 2, '#ff6a00', 'waves', 'Starts a conga', 'Banned from every pub with a carpet.', ['Rowdy', 'Lairy', 'Conga']),
  t('jiggly', 'Jiggly', 2, '#ffdd99', 'shake', 'Wobbles in harmony', 'Every movement has an encore.', ['Jiggle', 'Wobbler', 'Blancmange']),
  t('bling', 'Bling', 2, '#fff6a0', 'gold', 'Requires sunglasses indoors', 'Dripping in it. Mostly from a cracker.', ['Bling', 'Ice', 'Dripped']),
  t('eclipsed', 'Eclipsed', 2, '#2c2a4a', 'moons', 'Makes everything go a bit dark', 'Hides behind itself.', ['Eclipse', 'Umbra', 'Penumbra']),

  // ───────────── Tier 3 ─────────────
  t('volcanic', 'Volcanic', 3, '#ff3d00', 'lava', 'Erupts during small talk', 'Grown on the side of a very angry mountain.', ['Volcano', 'Magma', 'Lava']),
  t('hypersonic', 'Hypersonic', 3, '#e0f7ff', 'speed', 'Leaves a sonic boom when it nods', 'Arrives before its own noise.', ['Mach', 'Sonic', 'Jetstream']),
  t('undead', 'Undead', 3, '#8fbf8f', 'skulls', 'Moans for brains, settles for crisps', 'Dug itself up. Very rude.', ['Zombie', 'Ghoul', 'Grave']),
  t('astral', 'Astral', 3, '#8a7dff', 'stars', 'Leaves its body to get snacks', 'Projected from a higher plane, economy class.', ['Astral', 'Ethereal', 'Starwalk']),
  t('megavolt', 'Megavolt', 3, '#fff700', 'lightning', 'Powers a small town', 'Do not lick. We mean it this time.', ['Megavolt', 'Tesla', 'Dynamo']),
  t('minted', 'Minted', 3, '#ffe066', 'coins', 'Buys a round for the whole pub', 'Absolutely loaded. Still uses coupons.', ['Minted', 'Loaded', 'Moneybags']),
  t('blizzard', 'Blizzard', 3, '#d0f0ff', 'snow', 'Cancels school for a week', 'The kind of cold that gets into your teeth.', ['Blizzard', 'Whiteout', 'Tundra']),
  t('deepfried', 'Deep-Fried', 3, '#c98a2b', 'drips', 'Arteries file a complaint', 'Battered, fried, then battered again for luck.', ['Deep-Fried', 'Munchbox', 'Crispy']),
  t('biohazard', 'Biohazard', 3, '#c8ff00', 'skulls', 'Requires a hazmat suit and a permission slip', 'The council have sent a man round.', ['Biohazard', 'Quarantine', 'Hazmat']),
  t('nirvana', 'Nirvana', 3, '#fffbe0', 'halo', 'Smiles serenely at traffic jams', 'Reached inner peace on the M25.', ['Nirvana', 'Bliss', 'Lotus']),
  t('mythical', 'Mythical', 3, '#4f9e5f', 'horn', 'Appears in local legends', 'Your uncle swears he saw it once.', ['Legend', 'Myth', 'Fable']),
  t('sofagoblin', 'Sofa Goblin', 3, '#6f7a4a', 'eyes', 'Lives between the cushions', 'Found with 14 remotes and a sausage roll.', ['Goblin', 'Gremlin', 'Lurker']),
  t('unhinged', 'Unhinged', 3, '#ff2bd6', 'swirl', 'Rearranges the furniture at 4am', 'Door came off. So did everything else.', ['Unhinged', 'Bonkers', 'Barmy']),
  t('robotic', 'Robotic', 3, '#9ab0c8', 'gears', 'Says "beep boop" unironically', 'Has a USB port where its heart should be.', ['Robo', 'Android', 'Bot']),
  t('lairy', 'Lairy', 3, '#ff4500', 'waves', 'Wants to know who you are looking at', 'Shirt off by half seven.', ['Lairy', 'Geezer', 'Kickoff']),
  t('gelatinous', 'Gelatinous', 3, '#ff9ecf', 'bubbles', 'Absorbs small objects', 'Wobbles with menace.', ['Gelatin', 'Blob', 'Ooze']),
  t('ghoststory', 'Ghost Story', 3, '#bba67a', 'ghosts', 'Holds a torch under its chin', 'It was a dark and stormy night. Then it got darker.', ['Campfire Tale', 'Spooktale', 'Torchlight']),
  t('celestial', 'Celestial', 3, '#3d2b8f', 'moons', 'Orbited by tiny moons', 'Smells of starlight and old library books.', ['Celestial', 'Heavenly', 'Orbit']),
  t('kaleidoscopic', 'Kaleidoscopic', 3, '#00ffd5', 'rainbow', 'Turns your eyes into stained glass', 'Every angle is a new disco.', ['Kaleidoscope', 'Prism', 'Disco']),
  t('neighbourfromhell', 'Neighbour From Hell', 3, '#a3473a', 'skulls', 'Drills at 7am on Sundays', 'Parks across your drive. Every. Single. Day.', ['Neighbour', 'Hedge-War', 'Drill']),
  t('mouthmelting', 'Mouth-Melting', 3, '#ff1f5a', 'flames', 'Tongue leaves home', 'Your taste buds have filed for divorce.', ['Lava-Lips', 'Tongue-Torcher', 'Ghost-Pepper']),

  // ───────────── Tier 4 ─────────────
  t('meltdown', 'Meltdown', 4, '#d7ff1a', 'glow', 'Sets off every alarm in a ten-mile radius', 'The core is fine. The core is not fine.', ['Meltdown', 'Fallout', 'Reactor']),
  t('galactic', 'Galactic', 4, '#5a3dff', 'stars', 'Has its own postcode in space', 'A spiral arm of pure nonsense.', ['Galaxy', 'Andromeda', 'Milky']),
  t('eldritch', 'Eldritch', 4, '#3a6b5a', 'tentacles', 'Speaks in a language that hurts', 'Has more eyes than a potato and fewer manners.', ['Eldritch', 'Tentacle', 'Unspeakable']),
  t('loaded', 'Loaded', 4, '#ffd000', 'crown', 'Owns a yacht called "Yacht"', 'Old money. Also new money. Lots of money.', ['Loaded', 'Tycoon', 'Fortune']),
  t('cyborg', 'Cyborg', 4, '#6ff', 'gears', 'Upgrades itself mid-sentence', 'Half bud, half machine, all firmware updates.', ['Cyborg', 'Chrome', 'Mainframe']),
  t('absolutezero', 'Absolute Zero', 4, '#e8fbff', 'ice', 'Stops time by being too cold', 'Atoms have stopped moving out of sheer respect.', ['Zero', 'Kelvin', 'Cryo']),
  t('hivemind', 'Hive Mind', 4, '#4dff88', 'eyes', 'Is now several of you', 'We are the bud. We are all the bud.', ['Hive', 'Swarm', 'Collective']),
  t('omniscient', 'Omniscient', 4, '#fff6cc', 'eyes', 'Knows where you left your keys', 'Read the terms and conditions. All of them.', ['Omni', 'All-Seeing', 'Oracle']),
  t('fullfryup', 'Full Fry-Up', 4, '#d6762f', 'drips', 'Needs a lie-down', 'Egg, bacon, beans, the lot. Twice.', ['Full-English', 'Fry-Up', 'Greasy-Spoon']),
  t('feral', 'Feral', 4, '#ff5a1f', 'fur', 'Eats chips off the floor, growls', 'Raised by foxes behind a kebab shop.', ['Feral', 'Wild', 'Rabid']),
  t('prismatic', 'Prismatic', 4, '#ffffff', 'rainbow', 'Splits light and also bills', 'Every colour at once, plus some extra.', ['Prismatic', 'Spectrum', 'Rainbow']),
  t('hurricane', 'Hurricane', 4, '#4a6b9a', 'lightning', 'Rearranges the garden furniture', 'Named after a geography teacher called Brenda.', ['Hurricane', 'Cyclone', 'Tempest']),

  // ───────────── Tier 5 ─────────────
  t('supernova', 'Supernova', 5, '#fff3b0', 'blast', 'Outshines an entire galaxy, briefly', 'A star exploded so this bud could exist. Tip accordingly.', ['Supernova', 'Starburst', 'Quasar']),
  t('ascended', 'Ascended', 5, '#fffbe6', 'halo', 'Has transcended the need for a fringe', 'Now exists on all planes. Even the budget ones.', ['Ascended', 'Divine', 'Transcendent']),
  t('eldergod', 'Elder God', 5, '#1f4d3f', 'tentacles', 'Awakens. Asks for a cuppa.', 'Slept for a billion years. Still grumpy.', ['Elder', 'Old-One', 'Leviathan']),
  t('midastouch', 'Midas Touch', 5, '#ffcf00', 'crown', 'Turns your sandwich into gold (inedible)', 'Everything it touches turns to gold, including the toilet.', ['Midas', 'Aurum', 'Golden-God']),
  t('singularity', 'Singularity', 5, '#00e1ff', 'gears', 'Becomes self-aware, unionises', 'It has read the internet. It is disappointed.', ['Singularity', 'Omega', 'Machine-God']),
  t('paradox', 'Paradox', 5, '#a8f0ff', 'clock', 'Is both on fire and frozen', 'This sentence is about this sentence.', ['Paradox', 'Loop', 'Contradiction']),
  t('hyperchromatic', 'Hyperchromatic', 5, '#ff00aa', 'rainbow', 'Invents a new colour, refuses to name it', 'Your eyes have been upgraded without consent.', ['Hyperchrome', 'Ultraviolet', 'Chroma']),
  t('bankholiday', 'Bank Holiday Weekend', 5, '#ff7b29', 'stars', 'Three days of chaos, one of regret', 'Rained the whole time. Still the best weekend ever.', ['Bank-Holiday', 'Long-Weekend', 'Monday-Off']),
];

export const TRAIT_BY_ID: Record<string, Trait> = Object.fromEntries(TRAITS.map((tr) => [tr.id, tr]));

export function trait(id: string): Trait {
  const tr = TRAIT_BY_ID[id];
  if (!tr) throw new Error(`Unknown trait: ${id}`);
  return tr;
}
