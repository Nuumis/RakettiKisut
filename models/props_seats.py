"""Things to sit on and to eat at: benches, tables, chairs, blankets, baskets, dishes."""
import numpy as np

from prop_kit import (BRASS, COFFEE, CRUST, DARK, DENIM, GINGER, HONEY, IRON, LEAF, LEMON, MOSS, PALE, PINK, PLUM, Prop, RED, ROCK, ROCK2, ROPE, ROSE,
                      STRAW, TURF, WHITE, WICKER, WICKER2, WILLOW, WOOD, WOOD2, WOOD3, YELLOW, curve, ellipse, heart, smooth, unit)


def bench():
    """A park bench: slats between two iron sides that curl like cats' tails."""
    m = Prop("bench", {"wood": WOOD2, "wood2": WOOD, "wood3": HONEY, "ink": WOOD3, "end": PALE, "iron": TURF, "brass": BRASS})
    # The seat: four slats that dip in the middle, over a gentle hollow.
    for i, (z, y) in enumerate(((-.150, .288), (-.055, .283), (.040, .285), (.132, .296))):
        long = 1.50 + m.rng.uniform(-.02, .02)
        m.beam([(-long / 2, y, z), (0, y - .006, z), (long / 2, y, z)], .083, .026, ("wood", "wood3", "wood2", "wood")[i], across=(0, [.10, .02, -.02, -.14][i], 1), edge=.008,
               end="end", grain=2, ink="ink", plain=True)
    # The back: three slats that lean and are shorter toward the top.
    for i, (y, z, w) in enumerate(((.400, .183, .066), (.482, .205, .066), (.572, .231, .088))):
        long = (1.48, 1.44, 1.40)[i]
        m.beam([(-long / 2, y, z), (0, y + (.0, .004, .020)[i], z + .004), (long / 2, y, z)], w, .024, ("wood2", "wood", "wood3")[i], across=(0, 1, .27), edge=.008,
               end="end", per=0 if i < 2 else 2, grain=1, ink="ink", plain=True)
    # The sides: a front leg that goes up into an arm, with a curl at both ends, and a back leg that goes up into the back.
    for s in (-1, 1):
        x = .60 * s
        flat = dict(across=(1, 0, 0), edge=0, per=2)
        m.beam([(x, .010, -.235), (x, .035, -.200), (x, .15, -.186), (x, .27, -.200), (x, .378, -.228), (x, .432, -.205), (x, .438, -.09), (x, .438, .07), (x, .470, .186)],
               [.042, .036, .036, .036, .040, .044, .046, .040, .034], [.022, .020, .018, .018, .018, .018, .018, .018, .016], "iron", **flat)
        # (the curl under the end of the arm: a cat's tail)
        m.beam([(x, .378, -.228), (x, .335, -.262), (x, .345, -.298), (x, .378, -.292), (x, .376, -.266)], [.034, .032, .030, .026, .018], [.016, .015, .014, .012, .010], "iron", **flat)
        m.beam([(x, .010, .275), (x, .05, .235), (x, .16, .185), (x, .27, .165), (x, .44, .203), (x, .60, .252), (x, .662, .300), (x, .640, .335), (x, .610, .318)],
               [.042, .036, .036, .038, .034, .032, .030, .026, .018], [.022, .019, .018, .018, .016, .015, .014, .012, .010], "iron", **flat)
        m.beam([(x, .258, -.195), (x, .264, .165)], .040, .016, "iron", across=(1, 0, 0), edge=0)
        # A brace between the legs, bowed up.
        m.beam([(x, .10, -.188), (x, .16, -.06), (x, .11, .205)], .026, .013, "iron", **flat)
        for z in (-.235, .275):
            m.lathe([(0, 0), (.032, 0), (.022, .016), (0, .018)], "iron", at=(x, 0, z), sides=7)
        for z, y in ((-.150, .302), (.132, .311)):
            m.dome((x, y - .001, z), .010, .006, "brass", sides=6, rows=1)
        m.dome((x, .572 - .003, .231 - .014), .010, .006, "brass", sides=6, rows=1, turn=(-75, 0, 0))
    m.wonky(.004)
    for x in (-.44, 0, .44):
        m.seat((x, .300, -.02))
    m.solid_box((0, .15, 0), (1.5, .34, .40))
    m.solid_box((0, .45, .21), (1.45, .40, .10))
    m.marks["radius"] = [.85]
    return m


def _cat_board(ears=.43, wide=1.0):
    """The outline of a sitting cat seen from the front, for boards."""
    body = smooth([(.185, -.02), (.205, .07), (.190, .145), (.140, .195), (.122, .215), (.142, .250), (.152, .295), (.150, .345)], 2, closed=False)
    half = [tuple(p) for p in body] + [(.140, ears), (.120, ears - .004), (.066, .372), (.030, .379)]
    return np.array([(x * wide, y) for x, y in half] + [(-x * wide, y) for x, y in half[::-1]])


def bench_cat():
    """A painted bench for three: its back is three cats who sit side by side."""
    m = Prop("bench_cat", {"wood": HONEY, "wood2": WOOD2, "red": RED, "ginger": GINGER, "cream": WHITE, "dark": DARK, "ink": COFFEE, "pink": PINK})
    lean = -9
    cats = ((-.445, "ginger", .437, 1.02, 2.5), (.01, "cream", .405, .96, -1.5), (.455, "dark", .43, 1.03, 1.5))
    for x, fur, ears, wide, roll in cats:
        with m.put((x, .285, .175), turn=(lean, 0, roll)):
            m.cut(_cat_board(ears, wide), .040, fur, edge=.008, crease=34, back="flat")
            front = (0, 0, -1)
            face = lambda px, py: (px, py, -.020)
            line = "cream" if fur == "dark" else "ink"
            for s in (-1, 1):
                if fur == "cream" and s > 0:
                    m.spot(face(.058, .298), .026, .036, "ink", front, sides=9)            # it peeps with one eye
                    m.spot(face(.052, .307), .009, .010, "cream", front, sides=6, lift=.0026)
                else:
                    m.ribbon([face(.034 * s, .292), face(.045 * s, .303), face(.060 * s, .306), face(.075 * s, .302), face(.086 * s, .290)], .0085, line, front)
                m.ribbon([face(.085 * s, .262), face(.118 * s, .268), face(.150 * s, .266)], .0045, line, front)
                m.ribbon([face(.086 * s, .248), face(.118 * s, .244), face(.148 * s, .234)], .0045, line, front)
                m.ribbon([face(0, .252), face(.012 * s, .242), face(.026 * s, .243), face(.034 * s, .251)], .0060, line, front)
                m.poly([(.093 * s, .366, -.0215), (.131 * s, ears - .024, -.0215), (.139 * s, .372, -.0215)], [(0, 1, 2) if s < 0 else (2, 1, 0)], "pink")
            m.poly([(-.013, .270, -.0215), (.013, .270, -.0215), (0, .255, -.0215)], [(0, 1, 2)], "pink")
            if fur == "ginger":
                # A tabby has stripes on its forehead and its sides.
                for px in (-.026, 0, .026):
                    m.ribbon([face(px, .362 - abs(px) * .3), face(px * .9, .340), face(px * .7, .322)], .010, "wood2", front)
                for s in (-1, 1):
                    m.ribbon([face(.196 * s, .095), face(.160 * s, .100), face(.130 * s, .092)], .013, "wood2", front)
                    m.ribbon([face(.188 * s, .140), face(.158 * s, .140), face(.134 * s, .130)], .012, "wood2", front)
            if fur == "dark":
                m.spot(face(0, .10), .150, .130, "cream", front, sides=12)
            # On the back side its tail hangs down.
            side = 1 if x <= 0 else -1
            m.beam([(.02 * side, .03, .028), (.07 * side, -.03, .032), (.075 * side, -.11, .030), (.03 * side, -.155, .030), (-.025 * side, -.135, .030)],
                   [.030, .034, .036, .034, .022], [.022, .022, .020, .020, .018], fur, across=(0, 0, 1), edge=.006, per=2, plain=True)
    for i, (z, w) in enumerate(((-.145, .118), (-.020, .118), (.102, .112))):
        m.beam([(-.725, .285, z), (0, .281, z), (.725, .285, z)], w, .034, ("wood", "wood2", "wood")[i], across=(0, (.05, 0, -.05)[i], 1), edge=.010, grain=2, ink="wood2" if i != 1 else "wood")
    # The sides: a board with two feet and a rolled arm.
    side = smooth([(-.245, .0), (-.175, .0), (-.140, .085), (-.02, .125), (.10, .085), (.135, .0), (.205, .0), (.200, .16), (.215, .33), (.190, .445), (.10, .462),
                   (-.10, .448), (-.215, .462), (-.262, .425), (-.240, .375), (-.200, .345), (-.215, .20)], 2)
    for s in (-1, 1):
        m.cut(side, .046, "red", at=(.735 * s, 0, 0), turn=(0, 90 * s, 0), edge=.010, crease=40, holes=[heart(.095, at=(.0, .335))[::-1]], back="flat")
    m.board((0, .19, .02), (1.42, .05, .035), "red", edge=.006)
    m.wonky(.004)
    for x in (-.445, .01, .455):
        m.seat((x, .303, -.035))
    m.solid_box((0, .16, -.02), (1.52, .34, .44))
    m.solid_box((0, .46, .20), (1.35, .44, .10))
    m.marks["radius"] = [.86]
    return m


