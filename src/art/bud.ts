// Procedural cartoon bud, drawn in SVG from its root + traits.
// Shape comes from a hash of the strain, colours and decorations from its traits,
// so two different strains always look clearly different.
import { STARTER_BY_ID } from '../data/buds';
import { trait, type Feature, type Trait } from '../data/traits';
import { makeRng, type Rng } from '../engine/hash';
import { strainKey } from '../engine/mix';
import { darken, lighten, mix, luminance } from './color';

export interface BudSpec {
  root: string;
  traits: readonly string[];
  mutant: boolean;
}

export interface BudOptions {
  /** Prefix for gradient/clip ids. Must be unique per SVG on the page. */
  idPrefix?: string;
  /** Draw as a black silhouette (for unfound secrets). */
  silhouette?: boolean;
  /** Extra class on the <svg>. */
  className?: string;
}

let uidCounter = 0;
const CX = 100;
const OUTLINE_W = 3.2;

interface Lobe { x: number; y: number; r: number; }
interface Ctx {
  rng: Rng;
  id: string;
  body: string;
  body2: string;
  outline: string;
  lobes: Lobe[];
  top: number;
  bottom: number;
  width: number;
}

const f = (n: number) => Math.round(n * 10) / 10;

function lobesFor(rng: Rng): { lobes: Lobe[]; top: number; bottom: number; width: number } {
  const height = rng.range(100, 122);
  const width = rng.range(46, 62);
  const top = 112 - height / 2 - 6;
  const bottom = top + height;
  const lean = rng.range(-8, 8);
  const lobes: Lobe[] = [];
  const count = 8 + rng.int(5);
  for (let i = 0; i < count; i++) {
    const t = (i + rng.range(0.1, 0.9)) / count; // 0 top → 1 bottom
    const profile = Math.sin(Math.PI * (0.18 + t * 0.72)); // fat near the bottom-middle
    const half = width * profile;
    const y = top + 14 + t * (height - 30);
    const x = CX + lean * (1 - t) + rng.range(-0.55, 0.55) * half * 0.8;
    const r = 13 + profile * rng.range(12, 20);
    lobes.push({ x, y, r });
  }
  lobes.push({ x: CX + lean, y: top + 16, r: rng.range(13, 17) }); // tip
  lobes.push({ x: CX - width * 0.45, y: bottom - 34, r: rng.range(20, 26) });
  lobes.push({ x: CX + width * 0.45, y: bottom - 34, r: rng.range(20, 26) });
  lobes.push({ x: CX, y: bottom - 26, r: rng.range(24, 30) });
  lobes.sort((a, b) => a.y - b.y);
  return { lobes, top, bottom, width };
}

function fanLeaf(x: number, y: number, angle: number, size: number, fill: string, stroke: string): string {
  const fingers = [-62, -34, -12, 0, 12, 34, 62];
  const parts = fingers.map((a, i) => {
    const len = size * (i === 3 ? 1 : i === 2 || i === 4 ? 0.85 : i === 1 || i === 5 ? 0.62 : 0.4);
    const w = len * 0.17;
    // A serrated finger along +y (pointing up).
    const pts: string[] = ['0,0'];
    const steps = 6;
    for (let s = 1; s <= steps; s++) pts.push(`${f(w * (1 - s / steps) + (s % 2 ? w * 0.35 : 0))},${f(-len * (s / steps))}`);
    for (let s = steps - 1; s >= 1; s--) pts.push(`${f(-w * (1 - s / steps) - (s % 2 ? w * 0.35 : 0))},${f(-len * (s / steps))}`);
    return `<polygon points="${pts.join(' ')}" transform="rotate(${a})"/>`;
  });
  return `<g transform="translate(${f(x)} ${f(y)}) rotate(${f(angle)})" fill="${fill}" stroke="${stroke}" stroke-width="2.4" stroke-linejoin="round">${parts.join('')}<line x1="0" y1="0" x2="0" y2="${f(size * 0.35)}" stroke-width="3"/></g>`;
}

type Expr = 'happy' | 'sleepy' | 'shocked' | 'cool' | 'angry' | 'dizzy' | 'dead' | 'alien' | 'wink' | 'smug' | 'grin';

const EXPRESSION: Record<string, Expr> = {
  sleepy: 'sleepy', couchlocked: 'sleepy', mellow: 'smug', dreamy: 'sleepy', nirvana: 'sleepy', polite: 'smug', squiffy: 'wink',
  golden: 'cool', bling: 'cool', minted: 'cool', loaded: 'cool', midastouch: 'cool', smooth: 'wink', jackpot: 'cool', lucky: 'wink',
  spicy: 'angry', scorching: 'angry', lairy: 'angry', rowdy: 'angry', feral: 'angry', mouthmelting: 'shocked', passiveaggressive: 'smug', neighbourfromhell: 'angry',
  trippy: 'dizzy', psychedelic: 'dizzy', unhinged: 'dizzy', kaleidoscopic: 'dizzy', hyperchromatic: 'dizzy', void: 'dizzy', prismatic: 'dizzy',
  cursed: 'dead', undead: 'dead', haunted: 'shocked', spooky: 'shocked', biohazard: 'dead', toxic: 'dead', ghoststory: 'shocked',
  alien: 'alien', hivemind: 'alien', psychic: 'alien', omniscient: 'alien', eldritch: 'alien', eldergod: 'alien',
  explosive: 'shocked', volcanic: 'shocked', meltdown: 'shocked', supernova: 'shocked', charged: 'grin', megavolt: 'shocked',
  giggly: 'grin', hysterical: 'grin', hyper: 'grin', speedy: 'grin', turbo: 'grin', jittery: 'shocked', bankholiday: 'grin',
  robotic: 'cool', cyborg: 'cool', singularity: 'cool', ascended: 'sleepy', enlightened: 'sleepy',
};

