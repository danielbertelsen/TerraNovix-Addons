#!/usr/bin/env python3
"""Genererer data og plassholdertekstur for Nordic Farming (blocks/items/recipes/tags/stations/lang/textures).
Kjør: python3 tools/lag_data.py   (fra addons/nordic_farming). Resultatet i src/ sjekkes inn."""
import json, random
from pathlib import Path
from PIL import Image

SRC = Path(__file__).resolve().parent.parent / "src"
M = "nordic_farming:"
EN, NB = {}, {}
blocks, items, recipes = [], [], []
tags = {}


def tr(key, en, nb):
    EN[key], NB[key] = en, nb


# ---- grøder: id, en, nb, selv-planting?, frø-en, frø-nb, stadiefarger, sekunder per trinn, avling, kategori
CROPS = [
    # id        en            nb           seeds  colors(1,2,3)                       sec  yield food  crop_en  crop_nb
    ("potato",  "Potato",     "Potet",     False, ("#8fbf5a", "#6fa84a", "#5f9a42"), 220, (2, 4), 2),
    ("carrot",  "Carrot",     "Gulrot",    False, ("#8fcf5a", "#6fb84a", "#e88a2a"), 200, (2, 3), 2),
    ("turnip",  "Turnip",     "Nepe",      False, ("#9fcf6a", "#7fb85a", "#d8c8e0"), 180, (2, 3), 2),
    ("onion",   "Onion",      "Løk",       False, ("#8fcf6a", "#6fb85a", "#d8b060"), 200, (2, 3), 1),
    ("cabbage", "Cabbage",    "Kål",       True,  ("#8fcf7a", "#6fb86a", "#7fc86a"), 260, (1, 2), 2),
    ("pea",     "Pea",        "Erter",     True,  ("#8fd06a", "#6fc05a", "#5fb04a"), 200, (2, 4), 1),
    ("barley",  "Barley",     "Bygg",      True,  ("#9fcf5a", "#b8c85a", "#d8c05a"), 240, (1, 3), 0),
    ("rye",     "Rye",        "Rug",       True,  ("#8fbf5a", "#a8b85a", "#c8a850"), 250, (1, 3), 0),
    ("oats",    "Oats",       "Havre",     True,  ("#9fcf6a", "#b8cc6a", "#e0d078"), 230, (1, 3), 0),
    ("flax",    "Flax",       "Lin",       True,  ("#8fcf7a", "#7fc0b0", "#7f98d8"), 240, (1, 3), 0),
    ("woad",    "Woad",       "Vaid",      True,  ("#7fb86a", "#5f9a6a", "#4a7a8a"), 260, (1, 2), 0),
    ("madder",  "Madder",     "Krapp",     True,  ("#8fb86a", "#7fa05a", "#b8503a"), 280, (1, 2), 0),
    ("weld",    "Weld",       "Reseda",    True,  ("#9fcf6a", "#a8c85a", "#e0d048"), 240, (1, 2), 0),
]
CROP_FOOD = {"potato": 1, "carrot": 2, "turnip": 2, "onion": 1, "cabbage": 2, "pea": 1}
CROP_COLOR = {c[0]: c[4][2] for c in CROPS}
CROP_ITEM_NAME = {"oats": ("Oats", "Havre"), "pea": ("Peas", "Erter")}

for cid, en, nb, seeds, cols, sec, (ymin, ymax), _ in CROPS:
    ci = M + cid
    seed_item = (M + cid + "_seeds") if seeds else ci
    for n in (1, 2, 3):
        d = {"id": f"{ci}_{n}", "shape": "cross", "transparent": "cutout", "season": "crop", "sound": "crop",
             "placeable": False, "needs_below": ["base:farmland"], "hardness": 0.0, "color": cols[n - 1],
             "category": M + "farming", "textures": {"all": f"{ci}_{n}"}}
        if n < 3:
            d["drops"] = [{"item": seed_item, "chance": 0.5 if n == 1 else 0.7}]
        else:
            d["drops"] = [{"item": ci, "min": ymin, "max": ymax}] + ([{"item": seed_item, "min": 1, "max": 2}] if seeds else [{"item": ci, "chance": 0.5}])
        blocks.append(d)
        stage = ["Sprout", "Green", "Ripe"][n - 1]
        stage_nb = ["spire", "grønn", "moden"][n - 1]
        tr(f"block.nordic_farming.{cid}_{n}", f"{en} ({stage.lower()})", f"{nb} ({stage_nb})")
    nm = CROP_ITEM_NAME.get(cid, (en, nb))
    it = {"id": ci, "category": "food" if cid in CROP_FOOD else M + "farming", "color": CROP_COLOR[cid], "texture": ci, "stack": 64}
    if cid in CROP_FOOD:
        it["food"] = CROP_FOOD[cid]
    if not seeds:
        it["block"] = f"{ci}_1"
    items.append(it)
    tr(f"item.nordic_farming.{cid}", nm[0], nm[1])
    if seeds:
        items.append({"id": ci + "_seeds", "category": M + "farming", "color": "#c9b45a", "texture": ci + "_seeds", "stack": 64, "block": f"{ci}_1"})
        tr(f"item.nordic_farming.{cid}_seeds", f"{en} seeds", f"{nb}frø" if cid not in ("oats", "pea") else ("Oat seeds" if False else f"{nb}frø"))

