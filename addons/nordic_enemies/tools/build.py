#!/usr/bin/env python3
"""Draws the animals and trolls of Nordic Enemies (boxes, the same way the base game draws its animals), the arrow and the
boulder (.glb) and the chief's clothes.
    python3 tools/build.py
Writes src/mobs.json, src/models/{arrow,boulder}.glb and src/textures/chief.png (needs Pillow)."""
import colorsys, json, struct
from pathlib import Path
from PIL import Image

SRC = Path(__file__).resolve().parent.parent / "src"
P = "nordic_enemies:"


def box(size, pos, color, anim=None, pivot=None, tex="base:mob_fur", rot=None):
    """A box with its middle at `pos` (x right, y up, -z forward). With `pivot` it swings round that point."""
    b = {"size": [round(v, 3) for v in size], "color": color}
    if pivot:
        b["pivot"] = [round(v, 3) for v in pivot]
        b["offset"] = [round(pos[i] - pivot[i], 3) for i in range(3)]
    else:
        b["pos"] = [round(v, 3) for v in pos]
    if anim:
        b["anim"] = anim
    if rot:
        b["rot"] = rot
    if tex:
        b["texture"] = tex
    return b


def pair(size, pos, color, **kw):
    """The same box on both sides."""
    return [box(size, (s * pos[0], pos[1], pos[2]), color, **kw) for s in (-1, 1)]


def legs(x, hip, front, back, width, upper, lower, hoof):
    """Four legs from the hip height down to the ground, diagonal pairs moving together."""
    out = []
    for sx, z, anim in ((-1, front, "leg_a"), (1, front, "leg_b"), (-1, back, "leg_b"), (1, back, "leg_a")):
        at = (sx * x, hip, z)
        out.append(box((width, hip * 0.55, width * 1.15), (sx * x, hip * 0.72, z), upper, anim, at))
        out.append(box((width * 0.75, hip * 0.5, width * 0.85), (sx * x, hip * 0.29, z), lower, anim, at))
        out.append(box((width * 0.95, hip * 0.09, width * 1.2), (sx * x, hip * 0.045, z - width * 0.12), hoof, anim, at, tex=None))
    return out


def boar():
    dark, mid, light, snout = "#584436", "#76604c", "#967c62", "#8a6258"
    head = (0, 0.66, -0.52)
    p = legs(0.2, 0.42, -0.34, 0.36, 0.15, mid, dark, "#201a16")
    p += [box((0.56, 0.5, 0.6), (0, 0.66, -0.22), dark), box((0.5, 0.44, 0.52), (0, 0.62, 0.28), mid),
          box((0.38, 0.14, 0.42), (0, 0.92, -0.24), dark), box((0.1, 0.12, 0.86), (0, 0.97, -0.05), "#3c2e24"),
          box((0.4, 0.1, 0.8), (0, 0.4, 0.02), light)]
    p += [box((0.36, 0.34, 0.3), (0, 0.66, -0.66), mid, "head", head), box((0.24, 0.22, 0.24), (0, 0.58, -0.9), mid, "head", head),
          box((0.2, 0.18, 0.06), (0, 0.58, -1.05), snout, "head", head, tex="base:mob_skin")]
    for s in (-1, 1):
        p += [box((0.04, 0.04, 0.02), (s * 0.05, 0.6, -1.09), "#3a2420", "head", head, tex=None),
              box((0.05, 0.16, 0.05), (s * 0.14, 0.6, -0.95), "#e8dfc8", "head", head, tex="base:mob_horn", rot=[20, 0, s * -20]),
              box((0.06, 0.05, 0.02), (s * 0.13, 0.75, -0.82), "#d0402a", "head", head, tex=None),
              box((0.1, 0.16, 0.06), (s * 0.15, 0.9, -0.6), dark, "head", head)]
    p += [box((0.06, 0.26, 0.06), (0, 0.62, 0.58), dark, "tail", (0, 0.76, 0.54), rot=[30, 0, 0]),
          box((0.1, 0.1, 0.1), (0, 0.46, 0.66), "#3c2e24", "tail", (0, 0.76, 0.54))]
    return p


