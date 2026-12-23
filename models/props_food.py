"""Things to eat, on their plates and boards. They are a little bigger than in life, so that one sees them from a child's height."""
import numpy as np

from prop_kit import (BRASS, COFFEE, CRUST, DARK, DENIM, GINGER, HONEY, IRON, LEAF, LEMON, MOSS, PALE, PINK, PLUM, Prop, RED, ROCK, ROPE, ROSE,
                      SAND, STRAW, TURF, WHITE, WICKER, WICKER2, WILLOW, WOOD, WOOD2, WOOD3, YELLOW, curve, ellipse, heart, smooth, unit)
from props_seats import _plate

CRUMB = ("fbe9c0", "e2c48e")
SPONGE = ("f6d58a", "d8ac5c")
COCOA = ("8a5638", "5f3826")
BLUE = ("56608f", "383f66")
GREEN = ("a9c95a", "7d9f3f")
CARROT = ("f0863a", "c4602a")
MELON = ("ef5a5a", "c23b48")
STEEL = ("d9d6c6", "a4a196")


# ---- fruit, used by many

def apple(m, at, r, paint, stem="stem", leaf=None, turn=(0, 0, 0), sides=8, heap=False):
    """`heap`: one of many in a crate, whose lower side nobody sees."""
    with m.put(at, turn):
        m.lathe(([] if heap else [(0, .10 * r), (.45 * r, .0)]) + [(.88 * r, .45 * r), (.98 * r, 1.05 * r), (.70 * r, 1.62 * r), (.30 * r, 1.70 * r), (0, 1.48 * r)], paint, sides=sides, crease=80, closed=not heap)
        m.cord([(0, 1.45 * r, 0), (.10 * r, 2.05 * r, .04 * r)], .07 * r, stem, sides=3, per=1)
        if leaf:
            m.leaf((.05 * r, 1.85 * r, 0), (.85 * r, 2.15 * r, .35 * r), .42 * r, leaf)


def pear(m, at, r, paint, stem="stem", leaf=None, turn=(0, 0, 0), sides=8, heap=False):
    with m.put(at, turn):
        m.lathe(([] if heap else [(0, .06 * r), (.50 * r, .0)]) + [(.95 * r, .50 * r), (.92 * r, 1.10 * r), (.55 * r, 1.80 * r), (.40 * r, 2.30 * r), (.18 * r, 2.55 * r), (0, 2.50 * r)], paint, sides=sides, crease=80, closed=not heap)
        m.cord([(0, 2.45 * r, 0), (.10 * r, 2.95 * r, .0)], .06 * r, stem, sides=3, per=1)
        if leaf:
            m.leaf((.05 * r, 2.75 * r, 0), (.95 * r, 2.95 * r, .20 * r), .45 * r, leaf)


def strawberry(m, at, r, paint="red", green="leaf", turn=(0, 0, 0), sides=7, seeds=None):
    """Its tip points up along y, as it stands on a cake."""
    with m.put(at, turn):
        m.lathe([(.80 * r, .03 * r), (1.0 * r, .55 * r), (.72 * r, 1.35 * r), (.25 * r, 1.95 * r), (0, 2.05 * r)], paint, sides=sides, crease=80, closed=False)
        if green:
            m.lathe([(0, .04 * r), (.82 * r, .04 * r)], paint, sides=sides, closed=False)
            m.bloom((0, .02 * r, 0), 2.0 * r, green, petals=5, turn=(180, 0, 0), cup=.0, notch=.35, both=False)
        if seeds:
            for k in range(5):
                a = k * 2.4
                y = (.55 + .22 * k) * r
                q = np.interp(y / r, [.55, 1.35, 1.95], [1.0, .72, .25]) * r
                m.spot((np.sin(a) * q, y, np.cos(a) * q), .16 * r, .22 * r, seeds, up=(np.sin(a), .35, np.cos(a)), sides=4, lift=.02 * r)


def drips(m, wide, top, down, paint, many=9, at=(0, 0, 0), thick=.006, arc=(0, 360)):
    """Icing that has run over the edge of something round: `down` = the shortest and the longest drop."""
    whole = arc[1] - arc[0] >= 360
    steps = ((.0, .0), (.12, .72), (.34, 1.0), (.66, 1.0), (.88, .72))
    ends = m.rng.uniform(down[0], down[1], many)
    points, faces = [], []
    count = many * len(steps) + (0 if whole else 1)
    for i in range(count):
        k, (f, high) = i // len(steps), steps[i % len(steps)]
        long = down[0] * .35 + (ends[k % many] - down[0] * .35) * high
        a = np.radians(arc[0] + (arc[1] - arc[0]) * (k + f) / many)
        d = np.array([np.sin(a), 0, np.cos(a)])
        fat = thick * (.45 + .75 * high)
        points += [d * (wide - .012) + (0, top + thick * .7, 0), d * (wide + thick * .4) + (0, top - .002, 0), d * (wide + fat) + (0, top - long * .78, 0), d * (wide - .001) + (0, top - long, 0)]
    n = count if whole else count - 1
    for i in range(n):
        j = (i + 1) % count
        for r in range(3):
            faces.append((i * 4 + r, i * 4 + r + 1, j * 4 + r + 1, j * 4 + r))
    with m.put(at):
        m.poly(points, faces, paint, 70)


# ---- bread and cheese

def bread():
    """A round loaf on its board, with two slices cut off."""
    m = Prop("bread", {"crust": CRUST, "crumb": CRUMB, "flour": ("f3d9a2", "d3ae6c"), "wood": WOOD2, "end": PALE, "dark": WOOD3}, cell=.009, tris=420)
    board = smooth([(-.215, -.10), (-.215, .10), (-.18, .118), (.17, .118), (.205, .10), (.215, .035), (.255, .030), (.30, .034), (.318, 0), (.30, -.034), (.255, -.030), (.215, -.035), (.205, -.10), (.17, -.118), (-.18, -.118)], 2)
    m.cut(board, .020, "wood", at=(0, .010, 0), turn=(-90, 0, 0), edge=.005, holes=[ellipse(.011, n=7, at=(.285, 0))[::-1]])
    for z in (-.05, .04):
        m.ribbon([(-.19, .0205, z), (0, .0205, z + .006), (.18, .0205, z)], .006, "dark")
    with m.put((-.045, .02, .012), turn=(0, 12, 0)):
        m.ball((0, .058, 0), (.142, .070, .098), "crust")
        m.slab((0, -.03, 0), (.4, .05, .4), "crust", how="cut", melt=.015)
        m.slab((.170, .06, 0), (.16, .3, .4), "crust", how="cut", melt=0, soft=.002)
        m.ball((.094, .055, 0), (.012, .049, .068), "crumb", how="paint", melt=0)
        for k in range(4):
            x = -.095 + k * .046
            high = .058 + .070 * np.sqrt(1 - (x / .142) ** 2)
            line = [(x - .026, high - .016, -.055), (x - .008, high + .002, -.018), (x + .010, high + .002, .018), (x + .028, high - .016, .055)]
            m.rope(line, [.006, .0125, .0125, .006], "flour", how="paint", melt=0, per=2)
    slice_ = smooth([(-.080, 0), (-.086, .030), (-.070, .078), (0, .102), (.070, .078), (.086, .030), (.080, 0), (0, -.004)], 2)
    m.cut(slice_, .017, "crumb", at=(.085, .0225, -.012), turn=(0, 90 + 12, -0), edge=.004, rim="crust")
    m.cut(slice_, .017, "crumb", at=(.150, .029, -.005), turn=(-78, 65, 0), edge=.004, rim="crust")
    m.marks["radius"] = [.3]
    return m


