#!/usr/bin/env python3
"""Lager datafilene til Nordic Machines base fra én tabell (DELER under).

Kjør fra repo-roten:  python3 addons/nordic_machines/tools/lag_data.py
Skriver src/blocks.json, items.json, recipes.json, tags.json, categories.json, catalog.lua og
plassholderteksturer som mangler (eksisterende bilder røres aldri, så GPT sine bilder blir liggende).
Språkfilene skrives bare for nøkler som mangler; tekster som allerede står der beholdes.
"""
import json
import os
import sys

NS = "nordic_machines"
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src")


def T(name):
    return "#" + NS + ":" + name


def P(name):
    return NS + ":" + name


# Farge per tier (plassholdere og blokkfarge). Tier 1 jern, 2 stål, 3 aluminium/elektro, 4 titan, 5 wolfram/nordlys.
TIER_COLOR = {1: "#8a8f96", 2: "#5b6470", 3: "#b9c3cc", 4: "#7a8aa6", 5: "#4fc9b0"}

# Merkelapper for metaller og råvarer. Basen fyller det den kan; metall-addoner (Nordic Ores) legger sine i dem.
# Stål er en egen del (steel_ingot), ikke en merkelapp: merkelapper bestiller ingenting (API 1.106), så stålet måtte
# være en id for at en bestilt stålplate skal ta med stålbarren. Et smelteverk i en annen addon lager samme barre.
MATERIAL_TAGS = {
    "aluminium": [], "titanium": [], "tungsten": [], "platinum": [], "lithium": [], "quartz": [],
    "rubber": ["base:leather"],  # Nordic Oil legger til ekte gummi; lær må stå, for oljepumpa trenger pakninger
    "plastic": ["base:glass"],  # det samme: plast fra Nordic Oil, glass uten
    "insulation_fibre": ["base:wool"],
}

