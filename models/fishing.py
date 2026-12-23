"""Small things for fishing: lures, floats, and what lies at the bottom of a pond
(scripts/fishing_things.gd and scripts/fishing_floats.gd show them)."""
import numpy as np

from clay import Model, turned

RED = ("da2c38", "a31f33")
WHITE = ("fffbe2", "e0d4ab")
CREAM = ("f4f0bb", "d3c088")
GOLD = ("f6cf55", "c9922c")
METAL = ("d8d4c6", "98917f")
WOOD = ("a5714b", "6f452f")
DARK = ("5a3a2c", "3d251c")
INK = ("2b1a14", "1a0f0b")
SHINE = ("ffffff", "fff6d8")
PINK = ("f4b0a4", "d6857c")
ROSE = ("ee8a8a", "c55c69")
GREEN = ("7fbf63", "4b8a4d")
LEAF = ("4f9f66", "2c7450")
TEAL = ("63bfae", "33897f")
ORANGE = ("f0973f", "c4642c")


def hook(m, at, size=1.0, paint="metal", turn=0.0):
    """A fish hook that hangs down from `at`, bent toward -Z (or turned round y)."""
    s = 0.028 * size
    c, n = np.cos(np.radians(turn)), np.sin(np.radians(turn))
    line = [(0, 0), (0, -1.0), (0, -1.9), (-.45, -2.55), (-1.15, -2.45), (-1.4, -1.75), (-1.32, -1.25)]
    points = [(at[0] - z * s * n, at[1] + y * s, at[2] + z * s * c) for z, y in line]
    m.tube(points, [.0042 * size] * 5 + [.0036 * size, .0008], paint, sides=7)
    b = points[-1]
    m.tube([b, (b[0] + .30 * s * n, b[1] - .42 * s, b[2] - .02 * s + .30 * s * c)], [.0026 * size, .0006], paint, sides=5)


def eyelet(m, at, size=1.0, paint="metal"):
    r = .0085 * size
    points = [(at[0], at[1] + r + r * np.sin(a), at[2] + r * np.cos(a)) for a in np.linspace(-np.pi * .5, np.pi * 1.5, 13)]
    m.tube(points, [.0027 * size] * 13, paint, sides=6, per=1)


def face(m, at, size=1.0, eyes=.016, asleep=False, front=(0, 0, -1)):
    """Two eyes and a small smile on the front (-Z) of something."""
    x, y, z = at
    for s in (-1, 1):
        if asleep:
            m.tube([(x + (eyes - .008 * size) * s, y, z), (x + eyes * s, y - .0052 * size, z - .0008), (x + (eyes + .008 * size) * s, y, z + .001)], .0021 * size, "ink", sides=5)
        else:
            m.bead((x + eyes * s, y, z), (.0052 * size, .0068 * size, .0032 * size), "ink", sides=9)
            m.bead((x + eyes * s + .0016 * size, y + .0024 * size, z - .0030 * size), .0017 * size, "shine", sides=6)
    m.tube([(x - .0065 * size, y - .0095 * size, z), (x, y - .0135 * size, z - .0008), (x + .0065 * size, y - .0095 * size, z)], [.0011 * size, .0018 * size, .0011 * size], "ink", sides=5)


# ------------------------------------------------------------ what lies at the bottom

def boot():
    m = Model("fishing_boot", cell=.0058, tris=3400, paints={"skin": ("a8623f", "743c2c"), "cap": ("8a4a33", "5d2e25"), "sole": DARK, "cuff": ("d7a56c", "a8744a"),
            "lace": WHITE, "patch": ("6f93b0", "486b88"), "weed": LEAF, "dark": ("3c241e", "2a1714")})
    m.drum((0, .10, .062), (.004, .285, .074), .058, .064, "skin", melt=.02, soft=.012)
    m.rope([(0, .070, .060), (0, .066, 0), (0, .056, -.070), (0, .058, -.112)], [.060, .056, .053, .048], "skin", melt=.02)
    # Worn folds at the ankle, and a thick cuff that hangs open on one side.
    m.rope([(-.050, .150, .020), (0, .128, .004), (.052, .148, .022)], .011, "skin", melt=.012)
    m.rope([(-.052, .182, .028), (0, .160, .010), (.054, .180, .030)], .010, "skin", melt=.012)
    m.ring((.004, .286, .074), .057, .0145, "cuff", melt=.006, turn=(5, 0, -4))
    m.drum((.004, .20, .074), (.005, .36, .076), .047, .050, "dark", soft=.004, melt=.004, how="cut")
    m.ball((.004, .20, .074), (.050, .02, .050), "dark", how="paint")
    # The toe cap, and the sole that has come loose like a mouth.
    m.ball((0, .062, -.118), (.058, .060, .046), "cap", how="paint")
    m.slab((0, .016, .020), (.104, .026, .190), "sole", soft=.012, melt=.004)
    m.slab((0, .012, .072), (.094, .042, .070), "sole", soft=.010, melt=.004)
    m.roll((0, .014, -.070), (0, -.006, -.158), .030, .022, "sole", melt=.012, flat=((0, 1, .25), .42))
    m.ball((0, .024, -.140), (.040, .012, .044), "dark", how="cut", melt=.004, turn=(8, 0, 0))
    for k, x in enumerate((-.026, -.009, .009, .026)):
        m.bead((x, .031 - .002 * (k % 2), -.150 + abs(x) * .35), (.0042, .0058, .0030), "lace", sides=6)
    # Laces, one end untied.
    for k in range(3):
        y, z = .112 + .034 * k, -.012 + .017 * k
        m.tube([(-.034, y + .004, z + .014), (0, y + .010, z - .006), (.034, y - .006, z + .014)], .0052, "lace", sides=6)
        for s in (-1, 1):
            m.bead((.036 * s, y, z + .016), (.0075, .0075, .005), "cuff", sides=8)
    m.tube([(0, .190, .012), (.028, .196, -.008), (.044, .170, -.012), (.050, .136, -.004)], [.005, .005, .0048, .004], "lace", sides=6)
    m.tube([(0, .190, .012), (-.026, .202, -.006), (-.036, .186, -.010), (-.012, .180, -.004)], .0048, "lace", sides=6)
    # A patch with stitches on its side.
    for s in (1, -1):
        m.slab((.058 * s, .222, .076), (.030, .056, .056), "patch", soft=.006, turn=(12 * s, 0, 0), how="paint")
        def on(y, z, s=s):
            return (.002 + s * np.sqrt(max(.0628 ** 2 - (z - .071) ** 2, 0)), y, z)
        for y, z, dy, dz in ((.246, .064, .011, 0), (.246, .086, .011, 0), (.198, .064, .011, 0), (.198, .086, .011, 0), (.222, .050, 0, .010), (.222, .101, 0, .010)):
            m.tube([on(y - dy, z - dz), on(y, z), on(y + dy, z + dz)], .0026, "lace", sides=5)
    # Water weed over the cuff.
    m.tube([(.044, .292, .036), (.066, .292, .024), (.080, .250, .020), (.074, .196, .028), (.082, .160, .020)], [.006, .0085, .008, .007, .001], "weed", sides=6)
    m.tube([(.058, .294, .070), (.078, .284, .072), (.086, .240, .078), (.080, .212, .086)], [.005, .0075, .007, .001], "weed", sides=6)
    m.mark("inside", (.004, .27, .074))
    return m


