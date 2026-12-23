"""The things cats work with: a broom, knitting, a book, an easel, a mug, an accordion,
a pot of soup, things to throw and a stalk of grass (scripts/cat_works/).

Each model is everything one work needs, in one skin and one draw: its parts are bones that
stand on their own, and the work puts each where it belongs in every picture. So here the
parts simply lie next to each other, each round its own origin: with m.part("mug", (0.3, 0, 0)).
The works count the parts in the order they are made here.

Boards, bars, turned wood and cloth come from prop_kit.py, the kit of the props.
"""
import contextlib
import os
import sys

import numpy as np

try:
    from prop_kit import Prop
except ImportError:
    # (until the props kit has come into this copy it is read where it is made)
    sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tavarat", "models"))
    from prop_kit import Prop
from prop_kit import BRASS, COFFEE, DARK, DENIM, GINGER, HONEY, IRON, LEAF, LEMON, PALE, PLUM, RED, ROCK, ROPE, ROSE, SAND, TURF, WHITE, WILLOW, WOOD, WOOD2, WOOD3, YELLOW

SKY = ("a9d3cf", "7fb0b0")
COCOA = ("8a5638", "5f3827")


class Tool(Prop):
    """A model called cat_NAME whose parts are moved one by one."""

    def __init__(self, name, paints, cell=.006, tris=900):
        super().__init__(name, paints, cell=cell, tris=tris)
        self.name = "cat_" + name
        self._part = None

    @contextlib.contextmanager
    def part(self, name, at=(0, 0, 0)):
        """Everything made in here belongs to the part `name`, whose origin lies at `at`."""
        self.bone(name, None, at)
        since = len(self.extra)
        self._part = name
        with self.put(at):
            yield self
        self._part = None
        for e in self.extra[since:]:
            e[4] = name

    def _lump(self, how, far, low, high, paint, bone, melt):
        return super()._lump(how, far, low, high, paint, bone or self._part, melt)


def oval(wide, high, n=14, start=0.0, bump=0.0, times=3):
    """An outline round (0, 0), a little lumpy with `bump`."""
    a = start + np.arange(n) / n * 2 * np.pi
    r = 1 + bump * np.sin(a * times + 1.0)
    return [(float(np.cos(t) * wide * q), float(np.sin(t) * high * q)) for t, q in zip(a, r)]


def puff(m, paint, long=1.0):
    """A little cloud, about 0.1 metres wide; made of three so that its outline is a cloud's."""
    m.bead((0, 0, 0), (.040, .036 * long, .040), paint, sides=9)
    m.bead((.030, -.012, .010), (.026, .022, .026), paint, sides=7)
    m.bead((-.028, -.008, -.012), (.029, .024, .028), paint, sides=7)


def wisp(m, paint):
    """A lock of steam that curls, 0.12 metres high, standing on its origin."""
    m.cord([(0, 0, 0), (.013, .026, .003), (-.010, .056, 0), (.008, .088, -.003), (-.004, .118, 0)], [.004, .0125, .0135, .0090, .0015], paint, sides=6, per=4)


