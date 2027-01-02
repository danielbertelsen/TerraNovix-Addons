"""The houses of 784, in the style of the promo picture: a stone foot, a timber frame, roofs that grow into each other with thick
gable boards and dragon heads, porches, galleries and chimneys. They take the place of the plain houses from before 0.7.0."""
import random

from kit import AIR, House, path, stair, yard


def rubble(h, x0, x1, y0, y1, z0, z1, seed, but=()):
    """Field stone: cobble with some bricks and moss."""
    r = random.Random(seed)
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            for z in range(z0, z1 + 1):
                h.put(x, y, z, r.choices(("cobble", "stone_bricks", "mossy"), (70, 20, 4 if y > 2 else 14))[0])


def glass(h, side, at, line, ys, shutters=False):
    """Windows in a wall: `at` along it, `line` the wall itself; shutters beside the row."""
    dx, dz = {"n": (0, -1), "s": (0, 1), "e": (1, 0), "w": (-1, 0)}[side]
    back = {"n": "s", "s": "n", "e": "w", "w": "e"}[side]
    cell = lambda a: (a, line) if side in "ns" else (line, a)
    for y in ys:
        for a in at:
            x, z = cell(a)
            h.window(x, y, z, side)
        for a in (min(at) - 1, max(at) + 1) if shutters else ():
            x, z = cell(a)
            h.put(x + dx, y, z + dz, "shutter_" + back)


