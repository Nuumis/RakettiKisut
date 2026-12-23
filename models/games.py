"""Models of the games (scripts/games.gd): the football field, mölkky, skipping stones and
hopscotch. Make them with: python models/make_models.py GODOT games"""
import numpy as np

from clay import Model, turned

F = np.float32
rng = np.random.default_rng(5)

# The colours of the games, each [lit, shade].
WHITE = ("fffbe2", "e0d3a8")
PAINT_RED = ("d9434a", "a52b3a")
RED = ("da2c38", "a31f33")
WOOD = ("b98256", "8a5a3c")
WOOD_PALE = ("d9ac74", "ac7c4e")
WOOD_DARK = ("8a5b3d", "5f3c2a")
COFFEE = ("5a3a2c", "3d251c")
ROPE = ("ecd9a4", "bfa26c")
TURF = ("3d8b68", "226f54")
WILLOW = ("87c38f", "549971")
LEMON = ("f4e58e", "cfb45a")
CREAM = ("f8ecc4", "d8bf8e")
PINK = ("f4b0a4", "d98982")
BRASS = ("f0c75e", "c4953a")
STONE = ("d2cba6", "a39c7d")
DENIM = ("6f93b0", "4a6c88")
GLASS = ("5f7f96", "3c5872")
LEAF = ("6fb074", "428a5e")


def jitter(much):
    return float(rng.uniform(-much, much))


def plank(m, a, b, wide, thick, paint, up=(0, 1, 0), soft=0.010, melt=0.0, slip=0.0):
    """A board from `a` to `b` (the middles of its ends); `up` is the way its broad side looks."""
    a, b, up = np.asarray(a, F), np.asarray(b, F), np.asarray(up, F)
    way = b - a
    long = float(np.linalg.norm(way))
    way = way / long
    up = up - way * float(up @ way)
    up = up / np.linalg.norm(up)
    side = np.cross(way, up)
    axes = np.stack([side, up, way], 1)            # local x, y, z
    half = np.array([wide, thick, long + slip], F) * 0.5
    middle = (a + b) * 0.5
    soft = min(soft, float(half.min()) * 0.98)

    def far(p):
        q = np.abs((p - middle) @ axes) - (half - soft)
        return np.linalg.norm(np.maximum(q, 0.0), axis=1) + np.minimum(q.max(axis=1), 0.0) - soft
    reach = np.abs(axes) @ half
    return m.shape(far, middle - reach, middle + reach, paint, melt=melt)


def wrap(m, at, way, wide, thick, turns, paint, gap=1.7):
    """Rope wound round a pole: `turns` rings side by side along `way`."""
    way = np.asarray(way, F) / np.linalg.norm(way)
    # The ring lies flat round y; turn y to `way`.
    pitch = np.degrees(np.arccos(np.clip(way[1], -1, 1)))
    yaw = np.degrees(np.arctan2(way[0], way[2]))
    for k in range(turns):
        off = (k - (turns - 1) * 0.5) * thick * gap
        m.ring(np.asarray(at, F) + way * off, wide, thick, paint, melt=0.004, turn=(pitch, yaw, 0))


def ear(m, at, wide, high, thick, outer, inner, turn=(0, 0, 0), melt=0.01):
    """A cat's ear: a rounded triangle that stands at `at`, hollow and pink in front."""
    at, r = np.asarray(at, F), turned(turn)

    def shape(w, h, t, z, lift):
        def far(p):
            q = (p - at) @ r
            y = q[:, 1] - lift
            x = np.abs(q[:, 0])
            # Two bowed sides that meet at the tip.
            k = np.clip(y / h, -0.2, 1.0)
            edge = w * 0.5 * (1.0 - k) ** 0.82 if False else w * 0.5 * np.maximum(1.0 - k, 0.0) ** 0.85
            slope = 1.0 / np.sqrt(1.0 + (w * 0.5 / h) ** 2)
            d = (x - edge) * slope
            d = np.maximum(d, y - h)
            d = np.maximum(d, -(y + h * 0.2))
            return np.sqrt(np.maximum(d + 0.02, 0) ** 2 + np.maximum(np.abs(q[:, 2] - z) - t * 0.5 + 0.02, 0) ** 2) - 0.02
        return far
    big = max(wide, high) * 1.3
    m.shape(shape(wide, high, thick, 0.0, 0.0), at - big, at + big, outer, melt=melt)
    m.shape(shape(wide * 0.58, high * 0.62, thick, -thick * 0.62, high * 0.1), at - big, at + big, inner, how="paint")


# ------------------------------------------------------------ football

GOAL_WIDE = 1.25     # from the middle to the post
GOAL_HIGH = 1.30
GOAL_DEEP = 0.95


def goal():
    m = Model("game_goal", cell=0.0185, tris=2600, paints={"white": WHITE, "red": PAINT_RED, "wood": WOOD, "rope": ROPE, "pink": PINK, "stone": STONE})

    def side(s):
        x = s * GOAL_WIDE
        # A post that is a little bowed, on a stone.
        m.rope([(x + s * 0.012, -0.12, 0), (x, 0.35, 0.004), (x - s * 0.010, 0.85, 0), (x + s * 0.004, GOAL_HIGH + 0.07, 0)], [0.058, 0.054, 0.050, 0.047], "white", melt=0.0)
        m.ball((x, GOAL_HIGH + 0.085, 0), (0.062, 0.050, 0.062), "red", melt=0.008)
        m.ball((x + s * 0.02, -0.01, 0.0), (0.15, 0.075, 0.14), "stone", melt=0.01, turn=(0, 30 * s, 0))
        # Two red rings.
        for y, h in ((0.30, 0.07), (0.44, 0.03)):
            m.drum((x, y - h * 0.5, 0), (x, y + h * 0.5, 0), 0.08, paint="red", how="paint")
        # The pole that holds the net, down to the ground behind.
        m.rope([(x, GOAL_HIGH - 0.02, 0.03), (x + s * 0.006, 0.72, 0.44), (x, 0.03, GOAL_DEEP + 0.02)], [0.028, 0.026, 0.026], "wood", melt=0.0)
        m.ball((x, 0.0, GOAL_DEEP + 0.03), (0.055, 0.07, 0.055), "wood", melt=0.01)
        # Rope round the corner.
        wrap(m, (x, GOAL_HIGH - 0.075, 0), (0, 1, 0), 0.058, 0.0135, 3, "rope")
        wrap(m, (x - s * 0.10, GOAL_HIGH, 0), (1, 0, 0), 0.053, 0.0135, 3, "rope")
        # An ear: the goal is the head of a big white cat.
        ear(m, (s * 0.90, GOAL_HIGH + 0.025, 0.0), 0.42, 0.36, 0.062, "white", "pink", (0, 0, -9 * s), melt=0.012)
    m.both(side)
    m.rope([(-GOAL_WIDE - 0.10, GOAL_HIGH + 0.012, 0), (-0.6, GOAL_HIGH - 0.004, 0), (0.0, GOAL_HIGH - 0.014, 0), (0.6, GOAL_HIGH - 0.002, 0), (GOAL_WIDE + 0.10, GOAL_HIGH + 0.008, 0)],
           [0.046, 0.048, 0.048, 0.048, 0.046], "white", melt=0.006)
    m.drum((-0.17, GOAL_HIGH - 0.012, 0), (0.17, GOAL_HIGH - 0.012, 0), 0.08, paint="red", how="paint")
    # The bar on the ground behind.
    m.rope([(-GOAL_WIDE, 0.035, GOAL_DEEP + 0.02), (0.0, 0.03, GOAL_DEEP + 0.035), (GOAL_WIDE, 0.035, GOAL_DEEP + 0.02)], [0.028, 0.030, 0.028], "wood", melt=0.0)
    return m


def ball_panels():
    """The middles of the 12 five-sided and the 20 six-sided patches of a football."""
    g = (1 + 5 ** 0.5) / 2
    five = []
    for a in (-1, 1):
        for b in (-g, g):
            five += [(0, a, b), (a, b, 0), (b, 0, a)]
    five = np.array(five, F)
    six = []
    for i in range(12):
        for j in range(i + 1, 12):
            for k in range(j + 1, 12):
                if max(np.linalg.norm(five[i] - five[j]), np.linalg.norm(five[j] - five[k]), np.linalg.norm(five[i] - five[k])) < 2.1:
                    six.append(five[i] + five[j] + five[k])
    five /= np.linalg.norm(five, axis=1, keepdims=True)
    six = np.array(six, F)
    six /= np.linalg.norm(six, axis=1, keepdims=True)
    return five, six


FIVE, SIX = ball_panels()


def patches(d):
    """For directions `d`: is it on a five-sided patch, and how far is the seam (about, in radians)?"""
    a = d @ FIVE.T
    b = d @ SIX.T
    # The seams are where the patches meet: the five-sided ones are smaller.
    a = np.sort(np.arccos(np.clip(a, -1, 1)) + 0.054, axis=1)
    b = np.sort(np.arccos(np.clip(b, -1, 1)), axis=1)
    near5, near6, next6 = a[:, 0], b[:, 0], b[:, 1]
    on_five = near5 < near6
    seam = np.where(on_five, near6 - near5, np.minimum(near5 - near6, next6 - near6)) * 0.62
    return on_five, seam


HOUSE_R = 1.5
HOUSE_Y = 1.16
# How the ball lies: two of its dark patches look out over the field like eyes, `EYES_UP` degrees up.
EYES_UP = 21.0


def _ball_turn():
    """Turns the patches so that two five-sided ones are left and right of the front (-Z), a little up."""
    a, b = FIVE[0], None
    for other in FIVE[1:]:
        if float(a @ other) > 0.4:
            b = other
            break
    front = a + b
    front /= np.linalg.norm(front)
    right = b - a
    right /= np.linalg.norm(right)
    up = np.cross(right, front)
    # Rows: where the front, the side and the up of the patches come to lie.
    t = np.radians(EYES_UP)
    f2, u2, r2 = np.array((0, np.sin(t), -np.cos(t))), np.array((0, np.cos(t), np.sin(t))), np.array((1.0, 0, 0))
    if float(np.cross(r2, f2) @ u2) < 0:
        r2 = -r2
    return (np.outer(front, f2) + np.outer(right, r2) + np.outer(up, u2)).astype(F)


BALL_TURN = _ball_turn()


def eye(s):
    """The middle of the dark patch on this side, as a way from the middle of the ball."""
    t, e = np.radians(EYES_UP), np.radians(31.72)
    f2 = np.array((0, np.sin(t), -np.cos(t)))
    return np.array((s * np.sin(e), 0, 0)) + f2 * np.cos(e)