def frog(leaping=False):
    m = Model("fishing_frog_leap" if leaping else "fishing_frog", cell=.0036, tris=1500, paints={"skin": ("8ccb5e", "4f9450"), "belly": ("f6f0b8", "cfc07f"), "ink": INK,
            "white": WHITE, "shine": SHINE, "cheek": ("f2a48c", "d07c6e")})
    y = .030 if not leaping else .040
    m.ball((0, y + .012, .010), (.040, .032, .046), "skin", melt=.012, turn=(24 if not leaping else 8, 0, 0))
    m.ball((0, y + .042, -.022), (.040, .027, .034), "skin", melt=.016)
    m.ball((0, y + .004, -.018), (.033, .030, .030), "belly", how="paint")
    m.ball((0, y + .024, -.050), (.032, .012, .022), "belly", how="paint")

    def side(s):
        m.ball((.021 * s, y + .066, -.026), .0165, "skin", melt=.006)
        m.bead((.0235 * s, y + .068, -.0365), (.0105, .0115, .0075), "white", turn=(0, -16 * s, 0), sides=12)
        m.bead((.0225 * s, y + .067, -.0425), (.0060, .0074, .0040), "ink", turn=(0, -12 * s, 0), sides=10)
        m.bead((.0205 * s + .0026, y + .0705, -.0462), .0021, "shine", sides=6)
        m.ball((.030 * s, y + .036, -.048), (.008, .006, .008), "cheek", how="paint")
        if leaping:
            m.rope([(.030 * s, y + .002, .040), (.052 * s, y - .006, .062), (.040 * s, y - .014, .096), (.050 * s, y - .026, .124)], [.017, .014, .0095, .0075], "skin", melt=.010)
            for k in (-1, 0, 1):
                m.roll((.050 * s, y - .026, .124), (.050 * s + .012 * k, y - .036, .148 - .004 * abs(k)), .006, .0042, "skin", melt=.004)
            m.rope([(.030 * s, y + .014, -.018), (.050 * s, y + .006, -.030), (.062 * s, y + .010, -.056)], [.011, .0085, .007], "skin", melt=.008)
            for k in (-1, 0, 1):
                m.roll((.062 * s, y + .010, -.056), (.066 * s + .010 * k, y + .012, -.070), .005, .004, "skin", melt=.003)
        else:
            m.ball((.037 * s, .026, .026), (.018, .022, .034), "skin", melt=.010, turn=(0, 14 * s, 0))
            m.roll((.046 * s, .010, .040), (.050 * s, .008, -.008), .010, .008, "skin", melt=.006)
            for k in (-1, 0, 1):
                m.roll((.050 * s, .007, -.006), (.050 * s + .013 * k, .005, -.028 + .004 * abs(k)), .0062, .0045, "skin", melt=.004)
            m.rope([(.027 * s, .036, -.016), (.033 * s, .018, -.034), (.028 * s, .006, -.044)], [.011, .0085, .008], "skin", melt=.008)
            for k in (-1, 0, 1):
                m.roll((.028 * s, .006, -.044), (.028 * s + .010 * k, .004, -.060 + .003 * abs(k)), .0055, .004, "skin", melt=.003)
    m.both(side)
    m.tube([(-.026, y + .038, -.0490), (-.014, y + .031, -.0565), (0, y + .029, -.0590), (.014, y + .031, -.0565), (.026, y + .038, -.0490)], [.0010, .0019, .0021, .0019, .0010], "ink", sides=5)
    return m


def duck():
    m = Model("fishing_duck", cell=.0052, tris=1700, paints={"body": ("ffd23f", "e09c2b"), "bill": ("f28a3a", "c65a2a"), "ink": INK, "shine": SHINE, "cheek": ("f8a05c", "dd7a45"), "band": RED, "white": WHITE})
    m.ball((0, .030, .012), (.066, .048, .082), "body", melt=.02)
    m.roll((0, .050, .070), (0, .088, .108), .030, .008, "body", melt=.024)
    m.ball((0, .118, -.040), (.047, .046, .047), "body", melt=.014)
    m.roll((0, .06, -.030), (0, .09, -.038), .040, .038, "body", melt=.012)
    m.both(lambda s: m.ball((.060 * s, .044, .022), (.013, .026, .046), "body", melt=.004, turn=(-14, 8 * s, 0)))
    m.both(lambda s: m.ball((.066 * s, .056, .062), (.010, .012, .020), "body", melt=.006, turn=(-30, 0, 0)))
    m.ball((0, .1125, -.093), (.027, .0082, .027), "bill", melt=.004, turn=(-8, 0, 0))
    m.ball((0, .1020, -.088), (.020, .0065, .019), "bill", melt=.003, turn=(6, 0, 0))
    m.both(lambda s: m.bead((.0235 * s, .131, -.0785), (.0070, .0092, .0045), "ink", turn=(0, -28 * s, 0), sides=10))
    m.both(lambda s: m.bead((.0225 * s + .0022, .1345, -.0822), .0025, "shine", sides=6))
    m.both(lambda s: m.ball((.034 * s, .112, -.068), (.010, .008, .012), "cheek", how="paint"))
    m.rope([(0, .158, -.034), (.004, .176, -.026), (.000, .188, -.010)], [.008, .005, .0025], "body", melt=.008)
    # A little red scarf.
    m.ring((0, .078, -.034), .0405, .0088, "band", melt=.002, turn=(8, 0, 0))
    m.roll((.022, .074, -.070), (.034, .048, -.080), .0085, .0110, "band", melt=.004, flat=((0, 0, 1), .5))
    return m


def shell():
    """An open scallop with a pearl; it opens toward -Z and up."""
    m = Model("fishing_shell", cell=.0050, tris=3600, paints={"out": ("f0a08c", "c56a68"), "stripe": ("fbe3c4", "ddb08d"), "in": ("fff3dc", "e8c9b4"), "pearl": ("fffdf4", "d9cfe0"), "shine": SHINE, "lip": ("f7c7ae", "d99a86")})
    hinge = np.array([0, .030, .078], np.float32)

    def half(lift, upper):
        frame = turned((lift, 0, 0))
        flip = -1.0 if upper else 1.0

        def local(p):
            return (p - hinge) @ frame

        def dome(p):
            q = local(p)
            x, y, z = q[:, 0], q[:, 1] * flip, q[:, 2] + .084
            a = np.arctan2(x, -(q[:, 2] - .010))
            rib = np.cos(a * 15.0)
            far = np.hypot(x, z)
            r = np.sqrt((x / .098) ** 2 + (y / .046) ** 2 + (z / .086) ** 2)
            d = (r - 1.0) * .046 / np.maximum(r, .35) - .0024 * rib * np.clip(far / .07, 0, 1)
            return d

        def far(p):
            q = local(p)
            y = q[:, 1] * flip
            return np.maximum(np.maximum(dome(p), y - .002), -(dome(p) + .0085))

        def stripes(p):
            q = local(p)
            a = np.arctan2(q[:, 0], -(q[:, 2] - .010))
            return np.maximum(np.abs(((a * 15.0 / (2 * np.pi)) % 1.0) - .5) * .03 - .0062, -(np.hypot(q[:, 0], q[:, 2]) - .03))

        def inside(p):
            return dome(p) + .0040
        low, high = np.array([-.115, -.03, -.13]), np.array([.115, .22, .10])
        m.shape(far, low, high, "out", melt=.0)
        m.shape(stripes, low, high, "stripe", how="paint")
        return inside, low, high
    inner = [half(4, False), half(62, True)]
    for f, low, high in inner:
        m.shape(f, low, high, "in", how="paint")
    m.roll((-.030, .030, .080), (.030, .030, .080), .0135, .0135, "out", melt=.010)
    m.ball((0, .012, .004), (.058, .012, .046), "in", melt=.010)
    m.bead((0, .043, -.012), .0265, "pearl", sides=18)
    m.bead((-.0085, .0535, -.0325), (.0062, .0062, .0040), "shine", sides=8)
    return m


