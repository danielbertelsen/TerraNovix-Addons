#!/usr/bin/env python3
"""Plassholdermodeller og -teksturer for vannhjul, vindmølle, girkasse, dynamo og batteribank. Ingen biblioteker nødvendig.

Kjør fra addon-mappa: `python3 tools/lag_maskiner.py`. Skriver src/models/*.glb og src/textures/*.png. Mål: 1 enhet = 1 blokk, origo midt
på undersiden av kontrollercella, y opp, og formede modeller står slik mønsteret er skrevet (x mot øst, z mot sør). Akslinger ligger på
høyde 0,43. Alle modellene bruker arket machinery.png (4 x 4 ruter). Bytt gjerne ut bildene; navn og ruter må være de samme.
"""
import json
import math
import random
import struct
import zlib
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent / "src"
AX = .43
TILES = ["wood", "darkwood", "endwood", "canvas", "iron", "steel", "casing", "copper", "red", "black", "glass", "brass", "yellow", "stone", "darkiron", "light"]
COLORS = {"wood": "#9a7146", "darkwood": "#5e4329", "endwood": "#b58a5a", "canvas": "#d9cfb8", "iron": "#74787d", "steel": "#9aa3ab", "casing": "#4d6660",
          "copper": "#b8713f", "red": "#8c3529", "black": "#26282b", "glass": "#8fb7bd", "brass": "#c19a45", "yellow": "#d8a82f", "stone": "#8a8780",
          "darkiron": "#43474c", "light": "#c9cbc8"}


def rgb(h):
    return [int(h[i:i + 2], 16) for i in (1, 3, 5)]


