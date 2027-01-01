#!/usr/bin/env python3
"""Generates blocks.json, items.json, recipes.json, categories.json, lang/*.json, the curtain model and placeholder textures for Nordic Bifrost.
Run from anywhere: python3 addons/nordic_bifrost/tools/lag_data.py. Edit the tables here and in tekster.py, not the JSON."""
import json, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1] / "nordic_logistics" / "tools")]
import lag_teksturer
from lag_modeller import Modell
from tekster import TEXTS
SRC, MOD = HERE.parent / "src", "nordic_bifrost"
CAT, NM = f"{MOD}:bifrost", "nordic_machines:"

def t(**faces): return {k: f"{MOD}:{v}" for k, v in faces.items()}
def cube(name, **extra): return {"shape": "cube", "textures": t(all=name), **extra}
MINE = {"interact": "mod"} # the click opens a window of ours
CABLE = {"sides": 6, "to": ["self", "grid"], "post": [0.38, 0.38, 0.38, 0.62, 0.62, 0.62], "arm": [0.4, 0.4, 0.0, 0.6, 0.6, 0.5]}

# id, fields, English, Norwegian, colour on the map
BLOCKS = [
    ("panel", cube("panel"), "Hall Panel", "Hallpanel", "#d5dbe0"),
    ("floor_tile", cube("floor_tile"), "Hall Floor", "Hallgulv", "#a3adb6"),
    ("ceiling_lamp", cube("ceiling_lamp", light=15, light_temperature=6200, light_strength=1.875, emissive=3), "Hall Lamp", "Hallampe", "#f6fbff"),
    ("hall_glass", cube("hall_glass", transparent="blend", sound="glass"), "Hall Glass", "Hallglass", "#aad7eb"),
    # walk-through: nothing to bump into, and the hall is still closed
    ("strip_curtain", {"shape": "model", "model": "strip_curtain", "rotates": True, "collision": [], "hit": [[0, 0, 0.42, 1, 1, 0.58]],
                       "textures": t(all="strip_curtain")}, "Strip Curtain", "Stripeforheng", "#bee1eb"),
    ("data_cable", {"shape": "boxes", "connects": CABLE, "textures": t(all="data_cable")}, "Data Cable", "Datakabel", "#1aa37c"),
    ("hall_controller", cube("hall_controller", **MINE), "Data Hall Controller", "Styring for datahall", "#2c343d"),
    ("power_inlet", cube("power_inlet"), "Hall Power Inlet", "Strøminntak for hall", "#454f59"),
    ("power_inlet_hv", cube("power_inlet_hv"), "Hall Power Inlet 22 kV", "Strøminntak for hall 22 kV", "#8a7a3a"),
    ("disk_rack", {"shape": "cube", "rotates": True, "light": 3, "emissive": 1, "textures": t(front="disk_rack_front", all="rack_side"), **MINE}, "Disk Rack", "Diskskap", "#171c22"),
    ("compute_rack", {"shape": "cube", "rotates": True, "light": 3, "emissive": 1, "textures": t(front="compute_rack_front", all="rack_side"), **MINE}, "Compute Rack", "Regneskap", "#171c22"),
    ("assembler", {"shape": "cube", "textures": t(top="assembler_top", all="assembler"), **MINE}, "Assembler", "Monteringsenhet", "#2c343d"),
    ("terminal", {"shape": "cube", "rotates": True, "light": 5, "emissive": 1, "textures": t(front="terminal_front", all="steel"), **MINE}, "Data Terminal", "Dataterminal", "#1f5a6b"),
    ("access_point", cube("access_point"), "Access Point", "Tilgangspunkt", "#d5dbe0"),
    ("goods_hatch", cube("goods_hatch", **MINE), "Goods Hatch", "Vareluke", "#3b4651"),
    ("importer", cube("importer", **MINE), "Importer", "Inntaksport", "#48e0b4"),
    ("exporter", cube("exporter", **MINE), "Exporter", "Uttaksport", "#ffb648"),
    ("pipe_dock", cube("pipe_dock"), "Pipe Dock", "Rørkobling", "#8fa2b0"),
]
ITEMS = [(f"disk_{n}", f"Disk {r} ({s})", f"Disk {r} ({s})", 16) for n, r, s in ((1, "I", "4k"), (2, "II", "16k"), (3, "III", "64k"), (4, "IV", "256k"))] + \
        [(f"processor_{n}", f"Processor {r}", f"Prosessor {r}", 16) for n, r in ((1, "I"), (2, "II"), (3, "III"), (4, "IV"))] + \
        [("recipe_card", "Recipe Card", "Oppskriftskort", 64), ("tablet", "Bifrost Tablet", "Bifrost-nettbrett", 1)]