def chest():
    m = Model("fishing_chest", cell=.0062, tris=3600, paints={"wood": ("b3764a", "7c4a31"), "plank": ("9a6040", "693c2a"), "band": GOLD, "coin": ("ffdc62", "d99f33"), "dark": ("4a2b20", "331b16"), "weed": LEAF, "shine": SHINE, "gem": RED})
    m.slab((0, .058, 0), (.224, .112, .150), "wood", soft=.012, melt=.0)
    m.slab((0, .116, 0), (.196, .060, .122), "dark", soft=.006, how="cut")
    m.slab((0, .092, 0), (.198, .030, .124), "dark", soft=.004, how="paint")
    for y in (.040, .076):
        m.slab((0, y, -.0755), (.23, .0055, .012), "plank", soft=.002, how="paint")
        m.slab((0, y, .0755), (.23, .0055, .012), "plank", soft=.002, how="paint")
    frame = turned((38, 0, 0))
    back = np.array([0, .114, .074], np.float32)

    def lid(p):
        q = (p - back) @ frame
        y, z = q[:, 1], q[:, 2] + .076
        r = np.sqrt((z / .077) ** 2 + (y / .058) ** 2)
        d = (r - 1) * .058
        shell_ = np.maximum(np.maximum(d, -y), np.abs(q[:, 0]) - .112)
        hollow = np.maximum(np.maximum(d + .012, -y - .01), np.abs(q[:, 0]) - .100)
        return np.maximum(shell_, -hollow)

    def lid_in(p):
        q = (p - back) @ frame
        y, z = q[:, 1], q[:, 2] + .076
        d = (np.sqrt((z / .077) ** 2 + (y / .058) ** 2) - 1) * .058
        return np.maximum(d + .0085, np.abs(q[:, 0]) - .104)
    low, high = np.array([-.12, .08, -.10]), np.array([.12, .27, .13])
    m.shape(lid, low, high, "wood", melt=.0)
    m.shape(lid_in, low, high, "dark", how="paint")
    for x in (-.078, .078):
        m.slab((x, .058, 0), (.020, .124, .160), "band", soft=.003, how="paint")

        def strap(p, x=x):
            q = (p - back) @ frame
            y, z = q[:, 1], q[:, 2] + .076
            d = (np.sqrt((z / .077) ** 2 + (y / .058) ** 2) - 1) * .058
            return np.maximum(np.abs(q[:, 0] - x) - .010, -(d + .006))
        m.shape(strap, low, high, "band", how="paint")
        for y in (.022, .092):
            m.bead((x, y, -.0765), (.0052, .0052, .004), "band", sides=8)
    # Heaped with coins, and one that has rolled over the edge.
    rng = np.random.default_rng(4)
    for k in range(26):
        a, r = rng.uniform(0, 2 * np.pi), np.sqrt(rng.uniform(0, 1))
        x, z = .078 * r * np.cos(a), .044 * r * np.sin(a)
        m.bead((x, .112 + .026 * (1 - r) + .006 * rng.uniform(), z - .004), (.0190, .0048, .0190), "coin", turn=(rng.uniform(-38, 38), 0, rng.uniform(-38, 38)), sides=12)
    m.bead((.040, .118, -.074), (.0190, .0050, .0190), "coin", turn=(-62, 0, 14), sides=12)
    m.bead((-.030, .137, -.030), .0125, "gem", sides=9)
    m.bead((-.033, .143, -.040), .0032, "shine", sides=6)
    m.slab((0, .088, -.080), (.040, .044, .014), "band", soft=.006, melt=.0)
    m.ball((0, .090, -.088), (.0062, .0072, .006), "dark", how="paint")
    m.roll((0, .088, -.088), (0, .074, -.088), .0032, .0045, "dark", how="paint")
    m.tube([(-.100, .118, -.060), (-.118, .122, -.074), (-.122, .080, -.082), (-.112, .044, -.084), (-.120, .012, -.080)], [.005, .0085, .008, .007, .001], "weed", sides=6)
    m.tube([(-.106, .120, -.020), (-.126, .116, -.024), (-.128, .070, -.030), (-.122, .040, -.024)], [.005, .0080, .007, .001], "weed", sides=6)
    return m


def crown():
    m = Model("fishing_crown", cell=.0046, tris=2300, paints={"gold": ("f9d35a", "cf9630"), "in": ("c43a4c", "8d2438"), "red": RED, "blue": ("5fb7c9", "31839c"), "shine": SHINE, "deep": ("dba53a", "a87124")})
    at = np.array([0, .034, 0], np.float32)

    def band(p):
        q = p - at
        r = np.hypot(q[:, 0], q[:, 2])
        wide = .078 + .10 * np.maximum(q[:, 1], 0) * .5
        a = np.arctan2(q[:, 0], q[:, 2])
        # Five tall waves instead of sharp points.
        top = .030 + .036 * (.5 + .5 * np.cos(a * 5.0)) ** 1.6
        d = np.maximum(np.abs(r - wide) - .0058, np.maximum(q[:, 1] - top, -q[:, 1] - .026))
        return d * .8
    m.shape(band, (-.11, 0, -.11), (.11, .12, .11), "gold", melt=.0)
    m.ring((0, .012, 0), .0785, .0092, "gold", melt=.003)
    m.ring((0, .042, 0), .0800, .0050, "deep", melt=.002)
    m.ball((0, .034, 0), (.072, .040, .072), "in", melt=.002)
    m.ball((0, .058, 0), (.0745, .022, .0745), "in", how="paint")
    for k in range(5):
        a = k * 2 * np.pi / 5
        x, z = np.sin(a), np.cos(a)
        m.ball((x * .0855, .108, z * .0855), .0118, "gold", melt=.004)
        m.bead((x * .0845, .062, z * .0845), (.0095, .0120, .0095), "red" if k % 2 == 0 else "blue", turn=(0, 0, 0), sides=10)
        b = a + np.pi / 5
        m.bead((np.sin(b) * .0862, .027, np.cos(b) * .0862), .0066, "blue" if k % 2 == 0 else "red", sides=8)
    m.bead((-.003, .069, -.0945), .0026, "shine", sides=6)
    return m


def star(sleepy=True):
    """A soft star, as thick as a cushion; its face is on the front (-Z)."""
    m = Model("fishing_star" if sleepy else "fishing_star_float", cell=.0050, tris=1900, paints={"star": ("ffe071", "eda93c"), "pale": ("fff3b8", "f6c65a"), "ink": INK, "shine": SHINE, "cheek": ("ffb07a", "e98a52")})
    for k in range(5):
        a = np.pi / 2 + k * 2 * np.pi / 5
        tip = (np.cos(a) * .098, .1 + np.sin(a) * .098, 0)
        m.roll((0, .1, 0), tip, .048, .0125, "star", melt=.026, flat=((0, 0, 1), .62))
    m.ball((0, .1, 0), (.056, .056, .040), "star", melt=.02)
    m.ball((-.020, .130, -.038), (.026, .016, .020), "pale", turn=(0, 0, 30), how="paint")
    if sleepy:
        face(m, (0, .104, -.0400), 1.35, eyes=.020)
        m.both(lambda s: m.ball((.036 * s, .092, -.034), (.010, .007, .010), "cheek", how="paint"))
    return m


# ------------------------------------------------------------ floats: the water comes to y = 0

def paw():
    """A cat's paw that waves out of the water."""
    m = Model("fishing_paw", cell=.0050, tris=2000, paints={"fur": ("f0a055", "c4713c"), "stripe": ("d97c3b", "a9552e"), "white": WHITE, "bean": ("ee8a8a", "c55c69")})
    m.roll((0, -.075, .004), (0, .085, 0), .047, .0415, "white", melt=.02)
    m.ball((0, .128, -.002), (.060, .052, .046), "white", melt=.022)
    for x, y in ((-.045, .160), (-.0165, .181), (.0165, .181), (.045, .160)):
        m.ball((x, y, -.004), (.0190, .0235, .0245), "white", melt=.006)
        m.ball((x * .98, y - .001, -.0275), (.0098, .0125, .0062), "bean", melt=.002)
    m.ball((0, .121, -.0440), (.0270, .0200, .0100), "bean", melt=.004)
    m.both(lambda s: m.ball((.0165 * s, .1105, -.0425), (.0130, .0120, .0090), "bean", melt=.006))
    m.drum((0, -.10, 0), (0, .068, 0), .08, .08, "fur", how="paint")
    for y in (.044, .008):
        m.shape(lambda p, y=y: np.abs(p[:, 1] - y - .010 * np.cos(np.arctan2(p[:, 0], -p[:, 2]) * 1.0)) - .0075, (-.06, y - .03, -.06), (.06, y + .03, .06), "stripe", how="paint")
    return m