def _snail(m, at, turn, shell, body, scale=1.0):
    with m.put(at, turn, scale):
        m.cord([(0, .010, .050), (0, .008, .015), (0, .010, -.025), (0, .028, -.040)], [.003, .010, .011, .009], body, sides=5, per=2)
        m.bead((0, .034, .010), (.017, .027, .027), shell, sides=8)
        m.cord([(-.010, .034, .010), (-.019, .034, .010)], [.012, .004], body, sides=5, per=1)
        for s in (-1, 1):
            m.cord([(.004 * s, .034, -.042), (.010 * s, .053, -.050)], [.0022, .0022], body, sides=3, per=1)


def bench_log():
    """Half a log on two short ones, with moss, a mushroom and a snail."""
    m = Prop("bench_log", {"bark": WOOD3, "bark2": DARK, "end": PALE, "ring": WOOD2, "top": HONEY, "moss": MOSS, "red": RED, "white": WHITE})
    m.log((-.76, .300, .0), (.76, .300, .0), .185, "bark", "bark2", "end", "ring", thin=.175, sides=11, seg=5, flat=.0, top="top", rough=.045)
    for i, x in enumerate((-.47, .48)):
        m.log((x - .02, .085, -.235), (x + .02, .085, .235), .092, "bark2", "bark", "end", "ring", sides=9, seg=1, rough=.06)
    # Lines in the split wood, and a knot.
    for z, a, b in ((-.105, -.60, -.10), (-.04, .02, .62), (.045, -.66, -.18), (.10, -.02, .50), (.0, -.30, .16)):
        m.ribbon([(a, .3005, z), ((a + b) / 2, .3005, z + .010), (b, .3005, z)], .009, "ring")
    m.spot((.33, .3008, .070), .060, .034, "ring", sides=9)
    m.spot((.33, .3016, .070), .030, .017, "bark", sides=7)
    # Moss has crept over its edges: soft cushions, large and small. (along the log, over its edge, how large)
    for side, x0, lumps in ((-1, -.60, ((0, -.036, .060), (.075, -.018, .050), (-.080, -.010, .054), (.030, .026, .052), (-.045, .034, .050), (.100, .022, .034), (-.010, .072, .036), (.150, -.010, .026), (-.145, .006, .024))),
                            (1, -.28, ((0, -.030, .054), (.075, -.008, .044), (-.066, -.004, .040), (.016, .028, .046), (-.050, .030, .032), (.122, -.004, .022))),
                            (-1, .55, ((0, -.022, .050), (.066, -.008, .038), (-.062, .004, .040), (.008, .028, .042), (-.110, -.004, .022))),
                            (1, .58, ((0, -.034, .058), (-.076, -.012, .046), (.068, .006, .044), (-.010, .032, .048)))):
        for dx, over, r in lumps:
            if over < 0:
                m.dome((x0 + dx, .297, side * (.182 + over)), r, r * .36, "moss", sides=8, rows=2)
            else:
                a = over / .185
                m.dome((x0 + dx, .300 - np.sin(a) * .178, side * np.cos(a) * .178), r, r * .42, "moss", sides=8, rows=2, turn=(side * (90 + np.degrees(a)), 0, 0))
    for x, z, h, r in ((-.665, -.205, .115, .044), (-.590, -.225, .080, .032), (-.725, -.215, .060, .025)):
        m.cord([(x, .162, -.105), (x, .165 + h * .35, z - .008), (x, .155 + h, z - .010)], [.013, .011, .0085], "white", sides=6, per=2)
        m.lathe([(0, .012), (r * .7, .004), (r, .004), (r * .85, r * .45), (r * .45, r * .78), (0, r * .86)], "red", at=(x, .155 + h - .004, z - .010), sides=11, crease=70)
        for a in (.3, 2.2, 4.0, 5.2):
            m.dome((x + np.cos(a) * r * .55, .155 + h + r * .57, z - .010 + np.sin(a) * r * .55), r * .18, r * .10, "white", sides=5, rows=1)
    _snail(m, (.60, .302, -.10), (0, 60, 0), "red", "white", .9)
    for x in (-.40, .02, .44):
        m.seat((x, .303, -.03))
    m.solid_box((0, .15, 0), (1.5, .32, .38))
    m.marks["radius"] = [.82]
    return m


def _picnic_table(name, cloth):
    m = Prop(name, {"wood": WOOD2, "wood2": WOOD, "wood3": HONEY, "end": PALE, "ink": WOOD3, **({"red": RED, "pink": ROSE, "white": WHITE} if cloth else {"red": RED})})
    three = ("wood", "wood3", "wood2", "wood", "wood3")
    for i in range(5):
        z = (i - 2) * .147
        long = 1.52 + m.rng.uniform(-.025, .025)
        m.beam([(-long / 2, .505, z), (0, .501, z), (long / 2, .505, z)], .136, .032, three[i], edge=.009, end="end", grain=0 if cloth else 3, ink="ink", plain=True)
    for s in (-1, 1):
        for k in range(2):
            z = (.555 + k * .125) * s
            long = 1.50 + m.rng.uniform(-.025, .025)
            m.beam([(-long / 2, .285, z), (0, .280, z), (long / 2, .285, z)], .116, .030, three[(k + (s > 0) * 2) % 5], edge=.009, end="end", grain=2, ink="ink", plain=True)
    for s in (-1, 1):
        x = .53 * s
        m.board((x, .245, 0), (.045, .080, 1.40), "wood2", edge=.008, end="end")
        m.board((x, .462, 0), (.045, .060, .64), "wood2", edge=.008, end="end")
        for k in (-1, 1):
            m.beam([(x - .044 * s, .488, .20 * k), (x - .044 * s, .0, .565 * k)], .085, .042, "wood", across=(0, .55 * k, 1), edge=.009, end="end", plain=True)
            m.dome((x - .066 * s, .245, .382 * k), .014, .008, "ink", sides=6, rows=1, turn=(0, 0, 90 * s))
        m.beam([(x - .03 * s, .262, 0), (x - .35 * s, .485, 0)], .060, .034, "wood2", across=(0, 0, 1), edge=0)
    if not cloth:
        # A heart that somebody has carved.
        h = heart(.075, at=(.36, .14))
        m.poly([(x, .5225, y) for x, y in h], [t[::-1] for t in _tri(h)], "ink")
        h = heart(.052, at=(.36, .141))
        m.poly([(x, .5238, y) for x, y in h], [t[::-1] for t in _tri(h)], "end")
    m.wonky(.004)
    if cloth:
        _table_cloth(m, 1.20, .90, .528)
    for s in (-1, 1):
        for x in (-.46, 0, .46):
            m.seat((x, .300, .615 * s), 0 if s > 0 else 180)
    m.solid_box((0, .26, 0), (1.5, .53, .74))
    for s in (-1, 1):
        m.solid_box((0, .15, .617 * s), (1.5, .30, .25))
    m.marks["radius"] = [1.0]
    m.marks["top"] = [0, .522 if not cloth else .531, 0]
    return m


def _tri(p):
    from prop_kit import _area, triangles
    p = np.asarray(p, float)
    if _area(p) < 0:
        n = len(p)
        return [tuple(n - 1 - i for i in t) for t in triangles(p[::-1])]
    return triangles(p)


