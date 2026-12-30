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
write("machinegun", shot(0.13, 0.5, 185, 7, 0.6))
write("shotgun", shot(0.5, 0.3, 90, 4) + 0.3 * shot(0.5, 0.8, 60, 6), 0.95)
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


# zombie groan: buzzy low saw with vowel-ish wobble
def groan(d, f0, seed):
    r = np.random.default_rng(seed)
    tt = t(d)
    f = f0 * (1 + 0.15 * np.sin(2 * np.pi * 2.3 * tt) + 0.05 * r.standard_normal(len(tt)).cumsum() / 300)
    ph = np.cumsum(2 * np.pi * f / SR)
    saw = 2 * ((ph / (2 * np.pi)) % 1) - 1
    x = lowpass(saw + 0.3 * r.uniform(-1, 1, len(tt)), 0.12)
    e = np.sin(np.linspace(0, np.pi, len(tt))) ** 0.7
    return x * e


write("groan1", groan(1.1, 70, 2), 0.6)
write("groan2", groan(0.9, 85, 3), 0.6)


# dog snarl/bark
def bark():
    d = 0.35
    tt = t(d)
    f = 300 * np.exp(-tt * 4)
    ph = np.cumsum(2 * np.pi * f / SR)
    x = np.sign(np.sin(ph)) * 0.6 + noise(d) * 0.7
    return lowpass(x, 0.35) * env(len(tt), 0.005, 0.3, 4)


write("bark", bark(), 0.6)

# boss roar
write("roar", groan(2.0, 45, 9) * 1.5 + lowpass(noise(2.0), 0.05) * np.sin(np.linspace(0, np.pi, int(SR * 2.0))), 0.9)

# spit
x = lowpass(noise(0.3), 0.3) * env(int(SR * 0.3), 0.01, 0.25, 3)
x *= np.sin(2 * np.pi * 8 * t(0.3)) * 0.5 + 0.5
write("spit", x, 0.6)
# slam
write("slam", lowpass(noise(0.6), 0.05) * env(int(SR * 0.6), 0.001, 0.5, 4) +
      np.sin(2 * np.pi * 50 * t(0.6)) * env(int(SR * 0.6), 0.001, 0.4, 4), 0.9)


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

# melee whoosh
d = 0.18
x = noise(d)
x = (x - lowpass(x, 0.3)) * np.sin(np.linspace(0, np.pi, int(SR * d))) ** 2
write("swing", x, 0.4)
# heavy melee impact
x = lowpass(noise(0.2), 0.12) * env(int(SR * 0.2), 0.001, 0.15, 5)
x += np.sin(2 * np.pi * 70 * t(0.2)) * env(int(SR * 0.2), 0.001, 0.15, 5)
write("thud", x, 0.8)
# trap / structure placed: ratchet clicks
x = np.zeros(int(SR * 0.25))
for k in range(4):
    i = int(k * 0.05 * SR)
    c = noise(0.015) * env(int(SR * 0.015), 0.0005, 0.015, 8)
    x[i:i + len(c)] += c
write("place", x, 0.4)
# trap snap
x = noise(0.08) * env(int(SR * 0.08), 0.0005, 0.06, 7) + 0.6 * np.sin(2 * np.pi * 1200 * t(0.08)) * env(int(SR * 0.08), 0.0005, 0.04, 8)
write("snap", x, 0.6)
# bat squeak
tt = t(0.09)
write("bat", np.sin(2 * np.pi * (3200 + 1500 * np.sin(2 * np.pi * 25 * tt)) * tt) * env(len(tt), 0.002, 0.08, 4), 0.25)
# summon chime
x = np.concatenate([np.sin(2 * np.pi * f * t(0.12)) * env(int(SR * 0.12), 0.003, 0.12, 3) for f in (330, 311, 247)])
write("summon", x, 0.4)

# grapple: zip out, clank on hit
tt = t(0.2)
write("zip", np.sin(2 * np.pi * (2000 - 6000 * tt) * tt) * 0.4 + (noise(0.2) - lowpass(noise(0.2), 0.4)) * env(len(tt), 0.002, 0.2, 2), 0.35)
x = np.sin(2 * np.pi * 900 * t(0.25)) * env(int(SR * 0.25), 0.0005, 0.2, 6) + 0.6 * np.sin(2 * np.pi * 1370 * t(0.25)) * env(int(SR * 0.25), 0.0005, 0.12, 8)
write("clank", x + 0.4 * noise(0.25) * env(int(SR * 0.25), 0.0005, 0.03, 9), 0.5)
# stim injection: hiss + rising tone
tt = t(0.6)
x = (noise(0.6) - lowpass(noise(0.6), 0.3)) * env(len(tt), 0.005, 0.3, 3) * 0.6
x += np.sin(2 * np.pi * (300 + 900 * tt) * tt) * np.sin(np.linspace(0, np.pi, len(tt))) * 0.5
write("stim", x, 0.5)
# aspiration: noise sweeping down (sucking in)
d = 0.7
tt = t(d)
x = noise(d)
out = np.zeros_like(x)
acc = 0.0
for i, v in enumerate(x):
    k = 0.5 - 0.45 * i / len(x)
    acc += k * (v - acc)
    out[i] = acc
