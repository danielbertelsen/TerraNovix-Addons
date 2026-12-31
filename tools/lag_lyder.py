#!/usr/bin/env python3
"""Lager maskinlydene (punkt 780) i addons/<id>/src/sounds/ og tilhørende sounds.json. Alt syntetiseres her: ingen opptak,
ingen lisens fra andre. Løkkene er periodiske av seg selv (støyen filtreres sirkulært, toner har hele perioder og slag går
rundt fra slutten til starten), så de klikker ikke i skjøten. Alle løkker ligger på samme styrke (RMS), så `volume` i
sounds.json er eneste forskjell mellom dem. Lydene er foreløpige (Daniel vil ha ekte opptak): bytt ogg-fila, behold navnet, og sett byggeren til None i SOUNDS.
Trenger numpy og ffmpeg. Kjør: python3 tools/lag_lyder.py"""
import json, pathlib, subprocess, zlib
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent
SR = 44100
LOOP_RMS, PEAK = 10 ** (-21 / 20), 10 ** (-3 / 20)


class Clip:
    def __init__(self, name, seconds):
        self.n = int(seconds * SR)
        self.t = np.arange(self.n) / SR
        self.x = np.zeros(self.n)
        self.rng = np.random.default_rng(zlib.crc32(name.encode()))

    def band(self, low, high, gain=1.0):
        """Støy mellom low og high Hz, periodisk over klippet."""
        f = np.fft.rfftfreq(self.n, 1 / SR)
        keep = 1 / (1 + (low / np.maximum(f, 1)) ** 6) / (1 + (f / high) ** 6)
        v = np.fft.irfft(np.fft.rfft(self.rng.standard_normal(self.n)) * keep, self.n)
        return v / np.std(v) * gain

    def tone(self, hz, gain=1.0):
        """Sinus rundet til et helt antall perioder."""
        return gain * np.sin(2 * np.pi * round(hz * self.n / SR) * self.t * SR / self.n)

    def swell(self, times, depth, phase=0.0):
        """Volum som går opp og ned `times` ganger i klippet."""
        return 1 - depth * (0.5 + 0.5 * np.cos(2 * np.pi * (times * self.t * SR / self.n + phase)))

    def add(self, at, sound, gain=1.0):
        """Legger inn et slag ved `at` sekunder; det som går forbi slutten, fortsetter i starten."""
        i = (np.arange(len(sound)) + int(at * SR)) % self.n
        np.add.at(self.x, i, sound * gain)

    def hit(self, seconds, attack, decay, low, high, partials=()):
        """Et slag: støy og eventuelle klingende deltoner som dør ut."""
        c = Clip("hit%d" % self.rng.integers(1 << 30), seconds)
        env = np.minimum(1, c.t / attack) * np.exp(-c.t / decay) * np.minimum(1, (c.t[-1] - c.t) / 0.01)
        v = c.band(low, high, 0.5) if high else 0 * c.t
        for hz, gain, ring in partials:
            v = v + gain * np.sin(2 * np.pi * hz * c.t) * np.exp(-c.t / ring) / max(np.exp(-c.t / decay).max(), 1e-9)
        return v * env


def creak(c, at, hz, seconds, gain):
    """Treknirk: raske små rykk med en resonans som glir litt oppover."""
    step = 0.0
    while step < seconds:
        k = c.hit(0.05, 0.002, 0.012, hz * 0.8, hz * 1.3, ((hz * (1 + 0.3 * step / seconds), 0.8, 0.015),))
        c.add(at + step, k, gain * np.sin(np.pi * (step + 0.02) / (seconds + 0.04)))
        step += c.rng.uniform(0.018, 0.03)


ANVIL = ((523, 0.7, 0.25), (1381, 0.9, 0.35), (2203, 0.5, 0.2), (3517, 0.3, 0.12))


def anvil(c, at, gain, bright=1.0):
    c.add(at, c.hit(0.9, 0.001, 0.25, 600, 6000, tuple((hz * bright, g, r) for hz, g, r in ANVIL)), gain)
    c.add(at, c.hit(0.2, 0.002, 0.05, 60, 250, ((95, 2.0, 0.07),)), gain)


# ── Nordic Power ─────────────────────────────────────────────────────────────────────────────

def water_wheel(c):
    c.x += c.band(150, 1400, 0.45) * c.swell(8, 0.5) + c.band(40, 160, 0.5)
    for i in range(8):  # skovlene slår i vannet
        c.add(i * 0.75 + c.rng.uniform(0, 0.05), c.hit(0.5, 0.05, 0.12, 400, 4000), 0.9)
    creak(c, 1.3, 310, 0.5, 0.7)
    creak(c, 4.4, 250, 0.6, 0.6)