# id, slag (block/item), tier, familie, norsk, engelsk, antall, tid, ingredienser {ingrediens: antall}
DELER = [
    # --- materialer ---
    ("steel_ingot", "item", 2, "material", "Stålbarre", "Steel ingot", 1, 6, {"base:iron_ingot": 2, "base:coal": 2}),
    ("plate_iron", "item", 1, "plate", "Jernplate", "Iron plate", 1, 2, {"base:iron_ingot": 1}),
    ("plate_copper", "item", 1, "plate", "Kobberplate", "Copper plate", 1, 2, {"base:copper_ingot": 1}),
    ("plate_steel", "item", 2, "plate", "Stålplate", "Steel plate", 1, 2, {P("steel_ingot"): 1}),
    ("plate_aluminium", "item", 3, "plate", "Aluminiumsplate", "Aluminium plate", 1, 2, {T("aluminium"): 1}),
    ("plate_titanium", "item", 4, "plate", "Titanplate", "Titanium plate", 1, 3, {T("titanium"): 1}),
    ("plate_tungsten", "item", 5, "plate", "Wolframplate", "Tungsten plate", 1, 4, {T("tungsten"): 1}),
    ("rod_iron", "item", 1, "rod", "Jernstang", "Iron rod", 2, 2, {"base:iron_ingot": 1}),
    ("rod_steel", "item", 2, "rod", "Stålaksel", "Steel shaft", 2, 2, {P("steel_ingot"): 1}),
    ("wire_copper", "item", 1, "wire", "Kobbertråd", "Copper wire", 4, 2, {"base:copper_ingot": 1}),
    ("wire_gold", "item", 3, "wire", "Gulltråd", "Gold wire", 4, 2, {"base:gold_ingot": 1}),
    ("cable_insulated", "item", 2, "wire", "Isolert kabel", "Insulated cable", 2, 2, {P("wire_copper"): 2, T("rubber"): 1}),
    ("insulation", "item", 1, "heat", "Isolasjonsmatte", "Insulation mat", 2, 2, {T("insulation_fibre"): 2, "base:clay": 1}),
    # --- mekanikk ---
    ("bolts", "item", 1, "mechanical", "Bolter og muttere", "Nuts and bolts", 8, 1, {"base:iron_ingot": 1}),
    ("gear_iron", "item", 1, "gear", "Jerntannhjul", "Iron gear", 1, 2, {P("plate_iron"): 2}),
    ("gear_steel", "item", 2, "gear", "Ståltannhjul", "Steel gear", 1, 3, {P("plate_steel"): 2}),
    ("gear_titanium", "item", 4, "gear", "Titantannhjul", "Titanium gear", 1, 4, {P("plate_titanium"): 2, P("gear_steel"): 1}),
    ("spring", "item", 1, "mechanical", "Fjær", "Spring", 2, 1, {P("rod_iron"): 1}),
    ("chain", "item", 1, "mechanical", "Kjetting", "Chain", 1, 2, {P("rod_iron"): 2, P("bolts"): 2}),
    ("drive_belt", "item", 1, "mechanical", "Drivreim", "Drive belt", 1, 2, {T("rubber"): 3}),
    ("seal", "item", 1, "fluid", "Pakning", "Seal", 4, 1, {T("rubber"): 1}),
    ("pipe_segment", "item", 1, "fluid", "Rørstykke", "Pipe segment", 2, 2, {P("plate_iron"): 1}),
    ("valve", "item", 1, "fluid", "Ventil", "Valve", 1, 2, {P("plate_copper"): 2, P("seal"): 1, P("rod_iron"): 1}),
    ("nozzle", "item", 1, "fluid", "Dyse", "Nozzle", 2, 2, {P("plate_copper"): 1, P("bolts"): 2}),
    ("bearing", "item", 2, "mechanical", "Kulelager", "Ball bearing", 2, 3, {P("plate_steel"): 1, P("rod_steel"): 1}),
    ("piston", "item", 2, "mechanical", "Stempel", "Piston", 1, 3, {P("plate_steel"): 1, P("rod_steel"): 1, P("seal"): 1}),
    ("pump_impeller", "item", 2, "fluid", "Pumpehjul", "Pump impeller", 1, 3, {P("plate_steel"): 2, P("rod_steel"): 1}),
    ("pressure_gauge", "item", 2, "fluid", "Manometer", "Pressure gauge", 1, 2, {P("plate_copper"): 1, "base:glass": 1, P("spring"): 1}),
    # --- elektrisk ---
    ("magnet", "item", 2, "electric", "Elektromagnet", "Electromagnet", 1, 3, {"base:iron_ingot": 2, P("wire_copper"): 4}),
    ("coil_copper", "item", 2, "electric", "Kobberspole", "Copper coil", 1, 3, {P("wire_copper"): 8, P("rod_iron"): 1}),
    ("heating_element", "item", 2, "heat", "Varmeelement", "Heating element", 1, 3, {P("wire_copper"): 4, "base:clay": 1}),
    ("electric_motor_small", "item", 2, "motor", "Liten elektromotor", "Small electric motor", 1, 4,
     {P("coil_copper"): 2, P("magnet"): 1, P("rod_steel"): 1, P("plate_iron"): 2}),
    ("electric_motor_medium", "item", 3, "motor", "Middels elektromotor", "Medium electric motor", 1, 6,
     {P("coil_copper"): 4, P("magnet"): 2, P("bearing"): 1, P("plate_aluminium"): 1, P("rod_steel"): 1}),
    ("electric_motor_large", "item", 4, "motor", "Stor elektromotor", "Large electric motor", 1, 8,
     {P("electric_motor_medium"): 1, P("coil_copper"): 2, P("magnet"): 2, P("plate_titanium"): 3, P("gear_titanium"): 1}),
    ("capacitor", "item", 3, "electric", "Kondensator", "Capacitor", 2, 2, {P("plate_aluminium"): 1, P("wire_copper"): 2, T("plastic"): 1}),
    ("battery_cell", "item", 4, "electric", "Battericelle", "Battery cell", 2, 4,
     {T("lithium"): 2, P("plate_aluminium"): 1, P("wire_copper"): 2, T("plastic"): 1}),
    # --- varme og kjøling ---
    ("heat_sink", "item", 2, "heat", "Kjøleribbe", "Heat sink", 1, 2, {P("plate_copper"): 3}),
    ("cooling_fan", "item", 2, "heat", "Kjølevifte", "Cooling fan", 1, 3, {P("plate_iron"): 2, P("electric_motor_small"): 1}),
    # --- elektronikk ---
    ("vacuum_tube", "item", 2, "electronics", "Radiorør", "Vacuum tube", 2, 2, {"base:glass": 1, P("wire_copper"): 2}),
    ("pcb_blank", "item", 3, "electronics", "Blankt kretskort", "Blank circuit board", 2, 2, {T("plastic"): 1, P("plate_copper"): 1}),
    ("transistor", "item", 3, "electronics", "Transistor", "Transistor", 4, 3, {T("quartz"): 1, P("wire_gold"): 1}),
    ("microchip", "item", 4, "electronics", "Mikrobrikke", "Microchip", 1, 6, {P("transistor"): 6, P("wire_gold"): 2, T("quartz"): 1}),
    ("processor", "item", 4, "electronics", "Prosessor", "Processor", 1, 8,
     {P("microchip"): 4, P("wire_gold"): 3, P("heat_sink"): 1, P("plate_titanium"): 1}),
    ("aurora_crystal", "item", 5, "electronics", "Nordlyskrystall", "Aurora crystal", 1, 10,
     {"base:diamond": 1, T("quartz"): 2, "base:gold_ingot": 1}),
    ("aurora_processor", "item", 5, "electronics", "Nordlysprosessor", "Aurora processor", 1, 12,
     {P("processor"): 2, P("aurora_crystal"): 1, P("wire_gold"): 4}),
    ("circuit_board_t1", "item", 1, "circuit", "Kretskort I (enkelt)", "Circuit board I (basic)", 1, 2,
     {"#base:planks": 1, P("wire_copper"): 3, P("plate_copper"): 1}),
    ("circuit_board_t2", "item", 2, "circuit", "Kretskort II (rør)", "Circuit board II (tube)", 1, 3,
     {P("circuit_board_t1"): 1, P("vacuum_tube"): 2, P("wire_copper"): 2}),
    ("circuit_board_t3", "item", 3, "circuit", "Kretskort III (transistor)", "Circuit board III (transistor)", 1, 4,
     {P("pcb_blank"): 1, P("transistor"): 4, P("capacitor"): 2, P("wire_gold"): 1}),
    ("circuit_board_t4", "item", 4, "circuit", "Kretskort IV (mikrobrikke)", "Circuit board IV (microchip)", 1, 6,
     {P("pcb_blank"): 1, P("microchip"): 2, P("capacitor"): 2, P("wire_gold"): 2}),
    ("circuit_board_t5", "item", 5, "circuit", "Kretskort V (nordlys)", "Circuit board V (aurora)", 1, 10,
     {P("pcb_blank"): 1, P("aurora_processor"): 1, P("microchip"): 2, T("platinum"): 1}),
    ("sensor", "item", 2, "electronics", "Sensor", "Sensor", 1, 3, {P("circuit_board_t2"): 1, "base:glass": 1, P("plate_iron"): 1}),
    ("display_panel", "item", 3, "electronics", "Skjermpanel", "Display panel", 1, 4,
     {"base:glass": 1, T("plastic"): 1, P("circuit_board_t3"): 1, P("wire_copper"): 2}),
    ("antenna", "item", 3, "electronics", "Antenne", "Antenna", 1, 3, {P("wire_copper"): 4, P("rod_iron"): 2, P("circuit_board_t2"): 1}),
    # --- slitedeler ---
    ("drill_bit_iron", "item", 1, "wear", "Borekrone (jern)", "Drill bit (iron)", 1, 3, {P("plate_iron"): 2, P("rod_iron"): 1}),
    ("drill_bit_steel", "item", 2, "wear", "Borekrone (stål)", "Drill bit (steel)", 1, 4, {P("plate_steel"): 2, P("rod_steel"): 1}),
    ("drill_bit_diamond", "item", 4, "wear", "Borekrone (diamant)", "Drill bit (diamond)", 1, 6,
     {P("drill_bit_steel"): 1, "base:diamond": 2}),
    ("drill_bit_tungsten", "item", 5, "wear", "Borekrone (wolframkarbid)", "Drill bit (tungsten carbide)", 1, 8,
     {P("plate_tungsten"): 2, "base:diamond": 1, P("rod_steel"): 1}),
    ("saw_blade", "item", 2, "wear", "Sagblad", "Saw blade", 1, 3, {P("plate_steel"): 2}),
    ("grinding_wheel", "item", 1, "wear", "Slipeskive", "Grinding wheel", 1, 3, {"base:sand": 2, "base:clay": 1, P("rod_iron"): 1}),
    ("filter_mesh", "item", 1, "wear", "Filternett", "Filter mesh", 2, 2, {P("rod_iron"): 1, P("wire_copper"): 4}),
    ("crusher_jaw", "item", 2, "wear", "Knuserkjeft", "Crusher jaw", 1, 4, {P("plate_steel"): 3, P("bolts"): 2}),
    # --- blokker ---
    ("machine_casing_t1", "block", 1, "casing", "Maskinblokk I (jern)", "Machine casing I (iron)", 2, 3,
     {P("plate_iron"): 3, P("bolts"): 2}),
    ("machine_casing_t2", "block", 2, "casing", "Maskinblokk II (stål)", "Machine casing II (steel)", 2, 4,
     {P("machine_casing_t1"): 2, P("plate_steel"): 3, P("bolts"): 2}),
    ("machine_casing_t3", "block", 3, "casing", "Maskinblokk III (aluminium)", "Machine casing III (aluminium)", 2, 5,
     {P("machine_casing_t2"): 2, P("plate_aluminium"): 3, P("cable_insulated"): 2}),
    ("machine_casing_t4", "block", 4, "casing", "Maskinblokk IV (titan)", "Machine casing IV (titanium)", 2, 6,
     {P("machine_casing_t3"): 2, P("plate_titanium"): 3, P("circuit_board_t3"): 1}),
    ("machine_casing_t5", "block", 5, "casing", "Maskinblokk V (nordlys)", "Machine casing V (aurora)", 2, 8,
     {P("machine_casing_t4"): 2, P("plate_tungsten"): 3, P("aurora_crystal"): 1}),
    ("machine_frame_t1", "block", 1, "frame", "Maskinramme I (jern)", "Machine frame I (iron)", 4, 2, {P("rod_iron"): 4, P("bolts"): 1}),
    ("machine_frame_t2", "block", 2, "frame", "Maskinramme II (stål)", "Machine frame II (steel)", 4, 3, {P("rod_steel"): 4, P("bolts"): 1}),
    ("machine_frame_t3", "block", 3, "frame", "Maskinramme III (aluminium)", "Machine frame III (aluminium)", 4, 3,
     {P("rod_steel"): 4, P("plate_aluminium"): 1}),
    ("heat_resistant_casing", "block", 2, "casing", "Ildfast foring", "Heat-resistant casing", 2, 4,
     {"base:clay": 4, P("insulation"): 1, P("plate_steel"): 1}),
    ("reinforced_glass", "block", 2, "casing", "Herdet glass", "Reinforced glass", 2, 2, {"base:glass": 2, P("rod_steel"): 1}),
    ("pipe_casing", "block", 1, "casing", "Rørhus", "Pipe casing", 1, 3, {P("machine_casing_t1"): 1, P("pipe_segment"): 2, P("seal"): 1}),
    ("gearbox_casing", "block", 2, "casing", "Girhus", "Gearbox casing", 1, 4,
     {P("machine_casing_t1"): 1, P("gear_steel"): 2, P("bearing"): 2}),
    ("vent_block", "block", 1, "casing", "Ventilasjonsrist", "Vent block", 2, 2, {P("machine_frame_t1"): 1, P("plate_iron"): 2}),
    ("radiator_block", "block", 2, "casing", "Radiatorblokk", "Radiator block", 1, 4,
     {P("machine_casing_t2"): 1, P("heat_sink"): 4, P("pipe_segment"): 2}),
    ("coil_block_copper", "block", 2, "coil", "Spoleblokk (kobber)", "Coil block (copper)", 1, 4,
     {P("coil_copper"): 4, P("machine_frame_t1"): 1}),
    ("coil_block_gold", "block", 3, "coil", "Spoleblokk (gull)", "Coil block (gold)", 1, 6,
     {P("coil_block_copper"): 1, P("wire_gold"): 7, P("plate_aluminium"): 1}),
    ("coil_block_aurora", "block", 5, "coil", "Spoleblokk (nordlys)", "Coil block (aurora)", 1, 10,
     {P("coil_block_gold"): 1, P("aurora_crystal"): 1, P("plate_titanium"): 2}),
]

