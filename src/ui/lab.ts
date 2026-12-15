// The Lab: pick a base, throw in up to 4 ingredients, grow it.
import { store } from '../store';
import { INGREDIENTS, TABS, ingredient, type Tab } from '../data/ingredients';
import { STARTER_BUDS, STARTER_BY_ID } from '../data/buds';
import { trait } from '../data/traits';
import { applyIngredient, MAX_INGREDIENTS, MAX_TRAITS, reactionId, type MixEvent } from '../engine/mix';
import { buildStrain } from '../engine/strain';
import { MUTANT_CHANCE, rarityIndex } from '../data/rarity';
import { isUnlocked, unlockHint, recordStrain, unlockedIngredients, displayName } from '../engine/save';
import { iconSvg } from '../art/icons';
import { sfx } from '../audio';
import { budSvg, POT_SVG, traitChip, rarityPill } from './art';
import { esc, openSheet, reducedMotion, toast, $ } from './dom';
import { showReveal } from './reveal';

let activeTab: Tab = 'kitchen';

/** Open the lab on this ingredient tab next time it renders. */
export function setLabTab(tab: Tab): void {
  activeTab = tab;
}
let view: HTMLElement;
let message = '';

export function renderLab(el: HTMLElement): void {
  view = el;
  el.innerHTML = `<section class="lab">
    <div class="lab-main">
      <div class="basebar">
        <button class="base-btn" data-act="base" aria-label="Choose starting bud">
          <span class="base-mini" id="base-mini"></span>
          <span class="base-text"><small>Starting bud</small><b id="base-name"></b></span>
          <svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true"><path d="M6 9l6 6 6-6" stroke="currentColor" stroke-width="3" fill="none" stroke-linecap="round"/></svg>
        </button>
        <button class="btn btn-ghost small" data-act="undo" aria-label="Take out the last ingredient">Undo</button>
        <button class="btn btn-ghost small" data-act="clear" aria-label="Clear all ingredients">Clear</button>
      </div>
      <div class="stage" id="stage">
        <div class="lamp lamp-l"></div><div class="lamp lamp-r"></div>
        <div class="bud-holder" id="bud"></div>
        <div class="pot">${POT_SVG}</div>
        <div class="fx-layer" id="fx"></div>
      </div>
      <div class="traits-row" id="traits" aria-live="polite"></div>
      <p class="mix-msg" id="msg" aria-live="polite"></p>
      <div class="slots-row">
        <div class="slots" id="slots"></div>
        <button class="grow-btn" id="grow" data-act="grow">Grow it!</button>
      </div>
    </div>
    <div class="drawer">
      <div class="tabs" role="tablist" id="tabs"></div>
      <div class="ing-grid" id="grid" role="tabpanel"></div>
    </div>
  </section>`;
  el.querySelector('.lab')!.addEventListener('click', onClick);
  refresh();
}

function refresh(budToo = true): void {
  const { lab } = store;
  const { traits } = store.currentMix();
  $('#base-mini', view).innerHTML = budSvg(lab.root, lab.baseTraits, lab.baseMutant);
  $('#base-name', view).textContent = lab.baseName;
  if (budToo) $('#bud', view).innerHTML = budSvg(lab.root, traits, lab.baseMutant && lab.added.length === 0);
  $('#traits', view).innerHTML = traits.length
    ? traits.map((t) => traitChip(t)).join('') + `<span class="cap">${traits.length}/${MAX_TRAITS}</span>`
    : '<span class="muted">No traits yet. Chuck something in.</span>';
  $('#msg', view).innerHTML = message;
  $('#slots', view).innerHTML = Array.from({ length: MAX_INGREDIENTS }, (_, i) => {
    const id = lab.added[i];
    return `<span class="slot ${id ? 'filled' : ''}" title="${id ? esc(ingredient(id).name) : 'Empty'}">${id ? iconSvg(id) : `<b>${i + 1}</b>`}</span>`;
  }).join('');
  const grow = $('#grow', view) as HTMLButtonElement;
  grow.disabled = lab.added.length === 0;
  (view.querySelector('[data-act="undo"]') as HTMLButtonElement).disabled = lab.added.length === 0;
  (view.querySelector('[data-act="clear"]') as HTMLButtonElement).disabled = lab.added.length === 0;
  renderDrawer();
}

