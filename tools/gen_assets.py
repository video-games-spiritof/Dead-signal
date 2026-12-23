"""Generate every sprite for DEAD SIGNAL into <out>/assets/sprites."""
import math
import os
import random
import sys

from PIL import Image, ImageDraw

import player_art

OUT = os.path.join(sys.argv[1], "assets", "sprites")
os.makedirs(OUT, exist_ok=True)
rng = random.Random(7)

OUTLINE = (10, 7, 9, 255)


def rgba(c, a=255):
    return (c[0], c[1], c[2], a)


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def outline(im, col=OUTLINE):
    """1px outline around every opaque pixel (4-neighbour)."""
    w, h = im.size
    px = im.load()
    out = im.copy()
    po = out.load()
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 0 and px[nx, ny][:3] != col[:3]:
                        po[x, y] = col
                        break
    return out


def save(im, name):
    im.save(os.path.join(OUT, name))


def strip(frames):
    w, h = frames[0].size
    s = new(w * len(frames), h)
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    return s


def dots(d, pts, col):
    for p in pts:
        d.point(p, fill=rgba(col))


# ---------------------------------------------------------------- player
HERO_PALETTES = {
    "red": {},  # the original rust-red engineer
    "green": {"h": (28, 50, 30), "H": (52, 96, 48), "L": (112, 162, 80),
              "c": (255, 196, 60), "C": (255, 240, 190),
              "a": (26, 40, 26), "A": (58, 92, 52), "B": (98, 140, 74), "r": (178, 146, 40)},
    "white": {"h": (118, 114, 124), "H": (194, 190, 198), "L": (238, 236, 242),
              "c": (186, 110, 255), "C": (240, 214, 255),
              "a": (96, 92, 104), "A": (172, 168, 180), "B": (218, 216, 226), "r": (116, 40, 140),
              "j": (40, 30, 50), "s": (60, 20, 80)},
    "purple": {"h": (40, 18, 56), "H": (74, 34, 102), "L": (122, 64, 160),  # the masked assassin
               "c": (230, 90, 255), "C": (250, 210, 255), "v": (14, 6, 20),
               "a": (28, 16, 38), "A": (56, 32, 74), "B": (92, 56, 118), "r": (170, 60, 200),
               "j": (18, 10, 26), "s": (70, 20, 90)},
}


def make_player():
    f = player_art.frames()
    order = ["down_0", "down_1", "down_0", "down_2",
             "up_0", "up_1", "up_0", "up_2",
             "side_0", "side_1", "side_2", "side_1"]
    for hero, swap in HERO_PALETTES.items():
        pal = dict(player_art.PAL)
        pal.update(swap)
        sheet = new(32 * 4, 32 * 3)  # rows: down, up, side(right)
        for i, k in enumerate(order):
            im = new(32, 32)
            for y, row in enumerate(f[k]):
                for x, ch in enumerate(row):
                    c = pal[ch]
                    if c:
                        im.putpixel((x, y), rgba(c))
            if k.startswith("down"):
                # vertical ridges on the dome, Dead Space style
                for y in range(2, 7):
                    for x in (12, 19):
                        if im.getpixel((x, y))[:3] == pal["H"]:
                            im.putpixel((x, y), rgba(pal["h"]))
            sheet.paste(im, ((i % 4) * 32, (i // 4) * 32))
        save(sheet, "player_%s.png" % hero)


# ---------------------------------------------------------------- zombie
Z = {
    "skin": (170, 165, 140), "skin_l": (208, 202, 176), "skin_d": (110, 106, 85),
    "meat": (125, 29, 29), "blood": (181, 42, 42), "bone": (230, 220, 192),
    "bone_d": (168, 156, 126), "suit": (47, 58, 68), "suit_l": (74, 88, 102),
    "eye": (232, 210, 80), "void": (0, 0, 0),
}


def zombie_frame(step, attack=False):
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    bob = 1 if step % 2 else 0
    # legs
    lx = [(-2, 2), (0, 0), (2, -2), (0, 0)][step % 4]
    d.rectangle([12 + lx[0], 23, 13 + lx[0], 29], fill=rgba(Z["suit"]))
    d.rectangle([16 + lx[1], 23, 17 + lx[1], 29], fill=rgba(Z["suit_l"]))
    d.rectangle([11 + lx[0], 29, 14 + lx[0], 30], fill=rgba(Z["skin_d"]))
    d.rectangle([15 + lx[1], 29, 18 + lx[1], 30], fill=rgba(Z["skin_d"]))
    # back arm (limp)
    d.line([(11, 17 + bob), (9, 24 + bob)], fill=rgba(Z["skin_d"]), width=2)
    # hunched torso
    d.ellipse([9, 14 + bob, 21, 25 + bob], fill=rgba(Z["suit"]))
    d.ellipse([12, 15 + bob, 20, 22 + bob], fill=rgba(Z["suit_l"]))
    d.polygon([(14, 17 + bob), (18, 16 + bob), (17, 22 + bob), (13, 21 + bob)], fill=rgba(Z["meat"]))
    dots(d, [(15, 18 + bob), (16, 20 + bob), (14, 21 + bob)], Z["bone"])  # exposed ribs
    # head - big, hanging forward
    hy = 3 + bob
    d.ellipse([12, hy, 28, hy + 14], fill=rgba(Z["skin"]))
    d.ellipse([14, hy + 1, 26, hy + 8], fill=rgba(Z["skin_l"]))
    d.chord([12, hy, 28, hy + 14], 110, 250, fill=rgba(Z["skin_d"]))
    # eye socket
    d.rectangle([22, hy + 5, 24, hy + 7], fill=rgba(Z["void"]))
    d.point((23, hy + 6), fill=rgba(Z["eye"]))
    d.rectangle([17, hy + 5, 18, hy + 6], fill=rgba(Z["void"]))
    # split jaw
    d.polygon([(19, hy + 10), (28, hy + 9), (27, hy + 15), (20, hy + 13)], fill=rgba(Z["meat"]))
    dots(d, [(21, hy + 10), (23, hy + 10), (25, hy + 10), (22, hy + 13), (24, hy + 13)], Z["bone"])
    d.line([(26, hy + 15), (26, hy + 17)], fill=rgba(Z["blood"]))
    # blade arm (necromorph slasher)
    sx, sy = 19, 16 + bob
    if attack:
        tip, mid = (28, 1), (25, 9)
    else:
        sway = [0, 1, 0, -1][step % 4]
        tip, mid = (30, 27 + sway), (25, 21 + sway)
    d.line([(sx, sy), mid], fill=rgba(Z["skin_d"]), width=2)
    d.polygon([mid, (mid[0] + 2, mid[1] - 1), tip], fill=rgba(Z["bone"]))
    d.line([mid, tip], fill=rgba(Z["bone_d"]))
    return outline(im)


def make_zombie():
    frames = [zombie_frame(i) for i in range(4)] + [zombie_frame(0, attack=True)]
    save(strip(frames), "zombie.png")


# ---------------------------------------------------------------- hell dog
D = {"m": (120, 22, 22), "M": (176, 40, 34), "hi": (222, 90, 70), "bone": (226, 214, 186),
     "bone_d": (150, 136, 110), "eye": (255, 190, 40), "dark": (60, 10, 14)}


def dog_frame(step):
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    # gallop: 0 extended, 1 gathering, 2 gathered, 3 push
    legs = {
        0: [((9, 21), (4, 27)), ((12, 21), (8, 28)), ((21, 21), (26, 27)), ((23, 21), (29, 26))],
        1: [((9, 21), (7, 28)), ((12, 21), (11, 28)), ((21, 21), (22, 28)), ((23, 21), (25, 28))],
        2: [((9, 21), (12, 28)), ((12, 21), (15, 28)), ((21, 21), (18, 28)), ((23, 21), (20, 28))],
        3: [((9, 21), (8, 28)), ((12, 21), (11, 27)), ((21, 21), (24, 28)), ((23, 21), (26, 28))],
    }[step]
    body_y = [0, 1, 0, -1][step]
    for i, (a, b) in enumerate(legs):
        col = D["dark"] if i in (0, 2) else D["m"]
        d.line([(a[0], a[1] + body_y), b], fill=rgba(col), width=2)
        d.point(b, fill=rgba(D["bone"]))
    # tail
    d.line([(7, 17 + body_y), (2, 13 + body_y + (step % 2))], fill=rgba(D["m"]), width=2)
    # body
    d.ellipse([6, 14 + body_y, 25, 23 + body_y], fill=rgba(D["m"]))
    d.ellipse([8, 15 + body_y, 23, 19 + body_y], fill=rgba(D["M"]))
    for x in (11, 14, 17, 20):  # ribs
        d.line([(x, 16 + body_y), (x - 1, 21 + body_y)], fill=rgba(D["bone_d"]))
    # spine spikes
    for x in (9, 13, 17, 21):
        d.polygon([(x, 15 + body_y), (x + 2, 15 + body_y), (x, 11 + body_y)], fill=rgba(D["bone"]))
    # neck + head (elongated skull-like)
    hy = 11 + body_y
    d.polygon([(21, 16 + body_y), (25, hy + 1), (27, hy + 6), (23, 21 + body_y)], fill=rgba(D["m"]))
    d.ellipse([22, hy, 30, hy + 7], fill=rgba(D["M"]))
    d.rectangle([27, hy + 3, 31, hy + 5], fill=rgba(D["M"]))
    d.line([(25, hy + 1), (29, hy + 2)], fill=rgba(D["hi"]))
    # open jaw with teeth
    d.polygon([(25, hy + 6), (31, hy + 6), (30, hy + 9), (25, hy + 8)], fill=rgba(D["dark"]))
    dots(d, [(27, hy + 6), (29, hy + 6), (28, hy + 8), (30, hy + 8)], D["bone"])
    d.rectangle([26, hy + 2, 27, hy + 3], fill=rgba(D["eye"]))
    # ears / horns
    d.polygon([(23, hy + 1), (24, hy - 3), (25, hy + 1)], fill=rgba(D["bone"]))
    return outline(im)


def make_dog():
    save(strip([dog_frame(i) for i in range(4)]), "dog.png")


# ---------------------------------------------------------------- occultist rework: cyber wolf, mine, turret
W_PAL = {"m": (64, 72, 86), "M": (110, 120, 136), "hi": (170, 182, 198), "plate": (40, 44, 54),
         "glow": (90, 230, 255), "dark": (24, 26, 32)}


def wolf_frame(step):
    """Cybernetic wolf: lean steel body, armour plates, cyan eye and spine lights."""
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    P = W_PAL
    legs = {
        0: [((9, 21), (4, 27)), ((12, 21), (8, 28)), ((21, 21), (26, 27)), ((23, 21), (29, 26))],
        1: [((9, 21), (7, 28)), ((12, 21), (11, 28)), ((21, 21), (22, 28)), ((23, 21), (25, 28))],
        2: [((9, 21), (12, 28)), ((12, 21), (15, 28)), ((21, 21), (18, 28)), ((23, 21), (20, 28))],
        3: [((9, 21), (8, 28)), ((12, 21), (11, 27)), ((21, 21), (24, 28)), ((23, 21), (26, 28))],
    }[step]
    by = [0, 1, 0, -1][step]
    for i, (a, b) in enumerate(legs):
        d.line([(a[0], a[1] + by), b], fill=rgba(P["dark"] if i in (0, 2) else P["m"]), width=2)
        d.point(b, fill=rgba(P["hi"]))
    d.line([(7, 17 + by), (1, 15 + by - (step % 2))], fill=rgba(P["m"]), width=2)  # tail
    d.ellipse([6, 14 + by, 25, 22 + by], fill=rgba(P["m"]))
    d.ellipse([8, 15 + by, 23, 18 + by], fill=rgba(P["M"]))
    for x in (10, 15, 20):  # armour plates
        d.rectangle([x, 15 + by, x + 3, 17 + by], fill=rgba(P["plate"]))
    for x in (9, 14, 19):  # spine lights
        d.point((x, 14 + by), fill=rgba(P["glow"]))
    hy = 11 + by
    d.polygon([(21, 16 + by), (25, hy + 1), (27, hy + 6), (23, 21 + by)], fill=rgba(P["m"]))
    d.ellipse([22, hy, 29, hy + 6], fill=rgba(P["M"]))
    d.polygon([(27, hy + 2), (31, hy + 4), (27, hy + 6)], fill=rgba(P["M"]))  # snout
    d.line([(27, hy + 5), (30, hy + 5)], fill=rgba(P["plate"]))
    d.line([(24, hy + 1), (28, hy + 2)], fill=rgba(P["hi"]))
    d.polygon([(22, hy + 1), (23, hy - 4), (25, hy + 1)], fill=rgba(P["M"]))  # ears
    d.rectangle([25, hy + 2, 26, hy + 3], fill=rgba(P["glow"]))  # eye
    return outline(im)


def make_rework():
    save(strip([wolf_frame(i) for i in range(4)]), "wolf.png")
    # mine: squat disc with little legs, red light (frame 1 = light on)
    frames = []
    for on in (0, 1):
        im = new(16, 16)
        d = ImageDraw.Draw(im)
        for x0, x1 in ((3, 1), (12, 14), (5, 3), (10, 12)):
            d.line([(x0, 10), (x1, 13)], fill=rgba((40, 42, 50)))
        d.ellipse([2, 6, 13, 12], fill=rgba((58, 62, 72)))
        d.ellipse([3, 6, 12, 10], fill=rgba((92, 98, 110)))
        d.rectangle([6, 7, 9, 8], fill=rgba((40, 42, 50)))
        d.rectangle([7, 7, 8, 8], fill=rgba((255, 60, 40) if on else (110, 30, 24)))
        frames.append(outline(im))
    save(strip(frames), "mine.png")
    # turret base (the gun on top is drawn by the game so it can aim)
    im = new(24, 24)
    d = ImageDraw.Draw(im)
    for a, b in (((12, 15), (4, 22)), ((12, 15), (20, 22)), ((12, 15), (12, 23))):
        d.line([a, b], fill=rgba((50, 54, 62)), width=2)
    d.rectangle([7, 9, 16, 16], fill=rgba((80, 86, 98)))
    d.rectangle([8, 10, 15, 12], fill=rgba((120, 128, 142)))
    d.point((14, 14), fill=rgba((90, 230, 255)))
    save(outline(im), "turret.png")


# ---------------------------------------------------------------- boss
B = {"f": (176, 120, 110), "fl": (214, 160, 146), "fd": (122, 70, 66), "vein": (92, 40, 70),
     "meat": (120, 20, 24), "bile": (150, 200, 60), "bone": (232, 220, 196), "eye": (250, 230, 120),
     "pus": (220, 200, 110)}


def boss_frame(phase, open_maw=False):
    im = new(64, 64)
    d = ImageDraw.Draw(im)
    sq = [0, 1, 2, 1][phase]
    # stubby legs
    for lx in (18, 40):
        d.rectangle([lx, 52, lx + 6, 60], fill=rgba(B["fd"]))
        d.rectangle([lx - 1, 59, lx + 7, 61], fill=rgba(B["meat"]))
    # body sack
    top = 6 + sq
    d.ellipse([5 - sq, top, 59 + sq, 58], fill=rgba(B["fd"]))
    d.ellipse([8 - sq, top + 1, 56 + sq, 52], fill=rgba(B["f"]))
    d.ellipse([14, top + 3, 44, top + 22], fill=rgba(B["fl"]))
    # veins
    vr = random.Random(3)
    for _ in range(9):
        x, y = vr.randint(12, 50), vr.randint(top + 6, 48)
        for _ in range(6):
            nx, ny = x + vr.randint(-3, 3), y + vr.randint(-1, 3)
            d.line([(x, y), (nx, ny)], fill=rgba(B["vein"]))
            x, y = nx, ny
    # pustules
    for (x, y) in [(15, 30), (48, 26), (44, 44), (19, 44), (36, 16)]:
        d.ellipse([x - 2, y - 2 + sq // 2, x + 2, y + 2 + sq // 2], fill=rgba(B["pus"]))
        d.point((x - 1, y - 1 + sq // 2), fill=rgba((255, 250, 210)))
    # tiny vestigial head on top with too many eyes
    d.ellipse([24, top - 4, 40, top + 8], fill=rgba(B["f"]))
    for (x, y) in [(28, top), (35, top), (31, top + 3)]:
        d.rectangle([x, y, x + 1, y + 1], fill=rgba((0, 0, 0)))
        d.point((x, y), fill=rgba(B["eye"]))
    # vestigial arms
    d.line([(8, 30), (2, 40 - sq)], fill=rgba(B["fd"]), width=3)
    d.line([(56, 30), (62, 40 - sq)], fill=rgba(B["fd"]), width=3)
    # belly maw (vertical)
    if open_maw:
        d.ellipse([24, 22, 40, 50], fill=rgba(B["meat"]))
        d.ellipse([27, 26, 37, 46], fill=rgba((40, 4, 8)))
        for y in range(25, 48, 3):
            d.polygon([(25, y), (29, y + 1), (25, y + 2)], fill=rgba(B["bone"]))
            d.polygon([(39, y), (35, y + 1), (39, y + 2)], fill=rgba(B["bone"]))
        d.ellipse([29, 34, 35, 40], fill=rgba(B["bile"]))
    else:
        d.line([(32, 24), (32, 48)], fill=rgba(B["meat"]), width=2)
        for y in range(26, 48, 4):
            d.point((30, y), fill=rgba(B["bone"]))
            d.point((34, y + 2), fill=rgba(B["bone"]))
    return outline(im)


def make_boss():
    frames = [boss_frame(i) for i in range(4)] + [boss_frame(1, True), boss_frame(2, True)]
    save(strip(frames), "boss.png")


# ---------------------------------------------------------------- tiles 16x16
T = 16
METAL = (38, 41, 47)
METAL_D = (24, 26, 30)
METAL_L = (56, 61, 69)
RUST = (92, 52, 34)


def plate(var):
    im = Image.new("RGBA", (T, T), rgba(METAL))
    d = ImageDraw.Draw(im)
    d.line([(0, 0), (15, 0)], fill=rgba(METAL_L))
    d.line([(0, 0), (0, 15)], fill=rgba(METAL_L))
    d.line([(0, 15), (15, 15)], fill=rgba(METAL_D))
    d.line([(15, 0), (15, 15)], fill=rgba(METAL_D))
    for p in [(2, 2), (13, 2), (2, 13), (13, 13)]:
        d.point(p, fill=rgba(METAL_L))
        d.point((p[0] + 1, p[1] + 1), fill=rgba(METAL_D))
    r = random.Random(var)
    if var == 1:  # grime
        for _ in range(14):
            d.point((r.randint(1, 14), r.randint(1, 14)), fill=rgba((30, 32, 30)))
        d.line([(4, 9), (10, 8)], fill=rgba(METAL_D))
    if var == 2:  # rust stain
        for _ in range(18):
            x, y = r.randint(3, 12), r.randint(3, 12)
            d.point((x, y), fill=rgba(RUST))
    if var == 3:  # dried blood
        for _ in range(26):
            x, y = int(8 + r.gauss(0, 2.6)), int(8 + r.gauss(0, 2.2))
            if 1 <= x <= 14 and 1 <= y <= 14:
                d.point((x, y), fill=rgba((84, 18, 18)))
    return im


def grating():
    im = Image.new("RGBA", (T, T), rgba((20, 22, 25)))
    d = ImageDraw.Draw(im)
    for y in range(1, 16, 3):
        d.line([(1, y), (14, y)], fill=rgba((46, 50, 56)))
        d.line([(1, y + 1), (14, y + 1)], fill=rgba((30, 33, 37)))
    d.rectangle([0, 0, 15, 15], outline=rgba((52, 56, 63)))
    return im


def hazard():
    im = plate(0)
    d = ImageDraw.Draw(im)
    for i in range(-16, 16, 6):
        d.polygon([(i, 15), (i + 3, 15), (i + 18, 0), (i + 15, 0)], fill=rgba((150, 120, 30)))
    d.rectangle([0, 0, 15, 15], outline=rgba(METAL_D))
    return im


def wall_top():
    im = Image.new("RGBA", (T, T), rgba((14, 15, 18)))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 15, 15], outline=rgba((22, 24, 28)))
    d.point((4, 4), fill=rgba((26, 28, 33)))
    d.point((11, 11), fill=rgba((26, 28, 33)))
    return im


def wall_face(var):
    im = Image.new("RGBA", (T, T), rgba((50, 55, 62)))
    d = ImageDraw.Draw(im)
    d.line([(0, 0), (15, 0)], fill=rgba((80, 86, 95)))   # top lip
    d.line([(0, 1), (15, 1)], fill=rgba((66, 72, 80)))
    for x in (3, 8, 13):  # ribs
        d.line([(x, 2), (x, 12)], fill=rgba((36, 40, 46)))
        d.line([(x + 1, 2), (x + 1, 12)], fill=rgba((64, 70, 78)))
    d.rectangle([0, 13, 15, 15], fill=rgba((22, 24, 28)))  # skirting shadow
    if var == 1:  # pipe
        d.line([(0, 6), (15, 6)], fill=rgba((90, 70, 50)))
        d.line([(0, 7), (15, 7)], fill=rgba((60, 44, 32)))
    if var == 2:  # warning light
        d.rectangle([6, 4, 9, 7], fill=rgba((20, 20, 20)))
        d.rectangle([7, 5, 8, 6], fill=rgba((200, 40, 30)))
    if var == 3:  # blood hand smear
        for y in range(3, 12):
            d.point((5 + (y % 2), y), fill=rgba((110, 20, 20)))
            d.point((9 + (y % 3 == 0), y), fill=rgba((110, 20, 20)))
    return im


def junk_fence(var):
    """Junkyard wall face: a fence of rusty corrugated sheet metal."""
    im = Image.new("RGBA", (T, T), rgba((96, 70, 50)))
    d = ImageDraw.Draw(im)
    for x in range(0, 16, 3):  # corrugation
        d.line([(x, 1), (x, 12)], fill=rgba((126, 92, 64)))
        d.line([(x + 1, 1), (x + 1, 12)], fill=rgba((70, 50, 36)))
    d.line([(0, 0), (15, 0)], fill=rgba((150, 116, 84)))  # top lip
    d.rectangle([0, 13, 15, 15], fill=rgba((26, 22, 20)))  # skirting shadow
    r = random.Random(40 + var)
    for _ in range(10):  # rust bloom
        d.point((r.randint(1, 14), r.randint(6, 12)), fill=rgba(RUST))
    if var == 1:  # a patch bolted over a hole
        d.rectangle([5, 3, 11, 8], fill=rgba((84, 92, 96)))
        for p in [(6, 4), (10, 4), (6, 7), (10, 7)]:
            d.point(p, fill=rgba((40, 40, 44)))
    return im


# ---------------------------------------------------------------- room monsters
def baby_frame(step):
    """Undead baby crawling, side view facing right (16x16)."""
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    skin, skin_d = (176, 170, 184), (120, 112, 130)
    bob = step % 2
    # limbs
    lx = [(-1, 1), (1, -1), (-1, 1), (1, -1)][step]
    for i, o in enumerate(lx):
        x = 5 + i * 4
        d.line([(x, 11), (x + o, 14)], fill=rgba(skin_d), width=1)
    d.ellipse([3, 8 + bob, 11, 13 + bob], fill=rgba(skin))          # body
    d.ellipse([8, 3 + bob, 15, 10 + bob], fill=rgba(skin))          # big head
    d.ellipse([8, 3 + bob, 12, 6 + bob], fill=rgba((200, 196, 206)))
    d.rectangle([12, 5 + bob, 13, 6 + bob], fill=rgba((0, 0, 0)))  # eye
    d.line([(13, 8 + bob), (14, 8 + bob)], fill=rgba((60, 0, 0)))  # mouth
    d.point((5, 10 + bob), fill=rgba((110, 20, 20)))
    return outline(im)


def make_baby():
    save(strip([baby_frame(i) for i in range(4)]), "baby.png")


def banshee_frame(f, scream=False):
    """Floating banshee, front view (32x32)."""
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    dress, dress_d = (214, 214, 224), (150, 150, 166)
    hair, skin = (14, 12, 16), (196, 192, 200)
    sway = [0, 1, 0, -1][f]
    # tattered dress fading into points (no feet)
    d.polygon([(10, 12), (22, 12), (26 + sway, 28), (22, 25), (19, 30), (16, 26), (13, 30),
               (10, 25), (6 + sway, 28)], fill=rgba(dress))
    d.line([(13, 14), (11, 24)], fill=rgba(dress_d))
    d.line([(19, 14), (21, 24)], fill=rgba(dress_d))
    # arms reaching out
    arm_y = 10 if scream else 15
    d.line([(10, 14), (3, arm_y + sway)], fill=rgba(skin), width=2)
    d.line([(22, 14), (29, arm_y - sway)], fill=rgba(skin), width=2)
    # head with long black hair hanging over the face
    d.ellipse([11, 2, 21, 13], fill=rgba(skin))
    d.polygon([(10, 4), (22, 4), (23, 20 + sway), (20, 15), (17, 21), (14, 15), (11, 20 - sway)], fill=rgba(hair))
    d.ellipse([11, 1, 21, 6], fill=rgba(hair))
    if scream:  # parted hair, black open mouth
        d.rectangle([14, 6, 18, 13], fill=rgba(skin))
        d.ellipse([15, 9, 17, 13], fill=rgba((0, 0, 0)))
        d.point((15, 7), fill=rgba((0, 0, 0)))
        d.point((17, 7), fill=rgba((0, 0, 0)))
    else:
        d.point((16, 9), fill=rgba(skin))  # a glimpse of pale skin
    return outline(im)


def make_banshee():
    save(strip([banshee_frame(i) for i in range(4)] + [banshee_frame(0, True)]), "banshee.png")


def prisoner_frame(step, pose="walk"):
    """The Prisoner: hulking executioner, iron box cage over the head, huge cleaver (48x48, facing right)."""
    im = new(48, 48)
    d = ImageDraw.Draw(im)
    skin, skin_d = (150, 150, 132), (100, 100, 86)
    apron, apron_d = (92, 58, 34), (60, 36, 22)
    iron, iron_l = (60, 60, 66), (110, 110, 118)
    blade, blade_d, rust = (130, 134, 140), (84, 88, 94), (120, 60, 30)
    bob = 1 if step % 2 else 0
    # legs (heavy, slow stride)
    off = [(-2, 2), (0, 0), (2, -2), (0, 0)][step % 4]
    for i, o in enumerate(off):
        x = 18 + i * 7
        d.rectangle([x + o, 33, x + o + 4, 44], fill=rgba((40, 36, 34)))
        d.rectangle([x + o - 1, 44, x + o + 5, 46], fill=rgba((24, 20, 20)))
    # torso + apron
    d.ellipse([12, 14 + bob, 36, 36 + bob], fill=rgba(skin))
    d.ellipse([14, 15 + bob, 30, 26 + bob], fill=rgba((176, 176, 156)))
    d.polygon([(16, 24 + bob), (33, 24 + bob), (35, 40), (14, 40)], fill=rgba(apron))
    d.line([(18, 28 + bob), (31, 28 + bob)], fill=rgba(apron_d))
    for (x, y) in [(22, 31), (27, 35), (19, 37)]:
        d.point((x, y), fill=rgba((120, 20, 20)))
    # iron cage helmet (box with rivets and a grille slit)
    hx, hy = 16, 1 + bob
    d.rectangle([hx, hy, hx + 16, hy + 15], fill=rgba(iron))
    d.rectangle([hx, hy, hx + 16, hy + 1], fill=rgba(iron_l))
    for x in range(hx + 2, hx + 16, 3):
        d.line([(x, hy + 6), (x, hy + 9)], fill=rgba((10, 10, 12)))
    for (x, y) in [(hx + 1, hy + 3), (hx + 15, hy + 3), (hx + 1, hy + 13), (hx + 15, hy + 13)]:
        d.point((x, y), fill=rgba((170, 170, 176)))
    d.line([(hx + 4, hy + 10), (hx + 5, hy + 15)], fill=rgba(rust))
    d.line([(hx + 12, hy + 11), (hx + 12, hy + 15)], fill=rgba(rust))
    # arm + giant cleaver
    if pose == "bare":  # the cleaver is lying somewhere: an open hand
        d.line([(32, 18 + bob), (36, 30 + bob)], fill=rgba(skin_d), width=4)
        d.rectangle([35, 30 + bob, 38, 33 + bob], fill=rgba(skin))
        return outline(im)
    if pose == "windup":
        sh, grip = (32, 18 + bob), (36, 6)
        poly = [(34, 6), (46, 0), (47, 6), (36, 10)]
    elif pose == "strike":
        sh, grip = (32, 18 + bob), (40, 30)
        poly = [(38, 28), (47, 30), (47, 46), (40, 44)]
    else:  # dragging the blade along the floor
        sh, grip = (32, 18 + bob), (36, 30 + bob)
        poly = [(34, 30 + bob), (46, 38), (46, 46), (36, 40)]
    d.line([sh, grip], fill=rgba(skin_d), width=4)
    d.polygon(poly, fill=rgba(blade))
    d.line([poly[1], poly[2]], fill=rgba(blade_d))
    d.point(poly[2], fill=rgba(rust))
    return outline(im)


def make_prisoner():
    frames = [prisoner_frame(i) for i in range(4)] + [prisoner_frame(0, "windup"), prisoner_frame(0, "strike")]
    frames += [prisoner_frame(i, "bare") for i in range(4)]
    save(strip(frames), "prisoner.png")
    im = new(24, 16)                                                         # the cleaver alone, thrown
    d = ImageDraw.Draw(im)
    d.rectangle([1, 7, 8, 9], fill=rgba((70, 46, 30)))
    d.polygon([(8, 4), (21, 2), (22, 13), (9, 12)], fill=rgba((130, 134, 140)))
    d.line([(9, 12), (22, 13)], fill=rgba((190, 196, 204)))
    d.line([(8, 4), (21, 2)], fill=rgba((84, 88, 94)))
    for q in [(14, 8), (18, 10), (19, 5)]:
        d.point(q, fill=rgba((120, 60, 30)))
    save(outline(im), "cleaver.png")


def make_room_props():
    """Cantina table, laboratory tanks / operating table / tray / glass, prison cell bars + shackles."""
    metal, metal_d, metal_l = (90, 96, 104), (54, 58, 64), (140, 146, 156)
    # cantina table with trays (24x16)
    im = new(24, 16)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 10, 3, 15], fill=rgba(metal_d))
    d.rectangle([20, 10, 21, 15], fill=rgba(metal_d))
    d.rectangle([0, 4, 23, 10], fill=rgba(metal))
    d.line([(0, 4), (23, 4)], fill=rgba(metal_l))
    d.rectangle([3, 5, 9, 8], fill=rgba((120, 124, 110)))
    d.rectangle([14, 6, 20, 9], fill=rgba((120, 124, 110)))
    d.point((6, 6), fill=rgba((110, 30, 20)))
    d.point((17, 7), fill=rgba((90, 120, 40)))
    save(outline(im), "table.png")
    # specimen tank (16x28), 2 frames: intact (green fluid + something inside), shattered
    frames = []
    for broken in (False, True):
        im = new(16, 28)
        d = ImageDraw.Draw(im)
        d.rectangle([1, 23, 14, 27], fill=rgba(metal_d))          # base
        d.rectangle([1, 0, 14, 3], fill=rgba(metal_d))            # cap
        d.line([(3, 1), (12, 1)], fill=rgba(metal_l))
        if not broken:
            d.rectangle([2, 4, 13, 22], fill=rgba((60, 150, 90, 200)))
            d.ellipse([5, 8, 10, 13], fill=rgba((170, 150, 160)))  # curled specimen
            d.line([(7, 13), (6, 19)], fill=rgba((170, 150, 160)))
            d.point((8, 10), fill=rgba((0, 0, 0)))
            for (x, y) in [(4, 18), (11, 9), (10, 16)]:
                d.point((x, y), fill=rgba((190, 255, 210)))      # bubbles
            d.line([(3, 5), (3, 20)], fill=rgba((200, 255, 220, 160)))
        else:
            d.polygon([(2, 22), (2, 14), (4, 17), (6, 12), (8, 18)], fill=rgba((150, 200, 200, 170)))
            d.polygon([(13, 22), (13, 10), (11, 15), (10, 13), (9, 22)], fill=rgba((150, 200, 200, 170)))
            d.rectangle([2, 21, 13, 22], fill=rgba((60, 150, 90)))  # leftover fluid
        frames.append(outline(im))
    save(strip(frames), "tank.png")
    # operating table with restraints and a stain (26x14)
    im = new(26, 14)
    d = ImageDraw.Draw(im)
    d.rectangle([3, 9, 4, 13], fill=rgba(metal_d))
    d.rectangle([21, 9, 22, 13], fill=rgba(metal_d))
    d.rectangle([0, 3, 25, 9], fill=rgba((176, 182, 188)))
    d.line([(0, 3), (25, 3)], fill=rgba((214, 220, 226)))
    for x in (5, 12, 19):
        d.rectangle([x, 3, x + 1, 9], fill=rgba((90, 60, 40)))   # leather straps
    d.ellipse([8, 4, 16, 8], fill=rgba((120, 20, 24)))
    d.point((18, 6), fill=rgba((120, 20, 24)))
    save(outline(im), "optable.png")
    # surgical tray (10x6)
    im = new(10, 6)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 1, 9, 5], fill=rgba(metal))
    d.line([(2, 3), (7, 2)], fill=rgba(metal_l))
    d.line([(2, 4), (6, 4)], fill=rgba((200, 200, 210)))
    d.point((8, 3), fill=rgba((120, 20, 24)))
    save(outline(im), "tray.png")
    # broken glass shards (12x8)
    im = new(12, 8)
    d = ImageDraw.Draw(im)
    for (x, y) in [(1, 2), (4, 5), (7, 1), (9, 6), (5, 3), (10, 3)]:
        d.polygon([(x, y), (x + 2, y + 1), (x, y + 2)], fill=rgba((170, 220, 220, 200)))
    save(im, "glass.png")
    # cell bars over a wall face (16x16)
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 1, 15, 2], fill=rgba(metal_d))
    for x in range(1, 16, 3):
        d.line([(x, 1), (x, 14)], fill=rgba(metal_l))
        d.line([(x + 1, 1), (x + 1, 14)], fill=rgba(metal_d))
    save(im, "bars.png")
    # shackles on the floor (12x8)
    im = new(12, 8)
    d = ImageDraw.Draw(im)
    d.ellipse([0, 2, 4, 6], outline=rgba(metal_l))
    d.ellipse([7, 2, 11, 6], outline=rgba(metal_l))
    for x in range(4, 8):
        d.point((x, 4 + (x % 2)), fill=rgba(metal))
    save(im, "shackles.png")


