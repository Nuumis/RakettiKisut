"""The sauna on the lake: its stove, the benches, a pail and a ladle, birch whisks, felt hats and a wet towel for a cat's head.
(scripts/lake/sauna.gd puts them there: Props.make("lake_stove") and so on.)"""
import numpy as np

from prop_kit import BRASS, DARK, DENIM, HONEY, IRON, LEAF, PALE, Prop, RED, ROPE, WHITE, WOOD, WOOD2, YELLOW, curve, ellipse, smooth

ASPEN = ("dcb887", "b28a5c")
ASPEN2 = ("cfa773", "a57c50")
STEEL = ("6d6a70", "444249")
STEEL2 = ("57545b", "38363d")
COPPER = ("d58a5b", "a35c3b")
EMBER = ("ffb347", "f08a3c")
FELT = ("b9b3a4", "8c8678")


def stove():
    """An iron stove full of stones, its door toward -Z with fire behind it; the pipe goes up to 3.0 metres."""
    m = Prop("lake_stove", {"iron": STEEL, "iron2": STEEL2, "stone": ("a5a09a", "77736f"), "stone2": ("8f8a86", "65615f"), "stone3": ("b7b0a4", "87817a"), "ember": EMBER, "flame": ("fff0b8", "ffd36a"), "brass": BRASS})
    # it stands on a slab of bricks
    m.beam([(-.44, .03, .02), (.44, .03, .02)], .86, .07, "stone2", across=(0, 0, 1), edge=.018)
    for x in (-.24, .24):
        for z in (-.20, .22):
            m.lathe([(.040, .06), (.030, .10), (.034, .17)], "iron2", at=(x, 0, z), sides=7, closed=False)
    c = lambda w, d, r: [(x * (w - r) + r * np.cos(a), z * (d - r) + r * np.sin(a)) for x, z, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)) for a in np.radians([a0, a0 + 45, a0 + 90])]
    with m.put((0, .43, .02), turn=(-90, 0, 0)):
        m.cut(c(.31, .30, .07), .54, "iron", edge=.020, crease=50)
    for y, w in ((.20, .325), (.70, .335)):
        with m.put((0, y, .02), turn=(-90, 0, 0)):
            m.cut(c(w, w - .01, .08), .045, "iron2", edge=.012, crease=50)
    # the basket for the stones: bars leaning out, and a ring round it
    for k in range(4):
        for s in np.linspace(-1, 1, 5):
            a, b = (s * .29, -.29), (s * .335, -.335)
            r = np.radians(90 * k)
            t = lambda p: (p[0] * np.cos(r) - p[1] * np.sin(r), p[0] * np.sin(r) + p[1] * np.cos(r) + .02)
            pa, pb = t(a), t(b)
            m.beam([(pa[0], .71, pa[1]), (pb[0], .90, pb[1])], .026, .012, "iron2", across=(np.cos(r), 0, np.sin(r)), edge=0, plain=True)
    ring = [(x * 1.0, .90, z + .02) for x, z in c(.345, .345, .09)]
    m.cord(ring + ring[:1], .028, "iron2", sides=6, per=1, ends=False)
    # stones, heaped round the pipe
    rng = np.random.default_rng(5)
    for level, (r, many, y, size) in enumerate(((.24, 9, .82, .17), (.225, 9, .92, .17), (.145, 6, 1.00, .17))):
        for i in range(many):
            a = (i + .5 * level) / many * 2 * np.pi
            q = r * (1 + .16 * abs(np.sin(2 * a)))
            m.pebble((np.sin(a) * q, y + rng.uniform(-.015, .02), .02 + np.cos(a) * q), (size * rng.uniform(.85, 1.15), size * rng.uniform(.62, .85), size * rng.uniform(.85, 1.1)), ["stone", "stone2", "stone3", "stone"][int(rng.integers(4))])
    # the pipe, with a collar and a damper
    m.lathe([(.075, .85), (.075, 3.0)], "iron2", at=(0, 0, .02), sides=12, closed=False)
    for y in (1.35, 2.15):
        m.lathe([(.076, y - .03), (.092, y - .02), (.092, y + .02), (.076, y + .03)], "iron", at=(0, 0, .02), sides=12, closed=False)
    m.beam([(.07, 1.62, .02), (.17, 1.62, .02)], .018, .018, "brass", edge=0, plain=True)
    m.dome((.17, 1.605, .02), .035, .035, "brass", sides=7, rows=2)
    # its door, a little window of fire with bars, a handle
    z = -.283
    m.cut([(-.17, .27), (.17, .27), (.17, .56), (.10, .62), (-.10, .62), (-.17, .56)], .035, "iron2", at=(0, 0, z), edge=.010)
    m.cut([(-.12, .33), (.12, .33), (.12, .52), (.07, .57), (-.07, .57), (-.12, .52)], .010, "ember", at=(0, 0, z - .020), edge=0)
    m.cut(smooth([(-.09, .335), (.09, .335), (.075, .42), (.035, .40), (.01, .52), (-.03, .43), (-.07, .46)], 2), .006, "flame", at=(0, 0, z - .026), edge=0)
    for x in (-.06, 0, .06):
        m.beam([(x, .32, z - .034), (x, .58, z - .034)], .013, .010, "iron", across=(1, 0, 0), edge=0, plain=True)
    m.cord([(.145, .38, z - .02), (.145, .38, z - .07), (.145, .50, z - .07), (.145, .50, z - .02)], .017, "brass", sides=6, per=2)
    m.beam([(-.26, .215, z - .02), (.26, .215, z - .02)], .05, .05, "iron2", across=(0, 1, 0), edge=.008)
    m.solid_box((0, .50, .02), (.74, 1.0, .74))
    m.marks["stones"] = [0, 1.06, -.03]
    return m


