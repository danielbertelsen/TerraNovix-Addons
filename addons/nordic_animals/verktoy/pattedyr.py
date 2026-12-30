"""Landdyrene: rev, hare, hjort, geit, katt, hund, ekorn, rein, ulv og isbjørn. Bygges av bygg_modeller.py. Leddene, beina og klippene
er de samme som fiendene i Nordic Enemies bruker (tools/beasts.py der)."""
from beasts import BACK, HALF, clips4, legs4, snap
from common import S, SIDES, ease, eyes, line

NOSE = "#1a1412"


def butt(m, reach=0.3, down=-30):
    """Et stang: hodet ned, så framover med hele kroppen."""
    def f(t):
        k = lambda a, b: ease(t, (0, 0), (0.4, a), (0.58, b), (0.7, b), (1, 0))
        return {"at": (0, k(-m.hip * 0.06, 0), k(reach * 0.4, -reach)), "Body": (k(3, -3), 0, 0), "Chest": (k(4, -8), 0, 0), "Head": (k(down * 0.5, down), 0, k(0, 5)), "Tail": (k(0, 20), 0, 0),
                "feet": {"FrontL": (k(0, -reach * 0.8), 0.12 * S(line(t, (0, 0), (0.3, 0), (0.58, 0.5), (1, 0.5))), 0)}}
    return f


def swipe(m):
    """Isbjørnen: opp på bakbeina og ned med labben."""
    h = m.hip
    def f(t):
        k = lambda a, b: ease(t, (0, 0), (0.4, a), (0.58, b), (0.7, b), (1, 0))
        return {"at": (0, k(h * 0.12, 0), k(0.12, -0.3)), "Body": (k(16, 2), 0, 0), "Chest": (k(10, -6), k(-12, 14), 0), "Head": (k(-6, -4), k(8, -8), 0), "Jaw": (k(-30, -34), 0, 0),
                "feet": {"FrontR": (k(-h * 0.5, -h * 0.9), k(h * 1.1, h * 0.15), k(50, 10)), "FrontL": (k(0, -h * 0.2), k(h * 0.35, 0), k(20, 0))}}
    return f


def dog_head(m, at, w, long, fur, back, belly, ear, eye, tall=0.12, pointed=True, joint="Chest"):
    """Hodet til hundedyrene: hodeskalle, snute, kjeve og ører. `at` er nakken, `w` bredden, `long` lengden på snuten."""
    x, y, z = at
    m.joint("Head", joint, at), m.joint("Jaw", "Head", (0, y + w * 0.02, z - w * 0.75))
    m.tube("Head", [(0, y - w * 0.05, z + w * 0.3, w * 0.8, w * 0.95), (0, y + w * 0.22, z - w * 0.25, w, w * 0.95), (0, y + w * 0.24, z - w * 0.65, w * 0.86, w * 0.76), (0, y + w * 0.12, z - w * 0.95, w * 0.46, w * 0.46)], fur, belly=belly, back=back)
    m.tube("Head", [(0, y + w * 0.12, z - w * 0.85, w * 0.48, w * 0.42), (0, y + w * 0.06, z - w * 0.95 - long, w * 0.26, w * 0.26)], fur, belly=belly, back=back)
    m.box("Head", (0, y + w * 0.13, z - w * 0.97 - long), (w * 0.2, w * 0.15, w * 0.12), NOSE)
    m.tube("Jaw", [(0, y - w * 0.12, z - w * 0.7, w * 0.42, w * 0.14), (0, y - w * 0.1, z - w * 0.9 - long, w * 0.2, w * 0.1)], belly)
    for s, _ in SIDES:
        m.tube("Head", [(s * w * 0.42, y - w * 0.02, z - w * 0.05, w * 0.3, w * 0.7), (s * w * 0.46, y + w * 0.05, z - w * 0.5, w * 0.16, w * 0.4)], belly)
        m.spike("Head", (s * w * 0.12, y - w * 0.02, z - w * 0.85 - long), (s * w * 0.12, y - w * 0.16, z - w * 0.86 - long), w * 0.06, w * 0.07, "#f4eedd", "horn")
        if pointed:
            m.tube("Head", [(s * w * 0.32, y + w * 0.6, z - w * 0.18, w * 0.34, w * 0.18), (s * w * 0.36, y + w * 0.6 + tall * 0.6, z - w * 0.16, w * 0.22, w * 0.12), (s * w * 0.38, y + w * 0.6 + tall, z - w * 0.14, w * 0.04, w * 0.04)], ear)
            m.tube("Head", [(s * w * 0.32, y + w * 0.64, z - w * 0.275, w * 0.2, w * 0.03), (s * w * 0.36, y + w * 0.6 + tall * 0.75, z - w * 0.22, w * 0.06, w * 0.03)], belly, cut=0)
        else:
            m.tube("Head", [(s * w * 0.38, y + w * 0.62, z - w * 0.18, w * 0.26, w * 0.34), (s * w * 0.6, y + w * 0.5, z - w * 0.2, w * 0.14, w * 0.36), (s * w * 0.62, y + w * 0.62 - tall, z - w * 0.24, w * 0.08, w * 0.24)], ear)
    eyes(m, w * 0.27, y + w * 0.36, z - w * 0.82, w * 0.14, eye)


