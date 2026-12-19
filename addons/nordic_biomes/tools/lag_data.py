#!/usr/bin/env python3
"""Genererer flora, bergarter og treslag for Nordic Biomes 0.7.0 (punkt 397).

Kjør fra addons/nordic_biomes:  python3 tools/lag_data.py
Skriver (idempotent, rører bare det som er generert): src/blocks.json, items.json, recipes.json, tags.json,
src/worldgen.json (strukturer, planter, trær, malmårer), src/lang/*.json, src/trees_gen.lua, plassholdertekstur
(16x16, tegnet i kode) og tools/teksturbehov.json. Rediger her, ikke i de genererte delene."""
import json, math, random
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
M = "nordic_biomes:"
EN, NB = {}, {}
GEN_BLOCKS, GEN_ITEMS, GEN_RECIPES = [], [], []
NEED = []  # teksturbehov


def tr(key, en, nb):
    EN[key], NB[key] = en, nb


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def mix(a, b, t):
    return tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3))


# ------------------------------------------------------------------------------------------------ treslag
# id, en, nb, bark, leaf tint, kind (leaves/needles), season, plank texture, plank tint, seed id, seed en, seed nb
TREES = [
    ("alder", "Alder", "Or", "#5a4a3e", "#4f7a45", "leaves", "deciduous", "base:planks_warm", "#d9a878", "alder_cone", "Alder cone", "Orekongle"),
    ("aspen", "Aspen", "Osp", "#a8a090", "#8fc060", "leaves", "deciduous", "base:planks_pale", "#e8d9a8", "aspen_seed", "Aspen seed", "Ospefrø"),
    ("rowan", "Rowan", "Rogn", "#7a6a5a", "#6f9a4f", "leaves", "deciduous", "base:planks_warm", "#e8b890", "rowan_seed", "Rowan seed", "Rognefrø"),
    ("willow", "Willow", "Pil", "#6b5a42", "#9cbc5c", "leaves", "deciduous", "base:planks_pale", "#e0c890", "willow_seed", "Willow seed", "Pilefrø"),
    ("juniper", "Juniper", "Einer", "#8a6a50", "#4c6a4a", "needles", "evergreen", "base:planks_warm", "#c8946a", "juniper_berry", "Juniper berry", "Einerbær"),
    ("larch", "Larch", "Lerk", "#8a5a3a", "#8cae5a", "needles", "deciduous", "base:planks_warm", "#d49a68", "larch_cone", "Larch cone", "Lerkekongle"),
]
OLD_PLANKS = [("pine", "#c6a174", "Pine", "Furu"), ("birch", "#c6a174", "Birch", "Bjørk")]  # eksisterende (får trapp/halvblokk)


def build_tree(sp, variant):
    """Gir {(dx, dy, dz): 'T'|'L'} for ett tre. Samme frø gir samme tre."""
    rng = random.Random(hash_str(sp) * 31 + variant * 7 + 3)
    cells = {}

    def trunk(h, x=0, z=0):
        for y in range(h):
            cells[(x, y, z)] = "T"

    def blob(cx, cy, cz, rx, ry, rz, keep=0.88, hole_core=True):
        for dx in range(-int(rx) - 1, int(rx) + 2):
            for dy in range(-int(ry) - 1, int(ry) + 2):
                for dz in range(-int(rz) - 1, int(rz) + 2):
                    d = (dx / (rx + 0.35)) ** 2 + (dy / (ry + 0.35)) ** 2 + (dz / (rz + 0.35)) ** 2
                    if d <= 1.0 and rng.random() < keep:
                        k = (cx + dx, cy + dy, cz + dz)
                        if cells.get(k) != "T":
                            cells[k] = "L"

    if sp == "alder":
        h = rng.randint(6, 8)
        trunk(h)
        blob(0, h - 1, 0, 2.7, 2.6, 2.7, 0.92)
        blob(1, h - 3, 1, 2.0, 1.6, 2.0, 0.85)
    elif sp == "aspen":
        h = rng.randint(10, 13)
        trunk(h)
        blob(0, h - 3, 0, 2.2, 4.0, 2.2, 0.9)
        blob(0, h + 0, 0, 1.2, 1.4, 1.2, 1.0)
    elif sp == "rowan":
        h = rng.randint(5, 7)
        trunk(h)
        blob(0, h, 0, 2.6, 2.3, 2.6, 0.9)
        blob(-1, h - 2, 1, 1.8, 1.5, 1.8, 0.8)
    elif sp == "willow":
        h = rng.randint(6, 8)
        trunk(h)
        blob(0, h, 0, 4.2, 1.7, 4.2, 0.9)
        for dx in range(-5, 6):  # hengende løv rundt kanten
            for dz in range(-5, 6):
                r = math.hypot(dx, dz)
                if 3.3 <= r <= 4.8 and rng.random() < 0.55:
                    for dy in range(1, rng.randint(2, 5)):
                        if (dx, h - dy, dz) not in cells:
                            cells[(dx, h - dy, dz)] = "L"
    elif sp == "juniper":
        h = rng.randint(2, 3)
        trunk(h)
        top = rng.randint(5, 7)
        for y in range(1, top + 1):
            r = 1.6 if y < top - 1 else 0.8
            if y == top:
                r = 0.3
            blob(0, y, 0, r, 0.5, r, 0.9)
        trunk(h)
    elif sp == "larch":
        h = rng.randint(13, 16)
        trunk(h)
        for y in range(4, h + 2):
            t = (y - 4) / float(h - 2)
            r = 3.2 * (1 - t) + 0.4
            if (y % 2) == 0:
                r *= 0.85
            blob(0, y, 0, r, 0.5, r, 0.72 if y % 2 else 0.85)
    return cells


