#!/usr/bin/env python3
"""Draws the abandoned buildings and writes src/ruins.lua. Run after editing: python3 tools/build.py
The drawing kit (House: walls, roofs, stairs, chests, the Lua writer) is the one of Nordic Villages, tools only.
x across the front, y up (0 = the floor, in place of the top block of the land), z forward: the front is the last row."""
import random
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "nordic_villages" / "tools"))
import houses as hk  # noqa: E402
from houses import AIR, BB, ND, House, stair  # noqa: E402

# Short names of blocks from other addons and what stands there without them (none of them may be a block of Nordic Villages).
hk.FANCY.update({
    "cobble": (BB + "cobblestone", "base:stone"), "mossy": (BB + "mossy_cobblestone", "base:moss"),
    "mbrick": (BB + "mossy_stone_bricks", "base:moss"), "cbrick": (BB + "cracked_stone_bricks", "base:stone"),
    "web": (ND + "cobweb", AIR), "rubble": (ND + "rubble", "base:pebbles"), "bones": (ND + "bones", "base:pebbles"),
})
AGED = {"stone_bricks": ("mbrick", "cbrick"), "cobble": ("mossy",)}
PLANTS = ("fern", "tall_grass", "short_grass", "twig")


def decay(h, seed, holes, age=0.25, keep=()):
    """Time: holes are knocked into what stands (the higher, the more), stones turn mossy and cracked, what hangs free falls,
    rubble lies where it fell, plants grow in and cobwebs hang in the corners. Chests and the cells in `keep` stay."""
    r = random.Random(seed)
    safe = set(keep) | set(h.contents) | {(x, y - 1, z) for x, y, z in h.contents}
    solid = lambda p: h.c.get(p, AIR) != AIR
    top = max(y for _, y, _ in h.c)
    fallen = []
    high = sorted(p for p in h.c if p[1] >= 2 and solid(p))
    for _ in range(holes):
        if not high:
            break
        cx, cy, cz = max(r.sample(high, min(3, len(high))), key=lambda p: p[1])
        rad = r.uniform(1.2, 2.8)
        for p in high:
            if (p[0] - cx) ** 2 + (p[1] - cy) ** 2 + (p[2] - cz) ** 2 <= rad * rad and p not in safe and solid(p) and r.random() < .85:
                h.c[p] = AIR
                fallen.append(p)
    for p in high:  # loose blocks near the top
        if p not in safe and solid(p) and r.random() < .12 * p[1] / top:
            h.c[p] = AIR
    # what no longer hangs on to the ground falls too
    seen = {p for p in h.c if p[1] == 0 and solid(p)}
    todo = list(seen)
    while todo:
        x, y, z = todo.pop()
        for q in ((x + 1, y, z), (x - 1, y, z), (x, y + 1, z), (x, y - 1, z), (x, y, z + 1), (x, y, z - 1)):
            if q not in seen and solid(q):
                seen.add(q)
                todo.append(q)
    for p in [p for p in h.c if solid(p) and p not in seen]:
        h.c[p] = AIR
    for p, b in list(h.c.items()):
        if b in AGED and r.random() < age:
            h.c[p] = r.choice(AGED[b])
        elif p[1] == 0 and b.endswith("_planks") and p not in safe and r.random() < age:
            h.c[p] = r.choice(("dirt", "moss", "dirt"))
    free = lambda p: h.c.get(p) == AIR and p not in safe
    floor = sorted((x, 1, z) for x, y, z in h.c if y == 0 and free((x, 1, z)) and solid((x, 0, z)))
    under = sorted({(x, z) for x, _, z in fallen})
    for p in floor:
        k = r.random()
        if k < (.22 if (p[0], p[2]) in under else .02):
            h.c[p] = "rubble"
        elif k < .14 and h.c[(p[0], 0, p[2])] in ("dirt", "moss", "grass"):
            h.c[p] = r.choice(PLANTS)
    for x, y, z in sorted(h.c):
        if y >= 2 and free((x, y, z)) and solid((x, y + 1, z)) and (solid((x - 1, y, z)) or solid((x + 1, y, z))) \
                and (solid((x, y, z - 1)) or solid((x, y, z + 1))) and r.random() < .3:
            h.c[(x, y, z)] = "web"
    return h


def lair(h, x, y, z):
    """The place a later enemy addon may use: a free cell with a floor."""
    h.put(x, y, z, AIR)
    if h.c.get((x, y - 1, z), AIR) == AIR:
        h.put(x, y - 1, z, "dirt")
    h.put(x, y + 1, z, AIR)
    h.markers.append(("lair", "lair", (x, y, z)))
    return {(x, y, z), (x, y + 1, z), (x, y - 1, z)}


