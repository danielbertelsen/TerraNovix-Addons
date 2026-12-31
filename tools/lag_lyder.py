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
    (src / "sounds.json").write_text(json.dumps({"sounds": table}, indent=2) + "\n")
