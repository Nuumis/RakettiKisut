"""Things on the way round the lake: a bathing raft with a trampoline, an old punt that has grown into the reeds, a flat stone to step
on in the river's mouth, a nest with eggs. (scripts/lake/shore.gd puts them there.)"""
import numpy as np

from props_shore import canoe
from prop_kit import COFFEE, HONEY, LEAF, MOSS, PALE, Prop, RED, ROCK, ROCK2, ROPE, STRAW, TURF, WHITE, WILLOW, WOOD, YELLOW, curve, ellipse, smooth


def hop_raft():
    """The bathing raft: a ring of soft red and white cushions round a blue mat, on barrels. Zero is the waterline; one bounces on the
    mat, which is .30 up, .98 from its middle to its edge (mark "mat")."""
    m = Prop("lake_hop_raft", {"red": RED, "white": WHITE, "mat": ("4f8fb0", "386d8c"), "ring": ("6ba7c2", "4b839f"), "barrel": ("f0b94a", "c08a34"), "wood": HONEY, "steel": ("cfd6d2", "98a5a3"), "star": ("fff0a8", "ffd667")})
    n = 12
    # barrels under it, lying round
    for k in range(6):
        a = (k + .5) / 6 * 2 * np.pi
        with m.put((np.sin(a) * .98, .03, np.cos(a) * .98), turn=(0, np.degrees(a) + 90, 0)):
            with m.put((0, 0, -.36), turn=(90, 0, 0)):
                m.lathe([(0, 0), (.150, .0), (.165, .06), (.175, .20), (.178, .36), (.175, .52), (.165, .66), (.150, .72), (0, .72)], "barrel", sides=11, crease=40)
    # planks under the cushions
    for k in range(n):
        a = k / n * 2 * np.pi
        d = np.array([np.sin(a), 0, np.cos(a)])
        s = np.array([np.cos(a), 0, -np.sin(a)])
        m.beam([d * 1.17 - s * .36 + (0, .195, 0), d * 1.17 + s * .36 + (0, .195, 0)], .44, .05, "wood", across=tuple(d), edge=.008)
    # the cushions: a fat ring in twelve pieces
    rows = 9
    for k in range(n):
        points, faces = [], []
        for i in range(4):
            a = (k + (i / 3) * .985 + .007) / n * 2 * np.pi
            fat = 1.0 if 0 < i < 3 else .93
            for j in range(rows):
                b = j / (rows - 1) * np.pi
                r = 1.17 + np.cos(b) * .235 * fat
                points.append((np.sin(a) * r, .22 + np.sin(b) * .165 * fat, np.cos(a) * r))
        for i in range(3):
            for j in range(rows - 1):
                faces.append((i * rows + j, (i + 1) * rows + j, (i + 1) * rows + j + 1, i * rows + j + 1))
        a = (k + .5) / n * 2 * np.pi
        m.poly(points, faces, "red" if k % 2 else "white", crease=60, away=(np.sin(a) * 1.17, .16, np.cos(a) * 1.17))
    # the mat hangs a little, with a star on it
    m.lathe([(0, .285), (.55, .288), (.80, .296)], "mat", sides=24, crease=80, closed=False)
    m.lathe([(.80, .296), (.97, .305)], "ring", sides=24, crease=80, closed=False)
    star = [(.34 * (1 if k % 2 == 0 else .46) * np.sin(k * np.pi / 5), .294, -.34 * (1 if k % 2 == 0 else .46) * np.cos(k * np.pi / 5)) for k in range(10)]
    m.poly(star + [(0, .294, 0)], [(i, (i + 1) % 10, 10) for i in range(10)], "star", crease=80, away=(0, -1, 0))
    # a ladder toward -Z
    for s in (-1, 1):
        m.cord([(s * .17, .30, -1.20), (s * .17, .46, -1.36), (s * .17, .42, -1.50), (s * .17, .10, -1.54), (s * .17, -.50, -1.52)], .035, "steel", sides=6, per=3)
    for y in (-.08, -.30):
        m.beam([(-.17, y, -1.53), (.17, y, -1.53)], .07, .025, "steel", across=(0, 0, 1), edge=.004)
    m.marks["mat"] = [0, .29, 0]
    m.marks["radius"] = [1.45]
    return m


