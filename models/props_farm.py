"""The farm: hay, a scarecrow, churns, troughs, a house for a cat, the washing."""
import numpy as np

from prop_kit import (BRASS, COFFEE, DARK, DENIM, GINGER, HONEY, IRON, LEAF, LEMON, MOSS, PALE, PINK, PLUM, Prop, RED, ROCK, ROCK2, ROPE, ROSE, SOIL, STRAW, TURF, WHITE,
                      WILLOW, WOOD, WOOD2, WOOD3, YELLOW, curve, ellipse, heart, smooth, unit)
from props_food import CARROT
from props_garden import SOIL2, WATER, bird, facing, straws
from props_market import ZINC

HAY = ("ecd07a", "c49c4a")
HAY2 = ("dcb95e", "ab853b")
HAY3 = ("f7e6a8", "d6b869")
FALU = ("a5402f", "762b26")     # the red ochre of Finnish barns


def _strokes(m, many, place, long, wide, paint, lift=.004):
    """Straws painted on a surface: place(k) -> (middle, which way the straw lies, which way the surface looks)."""
    for k in range(many):
        p, way, up = (np.asarray(v, float) for v in place(k))
        way = unit(way)
        long_ = long * m.rng.uniform(.6, 1.3)
        bent = np.cross(up, way) * m.rng.uniform(-.12, .12) * long_
        m.ribbon([p - way * long_ * .5, p + bent, p + way * long_ * .5], wide, paint if isinstance(paint, str) else paint[k % len(paint)], up=up, lift=lift)


# ---- hay

def _bale(m, long=.80, high=.34, deep=.44, at=(0, 0, 0), turn=(0, 0, 0), many=1.0):
    """A square bale lying on `at`, tied with two strings."""
    rng = m.rng
    with m.put(at, turn):
        h = np.array([long, high, deep]) * .5
        c = np.array([0, h[1], 0])
        # soft edges: a box with a second ring of points drawn in by the strings
        xs = [-1, -.62, -.42, -.30, .30, .42, .62, 1]
        pull = [.97, 1.03, .93, 1.03, 1.03, .93, 1.03, .97]
        e = .045
        pts = []
        for x, q in zip(xs, pull):
            y, z = h[1] * q, h[2] * q
            pts += [c + (x * h[0], a, b) for a, b in ((-y + e, -z), (y - e, -z), (y, -z + e), (y, z - e), (y - e, z), (-y + e, z), (-y, z - e), (-y, -z + e))]
        n = len(xs)
        faces, paints = [], []
        for i in range(n - 1):
            for j in range(8):
                a, b = i * 8 + j, i * 8 + (j + 1) % 8
                faces.append((a, b, b + 8, a + 8))
                paints.append("hay")
        for i, s in ((0, -1), (n - 1, 1)):
            row = [i * 8 + j for j in range(8)]
            k = len(pts)
            pts += [c + (s * (h[0] + .018), (pts[q][1] - c[1]) * .80, pts[q][2] * .80) for q in row]
            faces += [(row[j], row[(j + 1) % 8], k + (j + 1) % 8, k + j) for j in range(8)] + [tuple(k + j for j in range(8))]
            paints += ["hay2"] * 8 + ["hay3"]
        m.poly(pts, faces, paints, 40, away=c)
        for x in (-.42, .42):
            y, z = h[1] * .945, h[2] * .945
            ring = [(x * h[0], h[1] + a, b) for a, b in ((-y + e, -z), (y - e, -z), (y, -z + e), (y, z - e), (y - e, z), (-y + e, z), (-y, z - e), (-y, -z + e), (-y + e, -z))]
            m.cord(ring, .0085, "string", sides=4, per=1, ends=False)

        def side(k):
            u, v = rng.uniform(-.9, .9), rng.uniform(-.8, .8)
            f = k % 4
            if f == 0:
                return c + (u * h[0], v * h[1], -h[2] * 1.02), (1, rng.uniform(-.35, .35), 0), (0, 0, -1)
            if f == 1:
                return c + (u * h[0], h[1] * 1.02, v * h[2]), (1, 0, rng.uniform(-.5, .5)), (0, 1, 0)
            if f == 2:
                return c + (u * h[0], v * h[1], h[2] * 1.02), (1, rng.uniform(-.35, .35), 0), (0, 0, 1)
            s = 1 if k % 8 == 3 else -1
            return c + (s * (h[0] + .019), v * h[1] * .7, u * h[2] * .7), (0, rng.uniform(-1, 1), rng.uniform(-1, 1)), (s, 0, 0)
        _strokes(m, int(46 * many), side, .15, .0085, ["hay3", "hay2", "hay3"], lift=.012)

        def loose(k):
            u = rng.uniform(-.95, .95)
            a = rng.uniform(-.3, np.pi + .3) if k % 5 else rng.uniform(0, 2 * np.pi)
            p = c + (u * h[0], np.sign(np.sin(a)) * min(abs(np.sin(a)) * 1.6, 1) * h[1], np.cos(a) * h[2])
            return p, (rng.uniform(-1, 1) * 1.2, np.sin(a) * .7, np.cos(a))
        straws(m, int(26 * many), loose, .075, ["hay3", "hay"], wide=.0045)


HAYS = {"hay": HAY, "hay2": HAY2, "hay3": HAY3, "string": RED}


def hay_bale():
    """One sits on it well."""
    m = Prop("hay_bale", HAYS)
    _bale(m)
    m.wonky(.008)
    m.seat((-.19, .345, -.13))
    m.seat((.19, .345, -.13))
    m.solid_box((0, .17, 0), (.80, .34, .44))
    m.marks["radius"] = [.48]
    return m


