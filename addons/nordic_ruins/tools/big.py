"""The great ones, rare and far between: two mansions, three castles and an abbey, with several floors, cellars and hidden treasuries."""
import random

from kit import (AIR, Big, crumble, decay, facade, flight, holes_in, ladder, lair, mirror, roof, round_tower, shell, stair, vault)


def way(h, x, y, z, high=2):  # an opening
    h.box(x, x, y, y + high - 1, z, z, AIR)


def secret(h, *chests):
    """Chests in a walled-up room."""
    h.secrets = getattr(h, "secrets", ()) + tuple(chests)
    for x, y, z in chests:
        h.chest(x, y, z, "treasure")


def yard(h, x0, x1, z0, z1, high, seed, path=()):
    r = random.Random(seed)
    for x in range(x0, x1 + 1):
        for z in range(z0, z1 + 1):
            h.soft(x, 0, z, "gravel" if (x, z) in path else r.choice(("grass",) * 9 + ("dirt", "moss")))
            for y in range(1, high + 1):
                h.soft(x, y, z, AIR)


def hearth(h, x, z, y, top, d):
    """A fireplace against a wall, its opening towards d, and the chimney up to `top`."""
    dx, dz = {"n": (0, -1), "s": (0, 1), "e": (1, 0), "w": (-1, 0)}[d]
    for s in (-1, 0, 1):
        h.box(x + abs(dz) * s, x + abs(dz) * s, y, y + 2, z + abs(dx) * s, z + abs(dx) * s, "cobble")
    h.put(x, y, z, "furnace")
    h.box(x, x, y + 1, top, z, z, "cobble")