def punt():
    """An old punt that has lain in the reeds for many summers: grey boards, moss, water and a little garden in it. Zero is the waterline."""
    m = Prop("lake_punt", {"old": ("a3aaa2", "737c78"), "old2": ("8f9791", "626b68"), "blue": ("7fa5ab", "567c84"), "water": ("4f9c92", "37776f"), "moss": MOSS, "leaf": TURF, "yellow": YELLOW, "white": WHITE})
    long, wide = 1.22, .44

    def half(t):
        return wide * (1 - .30 * t ** 4)
    zs = np.linspace(-1, 1, 7)
    up = lambda t: .19 + .10 * t ** 2
    for s in (-1, 1):
        for row, (y0, y1, paint) in enumerate(((-.20, -.02, "old2"), (-.03, .30, "blue"))):
            line = [(s * (half(t) + (.0 if row == 0 else .035)), (y0 + y1) / 2 + up(t) - .19, t * long) for t in zs]
            m.beam(line, y1 - y0, .035, paint, across=(0, 1, 0), edge=.007)
        m.beam([(s * (half(t) + .04), up(t) + .11, t * long) for t in zs], .075, .035, "old", across=(1, 0, 0), edge=.008)
    for t in (-1, 1):
        m.beam([(-half(1) - .05, up(1) - .08, t * long), (half(1) + .05, up(1) - .08, t * long)], .40, .04, "old", across=(0, 1, 0), edge=.008)
    for z, turn in ((-.55, 0), (.45, 9)):
        with m.put((0, .22, z), turn=(0, turn, 4)):
            m.beam([(-wide + .02, 0, 0), (wide - .02, 0, 0)], .20, .035, "old", across=(0, 0, 1), edge=.008)
    m.beam([(0, .03, -long + .02), (0, .03, long - .02)], 2 * wide - .10, .02, "water", across=(1, 0, 0), edge=0, plain=True)
    # moss on its edge, and what grows in it
    for x, z, w in ((.47, -.35, .16), (-.47, .30, .20), (-.40, -1.18, .16), (.30, 1.20, .18)):
        m.dome((x, .27 + .08 * (abs(z) > 1), z), w, .06, "moss", sides=7, rows=2)
    m.dome((.02, .02, .92), .56, .17, "moss", sides=9, rows=2)
    m.posy((.02, .13, .92), .46, .34, [("yellow", "white"), ("white", "yellow")], "leaf", many=11, size=.085, leaves=16)
    # an oar that somebody left in it
    m.beam([(-.16, .30, -.80), (.12, .28, .20), (.20, .27, .55)], .035, .035, "old2", edge=.008)
    m.wonky(.010)
    m.solid_box((0, .06, 0), (1.0, .50, 2.5))
    m.marks["radius"] = [1.25]
    m.marks["frog"] = [0, .245, -.55]
    return m


def step():
    """A flat stone in shallow water; zero is the waterline, its top .11 over it."""
    m = Prop("lake_step", {"stone": ROCK, "stone2": ROCK2, "moss": MOSS})
    rng = np.random.default_rng(4)
    n = 11
    rad = [.46 * rng.uniform(.88, 1.10) for _ in range(n)]
    points, faces, names = [], [], []
    rows = [(1.16, -.55), (1.14, -.16), (1.06, .04), (.86, .105)]
    for q, y in rows:
        for i in range(n):
            a = i / n * 2 * np.pi
            points.append((np.sin(a) * rad[i] * q, y, np.cos(a) * rad[i] * q * .92))
    points.append((0, .118, 0))
    for j in range(len(rows) - 1):
        for i in range(n):
            faces.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
            names.append("stone2" if j < 2 else "stone")
    for i in range(n):
        faces.append((3 * n + i, 3 * n + (i + 1) % n, 4 * n))
        names.append("stone")
    m.poly(points, faces, names, crease=34, away=(0, -.3, 0))
    m.dome((.27, .075, .20), .20, .045, "moss", sides=7, rows=2)
    m.solid_post((0, -.5, 0), .86, .61)
    m.marks["radius"] = [.5]
    return m


