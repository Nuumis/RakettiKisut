"""The market and the village: barrels, crates, sacks, carts, umbrellas, pots, posts, the well."""
import numpy as np

from prop_kit import (BRASS, COFFEE, CRUST, DARK, DENIM, GINGER, HONEY, IRON, LEAF, LEMON, MOSS, PALE, PINK, PLUM, Prop, RED, ROCK, ROCK2, ROCK3, ROPE, ROSE,
                      SAND, SOIL, STRAW, TURF, WHITE, WICKER, WICKER2, WILLOW, WOOD, WOOD2, WOOD3, YELLOW, curve, ellipse, heart, smooth, unit)
from props_food import BLUE, CABBAGE, CARROT, GREEN, STEEL, apple, cabbage, pear, strawberry

ZINC = ("b9bdb4", "868b86")
CLAY_ = ("cf7a4e", "a0532f")
CLAY2 = ("dd9166", "ae6742")


# ---- barrels

def _barrel_side(m, tall, belly, end, staves=12):
    """The staves of a barrel, each bulging a little for itself, in three browns."""
    names = ["wood", "wood2", "wood", "wood3"]
    gap = .10
    for i in range(staves):
        a0, a1 = (i + gap / 2) / staves * 2 * np.pi, (i + 1 - gap / 2) / staves * 2 * np.pi
        top = tall + m.rng.uniform(-.006, .006)

        def at(u, v, a0=a0, a1=a1, top=top):
            t = 2 * v - 1
            r = end + (belly - end) * (1 - t * t) + .006 * np.sin(u * np.pi)
            a = a0 + (a1 - a0) * u
            return (np.sin(a) * r, v * top, np.cos(a) * r)
        m.sheet(at, 2, 5, names[(i * 3) % 4], thick=.022, under=False, rim=False, crease=50)
        # (its thickness shows at the top)
        edge = [np.array(at(u, 1)) for u in (0, .5, 1)]
        inner = [p * (1 - .022 / end, 1, 1 - .022 / end) for p in edge]
        m.poly(edge + inner, [(0, 1, 4, 3), (1, 2, 5, 4)], names[(i * 3) % 4], 50, away=(0, 0, 0))
        far = edge[1] * (3, 1, 3)
        m.poly(inner + [p - (0, .030, 0) for p in inner], [(0, 1, 4, 3), (1, 2, 5, 4)], names[(i * 3) % 4], 50, away=far)
    # Between the staves one looks at the dark inside, whose corners lie just behind the gaps.
    m.lathe([(end + (belly - end) * (1 - (2 * v - 1) ** 2) - .002, v * tall - (.006 if v == 1 else 0)) for v in (0, .2, .4, .6, .8, 1)] + [(end - .019, tall - .006)], "dark", sides=staves, closed=False)


def _laid(m, rings, r, paint, stem, leaf=(), lean=26):
    """Apples laid in rings: ((how many, how far from the middle, how high), ...), each `r` in radius, a little tipped every way."""
    k = 0
    for j, (many, far, y) in enumerate(rings):
        for i in range(many):
            a = (i + .5 * (j % 2)) / many * 2 * np.pi + .35
            apple(m, (np.sin(a) * far, y + m.rng.uniform(-.005, .005), np.cos(a) * far), r * m.rng.uniform(.95, 1.05), paint(k), stem, leaf="leaf" if k in leaf else None,
                  turn=(m.rng.uniform(-lean, lean), 97 * k, m.rng.uniform(-lean, lean)), sides=8, heap=True)
            k += 1


def _hoops(m, tall, belly, end, at, paint="iron", wide=.032, staves=12):
    """Iron hoops that lie close to the staves."""
    def r(y):
        t = 2 * y / tall - 1
        return end + (belly - end) * (1 - t * t) + .003
    for v in at:
        y, h = v * tall, wide / 2
        # (one looks at it from above: its lower edge is not there)
        m.lathe([(r(y - h) + .004, y - h), (r(y + h) + .005, y + h - .003), (r(y + h) - .004, y + h)], paint, sides=staves * 2, folds=staves, deep=.011, phase=np.pi, crease=30, closed=False)


def barrel(what=""):
    paints = {"wood": WOOD, "wood2": WOOD2, "wood3": WOOD3, "dark": COFFEE, "iron": IRON}
    if what == "apples":
        paints.update({"red": RED, "leaf": GREEN})
    elif what == "water":
        paints.update({"water": ("66bd9f", "3f9079"), "duck": YELLOW, "red": GINGER})
    else:
        paints["end"] = HONEY
    m = Prop("barrel" + ("_" + what if what else ""), paints)
    tall, belly, end = .62, .265, .215
    _barrel_side(m, tall, belly, end)
    _hoops(m, tall, belly, end, (.09, .30, .70, .91))
    m.lathe([(end - .0205, tall - .006), (end - .012, tall - .16)], "dark", sides=24, closed=False, inner=True)
    if what == "":
        # The lid lies a little below the edge: three boards.
        for i, z in enumerate((-.128, 0, .128)):
            half = np.sqrt(max((end - .014) ** 2 - (abs(z) - .02) ** 2, .01))
            a, b = z - .062, z + .062
            ha, hb = np.sqrt(max((end - .016) ** 2 - a * a, 0)), np.sqrt(max((end - .016) ** 2 - b * b, 0))
            pts = [(-ha, a), (-half, z), (-hb, b), (hb, b), (half, z), (ha, a)]
            m.cut([(x, -y) for x, y in pts], .02, ("wood3", "end", "wood2")[i], at=(0, tall - .032, 0), turn=(-90, 0, 0), edge=.004, back=False)
        m.dome((.07, tall - .024, .02), .022, .012, "dark", sides=8, rows=1)
        m.lathe([(0, .014), (end - .004, .014)], "wood3", sides=16, closed=False)      # (its bottom: some barrels lie on their side)
    else:
        if what == "apples":
            m.lathe([(end - .010, tall - .15), (.10, tall - .10), (0, tall - .09)], "dark", sides=14, closed=False)
            _laid(m, ((9, .150, tall - .115), (5, .078, tall - .078), (1, 0, tall - .030)), .0465, lambda k: "leaf" if k in (2, 3, 11) else "red", "dark")
        else:
            m.lathe([(end - .016, tall - .075), (0, tall - .072)], "water", sides=16, closed=False)
            # A rubber duck sails in it.
            with m.put((.03, tall - .072, -.02), turn=(0, 35, 0), scale=1.35):
                m.lathe([(0, -.012), (.034, -.006), (.045, .012), (.038, .030), (.018, .040), (0, .042)], "duck", sides=10, flat=1.32, crease=75)
                m.poly([(-.016, .030, .044), (.016, .030, .044), (0, .046, .074), (0, .014, .052)], [(0, 1, 2), (1, 0, 3), (0, 2, 3), (2, 1, 3)], "duck", 80, closed=True)
                m.bead((0, .066, -.032), (.026, .025, .026), "duck", sides=9)
                m.poly([(-.012, .063, -.053), (.012, .063, -.053), (0, .067, -.076), (0, .056, -.055)], [(0, 1, 2), (1, 0, 3), (0, 2, 3), (2, 1, 3)], "red", 50, closed=True)
                for s in (-1, 1):
                    m.bead((.0165 * s, .074, -.049), .0042, "dark", sides=6)
    m.wonky(.004)
    m.solid_post((0, 0, 0), .26, .62)
    m.marks["radius"] = [.3]
    return m


# ---- crates

def _crate(m, w=.46, d=.32, h=.235, sign=True):
    """A crate of thin boards, open above."""
    t = .013
    for s in (-1, 1):
        for k in range(3):
            y = .042 + k * .076
            paint = ("wood", "wood2", "wood3")[(k + (s > 0)) % 3]
            jig = m.rng.uniform(-.004, .004, 4)
            m.beam([(-w / 2 + jig[0], y + jig[2] * .5, d / 2 * s), (w / 2 + jig[1], y + jig[3] * .5, d / 2 * s)], .064, t, paint, across=(0, 1, 0), edge=.004, plain=True, end="end")
            m.beam([(w / 2 * s - t * .5 * s, y + .004, -d / 2 + t / 2), (w / 2 * s - t * .5 * s, y + .002, d / 2 - t / 2)], .064, t, ("wood2", "wood", "wood2")[k], across=(0, 1, 0), edge=0)
        for q in (-1, 1):
            m.beam([((w / 2 - .028) * s, .006, (d / 2 - .021) * q), ((w / 2 - .028) * s, h - .004, (d / 2 - .021) * q)], .030, .028, "wood3", across=(1, 0, 0), edge=0, end="end")
            for k in range(3):
                m.dome(((w / 2 - .028) * s, .042 + k * .076, (d / 2 + t / 2) * q), .0055, .003, "dark", sides=5, rows=1, turn=(90 * q, 0, 0))
    m.board((0, .012, 0), (w - .03, .012, d - .02), "wood3", edge=0)
    if sign:
        # A paw, burnt into the front.
        z = -d / 2 - t / 2 - .0025
        m.spot((0, .106, z), .046, .038, "dark", up=(0, 0, -1), sides=9)
        for x, y in ((-.028, .135), (-.010, .146), (.010, .146), (.028, .135)):
            m.spot((x, y, z), .015, .020, "dark", up=(0, 0, -1), sides=7)
    m.solid_box((0, h / 2, 0), (w, h, d))
    m.marks["radius"] = [.3]


CRATE = {"wood": HONEY, "wood2": WOOD2, "wood3": WOOD, "end": PALE, "dark": DARK}


def crate():
    m = Prop("crate", dict(CRATE))
    _crate(m)
    m.wonky(.003)
    return m


def crate_apples():
    m = Prop("crate_apples", {**CRATE, "red": RED, "green": GREEN, "leaf": LEAF})
    _crate(m)
    m.board((0, .13, 0), (.43, .02, .29), "dark", edge=0)
    k = 0
    for row, many in ((-1, 5), (0, 4), (1, 5)):
        for i in range(many):
            x = (i - (many - 1) / 2) * .083
            y = .160 + m.rng.uniform(-.006, .010) + (.012 if row == 0 else 0)
            apple(m, (x, y, row * .088), .0445, "green" if k in (3, 8, 12) else "red", "dark", leaf="leaf" if k in (1, 6, 10) else None, turn=(m.rng.uniform(-35, 35), 70 * k, m.rng.uniform(-35, 35)), sides=7, heap=True)
            k += 1
    m.wonky(.003)
    m.marks["top"] = [0, .25, 0]
    return m


def fish(m, at, turn, long, back, belly, fin, eye="dark", scale=1.0, whole=False):
    """A fish that lies on its side, `long` metres: its head toward -Z and its back toward -X. `whole`: one can see its other side too."""
    with m.put(at, turn, scale * long):
        # (along, back, belly, how thick)
        rows = [(-.500, .010, .012, .012), (-.455, .055, .060, .050), (-.360, .105, .105, .082), (-.200, .135, .135, .100), (-.020, .125, .125, .092), (.150, .080, .078, .062),
                (.280, .038, .038, .036), (.345, .030, .030, .022)]
        points, faces, paints = [], [], []
        for z, up, down, h in rows:
            mid = .012
            points += [(-up, 0, z), (-up * .62, h * .74, z), (mid, h, z), (down * .66, h * .70, z), (down, 0, z)]
        for j in range(len(rows) - 1):
            for k in range(4):
                a = j * 5 + k
                faces.append((a, a + 1, a + 6, a + 5))
                paints.append(back if k < 2 else belly)
        m.poly(points, faces, paints, 62, away=(0, -.4, 0))
        if whole:
            m.poly([(x, -y * .85, z) for x, y, z in points], faces, paints, 62, away=(0, .4, 0))
            m.spot((-.030, -.060, -.392), .060, .060, belly, up=(-.15, -1, -.45), sides=8, lift=.012)
            m.spot((-.030, -.062, -.394), .034, .034, eye, up=(-.15, -1, -.45), sides=7, lift=.018)
        # tail, fins, eye, gill, and the smile
        t = .016
        for q in ([(-.030, .325), (-.150, .520), (-.055, .468), (.0, .452), (.055, .468), (.150, .520), (.030, .325)],
                  [(-.115, -.260), (-.200, -.130), (-.190, .010), (-.110, .070)], [(.110, -.120), (.185, -.010), (.105, .050)]):
            m.poly([(x, t, z) for x, z in q], [tuple(range(len(q)))], fin, 20, away=(0, -1, 0))
            if whole:
                m.poly([(x, t - .02, z) for x, z in q], [tuple(range(len(q)))], fin, 20, away=(0, 1, 0))
        m.poly([(.020, .099, -.150), (.100, .090, -.050), (.045, .101, -.010)], [(0, 1, 2)], fin, 20, away=(0, -1, 0))
        m.spot((-.030, .072, -.392), .060, .060, belly, up=(-.15, 1, -.45), sides=8, lift=.012)
        m.spot((-.030, .074, -.394), .034, .034, eye, up=(-.15, 1, -.45), sides=7, lift=.018)
        m.ribbon([(-.070, .072, -.265), (-.020, .096, -.238), (.040, .093, -.245), (.080, .060, -.275)], .014, fin, up=(0, 1, 0), lift=.010)


def crate_fish():
    m = Prop("crate_fish", {"wood": HONEY, "wood2": WOOD2, "wood3": WOOD, "dark": DARK, "end": PALE, "ice": ("e8f3ea", "a9cbc6"), "blue": ("7d9fb8", "4f7391"), "rose": ("ee9a86", "c26a62")})
    _crate(m)
    # Broken ice, and four fish that lie on it side by side and look out of the crate.
    m.board((0, .150, 0), (.43, .05, .29), "ice", edge=0)
    for k in range(34):
        x, z = m.rng.uniform(-.195, .195), m.rng.uniform(-.128, .128)
        r = m.rng.uniform(.016, .030)
        with m.put((x, .172, z), turn=(m.rng.uniform(-30, 30), m.rng.uniform(0, 90), m.rng.uniform(-30, 30))):
            m.pillow([(-r, 0, r), (r, 0, r), (r * .9, 0, -r), (-r, 0, -r * .8)], r, "ice", soft=.30, round_=False)
    for i, x in enumerate((-.142, -.046, .048, .146)):
        blue = i % 2 == 0
        fish(m, (x, .226, .006 + .012 * (-1) ** i), (-17, (4, -5, 7, -3)[i], -10), .330, "blue" if blue else "rose", "end" if not blue else "ice", "blue" if blue else "rose", whole=True)
    m.wonky(.003)
    m.marks["top"] = [0, .24, 0]
    return m