def berry():
    m = Model("fishing_berry", cell=.0050, tris=1500, paints={"red": ("e5333f", "ab2036"), "light": ("f2606a", "c43a4b"), "seed": ("ffe08a", "e2ab4e"), "leaf": ("6fbb5a", "3f8449"), "stalk": LEAF})
    m.ball((0, .062, 0), (.068, .048, .068), "red", melt=.02)
    m.roll((0, .040, 0), (0, -.066, 0), .058, .017, "red", melt=.026)
    m.ball((-.030, .080, -.046), (.018, .013, .016), "light", how="paint")
    for row, (y, r, many, off) in enumerate(((.066, .0672, 8, 0), (.036, .0600, 8, .39), (.004, .0445, 7, .1), (-.028, .0315, 5, .5))):
        for k in range(many):
            a = off + k * 2 * np.pi / many
            m.bead((np.sin(a) * r, y, np.cos(a) * r), (.0040, .0062, .0040), "seed", sides=6)
    m.ball((0, .104, 0), (.030, .010, .030), "leaf", melt=.004)
    for k in range(6):
        a = k * np.pi / 3 + .2
        x, z = np.sin(a), np.cos(a)
        m.rope([(x * .010, .108, z * .010), (x * .042, .113, z * .042), (x * .070, .094, z * .070)], [.0125, .0135, .0035], "leaf", melt=.004, flat=((0, 1, 0), .34))
    m.tube([(0, .108, 0), (.004, .134, .003), (.016, .154, .006)], [.0066, .0056, .0062], "stalk", sides=7)
    return m


def mushroom():
    m = Model("fishing_mushroom", cell=.0050, tris=1700, paints={"cap": ("e23a3f", "a92435"), "dot": ("fffbe2", "ead9ae"), "stem": ("fff6da", "dcc79b"), "under": ("f6e2b8", "cfae80")})
    m.roll((0, -.070, 0), (0, .070, 0), .038, .026, "stem", melt=.012)
    m.ball((0, .036, 0), (.042, .011, .042), "stem", melt=.010)
    m.ring((0, .031, 0), .040, .0042, "stem", melt=.006)

    def cap(p):
        q = p - np.array([0, .078, 0], np.float32)
        r = np.sqrt((q[:, 0] / .098) ** 2 + (q[:, 1] / .068) ** 2 + (q[:, 2] / .098) ** 2)
        dome = (r - 1) * .068
        return np.maximum(dome, -q[:, 1] - .006 - .16 * np.maximum(0, .09 - np.hypot(q[:, 0], q[:, 2])))
    m.shape(cap, (-.11, .06, -.11), (.11, .16, .11), "cap", melt=.010)
    m.shape(lambda p: np.maximum(p[:, 1] - .0700, np.hypot(p[:, 0], p[:, 2]) - .094), (-.11, .04, -.11), (.11, .08, .11), "under", how="paint")
    m.drum((0, -.10, 0), (0, .058, 0), .043, .043, "stem", how="paint")
    spots = [(0, 1.45, .017), (.5, .92, .020), (1.75, .80, .015), (2.9, .98, .019), (4.1, .84, .017), (5.3, .98, .018), (1.1, .38, .013), (2.3, .34, .014), (3.5, .38, .013), (4.7, .36, .014), (5.95, .36, .013)]
    for a, h, r in spots:
        p = np.array([np.sin(a) * np.cos(h) * .096, .078 + np.sin(h) * .067, np.cos(a) * np.cos(h) * .096])
        m.ball(p, (r, r * .55 + .003, r), "dot", melt=.003, turn=(np.degrees(np.pi / 2 - h) * np.cos(a), 0, -np.degrees(np.pi / 2 - h) * np.sin(a)))
    return m


def heart():
    m = Model("fishing_heart", cell=.0052, tris=1300, paints={"red": ("e5333f", "ab2036"), "light": ("f77f86", "d4505f"), "shine": SHINE, "white": WHITE})
    big = .150

    def flat_heart(p):
        x, y = np.abs(p[:, 0]) / big, (p[:, 1] + .036) / big
        top = np.hypot(x - .25, y - .75) - np.sqrt(2) / 4
        k = np.maximum(x + y, 0) * .5
        low = np.sqrt(np.minimum(x * x + (y - 1) ** 2, (x - k) ** 2 + (y - k) ** 2)) * np.sign(x - y)
        return np.where(x + y > 1, top, low) * big

    def cushion(p):
        d = flat_heart(p)
        u = np.clip(-d / .052, 0, 1)
        high = .044 * np.sqrt(np.maximum(1 - (1 - u) ** 2, 0)) + .004
        return np.maximum(d, np.abs(p[:, 2]) - high) * .62
    m.shape(cushion, (-.10, -.05, -.055), (.10, .14, .055), "red", melt=.0)
    m.ball((-.044, .100, -.034), (.018, .011, .016), "light", turn=(0, 0, 38), how="paint")
    m.bead((-.054, .094, -.0350), (.0056, .0088, .0030), "shine", turn=(0, 30, 38), sides=8)
    return m


def boat():
    """A toy boat with two sails; it sails toward -Z."""
    m = Model("fishing_boat", cell=.0050, tris=2100, paints={"hull": RED, "stripe": WHITE, "deck": ("e0a96c", "b07645"), "mast": WOOD, "sail": ("fffbe8", "dccfa4"), "sail2": ("ffd98a", "dfa553"), "flag": TEAL, "sign": RED})

    def hull(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        t = np.clip((z + .118) / .218, 0, 1)
        wide = .052 * np.clip(np.sin(np.minimum(t * 2.05, 1.58)), .03, 1) * (1 - .22 * np.clip(t - .7, 0, 1) / .3)
        top = .036 + .020 * (1 - t) ** 2 + .006 * t ** 2
        keel = -.042 + .030 * (1 - t) ** 3
        h = np.clip((y - keel) / (top - keel), .0, 1.2)
        side = np.abs(x) - wide * np.clip(h, 0, 1) ** .42
        d = np.maximum(np.maximum(side, keel - y), np.maximum(np.maximum(z - .098, -.118 - z), y - top))
        return d * .72
    low, high = (-.062, -.055, -.128), (.062, .07, .108)
    m.shape(hull, low, high, "hull", melt=.0)
    m.shape(lambda p: np.maximum(hull(p) + .0085, .022 - p[:, 1]), low, high, None, how="cut")
    m.shape(lambda p: np.maximum(hull(p) + .0045, .0 - p[:, 1]), low, high, "deck", how="paint")
    m.shape(lambda p: np.abs(p[:, 1] - .024 - .020 * (1 - np.clip((p[:, 2] + .118) / .218, 0, 1)) ** 2) - .0075, low, high, "stripe", how="paint")
    m.tube([(0, .018, -.060), (0, .034, -.108), (0, .046, -.148)], [.0056, .0050, .0032], "mast", sides=6)
    m.tube([(0, .016, .004), (0, .130, .006), (0, .246, .008)], [.0062, .0055, .0040], "mast", sides=7)
    m.tube([(0, .060, .010), (0, .056, .096)], [.0045, .0036], "mast", sides=6)
    m.fin([(.002, .068, .012), (.004, .150, .013), (.002, .236, .013), (.013, .140, .062), (.004, .066, .096), (.012, .064, .052)], "sail", thick=.005, bow=(.018, .118, .040))
    m.fin([(.001, .070, -.106), (.002, .078, -.050), (.001, .080, -.006), (.002, .150, -.004), (.001, .222, -.002), (.009, .140, -.058)], "sail2", thick=.005, bow=(.014, .118, -.040))
    m.fin([(0, .246, .010), (0, .226, .010), (.003, .232, .036), (-.002, .238, .050), (.002, .242, .034)], "flag", thick=.004)
    for s in (-1, 1):
        for a in range(5):
            b = np.pi / 2 + a * 2 * np.pi / 5
            m.bead((.0095 + .0110 * s, .112 + .0115 * np.sin(b), .040 + .0115 * np.cos(b)), (.0024, .0072, .0072), "sign", sides=7)
        m.bead((.0095 + .0112 * s, .112, .040), (.0024, .0090, .0090), "sign", sides=7)
    return m


# ------------------------------------------------------------ lures

def worm():
    m = Model("fishing_worm", cell=.0040, tris=1500, paints={"skin": ("f59a92", "cc6670"), "band": ("fbc3b0", "db8d86"), "ink": INK, "shine": SHINE, "metal": METAL, "cheek": ("f0706f", "c34a5a")})
    line = [(.050, .012, .010), (.020, .004, .012), (-.020, .016, .010), (-.040, .042, .006), (-.018, .066, 0), (.018, .072, -.004), (.036, .098, -.008), (.018, .128, -.012)]
    m.rope(line, [.0072, .0135, .0155, .0162, .0165, .0168, .0175, .0195], "skin", melt=.004)
    m.ball((.016, .134, -.014), (.0225, .0215, .0220), "skin", melt=.008)
    m.rope([(-.030, .054, .003), (-.018, .066, 0), (0, .070, -.002)], .0195, "band", melt=.004)
    m.both(lambda s: m.bead((.016 + .0095 * s, .139, -.0335), (.0046, .0060, .0030), "ink", sides=8))
    m.both(lambda s: m.bead((.0175 + .0095 * s, .1412, -.0360), .0015, "shine", sides=5))
    m.tube([(.008, .1285, -.0342), (.016, .1250, -.0352), (.024, .1285, -.0342)], [.0010, .0017, .0010], "ink", sides=5)
    m.both(lambda s: m.ball((.016 + .0165 * s, .130, -.028), (.006, .0042, .006), "cheek", how="paint"))
    return m


def cheese():
    m = Model("fishing_cheese", cell=.0046, tris=1900, paints={"cheese": ("ffd75c", "e2a035"), "hole": ("eeb63f", "bf7f2a"), "rind": ("f08a4a", "c35e33"), "metal": METAL})

    def wedge(p):
        x, y, z = p[:, 0], p[:, 1] - .046, p[:, 2]
        # A slice of a round cheese: its tip toward -Z.
        q = z + .080
        a = np.abs(np.arctan2(x, q))
        r = np.hypot(x, q)
        side = np.where(a < np.pi / 2, r * np.sin(a - np.radians(27)), r)
        soft = .006
        d = np.stack([side, r - .150, np.abs(y) - .036], -1) + soft
        return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(axis=1), 0) - soft
    m.shape(wedge, (-.085, 0, -.10), (.085, .09, .08), "cheese", melt=.0)
    m.shape(lambda p: .143 - np.hypot(p[:, 0], p[:, 2] + .080), (-.085, 0, -.10), (.085, .09, .08), "rind", how="paint")
    for x, y, z, r in ((.040, .058, .010, .0145), (.018, .030, -.036, .0105), (.060, .030, .040, .0100), (-.034, .034, 0, .0130), (-.052, .062, .040, .0115), (-.012, .062, -.054, .0085),
            (.012, .088, .010, .0150), (-.018, .084, .042, .0095), (.0, .088, -.030, .0080)):
        m.ball((x, y, z), r, "hole", melt=.002, how="cut")
        m.ball((x, y, z), r + .0022, "hole", how="paint")
    eyelet(m, (0, .080, .030), 1.6)
    return m


