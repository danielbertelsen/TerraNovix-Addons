#!/usr/bin/env python3
"""Lager stemplene «isbre», «vulkanland», «urskog» og «canyon» (punkt 870) for Nordic Biomes, med biomene, kjempetrærne og stammene på bakken.
Høyde 0 = landet rundt. Vann, elver og bresjøen regnes av kjernen. Isbreen og vulkanlandet har flere biomer i samme stempel ("biome_file" i kjernen).
Bruk: python3 tools/lag_stempler_villmark.py [--npz fil]   (som lag_stempler_kyst.py)"""
import json, os, sys
import numpy as np
from scipy import ndimage
from scipy.ndimage import gaussian_filter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lag_stempler_kyst import grid, bump, to_line, curve, per, patch, save, S

def rim(g): return 1 / np.sqrt((g.X + 1) ** -2.0 + (g.bw + 1 - g.X) ** -2.0 + (g.Z + 1) ** -2.0 + (g.bh - 1 - g.Z) ** -2.0)   # avstand til kanten, med runde hjørner

def along(pts):
    """Kurven med avstanden langs den som tredje tall (i stedet for høyden)."""
    c = curve([(x, z, 0) for x, z in pts]); c[:, 2] = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c[:, :2], axis=0).T))]); return c

def isbre():
    """1500 x 2000 blokker: platåbre i nord, en bretunge på 750 blokker med sprekker ned mellom fjellene, isvegg, bresjø, endemorene og elv ut."""
    g = grid(1500, 2000, 2); X, Z = g.X, g.Z
    X0, Z0 = X + 34 * bump(g, 190, 11), Z + 34 * bump(g, 190, 21)
    G = grid(1500, 2000, 2); G.X, G.Z = X0, Z0
    e = rim(g)
    side = S(0, 330, e - 170 * g.fbm(270, 31) - 30 * bump(g, 70, 35))
    tongue = along([(760, 560), (770, 760), (700, 930), (690, 1080), (760, 1220), (770, 1330)]); L = tongue[-1, 2]
    d, v = to_line(G, tongue)
    half = np.interp(v, [0, 200, 500, L], [210, 135, 120, 105])                       # halve bredden
    u = d / half
    ice_y = np.interp(v, [0, 90, 190, 300, 420, 560, L - 70, L], [196, 176, 138, 118, 82, 64, 46, 34])   # to brefall
    front = Z0 - 1330 - 14 * bump(g, 60, 41)                                           # > 0 = foran brefronten
    # fjellet rundt
    top = 205 + 110 * bump(g, 360, 51) + 120 * (g.ridged(240, 61) - 0.6) + 24 * (g.ridged(70, 71) - 0.6)
    south = S(1850, 1250, Z0)
    hill = np.maximum(top, 70) * side * (0.18 + 0.82 * south)
    far = np.maximum(d - half, 0)
    wall = np.clip(1 - np.exp(-far / np.interp(Z0, [600, 1400, 1700], [60, 75, 120])), 0, 1)
    valley = np.interp(Z0, [600, 1000, 1330, 2000], [60, 14, 5, 0])                    # dalbunnen under og foran isen
    low = (valley + 0.02 * np.minimum(d, 200)) * np.maximum(S(0, 260, e - 90 * g.fbm(150, 37)), (Z0 > 1500) * S(160, 60, d))
    h = low + np.maximum(hill - low, 0) * wall
    massif = 166 * S(1.5, 0.98, np.hypot((X0 - 760) / 480, (Z0 - 470) / 285) + 0.22 * bump(g, 230, 81)) * (1 + 0.16 * (g.ridged(90, 83) - 0.6)) * S(20, 130, e)
    h = np.where(Z0 < 800, np.maximum(h, massif * S(0, 60, d - half + 300 * S(600, 500, Z0))), h)    # fjellet breen ligger på
    # platåbreen: en slak kuppel som fyller mellom toppene; de høyeste stikker opp som nunataker
    q = np.hypot((X0 - 760) / 480, (Z0 - 470) / 285) + 0.22 * bump(g, 230, 81)
    dome = 226 - 62 * np.clip(q, 0, 2) ** 2 + 4 * bump(g, 120, 85)
    cap = (q < 1.02) & (dome > h - 14 * S(0.35, 1.0, q))
    capy = np.where(cap, np.maximum(dome, np.minimum(h, dome + 3)), h)
    nun = (h > dome + 26) & (q < 1.1)
    ice = (cap & ~nun)
    h = np.where(ice, capy, h)
    # tungen: hvelvet på tvers, sprekker på tvers i fallene og på skrå langs sidene
    body = ice_y * 1.0 + 9 * (1 - np.clip(u, 0, 1) ** 2) - 9 * S(0.82, 1.02, u)
    steep = np.interp(v, [0, 80, 200, 300, 420, 540, L - 60, L], [0.1, 1, 1, 0.25, 1, 0.3, 0.5, 1.0])
    ph = (v + 30 * u ** 2 * np.sign(1) + 9 * bump(g, 40, 91)) / 15
    crack = S(0.72, 0.92, np.abs(2 * (ph % 1) - 1)) * S(0.36, 0.5, g.fbm(38, 95) + 0.18 * steep) * S(1.0, 0.8, u)
    body = body - crack * (3 + 7 * steep) + 1.5 * bump(g, 18, 99)
    tong = (u < 1) & (front < 0) & (v > 1)
    h = np.where(tong & (body > h - 40 * S(200, 0, v)), np.maximum(body, np.where(v < 200, np.minimum(h, body + 2), -99)), h)
    ice |= tong & (np.abs(h - body) < 4)
    # sidemorener: lave rygger langs isen
    mor = np.exp(-((d - half - 13) / 7) ** 2) * S(250, 420, v) * (v < L - 1) * (Z0 < 1420)
    h = h + 9 * mor * (~ice) * (0.6 + g.fbm(30, 105))
    # bresjøen og endemorenen
    q = np.hypot((X0 - 775) / 165, (Z0 - 1445) / 150) + 0.12 * bump(g, 70, 107)
    bowl = -17 + 24 * np.clip(q, 0, 2.2) ** 3
    h = np.where(((front >= 0) | (d > half + 2)) & (q < 2.2), np.minimum(bowl, h), h)
    arc = np.exp(-((q - 1.32) / 0.11) ** 2) * (Z0 > 1420)
    out, _ = to_line(G, curve([(790, 1560, 0), (800, 1680, 0), (740, 1830, 0), (760, 2050, 0)]))
    h = h + arc * (17 + 10 * bump(g, 50, 111)) * S(14, 46, out)
    run = np.interp(Z, [1560, 1620, 2000], [6.0, 5.5, 2.0])                            # terskelen og sletta foran
    h = np.where(Z0 > 1560, np.minimum(h, run + 0.03 * out + 0.0016 * np.maximum(out - 50, 0) ** 2 + 30 * arc * S(14, 46, out)), h)
    h = h * np.where(ice, 1, S(0, 60, e)) + (1 - np.where(ice, 1, S(0, 60, e))) * 2
    foot = (u < 1.06) & (front < 24) & (v > 1)                                          # isveggen går helt ned i sjøen
    bi = np.where(ice | foot, 1, np.where((Z0 > 1250) & (h < 46) & (d < 420) | (mor > 0.25), 2, np.where(h > 62, 3, 0)))
    bi = np.where(e < 60, np.where(bi == 1, 1, 0), bi)
    return g, h, [{"kind": "water_in", "at": g.pt(770, 1400), "flow": 1800}, {"kind": "water_out", "at": [380, g.H - 1]}], bi

