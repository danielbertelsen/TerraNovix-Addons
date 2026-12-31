"""Trollhallen fra Nordic Ruins, bygd av addonens egne tegninger (drawn_*.lua) i en steinkloss utenfor dalen."""
import re
from pathlib import Path

import scener

SRC = Path(__file__).resolve().parents[2] / "addons" / "nordic_ruins" / "src" / "depths"
D, N = "nordic_ruins:", "nordic_biomes:"
# bokstavene som i looks.lua
COMMON = {"C": "base:chest", "O": "base:chest", "T": "base:torch", "P": "base:pebbles", "b": D + "bones", "D": D + "bones_re", "s": D + "skull", "k": D + "bone_block",
          "u": D + "urn", "G": D + "gold_heap", "B": D + "fire_bowl", "F": D + "fire_pit", "x": D + "rubble", "W": D + "cobweb", "y": D + "fur_bed", "M": D + "hanging_meat",
          "j": D + "bars", "J": D + "bars_re", "K": D + "cauldron", "v": D + "rune_stone", "V": D + "rune_stone_re", "A": D + "tomb", "h": D + "hanging_lantern",
          "d": "base:dirt", "e": "base:gravel", ".": "base:air"}
TROLL = dict(COMMON, f="base:dirt", g="base:gravel", a=N + "cave_moss", l="base:spruce_log", w="base:spruce_planks", r="base:fern", H=N + "hanging_roots",
             L=N + "glow_mushroom", c="base:crafting_table")
TROLL["#"] = "base:stone"
Y = scener.Y
AT = (-60, -420)


def layers(file, part):
    text = (SRC / file).read_text(encoding="utf-8")
    body = re.search(r"^D\.%s = (.*?)(?=^D\.|^return)" % part, text, re.S | re.M).group(1)
    return [s.strip("\n").split("/") for s in re.findall(r'"([^"]*/[^"]*)"', body)]


def room(file, part, look, x0, z0):
    plan = layers(file, part)
    deep, wide = len(plan[0]), max(len(r) for r in plan[0])
    out = {(x0 + x, Y + y, z0 + z): "base:stone" for y in range(-1, len(plan) + 2) for z in range(-2, deep + 2) for x in range(-2, wide + 2)}
    for y, rows in enumerate(plan):
        for z, row in enumerate(rows):
            out.update({(x0 + x, Y + y, z0 + z): look[c] for x, c in enumerate(row) if c != " "})
    return [[*at, block] for at, block in out.items()]


def steps():
    x, z = AT
    return [["stand", [x + 15, Y + 40, z + 20]], ["wait", 6], ["blocks", room("drawn_troll.lua", "throne", TROLL, x, z)]]