def _table_cloth(m, w, d, y, cell=.10, drop=.13):
    """A checked cloth over a table: flat on top, falling over the edges in soft folds."""
    nu, nv = int(round((w + 2 * drop) / cell)), int(round((d + 2 * drop) / cell))
    tw, td = w, .75

    def fn(u, v):
        x, z = (u - .5) * (w + 2 * drop), (.5 - v) * (d + 2 * drop)
        ox, oz = max(abs(x) - w / 2, 0), max(abs(z) - .372, 0)
        px = np.sign(x) * (min(abs(x), w / 2))
        pz = np.sign(z) * (min(abs(z), .372) + min(oz, .012))
        if oz > .012:
            q = oz - .012
            pz += np.sign(z) * (.014 + .028 * (q / (drop + .07)) * (1 + np.sin(x * 31)) * .5)
            return (px + np.sign(x) * ox, y - q, pz)
        return (px + np.sign(x) * ox, y + .003 * np.sin(x * 9) * np.cos(z * 7), pz)

    def check(i, j):
        return ("white", "pink", "red")[i % 2 + j % 2]
    edge = lambda i, j: abs((i + .5) / nu - .5) * (w + 2 * drop) > w / 2 - cell or abs(.5 - (j + .5) / nv) * (d + 2 * drop) > .372 - cell
    m.sheet(fn, nu, nv, check, thick=.004, under=lambda i, j: check(i, j) if edge(i, j) else None)


def cafe_table():
    m = Prop("cafe_table", {"iron": TURF, "cream": WHITE, "red": RED, "wood": HONEY, "brass": BRASS})
    _cafe_foot(m)
    m.lathe([(0, .492), (.300, .492), (.338, .497, "brass"), (.345, .507, "brass"), (.338, .519, "cream"), (.312, .521, "ring"), (.262, .521, "cream"), (.120, .521, "red"), (.096, .521, "cream"), (0, .521)][::1],
            paint=lambda band, i: ("wood", "wood", "brass", "brass", "cream", ("red", "cream")[i % 2], "cream", "red", "cream")[band], sides=24, crease=30)
    m.wonky(.003)
    m.solid_post((0, 0, 0), .33, .54)
    m.marks["radius"] = [.4]
    m.marks["top"] = [0, .521, 0]
    return m


def _cafe_foot(m):
    m.lathe([(.017, .03), (.020, .10), (.032, .125), (.032, .145), (.018, .165), (.017, .40), (.030, .420), (.030, .436), (.018, .450), (.05, .485), (.05, .494)], "iron", sides=9, crease=50, closed=False)
    for i in range(3):
        with m.put(turn=(0, 120 * i + 30, 0)):
            m.beam([(0, .135, -.010), (0, .165, -.075), (0, .105, -.150), (0, .035, -.205), (0, .012, -.262), (0, .034, -.292), (0, .054, -.270)], [.030, .030, .028, .028, .032, .026, .018], [.018, .018, .016, .016, .016, .014, .010], "iron", across=(1, 0, 0), edge=0, per=2)


