"""Placeholder textures for Nordic Bifrost (64x64), drawn here from scratch: dark steel, white panels and small lights, like a data centre.
Files that exist are never overwritten (GPT replaces them). Called by lag_data.py."""
import random
from PIL import Image, ImageDraw

DARK, STEEL, LIGHT, TEAL, BLUE, AMBER = "#171c22", "#46525e", "#d5dbe0", "#48e0b4", "#4aa8ff", "#ffb648"
TIER = ["#7fd48a", "#4aa8ff", "#b07cff", "#ffb648"]


def sheet(color, mode="RGB"):
    im = Image.new(mode, (64, 64), color)
    return im, ImageDraw.Draw(im)


def frame(d, light, dark):
    d.line([(0, 63), (0, 0), (63, 0)], fill=light, width=2)
    d.line([(1, 63), (63, 63), (63, 1)], fill=dark, width=2)


def steel():
    im, d = sheet(STEEL)
    frame(d, "#62707d", "#2a323a")
    return im, d


def panel():
    im, d = sheet(LIGHT)
    d.line([(0, 31), (63, 31)], fill="#aeb7bf"), d.line([(0, 32), (63, 32)], fill="#eef2f5")
    for x in (5, 58):
        for y in (5, 26, 37, 58): d.point([(x, y), (x + 1, y)], fill="#8b959e")
    d.rectangle([0, 0, 63, 63], outline="#b3bcc4")
    return im


def floor_tile():
    im, d = sheet("#a3adb6")
    for x in range(8, 58, 8):
        for y in range(8, 58, 8): d.rectangle([x, y, x + 2, y + 2], fill="#737e88")
    frame(d, "#c0c9d0", "#7c8791")
    return im


def ceiling_lamp():
    im, d = sheet("#c3cbd2")
    d.rectangle([6, 6, 57, 57], fill="#f6fbff", outline="#99a4ad")
    d.line([(6, 32), (57, 32)], fill="#d6e4ee")
    return im


def glass():
    im, d = sheet((170, 215, 235, 34), "RGBA")
    d.rectangle([0, 0, 63, 63], outline=(58, 68, 78, 255), width=3)
    d.line([(12, 50), (50, 12)], fill=(255, 255, 255, 60), width=3), d.line([(22, 52), (52, 22)], fill=(255, 255, 255, 36), width=2)
    return im


def rack(kind):
    """A rack front: drives with a row of lights each, or blades with fans behind a mesh."""
    rnd = random.Random(kind)
    im, d = sheet("#2a333d")
    d.rectangle([0, 0, 4, 63], fill="#56636f"), d.rectangle([59, 0, 63, 63], fill="#56636f")
    for n in range(4):
        y = 2 + n * 15
        d.rectangle([6, y, 57, y + 13], fill="#3c4854", outline="#1a2027")
        if kind == "disk":
            for k in range(6):
                x = 8 + k * 7
                d.rectangle([x, y + 2, x + 5, y + 11], fill="#5a6875", outline="#232b33")
                d.rectangle([x + 2, y + 9, x + 3, y + 10], fill=TEAL if rnd.random() < .8 else AMBER)
            d.rectangle([51, y + 3, 55, y + 4], fill=BLUE), d.rectangle([51, y + 7, 55, y + 8], fill=TEAL)
        else:
            for k in range(2):
                x = 8 + k * 17
                d.rectangle([x, y + 2, x + 14, y + 11], fill="#1c242c")
                for a in range(0, 14, 3):
                    for b in range(0, 10, 3): d.point((x + 1 + a, y + 3 + b), fill="#6f7f8d")
            d.rectangle([44, y + 2, 55, y + 5], fill="#0c2c40")
            d.rectangle([44, y + 2, 44 + rnd.randint(3, 11), y + 5], fill=BLUE)
            for k in range(4): d.rectangle([44 + k * 3, y + 9, 45 + k * 3, y + 10], fill=rnd.choice([TEAL, TEAL, BLUE, AMBER]))
    return im


def rack_side():
    im, d = steel()
    for y in range(12, 54, 6): d.rectangle([14, y, 49, y + 2], fill=DARK)
    return im


