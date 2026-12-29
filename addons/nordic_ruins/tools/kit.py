"""The drawing kit of Nordic Ruins: ageing, footing, big roofs, stairs, towers, and the walk that shows every chest can be reached.
House (walls, small roofs, chests, the Lua writer) is the one of Nordic Villages, tools only."""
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
    # furniture that is left out without the addon
    "books": (BB + "bookshelf", "base:oak_planks"), "candle": (BB + "candle", AIR), "chain": (BB + "chain", AIR), "iron_bars": (BB + "iron_bars", AIR),
    "table": (BB + "table_oak", "base:oak_planks_slab"), "bench": (BB + "bench_spruce", "base:spruce_planks_slab"), "shelf": (BB + "shelf_oak", AIR), "hay": (BB + "hay_bale", AIR),
    "red_cloth": (BB + "wool_red", AIR), "red_carpet": (BB + "carpet_red", AIR), "blue_carpet": (BB + "carpet_blue", AIR), "lectern": (BB + "lectern", "base:crafting_table"),
    "urn": (ND + "urn", AIR), "tomb": (ND + "tomb", "base:stone_slab"), "skull": (ND + "skull", AIR), "gold": (ND + "gold_heap", AIR), "pot": (ND + "cauldron", AIR),
    "gblock": (BB + "granite_bricks", "base:granite"), "chiseled": (BB + "chiseled_stone_bricks", "base:stone_bricks"), "stained": (BB + "glass_blue", "base:glass"),
})
AGED = {"stone_bricks": ("mbrick", "cbrick"), "cobble": ("mossy",)}
PLANTS = ("fern", "tall_grass", "short_grass", "twig")


