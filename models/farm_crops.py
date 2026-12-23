"""What grows in the garden of the farm (scripts/farm/bed.gd): one plant of each kind, green and ripe, and what is pulled up.
Each stands on the earth at zero; scripts/farm/bed.gd makes it grow by its size."""
import numpy as np

from prop_kit import LEAF, MOSS, Prop, RED, WHITE, WOOD2, YELLOW, unit
from props_garden import FRESH, SOIL2, _feather, _soil_row
from prop_kit import SOIL
from props_food import CARROT, pumpkin

LINE = ("c4602a", "974720")
GREENS = {"leaf": ("6fae4e", "4a8240"), "leaf2": FRESH}


def sprout():
    """Two round first leaves on a pale stalk, and a small third one between them."""
    m = Prop("crop_sprout", {"leaf": ("9ccb5e", "6c9a42"), "stem": ("c5dc92", "9dba6b")})
    m.tube([(0, -.01, 0), (.004, .030, .002), (0, .060, 0)], [.0060, .0050, .0045], "stem", sides=5, per=1)
    for a in (.4, 3.5):
        d = np.array([np.sin(a), 0, np.cos(a)])
        m.leaf(d * .002 + (0, .056, 0), d * .072 + (0, .080, 0), .050, "leaf", bow=.16, up=(0, 1, 0))
    m.leaf((0, .058, 0), (.012, .100, .010), .022, "leaf", bow=.1, up=(1, .2, 0))
    return m


def soil():
    """A bed of dark earth, 1.5 m long, with four hollows for what is sown."""
    m = Prop("crop_soil", {"soil": SOIL, "soil2": SOIL2})
    _soil_row(m, 1.62, .56, .10)
    for x in (-.555, -.185, .185, .555):
        m.lathe([(.050, .090), (.028, .078), (0, .072)], "soil2", at=(x, 0, 0), sides=8, closed=False, crease=60)
    return m


def _carrot_top(m, y, big=1.0):
    for j in range(6):
        a = j / 6 * 2 * np.pi + .3
        lean = .28 if j % 2 else .75
        _feather(m, (np.sin(a) * .010, y, np.cos(a) * .010), (np.sin(a) * lean, 1.0, np.cos(a) * lean), m.rng.uniform(.21, .26) * big * (1.12 if j % 2 else .95), .058 * big, "leaf" if j % 3 else "leaf2", lobes=3)


def carrot_green():
    m = Prop("crop_carrot_green", dict(GREENS))
    _carrot_top(m, 0.0, .92)
    return m


def carrot_ripe():
    """Its orange shoulders show above the earth."""
    m = Prop("crop_carrot_ripe", dict(GREENS, carrot=CARROT))
    m.lathe([(.050, -.020), (.050, .012), (.040, .030), (.012, .036), (0, .034)], "carrot", sides=9, crease=70, closed=False)
    _carrot_top(m, .028, 1.16)
    return m


def _root(m, at=(0, 0, 0), turn=(0, 0, 0), r=.050, long=.26):
    with m.put(at, turn):
        m.lathe([(0, -long), (.16 * r, -.97 * long), (.42 * r, -.72 * long), (.74 * r, -.38 * long), (.98 * r, -.10 * long), (.92 * r, -.02 * long), (.45 * r, .02 * long), (0, .015 * long)], "carrot", sides=10, crease=80, closed=False)
        for y, b in ((-.16, 2.4), (-.30, .5), (-.42, 3.9), (-.55, 1.5)):
            w = r * (1.0 + y * .85)
            m.ribbon([(np.sin(b + q) * w, y * long, np.cos(b + q) * w) for q in (0, .5, 1.0)], .007, "line", up=(np.sin(b + .5), 0, np.cos(b + .5)), lift=.004)


def carrot_pulled():
    """A whole big carrot: zero is where its leaves begin, where she holds it."""
    m = Prop("crop_carrot_pulled", dict(GREENS, carrot=CARROT, line=LINE))
    _root(m, r=.058, long=.30)
    _carrot_top(m, .004, 1.10)
    return m