def windmill(c):
    for i in range(4):  # seilene sveiper forbi
        c.add(i * 1.5, c.hit(1.2, 0.5, 0.3, 120, 700), 1.0)
    c.x += c.band(50, 220, 0.35)
    creak(c, 0.7, 220, 0.7, 0.8)
    creak(c, 3.8, 180, 0.9, 0.7)


def wind_turbine(c):
    for i in range(4):  # tre store blader: dype sus
        c.add(i * 1.0, c.hit(1.0, 0.45, 0.22, 90, 600), 1.2)
    c.x += c.band(40, 140, 0.3) + c.tone(118, 0.08) + c.tone(236, 0.03)


def water_turbine(c):
    c.x += c.band(60, 500, 0.8) * c.swell(12, 0.25) + c.band(800, 4000, 0.2)
    c.x += c.tone(75, 0.35) + c.tone(150, 0.2) + c.tone(225, 0.08)


def steam_engine(c):
    for i in range(8):  # pust og stempelslag, annenhver sterkest
        c.add(i * 0.5, c.hit(0.4, 0.02, 0.1, 500, 5000), 1.0 if i % 2 == 0 else 0.65)
        c.add(i * 0.5 + 0.22, c.hit(0.15, 0.002, 0.03, 80, 900, ((140, 1.0, 0.05),)), 0.7)
    c.x += c.band(2000, 7000, 0.06) + c.band(40, 150, 0.25)


def steam_turbine(c):
    c.x += c.band(1500, 7000, 0.22) + c.band(100, 500, 0.4)
    for hz, gain in ((220, 0.3), (440, 0.18), (880, 0.1), (1320, 0.06), (2640, 0.025)):
        c.x += c.tone(hz, gain) * c.swell(3, 0.15, hz / 1000)


def hum(c):
    for hz, gain in ((100, 0.6), (200, 0.35), (300, 0.12), (400, 0.07), (600, 0.03)):
        c.x += c.tone(hz, gain)
    c.x += c.tone(100.5, 0.25) + c.band(1000, 5000, 0.02)


def gears(c):
    for i in range(48):  # tannhjulene tikker jevnt
        c.add(i * 4 / 48, c.hit(0.06, 0.001, 0.012, 700, 3500, ((900 + 250 * (i % 3), 0.5, 0.012),)), 0.6 + 0.4 * (i % 4 == 0))
    c.x += c.band(80, 400, 0.3) + c.tone(96, 0.2)


def transformer(c):
    for hz, gain in ((100, 0.3), (200, 0.6), (300, 0.3), (500, 0.1), (700, 0.05)):
        c.x += c.tone(hz, gain)
    c.x += c.tone(200.5, 0.2)


def fire(c):
    c.x += c.band(60, 500, 0.5) * c.swell(9, 0.3) + c.band(600, 2500, 0.08)
    for _ in range(int(c.n / SR * 9)):  # knitring
        c.add(c.rng.uniform(0, c.n / SR), c.hit(0.03, 0.001, 0.005, 1500, 9000), c.rng.uniform(0.2, 0.9))


# ── Nordic Smithing ──────────────────────────────────────────────────────────────────────────

def trip_hammer(c):
    for i in range(5):
        anvil(c, i * 0.8 + 0.35, 1.0 if i % 2 == 0 else 0.8, 1 + 0.02 * (i % 3))
        creak(c, i * 0.8, 260, 0.2, 0.25)
    c.x += c.band(50, 200, 0.05)


def anvil_strike(c):
    anvil(c, 0.0, 1.0)
    anvil(c, 0.22, 0.45, 1.01)


def pour(c):
    env = np.minimum(1, c.t / 0.15) * np.clip((c.t[-1] - c.t) / 0.8, 0, 1)
    c.x += (c.band(1800, 8000, 0.4) * np.exp(-c.t / 0.9) + c.band(150, 900, 0.6) * c.swell(17, 0.7)) * env
    for _ in range(14):
        c.add(c.rng.uniform(0.1, 1.4), c.hit(0.08, 0.004, 0.02, 0, 0, ((c.rng.uniform(250, 700), 1.0, 0.03),)), 0.5)


# ── Nordic Logistics ─────────────────────────────────────────────────────────────────────────

def valve(c):
    for i in range(5):
        c.add(i * 0.09, c.hit(0.12, 0.002, 0.03, 500, 3000, ((410 + 60 * i, 0.7, 0.04),)), 0.8)
    c.add(0.5, c.hit(0.4, 0.002, 0.08, 100, 1500, ((180, 1.0, 0.1),)), 1.0)


def order_sent(c):
    for i, hz in enumerate((660, 990)):
        c.add(i * 0.12, c.hit(0.3, 0.005, 0.08, 0, 0, ((hz, 1.0, 0.1), (hz * 2, 0.2, 0.06))), 1.0)
    c.add(0.28, c.hit(0.3, 0.03, 0.09, 700, 4000), 0.25)  # sug i røret


