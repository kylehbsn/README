// First-time tutorial: spotlights one thing at a time and walks through a first mix.
// Action steps wait for the player to do the thing; taps elsewhere are blocked so they can't get lost.
import { store } from '../store';
import { sfx } from '../audio';

interface Step {
  /** Element to spotlight (first match wins). Null = centred bubble, no spotlight. */
  target: () => Element | null;
  text: () => string;
  /** Action step: advances when this returns true. Otherwise shows a Next button. */
  done?: () => boolean;
  /** Wait this long before showing the step (lets animations finish). */
  delay?: number;
  /** Hide everything while this is true (e.g. the reveal is open). */
  hideWhile?: () => boolean;
  button?: string;
}

const q = (sel: string) => document.querySelector(sel);
const added = () => store.lab.added;
const ingOrTab = (id: string, tab: string) => () => q(`[data-ing="${id}"]`) ?? q(`[data-tab="${tab}"]`);
const tabOpen = (id: string) => !!q(`[data-ing="${id}"]`);

const STEPS: Step[] = [
  {
    target: () => q('#stage'),
    text: () => '<b>Welcome to the Lab!</b> This is Plain Jane: a bud with no personality whatsoever. Let\'s fix that.',
  },
  {
    target: ingOrTab('gasoline', 'garage'),
    text: () => (tabOpen('gasoline') ? 'Chuck in some <b>Gasoline</b>. Tap it.' : 'Ingredients live in tabs. Open the <b>Garage</b>.'),
    done: () => added().includes('gasoline'),
  },
  {
    target: () => q('#traits'),
    delay: 900,
    text: () => 'Every ingredient adds one <b>trait</b>. Gasoline made it <b>Flammable</b>. Look, it\'s smoking.',
  },
  {
    target: ingOrTab('beans', 'kitchen'),
    text: () => (tabOpen('beans') ? 'Now add <b>Baked Beans</b>. What could go wrong?' : 'Over to the <b>Kitchen</b> tab.'),
    done: () => added().includes('beans'),
  },
  {
    target: () => q('#traits'),
    delay: 1500,
    text: () => '<b>Flammable + Gassy = EXPLOSIVE!</b> Some traits react and fuse into stronger ones. Fusions can chain, so keep experimenting.',
  },
  {
    target: () => q('.slots'),
    text: () => 'Up to <b>4 ingredients</b> per mix. <b>Undo</b> takes one back, and <b>Bong Water</b> washes off the last trait.',
  },
  {
    target: () => q('#grow'),
    text: () => 'Happy with it? Press <b>Grow it!</b>',
    done: () => !!q('.reveal') || store.save.strains.length > 0,
  },
  {
    target: () => null,
    hideWhile: () => !!q('.reveal'),
    delay: 300,
    text: () => 'Your first strain! It\'s saved to the <b>Catalogue</b>. Use any strain as a new base to stack more fusions on top. Forever.',
  },
  {
    target: () => q('.tabbar'),
    text: () => 'Browse your finds in the <b>Catalogue</b>, hunt the 20 hidden <b>Secrets</b>, and track every fusion in <b>Reactions</b>.',
  },
  {
    target: () => q('#grow'),
    text: () => 'Rarer traits make rarer strains, from Common all the way to <b>Godlike</b>. Happy mixing!',
    button: "Let's go",
  },
];

let active = false;

export function tutorialActive(): boolean {
  return active;
}