write("vacuum", out * np.sin(np.linspace(0, np.pi, len(tt))) ** 0.5, 0.6)
# portal warp: wobbling chord
tt = t(0.45)
x = sum(np.sin(2 * np.pi * f0 * tt * (1 + 0.04 * np.sin(2 * np.pi * 14 * tt))) for f0 in (440, 554, 659))
write("portal", x * env(len(tt), 0.01, 0.45, 2), 0.4)
# minimap ping
tt = t(0.25)
write("ping", np.sin(2 * np.pi * 1320 * tt) * env(len(tt), 0.002, 0.25, 5), 0.3)
# channelling hum (build)
tt = t(0.5)
write("channel", (np.sin(2 * np.pi * 220 * tt) + 0.5 * np.sin(2 * np.pi * 331 * tt)) * np.sin(np.linspace(0, np.pi, len(tt))), 0.25)

# banshee scream: wailing, falling, detuned voices + breath
d = 1.1
tt = t(d)
f = 900 * np.exp(-tt * 0.9) + 250
ph = np.cumsum(2 * np.pi * f / SR)
x = np.sin(ph + 2 * np.sin(2 * np.pi * 7 * tt)) + 0.7 * np.sin(ph * 1.013) + 0.5 * np.sin(ph * 2.02)
x = np.tanh(1.8 * x) + 0.4 * (noise(d) - lowpass(noise(d), 0.3))
write("scream", x * np.sin(np.linspace(0, np.pi, len(tt))) ** 0.4, 0.6)
# heavy blade dragging on metal floor
d = 0.9
tt = t(d)
n = noise(d)
x = (n - lowpass(n, 0.2)) * (0.5 + 0.5 * np.sin(2 * np.pi * 17 * tt) ** 2)
x += 0.3 * np.sin(2 * np.pi * 180 * tt + 3 * np.sin(2 * np.pi * 3 * tt))
write("drag", x * np.sin(np.linspace(0, np.pi, len(tt))) ** 0.7, 0.45)

# ambient drone loop (8s, seamless: integer cycles)
d = 8.0
tt = t(d)
x = (np.sin(2 * np.pi * 41.25 * tt) + 0.6 * np.sin(2 * np.pi * 55 * tt + np.sin(2 * np.pi * 0.25 * tt))
     + 0.3 * np.sin(2 * np.pi * 82.5 * tt) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.125 * tt)))
hiss = lowpass(noise(d), 0.03)
fade = np.minimum(1, np.minimum(tt, d - tt) / 0.5)
x = x * 0.6 + hiss * 2.5 * fade
write("ambient", x, 0.35)
# robot / drone gun: short bright electric zap
tt = t(0.14)
x = np.sign(np.sin(2 * np.pi * (1800 - 9000 * tt) * tt)) * env(len(tt), 0.001, 0.14, 5)
x += 0.4 * (noise(0.14) - lowpass(noise(0.14), 0.5)) * env(len(tt), 0.001, 0.05, 6)
write("laser", x, 0.45)
# robot servo whine (alert)
tt = t(0.35)
x = np.sign(np.sin(2 * np.pi * (300 + 500 * tt / 0.35) * tt)) * 0.5 + 0.3 * np.sin(2 * np.pi * 90 * tt)
write("servo", lowpass(x, 0.3) * np.sin(np.linspace(0, np.pi, len(tt))), 0.4)
# mimic screech: shrill, rising, raspy
d = 0.6
tt = t(d)
ph = np.cumsum(2 * np.pi * (1200 + 1400 * tt / d) / SR)
x = np.tanh(3 * (np.sin(ph) + 0.6 * np.sin(ph * 1.51))) + 0.6 * (noise(d) - lowpass(noise(d), 0.3))
write("screech", x * env(len(tt), 0.01, 0.6, 2), 0.55)
# acid splat: wet burst with a hiss
d = 0.5
x = lowpass(noise(d), 0.2) * env(int(SR * d), 0.001, 0.15, 5)
x += 0.5 * (noise(d) - lowpass(noise(d), 0.6)) * env(int(SR * d), 0.02, 0.5, 2)
write("splat", x, 0.55)
# screamer wail: a long, wavering human shriek
d = 1.1
tt = t(d)
f = 900 + 500 * np.sin(2 * np.pi * 5.5 * tt) + 600 * tt / d
ph = np.cumsum(2 * np.pi * f / SR)
x = np.tanh(2.5 * (np.sin(ph) + 0.4 * np.sin(ph * 2.01))) + 0.35 * (noise(d) - lowpass(noise(d), 0.4))
write("wail", x * env(len(tt), 0.05, 1.1, 1.2), 0.55)
# bow: twang and a whoosh
d = 0.3
tt = t(d)
x = np.sin(2 * np.pi * 180 * tt) * env(len(tt), 0.001, 0.3, 9)
x += 0.5 * lowpass(noise(d), 0.15) * env(len(tt), 0.02, 0.25, 4)
write("bow", x, 0.5)
# rattle: a clatter of dry bones
d = 0.5
x = np.zeros(int(SR * d))
for k in range(14):
    at = int(rng.uniform(0, 0.42) * SR)
    n = int(0.025 * SR)
    x[at:at + n] += (noise(0.025) - lowpass(noise(0.025), 0.5)) * env(n, 0.001, 0.025, 6) * rng.uniform(0.4, 1.0)