def broom():
    m = Tool("broom", {"wood": WOOD2, "twig": ("b07a45", "7e532f"), "twig2": ("8f5f3a", "664126"), "band": RED, "dust": ("fff6d8", "dccba0"),
                       "leaf": YELLOW, "leaf2": ("d8703c", "a84f2c"), "string": ROPE})
    rng = m.rng
    # The handle; y = 0 is where the broom touches the ground.
    with m.part("broom", (0, 0, 0)):
        m.cord([(0, .150, 0), (.004, .225, .002), (-.005, .305, -.002), (.003, .385, .003), (-.001, .452, 0)], [.0125, .0115, .0110, .0105, .0120], "wood", sides=8, per=4)
        m.bead((-.001, .454, 0), (.0135, .0100, .0135), "wood", sides=8)
        # the band that ties the twigs
        m.lathe([(0, .146), (.0215, .146), (.0250, .152), (.0225, .158), (.0245, .165), (.0220, .171), (.0235, .178), (.0170, .185), (0, .187)], "band", sides=12, flat=.86)
    # The twigs hang from the band and lag behind when it is moved.
    with m.part("brush", (.22, .16, 0)):
        m.lathe([(0, .010), (.019, .008), (.026, -.030), (.041, -.082), (.053, -.126), (.046, -.140), (0, -.132)], lambda b, s: "twig2" if (s + b) % 3 == 0 else "twig", sides=15, flat=.62, folds=5, deep=.07)
        for k in range(17):
            a = k / 17 * 2 * np.pi + rng.uniform(-.12, .12)
            w = rng.uniform(.86, 1.12)
            x, z = np.cos(a), np.sin(a) * .62
            low = -.160 + rng.uniform(-.008, .012)
            m.tube([(x * .017, .004, z * .017), (x * .030 * w, -.060, z * .030 * w), (x * .058 * w, low, z * .058 * w)], [.0045, .0055, .0022], "twig" if k % 2 else "twig2", sides=4, per=2)
    for k in range(3):
        with m.part("dust%d" % (k + 1), (.40 + k * .13, .10, 0)):
            puff(m, "dust")
    with m.part("leaf1", (.40, .28, 0)):
        m.leaf((-.030, 0, 0), (.026, .004, 0), .040, "leaf", bow=.16)
        m.tube([(-.030, 0, 0), (-.046, .006, .004)], .0018, "twig2", sides=4, per=1)
    with m.part("leaf2", (.54, .28, 0)):
        m.leaf((-.026, 0, 0), (.028, .003, 0), .036, "leaf2", bow=.20)
        m.tube([(-.026, 0, 0), (-.040, .008, -.004)], .0018, "twig2", sides=4, per=1)
    return m


def knitting():
    m = Tool("knitting", {"yarn": RED, "yarn2": LEMON, "needle": PALE, "knob": TURF, "strand": ("e8596a", "b8303f")})
    for k, x in ((0, 0), (1, .08)):
        # Held at the origin; the tip is up, the knob down.
        with m.part("needle%d" % (k + 1), (x, .14, 0)):
            m.cord([(0, -.118, 0), (0, .02, 0), (0, .100, 0), (0, .118, 0)], [.0050, .0050, .0046, .0008], "needle", sides=6, per=1)
            m.bead((0, -.124, 0), (.0135, .0120, .0135), "knob", sides=8)

    def cloth(from_, to, wave, stripes):
        def fn(u, v):
            y = from_ + (to - from_) * v
            return ((u - .5) * (.108 + .010 * np.sin(v * 3.0 + from_ * 20)), y, wave * np.sin(u * 7.2 + v * 2.0) + wave * .8 * np.cos(v * 4.0))
        m.sheet(fn, 6, 6, lambda i, j: "yarn" if int(j / 6 * stripes) % 2 == 0 else "yarn2", thick=.009)
    # The knitted piece hangs from the needles: its upper and its lower half.
    with m.part("cloth", (.22, .24, 0)):
        for k in range(9):
            m.bead(((k - 4) * .0125, .002, 0), (.0072, .0076, .0085), "yarn", sides=6)
        cloth(0.0, -.092, .003, 3)
    with m.part("cloth2", (.22, .13, 0)):
        cloth(.006, -.110, .005, 4)
        for k in range(6):
            x = (k - 2.5) * .0195
            m.cord([(x, -.105, .001), (x + .003, -.124, .004), (x - .002, -.140, .002)], [.0040, .0048, .0030], "yarn2", sides=4, per=1)
    with m.part("ball", (.40, .05, 0)):
        m.bead((0, 0, 0), .0445, "yarn", sides=14)
        for turn, off in (((18, 0, 10), 0), ((18, 0, 10), .017), ((18, 0, 10), -.017), ((70, 40, 0), .004), ((70, 40, 0), .020), ((80, -45, 25), -.008), ((80, -45, 25), .010)):
            wide = float(np.sqrt(.0455 ** 2 - off ** 2))
            with m.put((0, 0, 0), turn):
                m.hoop((0, off, 0), wide, .0036, "strand", sides=16, round_=4)
    with m.part("thread", (.52, 0, 0)):
        # One metre long, and hangs a little toward -z; it is drawn out between two places.
        t = np.linspace(0, 1, 9)
        m.cord([(0, float(v), float(-.040 * np.sin(np.pi * v))) for v in t], .0030, "yarn", sides=4, per=1)
    return m