def make_station_and_dorm():
    """Subway car + ticket console for every station; bunk bed + locker for the dormitory."""
    metal, metal_d, metal_l = (90, 96, 104), (54, 58, 64), (140, 146, 156)
    # subway car side (56x26): rounded body, windows with dim light, door
    im = new(56, 26)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 2, 55, 23], 5, fill=rgba((70, 78, 92)))
    d.rectangle([0, 15, 55, 17], fill=rgba((180, 140, 40)))       # yellow stripe
    for x in range(5, 50, 11):
        d.rectangle([x, 5, x + 7, 11], fill=rgba((30, 50, 60)))
        d.line([(x + 1, 6), (x + 3, 6)], fill=rgba((120, 170, 190)))
    d.rectangle([25, 5, 31, 22], fill=rgba((50, 56, 66)))          # door
    d.line([(28, 5), (28, 22)], fill=rgba((30, 34, 40)))
    d.rectangle([2, 23, 53, 25], fill=rgba((30, 30, 34)))          # undercarriage
    save(outline(im), "train.png")
    # ticket / route console (16x24) with a train glyph
    im = new(16, 24)
    d = ImageDraw.Draw(im)
    d.rectangle([4, 12, 11, 23], fill=rgba(metal_d))
    d.rectangle([1, 1, 14, 12], fill=rgba(metal))
    d.rectangle([3, 3, 12, 10], fill=rgba((20, 50, 80)))
    d.rectangle([5, 5, 10, 8], fill=rgba((90, 200, 255)))
    d.point((6, 9), fill=rgba((90, 200, 255)))
    d.point((9, 9), fill=rgba((90, 200, 255)))
    d.line([(1, 1), (14, 1)], fill=rgba(metal_l))
    save(outline(im), "subway_console.png")
    # bunk bed (16x28), seen from above
    im = new(16, 28)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 1, 14, 26], fill=rgba(metal_d))
    d.rectangle([2, 2, 13, 25], fill=rgba((96, 104, 90)))         # blanket
    d.rectangle([3, 2, 12, 6], fill=rgba((190, 190, 180)))        # pillow
    d.line([(2, 14), (13, 13)], fill=rgba((76, 84, 70)))
    d.point((8, 18), fill=rgba((110, 20, 20)))
    save(outline(im), "bunk.png")
    # locker (12x20)
    im = new(12, 20)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 11, 19], fill=rgba((70, 86, 100)))
    d.line([(6, 1), (6, 18)], fill=rgba((40, 50, 60)))
    for y in (3, 5, 7):
        d.line([(2, y), (4, y)], fill=rgba((40, 50, 60)))
        d.line([(8, y), (10, y)], fill=rgba((40, 50, 60)))
    d.point((5, 11), fill=rgba(metal_l))
    d.point((7, 11), fill=rgba(metal_l))
    save(outline(im), "locker.png")