def vulkanland():
    """1020 x 1020 blokker, 1:1: lavaflate med bratt, flikete kant av basaltsøyler, en rekke kratre langs en sprekk, og en stor askekjegle med åpent krater."""
    g = grid(1020, 1020, 1); X, Z = g.X, g.Z
    e = rim(g)
    wx, wz = 60 * bump(g, 170, 11) + 18 * bump(g, 45, 15), 60 * bump(g, 170, 21) + 18 * bump(g, 45, 25)
    r = np.hypot(X + wx - 510, Z + wz - 510)
    inn = 395 + 70 * bump(g, 240, 31) - r                                               # > 0 = på lavaen
    # basaltsøyler: hver sekskant har sin egen høyde nær kanten
    rng = np.random.default_rng(870); c = 5.0
    q, p = np.floor(Z / (c * 0.866)), X / c
    best, kid = np.full(X.shape, 1e9), np.zeros(X.shape); cx0 = cz0 = None; CX, CZ = np.zeros(X.shape), np.zeros(X.shape)
    for dj in (-1, 0, 1):
        j = q + dj; off = 0.5 * (j % 2)
        for di in (0, 1):
            i = np.floor(p - off) + di
            x, z = (i + off) * c, (j + 0.5) * c * 0.866
            dd = np.hypot(X - x, Z - z); m = dd < best
            best = np.where(m, dd, best); kid = np.where(m, i * 131 + j, kid); CX, CZ = np.where(m, x, CX), np.where(m, z, CZ)
    ii, jj = np.clip(CX, 0, 1019).astype(int), np.clip(CZ, 0, 1019).astype(int)
    hexinn = inn[jj, ii]                                                                 # samme verdi i hele søylen
    jig = (np.sin(kid * 12.9898) * 43758.5453) % 1
    thick = 15 + 7 * bump(g, 200, 41)[jj, ii]
    edge = thick * np.clip(np.floor((hexinn + 7 * jig) / 7) / 3, 0, 1)                  # trappetrinn av søyler, tre søyler brede
    flat = 4.5 * (g.fbm(60, 51) - 0.5) + 5 * (g.ridged(34, 61) - 0.6) + 12 * bump(g, 210, 71)
    h = np.where(hexinn < 30, edge, thick + S(30, 90, inn) * (flat + 5))
    ground = 1.5 * bump(g, 90, 81) + 1.5
    h = np.maximum(h, 0) + ground * S(40, -20, inn) + 5 * np.exp(-np.maximum(-inn, 0) / 9) * (inn <= 0) * (g.fbm(14, 85) > 0.5)
    bi = np.where(hexinn > -4, 1, 0)
    # sprekken med kraterrekka
    fis, _ = to_line(g, curve([(270, 300, 0), (400, 395, 0), (560, 470, 0), (700, 560, 0), (790, 680, 0)]))
    fis = fis + 6 * bump(g, 30, 91)
    h = h + 7 * np.exp(-(fis / 46) ** 2)
    cones = [(270, 300, 46, 24, 15), (345, 360, 62, 38, 20), (455, 418, 44, 22, 15), (540, 462, 70, 46, 24), (700, 560, 52, 28, 17), (770, 645, 64, 36, 21), (815, 735, 40, 19, 13)]
    ash = np.zeros(X.shape)
    for k, (x, z, R, y, cr) in enumerate(cones + [(590, 745, 165, 96, 40)]):
        big = R > 100
        a = np.arctan2(Z - z, X - x)
        sq = 0.82 + 0.1 * (k % 4)                                                        # ingen kjegle er helt rund
        rr = np.hypot((X - x) * sq + 0.16 * (Z - z), (Z - z) / sq) * (1 + 0.5 * bump(g, 48 if not big else 120, 101 + k)) + 5 * bump(g, 14, 131 + k)
        brk = [2.2, -0.6, 2.6, 2.3, -0.9, 2.4, 0.5, 2.0][k]                              # åpning i kraterkanten (så det ikke blir et tjern i hvert krater)
        gap = S(0.55, 0.15, np.abs((a - brk + np.pi) % (2 * np.pi) - np.pi)) * S(cr * 0.15, cr * 0.7, rr)
        rimy = y * (1 - 0.72 * gap)
        outer = rimy * np.clip((R - rr) / (R - cr), 0, 1) ** (1.25 if big else 1.1)
        inner = rimy - (rimy - y * (0.30 if big else 0.25)) * S(cr, cr * 0.35, rr)
        cone = np.where(rr < cr, np.minimum(inner, rimy), outer)
        base = h[z, x]
        h = np.where(rr < R, np.maximum(h, np.minimum(base, h + 6) + cone), h)
        ash = np.maximum(ash, rr < R * 0.97)
        if big: lake = rr < cr * 0.42
        elif k in (1, 3): ash = np.where(rr < cr * 0.36, 2, ash)
    bi = np.where((fis < 7) & (hexinn > 60), 3, bi)
    bi = np.where(ash >= 1, 2, bi); bi = np.where((ash == 2) | lake, 3, bi)
    h = h * S(0, 50, e) + 1.5 * (1 - S(0, 50, e))
    return g, h, [], bi