def decay(h, seed, holes, age=0.25, keep=(), rad=(1.2, 2.8), loose=.12, floors=()):
    """Time: holes are knocked into what stands (the higher, the more), stones turn mossy and cracked, what hangs free falls,
    rubble lies where it fell, plants grow in and cobwebs hang in the corners. Chests and the cells in `keep` stay,
    and nearly all of the storeys at the heights `floors`: what stood on them can still be reached."""
    r = random.Random(seed)
    safe = set(keep) | set(h.contents) | {(x, y - 1, z) for x, y, z in h.contents} | {p for p, b in h.c.items() if b.startswith("bed")}
    solid = lambda p: h.c.get(p, AIR) != AIR
    top = max(y for _, y, _ in h.c)
    fallen = []
    high = sorted(p for p in h.c if p[1] >= 2 and solid(p))
    for _ in range(holes):
        if not high:
            break
        cx, cy, cz = max(r.sample(high, min(3, len(high))), key=lambda p: p[1])
        size = r.uniform(*rad)
        for p in high:
            if (p[0] - cx) ** 2 + (p[1] - cy) ** 2 + (p[2] - cz) ** 2 <= size * size and p not in safe and solid(p) and r.random() < (.06 if p[1] in floors else .85):
                h.c[p] = AIR
                fallen.append(p)
    for p in high:  # loose blocks near the top
        if p not in safe and p[1] not in floors and solid(p) and r.random() < loose * p[1] / top:
            h.c[p] = AIR
    # what no longer hangs on to the ground falls too
    seen = {p for p in h.c if p[1] == 0 and solid(p)}
    todo = list(seen)
    while todo:
        x, y, z = todo.pop()
        near = [(x + 1, y, z), (x - 1, y, z), (x, y + 1, z), (x, y - 1, z), (x, y, z + 1), (x, y, z - 1)]
        if floors and "stair" in hk.names(h.c[(x, y, z)])[-1]:  # a big roof holds although one row is broken: steps count as joined
            near += [(x + dx, y + dy, z + dz) for dy in (-1, 1) for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        for q in near:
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
        if (y >= 2 or y < 0) and free((x, y, z)) and solid((x, y + 1, z)) and (solid((x - 1, y, z)) or solid((x + 1, y, z))) \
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


FOOT = 3  # layers under the floor, so a building on a slope stands on something
EARTH = ("dirt", "grass", "moss", "gravel", "deepstone", "farmland", "water")


def lua(h):
    """The House as Lua, with its own footing. (The core's `foundation` also fills under the eaves: stone pillars.)"""
    for (x, y, z), b in [(p, b) for p, b in h.c.items() if p[1] == 0 and b != AIR]:
        for k in range(1, FOOT + 1):
            h.c.setdefault((x, -k, z), "dirt" if b in EARTH else "cobble")
    up = h.up = -min(y for _, y, _ in h.c)
    items = {(x, y + up, z): i for (x, y, z), i in getattr(h, "items", {}).items()}
    h.c = {(x, y + up, z): b for (x, y, z), b in h.c.items()}
    h.contents = {(x, y + up, z): t for (x, y, z), t in h.contents.items()}
    h.markers = [(k, n, (x, y + up, z)) for k, n, (x, y, z) in h.markers]
    text = re.sub(r"(anchor = \{\d+,)1,", lambda m: m.group(1) + "%d," % (up + 1), h.lua(), count=1)
    x0, z0 = min(p[0] for p in h.c), min(p[2] for p in h.c)
    for (x, y, z), its in items.items():  # a chest filled by hand in the workshop
        a = "at = {%d,%d,%d}, " % (x - x0, y, z - z0)
        inner = ", ".join('{ item = "%s", count = %d }' % (i["item"], i.get("count", 1)) for i in its)
        text = re.sub(re.escape(a) + r'table = "[^"]*"', lambda m: a + "items = { %s }" % inner, text, count=1)
    return text


# --- big buildings -----------------------------------------------------------------------------------------------------------------

STEP = {"n": (0, -1), "s": (0, 1), "e": (1, 0), "w": (-1, 0)}


class Big(House):
    """A House whose boxes may be given from either side (x), so left and right can share a line."""

    def box(self, x0, x1, *rest):
        super().box(min(x0, x1), max(x0, x1), *rest)


def flight(h, x, z, y, d, n, mat, w=1, fill="cobble"):
    """Stairs of n steps towards d, w wide (to the right seen from the north, or down seen from the west). The first step stands at height y;
    the way over it is cleared, also through the floor above. n = the height of the storey: the last step lies in that floor."""
    dx, dz = STEP[d]
    keep = set()
    for k in range(n):
        for s in range(w):
            cx, cz = x + dx * k + abs(dz) * s, z + dz * k + abs(dx) * s
            for yy in range(y, y + k):
                h.put(cx, yy, cz, fill)
            h.put(cx, y + k, cz, stair(mat, d))
            for yy in range(y + k + 1, y + k + 4):
                h.put(cx, yy, cz, AIR)
            keep |= {(cx, yy, cz) for yy in range(y, y + k + 4)}
            if k == n - 1:
                keep.add((cx + dx, y + k, cz + dz))
    return keep


def ladder(h, x, z, y0, y1, side):
    """A ladder on the wall towards `side`, from y0 to y1."""
    dx, dz = STEP[side]
    for y in range(y0, y1 + 1):
        h.put(x, y, z, "ladder" if side == "n" else "ladder_" + side)
    return {(x + dx * k, y, z + dz * k) for y in range(y0, y1 + 1) for k in (0, 1)} | {(x, y1 + 1, z), (x, y1 + 2, z)}


def shell(h, x0, x1, z0, z1, y0, y1, b):
    for x in range(x0, x1 + 1):
        for z in range(z0, z1 + 1):
            if x in (x0, x1) or z in (z0, z1):
                h.box(x, x, y0, y1, z, z, b)


def vault(h, x0, x1, z0, z1, y0, y1, wall="stone_bricks", floor="cobble"):
    """A room under the ground: the outer measures."""
    h.box(x0, x1, y0, y1, z0, z1, wall)
    h.box(x0 + 1, x1 - 1, y0, y0, z0 + 1, z1 - 1, floor)
    h.box(x0 + 1, x1 - 1, y0 + 1, y1 - 1, z0 + 1, z1 - 1, AIR)


def facade(h, x0, x1, z0, z1, y, high, wall, post, step=4, tall=2, glass="glass", r=None):
    """The outer walls of one storey: posts, and windows between them (every fourth pane is gone)."""
    for x in range(x0, x1 + 1):
        for z in range(z0, z1 + 1):
            on_x, on_z = x in (x0, x1), z in (z0, z1)
            if not (on_x or on_z):
                continue
            i = 0 if on_x and on_z else (z - z0 if on_x else x - x0) % step
            h.box(x, x, y, y + high - 1, z, z, post if i == 0 else wall)
            end = min(z - z0, z1 - z) if on_x else min(x - x0, x1 - x)
            if i == step // 2 and end > 1:
                for yy in range(y + 1, y + 1 + tall):
                    h.put(x, yy, z, AIR if r and r.random() < .25 else glass)


def roof(h, wings, y, mat, trim, fill):
    """One roof over several wings (x0, x1, z0, z1, axis of the ridge) with walls up to y - 1: valleys where they meet, air inside."""
    best = {}
    for x0, x1, z0, z1, axis in wings:
        w0, w1, l0, l1 = (x0, x1, z0, z1) if axis == "z" else (z0, z1, x0, x1)
        up, dn = ("e", "w") if axis == "z" else ("s", "n")
        for w in range(w0 - 1, w1 + 2):
            for l in range(l0 - 1, l1 + 2):
                a, b = w - (w0 - 1), (w1 + 1) - w
                m = trim if l in (l0 - 1, l1 + 1) else mat
                p = (w, l) if axis == "z" else (l, w)
                top = y - 1 + min(a, b)
                if p not in best or top > best[p][0]:
                    best[p] = (top, m + "_slab" if a == b else stair(m, up if a < b else dn))
    for (x, z), (top, b) in best.items():
        inside = any(x0 < x < x1 and z0 < z < z1 for x0, x1, z0, z1, _ in wings)
        on = any(x0 <= x <= x1 and z0 <= z <= z1 for x0, x1, z0, z1, _ in wings)
        for yy in range(y, top):
            if on:
                h.put(x, yy, z, AIR if inside else fill)
        h.put(x, top, z, b)


def round_tower(h, cx, cz, r, y1, wall, floors=(), cone=None, y0=0, foot="cobble", bands=()):
    """A round tower with walls from y0 to y1, floors at the given heights and a pointed roof (or battlements)."""
    lim = r * r + r * .6
    inner = (r - 1) ** 2 + (r - 1) * .6
    for x in range(-r - 1, r + 2):
        for z in range(-r - 1, r + 2):
            d = x * x + z * z
            if d <= lim:
                for y in range(y0, y1 + 1):
                    b = AIR if d <= inner else "chiseled" if y in bands else foot if y < 2 else wall
                    if d <= inner and (y == y0 or y in floors):
                        b = "cobble" if y == y0 else "spruce_planks"
                    h.put(cx + x, y, cz + z, b)
                if not cone and d > inner and (x + z) % 2 == 0:
                    h.put(cx + x, y1 + 1, cz + z, wall)
    if cone:
        y, rr = y1 + 1, r + 1.0
        while rr > 0:
            for x in range(-r - 2, r + 3):
                for z in range(-r - 2, r + 3):
                    d = (x * x + z * z) ** .5
                    if d <= rr + .3:
                        h.put(cx + x, y, cz + z, cone if d > rr - 1.4 else AIR)
            y, rr = y + 1, rr - .62
        h.put(cx, y, cz, "stone_brick_wall")


def crumble(h, seed, low, high, scale=8, keep=()):
    """Walls that have come down: everything over a rolling line between the heights low and high is gone."""
    r = random.Random(seed)
    grid = {}
    at = lambda i, j: grid.setdefault((i, j), r.random())
    for x in range(min(p[0] for p in h.c), max(p[0] for p in h.c) + 1):
        for z in range(min(p[2] for p in h.c), max(p[2] for p in h.c) + 1):
            i, j, u, v = x // scale, z // scale, x % scale / scale, z % scale / scale
            n = (at(i, j) * (1 - u) + at(i + 1, j) * u) * (1 - v) + (at(i, j + 1) * (1 - u) + at(i + 1, j + 1) * u) * v
            line = low + (high - low) * min(1, max(0, 1.6 * n - .3)) + r.choice((0, 0, 1))
            for y in range(int(line) + 1, 64):
                if h.c.get((x, y, z), AIR) != AIR and (x, y, z) not in keep:
                    h.c[(x, y, z)] = AIR


def mirror(h):
    """Left to right."""
    turn = lambda b: b[:-1] + {"e": "w", "w": "e"}[b[-1]] if b[-2:] in ("_e", "_w") else b[:-1] + {"e": "w", "w": "e"}[b[-1]] if b.startswith("bed_") and b[-1] in "ew" else b
    h.c = {(-x, y, z): turn(b) for (x, y, z), b in h.c.items()}
    h.contents = {(-x, y, z): t for (x, y, z), t in h.contents.items()}
    h.markers = [(k, n, (-x, y, z)) for k, n, (x, y, z) in h.markers]
    return h


THIN = ("ladder", "web", "rubble", "bones", "candle", "red_carpet", "blue_carpet", "pebbles", "chain") + PLANTS


def reached(h):
    """The cells one can stand in, on foot from outside: a step up, a drop of three, ladders."""
    get = lambda p: h.c.get(p, "earth" if p[1] <= 0 else AIR)
    open_ = lambda p: get(p) == AIR or get(p).startswith("ladder") or get(p) in THIN
    lad = lambda p: get(p).startswith("ladder")
    body = lambda p: open_(p) and open_((p[0], p[1] + 1, p[2]))
    held = lambda p: lad(p) or lad((p[0], p[1] - 1, p[2])) or not open_((p[0], p[1] - 1, p[2]))
    xs, zs = [p[0] for p in h.c], [p[2] for p in h.c]
    x0, x1, z0, z1 = min(xs) - 1, max(xs) + 1, min(zs) - 1, max(zs) + 1
    todo = [(x, 1, z) for x in range(x0, x1 + 1) for z in (z0, z1)] + [(x, 1, z) for z in range(z0, z1 + 1) for x in (x0, x1)]
    seen = set(todo)
    while todo:
        x, y, z = todo.pop()
        nxt = [(x, y + 1, z)] if lad((x, y, z)) and open_((x, y + 2, z)) else []
        if open_((x, y - 1, z)):
            nxt.append((x, y - 1, z))
        for dx, dz in STEP.values():
            q = (x + dx, y, z + dz)
            if not (x0 <= q[0] <= x1 and z0 <= q[2] <= z1):
                continue
            if body(q):
                for k in range(4):
                    if held((q[0], y - k, q[2])):
                        nxt.append((q[0], y - k, q[2]))
                        break
                    if not open_((q[0], y - k - 1, q[2])):
                        break
            elif open_((x, y + 2, z)) and body((q[0], y + 1, q[2])):
                nxt.append((q[0], y + 1, q[2]))
        for q in nxt:
            if q not in seen:
                seen.add(q)
                todo.append(q)
    return seen


def tidy(h):
    """A chest nobody can walk to is taken out, unless it is meant to be dug for (`secret` in h.secrets, or under the floor)."""
    seen = reached(h)
    for (x, y, z), t in list(h.contents.items()):
        if h.c.get((x, y, z)) != "chest":
            print("  %s: the chest at %s fell with the floor" % (h.id, (x, y, z)))
            del h.contents[(x, y, z)]
            continue
        if y == 0 or (x, y, z) in getattr(h, "secrets", ()):
            continue
        if not any((x + dx, y + dy, z + dz) in seen for dx in (-1, 0, 1) for dz in (-1, 0, 1) for dy in (-1, 0, 1)):
            print("  %s: the chest at %s cannot be reached, left out" % (h.id, (x, y, z)))
            del h.contents[(x, y, z)]
            h.c[(x, y, z)] = AIR
    for m in list(h.markers):
        if m[2] not in seen:
            print("  %s: the lair at %s cannot be reached, left out" % (h.id, m[2]))
            h.markers.remove(m)
    return h