def fox(m):
    fur, back, white, dark = "#c8622a", "#a94c1e", "#eee2cc", "#33231d"
    legs4(m, 0.075, -0.18, 0.2, 0.3, 0.068, fur, dark, dark)
    m.tube("Body", [(0, 0.38, 0.31, 0.12, 0.14), (0, 0.41, 0.2, 0.2, 0.21), (0, 0.4, 0.02, 0.19, 0.19), (0, 0.41, -0.14, 0.2, 0.22), (0, 0.44, -0.26, 0.16, 0.19)], fur, belly=white, back=back, bend=BACK)
    m.spike("Chest", (0, 0.4, -0.24), (0, 0.27, -0.27), 0.14, 0.1, white)
    dog_head(m, (0, 0.47, -0.26), 0.17, 0.1, fur, back, white, dark, "#e0a02c", 0.13)
    m.joint("Tail", "Body", (0, 0.42, 0.3)), m.joint("TailTip", "Tail", (0, 0.32, 0.5))
    m.tube("Tail", [(0, 0.42, 0.28, 0.07, 0.07), (0, 0.38, 0.4, 0.13, 0.13), (0, 0.31, 0.54, 0.16, 0.16)], fur, back=back)
    m.tube("TailTip", [(0, 0.31, 0.53, 0.158, 0.158), (0, 0.27, 0.64, 0.14, 0.14)], fur, back=back), m.tube("TailTip", [(0, 0.27, 0.64, 0.14, 0.14), (0, 0.23, 0.76, 0.03, 0.03)], white)
    clips4(m, 1.9, 4.7, 0.1, snap(m, 0.2), 40, 26, 12, 1.3, 1.2)


def hare(m, fur="#94816a", back="#77664f", belly="#e0d6c4", ear="#5a4a3c", leg="#a89783"):
    legs4(m, 0.06, -0.11, 0.1, 0.18, 0.05, fur, leg, leg)
    m.tube("Body", [(0, 0.25, 0.2, 0.12, 0.14), (0, 0.27, 0.12, 0.2, 0.23), (0, 0.27, 0.0, 0.19, 0.21), (0, 0.27, -0.1, 0.16, 0.18), (0, 0.3, -0.17, 0.12, 0.14)], fur, belly=belly, back=back, bend=BACK)
    for s, n in SIDES:  # de store bakbeina
        m.tube("Hind" + n, [(s * 0.075, 0.24, 0.1, 0.07, 0.18), (s * 0.085, 0.15, 0.09, 0.07, 0.15), (s * 0.075, 0.085, 0.13, 0.05, 0.07)], fur)
        m.tube("Hind" + n + "Foot", [(s * 0.06, 0.022, 0.13, 0.045, 0.04), (s * 0.06, 0.018, -0.03, 0.05, 0.034)], leg)
    m.joint("Head", "Chest", (0, 0.33, -0.17)), m.joint("Tail", "Body", (0, 0.31, 0.2))
    m.tube("Head", [(0, 0.33, -0.13, 0.11, 0.13), (0, 0.375, -0.2, 0.125, 0.135), (0, 0.365, -0.27, 0.1, 0.1), (0, 0.345, -0.315, 0.055, 0.055)], fur, belly=belly, back=back)
    m.box("Head", (0, 0.362, -0.317), (0.026, 0.016, 0.012), "#8a5a54")
    for s, n in SIDES:
        m.joint("Ear" + n, "Head", (s * 0.03, 0.43, -0.19))
        m.tube("Ear" + n, [(s * 0.03, 0.42, -0.19, 0.045, 0.03), (s * 0.04, 0.52, -0.175, 0.058, 0.026), (s * 0.048, 0.6, -0.16, 0.04, 0.02)], fur, cut=0.2)
        m.tube("Ear" + n, [(s * 0.048, 0.6, -0.16, 0.04, 0.02), (s * 0.052, 0.635, -0.152, 0.012, 0.01)], "#1c1512", cut=0.2)
        m.tube("Ear" + n, [(s * 0.031, 0.44, -0.206, 0.024, 0.006), (s * 0.042, 0.54, -0.19, 0.03, 0.006)], ear, cut=0)
        m.box("Head", (s * 0.035, 0.335, -0.295), (0.035, 0.03, 0.03), belly, "fur")
    eyes(m, 0.056, 0.392, -0.245, 0.026, "#c98a35")
    m.tube("Tail", [(0, 0.3, 0.19, 0.05, 0.05), (0, 0.325, 0.23, 0.08, 0.08), (0, 0.35, 0.265, 0.03, 0.03)], belly)
    clips4(m, 2.1, 5.0, 0.09, snap(m, 0.1), 50, 26, 10, 2.0, 0.8, hop=True)
    ears = lambda t: {"EarL": (-8 * S(t * 2) - 6, 0, 0), "EarR": (-10 * S(t * 2 + 0.3) - 6, 0, 0)}
    more(m, "Idle", lambda t: {"EarL": (10 * max(0, S(t * 5)), 0, 6 * S(t * 2)), "EarR": (14 * max(0, S(t * 4 + 0.4)), 0, -4)})
    more(m, "Walk", ears), more(m, "Run", lambda t: {"EarL": (42 + 8 * S(t), 0, 0), "EarR": (42 + 8 * S(t + 0.1), 0, 0)})


def winter_hare(m):
    hare(m, "#eef0f1", "#f8f9fa", "#ffffff", "#c9b8b2", "#e4e7e9")


def more(m, name, extra):
    """Legger flere ledd til et klipp som finnes."""
    for i, (n, secs, fn, keys) in enumerate(m.clips):
        if n == name:
            m.clips[i] = (n, secs, lambda t, fn=fn: {**fn(t), **extra(t)}, keys)