function face(expr: Expr, y: number, ink: string, mouthFill: string): string {
  const L = CX - 16, R = CX + 16, ey = y, my = y + 19;
  const eye = (x: number) => `<ellipse cx="${x}" cy="${ey}" rx="7.5" ry="9" fill="#fff" stroke="${ink}" stroke-width="2.6"/><circle cx="${x + 1}" cy="${ey + 1.5}" r="4.3" fill="${ink}"/><circle cx="${x + 2.6}" cy="${ey - 1}" r="1.6" fill="#fff"/>`;
  const closed = (x: number) => `<path d="M${x - 6} ${ey} q6 5 12 0" fill="none" stroke="${ink}" stroke-width="3" stroke-linecap="round"/>`;
  const smile = `<path d="M${CX - 9} ${my - 2} q9 9 18 0" fill="none" stroke="${ink}" stroke-width="3" stroke-linecap="round"/>`;
  const grin = `<path d="M${CX - 11} ${my - 3} q11 14 22 0 z" fill="${mouthFill}" stroke="${ink}" stroke-width="2.6" stroke-linejoin="round"/>`;
  switch (expr) {
    case 'sleepy':
      return `${closed(L)}${closed(R)}<path d="M${CX - 5} ${my} q5 3 10 0" fill="none" stroke="${ink}" stroke-width="2.6" stroke-linecap="round"/><text x="${R + 14}" y="${ey - 12}" font-size="12" font-weight="900" fill="${ink}" font-family="sans-serif">z</text>`;
    case 'shocked':
      return `${eye(L)}${eye(R)}<ellipse cx="${CX}" cy="${my + 1}" rx="5.5" ry="7" fill="${mouthFill}" stroke="${ink}" stroke-width="2.6"/>`;
    case 'cool':
      return `<path d="M${L - 10} ${ey - 5} h40 v4 q-2 10 -12 9 q-7 0 -8 -8 h-0 q-1 8 -8 8 q-10 1 -12 -9 z" fill="#111" stroke="${ink}" stroke-width="2"/><path d="M${L - 4} ${ey - 2} l5 0" stroke="#fff" stroke-width="2" opacity=".7"/>${smile}`;
    case 'angry':
      return `${eye(L)}${eye(R)}<path d="M${L - 8} ${ey - 11} l14 5 M${R + 8} ${ey - 11} l-14 5" stroke="${ink}" stroke-width="3.4" stroke-linecap="round"/><path d="M${CX - 9} ${my + 3} q9 -7 18 0" fill="none" stroke="${ink}" stroke-width="3" stroke-linecap="round"/>`;
    case 'dizzy': {
      const sp = (x: number) => `<path d="M${x} ${ey} m-1 0 a1.5 1.5 0 1 1 3 0 a3 3 0 1 1 -6 0 a4.5 4.5 0 1 1 9 0" fill="#fff" stroke="${ink}" stroke-width="2.2"/>`;
      return `${sp(L)}${sp(R)}<path d="M${CX - 10} ${my} q5 -5 10 0 q5 5 10 0" fill="none" stroke="${ink}" stroke-width="2.8" stroke-linecap="round"/>`;
    }
    case 'dead': {
      const x = (cx: number) => `<path d="M${cx - 5} ${ey - 5} l10 10 M${cx + 5} ${ey - 5} l-10 10" stroke="${ink}" stroke-width="3.2" stroke-linecap="round"/>`;
      return `${x(L)}${x(R)}<path d="M${CX - 8} ${my} h16" stroke="${ink}" stroke-width="3" stroke-linecap="round"/><path d="M${CX + 2} ${my} q2 7 6 2" fill="#ff7ab8" stroke="${ink}" stroke-width="2"/>`;
    }
    case 'alien':
      return `${eye(L - 2)}${eye(R + 2)}<ellipse cx="${CX}" cy="${ey - 14}" rx="6" ry="7.5" fill="#fff" stroke="${ink}" stroke-width="2.4"/><circle cx="${CX}" cy="${ey - 13}" r="3.4" fill="#d02bff"/>${smile}`;
    case 'wink':
      return `${eye(L)}${closed(R)}${smile}`;
    case 'smug':
      return `<path d="M${L - 6} ${ey + 1} h12" stroke="${ink}" stroke-width="3" stroke-linecap="round"/><path d="M${R - 6} ${ey + 1} h12" stroke="${ink}" stroke-width="3" stroke-linecap="round"/><path d="M${CX - 8} ${my} q10 5 16 -3" fill="none" stroke="${ink}" stroke-width="3" stroke-linecap="round"/>`;
    case 'grin':
      return `${eye(L)}${eye(R)}${grin}`;
    default:
      return `${eye(L)}${eye(R)}${smile}`;
  }
}

// ───────── Feature layers ─────────
// Each returns [behind, onBody (clipped to bud), front].
type Layers = [string, string, string];
type Drawer = (c: Ctx, color: string) => Layers;

const star4 = (x: number, y: number, s: number, fill: string, cls = '') =>
  `<path class="${cls}" d="M${f(x)} ${f(y - s)} Q${f(x + s * 0.18)} ${f(y - s * 0.18)} ${f(x + s)} ${f(y)} Q${f(x + s * 0.18)} ${f(y + s * 0.18)} ${f(x)} ${f(y + s)} Q${f(x - s * 0.18)} ${f(y + s * 0.18)} ${f(x - s)} ${f(y)} Q${f(x - s * 0.18)} ${f(y - s * 0.18)} ${f(x)} ${f(y - s)}Z" fill="${fill}" stroke="#1b1b1b" stroke-width="1.6" stroke-linejoin="round"/>`;

const around = (c: Ctx, n: number, rx: number, ry: number, cy = 112) =>
  Array.from({ length: n }, (_, i) => {
    const a = (i / n) * Math.PI * 2 + c.rng.range(-0.3, 0.3);
    return { x: CX + Math.cos(a) * rx * c.rng.range(0.9, 1.1), y: cy + Math.sin(a) * ry * c.rng.range(0.9, 1.1) };
  });

