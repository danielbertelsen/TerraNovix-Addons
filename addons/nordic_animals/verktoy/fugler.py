"""Fuglene: rype, skjære, dompap og fiskemåke. Vingene er tegnet foldet langs siden og slås ut i flukten: innerste del dreies ut fra
skulderen, og ytterste del, som ligger brettet oppå, slås ut fra enden av den."""
from beasts import look
from common import C, S, SIDES, ease, eyes, seconds, step


def bird(m, k, colors, beak, tail, wing, legs, fat=1.0, cap=None, bill_down=0.0):
    """`k`: lengden på kroppen. `colors`: kropp, rygg, buk, hode, vinge, vingespiss. `tail`: (lengde, bredde, farge). `wing`: lengden på hver
    halvdel. `legs`: (høyde, farge). `cap`: farge på issen."""
    body, back, belly, head, pen, tip = colors
    h, leg = legs
    m.hip = h
    y = h + k * 0.26 * fat
    m.tube("Body", [(0, y + k * 0.02, k * 0.44, k * 0.14, k * 0.13), (0, y, k * 0.24, k * 0.34 * fat, k * 0.33 * fat), (0, y - k * 0.03, -k * 0.06, k * 0.46 * fat, k * 0.47 * fat), (0, y + k * 0.06, -k * 0.3, k * 0.36 * fat, k * 0.4 * fat), (0, y + k * 0.18, -k * 0.42, k * 0.22 * fat, k * 0.26 * fat)], body, belly=belly, back=back)
    hy, hz = y + k * 0.32, -k * 0.42
    m.joint("Head", "Body", (0, hy - k * 0.12, hz + k * 0.06))
    m.tube("Head", [(0, hy - k * 0.14, hz + k * 0.06, k * 0.22 * fat, k * 0.24), (0, hy, hz + k * 0.04, k * 0.27, k * 0.27), (0, hy + k * 0.02, hz - k * 0.09, k * 0.25, k * 0.23), (0, hy - k * 0.01, hz - k * 0.18, k * 0.13, k * 0.12)], head, back=cap or head)
    if cap:
        m.tube("Head", [(0, hy + k * 0.09, hz + k * 0.1, k * 0.24, k * 0.14), (0, hy + k * 0.1, hz - k * 0.04, k * 0.275, k * 0.14), (0, hy + k * 0.05, hz - k * 0.175, k * 0.15, k * 0.1)], cap)
    long, thick, color = beak
    m.tube("Head", [(0, hy - k * 0.01, hz - k * 0.16, thick, thick), (0, hy - k * 0.03 - bill_down * 0.3, hz - k * 0.17 - long * 0.6, thick * 0.7, thick * 0.7), (0, hy - k * 0.05 - bill_down, hz - k * 0.17 - long, thick * 0.2, thick * 0.2)], color, "horn", 0.2)
    eyes(m, k * 0.118, hy + k * 0.035, hz - k * 0.09, k * 0.055, "#1a120c", "#ded8cc")
    long, wide, color = tail
    m.joint("Tail", "Body", (0, y + k * 0.03, k * 0.4))
    m.tube("Tail", [(0, y + k * 0.03, k * 0.36, wide * 0.6, k * 0.07), (0, y + k * 0.01, k * 0.42 + long * 0.6, wide, k * 0.035), (0, y - k * 0.01, k * 0.42 + long, wide * 0.8, k * 0.02)], color)
    for s, n in SIDES:
        x, z0 = s * k * 0.225 * fat, -k * 0.2
        far, xf, o = z0 + wing, s * k * 0.13 * fat, s * k * 0.03  # smalner inn over halen
        a, b = "Wing" + n, "Tip" + n
        m.joint(a, "Body", (x, y + k * 0.08, z0)), m.joint(b, a, (xf + o / 2, y + k * 0.05, far))
        m.tube(a, [(x * 0.9, y + k * 0.07, z0 - k * 0.04, k * 0.05, k * 0.16), (x + o / 3, y + k * 0.04, z0 + wing * 0.4, k * 0.045, k * 0.31), (xf, y + k * 0.05, far + k * 0.02, k * 0.03, k * 0.17)], pen, cut=0.2)
        at = lambda f, up: (xf + (x - xf) * f + o, y + k * up, far - wing * f)
        m.tube(b, [(*at(-0.05, 0.05), k * 0.028, k * 0.16), (*at(0.5, 0.05), k * 0.028, k * 0.2)], pen, cut=0.2)
        m.tube(b, [(*at(0.5, 0.05), k * 0.028, k * 0.2), (*at(0.98, 0.09), k * 0.015, k * 0.06)], tip, cut=0.2)
        lx, j = s * k * 0.11, "Leg" + n
        m.joint(j, "Body", (lx, h * 1.35, k * 0.0)), m.joint(j + "Low", j, (lx, h * 0.62, k * 0.1)), m.joint(j + "Foot", j + "Low", (lx, h * 0.08, k * 0.0))
        m.leg(j, (lx, 0, -k * 0.03), 1)
        m.tube(j, [(lx, h * 1.4, 0, k * 0.13, k * 0.17), (lx, h * 0.6, k * 0.1, k * 0.05, k * 0.06)], belly)
        m.tube(j + "Low", [(lx, h * 0.64, k * 0.1, k * 0.035, k * 0.035), (lx, h * 0.06, 0, k * 0.032, k * 0.032)], leg, "horn", 0)
        for dx in (-0.05, 0, 0.05):
            m.spike(j + "Foot", (lx, h * 0.06, k * 0.01), (lx + dx * k, 0, -k * 0.13), k * 0.035, k * 0.03, leg, "horn")
        m.spike(j + "Foot", (lx, h * 0.06, 0), (lx, 0, k * 0.07), k * 0.03, k * 0.03, leg, "horn")


