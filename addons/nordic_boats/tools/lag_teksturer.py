"""Plassholderteksturer (16x16) for Nordic Boats. Ekte teksturer kommer fra GPT-runden (artifact «Missing textures»).
Kjør: python3 tools/lag_teksturer.py"""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw

R = Path(__file__).resolve().parent.parent / "src/textures/nordic_boats"
STAAL, MOERK, TRE, GUL, KLAR = (150, 154, 160, 255), (72, 76, 84, 255), (142, 98, 58, 255), (214, 160, 40, 255), (0, 0, 0, 0)
HVIT, ROED = (226, 224, 214, 255), (150, 52, 42, 255)


def tex(mappe, navn, bunn, tegn):
    im = Image.new("RGBA", (16, 16), bunn)
    tegn(ImageDraw.Draw(im))
    (R / mappe).mkdir(parents=True, exist_ok=True)
    if not (R / mappe / f"{navn}.png").exists():  # ferdige teksturer skrives ikke over
        im.save(R / mappe / f"{navn}.png")


def bord(mork, skjoter=()):
    """Bordganger: mørke linjer langs, og noen skjøter på tvers."""
    def tegn(d):
        for y in (3, 7, 11, 15):
            d.line([0, y, 15, y], fill=mork)
        for x, y in skjoter:
            d.line([x, y - 3, x, y], fill=mork)
    return tegn


def baat(farge, mast):
    def tegn(d):
        d.polygon([(0, 8), (15, 8), (12, 13), (2, 13)], fill=farge)
        d.line([0, 8, 15, 8], fill=TRE)
        if mast:
            d.rectangle([4, 4, 8, 7], fill=HVIT)
            d.line([11, 1, 11, 8], fill=MOERK)
        else:
            d.line([3, 3, 12, 12], fill=(196, 160, 110, 255))
    return tegn


tex("blocks", "row_wood", TRE, bord((112, 74, 42, 255), ((5, 3), (12, 7), (3, 11), (10, 15))))
tex("blocks", "row_seat", (176, 130, 84, 255), bord((146, 104, 64, 255)))
tex("blocks", "hull", HVIT, bord((192, 190, 180, 255)))
tex("blocks", "deck", (168, 124, 78, 255), bord((120, 84, 50, 255), ((8, 3), (2, 7), (11, 11), (5, 15))))
tex("blocks", "rail", (120, 80, 46, 255), lambda d: d.line([0, 4, 15, 4], fill=(148, 104, 64, 255)))
tex("blocks", "helm", (168, 124, 78, 255), lambda d: (d.ellipse([2, 2, 13, 13], outline=(74, 46, 26, 255), width=2), d.line([7, 2, 7, 13], fill=(74, 46, 26, 255)), d.line([2, 7, 13, 7], fill=(74, 46, 26, 255)), d.rectangle([6, 6, 9, 9], fill=GUL)))
tex("blocks", "engine", GUL, lambda d: (d.rectangle([0, 11, 15, 15], fill=MOERK), [d.line([x, 3, x, 9], fill=(150, 108, 24, 255)) for x in (3, 6, 9, 12)]))
tex("blocks", "fuel_box", MOERK, lambda d: (d.rectangle([1, 1, 14, 14], outline=STAAL), d.rectangle([3, 3, 12, 7], fill=(26, 26, 30, 255)), d.line([3, 10, 12, 10], fill=ROED)))
tex("blocks", "bilge_pump", STAAL, lambda d: (d.rectangle([0, 12, 15, 15], fill=MOERK), d.line([0, 4, 15, 4], fill=(180, 60, 46, 255))))
tex("items", "rowboat", KLAR, baat(TRE, False))
tex("items", "motorboat", KLAR, baat(HVIT, True))
tex("items", "boat_hook", KLAR, lambda d: (d.line([2, 14, 11, 5], fill=TRE, width=2), d.line([11, 5, 14, 2], fill=STAAL), d.arc([9, 2, 14, 8], 300, 130, fill=STAAL)))
tex("items", "cutter", KLAR, lambda d: (baat(HVIT, True)(d), d.rectangle([2, 2, 8, 7], fill=HVIT), d.rectangle([4, 3, 7, 5], fill=(120, 170, 200, 255))))
tex("items", "barge", KLAR, lambda d: (d.rectangle([0, 7, 15, 13], fill=HVIT), d.rectangle([2, 7, 13, 9], fill=TRE), d.line([0, 13, 15, 13], fill=MOERK)))
tex("items", "rope", KLAR, lambda d: [d.ellipse([2 + i, 3 + i, 13 - i, 12 - i], outline=(200, 176, 136, 255) if i % 2 == 0 else (150, 124, 86, 255)) for i in range(4)])
tex("blocks", "cabin", (206, 200, 186, 255), lambda d: [d.line([x, 0, x, 15], fill=(176, 168, 152, 255)) for x in (3, 7, 11, 15)])
tex("blocks", "lantern", (255, 226, 160, 255), lambda d: d.rectangle([5, 5, 10, 11], fill=(255, 246, 214, 255)))
tex("blocks", "lantern_red", (190, 34, 28, 255), lambda d: d.rectangle([5, 5, 10, 11], fill=(255, 92, 72, 255)))
tex("blocks", "lantern_green", (24, 140, 62, 255), lambda d: d.rectangle([5, 5, 10, 11], fill=(96, 236, 130, 255)))
tex("blocks", "lantern_cap", MOERK, lambda d: d.rectangle([0, 0, 15, 15], outline=STAAL))
tex("blocks", "cabin_window", (170, 214, 232, 70), lambda d: (d.rectangle([0, 0, 15, 15], outline=(206, 200, 186, 255), width=2), d.line([4, 10, 10, 4], fill=(240, 250, 255, 150))))