def door(h, x, z):
    h.put(x, 1, z, AIR), h.put(x, 2, z, AIR)


def holes_in(h, cells):
    for x, y, z in cells:
        h.put(x, y, z, AIR)


def cabin(i):  # a hunter's cabin
    w, d = (3, 3, 4, 2, 4)[i], (6, 5, 6, 5, 8)[i]
    wall = ("spruce_log", "spruce_log", "pine_log", "oak_log", "spruce_planks")[i]
    h = House("cabin_%d" % i)
    h.room(-w, w, 0, d, 1, 3, wall, wall, floor="spruce_planks", base="cobble")
    h.gable(-w, w, 0, d, 4, "z", "spruce_planks", "spruce_planks", wall)
    door(h, 0, d)
    holes_in(h, [(-w, 2, 3), (w, 2, 2)])
    h.chest(-w + 1, 1, 1, "home"), h.put(w - 1, 1, 1, "furnace"), h.put(w - 1, 1, 2, "crafting_table"), h.put(-w + 1, 1, d - 1, "oak_planks_slab")
    for y in range(1, 7):
        h.put(w - 1, y, 0, "cobble")
    keep = lair(h, 0, 1, 2)
    return decay(h, 100 + i, (2, 3, 4, 2, 5)[i], keep=keep)


def camp(i):  # a camp somebody left: lean-tos round a cold fire
    h = House("camp_%d" % i)
    r = random.Random(40 + i)
    for x in range(-6, 7):
        for z in range(-6, 7):
            if x * x + z * z <= 30:
                h.soft(x, 0, z, r.choice(("dirt", "dirt", "gravel", "grass")))
                for y in (1, 2, 3):
                    h.soft(x, y, z, AIR)
    for x, z in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        h.put(x, 1, z, "pebbles")
    h.put(0, 0, 0, "deepstone")
    for side, along in (((-4, "e"), (4, "w"), (-4, "s")), ((-4, "s"), (4, "w")), ((-4, "e"), (-4, "s")))[(i + 2) % 3 if i > 2 else 0][:2 + (i > 0)]:
        for k in (-1, 0, 1):
            if along == "s":
                h.box(k, k, 1, 1, side - 1, side - 1, "spruce_planks"), h.put(k, 2, side, stair("spruce_planks", "s"))
                h.put(k, 2, side - 1, "spruce_planks")
            else:
                back = side - (1 if side < 0 else -1)
                h.box(back, back, 1, 2, k, k, "spruce_planks"), h.put(side, 2, k, stair("spruce_planks", along))
    h.put(2, 1, 3, "spruce_log"), h.put(3, 1, 3, "spruce_log"), h.put(-2, 1, 3, "oak_log")
    h.chest(-3, 1, 1, "camp")
    if i == 2:
        h.chest(2, 1, -3, "camp"), h.put(3, 1, -3, "bones")
    keep = lair(h, 2, 1, 0)
    return decay(h, 200 + i, 1, age=0, keep=keep)


def tower(i):  # a stone watchtower with floors and a ladder
    height = (11, 15, 13, 7, 19)[i]
    h = House("tower_%d" % i)
    for y in range(0, height + 2):
        for x in range(-3, 4):
            for z in range(-3, 4):
                if abs(x) == 3 and abs(z) == 3:
                    continue
                shell = max(abs(x), abs(z)) == 3 or (abs(x) == 2 and abs(z) == 2)
                if y == 0:
                    h.put(x, y, z, "cobble")
                elif y <= height:
                    h.put(x, y, z, "stone_bricks" if shell else "oak_planks" if y % 4 == 0 else AIR)
                elif shell and (x + z) % 2 == 0:
                    h.put(x, y, z, "stone_bricks")
                else:
                    h.put(x, y, z, AIR)
    door(h, 0, 3)
    for y in range(6, height, 4):
        holes_in(h, [(-3, y, 0), (3, y, 0), (0, y, -3)])
    for y in range(1, height + 1):
        h.put(0, y, -2, "ladder")
    last = height - height % 4
    h.chest(1, last + 1, 1, "tower"), h.chest(-1, 1, -1, "home"), h.put(1, last + 1, -1, "crafting_table")
    keep = lair(h, -1, 1, 1) | {(0, y, -2) for y in range(1, height + 1)} | {(0, y, -3) for y in range(1, last + 1)}
    return decay(h, 300 + i, (3, 4, 5, 3, 6)[i], age=0.35, keep=keep)