def shrimp():
    m = Model("fishing_shrimp", cell=.0038, tris=2100, paints={"skin": ("f79a7c", "d1644f"), "band": ("ffd0b4", "e59a7e"), "ink": INK, "shine": SHINE, "tail": ("ee6f5c", "bd4545")})
    line = [(0, .078, -.050), (0, .092, -.020), (0, .088, .016), (0, .066, .042), (0, .034, .046), (0, .014, .026)]
    m.rope(line, [.0190, .0230, .0225, .0190, .0140, .0085], "skin", melt=.004)
    m.ball((0, .078, -.056), (.0170, .0165, .0250), "skin", melt=.010)
    # Rings on its back.
    way = [(0, .1, -.002), (0, .094, .026), (0, .074, .048), (0, .044, .054)]
    for k, p in enumerate(way):
        m.ring((0, [.090, .078, .056, .034][k], [.004, .029, .043, .044][k]), [.0218, .0196, .0165, .0132][k], .0030, "band", melt=.003, turn=([84, 48, 14, -14][k] + 0, 0, 0))
    for x in (-1, 0, 1):
        m.rope([(0, .014, .024), (.010 * x, .004, .008), (.017 * x, -.002, -.012 + .004 * abs(x))], [.006, .0085, .002], "tail", melt=.003, flat=((0, 1, .3), .4))
    m.both(lambda s: m.bead((.0140 * s, .088, -.0640), (.0062, .0068, .0062), "ink", sides=9))
    m.both(lambda s: m.bead((.0155 * s, .0915, -.0685), .0019, "shine", sides=5))
    m.both(lambda s: m.tube([(.006 * s, .084, -.078), (.018 * s, .120, -.092), (.030 * s, .130, -.050), (.036 * s, .112, -.004)], [.0021, .0018, .0014, .0006], "tail", sides=5))
    m.both(lambda s: m.tube([(.005 * s, .078, -.080), (.014 * s, .070, -.104), (.012 * s, .050, -.112)], [.0020, .0016, .0006], "tail", sides=5))
    for k in range(4):
        z = -.036 + .017 * k
        m.both(lambda s: m.tube([(.010 * s, .070 + .003 * k, z), (.016 * s, .050 + .004 * k, z - .006), (.010 * s, .038 + .004 * k, z - .014)], [.0032, .0026, .0010], "tail", sides=5))
    return m


def moon():
    m = Model("fishing_moon", cell=.0040, tris=1500, paints={"moon": ("cfe0ea", "8ea4c4"), "light": ("f4fbff", "c3d2e6"), "ink": ("3a3f66", "272a4a"), "shine": SHINE, "metal": METAL, "star": ("ffe071", "eda93c"), "cheek": ("f3b6bd", "cf8b9c")})

    def crescent(p):
        # A thin round pillow, less a round bite out of its side.
        flat = np.sqrt(p[:, 0] ** 2 + (p[:, 1] - .070) ** 2)
        thick = .0200 * np.sqrt(np.clip(1 - (flat / .064) ** 2, .02, 1))
        bite = .0500 - np.sqrt((p[:, 0] - .036) ** 2 + (p[:, 1] - .082) ** 2)
        d = np.maximum(np.maximum(flat - .062, (np.abs(p[:, 2]) - thick) * .8), bite)
        return d + .0035 * np.exp(-((bite + .004) / .006) ** 2)
    m.shape(crescent, (-.07, .0, -.026), (.07, .14, .026), "moon", melt=.0)
    m.ball((-.030, .100, -.016), (.022, .012, .012), "light", turn=(0, 0, 40), how="paint")
    m.tube([(-.040, .076, -.0165), (-.034, .0705, -.0185), (-.027, .074, -.0190)], .0024, "ink", sides=5)
    m.tube([(-.030, .0540, -.0185), (-.024, .0510, -.0190), (-.0185, .0530, -.0190)], [.0012, .0020, .0012], "ink", sides=5)
    m.ball((-.036, .060, -.018), (.0062, .0045, .006), "cheek", how="paint")
    for k in range(5):
        a = np.pi / 2 + k * 2 * np.pi / 5
        m.roll((.030, .084, 0), (.030 + np.cos(a) * .0165, .084 + np.sin(a) * .0165, 0), .0078, .0024, "star", melt=.004)
    m.tube([(.030, .101, 0), (.026, .118, 0), (.014, .126, 0)], .0011, "metal", sides=4)
    eyelet(m, (.006, .127, 0), 1.25)
    hook(m, (-.004, .012, 0), .95)
    return m


def magnet():
    m = Model("fishing_magnet", cell=.0044, tris=1300, paints={"red": RED, "light": ("f2606a", "c43a4b"), "metal": ("e6e3d6", "a39d8c")})
    line = [(-.040, .006, 0), (-.041, .046, 0), (-.032, .080, 0), (0, .098, 0), (.032, .080, 0), (.041, .046, 0), (.040, .006, 0)]
    m.rope(line, .0190, "red", melt=.004, flat=((0, 0, 1), .82))
    m.shape(lambda p: p[:, 1] - .027, (-.07, -.03, -.03), (.07, .04, .03), "metal", how="paint")
    m.slice((0, .0, 0), (0, -1, 0))
    m.rope([(-.044, .056, -.014), (-.036, .082, -.014), (-.010, .100, -.014)], [.0040, .0062, .0040], "light", how="paint")
    eyelet(m, (0, .114, 0), 1.7, "metal")
    return m