const onBodyPoints = (c: Ctx, n: number) =>
  Array.from({ length: n }, () => {
    const l = c.rng.pick(c.lobes);
    const a = c.rng.range(0, Math.PI * 2);
    const d = c.rng.range(0, l.r * 0.8);
    return { x: l.x + Math.cos(a) * d, y: l.y + Math.sin(a) * d };
  });

const DRAW: Record<Feature, Drawer> = {
  flames: (c, col) => {
    const flames = [-1, -0.55, 0, 0.55, 1].map((k, i) => {
      const x = CX + k * c.width * 0.9;
      const base = c.top + 50 + Math.abs(k) * 30;
      const h = 46 + c.rng.range(0, 22) - Math.abs(k) * 10;
      return `<path class="fx-flicker" style="animation-delay:${i * 0.13}s" d="M${f(x - 16)} ${f(base)} Q${f(x - 20)} ${f(base - h * 0.5)} ${f(x)} ${f(base - h)} Q${f(x + 3)} ${f(base - h * 0.55)} ${f(x + 14)} ${f(base - h * 0.62)} Q${f(x + 22)} ${f(base - h * 0.3)} ${f(x + 16)} ${f(base)} Z" fill="${mix(col, '#ff3300', 0.3)}" stroke="#1b1b1b" stroke-width="2.4" stroke-linejoin="round"/><path class="fx-flicker" d="M${f(x - 7)} ${f(base)} Q${f(x - 8)} ${f(base - h * 0.35)} ${f(x)} ${f(base - h * 0.6)} Q${f(x + 9)} ${f(base - h * 0.3)} ${f(x + 7)} ${f(base)} Z" fill="#ffe14d"/>`;
    });
    return [flames.join(''), '', ''];
  },
  ice: (c) => {
    const shards = [-0.7, -0.25, 0.2, 0.65].map((k) => {
      const x = CX + k * c.width;
      const y = c.top + 26 + Math.abs(k) * 26;
      const h = c.rng.range(16, 28);
      return `<path d="M${f(x - 7)} ${f(y + 6)} L${f(x)} ${f(y - h)} L${f(x + 7)} ${f(y + 6)} Z" fill="#dff7ff" stroke="#1b1b1b" stroke-width="2.2" stroke-linejoin="round"/><path d="M${f(x)} ${f(y - h + 4)} L${f(x + 2)} ${f(y + 2)}" stroke="#fff" stroke-width="2"/>`;
    });
    const icicles = [-0.5, -0.15, 0.2, 0.5].map((k) => {
      const x = CX + k * c.width * 1.2;
      const y = c.bottom - 22 - Math.abs(k) * 10;
      return `<path d="M${f(x - 6)} ${f(y)} L${f(x)} ${f(y + c.rng.range(14, 24))} L${f(x + 6)} ${f(y)} Z" fill="#bff0ff" stroke="#1b1b1b" stroke-width="2" stroke-linejoin="round"/>`;
    });
    return ['', `<rect x="0" y="${f(c.top)}" width="200" height="38" fill="#e6fbff" opacity=".55"/>`, shards.join('') + icicles.join('')];
  },
  drips: (c, col) => {
    const d = [-0.55, -0.2, 0.15, 0.5].map((k, i) => {
      const x = CX + k * c.width * 1.1 + c.rng.range(-4, 4);
      const y = c.bottom - 30 - Math.abs(k) * 8;
      const len = c.rng.range(16, 34);
      return `<path class="fx-drip" style="animation-delay:${i * 0.4}s" d="M${f(x - 6)} ${f(y)} Q${f(x - 2)} ${f(y + len * 0.5)} ${f(x - 5)} ${f(y + len)} A5.5 5.5 0 1 0 ${f(x + 5)} ${f(y + len)} Q${f(x + 2)} ${f(y + len * 0.5)} ${f(x + 6)} ${f(y)} Z" fill="${col}" stroke="#1b1b1b" stroke-width="2.2" stroke-linejoin="round"/><circle cx="${f(x - 1.5)}" cy="${f(y + len - 1)}" r="1.6" fill="#fff" opacity=".6"/>`;
    });
    const blobs = [-0.4, 0, 0.4].map((k) => `<ellipse cx="${f(CX + k * c.width)}" cy="${f(c.top + 40 + c.rng.range(0, 30))}" rx="${f(c.rng.range(9, 14))}" ry="7" fill="${col}" opacity=".9"/>`);
    return ['', blobs.join(''), d.join('')];
  },
  sparks: (c) => {
    const s = around(c, 6, 82, 76).map((p, i) => `<path class="fx-blink" style="animation-delay:${i * 0.17}s" d="M${f(p.x - 6)} ${f(p.y - 8)} l8 6 l-4 2 l8 7" fill="none" stroke="#ffe600" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/>`);
    return ['', '', s.join('')];
  },
  moons: (_c) => {
    const moons = [0, 1, 2].map((i) => {
      const r = 8 + i * 2;
      const rx = 84 - i * 6;
      return `<g class="fx-orbit" style="animation-duration:${7 + i * 3}s;animation-delay:-${i * 2}s"><g transform="translate(${CX + rx} 112)"><circle r="${r}" fill="#e9e9f5" stroke="#1b1b1b" stroke-width="2.2"/><circle cx="${-r * 0.3}" cy="${-r * 0.2}" r="${r * 0.28}" fill="#c4c4d6"/><circle cx="${r * 0.35}" cy="${r * 0.35}" r="${r * 0.18}" fill="#c4c4d6"/></g></g>`;
    });
    return [`<ellipse cx="${CX}" cy="112" rx="84" ry="22" fill="none" stroke="#fff" stroke-opacity=".25" stroke-width="1.5" stroke-dasharray="4 6" transform="rotate(-12 100 112)"/>`, '', moons.join('')];
  },
  eyes: (c, col) => {
    const e = onBodyPoints(c, 4).map((p, i) => {
      const r = c.rng.range(5, 8);
      return `<g class="fx-blink-eye" style="animation-delay:${i * 0.7}s;transform-origin:${f(p.x)}px ${f(p.y)}px"><circle cx="${f(p.x)}" cy="${f(p.y)}" r="${f(r)}" fill="#fff" stroke="#1b1b1b" stroke-width="2"/><circle cx="${f(p.x + 1)}" cy="${f(p.y)}" r="${f(r * 0.55)}" fill="${col}"/><circle cx="${f(p.x + 1)}" cy="${f(p.y)}" r="${f(r * 0.25)}" fill="#111"/></g>`;
    });
    return ['', '', e.join('')];
  },
  gold: (c) => {
    const flecks = onBodyPoints(c, 9).map((p) => `<path d="M${f(p.x)} ${f(p.y - 6)} l6 4 l-2 7 l-8 -1 l-1 -7 z" fill="url(#${c.id}-gold)" stroke="#8a6500" stroke-width="1"/>`);
    const shine = around(c, 4, 62, 66).map((p, i) => star4(p.x, p.y, 6, '#fff7c2', `fx-twinkle d${i}`));
    return ['', flecks.join(''), shine.join('')];
  },
  bubbles: (c, col) => {
    const b = Array.from({ length: 7 }, (_, i) => {
      const x = CX + c.rng.range(-70, 70);
      const y = c.rng.range(40, 170);
      const r = c.rng.range(4, 9);
      return `<circle class="fx-rise" style="animation-delay:${f(i * 0.5)}s" cx="${f(x)}" cy="${f(y)}" r="${f(r)}" fill="${lighten(col, 0.5)}" fill-opacity=".5" stroke="#1b1b1b" stroke-width="1.6"/>`;
    });
    return ['', '', b.join('')];
  },
  stink: (c, col) => {
    const s = [-26, 0, 26].map((dx, i) => `<path class="fx-rise-slow" style="animation-delay:${i * 0.6}s" d="M${CX + dx} ${f(c.top + 4)} q-8 -10 0 -20 q8 -10 0 -20" fill="none" stroke="${mix(col, '#7a9a10', 0.6)}" stroke-width="4" stroke-linecap="round"/>`);
    return ['', '', s.join('')];
  },
  stars: (c, col) => ['', '', around(c, 6, 86, 80).map((p, i) => star4(p.x, p.y, c.rng.range(6, 10), lighten(col, 0.3), `fx-twinkle d${i % 4}`)).join('')],
  smoke: (c, col) => {
    const s = [0, 1, 2].map((i) => `<g class="fx-rise-slow" style="animation-delay:${i * 0.9}s"><circle cx="${f(CX + (i - 1) * 22)}" cy="${f(c.top - 2 - i * 6)}" r="${10 + i * 3}" fill="${mix(col, '#bbbbbb', 0.6)}" fill-opacity=".75" stroke="#1b1b1b" stroke-width="2"/></g>`);
    return [s.join(''), '', ''];
  },
  speed: (_c) => {
    const l = [0, 1, 2, 3].map((i) => `<path class="fx-dash" d="M${f(18 + i * 4)} ${f(72 + i * 22)} h${f(28 - i * 3)}" stroke="#fff" stroke-width="4" stroke-linecap="round"/>`);
    return [l.join(''), '', ''];
  },
  spots: (c, col) => ['', onBodyPoints(c, 8).map((p) => `<circle cx="${f(p.x)}" cy="${f(p.y)}" r="${f(c.rng.range(3.5, 7))}" fill="${col}" stroke="#1b1b1b" stroke-width="1.4" opacity=".95"/>`).join(''), ''],
  rainbow: (c) => {
    const cols = ['#ff3b3b', '#ff9f1c', '#ffe14d', '#3ddc84', '#3aa0ff', '#a55cff'];
    const arcs = cols.map((col, i) => `<path d="M${18 + i * 6} ${f(c.top + 70)} A${82 - i * 6} ${82 - i * 6} 0 0 1 ${182 - i * 6} ${f(c.top + 70)}" fill="none" stroke="${col}" stroke-width="6"/>`);
    return [`<g class="fx-pulse">${arcs.join('')}</g>`, '', ''];
  },
  ghosts: (_c) => {
    const g = [[-1, 0], [1, 1]].map(([side, i]) => {
      const x = CX + side * 68;
      const y = 70 + i * 40;
      return `<g class="fx-float" style="animation-delay:${i * 0.8}s"><path d="M${x - 12} ${y + 14} v-12 a12 12 0 0 1 24 0 v12 l-4 -4 l-4 4 l-4 -4 l-4 4 l-4 -4 z" fill="#f4f7ff" fill-opacity=".92" stroke="#1b1b1b" stroke-width="2"/><circle cx="${x - 4}" cy="${y}" r="2" fill="#1b1b1b"/><circle cx="${x + 4}" cy="${y}" r="2" fill="#1b1b1b"/></g>`;
    });
    return ['', '', g.join('')];
  },
  lightning: (c) => {
    const b = [-1, 1].map((side, i) => {
      const x = CX + side * 70;
      return `<path class="fx-flash" style="animation-delay:${i * 0.5}s" d="M${x} ${f(c.top + 6)} l${-side * 10} 24 h12 l${-side * 12} 28 l${side * 26} -34 h-12 l${side * 8} -18 z" fill="#ffe94d" stroke="#1b1b1b" stroke-width="2.2" stroke-linejoin="round"/>`;
    });
    return [b.join(''), '', ''];
  },
  hearts: (c, col) => ['', '', around(c, 4, 80, 70, 100).map((p, i) => `<path class="fx-float" style="animation-delay:${i * 0.4}s" d="M${f(p.x)} ${f(p.y + 6)} l-8 -8 a4.5 4.5 0 0 1 8 -5 a4.5 4.5 0 0 1 8 5 z" fill="${col}" stroke="#1b1b1b" stroke-width="1.8"/>`).join('')],
  scales: (c, col) => {
    const out: string[] = [];
    for (let y = c.top + 40; y < c.bottom; y += 12) {
      for (let x = 30 + ((y / 12) % 2) * 8; x < 175; x += 16) out.push(`<path d="M${f(x - 8)} ${f(y)} a8 8 0 0 0 16 0" fill="${col}" fill-opacity=".55" stroke="#1b1b1b" stroke-opacity=".5" stroke-width="1.4"/>`);
    }
    return ['', out.join(''), ''];
  },
  fur: (c, col) => {
    const tufts = c.lobes.filter((_, i) => i % 2 === 0).map((l) => {
      const a = c.rng.range(Math.PI * 0.9, Math.PI * 2.1);
      const x = l.x + Math.cos(a) * l.r;
      const y = l.y + Math.sin(a) * l.r;
      return `<path d="M${f(x)} ${f(y)} l${f(Math.cos(a) * 9 - 3)} ${f(Math.sin(a) * 9)} M${f(x)} ${f(y)} l${f(Math.cos(a) * 10)} ${f(Math.sin(a) * 10 - 3)} M${f(x)} ${f(y)} l${f(Math.cos(a) * 8 + 3)} ${f(Math.sin(a) * 8 + 2)}" stroke="${col}" stroke-width="3" stroke-linecap="round"/>`;
    });
    return ['', '', tufts.join('')];
  },
  halo: (c) => [`<circle cx="${CX}" cy="${f(c.top + 50)}" r="70" fill="url(#${c.id}-halo)"/>`, '', `<ellipse class="fx-float" cx="${CX}" cy="${f(c.top - 4)}" rx="28" ry="8" fill="none" stroke="#ffe680" stroke-width="6"/><ellipse class="fx-float" cx="${CX}" cy="${f(c.top - 4)}" rx="28" ry="8" fill="none" stroke="#1b1b1b" stroke-width="1.4"/>`],
  tentacles: (c, col) => {
    const t = [-1, -0.35, 0.35, 1].map((k, i) => {
      const x = CX + k * c.width * 0.8;
      const y = c.bottom - 18;
      const dir = k < 0 ? -1 : 1;
      return `<path class="fx-wiggle" style="animation-delay:${i * 0.3}s;transform-origin:${f(x)}px ${f(y)}px" d="M${f(x - 7)} ${f(y)} q${dir * 10} 20 ${dir * 22} 22 q${dir * 10} 0 ${dir * 8} -10 q-${dir * 6} 2 -${dir * 6} 6 q-${dir * 14} -2 -${dir * 10} -18 z" fill="${col}" stroke="#1b1b1b" stroke-width="2.2" stroke-linejoin="round"/>`;
    });
    return [t.join(''), '', ''];
  },
  gears: (_c) => {
    const gear = (x: number, y: number, r: number, cls: string) => {
      const teeth = Array.from({ length: 8 }, (_, i) => `<rect x="${-3.5}" y="${-r - 5}" width="7" height="8" transform="rotate(${i * 45})"/>`).join('');
      return `<g transform="translate(${x} ${y})"><g class="${cls}" fill="#b7c2cf" stroke="#1b1b1b" stroke-width="2">${teeth}<circle r="${r}"/><circle r="${r * 0.38}" fill="#5b6672"/></g></g>`;
    };
    return ['', '', gear(CX + 62, 70, 11, 'fx-spin') + gear(CX - 64, 150, 9, 'fx-spin-rev')];
  },
  crown: (c) => ['', '', `<g transform="translate(${CX} ${f(c.top + 2)})"><path d="M-22 6 L-24 -16 L-11 -4 L0 -22 L11 -4 L24 -16 L22 6 Z" fill="url(#${c.id}-gold)" stroke="#1b1b1b" stroke-width="2.6" stroke-linejoin="round"/><circle cx="0" cy="-2" r="3.5" fill="#ff3d7f" stroke="#1b1b1b" stroke-width="1.5"/><circle cx="-13" cy="1" r="2.5" fill="#38c8ff"/><circle cx="13" cy="1" r="2.5" fill="#7dff6a"/></g>`],
  clouds: (c, col) => {
    const cloud = (x: number, y: number, s: number) => `<g class="fx-float" transform="translate(${f(x)} ${f(y)}) scale(${s})"><path d="M-20 8 a10 10 0 0 1 4 -18 a13 13 0 0 1 24 -2 a10 10 0 0 1 12 20 z" fill="${lighten(col, 0.6)}" stroke="#1b1b1b" stroke-width="2.2"/></g>`;
    return [cloud(CX - 64, c.bottom - 24, 1.1) + cloud(CX + 66, c.bottom - 36, 0.9), '', ''];
  },
  swirl: (c, col) => {
    const p = c.rng.pick(c.lobes.slice(-4));
    let d = `M${f(p.x)} ${f(p.y)}`;
    for (let i = 0; i < 26; i++) {
      const a = i * 0.55;
      const r = i * 0.85;
      d += ` L${f(p.x + Math.cos(a) * r)} ${f(p.y + Math.sin(a) * r)}`;
    }
    return ['', `<path class="fx-spin" style="transform-origin:${f(p.x)}px ${f(p.y)}px" d="${d}" fill="none" stroke="${luminance(col) < 0.25 ? '#c04bff' : darken(col, 0.3)}" stroke-width="3.2" stroke-linecap="round"/>`, ''];
  },
  glow: (c) => [`<circle class="fx-pulse" cx="${CX}" cy="112" r="96" fill="url(#${c.id}-glow)"/>`, '', ''],
  cracks: (c) => ['', [0, 1, 2].map(() => {
    const p = c.rng.pick(c.lobes);
    return `<path d="M${f(p.x - 10)} ${f(p.y - 8)} l6 6 l-3 5 l8 4 l2 6" fill="none" stroke="#1b1b1b" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" opacity=".7"/>`;
  }).join(''), ''],
  holes: (c, col) => ['', onBodyPoints(c, 7).map((p) => `<ellipse cx="${f(p.x)}" cy="${f(p.y)}" rx="${f(c.rng.range(4, 7))}" ry="${f(c.rng.range(3.5, 6))}" fill="${darken(mix(c.body, col, 0.5), 0.3)}" stroke="#1b1b1b" stroke-opacity=".5" stroke-width="1.2"/>`).join(''), ''],
  coins: (c) => ['', '', around(c, 5, 80, 74).map((p, i) => `<g class="fx-float" style="animation-delay:${i * 0.3}s"><ellipse cx="${f(p.x)}" cy="${f(p.y)}" rx="8" ry="8" fill="url(#${c.id}-gold)" stroke="#1b1b1b" stroke-width="2"/><text x="${f(p.x)}" y="${f(p.y + 4)}" font-size="10" text-anchor="middle" font-weight="900" fill="#8a6500" font-family="sans-serif">£</text></g>`).join('')],
  clock: (c) => {
    const x = CX + 64, y = c.top + 18;
    return ['', '', `<g><circle cx="${x}" cy="${f(y)}" r="14" fill="#f8fff6" stroke="#1b1b1b" stroke-width="2.4"/><g class="fx-spin" style="transform-origin:${x}px ${f(y)}px"><path d="M${x} ${f(y)} v-10" stroke="#1b1b1b" stroke-width="2.4" stroke-linecap="round"/></g><path d="M${x} ${f(y)} h7" stroke="#1b1b1b" stroke-width="2.4" stroke-linecap="round"/></g>`];
  },
  skulls: (c) => ['', '', around(c, 3, 80, 70, 100).map((p, i) => `<g class="fx-float" style="animation-delay:${i * 0.5}s" transform="translate(${f(p.x)} ${f(p.y)})"><path d="M-8 2 a8 8 0 1 1 16 0 v4 h-3 v3 h-10 v-3 h-3 z" fill="#f2efe6" stroke="#1b1b1b" stroke-width="1.8"/><circle cx="-3" cy="0" r="2.2" fill="#1b1b1b"/><circle cx="3" cy="0" r="2.2" fill="#1b1b1b"/></g>`).join('')],
  waves: (_c, col) => {
    const w = [-1, 1].map((side) => [0, 1, 2].map((i) => `<path class="fx-pulse" style="animation-delay:${i * 0.2}s" d="M${CX + side * (66 + i * 9)} 90 q${side * 8} 20 0 40" fill="none" stroke="${col}" stroke-width="3.5" stroke-linecap="round"/>`).join('')).join('');
    return ['', '', w];
  },
  lava: (c) => {
    const streams = [-0.78, 0.8].map((k) => {
      const x = CX + k * c.width;
      const w = c.rng.range(6, 12);
      const d = `M${f(x)} ${f(c.top + 26)} q${f(w)} 14 0 28 q${f(-w)} 14 0 28 q${f(w)} 14 0 28`;
      return `<path d="${d}" fill="none" stroke="#1b1b1b" stroke-width="10" stroke-linecap="round" opacity=".5"/><path d="${d}" fill="none" stroke="#ff5a00" stroke-width="7" stroke-linecap="round"/><path d="${d}" fill="none" stroke="#ffd34d" stroke-width="2.5" stroke-linecap="round"/>`;
    });
    return [`<circle class="fx-pulse" cx="${CX}" cy="112" r="90" fill="url(#${c.id}-lava)"/>`, streams.join(''), ''];
  },
  shake: (_c) => ['', '', [-1, 1].map((s) => `<path d="M${CX + s * 70} 80 q${s * 6} 6 0 12 q${-s * 6} 6 0 12 M${CX + s * 78} 92 q${s * 5} 6 0 12" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" opacity=".8"/>`).join('')],
  horn: (c) => ['', '', `<g transform="translate(${CX} ${f(c.top + 10)})"><path d="M-9 4 L0 -36 L9 4 Z" fill="url(#${c.id}-horn)" stroke="#1b1b1b" stroke-width="2.4" stroke-linejoin="round"/><path d="M-6 -4 l12 -5 M-4 -14 l9 -4 M-2 -24 l5 -3" stroke="#1b1b1b" stroke-width="1.6"/></g>`],
  clovers: (c) => ['', '', around(c, 3, 78, 70, 104).map((p) => {
    const leaf = (r: number) => `<circle cx="${f(p.x + Math.cos(r) * 5)}" cy="${f(p.y + Math.sin(r) * 5)}" r="5" fill="#2ecc71" stroke="#1b1b1b" stroke-width="1.6"/>`;
    return `<g class="fx-float">${[0, 1.57, 3.14, 4.71].map(leaf).join('')}<path d="M${f(p.x)} ${f(p.y)} l3 10" stroke="#1b6b3a" stroke-width="2.4"/></g>`;
  }).join('')],
  blast: (_c, col) => {
    const pts: string[] = [];
    for (let i = 0; i < 24; i++) {
      const a = (i / 24) * Math.PI * 2;
      const r = i % 2 ? 66 : 96;
      pts.push(`${f(CX + Math.cos(a) * r)},${f(112 + Math.sin(a) * r)}`);
    }
    return [`<polygon class="fx-pulse" points="${pts.join(' ')}" fill="${col}" stroke="#1b1b1b" stroke-width="3" stroke-linejoin="round"/>`, '', ''];
  },
  snow: (c) => ['', '', Array.from({ length: 8 }, (_, i) => {
    const x = c.rng.range(20, 180), y = c.rng.range(30, 180);
    return `<g class="fx-fall" style="animation-delay:${f(i * 0.4)}s" stroke="#fff" stroke-width="2" stroke-linecap="round"><path d="M${f(x - 5)} ${f(y)} h10 M${f(x)} ${f(y - 5)} v10 M${f(x - 3.5)} ${f(y - 3.5)} l7 7 M${f(x + 3.5)} ${f(y - 3.5)} l-7 7"/></g>`;
  }).join('')],
  leaves: (c, col) => [[-1, 1].map((s) => fanLeaf(CX + s * 30, c.bottom - 20, s * 70, 40, mix(col, '#1f6e45', 0.3), '#1b1b1b')).join(''), '', ''],
  stripes: (c, col) => ['', [0, 1, 2, 3].map((i) => `<path d="M20 ${f(c.top + 40 + i * 22)} q40 ${i % 2 ? -14 : 14} 80 0 t80 0" fill="none" stroke="${col}" stroke-width="5" stroke-linecap="round" opacity=".85"/>`).join(''), ''],
};

