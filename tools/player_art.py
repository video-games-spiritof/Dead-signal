"""Hand-drawn player sprite: chibi blue space marine (ODST-style drop trooper)."""

PAL = {
    ".": None,
    "K": (8, 10, 16),        # outline
    "n": (24, 40, 72),       # armour dark
    "N": (44, 78, 134),      # armour mid
    "L": (88, 132, 196),     # armour light
    "v": (14, 16, 22),       # visor
    "o": (232, 140, 40),     # visor glint
    "O": (255, 214, 130),    # visor glint bright
    "g": (34, 36, 44),       # undersuit / backpack
    "G": (112, 118, 130),    # metal grey
    "s": (12, 50, 44),       # status light slot (lit in game)
}

E = "." * 32


def _head_front():
    rows = [E,
            "..........KKKKKKKKKKKK..........",
            "........KKnNNNNNNNNNNnKK........",
            ".......KnNNLLNNNNNNNNNNnK.......",
            "......KnNNLLNNNNNNNNNNNNnK......",
            "......KnNLLNNNNNNNNNNNNNnK......",
            ".....KnNNLNNNNNNNNNNNNNNNnK.....",
            ".....KnNN" + "K" * 14 + "NNnK....."]
    for it in ["vvvvvvvvvoOv", "vvvvvvvvoOvv", "vvvvvvvovvvv"]:
        rows.append(".....KnNNK" + it + "KNNnK.....")
    rows += [".....KnNNNKvvvvvvvvvvKNNNnK.....",
             ".....KnNNNN" + "K" * 10 + "NNNNnK.....",
             "......KnGgNNNNNNNNNNNNgGnK......",
             "......KKnGGnnNNNNNNnnGGnKK......",
             "........KKKnnnnnnnnnnKKK........"]
    return rows


def _head_back():
    plain = ".....KnNNnNNNNNNNNNNNNnNNnK....."
    return [E,
            "..........KKKKKKKKKKKK..........",
            "........KKnNNNNNNNNNNnKK........",
            ".......KnNNLLNNNNNNNNNNnK.......",
            "......KnNNLLNNNNNNNNNNNNnK......",
            "......KnNLLNNNNNNNNNNNNNnK......",
            ".....KnNNLNNNNNNNNNNNNNNNnK.....",
            plain, plain,
            ".....KnNNnnnnnnnnnnnnnnNNnK.....",
            ".....KnNNnNGGNNNNNNGGNnNNnK.....",
            plain, plain,
            "......KnNNNNNNNNNNNNNNNNnK......",
            "......KKnnNNNNNNNNNNNNnnKK......",
            "........KKKnnnnnnnnnnKKK........"]


def _head_side():
    rows = [E,
            "...........KKKKKKKKKK...........",
            ".........KKnNNNNNNNNnKK.........",
            "........KnNNLLNNNNNNNNnK........",
            ".......KnNLLNNNNNNNNNNNnK.......",
            ".......KnNLNNNNNNNNNNNNnK.......",
            "......KnNNLNNNNNNNNNNNNNnK......",
            "......KnNNNNNNNNN" + "K" * 9 + "......"]
    for it in ["vvvvvoO", "vvvvoOv", "vvvvvvv", "vvvvvvv"]:
        rows.append("......KnNLNNNNNNNK" + it + "K......")
    rows += ["......KnNNNNNNNNN" + "K" * 9 + "......",
             "......KnNNNNNNNNNNNNGgGnK.......",
             ".......KKnnNNNNNNNNNNnnKK.......",
             ".........KKKnnnnnnnnKKK........."]
    return rows


def _wrap(rows):
    return ["...." + r + "...." for r in rows]


