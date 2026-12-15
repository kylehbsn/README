// Easter egg: hold the LAB logo to find Kyle's hidden Tequila.
// Unlocking always works; the tip link is optional and opens in a new tab.
import { renderBud } from '../art/bud';
import { iconSvg } from '../art/icons';
import { sfx } from '../audio';
import { store } from '../store';
import { openSheet, toast } from './dom';
import { setLabTab } from './lab';

export const EGG_ID = 'tequila';
export const TIP_URL = 'https://settleup.starlingbank.com/kyle-hobson-b52cff?amount=1.00&message=Fund%20this%20epic%20cause';
const HOLD_MS = 900;

/** A cartoon hand clapped over the bud's mouth. */
const HAND = `<svg class="egg-hand" viewBox="0 0 80 70" aria-hidden="true">
  <path d="M10 46 q-4 -20 6 -26 q4 -2 8 2 l2 -12 q2 -8 9 -6 q5 2 4 9 l1 -4 q3 -7 9 -4 q5 3 3 10 l1 -2 q4 -5 8 -1 q4 4 0 12 l-2 8 q6 -6 10 -2 q3 4 -3 11 q-10 12 -22 16 q-18 4 -34 -11z" fill="#ffd2a6" stroke="#1b1b1b" stroke-width="4" stroke-linejoin="round"/>
  <path d="M27 22 l-2 14 M40 14 l-2 20 M52 20 l-3 16" stroke="#1b1b1b" stroke-width="3" stroke-linecap="round" fill="none"/>
</svg>`;

function openEgg(onChange: () => void): void {
  const has = store.save.eggs.includes(EGG_ID);
  sfx.mutant();
  const s = openSheet(
    has ? 'Back again?' : 'Oi!',
    `<div class="egg">
      <div class="egg-art">${renderBud({ root: 'plain', traits: ['tequila', 'explosive'], mutant: false }, { idPrefix: 'egg' })}${HAND}</div>
      <p class="egg-lead">${has ? "You've already got the Tequila." : "You weren't supposed to find this."}</p>
      <p class="egg-text">${has
        ? "It's in the Dodgy tab. Kyle is still accepting quids towards this epic cause, no pressure."
        : "Kyle's hidden a dodgy new ingredient in here. Unlock it, and if you fancy, bung Kyle £1 towards this epic cause. Paying's optional. The unlock isn't."}</p>
      <div class="egg-item">${iconSvg(EGG_ID)}<span><b>Petrol Station Tequila</b><small>Dodgy · adds Tequila</small></span></div>
      <div class="egg-btns">
        <a class="btn btn-primary egg-unlock" href="${TIP_URL}" target="_blank" rel="noopener">${has ? 'Tip Kyle £1' : 'Unlock it!'}</a>
        <button class="btn" data-close>Return</button>
      </div>
      <p class="egg-small">Opens a Starling Bank payment page in a new tab.</p>
    </div>`,
    { className: 'egg-sheet' },
  );
  s.body.querySelector('.egg-unlock')!.addEventListener('click', () => {
    // Unlock whether or not they pay. The link itself opens as normal.
    if (!store.save.eggs.includes(EGG_ID)) {
      store.save.eggs.push(EGG_ID);
      store.persist();
      setLabTab('dodgy');
      sfx.unlock();
      toast('<b>Petrol Station Tequila</b> unlocked in the Dodgy tab.', 'good', 3500);
    }
    s.close();
    onChange();
  });
}

/** Press and hold the element to open the Easter egg. */
export function bindEgg(target: HTMLElement, onChange: () => void): void {
  let timer: number | undefined;
  const cancel = () => {
    window.clearTimeout(timer);
    target.classList.remove('holding');
  };
  target.addEventListener('pointerdown', (e) => {
    if (e.button !== 0) return;
    cancel();
    target.classList.add('holding');
    timer = window.setTimeout(() => {
      target.classList.remove('holding');
      navigator.vibrate?.(30);
      openEgg(onChange);
    }, HOLD_MS);
  });
  for (const ev of ['pointerup', 'pointerleave', 'pointercancel']) target.addEventListener(ev, cancel);
  target.addEventListener('contextmenu', (e) => e.preventDefault());
}