def room_floor(kind):
    im = Image.new("RGBA", (T, T), rgba(METAL))
    d = ImageDraw.Draw(im)
    if kind == "cantina":  # worn checkerboard
        for y in range(0, 16, 4):
            for x in range(0, 16, 4):
                c = (62, 34, 34) if ((x + y) // 4) % 2 == 0 else (46, 48, 52)
                d.rectangle([x, y, x + 3, y + 3], fill=rgba(c))
        d.point((5, 9), fill=rgba((90, 80, 60)))
    elif kind == "prison":  # cold stone slabs
        im.paste(rgba((40, 40, 42)), (0, 0, 16, 16))
        d.line([(0, 7), (15, 7)], fill=rgba((24, 24, 26)))
        d.line([(7, 0), (7, 7)], fill=rgba((24, 24, 26)))
        d.line([(11, 8), (11, 15)], fill=rgba((24, 24, 26)))
        d.point((3, 12), fill=rgba((58, 58, 60)))
    elif kind == "platform":  # subway platform: concrete with a yellow safety line
        im.paste(rgba((70, 70, 72)), (0, 0, 16, 16))
        d.rectangle([0, 12, 15, 13], fill=rgba((200, 160, 40)))
        for x in range(1, 16, 4):
            d.point((x, 6), fill=rgba((84, 84, 86)))
    elif kind == "junkyard":  # packed dirt, gravel and rust flakes
        im.paste(rgba((70, 60, 48)), (0, 0, 16, 16))
        r = random.Random(15)
        for _ in range(16):
            d.point((r.randint(0, 15), r.randint(0, 15)), fill=rgba((92, 82, 66)))  # gravel
        for _ in range(8):
            d.point((r.randint(0, 15), r.randint(0, 15)), fill=rgba((54, 46, 36)))
        for (x, y) in [(3, 11), (4, 11), (12, 4)]:
            d.point((x, y), fill=rgba(RUST))                                      # rust flakes
        d.line([(9, 12), (11, 12)], fill=rgba((120, 120, 116)))                   # a lost bolt
    elif kind == "junk_gravel":  # coarser gravel with a puddle of oil
        im.paste(rgba((66, 58, 48)), (0, 0, 16, 16))
        r = random.Random(19)
        for _ in range(26):
            x, y = r.randint(0, 14), r.randint(0, 14)
            d.rectangle([x, y, x + 1, y], fill=rgba(r.choice([(96, 88, 74), (82, 74, 62), (50, 44, 36)])))
        d.ellipse([3, 5, 10, 10], fill=rgba((24, 22, 26)))                        # oil
        d.point((5, 6), fill=rgba((70, 60, 100)))                                 # rainbow sheen
        d.point((8, 8), fill=rgba((60, 90, 80)))
    elif kind == "oil":  # a slick of black oil (Oil Pits)
        im.paste(rgba((26, 24, 28)), (0, 0, 16, 16))
        for (x, y, c) in [(3, 4, (70, 56, 100)), (4, 4, (60, 90, 90)), (11, 9, (90, 70, 60)),
                          (12, 10, (70, 56, 100)), (7, 13, (60, 90, 90))]:
            d.point((x, y), fill=rgba(c))
        d.line([(1, 1), (5, 1)], fill=rgba((44, 42, 48)))
    elif kind == "dirt_track":  # junkyard corridors: a dirt track with tyre ruts
        im.paste(rgba((60, 50, 40)), (0, 0, 16, 16))
        for x in (3, 4, 11, 12):
            d.line([(x, 0), (x, 15)], fill=rgba((46, 38, 30)))
        for y in range(1, 16, 4):
            d.point((3, y), fill=rgba((36, 30, 24)))
            d.point((12, y + 2), fill=rgba((36, 30, 24)))
        d.point((8, 6), fill=rgba((84, 74, 60)))
        d.point((7, 12), fill=rgba((84, 74, 60)))
    elif kind == "bridge":  # dark blue deck plates, crusted with alien resin
        im.paste(rgba((36, 44, 62)), (0, 0, 16, 16))
        d.rectangle([0, 0, 15, 15], outline=rgba((24, 30, 44)))
        d.line([(1, 1), (14, 1)], fill=rgba((56, 66, 90)))
        d.point((3, 12), fill=rgba((90, 200, 255)))
        d.ellipse([8, 7, 14, 12], fill=rgba((70, 40, 80)))
        d.line([(10, 12), (13, 15)], fill=rgba((70, 40, 80)))
        d.point((10, 9), fill=rgba((150, 220, 90)))
    elif kind == "asylum":  # cracked, grimy white tiles
        im.paste(rgba((168, 172, 160)), (0, 0, 16, 16))
        d.line([(0, 7), (15, 7)], fill=rgba((130, 134, 122)))
        d.line([(7, 0), (7, 15)], fill=rgba((130, 134, 122)))
        d.line([(9, 9), (12, 12), (11, 15)], fill=rgba((96, 100, 90)))   # crack
        d.rectangle([1, 10, 4, 13], fill=rgba((140, 150, 110)))          # grime
        d.point((13, 3), fill=rgba((120, 40, 40)))
    elif kind == "crypt":  # old brown flagstones, moss and bone chips
        im.paste(rgba((62, 54, 46)), (0, 0, 16, 16))
        d.rectangle([0, 0, 9, 7], outline=rgba((40, 34, 30)))
        d.rectangle([9, 7, 15, 15], outline=rgba((40, 34, 30)))
        d.rectangle([0, 7, 9, 15], outline=rgba((40, 34, 30)))
        d.point((3, 3), fill=rgba((70, 96, 52)))
        d.point((4, 4), fill=rgba((70, 96, 52)))
        d.line([(11, 11), (13, 10)], fill=rgba((200, 190, 166)))         # bone chip
    elif kind == "laboratory":  # clinical white tiles, a smear of blood and a hazard mark
        im.paste(rgba((150, 158, 164)), (0, 0, 16, 16))
        for v in (0, 8):
            d.line([(0, v), (15, v)], fill=rgba((112, 120, 126)))
            d.line([(v, 0), (v, 15)], fill=rgba((112, 120, 126)))
        d.line([(10, 3), (13, 6)], fill=rgba((120, 40, 40)))
        d.point((11, 5), fill=rgba((140, 40, 40)))
        d.point((4, 12), fill=rgba((90, 140, 90)))
    return im


def make_tiles():
    tiles = [plate(0), plate(1), plate(2), plate(3), grating(), hazard(),
             wall_top(), wall_face(0), wall_face(1), wall_face(2), wall_face(3),
             room_floor("cantina"), room_floor("prison"), room_floor("laboratory"),
             room_floor("platform"), room_floor("junkyard"), room_floor("bridge"),
             room_floor("asylum"), room_floor("crypt"),
             room_floor("junk_gravel"), room_floor("oil"), room_floor("dirt_track"),
             junk_fence(0), junk_fence(1)]
    atlas = new(T * len(tiles), T)
    for i, t in enumerate(tiles):
        atlas.paste(t, (i * T, 0))
    save(atlas, "tiles.png")


# ---------------------------------------------------------------- props
def terminal(state):
    """state 0 locked(red) 1 ready(amber) 2 online(cyan)."""
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    scr = [(190, 40, 40), (230, 160, 40), (70, 230, 255)][state]
    d.rectangle([3, 14, 20, 26], fill=rgba((44, 48, 55)))      # base
    d.rectangle([3, 14, 20, 15], fill=rgba((72, 78, 88)))
    d.rectangle([6, 18, 17, 20], fill=rgba((26, 28, 32)))      # keyboard
    for x in range(7, 17, 2):
        d.point((x, 19), fill=rgba((80, 86, 96)))
    d.rectangle([2, 1, 21, 13], fill=rgba((34, 37, 43)))       # monitor
    d.rectangle([4, 3, 19, 11], fill=rgba(tuple(int(c * 0.35) for c in scr)))
    for y in range(4, 11, 2):
        w = [10, 13, 7, 11][(y // 2) % 4]
        d.line([(5, y), (5 + w, y)], fill=rgba(scr))
    if state == 0:
        d.line([(8, 5), (15, 10)], fill=rgba((255, 120, 100)))
        d.line([(15, 5), (8, 10)], fill=rgba((255, 120, 100)))
    d.rectangle([10, 22, 13, 24], fill=rgba(scr))
    return outline(im)


def make_props():
    save(strip([terminal(0), terminal(1), terminal(2)]), "terminal.png")
    # med pack
    im = new(12, 12)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([1, 2, 10, 10], 2, fill=rgba((200, 204, 210)))
    d.rectangle([1, 8, 10, 10], fill=rgba((140, 144, 152)))
    d.rectangle([5, 3, 6, 8], fill=rgba((210, 30, 40)))
    d.rectangle([3, 5, 8, 6], fill=rgba((210, 30, 40)))
    d.rectangle([4, 1, 7, 2], fill=rgba((90, 96, 104)))
    save(outline(im), "medpack.png")
    # vent
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 2, 14, 13], fill=rgba((30, 32, 36)))
    for y in range(4, 13, 2):
        d.line([(3, y), (12, y)], fill=rgba((8, 8, 10)))
    d.rectangle([1, 2, 14, 13], outline=rgba((70, 75, 84)))
    save(im, "vent.png")
    # corpse decal (dead crew member)
    im = new(24, 16)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 6, 22, 15], fill=rgba((70, 14, 14, 200)))
    d.rectangle([7, 7, 18, 11], fill=rgba((52, 64, 74)))
    d.ellipse([16, 5, 22, 11], fill=rgba((170, 160, 140)))
    d.line([(8, 8), (3, 4)], fill=rgba((52, 64, 74)), width=2)
    save(outline(im), "corpse.png")


# ---------------------------------------------------------------- weapons (pointing right, grip at left)
def make_weapons():
    G1, G2, G3 = (70, 74, 82), (110, 116, 126), (36, 38, 44)
    acc = (230, 160, 50)
    sheet = new(20 * 20, 10)
    # pistol
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.rectangle([3, 3, 13, 5], fill=rgba(G2))
    d.rectangle([3, 5, 6, 8], fill=rgba(G3))
    d.line([(4, 3), (12, 3)], fill=rgba((150, 156, 166)))
    d.point((12, 4), fill=rgba(acc))
    sheet.paste(outline(im), (0, 0))
    # shotgun
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 3, 18, 5], fill=rgba(G1))
    d.rectangle([1, 4, 5, 7], fill=rgba((90, 60, 40)))
    d.rectangle([8, 5, 13, 6], fill=rgba(G3))
    d.line([(6, 3), (18, 3)], fill=rgba(G2))
    sheet.paste(outline(im), (20, 0))
    # grappling hook launcher
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 3, 12, 6], fill=rgba(G1))
    d.rectangle([3, 6, 6, 8], fill=rgba(G3))
    d.line([(3, 3), (11, 3)], fill=rgba(G2))
    d.line([(12, 4), (15, 4)], fill=rgba((170, 150, 110)))  # rope stub
    d.line([(15, 2), (15, 7)], fill=rgba((200, 204, 212)))   # hook prongs
    d.line([(15, 2), (18, 0)], fill=rgba((200, 204, 212)))
    d.line([(15, 7), (18, 9)], fill=rgba((200, 204, 212)))
    d.point((16, 4), fill=rgba(acc))
    sheet.paste(outline(im), (40, 0))
    # grenade launcher-hand: a grenade
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.ellipse([5, 2, 11, 8], fill=rgba((70, 90, 50)))
    d.rectangle([7, 1, 9, 2], fill=rgba(G2))
    d.point((8, 5), fill=rgba(acc))
    sheet.paste(outline(im), (60, 0))
    steel, steel_l, wood, brass = (130, 136, 146), (190, 196, 206), (110, 74, 44), (200, 160, 60)
    bone, purple, glowp = (226, 218, 196), (110, 50, 140), (200, 140, 255)
    icons = []
    # 4 chainsaw
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 3, 7, 8], fill=rgba((170, 60, 30)))
    d.rectangle([2, 2, 5, 3], fill=rgba(G3))
    d.rounded_rectangle([7, 3, 19, 7], 2, fill=rgba(steel))
    for x in range(8, 19, 2):
        d.point((x, 3), fill=rgba(G3))
        d.point((x + 1, 7), fill=rgba(G3))
    icons.append(im)
    # 5 stim pack (syringe)
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.rectangle([5, 3, 13, 6], fill=rgba((200, 210, 220)))
    d.rectangle([6, 4, 12, 5], fill=rgba((120, 255, 120)))
    d.rectangle([3, 2, 4, 7], fill=rgba(G2))
    d.line([(1, 4), (3, 4)], fill=rgba(G2))
    d.line([(14, 4), (18, 4)], fill=rgba(steel_l))
    icons.append(im)
    # 6 shock burst + dash back
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.ellipse([9, 1, 17, 9], outline=rgba((255, 220, 120)))
    d.ellipse([11, 3, 15, 7], fill=rgba((255, 240, 170)))
    d.polygon([(1, 5), (5, 2), (5, 8)], fill=rgba((120, 220, 90)))
    d.line([(5, 5), (9, 5)], fill=rgba((120, 220, 90)))
    icons.append(im)
    # 7 aspiration (vacuum nozzle + inward arrows)
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 4, 8, 6], fill=rgba(G1))
    d.polygon([(8, 2), (12, 0), (12, 9), (8, 7)], fill=rgba(steel))
    for y in (1, 5, 8):
        d.line([(18, y), (14, 4 + (y > 5) - (y < 5))], fill=rgba((150, 220, 255)))
    icons.append(im)
    # 8 bat shrine
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.rectangle([6, 4, 13, 9], fill=rgba((60, 50, 66)))
    d.line([(9, 1), (9, 3)], fill=rgba((255, 200, 120)))
    d.polygon([(4, 2), (7, 4), (4, 5)], fill=rgba(purple))
    d.polygon([(15, 2), (12, 4), (15, 5)], fill=rgba(purple))
    icons.append(im)
    # 9 snare trap
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.ellipse([3, 3, 16, 9], outline=rgba((150, 120, 200)))
    d.ellipse([6, 4, 13, 8], fill=rgba((80, 50, 110)))
    d.line([(4, 6), (15, 6)], fill=rgba(glowp))
    d.point((9, 6), fill=rgba((255, 255, 255)))
    icons.append(im)
    # 10 healing fountain
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.rectangle([5, 6, 14, 9], fill=rgba((90, 86, 100)))
    d.rectangle([8, 3, 11, 6], fill=rgba((110, 106, 120)))
    d.line([(9, 0), (9, 3)], fill=rgba((120, 255, 170)))
    d.point((7, 1), fill=rgba((120, 255, 170)))
    d.point((12, 2), fill=rgba((120, 255, 170)))
    icons.append(im)
    # 11 mirror portal
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.ellipse([6, 0, 13, 9], fill=rgba((80, 70, 40)))
    d.ellipse([7, 1, 12, 8], fill=rgba((150, 200, 255)))
    d.line([(8, 2), (9, 4)], fill=rgba((240, 250, 255)))
    icons.append(im)
    # 12 cyber wolf head
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.ellipse([5, 2, 12, 8], fill=rgba(W_PAL["M"]))
    d.polygon([(11, 3), (16, 5), (11, 7)], fill=rgba(W_PAL["M"]))
    d.polygon([(5, 3), (6, 0), (8, 3)], fill=rgba(W_PAL["m"]))
    d.point((10, 4), fill=rgba(W_PAL["glow"]))
    icons.append(im)
    # 13 mine
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.ellipse([4, 3, 15, 8], fill=rgba((70, 74, 86)))
    d.rectangle([9, 4, 10, 5], fill=rgba((255, 60, 40)))
    icons.append(im)
    # 14 turret
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.rectangle([5, 3, 11, 7], fill=rgba((90, 96, 108)))
    d.rectangle([11, 4, 17, 5], fill=rgba(G1))
    d.line([(6, 7), (4, 9)], fill=rgba(G3))
    d.line([(10, 7), (12, 9)], fill=rgba(G3))
    icons.append(im)
    violet, violet_l, magenta = (90, 44, 120), (160, 110, 200), (230, 90, 255)
    # 15 saber
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.line([(2, 6), (5, 6)], fill=rgba((40, 30, 50)), width=2)   # grip
    d.line([(5, 4), (5, 8)], fill=rgba(magenta))                  # guard
    d.line([(6, 6), (14, 5), (19, 3)], fill=rgba((220, 220, 235)))  # curved blade
    d.line([(6, 5), (14, 4)], fill=rgba((255, 255, 255)))
    icons.append(im)
    # 16 clone: two masks
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    for x, c in ((4, violet), (9, violet_l)):
        d.ellipse([x, 1, x + 7, 9], fill=rgba(c))
        d.point((x + 2, 4), fill=rgba(magenta))
        d.point((x + 5, 4), fill=rgba(magenta))
    icons.append(im)
    # 17 vanish: a fading eye
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.ellipse([4, 2, 15, 8], fill=rgba(violet, 160))
    d.ellipse([8, 3, 11, 7], fill=rgba(magenta))
    d.line([(3, 9), (16, 1)], fill=rgba((200, 200, 210)))
    icons.append(im)
    # 18 net
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    for k in range(0, 9, 3):
        d.line([(4 + k, 1), (4 + k, 9)], fill=rgba((180, 170, 140)))
        d.line([(4, 1 + k), (13, 1 + k)], fill=rgba((180, 170, 140)))
    d.point((13, 9), fill=rgba(magenta))
    icons.append(im)
    # 19 vision: a ghostly afterimage trailing a mask, and a replay arrow
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 2, 8, 8], fill=rgba(violet, 110))
    d.ellipse([6, 2, 12, 8], fill=rgba(violet_l, 170))
    d.point((8, 4), fill=rgba(magenta))
    d.point((10, 4), fill=rgba(magenta))
    d.arc([12, 1, 19, 9], 200, 520, fill=rgba(magenta))
    d.polygon([(17, 0), (19, 2), (16, 3)], fill=rgba(magenta))
    icons.append(im)
    for i, im in enumerate(icons):
        sheet.paste(outline(im), (80 + i * 20, 0))
    save(sheet, "weapons.png")


def make_occult():
    """White hero's builds: snare trap, bat shrine, bat, healing fountain, mirror. Plus the grapple hook."""
    bone, bone_d = (226, 218, 196), (160, 150, 130)
    stone, stone_d = (70, 62, 78), (44, 38, 50)
    purple, glowp = (110, 50, 140), (200, 140, 255)
    # snare trap 16x16, 2 frames (idle, triggered glow)
    frames = []
    for hot in (False, True):
        im = new(16, 16)
        d = ImageDraw.Draw(im)
        d.ellipse([1, 5, 14, 14], fill=rgba(stone_d))
        d.ellipse([3, 7, 12, 12], fill=rgba((80, 50, 110)))
        for a2 in range(0, 360, 60):
            x2 = 7.5 + 6 * math.cos(math.radians(a2))
            y2 = 9.5 + 4 * math.sin(math.radians(a2))
            d.line([(7.5, 9.5), (x2, y2)], fill=rgba(glowp if hot else (150, 120, 200)))
        d.point((7, 9), fill=rgba((255, 255, 255) if hot else glowp))
        frames.append(outline(im))
    save(strip(frames), "trap.png")
    # bat shrine 16x24, 2 frames (candle flicker)
    frames = []
    for f in range(2):
        im = new(16, 24)
        d = ImageDraw.Draw(im)
        d.rectangle([2, 12, 13, 22], fill=rgba(stone_d))
        d.rectangle([3, 12, 12, 14], fill=rgba(stone))
        d.ellipse([5, 5, 10, 11], fill=rgba(bone))
        d.point((6, 8), fill=rgba((20, 10, 20)))
        d.point((9, 8), fill=rgba((20, 10, 20)))
        d.polygon([(1, 6), (5, 8), (2, 10)], fill=rgba(purple))
        d.polygon([(14, 6), (10, 8), (13, 10)], fill=rgba(purple))
        d.line([(7, 15), (8, 20)], fill=rgba(glowp))
        d.point((3, 11 - f), fill=rgba((255, 200, 120)))
        d.point((12, 10 + f), fill=rgba((255, 200, 120)))
        frames.append(outline(im))
    save(strip(frames), "shrine.png")
    # bat 12x10, 2 frames
    frames = []
    for f in range(2):
        im = new(12, 10)
        d = ImageDraw.Draw(im)
        d.ellipse([4, 3, 7, 7], fill=rgba((40, 30, 50)))
        if f == 0:
            d.polygon([(4, 5), (0, 1), (1, 6)], fill=rgba(purple))
            d.polygon([(7, 5), (11, 1), (10, 6)], fill=rgba(purple))
        else:
            d.polygon([(4, 5), (0, 8), (2, 4)], fill=rgba(purple))
            d.polygon([(7, 5), (11, 8), (9, 4)], fill=rgba(purple))
        d.point((5, 4), fill=rgba((255, 80, 80)))
        d.point((6, 4), fill=rgba((255, 80, 80)))
        frames.append(outline(im))
    save(strip(frames), "bat.png")
    # healing fountain 16x22, 2 frames
    frames = []
    for f in range(2):
        im = new(16, 22)
        d = ImageDraw.Draw(im)
        d.ellipse([1, 14, 14, 21], fill=rgba(stone_d))
        d.ellipse([3, 15, 12, 19], fill=rgba((60, 150, 120)))
        d.rectangle([6, 6, 9, 16], fill=rgba(stone))
        d.ellipse([4, 4, 11, 8], fill=rgba(stone))
        for k, (x, y) in enumerate([(5, 2), (10, 1), (7, 0), (8, 3)]):
            if (k + f) % 2 == 0:
                d.point((x, y), fill=rgba((140, 255, 190)))
        d.line([(7, 4), (7, 2 - f)], fill=rgba((140, 255, 190)))
        frames.append(outline(im))
    save(strip(frames), "fountain.png")
    # mirror portal 16x26, 2 frames (shimmer)
    frames = []
    for f in range(2):
        im = new(16, 26)
        d = ImageDraw.Draw(im)
        d.ellipse([1, 0, 14, 23], fill=rgba((96, 80, 40)))
        d.ellipse([3, 2, 12, 21], fill=rgba((90, 120, 190)))
        d.ellipse([4, 4, 11, 19], fill=rgba((140, 190, 250)))
        d.line([(5, 6 + f * 3), (7, 10 + f * 3)], fill=rgba((240, 250, 255)))
        d.rectangle([5, 22, 10, 25], fill=rgba(stone))
        frames.append(outline(im))
    save(strip(frames), "mirror.png")
    # grapple hook head 8x8 (points right)
    im = new(8, 8)
    d = ImageDraw.Draw(im)
    d.line([(0, 4), (5, 4)], fill=rgba((200, 204, 212)))
    d.line([(5, 4), (7, 1)], fill=rgba((230, 234, 240)))
    d.line([(5, 4), (7, 7)], fill=rgba((230, 234, 240)))
    save(im, "hook.png")



