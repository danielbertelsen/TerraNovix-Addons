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


def structure(name, ax, az, ground=Y):
    """Blokkene i et kolonibygg med ankeret i (ax, ground, az), og sengene (fotenden) og kistene for seg."""
    s = json.loads((ADDONS / "nordic_colonies" / "structures" / (name + ".json")).read_text(encoding="utf-8"))["structures"][0]
    x0, y0, z0 = s["anchor"]
    blocks, beds, chests = [], [], []
    for y, layer in enumerate(s["layers"]):
        for z, row in enumerate(layer):
            for x, ch in enumerate(row):
                at = [ax + x - x0, ground + y - y0, az + z - z0]
                if ch == " " or (ch == "." and at[1] >= ground):
                    continue
                block = "base:air" if ch == "." else s["palette"][ch]
                if block == "base:bed":
                    beds.append(at)
                elif block.startswith("base:chest"):
                    chests.append(at + [block])
                else:
                    blocks.append(at + [block])
    return blocks, beds, chests


def by(citizens=100, ground=Y):
    """En travel by: en koloni med arbeidsbygg innenfor landet, boliger rundt, `citizens` innbyggere.
    `ground` er første luftcelle over bakken (den flate verdenen, eller planert i en generert: se levende_by)."""
    work = [("farm_3", -26, -28), ("farm_3", 17, -28), ("warehouse_2", -24, -12), ("warehouse_2", 24, -12),
            ("mine_3", -24, 4), ("forester_3", 24, 4), ("builder_3", -24, 20), ("watchtower_3", 24, 20),
            ("watchtower_3", 0, -28), ("watchtower_3", 0, 18)]
    homes = sorted(((x, z) for x in range(-64, 65, 16) for z in range(-64, 65, 16) if abs(x) > 32 or abs(z) > 32),
                   key=lambda p: (p[0] ** 2 + p[1] ** 2, p))[:math.ceil(citizens / 6)]
    buildings = [("townhall_3", 0, 0)] + work + [("residence_3", x, z) for x, z in homes]
    blocks, beds, chests, records = [], [], [], []
    for name, x, z in buildings:
        b, bed, chest = structure(name, x, z, ground)
        blocks += b
        beds += bed
        chests += chest
        kind, level = name.rsplit("_", 1)
        if kind not in ("townhall", "residence"):
            records.append({"kind": kind, "level": int(level), "x": x, "y": ground, "z": z, "rot": 0})
    blocks = [b for b in blocks if b[:3] != [0, ground, 0]]  # der rådhusblokka står: skrives noe annet der, legges kolonien ned
    steps = [["place", [0, ground, 0], "nordic_colonies:townhall"], ["wait", 3], ["blocks", blocks]]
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
        "world": flat(), "stand": [0, ground + 14, -30], "steps": steps, "patch": patch,
        "measure": {"stand": [0.5, ground + 14, -30.5], "circle": 30, "seconds": 60, "settle": 60},
    }


SEED = 5  # den genererte verdenen i «levendeby» og «spill»: slette med trær og vann, 18 grader
# Første luftcelle på stedet byen og basen legges (målt i seed 3). Bygger ikke verdenen likt lenger, planeres det uansett hit.
GROUND = 136
NEW_SITES = [(-12, -10), (12, -10), (-12, 6), (12, 6)]  # husene byggmestrene reiser under målingen (ankrene)
BUILD_WITH = ["nordic_building_blocks:cobblestone", "base:spruce_planks", "base:spruce_log", "base:grass", "base:gravel",
              "base:dirt", "base:stone", "base:bed", "base:chest", "base:furnace", "nordic_villages:table", "nordic_villages:stool",
              "nordic_villages:lantern", "nordic_villages:window", "nordic_building_blocks:door_oak",
              "nordic_villages:turf_stair", "base:spruce_planks_stair"]


def level(boxes, ground):
    """Planerer [x0, z0, x1, z1] til `ground` (fyller under og rydder over); resten av terrenget og trærne står."""
    return [["level", x0, z0, x1, z1, ground] for x0, z0, x1, z1 in boxes]