def hay_bales():
    """Three bales, one on top of the others, and a mouse that lives there."""
    m = Prop("hay_bales", dict(HAYS, mouse=("b9a898", "8c7a6c"), pink=PINK, dark=COFFEE))
    _bale(m, at=(-.42, 0, .03), turn=(0, 4, 0), many=.8)
    _bale(m, at=(.43, 0, -.02), turn=(0, -5, 0), many=.8)
    _bale(m, at=(.03, .338, .03), turn=(0, 14, 0), many=.9)
    # the mouse looks round the corner of the upper one
    with m.put((-.455, .345, -.150), turn=(0, 20, 0)):
        m.bead((0, .034, .012), (.030, .032, .042), "mouse", sides=8)
        m.lathe([(.021, 0), (.012, .022), (0, .032)], "mouse", at=(0, .036, -.022), turn=(-84, 0, 0), sides=7, crease=70, closed=False)
        m.bead((0, .040, -.056), .0055, "pink", sides=5)
        for s in (-1, 1):
            m.lathe([(.018, .004), (.016, .008), (0, .006)], "pink", at=(.020 * s, .066, .002), turn=(-70, 0, -14 * s), sides=7, closed=False)
            m.lathe([(0, .0), (.019, .003), (.018, .004)], "mouse", at=(.020 * s, .066, .002), turn=(-70, 0, -14 * s), sides=7, closed=False)
            m.bead((.013 * s, .046, -.032), .0052, "dark", sides=5)
        m.cord([(0, .012, .050), (.030, .008, .085), (.010, .008, .120), (.040, .010, .150)], [.0055, .0045, .0035, .0020], "pink", sides=4, per=2)
    m.wonky(.008)
    m.seat((-.62, .345, -.11))
    m.seat((.62, .345, -.13))
    m.solid_box((0, .17, 0), (1.66, .34, .50), 0)
    m.solid_box((.03, .51, .03), (.80, .34, .44), 14)
    m.marks["radius"] = [.90]
    return m


def hay_bale_round():
    """A big round one: she can jump on top of it."""
    m = Prop("hay_bale_round", HAYS).grown(turn=90)       # (its rolled end is its front)
    rng = m.rng
    R, half = .50, .44
    n = 18
    pts, faces, paints = [], [], []
    rows = [(-half, .90), (-half * .86, 1.0), (-half * .30, 1.012), (half * .30, 1.012), (half * .86, 1.0), (half, .90)]
    for x, q in rows:
        for j in range(n):
            a = j / n * 2 * np.pi
            y = np.cos(a)
            r = R * q
            pts.append((x, max(R * .97 + y * r, .0) if y > -.9 else .0, np.sin(a) * r))
    for i in range(len(rows) - 1):
        for j in range(n):
            a, b = i * n + j, i * n + (j + 1) % n
            faces.append((a, b, b + n, a + n))
            paints.append("hay")
    for i in (0, len(rows) - 1):
        faces.append(tuple(i * n + j for j in range(n)))
        paints.append("hay3")
    m.poly(pts, faces, paints, 40, away=(0, R * .97, 0))
    c = np.array([0, R * .97, 0])
    for s in (-1, 1):   # how it has been rolled up
        spiral = [c + (s * (half + .002), np.cos(t * s) * q, np.sin(t * s) * q) for t, q in ((k * .62, R * (.05 + .80 * k / 32)) for k in range(33))]
        m.ribbon(spiral, .020, "hay2", up=(s, 0, 0), lift=.006)
        _strokes(m, 12, lambda k, s=s: (c + (s * (half + .003), np.cos(k * 1.9) * R * (.15 + .055 * k), np.sin(k * 1.9) * R * (.15 + .055 * k)), (0, -np.sin(k * 1.9), np.cos(k * 1.9)), (s, 0, 0)), .13, .010, "hay", lift=.010)
    for x in (-.24, .02, .25):
        ring = [(x, max(c[1] + np.cos(a) * R * 1.016, .002), np.sin(a) * R * 1.016) for a in np.linspace(0, 2 * np.pi, n + 1)]
        m.cord(ring, .0075, "string", sides=3, per=1, ends=False)

    def round_(k):
        a = rng.uniform(-2.2, 2.2)
        d = np.array([0, np.cos(a), np.sin(a)])
        return c + d * R * 1.012 + (rng.uniform(-.38, .38), 0, 0), (rng.uniform(-.45, .45), -np.sin(a), np.cos(a)), d
    _strokes(m, 40, round_, .20, .010, ["hay3", "hay2", "hay3"], lift=.008)

    def loose(k):
        a = rng.uniform(-2.3, 2.3)
        d = np.array([0, np.cos(a), np.sin(a)])
        return c + d * R * .99 + (rng.uniform(-.42, .42), 0, 0), d * .8 + (rng.uniform(-1, 1), 0, 0) + np.array([0, -np.sin(a), np.cos(a)]) * rng.uniform(-1, 1)
    straws(m, 26, loose, .095, ["hay3", "hay"], wide=.005)
    m.wonky(.008)
    m.solid_box((0, .48, 0), (.88, .96, .72))
    m.solid_box((0, .48, 0), (.88, .50, .98))
    m.marks["radius"] = [.62]
    return m


def _shaggy(m, tiers, sides=18, at=(0, 0, 0), drop=.10, flat=1.0, light="hay", dark="hay2", over=.075):
    """Hay in tiers like a skirt of straw: `tiers` = [(radius, height of its lower edge)], from the ground up; the last one is the top.
    Each tier hangs over the one below it with an uneven edge, and lies in its shade there."""
    rng = m.rng
    with m.put(at):
        for k in range(len(tiers) - 1):
            (r0, y0), (r1, y1) = tiers[k], tiers[k + 1]
            last = k == len(tiers) - 2
            pts, faces, colors = [], [], []
            phase = rng.uniform(0, 1)
            ang = [(j + phase + rng.uniform(-.18, .18)) / sides * 2 * np.pi for j in range(sides)]
            for j, a in enumerate(ang):      # the edge that hangs: long and short by turns
                long = (1.0 if j % 2 else .15) + rng.uniform(-.25, .25)
                r = r0 * (1.0 + over * (.7 + .6 * (j % 2)))
                pts.append((np.sin(a) * r, y0 - drop * long * (k > 0) - .01 * (k == 0), np.cos(a) * r * flat))
            for j, a in enumerate(ang):
                r, y = r0 * .26 + r1 * .75, y0 + (y1 - y0) * .74
                pts.append((np.sin(a) * r, y, np.cos(a) * r * flat))
            if last:
                pts.append((0, y1, 0))
            else:
                for j, a in enumerate(ang):
                    pts.append((np.sin(a) * r1 * .93, y1 + .02, np.cos(a) * r1 * .93 * flat))
            for j in range(sides):
                i = (j + 1) % sides
                faces.append((j, i, sides + i, sides + j))
                colors.append(light)
                faces.append((sides + j, sides + i, 2 * sides) if last else (sides + j, sides + i, 2 * sides + i, 2 * sides + j))
                colors.append(light if last else dark)
            m.poly(pts, faces, colors, 32, away=(0, (y0 + y1) / 2 - .5, 0))


