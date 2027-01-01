#!/usr/bin/env python3
"""Lager lagringsblokkene i Nordic Ores (metall-, råmalm-, mineral- og kvartsblokker, kobber i fire trinn).
Kjør fra addons/nordic_ores:  python3 tools/lag_blokker.py
Skriver blocks_storage.json, recipes_storage.json og språknøkler inn i blocks.json/recipes.json/lang (merker egne
oppføringer med `_gen`, så de byttes ut ved ny kjøring), tags.json (CRLF), items.json (fuel), categories.json,
plassholdertekstur og tools/teksturbehov.json. Rediger her, ikke JSON for hånd."""
import json, random
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
M = "nordic_ores:"
CAT = M + "storage"

# (id, en, nb, ingot-gjenstand, raw-gjenstand, farge)
METALS = [
    ("iron", "Iron", "Jern", "base:iron_ingot", "base:iron_ore", "#c9c9cf"),
    ("copper", "Copper", "Kobber", "base:copper_ingot", "base:copper_ore", "#c8794a"),
    ("gold", "Gold", "Gull", "base:gold_ingot", "base:gold_ore", "#e8c040"),
]
for mid, en, nb in [("tin", "Tin", "Tinn"), ("zinc", "Zinc", "Sink"), ("lead", "Lead", "Bly"), ("silver", "Silver", "Sølv"),
                    ("aluminium", "Aluminium", "Aluminium"), ("nickel", "Nickel", "Nikkel"), ("titanium", "Titanium", "Titan"),
                    ("tungsten", "Tungsten", "Wolfram"), ("uranium", "Uranium", "Uran"), ("lithium", "Lithium", "Litium"),
                    ("cobalt", "Cobalt", "Kobolt"), ("platinum", "Platinum", "Platina"), ("chromium", "Chromium", "Krom")]:
    METALS.append((mid, en, nb, M + mid + "_ingot", M + "raw_" + mid, None))
# (id, en, nb, gjenstand, farge, type)
MINERALS = [
    ("coal", "Coal", "Kull", "base:coal", "#2b2b30", "coal"),
    ("sulfur", "Sulfur", "Svovel", M + "sulfur", "#d5c75c", "mineral"),
    ("salt", "Salt", "Salt", M + "salt", "#eeeeee", "mineral"),
    ("quartz", "Quartz", "Kvarts", M + "quartz", "#ebe6dc", "gem"),
    ("graphite", "Graphite", "Grafitt", M + "graphite", "#4a4a52", "mineral"),
    ("limestone", "Limestone", "Kalkstein", M + "limestone", "#d6d0bc", "mineral"),
    ("phosphate", "Phosphate", "Fosfat", M + "phosphate", "#a89868", "mineral"),
    ("potash", "Potash", "Kalium", M + "potash", "#c88a78", "mineral"),
    ("fluorite", "Fluorite", "Fluoritt", M + "fluorite", "#9a7ad8", "gem"),
    ("diamond", "Diamond", "Diamant", "base:diamond", "#5ee0e0", "gem"),
]
COPPER = ["copper_block", "copper_block_exposed", "copper_block_weathered", "copper_block_oxidized"]
COPPER_COL = ["#c8794a", "#b0825a", "#6a9a80", "#4aa890"]
COPPER_EN = ["Copper block", "Exposed copper block", "Weathered copper block", "Oxidized copper block"]
COPPER_NB = ["Kobberblokk", "Preget kobberblokk", "Værslitt kobberblokk", "Oksidert kobberblokk"]

items_color = {i["id"]: i["color"] for i in json.loads((SRC / "items.json").read_text(encoding="utf-8"))["items"] if "color" in i}
EN, NB, blocks, recipes = {}, {}, [], []
need = {}


def tr(key, en, nb):
    EN[key], NB[key] = en, nb


def block(id_, hard, tier, color, tex, tint=None, **kw):
    d = {"id": M + id_, "shape": "cube", "hardness": hard, "tool": "pickaxe", "tier": tier, "category": CAT,
         "sound": "stone", "color": color, "textures": {"all": M + tex}, "_gen": True}
    if tint:
        d["tint"] = tint
    d.update(kw)
    blocks.append(d)


def pack(id_, item, blk, count=9, extra_id=""):
    recipes.append({"id": M + id_, "type": "shapeless", "station": "base:workbench",
                    "ingredients": [{"item": item, "count": count}], "result": {"item": M + blk}, "_gen": True})
    recipes.append({"id": M + id_ + "_unpack", "type": "shapeless", "station": "base:workbench",
                    "ingredients": [M + blk], "result": {"item": item, "count": count}, "_gen": True})


