#!/usr/bin/env python3
"""Draws the houses of the villages and writes src/houses.lua. Run after editing a house: python3 tools/houses.py
x across the front, y up (0 = the floor, in place of the top block of the land), z towards the street: the front is the last row.
A block is written `name` (base), `v:name` (Nordic Villages) or one of FANCY: a block of another addon and what stands there without it.
old_houses.json has the houses drawn by hand before 0.7.0; patch_old() furnishes them."""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
BB, NF, NS, ND, NL, NB = ("nordic_%s:" % n for n in ("building_blocks", "farming", "smithing", "ruins", "logistics", "biomes"))
V = "nordic_villages:"
AIR = "."
FANCY = {  # short name: (block of another addon, ..., without them). Materials take _slab and _stair too.
    "tiles": (BB + "slate_tiles", "base:slate"), "cobble": (BB + "cobblestone", "base:stone"), "mossy": (BB + "mossy_cobblestone", "base:moss"),
    "birch_wall": (NB + "birch_log", "base:birch_log"), "juniper": (NB + "juniper_planks", "base:pine_planks"),
    "door": (BB + "door_oak", AIR), "door_u": (BB + "door_oak_unlc", AIR), "gate": (BB + "gate_oak", AIR),
    "books": (BB + "bookshelf", V + "shelf"), "candle": (BB + "candle", V + "lantern"), "lectern": (BB + "lectern", "base:crafting_table"),
    "hay": (BB + "hay_bale", V + "grain_sack"), "spinning": (BB + "spinning_wheel", V + "loom"), "stonecutter": (BB + "stonecutter_bench", "base:crafting_table"),
    "chain": (BB + "chain", V + "post"), "wax": (NF + "beeswax_candle", V + "lantern"),
    "quern": (NF + "quern", "base:crafting_table"), "kitchen": (NF + "kitchen", "base:furnace"), "smoker": (NF + "smokehouse", "base:furnace"), "hive": (NF + "beehive", V + "barrel"),
    "potato": (NF + "potato_3", "base:wheat_3"), "carrot": (NF + "carrot_3", "base:wheat_2"), "cabbage": (NF + "cabbage_3", "base:berry_bush_ripe"), "flax": (NF + "flax_3", "base:wheat_3"), "barley": (NF + "barley_3", "base:wheat_3"),
    "anvil": (NS + "tool_bench", "base:stone_slab"), "forge": (NS + "armor_bench", "base:furnace"), "grindstone": (NS + "repair_bench", "base:crafting_table"),
    "pot": (ND + "cauldron", V + "barrel"), "fire": (ND + "fire_pit", "base:furnace"), "fur": (ND + "fur_bed", V + "rug"), "meat": (ND + "hanging_meat", V + "hanging_lantern"), "web": (ND + "cobweb", AIR), "rubble": (ND + "rubble", "base:pebbles"), "bowl": (ND + "fire_bowl", V + "lantern"),
    "crate": (NL + "crate", V + "barrel"),
    **{"wool_" + c: (BB + "wool_" + c, V + ("red" if c == "red" else "cream") + "_awning_cloth") for c in ("red", "blue", "white", "yellow", "green")},
    **{"carpet_" + c: (BB + "carpet_" + c, V + "rug") for c in ("red", "blue", "green", "brown")},
}


def names(b):
    """The block ids of a short name, best first."""
    if b == AIR:
        return (AIR,)
    for cut in ("_slab", "_stair"):
        if cut in b and b.split(cut)[0] in FANCY:
            k = b.index(cut)
            return tuple(n + b[k:] for n in FANCY[b[:k]])
    if b in FANCY:
        return FANCY[b]
    return (b if ":" in b and not b.startswith("v:") else V + b[2:] if b.startswith("v:") else "base:" + b,)


def stair(b, d, top=False):
    return b + "_stair" + ("_top_" + d if top else "" if d == "n" else "_" + d)


def turned(b, d):  # a block with `rotates`: written towards the south
    return b + ("" if d == "s" else "_r" + d)