def carrot_funny():
    """The carrot with two legs and a face; it stands on its feet and looks toward -Z."""
    m = Prop("crop_carrot_funny", dict(GREENS, carrot=CARROT, line=LINE, dark=("43291f", "2e1c15"), rose=("ee8a8a", "c9606a"), white=("fffbe2", "e6dcb4")))
    m.lathe([(.050, .118), (.060, .160), (.066, .230), (.060, .285), (.030, .310), (0, .308)], "carrot", sides=12, crease=80, closed=False)
    m.lathe([(0, .108), (.050, .118)], "carrot", sides=12, crease=80, closed=False)
    for s in (-1, 1):
        m.tube([(.026 * s, .125, 0), (.040 * s, .070, -.006), (.034 * s, .028, 0), (.040 * s, .010, -.030)], [.030, .024, .019, .017], "carrot", sides=7, per=2)
        m.tube([(.058 * s, .205, 0), (.094 * s, .190, -.012), (.108 * s, .225, -.022)], [.013, .011, .007], "carrot", sides=6, per=2)
        m.bead((.023 * s, .238, -.060), (.0085, .0115, .005), "dark")
        m.bead((.021 * s, .243, -.0645), (.003, .003, .002), "white")
        m.bead((.038 * s, .218, -.053), (.009, .006, .004), "rose")
    m.tube([(-.013, .216, -.063), (0, .208, -.0655), (.013, .216, -.063)], .0026, "dark", sides=4, per=2)
    for y, b in ((.170, .6), (.275, 3.6), (.150, 3.0)):
        m.ribbon([(np.sin(b + q) * .063, y, np.cos(b + q) * .063) for q in (0, .5, 1.0)], .006, "line", up=(np.sin(b + .5), 0, np.cos(b + .5)), lift=.004)
    _carrot_top(m, .305, .72)
    return m


def _strawberry_plant(m, fruits):
    rng = m.rng
    c = np.zeros(3)
    for j in range(7):
        a = j / 7 * 2 * np.pi + rng.uniform(-.2, .2)
        lean = .45 if j % 2 else 1.0
        d = np.array([np.sin(a), 0, np.cos(a)])
        tip = c + d * .115 * lean + (0, .180 - .072 * lean, 0)
        m.cord([c, tip], .0055, "leaf2", sides=3, per=1, ends=False)
        for b in (-1.2, 0, 1.2):
            e = np.array([np.sin(a + b), 0, np.cos(a + b)])
            m.leaf(tip - e * .006, tip + e * .095 - (0, .020, 0), .088, "leaf" if j % 3 else "leaf2", bow=.14, up=(0, 1, 0), both=False)
    for j, (a, q) in enumerate(((3.6, .175), (2.2, .185), (.4, .175), (5.2, .180))):
        d = np.array([np.sin(a), 0, np.cos(a)])
        p = c + d * q
        if not fruits:
            if j % 2 == 0:
                m.bloom(p * .7 + (0, .175, 0), .066, "white", "yellow", petals=5, turn=(-24, 0, -14), cup=.12, both=False)
                m.cord([c, p * .7 + (0, .170, 0)], .0040, "leaf2", sides=3, per=1, ends=False)
            continue
        m.cord([c + (0, .03, 0), p + (0, .092, 0), p + (0, .070, 0)], .0038, "leaf2", sides=3, per=1, ends=False)
        q = .044
        with m.put(p + (0, .076, 0), (160, a * 50, 12)):
            m.lathe([(.55 * q, .03 * q), (1.0 * q, .62 * q), (.68 * q, 1.42 * q), (0, 2.0 * q)], "red", sides=7, crease=80, closed=False)
            star = [(np.sin(b) * w * q, y * q, np.cos(b) * w * q) for b, w, y in ((i * np.pi / 5, *((1.30, .62) if i % 2 == 0 else (.62, .02))) for i in range(10))]
            m.poly(star + [(0, -.06 * q, 0)], [(i, (i + 1) % 10, 10) for i in range(10)], "leaf2", 20, away=(0, 5 * q, 0))


def strawberry_green():
    m = Prop("crop_strawberry_green", {"leaf": LEAF, "leaf2": FRESH, "white": WHITE, "yellow": YELLOW})
    _strawberry_plant(m, False)
    return m


def strawberry_ripe():
    m = Prop("crop_strawberry_ripe", {"leaf": LEAF, "leaf2": FRESH, "red": RED})
    _strawberry_plant(m, True)
    return m


def _pumpkin_leaf(m, x, z, a, up, size=.125, paint="leaf"):
    root = np.array([x, 0, z])
    tip = np.array([np.sin(np.radians(a)), 0, np.cos(np.radians(a))])
    side = np.array([tip[2], 0, -tip[0]])
    c = root + (0, up, 0) + tip * .02
    m.cord([root, c], .0070, "stem", sides=3, per=1, ends=False)
    rim = [(-.35, -.55), (-.95, -.50), (-.80, .05), (-1.0, .55), (-.40, .60), (0, 1.0), (.40, .60), (1.0, .55), (.80, .05), (.95, -.50), (.35, -.55)]
    pts = [c] + [c + side * u * size + tip * v * size - (0, .30 * size * (u * u + v * v) - .02 * (i % 2), 0) for i, (u, v) in enumerate(rim)]
    m.thin(pts, [(0, 1 + i, 1 + (i + 1) % 11) for i in range(11)], paint, up=(0, 1, 0))


