"""The buildings to and from the building workshop of the game (docs/Byggeverksted.md in TerraNovix).

  python3 tools/workshop.py <folder>    writes every building as <folder>/nordic_ruins/<id>.json

Put the folder in Documents/TerraNovix/Strukturer, open a building in the workshop (with Nordic Building Blocks and Nordic Depths on),
change it and export it under the same name. The exported file goes in edited/<id>.json here, and build.py uses it from then on: the
loot, the blocks to use without the other addons, and what the building leaves alone in the land are kept from the drawn one."""
import copy
import json
import re
import sys

import kit
from kit import AIR, HERE, hk

EDITED = HERE.parent / "edited"
BEDROCK = "base:core_bedrock"              # the bottom of the world, which a deep cellar reaches in the workshop
FLOOR = ("base:stone", "base:deepstone", BEDROCK)  # what the ground of the workshop is made of


def full(b):
    return hk.names(b)[0]


def level(h):
    """The cells with their footing, the floor at 0."""
    h = copy.deepcopy(h)
    kit.lua(h)
    up = h.up
    return {(x, y - up, z): b for (x, y, z), b in h.c.items()}


def middle(h):
    xs, zs = [p[0] for p in h.c], [p[2] for p in h.c]
    return getattr(h, "ax", (min(xs) + max(xs)) // 2), getattr(h, "az", (min(zs) + max(zs)) // 2)


def to_file(h):
    c = level(h)
    lo, hi = [min(p[i] for p in c) for i in range(3)], [max(p[i] for p in c) for i in range(3)]
    ids = sorted({full(b) for b in c.values()} - {AIR})
    key = dict(zip(ids, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&*+,-/:;<=>?@^_|~"), **{AIR: "."})
    assert len(key) == len(ids) + 1, h.id
    at = lambda p: [p[i] - lo[i] for i in range(3)]
    ax, az = middle(h)
    return {"id": h.id, "palette": {key[b]: b for b in ids},
            "layers": [["".join(key[full(c[(x, y, z)])] if (x, y, z) in c else " " for x in range(lo[0], hi[0] + 1)) for z in range(lo[2], hi[2] + 1)]
                       for y in range(lo[1], hi[1] + 1)],
            "anchor": at((ax, 1, az)), "turn_blocks": True, "requires": sorted({b.split(":")[0] for b in ids} - {"base"}),
            "markers": [{"type": k, "name": n, "at": at(p), "dir": "n"} for k, n, p in h.markers]}


def from_file(h, d):
    """The House `h` as it is in the exported file `d`."""
    old, (ax, az) = level(h), middle(h)
    loot = dict(h.contents)
    fancy = {}
    for short, ids in hk.FANCY.items():
        fancy.setdefault(ids[0], short)

    def short(i):
        cut = next((i.index(s) for s in ("_slab", "_stair") if s in i), len(i))
        if i[:cut] in fancy:
            return fancy[i[:cut]] + i[cut:]
        if i.startswith("base:"):
            return i[5:] if hk.names(i[5:]) == (i,) else i
        if i not in hk.FANCY:
            print("  %s: %s is not there without its addon (air instead)" % (h.id, i))
            hk.FANCY[i] = (i, AIR)
        return i

    to = lambda x, y, z: (x - d["anchor"][0] + ax, y - d["anchor"][1] + 1, z - d["anchor"][2] + az)
    # bars and walls that have joined their neighbours, and water that has run out of the well
    plain = {ch: AIR if re.search("water_f", b) else re.sub(r"(iron_bars|_wall|_fence)_c[nesw]+$", r"\1", b) for ch, b in d["palette"].items()}
    new = {to(x, y, z): plain.get(ch, AIR) for y, layer in enumerate(d["layers"]) for z, row in enumerate(layer) for x, ch in enumerate(row) if ch != " "}

    def covered(cells):  # under a block of the building
        top = {}
        for (x, y, z), b in cells.items():
            if b != AIR and not (y <= 0 and b in FLOOR and (x, y, z) not in old):
                top[(x, z)] = max(y, top.get((x, z), y))
        return lambda p: p[1] < top.get((p[0], p[2]), -99)
    was, now = covered(old), covered(new)
    c = {}
    for p, i in new.items():
        if p in old:
            c[p] = old[p] if i in (full(old[p]), BEDROCK) else AIR if i == AIR else short(i)
        elif i == AIR:  # the land stands there, unless this is a new room
            if now(p) and not was(p):
                c[p] = AIR
        elif not (p[1] <= 0 and i in FLOOR):
            c[p] = short(i)
    h.c, h.ax, h.az = c, ax, az
    h.items = {to(*e["at"]): e["items"] for e in d.get("contents", []) if e.get("items")}
    usual = max(sorted(loot.values()), key=list(loot.values()).count) if loot else "home"
    h.contents = {p: loot.get(p, usual) for p in [*loot, *(q for q in c if q not in loot)] if c.get(p) == "chest"}
    h.secrets = tuple(h.contents)
    h.markers = [(m["type"], m.get("name", ""), to(*m["at"])) for m in d.get("markers", [])]
    return h


def edited(h):
    f = EDITED / (h.id + ".json")
    if not f.exists():
        return h
    print("  %s: from edited/" % h.id)
    return from_file(h, json.loads(f.read_text(encoding="utf-8"))["structures"][0])


if __name__ == "__main__":
    import build
    from pathlib import Path
    out = Path(sys.argv[1]) / "nordic_ruins"
    out.mkdir(parents=True, exist_ok=True)
    for ruin in build.finished():
        (out / (ruin.id + ".json")).write_text(json.dumps({"structures": [to_file(ruin)]}, indent=1) + "\n", encoding="utf-8")
    print("%d buildings in %s" % (len(list(out.glob("*.json"))), out))
