#!/usr/bin/env python3
"""Check the facility's maps in scripts/ship_maps.gd.

Rooms and corridors must not overlap, rooms need a wall between them, every corridor must join at
least two places, doors and vents must lie in a corridor, everything must be reachable, and no
computer or key may be behind a locked door. Also counts keys and doors.

    python3 tools/check_maps.py
"""
import os
import re
import sys
from collections import deque

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts", "ship_maps.gd")
W, H, PAD = 116, 84, 2  # MapGen.W, H, OFFSET
ITEMS = {"computer", "key", "relic", "merchant", "safe", "half"}
AREA_RELIC = {"laboratory", "prison", "cantina", "junkyard", "bridge", "asylum", "crypt"}


def load():
    text = open(SRC).read()
    body = text[text.index("const MAPS: Dictionary = ") + len("const MAPS: Dictionary = "):]
    return eval(re.sub(r"\btrue\b", "True", body[:body.index("\n}\n") + 2]))


def names():
    """area ("" = all of them) -> room -> what it's called"""
    text = open(SRC).read()
    body = text[text.index("const NAMES := ") + len("const NAMES := "):]
    return eval(body[:body.index("\n}\n") + 2])


def cells(r):
    return {(x, y) for x in range(r[0], r[0] + r[2]) for y in range(r[1], r[1] + r[3])}


def main():
    maps, bad, keys, doors = load(), 0, 0, 0
    for area, m in maps.items():
        errs = []
        zones = {k: cells(v["r"]) for k, v in m["rooms"].items()}
        for i, h in enumerate(m["halls"]):
            zones["hall %d" % i] = cells(h["r"])
        names = list(zones)
        floor = {}
        for n in names:
            for c in zones[n]:
                if c in floor:
                    errs.append("%s overlaps %s" % (n, floor[c]))
                    break
                floor[c] = n
        near = lambda c: [(c[0] + dx, c[1] + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        links = {n: {floor[q] for c in zones[n] for q in near(c) if q in floor} - {n} for n in names}
        for n in names:
            if n.startswith("hall") and len(links[n]) < 2:
                errs.append("%s joins only %s" % (n, links[n]))
            if not n.startswith("hall") and any(not o.startswith("hall") for o in links[n]):
                errs.append("%s has no wall towards %s" % (n, links[n]))
        for x, y in floor:
            if not (0 < x + PAD < W - 1 and 0 < y + PAD < H - 1):
                errs.append("cell %d,%d is off the map" % (x, y))
                break
        halls = set().union(*(zones[n] for n in names if n.startswith("hall")))
        for what in ("doors", "vents"):
            for d in m[what]:
                if not cells(d["r"]) <= halls:
                    errs.append("%s %s isn't in a corridor" % (what, d["r"]))

        def reach(shut):
            blocked = set().union(set(), *(cells(d["r"]) for d in m["doors"] if d["key"] in shut))
            start = next(iter(zones["metro"]))
            seen, q = {start}, deque([start])
            while q:
                for c in near(q.popleft()):
                    if c in floor and c not in seen and c not in blocked:
                        seen.add(c)
                        q.append(c)
            return seen

        if len(reach(())) != len(floor):
            errs.append("some places can't be reached")
        open_cells = reach(("normal", "green", "white"))
        nb = reach(("boss",))
        items = {}
        for n, r in m["rooms"].items():
            it = r.get("item")
            if it:
                items.setdefault(it, []).append(n)
                if it not in ITEMS:
                    errs.append("unknown item %s" % it)
            if it in ("computer", "key") and not zones[n] <= open_cells:
                errs.append("%s (%s) is behind a locked door" % (n, it))
            if it == "computer" and not zones[n] <= nb:
                errs.append("the computer is behind the boss")
            if r.get("tag") == "boss" and (r["r"][2] < 21 or r["r"][3] < 16):
                errs.append("the boss room is under 21 x 16")
        if len(items.get("computer", [])) != (area != "city"):  # runs end there: no computer, but the pod
            errs.append("needs exactly one computer (none in the city)")
        if sum(r.get("tag") == "memorial" for r in m["rooms"].values()) != (area == "city"):
            errs.append("only the city needs its memorial")
        if sum(r.get("tag") == "pod" for r in m["rooms"].values()) != (area == "city"):
            errs.append("only the city needs its pod")
        if len(items.get("half", [])) != (area in ("junkyard", "crypt")):
            errs.append("needs its half key")
        if len(items.get("relic", [])) != (area in AREA_RELIC):
            errs.append("needs its relic / disk")
        for v in m["vents"]:
            if "after" in v and m["rooms"].get(v["after"], {}).get("item") != "key":
                errs.append("vent after a key that isn't in %s" % v["after"])
        k, d = len(items.get("key", [])), sum(d["key"] == "normal" for d in m["doors"])
        keys, doors, bad = keys + k, doors + d, bad + bool(errs)
        n = sum(sum(z.get("has", {}).values()) for z in list(m["rooms"].values()) + m["halls"])
        print("%-4s %-11s %2d rooms, %d keys, %d doors, %2d monsters  %s" % ("BAD" if errs else "OK", area, len(m["rooms"]), k, d, n, "; ".join(errs)))
    print("%d keys for %d normal doors, %d maps with problems" % (keys, doors, bad))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