def tank_clank(c):
    anvil(c, 0.0, 1.0, 0.45)
    anvil(c, 0.35, 0.6, 0.6)


# ── Nordic Oil ───────────────────────────────────────────────────────────────────────────────

def pumpjack(c):
    creak(c, 0.3, 190, 1.2, 0.8)
    creak(c, 2.3, 150, 1.0, 0.6)
    for at in (1.7, 3.6):
        c.add(at, c.hit(0.6, 0.004, 0.12, 60, 700, ((110, 1.5, 0.15),)), 1.0)
    c.x += c.band(60, 250, 0.12)


def drill(c):
    c.x += c.band(80, 600, 0.6) * c.swell(28, 0.5) + c.band(900, 3500, 0.18) * c.swell(5, 0.4) + c.tone(55, 0.4)


def engine(c, fires, hz):
    """En motor: `fires` tenninger i sekundet, hver et kort dunk."""
    n = round(fires * c.n / SR)
    for i in range(n):
        c.add(i * c.n / SR / n, c.hit(0.12, 0.002, 0.022, 60, 1800, ((hz, 1.4, 0.03),)), 1.0 if i % 4 == 0 else 0.7)
    c.x += c.band(100, 900, 0.15) + c.tone(hz / 2, 0.2)


def petrol(c):
    engine(c, 26, 130)


def diesel(c):
    engine(c, 13, 75)


def bubbles(c, per_second, low, high):
    for _ in range(int(c.n / SR * per_second)):
        hz = c.rng.uniform(low, high)
        k = Clip("b", 0.09)
        k.x = np.sin(2 * np.pi * (hz * k.t + hz * 3 * k.t ** 2)) * np.sin(np.pi * k.t / k.t[-1]) ** 2
        c.add(c.rng.uniform(0, c.n / SR), k.x, c.rng.uniform(0.2, 0.8))


def refinery(c):
    c.x += c.band(50, 300, 0.45) + c.band(3000, 8000, 0.05) * c.swell(2, 0.8) + c.tone(90, 0.12)
    bubbles(c, 7, 150, 450)


def chemical(c):
    c.x += c.band(120, 500, 0.2) + c.tone(120, 0.15) + c.tone(240, 0.06)
    bubbles(c, 12, 300, 900)


# ── Nordic Enemies ───────────────────────────────────────────────────────────────────────────

def voice(c, f0, f1, formants, rough=0.0, breath=0.1):
    """En strupelyd: tone fra f0 til f1 Hz gjennom noen resonanser, `rough` er knurr og `breath` er luft."""
    length = c.t[-1]
    hz = f0 + (f1 - f0) * c.t / length + 0.02 * f0 * np.sin(2 * np.pi * 5 * c.t)
    phase = 2 * np.pi * np.cumsum(hz) / SR
    src = sum(np.sin(k * phase) / k for k in range(1, 30))
    src = src * (1 - rough * (0.5 + 0.5 * np.sin(2 * np.pi * 31 * c.t))) + breath * c.band(200, 6000)
    f = np.fft.rfftfreq(c.n, 1 / SR)
    shape = sum(g / (1 + ((f - at) / w) ** 2) for at, w, g in formants)
    env = np.minimum(1, c.t / 0.08) * np.clip((length - c.t) / (length * 0.4), 0, 1)
    c.x += np.fft.irfft(np.fft.rfft(src) * shape, c.n) * env


GROAN = ((450, 90, 1.0), (850, 120, 0.6), (2400, 300, 0.1))
GRUNT = ((600, 100, 1.0), (1100, 140, 0.7), (2500, 300, 0.2))


def hiss(c):
    c.x += c.band(3500, 11000) * np.sin(np.pi * c.t / c.t[-1]) ** 0.7


def lynx(c, f0=210, f1=330):
    voice(c, f0, f1, ((900, 200, 1.0), (2100, 350, 0.8), (3600, 500, 0.4)), 0.8, 0.5)


def lynx_hurt(c):
    lynx(c, 420, 280)


def draug(c):
    voice(c, 95, 70, GROAN, 0.3, 0.35)


def draug_hurt(c):
    voice(c, 140, 90, GROAN, 0.5, 0.35)


def dweller(c):
    voice(c, 70, 55, GROAN, 0.7, 0.2)


def dweller_hurt(c):
    voice(c, 110, 70, GROAN, 0.8, 0.2)


def nokken(c):
    voice(c, 160, 130, GROAN, 0.2, 0.15)
    bubbles(c, 14, 250, 700)


def nokken_hurt(c):
    voice(c, 260, 150, GRUNT, 0.3, 0.2)
    bubbles(c, 20, 300, 900)


