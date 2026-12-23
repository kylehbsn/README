"""Makes Cod Almighty's original music and sound effects from scratch.

Everything is synthesised here (no samples), so it's all ours to use.
Run: python3 tools/make_audio.py art/audio   (needs numpy and ffmpeg)
"""
import subprocess
import sys
import wave

import numpy as np

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else "."
ONLY = set(sys.argv[2:])  # names to (re)make; empty = all
NOTES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def freq(name):
    n, octave = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTES[n] + 12 * (octave + 1) - 69) / 12)


def t_of(seconds):
    return np.arange(int(seconds * SR)) / SR


def env(n, attack=0.01, release=0.08, sustain=1.0):
    e = np.ones(n) * sustain
    a = min(n, int(attack * SR))
    r = min(n - a, int(release * SR))
    if a:
        e[:a] = np.linspace(0, sustain, a)
    if r:
        e[n - r:] = np.linspace(sustain, 0, r)
    return e


def lowpass(x, cutoff):
    # gentle one-pole filter to take the fizz off
    alpha = 1 - np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def squareish(f, t, duty=0.5):
    return np.where((f * t) % 1 < duty, 1.0, -1.0)


def saw(f, t):
    return 2 * ((f * t) % 1) - 1


def accordion(f, dur):
    t = t_of(dur)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t)
    x = 0.5 * saw(f * vib, t) + 0.5 * saw(f * 1.004 * vib, t) + 0.3 * squareish(f * 2, t, 0.3)
    return x * env(len(t), 0.02, 0.06)


def tuba(f, dur):
    t = t_of(dur)
    x = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t) + 0.12 * np.sin(6 * np.pi * f * t)
    return x * env(len(t), 0.01, 0.12) * np.exp(-2.5 * t)


def stab(fs, dur):
    t = t_of(dur)
    x = sum(squareish(f, t, 0.25) for f in fs) / len(fs)
    return x * env(len(t), 0.005, 0.05) * np.exp(-9 * t)


def tick(dur=0.05):
    n = int(dur * SR)
    return np.random.default_rng(1).uniform(-1, 1, n) * np.exp(-np.linspace(0, 12, n))


def thump(dur=0.18):
    t = t_of(dur)
    f = 110 * np.exp(-12 * t) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-14 * t)


def mix_into(buf, start, x, gain):
    i = int(start * SR)
    j = min(len(buf), i + len(x))
    buf[i:j] += gain * x[: j - i]


def save(name, x, volume=0.7):
    if ONLY and name not in ONLY:
        return
    x = x / (np.max(np.abs(x)) + 1e-9) * volume
    pcm = (x * 32767).astype(np.int16)
    wav = f"{OUT}/{name}.wav"
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", f"{OUT}/{name}.ogg"], check=True)
    subprocess.run(["rm", wav], check=True)


# ---------------------------------------------------------------- music
# "Promenade Shuffle": an original jaunty seaside tune, C major, 132 bpm.
BPM = 132
E8 = 60 / BPM / 2  # one eighth note
BAR = 8 * E8

CHORDS = {
    "C": ["C3", "E4", "G4"], "F": ["F2", "A4", "C5"], "G": ["G2", "B4", "D5"],
    "G7": ["G2", "B4", "F5"], "D7": ["D3", "F#4", "C5"],
}
FIFTH = {"C": "G2", "F": "C3", "G": "D3", "G7": "D3", "D7": "A2"}

