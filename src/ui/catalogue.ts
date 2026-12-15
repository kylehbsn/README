// The Catalogue: every strain you've found, with search, sort, filters, favourites and rename.
import { store } from '../store';
import { RARITIES, RARITY_BY_ID, rarityIndex, type RarityId } from '../data/rarity';
import { STARTER_BY_ID } from '../data/buds';
import { ingredient } from '../data/ingredients';
import { SECRET_BY_ID } from '../data/secrets';
import { strainDescription, strainEffects } from '../engine/strain';
import { displayName, type StrainRecord } from '../engine/save';
import { iconSvg } from '../art/icons';
import { sfx } from '../audio';
import { budSvg, traitChip, rarityPill } from './art';
import { esc, formatDate, openSheet, toast } from './dom';

type Sort = 'newest' | 'oldest' | 'rarity' | 'name';
const ui = { q: '', sort: 'newest' as Sort, rarity: 'all' as RarityId | 'all', favs: false };
let view: HTMLElement;
let goLab: () => void = () => {};

export function setGoLab(fn: () => void): void {
  goLab = fn;
}

export function rarityScale(): string {
  const counts = Object.fromEntries(RARITIES.map((r) => [r.id, 0])) as Record<RarityId, number>;
  for (const s of store.save.strains) counts[s.rarity]++;
  const max = Math.max(1, ...Object.values(counts));
  return `<div class="rarity-scale" aria-label="Strains found per rarity">${RARITIES.map((r) => `<div class="rs-col" style="--rc:${r.color}">
    <span class="rs-name">${r.name}</span>
    <span class="rs-bar"><i style="width:${Math.max(counts[r.id] ? 4 : 0, (counts[r.id] / max) * 100)}%"></i></span>
    <span class="rs-count">${counts[r.id]}</span>
  </div>`).join('')}</div>`;
}

export function renderCatalogue(el: HTMLElement): void {
  view = el;
  const n = store.save.strains.length;
  el.innerHTML = `<section class="page catalogue">
    <header class="page-head"><h2 class="poster">Catalogue</h2><p class="count">${n} strain${n === 1 ? '' : 's'} found</p></header>
    ${rarityScale()}
    <div class="filters">
      <input type="search" class="search" placeholder="Search names, traits…" aria-label="Search strains" value="${esc(ui.q)}" data-f="q">
      <div class="filter-row">
        <label class="sel"><span class="sr-only">Sort</span><select data-f="sort" aria-label="Sort">
          <option value="newest">Newest</option><option value="oldest">Oldest</option><option value="rarity">Rarest</option><option value="name">A–Z</option>
        </select></label>
        <button class="toggle ${ui.favs ? 'on' : ''}" data-f="favs" aria-pressed="${ui.favs}">${STAR} Favourites</button>
      </div>
      <div class="chips-scroll" role="group" aria-label="Filter by rarity">
        <button class="fchip ${ui.rarity === 'all' ? 'on' : ''}" data-rarity="all">All</button>
        ${RARITIES.map((r) => `<button class="fchip ${ui.rarity === r.id ? 'on' : ''}" style="--rc:${r.color}" data-rarity="${r.id}">${r.name}</button>`).join('')}
      </div>
    </div>
    <div class="card-grid" id="cards"></div>
  </section>`;
  (el.querySelector('[data-f="sort"]') as HTMLSelectElement).value = ui.sort;
  el.querySelector('[data-f="q"]')!.addEventListener('input', (e) => {
    ui.q = (e.target as HTMLInputElement).value;
    renderCards();
  });
  el.querySelector('[data-f="sort"]')!.addEventListener('change', (e) => {
    ui.sort = (e.target as HTMLSelectElement).value as Sort;
    renderCards();
  });
  el.querySelector('.catalogue')!.addEventListener('click', (e) => {
    const t = e.target as HTMLElement;
    if (t.closest('[data-f="favs"]')) {
      ui.favs = !ui.favs;
      sfx.click();
      return renderCatalogue(el);
    }
    const rc = t.closest('[data-rarity]') as HTMLElement | null;
    if (rc) {
      ui.rarity = rc.dataset.rarity as RarityId | 'all';
      sfx.click();
      return renderCatalogue(el);
    }
    const fav = t.closest('[data-fav]') as HTMLElement | null;
    if (fav) {
      toggleFav(fav.dataset.fav!);
      return renderCards();
    }
    const card = t.closest('[data-open]') as HTMLElement | null;
    if (card) openDetail(card.dataset.open!);
  });
  renderCards();
}