def burned(i):  # burned down: the chimney and black stubs stand
    w, d = (4, 5, 4, 3, 6)[i], (7, 7, 9, 6, 10)[i]
    r = random.Random(50 + i)
    h = House("burned_%d" % i)
    for x in range(-w, w + 1):
        for z in range(0, d + 1):
            edge = x in (-w, w) or z in (0, d)
            h.put(x, 0, z, "cobble" if edge else r.choice(("gravel", "dirt", "deepstone", "gravel")))
            tall = r.choice((0, 1, 1, 2, 2, 3)) if edge else 0
            if x in (-w, w) and z in (0, d):
                tall = r.choice((2, 3, 4))
            for y in range(1, 5):
                h.put(x, y, z, "spruce_log" if y <= tall else AIR)
    door(h, 0, d)
    for y in range(1, 8):
        for x, z in ((w - 1, 1), (w - 2, 1)):
            if y < 6 or x == w - 1:
                h.put(x, y, z, "cobble")
    h.put(w - 2, 1, 2, "furnace")
    for _ in range(9):
        h.put(r.randint(1 - w, w - 1), 1, r.randint(3, d - 1), r.choice(("rubble", "rubble", "spruce_log", "bones")))
    h.put(1, 0, 3, "chest"), h.contents.update({(1, 0, 3): "hidden"})  # under the floor
    h.put(1, 1, 3, "spruce_planks_slab")
    h.chest(1 - w, 1, 1, "home")
    keep = lair(h, -1, 1, 2) | {(1, 1, 3)}
    return decay(h, 500 + i, 0, age=0.3, keep=keep)


def farm(i):  # the farmhouse; barn, storehouse and well stand around it
    w = (5, 6, 4, 7)[i]
    wall = ("oak_planks", "spruce_planks", "spruce_log", "pine_planks")[i]
    h = House("farm_%d" % i)
    h.room(-w, w, 0, 7, 1, 4, wall, "oak_log")
    h.gable(-w, w, 0, 7, 5, "x", "spruce_planks", "oak_planks", wall)
    door(h, 0, 7)
    holes_in(h, [(x, 2, z) for x in (-3, 3) for z in (0, 7)] + [(-w, 2, 3), (w, 2, 4)])
    h.chest(-w + 1, 1, 1, "home"), h.chest(w - 1, 1, 1, "farm")
    h.put(w - 1, 1, 4, "furnace"), h.put(w - 1, 1, 5, "crafting_table"), h.put(2, 1, 3, "oak_planks_slab"), h.put(2, 1, 4, "oak_planks_slab")
    for y in range(1, 9):
        h.put(w - 1, y, 3, "cobble")
    keep = lair(h, 0, 1, 3)
    return decay(h, 600 + i, 3 + i, keep=keep)


def barn():
    h = House("barn")
    h.room(-4, 4, 0, 10, 1, 4, "spruce_planks", "spruce_log", floor="gravel")
    h.gable(-4, 4, 0, 10, 5, "z", "oak_planks", "spruce_planks", "spruce_planks")
    holes_in(h, [(x, y, 10) for x in (-1, 0, 1) for y in (1, 2, 3)])
    for z in (3, 6):
        for x in (-2, 2):
            h.box(x, x, 1, 1, z, z, "oak_log")
    h.chest(-3, 1, 1, "farm"), h.put(3, 1, 1, "crafting_table"), h.put(3, 1, 3, "bones")
    return decay(h, 700, 4)


def storehouse():  # stabbur on stone feet
    h = House("storehouse")
    for x in (-2, 2):
        for z in (0, 4):
            h.put(x, 0, z, "cobble"), h.put(x, 1, z, "stone_brick_wall")
    h.put(0, 0, 2, "cobble"), h.put(0, 1, 2, "stone_brick_wall")
    h.room(-2, 2, 0, 4, 3, 3, "oak_log", "oak_log", floor="oak_planks", base="oak_planks")
    h.gable(-2, 2, 0, 4, 6, "z", "spruce_planks", "oak_planks", "oak_log")
    door(h, 0, 4)
    h.put(0, 3, 4, AIR), h.put(0, 4, 4, AIR)
    h.put(0, 1, 5, stair("oak_planks", "n")), h.put(0, 0, 5, "cobble"), h.put(0, 0, 6, "cobble"), h.put(0, 1, 6, AIR)
    h.chest(-1, 3, 1, "farm")
    return decay(h, 710, 2)


def well():
    h = House("well")
    for x in range(-1, 2):
        for z in range(-1, 2):
            h.put(x, 0, z, "cobble"), h.put(x, 1, z, AIR if x == z == 0 else "cobble")
    h.put(0, 0, 0, "water")
    for x in (-1, 1):
        h.box(x, x, 2, 3, 0, 0, "oak_log")
    h.box(-1, 1, 4, 4, 0, 0, "oak_planks_slab")
    return decay(h, 720, 0, age=0.5)


