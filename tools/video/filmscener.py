"""Verdenene og opptakene til videoene. Hver verden er en liste med steg (bygg_film.gd), hvert opptak et kamera (film.gd).
Teksten på skjermen er engelsk. Manus: https://claude.ai/artifact/BNSauPxmMTE4woCx8CHoZ2"""
import scener  # fra ../benchmark
import verksted

PC = "Recorded on Ryzen 5 7600 · RTX 5060 · 16 GB DDR5"
Y = scener.Y
RULES = dict(scener.RULES, mobs_passive=True, seasons={"enabled": True, "days": 100})
WARM = ["nordic_animals", "nordic_biomes", "nordic_building_blocks", "nordic_depths", "nordic_farming", "nordic_logistics", "nordic_machines",
        "nordic_minecarts", "nordic_ores", "nordic_trains", "nordic_villages", "nordic_power", "nordic_survival"]


# ---------------------------------------------------------------- promoverdenen: dalen med brua, toget og gruva

def train():
    """Damptoget fra promobildet (tog.gd i promobilde/verktoy), med drivboggi. x peker mot nesa, z på tvers."""
    t, n, o = "nordic_trains:", "nordic_building_blocks:", "nordic_ores:"
    steps = [["yaw", 180], ["stand", [4574, 189, 1511]], ["wait", 2], ["lift", [4560, 183, 1507], [4577, 190, 1516]]]
    for name, item, z in (("tog", "frame_11", 1511), ("vogn1", "frame_7", 1501), ("vogn2", "frame_7", 1493)):
        steps += [["stand", [4574, 189, z]], ["wait", 1], ["item", t + item, [4568, 182, z]], ["wait", 2], ["car", name, [4568, z]]]
    steps.append(["drop"])

    def fill(car, x0, y0, z0, x1, y1, z1, block):
        steps.append(["fill", car, [x0, y0, z0], [x1, y1, z1], block])

    for a, c in ((0, 0), (10, 0), (0, 4), (10, 4)):
        fill("tog", a, 2, c, a, 5, c, "base:air")
    fill("tog", 4, 2, 1, 9, 4, 3, n + "polished_basalt")
    for x in (4, 7):
        fill("tog", x, 2, 1, x, 4, 3, o + "copper_block")
    fill("tog", 10, 2, 1, 10, 4, 3, "nordic_machines:pipe_casing")
    fill("tog", 10, 3, 2, 10, 3, 2, "nordic_villages:lantern")
    fill("tog", 9, 5, 2, 9, 6, 2, n + "polished_basalt")
    fill("tog", 6, 5, 2, 6, 5, 2, o + "copper_block")
    fill("tog", 9, 7, 2, 9, 7, 2, t + "exhaust")
    fill("tog", 0, 2, 0, 3, 5, 4, "base:oak_log")
    fill("tog", 1, 2, 1, 2, 5, 3, "base:air")
    for z in (0, 4):
        fill("tog", 4, 2, z, 9, 2, z, n + "concrete_orange")
        fill("tog", 1, 4, z, 2, 4, z, n + "pane_yellow")
        fill("tog", 0, 2, z, 3, 2, z, n + "concrete_orange")
    fill("tog", 3, 4, 1, 3, 4, 3, n + "pane_yellow")
    fill("tog", 0, 6, 0, 3, 6, 4, n + "slate_tiles_slab")
    fill("tog", 1, 2, 2, 1, 2, 2, t + "driver_seat_re")
    for car, load in (("vogn1", "base:gravel"), ("vogn2", o + "diamond_ore_stone_rich")):
        fill(car, 0, 2, 0, 6, 3, 4, "base:oak_planks")
        fill(car, 1, 3, 1, 5, 3, 3, load)
        fill(car, 2, 4, 1, 4, 4, 3, load)
        fill(car, 3, 5, 2, 3, 5, 2, load)
    for q in ((1, 4, 1), (5, 4, 2), (1, 4, 3), (2, 5, 1), (4, 5, 1), (2, 5, 3), (4, 5, 3), (3, 6, 2), (5, 4, 1)):
        fill("vogn2", *q, *q, "nordic_biomes:cave_crystal")
    return steps + [["stand", [4574, 186, 1511]], ["wait", 1], ["item", t + "drive_bogie", [4568, 182, 1514]], ["item", t + "drive_bogie", [4568, 182, 1508]]]


