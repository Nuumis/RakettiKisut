"""More things cats work with (see cats.py): the kitchen, the garden, the stall and the washing line,
the shore and the camp, toys and lights. One model holds everything one work needs; its parts are
bones which the work in scripts/cat_works/ puts in their places, in the order they are made here.
"""
import numpy as np

from cats import COCOA, SKY, Tool, _note, fish_outline, oval, puff, wisp
from prop_kit import (BRASS, COFFEE, CRUST, DARK, DENIM, GINGER, HONEY, IRON, LEAF, LEMON, PALE, PINK, PLUM, RED, ROCK, ROCK2, ROCK3, ROPE, ROSE, SAND,
                      SOIL, STRAW, TURF, WHITE, WICKER, WICKER2, WILLOW, WOOD, WOOD2, WOOD3, YELLOW)

DOUGH = ("f8e7bd", "dcc08a")
FLOUR = ("fffdf0", "e8dfc2")
CLAY_ = ("dd9a72", "b26a4c")


def ring_of(m, n, far, make, start=0.0):
    for k in range(n):
        a = start + k / n * 2 * np.pi
        with m.put((np.sin(a) * far, 0, np.cos(a) * far), (0, np.degrees(a), 0)):
            make(k)


def bun(m, at, size=1.0, paint="bun", light="light"):
    """A round bun with a cross on it, lying on `at`."""
    with m.put(at, (0, at[0] * 900, 0), size):
        m.lathe([(0, 0), (.024, .001), (.031, .010), (.029, .021), (.018, .030), (0, .033)], paint, sides=12, crease=80)
        m.ribbon([(-.020, .0275, 0), (0, .0335, 0), (.020, .0275, 0)], .0062, light, per=2, lift=.0008)
        m.ribbon([(0, .0275, -.020), (0, .0335, 0), (0, .0275, .020)], .0062, light, per=2, lift=.0008)


# ------------------------------------------------------------ kitchen and mill

def dough():
    m = Tool("dough", {"wood": HONEY, "leg": WOOD3, "dough": DOUGH, "flour": FLOUR, "bun": CRUST, "light": LEMON, "bowl": DENIM, "cloth": RED}, tris=1200)
    # A low table whose top is 0.262 high; its origin lies on the ground under the place of the dough.
    with m.part("table", (0, 0, 0)):
        for k in range(4):
            z = -.105 + k * .062
            m.board((0, .250, z), (.50 - .012 * (k % 2), .024, .059), "wood", edge=.005)
        for s in (-1, 1):
            for z in (-.095, .066):
                m.cord([(s * .205, .240, z), (s * .222, .110, z * 1.10), (s * .214, 0, z * 1.18)], [.0165, .0135, .0155], "leg", sides=7, per=2)
            m.beam([(s * .218, .085, -.10), (s * .218, .085, .072)], .022, .014, "leg", across=(0, 1, 0), edge=.004)
        m.beam([(-.218, .085, -.012), (.218, .085, -.012)], .020, .014, "leg", across=(0, 1, 0), edge=.004)
        # flour all over it
        m.spot((0, .2625, .004), .23, .165, "flour", sides=13)
        m.spot((.105, .2622, .030), .07, .05, "flour", sides=9)
        # a tea towel over the corner
        def towel(u, v):
            x = -.245 + .085 * u
            return (x, .2655 - max(0, v - .4) * .17, .058 + min(v, .4) * .10 + .004 * np.sin(u * 9 + v * 3) * v)
        m.sheet(towel, 5, 5, lambda i, j: "cloth" if (i + j) % 2 else "flour", thick=.004)
        # three buns that are ready, a bowl of flour
        for x, z in ((-.196, -.092), (-.128, -.100), (-.168, -.040)):
            bun(m, (x, .262, z))
        m.lathe([(0, .262), (.030, .262), (.050, .290), (.056, .306), (.051, .306), (.044, .290)], "bowl", at=(.178, 0, -.078), sides=14)
        m.dome((.178, .292, -.078), .046, .022, "flour", sides=10)
        m.lathe([(0, -.062), (.0150, -.060), (.0165, -.040), (.0165, .040), (.0150, .060), (0, .062)], "leg", at=(.180, .279, .048), turn=(90, 24, 0), sides=9)
        m.cord([(.155, .279, -.007), (.204, .279, .104)], [.0070, .0070], "wood", sides=6, per=1)
    with m.part("dough", (.42, 0, 0)):
        m.lathe([(0, 0), (.070, .001), (.083, .016), (.076, .034), (.048, .047), (0, .051)], "dough", sides=14, crease=80)
    for k in range(2):
        with m.part("hump%d" % (k + 1), (.56 + k * .1, .03, 0)):
            m.bead((0, 0, 0), (.043, .031, .046), "dough", sides=10)
    for k in range(3):
        with m.part("puff%d" % (k + 1), (.42 + k * .12, .14, 0)):
            puff(m, "flour")
    return m


def oven():
    m = Tool("oven", {"clay": CLAY_, "stone": ROCK2, "dark": ("4b2f2a", "331f1d"), "ember": ("ffb347", "e8742c"), "wood": HONEY, "bun": CRUST, "light": LEMON, "raw": DOUGH}, tris=1500)
    # A clay oven on a stone foot. Its mouth looks to +z, the floor in it is 0.262 high; the origin is on the ground below its middle.
    with m.part("oven", (0, 0, 0)):
        m.cobbles(lambda u, v: (.190 * np.sin(u * 2 * np.pi), .010 + .215 * v, .165 * np.cos(u * 2 * np.pi)), 3, 11, ["stone", "stone", "light"], high=.016, gap=.010)
        m.lathe([(0, 0), (.186, 0), (.186, .226), (.150, .232), (0, .232)], "dark", sides=18, flat=.87)
        m.lathe([(0, .232), (.205, .232), (.212, .244), (.205, .260), (0, .260)], "stone", sides=20, flat=.94)
        # the ledge before the mouth
        m.board((0, .247, .190), (.25, .026, .105), "stone", edge=.008)
        # the dome, open in front: a wall, and round the mouth an arch of bricks
        def dome(u, v):
            a = np.radians(38) + u * np.radians(284)
            q = np.cos(v * np.pi / 2) ** .72
            close = 1.0 - .42 * max(0.0, 1 - abs(u - .5) * 2 * 1.0) * 0
            return (.172 * q * np.sin(a) * close, .258 + .222 * np.sin(v * np.pi / 2) ** .9, .158 * q * np.cos(a))
        m.sheet(dome, 16, 7, "clay", thick=.016, under="dark", crease=80, away=(0, .3, 0))
        def brow(u, v):
            a = np.radians(-38) + u * np.radians(76)
            q = np.cos((.50 + .50 * v) * np.pi / 2) ** .72
            return (.174 * q * np.sin(a), .258 + .222 * np.sin((.50 + .50 * v) * np.pi / 2) ** .9, .160 * q * np.cos(a))
        m.sheet(brow, 6, 4, "clay", thick=.016, under="dark", crease=80, away=(0, .3, 0))
        for k in range(9):
            a = np.pi * (k / 8)
            with m.put((np.cos(a) * .106, .270 + np.sin(a) * .126, .116 - .010 * np.sin(a)), (-10 * np.sin(a), 0, np.degrees(a))):
                m.board((0, 0, 0), (.044, .044, .082), "stone" if k % 2 else "light", edge=.007)
        # the glow in it
        m.poly([(-.092, .262, -.075), (.092, .262, -.075), (.080, .345, -.085), (0, .372, -.085), (-.080, .345, -.085)], [(0, 1, 2, 3, 4)], "ember", away=(0, .3, -1))
        for x, s in ((-.062, 1.0), (-.018, .7), (.060, .9)):
            m.bead((x, .272, -.058), (.026 * s, .018 * s, .022 * s), "ember", sides=7)
        # the chimney, and a cloth and a little pot for show
        m.lathe([(0, .440), (.046, .446), (.040, .520), (.050, .534), (.050, .552), (.036, .552), (.032, .530)], "clay", at=(.018, 0, -.052), sides=12)
        m.lathe([(0, .551), (.034, .5515)], "dark", at=(.018, 0, -.052), sides=10, closed=False)
        # firewood in its foot
        m.spot((0, .110, .1652), .15, .135, "dark", up=(0, 0, 1), sides=12, lift=.016)
        for x, y in ((-.040, .068), (.006, .066), (.046, .070), (-.018, .102), (.030, .106)):
            m.cord([(x, y, .120), (x, y, .196)], [.019, .019], "wood", sides=7, per=1)
    # The peel: its blade is at the origin, the handle goes to +z.
    with m.part("peel", (.50, .05, 0)):
        m.cut([(-.052, .040), (-.060, .010), (-.056, -.036), (-.034, -.056), (.034, -.056), (.056, -.036), (.060, .010), (.052, .040), (.016, .062), (-.016, .062)], .009, "wood", turn=(90, 0, 0), edge=.003)
        m.cord([(0, 0, .050), (0, .003, .19), (0, .001, .345)], [.0092, .0082, .0100], "wood", sides=7, per=2)
        m.bead((0, .001, .350), (.0125, .0125, .0105), "stone", sides=8)
    spots = ((-.026, 0, .012), (.028, 0, .014), (.002, 0, -.030))
    with m.part("raw", (.50, .16, 0)):
        for at in spots:
            bun(m, at, .82, "raw", "light")
    with m.part("buns", (.50, .24, 0)):
        for at in spots:
            bun(m, at, .92)
    with m.part("one", (.64, .16, 0)):
        bun(m, (0, -.016, 0), 1.0)
    for k in range(3):
        with m.part("steam%d" % (k + 1), (.62 + k * .07, .24, 0)):
            wisp(m, "light")
    return m