def spread(up, tip=0.0):
    """Vingene ut til siden, `up` grader over vannrett, ytterste del `tip` grader mer."""
    p = {}
    for s, n in SIDES:
        p["Wing" + n], p["Tip" + n] = (-up, s * 90, s * 90), (0, s * 178, s * tip)
    return p


def clips(m, speed, chase, hz, amp, glide=0, peck=62):
    """`hz`: vingeslag i sekundet. `glide`: så mange slag seiler den mellom hvert knippe på tre."""
    h = m.hip
    def idle(t):  # ser seg rundt i rykk, pikker, rister på vingene
        x, y, z = look(t, 48, peck)
        dip = max(0, -x) / peck
        shake = 7 * S(t * 40) * (0.44 < t < 0.52)
        return {"at": (0, 0.004 * S(t * 4) - h * 0.12 * dip, 0), "Body": (-26 * dip, 0, 0), "Head": (x * 0.75, y, z), "Tail": (8 * S(t * 6) * (S(t * 2) > 0.6) + 10 * dip, shake, 0),
                "WingL": (0, -abs(shake), 0), "WingR": (0, abs(shake), 0), "feet": {}}
    m.clip("Idle", 5.0, idle, 81)
    def gait(sweep, duty, lean):
        def f(t):
            nod = ease((t * 2) % 1, (0, 0), (0.3, 1), (1, 0))  # hodet står stille, så rykker det fram
            return {"at": (0.03 * h * C(t), h * 0.05 * C(2 * (t - 0.3)), 0), "Body": (-lean, 0, 3 * C(t - 0.3)), "Head": (lean - 10 * nod, 0, -2 * C(t - 0.3)), "Tail": (4 * C(2 * t), 0, 0),
                    "feet": {"LegL": step(t, sweep, duty, h * 0.3, 34), "LegR": step(t - 0.5, sweep, duty, h * 0.3, 34)}}
        return f
    walk = min(speed, 1.4)
    m.clip("Walk", seconds(m, walk, h * 1.3, 0.5), gait(h * 1.3, 0.5, 4), 21)
    m.clip("Run", seconds(m, speed, h * 1.6, 0.3), gait(h * 1.6, 0.3, 12), 21)
    beats = 3 + glide
    def fly(t):
        b = t * beats
        on = 1 if not glide else ease(b, (0, 0), (0.4, 1), (2.6, 1), (3, 0), (beats, 0))
        up, lag = amp * (0.25 + C(b)) * on + 9 * (1 - on), -amp * 0.75 * S(b) * on - 4 * (1 - on)
        tuck = {"Leg%s%s" % (n, j): a for n in "LR" for j, a in (("", (-52, 0, 0)), ("Low", (-20, 0, 0)), ("Foot", (-60, 0, 0)))}
        return {**spread(up, lag), **tuck, "at": (0, -h * 0.35 * C(b - 0.04) * on, 0), "Body": (6 * on + 2 * S(b) * on, 0, 3 * S(t) * (1 - on)), "Head": (-6 * on - 2 * S(b) * on, 0, 0), "Tail": (-4 + 5 * S(b) * on, 0, 0)}
    m.clip("Fly", beats / hz, fly, 8 * beats + 1)
    def hit(t):
        k = ease(t, (0, 0), (0.25, 1), (1, 0))
        out = {n: tuple(v * k * 0.45 for v in r) for n, r in spread(40).items() if n.startswith("Wing")}
        return {**out, "at": (0, 0, h * 0.4 * k), "Body": (14 * k, 0, 8 * k), "Head": (24 * k, 20 * k, 0), "Tail": (-20 * k, 0, 0), "feet": {}}
    m.clip("Hit", 0.4, hit)
    def death(t):  # et siste flaks, så på rygg med beina i været
        k = ease(t, (0, 0), (0.2, 0.04), (0.6, 1.04), (0.72, 0.98), (1, 1))
        p = {n: tuple(v * k * 0.55 for v in r) for n, r in spread(20 + 26 * S(t * 4) * (1 - t)).items() if n.startswith("Wing")}
        curl = -30 * k + 10 * S(t * 6) * max(0, 1 - t) * (t > 0.5)
        return {**p, "Body": (0, 0, 172 * k), "at": (0, h * 0.5 * S(t / 2) * (1 - k) - h * 0.1 * k, 0), "Head": (-24 * k, 20 * k, 0), "LegL": (curl, 0, 0), "LegR": (curl * 0.6, 0, 0), "Tail": (10 * k, 0, 0)}
    m.clip("Death", 0.9, death, 25)