def haystack():
    """A stack of hay round a pole, with a hollow in front that somebody has slept in: one leans back in it. The hay fork is stuck in its side."""
    m = Prop("haystack", {"hay": HAY, "hay2": HAY2, "hay3": HAY3, "wood": WOOD2, "wood2": HONEY, "red": RED, "leaf": LEAF, "blue": DENIM})
    rng = m.rng
    _shaggy(m, [(.98, 0), (.93, .30), (.82, .62), (.62, .95), (.36, 1.24), (.09, 1.48)], sides=22, drop=.13)
    # (pressed in where a head has rested)
    for piece in m.extra:
        away = piece[0] - np.array([0, .66, -1.02])
        far = np.linalg.norm(away * (1, .8, 1), axis=1)
        near = far < .34
        piece[0][near, 2] += ((.34 - far[near]) * .9).astype(piece[0].dtype)
    m.cord([(0, 1.30, 0), (.012, 1.68, .004)], [.026, .021], "wood", sides=6, per=1)
    # a flag of ribbon at its top
    m.cord([(.010, 1.640, .004), (.030, 1.630, -.020)], .012, "red", sides=5, per=1)
    for s in (-1, 1):
        m.thin([(.02, 1.635, -.012), (.02 + .02 * s, 1.610, -.018), (.05 + .055 * s, 1.500, -.040), (.02 + .075 * s, 1.530, -.030)], [(0, 1, 2, 3)], "red", up=(0, .2, -1))
    # the hollow: a nest of lighter hay at the foot of the stack, with a rim
    nest = []
    for k in range(10):
        a = k / 9 * np.pi * 1.16 - np.pi * 1.08
        nest.append((np.cos(a) * .40, .10 + .045 * np.sin(k * 2.1) + .34 * max(-np.sin(a) - .35, 0) * 0, -.89 + np.sin(a) * .40))
    m.cord(nest, [.05, .085, .095, .10, .095, .10, .095, .10, .085, .05], "hay2", sides=6, per=1)
    m.lathe([(.40, .085), (.20, .075), (0, .070)], "hay3", at=(0, 0, -.97), sides=12, closed=False, crease=60)

    def on(k):
        a, q = rng.uniform(0, 2 * np.pi), rng.uniform(.05, .95)
        y = 1.40 * q
        r = np.interp(y, [0, .30, .62, .95, 1.24, 1.48], [.98, .93, .82, .62, .36, .09])
        d = np.array([np.sin(a), 0, np.cos(a)])
        return d * r + (0, y, 0), unit(np.array([0, -1, 0]) + d * .6 + np.cross(d, (0, 1, 0)) * rng.uniform(-.5, .5)), d + (0, .55, 0)
    _strokes(m, 46, on, .24, .013, ["hay3", "hay2"], lift=.022)
    straws(m, 44, lambda k: (on(k)[0] * (.98, 1, .98), on(k)[2] * .8 + on(k)[1] * rng.uniform(.4, 1.2)), .15, ["hay3", "hay", "hay2"], wide=.0065)
    straws(m, 26, lambda k: ((rng.uniform(-.40, .40), .09, -.99 + rng.uniform(-.38, .30)), (rng.normal(), rng.uniform(.0, .5), rng.normal())), .13, ["hay3", "hay"], wide=.0055)
    # the fork, forgotten
    with m.put((.74, .54, -.16), turn=(20, -62, 0)):
        with m.put(turn=(-58, 0, 0)):
            m.cord([(0, -.10, 0), (.006, .40, .004), (-.004, .74, 0)], [.0165, .0150, .0145], "wood", sides=6, per=2)
    # a cornflower and a poppy that came along with the hay
    for a, y, r, paint in ((2.55, .72, .80, "blue"), (3.62, .98, .62, "red"), (2.95, 1.16, .46, "blue")):
        d = np.array([np.sin(a), .35, np.cos(a)])
        m.bloom((np.sin(a) * r, y, np.cos(a) * r), .085, paint, None, petals=6, turn=facing(d), cup=.18)
    m.wonky(.012)
    m.seat((0, .125, -1.00))
    m.solid_post((0, 0, .06), .80, .62)
    m.solid_post((0, .60, .06), .50, .55)
    m.marks["radius"] = [1.2]
    return m


def hay_pole():
    """Hay drying on a pole with pegs, as on the fields of old Finland. Plant a whole row of them."""
    m = Prop("hay_pole", {"hay": HAY, "hay2": HAY2, "hay3": HAY3, "wood": WOOD2, "leaf": LEAF})
    rng = m.rng
    m.cord([(0, -.05, 0), (.012, .90, .006), (-.004, 1.86, 0)], [.028, .025, .020], "wood", sides=6, per=1)
    for a, y in ((.3, .34), (1.9, .38)):
        d = np.array([np.sin(a), 0, np.cos(a)]) * .30
        m.cord([(0, y, 0) - d, (0, y + .02, 0) + d], .012, "wood", sides=5, per=1)
    _shaggy(m, [(.33, .36), (.36, .56), (.33, .86), (.27, 1.16), (.19, 1.44), (.05, 1.68)], sides=14, drop=.17)
    m.poly([(np.sin(k / 12 * 2 * np.pi) * .33, .40, np.cos(k / 12 * 2 * np.pi) * .33) for k in range(12)], [tuple(range(12))], "hay2", away=(0, 2, 0))

    def on(k):
        a, y = rng.uniform(0, 2 * np.pi), rng.uniform(.34, 1.55)
        r = np.interp(y, [.36, .56, .86, 1.16, 1.44, 1.68], [.33, .36, .33, .27, .19, .05])
        d = np.array([np.sin(a), 0, np.cos(a)])
        return d * r + (0, y, 0), unit(np.array([0, -1, 0]) + d * .15 + np.cross(d, (0, 1, 0)) * rng.uniform(-.3, .3)), d + (0, .35, 0)
    _strokes(m, 24, on, .22, .012, ["hay3", "hay2"], lift=.016)
    straws(m, 30, lambda k: (on(k)[0], on(k)[2] * .8 + on(k)[1] * rng.uniform(.6, 1.6)), .14, ["hay3", "hay", "hay2"], wide=.0065)
    straws(m, 10, lambda k: ((np.sin(k * 2.4) * .29, .36, np.cos(k * 2.4) * .29), (np.sin(k * 2.4) * .3, -1, np.cos(k * 2.4) * .3)), .13, ["hay2", "hay"], wide=.0075)
    m.wonky(.010)
    m.solid_post((0, 0, 0), .27, 1.0)
    m.marks["radius"] = [.42]
    m.marks["tall"] = [1]
    return m