def sack():
    m = Tool("sack", {"sack": ("e6d3a0", "bfa46c"), "string": RED, "mark": TURF, "flour": FLOUR, "seam": ("c9ae76", "a1854f")}, tris=1500, cell=.008)
    # A sack of flour that lies in the arms like a pillow with two ears; its origin is its middle, it stands along y.
    with m.part("sack", (0, .12, 0)):
        def side(u, v):
            a = u * 2 * np.pi
            y = -.098 + .176 * v
            q = (1 - abs(2 * v - 1) ** 3.4) ** .5
            q = max(q, .30 + .10 * (v < .5))
            r = .078 * q * (1 + .035 * np.sin(3 * a + v * 6) + .02 * np.sin(7 * a))
            return (np.sin(a) * r * 1.12, y + .010 * np.cos(2 * a) * (v < .3), np.cos(a) * r * .92)
        m.sheet(side, 18, 9, "sack", thick=.004, under=False, rim=False, crease=80, away=(0, 0, 0))
        m.lathe([(0, -.100), (.034, -.099), (0, -.094)], "sack", sides=12)
        m.lathe([(.024, .070), (.0285, .076), (.0285, .082), (.024, .088)], "string", sides=12, flat=.9)
        # its frilled mouth above the string
        def frill(u, v):
            a = u * 2 * np.pi
            r = .021 + .032 * v ** 1.3 + .006 * v * np.sin(6 * a)
            return (np.sin(a) * r * 1.2, .084 + .040 * v + .005 * v * np.cos(5 * a), np.cos(a) * r * .8)
        m.sheet(frill, 18, 2, "sack", thick=.004, under="seam", crease=80, away=(0, 0, 0))
        m.cord([(.022, .078, .024), (.040, .058, .058), (.034, .030, .074)], [.0034, .0034, .0030], "string", sides=5, per=3)
        # an ear of wheat painted on both sides
        for s in (-1, 1):
            z = s * .0725
            m.ribbon([(0, -.050, z), (.002, -.014, z * 1.03), (0, .030, z)], .0056, "mark", up=(0, 0, s), per=2, lift=.002)
            for k in range(4):
                for e in (-1, 1):
                    m.spot((e * .0105, -.012 + k * .0125, z * 1.02), .0090, .0150, "mark", up=(0, 0, s), along=(1, -.6 * e, 0), sides=7, lift=.002)
        # a patch
        m.pillow([(.050, -.066, .052), (.076, -.062, .028), (.080, -.030, .030), (.054, -.032, .058)], .004, "seam")
    for k in range(3):
        with m.part("puff%d" % (k + 1), (.26 + k * .13, .10, 0)):
            puff(m, "flour")
    return m


# ------------------------------------------------------------ garden and yard

def can():
    m = Tool("can", {"can": TURF, "brass": BRASS, "water": SKY, "leaf": WILLOW, "red": RED, "yellow": YELLOW, "rose": ROSE, "white": LEMON}, tris=1200)
    # The can: its origin is the top of the handle, where the paw is; the spout points to -z.
    with m.part("can", (0, .20, 0)):
        with m.put((0, -.118, .010)):
            m.lathe([(0, -.052), (.050, -.052), (.054, -.046), (.0520, .000), (.0490, .038), (.0510, .044), (.0460, .046), (.0440, .036)], "can", sides=16)
            m.lathe([(.0525, -.036), (.0552, -.030), (.0530, -.024)], "brass", sides=16, closed=False)
            m.lathe([(.0445, .034), (0, .0345)], "water", sides=12, closed=False)
            m.cord([(0, -.030, -.046), (0, -.006, -.088), (0, .040, -.124), (0, .056, -.142)], [.0170, .0125, .0095, .0090], "can", sides=8, per=3)
            m.lathe([(.0095, 0), (.0230, .022), (.0245, .029), (0, .032)], "brass", at=(0, .054, -.139), turn=(-52, 0, 0), sides=12)
            m.cord([(0, .040, -.040), (0, .098, -.030), (0, .118, -.004), (0, .100, .034), (0, .034, .050)], [.0062, .0072, .0080, .0074, .0060], "brass", sides=6, per=4)
            m.spot((.0535, .004, 0), .040, .030, "white", up=(1, 0, 0), along=(0, 0, 1), sides=9)
            m.spot((-.0535, .004, 0), .040, .030, "white", up=(-1, 0, 0), along=(0, 0, 1), sides=9)
    for k in range(7):
        with m.part("drop%d" % (k + 1), (.14 + k * .03, .04, 0)):
            m.lathe([(0, -.0085), (.0062, -.0055), (.0068, -.0005), (.0030, .0085), (0, .0150)], "water", sides=7, crease=80)
    # Three flowers, each from its foot. The heads are parts of their own: they lift.
    for k, (paint, eye, high, n) in enumerate((("red", "yellow", .150, 7), ("yellow", "red", .175, 8), ("rose", "yellow", .140, 6))):
        with m.part("stalk%d" % (k + 1), (.16 + k * .10, .10, 0)):
            m.cord([(0, 0, 0), (.004, high * .5, 0), (0, high, 0)], [.0056, .0048, .0044], "leaf", sides=6, per=2)
            for s, y, long in ((-1, .20, .062), (1, .34, .056), (1, .06, .050), (-1, .02, .046)):
                m.leaf((0, high * y, 0), (s * long, high * y + .026, .018 * s), .026, "leaf", bow=.25)
        with m.part("bloom%d" % (k + 1), (.46 + k * .10, .10, 0)):
            m.bloom((0, .004, 0), .082, paint, eye, petals=n, cup=.22, turn=(-32, 0, 0))
            m.bead((0, -.002, 0), (.0100, .0085, .0100), "leaf", sides=7)
    return m


def feed():
    m = Tool("feed", {"straw": WICKER, "straw2": WICKER2, "grain": YELLOW, "cloth": RED, "white": LEMON}, tris=900)
    # A basket with a high handle: its origin is the middle of the handle, where it hangs from the arm.
    with m.part("basket", (0, .16, 0)):
        with m.put((0, -.128, 0)):
            m.wicker([(.044, 0), (.054, .020), (.060, .044), (.058, .056)], "straw", "straw2", sides=18, rows=5, flat=.82)
            m.lathe([(0, .002), (.046, .002)], "straw2", sides=14, flat=.82, closed=False)
            m.hoop((0, .056, 0), .0585, .0062, "straw2", sides=18, round_=5)
            m.cord([(-.057, .050, 0), (-.052, .096, 0), (-.026, .122, 0), (0, .128, 0), (.026, .122, 0), (.052, .096, 0), (.057, .050, 0)], [.0060, .0058, .0062, .0066, .0062, .0058, .0060], "straw2", sides=6, per=3)
            m.lathe([(.054, .046), (.036, .054), (0, .058)], "grain", sides=12, flat=.86, closed=False)
            for k in range(9):
                a = k * 2.4
                m.bead((np.sin(a) * .010 * (1 + k * .38), .058 - .0010 * k, np.cos(a) * .008 * (1 + k * .38)), (.0062, .0042, .0046), "grain", turn=(0, k * 40, 0), sides=5)
            def rag(u, v):
                a = (u - .5) * 1.2 + np.pi
                r = .059 + .008 * v
                return (np.sin(a) * r, .060 - .034 * v * (1 - .9 * abs(2 * u - 1)) , np.cos(a) * r * .84)
            m.sheet(rag, 6, 2, lambda i, j: "cloth" if (i + j) % 2 else "white", thick=.003)
    for k in range(9):
        with m.part("grain%d" % (k + 1), (.12 + k * .025, .02, 0)):
            m.bead((0, 0, 0), (.0068, .0052, .0095), "grain", sides=6)
    return m


