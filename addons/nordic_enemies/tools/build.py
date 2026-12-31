#!/usr/bin/env python3
"""Makes the animals and trolls of Nordic Enemies (beasts.py, folk.py), the arrow and the boulder, and the chief's clothes.
    python3 tools/build.py
Writes src/mobs.json, src/models/*.glb and src/textures/chief.png (needs Pillow). outlaw.glb is only given its blow."""
import colorsys, json, struct
from pathlib import Path
from PIL import Image
import beasts
import folk
from sculpt import Model, quat

SRC = Path(__file__).resolve().parent.parent / "src"
P = "nordic_enemies:"


def hunter(health, damage, rng, cooldown, chase, prey=("player",)):
    return [{"do": "attack_melee", "when": "provoked", "damage": damage, "range": rng, "cooldown": cooldown, "chase_range": 24, "give_up": 12},
            {"do": "hunt", "prey": list(prey), "damage": damage, "range": rng, "cooldown": cooldown, "chase_range": chase}]


def mob(name, health, size, speed, chase_speed, behaviors, drops, habitat=None, sound=None, **more):
    m = {"id": P + name, "type": "hostile", "health": health, "width": size[0], "height": size[1], "speed": speed, "chase_speed": chase_speed,
         "habitat": habitat or {"biomes": []}, "behaviors": behaviors, "drops": drops}
    if sound:
        m["sounds"] = {k: "base:%s_%s" % (sound, k) for k in ("idle", "hurt", "die")}
    m.update(more)
    return m


def drop(item, lo, hi, chance=1.0):
    return {"item": "base:" + item, "chance": chance, "min": lo, "max": hi}


def ours(item, lo, hi, chance=1.0):
    return {"item": P + item, "chance": chance, "min": lo, "max": hi}


def wander(idle, radius):
    return [{"do": "wander", "idle": idle, "radius": radius}]


def mobs():
    meat = lambda lo, hi: [drop("raw_meat", lo, hi), drop("leather", 1, 2)]
    return [
        mob("boar", 18, (0.8, 1.0), 1.6, 4.6, hunter(18, 4, 1.4, 1.4, 7) + wander([3, 8], 8), meat(2, 4),
            {"biomes": ["#forest", "#grassland", "#swamp"], "group": [1, 3], "weight": 0.6}, "badger"),
        mob("wolverine", 20, (0.7, 0.8), 1.7, 4.4, hunter(20, 4, 1.3, 1.0, 11, ("player", "base:sheep", "nordic_animals:hare", "nordic_animals:winter_hare")) + wander([2, 6], 12),
            meat(1, 2), {"biomes": ["#mountain", "#cold", "base:tundra"], "group": [1, 1], "weight": 0.6}, "badger"),
        mob("lynx", 18, (0.7, 1.0), 1.8, 5.4, hunter(18, 5, 1.4, 1.3, 14, ("player", "base:sheep", "base:chicken", "nordic_animals:hare", "nordic_animals:winter_hare", "nordic_animals:red_deer")) + wander([4, 10], 14),
            meat(1, 2), {"biomes": ["#forest"], "group": [1, 1], "weight": 0.6, "time": "night"}),
        mob("muskox", 40, (1.2, 1.6), 1.2, 4.8, hunter(40, 7, 1.8, 2.0, 6) + [{"do": "herd", "radius": 14, "spread": 4}] + wander([5, 14], 6),
            [drop("raw_meat", 4, 6), drop("leather", 2, 3), drop("wool", 2, 4)],
            {"biomes": ["base:tundra", "base:peaks", "#snowy"], "group": [2, 4], "weight": 0.5}, "moose"),
        mob("viper", 4, (0.4, 0.25), 0.8, 2.2, hunter(4, 1, 0.9, 2.5, 3) + wander([6, 16], 4), [],
            {"biomes": ["#swamp", "#grassland", "#wet"], "group": [1, 1], "weight": 0.4, "time": "day"}),
        mob("forest_troll", 80, (1.3, 2.7), 1.3, 3.6,
            hunter(80, 8, 2.0, 2.2, 14) + wander([3, 9], 10), [ours("troll_hide", 2, 4), drop("gold_ingot", 1, 3), drop("diamond", 1, 1, 0.15)], sound="bear"),
        mob("mountain_troll", 160, (1.8, 3.8), 1.2, 3.4,
            [{"do": P + "shoot", "kind": "boulder"}] + hunter(160, 12, 2.6, 2.6, 16) + wander([4, 12], 8),
            [ours("troll_hide", 4, 7), drop("gold_ingot", 3, 6), drop("diamond", 1, 3, 0.7), drop("iron_ingot", 2, 5)], sound="bear"),
        mob("draug", 34, (0.7, 1.9), 1.4, 3.8, hunter(34, 5, 1.6, 1.6, 16) + wander([2, 6], 10),
            [drop("gold_ingot", 1, 2, 0.6), ours("draug_iron", 1, 3)]),
        mob("werewolf", 45, (0.8, 2.1), 1.9, 5.0, hunter(45, 6, 1.8, 1.1, 22) + wander([1, 4], 14), [drop("leather", 2, 4), drop("raw_meat", 1, 3)], sound="bear"),
        # calm in his grave until someone hits him or opens a chest there (barrow.lua)
        mob("barrow_dweller", 60, (0.7, 1.95), 1.3, 3.4, hunter(60, 6, 1.9, 1.3, 0)[:1], [drop("gold_ingot", 2, 4), drop("iron_sword", 1, 1, 0.35), drop("copper_ingot", 1, 4)]),
        # lies still in the water where it was put; what it does to the one it gets hold of is in nokken.lua
        mob("nokken", 40, (0.8, 1.6), 1.3, 3.6, hunter(40, 3, 2.4, 1.6, 9), [drop("gold_ingot", 1, 3, 0.7), drop("diamond", 1, 1, 0.2)], water=True),
    ]