def table(h, x0, x1, z, y, benches=True):
    for x in range(x0, x1 + 1):
        h.put(x, y, z, "table")
        if benches:
            h.put(x, y, z - 1, "bench"), h.put(x, y, z + 1, "bench")
    h.put((x0 + x1) // 2, y + 1, z, "candle")


# --- mansions ------------------------------------------------------------------------------------------------------------------------

def mansion_u():
    """The great manor: a main house and two wings round a court, two floors, an attic, a cellar and a walled-up strongroom."""
    r = random.Random(3000)
    h = Big("mansion_0")
    keep = set()
    wings = ((-14, -6, 10, 22), (6, 14, 10, 22))
    for x0, x1, z0, z1 in ((-14, 14, 0, 10),) + wings:
        h.box(x0, x1, 0, 0, z0, z1, "oak_planks")
        h.box(x0, x1, 1, 9, z0, z1, AIR)
        h.box(x0, x1, 5, 5, z0, z1, "spruce_planks")
    for x0, x1, z0, z1 in wings + ((-14, 14, 0, 10),):
        shell(h, x0, x1, z0, z1, 0, 0, "cobble")
        facade(h, x0, x1, z0, z1, 1, 4, "stone_bricks", "oak_log", r=r)
        shell(h, x0, x1, z0, z1, 5, 5, "oak_log")
        facade(h, x0, x1, z0, z1, 6, 4, "spruce_planks", "oak_log", r=r)
    for x0, x1 in ((-13, -7), (7, 13)):                     # the wall between the house and a wing has no windows
        h.box(x0, x1, 1, 4, 10, 10, "stone_bricks"), h.box(x0, x1, 6, 9, 10, 10, "spruce_planks")
    roof(h, ((-14, 14, 0, 10, "x"),) + tuple(w + ("z",) for w in wings), 10, "tiles", "oak_planks", "spruce_planks")
    h.box(-13, 13, 10, 10, 1, 9, "spruce_planks")
    for x0, x1 in ((-13, -7), (7, 13)):
        h.box(x0, x1, 10, 10, 10, 21, "spruce_planks")
    for s in (-1, 1):                                       # the rooms
        h.box(s * 6, s * 6, 1, 4, 1, 9, "oak_planks"), h.box(s * 6, s * 6, 6, 9, 1, 9, "oak_planks")
        for y in (1, 6):
            way(h, s * 6, y, 5), way(h, s * 10, y, 10)
            h.box(s * 7, s * 13, y, y + 3, 16, 16, "oak_planks"), way(h, s * 10, y, 16)
    h.box(-1, 1, 1, 3, 10, 10, AIR)                         # the front door and its porch
    h.box(-3, 3, 0, 0, 11, 13, "stone_bricks")
    for x in (-3, 3):
        h.box(x, x, 1, 4, 13, 13, "stone_brick_wall")
    h.box(-3, 3, 5, 5, 11, 13, "stone_bricks")
    h.box(-3, 3, 6, 6, 13, 13, "stone_brick_wall"), h.put(-3, 6, 12, "stone_brick_wall"), h.put(3, 6, 12, "stone_brick_wall"), way(h, 0, 6, 10)
    keep |= flight(h, -1, 7, 1, "n", 5, "oak_planks", w=3)   # the great stairs
    keep |= ladder(h, 5, 3, 6, 10, "e")
    for x in (-4, 4):
        h.box(x, x, 1, 4, 3, 3, "oak_log"), h.box(x, x, 1, 4, 7, 7, "oak_log")
    h.box(-1, 1, 1, 1, 8, 9, "red_carpet")
    # ground floor: the dining room and the kitchen to the left, the library and the ballroom to the right
    table(h, -12, -8, 5, 1), hearth(h, -10, 1, 1, 18, "s"), h.put(-13, 1, 9, "shelf")
    h.chest(-13, 1, 1, "home")
    hearth(h, -10, 21, 1, 17, "n"), h.put(-13, 1, 19, "pot"), h.put(-7, 1, 21, "crafting_table"), h.put(-7, 1, 20, "table"), h.put(-7, 1, 18, "table"), h.chest(-13, 1, 21, "farm")
    for z in (1, 2, 3, 7, 8, 9):
        h.box(13, 13, 1, 3, z, z, "books")
    h.box(8, 11, 1, 3, 1, 1, "books"), h.put(10, 1, 4, "lectern"), h.put(9, 1, 7, "table"), h.put(9, 2, 7, "candle"), h.chest(7, 1, 1, "study")
    for z in (12, 14, 18, 20):
        h.put(7, 1, z, "bench"), h.put(13, 1, z, "bench")
    h.box(9, 11, 1, 1, 12, 14, "blue_carpet"), h.put(10, 1, 21, "table"), h.chest(13, 1, 21, "noble")
    # the first floor: bedrooms
    for x, z, t in ((-13, 3, "home"), (-13, 13, "noble"), (13, 3, "home"), (13, 13, "study")):
        s = 1 if x < 0 else -1
        h.bed(x, 6, z, "n"), h.chest(x + s, 6, z - 2, t), h.put(x + s * 2, 6, z - 1, "shelf"), h.put(x + s * 3, 6, z + 1, "red_carpet")
    h.bed(-12, 6, 13, "n"), h.bed(-13, 6, 19, "n"), h.bed(13, 6, 19, "n"), h.put(-10, 6, 21, "table"), h.put(10, 6, 21, "books"), h.put(11, 6, 21, "books"), h.put(9, 6, 21, "lectern")
    h.chest(0, 11, 5, "home"), h.chest(-10, 11, 17, "home"), h.put(3, 11, 5, "crafting_table"), h.put(-3, 11, 4, "hay")
    # the cellar under the left wing, and the strongroom behind its wall
    vault(h, -14, -6, 0, 18, -6, -1)
    keep |= flight(h, -13, 12, -5, "s", 6, "cobble")
    for z in (2, 4, 6, 8):
        h.put(-7, -5, z, "oak_log"), h.put(-7, -4, z, "oak_log"), h.put(-8, -5, z, "oak_log")
    h.chest(-13, -5, 1, "farm"), h.put(-13, -5, 3, "bones"), h.put(-10, -5, 6, "rubble"), h.put(-9, -5, 16, "urn")
    vault(h, -6, 1, 1, 7, -6, -1)
    h.box(-6, -6, -5, -4, 4, 4, "mossy")                    # walled up with other stones
    h.box(-7, -7, -5, -4, 4, 4, AIR)
    secret(h, (0, -5, 3), (0, -5, 5)), h.put(-2, -5, 2, "gold"), h.put(-3, -5, 6, "skull")
    # the court, grown over
    path = {(x, z) for x in (-1, 0, 1) for z in range(11, 25)}
    yard(h, -14, 14, 11, 25, 9, 3001, path)
    for x in range(-2, 3):
        for z in range(16, 21):
            edge = max(abs(x), abs(z - 18)) == 2
            h.put(x, 0, z, "cobble"), h.put(x, 1, z, "stone_bricks" if edge else "water")
    h.box(0, 0, 1, 2, 18, 18, "stone_bricks"), h.put(0, 3, 18, "stone_brick_wall")
    for z in range(15, 22):
        for x in (-3, 3):
            h.put(x, 0, z, "gravel")
    for x in range(-14, 15):
        if abs(x) > 2:
            h.put(x, 0, 25, "cobble"), h.put(x, 1, 25, "stone_brick_wall")
    for x in (-2, 2):
        h.put(x, 0, 25, "cobble"), h.box(x, x, 1, 3, 25, 25, "stone_bricks")
    keep |= lair(h, 0, 1, 9) | lair(h, 10, 1, 17) | lair(h, -10, 6, 13) | lair(h, -10, -5, 9)
    keep |= {p for p, b in h.c.items() if p[1] <= 3 and max(abs(p[0]), abs(p[2] - 18)) <= 2}
    return decay(h, 3002, 26, age=.2, keep=keep, rad=(1.2, 3.6), loose=.06, floors=(5, 10))


def mansion_tall():
    """The dark house: three narrow floors, an attic, a bay over the door and a round corner tower."""
    r = random.Random(3100)
    h = Big("mansion_1")
    keep = set()
    h.box(-9, 9, 0, 0, 0, 14, "spruce_planks"), h.box(-9, 9, 1, 14, 0, 14, AIR)
    h.box(-4, 4, 0, 0, 14, 18, "spruce_planks"), h.box(-4, 4, 1, 14, 14, 18, AIR)
    for y in (5, 10):
        h.box(-9, 9, y, y, 0, 14, "oak_planks"), h.box(-4, 4, y, y, 14, 18, "oak_planks")
    for x0, x1, z0, z1 in ((-4, 4, 14, 18), (-9, 9, 0, 14)):
        shell(h, x0, x1, z0, z1, 0, 0, "cobble")
        for y, wall in ((1, "cobble"), (6, "pine_planks"), (11, "pine_planks")):
            facade(h, x0, x1, z0, z1, y, 4, wall, "spruce_log", r=r)
            if y > 1:
                shell(h, x0, x1, z0, z1, y - 1, y - 1, "spruce_log")
    for y in (1, 6, 11):
        h.box(-1, 1, y, y + 2, 14, 14, AIR)
        for x in (-3, -2, 2, 3):
            h.box(x, x, y, y + 3, 14, 14, "pine_planks")
    roof(h, ((-9, 9, 0, 14, "x"), (-4, 4, 10, 18, "z")), 15, "tiles", "spruce_planks", "pine_planks")
    h.box(-8, 8, 15, 15, 1, 13, "oak_planks"), h.box(-3, 3, 15, 15, 14, 17, "oak_planks")
    for y in (1, 6, 11):                                    # the stair hall to the left, two rooms to the right
        h.box(-4, -4, y, y + 3, 1, 13, "spruce_planks"), h.box(-3, 8, y, y + 3, 7, 7, "spruce_planks")
        way(h, -4, y, 11), way(h, 2, y, 7), way(h, -4, y, 2)
    keep |= flight(h, -8, 9, 1, "n", 5, "spruce_planks") | flight(h, -6, 5, 6, "s", 5, "spruce_planks")
    keep |= ladder(h, -5, 7, 11, 15, "e")
    round_tower(h, 10, 15, 3, 19, "cobble", floors=(5, 10, 15), cone="tiles")
    for y in (1, 6, 11):
        way(h, 8, y, 13)
    for y in (2, 7, 12, 17):
        holes_in(h, [(13, y, 15), (10, y, 18), (13, y + 1, 15), (10, y + 1, 18)])
    keep |= ladder(h, 12, 15, 11, 15, "e")
    h.box(12, 13, 11, 16, 15, 15, "cobble"), ladder(h, 12, 15, 11, 15, "e"), way(h, 12, 16, 15)
    h.box(-1, 1, 1, 3, 18, 18, AIR), h.box(-2, 2, 0, 0, 19, 20, "cobble")
    for x in (-2, 2):
        h.box(x, x, 1, 3, 20, 20, "stone_brick_wall"), h.put(x, 4, 20, "spruce_log")
    h.box(-2, 2, 4, 4, 19, 20, "spruce_planks_slab"), h.box(-1, 1, 1, 3, 19, 20, AIR)
    # the parlour and the dining room, bedrooms, the study and the locked nursery
    hearth(h, 8, 10, 1, 22, "w"), h.put(5, 1, 10, "bench"), h.put(5, 1, 9, "bench"), h.box(2, 4, 1, 1, 10, 11, "red_carpet"), h.chest(-3, 1, 8, "home")
    table(h, 0, 5, 4, 1), h.box(8, 8, 1, 3, 1, 2, "books"), h.chest(8, 1, 6, "noble"), h.put(-3, 1, 1, "urn")
    h.bed(8, 6, 3, "n"), h.bed(7, 6, 3, "n"), h.chest(5, 6, 1, "noble"), h.put(-3, 6, 1, "shelf"), h.bed(8, 6, 9, "n"), h.chest(5, 6, 8, "home"), h.put(0, 6, 17, "lectern"), h.box(1, 4, 6, 6, 3, 4, "blue_carpet")
    for x in range(-2, 9, 2):
        h.box(x, x, 11, 13, 1, 1, "books")
    h.put(4, 11, 4, "table"), h.put(4, 12, 4, "candle"), h.put(4, 11, 3, "bench"), h.chest(-3, 11, 5, "study"), h.bed(4, 11, 9, "n"), h.bed(6, 11, 9, "n"), h.put(0, 11, 17, "skull"), h.chest(8, 11, 8, "home")
    h.chest(-2, 16, 7, "home"), h.chest(10, 16, 13, "noble"), h.put(3, 16, 7, "crafting_table"), h.put(5, 16, 6, "bones")
    # the cellar: down by the stair hall, a bricked-up grave at the end
    vault(h, -9, 5, 0, 13, -7, -1)
    keep |= flight(h, -5, 12, -6, "n", 7, "cobble")
    h.put(-5, 0, 5, "spruce_planks")
    for z in (2, 5, 8, 11):
        h.box(0, 0, -6, -2, z, z, "stone_bricks")
    h.chest(4, -6, 1, "farm"), h.put(3, -6, 12, "bones"), h.put(-7, -6, 1, "oak_log"), h.put(-6, -6, 1, "oak_log"), h.put(-7, -5, 1, "oak_log")
    vault(h, 5, 11, 3, 9, -7, -1)
    h.box(5, 5, -6, -5, 6, 6, "mossy")
    secret(h, (10, -6, 5), (10, -6, 7)), h.put(8, -6, 5, "tomb"), h.put(8, -6, 7, "tomb"), h.put(7, -6, 4, "bones"), h.put(10, -6, 6, "gold")
    path = {(x, z) for x in (-1, 0, 1) for z in range(19, 24)}
    yard(h, -10, 14, 15, 23, 14, 3101, path)
    for x in range(-10, 15):
        if abs(x) > 1:
            h.put(x, 0, 23, "cobble"), h.box(x, x, 1, 1 + (x % 4 == 2), 23, 23, "stone_brick_wall")
    for x in (-8, -6, 6):                                   # the family graves
        h.put(x, 0, 20, "dirt"), h.put(x, 1, 19, "stone_brick_wall")
    keep |= lair(h, 3, 1, 12) | lair(h, 2, 6, 5) | lair(h, 2, 11, 9) | lair(h, 2, -6, 6)
    return decay(h, 3102, 16, age=.3, keep=keep, rad=(1.2, 3.2), loose=.06, floors=(5, 10, 15))


# --- castles -------------------------------------------------------------------------------------------------------------------------

R = 20  # half the width of the curtain wall


def castle_plan(name, wall, towers_round, cones, top):
    """The square castle: curtain walls to walk on, four corner towers, a gatehouse, and the keep with a dungeon and a treasury."""
    h = Big(name)
    keep = set()
    path = {(x, z) for x in (-1, 0, 1) for z in range(-3, 22)} | {(x, z) for x in range(-7, 12) for z in (6, 7)}
    yard(h, -R + 3, R - 3, -R + 3, R - 3, 16, 3200, path)
    for x in range(-R, R + 1):                              # the curtain wall: solid, 3 wide, the walk on top at 7
        for z in range(-R, R + 1):
            m = max(abs(x), abs(z))
            if m >= R - 2:
                h.box(x, x, 0, 6, z, z, wall if m != R - 1 else "cobble"), h.box(x, x, 7, 16, z, z, AIR)
                h.put(x, 0, z, "cobble")
                if m == R:
                    h.put(x, 7, z, wall)
                    if (x + z) % 2 == 0:
                        h.put(x, 8, z, wall)
    keep |= flight(h, -R + 3, 9, 1, "n", 6, "stone_bricks") | flight(h, R - 3, -9, 1, "s", 6, "stone_bricks")
    c = R - 1
    for sx in (-1, 1):                                      # the corner towers
        for sz in (-1, 1):
            cx, cz = sx * c, sz * c
            if towers_round:
                round_tower(h, cx, cz, 4, 15, wall, floors=(6, 12), cone=cones, bands=(11,))
            else:
                h.box(cx - 4, cx + 4, 0, 15, cz - 4, cz + 4, AIR), shell(h, cx - 4, cx + 4, cz - 4, cz + 4, 0, 15, wall)
                for y in (0, 6, 12):
                    h.box(cx - 3, cx + 3, y, y, cz - 3, cz + 3, "cobble" if y == 0 else "spruce_planks")
                for x in range(cx - 4, cx + 5):
                    for z in range(cz - 4, cz + 5):
                        if max(abs(x - cx), abs(z - cz)) == 4 and (x + z) % 2 == 0:
                            h.put(x, 16, z, wall)
            for y in (1, 2):                                # in from the court, and from both walks
                h.put(cx - sx * 2, y, cz - sz * 3, AIR), h.put(cx - sx * 2, y, cz - sz * 4, AIR), h.put(cx - sx * 2, y, cz - sz * 5, AIR)
            for y in (7, 8):
                h.put(cx, y, cz - sz * 4, AIR), h.put(cx - sx * 4, y, cz, AIR)
            for y in (3, 9, 14):
                h.put(cx, y, cz + sz * 4, AIR)
            keep |= ladder(h, cx + sx * 3, cz, 1, 12, "e" if sx > 0 else "w")
    h.chest(c, 13, -c + 1, "tower"), h.chest(-c, 13, -c + 1, "tower"), h.chest(-c, 1, c + 2, "camp"), h.chest(c, 1, -c - 2, "farm")
    # the gatehouse
    h.box(-6, 6, 0, 11, 15, 21, wall), h.box(-6, 6, 12, 16, 15, 21, AIR)
    h.box(-1, 1, 1, 4, 15, 22, AIR), h.box(-1, 1, 0, 0, 15, 22, "gravel")
    h.box(-5, 5, 7, 10, 16, 20, AIR), h.box(-5, 5, 6, 6, 16, 20, "spruce_planks")
    for s in (-1, 1):
        h.box(s * 3, s * 5, 1, 4, 16, 20, AIR), way(h, s * 2, 1, 18), way(h, s * 6, 7, 19)
        h.put(s * 4, 3, 21, AIR), h.put(s * 3, 9, 21, AIR)
        h.box(s * 7, s * 7, 7, 8, 18, 19, AIR)
    h.box(-1, 1, 4, 4, 20, 20, "iron_bars"), h.put(0, 9, 21, AIR)
    for x in range(-6, 7):
        for z in range(15, 22):
            if (x in (-6, 6) or z in (15, 21)) and (x + z) % 2 == 0:
                h.put(x, 12, z, wall)
    keep |= ladder(h, 4, 16, 7, 11, "n")
    h.chest(-5, 1, 20, "tower"), h.put(5, 1, 20, "bench"), h.put(5, 1, 16, "bones"), h.chest(-5, 7, 16, "camp"), h.put(-2, 7, 18, "table")
    # the keep: the great hall, the lord's floor, the armoury, and the roof
    h.box(-9, 9, 0, top, -16, -4, AIR), shell(h, -9, 9, -16, -4, 0, min(top, 19), wall)
    floors = [y for y in (7, 13, 19) if y <= top]
    h.box(-8, 8, 0, 0, -15, -5, "stone_bricks")
    for y in floors:
        h.box(-8, 8, y, y, -15, -5, "spruce_planks")
    for x in range(-9, 10):
        for z in range(-16, -3):
            if (x in (-9, 9) or z in (-16, -4)) and (x + z) % 2 == 0:
                h.put(x, 21, z, wall)
            if x in (-9, 9) or z in (-16, -4):
                h.put(x, 20, z, wall)
                if x in (-9, 9) and z in (-16, -4):
                    h.box(x, x, 0, 23, z, z, "chiseled")
    for x in (-6, -3, 0, 3, 6):                             # tall windows in the hall, small ones above
        for y in (3, 4, 5, 9, 10, 15, 16):
            h.put(x, y, -16, "stained" if y < 6 else "glass")
            if x or y > 6:
                h.put(x, y, -4, "stained" if y < 6 else "glass")
    for z in (-13, -10, -7):
        for y in (4, 5, 9, 10, 15):
            h.put(-9, y, z, "glass"), h.put(9, y, z, "glass")
    h.box(-1, 1, 1, 3, -4, -4, AIR), h.box(-2, 2, 0, 0, -3, -3, "stone_bricks")
    for x in (-4, 4):
        for z in (-12, -8):
            h.box(x, x, 1, 6, z, z, "chiseled")
    h.box(-2, 2, 1, 1, -15, -14, "stone_bricks"), h.put(0, 2, -15, stair("stone_bricks", "n")), h.box(-1, 1, 3, 5, -15, -15, "red_cloth"), h.put(0, 3, -15, AIR)
    h.box(0, 0, 1, 1, -13, -5, "red_carpet")
    table(h, -3, -2, -10, 1), table(h, 2, 3, -10, 1), h.chest(-2, 2, -15, "noble")
    keep |= flight(h, 8, -6, 1, "n", 7, "stone_bricks")
    if 7 in floors:
        h.box(4, 4, 8, 12, -15, -5, "oak_planks"), h.box(-8, 3, 8, 12, -10, -10, "oak_planks"), way(h, 4, 8, -13), way(h, 4, 8, -6), way(h, -2, 8, -10)
        for z in (-15, -14, -12, -11):
            h.box(-8, -8, 8, 10, z, z, "books")
        h.box(-6, 0, 8, 10, -15, -15, "books"), h.put(-3, 8, -12, "lectern"), h.chest(2, 8, -15, "study")
        h.bed(-8, 8, -6, "n"), h.bed(-7, 8, -6, "n"), h.box(-5, -3, 8, 8, -8, -7, "red_carpet"), h.chest(-8, 8, -9, "noble"), hearth(h, 1, -9, 8, 22, "s"), h.put(-5, 8, -5, "table")
    if 13 in floors:
        keep |= flight(h, 6, -12, 8, "s", 6, "stone_bricks")
        h.box(4, 4, 14, 18, -15, -5, wall), way(h, 4, 14, -6), way(h, 4, 14, -14)
        for x in (-8, -5, -2):
            h.put(x, 14, -15, "crafting_table" if x == -5 else "shelf"), h.bed(x, 14, -6, "n")
        h.chest(3, 14, -15, "armoury"), h.chest(-8, 14, -12, "tower"), h.put(0, 14, -10, "table")
    if 19 in floors:
        keep |= flight(h, 8, -7, 14, "n", 6, "stone_bricks")
        h.chest(-7, 20, -14, "tower")
    # the dungeon under the hall
    vault(h, -9, 9, -16, -4, -7, -1)
    keep |= flight(h, -8, -14, -6, "s", 7, "cobble")
    for z in (-12, -8):
        h.box(3, 8, -6, -2, z, z, "stone_bricks")
    for z in range(-15, -4):
        if z not in (-12, -8):
            h.box(3, 3, -6, -2, z, z, "iron_bars")
    for z in (-14, -10, -6):
        way(h, 3, -6, z)
        h.put(8, -6, z, "bones"), h.put(7, -6, z + 1, "skull"), h.put(8, -4, z - 1, "chain")
    h.chest(8, -6, -11, "home"), h.put(-3, -6, -15, "urn"), h.put(0, -6, -6, "table"), h.chest(-4, -6, -5, "tower")
    for x, z in ((-3, -12), (-3, -8)):
        h.box(x, x, -6, -2, z, z, "stone_bricks")
    vault(h, -5, 5, -23, -17, -7, -1)                       # the treasury: behind the odd stones in the north wall
    h.box(0, 0, -6, -5, -17, -17, AIR), h.box(0, 0, -6, -5, -16, -16, "mossy")
    secret(h, (-4, -6, -20), (0, -6, -22), (4, -6, -20))
    for x, z in ((-3, -22), (3, -22), (-4, -18), (2, -21)):
        h.put(x, -6, z, "gold")
    h.put(4, -6, -18, "skull")
    # in the court: the barracks, the stable, the well
    h.room(-14, -7, 3, 11, 1, 3, "spruce_planks", "oak_log", floor="oak_planks")
    h.gable(-14, -7, 3, 11, 4, "z", "spruce_planks", "oak_planks", "spruce_planks")
    way(h, -7, 1, 7), holes_in(h, [(-14, 2, 5), (-14, 2, 9), (-7, 2, 5), (-7, 2, 9)])
    h.bed(-13, 1, 5, "n"), h.bed(-13, 1, 9, "n"), h.bed(-11, 1, 5, "n"), h.chest(-9, 1, 4, "camp"), h.put(-9, 1, 10, "table"), h.put(-10, 1, 10, "bench")
    h.box(11, 16, 0, 0, 3, 11, "dirt"), h.box(11, 16, 4, 4, 3, 11, "spruce_planks_slab")
    for z in (3, 7, 11):
        h.box(11, 11, 1, 3, z, z, "oak_log"), h.box(16, 16, 1, 3, z, z, "oak_log"), h.put(14, 1, z, "stone_brick_wall"), h.put(15, 1, z, "stone_brick_wall")
    h.put(15, 1, 5, "hay"), h.put(15, 1, 9, "hay"), h.put(15, 2, 9, "hay"), h.chest(15, 1, 4, "farm")
    for x in range(4, 7):
        for z in range(0, 3):
            h.put(x, 0, z, "cobble"), h.put(x, 1, z, "stone_bricks" if (x, z) != (5, 1) else "water")
    h.box(4, 4, 2, 3, 1, 1, "oak_log"), h.box(6, 6, 2, 3, 1, 1, "oak_log"), h.box(4, 6, 4, 4, 1, 1, "oak_planks_slab")
    keep |= {p for p in h.c if 4 <= p[0] <= 6 and 0 <= p[2] <= 2 and p[1] <= 1}
    keep |= lair(h, 0, 1, 12) | lair(h, 0, 1, -7) | lair(h, -2, -6, -10) | lair(h, -9, 1, 7) | lair(h, 0, 7, 18)
    if 7 in floors:
        keep |= lair(h, 2, 8, -6)
    return h, keep


def castle_whole():
    h, keep = castle_plan("castle_0", "stone_bricks", True, "tiles", 19)
    return decay(h, 3201, 34, age=.14, keep=keep, rad=(1.2, 3.4), loose=.04, floors=(6, 7, 12, 13, 19))


def castle_fallen():  # the same plan the other way round, in granite, long fallen
    h, keep = castle_plan("castle_1", "gblock", False, None, 13)
    dungeon = {p for p in h.c if p[1] <= 0}
    crumble(h, 3300, 2, 17, 9, keep | dungeon | set(h.contents))
    return mirror(decay(h, 3301, 45, age=.35, keep={p for p in keep if p[1] <= 9} | dungeon, rad=(1.5, 4), loose=.12, floors=(6, 7)))


def castle_round():
    """The round castle: a ring wall and one great tower of five floors under a pointed roof."""
    h = Big("castle_2")
    keep = set()
    path = {(x, z) for x in (-1, 0, 1) for z in range(5, 20)}
    ring = lambda x, z: (x * x + z * z) ** .5
    r = random.Random(3400)
    for x in range(-19, 20):
        for z in range(-19, 20):
            d = ring(x, z)
            if d < 15:
                h.put(x, 0, z, "gravel" if (x, z) in path else r.choice(("grass",) * 8 + ("dirt", "moss")))
                h.box(x, x, 1, 16, z, z, AIR)
            elif d < 18.4:
                h.box(x, x, 0, 6, z, z, "cobble"), h.box(x, x, 7, 16, z, z, AIR)
                if d >= 17.4:
                    h.put(x, 7, z, "cobble")
                    if (x + z) % 2 == 0:
                        h.put(x, 8, z, "cobble")
    keep |= flight(h, 12, 5, 1, "n", 6, "cobble")
    h.box(13, 15, 1, 6, -1, 0, "cobble"), h.box(12, 12, 1, 6, -1, -1, "cobble")
    # the gate
    h.box(-4, 4, 0, 10, 13, 19, "stone_bricks"), h.box(-3, 3, 7, 9, 14, 18, AIR), h.box(-3, 3, 6, 6, 14, 18, "spruce_planks")
    h.box(-1, 1, 1, 4, 13, 20, AIR), h.box(-1, 1, 0, 0, 13, 20, "gravel"), h.box(-1, 1, 4, 4, 18, 18, "iron_bars")
    for s in (-1, 1):
        way(h, s * 4, 7, 16), h.box(s * 5, s * 5, 7, 8, 15, 17, AIR), h.put(s * 2, 8, 19, AIR)
    for x in range(-4, 5):
        for z in range(13, 20):
            if (abs(x) == 4 or z in (13, 19)) and (x + z) % 2 == 0:
                h.put(x, 11, z, "stone_bricks")
    h.chest(-3, 7, 14, "tower"), h.put(3, 7, 14, "table")
    # the great tower, its middle at (0, -3)
    cz = -3
    round_tower(h, 0, cz, 7, 23, "stone_bricks", floors=(6, 12, 18), cone="tiles", bands=(6, 12, 18))
    h.box(-1, 1, 1, 3, cz + 6, cz + 8, AIR), h.box(-1, 1, 0, 0, cz + 6, cz + 8, "stone_bricks")
    for y in (8, 14, 20):
        for yy in (y, y + 1):
            holes_in(h, [(0, yy, cz + 7), (0, yy, cz - 7), (7, yy, cz), (-7, yy, cz)])
    keep |= flight(h, -3, cz - 4, 1, "e", 6, "oak_planks") | flight(h, 3, cz + 4, 7, "w", 6, "oak_planks") | flight(h, -3, cz - 4, 13, "e", 6, "oak_planks")
    table(h, -3, 0, cz, 1), h.chest(-5, 1, cz - 1, "home"), h.put(5, 1, cz, "furnace"), h.put(5, 1, cz + 1, "crafting_table"), h.put(5, 1, cz - 1, "pot")
    h.bed(-5, 7, cz + 1, "n"), h.bed(-4, 7, cz + 1, "n"), h.chest(5, 7, cz + 1, "noble"), h.box(-1, 2, 7, 7, cz - 1, cz + 1, "red_carpet"), h.put(5, 7, cz - 1, "shelf")
    for x, z in ((-5, -1), (-5, 0), (-5, 1), (5, -1), (5, 1)):
        h.box(x, x, 13, 15, cz + z, cz + z, "books")
    h.put(0, 13, cz, "lectern"), h.chest(5, 13, cz + 2, "study"), h.chest(-4, 19, cz + 2, "armoury"), h.put(4, 19, cz + 2, "bones"), h.put(0, 19, cz, "table")
    # below: the prison, and the treasury behind it
    vault(h, -5, 5, cz - 5, cz + 5, -7, -1)
    keep |= flight(h, 3, cz + 4, -6, "w", 7, "cobble")
    h.box(-4, 4, -6, -2, cz - 1, cz - 1, "iron_bars"), h.box(0, 0, -6, -2, cz - 4, cz - 1, "stone_bricks")
    for x in (-2, 2):
        way(h, x, -6, cz - 1), h.put(x * 2, -6, cz - 4, "bones"), h.put(x, -6, cz - 4, "skull")
    h.chest(4, -6, cz - 3, "tower"), h.put(-4, -6, cz + 1, "urn")
    vault(h, 5, 12, cz - 3, cz + 3, -7, -1)
    h.box(5, 5, -6, -5, cz + 1, cz + 1, "mossy")
    secret(h, (11, -6, cz - 1), (11, -6, cz + 1)), h.put(9, -6, cz - 2, "gold"), h.put(9, -6, cz + 2, "gold"), h.put(7, -6, cz - 2, "bones")
    # the smithy and the well in the court
    h.box(-13, -9, 0, 0, 2, 8, "cobble"), h.box(-13, -9, 4, 4, 2, 8, "spruce_planks_slab")
    for x, z in ((-13, 2), (-9, 2), (-13, 8), (-9, 8), (-9, 5)):
        h.box(x, x, 1, 3, z, z, "oak_log")
    h.put(-12, 1, 3, "furnace"), h.put(-11, 1, 3, "furnace"), h.put(-11, 1, 6, "stone_slab"), h.put(-12, 1, 7, "crafting_table"), h.chest(-12, 1, 5, "armoury")
    for x in range(6, 9):
        for z in range(7, 10):
            h.put(x, 0, z, "cobble"), h.put(x, 1, z, "stone_bricks" if (x, z) != (7, 8) else "water")
    keep |= {p for p in h.c if 6 <= p[0] <= 8 and 7 <= p[2] <= 9 and p[1] <= 1}
    keep |= lair(h, 3, 1, 9) | lair(h, 2, 1, cz + 1) | lair(h, 1, 13, cz + 2) | lair(h, 0, -6, cz + 1)
    return decay(h, 3401, 24, age=.3, keep=keep, rad=(1.2, 3.6), loose=.05, floors=(6, 12, 18))


def abbey():
    """The abbey: a church with a bell tower and no roof, a cloister round a garden, a chapter house, and a crypt."""
    h = Big("abbey_0")
    keep = set()
    wall = "stone_bricks"
    nave, arms = (-6, 6, -20, 14), (-12, 12, -13, -5)
    for x0, x1, z0, z1 in (nave, arms):
        h.box(x0, x1, 0, 0, z0, z1, "cobble")
        h.box(x0, x1, 1, 11, z0, z1, AIR)
    for x0, x1, z0, z1 in (nave, arms):
        for x in range(x0, x1 + 1):
            for z in range(z0, z1 + 1):
                inner = any(a < x < b and c < z < d for a, b, c, d in (nave, arms))
                if (x in (x0, x1) or z in (z0, z1)) and not inner:
                    h.box(x, x, 1, 11, z, z, wall)
                    i = (z - z0 if x in (x0, x1) else x - x0) % 4
                    if i == 2 and not (x in (x0, x1) and z in (z0, z1)):
                        h.box(x, x, 4, 9, z, z, "stained" if (x * 7 + z * 3) % 5 == 0 else AIR)
    for z in range(-20, 14, 4):                             # buttresses
        for s in (-1, 1):
            if not -14 <= z <= -4:
                h.box(s * 7, s * 7, 0, 7, z, z, wall), h.put(s * 7, 8, z, stair("stone_bricks", "w" if s > 0 else "e"))
    roof(h, (nave + ("z",), arms + ("x",)), 12, "tiles", "stone_bricks", wall)
    for z in range(-1, 13, 4):
        for x in (-3, 3):
            h.box(x, x, 1, 11, z, z, "chiseled")
    for z in range(1, 12, 2):
        for x in (-5, -2, -1, 1, 2, 5):
            h.put(x, 1, z, stair("spruce_planks", "s"))
    h.box(-3, 3, 1, 1, -19, -16, wall), h.box(-1, 1, 2, 2, -18, -18, "stone_slab"), h.put(-3, 2, -19, "candle"), h.put(3, 2, -19, "candle")
    h.box(-1, 1, 1, 1, -15, -15, stair("stone_bricks", "n"))
    h.chest(-11, 1, -9, "church"), h.put(-2, 1, -14, "lectern")
    # the bell tower over the door
    h.box(-4, 4, 0, 24, 14, 21, AIR), shell(h, -4, 4, 14, 21, 0, 24, wall), h.box(-3, 3, 0, 0, 15, 20, "cobble")
    for y in (10, 18):
        h.box(-3, 3, y, y, 15, 20, "spruce_planks")
    h.box(-1, 1, 1, 4, 21, 21, AIR), h.box(-1, 1, 1, 4, 14, 14, AIR)
    for y in (13, 14, 15, 20, 21, 22):
        holes_in(h, [(-1, y, 21), (1, y, 21), (-4, y, 17), (-4, y, 19), (4, y, 17), (4, y, 19)])
    for x in range(-4, 5):
        for z in range(14, 22):
            if (abs(x) == 4 or z in (14, 21)) and (x + z) % 2 == 0:
                h.put(x, 25, z, wall)
    keep |= ladder(h, 3, 15, 1, 18, "e")
    h.chest(-3, 11, 15, "home"), h.chest(-3, 19, 20, "church"), h.put(0, 23, 17, "chain"), h.put(0, 22, 17, "chain"), h.box(-3, 3, 24, 24, 17, 17, "oak_log")
    # the cloister: a covered walk round a garden
    x0, x1, z0, z1 = 6, 25, -3, 14
    yard(h, x0 + 1, x1, z0, z1, 9, 3500)
    h.box(x0 + 1, x1, 0, 0, z0, z1, "cobble"), shell(h, x0 + 1, x1, z0, z1, 1, 4, wall)
    h.box(x0 + 1, x0 + 1, 1, 9, z0 + 1, z1 - 1, AIR)
    r = random.Random(3501)
    for x in range(x0 + 1, x1):
        for z in range(z0 + 1, z1):
            m = min(x - x0 - 1, x1 - x - 1, z - z0 - 1, z1 - z - 1)
            if m <= 3:
                h.put(x, 5, z, "tiles_slab")
            if m == 3:
                pillar = (x + z) % 3 == 0 or (x in (x0 + 4, x1 - 4) and z in (z0 + 4, z1 - 4))
                h.box(x, x, 1, 3, z, z, "stone_brick_wall" if pillar else AIR), h.put(x, 4, z, wall)
            if m > 3:
                h.put(x, 0, z, r.choice(("grass", "grass", "moss", "dirt")))
    for x in (15, 16, 17):
        for z in (5, 6, 7):
            h.put(x, 0, z, "cobble"), h.put(x, 1, z, wall if (x, z) != (16, 6) else "water")
    keep |= {p for p in h.c if 15 <= p[0] <= 17 and 5 <= p[2] <= 7 and p[1] <= 1}
    way(h, 6, 1, 4, 3), way(h, 6, 1, 5, 3), way(h, 25, 1, 5, 3), h.put(26, 0, 5, "gravel"), way(h, 26, 1, 5, 3)
    # the chapter house, with the beds of the monks
    h.room(8, 25, -13, -3, 1, 4, wall, "chiseled", floor="spruce_planks")
    for x in (11, 15, 19, 23):
        h.box(x, x, 2, 3, -13, -13, AIR)
    way(h, 16, 1, -3, 3)
    roof(h, ((13, 25, -13, -3, "x"),), 5, "tiles", "stone_bricks", wall)
    h.box(12, 12, 1, 4, -12, -4, wall), way(h, 12, 1, -8), way(h, 13, 1, -8)
    h.box(13, 13, 1, 4, -12, -4, wall), way(h, 13, 1, -8)
    for x in (15, 17, 19, 21, 23):
        h.bed(x, 1, -11, "n")
    h.chest(24, 1, -5, "study"), h.chest(24, 1, -12, "home"), h.box(20, 23, 1, 3, -4, -4, "books"), h.put(19, 1, -5, "lectern")
    # the crypt under the choir
    vault(h, -6, 6, -20, -8, -7, -1)
    keep |= flight(h, 5, -18, -6, "s", 7, "cobble")
    for z in (-17, -14, -11):
        h.put(-4, -6, z, "tomb"), h.put(-2, -6, z, "tomb"), h.put(1, -6, z, "tomb")
    h.put(-5, -6, -19, "urn"), h.put(-3, -6, -19, "urn"), h.put(-5, -6, -9, "bones"), h.put(0, -6, -9, "skull"), h.chest(0, -6, -19, "church"), h.put(-5, -5, -12, "candle")
    vault(h, -12, -6, -17, -11, -7, -1)
    h.box(-6, -6, -6, -5, -14, -14, "mossy")
    secret(h, (-11, -6, -15), (-11, -6, -13)), h.put(-9, -6, -12, "gold"), h.put(-8, -6, -16, "skull")
    for x in (-11, -9):                                     # the graves on the other side
        for z in (0, 3, 6, 9):
            h.put(x, 0, z, "moss"), h.put(x, 0, z + 1, "dirt"), h.put(x, 1, z, "stone_brick_wall"), h.put(x, 1, z + 1, AIR), h.put(x, 2, z, AIR)
    low = {p for p in h.c if p[1] <= 0}
    keep |= lair(h, 0, 1, 3) | lair(h, 0, -6, -13) | lair(h, 16, 1, 3) | lair(h, 18, 1, -8)
    tower = {p for p in h.c if 14 <= p[2] <= 21 and abs(p[0]) <= 4}
    for p, b in h.c.items():                                # the roof of the church is gone, its gables stand
        if p[1] >= 11 and p not in tower and p[2] < 14 and "tiles" in b:
            h.c[p] = AIR
    crumble(h, 3502, 2, 19, 8, keep | low | tower | set(h.contents))
    return decay(h, 3503, 30, age=.35, keep=keep | low, rad=(1.4, 3.4), loose=.1, floors=(10, 18))


def all_big():
    return [mansion_u(), mansion_tall(), castle_whole(), castle_fallen(), castle_round(), abbey()]