# ---- the scarecrow

def scarecrow(hat=True):
    """It is too kind for its job: a sparrow sits on its arm and another looks out of its pocket. The mark "hat" is the top of its head."""
    m = Prop("scarecrow" + ("" if hat else "_bare"), {"sack": ("ecd5a0", "c4a46c"), "shirt": RED, "denim": DENIM, "straw": STRAW, "wood": WOOD2, "dark": COFFEE, "yellow": YELLOW, "cream": WHITE}, cell=.0125, tris=760)
    rng = m.rng
    # the cross it hangs on
    m.log((0, -.05, .010), (.006, .52, .010), .030, "wood", "wood", "wood", sides=6, seg=1)
    m.cord([(-.600, .872, 0), (-.30, .890, 0), (0, .880, 0), (.30, .890, 0), (.600, .860, 0)], .0155, "wood", sides=6, per=1)
    # trousers of denim with a bib, a checked shirt, all stuffed with straw
    for s in (-1, 1):
        m.roll((.066 * s, .520, 0), (.094 * s, .270, -.006), .074, .068, "denim", melt=.025)
    m.ball((0, .555, 0), (.142, .095, .108), "denim", melt=.03)
    m.ball((0, .690, 0), (.140, .150, .104), "shirt", melt=.03)
    m.roll((-.09, .815, 0), (.09, .815, 0), .066, .066, "shirt", melt=.03)
    for s in (-1, 1):
        m.rope([(.10 * s, .830, 0), (.24 * s, .862, 0), (.40 * s, .862, -.006)], [.062, .056, .064], "shirt", melt=.02)
    m.slab((0, .660, -.098), (.170, .170, .050), "denim", melt=.012, soft=.02)
    # the head: a sack with ears, tied at its neck
    head = m.put((0, .900, -.004), scale=1.30)
    with head:
        m.ball((0, .110, -.002), (.128, .108, .112), "sack", melt=.02)
        m.ball((0, .075, -.041), (.092, .066, .072), "sack", melt=.03)
        for s in (-1, 1):
            m.roll((.080 * s, .176, .004), (.128 * s, .262, .008), .044, .010, "sack", melt=.022, flat=((0, 0, 1), .6))
    m.roll((0, .945, 0), (0, .865, 0), .058, .074, "sack", melt=.02)
    # ---- what is sewn on
    for s in (-1, 1):
        # the braces of its trousers
        m.beam([(.062 * s, .738, -.128), (.080 * s, .830, -.076), (.072 * s, .880, -.012)], .030, .010, "denim", across=(1, 0, 0), edge=0, plain=True, per=2)
        m.lathe([(.015, 0), (.013, .008), (0, .009)], "yellow", at=(.062 * s, .722, -.1245), turn=(-90, 0, 0), sides=7, crease=40, closed=False)
    with m.put((0, .900, -.004), scale=1.30):
        for s in (-1, 1):
            # a button for each eye, one blue; whiskers of straw; red cheeks
            m.lathe([(.0235, .0), (.0235, .006), (.017, .008), (0, .007)], "dark" if s < 0 else "denim", at=(.048 * s, .124, -.1035), turn=facing((.36 * s, .10, -1)), sides=9, crease=40, closed=False)
            for y, dy in ((.085, .018), (.067, -.012)):
                m.poly([(.070 * s, y - .0045, -.104), (.070 * s, y + .0045, -.104), (.190 * s, y + dy, -.078)], [(0, 1, 2), (2, 1, 0)], "straw")
            m.spot((.083 * s, .072, -.0935), .040, .030, "shirt", up=(.62 * s, 0, -1), sides=8, lift=.006)
        m.poly([(-.015, .098, -.1215), (.015, .098, -.1215), (.017, .090, -.1235), (0, .076, -.1258), (-.017, .090, -.1235)], [(0, 1, 2, 3, 4)], "shirt", away=(0, .1, 0))
        mouth = [(-.062, .066, -.098), (-.046, .044, -.111), (-.022, .040, -.117), (0, .055, -.1195), (.022, .040, -.117), (.046, .044, -.111), (.062, .066, -.098)]
        m.ribbon(mouth, .0085, "dark", up=(0, -.2, -1), lift=.006, per=2, pointed=False)
        for s in (-1, 1):   # (it is sewn on: a stitch at each end; and the holes of its buttons)
            m.ribbon([(.052 * s, .070, -.106), (.072 * s, .060, -.096)], .0065, "dark", up=(.45 * s, -.1, -1), lift=.007, pointed=False)
            for q in (-1, 1):
                m.spot(tuple(np.array([.048 * s, .124, -.1035]) + unit((.36 * s, .10, -1)) * .0076 + np.array([.0065 * q, .0025 * q, 0])), .0052, .0052, "cream", up=(.36 * s, .10, -1), sides=4, lift=.0025)
    # a patch on its knee, one on its belly pocket, a scarf with its ends in the wind
    with m.put((.090, .330, -.078), turn=(4, 176, 8)):
        m.cut([(-.040, -.036), (.040, -.040), (.044, .036), (-.036, .040)], .008, "yellow", edge=.002, back=False)
        for k in range(8):
            a = k / 8 * 2 * np.pi + .2
            m.spot((np.sin(a) * .044, np.cos(a) * .042, .002), .010, .010, "cream", up=(0, 0, 1), sides=4, lift=.005)
    m.board((0, .672, -.1255), (.110, .010, .006), "yellow", edge=0)
    m.hoop((0, .902, -.002), .066, .024, "yellow", turn=(6, 0, 0), sides=12, round_=5, flat=.8)
    with m.wind(.89, .22, .8):
        for x, long, z in ((-.034, .165, -.084), (.012, .130, -.092)):
            m.thin([(x - .022, .892, z + .006), (x + .022, .892, z + .006), (x + .030, .892 - long * .5, z - .030), (x - .026, .892 - long * .5, z - .030), (x + .028, .892 - long, z - .022), (x - .034, .892 - long, z - .022)],
                   [(0, 1, 2, 3), (3, 2, 4, 5)], "yellow", up=(0, 0, -1))
    # straw sticks out of its sleeves, its trousers and its neck
    for s in (-1, 1):
        straws(m, 13, lambda k: ((.425 * s, .862 + rng.uniform(-.03, .03), rng.uniform(-.035, .025)), (s, rng.uniform(-.45, .30), rng.uniform(-.45, .45))), .155, ["straw"], wide=.0070)
        straws(m, 12, lambda k: ((.096 * s + rng.uniform(-.035, .035), .245, rng.uniform(-.035, .030)), (rng.uniform(-.35, .35), -1, rng.uniform(-.35, .35))), .150, ["straw"], wide=.0070)
    straws(m, 9, lambda k: ((rng.uniform(-.07, .07), .90, -.060), (rng.uniform(-1, 1), rng.uniform(-.2, .7), -.7)), .080, ["straw"], wide=.0055)
    # the sparrows
    bird(m, (.300, .905, -.004), -18, "wood", "sack", cap="wood", beak="dark", scale=1.15)
    with m.put((-.022, .748, -.136), turn=(0, 14, 0)):
        m.bead((0, .010, 0), (.027, .026, .026), "wood", sides=8)
        m.bead((0, .001, -.010), (.020, .016, .018), "sack", sides=6)
        m.poly([(-.008, .010, -.024), (.008, .010, -.024), (0, .000, -.024), (0, .005, -.046)], [(0, 1, 3), (1, 2, 3), (2, 0, 3)], "dark", 20, away=(0, 0, 0))
        for s in (-1, 1):
            m.spot((.016 * s, .017, -.020), .0085, .010, "dark", up=(.6 * s, .1, -1), sides=5, lift=.002)
    if hat:
        with m.put((0, 1.148, .010), turn=(10, 0, -6), scale=1.12):
            m.lathe([(.235, -.034), (.150, -.012), (.112, .0), (.106, .066), (.080, .100), (0, .110)], "straw", sides=13, folds=5, deep=[.055, .02, 0, 0, 0, 0], crease=44, closed=False)
            m.lathe([(.100, -.006), (.150, -.018), (.234, -.041)], "straw", sides=16, folds=5, deep=[0, .02, .055], crease=50, closed=False)
            m.lathe([(.1150, .004), (.1110, .036)], "denim", sides=16, closed=False)
            for k in range(14):
                a = k / 14 * 2 * np.pi + .1
                m.ribbon([(np.sin(a) * .128, -.004, np.cos(a) * .128), (np.sin(a + .06) * .205, -.024, np.cos(a + .06) * .205)], .0065, "sack", lift=.004)
            m.bloom((.080, .030, -.085), .082, "cream", "yellow", petals=6, turn=facing((.65, .1, -.75)), cup=.10, both=False)
    m.marks["hat"] = [0, 1.170, .002]
    m.solid_post((0, 0, 0), .16, 1.1)
    m.marks["radius"] = [.62]
    m.marks["tall"] = [1]
    return m


