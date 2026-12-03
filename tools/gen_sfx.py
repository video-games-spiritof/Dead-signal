"""Synthesize all SFX as 16-bit mono WAVs into <out>/assets/sfx."""
import os
import sys
import wave

import numpy as np

SR = 22050
OUT = os.path.join(sys.argv[1], "assets", "sfx")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.002, d=0.2, curve=4.0):
    x = np.arange(n) / SR
    att = np.clip(x / max(a, 1e-4), 0, 1)
    dec = np.exp(-curve * x / max(d, 1e-4))
    return att * dec


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def lowpass(x, k):
    """crude one-pole lowpass, k in (0,1] (smaller = darker)"""
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += k * (v - acc)
        y[i] = acc
    return y


def write(name, x, gain=0.8):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) or 1
    x = np.clip(x / peak * gain, -1, 1)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


def shot(d, k, body_hz, curve, gain=0.8):
    n = noise(d)
    x = lowpass(n, k) * env(len(n), 0.001, d, curve)
    tt = t(d)
    thump = np.sin(2 * np.pi * body_hz * tt * np.exp(-tt * 18)) * env(len(tt), 0.001, d * 0.5, curve)
    return x + 0.8 * thump


write("pistol", shot(0.22, 0.45, 160, 5))
write("shotgun", shot(0.5, 0.3, 90, 4) + 0.3 * shot(0.5, 0.8, 60, 6), 0.95)
write("mg", shot(0.11, 0.55, 190, 6), 0.7)
write("throw", lowpass(noise(0.18), 0.15) * np.sin(np.linspace(0, np.pi, int(SR * 0.18))), 0.5)

# explosion: long low rumble
d = 1.4
x = lowpass(noise(d), 0.06) * env(int(SR * d), 0.003, 1.2, 3) * 2
x += lowpass(noise(d), 0.4) * env(int(SR * d), 0.001, 0.15, 6)
write("explosion", x, 1.0)

# reload: two clicks
x = np.zeros(int(SR * 0.45))
for at, f in ((0.02, 2400), (0.3, 1800)):
    i = int(at * SR)
    c = noise(0.03) * env(int(SR * 0.03), 0.0005, 0.03, 8) + 0.5 * np.sin(2 * np.pi * f * t(0.03))
    x[i:i + len(c)] += c
write("reload", x, 0.5)

write("empty", np.sin(2 * np.pi * 1400 * t(0.04)) * env(int(SR * 0.04), 0.0005, 0.04, 9), 0.4)

# flesh hit
x = lowpass(noise(0.12), 0.25) * env(int(SR * 0.12), 0.001, 0.12, 6)
x += np.sin(2 * np.pi * 110 * t(0.12)) * env(int(SR * 0.12), 0.001, 0.1, 5)
write("hit", x, 0.6)


# alien hiss: resonant breathy noise with insect chitter
def hiss(d, centre, seed):
    r = np.random.default_rng(seed)
    tt = t(d)
    n = r.uniform(-1, 1, len(tt))
    bright = n - lowpass(n, 0.35)            # high-pass the noise
    band = lowpass(bright, centre)
    chit = (np.sin(2 * np.pi * 38 * tt) > 0.6).astype(float) * 0.8 + 0.4
    e = np.sin(np.linspace(0, np.pi, len(tt))) ** 0.6
    return band * chit * e


write("hiss1", hiss(0.9, 0.5, 2), 0.55)
write("hiss2", hiss(0.7, 0.35, 3), 0.55)


# stalker screech: falling FM shriek
def screech():
    d = 0.45
    tt = t(d)
    f = 1500 * np.exp(-tt * 2.5) + 600
    ph = np.cumsum(2 * np.pi * f / SR)
    x = np.sin(ph + 3 * np.sin(2 * np.pi * 70 * tt)) + 0.4 * noise(d)
    return np.tanh(2 * x) * env(len(tt), 0.005, 0.4, 3)


write("screech", screech(), 0.5)


# brood mother roar: low FM growl + gurgle + chitter
def roar(d):
    tt = t(d)
    f = 55 * (1 + 0.2 * np.sin(2 * np.pi * 3 * tt))
    ph = np.cumsum(2 * np.pi * f / SR)
    x = np.sin(ph + 4 * np.sin(ph * 2.01)) + 0.5 * lowpass(noise(d), 0.08)
    x += 0.3 * hiss(d, 0.4, 11)
    return np.tanh(1.5 * x) * np.sin(np.linspace(0, np.pi, len(tt))) ** 0.5


write("roar", roar(2.0), 0.9)

# spit
x = lowpass(noise(0.3), 0.3) * env(int(SR * 0.3), 0.01, 0.25, 3)
x *= np.sin(2 * np.pi * 8 * t(0.3)) * 0.5 + 0.5
write("spit", x, 0.6)
# slam
write("slam", lowpass(noise(0.6), 0.05) * env(int(SR * 0.6), 0.001, 0.5, 4) +
      np.sin(2 * np.pi * 50 * t(0.6)) * env(int(SR * 0.6), 0.001, 0.4, 4), 0.9)

# player hurt: harsh short distorted tone
tt = t(0.25)
write("hurt", np.tanh(4 * np.sin(2 * np.pi * 180 * tt * (1 - tt))) * env(len(tt), 0.001, 0.25, 5), 0.6)

# terminal beeps
tt = t(0.12)
write("beep", np.sign(np.sin(2 * np.pi * 880 * tt)) * env(len(tt), 0.002, 0.12, 6), 0.3)
x = np.concatenate([np.sin(2 * np.pi * f * t(0.12)) * env(int(SR * 0.12), 0.003, 0.12, 3) for f in (523, 659, 784, 1046)])
write("online", x, 0.5)
x = np.concatenate([np.sin(2 * np.pi * f * t(0.15)) * env(int(SR * 0.15), 0.003, 0.15, 3) for f in (392, 523, 659, 784, 1046)])
write("levelup", x, 0.5)
tt = t(0.2)
write("heal", np.sin(2 * np.pi * (500 + 600 * tt / 0.2) * tt) * env(len(tt), 0.005, 0.2, 2), 0.4)
write("denied", np.sign(np.sin(2 * np.pi * 160 * t(0.25))) * env(int(SR * 0.25), 0.002, 0.25, 2), 0.3)

# footstep (metal)
x = lowpass(noise(0.07), 0.5) * env(int(SR * 0.07), 0.0005, 0.06, 7) + \
    0.3 * np.sin(2 * np.pi * 900 * t(0.07)) * env(int(SR * 0.07), 0.0005, 0.03, 8)
write("step", x, 0.25)

# ambient drone loop (8s, seamless: integer cycles)
d = 8.0
tt = t(d)
x = (np.sin(2 * np.pi * 41.25 * tt) + 0.6 * np.sin(2 * np.pi * 55 * tt + np.sin(2 * np.pi * 0.25 * tt))
     + 0.3 * np.sin(2 * np.pi * 82.5 * tt) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.125 * tt)))
hiss = lowpass(noise(d), 0.03)
fade = np.minimum(1, np.minimum(tt, d - tt) / 0.5)
x = x * 0.6 + hiss * 2.5 * fade
write("ambient", x, 0.35)
print("sfx ok ->", OUT)