const STAR = `<svg class="star" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2.5l2.9 6.2 6.6.7-5 4.5 1.4 6.6L12 17.2l-5.9 3.3 1.4-6.6-5-4.5 6.6-.7z"/></svg>`;

function toggleFav(id: string): void {
  const r = store.save.strains.find((s) => s.id === id);
  if (!r) return;
  r.fav = !r.fav;
  sfx.click();
  store.persist();
}

function filtered(): StrainRecord[] {
  const q = ui.q.trim().toLowerCase();
  let list = store.save.strains.filter((s) => {
    if (ui.favs && !s.fav) return false;
    if (ui.rarity !== 'all' && s.rarity !== ui.rarity) return false;
    if (!q) return true;
    return displayName(s).toLowerCase().includes(q) || s.traits.some((t) => t.includes(q)) || RARITY_BY_ID[s.rarity].name.toLowerCase().includes(q);
  });
  list = [...list];
  if (ui.sort === 'newest') list.sort((a, b) => b.foundAt - a.foundAt);
  if (ui.sort === 'oldest') list.sort((a, b) => a.foundAt - b.foundAt);
  if (ui.sort === 'rarity') list.sort((a, b) => rarityIndex(b.rarity) - rarityIndex(a.rarity) || b.score - a.score);
  if (ui.sort === 'name') list.sort((a, b) => displayName(a).localeCompare(displayName(b)));
  return list;
}

function renderCards(): void {
  const box = view.querySelector('#cards') as HTMLElement | null;
  if (!box) return;
  const list = filtered();
  if (!store.save.strains.length) {
    box.innerHTML = `<div class="empty"><p class="poster sm">Nothing grown yet</p><p>Head to the Lab, chuck some things at a bud and press <b>Grow it</b>.</p><button class="btn btn-primary" data-go-lab>To the Lab</button></div>`;
    box.querySelector('[data-go-lab]')!.addEventListener('click', goLab);
    return;
  }
  if (!list.length) {
    box.innerHTML = `<div class="empty"><p>No strains match. Try fewer filters.</p></div>`;
    return;
  }
  box.innerHTML = list.map((r) => `<article class="card r-${r.rarity} ${r.mutant ? 'is-mutant' : ''}" style="--rc:${RARITY_BY_ID[r.rarity].color}">
    <button class="card-open" data-open="${esc(r.id)}" aria-label="Open ${esc(displayName(r))}">
      <span class="card-bud">${budSvg(r.root, r.traits, r.mutant)}</span>
      <span class="card-name">${esc(displayName(r))}</span>
      <span class="card-meta">${rarityPill(r.rarity, r.mutant)}</span>
      <span class="card-date">${formatDate(r.foundAt)}</span>
    </button>
    <button class="fav ${r.fav ? 'on' : ''}" data-fav="${esc(r.id)}" aria-pressed="${r.fav}" aria-label="${r.fav ? 'Unfavourite' : 'Favourite'}">${STAR}</button>
    ${r.secret ? '<span class="secret-badge">Secret</span>' : ''}
  </article>`).join('');
}

