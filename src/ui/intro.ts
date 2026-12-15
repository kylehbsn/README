// Opening title screen: logo and buds, then "Made by Kyle and Claude"...
// ...until a cartoon hand shoves Claude off the credits.
import { music } from '../music';
import { renderBud } from '../art/bud';
import { reducedMotion } from './dom';
import { sfx } from '../audio';

const BUDS: [string, string[], boolean][] = [
  ['plain', ['volcanic', 'cheesy'], false],
  ['giggle', ['hysterical', 'cosmic'], false],
  ['plain', ['supernova'], false],
  ['sleepy', ['couchlocked', 'lunar'], false],
  ['plain', ['midastouch', 'sparkly'], false],
];

/** Orange sunburst mark for Claude. */
const CLAUDE_MARK = `<svg class="claude-mark" viewBox="0 0 48 48" aria-hidden="true">${Array.from({ length: 12 }, (_, i) => {
  const a = (i * 30 * Math.PI) / 180;
  const long = i % 2 === 0;
  const r1 = 5;
  const r2 = long ? 22 : 17;
  return `<line x1="${(24 + Math.cos(a) * r1).toFixed(1)}" y1="${(24 + Math.sin(a) * r1).toFixed(1)}" x2="${(24 + Math.cos(a) * r2).toFixed(1)}" y2="${(24 + Math.sin(a) * r2).toFixed(1)}"/>`;
}).join('')}</svg>`;

/** Cartoon glove on a sleeve, palm facing right, ready to shove. */
const HAND = `<svg class="intro-hand" viewBox="0 0 260 110" aria-hidden="true">
  <rect x="-10" y="34" width="150" height="44" rx="10" fill="#7a2bbf" stroke="#0b0f0c" stroke-width="5"/>
  <path d="M20 40 v32 M60 40 v32 M100 40 v32" stroke="#5a1a94" stroke-width="5"/>
  <rect x="128" y="28" width="26" height="56" rx="8" fill="#fff" stroke="#0b0f0c" stroke-width="5"/>
  <path d="M136 38 v36 M145 38 v36" stroke="#cfd6dc" stroke-width="3"/>
  <path d="M152 30 q10 -6 30 -4 h44 a10 10 0 0 1 0 20 h-14 a10 10 0 0 1 4 18 h-6 a10 10 0 0 1 2 18 h-8 a9 9 0 0 1 -2 16 h-28 q-14 0 -22 -8 z" fill="#fff" stroke="#0b0f0c" stroke-width="5" stroke-linejoin="round"/>
  <path d="M168 30 q-6 -18 8 -22 q10 -2 12 12 l2 16" fill="#fff" stroke="#0b0f0c" stroke-width="5" stroke-linejoin="round"/>
  <path d="M202 46 h10 M206 64 h4 M200 82 h6" stroke="#0b0f0c" stroke-width="4" stroke-linecap="round"/>
</svg>`;

export function showIntro(onDone?: () => void): void {
  const calm = reducedMotion();
  // Browsers (iOS especially) only allow sound after a tap, so when music is on
  // the intro waits behind a "Tap to start" screen, then plays with the riddim.
  let gated = music.enabled;
  const el = document.createElement('div');
  el.className = `intro ${calm ? 'calm' : ''} ${gated ? 'gated' : ''}`;
  el.setAttribute('role', 'dialog');
  el.setAttribute('aria-label', 'Strain Lab. Made by Kyle.');
  el.innerHTML = `
    <div class="intro-lamps"><i></i><i></i><i></i></div>
    <div class="intro-top">
      <h1 class="intro-title"><span class="t1">Strain</span><span class="t2">Lab</span></h1>
      <p class="intro-tag">Mix it. Grow it. Collect it.</p>
    </div>
    <div class="intro-stage"><div class="intro-buds">${BUDS.map(([r, t, m], i) => `<div class="ib ib-${i}">${renderBud({ root: r, traits: t, mutant: m }, { idPrefix: `intro${i}` })}</div>`).join('')}</div>
    <div class="intro-shelf"></div></div>
    <div class="intro-credits">
      <p class="cr cr-1">Made by:</p>
      <p class="cr cr-2">Kyle</p>
      <div class="cr cr-3"><span class="claude-line">${CLAUDE_MARK}<span>Claude</span></span>${HAND}</div>
    </div>
    <button class="intro-play">Tap to play</button>
    ${gated ? `<button class="intro-gate"><span class="gate-btn">Tap to start</span><small>Sound on for the full effect</small></button>` : ''}`;
  document.body.appendChild(el);
  document.body.classList.add('no-scroll');

  let closed = false;
  const close = () => {
    if (closed) return;
    closed = true;
    sfx.reveal(2);
    music.sync();
    el.classList.add('out');
    document.body.classList.remove('no-scroll');
    setTimeout(() => {
      el.remove();
      onDone?.();
    }, 450);
  };
  const ungate = () => {
    gated = false;
    music.intro();
    el.querySelector('.intro-gate')?.remove();
    el.classList.remove('gated');
    (el.querySelector('.intro-play') as HTMLElement).focus({ preventScroll: true });
  };
  // Tap anywhere to skip or start; keyboard too.
  el.addEventListener('click', (e) => {
    if (gated) {
      e.stopPropagation();
      ungate();
    } else close();
  });
  const onKey = (e: KeyboardEvent) => {
    if (e.key === 'Enter' || e.key === ' ' || e.key === 'Escape') {
      e.preventDefault();
      if (gated) {
        ungate();
        return;
      }
      document.removeEventListener('keydown', onKey);
      close();
    }
  };
  document.addEventListener('keydown', onKey);
  (el.querySelector(gated ? '.intro-gate' : '.intro-play') as HTMLElement).focus({ preventScroll: true });
}
