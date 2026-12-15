import { describe, expect, it } from 'vitest';
import { INGREDIENTS, TABS, WASH_ID } from '../src/data/ingredients';
import { TRAITS, TRAIT_BY_ID } from '../src/data/traits';
import { REACTIONS } from '../src/data/reactions';
import { SECRETS } from '../src/data/secrets';
import { STARTER_BUDS } from '../src/data/buds';

describe('game data', () => {
  it('has at least 40 ingredients across all four tabs, with unique ids', () => {
    const real = INGREDIENTS.filter((i) => i.id !== WASH_ID);
    expect(real.length).toBeGreaterThanOrEqual(40);
    expect(new Set(INGREDIENTS.map((i) => i.id)).size).toBe(INGREDIENTS.length);
    for (const tab of TABS) expect(INGREDIENTS.some((i) => i.tab === tab.id)).toBe(true);
  });

  it('includes the ingredients the brief asks for', () => {
    const ids = INGREDIENTS.map((i) => i.id);
    for (const id of ['gasoline', 'battery', 'engine_oil', 'paint', 'hot_sauce', 'cheese', 'beans', 'honey', 'coffee', 'pizza', 'cocaine', 'mushrooms', 'vodka', 'energy_drink', 'ghost', 'uranium', 'moon_rock', 'alien_goo', 'black_hole', 'bong_water']) {
      expect(ids).toContain(id);
    }
  });

  it('starts with about 14 unlocked ingredients including gasoline, cocaine and food', () => {
    const start = INGREDIENTS.filter((i) => i.unlock.kind === 'start').map((i) => i.id);
    expect(start.length).toBeGreaterThanOrEqual(12);
    expect(start.length).toBeLessThanOrEqual(16);
    expect(start).toEqual(expect.arrayContaining(['gasoline', 'cocaine', 'pizza', 'cheese', 'beans', 'bong_water']));
  });

  it('every ingredient trait is a real tier 1 trait, and each ingredient adds a different trait', () => {
    const traits = INGREDIENTS.filter((i) => i.trait).map((i) => i.trait!);
    for (const t of traits) expect(TRAIT_BY_ID[t]?.tier).toBe(1);
    expect(new Set(traits).size).toBe(traits.length);
  });

  it('has unique trait ids, and every fused trait has a recipe', () => {
    expect(new Set(TRAITS.map((t) => t.id)).size).toBe(TRAITS.length);
    const results = new Set(REACTIONS.map((r) => r[2]));
    for (const t of TRAITS.filter((x) => x.tier > 1)) expect(results.has(t.id), t.id).toBe(true);
  });

  it('has 60+ reactions over 5 tiers, each fusing into a higher tier', () => {
    expect(REACTIONS.length).toBeGreaterThanOrEqual(60);
    const tiers = new Set<number>();
    const pairs = new Set<string>();
    for (const [a, b, r] of REACTIONS) {
      const ta = TRAIT_BY_ID[a], tb = TRAIT_BY_ID[b], tr = TRAIT_BY_ID[r];
      expect(ta && tb && tr, `${a}+${b}=${r}`).toBeTruthy();
      expect(tr.tier).toBeGreaterThan(Math.max(ta.tier, tb.tier));
      tiers.add(tr.tier);
      const k = [a, b].sort().join('|');
      expect(pairs.has(k), `duplicate pair ${k}`).toBe(false);
      pairs.add(k);
    }
    expect([...tiers].sort()).toEqual([2, 3, 4, 5]);
  });

  it('includes the example reaction chain from the brief', () => {
    const has = (a: string, b: string, r: string) => REACTIONS.some((x) => x[2] === r && [x[0], x[1]].sort().join() === [a, b].sort().join());
    expect(has('flammable', 'gassy', 'explosive')).toBe(true);
    expect(has('flammable', 'spicy', 'scorching')).toBe(true);
    expect(has('explosive', 'scorching', 'volcanic')).toBe(true);
    expect(has('volcanic', 'radioactive', 'meltdown')).toBe(true);
    expect(has('meltdown', 'void', 'supernova')).toBe(true);
  });

  it('has 20 secrets with valid, distinct ingredient combos of up to 4', () => {
    expect(SECRETS.length).toBe(20);
    const combos = new Set<string>();
    for (const s of SECRETS) {
      expect(s.ingredients.length).toBeGreaterThan(0);
      expect(s.ingredients.length).toBeLessThanOrEqual(4);
      expect(new Set(s.ingredients).size).toBe(s.ingredients.length);
      for (const i of s.ingredients) expect(INGREDIENTS.some((x) => x.id === i), i).toBe(true);
      const k = [...s.ingredients].sort().join('|');
      expect(combos.has(k)).toBe(false);
      combos.add(k);
    }
  });

  it('starter buds only use real traits', () => {
    for (const b of STARTER_BUDS) for (const t of b.traits) expect(TRAIT_BY_ID[t]).toBeTruthy();
  });
});
