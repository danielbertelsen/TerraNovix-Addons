#!/usr/bin/env python3
"""Havbunnen (punkt 941): blokker, plassholderteksturer (32x32, tegnet i kode) og flekkene i "seabed" i worldgen.json.

Kjør fra addons/nordic_biomes:  python3 tools/lag_havbunn.py
Idempotent: rører bare det som står her, og tegner aldri over en tekstur som finnes."""
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

SRC = Path(__file__).resolve().parent.parent / "src"
M = "nordic_biomes:"
BOTTOM = ["base:sand", "base:gravel", "base:clay", "base:mud", "base:dirt", "base:stone", M + "gneiss"]
S = 32


def rgb(h, k=1.0):
    return tuple(max(0, min(255, int(int(h[i:i + 2], 16) * k))) for i in (1, 3, 5)) + (255,)


def blade(d, rng, x, top, width, col, wave):
    """Et bølget blad fra bunnen av ruta til `top`."""
    for y in range(S - 1, top - 1, -1):
        cx = x + math.sin((S - y) * 0.28 + x) * wave
        w = width * (0.55 + 0.45 * min(1.0, (y - top) / 8.0))
        d.line([(cx - w / 2, y), (cx + w / 2, y)], fill=rgb(col, 0.82 + 0.3 * rng.random()))
        d.point((cx, y), fill=rgb(col, 1.25))


def kelp(d, rng):
    # Et bredt, krøllet blad og en stilk: bølgene går opp i rutas høyde, så blokkene over hverandre henger sammen.
    for x, w, phase in ((11, 8, 0.0), (22, 5, 2.4)):
        for y in range(S):
            t = math.tau * y / S + phase
            cx, half = x + math.sin(t) * 1.4, w / 2 + math.sin(t * 3) * 0.9
            d.line([(cx - half, y), (cx + half, y)], fill=rgb("#8a6a24", 0.85 + 0.25 * rng.random()))
            d.line([(cx - 0.5, y), (cx + 0.5, y)], fill=rgb("#b89238"))


def wrack(d, rng):
    for x, top in ((7, 16), (13, 11), (19, 13), (25, 18), (16, 20)):
        blade(d, rng, x, top, 3, "#6b5a1e", 2.0)
        for y in range(top + 2, S - 4, 6):
            d.ellipse([x + 1, y, x + 4, y + 3], fill=rgb("#9a8a30"))


def branch(d, rng, x, y, angle, length, width, col, tip):
    if length < 3:
        d.ellipse([x - 2, y - 2, x + 1, y + 1], fill=rgb(tip))
        return
    nx, ny = x + math.sin(angle) * length, y - math.cos(angle) * length
    d.line([(x, y), (nx, ny)], fill=rgb(col, 0.9 + 0.2 * rng.random()), width=width)
    for turn in (-0.6, 0.55):
        branch(d, rng, nx, ny, angle + turn + rng.uniform(-0.2, 0.2), length * 0.68, max(1, width - 1), col, tip)


def coral(d, rng):
    for x, a in ((11, -0.3), (21, 0.35), (16, 0.0)):
        branch(d, rng, x, S - 1, a, 10, 3, "#e8dccc", "#ffb0a0")


def fingers(d, rng):
    for x, top in ((8, 17), (13, 9), (19, 12), (24, 18)):
        d.line([(16, S - 1), (x, top)], fill=rgb("#d8956a"), width=5)
        d.ellipse([x - 3, top - 3, x + 3, top + 3], fill=rgb("#f0b890"))
        for _ in range(8):
            d.point((x + rng.randint(-3, 3), top + rng.randint(-3, 8)), fill=rgb("#fff0e0"))


def anemone(d, rng):
    d.rectangle([12, 22, 19, S - 1], fill=rgb("#a83a4a"))
    for i in range(11):
        x = 5 + i * 2.2
        d.line([(15.5, 22), (x, 10 + abs(x - 16) * 0.5 + rng.randint(0, 3))], fill=rgb("#e86a6a", 0.9 + 0.3 * rng.random()), width=2)


