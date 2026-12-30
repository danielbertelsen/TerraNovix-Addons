"""The wild animals: boar, wolverine, lynx, musk ox and adder."""
import math

from common import C, S, SIDES, blow, ease, eyes, line, seconds, step

HALF = lambda z: "Chest" if z < 0 else "Body"  # the front of the body bends at the middle of the back


def legs4(m, x, front, back, hip, w, upper, lower, foot, paw=True, kind="fur", thick=1.4):
    """The spine and four legs. `hip` is the height of the belly side of the leg; the joint sits higher, inside the body. The front
    wrist folds forward, the hock back."""
    m.hip = hip
    m.joint("Chest", "Body", (0, hip * 1.5, 0))
    for s, n in SIDES:
        a, b = "Front" + n, "Hind" + n
        wrist, hock = (s * x, hip * 0.5, front - w * 0.05), (s * x, hip * 0.46, back + w * 0.75)
        for j, z, up, mid, bend in ((a, front, "Chest", wrist, -1), (b, back + w * 0.25, "Body", hock, 1)):
            m.joint(j, up, (s * x, hip * 1.25, z)), m.joint(j + "Low", j, mid), m.joint(j + "Foot", j + "Low", (s * x, hip * 0.13, z))
            m.leg(j, (s * x, 0, z - w * 0.5), bend)
        m.tube(a, [(s * x, hip * 1.3, front, w * 1.05, w * thick * 1.15), (s * x, hip * 0.85, front, w * 1.1, w * thick), (s * x, hip * 0.46, front - w * 0.05, w * 0.8, w * 0.9)], upper, kind)
        m.tube(a + "Low", [(s * x, hip * 0.54, front - w * 0.05, w * 0.78, w * 0.85), (s * x, hip * 0.1, front, w * 0.66, w * 0.7)], lower, kind)
        m.tube(b, [(s * x, hip * 1.35, back - w * 0.1, w * 1.1, w * thick * 1.6), (s * x, hip * 0.88, back - w * 0.1, w * 1.15, w * thick * 1.35), (s * x, hip * 0.44, back + w * 0.75, w * 0.75, w * 0.8)], upper, kind)
        m.tube(b + "Low", [(s * x, hip * 0.5, back + w * 0.8, w * 0.72, w * 0.8), (s * x, hip * 0.1, back + w * 0.25, w * 0.64, w * 0.68)], lower, kind)
        for j, z in ((a + "Foot", front), (b + "Foot", back + w * 0.25)):
            if paw:
                m.tube(j, [(s * x, hip * 0.09, z + w * 0.4, w * 0.8, hip * 0.17), (s * x, hip * 0.085, z - w * 0.35, w * 1.05, hip * 0.17), (s * x, hip * 0.05, z - w * 0.85, w * 0.9, hip * 0.1)], foot, kind)
            else:
                for d in (-1, 1):
                    m.tube(j, [(s * x + d * w * 0.2, hip * 0.16, z, w * 0.36, w * 0.7), (s * x + d * w * 0.24, 0.0, z - w * 0.12, w * 0.4, w * 0.95)], foot, "horn", 0.15)


BACK = ("Chest", 2, 0.16, -0.16)  # where the body tube goes over from the hips to the chest


def look(t, far, down):
    """The head of an animal at rest: up and still, a look to each side, then nose to the ground."""
    return (ease(t, (0, 0), (0.14, 3), (0.62, 3), (0.72, -down), (0.88, -down), (1, 0)) + (2 * S(t * 9) if 0.72 < t < 0.88 else 0),
            ease(t, (0, 0), (0.1, 0), (0.17, far), (0.34, far), (0.42, -far * 0.8), (0.58, -far * 0.8), (0.68, 0), (1, 0)), ease(t, (0, 0), (0.17, 4), (0.34, 4), (0.42, -3), (0.58, -3), (0.68, 0), (1, 0)))


