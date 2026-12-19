#!/usr/bin/env python3
"""Plassholdermodeller (.glb) for Nordic Logistics. Ingen biblioteker nødvendig (glb-skriveren er kopiert fra Nordic Smithing).

Kjør fra addon-mappa: `python3 tools/lag_modeller.py`. Skriver src/models/*.glb. GPT kan bytte dem ut (samme navn og mål).

Mål (1 enhet = 1 blokk, origo midt på undersiden av cella, x og z fra -0,5 til 0,5, forsiden er +z):
- belt: halvblokk-bånd. Ramme 0-0,35, sidekanter 0,5 høye (x 0-0,08 og 0,92-1), båndflate 0,45 mellom kantene.
  Forsiden (+z) er baksiden av båndet (inn); båndet går mot -z. Spillet tegner den rullende flaten (`belt_view`, høyde 0,46).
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
        gltf = {"asset": {"version": "2.0", "generator": "Nordic Logistics lag_modeller.py"},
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


def modeller():
    for navn, farge, kant in (("belt", "#3c3c3c", "#8a8f96"), ("belt_fast", "#5a3a2c", "#c0a040")):
        m = Modell(navn)
        m.boks(0, 0, 0, 1, 0.35, 1, mat="side", topp="frame_top", farge="#5b6470")
        m.boks(0.08, 0.35, 0, 0.92, 0.45, 1, mat="belt_side", topp="top", farge=farge)
        m.boks(0, 0.35, 0, 0.08, 0.5, 1, mat="rail", farge=kant)
        m.boks(0.92, 0.35, 0, 1, 0.5, 1, mat="rail", farge=kant)
        m.skriv(ROT / "models" / f"{navn}.glb")


    # Rising belt (API 1.179, punkt 395): a wedge from 0.05 high at the back (+z) to 1 at the front (-z), the slope in the belt-top material.
    m = Modell("belt_rise")
    yb, yf = 0.05, 1.0
    m.farger["top"] = "#3c3c3c"
    m.farger["side"] = "#5b6470"
    m.quad("top", (-.5, yb, .5), (.5, yb, .5), (.5, yf, -.5), (-.5, yf, -.5))
    m.quad("side", (-.5, 0, .5), (.5, 0, .5), (.5, yb, .5), (-.5, yb, .5))
    m.quad("side", (.5, 0, -.5), (-.5, 0, -.5), (-.5, yf, -.5), (.5, yf, -.5))
    m.quad("bottom", (-.5, 0, -.5), (.5, 0, -.5), (.5, 0, .5), (-.5, 0, .5))
    m.quad("side", (.5, 0, .5), (.5, 0, -.5), (.5, yf, -.5), (.5, yb, .5))
    m.quad("side", (-.5, 0, -.5), (-.5, 0, .5), (-.5, yb, .5), (-.5, yf, -.5))
    m.skriv(ROT / "models" / "belt_rise.glb")


if __name__ == "__main__":
    modeller()
