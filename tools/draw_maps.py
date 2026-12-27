#!/usr/bin/env python3
"""Draw the plan of each area for dev_doc.md, from scripts/ship_maps.gd -> docs/maps/<area>.svg.
Run it after any change to the maps:

    python3 tools/draw_maps.py
"""
import os

from check_maps import load

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "maps")
S, M, TOP, LEGEND = 12, 24, 44, 56  # pixels per tile, margin, title and legend heights

ROOMS = {
    "start": "Start", "hub": "Hub", "metro": "Subway", "boss": "Boss", "guard": "Guard room", "computer": "Computer room",
    "key": "Key room", "bunks": "Bunks", "merchant": "Merchant", "vault": "Vault", "hall": "Hall", "kitchen": "Kitchen",
    "pantry": "Pantry", "store": "Storeroom", "relic": "Staff room", "safe": "Safe room", "disk": "Warden's office",
    "green": "Green's cell", "wing": "Solitary wing", "infirmary": "Infirmary", "yard": "Yard", "serum": "Serum store",
    "white": "White's cell", "crates": "Crate store", "deck": "Command room", "junction": "Junction",
    "cabin": "Commander's quarters", "nest": "Drone nest", "maze": "Scrap maze", "shack": "Scrapper's shack",
    "half": "Sealed room", "reception": "Reception", "cell_1": "Cell 1", "cell_2": "Cell 2", "cell_3": "Cell 3",
    "pharmacy": "Pharmacy", "day": "Day room", "nave": "Nave", "ossuary": "Ossuary", "catacomb": "Catacomb",
    "chapel": "Chapel", "reliquary": "Reliquary", "cemetery": "Cemetery",
    "market": "Supermarket", "police": "Police station", "park": "Park", "diner": "Diner", "hospital": "Hospital",
    "pod": "Landing pad: extraction pod", "memorial": "Memorial",
}
BOSS = {"dormitory": "Meat-bag guardian", "laboratory": "The Banshee", "prison": "The Prisoner", "junkyard": "The Foreman",
        "bridge": "The Brood Queen", "asylum": "The Head Doctor", "crypt": "The Lich"}
RELIC = {"laboratory": "Vitality serum", "prison": "Red disk", "cantina": "Espresso machine", "junkyard": "Overclock chip",
         "bridge": "Deflector", "asylum": "Blue disk", "crypt": "Green disk"}
HALF = {"junkyard": "White's key half", "crypt": "Green's key half"}
MONSTERS = {"zombie": ("zombie", "zombies"), "dog": ("dog", "dogs"), "mutant": ("hound", "hounds"), "baby": ("baby", "babies"),
            "spitter": ("spitter", "spitters"), "mimic": ("mimic", "mimics"), "robot": ("robot", "robots"),
            "drone": ("drone", "drones"), "patient": ("patient", "patients"), "screamer": ("screamer", "screamers"),
            "skeleton": ("archer", "archers"), "wraith": ("wraith", "wraiths")}
# fill, outline
LOOK = {"": ("#2a2f3a", "#5b6475"), "metro": ("#12414a", "#35c4d8"), "start": ("#1d3b2c", "#5fd08a"),
        "boss": ("#4a1b1f", "#e2555c"), "vault": ("#3a2150", "#b27be8"), "cell": ("#3b3420", "#d8b84a"),
        "computer": ("#1c3560", "#5b9bff"), "cemetery": ("#26301f", "#8fa86a"), "park": ("#26301f", "#8fa86a"), "pod": ("#12402f", "#66ffb3"),
        "memorial": ("#3b3420", "#ffc24a")}
DOORS = {"normal": "#ffb02e", "boss": "#ff4d4d", "green": "#55e06a", "white": "#ffffff", "city": "#c9c9c4"}
ITEM_COLOR = {"computer": "#8fbcff", "key": "#ffb02e", "relic": "#ffd94a", "merchant": "#ff8a8a", "safe": "#7fe0b0", "half": "#ffd94a"}


def count(has):
    return ["%d %s" % (n, MONSTERS[k][n > 1]) for k, n in has.items()]


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;")


def text(x, y, s, size, color, weight="normal", anchor="middle"):
    return ('<text x="%.1f" y="%.1f" font-size="%d" fill="%s" font-weight="%s" text-anchor="%s">%s</text>'
            % (x, y, size, color, weight, anchor, esc(s)))


def rect(x, y, w, h, fill, line, rx=4, width=2):
    return ('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%d" fill="%s" stroke="%s" stroke-width="%s"/>'
            % (x, y, w, h, rx, fill, line, width))


