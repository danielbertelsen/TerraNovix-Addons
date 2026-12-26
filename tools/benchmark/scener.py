"""Scenene til benchmarken: hver funksjon gir en beskrivelse bygg.gd kan bygge, hva som skal inn i addonens lagrede data
etterpå, og hvordan verdenen måles. Alt regnes ut herfra uten tilfeldigheter, så verdenen blir lik hver gang."""
import json
import math
from pathlib import Path

ADDONS = Path(__file__).resolve().parents[2] / "addons"
RULES = {"mode": "creative", "cheats": True, "noclip": True, "mobs_passive": False, "mobs_hostile": False,
         "day_speed": 0.0, "hunger": 0.0, "wind_items": False}
Y = 32  # første luftcelle over bakken i den flate byverdenen (gruvene går 22 blokker ned)


def flat(seed=1):
    return {"seed": seed, "type": "base:flat", "rules": RULES, "flat": {"biome": "base:plains", "layers": [
        {"block": "base:grass", "count": 1}, {"block": "base:dirt", "count": 3}, {"block": "base:stone", "count": Y - 4}]}}


def structure(name, ax, az):
    """Blokkene i et kolonibygg med ankeret i (ax, Y, az), og sengene (fotenden) og kistene for seg."""
    s = json.loads((ADDONS / "nordic_colonies" / "structures" / (name + ".json")).read_text(encoding="utf-8"))["structures"][0]
    x0, y0, z0 = s["anchor"]
    blocks, beds, chests = [], [], []
    for y, layer in enumerate(s["layers"]):
        for z, row in enumerate(layer):
            for x, ch in enumerate(row):
                at = [ax + x - x0, Y + y - y0, az + z - z0]
                if ch == " " or (ch == "." and at[1] >= Y):
                    continue
                block = "base:air" if ch == "." else s["palette"][ch]
                if block == "base:bed":
                    beds.append(at)
                elif block.startswith("base:chest"):
                    chests.append(at + [block])
                else:
                    blocks.append(at + [block])
    return blocks, beds, chests


def by(citizens=100):
    """En travel by: en koloni med arbeidsbygg innenfor landet, boliger rundt, `citizens` innbyggere."""
    work = [("farm_3", -26, -28), ("farm_3", 17, -28), ("warehouse_2", -24, -12), ("warehouse_2", 24, -12),
            ("mine_3", -24, 4), ("forester_3", 24, 4), ("builder_3", -24, 20), ("watchtower_3", 24, 20),
            ("watchtower_3", 0, -28), ("watchtower_3", 0, 18)]
    homes = sorted(((x, z) for x in range(-64, 65, 16) for z in range(-64, 65, 16) if abs(x) > 32 or abs(z) > 32),
                   key=lambda p: (p[0] ** 2 + p[1] ** 2, p))[:math.ceil(citizens / 6)]
    buildings = [("townhall_3", 0, 0)] + work + [("residence_3", x, z) for x, z in homes]
    blocks, beds, chests, records = [], [], [], []
    for name, x, z in buildings:
        b, bed, chest = structure(name, x, z)
        blocks += b
        beds += bed
        chests += chest
        kind, level = name.rsplit("_", 1)
        if kind not in ("townhall", "residence"):
            records.append({"kind": kind, "level": int(level), "x": x, "y": Y, "z": z, "rot": 0})
    blocks = [b for b in blocks if b[:3] != [0, Y, 0]]  # der rådhusblokka står: skrives noe annet der, legges kolonien ned
    steps = [["place", [0, Y, 0], "nordic_colonies:townhall"], ["wait", 3], ["blocks", blocks]]
    steps += [["place", p, "base:bed"] for p in beds]
    steps += [["place", c[:3], c[3]] for c in chests]
    steps += [["wait", 3]]
    steps += [["chest", c[:3], "base:bread", 64] for c in chests]
    steps += [["chest", c[:3], "base:wheat_seeds", 32] for c in chests]
    steps += [["cmd", "time set 11"], ["cmd", "weather clear 1000000"]]

    def patch(data):
        colony = data["addons"]["nordic_colonies"]["data"]["colony:1"]
        names = ["Aksel", "Arne", "Eirik", "Ivar", "Knut", "Alma", "Astrid", "Frida", "Ingrid", "Liv"]
        colony["people"] = [{"n": i + 1, "name": names[i % 10], "sex": "m" if i % 10 < 5 else "f"} for i in range(citizens)]
        colony["serial"] = citizens
        colony["beds"] = ["%d,%d,%d" % tuple(p) for p in beds]
        colony["buildings"] = records

    return {
        "mods": ["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies"],
        "world": flat(), "stand": [0, Y + 14, -30], "steps": steps, "patch": patch,
        "measure": {"stand": [0.5, Y + 14, -30.5], "circle": 30, "seconds": 60, "settle": 60},
    }


def server():
    """Mange vanlige landsbyer: en naturlig verden, og landsbyene finnes av bench_hook når den bygges."""
    return {
        "mods": ["base", "nordic_villages", "nordic_building_blocks", "bench_hook"],
        "world": {"seed": 3, "type": "base:regions", "rules": RULES}, "stand": [0, 250, 0],
        "steps": [["wait", 15], ["cmd", "time set 11"], ["cmd", "weather clear 1000000"]],
        "measure": {"circle": 40, "seconds": 60, "settle": 60},
    }


SCENES = {"by": by, "server": server}