def fish_outline(long, high, n=12):
    """A fish seen from its side, its nose toward -x: the body without its tail."""
    t = np.linspace(0, np.pi, n)
    up = [(-np.cos(a) * long * .5, np.sin(a) ** .8 * high * .5 * (1.05 - .20 * np.cos(a) * -1)) for a in t]
    down = [(x, -y * .92) for x, y in up[-2:0:-1]]
    return [(float(x), float(y)) for x, y in up + down]


def book():
    m = Tool("book", {"cover": TURF, "gold": BRASS, "page": WHITE, "edge": SAND, "ink": ("8b7a63", "6d5d4a"), "rim": BRASS, "mark": RED, "blue": DENIM}, tris=900)
    w, h = .138, .188

    def half(s):
        # The cat looks at +z, we see the cover from -z. The spine is at x = 0.
        m.board((s * (w * .5 + .003), 0, -.0065), (w + .006, h + .012, .0085), "cover", edge=.0035)
        m.board((s * (w * .5 - .002), 0, .0045), (w - .006, h - .004, .0150), "edge", edge=.004)
        # The uppermost page bulges toward the spine.
        def page(u, v):
            x = u * (w - .010)
            return (s * (x + .001), (v - .5) * (h - .008), .0125 + .0052 * np.sin(np.pi * min(1.0, u * 1.15)) * (1 - u * .5))
        m.sheet(page, 5, 1, "page", thick=.0015, under=False, away=(0, 0, -1))
        # gold on the outside: a frame, and brass on the corners
        z = -.0112
        x0, x1, y1 = .018, w - .008, h * .5 - .012
        for a, b in (((x0, -y1), (x1, -y1)), ((x1, -y1), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, -y1))):
            m.ribbon([(s * a[0], a[1], z), (s * b[0], b[1], z)], .0042, "gold", up=(0, 0, -1), pointed=False)
        for y in (-1, 1):
            m.board((s * (w - .003), y * (h * .5 - .002), -.0065), (.020, .020, .0105), "gold", edge=.003)

    with m.part("left", (0, .12, 0)):
        half(-1)
        # on the front cover: a golden fish
        with m.put((-.078, .004, -.0128), (0, 180, 0)):
            m.cut(fish_outline(.066, .040), .0035, "gold", edge=.001, back=False)
            m.cut([(.026, 0), (.052, .021), (.046, 0), (.052, -.021)], .0035, "gold", edge=.001, back=False)
            m.spot((-.019, .005, .0022), .0085, .0085, "cover", up=(0, 0, 1))
        for k in range(6):
            y = .060 - k * .0235
            m.ribbon([(-.112 + (.010 if k == 0 else 0), y, .0172), (-.066, y, .0186), (-.022 - (.030 if k == 5 else 0), y, .0176)], .0046, "ink", up=(0, 0, 1), pointed=False, lift=.0010)
    with m.part("right", (.34, .12, 0)):
        half(1)
        # a picture and some lines
        m.poly([(.026, .008, .0192), (.026, .072, .0192), (.112, .072, .0172), (.112, .008, .0172)], [(0, 3, 2, 1)], "blue")
        with m.put((.070, .040, .0200), (0, 0, 0)):
            m.cut(fish_outline(.044, .026), .0018, "mark", edge=.0005, back=False)
            m.cut([(.018, 0), (.034, .013), (.031, 0), (.034, -.013)], .0018, "mark", edge=.0005, back=False)
        for k in range(4):
            y = -.014 - k * .0215
            m.ribbon([(.022, y, .0180), (.066, y, .0188), (.112 - (.040 if k == 3 else 0), y, .0172)], .0046, "ink", up=(0, 0, 1), pointed=False, lift=.0010)
        # the ribbon that marks the page
        m.beam([(.004, .085, .016), (.006, -.090, .016), (.012, -.118, .010), (.010, -.134, .004)], .009, .0022, "mark", across=(1, 0, 0), per=2, plain=True)

    # A page that is being turned: its inner and its outer half, each from its hinge toward +x.
    for name, x0, long in (("page1", .56, .068), ("page2", .68, .060)):
        with m.part(name, (x0, .12, 0)):
            m.sheet(lambda u, v, long=long: (u * long, (v - .5) * (h - .010), .003 * np.sin(np.pi * u)), 3, 1, "page", thick=.0016)
            for k in range(6):
                y = .060 - k * .0235
                for side in (1, -1):
                    m.ribbon([(.012, y, .0035 * side), (long - .010, y, .0035 * side)], .0040, "ink", up=(0, 0, side), pointed=False, lift=.0010)
    # Round spectacles, seen from the middle of the head.
    with m.part("glasses", (.86, .12, 0)):
        for s in (-1, 1):
            m.hoop((.047 * s, -.010, -.111), .0390, .0038, "rim", turn=(90, -20 * s, 0), sides=18, round_=5)
            m.beam([(.0855 * s, -.002, -.098), (.1000 * s, .002, -.040)], .0052, .0040, "rim", across=(0, 1, 0), plain=True)
        m.cord([(-.010, -.004, -.123), (0, .002, -.127), (.010, -.004, -.123)], .0032, "rim", sides=5, per=2)
    return m