def pace(m, speed, period, most):
    """How far a foot goes on the ground and the share of the stride it stands there, for a stride of `period` seconds at `speed`. A short
    leg cannot reach that far: then it stands for less of the time and the animal floats between the steps, as in a trot."""
    stride = speed * period / m.k
    sweep = min(most * m.hip, 0.6 * stride)
    return sweep, max(0.2, sweep / stride)


def clips4(m, speed, chase, side, bite, far=30, down=24, tail=8, spring=1.0, sway=1.0, hop=False):
    """`speed`, `chase`: blocks a second in mobs.json (speed and chase_speed). `hop`: goes in small leaps like a hare. `side`: half the width, for lying down. `spring`: how much the back works in a gallop."""
    h = m.hip
    def idle(t):
        breath = S(t * 3)
        x, y, z = look(t, far, down)
        return {"at": (0.02 * S(t), 0.006 * breath - 0.012, 0), "Body": (0, 0, 0.8 * S(t)), "Chest": (0.9 * breath, y * 0.12, 0), "Head": (x, y, z),
                "Jaw": (-3 * max(0, S(t * 3)), 0, 0), "Tail": (4 * S(t * 2), tail * (S(t * 3) + 0.6 * S(t * 7)), 0), "feet": {}}
    m.clip("Idle", 6.0, idle, 61)

    size = math.sqrt(h * m.k)  # long legs swing slowly
    sweep, duty = pace(m, speed, 0.75 * size, 0.95)
    secs = seconds(m, speed, sweep, duty)
    amble = duty > 0.5  # a big animal puts the feet down one by one, a small one trots
    ph = {"HindL": 0, "FrontL": 0.24, "HindR": 0.5, "FrontR": 0.74} if amble else {"HindL": 0, "FrontR": 0.05, "HindR": 0.5, "FrontL": 0.55}
    def walk(t):
        dip = C(2 * (t - 0.3))
        return {"at": (0, -h * 0.05 - h * 0.025 * dip, 0), "Body": (0.8 * C(2 * t), 1.5 * S(t), 1.6 * sway * C(t - 0.3)), "Chest": (1.2 * C(2 * (t - 0.4)), -3 * S(t), -2.6 * sway * C(t - 0.3)),
                "Head": (-3 * C(2 * (t - 0.36)) - 2, 2 * S(t), 0.9 * sway * C(t - 0.3)), "Tail": (3 * dip, tail * S(t - 0.1), 0), "feet": {n: step(t - p, sweep, duty, h * 0.2) for n, p in ph.items()}}

    gallop = {"HindL": 0, "HindR": 0.02, "FrontL": 0.46, "FrontR": 0.54} if hop else {"HindL": 0, "HindR": 0.1, "FrontL": 0.42, "FrontR": 0.54}
    def run(t, sweep2, duty2):
        pitch, bow = 5 * spring * C(t - 0.2), 9 * spring * C(t - 0.4)
        return {"at": (0, -h * 0.05 + h * 0.13 * spring * C(t - 0.92), 0), "Body": (pitch, 0, 1.5 * S(t)), "Chest": (bow, 0, -1.5 * S(t)), "Head": (-0.8 * (pitch + bow) - 4, 0, 0),
                "Jaw": (-6 - 4 * C(t), 0, 0), "Tail": (18 - 8 * C(t - 0.3), tail * 0.5 * S(t), 0), "feet": {n: step(t - p, sweep2, duty2, h * 0.36, 40) for n, p in gallop.items()}}
    fast = pace(m, chase, 0.21 + 0.36 * size, 1.25)
    m.clip("Run", seconds(m, speed, *fast), lambda t: run(t, *fast), 25)
    if hop:
        slow = pace(m, speed, 0.24 + 0.4 * size, 1.1)
        m.clip("Walk", seconds(m, speed, *slow), lambda t: run(t, *slow), 25)
    else:
        m.clip("Walk", secs, walk, 25)
    m.clip("Attack", 0.5, blow(bite), 17)
    def hit(t):
        k = ease(t, (0, 0), (0.25, 1), (1, 0))
        return {"at": (0.03 * k, -h * 0.1 * k, 0.1 * k), "Body": (-3 * k, 4 * k, 6 * k), "Chest": (-5 * k, 8 * k, 4 * k), "Head": (22 * k, 24 * k, -8 * k), "Jaw": (-22 * k, 0, 0), "Tail": (-14 * k, 20 * k, 0), "feet": {}}
    m.clip("Hit", 0.4, hit)
    def death(t):  # the front gives way, then over on its side and a last kick
        down, k = ease(t, (0, 0), (0.3, 1), (1, 1)), ease(t, (0, 0), (0.18, 0.02), (0.62, 1.05), (0.72, 0.97), (0.8, 1), (1, 1))
        kick = 7 * S(t * 5) * max(0, 1 - t) * (t > 0.55)
        p = {"Body": (-6 * down * (1 - k), 0, 88 * k), "at": (0, side * k - h * 0.25 * down * (1 - k), 0), "Chest": (-10 * down * (1 - k), 0, 0), "Head": (-14 * down, 16 * k, 0), "Jaw": (-14 * k, 0, 0), "Tail": (-24 * k, 0, 0)}
        for n, a in (("FrontL", 26), ("FrontR", 8), ("HindL", -20), ("HindR", -4)):
            fold = -46 * down * (1 - k) - 28 * k if "Front" in n else 16 * k
            p[n], p[n + "Low"], p[n + "Foot"] = (a * k + 24 * down * (1 - k) * ("Front" in n) + kick, 0, 0), (fold, 0, 0), (-18 * k, 0, 0)
        return p
    m.clip("Death", 1.1, death, 31)