# ---- churns, troughs

def _churn(m, tin="tin", tin2="tin2", band="band", plain=False):
    """A milk churn, 0.52 m high; a `plain` one for where several stand together."""
    if plain:
        m.lathe([(.132, 0), (.134, .050, tin), (.132, .298, tin2), (.132, .312, tin), (.077, .402), (.092, .444)], tin, sides=10, crease=36, closed=False)
        m.lathe([(.100, .440, tin2), (.102, .456), (.032, .484), (.039, .503), (0, .514)], tin2, sides=10, crease=36, closed=False)
        for s in (-1, 1):
            m.cord([(.078 * s, .412, 0), (.150 * s, .420, 0), (.168 * s, .380, 0), (.128 * s, .322, 0)], .0098, tin2, sides=3, per=1, ends=False)
        m.lathe([(.1362, .126), (.1390, .154), (.1355, .182)], band, sides=10, closed=False)
        return
    m.lathe([(.128, 0), (.134, .010), (.134, .040, tin2), (.137, .048), (.134, .056, tin), (.132, .290), (.136, .298, tin2), (.132, .306, tin), (.118, .345), (.080, .392), (.074, .432), (.092, .444)], tin, sides=14, crease=36, closed=False)
    m.lathe([(.100, .440, tin2), (.102, .456), (.084, .468, tin), (.052, .478), (.030, .480, tin2), (.030, .496), (.040, .502), (.034, .512), (0, .514)], tin2, sides=14, crease=36, closed=False)
    for s in (-1, 1):
        m.cord([(.078 * s, .412, 0), (.150 * s, .420, 0), (.168 * s, .380, 0), (.128 * s, .322, 0)], .0088, tin2, sides=5, per=2)
    m.lathe([(.1335, .128), (.1372, .130), (.1370, .178), (.1330, .180)], band, sides=14, closed=False)


CHURN = {"tin": ZINC, "tin2": ("d6d9cf", "a4a89c"), "band": RED}


def milk_churn():
    m = Prop("milk_churn", dict(CHURN))
    _churn(m)
    m.solid_post((0, 0, 0), .15, .50)
    m.marks["radius"] = [.2]
    return m


