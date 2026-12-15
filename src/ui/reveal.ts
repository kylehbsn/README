// The dramatic "Grow it" reveal. Bigger rarities get longer build-ups, more rays, confetti and shake.
import { music } from '../music';
import type { StrainRecord } from '../engine/save';
import type { StrainInfo } from '../engine/strain';
import { RARITY_BY_ID, rarityIndex } from '../data/rarity';
import { ingredient } from '../data/ingredients';
import { SECRET_BY_ID } from '../data/secrets';
import { sfx } from '../audio';
import { budSvg, POT_SVG, traitChip } from './art';
import { esc, reducedMotion } from './dom';
import { displayName } from '../engine/save';

export interface RevealOpts {
  record: StrainRecord;
  info: StrainInfo;
  isNew: boolean;
  recipe: string[];
  newlyUnlocked: string[];
  newReactions: number;
  firstOfRarity: boolean;
  onBuild: () => void;
  onFresh: () => void;
}

const CONFETTI = ['#b6ff3b', '#ff2bd6', '#ffe14d', '#38c8ff', '#ff8a00', '#ffffff'];

export function showReveal(o: RevealOpts): void {
  const r = RARITY_BY_ID[o.info.rarity];
  const idx = rarityIndex(o.info.rarity);
  const calm = reducedMotion();
  const charge = calm ? 250 : 900 + idx * 280;
  const secret = o.info.secret ? SECRET_BY_ID[o.info.secret] : null;

  const tags: string[] = [];
  if (secret) tags.push('<span class="tag tag-secret">Secret strain found!</span>');
  if (o.isNew) tags.push('<span class="tag tag-new">New strain!</span>');
  else tags.push(`<span class="tag">Already found &middot; grown ${o.record.timesGrown}×</span>`);
  if (o.firstOfRarity) tags.push(`<span class="tag" style="--rc:${r.color}">First ${esc(r.name)}!</span>`);

  const extras: string[] = [];
  if (o.newReactions) extras.push(`<li><b>${o.newReactions}</b> new reaction${o.newReactions > 1 ? 's' : ''} logged</li>`);
  for (const id of o.newlyUnlocked) extras.push(`<li class="unlock">Unlocked: <b>${esc(ingredient(id).name)}</b></li>`);

  const confetti = !calm && idx >= 3
    ? Array.from({ length: 18 + idx * 14 }, (_, i) => `<i style="left:${Math.random() * 100}%;background:${CONFETTI[i % CONFETTI.length]};animation-delay:${(Math.random() * 0.8).toFixed(2)}s;animation-duration:${(1.8 + Math.random() * 1.6).toFixed(2)}s;transform:rotate(${Math.floor(Math.random() * 360)}deg)"></i>`).join('')
    : '';

  const wrap = document.createElement('div');
  wrap.className = `reveal r-${r.id} ri-${idx} ${o.info.mutant ? 'is-mutant' : ''} charging`;
  wrap.style.setProperty('--rc', r.color);
  wrap.setAttribute('role', 'dialog');
  wrap.setAttribute('aria-modal', 'true');
  wrap.setAttribute('aria-label', `New strain: ${displayName(o.record)}`);
  wrap.innerHTML = `
    <div class="reveal-bg"></div>
    ${idx >= 2 ? `<div class="rays ${idx >= 5 ? 'double' : ''}"></div>` : ''}
    <div class="confetti">${confetti}</div>
    <div class="reveal-inner">
      <div class="reveal-stage">
        <div class="reveal-charge"><div class="charge-glow"></div>${POT_SVG}<p class="charge-text">Growing<span>.</span><span>.</span><span>.</span></p></div>
        <div class="reveal-bud">${budSvg(o.info.root, o.info.traits, o.info.mutant)}</div>
      </div>
      <div class="reveal-card">
        <div class="reveal-rarity">${esc(r.name)}${o.info.mutant ? ' <span class="mutant-stamp">Mutant!</span>' : ''}</div>
        <h2 class="reveal-name poster">${esc(displayName(o.record))}</h2>
        <div class="reveal-tags">${tags.join('')}</div>
        <div class="reveal-traits">${o.info.traits.map((t) => traitChip(t)).join('') || '<span class="muted">No traits. Remarkably plain.</span>'}</div>
        ${o.info.effects.length ? `<h3 class="sub">Effects</h3><ul class="effects">${o.info.effects.map((e) => `<li>${esc(e)}</li>`).join('')}</ul>` : ''}
        <p class="reveal-desc">${esc(secret ? secret.description : o.info.description)}</p>
        ${extras.length ? `<ul class="reveal-extras">${extras.join('')}</ul>` : ''}
        <div class="reveal-btns">
          <button class="btn btn-primary" data-r="build">Build on it</button>
          <button class="btn" data-r="fresh">New bud</button>
          <button class="btn btn-ghost" data-r="close">Keep mixing</button>
        </div>
      </div>
    </div>`;
  document.body.appendChild(wrap);
  document.body.classList.add('no-scroll');

  music.duck(charge / 1000 + 2.5);
  sfx.drumroll(charge / 1000);
  let revealed = false;
  const doReveal = () => {
    if (revealed) return;
    revealed = true;
    wrap.classList.remove('charging');
    wrap.classList.add('revealed');
    if (!calm && idx >= 4) document.getElementById('app')?.classList.add(`quake-${Math.min(idx, 6)}`);
    setTimeout(() => document.getElementById('app')?.classList.remove('quake-4', 'quake-5', 'quake-6'), 900);
    sfx.reveal(idx);
    if (o.info.mutant) sfx.mutant();
    if (o.newlyUnlocked.length) setTimeout(sfx.unlock, 900);
    (wrap.querySelector('[data-r="build"]') as HTMLElement).focus({ preventScroll: true });
  };
  const timer = setTimeout(doReveal, charge);

  const close = () => {
    clearTimeout(timer);
    document.removeEventListener('keydown', onKey);
    wrap.classList.add('closing');
    document.body.classList.remove('no-scroll');
    setTimeout(() => wrap.remove(), 200);
  };
  const onKey = (e: KeyboardEvent) => {
    if (e.key === 'Escape') {
      if (!revealed) doReveal();
      else close();
    }
  };
  document.addEventListener('keydown', onKey);
  wrap.addEventListener('click', (e) => {
    if (!revealed) {
      clearTimeout(timer);
      doReveal();
      return;
    }
    const act = (e.target as HTMLElement).closest('[data-r]') as HTMLElement | null;
    if (!act) return;
    sfx.click();
    close();
    if (act.dataset.r === 'build') o.onBuild();
    if (act.dataset.r === 'fresh') o.onFresh();
  });
}