MODELS = {"boar": (beasts.boar, 1), "wolverine": (beasts.wolverine, 1), "lynx": (beasts.lynx, 1), "muskox": (beasts.muskox, 1), "viper": (beasts.viper, 1),
          "forest_troll": (lambda m: folk.troll(m, False), 1.15), "mountain_troll": (lambda m: folk.troll(m, True), 1.6), "draug": (folk.draug, 1),
          "werewolf": (folk.werewolf, 1), "barrow_dweller": (folk.barrow, 1), "nokken": (folk.nokken, 1)}


def glb(path, boxes):
    """A small model of plain coloured boxes: [(size, middle, "#rrggbb")]."""
    data, views, accessors, meshes, materials = bytearray(), [], [], [], []
    faces = [((1, 0, 0), (0, 1, 0), (0, 0, 1)), ((-1, 0, 0), (0, 0, 1), (0, 1, 0)), ((0, 1, 0), (0, 0, 1), (1, 0, 0)),
             ((0, -1, 0), (1, 0, 0), (0, 0, 1)), ((0, 0, 1), (1, 0, 0), (0, 1, 0)), ((0, 0, -1), (0, 1, 0), (1, 0, 0))]
    prims = []
    for size, mid, color in boxes:
        pos, nor, idx = [], [], []
        for n, u, v in faces:
            at = len(pos)
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                pos.append([mid[i] + size[i] / 2 * (n[i] + a * u[i] + b * v[i]) for i in range(3)])
                nor.append(n)
            idx += [at, at + 1, at + 2, at, at + 2, at + 3]
        ids = []
        for values, fmt, kind, comp in ((pos, "<3f", "VEC3", 5126), (nor, "<3f", "VEC3", 5126), (idx, "<H", "SCALAR", 5123)):
            start = len(data)
            for val in values:
                data.extend(struct.pack(fmt, *val) if kind == "VEC3" else struct.pack(fmt, val))
            views.append({"buffer": 0, "byteOffset": start, "byteLength": len(data) - start})
            data.extend(b"\0" * (-len(data) % 4))
            acc = {"bufferView": len(views) - 1, "componentType": comp, "count": len(values), "type": kind}
            if not accessors or len(ids) == 0:
                acc["min"] = [min(p[i] for p in values) for i in range(3)]
                acc["max"] = [max(p[i] for p in values) for i in range(3)]
            accessors.append(acc)
            ids.append(len(accessors) - 1)
        rgb = [(int(color[i:i + 2], 16) / 255) ** 2.2 for i in (1, 3, 5)]
        materials.append({"pbrMetallicRoughness": {"baseColorFactor": rgb + [1], "metallicFactor": 0, "roughnessFactor": 0.9}})
        prims.append({"attributes": {"POSITION": ids[0], "NORMAL": ids[1]}, "indices": ids[2], "material": len(materials) - 1})
    meshes = [{"primitives": prims}]
    doc = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}], "meshes": meshes,
                      "materials": materials, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(data)}]}).encode()
    doc += b" " * (-len(doc) % 4)
    body = struct.pack("<II", len(doc), 0x4E4F534A) + doc + struct.pack("<II", len(data), 0x004E4942) + bytes(data)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 12 + len(body)) + body)