def inn():
    h = House("inn")
    # the ground floor: field stone in an oak frame, the hearth in the east wall
    h.room(-8, 8, 0, 9, 1, 4, "cobble", "oak_log", floor="spruce_planks", base="stone_bricks")
    rubble(h, -7, 7, 1, 4, 0, 0, 1), rubble(h, -7, 7, 1, 4, 9, 9, 2), rubble(h, -8, -8, 1, 4, 1, 8, 3), rubble(h, 8, 8, 1, 4, 1, 8, 4)
    for x in (-4, 4):
        h.box(x, x, 1, 4, 0, 0, "oak_log"), h.box(x, x, 1, 4, 9, 9, "oak_log")
    # upstairs: one block further out over the street
    h.box(-8, 8, 5, 5, 0, 10, "oak_planks")
    h.room(-8, 8, 0, 10, 6, 3, "v:tarred_planks", "oak_log", floor="oak_planks", base="oak_planks")
    for z in (0, 10):
        for x in (-4, 4):
            h.box(x, x, 6, 8, z, z, "oak_log")
    for x in (-8, 8):
        h.box(x, x, 6, 8, 5, 5, "oak_log")
    # the porch and the room over it
    h.box(-3, 3, 5, 5, 11, 13, "oak_planks"), h.box(-3, 3, 6, 8, 11, 13, "v:red_boards"), h.box(-2, 2, 6, 8, 10, 12, AIR)
    for x in (-3, 3):
        h.box(x, x, 1, 8, 13, 13, "oak_log"), h.box(x, x, 6, 8, 10, 10, "oak_log")
    h.roofs([(-8, 8, 0, 10, 9, "x"), (-3, 3, 4, 13, 9, "z")], "v:tarred_planks")
    for x in range(-3, 4):                           # the front gable is red all the way up
        for y in range(9, 13):
            if h.c.get((x, y, 13)) == "v:tarred_planks":
                h.put(x, y, 13, "v:red_boards")
    h.box(-3, 3, 9, 9, 13, 13, "oak_planks"), h.box(0, 0, 10, 11, 13, 13, "v:red_boards")
    h.box(-8, -8, 9, 9, 0, 10, "oak_planks"), h.box(8, 8, 9, 9, 0, 10, "oak_planks")
    h.dragon(0, 13, 14, "s"), h.dragon(-9, 15, 5, "w"), h.dragon(9, 15, 5, "e")
    # galleries on both sides of the porch room
    for s in (-1, 1):
        for a in range(4, 8):
            h.put(s * a, 6, 10, "rail"), h.put(s * a, 7, 10, AIR), h.put(s * a, 8, 10, "oak_planks_slab_top")
            h.box(s * a, s * a, 6, 8, 9, 9, "v:tarred_planks")
        h.put(s * 8, 6, 10, "oak_log"), h.box(s * 8, s * 8, 6, 8, 9, 9, "v:tarred_planks")
        h.box(s * 4, s * 4, 6, 8, 10, 10, "oak_log")
        glass(h, "s", (s * 6, s * 7) if s > 0 else (-7, -6), 9, (7,))
        h.put(s * 5, 8, 10, "v:hanging_lantern")
        for z, x in ((10, 8), (10, 4)):
            h.put(s * x, 4, z, "bracket_n")
        glass(h, "s", (s * 6,), 9, (2, 3), True)
        h.put(s * 6, 1, 10, "bench"), h.put(s * 7, 1, 10, "v:barrel" if s < 0 else "v:planter")
    # windows
    glass(h, "s", (-1, 0, 1), 13, (7,), True), glass(h, "s", (0,), 13, (10,))
    for x, d in ((-3, "w"), (3, "e")):
        glass(h, d, (12,), x, (7,))
    for s, d in ((-8, "w"), (8, "e")):
        glass(h, d, (2, 8), s, (7,)), glass(h, d, (4, 6) if s < 0 else (3, 7), s, (11,))
    glass(h, "w", (3, 6), -8, (2, 3), True), glass(h, "e", (8,), 8, (2, 3))
    for x in (-6, -2, 2, 6):
        glass(h, "n", (x,), 0, (7,), True)
    glass(h, "n", (-6, 2, 6), 0, (3,))
    # the door under the porch
    h.box(-1, 1, 1, 3, 9, 9, "oak_log"), h.door(0, 1, 9)
    h.box(-3, 3, 0, 0, 10, 13, "stone_bricks"), h.box(-2, 2, 1, 4, 10, 13, AIR)
    for s in (-1, 1):
        h.put(s * 3, 1, 11, "rail"), h.put(s * 3, 1, 12, "rail"), h.put(s * 2, 4, 13, stair("oak_planks", "e" if s > 0 else "w", True))
        h.put(s * 2, 1, 10, "v:planter"), h.put(s * 1, 4, 10, "v:hanging_lantern"), h.put(s * 3, 4, 14, "bracket_n")
    h.put(3, 3, 14, "v:hanging_lantern"), h.put(-3, 3, 14, "v:hanging_lantern")
    # the chimney: wide at the foot, steps in, up through the eaves
    rubble(h, 9, 10, 0, 5, 3, 7, 5), rubble(h, 9, 9, 6, 9, 4, 6, 6), rubble(h, 9, 9, 10, 17, 4, 6, 7)
    for z, d in ((3, "s"), (7, "n")):
        h.put(9, 6, z, stair("cobble", d)), h.put(10, 6, z, stair("cobble", "w"))
    for z in (4, 5, 6):
        h.put(10, 6, z, stair("cobble", "w")), h.put(9, 18, z, "stone_bricks_slab")
    for y in range(1, 5):
        h.put(11, y, 4, "ivy_w"), h.put(8, y, 10, "oak_log")
    h.put(-8, 1, 10, "oak_log"), h.box(-8, -8, 1, 4, 10, 10, "oak_log")
    h.put(11, 1, 5, "ivy_w"), h.put(11, 5, 4, "ivy_w"), h.put(11, 2, 5, "ivy_w")
    # the taproom
    h.box(7, 8, 1, 2, 5, 5, AIR), h.put(8, 1, 5, "fire"), h.put(8, 2, 5, AIR), h.box(7, 7, 0, 0, 4, 6, "stone_bricks")
    for z in (4, 6):
        h.box(7, 7, 1, 2, z, z, "stone_bricks")
    h.box(7, 7, 3, 3, 4, 6, "oak_planks"), h.put(7, 4, 5, "stone_bricks"), h.put(7, 4, 4, "candle"), h.put(7, 4, 6, "candle")
    h.put(5, 1, 5, "fur")
    for x, z in ((4, 2), (4, 7), (1, 6)):
        h.put(x, 1, z, "v:table"), h.put(x + 1, 1, z, "v:table"), h.put(x, 2, z, "candle")
        for a in (x, x + 1):
            h.put(a, 1, z - 1, stair("spruce_planks", "n")), h.put(a, 1, z + 1, stair("spruce_planks", "s"))
    for x in (-4, 0, 4):
        h.box(x, x, 4, 4, 1, 8, "oak_planks")
    for x, z in ((2, 3), (-2, 6), (5, 4)):
        h.put(x, 4, z, "v:hanging_lantern")
    # the counter and the kitchen behind it
    for z in range(4, 8):
        h.put(-4, 1, z, "oak_planks")
    h.put(-4, 2, 5, "candle"), h.put(-4, 2, 7, "v:planter"), h.put(-3, 1, 5, "v:stool"), h.put(-3, 1, 7, "v:stool")
    h.put(-7, 1, 8, "v:barrel"), h.put(-6, 1, 8, "v:barrel"), h.put(-7, 2, 8, "v:barrel"), h.put(-5, 1, 8, "crate"), h.put(-7, 1, 5, "kitchen"), h.put(-7, 1, 4, "furnace"), h.put(-7, 1, 7, "pot")
    h.chest(-7, 1, 3, "kitchen"), h.put(-6, 3, 8, "v:shelf"), h.put(-5, 3, 8, "v:shelf"), h.put(-5, 3, 3, "meat"), h.put(-7, 4, 6, "v:hanging_lantern")
    # the stairs along the back wall
    for i in range(5):
        h.put(-6 + i, 1 + i, 1, stair("oak_planks", "e")), h.box(-6 + i, -6 + i, 2 + i, 5, 1, 1, AIR)
        for y in range(1, 1 + i):
            h.put(-6 + i, y, 1, "oak_planks")
    h.put(-7, 5, 1, "oak_planks"), h.box(-7, -3, 6, 6, 2, 2, "rail"), h.put(-7, 6, 1, "rail")
    for x in (0, 2, 3):
        h.put(x, 1, 1, "v:barrel")
    h.put(0, 2, 1, "v:barrel")
    # upstairs: a passage in the middle, four rooms, the innkeeper over the porch
    for s in (-1, 1):
        h.box(s * 3, s * 7, 6, 8, 6, 6, "spruce_planks") if s > 0 else h.box(-7, -3, 6, 8, 6, 6, "spruce_planks")
        h.box(s * 3, s * 3, 6, 8, 7, 9, "spruce_planks"), h.door(s * 4, 6, 6)
        h.bed(s * 7, 6, 8, "n"), h.put(s * 7, 6, 7, "bed_hn")
        h.put(s * 5, 6, 8, "v:table"), h.put(s * 5, 7, 8, "candle"), h.put(s * 6, 6, 8, "carpet_green" if s > 0 else "carpet_blue")
    h.box(3, 3, 6, 8, 1, 3, "spruce_planks"), h.box(3, 7, 6, 8, 4, 4, "spruce_planks"), h.door(4, 6, 4)
    h.bed(7, 6, 2, "n"), h.bed(5, 6, 2, "n"), h.put(6, 6, 1, "v:barrel"), h.put(6, 7, 1, "candle"), h.put(6, 6, 2, "carpet_red"), h.chest(7, 6, 3, "home")
    h.bed(1, 6, 11, "s"), h.chest(-2, 6, 12, "home"), h.put(-2, 6, 11, "books"), h.put(-2, 7, 11, "books"), h.put(0, 6, 11, "carpet_red"), h.put(2, 6, 12, "v:barrel"), h.put(2, 7, 12, "candle")
    h.put(0, 8, 8, "v:hanging_lantern"), h.box(-2, 2, 9, 9, 8, 8, "oak_planks"), h.put(0, 6, 2, "v:loom"), h.put(1, 6, 1, "books"), h.put(2, 6, 1, "books")
    for x in (-5, 0, 5):
        h.box(x, x, 9, 9, 1, 7 if x == 0 else 9, "oak_planks"), h.put(x, 8, 5, "v:hanging_lantern")
    # the sign
    h.box(4, 4, 1, 3, 14, 14, AIR), h.put(5, 0, 14, "gravel"), h.box(5, 5, 1, 3, 14, 14, "v:post"), h.put(6, 3, 14, "oak_planks_slab_top"), h.put(6, 2, 14, "sign_wool"), h.put(5, 4, 14, "v:lantern")
    h.put(-5, 1, 13, "v:barrel"), h.put(-6, 1, 13, "v:barrel"), h.put(-5, 2, 13, "v:barrel"), h.put(-7, 1, 13, "hay"), h.put(-5, 1, 12, "crate")
    yard(h, -8, 8, 10, 14), path(h, 0, 14, 15)
    h.lives("innkeeper", (1, 6, 11), (1, 6, 10), (-5, 1, 6))
    h.ax, h.az = 0, 7
    h.corners()
    return h


