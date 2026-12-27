"""Plassholderteksturer (16x16) for Nordic Trains. Ekte teksturer kommer fra GPT-runden (artifact «Missing textures»).
Kjør: python3 tools/lag_teksturer.py"""
from pathlib import Path
from PIL import Image, ImageDraw

R = Path(__file__).resolve().parent.parent / "src/textures/nordic_trains"
STAAL, MOERK, TRE, GUL, KLAR = (150, 154, 160, 255), (72, 76, 84, 255), (94, 70, 48, 255), (214, 160, 40, 255), (0, 0, 0, 0)


def tex(mappe, navn, bunn, tegn=None, ramme=True):
    im = Image.new("RGBA", (16, 16), bunn)
    d = ImageDraw.Draw(im)
    if ramme and bunn[3]:
        d.rectangle([0, 0, 15, 15], outline=tuple(max(0, c - 30) for c in bunn[:3]) + (255,))
    if tegn:
        tegn(d)
    (R / mappe).mkdir(parents=True, exist_ok=True)
    if not (R / mappe / f"{navn}.png").exists():  # ferdige teksturer skrives ikke over
        im.save(R / mappe / f"{navn}.png")


def prikker(d):
    for i in range(48):
        x, y, f = i * 7 % 16, i * 11 % 16, 95 + i * 13 % 50
        d.point([x, y], fill=(f, f - 3, f - 9, 255))


def vogn(boggier):
    def tegn(d):
        d.rectangle([0, 6, 15, 8], fill=TRE)
        d.rectangle([0, 9, 15, 9], fill=MOERK)
        for x in boggier:
            d.ellipse([x, 10, x + 3, 13], fill=STAAL)
    return tegn


tex("blocks", "ballast", (119, 115, 108, 255), prikker, ramme=False)
tex("blocks", "sleeper", TRE, lambda d: [d.line([0, y, 15, y], fill=(78, 58, 40, 255)) for y in (4, 9, 13)], ramme=False)
tex("blocks", "deck", TRE, lambda d: [d.line([0, y, 15, y], fill=(70, 52, 36, 255)) for y in (4, 8, 12)])
tex("blocks", "coupler", MOERK, lambda d: (d.rectangle([5, 5, 10, 10], fill=STAAL), d.rectangle([7, 7, 8, 8], fill=(30, 30, 34, 255))))
tex("blocks", "frame", (92, 96, 104, 255))
tex("blocks", "motor", GUL, lambda d: [d.line([x, 3, x, 12], fill=MOERK) for x in (4, 7, 10)])
tex("blocks", "driver_seat", (60, 74, 92, 255), lambda d: d.rectangle([3, 3, 12, 6], fill=(170, 60, 50, 255)))
tex("items", "track", KLAR, lambda d: ([d.rectangle([1, y, 14, y + 1], fill=TRE) for y in (2, 7, 12)], d.rectangle([3, 0, 4, 15], fill=STAAL), d.rectangle([11, 0, 12, 15], fill=STAAL)))
tex("items", "track_layer", KLAR, lambda d: (d.rectangle([2, 6, 13, 9], fill=STAAL), d.rectangle([3, 10, 4, 14], fill=TRE), d.rectangle([11, 10, 12, 14], fill=TRE), d.rectangle([6, 2, 9, 5], fill=GUL)))
tex("items", "switch_key", KLAR, lambda d: (d.rectangle([7, 4, 8, 14], fill=GUL), d.ellipse([4, 0, 11, 6], outline=GUL)))
tex("items", "wrench", KLAR, lambda d: (d.line([4, 14, 10, 5], fill=STAAL, width=3), d.arc([7, 0, 14, 7], 20, 280, fill=STAAL, width=2)))
tex("items", "frame_7", KLAR, vogn((3, 9)))
tex("items", "frame_11", KLAR, vogn((1, 11)))
tex("items", "frame_15", KLAR, vogn((0, 4, 8, 12)))
tex("items", "drive_bogie", KLAR, lambda d: (d.rectangle([1, 5, 14, 9], fill=GUL), d.ellipse([1, 8, 6, 13], fill=STAAL), d.ellipse([9, 8, 14, 13], fill=STAAL)))
tex("blocks", "fuel_box", MOERK, lambda d: (d.rectangle([2, 2, 13, 6], fill=(26, 26, 30, 255)), d.line([2, 9, 13, 9], fill=GUL)))
tex("blocks", "signal_back", (34, 36, 40, 255), ramme=False)
for navn, farge, y in (("signal_green", (60, 235, 110, 255), 7), ("signal_red", (255, 60, 45, 255), 2)):
    tex("blocks", navn, (34, 36, 40, 255), lambda d: (d.ellipse([6, 2, 9, 5], fill=(60, 26, 26, 255)), d.ellipse([6, 7, 9, 10], fill=(24, 56, 34, 255)), d.ellipse([5, y - 1, 10, y + 4], fill=farge)))
