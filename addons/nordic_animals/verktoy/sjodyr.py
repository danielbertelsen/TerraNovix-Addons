"""Sjødyrene: torsk, blekksprut og knølhval. De har klippet Swim; Idle er når de står nesten stille i vannet."""
from common import C, S, SIDES, ease, eyes


def swimmer(m, secs, swim, idle, hit, death, slow=2.4):
    m.clip("Idle", secs * slow, idle, 25)
    m.clip("Swim", secs, swim, 25)
    m.clip("Hit", 0.4, lambda t: hit(ease(t, (0, 0), (0.25, 1), (1, 0))))
    m.clip("Death", 1.6, lambda t: death(ease(t, (0, 0), (0.7, 1), (1, 1)), t), 25)


def herring(m):  # samme kropp som torsken, mindre og blank
    m.k = 0.6
    cod(m, "#b8c6d0", "#3f5f78", "#e8eef2", "#7d93a4")


def salmon(m):
    m.k = 1.1
    cod(m, "#a9a6a4", "#46545c", "#e6d6cc", "#b06a58")


def cod(m, side="#8b8a66", back="#5c6347", belly="#dcd3b8", fin="#6e6b4c"):
    y = 0.17
    m.joint("Tail", "Body", (0, y, 0.08)), m.joint("Fin", "Tail", (0, y, 0.27)), m.joint("Jaw", "Body", (0, y - 0.03, -0.24))
    m.tube("Body", [(0, y - 0.005, -0.36, 0.06, 0.05), (0, y + 0.005, -0.29, 0.11, 0.12), (0, y, -0.16, 0.155, 0.2), (0, y, 0.0, 0.14, 0.18), (0, y + 0.005, 0.15, 0.085, 0.11), (0, y + 0.01, 0.29, 0.035, 0.05)], side, "scale", belly=belly, back=back, bend=("Tail", 2, 0.0, 0.2))
    m.tube("Jaw", [(0, y - 0.045, -0.23, 0.08, 0.03), (0, y - 0.03, -0.35, 0.045, 0.018)], belly, "skin")
    m.spike("Jaw", (0, y - 0.045, -0.33), (0, y - 0.1, -0.3), 0.01, 0.012, belly, "skin")  # skjeggtråden
    m.tube("Fin", [(0, y + 0.01, 0.26, 0.02, 0.05), (0, y + 0.01, 0.34, 0.014, 0.13), (0, y + 0.01, 0.41, 0.008, 0.17)], fin, "skin", 0.1)
    for z, long, tall, j in ((-0.14, 0.12, 0.085, "Body"), (0.0, 0.11, 0.06, "Body"), (0.13, 0.1, 0.05, "Tail")):  # tre ryggfinner
        m.tube(j, [(0, y + 0.075 - max(0, z) * 0.25, z, 0.012, 0.03), (0, y + 0.085 + tall / 2 - max(0, z) * 0.25, z + long * 0.45, 0.012, tall), (0, y + 0.07 - max(0, z) * 0.3, z + long, 0.008, 0.02)], fin, "skin", 0.1)
    for z, j in ((-0.0, "Body"), (0.12, "Tail")):
        m.tube(j, [(0, y - 0.075 + max(0, z) * 0.25, z, 0.012, 0.03), (0, y - 0.095 + max(0, z) * 0.3, z + 0.06, 0.012, 0.06), (0, y - 0.06 + max(0, z) * 0.25, z + 0.11, 0.008, 0.02)], fin, "skin", 0.1)
    for s, n in SIDES:
        m.joint("Side" + n, "Body", (s * 0.07, y - 0.02, -0.17))
        m.tube("Side" + n, [(s * 0.065, y - 0.02, -0.18, 0.02, 0.035), (s * 0.115, y - 0.035, -0.12, 0.014, 0.06), (s * 0.13, y - 0.045, -0.07, 0.008, 0.03)], fin, "skin", 0.1)
        m.box("Body", (s * 0.076, y + 0.02, -0.1), (0.008, 0.012, 0.16), "#d8d0ae", "scale")
    eyes(m, 0.05, y + 0.03, -0.285, 0.036, "#d8c98a", "#0c0a08", joint="Body")
    # bølgen går bakover og blir større mot halen; hodet svinger litt motsatt
    wave = lambda t, a: {"Body": (0, 0.3 * a * S(t), 0), "Tail": (0, -a * S(t - 0.14), 0), "Fin": (0, -1.5 * a * S(t - 0.3), 0)}
    sides = lambda t, a, out: {"SideL": (0, -out + a * S(t), 8 * S(t)), "SideR": (0, out - a * S(t + 0.3), 8 * S(t))}
    swimmer(m, 0.55, lambda t: {**wave(t, 17), **sides(t, 5, -6), "Jaw": (-4, 0, 0)}, lambda t: {**wave(t, 5), **sides(t * 2, 18, 24), "Jaw": (-5 + 5 * S(t * 2), 0, 0), "at": (0, 0.012 * S(t), 0)},
            lambda k: {"Body": (0, 16 * k, 10 * k), "Tail": (0, -44 * k, 0), "Fin": (0, -30 * k, 0), "Jaw": (-16 * k, 0, 0)},
            lambda k, t: {"Body": (0, 6 * S(t * 4) * (1 - t), 168 * k), "at": (y * S(k * 0.46), 1.93 * y * k, 0), "Tail": (0, 14 * S(t * 4) * (1 - t) + 9 * k, 0), "Jaw": (-14 * k, 0, 0)})


