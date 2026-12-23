"""What is built in the sandpit (scripts/playground/sandpit.gd): a castle with a moat, a big lying cat
and a sea dragon. Each comes in five parts, in the order in which they are made; all parts of one
share a zero, in the middle of the pit on top of the sand, and look toward -Z. About 1.4 m wide.
"""
import numpy as np

from clay import Model

PAINTS = {
    "sand": ("eec37c", "c5925c"),
    "deep": ("bd874f", "99693f"),
    "red": ("e4574a", "b03a45"),
    "yellow": ("f8cf5c", "d9a03f"),
    "shell": ("fbe6da", "e0b3ad"),
    "water": ("8fcbd6", "5f9fb8"),
    "wood": ("c98f5c", "9a6442"),
    "leaf": ("8fbf6a", "5f9560"),
}
INK = {"ink": ("4a3230", "33222a")}


def _model(name, tris, cell=0.0115, ink=False):
    paints = dict(PAINTS)
    if ink:
        paints.pop("water")
        paints.update(INK)
    return Model("playground_sand_" + name, cell=cell, tris=tris, paints=paints)


def _way(angle):
    """Right-hand angle from the front (-Z) toward +X, in degrees."""
    a = np.radians(angle)
    return np.array([np.sin(a), 0.0, -np.cos(a)])


def shell(m, at, out, size=0.05, up=(0, 1, 0), paint="shell"):
    """A scallop with its hinge down, looking along `out`."""
    out = np.asarray(out, float) / np.linalg.norm(out)
    up = np.asarray(up, float)
    up = up - out * (up @ out)
    up /= np.linalg.norm(up)
    side = np.cross(up, out)
    at = np.asarray(at, float)
    edge = [at - up * size * 0.62 + side * size * 0.18, at - up * size * 0.62 - side * size * 0.18]
    for k in range(9):
        a = np.radians(-28 + (k / 8.0) * 236)
        r = size * (1.0 if k % 2 == 0 else 0.9)
        edge.append(at - side * np.cos(a) * r + up * np.sin(a) * r)
    m.fin(edge, paint, thick=size * 0.5, bow=at + out * size * 0.42 - up * size * 0.1)
    for a in (-52, -18, 18, 52):
        w = side * np.sin(np.radians(a)) + up * np.cos(np.radians(a))
        m.tube([at - up * size * 0.45 + out * size * 0.26, at + w * size * 0.42 + out * size * 0.34, at + w * size * 0.9 + out * size * 0.1],
               [size * 0.03, size * 0.045, size * 0.03], "shell" if paint != "shell" else "red", sides=4, per=2)


def star(m, at, out, size=0.06, paint="red"):
    out = np.asarray(out, float) / np.linalg.norm(out)
    up = np.array([0.15, 1.0, 0.1])
    up = up - out * (up @ out)
    up /= np.linalg.norm(up)
    side = np.cross(up, out)
    at = np.asarray(at, float)
    edge = []
    for k in range(10):
        a = np.radians(k * 36)
        r = size * (1.0 if k % 2 == 0 else 0.46)
        edge.append(at + up * np.cos(a) * r + side * np.sin(a) * r)
    m.fin(edge, paint, thick=size * 0.4, bow=at + out * size * 0.34)


def pennant(m, at, high, paint, way=(1, 0, 0.25), size=0.15):
    at = np.asarray(at, float)
    way = np.asarray(way, float) / np.linalg.norm(way)
    m.tube([at - (0, 0.05, 0), at + (0, high * 0.5, 0.002), at + (0, high, 0)], [0.0075, 0.007, 0.006], "wood", sides=6, per=2)
    m.bead(at + (0, high + 0.006, 0), 0.0125, "yellow", sides=8)
    top = at + (0, high - 0.008, 0)
    dip = np.array([0.0, -1.0, 0.0])
    curl = np.cross(way, dip)
    m.fin([top, top + way * size * 0.5 + dip * size * 0.10 + curl * size * 0.10, top + way * size + dip * size * 0.30 - curl * size * 0.06,
           top + way * size * 0.5 + dip * size * 0.44 + curl * size * 0.10, top + dip * size * 0.60], paint, thick=0.008,
          bow=top + way * size * 0.42 + dip * size * 0.28 + curl * size * 0.12)


