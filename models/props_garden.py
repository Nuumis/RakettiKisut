"""The garden: tools, pails, hives, houses for birds, the gnome's cousin, roses, beans and beds."""
import numpy as np

from prop_kit import (BRASS, COFFEE, DARK, DENIM, GINGER, HONEY, IRON, LEAF, LEMON, MOSS, PALE, PINK, PLUM, Prop, RED, ROCK, ROCK2, ROCK3, ROPE, ROSE, SOIL,
                      STRAW, TURF, WHITE, WILLOW, WOOD, WOOD2, WOOD3, YELLOW, curve, ellipse, heart, smooth, unit)
from props_food import CARROT, pumpkin, strawberry
from props_market import ZINC

WATER = ("a9dcd9", "6fb0b6")
BEAN = ("9ccb5e", "6c9a42")
FRESH = ("7fb562", "58904d")
SOIL2 = ("7f5a41", "5a3e2b")


def straws(m, many, place, long, paints, wide=.005):
    """Loose straws, seen from both sides: place(k) -> (where it begins, which way it points)."""
    for k in range(many):
        p, way = place(k)
        p, way = np.asarray(p, float), unit(way)
        side = unit(np.cross(way, m.rng.normal(size=3))) * wide
        m.poly([p - side, p + side, p + way * long * m.rng.uniform(.6, 1.2)], [(0, 1, 2), (2, 1, 0)], paints[k % len(paints)])


def bend(m, fn, since):
    """As m.warp(), but `fn` gets the places as they were given, before m.put() moved them."""
    r, t, s = m._frame
    m.warp(lambda p: fn((p - t) @ r / s) * s @ r.T + t, since)


def facing(way):
    """The turn that points a flower's face (its y axis) along `way`."""
    x, y, z = unit(way)
    return (float(np.degrees(np.arctan2(np.hypot(x, z), y))), float(np.degrees(np.arctan2(x, z))), 0)


def rose(m, at, wide, paint, line, turn=(0, 0, 0), few=False):
    """A garden rose looking up along y: a round frilled head with a spiral in it. `few`: of half as many triangles, for where there are many."""
    r = wide * .5
    with m.put(at, turn):
        if few:
            m.lathe([(r, -r * .16), (r * .84, r * .40), (0, r * .56)], paint, sides=8, folds=4, deep=[.12, .08, 0], crease=48, closed=False)
            swirl = [(np.sin(a) * q * r, r * (.56 - .20 * q * q), np.cos(a) * q * r) for q, a in ((.10 + .155 * k, k * 1.45) for k in range(5))]
            m.ribbon(swirl, r * .17, line, lift=r * .05)
            return
        m.lathe([(r * .30, -r * .40), (r, r * .02), (r * .80, r * .42), (0, r * .56)], paint, sides=10, folds=5, deep=[0, .11, .07, 0], crease=48, closed=False)
        swirl = []
        for k in range(7):
            q, a = .12 + .100 * k, k * 1.18
            swirl.append((np.sin(a) * q * r, r * (.56 - .20 * q * q), np.cos(a) * q * r))
        m.ribbon(swirl, r * .15, line, lift=r * .05)