def promo():
    """Promoverdenen fra før, med strøm over jernbanen og et tog som går av seg selv over brua."""
    t = "nordic_trains:"
    steps = [["cmd", "time set 11"], ["cmd", "weather clear 1000000"], ["stand", [4575, 200, 1500]], ["wait", 3]]
    for name, x, z in (("a", 4498, 1498), ("b", 4553, 1480), ("c", 4600, 1462), ("d", 4648, 1440)):
        steps.append(["mast", name, 132, [x, z], "_rw"])
    steps += [["line", 132, "a", "b"], ["line", 132, "b", "c"], ["line", 132, "c", "d"]]
    # lokomotivet får motor og togdatamaskin, og kjører mellom to stasjoner av seg selv
    stops = [[4572, 183, 1540], [4600, 184, 1436]]
    steps += [["stand", [4574, 189, 1511]], ["wait", 2]] + [["place", s, t + "station"] for s in stops]
    steps += [["event", "command", {"player": 1, "name": "film_clear_track", "args": []}]] + train() + [["sub", "tog", [3, 2, 2], t + "fuel_box"],
              ["sub", "tog", [2, 2, 3], t + "train_computer"], ["sub_use", "tog", [2, 2, 3]]]
    steps += [["close"], ["empty"], ["sub_use", "tog", [0, 1, 2]], ["sub_use", "vogn1", [0, 1, 2]], ["labels"], ["stand", [4574, 189, 1505]], ["wait", 1], ["sub_use", "tog", [2, 2, 3]]]
    steps += [["answer", {"window": t + "auto", "button": "add", "row": "st:%d:%d:%d" % tuple(s), "values": {"wait": 4}}] for s in stops]
    steps += [["answer", {"window": t + "auto", "button": "go", "values": {"wait": 4}}], ["close"]] + [["wait", 6], ["event", "command", {"player": 1, "name": "film_trains", "args": []}]] * 9
    return {"mods": ["base", "film_hook"] + WARM, "world": {"open": "promobilde"}, "stand": [4600, 205, 1500], "steps": steps}


def natur():
    """En vanlig verden (frø 3): landsbyen og stedene under jorda som generatoren har laget."""
    return {"mods": ["base", "film_hook"] + WARM, "world": {"seed": 3, "type": "base:regions", "rules": RULES}, "stand": [4200, 260, 1400],
            "steps": [["wait", 15], ["cmd", "time set 11"], ["cmd", "weather clear 1000000"]]}


WORLDS = {"promo": promo, "natur": natur, "verksted": verksted.verksted}


def shot(name, world, seconds, start, end, at, at_to=None, **more):
    return dict(name=name, world=world, seconds=seconds, **{"from": start, "to": end or start, "at": at, "at_to": at_to or at}, **more)


VIEW = ([4647, 192, 1544], [4640, 192, 1541], [4555, 189.5, 1505])
SUMMER, AUTUMN, WINTER = 150, 250, 350
N = "nordic_animals:"
FADE = 0.5  # sekunder to opptak går over i hverandre når de klippes


