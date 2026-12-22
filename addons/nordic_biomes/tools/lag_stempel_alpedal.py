#!/usr/bin/env python3
"""Lager stempelet «Alpedal» (punkt 507): src/stamps/alpedal.bin, én byte per punkt (384 x 384 punkter, 4 blokker per punkt = 1536 blokker).
Etter promobildet: åpen dal med bekk fra nordkanten, foss ned fra en benk i nord, snødekte fjell rundt, landsbyeng i vest,
terrassert li og klippe i øst, og en kløft med bru sørøst. Bare landform; vannet regnes av kjernen.
Bruk: python3 tools/lag_stempel_alpedal.py   (skriver filen og skriver ut linjene til worldgen.json)"""
import numpy as np, json, os

W = H = 384; RES = 4; LO, HI = -8.0, 247.0
rng = np.random.default_rng(507)
X, Z = np.meshgrid((np.arange(W)) * RES, (np.arange(H)) * RES)
X = X.astype(float); Z = Z.astype(float)
S = lambda a, b, t: np.clip((t - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((t - a) / (b - a), 0, 1))

def noise(scale, seed):
    r = np.random.default_rng(seed); n = 1
    g = r.random((int(1536 / scale) + 3, int(1536 / scale) + 3))
    gy, gx = Z / scale, X / scale
    i, j = gx.astype(int), gy.astype(int); fx, fy = gx - i, gy - j
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    return (g[j, i] * (1 - fx) + g[j, i + 1] * fx) * (1 - fy) + (g[j + 1, i] * (1 - fx) + g[j + 1, i + 1] * fx) * fy

def fbm(s, seed):
    return sum(noise(s / 2 ** k, seed + k) * 0.5 ** k for k in range(4)) / 1.875

def creek_x(z): return 768 + 110 * np.sin(z / 260 + 0.6) + 40 * np.sin(z / 97)
cx = creek_x(Z); d = np.abs(X - cx)
rn = np.maximum(np.abs(X - 768), np.abs(Z - 768)) / 768
ring = S(0.30 + 0.12 * Z / 1536, 0.64, rn) * (1.15 - 0.35 * Z / 1536)     
ridge = (1 - np.abs(2 * fbm(420, 11) - 1)) ** 2 * (0.75 + 0.25 * (1 - np.abs(2 * fbm(150, 21) - 1)))
edist = np.minimum(np.minimum(X, Z), np.minimum(1532 - X, 1532 - Z))
taper = S(0, 330, edist)                                                       # fjellene taper av mot kanten (kjernen blander videre)
mount = 112 * taper * ring * (0.45 + 0.55 * ridge) * S(40, 300, d)                    # fjell, men åpent langs bekken
floor = 30 * (1 - Z / 1536) + 2.5 * (fbm(260, 31) - 0.5) * 2
bench = 30 * (1 - S(318, 345, Z)) * taper                                              # benken nord for fossen
def blur(a, k):  # jevn ut (gjentatt glidende snitt), så fjellsidene ikke blir brattere enn bekker og elver tåler
    for _ in range(3):
        c = np.cumsum(np.pad(a, ((k, k), (0, 0)), mode='edge'), axis=0); a = (c[2 * k:] - c[:-2 * k]) / (2 * k)
        c = np.cumsum(np.pad(a, ((0, 0), (k, k)), mode='edge'), axis=1); a = (c[:, 2 * k:] - c[:, :-2 * k]) / (2 * k)
    return a
mount = blur(mount, 7)
h = floor + bench * S(0, 90, 1536 - Z) + mount
h += 3 * (fbm(60, 41) - 0.5) * S(250, 400, d) * (1 - ring)                     # små kupper
# bekkeløp (en liten renne så vannet finner veien)
h -= 10 * np.exp(-(d / 38) ** 2)
# kløft sørøst
canyon = S(1000, 1130, Z) * (1 - S(1250, 1390, Z))
h -= 48 * canyon * np.exp(-(d / 46) ** 4)
# terrassert li i øst
tz = S(650, 760, Z) * (1 - S(1220, 1330, Z)) * S(900, 1020, X)
t_h = h + 70 * S(880, 1500, X) * tz
h = h + tz * (np.floor(t_h / 7) * 7 + 7 * S(0.55, 1.0, (t_h / 7) % 1) - h)
# klippe i øst
dr = np.hypot(X - 1240, Z - 520)
h = np.maximum(h, 78 * S(215, 150, dr) + 4 * (fbm(40, 51) - 0.5))
# landsbyeng i vest og en liten flate ved mølla
for (px, pz, r, lvl) in [(400, 980, 170, 4.0), (1010, 770, 62, 2.0)]:
    dd = np.hypot(X - px, Z - pz); w = S(r, r * 0.62, dd)
    h = h * (1 - w) + (lvl + 1.2 * (fbm(90, 61) - 0.5)) * w
q = np.clip(np.rint((h - LO) * 255 / (HI - LO)), 0, 255).astype(np.uint8)
assert h.min() >= LO and h.max() <= HI, (h.min(), h.max())
out = os.path.join(os.path.dirname(__file__), '..', 'src', 'stamps', 'alpedal.bin')
os.makedirs(os.path.dirname(out), exist_ok=True)
q.tofile(out)
P = lambda x, z: [min(round(x / RES, 1), W - 1), min(round(z / RES, 1), H - 1)]
entry = {"id": "nordic_biomes:alpedal", "file": "stamps/alpedal.bin", "width": W, "height": H, "res": RES, "lo": LO, "hi": HI,
         "rotation": "free", "weight": 0.5, "land_min": 10, "land_max": 90, "blend": 96,
         "links": [{"kind": "water_in", "at": P(768 + 110 * np.sin(0.6) + 0, 0), "flow": 500},
                   {"kind": "water_out", "at": [round(float(creek_x(1535.0)) / RES, 1), H - 1]},
                   {"kind": "road", "at": P(0, 980), "width": 5}, {"kind": "road", "at": P(1535, 770), "width": 5},
                   {"kind": "bridge", "at": P(float(creek_x(1100.0)), 1100), "width": 6},
                   {"kind": "building", "at": P(330, 940)}, {"kind": "building", "at": P(450, 1010)}, {"kind": "building", "at": P(400, 880)}, {"kind": "building", "at": P(1010, 770)}]}
print(json.dumps(entry, ensure_ascii=False))
print("høyde", h.min(), h.max())