def draw(area, m):
    every = [v["r"] for v in m["rooms"].values()] + [h["r"] for h in m["halls"]]
    x0, y0 = min(r[0] for r in every), min(r[1] for r in every)
    w = (max(r[0] + r[2] for r in every) - x0) * S + 2 * M
    h = (max(r[1] + r[3] for r in every) - y0) * S + 2 * M + TOP + LEGEND
    w = max(w, 900)

    def px(r):
        return (r[0] - x0) * S + M, (r[1] - y0) * S + M + TOP, r[2] * S, r[3] * S

    o = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d" '
         'font-family="Helvetica, Arial, sans-serif">' % (w, h, w, h), rect(0, 0, w, h, "#14161b", "none", 0),
         text(M, 34, area.capitalize() if area != "city" else "Extraction site", 24, "#f0f2f6", "bold", "start")]
    for hall in m["halls"]:
        o.append(rect(*px(hall["r"]), "#20242c", "#434a58", 2, 1.5))
    for key, v in m["rooms"].items():
        x, y, rw, rh = px(v["r"])
        look = LOOK.get(v.get("tag", "computer" if v.get("item") == "computer" else ""), LOOK[""])
        o.append(rect(x, y, rw, rh, *look))
        lines = [(ROOMS[key], "#f0f2f6", "bold")]
        if v.get("tag") == "boss":
            lines.append((BOSS[area], "#ff9ba0", "normal"))
        if v.get("tag") == "vault":
            lines += [("Rider of the apocalypse", "#d9b8ff", "normal"), ("(3 floppy disks)", "#d9b8ff", "normal")]
        item = v.get("item")
        if item:
            name = {"computer": "Computer", "key": "Key", "merchant": "Devil deal", "safe": "Safe: 100 credits",
                    "relic": RELIC.get(area), "half": HALF.get(area)}[item]
            lines.append((name, ITEM_COLOR[item], "bold"))
        if v.get("slot"):
            lines.append(("Slot machine", "#ff7ad9", "bold"))
        if v.get("stone"):
            lines.append(("Resurrection stone", "#ffd94a", "bold"))
        lines += [(s, "#c3c9d6", "normal") for s in count(v.get("has", {}))]
        if v.get("drugs"):
            lines.append(("Drug dispenser", "#7fe0b0", "bold"))
        if v.get("ammo"):
            lines.append(("Ammo dispenser", "#ffae47", "bold"))
        if v.get("heal"):
            lines.append(("%d med pack%s" % (v["heal"], "s" * (v["heal"] > 1)) + (" (once beaten)" if v.get("tag") == "cell" else ""),
                          "#7fe08a", "normal"))
        step = min(17, (rh - 8) / len(lines))
        y += (rh - step * len(lines)) / 2 + step * .75
        for i, (s, c, b) in enumerate(lines):
            o.append(text(x + rw / 2, y + i * step, s, 13, c, b))
    for d in m["doors"]:
        x, y, dw, dh = px(d["r"])
        o.append(rect(x, y, dw, dh, DOORS[d["key"]], "#14161b", 1, 1))
    for hall in m["halls"]:  # after the doors, so that nothing covers the words
        if hall.get("has"):
            x, y, rw, rh = px(hall["r"])
            words = count(hall["has"])
            if rw >= rh:
                o.append(text(x + rw / 2, y + rh / 2 + 4, ", ".join(words), 12, "#c3c9d6"))
            else:
                o.append('<g transform="rotate(-90 %.1f %.1f)">%s</g>' % (x + rw / 2, y + rh / 2, text(
                    x + rw / 2, y + rh / 2 + 4, ", ".join(words), 12, "#c3c9d6")))
    for v in m["vents"]:
        x, y, vw, vh = px(v["r"])
        o.append('<circle cx="%.1f" cy="%.1f" r="11" fill="#e8703a" stroke="#14161b" stroke-width="2"/>' % (x + vw / 2, y + vh / 2))
        # only the vents set off by a key always do the same: the others are dealt again every run
        o.append(text(x + vw / 2, y + vh / 2 + 5, str(v.get("n", 1)) if "after" in v else "?", 13, "#14161b", "bold"))
    x, y = M, h - 26
    for color, name in [(DOORS["normal"], "locked door (any key)"), (DOORS["boss"], "opens when the boss dies"),
                        (DOORS["green"], "Green's key"), (DOORS["white"], "White's key"), ("#e8703a", "vent: hounds, or nothing")] \
            if area != "city" else [(DOORS["city"], "the wall: goes down once all 8 computers are online")]:
        o.append(rect(x, y - 11, 14, 14, color, "#14161b", 7 if "vent" in name else 1, 1))
        o.append(text(x + 21, y + 1, name, 13, "#c3c9d6", anchor="start"))
        x += 40 + len(name) * 6.6
    return "\n".join(o + ["</svg>", ""])


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for area, m in load().items():
        with open(os.path.join(OUT, area + ".svg"), "w") as f:
            f.write(draw(area, m))
        print(area)