def easel():
    m = Tool("easel", {"wood": HONEY, "canvas": WHITE, "water": SKY, "red": RED, "yellow": YELLOW, "leaf": LEAF, "ink": COFFEE, "pale": PALE})
    tip = 9.0  # how far the canvas leans back, in degrees
    with m.part("easel", (0, 0, 0)):
        for s in (-1, 1):
            m.beam([(s * .172, 0, .030), (s * .100, .36, -.030), (s * .030, .765, -.094)], [.026, .024, .020], .015, "wood", across=(1, 0, 0), edge=.004, end="pale")
        m.beam([(0, 0, -.300), (0, .40, -.180), (0, .735, -.104)], [.026, .024, .020], .015, "wood", across=(1, 0, 0), edge=.004, end="pale")
        m.beam([(-.055, .735, -.088), (.055, .735, -.088)], .030, .018, "wood", across=(0, 1, 0), edge=.004, end="pale")
        m.bead((0, .775, -.096), (.014, .014, .012), "red", sides=8)
        # the ledge the canvas stands on, with a jar of water for the brushes
        m.beam([(-.205, .292, -.004), (.205, .292, -.004)], .046, .016, "pale", across=(0, 0, 1), edge=.004, end="wood")
        m.beam([(-.200, .306, .020), (.200, .306, .020)], .014, .010, "wood", across=(0, 1, 0), edge=.003, end="pale")
        for s in (-1, 1):
            m.bead((s * .095, .300, .030), (.008, .008, .006), "ink", sides=7)
    # The picture. Its origin is the middle of the canvas; the cat looks at +z.
    with m.part("canvas", (.50, .47, 0)):
        m.board((0, 0, 0), (.350, .270, .017), "canvas", edge=.004)
        for s in (-1, 1):
            m.beam([(s * .150, -.125, -.0105), (s * .150, .125, -.0105)], .022, .008, "pale", across=(1, 0, 0), plain=True)
        m.beam([(-.150, 0, -.0105), (.150, 0, -.0105)], .022, .008, "pale", across=(0, 1, 0), plain=True)
    # What is painted on it: water, a fish, its tail and fins, its eye and the bubbles, weeds.
    with m.part("water", (.92, .47, 0)):
        m.cut(oval(.150, .108, 18, bump=.05, times=5), .0030, "water", edge=.0010, back=False)
    with m.part("fish", (.92, .30, 0)):
        m.cut(fish_outline(.150, .092, 13), .0040, "red", edge=.0015, back=False)
    with m.part("fins", (1.12, .30, 0)):
        m.cut([(.052, 0), (.108, .046), (.116, .040), (.096, 0), (.116, -.040), (.108, -.046)], .0040, "yellow", edge=.0012, back=False)
        m.cut([(-.020, .038), (.010, .070), (.030, .064), (.034, .030)], .0036, "yellow", edge=.0012, back=False)
        for k in range(3):
            x = -.004 + k * .020
            m.ribbon([(x, -.022, .0030), (x + .008, 0, .0030), (x, .022, .0030)], .0060, "yellow", up=(0, 0, 1), per=2, lift=.0012)
    with m.part("eye", (.92, .16, 0)):
        m.spot((-.046, .014, .0030), .024, .024, "canvas", up=(0, 0, 1), sides=10)
        m.spot((-.048, .013, .0036), .013, .015, "ink", up=(0, 0, 1), sides=8)
        m.ribbon([(-.066, -.010, .0030), (-.056, -.018, .0030), (-.044, -.017, .0030)], .0050, "ink", up=(0, 0, 1), per=2)
        for x, y, r in ((-.104, .024, .020), (-.116, .054, .014), (-.096, .076, .010)):
            m.spot((x, y, .0016), r, r, "canvas", up=(0, 0, 1), sides=8)
    with m.part("weeds", (1.12, .14, 0)):
        for x, high, bend in ((-.122, .062, .010), (-.104, .044, -.008), (.112, .058, -.012), (.128, .040, .008)):
            y = -.100
            m.ribbon([(x, y, .0012), (x + bend, y + high * .5, .0012), (x - bend * .4, y + high, .0012)], [.012, .013, .013, .009, .004], "leaf", up=(0, 0, 1), per=2, lift=.0012)
    # The brush is held at its origin, its hair is up; the palette lies on the other paw.
    with m.part("brush", (0, .95, 0)):
        m.cord([(0, -.070, 0), (0, -.030, 0), (0, .030, 0), (0, .062, 0)], [.0028, .0062, .0066, .0050], "pale", sides=7, per=2)
        m.lathe([(0, .060), (.0066, .060), (.0072, .078), (0, .080)], "yellow", sides=8)
        m.lathe([(0, .078), (.0070, .078), (.0108, .092), (.0085, .106), (0, .122)], "ink", sides=8)
    with m.part("drop", (.08, .95, 0)):
        m.lathe([(.0112, -.026), (.0122, -.018), (.0092, -.006), (0, .008)], "red", sides=8)
    with m.part("palette", (.30, .95, 0)):
        line = [(-.092, .012), (-.076, .052), (-.030, .068), (.026, .062), (.074, .040), (.092, .002), (.074, -.040), (.030, -.052), (.012, -.030), (-.010, -.026), (-.030, -.048), (-.068, -.040)]
        m.cut(line, .009, "pale", turn=(-90, 0, 0), edge=.003)
        for x, z, paint, r in ((-.062, .010, "red", .017), (-.044, -.036, "yellow", .016), (.000, -.044, "water", .018), (.044, -.030, "leaf", .016), (.066, .004, "canvas", .014)):
            m.dome((x, .0042, z), r, .0070, paint, sides=9)
    return m


