#!/usr/bin/env python3
"""Lager blocks.json, items.json, recipes.json, categories.json, språkfilene og plassholderteksturer (bare de som mangler) for
Nordic Oil fra tabellene under. Kjør: python3 addons/nordic_oil/tools/lag_data.py"""
import json
from pathlib import Path

from PIL import Image, ImageDraw

SRC = Path(__file__).resolve().parent.parent / "src"
M = "nordic_machines:"
P = "nordic_oil:"
CAT = P + "oil"

STEEL, DARK, RUST, TOWER, ENGINE = (112, 116, 122), (44, 44, 48), (126, 82, 56), (168, 170, 174), (74, 96, 84)
# id: (bokmål, engelsk, farge, merke, ingredienser, antall, ekstra felt)
BLOCKS = {
    "derrick_frame": ("Borerigg-stål", "Derrick steel", RUST, "frame", [("#base:building_stone", 2), ("base:iron_ingot", 2)], 8, {"transparent": "cutout"}),
    "oil_hatch": ("Oljeluke", "Oil hatch", RUST, "drop", [(P + "derrick_frame", 1), (M + "valve", 1)], 1, {"interact": "mod"}),
    "shaft_inlet": ("Akselinntak til oljepumpe", "Oil well shaft inlet", STEEL, "shaft", [(P + "derrick_frame", 1), (M + "gear_iron", 2)], 1, {}),
    "well_pipe": ("Oljerør", "Well pipe", STEEL, "pipe", None, 1, {"placeable": False, "inventory": "none", "drops": []}),
    "pumpjack_controller": ("Nikkepumpe", "Pumpjack", DARK, "pump", [(P + "derrick_frame", 1), (M + "pump_impeller", 1), (M + "gear_iron", 2)], 1, {"interact": "mod"}),
    "rig_small_controller": ("Liten borerigg", "Small drilling rig", DARK, "one", [(P + "derrick_frame", 2), (M + "gear_steel", 2), (M + "pump_impeller", 1)], 1, {"interact": "mod"}),
    "rig_large_controller": ("Stor borerigg", "Large drilling rig", DARK, "two", [(P + "rig_small_controller", 1), (M + "gear_steel", 4), (M + "plate_steel", 6), (M + "bearing", 4)], 1, {"interact": "mod"}),
    "pump_head": ("Pumpehode", "Pump head", STEEL, "head", [(P + "derrick_frame", 1), (M + "pipe_segment", 2)], 1, {}),
    "drill_head": ("Borehode (olje)", "Oil drill head", STEEL, "head", [(P + "derrick_frame", 1), (M + "drill_bit_steel", 1)], 1, {}),
    "refinery_controller": ("Raffineri", "Refinery", DARK, "flame", [(P + "refinery_casing", 1), (M + "heating_element", 2), (M + "pressure_gauge", 1)], 1, {"interact": "mod"}),
    "refinery_casing": ("Raffinerivegg", "Refinery casing", RUST, "frame", [("base:iron_ingot", 3), ("#base:building_stone", 3)], 8, {}),
    "tower_casing": ("Tårnvegg", "Tower casing", TOWER, "band", [("base:iron_ingot", 4), (M + "pipe_segment", 1)], 8, {}),
    "crude_hatch": ("Råoljeluke", "Crude oil hatch", (30, 26, 22), "drop", [(P + "refinery_casing", 1), (M + "valve", 1)], 1, {"interact": "mod"}),
    "heavy_hatch": ("Tungoljeluke", "Heavy oil hatch", (74, 46, 26), "drop", [(P + "refinery_casing", 1), (M + "valve", 1), (M + "seal", 1)], 1, {"interact": "mod"}),
    "diesel_hatch": ("Dieselluke", "Diesel hatch", (201, 160, 60), "drop", [(P + "tower_casing", 1), (M + "valve", 1)], 1, {"interact": "mod"}),
    "petrol_hatch": ("Bensinluke", "Petrol hatch", (224, 208, 100), "drop", [(P + "tower_casing", 1), (M + "valve", 1), (M + "seal", 1)], 1, {"interact": "mod"}),
    "chemical_controller": ("Kjemianlegg", "Chemical plant", DARK, "drop", [(P + "refinery_casing", 1), (M + "heating_element", 2), (M + "pump_impeller", 1), (M + "pressure_gauge", 1)], 1, {"interact": "mod"}),
    "chemical_hatch": ("Væskeluke til kjemianlegg", "Chemical plant fluid hatch", (120, 96, 60), "drop", [(P + "refinery_casing", 1), (M + "valve", 1)], 1, {"interact": "mod"}),
    "item_input_hatch": ("Vareluke inn", "Item input hatch", (92, 128, 88), "head", [(P + "refinery_casing", 1), ("base:copper_ingot", 2)], 1, {}),
    "item_output_hatch": ("Vareluke ut", "Item output hatch", (150, 104, 60), "head", [(P + "refinery_casing", 1), ("base:iron_ingot", 2)], 1, {}),
    "asphalt": ("Asfalt", "Asphalt", (50, 50, 54), "gravel", None, 1, {"sound": "stone"}),
    "engine_casing": ("Motorblokk", "Engine block", ENGINE, "frame", [("base:iron_ingot", 2), (M + "piston", 1)], 4, {}),
    "petrol_engine_controller": ("Bensinmotor", "Petrol engine", ENGINE, "one", [(P + "engine_casing", 2), (M + "piston", 2)], 1, {"interact": "mod"}),
    "petrol_engine_hatch": ("Bensintank til motor", "Petrol engine tank", (224, 208, 100), "drop", [(P + "engine_casing", 1), (M + "valve", 1)], 1, {"interact": "mod"}),
    "petrol_engine_shaft": ("Bensinmotorens aksel", "Petrol engine output", ENGINE, "shaft", [(P + "engine_casing", 1), (M + "gear_iron", 2)], 1, {}),
    "diesel_engine_controller": ("Dieselmotor", "Diesel engine", ENGINE, "two", [(P + "engine_casing", 4), (M + "piston", 4), (M + "gear_steel", 2)], 1, {"interact": "mod"}),
    "diesel_engine_hatch": ("Dieseltank til motor", "Diesel engine tank", (201, 160, 60), "drop", [(P + "engine_casing", 1), (M + "valve", 2)], 1, {"interact": "mod"}),
    "diesel_engine_shaft": ("Dieselmotorens aksel", "Diesel engine output", ENGINE, "shaft", [(P + "engine_casing", 1), (M + "gear_steel", 2)], 1, {}),
    "steel_deck": ("Ståldekk", "Steel deck", STEEL, "plate", [("base:iron_ingot", 2)], 12, {}),
    "truss": ("Fagverksbein", "Truss", RUST, "truss", [("base:iron_ingot", 3)], 12, {"transparent": "cutout"}),
    "railing": ("Rekkverk", "Railing", (206, 172, 62), "rail", [("base:iron_ingot", 1)], 6, {"shape": "boxes", "transparent": "cutout",
        "boxes": [[0, 0.9, 0, 1, 1, 0.1], [0, 0.45, 0, 1, 0.53, 0.1], [0, 0, 0, 0.1, 0.9, 0.1], [0.9, 0, 0, 1, 0.9, 0.1]], "rotates": True}),
}
ITEMS = {
    "jerry_can": ("Jerrykanne", "Jerry can", (90, 110, 70), [(M + "plate_iron", 2)], 2, {"stack": 16, "container": {"amount": 1}}),
    "oil_scanner": ("Oljeskanner", "Oil scanner", (60, 120, 150), [(M + "sensor", 1), ("base:iron_ingot", 2), ("base:copper_ingot", 2)], 1, {"stack": 1}),
    "rubber": ("Gummi", "Rubber", (52, 50, 52), None, 1, {}),
    "plastic": ("Plast", "Plastic", (222, 226, 230), None, 1, {}),
    "burner_charge": ("Fyring", "Burner charge", (200, 110, 40), None, 1, {"stack": 1, "inventory": "none"}),
}

