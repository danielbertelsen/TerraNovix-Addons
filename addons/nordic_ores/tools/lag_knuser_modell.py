#!/usr/bin/env python3
"""Nordic Ores: lager plassholdermodellen src/models/crusher.glb for den formede knuseren (API 1.101).
3x3x3 blokker, origo midt på undersiden av kontrolleren (midterste lag), panelsiden er -z.
Klipp: «Idle» står stille, «Run» snurrer valsene i trakta og svinghjulet på siden.
GPT lager den ekte modellen; den må ha samme origo, mål og klippnavn. Ingen eksterne pakker.
Bygd på samme måte som tools/lag_formet_eksempel.py i TerraNovix. Kjør fra mappa nordic_ores:
    python3 tools/lag_knuser_modell.py"""
import json, math, os, struct

UT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "models", "crusher.glb")


def boks(x0, y0, z0, x1, y1, z1):
    flater = [((0, 0, 1), [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]),
              ((0, 0, -1), [(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)]),
              ((1, 0, 0), [(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)]),
              ((-1, 0, 0), [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)]),
              ((0, 1, 0), [(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)]),
              ((0, -1, 0), [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)])]
    pos, nor, uv, idx = [], [], [], []
    for n, ps in flater:
        b = len(pos)
        for p, t in zip(ps, [(0, 1), (1, 1), (1, 0), (0, 0)]):
            pos.append(p); nor.append(n); uv.append(t)
        idx += [b, b + 1, b + 2, b, b + 2, b + 3]
    return pos, nor, uv, idx


def quat_x(ang):
    return (math.sin(ang / 2), 0.0, 0.0, math.cos(ang / 2))


def main():
    bin_ = bytearray()
    views, accs = [], []

    def legg(data, fmt, comp, typ, target=None, mm=False):
        while len(bin_) % 4: bin_.append(0)
        start = len(bin_)
        n = 0
        for rad in data:
            r = rad if isinstance(rad, (tuple, list)) else (rad,)
            bin_.extend(struct.pack("<" + fmt * len(r), *r)); n += 1
        v = {"buffer": 0, "byteOffset": start, "byteLength": len(bin_) - start}
        if target: v["target"] = target
        views.append(v)
        a = {"bufferView": len(views) - 1, "componentType": comp, "count": n, "type": typ}
        if mm:
            flat = [x for r in data for x in r]
            a["min"] = [min(flat[i::3]) for i in range(3)]; a["max"] = [max(flat[i::3]) for i in range(3)]
        accs.append(a)
        return len(accs) - 1

    def mesh(b, farge):
        pos, nor, uv, idx = b
        return {"primitives": [{"attributes": {"POSITION": legg(pos, "f", 5126, "VEC3", 34962, True),
                                               "NORMAL": legg(nor, "f", 5126, "VEC3", 34962),
                                               "TEXCOORD_0": legg(uv, "f", 5126, "VEC2", 34962)},
                                "indices": legg(idx, "H", 5123, "SCALAR", 34963), "material": farge}]}

    # materialer: 0 stål, 1 kropp, 2 panel, 3 valser
    meshes = [mesh(boks(-1.5, -1.0, -1.5, 1.5, -0.7, 1.5), 0),      # 0 sokkel
              mesh(boks(-1.4, -0.7, -1.4, 1.4, 1.2, 1.4), 1),       # 1 kropp
              mesh(boks(-1.2, 1.2, -1.2, 1.2, 2.0, 1.2), 0),        # 2 trakt
              mesh(boks(-0.5, -0.4, -1.5, 0.5, 0.5, -1.4), 2),      # 3 panel foran
              mesh(boks(-0.9, -0.12, -0.12, 0.9, 0.12, 0.12), 3),   # 4 vals (brukes to ganger)
              mesh(boks(-0.07, -0.6, -0.6, 0.07, 0.6, 0.6), 0)]     # 5 svinghjul
    nodes = [{"name": "root", "children": [1, 2, 3, 4, 5, 6, 7]},
             {"name": "base", "mesh": 0}, {"name": "body", "mesh": 1}, {"name": "hopper", "mesh": 2},
             {"name": "panel", "mesh": 3},
             {"name": "roller_a", "mesh": 4, "translation": [0, 2.02, -0.3]},
             {"name": "roller_b", "mesh": 4, "translation": [0, 2.02, 0.3]},
             {"name": "flywheel", "mesh": 5, "translation": [1.48, 0.2, 0]}]
    anims = []

    def klipp(navn, kanaler):
        samplers, chans = [], []
        for node, tider, verdier in kanaler:
            t = legg(tider, "f", 5126, "SCALAR")
            accs[t]["min"] = [min(tider)]; accs[t]["max"] = [max(tider)]
            v = legg(verdier, "f", 5126, "VEC4")
            samplers.append({"input": t, "output": v, "interpolation": "LINEAR"})
            chans.append({"sampler": len(samplers) - 1, "target": {"node": node, "path": "rotation"}})
        anims.append({"name": navn, "samplers": samplers, "channels": chans})

    stille = [0.0, 1.0], [quat_x(0), quat_x(0)]
    tider = [i * 0.25 for i in range(5)]
    fram = [quat_x(i * math.pi / 2) for i in range(5)]
    bak = [quat_x(-i * math.pi / 2) for i in range(5)]
    klipp("Idle", [(5, *stille), (6, *stille), (7, *stille)])
    klipp("Run", [(5, tider, fram), (6, tider, bak), (7, [t * 2 for t in tider], fram)])
    mat = lambda navn, rgb, metal, ru: {"name": navn, "pbrMetallicRoughness": {"baseColorFactor": rgb + [1],
                                                                               "metallicFactor": metal, "roughnessFactor": ru}}
    gltf = {"asset": {"version": "2.0", "generator": "Nordic Ores lag_knuser_modell.py"}, "scene": 0,
            "scenes": [{"nodes": [0]}], "nodes": nodes, "meshes": meshes,
            "materials": [mat("steel", [0.42, 0.44, 0.47], 0.4, 0.7), mat("body", [0.55, 0.36, 0.2], 0.2, 0.85),
                          mat("panel", [0.15, 0.16, 0.18], 0.1, 0.6), mat("rollers", [0.7, 0.68, 0.62], 0.7, 0.4)],
            "animations": anims, "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(bin_)}]}
    js = json.dumps(gltf).encode()
    js += b" " * (-len(js) % 4)
    while len(bin_) % 4: bin_.append(0)
    glb = (struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(bin_)) + struct.pack("<II", len(js), 0x4E4F534A) + js
           + struct.pack("<II", len(bin_), 0x004E4942) + bytes(bin_))
    os.makedirs(os.path.dirname(UT), exist_ok=True)
    open(UT, "wb").write(glb)
    print("skrev", os.path.normpath(UT), len(glb), "byte")


main()
