#!/usr/bin/env python3
"""Genererer steindeler, tredeler, fargede blokker, møbler og yrkesblokker for Nordic Building Blocks (0.3.0, 0.4.0, 0.5.0 og 0.6.0).
Kjør fra addons/nordic_building_blocks:  python3 tools/lag_data.py
Skriptet fjerner først alt det selv har laget (felt `_gen`) fra blocks.json, recipes.json, categories.json og lang/*.json,
og legger det til på nytt. Håndskrevne oppføringer røres ikke. Plassholdertekstur tegnes i kode (gråtoner + `tint`)."""
import json, random
from pathlib import Path
from PIL import Image

SRC = Path(__file__).resolve().parent.parent / "src"
M = "nordic_building_blocks:"
CAT_STONE, CAT_WOOD, CAT_COLOR = M + "stone", M + "wood", M + "colors"
rng = random.Random(11)


def load(p):
    return json.loads((SRC / p).read_text(encoding="utf-8"))


def save(p, d):
    (SRC / p).write_text(json.dumps(d, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


blocks_doc, rec_doc, cat_doc = load("blocks.json"), load("recipes.json"), load("categories.json")
lang = {"en": load("lang/en.json"), "nb": load("lang/nb.json")}
blocks_doc["blocks"] = [b for b in blocks_doc["blocks"] if not b.get("_gen")]
rec_doc["recipes"] = [r for r in rec_doc["recipes"] if not r.get("_gen")]
cat_doc["categories"] = [c for c in cat_doc["categories"] if not c.get("_gen")]
for l in lang.values():
    l["strings"] = {k: v for k, v in l["strings"].items() if not k.startswith(("block.nordic_building_blocks.", "item.nordic_building_blocks.", "itemcat.nordic_building_blocks.")) or k == "itemcat.nordic_building_blocks.building"}
blocks, recipes, items, tags = [], [], [], {}
need = []  # plassholdertekstur: (navn, mønster, forklaring)
dye_recipes = []  # farge-oppskrifter (registreres i Lua når Nordic Farming er lastet)


def tr(key, en, nb):
    lang["en"]["strings"][key] = en
    lang["nb"]["strings"][key] = nb


def blk(id_, en, nb, **kw):
    d = {"id": M + id_, "_gen": 1}
    d.update(kw)
    blocks.append(d)
    tr(f"block.nordic_building_blocks.{id_}", en, nb)
    return d


GRID = json.loads((Path(__file__).parent / "rutenett.json").read_text(encoding="utf-8"))


def grid(d):
    """Benkoppskrifter legges i rutenettet (punkt 889): fritt i rutene, eller i mønsteret fra rutenett.json ([ganger, rader],
    bokstavene følger ingrediensene) når to oppskrifter ellers ville brukt de samme rutene."""
    if d.get("type") != "process":
        return d
    scale, pat = GRID.get(d["id"], (1, None))
    out = {}
    for k, v in d.items():
        if k == "type":
            v = "shaped" if pat else "shapeless"
        if k == "ingredients" and pat:
            out["pattern"], out["key"] = pat, {chr(65 + i): e["item"] for i, e in enumerate(v)}
        elif k == "result":
            out[k] = dict(v, count=v.get("count", 1) * scale)
        elif k != "time":
            out[k] = v
    return out


def rcp(id_, **kw):
    d = {"id": M + id_, "_gen": 1}
    d.update(kw)
    recipes.append(grid(d))


WB = "base:workbench"
TOOLS = {"stone": ("pickaxe", "stone"), "wood": ("axe", "wood")}

# ------------------------------------------------------------------ mønstre (16x16, gråtoner)
def pattern(kind):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 255)); px = im.load()
    def g(v): return (int(v),) * 3 + (255,)
    for y in range(16):
        for x in range(16):
            n = 205 + rng.randint(-14, 14)
            if kind == "cobble":
                cx, cy = (x // 5 + (y // 5) % 2), y // 5
                if x % 5 == 0 or y % 5 == 0: n = 130
                n += ((cx * 37 + cy * 53) % 30) - 15
            elif kind in ("bricks", "bricks_cracked"):
                row = y // 4
                off = 4 if row % 2 else 0
                if y % 4 == 3 or (x + off) % 8 == 7: n = 140
                if kind == "bricks_cracked" and (x * 3 + y * 5) % 23 == 0: n = 100
            elif kind == "bricks_chiseled":
                if x in (0, 15) or y in (0, 15): n = 150
                elif x in (4, 11) and 4 <= y <= 11 or y in (4, 11) and 4 <= x <= 11: n = 120
            elif kind == "smooth":
                n = 225 + rng.randint(-5, 5)
            elif kind == "tiles":
                if x % 8 == 7 or y % 8 == 7: n = 135
                n += ((x // 8) * 17 + (y // 8) * 29) % 20
            elif kind == "wool":
                n = 215 + rng.randint(-18, 18) if (x + y) % 2 else 205 + rng.randint(-10, 10)
            elif kind == "carpet":
                n = 220 + rng.randint(-8, 8)
                if x in (0, 15) or y in (0, 15): n = 170
            elif kind == "glass":
                n = 245
                if x in (0, 15) or y in (0, 15): n = 190
                if (x, y) in ((3, 3), (4, 3), (3, 4), (5, 2), (2, 5)): n = 255
            elif kind == "terracotta":
                n = 215 + rng.randint(-10, 10) + (6 if y % 5 == 0 else 0)
            elif kind == "concrete":
                n = 225 + rng.randint(-6, 6)
            elif kind == "books":
                n = 200 + rng.randint(-8, 8)
                if y % 8 in (0, 7) or x % 3 == 0: n = 110 + (x * 7 + y * 3) % 50
            elif kind == "hay":
                n = 200 + rng.randint(-25, 25) if (x + y // 2) % 3 else 170
                if y % 8 == 0: n = 120
            elif kind == "iron":
                n = 190 + rng.randint(-14, 14)
                if x in (0, 15) or y in (0, 15): n = 120
            elif kind == "paper":
                n = 238 + rng.randint(-7, 7) - (16 if (x * 5 + y * 11) % 19 == 0 else 0)
            elif kind == "wax":
                n = 235 + rng.randint(-6, 6)
            elif kind == "workwood":
                n = 200 + rng.randint(-12, 12) + (14 if y % 4 == 0 else 0)
                if x % 8 == 7: n -= 40
            elif kind == "brick_item":
                px[x, y] = (0, 0, 0, 0)
                if 3 <= y <= 11 and 1 <= x <= 14:
                    px[x, y] = g(190 + rng.randint(-15, 15) - (30 if y > 8 else 0))
                continue
            px[x, y] = g(max(60, min(255, n)))
    return im


def pat(name, kind, why):
    d = SRC / "textures" / "nordic_building_blocks" / ("items" if kind == "brick_item" else "blocks")
    d.mkdir(parents=True, exist_ok=True)
    png = d / (name + ".png")
    im = pattern(kind)  # alltid, så mønstrene etter blir like
    if not png.exists():  # ekte teksturer ligger her nå: aldri skriv over dem
        im.save(png)
    need.append((name, "items" if kind == "brick_item" else "blocks", why))

# ------------------------------------------------------------------ 398: stein
pat("cobble", "cobble", "Kampestein: rundede steiner med tydelige fuger. Gråtoner, lyse og mørke steiner; farges med tint.")
pat("bricks", "bricks", "Murstein/tegl i løpende forband (hvert andre skift forskjøvet), mørke fuger. Gråtoner.")
pat("bricks_cracked", "bricks_cracked", "Som bricks, men med tydelige sprekker. Gråtoner.")
pat("bricks_chiseled", "bricks_chiseled", "Meislet murstein: ramme og et utskåret felt (for eksempel en rune eller rute) midt på. Gråtoner.")
pat("polished", "smooth", "Polert, jevn stein med nesten usynlig kornet struktur og svak glans. Gråtoner.")
pat("tiles", "tiles", "Fliser (store firkanter) med smale fuger, som skifer- eller sandsteinsfliser. Gråtoner.")
pat("brick_item", "brick_item", "Gjenstand: én teglstein sett fra siden (rødbrun, 16x16 med gjennomsiktig bakgrunn). Gråtoner nå, farges med `color`.")

STONES = [  # id, en, nb, mønster, tint, hardhet, oppskrift
    ("cobblestone", "Cobblestone", "Kampestein", "cobble", "#8d9199", 1.6),
    ("mossy_cobblestone", "Mossy cobblestone", "Mosegrodd kampestein", "cobble", "#7f9a7c", 1.6),
    ("polished_stone", "Polished stone", "Polert stein", "polished", "#9a9fa8", 1.6),
    ("polished_granite", "Polished granite", "Polert granitt", "polished", "#b39d94", 2.2),
    ("polished_slate", "Polished slate", "Polert skifer", "polished", "#66718a", 1.8),
    ("polished_basalt", "Polished basalt", "Polert basalt", "polished", "#4a4d55", 2.4),
    ("bricks", "Brick", "Teglstein", "bricks", "#b0604c", 1.8),
    ("mossy_stone_bricks", "Mossy stone bricks", "Mosegrodde steinmurstein", "bricks", "#7f9a7c", 1.6),
    ("cracked_stone_bricks", "Cracked stone bricks", "Sprukne steinmurstein", "bricks_cracked", "#8d9199", 1.6),
    ("chiseled_stone_bricks", "Chiseled stone bricks", "Meislede steinmurstein", "bricks_chiseled", "#8d9199", 1.6),
    ("granite_bricks", "Granite bricks", "Granittmurstein", "bricks", "#b39d94", 2.2),
    ("basalt_bricks", "Basalt bricks", "Basaltmurstein", "bricks", "#4a4d55", 2.4),
    ("smooth_sandstone", "Smooth sandstone", "Glatt sandstein", "polished", "#dcc487", 0.8),
    ("cut_sandstone", "Cut sandstone", "Kuttet sandstein", "tiles", "#dcc487", 0.8),
    ("chiseled_sandstone", "Chiseled sandstone", "Meislet sandstein", "bricks_chiseled", "#dcc487", 0.8),
    ("slate_tiles", "Slate tiles", "Skiferfliser", "tiles", "#5b667a", 1.8),
]
WALL_ARM = [0.3125, 0, 0, 0.6875, 0.875, 0.5]
WALL_POST = [0.25, 0, 0.25, 0.75, 1, 0.75]
for sid, en, nb, kind, tint, hard in STONES:
    tex = M + {"cobble": "cobble", "bricks": "bricks", "bricks_cracked": "bricks_cracked", "bricks_chiseled": "bricks_chiseled",
               "polished": "polished", "tiles": "tiles"}[kind]
    d = blk(sid, en, nb, category=CAT_STONE, sound="stone", shapes=["slab", "stair"], hardness=hard, tool="pickaxe", tint=tint,
            shape="cube", textures={"all": tex})
    blk(sid + "_wall", en + " wall", nb + "-mur", category=CAT_STONE, sound="stone", hardness=hard, tool="pickaxe", tint=tint,
        textures={"all": tex}, connects={"to": ["self", "solid", "#nordic_building_blocks:walls"], "post": WALL_POST, "arm": WALL_ARM})
    tags.setdefault("nordic_building_blocks:walls", []).append(M + sid + "_wall")

# murer av basens bergarter (stein, granitt, skifer, basalt, sandstein, steinmurstein): én mal, én blokk per medlem
blk("rock_wall", "Wall", "Mur", category=CAT_STONE, sound="stone", hardness=1.8, tool="pickaxe",
    material_variants={"tag": "#nordic_building_blocks:base_wall_rocks", "inherit": ["hardness", "tool"]}, textures={"all": "{material}"},
    connects={"to": ["self", "solid", "#nordic_building_blocks:walls"], "post": WALL_POST, "arm": WALL_ARM})
tags["nordic_building_blocks:base_wall_rocks"] = ["base:stone", "base:granite", "base:slate", "base:basalt", "base:sandstone"]

items.append({"id": M + "brick", "category": CAT_STONE, "texture": M + "brick_item", "color": "#b0604c", "stack": 64, "_gen": 1})
tr("item.nordic_building_blocks.brick", "Brick", "Teglstein (gjenstand)")
# oppskrifter
S = lambda i, n=1: {"item": i, "count": n}
rcp("cobblestone", type="process", station=WB, ingredients=[S("base:pebble", 4)], result=S(M + "cobblestone"))
rcp("mossy_cobblestone", type="process", station=WB, ingredients=[S(M + "cobblestone"), S("base:moss")], result=S(M + "mossy_cobblestone"))
for src, dst in (("base:stone", "polished_stone"), ("base:granite", "polished_granite"), ("base:slate", "polished_slate"), ("base:basalt", "polished_basalt")):
    rcp(dst, type="process", station=WB, ingredients=[S(src, 4)], result=S(M + dst, 4))
rcp("smelt_brick", type="smelting", input="base:clay", time=8, result={"item": M + "brick"})
rcp("bricks", type="process", station=WB, ingredients=[S(M + "brick", 4)], result=S(M + "bricks"))
rcp("mossy_stone_bricks", type="process", station=WB, ingredients=[S("base:stone_bricks"), S("base:moss")], result=S(M + "mossy_stone_bricks"))
rcp("cracked_stone_bricks", type="smelting", input="base:stone_bricks", time=8, result={"item": M + "cracked_stone_bricks"})
rcp("chiseled_stone_bricks", type="shaped", station=WB, pattern=["S", "S"], key={"S": "base:stone_bricks_slab"}, result=S(M + "chiseled_stone_bricks"))
rcp("granite_bricks", type="process", station=WB, ingredients=[S("base:granite", 4)], result=S(M + "granite_bricks", 4))
rcp("basalt_bricks", type="process", station=WB, ingredients=[S("base:basalt", 4)], result=S(M + "basalt_bricks", 4))
rcp("smooth_sandstone", type="smelting", input="base:sandstone", time=8, result={"item": M + "smooth_sandstone"})
rcp("cut_sandstone", type="process", station=WB, ingredients=[S("base:sandstone", 4)], result=S(M + "cut_sandstone", 4))
rcp("chiseled_sandstone", type="shaped", station=WB, pattern=["S", "S"], key={"S": "base:sandstone_slab"}, result=S(M + "chiseled_sandstone"))
rcp("slate_tiles", type="process", station=WB, ingredients=[S("base:slate", 4)], result=S(M + "slate_tiles", 4))
for sid, *_ in STONES:
    rcp(sid + "_wall", type="shaped", station=WB, pattern=["SSS", "SSS"], key={"S": M + sid}, result=S(M + sid + "_wall", 6))
rcp("rock_wall", type="shaped", station=WB, pattern=["SSS", "SSS"], key={"S": "#nordic_building_blocks:base_wall_rocks"}, result=S(M + "rock_wall", 6))

# ------------------------------------------------------------------ 398: tre
INH = ["hardness", "flammable", "tool"]
blk("hatch", "Trapdoor", "Falluke", category=CAT_WOOD, sound="wood", hardness=2, tool="axe", trapdoor={"thickness": 0.1875},
    material_variants={"tag": "#base:planks", "inherit": INH}, textures={"all": "{material}"})
blk("gate", "Fence gate", "Grind", category=CAT_WOOD, sound="wood", hardness=2, tool="axe", door={"gate": True, "height": 1},
    material_variants={"tag": "#base:planks", "inherit": INH}, textures={"all": "{material}"})
blk("stripped_log", "Stripped log", "Avbarket stokk", category=CAT_WOOD, sound="wood", hardness=2, tool="axe",
    material_variants={"tag": "#base:logs", "inherit": INH}, textures={"all": "{material:top}"})
blk("bark_block", "Bark block", "Barkblokk", category=CAT_WOOD, sound="wood", hardness=2, tool="axe",
    material_variants={"tag": "#base:logs", "inherit": INH}, textures={"all": "{material:side}"})
tr("block.variant", "{block} ({material})", "{block} ({material})")
rcp("hatch", type="shaped", station=WB, pattern=["PPP", "PPP"], key={"P": "#base:planks"}, result=S(M + "hatch", 2))
rcp("gate", type="shaped", station=WB, pattern=["SPS", "SPS"], key={"S": "base:stick", "P": "#base:planks"}, result=S(M + "gate"))
rcp("bark_block", type="shaped", station=WB, pattern=["LL", "LL"], key={"L": "#base:logs"}, result=S(M + "bark_block", 3))

# ------------------------------------------------------------------ 399: farger
DYES = [("red", "Red", "Rød", "#b8402a"), ("orange", "Orange", "Oransje", "#e08030"), ("yellow", "Yellow", "Gul", "#e0c838"),
        ("lime", "Lime", "Lime", "#a8d048"), ("green", "Green", "Grønn", "#4a8a3a"), ("cyan", "Cyan", "Turkis", "#3a9aa0"),
        ("light_blue", "Light blue", "Lyseblå", "#7aaae0"), ("blue", "Blue", "Blå", "#3a5aa8"), ("purple", "Purple", "Lilla", "#7a3a98"),
        ("magenta", "Magenta", "Magenta", "#b83a98"), ("pink", "Pink", "Rosa", "#e898b0"), ("brown", "Brown", "Brun", "#7a5030"),
        ("black", "Black", "Svart", "#222222"), ("gray", "Gray", "Grå", "#6a6a6a"), ("light_gray", "Light gray", "Lysegrå", "#a8a8a8"),
        ("white", "White", "Hvit", "#f0f0f0")]
pat("wool", "wool", "Ull: tett, litt ujevn vevd struktur, ingen mønster. Gråtoner (farges med tint).")
pat("carpet", "carpet", "Teppe: som ull, men flatere og med en smal kant. Gråtoner.")
pat("glass", "glass", "Farget glass: nesten helt lys, lett kant og et lite glimt øverst til venstre. Gråtoner med gjennomsiktighet.")
pat("terracotta", "terracotta", "Brent leire: matt, jevn, med svake vannrette bånd. Gråtoner.")
pat("concrete", "concrete", "Betong: jevn, matt overflate med fin tekstur. Gråtoner.")
KINDS = [  # id, en, nb, mønster, form, hardhet, verktøy, lyd, alfa
    ("wool", "wool", "ull", "wool", "cube", 0.8, "axe", "grass", ""),
    ("carpet", "carpet", "teppe", "carpet", "carpet", 0.3, "axe", "grass", ""),
    ("glass", "stained glass", "farget glass", "glass", "cube", 0.5, "pickaxe", "glass", "b0"),
    ("pane", "stained glass pane", "farget glassrute", "glass", "pane", 0.5, "pickaxe", "glass", "b0"),
    ("terracotta", "terracotta", "terrakotta", "terracotta", "cube", 1.4, "pickaxe", "stone", ""),
    ("concrete", "concrete", "betong", "concrete", "cube", 1.8, "pickaxe", "stone", ""),
]
dye_ids = []
for kid, ken, knb, kpat, form, hard, tool, snd, alpha in KINDS:
    tags["nordic_building_blocks:" + kid] = []
    plain_en, plain_nb = {"wool": ("White wool", "Hvit ull")}.get(kid, (None, None)), None
    for did, den, dnb, col in DYES:
        bid = f"{kid}_{did}"
        tint = col + alpha.replace("b0", "b0") if alpha else col
        kw = dict(category=CAT_COLOR, sound=snd, hardness=hard, tool=tool, tint=tint, textures={"all": M + kpat})
        if kid == "wool": kw["flammable"] = 30
        if form == "cube":
            kw["shape"] = "cube"
            if alpha: kw["transparent"] = "blend"
        elif form == "carpet":
            kw.update(shape="boxes", boxes=[[0, 0, 0, 1, 0.0625, 1]], collision=[[0, 0, 0, 1, 0.0625, 1]], flammable=30)
        elif form == "pane":
            kw.update(seal="full", transparent="blend", connects={"to": ["self", "solid", "#nordic_building_blocks:glass"],
                                                     "post": [0.4375, 0, 0.4375, 0.5625, 1, 0.5625], "arm": [0.4375, 0, 0, 0.5625, 1, 0.4375]})
        blk(bid, f"{den} {ken}", f"{dnb} {knb}", **kw)
        tags["nordic_building_blocks:" + kid].append(M + bid)
        if kid == "glass": tags.setdefault("nordic_building_blocks:glass", []).append(M + bid)
        if kid == "pane": tags["nordic_building_blocks:glass"].append(M + bid)
    # oppskrifter: fargestoff + grunnblokk (alle oppskrifter registreres i Lua når Nordic Farming er på)
tags["nordic_building_blocks:dyed_wool"] = tags["nordic_building_blocks:wool"]
# vanlig (ufarget) ull som blokk: 4 ull -> 4 hvit ull (fargestoffet er valgfritt)
for did, den, dnb, col in DYES:
    D = "nordic_farming:dye_" + did
    base = {  # type -> (ingredienser, antall ut)
        "wool": ([S("#nordic_building_blocks:wool", 4), S(D)], 4),
        "carpet": ([S("#nordic_building_blocks:carpet", 4), S(D)], 4),
        "glass": ([S("#nordic_building_blocks:glass", 4), S(D)], 4),
        "pane": ([S("#nordic_building_blocks:pane", 4), S(D)], 4),
        "terracotta": ([S("#nordic_building_blocks:terracotta", 4), S(D)], 4),
        "concrete": ([S("base:sand", 4), S("base:gravel", 4), S(D)], 8),
    }
    for kid, (ing, n) in base.items():
        dye_recipes.append(grid({"id": f"{M}dye_{kid}_{did}", "type": "process", "station": WB, "ingredients": ing, "result": S(f"{M}{kid}_{did}", n)}))
# utgangspunkt uten fargestoff: ull fra ullgjenstanden, glass av base:glass, terrakotta av leire, teppe av ull
rcp("wool_white", type="process", station=WB, ingredients=[S("base:wool", 4)], result=S(M + "wool_white", 4))
rcp("carpet_white", type="process", station=WB, ingredients=[S(M + "wool_white", 2)], result=S(M + "carpet_white", 3))
rcp("glass_white", type="process", station=WB, ingredients=[S("base:glass", 4)], result=S(M + "glass_white", 4))
rcp("pane_white", type="process", station=WB, ingredients=[S(M + "glass_white", 6)], result=S(M + "pane_white", 16))
rcp("smelt_terracotta_white", type="smelting", input="base:clay", time=10, result={"item": M + "terracotta_white"})
rcp("concrete_white", type="process", station=WB, ingredients=[S("base:sand", 4), S("base:gravel", 4)], result=S(M + "concrete_white", 8))

tr("itemcat.nordic_building_blocks.stone", "Nordic stone", "Nordisk stein")
tr("itemcat.nordic_building_blocks.wood", "Nordic timber", "Nordisk tre")
tr("itemcat.nordic_building_blocks.colors", "Nordic colours", "Nordiske farger")
cat_doc["categories"] += [
    {"id": CAT_STONE, "icon": M + "cobblestone", "order": 12, "_gen": 1},
    {"id": CAT_WOOD, "icon": "base:oak_log", "order": 13, "_gen": 1},
    {"id": CAT_COLOR, "icon": M + "wool_red", "order": 14, "_gen": 1},
]

# ------------------------------------------------------------------ 405: møbler og yrkesblokker
pat("books", "books", "Bokhylle (sidene): rader med bokrygger i ulike farger på to hyller, mørk ramme. Gråtoner nå.")
pat("hay", "hay", "Høyballe: tette, gylne strå som løper vannrett, med et bånd av tvunnet strå. Gråtoner nå.")
pat("iron", "iron", "Jernrist og kjetting: matt, mørkt smijern med små lyse kanter. Gråtoner nå.")
pat("wax", "wax", "Stearin: lys, jevn voks, svakt gul. Gråtoner nå.")
pat("workwood", "workwood", "Arbeidstre til stenhoggerbenk, rokk og lesepult: slitt eik med synlige årer og skjøter. Gråtoner nå.")
BX = lambda *a: [list(x) for x in a]
INH2 = ["hardness", "flammable", "tool"]
FURN = {"category": CAT_WOOD, "sound": "wood", "hardness": 1.5, "tool": "axe", "shape": "boxes", "shape_full": "base:oak_planks"}
# bord, benk, hylle: ett sett per treslag (#base:planks)
mv = {"tag": "#base:planks", "inherit": INH2}
blk("table", "Table", "Bord", material_variants=mv, textures={"all": "{material}"}, **FURN,
    boxes=BX((0, 0.8125, 0, 1, 1, 1), (0.0625, 0, 0.0625, 0.1875, 0.8125, 0.1875), (0.8125, 0, 0.0625, 0.9375, 0.8125, 0.1875),
             (0.0625, 0, 0.8125, 0.1875, 0.8125, 0.9375), (0.8125, 0, 0.8125, 0.9375, 0.8125, 0.9375)))
blk("bench", "Bench", "Benk", material_variants=mv, textures={"all": "{material}"}, **FURN,
    boxes=BX((0, 0.375, 0.2, 1, 0.5, 0.8), (0.0625, 0, 0.3, 0.1875, 0.375, 0.7), (0.8125, 0, 0.3, 0.9375, 0.375, 0.7)))
blk("shelf", "Shelf", "Hylle", material_variants=mv, textures={"all": "{material}"}, **FURN,
    boxes=BX((0, 0.4375, 0.25, 1, 0.5625, 1), (0, 0.25, 0.75, 0.125, 0.4375, 1), (0.875, 0.25, 0.75, 1, 0.4375, 1)))
rcp("table", type="shaped", station=WB, pattern=["PPP", "S S", "S S"], key={"P": "#base:planks", "S": "base:stick"}, result=S(M + "table"))
rcp("bench", type="shaped", station=WB, pattern=["PPP", "S S"], key={"P": "#base:planks", "S": "base:stick"}, result=S(M + "bench", 2))
rcp("shelf", type="shaped", station=WB, pattern=["PPP", "P P"], key={"P": "#base:planks"}, result=S(M + "shelf", 2))
# bokhylle, høyballe, stillas
blk("bookshelf", "Bookshelf", "Bokhylle", category=CAT_WOOD, sound="wood", hardness=1.5, tool="axe", flammable=30, tint="#9a7048",
    shape="cube", textures={"top": M + "workwood", "bottom": M + "workwood", "side": M + "books"})
rcp("bookshelf", type="shaped", station=WB, pattern=["PPP", "LLL", "PPP"], key={"P": "#base:planks", "L": "base:leather"}, result=S(M + "bookshelf"))
blk("hay_bale", "Hay bale", "Høyballe", category=CAT_WOOD, sound="grass", hardness=0.5, tool="axe", flammable=60, tint="#d6b84a",
    shape="cube", textures={"all": M + "hay"})
rcp("hay_bale", type="shaped", station=WB, pattern=["WWW", "WWW", "WWW"], key={"W": "base:wheat"}, result=S(M + "hay_bale"))
rcp("hay_bale_back", type="process", station=WB, ingredients=[S(M + "hay_bale")], result=S("base:wheat", 9))
blk("scaffolding", "Scaffolding", "Stillas", category=CAT_WOOD, sound="wood", hardness=0.5, tool="axe", flammable=20, tint="#b08a58",
    climb=True, transparent="cutout", shape="boxes", shape_full="base:oak_planks", textures={"all": M + "workwood"},
    boxes=BX((0, 0, 0, 0.125, 1, 0.125), (0.875, 0, 0, 1, 1, 0.125), (0, 0, 0.875, 0.125, 1, 1), (0.875, 0, 0.875, 1, 1, 1),
             (0, 0.875, 0, 1, 1, 1)))
rcp("scaffolding", type="shaped", station=WB, pattern=["SPS", "S S", "S S"], key={"S": "base:stick", "P": "#base:planks"}, result=S(M + "scaffolding", 6))
# jernrist, kjetting, stearin
blk("iron_bars", "Iron bars", "Jernrist", category=CAT_STONE, sound="stone", hardness=3, tool="pickaxe", tint="#7a7e86", transparent="cutout",
    textures={"all": M + "iron"}, connects={"to": ["self", "solid", "#nordic_building_blocks:walls"], "post": [0.4375, 0, 0.4375, 0.5625, 1, 0.5625],
                                         "arm": [0.4375, 0, 0, 0.5625, 1, 0.4375]})
rcp("iron_bars", type="shaped", station=WB, pattern=["III", "III"], key={"I": "base:iron_ingot"}, result=S(M + "iron_bars", 16))
blk("chain", "Chain", "Kjetting", category=CAT_STONE, sound="stone", hardness=3, tool="pickaxe", tint="#5f636b", transparent="cutout",
    shape="boxes", shape_full="base:stone", textures={"all": M + "iron"}, boxes=BX((0.4375, 0, 0.4375, 0.5625, 1, 0.5625)))
rcp("chain", type="shaped", station=WB, pattern=["I", "I"], key={"I": "base:iron_ingot"}, result=S(M + "chain", 3))
blk("candle", "Candle", "Stearinlys", category=CAT_WOOD, sound="wood", hardness=0.1, tool="axe", tint="#f2e8c0", light=10,
    shape="boxes", shape_full="base:oak_planks", textures={"all": M + "wax"}, boxes=BX((0.4375, 0, 0.4375, 0.5625, 0.375, 0.5625)))
# stenhoggerbenk, rokk (moduler for arbeidsbenken), lesepult
blk("stonecutter_bench", "Stonecutter's bench", "Stenhoggerbenk", category=CAT_STONE, sound="wood", hardness=2, tool="axe", tint="#a0a4aa",
    shape="boxes", shape_full="base:oak_planks", textures={"all": M + "workwood"},
    boxes=BX((0, 0.5, 0, 1, 0.75, 1), (0.0625, 0, 0.0625, 0.25, 0.5, 0.9375), (0.75, 0, 0.0625, 0.9375, 0.5, 0.9375), (0.3, 0.75, 0.3, 0.7, 0.8125, 0.7)))
rcp("stonecutter_bench", type="shaped", station=WB, pattern=["III", "PPP", "P P"], key={"I": "base:iron_ingot", "P": "#base:planks"}, result=S(M + "stonecutter_bench"))
blk("spinning_wheel", "Spinning wheel", "Rokk", category=CAT_WOOD, sound="wood", hardness=1.5, tool="axe", tint="#b89060",
    shape="boxes", shape_full="base:oak_planks", textures={"all": M + "workwood"},
    boxes=BX((0.1, 0, 0.1, 0.9, 0.0625, 0.9), (0.15, 0.0625, 0.4, 0.25, 0.6, 0.6), (0.75, 0.0625, 0.4, 0.85, 0.6, 0.6),
             (0.2, 0.55, 0.3, 0.8, 0.95, 0.7)))
rcp("spinning_wheel", type="shaped", station=WB, pattern=[" S ", "PSP", "P P"], key={"S": "base:stick", "P": "#base:planks"}, result=S(M + "spinning_wheel"))
blk("lectern", "Lectern", "Lesepult", category=CAT_WOOD, sound="wood", hardness=1.5, tool="axe", tint="#a58058",
    shape="boxes", shape_full="base:oak_planks", textures={"all": M + "workwood"},
    boxes=BX((0.2, 0, 0.2, 0.8, 0.0625, 0.8), (0.4, 0.0625, 0.4, 0.6, 0.8, 0.6), (0.1, 0.8, 0.2, 0.9, 0.875, 0.8), (0.1, 0.875, 0.2, 0.9, 1, 0.3)))
rcp("lectern", type="shaped", station=WB, pattern=["PPP", " S ", " P "], key={"S": "base:stick", "P": "#base:planks"}, result=S(M + "lectern"))
# stenhogging: 1 til 1 med benk i nærheten (modulen «stonecutting», se stations.json)
for sid in ("polished_stone", "polished_granite", "polished_slate", "polished_basalt", "granite_bricks", "basalt_bricks", "cut_sandstone", "slate_tiles"):
    src = {"polished_stone": "base:stone", "polished_granite": "base:granite", "polished_slate": "base:slate", "polished_basalt": "base:basalt",
           "granite_bricks": "base:granite", "basalt_bricks": "base:basalt", "cut_sandstone": "base:sandstone", "slate_tiles": "base:slate"}[sid]
    rcp("cut_" + sid, type="process", station=WB, needs=["stonecutting"], time=1, ingredients=[S(src)], result=S(M + sid))
rcp("cut_stone_bricks", type="process", station=WB, needs=["stonecutting"], time=1, ingredients=[S("base:stone")], result=S("base:stone_bricks"))

# ------------------------------------------------------------------ 792: senger, bannere og lykter
NEUTER = {"red": "Rødt", "orange": "Oransje", "yellow": "Gult", "lime": "Lime", "green": "Grønt", "cyan": "Turkis", "light_blue": "Lyseblått",
          "blue": "Blått", "purple": "Lilla", "magenta": "Magenta", "pink": "Rosa", "brown": "Brunt", "black": "Svart", "gray": "Grått",
          "light_gray": "Lysegrått", "white": "Hvitt"}
WOOD = {"transparent": "none", "textures": {"all": "base:planks_warm"}, "tint": "#ffffff"}
CLOTH = dict(category=CAT_COLOR, sound="grass", tool="axe", flammable=30, shape="boxes", shape_full="base:oak_planks")
for did, den, dnb, col in DYES:
    wool = M + "wool_" + did
    # to-delt seng med retning (som basens): madrassen i ullfargen, ramme i tre, hvit pute (boks 3, bare i hodeenden)
    blk("bed_" + did, den + " bed", dnb + " seng", category=CAT_COLOR, sound="wood", hardness=0.6, tool="axe", flammable=30,
        interact="bed", firm=True, bed={}, color=col, tint=col, textures={"all": M + "wool"},
        box_looks=[None, WOOD, {"transparent": "none", "tint": "#f2f2f2"}])
    rcp("bed_" + did, type="shaped", station=WB, pattern=["WWW", "PPP"], key={"W": wool, "P": "#base:planks"}, result=S(M + "bed_" + did))
    # banner: stående på stang, eller flatt mot veggen (baksiden mot nord, dreies etter spilleren)
    rod = {"transparent": "none", "textures": {"all": "base:planks_warm"}, "tint": "#ffffff"}
    blk("banner_" + did, den + " banner", NEUTER[did] + " banner", hardness=0.8, rotates=True, tint=col, textures={"all": M + "wool"},
        boxes=BX((0.46875, 0, 0.4375, 0.53125, 1, 0.5), (0.1875, 0.875, 0.5, 0.8125, 0.9375, 0.5625),
                 (0.1875, 0.375, 0.5, 0.8125, 0.875, 0.53125), (0.1875, 0.25, 0.5, 0.4375, 0.375, 0.53125), (0.5625, 0.25, 0.5, 0.8125, 0.375, 0.53125)),
        box_looks=[rod, rod, None, None, None], **CLOTH)
    blk("wall_banner_" + did, den + " wall banner", NEUTER[did] + " veggbanner", hardness=0.8, rotates=True, tint=col, textures={"all": M + "wool"},
        boxes=BX((0.0625, 0.875, 0, 0.9375, 0.9375, 0.125), (0.125, 0.25, 0.03125, 0.875, 0.875, 0.09375),
                 (0.125, 0.0625, 0.03125, 0.375, 0.25, 0.09375), (0.625, 0.0625, 0.03125, 0.875, 0.25, 0.09375)),
        box_looks=[rod, None, None, None], **CLOTH)
    rcp("banner_" + did, type="shaped", station=WB, pattern=["WWW", "WWW", " S "], key={"W": wool, "S": "base:stick"}, result=S(M + "banner_" + did))
    rcp("wall_banner_" + did, type="process", station=WB, ingredients=[S(M + "banner_" + did)], result=S(M + "wall_banner_" + did))
    rcp("banner_" + did + "_back", type="process", station=WB, ingredients=[S(M + "wall_banner_" + did)], result=S(M + "banner_" + did))

GLOW = {"transparent": "none", "textures": {"all": M + "wax"}, "tint": "#ffc45a"}
LAMP = dict(category=CAT_STONE, sound="stone", hardness=0.6, tool="pickaxe", tint="#4f535c", light=14, emissive=2,
            shape="boxes", shape_full="base:stone", textures={"all": M + "iron"})
blk("lantern", "Lantern", "Lykt", box_looks=[None, GLOW, None, None],
    boxes=BX((0.3125, 0, 0.3125, 0.6875, 0.0625, 0.6875), (0.34375, 0.0625, 0.34375, 0.65625, 0.375, 0.65625),
             (0.3125, 0.375, 0.3125, 0.6875, 0.4375, 0.6875), (0.4375, 0.4375, 0.4375, 0.5625, 0.5, 0.5625)), **LAMP)
blk("hanging_lantern", "Hanging lantern", "Hengende lykt", box_looks=[None, GLOW, None, None],
    boxes=BX((0.3125, 0.1875, 0.3125, 0.6875, 0.25, 0.6875), (0.34375, 0.25, 0.34375, 0.65625, 0.5625, 0.65625),
             (0.3125, 0.5625, 0.3125, 0.6875, 0.625, 0.6875), (0.46875, 0.625, 0.46875, 0.53125, 1, 0.53125)), **LAMP)
rcp("lantern", type="shaped", station=WB, pattern=["I", "T", "I"], key={"I": "base:iron_ingot", "T": "base:torch"}, result=S(M + "lantern", 2))
rcp("hanging_lantern", type="shaped", station=WB, pattern=["C", "L"], key={"C": M + "chain", "L": M + "lantern"}, result=S(M + "hanging_lantern"))

# ------------------------------------------------------------------ 857: lysblokker (ingen strøm eller signal)
CAT_LIGHT = M + "lights"
tr("itemcat.nordic_building_blocks.lights", "Nordic lights", "Nordiske lys")
cat_doc["categories"].append({"id": CAT_LIGHT, "icon": M + "lamp_glass_yellow", "order": 15, "_gen": 1})


def bright(col):  # lyset får full styrke i fargen; glasset er tett (gjennomsiktige flater gløder knapt). Svart blir fiolett «svartlys».
    if col == "#222222":
        return "#8a5cff"
    rgb = [int(col[i:i + 2], 16) for i in (1, 3, 5)]
    return "#%02x%02x%02x" % tuple(round(v * 255 / max(rgb)) for v in rgb)


pat("lamp_glass", "glass", "Lysende glass: tett (ingen gjennomsiktighet), nesten hvitt, lett kant og et glimt øverst til venstre. Gråtoner.")
for did, den, dnb, col in DYES:
    blk("lamp_glass_" + did, f"{den} glowing glass", f"{dnb} lysende glass", category=CAT_LIGHT, sound="glass", hardness=0.5, tool="pickaxe",
        tint="#5a3a9a" if col == "#222222" else col, shape="cube", textures={"all": M + "lamp_glass"}, light=14, light_color=bright(col), emissive=3)
    rcp("lamp_glass_" + did, type="process", station=WB, ingredients=[S(M + "glass_" + did, 4), S("base:torch")], result=S(M + "lamp_glass_" + did, 4))

# lyspanel: tynn plate mot veggen, i gulvet eller i taket (skrevet mot nordveggen, dreies av rotates/up_down)
FRAME = {"transparent": "none", "textures": {"all": M + "iron"}, "tint": "#8a8f99"}
for pid, en, nb, kelvin, tint in (("light_panel_warm", "Warm light panel", "Varmt lyspanel", 2700, "#ffdca8"),
                                  ("light_panel_white", "White light panel", "Hvitt lyspanel", 6500, "#f4f8ff")):
    blk(pid, en, nb, category=CAT_LIGHT, sound="glass", hardness=0.5, tool="pickaxe", tint=tint, light=14, light_temperature=kelvin, emissive=3,
        rotates=True, up_down=True, shape="boxes", shape_full="base:stone", textures={"all": M + "wax"},
        boxes=BX((0.0625, 0.0625, 0, 0.9375, 0.9375, 0.0625), (0, 0.9375, 0, 1, 1, 0.09375), (0, 0, 0, 1, 0.0625, 0.09375),
                 (0, 0.0625, 0, 0.0625, 0.9375, 0.09375), (0.9375, 0.0625, 0, 1, 0.9375, 0.09375)),
        box_looks=[None, FRAME, FRAME, FRAME, FRAME])
rcp("light_panel_warm", type="shaped", station=WB, pattern=["GGG", "ITI"], key={"G": "base:glass", "I": "base:iron_ingot", "T": "base:torch"},
    result=S(M + "light_panel_warm", 4))
rcp("light_panel_white", type="process", station=WB, ingredients=[S(M + "light_panel_warm")], result=S(M + "light_panel_white"))
rcp("light_panel_warm_back", type="process", station=WB, ingredients=[S(M + "light_panel_white")], result=S(M + "light_panel_warm"))

# lampe av tre og papir: rammen i treslaget, skjermen lys
pat("paper", "paper", "Lampepapir: lyst, jevnt papir med svake fibre. Gråtoner.")
PAPER = {"transparent": "none", "textures": {"all": M + "paper"}, "tint": "#ffe4b0"}
blk("paper_lamp", "Paper lamp", "Papirlampe", category=CAT_LIGHT, sound="wood", hardness=0.5, tool="axe", flammable=30, light=14,
    light_temperature=2400, emissive=2, material_variants={"tag": "#base:planks", "inherit": ["tool"]}, textures={"all": "{material}"},
    shape="boxes", shape_full="base:oak_planks",
    boxes=BX((0.1875, 0.0625, 0.1875, 0.8125, 0.875, 0.8125), (0.125, 0, 0.125, 0.875, 0.0625, 0.875), (0.125, 0.875, 0.125, 0.875, 0.9375, 0.875),
             (0.15625, 0.0625, 0.15625, 0.21875, 0.875, 0.21875), (0.78125, 0.0625, 0.15625, 0.84375, 0.875, 0.21875),
             (0.15625, 0.0625, 0.78125, 0.21875, 0.875, 0.84375), (0.78125, 0.0625, 0.78125, 0.84375, 0.875, 0.84375)),
    box_looks=[PAPER, None, None, None, None, None, None])
rcp("paper_lamp", type="shaped", station=WB, pattern=["PPP", "WTW", "PPP"], key={"P": "#base:planks", "W": "base:wool", "T": "base:torch"},
    result=S(M + "paper_lamp", 2))

# ------------------------------------------------------------------ 808: skilt, malerier og gjenstandsramme (signs.lua skriver på dem)
# Skrevet mot nordveggen med forsiden mot sør; rotates dreier dem. interact = "mod": klikket setter ingen blokk.
SHOW = dict(category=CAT_WOOD, sound="wood", tool="axe", flammable=20, rotates=True, interact="mod", transparent="cutout", shape="boxes",
            shape_full="base:oak_planks")
blk("sign", "Sign", "Skilt", hardness=1, material_variants={"tag": "#base:planks", "inherit": ["tool"]}, textures={"all": "{material}"},
    boxes=BX((0.4375, 0, 0.4375, 0.5625, 0.5, 0.5625), (0, 0.5, 0.4375, 1, 1, 0.5625)), **SHOW)
blk("wall_sign", "Wall sign", "Veggskilt", hardness=1, material_variants={"tag": "#base:planks", "inherit": ["tool"]},
    textures={"all": "{material}"}, boxes=BX((0, 0.25, 0, 1, 0.75, 0.125)), **SHOW)
for sid, en, nb, box in (("painting", "Painting", "Maleri", (0.0625, 0.0625, 0, 0.9375, 0.9375, 0.0625)),
                         ("large_painting", "Large painting", "Stort maleri", (0.0625, 0.0625, 0, 0.9375, 0.9375, 0.0625)),
                         ("item_frame", "Item frame", "Gjenstandsramme", (0.125, 0.125, 0, 0.875, 0.875, 0.0625))):
    blk(sid, en, nb, hardness=0.5, tint="#8a6a44", textures={"all": M + "workwood"}, boxes=BX(box), **SHOW)
rcp("sign", type="shaped", station=WB, pattern=["PPP", "PSP", " S "], key={"P": "#base:planks", "S": "base:stick"}, result=S(M + "sign", 3))
rcp("wall_sign", type="shaped", station=WB, pattern=["PPP", "PPP", "S S"], key={"P": "#base:planks", "S": "base:stick"}, result=S(M + "wall_sign", 3))
rcp("painting", type="shaped", station=WB, pattern=["SSS", "SWS", "SPS"], key={"S": "base:stick", "W": "base:wool", "P": "#base:planks"}, result=S(M + "painting"))
rcp("large_painting", type="shaped", station=WB, pattern=["PPP", "PWP", "PPP"], key={"P": "#base:planks", "W": "base:wool"},
    result=S(M + "large_painting"))
rcp("item_frame", type="shaped", station=WB, pattern=[" S ", "SPS", " S "], key={"S": "base:stick", "P": "#base:planks"}, result=S(M + "item_frame", 2))


def motif(n):
    """Maleriene: små egne pikselbilder med ramme (32x32). Tegnes bare hvis fila mangler, så ekte bilder får stå."""
    path = SRC / "textures" / f"painting_{n}.png"
    if path.exists():
        return
    from PIL import ImageDraw
    sky = ["#9cc8e8", "#f2a65a", "#0d1b3a", "#b8d4e8", "#7fb2d9", "#c9d6df"][n - 1]
    im = Image.new("RGB", (32, 32), sky)
    d = ImageDraw.Draw(im)
    if n == 1:  # fjord
        d.polygon([(0, 20), (9, 6), (18, 20)], fill="#5b6b7a"); d.polygon([(12, 20), (24, 9), (32, 20)], fill="#44525f")
        d.polygon([(7, 9), (9, 6), (11, 9)], fill="#ffffff"); d.rectangle([0, 20, 31, 31], fill="#2f6690")
    elif n == 2:  # solnedgang
        d.ellipse([10, 10, 22, 22], fill="#ffe08a"); d.rectangle([0, 19, 31, 31], fill="#6b3f69")
        for y in (21, 24, 27):
            d.line([(11, y), (21, y)], fill="#f2a65a")
    elif n == 3:  # nordlys
        for x in range(32):
            top = 5 + (x * 7 % 11) // 2
            d.line([(x, top), (x, top + 9)], fill="#3fd29a" if x % 3 else "#7be8c0")
        d.rectangle([0, 25, 31, 31], fill="#e8eef2")
    elif n == 4:  # langskip
        d.rectangle([0, 22, 31, 31], fill="#2f6690"); d.polygon([(5, 20), (27, 20), (23, 25), (9, 25)], fill="#5a3a20")
        d.line([(16, 5), (16, 20)], fill="#3a2614"); d.rectangle([9, 7, 23, 16], fill="#b8402a")
        for x in (12, 17, 22):
            d.line([(x, 7), (x, 16)], fill="#f0e6d2")
    elif n == 5:  # granskog
        d.rectangle([0, 25, 31, 31], fill="#4a6b3a")
        for x, h in ((5, 16), (13, 20), (21, 14), (27, 18)):
            d.polygon([(x - 5, 26), (x, 26 - h), (x + 5, 26)], fill="#1f4a32")
    else:  # runestein
        d.rectangle([0, 24, 31, 31], fill="#5d7a45"); d.polygon([(9, 27), (10, 9), (16, 5), (22, 9), (23, 27)], fill="#8a8f96")
        for x, y in ((13, 11), (13, 17), (18, 13), (18, 19)):
            d.line([(x, y), (x, y + 4)], fill="#a83a2a"); d.line([(x, y), (x + 2, y + 2)], fill="#a83a2a")
    d.rectangle([0, 0, 31, 31], outline="#4a3018", width=2)
    im.save(path)


for n in range(1, 7):
    motif(n)

# ------------------------------------------------------------------ skriv ut
blocks_doc["blocks"] += blocks
rec_doc["recipes"] += recipes
save("blocks.json", blocks_doc)
save("recipes.json", rec_doc)
save("categories.json", cat_doc)
for k, v in lang.items():
    save(f"lang/{k}.json", v)
tj = SRC / "tags.json"
old = json.loads(tj.read_text(encoding="utf-8")) if tj.exists() else {"tags": {}}
old["tags"].update(tags)
save("tags.json", old)
iph = SRC / "items.json"
old = json.loads(iph.read_text(encoding="utf-8")) if iph.exists() else {"items": []}
old["items"] = [i for i in old["items"] if not i.get("_gen")] + items
save("items.json", old)
def lua(v, ind=0):
    pad = "  " * ind
    if isinstance(v, dict):
        return "{\n" + "".join(f'{pad}  {k} = {lua(x, ind + 1)},\n' for k, x in v.items()) + pad + "}"
    if isinstance(v, list):
        return "{\n" + "".join(f"{pad}  {lua(x, ind + 1)},\n" for x in v) + pad + "}"
    return json.dumps(v, ensure_ascii=False)
(SRC / "dye_recipes.lua").write_text("-- Generert av tools/lag_data.py. Ikke rediger for hånd.\nreturn " + lua(dye_recipes) + "\n", encoding="utf-8")
(SRC.parent / "tools" / "teksturbehov.json").write_text(json.dumps([{"navn": n, "mappe": m, "beskrivelse": w} for n, m, w in need], ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print("blokker", len(blocks), "oppskrifter", len(recipes), "+", len(dye_recipes), "fargeoppskrifter", "teksturer", len(need))
