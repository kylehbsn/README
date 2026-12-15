// Reactions: discovered fusions, with ??? hints for the rest.
import { store } from '../store';
import { REACTIONS } from '../data/reactions';
import { trait } from '../data/traits';
import { reactionId } from '../engine/mix';
import { traitChip } from './art';

export function renderReactions(el: HTMLElement): void {
  const { discoveredReactions, discoveredTraits } = store.save;
  const known = new Set(discoveredReactions);
  const seen = new Set(discoveredTraits);
  const done = REACTIONS.filter(([a, b, r]) => known.has(reactionId(a, b, r))).length;
  const unknown = (label = '???') => `<span class="chip unknown">${label}</span>`;
  const tiers = [2, 3, 4, 5].map((tier) => {
    const rows = REACTIONS.filter(([, , r]) => trait(r).tier === tier).map(([a, b, r]) => {
      if (known.has(reactionId(a, b, r))) {
        return `<li class="rx known">${traitChip(a)}<span class="op">+</span>${traitChip(b)}<span class="op">→</span>${traitChip(r, 'result')}</li>`;
      }
      // Hint: show inputs you've already met, so there's something to aim for.
      const ha = seen.has(a) ? traitChip(a, 'hint') : unknown();
      const hb = seen.has(b) ? traitChip(b, 'hint') : unknown();
      return `<li class="rx">${ha}<span class="op">+</span>${hb}<span class="op">→</span>${unknown(seen.has(r) ? trait(r).name : `??? ${'★'.repeat(tier)}`)}</li>`;
    });
    return `<h3 class="sub tier-head">Tier ${tier} <span>${'★'.repeat(tier)}</span></h3><ul class="rx-list">${rows.join('')}</ul>`;
  });
  el.innerHTML = `<section class="page reactions">
    <header class="page-head"><h2 class="poster">Reactions</h2><p class="count">${done} / ${REACTIONS.length} discovered</p></header>
    <p class="lede">When two traits that like each other meet on a bud, they fuse into something stronger. Fusions can chain. Traits you've already met show up as hints.</p>
    <div class="progress"><i style="width:${(done / REACTIONS.length) * 100}%"></i></div>
    ${tiers.join('')}
  </section>`;
}