function renderDrawer(): void {
  const save = store.save;
  const hasNew = (tab: Tab) => INGREDIENTS.some((i) => i.tab === tab && isUnlocked(save, i.id) && !save.seenIngredients.includes(i.id));
  $('#tabs', view).innerHTML = TABS.map((t) => `<button role="tab" class="tab ${t.id === activeTab ? 'active' : ''}" aria-selected="${t.id === activeTab}" data-tab="${t.id}">${t.name}${hasNew(t.id) ? '<i class="dot" aria-label="new"></i>' : ''}</button>`).join('');
  $('#grid', view).innerHTML = INGREDIENTS.filter((i) => i.tab === activeTab).map((i) => {
    const open = isUnlocked(save, i.id);
    const isNew = open && !save.seenIngredients.includes(i.id);
    const tr = i.trait ? trait(i.trait).name : 'Washes last trait';
    return `<button class="ing ${open ? '' : 'locked'}" data-ing="${i.id}" aria-label="${open ? `${esc(i.name)}: adds ${esc(tr)}` : `Locked. ${esc(unlockHint(i.id))}`}">
      <span class="ing-icon">${iconSvg(i.id)}${open ? '' : LOCK}</span>
      <span class="ing-name">${open ? esc(i.name) : '???'}</span>
      <span class="ing-trait">${open ? esc(tr) : ''}</span>
      ${isNew ? '<span class="new-badge">New</span>' : ''}
    </button>`;
  }).join('');
}

const LOCK = `<svg class="lock" viewBox="0 0 24 24" aria-hidden="true"><rect x="5" y="11" width="14" height="10" rx="2" fill="#b6ff3b" stroke="#1b1b1b" stroke-width="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3" fill="none" stroke="#1b1b1b" stroke-width="2.4"/></svg>`;

function onClick(e: Event): void {
  const t = e.target as HTMLElement;
  const tab = t.closest('[data-tab]') as HTMLElement | null;
  if (tab) {
    activeTab = tab.dataset.tab as Tab;
    sfx.click();
    renderDrawer();
    return;
  }
  const ing = t.closest('[data-ing]') as HTMLElement | null;
  if (ing) return addIngredient(ing.dataset.ing!, ing);
  const act = (t.closest('[data-act]') as HTMLElement | null)?.dataset.act;
  if (act === 'grow') grow();
  else if (act === 'undo') {
    store.lab.added.pop();
    message = 'Took the last one back out. No harm done.';
    sfx.click();
    store.persist();
    refresh();
  } else if (act === 'clear') {
    store.lab.added = [];
    message = 'Pot cleared. Fresh start.';
    sfx.wash();
    store.persist();
    refresh();
  } else if (act === 'base') openBasePicker();
}

function describe(events: MixEvent[]): { html: string; fuseTier: number } {
  const parts: string[] = [];
  let fuseTier = 0;
  for (const e of events) {
    if (e.type === 'add') parts.push(`Added <b>${esc(trait(e.trait).name)}</b>.`);
    else if (e.type === 'dupe') parts.push(`Already <b>${esc(trait(e.trait).name)}</b>. Nothing happened. Mild disappointment.`);
    else if (e.type === 'fuse') {
      const r = trait(e.result);
      fuseTier = Math.max(fuseTier, r.tier);
      parts.push(`<span class="fuse-line">${esc(trait(e.a).name)} + ${esc(trait(e.b).name)} → <b style="color:${r.color}">${esc(r.name.toUpperCase())}!</b></span>`);
    } else if (e.type === 'drop') parts.push(`Too crowded: <b>${esc(trait(e.trait).name)}</b> fell off.`);
    else if (e.type === 'wash') parts.push(e.trait ? `Bong water washed off <b>${esc(trait(e.trait).name)}</b>. Lovely.` : 'Nothing to wash off. Just wet now.');
  }
  return { html: parts.join(' '), fuseTier };
}

function addIngredient(id: string, btn: HTMLElement): void {
  const save = store.save;
  if (!isUnlocked(save, id)) {
    sfx.error();
    toast(`<b>Locked.</b> ${esc(unlockHint(id))}`, 'warn');
    return;
  }
  if (store.lab.added.length >= MAX_INGREDIENTS) {
    sfx.error();
    toast("Pot's full! Grow it, or Undo.", 'warn');
    btn.closest('.lab')?.querySelector('#grow')?.classList.add('nudge');
    setTimeout(() => view.querySelector('#grow')?.classList.remove('nudge'), 600);
    return;
  }
  if (!save.seenIngredients.includes(id)) save.seenIngredients.push(id);
  const before = store.currentMix().traits;
  const { events } = applyIngredient(before, id);
  store.lab.added.push(id);
  store.persist();
  const { html, fuseTier } = describe(events);
  message = html;
  sfx.whoosh();
  refresh(false);
  fly(btn, id, () => land(id, events, fuseTier));
}

