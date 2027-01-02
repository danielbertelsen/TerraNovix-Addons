#!/usr/bin/env python3
"""Henter maskin- og fiendelydene (punkt 780) fra Freesound (bare CC0) og lager dem i addons/<id>/src/sounds/.
Løkkene toner slutten over i starten, så de ikke klikker, og ligger på samme styrke (RMS); `volume` i sounds.json er eneste
forskjell mellom dem. Kildene står i addonens Inspirasjon.md og i docs/Lyder.md (skrives herfra).
Trenger numpy, ffmpeg og nett til cdn.freesound.org. Kjør: python3 tools/hent_lyder.py"""
import pathlib, subprocess, tempfile, urllib.request
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent
SR = 44100
LOOP_RMS, PEAK = 10 ** (-21 / 20), 10 ** (-3 / 20)

# kilde: (forhåndsvisning, tittel, opphav)
SOURCES = {
    317467: ("317/317467_4709749", "Little Pigeon River Waterfall and Gristmill Water Wheel", "OverlookHotelRecords"),
    131924: ("131/131924_1661766", "A windmill is squeaking alone in the desert", "felix.blume"),
    132724: ("132/132724_2254206", "wind turbine blades", "Andy_Gardner"),
    240333: ("240/240333_2302469", "Water Flowing Over Dam", "kaldark"),
    487748: ("487/487748_470543", "steam engine loop", "stib"),
    675727: ("675/675727_2524442", "Engine room; high whine from turbines", "craigsmith"),
    650574: ("650/650574_9782868", "fire crackling loop", "soundofsong"),
    757203: ("757/757203_10938187", "Fire burning loop", "HenKonen"),
    641335: ("641/641335_9782868", "electric hum", "soundofsong"),
    335365: ("335/335365_1433145", "50Hz_Hum", "nicola_ariutti"),
    336328: ("336/336328_4067257", "gear-spinning-loop", "newagesoup"),
    386368: ("386/386368_1655965", "Power hammer, Billeter Klunz 50kg", "ldezem"),
    434339: ("434/434339_6599148", "Hammer hitting an anvil", "draftcraft"),
    234782: ("234/234782_3501487", "Steam/hiss", "wubitog"),
    119467: ("119/119467_1819253", "Metal Creak 3", "ingudios"),
    538149: ("538/538149_7724198", "Notification", "Fupicat"),
    406554: ("406/406554_5923045", "hit - metallic - natural gas tank 01", "Anthousai"),
    203990: ("203/203990_1661766", "An oil pump is squeaking in an industrial oil field", "felix.blume"),
    401968: ("401/401968_3372256", "Robot arm, drill machine", "misjoc"),
    840332: ("840/840332_15176424", "Gas Generator", "Robo9418"),
    189896: ("189/189896_71257", "Diesel Power Generator", "qubodup"),
    370217: ("370/370217_5051822", "SFX_BoilingWater_Loop", "Euphrosyyn"),
    533147: ("533/533147_7566729", "Bubbling", "mattfinarelli"),
    553374: ("553/553374_3940234", "Snake Hiss", "xoiziox"),
    42201: ("42/42201_424069", "snarl", "SmallQuadruped"),
    58626: ("58/58626_211893", "A Moaning Zombie", "kathol"),
    445983: ("445/445983_9159316", "Zombie gargles", "Breviceps"),
    506716: ("506/506716_2194110", "Gurgling monster", "Darsycho"),
    256603: ("256/256603_2276808", "Male Grunts", "Kodack"),
    413183: ("413/413183_8090574", "male_hurt7", "micahlg"),
    567249: ("567/567249_7108319", "Bricks/Stones/Rocks/Gravel Falling", "iwanPlays"),
    430589: ("430/430589_1944550", "FX_Mill_stone_corn_grain_Arilje_circular_mouvement_slow", "PLukx"),
    235350: ("235/235350_3839046", "washing machine (laundry machine) centrifugation", "Ubehag"),
    520200: ("520/520200_6767177", "Industrial Alarm", "Latranz"),
    448086: ("448/448086_9159316", "Normal click", "Breviceps"),
    457294: ("457/457294_300738", "Air (or steam) pressure release", "brunoboselli"),
    353199: ("353/353199_2120176", "inside a beehive", "pillonoise"),
    393820: ("393/393820_7399650", "Welding Electricity Sparks", "Wakerone"),
    502507: ("502/502507_4921277", "Creaking Wood 4 Steps", "Rudmer_Rotteveel"),
    449955: ("449/449955_9159316", "Wooden Thud (Mono)", "Breviceps"),
    170778: ("170/170778_377731", "hmm oh.wav", "esperar"),
    847349: ("847/847349_18549149", "handful-of-coins-006", "ilyaShevelev"),
    704440: ("704/704440_3121495", "Viking Horn in D.wav", "roemergruft"),
    465605: ("465/465605_9771847", "SailDeploy.wav", "codefhd"),
    508178: ("508/508178_9159316", "Water Pouring Out of Bucket", "Breviceps"),
    676412: ("676/676412_4962154", "Pulling a lever.mp3", "A_Kuha"),
    94127: ("94/94127_1554918", "Clank1.wav", "BMacZero"),
    519027: ("519/519027_2247456", "Industrial Conveyor Belt", "Kinoton"),
    324106: ("324/324106_3406193", "waterpumpentertainmentfontain.wav", "vumseplutten1709"),
    83224: ("83/83224_1301491", "COMPRESSOR.WAV", "smokum"),
    425172: ("425/425172_8323418", "Church bell.wav", "Audeption"),
    456965: ("456/456965_6456158", "Short Success Sound Glockenspiel Treasure Video Game.mp3", "FunWithSound"),
    591525: ("591/591525_4921277", "Cloth Rip Uneven Long", "Rudmer_Rotteveel"),
    421826: ("421/421826_2247456", "Dark Cave Drone", "Kinoton"),
    583804: ("583/583804_7841129", "water drops in cave", "banasz"),
    792933: ("792/792933_71257", "Water Bottle Gulp", "qubodup"),
}