def milk_stand():
    """The platform by the road where the milk waits for its lorry: three churns, a little roof and a cat on its sign."""
    m = Prop("milk_stand", dict(CHURN, wood=WOOD2, wood2=WOOD, white=WHITE, roof=FALU, moss=MOSS))
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.beam([(.50 * sx, -.05, .25 * sz), (.50 * sx, 1.262 if sz > 0 else 1.186, .25 * sz)], .070, .070, "wood2", across=(1, 0, 0), edge=.008, plain=True)
        m.beam([(.50 * sx, .30, -.30), (.50 * sx, .30, .30)], .070, .040, "wood2", across=(0, 1, 0), edge=0, plain=True)
    for k in range(5):
        z = -.27 + k * .135
        m.board((m.rng.uniform(-.012, .012), .355, z), (1.22, .034, .122), ("wood", "wood2", "wood", "wood", "wood2")[k], turn=(0, m.rng.uniform(-.6, .6), 0), edge=.006, plain=True)
    # the back: three boards, one with a heart
    for k, x in enumerate((-.30, 0, .30)):
        m.board((x, .74, .262), (.285, .70, .022), "wood" if k != 1 else "wood2", edge=.005, plain=True)
    # the roof
    m.beam([(0, 1.170, -.40), (0, 1.295, .40)], 1.26, .030, "roof", across=(1, 0, 0), edge=.006)
    for x in (-.42, -.21, 0, .21, .42):
        m.beam([(x, 1.194, -.40), (x, 1.316, .40)], .030, .016, "roof", across=(1, 0, 0), edge=0, plain=True)
    m.pebble((-.36, 1.250, .10), (.105, .026, .085), "moss", sides=8)
    # the sign
    with m.put((0, 1.070, -.395), turn=(0, 180, 0)):
        m.cut(smooth([(-.23, -.055), (.23, -.055), (.235, .055), (.075, .060), (.062, .118), (.026, .074), (-.026, .074), (-.062, .118), (-.075, .060), (-.235, .055)], 1), .024, "white", edge=.005, back="flat")
        for s in (-1, 1):
            m.ribbon([(.018 * s, .016, .012), (.032 * s, .026, .012), (.046 * s, .016, .012)], .0085, "band", up=(0, 0, 1), lift=.003, per=2)
        m.poly([(-.010, .004, .0135), (.010, .004, .0135), (0, -.009, .0135)], [(0, 2, 1)], "band", away=(0, 0, -1))
        m.ribbon([(-.030, -.012, .012), (-.015, -.024, .012), (0, -.013, .012), (.015, -.024, .012), (.030, -.012, .012)], .0060, "band", up=(0, 0, 1), lift=.003, per=2)
    for k, (x, z, q) in enumerate(((-.33, .02, .96), (.02, .06, 1.0), (.35, -.03, .94))):
        with m.put((x, .372, z), turn=(0, 40 * k + 8, 0), scale=q):
            _churn(m, plain=True)
    m.wonky(.006)
    m.solid_box((0, .19, 0), (1.22, .38, .66))
    m.solid_box((0, .75, .15), (1.10, .80, .36))
    m.marks["radius"] = [.75]
    return m


def trough(feed=False):
    """A trough hewn from half a log, on two crosses. With water, or with hay and carrots."""
    paints = {"wood": WOOD, "wood2": WOOD2, "end": PALE, "in": WOOD3, "moss": MOSS}
    paints.update({"hay": HAY, "hay2": HAY2, "carrot": CARROT} if feed else {"water": WATER, "shine": ("e4f6f0", "aed8d6"), "leaf": YELLOW})
    m = Prop("trough" + ("_feed" if feed else ""), paints)
    rng = m.rng
    L, R, y0 = .62, .205, .345
    n = 9
    angles = np.linspace(-np.pi, 0, n)
    ring = lambda x, r, q=1.0: [np.array([x, y0 + np.sin(a) * r * q + (.0 if 0 < i < n - 1 else .0), np.cos(a) * r]) for i, a in enumerate(angles)]
    lump = 1 + rng.uniform(-.05, .05, n)
    outer = [[np.array([p[0], y0 + (p[1] - y0) * l, p[2] * l]) for p, l in zip(ring(x, R * q), lump)] for x, q in ((-L, .95), (-L * .33, 1.02), (L * .33, 1.0), (L, .96))]
    pts, faces, paint = [p for r in outer for p in r], [], []
    for i in range(3):
        for j in range(n - 1):
            a = i * n + j
            faces.append((a, a + 1, a + 1 + n, a + n))
            paint.append("wood" if (i * 2 + j) % 5 else "wood2")
    m.poly(pts, faces, paint, 50, away=(0, y0, 0))
    # the ends, sawn off, and the hollow
    r = .160
    level = .075 if not feed else .06
    for s, row in ((-1, outer[0]), (1, outer[3])):
        m.poly(row, [tuple(range(n))], "end", away=(0, y0, 0))
        m.ribbon([(s * (L + .0005), y0 + np.sin(a) * R * .55, np.cos(a) * R * .55) for a in np.linspace(-np.pi * .93, -.07 * np.pi, 7)], .008, "wood", up=(s, 0, 0), lift=.003)
    x1 = L - .062
    rim = [(-L, -R * .95), (-L * .33, -R * 1.02), (L * .33, -R), (L, -R * .96), (L, R * .96), (L * .33, R), (-L * .33, R * 1.02), (-L, R * .95)]
    ins = [(-x1, -r), (-L * .33, -r * 1.03), (L * .33, -r), (x1, -r), (x1, r), (L * .33, r), (-L * .33, r * 1.03), (-x1, r)]
    m.poly([(x, y0, z) for x, z in rim + ins], [(i, (i + 1) % 8, (i + 1) % 8 + 8, i + 8) for i in range(8)], "end", away=(0, 0, 0))
    wall = [(x, y0, z) for x, z in ins] + [(x * .98, y0 - level - .02, z * .86) for x, z in ins]
    m.poly(wall, [(i, (i + 1) % 8, (i + 1) % 8 + 8, i + 8) for i in range(8)], "in", 30, away=None)
    e = m.extra[-1]
    if float(np.sum((e[0][:, 2] * e[1][:, 2]))) > 0:     # (one looks at it from inside)
        e[1], e[2] = -e[1], e[2][:, ::-1]
    if feed:
        def fill(u, v):
            x, z = (u - .5) * 2 * x1, (v - .5) * 2 * r * .99
            q = (np.sin(np.pi * u) * np.sin(np.pi * v)) ** .5
            return (x, y0 - .045 + .115 * q + .016 * np.sin(x * 21 + z * 13), z)
        m.sheet(fill, 9, 4, lambda i, j: "hay2" if (i * 3 + j * 5) % 7 == 0 else "hay", under=False, rim=False, crease=40, away=(0, -5, 0))
        straws(m, 44, lambda k: ((rng.uniform(-.52, .52), y0 + rng.uniform(.0, .06), rng.uniform(-.13, .13)), (rng.normal(), rng.uniform(.05, .9), rng.normal())), .15, ["hay", "hay2"], wide=.0065)
        for x, z, a in ((-.20, -.04, 30), (-.08, .05, -50), (.24, -.05, 100)):
            with m.put((x, y0 + .082, z), turn=(0, a, 0)):
                m.lathe([(0, .0), (.024, .004), (.026, .030), (.014, .120), (0, .150)], "carrot", turn=(84, 0, 0), sides=7, crease=70)
                for k in range(3):
                    m.leaf((0, .004, 0), (.045 * (k - 1), .030 - .010 * abs(k - 1), -.105), .030, "moss", up=(0, 1, 0), bow=.1)
    else:
        m.poly([(x * .985, y0 - level + .025, z * .93) for x, z in ins], [tuple(range(8))], "water", away=(0, 0, 0))
        y = y0 - level + .025
        for x, z, far, a0 in ((-.24, -.02, .11, .4), (.20, .03, .09, 2.6), (.42, -.02, .07, 4.4)):
            m.ribbon([(x + np.sin(a0 + t) * far, y, z + np.cos(a0 + t) * far * .7) for t in np.linspace(0, 1.7, 6)], .0085, "shine", lift=.0025)
        m.leaf((-.03, y + .003, .02), (.055, y + .003, -.03), .05, "leaf", bow=.10)
    for x in (-.40, .40):
        for s in (-1, 1):
            m.beam([(x, .0, .215 * s), (x + .012 * s, .245, -.100 * s)], .060, .046, "wood2", across=(1, 0, 0), edge=0, plain=True)
    for x, z in ((-.48, -.20), (.30, .205)):
        m.pebble((x, y0 - .035, z), (.060, .045, .014), "moss", sides=7)
    m.wonky(.006)
    m.solid_box((0, .18, 0), (1.24, .36, .40))
    m.marks["radius"] = [.68]
    m.marks["top"] = [0, y0, 0]
    return m