class House:
    def __init__(self, hid, turn=True):
        self.id, self.c, self.contents, self.markers, self.turn, self.needs = hid, {}, {}, [], turn, None

    def put(self, x, y, z, b):
        self.c[(x, y, z)] = b

    def box(self, x0, x1, y0, y1, z0, z1, b):
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    self.c[(x, y, z)] = b

    def soft(self, x, y, z, b):
        self.c.setdefault((x, y, z), b)

    def room(self, x0, x1, z0, z1, y, h, wall, corner, floor="spruce_planks", base="cobble"):
        """Walls with corner posts around air; the floor lies at y - 1."""
        self.box(x0, x1, y - 1, y - 1, z0, z1, base)
        self.box(x0 + 1, x1 - 1, y - 1, y - 1, z0 + 1, z1 - 1, floor)
        self.box(x0, x1, y, y + h - 1, z0, z1, wall)
        self.box(x0 + 1, x1 - 1, y, y + h - 1, z0 + 1, z1 - 1, AIR)
        for x in (x0, x1):
            for z in (z0, z1):
                self.box(x, x, y, y + h - 1, z, z, corner)

    def gable(self, x0, x1, z0, z1, y, axis, roof, trim, fill, over=1, heads=False, end=1):
        """A saddle roof on walls whose top is y - 1; the ridge runs along `axis`. Air under it."""
        w0, w1, l0, l1 = (x0, x1, z0, z1) if axis == "z" else (z0, z1, x0, x1)
        up, dn = ("e", "w") if axis == "z" else ("s", "n")

        def p(w, yy, l, b):
            self.put(*((w, yy, l) if axis == "z" else (l, yy, w)), b)
        a, b, yy = w0 - over, w1 + over, y - over
        while a <= b:
            for l in range(l0 - end, l1 + end + 1):
                m = trim if l in (l0 - end, l1 + end) else roof
                if a == b:
                    p(a, yy, l, m + "_slab")
                else:
                    p(a, yy, l, stair(m, up))
                    p(b, yy, l, stair(m, dn))
                if yy >= y:
                    for w in range(a + 1, b):
                        if l0 < l < l1:
                            p(w, yy, l, AIR)
                        elif l in (l0, l1):
                            p(w, yy, l, fill)
            a, b, yy = a + 1, b - 1, yy + 1
        if heads:  # dragon heads on the ends of the ridge
            m = (w0 + w1) // 2
            for l, s in ((l0 - end, -1), (l1 + end, 1)):
                p(m, yy - 1, l, trim)
                p(m, yy, l, trim)
                p(m, yy, l + s, trim + "_slab_top")
                p(m, yy + 1, l + s, trim + "_slab")
        return yy

    def window(self, x, y, z, side, b="v:window"):
        self.put(x, y, z, turned(b, side))

    def door(self, x, y, z):
        self.put(x, y, z, "door")
        self.put(x, y + 1, z, "door_u")

    def bed(self, x, y, z, d):
        """The foot at x, z and the head towards d."""
        dx, dz = {"n": (0, -1), "s": (0, 1), "e": (1, 0), "w": (-1, 0)}[d]
        self.put(x, y, z, "bed" if d == "n" else "bed_f" + d)
        self.put(x + dx, y, z + dz, "bed_h" + d)

    def chest(self, x, y, z, table):
        self.put(x, y, z, "chest")
        self.contents[(x, y, z)] = table

    def lives(self, who, bed, stand, work=None):
        """One who lives here: the foot of the bed, the free cell beside it, and the cell they work around (without: in the village)."""
        n = "%s_%d" % (who, len([m for m in self.markers if m[0] == "home"]))
        self.markers += [("home", n, stand), ("bed", n, bed)] + ([("work", n, work)] if work else [])

    def lua(self):
        c = self.c
        xs, ys, zs = zip(*c)
        x0, x1, y1, z0, z1 = min(xs), max(xs), max(ys), min(zs), max(zs)
        assert min(ys) == 0 and x1 - x0 < 64 and z1 - z0 < 64, self.id
        ax = self.ax if hasattr(self, "ax") else (x0 + x1) // 2
        az = self.az if hasattr(self, "az") else (z0 + z1) // 2
        chars = iter("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&*+,-/:;<=>?@^_|~")
        keys = {AIR: AIR}
        rows = ["{%s}" % ",".join('"%s"' % "".join(keys.setdefault(c[(x, y, z)], None) or keys.__setitem__(c[(x, y, z)], next(chars)) or keys[c[(x, y, z)]]
                if (x, y, z) in c else " " for x in range(x0, x1 + 1)) for z in range(z0, z1 + 1)) for y in range(y1 + 1)]
        for at in self.contents:
            assert c[at] == "chest", (self.id, at, c.get(at))
        for kind, n, (x, y, z) in self.markers:  # a place to stand: a floor below, nothing in the way
            if kind != "bed":
                assert c.get((x, y, z)) == AIR and c.get((x, y + 1, z), AIR) == AIR and c.get((x, y - 1, z), "land") != AIR, (self.id, n, (x, y, z), c.get((x, y, z)))
            else:
                assert c[(x, y, z)].startswith(("bed", "fur")), (self.id, n)
        at = lambda p: "{%d,%d,%d}" % (p[0] - x0, p[1], p[2] - z0)
        out = ["  { id = %s, anchor = {%d,1,%d}, turn = %s,%s" % (json.dumps(self.id), ax - x0, az - z0, str(self.turn).lower(), " needs = %s," % json.dumps(self.needs) if self.needs else "")]
        north = self.id == "timber_house"  # its front is the first row
        front, back = (az - z0, z1 - az) if north else (z1 - az, az - z0)
        out.append("    front = %d, back = %d, side = %d,%s" % (front, back, max(ax - x0, x1 - ax), " north = true," if north else ""))
        out.append("    palette = { %s }," % ", ".join("[%s]=%s" % (json.dumps(k), json.dumps("|".join(names(b)))) for b, k in keys.items() if b != AIR))
        out.append("    layers = {\n      %s }," % ",\n      ".join(rows))
        out.append("    contents = { %s }," % ", ".join("{ at = %s, table = %s }" % (at(p), json.dumps(V + t)) for p, t in self.contents.items()))
        head = lambda p: (c[p].split("_f") + ["n"])[1] if c[p].startswith("bed") else "n"  # where the pillow is
        out.append("    markers = { %s } }," % ", ".join("{ type = %s, name = %s, at = %s%s }" % (json.dumps(k), json.dumps(n), at(p), ', dir = "%s"' % head(p) if k == "bed" else "")
                                                          for k, n, p in self.markers))
        return "\n".join(out)


# --- the new houses ---------------------------------------------------------------------------------------------------------------

def yard(h, x0, x1, z0, z1, b="grass"):
    for x in range(x0, x1 + 1):
        for z in range(z0, z1 + 1):
            h.soft(x, 0, z, b)
            for y in range(1, 4):
                h.soft(x, y, z, AIR)


def path(h, x, z0, z1, half=1):
    for z in range(z0, z1 + 1):
        for i in range(-half, half + 1):
            h.put(x + i, 0, z, "gravel")


def chieftain_hall():  # the big red hall with dragon heads
    h = House("chieftain_hall")
    h.box(-6, 6, 0, 0, 0, 17, "stone_bricks")
    h.room(-6, 6, 0, 16, 1, 5, "v:red_boards", "oak_log")
    h.box(-6, 6, 5, 5, 0, 0, "oak_planks"), h.box(-6, 6, 5, 5, 16, 16, "oak_planks")
    for z in (4, 8, 12):  # posts and tie beams
        for x in (-6, 6):
            h.box(x, x, 1, 5, z, z, "oak_log")
        h.box(-5, 5, 5, 5, z, z, "oak_planks")
        h.put(-2, 4, z, "v:hanging_lantern"), h.put(2, 4, z, "v:hanging_lantern")
    top = h.gable(-6, 6, 0, 16, 6, "z", "tiles", "oak_planks", "v:red_boards", heads=True)
    for z in (2, 6, 10, 14):
        for y in (2, 3):
            h.window(-6, y, z, "w"), h.window(6, y, z, "e")
    for x in (-4, 4):
        h.window(x, 2, 16, "s"), h.window(x, 3, 16, "s")
    for x in (-1, 0, 1):
        h.window(x, 8, 16, "s"), h.window(x, 8, 0, "n")
    h.box(-1, 1, 1, 3, 16, 16, "oak_log"), h.door(0, 1, 16)
    # the porch
    h.box(-3, 3, 0, 0, 17, 19, "stone_bricks")
    for x in (-3, 3):
        h.box(x, x, 1, 3, 19, 19, "oak_log"), h.put(x, 1, 18, "v:fence")
    h.box(-2, 2, 1, 5, 17, 19, AIR)
    for i, y in ((3, 4), (2, 5), (1, 6)):
        for z in (17, 18, 19, 20):
            m = "oak_planks" if z == 20 else "tiles"
            h.put(-i, y, z, stair(m, "e")), h.put(i, y, z, stair(m, "w"))
            h.box(-i + 1, i - 1, y, y, z, z, "oak_planks" if z == 19 else AIR)
    for z in (17, 18, 19, 20):
        h.put(0, 7, z, ("oak_planks" if z == 20 else "tiles") + "_slab")
    h.put(-2, 1, 19, "v:lantern"), h.put(2, 1, 19, "v:lantern")
    path(h, 0, 20, 21)
    # the hearth, the long tables and the high seat
    h.box(-1, 1, 0, 0, 7, 11, "cobble")
    for z in (8, 10):
        h.put(0, 1, z, "fire")
    for s in (-1, 1):
        for z in range(7, 14):
            h.put(s * 3, 1, z, "v:table")
            h.put(s * 4, 1, z, "v:stool")
        h.put(s * 3, 2, 9, "candle"), h.put(s * 3, 2, 12, "v:planter")
        h.put(s * 5, 2, 8, "books")
    h.box(-2, 2, 1, 1, 4, 4, "oak_planks_slab")
    h.put(0, 1, 4, stair("oak_planks", "n")), h.put(0, 2, 3, "wool_red"), h.put(0, 1, 3, "oak_planks"), h.put(0, 3, 3, "wool_red")
    h.box(-1, 1, 1, 1, 5, 6, "carpet_red")
    h.box(-5, -1, 1, 4, 3, 3, "oak_planks"), h.box(1, 5, 1, 4, 3, 3, "oak_planks"), h.box(0, 0, 4, 4, 3, 3, "oak_planks")
    h.box(4, 4, 1, 2, 3, 3, AIR)
    # the chamber behind it
    h.bed(-4, 1, 2, "n"), h.bed(-3, 1, 2, "n"), h.chest(0, 1, 1, "chief"), h.chest(1, 1, 1, "home")
    h.put(-1, 1, 1, "books"), h.put(2, 1, 1, "v:barrel"), h.put(2, 2, 1, "v:lantern"), h.put(0, 3, 1, "v:hanging_lantern")
    h.lives("chief", (-4, 1, 2), (-2, 1, 2), (0, 1, 13))
    h.box(3, 3, 1, 3, 1, 1, "v:shelf")
    for y in range(9, top + 2):  # the chimney
        for x, z in ((2, 5), (3, 5), (2, 6), (3, 6)):
            h.put(x, y, z, "cobble")
    h.az = 9
    return h