def laundry():
    m = Tool("laundry", {"wood": WOOD2, "rope": ROPE, "straw": WICKER, "straw2": WICKER2, "red": RED, "white": WHITE, "blue": DENIM, "yellow": YELLOW}, tris=1200)
    # Two posts with a line between them, 0.60 high. The origin is on the ground under the middle of the line.
    with m.part("line", (0, 0, 0)):
        for s in (-1, 1):
            m.cord([(s * .425, 0, 0), (s * .418, .32, .002), (s * .428, .655, 0)], [.0165, .0135, .0125], "wood", sides=7, per=2)
            m.bead((s * .428, .662, 0), (.0190, .0150, .0190), "red", sides=9)
            m.cord([(s * .424, .604, .012), (s * .440, .600, 0), (s * .424, .600, -.012), (s * .410, .604, 0)], .0045, "rope", sides=5, per=2)
            m.cord([(s * .427, .600, 0), (s * .520, .30, .01), (s * .575, .012, 0)], .0032, "rope", sides=4, per=1)
            m.cord([(s * .572, 0, 0), (s * .586, .050, 0)], .0085, "wood", sides=6, per=1)
        m.cord([(-.424, .604, 0), (-.22, .580, 0), (0, .572, 0), (.22, .580, 0), (.424, .604, 0)], .0040, "rope", sides=5, per=3)
    with m.part("basket", (.80, 0, 0)):
        m.wicker([(.070, 0), (.084, .030), (.092, .074), (.088, .088)], "straw", "straw2", sides=20, rows=5, flat=.80)
        m.hoop((0, .088, 0), .089, .0075, "straw2", sides=20, round_=5)
        for s in (-1, 1):
            m.cord([(s * .088, .080, -.020), (s * .114, .100, -.012), (s * .114, .100, .012), (s * .088, .080, .020)], .0060, "straw2", sides=5, per=2)
        for x, z, p, r in ((-.030, .010, "white", .050), (.030, -.012, "blue", .048), (.004, .024, "yellow", .038), (.006, -.022, "red", .036)):
            m.bead((x, .080, z), (r, r * .62, r * .84), p, sides=9)

    def peg(x):
        m.board((x, .004, .0075), (.0100, .036, .0055), "wood", edge=.0015, plain=True)
        m.board((x, .004, -.0075), (.0100, .036, .0055), "wood", edge=.0015, plain=True)
    # What hangs on it, each from the middle of its upper edge.
    with m.part("socks", (1.02, .20, 0)):
        for s, turn in ((-1, 5), (1, -4)):
            with m.put((s * .033, 0, 0), (0, 0, turn)):
                line = [(-.017, 0), (.017, 0), (.016, -.052), (.022, -.066), (.046, -.074), (.050, -.090), (.036, -.100), (.002, -.098), (-.014, -.084), (-.017, -.056)]
                m.cut(line, .014, "red", edge=.005)
                m.cut([(-.0185, .001), (.0185, .001), (.0180, -.015), (-.0180, -.015)], .0165, "white", edge=.004)
                m.spot((.040, -.087, .0076), .018, .020, "white", up=(0, 0, 1), sides=7)
                m.spot((.040, -.087, -.0076), .018, .020, "white", up=(0, 0, -1), sides=7)
                peg(0)
    with m.part("towel", (1.22, .20, 0)):
        def cloth(u, v):
            x = (u - .5) * .150
            return (x, -.176 * v, .008 * np.sin(u * 8 + 1) * (.3 + v) - .010 * v * (1 - (2 * u - 1) ** 2))
        m.sheet(cloth, 8, 8, lambda i, j: "blue" if j in (1, 6) else "white" if (i + j) % 2 or j in (0, 7) else "blue", thick=.005)
        for s in (-1, 1):
            peg(s * .060)
    with m.part("shirt", (1.44, .20, 0)):
        line = [(-.048, 0), (-.018, -.004), (0, -.016), (.018, -.004), (.048, 0), (.092, -.034), (.074, -.064), (.052, -.050), (.056, -.142), (0, -.148), (-.056, -.142), (-.052, -.050), (-.074, -.064), (-.092, -.034)]
        m.cut(line, .015, "yellow", edge=.005)
        for s in (-1, 1):
            z = s * .0082
            # a fish on the breast
            with m.put((0, -.080, z)):
                m.spot((-.006, 0, 0), .040, .026, "red", up=(0, 0, s), sides=9)
                m.poly([(.010, 0, .001 * s), (.028, .013, .001 * s), (.028, -.013, .001 * s)], [(0, 1, 2)], "red", away=(0, 0, -s))
            m.ribbon([(-.054, -.132, z), (0, -.138, z), (.054, -.132, z)], .0075, "white", up=(0, 0, s), pointed=False, per=2)
            peg(s * .042)
    return m


def tray():
    m = Tool("tray", {"brass": BRASS, "white": WHITE, "red": RED, "cocoa": COCOA, "cake": ("f2d9a0", "cda766"), "cream": ("fff4e6", "ecd3bd"), "cloth": TURF, "steam": ("fffdf0", "e8dfc2")}, tris=1100)
    with m.part("tray", (0, .03, 0)):
        m.lathe([(0, -.006), (.076, -.006), (.090, .004), (.094, .011), (.089, .011), (.076, .001), (0, .001)], "brass", sides=22)
        m.lathe([(.055, .0016), (.063, .0020), (.067, .0016)], "white", sides=20, closed=False)
    with m.part("cup", (.20, .03, 0)):
        m.lathe([(0, .001), (.028, .001), (.038, .007), (.036, .009), (.024, .005), (0, .005)], "white", sides=14)
        m.lathe([(0, .006), (.015, .006), (.024, .018), (.028, .040), (.0245, .040), (.022, .030), (0, .030)], "red", sides=14)
        m.lathe([(.0240, .034), (0, .0345)], "cocoa", sides=10, closed=False)
        m.cord([(.025, .034, 0), (.041, .032, 0), (.040, .018, 0), (.022, .015, 0)], .0040, "red", sides=5, per=3)
    with m.part("cake", (.34, .03, 0)):
        # a slice of cake with a strawberry
        m.lathe([(0, .001), (.034, .001), (.042, .006), (.030, .005), (0, .005)], "white", sides=14)
        tri = [(-.026, .024), (.026, .024), (.022, .030), (-.022, .030), (0, -.032)]
        tri = [(0, -.032), (.027, .024), (0, .031), (-.027, .024)]
        for y, h, p in ((.0125, .013, "cake"), (.0215, .005, "cream"), (.0300, .012, "cake"), (.0390, .007, "cream")):
            m.cut([(x, -z) for x, z in tri], h, p, at=(0, y, 0), turn=(-90, 0, 0), edge=.0015)
        m.lathe([(0, .040), (.010, .044), (.0125, .052), (.006, .064), (0, .066)], "red", at=(0, 0, .008), sides=9)
        m.bead((0, .065, .008), (.0070, .0024, .0070), "cloth", sides=6)
    with m.part("napkin", (.48, .10, 0)):
        # it hangs over an arm that goes along x
        def fn(u, v):
            a = (v - .5) * 2
            s = abs(a)
            y = .017 - max(0.0, s - .16) * .110 + .006 * np.sin(u * 9) * s
            return ((u - .5) * .070, y, np.sign(a) * min(s, .16) / .16 * .0195 + np.sign(a) * .010 * s)
        m.sheet(fn, 5, 14, lambda i, j: "cloth" if j in (1, 12) else "white", thick=.0035)
    for k in range(3):
        with m.part("steam%d" % (k + 1), (.58 + k * .07, .02, 0)):
            wisp(m, "steam")
    return m


