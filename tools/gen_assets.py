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
def make_player():
    f = player_art.frames()
    order = ["down_0", "down_1", "down_0", "down_2",
             "up_0", "up_1", "up_0", "up_2",
             "side_0", "side_1", "side_2", "side_1"]
    imgs = []
    for k in order:
        im = new(32, 32)
        for y, row in enumerate(f[k]):
            for x, ch in enumerate(row):
                c = player_art.PAL[ch]
                if c:
                    im.putpixel((x, y), rgba(c))
        imgs.append(im)
    # 3 rows of 4 frames: down, up, side(right)
    sheet = new(32 * 4, 32 * 3)
    for i, im in enumerate(imgs):
        sheet.paste(im, ((i % 4) * 32, (i // 4) * 32))
    save(sheet, "player.png")


# ---------------------------------------------------------------- aliens (shared palette)
A = {
    "c0": (26, 22, 38), "c1": (52, 44, 76), "c2": (92, 104, 132), "c3": (140, 160, 178),
    "glow": (150, 255, 110), "glow_d": (60, 190, 90), "teeth": (222, 222, 204),
    "mouth": (70, 10, 40), "claw": (196, 196, 176),
}


def _limb(d, pts, col, width=1):
    d.line(pts, fill=rgba(col), width=width, joint="curve")


def drone_frame(step, attack=False):
    """Slow biped alien drone, side view facing right."""
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    bob = 1 if step % 2 else 0
    # digitigrade legs (hip -> knee back -> foot)
    off = [(-2, 2), (0, 0), (2, -2), (0, 0)][step % 4]
    for i, o in enumerate(off):
        hx = 14 + i * 2
        col = A["c0"] if i == 0 else A["c1"]
        _limb(d, [(hx, 22 + bob), (hx - 3 + o, 26), (hx + 1 + o, 30)], col, 2)
        d.point((hx + 2 + o, 30), fill=rgba(A["claw"]))
    # tail
    sw = [0, 1, 0, -1][step % 4]
    _limb(d, [(11, 21 + bob), (6, 24 + sw), (2, 22 + sw), (1, 18 + sw)], A["c1"], 2)
    # back arm
    _limb(d, [(17, 16 + bob), (15, 21 + bob), (17, 25 + bob)], A["c0"], 1)
    # hunched ribbed torso
    d.ellipse([10, 13 + bob, 23, 24 + bob], fill=rgba(A["c1"]))
    for x in (13, 16, 19):
        d.line([(x, 15 + bob), (x - 1, 22 + bob)], fill=rgba(A["c0"]))
    for x, y in ((12, 13), (15, 12), (18, 12)):  # dorsal spikes
        d.polygon([(x, y + bob), (x + 2, y + bob), (x - 1, y - 4 + bob)], fill=rgba(A["c2"]))
    dots(d, [(14, 20 + bob), (18, 21 + bob)], A["glow"])
    # elongated eyeless head, dome sweeping back
    hy = bob
    d.polygon([(30, 12 + hy), (29, 9 + hy), (24, 5 + hy), (16, 2 + hy), (12, 4 + hy),
               (15, 8 + hy), (21, 13 + hy), (27, 14 + hy)], fill=rgba(A["c1"]))
    d.line([(15, 3 + hy), (24, 6 + hy), (28, 9 + hy)], fill=rgba(A["c3"]))
    d.line([(16, 5 + hy), (23, 8 + hy)], fill=rgba(A["c2"]))
    dots(d, [(22, 10 + hy), (19, 9 + hy)], A["glow"])  # bioluminescent pits
    # jaw with teeth
    d.polygon([(23, 12 + hy), (31, 12 + hy), (30, 15 + hy), (24, 15 + hy)], fill=rgba(A["mouth"]))
    dots(d, [(25, 12 + hy), (27, 12 + hy), (29, 12 + hy), (26, 15 + hy), (28, 15 + hy)], A["teeth"])
    # front arm with long claws
    if attack:
        pts = [(20, 16 + bob), (25, 10), (28, 3)]
        claws = [(28, 3), (31, 1), (30, 5)]
    else:
        pts = [(20, 16 + bob), (24, 20 + bob + sw), (27, 25 + bob)]
        claws = [(27, 25 + bob), (30, 27 + bob), (28, 28 + bob)]
    _limb(d, pts, A["c1"], 2)
    for c in claws[1:]:
        d.line([claws[0], c], fill=rgba(A["claw"]))
    return outline(im)


def make_drone():
    frames = [drone_frame(i) for i in range(4)] + [drone_frame(0, attack=True)]
    save(strip(frames), "drone.png")


def stalker_frame(step):
    """Fast insectoid quadruped, side view facing right."""
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    by = [0, 1, 0, -1][step]
    legs = {
        0: [(-5, 0), (-3, 1), (5, 0), (6, -1)],
        1: [(-2, 1), (0, 1), (2, 1), (3, 1)],
        2: [(3, 0), (4, 1), (-3, 0), (-2, 1)],
        3: [(-1, 0), (1, 0), (4, 1), (5, 0)],
    }[step]
    hips = [8, 11, 19, 22]
    for i, (dx, dy) in enumerate(legs):
        hx = hips[i]
        col = A["c0"] if i % 2 == 0 else A["c1"]
        # spider-like: knee goes up, foot down
        _limb(d, [(hx, 19 + by), (hx + dx // 2, 15 + by), (hx + dx, 29 - dy)], col, 1)
        d.point((hx + dx, 29 - dy), fill=rgba(A["claw"]))
    # abdomen + thorax
    d.ellipse([1, 13 + by, 11, 21 + by], fill=rgba(A["c1"]))
    dots(d, [(4, 19 + by), (7, 20 + by), (5, 17 + by)], A["glow"])
    d.ellipse([7, 14 + by, 25, 21 + by], fill=rgba(A["c1"]))
    d.line([(9, 15 + by), (23, 15 + by)], fill=rgba(A["c2"]))
    for x in (8, 12, 16, 20):
        d.polygon([(x, 15 + by), (x + 2, 15 + by), (x - 1, 10 + by)], fill=rgba(A["c2"]))
    # wedge head with slit eyes and mandibles
    d.polygon([(23, 14 + by), (31, 16 + by), (30, 18 + by), (23, 20 + by)], fill=rgba(A["c1"]))
    d.line([(26, 16 + by), (28, 16 + by)], fill=rgba(A["glow"]))
    d.line([(29, 18 + by), (31, 21 + by)], fill=rgba(A["teeth"]))
    d.line([(27, 19 + by), (29, 22 + by)], fill=rgba(A["teeth"]))
    return outline(im)


def make_stalker():
    save(strip([stalker_frame(i) for i in range(4)]), "stalker.png")


BR = {"sac": (138, 106, 154), "sac_d": (90, 63, 110), "sac_l": (194, 168, 208), "vein": (60, 34, 80),
      "egg": (125, 255, 106), "egg_d": (40, 150, 70)}


def brood_frame(phase, open_maw=False):
    """Brood Mother: bloated translucent egg sac crowned by a chitin head and tentacles."""
    im = new(64, 64)
    d = ImageDraw.Draw(im)
    sq = [0, 1, 2, 1][phase]
    sway = [-2, 0, 2, 0][phase]
    # chitin legs
    for lx, dx in ((14, -4), (24, -2), (38, 2), (48, 4)):
        _limb(d, [(lx, 52), (lx + dx, 58), (lx + dx * 2, 62)], A["c0"], 2)
        d.point((lx + dx * 2, 62), fill=rgba(A["claw"]))
    # tentacles behind
    for sx, ex in ((14, 2), (50, 62)):
        _limb(d, [(sx, 22), ((sx + ex) // 2, 12 + sway), (ex, 18 - sway), (ex + (2 if ex < 32 else -2), 28)], A["c1"], 3)
    # sac
    top = 14 + sq
    d.ellipse([5 - sq, top, 59 + sq, 58], fill=rgba(BR["sac_d"]))
    d.ellipse([8 - sq, top + 1, 56 + sq, 53], fill=rgba(BR["sac"]))
    d.ellipse([16, top + 3, 42, top + 18], fill=rgba(BR["sac_l"]))
    # eggs glowing through the skin
    for (x, y, r) in [(18, 34, 4), (44, 32, 5), (40, 46, 4), (22, 47, 3), (31, 40, 3), (50, 42, 3)]:
        d.ellipse([x - r, y - r + sq // 2, x + r, y + r + sq // 2], fill=rgba(BR["egg_d"]))
        d.ellipse([x - r + 1, y - r + 1 + sq // 2, x + r - 2, y + r - 2 + sq // 2], fill=rgba(BR["egg"]))
    vr = random.Random(5)
    for _ in range(8):
        x, y = vr.randint(12, 52), vr.randint(top + 6, 50)
        for _ in range(6):
            nx, ny = x + vr.randint(-3, 3), y + vr.randint(-1, 3)
            d.line([(x, y), (nx, ny)], fill=rgba(BR["vein"]))
            x, y = nx, ny
    # chitin crown head
    hy = top - 12
    d.polygon([(22, hy + 14), (24, hy + 4), (32, hy), (40, hy + 4), (42, hy + 14)], fill=rgba(A["c1"]))
    d.line([(26, hy + 4), (32, hy + 1), (38, hy + 4)], fill=rgba(A["c3"]))
    for x in (24, 32, 40):
        d.polygon([(x - 1, hy + 3), (x + 1, hy + 3), (x, hy - 4)], fill=rgba(A["c2"]))
    for (x, y) in [(27, hy + 7), (31, hy + 8), (36, hy + 7)]:
        d.rectangle([x, y, x + 1, y], fill=rgba(A["glow"]))
    d.line([(28, hy + 13), (26, hy + 17)], fill=rgba(A["teeth"]))
    d.line([(36, hy + 13), (38, hy + 17)], fill=rgba(A["teeth"]))
    # belly maw
    if open_maw:
        d.ellipse([24, 26, 40, 52], fill=rgba(A["mouth"]))
        d.ellipse([27, 30, 37, 48], fill=rgba((20, 4, 14)))
        for y in range(29, 50, 3):
            d.polygon([(25, y), (29, y + 1), (25, y + 2)], fill=rgba(A["teeth"]))
            d.polygon([(39, y), (35, y + 1), (39, y + 2)], fill=rgba(A["teeth"]))
        d.ellipse([29, 36, 35, 42], fill=rgba(BR["egg"]))
    else:
        d.line([(32, 28), (32, 50)], fill=rgba(A["mouth"]), width=2)
        for y in range(30, 50, 4):
            d.point((30, y), fill=rgba(A["teeth"]))
            d.point((34, y + 2), fill=rgba(A["teeth"]))
    return outline(im)


def make_brood():
    frames = [brood_frame(i) for i in range(4)] + [brood_frame(1, True), brood_frame(2, True)]
    save(strip(frames), "boss.png")


def make_hive():
    """Organic hive creep decals (32x24, 3 variants) and an alien egg (14x16)."""
    frames = []
    for v in range(3):
        im = new(32, 24)
        rr = random.Random(300 + v)
        d = ImageDraw.Draw(im)
        for _ in range(9):
            cx, cy = rr.randint(6, 26), rr.randint(5, 19)
            r = rr.randint(3, 7)
            d.ellipse([cx - r, cy - r * 0.7, cx + r, cy + r * 0.7], fill=rgba((58, 34, 70, 210)))
        for _ in range(6):
            x, y = rr.randint(4, 28), rr.randint(3, 21)
            if im.getpixel((x, y))[3]:
                d.line([(x, y), (x + rr.randint(-4, 4), y + rr.randint(-3, 3))], fill=rgba((96, 60, 112, 230)))
        for _ in range(4):
            x, y = rr.randint(6, 26), rr.randint(5, 19)
            if im.getpixel((x, y))[3]:
                d.point((x, y), fill=rgba((150, 255, 110)))
        frames.append(im)
    save(strip(frames), "creep.png")
    im = new(14, 16)
    d = ImageDraw.Draw(im)
    d.ellipse([1, 2, 12, 15], fill=rgba((84, 70, 96)))
    d.ellipse([3, 3, 9, 10], fill=rgba((120, 104, 132)))
    d.line([(4, 3), (7, 6), (10, 3)], fill=rgba((40, 30, 50)))
    d.point((7, 9), fill=rgba((150, 255, 110)))
    save(outline(im), "egg.png")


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
    if var == 4:  # alien creep
        for _ in range(60):
            x, y = int(8 + r.gauss(0, 3.5)), int(8 + r.gauss(0, 3.0))
            if 0 <= x <= 15 and 0 <= y <= 15:
                d.point((x, y), fill=rgba((62, 38, 74)))
        d.point((r.randint(5, 10), r.randint(5, 10)), fill=rgba((150, 255, 110)))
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
    if var == 3:  # hive resin growing over the panel
        rr = random.Random(9)
        for _ in range(26):
            x, y = rr.randint(0, 15), rr.randint(2, 13)
            d.point((x, y), fill=rgba((70, 44, 84)))
        d.line([(2, 13), (5, 6), (4, 2)], fill=rgba((96, 60, 112)))
        d.line([(11, 13), (12, 7)], fill=rgba((96, 60, 112)))
        d.point((5, 6), fill=rgba((150, 255, 110)))
    return im


def make_tiles():
    tiles = [plate(0), plate(1), plate(2), plate(3), grating(), hazard(),
             wall_top(), wall_face(0), wall_face(1), wall_face(2), wall_face(3), plate(4)]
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
    sheet = new(20 * 4, 10)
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
    # machine gun
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.rectangle([1, 2, 17, 5], fill=rgba(G1))
    d.rectangle([7, 5, 9, 8], fill=rgba(G3))   # mag
    d.rectangle([3, 5, 5, 7], fill=rgba(G3))
    d.line([(17, 4), (19, 4)], fill=rgba(G2))
    d.line([(2, 2), (15, 2)], fill=rgba(G2))
    d.point((14, 3), fill=rgba(acc))
    sheet.paste(outline(im), (40, 0))
    # grenade launcher-hand: a grenade
    im = new(20, 10)
    d = ImageDraw.Draw(im)
    d.ellipse([5, 2, 11, 8], fill=rgba((70, 90, 50)))
    d.rectangle([7, 1, 9, 2], fill=rgba(G2))
    d.point((8, 5), fill=rgba(acc))
    sheet.paste(outline(im), (60, 0))
    save(sheet, "weapons.png")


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


make_player()
make_drone()
make_stalker()
make_brood()
make_hive()
make_tiles()
make_props()
make_weapons()
make_fx()
make_lights()
make_ui()
print("sprites ok ->", OUT)