TEXT = {
    "nordic_oil.machine.unformed": ("Ikke bygd ferdig", "Not built yet"),
    "nordic_oil.machine.missing": ("Mangler {missing} blokker, {wrong} feil, {unloaded} ikke lastet.", "Missing {missing} blocks, {wrong} wrong, {unloaded} not loaded."),
    "nordic_oil.machine.preview": ("Vis byggehjelp", "Show build guide"),
    "nordic_oil.machine.hide_preview": ("Skjul byggehjelp", "Hide build guide"),
    "nordic_oil.machine.rotate": ("Snu", "Rotate"),
    "nordic_oil.machine.auto": ("På", "On"),
    "nordic_oil.machine.off": ("Av", "Off"),
    "nordic_oil.machine.tank.oil": ("Råolje: {amount} av {capacity} m³", "Crude oil: {amount} of {capacity} m³"),
    "nordic_oil.machine.tank.diesel": ("Diesel: {amount} av {capacity} m³", "Diesel: {amount} of {capacity} m³"),
    "nordic_oil.machine.tank.petrol": ("Bensin: {amount} av {capacity} m³", "Petrol: {amount} of {capacity} m³"),
    "nordic_oil.machine.tank.heavy_oil": ("Tungolje: {amount} av {capacity} m³", "Heavy oil: {amount} of {capacity} m³"),
    "nordic_oil.well.boring": ("Borer", "Boring"),
    "nordic_oil.well.pumping": ("Pumper", "Pumping"),
    "nordic_oil.well.no_shaft": ("Trenger en aksling inn i akselinntaket (minst 20 o/min)", "Needs a shaft into the shaft inlet (at least 20 rpm)"),
    "nordic_oil.well.tank_full": ("Tanken er full", "The tank is full"),
    "nordic_oil.well.dry": ("Tomt: ingen olje ved enden av røret", "Dry: no oil at the end of the pipe"),
    "nordic_oil.well.no_field": ("Ingen oljefelt under riggen", "No oil field under the rig"),
    "nordic_oil.well.empty": ("Feltet er tomt", "The field is empty"),
    "nordic_oil.well.unloaded": ("Henter fram dypet …", "Loading the deep …"),
    "nordic_oil.well.no_hold": ("For mange brønner holder dypet lastet", "Too many wells are holding the deep loaded"),
    "nordic_oil.well.protected": ("Området er vernet", "The area is protected"),
    "nordic_oil.well.shaft": ("Aksel: {rpm} o/min (trenger {torque} N·m)", "Shaft: {rpm} rpm (needs {torque} N·m)"),
    "nordic_oil.well.depth": ("Boret til høyde {y}", "Bored down to height {y}"),
    "nordic_oil.well.field": ("Igjen i feltet: {count} m³", "Left in the field: {count} m³"),
    "nordic_oil.refinery.state.working": ("Destillerer", "Distilling"),
    "nordic_oil.refinery.state.idle": ("Venter på råolje", "Waiting for crude oil"),
    "nordic_oil.refinery.state.blocked": ("En produkttank er full", "A product tank is full"),
    "nordic_oil.refinery.state.unpowered": ("Uten varme: koble til strøm, eller ha tungolje på tanken", "No heat: connect power, or have heavy oil in the tank"),
    "nordic_oil.refinery.state.off": ("Av", "Off"),
    "nordic_oil.refinery.state.unformed": ("Ikke bygd ferdig", "Not built yet"),
    "nordic_oil.refinery.burner": ("Fyrer med egen tungolje", "Heating with its own heavy oil"),
    "nordic_oil.chemical.state.working": ("Arbeider", "Working"),
    "nordic_oil.chemical.state.idle": ("Venter på råvarer", "Waiting for materials"),
    "nordic_oil.chemical.state.blocked": ("Utgangen er full", "The output is full"),
    "nordic_oil.chemical.state.unpowered": ("Uten strøm (10 kW, 200 til 1100 V)", "No power (10 kW, 200 to 1100 V)"),
    "nordic_oil.chemical.state.off": ("Av", "Off"),
    "nordic_oil.chemical.state.unformed": ("Ikke bygd ferdig", "Not built yet"),
    "nordic_oil.chemical.input": ("Kull til gummi, grus til asfalt", "Coal for rubber, gravel for asphalt"),
    "nordic_oil.chemical.output": ("Ut", "Output"),
    "nordic_oil.engine.running": ("Går", "Running"),
    "nordic_oil.engine.no_fuel": ("Tom tank", "Out of fuel"),
    "nordic_oil.engine.off": ("Av", "Off"),
    "nordic_oil.engine.load": ("Last: {kw} av {max} kW ved {rpm} o/min", "Load: {kw} of {max} kW at {rpm} rpm"),
    "nordic_oil.engine.speed": ("Bytt turtall", "Change speed"),
    "nordic_oil.scanner.title": ("Oljefelt i nærheten", "Oil fields nearby"),
    "nordic_oil.scanner.nothing": ("Ingen oljefelt innen 256 blokker.", "No oil field within 256 blocks."),
    "itemcat.nordic_oil.oil": ("Olje", "Oil"),
    "setting.field_size.label": ("Størrelse på oljefelt", "Size of oil fields"),
    "setting.field_size.description": ("Hvor mye olje som ligger i feltene under grunnfjellet. Borerigger tømmer dem.", "How much oil the fields under the bedrock hold. Rigs empty them."),
    "setting.field_size.option.small": ("Små (halvparten)", "Small (half)"),
    "setting.field_size.option.normal": ("Normal", "Normal"),
    "setting.field_size.option.large": ("Store (dobbelt)", "Large (double)"),
    "setting.field_size.option.huge": ("Svært store (fem ganger)", "Huge (five times)"),
    "block.nordic_oil.crude": ("Råolje", "Crude oil"),
    "fluid.nordic_oil.diesel": ("Diesel", "Diesel"),
    "fluid.nordic_oil.petrol": ("Bensin", "Petrol"),
    "fluid.nordic_oil.heavy_oil": ("Tungolje", "Heavy oil"),
    "block.nordic_oil.diesel": ("Diesel", "Diesel"),
    "block.nordic_oil.petrol": ("Bensin", "Petrol"),
    "block.nordic_oil.heavy_oil": ("Tungolje", "Heavy oil"),
}
for direction, nb, en in [("e", "øst", "east"), ("se", "sørøst", "south-east"), ("s", "sør", "south"), ("sw", "sørvest", "south-west"),
                          ("w", "vest", "west"), ("nw", "nordvest", "north-west"), ("n", "nord", "north"), ("ne", "nordøst", "north-east")]:
    TEXT["nordic_oil.scanner.here." + direction] = ("Under deg: {amount} m³", "Under you: {amount} m³")
    TEXT["nordic_oil.scanner.away." + direction] = (nb.capitalize() + ", {distance} blokker: {amount} m³", en.capitalize() + ", {distance} blocks: {amount} m³")


