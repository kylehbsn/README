import { bindEgg } from './ui/egg';
import { music } from './music';
import '@fontsource/titan-one';
import '@fontsource/nunito/600.css';
import '@fontsource/nunito/800.css';
import '@fontsource/nunito/900.css';
import './styles.css';
import { store } from './store';
import { renderLab } from './ui/lab';
import { renderCatalogue, setGoLab } from './ui/catalogue';
import { renderSecrets } from './ui/secrets';
import { renderReactions } from './ui/reactions';
import { openSettings } from './ui/settings';
import { applyMotionClass, $ } from './ui/dom';
import { sfx } from './audio';
import { showIntro } from './ui/intro';
import { startTutorial } from './ui/tutorial';

type Route = 'lab' | 'catalogue' | 'secrets' | 'reactions';
const ROUTES: Record<Route, (el: HTMLElement) => void> = { lab: renderLab, catalogue: renderCatalogue, secrets: renderSecrets, reactions: renderReactions };

const NAV_ICONS: Record<Route, string> = {
  lab: '<svg viewBox="0 0 24 24"><path d="M9 3h6M10 3v6l-5 9a2 2 0 0 0 2 3h10a2 2 0 0 0 2-3l-5-9V3" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linejoin="round"/><path d="M7.5 15h9l1.6 3H5.9z" fill="currentColor"/></svg>',
  catalogue: '<svg viewBox="0 0 24 24"><rect x="3" y="3" width="8" height="8" rx="2" fill="currentColor"/><rect x="13" y="3" width="8" height="8" rx="2" fill="none" stroke="currentColor" stroke-width="2.4"/><rect x="3" y="13" width="8" height="8" rx="2" fill="none" stroke="currentColor" stroke-width="2.4"/><rect x="13" y="13" width="8" height="8" rx="2" fill="currentColor"/></svg>',
  secrets: '<svg viewBox="0 0 24 24"><path d="M12 3a6 6 0 0 0-3 11v3h6v-3a6 6 0 0 0-3-11z" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linejoin="round"/><path d="M10 20h4" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/><text x="12" y="13" text-anchor="middle" font-size="8" font-weight="900" fill="currentColor">?</text></svg>',
  reactions: '<svg viewBox="0 0 24 24"><circle cx="6" cy="8" r="3.5" fill="currentColor"/><circle cx="6" cy="17" r="3.5" fill="none" stroke="currentColor" stroke-width="2.2"/><path d="M10 8l4 4.5M10 17l4-4.5" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/><path d="M19 9l1.2 2.6 2.8.3-2.1 1.9.6 2.8L19 15.2l-2.5 1.4.6-2.8L15 12l2.8-.3z" fill="currentColor"/></svg>',
};
const SOUND_ON = '<svg viewBox="0 0 24 24" width="24" height="24"><path d="M4 9h4l5-4v14l-5-4H4z" fill="currentColor"/><path d="M16 8.5a5 5 0 0 1 0 7M18.5 6a8.5 8.5 0 0 1 0 12" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/></svg>';
const SOUND_OFF = '<svg viewBox="0 0 24 24" width="24" height="24"><path d="M4 9h4l5-4v14l-5-4H4z" fill="currentColor"/><path d="M16 9l6 6M22 9l-6 6" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/></svg>';
const GEAR = '<svg viewBox="0 0 24 24" width="24" height="24"><path d="M12 8.5a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7z" fill="none" stroke="currentColor" stroke-width="2.2"/><path d="M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1M16.6 16.6l2.1 2.1M5.3 18.7l2.1-2.1M16.6 7.4l2.1-2.1" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/></svg>';

let current: Route = 'lab';

function routeFromHash(): Route {
  const h = location.hash.replace('#', '') as Route;
  return h in ROUTES ? h : 'lab';
}

function render(): void {
  current = routeFromHash();
  const view = $('#view');
  ROUTES[current](view);
  document.querySelectorAll<HTMLAnchorElement>('.tabbar a').forEach((a) => {
    const on = a.dataset.route === current;
    a.classList.toggle('active', on);
    if (on) a.setAttribute('aria-current', 'page');
    else a.removeAttribute('aria-current');
  });
  document.body.dataset.route = current;
}

function renderTop(): void {
  const muted = store.save.settings.muted;
  const btn = $('#mute');
  btn.innerHTML = muted ? SOUND_OFF : SOUND_ON;
  btn.setAttribute('aria-label', muted ? 'Unmute sound' : 'Mute sound');
  btn.setAttribute('aria-pressed', String(muted));
}

function boot(): void {
  // Backup: start music on the first tap anywhere (browsers need a gesture).
  document.addEventListener('pointerdown', () => music.sync(), { once: true, capture: true });
  applyMotionClass();
  window.matchMedia?.('(prefers-reduced-motion: reduce)').addEventListener?.('change', applyMotionClass);
  document.querySelectorAll<HTMLAnchorElement>('.tabbar a').forEach((a) => {
    a.querySelector('.nav-ico')!.innerHTML = NAV_ICONS[a.dataset.route as Route];
    a.addEventListener('click', () => sfx.click());
  });
  $('#settings').innerHTML = GEAR;
  bindEgg($('.logo .l2'), () => render());
  renderTop();
  $('#mute').addEventListener('click', () => {
    store.save.settings.muted = !store.save.settings.muted;
    store.persist();
    renderTop();
    sfx.click();
    music.sync();
  });
  $('#settings').addEventListener('click', () => {
    sfx.click();
    openSettings(() => {
      renderTop();
      render();
    });
  });
  setGoLab(() => {
    if (location.hash !== '#lab') location.hash = '#lab';
    else render();
  });
  window.addEventListener('hashchange', () => {
    render();
    window.scrollTo({ top: 0 });
  });
  render();
  showIntro(() => {
    if (!store.save.tutorialDone) startTutorial();
  });
}

boot();