def urskog():
    """1200 x 1200 blokker: koller med bergskrenter, en bekkekløft, et tjern og store flyttblokker. Trærne er biomet."""
    g = grid(1200, 1200, 2); X, Z = g.X, g.Z
    rng = np.random.default_rng(871); e = rim(g)
    side = S(0, 190, e - 90 * g.fbm(200, 11))
    roll = 30 * g.fbm(230, 21) + 12 * bump(g, 80, 31)
    crag = 11 * S(0.50, 0.53, g.fbm(120, 41)) + 9 * S(0.60, 0.625, g.fbm(95, 51))         # bergskrenter
    h = 4 + side * (roll + crag - 8)
    c = curve([(560, 250, 22), (610, 380, 19), (540, 520, 16), (600, 640, 13.5), (700, 760, 9.5), (660, 900, 7), (700, 1040, 4.5), (690, 1230, 2)])
    G = grid(1200, 1200, 2); G.X, G.Z = X + 22 * bump(g, 70, 61), Z + 22 * bump(g, 70, 71)
    d, v = to_line(G, c)
    h = np.where(Z > 235, np.minimum(h, np.maximum(v + 0.05 * d, v + 0.9 * (d - 12))), h)   # kløfta
    h = np.maximum(h, np.where(Z > 235, v + 0.04 * np.minimum(d, 30), 0) * S(60, 10, d))
    q = np.hypot((G.X - 560) / 100, (G.Z - 250) / 74)                                       # tjernet bekken kommer fra
    h = np.where(q < 1.5, np.minimum(np.maximum(h, 24.5), 8 + 17 * np.clip(q, 0.35, 1.5) ** 2.4), h)
    for _ in range(190):
        x, z = rng.uniform(140, 1060), rng.uniform(140, 1060); i, j = int(x / 2), int(z / 2)
        if d[j, i] < 26 or q[j, i] < 1.5: continue
        r = rng.uniform(3.0, 7.5); w = np.s_[max(0, j - 7):j + 8, max(0, i - 7):i + 8]
        rr = np.hypot(X[w] - x, (Z[w] - z) * rng.uniform(0.7, 1.4)) / r
        h[w] += r * rng.uniform(0.6, 1.1) * S(1.1, 0.5, rr)
    h = h * S(0, 50, e) + 2 * (1 - S(0, 50, e))
    return g, h, [{"kind": "water_in", "at": g.pt(560, 250), "flow": 500}, {"kind": "water_out", "at": [345, g.H - 1]}], np.where(side > 0.3, 1, 0)