def draw(name, color, mark, folder):
    path = SRC / "textures" / "nordic_oil" / folder / (name + ".png")
    if path.exists():
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    cut = mark in ("truss", "rail") or folder == "items"
    light = tuple(min(255, c + 55) for c in color)
    dark = tuple(c // 2 for c in color)
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0) if cut else color + (255,))
    d = ImageDraw.Draw(im)
    if folder == "items":
        d.rounded_rectangle([14, 10, 50, 58], 6, fill=color, outline=dark, width=3)
        d.rectangle([24, 4, 40, 12], fill=light, outline=dark)
    elif mark == "truss":
        for a in ([0, 0, 63, 63], [63, 0, 0, 63]):
            d.line(a, fill=color, width=7)
        d.rectangle([0, 0, 63, 63], outline=dark, width=6)
    elif mark == "rail":
        d.rectangle([0, 0, 63, 63], fill=color, outline=dark, width=3)
    else:
        d.rectangle([0, 0, 63, 63], outline=dark, width=3)
        for x, y in ((8, 8), (55, 8), (8, 55), (55, 55)):
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=light)
        if mark == "frame":
            d.line([6, 6, 57, 57], fill=dark, width=4)
        elif mark == "drop":
            d.ellipse([20, 26, 44, 50], fill=DARK, outline=light, width=2)
            d.polygon([(32, 12), (23, 32), (41, 32)], fill=DARK)
        elif mark == "shaft":
            d.ellipse([16, 16, 48, 48], fill=DARK, outline=light, width=3)
            d.rectangle([28, 28, 36, 36], fill=light)
        elif mark == "pipe":
            d.rectangle([10, 0, 22, 63], fill=dark)
            d.rectangle([42, 0, 52, 63], fill=light)
        elif mark in ("pump", "one", "two", "flame"):
            d.rectangle([12, 14, 52, 50], fill=(24, 24, 28), outline=light, width=2)
            if mark == "pump":
                d.line([18, 40, 46, 22], fill=light, width=5)
                d.line([32, 31, 32, 48], fill=light, width=4)
            elif mark == "flame":
                d.polygon([(32, 18), (20, 44), (44, 44)], fill=(232, 130, 40))
            else:
                for i in range(2 if mark == "two" else 1):
                    d.rectangle([26 + i * 10 - (5 if mark == "two" else 0), 22, 32 + i * 10 - (5 if mark == "two" else 0), 42], fill=light)
        elif mark == "head":
            for i in range(-1, 5):
                d.polygon([(0, i * 16 + 14), (64, i * 16 - 2), (64, i * 16 + 6), (0, i * 16 + 22)], fill=light)
        elif mark == "band":
            d.rectangle([0, 28, 63, 35], fill=dark)
        elif mark == "gravel":
            d.rectangle([0, 0, 63, 63], fill=color)
            for i in range(260):
                x, y = i * 37 % 64, i * 53 % 61 + i % 4
                d.point([x, y], fill=light if i % 3 else dark)
        elif mark == "plate":
            for x in range(8, 64, 16):
                for y in range(8, 64, 16):
                    d.line([x - 3, y + 3, x + 3, y - 3], fill=light, width=2)
    im.save(path)