def sponge(d, rng):
    for x, top, w in ((7, 18, 7), (15, 12, 8), (23, 20, 6)):
        d.rounded_rectangle([x, top, x + w, S - 1], radius=3, fill=rgb("#d8b040"))
        d.ellipse([x + 1, top, x + w - 1, top + 3], fill=rgb("#6a4a10"))
        for _ in range(12):
            d.point((x + rng.randint(1, w - 1), rng.randint(top + 4, S - 2)), fill=rgb("#8a6a18"))


def urchin(d, rng):
    cx, cy = 16, 25
    for i in range(26):
        a = i * math.tau / 26
        r = rng.uniform(8, 11)
        d.line([(cx, cy), (cx + math.cos(a) * r, min(S - 1, cy + math.sin(a) * r))], fill=rgb("#4a2a58"))
    d.ellipse([cx - 5, cy - 4, cx + 5, cy + 5], fill=rgb("#33203f"))
    for _ in range(9):
        d.point((cx + rng.randint(-3, 3), cy + rng.randint(-3, 2)), fill=rgb("#8a5aa0"))


def starfish(d, rng):
    def star(cx, cy, r, turn, col):
        pts = [(cx + math.cos(turn + i * math.pi / 5) * (r if i % 2 == 0 else r * 0.4),
                cy + math.sin(turn + i * math.pi / 5) * (r if i % 2 == 0 else r * 0.4)) for i in range(10)]
        d.polygon(pts, fill=rgb(col))
        for i in range(0, 10, 2):
            d.line([(cx, cy), ((cx + pts[i][0]) / 2, (cy + pts[i][1]) / 2)], fill=rgb(col, 1.3))
    star(13, 14, 11, -1.4, "#e0642a")
    star(25, 25, 6, 0.3, "#c83a3a")


def mussels(d, rng):
    for _ in range(16):
        x, y = rng.randint(2, 24), rng.randint(2, 24)
        col = rng.choice(("#2c3554", "#3a4468", "#252c46", "#d8c8b0"))
        d.ellipse([x, y, x + 7, y + 4], fill=rgb(col))
        d.line([(x + 1, y + 1), (x + 5, y + 1)], fill=rgb(col, 1.4))


# id, en, nb, tegning, flat (en tynn plate på bunnen), farge på kartet
BLOCKS = [
    ("sugar_kelp", "Sugar kelp", "Sukkertare", kelp, False, "#8a6a24"),
    ("bladderwrack", "Bladder wrack", "Blæretang", wrack, False, "#6b5a1e"),
    ("cold_coral", "Cold-water coral", "Øyekorall", coral, False, "#e8dccc"),
    ("dead_mans_fingers", "Dead man's fingers", "Dødningehånd", fingers, False, "#d8956a"),
    ("sea_anemone", "Sea anemone", "Sjøanemone", anemone, False, "#c85a64"),
    ("sea_sponge", "Sea sponge", "Svamp", sponge, False, "#d8b040"),
    ("sea_urchin", "Sea urchin", "Kråkebolle", urchin, False, "#4a2a58"),
    ("starfish", "Starfish", "Sjøstjerne", starfish, True, "#e0642a"),
    ("mussels", "Mussels", "Blåskjell", mussels, True, "#2c3554"),
]


def block(bid, flat, color):
    d = {"id": M + bid, "hardness": 0, "color": color, "firm": True, "needs_below": BOTTOM + [M + bid],
         "textures": {"all": M + bid}, "drops": M + bid, "category": "natural", "transparent": "cutout"}
    if flat:
        d.update({"shape": "boxes", "boxes": [[0, 0, 0, 1, 0.0625, 1]], "waterlogged": True})
    else:
        d["shape"] = "cross"
    return d


def plant(bid, per256, tall=1):
    return {"block": M + bid, "per256": per256, **({"tall": tall} if tall > 1 else {})}