def nest():
    """A nest of reeds on the ground with three eggs in it."""
    m = Prop("lake_nest", {"straw": STRAW, "straw2": ("c79a55", "94703c"), "egg": ("dfe9d8", "b3c3b2"), "spot": ("9c8f78", "75694f")})
    for k in range(9):
        y, r = .025 + .040 * (k // 3), .215 + .012 * (k // 3) + .030 * (k % 3)
        y += .018 * ((k % 3) == 1)
        turn = k * 1.9
        m.cord([(np.sin(a + turn) * r * (1 + .05 * np.sin(3 * a + k)), y + .014 * np.sin(4 * a + k * 2), np.cos(a + turn) * r) for a in np.linspace(0, 2 * np.pi + .25, 15)], .036, "straw" if k % 2 else "straw2", sides=5, per=1, ends=True)
    m.lathe([(.23, .05), (0, .04)], "straw2", sides=12, closed=False)
    rng = np.random.default_rng(2)
    for i in range(30):
        a = i * 2.4
        d = np.array([np.sin(a), 0, np.cos(a)])
        s = np.array([d[2], 0, -d[0]])
        m.leaf(tuple(d * .24 + (0, .10, 0)), tuple(d * .36 + s * rng.uniform(-.17, .17) + (0, .10 + rng.uniform(-.05, .10), 0)), .030, "straw" if i % 2 else "straw2", bow=.1, small=True)
    for x, z, t in ((-.07, .03, 20), (.07, .05, -30), (.0, -.08, 80)):
        with m.put((x, .11, z), turn=(70, t, 0)):
            m.lathe([(0, -.075), (.042, -.050), (.056, -.010), (.050, .030), (.028, .062), (0, .072)], "egg", sides=9, crease=60)
    m.marks["radius"] = [.3]
    return m


def lake_canoe():
    """The canoe of the kit without the paddle that lies in it: canoe.gd has that in her hands."""
    return canoe("lake_canoe", False)


def paddle():
    """A paddle with a blade at both ends, along z, zero in the middle: .86 to each end."""
    m = Prop("lake_paddle", {"wood": HONEY, "red": RED, "white": WHITE, "dark": COFFEE})
    m.cord([(0, 0, .56), (0, 0, 0), (0, 0, -.56)], [.0150, .0165, .0150], "wood", sides=6, per=1)
    for s in (-1, 1):
        m.lathe([(.0185, s * .50 - .016), (.0225, s * .50), (.0185, s * .50 + .016)], "dark", turn=(90, 0, 0), sides=8, closed=False, crease=40)
        m.cord([(0, 0, s * .15), (0, 0, s * .27)], [.0205, .0205], "dark", sides=6, per=1)
        with m.put(turn=(-90, 0, 0)):
            m.cut([(x, s * y) for x, y in ((-.013, .52), (.013, .52), (.060, .62), (.070, .72), (.058, .83), (.026, .865), (-.026, .865), (-.058, .83), (-.070, .72), (-.060, .62))][::s], .013, "wood", edge=.004)
            m.cut([(x, s * y) for x, y in ((-.0715, .70), (.0715, .70), (.0665, .775), (-.0665, .775))][::s], .0165, "red", edge=.002)
            m.cut([(x, s * y) for x, y in ((-.0675, .665), (.0675, .665), (.0715, .70), (-.0715, .70))][::s], .0160, "white", edge=.002)
    m.marks["radius"] = [.2]
    return m


MODELS = {
    "prop_lake_canoe": lake_canoe,
    "prop_lake_paddle": paddle,
    "prop_lake_hop_raft": hop_raft,
    "prop_lake_punt": punt,
    "prop_lake_step": step,
    "prop_lake_nest": nest,
}