def cheese():
    """A yellow cheese with holes; a piece has been cut out of it and waits in front."""
    m = Prop("cheese", {"rind": ("eda93c", "bf7d28"), "cheese": ("fbdf7e", "dcb04a"), "hole": ("dba83e", "b5822c"), "wood": WOOD2, "dark": WOOD3, "leaf": LEAF, "red": RED})
    m.lathe([(0, 0), (.150, 0), (.158, .006), (.158, .015), (.150, .020), (0, .020)], "wood", sides=20, crease=40)
    rim = [(0, .020), (.108, .020), (.118, .030), (.120, .056), (.117, .084), (.106, .094), (0, .094)]
    side = lambda a: np.array([np.sin(np.radians(a)), 0, np.cos(np.radians(a))])

    def piece(at, turn, arc, sides, spots):
        with m.put(at, turn):
            m.lathe(rim, "rind", sides=sides, arc=arc, crease=50, inside="cheese")
            for end, r, y, w in spots:
                d = side(arc[end])
                look = np.cross(d, (0, 1, 0)) * (-1 if end == 0 else 1)
                # A hole is dark, with a lit edge below.
                m.spot(d * r + (0, y, 0), w, w * .9, "hole", up=look, along=d, sides=9, lift=.0012)
    piece((.0, 0, .015), (0, 0, 0), (218, 506), 18, ((0, .048, .064, .024), (0, .088, .046, .017), (0, .076, .079, .011), (1, .042, .045, .018), (1, .080, .068, .023), (1, .096, .038, .012)))
    # Holes in its top as well.
    for x, z, w in ((-.050, .050, .026), (.040, .072, .018), (.078, .010, .022), (-.080, -.005, .014), (.0, .030, .013)):
        m.spot((x, .094, z + .015), w, w, "hole", sides=9, lift=.0015)
    piece((-.018, 0, -.052), (0, 172, 0), (-31, 31), 5, ((0, .060, .062, .022), (0, .092, .040, .013), (1, .078, .050, .019), (1, .046, .072, .013)))
    # A paper flag on a stick.
    m.cord([(.035, .09, .055), (.037, .165, .052)], .0018, "dark", sides=4, per=1)
    for s in (-1, 1):
        m.poly([(.037, .162, .052), (.037, .138, .0525), (.082, .148, .058)], [(0, 1, 2) if s > 0 else (2, 1, 0)], "red")
    m.leaf((.10, .022, -.085), (.135, .034, -.030), .036, "leaf")
    m.leaf((.10, .022, -.085), (.150, .030, -.075), .030, "leaf")
    m.marks["radius"] = [.17]
    return m


def _korvapuusti(m, at, turn, scale=1.0):
    """A Finnish cinnamon bun: a roll that has been pressed in the middle, so that both its ends stand up like ears."""
    with m.put(at, turn, scale):
        rows = [(0, -.051), (.036, -.049), (.0455, -.036), (.044, -.018), (.0405, 0), (.044, .018), (.0455, .036), (.036, .049), (0, .051)]
        with m.put((0, .037, 0), turn=(0, 0, 90)):
            m.lathe(rows, "bun", sides=11, crease=80, flat=1.10)
        for s in (-1, 1):
            spiral = [(.0520 * s, .037 + np.sin(a) * r * .92, np.cos(a) * r) for a, r in ((t * .95 + .6, .0335 - .0031 * t) for t in range(11))]
            m.ribbon(spiral, .0075, "cinnamon", up=(s, 0, 0), pointed=True, lift=.0022)
        # The press of a finger, and sugar like small hail.
        m.ribbon([(-.004, .0720, -.028), (0, .0785, 0), (.004, .0720, .028)], .011, "cinnamon", pointed=True, lift=.0010, per=2)
        for k in range(6):
            x, z = (.018 + .022 * m.rng.random()) * (-1) ** k, m.rng.uniform(-.022, .022)
            m.dome((x, .0795 - z * z * 11, z), .0052, .0055, "sugar", sides=4, rows=1, turn=(m.rng.uniform(-20, 20), 40 * k, 0))


def buns():
    m = Prop("buns", {"bun": ("dc9c50", "b06c34"), "cinnamon": ("7d4527", "57301d"), "sugar": WHITE, "cream": WHITE, "blue": DENIM, "napkin": RED})
    _plate(m, (0, 0, 0), .165, "cream", "blue")
    m.cut([(-.10, -.10), (.10, -.10), (.10, .10), (-.10, .10)], .003, "napkin", at=(0, .0085, 0), turn=(-90, 38, 0), edge=0, back=False)
    for x, z, a in ((-.056, -.062, 14), (.064, -.046, -34), (.052, .064, 22), (-.066, .046, -16)):
        _korvapuusti(m, (x, .010, z), (0, a, 0), 1.05)
    _korvapuusti(m, (.000, .080, -.004), (3, 52, -4), 1.05)
    m.marks["radius"] = [.19]
    return m


# ---- cakes

def _stand(m, wide, high, paint, rim, foot=.075):
    m.lathe([(foot, 0), (foot * 1.02, .006), (foot * .55, .020), (.020, .034), (.017, high * .6), (.030, high - .010), (wide, high + .003, rim), (wide * 1.01, high + .012, rim), (wide * .96, high + .010, paint), (0, high + .009)],
            paint, sides=18, crease=45, closed=False)


def cake():
    """A chocolate cake with pink icing that has run down its sides; somebody has had a piece."""
    m = Prop("cake", {"cocoa": COCOA, "cream": WHITE, "pink": PINK, "red": RED, "plate": LEMON, "rim": TURF, "yellow": YELLOW, "jam": ("b3263b", "7f1c2e")})
    with m.put(turn=(0, 195, 0)):      # (its open side to the front)
        _stand(m, .165, .085, "plate", "rim")
        y = .094
        arc = (32, 338)
        m.lathe([(0, y), (.126, y), (.128, y + .034), (.130, y + .040), (.130, y + .050), (.128, y + .056), (.128, y + .092), (.122, y + .099), (0, y + .100)], sides=20, arc=arc, crease=45,
                paint=lambda b, i: ("cocoa", "cocoa", "cream", "cream", "cream", "cocoa", "pink", "pink")[b], inside=["cocoa", "cocoa", "cream", "jam", "cream", "cocoa", "pink", "pink"])
        drips(m, .128, y + .099, (.016, .058), "pink", many=11, arc=arc)
        # Sprinkles, and cherries on dabs of cream.
        for k in range(16):
            a, r = np.radians(m.rng.uniform(arc[0] + 8, arc[1] - 8)), m.rng.uniform(.02, .075)
            m.board((np.sin(a) * r, y + .1025, np.cos(a) * r), (.012, .003, .0035), ("red", "yellow", "cream", "rim")[k % 4], turn=(0, m.rng.uniform(0, 180), 0), edge=0)
        for k in range(6):
            a = np.radians(arc[0] + 26 + k * 51)
            c = np.array([np.sin(a) * .098, y + .098, np.cos(a) * .098])
            m.lathe([(.020, 0), (.021, .006), (.012, .015), (0, .020)], "cream", at=c, sides=7, folds=0, crease=70, closed=False)
            m.bead(c + (0, .022, 0), (.0130, .0125, .0130), "red", sides=7)
            m.cord([c + (0, .030, 0), c + (.006, .052, .003)], .0016, "rim", sides=3, per=1)
    m.marks["radius"] = [.18]
    return m


def strawberry_cake():
    """The cake of every Finnish summer: sponge, whipped cream and strawberries."""
    m = Prop("strawberry_cake", {"cream": WHITE, "sponge": SPONGE, "red": RED, "leaf": LEAF, "rose": ROSE, "blue": DENIM, "lace": LEMON})
    _plate(m, (0, 0, 0), .185, "lace", "blue")
    with m.put(turn=(0, 200, 0)):      # (its open side to the front)
        arc = (24, 344)
        y = .008
        m.lathe([(0, y), (.138, y), (.141, y + .030), (.141, y + .036), (.141, y + .046), (.141, y + .076), (.141, y + .086), (.141, y + .094), (.128, y + .102), (0, y + .103)], "cream", sides=24, arc=arc, crease=50,
                folds=24, deep=[0, .012, .012, .012, .012, .012, .012, .012, .006, 0], calm=.7, inside=["sponge", "sponge", "rose", "cream", "sponge", "rose", "cream", "cream", "cream"])
        m.lathe([(.126, y + .1032), (0, y + .1042)], "lace", sides=20, arc=arc)
        for k in range(12):
            a = np.radians(arc[0] + 13 + k * 26.6)
            m.lathe([(.025, .002), (.017, .015), (0, .028)], "cream", at=(np.sin(a) * .115, y + .100, np.cos(a) * .115), sides=8, folds=4, deep=[.14, .16, 0], crease=60, closed=False)
        for k, (r, a) in enumerate(((0, 0), (.046, 30), (.048, 102), (.046, 174), (.048, 246), (.046, 318), (.082, 66), (.082, 138), (.082, 210), (.082, 282))):
            a = np.radians(a)
            lean = 0 if r == 0 else 16
            strawberry(m, (np.sin(a) * r, y + .100, np.cos(a) * r), .021 * m.rng.uniform(.9, 1.1), "red", None, turn=(np.cos(a) * lean, 0, -np.sin(a) * lean), seeds="lace" if k < 7 else None)
    # One has rolled down, with its green cap on.
    strawberry(m, (.150, .034, -.095), .022, "red", "leaf", turn=(96, 40, 0), seeds="lace")
    m.leaf((-.02, y + .112, -.02), (-.035, y + .140, -.050), .026, "leaf")
    m.marks["radius"] = [.2]
    return m