def stave_church():
    h = House("stave_church")
    t, r = "v:tarred_planks", "v:tarred_planks"
    h.box(-6, 6, 0, 0, 0, 16, "stone_bricks")
    h.room(-6, 6, 4, 16, 1, 3, t, "pine_log")        # the gallery around
    h.room(-3, 3, 7, 14, 1, 9, t, "pine_log")        # the nave
    for x in range(-5, 6):                          # open between the staves
        for z in range(5, 16):
            for y in range(1, 4):
                stave = (x in (-3, 0, 3) and z in (7, 14)) or (x in (-3, 3) and z in (7, 9, 12, 14))
                h.put(x, y, z, "pine_log" if stave and not (x == 0) else AIR)
            h.put(x, 0, z, "pine_planks")
    for i in range(3):                               # the lower roof, all around
        x0, x1, z0, z1, y = -7 + i, 7 - i, 3 + i, 17 - i, 3 + i
        for x in range(x0, x1 + 1):
            h.put(x, y, z0, stair("tiles", "s")), h.put(x, y, z1, stair("tiles", "n"))
        for z in range(z0, z1 + 1):
            h.put(x0, y, z, stair("tiles", "e")), h.put(x1, y, z, stair("tiles", "w"))
    h.box(-4, 4, 6, 6, 6, 14, "tiles"), h.box(-2, 2, 4, 9, 8, 13, AIR)
    for z in (9, 12):
        h.window(-3, 8, z, "w"), h.window(3, 8, z, "e")
    h.window(0, 8, 14, "s"), h.window(-1, 8, 14, "s"), h.window(1, 8, 14, "s")
    top = h.gable(-3, 3, 7, 14, 10, "z", "tiles", t, t, heads=True)
    # the turret
    h.box(-1, 1, top - 2, top + 1, 9, 11, t), h.box(0, 0, top - 2, top + 1, 10, 10, AIR)
    for x, z, d in ((0, 9, "n"), (0, 11, "s"), (-1, 10, "w"), (1, 10, "e")):
        h.window(x, top + 1, z, d)
    for i in range(2):
        y = top + 2 + i
        for x in range(-2 + i, 3 - i):
            h.put(x, y, 8 + i, stair("tiles", "s")), h.put(x, y, 12 - i, stair("tiles", "n"))
        for z in range(8 + i, 13 - i):
            h.put(-2 + i, y, z, stair("tiles", "e")), h.put(2 - i, y, z, stair("tiles", "w"))
    h.box(-1, 1, top + 2, top + 2, 9, 11, "tiles")
    h.box(0, 0, top + 3, top + 6, 10, 10, t), h.put(0, top + 7, 10, "v:post")
    # the chancel
    h.room(-3, 3, 0, 4, 1, 4, t, "pine_log", floor="pine_planks")
    h.gable(-3, 3, 0, 3, 5, "z", "tiles", t, t)
    h.put(-4, 4, 4, stair("tiles", "s")), h.put(4, 4, 4, stair("tiles", "s"))  # the lower roof again: the chancel gable left a hole
    h.box(-1, 1, 1, 3, 4, 4, AIR), h.box(-1, 1, 1, 3, 5, 5, AIR)
    h.window(-1, 3, 0, "n"), h.window(0, 3, 0, "n"), h.window(1, 3, 0, "n")
    h.box(-1, 1, 1, 1, 1, 1, "v:table"), h.put(-1, 2, 1, "candle"), h.put(1, 2, 1, "candle"), h.put(0, 2, 1, "v:planter")
    h.chest(2, 1, 1, "church"), h.put(-2, 1, 1, "books"), h.put(-2, 2, 1, "books"), h.put(2, 1, 3, "lectern")
    # pews, light and the warden's corner
    for z in (9, 11, 13):
        for x in (-2, 2):
            h.put(x, 1, z, stair("pine_planks", "s"))
        h.put(-1, 1, z, stair("pine_planks", "s")), h.put(1, 1, z, stair("pine_planks", "s"))
    for z in (8, 13):
        h.put(0, 9, z, "chain"), h.put(0, 8, z, "chain"), h.put(0, 7, z, "chain"), h.put(0, 6, z, "v:hanging_lantern")
    for x in (-5, 5):
        h.put(x, 4, 8, "v:hanging_lantern"), h.put(x, 4, 13, "v:hanging_lantern")
    h.bed(5, 1, 6, "n"), h.put(5, 1, 8, "books"), h.put(5, 2, 8, "wax"), h.chest(5, 1, 9, "home")
    h.put(-5, 1, 5, "v:barrel"), h.put(-5, 1, 15, "v:planter"), h.put(5, 1, 15, "v:planter"), h.put(-5, 2, 5, "v:lantern")
    h.lives("priest", (5, 1, 6), (4, 1, 6), (0, 1, 7))
    # the door and its little porch
    h.box(-2, 2, 1, 3, 16, 16, "pine_log"), h.box(0, 0, 1, 2, 16, 16, AIR), h.door(0, 1, 16)
    h.box(-2, 2, 0, 0, 17, 18, "stone_bricks"), h.box(-1, 1, 1, 3, 17, 18, AIR)
    for x in (-2, 2):
        h.box(x, x, 1, 3, 18, 18, "pine_log")
    for i, y in ((2, 4), (1, 5)):
        for z in (16, 17, 18, 19):
            h.put(-i, y, z, stair("tiles", "e")), h.put(i, y, z, stair("tiles", "w")), h.box(-i + 1, i - 1, y, y, z, z, t if z < 19 else AIR)
    h.put(-2, 4, 16, stair("tiles", "n")), h.put(2, 4, 16, stair("tiles", "n"))  # and where the porch roof meets it
    for z in (16, 17, 18, 19):
        h.put(0, 6, z, "tiles_slab")
    h.put(0, 5, 19, t), h.put(0, 7, 19, t + "_slab")
    path(h, 0, 19, 20)
    h.az = 9
    return h


