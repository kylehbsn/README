import { describe, expect, it } from 'vitest';
import { planTrait, countStrains } from '../src/engine/explore';
import { INGREDIENTS } from '../src/data/ingredients';
import { TRAITS } from '../src/data/traits';
import { REACTIONS } from '../src/data/reactions';
import { applyAll } from '../src/engine/mix';
import { STARTER_BY_ID, STARTER_BUDS } from '../src/data/buds';
import { newSave, isUnlocked } from '../src/engine/save';

const ALL = INGREDIENTS.map((i) => i.id);

describe('reaction reachability (checked with the real mixing engine)', () => {
  const memo = new Map();

  it('every trait, including every fused trait, can actually be produced', () => {
    const missing = TRAITS.filter((t) => !planTrait(t.id, ALL, memo)).map((t) => t.id);
    expect(missing).toEqual([]);
  });

  it('every reaction can actually fire', () => {
    const fired = new Set<string>();
    for (const t of TRAITS) {
      const p = planTrait(t.id, ALL, memo)!;
      for (const root of p.root ? [p.root] : STARTER_BUDS.map((b) => b.id)) {
        for (const e of applyAll(STARTER_BY_ID[root].traits, p.steps).events) {
          if (e.type === 'fuse') fired.add([e.a, e.b].sort().join('|'));
        }
      }
    }
    // Reactions not hit by a trait's own plan: build both inputs, then check they fuse.
    const missing = REACTIONS.filter(([a, b]) => !fired.has([a, b].sort().join('|'))).filter(([a, b, r]) => {
      const pa = planTrait(a, ALL, memo)!, pb = planTrait(b, ALL, memo)!;
      const root = pa.root ?? pb.root ?? 'plain';
      return ![[...pa.steps, ...pb.steps], [...pb.steps, ...pa.steps]].some((steps) =>
        applyAll(STARTER_BY_ID[root].traits, steps).events.some((e) => e.type === 'fuse' && e.result === r && [e.a, e.b].sort().join() === [a, b].sort().join()),
      );
    });
    expect(missing).toEqual([]);
  });

  it('Supernova and every tier 5 trait need more than 4 ingredients (multi-step building)', () => {
    for (const t of TRAITS.filter((x) => x.tier === 5)) {
      expect(planTrait(t.id, ALL, memo)!.steps.length, t.id).toBeGreaterThan(4);
    }
  });
});

describe('unlock progression', () => {
  it('every ingredient (bar Easter eggs) can be unlocked by normal play, starting from the starter set', () => {
    const save = newSave();
    for (let round = 0; round < 30; round++) {
      const avail = ALL.filter((id) => isUnlocked(save, id));
      const memo = new Map();
      for (const t of TRAITS) {
        if (!save.discoveredTraits.includes(t.id) && planTrait(t.id, avail, memo)) save.discoveredTraits.push(t.id);
      }
      const strains = countStrains(avail, 2);
      save.strains = Array.from({ length: Math.min(strains, 100) }, () => ({}) as never);
    }
    const eggs = INGREDIENTS.filter((i) => i.unlock.kind === 'egg').map((i) => i.id);
    expect(ALL.filter((id) => !isUnlocked(save, id) && !eggs.includes(id))).toEqual([]);
  });
});
