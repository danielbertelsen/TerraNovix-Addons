#!/usr/bin/env python3
"""Lager stemplene «dal_bred» (02A), «dal_trang» (02B) og «fjord» (01) for Nordic Biomes (punkt 511).
Målene er lest av GPTs kart og snitt (kart ovenfra + tverrsnitt A-A + lengdesnitt B-B). Bare landform + knutepunkter;
elva, fjordvatnet og fossen regnes av kjernen. Høyden er relativ til landet rundt: dalbunnen er 0, fjordvatnet ca. -5.
Bruk: python3 tools/lag_stempler_dal.py [--bilde mappe]   (skriver src/stamps/*.bin og stempelinnslagene i src/worldgen.json)"""
import json, os, sys
import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter
from PIL import Image, ImageDraw

def S(a, b, t):
    q = np.clip((t - a) / (b - a), 0, 1)
    return q * q * (3 - 2 * q)

class Grid:
    """Stempelflata i blokker: kartet ligger med nordvesthjørnet i (mx, mz); res = blokker per punkt."""
    def __init__(s, map_w, map_h, mx, mz, mxe, mze, res):
        s.res, s.mx, s.mz = res, mx, mz
        s.bw, s.bh = map_w + mx + mxe, map_h + mz + mze            # stempelet i blokker
        s.W, s.H = int(round(s.bw / res)), int(round(s.bh / res))
        s.X, s.Z = np.meshgrid(np.arange(s.W) * res - mx + 0.0, np.arange(s.H) * res - mz + 0.0)   # kartets koordinater
        s.map_w, s.map_h = map_w, map_h
        s.ex = np.minimum(s.X + mx, (s.W - 1) * res - mx - s.X)
        s.ez = np.minimum(s.Z + mz, (s.H - 1) * res - mz - s.Z)
    def noise(s, scale, seed):
        g = np.random.default_rng(seed).random((int(s.H * s.res / scale) + 3, int(s.W * s.res / scale) + 3))
        gx, gz = (s.X + s.mx) / scale, (s.Z + s.mz) / scale
        i, j = gx.astype(int), gz.astype(int); fx, fz = gx - i, gz - j
        fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
        return (g[j, i] * (1 - fx) + g[j, i + 1] * fx) * (1 - fz) + (g[j + 1, i] * (1 - fx) + g[j + 1, i + 1] * fx) * fz
    def fbm(s, sc, seed): return sum(s.noise(sc / 2 ** k, seed + k) * 0.5 ** k for k in range(4)) / 1.875
    def ridged(s, sc, seed): return sum((1 - np.abs(2 * s.noise(sc / 2 ** k, seed + k) - 1)) * 0.5 ** k for k in range(4)) / 1.875
    def pt(s, x, z): return [round(float(x + s.mx) / s.res, 1), round(float(z + s.mz) / s.res, 1)]