# Ville planter (punkt 783): settes ut av generatoren i Nordic Biomes (src/wild_world.lua). Samme tekstur som moden åker.
WILD = [("onion", "Wild onion", "Villøk"), ("turnip", "Wild turnip", "Villnepe"), ("cabbage", "Wild cabbage", "Villkål"),
        ("pea", "Wild peas", "Villerter"), ("barley", "Wild barley", "Villbygg"), ("oats", "Wild oats", "Villhavre"),
        ("flax", "Wild flax", "Villin"), ("woad", "Wild woad", "Vill vaid"), ("madder", "Wild madder", "Vill krapp"),
        ("weld", "Wild weld", "Vill vau")]
for cid, en, nb in WILD:
    c = next(c for c in CROPS if c[0] == cid)
    drops = [{"item": M + cid, "min": 1, "max": 2}]
    if c[3]: drops.append({"item": M + cid + "_seeds", "min": 1, "max": 2})
    blocks.append({"id": M + "wild_" + cid, "shape": "cross", "transparent": "cutout", "sound": "grass", "placeable": False,
                   "hardness": 0.0, "color": c[4][2], "category": M + "farming", "textures": {"all": M + cid + "_3"}, "drops": drops})
    tr("block.nordic_farming.wild_" + cid, en, nb)

NAMES_FIX = {"item.nordic_farming.oats_seeds": ("Oat seeds", "Havrefrø"), "item.nordic_farming.pea_seeds": ("Pea seeds", "Erterfrø"),
             "item.nordic_farming.flax_seeds": ("Flax seeds", "Linfrø"), "item.nordic_farming.madder_seeds": ("Madder seeds", "Krappfrø"),
             "item.nordic_farming.weld_seeds": ("Weld seeds", "Resedafrø"), "item.nordic_farming.woad_seeds": ("Woad seeds", "Vaidfrø"),
             "item.nordic_farming.cabbage_seeds": ("Cabbage seeds", "Kålfrø"), "item.nordic_farming.barley_seeds": ("Barley seeds", "Byggfrø"),
             "item.nordic_farming.rye_seeds": ("Rye seeds", "Rugfrø")}
for k, (a, b) in NAMES_FIX.items():
    tr(k, a, b)

tags["nordic_farming:root_crops"] = [M + c for c in ("potato", "carrot", "turnip", "onion")]
tags["nordic_farming:grains"] = [M + "barley", M + "rye", M + "oats", "base:wheat"]
tags["nordic_farming:wild_seeds"] = [M + c + "_seeds" for c in ("barley", "rye", "oats", "flax", "pea", "cabbage")] + [M + "turnip", M + "onion"]

# ---- fisk
FISH = [("herring", "Herring", "Sild", 30), ("cod", "Cod", "Torsk", 25), ("salmon", "Salmon", "Laks", 12),
        ("trout", "Trout", "Ørret", 15), ("pike", "Pike", "Gjedde", 8), ("perch", "Perch", "Abbor", 10)]
FISH_COL = {"herring": "#9fb4c4", "cod": "#b8a47c", "salmon": "#e0825a", "trout": "#a89a6a", "pike": "#7f9a5a", "perch": "#a8a05a"}
tags["nordic_farming:raw_fish"] = []
tags["nordic_farming:cooked_fish"] = []
for fid, en, nb, _ in FISH:
    items.append({"id": M + fid, "category": "food", "food": 1, "color": FISH_COL[fid], "texture": M + fid, "stack": 16})
    items.append({"id": M + "cooked_" + fid, "category": "food", "food": 6, "color": "#c98b5a", "texture": M + "cooked_" + fid, "stack": 16})
    items.append({"id": M + "smoked_" + fid, "category": "food", "food": 7, "color": "#9a6a3a", "texture": M + "smoked_" + fid, "stack": 16})
    tr(f"item.nordic_farming.{fid}", f"Raw {en.lower()}", f"Rå {nb.lower()}")
    tr(f"item.nordic_farming.cooked_{fid}", f"Cooked {en.lower()}", f"Stekt {nb.lower()}")
    tr(f"item.nordic_farming.smoked_{fid}", f"Smoked {en.lower()}", f"Røkt {nb.lower()}")
    tags["nordic_farming:raw_fish"].append(M + fid)
    tags["nordic_farming:cooked_fish"] += [M + "cooked_" + fid, M + "smoked_" + fid]
    recipes.append({"id": M + "cook_" + fid, "type": "smelting", "input": M + fid, "time": 8, "result": {"item": M + "cooked_" + fid}})
    recipes.append({"id": M + "smoke_" + fid, "type": "process", "station": M + "smokehouse", "time": 20,
                    "ingredients": [M + fid, "#nordic_farming:smoking_wood"], "result": {"item": M + "smoked_" + fid}})

# ---- mat og mel
def item(id_, en, nb, **kw):
    d = {"id": M + id_, "category": kw.pop("category", M + "farming"), "texture": M + id_, "stack": kw.pop("stack", 64)}
    d.update(kw)
    items.append(d)
    tr(f"item.nordic_farming.{id_}", en, nb)