def deer(m, fur, back, belly, leg, hip, neck, mane=None, rump="#e8dcc4", beam="#8a7354", antlers=None, wide=1.0):
    """Hjort og rein: kropp, hals, hode og gevir. `neck` er stedet hodet sitter."""
    w = 0.1 * wide
    legs4(m, 0.13 * wide, -0.33, 0.33, hip, w, fur, leg, "#1c1714", paw=False, thick=1.35)
    y = hip * 1.36
    m.tube("Body", [(0, y - 0.0, 0.52, 0.22 * wide, 0.26), (0, y + 0.02, 0.38, 0.34 * wide, 0.38), (0, y - 0.01, 0.05, 0.36 * wide, 0.38), (0, y + 0.02, -0.28, 0.35 * wide, 0.42), (0, y + 0.06, -0.46, 0.25 * wide, 0.34)], fur, belly=belly, back=back, bend=BACK)
    m.tube("Body", [(0, y + 0.01, 0.5, 0.21 * wide, 0.23), (0, y, 0.545, 0.16 * wide, 0.18)], rump)
    nx, ny, nz = neck
    m.joint("Neck", "Chest", (0, y + 0.17, -0.36)), m.joint("Head", "Neck", neck), m.joint("Tail", "Body", (0, y + 0.1, 0.52)), m.joint("Jaw", "Head", (0, ny - 0.03, nz - 0.12))
    m.tube("Neck", [(0, y + 0.02, -0.34, 0.25 * wide, 0.36), (0, (y + ny) / 2, (nz - 0.4) / 2 - 0.02, 0.18 * wide, 0.27), (0, ny + 0.02, nz - 0.01, 0.15 * wide, 0.19)], mane or fur, back=back)
    m.tube("Head", [(0, ny + 0.02, nz + 0.07, 0.15, 0.18), (0, ny + 0.05, nz - 0.07, 0.18, 0.19), (0, ny + 0.01, nz - 0.2, 0.13, 0.14), (0, ny - 0.03, nz - 0.34, 0.1, 0.1)], fur, belly=belly, back=back)
    m.box("Head", (0, ny - 0.018, nz - 0.345), (0.075, 0.06, 0.03), NOSE)
    m.tube("Jaw", [(0, ny - 0.05, nz - 0.12, 0.09, 0.05), (0, ny - 0.085, nz - 0.32, 0.065, 0.035)], belly)
    for s, n in SIDES:
        m.joint("Ear" + n, "Head", (s * 0.08, ny + 0.1, nz + 0.0))
        m.tube("Ear" + n, [(s * 0.07, ny + 0.1, nz, 0.05, 0.05), (s * 0.15, ny + 0.14, nz + 0.02, 0.09, 0.07), (s * 0.23, ny + 0.16, nz + 0.03, 0.02, 0.02)], back)
        for pts in antlers(s, ny, nz) if antlers else ():
            m.tube("Head", pts, beam, "horn", 0.2)
    eyes(m, 0.078, ny + 0.07, nz - 0.13, 0.032, "#2a1a10", "#080504")
    m.tube("Tail", [(0, y + 0.1, 0.51, 0.09, 0.05), (0, y - 0.03, 0.57, 0.08, 0.05), (0, y - 0.09, 0.575, 0.03, 0.02)], rump)
    twitch = lambda t: {"EarL": (0, 24 * max(0, S(t * 5)), 0), "EarR": (0, -28 * max(0, S(t * 4 + 0.3)), 0)}
    return twitch


def neck_clips(m, down):
    """Halsen tar det meste når hodet går ned for å beite, og bærer hodet rolig når kroppen gynger."""
    for name, share in (("Idle", down), ("Walk", 0.5), ("Run", 0.5), ("Attack", 0.5), ("Hit", 0.5), ("Death", 0.7)):
        for i, (n, secs, fn, keys) in enumerate(m.clips):
            if n == name:
                def f(t, fn=fn, share=share):
                    p = fn(t)
                    x, y, z = p.get("Head", (0, 0, 0))
                    p["Neck"], p["Head"] = (x * share, y * 0.4, z * 0.5), (x * (1 - share * 0.6), y * 0.6, z * 0.5)
                    return p
                m.clips[i] = (n, secs, f, keys)


def saddle(m, y, w, h, z=0.02):
    """Salen: dekken, sete med salknapp og bakkant, bukgjord og stigbøyler. `y`, `w`, `h` er kroppens midte, bredde og høyde.
    Gjennomsiktig i modellen (kind "gear"); spillet bytter inn teksturen når dyret har sal."""
    cloth, seat, strap, iron = "#8c2f25", "#5a3416", "#2e1c0e", "#b9b6ae"
    def part(rings, color, cut=0.28):
        m.tube("Body", rings, color, "gear", cut, bend=BACK)
    top = y + h / 2
    part([(0, y + h * 0.21, z + 0.2, w + 0.04, h * 0.66), (0, y + h * 0.21, z - 0.2, w + 0.04, h * 0.66)], cloth)
    part([(0, y, z + 0.03, w + 0.03, h + 0.03), (0, y, z - 0.03, w + 0.03, h + 0.03)], strap)
    part([(0, top + 0.035, z + 0.15, w * 0.62, 0.07), (0, top + 0.02, z, w * 0.55, 0.06), (0, top + 0.035, z - 0.15, w * 0.45, 0.07)], seat)
    part([(0, top + 0.09, z + 0.18, w * 0.5, 0.09), (0, top + 0.09, z + 0.13, w * 0.5, 0.09)], seat)  # bakkanten
    part([(0, top + 0.1, z - 0.14, 0.07, 0.11), (0, top + 0.1, z - 0.19, 0.06, 0.09)], strap)  # salknappen
    for s, _ in SIDES:
        x = s * (w / 2 + 0.035)
        part([(x, y + h * 0.15, z, 0.02, 0.05), (x, y - h * 0.5, z, 0.02, 0.05)], strap, 0)
        part([(x, y - h * 0.5, z, 0.035, 0.03), (x, y - h * 0.58, z, 0.035, 0.09)], iron, 0)