def coop_ladder():
    """The hens' stair: a plank with rungs. Its foot is in front, and it leads up along +Z to a sill 0.55 high, 0.96 behind its foot."""
    m = Prop("coop_ladder", {"wood": WOOD2, "wood2": HONEY, "end": PALE, "straw": STRAW, "white": WHITE})
    a, b = np.array([0, .012, -.50]), np.array([0, .560, .48])
    m.beam([a, (a + b) / 2 - (0, .012, 0), b], .215, .030, "wood", across=(1, 0, 0), edge=.006, end="end", per=2)
    way = unit(b - a)
    up = np.cross(way, (1, 0, 0)) * -1
    up = up if up[1] > 0 else -up
    for k in range(7):
        t = .09 + k * .135
        p = a + (b - a) * t - (0, .012 * np.sin(np.pi * t), 0) + up * .024
        m.beam([p - (.108, 0, 0), p + (.108 + m.rng.uniform(-.008, .008), 0, 0)], .026, .022, "wood2", across=way, edge=.005, plain=True)
    for s in (-1, 1):
        m.beam([(.080 * s, .0, .36), (.080 * s, .47, .36)], .036, .034, "wood2", across=(1, 0, 0), edge=0, plain=True)
    straws(m, 12, lambda k: (a + (b - a) * m.rng.uniform(.05, .95) + up * .034 + (m.rng.uniform(-.09, .09), 0, 0), (m.rng.normal(), .1, m.rng.normal())), .085, ["straw"], wide=.0045)
    # a feather that somebody has lost
    with m.put(a + (b - a) * .42 + up * .040 + np.array([.035, 0, 0]), turn=(-28, 35, 0)):
        m.leaf((0, 0, .045), (0, .012, -.045), .034, "white", bow=.12)
    m.wonky(.004)
    m.solid_box((0, .24, .22), (.22, .50, .52))
    m.marks["radius"] = [.55]
    return m


# ---- the cat's own house, and the washing

def cat_house():
    """A small house for a cat that likes to be left alone: its door has ears, and there is a cushion inside. The mark "inside" is on the cushion."""
    m = Prop("cat_house", {"wall": FALU, "white": WHITE, "roof": ("5f6b62", "424c46"), "roof2": ("6f7b70", "4f5a52"), "dark": ("4b2f26", "33201b"), "cushion": YELLOW, "wood": WOOD2, "blue": DENIM})
    W, D, H, P = .78, .82, .46, .34        # wide, deep, walls high, the gable over them
    y = .070
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.pebble((.33 * sx, .035, .35 * sz), (.075, .045, .070), "roof2", sides=7)
    m.board((0, y - .012, 0), (W + .02, .030, D + .02), "wood", edge=.005, plain=True)
    front = [(-W / 2, y), (W / 2, y), (W / 2, y + H), (0, y + H + P), (-W / 2, y + H)]
    door = [(-.150, y + .045), (.150, y + .045), (.165, y + .20), (.150, y + .335), (.142, y + .435), (.078, y + .372), (-.078, y + .372), (-.142, y + .435), (-.150, y + .335), (-.165, y + .20)]
    m.cut(front, .026, "wall", at=(0, 0, -D / 2 + .013), edge=.004, holes=[door], rim="white")
    m.cut(front, .026, "wall", at=(0, 0, D / 2 - .013), edge=.004)
    for s in (-1, 1):
        m.board(((W / 2 - .013) * s, y + H / 2, 0), (.026, H, D - .05), "wall", edge=0)
        for z in (-1, 1):
            m.beam([((W / 2 - .022) * s, y, (D / 2 + .004) * z), ((W / 2 - .022) * s, y + H, (D / 2 + .004) * z)], .060, .014, "white", across=(1, 0, 0), edge=0, plain=True)
            m.beam([((W / 2 + .003) * s, y, (D / 2 - .028) * z), ((W / 2 + .003) * s, y + H - .02, (D / 2 - .028) * z)], .060, .014, "white", across=(0, 0, 1), edge=0, plain=True)
        # the boards of the walls: dark lines between them
        for z in (-.24, -.12, 0, .12, .24):
            m.ribbon([((W / 2 + .0005) * s, y + .01, z), ((W / 2 + .0005) * s, y + H - .02, z)], .007, "dark", up=(s, 0, 0), pointed=False)
    for x in (-.27, -.18, .18, .27):
        top_ = y + H + P * (1 - abs(x) / (W / 2)) - .02
        for z, low in ((-1, y + .01), (1, y + .01)):
            m.ribbon([(x, low, (D / 2 + .0005) * z), (x, top_, (D / 2 + .0005) * z)], .007, "dark", up=(0, 0, z), pointed=False)
    # what one sees through the door
    m.board((0, y + .012, 0), (W - .06, .012, D - .06), "dark", edge=0)
    m.poly([(-.35, y, .37), (.35, y, .37), (.35, y + H, .37), (-.35, y + H, .37)], [(0, 1, 2, 3)], "dark", away=(0, y + .2, .6))
    m.cushion((.46, .44), .085, "cushion", at=(0, y + .020, -.02), many=5, under=False)
    # the roof: shingles, a ridge, white boards along the gables with a scalloped edge
    m.gable(D + .22, W + .24, y + H - .10, y + H + P + .035, 4, 6, ["roof", "roof2", "roof", "roof2", "roof"], thick=.024, axis="z")
    for s in (-1, 1):
        m.poly([((W / 2 + .115) * s, y + H - .108, -(D / 2 + .10)), ((W / 2 + .115) * s, y + H - .108, D / 2 + .10), (0, y + H + P + .022, D / 2 + .10), (0, y + H + P + .022, -(D / 2 + .10))], [(0, 1, 2, 3)], "wood", away=(0, 3, 0))
        for z in (-1, 1):
            m.beam([((W / 2 + .122) * s, y + H - .112, (D / 2 + .112) * z), (0, y + H + P + .034, (D / 2 + .112) * z)], .060, .020, "white", across=(0, 1, 0), edge=.004, plain=True)
    m.beam([(0, y + H + P + .052, -(D / 2 + .13)), (0, y + H + P + .052, D / 2 + .13)], .070, .026, "white", across=(1, 0, 0), edge=.006, plain=True)
    # a fish over the door, a bowl in front of it
    fish = smooth([(-.105, 0), (-.060, .036), (.0, .044), (.052, .020), (.098, .046), (.088, 0), (.098, -.046), (.052, -.020), (.0, -.044), (-.060, -.036)], 1)
    with m.put((0, y + H + .110, -D / 2 - .008), turn=(0, 180, 0)):
        m.cut(fish[::-1], .018, "blue", edge=.004, back="flat")
        m.spot((-.066, .010, .009), .014, .014, "white", up=(0, 0, 1), sides=6, lift=.002)
    with m.put((.235, 0, -D / 2 - .200)):
        m.lathe([(.080, 0), (.090, .008), (.078, .050), (.070, .050), (.060, .030), (0, .028)], lambda b, i: ("blue", "blue", "white", "white", "white")[b], sides=12, crease=36, closed=False)
    m.wonky(.006)
    m.solid_box((0, .38, 0), (W + .02, .76, D + .02))
    m.marks["radius"] = [.62]
    m.marks["inside"] = [0, y + .10, -.02]
    return m