A_MEL = [
    [("G4", 1), ("E4", 1), ("G4", 2), ("C5", 2), ("G4", 2)],
    [("A4", 1), ("G4", 1), ("E4", 2), ("C4", 4)],
    [("F4", 1), ("A4", 1), ("C5", 2), ("A4", 2), ("F4", 2)],
    [("E4", 1), ("G4", 1), ("C5", 2), ("G4", 4)],
    [("D4", 1), ("G4", 1), ("B4", 2), ("D5", 2), ("B4", 2)],
    [("F4", 1), ("G4", 1), ("B4", 2), ("A4", 2), ("G4", 2)],
]
A1_END = [[("E4", 2), ("G4", 2), ("C5", 2), ("E5", 2)], [("D5", 4), (None, 2), ("G4", 2)]]
A2_END = [[("E5", 2), ("D5", 1), ("C5", 1), ("G4", 2), ("E4", 2)], [("C5", 4), (None, 4)]]
B_MEL = [
    [("A4", 1), ("C5", 1), ("F5", 2), ("E5", 2), ("C5", 2)],
    [("G4", 1), ("C5", 1), ("E5", 2), ("D5", 2), ("C5", 2)],
    [("A4", 1), ("C5", 1), ("F5", 2), ("A5", 2), ("F5", 2)],
    [("E5", 4), ("C5", 2), ("G4", 2)],
    [("F#4", 1), ("A4", 1), ("D5", 2), ("C5", 2), ("A4", 2)],
    [("B4", 2), ("D5", 2), ("G5", 4)],
    [("E5", 1), ("D5", 1), ("C5", 2), ("G4", 2), ("E4", 2)],
    [("F4", 2), ("G4", 2), ("B4", 2), ("D5", 2)],
]
A_CH = ["C", "C", "F", "C", "G", "G7"]
SECTIONS = [
    (A_MEL + A1_END, A_CH + ["C", "G"]),
    (A_MEL + A2_END, A_CH + ["C", "C"]),
    (B_MEL, ["F", "C", "F", "C", "D7", "G", "C", "G7"]),
    (A_MEL + A2_END, A_CH + ["C", "C"]),
]
bars = [(m, c) for mel, ch in SECTIONS for m, c in zip(mel, ch)]
music = np.zeros(int(len(bars) * BAR * SR) + SR)
for b, (mel, chord) in enumerate(bars):
    start = b * BAR
    pos = start
    for note, length in mel:
        if note:
            mix_into(music, pos, accordion(freq(note), length * E8 * 0.92), 0.30)
        pos += length * E8
    # oom-pah: bass on beats 1 and 3, chord stabs on 2 and 4
    root = CHORDS[chord][0]
    mix_into(music, start, tuba(freq(root), 2 * E8), 0.55)
    mix_into(music, start + 4 * E8, tuba(freq(FIFTH[chord]), 2 * E8), 0.5)
    for beat in (2, 6):
        mix_into(music, start + beat * E8, stab([freq(n) for n in CHORDS[chord][1:]], E8 * 1.2), 0.22)
    for beat in (0, 4):
        mix_into(music, start + beat * E8, thump(), 0.35)
    for e in range(8):
        mix_into(music, start + e * E8, tick(), 0.05 if e % 2 else 0.03)
length = int(len(bars) * BAR * SR)
tail = music[length:]
music = music[:length]
music[: len(tail)] += tail  # wrap the ring-out so the loop is seamless
music = lowpass(music, 5000)
save("Music", music, 0.6)

# ---------------------------------------------------------------- effects
# Purchase: a bright rising bell arpeggio
p = np.zeros(int(0.9 * SR))
for i, n in enumerate(["C5", "E5", "G5", "C6"]):
    t = t_of(0.5)
    f = freq(n)
    bell = (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t)) * np.exp(-6 * t)
    mix_into(p, i * 0.08, bell, 0.6)
save("Purchase", p)

# Cash collect: two quick coin blips
c = np.zeros(int(0.35 * SR))
for i, n in enumerate(["B5", "E6"]):
    t = t_of(0.22)
    mix_into(c, i * 0.07, squareish(freq(n), t, 0.5) * np.exp(-14 * t) * env(len(t), 0.003, 0.04), 0.5)
save("CashCollect", lowpass(c, 7000))

