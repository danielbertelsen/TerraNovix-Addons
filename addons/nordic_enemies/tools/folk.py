"""The ones on two legs: the trolls, the draug, the werewolf, the haugbonde (barrow) and the nøkk."""
import math

from common import C, S, SIDES, blow, ease, eyes, line, seconds, step


def biped(m, hip, hx, knee, ankle, ball, shoulder, sx, elbow, chest, neck):
    """Joints for something on two legs: (y, z) for hip, knee, ankle, shoulder, elbow, chest and neck. `ball`: z where the foot treads."""
    m.hip = hip[0]
    m.joint("Chest", "Body", (0, *chest)), m.joint("Head", "Chest", (0, *neck)), m.joint("Jaw", "Head", (0, neck[0], neck[1] - 0.05))
    for s, n in SIDES:
        leg, arm = "Leg" + n, "Arm" + n
        m.joint(leg, "Body", (s * hx, *hip)), m.joint(leg + "Low", leg, (s * hx, *knee)), m.joint(leg + "Foot", leg + "Low", (s * hx, *ankle))
        m.leg(leg, (s * hx, 0, ball), -1)
        m.joint(arm, "Chest", (s * sx, *shoulder)), m.joint(arm + "Low", arm, (s * (sx + 0.05), *elbow))


def clips2(m, speed, attack, arms=20, lean=5, sway=1.0, down=0.05, sweep=0.62, reach=None, fall=0.2, far=30, heavy=0.0, sword=False):
    """`speed`: blocks a second in mobs.json. `lean`: how far it stoops. `down`: how bent the knees are. `reach`: the arms held out when it
    runs. `fall`: half the depth of the body, for lying on the back. `heavy`: how much each step shakes it."""
    h = m.hip
    def arm(p, n, swing, out, bend):
        s = -1 if n == "L" else 1
        if sword and n == "R":
            swing, bend = swing * 0.3, bend + 14
        p["Arm" + n], p["Arm" + n + "Low"] = (swing, 0, s * out), (bend, 0, 0)

    def idle(t):
        breath, over = S(t * 3), ease(t, (0, 0), (0.08, 1), (0.42, 1), (0.54, -1), (0.9, -1), (1, 0))  # the weight on one leg, then the other
        turn = ease(t, (0, 0), (0.12, 0), (0.2, far), (0.38, far), (0.5, -far * 0.8), (0.72, -far * 0.8), (0.82, 0), (1, 0))
        p = {"at": (0.035 * sway * over, -h * down * 0.6 + 0.008 * breath, 0), "Body": (0, 0, -1.2 * over), "Chest": (1.8 * breath - lean * 0.3, turn * 0.2, 2.2 * over),
             "Head": (-1.5 * breath + 3 * S(t * 2), turn * 0.8, -1.5 * over), "Jaw": (-3 - 3 * breath, 0, 0), "Tail": (5 * S(t * 2), 16 * S(t * 3), 0), "Cloak": (-1 + 1.5 * S(t * 2), 0, 1.5 * S(t * 3)), "feet": {}}
        arm(p, "L", 2.5 * S(t * 3 - 0.1), 3 + 2 * breath, 7 + 3 * S(t * 3 - 0.2)), arm(p, "R", 2.5 * S(t * 3 - 0.16), 3 + 2 * breath, 7 + 3 * S(t * 3 - 0.26))
        return p
    m.clip("Idle", 6.0, idle, 61)

    def gait(sweep, duty, lift, k, roll):
        def f(t):
            up = C(2 * (t - duty / 2))  # highest over the standing leg
            thud = heavy * k * math.exp(-9 * (t * 2 % 1)) * min(1, (t * 2 % 1) * 12)
            stand = C(t - duty / 2)  # 1 over the left foot, -1 over the right
            p = {"at": (-0.045 * sway * stand, -h * (down * (1 + 0.6 * (k - 1)) + 0.02 * k) + h * 0.022 * k * up - 0.03 * thud, 0), "Body": (-lean * 0.25 * k, -5 * k * C(t), 2.2 * sway * stand),
                 "Chest": (-lean * 0.75 * k - 1.5 * up - 4 * thud, 10 * k * C(t), -3.4 * sway * stand), "Head": (lean * 0.85 * k + 1.5 * C(2 * (t - duty / 2 - 0.08)) - 5 * thud, -5 * k * C(t), 1.2 * sway * stand),
                 "Jaw": (-5 * k - 3 * up, 0, 0), "Tail": (8 * k + 5 * up, 18 * S(t - 0.1), 0), "Cloak": (-9 * k + 4 * C(2 * (t - 0.1)), 0, 3 * S(t)), "feet": {"LegL": step(t, sweep * h, duty, lift * h, roll), "LegR": step(t - 0.5, sweep * h, duty, lift * h, roll)}}
            for n, s in (("L", -1), ("R", 1)):
                c = s * C(t - 0.04)  # the arm goes with the other leg
                if reach and k > 1:
                    arm(p, n, reach + 7 * c, 4, 12 + 6 * s * C(t - 0.1))
                else:
                    arm(p, n, arms * k * c, 5 + 2 * k, 8 + arms * 0.55 * k * (1 + s * C(t - 0.12)))
            return p
        return f
    m.clip("Walk", seconds(m, speed, sweep * h, 0.62), gait(sweep, 0.62, 0.11, 1, 30), 25)
    m.clip("Run", seconds(m, speed, sweep * 1.35 * h, 0.4), gait(sweep * 1.35, 0.4, 0.26, 1.7, 48), 25)
    m.clip("Attack", 0.5, blow(attack), 17)

    def hit(t):
        k = ease(t, (0, 0), (0.25, 1), (1, 0))
        p = {"at": (0, -h * 0.05 * k, 0.12 * k), "Body": (3 * k, 0, 0), "Chest": (15 * k, -14 * k, 0), "Head": (10 * k, 22 * k, 0), "Jaw": (-22 * k, 0, 0), "Cloak": (-14 * k, 0, 0), "feet": {"LegR": (0.16 * k, 0.05 * S(t / 2), 0)}}
        arm(p, "L", 26 * k, 16 * k, 34 * k), arm(p, "R", 14 * k, 20 * k, 20 * k)
        return p
    m.clip("Hit", 0.4, hit)

    def death(t):  # the knees give, then over on the back
        sag, k = ease(t, (0, 0), (0.32, 1), (1, 1)), ease(t, (0, 0), (0.22, 0.03), (0.66, 1.04), (0.76, 0.97), (0.84, 1), (1, 1))
        soft = sag * (1 - k)
        p = {"Body": (87 * k, 0, 0), "at": (0, fall * k - h * 0.2 * soft, 0), "Chest": (-16 * soft, 0, 6 * k), "Head": (-20 * soft + 8 * k, 30 * k, 0), "Jaw": (-20 * k, 0, 0), "Tail": (-70 * k, 0, 0), "Cloak": (-12 * k, 0, 0)}
        for n, a, b in (("L", 30, -46), ("R", 10, -18)):
            p["Leg" + n], p["Leg" + n + "Low"], p["Leg" + n + "Foot"] = (a * k + 38 * soft, 0, 0), (b * k - 74 * soft, 0, 0), (-14 * k + 36 * soft, 0, 0)
        arm(p, "L", 60 * S(k / 2) + 10 * k, 52 * k, 24 * k), arm(p, "R", 80 * S(k / 2), 34 * k, 40 * k)
        return p
    m.clip("Death", 1.2, death, 31)


