# Strain Lab

A daft cartoon bud-mixing and collecting game. No money, no customers, no timers: just chuck things at a plant and see what grows.

Pure cartoon fantasy. Nothing in it is real growing, mixing or dosing information.

## Play

```
npm install
npm run dev        # http://localhost:5173
```

- `npm test` – reachability, determinism, save/load and rarity tests
- `npm run sim` – simulate 100,000 random mixes and print the rarity spread
- `npm run build` – static site in `dist/` (no backend; host anywhere)

## How it works

1. Pick a starting bud (or any strain you've found).
2. Add up to 4 ingredients. Each adds a trait; bong water washes off the last one.
3. Trait pairs fuse into stronger ones, and fusions chain (Flammable + Gassy = Explosive, + Scorching = Volcanic, + Radioactive = Meltdown, + Void = Supernova).
4. Grow it. A bud holds 6 traits; when full, the weakest drops off.
5. Same bud + same ingredients in the same order always gives the same strain. Any grow has a 4% chance of being a shiny Mutant.

Rarity comes from trait tiers (`src/data/rarity.ts`). Godlike needs deliberate multi-step building.

## Adding content

All game data lives in `src/data/`:

| File | What |
| --- | --- |
| `ingredients.ts` | Ingredients, their tab, trait and unlock rule |
| `traits.ts` | Traits: tier, colour, picture feature, jokes |
| `reactions.ts` | `[a, b, result]` fusions |
| `secrets.ts` | Hidden named strains and their ingredient combos |
| `buds.ts` | Starter buds |

**Add an ingredient:**
1. If it needs a new trait, add it to `traits.ts` as tier 1 (pick a `feature` the bud renderer knows, such as `flames` or `eyes`).
2. Add the ingredient to `ingredients.ts` with a tab, trait and unlock rule (`START`, `n(10)` strains, or `tr('trait_id')`).
3. Draw a 64×64 icon in `src/art/icons.ts` (optional; a jar is used if missing).
4. Run `npm test`. The tests check every trait and reaction is reachable and every ingredient can be unlocked.

**Add a reaction:** add the result trait (higher tier than both inputs) to `traits.ts`, then `[a, b, result]` to `reactions.ts`. Re-run `npm run sim` if you add lots, and retune `rarity.ts` if the spread drifts.
