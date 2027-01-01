#!/usr/bin/env python3
"""Lager stemplene «fjord» (punkt 867), «skjargard» (868), «rauker» og «tafjell» (869) for Nordic Biomes.
De tre første er kyststempler ("coast": true i kjernen): høyde 0 er havflata, og sør i kartet er sjøen. Tafjell ligger på land, høyde 0 = landet rundt.
Bare landform + knutepunkter; vann, elver og fosser regnes av kjernen, og bueportene er strukturer.
Bruk: python3 tools/lag_stempler_kyst.py [--npz fil]   (skriver src/stamps/*.bin og innslagene i src/worldgen.json; --npz: bare høydene)"""
import json, os, sys
import numpy as np
from scipy.ndimage import gaussian_filter, label
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lag_stempler_dal import Grid, S, soft, write, stamp_entry

def grid(w, h, res): return Grid(w, h, 0, 0, 0, 0, res)
def bump(g, sc, seed): return 2 * (g.fbm(sc, seed) - 0.5)                          # ca. -0,6..0,6

def to_line(g, pts):
    """Avstand (blokker) til en linje av (x, z, verdi), og verdien der den er nærmest."""
    P = np.array(pts, float)
    d, v = np.full(g.X.shape, 1e9), np.zeros(g.X.shape)
    for a, b in zip(P[:-1], P[1:]):
        e = b[:2] - a[:2]
        t = np.clip(((g.X - a[0]) * e[0] + (g.Z - a[1]) * e[1]) / (e @ e), 0, 1)
        q = np.hypot(g.X - a[0] - t * e[0], g.Z - a[1] - t * e[1])
        v = np.where(q < d, a[2] + t * (b[2] - a[2]), v); d = np.minimum(d, q)
    return d, v

def curve(pts, n=12):
    """Myk kurve (Catmull-Rom) gjennom punktene."""
    P = np.array(pts, float); P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for t in np.arange(n) / n:
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [P[-2]])