def snap(m, reach=0.3, up=0.05):
    """A bite: back on the haunches, then forward over the front feet with the jaws."""
    def f(t):
        k = lambda a, b: ease(t, (0, 0), (0.4, a), (0.58, b), (0.7, b), (1, 0))
        return {"at": (0, k(-m.hip * 0.18, up), k(reach * 0.4, -reach)), "Body": (k(6, -4), 0, 0), "Chest": (k(8, -8), k(-4, 4), 0), "Head": (k(20, -6), 0, k(0, 14)),
                "Jaw": (ease(t, (0, 0), (0.45, -42), (0.56, -34), (0.64, 0), (1, 0)), 0, 0), "Tail": (k(-10, 24), 0, 0),
                "feet": {"FrontL": (k(0, -reach * 0.7), 0.1 * S(line(t, (0, 0), (0.3, 0), (0.58, 0.5), (1, 0.5))), 0), "FrontR": (0, 0, 0)}}
    return f


def boar(m):
    dark, mid, light, snout = "#3a2c22", "#5c4838", "#7c6650", "#96685c"
    legs4(m, 0.17, -0.3, 0.34, 0.42, 0.14, mid, dark, "#17120f", paw=False)
    m.tube("Body", [(0, 0.6, 0.62, 0.24, 0.3), (0, 0.63, 0.46, 0.44, 0.48), (0, 0.63, 0.12, 0.52, 0.52), (0, 0.69, -0.2, 0.56, 0.64), (0, 0.7, -0.42, 0.46, 0.56)], mid, belly=light, back=dark, bend=BACK)
    for i in range(9):
        z = -0.5 + i * 0.115
        y = 0.96 - max(0, i - 2) * 0.016
        m.spike(HALF(z), (0, y, z), (0, y + 0.17 - i * 0.008, z + 0.1), 0.11, 0.13, "#241a14")
    m.joint("Head", "Chest", (0, 0.72, -0.46)), m.joint("Jaw", "Head", (0, 0.52, -0.62)), m.joint("Tail", "Body", (0, 0.72, 0.6))
    m.tube("Head", [(0, 0.74, -0.38, 0.4, 0.46), (0, 0.7, -0.6, 0.36, 0.38), (0, 0.6, -0.8, 0.22, 0.24), (0, 0.53, -1.0, 0.17, 0.17)], mid, belly=light, back=dark)
    m.tube("Head", [(0, 0.53, -0.99, 0.2, 0.19), (0, 0.525, -1.06, 0.21, 0.2)], snout, "skin")
    m.tube("Jaw", [(0, 0.5, -0.6, 0.22, 0.12), (0, 0.44, -0.92, 0.12, 0.07)], light)
    for s, n in SIDES:
        m.box("Head", (s * 0.05, 0.53, -1.063), (0.045, 0.06, 0.01), "#2c1814")
        m.tube("Head", [(s * 0.09, 0.47, -0.88, 0.055, 0.06), (s * 0.17, 0.5, -0.95, 0.045, 0.05), (s * 0.19, 0.62, -0.95, 0.012, 0.012)], "#efe6cc", "horn", 0.1)
        m.tube("Head", [(s * 0.14, 0.84, -0.5, 0.12, 0.06), (s * 0.19, 0.96, -0.5, 0.1, 0.05), (s * 0.24, 1.05, -0.56, 0.02, 0.02)], dark)
    eyes(m, 0.155, 0.75, -0.69, 0.045, "#b8451f")
    m.tube("Tail", [(0, 0.72, 0.6, 0.05, 0.05), (0, 0.55, 0.7, 0.035, 0.035)], dark), m.spike("Tail", (0, 0.57, 0.69), (0, 0.4, 0.71), 0.08, 0.08, "#241a14")
    def gore(t):  # the snout down and forward, then the tusks up
        k = lambda a, b: ease(t, (0, 0), (0.4, a), (0.58, b), (0.7, b), (1, 0))
        return {"at": (0, k(-0.07, 0.03), k(0.08, -0.3)), "Body": (k(-2, 3), 0, 0), "Chest": (k(-8, 7), 0, 0), "Head": (k(-24, 34), k(-8, 10), k(0, -12)), "Jaw": (k(0, -12), 0, 0), "Tail": (k(0, 40), 0, 0),
                "feet": {"FrontR": (k(0, -0.2), 0.08 * S(line(t, (0, 0), (0.3, 0), (0.58, 0.5), (1, 0.5))), 0)}}
    clips4(m, 1.6, 4.6, 0.27, gore, 18, 26, 10, 0.8)