def oak_cottage():
    h = House("oak_cottage")
    h.room(-4, 4, 0, 8, 1, 4, "birch_planks", "oak_log", floor="spruce_planks", base="cobble")
    rubble(h, -3, 3, 1, 1, 0, 0, 11), rubble(h, -3, 3, 1, 1, 8, 8, 12), rubble(h, -4, -4, 1, 1, 1, 7, 13), rubble(h, 4, 4, 1, 1, 1, 7, 14)
    for x in (-4, 4):                                # tarred gables on a belt
        h.box(x, x, 4, 4, 1, 7, "spruce_log")
    for z in (0, 8):
        h.box(-3, 3, 4, 4, z, z, "spruce_log")
    # the porch: open, with a bench on each side
    h.box(-2, 2, 0, 0, 9, 10, "stone_bricks"), h.box(-2, 2, 1, 4, 9, 10, AIR)
    h.roofs([(-4, 4, 0, 8, 5, "x"), (-2, 2, 5, 10, 5, "z")], "v:tarred_planks", "v:turf", thick=False)
    for s in (-1, 1):
        h.box(s * 2, s * 2, 1, 4, 10, 10, "oak_log"), h.put(s * 2, 1, 9, "rail"), h.put(s * 1, 4, 10, stair("oak_planks", "e" if s > 0 else "w", True))
        h.put(s * 2, 4, 9, "oak_planks_slab_top")
    h.put(0, 5, 9, "v:hanging_lantern")
    h.dragon(0, 8, 11, "s"), h.dragon(-5, 10, 4, "w"), h.dragon(5, 10, 4, "e")
    h.door(0, 1, 8)
    for s in (-1, 1):
        glass(h, "s", (s * 3,), 8, (2, 3))
        h.put(s * 3, 1, 9, "v:planter"), h.put(s * 3, 2, 9, "bloom" if s < 0 else "bloom2")
    glass(h, "n", (-2, 2), 0, (2, 3), True)
    glass(h, "w", (4,), -4, (6, 7)), glass(h, "e", (1, 7), 4, (2, 3)), glass(h, "e", (2, 6), 4, (6,))
    # the chimney on the east wall
    rubble(h, 5, 6, 0, 3, 3, 5, 15), rubble(h, 5, 5, 4, 11, 3, 5, 16)
    for z in (3, 4, 5):
        h.put(6, 4, z, stair("cobble", "w"))
        h.put(5, 12, z, "stone_bricks_slab")
    for y in range(1, 4):
        h.put(7, y, 3, "ivy_w"), h.put(6, y, 6, "ivy") if y < 3 else None
    h.put(7, 1, 4, "ivy_w")
    # the woodshed under a low roof on the west side
    for z in (1, 7):
        h.box(-7, -7, 1, 2, z, z, "oak_log")
    h.box(-7, -5, 0, 0, 1, 7, "gravel"), h.box(-7, -5, 1, 3, 2, 6, AIR), h.box(-6, -5, 1, 3, 1, 1, "v:tarred_planks"), h.box(-6, -5, 1, 3, 7, 7, AIR)
    for i, x in enumerate((-8, -7, -6, -5)):
        for z in range(0, 9):
            m = "oak_planks" if z in (0, 8) else "v:turf"
            h.put(x, 2 + i if i < 3 else 4, z, stair(m, "e") if i < 3 else m + "_slab_top")
    for z in (2, 3, 4):                              # firewood
        for y in (1, 2):
            h.put(-5, y, z, "oak_log" if (y + z) % 2 else "spruce_log")
    h.put(-5, 3, 3, "spruce_log"), h.put(-6, 1, 2, "birch_wall"), h.put(-5, 1, 6, "v:barrel"), h.put(-6, 1, 5, "hay")
    # inside: the hearth, the table, the beds under the loft
    h.box(3, 3, 1, 3, 3, 5, "cobble"), h.put(3, 1, 4, "fire"), h.put(3, 2, 4, AIR), h.put(3, 3, 4, "stone_bricks"), h.put(2, 0, 4, "stone_bricks")
    h.put(3, 1, 2, "kitchen"), h.put(3, 1, 6, "v:barrel"), h.put(3, 2, 6, "candle")
    h.put(1, 1, 6, "v:table"), h.put(2, 1, 6, AIR), h.put(1, 2, 6, "candle"), h.put(1, 1, 5, "v:stool"), h.put(1, 1, 7, "v:stool")
    h.bed(-3, 1, 2, "n"), h.chest(-2, 1, 1, "home"), h.put(-1, 1, 1, "v:shelf"), h.put(0, 1, 1, "v:loom"), h.put(0, 1, 4, "carpet_red"), h.put(-1, 1, 4, "carpet_red")
    for z in range(1, 8):                            # the loft floor: half the house
        for x in range(-3, 0):
            h.put(x, 4, z, "spruce_planks")
    for x in (1, 3):
        h.put(x, 4, 4, "oak_planks")
    h.put(2, 4, 4, "oak_planks"), h.put(0, 4, 4, "oak_planks"), h.put(1, 3, 4, "v:hanging_lantern")
    for y in range(1, 5):
        h.put(-3, y, 6, "ladder_w")
    h.put(-3, 5, 3, "hay"), h.put(-3, 5, 4, "fur"), h.put(-2, 5, 4, "fur"), h.put(-1, 5, 2, "v:barrel"), h.put(-2, 5, 2, "v:grain_sack"), h.put(-1, 5, 5, "v:lantern"), h.chest(-3, 5, 5, "home")
    # the garden by the wall
    for x in range(-7, -3):
        h.put(x, 0, 10, "farmland"), h.put(x, 1, 10, ("carrot", "cabbage", "potato", "flax")[x + 7]), h.put(x, 0, 11, "grass"), h.put(x, 1, 11, "rail")
    h.put(-8, 1, 11, "rail"), h.put(-8, 1, 10, "rail"), h.put(-8, 0, 10, "grass"), h.put(-8, 0, 11, "grass"), h.put(-3, 1, 11, "rail"), h.put(-3, 0, 11, "grass")
    h.put(4, 1, 10, "v:barrel"), h.put(5, 1, 9, "bench"), h.put(6, 1, 9, "bench")
    yard(h, -4, 4, 9, 11), path(h, 0, 11, 12)
    h.lives("villager", (-3, 1, 2), (-2, 1, 2))
    h.ax, h.az = 0, 5
    h.corners()
    return h


FINE = [inn, oak_cottage]