# Toget går i skyttel mellom to stasjoner uten å snu: den ene veien går lokomotivet først, den andre rygger det. Derfor begynner hvert
# opptak der toget kan sees, på turen med lokomotivet først. Turen er målt: (sekunder etter avgang, x, z). Etter 19 s rygger det tilbake.
TRIP = [(0.5, 4587.3, 1454.5), (2, 4585.4, 1456.4), (3, 4583.2, 1458.6), (4, 4580.2, 1461.5), (5, 4576.7, 1465.3), (6, 4573.1, 1470.3), (7, 4570.1, 1476.9),
        (8, 4568.7, 1485), (9, 4568.5, 1494.2), (10, 4568.5, 1504.3), (11, 4568.5, 1514.3), (12, 4568.5, 1522.3), (13, 4568.5, 1528.4), (14, 4568.5, 1532.6)]


def forward(t):
    """Stedet toget er `t` sekunder etter avgang, som «until»: opptaket begynner når det er der på vei framover."""
    t = min(max(t, TRIP[0][0]), TRIP[-1][0])
    (t0, x0, z0), (t1, x1, z1) = next((a, b) for a, b in zip(TRIP, TRIP[1:]) if a[0] <= t <= b[0])
    k = (t - t0) / (t1 - t0)
    return [[round(x0 + (x1 - x0) * k, 1), round(z0 + (z1 - z0) * k, 1)], 1.0, 1]


def view(name, seconds, start=8, **more):
    """Utsikten over dalen, med toget `start` sekunder ut i turen."""
    return shot(name, "promo", seconds, *VIEW, fov=48, until=forward(start), **more)


def seasons(seconds, start, **more):
    """Samme sted i fire årstider. Toget fortsetter fra den ene til den neste, som om året gikk mens det kjørte forbi."""
    return [view(n, seconds, start + i * (seconds - FADE), day=d, hour=h, **more) for i, (n, d, h) in
            enumerate((("var", 50, 10), ("sommer", SUMMER, 13), ("host", AUTUMN, 16.6), ("vinter", WINTER, 13)))]


def herd(seconds, name="flokk", **more):
    """Reinflokk på enga ved jernbanen, med hjort, geit og hare, og ulver som kommer mot dem."""
    herd = [("reindeer", 4588 + (i * 5) % 14, 1474 + (i * 3) % 9) for i in range(12)]
    herd += [("red_deer", 4601, 1480), ("red_deer", 4603, 1477), ("goat", 4597, 1484), ("hare", 4600, 1486), ("wolf", 4580, 1488), ("wolf", 4583, 1491)]
    return shot(name, "promo", seconds, [4611, 188.6, 1494], [4608, 188.2, 1491], [4595, 185.6, 1479], day=SUMMER, hour=9, settle=0,
                steps=[["until"] + forward(3.5)] + [["cmd", "summon %s%s %.1f 186 %.1f" % (N, m, x, z)] for m, x, z in herd], **more)


def tog(seconds, name="tog", day=WINTER, view=None, **more):
    """Toget går fram og tilbake av seg selv: opptaket begynner når lokomotivet kommer mot brua, under strømledningene."""
    return shot(name, "promo", seconds, *(view or ([4596, 191, 1494], [4594, 190.5, 1492], [4569, 186, 1476])), day=day, hour=13, settle=0,
                steps=[["event", "command", {"player": 1, "name": "film_clear_track", "args": []}]], until=forward(3.25), **more)


def village(seconds, name="landsby", **more):
    return shot(name, "natur", seconds, [4187, 157.5, 148.5], [4190, 157, 148], [4205, 155.5, 146], day=SUMMER, hour=10, settle=8,
                steps=[["event", "command", {"player": 1, "name": "film_folk", "args": ["4205", "154", "147", "14"]}]], **more)


def tun(name, seconds, start, at, text, point=None, end=None, **more):
    """Et tun i «verksted», med pekertekst. Kameraet glir litt mot det det ser på."""
    end = end or [a + (b - a) * 0.12 for a, b in zip(start, at)]
    return shot(name, "verksted", seconds, start, end, at, text=text, point=point or at, **{"day": SUMMER, "hour": 10, **more})