function defs(c: Ctx, mutant: boolean, glowCol: string): string {
  return `<defs>
<clipPath id="${c.id}-clip">${c.lobes.map((l) => `<circle cx="${f(l.x)}" cy="${f(l.y)}" r="${f(l.r)}"/>`).join('')}</clipPath>
<radialGradient id="${c.id}-lobe" cx="35%" cy="30%" r="75%"><stop offset="0" stop-color="${lighten(c.body, 0.28)}"/><stop offset=".55" stop-color="${c.body}"/><stop offset="1" stop-color="${darken(c.body, 0.25)}"/></radialGradient>
<radialGradient id="${c.id}-lobe2" cx="35%" cy="30%" r="75%"><stop offset="0" stop-color="${lighten(c.body2, 0.22)}"/><stop offset=".6" stop-color="${c.body2}"/><stop offset="1" stop-color="${darken(c.body2, 0.3)}"/></radialGradient>
<linearGradient id="${c.id}-gold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fff3a6"/><stop offset=".45" stop-color="#ffcc33"/><stop offset="1" stop-color="#c98a00"/></linearGradient>
<linearGradient id="${c.id}-horn" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#ffb3f0"/><stop offset=".5" stop-color="#b3f0ff"/><stop offset="1" stop-color="#fff6b3"/></linearGradient>
<radialGradient id="${c.id}-halo"><stop offset="0" stop-color="#fff6c2" stop-opacity=".9"/><stop offset="1" stop-color="#fff6c2" stop-opacity="0"/></radialGradient>
<radialGradient id="${c.id}-glow"><stop offset="0" stop-color="${glowCol}" stop-opacity=".85"/><stop offset=".6" stop-color="${glowCol}" stop-opacity=".25"/><stop offset="1" stop-color="${glowCol}" stop-opacity="0"/></radialGradient>
<radialGradient id="${c.id}-aura"><stop offset=".3" stop-color="${glowCol}" stop-opacity=".7"/><stop offset="1" stop-color="${glowCol}" stop-opacity="0"/></radialGradient>
<radialGradient id="${c.id}-lava"><stop offset="0" stop-color="#ff6a00" stop-opacity=".8"/><stop offset="1" stop-color="#ff2a00" stop-opacity="0"/></radialGradient>
${mutant ? `<linearGradient id="${c.id}-holo" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ff00d4"/><stop offset=".25" stop-color="#00e5ff"/><stop offset=".5" stop-color="#d4ff00"/><stop offset=".75" stop-color="#ff7b00"/><stop offset="1" stop-color="#a55cff"/></linearGradient>` : ''}
</defs>`;
}

export function renderBud(spec: BudSpec, opts: BudOptions = {}): string {
  const key = strainKey(spec.root, spec.traits);
  const rng = makeRng(`bud:${key}`);
  const id = opts.idPrefix ?? `b${++uidCounter}`;
  const palette = STARTER_BY_ID[spec.root]?.palette ?? STARTER_BY_ID.plain.palette;
  const sorted: Trait[] = spec.traits.map(trait).sort((a, b) => b.tier - a.tier || a.id.localeCompare(b.id));
  const shape = lobesFor(rng);
  const c1 = sorted[0]?.color;
  const c2 = sorted[1]?.color ?? c1;
  const c3 = sorted[2]?.color;
  const body = c1 ? mix(palette.leaf, c1, 0.6) : palette.leaf;
  const body2 = c2 ? mix(palette.leaf, c2, 0.5) : darken(palette.leaf, 0.08);
  const leafCol = c2 ? mix(palette.dark, c2, 0.3) : palette.dark;
  const hair = c3 ? mix(palette.hair, c3, 0.6) : palette.hair;
  const outline = '#1b1b1b';
  const ctx: Ctx = { rng, id, body, body2, outline, ...shape };
  const sil = opts.silhouette === true;
  const glowCol = sorted.find((t) => t.feature === 'glow')?.color ?? (sorted[0] && sorted[0].tier >= 4 ? sorted[0].color : '#b6ff00');
  const cls = ['bud', opts.className ?? '', spec.mutant && !sil ? 'is-mutant' : ''].join(' ').trim();

  // Leaves behind the bud.
  const leafCount = 2 + rng.int(2);
  const leaves = Array.from({ length: leafCount }, (_, i) => {
    const side = i % 2 === 0 ? -1 : 1;
    const ang = side * rng.range(48, 78);
    return fanLeaf(CX + side * shape.width * 0.35, shape.bottom - 30 - i * 14, ang, rng.range(50, 66), sil ? '#07140c' : leafCol, sil ? '#2b5a3a' : outline);
  }).join('');
  const sugar = shape.lobes.filter((_, i) => i % 3 === 1).map((l) => {
    const side = l.x < CX ? -1 : 1;
    const x = l.x + side * l.r * 0.85;
    return `<path d="M${f(x)} ${f(l.y)} q${side * 14} -6 ${side * 20} -20 q${-side * 4} 14 ${-side * 18} 26 z" fill="${sil ? '#07140c' : darken(leafCol, -0.1)}" stroke="${sil ? '#2b5a3a' : outline}" stroke-width="2.2" stroke-linejoin="round"/>`;
  }).join('');

  if (sil) {
    const lobes = shape.lobes.map((l) => `<circle cx="${f(l.x)}" cy="${f(l.y)}" r="${f(l.r)}"/>`).join('');
    return `<svg class="${cls}" viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">${leaves}${sugar}<g fill="#07140c" stroke="#2b5a3a" stroke-width="${OUTLINE_W * 2}">${lobes}</g><g fill="#07140c">${lobes}</g><text x="100" y="122" text-anchor="middle" font-size="44" font-weight="900" fill="#2b5a3a" font-family="Titan One, sans-serif">?</text></svg>`;
  }

  // Features: one draw per distinct feature, strongest trait wins the colour.
  const behind: string[] = [];
  const onBody: string[] = [];
  const front: string[] = [];
  const done = new Set<Feature>();
  for (const tr of sorted) {
    if (!tr.feature || done.has(tr.feature)) continue;
    done.add(tr.feature);
    const [b, o, fr] = DRAW[tr.feature](ctx, tr.color);
    behind.push(b);
    onBody.push(o);
    front.push(fr);
  }

  // High-tier strains get an aura so they read as special at a glance.
  const topTier = sorted[0]?.tier ?? 0;
  if (topTier >= 4) {
    behind.unshift(`<circle class="fx-pulse" cx="${CX}" cy="112" r="${topTier === 5 ? 98 : 86}" fill="url(#${id}-aura)"/>` +
      (topTier === 5 ? Array.from({ length: 12 }, (_, i) => { const a = (i / 12) * Math.PI * 2; return `<path d="M${f(CX + Math.cos(a) * 60)} ${f(112 + Math.sin(a) * 60)} L${f(CX + Math.cos(a) * 96)} ${f(112 + Math.sin(a) * 96)}" stroke="${lighten(sorted[0].color, 0.4)}" stroke-width="3" stroke-linecap="round" opacity=".55"/>`; }).join('') : ''));
  }
  const lobeOutline = shape.lobes.map((l) => `<circle cx="${f(l.x)}" cy="${f(l.y)}" r="${f(l.r + OUTLINE_W)}"/>`).join('');
  const lobeFill = shape.lobes.map((l, i) => `<circle cx="${f(l.x)}" cy="${f(l.y)}" r="${f(l.r)}" fill="url(#${id}-${i % 3 === 2 ? 'lobe2' : 'lobe'})"/>`).join('');
  // Little shadow crescents between lobes for a nuggy look.
  const creases = shape.lobes.slice(1).filter((_, i) => i % 2 === 0).map((l) => `<path d="M${f(l.x - l.r * 0.7)} ${f(l.y - l.r * 0.55)} q${f(l.r * 0.7)} ${f(-l.r * 0.45)} ${f(l.r * 1.4)} 0" fill="none" stroke="${darken(body, 0.4)}" stroke-width="2" stroke-linecap="round" opacity=".55"/>`).join('');
  // Pistil hairs curl out from the edges of the top lobes, away from the face.
  const hairs = Array.from({ length: 7 + rng.int(4) }, () => {
    const l = rng.pick(shape.lobes.slice(0, Math.ceil(shape.lobes.length * 0.6)));
    const a = rng.range(Math.PI * 1.05, Math.PI * 1.95);
    const x = l.x + Math.cos(a) * l.r * 0.75;
    const y = l.y + Math.sin(a) * l.r * 0.75;
    const dx = Math.cos(a) * 9;
    const dy = Math.sin(a) * 9;
    return `<path d="M${f(x)} ${f(y)} q${f(dx + rng.range(-4, 4))} ${f(dy)} ${f(dx * 0.6 + rng.range(-5, 5))} ${f(dy * 1.4)}" fill="none" stroke="${hair}" stroke-width="2.6" stroke-linecap="round"/>`;
  }).join('');
  const frost = Array.from({ length: 22 }, () => {
    const l = rng.pick(shape.lobes);
    return `<circle cx="${f(l.x + rng.range(-l.r, l.r) * 0.7)}" cy="${f(l.y + rng.range(-l.r, l.r) * 0.7)}" r="${f(rng.range(0.8, 1.8))}" fill="#fff" opacity=".8"/>`;
  }).join('');

  const faceY = shape.bottom - 50;
  const expr: Expr = EXPRESSION[sorted[0]?.id ?? ''] ?? (rng() < 0.5 ? 'happy' : 'smug');
  const faceSvg = face(expr, faceY, outline, '#7a1f2b');
  const blush = expr === 'sleepy' || expr === 'grin' || expr === 'wink' || expr === 'happy'
    ? `<ellipse cx="${CX - 27}" cy="${faceY + 9}" rx="6" ry="3.5" fill="#ff6fa8" opacity=".55"/><ellipse cx="${CX + 27}" cy="${faceY + 9}" rx="6" ry="3.5" fill="#ff6fa8" opacity=".55"/>`
    : '';

  const mutantLayer = spec.mutant
    ? `<g clip-path="url(#${id}-clip)"><rect class="holo-sweep" x="0" y="0" width="200" height="200" fill="url(#${id}-holo)" opacity=".45" style="mix-blend-mode:screen"/></g>${[0, 1, 2, 3].map((i) => star4(30 + i * 46, i % 2 ? 40 : 176, 7, '#ffffff', `fx-twinkle d${i}`)).join('')}`
    : '';

  return `<svg class="${cls}" viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">${defs(ctx, spec.mutant, glowCol)}
<g class="bud-behind">${behind.join('')}</g>
<g class="bud-leaves">${leaves}${sugar}</g>
<g class="bud-body"><g fill="${outline}">${lobeOutline}</g>${lobeFill}
<g clip-path="url(#${id}-clip)">${creases}${onBody.join('')}${frost}</g>${hairs}${blush}${faceSvg}${mutantLayer}</g>
<g class="bud-front">${front.join('')}</g></svg>`;
}
