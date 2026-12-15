import { describe, expect, it } from 'vitest';
import { INGREDIENTS } from '../src/data/ingredients';
import { STARTER_BUDS } from '../src/data/buds';
import { RARITIES } from '../src/data/rarity';
import { applyAll } from '../src/engine/mix';
import { score, rarityForScore } from '../src/engine/strain';
import { makeRng } from '../src/engine/hash';

describe('rarity tuning', () => {
  it('random mixes get steadily rarer by tier, and never reach Godlike by chance', () => {
    const ids = INGREDIENTS.map((i) => i.id);
    const rng = makeRng(7);
    const counts: Record<string, number> = Object.fromEntries(RARITIES.map((r) => [r.id, 0]));
    for (let p = 0; p < 40; p++) {
      const found: string[][] = [];
      for (let m = 0; m < 500; m++) {
        const base = found.length && rng() < 0.6 ? rng.pick(found) : rng.pick(STARTER_BUDS).traits;
        const { traits } = applyAll(base, Array.from({ length: 1 + rng.int(4) }, () => rng.pick(ids)));
        found.push(traits);
        counts[rarityForScore(score(traits))]++;
      }
    }
    const vals = RARITIES.slice(0, 5).map((r) => counts[r.id]);
    for (let i = 1; i < vals.length; i++) expect(vals[i]).toBeLessThan(vals[i - 1]);
    expect(counts.godlike).toBe(0);
  });

  it('Godlike is reachable by deliberate building', () => {
    // Supernova (tier 5), then build on it to add a tier 4 Galactic-free Meltdown chain etc.
    let t = applyAll([], ['gasoline', 'beans', 'gasoline', 'hot_sauce', 'uranium', 'black_hole']).traits;
    expect(t).toEqual(['supernova']);
    t = applyAll(t, ['gasoline', 'beans', 'gasoline', 'hot_sauce', 'uranium']).traits;
    expect(t).toEqual(['supernova', 'meltdown']);
    expect(rarityForScore(score(t))).toBe('godlike');
  });
});
