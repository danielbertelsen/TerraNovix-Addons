#!/usr/bin/env python3
"""Plassholdermodeller (.glb) og metallteksturer for Nordic Smithing. Ingen biblioteker nødvendig.

Kjør fra addon-mappa: `python3 tools/lag_modeller.py`. Skriver src/models/*.glb og src/textures/nordic_smithing/fx/*.png.
GPT kan bytte ut filene med ekte modeller og teksturer (samme navn, samme mål), se GPT-NOTAT.md.

Mål (1 enhet = 1 blokk, origo midt på undersiden av cella, x og z fra -0,5 til 0,5, forsiden er +z):
- faucet: kranen. Festeplate mot veggen bak (z 0), tut ut mot forsiden som peker ned midt i cella.
- casting_basin: støpebenken. Fot og plate opp til 0,75, kant rundt til 1,0; formen ligger i fordypningen.
- ingot_mould: barreformen (effektmodell), ligger på 0,75 i benken, hulrom 0,78-0,9.
- metal_fill: tynn metallflate som stiger i hulrommet (flyttes med offset.y).
- ingot: barren i formen når den er stivnet.
- metal_stream: strålen fra kranens tut ned i formen (i kranens celle, går ned i cella under).
- metal_body_<x>x<z>: én blokk høy kloss av flytende metall i smelteverket, x og z celler bred (1-3), fra hjørnecella.
  Sidene synes gjennom vinduer. Smelteverket stabler opptil tre slike, den øverste flyttet ned så toppen står der metallet
  står; det som stikker under gulvet, skjules av mursteinen.
"""
import json
import struct
import zlib
from pathlib import Path

ROT = Path(__file__).resolve().parent.parent / "src"


class Modell:
    """Trekanter per materialnavn. `farge` per material brukes når effekten ikke gir en tekstur."""

    def __init__(self, navn):
        self.navn = navn
        self.deler = {}
        self.farger = {}

    def quad(self, mat, a, b, c, d, uv=((0, 0), (1, 0), (1, 1), (0, 1))):
        pos, nrm, uvs, idx = self.deler.setdefault(mat, ([], [], [], []))
        u, v = sub(b, a), sub(c, a)
        n = norm(kryss(u, v))
        base = len(pos)
        for p, t in zip((a, b, c, d), uv):
            pos.append(p)
            nrm.append(n)
            uvs.append(t)
        idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])

    def boks(self, x0, y0, z0, x1, y1, z1, mat="side", topp=None, farge=None):
        """Boks i cellekoordinater (x og z 0..1, y 0..1, kan gå utenfor), flatene vendt utover."""
        topp = topp or ("top" if mat == "side" else mat)
        if farge:
            self.farger[mat] = farge
            self.farger[topp] = farge
        x0, x1, z0, z1 = x0 - .5, x1 - .5, z0 - .5, z1 - .5
        self.quad(mat, (x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1))
        self.quad(mat, (x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0))
        self.quad(topp, (x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0))
        self.quad("bottom" if mat == "side" else mat, (x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1))
        self.quad(mat, (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1))
        self.quad(mat, (x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0))

    def skriv(self, sti):
        bin_ = bytearray()
        views, accs, prims, mats = [], [], [], []

        def legg(data, comp, typ, count, mn=None, mx=None, mal=None):
            while len(bin_) % 4:
                bin_.append(0)
            views.append({"buffer": 0, "byteOffset": len(bin_), "byteLength": len(data), **({"target": mal} if mal else {})})
            bin_.extend(data)
            a = {"bufferView": len(views) - 1, "componentType": comp, "count": count, "type": typ}
            if mn:
                a["min"], a["max"] = mn, mx
            accs.append(a)
            return len(accs) - 1

        for i, (mat, (pos, nrm, uvs, idx)) in enumerate(self.deler.items()):
            f = hex_rgb(self.farger.get(mat, "#cccccc"))
            mats.append({"name": mat, "pbrMetallicRoughness": {"baseColorFactor": [*f, 1], "metallicFactor": 0}})
            p = legg(b"".join(struct.pack("<3f", *v) for v in pos), 5126, "VEC3", len(pos),
                     [min(v[k] for v in pos) for k in range(3)], [max(v[k] for v in pos) for k in range(3)], 34962)
            n = legg(b"".join(struct.pack("<3f", *v) for v in nrm), 5126, "VEC3", len(nrm), mal=34962)
            t = legg(b"".join(struct.pack("<2f", *v) for v in uvs), 5126, "VEC2", len(uvs), mal=34962)
            x = legg(b"".join(struct.pack("<I", v) for v in idx), 5125, "SCALAR", len(idx), mal=34963)
            prims.append({"attributes": {"POSITION": p, "NORMAL": n, "TEXCOORD_0": t}, "indices": x, "material": i})
        gltf = {"asset": {"version": "2.0", "generator": "Nordic Smithing lag_modeller.py"},
                "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": self.navn}],
                "meshes": [{"name": self.navn, "primitives": prims}], "materials": mats,
                "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(bin_)}]}
        js = json.dumps(gltf, separators=(",", ":")).encode()
        while len(js) % 4:
            js += b" "
        while len(bin_) % 4:
            bin_.append(0)
        sti.parent.mkdir(parents=True, exist_ok=True)
        with open(sti, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(js) + 8 + len(bin_)))
            f.write(struct.pack("<I4s", len(js), b"JSON") + js)
            f.write(struct.pack("<I4s", len(bin_), b"BIN\0") + bytes(bin_))