def general_store():
    h = House("general_store")
    h.room(-5, 5, 0, 9, 1, 4, "v:ochre_boards", "oak_log")
    h.box(-5, 5, 5, 5, 0, 9, "oak_planks")
    h.room(-5, 5, 0, 9, 6, 3, "v:ochre_boards", "oak_log", floor="oak_planks", base="oak_planks")
    h.gable(-5, 5, 0, 9, 9, "z", "v:roof_tile", "spruce_planks", "v:ochre_boards")
    for x in (-3, -2, 2, 3):
        h.window(x, 2, 9, "s"), h.window(x, 3, 9, "s"), h.window(x, 7, 9, "s")
    for z in (2, 5):
        for y in (2, 7):
            h.window(-5, y, z, "w"), h.window(5, y, z, "e")
    h.door(0, 1, 9)
    for x in range(-4, 5):                           # awning over the shop front
        h.put(x, 4, 10, ("v:red" if x % 2 else "v:cream") + "_awning_cloth")
        h.put(x, 0, 10, "gravel"), h.box(x, x, 1, 3, 10, 10, AIR)
    h.put(-4, 1, 10, "v:barrel"), h.put(-3, 1, 10, "crate"), h.put(-3, 2, 10, "v:planter"), h.put(3, 1, 10, "v:grain_sack"), h.put(4, 1, 10, "v:barrel"), h.put(-1, 3, 10, "v:hanging_lantern"), h.put(2, 1, 10, "v:stool")
    path(h, 0, 10, 11)
    for x in (-3, -2, -1, 1, 2, 3):                 # the counter
        h.put(x, 1, 4, "v:table")
    h.put(-2, 2, 4, "candle"), h.put(2, 2, 4, "v:lantern")
    for x in range(-4, 2):
        h.put(x, 2, 1, "books" if x % 2 else "v:shelf"), h.put(x, 1, 1, "crate" if x % 3 == 0 else "v:barrel"), h.put(x, 3, 1, "v:shelf")
    for z in (6, 7):
        h.put(-4, 1, z, "crate"), h.put(4, 1, z, "v:grain_sack")
    h.put(-4, 2, 6, "crate"), h.put(0, 1, 7, "carpet_green")
    h.chest(4, 1, 5, "store")
    h.bed(3, 1, 2, "n"), h.lives("trader", (3, 1, 2), (2, 1, 2), (0, 1, 3))
    h.put(2, 1, 1, "v:barrel")
    for y in range(1, 6):                            # the loft: goods
        h.put(-4, y, 3, "ladder_w")
    h.box(-4, -4, 5, 5, 3, 3, "ladder_w")
    h.chest(4, 6, 1, "store"), h.chest(4, 6, 7, "home"), h.put(3, 6, 1, "crate"), h.put(3, 7, 1, "crate"), h.put(2, 6, 1, "v:grain_sack"), h.put(-3, 6, 7, "wool_blue"), h.put(-4, 6, 7, "wool_white"), h.put(-4, 7, 7, "wool_red")
    h.put(-4, 6, 1, "v:loom"), h.put(0, 6, 1, "v:barrel"), h.put(0, 7, 1, "v:lantern"), h.put(0, 6, 5, "carpet_blue")
    h.az = 5
    return h


def farmhouse():
    h = House("farmhouse")
    h.room(-5, 5, 0, 7, 1, 4, "oak_planks", "oak_log")
    h.gable(-5, 5, 0, 7, 5, "x", "tiles", "spruce_planks", "oak_planks")
    for x in (-3, 3):
        h.window(x, 2, 7, "s"), h.window(x, 2, 0, "n")
    for z in (2, 5):
        h.window(-5, 2, z, "w"), h.window(5, 2, z, "e")
    h.door(0, 1, 7)
    h.put(0, 1, 0, AIR), h.put(0, 2, 0, AIR), h.door(0, 1, 0)
    h.put(4, 1, 4, "kitchen"), h.put(4, 1, 5, "furnace"), h.put(4, 1, 6, "v:barrel"), h.put(4, 2, 6, "v:shelf")
    for x, z in ((2, 3), (2, 4)):
        h.put(x, 1, z, "v:table")
    h.put(2, 2, 3, "candle"), h.put(1, 1, 3, "v:stool"), h.put(3, 1, 3, "v:stool"), h.put(2, 1, 5, "v:stool")
    h.bed(-4, 1, 2, "n"), h.bed(-2, 1, 2, "n"), h.chest(-3, 1, 1, "home"), h.chest(4, 1, 1, "farm")
    h.put(-4, 1, 6, "v:loom"), h.put(-3, 1, 5, "carpet_brown"), h.put(-1, 4, 4, "v:hanging_lantern"), h.put(3, 1, 1, "v:grain_sack"), h.put(3, 2, 1, "v:lantern")
    h.box(-4, 4, 5, 5, 4, 4, "spruce_planks"), h.box(-4, 4, 5, 5, 3, 3, "spruce_planks")
    for x in range(-5, 6):                          # the field behind it, inside a fence
        for z in range(-10, 0):
            edge = x in (-5, 5) or z == -10
            row = x in (-4, -3, -1, 1, 3, 4) and -9 <= z <= -3
            h.put(x, 0, z, "farmland" if row else "gravel" if x == 0 or z in (-1, -2) else "water" if x in (-2, 2) and -9 <= z <= -3 else "grass")
            h.box(x, x, 1, 3, z, z, AIR)
            if edge:
                h.put(x, 0, z, "grass"), h.put(x, 1, z, "v:fence")
            elif row:
                h.put(x, 1, z, {-4: "potato", -3: "potato", -1: "carrot", 1: "cabbage", 3: "barley", 4: "barley"}[x])
    h.put(-1, 1, -10, "oak_log"), h.put(1, 1, -10, "oak_log"), h.put(-1, 2, -10, "oak_log"), h.put(1, 2, -10, "oak_log"), h.put(0, 1, -10, "gate")  # the way in from the land
    h.put(-4, 1, -1, "hive"), h.put(4, 1, -1, "hay"), h.put(3, 1, -1, "hay"), h.put(4, 2, -1, "hay")
    h.put(-2, 1, 8, "v:planter"), h.put(3, 1, 8, "v:barrel"), h.put(-3, 1, 8, "v:planter"), h.put(1, 1, 8, "v:lantern")
    yard(h, -5, 5, 8, 8), path(h, 0, 8, 9)
    h.lives("farmer", (-4, 1, 2), (-4, 1, 3), (0, 1, -5)), h.lives("farmer", (-2, 1, 2), (-2, 1, 3), (0, 1, -2))
    h.az = 2
    return h


