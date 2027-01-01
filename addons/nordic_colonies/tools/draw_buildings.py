#!/usr/bin/env python3
"""First drafts of the colony buildings: one file per building and level in structures/, in the format the structure tool exports.
The files are the source once they exist: this script never writes over one. To draw a building again, delete its file first.
    python3 tools/draw_buildings.py
Drawn with the house helpers of Nordic Villages (x across the front, y up, z towards the front; the door is in the last wall).
The anchor is the same cell in every level (the middle of the back wall, one above the floor), so a level lies on top of the one before."""
import importlib.util
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "structures"
spec = importlib.util.spec_from_file_location("houses", HERE.parents[1] / "nordic_villages" / "tools" / "houses.py")
hs = importlib.util.module_from_spec(spec)
spec.loader.exec_module(hs)
House, AIR = hs.House, hs.AIR
ADDONS = ("base", "nordic_building_blocks", "nordic_villages")  # what the buildings may use
CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&*+,-/:;<=>?@^_|~"
WALLS = {"townhall": "v:red_boards", "residence": "v:ochre_boards", "builder": "oak_planks", "warehouse": "v:tarred_planks",
         "forester": "spruce_planks", "farm": "v:red_boards", "kitchen": "birch_planks", "mine": "v:tarred_planks", "watchtower": "stone_bricks",
         "smithy": "cobble", "workshop": "oak_planks", "barn": "v:red_boards", "fishery": "v:tarred_planks", "school": "v:ochre_boards", "university": "stone_bricks"}


def block(b):
    """The id of a short name: the first choice among the addons the colony requires."""
    for n in hs.names(b):
        if n == AIR or n.split(":")[0] in ADDONS:
            return n
    raise ValueError(b)