def crown(m, at, wide, teeth, high=0.05, thick=0.036, paint="sand"):
    """The teeth on top of a tower."""
    for k in range(teeth):
        w = _way((k + 0.5) * 360.0 / teeth)
        p = np.asarray(at, float) + w * wide
        m.slab(p + (0, high * 0.42, 0), (np.pi * wide / teeth * 1.12, high, thick), paint, turn=(0, -(k + 0.5) * 360.0 / teeth, 0), soft=0.008, melt=0.006)


def pebbles(m, spots, seed=1):
    dice = np.random.default_rng(seed)
    for (x, z, y) in spots:
        s = dice.uniform(0.018, 0.030)
        m.bead((x, y, z), (s * 1.2, s * 0.75, s), ["shell", "wood", "leaf", "yellow"][dice.integers(0, 2)], turn=(0, dice.uniform(0, 180), 0), sides=8)


# ---------------------------------------------------------------- the castle

def castle_1():
    """The hill, the moat with its water, and the bank round it."""
    m = _model("castle_1", 2600, 0.014)
    m.drum((0, -0.10, 0), (0, 0.014, 0), 0.76, 0.76, "water", soft=0.004, melt=0.0)
    for k in range(26):
        a = k * 360.0 / 26
        w = _way(a)
        r = 0.775 + 0.014 * np.sin(k * 2.4)
        m.ball(w * r + (0, 0.004, 0), (0.082, 0.052 + 0.012 * np.sin(k * 1.7), 0.075), "sand", melt=0.05, turn=(0, -a, 0))
    m.drum((0, -0.10, 0), (0, 0.085, 0), 0.62, 0.545, "sand", soft=0.035, melt=0.02)
    for k in range(18):
        w = _way(k * 20 + 6)
        m.ball(w * 0.585 + (0, 0.0, 0), (0.07, 0.055, 0.05), "sand", melt=0.045, turn=(0, -k * 20, 0))
    # Prints of her hands where she patted it.
    for a in (62, 151, 208, 292):
        w = _way(a)
        m.ball(w * 0.50 + (0, 0.093, 0), (0.040, 0.012, 0.040), "deep", how="paint")
        for f in (-24, 0, 24):
            v = _way(a + f)
            m.ball(w * 0.50 + v * 0.058 + (0, 0.092, 0), (0.013, 0.014, 0.022), "deep", how="paint", turn=(0, -a - f, 0))
    return m


def castle_2():
    """The wall with its gate, and the bridge of ice cream sticks."""
    m = _model("castle_2", 3600, 0.0105)
    h, w = 0.36, 0.085
    for side in (-1, 1):
        m.slab((side * h, 0.17, 0), (w, 0.29, h * 2), "sand", soft=0.014, melt=0.012)
        for k in range(5):
            m.slab((side * h, 0.325, (k - 2) * 0.125), (w * 0.72, 0.07, 0.066), "sand", soft=0.010, melt=0.006)
    m.slab((0, 0.17, h), (h * 2, 0.29, w), "sand", soft=0.014, melt=0.012)
    m.slab((0, 0.185, -h), (h * 2, 0.32, w), "sand", soft=0.014, melt=0.012)
    for k in range(5):
        m.slab(((k - 2) * 0.125, 0.325, h), (0.066, 0.07, w * 0.72), "sand", soft=0.010, melt=0.006)
    # The gate house stands out a little.
    m.slab((0, 0.21, -h - 0.02), (0.30, 0.38, 0.125), "sand", soft=0.016, melt=0.014)
    for k in range(3):
        m.slab(((k - 1) * 0.105, 0.42, -h - 0.02), (0.058, 0.066, 0.095), "sand", soft=0.010, melt=0.006)
    m.slab((0, 0.125, -h - 0.10), (0.15, 0.19, 0.12), "deep", soft=0.004, how="cut", melt=0.004)
    m.drum((0, 0.215, -h - 0.17), (0, 0.215, -h - 0.03), 0.075, 0.075, "deep", soft=0.002, how="cut", melt=0.004)
    m.slab((0, 0.13, -h - 0.035), (0.152, 0.22, 0.03), "deep", soft=0.004, how="paint")
    m.drum((0, 0.215, -h - 0.055), (0, 0.215, -h - 0.02), 0.077, 0.077, "deep", soft=0.002, how="paint")
    # A band pressed into the wall.
    for side in (-1, 1):
        for k in range(6):
            m.ball((side * (h + w * 0.5), 0.235, (k - 2.5) * 0.105), (0.010, 0.016, 0.026), "deep", how="paint")
    # The bridge.
    for k in range(6):
        z = -0.475 - k * 0.062
        m.slab((0.004 * (-1) ** k, 0.088 - 0.0022 * k * k, z), (0.205 + 0.012 * (k % 2), 0.018, 0.052), "wood", turn=(4 + k * 1.5, (k % 3 - 1) * 4, 0), soft=0.007, melt=0.0)
    for side in (-1, 1):
        m.tube([(side * 0.105, 0.075, -0.44), (side * 0.108, 0.11, -0.62), (side * 0.112, 0.05, -0.84)], [0.010, 0.010, 0.010], "wood", sides=6)
    return m