def wolverine(m):
    dark, mid, band, face = "#2c211a", "#4a3626", "#b98f56", "#8d7355"
    legs4(m, 0.17, -0.28, 0.3, 0.32, 0.14, dark, dark, "#1b1410")
    m.tube("Body", [(0, 0.42, 0.52, 0.24, 0.24), (0, 0.48, 0.36, 0.42, 0.36), (0, 0.52, 0.08, 0.44, 0.38), (0, 0.48, -0.22, 0.4, 0.36), (0, 0.47, -0.4, 0.32, 0.32)], dark, belly="#1d1612", back=mid, bend=BACK)
    for s, n in SIDES:
        m.tube("Body", [(s * 0.185, 0.5, -0.3, 0.05, 0.1), (s * 0.215, 0.5, -0.02, 0.06, 0.12), (s * 0.2, 0.52, 0.28, 0.06, 0.15), (s * 0.12, 0.5, 0.5, 0.05, 0.1)], band, bend=BACK)
        for i in range(5):
            z = -0.12 + i * 0.13
            m.spike(HALF(z), (s * 0.18, 0.4, z), (s * 0.23, 0.22, z + 0.06), 0.06, 0.13, dark)
    m.joint("Head", "Chest", (0, 0.5, -0.4)), m.joint("Jaw", "Head", (0, 0.45, -0.52)), m.joint("Tail", "Body", (0, 0.5, 0.5))
    m.tube("Head", [(0, 0.5, -0.32, 0.3, 0.3), (0, 0.54, -0.5, 0.31, 0.27), (0, 0.52, -0.62, 0.22, 0.2), (0, 0.48, -0.76, 0.13, 0.12)], mid, belly=face, back=dark)
    m.tube("Head", [(0, 0.63, -0.56, 0.26, 0.08), (0, 0.605, -0.61, 0.2, 0.06)], band)
    m.box("Head", (0, 0.515, -0.765), (0.075, 0.05, 0.04), "#0e0b0a")
    m.tube("Jaw", [(0, 0.43, -0.5, 0.16, 0.07), (0, 0.42, -0.72, 0.09, 0.045)], face)
    for s, n in SIDES:
        m.spike("Head", (s * 0.045, 0.45, -0.73), (s * 0.045, 0.38, -0.74), 0.025, 0.025, "#f0ead8", "horn")
        m.tube("Head", [(s * 0.13, 0.64, -0.44, 0.1, 0.05), (s * 0.15, 0.72, -0.44, 0.07, 0.04)], dark)
        m.tube("Head", [(s * 0.13, 0.64, -0.467, 0.05, 0.02), (s * 0.145, 0.69, -0.462, 0.03, 0.015)], band)
        for j, z in (("Front" + n + "Foot", -0.42), ("Hind" + n + "Foot", 0.2)):
            for x in (-0.045, 0, 0.045):
                m.spike(j, (s * 0.17 + x, 0.035, z + 0.02), (s * 0.17 + x, 0.0, z - 0.07), 0.028, 0.03, "#e6dcc0", "horn")
    eyes(m, 0.085, 0.555, -0.6, 0.036, "#d9962c")
    m.tube("Tail", [(0, 0.5, 0.48, 0.12, 0.12), (0, 0.44, 0.64, 0.2, 0.2), (0, 0.34, 0.8, 0.17, 0.17), (0, 0.24, 0.92, 0.04, 0.04)], dark, back=mid)
    clips4(m, 1.7, 4.4, 0.22, snap(m, 0.26), 34, 18, 8, 1.2, 2.2)


