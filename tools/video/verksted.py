"""Verdenen «verksted»: en dal med åser rundt, en koloni i nord og ett tun for hver addon sør for den. Kameraene ser mot nord."""
import math

import dybder
import scener

Y = scener.Y
B, V, O, L, C, P, F, S = ("nordic_building_blocks:", "nordic_villages:", "nordic_ores:", "nordic_logistics:", "nordic_circuits:",
                          "nordic_power:", "nordic_farming:", "nordic_smithing:")


def noise(x, z):
    """Jevn, fast støy 0..1 (samme verden hver gang)."""
    n = math.sin(x * 0.043 + 1.3) * math.cos(z * 0.037 - 0.7) + 0.5 * math.sin(x * 0.091 - z * 0.083 + 2.1) + 0.25 * math.cos(x * 0.19 + z * 0.17)
    return (n / 1.75 + 1) / 2


def rnd(x, z, k=0):
    h = (x * 73856093 ^ z * 19349663 ^ k * 83492791) & 0xFFFFFF
    return ((h * 1103515245 + 12345) >> 8 & 0xFFFF) / 65536


def box(x0, y0, z0, x1, y1, z1, block):
    return [[x, y, z, block] for x in range(x0, x1 + 1) for y in range(y0, y1 + 1) for z in range(z0, z1 + 1)]


def tree(x, y, z, k):
    """Gran eller bjørk."""
    out = []
    if k < 0.75:
        h = 9 + int(k * 9)
        out += [[x, y + i, z, "base:spruce_log"] for i in range(h)]
        for i in range(2, h + 2):
            r = 0 if i > h else max(0.0, (h + 1 - i) / h * 3.4) * (1 if i % 2 == 0 else 0.62)
            out += [[x + a, y + i, z + b, "base:spruce_needles"] for a in range(-3, 4) for b in range(-3, 4)
                    if a * a + b * b <= r * r + 0.3 and (a or b or i >= h)]
    else:
        h = 6 + int(k * 3)
        out += [[x, y + i, z, "base:birch_log"] for i in range(h)]
        out += [[x + a, y + h - 1 + c, z + b, "base:birch_leaves"] for a in range(-2, 3) for b in range(-2, 3) for c in range(-2, 3)
                if a * a + b * b + c * c <= 6 and (a or b or c > 0)]
    return out


CENTER = (0, 80)
TUN = [(-150, 100, 170, 236)]  # der det ikke skal stå trær (x0, z0, x1, z1)


def valley():
    """Åser i ring rundt dalen: bare det ytterste laget av dem, for resten sees ikke."""
    def height(x, z):
        d = math.hypot((x - CENTER[0]) / 1.15, z - CENTER[1])
        up = min(max((d - 165) / 60, 0), 1)
        up = up * up * (3 - 2 * up)
        return int(up * (16 + 46 * noise(x, z)))

    out, trees = [], []
    for x in range(-310, 311):
        for z in range(-190, 351):
            h = height(x, z)
            if h > 0:
                low = min(height(x + 1, z), height(x - 1, z), height(x, z + 1), height(x, z - 1))
                steep = h - low > 2
                for y in range(max(0, low - 1), h):
                    top = y == h - 1
                    out.append([x, Y + y, z, "base:stone" if steep else ("base:grass" if top else "base:dirt")])
            inside = any(a <= x <= c and b <= z <= d for a, b, c, d in TUN) or max(abs(x), abs(z)) < 78
            if not inside and rnd(x, z) < (0.012 if h > 0 else 0.0035):
                trees += tree(x, Y + h, z, rnd(x, z, 1))
            elif h == 0 and rnd(x, z, 2) < 0.10 and max(abs(x), abs(z)) > 0:
                k = rnd(x, z, 3)
                out.append([x, Y, z, "base:tall_grass" if k < .8 else "nordic_biomes:" + ("oxeye_daisy", "harebell", "buttercup", "cornflower")[int(k * 20) % 4]])
    return out + trees