def red_cottage():
    h = House("red_cottage")
    h.room(-4, 4, 0, 6, 1, 3, "v:red_boards", "birch_wall")
    top = h.gable(-4, 4, 0, 6, 4, "x", "tiles", "birch_planks", "v:red_boards")
    for x in (-2, 2):
        h.window(x, 2, 6, "s"), h.window(x, 2, 0, "n")
    h.window(-4, 2, 3, "w"), h.window(4, 2, 4, "e")
    h.door(0, 1, 6)
    for y in range(1, top + 1):
        h.put(4, y, 2, "cobble")
    h.put(3, 1, 2, "furnace"), h.put(3, 1, 1, "kitchen"), h.put(3, 1, 3, "v:barrel"), h.put(3, 2, 3, "v:lantern")
    h.bed(-3, 1, 2, "n"), h.bed(-3, 1, 5, "n"), h.chest(-1, 1, 1, "home")
    h.put(1, 1, 4, "v:table"), h.put(1, 2, 4, "v:planter"), h.put(2, 1, 4, "v:stool"), h.put(1, 1, 5, "v:stool")
    h.put(0, 1, 1, "books"), h.put(1, 1, 1, "v:shelf"), h.put(-1, 1, 3, "carpet_red")
    h.put(-2, 1, 7, "v:planter"), h.put(-3, 1, 7, "v:planter"), h.put(2, 1, 7, "v:planter"), h.put(1, 1, 7, "v:lantern")
    yard(h, -4, 4, 7, 7), path(h, 0, 7, 8)
    h.lives("villager", (-3, 1, 2), (-2, 1, 2)), h.lives("villager", (-3, 1, 5), (-2, 1, 5))
    return h


def turf_cabin():  # the hunter's
    h = House("turf_cabin")
    h.room(-4, 3, 0, 6, 1, 3, "spruce_log", "spruce_log", floor="spruce_planks")
    h.gable(-4, 3, 0, 6, 4, "x", "v:turf", "spruce_planks", "spruce_log")
    h.window(-2, 2, 6, "s"), h.window(2, 2, 6, "s"), h.window(-4, 2, 3, "w"), h.window(3, 2, 3, "e")
    h.door(0, 1, 6)
    h.put(-1, 1, 1, "pot"), h.put(0, 1, 1, "furnace"), h.put(1, 1, 1, "v:barrel"), h.put(1, 2, 1, "v:lantern")
    h.bed(-3, 1, 2, "n"), h.chest(-2, 1, 1, "hunter"), h.put(2, 1, 1, "crafting_table"), h.put(2, 1, 2, "v:table"), h.put(2, 2, 2, "candle"), h.put(2, 1, 4, "v:stool")
    h.put(-3, 1, 5, "fur"), h.put(-3, 1, 4, "fur"), h.box(-3, 2, 4, 4, 3, 3, "spruce_planks"), h.put(1, 3, 3, "meat"), h.put(-2, 3, 3, "meat")
    for x in (-4, 3):                                # a rack with meat and hides outside
        h.put(x, 1, 8, "v:post"), h.put(x, 2, 8, "v:post")
    h.put(-3, 2, 8, "spruce_planks_slab_top"), h.put(-2, 2, 8, "v:post"), h.put(-2, 1, 8, "v:post"), h.put(-3, 1, 8, "meat"), h.put(2, 1, 8, "smoker")
    h.put(-2, 1, 7, "v:barrel"), h.put(3, 1, 7, "spruce_log"), h.put(2, 1, 7, "spruce_log"), h.put(3, 2, 7, "spruce_log")
    yard(h, -4, 3, 7, 8), path(h, 0, 7, 9)
    h.ax = 0
    h.lives("hunter", (-3, 1, 2), (-2, 1, 2), (0, 1, 8))
    return h


def storehouse():  # stabbur: food on stone feet, out of reach of the mice
    h = House("storehouse")
    for x in (-2, 0, 2):
        for z in (0, 2, 4):
            h.put(x, 0, z, "cobble"), h.put(x, 1, z, "stone_brick_wall")
    yard(h, -4, 4, -1, 6)
    h.room(-2, 2, 0, 4, 3, 3, "oak_log", "oak_log", floor="oak_planks", base="oak_planks")
    h.room(-3, 3, -1, 5, 6, 3, "juniper", "oak_log", floor="oak_planks", base="oak_planks")
    h.gable(-3, 3, -1, 5, 9, "z", "v:turf", "oak_planks", "juniper")
    h.door(0, 3, 4), h.window(0, 7, 5, "s"), h.window(0, 7, -1, "n")
    h.put(0, 2, 5, "oak_planks_slab_top"), h.put(0, 1, 6, stair("oak_planks", "n")), h.put(0, 1, 5, AIR), h.put(0, 1, 5, "oak_planks"), h.put(0, 2, 5, stair("oak_planks", "n"))
    h.box(0, 0, 3, 5, 5, 5, AIR)
    h.chest(-1, 3, 1, "food"), h.put(1, 3, 1, "v:grain_sack"), h.put(1, 4, 1, "v:lantern"), h.put(-1, 3, 3, "v:barrel"), h.put(-1, 4, 3, "crate"), h.put(0, 5, 2, "meat")
    for y in range(3, 7):
        h.put(1, y, 2, "ladder_e")
    h.chest(-2, 6, 0, "food"), h.put(-2, 6, 4, "v:grain_sack"), h.put(-1, 6, 4, "v:grain_sack"), h.put(-2, 7, 4, "v:grain_sack"), h.put(-1, 6, 0, "hay"), h.put(0, 6, 0, "v:lantern"), h.put(0, 8, 2, "meat"), h.put(-1, 8, 3, "meat")
    h.put(-3, 1, 6, "v:barrel"), h.put(3, 1, 6, "hay")
    path(h, 0, 7, 7)
    h.az = 2
    return h


