import { describe, expect, it } from 'vitest';
import { applyAll, applyIngredient, MAX_TRAITS, strainKey } from '../src/engine/mix';
import { buildStrain, matchSecret } from '../src/engine/strain';
import { makeRng } from '../src/engine/hash';
import { INGREDIENTS } from '../src/data/ingredients';
import { STARTER_BUDS } from '../src/data/buds';
import { SECRETS } from '../src/data/secrets';
import { renderBud } from '../src/art/bud';

const IDS = INGREDIENTS.map((i) => i.id);

function randomMix(seed: number) {
  const rng = makeRng(seed);
  const root = rng.pick(STARTER_BUDS);
  const steps = Array.from({ length: 1 + rng.int(4) }, () => rng.pick(IDS));
  return { root, steps };
}

describe('determinism', () => {
  it('same bud + same ingredients in the same order = same strain, name, description and picture', () => {
    for (let i = 0; i < 2000; i++) {
      const { root, steps } = randomMix(i);
      const a = applyAll(root.traits, steps);
      const b = applyAll([...root.traits], [...steps]);
      expect(a.traits).toEqual(b.traits);
      const sa = buildStrain(root.id, a.traits, steps, false);
      const sb = buildStrain(root.id, b.traits, steps, false);
      expect(sa).toEqual(sb);
      if (i % 50 === 0) {
        expect(renderBud({ root: root.id, traits: a.traits, mutant: false }, { idPrefix: 'x' }))
          .toBe(renderBud({ root: root.id, traits: b.traits, mutant: false }, { idPrefix: 'x' }));
      }
    }
  });

  it('building on a found strain is deterministic too', () => {
    const first = applyAll([], ['gasoline', 'beans', 'gasoline', 'hot_sauce']);
    const again = applyAll([], ['gasoline', 'beans', 'gasoline', 'hot_sauce']);
    expect(first.traits).toEqual(['volcanic']);
    expect(applyAll(first.traits, ['ice']).traits).toEqual(applyAll(again.traits, ['ice']).traits);
  });

  it('mutant only changes the name prefix and id', () => {
    const t = applyAll([], ['cheese', 'pizza']).traits;
    const n = buildStrain('plain', t, ['cheese', 'pizza'], false);
    const m = buildStrain('plain', t, ['cheese', 'pizza'], true);
    expect(m.name).toBe(`Mutant ${n.name}`);
    expect(m.id).toBe(`${n.id}*`);
    expect(m.traits).toEqual(n.traits);
  });
});

describe('mixing rules', () => {
  it('runs the example chain Flammable+Gassy → Explosive, + Scorching → Volcanic, + Radioactive → Meltdown, + Void → Supernova', () => {
    let t = applyAll([], ['gasoline', 'beans']).traits;
    expect(t).toEqual(['explosive']);
    t = applyAll(t, ['gasoline', 'hot_sauce']).traits;
    expect(t).toEqual(['volcanic']);
    t = applyAll(t, ['uranium']).traits;
    expect(t).toEqual(['meltdown']);
    t = applyAll(t, ['black_hole']).traits;
    expect(t).toEqual(['supernova']);
  });

  it('bong water washes off the last trait', () => {
    const t = applyAll([], ['cheese', 'honey']).traits;
    expect(applyIngredient(t, 'bong_water').traits).toEqual(['cheesy']);
    expect(applyIngredient([], 'bong_water').traits).toEqual([]);
  });

  it('adding a trait you already have does nothing', () => {
    const r = applyIngredient(['cheesy'], 'cheese');
    expect(r.traits).toEqual(['cheesy']);
    expect(r.events[0].type).toBe('dupe');
  });

  it('holds at most 6 traits and drops the weakest when full', () => {
    let t: string[] = ['volcanic'];
    for (const id of ['cheese', 'honey', 'coffee', 'vodka', 'battery', 'paint', 'ghost']) t = applyIngredient(t, id).traits;
    expect(t.length).toBe(MAX_TRAITS);
    expect(t).toContain('volcanic');
    expect(t).not.toContain('cheesy'); // oldest of the weakest went first
  });

  it('strain key ignores trait order', () => {
    expect(strainKey('plain', ['a', 'b'])).toBe(strainKey('plain', ['b', 'a']));
  });

  it('every secret is recognised from its ingredients in any order', () => {
    for (const s of SECRETS) {
      expect(matchSecret([...s.ingredients].reverse())?.id).toBe(s.id);
      expect(matchSecret([...s.ingredients, 'bong_water'])?.id).toBe(s.id);
      const strain = buildStrain('plain', applyAll([], s.ingredients).traits, s.ingredients, false);
      expect(strain.name).toBe(s.name);
    }
  });

  it('two different strains get different pictures', () => {
    const a = renderBud({ root: 'plain', traits: ['flammable'], mutant: false }, { idPrefix: 'x' });
    const b = renderBud({ root: 'plain', traits: ['chilly'], mutant: false }, { idPrefix: 'x' });
    expect(a).not.toBe(b);
  });
});
