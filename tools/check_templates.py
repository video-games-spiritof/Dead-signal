#!/usr/bin/env python3
"""Check the hand-designed rooms in scripts/room_templates.gd.

Every layout must: have rows of equal width, keep its outer ring clear (corridors can enter
anywhere), have every walkable cell reachable, and use only known symbols. Arenas must also
have the computer (C) on the top row with clear floor in front of it, and one boss start (B).
Relic rooms need exactly one R, the merchant room one M. (Gaps wide enough for the big bosses are checked by eye.)

    python3 tools/check_templates.py
"""
import os
import re
import sys
from collections import deque

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "scripts", "room_templates.gd")
SOLID = set("#op")
KNOWN = set(".#op~CBRDM")


def parse(text):
    """{section: {area: rows}} from the GDScript constants."""
    out = {}
    for section in ("ARENAS", "SET_PIECES", "RELIC_ROOMS", "VAULTS", "MERCHANT_ROOM"):
        m = re.search(r"const %s: Dictionary = \{(.*?)\n\}" % section, text, re.S)
        body = m.group(1)
        out[section] = {}
        for am in re.finditer(r'"(\w+)": \{[^\[]*"rows": \[(.*?)\]\}', body, re.S):
            out[section][am.group(1)] = re.findall(r'"([^"]*)"', am.group(2))
    return out


def check(kind, area, rows):
    errs = []
    w, h = len(rows[0]), len(rows)
    for i, r in enumerate(rows):
        if len(r) != w:
            errs.append("row %d is %d wide, expected %d" % (i, len(r), w))
        bad = set(r) - KNOWN
        if bad:
            errs.append("row %d: unknown symbols %s" % (i, "".join(sorted(bad))))
    g = [r.ljust(w, ".") for r in rows]
    for x in range(w):
        for y in range(h):
            if (x in (0, w - 1) or y in (0, h - 1)) and g[y][x] in SOLID | {"~"}:
                errs.append("edge cell %d,%d must stay clear" % (x, y))
    walk = [(x, y) for y in range(h) for x in range(w) if g[y][x] not in SOLID]
    seen = {walk[0]}
    q = deque([walk[0]])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if 0 <= n[0] < w and 0 <= n[1] < h and n not in seen and g[n[1]][n[0]] not in SOLID:
                seen.add(n)
                q.append(n)
    if len(seen) != len(walk):
        errs.append("%d walkable cells can't be reached" % (len(walk) - len(seen)))
    if kind == "ARENAS":
        if "C" not in g[0]:
            errs.append("no computer (C) on the top row")
        else:
            cx = g[0].index("C")
            if any(g[1][x] != "." for x in range(max(0, cx - 1), min(w, cx + 2))):
                errs.append("the cells in front of the computer must be clear")
        if sum(r.count("B") for r in g) != 1:
            errs.append("needs exactly one boss start (B)")
    if kind == "VAULTS":
        if sum(r.count("B") for r in g) != 1:
            errs.append("needs exactly one rider start (B)")
        if not any("D" in r for r in g):
            errs.append("needs a door (D)")
    if kind == "RELIC_ROOMS" and sum(r.count("R") for r in g) != 1:
        errs.append("needs exactly one relic (R)")
    if kind == "MERCHANT_ROOM" and sum(r.count("M") for r in g) != 1:
        errs.append("needs exactly one merchant (M)")
    return errs


def main():
    data = parse(open(SRC).read())
    failed = 0
    for kind, areas in data.items():
        for area, rows in areas.items():
            errs = check(kind, area, rows)
            failed += bool(errs)
            print("%-4s %-11s %-10s %s" % ("OK" if not errs else "BAD", kind, area, "; ".join(errs)))
    print("%d layouts, %d with problems" % (sum(len(a) for a in data.values()), failed))
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
