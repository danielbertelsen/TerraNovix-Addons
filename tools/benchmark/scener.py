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

    def patch(data, cars):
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


def trains(y, z0, count=3, length=120):
    """`count` tog som går fram og tilbake mellom to stasjoner av seg selv, på rette spor 10 blokker fra hverandre."""
    half = length // 2
    steps = [["cmd", "time set 11"]]
    for i in range(count):
        z, name = z0 + 10 * i, "tog%d" % i
        steps += [["stand", [0, y + 4, z + 6]],
                  ["lay", [-half, y + 0.01, z + 0.5], [half, y + 0.01, z + 0.5]],
                  ["place", [-half + 6, y, z - 4], "nordic_trains:station"],
                  ["place", [half - 6, y, z - 4], "nordic_trains:station"],
                  ["item", "nordic_trains:frame_11", [-6, y - 1, z + 1]],
                  ["item", "nordic_trains:drive_bogie", [-3, y - 1, z + 2]],
                  ["car", name, [0, z]],
                  ["sub", name, [2, 2, 2], "nordic_trains:exhaust"],
                  ["sub", name, [3, 2, 2], "nordic_trains:fuel_box"],
                  ["sub", name, [4, 2, 2], "nordic_trains:train_computer"],
                  ["sub_use", name, [4, 2, 2]]]
        steps += [["answer", {"window": "nordic_trains:auto", "button": "add", "row": "st:%d:%d:%d" % (x, y, z - 4), "values": {"wait": 5}}]
                  for x in (-half + 6, half - 6)]
        steps += [["answer", {"window": "nordic_trains:auto", "button": "go", "values": {"wait": 5}}], ["close"]]
    return steps


def grid(y, x0, z0, rows, length):
    """Ett strømnett: en ryggrad med `rows` rader kabel, en forbruker på annenhver kabel. Kilden står ved ryggraden."""
    steps = [["place", [x0 - 1, y, z0], "bench_hook:source"]]
    for r in range(rows):
        z = z0 + 3 * r
        steps += [["place", [x0, y, z + d], "nordic_power:test_cable"] for d in range(3 if r + 1 < rows else 1)]
        for x in range(x0 + 1, x0 + 1 + length):
            steps.append(["place", [x, y, z], "nordic_power:test_cable"])
            if x % 2 == 0:
                steps.append(["place", [x, y, z + 1], "nordic_power:electric_consumer"])
    return steps + [["wait", 3], ["state", [x0 + 2 - (x0 % 2), y, z0 + 1]]]


def waterwheels(y, x0, z0, count):
    """Strøm som faktisk produseres: små vannhjul i en renne, hver med dynamo, kabel og forbruker."""
    steps = []
    for i in range(count):
        x = x0 + 14 * i
        for dx in range(-6, 7):
            for dz in (-1, 0, 1):
                steps += [["place", [x + dx, y - 1, z0 + dz], "base:water_current_e_14"],
                          ["place", [x + dx, y - 2, z0 + dz], "base:stone"]]
        steps += [["place", [x, y, z0], "nordic_power:water_wheel_hub"], ["use", [x, y, z0]],
                  ["answer", {"window": "nordic_power:station", "button": "build1", "values": {}, "closed": True}], ["wait", 1], ["close"],
                  ["place", [x, y, z0 + 1], "nordic_power:test_shaft"], ["place", [x, y, z0 + 2], "nordic_power:dynamo_rw"],
                  ["place", [x, y, z0 + 3], "nordic_power:test_cable"], ["place", [x, y, z0 + 4], "nordic_power:electric_consumer"]]
    return steps + [["wait", 5], ["state", [x0, y, z0 + 4]]]


PLC_PROGRAM = """local mill = inp.io.port1
if out.io.port1 then out.io.port1.run = true end
if out.io.module1 then out.io.module1.signal.south = (mill and mill.state == "working") and 15 or 0 end"""


def plcs(y, x0, z0, count):
    """`count` PLS-er, hver med strømforsyning, CPU, I/O-modul, busskabel og en port ved en kvern, og et program som går."""
    m = "nordic_circuits:"
    steps = []
    for i in range(count):
        x, z = x0 + 10 * i, z0
        steps += [["place", [x, y, z - 1], "bench_hook:source"], ["place", [x, y, z], m + "plc_psu"], ["place", [x + 1, y, z], m + "plc_cpu"],
                  ["place", [x + 2, y, z], m + "io_module"], ["place", [x + 5, y, z + 1], m + "io_port"],
                  ["place", [x + 6, y, z + 1], "nordic_farming:quern"], ["place", [x + 2, y, z + 1], m + "lamp_green"]]
        cables = [[x + 3, y, z], [x + 4, y, z], [x + 4, y, z + 1]]
        steps += [["connect", c, m + "bus_cable"] for c in cables] + [["wait", 1]] + [["connect", c, m + "bus_cable"] for c in cables]
        steps += [["use", [x + 1, y, z]], ["answer", {"window": m + "plc", "changed": "tab", "values": {"tab": "lua"}}],
                  ["answer", {"window": m + "plc", "button": "download", "values": {"code": PLC_PROGRAM}}], ["wait", 1], ["close"]]
    return steps + [["wait", 3], ["state", [x0 + 1, y, z0]]]


