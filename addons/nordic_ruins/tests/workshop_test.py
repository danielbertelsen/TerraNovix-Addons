#!/usr/bin/env python3
"""A building that goes to the workshop and back untouched is the same building, and a changed one gets the change:
   python3 tests/workshop_test.py"""
import contextlib
import copy
import io
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import build  # noqa: E402
import kit  # noqa: E402
import workshop  # noqa: E402


def exported(h):
    """What the game writes: the ground of the workshop and the air are in the file too."""
    d = workshop.to_file(h)
    ay, pal = d["anchor"][1], d["palette"]
    pal.update({"Æ": "base:stone", "Ø": "base:deepstone"})
    d["layers"] = [["".join(("Æ" if 8 - ay + y >= 4 else "Ø") if ch == " " and y < ay else "." if ch == " " else ch for ch in row) for row in layer]
                   for y, layer in enumerate(d["layers"])]
    return d


with contextlib.redirect_stdout(io.StringIO()):
    hs = [kit.tidy(h) for h in build.all_ruins()]
for h in hs:
    assert kit.lua(copy.deepcopy(h)) == kit.lua(workshop.from_file(copy.deepcopy(h), exported(h))), h.id

h = next(h for h in hs if h.id == "cabin_0")
d = exported(h)
x, y, z = d["anchor"]
row = d["layers"][y + 1][z]
d["palette"]["Å"] = "base:chest"
d["layers"][y + 1][z] = row[:x] + "Å" + row[x + 1:]
d["contents"] = [{"at": [x, y + 1, z], "items": [{"item": "base:diamond", "count": 3, "slot": 0}]}]
text = kit.lua(workshop.from_file(copy.deepcopy(h), d))
assert 'items = { { item = "base:diamond", count = 3 } }' in text and text.count("table =") == len(h.contents), text
print("OK: %d buildings" % len(hs))