def wolverine():
    dark, mid, band, face = "#3e3026", "#5c4430", "#c09c6a", "#886a4a"
    head = (0, 0.52, -0.4)
    p = legs(0.19, 0.3, -0.26, 0.28, 0.14, dark, dark, "#141010")
    p += [box((0.46, 0.34, 0.46), (0, 0.48, -0.18), dark), box((0.44, 0.34, 0.4), (0, 0.5, 0.22), dark),
          box((0.3, 0.1, 0.5), (0, 0.7, 0.04), mid)]
    p += pair((0.04, 0.12, 0.62), (0.235, 0.54, 0.02), band) + pair((0.04, 0.08, 0.3), (0.235, 0.46, 0.24), band)
    p += [box((0.32, 0.28, 0.24), (0, 0.54, -0.52), mid, "head", head), box((0.33, 0.08, 0.12), (0, 0.64, -0.6), band, "head", head),
          box((0.18, 0.14, 0.16), (0, 0.48, -0.7), face, "head", head), box((0.09, 0.06, 0.04), (0, 0.53, -0.79), "#101010", "head", head, tex=None),
          box((0.12, 0.03, 0.02), (0, 0.43, -0.785), "#f0ece0", "head", head, tex=None)]
    for s in (-1, 1):
        p += [box((0.045, 0.045, 0.02), (s * 0.09, 0.58, -0.645), "#e0a030", "head", head, tex=None),
              box((0.09, 0.1, 0.06), (s * 0.13, 0.72, -0.48), dark, "head", head)]
        for x in (-0.04, 0, 0.04):
            p.append(box((0.025, 0.03, 0.07), (s * 0.19 + x, 0.02, -0.36), "#e8dfc8", "leg_a" if s < 0 else "leg_b", (s * 0.19, 0.3, -0.26), tex="base:mob_horn"))
    p += [box((0.18, 0.18, 0.28), (0, 0.5, 0.52), dark, "tail", (0, 0.56, 0.42)),
          box((0.12, 0.12, 0.18), (0, 0.45, 0.73), mid, "tail", (0, 0.56, 0.42))]
    return p


def lynx():
    fur, back, belly, spot = "#b59166", "#8f6e4a", "#e4d8c2", "#4a3626"
    head = (0, 0.86, -0.42)
    p = legs(0.17, 0.56, -0.3, 0.32, 0.13, fur, fur, belly)
    p += [box((0.42, 0.34, 0.42), (0, 0.72, -0.2), fur), box((0.4, 0.36, 0.42), (0, 0.76, 0.2), fur),
          box((0.3, 0.05, 0.72), (0, 0.95, 0.04), back), box((0.32, 0.08, 0.7), (0, 0.53, 0.0), belly)]
    for s in (-1, 1):
        for y, z in ((0.8, -0.24), (0.7, 0.04), (0.84, 0.16), (0.68, 0.3), (0.74, -0.08)):
            p.append(box((0.02, 0.055, 0.06), (s * 0.212, y, z), spot, tex=None))
    p += [box((0.3, 0.27, 0.24), (0, 0.94, -0.52), fur, "head", head), box((0.17, 0.11, 0.1), (0, 0.87, -0.68), belly, "head", head),
          box((0.07, 0.04, 0.03), (0, 0.92, -0.735), "#5a3430", "head", head, tex=None)]
    for s in (-1, 1):
        p += [box((0.1, 0.2, 0.16), (s * 0.18, 0.87, -0.5), belly, "head", head),
              box((0.055, 0.05, 0.02), (s * 0.08, 0.99, -0.645), "#d8b020", "head", head, tex=None),
              box((0.09, 0.14, 0.05), (s * 0.11, 1.12, -0.46), back, "head", head),
              box((0.03, 0.11, 0.03), (s * 0.11, 1.24, -0.46), "#17120e", "head", head, tex=None)]
    p += [box((0.11, 0.11, 0.18), (0, 0.8, 0.49), fur, "tail", (0, 0.82, 0.42)),
          box((0.115, 0.115, 0.08), (0, 0.8, 0.61), "#17120e", "tail", (0, 0.82, 0.42))]
    return p