# ---------------------------------------------------------------- fx
def make_fx():
    # bullet (6x2), pellet (2x2), bile (8x8), grenade (6x6)
    im = new(6, 2)
    ImageDraw.Draw(im).rectangle([0, 0, 5, 1], fill=rgba((255, 230, 140)))
    im.putpixel((5, 0), rgba((255, 255, 230)))
    save(im, "bullet.png")
    im = new(8, 8)
    d = ImageDraw.Draw(im)
    d.ellipse([0, 0, 7, 7], fill=rgba((110, 170, 40)))
    d.ellipse([1, 1, 4, 4], fill=rgba((190, 240, 90)))
    save(im, "bile.png")
    im = new(6, 6)
    d = ImageDraw.Draw(im)
    d.ellipse([0, 0, 5, 5], fill=rgba((70, 90, 50)))
    d.point((2, 1), fill=rgba((150, 170, 110)))
    im.putpixel((3, 3), rgba((255, 80, 40)))
    save(im, "grenade.png")
    # muzzle flash 3 frames 12x12
    frames = []
    for i in range(3):
        im = new(12, 12)
        d = ImageDraw.Draw(im)
        r = 5 - i
        d.polygon([(0, 6 - r // 2), (11 - i * 2, 6), (0, 6 + r // 2)], fill=rgba((255, 200, 80)))
        d.ellipse([0, 6 - r // 2, r, 6 + r // 2], fill=rgba((255, 250, 220)))
        frames.append(im)
    save(strip(frames), "muzzle.png")
    # explosion 6 frames 48x48
    frames = []
    for i in range(6):
        im = new(48, 48)
        d = ImageDraw.Draw(im)
        r = 8 + i * 3.5
        cols = [(255, 250, 210), (255, 210, 90), (240, 130, 40), (170, 60, 30), (70, 50, 45), (40, 36, 36)]
        rr = random.Random(i)
        for k in range(14):
            a = rr.random() * math.tau
            dist = rr.random() * r * 0.6
            cx, cy = 24 + math.cos(a) * dist, 24 + math.sin(a) * dist
            pr = r * (0.35 + rr.random() * 0.3)
            ci = min(5, i + (k % 3) // 2)
            d.ellipse([cx - pr, cy - pr, cx + pr, cy + pr], fill=rgba(cols[ci], 255 if i < 4 else 170))
        frames.append(im)
    save(strip(frames), "explosion.png")
    # blood splats 4 variants 16x16
    frames = []
    for v in range(4):
        im = new(16, 16)
        rr = random.Random(100 + v)
        for _ in range(40):
            x, y = int(8 + rr.gauss(0, 2.8)), int(8 + rr.gauss(0, 2.8))
            if 0 <= x < 16 and 0 <= y < 16:
                im.putpixel((x, y), rgba((120 + rr.randint(-20, 20), 16, 18)))
        frames.append(im)
    save(strip(frames), "blood.png")
    # green ichor (boss) splats
    frames = []
    for v in range(2):
        im = new(16, 16)
        rr = random.Random(200 + v)
        for _ in range(40):
            x, y = int(8 + rr.gauss(0, 3)), int(8 + rr.gauss(0, 3))
            if 0 <= x < 16 and 0 <= y < 16:
                im.putpixel((x, y), rgba((90, 140 + rr.randint(-20, 20), 40)))
        frames.append(im)
    save(strip(frames), "ichor.png")
    # gib 4 variants 6x6
    frames = []
    for v in range(4):
        im = new(6, 6)
        d = ImageDraw.Draw(im)
        d.ellipse([0, 1, 4 + v % 2, 5], fill=rgba((140, 30, 30)))
        if v % 2:
            d.line([(1, 3), (5, 2)], fill=rgba((230, 220, 190)))
        frames.append(im)
    save(strip(frames), "gibs.png")


# ---------------------------------------------------------------- lights (smooth, not pixel)
def make_lights():
    import numpy as np
    n = 256
    y, x = np.mgrid[0:n, 0:n]
    cx = cy = (n - 1) / 2
    r = np.sqrt((x - cx) ** 2 + (y - cy) ** 2) / (n / 2)
    a = np.clip(1 - r, 0, 1) ** 1.6
    img = np.zeros((n, n, 4), np.uint8)
    img[..., :3] = 255
    img[..., 3] = (a * 255).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, "light_radial.png"))
    # flashlight cone, origin at the centre of the texture, pointing right
    ang = np.arctan2(y - cy, x - cx)
    half = math.radians(26)
    edge = np.clip((half - np.abs(ang)) / math.radians(8), 0, 1)
    fall = np.clip(1 - r, 0, 1) ** 0.9
    near = np.clip(r * 8, 0, 1)
    a = edge * fall * near
    img[..., 3] = (a * 255).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, "light_cone.png"))


def make_ui():
    # locator arrow 16x16 (points right)
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    d.polygon([(2, 3), (14, 8), (2, 13), (6, 8)], fill=rgba((90, 230, 255)))
    save(im, "locator.png")
    # app icon 64x64 from player front frame scaled
    f = player_art.frames()["down_0"]
    im = Image.new("RGBA", (32, 32), rgba((12, 14, 18)))
    for yy, row in enumerate(f):
        for xx, ch in enumerate(row):
            c = player_art.PAL[ch]
            if c:
                im.putpixel((xx, yy), rgba(c))
    im.resize((128, 128), Image.NEAREST).save(os.path.join(sys.argv[1], "icon.png"))


# ---------------------------------------------------------------- hidden relics (one per area but the dormitory)
def serum_cabinet(spent):
    """Laboratory: wall cabinet holding a glowing golden serum vial (spent: empty rack, door open)."""
    metal, metal_d, metal_l = (176, 182, 188), (90, 96, 104), (214, 220, 226)
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    d.rectangle([4, 16, 19, 27], fill=rgba(metal_d))           # stand
    d.line([(4, 16), (19, 16)], fill=rgba(metal))
    d.rectangle([2, 1, 21, 15], fill=rgba(metal))              # cabinet
    d.line([(2, 1), (21, 1)], fill=rgba(metal_l))
    d.rectangle([4, 3, 19, 13], fill=rgba((30, 46, 40)))       # inside
    d.line([(4, 9), (19, 9)], fill=rgba(metal_d))              # shelf
    d.rectangle([9, 20, 14, 22], fill=rgba((60, 150, 90)))     # biohazard tag
    if not spent:
        d.rectangle([10, 3, 13, 8], fill=rgba((255, 200, 60)))  # the serum
        d.line([(10, 3), (13, 3)], fill=rgba((255, 246, 200)))
        d.point((11, 5), fill=rgba((255, 250, 220)))
        for x in (6, 16):
            d.rectangle([x, 10, x + 1, 12], fill=rgba((120, 200, 150)))
        d.line([(4, 3), (4, 13)], fill=rgba((210, 255, 235, 140)))  # glass door glint
    else:
        d.rectangle([10, 7, 13, 8], fill=rgba((70, 60, 40)))   # empty clamp
        d.rectangle([20, 2, 23, 14], fill=rgba((150, 200, 200, 170)))  # door swung open
    return outline(im)


def warden_armory(spent):
    """Prison: the warden's reinforced weapon locker, a red-glowing power blade inside (spent: open, empty)."""
    metal, metal_d, metal_l = (70, 78, 92), (40, 44, 52), (120, 130, 146)
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 1, 21, 27], fill=rgba(metal))
    d.line([(2, 1), (21, 1)], fill=rgba(metal_l))
    d.rectangle([4, 4, 19, 24], fill=rgba((20, 22, 28)))       # inside
    for y in (2, 26):
        for x in range(3, 21, 4):
            d.point((x, y), fill=rgba(metal_l))                 # rivets
    d.rectangle([5, 25, 18, 26], fill=rgba((180, 140, 40)))     # hazard stripe
    for x in range(5, 18, 3):
        d.point((x, 25), fill=rgba((20, 20, 20)))
    if not spent:
        d.line([(11, 6), (11, 20)], fill=rgba((255, 80, 60)))   # glowing blade
        d.line([(12, 6), (12, 20)], fill=rgba((255, 190, 170)))
        d.rectangle([9, 20, 14, 22], fill=rgba((90, 60, 40)))   # grip
        for y in range(5, 24, 2):
            d.line([(4, y), (19, y)], fill=rgba((90, 100, 116)))  # cage bars over the front
        d.rectangle([17, 13, 19, 15], fill=rgba((255, 60, 40)))  # lock light
    else:
        d.rectangle([9, 20, 14, 21], fill=rgba((50, 40, 34)))   # empty mount
        d.rectangle([17, 13, 19, 15], fill=rgba((60, 200, 90)))  # unlocked
    return outline(im)


def espresso_machine(spent):
    """Cantina: chrome espresso machine on a counter, a steaming cup ready (spent: cold, cup gone)."""
    chrome, chrome_d, chrome_l = (150, 156, 164), (80, 84, 92), (220, 226, 232)
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 18, 23, 27], fill=rgba((96, 60, 36)))      # wooden counter
    d.line([(0, 18), (23, 18)], fill=rgba((140, 92, 56)))
    d.rectangle([3, 4, 20, 17], fill=rgba(chrome))              # machine body
    d.line([(3, 4), (20, 4)], fill=rgba(chrome_l))
    d.rectangle([5, 1, 18, 3], fill=rgba(chrome_d))             # cup warmer
    d.rectangle([6, 9, 17, 11], fill=rgba(chrome_d))            # group head
    d.rectangle([11, 12, 12, 13], fill=rgba(chrome_d))          # spout
    d.ellipse([14, 5, 17, 8], fill=rgba((30, 30, 34)))          # pressure gauge
    if not spent:
        d.point((16, 6), fill=rgba((255, 80, 60)))
        d.rectangle([9, 14, 14, 17], fill=rgba((240, 236, 226)))  # cup
        d.line([(10, 14), (13, 14)], fill=rgba((70, 40, 20)))
        d.point((15, 15), fill=rgba((240, 236, 226)))
        for (x, y) in [(10, 12), (12, 11), (11, 10)]:
            d.point((x - 4, y - 6), fill=rgba((230, 230, 230, 150)))  # steam
        d.point((5, 6), fill=rgba((255, 180, 60)))               # power light
    else:
        d.point((15, 7), fill=rgba((200, 200, 200)))
        d.ellipse([9, 16, 14, 17], fill=rgba((70, 40, 20)))      # ring stain
        d.point((5, 6), fill=rgba((60, 60, 60)))
    return outline(im)


def diagnostics_rack(spent):
    """Junkyard: robot diagnostics rack with a glowing overclock chip in its socket (spent: empty socket)."""
    metal, metal_d, metal_l = (70, 74, 70), (40, 42, 40), (118, 124, 118)
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 2, 21, 27], fill=rgba(metal))
    d.line([(2, 2), (21, 2)], fill=rgba(metal_l))
    d.rectangle([4, 4, 19, 12], fill=rgba((16, 30, 22)))          # screen
    for y in (6, 8, 10):
        d.line([(5, y), (5 + (y * 3) % 12, y)], fill=rgba((80, 220, 120) if not spent else (40, 80, 50)))
    d.rectangle([4, 15, 19, 24], fill=rgba(metal_d))               # socket bay
    for x in range(5, 19, 3):
        d.line([(x, 25), (x, 26)], fill=rgba((190, 150, 40)))       # cables
    if not spent:
        d.rectangle([8, 17, 15, 22], fill=rgba((60, 200, 255)))     # the chip
        d.rectangle([10, 19, 13, 20], fill=rgba((220, 250, 255)))
        for x in (8, 10, 12, 14):
            d.point((x, 16), fill=rgba((200, 200, 120)))
            d.point((x + 1, 23), fill=rgba((200, 200, 120)))
    else:
        d.rectangle([8, 17, 15, 22], outline=rgba((30, 30, 30)))
    return outline(im)


def deflector_pylon(spent):
    """Bridge: the captain's personal deflector, a pylon with a humming blue shield orb (spent: dark)."""
    metal, metal_d, metal_l = (60, 70, 96), (34, 40, 58), (110, 124, 160)
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    d.polygon([(5, 27), (18, 27), (15, 14), (8, 14)], fill=rgba(metal))
    d.line([(8, 14), (15, 14)], fill=rgba(metal_l))
    d.rectangle([9, 18, 14, 24], fill=rgba(metal_d))
    d.point((11, 20), fill=rgba((90, 200, 255) if not spent else (60, 60, 70)))
    d.arc([2, 0, 21, 16], 200, 340, fill=rgba(metal_l))           # emitter prongs
    d.line([(3, 9), (8, 14)], fill=rgba(metal_l))
    d.line([(20, 9), (15, 14)], fill=rgba(metal_l))
    if not spent:
        d.ellipse([7, 3, 16, 12], fill=rgba((90, 180, 255, 200)))
        d.ellipse([9, 5, 12, 8], fill=rgba((220, 245, 255)))
        d.arc([4, 0, 19, 15], 0, 360, fill=rgba((140, 210, 255, 140)))
    else:
        d.ellipse([9, 6, 14, 11], fill=rgba((40, 46, 60)))
    return outline(im)


def morphine_drip(spent):
    """Asylum: an IV stand holding a glowing morphine bag (spent: an empty, limp bag)."""
    metal, metal_d = (170, 176, 184), (100, 106, 114)
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    d.line([(12, 2), (12, 25)], fill=rgba(metal), width=2)              # pole
    d.line([(7, 2), (17, 2)], fill=rgba(metal))                          # hook bar
    d.line([(6, 26), (18, 26)], fill=rgba(metal_d), width=2)             # feet
    for x in (6, 18):
        d.ellipse([x - 1, 25, x + 1, 27], fill=rgba((30, 30, 30)))
    if not spent:
        d.rounded_rectangle([4, 3, 10, 12], 2, fill=rgba((150, 230, 255, 220)))
        d.rectangle([5, 7, 9, 11], fill=rgba((90, 200, 255)))
        d.point((6, 5), fill=rgba((240, 252, 255)))
        d.line([(7, 12), (7, 15), (11, 18)], fill=rgba((200, 230, 240)))  # tube
    else:
        d.polygon([(5, 3), (9, 3), (8, 10), (6, 10)], fill=rgba((180, 190, 196, 160)))
        d.line([(7, 10), (7, 16)], fill=rgba((140, 150, 156)))
    d.rectangle([14, 13, 20, 18], fill=rgba((220, 220, 210)))           # chart
    d.line([(15, 15), (19, 15)], fill=rgba((40, 40, 40)))
    return outline(im)


def bone_reliquary(spent):
    """Crypt: a golden reliquary on a plinth, a saint's skull glowing inside (spent: dull, open, empty)."""
    gold, gold_d, gold_l = (200, 160, 60), (130, 96, 36), (250, 220, 120)
    stone = (96, 88, 80)
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    d.rectangle([3, 18, 20, 27], fill=rgba(stone))                       # plinth
    d.line([(3, 18), (20, 18)], fill=rgba((130, 122, 112)))
    d.rectangle([5, 7, 18, 17], fill=rgba(gold if not spent else gold_d))  # box
    d.polygon([(4, 7), (19, 7), (11, 1)], fill=rgba(gold_l if not spent else gold_d))  # roof
    d.line([(11, 0), (11, 3)], fill=rgba(gold_l))
    d.line([(10, 1), (12, 1)], fill=rgba(gold_l))                         # cross
    d.rectangle([8, 9, 15, 15], fill=rgba((40, 26, 20)))                  # window
    if not spent:
        d.ellipse([9, 9, 14, 14], fill=rgba((240, 230, 200)))             # skull
        d.point((10, 11), fill=rgba((255, 120, 60)))
        d.point((13, 11), fill=rgba((255, 120, 60)))
        d.line([(10, 14), (13, 14)], fill=rgba((150, 140, 120)))
    else:
        d.line([(15, 9), (19, 6)], fill=rgba(gold_d))                     # door hanging open
    return outline(im)


def floppy_reader(color):
    """A vault key: a coloured floppy disk standing in a small disk-reader pedestal
    (spent: the reader is empty, its slot dark)."""
    def draw(spent):
        metal, metal_d, metal_l = (120, 126, 136), (64, 68, 78), (170, 176, 186)
        im = new(24, 28)
        d = ImageDraw.Draw(im)
        d.rectangle([4, 15, 19, 27], fill=rgba(metal))               # reader pedestal
        d.line([(4, 15), (19, 15)], fill=rgba(metal_l))
        d.rectangle([6, 16, 17, 18], fill=rgba((20, 22, 26)))       # disk slot
        d.rectangle([8, 22, 15, 24], fill=rgba(metal_d))            # vent
        d.point((17, 22), fill=rgba(color if not spent else (60, 40, 40)))  # status light
        if not spent:
            c_d = tuple(int(v * 0.6) for v in color)
            d.rectangle([5, 2, 18, 16], fill=rgba(color))             # the disk, half in the slot
            d.line([(5, 2), (18, 2)], fill=rgba(tuple(min(255, v + 70) for v in color)))
            d.rectangle([8, 2, 15, 6], fill=rgba((200, 204, 210)))    # metal shutter
            d.rectangle([12, 3, 13, 5], fill=rgba(c_d))
            d.rectangle([7, 9, 16, 14], fill=rgba((236, 234, 226)))   # label
            d.line([(8, 11), (15, 11)], fill=rgba((90, 90, 100)))
            d.point((17, 15), fill=rgba(c_d))
        return outline(im)
    return draw


def make_relics():
    frames = []
    for draw in (serum_cabinet, floppy_reader((214, 40, 40)), espresso_machine, diagnostics_rack,
                 deflector_pylon, floppy_reader((50, 110, 230)), floppy_reader((60, 190, 70))):
        frames += [draw(False), draw(True)]
    save(strip(frames), "relics.png")

# ---------------------------------------------------------------- junkyard: robots, drones, the Foreman
R = {"m": (150, 140, 110), "M": (190, 180, 140), "d": (80, 76, 64), "dd": (44, 42, 38),
     "eye": (255, 60, 40), "glow": (255, 200, 120), "gun": (60, 64, 70)}