def ball_house():
    """The house of the balls: a giant football with a cat's ears, and two dark patches for its eyes."""
    m = Model("game_ball_house", cell=0.043, tris=4600, paints={"cream": CREAM, "coffee": ("7a5340", "543629"), "seam": ("c9a368", "9c7742"), "pink": PINK})
    c = np.array((0, HOUSE_Y, 0), F)

    def dirs(p):
        q = p - c
        r = np.linalg.norm(q, axis=1)
        return (q / np.maximum(r, 1e-5)[:, None]) @ BALL_TURN.T, r

    def skin(p):
        d, r = dirs(p)
        _, seam = patches(d)
        # Every patch is stuffed: it swells between its seams.
        return (r - (HOUSE_R + 0.035 - 0.085 * np.exp(-(seam / 0.055) ** 2))) * 0.9
    box = np.full(3, HOUSE_R + 0.1, F)
    m.shape(skin, c - box, c + box, "cream", melt=0.0)

    def fives(p):
        d, r = dirs(p)
        on, seam = patches(d)
        return np.where(on, -seam, seam) * HOUSE_R
    m.shape(fives, c - box, c + box, "coffee", how="paint")

    def seams(p):
        d, r = dirs(p)
        _, seam = patches(d)
        return np.where(r > HOUSE_R + 0.14, 1.0, seam * HOUSE_R - 0.030)
    m.shape(seams, c - box, c + box, "seam", how="paint")

    def side(s):
        at = (s * 0.80, HOUSE_Y + 1.17, 0.02)
        ear(m, at, 0.86, 0.74, 0.22, "coffee", "pink", (0, 14 * s, -30 * s), melt=0.10)
        m.ball((s * 0.98, HOUSE_Y + 1.62, 0.02), (0.34, 0.42, 0.3), "coffee", how="paint", turn=(0, 0, -30 * s))
    m.both(side)

    def inner(s):
        # (The pink again, over the dark of the ear.)
        r = turned((0, 14 * s, -30 * s))
        at = np.array((s * 0.80, HOUSE_Y + 1.17, 0.02), F)

        def far(p):
            q = (p - at) @ r
            k = np.clip((q[:, 1] - 0.20) / 0.44, -0.2, 1.0)
            return np.maximum(np.maximum(np.abs(q[:, 0]) - 0.235 * np.maximum(1 - k, 0) ** 0.85, 0.20 - q[:, 1]), q[:, 2] + 0.05)
        m.shape(far, at - 1.0, at + 1.0, "pink", how="paint")
    m.both(inner)
    m.slice((0, -0.14, 0), (0, -1, 0))
    return m


def on_house(x, y, out=0.0):
    """The place on the front of the ball house at `x` to the side and `y` up."""
    r = HOUSE_R + out
    return -float(np.sqrt(max(r * r - x * x - (y - HOUSE_Y) ** 2, 0.0)))


def ball_house_wood():
    """What is made of wood on it: the door, the two round windows and the chute the balls come out of."""
    m = Model("game_ball_house_wood", cell=0.0195, tris=5200, paints={"wood": WOOD, "pale": WOOD_PALE, "dark": WOOD_DARK, "door": TURF, "red": RED, "brass": BRASS,
                                                                     "leaf": LEAF, "glass": ("fbe08a", "e8b95a")})
    front = -1.60
    # The door: an arch of thick wood that comes out of the ball, with the door in it.
    hx, top = 0.40, 0.60

    def arch(w, h, z0, z1, r_soft):
        def far(p):
            x, y = np.abs(p[:, 0]), p[:, 1]
            d = np.where(y > h, np.sqrt(x ** 2 + (y - h) ** 2) - w, np.maximum(x - w, -y - 0.3))
            z = np.maximum(p[:, 2] - z1, z0 - p[:, 2])
            return np.sqrt(np.maximum(d + r_soft, 0) ** 2 + np.maximum(z + r_soft, 0) ** 2) + np.minimum(np.maximum(d, z) + r_soft, 0.0) - r_soft
        return far
    m.shape(arch(hx + 0.115, top, front, -0.70, 0.03), (-0.6, -0.3, front), (0.6, 1.4, -0.7), "wood", melt=0.0)
    m.shape(arch(hx, top, front - 0.2, front + 0.075, 0.004), (-0.5, -0.3, front - 0.2), (0.5, 1.3, front + 0.1), how="cut", melt=0.006)
    m.shape(arch(hx + 0.005, top, front + 0.055, front + 0.16, 0.004), (-0.5, -0.3, front), (0.5, 1.3, front + 0.2), "door", melt=0.0)
    m.shape(arch(hx - 0.004, top, front - 0.1, front + 0.2, 0.0), (-0.5, -0.3, front), (0.5, 1.3, front + 0.2), "door", how="paint")
    # Boards in the door, two bands over it, a handle and a paw.
    for x in (-0.24, -0.08, 0.08, 0.24):
        m.slab((x, 0.6, front + 0.050), (0.014, 1.5, 0.030), melt=0.004, soft=0.003, how="cut")
    for y in (0.20, 0.72):
        m.slab((0.0, y, front + 0.052), (0.66, 0.062, 0.024), "dark", soft=0.010, melt=0.0)
        m.slab((0.0, y, front + 0.040), (0.66, 0.062, 0.030), "dark", soft=0.002, how="paint")
    for x in (-0.26, 0.0, 0.26):
        for y in (0.20, 0.72):
            m.bead((x, y, front + 0.038), (0.014, 0.014, 0.008), "brass", sides=8)
    m.ring((0.26, 0.48, front + 0.030), 0.036, 0.0085, "brass", turn=(90, 0, 0), melt=0)
    m.bead((0.26, 0.52, front + 0.032), 0.017, "brass", sides=8)
    m.bead((0.0, 0.465, front + 0.052), (0.075, 0.060, 0.012), "glass", sides=14)
    for x, y, r in ((-0.082, 0.540, 0.028), (-0.030, 0.582, 0.031), (0.030, 0.582, 0.031), (0.082, 0.540, 0.028)):
        m.bead((x, y, front + 0.052), (r, r * 1.2, 0.012), "glass", sides=10)
    # A step in front of it.
    m.slab((0, 0.0, front - 0.10), (0.98, 0.13, 0.34), "pale", soft=0.045, melt=0.01)
    m.both(lambda s: m.slab((s * (hx + 0.062), 0.40, front - 0.004), (0.13, 0.055, 0.05), "pale", soft=0.016, melt=0.006))

    # A nose, a mouth and whiskers over the door.
    def skin(x, y, out=0.035):
        return np.array((x, y, on_house(x, y, out)), F)
    nose = 1.475
    m.ball(skin(0, nose, 0.03), (0.125, 0.074, 0.060), "red", melt=0.0)
    m.ball(skin(0, nose - 0.045, 0.02), (0.060, 0.060, 0.050), "red", melt=0.03)

    def face(s):
        m.tube([skin(0.0, nose - 0.08), skin(s * 0.012, nose - 0.150), skin(s * 0.085, nose - 0.215), skin(s * 0.180, nose - 0.190), skin(s * 0.225, nose - 0.125)], [0.018, 0.020, 0.022, 0.020, 0.012], "dark", sides=6)
        for y0, y1, y2 in ((-0.03, -0.005, 0.045), (-0.115, -0.120, -0.105)):
            m.tube([skin(s * 0.40, nose + y0, 0.04), skin(s * 0.62, nose + y1, 0.055), skin(s * 0.88, nose + y2, 0.10), skin(s * 1.06, nose + y2 + 0.03, 0.22)], [0.012, 0.014, 0.012, 0.006], "dark", sides=5)
    m.both(face)

    # Two round windows in the dark patches: its eyes, wide open.
    c = np.array((0, HOUSE_Y, 0), F)

    def window(s):
        way = eye(s)
        o = c + (way * (HOUSE_R + 0.015)).astype(F)
        yaw = float(np.degrees(np.arctan2(-way[0], -way[2])))
        tip = float(np.degrees(np.arcsin(way[1])))
        r = turned((tip, yaw, 0))
        m.ring(o, 0.265, 0.046, "wood", turn=(tip + 90, yaw, 0), melt=0)
        m.ball(o + r @ np.array((0, 0, 0.035), F), (0.265, 0.265, 0.075), "glass", turn=(tip, yaw, 0), melt=0.0)
        m.ball(o + r @ np.array((-0.022 * s, -0.010, -0.034), F), (0.118, 0.172, 0.030), "dark", turn=(tip, yaw, 0), melt=0.0)
        m.bead(o + r @ np.array((-0.066, 0.070, -0.066), F), (0.040, 0.050, 0.012), "pale", turn=(tip, yaw, 0), sides=12)
        m.bead(o + r @ np.array((0.020, -0.075, -0.066), F), (0.020, 0.025, 0.010), "pale", turn=(tip, yaw, 0), sides=8)
    m.both(window)

    # The hole and the chute on the right.
    cx, cy = -1.00, 0.86
    cz = on_house(cx, cy)
    yaw = float(np.degrees(np.arctan2(-cx, -cz)))
    m.ring((cx, cy, cz - 0.005), 0.235, 0.050, "wood", turn=(90, yaw, 0), melt=0)
    m.ball((cx, cy, cz + 0.045), (0.23, 0.23, 0.05), "dark", turn=(0, yaw, 0), melt=0.0)
    out = np.array((cx, 0.0, cz), F) / np.linalg.norm((cx, cz))
    side = np.array((-out[2], 0, out[0]), F)
    start = np.array((cx, cy - 0.17, cz), F)
    line = [start - out * 0.06, start + out * 0.32 + (0, -0.18, 0), start + out * 0.72 + (0, -0.47, 0), start + out * 1.10 + (0, -0.64, 0), start + out * 1.34 + (0, -0.655, 0)]
    for off, lift, paint in ((-0.085, 0.0, "pale"), (0.0, -0.020, "wood"), (0.085, 0.0, "pale")):
        for a, b in zip(line[:-1], line[1:]):
            n = np.cross(b - a, side)
            n = n / np.linalg.norm(n)
            n = n if n[1] > 0 else -n
            plank(m, a + side * off + n * lift, b + side * off + n * lift, 0.092, 0.036, paint, up=n + side * (-off * 3.0), soft=0.010, slip=0.03, melt=0.006)
    for s in (-1, 1):
        m.rope([p + side * s * 0.158 + (0, 0.055, 0) for p in line], [0.028] * 5, "red", melt=0.0)
    # Its legs.
    for k in (2, 3):
        p = line[k]
        for s in (-1, 1):
            m.roll(p + side * s * 0.13 + (0, -0.01, 0), np.array((p[0], -0.1, p[2]), F) + side * s * 0.19, 0.024, 0.028, "wood", melt=0.0)
    # A box of flowers on the other side.
    wx, wy = 1.06, 0.62
    wz = on_house(wx, wy)
    yaw = float(np.degrees(np.arctan2(-wx, -wz)))
    r = turned((0, yaw, 0))
    box = np.array((wx, wy, wz), F) + r @ np.array((0, 0, -0.05), F)
    m.slab(box, (0.62, 0.16, 0.20), "red", turn=(0, yaw, 0), soft=0.022, melt=0.0)
    m.slab(box + (0, 0.076, 0), (0.66, 0.035, 0.23), "pale", turn=(0, yaw, 0), soft=0.014, melt=0.0)
    for x in (-0.20, 0.20):
        m.roll(box + r @ np.array((x, -0.06, 0.0), F), box + r @ np.array((x, -0.26, 0.13), F), 0.022, 0.018, "wood", melt=0.004)
    for k in range(9):
        o = box + r @ np.array((-0.25 + k * 0.0625, 0.125 + jitter(0.022), jitter(0.045)), F)
        m.ball(o, (0.056, 0.052, 0.056), "leaf", melt=0.02)
    for k, (x, h) in enumerate(((-0.21, 0.20), (-0.10, 0.235), (0.02, 0.195), (0.12, 0.24), (0.22, 0.20))):
        o = box + r @ np.array((x, h, -0.02 + jitter(0.03)), F)
        m.bead(o, (0.044, 0.032, 0.044), ("red", "glass", "red", "glass", "red")[k], sides=8)
        m.bead(o + (0, 0.018, -0.01), (0.017, 0.018, 0.017), "brass" if k % 2 == 0 else "red", sides=6)
    m.mark("chute", tuple(line[1] + np.array((0, 0.17, 0), F)))
    m.mark("chute_end", tuple(line[4] + np.array((0, 0.17, 0), F)))
    m.mark("top", (0, HOUSE_Y + HOUSE_R + 0.02, 0))
    return m


