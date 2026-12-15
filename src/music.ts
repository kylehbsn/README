// Music, synthesised live with Web Audio (no audio files):
// - 'lofi': the mellow in-game loop; the melody is generated fresh each bar.
// - 'reggae': a one-drop riddim with a dub echo, for the intro screen.
import { audioCtx } from './audio';
import { store } from './store';

type Mode = 'lofi' | 'reggae';
const TEMPO: Record<Mode, { bpm: number; swing: number }> = {
  lofi: { bpm: 76, swing: 0.18 },
  reggae: { bpm: 74, swing: 0.12 },
};
let mode: Mode = 'lofi';
const stepLen = () => 60 / TEMPO[mode].bpm / 4; // one 16th note
const LOOKAHEAD = 0.25;
const VOLUME = 0.42;

const midi = (n: number) => 440 * Math.pow(2, (n - 69) / 12);

// Two 4-bar progressions (MIDI notes), alternating. Bass root first.
const PROGRESSIONS: number[][][] = [
  [
    [41, 57, 60, 64, 69], // Fmaj9-ish
    [40, 55, 59, 62, 67], // Em7
    [38, 57, 60, 64, 65], // Dm9
    [36, 55, 59, 64, 67], // Cmaj7
  ],
  [
    [46, 58, 62, 65, 69], // Bbmaj7
    [45, 55, 60, 64, 67], // Am7
    [43, 58, 62, 65, 69], // Gm9
    [36, 58, 60, 64, 67], // C7sus-ish
  ],
];
// F major pentatonic over two octaves for the melody.
const SCALE = [65, 67, 69, 72, 74, 77, 79, 81, 84];

let bus: GainNode | null = null;
let duckGain: GainNode | null = null;
let filter: BiquadFilterNode | null = null;
let echo: GainNode | null = null;
let crackle: AudioBufferSourceNode | null = null;
let timer: number | undefined;
let nextTime = 0;
let step = 0;
let playing = false;
let melodyNote = 4;

function wanted(): boolean {
  const s = store.save.settings;
  return !s.muted && s.music;
}

function ensureGraph(c: AudioContext): void {
  if (bus) return;
  bus = c.createGain();
  bus.gain.value = 0;
  duckGain = c.createGain();
  filter = c.createBiquadFilter();
  filter.type = 'lowpass';
  filter.frequency.value = 2600;
  filter.Q.value = 0.4;
  bus.connect(duckGain).connect(filter).connect(c.destination);
  // Dub echo: a dotted-eighth delay with feedback, fed only by the skank.
  echo = c.createGain();
  const delay = c.createDelay(1);
  delay.delayTime.value = (60 / TEMPO.reggae.bpm) * 0.75;
  const fb = c.createGain();
  fb.gain.value = 0.38;
  const tone = c.createBiquadFilter();
  tone.type = 'bandpass';
  tone.frequency.value = 1400;
  echo.connect(delay).connect(tone).connect(fb).connect(delay);
  tone.connect(bus);
}

function voice(c: AudioContext, t: number, freq: number, dur: number, vol: number, type: OscillatorType, attack = 0.02, out: AudioNode = bus!): void {
  const o = c.createOscillator();
  const g = c.createGain();
  o.type = type;
  o.frequency.value = freq;
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(vol, t + attack);
  g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  o.connect(g).connect(out);
  o.start(t);
  o.stop(t + dur + 0.05);
}

/** A soft electric-piano note: sine body plus a quiet bell partial. */
function keys(c: AudioContext, t: number, note: number, dur: number, vol: number): void {
  const f = midi(note);
  voice(c, t, f, dur, vol, 'sine', 0.015);
  voice(c, t, f * 1.003, dur * 0.9, vol * 0.5, 'triangle', 0.02);
  voice(c, t, f * 4, 0.35, vol * 0.08, 'sine', 0.005);
}

function noiseHit(c: AudioContext, t: number, dur: number, vol: number, type: BiquadFilterType, freq: number): void {
  const buf = c.createBuffer(1, Math.ceil(c.sampleRate * dur), c.sampleRate);
  const d = buf.getChannelData(0);
  for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  const src = c.createBufferSource();
  src.buffer = buf;
  const f = c.createBiquadFilter();
  f.type = type;
  f.frequency.value = freq;
  const g = c.createGain();
  g.gain.setValueAtTime(vol, t);
  g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  src.connect(f).connect(g).connect(bus!);
  src.start(t);
}

