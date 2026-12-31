#!/usr/bin/env python3
"""Generates blocks.json, recipes.json, categories.json, lang/*.json and placeholder textures for Nordic Logistics.
Run from anywhere: python3 addons/nordic_logistics/tools/lag_data.py. Textures that already exist are never overwritten
(GPT replaces the placeholders). Edit the tables here, not the JSON."""
import json, os
from pathlib import Path
SRC = Path(__file__).resolve().parent.parent / "src"
MOD = "nordic_logistics"
CAT = f"{MOD}:logistics"

HALF = [[0, 0, 0, 1, 0.5, 1]]
# Rising belt: four steps, 0.25 higher towards the front (north, the way the belt goes). A player standing on it is pushed forward and walks up.
STEPS = [[0, 0, 0.75, 1, 0.25, 1], [0, 0, 0.5, 1, 0.5, 0.75], [0, 0, 0.25, 1, 0.75, 0.5], [0, 0, 0, 1, 1.0, 0.25]]
PIPE = {"sides": 6, "to": ["self", "grid"], "post": [0.3, 0.3, 0.3, 0.7, 0.7, 0.7], "arm": [0.35, 0.35, 0.0, 0.65, 0.65, 0.5]}

# id, extra fields, name en, name nb, colour for the placeholder texture
BLOCKS = [
    # Glass pipe: see-through (transparent = blend, the texture has alpha) so what goes through can be shown inside.
    ("vacuum_pipe", {"shape": "boxes", "transparent": "blend", "connects": {**PIPE, "to": ["self", "grid", f"{MOD}:order_terminal"]}, "textures": {"all": f"{MOD}:vacuum_pipe"}}, "Vacuum Pipe", "Vakuumrør", "#cfe6f2"),
    ("extractor", {"shape": "cube", "textures": {"all": f"{MOD}:extractor"}}, "Extractor", "Uttrekker", "#c07a30"),
    ("inserter", {"shape": "cube", "textures": {"all": f"{MOD}:inserter"}}, "Inserter", "Innsetter", "#3a8a5a"),
    ("sorter", {"shape": "cube", "rotates": True, "textures": {"front": f"{MOD}:sorter_front", "all": f"{MOD}:sorter"}}, "Sorter", "Sorterer", "#6a5ab0"),
    ("crate", {"shape": "cube", "textures": {"all": f"{MOD}:crate"}}, "Logistics Crate", "Lagerkasse", "#8a6a3a"),
    # Half-block belts (a model, see tools/lag_modeller.py): the game draws the rolling surface on top (belt_view in belts.lua).
    ("belt", {"shape": "model", "model": "belt", "rotates": True, "conveyor": {"speed": 1.5}, "collision": HALF, "hit": HALF,
              "textures": {"top": f"{MOD}:belt_top", "all": f"{MOD}:belt"}}, "Conveyor Belt", "Transportbånd", "#2c2c2c"),
    # A belt that rises one block (API 1.179, punkt 395): in at the back, out UP, so the belt on top takes over (belts.lua). The game draws the
    # rolling surface and the items on a 45 degree slope; the model is a wedge from 0.05 at the back to 1 at the front.
    ("belt_rise", {"shape": "model", "model": "belt_rise", "rotates": True, "conveyor": {"speed": 1.5}, "collision": STEPS, "hit": STEPS,
              "textures": {"top": f"{MOD}:belt_top", "all": f"{MOD}:belt"}}, "Rising Conveyor Belt", "Stigende transportbånd", "#2c2c2c"),
    ("belt_fast", {"shape": "model", "model": "belt_fast", "rotates": True, "conveyor": {"speed": 3.0}, "collision": HALF, "hit": HALF,
              "textures": {"top": f"{MOD}:belt_fast_top", "all": f"{MOD}:belt"}}, "Fast Conveyor Belt", "Raskt transportbånd", "#3a2c2c"),
    # Step 3: liquids (tnx:fluid). Glass pipe like the vacuum pipe, but blue-tinted.
    ("fluid_pipe", {"shape": "boxes", "transparent": "blend", "connects": PIPE, "textures": {"all": f"{MOD}:fluid_pipe"}}, "Fluid Pipe", "Væskerør", "#9fc8e8"),
    ("pump", {"shape": "cube", "rotates": True, "textures": {"front": f"{MOD}:pump_front", "all": f"{MOD}:pump"}}, "Pump", "Pumpe", "#3a6a9a"),
    ("fluid_intake", {"shape": "cube", "textures": {"bottom": f"{MOD}:intake_bottom", "all": f"{MOD}:fluid_intake"}}, "Fluid Intake", "Væskeinntak", "#2f5a7a"),
    ("fluid_outlet", {"shape": "cube", "textures": {"bottom": f"{MOD}:intake_bottom", "all": f"{MOD}:fluid_outlet"}}, "Fluid Outlet", "Væskeutløp", "#4f7a9a"),
    ("tank", {"shape": "cube", "transparent": "blend", "textures": {"all": f"{MOD}:tank"}}, "Fluid Tank", "Væsketank", "#a0c8dc"),
    ("shutoff_valve", {"shape": "boxes", "boxes": [[0.3, 0.3, 0.3, 0.7, 0.7, 0.7], [0.2, 0.2, 0.2, 0.8, 0.8, 0.8]], "textures": {"all": f"{MOD}:shutoff_valve"}}, "Shutoff Valve", "Stengekran", "#b03a2a"),
    # Step 4: gas (tnx:gas). Metal pipes, compressor, gas tank.
    ("gas_pipe", {"shape": "boxes", "transparent": "blend", "connects": PIPE, "textures": {"all": f"{MOD}:gas_pipe"}}, "Gas Pipe", "Gassrør", "#c0b040"),
    ("compressor", {"shape": "cube", "rotates": True, "textures": {"front": f"{MOD}:compressor_front", "all": f"{MOD}:compressor"}}, "Compressor", "Kompressor", "#8a7a2a"),
    ("gas_tank", {"shape": "cube", "textures": {"all": f"{MOD}:gas_tank"}}, "Gas Tank", "Gasstank", "#9a9a5a"),
    ("belt_junction", {"shape": "cube", "textures": {"all": f"{MOD}:belt_junction"}}, "Belt Junction", "Bånd-knutepunkt", "#505a66"),
    # Step 5: orders over the network (orders.lua, terminal.lua). interact = mod: the click opens our own window.
    ("order_terminal", {"shape": "cube", "interact": "mod", "textures": {"side": f"{MOD}:order_terminal_side", "all": f"{MOD}:order_terminal"}}, "Order Terminal", "Bestillingsterminal", "#2f4858"),
    # The big tank (big_tank.lua): walls, ports for pipes and the controller with the gauge.
    ("tank_wall", {"shape": "cube", "textures": {"all": f"{MOD}:tank_wall"}}, "Tank Wall", "Tankvegg", "#8d979f"),
    ("tank_port", {"shape": "cube", "textures": {"all": f"{MOD}:tank_port"}}, "Tank Port", "Tankport", "#4f86a8"),
    ("tank_controller", {"shape": "cube", "interact": "mod", "textures": {"all": f"{MOD}:tank_controller"}}, "Large Tank Controller", "Styring for stor tank", "#6b7780"),
]