def scoreboard():
    """The board where the goals are counted: two wires with wooden balls on them under a little roof."""
    m = Model("game_scoreboard", cell=0.0185, tris=3400, paints={"wood": WOOD, "pale": WOOD_PALE, "dark": WOOD_DARK, "green": ("37785c", "1f5c46"), "red": RED, "blue": DENIM,
                                                              "white": WHITE, "pink": PINK})

    def side(s):
        x = s * 0.86
        m.rope([(x + s * 0.03, -0.15, 0.0), (x, 0.8, 0.012), (x - s * 0.012, 1.6, 0.0), (x, 2.12, 0.0)], [0.066, 0.056, 0.052, 0.050], "wood", melt=0.0)
        m.ball((x + s * 0.03, 0.0, 0.0), (0.125, 0.055, 0.12), "dark", melt=0.02)
        # A strut on each side.
        m.rope([(x + s * 0.02, 0.62, 0.02), (x + s * 0.05, 0.30, 0.20), (x + s * 0.06, -0.08, 0.38)], [0.030, 0.034, 0.036], "wood", melt=0.006)
        # Its brackets.
        m.rope([(x - s * 0.01, 1.80, -0.03), (x - s * 0.02, 1.96, -0.10), (x - s * 0.02, 2.08, -0.25)], [0.030, 0.028, 0.026], "wood", melt=0.006)
    m.both(side)
    # The board: broad planks, each a little different, on a thin back.
    m.slab((0.0, 1.355, 0.012), (1.60, 0.90, 0.030), "green", soft=0.008, melt=0.0)
    for k in range(4):
        y = 1.02 + k * 0.222
        m.slab((jitter(0.008), y, 0.0), (1.62 + jitter(0.03), 0.213, 0.042), "green", turn=(jitter(1.2), 0, jitter(0.5)), soft=0.012, melt=0.0)
    for y in (0.885, 1.835):
        m.slab((0.0, y, -0.010), (1.80, 0.066, 0.085), "pale", turn=(0, 0, jitter(0.5)), soft=0.018, melt=0.0)
    for x in (-0.80, 0.80):
        m.slab((x, 1.36, -0.012), (0.060, 0.93, 0.075), "pale", soft=0.018, melt=0.0)
    # The two wires, and a paw in the colour of each side.
    for y, paint in ((1.555, "red"), (1.165, "blue")):
        m.tube([(-0.80, y, -0.105), (0.0, y - 0.012, -0.108), (0.80, y, -0.105)], 0.0075, "dark", sides=5)
        for s in (-1, 1):
            m.slab((s * 0.80, y, -0.065), (0.055, 0.075, 0.105), "wood", soft=0.018, melt=0.0)
        px = 0.60
        m.bead((px, y - 0.028, -0.026), (0.060, 0.048, 0.010), paint, sides=14)
        for dx, dy, r in ((-0.066, 0.036, 0.022), (-0.024, 0.068, 0.024), (0.024, 0.068, 0.024), (0.066, 0.036, 0.022)):
            m.bead((px + dx, y + dy, -0.026), (r, r * 1.2, 0.010), paint, sides=9)
    # The roof: two slopes of shingles in rows, a ridge that hangs a little, and ears.
    ridge, eave = 2.44, 2.10

    def sag(x):
        return -0.035 * (1.0 - (x / 1.12) ** 2)
    for s in (-1, 1):
        up = np.array((0, 0.46, s * 0.34), F)

        def slope(p, s=s):
            z = p[:, 2] * s
            y = ridge + (eave - ridge) * (z - 0.02) / 0.44 - 0.035 * (1.0 - (p[:, 0] / 1.12) ** 2) + 0.012
            return np.maximum(np.maximum(np.abs(p[:, 1] - y) * 0.80 - 0.022, np.abs(p[:, 0]) - 1.02), np.maximum(-z, z - 0.44))
        m.shape(slope, (-1.05, 2.0, -0.5), (1.05, 2.5, 0.5), "red", melt=0.0)
        for row in range(3):
            t0, t1 = row / 3.0 - 0.02, (row + 1) / 3.0 + 0.10
            for k in range(8):
                x = -0.98 + k * 0.28 + (0.14 if row % 2 else 0.0) - 0.07 + jitter(0.012)
                if x > 1.08:
                    continue
                a = np.array((x, ridge + (eave - ridge) * t0 + sag(x) + 0.030 - row * 0.0, s * (0.02 + 0.44 * t0)), F)
                b = np.array((x + jitter(0.008), ridge + (eave - ridge) * t1 + sag(x) + 0.022 + jitter(0.005), s * (0.02 + 0.44 * t1)), F)
                plank(m, a + up * 0.04, b + up * 0.015, 0.262, 0.034, "red", up=up, soft=0.013)
    m.rope([(-1.13, ridge + 0.045, 0), (-0.5, ridge + sag(0.5) + 0.050, 0), (0.0, ridge + sag(0.0) + 0.050, 0), (0.5, ridge + sag(0.5) + 0.050, 0), (1.13, ridge + 0.045, 0)],
           [0.046, 0.044, 0.044, 0.044, 0.046], "wood", melt=0.0)
    for s in (-1, 1):
        ear(m, (s * 0.80, ridge + 0.05, 0.0), 0.30, 0.27, 0.06, "red", "pink", (0, 0, -10 * s), melt=0.02)
    # The arm for the bell, on the side.
    m.rope([(-0.86, 1.62, 0.0), (-1.06, 1.66, -0.01), (-1.24, 1.62, -0.01)], [0.036, 0.032, 0.030], "wood", melt=0.01)
    m.rope([(-0.86, 1.36, 0.0), (-0.98, 1.52, 0.0), (-1.10, 1.64, 0.0)], [0.024, 0.022, 0.022], "wood", melt=0.01)
    m.mark("bell", (-1.18, 1.60, -0.01))
    m.mark("top", (0, ridge + 0.09, 0))
    return m


def score_balls():
    """Three red and three blue wooden balls, each on a bone of its own."""
    m = Model("game_score_balls", cell=0.05, tris=100, paints={"red": RED, "blue": DENIM, "wood": WOOD_PALE})
    for row, paint in ((0, "red"), (1, "blue")):
        for k in range(3):
            name = m.bone("%s%d" % (paint, k), None, (0, 0, 0))
            m.bead((0, 0, 0), (0.070, 0.080, 0.080), paint, bone=name, sides=14)
            for s in (-1, 1):
                m.bead((s * 0.062, 0, 0), (0.016, 0.034, 0.034), "wood", bone=name, sides=8)
    return m


def bell():
    """The bell that begins a match. It hangs from y = 0."""
    m = Model("game_bell", cell=0.0095, tris=1100, paints={"brass": BRASS, "dark": COFFEE, "rope": ROPE, "red": RED})
    m.ring((0, -0.018, 0), 0.020, 0.007, "dark", turn=(90, 0, 0), melt=0)
    m.drum((0, -0.035, 0), (0, -0.075, 0), 0.026, 0.040, "brass", soft=0.012)
    m.drum((0, -0.060, 0), (0, -0.175, 0), 0.062, 0.088, "brass", soft=0.022, melt=0.03)
    m.drum((0, -0.165, 0), (0, -0.200, 0), 0.088, 0.112, "brass", soft=0.012, melt=0.02)
    m.drum((0, -0.120, 0), (0, -0.300, 0), 0.066, 0.092, how="cut", soft=0.01, melt=0.006)
    m.ring((0, -0.135, 0), 0.081, 0.006, "brass", melt=0.006)
    m.ball((0, -0.205, 0), (0.030, 0.034, 0.030), "dark", melt=0)
    m.tube([(0, -0.10, 0), (0, -0.21, 0)], 0.006, "dark", sides=5)
    # The rope one pulls, with a knot at its end.
    m.rope([(0, -0.23, 0), (0.006, -0.42, 0.004), (-0.004, -0.60, 0)], [0.010, 0.010, 0.010], "rope", melt=0.0)
    m.ball((-0.004, -0.625, 0), (0.026, 0.030, 0.026), "red", melt=0.004)
    m.ball((-0.004, -0.685, 0), (0.022, 0.048, 0.022), "rope", melt=0.012)
    return m