def generated():
    return {"seed": SEED, "type": "base:regions", "rules": RULES}


def levende_by(citizens=100, ground=None):
    """«by» i en generert verden med trær, og byen lever: innbyggerne er spredt i gatene, fire hus bygges mens det
    måles, og noen er sultne og går til kistene etter mat (nye blir sultne hele veien)."""
    g = GROUND if ground is None else ground
    town = by(citizens, g)
    # tomtene: alle bygg som står, de nye husene og gatene mellom
    homes = [s[1] for s in town["steps"] if s[0] == "place" and s[2] == "base:bed"]
    boxes = [[-34, -34, 34, 34]] + sorted({(16 * round(x / 16) - 9, 16 * round(z / 16) - 4, 16 * round(x / 16) + 9, 16 * round(z / 16) + 12)
                                            for x, _, z in homes if abs(x) > 32 or abs(z) > 32})
    steps = [["stand", [0, g + 40, 0]], ["wait", 20]] + level(boxes, g) + town["steps"]
    for x, z in NEW_SITES:  # byggeplassen står ved døra, 6 blokker foran ankeret; et lager ute i det fri ved hver
        for n, dx in enumerate((-2, 2)):
            steps += [["place", [x + dx, g, z + 9], "base:chest"], ["wait", 1]]
            steps += [["chest", [x + dx, g, z + 9], item, 64] for item in BUILD_WITH[n::2] * 2]
        steps += [["place", [x, g, z + 6], "nordic_colonies:site"], ["wait", 1], ["use", [x, g, z + 6]],
                  ["answer", {"window": "nordic_colonies:site", "button": "kind", "row": "residence"}], ["wait", 1], ["close"]]
    # gatene innbyggerne rusler i (annet enn rådhustrappa, der alle ellers havner oppå hverandre). Alle ligger på den planerte
    # koloniflata og nær ruta som måles: utenfor er terrenget ujevnt (vann, og folk i dvale blir hengende i lufta)
    streets = [(x, z) for x in (-30, -8, 8, 30) for z in (-30, -16, 0, 10, 20)]
    old = town["patch"]

    def patch(data, cars):
        colony = data["addons"]["nordic_colonies"]["data"]["colony:1"]
        ordered = [b for b in colony.get("buildings", []) if b.get("job")]  # de fire husene som bestilles i stegene over
        old(data, cars)
        colony["buildings"] += ordered
        colony["parts"] = 0  # folkene står i `people`; lagrede deler fra byggingen ville doblet dem
        colony["stroll"] = [{"x": x + 0.5, "y": g, "z": z + 0.5} for x, z in streets]
        for who in colony["people"][:len(NEW_SITES)]:  # en byggmester per tomt, så alle husene reises samtidig
            who["job"] = "builder"
        for i, who in enumerate(colony["people"]):  # under 30 er sulten: noen nå, flere hele veien (0,06 i sekundet)
            who["needs"] = dict({"nordic_colonies:" + n: 100 for n in ("rest", "cold", "heat", "wet")},
                                **{"nordic_colonies:hunger": 28 + (i % 40) * 0.5})

    town.update(world=generated(), stand=[0, g + 40, 0], steps=steps, patch=patch, edits=[
        # Colonies samler alle ved rådhuset; i benchmarken har hver sitt sted i gatene. Bare kopien benchmarken kjører.
        ["nordic_colonies", "citizens.lua", "tnx.memory.remember(ref, AROUND, { x = c.x + 0.5, y = c.y, z = c.z + 0.5 })",
         "tnx.memory.remember(ref, AROUND, c.stroll and c.stroll[who.n % #c.stroll + 1] or { x = c.x + 0.5, y = c.y, z = c.z + 0.5 })"],
        ["nordic_colonies", "citizens.lua", "or { x = c.x + 0.5, y = c.y + 1, z = c.z + 0.5 }",
         "or c.stroll and c.stroll[who.n % #c.stroll + 1] or { x = c.x + 0.5, y = c.y + 1, z = c.z + 0.5 }"]])
    return town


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