def red_deer(m):
    def antlers(s, y, z):
        y, z = y + 0.12, z - 0.02
        yield [(s * 0.045, y - 0.02, z, 0.05, 0.05), (s * 0.13, y + 0.16, z + 0.1, 0.042, 0.042), (s * 0.24, y + 0.32, z + 0.12, 0.036, 0.036), (s * 0.25, y + 0.5, z + 0.04, 0.03, 0.03), (s * 0.2, y + 0.62, z - 0.04, 0.008, 0.008)]
        yield [(s * 0.055, y + 0.01, z, 0.032, 0.032), (s * 0.09, y + 0.05, z - 0.13, 0.024, 0.024), (s * 0.1, y + 0.15, z - 0.2, 0.006, 0.006)]
        yield [(s * 0.17, y + 0.22, z + 0.11, 0.03, 0.03), (s * 0.24, y + 0.26, z - 0.01, 0.022, 0.022), (s * 0.25, y + 0.35, z - 0.07, 0.006, 0.006)]
        yield [(s * 0.245, y + 0.42, z + 0.08, 0.028, 0.028), (s * 0.34, y + 0.54, z + 0.12, 0.007, 0.007)]
    ears = deer(m, "#9a5836", "#7d4227", "#d2b18e", "#6b3d28", 0.72, (0, 1.36, -0.66), "#80472c", antlers=antlers)
    m.spike("Neck", (0, 1.05, -0.5), (0, 0.8, -0.56), 0.16, 0.14, "#5f3420")
    saddle(m, 0.97, 0.36, 0.385)
    clips4(m, 1.8, 5.0, 0.18, butt(m, 0.35, -50), 40, 62, 8, 1.0, 1.0)
    neck_clips(m, 0.95), more(m, "Idle", ears)


def reindeer(m):
    def antlers(s, y, z):
        y, z = y + 0.12, z
        yield [(s * 0.045, y - 0.02, z, 0.048, 0.048), (s * 0.15, y + 0.12, z + 0.16, 0.04, 0.04), (s * 0.27, y + 0.32, z + 0.2, 0.034, 0.034), (s * 0.27, y + 0.52, z + 0.08, 0.03, 0.03), (s * 0.18, y + 0.62, z - 0.03, 0.008, 0.008)]
        yield [(s * 0.26, y + 0.46, z + 0.11, 0.026, 0.06), (s * 0.31, y + 0.62, z + 0.16, 0.006, 0.006)]
        yield [(s * 0.265, y + 0.36, z + 0.18, 0.026, 0.04), (s * 0.34, y + 0.42, z + 0.27, 0.006, 0.006)]
        yield [(s * 0.055, y + 0.02, z - 0.01, 0.03, 0.03), (s * 0.05, y + 0.08, z - 0.16, 0.026, 0.07), (s * 0.05, y + 0.15, z - 0.25, 0.012, 0.1)]
    ears = deer(m, "#75675a", "#57493e", "#c9bba3", "#4a3e35", 0.62, (0, 1.12, -0.7), "#d8cdb8", "#efe8d8", "#b49a72", antlers, 1.12)
    saddle(m, 0.84, 0.396, 0.385)
    for i in range(3):
        m.spike("Neck", (0, 0.92 + i * 0.05, -0.46 - i * 0.07), (0, 0.66 + i * 0.07, -0.5 - i * 0.07), 0.15, 0.1, "#efe8d8")
    clips4(m, 1.65, 4.7, 0.2, butt(m, 0.35, -46), 34, 52, 6, 0.9, 1.2)
    neck_clips(m, 0.95), more(m, "Idle", ears)


def moose(m):
    """Basens elg (tools/basedyr.py i TerraNovix) med sal; main.lua gir base:moose denne modellen."""
    fur, back, dark, leg, horn = "#4b3426", "#5f4430", "#33231a", "#b6a78d", "#cdb891"
    legs4(m, 0.2, -0.48, 0.5, 1.05, 0.15, dark, leg, "#1c1714", paw=False, thick=1.6)
    m.tube("Body", [(0, 1.42, 0.74, 0.32, 0.4), (0, 1.42, 0.52, 0.5, 0.56), (0, 1.38, 0.08, 0.56, 0.62), (0, 1.44, -0.36, 0.54, 0.72), (0, 1.5, -0.62, 0.36, 0.54)], fur, belly=dark, back=back, bend=BACK)
    m.tube("Chest", [(0, 1.6, 0.14, 0.26, 0.12), (0, 1.78, -0.34, 0.32, 0.2), (0, 1.7, -0.7, 0.22, 0.16)], back)  # pukkelen
    m.joint("Neck", "Chest", (0, 1.68, -0.5)), m.joint("Head", "Neck", (0, 1.84, -0.9)), m.joint("Jaw", "Head", (0, 1.74, -1.06)), m.joint("Tail", "Body", (0, 1.54, 0.74))
    m.tube("Neck", [(0, 1.5, -0.44, 0.36, 0.56), (0, 1.67, -0.72, 0.28, 0.4), (0, 1.84, -0.92, 0.22, 0.28)], fur, belly=dark, back=back)
    m.tube("Head", [(0, 1.86, -0.82, 0.22, 0.26), (0, 1.88, -1.02, 0.26, 0.28), (0, 1.78, -1.22, 0.19, 0.22), (0, 1.66, -1.4, 0.2, 0.25), (0, 1.6, -1.5, 0.15, 0.17)], fur, belly=dark, back=back)
    m.tube("Head", [(0, 1.655, -1.4, 0.21, 0.24), (0, 1.585, -1.52, 0.155, 0.16)], "#86705a")  # den lange mulen
    m.tube("Jaw", [(0, 1.73, -1.02, 0.15, 0.08), (0, 1.555, -1.32, 0.12, 0.07)], dark)
    m.spike("Jaw", (0, 1.72, -1.04), (0, 1.3, -1.02), 0.12, 0.14, dark)
    for s, n in SIDES:
        m.box("Head", (s * 0.05, 1.61, -1.525), (0.04, 0.05, 0.02), NOSE)
        m.tube("Head", [(s * 0.06, 1.98, -0.9, 0.07, 0.07), (s * 0.3, 2.04, -0.86, 0.09, 0.07), (s * 0.48, 2.11, -0.83, 0.32, 0.055), (s * 0.68, 2.2, -0.79, 0.46, 0.045), (s * 0.8, 2.25, -0.77, 0.32, 0.03)], horn, "horn", 0.2)  # skovlene
        for a, b in (((0.36, 2.06, -0.92), (0.42, 2.2, -1.2)), ((0.54, 2.13, -0.98), (0.6, 2.32, -1.2)), ((0.7, 2.2, -0.98), (0.84, 2.42, -1.12)), ((0.79, 2.25, -0.85), (0.99, 2.45, -0.9)), ((0.79, 2.25, -0.7), (0.98, 2.42, -0.66)), ((0.68, 2.2, -0.6), (0.8, 2.36, -0.46))):
            m.spike("Head", (s * a[0], *a[1:]), (s * b[0], *b[1:]), 0.07, 0.07, horn, "horn")
        at, mid, tip = (0.1, 1.96, -0.86, 0.06, 0.08), (0.24, 2.02, -0.8, 0.05, 0.13), (0.36, 2.04, -0.76, 0.02, 0.03)  # ørene
        m.joint("Ear" + n, "Head", (s * at[0], *at[1:3]))
        m.tube("Ear" + n, [(s * p[0], *p[1:]) for p in (at, mid, tip)], back)
    eyes(m, 0.112, 1.91, -1.1, 0.038, "#241710", "#080504")
    m.tube("Tail", [(0, 1.54, 0.72, 0.12, 0.08), (0, 1.4, 0.8, 0.06, 0.05)], dark)
    saddle(m, 1.4, 0.56, 0.62, 0.08)
    clips4(m, 1.9, 4.8, 0.28, butt(m, 0.5, -52), 34, 50, 6, 0.7, 0.9)
    neck_clips(m, 0.95), more(m, "Idle", lambda t: {"EarL": (0, 22 * max(0, S(t * 5)), 0), "EarR": (0, -26 * max(0, S(t * 4 + 0.3)), 0)})