def pie():
    """A blueberry pie with a lattice; one piece is gone, and the juice has run."""
    m = Prop("pie", {"crust": ("e0a75a", "b37638"), "berry": BLUE, "berry2": ("6d78ad", "474f80"), "dish": WHITE, "red": RED, "crumb": CRUMB})
    m.lathe([(0, .004), (.105, 0), (.112, .006), (.148, .046, "red"), (.153, .049, "red"), (.146, .050, "dish"), (.112, .012, "dish"), (0, .010)], "dish", sides=22, crease=45, closed=False)
    with m.put(turn=(0, 198, 0)):      # (its open side to the front)
        arc = (28, 336)
        m.lathe([(0, .012), (.106, .012), (.130, .042), (.130, .046), (0, .048)], paint=lambda b, i: ("crust", "crust", "crust", "berry")[b], sides=20, arc=arc, crease=40, inside=["crust", "berry", "berry", "berry"])
        # The rim, crimped with a fork.
        n = 34
        ring = [(np.sin(a) * .136, .052 + .003 * (k % 2), np.cos(a) * .136) for k, a in enumerate(np.radians(np.linspace(arc[0], arc[1], n)))]
        m.cord(ring, [.0125 if k % 2 else .0155 for k in range(n)], "crust", sides=4, per=1)
        for way in (0, 1):
            for k in range(-2, 3):
                q = k * .046
                half = np.sqrt(.134 ** 2 - q * q)
                line = []
                for t in np.linspace(-half, half, 6):
                    p = np.array([t, 0, q]) if way == 0 else np.array([q, 0, t])
                    a = np.degrees(np.arctan2(p[0], p[2])) % 360
                    inside = arc[0] + 3 < a < arc[1] - 3 or np.hypot(p[0], p[2]) < .012
                    line.append(p + (0, .0515 + .0035 * np.cos((t / .046 + k + way) * np.pi), 0) if inside else None)
                run = []
                for p in line + [None]:
                    if p is not None:
                        run.append(p)
                    elif len(run) > 1:
                        m.beam(run, .018, .006, "crust", across=(0, 0, 1) if way == 0 else (1, 0, 0), edge=0)
                        run = []
                    else:
                        run = []
        for k in range(9):
            a, r = np.radians(m.rng.uniform(-18, 22)), m.rng.uniform(.04, .115)
            m.bead((np.sin(a) * r, .020, np.cos(a) * r), .0095, "berry2" if k % 2 else "berry", sides=5)
    m.marks["radius"] = [.17]
    return m


def pancakes():
    m = Prop("pancakes", {"cake": ("e3a557", "b87334"), "edge": ("f6d694", "d6aa60"), "cream": WHITE, "red": RED, "jam": ("c9283d", "8f1d30"), "blue": DENIM, "leaf": LEAF, "berry": BLUE})
    _plate(m, (0, 0, 0), .150, "cream", "blue")
    y = .008
    for k in range(6):
        r = .108 - .003 * k + m.rng.uniform(-.003, .003)
        with m.put((m.rng.uniform(-.006, .006), y, m.rng.uniform(-.006, .006)), turn=(m.rng.uniform(-2, 2), 0, m.rng.uniform(-2, 2))):
            m.lathe([(r, -.0005, "edge"), (r + .001, .0085, "cake"), (r - .007, .0145), (0, .0150)], "cake", sides=18, folds=5, deep=[.02, .02, .02, 0], phase=k, crease=60, closed=False)
        y += .0142
    drips(m, .100, y + .001, (.012, .046), "jam", many=7, thick=.004)
    m.lathe([(.100, y + .004), (.05, y + .006), (0, y + .006)], "jam", sides=14, closed=False, crease=70)
    for k, (r, h) in enumerate(((.042, .0), (.033, .017), (.022, .033))):
        m.lathe([(r, 0), (r * 1.06, .008), (r * .80, .018), (r * .35, .024), (0, .026)], "cream", at=(-.008, y + .004 + h, .004), sides=15, folds=5, deep=[.10, .12, .10, .05, 0], phase=k * 1.2, crease=60, closed=False)
    strawberry(m, (.034, y + .010, -.030), .017, "red", "leaf", turn=(-50, 20, 0), seeds="edge")
    for x, z in ((-.048, -.032), (-.060, -.012), (-.036, .046)):
        m.bead((x, y + .012, z), .0100, "berry", sides=6)
    m.marks["radius"] = [.17]
    return m


def cookies():
    """Cookies of three kinds: with chocolate, hearts with jam, and cats with whiskers."""
    m = Prop("cookies", {"dough": ("e6b469", "bd843f"), "dough2": ("cf9450", "a26a34"), "choc": COFFEE, "red": RED, "cream": WHITE, "green": TURF, "pink": PINK})
    _plate(m, (0, 0, 0), .150, "cream", "green")

    def round_(at, turn, r=.040):
        with m.put(at, turn):
            m.lathe([(r * .92, 0), (r, .004), (r * .88, .011), (0, .0135)], "dough", sides=11, crease=70, folds=3, deep=[.04, .04, .04, 0], closed=False)
            for k in range(5):
                a, q = k * 2.4 + 1, r * (.25 + .12 * k)
                m.dome((np.sin(a) * q, .0118, np.cos(a) * q), .0055, .0040, "choc", sides=5, rows=1)

    def cat(at, turn):
        half = smooth([(.034, -.024), (.041, -.002), (.038, .016)], 2, closed=False)
        out = [tuple(p) for p in half] + [(.034, .044), (.012, .028)]
        out = [(0, -.034), (.020, -.032)] + out
        out = np.array(out + [(-x, y) for x, y in out[:0:-1]])
        with m.put(at, turn):
            m.cut(out, .011, "dough2", at=(0, .0055, 0), turn=(-90, 0, 0), edge=.003, back="flat")
            m.cut(out * .80, .002, "cream", at=(0, .0115, 0), turn=(-90, 0, 0), edge=0, back=False)
            for s in (-1, 1):
                m.ribbon([(.008 * s, .0130, -.004), (.015 * s, .0130, -.009), (.023 * s, .0130, -.004)], .0040, "choc")
                m.ribbon([(.017 * s, .0130, .008), (.030 * s, .0130, .010)], .0025, "choc", pointed=False)
            m.spot((0, .0130, .004), .008, .006, "red", sides=5)

    def heart_(at, turn):
        with m.put(at, turn):
            m.cut(heart(.084), .011, "dough", at=(0, .0055, 0), turn=(-90, 0, 0), edge=.003, back="flat")
            m.cut(heart(.048, at=(0, -.002)), .003, "red", at=(0, .0115, 0), turn=(-90, 0, 0), edge=.001, back=False)
    round_((-.072, .008, .040), (0, 0, 0))
    round_((.000, .008, .078), (0, 40, 0))
    round_((-.020, .018, .030), (6, 80, -12))
    round_((.078, .010, .038), (0, 0, 4), .037)
    cat((-.052, .012, -.042), (6, 14, 6))
    cat((.036, .016, -.050), (10, -16, -6))
    heart_((.040, .022, .014), (8, 20, -8))
    heart_((-.004, .010, -.098), (8, -8, 0))
    m.marks["radius"] = [.17]
    return m


# ---- in jars, pots and jugs