def soft(v, k): return np.convolve(np.pad(v, k // 2, mode='edge'), np.ones(k) / k, 'valid')

def valley(name, map_w, map_h, px_scale, px0, river_px, floor_n, floor_s, west, east, groove, flow, seed, east2=None, fan=None, mx=520, mz=300, res=2, floor_tab=None):
    """Dal med elv: veggene er faste x-verdier (snitt A-A), elva slynger seg i dalbunnen (kartet)."""
    g = Grid(map_w, map_h, mx, mz, mx, mz, res)
    X, Z = g.X, g.Z
    R = np.array([((px - px0[0]) * px_scale, (py - px0[1]) * px_scale) for px, py in river_px], float)
    rx = soft(np.interp(Z[:, 0], R[:, 1], R[:, 0]), max(3, int(41 / res) | 1))      # elvas x per rad
    d = np.abs(X - rx[:, None])
    floor = (floor_n + (floor_s - floor_n) * (Z / map_h))                           # faller sørover, forlenges i marginene
    if floor_tab: floor = np.interp(Z, [a for a, b in floor_tab], [b for a, b in floor_tab])   # eller en tabell (z, høyde)
    warp = 14 * (g.fbm(260, seed) - 0.5)                                             # veggene er ikke rette
    zr = np.arange(g.H)
    bend1 = 90 * np.sin(Z[:, 0] / 520.0 + seed) + 140 * (np.interp(Z[:, 0], np.arange(40) * 400.0 - g.mz - 100, np.random.default_rng(seed).random(40)) - 0.5)
    bend1 = soft(bend1, 41)
    rx = rx + bend1                                                                    # hele dalen svinger, elva med
    d = np.abs(X - rx[:, None])
    xs = X + warp - bend1[:, None]
    def prof(t, xs, side):                                                            # side -1 = vest (hevet utover mot x<0), 1 = øst
        xp, yp = np.array(t, float).T
        v = np.interp(xs, xp, yp)
        return v + 0.35 * np.maximum(side * (xs - (xp[-1] if side > 0 else xp[0])), 0)
    wh = prof(west, xs, -1); eh = prof(east, xs, 1)
    if east2 is not None and fan is not None:                                         # urvifta: litt annen østside
        eh = eh * (1 - fan) + prof(east2, xs, 1) * fan
    wall = np.where(xs < rx[:, None], wh, eh)
    wall = 200 * np.tanh(wall / 200)                                                  # fjellet flater ut i stedet for å stige uendelig
    rough = (g.ridged(70, seed + 5) - 0.5) * 0.22 * np.minimum(wall, 90) * S(8, 40, wall) + (g.fbm(24, seed + 9) - 0.5) * 0.08 * wall * S(8, 40, wall)
    wall = np.maximum(wall + rough, 0)
    # fjellmassivet utenfor dalen: kammen bølger (skar og topper), og sidedaler skjærer inn, så det ikke blir rette rygger
    far = S(25, 110, wall)
    wall = wall * (1 + far * (1.25 * (g.fbm(420, seed + 20) - 0.5) + 0.6 * (g.ridged(170, seed + 24) - 0.55)))
    wall = wall + far * (34 * (g.ridged(120, seed + 27) - 0.5) + 10 * (g.ridged(45, seed + 28) - 0.5))
    wob = 420 * (g.fbm(520, seed + 31) - 0.5)                                         # ujevn ytterkant
    wall = wall * (0.12 + 0.88 * S(0, mx * 0.9, g.ex + wob)) * S(0, mz, g.ez + wob * 0.6)      # fjell fortsetter på sidene, dalen åpner seg mot lavland i nord og sør
    h = floor + wall + 0.35 * (g.fbm(60, seed + 13) - 0.5) * S(0, 25, d)
    h -= groove[0] * np.exp(-(d / groove[1]) ** 2)                                    # grunn renne der elva skal gå
    h += 0.012 * np.minimum(d, 100) * S(0, 12, d) * 0                                 # (dalbunnen er flat ellers)
    return g, h, rx, floor

def write(g, h, entry, lo, hi, here):
    assert h.min() >= lo and h.max() <= hi, (entry["id"], h.min(), h.max())
    path = os.path.join(here, '..', 'src', entry["file"]); os.makedirs(os.path.dirname(path), exist_ok=True)
    np.clip(np.rint((h - lo) * 255 / (hi - lo)), 0, 255).astype(np.uint8).tofile(path)
    print(entry["id"], g.W, 'x', g.H, 'punkt', round(float(h.min()), 1), round(float(h.max()), 1))

def stamp_entry(g, sid, lo, hi, links, weight, land_min, land_max, blend=96, **kw):
    e = {"id": "nordic_biomes:" + sid, "file": "stamps/%s.bin" % sid, "width": g.W, "height": g.H, "res": g.res, "lo": lo, "hi": hi,
         "rotation": "free", "weight": weight, "land_min": land_min, "land_max": land_max, "blend": blend, "links": links}
    e.update(kw); return e

def build():
    out = {}
    # ---- 02A Bred U-dal: 620 x 1750 blokker, relieff ca. 140, elv 22 bred (GPT: kart 1,449 blokk per px, A-A ved z 1075 px)
    A = [(413, 150), (437, 300), (432, 460), (412, 500), (380, 560), (347, 700), (355, 790), (380, 860), (425, 910), (440, 990), (470, 1045), (475, 1090), (462, 1200), (447, 1357)]
    wa = [(0, 124), (25, 114), (60, 96), (90, 71), (125, 41), (150, 18), (172, 7), (210, 2), (300, 0)]
    ea = [(440, 0), (455, 8), (478, 24), (500, 41), (570, 106), (620, 136)]
    gA, hA, rxA, fA = valley('dal_bred', 620, 1750, 1.449, (192, 150), A, 12, 0, wa, ea, (4.0, 16.0), 450, 101, res=3)
    out['dal_bred'] = (gA, hA, rxA, 450, 1.0, 2, 90)
    # ---- 02B Trang U-dal: 340 x 1200 blokker (1,10 blokk per px), relieff ca. 135, elv 16 bred og 3 dyp, urvifte i øst
    B = [(350, 150), (345, 270), (332, 400), (322, 520), (335, 640), (337, 720), (350, 860), (352, 1000), (357, 1100), (357, 1240)]
    wb = [(0, 124), (20, 116), (40, 91), (80, 34), (100, 15), (118, 5), (145, 2), (157, 0)]
    eb = [(157, 0), (175, 1), (195, 4), (225, 12), (232, 18), (250, 42), (275, 80), (300, 112), (320, 127), (340, 133)]
    eb2 = [(157, 0), (175, 3), (195, 10), (225, 24), (232, 32), (250, 50), (275, 83), (300, 114), (320, 127), (340, 133)]
    gB0 = Grid(340, 1200, 520, 300, 520, 300, 2)
    fan = np.exp(-(((gB0.Z - 620) / 130) ** 2)) * S(150, 175, gB0.X)                  # urvifta ligger øst for elva ved z 510-750
    gB, hB, rxB, fB = valley('dal_trang', 340, 1200, 1.099, (197, 148), B, 9, 0, wb, eb, (3.0, 11.0), 720, 201, east2=eb2, fan=fan)
    out['dal_trang'] = (gB, hB, rxB, 720, 1.0, 2, 90)
    return out

def fjord():
    """01 Fjord med foss: 760 x 1040 blokker, 1:1 mot kartet. Høyde 0 = landet rundt (Y 132), fjordvatnet står på -5 (Y 127-128)."""
    YR = 132.0
    g = Grid(760, 1040, 200, 200, 200, 330, 2)
    X, Z = g.X, g.Z
    zz = np.arange(g.H) * 2.0 - 200
    # strandlinjer (x, z) i blokker: avlest av kartet (px - 60, py - 150); korridoren over fossen er 50 bred
    Wp = [(325, -400), (325, 60), (325, 82), (320, 105), (275, 150), (252, 195), (230, 320), (220, 450), (230, 550), (218, 650), (217, 750), (218, 850), (218, 1000), (215, 1090), (215, 1500)]
    Ep = [(385, -400), (385, 60), (385, 82), (440, 88), (496, 135), (530, 180), (552, 250), (552, 320), (543, 410), (540, 450), (552, 550), (565, 650), (580, 750), (580, 900), (580, 1090), (580, 1500)]
    Wp[0], Wp[1] = (360, -400), (360, 60); Ep[0], Ep[1] = (410, -400), (410, 60)
    Wp[2] = (360, 84); Ep[2] = (410, 84)
    # korridoren (bekken) smalner over fossen; fjordens åpning (fra 85) følger kartet
    xw = soft(np.interp(zz, [p[1] for p in Wp], [p[0] for p in Wp]), 5)[:, None] + 0 * X
    xe = soft(np.interp(zz, [p[1] for p in Ep], [p[0] for p in Ep]), 5)[:, None] + 0 * X
    warp = 8 * (g.fbm(140, 301) - 0.5)
    inside = (X > xw + warp * 0.3) & (X < xe + warp * 0.3)
    din = np.minimum(X - xw, xe - X)
    dout_w, dout_e = np.maximum(xw - X, 0), np.maximum(X - xe, 0)
    LIP = 82 + 5 * (g.fbm(60, 311) - 0.5)
    # land utenfor strandlinja (snitt A-A): vest = høy fjellvegg med hylle, øst = grusstrand og slakere vegg
    def prof(t, dd, tail):
        xp, yp = np.array(t, float).T
        return np.interp(dd, xp, yp) + tail * np.maximum(dd - xp[-1], 0)
    w = prof([(0, 0), (6, 8), (20, 50), (33, 57), (53, 76), (83, 117), (128, 157), (178, 177), (230, 179)], dout_w, 0.2)
    e = prof([(0, 0), (35, 9), (53, 30), (73, 60), (115, 115), (165, 125), (215, 134)], dout_e, 0.2)
    land = np.where(X < xw, w, np.where(X > xe, e, 0.0))
    land += (g.ridged(90, 321) - 0.5) * 0.25 * np.minimum(land, 90) * S(10, 40, land) + (g.fbm(26, 331) - 0.5) * 0.08 * land * S(10, 40, land)
    land = np.maximum(land, 0)
    # fjordbunnen (snitt B-B): dybde under vannflata -5 per z, tverrprofil fra A-A
    BZ = [85, 100, 115, 135, 180, 240, 340, 490, 640, 890, 1040, 1070, 1100, 1112]
    BY = [128, 97, 75, 60, 52, 48, 42, 45, 50, 55, 65, 97, 122, 127]
    D = np.interp(zz, BZ, np.array(BY) - YR)[:, None] + 0 * X                       # bunnens høyde (relativ)
    cross = np.interp(din, [0, 6, 30, 65, 100, 400], [0, 0.3, 0.62, 0.86, 1, 1])
    bowl = -4.0 + (D + 4.0) * cross
    bowl = np.where(Z < 84, -4.0, bowl)
    shore = -4.0 + 2.5 * S(0, 3, din) * 0
    # bekkedalen (korridoren) og stupet: platået ligger 55 over fjordvatnet
    plat = (51 + 0.12 * (82 - np.minimum(Z, 82)) + 1.2 * (g.fbm(50, 341) - 0.5)) * S(-200, -90, Z)
    # sørenden: terskel i et renneskår, så vatnet har et utløp; elveleiet faller til kanten
    xc = (xw + xe) / 2
    bed = -5.0 - 3.0 * np.clip((Z - 1112) / 230, 0, 1)
    gut = bed + 2.6 * S(8, 34, np.abs(X - xc)) + 0.0
    mouth = Z >= 1096
    # samling
    h = np.where(inside, np.where(Z < LIP, plat, bowl), land)
    h = np.where(inside & (Z < LIP), plat, h)
    h = np.where((Z < LIP) & inside, plat, h)
    h = np.where(inside & mouth, np.maximum(np.where(Z > 1112, gut, bowl), gut), h)
    # utenfor korridoren nord for stupet må landet være minst platåhøyden, ellers renner bekken ut til siden
    h = np.where((Z < LIP) & ~inside, np.maximum(land, plat + 6 * S(0, 24, np.maximum(dout_w, dout_e))), h)
    # sørenden: landet utenfor fjorden faller tilbake til landet rundt
    h = np.where(~inside, h * S(1330, 1110, Z) + (-2.5 + 0 * h) * (1 - S(1330, 1110, Z)) * S(1096, 1130, Z), h)
    taper = S(0, 200, g.ex) * S(0, 180, g.ez + 0)
    h = np.where(h > 0, h * taper, h)
    h = np.maximum(h, -100.0)
    g.zz = zz
    return g, h, xc, xw, xe

if __name__ == '__main__':
    here = os.path.dirname(os.path.abspath(__file__))
    ent = []
    shapes = {}
    for sid, (g, h, rx, flow, wgt, lmin, lmax) in build().items():
        lo, hi = -10.0, 300.0
        links = [{"kind": "water_in", "at": g.pt(float(np.interp(-150, g.Z[:, 0], rx)), -150), "flow": flow},
                 {"kind": "water_out", "at": [round(float((np.interp(g.map_h + 200, g.Z[:, 0], rx) + g.mx) / g.res), 1), g.H - 1]}]
        e = stamp_entry(g, sid, lo, hi, links, wgt, lmin, lmax)
        write(g, h, e, lo, hi, here); ent.append(e); shapes[sid] = h; shapes['res_' + sid] = g.res
    if '--fjord' in sys.argv:                                                           # fjorden er ikke ferdig (venter på kyststempel)
        g, h, xc, xw, xe = fjord()
        lo, hi = -100.0, 240.0
        links = [{"kind": "water_in", "at": g.pt(385, -60), "flow": 220},
                 {"kind": "water_out", "at": [round(float((np.interp(1500, g.zz, xc[:, 0]) + g.mx) / g.res), 1), g.H - 1]}]
        e = stamp_entry(g, 'fjord', lo, hi, links, 0.5, 4, 90)
        write(g, h, e, lo, hi, here); ent.append(e); shapes['fjord'] = h; shapes['res_fjord'] = 2
    path = os.path.join(here, '..', 'src', 'worldgen.json')
    doc = json.load(open(path, encoding='utf-8'))
    keep = [s for s in doc["stamps"] if s["id"] not in {x["id"] for x in ent} and s["id"] != "nordic_biomes:fjord"]
    new = keep + ent
    if new != doc["stamps"]:
        text = open(path, encoding='utf-8').read()
        at = text.index('[', text.index('"stamps"'))
        _, end = json.JSONDecoder().raw_decode(text[at:])
        open(path, 'w', encoding='utf-8').write(text[:at] + json.dumps(new, ensure_ascii=False) + text[at + end:])
        print("worldgen.json oppdatert:", [x["id"] for x in new])
    if '--npz' in sys.argv:
        np.savez('/tmp/stempler_h.npz', **shapes)