def fjord():
    """1300 x 2000 blokker: fjordarm 150-240 bred med en sidearm, vegger på 150-230, fire hengende daler med foss rett i fjorden, kystklipper i sør."""
    g = grid(1300, 2000, 2); X, Z = g.X, g.Z
    wx, wz = 26 * bump(g, 170, 11), 26 * bump(g, 170, 21)
    main = curve([(600, 300, 62), (560, 470, 80), (640, 680, 88), (780, 880, 92), (740, 1090, 100), (590, 1280, 104), (590, 1480, 112), (680, 1700, 135), (700, 2100, 190)])
    arm = curve([(770, 900, 78), (890, 770, 66), (985, 640, 56), (1010, 520, 46)])
    G = Grid(1300, 2000, 0, 0, 0, 0, 2); G.X, G.Z = X + wx, Z + wz                     # strandlinja bukter seg
    d1, w1 = to_line(G, main); d2, w2 = to_line(G, arm)
    sd = np.minimum(d1 - w1, d2 - w2) + 9 * bump(g, 55, 31)                           # < 0 = i fjorden
    # fjellet: høye kammer med skar, faller til lavland (14) i nord, øst og vest
    e = 1 / np.sqrt((X + 1) ** -2.0 + (1299 - X) ** -2.0 + (Z + 1) ** -2.0)            # avstand til kanten, med runde hjørner
    side = S(0, 290, e - 190 * g.fbm(260, 41) - 30 * bump(g, 70, 45))                 # ujevn fot, så fjellet ikke blir firkantet
    top = 165 + 105 * bump(g, 380, 51) + 150 * (g.ridged(260, 61) - 0.6) + 22 * bump(g, 60, 71) + 26 * (g.ridged(75, 75) - 0.6)
    top = np.maximum(top, 95) + 40 * S(60, 330, np.minimum(sd, 330))                   # høyest et stykke inn fra kanten
    steep = 16 + 34 * S(0.42, 0.68, g.fbm(230, 81))                                   # noen vegger er stup, andre lier
    u = np.maximum(sd, 0)
    ledge = 0.10 * np.sin(u / 9.0 + 5 * bump(g, 120, 91)) * np.exp(-u / 60)
    wall = np.clip(1 - np.exp(-u / steep) + ledge * S(4, 20, u), 0, 1.05)
    hill = 14 + 3 * bump(g, 90, 95) + (top - 14) * side
    h = np.maximum(hill * wall, 0.5 + 0.35 * u)
    h = np.minimum(h, hill)
    # hengende daler: bekken kommer ut høyt oppe og stuper i fjorden
    falls = []
    for k, line in enumerate([[(350, 610, 136), (410, 590, 126), (500, 575, 116), (560, 560, 110)],
                              [(1010, 1080, 138), (930, 1100, 124), (850, 1110, 112), (780, 1110, 106)],
                              [(350, 1205, 128), (420, 1240, 114), (490, 1260, 104), (560, 1270, 98)],
                              [(820, 420, 150), (890, 470, 134), (950, 520, 118), (1010, 560, 110)]]):
        c = curve(line); d, v = to_line(g, c)
        h = np.where(sd > 0, np.maximum(h, np.minimum(v + 0.25 * d, v + 14) * S(230, 60, d) * S(0, 12, sd)), h)    # bekken har alltid land rundt seg
        vale = v + 0.0045 * d ** 2 + 0.10 * d + 26 * S(12, 60, d) * (g.ridged(70, 87 + k) - 0.45)                                           # åpen dal, bekken ligger i bunnen
        rim = S(0, 7, sd)                                                               # kanten er et loddrett stup
        h = np.where(sd > 0, np.minimum(h, np.maximum(vale, 0.5)), h)
        lip = np.exp(-(d / 26) ** 2)
        h = np.where(sd > 0, h * (1 - lip) + np.maximum(np.minimum(v + 0.1 * d, hill), 0) * rim * lip, h)
        falls.append(c[2])
    # elvedalen innerst: flat dalbunn som stiger mot nord
    riv = curve([(560, -40, 17), (585, 60, 14), (570, 160, 9), (600, 260, 4), (600, 320, 2.5)]); d, v = to_line(g, riv)
    h = np.where(sd > 0, np.minimum(h, v + 0.02 * d + 0.030 * np.maximum(d - 42, 0) ** 2), h)
    # kysten i sør: loddrette klipper, 25-75 høye
    zc = 1660 + 120 * bump(g, 330, 101) + 60 * bump(g, 110, 111) - 90 * S(300, 0, np.minimum(X, 1298 - X))
    inn = zc - Z
    cliff = (48 + 34 * bump(g, 200, 121)) * S(0, 300, np.minimum(X, 1298 - X) + 150) * S(0, 9, inn) + 0.42 * np.maximum(inn, 0)
    h = np.where(sd > 0, np.minimum(h, cliff), h)
    # sjøbunnen: dyp U-formet fjord med terskel i munningen, slak sjøbunn utenfor
    deep = np.interp(Z, [280, 360, 700, 1300, 1600, 1760, 2000], [-6, -30, -62, -70, -44, -26, -30])
    fj = deep * S(0, 70, -sd) ** 0.7 - 1.5
    sea = -7 - 23 * S(0, 190, -inn) + 5 * bump(g, 130, 131)
    h = np.where(sd <= 0, np.minimum(fj, np.where(inn < 0, sea, 0) - 1.5), np.where(inn <= 0, sea, h))
    # noen skjær og en klippeøy utenfor
    for x, z, r, y in [(300, 1800, 34, 30), (1040, 1790, 42, 38), (1110, 1850, 14, 9), (230, 1855, 12, 6), (960, 1850, 10, 5), (400, 1865, 16, 10)]:
        q = np.hypot((X - x) / r, (Z - z) / (0.8 * r)) + 0.35 * bump(g, 30, 141)
        h = np.maximum(h, np.where(q < 1.7, y * S(1.12, 0.8, q) - 14 * S(0.95, 1.7, q), -99))
    links = [{"kind": "water_in", "at": g.pt(572, 60), "flow": 2600}] + [{"kind": "water_in", "at": g.pt(c[0], c[1]), "flow": f} for c, f in zip(falls, (900, 1100, 600, 500))]
    return g, h, links