def png(path, px):
    h, w = len(px), len(px[0])
    raw = b"".join(b"\0" + bytes(max(0, min(255, int(c))) for p in row for c in p) for row in px)
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def tile(name, n=32, boards=None, rnd=None):
    """En rute: grunnfarge med korn, og bord eller plater der det passer."""
    rnd = rnd or random.Random(name)
    base = rgb(COLORS.get(name, name) if not name.startswith("#") else name)
    wooden = boards or name in ("wood", "darkwood", "red", "endwood")
    shade = [rnd.uniform(.9, 1.07) for _ in range(4)]
    grain = [[rnd.uniform(-.05, .05) for _ in range(n)] for _ in range(n)]
    out = []
    for y in range(n):
        row = []
        for x in range(n):
            k = 1 + grain[y // 4 if wooden else y][x] * (1.4 if wooden else .6)
            if wooden:
                k *= shade[x * 4 // n]
                if x % (n // 4) == 0:
                    k *= .68
            elif name in ("iron", "steel", "casing", "darkiron", "light"):
                if x in (0, n - 1) or y in (0, n - 1):
                    k *= .82
                if (x in (3, n - 4)) and (y in (3, n - 4)):
                    k *= 1.3
            elif name == "canvas" and (x % 8 == 0 or y % 8 == 0):
                k *= .93
            row.append([c * k for c in base])
        out.append(row)
    return out


def paint(px, x0, y0, x1, y1, color, edge=.75):
    c = rgb(color)
    for y in range(y0, y1):
        for x in range(x0, x1):
            k = edge if x in (x0, x1 - 1) or y in (y0, y1 - 1) else 1
            px[y][x] = [v * k for v in c]


def disc(px, cx, cy, r, color):
    for y in range(len(px)):
        for x in range(len(px[0])):
            d = math.hypot(x + .5 - cx, y + .5 - cy)
            if d <= r:
                px[y][x] = [v * (.7 if d > r - 1.5 else 1) for v in rgb(color)]


def textures():
    out = SRC / "textures"
    sheet = [[None] * 128 for _ in range(128)]
    for i, name in enumerate(TILES):
        t = tile(name)
        for y in range(32):
            for x in range(32):
                sheet[i // 4 * 32 + y][i % 4 * 32 + x] = t[y][x]
    png(out / "machinery.png", sheet)
    p = tile("wood")
    for y in (2, 28):
        paint(p, 0, y, 32, y + 3, COLORS["darkiron"])
    png(out / "wheel_paddle.png", p)
    wall = tile("red")
    png(out / "windmill_wall.png", wall)
    p = [row[:] for row in wall]
    paint(p, 0, 0, 32, 4, COLORS["light"])
    disc(p, 16, 18.5, 10, COLORS["darkiron"])
    disc(p, 16, 18.5, 6, COLORS["steel"])
    disc(p, 16, 18.5, 2.5, COLORS["black"])
    png(out / "windmill_base.png", p)
    p = tile("darkwood", boards=True)
    for y in range(32):
        for x in range(32):
            if y % 8 == 7 or (x + (y // 8 % 2) * 4) % 8 == 0:
                p[y][x] = [c * .7 for c in p[y][x]]
    png(out / "windmill_cap.png", p)
    p = tile("casing")
    disc(p, 11, 16, 7.5, COLORS["brass"])
    disc(p, 22, 16, 4.5, COLORS["steel"])
    paint(p, 5, 26, 27, 29, COLORS["black"])
    png(out / "gearbox_control.png", p)
    p = tile("darkiron")
    for x in (3, 18):
        paint(p, x, 6, x + 11, 29, COLORS["glass"])
        paint(p, x + 1, 13, x + 10, 28, "#5f7f86")
        paint(p, x + 3, 2, x + 8, 7, COLORS["copper"])
    png(out / "battery_cell.png", p)
    p = tile("darkiron")
    paint(p, 5, 4, 27, 14, "#1d2a24")
    for i in range(5):
        paint(p, 7 + i * 4, 6, 10 + i * 4, 12, "#6fce7a")
    disc(p, 10, 22, 4, COLORS["red"])
    disc(p, 22, 22, 4, COLORS["yellow"])
    png(out / "battery_bank.png", p)


class Part:
    """En del med egne hjørner: bokser og sylindre, eventuelt vridd rundt z (`turn`, radianer) om (0, 0)."""

    def __init__(self, at=(0, 0, 0)):
        self.at, self.pos, self.nrm, self.uv, self.idx = at, [], [], [], []

    def quad(self, corners, tile_name, size, turn=0):
        c, s = math.cos(turn), math.sin(turn)
        ps = [(x * c - y * s, x * s + y * c, z) for x, y, z in corners]
        a, b, d = ps[0], ps[1], ps[3]
        u, v = [b[i] - a[i] for i in range(3)], [d[i] - a[i] for i in range(3)]
        n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
        length = math.sqrt(sum(k * k for k in n)) or 1
        i = TILES.index(tile_name)
        eps = .02
        w, h = min(1, max(size[0], .08)), min(1, max(size[1], .08))
        base = len(self.pos)
        for p, (tu, tv) in zip(ps, ((0, 1), (1, 1), (1, 0), (0, 0))):
            self.pos.append(p)
            self.nrm.append(tuple(k / length for k in n))
            self.uv.append(((i % 4 + eps + (1 - 2 * eps) * tu * w) / 4, (i // 4 + eps + (1 - 2 * eps) * (1 - (1 - tv) * h)) / 4))
        self.idx += [base, base + 1, base + 2, base, base + 2, base + 3]

    def box(self, x0, y0, z0, x1, y1, z1, t, turn=0):
        w, h, d = x1 - x0, y1 - y0, z1 - z0
        self.quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], t, (w, h), turn)
        self.quad([(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)], t, (w, h), turn)
        self.quad([(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)], t, (d, h), turn)
        self.quad([(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], t, (d, h), turn)
        self.quad([(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)], t, (w, d), turn)
        self.quad([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], t, (w, d), turn)

    def drum(self, axis, a0, a1, cy, cz, r, t, n=12, cap=None):
        """Sylinder langs x (sentrum y=cy, z=cz) eller z (sentrum x=cz, y=cy)."""
        def p(a, i):
            v = 2 * math.pi * (i + .5) / n
            y, o = cy + r * math.cos(v), cz + r * math.sin(v)
            return (a, y, o) if axis == "x" else (o, y, a)
        for i in range(n):
            side = [p(a0, i), p(a1, i), p(a1, i + 1), p(a0, i + 1)]
            self.quad(side if axis == "z" else side[::-1], t, (min(1, a1 - a0), 6.28 * r / n))
        for a, flip in ((a0, True), (a1, False)):
            for i in range(1, n - 1, 2):
                f = [p(a, 0), p(a, i), p(a, i + 1), p(a, min(i + 2, n - 1))]
                self.quad(f if flip == (axis == "z") else f[::-1], cap or t, (r, r))


def save(name, parts, spinning=None, seconds=4):
    bin_, views, accs, meshes, nodes = bytearray(), [], [], [], [{"name": name, "children": list(range(1, len(parts) + 1))}]

    def add(rows, fmt, comp, typ, target=None):
        while len(bin_) % 4:
            bin_.append(0)
        views.append({"buffer": 0, "byteOffset": len(bin_), "byteLength": 0, **({"target": target} if target else {})})
        for r in rows:
            bin_.extend(struct.pack("<%d%s" % (len(r), fmt), *r))
        views[-1]["byteLength"] = len(bin_) - views[-1]["byteOffset"]
        accs.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(rows), "type": typ,
                     "min": [min(r[k] for r in rows) for k in range(len(rows[0]))], "max": [max(r[k] for r in rows) for k in range(len(rows[0]))]})
        return len(accs) - 1

    for i, part in enumerate(parts):
        meshes.append({"primitives": [{"attributes": {"POSITION": add(part.pos, "f", 5126, "VEC3", 34962), "NORMAL": add(part.nrm, "f", 5126, "VEC3", 34962),
                                                      "TEXCOORD_0": add(part.uv, "f", 5126, "VEC2", 34962)},
                                       "indices": add([(k,) for k in part.idx], "H", 5123, "SCALAR", 34963), "material": 0}]})
        nodes.append({"name": "part%d" % i, "mesh": i, "translation": list(part.at)})
    anims = []
    if spinning is not None:
        times = [(seconds * k / 4,) for k in range(5)]
        for clip, sign in (("ccw", 1), ("cw", -1)):
            quats = [(0, 0, math.sin(sign * k * math.pi / 4), math.cos(sign * k * math.pi / 4)) for k in range(5)]
            anims.append({"name": clip, "samplers": [{"input": add(times, "f", 5126, "SCALAR"), "output": add(quats, "f", 5126, "VEC4"), "interpolation": "LINEAR"}],
                          "channels": [{"sampler": 0, "target": {"node": spinning + 1, "path": "rotation"}}]})
    gltf = {"asset": {"version": "2.0", "generator": "Nordic Power lag_maskiner.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nodes, "meshes": meshes,
            "materials": [{"name": "side", "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": .85}}], "accessors": accs, "bufferViews": views}
    if anims:
        gltf["animations"] = anims
    while len(bin_) % 4:
        bin_.append(0)
    gltf["buffers"] = [{"byteLength": len(bin_)}]
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    (SRC / "models" / (name + ".glb")).write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(bin_)) + struct.pack("<II", len(js), 0x4E4F534A) + js
                                                  + struct.pack("<II", len(bin_), 0x004E4942) + bytes(bin_))
    print(name, sum(len(p.idx) for p in parts) // 3, "trekanter")


def water_wheel(name, radius, paddles, spokes, seconds):
    w = Part((0, AX, 0))
    out, rim = radius + .46, radius + .16
    seg = 2 * math.pi / paddles
    for i in range(paddles):
        a = i * seg
        w.box(rim - .22, -.03, -.36, out, .03, .36, "wood", a)                 # skovlen
        half = rim * math.tan(seg / 2) + .02
        for z in (-.44, .36):
            w.box(rim - .1, -half, z, rim + .08, half, z + .08, "darkwood", a + seg / 2)  # felgen
    for i in range(spokes):
        a = math.pi * 2 * i / spokes
        for z in (-.42, .34):
            w.box(.1, -.06, z, rim - .1, .06, z + .08, "endwood", a)
    w.drum("z", -.46, .46, 0, 0, .2 + .05 * radius, "darkwood", 10, "darkiron")
    w.drum("z", -.5, .5, 0, 0, .07, "steel", 8)
    save(name, [w], 0, seconds)


def windmill_rotor():
    r = Part((0, 6.5, -3))
    for i in range(4):
        a = i * math.pi / 2
        r.box(.1, -.09, -.12, 4.45, .09, .06, "darkwood", a)
        r.box(1.0, .09, -.02, 4.4, .95, .02, "canvas", a)
        for k in range(8):
            x = 1.0 + k * .48
            r.box(x, -.16, -.06, x + .05, .98, -.02, "endwood", a)
        for y in (.48, .93):
            r.box(1.0, y, -.07, 4.4, y + .05, -.02, "endwood", a)
    r.drum("z", -.42, .1, 0, 0, .34, "darkiron", 12, "iron")
    r.drum("z", .1, .5, 0, 0, .16, "darkwood", 8)
    save("windmill_rotor", [r], 0, 6)


def gearbox():
    g = Part()
    g.box(-1.45, 0, -2.45, 1.45, .14, .45, "stone")
    g.box(-1.3, .14, -2.3, 1.3, 1.0, .3, "casing")
    g.box(-1.36, 1.0, -2.36, 1.36, 1.1, .36, "darkiron")
    g.drum("x", -1.15, .1, 1.1, -1, .85, "casing", 16, "darkiron")
    g.drum("x", .1, 1.15, 1.1, -1, .5, "casing", 14, "darkiron")
    for x in (-1.22, -.5, .06):
        g.drum("x", x, x + .08, 1.1, -1, .9, "iron", 16)
    for x0, x1 in ((-1.5, -1.3), (1.3, 1.5)):
        g.drum("x", x0, x1, AX, -1, .26, "iron", 12, "darkiron")
        g.drum("x", x0, x1, AX, -1, .072, "steel", 8)
    for x in (-1.15, -.4, .4, 1.15):
        g.box(x - .05, .14, .3, x + .05, 1.0, .38, "casing")
    g.box(-.3, .35, .3, .3, .75, .42, "brass")
    g.box(.62, .4, .3, .92, .7, .4, "glass")
    save("gearbox", [g])


def battery_bank():
    b = Part()
    b.box(-1.48, 0, -1.48, 1.48, .1, .48, "darkiron")
    for y in (.98, 1.9):
        b.box(-1.48, y, -1.48, 1.48, y + .08, .48, "darkiron")
    for x in (-1.48, 1.38):
        for z in (-1.48, .38):
            b.box(x, .1, z, x + .1, 1.9, z + .1, "iron")
    for level in (.1, 1.06):
        for ix in range(5):
            for iz in range(3):
                x, z = -1.3 + ix * .54, -1.35 + iz * .56
                if level < 1 and iz == 2 and ix in (1, 2, 3):
                    continue
                b.box(x, level, z, x + .42, level + .56, z + .44, "black" if (ix + iz) % 2 else "glass")
                b.box(x + .06, level + .56, z + .17, x + .14, level + .66, z + .27, "copper")
                b.box(x + .28, level + .56, z + .17, x + .36, level + .66, z + .27, "brass")
            b.box(-1.3 + ix * .54 + .16, level + .62, -1.2, -1.3 + ix * .54 + .26, level + .66, .1, "copper")
    b.box(-.5, .1, -.2, .5, .98, .49, "casing")
    b.box(-.36, .55, .49, .36, .85, .5, "black")
    for i in range(4):
        b.box(-.3 + i * .16, .6, .495, -.18 + i * .16, .8, .507, "yellow")
    save("battery_bank", [b])


def blocks():
    h = Part()
    for axis in "xz":
        h.drum(axis, -.5, .5, AX, 0, .07, "steel", 8)
        h.drum(axis, -.4, .4, AX, 0, .27, "darkwood", 10, "darkiron")
    h.box(-.3, .13, -.3, .3, .73, .3, "wood")
    save("water_wheel_hub", [h])
    s = Part()
    for x in (-.4, .28):
        for z in (-.4, .28):
            s.box(x, 0, z, x + .12, 1, z + .12, "endwood")
    for y in (.1, .78):
        s.box(-.4, y, -.4, .4, y + .12, .4, "darkwood")
    save("water_wheel_spoke", [s])
    c = Part()
    c.box(-.1, 0, -.1, .1, 1, .1, "darkwood")
    c.box(-.5, .4, -.1, .5, .6, .1, "darkwood")
    c.box(-.1, .4, -.5, .1, .6, .5, "darkwood")
    c.box(-.36, .14, -.36, .36, .86, .36, "canvas")
    save("windmill_sail", [c])
    m = Part()
    m.box(-.3, .2, -.3, .3, .8, .3, "darkiron")
    m.drum("x", -.5, .5, .5, 0, .16, "darkwood", 8)
    m.drum("z", -.5, .5, .5, 0, .16, "darkwood", 8)
    save("windmill_hub", [m])
    d = Part()
    d.box(-.38, 0, -.34, .38, .1, .34, "darkiron")
    d.box(-.28, .1, -.24, .28, .3, .24, "casing")
    d.drum("x", -.34, .34, AX + .05, 0, .34, "casing", 14, "darkiron")
    for x in (-.36, -.03, .3):
        d.drum("x", x, x + .06, AX + .05, 0, .37, "iron", 14)
    d.drum("x", -.5, -.34, AX, 0, .07, "steel", 8)
    d.drum("x", -.42, -.34, AX, 0, .14, "iron", 10)
    d.box(.34, 0, -.14, .5, .34, .14, "copper")
    d.box(-.14, .84, -.12, .14, .96, .12, "brass")
    save("dynamo", [d])
    for name, r in (("gear_socket_slow", .36), ("gear_socket_fast", .22)):
        g = Part()
        g.box(-.44, 0, -.44, .44, .96, .44, "casing")
        for axis in "xz":
            g.drum(axis, -.48, .48, AX, 0, r, "iron", 12, "darkiron")
            g.drum(axis, -.5, .5, AX, 0, .07, "steel", 8)
        save(name, [g])


textures()
water_wheel("water_wheel_small", 1, 12, 6, 4)
water_wheel("water_wheel_large", 2, 20, 8, 7)
windmill_rotor()
gearbox()
battery_bank()
blocks()