def stand():
    """Two rows to sit on under a striped roof of cloth, for those who watch. Its cloth is in the model
    game_awning."""
    m = Model("game_stand", cell=0.0205, tris=4200, paints={"wood": WOOD, "pale": WOOD_PALE, "dark": WOOD_DARK, "green": TURF, "red": RED, "lemon": LEMON, "white": WHITE, "blue": DENIM})
    # The seats: two boards each, on log legs.
    for z, y, paint in ((-0.26, 0.285, "green"), (0.24, 0.565, "pale")):
        for k, off in enumerate((-0.098, 0.098)):
            plank(m, (-1.36 + jitter(0.02), y + jitter(0.004), z + off), (1.36 + jitter(0.02), y + jitter(0.004), z + off), 0.185, 0.045, paint, soft=0.017)
        for x in (-1.12, 0.0, 1.12):
            m.drum((x, -0.12, z), (x + jitter(0.01), y - 0.02, z), 0.085 if y < 0.4 else 0.078, 0.072 if y < 0.4 else 0.070, "wood", soft=0.012, melt=0.0)
            m.drum((x, y - 0.075, z - 0.16), (x, y - 0.075, z + 0.16), 0.030, paint="dark", soft=0.010, melt=0.006)
    # A board for the feet of those above.
    plank(m, (-1.30, 0.17, 0.02), (1.30, 0.165, 0.02), 0.13, 0.035, "wood", soft=0.013)
    # Four poles for the cloth.

    def pole(s):
        m.rope([(s * 1.46, -0.15, -0.46), (s * 1.44, 0.8, -0.455), (s * 1.45, 1.60, -0.46)], [0.042, 0.036, 0.034], "wood", melt=0.0)
        m.rope([(s * 1.46, -0.15, 0.50), (s * 1.44, 1.0, 0.505), (s * 1.45, 2.00, 0.50)], [0.044, 0.038, 0.034], "wood", melt=0.0)
        m.ball((s * 1.45, 1.625, -0.46), (0.050, 0.044, 0.050), "red", melt=0.006)
        m.ball((s * 1.45, 2.025, 0.50), (0.050, 0.044, 0.050), "red", melt=0.006)
        m.roll((s * 1.445, 0.60, 0.49), (s * 1.445, 0.62, -0.45), 0.026, paint="wood", melt=0.004)
    m.both(pole)
    # Something of those who sit here: a cushion, a cup, a basket of berries.
    m.slab((0.62, 0.345, -0.26), (0.36, 0.085, 0.33), "red", soft=0.040, melt=0.0, turn=(0, 8, 0))
    m.ball((0.62, 0.388, -0.26), (0.016, 0.010, 0.016), "lemon", melt=0.004)
    m.slab((-0.66, 0.628, 0.24), (0.37, 0.085, 0.34), "blue", soft=0.040, melt=0.0, turn=(0, -11, 0))
    m.ball((-0.66, 0.672, 0.24), (0.016, 0.010, 0.016), "white", melt=0.004)
    m.drum((-1.10, 0.305, -0.24), (-1.10, 0.392, -0.24), 0.036, 0.042, "white", soft=0.008, melt=0)
    m.drum((-1.10, 0.33, -0.24), (-1.10, 0.42, -0.24), 0.030, 0.034, how="cut", soft=0.004, melt=0.002)
    m.ring((-1.150, 0.348, -0.24), 0.020, 0.0085, "white", turn=(90, 0, 0), melt=0.004)
    for i, x in enumerate((-0.62, 0.0, 0.62)):
        m.mark("low%d" % i, (x, 0.31 + (0.075 if i == 2 else 0.0), -0.26))
        m.mark("high%d" % i, (x, 0.59 + (0.075 if i == 0 else 0.0), 0.24))
    return m


