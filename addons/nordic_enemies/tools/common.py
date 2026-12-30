"""What the beasts (beasts.py) and the ones on two legs (folk.py) share: the glide between keys, the eyes, the steps and the timing."""
import math

S = lambda t: math.sin(t * 2 * math.pi)
C = lambda t: math.cos(t * 2 * math.pi)
SIDES = ((-1, "L"), (1, "R"))


def ease(t, *keys):
    """The value at t between (time, value) keys, gliding."""
    for (a, x), (b, y) in zip(keys, keys[1:]):
        if t <= b:
            k = (t - a) / (b - a)
            return x + (y - x) * k * k * (3 - 2 * k)
    return keys[-1][1]


def line(t, *keys):
    for (a, x), (b, y) in zip(keys, keys[1:]):
        if t <= b:
            return x + (y - x) * (t - a) / (b - a)
    return keys[-1][1]


def blow(fn):
    """The game shows a blow for 0.35 s and hurts at its start: a short wind-up, the strike at 0.2 s, and the game glides back itself."""
    return lambda t: fn(line(t, (0, 0), (0.24, 0.4), (0.4, 0.58), (1, 1)))


def eyes(m, x, y, z, size, color, pupil="#120c08", joint="Head", glow=False, tall=1.0):
    for s, _ in SIDES:
        m.box(joint, (s * x, y, z), (size, size * tall, size * 0.6), color, glow=glow)
        if pupil:
            m.box(joint, (s * x, y, z - size * 0.3), (size * 0.42, size * 0.6 * tall, size * 0.12), pupil)


def step(t, sweep, duty, lift, roll=24):
    """The foot in one stride: on the ground it goes straight back at an even speed (so it never slides), then up and forward.
    `duty` is the share of the stride on the ground, `roll` how far the heel comes up behind."""
    t %= 1
    if t < duty:
        k = t / duty
        return (sweep * (k - 0.5), 0, -roll * max(0, (k - 0.72) / 0.28) ** 2 + 10 * max(0, 1 - k * 6))
    k = (t - duty) / (1 - duty)
    g = k * k * (3 - 2 * k)
    return (sweep * (0.5 - g), lift * math.sin(math.pi * k ** 0.85), line(k, (0, -roll), (0.35, -roll * 0.9), (0.75, 4), (1, 10)))


def seconds(m, speed, sweep, duty):
    """How long the stride takes for the ground to pass at `speed` blocks a second. The game plays both Walk and Run at
    (speed now) / (speed of the animal), so both are made for that one speed."""
    return sweep * m.k / (duty * speed)