def mug():
    m = Tool("mug", {"mug": RED, "white": WHITE, "cocoa": COCOA, "steam": ("fffdf0", "e8dfc2"), "gold": BRASS})
    # Its middle is the origin; the ear points to +x, the spout side to +z is where the cat drinks.
    with m.part("mug", (0, .05, 0)):
        m.lathe([(0, -.038, "mug"), (.0300, -.038), (.0345, -.032), (.0365, .000), (.0395, .034), (.0405, .038, "white"), (.0385, .041), (.0360, .038), (.0345, .024), (0, .024)], sides=16)
        m.lathe([(.0350, .0255), (0, .0262)], "cocoa", sides=12, closed=False)
        m.cord([(.0350, .020, 0), (.0580, .019, 0), (.0620, -.004, 0), (.0350, -.018, 0)], [.0062, .0068, .0066, .0058], "mug", sides=6, per=4)
        for a in range(5):
            t = a / 5 * 2 * np.pi + .3
            out = np.array([np.sin(t), 0, np.cos(t)])
            m.spot(out * .0378 + np.array([0, .004 + .010 * (a % 2), 0]), .013, .013, "white", up=out, along=np.cross((0, 1, 0), out), sides=8)
        # two marshmallows
        m.bead((.010, .030, .008), (.0115, .0080, .0105), "white", sides=8)
        m.bead((-.012, .030, -.006), (.0100, .0075, .0110), "white", sides=8)
    for k in range(3):
        with m.part("steam%d" % (k + 1), (.14 + k * .08, .02, 0)):
            wisp(m, "steam")
    return m


