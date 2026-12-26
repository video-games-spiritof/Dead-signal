"""The music and the sounds of a safe being opened (scripts/won_menu.gd): a small swing tune of our own, for a casino
floor: walking bass, piano, vibraphone and brushes, 16 bars that loop. Then a reel's tick, its stop and the jackpot.

    cd tools && python3 gen_casino.py ..      -> assets/music/casino.ogg, assets/sfx/reel_*.wav, jackpot.wav
Needs NumPy and ffmpeg."""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
ROOT = sys.argv[1]
rng = np.random.default_rng(7)
BPM = 152
BEAT = 60.0 / BPM
BARS = 16
LOOP = int(round(BARS * 4 * BEAT * SR))
NOTES = {n: i for i, n in enumerate(["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"])}


def hz(name):
    return 440.0 * 2 ** ((NOTES[name[:-1]] + 12 * (int(name[-1]) + 1) - 69) / 12)


def tone(f, d, parts, fall, attack=0.004):
    x = np.arange(int(SR * d)) / SR
    y = sum(a * np.sin(2 * np.pi * f * m * x) * np.exp(-x * fall * (1 + .35 * (m - 1))) for m, a in parts)
    return y * np.clip(x / attack, 0, 1) * np.clip((d - x) / .02, 0, 1)


def vibes(f, d=1.3):
    x = np.arange(int(SR * d)) / SR
    return tone(f, d, [(1, 1), (4, .28), (10, .05)], 3.2) * (1 + .22 * np.sin(2 * np.pi * 5.5 * x))


def piano(f, d=.5):
    return tone(f, d, [(1, 1), (2, .55), (3, .3), (4, .18), (5, .1), (6, .06)], 5.0, .003)


def bass(f, d):
    return np.tanh(1.5 * tone(f, d, [(1, 1), (2, .45), (3, .16)], 3.0, .008))


def brush(d, bright, fall):
    n = rng.normal(0, 1, int(SR * d))
    n = np.diff(n, prepend=0) if bright else np.convolve(n, np.ones(5) / 5, "same")
    x = np.arange(len(n)) / SR
    return n * np.exp(-x * fall) * np.clip(x / .003, 0, 1)


mix = np.zeros((LOOP, 2))


def put(y, beat, gain, pan=0.0):
    """swing: the second half of a beat comes late. What runs past the end comes back at the start: it loops"""
    whole = np.floor(beat)
    part = beat - whole
    at = whole + (part * 4 / 3 if part <= .5 else 2 / 3 + (part - .5) * 2 / 3)
    i = (int(at * BEAT * SR) + np.arange(len(y))) % LOOP
    np.add.at(mix[:, 0], i, y * gain * np.sqrt((1 - pan) / 2))
    np.add.at(mix[:, 1], i, y * gain * np.sqrt((1 + pan) / 2))