def wares():
    m = Tool("wares", {"red": RED, "leaf": LEAF, "brass": BRASS, "white": LEMON, "fish": DENIM, "crust": CRUST, "cheese": YELLOW, "wood": WOOD2}, tris=1100)
    with m.part("apple", (0, .05, 0)):
        m.lathe([(0, -.028), (.014, -.034), (.030, -.024), (.038, -.002), (.034, .018), (.020, .029), (.008, .027), (0, .021)], "red", sides=13, crease=80)
        m.tube([(0, .020, 0), (.003, .034, 0), (.010, .044, .002)], .0030, "wood", sides=5, per=2)
        m.leaf((.004, .036, 0), (.036, .046, .006), .022, "leaf", bow=.2)
        m.spot((-.016, .012, -.0310), .012, .016, "white", up=(-.45, .3, -.85), sides=7, lift=.002)
    with m.part("fish", (.14, .05, 0)):
        m.cut(fish_outline(.130, .066, 13), .030, "fish", edge=.012)
        m.cut([(.050, .004), (.092, .036), (.098, .030), (.084, 0), (.098, -.030), (.092, -.036), (.050, -.004)], .010, "fish", edge=.003)
        for s in (-1, 1):
            m.spot((-.040, .008, s * .0152), .016, .016, "white", up=(0, 0, s), sides=8)
            m.spot((-.041, .008, s * .0164), .008, .009, "wood", up=(0, 0, s), sides=7)
            m.ribbon([(-.022, .022, s * .0152), (-.016, 0, s * .0156), (-.022, -.022, s * .0152)], .0046, "white", up=(0, 0, s), per=2, lift=.002)
            for x in (.004, .022, .040):
                m.spot((x, .004, s * .0155), .012, .018, "white", up=(0, 0, s), sides=7, lift=.001)
    with m.part("loaf", (.30, .05, 0)):
        m.lathe([(0, -.062), (.018, -.056), (.030, -.034), (.033, 0), (.030, .034), (.018, .056), (0, .062)], "crust", turn=(0, 0, 90), sides=11, flat=.86, crease=80)
        for k in range(4):
            x = -.033 + k * .022
            for s in (-1, 1):
                m.ribbon([(x - .008, .010, s * .0255), (x, .024, s * .0165), (x + .006, .031, 0)], .0070, "white", up=(0, .6, s), per=2, lift=.004)
    with m.part("cheese", (.45, .05, 0)):
        m.cut([(-.052, -.026), (.046, -.026), (.046, .020), (-.052, -.004)], .050, "cheese", edge=.005)
        for x, y, r in ((-.014, -.012, .011), (.018, .004, .015), (.030, -.016, .009)):
            for s in (-1, 1):
                m.spot((x, y, s * .0252), r, r, "crust", up=(0, 0, s), sides=8)
    # Scales: the paw holds the ring at the origin, the beam tips about it, a pan hangs from either end.
    with m.part("beam", (.62, .16, 0)):
        m.hoop((0, .010, 0), .0110, .0030, "brass", turn=(90, 0, 0), sides=12, round_=5)
        m.cord([(0, 0, 0), (0, -.034, 0)], .0042, "brass", sides=6, per=1)
        m.cord([(-.090, -.040, 0), (-.045, -.032, 0), (0, -.036, 0), (.045, -.032, 0), (.090, -.040, 0)], [.0034, .0050, .0072, .0050, .0034], "brass", sides=6, per=2)
        m.bead((0, -.036, 0), (.0105, .0105, .0085), "red", sides=8)
    for k in range(2):
        with m.part("pan%d" % (k + 1), (.86 + k * .13, .12, 0)):
            for a in (0.5, 2.6, 4.7):
                m.tube([(0, 0, 0), (np.sin(a) * .036, -.080, np.cos(a) * .036)], .0013, "wood", sides=3, per=1)
            m.lathe([(0, -.094), (.026, -.091), (.040, -.080), (.037, -.079), (.024, -.087), (0, -.089)], "brass", sides=14)
            if k == 1:
                m.lathe([(0, -.090), (.0125, -.089), (.0135, -.070), (.0060, -.066), (.0085, -.058), (0, -.054)], "brass", sides=9)
    with m.part("star", (1.14, .06, 0)):
        # a star biscuit with icing
        pts = [(np.sin(k * np.pi / 5) * (.050 if k % 2 == 0 else .027), np.cos(k * np.pi / 5) * (.050 if k % 2 == 0 else .027)) for k in range(10)]
        m.cut(pts, .018, "crust", edge=.005)
        for s in (-1, 1):
            m.cut([(x * .72, y * .72) for x, y in pts], .022, "white", edge=.002)
            for k in range(5):
                a = k * 2 * np.pi / 5
                m.spot((np.sin(a) * .020, np.cos(a) * .020, s * .0112), .008, .008, "red" if k % 2 else "cheese", up=(0, 0, s), sides=6, lift=.002)
    with m.part("lamp", (1.30, .06, 0)):
        # a paper lantern
        m.lathe([(0, -.034), (.020, -.034), (.036, -.018), (.041, 0), (.036, .018), (.020, .034), (0, .034)], "cheese", sides=14)
        for y, r in ((-.018, .0365), (0, .0415), (.018, .0365)):
            m.hoop((0, y, 0), r, .0022, "red", sides=14, round_=4)
        for y in (-.036, .036):
            m.lathe([(0, y - .004), (.022, y - .004), (.022, y + .004), (0, y + .004)], "wood", sides=10)
        m.cord([(0, -.040, 0), (0, -.066, 0)], [.0030, .0065], "red", sides=6, per=1)
        m.hoop((0, .049, 0), .010, .0016, "wood", turn=(90, 0, 0), sides=10, round_=4)
    with m.part("cone", (1.46, .06, 0)):
        # an ice cream
        m.lathe([(0, -.058), (.006, -.054), (.026, .004), (.022, .006)], "crust", sides=10, closed=False)
        m.bead((0, .016, 0), (.030, .027, .030), "white", sides=12)
        m.bead((.004, .040, 0), (.023, .021, .023), "red", sides=11)
        m.bead((.006, .062, 0), (.0075, .0075, .0075), "leaf", sides=7)
    return m


# ------------------------------------------------------------ shore and camp

def rod():
    m = Tool("rod", {"cane": ("d9b468", "ab8440"), "wrap": RED, "white": WHITE, "fish": DENIM, "boot": TURF, "water": ("e8fbf4", "b9dcd6"), "dark": COFFEE, "cork": WOOD2}, tris=1000)
    # The rod: its thick end is at the origin, it goes up. The upper part bends about its foot.
    with m.part("rod", (0, 0, 0)):
        m.cord([(0, -.030, 0), (0, .040, 0), (0, .110, 0)], [.0105, .0120, .0095], "cork", sides=8, per=2)
        m.bead((0, -.032, 0), (.0125, .0095, .0125), "wrap", sides=8)
        m.cord([(0, .110, 0), (0, .230, 0), (0, .350, 0)], [.0070, .0062, .0056], "cane", sides=7, per=2)
        for y in (.112, .230, .346):
            m.lathe([(.0060, y - .008), (.0088, y - .005), (.0088, y + .005), (.0060, y + .008)], "wrap", sides=8, closed=False)
    with m.part("tip", (.10, 0, 0)):
        m.cord([(0, 0, 0), (0, .10, 0), (0, .20, 0), (0, .30, 0)], [.0056, .0048, .0038, .0026], "cane", sides=6, per=2)
        for y in (.15, .296):
            m.hoop((0, y, .006), .0050, .0014, "dark", turn=(90, 0, 0), sides=8, round_=4)
    with m.part("thread", (.16, 0, 0)):
        m.cord([(0, 0, 0), (0, .5, 0), (0, 1, 0)], .0015, "white", sides=3, per=1)
    with m.part("float", (.22, .03, 0)):
        m.lathe([(0, -.022, "white"), (.011, -.014), (.0155, -.002), (.0150, .002, "wrap"), (.010, .012), (.0032, .018), (.0028, .036), (0, .038)], sides=10)
    with m.part("fish", (.32, .06, 0)):
        # a very small fish that hangs by its mouth: nose up
        with m.put((0, -.036, 0), (0, 0, -90)):
            m.cut(fish_outline(.072, .036, 11), .017, "fish", edge=.006)
            m.cut([(.026, .002), (.052, .021), (.047, 0), (.052, -.021), (.026, -.002)], .006, "fish", edge=.002)
            for e in (-1, 1):
                m.spot((-.021, .004, e * .0088), .012, .012, "white", up=(0, 0, e), sides=8)
                m.spot((-.021, .004, e * .0098), .006, .006, "dark", up=(0, 0, e), sides=6)
                m.spot((.004, -.004, e * .0088), .022, .012, "white", up=(0, 0, e), sides=7, lift=.0008)
    with m.part("boot", (.46, .10, 0)):
        # an old rubber boot; it hangs by the rim
        with m.put((0, -.055, 0), (0, 0, 22)):
            m.lathe([(0, -.045, "boot"), (.022, -.045), (.024, -.010), (.026, .042), (.0295, .046, "white"), (.0295, .052), (.024, .052, "dark"), (.020, .020), (0, .018)], at=(-.012, 0, 0), sides=13, flat=.86)
            m.bead((.012, -.034, 0), (.040, .0185, .0215), "boot", sides=12)
            m.cut([(-.040, -.012), (.050, -.010), (.054, .006), (.040, .016), (-.036, .014)], .012, "dark", at=(-.002, -.050, 0), turn=(90, 0, 0), edge=.003)
    for k in range(2):
        with m.part("ring%d" % (k + 1), (.60 + k * .13, .01, 0)):
            m.hoop((0, 0, 0), .050, .0034, "water", sides=20, round_=4, flat=.5)
    for k in range(4):
        with m.part("drop%d" % (k + 1), (.86 + k * .03, .03, 0)):
            m.lathe([(0, -.0085), (.0062, -.0055), (.0068, -.0005), (.0030, .0085), (0, .0150)], "water", sides=7, crease=80)
    return m


def sausage():
    m = Tool("sausage", {"stick": WOOD2, "meat": ("c9573a", "933a2a"), "light": ROCK, "black": ("4b3530", "33211f"), "flame": YELLOW, "ember": GINGER, "log": WOOD3, "steam": ("fffdf0", "e8dfc2")}, tris=1300)
    # A peeled stick, the paws hold it at the origin; its tip is 0.40 further up.
    with m.part("stick", (0, .05, 0)):
        m.cord([(0, -.060, 0), (.003, .08, 0), (-.003, .22, .002), (.002, .400, 0)], [.0092, .0084, .0070, .0036], "stick", sides=7, per=2)
        m.tube([(.002, .10, 0), (.016, .125, .004)], .0035, "stick", sides=5, per=1)
    # The sausage in two halves, each from its middle out; the stick runs through it.
    for name, sign, paint in (("inner", -1, "meat"), ("outer", 1, "meat"), ("burnt", 1, "black")):
        with m.part(name, ({"inner": .10, "outer": .18, "burnt": .26}[name], .08, 0)):
            m.lathe([(0, 0), (.0205, 0), (.0215, sign * .020), (.0190, sign * .044), (.0105, sign * .058), (0, sign * .062)][::sign], paint, sides=11, crease=80)
            for a in (0.4, 2.5, 4.6):
                w = np.array([np.sin(a), 0, np.cos(a)])
                m.ribbon([w * .0212 + (0, sign * .006, 0), w * .0218 + (0, sign * .020, 0), w * .0202 + (0, sign * .036, 0)], .0062, "ember", up=w, per=2, lift=.002)
    with m.part("blaze", (.34, .02, 0)):
        m.cord([(0, 0, 0), (.006, .024, 0), (-.005, .050, .002), (.003, .078, 0)], [.010, .020, .013, .001], "flame", sides=7, per=3)
        m.cord([(0, 0, -.009), (.002, .020, -.012), (0, .042, -.008)], [.007, .012, .001], "ember", sides=6, per=2)
    with m.part("fire", (.56, 0, 0)):
        for k, turn in enumerate((10, 72, 131)):
            with m.put((0, .020 + (k % 2) * .012, 0), (0, turn, (-4, 5, 3)[k])):
                m.cord([(-.098, 0, 0), (.098, 0, 0)], [.0190, .0165], "log", sides=7, per=1)
                for e in (-1, 1):
                    m.spot((e * .0985, 0, 0), .029, .029, "stick", up=(e, 0, 0), along=(0, 0, 1), sides=7, lift=.0045)
        for k in range(9):
            a = k / 9 * 2 * np.pi
            m.pebble((np.sin(a) * .138, .014, np.cos(a) * .138), (.036, .024 + .004 * (k % 2), .030), "light", sides=8)
    for k in range(3):
        with m.part("flame%d" % (k + 1), (.80 + k * .09, 0, 0)):
            high = (.150, .118, .100)[k]
            m.cord([(0, 0, 0), (.006, high * .34, 0), (-.006, high * .70, 0), (.004, high, 0)], [.020, .036, .020, .001], "flame", sides=7, per=3)
            m.cord([(0, .002, -.017), (.002, high * .26, -.022), (0, high * .56, -.015)], [.012, .022, .001], "ember", sides=6, per=2)
    for k in range(3):
        with m.part("steam%d" % (k + 1), (.10 + k * .08, .30, 0)):
            wisp(m, "steam")
    return m