function kick(c: AudioContext, t: number): void {
  const o = c.createOscillator();
  const g = c.createGain();
  o.frequency.setValueAtTime(120, t);
  o.frequency.exponentialRampToValueAtTime(42, t + 0.18);
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(0.38, t + 0.005);
  g.gain.exponentialRampToValueAtTime(0.0001, t + 0.35);
  o.connect(g).connect(bus!);
  o.start(t);
  o.stop(t + 0.4);
}

/** Looping vinyl hiss with the odd pop, for that late-night feel. */
function startCrackle(c: AudioContext): void {
  const len = c.sampleRate * 4;
  const buf = c.createBuffer(1, len, c.sampleRate);
  const d = buf.getChannelData(0);
  for (let i = 0; i < len; i++) {
    d[i] = (Math.random() * 2 - 1) * 0.012;
    if (Math.random() < 0.00012) d[i] = (Math.random() * 2 - 1) * 0.5;
  }
  crackle = c.createBufferSource();
  crackle.buffer = buf;
  crackle.loop = true;
  const f = c.createBiquadFilter();
  f.type = 'highpass';
  f.frequency.value = 1500;
  crackle.connect(f).connect(bus!);
  crackle.start();
}

// Reggae: Am7 / D9, two bars each. Bass skips the 1, as tradition demands.
const REGGAE_CHORDS = [
  [57, 60, 64, 67],
  [57, 60, 64, 67],
  [57, 62, 66, 64],
  [57, 62, 66, 64],
];
const REGGAE_BASS: [number, number, number][] = [
  // [step, semitones above the root, length in steps]
  [2, 0, 2], [4, 0, 1], [6, 3, 2], [8, 7, 3], [11, 5, 1], [12, 3, 2], [14, 0, 2],
];

function scheduleReggae(c: AudioContext, t: number, s: number): void {
  const STEP = stepLen();
  const bar = Math.floor(s / 16);
  const pos = s % 16;
  const chord = REGGAE_CHORDS[bar % 4];
  const root = bar % 4 < 2 ? 33 : 38; // A1 or D2
  // Skank: short, choppy chords on beats 2 and 4, sent to the echo too.
  if (pos === 4 || pos === 12) {
    chord.forEach((n, i) => {
      voice(c, t + i * 0.006, midi(n), 0.13, 0.06, 'square', 0.004);
      voice(c, t + i * 0.006, midi(n), 0.13, 0.05, 'triangle', 0.004, echo!);
    });
  }
  // Organ "bubble": quiet off-beat 8ths.
  if (pos % 4 === 2) chord.slice(0, 2).forEach((n) => voice(c, t, midi(n - 12), STEP * 1.2, 0.035, 'sine', 0.01));
  // Bass: deep and round.
  for (const [p, semi, len] of REGGAE_BASS) {
    if (p === pos) voice(c, t, midi(root + semi), STEP * len, 0.42, 'sine', 0.01);
  }
  // One drop: kick and rimshot together on beat 3, and nothing on the 1.
  if (pos === 8) {
    kick(c, t);
    noiseHit(c, t, 0.08, 0.16, 'bandpass', 2600);
  }
  // Hi-hats on every 8th, with an open hat before the drop.
  if (pos % 2 === 0) noiseHit(c, t, pos === 6 ? 0.18 : 0.04, pos % 4 === 2 ? 0.05 : 0.03, 'highpass', 7500);
  // A little snare roll into every 4th bar.
  if (bar % 4 === 3 && pos >= 13) noiseHit(c, t, 0.1, 0.05 + (pos - 13) * 0.03, 'bandpass', 1800);
}