def canyon():
    """1500 x 2000 blokker: et platå på rundt 90 som elva har skåret en svingete canyon gjennom, med trappetrinn i veggene, sidekløfter og frittstående tårn."""
    g = grid(1500, 2000, 2); X, Z = g.X, g.Z
    e = rim(g); G = grid(1500, 2000, 2); G.X, G.Z = X + 30 * bump(g, 130, 11) + 9 * bump(g, 36, 15), Z + 30 * bump(g, 130, 21) + 9 * bump(g, 36, 25)
    side = S(0, 400, e - 190 * g.fbm(300, 31) - 30 * bump(g, 80, 35))
    plat = (92 + 34 * bump(g, 420, 41) + 12 * bump(g, 110, 51) + 5 * (g.ridged(60, 55) - 0.6)) * side
    main = curve([(760, -60, 17), (740, 200, 15.5), (880, 420, 14), (980, 600, 12.5), (850, 780, 11.2), (620, 860, 10), (520, 1040, 8.6), (680, 1200, 7.4), (900, 1290, 6.2), (900, 1480, 5), (760, 1680, 3.8), (760, 2060, 2)])
    d, v = to_line(G, main)
    half = 30 + 16 * S(0.45, 0.65, g.fbm(260, 61)) + 46 * np.exp(-((G.X - 860) ** 2 + (G.Z - 1390) ** 2) / 190 ** 2)   # bredere basseng i sør
    def walls(u, y):                                                                     # u = blokker utenfor dalbunnen, y = platåets høyde over bunnen
        k = np.zeros(u.shape)
        for a, b, f in ((0, 5, 0.34), (5, 26, 0.07), (26, 31, 0.27), (31, 62, 0.07), (62, 67, 0.25)): k += f * np.clip((u - a) / (b - a), 0, 1)
        return y * np.minimum(k, 1)
    bend = 7 * bump(g, 26, 71) + 16 * bump(g, 75, 75)                                     # hyllene er ikke rette
    u = np.maximum(d - half + bend, 0)
    floor = v + 0.03 * np.minimum(d, 60) + 5 * S(0.55, 1, d / half) * g.fbm(24, 81)
    deep = np.maximum(plat - v, 0)
    h = np.where(deep > 6, np.minimum(floor + walls(u, deep), np.maximum(plat, floor)), np.maximum(plat, np.minimum(v + 0.05 * d, 8) * np.maximum(S(20, 260, e - 90 * g.fbm(150, 37)), S(220, 60, d))))
    h = np.where(d < half, np.minimum(h, floor), h)
    # sidekløfter: trange og bratte, stiger fra dalbunnen opp mot platået
    falls = []
    for k, (pts, f) in enumerate([([(1290, 560, 74), (1190, 640, 58), (1090, 640, 36), (1000, 620, 17)], 300), ([(270, 700, 72), (370, 790, 56), (480, 830, 32), (590, 850, 14)], 300),
                                  ([(1230, 1180, 70), (1120, 1210, 50), (1020, 1260, 26), (930, 1290, 10)], 0), ([(330, 1330, 66), (420, 1240, 48), (520, 1200, 26), (630, 1170, 11)], 0)]):
        d2, v2 = to_line(G, curve(pts)); w = 9 + 3 * bump(g, 50, 91 + k)
        u2 = np.maximum(d2 - w + 0.4 * bend, 0)
        h = np.minimum(h, np.maximum(v2 + 0.1 * d2 + walls(u2 * 1.5, np.maximum(plat - v2, 0)), floor))
        if f: falls.append({"kind": "water_in", "at": g.pt(*pts[0][:2]), "flow": f})
    # tårn som står igjen i bassenget
    for x, z, r, y in [(960, 1400, 19, 62), (1000, 1440, 11, 40), (800, 1330, 14, 50), (960, 1330, 9, 30), (790, 1440, 10, 27)]:
        rr = np.hypot(G.X - x, G.Z - z) + 3.5 * bump(g, 15, 101)
        if d[int(z / 2), int(x / 2)] < 24: continue
        h = np.maximum(h, floor + y * (0.55 * S(r + 3, r - 1, rr) + 0.45 * S(0.72 * r + 2, 0.72 * r - 2, rr)) + 0.25 * y * np.exp(-np.maximum(rr - r, 0) / 7) * (rr < r + 22))
    h = h * np.maximum(S(0, 60, e), (d < 60) * 1.0) + 3 * (1 - np.maximum(S(0, 60, e), (d < 60) * 1.0))
    bi = np.where((side > 0.35) & ((h < plat - 7) | (d < half + 4)) & (plat > 30), 1, 0)
    return g, h, [{"kind": "water_in", "at": g.pt(745, 60), "flow": 5000}, {"kind": "water_out", "at": [380, g.H - 1]}] + falls, bi