NB6 = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]


def tidy_cells(cells, prune_n=2, fill_n=3):
    """Ryddigere krone (punkt 411): fjerner løv som henger fast med høyst `prune_n` naboer og fyller luft som har minst
    `fill_n` løvnaboer. Glatte kroner gir 12-30 % færre trekanter nær spilleren (flatene slås sammen)."""
    cells = dict(cells)
    for c in [c for c, ch in cells.items() if ch == "L"]:
        if sum(1 for d in NB6 if (c[0] + d[0], c[1] + d[1], c[2] + d[2]) in cells) <= prune_n:
            del cells[c]
    cand = {(c[0] + d[0], c[1] + d[1], c[2] + d[2]) for c in cells for d in NB6} - set(cells)
    add = [c for c in cand if sum(1 for d in NB6 if cells.get((c[0] + d[0], c[1] + d[1], c[2] + d[2])) == "L") >= fill_n]
    for c in add:
        cells[c] = "L"
    return cells


def hash_str(s):
    h = 0
    for ch in s:
        h = (h * 131 + ord(ch)) & 0xFFFFFF
    return h


def structure(sp, variant, log, leaves):
    cells = tidy_cells(build_tree(sp, variant))
    W = 13
    A = 6
    maxy = max(k[1] for k in cells)
    layers = []
    for y in range(maxy + 1):
        rows = []
        for z in range(W):
            row = ""
            for x in range(W):
                row += cells.get((x - A, y, z - A), " ") if abs(x - A) <= 6 and abs(z - A) <= 6 else " "
            rows.append(row)
        layers.append(rows)
    return {"id": f"{M}{sp}_{variant}", "palette": {"T": log, "L": leaves}, "anchor": [A, 0, A], "rotate": True, "mode": "soft", "layers": layers}, cells


def sapling_rows(cells):
    """Rader {y, z, 'streng'} som i trees.lua: tegn nr i (1-basert) er dx = i - 7."""
    rows = []
    byyz = {}
    for (dx, dy, dz), ch in cells.items():
        byyz.setdefault((dy, dz), {})[dx] = ch
    for (dy, dz) in sorted(byyz):
        d = byyz[(dy, dz)]
        mn, mxx = min(d), max(d)
        s = " " * (mn + 6) + "".join(d.get(x, " ") for x in range(mn, mxx + 1))
        rows.append((dy, dz, s))
    return rows


# ------------------------------------------------------------------------------------------------ blokker
def blk(d, en, nb, cat="natural"):
    d.setdefault("category", cat)
    GEN_BLOCKS.append(d)
    name = d["id"].split(":")[1]
    tr(f"block.nordic_biomes.{name}", en, nb)


def itm(d, en, nb):
    GEN_ITEMS.append(d)
    tr(f"item.nordic_biomes.{d['id'].split(':')[1]}", en, nb)


def rcp(d):
    GEN_RECIPES.append(d)


def need(tex, kind, sub, what):
    NEED.append({"id": tex, "file": f"textures/nordic_biomes/{sub}/{tex.split(':')[1]}.png", "format": "16×16, " + kind, "what": what})


TAGS = {"base:logs": [], "base:leaves": [], "base:planks": [], "nordic_building_blocks:base_wall_rocks": []}
saplings_models = {}
structures = []

# Løv med skarpe vannrette kanter (punkt 411): de avrundede toppene og undersidene gir mange trekanter nær spilleren (−14 til −24 % i skog);
# de loddrette kantene er avrundet som før, så omrisset sett fra siden er det samme.
LEAF_EDGES = {"sharp": ["horizontal"]}
# Eik og gran bruker basens løv; her egne kopier (samme utseende, tre og drops) med LEAF_EDGES.
blk({"id": M + "oak_leaves", "season": "deciduous", "sound": "leaves", "tree": "leaves", "flammable": 60, "burn": 20, "hardness": 0.2,
     "drops": [{"item": "base:stick", "chance": 0.12}, {"item": "base:apple", "chance": 0.03}], "color": "#6ccb5f", "shape": "rounded",
     "edges": LEAF_EDGES, "textures": {"all": "base:leaves"}, "tint": "#6ccb5f", "transparent": "cutout"}, "Oak leaves", "Eikeløv")
blk({"id": M + "spruce_needles", "season": "evergreen", "sound": "leaves", "tree": "leaves", "flammable": 60, "burn": 20, "hardness": 0.2,
     "drops": [{"item": "base:stick", "chance": 0.12}, {"item": "base:apple", "chance": 0.03}], "color": "#4fa3a5", "shape": "rounded",
     "edges": LEAF_EDGES, "textures": {"all": "base:needles"}, "tint": "#4fa3a5", "transparent": "cutout"}, "Spruce needles", "Granbar")