def dump(name, value):
    (SRC / name).write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def recipe(rid, result, count, parts):
    return {"id": rid, "type": "process", "station": "base:workbench",
            "ingredients": [{"item": i, "count": n} for i, n in parts], "result": {"item": result, "count": count}}


blocks, items, recipes, lang = [], [], [], {k: v for k, v in TEXT.items()}
for bid, (nb, en, color, mark, parts, count, extra) in BLOCKS.items():
    full = P + bid
    b = {"id": full, "shape": "cube", "hardness": 2.5, "tool": "pickaxe", "tier": 1, "category": CAT, "sound": "metal",
         "color": "#%02x%02x%02x" % color, "textures": {"all": full}}
    b.update(extra)
    blocks.append(b)
    lang["block.nordic_oil." + bid] = (nb, en)
    draw(bid, color, mark, "blocks")
    if parts:
        recipes.append(recipe(full, full, count, parts))
for iid, (nb, en, color, parts, count, extra) in ITEMS.items():
    full = P + iid
    it = {"id": full, "color": "#%02x%02x%02x" % color, "texture": full, "category": CAT}
    it.update(extra)
    items.append(it)
    lang["item.nordic_oil." + iid] = (nb, en)
    draw(iid, color, "", "items")
    if parts:
        recipes.append(recipe(full, full, count, parts))

dump("blocks.json", {"blocks": blocks})
dump("items.json", {"items": items})
# Rutenettet (punkt 889): tools/rutenett.json har det som skiller seg fra tabellen over (type, mønster, antall). null fjerner et felt.
GRID = json.loads((Path(__file__).parent / "rutenett.json").read_text(encoding="utf-8"))
for _r in recipes:
    _r.update(GRID.get(_r["id"], {}))
    for _k in [k for k in _r if _r[k] is None]: del _r[_k]
dump("recipes.json", {"recipes": recipes})
# rubber and plastic go into the parts of Nordic Machines
dump("tags.json", {"tags": {M + "rubber": [P + "rubber"], M + "plastic": [P + "plastic"]}})
dump("categories.json", {"categories": [{"id": CAT, "icon": P + "pumpjack_controller", "order": 65}]})
for i, code in enumerate(("nb", "en")):
    dump("lang/%s.json" % code, {"strings": {k: v[i] for k, v in sorted(lang.items())}})