def inlet(high):
    im, d = sheet("#454f59")
    frame(d, "#616d78", DARK)
    for k in range(-64, 64, 16): d.polygon([(k, 63), (k + 8, 63), (k + 16, 55), (k + 8, 55)], fill="#e2b32c" if high else "#7d8891")
    d.ellipse([15, 9, 48, 42], fill=DARK, outline="#b9c2ca", width=2)
    for p in ([(31, 16)], [(23, 29)], [(39, 29)]) if high else ([(25, 25)], [(37, 25)]): d.ellipse([p[0][0] - 3, p[0][1] - 3, p[0][0] + 4, p[0][1] + 4], fill="#d98b4a")
    d.polygon([(54, 6), (48, 17), (52, 17), (49, 27), (58, 14), (54, 14), (57, 6)], fill="#ffd84a" if high else "#c9d2d9")
    return im


def screen(lines):
    im, d = steel()
    d.rectangle([5, 5, 58, 46], fill="#0b1b24", outline="#0a0d10", width=2)
    lines(d)
    for x in range(12, 52, 6): d.rectangle([x, 52, x + 3, 55], fill="#6c7884")
    return im


def terminal_lines(d):
    for y in range(3):
        for x in range(6):
            d.rectangle([9 + x * 8, 10 + y * 11, 14 + x * 8, 17 + y * 11], fill=[TEAL, "#1f5a6b", BLUE, "#1f5a6b", "#2f7f8f", AMBER][(x * 2 + y * 3) % 6])


def controller():
    im, d = steel()
    d.rectangle([3, 7, 60, 56], fill="#0b1218", outline="#55616c")
    return im


def hatch():
    im, d = sheet(LIGHT)
    d.rectangle([8, 8, 55, 55], fill="#3b4651", outline="#7e8993", width=2)
    for y in range(14, 50, 8): d.line([(11, y), (52, y)], fill="#55626f", width=2)
    d.rectangle([24, 48, 39, 51], fill=TEAL), d.rectangle([0, 0, 63, 63], outline="#b3bcc4")
    return im


def access():
    im, d = sheet(LIGHT)
    d.rectangle([0, 0, 63, 63], outline="#b3bcc4")
    for r in (22, 15, 8): d.arc([32 - r, 38 - r, 32 + r, 38 + r], 215, 325, fill="#2f7fc4", width=4)
    d.ellipse([28, 36, 36, 44], fill=TEAL)
    return im


def assembler(top=False):
    im, d = steel()
    d.rectangle([7, 7, 56, 56], fill="#39444f", outline="#7c8a96", width=2)
    for x in range(3):
        for y in range(3): d.rectangle([13 + x * 13, 13 + y * 13, 23 + x * 13, 23 + y * 13], fill="#5b6a77" if (x, y) != (1, 1) else TEAL if top else BLUE, outline="#232b33")
    return im


def port(out):
    im, d = steel()
    d.ellipse([10, 10, 53, 53], fill=DARK, outline=AMBER if out else TEAL, width=3)
    tip, tail = (16, 46) if out else (46, 16)
    d.polygon([(32, tip), (44, 32), (20, 32)], fill=AMBER if out else TEAL), d.rectangle([28, min(32, tail), 36, max(32, tail)], fill=AMBER if out else TEAL)
    return im


def dock():
    im, d = steel()
    d.ellipse([8, 8, 55, 55], fill="#8fa2b0", outline="#c9d4dc", width=3), d.ellipse([18, 18, 45, 45], fill=DARK)
    for p in ((4, 4), (54, 4), (4, 54), (54, 54)): d.rectangle([p[0], p[1], p[0] + 5, p[1] + 5], fill=BLUE)
    return im


def cable():
    im, d = sheet("#20272e")
    for y in range(6, 64, 16): d.rectangle([0, y, 63, y + 3], fill="#1aa37c"), d.rectangle([0, y + 8, 63, y + 9], fill="#11161b")
    return im