for mid, en, nb, ingot, raw, col in METALS:
    col = col or items_color.get(ingot, "#b0b0b8")
    hard, tier = (3.5, 1) if mid in ("tin", "zinc", "lead", "aluminium", "lithium", "copper") else (5.0, 2)
    if mid in ("titanium", "tungsten", "chromium", "cobalt", "platinum", "uranium"):
        hard, tier = 7.0, 3
    if mid != "copper":
        block(mid + "_block", hard, tier, col, "metal_block", col)
        tr(f"block.nordic_ores.{mid}_block", f"{en} block", f"{nb}blokk")
    pack("pack_" + mid, ingot, COPPER[0] if mid == "copper" else mid + "_block")
    block("raw_" + mid + "_block", hard * 0.8, tier, col, "raw_block", col)
    tr(f"block.nordic_ores.raw_{mid}_block", f"Raw {en.lower()} block", f"Rå{nb.lower()}blokk")
    pack("pack_raw_" + mid, raw, "raw_" + mid + "_block")
need["metal_block"] = "Metallblokk (jevn, avfaset plate, gråtone; tint farger den)"
need["raw_block"] = "Råmalmblokk (grov stein med malmårer, gråtone)"

for i, st in enumerate(COPPER):
    block(st, 3.5, 1, COPPER_COL[i], st)
    tr(f"block.nordic_ores.{st}", COPPER_EN[i], COPPER_NB[i])
    if i:
        recipes.append({"id": M + "unpack_" + st, "type": "shapeless", "station": "base:workbench", "ingredients": [M + st],
                        "result": {"item": "base:copper_ingot", "count": 9}, "_gen": True})
    need[st] = COPPER_EN[i] + " (kobber, " + ["rent", "grønne flekker", "halvt grønn", "helt turkis"][i] + ")"

for mid, en, nb, item, col, kind in MINERALS:
    tex = {"coal": "coal_block", "mineral": "mineral_block", "gem": "gem_block"}[kind]
    block(mid + "_block", 3.0 if kind != "gem" else 6.0, 1 if kind != "gem" else 3, col, tex, None if kind == "coal" else col)
    tr(f"block.nordic_ores.{mid}_block", f"{en} block", f"{nb}blokk")
    pack("pack_" + mid, item, mid + "_block")
need["coal_block"] = "Kullblokk (svart, matte klumper)"
need["mineral_block"] = "Mineralblokk (kornet, matt, gråtone; tint farger den)"
need["gem_block"] = "Edelsteinblokk (fasetter, glans, gråtone; tint farger den)"

block("quartz_bricks", 3.0, 3, "#ebe6dc", "quartz_bricks", "#ebe6dc")
tr("block.nordic_ores.quartz_bricks", "Quartz bricks", "Kvartsmurstein")
recipes.append({"id": M + "quartz_bricks", "type": "shapeless", "station": "base:workbench",
                "ingredients": [{"item": M + "quartz_block", "count": 4}], "result": {"item": M + "quartz_bricks", "count": 4}, "_gen": True})
need["quartz_bricks"] = "Kvartsmurstein (murstein-mønster, gråtone; tint farger den)"
tr("itemcat.nordic_ores.storage", "Metal and mineral blocks", "Metall- og mineralblokker")