def feather():
    m = Model("fishing_feather", cell=.0036, tris=900, paints={"body": ("e27b3a", "b2562a"), "band": GOLD, "wing": TEAL, "wing2": ("fffbe2", "d8cba6"), "tail": RED, "ink": INK, "white": WHITE, "metal": METAL})
    m.rope([(0, .050, -.040), (0, .055, -.012), (0, .052, .024)], [.0110, .0135, .0085], "body", melt=.004)
    for z in (-.014, .002, .017):
        m.ring((0, .054, z), .0118, .0026, "band", melt=.002, turn=(90, 0, 0))
    m.ball((0, .050, -.046), .0125, "ink", melt=.003)
    m.both(lambda s: m.bead((.0088 * s, .054, -.0530), .0052, "white", sides=8))
    m.both(lambda s: m.bead((.0104 * s, .055, -.0570), .0026, "ink", sides=6))

    def side(s):
        for k, (out, up, back, paint) in enumerate(((.066, .070, .026, "wing"), (.050, .088, .046, "wing2"), (.026, .096, .062, "wing"))):
            a, b = np.array([.006 * s, .062, -.018 + .006 * k]), np.array([out * s, up, back])
            d = b - a
            w = np.cross(d, (0, .4, 1)) if k == 0 else np.cross(d, (0, 1, .2))
            w = w / np.linalg.norm(w) * .0145
            m.fin([a, a + d * .3 + w * .8, a + d * .7 + w, b, a + d * .75 - w * .8, a + d * .3 - w * .6], paint, thick=.004, bow=a + d * .5 + np.array([0, .004, 0]))
    m.both(side)
    for k in (-1, 0, 1):
        m.fin([(0, .052, .022), (.010 * k + .006, .064, .050), (.020 * k, .066 + .006 * (1 - abs(k)), .082), (.010 * k - .006, .058, .052)], "tail", thick=.003)
    eyelet(m, (0, .058, -.050), 1.0)
    hook(m, (0, .048, .022), .9)
    return m


def spoon(name, back, stripe):
    m = Model(name, cell=.0040, tris=1100, paints={"plate": back, "mark": stripe, "metal": METAL, "ink": INK, "white": WHITE, "red": RED, "shine": SHINE})
    m.ball((0, .078, 0), (.0270, .0560, .0085), "plate", melt=.0)
    m.ball((0, .078, .022), (.0340, .0640, .0190), "plate", melt=.002, how="cut")
    m.shape(lambda p: np.abs(p[:, 0] * .5 + p[:, 1] - .064 - .006 * np.sin(p[:, 0] * 160)) - .0075, (-.03, .02, -.02), (.03, .14, .02), "mark", how="paint")
    m.bead((.0, .106, -.0078), (.0078, .0078, .0036), "white", sides=10)
    m.bead((.0, .106, -.0104), (.0040, .0040, .0026), "ink", sides=8)
    m.bead((-.0105, .090, -.0086), (.0026, .0110, .0014), "shine", turn=(0, 0, -8), sides=7)
    eyelet(m, (0, .132, 0), 1.25)
    m.bead((0, .020, 0), (.0070, .0070, .0070), "red", sides=9)
    for a in (0, 120, 240):
        hook(m, (0, .016, 0), .72, turn=a)
    return m


def trophy():
    """The prize of the greatest fishers: a golden fish that leaps over a wave, head and tail in the air."""
    m = Model("fishing_trophy", cell=.0062, tris=4400, paints={"wood": WOOD, "dark": DARK, "gold": ("fbd65f", "cc9430"), "light": ("fff0a6", "eebf4e"), "wave": TEAL, "foam": ("f4fbec", "bfdccb"), "ink": INK, "shine": SHINE})
    m.drum((0, 0, 0), (0, .034, 0), .100, .096, "dark", soft=.010)
    m.drum((0, .030, 0), (0, .066, 0), .088, .080, "wood", soft=.008, melt=.002)
    m.slab((0, .048, -.082), (.070, .020, .012), "gold", soft=.004, turn=(-10, 0, 0), melt=.0)
    # A wave that carries it, and curls away to both sides.
    m.ball((0, .066, 0), (.070, .022, .066), "wave", melt=.008)
    m.rope([(-.010, .066, 0), (.004, .098, 0), (.002, .128, 0)], [.040, .026, .020], "wave", melt=.014)
    for k in range(6):
        a = k * np.pi / 3 + .52
        x, z = np.sin(a), np.cos(a)
        high = .016 + .014 * (k % 2)
        m.rope([(x * .046, .068, z * .046), (x * .062, .076 + high * .6, z * .062), (x * .074, .074 + high, z * .074), (x * .088, .068 + high * .8, z * .088)], [.020, .014, .010, .006], "wave", melt=.010)
        m.ball((x * .086, .070 + high * .86, z * .086), .0100, "foam", melt=.004)
    body = [(-.092, .214, 0), (-.064, .176, 0), (-.022, .152, 0), (.026, .160, 0), (.062, .196, 0), (.084, .238, 0)]
    m.rope(body, [.012, .027, .043, .045, .035, .015], "gold", melt=.006, flat=((0, 0, 1), .64))
    for s in (-1, 1):
        m.rope([(-.056, .160, .012 * s), (-.016, .132, .018 * s), (.034, .138, .020 * s), (.072, .178, .016 * s), (.090, .220, .008 * s)], [.010, .020, .024, .020, .009], "light", how="paint")
    # Its mouth is a little open.
    m.ball((.100, .246, 0), (.0130, .0046, .0200), "ink", how="cut", melt=.002, turn=(0, 0, 40))
    # The tail, a fork in the air; and the fin on its back.
    m.rope([(-.092, .212, 0), (-.112, .236, 0), (-.116, .274, 0)], [.012, .018, .005], "gold", melt=.005, flat=((0, 0, 1), .36))
    m.rope([(-.092, .212, 0), (-.122, .222, 0), (-.154, .218, 0)], [.012, .017, .005], "gold", melt=.005, flat=((0, 0, 1), .36))
    m.rope([(-.040, .178, 0), (-.030, .200, 0), (-.008, .210, 0), (.018, .196, 0)], [.014, .020, .020, .010], "gold", melt=.010, flat=((0, 0, 1), .52))
    m.rope([(-.044, .140, 0), (-.060, .122, 0), (-.078, .118, 0)], [.010, .012, .004], "gold", melt=.005, flat=((0, 0, 1), .34))
    for s in (-1, 1):
        m.bead((.064, .216, .0225 * s), (.0100, .0105, .0050), "foam", sides=11)
        m.bead((.066, .217, .0258 * s), (.0064, .0070, .0038), "ink", sides=9)
        m.bead((.0685, .2205, .0286 * s), .0022, "shine", sides=5)
        m.tube([(.030, .196, .0265 * s), (.046, .178, .0300 * s), (.050, .156, .0240 * s)], [.0014, .0036, .0014], "light", sides=5)
        for x, y, turn in ((.012, .172, 200), (-.012, .176, 188), (-.010, .152, 188), (-.034, .172, 160), (-.036, .150, 166)):
            c, n = np.cos(np.radians(turn)), np.sin(np.radians(turn))
            deep = .0285 - 5.0 * (x + .002) ** 2 - 9.0 * (y - .158) ** 2
            m.tube([(x + (a * c - b * n) * .0090, y + (a * n + b * c) * .0090, deep * s) for a, b in ((.4, -1.0), (.9, 0), (.4, 1.0))], [.0010, .0023, .0010], "light", sides=5)
        m.rope([(.030, .160, .026 * s), (.016, .146, .046 * s), (-.004, .138, .062 * s)], [.010, .014, .004], "gold", melt=.005, flat=((.6, 1, 0), .45))
    return m


