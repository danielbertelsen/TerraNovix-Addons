#!/usr/bin/env python3
"""Lager dataene til vaskeriet: renset malm (gjenstand, smelting, merkelapp, språk) og plassholderteksturer for den,
kontrolleren og vanninntaket. Kjør fra addons/nordic_ores: python3 tools/lag_vask.py. Egne oppføringer merkes `_gen: "vask"`
(så lag_blokker.py og dette ikke rører hverandres). Teksturer skrives bare når fila mangler, så ferdige overskrives aldri."""
import json, random
from pathlib import Path
from PIL import Image, ImageDraw

SRC = Path(__file__).resolve().parent.parent / "src"
TEX = SRC / "textures" / "nordic_ores"
M = "nordic_ores:"


def load(name):
    raw = (SRC / name).read_bytes().decode("utf-8")
    return json.loads(raw), "\r\n" in raw


def save(name, d, crlf=False):
    text = json.dumps(d, indent=2, ensure_ascii=False) + "\n"
    (SRC / name).write_bytes(text.replace("\n", "\r\n" if crlf else "\n").encode("utf-8"))


items, items_crlf = load("items.json")
recipes, recipes_crlf = load("recipes.json")
tags, tags_crlf = load("tags.json")
items["items"] = [x for x in items["items"] if not x["id"].startswith(M + "washed_")]
recipes["recipes"] = [x for x in recipes["recipes"] if not x["id"].startswith(M + "smelt_washed_")]
crushed = [x for x in items["items"] if x["id"].startswith(M + "crushed_")]
ingot = {r["input"]: r["result"] for r in recipes["recipes"] if r["type"] == "smelting"}
washed = []
for item in crushed:
    metal = item["id"][len(M + "crushed_"):]
    wid = M + "washed_" + metal
    washed.append(wid)
    items["items"].append(dict(item, id=wid, texture=wid))
    recipes["recipes"].append({"id": M + "smelt_washed_" + metal, "type": "smelting", "input": wid, "time": 10,
                               "result": ingot[item["id"]]})
    out = TEX / "items" / f"washed_{metal}.png"
    if not out.exists():  # the crushed texture, lighter and with drops of water
        im = Image.open(TEX / "items" / f"crushed_{metal}.png").convert("RGBA")
        alpha = im.getchannel("A")
        light = Image.blend(im, Image.new("RGBA", im.size, (255, 255, 255, 255)), 0.25)
        light.putalpha(alpha)
        d, s, rnd = ImageDraw.Draw(light), im.width / 64, random.Random(metal)
        for _ in range(5):
            x, y = rnd.randint(12, 48) * s, rnd.randint(12, 48) * s
            d.ellipse([x, y, x + 5 * s, y + 7 * s], fill=(110, 180, 240, 255))
        light.save(out)
tags["tags"]["nordic_ores:washed_materials"] = washed
save("items.json", items, items_crlf)
save("recipes.json", recipes, recipes_crlf)
save("tags.json", tags, tags_crlf)

for lang, word in (("en", "Washed {}"), ("nb", "Renset {}")):
    d, crlf = load(f"lang/{lang}.json")
    strings = d["strings"]
    for wid in washed:
        metal = wid[len(M + "washed_"):]
        name = strings[f"item.nordic_ores.crushed_{metal}"].split(" ", 1)[1]
        strings[f"item.nordic_ores.washed_{metal}"] = word.format(name)
    save(f"lang/{lang}.json", d, crlf)

for name, mark in (("washer_controller", (110, 180, 240)), ("water_inlet_hatch", (60, 130, 200))):
    out = TEX / "blocks" / f"{name}.png"
    if not out.exists():
        frame = Image.open(TEX / "blocks" / "machine_frame.png").convert("RGBA")
        d, s = ImageDraw.Draw(frame), frame.width / 64
        if name == "washer_controller":  # a round window with water
            d.ellipse([14 * s, 14 * s, 50 * s, 50 * s], fill=mark + (255,), outline=(40, 40, 45, 255), width=max(1, int(3 * s)))
        else:  # a grate
            d.rectangle([14 * s, 14 * s, 50 * s, 50 * s], fill=mark + (255,))
            for y in range(20, 50, 10):
                d.rectangle([14 * s, y * s, 50 * s, (y + 3) * s], fill=(40, 40, 45, 255))
        frame.save(out)
print("ok", len(washed))
