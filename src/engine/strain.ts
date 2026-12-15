// Turns a trait list into a finished strain: name, rarity, description, effects.
import { trait, type Trait } from '../data/traits';
import { RARITIES, RARITY_BY_ID, TIER_WEIGHT, rarityIndex, type RarityId } from '../data/rarity';
import { SECRETS, type Secret } from '../data/secrets';
import { STARTER_BY_ID } from '../data/buds';
import { WASH_ID } from '../data/ingredients';
import { makeRng } from './hash';
import { strainKey } from './mix';

export interface StrainInfo {
  /** Catalogue id. Secrets use "secret:<id>", others use the strain key. Mutants add "*". */
  id: string;
  key: string;
  root: string;
  traits: string[];
  name: string;
  rarity: RarityId;
  score: number;
  mutant: boolean;
  secret?: string;
  description: string;
  effects: string[];
}

export function score(traits: readonly string[]): number {
  return traits.reduce((s, id) => s + TIER_WEIGHT[trait(id).tier], 0);
}

export function rarityForScore(s: number): RarityId {
  let r: RarityId = 'common';
  for (const tier of RARITIES) if (s >= tier.min) r = tier.id;
  return r;
}

/** Traits sorted strongest first (tier desc), ties by id, for naming and display. */
export function byStrength(traits: readonly string[]): Trait[] {
  return traits.map(trait).sort((a, b) => b.tier - a.tier || a.id.localeCompare(b.id));
}

const SUFFIXES = ['Kush', 'Haze', 'OG', 'Skunk', 'Dream', 'Diesel', 'Cookies', 'Punch', 'Cake', 'Sherbet', 'Express', 'Special', 'Deluxe', 'Supreme', 'Reserve', 'No. 5', 'Mk II', 'Bud', 'Nugs', 'Fizz', 'Crumble', 'Surprise', 'Delight', 'Wonder', 'Twist'];
const PREFIXES = ["Auntie Pat's", "Big Dave's", 'Old', 'Northern', 'Granny', 'Dodgy', "Uncle Clive's", 'Lady', 'Sir', 'Captain', 'Lord', 'Little', 'Mega', "Brenda's", 'Lesser-Spotted', 'Wild', 'Royal', 'Cheeky', 'Saint', 'Doctor'];

export function strainName(root: string, traits: readonly string[]): string {
  const sorted = byStrength(traits);
  const rng = makeRng(`name:${strainKey(root, traits)}`);
  if (sorted.length === 0) return STARTER_BY_ID[root]?.name ?? 'Mystery Bud';
  const top = rng.pick(sorted[0].words);
  const second = sorted.length > 1 ? rng.pick(sorted[1].words) : null;
  const suffix = rng.pick(SUFFIXES);
  const prefix = rng.pick(PREFIXES);
  const pattern = rng.int(5);
  if (pattern === 0 || !second) return rng() < 0.5 ? `${top} ${suffix}` : `${prefix} ${top}`;
  if (pattern === 1) return `${top} ${second} ${suffix}`;
  if (pattern === 2) return `${prefix} ${top} ${suffix}`;
  if (pattern === 3) return `${top}-${second}`;
  return `${second} ${top} ${suffix}`;
}

const INTROS = [
  'Grown in a shed that its owner insists is "a studio".',
  'First bred by accident during a power cut in Doncaster.',
  'Developed in a lab, by which we mean a garage with a lamp.',
  'Discovered behind a radiator in a student flat.',
  'Raised on a strict diet of compost and daytime telly.',
  'Smuggled out of a village fete inside a marrow.',
  'Bred by a retired geography teacher with a grudge.',
  'Award-winner at a garden show nobody else entered.',
  'Grown on an allotment between the leeks and the drama.',
  'Came free with a magazine. The magazine has been recalled.',
];
const CLOSERS = [
  'Keep out of reach of pigeons.',
  'Best enjoyed in a cartoon, which is where it lives.',
  'Not for real gardens. Gardens would complain.',
  'Pairs well with a biscuit and a long sit down.',
  'Five stars from people who should not be reviewing things.',
  'Warning: may contain traces of nonsense.',
  'Your nan would not approve. Your nan would want a look.',
  'Do not operate heavy machinery. Or light machinery. Or a toaster.',
];

export function strainDescription(root: string, traits: readonly string[]): string {
  const rng = makeRng(`desc:${strainKey(root, traits)}`);
  const lines = byStrength(traits).slice(0, 3).map((t) => t.blurb);
  if (lines.length === 0) lines.push(STARTER_BY_ID[root]?.blurb ?? 'Distinctly bud-shaped.');
  return [rng.pick(INTROS), ...lines, rng.pick(CLOSERS)].join(' ');
}

export function strainEffects(traits: readonly string[]): string[] {
  return byStrength(traits).slice(0, 4).map((t) => t.effect);
}

/** A secret matches when this mix's added ingredients (ignoring bong water) are exactly its set. */
export function matchSecret(addedIngredients: readonly string[]): Secret | undefined {
  const set = new Set(addedIngredients.filter((i) => i !== WASH_ID));
  if (set.size === 0) return undefined;
  return SECRETS.find((s) => s.ingredients.length === set.size && s.ingredients.every((i) => set.has(i)));
}

/**
 * Build the strain produced by growing `traits` (rooted in `root`) from this mix's `added` ingredients.
 * Everything except `mutant` is a pure function of (root, traits, added).
 */
export function buildStrain(root: string, traits: readonly string[], added: readonly string[], mutant: boolean): StrainInfo {
  const key = strainKey(root, traits);
  const s = score(traits);
  let rarity = rarityForScore(s);
  const secret = matchSecret(added);
  let name = strainName(root, traits);
  let description = strainDescription(root, traits);
  if (secret) {
    if (rarityIndex(secret.rarity) > rarityIndex(rarity)) rarity = secret.rarity;
    name = secret.name;
    description = secret.description;
  }
  if (mutant) name = `Mutant ${name}`;
  const baseId = secret ? `secret:${secret.id}` : key;
  return {
    id: mutant ? `${baseId}*` : baseId,
    key,
    root,
    traits: [...traits],
    name,
    rarity,
    score: s,
    mutant,
    secret: secret?.id,
    description,
    effects: strainEffects(traits),
  };
}

export { RARITY_BY_ID };
