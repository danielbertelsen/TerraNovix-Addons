#!/usr/bin/env python3
"""Draws the clothes of the villagers: the player's skin of the base game (its .glb, own work) with other colours, hair and aprons.
    python3 tools/skins.py <terranovix-checkout>
Writes src/models/villager.glb and src/textures/<profession>_<m|f>.png (needs Pillow)."""
import colorsys, io, json, struct, sys
from pathlib import Path
from PIL import Image

SRC = Path(__file__).resolve().parent.parent / "src"
GLB = Path(sys.argv[1]) / "game/mods/base/models/player.glb"
CLIPS = ("Idle", "Walk", "Sprint", "Hit", "Death", "Lie", "Wave")
S = 4  # pixels per texel of the 64 x 64 layout

SKIN = ["#cf9468", "#e0ab84", "#d9a07a", "#b97f58"]
# profession: shirt, trousers (man), dress (woman), hair (man), hair (woman), apron or None, trim, beard
PEOPLE = {
    "chief": ("#7a2430", "#33302e", "#6a2038", "#9a9790", "#8c5a2c", None, "#c9a24a", True),
    "priest": ("#2c2a30", "#2c2a30", "#34323c", "#6e6a66", "#4a3524", None, "#d8d4c8", True),
    "trader": ("#2f5f78", "#4a3c2e", "#3a6a5a", "#5a3a20", "#b0783a", None, "#c9a24a", False),
    "farmer": ("#7d6a3a", "#4b4a3e", "#8a5a34", "#a87a3c", "#c49a50", None, "#5a4526", True),
    "villager": ("#8d8672", "#4a4338", "#5c6f86", "#4a3222", "#7a4a26", None, "#5b4a3a", False),
    "miller": ("#c9c0a8", "#6a6050", "#b8a888", "#8a6a48", "#a08060", "#e4ddcc", "#8a7a60", False),
    "hunter": ("#4a5a36", "#4e3d2a", "#50603a", "#3a2a1e", "#5a3820", None, "#6a4a2c", True),
    "weaver": ("#6a4a7a", "#3e3a48", "#8a4a6a", "#5a4a3a", "#d0a860", None, "#e0c890", False),
    "innkeeper": ("#8a3f2c", "#3f362e", "#9a4a30", "#6a4426", "#8a4a24", "#d8ceb8", "#5a3a24", True),
    "smith": ("#55504c", "#37332f", "#5a4a44", "#2c2420", "#3a2820", "#5a3a24", "#3a2a1e", True),
    "carpenter": ("#9a7a4a", "#5a4a36", "#7a6a3e", "#8a5a2e", "#9a6a3a", "#7a5632", "#4a3420", False),
    "baker": ("#d6cdb8", "#5c5146", "#c0a890", "#7a5a3a", "#a8703a", "#efe9dc", "#b8a888", False),
    "guard": ("#3a4a66", "#33363e", "#3a4a66", "#5a4028", "#6a4a2a", None, "#8e9299", True),
}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def player_skin():
    b = GLB.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    v = j["bufferViews"][j["images"][0]["bufferView"]]
    at = 28 + n + v.get("byteOffset", 0)
    return Image.open(io.BytesIO(b[at:at + v["byteLength"]])).convert("RGBA")