def robot_frame(step, pose="walk"):
    """Sentry robot: boxy yellow-grey security bot with a gun arm (24x28, facing right)."""
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    bob = [0, 1, 0, 1][step]
    off = [(-2, 2), (0, 0), (2, -2), (0, 0)][step]
    for i, o in enumerate(off):  # piston legs
        x = 8 + i * 6
        d.line([(x, 18 + bob), (x + o, 26)], fill=rgba(R["d"]), width=2)
        d.rectangle([x + o - 1, 26, x + o + 2, 27], fill=rgba(R["dd"]))
    d.rectangle([5, 9 + bob, 18, 19 + bob], fill=rgba(R["m"]))          # torso
    d.rectangle([5, 9 + bob, 18, 10 + bob], fill=rgba(R["M"]))
    for x in range(6, 18, 3):
        d.point((x, 17 + bob), fill=rgba((190, 150, 40)))             # hazard stripe
    d.rectangle([7, 2 + bob, 16, 8 + bob], fill=rgba(R["d"]))           # head
    d.rectangle([11, 4 + bob, 16, 6 + bob], fill=rgba(R["dd"]))         # visor
    eye = R["glow"] if pose in ("aim", "fire") else R["eye"]
    d.rectangle([13, 4 + bob, 15, 5 + bob], fill=rgba(eye))
    d.line([(9, 2 + bob), (8, 0)], fill=rgba(R["d"]))                    # antenna
    d.point((8, 0), fill=rgba(R["eye"]))
    # gun arm
    if pose == "walk":
        d.rectangle([15, 13 + bob, 21, 15 + bob], fill=rgba(R["gun"]))
    else:
        d.rectangle([15, 11 + bob, 23, 13 + bob], fill=rgba(R["gun"]))
        d.point((23, 12 + bob), fill=rgba((20, 20, 20)))
        if pose == "fire":
            d.point((22, 11 + bob), fill=rgba((255, 230, 120)))
    return outline(im)


def make_robot():
    frames = [robot_frame(i) for i in range(4)] + [robot_frame(0, "aim"), robot_frame(0, "fire")]
    save(strip(frames), "robot.png")
    # robot / drone shot: short red bolt pointing right (8x3)
    im = new(8, 3)
    d = ImageDraw.Draw(im)
    d.line([(0, 1), (7, 1)], fill=rgba((255, 60, 40)))
    d.line([(4, 1), (7, 1)], fill=rgba((255, 220, 200)))
    d.point((6, 0), fill=rgba((255, 120, 90, 160)))
    d.point((6, 2), fill=rgba((255, 120, 90, 160)))
    save(im, "laser.png")


def drone_frame(step, firing=False):
    """Turret drone: round hover body, 2 rotors, a tiny automatic gun underneath (20x20)."""
    im = new(20, 20)
    d = ImageDraw.Draw(im)
    for cx in (4, 15):  # rotors (blur: alternate long/short blade)
        w = 4 if step % 2 == 0 else 2
        d.line([(cx - w, 3), (cx + w, 3)], fill=rgba((150, 156, 164, 200)))
        d.line([(cx, 3), (cx, 6)], fill=rgba((60, 64, 70)))
    d.rectangle([3, 6, 16, 7], fill=rgba((60, 64, 70)))                  # rotor arms
    d.ellipse([5, 5, 14, 13], fill=rgba((90, 96, 104)))
    d.ellipse([6, 5, 13, 9], fill=rgba((140, 146, 156)))
    d.rectangle([9, 9, 11, 10], fill=rgba((255, 60, 40) if step < 2 else (150, 30, 20)))  # blinking eye
    d.rectangle([8, 13, 11, 15], fill=rgba((50, 54, 60)))                # gun pod
    d.line([(11, 15), (14, 15)], fill=rgba((40, 44, 50)))
    if firing:
        d.point((15, 15), fill=rgba((255, 230, 120)))
        d.point((15, 14), fill=rgba((255, 180, 60)))
    return outline(im)


def make_drone():
    save(strip([drone_frame(i) for i in range(4)] + [drone_frame(0, True)]), "drone.png")


def foreman_frame(step, pose="walk"):
    """The Foreman: a hulking cargo loader mech, cab with a red light, rotary gun and a hydraulic claw (48x48)."""
    im = new(48, 48)
    d = ImageDraw.Draw(im)
    body, body_d, body_l = (176, 150, 60), (110, 92, 40), (220, 196, 100)
    iron, iron_d = (70, 72, 78), (40, 42, 46)
    bob = [0, 1, 0, 1][step]
    lift = 6 if pose == "stomp" else 0
    off = [(-3, 3), (0, 0), (3, -3), (0, 0)][step]
    for i, o in enumerate(off):  # two stompy legs
        x = 14 + i * 14
        y0 = 30 - (lift if i == 1 else 0)
        d.rectangle([x + o, y0 + bob, x + o + 5, 42 - (lift if i == 1 else 0)], fill=rgba(iron))
        d.rectangle([x + o - 2, 42 - (lift if i == 1 else 0), x + o + 7, 46 - (lift if i == 1 else 0)], fill=rgba(iron_d))
    d.rectangle([8, 14 + bob, 38, 32 + bob], fill=rgba(body))           # chassis
    d.rectangle([8, 14 + bob, 38, 15 + bob], fill=rgba(body_l))
    for x in range(10, 37, 4):
        d.line([(x, 29 + bob), (x + 2, 31 + bob)], fill=rgba((30, 30, 30)))  # hazard stripes
    d.rectangle([14, 3 + bob, 32, 15 + bob], fill=rgba(body_d))         # cab
    d.rectangle([20, 5 + bob, 31, 11 + bob], fill=rgba((40, 60, 70)))   # windshield
    d.line([(21, 6 + bob), (24, 6 + bob)], fill=rgba((120, 170, 190)))
    d.ellipse([15, 0 + bob, 19, 4 + bob], fill=rgba((255, 60, 40)))     # beacon
    d.ellipse([16, 1 + bob, 17, 2 + bob], fill=rgba((255, 200, 180)))
    # rotary gun arm (right)
    if pose == "sweep":
        d.rectangle([34, 16 + bob, 47, 22 + bob], fill=rgba(iron))
        for y in (17, 19, 21):
            d.line([(40, y + bob), (47, y + bob)], fill=rgba(iron_d))
        d.point((47, 19 + bob), fill=rgba((255, 230, 120)))
    else:
        d.rectangle([34, 18 + bob, 44, 23 + bob], fill=rgba(iron))
        for y in (19, 21):
            d.line([(39, y + bob), (44, y + bob)], fill=rgba(iron_d))
    # claw arm (left)
    d.line([(10, 22 + bob), (3, 30 + bob)], fill=rgba(iron), width=3)
    d.polygon([(0, 30 + bob), (6, 28 + bob), (6, 34 + bob), (1, 36 + bob)], fill=rgba(iron_d))
    return outline(im)


def make_foreman():
    frames = [foreman_frame(i) for i in range(4)] + [foreman_frame(0, "sweep"), foreman_frame(0, "stomp")]
    save(strip(frames), "foreman.png")


def make_junkyard_props():
    # rusted car wreck on blocks, no wheels, glass gone (40x22)
    im = new(40, 22)
    d = ImageDraw.Draw(im)
    d.rectangle([7, 16, 11, 21], fill=rgba((90, 88, 84)))                 # cinder blocks
    d.rectangle([28, 16, 32, 21], fill=rgba((90, 88, 84)))
    d.rounded_rectangle([1, 8, 38, 17], 3, fill=rgba((112, 66, 40)))
    d.polygon([(9, 8), (13, 2), (27, 2), (32, 8)], fill=rgba((98, 58, 36)))
    d.polygon([(12, 8), (15, 4), (20, 4), (20, 8)], fill=rgba((24, 22, 24)))   # empty windows
    d.polygon([(22, 8), (22, 4), (26, 4), (29, 8)], fill=rgba((24, 22, 24)))
    d.rectangle([14, 9, 21, 15], fill=rgba((30, 26, 24)))                # missing door
    r = random.Random(3)
    for _ in range(30):                                                   # rust and flaking paint
        d.point((r.randint(2, 37), r.randint(9, 16)), fill=rgba(r.choice([RUST, (140, 90, 56), (70, 40, 26)])))
    d.line([(31, 11), (37, 13)], fill=rgba((150, 150, 146)))             # a dangling bumper
    save(outline(im), "junk_car.png")
    # three crushed car cubes stacked up (32x30)
    im = new(32, 30)
    d = ImageDraw.Draw(im)
    cubes = [((1, 18, 30, 29), (60, 76, 100)), ((3, 8, 28, 18), (120, 50, 40)), ((7, 0, 25, 8), (150, 140, 70))]
    for (box, c) in cubes:
        d.rectangle(box, fill=rgba(c))
        x0, y0, x1, y1 = box
        for y in range(y0 + 2, y1, 3):                                    # crumpled seams
            d.line([(x0 + 1, y), (x1 - 1, y + (1 if (y // 3) % 2 else -1))], fill=rgba(tuple(v // 2 for v in c)))
        d.line([(x0, y0), (x1, y0)], fill=rgba(tuple(min(255, v + 40) for v in c)))
    r = random.Random(4)
    for _ in range(26):
        d.point((r.randint(2, 29), r.randint(1, 28)), fill=rgba(RUST))
    d.point((24, 22), fill=rgba((220, 200, 120)))                         # a squashed headlight
    save(outline(im), "car_stack.png")
    # pile of old tyres (18x14)
    im = new(18, 14)
    d = ImageDraw.Draw(im)
    for (x, y) in [(0, 6), (8, 6), (4, 0)]:
        d.ellipse([x, y, x + 9, y + 7], fill=rgba((26, 26, 28)))
        d.ellipse([x + 3, y + 2, x + 6, y + 5], fill=rgba((52, 50, 48)))
        d.arc([x, y, x + 9, y + 7], 200, 300, fill=rgba((60, 60, 62)))
    save(outline(im), "tires.png")
    # heap of scrap metal: plates, a pipe, a wheel rim (26x16)
    im = new(26, 16)
    d = ImageDraw.Draw(im)
    d.polygon([(0, 15), (6, 6), (12, 2), (19, 5), (25, 15)], fill=rgba((84, 80, 76)))
    d.polygon([(3, 15), (9, 8), (15, 9), (13, 15)], fill=rgba((110, 70, 44)))
    d.line([(6, 7), (21, 12)], fill=rgba((150, 150, 150)), width=2)        # a pipe
    d.ellipse([16, 3, 22, 9], outline=rgba((170, 170, 176)))                # a wheel rim
    d.polygon([(11, 3), (16, 1), (15, 6)], fill=rgba((60, 90, 110)))       # a door panel
    r = random.Random(5)
    for _ in range(16):
        d.point((r.randint(2, 23), r.randint(5, 14)), fill=rgba(RUST))
    save(outline(im), "scrap_heap.png")
    # rusty oil drum (12x16)
    im = new(12, 16)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 2, 10, 15], fill=rgba((104, 62, 38)))
    d.ellipse([1, 0, 10, 4], fill=rgba((130, 86, 56)))
    d.ellipse([3, 1, 8, 3], fill=rgba((30, 26, 24)))                        # open top, oil inside
    for y in (6, 11):
        d.line([(1, y), (10, y)], fill=rgba((70, 40, 26)))
    d.point((3, 8), fill=rgba(RUST))
    d.point((8, 13), fill=rgba((40, 30, 24)))
    save(outline(im), "rust_drum.png")
    # workbench with tools (24x14): the scrapper's shack
    im = new(24, 14)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 8, 3, 13], fill=rgba((60, 50, 40)))
    d.rectangle([20, 8, 21, 13], fill=rgba((60, 50, 40)))
    d.rectangle([0, 4, 23, 8], fill=rgba((120, 92, 60)))
    d.line([(0, 4), (23, 4)], fill=rgba((156, 124, 84)))
    d.line([(4, 5), (9, 3)], fill=rgba((170, 176, 186)))                  # wrench
    d.rectangle([13, 2, 17, 5], fill=rgba((190, 40, 40)))                 # toolbox
    d.point((19, 6), fill=rgba((40, 40, 40)))
    save(outline(im), "workbench.png")


# ---------------------------------------------------------------- bridge: spitters, mimics, the Brood Queen
A = {"m": (96, 70, 120), "M": (140, 110, 170), "d": (56, 36, 72), "acid": (170, 230, 60),
     "acid_d": (90, 140, 30), "eye": (255, 240, 120), "tooth": (230, 226, 200)}


def spitter_frame(step, spit=False):
    """Spitter: hunched purple alien with a swollen acid throat sac (24x28, facing right)."""
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    bob = [0, 1, 0, 1][step]
    off = [(-2, 2), (0, 0), (2, -2), (0, 0)][step]
    for i, o in enumerate(off):  # digitigrade legs
        x = 8 + i * 6
        d.line([(x, 18 + bob), (x - 2 + o, 23), (x + o, 27)], fill=rgba(A["d"]), width=2)
    d.ellipse([4, 9 + bob, 19, 21 + bob], fill=rgba(A["m"]))
    d.ellipse([6, 10 + bob, 16, 15 + bob], fill=rgba(A["M"]))
    for x in (7, 10, 13):  # dorsal ridges
        d.polygon([(x, 10 + bob), (x + 2, 10 + bob), (x, 6 + bob)], fill=rgba(A["d"]))
    sac = 5 if spit else 3  # glowing throat sac
    d.ellipse([14, 13 + bob, 14 + sac + 3, 13 + bob + sac + 3], fill=rgba(A["acid"]))
    d.point((16, 15 + bob), fill=rgba((230, 255, 160)))
    d.ellipse([15, 6 + bob, 23, 13 + bob], fill=rgba(A["m"]))           # head
    d.point((20, 8 + bob), fill=rgba(A["eye"]))
    d.point((18, 8 + bob), fill=rgba(A["eye"]))
    if spit:
        d.polygon([(19, 11 + bob), (23, 10 + bob), (23, 14 + bob)], fill=rgba(A["acid_d"]))
        d.point((23, 12 + bob), fill=rgba(A["acid"]))
    return outline(im)


def make_spitter():
    save(strip([spitter_frame(i) for i in range(4)] + [spitter_frame(0, True)]), "spitter.png")


def supply_crate():
    """A bridge supply crate: also what a mimic looks like while it waits (24x24)."""
    im = new(24, 24)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 6, 21, 22], fill=rgba((84, 92, 110)))
    d.rectangle([2, 6, 21, 9], fill=rgba((110, 120, 140)))
    d.line([(2, 15), (21, 15)], fill=rgba((56, 62, 76)))
    d.rectangle([9, 11, 14, 13], fill=rgba((190, 150, 40)))
    d.point((4, 20), fill=rgba((140, 150, 170)))
    d.point((19, 20), fill=rgba((140, 150, 170)))
    return im