def outlaw_blow():
    """Gives the figure of the robbers (outlaw.glb) the clip Attack: a chop with the right hand. Does nothing when it is there."""
    path = SRC / "models/outlaw.glb"
    raw = path.read_bytes()
    n = struct.unpack("<I", raw[12:16])[0]
    doc, data = json.loads(raw[20:20 + n]), bytearray(raw[28 + n:])
    if any(a["name"] == "Attack" for a in doc["animations"]):
        return
    keys = {"Body": ((0, 0, 0), (4, -14, 0), (-12, 16, 0), (0, 0, 0)), "Head": ((0, 0, 0), (0, 12, 0), (8, -12, 0), (0, 0, 0)), "Arm_R": ((0, 0, 0), (150, 0, 0), (42, 0, 0), (0, 0, 0)),
            "Arm_R_Lower": ((0, 0, 0), (45, 0, 0), (6, 0, 0), (0, 0, 0)), "Arm_L": ((0, 0, 0), (-10, 0, 0), (-28, 0, 0), (0, 0, 0))}

    def put(values, fmt, kind, **lim):
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": struct.calcsize(fmt) * len(values)})
        for v in values:
            data.extend(struct.pack(fmt, *v))
        doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5126, "count": len(values), "type": kind, **lim})
        return len(doc["accessors"]) - 1
    data.extend(b"\0" * (-len(data) % 4))
    time = put([(0,), (0.12,), (0.2,), (0.5,)], "<f", "SCALAR", min=[0], max=[0.5])
    names = [x.get("name") for x in doc["nodes"]]
    clip = {"name": "Attack", "channels": [], "samplers": []}
    for joint, turns in keys.items():
        clip["channels"].append({"sampler": len(clip["samplers"]), "target": {"node": names.index(joint), "path": "rotation"}})
        clip["samplers"].append({"input": time, "output": put([quat(*r) for r in turns], "<4f", "VEC4")})
    doc["animations"].append(clip)
    doc["buffers"][0]["byteLength"] = len(data)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(data)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(data), 0x004E4942) + bytes(data))


def chief():
    """The chief: the robber's clothes, turned to dark red."""
    img = Image.open(SRC / "textures/robber.png").convert("RGBA")
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            if a and not (0.02 < h < 0.11 and s > 0.3 and l > 0.45):  # not the skin
                r, g, b = colorsys.hls_to_rgb(0.99, l * 0.85, 0.55)
                px[x, y] = (round(r * 255), round(g * 255), round(b * 255), a)
    img.save(SRC / "textures/chief.png")


if __name__ == "__main__":
    out = mobs()
    text = '{ "mobs": [\n' + ",\n".join(json.dumps(m, separators=(",", ":")) for m in out) + "\n] }\n"
    (SRC / "mobs.json").write_text(text)
    glb(SRC / "models/arrow.glb", [((0.04, 0.04, 0.6), (0, 0, 0.3), "#8a6a40"), ((0.07, 0.07, 0.12), (0, 0, -0.04), "#9aa0a8"),
                                   ((0.14, 0.02, 0.14), (0, 0, 0.55), "#e8e4d8"), ((0.02, 0.14, 0.14), (0, 0, 0.55), "#e8e4d8")])
    glb(SRC / "models/boulder.glb", [((0.7, 0.6, 0.6), (0, 0, 0), "#77797a"), ((0.45, 0.75, 0.45), (0.04, 0.03, 0.02), "#8a8c8a"),
                                     ((0.55, 0.4, 0.75), (-0.05, -0.02, 0), "#66696a"), ((0.3, 0.1, 0.3), (0, 0.38, 0), "#5c7a34")])
    chief()
    outlaw_blow()
    for name, (draw, scale) in MODELS.items():
        m = Model(name, scale)
        draw(m)
        print(name, m.save(SRC / "models" / (name + ".glb")), "triangles")
