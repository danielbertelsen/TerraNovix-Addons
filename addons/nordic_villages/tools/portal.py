#!/usr/bin/env python3
"""Writes the tunnel portal (turf roof) into src/worldgen.json: straight and 45 degree structures and the tunnel type.
x across the road, y up (0 = road surface), z out of the rock (0 = where the rock starts). Run after editing the design."""
import json
import math
import random
from pathlib import Path

G = "base:"
ST, PL, OAK, GRASS, TORCH = G + "stone", G + "spruce_planks", G + "oak_planks", G + "grass", G + "torch"
AIR = "."
HALF, HEIGHT = 3, 5  # road clearance: |x| <= 3 (road 5 + shoulders), y 1..5. The game cuts it open, so nothing is built there.


def design():
    c = {}
    r = random.Random(7)

    def rock():
        return r.choice([ST] * 8 + [G + "slate"] + [G + "moss"])

    def box(x0, x1, y0, y1, z0, z1, b):
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    c[(x, y, z)] = b() if callable(b) else b

    for s in (-1, 1):
        for x, h, z1 in ((4, 7, 3), (5, 8, 3), (6, 5, 3), (7, 3, 3), (8, 1, 2)):
            box(s * x, s * x, 1, h, -1, z1, rock)
        for x, y in ((4, 1), (5, 1), (5, 2), (6, 1)):  # battered foot
            c[(s * x, y, 4)] = rock()
        c[(s * 4, 4, 4)] = TORCH
        c[(s * 4, 3, 4)] = ST + "_slab_top"
        for z in range(-1, 4):  # stepped arch above the clearance
            c[(s * 3, 6, z)] = G + "stone_stair_top_" + ("e" if s > 0 else "w")
            c[(s * 2, 7, z)] = c[(s * 3, 6, z)]
            c[(s * 3, 7, z)] = rock()
    box(-3, 3, 8, 8, -1, 3, rock)
    box(-6, 6, 9, 9, -1, 4, PL)  # timber eave
    box(-7, 7, 9, 9, 5, 5, PL + "_slab_top")
    for x in (-6, -3, 0, 3, 6):  # joist ends
        c[(x, 8, 4)] = PL + "_stair_top_n"
    for i, half in enumerate((6, 5, 4, 3, 2, 1)):  # turf roof
        y = 10 + i
        box(-half, half, y, y, -1, 3, GRASS)
        for z in range(-1, 5):
            for x in ([-half - 1, -half, half, half + 1] if half > 1 else [-2, -1, 0, 1, 2]):
                c[(x, y, z)] = GRASS if z < 4 else c.get((x, y, z), GRASS)
        for x in (-half - 1, -half, half, half + 1):  # barge boards, two wide so they join
            c[(x, y, 5)] = OAK
    box(-1, 1, 15, 15, 5, 5, OAK)
    box(0, 0, 16, 16, -1, 4, GRASS)
    for s in (-1, 1):  # crossed ends
        c[(s, 16, 5)] = OAK
        c[(s * 2, 17, 5)] = OAK + "_stair" + ("_w" if s > 0 else "_e")
        c[(s * 8, 9, 5)] = OAK + "_stair" + ("_e" if s > 0 else "_w")
    c[(0, 13, 4)] = TORCH
    box(-3, 3, 10, 12, 4, 4, PL)
    box(-2, 2, 13, 13, 4, 4, PL)
    c[(0, 14, 4)] = PL
    c[(0, 12, 5)] = TORCH
    assert not [p for p in c if abs(p[0]) <= HALF and 1 <= p[1] <= HEIGHT], "something is built in the road"
    return c


def straight(c):
    out = dict(c)
    for x in range(-HALF, HALF + 1):
        for y in range(1, HEIGHT + 1):
            for z in range(-1, 5):
                out[(x, y, z)] = AIR
    return out


def diagonal(c):
    """The same portal facing south east (+x, +z), sampled on the grid. Stairs cannot turn 45 degrees: full blocks."""
    out = {}
    q = math.sqrt(0.5)
    ys = max(p[1] for p in c)
    for x in range(-14, 15):
        for z in range(-14, 15):
            u, w = (x - z) * q, (x + z) * q  # across the road, out of the rock
            for y in range(1, ys + 1):
                if abs(u) <= HALF + 0.5 and y <= HEIGHT:
                    if -1.5 <= w <= 4.5:
                        out[(x, y, z)] = AIR
                    continue
                b = c.get((round(u), y, round(w)))
                if b:
                    out[(x, y, z)] = b.split("_stair")[0] if "_stair" in b else b
    for (x, y, z), b in c.items():  # single blocks (the crossed ends) can fall between the samples: put each one in
        if abs(x) <= HALF and y <= HEIGHT:
            continue
        at = (round((x + z) * q), y, round((z - x) * q))
        out.setdefault(at, b.split("_stair")[0] if "_stair" in b else b)
    return out


def structure(sid, c):
    xs, zs = [p[0] for p in c], [p[2] for p in c]
    x0, x1, z0, z1, y1 = min(xs), max(xs), min(zs), max(zs), max(p[1] for p in c)
    keys = {}
    for b in sorted(set(c.values()) - {AIR}):
        keys[b] = "SLMPOGTABCDEFHIJK"[len(keys)]
    keys[AIR] = AIR
    return {
        "id": sid,
        "anchor": [-x0, 0, -z0],
        "turn_blocks": True,
        "foundation": {"block": ST, "depth": 6},
        "palette": {k: b for b, k in keys.items() if b != AIR},
        "layers": [["".join(keys[c[(x, y, z)]] if (x, y, z) in c else " " for x in range(x0, x1 + 1))
                    for z in range(z0, z1 + 1)] for y in range(0, y1 + 1)],
    }


def main():
    path = Path(__file__).resolve().parent.parent / "src" / "worldgen.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    c = design()
    new = [structure("nordic_villages:tunnel_portal", straight(c)),
           structure("nordic_villages:tunnel_portal_diagonal", diagonal(c))]
    data["structures"] = [s for s in data["structures"] if s["id"] not in {n["id"] for n in new}] + new
    data["tunnels"] = [{
        "id": "nordic_villages:turf_tunnel", "roads": ["nordic_villages:country_road"], "height": HEIGHT,
        "wall": ST, "portal": ST, "lamp": TORCH, "lamp_every": 12,
        "portal_structure": new[0]["id"], "portal_structure_diagonal": new[1]["id"],
    }]
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    for s in new:
        print(s["id"], len(s["layers"][0][0]), "x", len(s["layers"]), "x", len(s["layers"][0]))


if __name__ == "__main__":
    main()