def crown(a, cap):
    """Ingen kuttflate ovenfra (blad eller mose over hver stammetopp), og ingen blad som ikke henger sammen med stammen."""
    for y, z, x in np.argwhere(a[:-1] == 'T'):
        if y > 5 and not (a[y + 1:, z, x] != ' ').any(): a[y + 1, z, x] = cap
    parts, n = ndimage.label(a != ' ')
    a[~np.isin(parts, np.unique(parts[a == 'T']))] = ' '

# ---- trær og stammer (13 x 13, høyst 28 høye) -------------------------------------------------------------------------------------------------
def tree(sid, palette, H, put, deep=0):
    a = np.full((H, 13, 13), ' '); put(a)
    if 'L' in palette or sid == 'old_snag': crown(a, 'L' if 'L' in palette else 'M')
    return {"id": "nordic_biomes:" + sid, "palette": palette, "anchor": [6, deep, 6], "rotate": True, "mode": "soft", "layers": [[''.join(r) for r in lay] for lay in a]}

yy, zz, xx = np.mgrid[0:28, 0:13, 0:13]
def old_spruce(seed, H, lean=0):
    def put(a):
        rng = np.random.default_rng(seed); n = rng.random((H, 13, 13)); y, z, x = yy[:H], zz[:H], xx[:H]
        r = np.hypot(x - 6.5, z - 6.5); t = np.clip((y - 6) / (H - 6), 0, 1)
        whorl = 1 - 0.34 * ((y + seed) % 3)                                                # greinkranser
        R = np.where(y < 6, 0, (6.3 * (1 - t) ** 0.8 + 0.6) * np.maximum(whorl, 0.35))
        a[(r <= R) & (n < 0.9)] = 'L'
        a[:H - 3, 6:8, 6:8] = 'T'; a[H - 3:H - 1, 6:8, 6:8] = a[H - 1, 6, 6] = 'L'; a[0:2, 5, 6] = a[0:3, 8, 7] = a[0:2, 6, 8] = a[0:1, 7, 5] = 'T'   # rotbein
        for _ in range(5): yb = rng.integers(3, 7); s = rng.integers(0, 4); dx, dz = [(1, 0), (-1, 0), (0, 1), (0, -1)][s]; a[yb, (5, 6, 8)[dz + 1], (5, 6, 8)[dx + 1]] = 'T'   # døde greinstumper
    return put
