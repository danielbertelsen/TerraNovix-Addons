#!/usr/bin/env python3
"""Lager stempelet «Alpedal» (punkt 511): src/stamps/alpedal.bin (én byte per punkt) og stempelets del av src/worldgen.json.
Målene er lest av kartet (900 x 1200 blokker) og snittene A-A, B-B og C-C over promobildet; Y 128 i snittene er 0 her.
Kartet ligger midt i stempelet. Fjellene bak fossen og liene utenfor kartet er improvisert og går ned til 0 mot kanten.
Bare landform: elva og fjellvatnet regnes av kjernen (kilden er et water_in-punkt i vatnet).
Bruk: python3 tools/lag_stempel_alpedal.py"""
import json, os
import numpy as np

RES, W, H = 2, 768, 960              # 1536 x 1920 blokker
OX, OZ = 318, 500                    # kartets nordvesthjørne i stempelet (blokker)
LO, HI = -8.0, 298.0                 # 1,2 blokk per byte
FALL = 120                           # fossen (z i kartet)
X, Z = np.meshgrid(np.arange(W) * RES - OX + 0.0, np.arange(H) * RES - OZ + 0.0)  # kartets koordinater

def S(a, b, t):
    q = np.clip((t - a) / (b - a), 0, 1)
    return q * q * (3 - 2 * q)

def noise(scale, seed):
    g = np.random.default_rng(seed).random((int(H * RES / scale) + 3, int(W * RES / scale) + 3))
    gx, gz = (X + OX) / scale, (Z + OZ) / scale
    i, j = gx.astype(int), gz.astype(int)
    fx, fz = gx - i, gz - j
    fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
    return (g[j, i] * (1 - fx) + g[j, i + 1] * fx) * (1 - fz) + (g[j + 1, i] * (1 - fx) + g[j + 1, i + 1] * fx) * fz

def fbm(s, seed): return sum(noise(s / 2 ** k, seed + k) * 0.5 ** k for k in range(4)) / 1.875
def ridged(s, seed): return sum((1 - np.abs(2 * noise(s / 2 ** k, seed + k) - 1)) * 0.5 ** k for k in range(4)) / 1.875

def blur(a, blocks):
    k = max(1, int(blocks / RES / 2))
    for _ in range(3):
        for ax in (0, 1):
            p = [(0, 0), (0, 0)]; p[ax] = (k + 1, k)
            c = np.cumsum(np.pad(a, p, mode='edge'), axis=ax)
            n = a.shape[ax]
            a = (np.take(c, np.arange(n) + 2 * k + 1, ax) - np.take(c, np.arange(n), ax)) / (2 * k + 1)
    return a

# Kartet ovenfra: elvas midtlinje og kantene av den åpne dalbunnen (x, z)
RIVER = np.array([(470, 0), (463, 55), (455, 120), (455, 180), (480, 253), (430, 330), (401, 380), (417, 455), (463, 533), (435, 590), (409, 628),
                  (428, 690), (465, 736), (453, 805), (416, 909), (440, 955), (465, 987), (441, 1060), (483, 1128), (498, 1200), (500, 1420)], float)
WEST = np.array([(352, 128), (302, 178), (258, 221), (308, 332), (240, 438), (265, 545), (208, 640), (100, 700), (80, 830), (170, 880), (143, 970), (169, 1096), (126, 1200)], float)
EAST = np.array([(536, 115), (600, 147), (620, 185), (640, 263), (617, 315), (670, 395), (631, 491), (678, 571), (825, 645), (850, 760), (835, 905), (815, 1045), (745, 1200)], float)
# Snitt B-B: vannflata langs elva nedenfor fossen (z i kartet, høyde); fjellvatnet står på 108
WZ = [120, 180, 250, 380, 455, 535, 580, 690, 740, 805, 865, 987, 1030, 1130, 1200, 1420]
WY = [48, 45, 44, 32, 30, 25, 23, 18, 14, 10, 10, 8, 4, 3, 0, -2]