def curtain():
    im, d = sheet("#b9dbe6")
    d.line([(20, 0), (20, 63)], fill="#e6f5fa", width=8), d.line([(50, 0), (50, 63)], fill="#9cc4d2", width=6)
    return im


BLOCKS = {
    "panel": panel, "floor_tile": floor_tile, "ceiling_lamp": ceiling_lamp, "hall_glass": glass, "data_cable": cable, "strip_curtain": curtain,
    "disk_rack_front": lambda: rack("disk"), "compute_rack_front": lambda: rack("cpu"), "rack_side": rack_side, "hall_controller": controller,
    "power_inlet": lambda: inlet(False), "power_inlet_hv": lambda: inlet(True), "terminal_front": lambda: screen(terminal_lines), "steel": lambda: steel()[0],
    "goods_hatch": hatch, "access_point": access, "assembler": assembler, "assembler_top": lambda: assembler(True),
    "importer": lambda: port(False), "exporter": lambda: port(True), "pipe_dock": dock,
}


def disk(tier):
    im, d = sheet((0, 0, 0, 0), "RGBA")
    d.rounded_rectangle([12, 6, 51, 57], 4, fill="#39434e", outline=DARK, width=2)
    d.rectangle([17, 11, 46, 30], fill="#c9d2d9", outline="#7e8993")
    d.rectangle([17, 11, 46, 16], fill=TIER[tier - 1])
    for k in range(tier): d.rectangle([18 + k * 7, 21, 22 + k * 7, 26], fill=TIER[tier - 1], outline=DARK)
    for x in range(17, 46, 5): d.rectangle([x, 51, x + 2, 57], fill="#e0b44a")
    d.ellipse([42, 42, 46, 46], fill=TEAL)
    return im


def processor(tier):
    im, d = sheet((0, 0, 0, 0), "RGBA")
    for k in range(14, 52, 6):
        for box in ([k, 6, k + 2, 57], [6, k, 57, k + 2]): d.rectangle(box, fill="#e0b44a")
    d.rectangle([11, 11, 52, 52], fill="#1f4a3a", outline=DARK, width=2)
    d.rectangle([18, 18, 45, 45], fill="#c9d2d9", outline="#7e8993", width=2)
    d.rectangle([22, 22, 41, 41], fill=TIER[tier - 1])
    for k in range(tier): d.rectangle([24 + (k % 2) * 9, 24 + (k // 2) * 9, 30 + (k % 2) * 9, 30 + (k // 2) * 9], fill=DARK)
    return im


def recipe_card():
    im, d = sheet((0, 0, 0, 0), "RGBA")
    d.rounded_rectangle([8, 14, 55, 49], 3, fill=LIGHT, outline="#7e8993", width=2)
    for x in range(3):
        for y in range(3): d.rectangle([13 + x * 8, 19 + y * 8, 18 + x * 8, 24 + y * 8], outline="#2f7fc4")
    d.rectangle([42, 24, 50, 39], fill="#e0b44a", outline="#8a6a1c")
    return im


def tablet():
    im, d = sheet((0, 0, 0, 0), "RGBA")
    d.rounded_rectangle([10, 4, 53, 59], 5, fill="#2c343d", outline=DARK, width=2)
    d.rectangle([14, 9, 49, 51], fill="#0b1b24")
    for y in range(4):
        for x in range(4): d.rectangle([17 + x * 8, 13 + y * 9, 22 + x * 8, 19 + y * 9], fill=[TEAL, "#1f5a6b", BLUE, AMBER][(x + y * 3) % 4])
    d.ellipse([29, 53, 34, 57], fill="#6c7884")
    return im


ITEMS = {**{f"disk_{t}": (lambda t=t: disk(t)) for t in range(1, 5)}, **{f"processor_{t}": (lambda t=t: processor(t)) for t in range(1, 5)},
         "recipe_card": recipe_card, "tablet": tablet}


def write(folder):
    for kind, table in (("blocks", BLOCKS), ("items", ITEMS)):
        (folder / kind).mkdir(parents=True, exist_ok=True)
        for name, draw in table.items():
            p = folder / kind / f"{name}.png"
            if not p.exists(): draw().save(p)
