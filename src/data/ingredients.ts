// Every ingredient you can throw at a bud.
// To add one: add an entry here (its trait must exist in traits.ts),
// then draw an icon for it in src/art/icons.ts (a fallback jar is used if you don't).

export type Tab = 'garage' | 'kitchen' | 'dodgy' | 'weird';

export const TABS: { id: Tab; name: string }[] = [
  { id: 'garage', name: 'Garage' },
  { id: 'kitchen', name: 'Kitchen' },
  { id: 'dodgy', name: 'Dodgy' },
  { id: 'weird', name: 'Weird' },
];

/** How a locked ingredient gets unlocked. Starter ingredients have no unlock rule. */
export type Unlock =
  | { kind: 'start' }
  | { kind: 'strains'; n: number } // find this many strains
  | { kind: 'trait'; trait: string } // discover this trait
  | { kind: 'egg' }; // hidden: found via the Easter egg (hold the LAB logo)

export interface Ingredient {
  id: string;
  name: string;
  tab: Tab;
  /** Trait it adds. `null` only for bong water, which washes off the last trait. */
  trait: string | null;
  /** Splat colour. */
  color: string;
  unlock: Unlock;
  quip: string;
}

const START: Unlock = { kind: 'start' };
const n = (count: number): Unlock => ({ kind: 'strains', n: count });
const tr = (trait: string): Unlock => ({ kind: 'trait', trait });

export const WASH_ID = 'bong_water';