for g, en, nb in (("barley", "Barley", "bygg"), ("rye", "Rye", "rug"), ("oats", "Oat", "havre")):
    flour = "oat_flour" if g == "oats" else g + "_flour"
    item(flour, f"{en} flour", f"{nb.capitalize()}mel", color="#e4d8b8")
    recipes.append({"id": M + "mill_" + flour, "type": "process", "station": M + "quern", "time": 3,
                    "ingredients": [M + g], "result": {"item": M + flour, "count": 1}})
item("wheat_flour", "Wheat flour", "Hvetemel", color="#f0e8d0")
recipes.append({"id": M + "mill_wheat_flour", "type": "process", "station": M + "quern", "time": 3,
                "ingredients": ["base:wheat"], "result": {"item": M + "wheat_flour"}})
for d_, en, nb, fl, food in (("rye", "Rye bread", "Rugbrød", "rye_flour", 7), ("barley", "Barley bread", "Byggbrød", "barley_flour", 5),
                             ("wheat", "Wheat bread", "Hvetebrød", "wheat_flour", 6)):
    item(d_ + "_dough", en.replace("bread", "dough"), nb.replace("brød", "deig"), color="#e8d8b0")
    recipes.append({"id": M + d_ + "_dough", "type": "process", "ingredients": [{"item": M + fl, "count": 3}], "result": {"item": M + d_ + "_dough"}})
    item(d_ + "_bread", en, nb, category="food", food=food, color="#c98b4a")
    recipes.append({"id": M + "bake_" + d_ + "_bread", "type": "smelting", "input": M + d_ + "_dough", "time": 8, "result": {"item": M + d_ + "_bread"}})
item("baked_potato", "Baked potato", "Bakt potet", category="food", food=5, color="#d8a85a")
recipes.append({"id": M + "bake_potato", "type": "smelting", "input": M + "potato", "time": 8, "result": {"item": M + "baked_potato"}})
item("lefse", "Lefse", "Lefse", category="food", food=6, color="#e8dcc0")
recipes.append({"id": M + "lefse", "type": "smelting", "input": M + "lefse_dough", "time": 6, "result": {"item": M + "lefse"}})
item("lefse_dough", "Lefse dough", "Lefsedeig", color="#e8dcc0")
recipes.append({"id": M + "lefse_dough", "type": "process", "ingredients": [M + "potato", M + "potato", M + "wheat_flour"], "result": {"item": M + "lefse_dough", "count": 2}})
item("bowl", "Wooden bowl", "Trebolle", stack=16, color="#a8784a")
recipes.append({"id": M + "bowl", "type": "process", "station": "base:workbench", "ingredients": ["#base:planks"], "result": {"item": M + "bowl", "count": 2}})
for sid, en, nb, food, ing in (
    ("porridge", "Oat porridge", "Havregrøt", 6, [(M + "oat_flour", 2)]),
    ("vegetable_stew", "Vegetable stew", "Grønnsaksgryte", 9, [(M + "potato", 1), (M + "carrot", 1), (M + "turnip", 1), (M + "onion", 1)]),
    ("fish_soup", "Fish soup", "Fiskesuppe", 9, [("#nordic_farming:raw_fish", 1), (M + "potato", 1), (M + "onion", 1)]),
    ("cabbage_soup", "Cabbage soup", "Kålsuppe", 7, [(M + "cabbage", 1), (M + "potato", 1)]),
    ("pea_soup", "Pea soup", "Ertesuppe", 7, [(M + "pea", 2), (M + "onion", 1)]),
):
    item(sid, en, nb, category="food", food=food, stack=16, color="#c8a060", leftover=M + "bowl")
    recipes.append({"id": M + "cook_" + sid, "type": "process", "station": M + "kitchen", "time": 6,
                    "ingredients": [{"item": i, "count": c} for i, c in ing] + [M + "bowl"], "result": {"item": M + sid}})
item("smoked_meat", "Smoked meat", "Røkt kjøtt", category="food", food=10, color="#8a4a2a")
recipes.append({"id": M + "smoke_meat", "type": "process", "station": M + "smokehouse", "time": 20,
                "ingredients": ["base:raw_meat", "#nordic_farming:smoking_wood"], "result": {"item": M + "smoked_meat"}})

# ---- punkt 806: tørket mat (holder seg som niste: 64 i stabelen) og mjød
for did, en, nb, food, col in (("dried_fish", "Stockfish", "Tørrfisk", 5, "#c8b48a"), ("dried_meat", "Cured meat", "Spekekjøtt", 7, "#7a2e22"),
                               ("dried_apple", "Dried apple", "Tørket eple", 3, "#c8a050")):
    item(did, en, nb, category="food", food=food, color=col)
item("mead", "Mead", "Mjød", category="food", food=2, stack=16, color="#d89a28", leftover=M + "bowl")
for rid, out, inp, secs in (("dry_fish", "dried_fish", "#nordic_farming:raw_fish", 90), ("dry_meat", "dried_meat", "base:raw_meat", 120),
                            ("dry_apple", "dried_apple", "base:apple", 60)):
    recipes.append({"id": M + rid, "type": "process", "station": M + "drying_rack", "time": secs, "ingredients": [inp], "result": {"item": M + out}})
