// Rarity tiers. A strain's score is the sum of TIER_WEIGHT over its traits.
// Thresholds were tuned with `npm run sim` (100,000 random mixes). Re-run it if you add lots of content.
import type { Tier } from './traits';

export type RarityId = 'common' | 'uncommon' | 'rare' | 'epic' | 'legendary' | 'mythic' | 'godlike';

export interface Rarity {
  id: RarityId;
  name: string;
  color: string;
  /** Minimum score to reach this rarity. */
  min: number;
}

export const TIER_WEIGHT: Record<Tier, number> = { 1: 1, 2: 4, 3: 12, 4: 30, 5: 80 };

export const RARITIES: Rarity[] = [
  { id: 'common', name: 'Common', color: '#b8c4b0', min: 0 },
  { id: 'uncommon', name: 'Uncommon', color: '#7dff6a', min: 6 },
  { id: 'rare', name: 'Rare', color: '#38c8ff', min: 9 },
  { id: 'epic', name: 'Epic', color: '#c45cff', min: 12 },
  { id: 'legendary', name: 'Legendary', color: '#ffb020', min: 16 },
  { id: 'mythic', name: 'Mythic', color: '#ff3d7f', min: 30 },
  { id: 'godlike', name: 'Godlike', color: '#fffbe0', min: 100 },
];

export const RARITY_BY_ID: Record<RarityId, Rarity> = Object.fromEntries(RARITIES.map((r) => [r.id, r])) as Record<RarityId, Rarity>;

export function rarityIndex(id: RarityId): number {
  return RARITIES.findIndex((r) => r.id === id);
}

/** Chance that any grow comes out as a shiny Mutant. */
export const MUTANT_CHANCE = 0.04;
