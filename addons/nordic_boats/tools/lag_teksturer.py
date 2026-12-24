"""Plassholderteksturer (16x16) for Nordic Boats. Ekte teksturer kommer fra GPT-runden (artifact «Missing textures»).
Kjør: python3 tools/lag_teksturer.py"""
from pathlib import Path
from PIL import Image, ImageDraw

R = Path(__file__).resolve().parent.parent / "src/textures/nordic_boats"
STAAL, MOERK, TRE, GUL, KLAR = (150, 154, 160, 255), (72, 76, 84, 255), (142, 98, 58, 255), (214, 160, 40, 255), (0, 0, 0, 0)
HVIT, ROED = (226, 224, 214, 255), (150, 52, 42, 255)


def tex(mappe, navn, bunn, tegn):
    im = Image.new("RGBA", (16, 16), bunn)
    tegn(ImageDraw.Draw(im))
    (R / mappe).mkdir(parents=True, exist_ok=True)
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