def goat(m):
    fur, back, belly, leg, horn = "#c9c1b0", "#8f8576", "#e6e0d2", "#8a8072", "#6b5d4a"
    legs4(m, 0.115, -0.25, 0.25, 0.48, 0.09, fur, leg, "#231d1a", paw=False)
    m.tube("Body", [(0, 0.68, 0.38, 0.2, 0.22), (0, 0.68, 0.26, 0.31, 0.32), (0, 0.66, 0.0, 0.35, 0.36), (0, 0.69, -0.22, 0.31, 0.34), (0, 0.73, -0.36, 0.21, 0.27)], fur, belly=belly, back=back, bend=BACK)
    for s, _ in SIDES:  # ragget pels langs sidene
        for i in range(6):
            z = -0.24 + i * 0.1
            m.spike(HALF(z), (s * 0.14, 0.62, z), (s * 0.17, 0.4 + 0.03 * (i % 2), z + 0.03), 0.07, 0.13, fur if i % 2 else belly)
    m.joint("Neck", "Chest", (0, 0.83, -0.28)), m.joint("Head", "Neck", (0, 0.98, -0.45)), m.joint("Jaw", "Head", (0, 0.94, -0.55)), m.joint("Tail", "Body", (0, 0.78, 0.37))
    m.tube("Neck", [(0, 0.71, -0.24, 0.2, 0.3), (0, 0.86, -0.38, 0.15, 0.2), (0, 0.99, -0.45, 0.13, 0.15)], fur, back=back)
    m.tube("Head", [(0, 0.99, -0.39, 0.13, 0.16), (0, 1.01, -0.5, 0.155, 0.17), (0, 0.965, -0.61, 0.12, 0.13), (0, 0.92, -0.71, 0.09, 0.09)], fur, belly=belly, back=back)
    m.box("Head", (0, 0.935, -0.713), (0.05, 0.03, 0.02), "#5b4640")
    m.tube("Jaw", [(0, 0.925, -0.54, 0.08, 0.05), (0, 0.875, -0.68, 0.06, 0.035)], belly), m.spike("Jaw", (0, 0.875, -0.64), (0, 0.72, -0.61), 0.07, 0.07, belly)
    for s, n in SIDES:
        m.tube("Head", [(s * 0.045, 1.08, -0.47, 0.055, 0.07), (s * 0.07, 1.2, -0.42, 0.045, 0.06), (s * 0.1, 1.28, -0.31, 0.034, 0.045), (s * 0.13, 1.28, -0.19, 0.01, 0.012)], horn, "horn", 0.2)
        m.joint("Ear" + n, "Head", (s * 0.075, 1.04, -0.44))
        m.tube("Ear" + n, [(s * 0.07, 1.04, -0.44, 0.04, 0.05), (s * 0.15, 1.02, -0.43, 0.03, 0.075), (s * 0.21, 0.99, -0.42, 0.01, 0.02)], back)
    eyes(m, 0.072, 1.035, -0.545, 0.034, "#d8b04a")
    m.tube("Tail", [(0, 0.78, 0.36, 0.08, 0.05), (0, 0.86, 0.43, 0.07, 0.04), (0, 0.9, 0.46, 0.02, 0.02)], back)
    clips4(m, 1.65, 3.8, 0.17, butt(m, 0.3, -44), 34, 56, 14, 1.1, 1.0)
    neck_clips(m, 0.9), more(m, "Idle", lambda t: {"EarL": (0, 20 * max(0, S(t * 5)), 0), "EarR": (0, -24 * max(0, S(t * 4 + 0.3)), 0)})