def squid(m):
    skin, back, fin, sucker = "#b8665f", "#96504c", "#cc857b", "#e4b3a4"
    y = 0.45
    m.joint("Mantle", "Body", (0, y, 0.0)), m.joint("Head", "Body", (0, y, 0.08))
    m.tube("Mantle", [(0, y, 0.1, 0.36, 0.32), (0, y, -0.12, 0.42, 0.38), (0, y, -0.5, 0.34, 0.3), (0, y, -0.86, 0.16, 0.14), (0, y, -1.02, 0.03, 0.03)], skin, "skin", back=back)
    for i in range(7):
        m.box("Mantle", (0.1 * ((i % 3) - 1), y + 0.18 - i * 0.012, -0.05 - i * 0.1), (0.07, 0.012, 0.06), "#7c3f3d")
    m.tube("Head", [(0, y, 0.06, 0.26, 0.24), (0, y, 0.2, 0.3, 0.26), (0, y, 0.32, 0.2, 0.18)], skin, "skin", back=back)
    for s, n in SIDES:
        m.joint("Fin" + n, "Mantle", (s * 0.1, y + 0.02, -0.7))
        m.tube("Fin" + n, [(s * 0.08, y + 0.02, -0.7, 0.46, 0.03), (s * 0.24, y + 0.02, -0.72, 0.34, 0.022), (s * 0.4, y + 0.02, -0.66, 0.06, 0.012)], fin, "skin", 0.1)
        m.box("Head", (s * 0.15, y + 0.03, 0.18), (0.05, 0.12, 0.12), "#efe6d2"), m.box("Head", (s * 0.176, y + 0.03, 0.18), (0.01, 0.045, 0.09), "#17100e")
    import math
    names = []
    for i in range(8):
        a = math.radians(22.5 + 45 * i)
        ca, sa = math.cos(a), math.sin(a)
        x0, y0, x1, y1, x2, y2 = ca * 0.08, y + sa * 0.07, ca * 0.13, y + sa * 0.11, ca * 0.1, y + sa * 0.09
        A, B = "Arm%d" % i, "Low%d" % i
        names.append((A, B, ca, sa))
        m.joint(A, "Head", (x0, y0, 0.3)), m.joint(B, A, (x1, y1, 0.6))
        m.tube(A, [(x0, y0, 0.27, 0.085, 0.08), (x1, y1, 0.62, 0.06, 0.055)], skin if i % 2 else back, "skin", 0.2)
        m.tube(B, [(x1, y1, 0.59, 0.06, 0.055), (x2, y2, 0.95, 0.015, 0.015)], sucker if i % 2 else skin, "skin", 0.2)
    for s, n in SIDES:  # de to lange fangarmene
        m.joint("Long" + n, "Head", (s * 0.04, y - 0.02, 0.3)), m.joint("Club" + n, "Long" + n, (s * 0.07, y - 0.02, 0.85))
        m.tube("Long" + n, [(s * 0.04, y - 0.02, 0.28, 0.04, 0.04), (s * 0.07, y - 0.02, 0.87, 0.03, 0.03)], skin, "skin", 0)
        m.tube("Club" + n, [(s * 0.07, y - 0.02, 0.85, 0.03, 0.03), (s * 0.08, y - 0.02, 1.2, 0.03, 0.03), (s * 0.08, y - 0.02, 1.32, 0.08, 0.035), (s * 0.08, y - 0.02, 1.48, 0.02, 0.015)], sucker, "skin", 0.1)
    def arms(t, open_, curl, wild=4):
        p = {}
        for i, (A, B, ca, sa) in enumerate(names):
            w = wild * S(t + i * 0.13)
            p[A], p[B] = (-sa * open_ + w, ca * open_ + w, 0), (sa * curl + w * 1.6, -ca * curl + w, 0)
        for s, n in SIDES:
            p["Long" + n], p["Club" + n] = (wild * 0.8 * S(t - 0.1), s * open_ * 0.25, 0), (wild * 1.6 * S(t - 0.25), 0, 0)
        return p
    fins = lambda t, a: {"FinL": (0, 0, a * S(t)), "FinR": (0, 0, -a * S(t))}
    def swim(t):  # åpner armene, klemmer dem sammen og skyter fram
        o = ease(t, (0, 2), (0.45, 30), (0.62, 0), (1, 2))
        push = ease(t, (0, 0), (0.45, 0.09), (0.7, -0.09), (1, 0))
        return {**arms(t, o, o * 1.1, 3), **fins(t * 2, 26), "at": (0, 0.015 * S(t), push), "Mantle": (1.5 * S(t), 0, 0)}
    swimmer(m, 1.3, swim, lambda t: {**arms(t, 14 + 4 * S(t), 18, 7), **fins(t * 3, 20), "at": (0, 0.03 * S(t), 0)},
            lambda k: {**arms(0, 48 * k, -20 * k, 0), "Body": (0, 12 * k, 14 * k), "at": (0, 0, -0.1 * k)},
            lambda k, t: {**arms(t, 34 * k, 40 * k, 6 * (1 - t)), "Body": (0, 0, 150 * k), "at": (y * S(k * 0.42), y * (1 - C(k * 0.42)), 0), **fins(t * 4, 20 * (1 - t))})