def castle_3():
    """Four towers from the bucket."""
    m = _model("castle_3", 5200, 0.0115)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * 0.375, sz * 0.375
            tall = 0.46 if sz > 0 else 0.41
            m.drum((x, 0.02, z), (x, tall, z), 0.128, 0.108, "sand", soft=0.012, melt=0.012)
            m.ring((x, 0.05, z), 0.118, 0.030, "sand", melt=0.03)
            m.ring((x, tall - 0.028, z), 0.112, 0.020, "sand", melt=0.010)
            crown(m, (x, tall, z), 0.093, 6, 0.058, 0.040)
            for a in (0, 90, 180, 270):
                w = _way(a + 45 * sx * sz)
                m.ball(np.array((x, tall * 0.60, z)) + w * 0.118, (0.022, 0.044, 0.020), "deep", turn=(0, -a - 45 * sx * sz, 0), how="paint")
            m.ring((x, tall * 0.33, z), 0.123, 0.0075, "deep", how="paint")
    return m


def castle_4():
    """The great tower with a roof of dribbled sand."""
    m = _model("castle_4", 4200, 0.0115)
    m.drum((0, 0.03, 0), (0, 0.62, 0), 0.215, 0.165, "sand", soft=0.014, melt=0.012)
    m.ring((0, 0.60, 0), 0.170, 0.024, "sand", melt=0.012)
    crown(m, (0, 0.625, 0), 0.158, 8, 0.062, 0.044)
    m.drum((0, 0.58, 0), (0, 0.80, 0), 0.108, 0.094, "sand", soft=0.010, melt=0.010)
    # Round and round, as it runs between the fingers.
    for k in range(40):
        t = k / 39.0
        a = t * 5.2 * 360.0
        r = 0.104 * (1.0 - t) ** 0.85
        y = 0.81 + 0.235 * t
        b = 0.036 * (1.0 - t) + 0.013
        m.ball(_way(a) * r + (0, y, 0), (b, b * 0.9, b), "sand", melt=0.014)
    m.drum((0, 0.78, 0), (0, 0.98, 0), 0.10, 0.02, "sand", soft=0.01, melt=0.02)
    for a in (0, 120, 240):
        w = _way(a)
        m.ball(w * 0.186 + (0, 0.45, 0), (0.030, 0.060, 0.026), "deep", turn=(0, -a, 0), how="paint")
        w = _way(a + 60)
        m.ball(w * 0.190 + (0, 0.40, 0), (0.030, 0.060, 0.026), "deep", turn=(0, -a - 60, 0), how="paint")
        w = _way(a + 20)
        m.ball(w * 0.10 + (0, 0.70, 0), (0.018, 0.034, 0.022), "deep", turn=(0, -a - 20, 0), how="paint")
    m.ring((0, 0.53, 0), 0.176, 0.0075, "deep", how="paint")
    return m