function scheduleStep(c: AudioContext, t: number, s: number): void {
  if (mode === 'reggae') {
    scheduleReggae(c, t, s);
    return;
  }
  const STEP = stepLen();
  const bar = Math.floor(s / 16);
  const pos = s % 16;
  const prog = PROGRESSIONS[Math.floor(bar / 4) % PROGRESSIONS.length];
  const chord = prog[bar % 4];
  const barLen = STEP * 16;

  // Chords: on the 1, with a lazy re-strike on the "and" of 3 every other bar.
  if (pos === 0 || (pos === 10 && bar % 2 === 1)) {
    const len = pos === 0 ? barLen * 0.62 : barLen * 0.36;
    chord.slice(1).forEach((n, i) => keys(c, t + i * 0.012, n, len, 0.09));
  }
  // Bass: root on 1, fifth-ish pickup on the "and" of 3.
  if (pos === 0) voice(c, t, midi(chord[0]), STEP * 7, 0.32, 'sine', 0.01);
  if (pos === 10) voice(c, t, midi(chord[0] + 7), STEP * 4, 0.22, 'sine', 0.01);
  // Drums: boom-bap, quiet.
  if (pos === 0 || pos === 7 || (pos === 10 && bar % 2 === 0)) kick(c, t);
  if (pos === 4 || pos === 12) noiseHit(c, t, 0.18, 0.13, 'bandpass', 1800);
  if (pos % 2 === 0) noiseHit(c, t, 0.04, pos % 4 === 2 ? 0.05 : 0.03, 'highpass', 7000);
  // Melody: sparse, drifting stepwise through the scale. Silent every 4th bar.
  if (bar % 4 !== 3 && pos % 2 === 0 && Math.random() < 0.3) {
    melodyNote = Math.max(0, Math.min(SCALE.length - 1, melodyNote + [-2, -1, -1, 1, 1, 2][Math.floor(Math.random() * 6)]));
    keys(c, t, SCALE[melodyNote], STEP * (2 + Math.floor(Math.random() * 3)), 0.07);
  }
}

function tick(): void {
  const c = audioCtx();
  if (!c || !playing) return;
  if (nextTime < c.currentTime) nextTime = c.currentTime + 0.05;
  while (nextTime < c.currentTime + LOOKAHEAD) {
    const swing = step % 2 === 1 ? stepLen() * TEMPO[mode].swing : 0;
    scheduleStep(c, nextTime + swing, step);
    nextTime += stepLen();
    step++;
  }
}

function start(m: Mode): void {
  const c = audioCtx();
  if (!c) return;
  if (m !== mode) {
    // Switch tunes on a fresh downbeat.
    mode = m;
    step = 0;
    nextTime = c.currentTime + 0.12;
  }
  ensureGraph(c);
  if (!crackle) startCrackle(c);
  if (!playing) {
    playing = true;
    nextTime = c.currentTime + 0.1;
    timer = window.setInterval(tick, 50);
    tick();
  }
  bus!.gain.cancelScheduledValues(c.currentTime);
  bus!.gain.setTargetAtTime(VOLUME, c.currentTime, 0.8);
}

function stop(): void {
  if (!playing) return;
  playing = false;
  window.clearInterval(timer);
  const c = audioCtx();
  if (c && bus) {
    bus.gain.cancelScheduledValues(c.currentTime);
    bus.gain.setTargetAtTime(0, c.currentTime, 0.15);
  }
}

export const music = {
  /** Start or stop to match the settings. Call from a tap so iOS allows audio. */
  sync(): void {
    if (wanted() && !document.hidden) start('lofi');
    else stop();
  },
  /** The reggae riddim for the intro. Call from a tap so iOS allows audio. */
  intro(): void {
    if (wanted()) start('reggae');
  },
  /** Whether music would play right now (sound and music both on). */
  get enabled(): boolean {
    return wanted();
  },
  /** Dip the music so a big sound effect (like a reveal) can shine. */
  duck(seconds: number): void {
    const c = audioCtx();
    if (!c || !duckGain || !playing) return;
    const now = c.currentTime;
    duckGain.gain.cancelScheduledValues(now);
    duckGain.gain.setTargetAtTime(0.25, now, 0.1);
    duckGain.gain.setTargetAtTime(1, now + seconds, 0.6);
  },
  get playing(): boolean {
    return playing;
  },
};

document.addEventListener('visibilitychange', () => {
  if (document.hidden) stop();
  else if (wanted() && bus) start(mode);
});