def lynx(m):
    fur, back, belly, spot = "#b98f62", "#94704a", "#ebe0cb", "#4c3626"
    legs4(m, 0.13, -0.3, 0.32, 0.56, 0.11, fur, fur, belly)
    m.tube("Body", [(0, 0.72, 0.5, 0.2, 0.24), (0, 0.76, 0.36, 0.34, 0.38), (0, 0.72, 0.05, 0.33, 0.34), (0, 0.73, -0.22, 0.34, 0.38), (0, 0.78, -0.4, 0.26, 0.32)], fur, belly=belly, back=back, bend=BACK)
    for s, n in SIDES:
        for x, y, z in ((0.168, 0.8, 0.3), (0.17, 0.7, 0.18), (0.166, 0.8, 0.08), (0.168, 0.7, -0.04), (0.17, 0.82, -0.14), (0.172, 0.72, -0.24), (0.172, 0.68, 0.36)):
            m.box(HALF(z), (s * x, y, z), (0.012, 0.05, 0.065), spot, "fur")
    m.joint("Head", "Chest", (0, 0.86, -0.42)), m.joint("Jaw", "Head", (0, 0.83, -0.56)), m.joint("Tail", "Body", (0, 0.8, 0.5))
    m.tube("Head", [(0, 0.82, -0.34, 0.25, 0.28), (0, 0.93, -0.46, 0.29, 0.29), (0, 0.94, -0.58, 0.26, 0.24), (0, 0.9, -0.68, 0.14, 0.13)], fur, belly=belly, back=back)
    m.tube("Head", [(0, 0.885, -0.62, 0.17, 0.09), (0, 0.88, -0.71, 0.12, 0.07)], belly)
    m.box("Head", (0, 0.925, -0.705), (0.06, 0.035, 0.03), "#7a4038")
    m.tube("Jaw", [(0, 0.835, -0.56, 0.14, 0.05), (0, 0.835, -0.69, 0.08, 0.035)], belly)
    for s, n in SIDES:
        m.spike("Head", (s * 0.12, 0.88, -0.5), (s * 0.2, 0.7, -0.49), 0.09, 0.14, belly)
        m.spike("Head", (s * 0.13, 0.84, -0.44), (s * 0.17, 0.66, -0.42), 0.07, 0.1, fur)
        m.tube("Head", [(s * 0.095, 1.03, -0.47, 0.13, 0.06), (s * 0.125, 1.14, -0.47, 0.05, 0.04)], back)
        m.spike("Head", (s * 0.124, 1.12, -0.47), (s * 0.14, 1.23, -0.46), 0.035, 0.028, "#15100d")
        m.box("Head", (s * 0.135, 0.965, -0.56), (0.03, 0.02, 0.1), spot, "fur")
    eyes(m, 0.075, 0.975, -0.635, 0.045, "#dcb52a", tall=0.9)
    m.tube("Tail", [(0, 0.82, 0.48, 0.09, 0.09), (0, 0.8, 0.6, 0.11, 0.11)], fur), m.tube("Tail", [(0, 0.8, 0.6, 0.11, 0.11), (0, 0.8, 0.69, 0.07, 0.07)], "#15100d")
    def pounce(t):  # up on the hind legs with both paws out
        k = lambda a, b: ease(t, (0, 0), (0.4, a), (0.58, b), (0.7, b), (1, 0))
        return {"at": (0, k(-0.13, 0.02), k(0.12, -0.34)), "Body": (k(-3, 16), 0, 0), "Chest": (k(6, 4), 0, 0), "Head": (k(8, -22), 0, 0), "Jaw": (k(-10, -38), 0, 0), "Tail": (k(20, -20), k(16, -16), 0),
                "feet": {"FrontL": (k(0, -0.42), k(0, 0.62), k(0, 40)), "FrontR": (k(0, -0.3), k(0, 0.48), k(0, 40))}}
    clips4(m, 1.8, 5.4, 0.17, pounce, 42, 14, 14, 1.4, 1.4)