def keys(t, wind, strike):
    """From rest to the wind-up, the strike, a moment there, and back."""
    return ease(t, (0, 0), (0.4, wind), (0.58, strike), (0.72, strike * 0.9), (1, 0))


def lunge(t, far, side="LegL"):
    """That foot steps out with the blow."""
    return {side: (keys(t, 0.03, -far), 0.12 * S(line(t, (0, 0), (0.3, 0), (0.58, 0.5), (1, 0.5))), 0)}


def slam(t):
    k = lambda a, b: keys(t, a, b)
    return {"at": (0, k(0.03, -0.12), k(0.06, -0.14)), "Body": (k(3, -4), 0, 0), "Chest": (k(18, -22), 0, 0), "Head": (k(-6, 14), 0, 0), "Jaw": (k(-30, -14), 0, 0), "Tail": (k(-14, 24), 0, 0),
            "ArmL": (k(158, 40), 0, k(12, -4)), "ArmR": (k(158, 40), 0, k(-12, 4)), "ArmLLow": (k(38, 6), 0, 0), "ArmRLow": (k(38, 6), 0, 0), "feet": lunge(t, 0.2)}


def troll(m, stone):
    if stone:
        skin, dark, moss, hair, nose, kind, eye = "#8d918f", "#666b6e", "#8b9560", "#d8d6cc", "#a39c97", "stone", "#8fe0ff"
    else:
        skin, dark, moss, hair, nose, kind, eye = "#7c8a5c", "#59663f", "#4d8228", "#3d2c1b", "#98895c", "skin", "#ffc21f"
    biped(m, (0.92, 0.06), 0.27, (0.45, -0.02), (0.13, 0.06), -0.2, (1.72, -0.12), 0.56, (1.16, -0.08), (1.0, 0.08), (1.78, -0.36))
    for s, n in SIDES:
        L, A = "Leg" + n, "Arm" + n
        m.tube(L, [(s * 0.23, 1.0, 0.06, 0.4, 0.44), (s * 0.27, 0.72, 0.02, 0.4, 0.44), (s * 0.27, 0.42, 0.0, 0.3, 0.32)], skin, kind)
        m.tube(L + "Low", [(s * 0.27, 0.48, 0.0, 0.32, 0.34), (s * 0.28, 0.28, 0.06, 0.33, 0.36), (s * 0.28, 0.08, 0.06, 0.26, 0.28)], skin, kind)
        m.tube(L + "Foot", [(s * 0.28, 0.09, 0.2, 0.26, 0.17), (s * 0.29, 0.1, -0.08, 0.38, 0.2), (s * 0.3, 0.06, -0.3, 0.42, 0.12)], dark, kind)
        m.tube(A, [(s * 0.44, 1.8, -0.04, 0.34, 0.4), (s * 0.6, 1.74, -0.1, 0.42, 0.44), (s * 0.66, 1.45, -0.12, 0.32, 0.34), (s * 0.68, 1.14, -0.08, 0.25, 0.27)], skin, kind)
        m.tube(A + "Low", [(s * 0.68, 1.2, -0.08, 0.27, 0.29), (s * 0.71, 0.9, -0.16, 0.36, 0.4), (s * 0.71, 0.56, -0.24, 0.26, 0.28)], skin, kind)
        m.tube(A + "Low", [(s * 0.71, 0.6, -0.23, 0.26, 0.3), (s * 0.71, 0.44, -0.28, 0.34, 0.4), (s * 0.7, 0.3, -0.32, 0.3, 0.34)], dark, kind)
        for x in (-0.11, 0, 0.11):
            m.tube(A + "Low", [(s * 0.7 + x, 0.34, -0.4, 0.1, 0.12), (s * 0.7 + x, 0.2, -0.42, 0.09, 0.1), (s * 0.7 + x, 0.1, -0.34, 0.05, 0.06)], dark, kind)
            m.spike(L + "Foot", (s * 0.3 + x, 0.05, -0.3), (s * 0.3 + x * 1.1, 0.02, -0.42), 0.08, 0.08, "#2b241b", "horn")
        m.tube(A + "Low", [(s * 0.58, 0.44, -0.36, 0.09, 0.1), (s * 0.55, 0.3, -0.46, 0.06, 0.07)], dark, kind)
    m.tube("Body", [(0, 0.86, 0.06, 0.74, 0.52), (0, 1.1, 0.02, 0.94, 0.7), (0, 1.3, 0.0, 0.92, 0.7)], skin, kind, bend=("Chest", 1, 0.95, 1.25))
    m.tube("Body", [(0, 0.98, 0.04, 0.92, 0.7), (0, 0.86, 0.05, 0.9, 0.66), (0, 0.66, 0.06, 0.84, 0.6)], "#5b4229", "fur", 0.22)
    for i in range(7):
        x = -0.36 + i * 0.12
        for z in (-0.26, 0.36):
            m.spike("Body", (x, 0.74, z), (x * 1.08, 0.5 + 0.05 * (i % 3), z * 1.1), 0.15, 0.09, "#4a3521")
    m.tube("Body", [(0, 1.02, 0.03, 0.96, 0.74), (0, 0.95, 0.03, 0.96, 0.74)], "#2f2115", "cloth", 0.22)
    m.box("Body", (0, 0.98, -0.35), (0.16, 0.14, 0.05), "#b49a62", "horn")
    m.tube("Chest", [(0, 1.16, 0.03, 0.9, 0.7), (0, 1.5, 0.02, 1.02, 0.78), (0, 1.8, 0.06, 0.98, 0.72), (0, 2.04, 0.08, 0.62, 0.48)], skin, kind, back=moss)
    # the head: low between the shoulders, a heavy brow and the nose
    m.tube("Head", [(0, 1.84, -0.2, 0.52, 0.5), (0, 1.9, -0.42, 0.6, 0.58), (0, 1.88, -0.68, 0.52, 0.46), (0, 1.86, -0.76, 0.44, 0.34)], skin, kind)
    m.tube("Head", [(-0.3, 2.03, -0.68, 0.14, 0.16), (0, 2.06, -0.77, 0.16, 0.2), (0.3, 2.03, -0.68, 0.14, 0.16)], dark, kind)
    m.tube("Head", [(0, 2.0, -0.74, 0.15, 0.16), (0, 1.9, -0.88, 0.2, 0.2), (0, 1.76, -1.0, 0.27, 0.25), (0, 1.64, -0.98, 0.17, 0.14)], nose, kind)
    m.tube("Jaw", [(0, 1.66, -0.36, 0.5, 0.18), (0, 1.62, -0.66, 0.5, 0.2), (0, 1.63, -0.8, 0.36, 0.14)], dark, kind)
    m.box("Jaw", (0, 1.735, -0.68), (0.4, 0.03, 0.22), "#25100c")
    for s, n in SIDES:
        m.tube("Jaw", [(s * 0.18, 1.68, -0.77, 0.08, 0.08), (s * 0.2, 1.8, -0.82, 0.06, 0.06), (s * 0.19, 1.9, -0.8, 0.012, 0.012)], "#e8dcb8", "horn", 0.1)
        m.tube("Head", [(s * 0.27, 1.92, -0.46, 0.1, 0.18), (s * 0.44, 2.0, -0.44, 0.08, 0.2), (s * 0.62, 2.12, -0.38, 0.02, 0.03)], skin, kind)
        m.box("Head", (s * 0.05, 1.63, -1.075), (0.06, 0.05, 0.02), "#2a1c14")
    eyes(m, 0.175, 1.93, -0.76, 0.075, eye, glow=True, tall=0.8)
    for i in range(9):  # the hair, combed back
        x = -0.28 + i * 0.07
        m.spike("Head", (x, 2.12, -0.56), (x * 1.5, 2.18 + 0.05 * (i % 2), -0.12), 0.13, 0.12, hair)
        m.spike("Head", (x, 2.06, -0.3), (x * 1.7, 1.66 - 0.06 * (i % 3), 0.1 + 0.05 * (i % 2)), 0.13, 0.14, hair)
    if stone:
        for x, y, z, w in ((-0.42, 1.98, 0.1, 0.34), (0.46, 1.94, 0.16, 0.28), (0.1, 2.08, 0.26, 0.3), (-0.16, 1.9, 0.36, 0.26)):
            m.tube("Chest", [(x, y - 0.14, z, w, w), (x, y + 0.08, z + 0.02, w * 0.85, w * 0.9), (x + 0.03, y + 0.2, z + 0.04, w * 0.3, w * 0.35)], dark, "stone")
        for x in (-0.12, 0, 0.12):
            m.spike("Jaw", (x, 1.6, -0.74), (x * 1.2, 1.22, -0.72), 0.16, 0.12, hair)
    else:
        for i in range(8):
            x = -0.42 + i * 0.12
            m.spike("Chest", (x, 1.98 - abs(x) * 0.25, 0.24), (x * 1.15, 1.44 + 0.1 * (i % 3), 0.5), 0.17, 0.1, moss)
        m.tube("Chest", [(0.26, 1.98, 0.16, 0.06, 0.06), (0.28, 2.3, 0.2, 0.045, 0.045)], "#5a4128", "horn")  # a little spruce that grew there
        for y, w in ((2.18, 0.32), (2.32, 0.25), (2.46, 0.16)):
            m.tube("Chest", [(0.28, y, 0.2, w, w), (0.285, y + 0.2, 0.21, 0.02, 0.02)], "#2f5a2c", "fur", 0.1)
        for x, y in ((-0.3, 1.99), (-0.2, 2.03)):
            m.tube("Chest", [(x, y, 0.02, 0.03, 0.03), (x, y + 0.08, 0.02, 0.03, 0.03)], "#e6dcc4", "skin"), m.tube("Chest", [(x, y + 0.07, 0.02, 0.12, 0.12), (x, y + 0.12, 0.02, 0.05, 0.05)], "#b0301e", "skin")
    m.joint("Tail", "Body", (0, 0.96, 0.36))
    m.tube("Tail", [(0, 0.98, 0.32, 0.14, 0.14), (0, 0.8, 0.56, 0.1, 0.1), (0, 0.46, 0.7, 0.08, 0.08), (0, 0.34, 0.84, 0.06, 0.06)], skin, kind)
    m.tube("Tail", [(0, 0.38, 0.8, 0.08, 0.08), (0, 0.3, 0.94, 0.2, 0.2), (0, 0.3, 1.12, 0.03, 0.03)], hair)
    clips2(m, 1.2 if stone else 1.3, slam, 18, 8, 1.6, 0.06, 0.62, fall=0.42, heavy=1.0)