def cat(m):
    fur, back, white, dark = "#77777c", "#58585e", "#ddd2c1", "#3a393d"
    legs4(m, 0.052, -0.12, 0.13, 0.21, 0.045, fur, fur, white)
    m.tube("Body", [(0, 0.265, 0.2, 0.09, 0.1), (0, 0.28, 0.13, 0.135, 0.15), (0, 0.27, 0.0, 0.13, 0.14), (0, 0.275, -0.1, 0.13, 0.15), (0, 0.3, -0.17, 0.1, 0.12)], fur, belly=white, back=back, bend=BACK)
    for s, _ in SIDES:
        for z in (-0.1, -0.03, 0.04, 0.11):
            m.tube(HALF(z), [(s * 0.03, 0.354, z, 0.022, 0.012), (s * 0.067, 0.31, z + 0.01, 0.012, 0.024), (s * 0.07, 0.26, z + 0.015, 0.008, 0.016)], dark, cut=0)
    m.joint("Head", "Chest", (0, 0.34, -0.18)), m.joint("Jaw", "Head", (0, 0.325, -0.25)), m.joint("Tail", "Body", (0, 0.29, 0.19)), m.joint("TailTip", "Tail", (0, 0.42, 0.33))
    m.tube("Head", [(0, 0.325, -0.14, 0.1, 0.11), (0, 0.37, -0.2, 0.14, 0.13), (0, 0.37, -0.255, 0.125, 0.11), (0, 0.352, -0.29, 0.07, 0.06)], fur, belly=white, back=back)
    m.box("Head", (0, 0.343, -0.29), (0.062, 0.034, 0.03), white, "fur"), m.box("Head", (0, 0.36, -0.306), (0.022, 0.014, 0.01), "#b87a78")
    m.tube("Jaw", [(0, 0.32, -0.24, 0.06, 0.02), (0, 0.32, -0.295, 0.04, 0.016)], white)
    for s, _ in SIDES:
        m.tube("Head", [(s * 0.047, 0.42, -0.2, 0.055, 0.026), (s * 0.055, 0.465, -0.195, 0.03, 0.016), (s * 0.06, 0.49, -0.192, 0.006, 0.006)], back, cut=0.2)
        m.tube("Head", [(s * 0.047, 0.425, -0.216, 0.03, 0.006), (s * 0.055, 0.465, -0.206, 0.01, 0.006)], "#c9908c", cut=0)
        for k in (-1, 1):
            m.spike("Head", (s * 0.03, 0.345 + k * 0.004, -0.298), (s * 0.11, 0.345 + k * 0.018, -0.285), 0.004, 0.004, "#f2eee6", "horn")
    eyes(m, 0.036, 0.385, -0.266, 0.026, "#9cc04a", tall=1.1)
    m.tube("Tail", [(0, 0.29, 0.18, 0.045, 0.045), (0, 0.32, 0.28, 0.042, 0.042), (0, 0.42, 0.335, 0.04, 0.04)], fur, back=back)
    m.tube("TailTip", [(0, 0.41, 0.33, 0.04, 0.04), (0, 0.5, 0.33, 0.038, 0.038)], fur), m.tube("TailTip", [(0, 0.5, 0.33, 0.038, 0.038), (0, 0.55, 0.3, 0.02, 0.02)], dark)
    def paw(t):
        k = lambda a, b: ease(t, (0, 0), (0.4, a), (0.58, b), (0.7, b), (1, 0))
        return {"at": (0, k(-0.02, 0), k(0.03, -0.06)), "Chest": (k(6, 0), k(-6, 8), 0), "Head": (k(8, 0), 0, 0), "Jaw": (k(-24, -10), 0, 0), "Tail": (k(20, -10), 0, 0), "feet": {"FrontR": (k(-0.08, -0.2), k(0.2, 0.06), k(50, 20))}}
    clips4(m, 1.55, 4.3, 0.065, paw, 46, 20, 18, 1.5, 1.0)
    for name in ("Idle", "Walk", "Run"):
        more(m, name, lambda t: {"TailTip": (12 * S(t * 2 + 0.2), 26 * S(t * 3 + 0.2) if name != "Run" else 0, 0)})


def dog(m):
    fur, back, white, dark = "#b87a47", "#8f5832", "#e6c9a2", "#5c3a26"
    legs4(m, 0.095, -0.21, 0.22, 0.4, 0.08, fur, fur, white)
    m.tube("Body", [(0, 0.51, 0.35, 0.16, 0.18), (0, 0.53, 0.23, 0.25, 0.27), (0, 0.52, 0.02, 0.25, 0.26), (0, 0.53, -0.18, 0.28, 0.31), (0, 0.57, -0.31, 0.21, 0.26)], fur, belly=white, back=back, bend=BACK)
    m.tube("Chest", [(0, 0.45, -0.26, 0.16, 0.16), (0, 0.56, -0.355, 0.13, 0.12)], white)
    dog_head(m, (0, 0.64, -0.33), 0.22, 0.1, fur, back, white, dark, "#3a2415", 0.16, pointed=False)
    m.tube("Chest", [(0, 0.55, -0.31, 0.235, 0.275), (0, 0.575, -0.35, 0.225, 0.265)], "#a3302a", "cloth")
    m.box("Chest", (0, 0.445, -0.385), (0.05, 0.055, 0.015), "#e0b84a", "horn")
    m.joint("Tail", "Body", (0, 0.58, 0.34)), m.joint("TailTip", "Tail", (0, 0.72, 0.46))
    m.tube("Tail", [(0, 0.58, 0.32, 0.075, 0.075), (0, 0.63, 0.42, 0.085, 0.085), (0, 0.73, 0.47, 0.085, 0.085)], fur, back=back), m.tube("TailTip", [(0, 0.72, 0.465, 0.085, 0.085), (0, 0.82, 0.42, 0.07, 0.07), (0, 0.86, 0.36, 0.02, 0.02)], white)
    clips4(m, 1.75, 4.6, 0.13, snap(m, 0.22), 36, 28, 22, 1.2, 1.2)
    more(m, "Idle", lambda t: {"Tail": (4, 24 * S(t * 12) * max(0.15, S(t * 2)), 0), "TailTip": (0, 14 * S(t * 12 - 0.15) * max(0.15, S(t * 2)), 0)})