def wattle():
    """A piece of a low fence woven of willow, 1.3 metres long, to be put one after another."""
    m = Model("game_wattle", cell=0.0165, tris=1500, paints={"wood": WOOD_DARK, "pale": WOOD, "light": WOOD_PALE})
    posts = [-0.56, -0.19, 0.19, 0.56]
    for k, x in enumerate(posts):
        m.rope([(x + jitter(0.008), -0.14, 0), (x, 0.28, jitter(0.006)), (x + jitter(0.015), 0.60 + jitter(0.035), 0)], [0.030, 0.027, 0.023], "wood", melt=0.0)
    for row in range(7):
        y = 0.050 + row * 0.070
        pts = []
        for k, x in enumerate([-0.66, -0.56, -0.375, -0.19, 0.0, 0.19, 0.375, 0.56, 0.66]):
            on = k in (1, 3, 5, 7)
            z = 0.0
            if on:  # (in front of one post and behind the next)
                z = 0.040 * (1 if ((k // 2) + row) % 2 else -1)
            pts.append((x, y + jitter(0.008), z))
        m.rope(pts, [0.031 + jitter(0.004)] * len(pts), ("pale", "light", "pale", "wood", "light", "pale", "light")[row], melt=0.0, per=2)
    return m


def gate():
    """Two posts and a bent bough over the way in, with a sign that hangs from it."""
    m = Model("game_gate", cell=0.0215, tris=2600, paints={"wood": ("c79061", "96643f"), "dark": WOOD, "pale": WOOD_PALE, "rope": ROPE, "cream": CREAM, "coffee": ("7a5340", "543629"), "red": RED, "leaf": LEAF})

    def side(s):
        x = s * 1.02
        m.rope([(x + s * 0.03, -0.18, 0), (x, 0.6, 0.012 * s), (x + s * 0.014, 1.20, 0), (x, 1.72, 0)], [0.078, 0.068, 0.062, 0.058], "wood", melt=0.0)
        m.ball((x + s * 0.03, 0.0, 0), (0.135, 0.06, 0.13), "dark", melt=0.03)
        wrap(m, (x, 1.60, 0), (0, 1, 0), 0.066, 0.017, 4, "rope")
        # A short rail beside each post.
        m.rope([(x, 0.44, 0), (x + s * 0.40, 0.46, 0.02), (x + s * 0.86, 0.43, 0.09)], [0.036, 0.036, 0.034], "wood", melt=0.0)
        m.rope([(x + s * 0.80, -0.14, 0.08), (x + s * 0.80, 0.30, 0.08), (x + s * 0.79, 0.58, 0.08)], [0.046, 0.042, 0.040], "wood", melt=0.0)
        m.ball((x + s * 0.79, 0.60, 0.08), (0.055, 0.048, 0.055), "red", melt=0.008)
    m.both(side)
    # The bough.
    m.rope([(-1.22, 1.62, 0), (-0.98, 1.80, 0), (-0.5, 1.99, 0.01), (0.0, 2.05, 0), (0.5, 1.98, -0.01), (0.98, 1.79, 0), (1.24, 1.60, 0)], [0.030, 0.050, 0.056, 0.058, 0.055, 0.050, 0.028], "wood", melt=0.012)
    m.rope([(0.52, 1.99, 0), (0.62, 2.12, 0.02), (0.60, 2.22, 0.02)], [0.026, 0.020, 0.012], "wood", melt=0.01)
    for o, r, t in (((0.64, 2.29, 0.02), (0.105, 0.026, 0.062), (0, 20, 34)), ((0.71, 2.20, 0.0), (0.095, 0.024, 0.056), (0, -20, -16)), ((0.52, 2.24, -0.01), (0.085, 0.024, 0.050), (0, 10, -42)),
                    ((-1.25, 1.68, 0), (0.10, 0.026, 0.058), (0, 0, 40)), ((-1.16, 1.76, 0.03), (0.085, 0.024, 0.050), (0, 30, 70))):
        m.ball(o, r, "leaf", turn=t, melt=0.004)
    # The sign: a football with ears, on two short ropes.
    c = np.array((0, 1.60, 0), F)

    def disc(p):
        q = p - c
        r = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2) - 0.255
        d = np.maximum(r + 0.022, np.abs(q[:, 2]) - 0.034 + 0.022)
        return np.sqrt(np.maximum(r + 0.022, 0) ** 2 + np.maximum(np.abs(q[:, 2]) - 0.012, 0) ** 2) + np.minimum(d, 0.0) - 0.022
    m.shape(disc, c - (0.27, 0.27, 0.05), c + (0.27, 0.27, 0.05), "cream", melt=0.0)
    for s in (-1, 1):
        ear(m, (s * 0.135, 1.60 + 0.195, 0), 0.19, 0.17, 0.050, "cream", "red", (0, 0, -24 * s), melt=0.03)
        m.tube([(s * 0.15, 1.92, 0), (s * 0.135, 1.985, 0)], 0.012, "rope", sides=5)

    # The patches of a football on both sides: a dark one in the middle, seams, and dark ones at the edge.
    for z in (-0.036, 0.036):
        turn = np.arange(5) / 5 * 2 * np.pi
        if z > 0:
            turn = turn[::-1]

        def at(a, r):
            return (np.sin(a) * r, 1.60 + np.cos(a) * r, z)
        m.fin([at(a, 0.092) for a in turn], "coffee", thick=0.012)
        for a in turn:
            m.tube([at(a, 0.085), at(a, 0.200)], 0.0075, "coffee", sides=4, per=1)
            w = 0.30 if z < 0 else -0.30
            m.fin([at(a - w, 0.246), at(a - w * 0.62, 0.192), at(a + w * 0.62, 0.192), at(a + w, 0.246), at(a, 0.250)], "coffee", thick=0.012)
            b = a + np.pi / 5
            for k in (-1, 1):
                m.tube([at(a + k * 0.62 * 0.30, 0.192), at(b, 0.165)], 0.0065, "coffee", sides=4, per=1)
    return m


def pole():
    """A thin turned pole one metre high, for flags and washing lines; the game stretches it."""
    m = Model("game_pole", cell=0.0125, tris=260, paints={"wood": WOOD_PALE, "red": RED, "dark": WOOD_DARK})
    m.rope([(0.0, -0.12, 0), (0.004, 0.3, 0.002), (-0.003, 0.7, 0), (0.0, 0.975, 0)], [0.030, 0.028, 0.025, 0.022], "wood", melt=0.0)
    m.ball((0, 0.99, 0), (0.036, 0.013, 0.036), "red", melt=0.0)
    m.drum((0, 0.0, 0), (0, 0.05, 0), 0.05, paint="dark", how="paint")
    return m


def parcel():
    """A prize: a parcel in cream paper with paws on it, tied with a red ribbon; the lid is game_parcel_lid."""
    m = Model("game_parcel", cell=0.010, tris=1100, paints={"paper": CREAM, "paw": WILLOW, "red": RED, "dark": COFFEE})
    m.slab((0, 0.145, 0), (0.42, 0.29, 0.36), "paper", soft=0.030)
    for a, b in (((0.075, 0.6, 0.6), (0, 0.15, 0)), ((0.6, 0.6, 0.066), (0, 0.15, 0))):
        m.slab(b, a, "red", how="paint", soft=0.0, melt=0.0)
    m.slab((0, 0.25, 0), (0.355, 0.30, 0.295), soft=0.02, how="cut", melt=0.0)
    m.slab((0, 0.25, 0), (0.375, 0.40, 0.315), "dark", soft=0.0, how="paint", melt=0.0)
    for x, y in ((-0.125, 0.09), (0.125, 0.19), (0.12, 0.05), (-0.12, 0.21)):
        for z in (-0.184, 0.184):
            m.bead((x, y, z), (0.022, 0.018, 0.006), "paw", sides=8)
            for k in (-1, 0, 1):
                m.bead((x + k * 0.020, y + 0.027 - abs(k) * 0.006, z), (0.0085, 0.011, 0.005), "paw", sides=6)
    return m


def parcel_lid():
    m = Model("game_parcel_lid", cell=0.010, tris=1100, paints={"paper": CREAM, "red": RED, "knot": PAINT_RED})
    m.slab((0, 0.030, 0), (0.455, 0.085, 0.395), "paper", soft=0.028)
    for size in ((0.075, 0.6, 0.6), (0.6, 0.6, 0.066)):
        m.slab((0, 0, 0), size, "red", how="paint", soft=0.0, melt=0.0)
    # The bow: two loops, two tails, a knot.
    for s in (-1, 1):
        m.rope([(0.0, 0.085, 0), (s * 0.075, 0.150, -0.01), (s * 0.155, 0.158, 0.0), (s * 0.150, 0.100, 0.01), (s * 0.06, 0.082, 0.0), (0, 0.085, 0)],
               [0.020, 0.024, 0.026, 0.024, 0.020, 0.018], "red", melt=0.006, flat=((0, 0, 1), 0.45))
        m.rope([(0, 0.083, 0), (s * 0.05, 0.080, -0.07), (s * 0.085, 0.078, -0.135)], [0.018, 0.020, 0.024], "red", melt=0.006, flat=((0, 1, 0), 2.2))
    m.ball((0, 0.098, 0), (0.034, 0.028, 0.030), "knot", melt=0.004)
    return m


# ------------------------------------------------------------ mölkky

# How each number is written: strokes through points, x 0..1 to the right, y 0..1.7 up.
DIGITS = {
    "0": [[(0.5, 1.7), (0.08, 1.25), (0.08, 0.45), (0.5, 0.0), (0.92, 0.45), (0.92, 1.25), (0.5, 1.7)]],
    "1": [[(0.18, 1.30), (0.55, 1.70), (0.55, 0.0)]],
    "2": [[(0.08, 1.28), (0.30, 1.66), (0.74, 1.62), (0.86, 1.18), (0.50, 0.62), (0.06, 0.04)], [(0.06, 0.02), (0.95, 0.02)]],
    "3": [[(0.10, 1.50), (0.48, 1.70), (0.86, 1.36), (0.46, 0.94)], [(0.46, 0.94), (0.94, 0.56), (0.60, 0.04), (0.08, 0.16)]],
    "4": [[(0.66, 0.0), (0.66, 1.70)], [(0.66, 1.70), (0.04, 0.55)], [(0.04, 0.55), (0.98, 0.55)]],
    "5": [[(0.88, 1.66), (0.20, 1.66)], [(0.20, 1.66), (0.12, 0.98)], [(0.12, 0.98), (0.56, 1.08), (0.92, 0.62), (0.62, 0.06), (0.08, 0.12)]],
    "6": [[(0.78, 1.66), (0.26, 1.20), (0.08, 0.52), (0.42, 0.02), (0.90, 0.38), (0.62, 0.92), (0.14, 0.62)]],
    "7": [[(0.06, 1.66), (0.92, 1.66)], [(0.92, 1.66), (0.36, 0.0)]],
    "8": [[(0.5, 0.92), (0.14, 1.28), (0.5, 1.68), (0.86, 1.28), (0.5, 0.92), (0.06, 0.46), (0.5, 0.02), (0.94, 0.46), (0.5, 0.92)]],
    "9": [[(0.86, 1.08), (0.40, 0.80), (0.10, 1.24), (0.48, 1.68), (0.90, 1.26), (0.78, 0.55), (0.40, 0.02)]],
}
CUT = np.radians(40.0)
SKITTLE_R = 0.084
SKITTLE_H = 0.43


def write(m, text, middle, right, up, size, thick, paint):
    """A number written with round strokes on a plane."""
    middle, right, up = (np.asarray(v, F) for v in (middle, right, up))
    wide = 0.62 if len(text) == 1 else 0.50
    gap = 0.17
    whole = len(text) * wide + (len(text) - 1) * gap
    for i, digit in enumerate(text):
        x0 = -whole * 0.5 + i * (wide + gap)
        for stroke in DIGITS[digit]:
            m.tube([middle + right * ((x0 + x * wide) * size) + up * ((y / 1.7 - 0.5) * size) for x, y in stroke], thick, paint, sides=5, per=2 if len(stroke) > 2 else 1)


def skittle(number):
    def make():
        """One of the twelve: a birch peg with a slanting top, and its number there."""
        m = Model("game_skittle_%d" % number, cell=0.015, tris=300, paints={"wood": ("d49b62", "a06c42"), "cut": ("fbe9bd", "dcbf86"), "ink": COFFEE, "red": RED})
        r, h = SKITTLE_R, SKITTLE_H
        lean = (number * 37 % 11 - 5) * 0.0006
        m.drum((0, 0, 0), (lean, h + 0.08, 0), r, r * 0.97, paint="wood", soft=0.014)
        n = np.array((0, np.cos(CUT), -np.sin(CUT)), F)
        c = np.array((0, h - r * np.tan(CUT), 0), F)
        m.slice(c, n, melt=0.008)
        # (The cut is pale; so is the edge of its foot.)
        m.shape(lambda p: -((p - (c - n * 0.010)) @ n), (-0.1, 0, -0.1), (0.1, h + 0.1, 0.1), "cut", how="paint", melt=0.0)
        m.slab((0, 0.090, 0), (0.3, 0.036, 0.3), "red", how="paint", soft=0.0, melt=0.0)
        write(m, str(number), c + n * 0.002, (-1, 0, 0), (0, np.sin(CUT), np.cos(CUT)), 0.136, 0.0112, "ink")
        return m
    return make


def molkky_stick():
    """The mölkky itself: a thick round billet; its middle is at zero and it lies along x."""
    m = Model("game_stick", cell=0.0125, tris=420, paints={"wood": WOOD, "cut": ("f6dda8", "cfae74"), "red": RED})
    m.drum((-0.19, 0, 0), (0.19, 0, 0), 0.060, 0.058, paint="wood", soft=0.013)
    for s in (-1, 1):
        m.slab((s * 0.19, 0, 0), (0.024, 0.2, 0.2), "cut", how="paint", soft=0.0, melt=0.0)
        m.slab((s * 0.112, 0, 0), (0.024, 0.2, 0.2), "red", how="paint", soft=0.0, melt=0.0)
    return m


def molkky_line():
    """The beam behind which one throws, on two crossed feet: bark below, worn pale above."""
    m = Model("game_throw_line", cell=0.018, tris=760, paints={"wood": WOOD, "pale": WOOD_PALE, "cut": ("f6dda8", "cfae74"), "red": RED})
    m.rope([(-0.78, 0.105, 0.0), (-0.25, 0.112, 0.012), (0.3, 0.106, -0.006), (0.78, 0.112, 0.0)], [0.062, 0.058, 0.060, 0.056], "wood", melt=0.0)
    m.slab((0, 0.185, 0), (1.5, 0.07, 0.2), "pale", how="paint", melt=0.0, soft=0.0)
    for s in (-1, 1):
        m.slab((s * 0.845, 0.11, 0), (0.09, 0.2, 0.2), soft=0.0, how="cut", melt=0.0)
        m.slab((s * 0.80, 0.11, 0), (0.028, 0.2, 0.2), "cut", how="paint", melt=0.0, soft=0.0)
        m.drum((s * 0.56, 0.03, -0.14), (s * 0.56, 0.03, 0.14), 0.036, 0.034, paint="wood", melt=0.012)
        m.slab((s * 0.42, 0.11, 0), (0.05, 0.2, 0.2), "red", how="paint", melt=0.0, soft=0.0)
    return m


BOARD_LOW, BOARD_HIGH = 0.62, 1.50


def molkky_board():
    """Two wooden cats climb these two posts, notch by notch, toward the bell at the top; below hang two slates."""
    m = Model("game_climb_board", cell=0.0155, tris=3000, paints={"wood": WOOD, "pale": WOOD_PALE, "dark": WOOD_DARK, "red": RED, "green": TURF, "slate": ("46605a", "31464a"), "brass": BRASS, "pink": PINK, "cream": CREAM})
    # The legs and the foot.
    for s in (-1, 1):
        m.rope([(s * 0.34, -0.15, 0.02), (s * 0.335, 0.7, 0.0), (s * 0.32, 1.66, 0.0)], [0.046, 0.040, 0.036], "wood", melt=0.0)
        m.rope([(s * 0.35, 0.02, 0.34), (s * 0.34, 0.62, 0.05)], [0.030, 0.026], "dark", melt=0.01)
    # The board of three planks.
    for k, x in enumerate((-0.205, 0.0, 0.205)):
        plank(m, (x, 0.18 + 0.012 * (k % 2), 0.032), (x, 1.62 - 0.015 * (k % 2), 0.032), 0.196, 0.036, "pale" if k != 1 else "wood", up=(0, 0, -1), soft=0.012)
    # The two ladders: a post in front, with notches.
    for s, paint in ((-1, "red"), (1, "green")):
        m.rope([(s * 0.17, 0.52, -0.012), (s * 0.17, 1.60, -0.012)], [0.021, 0.021], paint, melt=0.004)
        for k in range(11):
            y = BOARD_LOW + (BOARD_HIGH - BOARD_LOW) * k / 10
            w = 0.062 if k % 5 == 0 else 0.042
            m.tube([(s * 0.17 - w, y, 0.004), (s * 0.17 + w, y, 0.004)], 0.0085, "dark", sides=5, per=1)
        # The slate.
        m.slab((s * 0.17, 0.375, -0.008), (0.285, 0.215, 0.034), "dark", soft=0.012, melt=0.0)
        m.slab((s * 0.17, 0.375, -0.030), (0.235, 0.165, 0.05), "slate", soft=0.004, how="paint", melt=0.0)
    # A little roof with ears.
    for s in (-1, 1):
        plank(m, (0.0, 1.835, 0.0), (s * 0.49, 1.635, 0.0), 0.30, 0.040, "red", up=(s * 0.35, 1, 0), soft=0.016)
        ear(m, (s * 0.23, 1.785, 0), 0.19, 0.17, 0.060, "red", "pink", (0, 0, -23 * s), melt=0.02)
    m.mark("bell", (0, 1.70, -0.10))
    # A golden bell between the posts.
    m.drum((0, 1.60, -0.075), (0, 1.69, -0.075), 0.062, 0.034, paint="brass", soft=0.014)
    m.ring((0, 1.605, -0.075), 0.056, 0.011, "brass")
    m.ball((0, 1.585, -0.075), 0.020, "dark", melt=0.0)
    m.tube([(0, 1.69, -0.075), (0, 1.76, -0.04)], 0.010, "dark", sides=5, per=1)
    return m


def climber():
    """A carved cat that hugs the post and climbs: its middle at zero, its back toward -Z."""
    m = Model("game_climber", cell=0.0095, tris=900, paints={"fur": GINGER_PAINT, "belly": CREAM, "coat": RED, "pink": PINK, "ink": COFFEE})
    m.ball((0, 0, -0.045), (0.058, 0.072, 0.050), "coat")
    m.ball((0, 0.098, -0.050), (0.060, 0.050, 0.048), "fur", melt=0.010)
    for s in (-1, 1):
        ear(m, (s * 0.034, 0.128, -0.045), 0.046, 0.046, 0.022, "fur", "pink", (0, 0, -20 * s), melt=0.006)
        m.roll((s * 0.045, 0.040, -0.040), (s * 0.034, 0.088, 0.005), 0.019, 0.017, "fur", melt=0.010)
        m.roll((s * 0.042, -0.045, -0.040), (s * 0.044, -0.070, 0.004), 0.024, 0.018, "fur", melt=0.012)
        m.bead((s * 0.022, 0.104, -0.098), (0.0075, 0.010, 0.005), "ink", sides=8)
    m.bead((0, 0.090, -0.100), (0.007, 0.005, 0.005), "pink", sides=8)
    m.rope([(0, -0.055, -0.080), (0.02, -0.090, -0.115), (0.055, -0.080, -0.150), (0.062, -0.040, -0.155)], [0.016, 0.015, 0.014, 0.012], "fur", melt=0.012)
    return m


GINGER_PAINT = ("ea9550", "c06a3a")


# ------------------------------------------------------------ stones on the water

def pebble():
    """A flat stone worn round by the lake, its middle at zero: to skip, to pile up and for hopscotch."""
    m = Model("game_pebble", cell=0.0075, tris=260, paints={"stone": ("9fb0b4", "6f838c"), "vein": ("dfe3d3", "b3bcae")})
    m.ball((0, 0, 0), (0.078, 0.020, 0.062), "stone")
    m.ball((0.022, 0.002, 0.008), (0.048, 0.018, 0.045), "stone", melt=0.03)
    m.shape(lambda p: np.abs(p[:, 0] * 0.8 + p[:, 2] * 0.5 - 0.012) - 0.0065, (-0.1, -0.05, -0.1), (0.1, 0.05, 0.1), "vein", how="paint", melt=0.0)
    return m


def pad_frog():
    """A frog on the leaf of a water lily: it watches the stones go by."""
    m = Model("game_pad_frog", cell=0.0125, tris=1100, paints={"pad": ("6fa86a", "457f5a"), "vein": ("9cc983", "6da267"), "frog": ("a5cf5c", "6f9d44"), "belly": CREAM, "eye": ("2f2a2c", "1c181b"), "gold": BRASS, "petal": PINK})
    m.ball((0, 0.004, 0), (0.33, 0.022, 0.31), "pad")
    m.ball((0, 0.030, 0), (0.285, 0.018, 0.265), melt=0.012, how="cut")
    m.shape(lambda p: np.maximum(np.abs(p[:, 0]) - (0.30 * -p[:, 2]) * 0.55, p[:, 2]), (-0.2, -0.05, -0.34), (0.2, 0.05, -0.05), how="cut", melt=0.004)
    for a in np.linspace(-2.4, 2.4, 6):
        m.tube([(0, 0.012, 0.0), (np.sin(a) * 0.27, 0.012, np.cos(a) * 0.25)], 0.006, "vein", sides=4, per=1)
    # The frog: a pear with a wide mouth, folded legs and eyes on top.
    m.ball((0, 0.075, 0.035), (0.082, 0.062, 0.090), "frog", turn=(18, 0, 0))
    m.ball((0, 0.118, -0.045), (0.074, 0.046, 0.058), "frog")
    m.ball((0, 0.070, -0.052), (0.060, 0.045, 0.040), "belly", melt=0.012)
    for s in (-1, 1):
        m.ball((s * 0.044, 0.160, -0.045), 0.027, "frog", melt=0.010)
        m.bead((s * 0.052, 0.166, -0.064), (0.016, 0.018, 0.012), "gold", sides=8)
        m.bead((s * 0.055, 0.166, -0.074), (0.009, 0.013, 0.007), "eye", sides=8)
        m.ball((s * 0.086, 0.055, 0.055), (0.036, 0.040, 0.068), "frog", turn=(0, s * 18, 0))
        m.roll((s * 0.105, 0.026, 0.040), (s * 0.125, 0.026, -0.040), 0.018, 0.022, "frog")
        m.roll((s * 0.050, 0.070, -0.055), (s * 0.066, 0.024, -0.105), 0.017, 0.020, "frog")
    return m


def record_post():
    """A stick of driftwood on the shore, with a little board for the number of the record."""
    m = Model("game_record_post", cell=0.0125, tris=1000, paints={"drift": ("cdbf9f", "9c8d72"), "board": WOOD_PALE, "dark": WOOD_DARK, "rope": ROPE, "red": RED, "pink": PINK})
    m.rope([(0.0, -0.2, 0.02), (0.02, 0.3, 0.0), (-0.015, 0.75, 0.01), (0.03, 1.12, 0.0), (0.075, 1.24, -0.01)], [0.045, 0.038, 0.034, 0.028, 0.016], "drift")
    m.rope([(-0.012, 0.80, 0.01), (-0.10, 0.92, 0.02), (-0.13, 1.02, 0.01)], [0.022, 0.017, 0.010], "drift")
    plank(m, (-0.20, 0.72, -0.040), (0.20, 0.735, -0.040), 0.27, 0.034, "board", up=(0, 0, -1), soft=0.014)
    for s in (-1, 1):
        ear(m, (s * 0.125, 0.875, -0.040), 0.115, 0.105, 0.034, "board", "pink", (0, 0, -14 * s), melt=0.012)
    wrap(m, (0.0, 0.725, 0.0), (0, 1, 0), 0.040, 0.010, 3, "rope")
    m.fin([(0.06, 1.17, 0), (0.30, 1.13, 0.05), (0.21, 1.075, 0.03), (0.28, 1.01, 0.05), (0.05, 1.08, 0)], "red", thick=0.008)
    return m


# ------------------------------------------------------------ hide-and-seek

BARK = ("a9825f", "775643")
AUTUMN = [("e9a94a", "bd7a35"), ("dd7142", "ab4b34"), ("f2cf6b", "c99c45")]


def drum(m, a, b, r0, r1, paint=None, how="add", melt=0.0, soft=0.012):
    """A round block with flat ends from `a` (radius r0) to `b` (r1)."""
    a, b = np.asarray(a, F), np.asarray(b, F)
    long = float(np.linalg.norm(b - a))
    way = (b - a) / long

    def far(p):
        t = (p - a) @ way
        r = np.linalg.norm(p - a - t[:, None] * way, axis=1)
        k = np.clip(t / long, 0, 1)
        d = np.stack([r - (r0 + (r1 - r0) * k) + soft, np.abs(t - long / 2) - long / 2 + soft], 1)
        return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(axis=1), 0) - soft
    big = max(r0, r1) + 0.02
    lo, hi = np.minimum(a, b) - big, np.maximum(a, b) + big
    if paint is None:
        return m.shape(far, lo, hi, how=how, melt=melt)
    return m.shape(far, lo, hi, paint, how=how, melt=melt)


def hide_tree():
    """The old tree where they count: broken off long ago, its top like two ears, a heart cut in its bark."""
    m = Model("game_hide_tree", cell=0.030, tris=2400, paints={"bark": BARK, "groove": ("8a6549", "5f4335"), "wood": WOOD_PALE, "dark": COFFEE, "moss": LEAF, "red": RED, "leaf": ("8cc47f", "579b68"), "cream": CREAM})
    drum(m, (0, -0.1, 0), (0, 1.15, 0), 0.36, 0.27, "bark")
    for k in range(6):
        a = k * np.pi / 3 + 0.35
        out = 0.62 + jitter(0.07)
        m.rope([(np.cos(a) * 0.22, 0.34, np.sin(a) * 0.22), (np.cos(a) * 0.38, 0.09, np.sin(a) * 0.38), (np.cos(a + 0.2) * out, -0.05, np.sin(a + 0.2) * out)], [0.10, 0.085, 0.045], "bark", melt=0.07)
    # Broken off so that two points stand up.
    for s in (-1, 1):
        drum(m, (s * 0.13, 1.02, 0), (s * 0.20, 1.52, 0.01), 0.155, 0.012, "bark", melt=0.05)
    m.ball((0, 1.26, 0), (0.12, 0.14, 0.20), "wood", how="cut", melt=0.02)
    # A branch with a tuft of leaves: it is not dead at all.
    m.rope([(0.22, 0.80, 0.05), (0.40, 0.93, 0.08), (0.50, 1.10, 0.06)], [0.055, 0.038, 0.022], "bark", melt=0.04)
    for at, r in [((0.52, 1.20, 0.06), 0.15), ((0.64, 1.11, 0.10), 0.11), ((0.46, 1.13, -0.04), 0.10)]:
        m.ball(at, (r, r * 0.8, r), "leaf", melt=0.03)
    for k in range(9):
        a = k * TAU / 9 + 0.2
        m.shape(lambda p, a=a: np.maximum(np.abs(p[:, 0] * -np.sin(a) + p[:, 2] * np.cos(a) + 0.02 * np.sin(p[:, 1] * 9 + a * 5)) - 0.010, -(p[:, 0] * np.cos(a) + p[:, 2] * np.sin(a))), (-0.6, 0.12, -0.6), (0.6, 1.1, 0.6), "groove", how="paint", melt=0.0)
    # The heart, on the side where one leans.
    for s in (-1, 1):
        m.ball((s * 0.045, 0.98, -0.285), (0.058, 0.058, 0.05), "cream", how="paint", melt=0.0)
    m.shape(lambda p: np.abs(p[:, 0]) * 0.80 + (0.975 - p[:, 1]) * 0.62 - 0.072, (-0.12, 0.84, -0.4), (0.12, 0.975, -0.15), "cream", how="paint", melt=0.0)
    m.ball((-0.16, 0.05, -0.32), (0.20, 0.09, 0.14), "moss", melt=0.03)
    m.ball((0.24, 0.42, 0.20), (0.12, 0.24, 0.10), "moss", melt=0.03)
    # A scarf tied round it, as round a friend.
    wrap(m, (0, 0.62, 0), (0, 1, 0), 0.325, 0.035, 1, "red")
    m.fin([(-0.06, 0.62, -0.335), (0.01, 0.62, -0.34), (0.07, 0.36, -0.375), (0.02, 0.39, -0.375), (-0.03, 0.34, -0.375)], "red", thick=0.014)
    m.ball((-0.02, 0.62, -0.345), (0.050, 0.045, 0.035), "red")
    return m


TAU = np.pi * 2


def hide_barrel():
    """A barrel to hide in: open, dark inside."""
    m = Model("game_hide_barrel", cell=0.021, tris=1500, paints={"wood": WOOD, "gap": WOOD_DARK, "hoop": DENIM, "dark": COFFEE, "pale": WOOD_PALE})

    def round_(p):
        r = np.hypot(p[:, 0], p[:, 2])
        belly = 0.300 + 0.052 * np.cos(np.clip((p[:, 1] - 0.32) / 0.34, -1, 1) * np.pi / 2)
        return np.maximum(r - belly, np.abs(p[:, 1] - 0.32) - 0.32)
    m.shape(round_, (-0.42, -0.02, -0.42), (0.42, 0.68, 0.42), "wood")
    drum(m, (0, 0.10, 0), (0, 0.80, 0), 0.255, 0.255, "dark", how="cut", melt=0.006)
    for k in range(14):
        a = k * TAU / 14
        m.shape(lambda p, a=a: np.maximum(np.abs(p[:, 0] * -np.sin(a) + p[:, 2] * np.cos(a)) - 0.007, 0.27 - (p[:, 0] * np.cos(a) + p[:, 2] * np.sin(a))), (-0.5, -0.02, -0.5), (0.5, 0.7, 0.5), "gap", how="paint", melt=0.0)
    for y, r in ((0.12, 0.340), (0.50, 0.342)):
        m.tube([(np.cos(a) * r, y, np.sin(a) * r) for a in np.linspace(0, TAU, 25)], 0.017, "hoop", sides=5, per=1)
    # A cat has been painted on it.
    m.ball((0, 0.31, -0.35), (0.095, 0.075, 0.06), "pale", how="paint", melt=0.0)
    for s in (-1, 1):
        m.shape(lambda p, s=s: np.maximum(np.maximum(0.33 - p[:, 1], (np.abs(p[:, 0] - s * 0.062) * 1.9 + p[:, 1] - 0.435) * 0.6), p[:, 2] + 0.2), (-0.15, 0.32, -0.42), (0.15, 0.45, -0.2), "pale", how="paint", melt=0.0)
    return m


def hide_lid():
    m = Model("game_hide_lid", cell=0.018, tris=520, paints={"wood": WOOD_PALE, "gap": WOOD, "red": RED})
    drum(m, (0, 0.0, 0), (0, 0.040, 0), 0.335, 0.330, "wood")
    for x in (-0.18, -0.06, 0.06, 0.18):
        m.shape(lambda p, x=x: np.abs(p[:, 0] - x) - 0.006, (-0.36, 0.030, -0.36), (0.36, 0.06, 0.36), "gap", how="paint", melt=0.0)
    m.roll((-0.0, 0.04, -0.11), (0.0, 0.04, 0.11), 0.035, 0.035, "gap", melt=0.02)
    m.ball((0, 0.085, 0), (0.045, 0.040, 0.055), "red")
    return m


def leaf_heap():
    """Somebody has raked the leaves together. It giggles."""
    m = Model("game_leaf_heap", cell=0.034, tris=1900, paints={"heap": AUTUMN[0], "red": AUTUMN[1], "gold": AUTUMN[2], "green": ("a9bf62", "7a944c")})
    m.ball((0, 0.02, 0), (0.62, 0.42, 0.56), "heap")
    m.ball((0.24, 0.03, 0.22), (0.40, 0.27, 0.36), "red", melt=0.05)
    m.ball((-0.32, 0.02, 0.10), (0.36, 0.25, 0.40), "gold", melt=0.05)
    m.ball((0.05, 0.02, -0.34), (0.38, 0.22, 0.28), "red", melt=0.05)
    m.shape(lambda p: p[:, 1] + 0.03, (-1, -0.6, -1), (1, -0.02, 1), how="cut", melt=0.0)
    names = ["gold", "red", "heap", "green", "gold", "red"]
    for k in range(34):
        a = k * 2.399
        h = 1.0 - (k + 0.5) / 34
        t = np.arccos(np.clip(h, 0, 1))
        n = np.array([np.sin(t) * np.cos(a), np.cos(t) * 1.25, np.sin(t) * np.sin(a)])
        at = np.array([0.615 * np.sin(t) * np.cos(a), 0.425 * np.cos(t) + 0.02, 0.555 * np.sin(t) * np.sin(a)])
        n = n / np.linalg.norm(n)
        side = np.cross(n, (0.3, 1.0, 0.2)); side = side / np.linalg.norm(side)
        up = np.cross(side, n)
        turn = jitter(1.4)
        side, up = side * np.cos(turn) + up * np.sin(turn), up * np.cos(turn) - side * np.sin(turn)
        z = 0.115 + jitter(0.03)
        tip = at + n * 0.035
        m.fin([tuple(at - up * z), tuple(at + side * z * 0.62 - up * z * 0.1 + n * 0.02), tuple(tip + up * z * 1.1), tuple(at - side * z * 0.62 - up * z * 0.1 + n * 0.02)], names[k % 6], thick=0.010)
    return m


def hide_blanket():
    """A blanket thrown over something. What can it be?"""
    m = Model("game_hide_blanket", cell=0.026, tris=1700, paints={"cloth": ("8fb6cf", "5f87a4"), "stripe": CREAM, "red": PAINT_RED, "patch": LEMON})

    def cloth(p):
        a = np.arctan2(p[:, 2], p[:, 0])
        r = np.hypot(p[:, 0], p[:, 2] * 1.12)
        low = np.clip(1.0 - p[:, 1] / 0.44, 0, 1)
        far = 0.20 + 0.20 * low ** 0.8 + 0.14 * low ** 4 + (0.020 + 0.040 * low) * np.cos(a * 9 + 0.7 * np.sin(a * 2)) * low
        return np.maximum((r - far) * 0.72, p[:, 1] - 0.44 + 0.55 * r * r)
    m.shape(cloth, (-0.7, -0.02, -0.7), (0.7, 0.5, 0.7), "cloth")
    for k in range(-3, 4):
        m.shape(lambda p, k=k: np.abs(p[:, 0] * 0.8 + p[:, 2] * 0.6 - k * 0.17 - 0.02 * np.sin(p[:, 1] * 8)) - 0.028, (-0.75, -0.05, -0.75), (0.75, 0.6, 0.75), "stripe" if k % 2 else "red", how="paint", melt=0.0)
    m.ball((0.20, 0.26, -0.24), (0.075, 0.075, 0.08), "patch", how="paint", melt=0.0)
    return m


# ------------------------------------------------------------ soap bubbles and the obstacle course

def circle(at, r, axis="z", many=25, ry=None):
    a = np.linspace(0, TAU, many)
    ry = ry or r
    if axis == "z":
        return [(at[0] + np.cos(t) * r, at[1] + np.sin(t) * ry, at[2]) for t in a]
    if axis == "x":
        return [(at[0], at[1] + np.sin(t) * ry, at[2] + np.cos(t) * r) for t in a]
    return [(at[0] + np.cos(t) * r, at[1], at[2] + np.sin(t) * ry) for t in a]


def soap_hoop():
    """The hoop she blows through, held by its end (at zero)."""
    m = Model("game_soap_hoop", cell=0.010, tris=420, paints={"red": RED, "pale": WOOD_PALE})
    m.roll((0, -0.05, 0), (0, 0.16, 0), 0.013, 0.010, "pale")
    m.tube(circle((0, 0.255, 0), 0.095, many=17), 0.012, "red", sides=5, per=1)
    for s in (-1, 1):
        m.fin([(s * 0.035, 0.335, 0.0), (s * 0.085, 0.315, 0.0), (s * 0.078, 0.400, 0.0)], "red", thick=0.012)
    return m


def soap_table():
    """A stump with a tub of foam on it, and hoops standing in a jar."""
    m = Model("game_soap_table", cell=0.021, tris=2300, paints={"bark": BARK, "ring": WOOD_PALE, "tub": DENIM, "hoop": BRASS, "foam": ("fffdf0", "cfe3e2"), "red": RED, "pink": PINK, "jar": CREAM})
    drum(m, (0, -0.1, 0), (0, 0.40, 0), 0.40, 0.33, "bark", soft=0.03)
    for k in range(5):
        a = k * TAU / 5 + 0.4
        m.rope([(np.cos(a) * 0.30, 0.16, np.sin(a) * 0.30), (np.cos(a) * 0.45, 0.02, np.sin(a) * 0.45), (np.cos(a) * 0.56, -0.06, np.sin(a) * 0.56)], [0.075, 0.060, 0.03], "bark", melt=0.05)
    drum(m, (0, 0.36, 0), (0, 0.415, 0), 0.30, 0.30, "ring", how="paint")
    drum(m, (0.05, 0.40, -0.02), (0.05, 0.62, -0.02), 0.185, 0.225, "tub")
    drum(m, (0.05, 0.55, -0.02), (0.05, 0.70, -0.02), 0.195, 0.200, how="cut")
    m.tube(circle((0.05, 0.605, -0.02), 0.222, "y"), 0.016, "hoop", sides=5, per=1)
    m.tube(circle((0.05, 0.445, -0.02), 0.196, "y"), 0.012, "hoop", sides=5, per=1)
    for x, y, z, r in [(0.05, 0.585, -0.02, 0.13), (0.15, 0.60, 0.03, 0.085), (-0.05, 0.605, 0.04, 0.090), (0.02, 0.63, -0.12, 0.078), (0.12, 0.61, -0.11, 0.070), (0.02, 0.675, 0.0, 0.062), (0.19, 0.545, -0.16, 0.055), (0.22, 0.47, -0.17, 0.035)]:
        m.ball((x, y, z), r, "foam", melt=0.012)
    # The hoops, waiting in a jar.
    drum(m, (-0.215, 0.40, 0.06), (-0.215, 0.53, 0.06), 0.058, 0.066, "jar")
    for lean, paint in ((-0.10, "red"), (0.06, "pink")):
        top = np.array([-0.215 + lean, 0.72, 0.06 + lean * 0.4])
        m.roll((-0.215, 0.44, 0.06), tuple(top), 0.011, 0.010, "ring")
        m.tube(circle(tuple(top + (0, 0.075, 0)), 0.075, many=13), 0.011, paint, sides=5, per=1)
    return m


def hurdle():
    """Two short posts with cat ears; the bar lies on their pegs."""
    m = Model("game_hurdle", cell=0.018, tris=1000, paints={"wood": WOOD_PALE, "dark": WOOD_DARK, "red": PAINT_RED, "white": WHITE, "pink": PINK})
    for s in (-1, 1):
        x = s * 0.88
        m.roll((x, -0.08, 0), (x + 0.01 * s, 0.56, 0), 0.050, 0.045, "white")
        for k in range(2):
            m.ball((x, 0.14 + k * 0.24, 0), (0.09, 0.055, 0.09), "red", how="paint", melt=0.0)
        m.ball((x, 0.60, 0), (0.085, 0.070, 0.070), "white", melt=0.01)
        for e in (-1, 1):
            ear(m, (x + e * 0.045, 0.635, 0), 0.055, 0.070, 0.030, "white", "pink", (0, 0, -16 * e), melt=0.008)
        m.roll((x, 0.02, -0.22), (x, 0.02, 0.22), 0.040, 0.040, "dark", melt=0.01)
        m.roll((x - s * 0.02, 0.335, -0.02), (x - s * 0.10, 0.325, -0.02), 0.018, 0.018, "dark")
    return m


def hurdle_bar():
    m = Model("game_hurdle_bar", cell=0.014, tris=420, paints={"white": WHITE, "red": PAINT_RED})
    m.roll((-0.84, 0, 0), (0.84, 0, 0), 0.030, 0.030, "white")
    for x in (-0.6, -0.2, 0.2, 0.6):
        m.ball((x, 0, 0), (0.105, 0.08, 0.08), "red", how="paint", melt=0.0)
    return m


def tunnel():
    """A caterpillar one runs through: striped cloth over hoops, with a face over the way in (toward -Z)."""
    m = Model("game_tunnel", cell=0.036, tris=3000, paints={"one": ("8fc48a", "5d9a6b"), "two": LEMON, "in": ("4f7d63", "37604d"), "rim": PAINT_RED, "eye": WHITE, "dark": COFFEE, "pink": PINK, "wood": WOOD_DARK})
    LONG = 1.05

    def out(p):
        wave = 0.045 * np.cos(p[:, 2] * np.pi * 2 / 0.42)
        return np.maximum(np.hypot(p[:, 0] / 0.98, (p[:, 1] - 0.42) / 1.10) - 0.80 - wave, np.abs(p[:, 2]) - LONG) * 0.85

    def inside(p):
        return (np.hypot(p[:, 0] / 0.98, (p[:, 1] - 0.42) / 1.10) - 0.685) * 0.85
    m.shape(out, (-1.0, -0.1, -1.2), (1.0, 1.5, 1.2), "one")
    for k in (-2, 0, 2):
        m.shape(lambda p, k=k: np.abs(p[:, 2] - k * 0.42) - 0.21, (-1.0, -0.1, -1.2), (1.0, 1.5, 1.2), "two", how="paint", melt=0.0)
    m.shape(inside, (-1.0, -0.2, -1.3), (1.0, 1.5, 1.3), "in", how="cut", melt=0.0)
    m.shape(lambda p: p[:, 1] - 0.0, (-1.2, -0.7, -1.3), (1.2, 0.02, 1.3), how="cut", melt=0.0)
    for z in (-LONG, LONG):
        m.tube([(np.cos(t) * 0.745, 0.42 + np.sin(t) * 0.84, z) for t in np.linspace(-0.55, np.pi + 0.55, 21)], 0.045, "rim", sides=6, per=1)
    for s in (-1, 1):
        m.bead((s * 0.24, 1.38, -LONG + 0.02), (0.150, 0.165, 0.10), "eye", sides=12)
        m.bead((s * 0.215, 1.375, -LONG - 0.075), (0.060, 0.085, 0.03), "dark", sides=10)
        m.bead((s * 0.235, 1.405, -LONG - 0.103), (0.020, 0.026, 0.012), "eye", sides=8)
        m.bead((s * 0.56, 1.02, -LONG - 0.04), (0.085, 0.060, 0.030), "pink", sides=10)
        m.tube([(s * 0.16, 1.45, -LONG + 0.08), (s * 0.22, 1.66, -LONG + 0.06), (s * 0.34, 1.75, -LONG + 0.02)], 0.020, "wood", sides=5, per=3)
        m.bead((s * 0.36, 1.76, -LONG + 0.01), (0.06, 0.06, 0.06), "rim", sides=8)
    return m


def beam():
    """A log to walk along, on two trestles."""
    m = Model("game_beam", cell=0.024, tris=1300, paints={"bark": BARK, "top": WOOD_PALE, "end": CREAM, "dark": WOOD_DARK, "red": PAINT_RED, "rope": ROPE})
    m.roll((0, 0.20, -1.35), (0, 0.20, 1.35), 0.125, 0.115, "bark")
    m.shape(lambda p: 0.285 - p[:, 1], (-0.3, 0.27, -1.5), (0.3, 0.45, 1.5), "top", how="cut", melt=0.0)
    m.shape(lambda p: 0.265 - p[:, 1], (-0.3, 0.25, -1.5), (0.3, 0.45, 1.5), "top", how="paint", melt=0.0)
    for z in (-1.42, 1.42):
        m.ball((0, 0.20, z), (0.09, 0.09, 0.06), "end", how="paint", melt=0.0)
    for z in (-0.95, 0.95):
        for s in (-1, 1):
            m.roll((s * 0.24, -0.06, z), (-s * 0.09, 0.27, z), 0.040, 0.034, "dark")
        wrap(m, (0, 0.20, z), (0, 0, 1), 0.120, 0.014, 3, "rope")
    for z in (-0.45, 0.0, 0.45):
        m.ball((0, 0.29, z), (0.045, 0.03, 0.055), "red", how="paint", melt=0.0)
    return m


def jump_ring():
    """A ring to jump through, between two poles."""
    m = Model("game_jump_ring", cell=0.022, tris=1600, paints={"pole": WHITE, "dark": WOOD_DARK, "red": PAINT_RED, "lemon": LEMON, "rope": ROPE, "pink": PINK})
    for s in (-1, 1):
        m.roll((s * 0.86, -0.1, 0), (s * 0.90, 1.92, 0), 0.050, 0.038, "pole")
        for k in range(4):
            m.ball((s * (0.865 + k * 0.009), 0.25 + k * 0.45, 0), (0.09, 0.085, 0.09), "red", how="paint", melt=0.0)
        m.ball((s * 0.90, 1.97, 0), 0.065, "lemon")
        m.roll((s * 0.86, 0.02, -0.28), (s * 0.86, 0.02, 0.28), 0.045, 0.045, "dark", melt=0.01)
    ring = circle((0, 1.06, 0), 0.69, many=33)
    m.tube(ring, 0.052, "red", sides=7, per=1)
    for k in range(8):
        a = (k + 0.5) * TAU / 8
        m.tube([(np.cos(a + d) * 0.69, 1.06 + np.sin(a + d) * 0.69, 0) for d in np.linspace(-0.17, 0.17, 5)], 0.057, "lemon", sides=7, per=1)
    for s in (-1, 1):
        for y in (1.55, 0.60):
            m.tube([(s * 0.52, y, 0), (s * 0.70, y + 0.03, 0), (s * 0.885, y, 0)], 0.015, "rope", sides=5, per=2)
        ear(m, (s * 0.36, 1.68, 0), 0.24, 0.24, 0.05, "red", "pink", (0, 0, -24 * s), melt=0.01)
    return m


def course_gate():
    """Where the course begins and ends: two poles, a board between them with a paw on it."""
    m = Model("game_course_gate", cell=0.026, tris=2200, paints={"pole": WOOD, "board": PAINT_RED, "dark": WOOD_DARK, "lemon": LEMON, "white": WHITE, "denim": DENIM, "rope": ROPE, "pink": PINK})
    for s in (-1, 1):
        m.rope([(s * 1.05, -0.15, 0), (s * 1.02, 0.7, 0.01), (s * 1.06, 1.5, 0), (s * 1.04, 2.02, 0)], [0.075, 0.062, 0.058, 0.045], "pole")
        m.ball((s * 1.04, 2.06, 0), 0.075, "lemon")
        for k in range(3):
            a = k * TAU / 3 + 0.3
            m.ball((s * 1.05 + np.cos(a) * 0.12, 0.02, np.sin(a) * 0.12), (0.10, 0.075, 0.09), "dark", melt=0.01)
    plank(m, (-1.18, 1.72, -0.03), (1.18, 1.75, -0.03), 0.30, 0.050, "board", up=(0, 0, -1), soft=0.018)
    for s in (-1, 1):
        ear(m, (s * 0.30, 1.88, -0.03), 0.22, 0.20, 0.045, "board", "pink", (0, 0, -12 * s), melt=0.012)
        wrap(m, (s * 1.045, 1.735, 0), (0, 1, 0), 0.085, 0.014, 3, "rope")
    for z in (-0.065,):
        m.ball((0, 1.705, z), (0.075, 0.058, 0.02), "white")
        for k, x in enumerate((-0.085, -0.030, 0.030, 0.085)):
            m.ball((x, 1.775 + (0.022 if k in (1, 2) else 0.0), z), (0.024, 0.030, 0.018), "white")
    names = ["lemon", "white", "denim", "board", "lemon", "white", "denim", "board"]
    for k in range(8):
        x = -0.875 + k * 0.25
        y = 1.565 - 0.09 * (1 - (x / 1.0) ** 2)
        m.fin([(x - 0.085, y, 0.0), (x + 0.085, y, 0.0), (x, y - 0.17, 0.02)], names[k], thick=0.010)
    m.tube([(x, 1.57 - 0.09 * (1 - x ** 2), 0.0) for x in np.linspace(-1.0, 1.0, 9)], 0.012, "rope", sides=5, per=1)
    return m


def pennant():
    """A small flag on a pin: it stands up when that piece is done. Its foot at zero."""
    m = Model("game_pennant", cell=0.012, tris=200, paints={"pole": WHITE, "red": RED})
    m.roll((0, 0, 0), (0, 0.42, 0), 0.013, 0.011, "pole")
    m.ball((0, 0.43, 0), 0.022, "pole")
    m.fin([(0.0, 0.41, 0), (0.24, 0.33, 0.02), (0.0, 0.25, 0)], "red", thick=0.010)
    return m


MODELS = {"game_soap_hoop": soap_hoop, "game_soap_table": soap_table, "game_hurdle": hurdle, "game_hurdle_bar": hurdle_bar, "game_tunnel": tunnel, "game_beam": beam,
          "game_jump_ring": jump_ring, "game_course_gate": course_gate, "game_pennant": pennant,
          "game_hide_tree": hide_tree, "game_hide_barrel": hide_barrel, "game_hide_lid": hide_lid, "game_leaf_heap": leaf_heap, "game_hide_blanket": hide_blanket,
          "game_pebble": pebble, "game_pad_frog": pad_frog, "game_record_post": record_post,
          "game_stick": molkky_stick, "game_throw_line": molkky_line, "game_climb_board": molkky_board, "game_climber": climber,
          **{"game_skittle_%d" % n: skittle(n) for n in range(1, 13)},
          "game_parcel": parcel, "game_parcel_lid": parcel_lid,
          "game_goal": goal, "game_pole": pole, "game_ball_house": ball_house, "game_ball_house_wood": ball_house_wood, "game_scoreboard": scoreboard, "game_score_balls": score_balls,
          "game_bell": bell, "game_stand": stand, "game_wattle": wattle, "game_gate": gate}
