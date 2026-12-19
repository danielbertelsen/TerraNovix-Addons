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
    ("vacuum_pipe", {"shape": "boxes", "transparent": "blend", "connects": PIPE, "textures": {"all": f"{MOD}:vacuum_pipe"}}, "Vacuum Pipe", "Vakuumrør", "#cfe6f2"),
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