recipes.append({"id": M + "brew_mead", "type": "process", "station": M + "mead_barrel", "time": 300,
                "ingredients": [{"item": M + "honey", "count": 2}, M + "bowl"], "result": {"item": M + "mead"}})
# Varig virkning (src/meals.lua): ett måltid om gangen, mjøden kommer i tillegg.
EFFECTS = {"porridge": "porridge", "vegetable_stew": "stew", "fish_soup": "fish_soup", "cabbage_soup": "cabbage_soup",
           "pea_soup": "pea_soup", "mead": "mead"}

# ---- lin og fiskestang, hakke
item("linen_thread", "Linen thread", "Lintråd", color="#d8d0b0")
recipes.append({"id": M + "linen_thread", "type": "process", "ingredients": [{"item": M + "flax", "count": 2}], "result": {"item": M + "linen_thread"}})
item("fishing_rod", "Fishing rod", "Fiskestang", stack=1, category="tools", color="#a8784a", icon="generic")
recipes.append({"id": M + "fishing_rod", "type": "process", "station": "base:workbench",
                "ingredients": [{"item": "base:stick", "count": 3}, {"item": M + "linen_thread", "count": 2}], "result": {"item": M + "fishing_rod"}})
tr("tool.hoe", "Hoe", "Hakke")
tr("itemcat.nordic_farming.farming", "Nordic Farming", "Nordic Farming")

# ---- fargestoff
DYES = [("red", "Red", "Rød", "#b8402a"), ("orange", "Orange", "Oransje", "#e08030"), ("yellow", "Yellow", "Gul", "#e0c838"),
        ("lime", "Lime", "Lime", "#a8d048"), ("green", "Green", "Grønn", "#4a8a3a"), ("cyan", "Cyan", "Turkis", "#3a9aa0"),
        ("light_blue", "Light blue", "Lyseblå", "#7aaae0"), ("blue", "Blue", "Blå", "#3a5aa8"), ("purple", "Purple", "Lilla", "#7a3a98"),
        ("magenta", "Magenta", "Magenta", "#b83a98"), ("pink", "Pink", "Rosa", "#e898b0"), ("brown", "Brown", "Brun", "#7a5030"),
        ("black", "Black", "Svart", "#222222"), ("gray", "Gray", "Grå", "#6a6a6a"), ("light_gray", "Light gray", "Lysegrå", "#a8a8a8"),
        ("white", "White", "Hvit", "#f0f0f0")]
tags["nordic_farming:dyes"] = []
for did, en, nb, col in DYES:
    item("dye_" + did, f"{en} dye", f"{nb} fargestoff", color=col)
    tags["nordic_farming:dyes"].append(M + "dye_" + did)
D = lambda c: M + "dye_" + c
BASE_DYE = {"red": M + "madder", "yellow": M + "weld", "blue": M + "woad", "black": "base:coal", "white": M + "wheat_flour"}
for c, src in BASE_DYE.items():
    recipes.append({"id": M + "make_dye_" + c, "type": "process", "ingredients": [src], "result": {"item": D(c), "count": 2}})
MIX = {"orange": ("red", "yellow"), "green": ("yellow", "blue"), "lime": ("green", "white"), "cyan": ("blue", "green"),
       "light_blue": ("blue", "white"), "purple": ("red", "blue"), "pink": ("red", "white"), "magenta": ("purple", "pink"),
       "brown": ("red", "green"), "gray": ("black", "white"), "light_gray": ("gray", "white")}
for c, (a, b) in MIX.items():
    recipes.append({"id": M + "mix_dye_" + c, "type": "process", "ingredients": [D(a), D(b)], "result": {"item": D(c), "count": 2}})

# ---- bier: bikube, voks, honning. Selve kuba er en maskin (src/bees.lua).
FLOWERS = [M + c + "_" + str(n) for c in ("pea", "flax", "woad", "madder", "weld", "potato", "cabbage") for n in (2, 3)]
tags["nordic_farming:bee_flowers"] = FLOWERS + ["base:berry_bush_bloom"]  # Nordic Biomes sine blomster legges til i bees.lua
tags["nordic_farming:bee_flowers"] += [M + "wild_" + c for c in ("pea", "flax", "woad", "madder", "weld")]
item("bee_swarm", "Bee swarm", "Bisverm", stack=16, color="#d8a020")
item("honeycomb", "Honeycomb", "Vokskake", color="#e0a030")
item("honey", "Honey", "Honning", category="food", food=3, color="#e8a020")
item("beeswax", "Beeswax", "Bivoks", color="#e8d070")
tags["nordic_farming:beeswax"] = [M + "beeswax"]
item("honey_cake_dough", "Honey cake dough", "Honningkakedeig", color="#c89a58")
item("honey_cake", "Honey cake", "Honningkake", category="food", food=8, color="#a8642a")
blocks.append({"id": M + "beehive", "shape": "boxes", "shape_full": "base:oak_planks", "hardness": 1.5, "tool": "axe", "category": M + "farming",
               "sound": "wood", "color": "#c89a50", "flammable": 20, "burn": 5,
               "boxes": [[0.1, 0, 0.1, 0.22, 0.15, 0.22], [0.78, 0, 0.1, 0.9, 0.15, 0.22], [0.1, 0, 0.78, 0.22, 0.15, 0.9], [0.78, 0, 0.78, 0.9, 0.15, 0.9],
                         [0.08, 0.15, 0.08, 0.92, 0.85, 0.92], [0.02, 0.85, 0.02, 0.98, 0.97, 0.98]],
               "textures": {"side": M + "beehive_side", "top": M + "beehive_top", "bottom": M + "beehive_top"}})