def mimic_frame(i):
    """0 = disguised crate, 1 = splitting open, 2-5 = scuttling, 6 = bite."""
    if i == 0:
        return outline(supply_crate())
    im = new(24, 24)
    d = ImageDraw.Draw(im)
    if i == 1:
        im.paste(supply_crate(), (0, 0))
        d.polygon([(2, 15), (21, 15), (19, 18), (4, 18)], fill=rgba((70, 10, 30)))
        for x in range(4, 20, 3):
            d.polygon([(x, 15), (x + 2, 15), (x + 1, 17)], fill=rgba(A["tooth"]))
        d.line([(1, 22), (0, 24)], fill=rgba(A["d"]))
        d.line([(22, 22), (23, 24)], fill=rgba(A["d"]))
        return outline(im)
    step = (i - 2) % 4
    bite = i == 6
    off = [(-2, 2), (0, 0), (2, -2), (0, 0)][step]
    for k, o in enumerate(off + off):  # 4 spindly legs each side
        x = 3 + k * 3
        d.line([(x, 15), (x - 2 + o, 19), (x + o, 23)], fill=rgba(A["d"]))
    # crate shell on its back, a toothy maw in front
    d.rectangle([3, 4, 18, 14], fill=rgba((84, 92, 110)))
    d.rectangle([3, 4, 18, 6], fill=rgba((110, 120, 140)))
    d.rectangle([8, 8, 12, 9], fill=rgba((190, 150, 40)))
    jaw = 5 if bite else 3
    d.polygon([(17, 8), (23, 8 - jaw // 2), (23, 14 + jaw // 2), (17, 15)], fill=rgba((90, 20, 40)))
    for y in range(9, 15, 2):
        d.point((22, y), fill=rgba(A["tooth"]))
    d.ellipse([16, 9, 18, 11], fill=rgba(A["eye"]))
    d.line([(17, 15), (21, 18)], fill=rgba(A["m"]))  # tongue
    return outline(im)


def make_mimic():
    save(strip([mimic_frame(i) for i in range(7)]), "mimic.png")
    save(outline(supply_crate()), "crate.png")


def queen_frame(step, pose="walk"):
    """The Brood Queen: a long-bodied alien matriarch, crest of horns, acid sacs (56x48, facing right)."""
    im = new(56, 48)
    d = ImageDraw.Draw(im)
    bob = [0, 1, 0, 1][step]
    lean = 4 if pose == "charge" else 0
    for k in range(3):  # 3 pairs of spider-like legs
        x = 14 + k * 10
        o = [(-3, 3), (0, 0), (3, -3), (0, 0)][step][k % 2]
        d.line([(x + lean, 28 + bob), (x - 6 + o, 36), (x - 3 + o, 46)], fill=rgba(A["d"]), width=2)
        d.line([(x + 3 + lean, 28 + bob), (x + 8 - o, 37), (x + 6 - o, 46)], fill=rgba(A["d"]), width=2)
    d.ellipse([2, 18 + bob, 26, 34 + bob], fill=rgba(A["m"]))          # abdomen
    for x in (6, 12, 18):
        d.ellipse([x, 22 + bob, x + 4, 26 + bob], fill=rgba(A["acid"]))  # egg sacs
    d.ellipse([18 + lean, 14 + bob, 42 + lean, 32 + bob], fill=rgba(A["M"]))   # thorax
    d.ellipse([20 + lean, 15 + bob, 36 + lean, 22 + bob], fill=rgba((170, 140, 200)))
    hx = 36 + lean
    d.ellipse([hx, 8 + bob, hx + 16, 22 + bob], fill=rgba(A["m"]))      # head
    for (a, b) in [((hx + 2, 10), (hx - 4, 0)), ((hx + 6, 9), (hx + 4, 0)), ((hx + 10, 9), (hx + 12, 1))]:
        d.line([(a[0], a[1] + bob), (b[0], b[1] + bob)], fill=rgba(A["d"]), width=2)  # crest
    for (x, y) in [(hx + 9, 13), (hx + 12, 12), (hx + 11, 15)]:
        d.point((x, y + bob), fill=rgba(A["eye"]))
    if pose == "spit":
        d.polygon([(hx + 10, 17 + bob), (55, 14 + bob), (55, 22 + bob)], fill=rgba((90, 20, 40)))
        d.ellipse([50, 15 + bob, 55, 20 + bob], fill=rgba(A["acid"]))
    else:
        d.polygon([(hx + 11, 18 + bob), (hx + 16, 18 + bob), (hx + 14, 21 + bob)], fill=rgba(A["tooth"]))
    return outline(im)


def make_queen():
    frames = [queen_frame(i) for i in range(4)] + [queen_frame(0, "spit"), queen_frame(0, "charge")]
    save(strip(frames), "queen.png")


def make_bridge_props():
    # bridge console (24x18): angled panel with blinking lights
    im = new(24, 18)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 7, 22, 17], fill=rgba((44, 52, 70)))
    d.polygon([(1, 7), (22, 7), (20, 1), (3, 1)], fill=rgba((60, 70, 96)))
    d.rectangle([5, 2, 18, 5], fill=rgba((20, 40, 60)))
    for (x, c) in [(6, (90, 200, 255)), (9, (255, 80, 60)), (12, (90, 200, 255)), (16, (255, 200, 80))]:
        d.point((x, 3), fill=rgba(c))
    for x in range(4, 20, 3):
        d.point((x, 10), fill=rgba((110, 124, 160)))
    save(outline(im), "console.png")
    # crew chair (14x16)
    im = new(14, 16)
    d = ImageDraw.Draw(im)
    d.rectangle([3, 1, 10, 9], fill=rgba((70, 40, 40)))
    d.rectangle([2, 8, 11, 11], fill=rgba((90, 52, 52)))
    d.line([(6, 11), (6, 15)], fill=rgba((50, 54, 60)), width=2)
    d.line([(3, 15), (10, 15)], fill=rgba((50, 54, 60)))
    save(outline(im), "chair.png")

# ---------------------------------------------------------------- asylum: patients, screamers, the Head Doctor
S = {"cloth": (214, 206, 182), "cloth_d": (160, 152, 130), "strap": (90, 70, 50), "skin": (190, 170, 150),
     "skin_d": (130, 110, 96), "hair": (60, 50, 40), "gown": (150, 176, 170), "gown_d": (100, 124, 118)}


def patient_frame(step, pose="walk"):
    """Straitjacket patient: arms bound across the chest, head down when charging (24x28, facing right)."""
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    bob = [0, 1, 0, 1][step]
    lean = {"walk": 0, "windup": -1, "charge": 3, "dazed": 0}[pose]
    off = [(-2, 2), (0, 0), (2, -2), (0, 0)][step] if pose != "dazed" else (0, 0)
    for i, o in enumerate(off):
        x = 9 + i * 5
        d.line([(x, 19), (x + o, 26)], fill=rgba(S["skin_d"]), width=2)
    d.rounded_rectangle([6 + lean, 9 + bob, 17 + lean, 20 + bob], 3, fill=rgba(S["cloth"]))
    d.line([(7 + lean, 13 + bob), (16 + lean, 13 + bob)], fill=rgba(S["strap"]))
    d.line([(7 + lean, 16 + bob), (16 + lean, 16 + bob)], fill=rgba(S["strap"]))
    d.line([(8 + lean, 11 + bob), (15 + lean, 18 + bob)], fill=rgba(S["cloth_d"]))  # bound sleeve
    hx, hy = (12 + lean * 2, 3 + bob + (3 if pose == "charge" else 0))
    d.ellipse([hx - 3, hy, hx + 4, hy + 7], fill=rgba(S["skin"]))
    d.rectangle([hx - 3, hy, hx + 4, hy + 2], fill=rgba(S["hair"]))
    d.point((hx + 2, hy + 4), fill=rgba((20, 20, 20)))
    if pose == "windup":
        d.point((hx - 4, hy + 2), fill=rgba((255, 255, 255)))  # shaking marks
        d.point((hx + 6, hy + 2), fill=rgba((255, 255, 255)))
    if pose == "dazed":
        for (x, y) in [(hx - 4, hy - 2), (hx + 1, hy - 3), (hx + 5, hy - 1)]:
            d.point((x, y), fill=rgba((255, 230, 90)))
    return outline(im)


def make_patient():
    frames = [patient_frame(i) for i in range(4)] + [patient_frame(0, "windup"), patient_frame(1, "charge"),
                                                     patient_frame(0, "dazed")]
    save(strip(frames), "patient.png")


def screamer_frame(step, scream=False):
    """Screamer: an emaciated patient in a hospital gown, mouth stretched open (24x28, facing right)."""
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    bob = [0, 1, 0, 1][step]
    off = [(-2, 2), (0, 0), (2, -2), (0, 0)][step]
    for i, o in enumerate(off):
        x = 9 + i * 5
        d.line([(x, 19), (x + o, 26)], fill=rgba(S["skin_d"]))
    d.polygon([(7, 9 + bob), (16, 9 + bob), (18, 21 + bob), (5, 21 + bob)], fill=rgba(S["gown"]))
    d.line([(8, 12 + bob), (15, 12 + bob)], fill=rgba(S["gown_d"]))
    arm_y = 2 if scream else 11
    d.line([(7, 10 + bob), (3, arm_y + bob)], fill=rgba(S["skin_d"]))   # arms to the head when screaming
    d.line([(16, 10 + bob), (20, arm_y + bob)], fill=rgba(S["skin_d"]))
    d.ellipse([8, 1 + bob, 16, 10 + bob], fill=rgba(S["skin"]))
    d.line([(8, 2 + bob), (7, 7 + bob)], fill=rgba(S["hair"]))
    d.point((11, 4 + bob), fill=rgba((20, 20, 20)))
    d.point((14, 4 + bob), fill=rgba((20, 20, 20)))
    if scream:
        d.ellipse([11, 5 + bob, 14, 10 + bob], fill=rgba((40, 10, 10)))
    else:
        d.line([(11, 7 + bob), (14, 7 + bob)], fill=rgba((60, 30, 30)))
    return outline(im)


def make_screamer():
    save(strip([screamer_frame(i) for i in range(4)] + [screamer_frame(0, True)]), "screamer.png")


def doctor_frame(step, pose="walk"):
    """The Head Doctor: tall, bloodied lab coat, head mirror, an orbitoclast in one hand (40x44)."""
    im = new(40, 44)
    d = ImageDraw.Draw(im)
    coat, coat_d = (226, 228, 222), (160, 164, 158)
    bob = [0, 1, 0, 1][step]
    lunge = 4 if pose == "lunge" else 0
    off = [(-3, 3), (0, 0), (3, -3), (0, 0)][step]
    for i, o in enumerate(off):
        x = 15 + i * 7
        d.line([(x, 32 + bob), (x + o, 42)], fill=rgba((40, 40, 46)), width=3)
    d.polygon([(11 + lunge, 12 + bob), (27 + lunge, 12 + bob), (31, 36 + bob), (8, 36 + bob)], fill=rgba(coat))
    d.line([(19 + lunge, 12 + bob), (19, 36 + bob)], fill=rgba(coat_d))
    for (x, y) in [(13, 30), (24, 22), (16, 20), (27, 33)]:
        d.point((x, y + bob), fill=rgba((150, 20, 24)))                # blood
    d.rectangle([12, 26 + bob, 15, 29 + bob], fill=rgba((150, 20, 24)))
    hx = 14 + lunge
    d.ellipse([hx, 1 + bob, hx + 10, 12 + bob], fill=rgba((200, 180, 160)))   # head
    d.rectangle([hx, 1 + bob, hx + 10, 3 + bob], fill=rgba((150, 150, 150)))   # grey hair
    d.ellipse([hx + 2, 0 + bob, hx + 7, 4 + bob], fill=rgba((230, 230, 240)))  # head mirror
    d.point((hx + 4, 1 + bob), fill=rgba((255, 255, 255)))
    d.rectangle([hx + 3, 8 + bob, hx + 10, 11 + bob], fill=rgba((200, 210, 206)))  # mask
    d.point((hx + 8, 5 + bob), fill=rgba((30, 30, 30)))
    if pose == "dart":
        d.line([(26, 16 + bob), (37, 15 + bob)], fill=rgba(coat_d), width=2)
        d.rectangle([33, 13 + bob, 39, 16 + bob], fill=rgba((80, 90, 100)))  # dart gun
        d.point((39, 14 + bob), fill=rgba((120, 255, 180)))
    else:
        d.line([(26 + lunge, 16 + bob), (33 + lunge, 22 + bob)], fill=rgba(coat_d), width=2)
        d.line([(32 + lunge, 22 + bob), (39, 14 + bob + (0 if pose == "lunge" else 6))], fill=rgba((200, 206, 214)))  # orbitoclast
    return outline(im)


def make_doctor():
    frames = [doctor_frame(i) for i in range(4)] + [doctor_frame(0, "dart"), doctor_frame(0, "lunge")]
    save(strip(frames), "doctor.png")


def make_asylum_props():
    # hospital bed with restraints (28x16)
    im = new(28, 16)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 6, 26, 10], fill=rgba((200, 200, 192)))
    d.rectangle([1, 4, 6, 9], fill=rgba((230, 230, 222)))              # pillow
    d.line([(1, 2), (1, 15)], fill=rgba((120, 126, 132)), width=2)
    d.line([(26, 5), (26, 15)], fill=rgba((120, 126, 132)), width=2)
    for x in (10, 18):
        d.line([(x, 6), (x, 10)], fill=rgba((90, 70, 50)), width=2)    # straps
    d.line([(3, 11), (25, 11)], fill=rgba((120, 126, 132)))
    d.point((14, 8), fill=rgba((150, 20, 24)))
    save(outline(im), "hbed.png")
    # wheelchair (16x16)
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    d.ellipse([1, 6, 11, 15], outline=rgba((60, 64, 70)))
    d.ellipse([4, 9, 8, 12], fill=rgba((90, 94, 100)))
    d.rectangle([5, 1, 7, 9], fill=rgba((70, 50, 50)))                 # back
    d.rectangle([5, 8, 13, 10], fill=rgba((70, 50, 50)))               # seat
    d.line([(13, 10), (14, 14)], fill=rgba((120, 126, 132)))
    d.point((14, 15), fill=rgba((40, 40, 40)))
    save(outline(im), "wheelchair.png")


# ---------------------------------------------------------------- crypt: skeletons, wraiths, the Lich
K = {"bone": (226, 216, 190), "bone_d": (160, 150, 124), "dark": (30, 26, 24), "eye": (120, 220, 255),
     "wood": (110, 76, 44), "wraith": (150, 200, 210), "wraith_d": (80, 120, 140), "robe": (60, 30, 80),
     "robe_d": (36, 18, 50), "magic": (180, 110, 255)}


def skeleton_frame(step, pose="walk"):
    """Skeleton archer: bones, a battered bow (24x28, facing right). pose: walk | draw | shoot | pile."""
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    if pose == "pile":  # collapsed heap of bones, skull on top
        for (a, b) in [((4, 25), (14, 22)), ((8, 26), (19, 24)), ((6, 22), (16, 26)), ((12, 23), (20, 21))]:
            d.line([a, b], fill=rgba(K["bone"]))
        d.ellipse([9, 17, 15, 23], fill=rgba(K["bone"]))
        d.point((11, 20), fill=rgba(K["dark"]))
        d.point((13, 20), fill=rgba(K["dark"]))
        return outline(im)
    bob = [0, 1, 0, 1][step]
    off = [(-2, 2), (0, 0), (2, -2), (0, 0)][step]
    for i, o in enumerate(off):
        x = 10 + i * 4
        d.line([(x, 18 + bob), (x + o, 26)], fill=rgba(K["bone"]))
    d.line([(12, 9 + bob), (12, 18 + bob)], fill=rgba(K["bone"]), width=2)  # spine
    for y in (11, 13, 15):
        d.line([(9, y + bob), (15, y + bob)], fill=rgba(K["bone_d"]))       # ribs
    d.line([(9, 18 + bob), (15, 18 + bob)], fill=rgba(K["bone"]))          # pelvis
    d.ellipse([9, 1 + bob, 16, 9 + bob], fill=rgba(K["bone"]))             # skull
    d.point((13, 4 + bob), fill=rgba(K["eye"]))
    d.point((15, 4 + bob), fill=rgba(K["eye"]))
    d.line([(12, 7 + bob), (15, 7 + bob)], fill=rgba(K["dark"]))
    if pose in ("draw", "shoot"):
        d.arc([15, 6 + bob, 23, 20 + bob], 270, 90, fill=rgba(K["wood"]))  # bow held out
        string_x = 15 if pose == "draw" else 19
        d.line([(19, 6 + bob), (string_x, 13 + bob), (19, 20 + bob)], fill=rgba((200, 200, 200)))
        d.line([(13, 11 + bob), (string_x, 13 + bob)], fill=rgba(K["bone"]))
        if pose == "draw":
            d.line([(string_x, 13 + bob), (23, 13 + bob)], fill=rgba(K["bone"]))
    else:
        d.arc([5, 8 + bob, 13, 22 + bob], 90, 270, fill=rgba(K["wood"]))   # bow on its back
    return outline(im)


def make_skeleton():
    frames = [skeleton_frame(i) for i in range(4)] + [skeleton_frame(0, "draw"), skeleton_frame(0, "shoot"),
                                                      skeleton_frame(0, "pile")]
    save(strip(frames), "skeleton.png")


