"""Årene (med animasjonen «row») og motorlyden til Nordic Boats (laget med kode, ingen kilder utenfra). Trenger numpy og ffmpeg.
Kjør: python3 tools/lag_effekter.py <terranovix-checkout>"""
import json
import math
import struct
import subprocess
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(sys.argv[1]) / "tools"))
from lag_glb import Modell  # noqa: E402

SRC = Path(__file__).resolve().parent.parent / "src"
FESTE = (0, .76, 1.44)  # tollepinnen, fra midt på undersiden av den midterste tofta
TAK, NOKLER = 1.8, 16   # sekunder per åretak


def are(side):
    """En åre langs z med tollepinnen i origo: skaftet inn i båten, bladet ut."""
    m = Modell("oar")
    for x, y, z0, z1 in ((.035, .035, -.85, 1.35), (.11, .02, 1.35, 1.95)):
        a, b = sorted((z0 * side, z1 * side))
        m.boks(.5 - x, -y, .5 + a, .5 + x, y, .5 + b, side="wood", topp="wood", bunn="wood")
    return m.deler["wood"]


def dreining(side, f):
    """Fram gjennom lufta og bakover i vannet: kvaternionen for svingen (y) ganger dyppet (x)."""
    sving = side * math.radians(34) * math.cos(f) / 2
    dypp = side * math.radians(17 + 8 * math.sin(f)) / 2
    cy, sy, cx, sx = math.cos(sving), math.sin(sving), math.cos(dypp), math.sin(dypp)
    return (cy * sx, sy * cx, -sy * sx, cy * cx)


def arer():
    data, views, acc = bytearray(), [], []

    def legg(rader, fmt, comp, typ, grenser=False):
        start = len(data)
        for r in rader:
            data.extend(struct.pack("<" + fmt, *r))
        views.append({"buffer": 0, "byteOffset": start, "byteLength": len(data) - start})
        a = {"bufferView": len(views) - 1, "componentType": comp, "count": len(rader), "type": typ}
        if grenser:
            a["min"], a["max"] = [min(k) for k in zip(*rader)], [max(k) for k in zip(*rader)]
        acc.append(a)
        return len(acc) - 1

    tid = legg([(TAK * i / NOKLER,) for i in range(NOKLER + 1)], "f", 5126, "SCALAR", True)
    noder, masker, kanaler, spor = [{"name": "oars", "children": [1, 2]}], [], [], []
    for i, side in enumerate((1, -1)):
        pos, nrm, uv, idx = are(side)
        masker.append({"primitives": [{"attributes": {"POSITION": legg(pos, "3f", 5126, "VEC3", True), "NORMAL": legg(nrm, "3f", 5126, "VEC3"),
                                                      "TEXCOORD_0": legg(uv, "2f", 5126, "VEC2")}, "indices": legg([(k,) for k in idx], "I", 5125, "SCALAR"), "material": 0}]})
        noder.append({"name": f"oar{i}", "mesh": i, "translation": [FESTE[0], FESTE[1], FESTE[2] * side], "rotation": list(dreining(side, 0))})
        ut = legg([dreining(side, 2 * math.pi * k / NOKLER) for k in range(NOKLER + 1)], "4f", 5126, "VEC4")
        spor.append({"input": tid, "output": ut, "interpolation": "LINEAR"})
        kanaler.append({"sampler": i, "target": {"node": i + 1, "path": "rotation"}})
    gltf = {"asset": {"version": "2.0", "generator": "Nordic Boats lag_effekter.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": noder, "meshes": masker,
            "materials": [{"name": "wood", "pbrMetallicRoughness": {"baseColorFactor": [.42, .27, .14, 1], "metallicFactor": 0, "roughnessFactor": .8}}],
            "animations": [{"name": "row", "samplers": spor, "channels": kanaler}], "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(data)}]}
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    (SRC / "models").mkdir(exist_ok=True)
    (SRC / "models/oars.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(data)) + struct.pack("<I4s", len(js), b"JSON") + js
                                          + struct.pack("<I4s", len(data), b"BIN\0") + bytes(data))


HZ, SEK = 32000, 2
t = np.arange(HZ * SEK) / HZ


def slag(tid, hz, demp):
    """Et dempet slag i løkka, som ringer videre over skjøten."""
    d = (t - tid) % SEK
    return np.exp(-d * demp) * np.sin(2 * np.pi * hz * d)


arer()
# Liten tosylindret båtmotor: ujevne dunk, sju tenninger i sekundet.
s = sum(slag(i / 7 + (.02 if i % 2 else 0), 74 + 9 * (i % 2), 26) * (1 + .3 * (i % 2)) + .25 * slag(i / 7, 310, 70) for i in range(7 * SEK))
s = s + .12 * np.sin(2 * np.pi * 37 * t)
(SRC / "sounds").mkdir(exist_ok=True)
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(HZ), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact",
                "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "3", str(SRC / "sounds/engine.ogg")],
               input=(s / np.abs(s).max() * .8 * 32767).astype("<i2").tobytes(), check=True)
