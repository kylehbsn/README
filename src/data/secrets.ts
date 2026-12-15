// Hidden named strains. Grow a mix whose added ingredients are exactly this set
// (any order, any starting bud) to discover one.
// To add one: append an entry. Use 1-4 ingredient ids that exist in ingredients.ts,
// and make sure no other secret uses the same set (tests check both).
import type { RarityId } from './rarity';

export interface Secret {
  id: string;
  name: string;
  ingredients: string[];
  clue: string;
  description: string;
  /** The secret is at least this rare. */
  rarity: RarityId;
}

export const SECRETS: Secret[] = [
  { id: 'forecourt', name: 'The Forecourt Special', ingredients: ['gasoline', 'coffee', 'pizza'], clue: 'Open all night. Smells of fuel. Sells sad warm slices.', description: 'Grown under the strip lights of a 24-hour petrol station by a lad called Kyle who is "only here till Christmas".', rarity: 'rare' },
  { id: 'nans_revenge', name: "Nan's Revenge", ingredients: ['tea', 'custard', 'ghost'], clue: 'She said she would haunt you. She brought pudding.', description: 'Rattles the good china and tuts at your posture from beyond the grave.', rarity: 'epic' },
  { id: 'greasy_spoon', name: 'The Greasy Spoon', ingredients: ['beans', 'coffee', 'engine_oil'], clue: 'A café where the fry-up and the van share a menu.', description: 'Laminated menu, one star, would absolutely go again.', rarity: 'rare' },
  { id: 'moon_hoax', name: 'Moon Landing Hoax', ingredients: ['moon_rock', 'paint'], clue: 'It never happened. But it was beautifully decorated.', description: 'Filmed in a studio in Slough. Flag waves suspiciously.', rarity: 'rare' },
  { id: 'glowing_ploughman', name: "The Glowing Ploughman's", ingredients: ['uranium', 'cheese'], clue: 'A pub lunch that lights up the snug.', description: 'Served with pickle, a lump of bread and a Geiger counter.', rarity: 'epic' },
  { id: 'hair_of_dog', name: 'Hair of the Dog', ingredients: ['vodka', 'coffee', 'wizard_beard'], clue: 'The cure is, apparently, more of the cause. And a beard.', description: 'Clinically proven to make Sunday mornings slightly less like Sunday mornings.', rarity: 'epic' },
  { id: 'best_man', name: "The Best Man's Speech", ingredients: ['vodka', 'aftershave', 'car_alarm'], clue: 'Too much to drink, too much cologne, far too loud.', description: 'Mentions the stag do. Nobody wanted it to mention the stag do.', rarity: 'epic' },
  { id: 'bonfire_night', name: 'Bonfire Night', ingredients: ['fireworks', 'exhaust', 'custard'], clue: 'Remember, remember... to bring a pudding to the smoke.', description: 'Oohs, aahs, and a dog under the table having a terrible time.', rarity: 'rare' },
  { id: 'christmas_past', name: 'Ghost of Christmas Past', ingredients: ['ghost', 'time_crystal', 'honey'], clue: 'A sweet spirit that visits from long ago.', description: 'Shows you every Christmas jumper you ever wore. All of them.', rarity: 'legendary' },
  { id: 'lottery_divorce', name: "The Lottery Winner's Divorce", ingredients: ['gold_bar', 'scratchcard', 'vodka'], clue: 'Struck it rich, drank it fast, lost half.', description: 'Bought a hot tub, a jet ski and a solicitor, in that order.', rarity: 'epic' },
  { id: 'seagull', name: 'Chip-Nicking Seagull', ingredients: ['pizza', 'balloon', 'pub_carpet'], clue: 'Swoops from the sky, grabs your lunch, lands somewhere sticky.', description: 'Looked you in the eye while it did it. No remorse.', rarity: 'epic' },
  { id: 'dragons_breath', name: "Dragon's Breath", ingredients: ['dragon_scale', 'hot_sauce', 'gasoline'], clue: 'Scaly, fiery and should not be lit indoors.', description: 'Brushed its teeth with a flamethrower. Mint flavour.', rarity: 'legendary' },
  { id: 'abduction', name: 'Alien Abduction', ingredients: ['alien_goo', 'moon_rock', 'cheese'], clue: 'They came from the stars. They only wanted the cheddar.', description: 'Probed thoroughly. Returned with a fridge magnet.', rarity: 'legendary' },
  { id: 'spaghettified', name: 'Spaghettified', ingredients: ['black_hole', 'time_crystal'], clue: 'Too close to the edge of everything, for far too long.', description: 'Stretched into a very long noodle across a very long time.', rarity: 'mythic' },
  { id: 'midlife_crisis', name: 'Midlife Crisis', ingredients: ['energy_drink', 'aftershave', 'tattoo_ink'], clue: 'Forty-seven, new ink, new scent, and far too awake.', description: 'Just bought an electric guitar and a leather jacket. Keeps saying "vibes".', rarity: 'epic' },
  { id: 'haunted_gastropub', name: 'The Haunted Gastropub', ingredients: ['ghost', 'pub_carpet', 'vodka'], clue: 'Spirits at the bar. One of them is see-through.', description: 'Triple-cooked chips, served on a slate, by a Victorian landlord.', rarity: 'epic' },
  { id: 'lab_accident', name: 'Lab Accident', ingredients: ['uranium', 'alien_goo', 'antifreeze'], clue: 'Three things that glow, one unfortunate intern.', description: 'The intern is fine. The intern has gills now, but fine.', rarity: 'legendary' },
  { id: 'wizards_day_off', name: "Wizard's Day Off", ingredients: ['unicorn_hair', 'wizard_beard', 'tea'], clue: 'No spells today. Just a brew and a stroke of a magic mane.', description: 'Out of office: "Gone for a sausage roll. Back whenever."', rarity: 'legendary' },
  { id: 'pub_quiz', name: 'Pub Quiz Legend', ingredients: ['third_eye', 'coffee', 'pub_carpet'], clue: 'Sees all answers, stays awake, never leaves the pub.', description: 'Knows the capital of everywhere. Still loses on the picture round.', rarity: 'legendary' },
  { id: 'big_freeze', name: 'The Big Freeze', ingredients: ['ice', 'antifreeze', 'black_hole'], clue: 'Cold, colder, and coldest possible.', description: 'The pipes burst in 1963 and it has been waiting ever since.', rarity: 'mythic' },
];

export const SECRET_BY_ID: Record<string, Secret> = Object.fromEntries(SECRETS.map((s) => [s.id, s]));