def longhouse(i):
    w = (8, 10, 7)[i]
    h = House("longhouse_%d" % i)
    h.room(-w, w, 0, 7, 1, 3, "spruce_log", "oak_log", base="cobble")
    h.gable(-w, w, 0, 7, 4, "x", "oak_planks", "spruce_planks", "spruce_log", end=1)
    door(h, 0, 7), door(h, 3 - w, 0)
    for x in range(-w + 2, w - 1, 4):
        holes_in(h, [(x, 2, 0), (x, 2, 7)])
        for z in (2, 5):
            h.box(x, x, 1, 3, z, z, "oak_log")
    for x in range(-2, 3):
        h.put(x, 0, 3, "deepstone"), h.put(x, 0, 4, "deepstone")
    for x in (-2, 2):
        h.put(x, 1, 3, "cobble"), h.put(x, 1, 4, "cobble")
    for x in range(-w + 1, w):
        if abs(x) > 2:
            h.put(x, 1, 1, "spruce_planks_slab")
    h.chest(-w + 1, 1, 6, "home"), h.chest(w - 1, 1, 2, "tower" if i else "home"), h.put(w - 1, 1, 5, "crafting_table")
    keep = lair(h, 0, 1, 2)
    return decay(h, 800 + i, 5 + i, keep=keep)


def mill(i):  # an old windmill with broken sails
    height = (8, 10, 7)[i]
    h = House("mill_%d" % i)
    for y in range(0, height + 3):
        r = 3 if y <= height else 3 - (y - height)
        for x in range(-r, r + 1):
            for z in range(-r, r + 1):
                if abs(x) + abs(z) > r + (r + 1) // 2:
                    continue
                shell = max(abs(x), abs(z)) == r or abs(x) + abs(z) == r + (r + 1) // 2
                if y == 0:
                    h.put(x, y, z, "cobble")
                elif y > height:
                    h.put(x, y, z, "spruce_planks")
                else:
                    h.put(x, y, z, ("cobble" if y <= 3 else "oak_planks") if shell else "oak_planks" if y == 4 else AIR)
    door(h, 0, 3)
    holes_in(h, [(-3, 2, 0), (3, 6, 0)])
    hub = height
    h.put(0, hub, 3, "oak_log"), h.put(0, hub, 4, "oak_log")
    for dx, dy, long in ((1, 1, 4), (-1, 1, 2 + i), (-1, -1, 4), (1, -1, 1)):
        for k in range(1, long + 1):
            h.put(dx * k, hub + dy * k, 4, "oak_planks"), h.put(dx * k, hub + dy * (k - 1), 4, "oak_planks")
    for y in range(1, 5):
        h.put(0, y, -2, "ladder")
    h.chest(2, 1, 0, "farm"), h.chest(-1, 5, 0, "home"), h.put(-2, 1, -1, "cobble")
    keep = lair(h, 0, 1, 0) | {(0, y, -2) for y in range(1, 5)} | {(0, y, -3) for y in range(1, 5)} | {(0, hub, 3), (0, hub, 4)}
    return decay(h, 900 + i, 2, keep=keep)


def church(i):  # a stave church that fell into ruin, with its graves
    wall, roof = ("spruce_planks", "pine_planks", "oak_planks")[i], ("spruce_planks", "spruce_planks", "pine_planks")[i]
    h = House("church_%d" % i)
    h.room(-4, 4, 0, 12, 1, 6, wall, "pine_log", floor="pine_planks", base="stone_bricks")
    top = h.gable(-4, 4, 0, 12, 7, "z", roof, "pine_planks", wall, heads=True)
    door(h, 0, 12)
    for z in (3, 6, 9):
        holes_in(h, [(x, y, z) for x in (-4, 4) for y in (3, 4)])
        for x in (-2, 2):
            h.box(x, x, 1, 6, z, z, "pine_log")
    h.box(-1, 1, 1, 1, 1, 1, "stone_bricks"), h.put(0, 2, 1, "stone_brick_wall")
    for z in (5, 7, 8, 10):
        for x in (-3, -1, 1, 3):
            h.put(x, 1, z, stair(roof, "s"))
    h.put(0, 0, 2, "chest"), h.contents.update({(0, 0, 2): "hidden"})  # under the altar floor
    h.put(0, 1, 2, "stone_slab")
    h.chest(3, 1, 1, "church")
    if i == 1:  # a tower over the door
        h.box(-1, 1, top - 2, top + 3, 10, 12, wall)
        h.box(0, 0, top, top + 5, 11, 11, "pine_log")
    for x in (-9, -7, 7, 9):  # the graves
        for z in (1, 4, 7, 10):
            h.put(x, 0, z, "moss"), h.put(x, 0, z + 1, "dirt"), h.put(x, 1, z, "stone_brick_wall" if (x + z) % 3 else "cobble"), h.put(x, 1, z + 1, AIR)
    keep = lair(h, 0, 1, 4) | {(0, 1, 2)}
    return decay(h, 1000 + i, 6 + i, age=0.3, keep=keep)