# result -> (count, { ingredient: count }). Without a mod in front: nordic_machines. Tier 3 and 4 are replaced in recipes.lua with Nordic Ores.
RECIPES = {
    "panel": (8, {"plate_iron": 4, "plate_steel": 1}),
    "floor_tile": (8, {"plate_iron": 4, "bolts": 1}),
    "ceiling_lamp": (2, {f"{MOD}:panel": 2, "base:glass": 1, "wire_copper": 2}),
    "hall_glass": (4, {"base:glass": 4, "plate_iron": 1}),
    "strip_curtain": (2, {"base:glass": 1, "base:leather": 1, "rod_iron": 1}),
    "data_cable": (6, {"wire_copper": 4, "wire_gold": 2}),
    "hall_controller": (1, {f"{MOD}:panel": 1, "circuit_board_t2": 2, "base:glass": 1}),
    "power_inlet": (1, {f"{MOD}:panel": 1, "coil_copper": 1, "wire_copper": 4}),
    "power_inlet_hv": (1, {f"{MOD}:power_inlet": 1, "coil_copper": 4, "wire_gold": 4, "plate_steel": 2}),
    "disk_rack": (1, {"plate_steel": 4, "circuit_board_t1": 2, "wire_copper": 4}),
    "compute_rack": (1, {"plate_steel": 4, "circuit_board_t2": 1, "cooling_fan": 2}),
    "assembler": (1, {"plate_steel": 2, "circuit_board_t2": 1, "gear_iron": 2, "base:crafting_table": 1}),
    "terminal": (1, {f"{MOD}:panel": 1, "circuit_board_t2": 1, "base:glass": 1}),
    "access_point": (1, {f"{MOD}:panel": 1, "circuit_board_t2": 1, "coil_copper": 1}),
    "goods_hatch": (1, {f"{MOD}:panel": 1, "circuit_board_t1": 1, "base:chest": 1}),
    "importer": (1, {"plate_iron": 2, "circuit_board_t1": 1, "pipe_segment": 2}),
    "exporter": (1, {"plate_iron": 2, "circuit_board_t1": 1, "pipe_segment": 2, "gear_iron": 1}),
    "pipe_dock": (1, {"plate_iron": 2, "pipe_segment": 4}),
    "disk_1": (1, {"circuit_board_t1": 2, "plate_iron": 1, "wire_gold": 2}),
    "disk_2": (1, {f"{MOD}:disk_1": 2, "circuit_board_t2": 1, "wire_gold": 4}),
    "disk_3": (1, {f"{MOD}:disk_2": 2, "circuit_board_t2": 3, "base:diamond": 1, "base:gold_ingot": 2}),
    "disk_4": (1, {f"{MOD}:disk_3": 2, "circuit_board_t2": 6, "base:diamond": 4, "base:gold_ingot": 6}),
    "processor_1": (1, {"circuit_board_t2": 1, "vacuum_tube": 2, "plate_copper": 2}),
    "processor_2": (1, {f"{MOD}:processor_1": 2, "circuit_board_t2": 1, "cooling_fan": 1}),
    "processor_3": (1, {f"{MOD}:processor_2": 2, "circuit_board_t2": 3, "base:diamond": 2, "cooling_fan": 2}),
    "processor_4": (1, {f"{MOD}:processor_3": 2, "circuit_board_t2": 6, "base:diamond": 6, "base:gold_ingot": 6}),
    "recipe_card": (4, {"circuit_board_t1": 1, "plate_iron": 1}),
    "tablet": (1, {"circuit_board_t2": 2, "base:glass": 1, "plate_steel": 1, f"{MOD}:access_point": 1}),
}

def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

def main():
    lang = [{f"itemcat.{MOD}.bifrost": "Nordic Bifrost"} for _ in range(2)]
    def name(kind, i, *texts):
        for d, text in zip(lang, texts): d[f"{kind}.{MOD}.{i}"] = text
    blocks = []
    for i, fields, en, nb, color in BLOCKS:
        blocks.append({"id": f"{MOD}:{i}", "hardness": 1.5, "tool": "pickaxe", "tier": 0, "category": CAT, "sound": "metal", "color": color, **fields})
        name("block", i, en, nb)
    items = []
    for i, en, nb, stack in ITEMS:
        items.append({"id": f"{MOD}:{i}", "category": CAT, "texture": f"{MOD}:{i}", "stack": stack})
        name("item", i, en, nb)
    recipes = [{"id": f"{MOD}:{i}", "type": "process", "station": "base:workbench",
                "ingredients": [{"item": k if ":" in k else NM + k, "count": c} for k, c in parts.items()],
                "result": {"item": f"{MOD}:{i}", "count": n}} for i, (n, parts) in RECIPES.items()]
    write(SRC / "blocks.json", {"blocks": blocks})
    write(SRC / "items.json", {"items": items})
    # Rutenettet (punkt 889): tools/rutenett.json har det som skiller seg fra tabellen over (type, mønster, antall). null fjerner et felt.
    GRID = json.loads((Path(__file__).parent / "rutenett.json").read_text(encoding="utf-8"))
    for _r in recipes:
        _r.update(GRID.get(_r["id"], {}))
        for _k in [k for k in _r if _r[k] is None]: del _r[_k]
    write(SRC / "recipes.json", {"recipes": recipes})
    write(SRC / "categories.json", {"categories": [{"id": CAT, "icon": f"{MOD}:disk_rack", "order": 78}]})
    for k, texts in TEXTS.items():
        for d, text in zip(lang, texts): d[f"{MOD}.{k}"] = text
    for d, l in zip(lang, ("en", "nb")): write(SRC / "lang" / f"{l}.json", {"strings": d})
    m = Modell("strip_curtain")
    for k in range(6): m.boks(k / 6 + 0.015, 0, 0.47 + 0.03 * (k % 2), (k + 1) / 6 - 0.015, 1, 0.49 + 0.03 * (k % 2), mat="all", farge="#bee1eb")
    m.skriv(SRC / "models" / "strip_curtain.glb")
    lag_teksturer.write(SRC / "textures" / MOD)

main()