# Squawk: a cheeky seagull "kee-ow!" (two calls)
s = np.zeros(int(0.9 * SR))
for start, dur in ((0.0, 0.32), (0.38, 0.45)):
    t = t_of(dur)
    f = 1400 * np.exp(-1.6 * t / dur) + 600 + 60 * np.sin(2 * np.pi * 28 * t)
    phase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sign(np.sin(phase)) * 0.5 + np.sin(2 * phase) * 0.4
    x += np.random.default_rng(2).uniform(-0.25, 0.25, len(t))
    mix_into(s, start, x * env(len(t), 0.02, 0.1), 0.7)
save("Squawk", lowpass(s, 4000))

# Rush: a short brass-band fanfare
r = np.zeros(int(1.6 * SR))
for at, n, d in ((0.0, "C5", 0.12), (0.14, "C5", 0.12), (0.28, "C5", 0.12), (0.42, "G5", 0.3), (0.76, "E5", 0.12), (0.9, "G5", 0.6)):
    mix_into(r, at, accordion(freq(n), d), 0.5)
    mix_into(r, at, accordion(freq(n) / 2, d), 0.3)
mix_into(r, 0.9, tuba(freq("C3"), 0.6), 0.6)
save("Rush", lowpass(r, 6000))


# ---------------------------------------------------------------- loops and pier sounds
def loop_join(x, fade=0.25):
    """Crossfade the end into the start so the loop has no click."""
    n = int(fade * SR)
    head, tail = x[:n], x[-n:]
    ramp = np.linspace(0, 1, n)
    out = x[:-n].copy()
    out[:n] = head * ramp + tail * (1 - ramp)
    return out


rng = np.random.default_rng(7)

# Sizzle: hot oil. Bright hiss with little spits and crackles (loops, 4s)
if not ONLY or "Sizzle" in ONLY:
    n = int(4.25 * SR)
    noise = rng.uniform(-1, 1, n)
    hiss = noise - lowpass(noise, 1800)  # keep the top end
    hiss *= 0.6 + 0.4 * lowpass(np.abs(rng.normal(0, 1, n)), 3)
    for _ in range(140):
        at = rng.uniform(0, 4.2)
        d = rng.uniform(0.004, 0.02)
        pop = rng.uniform(-1, 1, int(d * SR)) * np.exp(-np.linspace(0, 8, int(d * SR)))
        mix_into(hiss, at, pop, rng.uniform(0.6, 1.6))
    save("Sizzle", loop_join(lowpass(hiss, 9000)), 0.5)

# Waves: gentle surf rolling in and drawing back (loops, 9s)
if not ONLY or "Waves" in ONLY:
    n = int(9.3 * SR)
    t = np.arange(n) / SR
    rumble = lowpass(lowpass(rng.uniform(-1, 1, n), 500), 900)
    wash = rng.uniform(-1, 1, n)
    wash = wash - lowpass(wash, 1200)
    swell = np.sin(np.pi * t / 4.65) ** 2  # two waves per loop
    surf = rumble * (0.35 + 0.65 * swell) * 3 + wash * swell ** 3 * 0.35
    save("Waves", loop_join(lowpass(surf, 4000), 0.3), 0.55)

# Whoosh: sliding down the helter skelter (1.6s)
if not ONLY or "Whoosh" in ONLY:
    n = int(1.6 * SR)
    noise = rng.uniform(-1, 1, n)
    y = np.empty(n)
    acc = 0.0
    for i in range(n):
        f = 300 + 2600 * np.sin(np.pi * i / n) ** 2
        a = 1 - np.exp(-2 * np.pi * f / SR)
        acc += a * (noise[i] - acc)
        y[i] = acc
    save("Whoosh", y * env(n, 0.15, 0.4), 0.6)

# ArcadeWin: a chirpy rising arcade jingle
if not ONLY or "ArcadeWin" in ONLY:
    w = np.zeros(int(1.0 * SR))
    for i, nn in enumerate(["C5", "E5", "G5", "C6", "E6", "G6"]):
        t = t_of(0.12)
        mix_into(w, i * 0.07, squareish(freq(nn), t, 0.25) * env(len(t), 0.003, 0.05), 0.4)
    t = t_of(0.35)
    mix_into(w, 0.45, squareish(freq("C6"), t, 0.5) * np.exp(-5 * t) * env(len(t), 0.003, 0.1), 0.45)
    save("ArcadeWin", lowpass(w, 8000), 0.6)