def cafe_table_cloth():
    """The same table under a round cloth that hangs in folds."""
    m = Prop("cafe_table_cloth", {"iron": TURF, "cream": WHITE, "red": RED, "rose": ROSE, "lace": LEMON})
    _cafe_foot(m)
    n = 40

    def paint(band, i):
        return ("lace", "red", "cream", "cream", "cream", "red", "cream")[band]
    m.lathe([(.392, .330), (.384, .350), (.374, .376), (.360, .440), (.349, .500), (.330, .524), (.215, .5265), (.185, .5265), (0, .5265)][::1],
            paint=lambda b, i: ("lace", "red", "cream", "cream", "cream", "cream", "red", "cream")[b], sides=n, folds=10, deep=[.075, .068, .060, .040, .010, 0, 0, 0, 0], crease=60, closed=False)
    m.lathe([(0, .494), (.33, .498), (.350, .44), (.382, .335)], "rose", sides=n // 2, folds=10, deep=[0, 0, .04, .07], crease=60, closed=False, inner=True)
    m.solid_post((0, 0, 0), .35, .54)
    m.marks["radius"] = [.45]
    m.marks["top"] = [0, .5265, 0]
    return m


def cafe_chair():
    """An iron chair whose back is the outline of a cat's head, with a heart in it."""
    m = Prop("cafe_chair", {"iron": TURF, "red": RED, "cream": WHITE, "brass": BRASS})
    m.lathe([(0, .262), (.150, .262), (.166, .270), (.166, .280), (.116, .286)], "iron", sides=16, crease=40, closed=False)
    # Its cushion, with a button.
    m.lathe([(.118, .284), (.153, .296), (.150, .312), (.110, .322), (.045, .318), (0, .310)], paint=lambda b, i: ("cream", "red", "red", "red", "red")[b], sides=16, crease=70, closed=False)
    m.dome((0, .309, 0), .012, .008, "cream", sides=6, rows=1)
    for i, a in enumerate((45, 135, 225, 315)):
        r = np.radians(a)
        d = np.array([np.sin(r), 0, np.cos(r)])
        m.cord([d * .115 + (0, .268, 0), d * .135 + (0, .14, 0), d * .185 + (0, .012, 0)], [.0115, .0105, .0105], "iron", sides=5, per=1, ends=False)
        m.dome(tuple(d * .186), .017, .014, "iron", sides=6, rows=1)
    m.hoop((0, .125, 0), .139, .0072, "iron", sides=14, round_=3)
    # The back: up, round the cheeks, over two ears.
    lean = lambda x, y: (x, y, .125 + (y - .28) * .24 - x * x * 1.0)
    half = [(.112, .275), (.122, .36), (.150, .43), (.158, .485), (.150, .540)]
    line = [lean(x, y) for x, y in half] + [lean(.138, .605), lean(.076, .568), lean(0, .573), lean(-.076, .568), lean(-.138, .605)] + [lean(-x, y) for x, y in half[::-1]]
    m.cord(line, .0115, "iron", sides=6, per=1, ends=True)
    with m.put(lean(0, .455), turn=(-13.5, 0, 0)):
        m.cut(heart(.105), .014, "red", edge=.004, back="flat")
    for s in (-1, 1):
        m.cord([lean(.150 * s, .455), lean(.095 * s, .462), lean(.044 * s, .462)], .006, "iron", sides=4, per=2)
    m.wonky(.003)
    m.seat((0, .318, -.02))
    m.solid_post((0, 0, .01), .16, .40)
    m.marks["radius"] = [.22]
    return m


def stool():
    """Three legs and a knitted cover."""
    m = Prop("stool", {"wood": WOOD2, "wood2": WOOD, "red": RED, "cream": WHITE, "turf": WILLOW, "end": PALE})
    for i in range(3):
        a = np.radians(120 * i + 60)
        d = np.array([np.sin(a), 0, np.cos(a)])
        foot, top = d * .175, d * .090 + np.array([0, .262, 0])
        way = top - foot
        m.cord([foot, foot + way * .28, foot + way * .62, top], [.0175, .0225, .027, .020], "wood", sides=7, per=1)
        m.cord([foot + way * .26, foot + way * .33], [.0275, .0275], "wood2", sides=7, per=1)
    m.lathe([(0, .242), (.140, .242), (.160, .254), (.160, .270)], "wood", sides=16, crease=45, closed=False)
    # The cover: rings of thick yarn that hang a little over the edge, with a scalloped hem.
    rings = [(.171, .238, "red"), (.176, .262, "cream"), (.170, .284, "red"), (.142, .300, "turf"), (.110, .305, "red"), (.080, .307, "cream"), (.048, .307, "red"), (0, .306)]
    m.lathe(rings, sides=24, folds=12, deep=[.030, .012, .012, .010, .012, .014, .020, 0], crease=70, closed=False)
    m.lathe([(.158, .262), (.171, .238)], "cream", sides=24, folds=12, deep=[0, .030], crease=70, closed=False, inner=True)
    m.wonky(.003)
    m.seat((0, .305, 0))
    m.solid_post((0, 0, 0), .16, .32)
    m.marks["radius"] = [.2]
    return m


def deck_chair():
    m = Prop("deck_chair", {"wood": HONEY, "wood2": WOOD2, "red": RED, "cream": WHITE, "end": PALE, "brass": BRASS})
    # Two frames that cross: the long one leans back, the short one carries the knees.
    for s in (-1, 1):
        x = .285 * s
        m.beam([(x, .012, -.165), (x, .795, .465)], .034, .030, "wood", across=(1, 0, 0), edge=.007, end="end")
        m.beam([(x - .034 * s, .012, .400), (x - .034 * s, .365, -.395)], .034, .030, "wood2", across=(1, 0, 0), edge=.007, end="end")
        m.lathe([(0, -.030), (.013, -.030), (.013, .030), (0, .030)], "brass", at=(x - .017 * s, .214, -.003), turn=(0, 0, 90), sides=7)
    for y, z, w in ((.785, .457, .62), (.355, -.373, .60), (.075, -.115, .57), (.060, .292, .52)):
        m.lathe([(0, -w / 2), (.015, -w / 2), (.017, 0), (.015, w / 2), (0, w / 2)], "wood" if y > .5 or z < 0 else "wood2", at=(0, y, z), turn=(0, 0, 90), sides=8, crease=50)
    # The canvas: it hangs from the upper bar to the one at the knees.
    line = smooth([(.800, .452), (.620, .345), (.420, .235), (.250, .110), (.185, -.030), (.215, -.180), (.310, -.310), (.370, -.385)], 2, closed=False)
    n = len(line) - 1

    def fn(u, v):
        k = v * n
        i = min(int(k), n - 1)
        y, z = line[i] + (line[i + 1] - line[i]) * (k - i)
        t = np.sin(v * np.pi)
        x = (u - .5) * (.50 - .035 * t)
        return (x, y - .030 * t * (1 - (2 * u - 1) ** 2), z + .010 * t * (1 - (2 * u - 1) ** 2))
    m.sheet(fn, 7, n, lambda i, j: "cream" if i % 2 else "red", thick=.007)
    m.wonky(.003)
    m.seat((0, .185, -.01))
    m.solid_box((0, .20, -.02), (.60, .40, .74))
    m.marks["radius"] = [.55]
    return m


def _straw_hat(m, at, turn, scale=1.0, straw="straw", band="red"):
    with m.put(at, turn, scale):
        m.lathe([(0, .074), (.030, .073), (.058, .062), (.068, .040), (.071, .016, band), (.073, .002, straw), (.100, .000), (.148, -.012), (.150, -.017), (.100, -.007), (.070, -.006)],
                straw, sides=16, folds=5, deep=[0, 0, 0, 0, 0, 0, .02, .05, .05, .02, 0], crease=40, closed=False)
        m.lathe([(.0745, .000), (.0725, .020)], band, sides=16, closed=False)


def hammock():
    """The posts of the hammock; the cloth itself is hammock_net, so that it can swing."""
    m = Prop("hammock", {"bark": WOOD3, "bark2": WOOD, "end": PALE, "ring": WOOD2, "rope": ROPE, "rock": ROCK, "straw": STRAW, "red": RED})
    for s in (-1, 1):
        x = 1.24 * s
        m.log((x, -.03, 0), (x + .05 * s, 1.17 + .03 * s, .0), .056, "bark", "bark2", "end", "ring", thin=.047, sides=9, seg=4, rough=.05)
        for k in range(4):
            m.hoop((x + .042 * s, .955 + k * .020, 0), .053, .0115, "rope", turn=(m.rng.uniform(-5, 5), 0, m.rng.uniform(-5, 5)), sides=10, round_=3)
        m.cord([(x + .02 * s, .985, .055), (x - .03 * s, .93, .075), (x - .02 * s, .87, .070)], [.009, .009, .012], "rope", sides=5, per=2)
        for k in range(5):
            a = k * 1.26 + s
            r = m.rng.uniform(.040, .062)
            m.bead((x + np.cos(a) * .095, r * .45, np.sin(a) * .095), (r, r * .8, r * .9), "rock", turn=(0, m.rng.uniform(0, 90), 0), sides=6)
    _straw_hat(m, (1.297, 1.196, .004), (10, 20, -13), 1.0)
    for s in (-1, 1):
        m.solid_post((1.25 * s, 0, 0), .075, 1.2)
    m.marks["radius"] = [1.45]
    m.marks["net"] = [0, .985, 0]
    return m


def hammock_net():
    """The cloth of the hammock. Its middle is the line between the two knots, round which it swings."""
    m = Prop("hammock_net", {"red": RED, "cream": WHITE, "green": WILLOW, "rope": ROPE, "wood": HONEY, "end": PALE, "pillow": YELLOW, "ink": COFFEE})
    bar, deep = .80, .300

    def fn(u, v):
        x = (2 * u - 1) * bar
        t = 1 - (2 * u - 1) ** 2
        w = 2 * v - 1
        # (deep like a cradle: its edges are drawn up by who lies in it)
        return (x, -.300 - (deep - .065) * t - .180 * t * (1 - w * w) + .006 * np.sin(u * 17 + v * 3), -w * (.315 - .035 * t))
    stripes = ("red", "cream", "green", "cream", "red", "cream", "green", "cream", "red")
    m.sheet(fn, 12, 9, lambda i, j: stripes[j], thick=.008)
    for v in (0, 1):
        m.fringe([fn(u, v) for u in np.linspace(.04, .96, 9)], (0, -.055, 0), "cream", gap=.05, wide=.026)
    for s in (-1, 1):
        x = bar * s
        m.lathe([(0, -.36), (.012, -.358), (.017, -.345), (.015, 0), (.017, .345), (.012, .358), (0, .36)], "wood", at=(x, -.298, 0), turn=(90, 0, 0), sides=8, crease=50)
        for z in (-.31, -.155, 0, .155, .31):
            m.cord([(x, -.292, z), (x + .20 * s, -.150, z * .42), (x + .372 * s, -.012, z * .04)], .0055, "rope", sides=4, per=2, ends=False)
        m.hoop((x + .385 * s, -.004, 0), .022, .006, "wood", turn=(90, 0, 0), sides=9, round_=4)
    # The pillow, with a sleeping face.
    with m.put(fn(.80, .5), turn=(0, 90, 0)):
        with m.put((0, .012, 0), turn=(-26, 0, 0)):
            m.cushion((.36, .24), .085, "pillow", many=5)
            for s in (-1, 1):
                m.ribbon([(.030 * s, .0835, .012), (.048 * s, .0815, .020), (.070 * s, .078, .012)], .008, "ink", up=(0, 1, 0), lift=.002)
    m.seat((-.05, -.560, 0), 90)
    return m


def swing_seat():
    """The frame and the roof of the garden swing; the bench that swings is swing_bench."""
    m = Prop("swing_seat", {"wood": HONEY, "wood2": WOOD2, "end": PALE, "green": TURF, "cream": LEMON, "red": RED, "ink": WOOD3})
    for s in (-1, 1):
        for k in (-1, 1):
            m.beam([(.95 * s, 0, .50 * k), (.89 * s, 1.52, .035 * k)], .060, .046, "wood", across=(0, .3 * k, 1), edge=.010, end="end")
        m.beam([(.935 * s, .36, -.44), (.935 * s, .36, .44)], .050, .034, "wood2", across=(0, 1, 0), edge=.008, end="end")
        # A brace with a curve in it, up to the roof.
        m.beam([(.90 * s, 1.40, 0), (.955 * s, 1.60, 0), (.99 * s, 1.72, 0)], .045, .034, "wood2", across=(0, 0, 1), edge=0, per=2)
        m.beam([(.955 * s, 1.625, -.50), (.955 * s, 1.655, -.25), (.955 * s, 1.742, 0), (.955 * s, 1.655, .25), (.955 * s, 1.625, .50)], .036, .028, "wood2", across=(1, 0, 0), edge=0)
    m.beam([(-1.00, 1.500, 0), (0, 1.490, 0), (1.00, 1.500, 0)], .070, .058, "wood", across=(0, 1, 0), edge=.012, end="end", grain=2, ink="ink")
    m.beam([(-1.05, 1.752, 0), (1.05, 1.752, 0)], .034, .030, "wood2", edge=.006, end="end")
    # The roof: a cloth over the ridge that hangs a little between the rafters, with a hem of round tongues.
    w, d = 1.08, .575
    many = 12

    def fn(u, v):
        x, t = (2 * u - 1) * w, 1 - 2 * v
        sag = .022 * np.cos(x / .955 * np.pi / 2) * (4 * abs(t) * (1 - abs(t)))
        return (x, 1.778 - .150 * abs(t) ** .85 - sag, t * d)
    m.sheet(fn, many, 6, lambda i, j: "green" if i % 2 else "cream", thick=.006, rim=False)
    with m.wind(1.63, .13, .8):
        for k in (-1, 1):
            a, b = np.array([-w, 1.628, d * k]), np.array([w, 1.628, d * k])
            if k > 0:
                a, b = b, a
            colors = ["cream", "green"] if k < 0 else ["green", "cream"]
            m.scallops(a, b, (0, -.125, 0), many, colors, trim="red", out=(0, 0, .02 * k), fine=3)
    for s in (-1, 1):
        # (the gable: a tongue-edged piece under the slope of the roof)
        for k in (-1, 1):
            a, b = np.array(fn((s + 1) / 2, .5)), np.array(fn((s + 1) / 2, .5 - .5 * k))
            m.scallops(a, b, (0, -.10, 0), 3, ["cream"] if s < 0 else ["green"], trim="red", out=(.022 * s, 0, 0))
    # Little ears at the ends of the ridge.
    for s in (-1, 1):
        for k in (-1, 1):
            m.lathe([(0, .055), (.010, .040), (.022, 0), (0, -.004)], "red", at=(1.045 * s, 1.768, .022 * k), turn=(14 * k, 0, 0), sides=7, crease=50)
    m.wonky(.004)
    for s in (-1, 1):
        for k in (-1, 1):
            m.solid_post((.94 * s, 0, .40 * k), .06, 1.0)
        m.solid_box((.93 * s, .55, 0), (.07, 1.0, .72))
    m.marks["radius"] = [1.2]
    m.marks["bench"] = [0, 1.47, 0]
    return m


def swing_bench():
    """What hangs in the garden swing: a bench for two on ropes. Its middle is the beam it hangs from."""
    m = Prop("swing_bench", {"wood": WOOD2, "wood2": HONEY, "end": PALE, "rope": ROPE, "red": RED, "rose": ROSE, "cream": WHITE, "ink": COFFEE})
    y0 = -1.185
    for i, z in enumerate((-.165, -.055, .055)):
        m.beam([(-.66, y0, z), (0, y0 - .005, z), (.66, y0, z)], .098, .026, ("wood", "wood2", "wood")[i], edge=.008, end="end")
    lean = lambda y: .125 + (y - y0) * .26
    for i, (h, wide) in enumerate(((.13, .075), (.225, .075), (.325, .088))):
        y = y0 + h
        m.beam([(-.65, y, lean(y)), (0, y + (.0, .004, .022)[i], lean(y) + .004), (.65, y, lean(y))], wide, .022, ("wood2", "wood", "wood2")[i], across=(0, 1, .26), edge=.007, end="end", per=0 if i < 2 else 2)
    for s in (-1, 1):
        x = .62 * s
        m.beam([(x, y0 - .028, -.22), (x, y0 - .028, .14)], .050, .034, "wood", across=(1, 0, 0), edge=.006, end="end")
        m.beam([(x, y0 - .03, .11), (x, y0 + .40, lean(y0 + .40) + .02)], .044, .030, "wood", across=(1, 0, 0), edge=.006, end="end")
        m.beam([(x, y0 + .175, -.21), (x, y0 + .190, .0), (x, y0 + .185, .155)], .058, .026, "wood2", across=(1, 0, 0), edge=.007, end="end")
        m.beam([(x, y0 - .02, -.175), (x, y0 + .17, -.185)], .036, .030, "wood", across=(1, 0, 0), edge=0)
        for z, y in ((-.195, y0 + .19), (.195, y0 + .37)):
            m.cord([(x, y, z), (x, (y + .0) * .5, z * .56), (x, -.03, z * .12)], .0095, "rope", sides=5, per=1, ends=False)
            m.bead((x, y + .012, z), (.021, .019, .021), "rope", sides=6)
        m.hoop((x, -.012, 0), .050, .010, "rope", turn=(0, 0, 90), sides=9, round_=4, flat=1.0)
    for i, x in enumerate((-.30, .30)):
        m.cushion((.555, .335), .062, "red" if i == 0 else "rose", at=(x, y0 + .010, -.060), turn=(0, 2 - 5 * i, 0), many=5, under=False)
    # A round pillow with a cat's face.
    with m.put((.44, y0 + .172, .085), turn=(-74, -14, 6)), m.put(turn=(0, 180, 0)):
        m.lathe([(0, -.030), (.075, -.026), (.105, 0), (.078, .030), (.030, .036), (0, .036)], "cream", sides=14, crease=80)
        for s in (-1, 1):
            m.poly([(.022 * s, .000, -.092), (.074 * s, .004, -.138), (.088 * s, .000, -.062), (.022 * s, -.012, -.092), (.074 * s, -.004, -.138), (.088 * s, -.012, -.062)],
                   [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], "cream", 30, closed=True)
            m.ribbon([(.018 * s, .037, -.010), (.032 * s, .036, -.021), (.050 * s, .034, -.010)], .0085, "ink", lift=.001)
            m.ribbon([(0, .0375, .020), (.010 * s, .0375, .028), (.022 * s, .037, .024)], .006, "ink", lift=.001)
        m.spot((0, .0375, .011), .016, .011, "red", sides=6)
    for x in (-.30, .30):
        m.seat((x, y0 + .068, -.055))
    return m


def _blanket(name, w, d, kind):
    """A blanket on the grass: a few soft bumps, a corner that has turned over, and tassels."""
    if kind == "check":
        m = Prop(name, {"red": RED, "rose": ROSE, "cream": WHITE, "back": PINK, "fringe": LEMON})
    else:
        m = Prop(name, {"cream": WHITE, "green": TURF, "leaf": WILLOW, "red": RED, "back": LEMON, "fringe": WHITE})
    cell = .10
    nu, nv = int(round(w / cell)), int(round(d / cell))
    w, d = nu * cell, nv * cell
    a, b, c = m.rng.uniform(0, 6, 3)
    turned_ = 3 if w < 1.2 else 4               # how many squares of a corner are turned over, along both sides
    roll = .016

    def lie(x, z):
        # (the ground of a small planet is round: the edges lie a little lower)
        edge = min(w / 2 - abs(x), d / 2 - abs(z))
        bump = .013 + .010 * np.sin(x * 5.1 + a) * np.sin(z * 4.3 + b) + .009 * np.sin(x * 2.3 + z * 3.1 + c)
        return max(bump, .003) * min(max(edge, 0) / .10, 1) - (x * x + z * z) / 220 + .004

    def skin(i, j):
        if kind == "check":
            return ("cream", "rose", "red")[i % 2 + j % 2]
        k = min(j, nv - 1 - j)
        return ("green", "cream", "leaf", "cream", "red", "cream", "cream", "leaf", "cream")[k % 9]

    def at(i, j):
        # a corner of a square, where it lies on the ground
        x, z = (i / nu - .5) * w, (.5 - j / nv) * d
        return np.array([x, lie(x, z), z])

    def over(i, j):
        # the same on the corner that is turned over: mirrored in the fold, which runs through the squares from corner to corner
        far = turned_ - (nu - i) - (nv - j)
        x, z = (i / nu - .5) * w - far * cell, (.5 - j / nv) * d + far * cell
        return np.array([x, lie(x, z) + (roll * 2 + .004 * far + (.016 if far == turned_ else 0) if far else .004), z])
    points, faces, paints, back, under = [], [], [], [], []

    def add(where, corners, paint):
        k = len(points)
        points.extend(where(i, j) for i, j in corners)
        (back if where is over else faces).append(tuple(range(k, k + len(corners))))
        (under if where is over else paints).append(paint)
    for i in range(nu):
        for j in range(nv):
            far = turned_ + 1 - (nu - i) - (nv - j)
            if far < 0:
                add(at, [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)], skin(i, j))
            elif far == 0:
                add(at, [(i, j), (i + 1, j), (i, j + 1)], skin(i, j))
                add(over, [(i + 1, j), (i + 1, j + 1), (i, j + 1)], skin(i, j))
            else:
                add(over, [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)], skin(i, j))
    m.poly(points, faces, paints, 75, away=(0, -9, 0))
    m.poly(points, back, "back", 75, away=(0, -9, 0))
    m.poly([p - (0, .002, 0) for p in points], back, under, 75, away=(0, 9, 0))
    for u in (0, 1):
        until = nv - (turned_ if u else 0)
        line = [at(nu * u, j) for j in np.arange(.15, until - .1, .5)]
        m.fringe([p - (0, .001, 0) for p in line], (.052 * (2 * u - 1), -.006, 0), "fringe", gap=.042, wide=.024, up=(0, 1, 0))
    if w < 1.2:
        spots = [(-.12, .16, 0)]
    elif w < 1.8:
        spots = [(-.42, .20, 0), (.22, .26, 0)]
    else:
        spots = [(-.52, .42, 0), (.40, .44, 0), (-.50, -.42, 180), (.32, -.40, 180)]
    for x, z, turn in spots:
        m.seat((x, .016, z), turn)
    m.marks["radius"] = [round(float(np.hypot(w, d)) / 2, 2)]
    m.marks["floor"] = [1]
    return m