def skjargard():
    """1500 x 1500 blokker: fastland med viker i nord, tett skjærgård av svaberg, og ytterst lave skjær. Sund på 15-30 blokkers dyp."""
    g = grid(1500, 1500, 2); X, Z = g.X, g.Z
    rng = np.random.default_rng(868)
    out = S(150, 1350, Z)
    bed = -21 - 8 * out + 5 * bump(g, 150, 211)                                       # dype sund: det grove kartet (16 blokker) må se sjø mellom holmene
    h = bed.copy()
    wx, wz = [70 * bump(g, 125, s) + 26 * bump(g, 46, s + 3) + 8 * bump(g, 17, s + 6) for s in (221, 241)]     # viker, odder og sund
    isl = [(420, 520, 135, 20), (930, 470, 150, 24), (690, 760, 115, 17), (1160, 720, 95, 15), (300, 860, 90, 14)]   # de store øyene
    for _ in range(330):
        z = 230 + 1160 * rng.random() ** 0.8
        r = np.exp(rng.normal(2.95, 0.55)) * (1.25 - 0.55 * (z / 1500))
        isl.append((rng.uniform(70, 1430), z, float(np.clip(r, 6, 62)), float(1.2 + 0.17 * np.clip(r, 6, 62) * rng.uniform(0.5, 1.5))))
    for k, (x, z, r, y) in enumerate(isl):
        a = np.radians(38 + rng.normal(0, 14)); ca, sa = np.cos(a), np.sin(a)           # isen skurte øyene i én retning
        R = int((2.6 * r + 60) / g.res); i, j = int(x / g.res), int(z / g.res)
        w = np.s_[max(0, j - R):j + R + 1, max(0, i - R):i + R + 1]
        dx, dz = X[w] + wx[w] * min(1, r / 60) - x, Z[w] + wz[w] * min(1, r / 60) - z
        p, q = ca * dx + sa * dz, -sa * dx + ca * dz
        rr = np.hypot(p / (1.45 * r), q / (0.72 * r))
        lee = 1 + 0.35 * np.clip(p / (1.45 * r), -1, 1)                                 # slak støtside, brattere leside
        dome = y * np.maximum(1 - rr ** 2, 0) ** 0.65 * lee
        skirt = -np.maximum(rr - 1, 0) * r * 1.1
        h[w] = np.maximum(h[w], np.where(rr < 1, dome, skirt))
    dry = np.maximum(h, 0)
    h = h + S(1, 6, dry) * (2.2 * bump(g, 38, 261) + 1.4 * (g.ridged(26, 271) - 0.62))    # rygger og sprekker i berget
    edge = np.minimum(np.minimum(X, 1498 - X), 1498 - Z)
    edge = np.minimum(edge, edge - 40 + 150 * bump(g, 160, 275))                        # ujevn ytterkant
    h = np.where(h > bed, bed + (h - bed) * S(16, 90, edge), h)
    # fastlandet
    zc = 190 + 95 * bump(g, 210, 281) + 40 * bump(g, 70, 291); inn = zc - Z
    land = np.minimum(1 + 0.16 * inn + 3 * bump(g, 60, 295) * S(0, 40, inn), 17 + 5 * bump(g, 120, 297))
    land = land * S(-80, 60, inn) + np.minimum(0.18 * inn, 0) * (inn < 0)
    h = np.where(inn > 0, np.maximum(land, 0.6), np.maximum(h, np.maximum(0.5 * inn - 0.4, bed)))
    return g, h, []

