#!/usr/bin/env python3
"""Collects structures/*.json (one structure each, as the structure tool exports them) into one worldgen.json for the addon.
    python3 tools/pack.py <out/worldgen.json>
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


def main():
    out = []
    for f in sorted(SRC.glob("*.json")):
        ss = json.loads(f.read_text(encoding="utf-8"))["structures"]
        assert len(ss) == 1, f.name + ": one structure per file"
        check(f.stem, ss[0])
        out.append(ss[0])
    Path(sys.argv[1]).write_text(json.dumps({"structures": out}, ensure_ascii=False) + "\n", encoding="utf-8")
    # plans.lua beside it: how far the door lies in front of the anchor, so that a building site can stand where the door will be
    rows = []
    for st in out:
        door = next(m["at"] for m in st["markers"] if m["type"] == "entrance")
        assert door[0] == st["anchor"][0] and door[1] == st["anchor"][1], st["id"] + ": the entrance must lie straight in front of the anchor"
        rows.append('  ["%s"] = %d,' % (st["id"], door[2] - st["anchor"][2]))
    Path(sys.argv[1]).with_name("plans.lua").write_text("-- Made by tools/pack.py from structures/. Do not edit.\nreturn {\n" + "\n".join(rows) + "\n}\n", encoding="utf-8")
    print("%d structures -> %s" % (len(out), sys.argv[1]))


if __name__ == "__main__":
    main()