def crate_cabbages():
    m = Prop("crate_cabbages", {**{k: v for k, v in CRATE.items() if k != "end"}, "end": PALE, "green": CABBAGE["green"], "heart": CABBAGE["heart"], "vein": CABBAGE["vein"]})
    _crate(m)
    m.board((0, .10, 0), (.43, .02, .29), "dark", edge=0)
    for i, (x, z, r) in enumerate(((-.130, -.046, .076), (.004, -.050, .075), (.130, -.046, .076), (-.070, .054, .075), (.070, .055, .076))):
        cabbage(m, (x, .134 + .014 * (i % 2), z), r, (-16, 26 * (i % 3) - 26, m.rng.uniform(-10, 10)), leaves=6, spread=.80, heap=True)
    m.wonky(.003)
    m.marks["top"] = [0, .25, 0]
    return m


def bottle(m, at, r, glass, cap, label, turn=(0, 0, 0), sides=9, sign=None, heap=False):
    with m.put(at, turn):
        m.lathe([(r * .9, 0), (r, .02 * r), (r, 4.1 * r), (r * .82, 5.0 * r), (r * .36, 5.9 * r), (r * .36, 6.9 * r)][1 if heap else 0:], glass, sides=sides, crease=45, closed=False)
        m.lathe([(r * .46, 6.75 * r), (r * .44, 7.45 * r), (0, 7.60 * r)], cap, sides=7, crease=45, closed=False)
        m.lathe([(r * 1.03, 1.3 * r), (r * 1.03, 3.3 * r)], label, sides=sides, closed=False)
        if sign:
            m.spot((0, 2.3 * r, -r * 1.03), r * .9, r * .9, sign, up=(0, 0, -1), sides=7, lift=.0015)