# addon: { fil: (kilde, start s, lengde s, sekunder krysstoning for løkker eller None for enkeltlyd) }
SOUNDS = {
    "nordic_power": {
        "water_wheel": (317467, 60, 14, 2), "windmill": (131924, 3, 14, 1), "wind_turbine": (132724, 10, 12, 2),
        "water_turbine": (240333, 1, 12, 2), "steam_engine": (487748, 0, 8.4, 0.1), "steam_turbine": (675727, 2, 12, 2),
        "boiler_fire": (650574, 0, 5, 0.3), "hum": (641335, 0, 7.9, 0.5), "transformer": (335365, 5, 6, 0.5),
        "gears": (336328, 0, 12.2, 0.1),
    },
    "nordic_smithing": {
        "trip_hammer": (386368, 0, 3, 0.01), "smelter_fire": (757203, 5, 14, 2),
        "anvil": (434339, 5.65, 1.4, None), "pour": (234782, 0.1, 1.3, None),
    },
    "nordic_logistics": {
        "valve": (119467, 0, 2.1, None), "order": (538149, 0, 0.7, None), "tank_clank": (406554, 0, 2, None),
        "conveyor": (519027, 5, 10, 1), "pump": (324106, 70, 12, 1), "compressor": (83224, 0.2, 5.3, 0.5),
    },
    "nordic_oil": {
        "pumpjack": (203990, 2.2, 13.2, 0.1), "drill": (401968, 17.3, 4.6, 0.5), "petrol_engine": (840332, 0, 5.2, 0.3),
        "diesel_engine": (189896, 5, 10, 1), "refinery": (370217, 0, 18, 1), "chemical_plant": (533147, 0, 3.2, 0.3),
    },
    "nordic_enemies": {
        "viper_idle": (553374, 0.4, 2.3, None), "viper_hurt": (553374, 0.9, 0.5, None),
        "lynx_idle": (42201, 0.05, 1.8, None), "lynx_hurt": (42201, 2.2, 0.6, None),
        "draug_idle": (58626, 3.05, 2.6, None), "draug_hurt": (445983, 0, 0.9, None),
        "barrow_dweller_idle": (58626, 17.35, 3, None), "barrow_dweller_hurt": (58626, 6.6, 1.2, None),
        "nokken_idle": (506716, 4.5, 3, None), "nokken_hurt": (506716, 35, 1, None),
        "robber_idle": (256603, 3.6, 0.6, None), "robber_hurt": (413183, 0, 0.8, None),
    },
    "nordic_nuclear": {
        "centrifuge": (235350, 210, 10, 1), "boiling": (370217, 1, 12, 1), "reactor_hum": (641335, 0, 7.9, 0.5),
        "alarm": (520200, 0, 2.9, None), "vent": (234782, 0.1, 1.3, None),
    },
    "nordic_ores": {
        "crusher": (567249, 0, 3, 0.3), "washer": (240333, 3, 8, 1), "drill": (401968, 17.3, 4.6, 0.5), "arc": (393820, 4.5, 3, 0.2),
    },
    "nordic_farming": {
        "quern": (430589, 10, 12, 1), "kitchen": (370217, 6, 10, 1), "smokehouse": (650574, 0, 5, 0.3),
        "loom": (449955, 0, 0.5, ("beat", 0.8)), "bees": (353199, 0, 12, 2),
    },
    "nordic_circuits": {
        "click": (448086, 0, 0.05, None), "piston": (457294, 8.75, 1.2, None),
    },
    "nordic_building_blocks": {
        "creak": (502507, 1.8, 0.9, None),
    },
    "nordic_villages": {
        "greet": (170778, 0.45, 0.75, None), "coins": (847349, 0, 0.23, None), "horn": (704440, 0.6, 7.2, None),
    },
    "nordic_boats": {
        "sail": (465605, 1.0, 3, None), "bail": (508178, 0.2, 1.6, None),
    },
    "nordic_rails": {
        "switch": (676412, 4.0, 1.0, None), "couple": (94127, 0, 0.67, None),
    },
    "nordic_colonies": {
        "bell": (425172, 1.9, 5, None), "learned": (456965, 0, 2.4, None), "horn": (704440, 0.6, 7.2, None), "greet": (170778, 0.45, 0.75, None),
    },
    "nordic_ruins": {
        "crypt": (421826, 20, 16, 3), "drips": (583804, 0, 16, 2), "fire": (650574, 0, 5, 0.3), "creak": (502507, 1.8, 0.9, None),
    },
    "nordic_survival": {
        "fire": (757203, 20, 10, 1), "gulp": (792933, 0, 0.2, None), "bandage": (591525, 1.4, 1.6, None),
    },
}