def patch(pid, depth, spacing, chance, radius, option=False, plants=(), **more):
    d = {"id": M + pid, "depth": depth, "spacing": spacing, "chance": chance, "radius": radius, **more}
    if plants:
        d["plants"] = list(plants)
    if option:
        d["option"] = "nordic_biomes_water_plants"
    return d


# Rekkefølgen teller for vekstene: den første flekken som planter i en celle, vinner.
SEABED = [
    patch("sea_gravel", [4, 120], 40, 35, [4, 10], floor="base:gravel"),
    patch("sea_pit", [7, 120], 80, 40, [5, 11], floor="base:clay", height=[-4, -2], mound="base:clay"),
    patch("reef", [5, 60], 64, 45, [3, 6], stretch=3, mound="base:stone", height=[2, 4], plants=[
        plant("bladderwrack", 40), plant("sea_anemone", 22), plant("sea_sponge", 14), plant("sea_urchin", 12), plant("starfish", 10)]),
    patch("boulders", [3, 120], 24, 30, [2, 3], mound=M + "gneiss", height=[1, 3], plants=[plant("bladderwrack", 30), plant("sea_urchin", 8)]),
    patch("coral_garden", [14, 120], 80, 50, [4, 9], stretch=1.5, mound="base:stone", height=[1, 3], plants=[
        plant("cold_coral", 80, 2), plant("dead_mans_fingers", 28), plant("sea_anemone", 14), plant("sea_sponge", 10)]),
    patch("kelp_forest", [5, 24], 48, 45, [7, 15], True, plants=[plant("sugar_kelp", 72, 5), plant("sea_urchin", 6)]),
    patch("shell_bank", [2, 16], 56, 35, [3, 7], floor="base:gravel", plants=[plant("mussels", 70), plant("starfish", 14), plant("sea_urchin", 6)]),
    patch("seagrass_meadow", [2, 7], 40, 40, [5, 11], True, floor="base:sand", plants=[plant("seagrass", 130), plant("starfish", 6)]),
    patch("deep_floor", [10, 255], 32, 45, [4, 9], plants=[plant("starfish", 6), plant("sea_sponge", 5), plant("dead_mans_fingers", 5)]),
]


def load(p):
    return json.loads((SRC / p).read_text(encoding="utf-8"))


def dump(p, data):
    (SRC / p).write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def main():
    ids = {M + b[0] for b in BLOCKS}
    bj = load("blocks.json")
    bj["blocks"] = [b for b in bj["blocks"] if b["id"] not in ids] + [block(b[0], b[4], b[5]) for b in BLOCKS]
    dump("blocks.json", bj)
    for bid, en, nb, draw, _flat, _color in BLOCKS:
        path = SRC / "textures" / "nordic_biomes" / "plants" / (bid + ".png")
        if not path.exists():
            im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
            draw(ImageDraw.Draw(im), random.Random(941))
            im.save(path)
    for loc, col in (("en", 1), ("nb", 2)):
        lj = load(f"lang/{loc}.json")
        lj["strings"].update({f"block.nordic_biomes.{b[0]}": b[col] for b in BLOCKS})
        dump(f"lang/{loc}.json", lj)
    # worldgen.json har egen linjeform andre steder: bare "seabed"-blokka (sist i fila) skrives om, en flekk per linje.
    text = (SRC / "worldgen.json").read_text(encoding="utf-8").rstrip()
    head = text.split(',\n  "seabed": [')[0] if '"seabed": [' in text else text[:-1].rstrip()
    rows = ",\n".join("    " + json.dumps(p, ensure_ascii=False) for p in SEABED)
    (SRC / "worldgen.json").write_text(head + ',\n  "seabed": [\n' + rows + "\n  ]\n}\n", encoding="utf-8")
    print("ok:", len(BLOCKS), "blokker,", len(SEABED), "slags flekker")


if __name__ == "__main__":
    main()