BODY_FRONT = ["..........KggggggggggK.........."] + _wrap([
    "KKNLLLNKggggggggKNLLLNKK",
    "KnNLLNNKKNNNNNNKKNNLLNnK",
    "KnNNNNNKKnNLLNnKKNNNNNnK",
    ".KnnnnKKgnNNNNngKKnnnnK.",
    "..KgGK.KggnNNnggK.KGgK..",
    "..KGGK.KGGGgGGGGK.KGGK..",
    "...KK..KnNNnnNNnK..KK...",
])
BODY_BACK = ["..........KggggggggggK.........."] + _wrap([
    "KKNLLLNKggggggggKNLLLNKK",
    "KnNLLNNKKggggggKKNNLLNnK",
    "KnNNNNNKKgGssGgKKNNNNNnK",
    ".KnnnnKKggGssGggKKnnnnK.",
    "..KgGK.KggggggggK.KGgK..",
    "..KGGK.KGGGgGGGGK.KGGK..",
    "...KK..KnNNnnNNnK..KK...",
])
LEGS_FRONT = [
    "..........KnNNnKKnNNnK..........",
    "..........KnLNnKKnLNnK..........",
    "..........KnNNnKKnNNnK..........",
    "..........KggggKKggggK..........",
    "..........KnNNnKKnNNnK..........",
    ".........KnNNNnKKnNNNnK.........",
    ".........KKKKKKKKKKKKKK.........",
    E,
]
BODY_SIDE = [
    "...........KggggggggK...........",
    ".......KKKKNNLLLLNNKK...........",
    "......KgGKnNLLLLLLNnK...........",
    "......KgsKnNNNNNNNnnKgggK.......",
    "......KgsKKnnnnnnnnKKGGGK.......",
    "......KKKKgnNNNNNngK............",
    "..........KGGGgGGGGK............",
    "..........KnNNnnNNnK............",
]
LEGS_SIDE_IDLE = [
    "...........KnNNNNnK.............",
    "...........KnLLNNnK.............",
    "...........KnNNNNnK.............",
    "...........KggggggK.............",
    "...........KnNNNNnK.............",
    "...........KnNNNNNNK............",
    "...........KKKKKKKKK............",
    E,
]
LEGS_SIDE_STRIDE = [
    "..........KnNNKKNNnK............",
    ".........KnLNK..KNLnK...........",
    "........KnNNK....KNNnK..........",
    "........KgggK....KgggK..........",
    ".......KnNNK......KnNNNK........",
    ".......KKKKK......KKKKKK........",
    E,
    E,
]


def _lift_leg(legs, cols):
    """Raise one leg: drop its 3rd row so the boot sits 1px higher."""
    out = [list(r) for r in legs]
    lo, hi = cols
    src = [r[lo:hi] for r in legs]
    newcol = src[:2] + src[3:] + [["."] * (hi - lo)]
    for y in range(len(out)):
        out[y][lo:hi] = newcol[y]
    return ["".join(r) for r in out]


def _check(name, rows):
    assert len(rows) == 32, (name, len(rows))
    for i, r in enumerate(rows):
        assert len(r) == 32, (name, i, len(r), r)


def frames():
    """Return dict name -> list of 32 strings."""
    hf, hb, hs = _head_front(), _head_back(), _head_side()
    f = {}
    f["down_0"] = hf + BODY_FRONT + LEGS_FRONT
    f["down_1"] = hf + BODY_FRONT + _lift_leg(LEGS_FRONT, (10, 16))
    f["down_2"] = hf + BODY_FRONT + _lift_leg(LEGS_FRONT, (16, 22))
    f["up_0"] = hb + BODY_BACK + LEGS_FRONT
    f["up_1"] = hb + BODY_BACK + _lift_leg(LEGS_FRONT, (10, 16))
    f["up_2"] = hb + BODY_BACK + _lift_leg(LEGS_FRONT, (16, 22))
    f["side_0"] = hs + BODY_SIDE + LEGS_SIDE_IDLE
    f["side_1"] = hs + BODY_SIDE + LEGS_SIDE_STRIDE
    f["side_2"] = [E] + (hs + BODY_SIDE + LEGS_SIDE_IDLE)[:-1]
    for k, v in f.items():
        _check(k, v)
    return f