def jam():
    m = Prop("jam", {"jam": ("c9283d", "8f1d30"), "shine": ROSE, "red": RED, "cream": WHITE, "rose": ROSE, "leaf": LEAF, "string": ROPE})
    m.lathe([(0, 0), (.046, 0), (.053, .008), (.054, .070), (.046, .084), (.040, .088)], "jam", sides=16, crease=45)
    # The light on the glass.
    for a, w in ((.75, .10), (1.00, .035)):
        m.poly([(np.sin(a + k) * .0552, y, -np.cos(a + k) * .0552) for k, y in ((-w, .016), (w, .016), (w, .066), (-w, .066))], [(0, 3, 2, 1)], "shine")
    n = 24
    m.lathe([(.062, .066), (.058, .074), (.047, .084), (.046, .090), (.045, .098), (.030, .103), (0, .104)], paint=lambda b, i: "cream" if b == 0 else (("cream", "red")[(i // 2 + b) % 2] if b < 6 else "red"), sides=n,
            folds=8, deep=[.09, .07, .01, 0, 0, 0, 0], crease=60, closed=False)
    m.hoop((0, .087, 0), .0475, .003, "string", sides=12, round_=4)
    m.ribbon([(.012, .087, -.050), (.022, .080, -.056), (.020, .066, -.060)], .005, "string", up=(0, 0, -1), pointed=False)
    m.ribbon([(.006, .087, -.050), (.004, .076, -.057), (-.004, .064, -.060)], .005, "string", up=(0, 0, -1), pointed=False)
    # The label: a strawberry.
    face = lambda a, y, r=.0556: (np.sin(a) * r, y, -np.cos(a) * r)
    m.sheet(lambda u, v: face(.60 - 1.2 * u, .014 + .048 * v), 4, 1, "cream", thick=0, under=False)
    m.poly([face(-.22, .047, .0578), face(.0, .050, .0578), face(.22, .047, .0578), face(.16, .033, .0578), face(0, .020, .0578), face(-.16, .033, .0578)], [(0, 1, 2, 3, 4, 5)], "red", 80, away=(0, .04, 0))
    m.poly([face(-.20, .053, .0586), face(0, .0575, .0586), face(.20, .053, .0586), (face(.07, .045, .0586)), face(-.07, .045, .0586)], [(0, 1, 2, 3, 4)], "leaf", 80, away=(0, .04, 0))
    for a, y in ((-.09, .041), (.08, .042), (0, .034), (-.05, .029), (.06, .031)):
        m.spot(face(a, y, .0584), .0040, .0050, "cream", up=face(a, 0, 1), sides=4, lift=.0006)
    m.marks["radius"] = [.07]
    return m


def juice():
    """A jug of juice with a slice of lemon, and a glass with a straw."""
    m = Prop("juice", {"juice": ("ee7a4c", "c25434"), "top": ("f59a6a", "d0704a"), "glass": ("dcebe0", "aecabb"), "lemon": YELLOW, "cream": LEMON, "red": RED, "leaf": LEAF})

    def pour(wide, levels, at, sides=16, spout=0.0):
        with m.put(at):
            rows, paints, full = [], [], levels["full"]
            for r, y in levels["side"]:
                rows.append((r * wide, y))
            m.lathe(rows, paint=lambda b, i: "juice" if rows[b + 1][1] <= full + 1e-6 else "glass", sides=sides, crease=60, closed=False)
            inner = float(np.interp(full, [y for _, y in rows], [r for r, _ in rows])) - .003
            top = rows[-1]
            m.lathe([(top[0], top[1]), (top[0] - .004, top[1]), (inner, full)], "glass", sides=sides, crease=60, closed=False, inner=True)
            m.lathe([(inner, full), (0, full)], "top", sides=sides, closed=False)
            return inner, full
    r, y = pour(1, {"side": [(0, 0), (.050, 0), (.060, .010), (.068, .050), (.066, .095), (.054, .130), (.047, .155), (.054, .182)], "full": .130}, (-.035, 0, 0))
    with m.put((-.035, 0, 0)):
        # The lip, and the handle on the other side.
        m.poly([(-.016, .186, -.050), (.016, .186, -.050), (0, .190, -.074), (0, .160, -.050)], [(1, 0, 2), (0, 3, 2), (3, 1, 2)], "glass", 80)
        m.beam([(0, .168, .050), (0, .172, .082), (0, .130, .100), (0, .080, .092), (0, .052, .066)], .018, .010, "glass", across=(1, 0, 0), edge=0, per=2)
        m.lathe([(0, .0), (.026, 0), (.026, .003), (.021, .0035, "cream"), (.019, .0035, "lemon"), (0, .0035)], "lemon", at=(.012, .1315, .006), turn=(8, 0, -6), sides=12, crease=30)
    pour(1, {"side": [(0, 0), (.024, 0), (.027, .004), (.032, .062), (.034, .084)], "full": .062}, (.085, 0, -.030), sides=12)
    m.cord([(.080, .020, -.022), (.094, .100, -.046), (.112, .128, -.050)], .0045, "red", sides=5, per=1)
    m.leaf((.080, .064, -.035), (.068, .078, -.052), .018, "leaf")
    m.leaf((.080, .064, -.035), (.086, .080, -.058), .016, "leaf")
    m.marks["radius"] = [.13]
    return m


def teapot():
    """A round pot with white dots; the knob of its lid is a cat's head."""
    m = Prop("teapot", {"red": RED, "cream": WHITE, "dark": COFFEE, "rim": ROSE, "pink": PINK})
    m.lathe([(0, .004), (.048, .0), (.056, .008), (.092, .040), (.100, .075), (.088, .110), (.060, .130), (.052, .134)], "red", sides=18, crease=70, closed=False)
    m.lathe([(.056, .131), (.058, .137), (.050, .144), (.030, .154), (0, .158)], paint=lambda b, i: ("cream", "red", "red", "red")[b], sides=16, crease=60, closed=False)
    # The knob: a cat that looks where the spout points.
    m.bead((0, .172, 0), (.020, .017, .018), "cream", sides=8)
    for s in (-1, 1):
        m.lathe([(.0085, 0), (.006, .010), (0, .020)], "cream", at=(.011 * s, .180, 0), turn=(0, 0, -16 * s), sides=5, crease=70, closed=False)
        m.spot((.0075 * s, .175, -.0180), .0045, .0055, "dark", up=(.25 * s, .1, -1), sides=5, lift=.001)
    m.spot((0, .170, -.0185), .0045, .0035, "pink", up=(0, 0, -1), sides=4, lift=.0012)
    m.cord([(0, .055, -.086), (0, .070, -.125), (0, .110, -.148), (0, .138, -.172)], [.026, .020, .0145, .0135], "red", sides=8, per=2)
    m.lathe([(.0145, -.004), (.0160, .002), (.0110, .003), (.009, -.006)], "cream", at=(0, .138, -.172), turn=(-40, 0, 0), sides=8, closed=False, crease=50)
    m.beam([(0, .112, .082), (0, .128, .130), (0, .095, .160), (0, .055, .140), (0, .038, .086)], .022, .013, "red", across=(1, 0, 0), edge=.003, per=2)
    for row, (y, many, r) in enumerate(((.036, 10, .0885), (.073, 11, .1002), (.108, 9, .0893))):
        for k in range(many):
            a = (k + .5 * (row % 2)) / many * 2 * np.pi + .22
            if abs(np.sin(a)) < .22:
                continue
            m.spot((np.sin(a) * r, y, np.cos(a) * r), .019, .019, "cream", up=(np.sin(a), (y - .072) * 13, np.cos(a)), along=(np.cos(a), 0, -np.sin(a)), sides=7, lift=.0022)
    m.marks["radius"] = [.17]
    return m


def honey():
    """A honey pot with a bee on it, a dipper, and one drop that got away."""
    m = Prop("honey", {"pot": ("f0b552", "c78430"), "honey": ("f3a32c", "c7741f"), "cream": WHITE, "dark": COFFEE, "wood": WOOD2, "end": PALE, "wing": ("dfeae0", "b4cbbd"), "band": WOOD})
    m.lathe([(0, 0), (.052, 0), (.062, .010), (.080, .045), (.080, .070), (.064, .098), (.056, .106, "band"), (.062, .112, "band"), (.062, .124, "band"), (.054, .126, "band"), (.050, .112, "honey"), (0, .112)], "pot", sides=18, crease=50, closed=False)
    drips(m, .060, .126, (.014, .066), "honey", many=5, arc=(-70, 60), thick=.007)
    # The dipper.
    with m.put((-.010, .100, .008), turn=(-10, 0, 24)):
        m.cord([(0, .0, 0), (0, .120, 0)], .0062, "wood", sides=6, per=1)
        m.lathe([(0, .108), (.010, .110), (.016, .118), (.010, .122), (.018, .128), (.011, .133), (.018, .139), (.011, .144), (.015, .150), (.006, .158), (0, .160)], "end", sides=9, crease=50, closed=False)
    face = lambda a, y, r=.0815: (np.sin(a) * r, y, -np.cos(a) * r)
    m.sheet(lambda u, v: face((.52 - 1.04 * u) * (1 - .10 * (2 * v - 1) ** 2), .032 + .046 * v, .0822 - .0012 * abs(2 * v - 1)), 6, 2, "cream", thick=0, under=False)
    m.sheet(lambda u, v: face((.19 - .38 * u), .049 + (v - .5) * .021 * np.sqrt(max(1 - (2 * u - 1) ** 2, 0)), .0842), 6, 1, lambda i, j: "dark" if i in (1, 3) else "honey", thick=0, under=False)
    for a, b in ((.02, .07), (-.05, -.02)):
        m.poly([face(a, .057, .0850), face(b + .05, .066, .0850), face(b + .02, .0735, .0850), face(b - .05, .071, .0850)], [(0, 1, 2, 3)], "wing", 80, away=(0, .055, 0))
    m.lathe([(0, .0005), (.022, .0005), (.018, .004), (0, .006)], "honey", at=(-.092, 0, -.055), sides=9, crease=80, flat=.8)
    m.marks["radius"] = [.11]
    return m


# ---- fruit and berries

def apple_one():
    m = Prop("apple", {"red": RED, "blush": ROSE, "stem": DARK, "leaf": LEAF})
    apple(m, (0, 0, 0), .045, "red", leaf="leaf", sides=13)
    m.marks["radius"] = [.05]
    return m


def apples():
    """Apples that have been shaken from the tree."""
    m = Prop("apples", {"red": RED, "red2": ("e2503f", "b03330"), "green": GREEN, "stem": DARK, "leaf": LEAF, "yellow": YELLOW})
    kinds = ("red", "green", "red2", "yellow", "red", "red2")
    for i, (x, z, r, tip) in enumerate(((-.052, -.030, .042, 6), (.040, -.044, .043, -8), (.004, .044, .042, 10), (.094, .030, .038, 70), (-.090, .055, .040, -14))):
        apple(m, (x, 0 if abs(tip) < 60 else r * .92, z), r, kinds[i], leaf="leaf" if i in (0, 4) else None, turn=(tip, 70 * i, tip * .4), sides=11)
    apple(m, (.000, .066, -.008), .042, "red2", leaf="leaf", turn=(8, 200, 6), sides=11)
    m.marks["radius"] = [.15]
    return m


def pear_one():
    m = Prop("pear", {"pear": ("d9c84e", "ab9634"), "stem": DARK, "leaf": LEAF})
    pear(m, (0, 0, 0), .042, "pear", leaf="leaf", sides=13)
    m.marks["radius"] = [.05]
    return m


def pears():
    m = Prop("pears", {"pear": ("d9c84e", "ab9634"), "pear2": GREEN, "pear3": ("e3b04a", "b98132"), "stem": DARK, "leaf": LEAF})
    pear(m, (-.050, 0, -.012), .041, "pear", leaf="leaf", turn=(0, 30, 4), sides=11)
    pear(m, (.040, 0, -.034), .039, "pear2", turn=(-5, 200, -6), sides=11)
    pear(m, (.018, .036, .062), .039, "pear3", leaf="leaf", turn=(84, -62, 0), sides=11)
    m.marks["radius"] = [.13]
    return m


def berries():
    """An enamel bowl heaped with strawberries and blueberries."""
    m = Prop("berries", {"bowl": DENIM, "cream": WHITE, "red": RED, "leaf": LEAF, "blue": BLUE, "blue2": ("6d78ad", "474f80"), "seed": YELLOW})
    m.lathe([(0, .004), (.045, 0), (.050, .006), (.050, .012), (.096, .056), (.107, .080, "cream"), (.112, .083, "cream"), (.106, .085, "cream"), (.094, .070, "cream")], "bowl", sides=18, crease=50, closed=False)
    m.lathe([(.098, .066), (.06, .084), (0, .094)], "blue", sides=12, closed=False, crease=80)
    for k, (r, a, y, tip) in enumerate(((0, 0, .100, 14), (.044, 10, .094, 50), (.047, 88, .092, 66), (.044, 160, .095, 46), (.047, 232, .092, 70), (.045, 300, .094, 60), (.076, 45, .082, 86), (.077, 200, .082, 86), (.078, 268, .081, 84), (.077, 335, .082, 88), (.078, 122, .081, 84))):
        a = np.radians(a)
        strawberry(m, (np.sin(a) * r, y, np.cos(a) * r), .0205 * m.rng.uniform(.9, 1.12), "red", "leaf" if k % 2 == 0 else None, turn=(np.cos(a) * tip, 0, -np.sin(a) * tip), sides=8, seeds="seed" if k < 8 else None)
    for k in range(18):
        a, r = np.radians(k * 137.5 + 20), .024 + .066 * ((k * .382) % 1)
        m.bead((np.sin(a) * r, .102 - r * .24, np.cos(a) * r), .0105, "blue2" if k % 3 == 0 else "blue", sides=6)
    # Two that did not fit.
    m.bead((.125, .0095, -.050), .0098, "blue", sides=6)
    strawberry(m, (-.120, .018, -.060), .019, "red", "leaf", turn=(98, 30, 0), sides=7, seeds="seed")
    m.marks["radius"] = [.14]
    return m


def watermelon():
    """Half a melon and two slices, with a bite out of one."""
    m = Prop("watermelon", {"red": MELON, "white": ("eef2c4", "c9cf96"), "green": ("5f9e55", "3f7646"), "dark": ("2f6f4c", "1f5039"), "seed": COFFEE})
    r = .135

    def skin(b, i):
        return "dark" if i % 4 == 0 else "green"
    with m.put((-.070, r * .92, .045), turn=(-52, -22, 0)):
        rows = [(r * np.cos(a), -r * np.sin(a)) for a in np.linspace(np.pi / 2, 0, 6)]
        m.lathe(rows[:-1] + [(r, .0), (r * .96, .002), (r * .90, .002), (0, .002)], paint=lambda b, i: skin(b, i) if b < 5 else ("white" if b < 7 else "red"), sides=24, crease=50, closed=False)
        for k in range(14):
            q, a = (.040, k * 2 * np.pi / 5) if k < 5 else (.088, (k - 5) * 2 * np.pi / 9 + .3)
            m.spot((np.sin(a) * q, .0025, np.cos(a) * q), .009, .015, "seed", along=(np.cos(a), 0, -np.sin(a)), sides=6)

    def piece(at, turn, wide, bite=False):
        # A slice: a half disc, the rind below.
        n = 10
        with m.put(at, turn):
            points, faces, paints = [], [], []
            for z in (.011, -.011):
                for k in range(n + 1):
                    a = np.pi * k / n
                    d = np.array([-np.cos(a), -np.sin(a), 0])
                    inner = .0
                    if bite and 3 <= k <= 5:
                        inner = 0
                    points += [d * wide * .0 + (d[0] * wide * .82, 0, z), d * wide * .86 + (0, 0, z), d * wide * .92 + (0, 0, z), d * wide + (0, 0, z * .8)]
            row = (n + 1) * 4
            for side in (0, 1):
                for k in range(n):
                    a, b = side * row + k * 4, side * row + (k + 1) * 4
                    for j, paint in enumerate(("red", "white", "green")):
                        f = (a + j, a + j + 1, b + j + 1, b + j)
                        faces.append(f if side == 0 else f[::-1])
                        paints.append(paint)
            for k in range(n):
                a, b = k * 4 + 3, (k + 1) * 4 + 3
                faces.append((a, a + row, b + row, b))
                paints.append("dark" if k % 2 else "green")
                a, b = k * 4, (k + 1) * 4
                faces.append((b, b + row, a + row, a))
                paints.append("red")
            for k in (0, n):
                a = k * 4
                f = [(a + j, a + j + 1, a + j + 1 + row, a + j + row) for j in range(3)]
                faces += [g[::-1] if k == 0 else g for g in f]
                paints += ["red", "white", "green"]
            m.poly(points, faces, paints, 40)
            for k in range(5):
                a = np.pi * (k + .5) / 5
                for s in (-1, 1):
                    m.spot((-np.cos(a) * wide * .62, -np.sin(a) * wide * .50, .011 * s), .008, .013, "seed", up=(0, 0, s), along=(1, 0, 0), sides=6, lift=.001)
    piece((.125, .113, -.010), (-12, -28, 0), .112)
    piece((.060, .013, -.170), (-90, 14, 0), .105)
    m.marks["radius"] = [.2]
    return m


# ---- on plates and sticks

def sandwiches():
    m = Prop("sandwiches", {"bread": CRUMB, "crust": CRUST, "leaf": ("8fc05a", "659541"), "cheese": YELLOW, "red": RED, "cream": WHITE, "green": TURF, "wood": WOOD2})
    _plate(m, (0, 0, 0), .165, "cream", "red")

    def one(at, turn, flag=False):
        tri = np.array([(-.062, -.036), (.062, -.036), (0, .056)])
        soft = np.array([p + (q - p) * t for p, q in ((tri[0], tri[1]), (tri[1], tri[2]), (tri[2], tri[0])) for t in (.10, .90)])
        big = np.array([p * (1.06 if k % 2 else 1.13) for k, p in enumerate(np.array([a + (b - a) * t for a, b in ((tri[0], tri[1]), (tri[1], tri[2]), (tri[2], tri[0])) for t in np.arange(4) / 4]))])
        with m.put(at, turn):
            for y in (.0085, .0425):
                m.cut(soft, .017, "bread", at=(0, y, 0), turn=(-90, 0, 0), edge=.003, rim="crust")
            m.cut(big, .005, "leaf", at=(0, .0205, 0), turn=(-90, 0, 0), edge=0)
            m.cut(soft * 1.05, .005, "cheese", at=(0, .0260, 0), turn=(-90, 4, 0), edge=0)
            m.cut(soft * 1.02, .006, "red", at=(0, .0312, 0), turn=(-90, -3, 0), edge=0)
            if flag:
                m.cord([(0, .035, .0), (0, .120, .0)], .0018, "wood", sides=4, per=1)
                m.sheet(lambda u, v: (.044 * u, .086 + .032 * v * (1 - .55 * u) + .009 * u, .004 * np.sin(u * 5)), 3, 1, "green", thick=.001)
    one((-.052, .008, -.050), (0, 28, 0), True)
    one((.062, .008, -.030), (0, -65, 0))
    one((-.010, .008, .070), (0, 172, 0))
    one((.004, .058, .000), (5, 100, -4), False)
    m.marks["radius"] = [.18]
    return m


def _scoop(m, at, r, paint, sides=11):
    m.lathe([(r * .92, -r * .30), (r * 1.10, -r * .16), (r * 1.02, r * .05), (r * .92, r * .42), (r * .55, r * .86), (0, r)], paint, at=at, sides=sides, folds=5, deep=[.05, .09, .02, .015, .01, 0], crease=75, closed=False)


def ice_cream():
    """Three scoops in a glass, with a wafer and a cherry."""
    m = Prop("ice_cream", {"glass": ("dcebe0", "aecabb"), "rose": ROSE, "cream": WHITE, "cocoa": COCOA, "red": RED, "wafer": ("e3b264", "b98440"), "wafer2": ("c8914a", "9c6a33"), "green": WILLOW})
    m.lathe([(0, .0), (.038, 0), (.040, .005), (.012, .014), (.010, .040), (.030, .060), (.056, .095), (.060, .110), (.055, .112), (.050, .100), (0, .096)], "glass", sides=14, crease=50, closed=False)
    _scoop(m, (-.026, .118, .010), .036, "rose")
    _scoop(m, (.028, .118, .006), .036, "cream")
    _scoop(m, (.000, .118, -.026), .034, "cocoa")
    _scoop(m, (.000, .156, .000), .035, "green")
    m.bead((.004, .196, -.004), .0125, "red", sides=7)
    m.cord([(.004, .204, -.004), (.014, .228, -.002)], .0017, "cocoa", sides=3, per=1)
    with m.put((.030, .180, .022), turn=(12, 24, -20)):
        m.sheet(lambda u, v: (.026 * (u - .5), .080 * (v - .4), 0), 2, 6, lambda i, j: "wafer" if (i + j) % 2 else "wafer2", thick=.006)
    m.marks["radius"] = [.08]
    return m


def _cone(m, at, turn, scoops):
    with m.put(at, turn):
        m.lathe([(.0, 0), (.008, .004), (.018, .040), (.027, .076), (.034, .108), (.0365, .110), (.0365, .122), (.030, .122)], paint=lambda b, i: "wafer" if (i + b) % 2 or b >= 5 else "wafer2", sides=12, crease=60, closed=False)
        y = .130
        for k, paint in enumerate(scoops):
            _scoop(m, (0, y, 0), .037 - .003 * k, paint, 10)
            y += .040


def ice_cream_cone():
    """Two cones in a wooden holder."""
    m = Prop("ice_cream_cone", {"wood": WOOD2, "end": PALE, "wafer": ("e3b264", "b98440"), "wafer2": ("c8914a", "9c6a33"), "rose": ROSE, "cream": WHITE, "cocoa": COCOA, "red": RED})
    m.board((0, .008, 0), (.20, .016, .090), "wood", edge=.004)
    for x in (-.092, .092):
        m.board((x, .040, 0), (.012, .056, .070), "wood", edge=.003)
    m.board((0, .070, 0), (.21, .012, .090), "end", edge=.004)
    _cone(m, (-.048, .017, 0), (4, 0, 3), ("rose", "cream"))
    _cone(m, (.048, .017, 0), (-4, 40, -4), ("cocoa",))
    m.bead((.044, .186, -.002), .0115, "red", sides=7)
    m.marks["radius"] = [.13]
    return m


def sausage():
    """A sausage on a stick with a line of mustard. To be held: the hand is at zero and the sausage ahead (-Z)."""
    m = Prop("sausage", {"stick": WOOD, "bark": WOOD3, "meat": ("c8603c", "96402b"), "dark": ("8a3b26", "642a1c"), "mustard": YELLOW, "end": PALE})
    m.cord([(0, 0, .10), (.003, .004, -.08), (-.003, .0, -.28), (0, .006, -.545)], [.0075, .0075, .0065, .004], "stick", sides=6, per=2)
    m.cord([(.002, .004, -.12), (.018, .016, -.135)], [.004, .0025], "bark", sides=4, per=1)
    line = [(0, -.004, -.300), (0, .004, -.312), (0, .012, -.36), (0, .016, -.42), (0, .012, -.48), (0, .006, -.520), (0, .001, -.532)]
    m.cord(line, [.008, .020, .0255, .0265, .0255, .020, .008], "meat", sides=10, per=2)
    for k in range(4):
        z = -.345 - k * .045
        m.ribbon([(-.022, .020, z + .008), (0, .0405 - abs(k - 1.5) * .0015, z), (.022, .020, z - .008)], .007, "dark", per=2, lift=.002)
    m.ribbon([((-1) ** k * .009, .0425 - abs(k - 5) * .0011, -.325 - k * .0185) for k in range(11)], .0075, "mustard", pointed=False, lift=.002)
    m.marks["radius"] = [.1]
    return m


def marshmallow():
    """Two marshmallows on a stick, the first one toasted. Held like the sausage."""
    m = Prop("marshmallow", {"stick": WOOD, "bark": WOOD3, "cream": WHITE, "pink": PINK, "toast": ("d99a55", "ab6c36"), "dark": ("8c5330", "643a22")})
    m.cord([(0, 0, .10), (.003, .004, -.08), (-.003, .0, -.28), (0, .004, -.50)], [.0075, .0075, .0065, .004], "stick", sides=6, per=2)
    m.cord([(.002, .004, -.12), (.018, .016, -.135)], [.004, .0025], "bark", sides=4, per=1)
    for z, paints, tilt in ((-.478, ("dark", "toast", "toast", "cream", "cream"), 5), (-.418, ("pink", "pink", "pink", "pink", "pink"), -6)):
        with m.put((0, .003, z), turn=(90 + tilt, 0, tilt)):
            m.lathe([(0, -.027), (.021, -.026), (.028, -.018), (.027, .0), (.028, .018), (.021, .026), (0, .027)], paint=lambda b, i, paints=paints: (paints + ("cream",) if paints[0] != "pink" else paints + ("pink",))[b], sides=11, crease=65)
    m.marks["radius"] = [.1]
    return m


# ---- from the garden

def _feather(m, at, turn, long, paint, quill):
    """A feather that lies along x with its tip up; `long` metres."""
    with m.put(at, turn, long):
        def mid(t):
            return np.array([t, .30 * t * t, .06 * np.sin(t * 3)])
        up = [(.20, .0), (.26, .085), (.44, .125), (.50, .080), (.56, .130), (.78, .115), (.92, .060), (1.0, .0)]
        down = [(.20, .0), (.30, .060), (.55, .085), (.68, .080), (.72, .045), (.77, .075), (.92, .045), (1.0, .0)]
        for s, side in ((1, up), (-1, down)):
            line = [mid(t) for t, w in side]
            edge = [mid(min(t + .05, 1)) + (0, w * .30, w * s) for t, w in side]
            faces = [(i, i + 1, len(side) + i + 1, len(side) + i) for i in range(len(side) - 1)]
            m.poly(line + edge, faces, paint, 80, away=(0, -1, 0))
            m.poly([p - (0, .004, 0) for p in line + edge], faces, paint, 80, away=(0, 1, 0))
        m.cord([mid(0), mid(.3), mid(.65), mid(.92)], [.014, .012, .009, .003], quill, sides=4, per=1)


def eggs():
    """A flat basket with straw and eggs, one of them speckled."""
    m = Prop("eggs", {"weave": WICKER, "weave2": WICKER2, "rim": WOOD2, "straw": STRAW, "egg": ("fbf1d8", "dcc9a0"), "egg2": ("e3b48a", "b98560"), "spot": WOOD, "feather": WHITE})
    m.wicker([(.105, 0), (.122, .014), (.133, .028), (.141, .042), (.146, .058), (.149, .072)], "weave", "weave2", sides=18, bump=.004)
    ring = [(np.sin(a) * .151, .073, np.cos(a) * .151) for a in np.linspace(0, 2 * np.pi, 21)]
    m.cord(ring, .0090, "rim", twist="weave", sides=4, per=1, ends=False)
    m.beam([(-.150, .068, 0), (-.150, .150, 0), (-.085, .222, 0), (.0, .245, 0), (.085, .222, 0), (.150, .150, 0), (.150, .068, 0)], .024, .010, "rim", across=(0, 0, 1), edge=0, per=2)
    m.lathe([(.148, .066), (.11, .072), (.06, .064), (0, .060)], "straw", sides=14, folds=7, deep=[0, .05, .05, 0], closed=False, crease=40)
    for k in range(16):
        a = k * 2.4
        r = .085 + .055 * ((k * .618) % 1)
        d, t = np.array([np.sin(a), 0, np.cos(a)]), np.array([np.cos(a), 0, -np.sin(a)])
        c = d * r + (0, .076, 0)
        m.cord([c - t * .035 + (0, -.004, 0), c + t * .035 + d * .012 + (0, .008, 0)], .0026, "straw", sides=3, per=1, ends=False)
    for k, (r, a, tip) in enumerate(((0, 0, 0), (.056, 20, 70), (.059, 92, 60), (.056, 164, 78), (.058, 236, 66), (.056, 308, 74))):
        a = np.radians(a)
        with m.put((np.sin(a) * r, .078 if r else .098, np.cos(a) * r), turn=(tip * np.cos(a), 0, -tip * np.sin(a))):
            m.lathe([(0, -.030), (.017, -.025), (.0275, -.004), (.0245, .017), (.013, .034), (0, .039)], "egg2" if k in (2, 4) else "egg", sides=10, crease=80)
            if k == 0:
                for j in range(6):
                    b = j * 2.4
                    y = -.004 + .006 * j
                    q = float(np.interp(y, [-.004, .017, .034], [.0275, .0245, .013]))
                    m.spot((np.sin(b) * q, y, np.cos(b) * q), .005, .004, "spot", up=(np.sin(b), .4, np.cos(b)), sides=5, lift=.001)
    # The hen has left a feather.
    _feather(m, (.012, .086, -.120), (0, -14, 9), .130, "feather", "rim")
    m.marks["radius"] = [.17]
    return m


def _frond(m, root, way, long, wide, paint, lobes=4, bend=.55):
    """A plume of ferny leaf: lobes along a stalk that goes `way` and bends down toward its tip."""
    root, way = np.asarray(root, float), unit(np.asarray(way, float))
    side = unit(np.cross(way, (0, 1, 0)))
    up = np.cross(side, way)

    def mid(t):
        return root + (way * t + up * (.22 * t - bend * t * t * .6)) * long
    for s in (-1, 1):
        points, faces = [], []
        for j in range(lobes):
            t0, t1 = .22 + .70 * j / lobes, .22 + .70 * (j + 1) / lobes
            w = wide * (.70, 1.0, .92, .62, .5)[min(j, 4)]
            k = len(points)
            points += [mid(t0), mid(t0 + .02) + side * s * w * .30, mid(t1 + .035) + side * s * w - up * w * .25, mid(t1)]
            faces.append((k, k + 1, k + 2, k + 3))
        k = len(points)
        points += [mid(.92), mid(.95) + side * s * wide * .20, mid(1.06)]
        faces.append((k, k + 1, k + 2))
        m.thin(points, faces, paint, up, crease=80)
    m.cord([root, mid(.12), mid(.26)], [.0045, .0035, .0025], paint, sides=3, per=1, ends=False)


def carrots():
    """A bunch of carrots straight from the ground, tied with a red string."""
    m = Prop("carrots", {"carrot": CARROT, "line": ("c4602a", "974720"), "leaf": ("6fae4e", "4a8240"), "leaf2": WILLOW, "string": RED})
    rng = m.rng
    with m.put(turn=(0, 180, 0)):
        for k, (x, y, turn, tip, long, r) in enumerate(((-.050, .026, -20, 0, .200, .0290), (-.016, .025, -5, 0, .245, .0275), (.024, .026, 8, 0, .205, .0290), (.058, .025, 25, 0, .215, .0275), (-.030, .068, -13, 9, .205, .0285), (.022, .070, 11, 9, .225, .0275))):
            with m.put((x, y, .0), turn=(tip, turn, 0)):
                with m.put(turn=(-90, 0, 0)):
                    m.lathe([(0, .012), (r * .72, .010), (r, -.006), (r * .95, -.045), (r * .66, -long * .60), (r * .28, -long * .92), (0, -long)][::-1], "carrot", sides=8, crease=75)
                for j in range(3):
                    z = .030 + j * .044
                    w = r * (.93 - j * .15)
                    s = (-1) ** (j + k)
                    m.ribbon([(-w * .70 * s, w * .74, z), (0, w * 1.0, z + .003), (w * .35 * s, w * .94, z)], .0045, "line", lift=.0022)
        # The leaves: ferny plumes that spread like a fan and bend down at their tips.
        for k in range(11):
            a = (k / 10 - .5) * 1.75 + rng.uniform(-.05, .05)
            level = (k * 2) % 3
            _frond(m, (np.sin(a) * .035, .030 + .020 * level, -.006), (np.sin(a), .10 + .30 * level, -np.cos(a)), rng.uniform(.150, .185) * (1 - .10 * level), .030, ("leaf", "leaf", "leaf2")[k % 3])
        ring = [(np.cos(t) * .068 + .003, .046 + np.sin(t) * .046, -.010) for t in np.linspace(0, 2 * np.pi, 15)]
        m.cord(ring, .0068, "string", sides=4, per=1, ends=False)
        for s in (-1, 1):
            m.cord([(.006, .092, -.012), (.006 + .028 * s, .112, -.020), (.006 + .036 * s, .096, -.006), (.006, .092, -.012)], .0048, "string", sides=4, per=2)
    m.marks["radius"] = [.22]
    return m


def pumpkin(m, at, r, paint, stem="stem", turn=(0, 0, 0), high=.78, ribs=10, per=4):
    with m.put(at, turn):
        rows = [(.20, .07), (.58, .0), (.90, .26), (1.0, .70), (.90, 1.16), (.60, 1.44), (.24, 1.42), (0, 1.30)]
        m.lathe([(a * r, b * r * high) for a, b in rows], paint, sides=ribs * per, folds=ribs, ribs=True, deep=[.05, .10, .085, .07, .085, .12, .14, 0], crease=80, closed=False, calm=.72)
        # The valleys between the ribs are a line darker.
        for k in range(ribs):
            a = k / ribs * 2 * np.pi
            d = np.array([np.sin(a), 0, np.cos(a)])
            line = [d * w * r * (1 - 2 * q) + (0, y * r * high, 0) for (w, y), q in zip(rows[2:7], [.085, .07, .085, .12, .14])]
            m.ribbon(line, [.02 * r, .035 * r, .04 * r, .045 * r, .03 * r], "line", up=d + (0, .4, 0), lift=.006 * r)
        y = 1.32 * r * high
        m.cord([(0, y - .01 * r, 0), (.03 * r, y + .22 * r, .02 * r), (.20 * r, y + .42 * r, .02 * r)], [.17 * r, .105 * r, .125 * r], stem, sides=6, per=2)


def pumpkin_one():
    m = Prop("pumpkin", {"orange": ("f09a4a", "c76c34"), "line": ("c76c34", "9c4f28"), "stem": MOSS, "leaf": LEAF})
    pumpkin(m, (0, 0, 0), .19, "orange")
    m.leaf((.04, .205, .03), (.17, .200, .11), .13, "leaf", bow=.18)
    m.cord([(.02, .225, -.02), (-.06, .25, -.07), (-.10, .215, -.10), (-.075, .20, -.125), (-.10, .185, -.15)], .006, "leaf", sides=4, per=2)
    m.solid_post((0, 0, 0), .16, .24)
    m.marks["radius"] = [.2]
    return m


def pumpkins():
    m = Prop("pumpkins", {"orange": ("f09a4a", "c76c34"), "line": ("c98a3c", "a06628"), "yellow": ("f0bf5a", "c78f36"), "green": ("a9bf78", "7f9a58"), "stem": MOSS, "leaf": LEAF, "stem2": WOOD2})
    pumpkin(m, (-.13, 0, .03), .205, "orange", turn=(0, 20, 0))
    pumpkin(m, (.185, 0, -.02), .150, "yellow", "stem2", turn=(-6, 80, -4), high=.70, ribs=9)
    pumpkin(m, (.055, 0, -.215), .105, "green", turn=(4, 200, 0), high=.95, ribs=8)
    pumpkin(m, (.262, .0, -.205), .092, "orange", "stem2", turn=(-8, 0, 7), high=.72, ribs=8, per=3)
    m.leaf((-.10, .22, .06), (.02, .235, .16), .13, "leaf", bow=.18)
    m.cord([(-.11, .24, 0), (-.20, .265, -.07), (-.24, .22, -.11), (-.215, .205, -.135), (-.24, .19, -.16)], .006, "leaf", sides=4, per=2)
    m.solid_post((-.13, 0, .03), .18, .26)
    m.solid_post((.15, 0, -.2), .14, .15)
    m.solid_post((.18, 0, -.02), .13, .30)
    m.marks["radius"] = [.38]
    return m


def cabbage(m, at, r, turn=(0, 0, 0), leaves=6, light="heart", green="green", vein="vein", spread=1.0, heap=False):
    """`heap`: one of many in a crate, whose lower half nobody sees."""
    with m.put(at, turn):
        m.lathe(([] if heap else [(0, .10 * r), (.60 * r, .12 * r)]) + [(.88 * r, .55 * r), (.86 * r, 1.05 * r), (.55 * r, 1.55 * r), (0, 1.72 * r)], light, sides=10, crease=80, closed=not heap)
        # The leaves that are wrapped round its heart: their ribs, and the edge of the last one.
        def heart_(a, t):
            q, y = np.interp(t, [0, .5, .85, 1.0], [0, .55, .80, .88]), np.interp(t, [0, .5, .85, 1.0], [1.72, 1.55, 1.20, .90])
            return np.array([np.sin(a) * q * r, y * r, np.cos(a) * q * r])

        def rib(points, wide_, paint):
            line = [heart_(a, t) for a, t in points]
            m.ribbon(line, wide_ * r, paint, up=unit(sum(line) / len(line) - (0, .7 * r, 0)), lift=.035 * r, pointed=False)
        for a in (np.pi, np.pi + 2.5, np.pi - 2.3)[:1 if heap else 3]:
            rib([(a, 1.0), (a, .72), (a + .1, .40), (a + .4, .12)], .075, vein)
            for s in (-1, 1):
                rib([(a, .92), (a + .34 * s, .70), (a + .52 * s, .56)], .045, vein)
                rib([(a, .66), (a + .50 * s, .46), (a + .95 * s, .36)], .045, vein)
        for k in range(leaves):
            a = k / leaves * 2 * np.pi + .3 * (k % 2)
            open_ = (1.0 if k % 2 else 1.18) * spread
            tall = 1.30 if k % 2 else 1.02

            def fn(u, v, a=a, open_=open_, tall=tall):
                w = (2 * u - 1)
                b = a + w * .82 * (1 - .30 * v * v)
                q = r * (.35 + .72 * np.sin(min(v * 1.15, 1) * np.pi / 2)) * open_ + r * .16 * v ** 3 * open_
                y = r * tall * (v ** 1.35) * (1 - .22 * w * w) + r * .05
                q += r * .05 * np.sin(w * 9) * v
                return (np.sin(b) * q, y, np.cos(b) * q)
            out = np.array([np.sin(a), .15, np.cos(a)])
            if heap:
                m.sheet(lambda u, v: fn(u, .45 + .55 * v), 3, 2, lambda i, j: green, thick=.0, under=green, rim=False, crease=70)
                m.ribbon([fn(.5, v) for v in (.6, .8, .98)], .075 * r, vein, up=out, lift=.02 * r)
                continue
            m.sheet(fn, 4, 3, lambda i, j: green, thick=.0, under=green, rim=False, crease=70)
            line = [np.array(fn(.5, v)) for v in (.25, .55, .85, .98)]
            m.ribbon(line, .075 * r, vein, up=out, lift=.02 * r)
            m.ribbon([fn(.5, .55), fn(.24, .84)], .045 * r, vein, up=out, lift=.03 * r, pointed=False)
            m.ribbon([fn(.5, .55), fn(.76, .84)], .045 * r, vein, up=out, lift=.03 * r, pointed=False)


CABBAGE = {"green": ("7fb562", "58904d"), "heart": ("c5dc92", "9dba6b"), "vein": ("dcebb0", "b4cc84")}


def cabbage_one():
    m = Prop("cabbage", dict(CABBAGE))
    cabbage(m, (0, 0, 0), .105, leaves=7)
    m.marks["radius"] = [.14]
    return m


def cabbages():
    m = Prop("cabbages", {**CABBAGE, "purple": PLUM, "pink": ("b5829f", "865d7a"), "line": ("d9a9c0", "a87f96")})
    cabbage(m, (-.115, 0, .02), .105, (0, 10, 0))
    cabbage(m, (.105, 0, .055), .100, (0, 80, 0))
    cabbage(m, (.015, 0, -.135), .090, (0, 40, 0), light="pink", green="purple", vein="line")
    m.marks["radius"] = [.28]
    return m


MODELS = {
    "prop_bread": bread,
    "prop_cheese": cheese,
    "prop_buns": buns,
    "prop_cake": cake,
    "prop_strawberry_cake": strawberry_cake,
    "prop_pie": pie,
    "prop_pancakes": pancakes,
    "prop_cookies": cookies,
    "prop_sandwiches": sandwiches,
    "prop_jam": jam,
    "prop_juice": juice,
    "prop_teapot": teapot,
    "prop_honey": honey,
    "prop_apple": apple_one,
    "prop_apples": apples,
    "prop_pear": pear_one,
    "prop_pears": pears,
    "prop_berries": berries,
    "prop_watermelon": watermelon,
    "prop_ice_cream": ice_cream,
    "prop_ice_cream_cone": ice_cream_cone,
    "prop_sausage": sausage,
    "prop_marshmallow": marshmallow,
    "prop_eggs": eggs,
    "prop_carrots": carrots,
    "prop_pumpkin": pumpkin_one,
    "prop_pumpkins": pumpkins,
    "prop_cabbage": cabbage_one,
    "prop_cabbages": cabbages,
}