def board():
    """The board beside the fishing shop where cats pin their wishes: a little roof with a wooden fish on it."""
    m = Model("fishing_board", cell=.0130, tris=3400, paints={"wood": WOOD, "dark": DARK, "cork": ("d9b77c", "b18a55"), "roof": ("6f93b0", "4a6c88"), "fish": RED, "light": ("fff0c8", "e0c48c"), "ink": INK, "stone": ("cfc6a4", "9d9476")})
    for s in (-1, 1):
        m.roll((.655 * s, -.06, .01), (.650 * s, 1.60, .01), .046, .042, "wood", melt=.006)
        m.ball((.655 * s, .02, .01), (.105, .060, .095), "stone", melt=.012)
        m.ball((.655 * s + .085, .005, -.065), (.060, .042, .055), "stone", melt=.010)
        # A crooked strut under the roof.
        m.rope([(.645 * s, 1.30, .01), (.560 * s, 1.42, .01), (.430 * s, 1.50, .01)], [.022, .020, .022], "wood", melt=.010)
    # The frame and the cork in it.
    m.slab((0, .985, .0), (1.28, .80, .070), "wood", soft=.014, melt=.004)
    m.slab((0, .985, -.040), (1.14, .66, .040), None, soft=.006, how="cut", melt=.002)
    m.slab((0, .985, -.030), (1.12, .64, .060), "cork", soft=.004, how="paint")
    m.roll((-.690, .592, -.012), (.690, .600, -.012), .030, .028, "dark", melt=.006)
    # The roof: boards, a little bent with age.
    for s in (-1, 1):
        for k in range(3):
            y0, y1 = 1.745 - .068 * k, 1.665 - .068 * k
            x0, x1 = .235 * k, .235 * k + .275
            m.slab(((x0 + x1) * .5 * s, (y0 + y1) * .5 + .012 - .004 * k, .01), (.315, .036, .40 + .028 * (k % 2)), "roof", soft=.010, turn=(0, 0, (-14 - 1.5 * k) * s), melt=.0)
    m.roll((0, 1.752, -.185), (0, 1.752, .205), .034, .034, "dark", melt=.006)
    # The wooden fish on the ridge.
    m.roll((-.02, 1.76, -.01), (-.02, 1.84, -.01), .014, .014, "dark", melt=.004)
    m.ball((-.03, 1.905, -.01), (.170, .080, .042), "fish", melt=.004)
    m.ball((-.05, 1.872, -.01), (.130, .046, .050), "light", how="paint")
    for s in (-1, 1):
        m.rope([(.110, 1.905, -.01), (.170, 1.905 + .045 * s, -.01), (.222, 1.905 + .082 * s, -.01)], [.026, .036, .012], "fish", melt=.012, flat=((0, 0, 1), .5))
    m.rope([(-.06, 1.975, -.01), (.0, 2.016, -.01), (.055, 1.985, -.01)], [.014, .024, .010], "fish", melt=.010, flat=((0, 0, 1), .6))
    for z in (-.052, .032):
        m.bead((-.115, 1.925, z), (.020, .022, .012), "light", sides=10)
        m.bead((-.118, 1.925, z + (-.007 if z < 0 else .007)), (.011, .013, .008), "ink", sides=8)
        for x in (-.035, .02, .07):
            m.tube([(x, 1.945, z + (-.004 if z < 0 else .004)), (x + .014, 1.915, z + (-.005 if z < 0 else .005)), (x, 1.885, z + (-.004 if z < 0 else .004))], [.003, .0062, .003], "light", sides=5)
    m.tube([(-.198, 1.895, -.026), (-.180, 1.888, -.045), (-.160, 1.892, -.052)], [.003, .005, .003], "ink", sides=5)
    return m


# ------------------------------------------------------------ the contest at the lake

def number(m, k, at, size, paint):
    """1, 2 or 3, painted with a thick brush on something that faces -Z (seen from there, x grows to the left)."""
    line = {1: [(-.34, .52), (.10, 1.0), (.10, .5), (.08, -.95)],
            2: [(-.55, .55), (-.30, .98), (.30, .98), (.50, .50), (.20, .0), (-.55, -.88), (.0, -.90), (.62, -.86)],
            3: [(-.50, .80), (.0, 1.02), (.46, .66), (.30, .18), (-.10, .06), (.40, -.10), (.52, -.60), (.05, -1.0), (-.55, -.74)]}[k]
    m.tube([(at[0] - x * size, at[1] + y * size, at[2]) for x, y in line], [size * .20] + [size * .25] * (len(line) - 2) + [size * .18], paint, sides=6)


def podium():
    """Where the three best stand: the middle step is the highest, the second is on the left as one sees it, the third on the right."""
    m = Model("fishing_podium", cell=.0150, tris=3600, paints={"wood": WOOD, "dark": DARK, "top": ("c08a5a", "8a5a3c"), "red": RED, "first": GOLD, "second": ("d9dfe2", "93a1ad"), "third": ("d99a62", "a5653c"), "ink": INK})
    for k, x, high, disc in ((1, 0, .46, "first"), (2, .66, .31, "second"), (3, -.66, .19, "third")):
        deep = .62 if k == 1 else .56
        m.slab((x, high * .5 - .09, .0), (.64, high + .18, deep), "wood", soft=.018, melt=.0)
        # The boards of the top hang a little over.
        for z in (-1, 0, 1):
            m.slab((x + .006 * z, high + .006, z * deep * .335), (.70, .036, deep * .335 - .008), "top", soft=.012, melt=.0)
        # A runner of red cloth that hangs over the front edge.
        m.slab((x, high + .024, -.02), (.34, .016, deep * .80), "red", soft=.010, melt=.004)
        m.roll((x - .155, high + .012, -deep * .5 - .026), (x + .155, high + .012, -deep * .5 - .026), .020, .020, "red", melt=.004)
        drop = min(.10, high * .42)
        m.slab((x, high - drop * .5, -deep * .5 - .032), (.33, drop, .018), "red", soft=.008, melt=.004)
        # Corner posts.
        for s in (-1, 1):
            m.roll((x + .295 * s, -.16, -deep * .5 + .004), (x + .295 * s, high - .015, -deep * .5 + .004), .026, .024, "dark", melt=.004)
        r = {1: .098, 2: .078, 3: .062}[k]
        y = {1: .175, 2: .112, 3: .064}[k]
        m.ball((x, y, -deep * .5 - .010), (r, r, .022), disc, melt=.0)
        number(m, k, (x, y, -deep * .5 - .031), r * .60, "ink")
    m.mark("first", (0, .478, 0))
    m.mark("second", (.66, .328, 0))
    m.mark("third", (-.66, .208, 0))
    return m


def perch():
    """Where a cat sits and fishes: a stump with a cushion, a forked stick for the rod, a bucket. The water is toward -Z."""
    m = Model("fishing_perch", cell=.0108, tris=3000, paints={"bark": ("8a5d43", "5b3a2c"), "cut": ("e6c48e", "b98f5c"), "cushion": RED, "wood": WOOD, "bucket": ("6f93b0", "4a6c88"), "metal": METAL, "dark": ("3c4a5c", "28323f"), "light": CREAM})
    m.drum((0, -.05, .02), (0, .215, .02), .185, .165, "bark", soft=.014, melt=.0)
    for a in range(7):
        t = a * 2 * np.pi / 7 + .3
        c, n = np.cos(t), np.sin(t)
        m.rope([(.160 * c, .18, .02 + .160 * n), (.176 * c, .09, .02 + .176 * n), (.215 * c, -.02, .02 + .215 * n)], [.022, .026, .032], "bark", melt=.026)
    m.ball((0, .222, .02), (.158, .016, .158), "cut", melt=.004)
    # A cushion, buttoned in the middle.
    m.ball((0, .254, .02), (.160, .042, .150), "cushion", melt=.004)
    m.ball((0, .300, .02), (.034, .020, .034), "cushion", how="cut", melt=.030)
    m.bead((0, .284, .02), (.013, .007, .013), "light", sides=9)
    for a in range(4):
        t = np.pi * .25 + a * np.pi * .5
        m.ball((.143 * np.cos(t), .250, .02 + .135 * np.sin(t)), (.022, .020, .022), "cushion", melt=.012)
    # The forked stick.
    m.rope([(.200, -.08, -.330), (.203, .10, -.326), (.198, .235, -.330)], [.017, .016, .015], "wood", melt=.006)
    m.rope([(.198, .225, -.330), (.228, .275, -.333), (.232, .330, -.336)], [.015, .013, .010], "wood", melt=.010)
    m.rope([(.198, .225, -.330), (.170, .270, -.327), (.163, .318, -.324)], [.015, .013, .010], "wood", melt=.010)
    # The bucket.
    b = (-.330, .0, -.060)
    m.drum((b[0], -.012, b[2]), (b[0], .178, b[2]), .094, .118, "bucket", soft=.008, melt=.0)
    m.drum((b[0], .050, b[2]), (b[0], .30, b[2]), .092, .108, "dark", soft=.004, how="cut", melt=.002)
    m.ring((b[0], .180, b[2]), .117, .0105, "metal", melt=.003)
    m.ring((b[0], .062, b[2]), .101, .0072, "metal", melt=.003)
    m.tube([(b[0] + .118 * np.cos(t), .180 + .150 * np.sin(t) * .55, b[2] + .118 * np.sin(t) * .92) for t in np.linspace(0, np.pi, 9)], [.0052] * 9, "metal", sides=6, per=2)
    m.mark("seat", (0, .292, .02))
    m.mark("fork", (.198, .262, -.330))
    m.mark("bucket", (b[0], .110, b[2]))
    return m