def _wicker_box(m, open_):
    """The body of the picnic basket: oval, with a woven rim."""
    m.wicker([(.178, .0), (.193, .018), (.201, .040), (.206, .063), (.211, .087), (.215, .111), (.219, .135), (.222, .159), (.224, .183), (.226, .206)], "weave", "weave2", sides=22, flat=.68, bump=.0045, inside="dark" if open_ else None)
    if open_:
        m.lathe([(.18, .012), (0, .012)], "dark", sides=14, flat=.68, closed=False)
    ring = [(np.sin(a) * .231, .206, np.cos(a) * .231 * .68) for a in np.linspace(0, 2 * np.pi, 25)]
    m.cord(ring, .0110, "rim", twist="weave", sides=4, per=1, ends=False)
    ring = [(np.sin(a) * .186, .010, np.cos(a) * .186 * .68) for a in np.linspace(0, 2 * np.pi, 19)]
    m.cord(ring, .0100, "rim", sides=3, per=1, ends=False)


def _half_lid(m, side, lining=False):
    """One of the two lids; it turns round the line x = 0, y = 0. `lining`: checked cloth on its inner side."""
    rows = [(.236, -.004), (.238, .006), (.190, .016), (.140, .021), (.090, .024), (.045, .025), (0, .025)]
    with m.put(turn=(0, 0 if side > 0 else 180, 0)):
        m.lathe(rows, paint=lambda b, i: "rim" if b == 0 else ("weave" if (i + b) % 2 else "weave2"), sides=11, arc=(4, 176), flat=.68, crease=50, inside="rim")
        if lining:
            m.lathe([(.236, -.004), (.222, -.006), (.150, -.0065), (.078, -.0065), (0, -.0065)], paint=lambda b, i: "rim" if b == 0 else ("red" if (i + b) % 2 else "cream"), sides=11, arc=(4, 176), flat=.68, closed=False)