def r(item, n=1): return {"item": item, "count": n}
RECIPES = [
    ("vacuum_pipe", 4, [r("nordic_machines:pipe_segment", 2), r("base:glass")]),
    ("extractor", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:gear_iron"), r("base:iron_ingot", 2)]),
    ("inserter", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:gear_iron"), r("base:stick", 2)]),
    ("sorter", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:plate_iron", 2), r("nordic_machines:gear_iron")]),
    ("crate", 1, [r("base:chest"), r("nordic_machines:plate_iron", 4)]),
    ("belt", 6, [r("base:leather", 3), r("nordic_machines:gear_iron")]),
    ("belt_fast", 4, [r(f"{MOD}:belt", 4), r("nordic_machines:plate_iron", 2)]),
    ("belt_rise", 2, [r(f"{MOD}:belt", 2), r("nordic_machines:plate_iron")]),
    ("fluid_pipe", 4, [r("nordic_machines:pipe_segment", 2), r("base:glass")]),
    ("pump", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:gear_iron", 2), r("nordic_machines:plate_iron", 2)]),
    ("fluid_intake", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:gear_iron"), r("base:bucket")]),
    ("fluid_outlet", 1, [r("nordic_machines:pipe_segment", 2), r("base:bucket")]),
    ("tank", 1, [r("base:glass", 4), r("nordic_machines:plate_iron", 4)]),
    ("shutoff_valve", 1, [r("nordic_machines:pipe_segment", 1), r("nordic_machines:plate_iron", 1), r("base:stick")]),
    ("gas_pipe", 4, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:plate_iron")]),
    ("compressor", 1, [r("nordic_machines:pipe_segment", 2), r("nordic_machines:gear_iron", 3), r("nordic_machines:plate_iron", 3)]),
    ("gas_tank", 1, [r("nordic_machines:plate_iron", 8)]),
    ("belt_junction", 1, [r("nordic_machines:plate_iron", 3), r("nordic_machines:gear_iron")]),
    ("order_terminal", 1, [r("nordic_machines:circuit_board_t1"), r("nordic_machines:plate_iron", 4), r("nordic_machines:pipe_segment", 2), r("base:chest")]),
    ("tank_wall", 4, [r("nordic_machines:plate_iron", 4)]),
    ("tank_port", 1, [r(f"{MOD}:tank_wall"), r("nordic_machines:pipe_segment", 2)]),
    ("tank_controller", 1, [r(f"{MOD}:tank_wall"), r("nordic_machines:pipe_segment"), r("nordic_machines:gear_iron"), r("base:glass")]),
]

LANG = {
    "en": {
        f"itemcat.{MOD}.logistics": "Logistics",
        f"{MOD}.filter_set": "Filter set: only {item} passes",
        f"{MOD}.filter_cleared": "Filter cleared: everything passes",
        f"{MOD}.filter_hint": "Right-click with an item in hand to filter on it; with an empty hand to clear the filter",
        f"{MOD}.no_filter_here": "This block has no filter",
        f"{MOD}.valve_open": "Valve open",
        f"{MOD}.valve_closed": "Valve closed",
        f"{MOD}.terminal.page_order": "Order",
        f"{MOD}.terminal.page_keep": "Keep stocked",
        f"{MOD}.terminal.page_routes": "Routes",
        f"{MOD}.terminal.amount": "Amount",
        f"{MOD}.terminal.search": "Search",
        f"{MOD}.terminal.empty": "Nothing to order. Put storage crates in the same pipe network.",
        f"{MOD}.terminal.order_help": "Click an item to order it from the network.",
        f"{MOD}.terminal.active": "On the way (click to cancel)",
        f"{MOD}.terminal.ready": "Ready in the terminal (click to take)",
        f"{MOD}.terminal.own_state": "Has its own state",
        f"{MOD}.terminal.on_the_way": "On the way",
        f"{MOD}.terminal.wait_no_stock": "Waiting: none in stock",
        f"{MOD}.terminal.wait_no_room": "Waiting: the terminal is full",
        f"{MOD}.terminal.wait_not_connected": "Waiting: no way here (a sorter or belt stops it)",
        f"{MOD}.terminal.wait_unloaded": "Waiting: too far away",
        f"{MOD}.terminal.wait_no_capacity": "Waiting: the network is busy",
        f"{MOD}.terminal.wait_other": "Cannot be ordered now",
        f"{MOD}.terminal.keep_help": "The terminal and the chests next to it are kept at this amount. Click an item below to add it, and one in the list to stop.",
        f"{MOD}.terminal.keep_held": "Add the item you held",
        f"{MOD}.terminal.keep_full": "The terminal can keep eight kinds stocked",
        f"{MOD}.terminal.routes_help": "Choose where things go first. Click a block to change it.",
        f"{MOD}.terminal.no_routes": "No crates, extractors, inserters or sorters in the network",
        f"{MOD}.terminal.route": "{name} ({x}, {y}, {z})",
        f"{MOD}.terminal.route_note": "Priority {priority}, {filter} in the filter",
        f"{MOD}.terminal.priority": "Priority",
        f"{MOD}.terminal.priority_help": "Things go to the highest priority first. A crate also takes from crates with a lower priority.",
        f"{MOD}.terminal.filter_help": "Click items to let only those through. No items in the filter: everything passes.",
        f"{MOD}.terminal.in_filter": "In the filter",
        f"{MOD}.terminal.filter_full": "The filter is full (24)",
        f"{MOD}.terminal.protected": "This block is protected",
        f"{MOD}.terminal.back": "Back",
        f"{MOD}.big_tank.empty": "Empty",
        f"{MOD}.big_tank.amount": "{amount} of {capacity} m³",
        f"{MOD}.big_tank.gauge": "{amount}\n/ {capacity}\nm³",
        f"{MOD}.big_tank.ports": "Ports: {n}",
        f"{MOD}.big_tank.unformed": "Not built. The box must be closed, hollow and made of tank walls and ports.",
        f"{MOD}.big_tank.kept": "{amount} m³ waits here until the tank is whole again",
        f"{MOD}.big_tank.size": "Room inside",
        f"{MOD}.big_tank.will_hold": "Holds {capacity} m³",
        f"{MOD}.big_tank.preview": "Show where the walls go",
        f"{MOD}.big_tank.drain": "Throw away the contents",
        f"{MOD}.big_tank.not_empty": "The tank is not empty. Pump it out or throw away the contents first.",
        f"{MOD}.filter_usage": "Usage: /nl_filter x y z [item]  (no item clears the filter)",
    },
    "nb": {
        f"itemcat.{MOD}.logistics": "Logistikk",
        f"{MOD}.filter_set": "Filter satt: bare {item} slipper gjennom",
        f"{MOD}.filter_cleared": "Filter fjernet: alt slipper gjennom",
        f"{MOD}.filter_hint": "Høyreklikk med en gjenstand i hånden for å filtrere på den; med tom hånd fjernes filteret",
        f"{MOD}.no_filter_here": "Denne blokka har ikke filter",
        f"{MOD}.valve_open": "Stengekranen er åpen",
        f"{MOD}.valve_closed": "Stengekranen er stengt",
        f"{MOD}.terminal.page_order": "Bestill",
        f"{MOD}.terminal.page_keep": "Hold fylt",
        f"{MOD}.terminal.page_routes": "Ruter",
        f"{MOD}.terminal.amount": "Antall",
        f"{MOD}.terminal.search": "Søk",
        f"{MOD}.terminal.empty": "Ingenting å bestille. Sett lagerkasser i det samme rørnettet.",
        f"{MOD}.terminal.order_help": "Klikk på en vare for å bestille den fra nettet.",
        f"{MOD}.terminal.active": "På vei (klikk for å avbestille)",
        f"{MOD}.terminal.ready": "Klart i terminalen (klikk for å ta)",
        f"{MOD}.terminal.own_state": "Har egen tilstand",
        f"{MOD}.terminal.on_the_way": "På vei",
        f"{MOD}.terminal.wait_no_stock": "Venter: tomt på lager",
        f"{MOD}.terminal.wait_no_room": "Venter: terminalen er full",
        f"{MOD}.terminal.wait_not_connected": "Venter: ingen vei hit (en sorterer eller et bånd stopper)",
        f"{MOD}.terminal.wait_unloaded": "Venter: for langt unna",
        f"{MOD}.terminal.wait_no_capacity": "Venter: nettet er opptatt",
        f"{MOD}.terminal.wait_other": "Kan ikke bestilles nå",
        f"{MOD}.terminal.keep_help": "Terminalen og kistene inntil holdes på dette antallet. Klikk på en vare nederst for å legge den til, og på en i lista for å slutte.",
        f"{MOD}.terminal.keep_held": "Legg til varen du holdt",
        f"{MOD}.terminal.keep_full": "Terminalen kan holde åtte slag fylt",
        f"{MOD}.terminal.routes_help": "Velg hvor varene går først. Klikk på en blokk for å endre den.",
        f"{MOD}.terminal.no_routes": "Ingen kasser, uttrekkere, innsettere eller sorterere i nettet",
        f"{MOD}.terminal.route": "{name} ({x}, {y}, {z})",
        f"{MOD}.terminal.route_note": "Prioritet {priority}, {filter} i filteret",
        f"{MOD}.terminal.priority": "Prioritet",
        f"{MOD}.terminal.priority_help": "Varene går til høyeste prioritet først. En kasse henter også fra kasser med lavere prioritet.",
        f"{MOD}.terminal.filter_help": "Klikk på varer for å slippe bare dem gjennom. Tomt filter: alt slipper gjennom.",
        f"{MOD}.terminal.in_filter": "I filteret",
        f"{MOD}.terminal.filter_full": "Filteret er fullt (24)",
        f"{MOD}.terminal.protected": "Blokka er beskyttet",
        f"{MOD}.terminal.back": "Tilbake",
        f"{MOD}.big_tank.empty": "Tom",
        f"{MOD}.big_tank.amount": "{amount} av {capacity} m³",
        f"{MOD}.big_tank.gauge": "{amount}\n/ {capacity}\nm³",
        f"{MOD}.big_tank.ports": "Porter: {n}",
        f"{MOD}.big_tank.unformed": "Ikke bygget. Boksen må være lukket, hul og laget av tankvegger og porter.",
        f"{MOD}.big_tank.kept": "{amount} m³ venter her til tanken er hel igjen",
        f"{MOD}.big_tank.size": "Rom inni",
        f"{MOD}.big_tank.will_hold": "Rommer {capacity} m³",
        f"{MOD}.big_tank.preview": "Vis hvor veggene skal stå",
        f"{MOD}.big_tank.drain": "Kast innholdet",
        f"{MOD}.big_tank.not_empty": "Tanken er ikke tom. Pump den ut eller kast innholdet først.",
        f"{MOD}.filter_usage": "Bruk: /nl_filter x y z [gjenstand]  (uten gjenstand fjernes filteret)",
    },
}

def write(path, data):
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

def main():
    blocks = []
    for bid, extra, en, nb, color in BLOCKS:
        b = {"id": f"{MOD}:{bid}", "hardness": 1.5, "tool": "pickaxe", "tier": 0, "category": CAT, "sound": "stone", "color": color}
        b.update(extra)
        blocks.append(b)
        LANG["en"][f"block.{MOD}.{bid}"] = en
        LANG["nb"][f"block.{MOD}.{bid}"] = nb
    write(SRC / "blocks.json", {"blocks": blocks})
    write(SRC / "categories.json", {"categories": [{"id": CAT, "icon": f"{MOD}:vacuum_pipe", "order": 77}]})
    recipes = []
    for rid, n, ing in RECIPES:
        recipes.append({"id": f"{MOD}:{rid}", "type": "process", "station": "base:workbench", "ingredients": ing, "result": r(f"{MOD}:{rid}", n)})
    write(SRC / "recipes.json", {"recipes": recipes})
    (SRC / "lang").mkdir(exist_ok=True)
    for lang, d in LANG.items():
        write(SRC / "lang" / f"{lang}.json", {"strings": d})
    # Placeholder textures (64x64): a colour with a simple pattern so each block is told apart. Never overwrites.
    from PIL import Image, ImageDraw
    tex = SRC / "textures" / MOD / "blocks"
    tex.mkdir(parents=True, exist_ok=True)
    def make(name, color, kind="plain"):
        p = tex / f"{name}.png"
        if p.exists(): return
        im = Image.new("RGB", (64, 64), color)
        d = ImageDraw.Draw(im)
        dark = tuple(max(0, c - 50) for c in Image.new("RGB", (1, 1), color).getpixel((0, 0)))
        d.rectangle([0, 0, 63, 63], outline=dark, width=3)
        if kind == "arrow":
            d.polygon([(32, 8), (50, 34), (38, 34), (38, 56), (26, 56), (26, 34), (14, 34)], fill=(230, 230, 230))
        elif kind == "stripes":
            for y in range(6, 60, 10): d.rectangle([4, y, 59, y + 4], fill=dark)
        elif kind == "ring":
            d.ellipse([14, 14, 49, 49], outline=(230, 230, 230), width=4)
        im.save(p)
    p = tex / "vacuum_pipe.png"
    if not p.exists():
        g = Image.new("RGBA", (64, 64), (200, 225, 240, 70))
        dg = ImageDraw.Draw(g)
        dg.rectangle([0, 0, 63, 63], outline=(120, 140, 155, 230), width=4)
        dg.line([(10, 54), (54, 10)], fill=(255, 255, 255, 110), width=3)
        g.save(p)
    for bid, extra, en, nb, color in BLOCKS:
        for t in set(extra.get("textures", {}).values()):
            name = t.split(":")[1]
            kind = "arrow" if name.endswith("front") else "stripes" if name.startswith("belt") else "ring" if name in ("extractor", "inserter", "sorter") else "plain"
            make(name, color, kind)
    make("belt_fast_top", "#5a3a2c", "stripes")
    make("intake_bottom", "#1f3a5a", "ring")
    p = tex / "gas_pipe.png" # glass-like too (API 1.179): the gas inside is drawn through it
    if not p.exists() or Image.open(p).mode != "RGBA":
        g = Image.new("RGBA", (64, 64), (225, 215, 150, 90))
        dg = ImageDraw.Draw(g)
        dg.rectangle([0, 0, 63, 63], outline=(150, 135, 50, 235), width=4)
        dg.line([(10, 54), (54, 10)], fill=(255, 255, 255, 110), width=3)
        g.save(p)
    p = tex / "fluid_pipe.png"
    if not p.exists() or Image.open(p).mode != "RGBA":
        g = Image.new("RGBA", (64, 64), (150, 200, 235, 80))
        dg = ImageDraw.Draw(g)
        dg.rectangle([0, 0, 63, 63], outline=(60, 100, 140, 230), width=4)
        dg.line([(10, 54), (54, 10)], fill=(255, 255, 255, 110), width=3)
        g.save(p)
    p = tex / "tank.png"
    if not p.exists() or Image.open(p).mode != "RGBA":
        g = Image.new("RGBA", (64, 64), (190, 225, 240, 50))
        dg = ImageDraw.Draw(g)
        dg.rectangle([0, 0, 63, 63], outline=(90, 95, 100, 255), width=5)
        g.save(p)
    make("belt_top", "#3c3c3c", "stripes")

if __name__ == "__main__":
    main()
