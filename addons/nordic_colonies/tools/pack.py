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
        rows.append('  ["%s"] = { %s },' % (st["id"], row))
    (folder / "plans.lua").write_text("-- Made by tools/pack.py from structures/. Do not edit.\nreturn {\n" + "\n".join(rows) + "\n}\n", encoding="utf-8")
    print("%d structures -> %s" % (len(out), folder))


if __name__ == "__main__":
    main()