def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def kryss(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def norm(v):
    l = (v[0] ** 2 + v[1] ** 2 + v[2] ** 2) ** .5 or 1
    return (v[0] / l, v[1] / l, v[2] / l)
def hex_rgb(h): return [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]


def png(sti, w, h, piksel):
    rader = b"".join(b"\0" + b"".join(bytes(piksel(x, y)) for x in range(w)) for y in range(h))
    def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + \
        chunk(b"IDAT", zlib.compress(rader)) + chunk(b"IEND", b"")
    sti.parent.mkdir(parents=True, exist_ok=True)
    sti.write_bytes(data)


def flekk(x, y, s):
    return ((x * 73856093) ^ (y * 19349663) ^ (s * 83492791)) % 23 - 11


# Samme farger som metals.lua (flytende metall). Stivnet metall er mørkere og gråere.
METALLER = {
    "iron": "#ff7a2a", "copper": "#ff8a4a", "gold": "#ffc23a", "tin": "#e6e1d8", "zinc": "#d9dde0", "lead": "#a0a6b4",
    "silver": "#f0f0f6", "aluminium": "#e8ecef", "nickel": "#ffb066", "titanium": "#ffd2a0", "tungsten": "#fff2c8",
    "uranium": "#c8ff9a", "lithium": "#f4f4ff", "cobalt": "#9ab4ff", "platinum": "#fff8e8", "chromium": "#ffe4c8",
    "default": "#ff9040",
}
STIVNET = {
    "iron": "#9a9ca2", "copper": "#c06a3a", "gold": "#e8b838", "tin": "#c8c8c0", "zinc": "#b8bcc0", "lead": "#6c7080",
    "silver": "#d8d8e0", "aluminium": "#c8ccd0", "nickel": "#b0ac98", "titanium": "#a8a8b0", "tungsten": "#8a8a90",
    "uranium": "#7a9a5a", "lithium": "#d8d8e0", "cobalt": "#5a6aa8", "platinum": "#dcdcd8", "chromium": "#c0c4c8",
    "default": "#a0a0a0",
}


def teksturer():
    ut = ROT / "textures" / "nordic_smithing" / "fx"
    for navn, farge in METALLER.items():
        r, g, b = (int(farge[i:i + 2], 16) for i in (1, 3, 5))
        png(ut / f"molten_{navn}.png", 16, 16, lambda x, y, s=sum(map(ord, navn)): (
            max(0, min(255, r + flekk(x, y, s) * 2)), max(0, min(255, g + flekk(x, y, s) * 2)), max(0, min(255, b + flekk(x, y, s))), 255))
    for navn, farge in STIVNET.items():
        r, g, b = (int(farge[i:i + 2], 16) for i in (1, 3, 5))
        png(ut / f"solid_{navn}.png", 16, 16, lambda x, y: (
            max(0, min(255, r + flekk(x, y, 3) - (12 if y in (0, 15) or x in (0, 15) else 0))),
            max(0, min(255, g + flekk(x, y, 3) - (12 if y in (0, 15) or x in (0, 15) else 0))),
            max(0, min(255, b + flekk(x, y, 3) - (12 if y in (0, 15) or x in (0, 15) else 0))), 255))
    png(ut / "mould_clay.png", 16, 16, lambda x, y: (176 + flekk(x, y, 7), 122 + flekk(x, y, 7), 80 + flekk(x, y, 7), 255))
    # Kranens blokktekstur (jern), plassholder.
    png(ROT / "textures" / "nordic_smithing" / "blocks" / "faucet.png", 16, 16,
        lambda x, y: (110 + flekk(x, y, 9), 112 + flekk(x, y, 9), 118 + flekk(x, y, 9), 255))


def modeller():
    ut = ROT / "models"
    m = Modell("faucet")
    m.boks(.3, .3, 0, .7, .7, .12)          # festeplate mot veggen
    m.boks(.42, .45, .12, .58, .58, .58)     # tut ut mot forsiden
    m.boks(.42, .3, .46, .58, .45, .58)      # munning ned
    m.boks(.47, .58, .2, .53, .72, .26)      # håndtak
    m.boks(.38, .72, .17, .62, .76, .29)
    m.skriv(ut / "faucet.glb")

    m = Modell("casting_basin")
    m.boks(.1, 0, .1, .9, .55, .9)           # fot
    m.boks(0, .55, 0, 1, .75, 1)             # plate
    m.boks(0, .75, 0, 1, 1, .1)              # kant nord
    m.boks(0, .75, .9, 1, 1, 1)              # kant sør
    m.boks(0, .75, .1, .1, 1, .9)            # kant vest
    m.boks(.9, .75, .1, 1, 1, .9)            # kant øst
    m.skriv(ut / "casting_basin.glb")

    m = Modell("ingot_mould")
    leire = "#b07a50"
    m.boks(.2, .75, .3, .8, .78, .7, "mould", farge=leire)   # bunn
    m.boks(.2, .78, .3, .8, .9, .35, "mould", farge=leire)   # vegger
    m.boks(.2, .78, .65, .8, .9, .7, "mould", farge=leire)
    m.boks(.2, .78, .35, .25, .9, .65, "mould", farge=leire)
    m.boks(.75, .78, .35, .8, .9, .65, "mould", farge=leire)
    m.skriv(ut / "ingot_mould.glb")

    m = Modell("metal_fill")
    m.boks(.25, 0, .35, .75, .015, .65, "metal", farge=METALLER["default"])
    m.skriv(ut / "metal_fill.glb")

    m = Modell("ingot")
    m.boks(.27, .78, .37, .73, .88, .63, "metal", farge=STIVNET["default"])
    m.skriv(ut / "ingot.glb")

    m = Modell("metal_stream")
    m.boks(.46, -.18, .47, .54, .32, .55, "metal", farge=METALLER["default"])
    m.skriv(ut / "metal_stream.glb")

    for sx in range(1, 4):
        for sz in range(1, 4):
            m = Modell(f"metal_body_{sx}x{sz}")
            m.boks(0.002, 0, 0.002, sx - 0.002, 1, sz - 0.002, "metal", farge=METALLER["default"])
            m.skriv(ut / f"metal_body_{sx}x{sz}.glb")


if __name__ == "__main__":
    modeller()
    teksturer()
    print("Skrev modeller og teksturer i", ROT)
