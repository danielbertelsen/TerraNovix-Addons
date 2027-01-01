"""Borhodet (modell) og teksturene til tunnelboren (punkt 878), laget med kode, ingen kilder utenfra.
Kjør: python3 tools/lag_tunnelbor.py <terranovix-checkout>"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(sys.argv[1]) / "tools"))
from lag_glb import Modell  # noqa: E402

SRC = Path(__file__).resolve().parent.parent / "src"
TEX = SRC / "textures/nordic_rails"
S = 8
DARK, STEEL, LIGHT, YELLOW, YELLOW_D = (44, 47, 54), (112, 117, 127), (178, 183, 192), (216, 156, 34), (160, 108, 20)
R, KANT, TYKK = 2.55, 32, 0.3


def skive():
    """Skiva foran boren: en flat sylinder langs x med åtte rader av kuttere som stikker ut. Bildet dekker flata."""
    m = Modell("bore_disc")
    p = [(R * math.cos(2 * math.pi * i / KANT), R * math.sin(2 * math.pi * i / KANT)) for i in range(KANT + 1)]
    uv = [(.5 + z / R * .48, .5 - y / R * .48) for y, z in p]
    for (a, b), (ta, tb) in zip(zip(p, p[1:]), zip(uv, uv[1:])):
        m.tri("side", (TYKK, .5, 0), (TYKK, .5 + a[0], a[1]), (TYKK, .5 + b[0], b[1]), ((.5, .5), ta, tb))
        m.quad("side", (0, .5 + a[0], a[1]), (0, .5 + b[0], b[1]), (TYKK, .5 + b[0], b[1]), (TYKK, .5 + a[0], a[1]), ((0, .02), (.06, .02), (.06, 0), (0, 0)))
    for i in range(8):
        v = 2 * math.pi * (i + .5) / 8
        for r in ((.6, 1.5, 2.3) if i % 2 else (1.05, 1.95)):
            y, z = r * math.cos(v), r * math.sin(v)
            h = [(TYKK, .5 + y + a, z + b) for a, b in ((-.14, -.14), (-.14, .14), (.14, .14), (.14, -.14))]
            topp = (TYKK + .16, .5 + y, z)
            for a, b in zip(h, h[1:] + h[:1]):
                m.tri("side", b, a, topp, ((.02, .98), (.06, .98), (.04, .94)))
    m.skriv(SRC / "models/bore_disc.glb")


def bilde(farge):
    im = Image.new("RGBA", (64 * S, 64 * S), farge)
    return im, ImageDraw.Draw(im)


def lagre(im, navn, mappe="blocks"):
    im = im.resize((64, 64), Image.LANCZOS)
    rnd, px = random.Random(navn), im.load()
    for x in range(64):
        for y in range(64):
            if px[x, y][3]:
                d = rnd.randint(-6, 6)
                px[x, y] = tuple(max(0, min(255, c + d)) for c in px[x, y][:3]) + (px[x, y][3],)
    if not (TEX / mappe / f"{navn}.png").exists(): im.save(TEX / mappe / f"{navn}.png")  # ferdige teksturer skrives ikke over


def firkant(d, x0, y0, x1, y1, farge):
    d.rectangle([x0 * S, y0 * S, x1 * S - 1, y1 * S - 1], fill=farge)


def ramme(d, farge):
    d.rectangle([0, 0, 64 * S - 1, 64 * S - 1], outline=farge, width=2 * S)


def nagler(d):
    for x in (6, 58):
        for y in (6, 58):
            d.ellipse([(x - 2) * S, (y - 2) * S, (x + 2) * S, (y + 2) * S], fill=LIGHT)


def bore_disc():
    im, d = bilde(DARK)
    d.ellipse([S, S, 63 * S, 63 * S], fill=STEEL, outline=YELLOW, width=2 * S)
    for i in range(8):
        v = 2 * math.pi * i / 8
        c, s = math.cos(v), math.sin(v)
        d.polygon([((32 + r * c - b * s) * S, (32 + r * s + b * c) * S) for r, b in ((8, -2), (27, -4), (27, 4), (8, 2))], fill=DARK)
    d.ellipse([23 * S, 23 * S, 41 * S, 41 * S], fill=YELLOW, outline=YELLOW_D, width=S)
    d.ellipse([28 * S, 28 * S, 36 * S, 36 * S], fill=DARK)
    firkant(d, 0, 59, 5, 64, LIGHT)  # kutterne
    lagre(im, "bore_disc")


def blokker():
    im, d = bilde(STEEL)
    ramme(d, DARK), nagler(d)
    for i in range(-64, 64, 16):  # varselstriper i midten
        d.polygon([((i + a) * S, b * S) for a, b in ((0, 42), (8, 42), (28, 22), (20, 22))], fill=YELLOW)
    firkant(d, 0, 20, 64, 22, DARK), firkant(d, 0, 42, 64, 44, DARK)
    lagre(im, "bore_head")
    im, d = bilde((92, 96, 104))
    ramme(d, (62, 66, 74))
    firkant(d, 8, 8, 40, 30, (18, 44, 34)), firkant(d, 12, 22, 36, 25, (90, 230, 130)), firkant(d, 12, 13, 28, 16, (60, 150, 90))
    for x, f in ((12, (70, 200, 90)), (28, (214, 56, 44)), (44, YELLOW)):
        d.ellipse([x * S, 40 * S, (x + 9) * S, 49 * S], fill=f, outline=DARK, width=S)
    firkant(d, 47, 8, 51, 30, DARK), firkant(d, 44, 14, 54, 19, LIGHT)
    lagre(im, "bore_control")
    im, d = bilde(DARK)
    ramme(d, STEEL)
    rnd = random.Random(878)
    for _ in range(46):
        x, y, r, g = rnd.randint(8, 54), rnd.randint(8, 54), rnd.randint(3, 6), rnd.randint(96, 150)
        d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=(g, g - 3, g - 8), outline=(60, 60, 62), width=S // 2)
    ramme(d, STEEL)
    lagre(im, "bore_bin")
    im, d = bilde((92, 96, 104))
    ramme(d, (62, 66, 74))
    for y in (18, 31, 44):
        firkant(d, 10, y, 54, y + 6, (94, 70, 48))
    firkant(d, 19, 10, 23, 55, LIGHT), firkant(d, 41, 10, 45, 55, LIGHT)
    lagre(im, "bore_tracks")
    im, d = bilde((141, 144, 148))
    for y in (0, 32):
        firkant(d, 0, y, 64, y + 1, (112, 115, 120))
    firkant(d, 31, 1, 32, 32, (112, 115, 120)), firkant(d, 0, 33, 1, 64, (112, 115, 120))
    lagre(im, "tunnel_lining")
    im, d = bilde((0, 0, 0, 0))
    firkant(d, 4, 40, 46, 46, STEEL), firkant(d, 18, 18, 44, 40, YELLOW), firkant(d, 21, 22, 41, 26, YELLOW_D), firkant(d, 4, 30, 18, 40, (94, 70, 48))
    for x in (8, 32):
        d.ellipse([x * S, 45 * S, (x + 9) * S, 54 * S], fill=LIGHT, outline=DARK, width=S)
    d.rounded_rectangle([46 * S, 12 * S, 54 * S, 50 * S], 3 * S, fill=STEEL, outline=DARK, width=S)
    for y in range(16, 48, 8):
        d.polygon([(54 * S, y * S), (60 * S, (y + 3) * S), (54 * S, (y + 6) * S)], fill=LIGHT)
    lagre(im, "tunnel_borer", "items")


skive()
bore_disc()
blokker()