def muskox():
    wool, long, saddle, face, horn = "#6e5240", "#523c2a", "#bcae8c", "#463428", "#d8ccb0"
    head = (0, 1.08, -0.7)
    p = legs(0.3, 0.62, -0.5, 0.52, 0.24, long, "#cdc3ac", "#1c1714")
    p += [box((0.96, 0.82, 0.8), (0, 1.0, -0.3), wool, tex="base:mob_wool"), box((0.86, 0.72, 0.72), (0, 0.94, 0.42), wool, tex="base:mob_wool"),
          box((0.7, 0.26, 0.56), (0, 1.5, -0.36), wool, tex="base:mob_wool"), box((0.6, 0.06, 0.6), (0, 1.33, 0.32), saddle, tex="base:mob_wool"),
          box((1.02, 0.44, 1.5), (0, 0.66, 0.04), long)]
    p += [box((0.5, 0.56, 0.36), (0, 1.06, -0.86), face, "head", head), box((0.34, 0.3, 0.2), (0, 0.88, -1.08), face, "head", head),
          box((0.3, 0.18, 0.04), (0, 0.84, -1.19), "#9a9284", "head", head, tex="base:mob_skin"),
          box((0.56, 0.14, 0.22), (0, 1.38, -0.9), horn, "head", head, tex="base:mob_horn")]
    for s in (-1, 1):
        p += [box((0.14, 0.36, 0.14), (s * 0.33, 1.21, -0.9), horn, "head", head, tex="base:mob_horn"),
              box((0.12, 0.12, 0.3), (s * 0.4, 1.03, -0.98), "#b0a488", "head", head, tex="base:mob_horn"),
              box((0.09, 0.16, 0.09), (s * 0.44, 1.1, -1.11), "#4a4036", "head", head, tex="base:mob_horn"),
              box((0.05, 0.05, 0.02), (s * 0.15, 1.16, -1.05), "#100c0a", "head", head, tex=None)]
    p += [box((0.2, 0.3, 0.14), (0, 0.98, 0.83), long, "tail", (0, 1.12, 0.78))]
    return p


def viper():
    """The adder: a low zigzag of segments with the head raised."""
    skin, zig = "#8a8068", "#2e2a22"
    p = []
    for i, x in enumerate((0.02, 0.09, 0.06, -0.05, -0.08, -0.02, 0.05)):
        z, w = -0.22 + i * 0.11, 0.11 - max(0, i - 2) * 0.012
        anim = "tail" if i > 3 else None
        piv = (0, 0.06, 0.14) if anim else None
        p.append(box((w, w * 0.8, 0.13), (x, w * 0.4, z), skin, anim, piv, tex="base:mob_shark_skin"))
        p.append(box((w * 0.45, 0.012, 0.07), (x + (0.02 if i % 2 else -0.02), w * 0.8 + 0.004, z), zig, anim, piv, tex=None))
    head = (0, 0.08, -0.26)
    p += [box((0.09, 0.09, 0.1), (0, 0.12, -0.3), skin, "head", head), box((0.13, 0.07, 0.13), (0, 0.17, -0.38), skin, "head", head),
          box((0.015, 0.008, 0.08), (0, 0.15, -0.47), "#c03020", "head", head, tex=None)]
    p += pair((0.025, 0.025, 0.02), (0.045, 0.19, -0.445), "#c0502a", anim="head", pivot=head, tex=None)
    return p


