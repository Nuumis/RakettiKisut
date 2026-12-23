"""One portion of every good thing to eat, drink and collect (scripts/treats.gd): one bun, one slice, one handful. She has them in
her hand (scripts/treat_models.gd says how), and their pictures in the bag and the shop are painted from them (64 dots: so each is
known by its outline and two or three clear colours). On a plate they have the size of the other food, props_food.py.

What stands on a plate has its front, or its tip, toward -Z. Cones and things on a stick are upright, with zero at their lower end."""
import numpy as np

from prop_kit import (CRUST, DARK, DENIM, HONEY, IRON, LEAF, LEMON, MOSS, PALE, PINK, PLUM, Prop, RED, ROPE, ROSE, STRAW, TURF, WHITE, WILLOW, WOOD, WOOD2,
                      WOOD3, YELLOW, ellipse, heart, smooth, unit)
from props_food import CARROT, COCOA, CRUMB, SPONGE, _feather, _frond, _scoop, drips

GOLD = ("e2a24c", "b87234")       # the brown of a good crust
PALEBUN = ("f3cd8a", "d3a05a")
SUGAR = ("fffdf0", "ece2c4")
CREAM = ("fff8e2", "ecd9b4")
BUTTER = ("ffe07a", "e8b848")
CINNAMON = ("8a4a26", "633219")
BERRY = ("5a639c", "3d4372")      # blueberries
BERRY2 = ("7f8bc0", "5a639c")
JAM = ("c22f44", "8d2036")
WAFER = ("ecb866", "c78c42")
WAFER2 = ("c98a44", "9f662e")
FRESH = ("86c25a", "5a9444")
CUCUMBER = ("d6e8a4", "aecb7c")
GLASS = ("e2efe4", "b5d0c2")


def wide_at(rows, y):
    """How wide a turned thing (its profile from below) is at the height y."""
    return float(np.interp(y, [r[1] for r in rows], [r[0] for r in rows]))


def on_skin(rows, a, y, flat=1.0):
    """A place on a turned thing, and the way that is out there."""
    e = .0025
    slope = (wide_at(rows, y + e) - wide_at(rows, y - e)) / (2 * e)
    return round_(a, wide_at(rows, y), y), unit(round_(a, 1, -slope))


def round_(a, r, y):
    return np.array([np.sin(a) * r, y, np.cos(a) * r])


def soften(m, since, middle, much=.6):
    """The light falls on all little shapes made after `since` more as on one round thing round `middle`: calmer to look at,
    and its painted picture gets no ink line round every grain."""
    middle = m._place(middle)
    for e in m.extra[since:]:
        out = e[0].astype(float) - middle
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
        n = e[1].astype(float) * (1 - much) + out * much
        wrong = np.einsum("ij,ij->i", n, e[1].astype(float)) < .05      # (clay.py turns a piece whose normals look the other way)
        n[wrong] = e[1][wrong]
        e[1] = (n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)).astype(np.float32)


def hail(m, spots, size, paint="sugar"):
    """Pearl sugar: little corners of white, on places with the way that is up there."""
    for p, up in spots:
        s = size * m.rng.uniform(.75, 1.2)
        up = unit(up)
        side = unit(np.cross(up, (0, 0, 1) if abs(up[2]) < .8 else (1, 0, 0)))
        other = np.cross(up, side)
        a = m.rng.uniform(0, 6.28)
        q = [np.asarray(p) + (side * np.cos(a + k * np.pi / 2) + other * np.sin(a + k * np.pi / 2)) * s * .62 - up * s * .15 for k in range(4)]
        top = [v + up * s * .8 + (np.asarray(p) - v) * .35 for v in q]
        m.poly(q + top, [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], paint, 20, away=np.asarray(p) - up * s)


# ---- from the oven

def bun():
    """A soft round bun with an eye of butter in the middle, and pearl sugar."""
    m = Prop("bun", {"bun": GOLD, "pale": PALEBUN, "butter": BUTTER, "gold": ("f6c24e", "d89a34"), "sugar": SUGAR, "shine": ("f6cf8c", "e2a24c")}, cell=.0040, tris=620)
    m.ball((0, .0295, 0), (.065, .0305, .065), "bun", melt=0)
    m.ball((0, .038, 0), (.050, .028, .050), "bun", melt=.016)
    m.ring((0, .001, 0), .058, .017, "pale", how="paint")
    m.ball((0, .080, 0), (.030, .026, .030), how="cut", melt=.012)
    m.slice((0, .004, 0), (0, -1, 0), melt=.006)
    # The eye: a melted pool that has run a little to one side, and sugar in it.
    m.lathe([(.031, .0545), (.0275, .0600), (.015, .0590), (0, .0585)], "gold", sides=20, folds=5, deep=[.08, .07, .04, 0], crease=80, closed=False)
    m.lathe([(.0205, .0588), (.0165, .0625), (0, .0640)], "butter", at=(-.002, 0, -.002), sides=15, folds=3, deep=[.10, .10, 0], crease=80, closed=False)
    spots = []
    for k in range(12):
        a, r = k * 2.39996, (.041, .053)[k % 2] + m.rng.uniform(-.002, .002)
        y = .0365 + .029 * np.sqrt(max(1 - (r / .0575) ** 2, .02))
        spots.append((round_(a, r, y), round_(a, r * .7, .03)))
    n = len(m.extra)
    hail(m, spots, .0100)
    soften(m, n, (0, .010, 0), .75)
    m.ribbon([round_(a, .0455, .0520 + .001) for a in np.linspace(3.5, 4.6, 6)], [0, .004, .006, .006, .004, 0], "shine", up=(-.5, .75, -.3), lift=.0012)
    m.marks["radius"] = [.07]
    return m


def cinnamon_bun():
    """A korvapuusti: a roll pressed in the middle, so that its two ends turn up like ears, with cinnamon in every turn."""
    m = Prop("cinnamon_bun", {"bun": GOLD, "pale": PALEBUN, "cinnamon": CINNAMON, "sugar": SUGAR, "shine": ("f6cf8c", "e2a24c")}, cell=.0042, tris=500)
    tilt = 21
    for s in (-1, 1):
        with m.put((.036 * s, .041, 0), turn=(0, 0, tilt * s)):
            m.drum((-.024 * s, 0, 0), (.024 * s, 0, 0), .036, .043, "bun", soft=.010, melt=.014)
            m.drum((.021 * s, 0, 0), (.030 * s, 0, 0), .040, .040, "pale", how="paint", soft=.002)
    m.roll((0, .030, -.030), (0, .030, .030), .027, .027, "bun", melt=.022)
    m.slice((0, .004, 0), (0, -1, 0), melt=.006)
    for s in (-1, 1):
        with m.put((.036 * s, .041, 0), turn=(0, 0, tilt * s)):
            # The spiral on each ear, and the edge of the dough where the roll ends.
            spiral = [(.0247 * s, np.sin(a * s) * r, np.cos(a * s) * r) for a, r in ((t * .43 + 2.2, .0360 - .00136 * t) for t in range(25))]
            m.ribbon(spiral, [.0] + [.0072] * 20 + [.0066, .0060, .0048, 0], "cinnamon", up=(s, 0, 0), lift=.0016)
            for x, r in ((.004, .0405), (-.012, .0382)):
                arc = [(x * s, np.cos(a) * r, np.sin(a) * r) for a in np.linspace(-1.15, 1.15, 9)]
                for i in range(1):
                    m.ribbon(arc, [0, .0030, .0046, .0052, .0054, .0052, .0046, .0030, 0], "cinnamon", up=(0, 1, 0), lift=.0014)
    spots = []
    for k in range(12):
        s = (-1) ** k
        z = -.026 + .052 * ((k * .7549) % 1)
        x = s * m.rng.uniform(.012, .046)
        # (on the slope of its ear)
        u = np.array([np.cos(np.radians(tilt)) * s, np.sin(np.radians(tilt)), 0])
        n = np.array([-np.sin(np.radians(tilt)) * s, np.cos(np.radians(tilt)), 0])
        t = (abs(x) - .036) * .9
        r = np.sqrt(max((.0395 + .003 * t / .024) ** 2 - z * z, 0))
        spots.append((np.array([.036 * s, .041, 0]) + u * t + n * r + (0, 0, z), n + np.array([0, 0, z * 18])))
    n = len(m.extra)
    hail(m, spots, .0092)
    soften(m, n, (0, -.04, 0), .75)
    m.marks["radius"] = [.08]
    return m


def cookie():
    """A big chocolate cookie, thick and a little cracked."""
    m = Prop("cookie", {"dough": ("dfa35c", "b57439"), "pale": ("efc27e", "cf955a"), "choco": ("6d3d27", "472417"), "choco2": ("8f5636", "633722"), "crack": ("b06c38", "87502a")}, cell=.0042, tris=420)
    m.drum((0, .0, 0), (0, .017, 0), .0600, .0560, "dough", soft=.008, melt=0)
    m.ball((0, .012, 0), (.050, .0095, .050), "dough", melt=.006)
    for k in range(9):
        a = k / 9 * 6.283 + m.rng.uniform(-.2, .2)
        r = .0545 + m.rng.uniform(-.002, .003)
        m.ball(round_(a, r, .009), (.015, .0085, .015), "dough", melt=.008)
        if k % 2:
            m.ball(round_(a + .2, r - .006, .018), (.016, .006, .014), "pale", how="paint")
    top = lambda x, z: .0215 - 1.35 * (x * x + z * z)
    for k, (x, z, s) in enumerate(((-.022, -.024, 1.25), (.020, -.030, 1.0), (.036, .002, 1.2), (.004, .002, 1.3), (-.036, .012, 1.0), (-.012, .034, 1.2), (.024, .031, 1.05), (-.006, -.046, .8), (-.046, -.012, .75), (.047, -.020, .7))):
        r = .0105 * s
        # A lump of chocolate with corners, half sunk into it.
        n = 5 + k % 2
        with m.put((x, top(x, z) - .0025, z), turn=(z * 260 + m.rng.uniform(-9, 9), k * 47, -x * 260)):
            m.lathe([(r, 0), (r * .92, .0052 * s), (r * .55, .0082 * s), (0, .0080 * s)], paint=lambda b, i: "choco2" if b == 2 or (b == 1 and i == k % n) else "choco", sides=n, crease=28, closed=False)
    for line in (((-.052, -.030), (-.036, -.034), (-.030, -.042)), ((.030, -.014), (.022, -.008), (.018, .006), (.022, .014)), ((-.020, .012), (-.024, .022), (-.034, .030)), ((.006, .020), (.012, .036), (.010, .048))):
        m.ribbon([(x, top(x, z) + .0002, z) for x, z in line], .0030, "crack", per=2, lift=.0011)
    m.marks["radius"] = [.065]
    return m