def rauker():
    """760 x 620 blokker, 1:1: kalksteinskyst med klint i nord, flat strandhylle og rundt 60 rauker på 6-26 blokker, noen ute i sjøen."""
    g = grid(760, 620, 1); X, Z = g.X, g.Z
    rng = np.random.default_rng(869)
    zc = 390 + 70 * bump(g, 210, 311) + 22 * bump(g, 60, 321); inn = zc - Z
    zk = zc - 165 + 55 * bump(g, 150, 331) + 14 * bump(g, 35, 341)                      # klinten
    shelf = 1.4 + 0.022 * np.maximum(inn, 0) + 0.9 * bump(g, 28, 351)
    side = S(0, 90, np.minimum(np.minimum(X, 759 - X), Z + 40))
    klint = (13 + 6 * bump(g, 130, 361)) * (0.35 + 0.65 * side)
    k = zk - Z
    h = np.where(inn > 0, np.maximum(shelf, 0.6) + klint * (0.72 * S(0, 4, k) + 0.28 * S(9, 13, k)), 0)
    h = np.where(inn <= 0, np.maximum(0.055 * inn - 0.6, -11 + 2 * bump(g, 90, 371)), h)
    spots = []
    for cx, cz, n in [(190, 330, 13), (330, 375, 12), (455, 345, 14), (590, 380, 11), (270, 440, 6), (520, 455, 7)]:
        for _ in range(n):
            spots.append((cx + rng.normal(0, 38), cz + rng.normal(0, 24)))
    for x, z in spots:
        if not (60 < x < 700 and 60 < z < 560): continue
        i, j = int(x), int(z)
        if k[j, i] > -14: continue
        r, y = rng.uniform(3.2, 8.5), rng.uniform(7, 26)
        w = np.s_[max(0, j - 22):j + 23, max(0, i - 22):i + 23]
        a = rng.uniform(0, np.pi); dx, dz = X[w] - x, Z[w] - z
        p, q = np.cos(a) * dx + np.sin(a) * dz, -np.sin(a) * dx + np.cos(a) * dz
        rr = np.hypot(p / (1.35 * r), q / (0.8 * r)) + 0.55 * bump(g, 9, 381)[w]
        body = y * (0.42 * S(1.25, 1.05, rr) + 0.38 * S(0.95, 0.78, rr) + 0.20 * S(0.5, 0.35, rr))    # smalere mot toppen
        foot = 1.6 * S(2.0, 1.2, rr)
        h[w] = np.maximum(h[w], np.where(rr < 2.0, np.maximum(h[w], -9) + np.maximum(body, foot), -99))
    links = [{"kind": "site", "at": g.pt(x, z), "radius": 16, "structure": "nordic_biomes:" + s} for x, z, s in
             [(400, 362, 'rock_arch_big'), (258, 345, 'rock_arch'), (652, 348, 'rock_arch_small')]]
    return g, h, links

def tafjell():
    """1300 x 1300 blokker: seks bratte platåer på 70-125 med ur ved foten, og enslige tårn på 40-85 rundt dem. Høyde 0 = landet rundt."""
    g = grid(1300, 1300, 2); X, Z = g.X, g.Z
    ground = 5 * bump(g, 260, 411) + 1.5 * bump(g, 60, 421)
    h = ground.copy()
    wx, wz = 58 * bump(g, 170, 431) + 16 * bump(g, 42, 441) + 5 * bump(g, 14, 445), 58 * bump(g, 170, 451) + 16 * bump(g, 42, 461) + 5 * bump(g, 14, 465)
    table = [(420, 420, 175, 125, 112), (820, 360, 120, 95, 92), (930, 700, 150, 190, 125), (520, 840, 150, 105, 82), (760, 1010, 95, 75, 70), (300, 690, 62, 74, 98)]
    towers = [(610, 560, 26, 86), (665, 640, 19, 70), (720, 540, 16, 58), (1090, 470, 24, 74), (270, 930, 22, 62), (640, 1130, 17, 46), (980, 1010, 24, 78), (1050, 940, 15, 52), (610, 250, 17, 50), (420, 1040, 15, 40), (230, 540, 18, 56)]
    for x, z, a, b, y in table + [(x, z, r, r, y) for x, z, r, y in towers]:
        big = min(1.0, min(a, b) / 70); m = min(a, b)
        out = (np.hypot((X + wx * big - x) / a, (Z + wz * big - z) / b) - 1) * m          # blokker utenfor kanten
        out = out + (1 - big) * 7 * bump(g, 22, 471)
        cap = y + 7 * bump(g, 110, 481) + 1.5 * bump(g, 30, 485)
        body = cap * (0.60 * S(2, -3, out) + 0.14 * S(-7, -11, out) + 0.26 * S(-13 * big - 2, -18 * big - 4, out))   # to hyller i stupet
        scree = 0.27 * y * np.exp(-np.maximum(out, 0) / (0.30 * y)) * S(1.5 * y, 0.4 * y, out)
        h = np.maximum(h, ground + np.maximum(body, scree))
    return g, h, [{"kind": "site", "at": g.pt(650, 480), "radius": 16, "structure": "nordic_biomes:rock_arch_big"}]