FOOT = 3  # layers under the floor, so a building on a slope stands on something
EARTH = ("dirt", "grass", "moss", "gravel", "deepstone", "farmland", "water")


def lua(h):
    """The House as Lua, with its own footing. (The core's `foundation` also fills under the eaves: stone pillars.)"""
    for (x, y, z), b in [(p, b) for p, b in h.c.items() if p[1] == 0 and b != AIR]:
        for k in range(1, FOOT + 1):
            h.c[(x, -k, z)] = "dirt" if b in EARTH else "cobble"
    h.c = {(x, y + FOOT, z): b for (x, y, z), b in h.c.items()}
    h.contents = {(x, y + FOOT, z): t for (x, y, z), t in h.contents.items()}
    h.markers = [(k, n, (x, y + FOOT, z)) for k, n, (x, y, z) in h.markers]
    return re.sub(r"(anchor = \{\d+,)1,", lambda m: m.group(1) + "%d," % (FOOT + 1), h.lua(), count=1)


# --- more kinds --------------------------------------------------------------------------------------------------------------------

def disc(h, radius, y, block, r=None, chance=1.0):
    for x in range(-radius, radius + 1):
        for z in range(-radius, radius + 1):
            if x * x + z * z <= radius * radius + 1 and (r is None or r.random() < chance):
                h.put(x, y, z, block)


def stones(i):  # a ring of standing stones
    r = random.Random(60 + i)
    rad = (5, 7, 4)[i]
    h = House("stones_%d" % i)
    ring = [(rad, 0), (-rad, 0), (0, rad), (0, -rad)]
    k = round(rad * .7)
    ring += [(k, k), (-k, k), (k, -k), (-k, -k)]
    for x, z in ring:
        h.put(x, 0, z, "cobble")
        for y in range(1, 1 + r.randint(1, 3 + (i == 1))):
            h.put(x, y, z, r.choice(("stone", "stone", "mossy", "granite")))
    h.put(0, 0, 0, "chest"), h.contents.update({(0, 0, 0): "hidden"})  # under the flat stone
    h.put(0, 1, 0, "stone_slab")
    keep = lair(h, 2, 1, 1) | {(0, 1, 0)}
    return decay(h, 1100 + i, 0, age=0, keep=keep)


def mound(i):  # a burial mound with a chamber
    rad = (5, 6, 7)[i]
    h = House("mound_%d" % i)
    for y in range(0, 5):
        disc(h, rad - y - (y > 0), y, "dirt" if y < 2 else "moss")
    for x in range(-2, 3):
        for z in range(-2, 2):
            edge = abs(x) == 2 or z == -2
            for y in (1, 2):
                h.put(x, y, z, "cobble" if edge else AIR)
            h.put(x, 0, z, "cobble"), h.put(x, 3, z, "stone_bricks")
    for z in range(1, rad + 1):  # the way in, half fallen
        h.put(0, 1, z, AIR), h.put(0, 2, z, AIR)
        for x in (-1, 1):
            h.put(x, 1, z, "cobble")
    h.put(0, 2, rad - 1, "cobble")
    h.chest(0, 1, -1, "hidden"), h.put(-1, 1, -1, "bones"), h.put(1, 1, 0, "bones")
    if i == 2:
        h.chest(1, 1, -1, "church")
    lair(h, -1, 1, 0)
    for x in (-2, 2):
        h.put(x, 1, rad, "stone_brick_wall"), h.put(x, 2, rad, "stone_brick_wall")
    return h


def boathouse(i):  # a boat shed by the shore, with what is left of a boat
    w, d = (3, 4)[i], (9, 12)[i]
    h = House("boathouse_%d" % i)
    h.room(-w, w, 0, d, 1, 3, "spruce_planks", "spruce_log", floor="gravel")
    h.gable(-w, w, 0, d, 4, "z", "oak_planks", "spruce_planks", "spruce_planks")
    holes_in(h, [(x, y, d) for x in range(1 - w, w) for y in (1, 2, 3)])
    for z in range(3, d - 2):
        h.put(0, 0, z, "oak_planks")
        h.put(-1, 1, z, stair("pine_planks", "e")), h.put(1, 1, z, stair("pine_planks", "w"))
    h.put(0, 1, 2, "pine_log"), h.put(0, 1, d - 2, "pine_log"), h.put(0, 2, d - 2, "pine_log")
    h.chest(1 - w, 1, 1, "camp")
    keep = lair(h, w - 1, 1, 1)
    return decay(h, 1200 + i, 3, keep=keep)