def decode(path, start, length):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(start), "-t", str(length), "-i", str(path), "-ac", "1", "-ar", str(SR),
                          "-f", "f32le", "-"], check=True, capture_output=True).stdout
    return np.frombuffer(raw, "<f4").astype(float)


def shape(x, xf):
    x = x - x.mean()
    if isinstance(xf, tuple):  # ett slag gjentatt fire ganger i jevn takt (veven)
        beat = np.zeros(int(xf[1] * SR))
        beat[:len(x)] = x[:len(beat)]
        return np.tile(beat * PEAK / 2 / np.abs(beat).max(), 4)
    if xf is None:  # enkeltlyd: korte toninger og full topp
        t = np.arange(len(x)) / SR
        return x * np.minimum(1, t / 0.005) * np.minimum(1, (t[-1] - t) / min(0.08, t[-1] / 4 + 1e-9)) * PEAK / np.abs(x).max()
    n = int(xf * SR)
    fade = np.linspace(0, np.pi / 2, n)
    x = np.concatenate([x[-n:] * np.cos(fade) + x[:n] * np.sin(fade), x[n:-n]])  # slutten toner over i starten
    x = x * LOOP_RMS / np.sqrt(np.mean(x ** 2))
    return PEAK * np.tanh(x / PEAK)  # myk grense på slagene


def main():
    with tempfile.TemporaryDirectory() as tmp:
        got = {}
        for mod, sounds in SOUNDS.items():
            out = ROOT / "addons" / mod / "src" / "sounds"
            out.mkdir(exist_ok=True)
            for name, (source, start, length, xf) in sounds.items():
                if source not in got:
                    got[source] = pathlib.Path(tmp) / f"{source}.mp3"
                    got[source].write_bytes(urllib.request.urlopen(f"https://cdn.freesound.org/previews/{SOURCES[source][0]}-hq.mp3").read())
                x = shape(decode(got[source], start, length), xf)
                subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis",
                                "-q:a", "2", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(out / f"{name}.ogg")],
                               input=x.astype("<f4").tobytes(), check=True)
                print(mod, name, (out / f"{name}.ogg").stat().st_size)
    write_credits()


def credit(source):
    path, title, who = SOURCES[source]
    return f"{title} ({who}, Freesound)", f"https://freesound.org/people/{who}/sounds/{source}/"


def write_credits():
    doc = ["# Lydene i addonene (punkt 780)", "",
           "Alle er CC0-opptak fra Freesound, klippet og nivåjustert av `tools/hent_lyder.py` (skriver denne fila).", "",
           "| Addon | Fil (.ogg) | Opptak |", "|---|---|---|"]
    for mod, sounds in SOUNDS.items():
        files = {}
        for name, spec in sounds.items():
            files.setdefault(spec[0], []).append(f"`src/sounds/{name}.ogg`")
        path = ROOT / "addons" / mod / "Inspirasjon.md"
        old = path.read_bytes().decode() if path.exists() else (
            f"# Inspirasjon for Nordic {mod[7:].replace('_', ' ').title()}\n\n| Navn | Lenke | Lisens | Hva vi lånte |\n|---|---|---|---|\n")
        nl = "\r\n" if "\r\n" in old else "\n"
        rows = [f"| {credit(s)[0]} | {credit(s)[1]} | CC0 | Lyden i {', '.join(f)}. |" for s, f in files.items()]
        keep = [line for line in old.rstrip().splitlines() if "Freesound)" not in line]
        path.write_bytes((nl.join(keep + rows) + nl).encode())
        for name, spec in sounds.items():
            title, url = credit(spec[0])
            doc.append(f"| {mod[7:]} | {name} | [{title}]({url}) |")
    doc += ["", "**Grense for like maskiner:** spillet spiller høyst 8 løkker samtidig (de nærmeste). Summingen i Nordic Power settes på",
            "høyst 24 omformere.", "",
            "Bånd, pumpe og kompressor i Logistics summer bare mens de fører noe (høyst fire løkker om gangen)."]
    (ROOT / "docs" / "Lyder.md").write_text("\n".join(doc) + "\n")


if __name__ == "__main__":
    main()