def spill():
    """Vanlig spill: en liten base i en generert verden, noen maskiner, dyr rundt og litt kjøring (ett tog og en båt)."""
    g = GROUND
    blocks, beds, chests = [], [], []
    for name, x, z in [("residence_2", 0, 0), ("warehouse_1", 16, 0), ("farm_2", -24, 0)]:
        b, bed, chest = structure(name, x, z, g)
        blocks += b
        beds += bed
        chests += chest
    ships, patch = boats(g, 60, 1)
    steps = [["stand", [0, g + 30, 0]], ["wait", 20]]
    steps += level([[-32, -8, 30, 16], [-64, -52, 0, -12], [-64, 18, 64, 34], [-82, 48, -10, 72]], g)
    steps += [["blocks", blocks]] + [["place", p, "base:bed"] for p in beds] + [["place", c[:3], c[3]] for c in chests]
    steps += [["chest", c[:3], "base:bread", 32] for c in chests]
    steps += waterwheels(g, -50, -44, 1) + grid(g, -50, -30, 3, 12) + plcs(g, -30, -16, 2)
    steps += trains(g, 26, 1) + ships
    animals = ["base:cow", "base:sheep", "base:pig", "base:chicken", "nordic_animals:goat", "nordic_animals:dog"]
    steps += [["stand", [0, g + 30, 0]], ["wait", 3]]  # dyr langt fra en spiller forsvinner: stå midt i basen når de kommer og lagres
    steps += [["cmd", "summon %s %d %d %d" % (animals[i % len(animals)], -28 + 7 * (i % 9), g, 20 - 3 * (i % 2) if i < 9 else -8)]
              for i in range(18)]
    steps += [["cmd", "time set 11"], ["cmd", "weather clear 1000000"], ["wait", 5]]
    return {
        "mods": ["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nordic_boats", "nordic_animals"] + INDUSTRY,
        "world": dict(generated(), rules=dict(RULES, mobs_passive=True)), "stand": [0, g + 30, 0], "steps": steps, "patch": patch,
        "measure": {"stand": [0.5, g + 6, -6.5], "circle": 24, "seconds": 60, "settle": 60},
    }


def alt(citizens=200):
    """Alle addons samtidig med mye last (punkt 771): den levende byen, og rundt den tog, båter, strømnett, vannhjul, PLS-er og dyr."""
    g = GROUND
    town = levende_by(citizens)
    ships, boat_patch = boats(g, 145, 4)
    steps = [["stand", [0, g + 40, 0]], ["wait", 20]]
    for box in ([-66, -136, 66, -76], [-66, 84, 66, 128], [-82, 132, 70, 182]):  # utenfor husene, som går til ca. 76
        steps += level([[x, box[1], min(x + 67, box[2]), box[3]] for x in range(box[0], box[2], 68)], g)
    steps += trains(g, 90, 4) + grid(g, -60, -118, 12, 60) + waterwheels(g, -60, -130, 4) + plcs(g, -40, -80, 8) + ships
    steps += town["steps"] + [["stand", [0, g + 30, 0]], ["wait", 3]]
    animals = ["base:cow", "base:sheep", "base:pig", "base:chicken", "nordic_animals:goat", "nordic_animals:dog"]
    steps += [["cmd", "summon %s %d %d %d" % (animals[i % 6], -58 + 13 * (i % 10), g, 80 if i < 10 else -73 - (i // 20))] for i in range(40)]
    town_patch = town["patch"]

    def patch(data, cars):
        town_patch(data, cars)
        boat_patch(data, cars)

    mods = ["base", "bench_hook"] + sorted(p.parent.name for p in ADDONS.glob("*/src") if p.is_dir())
    town.update(mods=mods, steps=steps, patch=patch, world=dict(generated(), rules=dict(RULES, mobs_passive=True, mobs_hostile=True)),
                measure={"stand": [0.5, g + 30, -30.5], "circle": 60, "seconds": 60, "settle": 60})
    return town


SCENES = {"alt": alt, "by": by, "levendeby": levende_by, "spill": spill, "server": server, "sp": sp, "mp": mp}