def ores(cx, cz):
    """En bergknaus med årer av malm, og knuseren foran."""
    kinds = ["iron", "copper", "gold", "silver", "tin"]
    out = []
    for x in range(-13, 14):
        for z in range(-10, 3):
            top = int(11 * (1 - (x / 14) ** 2) * (1 - ((z + 4) / 8) ** 2) + 2.5 * noise((x + cx) * 5, (z + cz) * 5))
            for y in range(max(top, 0)):
                vein = math.sin(x * 0.55 + y * 0.8 + z * 0.4) + math.sin(x * 0.31 - y * 0.6 + 1.7)
                kind = kinds[int((x + 13) / 27 * len(kinds))]
                block = O + kind + "_ore_stone" + ("_rich" if vein > 1.2 else "") if vein > 0.7 and rnd(x * 31 + y, z * 17 + y * 5) < .75 else "base:stone"
                out.append([cx + x, Y + y, cz + z, block])
    steps = [["blocks", out]]
    m, x0, z0 = O + "machine_frame", cx - 1, cz + 7
    shell = [["place", [x0 + a, Y + b, z0 + c], m] for a in range(3) for b in range(3) for c in range(3) if (a, b, c) not in ((1, 1, 1), (1, 1, 2))]
    steps += shell + [["place", [x0 + 1, Y + 1, z0 + 2], O + "crusher_panel"], ["place", [x0 + 1, Y + 1, z0 + 1], O + "crusher_controller"]]
    for i, k in enumerate(kinds):
        steps.append(["place", [cx - 9 + i * 2 if i < 3 else cx + 1 + i * 2, Y, cz + 8], O + k + "_block" if k != "iron" else O + "raw_iron_block"])
    return steps + [["wait", 2], ["state", [x0 + 1, Y + 1, z0 + 1]]]


def smithy(cx, cz):
    """Smelteovn av murstein under et tak på stolper, med støpekar, ambolt, esse og slipestein."""
    steps = [["blocks", box(cx - 8, Y - 1, cz - 5, cx + 9, Y - 1, cz + 5, B + "cobblestone")]]
    x0, z0 = cx - 5, cz - 4
    shell = [[x0 + a, Y + b, z0 + c, S + "smelter_bricks"] for a in range(5) for b in range(5) for c in range(5)
             if (a in (0, 4) or b in (0, 4) or c in (0, 4)) and (a, b, c) != (0, 1, 2)]
    steps += [["place", [x0, Y + 1, z0 + 2], S + "smelter_controller"]] + [["place", c[:3], c[3]] for c in shell]
    steps += [["place", [x0 + 2, Y + 1, z0 + 4], S + "smelter_tap"], ["place", [x0 + 2, Y + 1, z0 + 5], S + "faucet"], ["place", [x0 + 2, Y, z0 + 5], S + "casting_basin"],
              ["place", [cx + 3, Y, cz], S + "anvil"], ["place", [cx + 6, Y, cz - 3], S + "forge"], ["place", [cx + 6, Y, cz + 1], S + "grindstone"],
              ["place", [cx + 3, Y, cz - 3], "base:chest"], ["place", [cx + 8, Y, cz + 4], V + "barrel"]]
    wall = box(cx - 8, Y, cz - 5, cx + 9, Y + 1, cz - 5, B + "bricks") + [[x, y, cz - 5, "base:oak_log"] for x in (cx - 8, cx + 1, cx + 9) for y in range(Y, Y + 4)]
    lamps = [["place", [x, Y + 4, cz - 5], V + "lantern"] for x in (cx - 8, cx + 1, cx + 9)]
    return steps + [["blocks", wall]] + lamps + [["wait", 2], ["state", [x0, Y + 1, z0 + 2]]]