FAMILY_NB = {
    "material": "materialer", "plate": "plater", "rod": "stenger og aksler", "wire": "tråd og kabel",
    "mechanical": "mekanikk", "gear": "tannhjul", "fluid": "rør og væske", "electric": "elektrisk", "motor": "motorer",
    "heat": "varme og kjøling", "electronics": "elektronikk", "circuit": "kretskort", "wear": "slitedeler",
    "casing": "maskinblokker", "frame": "maskinrammer", "coil": "spoleblokker",
}


def check():
    ids = {d[0] for d in DELER}
    assert len(ids) == len(DELER), "dobbel id"
    known_tags = {T(t) for t in MATERIAL_TAGS} | {"#base:planks"}
    for d in DELER:
        for ing in d[8]:
            if ing.startswith("#"):
                assert ing in known_tags, (d[0], ing)
            elif ing.startswith(NS + ":"):
                assert ing[len(NS) + 1:] in ids, (d[0], ing)


def write_json(name, data):
    path = os.path.join(ROOT, name)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        f.write("\n")


def build_blocks_items():
    blocks, items = [], []
    for pid, kind, tier, fam, *_ in DELER:
        color = TIER_COLOR[tier]
        if kind == "block":
            blocks.append({
                "id": P(pid), "shape": "cube", "hardness": 2.5 + tier * 0.5, "tool": "pickaxe", "tier": min(tier, 3),
                "category": P("parts"), "sound": "stone", "color": color, "on_demand": True,
                "textures": {"all": P(pid)},
            })
            if pid == "reinforced_glass":
                blocks[-1]["transparent"] = "cutout"
        else:
            items.append({"id": P(pid), "color": color, "category": P("parts"), "texture": P(pid), "on_demand": True})
    write_json("blocks.json", {"blocks": blocks})
    write_json("items.json", {"items": items})


