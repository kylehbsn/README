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
print("made Music, Purchase, CashCollect, Squawk, Rush")