def bath():
    m = Tool("bath", {"wood": HONEY, "band": BRASS, "leaf": LEAF, "leaf2": WILLOW, "water": SKY, "steam": ("fffdf0", "e8e2cf"), "dark": WOOD3}, tris=1300)
    # A bucket of staves; a ladle held at the origin, its bowl to -z; a birch whisk held at the origin, leaves up.
    with m.part("bucket", (0, 0, 0)):
        for k in range(12):
            a = k / 12 * 2 * np.pi
            with m.put((np.sin(a) * .060, .052, np.cos(a) * .060), (0, np.degrees(a), 0)):
                m.board((0, 0, 0), (.0325, .104 + .004 * (k % 2), .010), "wood" if k % 3 else "dark", edge=.003, plain=True)
        for y in (.026, .080):
            m.lathe([(.0655, y - .006), (.0682, y), (.0655, y + .006)], "band", sides=18, closed=False)
        m.lathe([(0, .008), (.058, .008)], "dark", sides=12, closed=False)
        m.lathe([(.058, .088), (0, .0885)], "water", sides=14, closed=False)
        m.cord([(-.066, .098, 0), (-.052, .142, 0), (0, .162, 0), (.052, .142, 0), (.066, .098, 0)], .0050, "band", sides=5, per=3)
    with m.part("ladle", (.20, .05, 0)):
        m.cord([(0, 0, .060), (0, .003, 0), (0, .002, -.100), (0, -.008, -.156)], [.0080, .0072, .0066, .0070], "dark", sides=7, per=2)
        m.lathe([(0, -.020), (.022, -.018), (.032, .004), (.031, .014), (.0275, .012), (.021, -.008), (0, -.010)], "wood", at=(0, -.004, -.184), sides=13)
        m.lathe([(.027, .006), (0, .0065)], "water", at=(0, -.004, -.184), sides=11, closed=False)
    with m.part("whisk", (.36, .05, 0)):
        m.cord([(0, -.045, 0), (0, .02, 0), (0, .06, 0)], [.0110, .0125, .0140], "dark", sides=8, per=2)
        m.lathe([(.0135, .034), (.0165, .040), (.0135, .046)], "band", sides=9, closed=False)
        rng = m.rng
        for k in range(46):
            q = (k + .5) / 46
            y = .058 + .135 * q
            a = k * 2.39996
            r = .016 + .036 * np.sin(np.pi * min(1.0, .15 + q * .80)) * rng.uniform(.7, 1.05)
            root = (np.sin(a) * r * .45, y - .018, np.cos(a) * r * .45 * .55)
            m.leaf(root, (np.sin(a) * r * 1.25, y + .026, np.cos(a) * r * 1.25 * .55), .034, "leaf" if k % 3 else "leaf2", bow=.12, up=(np.sin(a), .3, np.cos(a)))
    for k in range(4):
        with m.part("drop%d" % (k + 1), (.50 + k * .03, .03, 0)):
            m.lathe([(0, -.0085), (.0062, -.0055), (.0068, -.0005), (.0030, .0085), (0, .0150)], "water", sides=7, crease=80)
    for k in range(4):
        with m.part("cloud%d" % (k + 1), (.66 + k * .12, .05, 0)):
            puff(m, "steam", 1.1)
    return m


# ------------------------------------------------------------ night

def scope():
    m = Tool("scope", {"brass": BRASS, "tube": RED, "wood": HONEY, "dark": COFFEE, "glass": SKY, "white": LEMON}, tris=1200)
    # The tripod stands on the ground under its head, which is 0.60 above; the tube turns there and looks to -z.
    with m.part("tripod", (0, 0, 0)):
        for a in (0.55, np.pi - .55, 1.5 * np.pi):
            x, z = np.cos(a), -np.sin(a)
            m.beam([(x * .165, 0, z * .165), (x * .090, .30, z * .090), (x * .022, .560, z * .022)], [.017, .019, .016], .013, "wood", across=(-z, 0, x), edge=.004)
            m.bead((x * .165, .006, z * .165), (.0125, .0080, .0125), "dark", sides=8)
            m.beam([(x * .090, .30, z * .090), (0, .27, 0)], .0070, .0050, "brass", plain=True)
        m.lathe([(0, .535), (.026, .538), (.031, .556), (.024, .570), (.012, .576), (.010, .592), (0, .596)], "brass", sides=14)
    with m.part("tube", (.40, .10, 0)):
        with m.put((0, 0, 0), (-90, 0, 0)):
            m.lathe([(0, -.146, "dark"), (.0110, -.146), (.0165, -.143, "brass"), (.0165, -.128), (.0115, -.122), (.0115, -.096), (.0205, -.090), (.0205, -.080, "tube"), (.0205, .050, "brass"),
                     (.0270, .056), (.0285, .070, "tube"), (.0285, .176, "brass"), (.0330, .182), (.0330, .200), (.0285, .202, "glass"), (0, .198)], sides=16)
            for y in (-.030, .012):
                m.lathe([(.0208, y - .005), (.0225, y), (.0208, y + .005)], "brass", sides=14, closed=False)
        m.cord([(.016, -.012, .030), (.034, -.016, .030)], .0050, "brass", sides=6, per=1)
        m.bead((.037, -.016, .030), (.0060, .0115, .0115), "brass", sides=9)
        for k in range(5):
            a = k / 5 * 2 * np.pi
            m.spot((np.sin(a) * .0288, np.cos(a) * .0288, -.123), .015, .015, "white", up=(np.sin(a), np.cos(a), 0), along=(0, 0, 1), sides=5)
    # What it leaves round the eye: a black ring, seen from the middle of the head.
    with m.part("ring", (.62, .10, 0)):
        m.hoop((.047, .000, -.1075), .0400, .0052, "dark", turn=(90, -20, 0), sides=18, round_=5)
    with m.part("star", (.80, .10, 0)):
        t = np.arange(10) / 10 * 2 * np.pi
        m.cut([(float(np.sin(a) * (.030 if k % 2 == 0 else .013)), float(np.cos(a) * (.030 if k % 2 == 0 else .013))) for k, a in enumerate(t)][::-1], .010, "white", edge=.003)
    return m


def snore():
    m = Tool("snore", {"bubble": ("d9f2ee", "a5cfd0"), "shine": WHITE, "z": LEMON, "wing": YELLOW, "body": COFFEE}, tris=700)
    with m.part("bubble", (0, .05, 0)):
        m.bead((0, 0, -.030), (.030, .030, .030), "bubble", sides=14)
        m.spot((-.012, .017, -.0520), .012, .016, "shine", up=(-.4, .55, -.75), sides=7, lift=.001)
    for k in range(3):
        with m.part("z%d" % (k + 1), (.12 + k * .10, .05, 0)):
            w, h, b = .026, .030, .0095
            m.cut([(-w, h), (w, h), (w, h - b), (-w + b * 1.7, -h + b), (w, -h + b), (w, -h), (-w, -h), (-w, -h + b), (w - b * 1.7, h - b), (-w, h - b)][::-1], .010, "z", edge=.002)
    return m


# ------------------------------------------------------------ games, toys, cat things