def _note(m, two):
    """An eighth note, or two that are tied, about 0.1 metres high. The middle of it is the origin."""
    heads = [(-.030, -.038), (.032, -.030)] if two else [(-.008, -.038)]
    for x, y in heads:
        with m.put((x, y, 0), (0, 0, 24)):
            m.bead((0, 0, 0), (.0215, .0160, .0100), "note", sides=10)
        m.beam([(x + .0175, y + .004, 0), (x + .0175, y + .084, 0)], .0066, .0080, "note", across=(1, 0, 0), plain=True)
    if two:
        a, b = heads
        m.poly([(a[0] + .0142, a[1] + .084, z) for z in (-.004, .004)] + [(b[0] + .0208, b[1] + .084, z) for z in (-.004, .004)] +
               [(a[0] + .0142, a[1] + .066, z) for z in (-.004, .004)] + [(b[0] + .0208, b[1] + .066, z) for z in (-.004, .004)],
               [(0, 1, 3, 2), (4, 6, 7, 5), (0, 2, 6, 4), (1, 5, 7, 3), (0, 4, 5, 1), (2, 3, 7, 6)], "note", away=(.003, .049, 0))
    else:
        x, y = heads[0]
        m.cut([(x + .0145, y + .084), (x + .0205, y + .084), (x + .040, y + .056), (x + .037, y + .032), (x + .031, y + .050), (x + .0145, y + .062)], .008, "note", edge=.002)


def accordion():
    m = Tool("accordion", {"body": RED, "brass": BRASS, "keys": WHITE, "note": COFFEE, "fold": LEMON, "fold2": ("d9576a", "a6394f"), "strap": DARK}, tris=900)
    h, d = .158, .098

    def box(s):
        # `s`: the side it is on; its outer side looks to s * x. -z is the front.
        m.board((0, 0, 0), (.040, h, d), "body", edge=.009)
        m.board((s * -.0205, 0, 0), (.007, h + .010, d + .008), "brass", edge=.003)
        # brass scrolls on the front
        for y in (-1, 1):
            m.ribbon([(-.012, y * .062, -d * .5), (.010, y * .056, -d * .5), (.012, y * .034, -d * .5), (-.006, y * .030, -d * .5), (-.008, y * .044, -d * .5)], .0048, "brass", up=(0, 0, -1), per=3)
        m.spot((0, 0, -d * .5), .022, .030, "brass", up=(0, 0, -1), sides=8)

    with m.part("left", (0, .12, 0)):
        box(-1)
        # the bass buttons and the strap the paw goes under
        for i in range(3):
            for j in range(5):
                m.bead((-.0205, (j - 2) * .024, (i - 1) * .022), (.0040, .0052, .0052), "keys", sides=6)
        m.beam([(-.018, .066, .030), (-.040, .030, .030), (-.040, -.030, .030), (-.018, -.066, .030)], .020, .0035, "strap", across=(0, 0, 1), per=3, plain=True)
    with m.part("right", (.12, .12, 0)):
        box(1)
        # the keyboard stands out in front: white keys side by side and the black ones between them
        m.board((.030, 0, -.020), (.030, h - .006, .060), "body", edge=.006)
        for k in range(8):
            y = (k - 3.5) * .0182
            m.board((.047, y, -.022), (.009, .0162, .056), "keys", edge=.002, plain=True)
            if k in (0, 1, 3, 4, 5):
                m.board((.0515, y + .0091, -.010), (.007, .0085, .034), "note", edge=.0015, plain=True)
    # One fold of the bellows: thick in the middle, and the same again for all of them.
    for k in range(7):
        with m.part("fold%d" % (k + 1), (.26 + k * .06, .12, 0)):
            rings = []
            for x, a in ((-.0185, .84), (0, 1.0), (.0185, .84)):
                y, z, c = (h * .5 - .002) * a, (d * .5 - .001) * a, .012
                rings.append([(x, y - c, z), (x, y, z - c), (x, y, c - z), (x, y - c, -z), (x, c - y, -z), (x, -y, c - z), (x, -y, z - c), (x, c - y, z)])
            pts = [p for r in rings for p in r]
            faces = [(i + r * 8, (i + 1) % 8 + r * 8, (i + 1) % 8 + r * 8 + 8, i + r * 8 + 8) for r in range(2) for i in range(8)]
            m.poly(pts, faces + [tuple(range(8)), tuple(range(16, 24))], ["fold" if k % 2 else "fold2"] * 16 + ["fold"] * 2, crease=20, away=(0, 0, 0))
    for k in range(3):
        with m.part("note%d" % (k + 1), (.26 + k * .13, .32, 0)):
            _note(m, k == 1)
    return m


