"""Teksturene som kom med 0.5.0 (punkt 799 og 765), 64x64: platene, vogna med kiste, vognkroken og skinnetanga (også til togene i Nordic Rails).
Tegnes åtte ganger så stort og krympes. Kjør: python3 tools/lag_teksturer_vogner_050.py"""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ADDONS = Path(__file__).resolve().parents[2]
CART = ADDONS / "nordic_rails/src/textures/nordic_rails"
S = 8  # hvor mye større det tegnes
DARK, STEEL, LIGHT = (44, 47, 54), (122, 127, 137), (184, 189, 198)
WOOD, WOOD_L = (142, 86, 44), (190, 124, 70)
YELLOW, YELLOW_L = (222, 160, 28), (252, 212, 84)


def canvas(color=(0, 0, 0, 0)):
    im = Image.new("RGBA", (64 * S, 64 * S), color)
    return im, ImageDraw.Draw(im)


def save(im, path):
    im.resize((64, 64), Image.LANCZOS).save(path)
    print(path.relative_to(ADDONS))


def noise(im, amount=9, seed=1):
    rnd, px = random.Random(seed), im.load()
    for x in range(0, im.width, S):
        for y in range(0, im.height, S):
            d = rnd.randint(-amount, amount)
            for i in range(S):
                for k in range(S):
                    r, g, b, a = px[x + i, y + k]
                    px[x + i, y + k] = (max(0, min(255, r + d)), max(0, min(255, g + d)), max(0, min(255, b + d)), a)


def rect(d, box, fill, light=None, dark=None, w=1.2):
    x1, y1, x2, y2 = [v * S for v in box]
    d.rectangle([x1, y1, x2, y2], fill=fill)
    w = int(w * S)
    if light:
        d.rectangle([x1, y1, x2, y1 + w], fill=light), d.rectangle([x1, y1, x1 + w, y2], fill=light)
    if dark:
        d.rectangle([x1, y2 - w, x2, y2], fill=dark), d.rectangle([x2 - w, y1, x2, y2], fill=dark)


def dot(d, x, y, r, fill):
    d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=fill)


def bar(d, pts, width, fill):
    p = [(x * S, y * S) for x, y in pts]
    d.line(p, fill=fill, width=int(width * S), joint="curve")
    for x, y in pts:
        dot(d, x, y, width / 2, fill)


def rod(d, pts, width, fill, light):
    bar(d, pts, width, fill)
    bar(d, [(x - width * 0.18, y - width * 0.18) for x, y in pts], width * 0.35, light)


def outline(im, width=1.3):
    a = im.getchannel("A").point(lambda v: 255 if v > 90 else 0)
    big = a.filter(ImageFilter.MaxFilter(int(width * S) * 2 + 1))
    out = Image.new("RGBA", im.size, (28, 26, 30, 255))
    out.putalpha(big)
    return Image.alpha_composite(out, im)


# Platene: bare midten (18-46) av teksturen synes ovenfra, stripa nederst synes på sidene.
def plate(name, draw, seed):
    im, d = canvas((92, 97, 106, 255))
    rect(d, (17, 17, 47, 47), (112, 117, 126), LIGHT, DARK)
    for x in (21, 43):
        for y in (21, 43):
            dot(d, x, y, 1.5, DARK), dot(d, x - 0.4, y - 0.4, 0.8, LIGHT)
    draw(d)
    noise(im, 6, seed)
    save(im, CART / "blocks" / f"{name}.png")


def power(on):
    fill, light = ((255, 176, 40), (255, 236, 150)) if on else ((104, 74, 44), (128, 96, 62))

    def draw(d):
        rect(d, (24, 24, 40, 40), (52, 50, 54), DARK, STEEL)
        p = [(34, 25), (27, 33.5), (31.5, 33.5), (30, 39), (37, 30.5), (32.5, 30.5)]
        d.polygon([(x * S, y * S) for x, y in p], fill=fill)
        d.line([(33.3 * S, 26.5 * S), (28.5 * S, 32.6 * S)], fill=light, width=S)
    return draw


def brake(on):
    fill, light = ((190, 48, 38), (236, 110, 92)) if on else ((66, 104, 66), (110, 150, 104))

    def draw(d):
        for x in (23, 30, 37):
            rect(d, (x, 24, x + 4, 40), fill, light, DARK, 0.8)
    return draw


def detector(d):
    dot(d, 32, 32, 9, DARK), dot(d, 32, 32, 7.6, STEEL), dot(d, 32, 32, 5.4, (46, 104, 150)), dot(d, 30.6, 30.6, 2.6, (128, 200, 236))