INDUSTRY = ["nordic_trains", "nordic_machines", "nordic_power", "nordic_farming", "nordic_circuits", "bench_hook"]


def boats(y, z0, count, length=60):
    """`count` motorbåter som går fram og tilbake mellom to havner av seg selv, hver i sin renne. Havnene og veien legges
    rett i addonens data (patch), så ingen må kjøre den inn først."""
    steps = []
    # to renner i bredden, så alle ligger innenfor serverens synsvidde; 19 blokker brede, for båten snur ved kaia
    spots = [(-75 if i % 2 == 0 else 5, z0 + 24 * (i // 2)) for i in range(count)]
    for i, (x0, z) in enumerate(spots):
        basin = [[x, y - d, z + dz, "base:water" if d < 3 else "base:stone"] for x in range(x0, x0 + length) for dz in range(-9, 10) for d in (1, 2, 3)]
        walls = [[x, y - d, z + dz, "base:stone"] for x in range(x0 - 4, x0 + length + 1) for dz in range(-10, 11) for d in (1, 2)
                 if not (x0 <= x < x0 + length and -9 <= dz <= 9)]
        steps += [["blocks", basin + walls], ["place", [x0 + 2, y, z + 10], "nordic_boats:harbor_sign"],
                  ["place", [x0 + length - 3, y, z + 10], "nordic_boats:harbor_sign"], ["wait", 2],
                  ["launch", "bat%d" % i, "nordic_boats:motorboat", [x0 - 1.5, y + 0.1, z + 0.5]]]

    def patch(data, cars):
        mine = data["addons"]["nordic_boats"]["data"]
        for i, (x0, z) in enumerate(spots):
            boat, x, _, bz = cars["bat%d" % i]
            a, b = ["0/%d/%d/%d" % (hx, y, z + 10) for hx in (x0 + 2, x0 + length - 3)]
            mine["leg:%d:%s>%s" % (boat, a, b)] = "%.2f %.2f 0.0;%.2f %.2f 0.0" % (x, bz, x0 + length - 10, bz)
            mine["auto:%d" % boat] = {"stops": [a, b], "wait": 5, "on": True, "free": True, "at": 2, "from": a}

    return steps, patch


def industry(y, big):
    """Tog, strømnett, vannhjul og PLS-er på flat mark i høyden `y`: det lille settet til enspiller, det store til flerspiller."""
    if big:
        return (trains(y, 20, 8) + grid(y, -60, -110, 30, 60) + waterwheels(y, -60, -130, 4) + plcs(y, -60, -15, 12))
    return trains(y, 90, 3) + grid(y, -60, -115, 8, 40) + waterwheels(y, -60, -130, 2) + plcs(y, -20, -80, 4)


def sp():
    """Enspiller: en litt større landsby med aktivitet (en koloni med 60), strøm som produseres, PLS-er og tre automatiske tog."""
    town = by(60)
    steps = town["steps"] + industry(Y, False) + [["cmd", "time set 11"], ["cmd", "weather clear 1000000"], ["wait", 5]]
    return {
        "mods": town["mods"] + INDUSTRY, "world": flat(), "stand": town["stand"], "steps": steps, "patch": town["patch"],
        "measure": {"stand": [0.5, Y + 30, -30.5], "circle": 50, "seconds": 60, "settle": 60},
    }


def mp():
    """Flerspiller: vanlige landsbyer rundt på kartet (en bot i hver) og et industriområde på en plattform over spawn med
    mange tog, båter, et stort strømnett og PLS-er. Den som måler, står på plattformen."""
    y = 200
    floor = [[x, y - 1, z, "base:stone"] for x in range(-80, 81) for z in range(-140, 101)]
    ships, patch = boats(y, 115, 4)
    steps = [["stand", [0, y + 20, 0]], ["wait", 20], ["blocks", floor]] + industry(y, True) + ships + [
        ["cmd", "time set 11"], ["cmd", "weather clear 1000000"], ["wait", 5]]
    return {
        "mods": ["base", "nordic_villages", "nordic_building_blocks", "nordic_boats"] + INDUSTRY,
        "world": {"seed": 3, "type": "base:regions", "rules": RULES}, "stand": [0, y + 20, 0], "steps": steps, "patch": patch,
        "measure": {"stand": [0.5, y + 30, -20.5], "circle": 60, "seconds": 60, "settle": 60},
    }


SCENES = {"by": by, "server": server, "sp": sp, "mp": mp}