def troll(s, skin, dark, moss, hair, nose):
    """A troll: hunched, long arms to the knees, a great nose and a tail with a tuft. `s` scales it (1 = 2.4 blocks)."""
    def b(size, pos, color, anim=None, pivot=None, **kw):
        k = lambda v: [c * s for c in v]
        return box(k(size), k(pos), color, anim, k(pivot) if pivot else None, **kw)
    sk = {"tex": "base:mob_skin"}
    p = []
    for side, leg, arm in ((-1, "leg_a", "leg_b"), (1, "leg_b", "leg_a")):
        hip, shoulder = (side * 0.27, 0.9, 0.06), (side * 0.6, 1.72, -0.08)
        p += [b((0.34, 0.52, 0.36), (side * 0.27, 0.66, 0.06), dark, leg, hip, **sk),
              b((0.28, 0.46, 0.3), (side * 0.28, 0.24, 0.04), skin, leg, hip, **sk),
              b((0.36, 0.16, 0.54), (side * 0.29, 0.08, -0.06), dark, leg, hip, **sk),
              b((0.3, 0.34, 0.34), (side * 0.6, 1.68, -0.08), skin, arm, shoulder, **sk),
              b((0.24, 0.62, 0.26), (side * 0.66, 1.26, -0.1), skin, arm, shoulder, **sk),
              b((0.27, 0.52, 0.3), (side * 0.69, 0.76, -0.18), dark, arm, shoulder, **sk),
              b((0.34, 0.3, 0.34), (side * 0.7, 0.4, -0.22), skin, arm, shoulder, **sk)]
        for x in (-0.11, 0, 0.11):
            p += [b((0.08, 0.14, 0.09), (side * 0.7 + x, 0.2, -0.32), dark, arm, shoulder, **sk),
                  b((0.08, 0.06, 0.1), (side * 0.29 + x, 0.04, -0.36), "#2a241c", leg, hip, tex=None)]
    p += [b((0.86, 0.5, 0.56), (0, 1.12, 0.06), skin, **sk), b((1.02, 0.56, 0.68), (0, 1.6, -0.04), skin, **sk),
          b((0.86, 0.3, 0.52), (0, 1.96, 0.06), dark, **sk), b((0.9, 0.34, 0.62), (0, 0.92, 0.05), "#5a4630"),
          b((0.94, 0.1, 0.66), (0, 1.1, 0.05), "#3a2a1a", tex=None),
          b((0.6, 0.14, 0.42), (-0.14, 2.14, 0.1), moss), b((0.34, 0.14, 0.3), (0.28, 2.1, 0.2), moss),
          b((0.24, 0.5, 0.06), (0.2, 1.62, 0.33), moss), b((0.2, 0.3, 0.06), (-0.3, 1.42, 0.33), moss)]
    neck = (0, 1.8, -0.32)
    head = lambda size, pos, color, **kw: b(size, pos, color, "head", neck, **kw)
    p += [head((0.58, 0.52, 0.48), (0, 1.9, -0.54), skin, **sk), head((0.62, 0.12, 0.14), (0, 2.08, -0.76), dark, **sk),
          head((0.2, 0.22, 0.2), (0, 1.9, -0.84), nose, **sk), head((0.24, 0.24, 0.24), (0, 1.77, -0.93), nose, **sk),
          head((0.07, 0.07, 0.06), (0.09, 1.82, -1.05), dark, tex=None),
          head((0.44, 0.07, 0.04), (0, 1.69, -0.79), "#1c100c", tex=None), head((0.5, 0.14, 0.44), (0, 1.6, -0.54), dark, **sk),
          head((0.66, 0.18, 0.56), (0, 2.22, -0.5), hair), head((0.6, 0.6, 0.14), (0, 1.94, -0.26), hair),
          head((0.3, 0.16, 0.2), (-0.1, 2.34, -0.52), hair)]
    for side in (-1, 1):
        p += [head((0.09, 0.06, 0.03), (side * 0.17, 1.99, -0.79), "#f0b020", tex=None),
              head((0.1, 0.26, 0.07), (side * 0.36, 1.98, -0.5), skin, rot=[0, 0, side * -35], **sk),
              head((0.07, 0.14, 0.05), (side * 0.15, 1.75, -0.8), "#e0d4b0", tex="base:mob_horn"),
              head((0.12, 0.36, 0.34), (side * 0.33, 2.0, -0.42), hair)]
    tail = (0, 1.0, 0.34)
    p += [b((0.12, 0.12, 0.44), (0, 0.88, 0.52), skin, "tail", tail, rot=[-30, 0, 0], **sk),
          b((0.1, 0.34, 0.1), (0, 0.62, 0.72), skin, "tail", tail, **sk), b((0.24, 0.3, 0.24), (0, 0.38, 0.76), hair, "tail", tail)]
    return p