def cloth_man(m, hx=0.12):
    biped(m, (0.9, 0.0), hx, (0.47, -0.01), (0.11, 0.02), -0.12, (1.4, 0.0), 0.28, (1.06, 0.02), (0.94, 0.0), (1.5, -0.02))


def draug(m):
    oil, dark, skin, weed, hat, bone = "#46553f", "#232d26", "#86a596", "#2f6b34", "#a88420", "#d5dcc8"
    cloth_man(m)
    for s, n in SIDES:
        L, A = "Leg" + n, "Arm" + n
        m.tube(L, [(s * 0.11, 0.94, 0, 0.23, 0.27), (s * 0.13, 0.44, -0.01, 0.18, 0.2)], dark, "cloth")
        m.tube(L + "Low", [(s * 0.13, 0.5, -0.01, 0.24, 0.27), (s * 0.13, 0.42, -0.01, 0.2, 0.23), (s * 0.13, 0.1, 0.01, 0.17, 0.2)], "#14191a", "skin")
        m.tube(L + "Foot", [(s * 0.13, 0.07, 0.1, 0.17, 0.14), (s * 0.13, 0.06, -0.14, 0.18, 0.12), (s * 0.13, 0.04, -0.22, 0.14, 0.07)], "#14191a", "skin")
        m.tube(A, [(s * 0.22, 1.42, 0, 0.2, 0.24), (s * 0.31, 1.38, 0, 0.21, 0.24), (s * 0.34, 1.04, 0.02, 0.17, 0.19)], oil, "cloth")
        m.tube(A + "Low", [(s * 0.34, 1.1, 0.02, 0.18, 0.2), (s * 0.35, 0.84, -0.06, 0.21, 0.23)], oil, "cloth")
        m.tube(A + "Low", [(s * 0.35, 0.88, -0.05, 0.1, 0.11), (s * 0.35, 0.74, -0.09, 0.13, 0.13)], skin, "skin")
        for x in (-0.045, 0, 0.045):
            m.spike(A + "Low", (s * 0.35 + x, 0.76, -0.11), (s * 0.35 + x * 1.3, 0.58, -0.17), 0.04, 0.05, skin, "skin")
        for i, x in enumerate((-0.06, 0.03, 0.08)):
            m.spike(A + "Low", (s * 0.35 + x, 1.0 - i * 0.05, -0.08), (s * 0.36 + x, 0.62 - i * 0.04, -0.03), 0.04, 0.03, weed, "scale")
    m.tube("Body", [(0, 0.66, 0.0, 0.54, 0.42), (0, 0.98, 0, 0.4, 0.3)], oil, "cloth", 0.2)
    for i in range(6):
        x = -0.22 + i * 0.088
        for z in (-0.19, 0.19):
            m.spike("Body", (x, 0.72, z * 0.98), (x * 1.1, 0.5 + 0.06 * (i % 3), z * 1.12), 0.11, 0.05, oil if i % 2 else dark, "cloth")
    m.tube("Chest", [(0, 0.94, 0, 0.4, 0.3), (0, 1.3, 0, 0.5, 0.34), (0, 1.46, 0, 0.42, 0.28), (0, 1.54, 0, 0.2, 0.2)], oil, "cloth", 0.24)
    m.tube("Body", [(0, 0.98, 0, 0.43, 0.33), (0, 0.91, 0, 0.45, 0.35)], "#8a7448", "cloth", 0.22)  # a rope for a belt
    m.tube("Chest", [(-0.05, 1.42, -0.15, 0.06, 0.03), (-0.04, 1.0, -0.17, 0.06, 0.03)], dark, "cloth", 0)
    for y in (1.36, 1.22, 1.08):
        m.box("Chest", (0.03, y, -0.178), (0.045, 0.045, 0.02), bone, "horn")
    for i in range(6):  # ribs where the coat is torn
        if i < 3:
            m.tube("Chest", [(0.1, 1.3 - i * 0.065, -0.17, 0.02, 0.03), (0.21, 1.27 - i * 0.065, -0.14, 0.02, 0.03)], bone, "horn", 0)
    m.tube("Chest", [(0.155, 1.33, -0.155, 0.15, 0.02), (0.155, 1.1, -0.162, 0.13, 0.02)], "#121815", "skin", 0.2)
    for i in range(7):  # seaweed over the shoulders
        x = -0.27 + i * 0.09
        m.spike("Chest", (x, 1.47, -0.14), (x * 1.15, 1.02 + 0.1 * (i * 2 % 3), -0.21), 0.07, 0.03, weed if i % 2 else "#4a8038", "scale")
        m.spike("Chest", (x, 1.47, 0.14), (x * 1.15, 0.82 + 0.1 * (i % 3), 0.23), 0.08, 0.03, "#4a8038" if i % 2 else weed, "scale")
    m.tube("Head", [(0, 1.46, 0.0, 0.15, 0.17), (0, 1.56, 0, 0.23, 0.25), (0, 1.7, -0.01, 0.27, 0.29), (0, 1.82, 0, 0.24, 0.26)], skin, "skin")
    m.tube("Head", [(0, 1.7, -0.15, 0.05, 0.05), (0, 1.63, -0.175, 0.045, 0.04)], skin, "skin")
    m.tube("Jaw", [(0, 1.545, -0.06, 0.2, 0.12), (0, 1.5, -0.11, 0.16, 0.1)], skin, "skin")
    m.box("Head", (0, 1.585, -0.125), (0.15, 0.035, 0.05), "#0e1412")
    for x in (-0.05, -0.017, 0.017, 0.05):
        m.box("Head", (x, 1.592, -0.151), (0.018, 0.024, 0.012), bone, "horn")
    for i in range(6):
        x = -0.1 + i * 0.04
        m.spike("Jaw", (x, 1.53, -0.14), (x * 1.5, 1.24 + 0.05 * (i % 3), -0.2), 0.055, 0.04, weed if i % 2 else "#4a8038", "scale")
    for s, _ in SIDES:
        m.box("Head", (s * 0.066, 1.705, -0.149), (0.085, 0.07, 0.02), "#17211e")
    eyes(m, 0.066, 1.705, -0.165, 0.042, "#c9ffe6", pupil=None, glow=True)
    m.tube("Head", [(0, 1.785, 0.02, 0.5, 0.56), (0, 1.825, 0.01, 0.33, 0.36), (0, 1.95, 0.0, 0.25, 0.27), (0, 1.99, 0.0, 0.14, 0.15)], hat, "cloth")  # the sou'wester
    m.tube("Head", [(0, 1.82, 0.2, 0.34, 0.06), (0, 1.62, 0.32, 0.36, 0.05)], hat, "cloth")
    def grab(t):  # both hands for the throat
        k = lambda a, b: keys(t, a, b)
        return {"at": (0, k(-0.02, -0.06), k(0.05, -0.18)), "Body": (k(2, -6), 0, 0), "Chest": (k(14, -18), 0, 0), "Head": (k(-8, 16), 0, k(8, -8)), "Jaw": (k(-30, -16), 0, 0),
                "ArmL": (k(118, 84), 0, k(-26, 14)), "ArmR": (k(110, 80), 0, k(26, -14)), "ArmLLow": (k(40, 14), 0, 0), "ArmRLow": (k(46, 16), 0, 0), "feet": lunge(t, 0.26)}
    clips2(m, 1.4, grab, 10, 9, 2.0, 0.06, 0.5, reach=72, fall=0.19, far=20, heavy=0.4)


