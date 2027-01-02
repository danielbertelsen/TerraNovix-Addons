"""What the house drawings (houses.py and fine.py) are made with: the short names of the blocks and the House class.
x across the front, y up (0 = the floor, in place of the top block of the land), z towards the street: the front is the last row.
A block is written `name` (base), `v:name` (Nordic Villages) or one of FANCY: a block of another addon and what stands there without it."""
import json

BB, NF, NS, ND, NL, NB = ("nordic_%s:" % n for n in ("building_blocks", "farming", "smithing", "ruins", "logistics", "biomes"))
V = "nordic_villages:"
AIR = "."
FANCY = {  # short name: (block of another addon, ..., without them). Materials take _slab and _stair too.
    "tiles": (BB + "slate_tiles", "base:slate"), "cobble": (BB + "cobblestone", "base:stone"), "mossy": (BB + "mossy_cobblestone", "base:moss"),
    "birch_wall": (NB + "birch_log", "base:birch_log"), "juniper": (NB + "juniper_planks", "base:pine_planks"),
    "door": (BB + "door_oak", AIR), "door_u": (BB + "door_oak_unlc", AIR), "door_e": (BB + "door_oak_lelc", AIR), "door_ue": (BB + "door_oak_uelc", AIR), "gate": (BB + "gate_oak", AIR),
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
    # the letter is the side of the cell with the wall
    **{"shutter_" + d: (BB + "hatch_spruce_b%so" % d, AIR) for d in "nesw"}, **{"ivy" + d: (NB + "ivy" + d, AIR) for d in ("", "_e", "_s", "_w")},
    **{"bracket_" + d: (BB + "timber_bracket_oak" + r, AIR) for d, r in (("n", ""), ("e", "_rw"), ("s", "_rn"), ("w", "_re"))},
    "banner": (BB + "wall_banner_red", AIR), "rail": (BB + "fence_oak", V + "fence"), "bench": (BB + "bench_oak", V + "stool"), "campfire": (ND + "fire_pit", V + "lantern"), "rune": (ND + "rune_stone", "base:deepstone"), "bloom": (NB + "heather", "base:fern"), "bloom2": (NB + "oxeye_daisy", "base:fern"), "sign_wool": (BB + "wool_yellow", V + "cream_awning_cloth"),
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
        self.id, self.c, self.contents, self.markers, self.turn = hid, {}, {}, [], turn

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

    def roofs(self, parts, fill, roof="tiles", trim="oak_planks", thick=True):
        """Saddle roofs that grow into each other. A part is (x0, x1, z0, z1, y, axis): walls whose top is y - 1, the ridge along `axis`.
        One block of eaves, boards on the gable ends (`thick`: two deep), and no roof of one part inside the room of another."""
        tops, rooms, ends, edge = {}, set(), set(), {}
        for x0, x1, z0, z1, y, axis in parts:
            w0, w1, l0, l1 = (x0, x1, z0, z1) if axis == "z" else (z0, z1, x0, x1)
            up, dn = ("e", "w") if axis == "z" else ("s", "n")
            for w in range(w0 - 1, w1 + 2):
                for l in range(l0 - 1, l1 + 2):
                    k = min(w - w0, w1 - w) + 1
                    at, yy, mid = (w, l) if axis == "z" else (l, w), y - 1 + k, 2 * w == w0 + w1
                    out = l in (l0 - 1, l1 + 1)
                    m = trim if out else roof
                    if at not in tops or yy > tops[at][0]:
                        side = up if 2 * w < w0 + w1 else dn
                        tops[at] = (yy, m + "_slab" if mid else stair(m, side))
                        edge[at] = (trim if mid else stair(trim, dn if side == up else up, True)) if out else None
                    if w0 < w < w1 and l0 < l < l1:
                        rooms.add(at)
                    elif w0 <= w <= w1 and l in (l0, l1):
                        ends.add((at, y))
        for (x, z), (yy, b) in tops.items():
            low = min([y for at, y in ends if at == (x, z)], default=None)
            if (x, z) in rooms:
                for y in range(parts[0][4], yy):
                    self.put(x, y, z, AIR)
            elif low is not None:
                for y in range(low, yy):
                    self.put(x, y, z, fill)
            self.put(x, yy, z, b)
            if thick and edge[(x, z)] and (x, yy - 1, z) not in self.c:
                self.put(x, yy - 1, z, edge[(x, z)])

    def dragon(self, x, y, z, d, trim="oak_planks"):
        """A dragon head on the end of a ridge at y, looking towards d."""
        dx, dz = {"n": (0, -1), "s": (0, 1), "e": (1, 0), "w": (-1, 0)}[d]
        self.put(x, y - 1, z, trim), self.put(x, y, z, stair(trim, d))
        self.put(x + dx, y, z + dz, trim + "_slab_top"), self.put(x + dx, y + 1, z + dz, trim + "_slab")

    def corners(self):
        """Stairs that meet get the corner the game gives them when they are placed (block_info.gd, _stair_shape)."""
        dirs, step = "nesw", {"n": (0, -1), "e": (1, 0), "s": (0, 1), "w": (-1, 0)}

        def of(x, y, z):
            b = self.c.get((x, y, z), AIR)
            if "_stair" not in b:
                return None
            t = b.split("_stair")[1].strip("_").split("_")
            return ("top" in t, t[-1] or "n")
        turn = lambda d, n: dirs[(dirs.index(d) + n) % 4]
        new = {}
        for (x, y, z) in self.c:
            me = of(x, y, z)
            if not me:
                continue
            at = lambda d: of(x + step[d][0], y, z + step[d][1])
            for look, names_, flip in ((me[1], ("ol", "or"), 2), (turn(me[1], 2), ("il", "ir"), 0)):
                o = at(look)
                if o and o[0] == me[0] and o[1] not in (me[1], turn(me[1], 2)) and at(turn(o[1], flip)) != me:
                    b = self.c[(x, y, z)].split("_stair")[0]
                    new[(x, y, z)] = "%s_stair_%s%s_%s" % (b, "top_" if me[0] else "", me[1], names_[o[1] != turn(me[1], -1)])
                    break
        self.c.update(new)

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
        low = {}
        for x, y, z in c:
            low[x, z] = min(y, low.get((x, z), y))
        for (x, z), y in low.items():  # under the eaves: grass and air, or the foundation fills up to the roof and walls the house in
            for yy in range(y):
                c[(x, yy, z)] = AIR if yy else "grass"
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
        out = ["  { id = %s, anchor = {%d,1,%d}, turn = %s," % (json.dumps(self.id), ax - x0, az - z0, str(self.turn).lower())]
        out.append("    front = %d, back = %d, side = %d," % (z1 - az, az - z0, max(ax - x0, x1 - ax)))
        out.append("    palette = { %s }," % ", ".join("[%s]=%s" % (json.dumps(k), json.dumps("|".join(names(b)))) for b, k in keys.items() if b != AIR))
        out.append("    layers = {\n      %s }," % ",\n      ".join(rows))
        out.append("    contents = { %s }," % ", ".join("{ at = %s, table = %s }" % (at(p), json.dumps(V + t)) for p, t in self.contents.items()))
        head = lambda p: (c[p].split("_f") + ["n"])[1] if c[p].startswith("bed") else "n"  # where the pillow is
        out.append("    markers = { %s } }," % ", ".join("{ type = %s, name = %s, at = %s%s }" % (json.dumps(k), json.dumps(n), at(p), ', dir = "%s"' % head(p) if k == "bed" else "")
                                                          for k, n, p in self.markers))
        return "\n".join(out)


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