function fly(from: HTMLElement, id: string, done: () => void): void {
  const budEl = view.querySelector('#bud') as HTMLElement | null;
  if (!budEl || reducedMotion()) return done();
  const a = from.querySelector('.ing-icon')!.getBoundingClientRect();
  const b = budEl.getBoundingClientRect();
  const node = document.createElement('div');
  node.className = 'flyer';
  node.innerHTML = iconSvg(id);
  node.style.left = `${a.left}px`;
  node.style.top = `${a.top}px`;
  node.style.width = `${a.width}px`;
  node.style.height = `${a.height}px`;
  document.body.appendChild(node);
  const dx = b.left + b.width / 2 - (a.left + a.width / 2) + (Math.random() - 0.5) * b.width * 0.3;
  const dy = b.top + b.height * 0.45 - (a.top + a.height / 2);
  const anim = node.animate(
    [
      { transform: 'translate(0,0) scale(1) rotate(0deg)' },
      { transform: `translate(${dx * 0.5}px, ${dy * 0.5 - 90}px) scale(1.3) rotate(200deg)`, offset: 0.5 },
      { transform: `translate(${dx}px, ${dy}px) scale(.7) rotate(380deg)` },
    ],
    { duration: 520, easing: 'cubic-bezier(.35,.1,.6,1)' },
  );
  anim.onfinish = () => {
    node.remove();
    done();
  };
}

function land(id: string, events: MixEvent[], fuseTier: number): void {
  if (!view.isConnected) return;
  const { traits } = store.currentMix();
  const budEl = view.querySelector('#bud') as HTMLElement;
  budEl.innerHTML = budSvg(store.lab.root, traits, false);
  const ev = events[events.length - 1];
  if (ev?.type === 'dupe') sfx.dupe();
  else if (ev?.type === 'wash') sfx.wash();
  else sfx.splat();
  splat(ingredient(id).color);
  restartClass(budEl, 'boing');
  if (events.some((e) => e.type === 'drop')) setTimeout(sfx.drop, 150);
  const fuses = events.filter((e): e is Extract<MixEvent, { type: 'fuse' }> => e.type === 'fuse');
  fuses.forEach((f, i) => {
    setTimeout(() => {
      sfx.fuse(trait(f.result).tier);
      burst(trait(f.result).name, trait(f.result).color, trait(f.result).tier);
      restartClass(view.querySelector('#stage') as HTMLElement, 'fuse-flash');
    }, 180 + i * 380);
  });
  if (fuseTier >= 4) setTimeout(() => restartClass(view.querySelector('#stage') as HTMLElement, 'shake'), 200);
}

function restartClass(el: HTMLElement | null, cls: string): void {
  if (!el) return;
  el.classList.remove(cls);
  void el.offsetWidth;
  el.classList.add(cls);
}

function splat(color: string): void {
  const fx = view.querySelector('#fx') as HTMLElement | null;
  if (!fx) return;
  const pts: string[] = [];
  const n = 14;
  for (let i = 0; i < n; i++) {
    const a = (i / n) * Math.PI * 2;
    const r = i % 2 ? 18 + Math.random() * 10 : 30 + Math.random() * 16;
    pts.push(`${(50 + Math.cos(a) * r).toFixed(1)},${(50 + Math.sin(a) * r).toFixed(1)}`);
  }
  const drops = Array.from({ length: 5 }, () => {
    const a = Math.random() * Math.PI * 2;
    const r = 40 + Math.random() * 10;
    return `<circle cx="${(50 + Math.cos(a) * r).toFixed(1)}" cy="${(50 + Math.sin(a) * r).toFixed(1)}" r="${(3 + Math.random() * 4).toFixed(1)}" fill="${color}" stroke="#1b1b1b" stroke-width="2"/>`;
  }).join('');
  const s = document.createElement('div');
  s.className = 'splat';
  s.style.left = `${35 + Math.random() * 30}%`;
  s.style.top = `${30 + Math.random() * 25}%`;
  s.innerHTML = `<svg viewBox="0 0 100 100"><polygon points="${pts.join(' ')}" fill="${color}" stroke="#1b1b1b" stroke-width="3" stroke-linejoin="round"/>${drops}<ellipse cx="42" cy="40" rx="8" ry="5" fill="#fff" opacity=".5"/></svg>`;
  fx.appendChild(s);
  setTimeout(() => s.remove(), 1100);
}