def draug():
    """The drowned fisherman: oilskins gone green, seaweed for a face, two pale eyes."""
    oil, dark, skin, weed, bone = "#3e4a3a", "#26302a", "#7f9a8c", "#2f5a34", "#cfd8c8"
    p = []
    for side, leg, arm in ((-1, "leg_a", "leg_b"), (1, "leg_b", "leg_a")):
        hip, shoulder = (side * 0.13, 0.82, 0), (side * 0.33, 1.4, 0)
        p += [box((0.22, 0.46, 0.24), (side * 0.13, 0.6, 0), dark, leg, hip), box((0.23, 0.38, 0.27), (side * 0.13, 0.19, -0.01), "#1a201c", leg, hip),
              box((0.18, 0.36, 0.2), (side * 0.34, 1.26, 0), oil, arm, shoulder), box((0.16, 0.36, 0.18), (side * 0.35, 0.92, -0.05), oil, arm, shoulder),
              box((0.13, 0.16, 0.14), (side * 0.35, 0.68, -0.07), skin, arm, shoulder, tex="base:mob_skin"),
              box((0.05, 0.3, 0.02), (side * 0.36, 0.62, -0.1), weed, arm, shoulder, tex=None)]
    p += [box((0.48, 0.64, 0.3), (0, 1.14, 0), oil), box((0.52, 0.12, 0.33), (0, 0.84, 0), dark), box((0.06, 0.5, 0.02), (0, 1.14, -0.155), "#b0a060", tex=None),
          box((0.16, 0.44, 0.03), (-0.17, 1.2, -0.165), weed, tex=None), box((0.1, 0.7, 0.03), (0.15, 1.0, 0.165), weed, tex=None),
          box((0.12, 0.3, 0.03), (0.2, 1.3, -0.165), weed, tex=None)]
    neck = (0, 1.48, 0)
    p += [box((0.3, 0.3, 0.3), (0, 1.64, -0.02), skin, "head", neck, tex="base:mob_skin"),
          box((0.46, 0.08, 0.46), (0, 1.82, 0), "#b08a20", "head", neck), box((0.34, 0.14, 0.34), (0, 1.92, 0.01), "#b08a20", "head", neck),
          box((0.4, 0.3, 0.08), (0, 1.66, 0.17), "#8a6c1c", "head", neck),
          box((0.3, 0.14, 0.05), (0, 1.53, -0.17), weed, "head", neck, tex=None), box((0.08, 0.3, 0.04), (0.08, 1.44, -0.18), weed, "head", neck, tex=None),
          box((0.14, 0.03, 0.02), (0, 1.59, -0.175), bone, "head", neck, tex=None)]
    p += pair((0.07, 0.05, 0.02), (0.075, 1.69, -0.175), "#d8ffe8", anim="head", pivot=neck, tex=None)
    return p


def hunter(health, damage, rng, cooldown, chase, prey=("player",)):
    return [{"do": "attack_melee", "when": "provoked", "damage": damage, "range": rng, "cooldown": cooldown, "chase_range": 24, "give_up": 12},
            {"do": "hunt", "prey": list(prey), "damage": damage, "range": rng, "cooldown": cooldown, "chase_range": chase}]


