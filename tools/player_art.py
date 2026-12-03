"""Hand-drawn player sprite (Dead Space style engineer, chibi proportions)."""

PAL = {
    ".": None,
    "K": (11, 10, 13),
    "h": (59, 46, 39),
    "H": (110, 85, 65),
    "L": (168, 132, 90),
    "v": (20, 26, 31),
    "c": (79, 230, 255),
    "C": (217, 255, 255),
    "a": (43, 35, 32),
    "A": (92, 69, 53),
    "B": (141, 107, 73),
    "r": (150, 64, 30),
    "j": (21, 18, 23),
    "s": (15, 58, 46),
    "g": (88, 92, 98),
    "G": (157, 163, 168),
}

E = "." * 32


def _head_front():
    rows = [E,
            "..........KKKKKKKKKKKK..........",
            "........KKhHHHHHHHHHHhKK........",
            ".......KhHHLLHHHHHHHHHHhK.......",
            "......KhHHLLHHHHHHHHHHHHhK......",
            "......KhHLLHHHHHHHHHHHHHhK......",
            ".....KhHHLHHHHHHHHHHHHHHHhK.....",
            ".....KhHHH" + "K" * 12 + "HHHhK....."]
    interior = ["vjvjvvjvjv", "jcCcjjcCcj", "jjcjjjjcjj", "vjvjvvjvjv"]
    for i, it in enumerate(interior):
        left = ".....KhLHHK" if i < 2 else ".....KhHHHK"
        rows.append(left + it + "KHHHhK.....")
    rows += [".....KhHHH" + "K" * 12 + "HHHhK.....",
             "......KhHHrHHHHHHHHHHrHHhK......",
             "......KKhhHHHHHHHHHHHHhhKK......",
             "........KKKhhhhhhhhhhKKK........"]
    return rows


def _head_back():
    plain = ".....KhHHhHHHHHHHHHHHHhHHhK....."
    return [E,
            "..........KKKKKKKKKKKK..........",
            "........KKhHHHHHHHHHHhKK........",
            ".......KhHHLLHHHHHHHHHHhK.......",
            "......KhHHLLHHHHHHHHHHHHhK......",
            "......KhHLLHHHHHHHHHHHHHhK......",
            ".....KhHHLHHHHHHHHHHHHHHHhK.....",
            plain, plain,
            ".....KhHHhhhhhhhhhhhhhhHHhK.....",
            ".....KhHHhHrrHHHHHHrrHhHHhK.....",
            plain, plain,
            "......KhHHrHHHHHHHHHHrHHhK......",
            "......KKhhHHHHHHHHHHHHhhKK......",
            "........KKKhhhhhhhhhhKKK........"]


def _head_side():
    rows = [E,
            "...........KKKKKKKKKK...........",
            ".........KKhHHHHHHHHhKK.........",
            "........KhHHLLHHHHHHHHhK........",
            ".......KhHLLHHHHHHHHHHHhK.......",
            ".......KhHLHHHHHHHHHHHHhK.......",
            "......KhHHLHHHHHHHHHHHHHhK......",
            "......KhHHHHHHHHH" + "K" * 9 + "......"]
    interior = ["vjvjvjv", "jjjcCcj", "jjjjcjj", "vjvjvjv"]
    for i, it in enumerate(interior):
        mid = "HLHHHHHHH" if i < 2 else "HHHHHHHHH"
        rows.append("......Kh" + mid + "K" + it + "K......")
    rows += ["......KhHHHHHHHHH" + "K" * 9 + "......",
             "......KhHHHrHHHHHHHHHHhK........"[:32],
             ".......KKhhHHHHHHHHHHhhKK.......",
             ".........KKKhhhhhhhhKKK........."]
    return rows


BODY_FRONT = [
    "..........KjjjjjjjjjjK..........",
    "......KKAABBAAAAAAAABBAAKK......",
    ".....KaABBAKAArrrrAAKABBAaK.....",
    ".....KaABAAKAAArrAAAKAABAaK.....",
    ".....KaAAaKAAAAAAAAAAKaAAaK.....",
    ".....KggKKjAAAAAAAAAAjKKggK.....",
    ".....KGgK.KjjrrjjrrjjK.KgGK.....",
    "......KK..KaaAAaaAAaaK..KK......",
]
BODY_BACK = [
    "..........KjjjjjjjjjjK..........",
    "......KKAABBAAAAAAAABBAAKK......",
    ".....KaABBAAAAKssKAAAABBAaK.....",
    ".....KaABAAAAAKssKAAAAABAaK.....",
    ".....KaAAaAAAAKssKAAAAaAAaK.....",
    ".....KggKKjAAAKssKAAAjKKggK.....",
    ".....KGgK.KjjjjjjjjjjK.KgGK.....",
    "......KK..KaaAAaaAAaaK..KK......",
]
LEGS_FRONT = [
    "..........KaAAAKKAAAaK..........",
    "..........KaABAKKABAaK..........",
    "..........KaAAAKKAAAaK..........",
    "..........KjjjjKKjjjjK..........",
    "..........KgggGKKGgggK..........",
    ".........KggggGKKGggggK.........",
    ".........KKKKKKKKKKKKKK.........",
    E,
]
BODY_SIDE = [
    "...........KjjjjjjjjK...........",
    ".........KKAAABBAAAAAKK.........",
    "........KsKaABBBAAAAAAK.........",
    "........KsKaAABAAAAgggK.........",
    "........KsKaAAAAAAKgGgK.........",
    "........KKKjAAAAAAjKKK..........",
    "..........KjjrrjjrrjK...........",
    "..........KaaAAaaAAaK...........",
]
LEGS_SIDE_IDLE = [
    "...........KaAAAAAaK............",
    "...........KaABAABaK............",
    "...........KaAAAAAaK............",
    "...........KjjjjjjjK............",
    "...........KggggGGgK............",
    "...........KgggggGGgK...........",
    "...........KKKKKKKKKK...........",
    E,
]
LEGS_SIDE_STRIDE = [
    "..........KaAAKKAAaK............",
    ".........KaABK..KABaK...........",
    "........KaAAK....KAAaK..........",
    "........KjjjK....KjjjK..........",
    ".......KgggK......KgggGK........",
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
    # bob frame: whole sprite 1px lower with idle legs
    f["side_2"] = [E] + (hs + BODY_SIDE + LEGS_SIDE_IDLE)[:-1]
    for k, v in f.items():
        _check(k, v)
    return f
