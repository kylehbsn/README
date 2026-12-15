// The mixing rules. Pure functions only, so results are deterministic and testable.
import { REACTIONS } from '../data/reactions';
import { trait } from '../data/traits';
import { ingredient, WASH_ID } from '../data/ingredients';

export const MAX_TRAITS = 6;
export const MAX_INGREDIENTS = 4;

export type MixEvent =
  | { type: 'add'; trait: string }
  | { type: 'dupe'; trait: string }
  | { type: 'fuse'; a: string; b: string; result: string }
  | { type: 'drop'; trait: string }
  | { type: 'wash'; trait: string | null };

const pairKey = (a: string, b: string) => (a < b ? `${a}|${b}` : `${b}|${a}`);

const REACTION_MAP = new Map<string, string>();
for (const [a, b, r] of REACTIONS) REACTION_MAP.set(pairKey(a, b), r);

export function reactionFor(a: string, b: string): string | undefined {
  return REACTION_MAP.get(pairKey(a, b));
}

/** Stable id for a reaction, used for the discovered-reactions list. */
export function reactionId(a: string, b: string, result: string): string {
  return `${pairKey(a, b)}>${result}`;
}

/**
 * Fuse any reacting pairs. The newest trait reacts first, with the newest partner it can.
 * The fused result becomes the newest trait and may react again (chains).
 */
function resolve(traits: string[], events: MixEvent[]): void {
  for (;;) {
    let fused = false;
    outer: for (let i = traits.length - 1; i > 0; i--) {
      for (let j = i - 1; j >= 0; j--) {
        const r = reactionFor(traits[i], traits[j]);
        if (r) {
          const a = traits[j];
          const b = traits[i];
          traits.splice(i, 1);
          traits.splice(j, 1);
          events.push({ type: 'fuse', a, b, result: r });
          if (!traits.includes(r)) traits.push(r);
          fused = true;
          break outer;
        }
      }
    }
    if (!fused) break;
  }
  // Over capacity: the weakest (lowest tier, then oldest) drops off.
  while (traits.length > MAX_TRAITS) {
    let weakest = 0;
    for (let k = 1; k < traits.length; k++) {
      if (trait(traits[k]).tier < trait(traits[weakest]).tier) weakest = k;
    }
    events.push({ type: 'drop', trait: traits[weakest] });
    traits.splice(weakest, 1);
  }
}

/** Apply one ingredient to a trait list. Returns a new list plus what happened. */
export function applyIngredient(traits: readonly string[], ingredientId: string): { traits: string[]; events: MixEvent[] } {
  const next = [...traits];
  const events: MixEvent[] = [];
  const ing = ingredient(ingredientId);
  if (ingredientId === WASH_ID || ing.trait === null) {
    const removed = next.pop() ?? null;
    events.push({ type: 'wash', trait: removed });
    return { traits: next, events };
  }
  if (next.includes(ing.trait)) {
    events.push({ type: 'dupe', trait: ing.trait });
    return { traits: next, events };
  }
  next.push(ing.trait);
  events.push({ type: 'add', trait: ing.trait });
  resolve(next, events);
  return { traits: next, events };
}

/** Apply a whole list of ingredients in order. */
export function applyAll(traits: readonly string[], ingredientIds: readonly string[]): { traits: string[]; events: MixEvent[] } {
  let cur = [...traits];
  const events: MixEvent[] = [];
  for (const id of ingredientIds) {
    const res = applyIngredient(cur, id);
    cur = res.traits;
    events.push(...res.events);
  }
  return { traits: cur, events };
}

/** Identity of a strain: its root bud plus its set of traits. Order doesn't matter. */
export function strainKey(root: string, traits: readonly string[]): string {
  return `${root}|${[...traits].sort().join(',')}`;
}