def wraith_frame(step, drain=False):
    """Wraith: a hooded, tattered ghost with no legs, translucent (24x28)."""
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    bob = [0, 1, 2, 1][step]
    body = K["wraith"] + (150,)
    d.polygon([(7, 8 + bob), (17, 8 + bob), (20, 22 + bob), (4, 22 + bob)], fill=body)
    for i, x in enumerate(range(4, 21, 4)):  # tattered hem
        d.polygon([(x, 22 + bob), (x + 4, 22 + bob), (x + 2, 25 + bob + (i + step) % 3)], fill=body)
    d.ellipse([7, 1 + bob, 17, 12 + bob], fill=K["wraith_d"] + (200,))     # hood
    d.ellipse([9, 4 + bob, 15, 11 + bob], fill=rgba((10, 14, 20)))
    eye = (255, 80, 80) if drain else (200, 240, 255)
    d.point((11, 7 + bob), fill=rgba(eye))
    d.point((14, 7 + bob), fill=rgba(eye))
    reach = 6 if drain else 0
    d.line([(16, 12 + bob), (20 + reach // 2, 15 + bob)], fill=body)       # clawed arm
    d.line([(20 + reach // 2, 15 + bob), (22 + reach // 2, 14 + bob)], fill=K["wraith"] + (220,))
    return im  # no outline: it's a ghost


def make_wraith():
    save(strip([wraith_frame(i) for i in range(4)] + [wraith_frame(0, True)]), "wraith.png")


def lich_frame(step, pose="float"):
    """The Lich: a crowned skeleton king in purple robes, a staff with a glowing gem (44x48)."""
    im = new(44, 48)
    d = ImageDraw.Draw(im)
    bob = [0, 1, 2, 1][step]
    if pose == "teleport":
        for r in range(4):
            d.ellipse([10 - r * 2, 8 - r * 2, 34 + r * 2, 44 + r * 2], outline=K["magic"] + (200 - r * 45,))
        d.ellipse([16, 18, 28, 32], fill=K["magic"] + (160,))
        return im
    d.polygon([(12, 14 + bob), (30, 14 + bob), (36, 44 + bob), (6, 44 + bob)], fill=rgba(K["robe"]))
    d.line([(21, 14 + bob), (21, 44 + bob)], fill=rgba(K["robe_d"]))
    for x in range(7, 36, 5):
        d.line([(x, 41 + bob), (x + 2, 44 + bob)], fill=rgba(K["robe_d"]))
    d.polygon([(12, 14 + bob), (30, 14 + bob), (21, 24 + bob)], fill=rgba((200, 170, 70)))  # gold collar
    d.ellipse([15, 3 + bob, 27, 15 + bob], fill=rgba(K["bone"]))                 # skull
    d.point((18, 8 + bob), fill=rgba(K["magic"]))
    d.point((23, 8 + bob), fill=rgba(K["magic"]))
    d.line([(18, 12 + bob), (24, 12 + bob)], fill=rgba(K["dark"]))
    for x in (16, 19, 22, 25):                                                   # crown
        d.polygon([(x, 4 + bob), (x + 2, 4 + bob), (x + 1, 0 + bob)], fill=rgba((230, 190, 60)))
    d.line([(37, 6 + bob), (37, 46 + bob)], fill=rgba(K["wood"]), width=2)       # staff
    gem = 5 if pose == "cast" else 3
    d.ellipse([37 - gem, 3 + bob - gem // 2, 37 + gem, 3 + bob + gem], fill=rgba(K["magic"]))
    d.line([(29, 20 + bob), (36, 18 + bob)], fill=rgba(K["bone"]))               # bony arm
    if pose == "cast":
        d.line([(13, 20 + bob), (3, 12 + bob)], fill=rgba(K["bone"]))
        d.ellipse([0, 8 + bob, 6, 14 + bob], fill=K["magic"] + (200,))
    return outline(im)


def make_lich():
    frames = [lich_frame(i) for i in range(4)] + [lich_frame(0, "cast"), lich_frame(0, "teleport")]
    save(strip(frames), "lich.png")


def make_crypt_props():
    # stone sarcophagus (24x16)
    im = new(24, 16)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 4, 22, 15], fill=rgba((110, 104, 96)))
    d.rectangle([0, 2, 23, 6], fill=rgba((140, 132, 122)))
    d.line([(4, 4), (19, 4)], fill=rgba((96, 90, 84)))
    d.line([(11, 2), (11, 6)], fill=rgba((96, 90, 84)))                   # carved cross
    d.line([(9, 4), (13, 4)], fill=rgba((96, 90, 84)))
    d.line([(16, 9), (19, 13)], fill=rgba((80, 74, 68)))                  # crack
    save(outline(im), "sarcophagus.png")
    # candle cluster (12x12)
    im = new(12, 12)
    d = ImageDraw.Draw(im)
    for (x, h) in [(2, 6), (6, 8), (9, 5)]:
        d.rectangle([x, 11 - h, x + 1, 11], fill=rgba((230, 222, 200)))
        d.point((x, 10 - h), fill=rgba((255, 200, 80)))
        d.point((x + 1, 9 - h), fill=rgba((255, 240, 160)))
    d.line([(0, 11), (11, 11)], fill=rgba((200, 190, 166)))               # wax pool
    save(outline(im), "candles.png")
    # bone pile decoration (16x10)
    im = new(16, 10)
    d = ImageDraw.Draw(im)
    for (a, b) in [((1, 8), (10, 6)), ((4, 9), (14, 8)), ((3, 6), (11, 9))]:
        d.line([a, b], fill=rgba(K["bone"]))
    d.ellipse([10, 3, 15, 8], fill=rgba(K["bone"]))
    d.point((12, 5), fill=rgba(K["dark"]))
    save(outline(im), "bones.png")


def make_crypt_fx():
    # bone arrow (10x3) and sedative dart (8x3), pointing right
    im = new(10, 3)
    d = ImageDraw.Draw(im)
    d.line([(0, 1), (8, 1)], fill=rgba(K["bone"]))
    d.point((9, 1), fill=rgba((255, 255, 255)))
    d.point((0, 0), fill=rgba(K["bone_d"]))
    d.point((0, 2), fill=rgba(K["bone_d"]))
    save(im, "bone_arrow.png")
    im = new(8, 3)
    d = ImageDraw.Draw(im)
    d.line([(0, 1), (4, 1)], fill=rgba((120, 255, 180)))
    d.line([(5, 1), (7, 1)], fill=rgba((220, 226, 232)))
    d.point((0, 0), fill=rgba((255, 80, 120)))
    d.point((0, 2), fill=rgba((255, 80, 120)))
    save(im, "dart.png")

# ---------------------------------------------------------------- the Death (unkillable reaper roaming the ship)
def death_frame(i):
    """0-3 drifting, 4 scythe raised, 5 swing, 6 stunned (slumped, scythe dropped). 32x40, facing right."""
    im = new(32, 40)
    d = ImageDraw.Draw(im)
    robe, robe_l, bone, eye = (16, 14, 20), (40, 36, 48), (226, 220, 200), (255, 40, 30)
    steel, wood = (190, 196, 206), (70, 50, 36)
    bob = [0, 1, 2, 1][i % 4] if i < 4 else 0
    slump = 6 if i == 6 else 0
    # tattered robe
    d.polygon([(10, 12 + bob + slump), (22, 12 + bob + slump), (27, 36 + bob), (5, 36 + bob)], fill=rgba(robe))
    for k, x in enumerate(range(5, 27, 4)):
        d.polygon([(x, 36 + bob), (x + 4, 36 + bob), (x + 2, 39 - (k + i) % 2)], fill=rgba(robe))
    d.line([(16, 14 + bob + slump), (16, 35 + bob)], fill=rgba(robe_l))
    # hood and skull
    hy = 2 + bob + slump
    d.ellipse([10, hy, 22, hy + 13], fill=rgba(robe))
    d.arc([10, hy, 22, hy + 13], 180, 360, fill=rgba(robe_l))
    d.ellipse([13, hy + 4, 20, hy + 12], fill=rgba(bone))
    d.point((15, hy + 7), fill=rgba(eye))
    d.point((18, hy + 7), fill=rgba(eye))
    d.line([(15, hy + 10), (18, hy + 10)], fill=rgba((90, 84, 76)))
    # scythe
    if i == 6:  # dropped on the floor
        d.line([(2, 38), (24, 34)], fill=rgba(wood), width=2)
        d.polygon([(24, 34), (31, 30), (27, 36)], fill=rgba(steel))
        return outline(im)
    if i == 4:  # raised high behind the head
        d.line([(22, 22 + bob), (26, 0)], fill=rgba(wood), width=2)
        d.polygon([(26, 0), (12, 1), (24, 4)], fill=rgba(steel))
    elif i == 5:  # swung down in front
        d.line([(20, 20), (31, 30)], fill=rgba(wood), width=2)
        d.polygon([(31, 30), (24, 39), (29, 31)], fill=rgba(steel))
        d.arc([8, 8, 34, 40], 300, 60, fill=rgba((255, 255, 255, 140)))  # swing trail
    else:  # held upright
        d.line([(24, 8 + bob), (24, 36 + bob)], fill=rgba(wood), width=2)
        d.polygon([(24, 7 + bob), (31, 13 + bob), (25, 11 + bob)], fill=rgba(steel))
    d.line([(20, 20 + bob), (24, 20 + bob)], fill=rgba(bone))  # bony hand on the shaft
    return outline(im)


def make_death():
    save(strip([death_frame(i) for i in range(7)]), "death.png")

# ---------------------------------------------------------------- fog noise (read by shaders/fog.gdshader)
def tile_vnoise(size, cells, seed):
    import numpy as np
    """Seamless value noise: `cells` x `cells` random lattice, smoothstep-interpolated, wraps around."""
    g = np.random.default_rng(seed).random((cells, cells))
    x = np.arange(size) * cells / size
    i0 = np.floor(x).astype(int)
    f = x - i0
    u = f * f * (3 - 2 * f)
    i1 = (i0 + 1) % cells
    a = g[np.ix_(i0, i0)]
    b = g[np.ix_(i0, i1)]
    c = g[np.ix_(i1, i0)]
    d = g[np.ix_(i1, i1)]
    ux = u[None, :]
    uy = u[:, None]
    return (a * (1 - ux) + b * ux) * (1 - uy) + (c * (1 - ux) + d * ux) * uy


def make_fog_noise():
    """256x256, tileable. R: 3-octave fbm (0.5 / 0.25 / 0.125, cells 8 / 16 / 32), the same sum the
    shader used to compute per pixel. G: one detail layer (8 cells). B: white noise for the film grain."""
    import numpy as np
    size = 256
    fbm = 0.5 * tile_vnoise(size, 8, 11) + 0.25 * tile_vnoise(size, 16, 12) + 0.125 * tile_vnoise(size, 32, 13)
    detail = tile_vnoise(size, 8, 14)
    img = np.zeros((size, size, 4), dtype=np.uint8)
    img[..., 0] = np.clip(fbm * 255.0 + 0.5, 0, 255)
    img[..., 1] = np.clip(detail * 255.0 + 0.5, 0, 255)
    img[..., 2] = np.random.default_rng(15).integers(0, 256, (size, size))  # B: white noise (film grain)
    img[..., 3] = 255
    save(Image.fromarray(img, "RGBA"), "fog_noise.png")

# ---------------------------------------------------------------- props for the hand-designed rooms
def make_room_props():
    # cryo pod (16x26): frosted glass capsule standing on a base, a shape inside
    im = new(16, 26)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 21, 14, 25], fill=rgba((70, 80, 92)))
    d.rounded_rectangle([2, 1, 13, 22], 5, fill=rgba((150, 200, 220, 200)))
    d.rounded_rectangle([4, 4, 11, 19], 3, fill=rgba((90, 130, 150, 220)))
    d.ellipse([6, 5, 9, 8], fill=rgba((180, 170, 160)))          # a frozen face
    d.line([(3, 6), (3, 17)], fill=rgba((235, 250, 255, 200)))   # frost glint
    d.point((7, 23), fill=rgba((90, 200, 255)))
    save(outline(im), "cryo_pod.png")
    # kitchen counter segment (16x14): steel top, cupboard doors, a pot or a knife now and then
    im = new(16, 14)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 4, 15, 13], fill=rgba((120, 124, 130)))
    d.rectangle([0, 3, 15, 5], fill=rgba((196, 200, 206)))
    d.line([(7, 6), (7, 13)], fill=rgba((90, 94, 100)))
    d.point((5, 9), fill=rgba((40, 40, 40)))
    d.point((9, 9), fill=rgba((40, 40, 40)))
    d.rectangle([3, 0, 8, 3], fill=rgba((80, 80, 84)))            # a pot
    d.point((11, 2), fill=rgba((150, 20, 24)))                    # blood on the top
    save(outline(im), "counter.png")
    # shelf (16x22): metal shelving with jars and boxes
    im = new(16, 22)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 0, 14, 21], fill=rgba((90, 96, 104)))
    d.rectangle([2, 1, 13, 20], fill=rgba((40, 44, 50)))
    for y in (7, 14):
        d.line([(2, y), (13, y)], fill=rgba((150, 156, 164)))
    for (x, y, c) in [(3, 3, (120, 220, 160)), (7, 4, (230, 210, 120)), (10, 3, (200, 80, 80)),
                      (4, 10, (220, 220, 220)), (9, 10, (120, 160, 230)), (3, 17, (180, 140, 90)),
                      (8, 16, (180, 140, 90))]:
        d.rectangle([x, y, x + 2, y + 3], fill=rgba(c))
    save(outline(im), "shelf.png")
    # chapel pew segment (16x12): dark wooden bench with a backrest
    im = new(16, 12)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 15, 5], fill=rgba((84, 56, 34)))
    d.line([(0, 0), (15, 0)], fill=rgba((120, 82, 50)))
    d.rectangle([0, 6, 15, 8], fill=rgba((100, 68, 40)))
    d.line([(1, 9), (1, 11)], fill=rgba((60, 40, 24)))
    d.line([(14, 9), (14, 11)], fill=rgba((60, 40, 24)))
    save(outline(im), "pew.png")
    # round stone pillar (32x48): a column on a round base, lit from the upper left
    im = new(32, 48)
    d = ImageDraw.Draw(im)
    stone, stone_d, stone_l, stone_dd = (128, 124, 118), (86, 82, 78), (170, 166, 158), (58, 56, 54)
    d.ellipse([1, 36, 30, 47], fill=rgba(stone_dd))            # base, seen from above
    d.ellipse([3, 35, 28, 44], fill=rgba(stone_d))
    d.rectangle([6, 8, 25, 40], fill=rgba(stone))              # shaft
    d.rectangle([6, 8, 10, 40], fill=rgba(stone_l))            # lit side
    d.rectangle([21, 8, 25, 40], fill=rgba(stone_d))           # shaded side
    for x in (13, 17):
        d.line([(x, 9), (x, 39)], fill=rgba((112, 108, 102)))  # fluting
    d.ellipse([6, 36, 25, 43], fill=rgba(stone))               # shaft foot
    d.rectangle([3, 3, 28, 9], fill=rgba(stone_d))             # capital
    d.ellipse([3, 0, 28, 6], fill=rgba(stone_l))               # its top
    d.line([(12, 18), (14, 24), (13, 30)], fill=rgba(stone_dd))  # a crack
    d.point((20, 26), fill=rgba((150, 20, 24)))                 # old blood
    save(outline(im), "pillar.png")


make_player()
make_occult()
make_zombie()
make_dog()
make_rework()
make_boss()
make_baby()
make_banshee()
make_prisoner()
make_room_props()
make_station_and_dorm()
make_tiles()
make_props()
make_weapons()
make_fx()
make_lights()
make_ui()
make_relics()
make_robot()
make_drone()
make_foreman()
make_junkyard_props()
make_spitter()
make_mimic()
make_queen()
make_bridge_props()
make_patient()
make_screamer()
make_doctor()
make_asylum_props()
make_skeleton()
make_wraith()
make_lich()
make_crypt_props()
make_crypt_fx()
make_death()
make_fog_noise()
make_room_props()


# ---------------------------------------------------------------- the dormitory vault and its riders
def make_vault():
    # vault door (48x36), closed then open: heavy steel, hazard stripes, three empty disk slots
    # (World lights them in the disk colours), a purple seal
    steel, steel_d, steel_l = (78, 82, 92), (40, 42, 50), (128, 134, 146)
    frames = []
    for open_ in (False, True):
        im = new(48, 36)
        d = ImageDraw.Draw(im)
        d.rectangle([0, 0, 47, 35], fill=rgba(steel_d))                 # frame
        d.line([(0, 0), (47, 0)], fill=rgba(steel_l))
        if not open_:
            d.rectangle([3, 3, 44, 35], fill=rgba(steel))               # the door
            for x in range(3, 45, 6):                                   # hazard stripes at the foot
                d.polygon([(x, 35), (x + 3, 35), (x + 6, 30), (x + 3, 30)], fill=rgba((220, 170, 30)))
            d.rectangle([3, 28, 44, 29], fill=rgba(steel_d))
            d.line([(23, 3), (23, 27)], fill=rgba(steel_d))             # the two leaves
            d.line([(24, 3), (24, 27)], fill=rgba(steel_l))
            d.ellipse([17, 5, 30, 18], fill=rgba((70, 30, 90)))         # purple seal
            d.ellipse([20, 8, 27, 15], fill=rgba((150, 80, 190)))
            d.point((23, 11), fill=rgba((240, 210, 255)))
            for x in (10, 24, 38):                                      # disk slots
                d.rectangle([x - 4, 20, x + 3, 25], fill=rgba((20, 20, 24)))
                d.line([(x - 4, 20), (x + 3, 20)], fill=rgba(steel_l))
            for x, y in ((6, 6), (41, 6), (6, 25), (41, 25)):           # rivets
                d.point((x, y), fill=rgba(steel_l))
        else:
            d.rectangle([3, 3, 44, 35], fill=rgba((14, 10, 18)))        # darkness beyond
            d.rectangle([3, 3, 7, 35], fill=rgba(steel))                # leaves slid into the walls
            d.rectangle([40, 3, 44, 35], fill=rgba(steel))
        frames.append(outline(im))
    save(strip(frames), "vault_door.png")

    # gold arrow (12x3), pointing right
    im = new(12, 3)
    d = ImageDraw.Draw(im)
    d.line([(0, 1), (9, 1)], fill=rgba((235, 200, 90)))
    d.point((10, 1), fill=rgba((255, 250, 220)))
    d.point((11, 1), fill=rgba((255, 255, 255)))
    d.point((0, 0), fill=rgba((240, 240, 250)))
    d.point((0, 2), fill=rgba((240, 240, 250)))
    save(im, "gold_arrow.png")

    # mask piece (16x16): a quarter of a dark purple mask, an eye hole and a crack
    im = new(16, 16)
    d = ImageDraw.Draw(im)
    d.pieslice([-14, 0, 15, 30], 270, 360, fill=rgba((92, 40, 120)))
    d.pieslice([-11, 3, 12, 27], 270, 360, fill=rgba((122, 58, 158)))
    d.ellipse([3, 7, 8, 11], fill=rgba((16, 8, 22)))                    # eye hole
    d.point((5, 8), fill=rgba((230, 120, 255)))
    d.line([(10, 4), (12, 9), (11, 13)], fill=rgba((40, 16, 56)))      # crack
    d.line([(1, 2), (6, 1)], fill=rgba((190, 140, 220)))               # shine
    save(outline(im), "mask_piece.png")


HORSES = {  # coat, coat shade, coat light, mane, eye
    "conquest": ((226, 226, 232), (168, 168, 182), (250, 250, 255), (168, 168, 182), (200, 30, 40)),
    "war": ((150, 34, 28), (100, 20, 18), (190, 60, 44), (40, 14, 12), (255, 170, 40)),
    "famine": ((36, 32, 40), (20, 18, 24), (64, 58, 70), (12, 10, 14), (190, 210, 60)),
    "pale_rider": ((178, 196, 176), (128, 146, 128), (214, 228, 210), (100, 116, 104), (120, 255, 200)),
}


def rider_frame(kind, step, pose="trot"):
    """A rider of the apocalypse on his horse (64x56), facing right.
    pose: trot | attack (weapon raised / bow drawn) | rear (front legs up, before a charge)."""
    im = new(64, 56)
    d = ImageDraw.Draw(im)
    coat, coat_d, coat_l, mane, eye = HORSES[kind]
    gold, gold_d = (232, 190, 70), (160, 120, 40)
    hoof = (40, 36, 40)
    rear = pose == "rear"
    lift = 6 if rear else 0
    bob = [0, 1, 0, 1][step] if not rear else 0
    # tail and hind legs
    d.polygon([(12, 28 + bob), (4, 34 + bob), (6, 44 + bob), (12, 34 + bob)], fill=rgba(mane))
    swing = [-3, 0, 3, 0][step] if not rear else 0
    for x, sw in ((16, swing), (22, -swing)):
        d.line([(x, 38 + bob), (x + sw, 51)], fill=rgba(coat_d), width=3)
        d.rectangle([x + sw - 1, 51, x + sw + 2, 53], fill=rgba(hoof))
    if not rear:
        for x, sw in ((40, -swing), (46, swing)):
            d.line([(x, 38 + bob), (x + sw, 51)], fill=rgba(coat), width=3)
            d.rectangle([x + sw - 1, 51, x + sw + 2, 53], fill=rgba(hoof))
    # body and barding
    by = bob - lift // 2
    d.ellipse([10, 24 + by, 50, 42 + by], fill=rgba(coat))
    d.chord([12, 26 + by, 48, 42 + by], 0, 180, fill=rgba(coat_d))
    trim = {"conquest": gold, "war": (60, 60, 66), "famine": (90, 80, 50), "pale_rider": (60, 80, 70)}[kind]
    d.line([(14, 36 + by), (46, 36 + by)], fill=rgba(trim))
    if kind == "famine":  # ribs showing through
        for x in (22, 27, 32):
            d.arc([x - 3, 27 + by, x + 3, 35 + by], 200, 340, fill=rgba(coat_l))
    if kind == "pale_rider":  # rotting patches
        for x, y in ((20, 30), (34, 28), (28, 33)):
            d.point((x, y + by), fill=rgba((90, 110, 90)))
    ny = bob - lift
    d.polygon([(42, 30 + ny), (48, 16 + ny), (54, 16 + ny), (50, 32 + ny)], fill=rgba(coat))      # neck
    d.polygon([(48, 12 + ny), (60, 16 + ny), (61, 21 + ny), (52, 22 + ny)], fill=rgba(coat))      # head
    if kind == "pale_rider":
        d.line([(53, 18 + ny), (59, 18 + ny)], fill=rgba(coat_l))                               # skull jaw
    d.point((61, 20 + ny), fill=rgba(hoof))
    d.point((54, 15 + ny), fill=rgba(eye))
    d.polygon([(49, 11 + ny), (51, 6 + ny), (52, 12 + ny)], fill=rgba(coat_l))                   # ear
    for i in range(5):                                                                            # mane
        d.line([(46 - i, 14 + ny + i * 3), (43 - i, 17 + ny + i * 3)], fill=rgba(mane), width=2)
    if kind == "war":  # a flaming mane
        for i in range(4):
            d.point((44 - i, 12 + ny + i * 3), fill=rgba((255, 150, 40)))
    d.line([(50, 22 + ny), (36, 24 + bob)], fill=rgba(trim))                                      # rein
    if rear:
        for x, dx in ((40, 9), (45, 11)):
            d.line([(x, 34 - lift), (x + dx, 38 - lift)], fill=rgba(coat), width=3)
            d.line([(x + dx, 38 - lift), (x + dx + 3, 31 - lift)], fill=rgba(coat), width=3)
            d.rectangle([x + dx + 2, 28 - lift, x + dx + 5, 31 - lift], fill=rgba(hoof))
    ry = bob - lift // 2
    attack = pose == "attack"
    {"conquest": _conquest_rider, "war": _war_rider, "famine": _famine_rider,
     "pale_rider": _pale_rider}[kind](d, ry, attack)
    return outline(im)


def _conquest_rider(d, ry, attack):
    """crowned archer in white and gold, red cape, a bow"""
    white, white_d, white_l = (226, 226, 232), (168, 168, 182), (250, 250, 255)
    gold, gold_d = (232, 190, 70), (160, 120, 40)
    d.polygon([(22, 14 + ry), (30, 14 + ry), (26, 34 + ry), (16, 32 + ry)], fill=rgba((150, 30, 40)))
    d.rectangle([25, 12 + ry, 35, 28 + ry], fill=rgba(white_l))
    d.line([(25, 20 + ry), (35, 20 + ry)], fill=rgba(gold))
    d.line([(28, 28 + ry), (24, 34 + ry)], fill=rgba(white_d), width=3)
    d.ellipse([26, 3 + ry, 34, 12 + ry], fill=rgba(white))
    d.rectangle([29, 7 + ry, 34, 8 + ry], fill=rgba((20, 16, 24)))
    d.point((32, 7 + ry), fill=rgba((255, 80, 60)))
    for x in (26, 29, 32):
        d.polygon([(x, 4 + ry), (x + 2, 4 + ry), (x + 1, 0 + ry)], fill=rgba(gold))
    d.line([(26, 4 + ry), (34, 4 + ry)], fill=rgba(gold))
    if attack:
        d.arc([34, 2 + ry, 52, 30 + ry], 280, 80, fill=rgba(gold_d), width=2)
        d.line([(47, 3 + ry), (36, 16 + ry), (47, 29 + ry)], fill=rgba(white_l))
        d.line([(36, 16 + ry), (56, 16 + ry)], fill=rgba(gold))
        d.line([(34, 15 + ry), (36, 16 + ry)], fill=rgba(white_l), width=2)
    else:
        d.arc([36, 4 + ry, 46, 28 + ry], 280, 80, fill=rgba(gold_d), width=2)
        d.line([(43, 5 + ry), (43, 27 + ry)], fill=rgba(white_d))
        d.line([(35, 16 + ry), (41, 18 + ry)], fill=rgba(white_l), width=2)