tr("block.nordic_farming.beehive", "Beehive", "Bikube")
blocks.append({"id": M + "beeswax_candle", "shape": "boxes", "shape_full": "base:oak_planks", "hardness": 0.0, "category": M + "farming", "sound": "wood",
               "color": "#e8d070", "light": 12, "emissive": 1, "boxes": [[0.4, 0, 0.4, 0.6, 0.45, 0.6], [0.47, 0.45, 0.47, 0.53, 0.55, 0.53]],
               "textures": {"all": M + "beeswax_candle"}})
tr("block.nordic_farming.beeswax_candle", "Beeswax candle", "Bivokslys")
recipes += [
    {"id": M + "beehive", "type": "process", "station": "base:workbench", "ingredients": [{"item": "#base:planks", "count": 6}, {"item": M + "linen_thread", "count": 2}], "result": {"item": M + "beehive"}},
    {"id": M + "strain_honey", "type": "process", "station": M + "kitchen", "time": 8, "ingredients": [M + "honeycomb"], "result": {"item": M + "honey"}, "extra": {M + "beeswax": 1}},
    {"id": M + "honey_cake_dough", "type": "process", "ingredients": [{"item": M + "rye_flour", "count": 2}, M + "honey"], "result": {"item": M + "honey_cake_dough"}},
    {"id": M + "bake_honey_cake", "type": "smelting", "input": M + "honey_cake_dough", "time": 8, "result": {"item": M + "honey_cake"}},
    {"id": M + "beeswax_candle", "type": "process", "ingredients": [M + "beeswax", M + "linen_thread"], "result": {"item": M + "beeswax_candle", "count": 2}},
]

# En maskinbuffer ser ikke medlemmene basen selv har i merkelappene sine, bare det addoner la til (core), så basens tre står her.
tags["nordic_farming:smoking_wood"] = ["#base:logs", "#base:planks", "base:stick"] + [
    f"base:{t}_{k}" for t in ("oak", "spruce", "birch", "pine") for k in ("log", "planks")]

# ---- punkt 791: kompost, vevstol, kaker, innhøster og vanningsanlegg (src/farm.lua)
item("compost", "Compost", "Kompost", color="#4a3a22")
item("linen_cloth", "Linen cloth", "Linduk", color="#e8e0c4")
tags["nordic_farming:compostable"] = [M + c[0] for c in CROPS] + [M + c[0] + "_seeds" for c in CROPS if c[3]] + [
    "base:wheat", "base:wheat_seeds", "base:apple", "base:berries", "base:oak_leaves", "base:birch_leaves", "base:bush_leaves"]
recipes.append({"id": M + "make_compost", "type": "process", "station": M + "composter", "time": 30,
                "ingredients": [{"item": "#nordic_farming:compostable", "count": 4}], "result": {"item": M + "compost"}})
recipes.append({"id": M + "weave_linen", "type": "process", "station": M + "loom", "time": 8,
                "ingredients": [{"item": M + "linen_thread", "count": 3}], "result": {"item": M + "linen_cloth"}})
for cid, en, nb, col, ing in (("apple_cake", "Apple cake", "Eplekake", "#d89a48", [("base:apple", 2), (M + "honey", 1)]),
                              ("berry_cake", "Berry cake", "Bærkake", "#a8405a", [("base:berries", 3), ("base:egg", 1)]),
                              ("carrot_cake", "Carrot cake", "Gulrotkake", "#d8742a", [(M + "carrot", 2), ("base:egg", 1)])):
    item(cid + "_batter", en + " batter", nb.replace("kake", "kakerøre"), color="#e8d0a0")
    item(cid, en, nb, category="food", food=9, color=col)
    recipes.append({"id": M + cid + "_batter", "type": "process", "result": {"item": M + cid + "_batter"},
                    "ingredients": [{"item": M + "wheat_flour", "count": 2}] + [{"item": i, "count": c} for i, c in ing]})
    recipes.append({"id": M + "bake_" + cid, "type": "smelting", "input": M + cid + "_batter", "time": 10, "result": {"item": M + cid}})
for bid, en, nb, col, snd in (("harvester", "Harvester", "Innhøster", "#7a7a52", "wood"), ("sprinkler", "Sprinkler", "Vanningsanlegg", "#5a8aa0", "stone")):
    blocks.append({"id": M + bid, "shape": "cube", "hardness": 1.5, "tool": "axe" if snd == "wood" else "pickaxe", "category": M + "farming",
                   "sound": snd, "color": col, "textures": {"all": M + bid}})
    tr("block.nordic_farming." + bid, en, nb)
