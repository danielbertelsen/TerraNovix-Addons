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


def dragons(h, part, ds):
    """Dragon heads on the ends `ds` of the ridge of a roof part."""
    x0, x1, z0, z1, y, axis = part
    top = y + ((x1 - x0) if axis == "z" else (z1 - z0)) // 2 + 1
    for d in ds:
        h.dragon(*{"n": ((x0 + x1) // 2, top, z0 - 1), "s": ((x0 + x1) // 2, top, z1 + 1), "w": (x0 - 1, top, (z0 + z1) // 2), "e": (x1 + 1, top, (z0 + z1) // 2)}[d], d)


def chimney(h, wall, z, shoulder, top, seed):
    """Three wide on the outside of the east wall: thick at the foot, one step in at `shoulder`."""
    rubble(h, wall + 1, wall + 2, 0, shoulder - 1, z, z + 2, seed), rubble(h, wall + 1, wall + 1, shoulder, top, z, z + 2, seed + 1)
    for i in range(3):
        h.put(wall + 2, shoulder, z + i, stair("cobble", "w")), h.put(wall + 1, top + 1, z + i, "stone_bricks_slab")


def lean(h, wall, s, wide, z0, z1, top, roof):
    """The roof of a shed along a side wall (s: -1 west, 1 east), one block of eaves."""
    for i in range(wide + 1):
        for z in range(z0 - 1, z1 + 2):
            h.put(wall + s * (1 + i), top - i, z, stair("oak_planks" if z in (z0 - 1, z1 + 1) else roof, "e" if s < 0 else "w"))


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
    chimney(h, 4, 3, 4, 11, 15)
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


def stone_cottage():
    h = House("stone_cottage")
    h.room(-3, 3, 0, 8, 1, 4, "cobble", "stone_bricks", floor="spruce_planks", base="cobble")
    for z in (0, 8):
        rubble(h, -2, 2, 1, 4, z, z, 41 + z)
    for x in (-3, 3):
        rubble(h, x, x, 1, 4, 1, 7, 45 + x)
    main = (-3, 3, 0, 8, 5, "z")
    h.roofs([main], "v:tarred_planks", thick=False)
    h.box(-3, 3, 5, 5, 8, 8, "oak_planks"), h.box(-3, 3, 5, 5, 0, 0, "oak_planks"), dragons(h, main, "sn")
    glass(h, "s", (0,), 8, (6,), True), glass(h, "n", (0,), 0, (6,)), glass(h, "n", (0,), 0, (2, 3))
    glass(h, "w", (2, 5), -3, (2, 3)), glass(h, "e", (6,), 3, (2, 3), True)
    h.box(-1, 1, 1, 3, 8, 8, "oak_log"), h.door(0, 1, 8)
    for s in (-1, 1):                                # a small roof over the door, on brackets
        h.put(s, 3, 9, "bracket_n"), h.put(s * 2, 1, 9, "v:planter"), h.put(s * 2, 2, 9, "bloom" if s < 0 else "bloom2")
        h.put(s * 3, 1, 9, "ivy"), h.put(s * 3, 2, 9, "ivy")
    for x in (-1, 0, 1):
        h.put(x, 4, 9, stair("tiles", "n"))
    h.put(0, 3, 9, "v:hanging_lantern"), h.put(-3, 3, 9, "ivy"), h.put(-4, 1, 7, "ivy_e"), h.put(-4, 2, 7, "ivy_e")
    chimney(h, 3, 2, 3, 10, 48)
    h.box(2, 2, 1, 3, 2, 4, "cobble"), h.put(2, 1, 3, "fire"), h.put(2, 2, 3, AIR), h.put(1, 0, 3, "stone_bricks")
    h.bed(-2, 1, 2, "n"), h.chest(-1, 1, 1, "home"), h.put(1, 1, 1, "v:barrel"), h.put(2, 1, 1, "v:shelf"), h.put(2, 1, 5, "kitchen")
    h.put(-2, 1, 6, "v:table"), h.put(-2, 2, 6, "candle"), h.put(-2, 1, 5, "v:stool"), h.put(-2, 1, 7, "v:stool"), h.put(0, 1, 5, "carpet_green"), h.put(2, 1, 7, "books")
    h.box(-2, 2, 4, 4, 1, 4, "spruce_planks")        # half a loft
    for z in (5, 7):
        h.box(-2, 2, 5, 5, z, z, "oak_planks")
    h.put(0, 4, 7, "v:hanging_lantern")
    for y in range(1, 5):
        h.put(-2, y, 4, "ladder_w")
    h.put(-1, 5, 1, "fur"), h.put(0, 5, 1, "fur"), h.put(1, 5, 1, "v:barrel"), h.put(1, 5, 2, "v:grain_sack"), h.put(-1, 5, 3, "v:lantern")
    yard(h, -3, 3, 9, 10), path(h, 0, 9, 11, 0)
    h.lives("villager", (-2, 1, 2), (-1, 1, 2))
    h.ax, h.az = 0, 4
    h.corners()
    return h


def timber_house():
    h = House("timber_house")
    h.room(-4, 4, 0, 8, 1, 3, "birch_planks", "oak_log", floor="oak_planks", base="stone_bricks")
    h.box(-4, 4, 4, 4, 0, 9, "oak_planks")
    h.room(-4, 4, 0, 9, 5, 3, "birch_planks", "oak_log", floor="oak_planks", base="oak_planks")
    for x in (-4, 4):                                # the frame
        for z in (3, 6):
            h.box(x, x, 1, 3, z, z, "oak_log"), h.box(x, x, 5, 7, z, z, "oak_log")
        h.put(x, 3, 9, "bracket_n")
    for x in (-2, 2):
        h.box(x, x, 1, 3, 8, 8, "oak_log"), h.box(x, x, 5, 7, 9, 9, "oak_log"), h.box(x, x, 1, 3, 0, 0, "oak_log"), h.box(x, x, 5, 7, 0, 0, "oak_log"), h.put(x, 3, 9, "bracket_n")
    main = (-4, 4, 0, 9, 8, "z")
    h.roofs([main, (-4, 4, 2, 6, 8, "x")], "birch_planks", "v:roof_tile", thick=False)
    for z in (0, 9):
        h.box(-4, 4, 8, 8, z, z, "oak_planks"), h.box(0, 0, 9, 11, z, z, "oak_log"), h.box(-2, 2, 10, 10, z, z, "oak_planks")
    for x in (-4, 4):
        h.box(x, x, 8, 8, 2, 6, "oak_planks")
    dragons(h, main, "sn")
    glass(h, "s", (-1, 0, 1), 9, (6,)), glass(h, "s", (-3,), 9, (6,)), glass(h, "s", (3,), 9, (6,)), glass(h, "s", (-1,), 9, (9,)), glass(h, "s", (1,), 9, (9,))
    for s, d in ((-4, "w"), (4, "e")):
        glass(h, d, (4, 5), s, (6,)), glass(h, d, (4,), s, (9,)), glass(h, d, (1,), s, (2,))
    glass(h, "w", (4, 5), -4, (2,)), glass(h, "s", (-3,), 8, (2,)), glass(h, "s", (3,), 8, (2,)), glass(h, "n", (0,), 0, (2,), True), glass(h, "n", (0,), 0, (6,), True)
    h.put(-1, 1, 8, "oak_log"), h.put(1, 1, 8, "oak_log"), h.box(-1, -1, 1, 3, 8, 8, "oak_log"), h.box(1, 1, 1, 3, 8, 8, "oak_log"), h.door(0, 1, 8), h.put(0, 3, 9, "v:hanging_lantern")
    chimney(h, 4, 4, 5, 13, 51)
    h.box(3, 3, 1, 3, 4, 6, "cobble"), h.put(3, 1, 5, "fire"), h.put(3, 2, 5, AIR), h.put(2, 0, 5, "stone_bricks")
    h.put(3, 1, 3, "kitchen"), h.put(3, 1, 2, "furnace"), h.put(3, 1, 1, "v:barrel"), h.put(3, 2, 1, "v:lantern"), h.put(3, 1, 7, "v:shelf")
    for z in (4, 5):
        h.put(-2, 1, z, "v:table"), h.put(-3, 1, z, stair("spruce_planks", "w")), h.put(-1, 1, z, "v:stool")
    h.put(-2, 2, 4, "candle"), h.chest(-3, 1, 7, "home"), h.put(0, 3, 4, "v:hanging_lantern"), h.put(0, 1, 6, "carpet_blue")
    for i in range(4):                               # stairs along the back wall: people can not climb a ladder
        h.box(1 - i, 1 - i, 1, i, 1, 1, "oak_planks"), h.box(1 - i, 1 - i, 2 + i, 4, 1, 1, AIR), h.put(1 - i, 1 + i, 1, stair("oak_planks", "w"))
    h.box(-1, 2, 5, 5, 2, 2, "rail")
    h.bed(3, 5, 3, "n"), h.bed(-3, 5, 7, "s"), h.chest(3, 5, 8, "home"), h.put(-3, 5, 4, "books"), h.put(-3, 6, 4, "candle"), h.put(1, 5, 5, "carpet_red"), h.put(0, 5, 5, "carpet_red"), h.put(2, 5, 8, "v:loom"), h.put(0, 7, 5, "v:hanging_lantern")
    h.box(-3, 3, 8, 8, 5, 5, "oak_planks")
    for s in (-1, 1):
        h.put(s * 3, 1, 9, "v:planter"), h.put(s * 3, 2, 9, "bloom" if s > 0 else "bloom2"), h.put(s * 2, 1, 9, "bench")
    yard(h, -4, 4, 9, 10), path(h, 0, 9, 11, 0)
    h.lives("villager", (3, 5, 3), (2, 5, 3)), h.lives("villager", (-3, 5, 7), (-2, 5, 7))
    h.ax, h.az = 0, 5
    h.corners()
    return h


def smithy():
    h = House("smithy")
    h.box(-7, 7, 0, 0, 0, 10, "stone_bricks")
    h.room(-7, -2, 0, 8, 1, 4, "cobble", "oak_log", floor="spruce_planks", base="cobble")
    rubble(h, -6, -3, 1, 4, 0, 0, 61), rubble(h, -6, -3, 1, 4, 8, 8, 62), rubble(h, -7, -7, 1, 4, 1, 7, 63), rubble(h, -2, -2, 1, 4, 1, 7, 64), rubble(h, -1, 7, 1, 4, 0, 0, 65)
    h.box(-1, 7, 1, 4, 1, 10, AIR)                   # the forge: a back wall, posts and beams
    for x, z in ((7, 0), (7, 4), (7, 8), (0, 10), (6, 10)):
        h.box(x, x, 1, 4, z, z, "oak_log")
    h.box(-1, 7, 4, 4, 8, 8, "oak_planks"), h.box(7, 7, 4, 4, 1, 7, "oak_planks"), h.box(-1, 6, 4, 4, 4, 4, "oak_planks"), h.box(0, 6, 4, 4, 10, 10, "oak_planks")
    for x in (0, 6):
        h.put(x, 4, 9, "oak_planks")
    main, front = (-7, 7, 0, 8, 5, "x"), (0, 6, 4, 10, 5, "z")
    h.roofs([main, front], "v:tarred_planks"), dragons(h, main, "we"), dragons(h, front, "s")
    h.put(3, 5, 10, "v:window"), h.put(3, 6, 10, "v:window")
    h.put(1, 3, 10, stair("oak_planks", "w", True)), h.put(5, 3, 10, stair("oak_planks", "e", True))
    glass(h, "s", (-5, -4), 8, (2, 3), True), glass(h, "w", (2, 6), -7, (2, 3), True), glass(h, "w", (4,), -7, (6, 7)), glass(h, "n", (-5,), 0, (2, 3))
    h.put(-2, 1, 5, "door_e"), h.put(-2, 2, 5, "door_ue")
    # the great hearth and its chimney
    rubble(h, 1, 5, 1, 1, 1, 2, 66), rubble(h, 1, 1, 2, 3, 1, 2, 67), rubble(h, 5, 5, 2, 3, 1, 2, 68), rubble(h, 2, 4, 5, 13, 1, 2, 69)
    h.box(2, 4, 2, 3, 1, 1, "stone_bricks"), h.box(2, 4, 2, 3, 2, 2, AIR), h.box(1, 5, 4, 4, 1, 2, "stone_bricks"), h.put(3, 1, 2, "fire"), h.put(2, 1, 2, "furnace"), h.put(4, 1, 2, "forge")
    for x in (1, 2, 3, 4, 5):
        h.put(x, 4, 3, stair("stone_bricks", "n"))
    for x in (2, 3, 4):
        for z in (1, 2):
            h.put(x, 14, z, "stone_bricks_slab")
    h.put(3, 1, 5, "anvil"), h.put(0, 1, 1, "pot"), h.put(6, 1, 1, "crate"), h.put(6, 2, 1, "crate"), h.put(6, 1, 2, "v:barrel"), h.put(6, 1, 5, "grindstone"), h.put(6, 1, 6, "stonecutter"), h.put(0, 1, 7, "v:barrel"), h.put(-1, 1, 1, "v:barrel"), h.put(-1, 2, 1, "v:lantern")
    h.put(3, 3, 7, "v:hanging_lantern"), h.put(3, 4, 7, "chain"), h.put(3, 4, 9, "v:hanging_lantern"), h.chest(6, 1, 3, "smith")
    # the smith's room
    h.bed(-6, 1, 2, "n"), h.put(-5, 1, 1, "v:barrel"), h.put(-5, 2, 1, "candle"), h.put(-3, 1, 1, "v:shelf"), h.chest(-4, 1, 1, "home"), h.put(-6, 1, 7, "v:table"), h.put(-6, 2, 7, "candle"), h.put(-5, 1, 7, "v:stool"), h.put(-3, 1, 7, "kitchen"), h.put(-5, 1, 4, "fur"), h.put(-4, 1, 4, "fur")
    h.box(-6, -3, 4, 4, 4, 4, "oak_planks"), h.put(-4, 3, 4, "v:hanging_lantern")
    h.put(-4, 1, 9, "bench"), h.put(-5, 1, 9, "bench"), h.put(-7, 1, 9, "v:planter"), h.put(-7, 2, 9, "bloom"), h.put(-2, 1, 9, "v:barrel")
    for x in range(-7, -1):
        h.put(x, 0, 9, "gravel"), h.put(x, 0, 10, "grass")
    yard(h, -7, 7, 9, 11), path(h, 3, 11, 12), path(h, 0, 12, 12)
    h.lives("smith", (-6, 1, 2), (-5, 1, 2), (3, 1, 4))
    h.ax, h.az = 0, 5
    h.corners()
    return h


def carpentry_workshop():
    h = House("carpentry_workshop")
    h.room(-4, 4, 0, 10, 1, 4, "juniper", "oak_log", floor="spruce_planks", base="cobble")
    rubble(h, -3, 3, 1, 1, 0, 0, 71), rubble(h, -3, 3, 1, 1, 10, 10, 72), rubble(h, -4, -4, 1, 1, 1, 9, 73), rubble(h, 4, 4, 1, 1, 1, 9, 74)
    for x in (-4, 4):
        h.box(x, x, 1, 4, 5, 5, "oak_log")
    main, side = (-4, 4, 0, 10, 5, "z"), (-4, 0, 3, 7, 5, "x")
    h.roofs([main, side], "juniper", "v:turf", thick=False), dragons(h, main, "sn")
    for z in (0, 10):
        h.box(-4, 4, 5, 5, z, z, "oak_planks")
    h.box(-2, 2, 1, 4, 10, 10, "oak_log"), h.box(-1, 1, 1, 3, 10, 10, AIR)  # a wide way in
    glass(h, "s", (-1, 0, 1), 10, (6,)), glass(h, "n", (0,), 0, (6, 7)), glass(h, "n", (-2, 2), 0, (2, 3), True), glass(h, "w", (2, 8), -4, (2, 3), True), glass(h, "w", (5,), -4, (6,)), glass(h, "s", (-3,), 10, (2, 3)), glass(h, "s", (3,), 10, (2, 3))
    h.put(0, 8, 11, "oak_planks"), h.put(0, 8, 12, "oak_planks_slab_top"), h.put(0, 7, 12, "chain"), h.put(0, 6, 12, "chain"), h.put(0, 5, 12, "crate")  # the hoist
    lean(h, 4, 1, 3, 1, 9, 4, "v:turf")              # the timber store
    h.box(5, 7, 0, 0, 1, 9, "gravel")
    for z in (1, 5, 9):
        h.put(7, 1, z, "oak_log")
    for z in range(1, 10):
        h.put(5, 1, z, ("oak_log", "oak_log", "spruce_log", "spruce_log", "birch_wall", "oak_planks", "spruce_planks", "birch_planks", "birch_planks")[z - 1])
        h.put(5, 2, z, ("oak_log", "spruce_log", "spruce_log", AIR, "birch_wall", "oak_planks", "spruce_planks_slab", "birch_planks_slab", AIR)[z - 1]), h.put(5, 3, z, AIR), h.put(6, 2, z, AIR)
        h.put(6, 1, z, "oak_planks" if z in (6, 7) else "spruce_log" if z == 3 else AIR)
    # inside: benches along the walls, a half-made table in the middle
    h.put(3, 1, 3, "crafting_table"), h.put(3, 1, 4, "stonecutter"), h.put(3, 1, 5, "crafting_table"), h.put(3, 1, 7, "v:shelf"), h.put(3, 1, 8, "oak_planks"), h.put(3, 2, 8, "oak_planks_slab"), h.put(3, 2, 3, "v:lantern")
    h.put(0, 1, 5, "v:table"), h.put(1, 1, 5, "v:table"), h.put(0, 1, 4, "spruce_planks_slab"), h.put(-3, 1, 7, "v:barrel"), h.put(-3, 1, 8, "crate"), h.put(-3, 1, 5, "v:table"), h.put(-3, 2, 5, "candle"), h.put(-3, 1, 6, "v:stool")
    h.bed(-3, 1, 2, "n"), h.chest(-2, 1, 1, "carpenter"), h.put(0, 1, 1, "furnace"), h.put(2, 1, 1, "v:barrel")
    for x in (-3, 3):
        h.box(x, x, 5, 5, 1, 9, "oak_planks")
    for z in (3, 7):
        h.box(-3, 3, 5, 5, z, z, "oak_planks"), h.put(0, 4, z, "v:hanging_lantern")
    # outside: a trunk on trestles and a pile of boards
    for x in (-5, -3):
        h.put(x, 1, 12, "v:post")
    h.box(-5, -3, 2, 2, 12, 12, "spruce_planks_slab"), h.put(-3, 1, 11, "v:planter"), h.put(-3, 2, 11, "bloom2"), h.put(3, 1, 11, "oak_planks"), h.put(4, 1, 11, "oak_planks"), h.put(4, 2, 11, "oak_planks_slab"), h.put(3, 1, 12, "crate")
    yard(h, -5, 4, 11, 12), path(h, 0, 11, 13)
    h.lives("carpenter", (-3, 1, 2), (-2, 1, 2), (0, 1, 7))
    h.ax, h.az = 0, 6
    h.corners()
    return h


def bakery():
    h = House("bakery")
    h.room(-4, 4, 0, 8, 1, 4, "v:ochre_boards", "oak_log", floor="stone_bricks", base="cobble")
    rubble(h, -3, 3, 1, 1, 0, 0, 81), rubble(h, -3, 3, 1, 1, 8, 8, 82), rubble(h, -4, -4, 1, 1, 1, 7, 83), rubble(h, 4, 4, 1, 4, 1, 7, 84)
    main, front = (-4, 4, 0, 8, 5, "x"), (-1, 3, 4, 10, 5, "z")
    h.roofs([main, front], "v:ochre_boards", "v:roof_tile"), dragons(h, main, "w"), dragons(h, front, "s")
    h.box(-4, -4, 5, 5, 0, 8, "oak_planks")
    # the porch and the door
    h.box(-1, 3, 0, 0, 9, 10, "stone_bricks"), h.box(0, 2, 1, 4, 9, 10, AIR), h.box(-1, 3, 5, 5, 10, 10, "oak_planks")
    for x in (-1, 3):
        h.box(x, x, 1, 4, 10, 10, "oak_log"), h.put(x, 1, 9, "rail"), h.box(x, x, 2, 4, 9, 9, AIR)
    h.box(0, 2, 1, 3, 8, 8, "oak_log"), h.door(1, 1, 8), h.put(1, 5, 9, "v:hanging_lantern")
    # the shop window: bread over the counter, under an awning
    for x in (-3, -2):
        h.put(x, 1, 8, "oak_planks"), h.put(x, 2, 8, "oak_planks_slab"), h.put(x, 3, 8, AIR)
    for x in (-4, -3, -2):
        h.put(x, 3, 9, ("v:red" if x % 2 else "v:cream") + "_awning_cloth")
    h.put(-4, 1, 9, "v:planter"), h.put(-4, 2, 9, "bloom"), h.put(-3, 1, 9, AIR), h.put(-2, 1, 9, AIR)
    glass(h, "w", (2, 5), -4, (2, 3), True), glass(h, "n", (-2, 2), 0, (2, 3), True), glass(h, "w", (4,), -4, (7,))
    # the oven: a dome of stone on the east side with its mouth in the kitchen
    rubble(h, 5, 8, 0, 2, 2, 6, 85), rubble(h, 5, 7, 3, 3, 3, 5, 86)
    for z in range(2, 7):
        h.put(8, 2, z, stair("stone_bricks", "w"))
    for x in range(5, 9):
        h.put(x, 2, 2, stair("stone_bricks", "s")), h.put(x, 2, 6, stair("stone_bricks", "n"))
    h.put(7, 3, 3, "stone_bricks_slab"), h.put(7, 3, 4, "stone_bricks_slab"), h.put(7, 3, 5, "stone_bricks_slab")
    rubble(h, 5, 5, 4, 10, 3, 5, 87)
    for z in (3, 4, 5):
        h.put(5, 11, z, "stone_bricks_slab"), h.put(6, 4, z, stair("cobble", "w"))
    h.put(4, 1, 3, "kitchen"), h.put(4, 1, 4, "furnace"), h.put(4, 1, 5, "furnace"), h.put(4, 2, 4, "stone_bricks"), h.put(8, 1, 7, "oak_log"), h.put(7, 1, 7, "oak_log"), h.put(7, 2, 7, "spruce_log"), h.put(6, 1, 7, "spruce_log")
    # inside
    h.put(0, 1, 3, "v:table"), h.put(0, 1, 4, "v:table"), h.put(0, 2, 4, "candle"), h.put(0, 1, 1, "quern"), h.put(1, 1, 1, "v:grain_sack"), h.put(2, 1, 1, "v:grain_sack"), h.put(3, 1, 1, "v:barrel"), h.chest(3, 1, 7, "kitchen"), h.put(-3, 1, 7, "v:shelf"), h.put(-2, 1, 7, "v:shelf")
    h.bed(-3, 1, 2, "n"), h.chest(-2, 1, 1, "home"), h.put(-3, 1, 4, "v:barrel"), h.put(-3, 2, 4, "v:lantern"), h.put(-1, 1, 5, "carpet_brown")
    for z in (3, 6):
        h.box(-3, 3, 5, 5, z, z, "oak_planks"), h.put(0, 4, z, "v:hanging_lantern")
    yard(h, -4, 4, 9, 11), path(h, 1, 11, 11), path(h, 0, 12, 12), path(h, -3, 10, 11)
    h.lives("baker", (-3, 1, 2), (-2, 1, 2), (2, 1, 4))
    h.ax, h.az = 0, 5
    h.corners()
    return h


def barn():
    h = House("barn")
    h.room(-5, 5, 0, 13, 1, 5, "v:red_boards", "oak_log", floor="dirt", base="cobble")
    for x in (-5, 5):
        rubble(h, x, x, 1, 1, 1, 12, 91 + x)
        for z in (4, 9):
            h.box(x, x, 1, 5, z, z, "oak_log")
    main = (-5, 5, 0, 13, 6, "z")
    h.roofs([main], "v:red_boards"), dragons(h, main, "sn")
    for z in (0, 13):                                # pale boards around the ways in and the hatch of the loft
        h.box(-5, 5, 6, 6, z, z, "oak_planks"), h.box(-2, 2, 1, 5, z, z, "birch_planks"), h.box(-1, 1, 1, 4, z, z, AIR)
        h.box(-1, 1, 7, 9, z, z, "birch_planks"), h.box(0, 0, 7, 8, z, z, AIR)
        h.box(-1, 1, 0, 0, z, z, "gravel")
    glass(h, "s", (-4, -3), 13, (3,)), glass(h, "s", (3, 4), 13, (3,)), glass(h, "n", (-4, -3), 0, (3,)), glass(h, "n", (3, 4), 0, (3,))
    h.put(0, 10, 14, "oak_planks"), h.put(0, 10, 15, "oak_planks_slab_top"), h.put(0, 9, 15, "chain"), h.put(0, 8, 15, "hay")
    for s in (-1, 1):                                # a shed along each side
        lean(h, s * 5, s, 2, 1, 12, 4, "tiles")
        h.box(*sorted((s * 6, s * 7)), 0, 0, 1, 12, "dirt"), h.box(*sorted((s * 6, s * 7)), 1, 2, 1, 12, AIR), h.box(s * 6, s * 6, 3, 3, 1, 12, AIR)
        for z in (1, 4, 9, 12):
            h.box(s * 7, s * 7, 1, 2, z, z, "oak_log")
    for z in (2, 3, 10, 11):
        h.put(-7, 1, z, "rail")
    for z in range(5, 9):
        h.put(7, 1, z, "rail")
    for z in (1, 4, 9, 12):
        h.put(-6, 1, z, "rail")
    h.put(-6, 1, 2, "hay"), h.put(-6, 1, 11, "hay"), h.put(6, 1, 2, "crate"), h.put(6, 1, 3, "v:barrel"), h.put(6, 1, 11, "hay"), h.put(6, 2, 11, "hay"), h.put(6, 1, 10, "hay"), h.put(6, 1, 6, "pot")
    # the stalls, the loft with the hay
    h.box(-1, 1, 0, 0, 1, 12, "gravel")
    for s in (-1, 1):
        for z in (4, 9):
            h.box(*sorted((s * 2, s * 4)), 1, 1, z, z, "rail"), h.box(s * 2, s * 2, 1, 5, z, z, "oak_log")
        h.put(s * 4, 1, 6, "hay"), h.put(s * 4, 1, 7, "hay")
    for z in (4, 9):
        h.box(-4, 4, 5, 5, z, z, "oak_planks"), h.put(0, 4, z, "v:hanging_lantern")
    h.box(-4, 4, 5, 5, 1, 3, "spruce_planks"), h.box(-4, 4, 5, 5, 10, 12, "spruce_planks")
    for x, z in ((-4, 1), (-3, 1), (-4, 2), (4, 1), (3, 1), (4, 2), (-4, 12), (-3, 12), (4, 12), (4, 11)):
        h.put(x, 6, z, "hay")
    h.put(-3, 7, 1, "hay"), h.put(3, 7, 1, "hay"), h.put(-3, 7, 12, "hay")
    for y in range(1, 6):
        h.put(4, y, 3, "ladder_e")
    h.chest(-4, 1, 1, "farm"), h.put(-3, 1, 1, "v:grain_sack"), h.put(-4, 1, 2, "v:grain_sack"), h.put(4, 1, 1, "v:barrel"), h.put(4, 1, 12, "quern"), h.put(3, 1, 12, "v:grain_sack"), h.put(-4, 1, 12, "crate"), h.put(-3, 1, 12, "v:barrel"), h.put(2, 6, 11, "v:lantern")
    h.put(-3, 1, 14, "v:barrel"), h.put(3, 1, 14, "hay"), h.put(4, 1, 14, "hay"), h.put(4, 2, 14, "hay")
    yard(h, -5, 5, 14, 15), path(h, 0, 14, 16)
    h.ax, h.az = 0, 8
    h.corners()
    return h


def watchtower():
    h = House("watchtower")
    h.room(-3, 3, 0, 6, 1, 9, "cobble", "stone_bricks", floor="stone_bricks", base="stone_bricks")
    for z in (0, 6):
        rubble(h, -2, 2, 1, 9, z, z, 101 + z)
    for x in (-3, 3):
        rubble(h, x, x, 1, 9, 1, 5, 104 + x)
    for x in range(-4, 5):                           # a wider foot
        for z in (-1, 7):
            h.put(x, 0, z, "stone_bricks"), h.put(x, 1, z, stair("cobble", "s" if z < 0 else "n"))
    for z in range(0, 7):
        for x in (-4, 4):
            h.put(x, 0, z, "stone_bricks"), h.put(x, 1, z, stair("cobble", "e" if x < 0 else "w"))
    h.box(-2, 2, 5, 5, 1, 5, "oak_planks")
    # the lookout: wider than the tower, open all around, four gables over it
    h.box(-4, 4, 10, 10, -1, 7, "oak_planks"), h.box(-4, 4, 11, 13, -1, 7, AIR)
    for x in range(-4, 5):
        for z in range(-1, 8):
            if x in (-4, 4) or z in (-1, 7):
                h.put(x, 11, z, "oak_log" if x in (-4, 4) and z in (-1, 7) else "rail"), h.put(x, 13, z, "oak_planks")
    for x in (-4, 4):
        for z in (-1, 7):
            h.box(x, x, 11, 13, z, z, "oak_log")
    for a in (-3, 0, 3):
        h.put(a, 9, 7, "bracket_n"), h.put(a, 9, -1, "bracket_s"), h.put(-4, 9, 3 + a, "bracket_e"), h.put(4, 9, 3 + a, "bracket_w")
    caps = [(-4, 4, -1, 7, 14, "z"), (-4, 4, -1, 7, 14, "x")]
    h.roofs(caps, "v:tarred_planks", thick=False), dragons(h, caps[0], "sn"), dragons(h, caps[1], "we")
    h.put(0, 11, 3, "stone_bricks"), h.put(0, 12, 3, "bowl"), h.put(2, 11, 1, "v:barrel"), h.put(2, 11, 5, "crate")
    for x, z in ((-3, 0), (3, 6)):
        h.put(x, 13, z, "v:hanging_lantern")
    # the door, narrow windows, banners
    h.box(-1, 1, 1, 3, 6, 6, "oak_log"), h.box(-1, 1, 1, 2, 7, 7, AIR), h.box(-1, 1, 0, 0, 7, 7, "stone_bricks"), h.door(0, 1, 6)
    for y in (3, 7):
        glass(h, "w", (4,), -3, (y,)), glass(h, "e", (3,), 3, (y,)), glass(h, "n", (0,), 0, (y,))
    glass(h, "s", (0,), 6, (7,), True)
    for x in (-2, 2):
        h.put(x, 5, 7, "banner"), h.put(x, 3, 7, "bracket_n"), h.put(x, 2, 7, "v:hanging_lantern")
    for y in range(1, 11):
        h.put(-2, y, 2, "ladder_w")
    # the guardroom, and arms and food on the floor above
    h.bed(2, 1, 2, "n"), h.chest(1, 1, 1, "guard"), h.put(0, 1, 1, "v:barrel"), h.put(0, 2, 1, "candle"), h.put(2, 1, 4, "v:table"), h.put(2, 1, 5, "v:stool"), h.put(-2, 1, 5, "furnace"), h.put(-2, 1, 1, "v:barrel"), h.put(0, 4, 3, "v:hanging_lantern")
    h.chest(2, 6, 5, "guard"), h.put(2, 6, 1, "grindstone"), h.put(1, 6, 1, "crate"), h.put(-1, 6, 5, "v:barrel"), h.put(-2, 6, 5, "v:barrel"), h.put(2, 6, 3, "crafting_table"), h.put(0, 9, 3, "v:hanging_lantern")
    # outside: a target of straw and a rail for the spears
    h.put(4, 1, 10, "hay"), h.put(4, 2, 10, "hay"), h.put(3, 1, 9, AIR), h.put(-4, 1, 9, "rail"), h.put(-3, 1, 9, "rail"), h.put(-4, 1, 10, "v:barrel")
    yard(h, -4, 4, 8, 10), path(h, 0, 8, 11)
    h.lives("guard", (2, 1, 2), (1, 1, 2), (0, 1, 9))
    h.ax, h.az = 0, 4
    h.corners()
    return h


FINE = [inn, smithy, bakery, barn, carpentry_workshop, watchtower, oak_cottage, stone_cottage, timber_house]