def pumpkin_green():
    m = Prop("crop_pumpkin_green", {"leaf": LEAF, "leaf2": FRESH, "stem": MOSS, "yellow": YELLOW})
    for k, (x, z, a, up) in enumerate(((0, .02, 10, .17), (.05, -.06, 130, .12), (-.06, -.05, 230, .14), (-.05, .08, 320, .10), (.09, .06, 60, .09))):
        _pumpkin_leaf(m, x, z, a, up, .115, "leaf2" if k == 1 else "leaf")
    m.bloom((.02, .20, -.10), .115, "yellow", "yellow", petals=5, turn=(-30, 0, 0), cup=.6)
    m.cord([(0, 0, 0), (.02, .19, -.09)], .006, "stem", sides=3, per=1, ends=False)
    return m


def pumpkin_ripe():
    """The leaves and the vine only: the pumpkin itself is another model, for it is lifted out."""
    m = Prop("crop_pumpkin_ripe", {"leaf": LEAF, "leaf2": FRESH, "stem": MOSS})
    m.cord([(-.30, .02, .10), (-.18, .07, .17), (.0, .04, .20), (.18, .07, .15), (.28, .02, .02)], .0100, "stem", sides=4, per=2)
    for k, (x, z, a, up) in enumerate(((-.24, .10, 280, .16), (-.12, .20, 350, .12), (.14, .20, 30, .17), (.27, .06, 90, .12), (-.27, -.08, 240, .09), (.24, -.12, 130, .08))):
        _pumpkin_leaf(m, x, z, a, up, .125, "leaf2" if k % 3 == 1 else "leaf")
    return m


def pea(ripe):
    m = Prop("crop_pea_ripe" if ripe else "crop_pea_green", dict({"wood": WOOD2, "leaf": FRESH, "leaf2": LEAF, "stem": MOSS}, **({"pod": ("b9dc6c", "84ab48")} if ripe else {"white": WHITE, "rose": ("f2b8c6", "cb8a9c")})))
    rng = m.rng
    m.cord([(0, -.04, 0), (.006, .30, .004), (-.004, .62, 0)], [.0125, .011, .009], "wood", sides=5, per=1)
    line = [(np.sin(t * 13) * .026 * (1.2 - t), t * .60 + .01, np.cos(t * 13) * .026 * (1.2 - t)) for t in np.linspace(0, 1, 14)]
    m.cord(line, .0055, "stem", sides=4, per=1)
    for k in range(13):
        t = .06 + .90 * k / 12
        a = k * 2.4
        d = np.array([np.sin(a), 0, np.cos(a)])
        p = np.array([0, t * .60, 0]) + d * .022
        long = .105 * (1.15 - .5 * t)
        m.leaf(p, p + d * long + (0, long * .45, 0), long * .72, "leaf" if k % 3 else "leaf2", bow=.18, up=(0, 1, 0))
    for k in range(6 if ripe else 4):
        t = .22 + .12 * k
        a = k * 2.4 + 1.1
        d = np.array([np.sin(a), 0, np.cos(a)])
        p = np.array([0, t * .60, 0]) + d * .060
        if ripe:
            m.cord([p, p + d * .020 - (0, .055, 0), p + d * .008 - (0, .125, 0)], [.006, .0150, .005], "pod", sides=5, per=2)
        else:
            m.bloom(p, .048, "white" if k % 2 else "rose", None, petals=4, turn=(-60, np.degrees(a) + 180, 0), cup=.3)
    return m


MODELS = {
    "prop_crop_soil": soil,
    "prop_crop_sprout": sprout,
    "prop_crop_carrot_green": carrot_green,
    "prop_crop_carrot_ripe": carrot_ripe,
    "prop_crop_carrot_pulled": carrot_pulled,
    "prop_crop_carrot_funny": carrot_funny,
    "prop_crop_strawberry_green": strawberry_green,
    "prop_crop_strawberry_ripe": strawberry_ripe,
    "prop_crop_pumpkin_green": pumpkin_green,
    "prop_crop_pumpkin_ripe": pumpkin_ripe,
    "prop_crop_pea_green": lambda: pea(False),
    "prop_crop_pea_ripe": lambda: pea(True),
}