TAGS["base:leaves"] += [M + "oak_leaves", M + "spruce_needles"]

for (sp, en, nb, bark, leaf, kind, season, ptex, ptint, seed, seed_en, seed_nb) in TREES:
    log, leaves, planks, sap = f"{M}{sp}_log", f"{M}{sp}_leaves", f"{M}{sp}_planks", f"{M}{sp}_sapling"
    blk({"id": log, "shape": "rounded", "color": bark, "hardness": 1, "tool": "axe", "tree": "log", "flammable": 12, "burn": 8,
         "textures": {"side": f"{M}{sp}_bark", "top": f"{M}{sp}_log_end", "bottom": f"{M}{sp}_log_end"}}, f"{en} log", f"{nb}stokk")
    lv = {"id": leaves, "shape": "rounded", "color": leaf, "hardness": 0.2, "tree": "leaves", "transparent": "cutout", "flammable": 60, "burn": 45,
          "textures": {"all": "base:needles" if kind == "needles" else "base:leaves"}, "tint": leaf, "season": season,
          "edges": LEAF_EDGES, "drops": [{"item": M + seed, "chance": 0.05}, {"item": "base:stick", "chance": 0.1}]}
    if sp == "rowan":
        lv["drops"].append({"item": M + "rowan_berry", "chance": 0.1})
    blk(lv, f"{en} leaves" if kind == "leaves" else f"{en} needles", f"{nb}løv" if kind == "leaves" else f"{nb}bar")
    blk({"id": planks, "shape": "rounded", "color": ptint, "hardness": 1, "tool": "axe", "category": "building", "flammable": 20, "burn": 12,
         "shapes": ["slab", "stair"], "textures": {"all": ptex}, "tint": ptint}, f"{en} planks", f"{nb}planker", "building")
    blk({"id": sap, "shape": "cross", "transparent": "cutout", "hardness": 0.1, "drops": M + seed, "color": leaf,
         "textures": {"all": f"{M}{sp}_sapling"}}, f"{en} sapling", f"{nb}spire")
    itm({"id": M + seed, "block": sap, "color": leaf, "stack": 64, "texture": M + seed}, seed_en, seed_nb)
    rcp({"id": planks, "type": "process", "ingredients": [log], "result": {"item": planks, "count": 4}})
    TAGS["base:logs"].append(log)
    TAGS["base:leaves"].append(leaves)
    TAGS["base:planks"].append(planks)
    TREES_DONE = True
    need(f"{M}{sp}_bark", "blokk", "blocks", f"{en}-bark, sidene på stokken (loddrette riller i {bark}).")
    need(f"{M}{sp}_log_end", "blokk", "blocks", f"{en}-stokk sett fra enden: årringer, kant av bark i {bark}.")
    need(f"{M}{sp}_sapling", "plante", "plants", f"Spire av {en.lower()}: liten kvist med noen blad, gjennomsiktig bakgrunn.")
    need(M + seed, "gjenstand", "items", f"{seed_en}: liten frøkapsel/kongle/bær, gjennomsiktig bakgrunn.")
    # trær: to former per art
    for v in (0, 1):
        s, cells = structure(sp, v, log, leaves)
        structures.append(s)
        if v == 0:
            saplings_models[sp] = {"log": log, "leaves": leaves, "rows": sapling_rows(cells)}

# eksisterende furu og bjørk: trapp og halvblokk
OLD_PLANK_SHAPES = ["pine_planks", "birch_planks"]

# rognebær, mat
itm({"id": M + "rowan_berry", "color": "#c8382c", "stack": 64, "food": 1, "texture": M + "rowan_berry"}, "Rowan berries", "Rognebær")
need(M + "rowan_berry", "gjenstand", "items", "Rognebær: en liten klase røde bær, gjennomsiktig bakgrunn.")

# ------------------------------------------------------------------------------------------------ blomster
FLOWERS = [
    # id, en, nb, farge (hode), stilk, form
    ("dandelion", "Dandelion", "Løvetann", "#f2d21c", "#6aa04a", "flower"),
    ("cornflower", "Cornflower", "Kornblomst", "#3a5fd0", "#6aa04a", "flower"),
    ("buttercup", "Buttercup", "Soleie", "#f4e04a", "#6aa04a", "flower"),
    ("rosebay_willowherb", "Rosebay willowherb", "Geitrams", "#c0449c", "#6aa04a", "spike"),
    ("thistle", "Thistle", "Tistel", "#a04cb0", "#58885a", "thistle"),
    ("wood_anemone", "Wood anemone", "Hvitveis", "#f6f6f2", "#5f9a4f", "flower"),
    ("lily_of_the_valley", "Lily of the valley", "Liljekonvall", "#f4f6f0", "#5f9a4f", "bells"),
    ("marsh_marigold", "Marsh marigold", "Soleihov", "#f4cc14", "#4f8a4a", "flower"),
    ("cotton_grass", "Cotton grass", "Myrull", "#f6f4ee", "#7a9a5a", "puff"),
    ("yarrow", "Yarrow", "Ryllik", "#f0ece0", "#68984e", "umbel"),
]
for fid, en, nb, col, stem, form in FLOWERS:
    d = {"id": M + fid, "shape": "cross", "transparent": "cutout", "hardness": 0, "color": col, "textures": {"all": M + fid}, "drops": M + fid}
    if fid == "cotton_grass":
        d["season"] = "grass"
    blk(d, en, nb)
    need(M + fid, "plante", "plants", f"{en}: {form}-formet vill blomst i {col}, grønn stilk, gjennomsiktig bakgrunn.")