def old_oak(seed, H):
    def put(a):
        rng = np.random.default_rng(seed); n = rng.random((H, 13, 13)); y, z, x = yy[:H], zz[:H], xx[:H]
        for cx, cy, cz, rx, ry in [(6.5, H - 6, 6.5, 5.6, 4.2), (3.8, H - 8, 5, 3.8, 2.9), (9, H - 8, 8.6, 3.6, 2.8), (6, H - 9, 9.3, 3.2, 2.4), (8.4, H - 9, 3.5, 3.4, 2.5)]:
            a[(np.hypot(np.hypot(x - cx, z - cz) / rx, (y - cy) / ry) < 1) & (n < 0.9)] = 'L'
        a[:H - 5, 6:8, 6:8] = 'T'
        for dx, dz in ((-1, 0), (1, 0), (0, 1), (0, -1)):
            for k in range(1, 4): a[H - 11 + k, 6 + (dz > 0) + k * dz, 6 + (dx > 0) + k * dx] = 'T'
        a[0:2, 5, 7] = a[0:3, 7, 8] = a[0:1, 8, 6] = a[0:2, 6, 5] = 'T'
    return put
def snag(H):
    def put(a):
        for z, x, top in ((6, 6, H - 4), (6, 7, H - 1), (7, 6, H - 2), (7, 7, H - 3)): a[:top, z, x] = 'T'; a[top, z, x] = 'M'   # brukket, med mose i bruddet
        a[H - 5, 6, 8] = a[H - 5, 6, 9] = a[H - 8, 8, 6] = a[H - 3, 5, 7] = 'T'; a[0:2, 5, 6] = a[0, 7, 8] = 'T'
    return put