def teaser():
    logo = view("logo", 3.5, 1, day=SUMMER, hour=13, logo=True, dim=0.75)
    end = tog(5.5, logo=True, dim=0.0, card_y=-0.25, fov=62, view=([4583, 189, 1496], [4582, 188.6, 1494], [4572, 186, 1474]))
    return {"size": (1080, 1920), "shots": [logo] + seasons(3.5, 4) + [herd(5.5), village(5), end]}


STORY = ("My kids and I wanted what Minecraft couldn’t give us:\na game with really good add-on support,\ndeeper simulation and a livelier world.\n\n"
         "That’s how TerraNovix began.")
WIDE = ["Four seasons and changing weather.\nWild animals and living villages.\nYour own colony.",
        "Farming, fishing and survival.\nMining, smithing and machines.",
        "Pipes, power grids and programmable circuits.\nTrains, minecarts and boats you build yourself."]


# ildfat i trollhallen: på trinnene opp til tronen, rundt skjelettet og langs golvet (x, høyde, z i tegningen «throne»)
HALL_FIRES = [(15, 5, 9), (21, 5, 9), (8, 2, 14), (13, 2, 14), (19, 2, 14), (24, 2, 14), (9, 3, 12), (22, 3, 12), (11, 1, 24), (24, 1, 24), (12, 1, 29), (3, 1, 25), (12, 1, 34), (20, 1, 30), (30, 1, 20), (4, 1, 19)]