export const INGREDIENTS: Ingredient[] = [
  // ── Garage ──
  { id: 'gasoline', name: 'Gasoline', tab: 'garage', trait: 'flammable', color: '#ff8a00', unlock: START, quip: 'Premium unleaded. The cheap stuff would be rude.' },
  { id: 'battery', name: 'Car Battery', tab: 'garage', trait: 'charged', color: '#ffe600', unlock: START, quip: 'Positive end first. Or is it negative?' },
  { id: 'engine_oil', name: 'Engine Oil', tab: 'garage', trait: 'greasy', color: '#3a3226', unlock: START, quip: 'Drained from a hatchback that had seen things.' },
  { id: 'paint', name: 'Tin of Paint', tab: 'garage', trait: 'painted', color: '#ff4fa3', unlock: n(3), quip: 'Colour name: "Flamingo Regret".' },
  { id: 'antifreeze', name: 'Antifreeze', tab: 'garage', trait: 'toxic', color: '#7dff3a', unlock: tr('scorching'), quip: 'Suspiciously bright. Very much not a drink.' },
  { id: 'exhaust', name: 'Exhaust Pipe', tab: 'garage', trait: 'smoky', color: '#8c8c8c', unlock: tr('turbo'), quip: 'Fell off on the A38. Still warm.' },
  { id: 'rusty_nail', name: 'Rusty Nail', tab: 'garage', trait: 'rusty', color: '#b5562b', unlock: tr('battered'), quip: 'Up to date on its jabs. Probably.' },
  { id: 'tyre', name: 'Bald Tyre', tab: 'garage', trait: 'bouncy', color: '#4a4a58', unlock: n(8), quip: 'Tread depth: optimistic.' },
  { id: 'glue', name: 'Industrial Glue', tab: 'garage', trait: 'sticky', color: '#e8d9a0', unlock: tr('gooey'), quip: 'Bonds skin in seconds. Ask Gary.' },
  { id: 'air_freshener', name: 'Pine Tree Dangler', tab: 'garage', trait: 'fresh', color: '#00c070', unlock: tr('rank'), quip: 'Scent: "Forest After A Fight".' },
  { id: 'car_alarm', name: 'Car Alarm', tab: 'garage', trait: 'noisy', color: '#ff3860', unlock: tr('overclocked'), quip: 'Has never once stopped a theft.' },

  // ── Kitchen ──
  { id: 'hot_sauce', name: 'Hot Sauce', tab: 'kitchen', trait: 'spicy', color: '#ff2a2a', unlock: START, quip: 'Label just says "NO." in red.' },
  { id: 'cheese', name: 'Mouldy Cheddar', tab: 'kitchen', trait: 'cheesy', color: '#ffd23f', unlock: START, quip: 'The blue bits are flavour. Allegedly.' },
  { id: 'beans', name: 'Baked Beans', tab: 'kitchen', trait: 'gassy', color: '#c8602a', unlock: START, quip: 'Comes with its own sound effects.' },
  { id: 'honey', name: 'Honey', tab: 'kitchen', trait: 'sweet', color: '#ffb300', unlock: START, quip: 'Bees did all the work. Bees are not paid.' },
  { id: 'coffee', name: 'Coffee', tab: 'kitchen', trait: 'jittery', color: '#6f4e37', unlock: START, quip: 'Seventh cup. Feeling fine. FEELING FINE.' },
  { id: 'pizza', name: 'Cold Pizza', tab: 'kitchen', trait: 'munchy', color: '#e94f37', unlock: START, quip: 'Found under the sofa. Breakfast of champions.' },
  { id: 'tea', name: "Builder's Tea", tab: 'kitchen', trait: 'polite', color: '#b5835a', unlock: tr('couchlocked'), quip: 'Milk, two sugars, spoon left standing up.' },
  { id: 'garlic', name: 'Garlic', tab: 'kitchen', trait: 'pungent', color: '#f5f1d0', unlock: tr('explosive'), quip: 'Recommended by vampire hunters and nobody else.' },
  { id: 'ice', name: 'Ice Cubes', tab: 'kitchen', trait: 'chilly', color: '#9be7ff', unlock: START, quip: 'Freezer-burnt, slightly fishy.' },
  { id: 'lemon', name: 'Lemon', tab: 'kitchen', trait: 'sour', color: '#f4ff52', unlock: n(5), quip: 'Life gave us these. We are not making lemonade.' },
  { id: 'custard', name: 'Custard', tab: 'kitchen', trait: 'wobbly', color: '#ffe58a', unlock: tr('deepfried'), quip: 'Lumpy. As nature intended.' },
  { id: 'black_spread', name: 'Black Spread', tab: 'kitchen', trait: 'divisive', color: '#3b1f0e', unlock: n(12), quip: 'A yeasty tar of national pride.' },

  // ── Dodgy ──
  { id: 'cocaine', name: 'Cocaine', tab: 'dodgy', trait: 'speedy', color: '#f2f2f2', unlock: START, quip: 'Cartoon powder. Makes buds talk about their start-up.' },
  { id: 'mushrooms', name: 'Magic Mushrooms', tab: 'dodgy', trait: 'trippy', color: '#c04bff', unlock: tr('volcanic'), quip: 'They winked at us. We winked back.' },
  { id: 'vodka', name: 'Vodka', tab: 'dodgy', trait: 'boozy', color: '#d7f3ff', unlock: START, quip: 'Bottom shelf. Bottom of the bottom shelf.' },
  { id: 'energy_drink', name: 'Energy Drink', tab: 'dodgy', trait: 'hyper', color: '#39ff14', unlock: START, quip: 'Brand: RHYNO RAGE. Flavour: Blue.' },
  { id: 'balloon', name: 'Giggle Balloon', tab: 'dodgy', trait: 'floaty', color: '#ffd1f0', unlock: tr('hypersonic'), quip: 'Found tied to a bin outside a festival.' },
  { id: 'gold_bar', name: 'Nicked Gold Bar', tab: 'dodgy', trait: 'golden', color: '#ffcc33', unlock: tr('sofagoblin'), quip: 'Fell off the back of a security van.' },
  { id: 'scratchcard', name: 'Scratchcard', tab: 'dodgy', trait: 'lucky', color: '#2ecc71', unlock: n(15), quip: 'Two out of three cherries. So close.' },
  { id: 'aftershave', name: 'Knock-off Aftershave', tab: 'dodgy', trait: 'smooth', color: '#ff6ec7', unlock: tr('squiffy'), quip: 'Smells like "Eau de Lad, Pour Homme, Pour Taxi".' },
  { id: 'fireworks', name: 'Fireworks', tab: 'dodgy', trait: 'sparkly', color: '#fff275', unlock: n(10), quip: 'Light blue touch paper and retire. Far.' },
  { id: 'pub_carpet', name: 'Pub Carpet', tab: 'dodgy', trait: 'grubby', color: '#5a4632', unlock: tr('lairy'), quip: 'Pattern designed to hide sins.' },
  { id: 'tattoo_ink', name: 'Tattoo Ink', tab: 'dodgy', trait: 'inky', color: '#2a2a8e', unlock: tr('gummy'), quip: 'Previously used to spell "REGRET" wrong.' },
  { id: 'tequila', name: 'Petrol Station Tequila', tab: 'dodgy', trait: 'tequila', color: '#f0b43c', unlock: { kind: 'egg' }, quip: 'Bought at 2am next to the screenwash. Free worm included.' },
  { id: 'bong_water', name: 'Bong Water', tab: 'dodgy', trait: null, color: '#7a8b4a', unlock: START, quip: 'Washes off the last trait. Do not drink. Obviously.' },

  // ── Weird ──
  { id: 'ghost', name: 'Ghost', tab: 'weird', trait: 'spooky', color: '#e8f0ff', unlock: n(6), quip: 'Caught in a jam jar. Very cross about it.' },
  { id: 'uranium', name: 'Uranium', tab: 'weird', trait: 'radioactive', color: '#b6ff00', unlock: tr('volcanic'), quip: 'Handle with oven gloves and a positive attitude.' },
  { id: 'moon_rock', name: 'Moon Rock', tab: 'weird', trait: 'lunar', color: '#c8c8d8', unlock: tr('zingy'), quip: 'Bought on a market stall. Definitely real.' },
  { id: 'alien_goo', name: 'Alien Goo', tab: 'weird', trait: 'alien', color: '#00ff9c', unlock: tr('mutagenic'), quip: 'It is looking at us. It has no eyes.' },
  { id: 'black_hole', name: 'Black Hole', tab: 'weird', trait: 'void', color: '#111122', unlock: tr('meltdown'), quip: 'Kept in a crisp packet. Somehow.' },
  { id: 'crystal_skull', name: 'Crystal Skull', tab: 'weird', trait: 'cursed', color: '#a37bff', unlock: tr('ghoststory'), quip: 'Grins at you. Keeps grinning.' },
  { id: 'unicorn_hair', name: 'Unicorn Hair', tab: 'weird', trait: 'magical', color: '#ff9bf5', unlock: tr('jackpot'), quip: 'The unicorn said it was fine. Then it cried.' },
  { id: 'lightning_jar', name: 'Lightning in a Jar', tab: 'weird', trait: 'stormy', color: '#a0b4ff', unlock: n(20), quip: 'Struck twice. Bottled once.' },
  { id: 'dragon_scale', name: 'Dragon Scale', tab: 'weird', trait: 'scaly', color: '#2f9e6b', unlock: tr('mouthmelting'), quip: 'Shed during a very stressful week.' },
  { id: 'third_eye', name: 'Third Eye', tab: 'weird', trait: 'psychic', color: '#ff6b9d', unlock: tr('psychedelic'), quip: 'It blinks independently. Rude.' },
  { id: 'time_crystal', name: 'Time Crystal', tab: 'weird', trait: 'timeless', color: '#7fe0d6', unlock: tr('cosmic'), quip: 'Ticks backwards on Tuesdays.' },
  { id: 'wizard_beard', name: "Wizard's Beard", tab: 'weird', trait: 'hairy', color: '#a87b52', unlock: tr('dreamy'), quip: 'Contains a small bird and some crumbs.' },
];

export const INGREDIENT_BY_ID: Record<string, Ingredient> = Object.fromEntries(INGREDIENTS.map((i) => [i.id, i]));

export function ingredient(id: string): Ingredient {
  const ing = INGREDIENT_BY_ID[id];
  if (!ing) throw new Error(`Unknown ingredient: ${id}`);
  return ing;
}