def picnic_basket(open_=False):
    m = Prop("picnic_basket_open" if open_ else "picnic_basket",
             {"weave": WICKER, "weave2": WICKER2, "rim": WOOD2, "red": RED, "cream": WHITE, "dark": WOOD3, **({"green": LEAF, "crust": CRUST} if open_ else {"rose": ROSE, "brass": BRASS})})
    _wicker_box(m, open_)
    # The handle, wound with a ribbon at the top.
    arch = [(-.226, .150, 0), (-.236, .260, 0), (-.175, .375, 0), (0, .425, 0), (.175, .375, 0), (.236, .260, 0), (.226, .150, 0)]
    if open_:
        # (it has fallen to one side)
        arch = [(x, .19 + (y - .19) * .80, .0 - (y - .19) * .62) if y > .19 else (x, y, z) for x, y, z in arch]
    m.beam(arch, .036, .013, "rim", across=(0, 0, 1), edge=0, per=3)
    for s in (-1, 1):
        m.dome((.232 * s, .172, 0), .012, .007, "dark" if open_ else "brass", sides=6, rows=1, turn=(0, 0, -90 * s))
    if not open_:
        m.lathe([(.218, .200), (0, .200)], "dark", sides=14, flat=.68, closed=False)      # (what one sees between the lids)
        with m.put((0, .214, 0)):
            _half_lid(m, 1)
            _half_lid(m, -1)
        # A corner of the cloth peeps out.
        cell = .034

        def fn(u, v):
            x, t = (u - .5) * 6 * cell, v * 5 * cell
            z = -.231 * .68 * np.sqrt(max(1 - ((x - .05) / .231) ** 2, 0))
            drop = max(t - .02, 0)
            return (x - .05, .220 - drop * 1.0, z - .012 - .006 * np.sin(u * 9) - .02 * v)
        m.sheet(fn, 6, 5, lambda i, j: None if j > 4 - abs(i - 2.5) * .9 else ("cream", "rose", "red")[i % 2 + j % 2], thick=.003, rim=False)
        with m.put((.10, .222, -.148), turn=(-8, 0, 0)):
            m.cut([(-.012, -.045), (.012, -.045), (.012, .01), (-.012, .01)], .006, "dark", edge=0, back=False, at=(0, 0, -.004), turn=(0, 180, 0))
            m.dome((0, -.026, -.007), .008, .005, "brass", sides=6, rows=1, turn=(-90, 0, 0))
    else:
        with m.put((0, .214, 0)):
            with m.put(turn=(0, 0, -4)):
                _half_lid(m, -1)
            with m.put((.006, .0, 0), turn=(0, 0, 108)):
                _half_lid(m, 1, lining=True)
        # What it holds: a long loaf, a bottle, an apple, and the cloth it is packed in.
        with m.put((.082, .06, .052), turn=(-7, 0, 9)):
            m.lathe([(0, 0), (.034, .01), (.041, .06), (.041, .19), (.034, .245), (.015, .262), (0, .264)], "crust", sides=9, crease=70, flat=.85)
            for k in range(4):
                m.ribbon([(-.028, .10 + k * .038, -.0325), (0, .118 + k * .038, -.0365), (.026, .13 + k * .038, -.0325)], .013, "cream", up=(0, 0, -1), lift=.001)
        with m.put((.160, .05, .026), turn=(0, 0, -6)):
            m.lathe([(.032, 0), (.032, .125), (.026, .150), (.012, .175), (.012, .205)], "green", sides=9, crease=45, closed=False)
            m.lathe([(.0145, .198), (.0145, .216), (.010, .222), (0, .222)], "red", sides=8, crease=45, closed=False)
            m.lathe([(.0332, .045), (.0332, .095)], "cream", sides=9, closed=False)
        for x, z, r in ((.045, -.085, .034), (.115, -.085, .032)):
            m.lathe([(0, -r * .9), (r * .6, -r * .85), (r, -r * .1), (r * .92, r * .5), (r * .45, r * .88), (0, r * .70)], "red", at=(x, .196, z), sides=9, crease=80)
            m.cord([(x, .196 + r * .6, z), (x + .006, .196 + r * 1.35, z)], .0035, "dark", sides=3, per=1)
        cell = .036

        def fn2(u, v):
            x, t = (u - .5) * 6 * cell, v * 4 * cell
            # (it follows the side of the basket, which is narrower further down)
            z = -.231 * .68 * np.sqrt(max(1 - ((x + .115) / .231) ** 2, 0))
            r = 1.0 - .055 * v
            return ((x + .115) * r + .004, .222 - max(t - .012, 0), z * r - .009 - .005 * np.sin(u * 8))
        m.sheet(fn2, 6, 4, lambda i, j: "cream" if (i + j) % 2 else "red", thick=.003, rim=False)
    m.wonky(.003)
    m.solid_box((0, .11, 0), (.44, .22, .30))
    m.marks["radius"] = [.27]
    return m


def thermos():
    m = Prop("thermos", {"red": RED, "cream": WHITE, "steel": ("c9c8bd", "96948c"), "dark": COFFEE, "green": TURF})
    m.lathe([(0, 0, "steel"), (.045, 0, "steel"), (.048, .006, "steel"), (.048, .018, "red"), (.048, .055, "cream"), (.048, .066, "red"), (.048, .074, "cream"), (.048, .080, "red"),
             (.048, .150, "red"), (.044, .166, "steel"), (.040, .172, "steel"), (.040, .180, "cream"), (.041, .182, "cream"), (.038, .228, "cream"), (.032, .234, "cream"), (0, .234)], sides=16, crease=40)
    m.beam([(.046, .148, 0), (.078, .143, 0), (.084, .110, 0), (.078, .072, 0), (.046, .064, 0)], .020, .008, "dark", across=(0, 0, 1), edge=0, per=2)
    # A sticker: a fish.
    m.poly([(np.sin(a) * .0488, y, -np.cos(a) * .0488) for a, y in ((-.42, .118), (-.18, .132), (.12, .130), (.30, .118), (.48, .131), (.48, .105), (.12, .106), (-.18, .104))],
           [(0, 7, 6), (0, 6, 3), (0, 3, 2), (0, 2, 1), (3, 5, 4)], "cream", 80)
    m.poly([(np.sin(a) * .0496, y, -np.cos(a) * .0496) for a, y in ((-.22, .1235), (-.14, .1235), (-.14, .1175), (-.22, .1175))], [(0, 3, 2, 1)], "dark")
    m.marks["radius"] = [.08]
    return m


