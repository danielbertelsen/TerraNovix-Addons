"""Hjulmodellen og lydene til togene i Nordic Rails (laget med kode, ingen kilder utenfra). Trenger numpy og ffmpeg.
Kjør: python3 tools/lag_effekter.py <terranovix-checkout>"""
import math
import subprocess
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(sys.argv[1]) / "tools"))
from lag_glb import Modell  # noqa: E402

SRC = Path(__file__).resolve().parent.parent / "src"
R, KANT, Y = 0.41, 16, 0.4  # hjulet dekker blokkhjulet i boggien (blocks.lua), akselen er 0,4 over skinna


def hjulsats():
    """To hjul på en aksel langs z, midt mellom skinnene. Hjulflata er bildet `wheel`, slitebanen den nederste raden i det."""
    m = Modell("wheelset")
    p = [(R * math.cos(2 * math.pi * i / KANT), R * math.sin(2 * math.pi * i / KANT)) for i in range(KANT + 1)]
    uv = [(.5 + x / R * .47, .5 - y / R * .47) for x, y in p]
    for z0, z1 in ((-.86, -.64), (.64, .86)):
        for (a, b), (ta, tb) in zip(zip(p, p[1:]), zip(uv, uv[1:])):
            m.tri("side", (0, Y, z1), (a[0], Y + a[1], z1), (b[0], Y + b[1], z1), ((.5, .5), ta, tb))
            m.tri("side", (0, Y, z0), (b[0], Y + b[1], z0), (a[0], Y + a[1], z0), ((.5, .5), tb, ta))
            m.quad("side", (a[0], Y + a[1], z1), (a[0], Y + a[1], z0), (b[0], Y + b[1], z0), (b[0], Y + b[1], z1),
                   ((0, .99), (.02, .99), (.02, .97), (0, .97)))
    m.skriv(SRC / "models/wheelset.glb")


HZ, SEK = 32000, 2
t = np.arange(HZ * SEK) / HZ
rng = np.random.default_rng(542)


def stoy(lav, hoy):
    """Støy mellom to frekvenser som går rundt uten skjøt."""
    f = np.fft.rfft(rng.normal(size=t.size))
    hz = np.fft.rfftfreq(t.size, 1 / HZ)
    f[(hz < lav) | (hz > hoy)] = 0
    s = np.fft.irfft(f, t.size)
    return s / np.abs(s).max()


def slag(tid, hz, demp):
    """Et dempet slag i løkka, som ringer videre over skjøten."""
    d = (t - tid) % SEK
    return np.exp(-d * demp) * np.sin(2 * np.pi * hz * d)


def lagre(navn, s):
    (SRC / "sounds").mkdir(exist_ok=True)
    pcm = (s / np.abs(s).max() * 0.8 * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(HZ), "-ac", "1", "-i", "-", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "3", str(SRC / f"sounds/{navn}.ogg")], input=pcm, check=True)


hjulsats()
# Dieselmotor på tomgang: 12 tenninger i sekundet over en dyp brumming.
tenning = sum(slag(i / 12, 62 + 5 * (i % 3), 22) * (1 + .25 * (i % 2)) for i in range(12 * SEK))
lagre("engine", tenning + .35 * np.sin(2 * np.pi * 48 * t) + .2 * np.sin(2 * np.pi * 96 * t) + .25 * stoy(150, 900) * (1 + .5 * np.sin(2 * np.pi * 12 * t)))
# Hjul på skinner: rulling og ett dobbelt dunk over skjøten i hvert sekund.
dunk = sum(slag(s + d, 85, 30) + .4 * slag(s + d, 410, 60) for s in range(SEK) for d in (.1, .28))
lagre("rolling", .8 * stoy(60, 500) + .12 * stoy(1500, 4000) + .7 * dunk)
# Fløyta: tre toner i en trompetakkord med mykt anslag og litt luft, uten løkke (starter og slutter i stillhet).
tone = sum(np.sin(2 * np.pi * hz * k * t) / k ** 1.4 for hz in (311, 370, 466) for k in range(1, 7))
lagre("whistle", (tone / 6 + .15 * stoy(800, 5000)) * np.clip(t / .06, 0, 1) * np.clip((1.5 - t) / .35, 0, 1))