def humpback(m):
    skin, back, belly, pale, knob = "#46525c", "#38424b", "#a3acae", "#dcdcd4", "#5d6a73"
    y = 1.2
    m.joint("Head", "Body", (0, y, -1.2)), m.joint("Tail", "Body", (0, y + 0.05, 0.9)), m.joint("Stem", "Tail", (0, y + 0.1, 2.0)), m.joint("Fluke", "Stem", (0, y + 0.14, 2.75)), m.joint("Jaw", "Head", (0, y - 0.25, -1.4))
    m.tube("Body", [(0, y, -1.35, 1.66, 1.62), (0, y - 0.02, -0.7, 1.9, 1.9), (0, y, 0.1, 1.76, 1.72), (0, y + 0.03, 0.9, 1.3, 1.28), (0, y + 0.07, 1.4, 0.95, 0.95)], skin, "skin", 0.3, belly=belly, back=back, bend=("Tail", 2, 0.4, 1.3))
    m.tube("Tail", [(0, y + 0.06, 1.3, 1.02, 1.02), (0, y + 0.1, 2.05, 0.56, 0.6), (0, y + 0.13, 2.45, 0.36, 0.4)], skin, "skin", 0.3, belly=belly, back=back, bend=("Stem", 2, 1.7, 2.3))
    m.tube("Stem", [(0, y + 0.12, 2.35, 0.4, 0.44), (0, y + 0.14, 2.85, 0.24, 0.2)], skin, "skin", 0.3, back=back)
    m.tube("Head", [(0, y + 0.02, -1.2, 1.62, 1.56), (0, y + 0.16, -1.8, 1.4, 1.05), (0, y + 0.16, -2.5, 0.98, 0.62), (0, y + 0.1, -3.0, 0.5, 0.28)], skin, "skin", 0.3, back=back)
    m.tube("Jaw", [(0, y - 0.32, -1.25, 1.6, 1.02), (0, y - 0.3, -1.9, 1.52, 0.84), (0, y - 0.18, -2.55, 1.1, 0.52), (0, y - 0.04, -3.04, 0.52, 0.22)], belly, "skin", 0.3)
    for i in range(-3, 4):  # furene under haken
        m.tube("Jaw", [(i * 0.17, y - 0.845 + abs(i) * 0.035, -1.3, 0.04, 0.03), (i * 0.16, y - 0.73 + abs(i) * 0.03, -1.9, 0.04, 0.03), (i * 0.1, y - 0.45 + abs(i) * 0.02, -2.55, 0.03, 0.03)], "#6f7b81", "skin", 0)
    m.tube("Tail", [(0, y + 0.5, 0.75, 0.2, 0.2), (0, y + 0.68, 1.15, 0.12, 0.26), (0, y + 0.62, 1.42, 0.04, 0.06)], back, "skin", 0.2)
    m.tube("Head", [(0, y + 0.74, -1.5, 0.3, 0.12), (0, y + 0.72, -1.75, 0.2, 0.1)], back, "skin")  # blåsehullet
    for s, n in SIDES:
        for x, z, h in ((0.26, -2.75, 0.33), (0.14, -2.5, 0.43), (0.34, -2.3, 0.49), (0.1, -2.1, 0.56), (0.3, -1.95, 0.62), (0.45, -2.05, 0.5)):
            m.box("Head", (s * x, y + h, z), (0.09, 0.08, 0.09), knob)
        m.box("Head", (s * 0.735, y + 0.0, -1.62), (0.06, 0.09, 0.12), "#e4dfd0"), m.box("Head", (s * 0.77, y, -1.62), (0.02, 0.06, 0.07), "#0d0c0b")
        m.joint("Side" + n, "Body", (s * 0.85, y - 0.35, -0.95)), m.joint("Hand" + n, "Side" + n, (s * 1.6, y - 0.5, -0.6))
        m.tube("Side" + n, [(s * 0.75, y - 0.33, -0.95, 0.52, 0.2), (s * 1.2, y - 0.42, -0.82, 0.6, 0.16), (s * 1.65, y - 0.5, -0.58, 0.52, 0.13)], skin, "skin", 0.25, belly=pale)
        m.tube("Hand" + n, [(s * 1.58, y - 0.49, -0.62, 0.53, 0.13), (s * 2.05, y - 0.56, -0.3, 0.4, 0.1), (s * 2.45, y - 0.6, 0.05, 0.12, 0.05)], skin, "skin", 0.25, belly=pale)
        for i in range(4):
            m.box("Side" + n if i < 2 else "Hand" + n, (s * (1.0 + i * 0.36), y - 0.38 - i * 0.05, -1.13 + i * 0.22 + (i > 2) * 0.05), (0.1, 0.1, 0.1), pale)
        m.tube("Fluke", [(s * 0.05, y + 0.14, 2.8, 0.5, 0.1), (s * 0.5, y + 0.15, 2.92, 0.46, 0.08), (s * 1.0, y + 0.17, 3.12, 0.12, 0.03)], back, "skin", 0.2, belly=pale)
    # halen slår opp og ned, brystfinnene veier imot
    def beat(t, a):
        return {"Body": (0.25 * a * S(t), 0, 0), "Head": (-0.3 * a * S(t), 0, 0), "Tail": (-0.6 * a * S(t - 0.12), 0, 0), "Stem": (-0.9 * a * S(t - 0.24), 0, 0), "Fluke": (-1.5 * a * S(t - 0.4), 0, 0), "at": (0, 0.012 * a * C(t), 0),
                "SideL": (0, 0, -0.6 * a * S(t - 0.1)), "SideR": (0, 0, 0.6 * a * S(t - 0.1)), "HandL": (0, 0, -0.8 * a * S(t - 0.25)), "HandR": (0, 0, 0.8 * a * S(t - 0.25))}
    swimmer(m, 3.6, lambda t: {**beat(t, 16), "Jaw": (-1.5, 0, 0)}, lambda t: {**beat(t, 7), "Jaw": (-2 - 2 * S(t), 0, 0)},
            lambda k: {"Body": (0, 3 * k, 6 * k), "Tail": (-10 * k, 0, 0), "Fluke": (-24 * k, 0, 0), "Jaw": (-10 * k, 0, 0)},
            lambda k, t: {"Body": (0, 0, 165 * k), "at": (y * S(k * 0.458), y * 1.96 * k, 0), "Tail": (12 * k, 0, 0), "Jaw": (-14 * k, 0, 0), "SideL": (0, 0, 20 * k), "SideR": (0, 0, -20 * k)}, slow=1.6)