# ------------------------------------------------------------------------------------------------ sopp
MUSH = [
    ("chanterelle", "Chanterelle", "Kantarell", "#e8b43a", "#f2dca0", 2, "trumpet"),
    ("porcini", "Porcini", "Steinsopp", "#8a5a34", "#e8dcc0", 3, "cap"),
    ("orange_bolete", "Orange birch bolete", "Rødskrubb", "#c8602c", "#e0d8cc", 2, "cap"),
    ("fly_agaric", "Fly agaric", "Fluesopp", "#c8281c", "#f2eee6", 0, "spotted"),
]
for mid, en, nb, cap, stem, food, form in MUSH:
    drop = M + mid + "_cap"
    blk({"id": M + mid, "shape": "cross", "transparent": "cutout", "hardness": 0, "color": cap, "textures": {"all": M + mid},
         "drops": [{"item": drop, "min": 1, "max": 2}]}, en, nb)
    it = {"id": drop, "block": M + mid, "color": cap, "stack": 64, "texture": drop}
    if food:
        it["food"] = food
    itm(it, f"{en} (picked)" if not food else en, f"{nb} (plukket)" if not food else nb)
    need(M + mid, "plante", "plants", f"{en}: {form}-sopp, hatt i {cap}, stilk i {stem}, gjennomsiktig bakgrunn.")
    need(drop, "gjenstand", "items", f"{en}: plukket sopp som ikon, gjennomsiktig bakgrunn.")

# ------------------------------------------------------------------------------------------------ vannplanter og eføy
blk({"id": M + "water_lily", "shape": "cross", "transparent": "cutout", "hardness": 0, "color": "#f0b4d0", "firm": True,
     "needs_below": ["base:water"], "textures": {"all": M + "water_lily"}, "drops": M + "water_lily"}, "Water lily", "Nøkkerose")
need(M + "water_lily", "plante", "plants", "Nøkkerose: flatt, rundt grønt blad med en rosa/hvit blomst. Bør helst være flatt på vannet (nå en kryssblokk).")
blk({"id": M + "seagrass", "shape": "cross", "transparent": "cutout", "hardness": 0, "color": "#4c8a4a", "firm": True,
     "needs_below": ["base:sand", "base:gravel", "base:clay", "base:mud", "base:dirt", "base:kelp"],
     "textures": {"all": M + "seagrass"}, "drops": M + "seagrass"}, "Seagrass", "Sjøgress")
need(M + "seagrass", "plante", "plants", "Sjøgress: smale lange grønne blad som bølger, gjennomsiktig bakgrunn.")
blk({"id": M + "ivy", "ladder": {"thickness": 0.06}, "transparent": "cutout", "hardness": 0.1, "color": "#4f7a3a", "flammable": 40, "burn": 20,
     "textures": {"all": M + "ivy"}, "season": "evergreen", "sound": "grass"}, "Ivy", "Eføy", "decor")
need(M + "ivy", "blokk", "blocks", "Eføy på vegg: tett mønster av mørkegrønne hjerteformede blad med årer, gjennomsiktig mellom bladene.")
rcp({"id": M + "ivy", "type": "shapeless", "ingredients": ["base:fern", "base:fern"], "result": {"item": M + "ivy", "count": 2}})

# ------------------------------------------------------------------------------------------------ bergarter og jord
ROCKS = [
    # id, en, nb, farge, hardhet, mønster
    ("gneiss", "Gneiss", "Gneis", "#8e8f92", 1.8, "banded"),
    ("gabbro", "Gabbro", "Gabbro", "#3f4348", 2.0, "speckled"),
    ("tuff", "Tuff", "Tuff", "#80796a", 1.2, "porous"),
    ("limestone", "Limestone", "Kalkstein", "#cfc9b4", 1.4, "layered"),
]
for rid, en, nb, col, hard, pat in ROCKS:
    blk({"id": M + rid, "shape": "rounded", "color": col, "hardness": hard, "tool": "pickaxe", "sound": "stone", "shapes": ["slab", "stair"],
         "textures": {"all": M + rid}}, en, nb)
    rcp({"id": f"{M}{rid}_slab", "type": "process", "ingredients": [{"item": M + rid, "count": 3}], "result": {"item": f"{M}{rid}_slab", "count": 6}})
    rcp({"id": f"{M}{rid}_stair", "type": "process", "ingredients": [{"item": M + rid, "count": 6}], "result": {"item": f"{M}{rid}_stair", "count": 4}})
    TAGS["nordic_building_blocks:base_wall_rocks"].append(M + rid)
    need(M + rid, "blokk", "blocks", f"{en}: {pat} berg i {col} (lyst nok til å vise mønsteret).")