def werewolf(m):
    fur, dark, belly, skin, cloth = "#4d4844", "#2b2726", "#8a7d70", "#2a2220", "#5d4630"
    biped(m, (1.0, 0.1), 0.18, (0.6, -0.06), (0.28, 0.16), -0.06, (1.66, -0.14), 0.36, (1.24, -0.06), (1.05, 0.08), (1.72, -0.28))
    for s, n in SIDES:
        L, A = "Leg" + n, "Arm" + n
        m.tube(L, [(s * 0.15, 1.1, 0.1, 0.27, 0.34), (s * 0.18, 0.86, 0.02, 0.26, 0.34), (s * 0.18, 0.58, -0.08, 0.17, 0.2)], fur)
        m.tube(L + "Low", [(s * 0.18, 0.64, -0.08, 0.17, 0.2), (s * 0.18, 0.46, 0.05, 0.16, 0.19), (s * 0.18, 0.27, 0.17, 0.1, 0.12)], fur)
        m.tube(L + "Foot", [(s * 0.18, 0.32, 0.17, 0.1, 0.12), (s * 0.18, 0.1, 0.06, 0.12, 0.12)], dark)
        m.tube(L + "Foot", [(s * 0.18, 0.06, 0.1, 0.13, 0.12), (s * 0.18, 0.06, -0.08, 0.19, 0.12), (s * 0.18, 0.04, -0.18, 0.17, 0.08)], dark)
        m.tube(A, [(s * 0.27, 1.72, -0.1, 0.24, 0.3), (s * 0.37, 1.66, -0.14, 0.26, 0.3), (s * 0.41, 1.44, -0.1, 0.2, 0.22), (s * 0.42, 1.2, -0.05, 0.14, 0.16)], fur)
        m.tube(A + "Low", [(s * 0.42, 1.27, -0.05, 0.15, 0.17), (s * 0.43, 1.06, -0.14, 0.19, 0.21), (s * 0.43, 0.8, -0.26, 0.11, 0.12)], fur)
        m.tube(A + "Low", [(s * 0.43, 0.84, -0.25, 0.12, 0.13), (s * 0.43, 0.7, -0.3, 0.17, 0.14)], dark)
        for i in range(3):
            m.spike(A + "Low", (s * 0.44, 1.14 - i * 0.09, -0.04 - i * 0.04), (s * 0.49, 0.94 - i * 0.09, 0.08 - i * 0.04), 0.1, 0.12, dark)
            m.spike(L, (s * 0.2, 0.96 - i * 0.12, 0.16 - i * 0.04), (s * 0.24, 0.76 - i * 0.11, 0.28 - i * 0.05), 0.13, 0.13, dark)
        for x in (-0.06, -0.02, 0.02, 0.06):
            m.tube(A + "Low", [(s * 0.43 + x, 0.72, -0.32, 0.036, 0.05), (s * 0.43 + x * 1.2, 0.6, -0.36, 0.034, 0.045)], skin, "skin")
            m.spike(A + "Low", (s * 0.43 + x * 1.2, 0.61, -0.36), (s * 0.43 + x * 1.35, 0.48, -0.33), 0.028, 0.036, "#e8e0cc", "horn")
            m.spike(L + "Foot", (s * 0.18 + x, 0.04, -0.18), (s * 0.18 + x, 0.0, -0.27), 0.03, 0.04, "#e8e0cc", "horn")
    m.tube("Body", [(0, 0.94, 0.1, 0.34, 0.28), (0, 1.12, 0.08, 0.36, 0.3), (0, 1.26, 0.05, 0.34, 0.28)], fur, belly=dark, bend=("Chest", 1, 1.0, 1.24))
    m.tube("Body", [(0, 1.08, 0.08, 0.4, 0.36), (0, 0.98, 0.09, 0.42, 0.38), (0, 0.84, 0.08, 0.44, 0.36)], cloth, "cloth", 0.2)
    for i in range(6):
        x = -0.17 + i * 0.068
        m.spike("Body", (x, 0.88, -0.08), (x * 1.2, 0.66 + 0.06 * (i % 3), -0.12), 0.09, 0.04, cloth, "cloth"), m.spike("Body", (x, 0.88, 0.24), (x * 1.2, 0.62 + 0.06 * (i % 2), 0.28), 0.09, 0.04, cloth, "cloth")
    m.tube("Chest", [(0, 1.18, 0.06, 0.34, 0.28), (0, 1.42, -0.02, 0.5, 0.4), (0, 1.66, -0.08, 0.56, 0.46), (0, 1.84, -0.14, 0.34, 0.32)], fur)
    m.tube("Chest", [(0, 1.24, -0.09, 0.2, 0.04), (0, 1.46, -0.225, 0.3, 0.05), (0, 1.62, -0.31, 0.24, 0.05)], belly)
    for i in range(7):  # the mane
        x = -0.27 + i * 0.09
        for y, z, d in ((1.88, -0.08, 0.3), (1.74, 0.1, 0.28), (1.56, 0.17, 0.26)):
            m.spike("Chest", (x * (1 if y < 1.8 else 0.7), y - abs(x) * 0.2, z), (x * 1.25, y - d * 0.9 + 0.05 * (i % 2), z + d * 0.72), 0.15, 0.14, dark if (i + int(y * 10)) % 2 else fur)
    for i in range(5):
        x = -0.1 + i * 0.05
        m.spike("Chest", (x, 1.66, -0.28), (x * 1.3, 1.4 + 0.04 * (i % 2), -0.36), 0.08, 0.06, belly)
    m.tube("Head", [(0, 1.78, -0.12, 0.3, 0.32), (0, 1.88, -0.32, 0.31, 0.3), (0, 1.9, -0.44, 0.26, 0.24), (0, 1.86, -0.54, 0.15, 0.15), (0, 1.83, -0.74, 0.11, 0.1)], fur, back=dark)
    m.box("Head", (0, 1.87, -0.745), (0.07, 0.055, 0.05), "#0c0a0a")
    m.tube("Jaw", [(0, 1.76, -0.38, 0.17, 0.08), (0, 1.74, -0.56, 0.11, 0.06), (0, 1.75, -0.7, 0.07, 0.04)], belly)
    m.box("Jaw", (0, 1.785, -0.56), (0.07, 0.012, 0.24), "#8c2f2a")
    for s, n in SIDES:
        for z, l in ((-0.7, 0.07), (-0.63, 0.045), (-0.56, 0.045)):
            m.spike("Head", (s * 0.045, 1.8, z), (s * 0.045, 1.8 - l, z), 0.022, 0.028, "#f3ecd8", "horn"), m.spike("Jaw", (s * 0.038, 1.765, z + 0.03), (s * 0.038, 1.8 + l * 0.3, z + 0.03), 0.02, 0.025, "#f3ecd8", "horn")
        m.tube("Head", [(s * 0.11, 1.99, -0.32, 0.12, 0.08), (s * 0.14, 2.1, -0.29, 0.1, 0.06), (s * 0.17, 2.24, -0.24, 0.015, 0.015)], dark)
        m.tube("Head", [(s * 0.115, 2.0, -0.36, 0.06, 0.02), (s * 0.145, 2.12, -0.325, 0.03, 0.015)], "#7a5a50", "skin")
        for i in range(3):
            m.spike("Head", (s * 0.13, 1.92 - i * 0.07, -0.34), (s * 0.27, 1.82 - i * 0.1, -0.2), 0.08, 0.13, fur if i % 2 else dark)
        m.tube("Head", [(s * 0.03, 1.985, -0.52, 0.05, 0.05), (s * 0.13, 2.0, -0.44, 0.05, 0.05)], dark)
    eyes(m, 0.078, 1.945, -0.51, 0.042, "#ffb21a", glow=True, tall=0.8)
    m.joint("Tail", "Body", (0, 1.1, 0.22))
    m.tube("Tail", [(0, 1.12, 0.2, 0.1, 0.1), (0, 0.98, 0.42, 0.17, 0.17), (0, 0.74, 0.56, 0.15, 0.15), (0, 0.54, 0.6, 0.02, 0.02)], fur, back=dark)
    def claw(t):  # the whole body turns behind the claws
        k = lambda a, b: keys(t, a, b)
        return {"at": (0, k(-0.05, -0.08), k(0.08, -0.3)), "Body": (k(2, -6), k(-10, 12), 0), "Chest": (k(10, -18), k(-30, 34), 0), "Head": (k(-4, 16), k(26, -30), 0), "Jaw": (k(-34, -26), 0, 0), "Tail": (k(-10, 26), k(20, -20), 0),
                "ArmR": (k(140, 48), 0, k(34, -34)), "ArmRLow": (k(50, 8), 0, 0), "ArmL": (k(20, -34), 0, k(-10, -20)), "ArmLLow": (k(30, 40), 0, 0), "feet": lunge(t, 0.34, "LegR")}
    clips2(m, 1.9, claw, 26, 12, 1.0, 0.07, 0.62, fall=0.3, far=38)


