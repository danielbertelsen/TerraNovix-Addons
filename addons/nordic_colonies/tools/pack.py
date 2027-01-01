#!/usr/bin/env python3
"""Collects structures/*.json (one structure each, as the structure tool exports them) into structures.lua and plans.lua.
    python3 tools/pack.py <out folder, normally src>
Only reads the structure files. Checks what the game would refuse: rows of one length, known palette letters, markers inside."""
import json
import sys
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent / "structures"


def check(name, s):
    assert s["id"] == name, "%s: id is %r, the file name must be the id" % (name, s["id"])
    layers, pal = s["layers"], s["palette"]
    depth, width = len(layers[0]), len(layers[0][0])
    assert max(width, depth, len(layers)) <= 128, name + ": more than 128 a side"
    for y, layer in enumerate(layers):
        assert len(layer) == depth and all(len(r) == width for r in layer), "%s: layer %d is not %d x %d" % (name, y, width, depth)
        for r in layer:
            for ch in r:
                assert ch in pal or ch in ". ", "%s: layer %d uses %r, not in the palette" % (name, y, ch)
    for m in s.get("markers", []):
        x, y, z = m["at"]
        assert -4 <= x < width + 4 and 0 <= y < len(layers) and -4 <= z < depth + 4, "%s: marker %s is outside" % (name, m)
    assert len(s["anchor"]) == 3, name


def check_way_out(name, s):
    """Whoever stands on the floor must find the way to the entrance, by the rules of the game's route search (core/mobs/mob_path.cpp):
    two cells high, one step up at a time, every block but a door or a gate is in the way (also a carpet, which is stepped up on),
    and nobody gets over a fence."""
    layers, pal = s["layers"], s["palette"]
    depth, width = len(layers[0]), len(layers[0][0])
    start = tuple(next(m["at"] for m in s["markers"] if m["type"] == "entrance"))
    floor = start[1]

    def free(x, y, z):
        if y >= len(layers) or not (0 <= x < width and 0 <= z < depth):
            return y >= floor
        ch = layers[y][z][x]
        return y >= floor if ch == " " else ch == "." or "door_" in pal[ch] or ":gate_" in pal[ch]

    def fence(x, y, z):
        return 0 <= y < len(layers) and 0 <= x < width and 0 <= z < depth and layers[y][z][x] not in ". " and "fence" in pal[layers[y][z][x]]

    def body(x, y, z):
        return free(x, y, z) and free(x, y + 1, z)

    def stand(x, y, z):
        return body(x, y, z) and not free(x, y - 1, z) and not fence(x, y - 1, z)

    def steps(x, y, z):
        for x1, z1 in ((x + 1, z), (x - 1, z), (x, z + 1), (x, z - 1)):
            if not (-1 <= x1 <= width and -1 <= z1 <= depth):
                continue
            if stand(x1, y, z1):
                yield x1, y, z1
            elif stand(x1, y + 1, z1) and free(x, y + 2, z):
                yield x1, y + 1, z1
            elif body(x1, y, z1):
                for down in (1, 2, 3):
                    if not body(x1, y - down, z1):
                        break
                    if stand(x1, y - down, z1):
                        yield x1, y - down, z1
                        break

    for z in range(depth):
        for x in range(width):
            if not stand(x, floor, z):
                continue
            seen, todo = {(x, floor, z)}, [(x, floor, z)]
            while todo and start not in seen:
                new = [n for n in steps(*todo.pop()) if n not in seen]
                seen.update(new)
                todo += new
            assert start in seen, "%s: no way out to the entrance from %s" % (name, [x, floor, z])


def lua(v):
    if isinstance(v, dict):
        return "{" + ",".join("[%s]=%s" % (lua(k), lua(x)) for k, x in v.items()) + "}"
    if isinstance(v, list):
        return "{" + ",".join(map(lua, v)) + "}"
    if isinstance(v, bool):
        return "true" if v else "false"
    return json.dumps(v, ensure_ascii=False)


def main():
    folder = Path(sys.argv[1])
    out = []
    for f in sorted(SRC.glob("*.json")):
        ss = json.loads(f.read_text(encoding="utf-8"))["structures"]
        assert len(ss) == 1, f.name + ": one structure per file"
        check(f.stem, ss[0])
        check_way_out(f.stem, ss[0])
        out.append(ss[0])
    (folder / "structures.lua").write_text("-- Made by tools/pack.py from structures/. Do not edit.\nreturn {\n" + "".join("  " + lua(s) + ",\n" for s in out) + "}\n", encoding="utf-8")
    # plans.lua: what the colony must know of each structure, in blocks from the anchor (x to the right, z to the front)
    rows = []
    for st in out:
        ax, ay, az = st["anchor"]
        at = lambda kind: [[m["at"][0] - ax, m["at"][1] - ay, m["at"][2] - az] for m in st["markers"] if m["type"] == kind]
        door = at("entrance")[0]
        assert door[0] == 0 and door[1] == 0, st["id"] + ": the entrance must lie straight in front of the anchor"
        size = [len(st["layers"][0][0]), len(st["layers"]), len(st["layers"][0])]
        row = "front = %d, box = { %d, %d, %d, %d, %d, %d }" % (door[2], -ax, -ay, -az, size[0] - 1 - ax, size[1] - 1 - ay, size[2] - 1 - az)
        if at("field"):
            row += ", field = { %d, %d, %d, %d, %d, %d }" % tuple(at("field")[0] + at("field")[1])
        if at("shaft"):
            row += ", dig = { %d, %d, %d }" % tuple(at("work")[0])
        wet = [k for k, b in st["palette"].items() if b == "base:water"]
        for y, layer in enumerate(st["layers"]):
            for z, r in enumerate(layer):
                for x, ch in enumerate(r):
                    if ch in wet:  # one cell: the last one wins
                        water = ", water = { %d, %d, %d }" % (x - ax, y - ay, z - az)
        row += water if wet else ""
        rows.append('  ["%s"] = { %s },' % (st["id"], row))
    (folder / "plans.lua").write_text("-- Made by tools/pack.py from structures/. Do not edit.\nreturn {\n" + "\n".join(rows) + "\n}\n", encoding="utf-8")
    print("%d structures -> %s" % (len(out), folder))


if __name__ == "__main__":
    main()