def smithy(i):  # an open smithy: the forge and anvil under half a roof
    w = (3, 4)[i]
    h = House("smithy_%d" % i)
    h.room(-w, w, 0, 6, 1, 3, "cobble", "oak_log", floor="deepstone")
    h.gable(-w, w, 0, 6, 4, "x", "oak_planks", "spruce_planks", "cobble")
    holes_in(h, [(x, y, 6) for x in range(1 - w, w) for y in (1, 2, 3)])
    for y in range(1, 9):
        h.put(1 - w, y, 1, "cobble")
    h.put(2 - w, 1, 1, "furnace"), h.put(2 - w, 1, 2, "furnace"), h.put(0, 1, 3, "stone_slab"), h.put(w - 1, 1, 4, "crafting_table")
    h.chest(w - 1, 1, 1, "tower")
    keep = lair(h, 0, 1, 1)
    return decay(h, 1300 + i, 3, keep=keep)


def inn(i):  # a two floor roadside inn
    w = (5, 6)[i]
    wall = ("oak_planks", "spruce_planks")[i]
    h = House("inn_%d" % i)
    h.room(-w, w, 0, 8, 1, 3, "cobble", "oak_log")
    h.box(-w, w, 4, 4, 0, 8, "spruce_planks")
    h.room(-w, w, 0, 8, 5, 3, wall, "oak_log", floor="spruce_planks", base="spruce_planks")
    h.gable(-w, w, 0, 8, 8, "x", "spruce_planks", "oak_planks", wall)
    door(h, 0, 8)
    holes_in(h, [(x, y, z) for x in (-3, 3) for y in (2, 6) for z in (0, 8)])
    for x in (-3, -2, 2, 3):
        h.put(x, 1, 4, "oak_planks_slab")
    for y in range(1, 6):
        h.put(w - 1, y, 1, "ladder")
    h.chest(1 - w, 1, 1, "home"), h.chest(1 - w, 5, 7, "home"), h.chest(w - 1, 5, 6, "church")
    h.put(2 - w, 1, 1, "furnace"), h.put(1 - w, 1, 2, "crafting_table")
    keep = lair(h, 0, 1, 2) | {(w - 1, y, 1) for y in range(1, 7)} | {(w - 1, y, 0) for y in range(1, 6)}
    return decay(h, 1400 + i, 5, keep=keep)


