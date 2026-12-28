#!/usr/bin/env python3
"""Lager plassholderteksturer til boretårnene (punkt 711) av maskinrammen. Kjør fra addons/nordic_ores: python3 tools/lag_bor.py.
Skriver bare filer som mangler, så ferdige teksturer aldri overskrives."""
from pathlib import Path
from PIL import Image, ImageDraw

TEX = Path(__file__).resolve().parent.parent / "src" / "textures" / "nordic_ores" / "blocks"
DARK = (40, 40, 45, 255)
METAL = [(190, 190, 195, 255), (150, 185, 200, 255), (120, 225, 235, 255)]  # iron, chrome steel, diamond


def save(name, im):
    if not (TEX / f"{name}.png").exists():
        im.save(TEX / f"{name}.png")


base = Image.open(TEX / "machine_frame.png").convert("RGBA")
s = base.width / 64
for tier, metal in enumerate(METAL, 1):
    im = base.copy()
    d = ImageDraw.Draw(im)
    d.ellipse([13 * s, 13 * s, 51 * s, 51 * s], fill=DARK)  # a gauge with one lamp per tier
    for i in range(tier):
        x = (32 + (i - (tier - 1) / 2) * 11) * s
        d.ellipse([x - 4 * s, 28 * s, x + 4 * s, 36 * s], fill=metal)
    save(f"drill_controller_{tier}", im)
    im = Image.new("RGBA", base.size, DARK)
    d = ImageDraw.Draw(im)
    for i in range(-1, 5):  # slanted cutting edges
        d.polygon([(0, (i * 16 + 14) * s), (64 * s, (i * 16 - 2) * s), (64 * s, (i * 16 + 6) * s), (0, (i * 16 + 22) * s)], fill=metal)
    save(f"drill_head_{tier}", im)
im = Image.open(TEX / "item_output_hatch.png").convert("RGBA")
s = im.width / 64
d = ImageDraw.Draw(im)
for x, y, c in ((23, 25, 150), (33, 22, 120), (28, 34, 135), (38, 33, 165)):  # stones in the opening
    d.ellipse([x * s, y * s, (x + 9) * s, (y + 8) * s], fill=(c, c, c, 255), outline=DARK)
save("stone_hatch", im)
s = base.width / 64
im = Image.new("RGBA", base.size, (112, 116, 122, 255))
d = ImageDraw.Draw(im)
for x, c in ((0, (70, 73, 78, 255)), (14, (150, 154, 160, 255)), (54, (70, 73, 78, 255))):
    d.rectangle([x * s, 0, (x + 10) * s, 64 * s], fill=c)
for y in (0, 58):  # the joints
    d.rectangle([0, y * s, 64 * s, (y + 6) * s], fill=(60, 62, 66, 255))
save("drill_pipe", im)
