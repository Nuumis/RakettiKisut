"""The things that only the town park and the meadow have (area puisto): made with prop_kit.py, put down with
Props.make("park_gate") and so on. Looking at them: gd.sh studio puisto NAME --make=res://scripts/props.gd:sample --with=park_gate"""
import numpy as np

from prop_kit import (BRASS, DARK, HONEY, IRON, LEAF, LEMON, MOSS, PALE, RED, ROCK, ROCK2, ROCK3, ROSE, STRAW, TURF, WHITE, WILLOW, WOOD, WOOD2,
                      YELLOW, Prop, ellipse, heart, smooth)

CAT = [(-.30, -.16), (-.32, .10), (-.27, .40), (-.10, .24), (.10, .24), (.27, .40), (.32, .10), (.30, -.16), (.17, -.30), (-.17, -.30)]


def _round(r, y, a):
    return np.array([np.sin(a) * r, y, np.cos(a) * r])


def park_gate():
    """Two stone posts with balls on them, an arch of iron between, and in its middle a cat's face in a ring. 2.5 m wide inside; she goes through along z."""
    m = Prop("park_gate", {"rock": ROCK, "rock2": ROCK2, "iron": TURF, "gold": BRASS, "leaf": WILLOW, "leaf2": LEAF, "rose": ROSE, "moss": MOSS}, seed=5)
    for s in (-1, 1):
        x = 1.52 * s
        m.board((x, .07, 0), (.62, .16, .62), "rock2", edge=.02)
        for k in range(5):
            y = .15 + k * .335
            w = .50 - .012 * k
            m.board((x + m.rng.uniform(-.008, .008), y + .16, 0), (w, .315, w), "rock" if k % 2 else "rock2", turn=(0, m.rng.uniform(-1.5, 1.5), 0), edge=.026)
        m.board((x, 1.865, 0), (.60, .10, .60), "rock2", edge=.02)
        m.lathe([(0, 1.90), (.10, 1.92), (.085, 1.97), (.15, 2.02), (.185, 2.13), (.15, 2.24), (.06, 2.30), (0, 2.31)], "rock", at=(x, 0, 0), sides=14, crease=60)
        m.pebble((x - .17 * s, 1.90, .16), (.13, .035, .10), "moss")
        m.pebble((x + .22 * s, .15, -.22), (.12, .05, .10), "moss")
        m.solid_box((x, .95, 0), (.56, 1.9, .56))
        # a little gate, standing open for ever
        with m.put((1.25 * s, 0, .02), turn=(0, 74 * s, 0)):
            for y in (.16, .80):
                m.beam([(0, y, 0), (-1.02 * s, y, 0)], .034, .026, "iron", edge=0, plain=True)
            for i in range(8):
                u = i / 7
                top = .84 + .22 * np.sin(u * np.pi * .5)
                m.lathe([(.013, .10), (.013, top), (0, top + .06)], "iron", at=(-(.03 + .95 * u) * s, 0, 0), sides=5, closed=False)
            m.cord([(-.02 * s, .86, 0), (-.40 * s, .98, 0), (-1.0 * s, 1.08, 0)], .014, "iron", sides=5, per=3)
    # The arch: two bows, and curls between them.
    for r, t, y0 in ((1.42, .026, 1.66), (1.16, .020, 1.66)):
        m.cord([(np.cos(a) * r, y0 + np.sin(a) * r * .86, 0) for a in np.linspace(0, np.pi, 13)], t, "iron", sides=6, per=2)
    for k in range(1, 12):
        a = k / 12 * np.pi
        if k == 6:
            continue
        c, s = np.cos(a), np.sin(a)
        mid = np.array([c * 1.29, 1.66 + s * 1.29 * .86, 0])
        m.hoop(mid, .088, .011, "iron", turn=(90, 0, 0), sides=12, round_=4)
        m.bead(mid, (.032, .032, .02), "gold", sides=6)
    top = np.array([0, 1.66 + 1.42 * .86 + .10, 0])
    m.hoop(top, .33, .026, "iron", turn=(90, 0, 0), sides=22, round_=6)
    m.cut(smooth([(x * .74, y * .74) for x, y in CAT], per=3), .034, "gold", at=top + (0, .01, 0), edge=.006)
    for s in (-1, 1):
        m.bead(top + (.085 * s, .02, -.021), (.020, .028, .010), "iron", sides=6)
        m.bead(top + (.085 * s, .02, .021), (.020, .028, .010), "iron", sides=6)
        m.cord([top + (.33 * s, -.12, 0), top + (.55 * s, -.06, 0), top + (.66 * s, -.18, 0), top + (.56 * s, -.25, 0), top + (.50 * s, -.17, 0)], .014, "iron", sides=5, per=3)
    # A rose climbs up one of the posts and a little way along the arch.
    line = [np.array(p, float) for p in ((1.80, .02, .30), (1.82, .7, .24), (1.72, 1.3, .30), (1.62, 1.85, .30), (1.40, 2.15, .10), (1.12, 2.50, .05), (.80, 2.74, .04))]
    m.cord(line, [.020, .018, .016, .014, .012, .010, .007], "leaf2", sides=5, per=3)
    for k in range(74):
        u = m.rng.random() * (len(line) - 1.001)
        i = int(u)
        p = line[i] + (line[i + 1] - line[i]) * (u - i) + m.rng.normal(0, .055, 3)
        d = m.rng.normal(0, 1, 3) + np.array([0, .2, .5])
        d /= np.linalg.norm(d)
        m.leaf(p, p + d * m.rng.uniform(.09, .14), .07, "leaf" if k % 3 else "leaf2", small=True)
    for k in range(13):
        i = k * (len(line) - 1.01) / 12
        p = line[int(i)] + (line[int(i) + 1] - line[int(i)]) * (i % 1) + m.rng.normal(0, .05, 3) + (0, .02, .05)
        m.bloom(p, .115, "rose", petals=5, turn=(60 + m.rng.uniform(-30, 30), m.rng.uniform(-40, 40), 0), cup=.35, both=False)
    m.wonky(.008)
    m.marks["radius"] = [1.9]
    return m