def windmill():
    h = House("windmill")
    half = [4, 4, 4, 3, 3, 3, 3, 3, 3]
    for y in range(0, 10):
        r = half[y - 1] if y else 4
        for x in range(-r, r + 1):
            for z in range(-r, r + 1):
                cut = r + (r + 1) // 2
                if abs(x) + abs(z) > cut:
                    continue
                shell = max(abs(x), abs(z)) == r or abs(x) + abs(z) == cut
                h.put(x, y, z, "cobble" if (shell and y < 4) or y == 0 and shell else "birch_planks" if shell else "oak_planks" if y in (0, 5) else AIR)
    for i in range(4):                               # the cap
        r = 4 - i
        for x in range(-r, r + 1):
            for z in range(-r, r + 1):
                if abs(x) + abs(z) <= r + (r + 1) // 2 and (max(abs(x), abs(z)) >= r - 1 or abs(x) + abs(z) >= r + (r + 1) // 2 - 1):
                    h.put(x, 10 + i, z, "tiles")
    h.put(0, 14, 0, "v:post")
    h.door(0, 1, 4), h.window(-4, 2, 0, "w"), h.window(4, 2, 0, "e"), h.window(0, 7, 3, "s"), h.window(-3, 7, 0, "w"), h.window(3, 7, 0, "e"), h.window(0, 7, -3, "n")
    # the sails, in front of the wall
    h.put(0, 10, 4, "oak_log"), h.put(0, 10, 5, "oak_log")
    for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        for k in range(1, 6):
            h.put(dx * k, 10 + dy * k, 5, "oak_planks")
            if k > 1:
                h.put(dx * k, 10 + dy * (k - 1), 5, "v:cream_awning_cloth")
    for z in (5, 6):
        for x in (-1, 0, 1):
            h.put(x, 0, z, "gravel")
            h.soft(x, 1, z, AIR), h.soft(x, 2, z, AIR)
    h.put(-1, 1, -1, "v:grain_sack"), h.put(1, 1, -1, "v:barrel"), h.put(1, 2, -1, "v:lantern")
    for y in range(2, 10):
        h.put(0, y, -1, "oak_log")
    h.bed(-2, 1, 1, "n"), h.chest(2, 1, 1, "mill"), h.put(2, 1, 2, "v:grain_sack"), h.put(-1, 1, -3, "hay"), h.put(1, 1, -3, "v:grain_sack")
    h.put(0, 1, -2, "quern"), h.put(0, 1, -1, "oak_log")
    for y in range(1, 6):
        h.put(0, y, 0, "ladder")
    h.chest(-2, 6, 0, "mill"), h.put(-1, 6, 1, "v:grain_sack"), h.put(-1, 6, -2, "v:grain_sack"), h.put(1, 6, -2, "v:lantern"), h.put(1, 6, 2, "hay")
    h.lives("miller", (-2, 1, 1), (-1, 1, 1), (0, 1, 2))
    h.az = 0
    return h


def weaver_house():
    h = House("weaver_house")
    h.room(-4, 4, 0, 7, 1, 3, "birch_planks", "birch_wall")
    h.gable(-4, 4, 0, 7, 4, "z", "v:roof_tile", "birch_planks", "birch_planks", heads=False)
    for z in (2, 5):
        h.window(-4, 2, z, "w"), h.window(4, 2, z, "e")
    h.window(-2, 2, 7, "s"), h.window(2, 2, 7, "s"), h.window(0, 5, 7, "s"), h.window(0, 5, 0, "n")
    h.door(0, 1, 7)
    h.put(3, 1, 3, "v:loom"), h.put(3, 1, 4, "spinning"), h.put(3, 1, 6, "crafting_table"), h.put(-3, 1, 6, "v:barrel")
    for i, c in enumerate(("red", "white", "blue")):
        h.put(3, 1, 1, "wool_yellow"), h.put(i, 1, 1, "wool_" + c)
    h.put(1, 2, 1, "wool_green"), h.put(3, 2, 1, "wool_red")
    h.bed(-3, 1, 2, "n"), h.chest(-2, 1, 1, "weaver"), h.put(-3, 1, 4, "furnace"), h.put(-3, 1, 5, "v:table"), h.put(-3, 2, 5, "candle"), h.put(0, 1, 4, "carpet_blue")
    h.box(-3, 3, 4, 4, 4, 4, "birch_planks"), h.put(0, 3, 4, "v:hanging_lantern")
    for x, c in ((-4, "red"), (-3, "yellow"), (3, "blue"), (4, "green")):  # dyed cloth to dry
        h.put(x, 2, 9, "wool_" + c)
    for x in (-2, 2):
        h.put(x, 1, 9, "v:post"), h.put(x, 2, 9, "v:post")
    for x in (-3, -4, 3, 4):
        h.put(x, 1, 9, "v:post" if abs(x) == 4 else AIR)
    h.put(-2, 1, 8, "v:planter"), h.put(3, 1, 8, "pot"), h.put(1, 1, 8, "v:lantern")
    yard(h, -4, 4, 8, 9), path(h, 0, 8, 10)
    h.lives("weaver", (-3, 1, 2), (-2, 1, 2), (1, 1, 5))
    return h


def bathhouse():
    h = House("bathhouse")
    h.room(-3, 3, 0, 6, 1, 3, "pine_log", "pine_log", floor="pine_planks")
    top = h.gable(-3, 3, 0, 6, 4, "z", "v:turf", "pine_planks", "pine_log")
    h.window(-3, 2, 4, "w"), h.window(0, 4, 0, "n"), h.window(3, 2, 4, "e")
    h.door(0, 1, 6)
    h.put(-2, 1, 1, "furnace"), h.put(-1, 1, 1, "cobble"), h.put(-2, 2, 1, "cobble")
    for y in range(3, top + 1):
        h.put(-2, y, 1, "cobble")
    h.box(1, 2, 1, 1, 1, 2, "pine_planks"), h.box(1, 2, 0, 0, 1, 2, "stone_bricks"), h.put(1, 1, 1, "water"), h.put(2, 1, 1, "water"), h.put(1, 1, 2, "pine_planks_slab"), h.put(2, 1, 2, "pine_planks_slab"), h.put(0, 1, 1, "pine_planks")
    for z in (3, 4, 5):
        h.put(-2, 1, z, stair("pine_planks", "w"))
    h.put(2, 1, 5, "v:shelf"), h.put(2, 2, 5, "v:lantern"), h.chest(2, 1, 4, "home")
    h.put(-2, 1, 7, "v:barrel"), h.put(2, 1, 7, "birch_wall"), h.put(3, 1, 7, "birch_wall"), h.put(1, 1, 7, "v:lantern")
    yard(h, -3, 3, 7, 7), path(h, 0, 7, 8)
    return h