def muskox(m):
    wool, long, saddle, face, horn = "#5a4131", "#3f2c20", "#b8a681", "#33251d", "#d9ccae"
    legs4(m, 0.24, -0.48, 0.52, 0.6, 0.2, long, "#c9bda2", "#191411", paw=False)
    m.tube("Body", [(0, 0.98, 0.92, 0.42, 0.5), (0, 1.02, 0.7, 0.8, 0.84), (0, 1.04, 0.2, 0.9, 0.86), (0, 1.16, -0.35, 0.96, 1.02), (0, 1.12, -0.72, 0.7, 0.82)], wool, back=wool, bend=BACK)
    m.tube("Body", [(0, 1.49, 0.5, 0.5, 0.05), (0, 1.52, 0.2, 0.62, 0.08), (0, 1.6, -0.06, 0.44, 0.06)], saddle, bend=BACK)
    m.tube("Body", [(0, 1.56, 0.0, 0.4, 0.14), (0, 1.66, -0.34, 0.56, 0.2), (0, 1.56, -0.66, 0.4, 0.14)], wool, bend=BACK)
    for s, n in SIDES:
        for i in range(8):
            z = -0.68 + i * 0.2
            m.spike(HALF(z), (s * 0.4, 0.95 + 0.1 * (i % 2), z), (s * (0.44 + 0.03 * (i % 2)), 0.26 + 0.07 * (i % 3), z + 0.05), 0.16, 0.27, long if i % 2 else "#4a3526")
    for x in (-0.24, 0, 0.24):
        m.spike("Body", (x, 0.9, 0.84), (x, 0.3, 0.92), 0.24, 0.14, long), m.spike("Chest", (x, 0.86, -0.72), (x, 0.3, -0.74), 0.24, 0.14, long)
    m.joint("Head", "Chest", (0, 1.14, -0.74)), m.joint("Tail", "Body", (0, 1.1, 0.9))
    m.tube("Head", [(0, 1.18, -0.62, 0.52, 0.6), (0, 1.12, -0.86, 0.46, 0.5), (0, 0.94, -1.04, 0.32, 0.34), (0, 0.8, -1.18, 0.26, 0.24)], face)
    m.tube("Head", [(0, 0.8, -1.16, 0.27, 0.22), (0, 0.76, -1.23, 0.22, 0.16)], "#a89b88", "skin")
    m.tube("Head", [(-0.27, 1.38, -0.88, 0.24, 0.12), (0, 1.41, -0.9, 0.26, 0.16), (0.27, 1.38, -0.88, 0.24, 0.12)], horn, "horn")
    m.spike("Head", (0, 0.86, -0.82), (0, 0.5, -0.86), 0.26, 0.24, long)
    for s, n in SIDES:
        m.tube("Head", [(s * 0.24, 1.39, -0.88, 0.2, 0.15), (s * 0.36, 1.22, -0.9, 0.17, 0.15), (s * 0.41, 1.0, -0.98, 0.12, 0.12), (s * 0.47, 0.96, -1.14, 0.09, 0.09), (s * 0.52, 1.1, -1.24, 0.02, 0.02)], horn, "horn", 0.2)
        m.box("Head", (s * 0.055, 0.8, -1.215), (0.05, 0.05, 0.03), "#241a16")
    eyes(m, 0.19, 1.1, -0.99, 0.055, "#5a3318")
    m.spike("Tail", (0, 1.12, 0.88), (0, 0.6, 1.0), 0.22, 0.16, long)
    def charge(t):  # the horns down, then the whole weight behind them
        k = lambda a, b: ease(t, (0, 0), (0.4, a), (0.58, b), (0.7, b), (1, 0))
        return {"at": (0, k(-0.05, -0.02), k(0.16, -0.42)), "Body": (k(2, -3), 0, 0), "Chest": (k(-4, -4), 0, 0), "Head": (k(-34, 10), 0, k(0, 7)), "Tail": (k(0, 20), 0, 0),
                "feet": {"FrontL": (k(0, -0.3), 0.1 * S(line(t, (0, 0), (0.3, 0), (0.58, 0.5), (1, 0.5))), 0), "HindR": (k(0, -0.16), 0, k(0, -10))}}
    clips4(m, 1.2, 4.8, 0.46, charge, 14, 16, 5, 0.6, 1.2)