def line_post():
    """One end of a clothes line: a T with two hooks, for Props.washing() 1.42 m up."""
    m = Prop("line_post", {"wood": WHITE, "wood2": WOOD2, "iron": IRON, "red": RED})
    m.beam([(0, -.05, 0), (0, 1.52, 0)], .056, .056, "wood", across=(1, 0, 0), edge=.008, plain=True)
    m.beam([(0, 1.43, -.27), (0, 1.43, .27)], .052, .040, "wood", across=(0, 1, 0), edge=.007)
    for s in (-1, 1):
        m.beam([(0, 1.20, 0), (0, 1.42, .19 * s)], .036, .030, "wood", across=(1, 0, 0), edge=0, plain=True)
        m.lathe([(.011, 0), (.011, .020), (0, .022)], "iron", at=(0, 1.450, .22 * s), sides=6, closed=False)
    m.lathe([(.040, 1.515), (.044, 1.530), (.022, 1.545), (.030, 1.572), (0, 1.592)], "red", sides=8, crease=44, closed=False)
    m.lathe([(.120, -.01), (.090, .030), (.038, .045)], "wood2", sides=8, closed=False)
    m.solid_post((0, 0, 0), .05, 1.5)
    m.marks["radius"] = [.2]
    m.marks["tall"] = [1]
    return m


def wash_basket():
    """A basket full of wet washing, with the bag of pegs hanging over its side."""
    m = Prop("wash_basket", {"wicker": ("cf9f62", "a07342"), "wicker2": ("b98a50", "8a5f36"), "white": WHITE, "red": RED, "blue": DENIM, "yellow": YELLOW, "wood": HONEY})
    prof = [(.150, .0), (.168, .035), (.182, .070), (.192, .105), (.200, .140), (.206, .172)]
    m.wicker(prof, "wicker", "wicker2", sides=20, bump=.005, flat=.76)
    ring = [(np.sin(a) * .208, .178, np.cos(a) * .208 * .76) for a in np.linspace(0, 2 * np.pi, 19)]
    m.cord(ring, .0135, "wicker2", sides=5, per=1, ends=False)
    for s in (-1, 1):
        m.cord([(.205 * s, .170, -.055), (.240 * s, .215, -.030), (.240 * s, .215, .030), (.205 * s, .170, .055)], .0105, "wicker", sides=5, per=2)
    rng = m.rng
    # crumpled cloths, each a soft heap of folds
    for x, z, w, h, paint, a in ((-.060, .030, .135, .075, "white", .3), (.075, -.035, .115, .070, "red", 1.4), (.070, .070, .100, .055, "blue", 2.2), (-.085, -.070, .095, .060, "yellow", 4.0)):
        m.lathe([(w, 0), (w * .92, h * .55), (w * .50, h * .98), (0, h * .86)], paint, at=(x, .150, z), sides=11, folds=4, deep=[.05, .16, .22, 0], phase=a, crease=34, flat=.80, closed=False)
    m.thin([(.105, .205, -.105), (.030, .205, -.120), (.020, .178, -.172), (.110, .178, -.168), (.028, .095, -.176), (.098, .090, -.172)], [(0, 1, 2, 3), (3, 2, 4, 5)], "red", up=(0, .3, -1))
    for k in range(3):
        m.cord([(-.060 - .024 * k, .215, -.110 - .010 * k), (-.064 - .024 * k, .180, -.166)], .0058, "wood", sides=4, per=1)
    m.wonky(.004)
    m.solid_post((0, 0, 0), .18, .22)
    m.marks["radius"] = [.26]
    return m


MODELS = {
    "prop_hay_bale": hay_bale,
    "prop_hay_bales": hay_bales,
    "prop_hay_bale_round": hay_bale_round,
    "prop_haystack": haystack,
    "prop_hay_pole": hay_pole,
    "prop_scarecrow": scarecrow,
    "prop_scarecrow_bare": lambda: scarecrow(False),
    "prop_milk_churn": milk_churn,
    "prop_milk_stand": milk_stand,
    "prop_trough": trough,
    "prop_trough_feed": lambda: trough(True),
    "prop_coop_ladder": coop_ladder,
    "prop_cat_house": cat_house,
    "prop_line_post": line_post,
    "prop_wash_basket": wash_basket,
}