def machines(cx, cz):
    """En hall med fem maskiner, én av hver klasse kasser."""
    m = "nordic_machines:"
    out = box(cx - 14, Y - 1, cz - 6, cx + 14, Y - 1, cz + 5, B + "polished_stone")
    out += box(cx - 14, Y, cz - 6, cx + 14, Y + 6, cz - 6, B + "concrete_light_gray") + box(cx - 14, Y + 3, cz - 6, cx + 14, Y + 4, cz - 6, m + "reinforced_glass")
    out += [[x, y, cz + 5, m + "machine_casing_t1"] for x in (cx - 14, cx - 5, cx + 5, cx + 14) for y in range(Y, Y + 7)]
    out += [[x, Y + 7, z, m + "machine_casing_t2"] for x in range(cx - 14, cx + 15) for z in range(cz - 6, cz + 6) if x in (cx - 14, cx - 5, cx + 5, cx + 14) or z in (cz - 6, cz + 5)]
    core = ["gearbox_casing", "coil_block_copper", "coil_block_gold", "radiator_block", "coil_block_aurora"]
    for i in range(5):
        x = cx - 11 + i * 5
        for a in range(3):
            for b in range(3 + (i == 4)):
                for c in range(3):
                    edge = (a == 1) + (b == 1) + (c == 1)
                    out.append([x + a, Y + b, cz - 4 + c, m + (core[i] if edge >= 2 else "machine_casing_t%d" % (i + 1))])
        out += [[x + 1, y, cz - 3, m + "pipe_casing"] for y in range(Y + 3 + (i == 4), Y + 7)]
        out.append([x + 1, Y, cz - 1, m + "vent_block"])
    return [["blocks", out]] + [["place", [x, Y + 6, cz + 4], V + "hanging_lantern"] for x in (cx - 14, cx - 5, cx + 5, cx + 14)]


def logistics(cx, cz):
    """Bånd som går rundt og rundt mellom kister, og rør med tanker bak."""
    steps = [["blocks", box(cx - 13, Y - 1, cz - 5, cx + 13, Y - 1, cz + 6, B + "polished_stone")]]
    for r in range(3):
        z, fast = cz + 5 - 3 * r, "belt_fast" if r == 1 else "belt"
        steps += [["place", [cx - 12, Y, z], "base:chest"], ["place", [cx + 12, Y, z], "base:chest"],
                  ["place", [cx - 11, Y, z], L + "extractor"], ["place", [cx + 11, Y, z], L + "inserter"]]
        steps += [["place", [x, Y, z], L + fast + "_rw"] for x in range(cx - 10, cx + 11)]
    steps += [["place", [cx - 11 + 2 * i, Y + b, cz - 4], L + "crate"] for i in range(12) for b in range(1 + i % 3)]
    return steps + [["wait", 1]]


SCREEN_PROGRAM = """local s = out.io.screen1
if s then
  s.line1 = "POWER PLANT" s.line2 = "Turbine: 132 kV" s.line3 = "Batteries: 86 %"
  mem.t = (mem.t or 0) + 1
  s.bar1 = 0.7 + 0.2 * math.sin(mem.t / 9) s.bar2 = 0.5 + 0.3 * math.cos(mem.t / 7) s.graph = 50 + 40 * math.sin(mem.t / 25) s.button1 = "START"
end"""


def circuits(cx, cz):
    """PLS med skjerm, og en vegg med lamper i alle farger."""
    colors = ["red", "orange", "yellow", "lime", "green", "cyan", "light_blue", "blue", "purple", "magenta", "pink", "white"]
    steps = [["blocks", box(cx - 9, Y - 1, cz - 4, cx + 9, Y - 1, cz + 5, B + "polished_basalt") + box(cx - 8, Y, cz - 3, cx + 8, Y + 6, cz - 3, B + "concrete_gray")]]
    steps += [["blocks", [[cx - 6 + a + 2 * i, Y + 5 - b, cz - 2, C + "lamp_" + colors[(i + 6 * b) % 12] + "_on"] for i in range(6) for a in (0, 1) for b in range(3)]]]
    steps += scener.plcs(Y, cx - 6, cz + 1, 1)
    cable = [[cx - 2, Y, cz]] + [[x, Y, cz] for x in range(cx - 1, cx + 4)]
    screens = [["place", [x, y, cz + 1], C + "screen"] for x, y in ((cx + 3, Y),)]
    steps += [["connect", c, C + "bus_cable"] for c in cable] + screens + [["wait", 1]] + [["connect", c, C + "bus_cable"] for c in cable]
    steps += [["use", [cx - 5, Y, cz + 1]], ["answer", {"window": C + "plc", "button": "download", "values": {"code": SCREEN_PROGRAM}}], ["wait", 1], ["close"]]
    return steps + [["wait", 2], ["state", [cx - 5, Y, cz + 1]], ["state", [cx + 3, Y, cz + 1]]]