def robber(c):
    voice(c, 125, 105, GRUNT, 0.2, 0.15)


def robber_hurt(c):
    voice(c, 210, 140, GRUNT, 0.35, 0.25)


# addon: { lyd-id: (bygger, sekunder, løkke, volum) }
SOUNDS = {
    "nordic_power": {
        "water_wheel": (water_wheel, 6, True, 0.6), "windmill": (windmill, 6, True, 0.6),
        "wind_turbine": (wind_turbine, 4, True, 0.75), "water_turbine": (water_turbine, 4, True, 0.55),
        "steam_engine": (steam_engine, 4, True, 0.6), "steam_turbine": (steam_turbine, 4, True, 0.45),
        "hum": (hum, 2, True, 0.25), "transformer": (transformer, 2, True, 0.25),
        "gears": (gears, 4, True, 0.4), "boiler_fire": (fire, 4, True, 0.55),
    },
    "nordic_smithing": {
        "trip_hammer": (trip_hammer, 4, True, 0.7), "anvil": (anvil_strike, 1.1, False, 0.6), "pour": (pour, 1.8, False, 0.6),
        "smelter_fire": (fire, 6, True, 0.65),
    },
    "nordic_logistics": {
        "valve": (valve, 1.0, False, 0.6), "order": (order_sent, 0.7, False, 0.35), "tank_clank": (tank_clank, 1.3, False, 0.7),
    },
    "nordic_oil": {
        "pumpjack": (pumpjack, 4, True, 0.6), "drill": (drill, 2, True, 0.6), "petrol_engine": (petrol, 2, True, 0.5),
        "diesel_engine": (diesel, 2, True, 0.7), "refinery": (refinery, 4, True, 0.45), "chemical_plant": (chemical, 4, True, 0.45),
    },
    "nordic_enemies": {
        "viper_idle": (hiss, 0.8, False, 0.25), "viper_hurt": (hiss, 0.35, False, 0.4),
        "lynx_idle": (lynx, 0.8, False, 0.4), "lynx_hurt": (lynx_hurt, 0.45, False, 0.55),
        "draug_idle": (draug, 1.6, False, 0.45), "draug_hurt": (draug_hurt, 0.6, False, 0.6),
        "barrow_dweller_idle": (dweller, 1.8, False, 0.45), "barrow_dweller_hurt": (dweller_hurt, 0.7, False, 0.6),
        "nokken_idle": (nokken, 1.5, False, 0.4), "nokken_hurt": (nokken_hurt, 0.6, False, 0.55),
        "robber_idle": (robber, 0.5, False, 0.3), "robber_hurt": (robber_hurt, 0.4, False, 0.55),
    },
}

# Lyd-id-er som bruker samme fil som en annen: et dyr uten egen `_die` eller `_hurt` er stille.
ALSO = {
    "nordic_enemies": {
        **{f"{m}_die": (f"{m}_hurt", [0.7, 0.75]) for m in ("viper", "lynx", "draug", "barrow_dweller", "nokken")},
        **{f"{m}_{k}": (f"robber_{'idle' if k == 'idle' else 'hurt'}", p)
           for m, p in (("robber", [0.95, 1.05]), ("archer", [1.05, 1.15]), ("chief", [0.8, 0.85]))
           for k in ("idle", "hurt", "die") if (m, k) not in (("robber", "idle"), ("robber", "hurt"))},
    },
}


def write(path, x, loop):
    if loop:
        x = x - x.mean()
        x = x * LOOP_RMS / np.sqrt(np.mean(x ** 2))
        x = PEAK * np.tanh(x / PEAK)  # myk grense på slagene
    else:
        x = x * PEAK / np.abs(x).max()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis",
                    "-q:a", "2", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)],
                   input=x.astype("<f4").tobytes(), check=True)


for mod, sounds in SOUNDS.items():
    src = ROOT / "addons" / mod / "src"
    (src / "sounds").mkdir(exist_ok=True)
    table = {}
    for name, (build, seconds, loop, volume) in sounds.items():
        if build:  # None = en ekte lydfil ligger der alt
            c = Clip(name, seconds)
            build(c)
            write(src / "sounds" / f"{name}.ogg", c.x, loop)
        table[f"{mod}:{name}"] = {"file": name, "volume": volume, **({"loop": True} if loop else {"pitch": [0.95, 1.05]})}
        print(mod, name, (src / "sounds" / f"{name}.ogg").stat().st_size)
    for name, (file, pitch) in ALSO.get(mod, {}).items():
        table[f"{mod}:{name}"] = {**table[f"{mod}:{file}"], "pitch": pitch}
    (src / "sounds.json").write_text(json.dumps({"sounds": table}, indent=2) + "\n")