# Mønstrene i rutenettet (punkt 889): del -> [mønster, nøkkel, antall]. Deler som ikke står der, legges fritt i rutene.
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "rutenett.json"), encoding="utf-8") as _f:
    GRID = json.load(_f)


def build_recipes():
    recipes = []
    for pid, _kind, _tier, _fam, _nb, _en, count, _time, ings in DELER:
        r = {"id": P(pid), "type": "shapeless", "station": "base:workbench"}
        if pid in GRID:
            r["type"], (r["pattern"], r["key"], count) = "shaped", GRID[pid]
        else:
            r["ingredients"] = [{"item": i, "count": n} for i, n in ings.items()]
        r["result"] = {"item": P(pid), "count": count}
        recipes.append(r)
    write_json("recipes.json", {"recipes": recipes})


def build_tags():
    # Tomme merkelapper er lov fra API 1.106 (empty_tags); metall-addonen fyller dem.
    tags = {P(t): v for t, v in MATERIAL_TAGS.items()}
    by_family = {}
    for pid, _kind, _tier, fam, *_ in DELER:
        by_family.setdefault(fam, []).append(P(pid))
    for fam, members in sorted(by_family.items()):
        tags[P("family_" + fam)] = members
    tags[P("parts")] = [P(d[0]) for d in DELER]
    write_json("tags.json", {"tags": tags})


