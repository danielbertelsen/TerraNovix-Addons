"""The square in the middle of a village: the well, two market stalls, a tree with benches and the runestone by the fire.
17 x 17 around the well. The street and the paths to the houses across come in at the middle of each side: three blocks stay free there."""
import math
import random

from kit import AIR, House, stair


def stall(h, x0, z0, s, cloth, goods):
    """Five wide and three deep from x0, the counter on the side s of z (1 south, -1 north). The cloth falls towards the buyers."""
    row = lambda i: z0 + s * i                       # 0: the back, 2: the counter
    for x in range(x0, x0 + 5):
        m = cloth if (x - x0) % 2 == 0 else "v:cream_awning_cloth"
        h.put(x, 4, row(0), m + "_slab_top"), h.put(x, 4, row(1), m + "_slab"), h.put(x, 3, row(2), m + "_slab_top"), h.put(x, 3, row(3), m + "_slab")
        h.put(x, 1, row(2), "spruce_planks"), h.put(x, 1, row(0), goods[x - x0])
    for x in (x0, x0 + 4):
        h.box(x, x, 1, 3, row(0), row(0), "v:post"), h.box(x, x, 1, 2, row(2), row(2), "v:post")
    h.put(x0 + 2, 3, row(1), "v:hanging_lantern")
    for x, b in zip(range(x0 + 1, x0 + 4), goods[5:]):
        h.put(x, 2, row(2), b)


def lamp(h, x, z):
    h.put(x, 1, z, "cobble"), h.box(x, x, 2, 3, z, z, "v:post"), h.put(x, 4, z, "v:lantern")


def well_square():
    h = House("well_square", turn=False)
    r = random.Random(784)
    for x in range(-8, 9):
        for z in range(-8, 9):
            d = math.hypot(x, z)
            lane = min(abs(x), abs(z)) <= 1
            b = "stone_bricks" if 2.4 < d < 3.7 or 7.6 < d < 8.7 and not lane else "grass" if d >= 8.7 and not lane else r.choices(("cobble", "stone_bricks", "mossy"), (80, 12, 8))[0]
            h.put(x, 0, z, b)
            h.box(x, x, 1, 6, z, z, AIR)
    # the well: a stone ring, four posts and a small roof with the bucket under it
    h.box(-1, 1, 0, 0, -1, 1, "deepstone"), h.box(-1, 1, 1, 1, -1, 1, "stone_bricks"), h.put(0, 1, 0, "water")
    for x in (-1, 1):
        for z in (-1, 1):
            h.box(x, x, 2, 4, z, z, "v:post")
    h.roofs([(-1, 1, -1, 1, 5, "x")], "v:tarred_planks", thick=False)
    h.box(-1, 1, 4, 4, 0, 0, "oak_planks"), h.put(0, 3, 0, "chain"), h.put(0, 2, 0, "pot")
    h.dragon(-2, 6, 0, "w"), h.dragon(2, 6, 0, "e")
    # the market
    stall(h, -7, -6, 1, "v:red_awning_cloth", ("v:post", "crate", "v:barrel", "v:grain_sack", "v:post", "v:grain_sack", "v:barrel", "crate"))
    stall(h, 3, 6, -1, "v:red_awning_cloth", ("v:post", "hay", "hay", "crate", "v:post", "crate", "v:planter", "v:grain_sack"))
    h.put(-2, 1, -7, "v:barrel"), h.put(-7, 1, -2, "crate")
    # the old tree in a ring of stone with seats around it
    tx, tz = 5, -5
    for x in range(-3, 4):
        for z in range(-3, 4):
            for y in range(4, 9):
                if math.sqrt(x * x + z * z + ((y - 6) * 1.35) ** 2) < 2.9 + r.random() * .5:
                    h.put(tx + x, y, tz + z, "oak_leaves")
    h.box(tx, tx, 1, 7, tz, tz, "oak_log"), h.put(tx, 0, tz, "dirt")
    for i in (-1, 0, 1):
        for d, x, z in (("s", i, -2), ("n", i, 2), ("e", -2, i), ("w", 2, i)):
            h.put(tx + x, 1, tz + z, stair("oak_planks", d))
    for x in (-1, 0, 1):
        for z in (-1, 0, 1):
            if x or z:
                h.put(tx + x, 0, tz + z, "dirt"), h.put(tx + x, 1, tz + z, "grass"), h.put(tx + x, 2, tz + z, r.choice(("bloom", "bloom2", "fern", AIR)))
    # the runestone and the fire
    h.box(-7, -5, 1, 1, 6, 6, "cobble_slab"), h.put(-6, 1, 6, "stone_bricks"), h.box(-6, -6, 2, 3, 6, 6, "rune"), h.put(-6, 4, 6, "stone_bricks_slab")
    h.put(-4, 1, 4, "campfire")
    for x, z, d in ((-6, 3, "w"), (-6, 4, "w"), (-4, 2, "n"), (-3, 2, "n"), (-3, 6, "s"), (-4, 6, "s")):
        h.put(x, 1, z, stair("spruce_planks", d))
    # lamps where the street comes in, flowers in the corners
    lamp(h, -7, 2), lamp(h, 7, 2), lamp(h, 2, -7), lamp(h, -2, 7)
    for x in (-8, -7, 7, 8):
        for z in (-8, -7, 7, 8):
            if h.c[(x, 0, z)] == "grass" and h.c[(x, 1, z)] == AIR:
                h.put(x, 1, z, r.choice(("bloom", "bloom2", "fern", "short_grass")))
    h.ax = h.az = 0
    return h
