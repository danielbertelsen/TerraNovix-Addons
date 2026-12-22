#!/usr/bin/env python3
"""Lager stemplene «myr» (03 U-dal med myr), «vdal» (04 V-dal med bekk) og «juv» (05 Juv med foss og kulp) for Nordic Biomes (punkt 511).
Målene er lest av GPTs kart og snitt. Bare landform + knutepunkter; bekker, pyttene og fossen regnes av kjernen.
Høyde 0 = landet rundt kanten (ved utløpet i sør). Bruk: python3 tools/lag_stempler_dal2.py [--npz]"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lag_stempler_dal import Grid, S, soft, valley, write, stamp_entry

def myr():
    """03: 490 x 1450 blokker, relieff ca. 100, tre pytter på 1-2 blokkers dyp, ingen elv. Høyde 0 = Y 155."""
    wx = [(0, 88), (30, 72), (60, 50), (87, 30), (112, 16), (137, 5), (180, 2), (300, 1)]
    ex = [(380, 1), (388, 3), (408, 17), (433, 42), (457, 65), (490, 100)]
    # B-B: dalbunnen langs myra (x fra sør, Y - 155), z fra nord = 1450 - x
    bb = [(0, 0), (130, 0), (220, 1), (260, 1), (400, 1), (450, 6), (480, 5), (520, 2), (560, 1), (640, 2), (680, 3), (735, 5), (780, 4), (860, 4), (1000, 6), (1200, 8), (1440, 9)]
    tab = sorted((1450 - a, b) for a, b in bb)
    g, h, rx, fl = valley('myr', 490, 1450, 1.0, (0, 0), [(323, 0), (323, 1450)], 0, 0, wx, ex, (0.0, 10.0), 0, 301, mx=360, mz=280, res=2, floor_tab=tab)
    X, Z = g.X, g.Z
    cx = rx[:, None] + 0 * X
    # (midt-x, z, halvakse x, halvakse z, vannflate, bunn): pyttene 1-3 etter kartet (1,22 blokk per px)
    for ox, pz, ax, az, surf, bot in [(13, 1121, 41, 73, 0.0, -2.0), (-30, 880, 40, 58, 1.0, 0.0), (9, 631, 29, 46, 3.0, 2.0)]:
        r = np.hypot((X - cx - ox) / ax, (Z - pz) / az)
        r = r * (1 + 1.1 * (g.fbm(90, 351 + int(pz)) - 0.5) + 0.5 * (g.fbm(35, 361 + int(pz)) - 0.5))    # uregelmessig strandlinje med viker og tanger
        bowl = np.interp(r, [0, 0.55, 0.9, 1.0, 1.25], [bot, bot + 0.2, surf - 0.4, surf + 0.6, surf + 1.4])
        h = np.where(r < 1.25, np.minimum(h, bowl), h)
    # tørr kolle mellom pytt 1 og 2, og lave tuer på vestsida
    r = np.hypot((X - cx + 20) / 55, (Z - 990) / 50); h = h + 4.0 * np.exp(-r * r)
    r = np.hypot((X - cx + 150) / 40, (Z - 1130) / 240); h = h + 1.6 * np.exp(-r * r)
    h = h + 0.25 * (g.fbm(240, 311) - 0.5)
    return g, h, rx

def vdal():
    """04: 280 x 950 blokker, relieff ca. 90, bekk 5 bred og 1 dyp, V-profil, ås i øst. Høyde 0 = Y 160 (bekken ved snitt A-A)."""
    wx = [(0, 83), (87, 25), (123, 0)]
    ex = [(125, 0), (142, 8), (165, 25), (184, 45), (194, 47), (209, 61), (233, 75), (258, 81), (280, 88)]
    C = [(347, 158), (345, 300), (335, 420), (322, 570), (330, 700), (342, 780), (352, 860), (355, 1000), (356, 1207)]
    g, h, rx, fl = valley('vdal', 280, 950, 0.903, (195, 158), C, 8, -5, wx, ex, (1.5, 3.5), 300, 401, mx=360, mz=300, res=2)
    return g, h, rx

def juv():
    """05: 110 x 450 blokker, nær loddrette vegger, foss 23 blokker på en bergterskel, kulp, berghylle i øst. Høyde 0 = Y 148 (bekken i sør)."""
    g = Grid(110, 450, 320, 150, 320, 120, 2)
    X, Z = g.X, g.Z
    CX = 55.0
    cx = CX + 6 * np.sin(Z / 70.0) * S(0, 40, Z) * S(440, 400, Z) + 0 * X          # bekken slynger litt
    d = np.abs(X - cx)
    zz = Z[:, 0]
    # bekkeleiet (flata ved vannet): faller fra 29 i nord, stuper 23 ved z 165, kulp, stryk, og ut i sør
    chan = np.interp(zz, [-300, 0, 165, 166, 270, 450, 600], [31, 29, 26, 3.0, 3.0, 0.0, -3.0])
    chan = chan[:, None] + 0 * X
    hw = np.interp(zz, [0, 120, 150, 215, 270, 300, 450], [8, 9, 14, 33, 18, 10, 12])[:, None] + 3 * (g.fbm(60, 411) - 0.5)
    # platået (Y 218 = 70 over bekken i sør), faller av mot kantene av stempelet
    wob = 120 * (g.fbm(260, 421) - 0.5)
    P = (70 + 5 * (g.fbm(110, 431) - 0.5)) * (0.35 + 0.65 * S(0, 280, g.ex + wob)) * S(0, 140, g.ez + wob * 0.6)
    u = np.maximum(d - hw, 0)
    shape = np.where(u > 30, 1.0, (1 - np.exp(-u / 4.5)) * (1 - 0.18 * g.ridged(30, 441) * S(30, 12, u)))   # nær loddrett, litt trinn
    h = np.minimum(P, chan + np.maximum(P - chan, 0) * shape)
    # kulpen under fossen: lukket skål 6 dyp, terskel (utløpet) i sør; foss over bergterskelen ved z 165
    r = np.hypot((X - cx) / 31, (Z - 215) / 56)
    bowl = np.interp(r, [0, 0.5, 0.9, 1.0, 1.3], [-3.0, -3.0, 0.5, 3.6, 8.0])
    pool = (r < 1.3) & (Z > 164)
    h = np.where(pool, np.minimum(bowl, h), h)
    # lys berghylle i øst langs kulpen (5 over bunnen, over vannflata)
    shelf = (X > cx + 22) & (X < cx + 36) & (Z > 175) & (Z < 265)
    h = np.where(shelf & (h < 5.0), 5.0, h)
    # foss: loddrett stup over terskelen ved z 165 (bredden = bekkeleiet)
    lip = (Z < 165) & (d < hw + 2)
    h = np.where(lip, np.maximum(h, chan), h)
    h = np.maximum(h, -6)
    return g, h, cx[:, 0]

if __name__ == '__main__':
    here = os.path.dirname(os.path.abspath(__file__))
    ent, shapes = [], {}
    for sid, fn, lo, hi, links, wgt, lmin, lmax, blend in [
            ('myr', myr, -10.0, 260.0, lambda g, rx: [], 1.0, 2, 90, 96),
            ('vdal', vdal, -12.0, 280.0, lambda g, rx: [
                {"kind": "water_in", "at": g.pt(float(np.interp(-120, g.Z[:, 0], rx)), -120), "flow": 300},
                {"kind": "water_out", "at": [round(float((np.interp(g.map_h + 120, g.Z[:, 0], rx) + g.mx) / g.res), 1), g.H - 1]}], 1.0, 2, 90, 96),
            ('juv', juv, -10.0, 120.0, lambda g, rx: [
                {"kind": "water_in", "at": g.pt(float(rx[int((-60 + g.mz) / g.res)]), -60), "flow": 220},
                {"kind": "water_out", "at": [round(float((rx[-1] + g.mx) / g.res), 1), g.H - 1]}], 0.4, 2, 90, 16)]:
        out = fn(); g, h, rx = out
        e = stamp_entry(g, sid, lo, hi, links(g, rx), wgt, lmin, lmax, blend=blend, **({'spacing': 2000} if sid == 'juv' else {}))
        write(g, h, e, lo, hi, here); ent.append(e); shapes[sid] = h; shapes['res_' + sid] = g.res
    path = os.path.join(here, '..', 'src', 'worldgen.json')
    doc = json.load(open(path, encoding='utf-8'))
    ids = {x["id"] for x in ent}
    new = [s for s in doc["stamps"] if s["id"] not in ids] + ent
    if new != doc["stamps"]:
        text = open(path, encoding='utf-8').read()
        at = text.index('[', text.index('"stamps"'))
        _, end = json.JSONDecoder().raw_decode(text[at:])
        open(path, 'w', encoding='utf-8').write(text[:at] + json.dumps(new, ensure_ascii=False) + text[at + end:])
        print("worldgen.json oppdatert:", [x["id"] for x in new])
    if '--npz' in sys.argv:
        np.savez('/tmp/stempler_h2.npz', **shapes)
