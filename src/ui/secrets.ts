// Secrets: 20 hidden named strains, shown as silhouettes with cryptic clues until found.
import { store } from '../store';
import { SECRETS } from '../data/secrets';
import { RARITY_BY_ID } from '../data/rarity';
import { displayName } from '../engine/save';
import { budSvg, rarityPill } from './art';
import { esc } from './dom';
import { openDetail } from './catalogue';

export function renderSecrets(el: HTMLElement): void {
  const found = new Map<string, (typeof store.save.strains)[number]>();
  for (const s of store.save.strains) if (s.secret && !found.has(s.secret)) found.set(s.secret, s);
  el.innerHTML = `<section class="page secrets">
    <header class="page-head"><h2 class="poster">Secrets</h2><p class="count">${found.size} / ${SECRETS.length} found</p></header>
    <p class="lede">Twenty named strains are hiding. Each needs one exact set of ingredients in a single mix, in any order, on any bud.</p>
    <div class="progress"><i style="width:${(found.size / SECRETS.length) * 100}%"></i></div>
    <div class="card-grid secrets-grid">${SECRETS.map((s, i) => {
      const r = found.get(s.id);
      if (r) {
        return `<article class="card secret found" style="--rc:${RARITY_BY_ID[r.rarity].color}"><button class="card-open" data-open="${esc(r.id)}">
          <span class="card-bud">${budSvg(r.root, r.traits, r.mutant)}</span>
          <span class="card-name">${esc(displayName(r))}</span>
          <span class="card-meta">${rarityPill(r.rarity, r.mutant)}</span>
          <span class="clue">“${esc(s.clue)}”</span></button></article>`;
      }
      return `<article class="card secret">
        <div class="card-open"><span class="card-bud">${budSvg(['plain', 'mellow', 'giggle', 'sleepy'][i % 4], [], false, true)}</span>
        <span class="card-name">Secret #${i + 1}</span>
        <span class="card-meta"><span class="ing-count">${s.ingredients.length} ingredients</span></span>
        <span class="clue">“${esc(s.clue)}”</span></div></article>`;
    }).join('')}</div>
  </section>`;
  el.querySelector('.secrets')!.addEventListener('click', (e) => {
    const b = (e.target as HTMLElement).closest('[data-open]') as HTMLElement | null;
    if (b) openDetail(b.dataset.open!);
  });
}