def fallen(n, two):
    def put(a):
        a[1, 6, 1:1 + n] = 'T'
        if two: a[1, 7, 1:1 + n] = 'T'; a[2, 6, 1:n] = 'T'; a[2, 7, 2:n - 1] = 'T'
        top = 3 if two else 2
        for i in range(1, 1 + n):
            if (i * 7) % 5 < 3: a[top, 6 + (two and i % 2), i] = 'M'                       # mose på stammen
        a[1:5, 5:9, 0 if two else 1] = 'D'; a[4, 5, 0 if two else 1] = a[4, 8, 0 if two else 1] = ' '   # rotvelta
    return put
def young(k):
    """Granene fra granskogen, med blad over den nakne toppen (crown)."""
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'src', 'worldgen.json')) as f: s = next(s for s in json.load(f)["structures"] if s["id"] == "nordic_biomes:" + k)
    def put(a): a[:] = np.array([[list(r) for r in lay] for lay in s["layers"]])
    return len(s["layers"]), put
SP = {"T": "base:spruce_log", "L": "nordic_biomes:spruce_needles"}; OA = {"T": "base:oak_log", "L": "nordic_biomes:oak_leaves"}
TREES = [tree('old_spruce_0', SP, 27, old_spruce(1, 27)), tree('old_spruce_1', SP, 23, old_spruce(2, 23)), tree('old_oak_0', OA, 20, old_oak(3, 20)), tree('old_oak_1', OA, 17, old_oak(4, 17)),
         tree('young_spruce_0', SP, *young('spruce')), tree('young_spruce_1', SP, *young('spruce_1')), tree('old_snag', {"T": "base:spruce_log", "M": "nordic_biomes:cave_moss"}, 15, snag(15)), tree('fallen_big', {"T": "base:spruce_log", "M": "nordic_biomes:cave_moss", "D": "nordic_biomes:coarse_dirt"}, 5, fallen(11, True), 1),
         tree('fallen_small', {"T": "base:oak_log", "M": "nordic_biomes:cave_moss", "D": "nordic_biomes:coarse_dirt"}, 5, fallen(8, False), 1)]