def chess():
    m = Tool("chess", {"wood": HONEY, "leg": WOOD3, "light": LEMON, "red": RED, "white": WHITE, "dark": WOOD}, tris=1300)
    # A little round table on one foot; its top is 0.205 high. The board turns on it, about the origin of its part.
    with m.part("table", (0, 0, 0)):
        m.lathe([(0, .178), (.150, .180), (.165, .188), (.165, .199), (.158, .205), (0, .205)], "wood", sides=24)
        m.lathe([(.020, .026), (.016, .060), (.028, .100), (.017, .130), (.024, .178)], "leg", sides=12, closed=False)
        for k in range(3):
            a = k / 3 * 2 * np.pi + .4
            m.cord([(0, .050, 0), (np.sin(a) * .060, .034, np.cos(a) * .060), (np.sin(a) * .118, .008, np.cos(a) * .118)], [.018, .014, .012], "leg", sides=7, per=3)
    with m.part("board", (.42, .02, 0)):
        m.board((0, .006, 0), (.222, .012, .222), "leg", edge=.004)
        c = .034
        for i in range(6):
            for j in range(6):
                x, z = (i - 2.5) * c, (j - 2.5) * c
                h = c * .5
                m.poly([(x - h, .0128, z - h), (x - h, .0128, z + h), (x + h, .0128, z + h), (x + h, .0128, z - h)], [(0, 1, 2, 3)], "light" if (i + j) % 2 else "dark", away=(0, -1, 0))
    # The pieces: four white ones and four red ones, each on its foot.
    for side, paint in enumerate(("white", "red")):
        for k in range(4):
            with m.part("%s%d" % (paint, k), (.62 + k * .06, .02, .06 * side)):
                m.lathe([(0, 0), (.0125, .001), (.0125, .005), (.0085, .009), (.0060, .020), (.0075, .026 + .006 * (k > 1))], paint, sides=10, closed=False)
                if k < 2:
                    m.bead((0, .031, 0), (.0088, .0088, .0088), paint, sides=9)
                elif k == 2:
                    # the king has a crown of cat ears
                    m.lathe([(.0075, .030), (.0115, .040), (.0105, .043), (0, .044)], paint, sides=9)
                    for e in (-1, 1):
                        m.lathe([(.0052, 0), (0, .013)], paint, at=(e * .0062, .042, 0), turn=(0, 0, -12 * e), sides=5, closed=False)
                else:
                    # a fish instead of a horse
                    with m.put((0, .043, 0), (0, 0, -62)):
                        m.cut(fish_outline(.032, .017, 9), .010, paint, edge=.003)
                        m.cut([(.011, 0), (.023, .009), (.021, 0), (.023, -.009)], .005, paint, edge=.001)
    return m


def kite():
    m = Tool("kite", {"red": RED, "yellow": YELLOW, "white": LEMON, "wood": HONEY, "blue": TURF, "dark": COFFEE}, tris=800)
    # The kite: its middle is the origin, it looks to +z, up is y.
    with m.part("kite", (0, .40, 0)):
        top, side, low, mid = (0, .20, 0), .155, (0, -.24, 0), .055
        pts = [top, (side, mid, -.012), low, (-side, mid, -.012), (0, mid, .020)]
        for sign in (1, -1):
            z = .0015 * sign
            q = [(x, y, zz + z) for x, y, zz in pts]
            for tri, p in (((0, 4, 1), "red"), ((1, 4, 2), "yellow"), ((2, 4, 3), "red"), ((3, 4, 0), "yellow")):
                m.poly([q[k] for k in tri], [(0, 1, 2)], p, away=(0, 0, -sign))
        m.cord([(0, .205, 0), (0, mid, .017), (0, -.245, 0)], .0045, "wood", sides=5, per=1)
        m.cord([(-side - .004, mid, -.012), (0, mid, .016), (side + .004, mid, -.012)], .0045, "wood", sides=5, per=1)
        # a cat's face on it
        for e in (-1, 1):
            m.spot((e * .042, .075, .0165), .030, .034, "white", up=(0, 0, 1), sides=10)
            m.spot((e * .040, .073, .0180), .015, .020, "dark", up=(0, 0, 1), sides=8)
            m.ribbon([(0, .022, .0175), (e * .012, .012, .0175), (e * .026, .020, .0170)], .0050, "dark", up=(0, 0, 1), per=2)
            m.ribbon([(e * .055, .035, .0140), (e * .095, .042, .0090)], .0040, "dark", up=(0, 0, 1), per=1)
        m.spot((0, .038, .0180), .016, .011, "dark", up=(0, 0, 1), sides=7)
    for k in range(4):
        with m.part("bow%d" % (k + 1), (.30 + k * .09, .10, 0)):
            p = ("blue", "yellow", "red", "blue")[k]
            for e in (-1, 1):
                m.cut([(0, 0), (e * .030, .017), (e * .034, 0), (e * .030, -.017)][::e], .006, p, edge=.002)
            m.bead((0, 0, 0), (.0070, .0070, .0070), "white", sides=7)
    with m.part("thread", (.70, 0, 0)):
        t = np.linspace(0, 1, 9)
        m.cord([(0, float(v), float(.055 * np.sin(np.pi * v))) for v in t], .0017, "white", sides=3, per=1)
    with m.part("ribbon", (.78, 0, 0)):
        m.cord([(0, 0, 0), (0, .5, 0), (0, 1, 0)], .0026, "white", sides=3, per=1)
    with m.part("reel", (.86, .05, 0)):
        m.cord([(-.050, 0, 0), (.050, 0, 0)], .0080, "wood", sides=8, per=1)
        m.lathe([(0, -.022), (.021, -.022), (.021, -.018), (.0135, -.015), (.0150, 0), (.0135, .015), (.021, .018), (.021, .022), (0, .022)], "red", turn=(0, 0, 90), sides=12)
        m.lathe([(.0145, -.014), (.0170, 0), (.0145, .014)], "white", turn=(0, 0, 90), sides=12, closed=False)
    return m