export function startTutorial(): void {
  if (active) return;
  active = true;
  if (location.hash && location.hash !== '#lab') location.hash = '#lab';
  // Start from a clean Plain Jane so the walkthrough always works.
  store.startFrom('plain');
  window.dispatchEvent(new HashChangeEvent('hashchange'));

  const root = document.createElement('div');
  root.className = 'tut';
  root.innerHTML = `<div class="tut-ring"></div>
    <div class="tut-bubble" role="dialog" aria-live="polite" aria-label="Tutorial">
      <p class="tut-text"></p>
      <div class="tut-row"><span class="tut-count"></span><button class="tut-skip">Skip</button><button class="tut-next btn btn-primary small">Next</button></div>
    </div>`;
  document.body.appendChild(root);
  const ring = root.querySelector('.tut-ring') as HTMLElement;
  const bubble = root.querySelector('.tut-bubble') as HTMLElement;
  const textEl = root.querySelector('.tut-text') as HTMLElement;
  const nextBtn = root.querySelector('.tut-next') as HTMLButtonElement;
  const countEl = root.querySelector('.tut-count') as HTMLElement;

  let i = 0;
  let shownAt = 0;
  let lastText = '';
  let raf = 0;

  const finish = () => {
    active = false;
    cancelAnimationFrame(raf);
    document.removeEventListener('click', guard, true);
    store.save.tutorialDone = true;
    store.persist();
    root.classList.add('out');
    setTimeout(() => root.remove(), 300);
  };

  const go = (n: number) => {
    i = n;
    shownAt = performance.now() + (STEPS[i]?.delay ?? 0);
    lastText = '';
    if (i >= STEPS.length) finish();
  };

  // During action steps, only the spotlighted thing (and the bubble) can be tapped.
  function guard(e: MouseEvent): void {
    const step = STEPS[i];
    if (!step || !step.done || root.classList.contains('hidden')) return;
    const t = e.target as Node;
    if (bubble.contains(t)) return;
    const target = step.target();
    if (target && target.contains(t)) return;
    e.preventDefault();
    e.stopPropagation();
    sfx.error();
    bubble.classList.remove('wiggle');
    void bubble.offsetWidth;
    bubble.classList.add('wiggle');
  }
  document.addEventListener('click', guard, true);

  nextBtn.addEventListener('click', () => {
    sfx.click();
    go(i + 1);
  });
  root.querySelector('.tut-skip')!.addEventListener('click', () => {
    sfx.click();
    finish();
  });

  const tick = () => {
    raf = requestAnimationFrame(tick);
    const step = STEPS[i];
    if (!step) return;
    const waiting = performance.now() < shownAt || step.hideWhile?.();
    root.classList.toggle('hidden', !!waiting);
    if (waiting) {
      if (step.hideWhile?.()) shownAt = performance.now() + (step.delay ?? 0);
      return;
    }
    if (step.done?.()) return go(i + 1);

    const html = step.text();
    if (html !== lastText) {
      lastText = html;
      textEl.innerHTML = html;
      nextBtn.hidden = !!step.done;
      nextBtn.textContent = step.button ?? 'Next';
      countEl.textContent = `${i + 1} / ${STEPS.length}`;
      bubble.classList.remove('pop');
      void bubble.offsetWidth;
      bubble.classList.add('pop');
    }

    const target = step.target();
    const vw = window.innerWidth;
    const vh = window.innerHeight;
    const bw = Math.min(vw - 24, 360);
    bubble.style.width = `${bw}px`;
    if (!target) {
      ring.classList.add('none');
      bubble.style.left = `${(vw - bw) / 2}px`;
      bubble.style.top = `${Math.max(16, vh / 2 - bubble.offsetHeight / 2)}px`;
      bubble.dataset.arrow = 'none';
      return;
    }
    ring.classList.remove('none');
    const r = target.getBoundingClientRect();
    const pad = 6;
    ring.style.left = `${r.left - pad}px`;
    ring.style.top = `${r.top - pad}px`;
    ring.style.width = `${r.width + pad * 2}px`;
    ring.style.height = `${r.height + pad * 2}px`;
    ring.classList.toggle('action', !!step.done);
    const cx = r.left + r.width / 2;
    const left = Math.min(Math.max(12, cx - bw / 2), vw - bw - 12);
    bubble.style.left = `${left}px`;
    bubble.style.setProperty('--ax', `${Math.min(Math.max(20, cx - left), bw - 20)}px`);
    const bh = bubble.offsetHeight;
    const below = r.bottom + 16;
    const above = r.top - bh - 16;
    // Prefer below for things in the top half, above otherwise; keep on screen.
    if ((r.top + r.height / 2 < vh / 2 && below + bh < vh - 8) || above < 8) {
      bubble.style.top = `${Math.min(below, vh - bh - 8)}px`;
      bubble.dataset.arrow = 'up';
    } else {
      bubble.style.top = `${above}px`;
      bubble.dataset.arrow = 'down';
    }
  };
  go(0);
  tick();
}