def star_cookie():
    """A star of gingerbread with lemon icing, and it is asleep."""
    m = Prop("star_cookie", {"dough": ("b8703c", "8a4c28"), "ice": ("ffe58c", "e9bd58"), "white": SUGAR, "dark": ("6a3a24", "4a2718"), "rose": ("f2a08e", "d87a72"), "red": RED})

    def star(r, inner, fine):
        # (round points: each is made of three)
        p = []
        for k in range(10):
            a = k / 10 * 6.28319
            q = r if k % 2 == 0 else r * inner
            for off in ((-.17, 0, .17) if k % 2 == 0 else (0,)):
                p.append((np.sin(a + off) * q * (.93 if off else 1), np.cos(a + off) * q * (.93 if off else 1)))
        return smooth(p, fine)
    with m.put(turn=(-90, 0, 0)):
        m.cut(star(.071, .60, 3), .015, "dough", at=(0, 0, .0075), edge=.0050, crease=60)
        m.cut(star(.0585, .60, 2), .006, "ice", at=(0, 0, .0165), edge=.0028, crease=60, back="flat")
        z = .0195
        for s in (-1, 1):
            m.ribbon([(.0165 * s + np.cos(t) * .0070, .007 - np.sin(t) * .0052, z) for t in np.linspace(0, np.pi, 6)], [.0020, .0032, .0036, .0036, .0032, .0020], "dark", up=(0, 0, 1), pointed=False)
            m.spot((.0235 * s, -.0055, z), .0110, .0075, "rose", up=(0, 0, 1), sides=8)
        m.ribbon([(np.cos(t) * .0052, -.0035 - np.sin(t) * .0042, z) for t in np.linspace(0, np.pi, 5)], [.0018, .0028, .0030, .0028, .0018], "dark", up=(0, 0, 1), pointed=False)
        # Pearls of sugar out in its points.
        for k in range(5):
            a = k / 5 * 6.28319
            for r, s, paint in ((.0475, .0050, "white"), (.0365, .0034, "red" if k in (1, 4) else "white")):
                if k in (0, 1, 4) or r > .04:
                    m.dome((np.sin(a) * r, np.cos(a) * r, z - .0006), s, s * .95, paint, sides=7, rows=2, turn=(90, 0, 0))
    m.marks["radius"] = [.075]
    return m


def _wedge(r, half, n=5, fine=True, wave=0.0, seed=0.0):
    """The outline of a slice, its tip at (0, 0) and its round side `r` away along +y (behind it when it lies: see pancake)."""
    a = np.linspace(-half, half, n)
    return [(0, 0)] + [(np.sin(t) * r * (1 + wave * np.sin(i * 2.4 + seed)), np.cos(t) * r * (1 + wave * np.sin(i * 2.4 + seed))) for i, t in enumerate(a)][::-1]


def pancake():
    """A thin pancake folded in four, with jam that wants to get out in front, a dab of cream and berries."""
    m = Prop("pancake", {"cake": ("eec079", "cb8f48"), "brown": ("c98443", "9d5f2f"), "jam": JAM, "jam2": ("e2566a", "b83a50"), "cream": SUGAR, "berry": BERRY, "berry2": BERRY2, "leaf": FRESH})
    # Drawn with its round side behind (+z) and turned round here. Four thin layers, with jam between them.
    m.grown(1.0, 180)
    def layer(y, r, half, turn, wave, seed, lift=0.0, paint="cake", thick=.0062, tip=.012):
        out = _wedge(r, np.radians(half), 9, wave=wave, seed=seed)
        out = [(-.010, tip), (0, tip * .55), (.010, tip)] + out[1:]
        with m.put((0, y, -.056), turn=(0, turn, 0)):
            with m.put(turn=(90 - lift, 0, 0)):
                m.cut(out, thick, paint, edge=.0028, crease=65)
    layer(.0035, .126, 43, 3, .014, .3)
    layer(.0098, .123, 42, -4, .012, 2.0)
    layer(.0150, .127, 36, 0, .030, 1.0, paint="jam", thick=.0055, tip=.03)
    layer(.0205, .124, 43, 4, .016, 4.0, lift=1)
    layer(.0270, .118, 41, -2, .014, 5.1, lift=1.5)
    # Jam runs over the lower layers.
    for a, long, w in ((-29, .016, .0085), (-7, .013, .0070), (15, .017, .0090), (33, .012, .0066)):
        t = np.radians(a)
        d = np.array([np.sin(t), 0, np.cos(t)])
        p = np.array([0, 0, -.056]) + d * .1265
        m.cord([p - d * .012 + (0, .016, 0), p + (0, .0150, 0), p + d * .004 + (0, .0145 - long * .45, 0), p + d * .003 + (0, max(.0145 - long, .002), 0)], [w * .7, w * .8, w * .75, w * .95], "jam", sides=6, per=2)
    y = lambda z: .0302 + .026 * (z + .056)
    # Lace of brown where it touched the pan.
    for x, z, w, h in ((-.032, .044, .020, .011), (.0, .053, .024, .009), (.036, .041, .018, .012), (-.018, .024, .014, .010), (.027, .020, .015, .010), (.004, -.022, .012, .016), (-.047, .030, .010, .009), (.012, -.036, .008, .009), (-.010, -.006, .010, .010), (.050, .024, .009, .008)):
        m.spot((x, y(z), z), w, h, "brown", up=(0, 1, -.026), sides=9, lift=.0012)
    with m.put((.004, y(.014) - .001, .014)):
        m.lathe([(.027, 0), (.029, .003), (.022, .0065), (0, .0075)], "jam", sides=14, folds=5, deep=[.13, .13, .08, 0], crease=80, closed=False)
        m.lathe([(.019, .005), (.0205, .010), (.016, .0165), (.0105, .0195), (.0105, .0225), (.004, .0290), (0, .0310)], "cream", sides=12, folds=6, deep=[.08, .10, .10, .06, .10, 0, 0], crease=70, closed=False)
        for x, z, r in ((-.020, -.010, .0092), (.017, -.017, .0098), (.022, .010, .0085)):
            m.bead((x, .0125, z), r, "berry", sides=8)
            m.spot((x, .0125 + r, z), r * .95, r * .95, "berry2", up=(x * 8, 1, z * 8), sides=5, lift=.0003)
        m.leaf((.004, .019, .012), (.012, .032, .034), .016, "leaf")
        m.leaf((-.004, .019, .012), (-.016, .028, .032), .015, "leaf")
    m.marks["radius"] = [.085]
    return m


def apple_red():
    """A red apple with a stalk and a leaf."""
    m = Prop("apple_red", {"red": ("e0323a", "a92033"), "stem": DARK, "leaf": FRESH, "shine": ("f79a90", "dd6260"), "dip": ("b9a13e", "8a6a2c")}, cell=.0040, tris=560)
    m.ball((0, .043, 0), (.050, .043, .050), "red", melt=0)
    m.ball((0, .058, 0), (.052, .034, .052), "red", melt=.020)
    for k in range(5):
        a = k / 5 * 6.283 + .5
        m.ball(round_(a, .021, .0125), .0155, "red", melt=.014)
        m.ball(round_(a, .028, .080), .0190, "red", melt=.016)
    m.ball((0, .101, 0), (.024, .024, .024), how="cut", melt=.014)
    m.ball((0, .080, 0), (.0135, .010, .0135), "dip", how="paint")
    m.cord([(0, .072, 0), (.002, .092, .001), (.012, .108, .003)], [.0034, .0030, .0046], "stem", sides=6, per=2)
    m.leaf((.003, .090, .001), (.050, .113, -.016), .030, "leaf", bow=.20)
    m.cord([(.003, .090, .001), (.020, .1010, -.005)], [.0016, .0010], "stem", sides=3, per=1)
    y = lambda a, h: np.array([0, h, 0]) + round_(a, .0545, 0)
    line = []
    for a, h in ((4.35, .083), (4.18, .076), (4.10, .067), (4.08, .058)):
        p = np.array([[np.sin(a) * .07, h, np.cos(a) * .07]], np.float32)
        d = round_(a, 1, 0).astype(np.float32)
        for _ in range(16):
            p -= d * np.maximum(m._shape_at(p), 0) * .9
        line.append(p[0].astype(float))
    m.ribbon(line, [0, .0080, .0070, 0], "shine", up=round_(4.15, 1, .5), lift=.0022)
    m.marks["radius"] = [.055]
    return m


def _strawberry(m, at, r, turn=(0, 0, 0), red="red", green="leaf", seeds="seed", sides=12, many=20, crown=6, stalk=True, long=1.0):
    """A strawberry that hangs from its green star: the star at `at` + 2 r, its tip at `at`."""
    rows = [(0, 0), (.24, .10), (.56, .46), (.86, 1.02), (.98, 1.44), (.90, 1.78), (.55, 1.98), (.0, 1.94)]
    rows = [(a * r, b * r * long) for a, b in rows]
    with m.put(at, turn):
        m.lathe(rows, red, sides=sides, crease=85)
        for k in range(many):
            y = (.42 + 1.32 * (k + .5) / many) * r * long
            a = k * 2.39996
            q = wide_at(rows, y)
            up = unit((np.sin(a), (.30 if y > 1.5 * r * long else -.42), np.cos(a)))
            m.spot((np.sin(a) * q, y, np.cos(a) * q), .105 * r, .20 * r, seeds, up=up, along=(np.cos(a), 0, -np.sin(a)), sides=4, lift=.022 * r)
        top = 1.97 * r * long
        for k in range(crown):
            a = k / crown * 6.283 + .3
            d = round_(a, 1, 0)
            m.leaf(d * .05 * r + (0, top, 0), d * (.92 + .12 * (k % 2)) * r + (0, top - (.10 - .22 * (k % 2)) * r, 0), .50 * r, green, bow=.20)
        if stalk:
            m.cord([(0, top - .02 * r, 0), (.05 * r, top + .30 * r, .02 * r), (.22 * r, top + .52 * r, .02 * r)], [.09 * r, .065 * r, .085 * r], green, sides=5, per=2)


def strawberry_cake_slice():
    """A slice of the strawberry cake, with the biggest strawberry."""
    m = Prop("strawberry_cake_slice", {"sponge": SPONGE, "cream": SUGAR, "pink": ("f7b9b0", "e0918d"), "jam": JAM, "red": RED, "leaf": FRESH, "seed": ("ffdf8a", "e0b050"), "cut": ("ef6a62", "c6434c")})
    half, r = 25, .138
    with m.put((0, 0, -.082)):
        arc = (-half, half)
        rows = [(0, 0), (r, 0), (r, .021), (r, .026), (r, .030), (r, .050), (r, .055), (r, .059), (r, .077), (r - .003, .086), (r - .010, .089), (0, .089)]
        side = ["sponge", "sponge", "jam", "cream", "sponge", "cream", "jam", "sponge", "pink", "pink", "pink", "pink"]
        m.lathe(rows, paint=lambda b, i: "pink", sides=6, arc=arc, crease=50, inside=side[:11])
        # (the icing on top hangs over all its edges a little)
        for s in (-1, 1):
            a = np.radians(half * s)
            d = np.array([np.sin(a), 0, np.cos(a)])
            n = np.array([np.cos(a), 0, -np.sin(a)]) * s
            steps = [(.004, .006), (.018, .010), (.030, .021), (.041, .010), (.056, .008), (.070, .018), (.082, .009), (.098, .008), (.112, .024), (.124, .010), (r, .008)]
            pts, faces = [], []
            for q, drop in steps:
                pts += [d * q + (0, .0895, 0) - n * .004, d * q + n * .0035 + (0, .0875, 0), d * q + n * .0045 + (0, .088 - drop * .72, 0), d * q + n * .0002 + (0, .088 - drop, 0)]
            for i in range(len(steps) - 1):
                for k in range(3):
                    faces.append((i * 4 + k, i * 4 + k + 1, i * 4 + k + 5, i * 4 + k + 4))
            # Which way each looks is told by the slice's middle.
            m.poly(pts, faces, "pink", 75, away=(0, .05, r * .6))
            # Halves of strawberries in the cream.
            for q, w in ((.052, .017), (.088, .019), (.118, .016)):
                m.spot(d * q + (0, .0525, 0), w, .0125, "cut", up=n, along=d, sides=9, lift=.0012)
                m.spot(d * q + (0, .0525, 0), w * .45, .005, "cream", up=n, along=d, sides=7, lift=.0020)
        # Cream piped along the round edge.
        for a in (-17.5, 0, 17.5):
            t = np.radians(a)
            with m.put(np.array([np.sin(t), 0, np.cos(t)]) * (r - .018) + (0, .088, 0), turn=(0, a, 0)):
                m.lathe([(.0165, 0), (.0180, .005), (.0125, .0125), (.0085, .0150), (.0035, .0225), (0, .0240)], "cream", sides=12, folds=6, deep=[.09, .12, .11, .08, 0, 0], crease=65, closed=False)
    with m.put((.002, .0905, -.014)):
        m.lathe([(.026, 0), (.027, .004), (.018, .008), (0, .008)], "cream", sides=12, folds=6, deep=.08, crease=65, closed=False)
        _strawberry(m, (.003, .058, .003), .0258, turn=(180, 30, 8), sides=11, many=15, crown=0, stalk=False)
        for k in range(5):
            a = k / 5 * 6.283 + .5
            m.leaf(round_(a, .010, .006), round_(a, .036, .0125 - .002 * (k % 2)), .015, "leaf", bow=.14)
    m.marks["radius"] = [.085]
    return m


