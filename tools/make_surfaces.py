"""What the maps are made of: assets/textures/surfaces.png, one square per material, one below the other (LAYERS; the
same numbers as in scripts/view/bake.gd). Each square repeats without a seam and covers 4 x 4 tiles of the game.
  red: lighter or darker than the colour it's put on (128: the same) - green, blue: which way the surface leans -
  alpha: where what's underneath shows (bare metal, rust, cracks), from 48
The first one isn't a material: large stains laid over everything (red: dirt, green: rust, blue: damp, alpha: cracks).
  python3 tools/make_surfaces.py        (numpy, scipy, Pillow)"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
N = 512
rg = np.random.default_rng(11)
Y, X = np.mgrid[0:N, 0:N] / N                    # 0 to 1 over 4 tiles
fx = np.fft.fftfreq(N) * N; FX, FY = np.meshgrid(fx, fx)


def noise(lo, hi, slope=1., sx=1., sy=1.):
    """smooth noise that repeats: waves from lo to hi per square; sx, sy stretch it. Mean 0, spread 1"""
    f = np.hypot(FX * sx, FY * sy); a = np.where((f >= lo) & (f <= hi), 1 / np.maximum(f, 1e-6) ** slope, 0)
    z = np.fft.ifft2(np.fft.fft2(rg.normal(size=(N, N))) * a).real; return (z - z.mean()) / z.std()


def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def blur(z, s): return nd.gaussian_filter(z, s, mode='wrap')


def scratches(n, long, wide=.8, ang=None):
    z = np.zeros((N, N))
    for _ in range(n):
        a = rg.uniform(0, np.pi) if ang is None else rg.normal(ang, .08); l = rg.uniform(.3, 1) * long; t = np.arange(0, l, .5); b = rg.normal(0, .0012)
        x = rg.uniform(0, N) + np.cos(a + b * t) * t; y = rg.uniform(0, N) + np.sin(a + b * t) * t; z[y.astype(int) % N, x.astype(int) % N] = rg.uniform(.4, 1)
    return np.clip(blur(z, wide) * 2.2 * wide, 0, 1)


def cells(n, seed=0):
    """distance to the nearest and to the second nearest of n points, and which one it is"""
    r = np.random.default_rng(seed); p = r.uniform(0, 1, (n, 2)); d = np.full((2, N, N), 9.); who = np.zeros((N, N), int)
    for i, (px, py) in enumerate(p):
        dx = np.abs(X - px); dy = np.abs(Y - py); q = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy)); m = q < d[0]
        d[1] = np.where(m, d[0], np.minimum(d[1], q)); d[0] = np.where(m, q, d[0]); who = np.where(m, i, who)
    return d[0], d[1], who


def cracks(n, wide, seed, much):
    a, b, _ = cells(n, seed); w = noise(2, 40, 1.2) * .006; line = 1 - ss(0, wide, np.abs(b - a + w)); return line * ss(1 - much, 1.4 - much, noise(1, 5) * .5 + .5)


def layer(tone, height, under, deep=1.):
    """tone: about -1 to 1; height: in 1/100 of a tile"""
    h = height * deep * (N / 4) / 100; gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    k = 1 / np.sqrt(1 + gx * gx + gy * gy); return np.stack([128 + 127 * np.clip(tone, -1, 1), 128 - 127 * gx * k, 128 - 127 * gy * k, 255 * np.clip(under, 0, 1)], -1)


fine = noise(60, 250, .3); mid = noise(12, 70, .8); broad = noise(2, 12, 1.2)
L = []
# 0 stains
L.append(np.stack([255 * ss(-1.6, 1.8, noise(1, 24, 1.3)), 255 * ss(.7, 1.9, noise(2, 60, 1.1)), 255 * ss(.75, 1.15, noise(1, 14, 1.8)), 255 * cracks(26, .010, 5, .45)], -1))
# 1 painted metal: scratched, chipped
chips = ss(1.75, 1.95, noise(8, 140, .9) + .45 * broad); s = scratches(150, 90, .7)
L.append(layer(.05 * mid + .05 * fine + .13 * broad - .22 * ss(.05, .5, blur(chips, 1.6)), .10 * mid + .05 * fine - 1.4 * blur(chips, .8) - 1.0 * s, np.maximum(chips, s * .75)))
# 2 bare steel: brushed, rusting
br = noise(20, 250, .3, .06, 1.); rust = ss(.75, 1.5, noise(4, 120, 1.) + .4 * broad)
L.append(layer(.16 * br + .16 * broad + .10 * scratches(120, 120), .22 * br + rust * (.9 * fine + .9 * mid), rust))
# 3 wood: grain along X, a few knots
w = noise(1, 5, 1.) * .035; kn = sum(np.exp(-((np.minimum(abs(X - a), 1 - abs(X - a)) * 1.0) ** 2 + (np.minimum(abs(Y - b), 1 - abs(Y - b)) * 2.6) ** 2) / .0011) for a, b in rg.uniform(0, 1, (7, 2)))
g = np.sin(2 * np.pi * (22 * (Y + w * .6) + 1.6 * kn)); st = noise(12, 250, .5, .035, 1.); split = ss(1.7, 2.3, noise(20, 200, .6, .03, 1.))
L.append(layer(.24 * g + .22 * st + .14 * broad - .5 * np.clip(kn, 0, 1), .8 * g + .8 * st - 3. * split, split))
# 4 stone, concrete: pitted, cracked
pits = ss(1.5, 2.2, noise(30, 160, .5)); cr = cracks(34, .009, 8, .55)
L.append(layer(.16 * mid + .10 * fine + .22 * broad - .4 * pits, 1.1 * mid + .5 * fine + 1.2 * broad - 3. * pits - 4. * blur(cr, .7), np.maximum(cr, pits * .5)))
# 5 cloth: woven, creased
wv = np.sin(2 * np.pi * 128 * X) * np.sign(np.sin(2 * np.pi * 64 * Y)) * .5 + np.sin(2 * np.pi * 128 * Y) * .5; fold = np.abs(noise(2, 14, 1.4)); dirt = ss(.8, 1.7, noise(2, 40, 1.1))
L.append(layer(.10 * wv + .12 * mid - .16 * np.exp(-fold * 6), .25 * wv + 5. * np.tanh(fold * 1.5) + .4 * mid, dirt * .7))
# 6 glazed tiles, enamel, glass: smooth, smeared, a few cracks
hc = cracks(20, .006, 21, .35); sm = noise(3, 60, 1., .5, 1.)
L.append(layer(.07 * sm + .10 * broad, .10 * mid - 1.8 * blur(hc, .7), np.maximum(hc, ss(1.6, 2.2, noise(5, 60, 1.)) * .5)))
# 7 earth, sand: grains and stones
a, b, who = cells(420, 3); r_ = np.random.default_rng(4).uniform(0, 1, 420)[who]; stones = ss(0, .012, b - a) * (r_ > .72) * ss(.030, .008, a)
L.append(layer(.20 * mid + .22 * fine + .22 * broad + .30 * stones * (r_ * 2 - 1.3), 2.0 * mid + 1.0 * fine + 1.6 * broad + 4.5 * blur(stones, 1.), ss(.6, 1.6, -broad) * .5))
# 8 what grows on the bridge: bubbles and veins
a, b, who = cells(260, 9); bub = np.sqrt(np.clip(1 - (a / .032) ** 2, 0, 1)); vein = np.exp(-np.abs(noise(2, 14, 1.2)) * 9)
L.append(layer(.30 * bub - .15 + .10 * fine + .25 * vein, 4. * bub + 3. * blur(vein, 1.5) + .4 * mid, vein))
# 9 asphalt
a, b, who = cells(1500, 12); t = np.random.default_rng(5).uniform(-1, 1, 1500)[who]; g9 = ss(0, .006, b - a)
L.append(layer(.24 * t * g9 + .14 * broad + .10 * fine, 1.3 * g9 * (1 + .5 * t) + .4 * fine + .8 * broad, cracks(18, .008, 14, .6)))
# 10 tread plate: raised bars, worn on top
u = (X + Y) * 20; v = (X - Y) * 20; iu, iv = np.floor(u), np.floor(v); alt = ((iu + iv) % 2) > 0; pu, pv = u - iu - .5, v - iv - .5
lon, lat = np.where(alt, pu, pv), np.where(alt, pv, pu); lug = ss(.17, .06, np.hypot(np.maximum(np.abs(lon) - .26, 0), lat)); worn = ss(-.3, 1.2, broad); s = scratches(170, 80, .7)
L.append(layer(.20 * lug * worn + .10 * mid + .16 * broad + .06 * fine - .10 * (1 - lug), 3.2 * lug + .25 * mid - .8 * s, np.maximum(ss(1.0, 1.6, noise(5, 100, 1.) + .3 * broad), lug * worn * .35)))
# 11 blocks: rows of cut stone, half a tile high and one tile long
r = np.floor(Y * 8); bx = X * 4 + .5 * (r % 2) + .035 * np.sin(r * 2.4); ix = np.floor(bx) % 4; ex = np.minimum(bx % 1, 1 - bx % 1); ey = np.minimum((Y * 8) % 1, 1 - (Y * 8) % 1) * .5
e = np.minimum(ex, ey) + .006 * mid; face = ss(.012, .050, e); tn = np.random.default_rng(6).uniform(-1, 1, (8, 4))[r.astype(int), ix.astype(int)]; pits = ss(1.6, 2.3, noise(25, 130, .5))
L.append(layer((.20 * tn + .13 * mid + .08 * fine + .12 * broad - .35 * pits) * face - .62 * (1 - face), 5. * face + 1.0 * mid + .5 * fine + 1.0 * tn * face - 2.5 * pits, np.maximum(1 - face, .6 * pits)))
# 12 rubber, leather, plastic
a, b, _ = cells(1100, 17); L.append(layer(.08 * mid + .12 * broad - .10 * (1 - ss(0, .008, b - a)), .7 * ss(0, .012, b - a) + .2 * mid, scratches(60, 60, .8) * .6))
for one in L: one[..., 3] = 48 + one[..., 3] * 207 / 255  # never see-through: Godot repaints what is (the shader takes the 48 off)
out = np.concatenate(L).clip(0, 255).round().astype(np.uint8)
at = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'textures', 'surfaces.png'); Image.fromarray(out, 'RGBA').save(at); print(len(L), 'materials', os.path.getsize(at) // 1024, 'KB')