def pram():
    m = Tool("pram", {"body": TURF, "hood": LEAF, "brass": BRASS, "dark": COFFEE, "cream": LEMON, "fur": GINGER, "pink": PINK, "red": RED}, tris=1600, cell=.006)
    # The origin is on the ground under the middle; the handle is behind (+z) at 0.40, the hood opens to +z, so that it is seen who lies in it.
    with m.part("pram", (0, 0, 0)):
        def tub(u, v):
            a = u * 2 * np.pi
            q = .62 + .38 * np.sin(v * np.pi / 2)
            return (np.sin(a) * .098 * q, .148 + .112 * v + .020 * v * np.cos(a) ** 2, np.cos(a) * .160 * q)
        m.sheet(tub, 20, 5, lambda i, j: "cream" if j == 3 else "body", thick=.006, under="cream", crease=80, away=(0, .25, 0))
        m.poly([(np.sin(a) * .061, .150, np.cos(a) * .100) for a in np.linspace(0, 2 * np.pi, 14, endpoint=False)], [tuple(range(14))], "body", away=(0, .3, 0))
        for k in range(5):
            # the hood, in folds
            a0, a1 = np.radians(12 + k * 19.5), np.radians(12 + (k + 1) * 19.5)
            def fold(u, v, a0=a0, a1=a1):
                b = (u - .5) * np.pi
                a = a0 + (a1 - a0) * v
                r = 1.0 + .05 * np.sin(np.pi * v)
                return (np.sin(b) * .102 * r, .272 + np.cos(b) * .128 * np.sin(a) * r, -.012 - np.cos(b) * .150 * np.cos(a) * r)
            m.sheet(fold, 10, 2, "cream", thick=.004, under="hood" if k % 2 else "body", crease=70, away=(0, .27, -.02))
        m.cord([(-.088, .230, .110), (-.090, .330, .200), (-.084, .400, .255), (0, .408, .262), (.084, .400, .255), (.090, .330, .200), (.088, .230, .110)], [.0062, .0062, .0068, .0085, .0068, .0062, .0062], "brass", sides=6, per=3)
        for s in (-1, 1):
            m.cord([(s * .100, .075, -.105), (s * .092, .140, -.060), (s * .092, .140, .060), (s * .100, .075, .105)], .0065, "brass", sides=6, per=3)
        for z in (-.105, .105):
            m.cord([(-.110, .075, z), (.110, .075, z)], .0055, "dark", sides=6, per=1)
    # Two wheels on one axle, for all four.
    for k in range(2):
        with m.part("wheels%d" % (k + 1), (.42, .08, .30 * k)):
            for s in (-1, 1):
                m.wheel((s * .112, 0, 0), .075, .012, "brass", tyre="dark", hub="red", spokes=8, sides=16)
    # The little one: only its head, asleep or not, on a pillow; and its blanket.
    with m.part("kitten", (.70, .06, 0)):
        m.bead((0, 0, 0), (.044, .038, .039), "fur", sides=14)
        m.bead((0, -.013, -.029), (.020, .0135, .0150), "cream", sides=10)
        m.spot((0, -.004, -.0425), .010, .007, "pink", up=(0, .2, -1), sides=6)
        for s in (-1, 1):
            m.lathe([(.0185, 0), (.0145, .016), (0, .036)], "fur", at=(s * .027, .023, .002), turn=(0, 0, -20 * s), sides=8, closed=False, flat=.55)
            m.spot((s * .029, .038, -.0085), .012, .017, "pink", up=(0, 0, -1), sides=5)
            m.ribbon([(s * .009, .002, -.0385), (s * .017, -.003, -.0375), (s * .026, .002, -.0335)], .0040, "dark", up=(0, 0, -1), per=2, lift=.003)
            for y in (0, 1):
                m.ribbon([(s * .020, -.012 - y * .006, -.034), (s * .046, -.009 - y * .010, -.030)], .0018, "cream", up=(0, .2, -1), per=1)
    with m.part("blanket", (.86, .06, 0)):
        def cover(u, v):
            a = (u - .5) * 2
            return (a * .082 * (1 - .25 * v), .030 * (1 - a * a) + .008 * np.sin(v * 7) * (1 - a * a), -.055 + .125 * v)
        m.sheet(cover, 8, 6, lambda i, j: "cream" if j == 0 else ("red" if (i // 2 + j // 2) % 2 else "pink"), thick=.006, away=(0, -.2, 0))
    with m.part("rattle", (1.02, .06, 0)):
        m.cord([(0, -.034, 0), (0, .016, 0)], .0052, "cream", sides=6, per=1)
        m.hoop((0, -.042, 0), .0125, .0036, "cream", turn=(90, 0, 0), sides=12, round_=5)
        m.bead((0, .030, 0), (.0205, .0205, .0205), "red", sides=11)
        m.lathe([(.0200, .026), (.0216, .030), (.0200, .034)], "cream", sides=11, closed=False)
    return m


CARD = ("d9ac73", "ad7f4c")


def box():
    m = Tool("box", {"card": CARD, "in": ("b98a56", "8b6138"), "tape": LEMON, "red": RED}, tris=800)
    # A cardboard box, 0.23 wide, 0.30 long and 0.135 high, its origin on the ground in the middle; and its four flaps, each from its hinge to +x.
    w, l, h = .115, .150, .135
    with m.part("box", (0, 0, 0)):
        for s in (-1, 1):
            m.board((s * w, h * .5, 0), (.007, h, l * 2), "card", edge=.002, plain=True)
            m.board((0, h * .5, s * l), (w * 2, h, .007), "card", edge=.002, plain=True)
            m.board((s * (w - .0045), h * .5, 0), (.002, h - .004, l * 2 - .010), "in", edge=0, plain=True)
            m.board((0, h * .5, s * (l - .0045)), (w * 2 - .010, h - .004, .002), "in", edge=0, plain=True)
            m.beam([(0, h, s * (l + .0042)), (0, .02, s * (l + .0042))], .040, .0014, "tape", across=(1, 0, 0), plain=True)
            # a fish drawn on its side
            with m.put((s * (w + .0040), .070, .0), (0, 90 * s, 0)):
                m.cut(fish_outline(.090, .046, 11), .0012, "red", edge=0, back=False)
                m.cut([(.038, 0), (.064, .021), (.060, 0), (.064, -.021)], .0012, "red", edge=0, back=False)
                m.spot((-.026, .005, .0010), .011, .011, "tape", up=(0, 0, 1), sides=8)
        m.board((0, .004, 0), (w * 2 - .006, .006, l * 2 - .006), "in", edge=0, plain=True)
    for k, wide in enumerate((l * 2 - .01, l * 2 - .01, w * 2 - .01, w * 2 - .01)):
        with m.part("flap%d" % (k + 1), (.40 + k * .14, .02, 0)):
            m.board((.046, 0, 0), (.092, .005, wide), "card", edge=.0018, plain=True)
    return m


def pushed():
    m = Tool("pushed", {"mug": DENIM, "white": WHITE, "wood": HONEY, "leg": WOOD3, "red": RED}, tris=900)
    # A stool, 0.235 high, and the mug on it that is in the cat's way.
    with m.part("stool", (0, 0, 0)):
        m.lathe([(0, .212), (.098, .213), (.112, .219), (.112, .229), (.104, .235), (0, .235)], "wood", sides=20)
        for k in range(3):
            a = k / 3 * 2 * np.pi + .5
            m.cord([(np.sin(a) * .066, .214, np.cos(a) * .066), (np.sin(a) * .086, .10, np.cos(a) * .086), (np.sin(a) * .102, 0, np.cos(a) * .102)], [.0145, .0120, .0135], "leg", sides=7, per=2)
        m.hoop((0, .085, 0), .084, .0052, "leg", sides=18, round_=5)
    with m.part("mug", (.30, 0, 0)):
        m.lathe([(0, 0, "mug"), (.0270, 0), (.0315, .006), (.0330, .036), (.0350, .066), (.0360, .070, "white"), (.0340, .073), (.0315, .070), (.0290, .012), (0, .010)], sides=15)
        m.cord([(.0320, .056, 0), (.0530, .054, 0), (.0560, .032, 0), (.0310, .018, 0)], [.0056, .0060, .0058, .0052], "mug", sides=6, per=4)
        m.lathe([(.0335, .026), (.0352, .032), (.0348, .038)], "white", sides=15, closed=False)
        for a in (0.8, 2.9, 5.0):
            out = np.array([np.sin(a), 0, np.cos(a)])
            m.spot(out * .0340 + np.array([0, .051, 0]), .012, .012, "red", up=out, along=np.cross((0, 1, 0), out), sides=8)
    return m


def post():
    m = Tool("post", {"rope": ROPE, "rope2": ("c3a468", "94773f"), "wood": WOOD2, "green": TURF, "red": RED}, tris=900)
    with m.part("post", (0, 0, 0)):
        m.lathe([(0, 0), (.115, 0), (.122, .008), (.118, .022), (.100, .027), (0, .027)], "green", sides=20)
        rows = []
        for k in range(17):
            y = .030 + k * .0265
            rows += [(.036, y, "rope" if k % 2 else "rope2"), (.0415, y + .007), (.0415, y + .019), (.036, y + .0262)]
        m.lathe(rows, sides=14, closed=False, crease=60)
        m.lathe([(.036, .480), (.050, .484), (.054, .494), (.048, .508), (0, .514)], "wood", sides=14)
        for k in range(5):
            # threads where the claws have been
            a, y = 2.6 + k * .32, .30 + .032 * (k % 3)
            m.tube([(np.sin(a) * .041, y, np.cos(a) * .041), (np.sin(a) * .056, y + .006, np.cos(a) * .056), (np.sin(a) * .060, y - .020, np.cos(a) * .060)], .0022, "rope", sides=4, per=2)
    with m.part("bobble", (.24, .20, 0)):
        m.cord([(0, 0, 0), (0, -.07, 0), (0, -.120, 0)], .0024, "wood", sides=4, per=1)
        m.bead((0, -.140, 0), (.0225, .0225, .0225), "red", sides=11)
    return m


def lamp():
    m = Tool("lamp", {"iron": COFFEE, "wood": WOOD2, "glass": ("c9d8d0", "93aba8"), "lit": ("ffe28a", "ffc95c"), "flame": ("fff0a8", "ff9f45"), "red": RED, "steam": ("fffdf0", "e8dfc2")}, tris=1100)
    # A post 0.72 high with an arm; the lantern hangs from its end, 0.62 above the ground.
    with m.part("post", (0, 0, 0)):
        m.lathe([(0, 0), (.055, 0), (.058, .012), (.030, .030), (.018, .050), (.015, .40), (.017, .70), (.026, .712), (.018, .730), (0, .742)], "wood", sides=11)
        m.cord([(0, .665, 0), (.040, .700, 0), (.085, .700, 0), (.110, .676, 0)], [.0075, .0070, .0065, .0060], "iron", sides=6, per=3)
        m.cord([(0, .600, 0), (.034, .630, 0), (.060, .688, 0)], .0045, "iron", sides=5, per=3)
    # The lantern hangs from its origin.
    for name in ("dark", "lit"):
        with m.part(name, (.30 if name == "dark" else .50, .16, 0)):
            m.hoop((0, -.008, 0), .009, .0022, "iron", turn=(90, 0, 0), sides=9, round_=4)
            m.lathe([(0, -.014), (.012, -.018), (.040, -.040), (.043, -.047), (0, -.047)], "red", sides=6)
            m.lathe([(.034, -.047), (.037, -.075), (.031, -.112), (0, -.112)], "glass" if name == "dark" else "lit", sides=6, closed=False)
            m.lathe([(0, -.112), (.036, -.112), (.038, -.122), (.022, -.128), (0, -.128)], "red", sides=6)
            for k in range(6):
                a = k / 6 * 2 * np.pi
                m.tube([(np.sin(a) * .036, -.047, np.cos(a) * .036), (np.sin(a) * .039, -.077, np.cos(a) * .039), (np.sin(a) * .033, -.113, np.cos(a) * .033)], .0025, "iron", sides=4, per=1)
            if name == "lit":
                for k in range(6):
                    # rays, as a child draws them
                    a = (k + .5) / 6 * 2 * np.pi
                    m.tube([(np.sin(a) * .060, -.080, np.cos(a) * .060), (np.sin(a) * .082, -.080, np.cos(a) * .082)], [.0030, .0022], "lit", sides=4, per=1)
    # The stick, 0.30 long: its thick end is the origin, the wick at its tip.
    with m.part("stick", (.70, 0, 0)):
        m.cord([(0, 0, 0), (0, .15, .002), (0, .30, 0)], [.0080, .0068, .0055], "wood", sides=6, per=1)
        m.bead((0, .302, 0), (.0090, .0120, .0090), "steam", sides=7)
    with m.part("flame", (.80, .02, 0)):
        m.lathe([(0, -.004), (.0100, .006), (.0115, .015), (.0060, .030), (0, .044)], "flame", sides=8)
    for k in range(3):
        with m.part("smoke%d" % (k + 1), (.90 + k * .05, .02, 0)):
            m.bead((0, 0, 0), (.014, .011, .014), "steam", sides=8)
    return m


def bubbles():
    m = Tool("bubbles", {"cup": RED, "white": WHITE, "wand": DENIM, "film": ("d3efec", "a9d6da"), "shine": WHITE, "foam": ("f7f3ff", "d9d3ea")}, tris=900)
    with m.part("cup", (0, 0, 0)):
        m.lathe([(0, 0), (.024, 0), (.028, .006), (.031, .062), (.0335, .066), (.030, .068), (.026, .012), (0, .012)], "cup", sides=14)
        m.lathe([(.0300, .036), (.0318, .042), (.0312, .049)], "white", sides=14, closed=False)
        m.lathe([(.029, .055), (.014, .062), (0, .060)], "foam", sides=10, closed=False)
    with m.part("wand", (.12, 0, 0)):
        m.cord([(0, 0, 0), (0, .070, .001), (0, .125, 0)], .0040, "wand", sides=6, per=1)
        m.hoop((0, .146, 0), .0210, .0038, "wand", turn=(90, 0, 0), sides=16, round_=5)
    for k in range(6):
        with m.part("bubble%d" % (k + 1), (.24 + k * .08, .04, 0)):
            m.bead((0, 0, 0), (.0300, .0300, .0300), "film", sides=14)
            m.spot((-.0110, .0140, -.0245), .013, .008, "shine", up=(-.4, .5, -.8), sides=7, lift=.002)
            m.spot((.0130, -.0120, -.0245), .006, .005, "shine", up=(.45, -.4, -.8), sides=5, lift=.002)
    with m.part("burst", (.80, .04, 0)):
        for k in range(7):
            a = k / 7 * 2 * np.pi
            m.tube([(np.sin(a) * .030, np.cos(a) * .030, 0), (np.sin(a) * .050, np.cos(a) * .050, 0)], [.0040, .0016], "film", sides=4, per=1)
    return m


def fly():
    m = Tool("fly", {"one": YELLOW, "two": GINGER, "dot": WHITE, "body": COFFEE}, tris=300)
    with m.part("body", (0, .03, 0)):
        m.bead((0, 0, 0), (.0050, .0050, .0165), "body", sides=7)
        m.bead((0, .001, -.0175), (.0058, .0058, .0058), "body", sides=7)
        for s in (-1, 1):
            m.tube([(s * .002, .004, -.020), (s * .007, .016, -.030), (s * .011, .020, -.036)], [.0012, .0010, .0018], "body", sides=4, per=2)
    for s in (-1, 1):
        # A wing from its hinge to +x or -x.
        with m.part("wing%d" % (s + 1), (.10 + .06 * s, .03, .1)):
            pts = [(0, 0, -.010), (s * .022, 0, -.034), (s * .046, 0, -.032), (s * .044, 0, -.008), (s * .024, 0, 0)]
            low = [(0, 0, .004), (s * .024, 0, .002), (s * .038, 0, .012), (s * .030, 0, .030), (s * .010, 0, .024)]
            for up in (1, -1):
                m.poly([(x, .0008 * up, z) for x, y, z in pts], [tuple(range(5))], "one", away=(s * .02, -.1 * up, 0))
                m.poly([(x, .0008 * up, z) for x, y, z in low], [tuple(range(5))], "two", away=(s * .02, -.1 * up, 0))
                m.spot((s * .034, .0009 * up, -.022), .010, .010, "dot", up=(0, up, 0), sides=6, lift=.0012)
    return m


def fiddle():
    m = Tool("fiddle", {"wood": ("c8783e", "95522a"), "dark": COFFEE, "light": HONEY, "hair": WHITE, "gold": YELLOW, "note": COFFEE}, tris=1300)
    # The fiddle: the end that lies under the chin is the origin, its neck goes to +x, its strings are up (+y).
    with m.part("fiddle", (0, 0, 0)):
        half = [(0, .026), (.012, .042), (.034, .048), (.054, .040), (.066, .029), (.080, .030), (.096, .038), (.114, .036), (.126, .022), (.130, .010)]
        out = [(x, -y) for x, y in half] + [(x, y) for x, y in reversed(half)]
        with m.put((0, 0, 0), (-90, 0, 0)):
            m.cut(out, .026, "wood", edge=.006)
        for s in (-1, 1):
            m.ribbon([(.058, .0138, s * .013), (.070, .0138, s * .019), (.080, .0138, s * .015), (.090, .0138, s * .021)], .0035, "dark", up=(0, 1, 0), per=2, lift=.002)
        m.board((.150, .012, 0), (.110, .009, .014), "dark", edge=.002)
        m.board((.030, .017, 0), (.036, .006, .012), "dark", edge=.002)
        m.board((.072, .020, 0), (.004, .012, .022), "light", edge=.001)
        for k in range(3):
            z = (k - 1) * .0042
            m.tube([(.036, .021, z), (.072, .0265, z), (.200, .0190, z)], .0007, "hair", sides=3, per=1)
        m.cord([(.200, .010, 0), (.222, .006, 0), (.234, -.004, 0), (.226, -.013, 0), (.217, -.006, 0)], [.0065, .0060, .0052, .0046, .0050], "wood", sides=6, per=3)
        for k in range(4):
            s = 1 if k % 2 else -1
            m.bead((.207 + .010 * (k // 2), .006, s * .012), (.0035, .0050, .0055), "dark", sides=6)
    # The bow: held at the origin, its hair goes to +x and looks to -y.
    with m.part("bow", (.02, .10, 0)):
        m.cord([(-.010, .003, 0), (.080, .011, 0), (.170, .010, 0), (.235, .000, 0)], [.0042, .0036, .0032, .0030], "light", sides=6, per=3)
        m.board((.006, -.004, 0), (.022, .013, .008), "dark", edge=.002)
        m.board((.1150, -.0062, 0), (.236, .0018, .0055), "hair", edge=0, plain=True)
    for k in range(3):
        with m.part("note%d" % (k + 1), (.32 + .06 * k, .03, 0)):
            m.bead((0, 0, 0), (.0125, .0095, .0060), "note", sides=9)
            m.tube([(.0105, .002, 0), (.0115, .046, 0)], .0028, "note", sides=4, per=1)
            m.beam([(.0110, .046, 0), (.0230, .034, 0), (.0260, .020, 0)], .0080, .0040, "note", across=(0, 1, 0), plain=True)
    return m


def basket():
    m = Tool("basket", {"weave": HONEY, "weave2": WOOD2, "red": RED, "crust": CRUST, "leaf": LEAF, "blue": DENIM, "white": WHITE}, tris=1200)
    with m.part("basket", (0, 0, 0)):
        rows = []
        for k in range(5):
            y = .004 + k * .015
            r = .048 + .0045 * k
            rows += [(r - .003, y, "weave" if k % 2 else "weave2"), (r + .001, y + .005), (r + .001, y + .010), (r - .003, y + .0145)]
        m.lathe([(0, .002, "weave2")] + rows, "weave", sides=16, closed=False)
        m.hoop((0, .080, 0), .0655, .0062, "weave2", sides=18, round_=5)
        m.lathe([(.062, .070), (0, .066)], "weave", sides=14, closed=False)
        for s in (-1, 1):
            m.hoop((s * .069, .066, 0), .0150, .0042, "weave2", turn=(90, 0, 0), sides=12, round_=5)
    with m.part("apples", (.20, 0, 0)):
        for k in range(6):
            a = k / 5 * 2 * np.pi
            p = (np.sin(a) * .036, .084, np.cos(a) * .036) if k < 5 else (0, .104, 0)
            m.bead(p, (.0205, .0190, .0205), "red", sides=9)
            m.tube([(p[0], .100 if k < 5 else .120, p[2]), (p[0] + .003, .112 if k < 5 else .132, p[2])], .0022, "weave2", sides=4, per=1)
    with m.part("bread", (.38, 0, 0)):
        for k, (x, z, t) in enumerate(((-.024, .010, 20), (.018, -.012, -30), (.004, .026, 80))):
            m.lathe([(0, -.050), (.015, -.044), (.0215, 0), (.015, .044), (0, .050)], "crust", at=(x, .092 + .010 * k, z), turn=(0, t, 72), sides=9, crease=80)
        m.leaf((-.050, .080, -.020), (-.076, .100, -.030), .020, "leaf", bow=.2)
    with m.part("wool", (.56, 0, 0)):
        for k, (x, z, c) in enumerate(((-.026, -.012, "blue"), (.024, -.016, "red"), (.002, .026, "white"))):
            m.bead((x, .092, z), (.0265, .0255, .0265), c, sides=11)
            for t in range(3):
                m.hoop((x, .092, z), .0262, .0022, c, turn=(30 + 50 * t, 40 * t, 0), sides=12, round_=3)
    return m


MODELS = {"cat_lamp": lamp, "cat_bubbles": bubbles, "cat_fly": fly, "cat_fiddle": fiddle, "cat_basket": basket,
          "cat_chess": chess, "cat_kite": kite, "cat_pram": pram, "cat_box": box, "cat_pushed": pushed, "cat_post": post,
          "cat_rod": rod, "cat_sausage": sausage, "cat_bath": bath, "cat_scope": scope, "cat_snore": snore,
          "cat_laundry": laundry, "cat_tray": tray, "cat_wares": wares,
          "cat_dough": dough, "cat_oven": oven, "cat_sack": sack, "cat_can": can, "cat_feed": feed}