blk({"id": M + "coarse_dirt", "shape": "rounded", "color": "#7a5c44", "hardness": 0.6, "tool": "shovel", "sound": "dirt",
     "textures": {"all": M + "coarse_dirt"}}, "Coarse dirt", "Grov jord")
need(M + "coarse_dirt", "blokk", "blocks", "Grov jord: brun jord med mye småstein og grus, ujevn.")
blk({"id": M + "packed_ice", "shape": "rounded", "color": "#a8c9e8", "hardness": 1.0, "tool": "pickaxe", "sound": "glass",
     "textures": {"all": M + "packed_ice"}}, "Packed ice", "Pakket is")
need(M + "packed_ice", "blokk", "blocks", "Pakket is: tett, lys blå is med hvite luftbobler og sprekker.")
blk({"id": M + "blue_ice", "shape": "rounded", "color": "#6fa8e0", "hardness": 1.5, "tool": "pickaxe", "sound": "glass",
     "textures": {"all": M + "blue_ice"}}, "Blue ice", "Blåis")
need(M + "blue_ice", "blokk", "blocks", "Blåis: dyp, glassaktig blå is med lyse streker, mørkere enn pakket is.")

# ------------------------------------------------------------------------------------------------ plassholdertekstur
rng = random.Random(397)
TEX = SRC / "textures" / "nordic_biomes"


def save(sub, name, im):
    (TEX / sub).mkdir(parents=True, exist_ok=True)
    im.save(TEX / sub / (name + ".png"))


def noise_tile(base, spread=0.18, pattern=None):
    im = Image.new("RGBA", (16, 16), hexrgb(base) + (255,))
    px = im.load()
    c = hexrgb(base)
    for y in range(16):
        for x in range(16):
            k = 1.0 + (rng.random() - 0.5) * spread * 2
            if pattern == "banded":
                k += 0.12 * math.sin((x + y * 0.4) * 0.9)
            elif pattern == "layered":
                k += 0.10 * math.sin(y * 1.3 + rng.random() * 0.4)
            elif pattern == "speckled" and rng.random() < 0.12:
                k += 0.5
            elif pattern == "porous" and rng.random() < 0.10:
                k -= 0.35
            elif pattern == "stones" and rng.random() < 0.18:
                k += 0.35 * (1 if rng.random() < 0.5 else -1)
            elif pattern == "ice" and rng.random() < 0.10:
                k += 0.25
            px[x, y] = shade(c, k) + (255,)
    return im


def bark_tile(col):
    im = Image.new("RGBA", (16, 16)); px = im.load(); c = hexrgb(col)
    for x in range(16):
        base = 0.8 + 0.3 * rng.random()
        for y in range(16):
            px[x, y] = shade(c, base + (rng.random() - 0.5) * 0.12) + (255,)
    return im


def ring_tile(col):
    im = Image.new("RGBA", (16, 16)); px = im.load(); c = hexrgb(col)
    for y in range(16):
        for x in range(16):
            r = math.hypot(x - 7.5, y - 7.5)
            px[x, y] = (shade(c, 1.0 + 0.18 * math.sin(r * 1.7)) if r < 7 else shade(c, 0.7)) + (255,) if r < 8.5 else shade(c, 0.7) + (255,)
    return im


def plant(draw):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    draw(im.load())
    return im


def line(px, x, y0, y1, col):
    for y in range(min(y0, y1), max(y0, y1) + 1):
        if 0 <= x < 16 and 0 <= y < 16:
            px[x, y] = col + (255,)


def disc(px, cx, cy, r, col, jitter=0.12):
    for y in range(16):
        for x in range(16):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                px[x, y] = shade(col, 1 + (rng.random() - 0.5) * jitter * 2) + (255,)


def draw_flower(col, stem, form):
    c, s = hexrgb(col), hexrgb(stem)
    def d(px):
        for x, h in ((5, 10), (10, 12)) if form != "spike" else ((8, 14),):
            line(px, x, 15 - h, 15, s)
            if form in ("flower",):
                disc(px, x, 15 - h, 2, c)
                px[x, 15 - h] = shade(c, 0.6) + (255,)
            elif form == "spike":
                for y in range(2, 9):
                    for dx in (-1, 0, 1):
                        if rng.random() < 0.8:
                            px[x + dx, y] = shade(c, 0.8 + 0.4 * rng.random()) + (255,)
            elif form == "thistle":
                disc(px, x, 15 - h, 2, c)
                for dx in (-2, 2):
                    px[x + dx, 15 - h + 2] = s + (255,)
            elif form == "bells":
                for i, yy in enumerate(range(15 - h, 15 - h + 5, 2)):
                    px[x + (1 if i % 2 else -1), yy] = c + (255,)
                    px[x + (1 if i % 2 else -1), yy + 1] = c + (255,)
            elif form == "puff":
                disc(px, x, 15 - h, 1.8, c, 0.05)
            elif form == "umbel":
                for dx in range(-3, 4):
                    if rng.random() < 0.8:
                        px[x + dx, 15 - h] = shade(c, 0.85 + 0.2 * rng.random()) + (255,)
                        px[x + dx, 15 - h + 1] = shade(c, 0.8) + (255,)
        for x in (3, 7, 12):
            line(px, x, 12, 15, shade(s, 0.9))
    return d