export function openDetail(id: string): void {
  const r = store.save.strains.find((s) => s.id === id);
  if (!r) return;
  const rr = RARITY_BY_ID[r.rarity];
  const secret = r.secret ? SECRET_BY_ID[r.secret] : null;
  const desc = secret ? secret.description : strainDescription(r.root, r.traits);
  const effects = strainEffects(r.traits);
  const recipe = `<ol class="recipe">
    <li><span class="recipe-root">${budSvg(r.root, STARTER_BY_ID[r.root].traits, false)}</span><b>${esc(STARTER_BY_ID[r.root].name)}</b></li>
    ${r.recipe.map((gen, i) => `<li><span class="gen">Mix ${i + 1}</span><span class="recipe-ings">${gen.map((g) => `<span class="ri" title="${esc(ingredient(g).name)}">${iconSvg(g)}<small>${esc(ingredient(g).name)}</small></span>`).join('<span class="plus">+</span>')}</span></li>`).join('')}
  </ol>`;
  const s = openSheet(
    r.secret ? 'Secret strain' : 'Strain',
    `<div class="detail r-${r.rarity} ${r.mutant ? 'is-mutant' : ''}" style="--rc:${rr.color}">
      <div class="detail-top">
        <div class="detail-bud">${budSvg(r.root, r.traits, r.mutant)}</div>
        <div class="detail-info">
          <div class="name-row"><h3 class="detail-name poster sm" data-name>${esc(displayName(r))}</h3><button class="icon-btn" data-rename aria-label="Rename">${PENCIL}</button></div>
          ${r.customName ? `<p class="muted small">Originally: ${esc(r.name)}</p>` : ''}
          <p>${rarityPill(r.rarity, r.mutant)}${secret ? ' <span class="secret-badge inline">Secret</span>' : ''}</p>
          <p class="muted small">Found ${formatDate(r.foundAt)} &middot; grown ${r.timesGrown}×</p>
        </div>
      </div>
      <h4 class="sub">Traits</h4>
      <div class="detail-traits">${r.traits.map((t) => traitChip(t)).join('') || '<span class="muted">None</span>'}</div>
      ${effects.length ? `<h4 class="sub">Effects</h4><ul class="effects">${effects.map((e) => `<li>${esc(e)}</li>`).join('')}</ul>` : ''}
      <h4 class="sub">Tasting notes</h4>
      <p class="desc">${esc(desc)}</p>
      <h4 class="sub">Full recipe</h4>
      ${recipe}
      <div class="row-btns sticky-btns">
        <button class="btn ${r.fav ? 'on' : ''}" data-fav aria-pressed="${r.fav}">${STAR} ${r.fav ? 'Favourited' : 'Favourite'}</button>
        <button class="btn btn-primary" data-base>Use as base</button>
      </div>
    </div>`,
    { wide: true },
  );
  s.body.addEventListener('click', (e) => {
    const t = e.target as HTMLElement;
    if (t.closest('[data-fav]')) {
      toggleFav(r.id);
      const b = t.closest('[data-fav]') as HTMLElement;
      b.classList.toggle('on', r.fav);
      b.innerHTML = `${STAR} ${r.fav ? 'Favourited' : 'Favourite'}`;
      if (view?.isConnected) renderCards();
    } else if (t.closest('[data-base]')) {
      store.useAsBase(r);
      sfx.click();
      s.close();
      toast(`Building on <b>${esc(displayName(r))}</b>`, 'good');
      goLab();
    } else if (t.closest('[data-rename]')) {
      startRename(r, s.body);
    }
  });
}

function startRename(r: StrainRecord, body: HTMLElement): void {
  const row = body.querySelector('.name-row') as HTMLElement;
  row.innerHTML = `<form class="rename"><input maxlength="40" aria-label="New name" value="${esc(displayName(r))}"><button class="btn btn-primary small">Save</button><button type="button" class="btn small" data-reset-name>Reset</button></form>`;
  const input = row.querySelector('input')!;
  input.focus();
  input.select();
  const finish = (name: string | undefined) => {
    r.customName = name && name.trim() && name.trim() !== r.name ? name.trim().slice(0, 40) : undefined;
    store.persist();
    row.innerHTML = `<h3 class="detail-name poster sm" data-name>${esc(displayName(r))}</h3><button class="icon-btn" data-rename aria-label="Rename">${PENCIL}</button>`;
    if (view?.isConnected) renderCards();
  };
  row.querySelector('form')!.addEventListener('submit', (e) => {
    e.preventDefault();
    finish(input.value);
    toast('Renamed. Very distinguished.', 'good');
  });
  row.querySelector('[data-reset-name]')!.addEventListener('click', () => finish(undefined));
}

const PENCIL = `<svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true"><path d="M4 20l1-5L16 4l4 4L9 19z" fill="#b6ff3b" stroke="#1b1b1b" stroke-width="2" stroke-linejoin="round"/></svg>`;