WIDE = 2.62


def benches():
    """Two steps to sit on, of pale aspen; zero is on the floor by the wall behind them, they reach .98 toward -Z. On the wall a rail to lean on."""
    m = Prop("lake_benches", {"wood": ASPEN, "wood2": ASPEN2, "leg": HONEY, "line": ("b98f5c", "8f6a42")})
    x = WIDE / 2
    for top, z0, z1 in ((.62, -.03, -.53), (.31, -.56, -.98)):
        n = 4
        for k in range(n):
            z = z0 + (z1 - z0) * (k + .5) / n
            m.beam([(-x, top - .02, z), (0, top - .022, z), (x, top - .02, z)], abs(z1 - z0) / n - .018, .040, "wood" if k % 2 else "wood2", across=(0, 0, 1), edge=.008, grain=2, ink="line", wob=.002)
        m.beam([(-x, top - .075, z1 - .012), (x, top - .075, z1 - .012)], .07, .030, "leg", across=(0, 1, 0), edge=.008)
        for s in (-1, -.05, 1):
            m.beam([(s * (x - .05), .0, z1 + .04), (s * (x - .05), top - .04, z1 + .04)], .07, .05, "leg", across=(1, 0, 0), edge=.010)
            m.beam([(s * (x - .05), top - .065, z0), (s * (x - .05), top - .065, z1 + .03)], .05, .05, "leg", across=(1, 0, 0), edge=.006)
    for y in (.90, 1.02):
        m.beam([(-x + .05, y, -.055), (x - .05, y, -.055)], .075, .026, "wood", across=(0, 1, 0), edge=.008, grain=2, ink="line")
    for s in (-.8, 0, .8):
        m.beam([(s * x, .84, -.02), (s * x, 1.08, -.02)], .05, .045, "leg", across=(1, 0, 0), edge=.006)
    m.solid_box((0, .30, -.28), (WIDE, .62, .54))
    m.solid_box((0, .145, -.77), (WIDE, .31, .44))
    return m


def pail():
    """A wooden pail with water and a rope handle."""
    m = Prop("lake_pail", {"wood": ASPEN, "wood2": ASPEN2, "band": COPPER, "water": ("7fc4b8", "4d9b92"), "shine": ("d6f0e4", "a8d8cc"), "rope": ROPE})
    n = 11
    for i in range(n):
        a = (i + .5) / n * 2 * np.pi
        d = np.array([np.sin(a), 0, np.cos(a)])
        side = (np.cos(a), 0, -np.sin(a))
        h = .24 + (.05 if i in (2, 8) else 0)
        m.beam([d * .118, d * .146 + (0, h, 0)], .082, .020, "wood" if i % 2 else "wood2", across=side, edge=.004)
    for y, r in ((.055, .136), (.185, .152)):
        m.lathe([(r, y - .014), (r + .006, y), (r, y + .014)], "band", sides=16, closed=False)
    m.lathe([(0, .195), (.128, .195)], "water", sides=14, closed=False)
    m.spot((.03, .196, -.03), .11, .035, "shine", along=(1, 0, .3))
    m.cord([(np.sin(2.5 / n * 6.283) * .15, .262, np.cos(2.5 / n * 6.283) * .15), (.10, .33, 0), (0, .36, 0), (-.10, .33, 0), (np.sin(8.5 / n * 6.283) * .15, .262, np.cos(8.5 / n * 6.283) * .15)], .018, "rope", sides=6)
    return m


def ladle():
    """The ladle: zero is where the hand holds it; the copper bowl is .40 ahead of it, toward -Z."""
    m = Prop("lake_ladle", {"wood": HONEY, "copper": COPPER, "in": ("7a4632", "5b3226"), "rope": RED})
    m.beam([(0, .0, .10), (0, .008, -.10), (0, .0, -.33)], [.030, .024, .020], .020, "wood", across=(1, 0, 0), edge=.006)
    m.lathe([(0, -.062), (.040, -.056), (.066, -.028), (.074, .008)], "copper", at=(0, .0, -.40), sides=12, closed=False)
    m.lathe([(.074, .008), (.064, .004), (.034, -.030), (0, -.038)], "in", at=(0, .0, -.40), sides=12, closed=False)
    m.cord([(0, .0, .095), (.018, -.02, .125), (0, -.05, .135), (-.018, -.02, .125), (0, .0, .095)], .008, "rope", sides=5)
    return m