def draw_mushroom(cap, stem, form):
    c, s = hexrgb(cap), hexrgb(stem)
    def d(px):
        for cx, h in ((5, 6), (10, 9)):
            w = 3 if form != "trumpet" else 2
            for y in range(15 - h, 15):
                for x in range(cx - 1, cx + 1):
                    px[x, y] = shade(s, 0.9 + 0.2 * rng.random()) + (255,)
            top = 15 - h - 1
            for dy in range(0, 3):
                for dx in range(-w + dy, w + 1 - dy):
                    px[cx + dx - (0), top + dy] = shade(c, 0.85 + 0.3 * rng.random()) + (255,)
            if form == "spotted":
                for dx in (-1, 1):
                    px[cx + dx, top + 1] = (245, 245, 238, 255)
    return d


def draw_water_lily(px):
    disc(px, 8, 10, 5.5, hexrgb("#3f7f3a"))
    px[8, 10] = (0, 0, 0, 0); px[9, 10] = (0, 0, 0, 0)
    disc(px, 7, 7, 2, hexrgb("#f0b4d0"), 0.06)
    px[7, 7] = (250, 230, 120, 255)


def draw_seagrass(px):
    for x, h in ((3, 12), (6, 14), (9, 11), (12, 13)):
        for y in range(15 - h, 16):
            xx = x + int(round(math.sin((y + x) * 0.6)))
            px[max(0, min(15, xx)), y] = shade(hexrgb("#4c8a4a"), 0.75 + 0.35 * rng.random()) + (255,)


def draw_ivy(px):
    for _ in range(26):
        x, y = rng.randint(1, 14), rng.randint(1, 14)
        disc(px, x, y, 1.6, hexrgb("#4f7a3a"), 0.25)
    for x in (4, 9, 13):
        line(px, x, 0, 15, hexrgb("#3a5a2a"))


def draw_sapling(leaf):
    def d(px):
        c = hexrgb(leaf)
        line(px, 8, 6, 15, hexrgb("#6b4c32"))
        for (x, y) in ((6, 7), (10, 6), (5, 10), (11, 9), (8, 3), (7, 5), (9, 4)):
            disc(px, x, y, 1.5, c, 0.2)
    return d


def draw_item(col, shape):
    c = hexrgb(col)
    def d(px):
        if shape == "cone":
            for y in range(4, 13):
                w = 3 - abs(y - 8) // 2
                for x in range(8 - w, 8 + w + 1):
                    px[x, y] = shade(c, 0.8 + 0.3 * rng.random()) + (255,)
        elif shape == "berry":
            for cx, cy in ((6, 8), (10, 8), (8, 11), (8, 6)):
                disc(px, cx, cy, 2, c, 0.15)
        elif shape == "cap":
            for dy in range(0, 4):
                for x in range(4 + dy, 12 - dy):
                    px[x, 5 + dy] = shade(c, 0.85 + 0.3 * rng.random()) + (255,)
            for y in range(9, 13):
                for x in (7, 8):
                    px[x, y] = shade(hexrgb("#e8dcc0"), 0.9 + 0.2 * rng.random()) + (255,)
        else:
            disc(px, 8, 8, 3.5, c, 0.2)
    return d


# eksisterende filer overskrives ikke: bare plassholdere vi eier
for (sp, en, nb, bark, leaf, kind, season, ptex, ptint, seed, seed_en, seed_nb) in TREES:
    save("blocks", f"{sp}_bark", bark_tile(bark))
    save("blocks", f"{sp}_log_end", ring_tile(mix(hexrgb(bark), (200, 170, 120), 0.5) and "#%02x%02x%02x" % mix(hexrgb(bark), (200, 170, 120), 0.5)))
    save("plants", f"{sp}_sapling", plant(draw_sapling(leaf)))
    shape = "cone" if seed.endswith("cone") else ("berry" if seed.endswith("berry") else "round")
    save("items", seed, plant(draw_item("#8a6a48" if shape == "cone" else leaf if shape == "round" else "#3f4a6a", shape)))
save("items", "rowan_berry", plant(draw_item("#c8382c", "berry")))
for fid, en, nb, col, stem, form in FLOWERS:
    save("plants", fid, plant(draw_flower(col, stem, form)))
for mid, en, nb, cap, stem, food, form in MUSH:
    save("plants", mid, plant(draw_mushroom(cap, stem, form)))
    save("items", mid + "_cap", plant(draw_item(cap, "cap")))
save("plants", "water_lily", plant(draw_water_lily))
save("plants", "seagrass", plant(draw_seagrass))
save("blocks", "ivy", plant(draw_ivy))
for rid, en, nb, col, hard, pat in ROCKS:
    save("blocks", rid, noise_tile(col, 0.08, pat))