def build_categories():
    write_json("categories.json", {"categories": [{"id": P("parts"), "icon": P("machine_casing_t1"), "order": 72}]})


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def build_catalog():
    lines = [
        "-- GENERERT av tools/lag_data.py. Ikke rediger for hånd: endre DELER i skriptet og kjør det igjen.",
        "-- Hver del: id, kind (block/item), tier (1-5), family, and recipe inputs (what the part is made from).",
        "local M = {}",
        "M.parts = {",
    ]
    for pid, kind, tier, fam, _nb, _en, count, _time, ings in DELER:
        inputs = ", ".join("[" + lua_str(i) + "] = " + str(n) for i, n in ings.items())
        lines.append("    { id = %s, kind = %s, tier = %d, family = %s, count = %d, inputs = { %s } }," % (
            lua_str(P(pid)), lua_str(kind), tier, lua_str(fam), count, inputs))
    lines += ["}", "return M", ""]
    with open(os.path.join(ROOT, "catalog.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


def merge_lang(code, entries):
    path = os.path.join(ROOT, "lang", code + ".json")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    old = {}
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            old = json.load(f).get("strings", {})
    for k, v in entries.items():
        old.setdefault(k, v)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump({"strings": old}, f, ensure_ascii=False, indent=2)
        f.write("\n")


def build_lang():
    nb, en = {}, {}
    nb["itemcat.nordic_machines.parts"] = "Maskindeler"
    en["itemcat.nordic_machines.parts"] = "Machine parts"
    for pid, kind, _tier, _fam, name_nb, name_en, *_ in DELER:
        key = ("block." if kind == "block" else "item.") + NS + "." + pid
        nb[key] = name_nb
        en[key] = name_en
    nb.update({
        "nordic_machines.cmd.orders": "Viser hvilke maskindeler addonene bestiller",
        "nordic_machines.orders.summary": "Maskindeler: {ordered} av {total} er bestilt og vises. {hidden} er skjult.",
        "nordic_machines.orders.none": "Ingen addon bestiller maskindeler. Alle {total} er skjult (med juks på vises alt).",
        "nordic_machines.orders.line": "{part}: {by}",
    })
    en.update({
        "nordic_machines.cmd.orders": "Shows which machine parts the addons order",
        "nordic_machines.orders.summary": "Machine parts: {ordered} of {total} are ordered and shown. {hidden} are hidden.",
        "nordic_machines.orders.none": "No addon orders machine parts. All {total} are hidden (cheats on shows everything).",
        "nordic_machines.orders.line": "{part}: {by}",
    })
    merge_lang("nb", nb)
    merge_lang("en", en)


def build_textures():
    try:
        from PIL import Image, ImageDraw
    except ImportError:
        print("PIL mangler: hopper over plassholderteksturer")
        return
    made = 0
    for pid, kind, tier, fam, *_ in DELER:
        folder = os.path.join(ROOT, "textures", NS, "blocks" if kind == "block" else "items")
        os.makedirs(folder, exist_ok=True)
        path = os.path.join(folder, pid + ".png")
        if os.path.exists(path):
            continue
        base = tuple(int(TIER_COLOR[tier][i:i + 2], 16) for i in (1, 3, 5))
        dark = tuple(max(0, c - 55) for c in base)
        light = tuple(min(255, c + 50) for c in base)
        if kind == "block":
            img = Image.new("RGBA", (64, 64), base + (255,))
            d = ImageDraw.Draw(img)
            d.rectangle([0, 0, 63, 63], outline=dark + (255,), width=4)
            if fam == "frame":
                d.line([4, 4, 59, 59], fill=dark + (255,), width=4)
                d.line([4, 59, 59, 4], fill=dark + (255,), width=4)
            elif fam == "coil":
                for y in range(12, 54, 6):
                    d.line([10, y, 53, y], fill=(184, 115, 51, 255), width=3)
            else:
                d.rectangle([16, 16, 47, 47], outline=light + (255,), width=2)
            for i in range(4):
                for x, y in ((8, 8), (55, 8), (8, 55), (55, 55)):
                    d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=dark + (255,))
        else:
            img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
            d = ImageDraw.Draw(img)
            if fam in ("gear",):
                d.ellipse([10, 10, 53, 53], fill=base + (255,), outline=dark + (255,), width=3)
                d.ellipse([26, 26, 37, 37], fill=(0, 0, 0, 0))
            elif fam in ("plate", "material"):
                d.polygon([(8, 24), (40, 12), (56, 36), (24, 50)], fill=base + (255,), outline=dark + (255,))
            elif fam in ("rod", "wire"):
                d.line([12, 52, 52, 12], fill=base + (255,), width=7)
                d.line([12, 52, 52, 12], fill=dark + (255,), width=2)
            elif fam in ("circuit", "electronics"):
                d.rectangle([10, 14, 53, 49], fill=(40, 110, 60, 255), outline=dark + (255,), width=2)
                d.rectangle([24, 24, 39, 39], fill=base + (255,))
            else:
                d.rounded_rectangle([12, 12, 51, 51], radius=8, fill=base + (255,), outline=dark + (255,), width=3)
        for i in range(tier):  # tier-prikker øverst til venstre
            d.rectangle([2 + i * 6, 2, 5 + i * 6, 5], fill=(255, 230, 120, 255))
        img.save(path)
        made += 1
    print("plassholdere laget:", made)


def main():
    check()
    build_blocks_items()
    build_recipes()
    build_tags()
    build_categories()
    build_catalog()
    build_lang()
    build_textures()
    print("deler:", len(DELER), "(blokker:", sum(1 for d in DELER if d[1] == "block"), ")")


if __name__ == "__main__":
    sys.exit(main())