def blueberry_pie():
    """A slice of blueberry pie under a lattice; the filling has run out on one side."""
    m = Prop("blueberry_pie", {"crust": GOLD, "pale": PALEBUN, "fill": ("5b4a86", "3c2f62"), "berry": BERRY, "berry2": BERRY2, "cream": SUGAR, "wet": ("7a62a4", "56447e")})
    half, r = 27, .140
    with m.put((0, 0, -.084)):
        arc = (-half, half)
        m.lathe([(0, 0), (r - .014, 0), (r, .040), (r - .011, .041), (r - .022, .037), (0, .037)], paint=lambda b, i: ("crust", "crust", "crust", "crust", "fill")[b], sides=6, arc=arc, crease=45,
                inside=["pale", "fill", "fill", "fill", "fill"])
        for s in (-1, 1):
            a = np.radians(half * s)
            d, n = np.array([np.sin(a), 0, np.cos(a)]), np.array([np.cos(a), 0, -np.sin(a)]) * s
            up = (0, 1, 0)
            # The bottom crust, seen in the cut, and berries in the filling.
            m.poly([d * .001 + n * .0008, d * (r - .012) + n * .0008, d * (r + .001) + (0, .041, 0) + n * .0008, d * (r - .013) + (0, .041, 0) + n * .0008, d * (r - .021) + (0, .009, 0) + n * .0008, d * .003 + (0, .009, 0) + n * .0008],
                   [(0, 1, 4, 5), (1, 2, 3, 4)], "pale", away=(0, .02, r * .6))
            for q, y, w in ((.030, .024, .014), (.054, .018, .015), (.074, .027, .015), (.096, .019, .016), (.113, .030, .013)):
                m.dome(d * q + (0, y, 0) - n * .001, w * .5, w * .30, "berry" if q != .054 else "wet", sides=7, rows=1, turn=_facing(n))
        # The rim, pressed with a thumb.
        for k in range(6):
            t = np.radians(-half + (k + .5) * half / 3)
            c = np.array([np.sin(t), 0, np.cos(t)]) * (r - .003) + (0, .040, 0)
            m.bead(c, (.0128, .0085, .0120), "crust", turn=(0, np.degrees(t) + 18, 0), sides=8)
        # Berries on top, and the lattice over them.
        for k, (x, z) in enumerate(((0, .040), (-.013, .063), (.014, .066), (-.031, .093), (.002, .090), (.030, .097), (-.018, .112), (.018, .113), (-.043, .106), (.044, .109))):
            rr = .0085 + .0012 * (k % 3)
            m.dome((x, .0355, z), rr, rr * .95, "berry" if k % 3 else "berry2", sides=7, rows=2)
        strip = lambda a, b, w=.0125: m.beam([np.array(a, float), (np.array(a, float) + b) / 2 + (0, .0055, 0), np.array(b, float)], w, .0062, "pale", edge=.0022, per=2, crease=60)
        strip((-.030, .042, .060), (.050, .041, .120))
        strip((.026, .042, .052), (-.048, .041, .118))
        strip((-.044, .043, .088), (.018, .041, .134))
        strip((.044, .044, .086), (-.012, .041, .134))
    # Whipped cream on its tip, and a drop that got away.
    with m.put((.0, .036, -.026)):
        m.lathe([(.020, 0), (.022, .006), (.016, .0145), (.0105, .0175), (.0100, .0210), (.004, .0290), (0, .0305)], "cream", sides=12, folds=6, deep=[.07, .11, .11, .07, .10, 0, 0], crease=68, closed=False)
        m.bead((.006, .0265, -.007), .0088, "berry", sides=8)
        m.spot((.006, .0353, -.007), .008, .008, "berry2", sides=5, lift=.0004)
    m.marks["radius"] = [.088]
    return m


def _facing(n):
    """The turn that takes the y axis to the level way `n`."""
    return (90, np.degrees(np.arctan2(n[0], n[2])), 0)