def barrow(m):
    """The haugbonde: the old farmer who still lives in his burial mound."""
    skin, cloak, tunic, beard, bronze, iron = "#8fa3a8", "#3a4652", "#6b5238", "#dfe3e0", "#b0823a", "#7a7468"
    cloth_man(m, 0.12)
    for s, n in SIDES:
        L, A = "Leg" + n, "Arm" + n
        m.tube(L, [(s * 0.11, 0.94, 0, 0.21, 0.25), (s * 0.12, 0.44, -0.01, 0.16, 0.19)], "#4a4238", "cloth")
        m.tube(L + "Low", [(s * 0.12, 0.5, -0.01, 0.17, 0.2), (s * 0.12, 0.1, 0.01, 0.15, 0.18)], "#8a7c62", "cloth")
        for y in (0.4, 0.28, 0.16):
            m.tube(L + "Low", [(s * 0.12, y, 0, 0.185, 0.215), (s * 0.12, y - 0.03, 0, 0.185, 0.215)], "#3c2f22", "cloth", 0.2)
        m.tube(L + "Foot", [(s * 0.12, 0.06, 0.1, 0.16, 0.12), (s * 0.12, 0.05, -0.13, 0.17, 0.11), (s * 0.12, 0.05, -0.23, 0.1, 0.08)], "#33271c", "cloth")
        m.tube(A, [(s * 0.22, 1.43, 0, 0.2, 0.24), (s * 0.31, 1.38, 0, 0.21, 0.24), (s * 0.34, 1.04, 0.02, 0.17, 0.19)], tunic, "cloth")
        m.tube(A + "Low", [(s * 0.34, 1.1, 0.02, 0.18, 0.2), (s * 0.35, 0.88, -0.05, 0.17, 0.19)], tunic, "cloth")
        m.tube(A + "Low", [(s * 0.35, 0.95, -0.03, 0.19, 0.21), (s * 0.35, 0.9, -0.045, 0.19, 0.21)], bronze, "horn")
        m.tube(A + "Low", [(s * 0.35, 0.9, -0.05, 0.1, 0.11), (s * 0.35, 0.72, -0.1, 0.13, 0.14)], skin, "skin")
        m.tube("Chest", [(s * 0.17, 1.5, 0.0, 0.26, 0.36), (s * 0.31, 1.45, 0.02, 0.24, 0.36), (s * 0.4, 1.3, 0.04, 0.05, 0.3)], "#6d5a48", "fur")
    m.tube("Body", [(0, 0.62, 0.0, 0.52, 0.42), (0, 0.98, 0, 0.4, 0.3)], tunic, "cloth", 0.2)
    m.tube("Body", [(0, 0.66, 0.0, 0.53, 0.43), (0, 0.62, 0.0, 0.54, 0.44)], bronze, "cloth", 0.2)
    m.tube("Body", [(0, 0.99, 0, 0.43, 0.33), (0, 0.91, 0, 0.44, 0.34)], "#3c2f22", "cloth", 0.22), m.box("Body", (0, 0.95, -0.175), (0.1, 0.09, 0.03), bronze, "horn")
    m.tube("Chest", [(0, 0.94, 0, 0.4, 0.3), (0, 1.3, 0, 0.5, 0.34), (0, 1.46, 0, 0.42, 0.28), (0, 1.54, 0, 0.2, 0.2)], tunic, "cloth", 0.24)
    m.joint("Cloak", "Chest", (0, 1.46, 0.16))
    m.tube("Cloak", [(0, 1.52, 0.13, 0.5, 0.12), (0, 1.2, 0.22, 0.66, 0.1), (0, 0.7, 0.28, 0.76, 0.08), (0, 0.34, 0.33, 0.78, 0.06)], cloak, "cloth", 0.2)
    for i in range(8):
        x = -0.34 + i * 0.097
        m.spike("Cloak", (x, 0.38, 0.33), (x * 1.05, 0.12 + 0.06 * (i * 3 % 4), 0.36), 0.12, 0.05, cloak, "cloth")
    for s, _ in SIDES:
        m.tube("Chest", [(s * 0.2, 1.42, -0.17, 0.09, 0.09), (s * 0.2, 1.42, -0.2, 0.06, 0.06)], bronze, "horn")
    m.tube("Head", [(0, 1.46, 0.0, 0.15, 0.17), (0, 1.56, 0, 0.23, 0.25), (0, 1.7, -0.01, 0.27, 0.28), (0, 1.8, 0, 0.26, 0.27)], skin, "skin")
    m.tube("Head", [(0, 1.7, -0.14, 0.055, 0.06), (0, 1.62, -0.18, 0.065, 0.055)], skin, "skin")
    for s, _ in SIDES:
        m.box("Head", (s * 0.066, 1.7, -0.145), (0.08, 0.06, 0.02), "#1b2430")
        m.tube("Head", [(s * 0.02, 1.745, -0.155, 0.04, 0.05), (s * 0.12, 1.755, -0.135, 0.04, 0.05)], beard)
        for i in range(3):
            m.spike("Head", (s * 0.13, 1.74 - i * 0.03, 0.02 + i * 0.05), (s * 0.19, 1.3 - i * 0.02, 0.06 + i * 0.05), 0.08, 0.11, beard)
        m.spike("Head", (s * 0.02, 1.6, -0.16), (s * 0.15, 1.46, -0.2), 0.07, 0.06, beard)
    for i in range(7):
        x = -0.12 + i * 0.04
        m.spike("Head", (x, 1.58, -0.12), (x * 1.0, 1.02 + abs(x) * 1.6, -0.24), 0.09, 0.09, beard if i % 2 else "#c4cccb")
    eyes(m, 0.066, 1.7, -0.16, 0.036, "#8fd8ff", pupil=None, glow=True)
    m.tube("Head", [(0, 1.76, 0, 0.31, 0.33), (0, 1.86, 0, 0.29, 0.31), (0, 1.97, 0, 0.17, 0.18), (0, 2.02, 0, 0.03, 0.03)], iron, "stone")
    m.tube("Head", [(0, 1.77, 0, 0.33, 0.35), (0, 1.805, 0, 0.33, 0.35)], bronze, "horn"), m.box("Head", (0, 1.71, -0.175), (0.035, 0.13, 0.025), bronze, "horn")
    m.joint("Sword", "ArmRLow", (0.35, 0.76, -0.12))
    a = lambda d, y=0: (0.35, 0.76 + y, -0.12 - d)
    m.tube("Sword", [(*a(-0.14), 0.05, 0.05), (*a(0.08), 0.05, 0.05)], "#3c2f22", "cloth"), m.tube("Sword", [(*a(-0.2), 0.05, 0.09), (*a(-0.14), 0.06, 0.12)], bronze, "horn"), m.tube("Sword", [(*a(0.08), 0.07, 0.22), (*a(0.12), 0.07, 0.22)], bronze, "horn")
    m.tube("Sword", [(*a(0.12), 0.03, 0.1), (*a(0.7), 0.026, 0.085), (*a(0.86), 0.01, 0.02)], "#a7b0b2", "stone", 0.3)
    def chop(t):
        k = lambda a, b: keys(t, a, b)
        return {"at": (0, k(0.01, -0.06), k(0.05, -0.18)), "Body": (0, k(-6, 8), 0), "Chest": (k(8, -14), k(-26, 24), 0), "Head": (k(-4, 10), k(20, -20), 0), "ArmR": (k(150, 46), 0, k(14, -16)), "ArmRLow": (k(64, 4), 0, 0),
                "ArmL": (k(24, -22), 0, k(-14, -10)), "ArmLLow": (k(30, 24), 0, 0), "Sword": (k(30, -14), 0, 0), "Cloak": (k(4, -18), 0, 0), "feet": lunge(t, 0.26)}
    clips2(m, 1.3, chop, 14, 3, 0.8, 0.03, 0.55, fall=0.36, far=26, sword=True)


