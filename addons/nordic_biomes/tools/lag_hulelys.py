#!/usr/bin/env python3
"""Lys i hulene (punkt 538): lyssopp, lysende lav og krystaller, og sammenhengende mosegulv.

Kjør fra addons/nordic_biomes:  python3 tools/lag_hulelys.py
Skriver (idempotent): blokkene i src/blocks.json, navnene i src/lang/*.json, pynten i hulene i src/worldgen.json
og plassholdertekstur (16x16). Legger du inn ekte tekstur, ta bort save()-linja for den."""
import json, random
from pathlib import Path
from PIL import Image

SRC = Path(__file__).resolve().parent.parent / "src"
M = "nordic_biomes:"
rng = random.Random(538)

# (id, en, nb, felt)
CRYSTAL = {"category": "natural", "shape": "boxes", "color": "#8fd8ff", "hardness": 1.2, "tool": "pickaxe", "sound": "glass",
           "light": 10, "emissive": 3, "textures": {"all": M + "cave_crystal"}}
BLOCKS = [
    ("glow_mushroom", "Glowing mushroom", "Lyssopp",
     {"category": "natural", "shape": "cross", "transparent": "cutout", "hardness": 0, "color": "#7dffc8", "light": 9, "emissive": 3,
      "textures": {"all": M + "glow_mushroom"}}),
    ("glow_lichen", "Glowing lichen", "Lysende lav",
     {"category": "natural", "shape": "cross", "transparent": "cutout", "hardness": 0, "color": "#b4f06a", "light": 8, "emissive": 2,
      "textures": {"all": M + "glow_lichen"}}),
    ("cave_crystal", "Cave crystal", "Hulekrystall",
     CRYSTAL | {"boxes": [[0.38, 0, 0.38, 0.56, 0.75, 0.56], [0.58, 0, 0.5, 0.7, 0.45, 0.62], [0.24, 0, 0.52, 0.36, 0.34, 0.64],
                          [0.46, 0, 0.24, 0.58, 0.28, 0.36]]}),
    ("cave_crystal_hanging", "Hanging cave crystal", "Hengende hulekrystall",
     CRYSTAL | {"boxes": [[0.38, 0.25, 0.38, 0.56, 1, 0.56], [0.58, 0.55, 0.5, 0.7, 1, 0.62], [0.24, 0.66, 0.52, 0.36, 1, 0.64],
                          [0.46, 0.72, 0.24, 0.58, 1, 0.36]]}),
]

# pynt per hule: (blokk, gulv/tak, sjanse per blokk). Lysene står først, så de vinner over istapper og steiner.
S, L, C, H = "glow_mushroom", "glow_lichen", "cave_crystal", "cave_crystal_hanging"
LIGHTS = {
    "ice_cave": [(C, "floor", 0.012), (H, "ceiling", 0.012)],
    "mountain_hall": [(C, "floor", 0.01), (H, "ceiling", 0.008)],
    "bog_spring": [(S, "floor", 0.03), (L, "ceiling", 0.03)],
    "root_cave": [(S, "floor", 0.025), (L, "ceiling", 0.02)],
    "karst_cave": [(C, "floor", 0.01), (H, "ceiling", 0.01)],
    "giant_hall": [(S, "floor", 0.015), (C, "floor", 0.005), (L, "ceiling", 0.015), (H, "ceiling", 0.006)],
}
MOSS = M + "cave_moss"  # dekker hele gulvet; tilfeldige enkeltruter av mose og stein så rutete ut


def tile(draw):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    draw(im.load())
    return im


def put(px, x, y, c):
    if 0 <= x < 16 and 0 <= y < 16:
        px[x, y] = c + (255,)


def mushrooms(px):
    for cx, top, r in ((4, 8, 2), (10, 4, 4), (13, 11, 2)):
        for y in range(top, 16):
            put(px, cx, y, (206, 232, 214))
        for dy in range(3):
            w = r - (2 - dy) if r > 2 else r - (dy == 0)
            for dx in range(-w, w + 1):
                put(px, cx + dx, top + dy - 2, (190, 255, 226) if dy == 0 else (72, 232, 172))


def lichen(px):
    for x in (1, 3, 6, 8, 11, 13):
        for y in range(rng.randint(6, 14)):
            put(px, x + (y // 4) % 2, y, (150, 214, 78))
            if rng.random() < 0.3:
                put(px, x + 1, y, (214, 255, 130))


def crystal(px):
    for y in range(16):
        for x in range(16):
            k = rng.random()
            c = (226, 248, 255) if (x + y) % 7 == 0 else (112, 190, 250) if k < 0.4 else (148, 220, 255)
            put(px, x, y, c)


def load(p):
    return json.loads((SRC / p).read_text(encoding="utf-8"))


def dump(p, data):
    (SRC / p).write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


for name, draw, sub in (("glow_mushroom", mushrooms, "plants"), ("glow_lichen", lichen, "plants"), ("cave_crystal", crystal, "blocks")):
    p = SRC / "textures" / "nordic_biomes" / sub / (name + ".png")
    if not p.exists(): tile(draw).save(p)  # ferdige teksturer skrives ikke over

ids = {M + b[0] for b in BLOCKS}
bj = load("blocks.json")
bj["blocks"] = [b for b in bj["blocks"] if b["id"] not in ids] + [{"id": M + i, **d} for i, _, _, d in BLOCKS]
dump("blocks.json", bj)

for loc, k in (("en", 1), ("nb", 2)):
    lj = load(f"lang/{loc}.json")
    lj["strings"].update({f"block.nordic_biomes.{b[0]}": b[k] for b in BLOCKS})
    dump(f"lang/{loc}.json", lj)

wj = load("worldgen.json")
for cave in wj["caves"]:
    add = [{"block": M + b, "on": on, "chance": p} for b, on, p in LIGHTS[cave["id"].split(":")[1]]]
    cave["decor"] = add + [d for d in cave.get("decor", []) if d["block"] not in ids]
    if cave.get("floor") == MOSS:
        cave.pop("floor_chance", None)
dump("worldgen.json", wj)
print("ok")