def castle_5():
    """Flags, shells, a starfish and a boat."""
    m = _model("castle_5", 1500, 0.012)
    pennant(m, (0, 1.03, 0), 0.22, "red", (1, 0, 0.3), 0.21)
    pennant(m, (-0.375, 0.42, -0.375), 0.20, "yellow", (1, 0, 0.3), 0.13)
    pennant(m, (0.375, 0.42, -0.375), 0.20, "red", (1, 0, 0.3), 0.13)
    pennant(m, (-0.375, 0.47, 0.375), 0.20, "red", (1, 0, 0.3), 0.13)
    pennant(m, (0.375, 0.47, 0.375), 0.20, "yellow", (1, 0, 0.3), 0.13)
    shell(m, (0, 0.335, -0.452), (0, 0.1, -1), 0.050)
    for side in (-1, 1):
        shell(m, (side * 0.205, 0.225, -0.418), (0, 0.05, -1), 0.040, paint="shell")
        shell(m, (side * 0.418, 0.215, 0.0), (side, 0.05, 0), 0.050, paint="yellow")
        shell(m, (side * 0.17, 0.115, -0.505), (side * 0.3, 0.9, -0.8), 0.036, paint="shell")
    star(m, (0.0, 0.33, -0.193), (0, 0.06, -1), 0.062, "red")
    star(m, (0.0, 0.20, 0.418), (0, 0.06, 1), 0.066, "red")
    spots = []
    for k in range(17):
        a = 25 + k * 310.0 / 16
        w = _way(a) * (0.80 + 0.02 * np.sin(k * 3.1))
        spots.append((w[0], w[2], 0.055))
    pebbles(m, spots, 4)
    # A leaf sails in the moat.
    w = _way(52) * 0.685
    m.fin([w + (-0.085, 0.030, -0.03), w + (-0.03, 0.036, -0.062), w + (0.05, 0.036, -0.02), w + (0.09, 0.034, 0.052), w + (0.02, 0.036, 0.066), w + (-0.05, 0.036, 0.03)],
          "leaf", thick=0.008, bow=w + (0, 0.018, 0))
    m.tube([w + (0, 0.02, 0), w + (0, 0.13, 0)], [0.004, 0.003], "wood", sides=5, per=1)
    m.fin([w + (0.0, 0.125, 0), w + (0.055, 0.075, 0.03), w + (0.0, 0.045, 0)], "shell", thick=0.004)
    return m


# ---------------------------------------------------------------- the cat

def cat_1():
    """Its body, like a warm loaf."""
    m = _model("cat_1", 2200, 0.0125, True)
    m.ball((0.14, 0.13, 0.10), (0.50, 0.27, 0.34), "sand", melt=0.05)
    m.ball((-0.20, 0.17, 0.02), (0.27, 0.25, 0.27), "sand", melt=0.06)
    m.ball((0.42, 0.13, -0.02), (0.235, 0.22, 0.25), "sand", melt=0.035)
    m.ball((0.10, -0.03, 0.02), (0.72, 0.085, 0.50), "sand", melt=0.06)
    for k in range(4):
        x = 0.06 + k * 0.135
        m.rope([(x, 0.385 - 0.02 * k, 0.30), (x + 0.01, 0.41 - 0.02 * k, 0.10), (x, 0.36 - 0.02 * k, -0.10), (x - 0.02, 0.27 - 0.02 * k, -0.24)], [0.010, 0.024, 0.020, 0.008], "deep", how="paint")
    m.slice((0, -0.06, 0), (0, -1, 0))
    return m


HEAD = np.array((-0.29, 0.50, -0.17))


def cat_2():
    """Its head."""
    m = _model("cat_2", 2200, 0.011, True)
    m.ball(HEAD, (0.262, 0.222, 0.215), "sand", melt=0.04)
    for side in (-1, 1):
        a = HEAD + (side * 0.152, 0.125, 0.02)
        b = HEAD + (side * 0.215, 0.292, 0.035)
        m.roll(a, b, 0.088, 0.016, "sand", melt=0.05, flat=((0, 0.12, 1), 0.62))
        m.roll(a + (side * 0.012, 0.018, -0.042), b + (side * -0.006, -0.055, -0.026), 0.050, 0.010, "deep", how="paint")
        m.ball(HEAD + (side * 0.076, -0.072, -0.180), (0.092, 0.074, 0.062), "sand", melt=0.035)
        for k in range(2):
            y = -0.012 - k * 0.055
            m.rope([HEAD + (side * 0.262, y, -0.03), HEAD + (side * 0.225, y - 0.008, -0.115), HEAD + (side * 0.19, y - 0.02, -0.15)], [0.012, 0.017, 0.006], "deep", how="paint")
    for x in (-0.075, 0.0, 0.075):
        long = 0.11 if x == 0 else 0.075
        m.rope([HEAD + (x, 0.225, -0.02), HEAD + (x, 0.215, -0.09), HEAD + (x, 0.205 - long, -0.165)], [0.012, 0.019, 0.007], "deep", how="paint")
    return m