def pot():
    m = Tool("pot", {"pot": ("d8604a", "a84434"), "white": WHITE, "soup": GINGER, "wood": HONEY, "flame": YELLOW, "iron": COFFEE, "leaf": LEAF, "log": WOOD3})
    # A big enamel pot on three legs over a little fire. The rim is 0.27 above the ground.
    with m.part("pot", (0, 0, 0)):
        m.lathe([(0, .082, "pot"), (.082, .084), (.122, .108), (.140, .152), (.138, .200), (.128, .250), (.137, .262, "white"), (.137, .270), (.126, .271), (.119, .262, "white"), (.122, .232), (0, .232)], sides=22)
        m.lathe([(.122, .236), (.060, .238), (0, .237)], "soup", sides=18, closed=False)
        for k in range(7):
            a = k * 2.39996
            r = .030 + .012 * k
            m.bead((np.sin(a) * r, .237, np.cos(a) * r), (.012, .006, .010), ("leaf", "flame", "white")[k % 3], turn=(0, k * 50, 0), sides=6)
        for s in (-1, 1):
            m.cord([(s * .132, .224, -.026), (s * .164, .232, -.020), (s * .164, .232, .020), (s * .132, .224, .026)], .0085, "iron", sides=6, per=3)
        for k in range(3):
            a = k / 3 * 2 * np.pi + .5
            m.cord([(np.sin(a) * .095, .110, np.cos(a) * .095), (np.sin(a) * .128, .060, np.cos(a) * .128), (np.sin(a) * .140, 0, np.cos(a) * .140)], [.013, .011, .013], "iron", sides=6, per=3)
        # a stripe round its belly
        m.lathe([(.1418, .166), (.1424, .178), (.1408, .190)], "white", sides=22, closed=False)
    with m.part("fire", (.40, 0, 0)):
        for k, turn in enumerate((10, 72, 131)):
            with m.put((0, .016 + (k % 2) * .010, 0), (0, turn, (-4, 5, 3)[k])):
                m.cord([(-.088, 0, 0), (.088, 0, 0)], [.0170, .0150], "log", sides=7, per=1)
                for s in (-1, 1):
                    m.spot((s * .0885, 0, 0), .026, .026, "wood", up=(s, 0, 0), along=(0, 0, 1), sides=7, lift=.0045)
    for k in range(3):
        with m.part("flame%d" % (k + 1), (.62 + k * .10, 0, 0)):
            high = (.074, .058, .050)[k]
            m.cord([(0, 0, 0), (.004, high * .34, 0), (-.004, high * .70, 0), (.003, high, 0)], [.012, .021, .012, .001], "flame", sides=7, per=3)
            m.cord([(0, .002, -.010), (.002, high * .26, -.013), (0, high * .56, -.009)], [.007, .013, .001], "soup", sides=6, per=2)
    # The ladle: its bowl is at the origin, the handle goes up.
    with m.part("ladle", (0, .42, 0)):
        m.cord([(0, .014, 0), (.004, .09, 0), (-.003, .17, .002), (.002, .244, 0)], [.0100, .0088, .0092, .0110], "wood", sides=7, per=3)
        m.lathe([(0, -.020), (.022, -.014), (.030, .004), (.026, .008), (.018, -.002), (0, -.007)], "wood", sides=12, flat=.8)
        m.bead((.002, .248, 0), (.0125, .0110, .0125), "wood", sides=8)
    for k in range(3):
        with m.part("steam%d" % (k + 1), (.20 + k * .10, .42, 0)):
            wisp(m, "white")
    for k in range(3):
        with m.part("bit%d" % (k + 1), (.52 + k * .06, .42, 0)):
            m.board((0, 0, 0), (.020, .014, .018), ("leaf", "soup", "flame")[k], edge=.004)
    return m