def _war_rider(d, ry, attack):
    """horned knight in red-black iron, a great sword"""
    iron, iron_d, iron_l = (110, 30, 28), (50, 16, 16), (170, 60, 50)
    steel = (200, 200, 210)
    d.polygon([(22, 14 + ry), (30, 14 + ry), (27, 34 + ry), (17, 32 + ry)], fill=rgba((40, 30, 30)))  # dark cape
    d.rectangle([24, 11 + ry, 36, 28 + ry], fill=rgba(iron))
    d.rectangle([24, 11 + ry, 27, 28 + ry], fill=rgba(iron_l))
    d.line([(24, 20 + ry), (36, 20 + ry)], fill=rgba(iron_d))
    d.line([(28, 28 + ry), (24, 34 + ry)], fill=rgba(iron_d), width=3)
    d.rectangle([25, 2 + ry, 35, 11 + ry], fill=rgba(iron_d))                     # helm
    d.line([(29, 6 + ry), (35, 6 + ry)], fill=rgba((255, 140, 40)))               # burning visor
    d.line([(25, 4 + ry), (21, 1 + ry)], fill=rgba((220, 210, 190)), width=2)   # horns
    d.line([(35, 4 + ry), (38, 1 + ry)], fill=rgba((220, 210, 190)), width=2)
    if attack:  # sword raised over his head
        d.line([(36, 14 + ry), (40, 6 + ry)], fill=rgba(iron), width=3)
        d.line([(40, 6 + ry), (58, -2 + ry if ry > 2 else 0)], fill=rgba(steel), width=3)
        d.line([(38, 3 + ry), (42, 9 + ry)], fill=rgba((90, 70, 40)), width=2)  # guard
    else:  # sword held out, point down
        d.line([(36, 16 + ry), (41, 18 + ry)], fill=rgba(iron), width=3)
        d.line([(42, 14 + ry), (50, 40 + ry)], fill=rgba(steel), width=3)
        d.line([(39, 17 + ry), (45, 15 + ry)], fill=rgba((90, 70, 40)), width=2)


def _famine_rider(d, ry, attack):
    """gaunt hooded rider in rags, a pair of scales"""
    rag, rag_d = (70, 64, 52), (40, 36, 30)
    skin = (190, 180, 140)
    brass = (190, 150, 60)
    d.polygon([(24, 12 + ry), (36, 12 + ry), (38, 30 + ry), (20, 32 + ry)], fill=rgba(rag))    # robe
    for x in (22, 27, 32, 36):
        d.line([(x, 29 + ry), (x + 1, 33 + ry)], fill=rgba(rag_d))                           # ragged hem
    d.polygon([(25, 12 + ry), (35, 12 + ry), (33, 1 + ry), (27, 1 + ry)], fill=rgba(rag_d))   # hood
    d.ellipse([28, 4 + ry, 33, 10 + ry], fill=rgba((14, 12, 10)))
    d.point((30, 7 + ry), fill=rgba((190, 210, 60)))
    d.point((32, 7 + ry), fill=rgba((190, 210, 60)))
    hy = -6 if attack else 0
    d.line([(35, 16 + ry), (41, 12 + ry + hy)], fill=rgba(skin), width=2)                   # bony arm
    d.line([(41, 6 + ry + hy), (41, 12 + ry + hy)], fill=rgba(brass))                        # scales
    d.line([(35, 7 + ry + hy), (47, 7 + ry + hy)], fill=rgba(brass))
    for x in (35, 47):
        d.line([(x, 7 + ry + hy), (x - 2, 12 + ry + hy)], fill=rgba(brass))
        d.line([(x, 7 + ry + hy), (x + 2, 12 + ry + hy)], fill=rgba(brass))
        d.chord([x - 3, 10 + ry + hy, x + 3, 15 + ry + hy], 0, 180, fill=rgba(brass))


def _pale_rider(d, ry, attack):
    """the reaper: a black hooded robe, a skull, a long scythe"""
    robe, robe_d = (30, 28, 34), (14, 12, 18)
    bone = (226, 216, 190)
    blade = (200, 210, 214)
    d.polygon([(22, 12 + ry), (36, 12 + ry), (39, 32 + ry), (18, 33 + ry)], fill=rgba(robe))
    d.line([(29, 14 + ry), (29, 32 + ry)], fill=rgba(robe_d))
    d.polygon([(24, 13 + ry), (36, 13 + ry), (34, 1 + ry), (26, 1 + ry)], fill=rgba(robe_d))  # hood
    d.ellipse([27, 4 + ry, 34, 11 + ry], fill=rgba(bone))                                     # skull
    d.point((30, 7 + ry), fill=rgba((120, 255, 200)))
    d.point((33, 7 + ry), fill=rgba((120, 255, 200)))
    d.line([(29, 10 + ry), (33, 10 + ry)], fill=rgba(robe_d))
    if attack:  # scythe swung high
        d.line([(30, 30 + ry), (44, 0 + ry)], fill=rgba((90, 70, 50)), width=2)
        d.polygon([(44, 0 + ry), (60, 6 + ry), (46, 3 + ry)], fill=rgba(blade))
        d.line([(34, 16 + ry), (39, 12 + ry)], fill=rgba(bone), width=2)
    else:  # scythe upright, blade over his head
        d.line([(40, 34 + ry), (40, 0 + ry)], fill=rgba((90, 70, 50)), width=2)
        d.polygon([(40, 0 + ry), (28, 4 + ry), (38, 3 + ry)], fill=rgba(blade))
        d.line([(34, 17 + ry), (39, 17 + ry)], fill=rgba(bone), width=2)


def make_riders():
    for kind, name in (("conquest", "conquest"), ("war", "war"), ("famine", "famine"),
                       ("pale_rider", "pale_rider")):
        frames = [rider_frame(kind, i) for i in range(4)] + [rider_frame(kind, 0, "attack"),
                                                             rider_frame(kind, 0, "rear")]
        save(strip(frames), name + ".png")


make_vault()
make_riders()


def make_purple_fx():
    # mechanical spider (14x10), 4 frames: legs scuttling
    frames = []
    for step in range(4):
        im = new(14, 10)
        d = ImageDraw.Draw(im)
        for i, x in enumerate((3, 5, 8, 10)):
            up = (step + i) % 2
            d.line([(x, 5), (x - 2 if i < 2 else x + 2, 8 - up)], fill=rgba((150, 156, 168)))
            d.line([(x, 5), (x - 2 if i < 2 else x + 2, 2 + up)], fill=rgba((150, 156, 168)))
        d.ellipse([4, 3, 10, 7], fill=rgba((70, 74, 86)))
        d.point((9, 4), fill=rgba((230, 90, 255)))
        d.point((9, 6), fill=rgba((230, 90, 255)))
        frames.append(outline(im))
    save(strip(frames), "spider.png")
    # thrown net (12x12)
    im = new(12, 12)
    d = ImageDraw.Draw(im)
    for k in range(1, 12, 3):
        d.line([(k, 1), (k, 10)], fill=rgba((190, 180, 150)))
        d.line([(1, k), (10, k)], fill=rgba((190, 180, 150)))
    for x, y in ((0, 0), (11, 0), (0, 11), (11, 11)):
        d.point((x, y), fill=rgba((120, 120, 130)))
    save(im, "net.png")


make_purple_fx()


# ---------------------------------------------------------------- crypt: the Lich's skeleton mages
ICE = (150, 220, 255)


def skeleton_mage_frame(step, cast=False):
    """Skeleton mage: a hooded skeleton in a frost-blue robe, an ice crystal on a crooked staff
    (24x28, facing right). cast: staff raised, crystal blazing."""
    im = new(24, 28)
    d = ImageDraw.Draw(im)
    bob = [0, 1, 0, 1][step]
    sway = [-1, 0, 1, 0][step]
    d.polygon([(8, 11 + bob), (16, 11 + bob), (19 + sway, 26), (5 + sway, 26)], fill=rgba((40, 70, 110)))
    d.line([(12, 12 + bob), (12, 26)], fill=rgba((26, 46, 76)))
    for x in range(6, 19, 4):
        d.line([(x + sway, 24), (x + 1 + sway, 26)], fill=rgba((26, 46, 76)))     # ragged hem
    d.polygon([(7, 4 + bob), (16, 4 + bob), (18, 12 + bob), (6, 12 + bob)], fill=rgba((52, 88, 132)))  # hood
    d.ellipse([9, 4 + bob, 15, 10 + bob], fill=rgba(K["bone"]))                  # skull in the hood
    d.rectangle([10, 6 + bob, 11, 7 + bob], fill=rgba(K["dark"]))              # eye sockets
    d.rectangle([13, 6 + bob, 14, 7 + bob], fill=rgba(K["dark"]))
    d.point((11, 7 + bob), fill=rgba(ICE))
    d.point((14, 7 + bob), fill=rgba(ICE))
    d.line([(10, 9 + bob), (14, 9 + bob)], fill=rgba(K["bone_d"]))              # jaw
    if cast:
        d.line([(15, 14 + bob), (20, 6 + bob)], fill=rgba(K["bone"]))             # arm up
        d.line([(20, 1 + bob), (20, 22 + bob)], fill=rgba(K["wood"]))
        d.polygon([(20, -1 + bob), (23, 3 + bob), (20, 7 + bob), (17, 3 + bob)], fill=rgba((220, 245, 255)))
        for dx, dy in ((-3, -1), (3, -1), (0, -4), (0, 5)):
            d.point((20 + dx, 3 + bob + dy), fill=rgba(ICE))
    else:
        d.line([(15, 15 + bob), (19, 15 + bob)], fill=rgba(K["bone"]))
        d.line([(19, 5 + bob), (19, 26)], fill=rgba(K["wood"]))
        d.polygon([(19, 2 + bob), (21, 5 + bob), (19, 8 + bob), (17, 5 + bob)], fill=rgba(ICE))
    return outline(im)


def make_skeleton_mage():
    frames = [skeleton_mage_frame(i) for i in range(4)] + [skeleton_mage_frame(0, cast=True)]
    save(strip(frames), "skeleton_mage.png")


make_skeleton_mage()


# ---------------------------------------------------------------- crypt: the resurrection stone
def res_stone_frame(broken):
    """A standing rune stone on a little plinth (16x26). Intact: glowing blue runes; broken: split in
    two, runes dark."""
    im = new(16, 26)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 21, 14, 25], fill=rgba((70, 66, 72)))                       # plinth
    d.line([(1, 21), (14, 21)], fill=rgba((104, 100, 108)))
    stone, light = (96, 98, 112), (128, 130, 146)
    if not broken:
        d.polygon([(4, 21), (3, 6), (6, 1), (10, 1), (13, 6), (12, 21)], fill=rgba(stone))
        d.line([(4, 7), (6, 2)], fill=rgba(light))
        for (x, y) in [(8, 5), (7, 8), (9, 8), (8, 11), (6, 14), (10, 14), (8, 17)]:  # runes
            d.point((x, y), fill=rgba((150, 220, 255)))
        d.line([(7, 11), (9, 11)], fill=rgba((110, 190, 255)))
    else:
        d.polygon([(4, 21), (3, 12), (7, 10), (8, 14), (8, 21)], fill=rgba(stone))     # standing half
        d.polygon([(9, 21), (9, 15), (12, 13), (14, 17), (13, 21)], fill=rgba((84, 86, 98)))
        d.polygon([(10, 24), (15, 22), (15, 25)], fill=rgba((84, 86, 98)))             # a fallen shard
        for (x, y) in [(5, 14), (6, 17), (11, 17)]:
            d.point((x, y), fill=rgba((60, 64, 80)))
    return outline(im)


def make_res_stone():
    save(strip([res_stone_frame(False), res_stone_frame(True)]), "res_stone.png")


make_res_stone()


# ---------------------------------------------------------------- the devil deal merchant
def merchant_frame(step):
    """The merchant: a hunched figure in a black monk's habit, his face hidden by a tarnished brass
    coin with a square hole, an ember burning behind it (32x40, facing the player)."""
    im = new(32, 40)
    d = ImageDraw.Draw(im)
    bob = [0, 0, 1, 1][step]
    robe, robe_l, robe_d = (40, 34, 44), (62, 54, 68), (24, 20, 28)
    brass, brass_l, brass_d = (168, 128, 54), (222, 184, 92), (104, 74, 30)
    d.polygon([(9, 16 + bob), (22, 16 + bob), (28, 39), (3, 39)], fill=rgba(robe))       # habit
    for x0, x1 in ((12, 9), (19, 22)):
        d.line([(x0, 28 + bob), (x1, 39)], fill=rgba(robe_d))                            # folds
    d.polygon([(6, 17 + bob), (25, 17 + bob), (28, 25 + bob), (3, 25 + bob)], fill=rgba(robe_l))  # cape
    d.line([(3, 25 + bob), (28, 25 + bob)], fill=rgba(robe_d))
    d.polygon([(15, 0 + bob), (22, 4 + bob), (25, 12 + bob), (23, 20 + bob), (8, 20 + bob),
               (6, 12 + bob), (9, 4 + bob)], fill=rgba(robe_l))                          # hood
    d.line([(15, 0 + bob), (9, 4 + bob), (6, 12 + bob)], fill=rgba((82, 72, 90)))
    d.ellipse([8, 4 + bob, 23, 20 + bob], fill=rgba((8, 6, 10)))                         # its shadow
    d.ellipse([10, 6 + bob, 21, 17 + bob], fill=rgba(brass), outline=rgba(brass_d))      # coin mask
    d.arc([11, 7 + bob, 20, 16 + bob], 170, 290, fill=rgba(brass_l))
    for p in ((15, 8), (15, 15), (12, 11), (19, 11)):                                    # worn marks
        d.point((p[0], p[1] + bob), fill=rgba(brass_d))
    d.rectangle([14, 10 + bob, 17, 13 + bob], fill=rgba((12, 6, 8)))                     # square hole
    ember = [(255, 70, 40), (255, 120, 60), (255, 70, 40), (190, 40, 30)][step]
    d.rectangle([15, 11 + bob, 16, 12 + bob], fill=rgba(ember))
    d.polygon([(6, 25 + bob), (25, 25 + bob), (21, 31 + bob), (10, 31 + bob)], fill=rgba(robe))   # sleeves
    d.line([(15, 25 + bob), (15, 31 + bob)], fill=rgba(robe_d))
    return outline(im)


def merchant_table():
    """His money table: a dark cloth over old wood, heaped with coins and banknotes (56x26)."""
    im = new(56, 26)
    d = ImageDraw.Draw(im)
    wood, wood_d = (84, 56, 38), (52, 34, 24)
    cloth, cloth_d = (92, 24, 34), (60, 14, 24)
    gold, gold_l, gold_d = (222, 174, 58), (255, 226, 124), (150, 104, 30)
    for x in (3, 49):
        d.rectangle([x, 14, x + 3, 25], fill=rgba(wood_d))                               # legs
    d.rectangle([1, 8, 54, 17], fill=rgba(wood))
    d.rectangle([6, 7, 49, 15], fill=rgba(cloth))
    d.rectangle([6, 16, 49, 20], fill=rgba(cloth_d))                                     # hanging edge
    for x in range(7, 49, 4):
        d.point((x, 21), fill=rgba(gold_d))                                              # fringe

    def stack(x, base, n):
        for i in range(n):
            y = base - i * 2
            d.line([(x, y), (x + 4, y)], fill=rgba(gold_d))
            d.line([(x, y - 1), (x + 4, y - 1)], fill=rgba(gold))
        d.line([(x + 1, base - n * 2), (x + 3, base - n * 2)], fill=rgba(gold_l))

    for x, base, n in ((9, 12, 3), (15, 13, 5), (21, 12, 2), (43, 12, 4)):
        stack(x, base, n)
    for i in range(3):                                                                   # banknotes
        d.rectangle([28 + i, 11 - i * 2, 37 + i, 13 - i * 2], fill=rgba((104, 138, 96)), outline=rgba((58, 84, 58)))
    d.rectangle([33, 7, 35, 9], fill=rgba((210, 200, 170)))                              # paper band
    for x, y in ((26, 14), (40, 14), (13, 14), (47, 14), (31, 15)):                      # loose coins
        d.line([(x, y), (x + 1, y)], fill=rgba(gold_l))
    return outline(im)


def merchant_rug():
    """The worn rug under him (96x64)."""
    im = new(96, 64)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 2, 93, 61], fill=rgba((58, 20, 28)))
    d.rectangle([5, 5, 90, 58], outline=rgba((128, 94, 42)))
    d.rectangle([8, 8, 87, 55], outline=rgba((84, 30, 36)))
    d.polygon([(48, 14), (74, 32), (48, 50), (22, 32)], outline=rgba((128, 94, 42)))
    d.rectangle([44, 28, 52, 36], outline=rgba((128, 94, 42)))
    for y in range(3, 61, 3):                                                            # fringes
        d.line([(0, y), (1, y)], fill=rgba((128, 94, 42)))
        d.line([(94, y), (95, y)], fill=rgba((128, 94, 42)))
    return im


def make_merchant():
    save(strip([merchant_frame(i) for i in range(4)]), "merchant.png")
    save(merchant_table(), "merchant_table.png")
    save(merchant_rug(), "merchant_rug.png")


make_merchant()


# ---------------------------------------------------------------- keys and the Cantina's safe
def make_key_and_safe():
    gold, gold_l, gold_d = (226, 178, 66), (255, 228, 130), (146, 102, 34)
    im = new(16, 10)
    d = ImageDraw.Draw(im)
    d.ellipse([1, 1, 7, 8], outline=rgba(gold), width=2)
    d.rectangle([7, 4, 14, 5], fill=rgba(gold))
    d.rectangle([11, 6, 11, 8], fill=rgba(gold_d))
    d.rectangle([13, 6, 14, 7], fill=rgba(gold_d))
    d.line([(2, 2), (4, 1)], fill=rgba(gold_l))
    d.line([(7, 4), (14, 4)], fill=rgba(gold_l))
    save(outline(im), "key.png")
    frames = []
    for opened in (False, True):
        im = new(28, 26)
        d = ImageDraw.Draw(im)
        body, body_l, body_d = (74, 80, 92), (112, 120, 134), (46, 50, 60)
        d.rectangle([3, 3, 24, 22], fill=rgba(body))
        d.rectangle([3, 3, 24, 5], fill=rgba(body_l))
        d.rectangle([4, 23, 7, 24], fill=rgba(body_d))
        d.rectangle([20, 23, 23, 24], fill=rgba(body_d))
        if opened:
            d.rectangle([6, 8, 21, 20], fill=rgba((16, 16, 20)))
            d.line([(6, 14), (21, 14)], fill=rgba(body_d))
            d.rectangle([1, 7, 4, 21], fill=rgba(body_l))                    # the door, swung open
        else:
            d.rectangle([6, 8, 21, 20], fill=rgba(body_d), outline=rgba(body_l))
            d.ellipse([10, 10, 17, 17], fill=rgba(body_l), outline=rgba((30, 32, 38)))   # dial
            d.line([(13, 11), (13, 13)], fill=rgba((230, 80, 60)))
            d.line([(19, 12), (19, 16)], fill=rgba(gold))                    # handle
        frames.append(outline(im))
    save(strip(frames), "safe.png")


def make_key_halves():
    """Green's and White's cell keys, snapped in two: green shop / ship half, white shop / ship half."""
    out = []
    for c, l, dk in (((72, 190, 84), (160, 245, 160), (34, 104, 48)), ((206, 206, 224), (255, 255, 255), (128, 128, 156))):
        im = new(16, 10)
        d = ImageDraw.Draw(im)
        d.ellipse([1, 1, 7, 8], outline=rgba(c), width=2)
        d.rectangle([7, 4, 14, 5], fill=rgba(c))
        d.rectangle([11, 6, 11, 8], fill=rgba(dk))
        d.rectangle([13, 6, 14, 7], fill=rgba(dk))
        d.line([(2, 2), (4, 1)], fill=rgba(l))
        d.line([(7, 4), (14, 4)], fill=rgba(l))
        im = outline(im)
        for left in (True, False):
            half = im.copy()
            for x in range(16):
                for y in range(10):
                    if (x + y % 2 < 9) != left:                              # a jagged break
                        half.putpixel((x, y), (0, 0, 0, 0))
            out.append(half)
    save(strip(out), "key_halves.png")


make_key_and_safe()
make_key_halves()
print("sprites ok ->", OUT)