def cat_3():
    """Its paws and its tail, round the front."""
    m = _model("cat_3", 2000, 0.011, True)
    for x, z in ((-0.40, -0.40), (-0.175, -0.425)):
        m.ball((x, 0.035, z), (0.092, 0.075, 0.135), "sand", melt=0.02)
        for k in (-1, 1):
            m.rope([(x + k * 0.028, 0.10, z - 0.075), (x + k * 0.030, 0.072, z - 0.118), (x + k * 0.030, 0.03, z - 0.138)], [0.005, 0.0085, 0.005], "deep", how="paint")
    m.rope([(0.60, 0.05, 0.12), (0.74, 0.055, -0.10), (0.66, 0.06, -0.34), (0.42, 0.062, -0.44), (0.16, 0.066, -0.43), (0.02, 0.085, -0.46)], [0.075, 0.078, 0.080, 0.080, 0.078, 0.070], "sand", melt=0.02)
    for t in ((0.705, -0.23, 40), (0.545, -0.415, 70), (0.34, -0.445, 92)):
        m.ring((t[0], 0.062, t[1]), 0.080, 0.017, "deep", turn=(90, -t[2] + 90, 0), how="paint")
    return m


def cat_4():
    """Its face: pebbles, a shell and straws."""
    m = _model("cat_4", 900, 0.010, True)
    for side in (-1, 1):
        e = HEAD + (side * 0.105, 0.025, -0.196)
        m.bead(e, (0.030, 0.036, 0.020), "ink", sides=14, turn=(0, side * -14, 0))
        m.bead(e + (-0.010, 0.013, -0.017), (0.0085, 0.0095, 0.005), "shell", sides=8)
        for k in range(3):
            y = -0.060 - 0.024 * k
            m.tube([HEAD + (side * 0.125, y, -0.225), HEAD + (side * 0.225, y + 0.026 - 0.016 * k, -0.262), HEAD + (side * 0.345, y + 0.030 - 0.036 * k, -0.235)],
                   [0.0055, 0.0045, 0.003], "yellow", sides=5, per=2)
        m.tube([HEAD + (0.0, -0.062, -0.236), HEAD + (side * 0.022, -0.090, -0.242), HEAD + (side * 0.060, -0.082, -0.236)], [0.006, 0.007, 0.005], "ink", sides=5)
    m.bead(HEAD + (0, -0.040, -0.240), (0.026, 0.018, 0.016), "red", sides=12)
    # Its necklace.
    for k in range(9):
        t = (k - 4) / 4.0
        p = np.array((-0.29 + 0.235 * np.sin(t * 1.35), 0.262 - 0.075 * np.cos(t * 1.35), -0.11 - 0.225 * np.cos(t * 1.35)))
        if k % 2 == 0:
            shell(m, p, (np.sin(t * 1.35), 0.2, -np.cos(t * 1.35)), 0.044, paint="shell" if k % 4 == 0 else "yellow")
        else:
            m.bead(p, 0.019, "red", sides=9)
    return m