write("rattle", x, 0.55)
# sniper rifle: a sharp crack with a long rolling tail
d = 0.9
x = (noise(d) - lowpass(noise(d), 0.5)) * env(int(SR * d), 0.0005, 0.06, 30)
x += 1.2 * lowpass(noise(d), 0.06) * env(int(SR * d), 0.002, 0.9, 4)
x += 0.6 * np.sin(2 * np.pi * 70 * t(d)) * env(int(SR * d), 0.001, 0.4, 7)
write("sniper", x, 0.7)
# gasp: a sharp, shaky intake of breath (the Death has arrived)
d = 0.75
n = int(SR * d)
air = noise(d) - lowpass(noise(d), 0.35)            # breathy hiss
air = lowpass(air, 0.5)
shape = np.clip(np.arange(n) / (0.08 * SR), 0, 1) * np.exp(-2.6 * np.arange(n) / n)
shake = 1.0 + 0.35 * np.sin(2 * np.pi * 11 * t(d))   # trembling
voice = np.sin(2 * np.pi * np.cumsum(420 + 260 * np.arange(n) / n) / SR) * 0.12  # a rising squeak in the throat
write("gasp", (air * shake + voice) * shape, 0.7)

# tension: slow, uneasy music bed for while the Death is in your area (seamless 16 s loop:
# every partial does a whole number of cycles over the loop, every pulse repeats with it)
L = 16.0
tt = t(L)
n = len(tt)
loop = lambda f: np.sin(2 * np.pi * (round(f * L) / L) * tt)  # frequency snapped to the loop
drone = 0.5 * loop(55.0) + 0.35 * loop(55.6) + 0.25 * loop(110.3) + 0.12 * loop(77.8)  # low A, beating, tritone-ish
drone *= 0.75 + 0.25 * np.sin(2 * np.pi * tt / L)        # slow breathing swell
strings = 0.10 * loop(622.0) + 0.08 * loop(880.0) + 0.06 * loop(659.0)  # high, clashing
strings *= np.clip(np.sin(2 * np.pi * tt / L - 1.2), 0, 1) ** 2         # swells once per loop
beat = np.zeros(n)
for k in range(13):  # a slow heartbeat: lub-dub every ~1.23 s
    for off, amp in ((0.0, 1.0), (0.22, 0.6)):
        at = int((k * L / 13 + off) * SR) % n
        m = int(0.18 * SR)
        idx = (at + np.arange(m)) % n
        beat[idx] += amp * np.sin(2 * np.pi * 48 * np.arange(m) / SR) * np.exp(-14 * np.arange(m) / m)
write("tension", drone * 0.6 + strings + beat * 0.9, 0.6)
# horse neigh (Conquest): a nasal, whinnying sweep up then down, with a fast vibrato
def neigh():
    own = np.random.default_rng(77)
    d = 1.1
    tt = t(d)
    f0 = 520 + 420 * np.sin(np.pi * np.clip(tt / 0.35, 0, 1) / 2) - 380 * np.clip((tt - 0.35) / 0.75, 0, 1)
    f0 *= 1.0 + 0.06 * np.sin(2 * np.pi * 17.0 * tt)  # the whinny
    ph = 2 * np.pi * np.cumsum(f0) / SR
    x = sum(np.sin(k * ph) / k ** 0.7 for k in range(1, 7))
    breath = own.uniform(-1, 1, len(tt))
    x = x + 0.6 * (breath - lowpass(breath, 0.3))
    a = np.clip(tt / 0.04, 0, 1) * np.clip((d - tt) / 0.35, 0, 1)
    snort = own.uniform(-1, 1, len(tt)) * np.exp(-((tt - 0.98) / 0.05) ** 2) * 1.5
    return np.tanh(1.6 * (x * a + lowpass(snort, 0.4)))