def longhouse():  # two families under one turf roof
    h = House("longhouse")
    h.room(-9, 9, 0, 7, 1, 3, "spruce_log", "oak_log")
    h.gable(-9, 9, 0, 7, 4, "x", "v:turf", "oak_planks", "oak_planks", heads=False)
    h.door(0, 1, 7)
    for x in (-7, -4, 4, 7):
        h.window(x, 2, 7, "s"), h.window(x, 2, 0, "n")
    h.window(-9, 2, 3, "w"), h.window(9, 2, 3, "e"), h.window(-9, 2, 4, "w"), h.window(9, 2, 4, "e")
    for x in (-5, 0, 5):
        h.box(x, x, 4, 4, 1, 6, "oak_planks")
    for x in (-3, 3):
        h.box(x, x, 1, 3, 1, 1, "oak_log"), h.box(x, x, 1, 3, 6, 6, "oak_log")
    h.box(-1, 1, 0, 0, 2, 4, "cobble"), h.put(0, 1, 3, "fire"), h.put(0, 3, 3, "chain"), h.put(-1, 1, 1, "furnace"), h.put(0, 1, 1, "pot"), h.put(1, 1, 1, "kitchen")
    for s in (-1, 1):
        h.bed(s * 8, 1, 2, "n"), h.bed(s * 8, 1, 5, "s")
        h.put(s * 5, 3, 3, "v:hanging_lantern")
        h.put(s * 4, 1, 3, "v:table"), h.put(s * 5, 1, 3, "v:table"), h.put(s * 4, 2, 3, "candle")
        for x in (4, 5):
            h.put(s * x, 1, 2, "v:stool"), h.put(s * x, 1, 5, "v:stool")
        h.put(s * 6, 1, 1, "v:barrel"), h.put(s * 5, 1, 1, "v:shelf")
        h.lives("farmer" if s < 0 else "villager", (s * 8, 1, 2), (s * 7, 1, 2))
        h.lives("villager", (s * 8, 1, 5), (s * 7, 1, 5))
    h.chest(-7, 1, 1, "home"), h.chest(7, 1, 1, "home"), h.put(-2, 1, 6, "v:loom"), h.put(2, 1, 6, "spinning"), h.put(6, 1, 6, "v:grain_sack"), h.put(-6, 1, 6, "hay")
    for x in (-8, -7, -6, 6, 7, 8):
        h.put(x, 1, 8, "v:planter" if x % 2 else "v:barrel")
    h.put(-2, 1, 8, "v:lantern"), h.put(2, 1, 8, "v:lantern")
    yard(h, -9, 9, 8, 8), path(h, 0, 8, 9)
    return h


def old_cabin():  # nobody has lived here for a long time
    import random
    r = random.Random(5)
    h = House("old_cabin")
    h.room(-3, 3, 0, 6, 1, 3, "spruce_log", "spruce_log", floor="spruce_planks", base="mossy")
    h.gable(-3, 3, 0, 6, 4, "z", "v:turf", "spruce_planks", "spruce_planks")
    for (x, y, z), b in list(h.c.items()):
        if y >= 4 and x > -1 and 1 < z < 5 and r.random() < .55 or y in (2, 3) and x == 3 and z in (3, 4):
            h.put(x, y, z, AIR)                      # the roof has come down
        elif b == "spruce_log" and r.random() < .15:
            h.put(x, y, z, "moss")
        elif y == 0 and b == "spruce_planks" and r.random() < .3:
            h.put(x, y, z, r.choice(("dirt", "moss", "grass")))
    h.put(0, 1, 6, AIR), h.put(0, 2, 6, AIR), h.window(-3, 2, 3, "w")
    h.put(-1, 0, 2, "chest"), h.contents.update({(-1, 0, 2): "hidden"})  # under the floor
    h.put(-1, 1, 2, "carpet_brown")
    h.chest(-2, 1, 1, "old"), h.put(0, 1, 1, "furnace"), h.put(2, 1, 1, "v:barrel"), h.put(-2, 1, 5, "fur"), h.put(-2, 1, 4, "fur")
    h.put(2, 1, 3, "rubble"), h.put(1, 1, 4, "spruce_planks_slab"), h.put(2, 1, 4, "fern"), h.put(-2, 3, 1, "web"), h.put(2, 3, 5, "web"), h.put(-2, 3, 5, "web"), h.put(1, 1, 2, "v:stool")
    for x, z in ((-3, 7), (2, 7), (3, 7), (-2, 8), (3, 8)):
        h.put(x, 1, z, r.choice(("tall_grass", "fern")))
    h.put(-2, 1, 7, "v:fence"), h.put(-3, 1, 8, "v:fence")
    yard(h, -3, 3, 7, 8), path(h, 0, 7, 8, 0)
    return h


# --- the houses from before 0.7.0 ---------------------------------------------------------------------------------------------------

def old(s):
    h = House(s["id"].split(":")[1])
    for y, layer in enumerate(s["layers"]):
        for z, row in enumerate(layer):
            for x, ch in enumerate(row):
                if ch != " ":
                    b = AIR if ch == "." else s["palette"][ch]
                    h.c[(x, y, z)] = b if b == AIR or not b.startswith("base:") else b[5:]
    h.ax, _, h.az = s["anchor"]
    return h


def glaze(h, x0, x1, z0, z1, y=2, but=()):
    """Glass in the open window holes of the walls (the rows x0, x1, z0, z1 at height y)."""
    for (x, yy, z), b in list(h.c.items()):
        if yy != y or b != AIR or (x, z) in but:
            continue
        if x in (x0, x1) and z0 < z < z1:
            h.window(x, y, z, "w" if x == x0 else "e")
        elif z in (z0, z1) and x0 < x < x1:
            h.window(x, y, z, "n" if z == z0 else "s")


def reroof(h, x0, x1, z0, z1, y, roof, trim, fill):
    """Stairs instead of the full blocks of the old roof (walls up to y - 1); the chimney stays."""
    flue = {k: b for k, b in h.c.items() if k[1] >= y and b in ("deepstone", "stone_slab") and h.id in ("smithy", "bakery")}
    for k in [k for k in h.c if k[1] >= y]:
        del h.c[k]
    h.gable(x0, x1, z0, z1, y, "z", roof, trim, fill)
    h.c.update(flue)