def mob(name, parts, health, size, speed, chase_speed, behaviors, drops, habitat=None, sound=None, **more):
    m = {"id": P + name, "type": "hostile", "health": health, "width": size[0], "height": size[1], "speed": speed, "chase_speed": chase_speed,
         "habitat": habitat or {"biomes": []}, "behaviors": behaviors, "drops": drops, "parts": parts}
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
        mob("boar", boar(), 18, (0.8, 1.0), 1.6, 4.6, hunter(18, 4, 1.4, 1.4, 7) + wander([3, 8], 8), meat(2, 4),
            {"biomes": ["#forest", "#grassland", "#swamp"], "group": [1, 3], "weight": 0.6}, "badger"),
        mob("wolverine", wolverine(), 20, (0.7, 0.8), 1.7, 4.4, hunter(20, 4, 1.3, 1.0, 11, ("player", "base:sheep", "nordic_animals:hare")) + wander([2, 6], 12),
            meat(1, 2), {"biomes": ["#mountain", "#cold", "base:tundra"], "group": [1, 1], "weight": 0.6}, "badger"),
        mob("lynx", lynx(), 18, (0.7, 1.0), 1.8, 5.4, hunter(18, 5, 1.4, 1.3, 14, ("player", "base:sheep", "base:chicken", "nordic_animals:hare", "nordic_animals:red_deer")) + wander([4, 10], 14),
            meat(1, 2), {"biomes": ["#forest"], "group": [1, 1], "weight": 0.6, "time": "night"}),
        mob("muskox", muskox(), 40, (1.2, 1.6), 1.2, 4.8, hunter(40, 7, 1.8, 2.0, 6) + [{"do": "herd", "radius": 14, "spread": 4}] + wander([5, 14], 6),
            [drop("raw_meat", 4, 6), drop("leather", 2, 3), drop("wool", 2, 4)],
            {"biomes": ["base:tundra", "base:peaks", "#snowy"], "group": [2, 4], "weight": 0.5}, "moose"),
        mob("viper", viper(), 4, (0.4, 0.25), 0.8, 2.2, hunter(4, 1, 0.9, 2.5, 3) + wander([6, 16], 4), [],
            {"biomes": ["#swamp", "#grassland", "#wet"], "group": [1, 1], "weight": 0.4, "time": "day"}),
        mob("forest_troll", troll(1.15, "#7d8660", "#5c6446", "#4f7a2a", "#3f3020", "#8a8a62"), 80, (1.3, 2.7), 1.3, 3.6,
            hunter(80, 8, 2.0, 2.2, 14) + wander([3, 9], 10), [ours("troll_hide", 2, 4), drop("gold_ingot", 1, 3), drop("diamond", 1, 1, 0.15)], sound="bear"),
        mob("mountain_troll", troll(1.6, "#8a8d8a", "#62666a", "#7e8a5a", "#c8c4b8", "#9a9490"), 160, (1.8, 3.8), 1.2, 3.4,
            [{"do": P + "shoot", "kind": "boulder"}] + hunter(160, 12, 2.6, 2.6, 16) + wander([4, 12], 8),
            [ours("troll_hide", 4, 7), drop("gold_ingot", 3, 6), drop("diamond", 1, 3, 0.7), drop("iron_ingot", 2, 5)], sound="bear"),
        mob("draug", draug(), 34, (0.7, 1.9), 1.4, 3.8, hunter(34, 5, 1.6, 1.6, 16) + wander([2, 6], 10),
            [drop("gold_ingot", 1, 2, 0.6), ours("draug_iron", 1, 3)], color_variation={"value": 0.08}),
    ]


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
    print(", ".join("%s %d" % (m["id"].split(":")[1], len(m["parts"])) for m in out))
