// Rarity tuning: simulate 100,000 random mixes and print how often each rarity turns up.
// Run with `npm run sim`. Tweak TIER_WEIGHT / RARITIES in src/data/rarity.ts until it looks right.
import { INGREDIENTS } from '../src/data/ingredients';
import { STARTER_BUDS } from '../src/data/buds';
import { RARITIES } from '../src/data/rarity';
import { applyAll } from '../src/engine/mix';
import { score, rarityForScore } from '../src/engine/strain';
import { makeRng } from '../src/engine/hash';

const MIXES = 100_000;
const PLAYERS = 200;
const ids = INGREDIENTS.map((i) => i.id);
const rng = makeRng(20261215);
const counts: Record<string, number> = Object.fromEntries(RARITIES.map((r) => [r.id, 0]));
const scores: number[] = [];

for (let p = 0; p < PLAYERS; p++) {
  // Each random player sometimes builds on something they already found, like a real player would.
  const found: string[][] = [];
  for (let m = 0; m < MIXES / PLAYERS; m++) {
    const base = found.length && rng() < 0.6 ? rng.pick(found) : rng.pick(STARTER_BUDS).traits;
    const steps = Array.from({ length: 1 + rng.int(4) }, () => rng.pick(ids));
    const { traits } = applyAll(base, steps);
    found.push(traits);
    const s = score(traits);
    scores.push(s);
    counts[rarityForScore(s)]++;
  }
}

console.log(`\n${MIXES.toLocaleString()} random mixes (${PLAYERS} random players, 60% built on earlier finds)\n`);
for (const r of RARITIES) {
  const pct = (counts[r.id] / MIXES) * 100;
  console.log(`${r.name.padEnd(10)} ≥${String(r.min).padStart(3)}  ${pct.toFixed(3).padStart(7)}%  ${'█'.repeat(Math.ceil(pct / 1.5))}`);
}
scores.sort((a, b) => a - b);
const q = (x: number) => scores[Math.floor(x * (scores.length - 1))];
console.log(`\nscore percentiles: 50%=${q(0.5)} 75%=${q(0.75)} 90%=${q(0.9)} 99%=${q(0.99)} 99.9%=${q(0.999)} max=${q(1)}`);

// Strictly decreasing check.
const vals = RARITIES.map((r) => counts[r.id]);
const ok = vals.every((v, i) => i === 0 || v < vals[i - 1]);
console.log(ok ? '\n✓ each tier is rarer than the one below' : '\n✗ tiers are not steadily rarer, retune');