# ArcadeMiss: a friendly "bwom-bwom"
if not ONLY or "ArcadeMiss" in ONLY:
    m = np.zeros(int(0.7 * SR))
    for i, nn in enumerate(["G4", "D4"]):
        t = t_of(0.28)
        f = freq(nn) * (1 - 0.15 * t / 0.28)
        x = squareish(1, np.cumsum(f) / SR, 0.5)
        mix_into(m, i * 0.25, x * env(len(t), 0.005, 0.08), 0.4)
    save("ArcadeMiss", lowpass(m, 3000), 0.5)

# Pier music: "Big Wheel Waltz", an original fairground organ tune in 3/4
if not ONLY or "PierMusic" in ONLY:
    BEAT = 60 / 168

    def organ(f, dur):
        t = t_of(dur)
        trem = 1 + 0.08 * np.sin(2 * np.pi * 6 * t)
        x = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(4 * np.pi * f * t) + 0.25 * np.sin(6 * np.pi * f * t) + 0.12 * squareish(f * 2, t, 0.5)
        return x * trem * env(len(t), 0.01, 0.06)

    def glock(f, dur):
        t = t_of(dur)
        return (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 3.9 * t)) * np.exp(-5 * t)

    W_CH = {"C": ("C3", ["E4", "G4"]), "F": ("F2", ["A4", "C5"]), "G7": ("G2", ["B4", "F4"]), "Am": ("A2", ["C5", "E4"]), "D7": ("D3", ["F#4", "C5"]), "G": ("G2", ["B4", "D5"])}
    # one bar = three beats; (note, beats)
    TUNE = [
        ("C", [("E5", 2), ("G5", 1)]), ("C", [("C6", 3)]), ("G7", [("B5", 2), ("A5", 1)]), ("G7", [("G5", 3)]),
        ("F", [("A5", 2), ("C6", 1)]), ("F", [("F5", 3)]), ("C", [("E5", 1), ("F5", 1), ("G5", 1)]), ("C", [("E5", 3)]),
        ("Am", [("E5", 2), ("A5", 1)]), ("Am", [("C6", 2), ("B5", 1)]), ("D7", [("A5", 2), ("F#5", 1)]), ("G", [("D5", 3)]),
        ("C", [("E5", 2), ("G5", 1)]), ("G7", [("F5", 2), ("D5", 1)]), ("C", [("C5", 3)]), ("C", [(None, 3)]),
        ("F", [("C5", 1), ("F5", 1), ("A5", 1)]), ("F", [("C6", 2), ("A5", 1)]), ("C", [("G5", 1), ("E5", 1), ("C5", 1)]), ("C", [("G5", 3)]),
        ("D7", [("F#5", 1), ("A5", 1), ("C6", 1)]), ("D7", [("D6", 2), ("C6", 1)]), ("G7", [("B5", 2), ("G5", 1)]), ("G7", [("F5", 3)]),
        ("C", [("E5", 2), ("G5", 1)]), ("C", [("C6", 3)]), ("F", [("A5", 2), ("F5", 1)]), ("Am", [("E5", 3)]),
        ("D7", [("D5", 1), ("E5", 1), ("F#5", 1)]), ("G7", [("G5", 2), ("B4", 1)]), ("C", [("C5", 3)]), ("C", [(None, 3)]),
    ]
    bar = 3 * BEAT
    pm = np.zeros(int(len(TUNE) * bar * SR) + SR)
    for b, (ch, mel) in enumerate(TUNE):
        start = b * bar
        pos = start
        for nn, beats in mel:
            if nn:
                mix_into(pm, pos, organ(freq(nn), beats * BEAT * 0.9), 0.28)
                mix_into(pm, pos, glock(freq(nn) * 2, 0.5), 0.06)
            pos += beats * BEAT
        root, upper = W_CH[ch]
        mix_into(pm, start, tuba(freq(root), BEAT), 0.5)  # oom
        for k in (1, 2):  # pah pah
            mix_into(pm, start + k * BEAT, stab([freq(x) for x in upper], BEAT * 0.6), 0.16)
        mix_into(pm, start, thump(), 0.25)
    length = int(len(TUNE) * bar * SR)
    tail = pm[length:]
    pm = pm[:length]
    pm[: len(tail)] += tail
    save("PierMusic", lowpass(pm, 5500), 0.6)