def garland(m, line, thick, base, paints, many, size, out=None, sides=6, both=False):
    """A bough thick with leaves along `line`: a lumpy tube of the paint `base`, and `many` leaves that stand out of it.
    `thick`: a number, or one for each place. `out`: none point against that way (into a wall, the ground)."""
    line = np.asarray(line, float)
    n = len(line)
    thick = np.broadcast_to(np.asarray(thick, float), n) * (1 + m.rng.uniform(-.24, .24, n))
    way = np.gradient(line, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    # the tube: its rings turn against each other, and its pieces have the colours of leaves in light and shade
    rows = []
    for i in range(n):
        side = unit(np.cross(way[i], (.3, .2, 1) if abs(way[i][1]) > .6 else (0, 1, 0)))
        up = np.cross(way[i], side)
        for j in range(sides):
            a = (j + .5 * (i % 2)) / sides * 2 * np.pi
            rows.append(line[i] + (side * np.cos(a) + up * np.sin(a)) * thick[i] * m.rng.uniform(.84, 1.16))
    pts = [line[0]] + rows + [line[-1]]
    faces = [(0, 1 + (j + 1) % sides, 1 + j) for j in range(sides)]
    for i in range(n - 1):
        for j in range(sides):
            a, b, c, d = 1 + i * sides + j, 1 + i * sides + (j + 1) % sides, 1 + (i + 1) * sides + j, 1 + (i + 1) * sides + (j + 1) % sides
            faces += [(a, b, c), (b, d, c)] if i % 2 == 0 else [(a, b, d), (a, d, c)]
    last = 1 + (n - 1) * sides
    faces += [(len(pts) - 1, last + j, last + (j + 1) % sides) for j in range(sides)]
    tones = [base, base, paints[0]]
    m.poly(pts, faces, [tones[int(m.rng.integers(3))] for _ in faces], 25, closed=True)
    for k in range(many):
        t = (k + m.rng.uniform(.1, .9)) / many * (n - 1)
        i = min(int(t), n - 2)
        p, w, r = line[i] + (line[i + 1] - line[i]) * (t - i), way[i], thick[i] + (thick[i + 1] - thick[i]) * (t - i)
        side = unit(np.cross(w, (.3, .2, 1) if abs(w[1]) > .6 else (0, 1, 0)))
        a = k * 2.4 + m.rng.uniform(-.3, .3)
        o = side * np.cos(a) + np.cross(w, side) * np.sin(a)
        if out is not None and o @ np.asarray(out, float) < -.15:
            o = unit(o - 2 * (o @ np.asarray(out, float)) * np.asarray(out, float))
        # (most lie on the bough like shingles, some stand out of it)
        stands = .95 if k % 4 == 0 else .38
        s = size * m.rng.uniform(.82, 1.18)
        down = unit(np.array([0, -1.0, 0]) + np.cross(o, w) * m.rng.uniform(-.9, .9) + o * .02)
        e = unit(o * stands + down)
        root = p + o * r * (.95 if stands < .5 else .75) - e * s * .25
        m.leaf(root, root + e * s, s * .80, paints[k % len(paints)], bow=.16, up=o + (0, .15, 0), both=both)


def _feather(m, root, way, long, wide, paint, lobes=4, fall=.45):
    """The top of a carrot, of dill, of a fern: a feathered leaf that bends over; flat, seen from both sides."""
    root, way = np.asarray(root, float), unit(way)
    side = unit(np.cross(way, (0, 1, 0)) if abs(way[1]) < .97 else np.array([1.0, 0, 0]))
    flat = np.array([way[0], 0, way[2]])
    at = lambda t: root + way * long * t + (flat * .25 - np.array([0, .8, 0])) * long * fall * t ** 2.2
    pts, faces = [], []
    for k in range(lobes):
        t0, t1 = .22 + .78 * k / lobes, .22 + .78 * (k + .92) / lobes
        w = wide * (1 - .55 * (k / lobes) ** 1.6)
        c = len(pts)
        pts += [at(t0), at(t1), at(min(t1 + .10, 1.02)) + side * w, at(min(t1 + .10, 1.02)) - side * w]
        faces += [(c, c + 2, c + 1), (c, c + 1, c + 3)]
    c = len(pts)
    pts += [at(.98) + side * wide * .16, at(.98) - side * wide * .16, at(1.14)]
    faces.append((c, c + 1, c + 2))
    m.thin(pts, faces, paint, up=unit(np.array([0, 1, 0]) - flat * .3), apart=.0015)
    m.poly([root - side * .0045, root + side * .0045, at(.98) + side * .001, at(.5) + side * .003, at(.5) - side * .003], [(0, 1, 3, 4), (4, 3, 1, 0), (4, 3, 2), (2, 3, 4)], paint, 80)


def mound(m, wide, high, paint, at=(0, 0, 0), deep=None, sides=10, bumps=.12):
    """A little heap of earth."""
    flat = 1.0 if deep is None else deep / wide
    m.lathe([(wide, -.01), (wide * .86, high * .45), (wide * .50, high * .92), (0, high)], paint, at=at, sides=sides, flat=flat, folds=3, deep=[bumps, bumps, bumps * .6, 0], phase=m.rng.uniform(0, 6), crease=60, closed=False)


def bird(m, at, turn=0, back="back", belly="belly", cap=None, beak="beak", eye="dark", scale=1.0, tip=0, look=0, legs=True, wings=None, tail=True):
    """A small bird of the garden, a hand long: it looks along -Z and stands on `at`. `tip` bows it, `look` turns its head."""
    with m.put(at, (0, turn, 0), scale):
        with m.put((0, .034, 0), (tip, 0, 0)):
            m.bead((0, .024, .006), (.029, .030, .042), back, sides=8)
            m.bead((0, .019, -.010), (.0265, .0275, .033), belly, sides=8)
            with m.put((0, .056, -.024), (0, look, 0)):
                m.bead((0, 0, 0), (.0245, .0235, .0245), cap or back, sides=8)
                m.poly([(-.007, .002, -.021), (.007, .002, -.021), (0, -.007, -.021), (0, -.003, -.043)], [(0, 1, 3), (1, 2, 3), (2, 0, 3)], beak, 20, away=(0, 0, 0))
                for s in (-1, 1):
                    m.spot((.0215 * s, .005, -.0125), .0085, .0095, eye, up=(.9 * s, .1, -.5), sides=5, lift=.0016)
            if tail:
                m.poly([(-.010, .022, .040), (.010, .022, .040), (.015, .034, .092), (-.015, .034, .092), (0, .012, .040)], [(0, 1, 2, 3), (1, 0, 4), (4, 0, 3), (1, 4, 2), (4, 3, 2)], back, 30)
            for s in (-1, 1):
                w = [(.026 * s, .040, -.014), (.031 * s, .018, -.004), (.024 * s, .016, .050), (.021 * s, .036, .036)]
                if wings:   # (spread out, splashing)
                    w = [(.022 * s, .040, -.016), (.080 * s, .072, -.012), (.072 * s, .058, .032), (.022 * s, .032, .030)]
                m.poly(w, [(0, 1, 2, 3), (3, 2, 1, 0)], wings or back, 20)
        if legs:
            for s in (-1, 1):
                m.poly([(.011 * s - .002, .036, .002), (.011 * s + .002, .036, .002), (.011 * s, 0, -.004)], [(0, 1, 2), (2, 1, 0)], beak)


# ---- tools

def watering_can():
    """An enamelled can with a daisy on its side."""
    m = Prop("watering_can", {"tin": DENIM, "band": WHITE, "brass": BRASS, "water": WATER, "heart": YELLOW, "wood": HONEY, "dark": ("3f5a70", "2d4357")}).grown(1.2)
    m.lathe([(0, .004), (.080, .004), (.088, .012), (.087, .036, "band"), (.0865, .046, "tin"), (.080, .158), (.085, .166), (.085, .176), (.075, .178), (.074, .150)], "tin", sides=15, crease=44, closed=False)
    m.lathe([(.0745, .152), (0, .152)], "water", sides=12, closed=False)
    m.lathe([(.082, .176), (.062, .194), (.030, .203), (0, .205)], "tin", sides=7, arc=(90, 270), inside="dark", crease=60)
    m.cord([(0, .052, -.074), (0, .098, -.135), (0, .160, -.185), (0, .216, -.232)], [.027, .021, .0165, .0135], "tin", sides=7, per=1)
    with m.put((0, .210, -.227), turn=(-50, 0, 0)):
        m.lathe([(.0135, 0), (.018, .008), (.037, .036), (.039, .044), (.036, .048), (0, .055)], "brass", sides=10, crease=40, closed=False)
        for k in range(6):
            a = k * 1.05 if k else 0
            q = .023 if k else 0
            m.spot((np.sin(a) * q, .0525 - .003 * (k > 0), np.cos(a) * q), .009, .009, "dark", sides=4)
    m.cord([(0, .150, -.080), (0, .176, -.196)], .0055, "tin", sides=4, per=1, ends=False)
    m.cord([(0, .196, -.050), (0, .262, -.020), (0, .284, .050), (0, .236, .118), (0, .140, .134), (0, .070, .084)], .0095, "tin", sides=6, per=2)
    m.cord([(0, .272, .004), (0, .284, .050), (0, .262, .092)], [.0145, .016, .0145], "wood", sides=6, per=2)
    for s in (-1, 1):
        with m.put((.0855 * s, .102, .004), turn=(0, 0, -86 * s)):
            m.bloom((0, .0035, 0), .066, "band", None, petals=6, cup=.05, both=False)
            m.spot((0, .0035, 0), .024, .024, "heart", sides=6, lift=.004)
    m.wonky(.003)
    m.solid_post((0, 0, 0), .10, .20)
    m.marks["radius"] = [.26]
    return m


def _spade(m, wood="wood", iron="iron", grip="red", edge="edge"):
    """A spade for a child, its blade down: 0.86 m long, its front toward -Z."""
    since = len(m.extra)
    blade = [(-.080, .262), (-.086, .13), (-.070, .045), (-.030, .006), (.030, .006), (.070, .045), (.086, .13), (.080, .262), (.030, .275), (-.030, .275)]
    m.cut(blade, .011, iron, edge=.003, rim=edge, crease=30)
    bend(m, lambda p: p + np.stack([np.zeros(len(p)), np.zeros(len(p)), 3.4 * p[:, 0] ** 2 + .05 * p[:, 1]], 1), since)
    m.cord([(0, .210, .003), (0, .330, .012), (0, .60, .006), (0, .80, 0)], [.022, .0165, .0145, .0150], wood, sides=6, per=2)
    for s in (-1, 1):
        m.cord([(0, .785, 0), (.030 * s, .820, 0), (.046 * s, .860, 0)], [.013, .0115, .010], wood, sides=5, per=2)
    m.lathe([(0, -.062), (.012, -.060), (.0145, 0), (.012, .060), (0, .062)], grip, at=(0, .862, 0), turn=(0, 0, 90), sides=7, crease=50)


def _rake(m, wood="wood", wood2="wood2", red="red", teeth=-62):
    """A wooden hay rake, its head down at zero with the teeth toward -Z: 1.16 m long."""
    m.beam([(-.215, .030, 0), (0, .022, 0), (.215, .030, 0)], .034, .030, wood2, across=(0, 1, 0), edge=.006, per=2)
    for k in range(8):
        x = -.186 + k * .0531
        y = .026 + .006 * (abs(x) / .2) ** 2
        m.lathe([(.0080, 0), (0, .068)], wood, at=(x, y, -.010), turn=(teeth, 0, m.rng.uniform(-3, 3)), sides=5, crease=50, closed=False)
    m.cord([(0, .010, 0), (0, .60, .006), (0, 1.16, 0)], [.0135, .0135, .0125], wood, sides=6, per=1)
    for s in (-1, 1):
        m.cord([(.128 * s, .036, .0), (.088 * s, .145, .004), (.008 * s, .290, .006)], .0076, wood2, sides=4, per=2, ends=False)
    m.lathe([(.0150, .965), (.0165, .980), (.0165, 1.085), (.0150, 1.10)], red, sides=7, crease=40, closed=False)


def _fork(m, wood="wood", wood2="wood2"):
    """A hay fork grown on a tree: three tines of one branch. Tines up, 1.2 m long; they bend toward -Z."""
    m.cord([(0, 0, 0), (.006, .40, .004), (-.004, .78, 0)], [.0145, .0145, .0165], wood, sides=6, per=2)
    for s in (-1, 0, 1):
        m.cord([(-.004, .74, 0), (.045 * s, .85, -.004), (.088 * s, .98, -.030), (.096 * s, 1.17, -.085)], [.0135, .0115, .0100, .0060], wood2 if s else wood, sides=5, per=2)
    m.cord([(-.076, .950, -.024), (0, .935, -.026), (.076, .950, -.024)], .0075, wood, sides=4, per=1)


def spade():
    """Stuck into the ground, with a worm that wonders what is going on."""
    m = Prop("spade", {"wood": HONEY, "iron": IRON, "edge": ZINC, "red": RED, "soil": SOIL, "soil2": SOIL2, "worm": PINK})
    with m.put((0, -.095, .01), turn=(9, 0, -5)):
        _spade(m)
    mound(m, .155, .060, "soil", at=(.015, 0, -.01), deep=.13)
    for x, z, r in ((-.150, -.050, .026), (.165, -.040, .021), (.070, -.135, .024), (.120, .095, .018)):
        m.pebble((x, r * .45, z), (r, r * .8, r), "soil2", sides=5)
    m.cord([(-.075, .030, -.105), (-.078, .074, -.112), (-.056, .096, -.124), (-.030, .078, -.128)], [.0085, .0095, .0095, .0070], "worm", sides=5, per=2)
    m.marks["radius"] = [.2]
    m.solid_post((0, 0, 0), .07, .7)
    return m


def rake():
    """A wooden rake to lean on a wall, its head up (it leans back, along +Z)."""
    m = Prop("rake", {"wood": HONEY, "wood2": WOOD2, "red": RED})
    with m.put((0, 0, -.13), turn=(12, 0, 0)):
        with m.put((0, 1.165, 0), turn=(0, 0, 180)):
            _rake(m)
    m.marks["radius"] = [.24]
    return m


def hay_fork():
    m = Prop("hay_fork", {"wood": WOOD2, "wood2": HONEY})
    with m.put((0, 0, -.13), turn=(12, 0, 0)):
        _fork(m)
    m.marks["radius"] = [.2]
    return m


def tool_rack():
    """Where the gardener hangs up the tools: a board between two posts, with pegs, a straw hat and a pair of mittens."""
    m = Prop("tool_rack", {"wood": WOOD, "wood2": WOOD2, "honey": HONEY, "iron": IRON, "red": RED, "straw": STRAW, "straw2": ("d2a848", "a57f34"), "cream": WHITE})
    for s in (-1, 1):
        m.log((.60 * s, -.05, 0), (.615 * s, 1.22, 0), .046, "wood", "wood", "honey", thin=.040, sides=7, seg=1)
    m.beam([(-.70, .985, -.052), (0, .975, -.054), (.70, .99, -.052)], .115, .026, "wood2", across=(0, 1, 0), edge=.006, per=2)
    m.beam([(-.66, .330, -.050), (0, .336, -.050), (.66, .325, -.050)], .080, .022, "wood2", across=(0, 1, 0), edge=.005)
    # A little roof over it, of three boards.
    for k, (y, z) in enumerate(((1.300, .052), (1.268, -.030), (1.226, -.108))):
        m.board((m.rng.uniform(-.01, .01), y, z), (1.52, .018, .108), "red", turn=(-24, 0, 0), edge=.005, plain=True)
    for x in (-.42, -.36, -.14, .06, .36, .56):
        m.lathe([(.0095, 0), (.0120, .070), (0, .080)], "honey", at=(x, 1.0 if x not in (-.42, -.36) else .985, -.066), turn=(-78, 0, 0), sides=5, crease=50, closed=False)
    with m.put((-.39, 1.022, -.094), turn=(0, 0, -2)):
        _spade_hung(m)
    with m.put((-.14, -.02, -.088), turn=(0, 0, 1.5)):
        with m.put((0, 1.165, 0), turn=(0, 0, 180)):
            _rake(m, "honey", "wood2")
    with m.put((.13, .0, -.090), turn=(0, 0, -3)):
        _fork(m, "wood", "wood2")
    # The hat hangs on its peg, brim to the board.
    with m.put((.375, 1.0, -.082), turn=(-84, 0, 6)):
        m.lathe([(0, .092), (.060, .086), (.082, .060), (.088, .010), (.172, -.004), (.090, .004)][::-1], "straw", sides=14, crease=40, closed=False)
        m.lathe([(.0895, .012), (.0875, .036)], "red", sides=14, closed=False)
        for k in range(9):
            a = k / 9 * 2 * np.pi
            m.ribbon([(np.sin(a) * .098, .008, np.cos(a) * .098), (np.sin(a + .1) * .162, -.003, np.cos(a + .1) * .162)], .0055, "straw2", lift=.004)
    # Mittens, held together by a clip.
    for s in (-1, 1):
        with m.put((.560 + .028 * s, .915, -.080 - .006 * s), turn=(0, 0, 6 * s)):
            m.cut(smooth([(-.030, .070), (-.032, -.010), (-.028, -.066), (0, -.084), (.028, -.066), (.032, .0), (.030, .070)], 1), .024, "cream", edge=.008, crease=60)
            m.board((0, .066, 0), (.066, .020, .030), "red", edge=.004, plain=True)
    m.wonky(.005)
    m.solid_box((0, .55, 0), (1.30, 1.1, .16))
    m.marks["radius"] = [.75]
    return m


def _spade_hung(m):
    """(hangs by its grip from two pegs: zero is the grip)"""
    with m.put((0, -.862, 0)):
        _spade(m, "honey", "iron", "red", "iron")


def bucket(full=False):
    """A tin pail with a wooden grip. Full: the paint "in" is what is in it."""
    paints = {"tin": ZINC, "tin2": ("d3d6cc", "a0a498"), "wire": IRON, "wood": HONEY, "in": ("8d9189", "666b65")}
    if full:
        paints["in"] = WATER
        paints["shine"] = ("dff3ee", "a9d3d2")
    m = Prop("bucket" + ("_full" if full else ""), paints).grown(1.15)
    level = .168
    r = lambda y: .084 + .030 * y / .205
    m.lathe([(0, .003), (.078, .003), (r(.0) + .002, .012), (r(.055), .055), (r(.055) + .005, .062, "tin2"), (r(.073), .073, "tin"), (r(.150), .150), (r(.150) + .005, .157, "tin2"), (r(.168), .168, "tin"),
             (r(.200), .200), (r(.200) + .008, .205), (r(.200) + .007, .213), (r(.200) - .004, .212)] + ([(r(level) - .003, level)] if full else [(r(.02) - .003, .020)]),
            "tin", sides=15, crease=32, closed=False)
    if full:
        m.lathe([(r(level) - .002, level), (0, level)], "in", sides=14, closed=False)
        for q, a in ((.070, .4), (.046, 2.6), (.082, 4.2)):
            m.ribbon([(np.sin(a + t) * q, level, np.cos(a + t) * q) for t in np.linspace(0, 1.25, 5)], .0065, "shine", lift=.002)
    else:
        m.lathe([(r(.02) - .002, .020), (0, .018)], "in", sides=14, closed=False)
        m.lathe([(r(.200) - .004, .208), (r(.02) - .003, .020)], "in", sides=15, closed=False, inner=True)
    for s in (-1, 1):
        m.lathe([(.013, 0), (.013, .008), (0, .010)], "tin2", at=((r(.186) - .001) * s, .184, 0), turn=(0, 0, -90 * s), sides=6, closed=False)
    m.cord([(-.121, .184, 0), (-.128, .176, -.040), (-.086, .178, -.118), (0, .186, -.150), (.086, .178, -.118), (.128, .176, -.040), (.121, .184, 0)], .0042, "wire", sides=4, per=2)
    m.lathe([(0, -.040), (.0105, -.039), (.0130, 0), (.0105, .039), (0, .040)], "wood", at=(0, .186, -.149), turn=(0, 0, 90), sides=7, crease=50)
    m.wonky(.003)
    m.solid_post((0, 0, 0), .11, .21)
    m.marks["radius"] = [.17]
    m.mark("top", (0, level, 0))
    return m


# ---- bees and birds

def _little_bee(m, at, turn, scale=1.0, stripe="dark", gold="gold", wing="wing"):
    with m.put(at, turn, scale):
        m.bead((0, 0, 0), (.0115, .0110, .0155), gold, sides=6)
        m.lathe([(.0115, -.0030), (.0120, .0), (.0115, .0030)], stripe, at=(0, 0, .002), turn=(90, 0, 0), sides=6, closed=False)
        m.bead((0, .001, -.0150), (.0080, .0080, .0070), stripe, sides=5)
        for s in (-1, 1):
            m.poly([(.002 * s, .010, -.002), (.018 * s, .024, -.004), (.016 * s, .021, .010)], [(0, 1, 2), (2, 1, 0)], wing)


def beehive_straw():
    """A hive plaited of straw on a little table, as in old picture books."""
    m = Prop("beehive_straw", {"straw": STRAW, "straw2": ("cf9f44", "9a7230"), "wood": WOOD2, "wood2": WOOD, "dark": COFFEE, "gold": YELLOW, "wing": WHITE, "red": RED})
    y0 = .335
    # the table
    for k, x in enumerate((-.150, .0, .150)):
        m.board((x, y0 - .014, m.rng.uniform(-.008, .008)), (.142, .028, .475), ("wood", "wood2", "wood")[k], edge=.006, plain=True)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.beam([(.150 * sx, y0 - .02, .160 * sz), (.182 * sx, -.02, .196 * sz)], .040, .040, "wood2", across=(1, 0, 0), edge=.006, plain=True)
        m.beam([(.164 * sx, .150, -.180), (.164 * sx, .150, .180)], .034, .022, "wood", across=(0, 1, 0), edge=0, plain=True)
    # the coils
    coils = 9
    prof, bands = [], []
    for k in range(coils + 1):
        t = k / coils
        r = .205 * np.sqrt(max(1 - (max(t - .28, 0) / .74) ** 2.3, 0)) + .004 if t < 1 else .030
        y = y0 + .400 * t
        prof.append((r - .007, y))
        if k < coils:
            t2 = (k + .5) / coils
            r2 = .205 * np.sqrt(max(1 - (max(t2 - .28, 0) / .74) ** 2.3, 0)) + .012
            prof.append((r2, y + .022))
    prof.append((0, y0 + .404))
    m.lathe(prof, lambda b, i: "straw2" if b % 2 else "straw", sides=13, crease=50, closed=False)
    m.cord([(-.018, y0 + .398, 0), (-.022, y0 + .440, 0), (.0, y0 + .462, 0), (.022, y0 + .440, 0), (.018, y0 + .398, 0)], .0095, "straw2", sides=5, per=2)
    # stitches that hold the coils together
    for k in range(20):
        a, t = k * 2.4, .10 + .72 * ((k * .381) % 1)
        r = .205 * np.sqrt(1 - (max(t - .28, 0) / .74) ** 2.3) + .012
        d = np.array([np.sin(a), 0, np.cos(a)])
        if d[2] < -.86 and t < .4:
            continue
        y = y0 + .400 * t
        m.ribbon([d * (r + .002) + (0, y - .014, 0), d * (r + .003) + (0, y + .014, 0)], .009, "wood", up=d, lift=.003)
    # the way in
    door = [(-.042, 0), (.042, 0), (.042, .030), (.026, .056), (0, .064), (-.026, .056), (-.042, .030)]
    m.cut(door, .012, "dark", at=(0, y0 + .002, -.2125), turn=(0, 180, 0), edge=.002, back=False)
    m.cord([(-.049, y0 + .002, -.216), (-.048, y0 + .036, -.218), (-.028, y0 + .064, -.212), (0, y0 + .074, -.209), (.028, y0 + .064, -.212), (.048, y0 + .036, -.218), (.049, y0 + .002, -.216)], .0090, "straw", sides=5, per=1)
    with m.put((0, y0 + .150, -.2215), turn=(4, 180, 0)):
        m.cut(heart(.062, small=True), .008, "red", edge=.002, back=False)
    _little_bee(m, (.030, y0 + .012, -.250), (0, 25, 0), 1.25)
    _little_bee(m, (-.105, y0 + .125, -.196), (60, 160, 20), 1.2)
    m.wonky(.004)
    m.solid_box((0, .36, 0), (.44, .74, .46))
    m.marks["radius"] = [.32]
    m.marks["bees"] = [0, y0 + .03, -.25]
    return m


def beehive():
    """A hive of painted boxes with a roof of its own and a flower so that the bees find home."""
    m = Prop("beehive", {"one": LEMON, "two": WILLOW, "three": ROSE, "roof": ("7f8f96", "596a73"), "wood": WOOD2, "dark": COFFEE, "gold": YELLOW, "white": WHITE})
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.beam([(.165 * sx, .19, .180 * sz), (.180 * sx, -.02, .198 * sz)], .042, .042, "wood", across=(1, 0, 0), edge=0, plain=True)
    m.board((0, .185, -.020), (.420, .026, .500), "wood", edge=.006)
    y = .198
    for k, (h, paint) in enumerate(((.215, "one"), (.195, "two"), (.150, "three"))):
        w = .385 + (.004, -.004, .002)[k]
        m.board((m.rng.uniform(-.004, .004), y + h / 2, .010), (w, h - .004, .405), paint, turn=(0, m.rng.uniform(-1.2, 1.2), 0), edge=.007)
        if k < 2:
            for s in (-1, 1):   # (a grip on each side)
                m.board((w * .5 * s, y + h * .62, .010), (.018, .022, .150), "wood", edge=0)
        y += h
    # The roof: a shallow gable of tin, with a stone on it against the wind.
    for s in (-1, 1):
        m.beam([(0, y + .072, .010), (.262 * s, y + .008, .010)], .520, .016, "roof", across=(0, 0, 1), edge=.004, plain=True)
    for z in (-.188, .208):
        m.cut([(-.180, 0), (.180, 0), (0, .046)], .016, "three", at=(0, y + .002, z), edge=0)
    m.beam([(0, y + .080, -.262), (0, y + .080, .282)], .040, .014, "roof", across=(1, 0, 0), edge=0, plain=True)
    # The way in, and the flower over it.
    m.board((0, .226, -.196), (.190, .026, .010), "dark", edge=0)
    with m.put((0, .310, -.196), turn=(-90, 0, 0)):
        m.bloom((0, .003, 0), .100, "white", None, petals=6, cup=.03, both=False)
        m.spot((0, .003, 0), .034, .034, "gold", sides=6, lift=.004)
    _little_bee(m, (-.050, .211, -.236), (0, 200, 0), 1.25, wing="white")
    _little_bee(m, (.070, .275, -.199), (-90, 20, 0), 1.2, wing="white")
    m.wonky(.004)
    m.solid_box((0, .40, 0), (.42, .80, .46))
    m.marks["radius"] = [.32]
    m.marks["bees"] = [0, .23, -.24]
    return m


def _birdhouse(m, y, z, who=True):
    """A bird's house whose floor is at height y and whose front looks along -Z from z - .17 on."""
    with m.put((0, y, z)):
        w, h, d = .150, .175, .160
        front = [(-w / 2, 0), (w / 2, 0), (w / 2, h), (0, h + .062), (-w / 2, h)]
        hole = ellipse(.029, n=9, at=(0, .118))
        m.cut(front, .016, "wall", at=(0, 0, -d + .008), turn=(0, 180, 0), edge=.003, holes=[hole[::-1]])
        m.cut(front, .016, "wall", at=(0, 0, -.008), edge=.003, back=False)
        m.lathe([(.034, 0), (0, 0)], "dark", at=(0, .118, -d + .045), turn=(-90, 0, 0), sides=8, closed=False)
        for s in (-1, 1):
            m.board(((w / 2 - .007) * s, h / 2, -d / 2), (.014, h, d - .02), "wall", edge=0)
            m.beam([((w / 2 - .008) * s, 0, -d - .001), ((w / 2 - .008) * s, h, -d - .001)], .018, .008, "trim", across=(1, 0, 0), edge=0, plain=True)
            m.beam([(.005 * s, h + .080, -d / 2 - .004), (.122 * s, h - .018, -d / 2 - .004)], d + .070, .014, "roof", across=(0, 0, 1), edge=.004, plain=True)
        m.board((0, -.006, -d / 2 - .008), (w + .030, .014, d + .030), "trim", edge=.004, plain=True)
        m.hoop((0, .118, -d - .001), .033, .0055, "trim", turn=(90, 0, 0), sides=9, round_=4)
        m.cord([(0, .062, -d + .004), (0, .066, -d - .052)], .0060, "trim", sides=5, per=1)
        m.pebble((.055, h + .046, -.050), (.032, .014, .040), "moss", sides=6)
        if who:
            # Somebody looks out.
            with m.put((0, .112, -d + .004)):
                m.bead((0, 0, 0), (.0245, .0240, .0230), "bird", sides=8)
                m.bead((0, -.010, -.008), (.0190, .0140, .0170), "trim", sides=6)
                m.poly([(-.007, .002, -.021), (.007, .002, -.021), (0, -.008, -.021), (0, -.004, -.044)], [(0, 1, 3), (1, 2, 3), (2, 0, 3)], "beak", 20, away=(0, 0, 0))
                for s in (-1, 1):
                    m.spot((.0130 * s, .0060, -.0195), .0075, .0090, "dark", up=(.5 * s, .1, -1), sides=5, lift=.002)


BIRDHOUSE = {"wall": RED, "trim": WHITE, "roof": WOOD3, "moss": MOSS, "dark": COFFEE, "bird": DENIM, "beak": GINGER}


def birdhouse():
    """For a wall or a tree: the trunk is at z = 0 behind it, zero is the middle of its back."""
    m = Prop("birdhouse", dict(BIRDHOUSE, wood=WOOD2))
    m.beam([(0, -.185, -.010), (0, .215, -.010)], .062, .020, "wood", across=(1, 0, 0), edge=.006)
    _birdhouse(m, -.095, -.020)
    for y in (-.165, .195):
        m.dome((0, y, -.020), .009, .006, "dark", sides=5, rows=1, turn=(-90, 0, 0))
    m.wonky(.003)
    m.marks["radius"] = [.15]
    return m


def birdhouse_post():
    """The same on a post, with a climbing plant."""
    m = Prop("birdhouse_post", dict(BIRDHOUSE, wood=WOOD2))
    m.log((0, -.05, 0), (.020, 1.52, 0), .045, "wood", "roof", "roof", thin=.036, sides=7, seg=3)
    for s in (-1, 1):
        m.beam([(.02, 1.33, 0), (.02 + .085 * s, 1.515, 0)], .030, .026, "roof", across=(0, 0, 1), edge=0, plain=True)
    m.board((.02, 1.528, 0), (.200, .022, .200), "roof", edge=.005)
    with m.put((.02, 1.555, .085)):
        _birdhouse(m, 0, 0)
    vine = [(np.sin(t * 5.4 + 1.0) * (.056 - .012 * t), .02 + 1.00 * t, np.cos(t * 5.4 + 1.0) * (.056 - .012 * t)) for t in np.linspace(0, 1, 9)]
    m.cord(vine, .0070, "moss", sides=4, per=1)
    for k in range(17):
        t = (k + .6) / 17.5
        p = np.array([np.interp(t, np.linspace(0, 1, 9), [v[i] for v in vine]) for i in range(3)])
        out = unit(np.array([p[0], 0, p[2]]) + m.rng.normal(size=3) * .02)
        m.leaf(p, p + out * .075 + (0, m.rng.uniform(-.02, .03), 0), .058, "moss", bow=.15, up=(out[0] * .4, 1, out[2] * .4))
    m.solid_post((0, 0, 0), .07, 1.8)
    m.marks["radius"] = [.2]
    m.marks["tall"] = [1]
    return m


def bird_bath():
    """A stone bowl on a foot. A bullfinch waits for its turn while a blue tit splashes."""
    m = Prop("bird_bath", {"rock": ROCK, "rock2": ROCK2, "moss": MOSS, "water": WATER, "shine": ("e4f6f0", "aed8d6"), "red": ("e0634f", "b2433c"), "dark": ("4a4752", "33303c"), "yellow": YELLOW})
    m.lathe([(.190, -.01), (.190, .040), (.172, .058), (.105, .078)], "rock2", sides=8, crease=30, closed=False)
    m.lathe([(.098, .070), (.078, .110), (.062, .230), (.066, .390), (.100, .455), (.110, .470)], "rock", sides=12, folds=6, deep=[.0, .05, .08, .08, .04, 0], crease=50, closed=False)
    m.lathe([(.100, .462), (.210, .500), (.262, .550), (.268, .572), (.250, .576), (.232, .556)], "rock", sides=18, crease=36, closed=False)
    m.lathe([(.236, .558), (0, .558)], "water", sides=18, closed=False)
    m.lathe([(.264, .546), (.271, .556), (.266, .566)], "rock2", sides=18, closed=False)
    for q, a0, far in ((.185, .3, 1.5), (.150, 2.4, 1.2), (.205, 3.9, 1.3), (.075, 5.2, 1.6)):
        m.ribbon([(np.sin(a0 + t) * q + (.045 if q < .1 else 0), .558, np.cos(a0 + t) * q) for t in np.linspace(0, far, 6)], .0085, "shine", lift=.0025)
    for a, y, r in ((.6, .575, .050), (2.2, .042, .070), (4.4, .050, .055)):
        q = .252 if y > .5 else .165
        m.pebble((np.sin(a) * q, y - r * .12, np.cos(a) * q), (r, r * .30, r * .8), "moss", sides=7)
    bird(m, (-.150, .574, -.196), 125, "dark", "red", beak="dark", scale=1.25, eye="shine")
    bird(m, (.070, .545, .010), 40, "water", "yellow", cap="shine", beak="dark", scale=1.15, tip=12, legs=False, wings="dark")
    for k in range(6):   # (drops that fly)
        a = .5 + k * 1.05
        m.bead((.070 + np.sin(a) * .105, .590 + .030 * (k % 3), .010 + np.cos(a) * .105), .0075, "shine", sides=4)
    m.wonky(.004)
    m.solid_post((0, 0, 0), .24, .58)
    m.marks["radius"] = [.32]
    m.marks["top"] = [0, .558, 0]
    return m


# ---- to look at

def gnome_cat():
    """The garden gnome's cousin: a cat in a red hat with a lantern of glow-worms."""
    m = Prop("gnome_cat", {"coat": TURF, "fur": ("f3dcae", "cda877"), "hat": RED, "beard": WHITE, "dark": COFFEE, "boot": WOOD3, "glass": ("fff0a8", "f0c75e"), "rose": ROSE}, cell=.0095, tris=1050)
    # boots, a round coat, arms
    for s in (-1, 1):
        m.ball((.052 * s, .030, -.030), (.043, .032, .064), "boot", melt=.012)
    m.ball((0, .150, .006), (.108, .125, .098), "coat", melt=.02)
    m.roll((0, .10, .004), (0, .055, .002), .118, .112, "coat", melt=.02, flat=((0, 1, 0), .55))
    for s in (-1, 1):
        m.roll((.088 * s, .215, 0), (.112 * s, .150, -.052), .034, .031, "coat", melt=.018)
        m.ball((.108 * s, .138, -.074), .027, "fur", melt=.010)
    # head: cheeks, muzzle, ears that push the hat up
    m.ball((0, .300, -.008), (.108, .088, .092), "fur", melt=.02)
    for s in (-1, 1):
        m.ball((.050 * s, .278, -.054), (.054, .044, .046), "fur", melt=.022)
        m.roll((.090 * s, .345, .006), (.140 * s, .392, .010), .036, .008, "fur", melt=.018, flat=((0, 0, 1), .5))
        m.ball((.020 * s, .268, -.098), (.026, .019, .020), "beard", melt=.012)
    # the beard: three soft points
    m.ball((0, .222, -.080), (.066, .052, .034), "beard", melt=.02)
    for x, y in ((-.040, .176), (0, .150), (.040, .176)):
        m.roll((x * .8, .222, -.086), (x, y, -.098), .026, .008, "beard", melt=.014)
    # the hat: tall, bent at the top
    m.rope([(0, .352, .004), (0, .418, .010), (.012, .500, .026), (.050, .566, .042), (.094, .566, .046)], [.100, .076, .046, .024, .013], "hat", melt=.010)
    m.ring((0, .352, .004), .094, .0165, "hat", melt=.008)
    m.ball((.104, .562, .046), .021, "beard", melt=.004)
    # what is painted on
    for s in (-1, 1):
        m.ribbon([(.030 * s, .312, -.0965), (.044 * s, .322, -.0940), (.060 * s, .312, -.0865)], .0100, "dark", up=(.35 * s, .05, -1), lift=.004, per=2)
        m.ribbon([(.062 * s, .288, -.092), (.112 * s, .294, -.066), (.140 * s, .300, -.046)], .0050, "dark", up=(.75 * s, 0, -1), lift=.012)
        m.ribbon([(.062 * s, .276, -.090), (.110 * s, .268, -.066), (.138 * s, .264, -.046)], .0050, "dark", up=(.75 * s, 0, -1), lift=.012)
    m.bead((0, .286, -.117), (.012, .009, .008), "rose", sides=6)
    for y in (.130, .092):
        m.dome((0, y, -.106 + (.13 - y) * .06), .011, .006, "glass", sides=6, rows=1, turn=(-90, 0, 0))
    # the lantern in its paw
    with m.put((.116, .118, -.104)):
        m.cord([(-.008, .020, .004), (0, -.012, 0)], .0040, "dark", sides=4, per=1, ends=False)
        m.lathe([(0, -.012), (.020, -.020), (.027, -.030)], "hat", sides=7, crease=30, closed=False)
        m.lathe([(.022, -.030), (.024, -.052), (.020, -.074)], "glass", sides=7, crease=40, closed=False)
        m.lathe([(0, -.082), (.026, -.080), (.026, -.072), (.020, -.070)], "hat", sides=7, crease=30, closed=False)
    m.solid_post((0, 0, 0), .12, .50)
    m.marks["radius"] = [.2]
    return m


def sundial():
    """A stone pillar with a brass dial; a cat's tail throws the shadow."""
    m = Prop("sundial", {"rock": ROCK, "rock2": ROCK2, "rock3": ROCK3, "moss": MOSS, "brass": BRASS, "dark": DARK, "red": RED})
    m.board((0, .025, 0), (.400, .070, .400), "rock2", edge=.012)
    m.lathe([(.150, .055), (.150, .085), (.118, .110), (.090, .128), (.074, .200), (.092, .330), (.078, .450), (.074, .500), (.110, .540), (.150, .556), (.150, .580)], "rock", sides=12, crease=30, closed=False)
    m.lathe([(.205, .578), (.215, .586), (.215, .612), (.205, .620), (.165, .620)], "rock3", sides=16, crease=32, closed=False)
    m.lathe([(.170, .620), (.168, .632), (.160, .634), (0, .634)], "brass", sides=20, crease=30, closed=False)
    for k in range(12):
        a = k / 12 * 2 * np.pi
        d = np.array([np.sin(a), 0, np.cos(a)])
        big = k % 3 == 0
        m.ribbon([d * (.108 if big else .124) + (0, .634, 0), d * .148 + (0, .634, 0)], .012 if big else .007, "red" if k == 6 else "dark", lift=.002, pointed=False)
    # the cat: it sits at the edge of the dial, and its tail stands up
    cat = smooth([(-.052, 0), (.048, 0), (.050, .040), (.036, .078), (.044, .104), (.040, .142), (.024, .124), (.008, .126), (-.006, .142), (-.014, .106), (-.010, .080), (-.042, .046)], 2)
    with m.put((.012, .632, .030), turn=(0, -24, 0)):
        m.cut(cat, .016, "dark", edge=.003)
        m.cord([(-.044, .012, 0), (-.078, .030, 0), (-.090, .080, 0), (-.070, .130, 0), (-.084, .172, 0)], [.0090, .0090, .0085, .0078, .0060], "dark", sides=5, per=2)
    for a, r in ((.7, .062), (3.6, .050)):
        m.pebble((np.sin(a) * .180, .055, np.cos(a) * .180), (r, r * .34, r * .8), "moss", sides=7)
    m.wonky(.004)
    m.solid_post((0, 0, 0), .19, .63)
    m.marks["radius"] = [.32]
    return m


def rose_arch():
    """An arch to walk through, grown over with roses. One goes through it along z: 1.24 m wide and 1.95 high inside."""
    m = Prop("rose_arch", {"wood": WHITE, "leaf": LEAF, "leaf2": WILLOW, "deep": TURF, "rose": ROSE, "red": RED, "cream": LEMON, "line": ("c9505f", "97303f")})
    w, d, h = .665, .235, 1.42
    top = lambda a: np.array([-np.cos(a) * w, h + np.sin(a) * .62, 0])
    arch = [top(a) for a in np.linspace(0, np.pi, 9)]
    for z in (-d, d):
        line = [np.array([-w - .010, -.05, z]), np.array([-w, .70, z])] + [p + (0, 0, z) for p in arch] + [np.array([w, .70, z]), np.array([w + .010, -.05, z])]
        m.beam(line, .052, .044, "wood", across=(0, 0, 1), edge=0, plain=True)
    # the rungs: at the sides and over the arch
    for s in (-1, 1):
        for y in (.24, .62, 1.00, 1.36):
            m.beam([(w * s, y, -d - .05), (w * s, y + m.rng.uniform(-.01, .01), d + .05)], .034, .022, "wood", across=(0, 1, 0), edge=0, plain=True)
        for y0, y1 in ((.24, .62), (.62, 1.00)):
            m.beam([(w * s, y0, -d), (w * s, y1, d)], .024, .016, "wood", across=(0, 1, -1), edge=0, plain=True)
            m.beam([(w * s, y0, d), (w * s, y1, -d)], .024, .016, "wood", across=(0, 1, 1), edge=0, plain=True)
    for a in np.linspace(0, np.pi, 8)[1:-1]:
        p = top(a)
        m.beam([p + (0, .010, -d - .05), p + (0, .010, d + .05)], .034, .022, "wood", across=(np.sin(a), np.cos(a), 0), edge=0, plain=True)
    # the roses climb up both sides and meet
    rng = m.rng
    long = h + np.pi * .5 * .64

    def outside(t, side, z, off):
        # a place outside of the arch, t from the ground (0) to the middle of the top (1), and the way out
        q = t * long
        if q < h:
            o = np.array([side, 0.0, 0.0])
            return np.array([w * side, q, z]) + o * off, o
        a = (q - h) / .64
        o = np.array([np.cos(a) * side, np.sin(a), 0.0])
        return np.array([np.cos(a) * w * side, h + np.sin(a) * .62, z]) + o * off, o
    for side in (-1, 1):
        for j, z0 in enumerate((-.165, .165)):
            ts = np.linspace(0, 1.03 if j == (side > 0) else .97, 11)
            line = [outside(t, side, z0 + .055 * np.sin(t * 11 + j * 2 + side), .045 + .02 * np.sin(t * 17 + j))[0] for t in ts]
            garland(m, line, np.interp(ts, [0, .10, .5, 1], [.030, .070, .082, .066]), "deep", ["leaf", "leaf2", "leaf"], 32, .194, sides=5)
        for k in range(14):
            t = .09 + .90 * (k + .5) / 14
            face = (-1, 1, 0, -1, 1, 0, 1, -1)[(k + 2 * (side > 0)) % 8]
            p, o = outside(t, side, face * .175 + rng.uniform(-.03, .03), .05)
            way = unit(o * (1 if not face else .62) + np.array([0, 0, face * .95]) + (0, .15, 0))
            size = (.150, .118, .165)[k % 3]
            paint = ("rose", "cream", "red", "rose", "cream", "rose", "red")[(k + 3 * (side > 0)) % 7]
            rose(m, p + way * .082, size, paint, "wood" if paint == "rose" else ("rose" if paint == "cream" else "line"), facing(way), few=True)
    m.wonky(.008)
    for s in (-1, 1):
        m.solid_box((w * s, .75, 0), (.13, 1.5, .54))
    m.marks["radius"] = [.85]
    m.marks["tall"] = [1]
    return m


# ---- beds

def bean_poles():
    """Five poles tied together at the top: a tent of beans."""
    m = Prop("bean_poles", {"wood": WOOD2, "rope": ROPE, "deep": TURF, "leaf": FRESH, "leaf2": LEAF, "red": RED, "pod": ("c3df7c", "8fb352"), "soil": SOIL})
    rng = m.rng
    mound(m, .52, .055, "soil", sides=14, bumps=.05)
    R = .37
    for k in range(5):
        a = k / 5 * 2 * np.pi + .31
        d, side = np.array([np.sin(a), 0, np.cos(a)]), np.array([np.cos(a), 0, -np.sin(a)])
        foot, top = d * R, d * -.075 + (0, 1.80 + rng.uniform(-.05, .05), 0)
        at = lambda t: foot + (top - foot) * t
        m.cord([foot - (0, .05, 0), at(.5), top], [.0165, .0145, .0115], "wood", sides=5, per=1)
        high = rng.uniform(.74, .88)
        ts = np.linspace(.03, high, 8)
        line = [at(t) + (d * np.cos(t * 15 + k) + side * np.sin(t * 15 + k)) * .020 for t in ts]
        garland(m, line, np.linspace(.040, .016, 8), "deep", ["leaf", "leaf2", "leaf"], 17, .170, sides=5)
        for j in range(3):
            t = .28 + .17 * j + .03 * k
            o = unit(d + side * .7 * (-1) ** j + (0, .3, 0))
            m.bloom(at(t) + o * .085, .062, "red", None, petals=4, turn=facing(o), cup=-.35, both=False)
        for j in range(3 if k % 2 else 2):
            t = .20 + .20 * j + .02 * k
            p = at(t) + d * .070 + side * .050 * (-1) ** (j + 1)
            m.cord([p, p + d * .014 - (0, .070, 0), p + d * .002 - (0, .150, 0)], [.006, .0115, .005], "pod", sides=4, per=1)
    m.lathe([(.046, 1.445), (.052, 1.465), (.046, 1.485)], "rope", sides=8, closed=False, crease=60)
    m.lathe([(.043, 1.482), (.049, 1.500), (.043, 1.518)], "rope", sides=8, closed=False, crease=60)
    m.solid_post((0, 0, 0), .40, .9)
    m.marks["radius"] = [.55]
    return m


def _soil_row(m, long=1.5, wide=.50, high=.095):
    """A raised bed of dark earth, hoed into a ridge."""
    def fn(u, v):
        x = (u - .5) * long
        end = min(1.0, np.sin(np.pi * min(max(u, .0), 1)) * 6) ** .5
        rise = np.sin(np.pi * v) ** .55
        lump = .009 * np.sin(u * 31 + v * 9) + .007 * np.sin(u * 17 - v * 21)
        w = wide * (.90 + .10 * end)
        return (x, high * rise * end + (lump if .1 < v < .9 else 0) * end - .012, (v - .5) * w)
    m.sheet(fn, 11, 6, "soil", under=False, rim=False, crease=60, away=(0, -5, 0))
    rng = m.rng
    for k in range(10):
        # (what the hoe has left: short light strokes along the ridge)
        u, v = .06 + .88 * ((k * .381) % 1), (.24, .76, .36, .64, .17, .83)[k % 6]
        a = rng.uniform(.05, .10)
        m.ribbon([fn(u - a, v), fn(u, v + .02 * (-1) ** k), fn(u + a, v)], .016, "soil2", up=(0, 1, (v - .5) * 1.6), lift=.008)
    for k in range(7):
        x, s = (-.5 + (k + .5) / 7) * long, (-1) ** k
        r = rng.uniform(.013, .024)
        m.pebble((x, .018, s * wide * rng.uniform(.40, .50)), (r, r * .75, r), "soil2", sides=5)


def _row(kind, paints):
    m = Prop("row" + ("_" + kind if kind else ""), dict({"soil": SOIL, "soil2": SOIL2}, **paints))
    _soil_row(m)
    m.marks["radius"] = [.75]
    return m


def row():
    """A bed that has just been hoed: small furrows, and a stick with a seed bag on it."""
    m = _row("", {"wood": HONEY, "paper": WHITE, "red": RED, "carrot": CARROT, "leaf": LEAF})
    for k in range(8):
        x = -.58 + k * .165
        m.lathe([(.034, .088), (.018, .080), (0, .076)], "soil2", at=(x, 0, .0), sides=7, closed=False, crease=60)
    m.cord([(.70, -.02, -.02), (.705, .30, -.03)], .0075, "wood", sides=5, per=1)
    with m.put((.705, .255, -.040), turn=(0, 0, -6)):
        m.board((0, 0, 0), (.095, .125, .010), "paper", edge=.002, plain=True)
        m.board((0, .052, -.002), (.097, .022, .012), "red", edge=0)
        with m.put((0, -.012, -.0065)):
            m.poly([(-.016, .016, 0), (.016, .016, 0), (0, -.034, 0)], [(0, 1, 2), (2, 1, 0)], "carrot")
            for s in (-1, 0, 1):
                m.poly([(.010 * s - .004, .016, 0), (.010 * s + .004, .016, 0), (.018 * s, .036, 0)], [(0, 1, 2), (2, 1, 0)], "leaf")
    return m


def row_cabbage():
    m = _row("cabbage", {"green": FRESH, "heart": ("c5dc92", "9dba6b"), "vein": ("dcebb0", "b4cc84"), "plum": ("9a6b94", "6f466c"), "plum2": ("c39ab9", "966b8e")})
    rng = m.rng
    for k, x in enumerate((-.55, -.18, .19, .55)):
        blue = k == 2
        leaf, inner, vein = ("plum", "plum2", "plum2") if blue else ("green", "heart", "vein")
        r = .118 * rng.uniform(.93, 1.07)
        with m.put((x, .070, rng.uniform(-.015, .015)), turn=(rng.uniform(-4, 4), rng.uniform(0, 360), rng.uniform(-4, 4))):
            m.lathe([(.86 * r, .15 * r), (.92 * r, .75 * r), (.62 * r, 1.32 * r), (0, 1.52 * r)], inner, sides=9, crease=80, closed=False)
            for j, (a, t) in enumerate(((.3, .8), (2.4, .9), (4.4, .85))):
                line = [(np.sin(a + b) * q * r, y * r, np.cos(a + b) * q * r) for b, q, y in ((0, .93, .80), (.10, .70, 1.25), (.35, .28, 1.47))]
                m.ribbon(line, .075 * r, vein, up=(np.sin(a), 1.1, np.cos(a)), lift=.03 * r)
            for j in range(6):
                a = j / 6 * 2 * np.pi
                low = j % 2
                d, sd = np.array([np.sin(a), 0, np.cos(a)]), np.array([np.cos(a), 0, -np.sin(a)])
                o, y = (1.95, .62) if low else (1.55, 1.02)
                pts = [d * r * .55, d * r * 1.15 + sd * r * .72 + (0, y * r * .55, 0), d * r * o + sd * r * .46 + (0, y * r, 0), d * r * (o + .10) + (0, y * r * .86, 0), d * r * o - sd * r * .46 + (0, y * r, 0),
                       d * r * 1.15 - sd * r * .72 + (0, y * r * .55, 0), d * r * 1.22 + (0, y * r * .38, 0)]
                m.thin(pts, [(0, 1, 6), (1, 2, 6), (2, 3, 6), (3, 4, 6), (4, 5, 6), (5, 0, 6)], leaf, up=(0, 1, 0))
                m.ribbon([pts[0] + (0, .1 * r, 0), pts[6], pts[3]], .10 * r, vein, up=(-d[0] * .3, 1, -d[2] * .3), lift=.035 * r)
    return m


def row_carrot():
    """Carrots that show their shoulders; one is half out of the ground."""
    m = _row("carrot", {"carrot": CARROT, "line": ("c4602a", "974720"), "leaf": ("6fae4e", "4a8240"), "leaf2": FRESH})
    rng = m.rng
    for k in range(7):
        x, z = -.58 + k * .193, .020 * (-1) ** k
        out = k == 4
        up = .070 if out else rng.uniform(.006, .020)
        with m.put((x, .078 + up, z), turn=(rng.uniform(-8, 8), k * 70, rng.uniform(-8, 8) + (16 if out else 0))):
            m.lathe(([(.030, -.090)] if out else []) + [(.041, -.016), (.037, .006), (.013, .013), (0, .012)], "carrot", sides=8, crease=70, closed=False)
            if out:
                for y in (-.030, -.055):
                    m.ribbon([(np.sin(b) * .041, y, np.cos(b) * .041) for b in (2.6, 3.1, 3.7)], .006, "line", up=(0, 0, -1), lift=.004)
            for j in range(5):
                a = j / 5 * 2 * np.pi
                lean = .30 if j % 2 else .75
                _feather(m, (np.sin(a) * .010, .006, np.cos(a) * .010), (np.sin(a) * lean, 1.0, np.cos(a) * lean), rng.uniform(.20, .26) * (1.12 if j % 2 else .95), .056, "leaf" if j % 3 else "leaf2", lobes=3)
    return m


def row_pumpkin():
    """Pumpkins among their big leaves, one of them still small."""
    m = _row("pumpkin", {"orange": ("f09a4a", "c76c34"), "line": ("c98a3c", "a06628"), "green": ("a9bf78", "7f9a58"), "stem": MOSS, "leaf": LEAF, "leaf2": FRESH})
    rng = m.rng
    pumpkin(m, (-.36, .068, -.02), .165, "orange", turn=(0, 30, 5), ribs=8, per=2)
    pumpkin(m, (.30, .070, .03), .130, "orange", turn=(4, 160, -4), ribs=8, per=2)
    pumpkin(m, (.665, .060, -.05), .070, "green", turn=(0, 60, 0), high=.95, ribs=6, per=2)
    vine = [(-.74, .055, .06), (-.55, .12, .12), (-.30, .105, .17), (-.05, .125, .04), (.12, .105, -.10), (.36, .115, -.14), (.56, .115, -.02), (.72, .070, .08)]
    m.cord(vine, .0100, "stem", sides=4, per=2)
    for k, (x, z, a, up) in enumerate(((-.62, .13, 200, .13), (-.60, -.10, 320, .10), (-.14, .10, 160, .16), (-.08, -.13, 20, .12), (.06, .03, 80, .19), (.12, -.20, 350, .08), (.48, .12, 170, .14), (.50, -.15, 10, .11), (.02, .20, 190, .07))):
        root = np.array([x, .085, z])
        tip = np.array([np.sin(np.radians(a)), 0, np.cos(np.radians(a))])
        side = np.array([tip[2], 0, -tip[0]])
        c = root + (0, up, 0) + tip * .02
        m.cord([root, c], .0065, "stem", sides=3, per=1, ends=False)
        q = .105 * rng.uniform(.9, 1.15)
        rim = [(-.35, -.55), (-.95, -.50), (-.80, .05), (-1.0, .55), (-.40, .60), (0, 1.0), (.40, .60), (1.0, .55), (.80, .05), (.95, -.50), (.35, -.55)]
        pts = [c] + [c + side * u * q + tip * v * q - (0, .30 * q * (u * u + v * v) - .02 * (i % 2), 0) for i, (u, v) in enumerate(rim)]
        m.thin(pts, [(0, 1 + i, 1 + (i + 1) % 11) for i in range(11)], ("leaf", "leaf2")[k % 3 == 1], up=(0, 1, 0))
    return m


def row_strawberry():
    """Strawberries ripe and white, and flowers, on a bed of straw."""
    m = _row("strawberry", {"straw": STRAW, "leaf": LEAF, "leaf2": FRESH, "red": RED, "white": WHITE, "yellow": YELLOW})
    rng = m.rng
    straws(m, 40, lambda k: ((rng.uniform(-.68, .68), .070 + rng.uniform(.0, .02), rng.uniform(-.19, .19)), (rng.normal(), rng.uniform(-.02, .16), rng.normal())), .16, ["straw"], wide=.0075)
    for k, x in enumerate((-.54, -.18, .18, .54)):
        c = np.array([x, .080, rng.uniform(-.015, .015)])
        for j in range(6):
            a = j / 6 * 2 * np.pi + rng.uniform(-.2, .2)
            lean = .45 if j % 2 else 1.0
            d = np.array([np.sin(a), 0, np.cos(a)])
            tip = c + d * .105 * lean + (0, .165 - .070 * lean, 0)
            m.cord([c, tip], .0050, "leaf2", sides=3, per=1, ends=False)
            for b in (-1.2, 0, 1.2):   # (three round leaflets)
                e = np.array([np.sin(a + b), 0, np.cos(a + b)])
                m.leaf(tip - e * .006, tip + e * .088 - (0, .020, 0), .082, "leaf" if j % 3 else "leaf2", bow=.14, up=(0, 1, 0), both=False)
        for j, (a, q) in enumerate(((3.6, .165), (2.5, .180), (.4, .170))):
            d = np.array([np.sin(a + .5 * (k % 2)), 0, np.cos(a + .5 * (k % 2))])
            p = c + d * q
            p[1] = .068
            m.cord([c + (0, .03, 0), p + (0, .075, 0), p + (0, .056, 0)], .0036, "leaf2", sides=3, per=1, ends=False)
            q, tone = .035, "white" if j == 1 and k == 2 else "red"       # (it hangs with its tip down; a green collar above)
            with m.put(p + (0, .060, 0), (158, a * 50, 14)):
                m.lathe([(.55 * q, .03 * q), (1.0 * q, .62 * q), (.68 * q, 1.42 * q), (0, 2.05 * q)], tone, sides=5, crease=80, closed=False)
                star = [(np.sin(b) * w * q, y * q, np.cos(b) * w * q) for b, w, y in ((i * np.pi / 5, *((1.30, .62) if i % 2 == 0 else (.62, .02))) for i in range(10))]
                m.poly(star + [(0, -.06 * q, 0)], [(i, (i + 1) % 10, 10) for i in range(10)], "leaf2", 20, away=(0, 5 * q, 0))
        if k % 2 == 0:
            p = c + (.075, .170, -.075)
            m.bloom(p, .070, "white", "yellow", petals=5, turn=(-24, 0, -14), cup=.12, both=False)
            m.cord([c, p], .0040, "leaf2", sides=3, per=1, ends=False)
    return m


def compost():
    """A box of slats full of good things turning into earth: leaves, an apple core, eggshells, and a pumpkin plant that grows out of it."""
    m = Prop("compost", {"wood": WOOD2, "wood2": WOOD, "soil": SOIL, "leaf": LEAF, "leaf2": GINGER, "yellow": YELLOW, "white": WHITE, "red": RED})
    w, h = .42, .52
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.beam([(w * sx, -.05, w * sz), (w * sx, h + .06, w * sz)], .056, .056, "wood2", across=(1, 0, 0), edge=.008, plain=True)
    for k in range(5):
        y = .070 + k * .105
        for s in (-1, 1):
            if not (s < 0 and k == 4):   # (one is taken out in front, where one tips things in)
                m.board((0, y + m.rng.uniform(-.006, .006), (w + .036) * s), (w * 2 + .09, .078, .020), "wood" if (k + (s > 0)) % 3 else "wood2", turn=(0, 0, m.rng.uniform(-1, 1)), edge=.004, plain=True)
            m.board(((w + .036) * s, y + m.rng.uniform(-.006, .006), 0), (.020, .078, w * 2 + .05), "wood2" if (k + (s > 0)) % 3 == 1 else "wood", turn=(m.rng.uniform(-1, 1), 0, 0), edge=.004, plain=True)
    def heap(u, v):
        x, z = (u - .5) * 2 * w, (v - .5) * 2 * w
        rise = (np.sin(np.pi * np.clip(u, .02, .98)) * np.sin(np.pi * np.clip(v, .02, .98))) ** .7
        return (x, .40 + .26 * rise + .018 * np.sin(x * 23 + z * 11), z)
    m.sheet(heap, 7, 7, "soil", under=False, rim=False, crease=50, away=(0, -5, 0))
    m.lathe([(w * 1.35, 0), (w * 1.35, .42)], "soil", spin=45, sides=4, closed=False)
    top = lambda x, z: heap(x / (2 * w) + .5, z / (2 * w) + .5)[1]
    rng = m.rng
    for k in range(26):
        a, q = k * 2.4, .37 * np.sqrt((k + .5) / 26)
        x, z = np.sin(a) * q, np.cos(a) * q
        e = unit(np.array([rng.normal(), rng.uniform(-.1, .3), rng.normal()]))
        p = np.array([x, top(x, z) + .010, z])
        m.leaf(p - e * .07, p + e * .075, .095, ("leaf2", "leaf", "leaf2", "yellow")[k % 4], bow=.25)
    # an apple core, two halves of an egg, a banana skin
    with m.put((-.14, top(-.14, -.22) + .035, -.22), turn=(60, 30, 40)):
        m.lathe([(0, -.045), (.026, -.040), (.012, -.012), (.012, .012), (.026, .040), (0, .045)], lambda b, i: ("red", "white", "white", "white", "red")[b], sides=7, crease=40)
    for x, z, t in ((.10, -.27, 20), (.17, -.20, -35)):
        m.lathe([(0, -.030), (.020, -.022), (.029, .0), (.027, .012), (.022, .0), (0, -.018)], "white", at=(x, top(x, z) + .030, z), turn=(t, 0, t), sides=8, crease=60, closed=False)
    for b in (-.7, .2, 1.2):
        p = np.array([-.24, top(-.24, .02) + .075, .02])
        e = np.array([np.sin(b * 1.7), 0, np.cos(b * 1.7)])
        m.beam([p, p + e * .05 + (0, -.010, 0), p + e * .085 + (0, -.068, 0)], [.018, .030, .010], .005, "yellow", edge=0, plain=True)
    # what grows out of it by itself
    vine = [(.12, top(.12, .10) - .02, .10), (.17, .70, .06), (.30, .76, -.08), (.46, .66, -.20), (.50, .46, -.28), (.49, .30, -.26)]
    m.cord(vine, [.011, .010, .009, .008, .007, .005], "leaf", sides=4, per=2)
    for (x, y, z), a in zip(vine[1:], (20, 140, 60, 170, 80)):
        c, e = np.array([x, y, z]), np.array([np.sin(np.radians(a)), 0, np.cos(np.radians(a))])
        sd = np.array([e[2], 0, -e[0]])
        q = .095
        rim = [(-.35, -.35), (-.95, .0), (-.75, .55), (-.35, .75), (0, 1.25), (.35, .75), (.75, .55), (.95, .0), (.35, -.35)]
        c = c + (0, .035, 0)
        pts = [c] + [c + sd * u * q + e * v * q - (0, .35 * q * (u * u + v * v), 0) for u, v in rim]
        m.thin(pts, [(0, 1 + i, 1 + (i + 1) % 9) for i in range(9)], "leaf", up=(0, 1, 0))
    m.bloom((.395, .775, -.135), .125, "yellow", "leaf2", petals=5, turn=(-25, 0, -25), cup=.45)
    m.wonky(.005)
    m.solid_box((0, .30, 0), (.94, .60, .94))
    m.marks["radius"] = [.62]
    return m


MODELS = {
    "prop_watering_can": watering_can,
    "prop_spade": spade,
    "prop_rake": rake,
    "prop_hay_fork": hay_fork,
    "prop_tool_rack": tool_rack,
    "prop_bucket": bucket,
    "prop_bucket_full": lambda: bucket(True),
    "prop_beehive": beehive,
    "prop_beehive_straw": beehive_straw,
    "prop_birdhouse": birdhouse,
    "prop_birdhouse_post": birdhouse_post,
    "prop_bird_bath": bird_bath,
    "prop_gnome_cat": gnome_cat,
    "prop_sundial": sundial,
    "prop_rose_arch": rose_arch,
    "prop_bean_poles": bean_poles,
    "prop_row": row,
    "prop_row_cabbage": row_cabbage,
    "prop_row_carrot": row_carrot,
    "prop_row_pumpkin": row_pumpkin,
    "prop_row_strawberry": row_strawberry,
    "prop_compost": compost,
}
