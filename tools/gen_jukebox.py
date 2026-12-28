"""What the diner's jukebox plays (scripts/jukebox.gd), and the creak of the park's swing. The song is ours: a slow
dance in 12/8, piano triplets, bass, vibraphone and brushes, eight bars played twice. Then it goes through a
small tired loudspeaker, on a record that crackles, wavers and skips a little.

    cd tools && python3 gen_jukebox.py ..      -> assets/music/jukebox.ogg, assets/sfx/creak.wav
Needs NumPy and ffmpeg."""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
ROOT = sys.argv[1]
rng = np.random.default_rng(58)
BEAT = 60.0 / 66
BARS = 16
LOOP = int(round(BARS * 4 * BEAT * SR))
NOTES = {n: i for i, n in enumerate(["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"])}


def hz(name):
    return 440.0 * 2 ** ((NOTES[name[:-1]] + 12 * (int(name[-1]) + 1) - 69) / 12)


def tone(f, d, parts, fall, attack=0.004):
    x = np.arange(int(SR * d)) / SR
    y = sum(a * np.sin(2 * np.pi * f * m * x) * np.exp(-x * fall * (1 + .35 * (m - 1))) for m, a in parts)
    return y * np.clip(x / attack, 0, 1) * np.clip((d - x) / .04, 0, 1)


mix = np.zeros(LOOP)


def put(y, beat, gain):  # what runs past the end comes back at the start: it loops
    np.add.at(mix, (int(beat * BEAT * SR) + np.arange(len(y))) % LOOP, y * gain)


CHANGES = [
    (["F2", "A2", "C3"], ["A3", "C4", "F4"]), (["D2", "F2", "A2"], ["A3", "D4", "F4"]),
    (["G2", "Bb2", "D3"], ["Bb3", "D4", "G4"]), (["C2", "E2", "G2"], ["Bb3", "E4", "G4"]),
    (["F2", "A2", "C3"], ["A3", "C4", "F4"]), (["Bb1", "D2", "F2"], ["Bb3", "Db4", "F4"]),
    (["A1", "D2", "D2"], ["A3", "C4", "Gb4"]), (["G1", "C2", "E2"], ["Bb3", "D4", "E4"]),
]
T = 1 / 3
TUNE = [  # beat, note, how long
    (0, "C5", 1.6), (2, "A4", .6), (2 + 2 * T, "C5", 1), (4, "D5", 1.4), (5 + 2 * T, "F5", .6), (6, "E5", 1), (7, "D5", .9),
    (8, "D5", 1.6), (10, "Bb4", .7), (10 + 2 * T, "D5", 1), (12, "C5", 2.4), (15, "G4", .5), (15 + 2 * T, "A4", .4),
    (16, "C5", 1.3), (17 + 2 * T, "F5", 1.4), (19, "A5", .9), (20, "G5", .9), (21, "F5", .9), (22, "Db5", 1.8),
    (24, "C5", 1.2), (25 + 2 * T, "A4", .6), (26, "D5", 1.6), (28, "C5", 1), (29, "Bb4", .8), (30, "G4", 1.8),
]
for bar in range(BARS):
    low, chord = CHANGES[bar % 8]
    for k in range(4):
        b = bar * 4 + k
        put(np.tanh(1.4 * tone(hz(low[[0, 0, 1, 2][k]]), BEAT * .9, [(1, 1), (2, .4), (3, .1)], 2.6, .008)), b, .42)
        for t in range(3):
            for n in chord:
                put(tone(hz(n), .5, [(1, 1), (2, .5), (3, .25), (4, .12)], 5.5, .003), b + t * T, .085 if t else .11)
        n = rng.normal(0, 1, int(SR * .22))
        put(n * np.exp(-np.arange(len(n)) / SR * 17), b, .030 if k % 2 == 0 else .075)
for again in (0, 32):
    for b, n, d in TUNE:
        x = np.arange(int(SR * (d * BEAT + .5))) / SR
        y = tone(hz(n), d * BEAT + .5, [(1, 1), (4, .16)], 1.3, .012) * (1 + .3 * np.sin(2 * np.pi * 5.2 * x))
        put(y, b + again + rng.uniform(0, .02), .30)
        if again:
            put(tone(hz(n[:-1] + str(int(n[-1]) - 1)), .7, [(1, 1), (2, .5), (3, .2)], 3.5), b + again, .10)

# the record wavers: whole turns of it in the loop, so that it still loops
t = np.arange(LOOP) / LOOP
turns = round(LOOP / SR * .75)
at = np.arange(LOOP) + 90 * np.sin(2 * np.pi * turns * t) + 160 * np.sin(2 * np.pi * 5 * t)
mix = np.interp(at % LOOP, np.arange(LOOP), mix)
# a small loudspeaker: nothing under 260 Hz, little over 3400
f = np.fft.rfftfreq(LOOP, 1 / SR)
box = 1 / (1 + (260 / np.maximum(f, 1)) ** 4) / (1 + (f / 3400) ** 4) * (1 + .9 * np.exp(-((f - 1100) / 420) ** 2))
mix = np.fft.irfft(np.fft.rfft(mix) * box, LOOP)
mix = np.tanh(mix / np.abs(mix).max() * 2.2)
# dust, a scratch that comes back at each turn, a bad contact
noise = np.fft.irfft(np.fft.rfft(rng.normal(0, 1, LOOP)) * (1 / (1 + (900 / np.maximum(f, 1)) ** 2) / (1 + (f / 6000) ** 4)), LOOP)
mix += .012 * noise / noise.std()
for i, g in [(int(k), rng.uniform(.03, .22)) for k in rng.uniform(0, LOOP, 520)] + [(int((k + .37) * LOOP / turns), .16) for k in range(turns)]:
    n = rng.normal(0, 1, 60) * np.exp(-np.arange(60) / 9)
    mix[np.arange(i, i + 60) % LOOP] += n * g
for c in rng.uniform(.05, .95, 7):
    i = int(c * LOOP)
    w = int(rng.uniform(.03, .10) * SR)
    mix[i:i + w] *= .15
mix *= .8 / np.abs(mix).max()


def save(path, x):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


tmp = os.path.join(ROOT, "jukebox_tmp.wav")
save(tmp, mix)
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-ar", "32000", "-c:a", "libvorbis", "-q:a", "2", "-map_metadata", "-1", os.path.join(ROOT, "assets", "music", "jukebox.ogg")], check=True)
os.remove(tmp)

# rusty rings that rub: a row of small sticks and slips, going up then down
d = .62
x = np.arange(int(SR * d)) / SR
pitch = 520 + 260 * np.sin(np.pi * x / d) ** 1.5 + 14 * np.cumsum(rng.normal(0, 1, len(x))) / 60
rate = 62 + 40 * np.sin(np.pi * x / d)
stick = (1 - np.cumsum(rate) / SR % 1) ** 3
y = sum(a * np.sin(2 * np.pi * np.cumsum(pitch * m) / SR + m) for m, a in [(1, 1), (2.02, .7), (3.05, .5), (4.7, .3)])
y = y * stick * np.sin(np.pi * x / d) ** .8 + .05 * rng.normal(0, 1, len(x)) * stick
save(os.path.join(ROOT, "assets", "sfx", "creak.wav"), .6 * y / np.abs(y).max())
