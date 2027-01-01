#!/usr/bin/env python3
"""Plassholderteksturer (64 x 64) for hammerverket og belgene. Krever Pillow. Kjør fra addon-mappa. GPT kan bytte dem ut (samme navn)."""
import random
from pathlib import Path
from PIL import Image, ImageDraw

UT = Path(__file__).resolve().parent.parent / "src/textures/nordic_smithing/blocks"


def flate(farge, frø, støy=10):
    r = random.Random(frø)
    b = Image.new("RGBA", (64, 64))
    for x in range(64):
        for y in range(64):
            d = r.randint(-støy, støy)
            b.putpixel((x, y), tuple(max(0, min(255, c + d)) for c in farge) + (255,))
    return b, ImageDraw.Draw(b)


def nagler(d, steder, farge="#2c2e33"):
    for x, y in steder:
        d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=farge)
        d.point((x - 1, y - 1), fill="#c8ccd2")


HJØRNER = [(5, 5), (58, 5), (5, 58), (58, 58)]

# Ramme: trestokker med jernbånd
b, d = flate((112, 78, 48), 1)
for x in (0, 16, 32, 48):
    d.line((x, 0, x, 63), fill="#4a321e", width=2)
for y in (6, 50):
    d.rectangle((0, y, 63, y + 7), fill="#4c4f57", outline="#33353b")
    nagler(d, [(8, y + 4), (24, y + 4), (40, y + 4), (56, y + 4)])
if not (UT / "press_frame.png").exists(): b.save(UT / "press_frame.png")  # ferdige teksturer skrives ikke over

# Hammerhode: smidd jern med lyse kanter
b, d = flate((78, 82, 92), 2)
d.rectangle((0, 0, 63, 63), outline="#33353b", width=3)
d.rectangle((14, 0, 49, 63), fill="#5c616c", outline="#383b42")
d.line((16, 1, 16, 62), fill="#8a909c", width=2)
d.rectangle((14, 48, 49, 63), fill="#747a86", outline="#383b42")
nagler(d, HJØRNER)
if not (UT / "press_hammer.png").exists(): b.save(UT / "press_hammer.png")  # ferdige teksturer skrives ikke over

# Ambolt: murt fot med glød foran, blank slagflate på toppen
b = Image.open(UT / "smelter_bricks.png").convert("RGBA").resize((64, 64))
d = ImageDraw.Draw(b)
d.rectangle((0, 0, 63, 15), fill="#5b5f68", outline="#33353b")
d.line((1, 2, 62, 2), fill="#9aa0ab", width=2)
d.rectangle((18, 28, 45, 52), fill="#2a1a12", outline="#33353b", width=2)
for i, f in enumerate(("#8c2f12", "#d2571b", "#f7a53a")):
    d.rectangle((22 + i * 3, 42 + i * 3, 41 - i * 3, 50), fill=f)
if not (UT / "press_anvil.png").exists(): b.save(UT / "press_anvil.png")  # ferdige teksturer skrives ikke over
# Siden der delene kommer ut: samme fot med en renne av jern
d.rectangle((14, 24, 49, 56), fill="#33353b", outline="#2c2e33", width=2)
d.polygon([(20, 28), (43, 28), (47, 54), (16, 54)], fill="#848a96", outline="#4b4f58")
for y in (34, 41, 48):
    d.line((24, y - 3, 32, y, 39, y - 3), fill="#33353b", width=2)
if not (UT / "press_anvil_out.png").exists(): b.save(UT / "press_anvil_out.png")  # ferdige teksturer skrives ikke over
b, d = flate((104, 109, 119), 3, 6)
d.rectangle((0, 0, 63, 63), outline="#383b42", width=4)
d.rectangle((14, 14, 49, 49), fill="#848a96", outline="#4b4f58")
nagler(d, HJØRNER)
if not (UT / "press_anvil_top.png").exists(): b.save(UT / "press_anvil_top.png")  # ferdige teksturer skrives ikke over

# Belger: treramme med lærfolder, og en stålvifte
b, d = flate((112, 78, 48), 4)
d.rectangle((0, 0, 63, 63), outline="#4a321e", width=4)
for i in range(6):
    y = 8 + i * 8
    d.rectangle((8, y, 55, y + 7), fill="#8f5a34" if i % 2 else "#744526", outline="#4a2c18")
d.rectangle((26, 26, 37, 37), fill="#4c4f57", outline="#2c2e33")
if not (UT / "bellows.png").exists(): b.save(UT / "bellows.png")  # ferdige teksturer skrives ikke over
b, d = flate((150, 157, 166), 5, 6)
d.rectangle((0, 0, 63, 63), outline="#565c66", width=4)
d.ellipse((8, 8, 55, 55), fill="#23262b", outline="#565c66", width=3)
for v in range(0, 360, 60):
    d.pieslice((12, 12, 51, 51), v, v + 32, fill="#aab1bb")
d.ellipse((27, 27, 36, 36), fill="#565c66")
nagler(d, HJØRNER)
if not (UT / "steel_blower.png").exists(): b.save(UT / "steel_blower.png")  # ferdige teksturer skrives ikke over