def lift(m, center):
    """Fuglen på rygg ligger der kroppen er midt på: dødsklippet dreier om bakken, så løft den tilbake."""
    for i, (n, secs, fn, keys) in enumerate(m.clips):
        if n == "Death":
            def f(t, fn=fn):
                p = fn(t)
                k = p["Body"][2] / 172
                x, y, z = p["at"]
                return {**p, "at": (center * S(k * 0.47) , y + center * (1 - C(k * 0.478)) * 0.93, z)}
            m.clips[i] = (n, secs, f, keys)


def ptarmigan(m):
    bird(m, 0.4, ("#cfc5b2", "#a99d8a", "#f2ede2", "#c7bba6", "#efe9dc", "#d9d1c2"), (0.045, 0.045, "#2c2622"), (0.12, 0.14, "#332c28"), 0.26, (0.11, "#efe9dc"), 1.12)
    for s, n in SIDES:  # den røde kammen over øyet, og brune flekker på vingene
        m.box("Head", (s * 0.046, 0.392, -0.205), (0.02, 0.018, 0.05), "#b5382c")
        for i in range(4):
            m.box("Wing" + n, (s * (0.111 - i * 0.008), 0.235 + 0.03 * (i % 2), -0.03 + i * 0.045), (0.012, 0.022, 0.03), "#7c6d58", "fur")
    clips(m, 1.4, 3.5, 3.4, 48)
    lift(m, 0.23)


def magpie(m):
    bird(m, 0.3, ("#1b1e22", "#1b1e22", "#f0ede4", "#15181b", "#23405a", "#16324a"), (0.05, 0.032, "#17191b"), (0.3, 0.085, "#1c4a48"), 0.22, (0.115, "#191b1d"), 1.0)
    for s, _ in SIDES:  # den hvite skulderen
        m.tube("Wing" + _, [(s * 0.075, 0.215, -0.06, 0.022, 0.04), (s * 0.085, 0.205, 0.06, 0.022, 0.055)], "#f3f0e8", cut=0.2)
        m.tube("Body", [(s * 0.045, 0.165, -0.09, 0.05, 0.07), (s * 0.055, 0.15, 0.03, 0.05, 0.09)], "#f3f0e8")
    clips(m, 3.8, 6.3, 3.0, 46, glide=1)
    lift(m, 0.19)


def bullfinch(m):
    bird(m, 0.24, ("#c8564c", "#858a90", "#d8685c", "#c8564c", "#2c2f34", "#23262a"), (0.028, 0.042, "#1c1a1a"), (0.1, 0.055, "#202327"), 0.17, (0.07, "#4a3a34"), 1.12, cap="#1b1c1f")
    for s, n in SIDES:
        m.tube("Wing" + n, [(s * 0.075, 0.128, 0.0, 0.014, 0.05), (s * 0.077, 0.12, 0.025, 0.014, 0.05)], "#e6e4de", cut=0.1)
    m.box("Body", (0, 0.155, 0.095), (0.06, 0.03, 0.05), "#ece9e2", "fur")
    clips(m, 3.4, 5.6, 4.2, 54, glide=1)
    lift(m, 0.13)


def common_gull(m):
    bird(m, 0.42, ("#f1f0ea", "#9aa4ad", "#ffffff", "#f7f6f1", "#9aa4ad", "#23272c"), (0.07, 0.036, "#c9b23c"), (0.13, 0.13, "#f7f6f1"), 0.36, (0.12, "#b9a63c"), 0.86, bill_down=0.012)
    clips(m, 4.3, 6.8, 2.2, 36, glide=4, peck=56)
    lift(m, 0.2)