def kai(farge, opp, grunn=(92, 96, 104, 255)):
    """Kaiblokk: ramme, og en pil opp (laster båten) eller ned (losser)."""
    def tegn(d):
        d.rectangle([0, 0, 15, 15], outline=MOERK)
        d.rectangle([2, 2, 13, 13], outline=farge)
        y = (4, 8) if opp else (11, 7)
        d.polygon([(7.5, y[0]), (4, y[1]), (11, y[1])], fill=farge)
        d.rectangle([6, 7, 9, 11] if opp else [6, 4, 9, 8], fill=farge)
    return grunn, tegn


BLAA = (86, 160, 214, 255)
tex("blocks", "dock_loader", *kai(GUL, True))
tex("blocks", "dock_unloader", *kai(GUL, False))
tex("blocks", "dock_fluid_loader", *kai(BLAA, True))
tex("blocks", "dock_fluid_unloader", *kai(BLAA, False))
tex("blocks", "cargo_hatch", (168, 124, 78, 255), lambda d: (d.rectangle([0, 0, 15, 15], outline=MOERK), d.rectangle([3, 3, 12, 12], outline=(120, 84, 50, 255)), d.line([7, 3, 7, 12], fill=(120, 84, 50, 255)), d.rectangle([6, 6, 9, 8], fill=GUL)))
tex("blocks", "fluid_hatch", (168, 124, 78, 255), lambda d: (d.rectangle([0, 0, 15, 15], outline=MOERK), d.ellipse([3, 3, 12, 12], fill=BLAA, outline=MOERK)))
tex("blocks", "harbor_sign", (28, 74, 116, 255), lambda d: (d.rectangle([1, 1, 14, 8], outline=HVIT), d.rectangle([4, 4, 11, 5], fill=HVIT)))
tex("blocks", "steering_computer", MOERK, lambda d: (d.rectangle([2, 2, 13, 9], fill=(16, 48, 74, 255)), d.line([4, 7, 7, 4], fill=(110, 200, 240, 255)), d.line([7, 4, 11, 5], fill=(110, 200, 240, 255)), [d.rectangle([x, 12, x + 1, 13], fill=GUL) for x in (3, 7, 11)]))
tex("blocks", "sail", (222, 211, 184, 255), lambda d: [d.line([x, 0, x, 15], fill=(198, 185, 154, 255)) for x in (5, 11)])
tex("items", "sailboat", KLAR, lambda d: (d.polygon([(0, 10), (15, 10), (12, 14), (2, 14)], fill=HVIT), d.line([0, 10, 15, 10], fill=TRE), d.line([9, 0, 9, 9], fill=MOERK), d.polygon([(8, 1), (8, 8), (2, 8)], fill=(222, 211, 184, 255)), d.polygon([(10, 3), (10, 8), (14, 8)], fill=(222, 211, 184, 255))))

# Skummet i kjølvannet: hvite bobler og flekker som ligger flatt i vannet (effects.lua).
im = Image.new("RGBA", (32, 32), KLAR)
rng = random.Random("wake")
d = ImageDraw.Draw(im)
for _ in range(46):
    a, v, r = rng.uniform(0, math.tau), rng.random() ** 0.7 * 13, rng.uniform(0.8, 2.6)
    x, y = 16 + v * math.cos(a), 16 + v * math.sin(a)
    d.ellipse([x - r, y - r, x + r, y + r], fill=(246, 251, 255, rng.randrange(150, 256)))
(R / "effects").mkdir(parents=True, exist_ok=True)
im.save(R / "effects/wake.png")