def whisk(seed=1):
    """A whisk of birch twigs that hangs upside down: zero is the nail, it reaches .56 down."""
    m = Prop("lake_whisk", {"leaf": LEAF, "leaf2": ("7dbb63", "4d8f56"), "twig": WOOD, "rope": ROPE}, seed=seed)
    rng = np.random.default_rng(seed)
    m.lathe([(.012, -.02), (.032, -.04), (.026, -.12), (.036, -.21)], "twig", sides=8, closed=False)
    for y in (-.07, -.17):
        m.cord([(np.sin(a) * .032, y, np.cos(a) * .032) for a in np.linspace(0, 2 * np.pi, 7)], .012, "rope", sides=5, per=1, ends=False)
    m.cord([(0, -.03, 0), (.02, .0, 0), (0, .018, 0), (-.02, .0, 0), (0, -.03, 0)], .008, "rope", sides=5)
    for i in range(62):
        t = (i + .5) / 62
        a = i * 2.39996
        y = -.20 - .34 * t
        q = .035 + .115 * np.sin(np.pi * min(1.0, .18 + .72 * t))
        d = np.array([np.sin(a), 0, np.cos(a) * .72])
        root = d * q * .55 + (0, y + .05, 0)
        tip = d * (q + rng.uniform(.0, .02)) + (0, y - .045, 0)
        m.leaf(tuple(root), tuple(tip), .062, "leaf" if i % 3 else "leaf2", bow=.12, up=tuple(d + (0, .4, 0)), both=True, small=True)
    return m


def felt_hat():
    """A felt hat for the sauna: zero is the middle of the head it is made for, a ball of .19; a red loop on its tip and a fish sewn on it."""
    m = Prop("lake_felt_hat", {"felt": FELT, "felt2": ("a39d8d", "78735f"), "red": RED, "in": ("6f6a5e", "545046")})
    prof = [(.262, .030), (.268, .044), (.232, .075), (.216, .12), (.190, .20), (.140, .275), (.070, .325), (.0, .342)]
    m.lathe(prof, "felt", sides=18, folds=3, deep=.012, crease=60, closed=False)
    m.lathe([(.205, .085), (.258, .030)], "in", sides=18, crease=60, closed=False)
    m.cord([(np.sin(a) * .223, .092, np.cos(a) * .223) for a in np.linspace(0, 2 * np.pi, 15)], .016, "red", sides=5, per=1, ends=False)
    m.cord([(0, .335, 0), (.022, .365, 0), (0, .392, 0), (-.022, .365, 0), (0, .335, 0)], .012, "red", sides=5)
    s = .115
    fish = smooth([(-.5 * s, 0), (-.30 * s, .17 * s), (0, .20 * s), (.24 * s, .07 * s), (.46 * s, .20 * s), (.40 * s, 0), (.46 * s, -.20 * s), (.24 * s, -.07 * s), (0, -.20 * s), (-.30 * s, -.17 * s)], 2)
    with m.put((0, .165, -.208), turn=(18, 0, 0)):
        m.cut(fish, .012, "red", edge=.002)
    return m


def wet_towel(paint, stripe, name):
    """A little towel folded on a cat's head: zero is the crown."""
    m = Prop(name, {"cloth": paint, "stripe": stripe})
    m.beam([(-.082, -.012, .0), (-.045, .010, .0), (0, .016, 0), (.045, .010, .0), (.082, -.012, .0)], .105, .022, "cloth", across=(0, 0, 1), edge=.009)
    m.beam([(-.074, .006, .004), (-.040, .028, .004), (.004, .034, .004), (.046, .028, .004), (.076, .006, .004)], .098, .020, "cloth", across=(0, 0, 1), edge=.009)
    for z in (-.026, .030):
        m.beam([(-.070, .0165, z), (-.040, .0385, z), (.004, .0447, z), (.046, .0385, z), (.072, .0165, z)], .012, .004, "stripe", across=(0, 0, 1), edge=0, plain=True)
    return m


MODELS = {
    "prop_lake_stove": stove,
    "prop_lake_benches": benches,
    "prop_lake_pail": pail,
    "prop_lake_ladle": ladle,
    "prop_lake_whisk": whisk,
    "prop_lake_felt_hat": felt_hat,
    "prop_lake_wet_towel": lambda: wet_towel(WHITE, RED, "lake_wet_towel"),
    "prop_lake_wet_towel_2": lambda: wet_towel(("a9cfd2", "76a3aa"), WHITE, "lake_wet_towel_2"),
}