# ---------------------------------------------------------------- places (sound zones)
# Foghorn: the lighthouse's deep two-tone horn on misty mornings (3.5s)
if not ONLY or "Foghorn" in ONLY:
    fh = np.zeros(int(3.6 * SR))
    for at, f, d in ((0.0, 98, 1.5), (1.65, 82, 1.8)):
        t = t_of(d)
        x = saw(f, t) + 0.6 * saw(f * 1.005, t) + 0.4 * np.sin(2 * np.pi * f * 0.5 * t)
        mix_into(fh, at, lowpass(x, 600) * env(len(t), 0.25, 0.5), 0.6)
    save("Foghorn", lowpass(fh, 900), 0.7)

# IceCreamChime: a short original tinkly tune from the ice cream van (5s)
if not ONLY or "IceCreamChime" in ONLY:
    ic = np.zeros(int(5.2 * SR))

    def tink(f, dur):
        t = t_of(dur)
        return (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t) + 0.2 * np.sin(2 * np.pi * f * 5.4 * t)) * np.exp(-4 * t)

    tune = [("G5", 0.25), ("E5", 0.25), ("C6", 0.5), ("B5", 0.25), ("A5", 0.25), ("G5", 0.5), ("F5", 0.25), ("A5", 0.25), ("G5", 0.25), ("E5", 0.25), ("D5", 0.5), ("C5", 0.75)]
    pos = 0.0
    for nn, d in tune:
        mix_into(ic, pos, tink(freq(nn), 0.9), 0.4)
        pos += d * 1.15
    save("IceCreamChime", lowpass(ic, 7000), 0.55)

# TownLoop: birdsong in the gardens and a far-off hum of the town (loops, 12s)
if not ONLY or "TownLoop" in ONLY:
    n = int(12.25 * SR)
    hum = lowpass(lowpass(rng.uniform(-1, 1, n), 250), 400) * 2.5
    birds = np.zeros(n)
    for _ in range(26):
        at = rng.uniform(0, 11.6)
        base = rng.uniform(2600, 4200)
        for k in range(rng.integers(2, 6)):
            d = rng.uniform(0.05, 0.14)
            t = t_of(d)
            f = base * (1 + 0.25 * np.sin(np.pi * t / d)) * rng.uniform(0.9, 1.1)
            chirp = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(t), 0.01, 0.03)
            mix_into(birds, at + k * (d + 0.03), chirp, rng.uniform(0.1, 0.25))
    save("TownLoop", loop_join(hum + birds), 0.45)

# HarbourLoop: water slapping the quay and rigging clinking on masts (loops, 10s)
if not ONLY or "HarbourLoop" in ONLY:
    n = int(10.25 * SR)
    t = np.arange(n) / SR
    lap = lowpass(rng.uniform(-1, 1, n), 700) * (0.4 + 0.6 * np.sin(np.pi * t / 2.5) ** 4) * 2
    clinks = np.zeros(n)
    for _ in range(18):
        at = rng.uniform(0, 9.8)
        f = rng.uniform(1800, 2600)
        d = 0.35
        tt = t_of(d)
        x = (np.sin(2 * np.pi * f * tt) + 0.5 * np.sin(2 * np.pi * f * 2.3 * tt)) * np.exp(-14 * tt)
        mix_into(clinks, at, x, rng.uniform(0.08, 0.2))
    save("HarbourLoop", loop_join(lap + clinks), 0.45)