save("blocks", "coarse_dirt", noise_tile("#7a5c44", 0.12, "stones"))
save("blocks", "packed_ice", noise_tile("#a8c9e8", 0.06, "ice"))
save("blocks", "blue_ice", noise_tile("#6fa8e0", 0.05, "ice"))

# ------------------------------------------------------------------------------------------------ skriv JSON
GEN_B_IDS = {b["id"] for b in GEN_BLOCKS}
GEN_I_IDS = {i["id"] for i in GEN_ITEMS}
GEN_R_IDS = {r["id"] for r in GEN_RECIPES}


def load(p):
    return json.loads((SRC / p).read_text(encoding="utf-8"))


def dump(p, data):
    (SRC / p).write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


bj = load("blocks.json")
bj["blocks"] = [b for b in bj["blocks"] if b["id"] not in GEN_B_IDS]
for b in bj["blocks"]:
    if b["id"] in (M + n for n in OLD_PLANK_SHAPES):
        b["shapes"] = ["slab", "stair"]
    if b["id"] in (M + "pine_leaves", M + "birch_leaves"):
        b["edges"] = LEAF_EDGES
bj["blocks"] += GEN_BLOCKS
dump("blocks.json", bj)

ij = load("items.json")
ij["items"] = [i for i in ij["items"] if i["id"] not in GEN_I_IDS]
ij["items"] += GEN_ITEMS
dump("items.json", ij)

rj = load("recipes.json")
rj["recipes"] = [r for r in rj["recipes"] if r["id"] not in GEN_R_IDS and not r["id"].endswith(("_slab", "_stair"))]
for n in OLD_PLANK_SHAPES:
    rj["recipes"].append({"id": f"{M}{n}_slab", "type": "process", "ingredients": [{"item": M + n, "count": 3}], "result": {"item": f"{M}{n}_slab", "count": 6}})
    rj["recipes"].append({"id": f"{M}{n}_stair", "type": "process", "ingredients": [{"item": M + n, "count": 6}], "result": {"item": f"{M}{n}_stair", "count": 4}})
# slab- og stair-oppskriftene til bergartene og de nye plankene ligger i GEN_RECIPES (stair/slab for planker lages under)
for (sp, *_r) in TREES:
    p = f"{M}{sp}_planks"
    GEN_RECIPES.append({"id": p + "_slab", "type": "process", "ingredients": [{"item": p, "count": 3}], "result": {"item": p + "_slab", "count": 6}})
    GEN_RECIPES.append({"id": p + "_stair", "type": "process", "ingredients": [{"item": p, "count": 6}], "result": {"item": p + "_stair", "count": 4}})
rj["recipes"] = [r for r in rj["recipes"] if r["id"] not in {g["id"] for g in GEN_RECIPES}]
rj["recipes"] += GEN_RECIPES
dump("recipes.json", rj)

tj = load("tags.json")
for tag, ids in TAGS.items():
    cur = [x for x in tj["tags"].get(tag, []) if not x.startswith(M) or x in ("nordic_biomes:pine_log", "nordic_biomes:birch_log", "nordic_biomes:pine_branch",
                                                                            "nordic_biomes:birch_branch", "nordic_biomes:pine_leaves", "nordic_biomes:birch_leaves",
                                                                            "nordic_biomes:pine_planks", "nordic_biomes:birch_planks")]
    tj["tags"][tag] = cur + [i for i in ids if i not in cur]
dump("tags.json", tj)