def arch(sid, L, W, H, ow, oh, seed):
    """En bueport i kalkstein: L lang, W bred, H høy, med en åpning ow bred og oh høy. Lagene går nedenfra og opp."""
    rng = np.random.default_rng(seed)
    n = rng.normal(0, 1, (H, W, L)); n = gaussian_filter(n, 1.6); n /= n.std()
    y, z, x = np.mgrid[0:H, 0:W, 0:L].astype(float)
    u, v = (x - (L - 1) / 2) / (L / 2), (z - (W - 1) / 2) / (W / 2)
    crown = H * (1 - 0.55 * np.abs(u + 0.12) ** 2.6)                                    # høyest litt til side for midten
    thick = 1.0 - 0.28 * np.sin(np.pi * np.clip(y / H, 0, 1))                           # smalest midt på
    solid = (y < crown - 1 + 0.9 * n) & (np.abs(v) < thick + 0.13 * n) & (np.abs(u) < 0.98 - 0.10 * y / H + 0.05 * n)
    hole = np.hypot((x - (L - 1) / 2 - 0.8) / (ow / 2), np.maximum(y - oh * 0.45, 0) / (oh * 0.55)) < 1 + 0.07 * n
    solid &= ~hole
    lab, k = label(solid)                                                               # ingen løse blokker
    if k > 1: solid = lab == 1 + np.argmax(np.bincount(lab.ravel())[1:])
    bed = (y + np.round(0.7 * n)) % 6 < 1                                               # bånd av stein i kalken
    ch = np.where(solid, np.where(bed, 'S', 'K'), ' ')
    ch = np.concatenate([np.repeat(ch[:1], 8, 0), ch])                                  # beina ned i bakken: en foundation ville fylt åpningen
    return {"id": "nordic_biomes:" + sid, "palette": {"K": "nordic_biomes:limestone", "S": "base:stone"}, "anchor": [L // 2, 9, W // 2], "rotate": True,
            "layers": [[''.join(row) for row in lay] for lay in ch],
            # bare der et stempel har en «site» til den: ingen flate i villmarka ligger 400 over havet
            "placement": {"spacing": 64, "chance": 1, "retro_distance": 0, "site": {"size": [8, 8], "land": 400, "tries": 1, "min_distance": 0}}}

ARCHES = [arch('rock_arch_big', 31, 11, 20, 13, 13, 1), arch('rock_arch', 21, 8, 14, 9, 9, 2), arch('rock_arch_small', 15, 6, 10, 7, 6, 3)]

def per(n, **kw): return [{"block": k if ':' in k else "nordic_biomes:" + k, n: v} for k, v in kw.pop('d').items()]
def patch(block, scale, amount, kind="pool", rim=None, dip=0): return {"kind": kind, "block": block, "rim": rim or block, "scale": scale, "amount": amount, "dip": dip}
# berget ligger i store flekker i gresset (patches), ikke blokk for blokk (speckle): det så urolig ut på avstand
# rarity 0: finnes bare på stemplene
BIOMES = [
    {"id": "nordic_biomes:skerries", "tags": ["temperate", "open", "coast"], "rarity": 0, "top": "base:grass", "fill": "nordic_biomes:gneiss", "cliff": "nordic_biomes:gneiss", "depth": 4,
     "speckle": per("per256", d={"nordic_biomes:lichen_floor": 8}),
     "patches": [patch("nordic_biomes:gneiss", 0.03, 0.6), patch("nordic_biomes:gneiss", 0.055, 0.4), patch("nordic_biomes:lichen_floor", 0.06, 0.1)],
     "plants": per("per256", d={"heather": 12, "short_meadow_grass": 14, "moss_campion": 6, "harebell": 4, "yarrow": 3, "base:tall_grass": 6}),
     "trees": [{"structure": "nordic_biomes:" + k, "per4096": v} for k, v in {"juniper_0": 4, "juniper_1": 3, "mountain_birch": 3, "pine_0": 1, "rowan_0": 1}.items()]},
    {"id": "nordic_biomes:limestone_coast", "tags": ["temperate", "open", "coast"], "rarity": 0, "top": "base:grass", "fill": "nordic_biomes:limestone", "cliff": "nordic_biomes:limestone", "depth": 12, "under": "nordic_biomes:limestone", "under_depth": 20,
     "speckle": per("per256", d={"nordic_biomes:lichen_floor": 6}),
     "patches": [patch("nordic_biomes:limestone", 0.03, 0.6), patch("nordic_biomes:limestone", 0.055, 0.35), patch("base:gravel", 0.05, 0.12)],
     "plants": per("per256", d={"short_meadow_grass": 20, "moss_campion": 7, "yarrow": 5, "harebell": 5, "thistle": 3, "base:tall_grass": 5, "oxeye_daisy": 3}),
     "trees": [{"structure": "nordic_biomes:" + k, "per4096": v} for k, v in {"juniper_0": 5, "juniper_1": 4, "pine_0": 1}.items()]}]

STAMPS = [  # id, form, lo, hi, felter
    ('fjord', fjord, -80.0, 300.0, dict(coast=True, weight=0.35, spacing=5000, land_min=2, land_max=90, blend=64)),
    ('skjargard', skjargard, -40.0, 60.0, dict(coast=True, biome='nordic_biomes:skerries', weight=0.45, spacing=5000, land_min=1, land_max=60, blend=64)),
    ('rauker', rauker, -20.0, 60.0, dict(coast=True, biome='nordic_biomes:limestone_coast', weight=0.4, spacing=4000, land_min=1, land_max=50, blend=32)),
    ('tafjell', tafjell, -15.0, 150.0, dict(weight=1.0, spacing=2000, land_min=2, land_max=90, blend=64))]

def save(stamps, structures, biomes):
    """Skriver stempelfilene og innslagene i worldgen.json (bytter ut egne innslag, resten av fila er urørt)."""
    here = os.path.dirname(os.path.abspath(__file__))
    ent, shapes = [], {}
    for sid, fn, lo, hi, kw in stamps:
        g, h, links, *mask = fn()
        shapes[sid], shapes['res_' + sid] = h.astype(np.float32), g.res
        print(sid, h.shape, round(float(h.min()), 1), round(float(h.max()), 1), 'land %.0f %%' % (100 * (h > 0).mean()))
        e = stamp_entry(g, sid, lo, hi, links, **kw)
        if mask:                                                                       # hvilket biom som ligger hvor: 0 = det klimaet gir, 1 = det første i lista ...
            e["biome_file"] = "stamps/%s_biomes.bin" % sid
            shapes['biom_' + sid] = mask[0].astype(np.uint8)
            if '--npz' not in sys.argv: open(os.path.join(here, '..', 'src', e["biome_file"]), 'wb').write(mask[0].astype(np.uint8).tobytes())
        if '--npz' not in sys.argv: write(g, h, e, lo, hi, here); ent.append(e)
    if '--npz' in sys.argv:
        np.savez(sys.argv[sys.argv.index('--npz') + 1], **shapes); return
    path = os.path.join(here, '..', 'src', 'worldgen.json')
    text = open(path, encoding='utf-8').read()
    for key, new in (('structures', structures), ('biomes', biomes), ('stamps', ent)):
        for e in (new[::-1] if key == 'stamps' else new):
            at = text.index('[', text.index('\n  "%s"' % key)); old, end = json.JSONDecoder().raw_decode(text[at:])
            line = json.dumps(e, ensure_ascii=False)
            was = next((x for x in old if x["id"] == e["id"]), None)
            if was == e: continue
            if was is not None:
                a = json.dumps(was, ensure_ascii=False)
                if text.count(a) != 1: raise SystemExit('%s står ikke på én linje i worldgen.json: ta det bort og kjør på nytt' % e["id"])
                text = text.replace(a, line); continue
            if key == 'stamps':                                                        # først i lista: de første får plass først, og de nye er store
                text = text[:at + 1] + '\n    ' + line + ',' + text[at + 1:]; continue
            close = at + end - 1
            text = text[:close].rstrip() + ',\n    ' + line + '\n  ' + text[close:]
    json.loads(text); open(path, 'w', encoding='utf-8').write(text)

if __name__ == '__main__': save(STAMPS, ARCHES, BIOMES)