# each bar: the bass's four steps, the chord on the piano
CHANGES = [
    (["Bb1", "D2", "F2", "G2"], ["D4", "F4", "G4", "C5"]),
    (["G1", "B1", "D2", "F2"], ["B3", "F4", "Ab4", "Eb5"]),
    (["C2", "Eb2", "G2", "Bb2"], ["Bb3", "D4", "Eb4", "G4"]),
    (["F2", "Eb2", "C2", "A1"], ["A3", "Eb4", "G4", "D5"]),
    (["Bb1", "D2", "F2", "Ab2"], ["Ab3", "C4", "D4", "G4"]),
    (["Eb2", "G2", "E2", "Db2"], ["G3", "Bb3", "Db4", "F4"]),
    (["F2", "D2", "G1", "B1"], ["B3", "F4", "Ab4", "D5"]),
    (["C2", "G2", "F2", "A1"], ["A3", "Eb4", "G4", "C5"]),
]
# (beat, note): question and answer, sixteen bars
TUNE = [
    (0, "D5"), (.5, "F5"), (1, "G5"), (1.5, "Bb5"), (2.5, "G5"), (3, "F5"),
    (4.5, "Ab5"), (5, "G5"), (5.5, "F5"), (6.5, "D5"),
    (8, "Eb5"), (8.5, "G5"), (9.5, "Bb5"), (10, "A5"), (10.5, "G5"), (11.5, "Eb5"),
    (12.5, "D5"), (13, "C5"), (13.5, "A4"), (14.5, "C5"),
    (16, "D5"), (16.5, "F5"), (17.5, "Ab5"), (18.5, "C6"), (19.5, "Ab5"),
    (20, "G5"), (20.5, "Bb5"), (21.5, "Db6"), (22.5, "Bb5"), (23, "G5"),
    (24, "F5"), (24.5, "D5"), (25.5, "B4"), (26.5, "D5"), (27, "F5"),
    (28, "Eb5"), (28.5, "G5"), (29, "C6"), (29.5, "A5"), (30.5, "F5"),
    (32, "D5"), (32.5, "F5"), (33, "G5"), (33.5, "Bb5"), (34.5, "D6"),
    (36.5, "B5"), (37, "Ab5"), (37.5, "F5"), (38.5, "D5"), (39.5, "F5"),
    (40, "G5"), (40.5, "Bb5"), (41, "C6"), (41.5, "Eb6"), (42.5, "C6"), (43, "Bb5"),
    (44, "A5"), (44.5, "C6"), (45.5, "Eb5"), (46.5, "F5"),
    (48, "D6"), (48.5, "C6"), (49, "Bb5"), (49.5, "Ab5"), (50.5, "F5"),
    (52, "G5"), (52.5, "Bb5"), (53, "E5"), (53.5, "Bb5"), (54.5, "Db6"),
    (56, "D6"), (56.5, "Bb5"), (57.5, "F5"), (58, "Ab5"), (58.5, "B5"),
    (60, "C6"), (60.5, "A5"), (61, "F5"), (61.5, "Eb5"), (62.5, "C5"),
]
for bar in range(BARS):
    steps, chord = CHANGES[bar % 8]
    for k in range(4):
        b = bar * 4 + k
        put(bass(hz(steps[k]), BEAT * .95), b, .50)
        put(brush(.16, True, 26), b, .040, .3)  # ride: 1, 2-and, 3, 4-and
        if k % 2 == 1:
            put(brush(.10, True, 40), b + .5, .032, .3)
            put(brush(.20, False, 18), b, .17, -.2)
            put(brush(.03, True, 90), b, .10, .15)
    for b in ([.5, 2.5] if bar % 2 == 0 else [1.5, 3]):  # the piano answers off the beat
        for n in chord:
            put(piano(hz(n), .30), bar * 4 + b, .075, -.35)
for b, n in TUNE:
    put(vibes(hz(n)), b, .20 + rng.uniform(-.02, .02), .25)
    if b >= 32:  # second time round, the piano an octave under
        put(piano(hz(n[:-1] + str(int(n[-1]) - 1)), .35), b, .10, -.25)

# a small room around it
wet = np.zeros_like(mix)
for d, g in [(.023, .30), (.037, .24), (.061, .17), (.089, .11), (.13, .07)]:
    wet += g * np.roll(mix[:, ::-1], int(d * SR), axis=0)
mix = np.tanh((mix + .5 * wet) * 1.15)
mix *= .82 / np.abs(mix).max()


def save(path, x, sr=SR):
    with wave.open(path, "wb") as w:
        w.setnchannels(1 if x.ndim == 1 else 2)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


tmp = os.path.join(ROOT, "casino_tmp.wav")
save(tmp, mix)
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", os.path.join(ROOT, "assets", "music", "casino.ogg")], check=True)
os.remove(tmp)


def add(y, z, at, g):
    i = int(at * SR)
    y[i:i + len(z)] += g * z[:max(0, len(y) - i)]


tick = tone(1900, .035, [(1, 1), (2.7, .5)], 120, .001)
stop = np.zeros(int(SR * .7))
add(stop, brush(.05, False, 60), 0, 1.0)
for k, n in enumerate(["G5", "D6"]):
    add(stop, vibes(hz(n), .6), k * .05, .6)
win = np.zeros(int(SR * 2.2))
for k, n in enumerate(["Bb4", "D5", "F5", "Bb5", "D6", "F6", "Bb6"]):
    add(win, vibes(hz(n), 1.2), k * .07, .5)
for k in range(26):  # coins
    f = rng.uniform(2600, 4200)
    add(win, tone(f, .16, [(1, 1), (1.51, .7), (2.3, .4)], 26, .001), .35 + k * .055 + rng.uniform(0, .03), .22)
for name, y, g in [("reel_tick", tick, .4), ("reel_stop", stop, .7), ("jackpot", win, .75)]:
    save(os.path.join(ROOT, "assets", "sfx", name + ".wav"), (y / np.abs(y).max() * g)[::2], SR // 2)
print("loop %.2f s" % (LOOP / SR))
