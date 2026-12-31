#!/usr/bin/env python3
"""Lager blocks.json, items.json, recipes.json, categories.json og plassholderteksturene (bare de som mangler) for Nordic Environment.
Kjør: python3 addons/nordic_environment/tools/lag_data.py"""
import json
import random
from pathlib import Path

from PIL import Image, ImageDraw

SRC = Path(__file__).resolve().parent.parent / "src"
P = "nordic_environment:"
CAT = P + "environment"
TUBE = [[0.125, 0, 0.125, 0.875, 1, 0.25], [0.125, 0, 0.75, 0.875, 1, 0.875], [0.125, 0, 0.25, 0.25, 1, 0.75], [0.75, 0, 0.25, 0.875, 1, 0.75]]

BLOCK = {"category": CAT, "hardness": 1.5, "tool": "pickaxe", "tier": 0, "sound": "stone", "shape": "boxes"}
blocks = [
    {"id": P + "chimney", **BLOCK, "color": "#7a4a3a", "boxes": TUBE, "shape_full": "base:stone_bricks", "textures": {"all": P + "chimney"}},
    {"id": P + "chimney_filter", **BLOCK, "color": "#8a8f92", "boxes": [[0, 0.0625, 0, 1, 0.9375, 1], [0.125, 0, 0.125, 0.875, 1, 0.875]], "textures": {"all": P + "chimney_filter"}},
]
items = [
    {"id": P + "soot_pile", "category": CAT, "color": "#262422", "texture": P + "soot_pile"},
    {"id": P + "mask", "category": CAT, "color": "#5b6b58", "texture": P + "mask", "stack": 1, "equip": "head", "worn": {"color": "#5b6b58"}},
    {"id": P + "air_meter", "category": CAT, "color": "#c08a3a", "texture": P + "air_meter", "stack": 1},
]


def shaped(name, count, pattern, key):
    return {"id": P + name, "type": "shaped", "station": "base:workbench", "pattern": pattern, "key": key, "result": {"item": P + name, "count": count}}


recipes = [
    shaped("chimney", 4, ["B B", "B B", "B B"], {"B": "base:stone_bricks"}),
    shaped("chimney_filter", 1, ["IWI", "WCW", "IWI"], {"I": "base:iron_ingot", "W": "base:wool", "C": P + "chimney"}),
    shaped("mask", 1, ["LLL", "WGW", " C "], {"L": "base:leather", "W": "base:wool", "G": "base:glass", "C": "base:coal"}),
    shaped("air_meter", 1, [" G ", "IWI", " C "], {"G": "base:glass", "I": "base:iron_ingot", "W": "base:wool", "C": "base:copper_ingot"}),
    {"id": P + "coal_from_soot", "type": "process", "ingredients": [{"item": P + "soot_pile", "count": 4}], "result": {"item": "base:coal", "count": 1}},
]


def shade(c, d):
    return tuple(max(0, min(255, v + d)) for v in c) + (255,)


def noise(img, c, rnd, amount=10):
    for y in range(32):
        for x in range(32):
            img.putpixel((x, y), shade(c, rnd.randint(-amount, amount)))


def picture(name, kind):
    folder = SRC / "textures" / "nordic_environment" / kind
    path = folder / (name + ".png")
    if path.exists():
        return
    folder.mkdir(parents=True, exist_ok=True)
    rnd = random.Random(name)
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if name == "chimney":
        noise(img, (122, 74, 58), rnd)
        for row in range(4):
            d.line([(0, row * 8), (31, row * 8)], fill=shade((70, 60, 56), 0))
            for x in range(row % 2 * 8, 32, 16):
                d.line([(x, row * 8), (x, row * 8 + 7)], fill=shade((70, 60, 56), 0))
    elif name == "chimney_filter":
        noise(img, (138, 143, 146), rnd, 6)
        for y in range(5, 28, 4):
            d.line([(4, y), (27, y)], fill=shade((60, 62, 64), 0), width=2)
        d.rectangle([0, 0, 31, 31], outline=shade((90, 94, 96), 0))
    elif name == "soot_pile":
        for _ in range(260):
            x = int(rnd.gauss(16, 6))
            y = 26 - int(abs(rnd.gauss(0, 5)) * max(0, 1 - abs(x - 16) / 15))
            if 0 <= x < 31 and 0 <= y < 31:
                d.rectangle([x, y, x + 1, y + 1], fill=shade((38, 36, 34), rnd.randint(-14, 26)))
    elif name == "mask":
        d.ellipse([5, 3, 26, 25], fill=shade((91, 107, 88), 0), outline=shade((50, 60, 50), 0))
        d.rounded_rectangle([8, 8, 23, 15], 3, fill=shade((150, 190, 200), 0), outline=shade((40, 46, 42), 0))
        d.ellipse([11, 18, 20, 28], fill=shade((60, 64, 62), 0), outline=shade((30, 32, 30), 0))
        d.line([(13, 23), (18, 23)], fill=shade((140, 144, 140), 0))
    elif name == "air_meter":
        d.rounded_rectangle([6, 4, 25, 28], 3, fill=shade((192, 138, 58), 0), outline=shade((96, 66, 26), 0))
        d.ellipse([9, 7, 22, 20], fill=shade((236, 230, 212), 0), outline=shade((70, 60, 50), 0))
        d.line([(15, 14), (19, 9)], fill=shade((190, 40, 30), 0), width=2)
        d.rectangle([11, 23, 20, 25], fill=shade((60, 50, 40), 0))
    img.save(path)


def write(name, data):
    (SRC / name).write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


write("blocks.json", {"blocks": blocks})
write("items.json", {"items": items})
write("recipes.json", {"recipes": recipes})
write("categories.json", {"categories": [{"id": CAT, "icon": P + "chimney", "order": 78}]})
for b in blocks:
    picture(b["id"].split(":")[1], "blocks")
for i in items:
    picture(i["id"].split(":")[1], "items")
