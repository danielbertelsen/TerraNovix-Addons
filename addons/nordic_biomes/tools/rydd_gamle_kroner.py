#!/usr/bin/env python3
"""Engangsskript (punkt 411, Biomes 0.7.3): ryddigere kroner og egne løvblokker for de eldre trærne i worldgen.json
(furu, gran, bjørk, eik, myrfuru, fjellbjørk). De nye treslagene lages av lag_data.py, som gjør det samme selv.
Kjør IKKE to ganger (rydding og fylling av en krone som alt er ryddet endrer den litt til). Kjør lag_data.py først.
  python3 tools/rydd_gamle_kroner.py
"""
import json
import pathlib

SRC = pathlib.Path(__file__).resolve().parent.parent / "src"
OLD = {"pine_0", "pine_1", "pine_2", "spruce", "spruce_1", "spruce_2", "birch", "birch_1", "birch_2", "oak", "oak_1", "oak_2", "bog_pine", "mountain_birch"}
SWAP = {"base:oak_leaves": "nordic_biomes:oak_leaves", "base:spruce_needles": "nordic_biomes:spruce_needles"}
NB6 = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]


def tidy(s, leaf_char):
    cells = {}
    for y, layer in enumerate(s["layers"]):
        for z, row in enumerate(layer):
            for x, ch in enumerate(row):
                if ch != " ":
                    cells[(x, y, z)] = ch
    n = lambda c, d: (c[0] + d[0], c[1] + d[1], c[2] + d[2])
    removed = [c for c, ch in cells.items() if ch == leaf_char and sum(1 for d in NB6 if n(c, d) in cells) <= 2]
    for c in removed:
        del cells[c]
    cand = {n(c, d) for c in cells for d in NB6} - set(cells)
    add = [c for c in cand if sum(1 for d in NB6 if cells.get(n(c, d)) == leaf_char) >= 3]
    h, d_, w = len(s["layers"]), len(s["layers"][0]), len(s["layers"][0][0])
    added = 0
    for (x, y, z) in add:
        if 0 <= y < h and 0 <= z < d_ and 0 <= x < w:
            cells[(x, y, z)] = leaf_char
            added += 1
    for y in range(h):
        for z in range(d_):
            s["layers"][y][z] = "".join(cells.get((x, y, z), " ") for x in range(w))
    return len(removed), added


p = SRC / "worldgen.json"
wj = json.loads(p.read_text(encoding="utf-8"))
for st in wj["structures"]:
    key = st["id"].split(":")[1]
    if key not in OLD:
        continue
    pal = st["palette"]
    leaf_char = next(k for k, v in pal.items() if "leaves" in v or "needles" in v)
    r, a = tidy(st, leaf_char)
    for k, v in list(pal.items()):
        pal[k] = SWAP.get(v, v)
    print(f"{key}: -{r} +{a}")
p.write_text(json.dumps(wj, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