def shell(name, lvl):
    """Walls, roof, door and windows. Level 1 is logs under turf, 2 boards under slate, 3 larger with a taller wall."""
    h = House("%s_%d" % (name, lvl))
    w, d, tall = 2 + lvl, 3 + 2 * lvl, 4 if lvl == 3 else 3
    wall, corner, roof, trim = ("spruce_log", "spruce_log", "v:turf", "spruce_planks") if lvl == 1 else (WALLS[name], "oak_log", "tiles", "birch_planks")
    h.room(-w, w, 0, d, 1, tall, wall, corner, base="cobble" if lvl < 3 else "stone_bricks")
    h.gable(-w, w, 0, d, 1 + tall, "x", roof, trim, wall)
    for x in (-2, 2):
        h.window(x, 2, d, "s"), h.window(x, 2, 0, "n")
    h.window(-w, 2, d // 2, "w"), h.window(w, 2, d // 2, "e")
    h.door(0, 1, d)
    h.put(-1, 2, d + 1, "v:lantern") if lvl > 1 else None
    hs.yard(h, -w, w, d + 1, d + 1), hs.path(h, 0, d + 1, d + 2)
    h.markers.append(("entrance", "", (0, 1, d + 1)))
    return h, w, d


def beams(h, w, lvl):
    """Tie beams under the open roof with lanterns: the high rooms of levels 2 and 3 are dark even by day without them."""
    for z in (4,) if lvl == 2 else (4, 7) if lvl == 3 else ():
        h.box(-w + 1, w - 1, 2 + lvl, 2 + lvl, z, z, "spruce_log")
        for x in (0,) if lvl == 2 else (-2, 2):
            h.put(x, 1 + lvl, z, "v:hanging_lantern")


def hut(h, x, z, name):
    """Where the addon sets the block of the building (the cell is left free)."""
    h.markers.append(("hut", name, (x, 1, z)))


def townhall(lvl):
    h, w, d = shell("townhall", lvl)
    hut(h, 0, 1, "townhall")
    h.put(-1, 1, 1, "books"), h.put(1, 1, 1, "books"), h.put(-1, 2, 1, "candle"), h.put(0, 3, 1, "wool_red")
    h.put(0, 1, 3, "v:table"), h.put(-1, 1, 3, "v:stool"), h.put(1, 1, 3, "v:stool"), h.put(0, 2, 3, "candle")
    h.put(w - 1, 1, 1, "chest"), h.put(-w + 1, 1, 1, "v:shelf")
    for z in range(4, d - 1):  # not the cell inside the door: the game takes a carpet for a step up, and then the door is too low
        h.put(0, 1, z, "carpet_red")
    if lvl > 1:  # benches for the meeting along the walls
        for z in range(3, d - 1):
            h.put(-w + 1, 1, z, "v:stool"), h.put(w - 1, 1, z, "v:stool")
    if lvl == 3:
        h.put(-w + 1, 1, 2, "books"), h.put(w - 1, 1, 2, "v:shelf")
        h.put(-2, 1, d + 1, "v:planter"), h.put(2, 1, d + 1, "v:planter")
    beams(h, w, lvl)
    h.markers.append(("work", "chief", (0, 1, 2)))
    return h


def residence(lvl):
    h, w, d = shell("residence", lvl)
    hut(h, 0, 1, "residence")
    h.put(1, 1, 1, "furnace"), h.put(-1, 1, 1, "chest"), h.put(1, 2, 1, "v:lantern")
    rows = range(2, d - 1, 2)
    for side in (-1, 1):
        for z in rows:
            h.bed(side * (w - 1), 1, z, "n")
            h.lives("citizen", (side * (w - 1), 1, z), (side * (w - 2), 1, z))
    if lvl == 1:
        h.put(w - 1, 1, 3, "v:table"), h.put(w - 1, 1, 4, "v:stool")
    else:
        h.put(0, 1, d - 2, "v:table"), h.put(0, 1, d - 3, "v:stool"), h.put(0, 2, d - 2, "candle")
    return h


def builder(lvl):
    h, w, d = shell("builder", lvl)
    hut(h, 0, 1, "builder")
    h.put(-1, 1, 1, "crafting_table"), h.put(1, 1, 1, "stonecutter"), h.put(-w + 1, 1, 1, "chest"), h.put(w - 1, 1, 1, "v:shelf")
    h.put(w - 1, 1, 2, "v:table"), h.put(w - 1, 2, 2, "candle"), h.put(-w + 1, 1, 3, "v:barrel")
    if lvl > 1:
        h.put(-w + 1, 1, 2, "chest"), h.put(w - 1, 1, 4, "v:shelf"), h.put(-w + 1, 1, 5, "oak_planks"), h.put(-w + 1, 2, 5, "oak_planks_slab")
    if lvl == 3:
        h.put(-w + 1, 1, 6, "cobble"), h.put(-w + 1, 1, 7, "stone_bricks"), h.put(w - 1, 1, 6, "oak_log"), h.put(w - 1, 1, 7, "oak_log"), h.put(w - 1, 2, 7, "oak_log")
    h.markers.append(("work", "builder", (0, 1, 2)))
    return h


def warehouse(lvl):
    h, w, d = shell("warehouse", lvl)
    hut(h, 0, 1, "warehouse")
    n = 0
    for y in range(1, lvl // 3 + 2):  # level 3 stacks them two high
        for z in range(1, d - 1, 2 if lvl == 1 else 1):
            for x in (-w + 1, w - 1):
                h.put(x, y, z, "chest")
                h.markers.append(("store", "s%d" % n, (x, y, z)))
                n += 1
    h.put(-1, 1, 1, "v:barrel"), h.put(1, 1, 1, "v:grain_sack"), h.put(1, 2, 1, "v:lantern")
    h.put(-w + 1, 1, d - 1, "v:barrel"), h.put(w - 1, 1, d - 1, "v:grain_sack")
    h.markers.append(("work", "courier", (0, 1, 2)))
    return h


def forester(lvl):
    h, w, d = shell("forester", lvl)
    hut(h, 0, 1, "forester")
    h.put(-1, 1, 1, "chest"), h.put(1, 1, 1, "crafting_table"), h.put(-w + 1, 1, 2, "v:barrel"), h.put(w - 1, 1, 2, "v:shelf")
    hs.yard(h, w + 1, w + 3, 0, d)  # the log pile beside the hut
    for i in range(lvl + 1):
        h.box(w + 2, w + 3, 1, 1, 1 + 2 * i, 1 + 2 * i, "spruce_log")
        h.put(w + 2, 2, 1 + 2 * i, "spruce_log") if i < lvl else None
    h.markers.append(("work", "forester", (w + 1, 1, 1)))
    return h


def farm(lvl):
    h, w, d = shell("farm", lvl)
    hut(h, 0, 1, "farm")
    h.put(-1, 1, 1, "chest"), h.put(1, 1, 1, "v:grain_sack"), h.put(-w + 1, 1, 2, "v:barrel"), h.put(w - 1, 1, 2, "hay")
    x0, x1, z0, z1 = w + 2, w + 3 + 2 * lvl, 0, 2 + 2 * lvl  # the field beside the hut, fenced, with water in the middle
    hs.yard(h, w + 1, x1 + 1, z0 - 1, z1 + 1)
    h.box(x0, x1, 0, 0, z0, z1, "farmland"), h.box(x0, x1, 1, 1, z0, z1, AIR)  # the farmer sows: a builder cannot carry grown wheat
    h.put((x0 + x1) // 2, 0, (z0 + z1) // 2, "water"), h.put((x0 + x1) // 2, 1, (z0 + z1) // 2, AIR)
    for x in range(x0 - 1, x1 + 2):
        for z in range(z0 - 1, z1 + 2):
            if x in (x0 - 1, x1 + 1) or z in (z0 - 1, z1 + 1):
                h.put(x, 1, z, "v:fence")
    h.box(x0, x0 + 2, 1, 2, z1 + 1, z1 + 1, "spruce_log")  # the gate in front, between posts too high to hop on
    h.put(x0 + 1, 1, z1 + 1, "gate"), h.put(x0 + 1, 2, z1 + 1, AIR)
    h.markers += [("field", "a", (x0, 1, z0)), ("field", "b", (x1, 1, z1)), ("work", "farmer", (x0 + 1, 1, z1))]
    return h


def kitchen(lvl):
    """Where the cooks work: as many hearths as the level, a table to knead on, and chests."""
    h, w, d = shell("kitchen", lvl)
    hut(h, 0, 1, "kitchen")
    h.put(-1, 1, 1, "chest"), h.put(1, 1, 1, "v:grain_sack"), h.put(1, 2, 1, "v:lantern")
    for i in range(lvl):
        h.put(-w + 1, 1, 2 + 2 * i, "furnace")
        h.put(w - 1, 1, 2 + 2 * i, "v:table")
    h.put(w - 1, 1, d - 1, "v:barrel"), h.put(-w + 1, 1, d - 1, "v:grain_sack")
    h.markers.append(("work", "cook", (0, 1, 2)))
    return h


def mine(lvl):
    h, w, d = shell("mine", lvl)
    hut(h, -w + 1, 1, "mine")
    h.put(w - 1, 1, 1, "chest"), h.put(w - 1, 1, 2, "v:barrel"), h.put(w - 1, 2, 2, "v:lantern")
    deep = 6 * lvl  # the shaft: winding stairs of stone round a pillar down to a chamber (citizens cannot climb ladders)
    ring = [(0, 3), (1, 3), (1, 2), (1, 1), (0, 1), (-1, 1), (-1, 2), (-1, 3)]
    h.box(-2, 2, -deep, -1, 0, 4, "cobble")
    h.box(-3, 3, -deep - 3, -deep, -1, 5, "cobble")
    h.box(-2, 2, -deep - 2, -deep - 1, 0, 4, AIR)
    for x, z in ring:
        h.box(x, x, -deep, -1, z, z, AIR)
    for k in range(deep + 2):  # one step down for each cell round; the floor of the hut stays over all but the first three
        x, z = ring[k % 8]
        h.put(x, -k - 1, z, "cobble")
        if k < 3:
            h.put(x, 0, z, AIR)
    h.put(-2, -deep - 1, 0, "torch")
    h.markers += [("work", "miner", (0, -deep - 2, 0)), ("shaft", "top", (0, 1, 4))]
    return h


def watchtower(lvl):
    """A guard house of stone: a chest, a shelf and a lantern, and where the guards gather in front."""
    h, w, d = shell("watchtower", lvl)
    hut(h, 0, 1, "watchtower")
    h.put(-w + 1, 1, 1, "chest"), h.put(w - 1, 1, 1, "v:shelf"), h.put(w - 1, 2, 1, "v:lantern"), h.put(-w + 1, 1, 2, "v:barrel")
    h.markers.append(("work", "guard", (0, 1, 2)))
    return h


def smithy(lvl):
    """A hearth for each smith on the left, a bench on the right, and a chest for the bars and the tools."""
    h, w, d = shell("smithy", lvl)
    hut(h, 0, 1, "smithy")
    h.put(-1, 1, 1, "chest"), h.put(1, 1, 1, "v:barrel"), h.put(1, 2, 1, "v:lantern")
    for i in range(lvl):
        h.put(-w + 1, 1, 2 + 2 * i, "furnace"), h.put(-w + 1, 1, 3 + 2 * i, "stone_slab")
        h.put(w - 1, 1, 2 + 2 * i, "crafting_table" if i == 0 else "v:table")
    if lvl == 3:  # a long bench in the middle, and the coal and the ore by the door
        h.put(-1, 1, 5, "stone_slab"), h.put(0, 1, 5, "crafting_table"), h.put(1, 1, 5, "stone_slab")
        h.put(-w + 1, 1, d - 1, "v:barrel"), h.put(w - 1, 1, d - 1, "v:barrel"), h.put(w - 1, 2, d - 1, "v:barrel"), h.put(w - 1, 1, 1, "v:shelf")
    beams(h, w, lvl)
    h.markers.append(("work", "smith", (0, 1, 2)))
    return h


def workshop(lvl):
    """Benches along the walls and planks in stacks."""
    h, w, d = shell("workshop", lvl)
    hut(h, 0, 1, "workshop")
    h.put(-1, 1, 1, "chest"), h.put(1, 1, 1, "stonecutter"), h.put(-w + 1, 1, 2, "crafting_table"), h.put(-w + 1, 1, 1, "v:shelf")
    for i in range(lvl):
        h.put(w - 1, 1, 2 + 2 * i, "v:table")
        h.put(-w + 1, 1, 3 + 2 * i, "oak_planks" if i % 2 == 0 else "spruce_planks")
    h.put(w - 1, 2, 2, "candle"), h.put(-w + 1, 2, 3, "oak_planks_slab")
    if lvl == 3:  # a bench to work at from both sides, and the finished wares
        h.put(-1, 1, 5, "v:table"), h.put(0, 1, 5, "stonecutter"), h.put(1, 1, 5, "v:table")
        h.box(-w + 1, -w + 1, 2, 2, 5, 7, "oak_planks_slab"), h.put(-w + 1, 1, d - 1, "v:stool"), h.put(w - 1, 1, d - 1, "v:barrel"), h.put(w - 1, 1, 1, "v:shelf")
    beams(h, w, lvl)
    h.markers.append(("work", "carpenter", (0, 1, 2)))
    return h


def barn(lvl):
    """The hut of the herder and a pen of grass beside it, with a door in front. The colony puts the animals there: the fence is two
    high, for they hop over one, and nothing in the pen can be stepped up on. The door stands between posts, for a fence does not
    join a door, and a hen slips through the gap."""
    h, w, d = shell("barn", lvl)
    hut(h, 0, 1, "barn")
    h.put(-1, 1, 1, "chest"), h.put(1, 1, 1, "hay"), h.put(-w + 1, 1, 2, "v:barrel"), h.put(-w + 1, 2, 2, "v:lantern"), h.put(w - 1, 1, 2, "hay"), h.put(w - 1, 2, 2, "hay") if lvl > 1 else None
    x0, x1, z0, z1 = w + 3, w + 5 + 2 * lvl, 0, 2 + 2 * lvl
    hs.yard(h, w + 1, x1 + 1, z0 - 1, z1 + 1)
    h.box(x0, x1, 1, 2, z0, z1, AIR)
    for x in range(x0 - 1, x1 + 2):
        for z in range(z0 - 1, z1 + 2):
            if x in (x0 - 1, x1 + 1) or z in (z0 - 1, z1 + 1):
                h.box(x, x, 1, 2, z, z, "v:fence")
    mid = (x0 + x1) // 2
    h.box(mid - 1, mid + 1, 1, 3, z1 + 1, z1 + 1, "spruce_log"), h.door(mid, 1, z1 + 1)
    h.put(w + 1, 1, z0 + 2, "hay")
    if lvl == 3:  # winter fodder, and a table for the herder
        h.box(-w + 1, -w + 1, 1, 2, 4, 6, "hay"), h.put(w - 1, 1, 5, "v:table"), h.put(w - 1, 1, 6, "v:stool"), h.put(w - 1, 1, d - 1, "v:barrel")
    beams(h, w, lvl)
    h.markers += [("field", "a", (x0, 1, z0)), ("field", "b", (x1, 1, z1)), ("work", "herder", (w + 1, 1, z0 + 1))]
    return h


def fishery(lvl):
    """The hut of the fisher, with racks for drying beside it."""
    h, w, d = shell("fishery", lvl)
    hut(h, 0, 1, "fishery")
    h.put(-1, 1, 1, "chest"), h.put(1, 1, 1, "v:barrel"), h.put(1, 2, 1, "v:lantern"), h.put(-w + 1, 1, 2, "v:barrel"), h.put(w - 1, 1, 2, "v:table")
    hs.yard(h, w + 1, w + 3, 0, d)
    for i in range(lvl):
        z = 1 + 2 * i
        h.box(w + 2, w + 2, 1, 2, z, z, "v:post"), h.put(w + 3, 1, z, "v:barrel")
    h.box(w + 2, w + 2, 3, 3, 1, 2 * lvl - 1, "spruce_planks_slab")
    if lvl > 1:  # the catch in barrels, and a table to gut it at
        h.put(-w + 1, 1, 4, "v:barrel"), h.put(-w + 1, 1, 5, "v:barrel"), h.put(w - 1, 1, 4, "v:shelf")
    if lvl == 3:
        h.box(-1, 1, 1, 1, 5, 5, "v:table"), h.put(0, 1, 6, "v:stool"), h.put(0, 2, 5, "candle"), h.put(-w + 1, 2, 4, "v:barrel")
        h.put(-w + 1, 1, d - 1, "v:shelf"), h.put(w - 1, 1, 6, "v:barrel"), h.put(w - 1, 1, d - 1, "chest")
    beams(h, w, lvl)
    h.markers.append(("work", "fisher", (w + 1, 1, 1)))
    return h


def school(lvl):
    """A lectern for the teacher and benches for the pupils."""
    h, w, d = shell("school", lvl)
    hut(h, 0, 1, "school")
    h.put(-1, 1, 1, "lectern"), h.put(-w + 1, 1, 1, "books"), h.put(w - 1, 1, 1, "chest"), h.put(-w + 1, 2, 1, "candle")
    for z in range(3, d - 1, 2):  # a table and a stool on both sides of the aisle
        for x in (-w + 1, w - 1):
            h.put(x, 1, z, "v:table"), h.put(x, 1, z + 1, "v:stool")
    if lvl == 3:
        h.put(-w + 1, 2, 3, "candle"), h.put(w - 1, 2, 3, "candle")
    beams(h, w, lvl)
    h.markers.append(("work", "teacher", (0, 1, 2)))
    return h


def university(lvl):
    """Books along the walls, tables to read at and benches for the experiments."""
    h, w, d = shell("university", lvl)
    hut(h, 0, 1, "university")
    h.put(-1, 1, 1, "lectern"), h.put(1, 1, 1, "chest"), h.put(-w + 1, 1, 1, "books"), h.put(w - 1, 1, 1, "books")
    h.put(-w + 1, 2, 1, "books"), h.put(w - 1, 2, 1, "books")
    for z in range(2, d - 1):
        h.put(-w + 1, 1, z, "books" if z % 2 == 0 else "v:table")
        h.put(w - 1, 1, z, "v:table" if z % 2 == 0 else "v:stool")
    h.put(w - 1, 2, 2, "candle"), h.put(-w + 1, 2, 3, "v:lantern")
    if lvl == 3:
        h.put(w - 1, 1, d - 1, "furnace")
    beams(h, w, lvl)
    h.markers.append(("work", "scholar", (0, 1, 2)))
    return h


# The town wall: pieces of 7 x 7 round the anchor, so that they fit each other on every side whichever way they are turned.
# `mid` is the line the wall follows, and the wall is a block thick on both sides of it (a palisade only stands on the line).
def rampart(name, lvl, mid):
    h = House("%s_%d" % (name, lvl))
    for x, z in {(x + i, z + k) for x, z in mid for i in (-1, 0, 1) for k in (-1, 0, 1)}:
        if max(abs(x), abs(z)) > 3:
            continue
        on = (x, z) in mid
        if lvl == 1:
            h.box(x, x, 1, 4, z, z, AIR)
            if on:
                h.put(x, 0, z, "cobble"), h.box(x, x, 1, 3, z, z, "spruce_log")
                if (x + z) % 2 == 0:
                    h.put(x, 4, z, "v:post")
            else:
                h.put(x, 0, z, "gravel")
            continue
        wall, top = ("cobble", 3) if lvl == 2 else ("stone_bricks", 4)
        h.box(x, x, 0, top, z, z, wall)
        h.box(x, x, top + 1, top + 2, z, z, AIR)
        if not on:  # the parapet, with gaps to look through
            h.put(x, top + 1, z, wall)
            if (x + z) % 2 == 1:
                h.put(x, top + 2, z, wall + "_slab" if lvl == 2 else wall)
    h.markers.append(("entrance", "", (0, 1, max(z for _, z in mid) + (1 if (0, 3) in mid else 2))))
    return h


def wall(lvl):
    return rampart("wall", lvl, {(x, 0) for x in range(-3, 4)})


def wall_corner(lvl):
    """From the left side to the front."""
    return rampart("wall_corner", lvl, {(x, 0) for x in range(-3, 1)} | {(0, z) for z in range(4)})


def wall_gate(lvl):
    """Three doors side by side under a beam, which the citizens open and beasts do not."""
    h = rampart("wall_gate", lvl, {(x, 0) for x in range(-3, 4)})
    for x in (-1, 0, 1):
        for z in (-1, 0, 1):
            h.put(x, 0, z, "gravel"), h.box(x, x, 1, 2, z, z, AIR)
        h.put(x, 0, 0, "cobble"), h.door(x, 1, 0), h.put(x, 3, 0, "oak_log")
    for x in (-2, 2):
        h.put(x, 5 if lvl == 1 else 3 + lvl, 0, "v:lantern")
        if lvl == 1:
            h.put(x, 4, 0, "oak_log")
    return h


def wall_tower(lvl):
    """A tower to look out from, with a ladder up and, from level 2, a way out on the wall on both sides."""
    h = House("wall_tower_%d" % lvl)
    wall = ("spruce_log", "cobble", "stone_bricks")[lvl - 1]
    way, deck = (0, 5) if lvl == 1 else (2 + lvl, 3 + 2 * lvl)  # where one stands on the wall, and the floor on top
    h.box(-3, 3, 0, deck, -3, 3, wall), h.box(-2, 2, 1, deck - 1, -2, 2, AIR)
    h.box(-2, 2, 0, 0, -2, 2, "spruce_planks"), h.box(-2, 2, deck, deck, -2, 2, "spruce_planks")
    h.box(-3, 3, deck + 1, deck + 2, -3, 3, AIR)
    for x in range(-3, 4):
        for z in range(-3, 4):
            if max(abs(x), abs(z)) == 3:
                h.put(x, deck + 1, z, wall if lvl > 1 else "v:fence")
                if lvl > 1 and (x + z) % 2 == 0:
                    h.put(x, deck + 2, z, wall)
    if way:
        h.box(-2, 2, way - 1, way - 1, -2, 2, "spruce_planks")
        for x in (-3, 3):
            h.box(x, x, way, way + 1, 0, 0, AIR)
    h.box(0, 0, 1, deck, -2, -2, "ladder")
    h.door(0, 1, 3), h.put(-2, 1, -2, "v:barrel"), h.put(2, 1, -2, "v:lantern"), h.put(2, deck + 1, 2, "v:lantern")
    h.markers.append(("entrance", "", (0, 1, 4)))
    return h


def export(h):
    """The house as the structure tool writes it."""
    c = h.c
    xs, ys, zs = zip(*c)
    x0, x1, y0, y1, z0, z1 = min(xs), max(xs), min(ys), max(ys), min(zs), max(zs)
    keys = {}
    for p in sorted(c, key=lambda p: (p[1], p[2], p[0])):
        b = block(c[p])
        if b != AIR and b not in keys:
            keys[b] = CHARS[len(keys)]
    layers = [["".join((AIR if block(c[(x, y, z)]) == AIR else keys[block(c[(x, y, z)])]) if (x, y, z) in c else " " for x in range(x0, x1 + 1))
               for z in range(z0, z1 + 1)] for y in range(y0, y1 + 1)]
    at = lambda p: [p[0] - x0, p[1] - y0, p[2] - z0]
    marks = []
    for kind, name, p in h.markers:
        if kind not in ("bed", "store", "field"):  # a place to stand: free, with something under it
            assert block(c.get(p, AIR)) == AIR and block(c.get((p[0], p[1] - 1, p[2]), "stone")) != AIR, (h.id, kind, name, p)
        m = {"type": kind, "at": at(p), "dir": "n" if kind == "bed" else "s"}
        marks.append({**m, "name": name} if name else m)
    return {"structures": [{"id": h.id, "palette": {k: b for b, k in keys.items()}, "layers": layers, "anchor": at((0, 1, 0)), "turn_blocks": True,
                            "requires": sorted({b.split(":")[0] for b in keys} - {"base"}), "markers": marks}]}


def main():
    for draw in (townhall, residence, builder, warehouse, forester, farm, kitchen, mine, watchtower, smithy, workshop, barn, fishery, school, university, wall, wall_corner, wall_gate, wall_tower):
        for lvl in (1, 2, 3):
            h = draw(lvl)
            f = OUT / (h.id + ".json")
            if f.exists():
                print("kept     %s (delete the file to draw it again)" % f.name)
                continue
            s = export(h)
            f.write_text(json.dumps(s, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
            st = s["structures"][0]
            print("written  %-16s %2d x %2d x %2d, %d kinds of block, %d markers" % (f.name, len(st["layers"][0][0]), len(st["layers"]), len(st["layers"][0]), len(st["palette"]), len(st["markers"])))


if __name__ == "__main__":
    main()