def squirrel(m):
    fur, back, white, dark = "#ad5527", "#8c3f1c", "#efe0c8", "#6b3520"
    legs4(m, 0.042, -0.07, 0.075, 0.115, 0.034, fur, fur, dark)
    m.tube("Body", [(0, 0.155, 0.13, 0.07, 0.08), (0, 0.17, 0.08, 0.12, 0.135), (0, 0.165, 0.0, 0.11, 0.115), (0, 0.17, -0.07, 0.1, 0.105), (0, 0.19, -0.115, 0.075, 0.08)], fur, belly=white, back=back, bend=BACK)
    m.joint("Head", "Chest", (0, 0.205, -0.115)), m.joint("Tail", "Body", (0, 0.17, 0.125)), m.joint("TailTip", "Tail", (0, 0.33, 0.24))
    m.tube("Head", [(0, 0.2, -0.09, 0.075, 0.08), (0, 0.23, -0.135, 0.09, 0.09), (0, 0.222, -0.18, 0.066, 0.062), (0, 0.21, -0.208, 0.03, 0.03)], fur, belly=white, back=back)
    m.box("Head", (0, 0.216, -0.21), (0.016, 0.012, 0.01), NOSE)
    for s, _ in SIDES:
        m.tube("Head", [(s * 0.03, 0.262, -0.13, 0.03, 0.016), (s * 0.036, 0.3, -0.126, 0.02, 0.012)], back, cut=0.2), m.spike("Head", (s * 0.036, 0.295, -0.126), (s * 0.044, 0.35, -0.12), 0.018, 0.012, dark)
    eyes(m, 0.04, 0.24, -0.165, 0.02, "#1a100a", "#050302")
    m.tube("Tail", [(0, 0.165, 0.115, 0.04, 0.04), (0, 0.2, 0.2, 0.09, 0.09), (0, 0.33, 0.24, 0.12, 0.13)], fur, back=back)
    m.tube("TailTip", [(0, 0.32, 0.238, 0.12, 0.13), (0, 0.41, 0.215, 0.13, 0.13), (0, 0.48, 0.24, 0.1, 0.1), (0, 0.5, 0.3, 0.03, 0.03)], fur, back=back)
    clips4(m, 2.15, 5.2, 0.05, snap(m, 0.06), 55, 30, 8, 1.9, 0.6, hop=True)
    more(m, "Idle", lambda t: {"TailTip": (16 * max(0, S(t * 5)), 8 * S(t * 2), 0)})
    for name, up in (("Walk", 38), ("Run", 62)):  # halen strekker seg bakover i hoppet
        more(m, name, lambda t, up=up: {"Tail": (up + 10 * S(t), 0, 0), "TailTip": (up * 0.5 + 16 * S(t - 0.15), 0, 0)})


def wolf(m):
    fur, back, white, dark = "#7d7973", "#55514d", "#cfc6b8", "#45413e"
    legs4(m, 0.125, -0.31, 0.33, 0.6, 0.1, fur, white, dark, thick=1.35)
    m.tube("Body", [(0, 0.76, 0.5, 0.2, 0.24), (0, 0.79, 0.36, 0.31, 0.35), (0, 0.78, 0.04, 0.31, 0.33), (0, 0.82, -0.26, 0.37, 0.44), (0, 0.87, -0.44, 0.27, 0.36)], fur, belly=white, back=back, bend=BACK)
    for i in range(5):  # manken
        z = -0.44 + i * 0.09
        m.spike("Chest", (0, 0.95 - i * 0.006, z), (0, 1.12 - i * 0.02, z + 0.11), 0.2, 0.15, back)
    for s, _ in SIDES:
        m.spike("Chest", (s * 0.13, 0.84, -0.42), (s * 0.19, 0.62, -0.36), 0.12, 0.2, white)
    m.spike("Chest", (0, 0.78, -0.46), (0, 0.55, -0.45), 0.2, 0.16, white)
    dog_head(m, (0, 0.96, -0.46), 0.27, 0.15, fur, back, white, back, "#e0b030", 0.15)
    m.joint("Tail", "Body", (0, 0.82, 0.49)), m.joint("TailTip", "Tail", (0, 0.62, 0.68))
    m.tube("Tail", [(0, 0.82, 0.46, 0.1, 0.1), (0, 0.73, 0.6, 0.15, 0.15), (0, 0.61, 0.69, 0.16, 0.16)], fur, back=back), m.tube("TailTip", [(0, 0.62, 0.685, 0.16, 0.16), (0, 0.47, 0.76, 0.12, 0.12), (0, 0.38, 0.79, 0.03, 0.03)], dark)
    clips4(m, 1.8, 4.35, 0.17, snap(m, 0.36), 36, 20, 8, 1.2, 1.1)


