// Recipe planner used by tests (and handy for debugging): finds a real ingredient sequence that
// produces a trait, and checks it with the actual mixing engine.
import { applyAll, applyIngredient } from './mix';
import { REACTIONS } from '../data/reactions';
import { INGREDIENTS } from '../data/ingredients';
import { STARTER_BUDS } from '../data/buds';

export interface Plan {
  /** Starter bud id, or null if any root works. */
  root: string | null;
  steps: string[];
}

const BY_RESULT = new Map<string, [string, string][]>();
for (const [a, b, r] of REACTIONS) {
  if (!BY_RESULT.has(r)) BY_RESULT.set(r, []);
  BY_RESULT.get(r)!.push([a, b]);
}

function producesTrait(root: string, steps: string[], target: string): boolean {
  const start = STARTER_BUDS.find((b) => b.id === root)!.traits;
  if (start.includes(target)) return true;
  const { events } = applyAll(start, steps);
  return events.some((e) => (e.type === 'fuse' && e.result === target) || (e.type === 'add' && e.trait === target));
}

/**
 * Find a verified plan to produce `target` using only `available` ingredients.
 * Building on found strains makes recipes of any length possible, so plans can be long.
 */
export function planTrait(target: string, available: readonly string[], memo = new Map<string, Plan | null>(), depth = 0): Plan | null {
  if (memo.has(target)) return memo.get(target)!;
  if (depth > 12) return null;
  memo.set(target, null); // guard against cycles while searching
  let found: Plan | null = null;
  const starter = STARTER_BUDS.find((b) => b.traits.includes(target));
  const ing = INGREDIENTS.find((i) => i.trait === target && available.includes(i.id));
  if (ing) found = { root: null, steps: [ing.id] };
  else if (starter) found = { root: starter.id, steps: [] };
  else {
    for (const [a, b] of BY_RESULT.get(target) ?? []) {
      const pa = planTrait(a, available, memo, depth + 1);
      const pb = planTrait(b, available, memo, depth + 1);
      if (!pa || !pb) continue;
      if (pa.root && pb.root && pa.root !== pb.root) continue;
      const root = pa.root ?? pb.root;
      const roots = root ? [root] : STARTER_BUDS.map((s) => s.id);
      for (const r of roots) {
        for (const steps of [[...pa.steps, ...pb.steps], [...pb.steps, ...pa.steps]]) {
          if (producesTrait(r, steps, target)) {
            found = { root: root ?? null, steps };
            break;
          }
        }
        if (found) break;
      }
      if (found) break;
    }
  }
  memo.set(target, found);
  return found;
}

/** Every distinct strain (root + sorted traits) reachable with up to `depth` ingredients. */
export function countStrains(available: readonly string[], depth: number): number {
  const out = new Set<string>();
  let layer = STARTER_BUDS.map((b) => ({ root: b.id, traits: [...b.traits] }));
  for (let d = 0; d < depth; d++) {
    const next: typeof layer = [];
    for (const n of layer) {
      for (const id of available) {
        const { traits } = applyIngredient(n.traits, id);
        const k = `${n.root}|${[...traits].sort().join(',')}`;
        if (out.has(k)) continue;
        out.add(k);
        next.push({ root: n.root, traits });
      }
    }
    layer = next;
  }
  return out.size;
}