# lang
for loc, d in (("en", EN), ("nb", NB)):
    p = SRC / "lang" / f"{loc}.json"
    lj = json.loads(p.read_text(encoding="utf-8"))
    lj["strings"].update(d)
    for k, v in ((f"block.nordic_biomes.{n}_slab", "") for n in []):
        pass
    p.write_text(json.dumps(lj, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

# trees_gen.lua
lua = "-- GENERERT av tools/lag_data.py: spiremodeller (rader {y, z, streng}; tegn nr i er dx = i - 7) for de nye treslagene.\nreturn {\n"
for sp, m in saplings_models.items():
    lua += f'  {sp} = {{log="{m["log"]}", leaves="{m["leaves"]}", rows={{\n'
    for (y, z, s) in m["rows"]:
        lua += f'    {{{y},{z},"{s}"}},\n'
    lua += "  }},\n"
lua += "}\n"
(SRC / "trees_gen.lua").write_text(lua, encoding="utf-8")

# worldgen
wj = load("worldgen.json")
gen_struct_ids = {s["id"] for s in structures}
wj["structures"] = [s for s in wj["structures"] if s["id"] not in gen_struct_ids] + structures
NEW_PLANT_BLOCKS = {M + f[0] for f in FLOWERS} | {M + m[0] for m in MUSH}
NEW_TREE_PREFIXES = tuple(f"{M}{t[0]}_" for t in TREES)
PLANTS = {
    "hay_meadow": [("dandelion", 14), ("buttercup", 12), ("cornflower", 10), ("yarrow", 8), ("thistle", 3)],
    "hill_pasture": [("dandelion", 5), ("buttercup", 6), ("yarrow", 6), ("thistle", 4)],
    "mountain_plateau": [("thistle", 2), ("yarrow", 2)],
    "birch_hillside": [("wood_anemone", 18), ("rosebay_willowherb", 6), ("lily_of_the_valley", 5), ("chanterelle", 3), ("orange_bolete", 4), ("fly_agaric", 2)],
    "oak_grove": [("wood_anemone", 16), ("lily_of_the_valley", 6), ("porcini", 3), ("chanterelle", 3), ("fly_agaric", 1)],
    "pine_heath": [("chanterelle", 4), ("porcini", 4), ("fly_agaric", 2), ("thistle", 1)],
    "bilberry_spruce_forest": [("chanterelle", 5), ("porcini", 4), ("fly_agaric", 3), ("lily_of_the_valley", 3), ("wood_anemone", 6)],
    "bog": [("marsh_marigold", 14), ("cotton_grass", 22), ("rosebay_willowherb", 3)],
    "vidda": [("cotton_grass", 3), ("yarrow", 2)],
}
TREEUSE = {
    "birch_hillside": {"aspen": (3, 3), "rowan": (2, 1)},
    "oak_grove": {"aspen": (1, 1), "rowan": (1, 1)},
    "hill_pasture": {"rowan": (1, 0)},
    "bilberry_spruce_forest": {"larch": (1, 1), "juniper": (1, 1), "rowan": (1, 0), "aspen": (1, 0)},
    "pine_heath": {"juniper": (4, 4), "larch": (1, 1), "rowan": (1, 0)},
    "bog": {"alder": (3, 3), "willow": (2, 2)},
    "hay_meadow": {"willow": (1, 0)},
    "mountain_plateau": {"juniper": (2, 2), "rowan": (1, 0)},
    "vidda": {"juniper": (2, 2)},
}
SPECKLE = {
    "oak_grove": [("coarse_dirt", 12)],
    "bilberry_spruce_forest": [("coarse_dirt", 10)],
    "birch_hillside": [("coarse_dirt", 8)],
    "mountain_plateau": [("gneiss", 8)],
    "vidda": [("gneiss", 6)],
    "highlands": [("gneiss", 16), ("packed_ice", 6)],
    "pine_heath": [("limestone", 6)],
    "hill_pasture": [("limestone", 5)],
}
for b in wj["biomes"]:
    key = b["id"].split(":")[1]
    if "plants" in b or key in PLANTS:
        b["plants"] = [p for p in b.get("plants", []) if p["block"] not in NEW_PLANT_BLOCKS]
        for (blk_id, n) in PLANTS.get(key, []):
            b["plants"].append({"block": M + blk_id, "per256": n})
    if "trees" in b or key in TREEUSE:
        b["trees"] = [t for t in b.get("trees", []) if not t["structure"].startswith(NEW_TREE_PREFIXES)]
        for sp, counts in TREEUSE.get(key, {}).items():
            for v, n in enumerate(counts):
                if n:
                    b["trees"].append({"structure": f"{M}{sp}_{v}", "per4096": n})
    if key in SPECKLE:
        gen_ids = {M + r for r in ("gneiss", "gabbro", "tuff", "limestone", "coarse_dirt", "packed_ice", "blue_ice")}
        b["speckle"] = [s for s in b.get("speckle", []) if s["block"] not in gen_ids]
        for (blk_id, n) in SPECKLE[key]:
            b["speckle"].append({"block": M + blk_id, "per256": n})
    tot = sum(p["per256"] for p in b.get("plants", []))
    assert tot <= 255, (key, tot)
    assert sum(s["per256"] for s in b.get("speckle", [])) <= 255, key
GEN_ORES = [
    {"block": M + "gneiss", "y_min": 20, "y_max": 260, "attempts": 5, "size_min": 14, "size_max": 40},
    {"block": M + "gabbro", "y_min": 10, "y_max": 200, "attempts": 3, "size_min": 12, "size_max": 32},
    {"block": M + "tuff", "y_min": 40, "y_max": 200, "attempts": 3, "size_min": 10, "size_max": 28},
    {"block": M + "limestone", "y_min": 50, "y_max": 170, "attempts": 4, "size_min": 14, "size_max": 36},
    {"block": M + "packed_ice", "y_min": 150, "y_max": 330, "attempts": 3, "size_min": 8, "size_max": 20},
    {"block": M + "blue_ice", "y_min": 190, "y_max": 340, "attempts": 2, "size_min": 5, "size_max": 12},
]
gen_ore_ids = {o["block"] for o in GEN_ORES}
wj["ores"] = [o for o in wj.get("ores", []) if o["block"] not in gen_ore_ids] + GEN_ORES
# ores først i fila er pent: behold rekkefølgen strukturer, biomer, ...
order = ["structures", "biomes", "ores", "biome_options", "caves"]
wj = {k: wj[k] for k in order if k in wj} | {k: v for k, v in wj.items() if k not in order}
dump("worldgen.json", wj)

# teksturbehov
(ROOT / "tools" / "teksturbehov.json").write_text(json.dumps(NEED, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print("ok:", len(GEN_BLOCKS), "blokker,", len(GEN_ITEMS), "gjenstander,", len(GEN_RECIPES), "oppskrifter,", len(structures), "strukturer,", len(NEED), "teksturer")