def merge(path, key, new, root_key):
    p = SRC / path
    d = json.loads(p.read_text(encoding="utf-8"))
    d[root_key] = [x for x in d[root_key] if not x.get("_gen")] + new
    p.write_text(json.dumps(d, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


merge("blocks.json", "id", blocks, "blocks")
merge("recipes.json", "id", recipes, "recipes")
for lang, tbl in (("en", EN), ("nb", NB)):
    p = SRC / "lang" / (lang + ".json")
    d = json.loads(p.read_text(encoding="utf-8"))
    d["strings"].update(tbl)
    p.write_text(json.dumps(d, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

# merkelapper (tags.json er CRLF)
tp = SRC / "tags.json"
raw = tp.read_bytes().decode("utf-8")
crlf = "\r\n" in raw
t = json.loads(raw)
t["tags"]["nordic_ores:storage_blocks"] = [M + b["id"].split(":")[1] for b in blocks if not b["id"].endswith("quartz_bricks")]
t["tags"]["nordic_ores:metal_blocks"] = [M + m[0] + "_block" if m[0] != "copper" else M + COPPER[0] for m in METALS]
tp.write_bytes((json.dumps(t, indent=2, ensure_ascii=False) + "\n").replace("\n", "\r\n" if crlf else "\n").encode("utf-8"))

# kull som brensel
ip = SRC / "items.json"
d = json.loads(ip.read_text(encoding="utf-8"))
d.setdefault("fuel", {})[M + "coal_block"] = 800
ip.write_text(json.dumps(d, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

(SRC / "categories.json").write_text(json.dumps({"categories": [{"id": CAT, "icon": M + "iron_block", "order": 60}]}, indent=2) + "\n", encoding="utf-8")


# ---- plassholdertekstur 64x64 (gråtone, farges med tint)
def save(name, im):
    im.save(SRC / "textures" / "nordic_ores" / "blocks" / (name + ".png"))


def noise(px, rnd, base, amp, n=64):
    for y in range(n):
        for x in range(n):
            v = max(0, min(255, base + rnd.randint(-amp, amp)))
            px[x, y] = (v, v, v, 255)


rnd = random.Random(401)
im = Image.new("RGBA", (64, 64)); px = im.load(); noise(px, rnd, 190, 6)
for y in range(64):
    for x in range(64):
        if x in (0, 63) or y in (0, 63): px[x, y] = (120, 120, 120, 255)
        elif x in (1, 62) or y in (1, 62): px[x, y] = (235, 235, 235, 255)
        elif (x + y) % 32 < 2: px[x, y] = (215, 215, 215, 255)
save("metal_block", im)
im = Image.new("RGBA", (64, 64)); px = im.load(); noise(px, rnd, 150, 38)
for _ in range(70):
    cx, cy = rnd.randrange(64), rnd.randrange(64)
    for dx in range(-2, 3):
        for dy in range(-2, 3):
            if dx * dx + dy * dy <= 4: px[(cx + dx) % 64, (cy + dy) % 64] = (225, 225, 225, 255)
save("raw_block", im)
im = Image.new("RGBA", (64, 64)); px = im.load(); noise(px, rnd, 215, 22); save("mineral_block", im)
im = Image.new("RGBA", (64, 64)); px = im.load(); noise(px, rnd, 235, 8)
for y in range(64):
    for x in range(64):
        if (x // 16 + y // 16) % 2 == 0 and 3 < x % 16 < 13 and 3 < y % 16 < 13: px[x, y] = (255, 255, 255, 255)
        if x % 16 in (0, 15) or y % 16 in (0, 15): px[x, y] = (160, 160, 160, 255)
save("gem_block", im)
im = Image.new("RGBA", (64, 64)); px = im.load(); noise(px, rnd, 55, 28)
for _ in range(40):
    cx, cy = rnd.randrange(64), rnd.randrange(64)
    px[cx, cy] = (110, 110, 110, 255)
save("coal_block", im)
im = Image.new("RGBA", (64, 64)); px = im.load(); noise(px, rnd, 225, 5)
for y in range(64):
    for x in range(64):
        row = y // 16
        if y % 16 == 0 or (x + (8 if row % 2 else 0)) % 32 == 0: px[x, y] = (150, 150, 150, 255)
save("quartz_bricks", im)
for i, st in enumerate(COPPER):
    c = tuple(int(COPPER_COL[i][j:j + 2], 16) for j in (1, 3, 5))
    im = Image.new("RGBA", (64, 64)); px = im.load(); rr = random.Random(i)
    for y in range(64):
        for x in range(64):
            k = rr.randint(-10, 10)
            px[x, y] = tuple(max(0, min(255, v + k)) for v in c) + (255,)
            if x in (0, 63) or y in (0, 63): px[x, y] = tuple(int(v * .7) for v in c) + (255,)
    if i:
        for _ in range(i * 30):
            cx, cy = rr.randrange(64), rr.randrange(64)
            for dx in range(-2, 3):
                px[(cx + dx) % 64, cy] = (74, 170, 140, 255)
    save(st, im)

_tb = ROOT / "tools" / "teksturbehov.json"  # merge: lag_vask.py's entries stay
need = {**(json.loads(_tb.read_text(encoding="utf-8")) if _tb.exists() else {}), **need}
(ROOT / "tools" / "teksturbehov.json").write_text(json.dumps(need, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print("ok", len(blocks), "blokker", len(recipes), "oppskrifter")