def crate_bottles():
    m = Prop("crate_bottles", {"wood": HONEY, "wood2": WOOD2, "wood3": WOOD, "dark": DARK, "end": LEMON, "red": ("d8434a", "a02a36"), "green": TURF, "yellow": YELLOW})
    _crate(m)
    kinds = (("red", "yellow", "red"), ("yellow", "red", "yellow"), ("green", "yellow", "green"))
    for i in range(8):
        x, z = ((i % 4) - 1.5) * .100, (-.068 if i < 4 else .068)
        glass, cap, sign = kinds[(i * 2 + i // 4) % 3]
        bottle(m, (x, .020, z), .0405, glass, cap, "end", (m.rng.uniform(-3, 3), m.rng.uniform(-25, 25), m.rng.uniform(-3, 3)), sign=sign, heap=True)
    # Straw between them.
    for k in range(18):
        x, z = m.rng.uniform(-.2, .2), m.rng.uniform(-.13, .13)
        a = m.rng.uniform(0, np.pi)
        d = np.array([np.cos(a), .25, np.sin(a)]) * .035
        c = np.array([x, .215, z])
        m.cord([c - d, c + d], .0032, "yellow", sides=3, per=1, ends=False)
    m.wonky(.003)
    m.marks["top"] = [0, .24, 0]
    return m


# ---- sacks and baskets

def sack():
    """A full sack with a patch, tied with a string."""
    m = Prop("sack", {"cloth": SAND, "fold": ("dcc88f", "b9a36e"), "rope": RED, "patch": WILLOW, "stitch": WOOD}, cell=.012, tris=620)
    m.ball((0, .150, 0), (.175, .150, .140), "cloth")
    m.slab((0, .045, 0), (.31, .09, .24), "cloth", soft=.045, melt=.06)
    m.ball((.03, .245, -.005), (.125, .110, .100), "cloth", melt=.06)
    m.roll((.03, .33, 0), (.032, .385, 0), .058, .036, "cloth", melt=.05)
    for a, x in ((.3, .085), (1.5, -.02), (2.6, -.075), (3.9, -.02), (5.2, .09)):
        c = np.array([np.sin(a), 0, np.cos(a)])
        m.roll(c * .045 + (.032, .375, 0), c * .150 + (.02, .240, 0), .011, .003, None, how="cut", melt=.020)
    m.slab((0, -.05, 0), (.8, .1, .8), None, how="cut", melt=.0, soft=.001)
    # Its collar stands up above the string.
    m.lathe([(.034, .378), (.040, .396), (.066, .432), (.072, .438), (.060, .430), (.030, .398), (0, .392)], "cloth", at=(.032, 0, 0), sides=18, folds=6, deep=[.05, .10, .22, .22, .20, .1, 0], crease=60, closed=False)
    m.hoop((.032, .384, 0), .040, .0100, "rope", turn=(4, 0, -5), sides=12, round_=4)
    m.cord([(.030, .384, -.045), (.012, .372, -.066), (.004, .335, -.090)], [.0072, .0062, .008], "rope", sides=4, per=2)
    m.cord([(.036, .384, -.045), (.058, .368, -.066), (.064, .345, -.084)], [.0072, .0062, .008], "rope", sides=4, per=2)
    m.slab((-.062, .150, -.13), (.085, .080, .10), "patch", how="paint", melt=0, turn=(0, 0, 9), soft=.006)
    m.solid_post((0, 0, 0), .16, .36)
    m.marks["radius"] = [.2]
    return m


def sack_open(what):
    """An open sack with a rolled edge; flour or grain in it, and a wooden scoop."""
    m = Prop("sack_" + what, {"cloth": SAND, "in": ("d3bd84", "ab9462"), "fill": WHITE if what == "flour" else ("e8b04e", "b98230"), "wood": WOOD2, "end": PALE, "mark": RED if what == "flour" else TURF})
    lean = [(.115, .0), (.150, .015), (.172, .070), (.170, .140), (.158, .200), (.158, .240)]
    m.lathe(lean, "cloth", sides=20, folds=5, deep=[.03, .03, .025, .03, .035, .03], crease=70, closed=False, calm=.5)
    m.lathe([(.156, .228), (.176, .236), (.184, .254), (.176, .272), (.160, .274), (.146, .258), (.142, .230)], "cloth", sides=20, folds=5, deep=[.03, .04, .045, .04, .035, .03, .03], crease=75, closed=False)
    m.lathe([(.146, .232), (.110, .262), (.060, .292), (0, .305)], "fill", sides=18, folds=3, deep=[0, .05, .08, 0], crease=75, closed=False)
    if what == "grain":
        for k in range(26):
            a, r = k * 2.4, .130 * np.sqrt((k + .5) / 26)
            y = float(np.interp(r, [0, .06, .11, .146], [.305, .292, .262, .232]))
            m.dome((np.sin(a) * r, y, np.cos(a) * r), .009, .006, "end", sides=4, rows=1, turn=(m.rng.uniform(-30, 30), 50 * k, 0))
    # A scoop lies on it, heaped.
    with m.put((.022, .322, -.030), turn=(13, -56, 4), scale=1.12):
        def shell(u, v):
            a = np.radians(180 - 100 + 200 * u)
            r = .037 - .002 * v
            return (np.sin(a) * r, np.cos(a) * r, .046 - .112 * v * (1 - .16 * abs(2 * u - 1) ** 2))
        m.sheet(shell, 7, 2, "wood", thick=.005, under="wood", crease=60)
        m.lathe([(0, -.006), (.0375, -.006), (.0375, .005), (0, .005)], "wood", at=(0, 0, .046), turn=(90, 0, 0), sides=14, crease=30)
        with m.put((0, -.010, -.008), scale=1):
            m.lathe([(.031, .0), (.027, .016), (.013, .030), (0, .033)], "fill", sides=9, folds=3, deep=[0, .06, .1, 0], closed=False, flat=1.45)
        m.cord([(0, 0, .050), (0, .006, .090), (0, .002, .142)], [.0100, .0080, .0125], "wood", sides=7, per=2)
        m.bead((0, .002, .147), (.0145, .0145, .012), "end", sides=8)
    # A mark on its front: an ear of corn.
    face = lambda x, y: (x, y, -np.sqrt(max(float(np.interp(y, [0, .015, .07, .14, .2, .24], [.115, .150, .172, .170, .158, .158])) ** 2 - x * x, 0)) - .0075)
    m.ribbon([face(0, .060), face(.002, .110), face(-.002, .165)], .008, "mark", up=(0, 0, -1), pointed=False)
    for k in range(4):
        for s in (-1, 1):
            c = np.array(face(.012 * s, .112 + .020 * k))
            m.spot(c, .016, .022, "mark", up=(.1 * s, 0, -1), along=(1, .7 * s, 0), sides=6)
    if what == "flour":
        m.lathe([(0, .001), (.055, .002), (.075, .001)], "fill", at=(-.150, 0, -.110), sides=9, folds=3, deep=[0, .12, .12], closed=False)
    m.solid_post((0, 0, 0), .17, .27)
    m.marks["radius"] = [.2]
    return m


def _basket(m, r=.165, h=.155, flat=1.0, sides=20, handles=True):
    m.wicker([(r * .72, 0), (r * .85, h * .16), (r * .92, h * .33), (r * .96, h * .50), (r * .98, h * .67), (r * 1.0, h * .84), (r, h)], "weave", "weave2", sides=sides, bump=.0045, flat=flat, inside="dark")
    m.lathe([(r * .74, .012), (0, .012)], "dark", sides=12, flat=flat, closed=False)
    m.cord([(np.sin(a) * r * 1.02, h + .002, np.cos(a) * r * 1.02 * flat) for a in np.linspace(0, 2 * np.pi, 22)], .0100, "rim", twist="weave", sides=4, per=1, ends=False)
    if handles:
        for s in (-1, 1):
            m.cord([(r * 1.01 * s, h - .01, -.045), (r * 1.16 * s, h + .050, -.030), (r * 1.18 * s, h + .064, 0), (r * 1.16 * s, h + .050, .030), (r * 1.01 * s, h - .01, .045)], .0088, "rim", sides=4, per=2, ends=False)
    m.marks["radius"] = [round(r * 1.25, 2)]


BASKET = {"weave": WICKER, "weave2": WICKER2, "rim": WOOD2, "dark": WOOD3}


def basket():
    m = Prop("basket", {**BASKET, "red": RED, "cream": WHITE})
    _basket(m)
    # A ribbon on one handle.
    m.hoop((.193, .216, 0), .0135, .0055, "red", turn=(90, 0, 0), sides=8, round_=4)
    for s in (-1, 1):
        m.poly([(.196, .208, -.010 * s), (.206, .150, -.026 * s), (.210, .150, -.006 * s)], [(0, 1, 2), (2, 1, 0)], "red")
    m.wonky(.003)
    return m


def basket_apples():
    m = Prop("basket_apples", {**BASKET, "red": RED, "green": GREEN, "leaf": LEAF})
    _basket(m)
    _laid(m, ((8, .112, .092), (4, .055, .138), (1, 0, .190)), .0435, lambda k: "green" if k in (1, 5, 9) else "red", "dark", leaf=(0, 4, 10, 12))
    m.wonky(.003)
    return m


def basket_berries():
    m = Prop("basket_berries", {**BASKET, "red": RED, "blue": BLUE, "blue2": ("6d78ad", "474f80"), "leaf": LEAF})
    _basket(m, .150, .130)
    m.lathe([(.143, .108), (.08, .128), (0, .136)], "blue", sides=14, closed=False, crease=80)
    for k in range(26):
        r = .135 * np.sqrt((k + .4) / 26)
        a = k * 2.4
        m.bead((np.sin(a) * r, .140 - .030 * (r / .135) ** 2, np.cos(a) * r), .0125, "blue2" if k % 3 == 0 else "blue", sides=6)
    for k in range(6):
        a = k * 1.05 + .3
        r = .055 + .045 * (k % 2)
        strawberry(m, (np.sin(a) * r, .150 - .02 * (k % 2), np.cos(a) * r), .021, "red", "leaf", turn=(np.cos(a) * 75, 0, -np.sin(a) * 75), sides=7)
    m.leaf((.02, .150, .02), (.065, .165, .060), .04, "leaf")
    m.wonky(.003)
    return m


def basket_bread():
    m = Prop("basket_bread", {**BASKET, "crust": CRUST, "flour": ("f3d9a2", "d3ae6c"), "cream": WHITE, "red": RED})
    _basket(m, .165, .150)
    # A checked cloth hangs over the edge, and four loaves stand in it.
    cell = .040

    def fn(u, v):
        a = (u - .5) * 4.4
        t = v * 6 * cell
        up, out = min(t, .075), max(t - .075, 0)
        r = .135 + .030 * (up / .075) + .022 * min(out / .02, 1) + .010 * np.sin(a * 5) * out / .1
        return (np.sin(a + np.pi) * r, .085 + up * 1.0 - max(out - .012, 0), np.cos(a + np.pi) * r)
    m.sheet(fn, 16, 6, lambda i, j: "red" if (i // 1 + j) % 2 else "cream", thick=.0, under=None, rim=False, crease=60)
    for x, z, tip, turn, long in ((-.055, .030, -14, 30, .30), (.050, .045, 12, -20, .33), (.010, -.040, 16, 80, .27), (-.030, .085, -8, 140, .25)):
        with m.put((x, .045, z), turn=(tip * .6, turn, tip)):
            m.lathe([(0, 0), (.030, .008), (.038, .05), (.038, long * .72), (.031, long * .92), (.014, long), (0, long + .003)], "crust", sides=9, crease=70, flat=.85)
            for k in range(4):
                y = long * (.42 + .13 * k)
                m.ribbon([(-.026, y, -.0300), (0, y + .016, -.0335), (.024, y + .026, -.0300)], .012, "flour", up=(0, 0, -1), lift=.001)
    m.wonky(.003)
    return m


# ---- stalls and carts

def market_umbrella():
    m = Prop("market_umbrella", {"one": RED, "two": WHITE, "wood": HONEY, "wood2": WOOD2, "rock": ROCK, "brass": BRASS, "trim": LEMON})
    ribs, R, top, low = 8, 1.12, 2.22, 1.84
    m.lathe([(.205, 0), (.215, .015), (.210, .055), (.180, .075), (.060, .085), (.050, .150), (.030, .160)], "rock", sides=16, crease=45, closed=False)
    m.lathe([(.024, .10), (.024, 1.0), (.0225, 2.20)], "wood", sides=8, closed=False)
    m.hoop((0, .158, 0), .030, .010, "brass", sides=9, round_=3)
    per = 3

    def fn(u, v):
        a = u * 2 * np.pi
        f = (u * ribs) % 1.0
        sag = 1 - (2 * f - 1) ** 2
        r = R * (.035 + .965 * v) * (1 - .055 * sag * v)
        y = top - (top - low) * v ** 1.25 - .030 * sag * np.sin(v * np.pi * .7)
        return (np.sin(a) * r, y, np.cos(a) * r)
    m.sheet(fn, ribs * per, 4, lambda i, j: "one" if i // per % 2 == 0 else "two", thick=.005, crease=30, rim=False)
    with m.wind(low - .024, .12, .9):
        # (each tongue hangs from the very edge of the cloth)
        for i in range(ribs * per):
            a, b = (np.array(fn((i + q) / (ribs * per) - (1e-9 if q else 0), 1.0)) * (1.0017, 1, 1.0017) + (0, .0046, 0) for q in (0, 1))
            out = np.array([np.sin((i + .5) / (ribs * per) * 2 * np.pi), 0, np.cos((i + .5) / (ribs * per) * 2 * np.pi)])
            m.scallops(a, b, (0, -.125, 0), 1, ["one" if i // per % 2 == 0 else "two"], trim="trim", out=out * .02, fine=3)
    m.lathe([(.040, top - .012), (.036, top + .010), (.016, top + .022), (.020, top + .040), (.030, top + .058), (.022, top + .078), (0, top + .086)], "brass", sides=9, crease=60, closed=False)
    for s in (-1, 1):
        m.lathe([(.011, 0), (.006, .016), (0, .026)], "brass", at=(.016 * s, top + .074, 0), turn=(0, 0, -18 * s), sides=5, closed=False)
    m.lathe([(.030, 1.70), (.040, 1.715), (.040, 1.745), (.030, 1.76)], "wood2", sides=9, crease=40, closed=False)
    for i in range(ribs):
        a = i / ribs * 2 * np.pi
        d = np.array([np.sin(a), 0, np.cos(a)])
        m.beam([d * .03 + (0, 1.735, 0), d * R * .60 + (0, 1.985, 0)], .016, .012, "wood2", across=np.cross(d, (0, 1, 0)), edge=0)
    m.solid_post((0, 0, 0), .20, .10)
    m.solid_post((0, 0, 0), .05, 2.2)
    m.marks["radius"] = [.35]
    m.marks["tall"] = [1]
    return m


def wheelbarrow(flowers=False):
    paints = {"tray": TURF, "in": ("26694f", "184a38"), "wood": WOOD2, "wood2": HONEY, "iron": IRON, "red": RED}
    if flowers:
        paints.update({"soil": SOIL, "leaf": WILLOW, "leaf2": LEAF, "cream": WHITE, "yellow": YELLOW})
        del paints["in"], paints["iron"], paints["wood2"]
    else:
        paints["patch"] = YELLOW
    m = Prop("wheelbarrow" + ("_flowers" if flowers else ""), paints)
    dark = "soil" if flowers else "iron"
    m.wheel((0, .135, -.44), .135, .050, "red", dark, dark, spokes=6, sides=16)
    for s in (-1, 1):
        m.beam([(.060 * s, .138, -.47), (.115 * s, .232, -.18), (.180 * s, .300, .20), (.215 * s, .395, .56)], .036, .030, "wood", across=(1, 0, 0), edge=.005, per=2, plain=True)
        m.cord([(.209 * s, .378, .50), (.222 * s, .415, .635)], [.021, .023], "red", sides=7, per=1)
        m.beam([(.155 * s, .270, .13), (.190 * s, .130, .20), (.195 * s, .0, .19)], .032, .026, "wood", across=(1, 0, 0), edge=.004, per=2, plain=True)
        m.dome((.066 * s, .135, -.44), .014, .010, dark, sides=6, rows=1, turn=(0, 0, -90 * s))
    # The tray: four boards that lean outward.
    low, high = [(-.150, -.225), (.150, -.225), (.150, .160), (-.150, .160)], [(-.235, -.355), (.235, -.355), (.235, .270), (-.235, .270)]
    y0, y1 = .275, .455
    pts = [(x, y0, z) for x, z in low] + [(x, y1, z) for x, z in high]
    t = .014
    ins = [(x * .93, y0 + t, z * .93) for x, z in low] + [(x - np.sign(x) * t * 1.2, y1, z - np.sign(z) * t * 1.2) for x, z in high]
    faces = [(3, 2, 1, 0)] + [(i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4) for i in range(4)]
    m.poly(pts, faces, "tray", 20, away=(0, .40, -.03))
    m.poly(pts[4:] + ins[4:], [(i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4) for i in range(4)], "tray", 20, away=(0, 0, 0))
    if flowers:
        # (what shows of the inner sides above the soil)
        soil = [(x * .95, y1 - .030, z * .95) for x, z in high]
        for i in range(4):
            q = [ins[4 + i], ins[4 + (i + 1) % 4], soil[(i + 1) % 4], soil[i]]
            m.poly(q, [(0, 1, 2, 3)], "tray", 20, away=np.mean(q, axis=0) * (1.5, 1, 1.5))
    if not flowers:
        inner = [(0, 1, 2, 3)] + [(i, i + 4, (i + 1) % 4 + 4, (i + 1) % 4) for i in range(4)]
        c = np.array([0, .42, -.03])
        good = []
        for f in inner:
            q = np.array([ins[i] for i in f], float)
            n = np.cross(q[1] - q[0], q[2] - q[0])
            good.append(f if n @ (c - q.mean(axis=0)) > 0 else f[::-1])
        m.poly(ins, good, "in", 20)
    m.cord([(x, y1, z) for x, z in high + high[:1]], .011, "tray", sides=5, per=1)
    if flowers:
        m.poly([(x * .95, y1 - .030, z * .95) for x, z in high], [(0, 1, 2, 3)], "soil", away=(0, 0, 0))
        with m.wind(.42, -.25, .6):
            m.bed((0, .425, -.045), .225, .165, [("red", "yellow"), ("cream", "yellow"), ("cream", "red")], "leaf", many=19, size=.085, leaves=44, deep=.300, base="leaf2")
    else:
        # It has been mended: a patch with four nails.
        q = lambda u, v: np.array(pts[1]) * (1 - u) * (1 - v) + np.array(pts[2]) * u * (1 - v) + np.array(pts[5]) * (1 - u) * v + np.array(pts[6]) * u * v + np.array([.006, -.003, 0])
        a = [q(.30, .25), q(.58, .30), q(.56, .78), q(.28, .70)]
        m.poly(a, [(0, 1, 2, 3)], "patch", away=(0, .36, 0))
        for p in a:
            m.dome(tuple(np.mean(a, axis=0) + (np.asarray(p) - np.mean(a, axis=0)) * .78 + (.001, 0, 0)), .007, .004, "iron", sides=5, rows=1, turn=(0, 0, -65))
    m.wonky(.004)
    m.solid_box((0, .24, .0), (.40, .48, .66))
    m.marks["radius"] = [.55]
    return m


def handcart():
    """A cart to pull by hand, with two big wheels and a scalloped board on its sides."""
    m = Prop("handcart", {"wood": HONEY, "wood2": WOOD2, "side": LEMON, "red": RED, "iron": IRON, "end": PALE, "cream": WHITE})
    for i in range(5):
        x = (i - 2) * .106
        m.beam([(x, .400, -.46), (x, .400, .46)], .099, .024, ("wood", "wood2", "wood", "wood", "wood2")[i], across=(1, 0, 0), edge=.005, end="end", plain=True)
    for z in (-.36, .36):
        m.board((0, .372, z), (.54, .036, .05), "wood2", edge=0)
    m.beam([(-.36, .285, .05), (.36, .285, .05)], .034, .034, "iron", across=(0, 1, 0), edge=0)
    for s in (-1, 1):
        m.beam([(.20 * s, .315, -.44), (.20 * s, .345, .30), (.205 * s, .410, .72), (.210 * s, .505, 1.02)], .044, .034, "wood2", across=(1, 0, 0), edge=.006, per=2, plain=True, end="end")
        m.wheel((.335 * s, .285, .05), .285, .038, "red", "iron", "cream", spokes=10, sides=20)
        # The side board, its upper edge in waves.
        n = 5
        top = []
        for i in range(n):
            for k in range(4):
                t = (i + k / 4) / n
                top.append((-.46 + .92 * t, .125 + .045 * np.sin(k / 4 * np.pi)))
        out = [(-.46, 0), (.46, 0), (.46, .125)] + top[::-1]
        m.cut(out, .020, "side", at=(.268 * s, .415, 0), turn=(0, -90, 0), edge=.004, holes=[heart(.055, at=(-.28, .075), small=True)[::-1], heart(.055, at=(.28, .075), small=True)[::-1]], back="flat")
    m.cut([(-.255, 0), (.255, 0), (.255, .115), (.13, .150), (0, .160), (-.13, .150), (-.255, .115)], .020, "side", at=(0, .415, -.455), edge=.004)
    m.lathe([(0, -.235), (.018, -.232), (.020, 0), (.018, .232), (0, .235)], "red", at=(0, .500, 1.00), turn=(0, 0, 90), sides=8, crease=50)
    m.beam([(0, .395, .40), (0, .0, .47)], .040, .034, "wood2", across=(1, 0, 0), edge=0)
    m.wonky(.004)
    m.solid_box((0, .30, 0), (.60, .55, .95))
    m.marks["radius"] = [.75]
    m.marks["top"] = [0, .413, 0]
    return m


def wagon(hay=False):
    """A farm wagon with four wheels; its pole lies on the ground."""
    m = Prop("wagon" + ("_hay" if hay else ""), {"wood": WOOD2, "wood2": WOOD, "red": RED, "iron": IRON, "end": PALE, "yellow": YELLOW, **({"hay": STRAW, "hay2": ("d9b04e", "a98235")} if hay else {})})
    for i in range(6):
        x = (i - 2.5) * .118
        m.beam([(x, .395, -.72), (x, .390, 0), (x, .395, .72)], .110, .028, ("wood", "wood2", "wood", "wood", "wood2", "wood")[i], across=(1, 0, 0), edge=.006, end="end", plain=True)
    for z in (-.50, .48):
        m.board((0, .350, z), (.62, .055, .07), "wood2", edge=0)
    m.beam([(0, .315, -.60), (0, .315, .55)], .060, .050, "wood2", across=(1, 0, 0), edge=0)
    for z, r in ((-.50, .200), (.48, .250)):
        m.beam([(-.40, r, z), (.40, r, z)], .036, .036, "iron", across=(0, 1, 0), edge=0)
        m.board((0, (r + .33) / 2, z), (.30, .33 - r + .03, .06), "wood2", edge=0)
        for s in (-1, 1):
            m.wheel((.385 * s, r, z), r, .044, "red", "iron", "yellow", spokes=8 if r < .22 else 10, sides=18)
    # The sides lean outward: posts and two rails.
    for s in (-1, 1):
        for z in (-.66, -.22, .22, .66):
            m.beam([(.340 * s, .385, z), (.430 * s, .725, z)], .040, .030, "wood2", across=(0, 0, 1), edge=.004, plain=True, end="end")
        for y, w in ((.500, .080), (.615, .085)):
            x = .340 + (y - .385) * .265 - .022
            m.beam([(x * s, y, -.74), (x * s, y - .004, 0), (x * s, y, .74)], w, .020, "wood" if y < .55 else "red", across=(.26 * s, 1, 0), edge=.005, end="end", plain=True)
    m.cut([(-.36, 0), (.36, 0), (.40, .17), (.22, .215), (0, .225), (-.22, .215), (-.40, .17)], .024, "red", at=(0, .405, .715), edge=.005, holes=[heart(.085, at=(0, .110))[::-1]])
    m.beam([(0, .308, -.55), (0, .180, -.95), (0, .035, -1.40)], .044, .038, "wood", across=(1, 0, 0), edge=.006, end="end", plain=True)
    m.board((0, .309, -.590), (.076, .068, .030), "iron", edge=0)
    m.lathe([(0, -.145), (.015, -.143), (.017, 0), (.015, .143), (0, .145)], "wood2", at=(0, .040, -1.37), turn=(0, 0, 90), sides=7, crease=50)
    if hay:
        # The load: a soft heap with loose straws, and a sleepy hollow on top.
        rng = m.rng

        def fn(u, v):
            x, z = 2 * u - 1, 1 - 2 * v
            edge = (1 - abs(x) ** 2.6) * (1 - abs(z) ** 3.0)
            up = max(edge, 0) ** .50
            h = .560 * up + (.035 * np.sin(x * 7 + z * 3) * np.cos(z * 8 - x * 2) + .02 * np.sin(z * 13 + x * 5)) * up
            y = .412 + h
            # (between the rails it is as wide as the wagon, and over them it hangs out a little)
            wide = .318 + .150 * np.clip((y - .60) / .14, 0, 1) - .10 * np.clip((y - .80) / .2, 0, 1)
            return (np.sign(x) * abs(x) ** .8 * wide, y, z * (.690 + .07 * np.clip((y - .60) / .14, 0, 1)))
        m.sheet(fn, 10, 14, "hay", thick=0, under=False, rim=False, crease=70)

        def on(u, v):
            """Not the curve but the flat pieces the heap is made of, so that no straw floats over them."""
            i, j = min(int(u * 10), 9), min(int(v * 14), 13)
            a, b = u * 10 - i, v * 14 - j
            return sum(np.array(fn((i + x) / 10, (j + z) / 14)) * (a if x else 1 - a) * (b if z else 1 - b) for x in (0, 1) for z in (0, 1))
        for k in range(120):
            u, v = rng.uniform(.05, .95), rng.uniform(.05, .95)
            p = np.array(fn(u, v))
            n = unit(np.cross(np.array(fn(u + .02, v)) - p, np.array(fn(u, v + .02)) - p))
            p = on(u, v)
            loose = k % 5 == 0
            d = rng.normal(size=3) + np.array([0, -.8, 0])
            d = unit(d - n * (d @ n) + n * (.55 if loose else .0)) * (rng.uniform(.07, .13) if loose else rng.uniform(.10, .20))
            side = unit(np.cross(d, n)) * (.006 if loose else .0075)
            a = p + n * (-.006 if loose else .005)
            if loose:
                m.poly([a - side, a + side, a + d], [(0, 1, 2), (2, 1, 0)], "hay")
            else:
                m.poly([a - d * .5, a + side, a + d * .5, a - side], [(0, 1, 2, 3)], "hay2", away=p - n)
    m.wonky(.005)
    m.solid_box((0, .36, 0), (.86, .72, 1.48))
    m.marks["radius"] = [1.05]
    m.marks["top"] = [0, .409, 0]
    return m


def bicycle():
    """A small bicycle with high handlebars and a basket of flowers, leaning on its stand."""
    m = Prop("bicycle", {"frame": RED, "cream": WHITE, "tyre": COFFEE, "steel": STEEL, "weave": WICKER, "weave2": WICKER2, "leaf": WILLOW, "saddle": WOOD})
    with m.put(turn=(0, 0, 5)):
        for z, turn in ((-.415, 9), (.400, 0)):
            with m.put((0, .235, z), turn=(0, turn, 0)):
                m.hoop((0, 0, 0), .215, .0190, "tyre", turn=(0, 0, 90), sides=20, round_=4)
                m.hoop((0, 0, 0), .197, .0095, "steel", turn=(0, 0, 90), sides=20, round_=3)
                for k in range(9):
                    a = k / 9 * 2 * np.pi
                    d = np.array([0, np.cos(a), np.sin(a)])
                    q = np.array([0, -np.sin(a), np.cos(a)]) * .0028
                    m.poly([d * .02 - q, d * .02 + q, d * .19 + q, d * .19 - q], [(0, 1, 2, 3), (3, 2, 1, 0)], "steel")
                m.lathe([(0, -.030), (.014, -.028), (.018, 0), (.014, .028), (0, .030)], "steel", turn=(0, 0, 90), sides=7)
        tube = lambda pts, r, paint="frame", per=3, sides=7: m.cord(pts, r, paint, sides=sides, per=per)
        # One thick tube bends from the handlebars down to the pedals and up to the saddle.
        tube([(0, .500, -.335), (0, .400, -.270), (0, .270, -.130), (0, .215, .030)], [.018, .020, .021, .021])
        tube([(0, .205, .020), (0, .330, .065), (0, .478, .112)], .0175, per=2)
        for s in (-1, 1):
            tube([(.012 * s, .215, .03), (.034 * s, .225, .22), (.034 * s, .235, .400)], .0095, per=2, sides=5)
            tube([(.012 * s, .400, .085), (.034 * s, .325, .245), (.034 * s, .235, .400)], .0085, per=2, sides=5)
        with m.put((0, .235, -.415), turn=(0, 9, 0)):
            for s in (-1, 1):
                tube([(.034 * s, 0, 0), (.034 * s, .16, .045), (.020 * s, .245, .075)], .0095, per=2, sides=5)
            tube([(0, .235, .070), (0, .300, .092), (0, .395, .118)], .0165, per=1)
            tube([(-.215, .455, .235), (-.205, .470, .160), (-.120, .465, .085), (-.030, .400, .112), (.030, .400, .112), (.120, .465, .085), (.205, .470, .160), (.215, .455, .235)], .0095, "steel", per=2, sides=6)
            for s in (-1, 1):
                m.cord([(.212 * s, .458, .200), (.217 * s, .453, .275)], [.0145, .0160], "cream", sides=7, per=1)
            m.dome((.085, .462, .098), .018, .015, "steel", sides=9, rows=2)
            # Mudguard, lamp and basket.
            m.beam([(0, np.cos(a) * .243, np.sin(a) * .243) for a in np.radians((-52, -26, 0, 26, 52, 74))], .044, .008, "cream", across=(1, 0, 0), edge=0)
            for s in (-1, 1):
                m.cord([(.022 * s, .398, .110), (.045 * s, .392, .008)], .0062, "steel", sides=4, per=1, ends=False)
            m.cord([(0, .240, -.030), (0, .306, -.075)], .0070, "steel", sides=4, per=1, ends=False)
            with m.put((0, .300, -.085)):
                m.wicker([(.082, 0), (.094, .025), (.100, .05), (.105, .075), (.109, .10), (.112, .125)], "weave", "weave2", sides=14, bump=.004)
                m.lathe([(0, .004), (.082, .004)], "saddle", sides=9, closed=False)
                m.cord([(np.sin(a) * .114, .127, np.cos(a) * .114) for a in np.linspace(0, 2 * np.pi, 15)], .0075, "weave2", sides=4, per=1, ends=False)
                m.lathe([(.108, .105), (0, .115)], "leaf", sides=9, closed=False)
                with m.wind(.40, -.25, .6):
                    m.bed((0, .118, 0), .118, .085, [("cream", "weave"), ("frame", "cream"), ("cream", "frame")], "leaf", many=9, size=.080, leaves=18, long=.52)
        m.beam([(0, .235 + np.cos(a) * .243, .400 + np.sin(a) * .243) for a in np.radians((-74, -50, -25, 0, 25, 50, 75))], .046, .008, "cream", across=(1, 0, 0), edge=0)
        # Saddle, chain guard, pedals, stand.
        m.lathe([(0, -.020), (.050, -.014), (.060, .002), (.045, .014), (0, .018)], "saddle", at=(0, .490, .125), sides=10, flat=1.35, crease=70)
        m.lathe([(0, -.012), (.020, -.010), (.024, .002), (.016, .012), (0, .014)], "saddle", at=(0, .488, .045), sides=8, flat=1.9, crease=70)
        m.cut(smooth([(-.075, 0), (-.050, .052), (.010, .058), (.20, .034), (.335, .022), (.335, -.018), (.20, -.030), (.0, -.058), (-.055, -.045)], 2), .010, "cream", at=(.040, .215, .030), turn=(0, -90, 0), edge=0)
        m.cord([(-.060, .215, .030), (.060, .215, .030)], .0085, "steel", sides=5, per=1)
        for s in (-1, 1):
            m.beam([(.055 * s, .215, .030), (.060 * s, .215 - .078 * s, .030 - .045 * s)], .014, .009, "steel", across=(1, 0, 0), edge=0)
            m.board((.092 * s, .215 - .080 * s, .030 - .046 * s), (.066, .016, .044), "tyre", edge=.003, plain=True)
    m.cord([(-.01, .200, .13), (-.075, .100, .16), (-.120, .004, .175)], .0075, "steel", sides=5, per=1)
    m.solid_box((0, .28, 0), (.18, .56, 1.05))
    m.marks["radius"] = [.65]
    return m


# ---- flowers in pots

def flower_bucket():
    """Tulips and daisies in a zinc bucket, as they are sold in the square."""
    m = Prop("flower_bucket", {"zinc": ZINC, "in": ("7d837e", "5a5f5c"), "red": RED, "yellow": YELLOW, "cream": WHITE, "leaf": WILLOW, "leaf2": LEAF, "pink": PINK})
    m.lathe([(.086, 0), (.090, .012), (.096, .060), (.100, .064), (.101, .072), (.098, .076), (.108, .165), (.112, .168), (.113, .180), (.108, .184), (.102, .170)], "zinc", sides=18, crease=35, closed=False)
    m.lathe([(.104, .168), (0, .172)], "in", sides=12, closed=False)
    for s in (-1, 1):
        m.lathe([(0, -.006), (.012, -.006), (.012, .006), (0, .006)], "in", at=(.112 * s, .160, 0), turn=(0, 0, 90), sides=6)
    m.cord([(.116, .160, 0), (.120, .110, -.030), (.095, .040, -.085), (0, .015, -.120), (-.095, .040, -.085), (-.120, .110, -.030), (-.116, .160, 0)], .0045, "in", sides=4, per=2)
    rng = m.rng
    with m.wind(.17, -.30, .9):
        for k in range(13):
            a = k * 2.39996
            q = .115 * np.sqrt((k + .3) / 13)
            out = np.array([np.sin(a), 0, np.cos(a)])
            tip = out * (q + .035) + (0, .43 - 6.5 * q * q * .9 + rng.uniform(-.02, .02), 0)
            m.cord([out * q * .55 + (0, .165, 0), out * q * .9 + (0, .30, 0), tip], [.0052, .0050, .0045], "leaf2", sides=3, per=1, ends=False)
            paint = ("red", "yellow", "pink", "red", "cream")[k % 5]
            tilt = 28 * q / .115
            with m.put(tip, turn=(tilt * np.cos(a), 0, -tilt * np.sin(a))):
                if paint == "cream":
                    m.bloom((0, 0, 0), .075, "cream", "yellow", petals=8, cup=.12, notch=.5)
                else:
                    # A tulip: a cup with three points.
                    m.lathe([(.007, -.008), (.024, .004), (.0275, .026), (.018, .054)], paint, sides=9, folds=3, deep=[0, .03, .06, .34], crease=60, closed=False)
                    m.lathe([(.0175, .0535), (0, .022)], paint, sides=9, folds=3, deep=[.34, 0], closed=False, inner=True)
        for k in range(11):
            a = k * 2.39996 + .8
            out = np.array([np.sin(a), 0, np.cos(a)])
            m.leaf(out * .05 + (0, .165, 0), out * rng.uniform(.12, .17) + (0, rng.uniform(.27, .36), 0), .050, "leaf" if k % 2 else "leaf2", bow=.14)
    m.solid_post((0, 0, 0), .10, .20)
    m.marks["radius"] = [.18]
    return m


def _pot(m, profile, paint, soil, sides=16, at=(0, 0, 0), **more):
    m.lathe(profile, paint, at=at, sides=sides, crease=40, closed=False, **more)
    r, y = profile[-1][0], profile[-1][1]
    m.lathe([(r, y), (0, y + .012)], soil, at=at, sides=sides, closed=False)


def flower_pot_1():
    """Clay, with a chip in its rim, and red geraniums."""
    m = Prop("flower_pot_1", {"clay": CLAY_, "clay2": CLAY2, "soil": SOIL, "red": RED, "rose": ROSE, "leaf": WILLOW, "leaf2": LEAF, "cream": WHITE})
    m.lathe([(.095, 0), (.112, .004), (.114, .016), (.100, .020), (.070, .012)], "clay2", sides=18, crease=40, closed=False)
    _pot(m, [(.074, .008), (.100, .130), (.112, .132, "clay2"), (.118, .170, "clay2"), (.108, .176, "clay2"), (.100, .160, "clay2")], "clay", "soil")
    rng = m.rng
    with m.wind(.17, -.25, .6):
        m.bed((0, .160, 0), .104, .085, [("red", None)], ["leaf", "leaf2", "leaf2"], many=0, leaves=30, long=.62, base="leaf2")
        # Each head is a ball of small flowers on a stalk of its own.
        for k, (a, q, y) in enumerate(((0, .012, .345), (.6, .085, .305), (1.85, .090, .290), (3.1, .085, .312), (4.35, .092, .286), (5.5, .080, .300))):
            out = np.array([np.sin(a), 0, np.cos(a)])
            c = out * q + (0, y, 0)
            m.cord([out * q * .3 + (0, .20, 0), c - (0, .02, 0)], [.0055, .0045], "leaf2", sides=3, per=1, ends=False)
            tilt = 30 if k else 0
            m.cluster(c + (0, .010, 0), .092 if k else .104, "rose" if k % 3 == 2 else "red", "cream", many=8 if k else 9, turn=(tilt * np.cos(a), 0, -tilt * np.sin(a)))
    m.solid_post((0, 0, 0), .10, .18)
    m.marks["radius"] = [.2]
    return m


def flower_pot_2():
    """A blue pot with a cream band, and lavender."""
    m = Prop("flower_pot_2", {"blue": DENIM, "cream": WHITE, "soil": SOIL, "stem": ("8fb07a", "648a59"), "lav": ("9a7fb8", "6d5689"), "lav2": ("b79ccb", "87699b")})
    _pot(m, [(.060, 0), (.082, .010), (.108, .070), (.110, .100, "cream"), (.106, .122, "cream"), (.096, .148, "blue"), (.090, .162, "blue"), (.100, .180, "blue"), (.094, .186, "blue"), (.084, .170, "blue")], "blue", "soil")
    rng = m.rng
    with m.wind(.18, -.32, 1.0):
        for k in range(20):
            a = k * 2.39996
            q = .075 * np.sqrt((k + .3) / 20)
            out = np.array([np.sin(a), 0, np.cos(a)])
            tip = out * (q * 2.3) + (0, .47 - 5.2 * q * q * 2 + rng.uniform(-.025, .025), 0)
            root = out * q * .8 + (0, .17, 0)
            m.cord([root, tip], [.0042, .0036], "stem", sides=3, per=1, ends=False)
            way = unit(tip - root)
            paint = "lav" if k % 3 else "lav2"
            side = unit(np.cross(way, (0, 0, 1)))
            with m.put(tip - way * .055, turn=(np.degrees(np.arctan2(way[2], way[1])), 0, -np.degrees(np.arctan2(way[0], way[1])))):
                m.lathe([(.006, 0), (.0150, .018), (.0108, .038), (.0135, .054), (0, .092)], paint, sides=5, crease=60, closed=False)
        for k in range(12):
            a = k * 2.39996 + 1
            out = np.array([np.sin(a), 0, np.cos(a)])
            m.leaf(out * .03 + (0, .17, 0), out * rng.uniform(.09, .14) + (0, rng.uniform(.24, .31), 0), .020, "stem", bow=.1)
    m.solid_post((0, 0, 0), .10, .19)
    m.marks["radius"] = [.19]
    return m


def flower_pot_3():
    """A pot with a cat's face and ears; its hair is a bush of daisies."""
    m = Prop("flower_pot_3", {"cream": WHITE, "ink": COFFEE, "pink": PINK, "soil": SOIL, "leaf": WILLOW, "leaf2": LEAF, "yellow": YELLOW, "ginger": GINGER})
    _pot(m, [(.080, 0), (.105, .010), (.124, .060), (.122, .110), (.112, .150), (.112, .160), (.100, .160), (.098, .148)], "ginger", "soil", sides=20)
    for s in (-1, 1):
        with m.put((.062 * s, .146, -.076), turn=(-8, 30 * s, -6 * s), scale=1.30):
            m.poly([(-.036, -.012, -.010), (.036, -.012, -.010), (.004 * s, .066, .004), (-.032, -.012, .016), (.032, -.012, .016)], [(0, 1, 2), (3, 2, 4), (0, 2, 3), (1, 4, 2), (0, 3, 4, 1)], "ginger", 30, closed=True)
            m.poly([(-.019, .002, -.0112), (.019, .002, -.0112), (.003 * s, .044, -.0045)], [(0, 1, 2)], "pink", away=(0, .01, .05))
    face = lambda x, y: (x, y, -np.sqrt(max(float(np.interp(y, [.01, .06, .11, .15], [.105, .124, .122, .112])) ** 2 - x * x, 0)))
    for s in (-1, 1):
        m.poly([np.array(face(.021 * s + np.cos(t) * .027, .062 + np.sin(t) * .021)) - (0, 0, .0030) for t in np.arange(11) / 11 * 2 * np.pi] + [np.array(face(.021 * s, .062)) - (0, 0, .0075)], [(k, (k + 1) % 11, 11) for k in range(11)], "cream", 80, away=(0, .07, 0))
    for s in (-1, 1):
        m.ribbon([np.array(face(x * s, y)) for x, y in ((.030, .104), (.042, .113), (.056, .113), (.068, .102))], .0085, "ink", up=(.4 * s, 0, -1), lift=.003)
        m.ribbon([np.array(face(x * s, y)) for x, y in ((0, .066), (.010, .056), (.022, .058), (.028, .066))], .0055, "ink", up=(0, 0, -1), lift=.0095)
        m.ribbon([np.array(face(x * s, y)) for x, y in ((.056, .072), (.092, .076))], .0045, "ink", up=(.6 * s, 0, -1), pointed=False, lift=.003)
        m.ribbon([np.array(face(x * s, y)) for x, y in ((.056, .060), (.090, .054))], .0045, "ink", up=(.6 * s, 0, -1), pointed=False, lift=.003)
    m.spot(np.array(face(0, .074)), .019, .013, "pink", up=(0, 0, -1), sides=6, lift=.010)
    with m.wind(.16, -.22, .6):
        m.bed((0, .150, .026), .108, .125, [("cream", "yellow")], ["leaf", "leaf2"], many=12, size=.080, leaves=30, petals=7, cup=-.34, long=.50, base="leaf2", lift=.12)
    m.solid_post((0, 0, 0), .11, .17)
    m.marks["radius"] = [.2]
    return m


def flower_pot_4():
    """A tall green pot with a small round bush and a ring of moss."""
    m = Prop("flower_pot_4", {"green": TURF, "band": LEMON, "soil": SOIL, "bark": WOOD, "leaf": LEAF, "leaf2": MOSS, "red": RED}, cell=.016, tris=260)
    _pot(m, [(.085, 0), (.092, .006), (.092, .020), (.082, .026), (.112, .175), (.122, .180, "band"), (.126, .205, "band"), (.118, .212, "band"), (.106, .196, "band")], "green", "soil")
    m.cord([(0, .19, 0), (.012, .30, .004), (-.004, .42, 0)], [.015, .012, .013], "bark", sides=6, per=2)
    with m.wind(.40, -.35, .5):
        # The bush: a ball cut with scissors, and leaves that have grown since.
        c = np.array([-.004, .540, 0])
        m.ball(c, (.140, .132, .140), "leaf")
        m.leaves_on(105, .062, ["leaf", "leaf2", "leaf"], lift=.30, fall=.8, wide=.66)
        for k, (p, n) in enumerate(m.skin_points(9)):
            m.bead(p + n * .012, .016, "red", sides=6)
    for k in range(9):
        a = k * .7
        m.dome((np.sin(a) * .070, .194, np.cos(a) * .070), .030, .020, "leaf2", sides=6, rows=1)
    m.solid_post((0, 0, 0), .115, .21)
    m.marks["radius"] = [.2]
    return m


def planter_box():
    """A long wooden box full of flowers."""
    m = Prop("planter_box", {"wood": HONEY, "wood2": WOOD2, "soil": SOIL, "red": RED, "cream": WHITE, "yellow": YELLOW, "leaf": WILLOW, "leaf2": LEAF})
    W, D, H = .92, .27, .235
    for s in (-1, 1):
        for k in range(2):
            m.beam([(-W / 2, .070 + .105 * k, D / 2 * s), (W / 2, .070 + .105 * k, D / 2 * s)], .098, .022, ("wood", "wood2")[(k + (s > 0)) % 2], across=(0, 1, 0), edge=.005, plain=True)
            m.beam([((W / 2 - .010) * s, .070 + .105 * k, -D / 2 + .012), ((W / 2 - .010) * s, .070 + .105 * k, D / 2 - .012)], .098, .020, ("wood2", "wood")[k], across=(0, 1, 0), edge=0)
        for q in (-1, 1):
            m.beam([((W / 2 - .035) * s, 0, (D / 2 + .018) * q), ((W / 2 - .035) * s, H + .012, (D / 2 + .018) * q)], .055, .018, "wood2", across=(1, 0, 0), edge=.004, plain=True)
    m.board((0, H - .028, 0), (W - .03, .02, D - .02), "soil", edge=0)
    with m.wind(.22, -.28, .8):
        for i, x in enumerate((-.305, 0, .305)):
            kinds = ([("red", "yellow"), ("cream", "yellow")], [("yellow", "red"), ("cream", "yellow"), ("yellow", "red")], [("cream", "yellow"), ("red", "yellow")])[i]
            m.bed((x, .205, 0), .185, .135 + .025 * (i % 2), kinds, ["leaf", "leaf2"], many=12, size=.082, leaves=26, deep=.150, long=.42, base="leaf2")
        # Something green trails over its edge.
        for k in range(7):
            x = -.40 + .13 * k + m.rng.uniform(-.02, .02)
            p = [np.array([x, .225, -.11]), np.array([x + .01, .215, -.158]), np.array([x + .02, .150 - .03 * (k % 3), -.172])]
            m.cord(p, .0045, "leaf2", sides=3, per=1, ends=False)
            for q in range(3):
                c = p[1] + (p[2] - p[1]) * (q + .5) / 2.5
                m.leaf(c, c + np.array([.035 * (-1) ** q, -.022, -.012]), .030, "leaf", up=(0, 0, -1), both=False)
    m.wonky(.003)
    m.solid_box((0, .12, 0), (W, .24, D + .05))
    m.marks["radius"] = [.5]
    return m


def topiary_cat(m, at, size, paint, leaves, collar="red"):
    """A cat that sits, cut out of a dense bush, about .80 m high at size 1; it looks along -Z."""
    first = len(m.lumps)
    with m.put(at, scale=size):
        m.ball((0, .160, .045), (.190, .185, .200), paint)
        m.roll((0, .220, .010), (0, .400, -.035), .150, .112, paint, melt=.06)
        for s in (-1, 1):
            m.ball((.135 * s, .100, -.010), (.085, .110, .150), paint, melt=.04)
            m.roll((.070 * s, .270, -.090), (.066 * s, .040, -.165), .055, .052, paint, melt=.03)
        m.ball((0, .560, -.050), (.160, .132, .138), paint, melt=.03)
        for s in (-1, 1):
            m.ball((.078 * s, .525, -.095), (.085, .072, .078), paint, melt=.03)
            m.roll((.100 * s, .640, -.040), (.138 * s, .770, -.030), .060, .016, paint, melt=.03, flat=((0, 0, 1), .7))
        # Its tail stands up behind it like a question mark.
        m.rope([(.05, .070, .190), (.225, .075, .230), (.345, .170, .190), (.362, .320, .150), (.300, .425, .140), (.238, .385, .140)], [.055, .053, .051, .049, .046, .034], paint, melt=.02)
    m.leaves_on(140, .068 * size, leaves, since=first, low=at[1] + .02, lift=.26, fall=.7, wide=.62)
    with m.put(at, scale=size):
        # A collar of flowers, and two for its eyes that are shut.
        for k in range(9):
            a = k / 9 * 2 * np.pi
            m.bloom((np.sin(a) * .134, .440 - .018 * np.cos(a), -.036 - np.cos(a) * .134), .082, collar, "yellow", petals=5, turn=(-75 * np.cos(a), 0, -75 * np.sin(a)), cup=-.2, both=False)
        for s in (-1, 1):
            m.ribbon([(.036 * s, .560, -.196), (.052 * s, .580, -.196), (.080 * s, .580, -.186), (.096 * s, .560, -.172)], .020, "cream", up=(.30 * s, .05, -1), lift=.012, per=2)
        m.bead((0, .520, -.206), (.022, .016, .014), "red", sides=7)


def planter_round():
    """The big round bed for a square: a low wall of stones, rings of flowers, and a cat cut out of a box tree in the middle."""
    m = Prop("planter_round", {"rock": ROCK, "rock2": ROCK2, "moss": MOSS, "red": RED, "cream": WHITE, "yellow": YELLOW, "leaf": WILLOW, "leaf2": LEAF}, cell=.018, tris=560)
    R = .78
    ring = lambda r0, r1, y0, y1: (lambda u, v: (np.sin(u * 2 * np.pi) * (r0 + (r1 - r0) * v), y0 + (y1 - y0) * v, np.cos(u * 2 * np.pi) * (r0 + (r1 - r0) * v)))
    m.lathe([(R - .030, 0), (R - .045, .285)], "rock2", sides=22, closed=False)
    m.cobbles(ring(R - .012, R - .030, .012, .285), 3, 14, ["rock", "rock2", "rock"], high=.028, gap=.016, soft=.22)
    # The stones on top, that one can sit on.
    n = 16
    for i in range(n):
        a0, a1 = (i + .035) / n * 2 * np.pi, (i + .965) / n * 2 * np.pi
        r0, r1 = R - .185, R + .020 + m.rng.uniform(-.008, .008)
        y = .335 + m.rng.uniform(-.004, .004)
        top, low = [], []
        for a, r in ((a0, r0), (a0, r1), ((a0 + a1) / 2, r1 * 1.003), (a1, r1), (a1, r0), ((a0 + a1) / 2, r0 * 1.003)):
            top.append((np.sin(a) * r, y, np.cos(a) * r))
        c = np.mean(top, axis=0)
        inner = [c + (np.array(p) - c) * .88 + (0, .012, 0) for p in top]
        low = [np.array(p) * (1, 0, 1) + (0, .275, 0) for p in top]
        k = 6
        pts = inner + [np.array(p) - (0, .006, 0) for p in top] + low
        faces = [tuple(range(k))] + [(i_, (i_ + 1) % k, (i_ + 1) % k + k, i_ + k) for i_ in range(k)] + [(i_ + k, (i_ + 1) % k + k, (i_ + 1) % k + 2 * k, i_ + 2 * k) for i_ in range(k) if i_ not in (4, 5)]
        m.poly(pts, faces, ("rock", "rock2", "rock")[i % 3], 40, away=(c[0], .30, c[2]))
    m.lathe([(R - .035, .270), (R - .035, .322), (R - .160, .322)], "rock2", sides=22, closed=False)
    m.lathe([(R - .15, .295), (0, .300)], "leaf2", sides=20, closed=False, crease=60)
    with m.wind(.33, -.30, .5):
        # A carpet of red, a ring of yellow, and white ones on top: so it reads from across the square.
        m.bed((0, .305, 0), .600, .100, [("red", "yellow")], ["leaf", "leaf2"], many=0, leaves=58, long=.175, base="leaf2")
        for r, many, high, kinds, size in ((.530, 17, .040, [("red", "yellow")], .124), (.425, 13, .074, [("red", "yellow"), ("red", "yellow"), ("cream", "yellow")], .122), (.318, 10, .096, [("yellow", "red"), ("yellow", "red"), ("cream", "yellow")], .116)):
            for k in range(many):
                a = (k + m.rng.uniform(-.25, .25)) / many * 2 * np.pi
                q = r + m.rng.uniform(-.025, .025)
                face, h = kinds[k % len(kinds)]
                tilt = 42 * r / .6 + m.rng.uniform(-9, 9)
                m.bloom((np.sin(a) * q, .325 + high + m.rng.uniform(-.012, .018), np.cos(a) * q), size * m.rng.uniform(.9, 1.15), face, h, petals=5, turn=(tilt * np.cos(a), 0, -tilt * np.sin(a)), cup=-.30, both=False)
        pass
    topiary_cat(m, (0, .400, 0), 1.0, "leaf2", ["leaf2", "moss", "leaf2", "leaf2", "leaf", "leaf2"])
    for k in range(8):
        a = k / 8 * 2 * np.pi
        m.seat((np.sin(a) * (R - .10), .345, np.cos(a) * (R - .10)), np.degrees(a) + 180)
    m.solid_post((0, 0, 0), R, .34)
    m.marks["radius"] = [.85]
    return m


# ---- posts and signs

def notice_board(blank=False):
    """`blank`: with empty papers, for somebody's own pictures (their places are in the marks paper0...)."""
    m = Prop("notice_board" + ("_blank" if blank else ""), {"wood": WOOD2, "wood2": WOOD, "red": RED, "cork": ("d9b27a", "b08852"), "paper": WHITE, "yellow": LEMON, "ink": WOOD3, "green": WILLOW})
    for s in (-1, 1):
        x = .60 * s
        m.beam([(x, -.02, 0), (x, 1.36, 0)], .070, .060, "wood", across=(1, 0, 0), edge=.010)
        # The post ends in a cat's head.
        with m.put((x, 1.355, 0)):
            m.cut([(-.048, -.01), (.048, -.01), (.056, .040), (.046, .092), (.020, .062), (-.020, .062), (-.046, .092), (-.056, .040)], .062, "wood", edge=.008)
        for a in range(4):
            m.pebble((x + np.sin(a * 1.6 + s) * .085, .018, np.cos(a * 1.6 + s) * .075), (.045, .032, .040), "cork", sides=7)
    m.board((0, .960, .004), (1.13, .66, .022), "cork", edge=0)
    for y in (.625, 1.295):
        m.beam([(-.59, y, -.004), (.59, y, -.004)], .052, .044, "wood2", across=(0, 1, 0), edge=.006, plain=True)
    # A little roof.
    for s in (-1, 1):
        m.beam([(-.70, 1.475 - .060, .095 * s), (0, 1.480 - .060, .095 * s), (.70, 1.475 - .060, .095 * s)], .215, .024, "red", across=(0, -.50 * s, 1), edge=.006, plain=True)
    m.lathe([(0, -.71), (.020, -.705), (.020, .705), (0, .71)], "red", at=(0, 1.468, 0), turn=(0, 0, 90), sides=7, crease=50)
    z = -.0085

    def note(x, y, w, h, roll, paint, pin, curl=.02):
        m.marks[m._next("paper")] = [x, y, z - .006, roll, w, h]
        with m.put((x, y, z), turn=(0, 180, roll)):
            m.sheet(lambda u, v: ((u - .5) * w, (v - .5) * h, .003 + curl * max(.45 - v, 0) ** 2 * 4 + curl * .5 * (2 * u - 1) ** 2 * (1 - v)), 3, 3, paint, thick=.0, under=False, rim=False)
            m.dome((0, h * .43, .004), .013, .011, pin, sides=7, rows=1, turn=(90, 0, 0))

    def on(x, y, roll, pts, w, paint, off=.004):
        if blank:
            return
        c, s = np.cos(np.radians(-roll)), np.sin(np.radians(-roll))
        m.ribbon([(x - (px * c - py * s), y + px * s + py * c, z - off) for px, py in pts], w, paint, up=(0, 0, -1), lift=.004)
    # A child's cat, a list, a fish, a heart: no words, so that every place can have the board.
    note(-.375, 1.000, .29, .34, 4, "paper", "red")
    for s in (-1, 1):
        on(-.375, 1.0, 4, [(0, .075), (.045 * s, .070), (.062 * s, .115), (.082 * s, .055), (.080 * s, .000), (.045 * s, -.035), (0, -.042)], .010, "ink")
        on(-.375, 1.0, 4, [(.026 * s, .022), (.036 * s, .034), (.048 * s, .022)], .009, "ink")
        on(-.375, 1.0, 4, [(.050 * s, -.002), (.115 * s, .006)], .006, "ink")
        on(-.375, 1.0, 4, [(0, -.008), (.014 * s, -.018), (.026 * s, -.010)], .007, "red")
    on(-.375, 1.0, 4, [(-.09, -.105), (-.045, -.092), (0, -.108), (.045, -.092), (.09, -.105)], .012, "green", .011)
    note(.010, .905, .25, .31, -3, "yellow", "green")
    for k in range(5):
        on(.010, .905, -3, [(-.080, .075 - k * .042), (.085 - .03 * (k % 2), .075 - k * .042)], .010, "ink")
    note(.330, 1.075, .30, .22, 3, "paper", "red")
    on(.330, 1.075, 3, [(-.095, .030), (-.070, .0), (-.02, -.030), (.045, -.030), (.095, .0), (.045, .030), (-.02, .030), (-.070, .0), (-.095, -.030)], .010, "ink")
    on(.330, 1.075, 3, [(.052, .010), (.066, .008)], .012, "ink")
    note(.390, .800, .17, .19, -6, "red", "paper", .03)
    h = heart(.090)
    if not blank:
        m.poly([(.390 + x, .800 + y, z - .009) for x, y in h], [tuple(t) for t in _fan(h)], "paper", away=(.39, .8, 1))
    note(-.235, .745, .20, .15, -5, "green", "paper", .03)
    m.wonky(.004)
    m.solid_box((0, .7, 0), (1.32, 1.4, .12))
    m.marks["radius"] = [.75]
    return m


def _fan(p):
    from prop_kit import _area, triangles
    p = np.asarray(p, float)
    if _area(p) < 0:
        n = len(p)
        return [tuple(n - 1 - i for i in t) for t in triangles(p[::-1])]
    return triangles(p)


def signpost():
    """The post of a signpost; its arms are signpost_arm, put on by Props.signpost()."""
    m = Prop("signpost", {"wood": WOOD2, "wood2": WOOD, "end": PALE, "rock": ROCK, "rock2": ROCK2, "leaf": WILLOW, "red": RED, "yellow": YELLOW})
    m.beam([(0, -.03, 0), (.004, .95, 0), (0, 1.74, 0)], [.088, .082, .074], [.084, .078, .070], "wood", across=(1, 0, 0), edge=.014, grain=2, ink="wood2")
    m.cut([(-.060, -.01), (.060, -.01), (.070, .045), (.058, .115), (.026, .076), (-.026, .076), (-.058, .115), (-.070, .045)], .078, "red", at=(0, 1.745, 0), edge=.010)
    for k in range(7):
        a = k * .9
        r = m.rng.uniform(.045, .070)
        m.pebble((np.sin(a) * .125, r * .35, np.cos(a) * .125), (r, r * .75, r * .9), "rock" if k % 2 else "rock2", sides=6)
    with m.wind(.02, -.25, .6):
        m.posy((.10, .01, -.13), .10, .15, [("yellow", "red")], "leaf", "leaf", many=4, size=.055, leaves=8)
        m.posy((-.13, .01, .10), .09, .12, [("yellow", "red")], "leaf", "leaf", many=3, size=.050, leaves=7)
    m.solid_post((0, 0, 0), .07, 1.75)
    m.marks["radius"] = [.25]
    m.marks["tall"] = [1]
    return m


def signpost_arm():
    """One arm of the signpost: it points along -Z, and its middle is the post."""
    m = Prop("signpost_arm", {"wood": LEMON, "edge": HONEY, "iron": DARK})
    h = .082
    out = [(-.150, -h * .92), (-.128, 0), (-.150, h * .95), (.10, h * 1.02), (.560, h * .96), (.672, .002), (.560, -h * .97), (.18, -h * 1.02)]
    # (cut() makes it in the XY plane: x runs along the arm)
    m.cut([(x, y) for x, y in out], .030, "wood", at=(0, 0, 0), turn=(0, 90, 0), edge=.006, rim="edge")
    for s in (-1, 1):
        for y in (-.035, .035):
            m.dome((.0155 * s, y, 0), .010, .007, "iron", sides=6, rows=1, turn=(0, 0, -90 * s))
    return m


def mailbox():
    """A letterbox with a cat's face: the letters go in at its mouth."""
    m = Prop("mailbox", {"red": RED, "letter": WILLOW, "cream": WHITE, "wood": WOOD2, "wood2": WOOD, "ink": COFFEE, "yellow": YELLOW, "pink": PINK})
    m.beam([(0, -.02, .02), (0, .60, .02)], .070, .070, "wood", across=(1, 0, 0), edge=.010, grain=0)
    m.beam([(0, .430, -.005), (0, .606, -.135)], .045, .040, "wood2", across=(1, 0, 0), edge=0)
    m.board((0, .610, .0), (.27, .024, .37), "wood2", edge=.005)
    # The box: a round roof over straight sides.
    w, y0, y1 = .125, .622, .770
    arch = [(-w, y0), (w, y0), (w, y1)] + [(np.cos(a) * w, y1 + np.sin(a) * w * .86) for a in np.linspace(0, np.pi, 9)[1:-1]] + [(-w, y1)]
    m.cut(arch, .33, "red", at=(0, 0, .0), edge=.012, crease=44)
    z = -.1655
    m.cut([(x * .86, y0 + .020 + (y - y0) * .88) for x, y in arch], .012, "cream", at=(0, 0, z), edge=.004, back=False, turn=(0, 180, 0))
    z -= .0062
    for s in (-1, 1):
        with m.put((.075 * s, .862, -.095), turn=(0, 0, -16 * s)):
            m.poly([(-.040, -.012, -.022), (.040, -.012, -.022), (.004 * s, .082, 0), (-.036, -.012, .030), (.036, -.012, .030)], [(0, 1, 2), (3, 2, 4), (0, 2, 3), (1, 4, 2), (0, 3, 4, 1)], "red", 30, closed=True)
            m.poly([(-.021, .004, -.0205), (.021, .004, -.0205), (.003 * s, .052, -.0090)], [(0, 1, 2)], "pink", away=(0, .02, .05))
        m.ribbon([(.030 * s, .775, z), (.042 * s, .787, z), (.058 * s, .787, z), (.070 * s, .775, z)], .0095, "ink", up=(0, 0, -1), lift=.002)
        for q in (-1, 1):
            m.ribbon([(.062 * s, .727 + .006 * q, z), (.103 * s, .729 + .016 * q, z)], .0048, "ink", up=(0, 0, -1), pointed=False, lift=.002)
    m.spot((0, .750, z), .024, .016, "pink", up=(0, 0, -1), sides=7, lift=.003)
    # The slot is its smile, and a letter waits in it.
    above, below = [(-.084, .717), (-.050, .706), (0, .703), (.050, .706), (.084, .717)], [(.052, .690), (0, .682), (-.052, .690)]
    m.poly([(x, y, z - .003) for x, y in above + below], [(0, 1, 7), (1, 2, 6, 7), (2, 3, 5, 6), (3, 4, 5)], "ink", away=(0, .7, 0))
    m.ribbon([(0, .744, z), (0, .703, z)], .0058, "ink", up=(0, 0, -1), pointed=False, lift=.002)
    with m.put((.010, .688, z - .024), turn=(-40, 7, -5)):
        m.board((0, 0, 0), (.098, .006, .068), "letter", edge=0)
        m.poly([(-.049, .0040, -.034), (.049, .0040, -.034), (0, .0040, .012)], [(0, 2, 1)], "cream", away=(0, -1, 0))
        m.poly([(x, .0055, y + .004) for x, y in [(0, 0)] + list(heart(.024, small=True))], [(0, 1 + i, 1 + (i + 1) % len(heart(.024, small=True))) for i in range(len(heart(.024, small=True)))], "red", away=(0, -1, 0))
    # The flag that tells there is post.
    m.beam([(.140, .700, .06), (.140, .870, .06)], .014, .010, "yellow", across=(0, 0, 1), edge=0)
    m.board((.140, .848, .028), (.010, .050, .078), "yellow", edge=.003, plain=True)
    m.dome((.132, .702, .06), .013, .010, "ink", sides=6, rows=1, turn=(0, 0, -90))
    m.wonky(.003)
    m.solid_post((0, 0, 0), .10, .95)
    m.marks["radius"] = [.25]
    return m


def _cat_tail_bracket(m, at, out, paint, size=1.0, up=1):
    """Iron bent like a cat's tail: from `at` along `out` (a way in the XZ plane), curling at the end."""
    at, d = np.asarray(at, float), unit(out)
    pts = [(0, 0), (.09, -.015), (.165, .040), (.180, .115), (.140, .160), (.100, .135), (.108, .100)]
    side = np.cross(d, (0, 1, 0))
    m.beam([at + d * x * size + np.array([0, y * size * up, 0]) for x, y in pts], [.026 * size, .024 * size, .022 * size, .022 * size, .020 * size, .018 * size, .014 * size], .013 * size, paint, across=side, edge=0, per=2)


def clock_post():
    """The post of the clock; its hands are made by the game, which knows the time."""
    m = Prop("clock_post", {"iron": TURF, "face": WHITE, "ink": COFFEE, "brass": BRASS, "red": RED, "rock": ROCK2})
    m.lathe([(0, 0), (.170, 0), (.176, .014), (.170, .050), (.150, .060), (.10, .062)], "rock", sides=16, crease=40, closed=False)
    m.lathe([(.125, .055), (.128, .090), (.090, .110), (.075, .20), (.086, .215), (.086, .240), (.052, .265), (.040, .34), (.034, .80), (.034, 1.30), (.046, 1.315), (.046, 1.345), (.032, 1.36), (.028, 1.66), (.052, 1.70), (.052, 1.72), (.030, 1.74)],
            "iron", sides=12, crease=45, closed=False)
    for a in (0, 180):
        _cat_tail_bracket(m, (np.cos(np.radians(a)) * .03, 1.38, 0), (np.cos(np.radians(a)), 0, 0), "iron", .95)
    c, r = 1.945, .215
    # The case, with two ears, and a face on both sides.
    m.lathe([(r * .92, -.066), (r, -.062, "iron"), (r + .010, -.030, "iron"), (r + .010, .030, "iron"), (r, .062, "iron"), (r * .92, .066)], "brass", at=(0, c, 0), turn=(90, 0, 0), sides=24, crease=35, closed=False)
    for s in (-1, 1):
        m.lathe([(r * .90, .055), (0, .055)], "face", at=(0, c, 0), turn=(90 * s, 0, 0), sides=24, closed=False)
        m.lathe([(r * .93, .0655), (r * .865, .0535)], "brass", at=(0, c, 0), turn=(90 * s, 0, 0), sides=24, closed=False, inner=True)
        with m.put((.130 * s, c + .190, 0), turn=(0, 0, -30 * s)):
            m.poly([(-.060, -.030, -.034), (.060, -.030, -.034), (0, .105, 0), (-.060, -.030, .034), (.060, -.030, .034)], [(0, 1, 2), (3, 2, 4), (0, 2, 3), (1, 4, 2), (0, 3, 4, 1)], "iron", 30, closed=True)
        for k in range(12):
            a = k / 12 * 2 * np.pi
            long = .036 if k % 3 == 0 else .018
            d = np.array([np.sin(a), np.cos(a), 0])
            m.ribbon([d * (r * .82) + (0, c, .0555 * s), d * (r * .82 - long) + (0, c, .0555 * s)], .0125 if k % 3 == 0 else .008, "ink" if k % 3 or k else "red", up=(0, 0, s), pointed=False, lift=.002)
    m.solid_post((0, 0, 0), .15, .25)
    m.solid_post((0, 0, 0), .06, 2.1)
    m.marks["radius"] = [.3]
    m.marks["clock"] = [0, c, .0610, r]
    m.marks["tall"] = [1]
    return m


def lamp():
    """A lamp post. The paint "glass" shines by itself."""
    m = Prop("lamp", {"iron": TURF, "glass": ("ffe6a0", "f2c66a"), "flame": ("fff6d8", "ffe9b0"), "brass": BRASS, "rock": ROCK2, "red": RED})
    m.lathe([(.150, 0), (.156, .012), (.150, .045), (.132, .054), (.09, .056)], "rock", sides=14, crease=40, closed=False)
    m.lathe([(.108, .050), (.112, .080), (.080, .100), (.066, .19), (.076, .205), (.076, .230), (.046, .255), (.034, .34), (.025, 1.98), (.040, 2.00), (.040, 2.03), (.024, 2.05), (.022, 2.14)],
            "iron", sides=9, crease=45, closed=False)
    m.lathe([(.029, .955), (.044, .965), (.044, .995), (.028, 1.005)], "brass", sides=9, crease=45, closed=False)
    # Two tails hold the lantern, and a bar for a ladder or a basket of flowers.
    for a in (0, 180):
        _cat_tail_bracket(m, (np.cos(np.radians(a)) * .02, 1.955, 0), (np.cos(np.radians(a)), 0, 0), "iron", .90)
    for a in (45, 135, 225, 315):
        d = np.array([np.sin(np.radians(a)), 0, np.cos(np.radians(a))])
        m.beam([d * .018 + (0, 2.13, 0), d * .070 + (0, 2.150, 0), d * .088 + (0, 2.205, 0)], .014, .010, "iron", across=np.cross(d, (0, 1, 0)), edge=0)
    n, y0, y1, r0, r1 = 6, 2.200, 2.470, .092, .150
    ring = lambda r, y, k: np.array([np.sin(k / n * 2 * np.pi) * r, y, np.cos(k / n * 2 * np.pi) * r])
    m.lathe([(0, y0 - .016), (r0 + .010, y0 - .014), (r0 + .012, y0 + .004), (0, y0 + .006)], "iron", sides=n, crease=30)
    m.poly([ring(r0, y0, k) for k in range(n)] + [ring(r1, y1, k) for k in range(n)], [(k, (k + 1) % n, (k + 1) % n + n, k + n) for k in range(n)], "glass", 20, away=(0, (y0 + y1) / 2, 0))
    for k in range(n):
        m.cord([ring(r0 + .003, y0, k), ring(r1 + .003, y1, k)], .0085, "iron", sides=4, per=1, ends=False)
        # A lighter patch on each glass, where the flame is.
        a, b = ring(1, 0, k) * (1, 0, 1), ring(1, 0, k + 1) * (1, 0, 1)
        d = unit(a + b)
        mid = d * ((r0 + (r1 - r0) * .45) * np.cos(np.pi / n) + .002) + (0, y0 + (y1 - y0) * .45, 0)
        slope = unit(np.array([d[0] * (r1 - r0) * .87, y1 - y0, d[2] * (r1 - r0) * .87]))
        side = np.cross(d, (0, 1, 0))
        m.poly([mid + side * .030 * np.cos(t) + slope * (.062 if np.sin(t) > 0 else .045) * np.sin(t) + d * .002 for t in np.arange(8) / 8 * 2 * np.pi], [tuple(range(8))], "flame", 80, away=(0, mid[1], 0))
    m.lathe([(r1 + .002, y1 - .006), (r1 + .034, y1 - .002), (r1 + .030, y1 + .014), (.105, y1 + .060), (.060, y1 + .085), (.050, y1 + .105), (.028, y1 + .118), (0, y1 + .120)], "iron", sides=n * 2, crease=35, closed=False)
    # A cat's ears instead of a knob.
    m.bead((0, y1 + .150, 0), (.040, .034, .036), "iron", sides=8)
    for s in (-1, 1):
        m.lathe([(.016, 0), (.011, .020), (0, .040)], "iron", at=(.022 * s, y1 + .168, 0), turn=(0, 0, -18 * s), sides=5, crease=60, closed=False)
    m.solid_post((0, 0, 0), .13, .24)
    m.solid_post((0, 0, 0), .05, 2.6)
    m.marks["radius"] = [.25]
    m.marks["light"] = [0, (y0 + y1) / 2, 0]
    m.marks["tall"] = [1]
    return m


def lantern():
    """A lantern to hang up: its zero is the hook it hangs from."""
    m = Prop("lantern", {"iron": RED, "glass": ("ffe6a0", "f2c66a"), "flame": ("fff6d8", "ffe9b0"), "dark": DARK})
    m.hoop((0, -.034, 0), .030, .0056, "dark", turn=(90, 0, 0), sides=12, round_=3)
    m.lathe([(0, -.062), (.020, -.066), (.026, -.082), (.060, -.100), (.082, -.122), (.080, -.132), (.062, -.128)], "iron", sides=12, crease=40, closed=False)
    m.lathe([(.058, -.128), (.070, -.160), (.074, -.205), (.066, -.250), (.052, -.272)], "glass", sides=12, crease=60, closed=False)
    m.lathe([(.056, -.268), (.074, -.274), (.078, -.300), (.060, -.312), (0, -.314)], "iron", sides=12, crease=40, closed=False)
    m.hoop((0, -.200, 0), .0765, .0050, "dark", sides=12, round_=3)
    for k in range(4):
        a = k * np.pi / 2 + .4
        d = np.array([np.sin(a), 0, np.cos(a)])
        m.cord([d * .067 + (0, -.128, 0), d * .078 + (0, -.200, 0), d * .068 + (0, -.274, 0)], .0044, "dark", sides=4, per=1, ends=False)
    for s in (-1, 1):
        m.poly([(np.sin(t) * .018, -.205 + (.038 if np.cos(t) > 0 else .024) * np.cos(t), .0750 * s) for t in np.arange(8) / 8 * 2 * np.pi], [tuple(range(8))], "flame", 80, away=(0, -.2, 0))
    m.marks["radius"] = [.1]
    m.marks["light"] = [0, -.20, 0]
    return m


def lantern_wall():
    """A bracket to hang the lantern on: its zero is on the wall, and the lantern hangs in front (-Z)."""
    m = Prop("lantern_wall", {"iron": DARK})
    m.board((0, 0, -.008), (.050, .190, .016), "iron", edge=.005)
    m.beam([(0, .060, -.010), (0, .095, -.090), (0, .100, -.170), (0, .080, -.215), (0, .062, -.200)], [.018, .017, .016, .013, .010], .010, "iron", across=(1, 0, 0), edge=0, per=2)
    m.beam([(0, -.060, -.012), (0, -.040, -.058), (0, .014, -.092), (0, .094, -.110)], [.015, .013, .012, .011], .009, "iron", across=(1, 0, 0), edge=0)
    m.marks["radius"] = [.1]
    m.marks["hook"] = [0, .098, -.165]
    return m


def flagpole():
    """The pole; the flag itself is made by the game (cloth.gd)."""
    m = Prop("flagpole", {"cream": WHITE, "rock": ROCK, "rock2": ROCK2, "brass": BRASS, "rope": ROPE, "red": RED})
    m.lathe([(.034, 0), (.030, .8), (.024, 2.75)], "cream", sides=9, closed=False)
    m.lathe([(.042, .16), (.046, .18), (.046, .30), (.040, .32), (.030, .32)], "red", sides=9, crease=40, closed=False)
    m.lathe([(.024, 2.74), (.034, 2.752), (.034, 2.766), (.012, 2.776), (.026, 2.795), (.032, 2.815), (.022, 2.838), (0, 2.846)], "brass", sides=9, crease=50, closed=False)
    m.cobbles(lambda u, v: (np.sin(u * 2 * np.pi) * (.165 - .02 * v), .005 + .125 * v, np.cos(u * 2 * np.pi) * (.165 - .02 * v)), 2, 9, ["rock", "rock2"], high=.030, gap=.014)
    m.lathe([(.155, 0), (.140, .130), (0, .142)], "rock2", sides=14, closed=False)
    m.board((.040, .62, 0), (.030, .070, .014), "brass", edge=.003)
    m.cord([(.036, 2.70, 0), (.047, 1.6, .006), (.052, .64, 0)], .0035, "rope", sides=3, per=2, ends=False)
    m.solid_post((0, 0, 0), .16, .14)
    m.solid_post((0, 0, 0), .05, 2.4)
    m.marks["radius"] = [.25]
    m.marks["flag"] = [0, 2.70, 0]
    m.marks["tall"] = [1]
    return m


def broom():
    """A broom of birch twigs, to lean on a wall (its handle leans back, along +Z)."""
    m = Prop("broom", {"wood": HONEY, "twig": ("a4703f", "7a4f2b"), "twig2": ("c18d50", "906537"), "string": RED})
    with m.put((0, .0, -.12), turn=(12, 0, 0)):
        m.cord([(0, .24, 0), (.005, .60, 0), (-.003, 1.02, 0)], [.0145, .0135, .0130], "wood", sides=7, per=2)
        m.lathe([(.086, .0), (.090, .05), (.070, .16), (.034, .27), (.026, .30), (0, .31)], paint=lambda b, i: "twig" if i % 2 else "twig2", sides=16, folds=8, deep=[.16, .12, .10, .08, .05, 0], crease=20, closed=False, flat=.62)
        rng = m.rng
        for k in range(24):
            a = rng.uniform(0, 2 * np.pi)
            d = np.array([np.sin(a), 0, np.cos(a) * .62])
            q = rng.uniform(.5, 1.1)
            m.poly([d * .030 * q + (-.004, .22, 0), d * .030 * q + (.004, .22, 0), d * .092 * q + (rng.uniform(-.01, .01), rng.uniform(-.018, .01), 0)], [(0, 1, 2), (2, 1, 0)], "twig" if k % 2 else "twig2")
        for y, r in ((.235, .046), (.262, .040)):
            m.lathe([(r - .004, y - .008), (r, y), (r - .004, y + .008)], "string", sides=12, flat=.70, crease=60, closed=False)
    m.marks["radius"] = [.15]
    return m


def ladder():
    """A ladder to lean on a wall or a tree (it leans back, along +Z); seven rungs, one of them new."""
    m = Prop("ladder", {"wood": WOOD2, "wood2": HONEY, "end": PALE, "rope": ROPE, "red": RED})
    with m.put((0, 0, -.18), turn=(14, 0, 0)):
        for s in (-1, 1):
            m.beam([(.185 * s, 0, 0), (.165 * s, .9, 0), (.145 * s, 1.78, 0)], .034, .048, "wood", across=(1, 0, 0), edge=.007, end="end")
        for k in range(7):
            y = .19 + k * .235
            x = .185 - .0224 * y
            m.lathe([(0, -x - .012), (.0145, -x - .010), (.0165, 0), (.0145, x + .010), (0, x + .012)], "end" if k == 4 else "wood2", at=(0, y, 0), turn=(0, 0, 90 + m.rng.uniform(-2, 2)), sides=7, crease=50)
        for s, y in ((-1, .19 + 4 * .235), (1, .19 + 4 * .235)):
            x = (.185 - .0224 * y) * s
            for k in range(3):
                m.hoop((x, y - .014 + .014 * k, 0), .032, .0065, "rope", sides=8, round_=4, flat=1.0)
    m.wonky(.003)
    m.solid_box((0, .85, .03), (.42, 1.7, .10))
    m.marks["radius"] = [.3]
    return m


def well():
    """A well with a shingled roof, a winch and a bucket."""
    m = Prop("well", {"rock": ROCK, "rock2": ROCK2, "rock3": ROCK3, "wood": WOOD2, "wood2": WOOD, "red": RED, "red2": ("c4473f", "8e2c2e"), "dark": COFFEE})
    R = .50
    m.lathe([(R - .02, 0), (R - .035, .44)], "rock2", sides=24, closed=False)
    m.cobbles(lambda u, v: (np.sin(u * 2 * np.pi) * (R - .012 * v), .008 + .435 * v, np.cos(u * 2 * np.pi) * (R - .012 * v)), 4, 14, ["rock", "rock2", "rock3", "rock"], high=.040, gap=.018, soft=.24)
    n = 13
    for i in range(n):
        a0, a1 = (i + .04) / n * 2 * np.pi, (i + .96) / n * 2 * np.pi
        y = .505 + m.rng.uniform(-.006, .006)
        r0, r1 = R - .15, R + .045 + m.rng.uniform(-.01, .01)
        ring = [(np.sin(a) * r, np.cos(a) * r) for a, r in ((a0, r0), (a0, r1), ((a0 + a1) / 2, r1), (a1, r1), (a1, r0), ((a0 + a1) / 2, r0))]
        c = np.mean(ring, axis=0)
        pts = [(c[0] + (x - c[0]) * .86, y + .012, c[1] + (z - c[1]) * .86) for x, z in ring] + [(x, y - .006, z) for x, z in ring] + [(x, .435, z) for x, z in ring]
        faces = [tuple(range(6))] + [(k, (k + 1) % 6, (k + 1) % 6 + 6, k + 6) for k in range(6)] + [(k + 6, (k + 1) % 6 + 6, (k + 1) % 6 + 12, k + 12) for k in range(6)]
        m.poly(pts, faces, ("rock3", "rock", "rock2")[i % 3], 40, away=(c[0], .47, c[1]))
    m.lathe([(R - .145, .47), (R - .155, .20), (0, .20)], "dark", sides=16, closed=False, crease=30, inner=True)
    for s in (-1, 1):
        m.beam([(.47 * s, .455, 0), (.47 * s, 1.36, 0)], .075, .070, "wood", across=(1, 0, 0), edge=.010)
        m.beam([(.47 * s, 1.18, 0), (.36 * s, 1.36, 0)], .045, .040, "wood2", across=(0, 0, 1), edge=0)
        for k in (-1, 1):
            m.beam([(.47 * s, 1.06, .02 * k), (.47 * s, 1.27, .30 * k)], .042, .036, "wood2", across=(1, 0, 0), edge=0)
        # The gable, with a hole for a swallow.
        m.cut([(-.436, 0), (.436, 0), (0, .337)], .026, "wood", at=(.50 * s, 1.265, 0), turn=(0, 90, 0), edge=.005, holes=[ellipse(.036, n=8, at=(0, .105))[::-1]])
    # (rows of shingles on both sides; the ridge has a cap and two ears)
    m.gable(1.24, .98, 1.235, 1.610, 4, 8, ["red", "red2", "red", "red2", "red"], thick=.024)
    for s in (-1, 1):
        m.poly([(-.60, 1.225, .485 * s), (.60, 1.225, .485 * s), (.60, 1.600, 0), (-.60, 1.600, 0)], [(0, 1, 2, 3)], "wood2", away=(0, 3, 0))
        for k in (-1, 1):
            m.beam([(.622 * s, 1.226, .500 * k), (.622 * s, 1.612, 0)], .062, .030, "wood", across=(0, 1, .7 * k), edge=.006, plain=True)
    m.beam([(-.66, 1.628, 0), (0, 1.622, 0), (.66, 1.628, 0)], .060, .040, "wood", across=(0, 0, 1), edge=.010)
    for s in (-1, 1):
        with m.put((.625 * s, 1.645, 0), turn=(0, 90, 0)):
            m.cut([(-.042, -.02), (.042, -.02), (.044, .070), (.014, .034), (-.014, .034), (-.044, .070)], .030, "wood", edge=.005)
    # The winch: a log with the rope round it, and a handle.
    m.lathe([(0, -.55), (.030, -.548), (.030, -.40), (.056, -.395), (.058, .395), (.030, .40), (.030, .60), (0, .602)], "wood2", at=(0, .930, 0), turn=(0, 0, 90), sides=10, crease=40)
    for k in range(8):
        m.hoop((-.105 + .027 * k, .930, 0), .066, .0145, "rock3", turn=(0, 0, 90 + m.rng.uniform(-3, 3)), sides=9, round_=3)
    m.beam([(-.600, .930, 0), (-.610, .800, .055)], .034, .022, "wood", across=(1, 0, 0), edge=0)
    m.lathe([(0, -.075), (.017, -.073), (.019, 0), (.017, .073), (0, .075)], "red", at=(-.665, .795, .057), turn=(0, 0, 90), sides=7, crease=50)
    m.cord([(.02, .925, -.068), (.02, .760, -.060), (.02, .645, -.055)], .0085, "rock3", sides=4, per=1, ends=False)
    # The bucket hangs over the opening.
    with m.put((.02, .400, -.055), turn=(0, 20, 0)):
        m.lathe([(0, .0), (.078, 0), (.098, .165), (.086, .165), (.080, .120)], paint=lambda b, i: ("wood", "wood" if i % 2 else "wood2", "wood", "wood2")[b], sides=12, crease=30, closed=False)
        m.lathe([(.082, .125), (0, .128)], "dark", sides=12, closed=False)
        for y in (.035, .130):
            r = .078 + .020 * y / .165
            m.lathe([(r, y - .010), (r + .005, y - .008), (r + .006, y + .010), (r + .001, y + .012)], "dark", sides=12, crease=30, closed=False)
        m.cord([(-.098, .155, 0), (-.075, .215, 0), (0, .245, 0), (.075, .215, 0), (.098, .155, 0)], .006, "dark", sides=4, per=2)
    # Grass and a few flowers round its foot.
    with m.wind(.0, -.2, .5):
        for a in (.5, 2.6, 4.1):
            m.posy((np.sin(a) * (R + .06), 0, np.cos(a) * (R + .06)), .09, .12, [("red", "rock3")], "wood2", "wood2", many=0, size=.05, leaves=0)
    m.wonky(.005)
    m.solid_post((0, 0, 0), R + .02, .52)
    for s in (-1, 1):
        m.solid_post((.47 * s, .5, 0), .06, .85)
    m.marks["radius"] = [.75]
    return m


# ---- paper lanterns for Props.lights() (scripts/cloth.gd): they hang from y = 0

PAPER = {"one": ("e8483f", "b22f36"), "two": ("f6cf5a", "d39a38"), "three": ("fdf0cf", "e3c99a"), "four": ("8fcf98", "559b74"),
         "dark": DARK, "ink": COFFEE, "rope": ROPE, "tassel": RED}


def _paper(m, rows, sides=11):
    """The paper between its ribs, a little hollow from rib to rib."""
    line = []
    for k, (r, y) in enumerate(rows):
        line.append((r, y))
        if k < len(rows) - 1:
            q = rows[k + 1]
            line.append(((r + q[0]) / 2 - .0035, (y + q[1]) / 2))
    m.lathe(line, "one", sides=sides, crease=24, closed=False)
    for r, y in rows[1:-1]:
        m.lathe([(r + .0020, y - .0034), (r + .0020, y + .0034)], "ink", sides=sides, crease=60, closed=False)  # (kyla: one band, not two)


def _lantern_ends(m, top, low, r, tassel=.085):
    m.cord([(0, .004, 0), (0, top + .02, 0)], .0045, "rope", sides=4, per=1, ends=False)
    m.lathe([(r * 1.06, top - .004), (r * 1.10, top + .010), (r * .70, top + .020), (0, top + .024)], "dark", sides=9, crease=40, closed=False)
    m.lathe([(0, low - .016), (r * .66, low - .014), (r * 1.06, low - .004), (r * 1.02, low + .006)], "dark", sides=9, crease=40, closed=False)
    m.bead((0, low - .026, 0), .012, "two", sides=6)
    m.lathe([(0, low - .034 - tassel), (.0125, low - .034 - tassel), (.0085, low - .040), (0, low - .034)], "tassel", sides=6, folds=3, deep=[0, .2, .1, 0], crease=50)


def paper_lantern_round():
    m = Prop("paper_lantern_round", PAPER)
    low, top = -.275, -.055
    rows = [(.052, low), (.098, low + .030), (.122, low + .070), (.129, low + .110), (.122, low + .150), (.098, low + .190), (.052, top)]
    _paper(m, rows)
    _lantern_ends(m, top, low, .052)
    m.marks["radius"] = [.14]
    return m


def paper_lantern_long():
    m = Prop("paper_lantern_long", PAPER)
    low, top = -.350, -.055
    rows = [(.050, low), (.080, low + .032), (.092, low + .080), (.095, low + .1475), (.092, low + .215), (.080, low + .263), (.050, top)]
    _paper(m, rows, 10)
    _lantern_ends(m, top, low, .050, .07)
    m.marks["radius"] = [.11]
    return m


def paper_lantern_cat():
    """A cat's round head of paper, with a face on both sides."""
    m = Prop("paper_lantern_cat", PAPER)
    low, top = -.262, -.060
    rows = [(.052, low), (.108, low + .026), (.138, low + .066), (.144, low + .102), (.134, low + .140), (.104, low + .176), (.050, top)]
    _paper(m, rows, 12)
    for s in (-1, 1):
        a, b, c = np.array([.050 * s, -.074, 0]), np.array([.126 * s, -.128, 0]), np.array([.128 * s, -.018, 0])
        d = np.array([0, 0, .030])
        pts = [a - d, a + d, b - d * .9, b + d * .9, c]
        m.poly(pts, [(0, 2, 4), (1, 4, 3), (0, 4, 1), (2, 3, 4)], "one", 30, away=(.10 * s, -.085, 0))
        for z in (-1, 1):
            q = [p + (0, 0, z * .0015) for p in (a * .82 + c * .10 + b * .08 + d * z * .82, b * .80 + c * .12 + a * .08 + d * z * .74, c * .74 + a * .13 + b * .13 + d * z * .22)]
            m.poly(q, [(0, 1, 2)], "tassel", away=(.10 * s, -.085, 0))

    def face(a, y, more=.0032):
        r = float(np.interp(y, [r_[1] for r_ in rows], [r_[0] for r_ in rows])) + more
        return np.array([np.sin(a) * r, y, -np.cos(a) * r])
    for back in (0, np.pi):
        for s in (-1, 1):
            m.ribbon([face(back + a * s, y) for a, y in ((.20, -.164), (.31, -.152), (.44, -.153), (.55, -.166))], .0085, "ink", up=face(back + .37 * s, -.16) * (1, 0, 1), lift=.002)
            m.ribbon([face(back + a * s, y) for a, y in ((0, -.196), (.07, -.206), (.16, -.206), (.23, -.197))], .0062, "ink", up=face(back + .1 * s, -.2) * (1, 0, 1), lift=.002)
            for y in (-.186, -.202):
                m.ribbon([face(back + a * s, y - .004 * k) for k, a in enumerate((.42, .60, .80))], .0045, "ink", up=face(back + .6 * s, -.19) * (1, 0, 1), lift=.002)
        m.poly([face(back - .055, -.183, .005), face(back + .055, -.183, .005), face(back, -.1955, .005)], [(0, 1, 2)], "tassel", away=(0, -.19, 0))
    _lantern_ends(m, top, low, .050, .07)
    m.marks["radius"] = [.15]
    return m


def pole():
    """A pole for bunting and strings of lanterns: red and white like a stick of candy, with a golden ball."""
    m = Prop("pole", {"red": RED, "white": WHITE, "brass": BRASS, "wood": WOOD2, "wood2": WOOD3, "green": TURF, "moss": MOSS})
    high, sides, rows = 2.52, 8, 16
    points, faces, paints = [], [], []
    for j in range(rows + 1):
        t = j / rows
        for i in range(sides):
            a = (i / sides + t * 1.6) * 2 * np.pi           # (every ring is turned a little further: so the stripe winds up)
            points.append((np.sin(a) * (.046 - .012 * t), .14 + (high - .14) * t, np.cos(a) * (.046 - .012 * t)))
    for j in range(rows):
        for i in range(sides):
            k = (i + 1) % sides
            faces.append((j * sides + i, j * sides + k, (j + 1) * sides + k, (j + 1) * sides + i))
            paints.append("red" if i % 4 < 2 else "white")
    m.poly(points, faces, paints, 80, away=(0, high / 2, 0))
    # It stands in a wooden cross with four feet.
    for a in (0, 90):
        with m.put((0, 0, 0), turn=(0, a + 20, 0)):
            m.beam([(-.30, .043, 0), (.30, .043, 0)], .080, .060 if a else .062, "wood" if a else "wood2", across=(0, 0, 1), edge=.012)
            for s in (-1, 1):
                m.beam([(.22 * s, .066, 0), (.030 * s, .270, 0)], .044, .030, "wood2" if a else "wood", across=(0, 0, 1), edge=.006, plain=True)
    m.lathe([(.062, .06), (.066, .10), (.058, .150), (.048, .165)], "green", sides=12, crease=50, closed=False)
    m.lathe([(.034, high - .01), (.056, high), (.056, high + .016), (.030, high + .026), (.030, high + .036)], "brass", sides=12, crease=45, closed=False)
    m.bead((0, high + .088, 0), .062, "brass", sides=11)
    # Two hooks for ropes.
    for s in (-1, 1):
        m.cord([(.030 * s, high - .085, 0), (.075 * s, high - .085, 0), (.092 * s, high - .060, 0), (.080 * s, high - .036, 0)], .0085, "brass", sides=4, per=2)
    m.wonky(.006, 1.4)
    m.marks["hook"] = [0, high - .05, 0]
    m.solid_post((0, 0, 0), .10, 1.6)
    m.marks["radius"] = [.32]
    return m


MODELS = {
    "prop_paper_lantern_round": paper_lantern_round, "prop_paper_lantern_long": paper_lantern_long, "prop_paper_lantern_cat": paper_lantern_cat, "prop_pole": pole,
    "prop_barrel": barrel,
    "prop_barrel_apples": lambda: barrel("apples"),
    "prop_barrel_water": lambda: barrel("water"),
    "prop_crate": crate,
    "prop_crate_apples": crate_apples,
    "prop_crate_fish": crate_fish,
    "prop_crate_cabbages": crate_cabbages,
    "prop_crate_bottles": crate_bottles,
    "prop_sack": sack,
    "prop_sack_flour": lambda: sack_open("flour"),
    "prop_sack_grain": lambda: sack_open("grain"),
    "prop_basket": basket,
    "prop_basket_apples": basket_apples,
    "prop_basket_berries": basket_berries,
    "prop_basket_bread": basket_bread,
    "prop_market_umbrella": market_umbrella,
    "prop_wheelbarrow": wheelbarrow,
    "prop_wheelbarrow_flowers": lambda: wheelbarrow(True),
    "prop_handcart": handcart,
    "prop_wagon": wagon,
    "prop_wagon_hay": lambda: wagon(True),
    "prop_bicycle": bicycle,
    "prop_flower_bucket": flower_bucket,
    "prop_flower_pot_1": flower_pot_1,
    "prop_flower_pot_2": flower_pot_2,
    "prop_flower_pot_3": flower_pot_3,
    "prop_flower_pot_4": flower_pot_4,
    "prop_planter_box": planter_box,
    "prop_planter_round": planter_round,
    "prop_notice_board": notice_board,
    "prop_notice_board_blank": lambda: notice_board(True),
    "prop_signpost": signpost,
    "prop_signpost_arm": signpost_arm,
    "prop_mailbox": mailbox,
    "prop_clock_post": clock_post,
    "prop_lamp": lamp,
    "prop_lantern": lantern,
    "prop_lantern_wall": lantern_wall,
    "prop_flagpole": flagpole,
    "prop_broom": broom,
    "prop_ladder": ladder,
    "prop_well": well,
}