def lang(facts=None):
    """`facts`: tallene fra kjernen og målingen (video.py): functions, events, api (linjer), end (siste linje)."""
    f = facts or {"functions": 0, "events": 0, "api": [], "end": ""}
    y = Y
    shots = [
        view("logo", 4, day=SUMMER, hour=13, logo=True, dim=0.7),
        shot("historien", "promo", 14, [4660, 215, 1580], [4640, 205, 1560], [4560, 188, 1480], until=forward(1), day=AUTUMN, hour=17, card=STORY, dim=0.45),
        shot("bredde1", "natur", 4, [4240, 175, 190], [4230, 172, 180], [4200, 156, 147], day=SUMMER, hour=9, card=WIDE[0], dim=0.35),
        shot("bredde2", "verksted", 3.5, [-40, y + 14, 225], [-46, y + 12, 215], [-80, y, 150], day=SUMMER, hour=9, card=WIDE[1], dim=0.35),
        shot("bredde3", "verksted", 3.5, [110, y + 14, 165], [106, y + 12, 160], [60, y, 120], day=SUMMER, hour=17, card=WIDE[2], dim=0.35),
        *seasons(2.5, 7, text="Explore Nordic nature"),
        herd(5, text="17 animals that hunt, flee and raise their young", point=[4596, 186, 1479]),
        village(5, text="Villages where people work and trade"),
        # folk flytter inn i sengene om natta og går ut om morgenen
        tun("koloni", 5, [16, y + 4, 26], [0, y + 4, 2], "Found your own colony", steps=[["cmd", "time set 2"], ["wait", 12], ["cmd", "time set 7"], ["wait", 45],
            ["event", "command", {"player": 1, "name": "film_folk", "args": ["11", str(y), "10", "16"]}], ["wait", 6]]),
        shot("hus", "natur", 4, [4167, 155.5, 151], [4165, 155, 149], [4152, 153.5, 136], day=SUMMER, hour=15, text="Build it your way", settle=4),
        tun("gard", 5, [-58, y + 5, 206], [-70, y, 190], "Grow, cook and fish", [-68, y + 1, 191]),
        shot("overleve", "promo", 5, [4600, 187.3, 1480], [4599.2, 187, 1479], [4594.5, 185.6, 1473.5], day=WINTER, hour=17.5, weather="precipitation", player=True,
             stand=[4593.5, 185, 1473], steps=[["set", [4595, 185, 1474], [4595, 185, 1474], "nordic_survival:campfire"], ["wait", 1],
                    ["event", "command", {"player": 1, "name": "film_feed", "args": ["4595", "185", "1474"]}], ["wait", 2]], text="Survive the winter", settle=6, until=forward(3)),
        tun("malm", 4, [-110, y + 4, 149], [-121, y + 3, 133], "Mine and process ore", [-120, y + 2, 138]),
        tun("smie", 4, [-91, y + 3.5, 139], [-80, y + 1.5, 129], "Build your own smelter", [-83, y + 2, 131]),
        tun("maskiner", 4, [-37, y + 3, 138], [-40.5, y + 1.8, 127], "Build your own machines", [-39, y + 2, 129]),
        tun("band", 4, [10, y + 4, 142], [0, y + 0.5, 131], "Automate your factory", [2, y + 1, 132],
            steps=[["chest", [-12, y, z], item, 1728] for z, item in ((135, "base:oak_log"), (132, "base:bread"), (129, "nordic_ores:raw_gold_block"))], settle=8),
        tun("strom", 5, [104, y + 3, 139], [88, y + 3, 126], "Build your own power grid", [94, y + 4, 130]),
        tun("kretser", 4, [45, y + 2.8, 137.5], [38.5, y + 0.6, 129.5], "Program your own circuits", [41.5, y + 0.6, 132]),
        tog(5, day=SUMMER, text="Build your own trains"),
        tun("gruvevogn", 4, [97, y + 4, 204], [86, y + 1, 192], "Ride your own rails", player=True, settle=3,
            steps=[["stand", [92, y + 4, 194]], ["event", "item_used", {"player": 1, "item": "nordic_minecarts:minecart", "has_target": True, "x": 92, "y": y - 1, "z": 190}],
                   ["wait", 3], ["event", "seat_input", {"player": 1, "forward": 1, "strafe": 0}]]),
        tun("bat", 4, [4, y + 3, 207], [-8, y, 198], "Build boats that really float", [-8, y + 1, 199]),
        # hallen er tom for folk (Nordic Depths har ingen troll, bare hallen etter dem): kjempeskjelettet til venstre, tronen innerst, og nok ild til at det synes
        tun("troll", 5, [-38, y + 6, -378], [-46, y + 4, -406], "Discover what lies below", point=[-43, y + 7, -412], end=[-39.5, y + 5.5, -382],
            steps=[["set", [x - 60, y + h, z - 420], [x - 60, y + h, z - 420], "nordic_depths:fire_bowl"] for x, h, z in HALL_FIRES], settle=5),
        tun("oppskrift", 4, [0, y + 6, 60], [0, y + 3, 100], "Look up any recipe", hud=True, text_at=[0.156, 0.55], corner_at=[0.156, 0.8],  # i den tomme delen av oppskriftsvinduet
            steps=[["inventory", True], ["answer", {"key": "nordic_recipes:recipe", "item": "nordic_logistics:extractor"}], ["wait", 3]]),
        view("eget", 5, day=SUMMER, hour=18, card="Don’t like the add-ons?\nBuild your own with AI using the API docs.", dim=0.5),
        view("api", 5, day=SUMMER, hour=18, card="%d API functions.\n%d events." % (f["functions"], f["events"]), scroll=f["api"], dim=0.8),
        view("avpa", 5, day=SUMMER, hour=18, screen="res://ui/addons_screen.gd", screen_scale=0.8, text="Turn any add-on off. Even the base game.", text_at=[0.5, 0.92]),
        view("endre", 4.5, day=AUTUMN, hour=16.6, card="Add-ons can change or remove\nblocks, items, animals and biomes.", dim=0.5),
        view("slutt", 6, day=WINTER, hour=13, logo=True, card=f["end"], dim=0.6),
    ]
    next(s for s in shots if s["name"] == "oppskrift").pop("point")  # teksten gjelder hele vinduet
    return {"size": (1920, 1080), "shots": shots}


VIDEOS = {"teaser": teaser, "lang": lang}