write("neigh", neigh(), 0.45)

# siren: an old alert horn winding up and down, twice (the extraction is called)
d = 4.6
tt = t(d)
f0 = 250 + 330 * np.clip(np.sin(np.pi * ((tt / 2.3) % 1.0)) * 1.5, 0, 1)
ph = 2 * np.pi * np.cumsum(f0) / SR
x = sum(np.sin(k * ph) / k for k in range(1, 9)) * (1 + 0.15 * np.sin(2 * np.pi * 9 * tt))
write("siren", np.tanh(1.4 * x) * np.clip(tt / 0.1, 0, 1) * np.clip((d - tt) / 0.5, 0, 1), 0.5)
# thruster: the pod's engines light, roar, and fade as it climbs away
own = np.random.default_rng(5)
d = 5.2
tt = t(d)
roar = lowpass(own.uniform(-1, 1, len(tt)), 0.12) * 3 + 0.35 * lowpass(own.uniform(-1, 1, len(tt)), 0.5)
roar += 0.7 * np.sin(2 * np.pi * 44 * tt + 2 * np.sin(2 * np.pi * 7 * tt))
write("thruster", np.tanh(1.5 * roar) * np.clip(tt / 0.7, 0.12, 1) * np.clip((d - tt) / 2.6, 0, 1), 0.9)

# chain_launch: Gold's cannon. A lock snaps, a heavy blast of air down a steel tube, and the chain runs out of its drum
def chain_launch():
    own = np.random.default_rng(21)
    d = 0.72
    tt = t(d)
    n = len(tt)
    x = np.zeros(n)

    def add(y, at, g):
        i = int(at * SR)
        y = y[:n - i]
        x[i:i + len(y)] += g * y

    add(own.uniform(-1, 1, 260) * np.exp(-np.arange(260) / 40), 0.0, 0.35)  # the lock
    u = t(0.45)
    pitch = 62 + 150 * np.exp(-u * 24)
    add(np.tanh(2.6 * np.sin(2 * np.pi * np.cumsum(pitch) / SR) * np.exp(-u * 20)), 0.012, 0.95)  # the blow
    air = own.uniform(-1, 1, len(u))
    add(lowpass(air, 0.16) * np.exp(-u * 15) * 3.0, 0.012, 0.75)
    add((air - lowpass(air, 0.35)) * np.exp(-u * 45), 0.012, 0.45)
    for f, g, fall in ((212, 0.30, 11), (497, 0.22, 14), (868, 0.15, 18), (1390, 0.10, 24)):  # the tube rings
        add(np.sin(2 * np.pi * f * u + f) * np.exp(-u * fall), 0.014, g)
    at = 0.05  # the links, one after the other, slower as it stretches
    k = 0
    while at < 0.52:
        f = own.uniform(1500, 3300)
        v = t(0.045)
        link = sum(np.sin(2 * np.pi * f * m * v + m) * np.exp(-v * 90 * m) for m in (1.0, 1.58, 2.31))
        add(link + 0.5 * own.uniform(-1, 1, len(v)) * np.exp(-v * 260), at, own.uniform(0.24, 0.42) * (1 - at) * min(1.0, 0.4 + k * 0.1))
        at += 0.013 + 0.030 * (at / 0.52) ** 2 + own.uniform(0, 0.006)
        k += 1
    drum = lowpass(own.uniform(-1, 1, n), 0.25) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * (75 * tt - 40 * tt ** 2))))  # the drum turning
    x += 0.42 * drum * np.exp(-((tt - 0.16) / 0.17) ** 2)
    return np.tanh(1.25 * x) * np.clip((d - tt) / 0.12, 0, 1)


write("chain_launch", chain_launch(), 0.92)



def bell():
    """a brass hand bell, swung five times"""
    d = 2.6
    tt = t(d)
    x = np.zeros(len(tt))
    for k, at in enumerate((0.03, 0.25, 0.46, 0.68, 0.91)):
        i = int(at * SR)
        u = t(d)[: len(x) - i]
        f0 = 1180 * (1.0 if k % 2 == 0 else 1.006)  # the clapper strikes one side, then the other
        for m, g, fall in ((0.5, 0.25, 1.9), (1.0, 1.0, 2.6), (1.19, 0.45, 3.2), (1.56, 0.35, 4.5), (2.0, 0.55, 4.8), (2.74, 0.35, 7.5), (3.76, 0.22, 11), (5.4, 0.14, 18)):
            x[i:] += (0.8 + 0.2 * (k == 4)) * g * np.sin(2 * np.pi * f0 * m * u + m) * np.exp(-u * fall) * np.clip(u / 0.0008, 0, 1)
    return np.tanh(0.55 * x) * np.clip((d - tt) / 0.25, 0, 1)


write("bell", bell(), 0.8)


print("sfx ok ->", OUT)