# ArcadeLoop: bleeps, pings and coins dropping inside the arcade (loops, 8s)
if not ONLY or "ArcadeLoop" in ONLY:
    n = int(8.25 * SR)
    al = lowpass(rng.uniform(-1, 1, n), 300) * 0.6
    notes = ["C5", "E5", "G5", "A5", "C6", "D6", "E6", "G6"]
    for _ in range(60):
        at = rng.uniform(0, 7.9)
        d = rng.uniform(0.05, 0.12)
        tt = t_of(d)
        nn = notes[rng.integers(0, len(notes))]
        mix_into(al, at, squareish(freq(nn), tt, 0.25) * env(len(tt), 0.003, 0.02), rng.uniform(0.04, 0.1))
    for _ in range(10):
        at = rng.uniform(0, 7.6)
        for k in range(rng.integers(3, 7)):
            tt = t_of(0.12)
            f = rng.uniform(3000, 4200)
            mix_into(al, at + k * rng.uniform(0.04, 0.08), np.sin(2 * np.pi * f * tt) * np.exp(-30 * tt), 0.1)
    save("ArcadeLoop", loop_join(lowpass(al, 7000)), 0.45)

# ---------------------------------------------------------------- weather
# RainLoop: steady drizzle on the prom, pattering drops over soft hiss (loops, 10s)
if not ONLY or "RainLoop" in ONLY:
    n = int(10.25 * SR)
    t = np.arange(n) / SR
    hiss = lowpass(rng.uniform(-1, 1, n), 5000) * 0.35
    hiss -= lowpass(hiss, 400)  # take the rumble out: rain is bright
    drops = np.zeros(n)
    for _ in range(1400):
        at = rng.uniform(0, 10.1)
        d = rng.uniform(0.006, 0.02)
        tt = t_of(d)
        f = rng.uniform(2500, 7000)
        mix_into(drops, at, np.sin(2 * np.pi * f * tt) * np.exp(-tt / d * 4), rng.uniform(0.05, 0.25))
    save("RainLoop", loop_join(hiss + drops), 0.4)

# StormLoop: heavy rain and gusting wind (loops, 12s)
if not ONLY or "StormLoop" in ONLY:
    n = int(12.25 * SR)
    t = np.arange(n) / SR
    rain = lowpass(rng.uniform(-1, 1, n), 7000)
    rain -= lowpass(rain, 600)
    gust = 0.5 + 0.5 * np.sin(2 * np.pi * t / 12.25 * 2) * np.sin(2 * np.pi * t / 12.25 * 3 + 1)
    wind = np.zeros(n)
    noise = rng.uniform(-1, 1, n)
    # a howl: narrow-ish band of noise that drifts in pitch with the gusts
    for cutoff, g in ((300, 1.0), (700, 0.6), (1200, 0.3)):
        band = lowpass(noise, cutoff) - lowpass(noise, cutoff * 0.6)
        wind += band * g
    wind *= 3 * (0.3 + 0.7 * gust)
    save("StormLoop", loop_join(rain * 0.6 + wind), 0.5)

# Thunder: a crack, then a long rolling rumble (one shot, 6s)
if not ONLY or "Thunder" in ONLY:
    n = int(6 * SR)
    t = np.arange(n) / SR
    noise = rng.uniform(-1, 1, n)
    crack = lowpass(noise, 4000) * np.exp(-t * 18)
    rumble = lowpass(noise, 140) * 6
    roll = np.exp(-t * 0.7) * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * t * 0.9)) * np.abs(np.sin(2 * np.pi * t * 0.37)))
    th = crack * 0.7 + rumble * roll * np.minimum(1, t * 8)
    save("Thunder", th, 0.85)

print("made", ", ".join(sorted(ONLY)) if ONLY else "everything")