function burst(name: string, color: string, tier: number): void {
  const fx = view.querySelector('#fx') as HTMLElement | null;
  if (!fx) return;
  const b = document.createElement('div');
  b.className = `burst tier-${tier}`;
  b.style.setProperty('--c', color);
  b.innerHTML = `<span>${esc(name)}!</span>`;
  fx.appendChild(b);
  setTimeout(() => b.remove(), 1500);
}

function grow(): void {
  const { lab, save } = store;
  if (lab.added.length === 0) return;
  const { traits, events } = store.currentMix();
  const mutant = Math.random() < MUTANT_CHANCE;
  const info = buildStrain(lab.root, traits, lab.added, mutant);
  const seenTraits: string[] = [];
  const reactions: string[] = [];
  for (const e of events) {
    if (e.type === 'add') seenTraits.push(e.trait);
    if (e.type === 'fuse') {
      seenTraits.push(e.result);
      reactions.push(reactionId(e.a, e.b, e.result));
    }
  }
  const newReactions = reactions.filter((r) => !save.discoveredReactions.includes(r)).length;
  const unlockedBefore = new Set(unlockedIngredients(save));
  const bestBefore = Math.max(-1, ...save.strains.map((s) => rarityIndex(s.rarity)));
  const { record, isNew } = recordStrain(save, info, [...lab.baseRecipe, [...lab.added]], { traits: seenTraits, reactions });
  const newlyUnlocked = unlockedIngredients(save).filter((id) => !unlockedBefore.has(id));
  const recipe = [...lab.added];
  // The pot empties after growing; the new strain becomes the base if the player wants.
  lab.added = [];
  message = '';
  store.persist();
  refresh();
  showReveal({
    record,
    info,
    isNew,
    recipe,
    newlyUnlocked,
    newReactions,
    firstOfRarity: isNew && rarityIndex(info.rarity) > bestBefore && rarityIndex(info.rarity) >= 2,
    onBuild: () => {
      store.useAsBase(record);
      message = `Building on <b>${esc(displayName(record))}</b>. Add more!`;
      refresh();
    },
    onFresh: () => {
      openBasePicker();
    },
  });
}

export function openBasePicker(): void {
  const save = store.save;
  const strains = [...save.strains].sort((a, b) => rarityIndex(b.rarity) - rarityIndex(a.rarity) || b.foundAt - a.foundAt);
  const s = openSheet(
    'Pick a starting bud',
    `<h3 class="sub">Starter buds</h3>
    <div class="pick-grid starters">${STARTER_BUDS.map((b) => `<button class="pick" data-root="${b.id}"><span class="pick-bud">${budSvg(b.id, b.traits, false)}</span><b>${esc(b.name)}</b><small>${b.traits.length ? esc(trait(b.traits[0]).name) : 'No traits'}</small></button>`).join('')}</div>
    <h3 class="sub">Your strains <small>(${strains.length})</small></h3>
    ${strains.length ? `<input class="search" type="search" placeholder="Search your strains" aria-label="Search your strains" data-search>` : '<p class="muted">Grow something first, then you can build on it forever.</p>'}
    <div class="pick-grid" data-list>${strains.map((r) => `<button class="pick" data-id="${esc(r.id)}" data-name="${esc(displayName(r).toLowerCase())}"><span class="pick-bud">${budSvg(r.root, r.traits, r.mutant)}</span><b>${esc(displayName(r))}</b>${rarityPill(r.rarity, r.mutant)}</button>`).join('')}</div>`,
    { wide: true },
  );
  s.body.addEventListener('click', (e) => {
    const b = (e.target as HTMLElement).closest('.pick') as HTMLElement | null;
    if (!b) return;
    sfx.click();
    if (b.dataset.root) {
      store.startFrom(b.dataset.root);
      message = `Starting fresh with <b>${esc(STARTER_BY_ID[b.dataset.root].name)}</b>.`;
    } else {
      const r = save.strains.find((x) => x.id === b.dataset.id);
      if (r) {
        store.useAsBase(r);
        message = `Building on <b>${esc(displayName(r))}</b>.`;
      }
    }
    s.close();
    if (view.isConnected) refresh();
  });
  s.body.querySelector('[data-search]')?.addEventListener('input', (e) => {
    const q = (e.target as HTMLInputElement).value.trim().toLowerCase();
    s.body.querySelectorAll<HTMLElement>('[data-list] .pick').forEach((p) => (p.hidden = !!q && !p.dataset.name!.includes(q)));
  });
}