recipes += [
    {"id": M + "harvester", "type": "process", "station": "base:workbench", "ingredients": [{"item": "#base:planks", "count": 4}, {"item": "base:iron_ingot", "count": 3}, {"item": M + "linen_cloth", "count": 2}], "result": {"item": M + "harvester"}},
    {"id": M + "sprinkler", "type": "process", "station": "base:workbench", "ingredients": [{"item": "#base:building_stone", "count": 2}, {"item": "base:iron_ingot", "count": 2}, M + "linen_cloth"], "result": {"item": M + "sprinkler"}},
]

# ---- stasjoner (blokker): maskiner med eget vindu (src/machines.lua). Oppskriftene deres havner i data.lua, ikke i recipes.json.
STAT = [("quern", "Quern", "Håndkvern", "#8a8a84", "base:stone"),
        ("kitchen", "Kitchen hearth", "Kjøkkenkjel", "#3a3a3e", "base:iron_ingot"),
        ("smokehouse", "Smokehouse", "Røykeovn", "#6a4a32", "base:oak_planks"),
        ("composter", "Composter", "Kompostbinge", "#5a4426", "base:oak_planks"),
        ("loom", "Loom", "Vevstol", "#a8844a", "base:oak_planks"),
        ("drying_rack", "Drying rack", "Tørkestativ", "#b08a58", "base:oak_planks"),
        ("mead_barrel", "Mead barrel", "Mjødtønne", "#8a5a30", "base:oak_planks")]
for sid, en, nb, col, tex in STAT:
    blocks.append({"id": M + sid, "shape": "cube", "hardness": 2.0, "tool": "pickaxe" if tex in ("base:stone", "base:iron_ingot") else "axe", "category": M + "farming",
                   "sound": "stone" if tex in ("base:stone", "base:iron_ingot") else "wood", "color": col, "textures": {"all": f"{M}{sid}"}})
    tr(f"block.nordic_farming.{sid}", en, nb)
recipes += [
    {"id": M + "quern", "type": "process", "station": "base:workbench", "ingredients": [{"item": "#base:building_stone", "count": 4}, "base:stick"], "result": {"item": M + "quern"}},
    {"id": M + "kitchen", "type": "process", "station": "base:workbench", "ingredients": ["base:furnace", {"item": "base:iron_ingot", "count": 2}], "result": {"item": M + "kitchen"}},
    {"id": M + "smokehouse", "type": "process", "station": "base:workbench", "ingredients": [{"item": "#base:planks", "count": 6}, "base:furnace"], "result": {"item": M + "smokehouse"}},
    {"id": M + "composter", "type": "process", "station": "base:workbench", "ingredients": [{"item": "#base:planks", "count": 6}], "result": {"item": M + "composter"}},
    {"id": M + "loom", "type": "process", "station": "base:workbench", "ingredients": [{"item": "#base:planks", "count": 4}, {"item": "base:stick", "count": 4}], "result": {"item": M + "loom"}},
]

RACK = next(b for b in blocks if b["id"] == M + "drying_rack")  # et åpent stativ, ikke en kloss
RACK.update({"shape": "boxes", "shape_full": "base:oak_planks", "boxes": [[0.05, 0, 0.45, 0.15, 0.95, 0.55], [0.85, 0, 0.45, 0.95, 0.95, 0.55],
             [0.0, 0.85, 0.42, 1.0, 0.95, 0.58], [0.15, 0.45, 0.47, 0.85, 0.52, 0.53], [0.25, 0.52, 0.47, 0.35, 0.85, 0.53],
             [0.45, 0.52, 0.47, 0.55, 0.85, 0.53], [0.65, 0.52, 0.47, 0.75, 0.85, 0.53]]})
recipes += [
    {"id": M + "drying_rack", "type": "shaped", "station": "base:workbench", "result": {"item": M + "drying_rack"},
     "pattern": ["AAA", "B B"], "key": {"A": "base:stick", "B": "#base:planks"}},
    {"id": M + "mead_barrel", "type": "shaped", "station": "base:workbench", "result": {"item": M + "mead_barrel"},
     "pattern": ["ABA", "A A", "ABA"], "key": {"A": "#base:planks", "B": "base:iron_ingot"}},
]

STATION_IDS = {M + s[0] for s in STAT}
machine_recipes = [r for r in recipes if r.get("station") in STATION_IDS]
recipes = [r for r in recipes if r.get("station") not in STATION_IDS]