def nokken(m):
    """The nøkk: lies in the tarn with the eyes above the water."""
    skin, dark, hair, moss, belly = "#3d4f48", "#25332f", "#1a2622", "#5d7a34", "#7f9080"
    biped(m, (0.74, 0.14), 0.18, (0.4, -0.05), (0.09, 0.14), -0.06, (1.2, -0.12), 0.34, (0.82, -0.18), (0.75, 0.1), (1.3, -0.24))
    for s, n in SIDES:
        L, A = "Leg" + n, "Arm" + n
        m.tube(L, [(s * 0.13, 0.82, 0.16, 0.24, 0.28), (s * 0.17, 0.6, 0.02, 0.21, 0.24), (s * 0.18, 0.38, -0.06, 0.15, 0.17)], skin, "skin")
        m.tube(L + "Low", [(s * 0.18, 0.43, -0.05, 0.15, 0.17), (s * 0.18, 0.2, 0.1, 0.14, 0.15), (s * 0.18, 0.07, 0.14, 0.1, 0.11)], skin, "skin")
        m.tube(L + "Foot", [(s * 0.18, 0.06, 0.18, 0.11, 0.1), (s * 0.2, 0.04, -0.06, 0.24, 0.06), (s * 0.21, 0.02, -0.26, 0.34, 0.025)], dark, "scale", 0.1)
        m.tube(A, [(s * 0.24, 1.26, -0.06, 0.2, 0.24), (s * 0.34, 1.2, -0.12, 0.2, 0.22), (s * 0.4, 0.98, -0.18, 0.15, 0.16), (s * 0.42, 0.8, -0.18, 0.11, 0.12)], skin, "skin")
        m.tube(A + "Low", [(s * 0.42, 0.86, -0.18, 0.12, 0.13), (s * 0.44, 0.64, -0.3, 0.14, 0.15), (s * 0.44, 0.38, -0.44, 0.09, 0.09)], skin, "skin")
        m.tube(A + "Low", [(s * 0.44, 0.42, -0.42, 0.1, 0.1), (s * 0.44, 0.3, -0.5, 0.17, 0.09)], dark, "skin")
        for x in (-0.07, -0.025, 0.025, 0.07):
            m.tube(A + "Low", [(s * 0.44 + x, 0.32, -0.5, 0.034, 0.04), (s * 0.44 + x * 1.7, 0.2, -0.62, 0.03, 0.035), (s * 0.44 + x * 2, 0.06, -0.66, 0.006, 0.008)], dark, "skin")
        for i in range(3):
            m.spike(A, (s * 0.38, 1.14 - i * 0.09, -0.1), (s * 0.42, 0.78 - i * 0.05, -0.04), 0.07, 0.05, moss if i % 2 else hair, "fur")
    m.tube("Body", [(0, 0.66, 0.22, 0.3, 0.24), (0, 0.8, 0.14, 0.38, 0.32), (0, 0.95, 0.08, 0.34, 0.28)], skin, "skin", bend=("Chest", 1, 0.7, 0.95))
    m.tube("Chest", [(0, 0.86, 0.1, 0.34, 0.28), (0, 1.08, 0.02, 0.5, 0.38), (0, 1.24, -0.06, 0.52, 0.4), (0, 1.36, -0.14, 0.3, 0.28)], skin, "skin", back=moss)
    m.tube("Chest", [(0, 0.86, -0.06, 0.2, 0.04), (0, 1.12, -0.2, 0.3, 0.05), (0, 1.22, -0.27, 0.2, 0.04)], belly, "skin")
    m.tube("Head", [(0, 1.3, -0.12, 0.28, 0.26), (0, 1.38, -0.28, 0.4, 0.34), (0, 1.36, -0.46, 0.42, 0.28), (0, 1.32, -0.58, 0.3, 0.18)], skin, "skin")
    m.tube("Jaw", [(0, 1.24, -0.24, 0.32, 0.1), (0, 1.2, -0.46, 0.38, 0.1), (0, 1.21, -0.57, 0.26, 0.07)], dark, "skin")
    m.box("Jaw", (0, 1.262, -0.46), (0.3, 0.02, 0.2), "#0c1210")
    for i in range(7):
        x = -0.135 + i * 0.045
        m.spike("Head", (x, 1.25, -0.56 + abs(x) * 0.5), (x, 1.2, -0.57 + abs(x) * 0.5), 0.022, 0.022, "#d9dcc0", "horn")
    for s, _ in SIDES:
        m.tube("Head", [(s * 0.13, 1.45, -0.36, 0.13, 0.13), (s * 0.135, 1.47, -0.49, 0.13, 0.12)], dark, "skin")
        m.box("Head", (s * 0.035, 1.36, -0.585), (0.02, 0.025, 0.02), "#0c1210")
    eyes(m, 0.135, 1.47, -0.5, 0.09, "#f2f7c4", pupil="#0a0f0d", glow=True)
    for i in range(11):  # wet hair of waterweed
        x = -0.2 + i * 0.04
        m.spike("Head", (x, 1.53 - abs(x) * 0.3, -0.3), (x * 1.9, 0.86 + 0.1 * (i % 3), 0.2 - abs(x) * 0.6), 0.09, 0.07, hair if i % 3 else moss)
    for s, _ in SIDES:
        for i in range(3):
            m.spike("Head", (s * 0.19, 1.47, -0.34 + i * 0.06), (s * (0.27 + 0.02 * i), 0.98 + i * 0.05, -0.36 + i * 0.08), 0.07, 0.07, hair if i % 2 else moss)
    m.tube("Head", [(0.03, 1.545, -0.27, 0.3, 0.28), (0.03, 1.565, -0.27, 0.27, 0.25)], "#3f7a34", "scale", 0.3)  # a water lily for a crown
    for i in range(7):
        a = i / 7 * 2 * math.pi
        m.spike("Head", (0.03 + 0.03 * math.cos(a), 1.565, -0.27 + 0.03 * math.sin(a)), (0.03 + 0.11 * math.cos(a), 1.66, -0.27 + 0.11 * math.sin(a)), 0.06, 0.05, "#f3eef0", "skin")
    m.box("Head", (0.03, 1.6, -0.27), (0.045, 0.05, 0.045), "#e8b62c")
    def pull(t):  # long arms out, then in with what they got
        k = lambda a, b: keys(t, a, b)
        return {"at": (0, k(-0.05, -0.02), k(0.08, -0.24)), "Body": (k(2, -6), 0, 0), "Chest": (k(14, -20), 0, 0), "Head": (k(-6, 22), 0, 0), "Jaw": (k(-38, -20), 0, 0),
                "ArmL": (k(50, 96), 0, k(-46, 16)), "ArmR": (k(50, 96), 0, k(46, -16)), "ArmLLow": (k(50, 4), 0, 0), "ArmRLow": (k(50, 4), 0, 0), "feet": lunge(t, 0.24)}
    clips2(m, 1.3, pull, 16, 6, 1.6, 0.1, 0.6, fall=0.3, far=34)

    def swim(t):  # upright in the water with the eyes above it: the arms scull, the legs tread
        p = {"at": (0, 0.03 * C(t), 0.3), "Body": (-14, 4 * S(t), 0), "Chest": (3 * C(t), -5 * S(t), 0), "Head": (14 - 3 * C(t), 8 * S(t), 0), "Jaw": (-4, 0, 0)}
        for s, n in SIDES:
            p["Arm" + n], p["Arm" + n + "Low"] = (44 + 14 * C(t + 0.1 * s), 0, s * (34 + 24 * S(t))), (26 + 12 * C(t), 0, 0)
            k = t + (0.25 if s > 0 else -0.25)
            p["Leg" + n], p["Leg" + n + "Low"], p["Leg" + n + "Foot"] = (18 + 24 * S(k), 0, s * 8), (-34 - 26 * C(k), 0, 0), (-28 + 18 * S(k + 0.15), 0, 0)
        return p
    m.clip("Swim", 2.0, swim, 25)