def _mug(m, at, turn, paint, rim, drink=None, scale=1.0, dots=None):
    with m.put(at, turn, scale):
        m.lathe([(0, .002), (.030, 0), (.034, .006), (.036, .058, rim), (.0375, .064, rim), (.034, .064, rim), (.032, .056, "inner")] + ([(.030, .046, "inner")] if drink else [(.028, .008, "inner"), (0, .008)]), paint,
                sides=13, crease=45, closed=False)
        if drink:
            m.lathe([(.0305, .047), (0, .047)], drink, sides=13, closed=False)
        m.beam([(.034, .050, 0), (.051, .053, 0), (.0615, .043, 0), (.0605, .026, 0), (.050, .015, 0), (.034, .016, 0)], .011, .006, paint, across=(0, 0, 1), edge=0)
        if dots:
            for i in range(5):
                a = i / 5 * 2 * np.pi + .3
                y = .022 + .018 * (i % 2)
                m.dome((np.sin(a) * .0345, y, np.cos(a) * .0345), .0065, .0012, dots, sides=6, rows=1, turn=(90, np.degrees(a), 0))


def cup():
    """An enamel mug of cocoa with a marshmallow in it."""
    m = Prop("cup", {"red": RED, "cream": WHITE, "inner": WHITE, "cocoa": ("8a5638", "5f3826"), "rose": PINK})
    _mug(m, (0, 0, 0), (0, 0, 0), "red", "cream", "cocoa", 1.15, "cream")
    m.cushion((.022, .020), .016, "cream", at=(-.010, .048, -.006), turn=(8, 30, 0), many=2, under=False)
    m.cushion((.020, .018), .014, "rose", at=(.013, .048, .009), turn=(-6, 75, 5), many=2, under=False)
    m.marks["radius"] = [.06]
    return m


def cups():
    """Three mugs, no two alike; one stands on another."""
    m = Prop("cups", {"red": RED, "cream": WHITE, "inner": LEMON, "green": TURF, "blue": DENIM, "yellow": YELLOW, "dark": COFFEE})
    _mug(m, (-.052, 0, .008), (0, 200, 0), "green", "cream")
    _mug(m, (.055, 0, -.012), (0, -40, 0), "cream", "blue", dots="blue")
    with m.put((0, .064, .0)):
        _mug(m, (-.050, .0, .006), (3, 100, -3), "yellow", "red")
    m.marks["radius"] = [.13]
    return m


def _plate(m, at, r, paint, rim, turn=(0, 0, 0), under=False, inner=True):
    """`inner`: False for one that has another on it (a simpler middle); `under`: one can look under it."""
    with m.put(at, turn):
        m.lathe(([(0, .003), (r * .55, .003)] if under else []) + [(r * .60, 0), (r * .97, .017, rim), (r, .021, rim), (r * .955, .023, paint)] + ([(r * .70, .009, paint), (r * .62, .006, paint), (0, .006)] if inner else [(r * .70, .009), (0, .009)]), paint, sides=18, crease=40, closed=False)


def plate():
    """A plate with a fish painted on it."""
    m = Prop("plate", {"cream": WHITE, "red": RED, "blue": DENIM})
    _plate(m, (0, 0, 0), .115, "cream", "red")
    up = lambda x, z: (x, .0065, z)
    for i in range(12):
        a = i / 12 * 2 * np.pi
        m.spot((np.sin(a) * .097, .0175, np.cos(a) * .097), .010, .010, "red", up=(-np.sin(a) * .42, 1, -np.cos(a) * .42), sides=5)
    m.poly([up(-.045, 0), up(-.020, -.020), up(.012, -.018), up(.030, 0), up(.012, .018), up(-.020, .020), up(.052, -.018), up(.052, .018)], [(0, 5, 4, 3, 2, 1), (3, 7, 6)], "blue", 80)
    m.spot((-.026, .0068, -.004), .007, .007, "cream", sides=6)
    m.marks["radius"] = [.13]
    return m


def plates():
    """A pile of plates that do not match, with a folded napkin and a spoon on top."""
    m = Prop("plates", {"cream": WHITE, "red": RED, "blue": DENIM, "green": WILLOW, "yellow": YELLOW, "steel": ("d9d6c6", "a4a196")})
    y = 0.0
    for i, (paint, rim) in enumerate((("cream", "blue"), ("green", "cream"), ("cream", "red"), ("yellow", "cream"), ("cream", "blue"))):
        _plate(m, (m.rng.uniform(-.006, .006), y, m.rng.uniform(-.006, .006)), .118 - .003 * i, paint, rim, turn=(m.rng.uniform(-1.5, 1.5), 0, m.rng.uniform(-1.5, 1.5)), under=i == 0, inner=i == 4)
        y += .0135
    with m.put((-.022, y + .001, .0), turn=(0, 24, 0)):
        m.board((0, .002, 0), (.075, .010, .115), "red", edge=.003)
        m.board((0, .0076, 0), (.012, .001, .115), "cream", edge=0)
    with m.put((.050, y + .004, .005), turn=(0, 8, 0)):
        m.beam([(0, .006, .085), (0, .002, .030), (0, .004, -.025)], [.011, .006, .009], .004, "steel", across=(1, 0, 0), edge=0, per=2)
        m.lathe([(0, .004), (.013, .003), (.017, .0065), (.012, .003), (0, .001)], "steel", at=(0, .001, -.045), sides=10, flat=1.45, crease=80)
    m.marks["radius"] = [.13]
    return m


def cushion():
    m = Prop("cushion", {"red": RED, "cream": WHITE, "rose": ROSE})
    w, k = .36, 8
    def skin(sign):
        def fn(u, v):
            a, b = 2 * u - 1, 1 - 2 * v
            h = max((1 - abs(a) ** 2.6) * (1 - abs(b) ** 2.6), 0) ** .5
            if sign > 0:
                h *= 1 - .36 * np.exp(-(a * a + b * b) * 12)
            return (a * w / 2 * (1 - .10 * (1 - b * b) * abs(a) ** 3), .064 + sign * (.052 if sign > 0 else .060) * h, b * w / 2 * (1 - .10 * (1 - a * a) * abs(b) ** 3))
        return fn
    m.sheet(skin(1), k, k, lambda i, j: ("cream", "rose", "red")[i % 2 + j % 2], thick=0, under=False, crease=70)
    m.sheet(lambda u, v: skin(-1)(1 - u, v), k, k, "red", thick=0, under=False, crease=70)
    m.dome((0, .064 + .052 * .62, 0), .016, .008, "cream", sides=8, rows=1)
    for x in (-1, 1):
        for z in (-1, 1):
            m.tassel((x * w * .497, .064, z * w * .497), (x, -.75, z), .050, "cream")
    m.seat((0, .112, .02))
    m.marks["floor"] = [1]
    m.marks["radius"] = [.25]
    return m