def mine_mouth(i):  # the timbered mouth of an old mine, in a heap of rock
    h = House("minemouth_%d" % i)
    depth = (6, 9)[i]
    for y in range(0, 6):
        for x in range(-4 + y // 2, 5 - y // 2):
            for z in range(0, depth - y):
                h.put(x, y, z, "stone" if (x + y + z) % 5 else "cobble")
    for z in range(2, depth + 3):
        for y in (1, 2, 3):
            holes_in(h, [(x, y, z) for x in (-1, 0, 1)])
        h.put(0, 0, z, "gravel")
        if z % 3 == 2 and z < depth:
            for x in (-1, 1):
                h.box(x, x, 1, 2, z, z, "spruce_log")
            h.box(-1, 1, 3, 3, z, z, "spruce_planks")
    h.chest(-1, 1, 3, "tower"), h.put(1, 1, 3, "rubble"), h.put(1, 1, 6, "oak_planks_slab"), h.put(2, 1, depth + 1, "spruce_log")
    if i:
        h.chest(1, 1, 4, "hidden")
    lair(h, 0, 1, 2)
    return h


def kiln(i):  # a charcoal burner's place: the pit, the hut, the wood pile
    h = House("kiln_%d" % i)
    r = random.Random(70 + i)
    disc(h, 3, 0, "deepstone", r, .8)
    disc(h, 3, 0, "dirt", r, .3)
    for x in range(-2, 3):
        for z in range(-2, 3):
            h.soft(x, 0, z, "dirt")
    for x, z in ((-1, 0), (1, 0), (0, -1), (0, 1), (1, 1)):
        h.put(x, 1, z, "spruce_log")
    h.put(0, 1, 0, "spruce_log"), h.put(0, 2, 0, "spruce_log")
    for k in range(3 + i):  # the wood pile
        for y in range(1, 3 - (k == 0)):
            h.put(-5, y, k - 2, "pine_log"), h.put(-5, 0, k - 2, "dirt")
    for x in range(4, 8):  # the hut
        for z in range(-2, 2):
            h.put(x, 0, z, "dirt")
            h.put(x, 1, z, "oak_log" if x == 7 or z == -2 else AIR)
            h.put(x, 2, z, "oak_log" if x == 7 or z == -2 else AIR)
            h.put(x, 3, z, "spruce_planks_slab")
    h.box(4, 4, 1, 2, -2, -2, "oak_log"), h.box(4, 4, 1, 2, 1, 1, "oak_log")
    h.chest(6, 1, -1, "camp")
    keep = lair(h, 0, 1, 3)
    return decay(h, 1500 + i, 1, age=0, keep=keep)


def stand(i):  # a hunter's stand on poles
    top = (5, 8, 6)[i]
    h = House("stand_%d" % i)
    for x in (-2, 2):
        for z in (-2, 2):
            h.put(x, 0, z, "cobble"), h.box(x, x, 1, top, z, z, "spruce_log")
    h.box(-2, 2, top, top, -2, 2, "oak_planks")
    for x in range(-2, 3):
        for z in range(-2, 3):
            if max(abs(x), abs(z)) == 2:
                h.soft(x, top + 1, z, "spruce_planks_slab")
    for x in (-2, 2):
        for z in (-2, 2):
            h.box(x, x, top + 1, top + 2, z, z, "spruce_log")
    h.box(-2, 2, top + 3, top + 3, -2, 2, "spruce_planks_slab")
    h.put(0, 0, -2, "cobble"), h.box(0, 0, 1, top, -2, -2, "spruce_log")
    h.put(0, 0, -1, "dirt")
    for y in range(1, top + 1):
        h.put(0, y, -1, "ladder")
    h.chest(1, top + 1, 1, "camp")
    keep = lair(h, 1, 1, 0) | {(0, y, z) for y in range(1, top + 2) for z in (-1, -2)} | {(1, top, 1)}
    return decay(h, 1600 + i, 1, age=0, keep=keep)


def fort(i):  # a ruined fort: a ring wall with corner towers and a keep
    w = (7, 9)[i]
    h = House("fort_%d" % i)
    for x in range(-w, w + 1):
        for z in range(-w, w + 1):
            if max(abs(x), abs(z)) == w:
                h.put(x, 0, z, "cobble")
                h.box(x, x, 1, 4, z, z, "stone_bricks")
                if (x + z) % 2 == 0:
                    h.put(x, 5, z, "stone_bricks")
    for cx in (-w, w):
        for cz in (-w, w):
            for x in (-1, 0, 1):
                for z in (-1, 0, 1):
                    h.put(cx + x, 0, cz + z, "cobble"), h.box(cx + x, cx + x, 1, 7, cz + z, cz + z, "stone_bricks")
    holes_in(h, [(x, y, w) for x in (-1, 0, 1) for y in (1, 2, 3)])
    h.room(-3, 3, -w + 2, -w + 8, 1, 6, "stone_bricks", "stone_bricks", floor="cobble")
    door(h, 0, -w + 8)
    h.box(-3, 3, 7, 7, -w + 2, -w + 8, "oak_planks")
    h.chest(-2, 1, -w + 3, "tower"), h.chest(2, 1, -w + 3, "hidden"), h.chest(0, 1, -w + 3, "home")
    h.put(3 - w, 0, 3, "water")
    keep = lair(h, 0, 1, 0) | lair(h, 0, 1, -w + 5)
    return decay(h, 1700 + i, 9 + 3 * i, age=0.4, keep=keep)


def gamme(i):  # a turf hut dug low
    w = (2, 3, 3)[i]
    d = (4, 5, 7)[i]
    h = House("gamme_%d" % i)
    h.room(-w, w, 0, d, 1, 2, "spruce_log", "oak_log", floor="dirt")
    for y in range(3, 3 + w + 1):
        r = w + 1 - (y - 3)
        h.box(-r, r, y, y, 0, d, "moss")
        if r > 1 and y < 2 + w:
            h.box(-r + 2, r - 2, y, y, 1, d - 1, AIR)
    for x in (-w - 1, w + 1):
        h.box(x, x, 0, 1, 0, d, "dirt")
    door(h, 0, d)
    h.put(0, 0, 2, "deepstone"), h.put(1 - w, 1, 1, "spruce_planks_slab")
    h.chest(w - 1, 1, 1, "home")
    lair(h, 0, 1, 1)
    return h


def chapel(i):  # a small stone chapel
    h = House("chapel_%d" % i)
    d = (7, 9)[i]
    h.room(-3, 3, 0, d, 1, 4, "stone_bricks", "cobble", floor="cobble")
    h.gable(-3, 3, 0, d, 5, "z", "spruce_planks", "oak_planks", "stone_bricks")
    door(h, 0, d)
    holes_in(h, [(x, y, z) for x in (-3, 3) for y in (2, 3) for z in (2, d - 2)] + [(0, 3, 0), (0, 4, 0)])
    h.put(0, 1, 1, "stone_bricks"), h.put(0, 2, 1, "stone_brick_wall")
    for z in range(4, d - 1, 2):
        for x in (-2, -1, 1, 2):
            h.put(x, 1, z, stair("oak_planks", "s"))
    h.chest(2, 1, 1, "church")
    keep = lair(h, 0, 1, 3)
    return decay(h, 1800 + i, 4, age=0.45, keep=keep)


def hayloft(i):  # an open hay barn
    w = (3, 4)[i]
    h = House("hayloft_%d" % i)
    h.room(-w, w, 0, 5, 1, 4, "pine_planks", "pine_log", floor="oak_planks")
    h.gable(-w, w, 0, 5, 5, "x", "spruce_planks", "oak_planks", "pine_planks")
    for x in range(1 - w, w):  # gaps between the boards, and the wide door
        holes_in(h, [(x, y, 5) for y in (1, 2, 3)])
        if x % 2:
            holes_in(h, [(x, 2, 0)])
    for x in range(1 - w, 0):
        h.put(x, 1, 1, "farmland"), h.put(x, 1, 2, "farmland" if x % 2 else AIR)
    h.chest(w - 1, 1, 1, "farm")
    keep = lair(h, 0, 1, 3)
    return decay(h, 1900 + i, 3, age=0.15, keep=keep)


def manor(i):  # the shell of a big house with several rooms
    w, d = (8, 10)[i], (10, 12)[i]
    wall = ("stone_bricks", "cobble")[i]
    h = House("manor_%d" % i)
    h.room(-w, w, 0, d, 1, 5, wall, "stone_bricks", floor="oak_planks")
    h.gable(-w, w, 0, d, 6, "x", "spruce_planks", "oak_planks", wall)
    for x in (-3, 3):
        h.box(x, x, 1, 5, 1, d - 1, wall)
        holes_in(h, [(x, y, d // 2) for y in (1, 2, 3)])
    door(h, 0, d)
    holes_in(h, [(x, y, z) for x in (-w + 2, -5, 5, w - 2) for y in (2, 3) for z in (0, d)])
    for y in range(1, 9):
        h.put(-w + 1, y, d // 2, "cobble")
    h.chest(-w + 2, 1, 1, "home"), h.chest(w - 1, 1, 1, "church"), h.chest(w - 1, 1, d - 1, "tower")
    h.put(2, 0, 2, "chest"), h.contents.update({(2, 0, 2): "hidden"}), h.put(2, 1, 2, "oak_planks_slab")
    h.put(-w + 2, 1, d // 2, "furnace")
    keep = lair(h, 0, 1, 4) | lair(h, -5, 1, 4) | {(2, 1, 2)}
    return decay(h, 2000 + i, 10 + 2 * i, age=0.35, keep=keep)


def runestone(i):  # a rune stone with an offering buried by it
    h = House("runestone_%d" % i)
    r = random.Random(80 + i)
    for x in range(-2, 3):
        for z in range(-1, 3):
            h.put(x, 0, z, r.choice(("gravel", "dirt", "moss")))
    height = (3, 4, 2)[i]
    for y in range(1, height + 1):
        h.box(-1 if y < height else 0, 0, y, y, 0, 0, "granite" if i else "slate")
    h.put(1, 0, 1, "chest"), h.contents.update({(1, 0, 1): "hidden"}), h.put(1, 1, 1, "pebbles")
    lair(h, -1, 1, 2)
    return h


def all_ruins():
    many = ((cabin, 5), (camp, 5), (tower, 5), (burned, 5), (farm, 4), (longhouse, 3), (mill, 3), (church, 3), (stones, 3), (mound, 3), (boathouse, 2),
            (smithy, 2), (inn, 2), (mine_mouth, 2), (kiln, 2), (stand, 3), (fort, 2), (gamme, 3), (chapel, 2), (hayloft, 2), (manor, 2), (runestone, 3))
    return [f(i) for f, n in many for i in range(n)] + [barn(), storehouse(), well()]


def main():
    hs = all_ruins()
    text = ("-- Written by tools/build.py: change a building there. A palette entry is `block|block|...`: the first one whose addon is loaded.\n"
            "return {\n" + "\n".join(lua(h) for h in hs) + "\n}\n").replace('table = "nordic_villages:', 'table = "nordic_ruins:')
    assert "nordic_villages" not in text
    (HERE.parent / "src" / "ruins.lua").write_text(text, encoding="utf-8", newline="\n")
    for h in hs:
        xs, ys, zs = zip(*h.c)
        print("%-12s %2d x %2d x %2d  %4d blocks, %d chests" % (h.id, max(xs) - min(xs) + 1, max(ys) - min(ys) + 1, max(zs) - min(zs) + 1,
              sum(b != AIR for b in h.c.values()), len(h.contents)))


if __name__ == "__main__":
    main()