def viper(m):
    skin, zig, belly = "#8b8069", "#1f1b16", "#5b5347"
    n, step = 9, 0.1
    y = 0.05
    x = lambda i: 0.075 * math.sin(i * 1.15)
    w = lambda i: 0.105 - max(0, i - 4) * 0.015
    parent = "Body"
    for i in range(n):
        j = "Seg%d" % i
        z = -0.28 + i * step
        m.joint(j, parent, (x(i), y, z))
        m.tube(j, [(x(i), w(i) / 2, z, w(i), w(i) * 0.85), (x(i + 1), w(i + 1) / 2, z + step, max(w(i + 1), 0.012), max(w(i + 1) * 0.85, 0.012))], skin, "scale", belly=belly)
        a, b = (x(i) + 0.018, w(i) * 0.9 + 0.006, z), (x(i) * 0.5 + x(i + 1) * 0.5 - 0.022, w(i) * 0.9 + 0.006, z + step * 0.5)
        m.tube(j, [(*a, 0.04, 0.012), (*b, 0.04, 0.012), (x(i + 1) + 0.018, max(w(i + 1), 0.01) * 0.9 + 0.006, z + step, 0.035, 0.012)], zig, "scale", 0)
        parent = j
    m.joint("Neck", "Body", (0, 0.06, -0.26)), m.joint("Head", "Neck", (0, 0.24, -0.36)), m.joint("Jaw", "Head", (0, 0.235, -0.37))
    m.tube("Neck", [(0.0, 0.05, -0.24, 0.1, 0.09), (0, 0.1, -0.33, 0.085, 0.085), (0, 0.2, -0.34, 0.07, 0.07), (0, 0.25, -0.37, 0.07, 0.06)], skin, "scale")
    m.tube("Head", [(0, 0.25, -0.33, 0.07, 0.05), (0, 0.265, -0.39, 0.125, 0.06), (0, 0.26, -0.46, 0.095, 0.05), (0, 0.255, -0.51, 0.05, 0.03)], skin, "scale")
    m.tube("Head", [(-0.03, 0.296, -0.37, 0.02, 0.008), (0, 0.292, -0.43, 0.024, 0.008)], zig, "scale", 0), m.tube("Head", [(0.03, 0.296, -0.37, 0.02, 0.008), (0, 0.292, -0.43, 0.024, 0.008)], zig, "scale", 0)
    m.tube("Jaw", [(0, 0.228, -0.36, 0.09, 0.02), (0, 0.23, -0.49, 0.05, 0.015)], belly, "scale", 0.1)
    m.box("Jaw", (0, 0.24, -0.53), (0.012, 0.006, 0.09), "#b52a1c")
    for s, _ in SIDES:
        m.box("Jaw", (s * 0.012, 0.24, -0.585), (0.008, 0.006, 0.04), "#b52a1c")
        m.spike("Head", (s * 0.022, 0.245, -0.48), (s * 0.022, 0.215, -0.475), 0.01, 0.012, "#f4eedd", "horn")
    eyes(m, 0.052, 0.272, -0.435, 0.022, "#c8401e")
    wave = lambda t, a: {"Seg%d" % i: (0, a * S(t - i * 0.14), 0) for i in range(n)}
    m.clip("Idle", 3.0, lambda t: {**wave(t, 3), "Neck": (4 * S(t), 6 * S(t), 0), "Head": (-3 * S(t), 5 * S(t), 0)})
    slide = 0.1 / 0.14 / 0.8  # the bends lie still on the ground while the body goes through them
    m.clip("Walk", slide, lambda t: {**wave(t, 17), "Neck": (0, 9 * C(t), 0), "Head": (0, -9 * C(t), 0)}, 21)
    m.clip("Run", slide, lambda t: {**wave(t, 23), "Neck": (-14, 9 * C(t), 0), "Head": (14, -9 * C(t), 0)}, 21)
    m.clip("Attack", 0.5, blow(lambda t: {"Neck": (ease(t, (0, 0), (0.35, 26), (0.55, -48), (1, 0)), 0, 0), "Head": (ease(t, (0, 0), (0.35, -8), (0.55, 44), (1, 0)), 0, 0),
                                    "Jaw": (ease(t, (0, 0), (0.35, -30), (0.5, -45), (0.6, 0), (1, 0)), 0, 0), "at": (0, 0, ease(t, (0, 0), (0.35, 0.05), (0.55, -0.16), (1, 0)))}))
    m.clip("Hit", 0.35, lambda t: {**{"Seg%d" % i: (0, (12 if i % 2 else -12) * S(t / 2), 0) for i in range(n)}, "Neck": (24 * S(t / 2), 0, 0)})
    m.clip("Death", 0.8, lambda t: {**{"Seg%d" % i: (0, (26 if i % 3 else -30) * ease(t, (0, 0), (0.7, 1), (1, 1)), 0) for i in range(1, n)}, "Neck": (-42 * ease(t, (0, 0), (0.6, 1), (1, 1)), 0, 0),
                                   "Head": (34 * ease(t, (0, 0), (0.6, 1), (1, 1)), 0, 0), "Jaw": (-30 * ease(t, (0, 0), (0.6, 1), (1, 1)), 0, 0)})