def polar_bear(m):
    fur, back, shade, dark = "#e9e1cf", "#f4eee0", "#cfc4ae", "#2a2422"
    legs4(m, 0.27, -0.52, 0.55, 0.74, 0.27, fur, fur, shade, thick=1.25)
    m.tube("Body", [(0, 1.1, 0.94, 0.5, 0.5), (0, 1.14, 0.66, 0.86, 0.86), (0, 1.08, 0.12, 0.94, 0.88), (0, 1.12, -0.42, 0.84, 0.84), (0, 1.16, -0.76, 0.56, 0.62)], fur, belly=shade, back=back, bend=BACK)
    m.joint("Neck", "Chest", (0, 1.2, -0.7)), m.joint("Head", "Neck", (0, 1.34, -1.04)), m.joint("Jaw", "Head", (0, 1.27, -1.24)), m.joint("Tail", "Body", (0, 1.24, 0.94))
    m.tube("Neck", [(0, 1.17, -0.62, 0.58, 0.62), (0, 1.27, -0.88, 0.44, 0.48), (0, 1.34, -1.08, 0.38, 0.4)], fur, belly=shade, back=back)
    m.tube("Head", [(0, 1.34, -0.98, 0.38, 0.4), (0, 1.4, -1.16, 0.42, 0.38), (0, 1.36, -1.34, 0.3, 0.27), (0, 1.32, -1.56, 0.2, 0.18)], fur, belly=shade, back=back)
    m.box("Head", (0, 1.365, -1.565), (0.12, 0.08, 0.05), "#17120f")
    m.tube("Jaw", [(0, 1.235, -1.22, 0.22, 0.09), (0, 1.21, -1.52, 0.14, 0.06)], shade)
    for s, n in SIDES:
        m.spike("Head", (s * 0.06, 1.25, -1.5), (s * 0.06, 1.16, -1.51), 0.035, 0.035, "#f4eedd", "horn")
        m.tube("Head", [(s * 0.17, 1.55, -1.06, 0.15, 0.07), (s * 0.19, 1.65, -1.05, 0.1, 0.05)], fur), m.tube("Head", [(s * 0.17, 1.56, -1.098, 0.08, 0.012), (s * 0.185, 1.62, -1.082, 0.05, 0.012)], shade, cut=0)
        for j, z in (("Front" + n + "Foot", -0.52), ("Hind" + n + "Foot", 0.62)):
            for x in (-0.08, 0, 0.08):
                m.spike(j, (s * 0.27 + x, 0.05, z - 0.2), (s * 0.27 + x, 0.0, z - 0.33), 0.045, 0.05, dark, "horn")
    eyes(m, 0.115, 1.46, -1.31, 0.05, "#2a1c12", "#080504")
    m.tube("Tail", [(0, 1.24, 0.9, 0.16, 0.14), (0, 1.16, 1.02, 0.1, 0.08)], fur)
    clips4(m, 1.48, 4.05, 0.42, swipe(m), 26, 26, 5, 0.8, 1.6)
    neck_clips(m, 0.6)


def sleeping_bear(m):
    """Brunbjørnen i hi: sammenkrøllet på magen med hodet på labbene, og bare et rolig pust."""
    fur, back, light = "#5a3a26", "#6d4830", "#a98a66"
    m.tube("Body", [(0, 0.3, 0.88, 0.5, 0.42), (0, 0.4, 0.62, 0.92, 0.76), (0, 0.42, 0.12, 1.02, 0.82), (0, 0.38, -0.36, 0.86, 0.72), (0, 0.3, -0.6, 0.56, 0.5)], fur, belly=fur, back=back)
    m.joint("Ribs", "Body", (0, 0.3, 0.1)), m.joint("Head", "Body", (0, 0.26, -0.56))
    m.tube("Ribs", [(0, 0.5, 0.42, 0.7, 0.62), (0, 0.54, 0.1, 0.8, 0.66), (0, 0.52, -0.26, 0.64, 0.56)], back)
    m.tube("Head", [(0, 0.27, -0.5, 0.44, 0.42), (0, 0.29, -0.68, 0.46, 0.38), (0, 0.22, -0.86, 0.32, 0.27), (0, 0.17, -1.04, 0.2, 0.17)], fur, back=back)
    m.tube("Head", [(0, 0.16, -0.88, 0.24, 0.17), (0, 0.15, -1.05, 0.19, 0.15)], light), m.box("Head", (0, 0.215, -1.055), (0.1, 0.06, 0.04), "#17120f")
    for s, _ in SIDES:
        m.tube("Head", [(s * 0.19, 0.44, -0.6, 0.15, 0.08), (s * 0.21, 0.54, -0.59, 0.1, 0.05)], fur)
        # lukkede øyne: et lyst øyelokk med en mørk strek under, utenpå pelsen så de synes
        m.box("Head", (s * 0.135, 0.366, -0.815), (0.075, 0.042, 0.055), "#96704c")
        m.box("Head", (s * 0.143, 0.342, -0.822), (0.08, 0.016, 0.06), "#140c07")
        m.tube("Body", [(s * 0.36, 0.2, -0.3, 0.24, 0.36), (s * 0.34, 0.11, -0.62, 0.22, 0.2), (s * 0.24, 0.09, -1.02, 0.23, 0.15)], fur)
        m.tube("Body", [(s * 0.42, 0.26, 0.66, 0.3, 0.5), (s * 0.5, 0.18, 0.4, 0.26, 0.34), (s * 0.5, 0.08, 0.16, 0.22, 0.15)], fur)
        for x in (-0.07, 0, 0.07):
            m.spike("Body", (s * 0.24 + x, 0.07, -1.0), (s * 0.24 + x, 0.01, -1.08), 0.035, 0.04, "#d8cbb0", "horn")
    m.tube("Body", [(0, 0.34, 0.88, 0.14, 0.12), (0, 0.28, 0.98, 0.08, 0.07)], fur)
    breath = lambda t: ease(t, (0, 0), (0.4, 1), (0.52, 1), (1, 0))
    m.clip("Idle", 4.0, lambda t: {"Ribs": (3.5 * breath(t), 0, 0), "Head": (1.6 * breath(t), 0, 0), "at": (0, 0, 0)}, 25)