def trees(**kw): return [{"structure": "nordic_biomes:" + k, "per4096": v} for k, v in kw.items()]
ICE, BAS = "nordic_biomes:packed_ice", "base:basalt"
BIOMES = [
    {"id": "nordic_biomes:glacier", "tags": ["cold", "snowy", "open", "ice"], "rarity": 0, "cold": True, "top": "base:snow", "fill": ICE, "cliff": "nordic_biomes:blue_ice", "depth": 12, "under": "nordic_biomes:blue_ice", "under_depth": 24,
     "patches": [patch(ICE, 0.012, 0.35), patch("nordic_biomes:blue_ice", 0.03, 0.12)]},
    {"id": "nordic_biomes:glacier_foreland", "tags": ["cold", "open"], "rarity": 0, "cold": False, "top": "base:gravel", "fill": "base:gravel", "depth": 3,
     "speckle": per("per256", d={"base:stone": 16}), "patches": [patch("nordic_biomes:coarse_dirt", 0.03, 0.3), patch("nordic_biomes:lichen_floor", 0.045, 0.2), patch("nordic_biomes:gneiss", 0.06, 0.1)],
     "plants": per("per256", d={"moss_campion": 7, "base:pebbles": 10, "cotton_grass": 3}), "trees": trees(mountain_birch=2, willow_1=1)},
    {"id": "nordic_biomes:lava_field", "tags": ["dry", "open", "volcanic"], "rarity": 0, "cold": False, "top": BAS, "fill": BAS, "cliff": BAS, "depth": 12, "under": BAS, "under_depth": 20,
     "patches": [patch("base:moss", 0.014, 0.3), patch("nordic_biomes:gabbro", 0.04, 0.2)], "trees": trees(juniper_1=1)},
    {"id": "nordic_biomes:ash_cone", "tags": ["dry", "open", "volcanic"], "rarity": 0, "cold": False, "top": "nordic_biomes:tuff", "fill": "nordic_biomes:tuff", "cliff": "nordic_biomes:gabbro", "depth": 8, "under": BAS, "under_depth": 20,
     "patches": [patch("nordic_biomes:gabbro", 0.03, 0.4)]},
    {"id": "nordic_biomes:lava_vent", "tags": ["hot", "volcanic"], "rarity": 0, "cold": False, "top": "base:obsidian", "fill": BAS, "cliff": "base:obsidian", "depth": 6, "under": BAS, "under_depth": 20,
     "patches": [patch("base:lava", 0.05, 0.6, rim="base:obsidian", dip=2)]},
    {"id": "nordic_biomes:old_forest", "tags": ["forest", "temperate"], "rarity": 0, "cold": False, "top": "nordic_biomes:moss_floor", "fill": "base:dirt", "depth": 2,
     "patches": [patch("nordic_biomes:needle_floor", 0.05, 0.25)],
     "plants": per("per256", d={"base:fern": 62, "bilberry": 26, "spruce_litter": 12, "lily_of_the_valley": 6, "wood_anemone": 8, "chanterelle": 2, "porcini": 2, "fly_agaric": 1, "orange_bolete": 1}),
     "trees": trees(old_spruce_0=7, old_spruce_1=8, old_oak_0=5, old_oak_1=4, old_snag=3, fallen_big=4, fallen_small=4, young_spruce_1=6, young_spruce_0=5, rowan_0=2)},
    {"id": "nordic_biomes:canyon", "tags": ["temperate", "open", "dry"], "rarity": 0, "cold": False, "top": "base:grass", "fill": "base:dirt", "depth": 2,
     "patches": [patch("base:gravel", 0.04, 0.3), patch("nordic_biomes:lichen_floor", 0.05, 0.15)],
     "plants": per("per256", d={"short_meadow_grass": 26, "base:tall_grass": 10, "harebell": 4, "rosebay_willowherb": 5, "yarrow": 3}), "trees": trees(pine_0=4, juniper_0=5, juniper_1=5, mountain_birch=4, aspen_0=1)}]

def many(*ids): return ["nordic_biomes:" + i for i in ids]
STAMPS = [  # id, form, lo, hi, felter
    ('isbre', isbre, -30.0, 330.0, dict(biomes=many('glacier', 'glacier_foreland', 'highlands'), weight=0.65, spacing=2600, land_min=2, land_max=90, blend=64)),
    ('vulkanland', vulkanland, -10.0, 170.0, dict(biomes=many('lava_field', 'ash_cone', 'lava_vent'), weight=0.35, spacing=2200, land_min=3, land_max=90, blend=48)),
    ('urskog', urskog, -10.0, 90.0, dict(biomes=many('old_forest'), weight=0.35, spacing=2400, land_min=2, land_max=90, blend=64)),
    ('canyon', canyon, -10.0, 170.0, dict(biomes=many('canyon'), weight=1.0, spacing=2600, land_min=2, land_max=90, blend=64))]

if __name__ == '__main__': save(STAMPS, TREES, BIOMES)