def cat_5():
    """The bucket for a hat, with a flower in it."""
    m = _model("cat_5", 1500, 0.0095, True)
    lean = np.array((0.16, 1.0, 0.05))
    lean /= np.linalg.norm(lean)
    at = HEAD + (0.012, 0.185, 0.0)
    m.drum(at, at + lean * 0.165, 0.118, 0.088, "red", soft=0.010, melt=0.0)
    m.drum(at - lean * 0.002, at + lean * 0.024, 0.129, 0.127, "yellow", soft=0.010, melt=0.0)
    side = np.cross(lean, (0, 0, 1))
    side /= np.linalg.norm(side)
    front = np.cross(side, lean)
    pts = [at + side * 0.128 + lean * 0.015, at + side * 0.10 - front * -0.108 + lean * 0.05, at + front * 0.150 + lean * 0.062, at - side * 0.10 + front * 0.108 + lean * 0.05, at - side * 0.128 + lean * 0.015]
    m.tube(pts, [0.007] * 5, "shell", sides=6, per=4)
    star(m, at + lean * 0.095 - front * 0.106, -front + lean * 0.18, 0.046, "yellow")
    # A daisy stuck in the top.
    root = at + lean * 0.16 + side * 0.03
    top = root + lean * 0.15 + side * 0.05
    m.tube([root, (root + top) / 2 + side * -0.012, top], [0.005, 0.005, 0.004], "leaf", sides=5)
    for k in range(8):
        a = np.radians(k * 45)
        w = side * np.cos(a) + lean * np.sin(a)
        v = -side * np.sin(a) + lean * np.cos(a)
        n = -front
        m.fin([top + w * 0.014, top + w * 0.040 + v * 0.014 + n * 0.006, top + w * 0.058 + n * 0.004, top + w * 0.040 - v * 0.014 + n * 0.006], "shell", thick=0.005)
    m.bead(top - front * 0.006, (0.017, 0.017, 0.011), "yellow", sides=9)
    # A leaf bed for its paws, and a fish of shells.
    f = np.array((-0.62, 0.035, -0.46))
    m.fin([f + (-0.10, 0, 0.0), f + (-0.04, 0.004, -0.045), f + (0.05, 0.004, -0.032), f + (0.09, 0.002, 0.0), f + (0.135, 0.004, -0.045), f + (0.14, 0.004, 0.040), f + (0.09, 0.002, 0.004), f + (0.05, 0.004, 0.036), f + (-0.04, 0.004, 0.046)],
          "red", thick=0.016, bow=f + (-0.01, 0.022, 0.0))
    m.bead(f + (-0.062, 0.016, -0.004), 0.008, "ink", sides=8)
    return m


# ---------------------------------------------------------------- the sea dragon

def _hump(m, points, thick, teeth, paint="sand"):
    m.rope(points, thick, paint, melt=0.03, per=7)


def _teeth(m, points, thick, many, high, skip=0.12):
    """A comb along the back of a hump."""
    from clay import curve
    line = curve(np.column_stack([np.asarray(points, float), np.asarray(thick, float)]), 12)
    n = len(line)
    for k in range(many):
        i = int((skip + (1 - 2 * skip) * k / max(many - 1, 1)) * (n - 1))
        way = line[min(i + 1, n - 1)][:3] - line[max(i - 1, 0)][:3]
        way /= np.linalg.norm(way)
        out = np.cross(np.cross(way, (0, 1, 0)), way)
        out = out / max(np.linalg.norm(out), 1e-6)
        if out[1] < 0:
            out = -out
        size = high * (0.65 + 0.35 * np.sin(np.pi * (k + 0.5) / many))
        base = line[i][:3] + out * line[i][3] * 0.82
        m.roll(base, base + out * size - way * size * 0.25, size * 0.50, 0.010, "deep", melt=0.010, flat=(np.cross(way, out), 0.45))


H1 = [(-0.20, -0.10, 0.06), (-0.10, 0.17, 0.07), (0.08, 0.31, 0.09), (0.27, 0.17, 0.12), (0.36, -0.10, 0.14)]
T1 = [0.150, 0.150, 0.155, 0.145, 0.135]
H2 = [(0.46, -0.08, 0.13), (0.53, 0.09, 0.09), (0.645, 0.165, 0.03), (0.75, 0.09, -0.03), (0.80, -0.08, -0.06)]
T2 = [0.100, 0.104, 0.106, 0.098, 0.090]
NECK = [(-0.40, -0.10, 0.02), (-0.44, 0.10, -0.01), (-0.44, 0.30, -0.05), (-0.42, 0.47, -0.10), (-0.46, 0.60, -0.17)]
TN = [0.150, 0.132, 0.112, 0.098, 0.092]


def _swell(m, at, wide):
    """The sand heaps up where it dives."""
    for k in range(12):
        w = _way(k * 30)
        m.ball(np.array((at[0], -0.012, at[1])) + w * wide, (0.062, 0.045, 0.055), "sand", melt=0.05, turn=(0, -k * 30, 0))