tex("blocks", "exhaust", (58, 56, 58, 255), lambda d: [d.line([0, y, 15, y], fill=(84, 80, 80, 255)) for y in (3, 12)])


def rampe(farge, pil):
    """Stålkasse med fargebånd (gult: varer, blått: væske) og pil opp (til toget), ned (fra toget) eller en luke."""
    def tegn(d):
        d.rectangle([1, 1, 14, 2], fill=farge)
        d.rectangle([1, 13, 14, 14], fill=farge)
        if pil:
            spiss, bak = (4, 8) if pil > 0 else (11, 7)
            d.polygon([(8, spiss), (4, bak), (11, bak)], fill=farge)
            d.rectangle([7, min(bak, 11 if pil > 0 else 4), 8, max(bak, 11 if pil > 0 else 4)], fill=farge)
        else:
            d.rectangle([4, 4, 11, 11], outline=farge)
            d.rectangle([7, 7, 8, 8], fill=farge)
    return tegn


BLAA = (70, 150, 220, 255)
for navn, farge, pil in (("loading_ramp", GUL, 1), ("unloading_ramp", GUL, -1), ("cargo_hatch", GUL, 0),
                         ("fluid_loader", BLAA, 1), ("fluid_unloader", BLAA, -1), ("fluid_hatch", BLAA, 0)):
    tex("blocks", navn, MOERK, rampe(farge, pil))


tex("blocks", "station", (36, 62, 120, 255), lambda d: (d.rectangle([1, 1, 14, 8], outline=(235, 235, 235, 255)), d.rectangle([4, 4, 11, 5], fill=(235, 235, 235, 255))), ramme=False)
tex("blocks", "train_computer", MOERK, lambda d: (d.rectangle([2, 2, 13, 9], fill=(20, 60, 40, 255)), d.line([4, 7, 7, 4], fill=(90, 230, 130, 255)), d.line([7, 4, 11, 4], fill=(90, 230, 130, 255)), [d.rectangle([x, 12, x + 1, 13], fill=GUL) for x in (3, 7, 11)]))


LYN = [(9, 2), (5, 8), (8, 8), (6, 13), (11, 6), (8, 6)]
tex("blocks", "feeder_cabinet", (150, 156, 150, 255), lambda d: (d.line([8, 1, 8, 14], fill=(110, 116, 110, 255)), d.polygon(LYN, fill=GUL)))
tex("blocks", "feeder_housing", (150, 156, 150, 255), lambda d: [d.line([2, y, 13, y], fill=(118, 124, 118, 255)) for y in (3, 6, 9, 12)])
tex("blocks", "electric_motor", (52, 78, 104, 255), lambda d: ([d.line([x, 2, x, 13], fill=(34, 52, 72, 255)) for x in (3, 6, 9, 12)], d.rectangle([4, 6, 11, 9], fill=(196, 122, 66, 255))))
GRAA = (225, 225, 225, 255)
tex("blocks", "wagon_wall", GRAA, lambda d: [d.line([x, 0, x, 15], fill=(196, 196, 196, 255)) for x in (3, 7, 11, 15)], ramme=False)
tex("blocks", "wagon_glass", (255, 255, 255, 255), lambda d: [d.line([2, y, 2 + y - 4, 4], fill=(225, 240, 250, 255)) for y in (8, 12)], ramme=False)
tex("blocks", "wagon_door", GRAA, lambda d: (d.rectangle([3, 2, 12, 10], fill=(70, 90, 100, 255), outline=(170, 170, 170, 255)), d.rectangle([12, 13, 13, 15], fill=(120, 120, 120, 255))))


def hjul(d):
    d.ellipse([0, 0, 31, 31], fill=STAAL)
    d.ellipse([4, 4, 27, 27], fill=MOERK)
    for x, y in ((16, 4), (26, 22), (5, 22)):
        d.line([15.5, 15.5, x, y], fill=STAAL, width=4)
    d.ellipse([11, 11, 20, 20], fill=(190, 150, 60, 255))


bilde = Image.new("RGBA", (32, 32), STAAL)
hjul(ImageDraw.Draw(bilde))
bilde.save(R / "blocks/wheel.png")