def patch_old(h):
    p, i = h.put, h.id
    roof = {"oak_cottage": (1, 7, 1, 7, 4, "spruce_planks", "oak_planks", "oak_planks"), "stone_cottage": (1, 5, 1, 6, 4, "tiles", "spruce_planks", "sandstone"),
            "inn": (1, 11, 1, 10, 5, "v:roof_tile", "spruce_planks", "oak_planks"), "smithy": (1, 9, 1, 7, 4, "tiles", "stone", "stone"),
            "carpentry_workshop": (1, 7, 1, 9, 4, "oak_planks", "spruce_planks", "spruce_planks"), "bakery": (2, 8, 12, 19, 4, "v:roof_tile", "oak_planks", "sandstone"),
            "barn": (1, 11, 1, 11, 5, "tiles", "oak_planks", "spruce_planks")}.get(i)
    if roof:
        reroof(h, *roof)
    if i == "oak_cottage":
        glaze(h, 1, 7, 1, 7), h.door(4, 1, 7)
        p(2, 1, 2, "bed_hn"), h.bed(2, 1, 3, "n"), p(3, 1, 2, "v:barrel"), p(3, 2, 2, "v:lantern"), h.chest(4, 1, 2, "home"), p(5, 1, 2, "furnace")
        p(2, 1, 5, "v:table"), p(2, 2, 5, "candle"), p(2, 1, 6, "v:stool"), p(4, 1, 4, "carpet_brown"), p(6, 1, 6, "v:shelf")
        h.lives("villager", (2, 1, 3), (3, 1, 3))
    elif i == "stone_cottage":
        glaze(h, 1, 5, 1, 6, but=((3, 6),)), h.door(3, 1, 6)
        h.bed(2, 1, 3, "n"), h.chest(3, 1, 2, "home"), p(4, 1, 3, "furnace"), p(2, 1, 5, "v:table"), p(2, 2, 5, "v:lantern")
        h.lives("villager", (2, 1, 3), (3, 1, 3))
    elif i == "inn":
        glaze(h, 1, 11, 1, 10), h.door(6, 1, 10)
        for x in (2, 4, 8, 10):
            h.bed(x, 1, 3, "n")
        p(3, 1, 2, "v:barrel"), p(3, 2, 2, "v:lantern"), p(9, 1, 2, "v:barrel"), p(9, 2, 2, "v:lantern"), h.chest(6, 1, 2, "home"), p(5, 1, 2, "books"), p(7, 1, 2, "books")
        for x in (4, 8):                             # tables to eat at
            p(x, 1, 7, "v:table"), p(x, 2, 7, "candle"), p(x, 1, 8, "v:stool"), p(x, 1, 6, "v:stool")
        p(10, 1, 7, "kitchen"), p(10, 1, 6, "pot"), p(2, 1, 9, "v:barrel"), p(2, 1, 8, "v:barrel"), p(2, 2, 9, "v:barrel"), p(3, 1, 9, "v:barrel"), h.chest(10, 1, 9, "kitchen")
        h.box(2, 10, 5, 5, 6, 6, "oak_planks"), p(6, 4, 6, "v:hanging_lantern"), p(3, 4, 6, "v:hanging_lantern"), p(9, 4, 6, "v:hanging_lantern"), p(6, 1, 5, "carpet_red")
        h.lives("innkeeper", (10, 1, 3), (10, 1, 4), (9, 1, 9))
    elif i == "smithy":
        glaze(h, 1, 9, 1, 7, but=((5, 7), (4, 7), (6, 7)))
        p(4, 1, 2, "forge"), p(4, 1, 4, "anvil"), p(7, 1, 2, "grindstone"), p(8, 1, 4, "stonecutter"), p(8, 1, 5, "crate"), p(2, 1, 4, "v:barrel"), p(5, 3, 4, "v:hanging_lantern"), h.box(2, 8, 4, 4, 4, 4, "stone"), h.chest(6, 1, 2, "smith")
        h.bed(2, 1, 6, "n")
        h.lives("smith", (2, 1, 6), (3, 1, 6), (5, 1, 5))
    elif i == "carpentry_workshop":
        glaze(h, 1, 7, 1, 9, but=((4, 9),)), h.door(4, 1, 9)
        p(4, 1, 2, "stonecutter"), p(5, 1, 2, "crate"), h.chest(6, 1, 2, "carpenter"), h.bed(6, 1, 7, "n"), p(2, 1, 5, "v:table"), p(2, 2, 5, "v:lantern"), p(2, 1, 6, "v:stool"), p(6, 1, 4, "furnace"), p(2, 1, 8, "spruce_log")
        h.lives("carpenter", (6, 1, 7), (5, 1, 7), (4, 1, 4))
    elif i == "bakery":
        glaze(h, 2, 8, 12, 19), h.door(5, 1, 19)
        p(5, 1, 13, "quern"), h.chest(6, 1, 13, "kitchen"), p(3, 1, 15, "kitchen"), p(7, 1, 15, "v:grain_sack"), p(7, 2, 14, "v:lantern"), p(3, 1, 17, "v:table"), p(4, 1, 17, "v:table"), p(3, 2, 17, "candle"), p(4, 1, 18, "v:stool")
        h.bed(7, 1, 17, "n"), p(5, 1, 16, "carpet_brown")
        h.lives("baker", (7, 1, 17), (6, 1, 17), (5, 1, 14))
        for x, c in ((2, "carrot"), (4, "potato"), (6, "cabbage")):
            for z in range(2, 7):
                p(x, 1, z, c)
    elif i == "barn":
        glaze(h, 1, 11, 1, 11, but=((5, 11), (6, 11), (7, 11)))
        for x, z in ((2, 3), (3, 3), (2, 5), (10, 3), (9, 3), (10, 5), (2, 6)):
            p(x, 1, z, "hay")
        p(2, 2, 3, "hay"), p(10, 2, 3, "hay"), h.chest(6, 1, 2, "farm"), p(5, 1, 2, "v:grain_sack"), p(7, 1, 2, "v:grain_sack"), h.box(2, 10, 5, 5, 6, 6, "oak_log"), p(4, 4, 6, "v:hanging_lantern"), p(8, 4, 6, "v:hanging_lantern")
        for x in range(8, 11):                      # a stall
            p(x, 1, 8, "v:fence")
        p(10, 1, 10, "v:barrel"), p(8, 1, 10, "hay"), p(2, 1, 10, "crate"), p(2, 1, 9, "quern")
    elif i == "watchtower":
        h.door(5, 1, 11), h.bed(2, 1, 3, "n"), h.chest(3, 1, 2, "guard"), p(4, 1, 2, "v:barrel"), p(4, 2, 2, "v:lantern"), p(2, 1, 6, "v:table"), p(2, 1, 7, "v:stool"), p(2, 1, 9, "furnace"), p(3, 1, 9, "crafting_table")
        p(3, 5, 2, "v:barrel"), h.chest(2, 5, 9, "guard"), p(5, 5, 3, "bowl")
        h.lives("guard", (2, 1, 3), (3, 1, 3), (5, 1, 13))
    elif i == "timber_house":
        h.needs = "nordic_building_blocks"
        p(2, 1, 3, "v:table"), p(2, 2, 3, "candle"), p(4, 1, 2, "furnace"), p(2, 1, 2, "v:barrel"), p(2, 1, 4, "v:stool"), p(3, 1, 5, "books"), p(3, 2, 5, "v:lantern")
        h.contents[(2, 1, 5)] = "home"
        h.lives("villager", (4, 1, 4), (3, 1, 4))
    else:
        raise SystemExit("no patch for " + i)
    return h


NEW = [chieftain_hall, stave_church, general_store, farmhouse, longhouse, windmill, red_cottage, turf_cabin, weaver_house, storehouse, bathhouse, old_cabin]


def all_houses():
    return [f() for f in NEW] + [patch_old(old(s)) for s in json.loads((HERE / "old_houses.json").read_text(encoding="utf-8"))]


def main():
    hs = all_houses()
    text = ("-- Written by tools/houses.py: change a house there. A palette entry is `block|block|...`: the first one whose addon is loaded.\n"
            "return {\n" + "\n".join(h.lua() for h in hs) + "\n}\n")
    (HERE.parent / "src" / "houses.lua").write_text(text, encoding="utf-8")
    for h in hs:
        xs, ys, zs = zip(*h.c)
        print("%-20s %2d x %2d x %2d  %3d blocks  %d live here, %d chests" % (h.id, max(xs) - min(xs) + 1, max(ys) + 1, max(zs) - min(zs) + 1,
              sum(b != AIR for b in h.c.values()), sum(m[0] == "home" for m in h.markers), len(h.contents)))


if __name__ == "__main__":
    main()
