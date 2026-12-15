// Background music: a mellow, endless lo-fi loop synthesised live with Web Audio.
// No audio files. Chords, bass and drums follow a fixed loop; the melody is
// generated fresh each bar so it never quite repeats.
import { audioCtx } from './audio';
import { store } from './store';

const BPM = 76;
const STEP = 60 / BPM / 4; // one 16th note
const SWING = 0.18; // delays every off-beat 16th by this share of a step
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
}

function voice(c: AudioContext, t: number, freq: number, dur: number, vol: number, type: OscillatorType, attack = 0.02): void {
  const o = c.createOscillator();
  const g = c.createGain();
  o.type = type;
  o.frequency.value = freq;
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(vol, t + attack);
  g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  o.connect(g).connect(bus!);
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

function scheduleStep(c: AudioContext, t: number, s: number): void {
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
    const swing = step % 2 === 1 ? STEP * SWING : 0;
    scheduleStep(c, nextTime + swing, step);
    nextTime += STEP;
    step++;
  }
}

function start(): void {
  const c = audioCtx();
  if (!c) return;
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
    if (wanted() && !document.hidden) start();
    else stop();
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

document.addEventListener('visibilitychange', () => music.sync());