def carrot_cake():
    """A square of carrot cake: two layers, cream cheese, and a carrot of marzipan."""
    m = Prop("carrot_cake", {"cake": ("cf8748", "a05f30"), "cream": SUGAR, "carrot": CARROT, "nut": ("8d5a36", "653d24"), "leaf": FRESH, "line": ("cf6a2e", "a04c22"), "crumb": ("e2a463", "bb7a40")}, cell=.0050, tris=420)
    w, d = .098, .080
    m.slab((0, .0165, 0), (w, .032, d), "cake", soft=.0040, melt=0)
    m.slab((0, .0365, 0), (w + .003, .010, d + .003), "cream", soft=.0046, melt=0)
    m.slab((0, .0565, 0), (w, .032, d), "cake", soft=.0040, melt=0)
    m.slab((0, .0775, 0), (w + .005, .015, d + .005), "cream", soft=.0068, melt=0)
    for x, z, long in ((-.034, -1, .017), (-.012, -1, .010), (.018, -1, .021), (.038, -1, .011)):
        m.roll((x, .075, -d / 2 - .0005), (x, .075 - long, -d / 2 - .0005), .0066, .0058, "cream", melt=.010)
    for z, s, long in ((-.022, -1, .012), (.004, -1, .020), (.026, -1, .011), (-.018, 1, .019), (.012, 1, .012)):
        m.roll((s * (w / 2 + .0005), .075, z), (s * (w / 2 + .0005), .075 - long, z), .0066, .0058, "cream", melt=.010)
    # Shreds of carrot and nuts in the cake.
    for k in range(20):
        side = ((0, 0, -1), (-1, 0, 0), (0, 0, -1), (1, 0, 0))[k % 4]
        up = np.array(side, float)
        along = np.cross(up, (0, 1, 0))
        reach = (w if side[2] else d) * .42
        y = (.0165 if (k // 4) % 2 else .0545) + m.rng.uniform(-.0095, .0085)
        at = up * ((d if side[2] else w) / 2) + along * reach * (((k * .618) % 1) * 2 - 1) + (0, y, 0)
        paint = ("carrot", "crumb", "carrot", "nut", "carrot")[k % 5]
        m.spot(at, .0105 if paint == "carrot" else .0070, .0036 if paint == "carrot" else .0058, paint, up=up, along=along + np.array([0, m.rng.uniform(-1, 1), 0]), sides=5, lift=.0012)
    # The marzipan carrot lies on top.
    with m.put((.004, .0935, -.004), turn=(0, 38, 0)):
        with m.put((0, 0, -.034), turn=(90, 0, 0)):
            m.lathe([(0, 0), (.0042, .003), (.0085, .022), (.0118, .046), (.0112, .054), (.006, .058), (0, .057)], "carrot", sides=9, crease=80)
        for j, z in enumerate((-.012, .002, .013)):
            q = .0085 + .0022 * j
            m.ribbon([((-1) ** j * q * .75, q * .66, z), (0, q * 1.0, z + .001), ((-1) ** j * -q * .35, q * .94, z)], .0026, "line", lift=.0011)
        for a in (-30, 0, 32):
            t = np.radians(a)
            m.leaf((0, .001, .021), (np.sin(t) * .028, .010 - abs(a) * .0001, .021 + np.cos(t) * .028), .0125, "leaf", bow=.15)
    for x, z, a in ((-.034, -.024, 20), (-.028, .026, 100), (.036, .024, 60), (.036, -.026, 150)):
        with m.put((x, .0855, z), turn=(8, a, 0)):
            m.lathe([(.0075, -.001), (.0068, .004), (.003, .0062), (0, .0056)], "nut", sides=7, folds=3, deep=[.15, .16, .1, 0], crease=50, closed=False)
    m.marks["radius"] = [.07]
    return m


def pizza():
    """A slice of pizza whose cheese hangs over its edges."""
    m = Prop("pizza", {"crust": GOLD, "pale": PALEBUN, "cheese": ("ffd566", "e5a63c"), "sauce": ("d0432f", "9c2d28"), "salami": ("cc4438", "9c2c2e"), "fat": ("ee8a74", "cc6258"), "leaf": ("55a052", "357a44"), "olive": ("4c4a58", "322f3e")}, cell=.0048, tris=560)
    half, r = 24, .158
    n = [np.array([np.cos(np.radians(half)) * s, 0, -np.sin(np.radians(half))]) for s in (-1, 1)]
    with m.put((0, 0, -.092)):
        def sector(y0, y1, far, paint, inset, soft):
            m.shape(lambda p: _sector(p, y0, y1, far, n, inset, soft), (-far * .5, y0 - .002, -.004), (far * .5, y1 + .002, far + .002), paint, melt=0)
        sector(.0, .0085, r - .004, "pale", 0, .003)
        sector(.0075, .0125, r - .016, "sauce", -.0005, .002)
        sector(.0108, .0190, r - .020, "cheese", -.0022, .0038)
        # Long drops of cheese along both its sides and at its tip.
        for s, q, long in ((-1, .046, .012), (-1, .080, .022), (-1, .112, .013), (1, .036, .010), (1, .064, .019), (1, .100, .024)):
            d = np.array([np.sin(np.radians(half)) * s, 0, np.cos(np.radians(half))])
            p = d * q + n[(s + 1) // 2] * .0028
            m.roll(p + (0, .0145, 0), p + (0, .0170 - long, 0), .0058, .0050, "cheese", melt=.008)
        m.roll((0, .0145, .004), (0, .003, .001), .0062, .0052, "cheese", melt=.008)
        # The crust along the round side, with bubbles.
        t = np.radians(np.linspace(-half - 1.5, half + 1.5, 7))
        m.rope([(np.sin(a) * (r - .004), .0125, np.cos(a) * (r - .004)) for a in t], [.0135, .0150, .0158, .0150, .0162, .0150, .0135], "crust", melt=.004, per=2)
        for a, q in ((-14, .011), (5, .012), (17, .010)):
            m.ball((np.sin(np.radians(a)) * (r - .001), .0215, np.cos(np.radians(a)) * (r - .001)), (q, .0075, q), "crust", melt=.008)
        top = .0192
        for x, z, w, a in ((-.018, .110, .0205, 10), (.026, .088, .0200, -20), (-.004, .058, .0170, 30)):
            with m.put((x, top - .001, z), turn=(m.rng.uniform(-4, 4), a, m.rng.uniform(-4, 4))):
                m.lathe([(w, 0), (w * 1.02, .0036), (w * .86, .0046), (0, .0034)], "salami", sides=13, crease=50, closed=False)
                for k in range(5):
                    b = k * 2.4 + a
                    m.spot((np.sin(b) * w * (.25 + .10 * k), .0040, np.cos(b) * w * (.25 + .10 * k)), .0055, .0045, "fat", sides=6, lift=.0008)
        for x, z in ((.020, .122), (-.026, .080), (.006, .032)):
            m.hoop((x, top + .0014, z), .0062, .0028, "olive", sides=9, round_=5)
        for root, tip in (((-.002, .083), (.006, .108)), ((.004, .083), (-.018, .094))):
            m.leaf((root[0], top + .001, root[1]), (tip[0], top + .008, tip[1]), .0165, "leaf", bow=.16)
    m.marks["radius"] = [.095]
    return m


def _sector(p, y0, y1, far, n, inset, soft):
    """How far places are from a slice that lies between two sides, with soft edges."""
    a = p[:, 0] * n[0][0] + p[:, 2] * n[0][2] + inset
    b = p[:, 0] * n[1][0] + p[:, 2] * n[1][2] + inset
    c = np.hypot(p[:, 0], p[:, 2]) - far
    d = np.abs(p[:, 1] - (y0 + y1) / 2) - (y1 - y0) / 2
    k = np.stack([a, b, c, d], 1) + soft
    return np.linalg.norm(np.maximum(k, 0), axis=1) + np.minimum(k.max(axis=1), 0) - soft


def bread_small():
    """A small loaf that has burst open along three cuts."""
    m = Prop("bread_small", {"crust": ("cf8b42", "9d5f2c"), "pale": ("fae0aa", "e2b978"), "flour": ("fbedcb", "e2c592"), "dark": ("a9652f", "7a4622"), "low": ("e9b36c", "bd7e40")}, cell=.0050, tris=420)
    m.ball((0, .034, 0), (.090, .040, .052), "crust", melt=0)
    m.ball((0, .040, 0), (.070, .038, .046), "crust", melt=.02)
    m.slice((0, .004, 0), (0, -1, 0), melt=.008)
    m.slab((0, .0, 0), (.2, .020, .12), "low", how="paint", soft=.004)

    def skin(x, z, more):
        p = np.array([[x, .12, z]], np.float32)
        for _ in range(18):
            p[:, 1] -= np.maximum(m._shape_at(p), 0) * .9
        return np.array((x, float(p[0, 1]) + more, z))
    # Where the crust opened: soft and pale inside, and the crust curls up on one side of it.
    for x0, long in ((-.047, .030), (-.002, .037), (.043, .030)):
        def cut(u, v, x0=x0, long=long):
            z = (2 * u - 1) * long
            w = .0125 * np.sqrt(max(1 - (2 * u - 1) ** 2, 0)) + .0004
            return skin(x0 + .36 * z + (v - .5) * 2 * w, z, .0016 + .0016 * np.sin(np.pi * v))
        m.sheet(cut, 9, 3, "pale", thick=0, under=False, crease=75)
        lip = [cut(u, 0) + (0, .0004, 0) for u in np.linspace(.03, .97, 8)]
        m.cord(lip, [.0016, .0030, .0040, .0046, .0046, .0040, .0030, .0016], "dark", sides=5, per=1)
    rng = m.rng
    for k in range(34):
        x, z = rng.uniform(-.072, .076), rng.uniform(-.034, .034)
        if min(abs(x - .36 * z - q) for q in (-.047, -.002, .043)) > .018:
            m.spot(skin(x, z, 0), rng.uniform(.004, .008), .0042, "flour", up=(x * 9, 1, z * 16), sides=6, lift=.0018)
    m.marks["radius"] = [.09]
    return m


def sandwich():
    """A slice of bread with salad, cheese and cucumber."""
    m = Prop("sandwich", {"crust": ("bd7a3c", "8f562a"), "crumb": CRUMB, "leaf": FRESH, "leaf2": ("a9d873", "7db056"), "cheese": ("ffd24f", "e2a236"), "skin": ("4f9150", "336b40"), "cucumber": CUCUMBER, "hole": ("e3a93a", "bb8128")})
    bread = smooth([(-.050, -.050), (-.052, .010), (-.062, .028), (-.052, .054), (-.024, .062), (0, .058), (.024, .062), (.052, .054), (.062, .028), (.052, .010), (.050, -.050), (.030, -.056), (-.030, -.056)], 2)
    with m.put(turn=(-90, 0, 0)):
        m.cut(bread, .020, "crumb", at=(0, 0, .010), edge=.0045, rim="crust", crease=60)
    # Two frilled leaves of salad that look out from under the cheese.
    def frill(x, z, w, d, turn, paint, seed):
        def fn(u, v):
            a = u * 2 * np.pi
            wave = np.sin(a * 7 + seed) * .0050 * v * v
            r = 1 + .05 * np.sin(a * 7 + seed + 1.2) * v
            return (np.sin(a) * w * v * r, .0225 + wave + .006 * v * v - .010 * max(v - .75, 0), np.cos(a) * d * v * r)
        with m.put((x, 0, z), turn=(0, turn, 0)):
            m.sheet(fn, 28, 2, paint, thick=.0016, crease=70, rim=False)
    frill(-.012, .010, .058, .052, 10, "leaf", 0.0)
    frill(.016, -.014, .050, .046, -20, "leaf2", 2.0)
    # The slice of cheese, one corner hangs over the edge.
    def slice_(u, v):
        x, z = (u - .5) * .080, (v - .5) * .076
        far = max(abs(x) + abs(z) - .050, 0)
        return (x, .0325 + .002 * np.sin(u * 5) - far * far * 14, z)
    with m.put((-.004, 0, .004), turn=(0, 28, 0)):
        m.sheet(slice_, 6, 6, "cheese", thick=.0050, crease=60)
        for x, z, w in ((.022, -.022, .009), (-.026, -.018, .007), (-.020, .024, .010), (.028, .012, .006)):
            m.spot((x, .0330 - max(abs(x) + abs(z) - .050, 0) ** 2 * 14, z), w, w, "hole", sides=8, lift=.0016)
    for k, (x, z, tip, a) in enumerate(((-.020, .020, 6, 0), (.006, -.002, 9, 40), (.030, -.026, 8, 80))):
        with m.put((x, .0360 + .0006 * k, z), turn=(tip, 32, -5)):
            m.lathe([(.0230, 0), (.0236, .0028), (.0226, .0056), (.0205, .0058, "cucumber"), (0, .0056, "cucumber")], "skin", sides=16, crease=40, closed=False)
            for j in range(6):
                b = j / 6 * 6.283 + a
                m.leaf(round_(b, .0045, .0060), round_(b, .0150, .0060), .0042, "leaf2", bow=0, both=False, small=True)
    m.marks["radius"] = [.07]
    return m


# ---- cold and hot

def _cornet(m, high=.098, r=.0400, turns=5):
    """A wafer cone on its tip with a lattice pressed into it, and a rim."""
    rows = [(0, 0), (.0045, .0015), (r * .55, high * .50), (r, high * .90)]
    m.lathe(rows, "wafer", sides=12, crease=80, closed=False)
    m.lathe([(r * 1.0, high * .88), (r * 1.13, high * .895), (r * 1.15, high * 1.0), (r * 1.02, high * 1.01), (r * .8, high * .97)], "wafer", sides=12, crease=45, closed=False)
    for s in (-1, 1):
        for k in range(turns):
            line = []
            for t in np.linspace(0, 1, 5):
                y = high * (.10 + .775 * t)
                q = np.interp(y, [rows[1][1], rows[2][1], rows[3][1]], [rows[1][0], rows[2][0], rows[3][0]])
                a = k / turns * 6.283 + s * t * 1.5
                line.append(round_(a, q * 1.012, y))
            d = unit(line[2] * (1, 0, 1)) + (0, -.25, 0)
            m.ribbon(line, [.0018, .0026, .0032, .0036, .0040], "wafer2", up=d, pointed=False, lift=.0007)


def ice_cream_vanilla():
    """Soft ice cream, wound up to a point, with chocolate sprinkles and a wafer."""
    m = Prop("ice_cream_vanilla", {"wafer": WAFER, "wafer2": WAFER2, "ice": ("fff3c4", "ecd08e"), "choco": COCOA, "red": RED, "low": ("f0d79a", "d6b26c")}, cell=.0045, tris=540)
    _cornet(m)
    with m.put((0, -.0385, 0), scale=1.17):
        # A rope of ice cream wound round and round, ever narrower.
        line, thick = [], []
        for t in np.linspace(0, 1, 23):
            a = t * 2.85 * 6.283
            q = .0330 * (1 - t) ** .80
            line.append((np.sin(a) * q, .118 + .086 * t ** 1.02, np.cos(a) * q))
            thick.append(.0172 * (1 - t) ** .50 + .0036)
        line.append((.007, .214, -.002))
        thick.append(.0016)
        m.rope(line, thick, "ice", melt=.0008, per=3)
        m.roll((0, .108, 0), (0, .172, 0), .030, .008, "ice", melt=.0008)
        # The furrow between the turns lies in the shade.
        for i in range(len(line) - 8):
            a = i / 22 * 2.85 * 6.283
            r = np.hypot(line[i][0], line[i][2]) * .5 + np.hypot(line[i + 7][0], line[i + 7][2]) * .5 + thick[i] * .72
            line[i] = (np.sin(a) * r, (line[i][1] + line[i + 7][1]) * .5 + .001, np.cos(a) * r)
        m.rope(line[:len(line) - 8], .0062, "low", how="paint", per=2)
        for k in range(13):
            t = (k + .6) / 14.5
            a = k * 2.39996
            d = unit(round_(a, 1, .30))
            side = np.cross(d, (0, 1, 0)) * (1 if k % 2 else -.6) + (0, .5 * (-1) ** (k // 2), 0)
            # (from outside inward until it touches the ice)
            c = round_(a, .075, .124 + .066 * t)
            for _ in range(20):
                c = c - round_(a, 1, 0) * max(float(m._shape_at(m._place([c]).astype(np.float32))[0]) - .0004, 0) * .8
            paint = "red" if k % 4 == 0 else "choco"
            m.cord([c - unit(side) * .0058, c + unit(side) * .0058], .0025, paint, sides=5, per=1)
        with m.put((.022, .150, .014), turn=(12, 30, -24)):
            m.sheet(lambda u, v: (.022 * (u - .5), .076 * (v - .30), 0), 2, 7, lambda i, j: "wafer" if (i + j) % 2 else "wafer2", thick=.0055)
    m.marks["radius"] = [.05]
    return m


def _balls(m, paint, tops):
    for (x, y, z, r, tip) in tops:
        with m.put((x, y, z), turn=(tip, 0, -tip)):
            m.lathe([(r * .80, -r * .44), (r * 1.08, -r * .32), (r * 1.13, -r * .14), (r * 1.02, r * .04), (r * .95, r * .38), (r * .70, r * .74), (r * .36, r * .95), (0, r)], paint, sides=20, folds=5,
                    deep=[.04, .08, .08, .02, .015, .01, 0, 0], phase=x * 200, crease=78, closed=False)


def ice_cream_strawberry():
    """Two pink balls in a cone, with strawberry sauce and a strawberry."""
    m = Prop("ice_cream_strawberry", {"wafer": WAFER, "wafer2": WAFER2, "ice": ("f9aeb0", "e07d8a"), "sauce": ("d4304a", "9d2038"), "red": RED, "leaf": FRESH, "seed": ("ffdf8a", "e0b050"), "low": ("ffd0cc", "f0a0a4")})
    _cornet(m)
    with m.put((0, -.0385, 0), scale=1.17):
        _balls(m, "ice", ((0, .128, 0, .0385, 0), (.002, .176, -.002, .0340, 5)))
        m.lathe([(.0325, .1880), (.0300, .1975), (.0160, .2115), (0, .2130)], "sauce", at=(.003, 0, -.002), sides=20, folds=5, deep=[.0, .03, 0, 0], crease=80, closed=False)
        drips(m, .0305, .1965, (.012, .030), "sauce", many=6, at=(.003, 0, -.002), thick=.0042)
        _strawberry(m, (.006, .2020, -.004), .0190, turn=(12, 20, -16), sides=11, many=13, crown=6)
        # Bits of strawberry in the ice.
        for a, y, r, w in ((3.6, .134, .0385, .009), (2.6, .126, .0395, .007), (4.5, .140, .0365, .007), (2.95, .150, .0320, .006), (.4, .134, .0385, .008), (1.4, .140, .0365, .008), (5.6, .128, .0395, .007)):
            d = round_(a, 1, (y - .128) / .0385)
            m.spot(round_(a, r, y), w, w * .7, "sauce", up=d, sides=6, lift=.0014)
    m.marks["radius"] = [.05]
    return m


def ice_cream_blueberry():
    """Blueberry ice cream with whole berries, and more of them on top."""
    m = Prop("ice_cream_blueberry", {"wafer": WAFER, "wafer2": WAFER2, "ice": ("a9a3dc", "7a73b4"), "ripple": ("6d62ab", "4d4384"), "berry": BERRY, "berry2": BERRY2, "leaf": FRESH, "cream": SUGAR})
    _cornet(m)
    with m.put((0, -.0385, 0), scale=1.17):
        _balls(m, "ice", ((-.004, .128, 0, .0395, -3), (.003, .175, -.001, .0345, 6)))
        # Ripples of jam round both balls.
        for y0, r, dy, start in ((.128, .0400, .010, 2.0), (.146, .0360, -.006, 3.2), (.176, .0350, .009, 2.4), (.190, .0325, -.004, 4.4), (.128, .0400, -.008, 5.2), (.178, .0345, .008, 6.0)):
            c = np.array([(-.004 if y0 < .16 else .003), 0, 0])
            base = .128 if y0 < .16 else .175
            big = .0395 if y0 < .16 else .0345
            line = []
            for t in np.linspace(0, 1, 7):
                y = y0 + dy * np.sin(t * 3.1) + .004 * t
                q = big * np.sqrt(max(1 - ((y - base) / big) ** 2, .05)) * 1.0
                line.append(c + round_(start + t * 1.5, q, y))
            m.ribbon(line, [0, .004, .0056, .0060, .0056, .004, 0], "ripple", up=unit(line[3] - c - (0, base, 0)), lift=.0016)
        for x, z, y, r in ((-.010, -.006, .2150, .0110), (.012, -.009, .2140, .0118), (.004, .010, .2160, .0105)):
            m.bead((x, y, z), r, "berry", sides=9)
            d = unit((x * 30, 1, z * 30 - .3))
            m.spot(np.array((x, y, z)) + d * r, r * 1.05, r * 1.05, "berry2", up=d, sides=5, lift=.0002)
            m.spot(np.array((x, y, z)) + d * r, r * .5, r * .5, "berry", up=d, sides=5, lift=.0008)
        m.leaf((.012, .208, .004), (.040, .224, .010), .017, "leaf", bow=.18)
        m.leaf((-.010, .209, .006), (-.034, .226, .016), .016, "leaf", bow=.18)
    m.marks["radius"] = [.05]
    return m


def juice_glass():
    """A glass of juice from the berries of the forest, with a straw."""
    m = Prop("juice_glass", {"juice": ("cf3a5c", "98264a"), "top": ("e8637c", "c04462"), "glass": GLASS, "white": SUGAR, "red": RED, "leaf": FRESH, "berry": BERRY, "ice": ("f6b4b8", "dd8a98")})
    side = [(0, 0), (.0290, 0), (.0315, .003), (.0325, .012), (.0375, .092), (.0390, .112), (.0400, .118)]
    full = 4
    m.lathe(side, paint=lambda b, i: "glass" if b < 2 or b >= full else "juice", sides=16, crease=55, closed=False)
    m.lathe([(.0400, .118), (.0372, .1185), (.0352, .092)], "glass", sides=16, crease=55, closed=False, inner=True)
    m.lathe([(.0352, .0922), (0, .0922)], "top", sides=16, closed=False)
    # The light on the glass.
    for a, y0, y1, w in ((3.75, .024, .084, .0062), (3.98, .040, .074, .0034)):
        line = [round_(a, wide_at(side, y) * 1.0, y) for y in np.linspace(y0, y1, 4)]
        m.ribbon(line, [0, w, w, 0], "ice", up=round_(a, 1, 0), lift=.0014)
    # A striped straw that bends, berries that swim, and a sprig on the rim.
    p = [np.array(v) for v in ((-.010, .085, .008), (.0085, .150, -.001), (.0125, .164, -.003), (.036, .177, -.012))]
    line = [p[0] + (p[1] - p[0]) * t for t in np.linspace(0, 1, 8)] + [p[2], (p[2] + p[3]) / 2, p[3]]
    for i in range(len(line) - 1):
        m.cord([line[i], line[i + 1] + (line[i + 1] - line[i]) * .02], .0045, "white" if i % 2 else "red", sides=6, per=1, ends=i in (0, len(line) - 2))
    for x, z, r in ((.016, .012, .0088), (.018, -.012, .0080), (-.016, -.014, .0085)):
        m.dome((x, .0920, z), r, r * .8, "berry", sides=8, rows=2)
    m.leaf((-.033, .112, -.014), (-.056, .134, -.030), .021, "leaf", bow=.20)
    m.leaf((-.033, .112, -.014), (-.060, .110, -.012), .018, "leaf", bow=.18)
    for x, y, z in ((-.040, .108, -.022), (-.046, .099, -.016), (-.036, .097, -.026)):
        m.bead((x, y, z), .0072, "red", sides=7)
    m.marks["radius"] = [.06]
    return m


def cocoa():
    """A mug of cocoa with whipped cream, marshmallows and a cat's paw on its side."""
    m = Prop("cocoa", {"mug": RED, "white": SUGAR, "cocoa": COCOA, "rose": PINK, "dust": ("a9673c", "7c4628"), "inner": CREAM})
    side = [(0, 0), (.0330, 0), (.0375, .004), (.0425, .018), (.0440, .040), (.0430, .066), (.0445, .076)]
    m.lathe(side, "mug", sides=18, crease=60, closed=False)
    m.lathe([(.0445, .076), (.0450, .0785), (.0440, .0805)], "white", sides=18, crease=70, closed=False)
    m.lathe([(.0440, .0805), (.0410, .0800), (.0395, .066)], "white", sides=18, crease=70, closed=False, inner=True)
    m.lathe([(.0398, .0700), (0, .0700)], "cocoa", sides=18, closed=False)
    # The handle, on the side of +X.
    m.beam([(.0415, .064, 0), (.062, .068, 0), (.0745, .054, 0), (.0725, .034, 0), (.058, .020, 0), (.0405, .020, 0)], .0150, .0100, "mug", across=(0, 0, 1), edge=.0035, per=3, crease=70)
    # The paw, on the front (-Z) and on the back.
    for turn in (180, 0):
        with m.put(turn=(0, turn, 0)):
            at = lambda x, y: round_(x / .0440, wide_at(side, y), y)
            for x, y, w, h in ((0, .032, .0230, .0180), (-.0145, .0465, .0088, .0112), (-.0050, .0535, .0092, .0120), (.0055, .0535, .0092, .0120), (.0150, .0465, .0088, .0112)):
                n = at(x, y) * (1, 0, 1)
                m.sheet(lambda u, v, x=x, y=y, w=w, h=h: at(x + (u - .5) * w * np.sqrt(max(1 - (2 * v - 1) ** 2, .0)) * 1.0, y + (v - .5) * h) * (1.028, 1, 1.028), 3, 4, "white", thick=0, under=False, away=(0, y, 0))
    # Cream, wound up, with cocoa powder and marshmallows.
    with m.put((-.006, .0700, .004)):
        m.lathe([(.0290, 0), (.0300, .006), (.0235, .0160), (.0170, .0195), (.0168, .0240), (.0100, .0320), (.0045, .0385), (0, .0410)], "white", sides=16, folds=8, deep=[.05, .09, .10, .07, .09, .08, 0, 0], crease=66, closed=False)
        for k in range(9):
            a, y = k * 2.4, .010 + .0026 * k
            q = np.interp(y, [.006, .016, .024, .032], [.0300, .0230, .0165, .0095])
            m.spot(round_(a, q, y), .0036, .0030, "dust", up=round_(a, 1, .9), sides=5, lift=.0022)
    for x, z, y, a, paint in ((.021, -.018, .0745, 25, "rose"), (.0245, .010, .0750, 70, "white"), (.004, -.029, .0740, -30, "white")):
        with m.put((x, y, z), turn=(14, a, 10)):
            m.lathe([(0, -.0085), (.0078, -.0082), (.0098, -.0055), (.0098, .0055), (.0078, .0082), (0, .0085)], paint, sides=10, crease=60)
    m.marks["radius"] = [.075]
    return m


def milk():
    """A little bottle of milk with a straw; a cow lent her spots for its label."""
    m = Prop("milk", {"milk": ("fffdf2", "e6dfc6"), "glass": GLASS, "blue": DENIM, "red": RED, "dark": ("5b4a48", "3e3134"), "rose": PINK, "shine": ("ffffff", "f6f0dc")})
    side = [(0, 0), (.0300, 0), (.0345, .004), (.0355, .012), (.0355, .078), (.0330, .092), (.0215, .112), (.0185, .122), (.0185, .134), (.0215, .137), (.0220, .144), (.0200, .147)]
    m.lathe(side, paint=lambda b, i: "glass" if b < 1 or b >= 7 else "milk", sides=16, crease=55, closed=False)
    m.lathe([(.0200, .147), (.0165, .1465), (.0155, .120)], "glass", sides=16, crease=55, closed=False, inner=True)
    m.lathe([(.0160, .1215), (0, .1215)], "milk", sides=12, closed=False)
    # A paper band with a cow's face.
    m.lathe([(.0357, .020), (.0366, .021), (.0366, .069), (.0357, .070)], "blue", sides=20, crease=40, closed=False)
    r = .0372
    at = lambda x, y, more=0.0: round_(np.pi + x / r, r + more, y)

    def dot(x, y, w, h, paint, more=0.0, n=4):
        m.sheet(lambda u, v: at(x + (u - .5) * w * np.sqrt(max(1 - (2 * v - 1) ** 2, 0)), y + (v - .5) * h, more), 4 if w > .012 else 2, n, paint, thick=0, under=False, away=(0, y, 0))
    dot(0, .0480, .0300, .0330, "shine", 0, 6)
    dot(-.0085, .0550, .0120, .0140, "dark", .0006)
    dot(0, .0385, .0240, .0150, "rose", .0008)
    for s in (-1, 1):
        dot(.0050 * s, .0385, .0032, .0048, "dark", .0014, 3)
        dot(.0070 * s, .0520, .0040, .0056, "dark" if s > 0 else "shine", .0014, 3)
        dot(.0205 * s, .0555, .0120, .0072, "dark" if s < 0 else "shine", 0, 3)
        dot(.0075 * s, .0655, .0050, .0072, "dark" if s < 0 else "shine", 0, 3)
    line = [np.array((-.004, .118, .004)) + np.array((.013, .060, -.006)) * t for t in np.linspace(0, 1, 7)]
    for i in range(6):
        m.cord([line[i], line[i + 1] + (line[i + 1] - line[i]) * .02], .0046, "shine" if i % 2 else "red", sides=6, per=1, ends=i == 5)
    m.ribbon([round_(3.9, wide_at(side, y), y) for y in (.074, .082, .092, .104)], [0, .006, .005, 0], "shine", up=(-.7, .5, -.7), lift=.0014)
    m.marks["radius"] = [.045]
    return m


# ---- over the fire (the ones on a long stick for the fire itself are in props_food.py)

def _stick(m, high):
    m.cord([(0, 0, 0), (.0025, high * .33, .001), (-.002, high * .7, 0), (0, high, 0)], [.0062, .0066, .0058, .0045], "stick", sides=6, per=2)
    m.lathe([(0, -.0010), (.0056, -.0005), (.0060, .001)], "end", sides=6, closed=False)
    m.cord([(.002, high * .20, .001), (.013, high * .27, -.006)], [.0036, .0026], "stick", sides=4, per=1)


def sausage_short():
    """A fat sausage on a short stick, with cuts from the fire and a wave of mustard."""
    m = Prop("sausage_short", {"stick": WOOD2, "end": PALE, "meat": ("d2683e", "9f4429"), "dark": ("8a3b26", "642a1c"), "mustard": ("ffd047", "d99f2c"), "shine": ("eb9566", "c66a42")})
    _stick(m, .110)
    # It bends a little.
    x = lambda y: -.010 + .010 * ((y - .165) / .075) ** 2
    rows = [(y, r) for y, r in ((.0805, .004), (.0845, .0135), (.094, .0215), (.115, .0255), (.140, .0270), (.165, .0275), (.190, .0270), (.215, .0255), (.236, .0215), (.2455, .0135), (.2495, .004))]
    m.cord([(x(y), y, 0) for y, r in rows], [r for y, r in rows], "meat", sides=14, per=1)
    for s in (0, 180):
        with m.put(turn=(0, s, 0)):
            f = 1 if s == 0 else -1
            for k, y in enumerate((.106, .134, .162, .190, .218)):
                r = np.interp(y, [q[0] for q in rows], [q[1] for q in rows])
                line = [(x(y) * f + np.sin(a) * r, y - a * .0085, -np.cos(a) * r) for a in np.linspace(.62, 1.75, 5)]
                m.ribbon(line, [0, .0058, .0070, .0058, 0], "dark", up=(.9, 0, -.4), lift=.0014)
            wave = []
            for k in range(15):
                y = .100 + k * .0094
                r = np.interp(y, [q[0] for q in rows], [q[1] for q in rows])
                a = -.10 + .30 * (-1) ** k
                wave.append((x(y) * f + np.sin(a) * r, y, -np.cos(a) * r - .001))
            if s == 0:
                m.ribbon(wave, .0074, "mustard", up=(0, 0, -1), pointed=False, lift=.0022, per=3)
            else:
                m.ribbon([(x(y) * f + np.sin(-.5) * .0272, y, -np.cos(-.5) * .0272) for y in (.12, .145, .18, .205)], [0, .006, .006, 0], "shine", up=(-.5, 0, -1), lift=.0014)
    m.marks["radius"] = [.04]
    return m


def marshmallow_short():
    """Two marshmallows on a short stick: a white one, toasted by the fire, and a pink one."""
    m = Prop("marshmallow_short", {"stick": WOOD2, "end": PALE, "white": SUGAR, "pink": ("f8bcb4", "e0948f"), "toast": ("e8ab5c", "bd783d"), "dark": ("a5622f", "7a4522")}, cell=.0042, tris=700)
    _stick(m, .195)

    def one(y, tip, paint, r, h):
        with m.put((0, y, 0), turn=(tip, 0, -tip)):
            m.drum((0, -h, 0), (0, h, 0), r, r, paint, soft=.0095, melt=0)
            m.ball((0, 0, 0), (r * 1.09, h * .72, r * 1.09), paint, melt=.006)
    one(.120, 5, "pink", .0320, .0225)
    one(.1800, -6, "white", .0350, .0300)
    with m.put((0, .1800, 0), turn=(-6, 0, 6)):
        # Golden where the fire was near: its two edges, and brown on the very rim.
        for k in range(11):
            a = k / 11 * 6.283
            big = m.rng.uniform(.0080, .0200)
            m.ball(round_(a, .0355, .0290), (.0125, big, .0125), "toast", how="paint")
            if k % 2:
                m.ball(round_(a + .2, .0355, -.0275), (.011, big * .55, .011), "toast", how="paint")
        for k in range(6):
            a = k / 6 * 6.283 + .4
            m.ball(round_(a, .0330, .0300), (.0100, .0050, .0100), "dark", how="paint")
        m.drum((0, .0275, 0), (0, .04, 0), .031, .031, "toast", how="paint", soft=.002)
    m.marks["radius"] = [.045]
    return m


# ---- what grows

def strawberry():
    """One big strawberry that leans on its side."""
    m = Prop("strawberry", {"red": ("e2333c", "ad2034"), "leaf": FRESH, "seed": ("ffdf8a", "e0b050"), "shine": ("f58a84", "dd5a5e")})
    r = .0400
    turn = (24, 0, 16)
    _strawberry(m, (.008, .0025, -.014), r, turn=turn, sides=16, many=30, crown=7, long=1.05)
    with m.put((.008, .0025, -.014), turn):
        m.ribbon([round_(a, wide_at([(0, 0), (.24 * r, .1 * r), (.86 * r, 1.02 * r), (.98 * r, 1.44 * r), (.9 * r, 1.78 * r)], y) + .0006, y * 1.05) for a, y in ((3.70, .066), (3.86, .057), (3.95, .046), (3.95, .036))], [0, .0065, .0050, 0], "shine", up=(-.75, .1, -.75), lift=.0018)
    m.marks["radius"] = [.055]
    return m


def _berry(m, at, r, paint, eye, up, sides=10, crown=True):
    """A blueberry: round, with a little crown whose middle is a dent."""
    at, up = np.asarray(at, float), unit(up)
    m.bead(at, (r, r * .94, r), paint, turn=(np.degrees(np.arctan2(np.hypot(up[0], up[2]), up[1])), np.degrees(np.arctan2(up[0], up[2])), 0), sides=sides)
    if crown:
        with m.put(at + up * r * .84, turn=(np.degrees(np.arctan2(np.hypot(up[0], up[2]), up[1])), np.degrees(np.arctan2(up[0], up[2])), 0)):
            m.lathe([(r * .57, r * .0), (r * .50, r * .16), (r * .30, r * .09)], eye, sides=10, folds=5, deep=[.04, .20, .05], crease=50, closed=False)
            m.lathe([(r * .32, r * .095), (0, r * .085)], "dark", sides=8, closed=False)


def blueberry():
    """A handful of blueberries on their twig."""
    m = Prop("blueberry", {"berry": BERRY, "berry2": ("6b76b2", "495188"), "eye": BERRY2, "dark": ("343a62", "262a4a"), "leaf": FRESH, "leaf2": MOSS, "twig": WOOD2})
    for k, (x, y, z, r, up) in enumerate(((-.030, .0225, -.014, .0235, (-.5, .7, -.9)), (.021, .0235, -.028, .0245, (.3, .6, -1)), (.034, .0215, .018, .0225, (.9, .8, -.2)), (-.018, .0215, .030, .0225, (-.6, .7, .7)), (.002, .0535, .000, .0240, (-.1, 1, -.65)))):
        _berry(m, (x, y, z), r, "berry" if k % 2 == 0 else "berry2", "eye", up, sides=13)
    m.cord([(.012, .040, .030), (.026, .066, .032), (.022, .092, .024)], [.0026, .0024, .0018], "twig", sides=4, per=2)
    for a, b, w, p in (((.024, .070, .030), (.066, .086, .014), .030, "leaf"), ((.024, .076, .030), (-.018, .104, .036), .029, "leaf2"), ((.022, .090, .025), (.044, .122, .012), .025, "leaf")):
        m.leaf(a, b, w, p, bow=.17)
        a, b = np.array(a), np.array(b)
    m.leaf((-.034, .010, .012), (-.072, .014, .030), .030, "leaf", bow=.18)
    m.marks["radius"] = [.07]
    return m


def lingonberry():
    """Lingonberries hang in a bunch among their shiny leaves."""
    m = Prop("lingonberry", {"red": ("dc2f3a", "a11e33"), "red2": ("c22436", "8b1a2e"), "leaf": TURF, "leaf2": ("5a9b62", "3a7550"), "twig": ("a4664a", "784632"), "shine": ("f79a92", "de6a68"), "dark": ("7c1830", "5a1226")})
    stem = [(-.034, .016, .040), (-.026, .046, .026), (-.004, .072, .010), (.024, .082, -.004)]
    m.cord(stem, [.0034, .0030, .0026, .0018], "twig", sides=5, per=3)
    for k, (x, y, z, r) in enumerate(((.026, .0165, -.022, .0165), (-.006, .0155, -.032, .0155), (.040, .0175, .010, .0160), (.010, .0160, .004, .0160), (.012, .0430, -.022, .0168), (.034, .0425, -.006, .0158), (-.016, .0390, -.012, .0152), (.016, .0650, -.008, .0150))):
        m.bead((x, y, z), r, "red" if k % 3 else "red2", sides=10)
        m.spot(np.array((x, y, z)) + unit((-.55, .65, -.6)) * r, r * .52, r * .36, "shine", up=(-.55, .65, -.6), sides=6, lift=.0006)
        d = unit((.35 * (-1) ** k, -.35, -1))
        m.spot(np.array((x, y, z)) + d * r, r * .42, r * .42, "dark", up=d, sides=5, lift=.0005)
    for a, b, w, p in (((-.028, .040, .030), (-.070, .052, .012), .030, "leaf"), ((-.022, .052, .024), (-.052, .092, .034), .031, "leaf2"), ((-.006, .070, .012), (-.026, .112, -.004), .031, "leaf"),
                       ((.012, .079, .002), (.022, .122, .016), .030, "leaf2"), ((.022, .082, -.003), (.062, .096, -.016), .029, "leaf"), ((-.032, .024, .036), (-.074, .016, .046), .028, "leaf2")):
        # (blunt leaves: wider toward their tip)
        a, b = np.array(a, float), np.array(b, float)
        way = b - a
        side = unit(np.cross(way, (0, 1, 0))) * w * .5
        n = unit(np.cross(side, way)) * np.linalg.norm(way) * .10
        q = [a, a + way * .35 + side * .85 + n * .4, a + way * .75 + side * .95 + n * .3, b + side * .25 - n * .2, b - side * .25 - n * .2, a + way * .75 - side * .95 + n * .3, a + way * .35 - side * .85 + n * .4, a + way * .40 + n * 1.5, a + way * .75 + n * 1.3]
        m.thin(q, [(0, 1, 7), (0, 7, 6), (1, 2, 8, 7), (7, 8, 5, 6), (2, 3, 8), (8, 3, 4), (8, 4, 5)], p, up=(0, 1, 0), crease=50)
    m.marks["radius"] = [.075]
    return m


def raspberry():
    """Two raspberries and a leaf."""
    m = Prop("raspberry", {"rose": ("e8486a", "b02a50"), "rose2": ("f2708a", "c8405f"), "leaf": FRESH, "leaf2": MOSS, "core": ("a02246", "741a38"), "shine": ("ffc8ca", "f08a9a")})

    def one(at, r, turn):
        with m.put(at, turn):
            rows = [(.0, .02), (.47, .16), (.80, .54), (.96, 1.02), (.90, 1.48), (.58, 1.80)]
            m.lathe([(0, .10 * r)] + [(a * r * .88, (b + .04) * r) for a, b in rows[1:]] + [(0, 1.95 * r)], "core", sides=8, crease=80)
            n = len(m.extra)
            for j, (a, b) in enumerate(rows):
                many = (1, 5, 7, 8, 7, 5)[j]
                for i in range(many):
                    t = (i + .5 * (j % 2)) / many * 6.283
                    d = unit(round_(t, 1, (-9, -1.1, -.50, -.05, .40, 1.0)[j]) if j else (0, -1, 0))
                    p = round_(t, a * r * .86, b * r)
                    tip = (np.degrees(np.arctan2(np.hypot(d[0], d[2]), d[1])), np.degrees(np.arctan2(d[0], d[2])), 0)
                    with m.put(p, turn=tip):
                        m.dome((0, 0, 0), .355 * r, .31 * r, "rose" if (i * 2 + j) % 3 else "rose2", sides=5, rows=2)
            soften(m, n, (0, 1.0 * r, 0), .62)
            for k in range(6):
                d = round_(k / 6 * 6.283, 1, 0)
                m.leaf(d * .05 * r + (0, 2.06 * r, 0), d * 1.0 * r + (0, (1.92 + .16 * (k % 2)) * r, 0), .46 * r, "leaf", bow=.22, both=False)
            m.cord([(0, 2.02 * r, 0), (.05 * r, 2.45 * r, 0), (.18 * r, 2.62 * r, 0)], .075 * r, "leaf", sides=4, per=1)
    one((.016, .010, -.046), .0370, (42, -12, 0))
    one((-.044, .008, -.004), .0320, (52, -56, 0))
    m.leaf((.020, .040, .004), (-.020, .092, .040), .050, "leaf2", bow=.14)
    m.leaf((.024, .036, .004), (.074, .066, .020), .046, "leaf", bow=.16)
    m.marks["radius"] = [.07]
    return m


def carrot():
    """One fat carrot with its green hair."""
    m = Prop("carrot", {"carrot": ("f58a36", "c9602a"), "line": ("cc6228", "9c4720"), "leaf": ("6fae4e", "4a8240"), "leaf2": WILLOW, "shine": ("ffb469", "ea8640")})
    r, long = .0310, .165
    with m.put((0, r * .98, .036)):
        with m.put(turn=(-90, 0, 0)):
            rows = [(0, -.006), (r * .50, -.004), (r * .92, .006), (r, .020), (r * .93, .052), (r * .74, .096), (r * .47, .134), (r * .22, .156), (r * .08, long), (0, long + .003)]
            m.lathe(rows, "carrot", sides=14, folds=0, crease=80)
        for j, (z, a) in enumerate(((-.018, -.5), (-.036, .55), (-.056, -.35), (-.078, .5), (-.100, -.4), (-.124, .3))):
            q = float(np.interp(-z, [.006, .020, .052, .096, .134, .156], [r * .92, r, r * .93, r * .74, r * .47, r * .22]))
            m.ribbon([(np.sin(a + t) * q, np.cos(a + t) * q, z + .003 * np.sin(t * 3)) for t in np.linspace(-.62, .62, 5)], [0, .0040, .0050, .0040, 0], "line", up=(np.sin(a), np.cos(a), 0), lift=.0014)
        m.ribbon([(-.0215 * k, .0205 * k, z) for z, k in ((-.018, 1.0), (-.040, .98), (-.066, .88), (-.086, .78))], [0, .0055, .0045, 0], "shine", up=(-1, 1, 0), lift=.0016)
        for k, (a, up) in enumerate(((-58, .35), (50, .38), (-28, .60), (24, .72), (0, .30), (-6, 1.0))):
            t = np.radians(a)
            _frond(m, (np.sin(t) * .010, .004 * k - .006, .002), (np.sin(t), up, np.cos(t)), (.096, .094, .104, .098, .112, .094)[k], .0300, ("leaf", "leaf2")[k % 2], lobes=4, bend=.45)
    m.marks["radius"] = [.1]
    return m


def pea():
    """A pod that has just opened, with five peas."""
    m = Prop("pea", {"pod": ("6db04c", "46803a"), "inner": ("c4df8c", "98bd62"), "pea": ("9ad24e", "68a03a"), "pea2": ("aede62", "7bb044"), "dry": WILLOW, "shine": ("d9f09a", "b4d870")}, cell=.0040, tris=520)
    # A boat with its ends curled up; it lies along x and opens toward -Z and up.
    bow_ = lambda x: 2.6 * x * x
    xs = (-.092, -.076, -.052, -.026, 0, .026, .052, .076, .092)
    ws = (.0035, .0120, .0195, .0225, .0232, .0225, .0195, .0125, .0040)
    m.rope([(x, .024 + bow_(x), 0) for x in xs], list(ws), "pod", melt=.002, per=2)
    m.rope([(x, .0335 + bow_(x), -.0105) for x in xs[1:-1]], [w * .84 for w in ws[1:-1]], how="cut", melt=.002, per=2)
    m.rope([(x, .0345 + bow_(x), -.0120) for x in xs[1:-1]], [w * .86 for w in ws[1:-1]], "inner", how="paint", per=2)
    for k, (x, r) in enumerate(((-.054, .0128), (-.0275, .0148), (.0, .0156), (.0275, .0148), (.054, .0128))):
        at = np.array((x, .0305 + bow_(x), -.0055))
        m.bead(at, r, "pea2" if k % 2 else "pea", sides=11)
        m.spot(at + unit((-.4, .8, -.6)) * r, r * .60, r * .42, "shine", up=(-.4, .8, -.6), sides=7, lift=.0005)
    # Its stalk with a little collar, and the curl at the other end.
    y = .024 + bow_(.092)
    m.cord([(.088, y - .001, 0), (.106, y + .012, .001), (.116, y + .030, .003)], [.0052, .0036, .0044], "pod", sides=6, per=2)
    for a in (-100, -20, 60, 150):
        t = np.radians(a)
        m.leaf((.095, y + .003, 0), (.077, y + .004 + np.cos(t) * .017, np.sin(t) * .019), .0135, "dry", bow=.14, up=(0, np.cos(t), np.sin(t)))
    m.cord([(-.089, y - .003, 0), (-.099, y + .008, 0), (-.097, y + .019, -.001), (-.089, y + .019, -.001)], [.0036, .0026, .0020, .0014], "pod", sides=5, per=2)
    m.marks["radius"] = [.11]
    return m


# ---- what other things are made of

def egg():
    """A speckled egg on the straw of its nest, and a feather."""
    m = Prop("egg", {"egg": ("f3cda2", "d09d70"), "spot": ("b9794c", "925936"), "straw": ("f0d078", "c89f48"), "straw2": ("dcb65a", "b08838"), "feather": SUGAR, "quill": ROPE, "shine": ("fdeace", "f0cda4")})
    with m.put((0, .0075, 0), turn=(-10, 0, -12)):
        rows = [(0, 0), (.0190, .0035), (.0325, .0145), (.0390, .0320), (.0378, .0500), (.0305, .0680), (.0185, .0810), (.0080, .0862), (0, .0875)]
        m.lathe(rows, "egg", sides=16, crease=88)
        for j in range(24):
            y = .024 + .056 * ((j * .7549 + .3) % 1)
            p, up = on_skin(rows, j * 2.39996, y)
            m.spot(p, .0032 + .0026 * (j % 3), .0034 + .0016 * (j % 2), "spot", up=up, sides=6, lift=.0012)
        m.ribbon([round_(a, wide_at(rows, y), y) for a, y in ((3.55, .068), (3.75, .057), (3.85, .044))], [0, .009, 0], "shine", up=(-.6, .35, -.8), lift=.0012)
    # Straw lies round it like a wreath.
    m.lathe([(.052, .001), (.058, .008), (.045, .0165), (.028, .0125), (0, .010)], "straw2", sides=18, folds=9, deep=[.05, .06, .06, .05, 0], crease=40, closed=False)
    for k in range(24):
        a = k * 2.39996
        r = .040 + .014 * ((k * .7549) % 1)
        d, t = round_(a, 1, 0), round_(a + np.pi / 2, 1, 0)
        c = d * r + (0, .013 + .006 * ((k * .382) % 1), 0)
        s = (-1) ** k
        m.cord([c - t * .026 * s + d * .002 + (0, -.004, 0), c + d * .004 + (0, .002, 0), c + t * .028 * s + d * (.004 + .010 * (k % 3 == 0)) + (0, -.001 + .008 * (k % 4 == 0), 0)], .0030, "straw" if k % 4 else "quill", sides=3, per=1, ends=False)
    _feather(m, (-.046, .020, -.034), (20, 62, 0), .080, "feather", "quill")
    m.marks["radius"] = [.075]
    return m


def flour():
    """A paper bag of flour with an ear of wheat on it, rolled up at the top."""
    m = Prop("flour", {"paper": ("f6e6bf", "d8bd8a"), "label": TURF, "wheat": ("f6cc58", "d49f36"), "flour": SUGAR, "string": RED, "fold": ("dcc290", "b99a66")}, cell=.0060, tris=460)
    w, d, h = .104, .066, .118
    m.slab((0, h / 2, 0), (w, h, d), "paper", soft=.014, melt=0)
    m.ball((0, h * .42, 0), (w * .545, h * .46, d * .60), "paper", melt=.020)
    m.slab((0, h + .004, 0), (w * .94, .030, d * .42), "paper", soft=.010, melt=.030)
    m.slice((0, .001, 0), (0, -1, 0))
    m.slab((0, h + .0225, -.002), (w * .95, .021, .025), "paper", soft=.0095, melt=.003, turn=(0, 0, 1.5))
    m.slab((0, h + .0165, -.0145), (w * .95, .0045, .006), "fold", how="paint")
    # A string round the roll, tied in a bow.
    y = h + .0225
    for s in (-1, 1):
        m.cord([(0, y, -.0170), (.015 * s, y + .010, -.022), (.025 * s, y + .002, -.022), (.012 * s, y - .003, -.019), (0, y, -.0170)], .0026, "string", sides=5, per=2)
        m.cord([(0, y, -.0170), (.008 * s, y - .014, -.020), (.013 * s, y - .024, -.0215)], [.0026, .0026, .0020], "string", sides=4, per=2)
    m.bead((0, y, -.0180), (.0050, .0046, .0036), "string", sides=7)
    m.cord([(.0, y + np.sin(a) * .0118, -.002 + np.cos(a) * .0140) for a in np.linspace(3.14, 6.28 + 3.14, 13)], .0024, "string", sides=4, per=1, ends=False)
    # The label lies on the round belly of the bag: every place on it is felt for.
    def skin(x, y, more):
        p = np.array([[x, y, -.06]], np.float32)
        for _ in range(14):
            p[:, 2] += np.maximum(m._shape_at(p), 0) * .9
        return (x, y, float(p[0, 2]) - more)
    m.sheet(lambda u, v: skin((u - .5) * .066 * np.sqrt(max(1 - abs(2 * v - 1) ** 3.2, .0)), .054 + (v - .5) * .078, .0012), 6, 8, "label", thick=0, under=False, away=(0, .05, 0))
    on = lambda x, y: np.array(skin(x, y, .0022))
    m.ribbon([on(0, .021), on(.001, .040), on(0, .062), on(0, .078)], .0032, "wheat", up=(0, 0, -1), pointed=False, lift=.0004)
    for k in range(4):
        for s in (-1, 1):
            y0 = .044 + k * .0105
            a, b = on(.0012 * s, y0), on(.0125 * s, y0 + .0125)
            c = on(.0040 * s, y0 + .0105)
            e = on(.0105 * s, y0 + .0030)
            m.poly([a - (0, 0, .0005), e - (0, 0, .0005), b - (0, 0, .0005), c - (0, 0, .0005)], [(0, 1, 2, 3)], "wheat", away=(0, .05, 0.1))
    m.poly([v - (0, 0, .0005) for v in [on(0, .0785), on(.0052, .0855), on(0, .0915), on(-.0052, .0855)]], [(0, 1, 2, 3)], "wheat", away=(0, .05, 0.1))
    # Some has been spilt.
    m.lathe([(.024, .0002), (.019, .0046), (.008, .0085), (0, .0092)], "flour", at=(.050, 0, -.036), sides=12, folds=4, deep=[.10, .07, .03, 0], crease=80, closed=False)
    m.marks["radius"] = [.075]
    return m


def sunflower():
    """One sunflower with a short stalk, its face to the front."""
    m = Prop("sunflower", {"petal": ("ffcf3e", "df9c28"), "petal2": ("f7b530", "cc8423"), "seed": ("6d4229", "48291a"), "seed2": ("96603a", "6e4227"), "stem": ("6aa24e", "467a3c"), "leaf": FRESH})
    with m.put((0, -.030, 0)):
        m.cord([(.004, .030, .004), (-.004, .066, .002), (.0, .115, .008), (0, .150, .010), (0, .166, .001)], [.0062, .0060, .0058, .0062, .0075], "stem", sides=7, per=2)
        m.leaf((-.002, .060, .002), (-.062, .086, -.012), .046, "leaf", bow=.17)
        m.leaf((0, .080, .004), (.058, .106, -.010), .042, "leaf", bow=.17)
        with m.put((0, .168, -.002), turn=(-74, 0, 4)):
            # y is out of its face here.
            m.lathe([(0, -.016), (.022, -.008), (.030, .001)], "stem", sides=10, crease=70, closed=False)
            for ring, (many, r0, r1, lift, wide, paint) in enumerate(((13, .022, .072, -.002, .0215, "petal2"), (13, .022, .0635, .0055, .0205, "petal"))):
                for k in range(many):
                    a = (k + .5 * ring) / many * 6.283 + m.rng.uniform(-.05, .05)
                    q = r1 * m.rng.uniform(.93, 1.06)
                    m.leaf(round_(a, r0, .003), round_(a, q, lift + m.rng.uniform(-.003, .004)), wide, paint, bow=.13, both=ring == 0)
            m.lathe([(.0300, .001), (.0315, .0065), (.0270, .0115), (.0165, .0125, "seed2"), (.0155, .0112, "seed"), (0, .0102, "seed")], "seed", sides=16, crease=60, closed=False)
            for k in range(16):
                a, q = k * 2.39996, .0060 * np.sqrt(k + .5) + .0015
                y = .0120 if q > .016 else .0110
                m.spot(round_(a, q, y), .0030, .0030, "petal2" if q > .02 else "seed2", up=round_(a, q * 9, 1), sides=4, lift=.0011)
    m.marks["radius"] = [.08]
    return m


def wool():
    """A soft cloud of wool with a red ribbon round it."""
    m = Prop("wool", {"wool": ("fffaea", "e3d6b8"), "curl": ("e6d8b6", "c8b68e"), "ribbon": RED, "ribbon2": ("b8283a", "85203a")}, cell=.0048, tris=820)
    lumps = [(0, .046, 0, .042)]
    for k in range(20):
        y = 1 - (k + .5) / 20 * 2
        a = k * 2.39996
        q = np.sqrt(1 - y * y)
        lumps.append((np.cos(a) * q * .050, .046 + y * .029, np.sin(a) * q * .034, .0185 + .0050 * (k % 3)))
    for x, y, z, r in lumps:
        m.ball((x, y, z), r, "wool", melt=.0025)
    m.slice((0, .004, 0), (0, -1, 0), melt=.010)
    # The ribbon pulls it in at its waist.
    def round_it(a):
        d = np.array([0, np.sin(a), np.cos(a)])
        p = np.array([[0, .046, 0]], np.float32) + d.astype(np.float32) * .09
        for _ in range(16):
            p -= (d * np.maximum(m._shape_at(p), 0) * .85).astype(np.float32)
        return p[0].astype(float), d
    m.rope([np.array([0, .046, 0]) + np.array([0, np.sin(a), np.cos(a)]) * (.070, .064)[abs(np.sin(a)) > .7] for a in np.linspace(0, 6.283, 13)], .0125, how="cut", melt=.014, per=2)
    ring = [round_it(a) for a in np.linspace(0, 2 * np.pi, 17)]
    pts, faces = [], []
    for p, d in ring:
        pts += [p + d * .0024 + (-.0062, 0, 0), p + d * .0036, p + d * .0024 + (.0062, 0, 0)]
    for i in range(16):
        for j in (0, 1):
            faces.append((i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3))
    m.poly(pts, faces, "ribbon", 60, away=(0, .046, 0))
    top = round_it(np.radians(118))[0] + (0, .004, -.002)
    with m.put(top, turn=(-28, 0, 0)):
        for s in (-1, 1):
            m.sheet(lambda u, v, s=s: ((.004 + .034 * np.sin(np.pi * u * .5) if u <= .5 else .034 * np.sin(np.pi * u) + .002) * s, .004 + .0125 * np.sin(2 * np.pi * u) + .006 * np.sin(np.pi * u), (v - .5) * (.008 + .012 * np.sin(np.pi * u))), 8, 1, "ribbon", thick=.0014, crease=70)
            m.sheet(lambda u, v, s=s: ((.004 + .026 * u) * s + (v - .5) * .011, .003 - .030 * u * u - .002, -.010 - .018 * u), 4, 1, "ribbon", thick=.0014, crease=70)
        m.bead((0, .004, 0), (.0075, .0068, .0070), "ribbon2", sides=8)
    # Curls: little drawn lines on some of the lumps.
    for k, (x, y, z, r) in enumerate(lumps[1:]):
        c = np.array([x, y, z])
        d = unit(c - (0, .046, 0))
        if y < .022 or abs(x) < .018:
            continue
        d = unit(d + (0, .15, -.15))
        side = unit(np.cross(d, (0, 1, 0)))
        up = np.cross(side, d)
        line = []
        for t in np.linspace(0, 4.4, 8):
            q = r * (.66 - .095 * t)
            v = c + d * r + side * np.cos(t + k) * q + up * np.sin(t + k) * q
            # back onto the ball
            line.append(c + unit(v - c) * r)
        m.ribbon(line, [0, .0032, .0042, .0044, .0040, .0036, .0030, 0], "curl", up=d, lift=.0016)
    m.marks["radius"] = [.08]
    return m


def bouquet():
    """Flowers from the meadow in a paper, tied with a ribbon."""
    m = Prop("bouquet", {"paper": ("f3e2ba", "d3b986"), "red": RED, "white": SUGAR, "yellow": ("ffcf3e", "df9c28"), "blue": ("6f8fd0", "4c67a4"), "rose": ("f29aa8", "d06c84"), "leaf": FRESH, "leaf2": MOSS})
    # The paper: a cone with a pointed collar, open in front.
    def paper(u, v):
        a = np.pi + (u - .5) * 2 * np.pi * 1.02
        back = .5 - .5 * np.cos((u - .5) * 2 * np.pi)      # 0 in front, 1 behind
        r = .0125 + .040 * v ** 1.35 + .003 * np.sin(a * 6) * v
        y = .034 + (.076 + .034 * back) * v + .005 * np.sin(a * 6 + 1) * v * v
        return (np.sin(a) * r, y, np.cos(a) * r)
    m.sheet(paper, 18, 3, "paper", thick=.0015, crease=60, rim=False)
    m.lathe([(.0250, 0), (.0215, .010), (.0125, .036)], "paper", sides=16, folds=8, deep=[.13, .12, .05], crease=35, closed=False)
    for k in range(7):
        a = k / 7 * 6.283
        m.cord([round_(a, .015, -.010 - .005 * (k % 3)), round_(a, .008, .030)], .0028, "leaf2" if k % 2 else "leaf", sides=4, per=1)
    m.hoop((0, .036, 0), .0128, .0042, "red", sides=12, round_=5, flat=1.4)
    for s in (-1, 1):
        m.cord([(0, .036, -.016), (.016 * s, .046, -.022), (.026 * s, .036, -.022), (.012 * s, .031, -.019), (0, .036, -.016)], [.0030, .0042, .0042, .0036, .0030], "red", sides=5, per=2)
        m.cord([(0, .036, -.016), (.008 * s, .018, -.022), (.015 * s, .002, -.026)], [.0032, .0036, .0026], "red", sides=4, per=2)
    # Leaves behind, then the flowers: big ones in the middle, small ones round them.
    for k in range(9):
        a = k / 9 * 6.283 + .2
        if np.cos(a) < -.45:
            continue      # (in front there are only flowers)
        m.leaf(round_(a, .034, .110), round_(a, .078 + .006 * (k % 2), .150 + .016 * (k % 3)), .030, "leaf" if k % 2 else "leaf2", bow=.12)

    def flower(at, way, size, paint, heart_, petals=6):
        # A round flower with broad petals: a big clear spot of colour, also in a picture of 64 dots.
        way = unit(way)
        with m.put(at, turn=(np.degrees(np.arctan2(np.hypot(way[0], way[2]), way[1])), np.degrees(np.arctan2(way[0], way[2])), 0)):
            r = size * .5
            m.lathe([(r, r * .10), (r * .62, r * .16), (0, r * .02)], paint, sides=petals * 4, folds=petals, deep=[.17, .09, 0], crease=80, closed=False)
            m.lathe([(r * .20, -r * .42), (r, r * .08)], paint, sides=petals * 4, folds=petals, deep=[0, .17], crease=80, closed=False)
            m.dome((0, r * .10, 0), r * .36, r * .26, heart_, sides=8, rows=1)
    m.bead((0, .136, .004), (.054, .046, .046), "leaf2", sides=10)
    n = len(m.extra)
    flower((.000, .142, -.044), (.0, .42, -.92), .068, "white", "yellow", 7)
    flower((.050, .128, -.022), (.72, .25, -.70), .054, "red", "yellow", 5)
    flower((-.050, .126, -.024), (-.70, .25, -.72), .056, "yellow", "red", 6)
    flower((-.034, .172, -.012), (-.50, .75, -.52), .056, "rose", "yellow", 5)
    flower((.034, .178, -.010), (.45, .78, -.52), .058, "blue", "yellow", 6)
    flower((.000, .108, -.044), (.0, -.05, -1), .040, "blue", "yellow", 5)
    flower((.004, .190, .022), (0, .95, .25), .054, "yellow", "red", 6)
    flower((-.052, .144, .026), (-.85, .45, .45), .052, "white", "yellow", 7)
    flower((.052, .148, .028), (.80, .50, .45), .052, "rose", "yellow", 5)
    soften(m, n, (0, .120, .010), .45)
    m.marks["radius"] = [.075]
    return m


MODELS = {"prop_" + f.__name__: f for f in (
    bun, cinnamon_bun, cookie, star_cookie, pancake, strawberry_cake_slice, blueberry_pie, carrot_cake, pizza, bread_small, sandwich,
    ice_cream_vanilla, ice_cream_strawberry, ice_cream_blueberry, juice_glass, cocoa, milk, sausage_short, marshmallow_short,
    apple_red, strawberry, blueberry, lingonberry, raspberry, carrot, pea, egg, flour, sunflower, wool, bouquet)}
