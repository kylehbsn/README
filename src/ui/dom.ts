// Small DOM helpers: escaping, toasts, bottom sheets and confirm dialogs.
import { store } from '../store';

export const esc = (s: string) => s.replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]!);

export function $(sel: string, root: ParentNode = document): HTMLElement {
  const el = root.querySelector(sel);
  if (!el) throw new Error(`Missing ${sel}`);
  return el as HTMLElement;
}

export function reducedMotion(): boolean {
  const m = store.save.settings.motion;
  if (m === 'reduced') return true;
  if (m === 'full') return false;
  return window.matchMedia?.('(prefers-reduced-motion: reduce)').matches ?? false;
}

export function applyMotionClass(): void {
  document.documentElement.classList.toggle('reduce-motion', reducedMotion());
}

let toastRoot: HTMLElement | null = null;
export function toast(html: string, kind: 'info' | 'good' | 'warn' = 'info', ms = 2600): void {
  if (!toastRoot) {
    toastRoot = document.createElement('div');
    toastRoot.className = 'toasts';
    toastRoot.setAttribute('role', 'status');
    toastRoot.setAttribute('aria-live', 'polite');
    document.body.appendChild(toastRoot);
  }
  const t = document.createElement('div');
  t.className = `toast toast-${kind}`;
  t.innerHTML = html;
  toastRoot.appendChild(t);
  while (toastRoot.children.length > 3) toastRoot.firstElementChild?.remove();
  setTimeout(() => {
    t.classList.add('out');
    setTimeout(() => t.remove(), 300);
  }, ms);
}

export interface Sheet {
  el: HTMLElement;
  body: HTMLElement;
  close: () => void;
}

/** Bottom sheet on phones, centred dialog on desktop. */
export function openSheet(title: string, html: string, opts: { wide?: boolean; onClose?: () => void; className?: string } = {}): Sheet {
  const wrap = document.createElement('div');
  wrap.className = `sheet-wrap ${opts.className ?? ''}`;
  wrap.innerHTML = `<div class="sheet-backdrop" data-close></div>
  <div class="sheet ${opts.wide ? 'wide' : ''}" role="dialog" aria-modal="true" aria-label="${esc(title)}">
    <div class="sheet-head"><h2 class="poster sm">${esc(title)}</h2><button class="icon-btn" data-close aria-label="Close">${CLOSE_SVG}</button></div>
    <div class="sheet-body">${html}</div>
  </div>`;
  document.body.appendChild(wrap);
  const prevFocus = document.activeElement as HTMLElement | null;
  const close = () => {
    wrap.classList.add('closing');
    document.removeEventListener('keydown', onKey);
    setTimeout(() => wrap.remove(), 180);
    opts.onClose?.();
    prevFocus?.focus?.();
  };
  const onKey = (e: KeyboardEvent) => {
    if (e.key === 'Escape') close();
  };
  document.addEventListener('keydown', onKey);
  wrap.addEventListener('click', (e) => {
    if ((e.target as HTMLElement).closest('[data-close]')) close();
  });
  const sheet = wrap.querySelector('.sheet') as HTMLElement;
  requestAnimationFrame(() => (sheet.querySelector('button, input, select') as HTMLElement | null)?.focus({ preventScroll: true }));
  return { el: wrap, body: wrap.querySelector('.sheet-body') as HTMLElement, close };
}

export function confirmDialog(title: string, message: string, yes: string, no = 'Cancel'): Promise<boolean> {
  return new Promise((resolve) => {
    let answered = false;
    const s = openSheet(title, `<p class="confirm-msg">${message}</p><div class="row-btns"><button class="btn" data-no>${esc(no)}</button><button class="btn btn-danger" data-yes>${esc(yes)}</button></div>`, {
      onClose: () => {
        if (!answered) resolve(false);
      },
      className: 'confirm',
    });
    s.body.querySelector('[data-yes]')!.addEventListener('click', () => {
      answered = true;
      resolve(true);
      s.close();
    });
    s.body.querySelector('[data-no]')!.addEventListener('click', () => {
      answered = true;
      resolve(false);
      s.close();
    });
  });
}

export const CLOSE_SVG = `<svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18" stroke="currentColor" stroke-width="3" stroke-linecap="round"/></svg>`;

export function formatDate(ts: number): string {
  return new Date(ts).toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' });
}