def power(cx, cz):
    """Elv med to vannhjul, vindmølle, og to rader master som går mot åsene."""
    river = [[x, Y - 1, cz + dz, "base:water_current_e_14"] for x in range(cx - 22, cx + 23) for dz in (-1, 0, 1)]
    river += [[x, Y - 2, cz + dz, "base:stone"] for x in range(cx - 22, cx + 23) for dz in range(-2, 3)]
    river += [[x, Y - 1, cz + dz, "base:gravel"] for x in range(cx - 22, cx + 23) for dz in (-2, 2)]
    steps = [["blocks", river]]
    for x, y, button in ((cx - 8, Y, "build1"), (cx + 4, Y + 1, "build2")):
        steps += [["place", [x, y, cz], P + "water_wheel_hub"], ["use", [x, y, cz]],
                  ["answer", {"window": P + "station", "button": button, "values": {}, "closed": True}], ["wait", 1.5], ["close"]]
    steps += [["place", [cx - 8, Y, cz + 1], P + "test_shaft"], ["place", [cx - 8, Y, cz + 2], P + "dynamo_rw"], ["place", [cx - 8, Y, cz + 3], P + "test_cable"],
              ["place", [cx - 8, Y, cz + 4], P + "electric_consumer"]]
    steps += [["place", [cx - 18, Y, cz - 9], P + "windmill_base"], ["use", [cx - 18, Y, cz - 9]],
              ["answer", {"window": P + "station", "button": "build1", "values": {}, "closed": True}], ["wait", 1.5], ["close"]]
    for i in range(4):
        steps.append(["mast", "p%d" % i, 132, [cx + 14 - i * 52, cz - 18], "_rw"])
    steps += [["line", 132, "p%d" % i, "p%d" % (i + 1)] for i in range(3)]
    return steps


def farm(cx, cz):
    """Åkrer med det som er modent, bikuber, kjøkken og gjerde."""
    crops = ["barley", "carrot", "cabbage", "flax", "potato", "rye", "turnip", "woad", "pea"]
    out = []
    for i, c in enumerate(crops):
        x = cx - 13 + 3 * i
        for a in (0, 1):
            for z in range(cz - 7, cz + 5):
                out += [[x + a, Y - 1, z, "base:farmland"], [x + a, Y, z, F + c + "_3"]]
        out += [[x + 2, Y - 1, z, "base:water" if i % 3 == 2 and i < 8 else "base:gravel"] for z in range(cz - 7, cz + 5)]
    out += [[x, Y, z, V + "fence"] for x in range(cx - 15, cx + 16) for z in (cz - 9,)]
    steps = [["blocks", out]]
    for i, b in enumerate(["beehive", "beehive", "beehive", "smokehouse", "kitchen"]):
        steps.append(["place", [cx - 10 + 5 * i, Y, cz + 6], F + b])
    return steps + [["place", [cx + 13, Y, cz + 6], V + "grain_sack"], ["place", [cx + 14, Y, cz + 6], V + "barrel"]]


