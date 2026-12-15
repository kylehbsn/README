// All sound effects are synthesised with Web Audio: no audio files.
import { store } from './store';

let ctx: AudioContext | null = null;
let master: GainNode | null = null;

/** The shared audio context, created on demand (needs a user gesture on iOS). */
export function audioCtx(): AudioContext | null {
  if (!ctx) {
    const AC = window.AudioContext ?? (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
    if (!AC) return null;
    ctx = new AC();
    master = ctx.createGain();
    master.gain.value = 0.5;
    master.connect(ctx.destination);
  }
  if (ctx.state === 'suspended') void ctx.resume();
  return ctx;
}

function ac(): AudioContext | null {
  if (store.save.settings.muted) return null;
  return audioCtx();
}

function tone(freq: number, dur: number, opts: { type?: OscillatorType; vol?: number; delay?: number; slide?: number; attack?: number } = {}): void {
  const c = ac();
  if (!c || !master) return;
  const t0 = c.currentTime + (opts.delay ?? 0);
  const osc = c.createOscillator();
  const g = c.createGain();
  osc.type = opts.type ?? 'sine';
  osc.frequency.setValueAtTime(freq, t0);
  if (opts.slide) osc.frequency.exponentialRampToValueAtTime(Math.max(20, opts.slide), t0 + dur);
  const v = opts.vol ?? 0.3;
  g.gain.setValueAtTime(0.0001, t0);
  g.gain.exponentialRampToValueAtTime(v, t0 + (opts.attack ?? 0.01));
  g.gain.exponentialRampToValueAtTime(0.0001, t0 + dur);
  osc.connect(g).connect(master);
  osc.start(t0);
  osc.stop(t0 + dur + 0.05);
}

function noise(dur: number, opts: { vol?: number; delay?: number; freq?: number; q?: number; type?: BiquadFilterType } = {}): void {
  const c = ac();
  if (!c || !master) return;
  const t0 = c.currentTime + (opts.delay ?? 0);
  const buf = c.createBuffer(1, Math.ceil(c.sampleRate * dur), c.sampleRate);
  const data = buf.getChannelData(0);
  for (let i = 0; i < data.length; i++) data[i] = Math.random() * 2 - 1;
  const src = c.createBufferSource();
  src.buffer = buf;
  const filt = c.createBiquadFilter();
  filt.type = opts.type ?? 'bandpass';
  filt.frequency.value = opts.freq ?? 1200;
  filt.Q.value = opts.q ?? 1;
  const g = c.createGain();
  g.gain.setValueAtTime(opts.vol ?? 0.3, t0);
  g.gain.exponentialRampToValueAtTime(0.0001, t0 + dur);
  src.connect(filt).connect(g).connect(master);
  src.start(t0);
}

const NOTES = [261.63, 293.66, 329.63, 392.0, 440.0, 523.25, 587.33, 659.25, 783.99, 880.0, 1046.5];

export const sfx = {
  click: () => tone(660, 0.06, { type: 'square', vol: 0.08 }),
  whoosh: () => noise(0.25, { vol: 0.15, freq: 900, q: 0.7 }),
  splat: () => {
    noise(0.18, { vol: 0.35, freq: 500, q: 0.8, type: 'lowpass' });
    tone(180, 0.18, { type: 'sine', vol: 0.35, slide: 60 });
  },
  dupe: () => tone(220, 0.2, { type: 'triangle', vol: 0.15, slide: 160 }),
  wash: () => {
    noise(0.45, { vol: 0.2, freq: 700, q: 3 });
    tone(500, 0.3, { type: 'sine', vol: 0.12, slide: 180 });
  },
  fuse: (tier: number) => {
    const base = 3 + tier;
    [0, 2, 4].forEach((s, i) => tone(NOTES[Math.min(NOTES.length - 1, base + s - 3)] * (tier >= 4 ? 2 : 1), 0.25, { type: 'triangle', vol: 0.18, delay: i * 0.07 }));
    noise(0.3, { vol: 0.12, freq: 3000, q: 0.5, delay: 0.05 });
  },
  drop: () => tone(300, 0.25, { type: 'sawtooth', vol: 0.06, slide: 120 }),
  error: () => tone(140, 0.18, { type: 'square', vol: 0.12 }),
  drumroll: (dur: number) => {
    const hits = Math.floor(dur / 0.05);
    for (let i = 0; i < hits; i++) noise(0.05, { vol: 0.05 + (i / hits) * 0.2, freq: 180 + i * 2, q: 1, delay: i * 0.05 });
    tone(110, dur, { type: 'sawtooth', vol: 0.05, slide: 220, attack: dur * 0.9 });
  },
  /** Each rarity gets its own, bigger sting. */
  reveal: (rarity: number) => {
    const stings: number[][] = [
      [0], // common: a single "boop"
      [0, 4],
      [0, 2, 4],
      [0, 2, 4, 7],
      [0, 4, 7, 9, 10],
      [0, 2, 4, 7, 9, 10],
      [0, 2, 4, 5, 7, 8, 9, 10],
    ];
    const seq = stings[rarity] ?? [0];
    const types: OscillatorType[] = ['sine', 'triangle', 'triangle', 'square', 'sawtooth', 'sawtooth', 'sawtooth'];
    seq.forEach((n, i) => tone(NOTES[n], 0.35 + rarity * 0.05, { type: types[rarity], vol: 0.13, delay: i * (0.11 - rarity * 0.008) }));
    if (rarity >= 3) {
      // A chord swell at the end.
      const end = seq.length * (0.11 - rarity * 0.008);
      [0, 4, 7].forEach((n) => tone(NOTES[n] * (rarity >= 5 ? 2 : 1), 1 + rarity * 0.2, { type: 'triangle', vol: 0.1, delay: end, attack: 0.05 }));
      noise(0.6 + rarity * 0.1, { vol: 0.08 + rarity * 0.02, freq: 5000, q: 0.3, delay: end });
    }
    if (rarity >= 6) {
      // Godlike: detuned "choir".
      [0, 4, 7, 10].forEach((n, i) => {
        tone(NOTES[n] / 2, 2.6, { type: 'sawtooth', vol: 0.05, delay: 0.9 + i * 0.02, attack: 0.4 });
        tone((NOTES[n] / 2) * 1.006, 2.6, { type: 'sawtooth', vol: 0.05, delay: 0.9, attack: 0.4 });
      });
    }
  },
  mutant: () => [10, 8, 9, 10].forEach((n, i) => tone(NOTES[n] * 1.5, 0.18, { type: 'sine', vol: 0.12, delay: 0.2 + i * 0.06 })),
  unlock: () => [5, 7, 9].forEach((n, i) => tone(NOTES[n], 0.18, { type: 'square', vol: 0.07, delay: i * 0.08 })),
};