# ---- skrivning
(SRC / "blocks.json").write_text(json.dumps({"blocks": blocks}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
(SRC / "items.json").write_text(json.dumps({
    "items": items,
    "tool_types": {"hoe": {"block_tool": "shovel", "attack": 2, "pattern": ["MM", " S", " S"]}}}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
(SRC / "crops.json").write_text(json.dumps({"crops": [  # motoren lar dem vokse (docs/Dyrking.md i TerraNovix)
    {"stages": [f"{M}{c[0]}_{n}" for n in (1, 2, 3)], "seconds": c[5], "soil": "base:farmland", "rain": 1.3, "stop_seasons": ["winter"]}
    for c in CROPS]}, indent=2) + "\n", encoding="utf-8")
# Rutenettet (punkt 889): tools/rutenett.json har det som skiller seg fra tabellen over (type, mønster, antall). null fjerner et felt.
GRID = json.loads((Path(__file__).parent / "rutenett.json").read_text(encoding="utf-8"))
for _r in recipes:
    _r.update(GRID.get(_r["id"], {}))
    for _k in [k for k in _r if _r[k] is None]: del _r[_k]
(SRC / "recipes.json").write_text(json.dumps({"recipes": recipes}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
(SRC / "tags.json").write_text(json.dumps({"tags": tags}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
(SRC / "categories.json").write_text(json.dumps({"categories": [{"id": M + "farming", "icon": M + "potato", "order": 77}]}, indent=2) + "\n", encoding="utf-8")
EN.update(json.loads((SRC.parent / "tools" / "lang_extra_en.json").read_text(encoding="utf-8")))
NB.update(json.loads((SRC.parent / "tools" / "lang_extra_nb.json").read_text(encoding="utf-8")))
(SRC / "lang" / "en.json").write_text(json.dumps({"strings": EN}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
(SRC / "lang" / "nb.json").write_text(json.dumps({"strings": NB}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
lua = "-- Generert av tools/lag_data.py. Ikke rediger for hånd.\nreturn {\n  crops = {\n"
for c in CROPS:
    lua += '    { id = "%s", seed = "%s", min = %d, max = %d },\n' % (c[0], M + c[0] + ("_seeds" if c[3] else ""), c[6][0], c[6][1])
lua += "  },\n  fish = {\n"
for f in FISH:
    lua += '    { id = "%s", weight = %d },\n' % (f[0], f[3])
lua += "  },\n  wild = {\n"
for w in tags["nordic_farming:wild_seeds"]:
    lua += '    "%s",\n' % w
lua += "  },\n  food = {\n"
for i in items:
    if "food" in i:
        name = i["id"].split(":")[1]
        extra = ', leftover = "%s"' % i["leftover"] if "leftover" in i else ""
        extra += ', effect = "%s"' % EFFECTS[name] if name in EFFECTS else ""
        extra += ", drink = true" if name == "mead" else ""  # ikke mat for innbyggerne (src/registers.lua)
        lua += '    { id = "%s", food = %d%s },\n' % (i["id"], i["food"], extra)
lua += "  },\n  recipes = {\n"
for r in machine_recipes:
    ing = [(i, 1) if isinstance(i, str) else (i["item"], i["count"]) for i in r["ingredients"]]
    out = {r["result"]["item"]: r["result"].get("count", 1), **r.get("extra", {})}
    lua += '    { id = "%s", station = "%s", item = "%s", time = %d, inputs = { %s }, outputs = { %s } },\n' % (
        r["id"].split(":")[1], r["station"].split(":")[1], r["result"]["item"], r["time"],
        ", ".join('{ "%s", %d }' % i for i in ing), ", ".join('["%s"] = %d' % o for o in out.items()))
lua += "  },\n}\n"
(SRC / "data.lua").write_text(lua, encoding="utf-8")

# ---- tekstur (16x16 plassholdere, tegnet i kode)
rng = random.Random(7)
def hexrgb(h):
    h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def save(sub, name, im):
    p = SRC / "textures" / "nordic_farming" / sub / (name + ".png")
    if not p.exists(): im.save(p)  # ferdige teksturer skrives ikke over
def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)
for cid, en, nb, seeds, cols, sec, _y, _ in CROPS:
    for n in (1, 2, 3):
        im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); px = im.load()
        base = hexrgb(cols[n - 1]); stems = hexrgb(cols[1])
        h = (4, 8, 13)[n - 1]
        for x in (3, 7, 11, 14):
            hh = h - rng.randint(0, 2)
            for y in range(16 - hh, 16):
                px[x, y] = shade(stems, 0.8 + 0.2 * rng.random()) + (255,)
            px[x, 16 - hh] = base + (255,)
            if n == 3:
                for dy in range(0, 3):
                    px[x, 16 - hh + dy] = base + (255,)
                    if x + 1 < 16: px[x + 1, 16 - hh + dy + 1] = shade(base, 0.85) + (255,)
        save("plants", f"{cid}_{n}", im)
    # item
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); px = im.load()
    col = hexrgb(CROP_COLOR[cid])
    for y in range(5, 12):
        for x in range(4, 12):
            if (x - 7.5) ** 2 / 14 + (y - 8) ** 2 / 9 < 1: px[x, y] = shade(col, 0.85 + 0.3 * rng.random()) + (255,)
    save("items", cid, im)
    if seeds:
        im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); px = im.load()
        for _ in range(9):
            x, y = rng.randint(3, 12), rng.randint(5, 12); px[x, y] = shade(hexrgb("#c9b45a"), 0.8 + 0.3 * rng.random()) + (255,)
        save("items", cid + "_seeds", im)
def blob(name, col, shape="round"):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); px = im.load(); c = hexrgb(col)
    for y in range(16):
        for x in range(16):
            if shape == "round" and (x - 7.5) ** 2 + (y - 7.5) ** 2 < 30: px[x, y] = shade(c, 0.85 + 0.3 * rng.random()) + (255,)
            if shape == "fish" and ((x - 7.5) ** 2 / 30 + (y - 7.5) ** 2 / 8 < 1 or (x > 11 and abs(y - 7.5) < (x - 10))): px[x, y] = shade(c, 0.85 + 0.3 * rng.random()) + (255,)
            if shape == "bowl" and y > 7 and (x - 7.5) ** 2 / 36 + (y - 8) ** 2 / 25 < 1: px[x, y] = shade(c, 0.85 + 0.3 * rng.random()) + (255,)
    save("items", name, im)
for it_ in items:
    n = it_["id"].split(":")[1]
    if (SRC / "textures" / "nordic_farming" / "items" / (n + ".png")).exists(): continue
    if n in ("fishing_rod", "linen_thread") or "bowl" in n or n.startswith(("dye_", )):
        blob(n, it_["color"], "bowl" if n == "bowl" else "round"); continue
    if any(n == f[0] or n.endswith("_" + f[0]) for f in FISH):
        blob(n, it_["color"], "fish"); continue
    blob(n, it_.get("color", "#c8a060"), "round")
for sid, en, nb, col, tex in STAT + [("harvester", "", "", "#7a7a52", ""), ("sprinkler", "", "", "#5a8aa0", "")]:
    if (SRC / "textures" / "nordic_farming" / "blocks" / (sid + ".png")).exists(): continue
    im = Image.new("RGBA", (16, 16), hexrgb(col) + (255,)); px = im.load()
    for y in range(16):
        for x in range(16):
            px[x, y] = shade(hexrgb(col), 0.8 + 0.3 * rng.random()) + (255,)
    save("blocks", sid, im)


def paint(sub, name, rows, colors):
    """16x16 av tekstrader; hvert tegn er en farge i `colors`, mellomrom er gjennomsiktig."""
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); px = im.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != " ":
                px[x, y] = shade(hexrgb(colors[ch]), 0.92 + 0.16 * rng.random()) + (255,)
    save(sub, name, im)


WOOD = {"p": "#c89a50", "d": "#8a6230", "l": "#dcb468", "k": "#1c120a", "y": "#f0b828"}
paint("blocks", "beehive_side", ["d" * 16] + ["l" * 16, "p" * 16, "p" * 16, "p" * 16, "d" * 16] + ["l" * 16, "p" * 16, "p" * 16, "p" * 16, "d" * 16]
      + ["l" * 16, "pppppkkkkkkppppp", "pppppkkykkkppppp", "p" * 16, "d" * 16], WOOD)
paint("blocks", "beehive_top", ["d" * 16] + (["d" + "l" * 14 + "d"] + ["d" + "p" * 14 + "d"] * 3 + ["d" * 16]) * 3, WOOD)
paint("blocks", "beeswax_candle", ["y" * 16] * 7 + ["w" * 16] * 9, {"y": "#ffe9a0", "w": "#e8d070"})
BEE = {"y": "#f0b828", "k": "#2a1a10", "w": "#dfe8f0"}
paint("", "bee", [""] * 5 + ["     ww ww", "      www", "    kykykyk", "   kykykykyk", "    kykykyk"], BEE)
paint("items", "bee_swarm", ["", "     ww", "    kyky   ww", "     ky   ykyk", "  ww        ky", " kyky  ww", "  ky  kykyk", "      ykyky", "   ww  kyk  ww", "  kyky     kyky", "   ky   ww  ky", "       kyky", "        ky"], BEE)
COMB = {"o": "#f0b030", "d": "#a86a18", "h": "#ffd870"}
paint("items", "honeycomb", ["", "", "   ddd  ddd", "  dhoo ddhood", "  dooo ddoood", "  dooo ddoood", " ddddddddddddd", " hood dhood dho", " oood doood doo", " oood doood doo", "  ddddddddddd", "  dhoo ddhood", "  dooo ddoood", "   ddd  ddd"], COMB)
JAR = {"b": "#8a5a30", "l": "#a8784a", "h": "#f0a820", "s": "#ffd870"}
paint("items", "honey", ["", "", "    hhhhhhhh", "   hsshhhhhhh", "   llllllllll", "    bhbbbhbb", "   bbhbbbhbbb", "   bbbbbbhbbb", "   bblbbbbbbb", "   bblbbbbbbb", "   bblbbbbbbb", "   bbbbbbbbbb", "    bbbbbbbb", "     bbbbbb"], JAR)
paint("items", "beeswax", ["", "", "", "", "    hhhhhhhh", "   hhhhhhhhww", "  hhhhhhhhwww", "  wwwwwwwwwww", "  wwwwwwwwwww", "  wwwwwwwwwd", "  dddddddddd"], {"h": "#f4e494", "w": "#e8d070", "d": "#b89a40"})
paint("items", "honey_cake", ["", "", "", "     cccccc", "   cchhcchhcc", "  chhcccccchhc", "  cccccccccccc", "  dccccccccccd", "  dddddddddddd", "   dddddddddd"], {"c": "#b8743a", "h": "#f0b030", "d": "#8a4e22"})
print("ok", len(blocks), "blokker", len(items), "gjenstander", len(recipes), "oppskrifter")