def crate():
    """The box the referee sits on, with a fish painted on its front."""
    m = Model("fishing_crate", cell=.0125, tris=1900, paints={"wood": ("b98352", "7f5438"), "dark": DARK, "fish": ("6f93b0", "4a6c88"), "ink": INK, "top": RED})
    m.slab((0, .19, 0), (.56, .40, .46), "wood", soft=.014, melt=.0)
    for y in (.075, .205, .325):
        m.slab((0, y + .062, -.236), (.60, .007, .016), None, soft=.002, how="cut", melt=.002)
    for x in (-1, 1):
        for z in (-1, 1):
            m.slab((.262 * x, .19, .220 * z), (.060, .42, .050), "dark", soft=.010, melt=.0)
    m.ball((0, .402, .0), (.205, .038, .175), "top", melt=.004)
    m.ball((0, .446, .0), (.036, .022, .036), "top", how="cut", melt=.030)
    m.ball((-.025, .185, -.236), (.118, .062, .020), "fish", how="paint")
    m.tube([(.070, .185, -.238), (.135, .235, -.238)], [.012, .022], "fish", sides=6)
    m.tube([(.070, .185, -.238), (.135, .135, -.238)], [.012, .022], "fish", sides=6)
    m.bead((-.095, .200, -.236), (.010, .012, .006), "ink", sides=9)
    m.mark("seat", (0, .436, .0))
    return m


def banner():
    """Two poles with a cloth between them; the word is written on it by the game (scripts/fishing_contest.gd)."""
    m = Model("fishing_banner", cell=.0165, tris=3000, paints={"wood": WOOD, "dark": DARK, "cloth": CREAM, "edge": RED, "ball": GOLD, "stone": ("cfc6a4", "9d9476")})
    for s in (-1, 1):
        m.roll((1.36 * s, -.10, 0), (1.34 * s, 2.36, 0), .046, .038, "wood", melt=.004)
        m.ball((1.34 * s, 2.40, 0), (.064, .064, .064), "ball", melt=.004)
        m.ball((1.36 * s, .02, 0), (.13, .066, .12), "stone", melt=.012)
        m.ball((1.36 * s + .10 * s, .0, -.07), (.075, .05, .07), "stone", melt=.012)
        for y in (2.215, 1.74):
            m.ring((1.345 * s, y, 0), .047, .012, "edge", melt=.004)
            m.rope([(1.30 * s, y, 0), (1.22 * s, y - .012, 0)], .010, "edge", melt=.004)
    # The cloth hangs a little in the middle.
    n = 13
    for k in range(n):
        x = -1.2 + 2.4 * (k + .5) / n
        sag = .075 * (1 - (x / 1.2) ** 2)
        lean = -.14 * x * 57.3 / 1.2 * -.9
        m.slab((x, 1.975 - sag, .012 * np.sin(k * 1.4)), (2.4 / n + .05, .50, .030), "cloth", soft=.008, melt=.012, turn=(0, 0, lean))
        for y, thick in ((2.205, .046), (1.745, .046)):
            m.slab((x, y - sag, .012 * np.sin(k * 1.4)), (2.4 / n + .05, thick, .040), "edge", soft=.008, melt=.010, turn=(0, 0, lean))
    m.mark("word", (0, 1.912, -.034))
    return m


def pole():
    """One more pole like those of the banner, for a string of flags."""
    m = Model("fishing_pole", cell=.0150, tris=700, paints={"wood": WOOD, "ball": GOLD, "stone": ("cfc6a4", "9d9476"), "edge": RED})
    m.roll((0, -.10, 0), (.03, 2.06, 0), .044, .034, "wood", melt=.004)
    m.ball((.03, 2.10, 0), (.058, .058, .058), "ball", melt=.004)
    m.ball((0, .02, 0), (.12, .062, .11), "stone", melt=.012)
    m.ball((-.09, .0, -.07), (.07, .046, .066), "stone", melt=.012)
    m.ring((.028, 1.96, 0), .043, .011, "edge", melt=.004)
    m.mark("top", (.028, 1.96, 0))
    return m


def tails():
    """Fish with their heads in the bucket: three tails that look out."""
    m = Model("fishing_tails", cell=.0085, tris=1300, paints={"blue": ("8fb4cf", "5c83a4"), "red": ("e8866a", "b8564a"), "green": ("a5c078", "71904e"), "pale": CREAM})
    for x, z, way, high, paint in ((-.036, .012, -12, .150, "blue"), (.040, -.022, 14, .118, "red"), (.006, .046, 3, .185, "green")):
        c, n = np.cos(np.radians(way)), np.sin(np.radians(way))
        at = lambda up, out=0.0: (x + n * up + c * out, up * c - n * out, z)
        m.rope([at(-.060), at(high * .45), at(high * .82)], [.044, .034, .016], paint, melt=.006, flat=((0, 0, 1), .62))
        for s in (-1, 1):
            m.rope([at(high * .78), at(high * 1.02, .030 * s), at(high * 1.30, .052 * s)], [.014, .020, .007], paint, melt=.010, flat=((0, 0, 1), .42))
    return m


def whistle():
    """The whistle of the referee, on a red ribbon. The ribbon goes round the neck: its middle is at 0."""
    m = Model("fishing_whistle", cell=.0036, tris=900, paints={"brass": GOLD, "dark": ("5e4420", "3f2d17"), "ribbon": RED, "light": ("fff3c0", "f1cf74")})
    m.drum((-.011, -.052, 0), (.011, -.052, 0), .0185, .0185, "brass", soft=.004, melt=.0)
    m.slab((0, -.0385, -.022), (.0215, .0145, .034), "brass", soft=.004, melt=.004)
    m.slab((0, -.034, -.010), (.0135, .014, .0085), "dark", soft=.002, melt=.001, how="cut")
    m.ring((0, -.030, .012), .0070, .0022, "brass", melt=.001, turn=(0, 0, 90))
    m.bead((.0118, -.052, 0), (.0022, .010, .010), "light", sides=10)
    for s in (-1, 1):
        m.tube([(0, -.026, .012), (.016 * s, .004, .010), (.038 * s, .034, .012)], [.0040, .0044, .0040], "ribbon", sides=5)
    return m


MODELS = {"fishing_podium": podium, "fishing_pole": pole, "fishing_crate": crate, "fishing_banner": banner, "fishing_perch": perch, "fishing_tails": tails, "fishing_whistle": whistle, "fishing_board": board, "fishing_boot": boot, "fishing_frog": frog, "fishing_frog_leap": lambda: frog(True), "fishing_duck": duck, "fishing_shell": shell, "fishing_chest": chest, "fishing_crown": crown,
    "fishing_star": star, "fishing_star_float": lambda: star(False), "fishing_paw": paw, "fishing_berry": berry, "fishing_mushroom": mushroom, "fishing_heart": heart, "fishing_boat": boat,
    "fishing_worm": worm, "fishing_cheese": cheese, "fishing_shrimp": shrimp, "fishing_moon": moon, "fishing_magnet": magnet, "fishing_feather": feather,
    "fishing_spoon": lambda: spoon("fishing_spoon", ("d9dfe2", "93a1ad"), RED), "fishing_gold": lambda: spoon("fishing_gold", ("fbd65f", "cc9430"), ("fff6cf", "e9bf5c")), "fishing_trophy": trophy}