def cushion_cat():
    """A cushion that somebody has sewn as a sleeping cat's face, with piping round it."""
    m = Prop("cushion_cat", {"fur": GINGER, "stripe": WOOD, "cream": WHITE, "ink": COFFEE, "pink": PINK, "rose": ROSE})
    # Its outline from the chin (which is toward the front) up its right side to the top of its head.
    half = [(0, -.150), (.118, -.132), (.187, -.040), (.184, .070), (.178, .212), (.088, .138), (0, .127)]
    rim = smooth(half + [(-x, z) for x, z in half[-2:0:-1]], 2)
    n = len(rim)
    rings = [(0, .108), (.42, .1025), (.72, .088), (.91, .069), (1, .050)]

    def ear(z):
        """How far the ears stand up."""
        return .052 * np.clip((z - .118) / .080, 0, 1) ** 1.3

    def on(x, z, lift=.003):
        """The place on top of the cushion over (x, z)."""
        way = np.array([x, z], float)
        far = 0.0
        for i in range(n):
            a, b = rim[i], rim[(i + 1) % n]
            den = way[0] * (b - a)[1] - way[1] * (b - a)[0]
            if abs(den) > 1e-12:
                t, u = (a[0] * (b - a)[1] - a[1] * (b - a)[0]) / den, (a[0] * way[1] - a[1] * way[0]) / den
                if t > 0 and -1e-6 <= u <= 1 + 1e-6:
                    far = max(far, 1 / t)
        return np.array([x, np.interp(far, [r[0] for r in rings], [r[1] for r in rings]) + ear(z) + lift, z])

    def patch(outline, paint, lift=.003):
        middle = np.mean(outline, axis=0)
        m.poly([on(*middle, lift + .001)] + [on(x, z, lift) for x, z in outline], [(0, 1 + i, 1 + (i + 1) % len(outline)) for i in range(len(outline))], paint, 80, away=(middle[0], -1, middle[1]))

    def line(points, wide, paint, **more):
        m.ribbon([on(x, z) for x, z in points], wide, paint, **more)

    points = [(0, rings[0][1], 0)] + [(x * v, y + ear(z * v), z * v) for v, y in (*rings[1:], (.88, .016), (.62, 0)) for x, z in rim] + [(0, 0, 0)]
    faces = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]
    for k in range(len(rings)):
        faces += [(1 + k * n + i, 1 + k * n + (i + 1) % n, 1 + (k + 1) * n + (i + 1) % n, 1 + (k + 1) * n + i) for i in range(n)]
    faces += [(len(points) - 1, len(points) - 2 - i, len(points) - 2 - (i + 1) % n) for i in range(n)]
    m.poly(points, faces, "fur", 75, away=(0, .045, 0))
    m.cord([(x, .050 + ear(z), z) for x, z in list(rim) + [rim[0]]], .0068, "cream", sides=4, per=1, ends=False)
    lobe = [(.032 + .043 * np.cos(np.radians(a)), -.086 + .034 * np.sin(np.radians(a))) for a in (-138, -92, -46, 0, 46, 92, 138)]
    patch(lobe + [(-x, z) for x, z in lobe[-2:0:-1]], "cream")
    patch([(-.017, -.044), (0, -.041), (.017, -.044), (.010, -.057), (0, -.063), (-.010, -.057)], "pink", .0065)
    for s in (-1, 1):
        patch([(s * x, z) for x, z in ((.165, .188), (.169, .128), (.142, .116), (.114, .136), (.132, .160))], "pink", .0068)
        line([(s * x, z) for x, z in ((.044, .012), (.058, -.006), (.078, -.013), (.098, -.006), (.112, .012))], .0125, "ink")
        m.ribbon([on(s * x, z, .0062) for x, z in ((0, -.062), (.006, -.077), (.022, -.085), (.038, -.077))], .0075, "ink")
        patch([(s * (.122 + .020 * np.cos(a)), -.050 + .013 * np.sin(a)) for a in np.arange(6) / 6 * 2 * np.pi], "rose")
        for z0, z1 in ((-.078, -.070), (-.096, -.104)):
            line([(s * .090, z0), (s * .120, (z0 + z1) / 2), (s * .150, z1)], .0066, "ink", lift=.003)
        line([(s * .042, .080), (s * .037, .056), (s * .027, .030)], .015, "stripe", lift=.003)
    line([(0, .086), (0, .056), (0, .018)], .018, "stripe", lift=.003)
    m.wonky(.003)
    m.seat((0, .108, .0))
    m.marks["floor"] = [1]
    m.marks["radius"] = [.25]
    return m


def _tablecloth(name, w, d, drop):
    """A checked cloth for a table w x d metres; its zero is the table's top."""
    m = Prop(name, {"red": RED, "rose": ROSE, "cream": WHITE})
    cell = .075
    nu, nv = int(round((w + 2 * drop) / cell)), int(round((d + 2 * drop) / cell))
    W, D = nu * cell, nv * cell

    def fn(u, v):
        x, z = (u - .5) * W, (.5 - v) * D
        ox, oz = abs(x) - w / 2, abs(z) - d / 2
        sx, sz = np.sign(x), np.sign(z)
        if ox <= 0 and oz <= 0:
            return (x, .004 + .002 * np.sin(x * 11) * np.cos(z * 9), z)
        fx, fz = max(ox, 0), max(oz, 0)
        fall = max(fx, fz)
        # Over the edge it falls in folds; at the corners the two sides make a deep one.
        wave = np.sin((z if fx >= fz else x) * 34) * .5 + .5
        px = sx * (min(abs(x), w / 2) + (.010 + .055 * fall + .020 * wave * fall / drop if fx > 0 else 0))
        pz = sz * (min(abs(z), d / 2) + (.010 + .055 * fall + .020 * wave * fall / drop if fz > 0 else 0))
        if fx > 0 and fz > 0:
            k = min(fx, fz) / drop
            px, pz = px + sx * .030 * k, pz + sz * .030 * k
        return (px, .004 - max(fall - .010, 0), pz)
    with m.wind(-.01, drop, .55):
        check = lambda i, j: ("cream", "rose", "red")[i % 2 + j % 2]
        # (its other side is seen only where it hangs)
        m.sheet(fn, nu, nv, check, thick=.004, crease=60, under=lambda i, j: check(i, j) if min(i, j, nu - 1 - i, nv - 1 - j) < 2 else None)
    m.marks["radius"] = [round(max(w, d) / 2, 2)]
    return m


def tablecloth_round():
    m = Prop("tablecloth_round", {"cream": WHITE, "green": WILLOW, "dark": TURF, "lace": LEMON})
    n = 40
    with m.wind(-.01, .2, .5):
        m.lathe([(.405, -.200), (.396, -.178), (.386, -.150), (.372, -.090), (.360, -.030), (.343, .000), (.235, .004), (.205, .004), (0, .004)],
                paint=lambda b, i: ("lace", "dark", "cream", "green" if i // 2 % 2 else "cream", "cream", "cream", "dark", "cream")[b], sides=n, folds=10, deep=[.075, .068, .060, .040, .010, 0, 0, 0, 0], crease=60, closed=False)
        m.lathe([(.340, -.008), (.356, -.060), (.394, -.195)], "green", sides=n // 2, folds=10, deep=[0, .03, .07], crease=60, closed=False, inner=True)
    m.marks["radius"] = [.4]
    return m


MODELS = {
    "prop_bench": bench,
    "prop_bench_cat": bench_cat,
    "prop_bench_log": bench_log,
    "prop_picnic_table": lambda: _picnic_table("picnic_table", False),
    "prop_picnic_table_cloth": lambda: _picnic_table("picnic_table_cloth", True),
    "prop_cafe_table": cafe_table,
    "prop_cafe_table_cloth": cafe_table_cloth,
    "prop_cafe_chair": cafe_chair,
    "prop_stool": stool,
    "prop_deck_chair": deck_chair,
    "prop_hammock": hammock,
    "prop_hammock_net": hammock_net,
    "prop_swing_seat": swing_seat,
    "prop_swing_bench": swing_bench,
    "prop_blanket": lambda: _blanket("blanket", 1.5, 1.2, "check"),
    "prop_blanket_small": lambda: _blanket("blanket_small", 1.1, .9, "check"),
    "prop_blanket_big": lambda: _blanket("blanket_big", 2.1, 1.7, "check"),
    "prop_blanket_striped": lambda: _blanket("blanket_striped", 1.5, 1.3, "stripe"),
    "prop_blanket_striped_small": lambda: _blanket("blanket_striped_small", 1.1, .9, "stripe"),
    "prop_blanket_striped_big": lambda: _blanket("blanket_striped_big", 2.1, 1.7, "stripe"),
    "prop_picnic_basket": picnic_basket,
    "prop_picnic_basket_open": lambda: picnic_basket(True),
    "prop_thermos": thermos,
    "prop_cup": cup,
    "prop_cups": cups,
    "prop_plate": plate,
    "prop_plates": plates,
    "prop_cushion": cushion,
    "prop_cushion_cat": cushion_cat,
    "prop_tablecloth": lambda: _tablecloth("tablecloth", .70, .70, .15),
    "prop_tablecloth_long": lambda: _tablecloth("tablecloth_long", 1.20, .75, .15),
    "prop_tablecloth_round": tablecloth_round,
}