def write_model():
    """The player's figure with only the clips the villagers use and without its picture. A clip of the player names only the
    limbs it turns: the others would keep the pose of the last clip, and be drawn in one point (Godot takes a place that no track names as
    zero). So every clip gets the resting place and turn of every limb it leaves out
    (the turn a hair off zero: Godot throws away a track that does nothing)."""
    b = GLB.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    j, old = json.loads(b[20:20 + n]), b[28 + n:]
    out, views, accessors, seen = bytearray(), [], [], {}

    def add(data, accessor):
        out.extend(b"\0" * (-len(out) % 4))
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(data)})
        out.extend(data)
        accessors.append({**accessor, "bufferView": len(views) - 1})
        accessors[-1].pop("byteOffset", None)
        return len(accessors) - 1

    def keep(i):
        if i not in seen:
            a = j["accessors"][i]
            v = j["bufferViews"][a["bufferView"]]
            assert "byteStride" not in v and "sparse" not in a
            size = a["count"] * {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]] * {5121: 1, 5123: 2, 5125: 4, 5126: 4}[a["componentType"]]
            at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
            seen[i] = add(old[at:at + size], a)
        return seen[i]

    for m in j["meshes"]:
        for p in m["primitives"]:
            p["attributes"] = {k: keep(i) for k, i in p["attributes"].items()}
            p["indices"] = keep(p["indices"])
    j["animations"] = [a for a in j["animations"] if a["name"] in CLIPS]
    start = add(struct.pack("<f", 0), {"componentType": 5126, "count": 1, "type": "SCALAR", "min": [0], "max": [0]})
    limbs = sorted({c["target"]["node"] for a in j["animations"] for c in a["channels"]})
    rest = {(node, path): add(struct.pack("<%df" % len(v), *v), {"componentType": 5126, "count": 1, "type": "VEC%d" % len(v)})
            for node in limbs for path, v in (("translation", j["nodes"][node].get("translation", [0, 0, 0])), ("rotation", [0.002, 0, 0, 0.999998]))}
    for a in j["animations"]:
        for s in a["samplers"]:
            s["input"], s["output"] = keep(s["input"]), keep(s["output"])
        named = {(c["target"]["node"], c["target"]["path"]) for c in a["channels"]}
        for (node, path), at in rest.items():
            if (node, path) not in named:
                a["samplers"].append({"input": start, "output": at, "interpolation": "STEP"})
                a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": node, "path": path}})
    for k in ("images", "textures", "samplers"):
        j.pop(k, None)
    j["materials"] = [{"name": "villager", "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.9}}]
    for m in j["meshes"]:
        for p in m["primitives"]:
            p["material"] = 0
    out.extend(b"\0" * (-len(out) % 4))
    j.update(bufferViews=views, accessors=accessors, buffers=[{"byteLength": len(out)}])
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    (SRC / "models/villager.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)) + struct.pack("<I4s", len(text), b"JSON") + text
                                              + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))


def part(r, g, b, y):
    """What a pixel of the player is: skin, shirt, trousers, hair or leather (belt and boots)."""
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if v > 0.62 and s > 0.3 and h < 0.12:
        return "skin", 0.80
    if 0.3 < h < 0.5 and s > 0.08:
        return "shirt", 0.42
    if 0.52 < h < 0.75:
        return "legs", 0.33
    if y < 16 * S and h < 0.12 and v < 0.45:
        return "hair", 0.28
    return None, 1


def draw(base, name, woman, k):
    shirt, legs, dress, hair_m, hair_w, apron, trim, beard = PEOPLE[name]
    colours = {"skin": rgb(SKIN[k % len(SKIN)]), "shirt": rgb(dress if woman else shirt), "legs": rgb(dress if woman else legs), "hair": rgb(hair_w if woman else hair_m)}
    im = base.copy()
    px = im.load()

    def shade(c, f):
        return tuple(max(0, min(255, round(v * f))) for v in c) + (255,)

    light = {}
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if not a:
                continue
            what, mean = part(r, g, b, y)
            light[x, y] = max(r, g, b) / 255 / (mean if what else 0.35)
            if what:
                px[x, y] = shade(colours[what], light[x, y])

    def fill(x0, y0, x1, y1, c):  # in texels, the pattern of the cloth stays
        for y in range(round(y0 * S), round(y1 * S)):
            for x in range(round(x0 * S), round(x1 * S)):
                if px[x, y][3]:
                    px[x, y] = shade(c, min(1.15, max(0.8, light.get((x, y), 1))))

    hair, edge = colours["hair"], rgb(trim)
    if woman:  # long hair: down the sides and over the shoulders, a hem along the dress
        fill(0, 11, 5, 16, hair), fill(19, 11, 24, 16, hair), fill(32, 20, 40, 25, hair)
        fill(8, 10, 9, 14, hair), fill(15, 10, 16, 14, hair)
        fill(0, 29, 16, 30, edge), fill(16, 61, 32, 62, edge)
    elif beard:
        fill(8, 14, 16, 16, hair), fill(8, 13, 9, 14, hair), fill(15, 13, 16, 14, hair), fill(5, 13, 8, 16, hair), fill(16, 13, 19, 16, hair)
        fill(10.5, 14, 13.5, 14.5, shade(hair, 0.6)[:3])
    if apron:
        c = rgb(apron)
        fill(21, 22, 27, 32, c), fill(4, 20, 8, 27, c), fill(20, 52, 24, 59, c)
    else:  # an edge down the front and round the sleeves
        fill(23, 20, 25, 30, edge), fill(40, 27, 56, 28, edge), fill(32, 59, 48, 60, edge)
    if name == "chief":  # a gold band in the hair and a fur collar
        fill(0, 9, 32, 10, edge), fill(16, 20, 40, 22, rgb("#b8aa94"))
    if name == "guard":  # a grey mail shirt under the coat
        fill(20, 24, 28, 30, rgb("#7d828a")), fill(32, 24, 40, 30, rgb("#7d828a"))
    if name in ("hunter", "farmer", "miller") and not woman:  # a cap
        fill(8, 0, 16, 8, shade(edge, 1.1)[:3]), fill(0, 8, 32, 10, edge)
    return im


def main():
    (SRC / "textures").mkdir(exist_ok=True)
    (SRC / "models").mkdir(exist_ok=True)
    write_model()
    base = player_skin()
    for i, name in enumerate(PEOPLE):
        for w in (0, 1):
            im = draw(base, name, w, i + w).quantize(96, method=Image.Quantize.FASTOCTREE)
            im.save(SRC / "textures" / ("%s_%s.png" % (name, "mf"[w])))


main()