def harbor(cx, cz):
    """Et vann med brygge, en motorbåt og en robåt."""
    lake = [[x, Y - d, z, "base:water" if d < 4 else "base:sand"] for x in range(cx - 30, cx + 31) for z in range(cz - 16, cz + 17) for d in (1, 2, 3, 4)
            if ((x - cx) / 30) ** 2 + ((z - cz) / 16) ** 2 < 1]
    edge = [[x, Y - 1, z, "base:sand"] for x in range(cx - 33, cx + 34) for z in range(cz - 19, cz + 20)
            if 1 <= ((x - cx) / 30) ** 2 + ((z - cz) / 16) ** 2 < 1.25]
    pier = box(cx - 34, Y - 1, cz + 3, cx - 12, Y - 1, cz + 5, "base:spruce_planks") + [[x, y, z, "base:oak_log"] for x in range(cx - 30, cx - 11, 6) for z in (cz + 2, cz + 6) for y in (Y - 2, Y - 1, Y)]
    steps = [["blocks", lake + edge + pier], ["wait", 1]]
    steps += [["place", [cx - 13, Y, cz + 3], V + "post"], ["place", [cx - 13, Y + 1, cz + 3], V + "lantern"]]
    return steps + [["launch", "motor", "nordic_boats:motorboat", [cx - 12.6, Y + 0.1, cz + 4.5]]]


def rails(cx, cz):
    """Skinner for gruvevogn i sløyfe rundt en haug."""
    hill = []
    for x in range(-13, 14):
        for z in range(-10, 11):
            h = int(7 * (1 - (x / 14) ** 2) * (1 - (z / 11) ** 2) + noise(x * 6, z * 6) * 1.5)
            hill += [[cx + x, Y + y, cz + z, "base:stone" if y < h - 1 else "base:grass"] for y in range(h)]
    return [["blocks", hill], ["event", "command", {"player": 1, "name": "film_rails", "args": [str(cx), str(Y), str(cz)]}], ["wait", 3]]


MODS = ["base", "nordic_animals", "nordic_biomes", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nordic_ores", "nordic_smithing", "nordic_machines",
        "nordic_logistics", "nordic_circuits", "nordic_power", "nordic_farming", "nordic_boats", "nordic_minecarts", "nordic_recipes", "nordic_trains", "nordic_depths", "bench_hook", "film_hook"]
AT = {"ores": (-120, 130), "smithy": (-80, 130), "machines": (-40, 130), "logistics": (0, 130), "circuits": (38, 130), "power": (90, 130),
      "farm": (-70, 190), "harbor": (0, 195), "rails": (75, 190)}


def is_plant(block):
    return block == "base:tall_grass" or block.startswith("nordic_biomes:")


def verksted():
    town = scener.by(40)
    hills = valley()
    steps = [["stand", [0, Y + 40, 90]], ["wait", 5], ["blocks", hills]] + town["steps"]
    # rådhusblokka står i en vegg, og folk som kommer til byen starter oppå den: uten et hull der havner de på taket
    steps += [["stand", [0, Y + 14, 30]], ["wait", 2], ["set", [0, Y + 1, 0], [0, Y + 3, 0], "base:air"]] + dybder.steps()
    built = set()
    for name, make in (("ores", ores), ("smithy", smithy), ("machines", machines), ("logistics", logistics), ("circuits", circuits),
                       ("power", power), ("farm", farm), ("harbor", harbor), ("rails", rails)):
        x, z = AT[name]
        steps += [["stand", [x, Y + 12, z + 12]], ["wait", 2]] + make(x, z)
    for s in steps[3:]:
        cells = s[1] if s[0] == "blocks" and s[1] is not hills else [s[1]] if s[0] in ("place", "connect") else []
        built |= {(int(c[0]) + a, int(c[2]) + b) for c in cells for a in (-1, 0, 1) for b in (-1, 0, 1)}
    hills[:] = [b for b in hills if b[1] != Y or (b[0], b[2]) not in built or not is_plant(b[3])]
    world = scener.flat()
    world["rules"] = dict(world["rules"], seasons={"enabled": True, "days": 100})
    return {"mods": MODS, "world": world, "stand": [0, Y + 14, 40], "steps": steps + [["cmd", "time set 2"], ["cmd", "weather clear 1000000"], ["wait", 5]],
            "patch": town["patch"]}