def chest():
    im, d = canvas(WOOD + (255,))
    for i, y in enumerate(range(0, 64, 13)):
        rect(d, (0, y, 63.9, y + 12.6), [(150, 94, 50), (134, 80, 42), (158, 102, 56)][i % 3], WOOD_L, (84, 48, 26), 0.9)
    for box in ((0, 0, 63.9, 5), (0, 59, 63.9, 63.9), (0, 0, 5, 63.9), (59, 0, 63.9, 63.9), (0, 24, 63.9, 29)):
        rect(d, box, (96, 101, 110), LIGHT, DARK, 0.9)
    rect(d, (27, 21, 37, 35), STEEL, LIGHT, DARK), dot(d, 32, 27, 1.8, DARK), rect(d, (31.2, 27, 32.8, 31.5), DARK)
    noise(im, 7, 5)
    save(im, CART / "blocks" / "cart_chest.png")


def chest_cart():
    """Ikonet til gruvevogna, med kista oppi."""
    base = Image.open(CART / "items" / "minecart.png").convert("RGBA").resize((64 * S, 64 * S), Image.NEAREST)
    im, d = canvas()
    rect(d, (13, 3, 51, 20), WOOD, WOOD_L, (84, 48, 26))
    rect(d, (13, 9, 51, 11), (84, 48, 26))
    for x in (13, 46):
        rect(d, (x, 3, x + 5, 20), STEEL, LIGHT, DARK, 0.8)
    rect(d, (28, 7, 36, 14), STEEL, LIGHT, DARK, 0.9), dot(d, 32, 10.5, 1.3, DARK)
    save(Image.alpha_composite(outline(im), base), CART / "items" / "chest_minecart.png")


def hook():
    im, d = canvas()
    rod(d, [(14, 12), (31, 29)], 6, STEEL, LIGHT)
    d.ellipse([5 * S, 4 * S, 20 * S, 19 * S], outline=STEEL, width=4 * S)
    d.arc([6 * S, 5 * S, 19 * S, 18 * S], 170, 290, fill=LIGHT, width=int(1.4 * S))
    curve = [(38 + 13 * math.cos(a / 10), 41 + 13 * math.sin(a / 10)) for a in range(-24, 24)]
    rod(d, [(31, 29)] + curve + [(28, 45)], 6, STEEL, LIGHT)
    save(outline(im), CART / "items" / "cart_hook.png")


def tongs(path, arm, arm_light, wide):
    """Skinnetang: to armer i kryss med trehåndtak som griper om et stykke skinne. Den legger, løfter og tar opp."""
    im, d = canvas()
    # skinnestykket, sett litt ovenfra
    d.polygon([(x * S, y * S) for x, y in ((6, 50), (46, 50), (58, 44), (18, 44))], fill=LIGHT)
    d.polygon([(x * S, y * S) for x, y in ((6, 50), (46, 50), (46, 53), (6, 53))], fill=STEEL)
    d.polygon([(x * S, y * S) for x, y in ((9, 53), (43, 53), (43, 57), (9, 57))], fill=DARK)
    d.polygon([(x * S, y * S) for x, y in ((5, 57), (47, 57), (47, 60.5), (5, 60.5))], fill=STEEL)
    d.polygon([(x * S, y * S) for x, y in ((46, 50), (58, 44), (58, 47), (46, 53))], fill=(92, 97, 106))
    d.polygon([(x * S, y * S) for x, y in ((47, 57), (59, 51), (59, 54.5), (47, 60.5))], fill=(92, 97, 106))
    # armene, i kryss ved bolten
    for s in (1, -1):
        rod(d, [(32 + s * wide, 13), (32, 30), (32 - s * 13, 39), (32 - s * 13, 46), (32 - s * 8, 49)], 5, arm, arm_light)
    for s in (1, -1):
        rod(d, [(32 + s * (wide + 4), 6), (32 + s * wide, 13.5)], 7, WOOD, WOOD_L)
    dot(d, 32, 30, 4.6, DARK), dot(d, 32, 30, 3.4, STEEL), dot(d, 31.2, 29.2, 1.5, LIGHT)
    save(outline(im), path)


def motor():
    im, d = canvas((84, 88, 98, 255))
    rect(d, (0, 0, 63.9, 63.9), (96, 101, 110), LIGHT, DARK, 3)
    for x in (9, 55):
        for y in (9, 55):
            dot(d, x, y, 2.4, DARK), dot(d, x - 0.5, y - 0.5, 1.2, LIGHT)
    rod(d, [(32, 52), (32, 34), (20, 14)], 6, STEEL, LIGHT)
    rod(d, [(32, 34), (44, 14)], 6, YELLOW, YELLOW_L)
    dot(d, 32, 34, 6, DARK), dot(d, 32, 34, 4.4, (255, 176, 40))
    noise(im, 6, 7)
    save(im, CART / "blocks" / "switch_motor.png")


motor()
plate("powered_rail", power(True), 1)
plate("powered_rail_off", power(False), 1)
plate("brake_rail", brake(True), 2)
plate("brake_rail_off", brake(False), 2)
plate("detector_rail", detector, 3)
chest()
chest_cart()
hook()
tongs(CART / "items" / "rail_tool.png", STEEL, LIGHT, 14)
tongs(ADDONS / "nordic_rails/src/textures/nordic_rails/items/track_layer.png", YELLOW, YELLOW_L, 19)