STAGE = .36      # how high the floor of the bandstand is
STAGE_R = 2.35


def bandstand():
    """The bandstand: eight sides, a floor of boards .36 up, steps in front (-z), white posts, a red roof like a bell with a golden cat on top."""
    m = Prop("bandstand", {"wood": HONEY, "wood2": WOOD2, "white": WHITE, "red": RED, "cream": ("fdf1c4", "e2cf95"), "gold": BRASS, "rock": ROCK2, "green": TURF}, seed=9)
    n, R = 8, STAGE_R
    corner = [(_round(R, 0, (k + .5) / n * 2 * np.pi)) for k in range(n)]
    out = [(p[0], p[2]) for p in corner]
    # Under the floor: a skirt of upright boards on a stone ring.
    for k in range(n):
        a, b = corner[k] * .965, corner[(k + 1) % n] * .965
        way = np.degrees(np.arctan2(*(a + b)[[0, 2]]))
        long = np.linalg.norm(b - a)
        with m.put((a + b) / 2, turn=(0, way, 0)):
            m.board((0, -.16, .0), (long + .06, .56, .10), "rock", edge=.016)
            for i in range(9):
                m.board((((i + .5) / 9 - .5) * long, .215, 0), (long / 9 * .90, .21, .03), "white" if i % 2 else "cream", edge=0)
            m.board((0, .325, .02), (long + .05, .05, .09), "green", edge=.008)
    # The floor: boards from side to side.
    m.lathe([(R * .98, STAGE - .035), (R * .98, STAGE - .02), (0, STAGE - .02)], "wood2", sides=8, turn=(0, 22.5, 0), closed=False, crease=30)
    rows = 17
    for i in range(rows):
        z = ((i + .5) / rows - .5) * 2 * R * np.cos(np.pi / 8)
        edge = R * np.cos(np.pi / 8)
        half = min(edge, edge + R * np.sin(np.pi / 8) - abs(z) - .03 + 0.0) if abs(z) > R * np.sin(np.pi / 8) else edge
        m.beam([(-half, STAGE - .011, z), (half, STAGE - .011, z)], 2 * R * np.cos(np.pi / 8) / rows * .95, .022, "wood" if i % 3 else "wood2", across=(0, 0, 1), edge=.004, plain=True)
    # The steps go on down as far as the hill falls away. (She walks on a slope over them: town_park.gd.)
    for i in range(8):
        h = .24 - .12 * i
        z = -R * .924 - .13 - .255 * i
        m.board((0, h - .025, z), (1.42, .05, .285), "wood" if i % 2 else "wood2", edge=.008)
        m.board((0, h - .11, z + .14), (1.34, .15, .04), "white", edge=0)
    for s in (-1, 1):
        m.beam([(.70 * s, .19, -R * .924 + .02), (.70 * s, -.80, -R * .924 - 2.08)], .05, .16, "white", across=(1, 0, 0), edge=.006)
    # The posts, and rails between them but not over the steps.
    for k in range(n):
        p = corner[k] * .925
        m.lathe([(.085, STAGE), (.085, STAGE + .10), (.055, STAGE + .14), (.047, STAGE + .60), (.060, STAGE + .66), (.047, STAGE + .72), (.042, 2.18), (.075, 2.26), (.080, 2.34)], "white", at=p, sides=9, crease=45, closed=False)
        m.lathe([(.061, STAGE + .625), (.072, STAGE + .66), (.061, STAGE + .695)], "gold", at=p, sides=9, crease=60, closed=False)
        m.solid_post(p + (0, STAGE, 0), .08, 1.9)
        q = corner[(k + 1) % n] * .925
        mid, way = (p + q) / 2, np.degrees(np.arctan2(*(p + q)[[0, 2]]))
        long = np.linalg.norm(q - p)
        with m.put(mid, turn=(0, way, 0)):
            # between the posts under the roof hang lace boards
            top = []
            for i in range(7):
                for f in range(5):
                    u = (i + f / 5) / 7
                    top.append(((u - .5) * (long - .06), 2.10 - .085 * np.sin(f / 5 * np.pi) - .10 * (2 * u - 1) ** 2))
            m.cut([((long - .06) / 2, 2.30), (-(long - .06) / 2, 2.30)] + top + [((long - .06) / 2, 2.00)], .022, "cream", edge=0, back="flat")
            if k != 3:
                m.beam([(-long / 2, STAGE + .55, 0), (long / 2, STAGE + .55, 0)], .070, .040, "green", across=(0, 0, 1), edge=.008, plain=True)
                m.beam([(-long / 2, STAGE + .12, 0), (long / 2, STAGE + .12, 0)], .036, .030, "white", across=(0, 0, 1), edge=0, plain=True)
                for i in range(6):
                    x = ((i + .5) / 6 - .5) * (long - .16)
                    m.lathe([(.013, STAGE + .12), (.024, STAGE + .24), (.014, STAGE + .36), (.022, STAGE + .46), (.014, STAGE + .54)], "white", at=(x, 0, 0), sides=5, closed=False, crease=80)
                m.solid_box((0, STAGE + .28, 0), (long, .58, .08))
    # The roof: a bell with eight ribs, its edge in tongues of two colours.
    line = [(1.13, 0.0), (1.0, .16), (.76, .42), (.52, .74), (.34, 1.02), (.20, 1.22), (.10, 1.34), (.045, 1.40)]
    y0, per = 2.30, 3

    def fn(u, v):
        a = (u * n + .5) / n * 2 * np.pi
        f = (u * n) % 1.0
        i = min(int(v * (len(line) - 1)), len(line) - 2)
        t = v * (len(line) - 1) - i
        r, y = [line[i][j] + (line[i + 1][j] - line[i][j]) * t for j in (0, 1)]
        flat = np.cos(np.pi / n) / np.cos((f - .5) * 2 * np.pi / n)
        return _round(r * R * (flat * .75 + .25), y0 + y - .05 * (1 - (2 * f - 1) ** 2) * (1 - v), a)
    m.sheet(fn, n * per, 7, lambda i, j: "red" if (i // per) % 2 == 0 else "cream", thick=.03, under="cream", crease=34, away=(0, 1.0, 0))
    for k in range(n):
        m.cord([fn(min(k / n + 1e-6, 1), v) + np.array([0, .012, 0]) for v in np.linspace(0, .98, 7)], .020, "gold", sides=4, per=1)
    for i in range(n * per):
        a, b = fn(i / (n * per) + 1e-6, 0), fn((i + 1) / (n * per) - 1e-6, 0)
        mid = (a + b) / 2 * (1, 0, 1)
        m.scallops(a, b, (0, -.17, 0), 1, ["cream" if (i // per) % 2 == 0 else "red"], trim="gold", out=mid / np.linalg.norm(mid) * .01, fine=3)
    # On top a ball and a cat that looks out over the park.
    m.lathe([(.10, y0 + 1.36), (.15, y0 + 1.42), (.08, y0 + 1.48), (.13, y0 + 1.58), (.08, y0 + 1.68), (0, y0 + 1.70)], "gold", sides=10, crease=60, closed=False)
    cat = smooth([(-.13, 0), (.13, 0), (.14, .12), (.10, .22), (.12, .30), (.115, .42), (.065, .36), (.02, .365), (-.015, .42), (-.045, .32), (-.03, .22), (-.10, .12)], per=2)
    m.cut(cat, .045, "gold", at=(0, y0 + 1.67, 0), edge=.012)
    m.cord([(-.11, y0 + 1.70, 0), (-.22, y0 + 1.72, 0), (-.26, y0 + 1.86, 0), (-.20, y0 + 1.97, 0)], [.024, .022, .020, .014], "gold", sides=6, per=3)
    m.wonky(.008)
    m.marks["radius"] = [2.9]
    m.marks["stage"] = [0, STAGE, 0]
    return m


def drum():
    """A big red drum on short legs with a cymbal beside it. The cat stands behind it (+z) and strikes its skin .34 up."""
    m = Prop("park_drum", {"red": RED, "white": WHITE, "gold": BRASS, "rope": LEMON, "wood": DARK})
    m.lathe([(0, .10), (.21, .10), (.225, .12), (.225, .31), (.21, .335)], "red", sides=18, crease=40, closed=False)
    m.lathe([(.212, .333), (.205, .343), (0, .345)], "white", sides=18, crease=40, closed=False)
    for y in (.125, .315):
        m.hoop((0, y, 0), .228, .016, "gold", sides=18, round_=5)
    for k in range(8):
        a, b, c = (k / 8 * 2 * np.pi + d * np.pi / 8 for d in (0, 1, 2))
        m.cord([_round(.236, .31, a), _round(.236, .13, b), _round(.236, .31, c)], .006, "rope", sides=4, per=1)
    for k in range(3):
        a = k / 3 * 2 * np.pi + .5
        m.cord([_round(.19, .13, a), _round(.24, .0, a)], .018, "wood", sides=5, per=1)
    # the cymbal
    m.lathe([(.012, 0), (.012, .44)], "wood", at=(.33, 0, .0), sides=6, closed=False)
    m.board((.33, .008, 0), (.17, .016, .17), "wood", edge=.004)
    m.lathe([(.165, .430), (.05, .452), (.03, .472), (0, .476)], "gold", at=(.33, 0, 0), turn=(6, 0, 8), sides=16, crease=70, closed=False)
    m.lathe([(.165, .428), (0, .436)][::-1], "gold", at=(.33, 0, 0), turn=(6, 0, 8), sides=16, crease=70, closed=False)
    m.solid_post((0, 0, 0), .24, .34)
    m.marks["radius"] = [.45]
    return m


BARS = [("da2c38", "a31f33"), ("ea9550", "c06a3a"), ("f2c94c", "c99a2e"), ("87c38f", "549971"), ("6f93b0", "4a6c88")]


def glockenspiel():
    """Ten bars of metal in five colours on a wooden frame with legs, .52 high. The player stands behind it (+z), the lowest bar at their left."""
    m = Prop("park_glockenspiel", {"wood": WOOD2, "dark": DARK, **{"b%d" % i: BARS[i] for i in range(5)}, "pin": WHITE})
    for s in (-1, 1):
        m.beam([(-.60, .465, .165 * s), (.60, .465, .105 * s)], .045, .055, "wood", across=(0, 0, 1), edge=.006)
        m.beam([(.60 * s, .455, -.15 if s < 0 else -.10), (.60 * s, .455, .15 if s < 0 else .10)], .045, .050, "wood", across=(1, 0, 0), edge=.006)
        for q in (-1, 1):
            z = .165 if s < 0 else .105
            m.beam([(.55 * s, .44, z * q * .9), (.62 * s, .0, z * q * 1.25)], .042, .042, "wood", edge=.004)
        m.beam([(-.575, .17, 0), (.575, .17, 0)], .035, .035, "wood", edge=0)
    for i in range(10):
        x = -.535 + i * 1.07 / 9
        half = .205 - .0085 * i
        with m.put((x, .505, 0)):
            m.board((0, 0, 0), (.094, .020, half * 2), "b%d" % (i % 5), edge=.006)
            for q in (-1, 1):
                m.bead((0, .012, half * .70 * q), (.011, .007, .011), "pin", sides=6)
    m.solid_box((0, .26, 0), (1.25, .52, .36))
    m.marks["radius"] = [.75]
    m.marks["bars"] = [-.535, .515, 1.07 / 9]
    return m


def mallet():
    """For her hand: zero is where it is held; it points along -z."""
    m = Prop("park_mallet", {"wood": HONEY, "red": RED})
    m.lathe([(.009, -.05), (.0075, .20)], "wood", turn=(-90, 0, 0), sides=6, closed=False)
    m.lathe([(0, .185), (.024, .195), (.030, .215), (.024, .238), (0, .246)], "red", turn=(-90, 0, 0), sides=9, crease=70)
    return m


def horn():
    """A great brass horn on a stand: its mouthpiece is .47 up at the back (+z), its bell looks up over the heads of all."""
    m = Prop("park_horn", {"brass": BRASS, "dark": DARK, "red": RED, "in": ("c98b38", "935f2a")})
    m.lathe([(.17, 0), (.18, .02), (.14, .045), (.03, .06)], "dark", sides=12, crease=40, closed=False)
    m.lathe([(.020, .05), (.020, .30)], "dark", sides=7, closed=False)
    ring = [_ for _ in np.linspace(-.5 * np.pi, 1.5 * np.pi, 15)]
    m.cord([(0, .47, .30), (0, .45, .22), (0, .33, .17)] + [(0, .42 + np.sin(a) * .13, np.cos(a) * .13 + .02) for a in ring[1:-2]] + [(0, .36, -.13), (0, .50, -.20), (0, .66, -.17)],
           [.012, .014, .018] + [.020 + .0016 * k for k in range(12)] + [.042, .050, .060], "brass", sides=8, per=2, ends=False)
    with m.put((0, .64, -.175), turn=(-20, 0, 0)):
        m.lathe([(.058, 0), (.075, .08), (.12, .16), (.20, .215), (.215, .222), (.205, .226), (.12, .175), (.07, .09), (.05, .02)], lambda i, k: "brass" if i < 5 else "in", sides=18, crease=50, closed=False)
    m.lathe([(.010, 0), (.020, .02), (.026, .035)], "brass", at=(0, .47, .30), turn=(80, 0, 0), sides=8, closed=False)
    for k in range(3):
        m.lathe([(.017, .54), (.017, .60), (.024, .602), (.022, .615), (0, .617)], "brass", at=(.0, 0, .075 - .05 * k), sides=8, crease=40, closed=False)
    m.pebble((0, .315, .02), (.045, .030, .045), "red")
    m.solid_post((0, 0, 0), .20, .6)
    m.marks["radius"] = [.34]
    return m


def round_bench():
    """A bench round a tree (its trunk goes through the middle: .42 wide), eight sides, each one a seat. The back leans on the tree."""
    m = Prop("round_bench", {"wood": HONEY, "wood2": WOOD2, "iron": TURF}, seed=3)
    n = 8
    for k in range(n):
        a, b = k / n * 2 * np.pi, (k + 1) / n * 2 * np.pi
        for r, y, w, name in ((.93, .30, .115, "wood"), (.80, .305, .115, "wood2"), (.67, .31, .115, "wood")):
            p, q = _round(r / np.cos(np.pi / n), y, a), _round(r / np.cos(np.pi / n), y, b)
            m.beam([p + (q - p) * .012, q - (q - p) * .012], w, .028, name, edge=.007, plain=True)
        for r, y, name in ((.575, .50, "wood"), (.548, .63, "wood2")):
            p, q = _round(r / np.cos(np.pi / n), y, a), _round(r / np.cos(np.pi / n), y, b)
            m.beam([p + (q - p) * .012, q - (q - p) * .012], .024, .095, name, edge=.006, plain=True)
        m.cord([_round(.98, 0, a), _round(.95, .14, a), _round(.90, .27, a), _round(.63, .28, a), _round(.60, .45, a), _round(.55, .68, a)], .016, "iron", sides=5, per=2)
        m.cord([_round(.64, .28, a), _round(.66, .12, a), _round(.60, .0, a)], .014, "iron", sides=5, per=2)
        c = (a + b) / 2
        if k % 2 == 0:
            m.seat(_round(.80, .32, c), turn=np.degrees(c) + 180)
    for k in range(n):
        c = (k + .5) / n * 2 * np.pi
        m.solid_box(_round(.80, .16, c), (.74, .32, .36), turn=np.degrees(c))
    m.wonky(.006)
    m.marks["radius"] = [1.05]
    return m


def arch_bridge():
    """A red bridge that arches over the river, along x: 5.6 m long, 1.5 wide, its middle .95 up. Its ends reach .25 down into the banks."""
    m = Prop("arch_bridge", {"wood": HONEY, "wood2": WOOD2, "red": RED, "white": WHITE, "gold": BRASS, "rock": ROCK2, "moss": MOSS}, seed=7)
    half, high = 2.8, .92

    def y(x):
        return high * (1 - (x / half) ** 2) + .02
    many = 27
    for i in range(many):
        x = ((i + .5) / many - .5) * 2 * half
        slope = np.degrees(np.arctan(-2 * high * x / half ** 2))
        m.board((x, y(x), m.rng.uniform(-.008, .008)), (2 * half / many * .90, .045, 1.50), "wood" if i % 3 else "wood2", turn=(0, 0, slope), edge=.008)
    xs = np.linspace(-half, half, 13)
    for s in (-1, 1):
        m.beam([(x, y(x) - .09, .60 * s) for x in xs], .09, .15, "red", across=(0, 0, 1), edge=.012, plain=True)
        for lift, wide, thick, name in ((.56, .075, .055, "red"), (.30, .035, .035, "white")):
            m.beam([(x, y(x) + lift, .69 * s) for x in xs[1:-1]], wide, thick, name, across=(0, 0, 1), edge=.008, plain=True)
        for i in range(1, 12, 2):
            x = xs[i]
            big = i in (1, 11)
            m.beam([(x, y(x) - .10, .69 * s), (x, y(x) + (.72 if big else .55), .69 * s)], .085 if big else .05, .085 if big else .05, "red", edge=.008)
            if big:
                m.lathe([(0, 0), (.065, .02), (.078, .07), (.045, .125), (0, .135)], "gold", at=(x, y(x) + .72, .69 * s), sides=10, crease=60)
        for q in range(7):
            m.pebble((np.sign(q - 3 + .01) * (half - .12 + .1 * (q % 3)), .02 - .04 * (q % 2), (.50 + .13 * (q % 3)) * s), (.20, .13, .17), "rock" if q % 3 else "moss")
    # what she walks on, and rails she does not fall through
    for i in range(10):
        a, b = -half + i * .56, -half + (i + 1) * .56
        mid, slope = (a + b) / 2, np.degrees(np.arctan2(y(b) - y(a), .56))
        with m.put((mid, (y(a) + y(b)) / 2 - .04, 0), turn=(0, 0, slope)):
            m.marks.setdefault("deck", []).extend([mid, (y(a) + y(b)) / 2 - .04, slope])
    m.wonky(.008)
    m.marks["radius"] = [2.9]
    return m


def ice_cart():
    """The ice-cream cart: a box on two big wheels with three tubs, a striped roof, and a huge cone on its front. The seller stands behind it (+z)."""
    m = Prop("ice_cart", {"white": WHITE, "red": ("ef7d86", "c4545f"), "wood": HONEY, "gold": BRASS, "dark": DARK, "vanilla": ("fbe9b0", "dfc483"), "berry": ("ee8aa8", "c4607f"), "blue": ("9a9ad8", "6d6bb0")}, seed=4)
    # the box: boards, with a scalloped band
    m.board((0, .43, 0), (1.12, .44, .56), "white", edge=.03)
    m.board((0, .235, 0), (1.16, .05, .60), "red", edge=.012)
    m.board((0, .665, 0), (1.20, .045, .64), "wood", edge=.012)
    for s in (-1, 1):
        m.scallops((-.58 * s, .642, -.285 * s), (.58 * s, .642, -.285 * s), (0, -.10, 0), 8, ["red", "white"], trim="gold", out=(0, 0, -.008 * s))
    # tubs in the top, each a hill of ice cream
    for x, name in ((-.33, "vanilla"), (0, "berry"), (.33, "blue")):
        m.lathe([(.140, .684), (.145, .700), (.128, .705)], "gold", at=(x, 0, .02), sides=16, crease=40, closed=False)
        m.lathe([(.130, .690), (.118, .725), (.080, .750), (.050, .778), (0, .795)], name, at=(x, 0, .02), sides=12, crease=80, folds=5, deep=.10, closed=False)
    for s in (-1, 1):
        m.wheel((.62 * s, .235, .06), .235, .034, "red", "dark", "gold", spokes=9, sides=20)
        m.beam([(.40 * s, .28, .26), (.44 * s, .34, .52), (.42 * s, .50, .74)], .036, .030, "wood", across=(1, 0, 0), edge=.005, per=2, plain=True)
        # posts and the roof
        for z in (-.24, .24):
            m.lathe([(.016, .68), (.016, 1.60)], "gold", at=(.53 * s, 0, z), sides=6, closed=False)
    m.lathe([(0, -.42), (.018, -.42), (.018, .42), (0, .42)], "red", at=(0, .50, .74), turn=(0, 0, 90), sides=7, crease=40)
    m.beam([(0, .30, -.22), (0, .0, -.30)], .045, .045, "wood", edge=0)
    stripes = 9

    def fn(u, v):
        z = (v - .5) * .86
        return (np.array([(u - .5) * 1.42, 1.60 + .17 * (1 - (2 * v - 1) ** 2), z]))
    m.sheet(fn, stripes, 6, lambda i, j: "red" if i % 2 == 0 else "white", thick=.014, under="white", crease=60)
    for s in (-1, 1):
        for i in range(stripes):
            a, b = fn(i / stripes, 0 if s < 0 else 1), fn((i + 1) / stripes, 0 if s < 0 else 1)
            if s > 0:
                a, b = b, a
            m.scallops(b, a, (0, -.13, 0), 1, ["red" if i % 2 == 0 else "white"], trim="gold", out=(0, 0, .012 * s))
    # the sign: a cone as big as a kitten
    with m.put((0, 1.72, -.30), turn=(8, 0, 0)):
        m.lathe([(0, 0), (.05, .10), (.115, .29), (.120, .31), (.10, .315)], "wood", sides=12, crease=60, closed=False)
        m.lathe([(.135, .295), (.155, .36), (.120, .45), (.05, .49), (0, .50)], "berry", sides=12, crease=80, folds=6, deep=.07, closed=False)
        m.lathe([(.100, .46), (.115, .52), (.075, .60), (0, .635)], "vanilla", sides=12, crease=80, folds=5, deep=.08, closed=False)
        m.bead((0, .655, 0), (.034, .034, .034), "red", sides=8)
    # a jar of wafers
    for k in range(4):
        with m.put((.50, .69, -.14), turn=(6 * (k - 1.5), 40 * k, 5)):
            m.lathe([(.008, .0), (.036, .15), (.030, .152)], "wood", sides=7, crease=60, closed=False)
    m.lathe([(.050, .688), (.056, .70), (.056, .76), (.050, .762)], "gold", at=(.50, 0, -.14), sides=10, closed=False, crease=50)
    m.wonky(.005)
    m.solid_box((0, .40, 0), (1.26, .80, .66))
    m.marks["radius"] = [.85]
    m.marks["seller"] = [0, 0, .62]
    m.marks["tall"] = [1]
    return m


def cone(scoop):
    """A cone for her hand: zero is where it is held, half way up the wafer."""
    colours = {"vanilla": ("fdeebc", "e6cc8e"), "strawberry": ("f28aa6", "c95f7f"), "blueberry": ("9b98dc", "6d6ab2")}

    def make():
        m = Prop("cone_" + scoop, {"wafer": ("e5ad62", "b87a3d"), "line": ("c78a48", "9c6432"), "ice": colours[scoop], "bit": ("fffbe8", "ecdcb8") if scoop != "vanilla" else ("e9b65a", "bb8439")})
        m.lathe([(0, -.085), (.014, -.06), (.040, .045), (.043, .052), (.030, .054)], "wafer", sides=12, crease=60, closed=False)
        for k in range(5):
            a = k / 5 * 2 * np.pi
            m.ribbon([_round(.0165 + .026 * u, -.055 + .095 * u, a + u * 1.6) for u in np.linspace(0, 1, 4)], .0045, "line", up=_round(1, 0, a + .8), pointed=False)
        m.lathe([(.040, .040), (.058, .058), (.060, .085), (.044, .118), (0, .130)], "ice", sides=12, crease=80, folds=6, deep=.05, closed=False)
        for k in range(7):
            a = k * 2.4
            r = .030 + .020 * (k % 2)
            m.bead(_round(r, .122 - r * .75 + .010, a), (.006, .005, .006), "bit", sides=5)
        return m
    return make


def bread_box():
    """A post with a little house for bread crumbs (for the ducks): its roof is a book's, a duck stands on top."""
    m = Prop("bread_box", {"wood": WOOD2, "white": LEMON, "roof": RED, "bread": ("e0ab62", "b27a3d"), "crumb": ("fbe9bf", "dfc48b"), "duck": YELLOW, "beak": ("ea9550", "c06a3a"), "dark": DARK}, seed=2)
    m.beam([(0, -.10, 0), (0, .46, 0)], .080, .080, "wood", edge=.010)
    m.board((0, .47, -.02), (.38, .030, .32), "wood", edge=.006)
    m.board((0, .585, .10), (.34, .22, .02), "white", edge=.003)
    for s in (-1, 1):
        m.board((.165 * s, .57, .0), (.02, .19, .22), "white", edge=.003)
        m.board((.105 * s, .735, 0), (.26, .024, .36), "roof", turn=(0, 0, -32 * s), edge=.006)
    m.cut([(-.17, .675), (.17, .675), (0, .785)], .02, "white", at=(0, 0, .10), edge=.002)
    for k in range(9):
        p = (m.rng.uniform(-.12, .12), .500 + .022 * (k % 3), m.rng.uniform(-.11, .06))
        m.board(p, (.075, .055, .060), "bread" if k % 3 else "crumb", turn=tuple(m.rng.uniform(-40, 40, 3)), edge=.012)
    with m.put((0, .815, 0)):
        m.bead((0, .035, .01), (.050, .038, .075), "duck", sides=10)
        m.bead((0, .100, -.045), (.034, .034, .036), "duck", sides=9)
        m.bead((0, .095, -.086), (.018, .008, .020), "beak", sides=6)
        for s in (-1, 1):
            m.bead((.026 * s, .108, -.066), (.005, .007, .005), "dark", sides=5)
        m.lathe([(.018, 0), (0, .05)], "duck", at=(0, .045, .075), turn=(50, 0, 0), sides=6, closed=False)
    m.wonky(.005)
    m.solid_post((0, 0, 0), .15, .7)
    m.marks["radius"] = [.3]
    return m


def topiary(kind):
    """A bush cut into the shape of a cat (it sits), or a ball on a trunk, in a wooden box."""
    def make():
        m = Prop("topiary_" + kind, {"leaf": ("66a95d", "428356"), "light": ("8fc268", "609b5b"), "deep": ("4d9256", "34724e"), "box": WHITE, "trim": RED, "soil": ("6b4a36", "4a3023"), "wood": WOOD, "nose": ROSE}, seed=11, cell=.03, tris=900)
        m.board((0, .16, 0), (.52, .30, .52), "box", edge=.02)
        for y in (.035, .30):
            m.board((0, y, 0), (.57, .05, .57), "trim", edge=.008)
        m.board((0, .318, 0), (.46, .02, .46), "soil", edge=0)
        since = len(m.lumps) if hasattr(m, "lumps") else 0
        if kind == "cat":
            m.ball((0, .56, .03), (.215, .26, .20), "leaf", melt=.05)
            m.ball((0, .93, -.03), (.185, .160, .165), "leaf", melt=.04)
            for s in (-1, 1):
                m.roll((.105 * s, 1.03, -.02), (.135 * s, 1.17, -.01), .062, .012, "leaf", melt=.02)
                m.ball((.10 * s, .40, -.14), (.075, .07, .10), "leaf", melt=.03)
            m.rope([(.16, .40, .14), (.30, .44, .16), (.33, .62, .15), (.27, .76, .13)], .055, "leaf", melt=.02)
        else:
            m.lathe([(.032, .30), (.028, .62)], "wood", sides=7, closed=False)
            m.ball((0, .86, 0), (.29, .28, .29), "leaf")
        m.leaves_on(170 if kind == "cat" else 150, .085, ["leaf", "leaf", "light", "deep"], since=since, low=.34, fall=.35, lift=.25)
        if kind == "cat":
            m.bead((0, .92, -.212), (.022, .016, .014), "nose", sides=6)
            for s in (-1, 1):
                m.bead((.070 * s, .965, -.190), (.022, .028, .012), "soil", sides=7)
        m.solid_box((0, .3, 0), (.52, .6, .52))
        m.marks["radius"] = [.42]
        return m
    return make


def hat_post():
    """The straw hat that somebody has left on a post of the old fence. The hat is a model of its own (straw_hat)."""
    m = Prop("hat_post", {"wood": WOOD2, "end": PALE, "moss": MOSS}, seed=6)
    m.log((0, -.1, 0), (.02, .92, 0), .062, "wood", "wood", "end", sides=9, seg=3)
    m.beam([(-.62, .60, .06), (.06, .66, .07), (.40, .60, .065)], .035, .085, "wood", edge=.008)
    m.pebble((.02, .30, -.05), (.05, .09, .03), "moss")
    m.wonky(.006)
    m.solid_post((0, 0, 0), .09, .95)
    m.marks["radius"] = [.35]
    m.marks["top"] = [.02, .92, 0]
    return m


def straw_hat():
    m = Prop("straw_hat", {"straw": STRAW, "straw2": ("d9b04e", "a98235"), "band": RED, "flower": WHITE, "eye": YELLOW}, seed=6)
    m.lathe([(.300, -.028), (.306, -.018), (.24, .004), (.17, .010), (.155, .020), (.150, .040), (.148, .085, "band"), (.144, .10, "straw"), (.120, .150), (.07, .168), (0, .172)], lambda i, k: "band" if i == 5 or i == 6 else ("straw" if k % 2 else "straw2"), sides=24, crease=60, folds=7, deep=.02, closed=False)
    m.lathe([(.300, -.030), (.17, .000), (0, .004)][::-1], "straw2", sides=20, crease=60, closed=False)
    for k in range(3):
        m.bloom((-.10 + .055 * k, .070, -.115 - .02 * (k == 1)), .062, "flower", "eye", petals=7, turn=(-80, 25 - 25 * k, 0))
    m.marks["radius"] = [.3]
    return m


def basket_nest():
    """A round nest of twigs with three blue eggs."""
    m = Prop("nest", {"twig": WOOD2, "twig2": WOOD, "egg": ("a9d4d8", "76a6b4"), "down": WHITE}, seed=8)
    for k in range(26):
        a = m.rng.uniform(0, 6.28)
        r, y = m.rng.uniform(.095, .125), m.rng.uniform(.01, .075)
        m.cord([_round(r, y, a), _round(r + .012, y + .012, a + .7), _round(r - .004, y + .006, a + 1.5)], [.007, .008, .004], "twig" if k % 2 else "twig2", sides=4, per=2)
    m.lathe([(.09, .02), (.05, .012), (0, .01)], "twig2", sides=9, closed=False)
    for k in range(3):
        m.bead(_round(.036, .036, k * 2.1), (.026, .025, .034), "egg", turn=(0, 60 * k, 0), sides=9)
    m.marks["radius"] = [.14]
    return m


MODELS = {
    "prop_park_gate": park_gate, "prop_bandstand": bandstand, "prop_park_drum": drum, "prop_park_glockenspiel": glockenspiel, "prop_park_mallet": mallet, "prop_park_horn": horn,
    "prop_round_bench": round_bench, "prop_arch_bridge": arch_bridge, "prop_ice_cart": ice_cart, "prop_cone_vanilla": cone("vanilla"), "prop_cone_strawberry": cone("strawberry"),
    "prop_cone_blueberry": cone("blueberry"), "prop_bread_box": bread_box, "prop_topiary_cat": topiary("cat"), "prop_topiary_ball": topiary("ball"),
    "prop_hat_post": hat_post, "prop_straw_hat": straw_hat, "prop_nest": basket_nest,
}
