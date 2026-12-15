// Shared bits of UI art: cached bud pictures, the pot, trait chips, rarity pills.
import { renderBud } from '../art/bud';
import { hashString } from '../engine/hash';
import { trait } from '../data/traits';
import { RARITY_BY_ID, type RarityId } from '../data/rarity';
import { esc } from './dom';

const cache = new Map<string, string>();

/** Bud SVG with a stable id prefix so it can be cached and reused. */
export function budSvg(root: string, traits: readonly string[], mutant: boolean, silhouette = false): string {
  const k = `${root}|${[...traits].sort().join(',')}|${mutant ? 1 : 0}|${silhouette ? 1 : 0}`;
  let svg = cache.get(k);
  if (!svg) {
    svg = renderBud({ root, traits, mutant }, { idPrefix: `p${hashString(k).toString(36)}`, silhouette });
    if (cache.size > 600) cache.clear();
    cache.set(k, svg);
  }
  return svg;
}

export const POT_SVG = `<svg class="pot-svg" viewBox="0 0 160 90" aria-hidden="true">
<path d="M14 10 h132 l-6 18 h-120z" fill="#d9663a" stroke="#1b1b1b" stroke-width="4" stroke-linejoin="round"/>
<path d="M22 28 h116 l-12 56 h-92z" fill="#c4532b" stroke="#1b1b1b" stroke-width="4" stroke-linejoin="round"/>
<path d="M30 34 l8 40" stroke="#e98a5c" stroke-width="5" stroke-linecap="round" opacity=".7"/>
<rect x="56" y="44" width="48" height="22" rx="5" fill="#b6ff3b" stroke="#1b1b1b" stroke-width="3"/>
<text x="80" y="60" text-anchor="middle" font-family="Titan One, sans-serif" font-size="13" fill="#0b2a1c">LAB</text>
<ellipse cx="80" cy="12" rx="64" ry="6" fill="#3b2416" stroke="#1b1b1b" stroke-width="3"/>
</svg>`;

export function tierStars(tier: number): string {
  return '<span class="stars" aria-label="tier ' + tier + '">' + '★'.repeat(tier) + '</span>';
}

export function traitChip(id: string, extra = ''): string {
  const t = trait(id);
  return `<span class="chip tier-${t.tier} ${extra}" style="--c:${t.color}"><i></i>${esc(t.name)}${t.tier > 1 ? tierStars(t.tier) : ''}</span>`;
}

export function rarityPill(r: RarityId, mutant = false): string {
  const rr = RARITY_BY_ID[r];
  return `<span class="rarity-pill r-${r}" style="--rc:${rr.color}">${rr.name}</span>${mutant ? '<span class="mutant-pill">Mutant</span>' : ''}`;
}