z1 = Z[:, 0]
rx = np.interp(z1, RIVER[:, 1], RIVER[:, 0]); xw = np.interp(z1, WEST[:, 1], WEST[:, 0]); xe = np.interp(z1, EAST[:, 1], EAST[:, 0])
def soft(v, k=13): return np.convolve(np.pad(v, k // 2, mode='edge'), np.ones(k) / k, 'valid')
rx, xw, xe = soft(rx, 21), soft(xw, 61), soft(xe, 61)
d, rz = np.full(X.shape, 1e9), np.zeros(X.shape)   # avstand fra elva, og hvor langs den (z)
for a in range(0, H, 3):
    q = np.hypot(X - rx[a], Z - z1[a]); m = q < d
    d[m], rz[m] = q[m], z1[a]
rz = blur(rz, 24)
west = X < rx[:, None]
river = np.interp(rz, WZ, WY)

# Dalen (snitt A-A og C-C): elveleie, elveskrent, terrasse
terr = np.interp(rz, [120, 250, 500, 800, 950, 1100, 1200, 1420], [66, 64, 58, 50, 40, 32, 24, 8]) + 16 * ~west * S(820, 900, rz) * S(1130, 1020, rz)
rise = np.interp(d, [0, 14, 24, 45, 64, 88, 125, 260], [-5, -4, 3, 0.36 * 45, 0.62 * 45, 0.85 * 45, 0.95 * 45, 45]) / 45   # andel av høyden opp til terrassen
rise = np.where(d < 24, 0, np.clip((rise * 45 - 3) / 42, 0, 1))
crag = S(620, 720, rz) * S(1190, 1080, rz) * S(0.25, 0.6, fbm(130, 141) + 0.25 * ~west)      # berg i trinn langs juvet ved brua og gruva
st = rise * 5 + 0.9 * (fbm(46, 151) - 0.5) * S(0, 0.15, rise) * S(1, 0.85, rise)
rise = rise + crag * (np.clip((np.floor(st) + S(0.62, 1.0, st % 1)) / 5, 0, 1) - rise)
# Kjernen graver elva ned i dette landet (bunnen havner ca. 11 under det, så den treffer snittene).
valley = river + np.interp(d, [0, 14, 24], [6, 7, 9]) + rise * np.maximum(terr - river - 9, 0) + 2.5 * (fbm(120, 31) - 0.5) * S(60, 160, d)

# Liene (skog) stiger utenfor dalbunnen, høyest i nord; gruveberget i øst (C-C: 203 ved x 686, 221 ved x 835)
out = np.where(west, xw[:, None] - X, X - xe[:, None])
side = 72 * S(0, 260, out) * (0.55 + 0.75 * ridged(330, 71)) * np.interp(z1, [0, 500, 900, 1200], [1.2, 1.0, 0.8, 0.45])[:, None]
mine = 44 * np.clip((X - 545) / 290, 0, 1) * S(800, 900, Z) * S(1130, 1010, Z)
# Fjellene i bakgrunnen (improvisert etter promobildet): spisse tinder med egger på hver side av fossen, lavere rett bak vatnet
wx, wz = X + 70 * (fbm(170, 111) - 0.5), Z + 70 * (fbm(170, 121) - 0.5)
peaks = np.zeros_like(X)
for i, (px, pz, ph) in enumerate([(-60, 190, 205), (70, 60, 262), (185, -75, 285), (300, -190, 235), (440, -270, 195), (575, -190, 250),
                                  (690, -70, 292), (815, 60, 262), (945, 200, 215), (10, -130, 225), (880, -120, 230)]):
    q, an = np.hypot(wx - px, wz - pz), np.arctan2(wz - pz, wx - px)
    egg = 1 + 0.30 * np.abs(np.sin(1.5 * an + 1.7 * i)) + 0.12 * np.abs(np.sin(3.5 * an + i))   # 1 langs eggene, brattere i flankene mellom dem
    peaks = np.maximum(peaks, ph - 0.62 * egg * q)
peaks += (26 * (ridged(110, 21) - 0.6) + 9 * (ridged(36, 22) - 0.6)) * S(60, 150, peaks)
peaks = blur(np.maximum(peaks, 0), 5)
# Platået med fjellvatnet, og fossestupet ned i dalen (breiere enn elva, ujevn kant)
edge_z = FALL + (70 * (fbm(110, 91) - 0.5) + 30 * (fbm(40, 95) - 0.5) + 45 * S(60, 300, np.abs(X - 462))) * S(20, 80, np.abs(X - 462))
lip = S(edge_z + 5, edge_z - 5, Z)                     # 1 nord for stupet
plateau = 119 + 5 * fbm(140, 81) + 9 * S(60, 140, np.abs(X - 462)) + 60 * S(-180, -240, Z)   # stiger bak vatnet, så utløpet alltid er mot fossen
north = S(300, 170, np.abs(X - 462))                   # platåets bredde
h = valley + side + mine
h += 7 * S(0.60, 0.68, fbm(52, 161)) * S(70, 120, d) * S(560, 700, Z)          # bergknauser i forgrunnen
h = np.maximum(h, h * (1 - lip * north) + plateau * lip * north)
h = np.maximum(h, peaks * S(110, 240, np.hypot(X - 465, Z - np.clip(Z, -60, 230))))
# Fjellvatnet: ei avlang, ujevn skål langs dalen. Kjernen fyller den til utløpet og graver elva derfra: vannflata havner ca. 9 under
# renna (elvas dybde ved flow 9000), så terskelen ligger på 118 (renna faller derfra mot fossen, ellers demmer hun opp helt ut på kanten) og bunnen langt under vannflata (ellers tørker vatnet ut).
LAKE = 108
lx, lz = X - 465 - 40 * np.sin((Z + 20) / 58) * S(10, -40, Z), Z + 96
bowl = np.hypot(lx / 78, lz / 122) * (1 + 1.3 * (fbm(105, 171) - 0.5) + 0.7 * (fbm(55, 181) - 0.5))   # 1 = strandlinja
bowl = np.maximum(bowl, np.interp(Z, [-225, -175, -25, 25], [1.3, 0, 0, 1.3]))   # lukket i nord; terskelen minst 90 blokker fra stupet
basin = np.interp(bowl, [0, 0.55, 0.85, 1, 1.12, 1.3], [LAKE - 26, LAKE - 20, LAKE - 9, LAKE, LAKE + 7, LAKE + 11])
h = np.where(bowl < 1.3, np.minimum(h, basin), h)
gut = S(62, 26, d) * (Z > -20) * (Z < FALL + 4) * (bowl > 1)
h = h * (1 - gut) + np.minimum(h, np.interp(Z, [25, 60, FALL], [LAKE + 12, LAKE + 4, LAKE - 2])) * gut
# Flater: landsbyterrassen (Y 176-180) og industrihylla (Y 180)
for px, pz, ax, az, lvl in [(200, 760, 118, 112, 49), (735, 700, 105, 58, 52)]:
    q = np.hypot((X - px) / ax, (Z - pz) / az)
    w = S(1.45, 0.92, q)
    h = h * (1 - w) + (lvl + 1.5 * (fbm(90, 61) - 0.5)) * w
# Bekken på østsida (hjulvannet på kartet): fra lia, forbi industrihylla og ned i elva nord for brua. Renna faller hele veien.
def along(pts, step=4.0):      # punkter tett langs en linje, og avstanden fra start
    pts = np.array(pts, float); n = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
    t = np.arange(0, n[-1] + step, step).clip(max=n[-1])
    return np.interp(t, n, pts[:, 0]), np.interp(t, n, pts[:, 1]), t
def near_path(px, pz, reach):  # avstand til linja og nærmeste punkt på den (bare innen reach)
    dist, idx = np.full(X.shape, 1e9), np.zeros(X.shape, int)
    m = (X > px.min() - reach) & (X < px.max() + reach) & (Z > pz.min() - reach) & (Z < pz.max() + reach)
    xs, zs = X[m], Z[m]; dd = np.full(xs.shape, 1e9); ii = np.zeros(xs.shape, int)
    for k in range(len(px)):
        q = np.hypot(xs - px[k], zs - pz[k]); c = q < dd
        dd[c], ii[c] = q[c], k
    dist[m], idx[m] = dd, ii
    return dist, idx
at = lambda a, x, z: a[np.clip(np.rint((z + OZ) / RES).astype(int), 0, H - 1), np.clip(np.rint((x + OX) / RES).astype(int), 0, W - 1)]
CREEK = [(813, 572), (800, 622), (782, 640), (712, 636), (690, 660), (680, 710), (640, 738), (580, 742), (520, 748), (478, 752), (462, 745)]
bx, bz, bt = along(CREEK)
bx, bz = np.convolve(np.pad(bx, 5, mode='edge'), np.ones(11) / 11, 'valid'), np.convolve(np.pad(bz, 5, mode='edge'), np.ones(11) / 11, 'valid')
low = np.min([at(h, bx + a, bz + b) for a in (-10, 0, 10) for b in (-10, 0, 10)], axis=0)
bed = np.minimum.accumulate(low - 1 - 0.004 * bt)
bed = np.maximum(bed, np.interp(752, WZ, WY) + 6)
cd, ci = near_path(bx, bz, 70)
h = np.where(cd < 60, np.minimum(h, bed[ci] + np.interp(cd, [0, 5, 14, 60], [0, 0.5, 5, 45])), h)

# Ramper ved brua (linja A-A): jevn bane fra terrenget ut til hvert brufeste, med loddrett kant mot juvet. Høyden er banens (snitt A-A).
A0, U = np.array([160.0, 850.0]), np.array([647.0, -98.0]) / np.hypot(647, 98)
deck = lambda s: 49 + (s - 199) * 9 / 455
WEND, EEND = 226, 366                                  # brufestene (blokker langs A-A)
sa, sp = (X - A0[0]) * U[0] + (Z - A0[1]) * U[1], np.abs((X - A0[0]) * -U[1] + (Z - A0[1]) * U[0])
for a, b, sign in [(WEND, WEND - 110, -1), (EEND, EEND + 130, 1)]:
    q = (sa - a) * sign                                # blokker inn fra brufestet
    w = S(24, 8, sp) * S(-3, 0, q) * S(abs(b - a), abs(b - a) - 50, q)
    h = h * (1 - w) + deck(sa) * w

# Ned mot kanten av stempelet, med ujevn grense
ex, ez = np.minimum(X + OX, W * RES - RES - X - OX), np.minimum(Z + OZ, H * RES - RES - Z - OZ)
edge, wob = np.minimum(ex, ez), 90 * (fbm(220, 101) - 0.5)
taper = S(20, 330, ex + wob) * S(20, 330, ez + wob)
near = S(140, 30, d) * (Z > 1000)                      # elveleiet beholdes helt ut i sør
h = np.where(h > 0, h * np.maximum(taper, 0), h)
h = h * (1 - near) + np.minimum(h, np.maximum(valley, -4)) * near
h = np.where(edge < 90, np.maximum(h, -4), h)

assert h.min() >= LO and h.max() <= HI, (h.min(), h.max())
here = os.path.dirname(os.path.abspath(__file__))
src = os.path.join(here, '..', 'src')
os.makedirs(os.path.join(src, 'stamps'), exist_ok=True)
np.clip(np.rint((h - LO) * 255 / (HI - LO)), 0, 255).astype(np.uint8).tofile(os.path.join(src, 'stamps', 'alpedal.bin'))

P = lambda x, z: [round(float(x + OX) / RES, 1), round(float(z + OZ) / RES, 1)]
entry = {"id": "nordic_biomes:alpedal", "file": "stamps/alpedal.bin", "width": W, "height": H, "res": RES, "lo": LO, "hi": HI,
         "rotation": "free", "weight": 1.0, "land_min": 4, "land_max": 90, "blend": 96,
         "links": [{"kind": "water_in", "at": P(465, -100), "flow": 9000}, {"kind": "water_out", "at": [round((500 + OX) / RES, 1), H - 1]},
                   {"kind": "water_in", "at": P(813, 572), "flow": 900},
                   {"kind": "road", "at": P(5, 590), "width": 5}, {"kind": "road", "at": P(895, 715), "width": 5}]
                  + [{"kind": k, "at": P(*(A0 + U * t)), "width": 6} for k, t in [("bridge", WEND - 2), ("bridge", EEND + 2), ("road", WEND - 60), ("road", EEND + 75)]]
                  + [{"kind": "building", "at": P(x, z)} for x, z in [(130, 757), (188, 712), (233, 692), (176, 752), (211, 787), (149, 820), (780, 677)]]}
path = os.path.join(src, 'worldgen.json')
doc = json.load(open(path, encoding='utf-8'))
print("høyde", round(h.min(), 1), round(h.max(), 1), "| likt innslag i worldgen.json:", doc["stamps"][0] == entry)
if doc["stamps"][0] != entry:
    text = open(path, encoding='utf-8').read()
    at = text.index('[', text.index('"stamps"'))
    _, end = json.JSONDecoder().raw_decode(text[at:])
    open(path, 'w', encoding='utf-8').write(text[:at] + json.dumps([entry], ensure_ascii=False) + text[at + end:])