def _ball(m):
    m.lathe([(.048 * float(np.sin(a)), .048 * -float(np.cos(a))) for a in np.linspace(0, np.pi, 9)], lambda b, s: "ball" if (s // 3) % 2 else "ball2", sides=18, crease=80)
    for s in (-1, 1):
        m.bead((0, s * .046, 0), (.013, .0045, .013), "mark", sides=8)


def ball():
    """The ball that cats throw to each other: a thing of its own."""
    m = Tool("ball", {"ball": RED, "ball2": LEMON, "mark": TURF})
    _ball(m)
    return m


def throwing():
    m = Tool("throwing", {"ball": RED, "ball2": LEMON, "wood": HONEY, "pale": PALE, "stone": ROCK, "mark": TURF})
    with m.part("ball", (0, .05, 0)):
        _ball(m)
    with m.part("stick", (.16, .10, 0)):
        m.lathe([(0, -.105, "pale"), (.0165, -.105), (.0205, -.099, "wood"), (.0215, .050), (.0210, .076, "mark"), (.0210, .086, "wood"), (.0195, .099), (.0160, .105, "pale"), (0, .105)], sides=12)
    with m.part("stone", (.30, .02, 0)):
        m.pebble((0, 0, 0), (.040, .014, .033), "stone", sides=11)
    return m


def straw():
    m = Tool("straw", {"stalk": ("cfcf72", "a3a650"), "ear": ("e3c46a", "b4913f"), "wing": ROSE, "wing2": LEMON, "body": COFFEE})
    # A stalk of grass in the corner of its mouth: it points along -z.
    with m.part("straw", (0, .03, 0)):
        m.cord([(0, 0, .010), (.004, .003, -.040), (.010, .012, -.085), (.014, .010, -.128)], [.0026, .0027, .0024, .0020], "stalk", sides=5, per=3)
        for k in range(7):
            t = k / 6
            p = np.array([.0135 + .002 * t, .011 - .012 * t * t, -.112 - .040 * t])
            for s in (-1, 1):
                m.bead(p + np.array([s * .0042, .001, .003 * s]), (.0036, .0036, .0078), "ear", turn=(0, -24 * s, 0), sides=5)
        m.leaf((.006, .006, -.060), (.040, .020, -.090), .010, "stalk", bow=.25)
    # A butterfly: its body, and a wing that turns about z.
    with m.part("bug", (.14, .05, 0)):
        m.bead((0, 0, 0), (.0042, .0042, .0140), "body", sides=7)
        m.bead((0, .001, -.014), (.0044, .0044, .0044), "body", sides=6)
        for s in (-1, 1):
            m.tube([(s * .001, .003, -.016), (s * .007, .010, -.026), (s * .010, .010, -.030)], .0009, "body", sides=3, per=1)
    for s, name in ((-1, "wing1"), (1, "wing2")):
        with m.part(name, (.24 + .05 * s, .05, 0)):
            for sign in (1, -1):
                up = [(0, 0, -.004), (s * .014, 0, -.026), (s * .034, 0, -.030), (s * .037, 0, -.014), (s * .022, 0, .000), (s * .028, 0, .010), (s * .022, 0, .024), (s * .008, 0, .020), (0, 0, .006)]
                m.poly([(x, .0007 * sign, z) for x, y, z in up] + [(s * .018, .0012 * sign, -.004)], [(k, (k + 1) % 9, 9) for k in range(9)], "wing", away=(0, -sign, 0))
                m.spot((s * .026, .0012 * sign, -.018), .010, .009, "wing2", up=(0, sign, 0), sides=7, lift=.0006)
                m.spot((s * .018, .0012 * sign, .012), .008, .007, "wing2", up=(0, sign, 0), sides=7, lift=.0006)
    return m


def heart():
    """What goes up from a cat that is stroked."""
    m = Tool("heart", {"heart": ("e8404f", "b8283c"), "light": ROSE})
    t = np.arange(18) / 18 * 2 * np.pi
    line = [(float(.0016 * 16 * np.sin(a) ** 3), float(.0016 * (13 * np.cos(a) - 5 * np.cos(2 * a) - 2 * np.cos(3 * a) - np.cos(4 * a)) + .003)) for a in t]
    m.cut(line, .016, "heart", edge=.006)
    m.spot((-.012, .012, .0082), .011, .008, "light", up=(0, 0, 1), along=(1, .7, 0), sides=7)
    m.spot((.012, .012, -.0082), .011, .008, "light", up=(0, 0, -1), along=(-1, .7, 0), sides=7)
    return m


MODELS = {"cat_heart": heart, "cat_ball": ball, "cat_broom": broom, "cat_knitting": knitting, "cat_book": book, "cat_easel": easel, "cat_mug": mug, "cat_accordion": accordion,
          "cat_pot": pot, "cat_throwing": throwing, "cat_straw": straw}