def dragon_1():
    """The first hump."""
    m = _model("dragon_1", 2300, 0.012, True)
    _hump(m, H1, T1, 5)
    _teeth(m, H1, T1, 6, 0.105)
    _swell(m, (-0.21, 0.06), 0.165)
    _swell(m, (0.375, 0.145), 0.155)
    m.slice((0, -0.06, 0), (0, -1, 0))
    return m


def dragon_2():
    """The second hump and the tip of its tail."""
    m = _model("dragon_2", 2300, 0.011, True)
    _hump(m, H2, T2, 4)
    _teeth(m, H2, T2, 5, 0.078)
    tail = [(0.93, -0.08, -0.10), (0.965, 0.08, -0.13), (0.985, 0.20, -0.17)]
    m.rope(tail, [0.066, 0.054, 0.034], "sand", melt=0.03, per=6)
    for side in (-1, 1):
        m.roll((0.985, 0.20, -0.17), (0.985 + side * 0.085, 0.315, -0.17 + side * 0.06), 0.040, 0.012, "sand", melt=0.02, flat=((0.6, 0, 1), 0.5))
    _swell(m, (0.945, -0.105), 0.085)
    m.slice((0, -0.06, 0), (0, -1, 0))
    return m


def dragon_3():
    """Its long neck and its head."""
    m = _model("dragon_3", 2600, 0.011, True)
    m.rope(NECK, TN, "sand", melt=0.03, per=7)
    h = np.array((-0.50, 0.70, -0.24))
    m.ball(h, (0.138, 0.122, 0.150), "sand", melt=0.05)
    m.ball(h + (-0.045, -0.045, -0.150), (0.105, 0.078, 0.110), "sand", melt=0.05)
    m.ball(h + (0.055, 0.075, -0.06), (0.052, 0.050, 0.055), "sand", melt=0.02)
    m.ball(h + (-0.105, 0.062, -0.045), (0.052, 0.050, 0.055), "sand", melt=0.02)
    for side, x in ((1, 0.075), (-1, -0.095)):
        a = h + (x, 0.09, 0.05)
        m.roll(a, a + (side * 0.045, 0.130, 0.055), 0.036, 0.014, "deep", melt=0.012)
    m.rope([h + (-0.135, -0.065, -0.185), h + (-0.055, -0.085, -0.262), h + (0.045, -0.060, -0.195), h + (0.085, -0.035, -0.12)], [0.007, 0.0095, 0.0095, 0.007], "deep", how="paint")
    _swell(m, (-0.40, 0.02), 0.165)
    m.slice((0, -0.06, 0), (0, -1, 0))
    return m


def dragon_4():
    """The comb of its neck and its fins."""
    m = _model("dragon_4", 1800, 0.0105, True)
    from clay import curve
    line = curve(np.column_stack([np.asarray(NECK, float), np.asarray(TN, float)]), 12)
    for k in range(6):
        i = int((0.30 + 0.62 * k / 5) * (len(line) - 1))
        back = np.array((0.42, 0.10, 0.90))
        back /= np.linalg.norm(back)
        base = line[i][:3] + back * line[i][3] * 0.80
        size = 0.088 - 0.006 * k
        m.roll(base, base + back * size + (0, size * 0.55, 0), size * 0.52, 0.010, "deep", melt=0.008)
    for side, x, z in ((-1, -0.575, 0.02), (1, -0.27, -0.10)):
        a = np.array((x, 0.05, z))
        m.roll(a, a + (side * 0.165, 0.075, -0.02), 0.070, 0.022, "sand", melt=0.02, flat=((0, 1, 0.2), 0.42))
    # The waves it makes.
    for (x, z, r) in ((0.08, 0.09, 0.44), (-0.42, 0.0, 0.33)):
        for k in range(7):
            a = 118 + k * 21
            w = _way(a)
            m.ball(np.array((x, -0.004, z)) + w * r, (0.060, 0.030, 0.020), "sand", melt=0.03, turn=(0, -a, 0))
    return m


def dragon_5():
    """Eyes of pebbles, a wreath of leaves, shells on its sides."""
    m = _model("dragon_5", 1100, 0.010, True)
    h = np.array((-0.50, 0.70, -0.24))
    for x, y in ((0.063, 0.085), (-0.113, 0.072)):
        e = h + (x, y, -0.108)
        m.bead(e, (0.027, 0.032, 0.017), "ink", sides=12)
        m.bead(e + (-0.008, 0.012, -0.014), (0.0080, 0.009, 0.005), "shell", sides=8)
    for x in (-0.085, -0.005):
        m.bead(h + (x, -0.015, -0.252), (0.010, 0.012, 0.007), "ink", sides=8)
    # A flower behind its ear, leaves round its neck.
    from clay import curve
    c = np.array((-0.44, 0.30, -0.05))
    for k in range(11):
        a = k * 360.0 / 11
        w = _way(a)
        p = c + w * 0.118 + (0, 0.018 * np.cos(np.radians(a)), 0)
        t = np.cross(w, (0, 1, 0))
        m.fin([p - t * 0.012, p + w * 0.036 + t * 0.020 - (0, 0.030, 0), p + w * 0.056 - (0, 0.078, 0), p + w * 0.030 - t * 0.024 - (0, 0.034, 0)], "leaf" if k % 3 else "yellow", thick=0.006)
    f = h + (0.105, 0.115, -0.005)
    n = np.array((0.35, 0.25, -0.9))
    n /= np.linalg.norm(n)
    u = np.cross(n, (1, 0, 0))
    u /= np.linalg.norm(u)
    v = np.cross(n, u)
    for k in range(6):
        a = np.radians(k * 60)
        w = u * np.cos(a) + v * np.sin(a)
        q = -u * np.sin(a) + v * np.cos(a)
        m.fin([f + w * 0.012, f + w * 0.042 + q * 0.022 + n * 0.008, f + w * 0.066, f + w * 0.042 - q * 0.022 + n * 0.008], "red", thick=0.006)
    m.bead(f + n * 0.008, 0.017, "yellow", sides=9)
    for (x, y, z) in ((-0.075, 0.20, -0.08), (0.08, 0.27, -0.075), (0.235, 0.18, -0.03)):
        shell(m, (x, y, z), (0, 0.25, -1), 0.046, paint="shell")
    for (x, y, z) in ((0.565, 0.10, -0.03), (0.68, 0.12, -0.08)):
        shell(m, (x, y, z), (-0.2, 0.25, -1), 0.036, paint="yellow")
    pennant(m, (0.08, 0.545, 0.09), 0.18, "red", (1, 0, 0.3), 0.15)
    star(m, (-0.70, 0.030, -0.42), (0, 1, -0.2), 0.062, "red")
    shell(m, (0.35, 0.03, -0.38), (0, 1, -0.4), 0.046)
    return m


def hole():
    """What the kitten digs: a hole under its nose and a heap behind it."""
    m = _model("hole", 420, 0.013)
    m.ring((0, -0.012, -0.20), 0.128, 0.038, "sand", melt=0.02)
    for k in range(9):
        w = _way(k * 40 + 10) * 0.135
        m.ball((w[0], 0.0, w[2] - 0.20), (0.045, 0.028 + 0.008 * np.sin(k * 2.2), 0.040), "sand", melt=0.03)
    m.drum((0, -0.05, -0.20), (0, 0.006, -0.20), 0.105, 0.105, "deep", soft=0.004, melt=0.0)
    m.ball((0.03, 0.0, 0.46), (0.17, 0.085, 0.13), "sand", melt=0.03)
    m.ball((-0.10, 0.0, 0.40), (0.10, 0.045, 0.09), "sand", melt=0.04)
    m.ball((0.15, 0.0, 0.38), (0.07, 0.030, 0.06), "sand", melt=0.04)
    m.slice((0, -0.05, 0), (0, -1, 0))
    return m


MODELS = {"playground_sand_hole": hole}
for _what, _parts in (("castle", (castle_1, castle_2, castle_3, castle_4, castle_5)), ("cat", (cat_1, cat_2, cat_3, cat_4, cat_5)),
                      ("dragon", (dragon_1, dragon_2, dragon_3, dragon_4, dragon_5))):
    for _k, _make in enumerate(_parts):
        MODELS["playground_sand_%s_%d" % (_what, _k + 1)] = _make
