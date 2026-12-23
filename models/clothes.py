"""More clothes for the body: the one-pieces, shirts, trousers, skirts and coats of the area vaatteet (twelve costumes
among them). Made with the tools of hero_wear.py, whose beginning tells how; hats, shoes and bags are in clothes_more.py.
What is new here: _suit() (everything in one piece from the neck to the ankles), _tiers() (ruffles one over the other),
_sailor() (the broad collar of a sailor), _wide_sleeves()."""
import numpy as np

import clay
from clay import F
from hero_rig import smooth
from hero_wear import (BODICE, COAT, DUNGAREE_HIPS, HIPS, HOODIE, JACKET, JACKET_SLEEVE, LONG_LEG, LONG_SLEEVE, SHIRT, SHORT_LEG, SHORT_SLEEVE,
                       SWEATER, TANK, WHITE, WIDE_LEG, YELLOW, Wear, _bib, _collar_points, _edge, _fluffy, _front_edge, _hem, _hollow, _hood, _lobes,
                       _petals, _pockets, _points, _puffs, _sash, _skirt, _sleeves, _trousers, box, facing)

RED = ("d4323e", "a32134")
DARK = ("4a4460", "2e2a42")
GREEN = ("7db95c", "4f8a4c")
STONE = ("b9b2a4", "8f887c")

# The whole body in one piece, from the crotch to the neck.
SUIT = [(.312, .074, .054, .002), (.332, .106, .084, .002), (.362, .114, .098, .002), (.415, .1120, .0985, .001), (.480, .1060, .0940, .001), (.545, .1070, .0930, .002), (.580, .0980, .0815, .004),
        (.604, .0670, .0600, .006), (.616, .0530, .0510, .006)]


def _more(rows, out):
    """The same round, that much further out."""
    return [(r[0], r[1] + out, r[2] + out) + tuple(r[3:]) for r in rows]


def _suit(m, rows=SUIT, legs=LONG_LEG, sleeves=LONG_SLEEVE, cuff=("trim", .0355, .016), ankle=None, paint="cloth"):
    """Everything in one piece. ankle = (paint, how wide, how long): ribbed ends of the legs; None leaves them open."""
    m.round(rows, paint, melt=.03)
    m.ball((0, .326, .004), (.062, .054, .076), paint, melt=.03)
    end = legs[-1][0]

    def leg(a, s):
        m.round([(y, w, d, .002) for y, w, d in legs], paint, a, melt=.022)
        if ankle:
            m.round([(end - ankle[2], ankle[1], ankle[1] + .002, .002), (end + .002, ankle[1] + .003, ankle[1] + .005, .002)], ankle[0], a, soft=.004, melt=.004)
        m.mouth(a, end - (ankle[2] if ankle else 0))
    m.limbs("leg", leg)
    if sleeves:
        _sleeves(m, sleeves, paint, cuff=cuff)
    m.rows = m._even(rows)


def _zip(m, low, high, paint="third", wide=.0062, pull=True):
    m.band([(0, y, False) for y in np.linspace(low, high, 9)], wide, .0030, paint, .0015, 1)
    if pull:
        m.bead(m.front(0, high - .012, .0080), (.0070, .0125, .0040), paint, sides=7)


def _egg(x, y, wide, high):
    """The edge of an egg on the trunk, for panel()."""
    return lambda px, py: (np.sqrt(((px - x) / wide) ** 2 + ((py - y) / high) ** 2) - 1.0) * min(wide, high)


def _tiers(m, tiers, folds=17, much=.0065, deep=.94):
    """Ruffles one over the other. A tier is (paint, its top, its hem, half width at its top, and at its hem); the lowest first."""
    for i, (paint, top, hem, inner, outer) in enumerate(tiers):
        rows = [(hem, outer, outer * deep), (hem + (top - hem) * .45, inner + (outer - inner) * .74, (inner + (outer - inner) * .74) * deep), (top, inner, inner * deep)]
        m.round(rows, paint, folds=(folds, much, top - .004, hem, i * 1.3), soft=.005, melt=.0015)


def _sailor(m, line="third", paint="trim", tie="third", deep=.505):
    """The broad collar of a sailor: a square at the back, two long flaps in front, a stripe round it, and a scarf tied in it."""
    for s in (-1, 1):
        m.rope([(.006 * s, deep + .010, -.0925), (.026 * s, deep + .042, -.0935), (.050 * s, .578, -.0790), (.0700 * s, .5985, -.0400), (.0750 * s, .6060, .006), (.0660 * s, .6090, .048)],
               [.0090, .0165, .0235, .0265, .0280, .0260], paint, None, .003, per=5, flat=((0, .62, -.72), .38))
        m.seam([(.022 * s, deep + .004, False), (.052 * s, deep + .044, False), (.0800 * s, .574, False)], .0030, line, .0085)
    m.panel(m.rows, box(0, .562, .080, .050, .010), .0055, .0120, paint, melt=.003, back=True)
    m.seam([(-.0720, .592, True), (-.0720, .556, True), (-.0705, .5215, True), (-.036, .5205, True), (0, .520, True), (.036, .5205, True), (.0705, .5215, True), (.0720, .556, True), (.0720, .592, True)], .0030, line, .0130)
    if tie:
        at = m.front(0, deep + .006, .012)
        for s in (-1, 1):
            m.rope([at, at + np.array((.018 * s, -.024, -.004), F), at + np.array((.029 * s, -.056, -.002), F)], [.0075, .0125, .0145], tie, None, .002, per=4, flat=((0, 0, 1), .45))
        m.ball(at, (.0140, .0125, .0105), tie, melt=.002)


# ------------------------------------------------------------ dresses for girls

def sailor_dress():
    """For somebody with a boat: a broad collar, a red scarf, sharp folds and a stripe above the hem."""
    m = Wear("wear_sailor_dress", tris=2800, skirt=(.462, .345), third=RED)
    m.round(BODICE)
    wide = [(.034, .022, .027), (.014, .0430, .0470), (-.018, .0500, .0520), (-.046, .0510, .0525), (-.062, .0470, .0480)]
    m.limbs("arm", lambda a, s: (m.round(wide, "cloth", a, (7, .003, .02, -.03), melt=.012), _edge(m, wide, -.062, -.048, limb=a), m.mouth(a, -.062)))
    top, hem, broad = .470, .284, .202
    _skirt(m, top, hem, broad, (13, .0100), hollow=None)
    long = top - hem
    rows = [(hem, broad, broad * .94), (hem + long * .33, .0915 + (broad - .092) * .727, (.0915 + (broad - .092) * .727) * .94)]
    _edge(m, rows, hem + .016, hem + .027, folds=(13, .0100, top - .02, hem))
    _hollow(m, hem, broad, long, folds=(13, .0100, top - .02, hem))
    m.round([(.456, .0985, .0885, .002), (.478, .0965, .0865, .002)], "trim", soft=.005, melt=.001)
    m.rows = m._even(BODICE)
    _sailor(m)
    return m


def folk_dress():
    """The dress of a midsummer dance: a laced bodice, a white blouse, a long striped skirt and an apron."""
    m = Wear("wear_folk_dress", tris=2600, skirt=(.462, .340), vest=("a8385f", "7d2646"), shirt=WHITE, lace=YELLOW, cell=.0099)
    m.round(BODICE, "shirt")

    def arm(a, s):
        rows = [(.036, .026, .028), (.018, .046, .048), (-.020, .0540, .0550), (-.068, .0560, .0570), (-.094, .0500, .0510), (-.102, .0370, .0380)]
        m.round(rows, "shirt", a, (8, .0040, .03, -.03, .4 * s), melt=.010)
        a.ring((0, -.105, 0), .0370, .0075, "trim", melt=.002)
        m.mouth(a, -.112)
    m.limbs("arm", arm)
    top, hem, broad = .470, .232, .216
    fold = (12, .0085)
    _skirt(m, top, hem, broad, fold, hollow=None)
    rows = [(hem, broad, broad * .94), (hem + .08, .184, .173)]
    _edge(m, rows, hem, hem + .020, folds=(12, .0085, top - .02, hem))
    _hollow(m, hem, broad, top - hem, folds=(12, .0085, top - .02, hem))
    # The apron: a white cloth over the front of the skirt, with a border.
    long = top - hem
    skirt = [(hem, broad, broad * .94), (hem + long * .33, .0920 + (broad - .092) * .7225, (.092 + (broad - .092) * .7225) * .94), (hem + long * .67, .092 + (broad - .092) * .405, (.092 + (broad - .092) * .405) * .94), (top, .092, .083)]
    apron = lambda x, y: np.maximum(np.abs(x) - (.040 + (.470 - y) * .30), (hem + .040) - y + .9 * np.maximum(np.abs(x) - .060, 0) ** 1.4)
    m.panel(skirt, apron, .0090, .0200, "shirt", melt=.002)
    m.panel(skirt, lambda x, y: np.maximum(apron(x, y) - .001, y - (hem + .057)), .0125, .0190, "vest", melt=.001)
    # The bodice: a deep round neck in front, high at the back.
    m.panel(BODICE, lambda x, y: np.maximum(y - (.522 + 1.9 * np.maximum(np.abs(x) - .026, 0)), .458 - y), .0040, .0110, "vest", melt=.001)
    m.panel(BODICE, lambda x, y: np.maximum(y - .590, .458 - y), .0040, .0110, "vest", melt=.001, back=True)
    m.rows = m._even(BODICE)
    m.round([(.453, .1035, .0935, .002), (.472, .1010, .0905, .002)], "vest", soft=.005, melt=.001)
    m.rows = m._even(BODICE)
    for k in range(3):
        y = .482 + k * .0145
        for s in (-1, 1):
            m.band([(-.0135 * s, y, False), (0, y + .0065, False), (.0135 * s, y + .013, False)], .0022, .0018, "lace", .0105, 1)
    for s in (-1, 1):
        for k in range(4):
            m.bead(m.front(.0150 * s, .481 + k * .0142, .0105), .0042, "lace", sides=5)
    m.collar(.6065, .0480, .0095, "shirt")
    m.bead(m.front(0, .578, .006), (.0105, .0105, .0055), "lace", sides=8)
    return m


def ballet_dress():
    """A dancer's: a smooth top with thin straps and a stiff round skirt like a flower lying on the water."""
    m = Wear("wear_ballet_dress", tris=2000, cell=.0084, skirt=(.452, .425), gem=YELLOW)
    rows = [(.380, .097, .086, .001), (.440, .0925, .0820, .001), (.470, .0900, .0800, .002), (.510, .0930, .0830, .002), (.545, .0985, .0865, .002), (.560, .0965, .0835, .002)]
    m.round(rows, soft=.007)
    # Her top ends in two soft points in front.
    for s in (-1, 1):
        m.ball((.036 * s, .557, -.0660), (.038, .022, .024), "cloth", melt=.010)
    _petals(m, 13, .455, .030, .238, 7, .064, .0172, "trim", melt=.007)
    _petals(m, 13, .441, .030, .228, 19, .062, .0172, "cloth", .5, melt=.007)
    _petals(m, 11, .428, .034, .196, 33, .062, .0172, "trim", .25, melt=.007)
    m.ball((0, .322, .004), (.066, .052, .080), "cloth", melt=.016)
    m.round([(.335, .098, .082, .003), (.372, .100, .088), (.430, .098, .088)], "cloth", soft=.01, melt=.01)
    m.limbs("leg", lambda a, s: m.round([(.040, .052, .058, .003), (.0, .0625, .0645, .003), (-.026, .0615, .0635, .002)], "cloth", a, melt=.016))
    m.round([(.455, .0975, .0875, .001), (.476, .0945, .0845, .002)], "trim", soft=.005, melt=.001)
    m.rows = m._even(SHIRT)
    for s in (-1, 1):
        m.band([(.046 * s, .558, False), (.050 * s, .580, False), (.055 * s, .598, False), (.057 * s, .609, None, .002), (.054 * s, .598, True), (.046 * s, .575, True), (.034 * s, .545, True)], .0060, .0034, "trim", .0015)
    m.rows = m._even(rows)
    for k in range(3):
        m.bead(m.front(0, .536 - k * .022, .003), .0062 - k * .0006, "gem", sides=7)
    m.bead(m.front(0, .465, .010), (.0135, .0115, .0065), "gem", sides=8)
    return m


def tiered_dress():
    """Five ruffles, each of its own colour: a rainbow that can be worn."""
    m = Wear("wear_tiered_dress", tris=3500, cell=.0092, skirt=(.462, .345), one=("f0a04a", "c47a30"), two=("ffd34f", "dd9f2e"), three=("7db95c", "4f8a4c"), four=("649fbd", "467c9c"))
    m.round(BODICE)
    m.limbs("arm", lambda a, s: (m.round([(.036, .026, .028), (.018, .046, .048), (-.008, .0560, .0570), (-.030, .0600, .0610)], "cloth", a, (9, .0050, .03, -.02, .4 * s), melt=.008), m.mouth(a, -.030)))
    _tiers(m, [("four", .345, .276, .160, .206), ("three", .385, .312, .138, .186), ("two", .420, .350, .118, .166), ("one", .448, .388, .102, .146), ("cloth", .474, .424, .088, .124)], 15, .0068)
    _hollow(m, .276, .206, .195, folds=(15, .0068, .34, .276, 0))
    m.round([(.464, .0965, .0865, .002), (.482, .0955, .0855, .002)], "trim", soft=.005, melt=.001)
    m.rows = m._even(BODICE)
    m.collar(.6065, .0480, .0100)
    m.patch(0, .530, (.019, .0075, .019), "trim", melt=.001)
    return m


def petal_dress():
    """A flower fairy's: petals hang down round her, and there are leaves at her neck and round the waist."""
    m = Wear("wear_petal_dress", tris=2700, cell=.0092, skirt=(.462, .350), leaf=GREEN)
    m.round(BODICE)
    rows = [(.300, .150, .141), (.38, .124, .116), (.468, .090, .081)]
    m.round(rows, "cloth", soft=.005, melt=.004)
    _hollow(m, .300, .150, .165)
    _petals(m, 9, .462, .066, .215, 62, .058, .0190, "cloth", .5, melt=.002)
    _petals(m, 9, .468, .070, .172, 57, .052, .0190, "trim", melt=.002)
    # Leaves over the petals, and under her chin.
    _petals(m, 9, .478, .074, .066, 50, .022, .0105, "leaf", .5, melt=.002)
    m.round([(.462, .0965, .0865, .002), (.482, .0950, .0850, .002)], "leaf", soft=.006, melt=.002)
    m.rows = m._even(BODICE)
    _petals(m, 9, .606, .034, .062, 28, .0205, .0100, "leaf", .5, melt=.002)
    m.ring((0, .608, .006), .0470, .0090, "leaf", None, .003)
    # A petal over each shoulder.
    m.limbs("arm", lambda a, s: [a.ball((.026 * np.sin(t) * 1.4 + .004 * s, -.020, -.026 * np.cos(t) * 1.4), (.027, .044, .027), "trim" if k % 2 else "cloth", melt=.004) for k, t in enumerate(np.radians((20, 80, 140, 200, 260, 320)))] and [m.mouth(a, -.058)])
    return m


def party_dress():
    """Velvet for a feast: long sleeves, a white collar, a big bow at the waist and lace under the hem."""
    m = Wear("wear_party_dress", tris=2750, cell=.0094, skirt=(.462, .340), petticoat=WHITE, third=YELLOW)
    m.round(BODICE)

    def arm(a, s):
        rows = [(.038, .026, .028), (.020, .050, .052), (-.012, .0600, .0610), (-.045, .0560, .0570), (-.066, .0420, .0430), (-.110, .0410, .0420), (-.160, .0405, .0415), (-.196, .0390, .0400)]
        m.round(rows, "cloth", a, (8, .0035, .03, -.02, .4 * s), melt=.010)
        m.round([(-.208, .0400, .0410), (-.188, .0435, .0445)], "trim", a, soft=.005, melt=.002)
        m.mouth(a, -.208)
    m.limbs("arm", arm)
    _skirt(m, .470, .270, .208, (9, .0125), hollow=None)
    m.round([(.247, .213, .200), (.264, .207, .195), (.290, .190, .179)], "petticoat", folds=(24, .0050, .29, .250), soft=.004, melt=.002)
    _hollow(m, .247, .211, .215, "petticoat")
    m.round([(.458, .1000, .0900, .002), (.488, .0975, .0875, .002)], "trim", soft=.006, melt=.001)
    m.rows = m._even(BODICE)
    _lobes(m, big=1.45, y=.588)
    # The bow in front.
    at = np.array((0, .474, -.0960), F)
    for s in (-1, 1):
        m.rope([at, at + (.026 * s, .021, -.006), at + (.057 * s, .019, .006), at + (.057 * s, -.016, .006), at + (.026 * s, -.015, -.006), at], [.0085, .0120, .0135, .0135, .0120, .0085], "trim", None, .003, per=4, flat=((0, 0, 1), .75))
        m.ball(at + (.036 * s, .001, .002), (.024, .014, .008), "trim", melt=.003)
    m.ball(at + (0, 0, -.004), (.0135, .0150, .0125), "third", melt=.002)
    m.bead(m.front(0, .572, .008), (.0090, .0090, .0055), "third", sides=8)
    return m


def knit_dress():
    """A long warm jumper that became a dress: a rolled collar, ribbed edges."""
    m = Wear("wear_knit_dress", tris=2200, cell=.0092, skirt=(.462, .345))
    rows = [(.296, .158, .147, 0), (.330, .156, .145, 0), (.390, .138, .126, 0), (.440, .120, .108, 0), (.500, .109, .097, .001), (.545, .111, .097, .002), (.584, .102, .086, .004), (.610, .074, .067, .006), (.622, .058, .056, .006)]
    m.round(rows)
    m.round([(.280, .1465, .1360, 0), (.312, .1560, .1450, 0)], "trim", soft=.007, melt=.004)
    _hollow(m, .280, .1465, .165, deep=.93)
    _sleeves(m, [(.038, .026, .029), (.016, .052, .054), (-.030, .0555, .0565), (-.080, .0540, .0550), (-.115, .0520, .0530), (-.160, .0520, .0530), (-.196, .0480, .0490)], cuff=("trim", .0385, .021))
    m.ring((0, .617, .006), .0535, .0185, "trim", None, .004)
    m.rows = m._even(rows)
    for s in (-1, 1):
        m.panel(rows, box(.070 * s, .372, .032, .028, .010), .0030, .0100, "cloth", melt=.001)
        m.panel(rows, box(.070 * s, .398, .033, .0070, .004), .0050, .0110, "trim", melt=.001)
    return m


def berry_dress():
    """As round as a berry: the skirt is gathered in at its hem, and there are leaves round the neck."""
    m = Wear("wear_berry_dress", tris=2900, cell=.0092, skirt=(.462, .345), leaf=GREEN)
    m.round(BODICE)
    _puffs(m, cuff="leaf")
    rows = [(.276, .112, .105), (.288, .150, .141), (.315, .1880, .1770), (.350, .1940, .1825), (.395, .1700, .1590), (.440, .118, .109), (.472, .090, .081)]
    m.round(rows, "cloth", folds=(10, .0080, .46, .38), soft=.006, melt=.006)
    m.round([(.262, .1130, .1060), (.284, .1160, .1090)], "leaf", soft=.005, melt=.002)
    m.round([(.24, .096, .090), (.268, .096, .090), (.292, .128, .119), (.318, .1660, .1550), (.350, .1740, .1630), (.392, .1520, .1410), (.430, .098, .089)], None, soft=.004, melt=.002, how="cut")
    m.round([(.24, .1010, .0950), (.272, .1010, .0950), (.294, .134, .125), (.320, .1720, .1610), (.350, .1800, .1690), (.392, .1580, .1470), (.434, .104, .095)], "inside", soft=.002, melt=0, how="paint")
    _petals(m, 8, .476, .070, .088, 52, .030, .0110, "leaf", .5, melt=.002)
    m.round([(.462, .0965, .0865, .002), (.482, .0950, .0850, .002)], "leaf", soft=.006, melt=.002)
    _petals(m, 8, .606, .034, .072, 26, .0245, .0105, "leaf", .5, melt=.002)
    m.ring((0, .608, .006), .0470, .0095, "leaf", None, .003)
    return m


# ------------------------------------------------------------ costumes and overalls

def overall():
    """What somebody wears who races or repairs rockets: a zip, a belt, pockets, and a broad stripe down each side."""
    m = Wear("wear_overall", tris=1950, cell=.0100, third=("ffd34f", "dd9f2e"))
    _suit(m, legs=WIDE_LEG[:-1] + [(-.196, .0545, .0570), (-.232, .0510, .0535)], sleeves=JACKET_SLEEVE[:1] + [(.014, .0460, .0500), (-.030, .0510, .0530), (-.080, .0500, .0515), (-.115, .0480, .0490), (-.160, .0475, .0485), (-.200, .0440, .0450)], cuff=("trim", .0385, .014))
    for s in (-1, 1):
        # The stripes: over the shoulder and down to the hem of the leg.
        a = m.limb("leg_r" if s > 0 else "leg_l")
        a.ribbon([(.0655 * s, -.010, 0), (.0668 * s, -.060, .001), (.0632 * s, -.120, .002), (.0575 * s, -.190, .002), (.0530 * s, -.228, .002)], [(s, 0, 0)] * 5, .0125, .0030, "trim", 2)
        m._on_arm = True
        b = m.limb("arm_r" if s > 0 else "arm_l")
        b.ribbon([(.0370 * s, .024, 0), (.0530 * s, -.012, 0), (.0530 * s, -.060, 0), (.0505 * s, -.110, 0), (.0478 * s, -.160, 0), (.0445 * s, -.196, 0)], [(s, .6, 0), (s, .1, 0), (s, 0, 0), (s, 0, 0), (s, 0, 0), (s, 0, 0)], .0110, .0030, "trim", 2)
        m._on_arm = False
        m.panel(SUIT, box(.058 * s, .528, .024, .021, .007), .0025, .0080, "cloth", melt=.001)
        m.panel(SUIT, box(.058 * s, .5455, .0255, .0065, .003), .0045, .0085, "trim", melt=.001)
        m.seam([(.050 * s, .425, False), (.068 * s, .404, False), (.096 * s, .394, False)], .0036, "trim")
    m.round([(.448, .1150, .1020, .001), (.472, .1125, .0995, .001)], "trim", soft=.005, melt=.001)
    m.rows = m._even(SUIT)
    m.slab(m.front(0, .460, .0050), (.030, .025, .012), "third", None, .001, soft=.005)
    _zip(m, .476, .592)
    _zip(m, .372, .446, pull=False)
    for s in (-1, 1):
        m.rope([(.004 * s, .600, -.0660), (.030 * s, .610, -.0640), (.0545 * s, .618, -.0300), (.0570 * s, .622, .014), (.036 * s, .624, .052), (0, .625, .062)], [.0120, .0150, .0150, .0140, .0135, .0135], "trim", None, .003, per=4, flat=((.3 * s, .5, -.7), .55))
    return m


def space_suit():
    """For the emptiness between the planets: soft rolls at every joint, a ring for the helmet, and a box with lamps on the chest."""
    m = Wear("wear_space_suit", tris=2800, cell=.0108, third=STONE, red=("e2574c", "a83a3a"), lamp=("8fe3d0", "5db4a6"))
    rows = [(.312, .080, .060, .002), (.334, .118, .096, .002), (.372, .1290, .1130, .002), (.420, .1260, .1120, .001), (.452, .1140, .1010, .001), (.470, .1180, .1050, .001), (.520, .1240, .1100, .002), (.560, .1220, .1040, .003), (.590, .1000, .0880, .005), (.612, .0760, .0700, .006)]
    m.round(rows, melt=.03)
    m.ball((0, .324, .004), (.066, .054, .080), "cloth", melt=.03)

    def rolls(cuts, wide, ends):
        some = []
        for top, low, r in zip(cuts, cuts[1:], wide):
            some += [(top - .002, r - .012, r - .010, .002), (top - (top - low) * .32, r, r + .002, .002), (top - (top - low) * .72, r - .001, r + .001, .002)]
        return some + [ends]

    def leg(a, s):
        m.round([(.050, .046, .052, .002), (.022, .062, .070, .002)] + rolls((.004, -.066, -.112, -.158, -.226), (.0725, .0690, .0680, .0700), (-.230, .058, .060, .002)), "cloth", a, melt=.02)
        m.round([(-.240, .0590, .0610, .002), (-.218, .0620, .0640, .002)], "trim", a, soft=.005, melt=.002)
        m.mouth(a, -.240)
    m.limbs("leg", leg)

    def arm(a, s):
        m.round([(.040, .026, .030)] + rolls((.020, -.040, -.078, -.114, -.186), (.0600, .0580, .0565, .0570), (-.186, .046, .047, 0)), "cloth", a, melt=.012)
        m.round([(-.204, .0430, .0440), (-.184, .0465, .0475)], "trim", a, soft=.005, melt=.002)
        m.round([(-.070, .0605, .0615), (-.052, .0625, .0635)], "red", a, soft=.004, melt=.001)
        m.mouth(a, -.204)
    m.limbs("arm", arm)
    # The ring that the helmet is screwed to.
    m.round([(.602, .0820, .0790, .006), (.612, .0900, .0860, .006), (.626, .0870, .0840, .006), (.632, .0740, .0720, .006)], "trim", soft=.006, melt=.002)
    m.round([(.440, .1235, .1100, .001), (.462, .1210, .1080, .001)], "trim", soft=.006, melt=.002)
    m.rows = m._even(rows)
    m.slab(m.front(0, .4510, .0060), (.040, .030, .014), "third", None, .001, soft=.006)
    # The box on the chest, two hoses from it to the back.
    turn = facing(m.outward(0, .520)) @ clay.turned((90, 0, 0))
    m.slab(m.front(0, .524, .010), (.092, .056, .034), "third", None, .002, turn, .009)
    for k, (x, y, paint) in enumerate(((-.030, .010, "red"), (-.010, .010, "lamp"), (.012, .010, "lamp"), (-.030, -.010, "lamp"), (-.010, -.010, "red"))):
        m.bead(m.front(x, .524 + y, .0285), (.0066, .0066, .0045), paint, sides=7)
    m.bead(m.front(.030, .522, .0285), (.0095, .0145, .0050), "trim", sides=8)
    for s in (-1, 1):
        m.rows = m._even(_more(rows, .010))
        m.tube([m.front(.044 * s, .520, .004), m.front(.082 * s, .498, .012), m.front(.118 * s, .488, .012), np.array((.140 * s, .490, .020), F), m.front(.105 * s, .505, .004, True)], .0090, "red", sides=7, per=4)
    return m


def _onesie(name, tail=False, spikes=None, tris=2400, belly=True):
    m = Wear(name, tris=tris, cell=.0092, third=("e98a3c", "b8642c"))
    rows = [(.306, .080, .060, .002), (.328, .114, .094, .002), (.366, .1240, .1090, .002), (.420, .1210, .1070, .001), (.480, .1130, .1010, .001), (.545, .1130, .0985, .002), (.582, .1030, .0870, .004), (.606, .0750, .0680, .006), (.620, .0600, .0580, .006)]
    _suit(m, rows, [(.050, .046, .052), (.020, .062, .069), (-.020, .0690, .0730), (-.070, .0670, .0700), (-.130, .0620, .0650), (-.190, .0590, .0620), (-.216, .0540, .0570)],
          [(.038, .026, .029), (.016, .0510, .0530), (-.030, .0550, .0560), (-.080, .0535, .0545), (-.115, .0515, .0525), (-.160, .0510, .0520), (-.192, .0460, .0470)],
          ("cloth", .0375, .018), ("cloth", .0420, .018))
    if belly:
        # The pale belly of the animal, and big soft buttons on it.
        m.panel(rows, _egg(0, .452, .0760, .1130), -.0012, .0090, "trim", melt=.003)
    for y in (.525, .478, .431, .384) if not belly else (.522, .478, .434):
        m.button(0, y, .0100, "third", .0070)
    m.ring((0, .612, .006), .0580, .0140, "cloth", None, .004)
    if spikes:
        # Along the middle of the back, the biggest between the shoulders.
        for y, big in ((.590, .030), (.548, .036), (.500, .037), (.452, .034), (.404, .030)):
            at, out = m.front(0, y, -.004, True), m.outward(0, y, True)
            m.roll(at, at + out * big * 1.15 + np.array((0, big * .25, 0), F), big * .72, .004, spikes, None, .004, flat=((1, 0, 0), .42))
    return m


def bug_suit():
    """A round little body with thin legs: a bee when it has stripes, a ladybird when it has a shell."""
    m = Wear("wear_bug_suit", tris=2200, cell=.0094)
    rows = [(.322, .072, .064, .002), (.336, .122, .110, .002), (.372, .1580, .1440, .002), (.425, .1680, .1530, .002), (.480, .1560, .1410, .002), (.530, .1330, .1190, .003), (.572, .1080, .0940, .004), (.604, .0740, .0680, .006), (.618, .0580, .0560, .006)]
    m.round(rows, melt=.012)
    m.rows = m._even(rows)
    m.ball((0, .322, .004), (.060, .050, .074), "trim", melt=.014)
    m.limbs("leg", lambda a, s: (m.round([(.045, .046, .052, .003), (.0, .0575, .0590, .003), (-.065, .0535, .0540, 0), (-.130, .0465, .0480, 0), (-.178, .0420, .0430, .0055), (-.225, .0350, .0360, .004), (-.250, .0325, .0335, .003)], "trim", a, melt=.006), m.mouth(a, -.250)))
    # (The sleeves come out of the round body with an edge.)
    m.limbs("arm", lambda a, s: (m.round([(.030, .026, .030), (.010, .0420, .0460), (-.030, .0440, .0460), (-.080, .0425, .0435), (-.115, .0405, .0415), (-.160, .0395, .0405), (-.206, .0365, .0375)], "trim", a, melt=.006), m.mouth(a, -.206)))
    # A fluffy collar.
    _fluffy(m, None, .614, .0560, .0530, .0205, 11, "trim", back=.006)
    return m


def pumpkin():
    """Round, fat and full of ribs, with leaves round the neck. The arms and legs look out of it."""
    m = Wear("wear_pumpkin", tris=2600, cell=.0100, leaf=GREEN, dark=("5a3a2c", "3f281f"))
    rows = [(.318, .085, .078, .002), (.334, .140, .130, .002), (.372, .1880, .1760, .002), (.430, .2010, .1880, .002), (.490, .1860, .1730, .002), (.540, .1500, .1380, .003), (.576, .1080, .0980, .004), (.604, .0720, .0670, .006), (.616, .0560, .0550, .006)]
    n = 10
    m.round(rows, folds=(n, .0110, .60, .50), melt=.010)
    m.rows = m._even(_more(rows, .002))
    m.ball((0, .318, .004), (.064, .050, .078), "leaf", melt=.014)
    m.limbs("leg", lambda a, s: (m.round([(.045, .046, .052, .003), (.0, .0620, .0640, .003), (-.040, .0620, .0635, .003), (-.056, .0540, .0560, .003)], "leaf", a, melt=.006), m.mouth(a, -.056)))
    m.limbs("arm", lambda a, s: (m.round([(.030, .026, .030), (.010, .0440, .0480), (-.030, .0500, .0510), (-.080, .0480, .0490), (-.115, .0450, .0460), (-.160, .0440, .0450), (-.196, .0410, .0420)], "leaf", a, melt=.006), m.mouth(a, -.196)))
    _petals(m, 9, .600, .040, .092, 30, .030, .0115, "leaf", .5, melt=.002)
    m.ring((0, .608, .006), .0520, .0120, "leaf", None, .003)
    # The merry face that is cut in it.
    for s in (-1, 1):
        m.panel(rows, lambda x, y, s=s: np.maximum(np.maximum((x - .052 * s) * 1.5 + (y - .478), -(x - .052 * s) * 1.5 + (y - .478)) * .55 - .010, .452 - y), .0085, .0160, "dark", melt=.001)
    m.panel(rows, lambda x, y: np.maximum(np.maximum(np.sqrt((x / 1.25) ** 2 + (y - .452) ** 2) - .066, .0560 - np.sqrt((x / 1.35) ** 2 + (y - .480) ** 2)), y - .428), .0085, .0160, "dark", melt=.001)
    return m


def robe():
    """A wizard's: down to the ankles, with sleeves as wide as bells, broad edges and a cord round the waist."""
    m = Wear("wear_robe", tris=3300, cell=.0104, skirt=(.462, .330), third=YELLOW)
    rows = [(.084, .178, .168, 0), (.170, .160, .150, 0), (.300, .136, .126, 0), (.400, .115, .104, 0), (.462, .1050, .0935, .001), (.500, .1050, .0935, .001), (.545, .1090, .0940, .002), (.582, .0990, .0820, .004), (.606, .0690, .0620, .006), (.618, .0560, .0540, .006)]
    folds = (9, .0075, .44, .20)
    m.round(rows, folds=folds)
    _edge(m, rows, .084, .110, folds=folds)
    m.round([(.05, .160, .150), (.086, .160, .150), (.180, .142, .132), (.290, .100, .092), (.360, .030, .026)], None, folds=(9, .0075, .44, .20), soft=.004, melt=.002, how="cut")
    m.round([(.05, .1645, .1545), (.086, .1645, .1545), (.180, .1465, .1365), (.290, .104, .096), (.360, .034, .030)], "inside", folds=(9, .0075, .44, .20), soft=.002, melt=0, how="paint")
    bell = [(.036, .024, .029), (.014, .0450, .0490), (-.030, .0510, .0530), (-.080, .0560, .0600), (-.130, .0660, .0760), (-.176, .0760, .0940)]
    m.limbs("arm", lambda a, s: (m.round(bell, "cloth", a, melt=.012), _edge(m, bell, -.176, -.156, limb=a), m.round([(-.20, .062, .080), (-.176, .062, .080), (-.150, .054, .066), (-.120, .040, .042)], None, a, soft=.003, melt=.002, how="cut"),
                                m.round([(-.21, .0655, .0835), (-.176, .0655, .0835), (-.150, .0575, .0695), (-.120, .043, .045)], "inside", a, soft=.002, melt=0, how="paint")))
    m.rows = m._even(rows)
    # Its broad edges in front, and a cord with a star for a buckle.
    m.panel(rows, lambda x, y: np.maximum(np.abs(x) - .0150, y - .590), .0045, .0100, "trim", melt=.001)
    _lobes(m, big=1.15, y=.596)
    m.rope([(np.sin(a) * .1100, .462 + .003 * np.sin(3 * a), .001 - np.cos(a) * .0985) for a in np.linspace(0, 2 * np.pi, 17)], .0095, "third", None, .002, per=2)
    at = np.array((0, .4640, -.1080), F)
    for k in range(5):
        a = np.radians(72 * k)
        m.rope([at, at + np.array((np.sin(a), np.cos(a), 0), F) * .0290], [.0135, .0040], "third", None, .004, flat=((0, 0, 1), .6))
    return m


def swimsuit():
    """A bathing suit with a ruffle round the hips."""
    m = Wear("wear_swimsuit", tris=1900, cell=.0084)
    rows = [(.316, .068, .050, .002), (.334, .096, .078, .002), (.372, .0985, .0870, .002), (.440, .0925, .0825, .001), (.490, .0925, .0820, .001), (.540, .0970, .0855, .002), (.558, .0955, .0830, .002)]
    m.round(rows, soft=.007)
    m.ball((0, .322, .004), (.056, .046, .072), "cloth", melt=.016)
    # Cut high at the legs.
    m.limbs("leg", lambda a, s: m.round([(.044, .050, .056, .003), (.004, .0590, .0615, .003), (-.008, .0575, .0600, .002)], "cloth", a, melt=.012))
    m.round([(.372, .1320, .1220, .002), (.396, .1170, .1070, .002), (.424, .0970, .0870, .001)], "trim", folds=(14, .0060, .42, .375), soft=.004, melt=.0015)
    m.rows = m._even(SHIRT)
    for s in (-1, 1):
        m.strap([(.046 * s, .548, False), (.050 * s, .578, False), (.055 * s, .598, False), (.057 * s, .607, None, .002), (.054 * s, .598, True), (.040 * s, .565, True), (.022 * s, .535, True)], .0115, "trim", -.002, .55)
    m.rows = m._even(rows)
    m.round([(.549, .0990, .0870, .002), (.563, .0970, .0845, .002)], "trim", soft=.005, melt=.001)
    m.patch(0, .553, (.020, .0070, .0125), "trim", melt=.002)
    return m


def wetsuit():
    """A swimming suit with sleeves, for a long day in the sun: a zip, and panels of another colour down the sides."""
    m = Wear("wear_wetsuit", tris=2000, cell=.0084, third=WHITE)
    rows = [(.312, .072, .052, .002), (.332, .098, .078, .002), (.362, .1010, .0870, .002), (.440, .0935, .0830, .001), (.490, .0940, .0835, .001), (.545, .0990, .0865, .002), (.580, .0925, .0770, .004), (.604, .0630, .0570, .006), (.622, .0530, .0520, .006)]
    m.round(rows, melt=.03)
    m.ball((0, .324, .004), (.056, .050, .070), "cloth", melt=.03)
    short = [(.045, .044, .050), (.0, .0565, .0590), (-.050, .0540, .0560), (-.092, .0505, .0525)]
    m.limbs("leg", lambda a, s: (m.round(short, "cloth", a, melt=.02), _edge(m, short, -.092, -.078, "third", limb=a, out=.0018), m.mouth(a, -.092)))
    sleeve = [(.034, .022, .027), (.014, .0410, .0450), (-.020, .0440, .0460), (-.060, .0440, .0450), (-.086, .0425, .0435)]
    m.limbs("arm", lambda a, s: (m.round(sleeve, "trim", a, melt=.012), _edge(m, sleeve, -.086, -.073, "third", limb=a, out=.0018), m.mouth(a, -.086)))
    m.rows = m._even(rows)
    for s in (-1, 1):
        m.panel(rows, lambda x, y, s=s: np.maximum(np.maximum(.066 + .10 * np.maximum(y - .47, 0) + .06 * np.maximum(.43 - y, 0) - x * s, y - .555), .335 - y), .0010, .0070, "trim", melt=.001)
        m.panel(rows, lambda x, y, s=s: np.maximum(np.maximum(.066 + .10 * np.maximum(y - .47, 0) + .06 * np.maximum(.43 - y, 0) - x * s, y - .555), .335 - y), .0010, .0070, "trim", melt=.001, back=True)
    _zip(m, .470, .605)
    return m


def hero_suit():
    """Tight from neck to ankle, with trunks, a golden belt and long gloves: somebody will be saved today."""
    m = Wear("wear_hero_suit", tris=2400, cell=.0084, third=YELLOW)
    rows = [(.312, .074, .054, .002), (.332, .100, .080, .002), (.362, .1020, .0890, .002), (.440, .0950, .0840, .001), (.490, .0960, .0850, .001), (.545, .1030, .0895, .002), (.580, .0965, .0795, .004), (.604, .0650, .0585, .006), (.616, .0520, .0500, .006)]
    m.round(rows, melt=.03)
    leg = [(.045, .044, .050, .003), (.0, .0570, .0585, .003), (-.065, .0530, .0540, 0), (-.130, .0465, .0480, 0), (-.178, .0420, .0425, .0055), (-.225, .0350, .0360, .004), (-.250, .0330, .0340, .003)]
    m.limbs("leg", lambda a, s: (m.round(leg, "cloth", a, melt=.02), m.mouth(a, -.250)))
    m.limbs("arm", lambda a, s: (m.round([(.034, .022, .027), (.014, .0415, .0455), (-.030, .0445, .0465), (-.080, .0425, .0435), (-.115, .0400, .0410), (-.200, .0360, .0370)], "cloth", a, melt=.014),
                                m.round([(-.206, .0385, .0395), (-.150, .0440, .0450), (-.128, .0500, .0515)], "trim", a, soft=.004, melt=.001), m.mouth(a, -.206)))
    # The trunks.
    m.round([(.330, .1015, .0820, .002), (.362, .1045, .0915, .002), (.430, .0985, .0875, .001)], "trim", soft=.006, melt=.006)
    m.ball((0, .322, .004), (.062, .050, .076), "trim", melt=.02)
    m.limbs("leg", lambda a, s: m.round([(.044, .050, .056, .003), (.006, .0605, .0630, .003), (-.012, .0600, .0625, .002)], "trim", a, melt=.012))
    m.round([(.434, .1025, .0915, .001), (.456, .1005, .0895, .001)], "third", soft=.005, melt=.001)
    m.rows = m._even(rows)
    m.ball(m.front(0, .445, .0060), (.0195, .0180, .0080), "third", melt=.001)
    m.ball(m.front(0, .445, .0120), (.0120, .0110, .0060), "trim", melt=.001)
    m.collar(.6065, .0495, .0105)
    return m


def knight():
    """A brave one's: a coat of mail, and over it a tunic cut open so that one can ride."""
    m = Wear("wear_knight", tris=3000, cell=.0092, skirt=(.462, .355), mail=("a9aebc", "7c8195"), third=("8a5a3c", "63402b"))
    # (The tunic is what is drawn on, so its paint is the first one.)
    m.round(_more(SHIRT, .004), "mail")
    m.limbs("arm", lambda a, s: (m.round([(.034, .024, .029), (.014, .0445, .0485), (-.030, .0480, .0500), (-.080, .0465, .0475), (-.115, .0445, .0455), (-.160, .0435, .0445), (-.204, .0400, .0410)], "mail", a, melt=.014), m.mouth(a, -.204)))
    tunic = [(.300, .1640, .1520, 0), (.360, .1420, .1300, 0), (.420, .1220, .1100, 0), (.462, .1080, .0960, .001), (.500, .1080, .0965, .001), (.545, .1110, .0965, .002), (.582, .0980, .0810, .004), (.598, .0820, .0700, .005)]
    folds = (6, .0060, .45, .31)
    m.round(tunic, "cloth", folds=folds, melt=.002)
    _edge(m, tunic, .300, .320, folds=folds)

    def slits(p):
        # One cut in front, one behind and one at each side.
        a = np.arctan2(p[:, 0], -p[:, 2])
        r = np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2)
        off = np.abs(np.abs(np.abs(a) - np.pi / 2) - 0) * r
        return np.maximum(off - (.372 - p[:, 1]) * .30, .09 - r).astype(F)
    m._lump("cut", slits, np.array((-.2, .28, -.2), F), np.array((.2, .375, .2), F), None, None, .003)
    _hollow(m, .300, .1640, .158, deep=.925, folds=folds)
    m.round([(.452, .1155, .1035, .001), (.474, .1135, .1015, .001)], "third", soft=.005, melt=.001)
    m.rows = m._even(_more(tunic, .004))
    m.slab(m.front(0, .463, .0060), (.034, .029, .012), "trim", None, .001, soft=.006)
    m.slab(m.front(0, .463, .0110), (.018, .013, .012), "third", None, .001, soft=.003)
    # The collar of mail.
    m.round([(.588, .0900, .0800, .005), (.602, .0730, .0680, .006), (.622, .0590, .0590, .006)], "mail", soft=.006, melt=.004)
    # Plates on the shoulders.
    m.limbs("arm", lambda a, s: (a.ball((.006 * s, .006, 0), (.0560, .0400, .0580), "mail", melt=.002), a.ring((.004 * s, -.018, 0), .0530, .0068, "trim", melt=.001)))
    return m


def chef():
    """A cook's white jacket with two rows of buttons, and an apron with a pocket."""
    m = Wear("wear_chef", tris=3000, cell=.0092, skirt=(.462, .350), third=RED, button=("3d4a78", "2a3358"))
    m.round(_more(SHIRT, .004))
    _sleeves(m, _more(LONG_SLEEVE[:-1], .003) + [(-.196, .0440, .0450)], cuff=("cloth", .0465, .014))
    rows = [(.306, .1500, .1380, 0), (.350, .1380, .1270, 0), (.420, .1200, .1090, 0), (.476, .1080, .0975, .001)]
    m.round(rows, "trim", folds=(8, .0050, .45, .31), melt=.002)
    _hollow(m, .306, .1500, .150, deep=.92, folds=(8, .0050, .45, .31))
    m.round([(.452, .1155, .1045, .001), (.470, .1130, .1020, .001)], "third", soft=.004, melt=.001)
    m.rows = m._even(_more(SHIRT, .004))
    for s in (-1, 1):
        for y in (.560, .525, .490):
            m.button(.026 * s, y, .0082, "button", .002)
    # The cook's scarf, and a pocket with a spoon in it.
    m.ring((0, .612, .004), .0555, .0140, "third", None, .004, (6, 0, 0))
    for s in (-1, 1):
        m.rope([(.002 * s, .598, -.066), (.014 * s, .578, -.092), (.024 * s, .560, -.098)], [.0095, .0125, .0050], "third", None, .003, per=4, flat=((0, .2, 1), .5))
    m.ball((0, .598, -.0720), (.0135, .0120, .0100), "third", melt=.002)
    m.panel(rows, box(.052, .382, .034, .028, .009), .0085, .0120, "trim", melt=.001)
    m.rows = m._even(rows)
    m.seam([(.020, .4080, False), (.052, .4080, False), (.084, .4080, False)], .0034, "third", .0150)
    return m


# ------------------------------------------------------------ shirts

def _wide_sleeves(m, paint="cloth", cuff="trim", ruffle=False):
    """Sleeves full of wind, gathered at the wrist."""
    def arm(a, s):
        rows = [(.036, .025, .029), (.014, .0440, .0480), (-.040, .0540, .0560), (-.100, .0620, .0640), (-.150, .0600, .0620), (-.176, .0420, .0430)]
        m.round(rows, paint, a, (8, .0045, .0, -.12, .4 * s), melt=.012)
        a.ring((0, -.181, 0), .0365, .0090, cuff, melt=.002)
        if ruffle:
            m.round([(-.206, .0510, .0520), (-.194, .0450, .0460), (-.182, .0370, .0380)], cuff, a, (11, .0040, -.182, -.204), soft=.004, melt=.002)
        m.mouth(a, -.206 if ruffle else -.190)
    m.limbs("arm", arm)


def sailor_shirt():
    m = Wear("wear_sailor_shirt", tris=1900, cell=.0086, third=RED)
    m.round(SHIRT)
    _sleeves(m, SHORT_SLEEVE, trim=0)
    m.limbs("arm", lambda a, s: _edge(m, SHORT_SLEEVE, -.080, -.066, limb=a))
    _hem(m, SHIRT)
    _sailor(m)
    return m


def jersey():
    """A football shirt: wide, with a V at the neck and panels of another colour under the arms."""
    m = Wear("wear_jersey", tris=1700, third=WHITE)
    rows = [(.372, .118, .105, 0), (.430, .110, .098, 0), (.490, .104, .093, .001), (.545, .107, .093, .002), (.580, .099, .082, .004), (.604, .068, .061, .006), (.616, .053, .051, .006)]
    m.round(rows)
    sleeve = [(.034, .022, .027), (.014, .0435, .0475), (-.020, .0500, .0525), (-.060, .0550, .0570), (-.096, .0575, .0590)]
    m.limbs("arm", lambda a, s: (m.round(sleeve, "cloth", a, melt=.014), _edge(m, sleeve, -.096, -.080, limb=a), _edge(m, sleeve, -.074, -.066, "third", limb=a), m.mouth(a, -.096)))
    m.mouth(None, .372)
    m.rows = m._even(rows)
    for s in (-1, 1):
        for back in (False, True):
            m.panel(rows, lambda x, y, s=s: np.maximum(np.maximum(.078 - x * s, y - .545), .374 - y), .0012, .0072, "trim", melt=.001, back=back)
        m.strap([(.004 * s, .568, False), (.026 * s, .590, False), (.046 * s, .604, False), (.055 * s, .612, None, -.006), (.046 * s, .612, True), (0, .614, True)], .0110, "trim", .0010, .6)
    m.patch(0, .589, (.019, .0070, .0150), "third", melt=.001)
    return m


def pirate_shirt():
    """Of white linen, wide and airy, laced at the neck, with ruffles at the wrists."""
    m = Wear("wear_pirate_shirt", tris=2100, lace=("8a5a3c", "63402b"))
    rows = [(.380, .124, .110, 0), (.430, .115, .102, 0), (.490, .108, .096, .001), (.545, .109, .094, .002), (.582, .099, .082, .004), (.604, .070, .063, .006), (.616, .055, .053, .006)]
    m.round(rows, folds=(9, .0040, .56, .42))
    _hem(m, rows)
    _wide_sleeves(m, cuff="cloth", ruffle=True)
    m.panel(rows, lambda x, y: np.maximum(np.abs(x) - (y - .515) * .34, y - .612), .0010, .0070, "inside", melt=.001)
    for s in (-1, 1):
        m.strap([(.002 * s, .514, False), (.017 * s, .555, False), (.036 * s, .596, False), (.054 * s, .610, None, -.006), (.046 * s, .613, True), (0, .616, True)], .0145, "trim", .0030, .5)
    for k in range(3):
        y, w = .530 + k * .021, .013 + k * .0065
        for s in (-1, 1):
            m.band([(-w * s, y, False), (0, y + .009, False), (w * s, y + .018, False)], .0024, .0020, "lace", .0105, 1)
    for s in (-1, 1):
        m.tube([m.front(.001 * s, .528, .013), m.front(.014 * s, .510, .014), m.front(.017 * s, .482, .012)], .0030, "lace", sides=5)
        m.bead(m.front(.017 * s, .480, .012), .0050, "lace", sides=6)
    return m


def waistcoat():
    """For a feast: a white shirt, a waistcoat with a gold button in every hole, and a bow tie."""
    m = Wear("wear_waistcoat", tris=2300, cell=.0086, shirt=WHITE, third=YELLOW)
    m.round(_more(SHIRT, -.001), "shirt")
    _sleeves(m, LONG_SLEEVE, "shirt", cuff=("shirt", .0365, .018))
    vest = _more([(.388, .114, .100, 0)] + SHIRT[1:5] + [(.600, .076, .066, .005)], .001)
    m.panel(vest, lambda x, y: np.maximum(np.maximum(y - .596, .392 - y), 0 * x - 1), .0040, .0110, "cloth", melt=.001, back=True)
    m.panel(vest, lambda x, y: np.maximum(np.abs(x) * -.86 + (y - .528) * .5, np.maximum(.378 + np.abs(np.abs(x) - .034) * .5 - y, y - .604)), .0040, .0110, "cloth", melt=.001)
    _hem(m, SHIRT)
    m.rows = m._even(_more(SHIRT, .002))
    for s in (-1, 1):
        m.seam([(.002 * s, .524, False), (.030 * s, .572, False), (.046 * s, .598, False)], .0040, "trim", .0085)
        m.panel(vest, box(.056 * s, .432, .021, .0050, .002), .0085, .0085, "trim", melt=.001)
    for y in (.508, .478, .448, .418):
        m.button(0, y, .0080, "third", .0085)
    m.band([(0, .52, False), (0, .39, False)], .0016, .0020, "trim", .0075, 2)
    _points(m, "shirt")
    at = np.array((0, .583, -.0860), F)
    for s in (-1, 1):
        m.rope([at, at + (.032 * s, 0, -.002)], [.0085, .0195], "trim", None, .002, flat=((0, 0, 1), .55))
    m.ball(at + (0, 0, -.004), (.0095, .0110, .0085), "trim", melt=.001)
    return m


def explorer():
    """A shirt with a pocket for everything: a compass, a biscuit, a beetle. The sleeves are rolled up."""
    m = Wear("wear_explorer", tris=2300, cell=.0086, button=("8a5a3c", "63402b"))
    m.round(SHIRT)
    sleeve = [(.034, .022, .027), (.014, .0425, .0465), (-.020, .0480, .0500), (-.060, .0500, .0515), (-.092, .0490, .0500)]
    m.limbs("arm", lambda a, s: (m.round(sleeve, "cloth", a, melt=.014), m.round([(-.108, .0530, .0540), (-.084, .0545, .0555)], "trim", a, soft=.006, melt=.002), m.mouth(a, -.108)))
    _hem(m, SHIRT)
    m.panel(SHIRT, lambda x, y: np.maximum(np.abs(x) - .0115, y - .60), .002, .006, "cloth")
    for s in (-1, 1):
        for y, wide, high in ((.525, .024, .022), (.434, .029, .026)):
            m.panel(SHIRT, box(.056 * s, y, wide, high, .007), .0035, .0110, "cloth", melt=.001)
            m.panel(SHIRT, lambda x, yy, y=y, wide=wide, high=high, s=s: np.maximum(box(.056 * s, y + high - .004, wide + .002, .0095, .003)(x, yy), (y + high - .016 + np.abs(x - .056 * s) * .35) - yy), .0080, .0110, "trim", melt=.001)
            m.button(.056 * s, y + high - .0100, .0062, "button", .0135)
        # A strap on the shoulder.
        m.band([(.060 * s, .608, None, .003), (.082 * s, .5985, None, .003), (.100 * s, .588, None, .003)], .0100, .0034, "trim", .0040, 2)
    _points(m)
    for y in (.560, .515, .470, .425):
        m.button(0, y, .0070, "button", out=.005)
    return m


def flounce():
    """A blouse for dancing: a broad ruffle all round the shoulders and a gathered waist."""
    m = Wear("wear_flounce", tris=2100, cell=.0080)
    rows = [(.366, .134, .121, 0), (.392, .122, .109, 0), (.420, .104, .092, 0), (.440, .104, .092, 0), (.490, .104, .092, .001), (.545, .105, .091, .002), (.565, .100, .085, .003), (.580, .088, .074, .004)]
    m.round(rows, folds=(12, .0050, .42, .372))
    m.round([(.330, .1240, .1110), (.366, .1240, .1110), (.392, .1060, .0940), (.412, .085, .075)], None, folds=(12, .0050, .42, .372), soft=.003, melt=.002, how="cut")
    m.round([(.330, .1285, .1155), (.366, .1285, .1155), (.392, .1105, .0985), (.412, .0895, .0795)], "inside", folds=(12, .0050, .42, .372), soft=.002, melt=0, how="paint")
    m.round([(.419, .1080, .0960, 0), (.435, .1075, .0955, 0)], "trim", soft=.005, melt=.001)
    # The ruffle lies over the arms as well: it goes with the chest.
    ruffle = [(.508, .1710, .1300, .002), (.530, .1570, .1190, .002), (.560, .1310, .1030, .003), (.584, .1000, .0800, .004), (.592, .0880, .0720, .004)]
    m.round(ruffle, "trim", folds=(15, .0075, .58, .515), soft=.006, melt=.002)
    m.round([(.470, .1520, .1140, .002), (.508, .1520, .1140, .002), (.530, .1300, .1010, .002), (.546, .100, .080, .002)], None, folds=(15, .0075, .58, .515), soft=.003, melt=.002, how="cut")
    m.round(rows, folds=(12, .0050, .42, .372), melt=.001)
    m.ring((0, .589, .004), .0850, .0105, "trim", None, .004, (4, 0, 0))
    m.rows = m._even(rows)
    m.loose.append((lambda p: ((p[:, 1] > .500) & (np.abs(p[:, 0]) > .075)).astype(F) * .75, "chest"))
    return m


def dino_hoodie():
    """A hooded shirt with soft spikes all down the back, and teeth round the hood."""
    m = Wear("wear_dino_hoodie", tris=2620, cell=.0090, third=YELLOW)
    m.round(HOODIE)
    _sleeves(m, [(.038, .026, .029), (.016, .050, .052), (-.030, .0530, .0540), (-.080, .0510, .0520), (-.115, .0485, .0495), (-.160, .0480, .0490), (-.200, .0440, .0450)], cuff=("trim", .0360, .018))
    m.round([(.372, .1045, .0915), (.398, .1075, .0945)], "trim", soft=.006, melt=.004)
    m.mouth(None, .371)
    m.rows = m._even(HOODIE)
    m.panel(HOODIE, lambda x, y: np.maximum(np.maximum(np.abs(x) - .066, np.abs(y - .438) - .030), (np.abs(x) * .75 + (y - .438) * .66) - .054), .004, .010, "cloth", melt=.002)
    _hood(m)
    m.rows = m._even(HOODIE)
    for y, big in ((.520, .032), (.472, .032), (.424, .029)):
        at, out = m.front(0, y, -.004, True), m.outward(0, y, True)
        m.roll(at, at + out * big * 1.2 + np.array((0, big * .25, 0), F), big * .72, .004, "third", None, .004, flat=((1, 0, 0), .42))
    for at, way, big in (((0, .640, .098), (0, .80, .60), .034), ((0, .608, .118), (0, .25, 1.0), .035), ((0, .566, .108), (0, -.05, 1.0), .032)):
        at, way = np.array(at, F), np.array(way, F)
        m.roll(at, at + way * big * 1.2, big * .72, .004, "third", None, .004, flat=((1, 0, 0), .42))
    return m


def yoke_sweater():
    """A thick jumper with a broad round border knitted at the shoulders."""
    m = Wear("wear_yoke_sweater", tris=1800, cell=.0090)
    m.round(SWEATER)
    _sleeves(m, [(.038, .026, .029), (.016, .052, .054), (-.030, .0555, .0565), (-.080, .0540, .0550), (-.115, .0520, .0530), (-.160, .0520, .0530), (-.196, .0480, .0490)], cuff=("trim", .0385, .021))
    m.round([(.370, .1050, .0925), (.399, .1085, .0960)], "trim", soft=.007, melt=.004)
    m.mouth(None, .371)
    m.round([(.600, .0800, .0730, .006), (.622, .0700, .0680, .006), (.640, .0660, .0650, .006), (.650, .0570, .0560, .006)], "trim", soft=.008, melt=.004)
    m.rows = m._even(SWEATER)
    return m


def cat_sweater():
    """The jumper of all jumpers: a cat looks out of it, with ears that stand up and long whiskers."""
    m = Wear("wear_cat_sweater", tris=2000, cell=.0088, third=("4a4460", "2e2a42"), pink=("f59aa6", "cf6f7e"))
    m.round(SWEATER)
    _sleeves(m, [(.038, .026, .029), (.016, .052, .054), (-.030, .0555, .0565), (-.080, .0540, .0550), (-.115, .0520, .0530), (-.160, .0520, .0530), (-.196, .0480, .0490)], cuff=("trim", .0385, .021))
    m.round([(.370, .1050, .0925), (.399, .1085, .0960)], "trim", soft=.007, melt=.004)
    m.mouth(None, .371)
    m.ring((0, .617, .006), .0535, .0175, "trim", None, .004)
    m.rows = m._even(SWEATER)
    m.panel(SWEATER, _egg(0, .476, .0600, .0470), .0050, .0130, "trim", melt=.002)
    for s in (-1, 1):
        a, b = m.front(.034 * s, .506, .006), m.front(.046 * s, .550, .012)
        m.roll(a, b, .0225, .0060, "trim", None, .004, flat=((0, 0, 1), .5))
        m.patch(.0245 * s, .486, (.0078, .0050, .0105), "third", melt=.001, sink=-.0110)
        m.patch(.036 * s, .463, (.0100, .0040, .0065), "pink", melt=.001, sink=-.0095)
        for k in (0, 1):
            m.band([(.040 * s, .474 - k * .011, False), (.062 * s, .478 - k * .015, False), (.080 * s, .480 - k * .021, False)], .0014, .0016, "third", .0125, 1)
        m.tube([m.front(0, .467, .0135), m.front(.007 * s, .4585, .0135), m.front(.0155 * s, .463, .0130)], .0019, "third", sides=5)
    m.patch(0, .4705, (.0065, .0045, .0048), "pink", melt=.001, sink=-.0120)
    return m


# ------------------------------------------------------------ trousers and skirts

def cargo():
    """Wide trousers with big pockets on the thighs, gathered at the ankles."""
    m = Wear("wear_cargo", tris=2000, cell=.0088, button=YELLOW)
    _trousers(m, [(.050, .042, .048), (.020, .060, .066), (-.020, .0665, .0700), (-.070, .0660, .0690), (-.130, .0630, .0655), (-.190, .0620, .0645), (-.222, .0480, .0505)], melt=.022)

    def leg(a, s):
        m.round([(-.244, .0405, .0430, .002), (-.216, .0440, .0465, .002)], "trim", a, soft=.005, melt=.003)
        m.mouth(a, -.244)
        # The pocket on the outside of the thigh, with its lid.
        a.slab((.0650 * s, -.092, .003), (.022, .062, .066), "cloth", melt=.001, soft=.008)
        a.slab((.0670 * s, -.064, .003), (.026, .022, .070), "trim", melt=.001, soft=.006)
        a.bead((.0815 * s, -.068, .003), (.0040, .0065, .0065), "button", sides=7)
    m.limbs("leg", leg)
    m.rows = m._even(HIPS)
    _pockets(m, HIPS)
    return m


def skater():
    """Wide shorts down over the knees, with a stripe on the side and a cord."""
    m = Wear("wear_skater", tris=1500, cell=.0088)
    rows = [(.050, .042, .048), (.020, .060, .066), (-.020, .0680, .0715), (-.070, .0700, .0725), (-.120, .0710, .0735), (-.160, .0725, .0750)]
    _trousers(m, rows)

    def leg(a, s):
        a.ribbon([(.0610 * s, .004, .002), (.0695 * s, -.030, .002), (.0715 * s, -.080, .002), (.0730 * s, -.150, .002)], [(s, 0, 0)] * 4, .0120, .0032, "trim", 2)
        _edge(m, rows, -.160, -.148, limb=a)
    m.limbs("leg", leg)
    m.rows = m._even(HIPS)
    m.round([(.446, .0995, .0880, .001), (.472, .0970, .0860, .001)], "trim", soft=.006, melt=.001)
    m.rows = m._even(HIPS)
    for s in (-1, 1):
        m.tube([m.front(.004 * s, .386, .004), m.front(.011 * s, .370, .008), m.front(.008 * s, .346, .006)], .0034, "inside", sides=5)
    return m


def breeches():
    """Knee breeches of an old dance: gathered under the knee and tied with a ribbon."""
    m = Wear("wear_breeches", tris=1700, cell=.0086, third=YELLOW)
    _trousers(m, [(.050, .042, .048), (.020, .060, .066), (-.020, .0660, .0700), (-.070, .0660, .0690), (-.120, .0600, .0625), (-.146, .0470, .0495)])

    def leg(a, s):
        m.round([(-.164, .0470, .0495, .002), (-.142, .0485, .0510, .002)], "trim", a, soft=.005, melt=.002)
        m.mouth(a, -.164)
        # A small bow on the outside, its ends hanging.
        for z in (-1, 1):
            a.ball((.0540 * s, -.151, .0125 * z), (.0065, .0080, .0115), "trim", melt=.002, turn=(20 * z, 0, 0))
            a.ribbon([(.0530 * s, -.156, .003 * z), (.0555 * s, -.170, .008 * z), (.0530 * s, -.188, .012 * z)], [(s, 0, 0)] * 3, .0050, .0022, "trim", 2)
        a.bead((.0600 * s, -.151, 0), .0055, "third", sides=6)
        for k in range(2):
            a.bead((.0610 * s - k * .003 * s, -.128 + k * .017, .001), .0052, "third", sides=6)
    m.limbs("leg", leg)
    m.rows = m._even(HIPS)
    m.panel(HIPS, lambda x, y: np.maximum(np.abs(x) - .038, np.abs(y - .420) - .026), .0010, .0070, "cloth", melt=.001)
    for s in (-1, 1):
        m.button(.029 * s, .437, .0072, "third", .004)
    return m


def track():
    """Soft trousers for running, with two stripes down the side."""
    m = Wear("wear_track", tris=1600, cell=.0088, third=WHITE)
    _trousers(m, [(.050, .040, .046), (.020, .057, .063), (-.020, .0620, .0655), (-.070, .0590, .0615), (-.130, .0530, .0555), (-.190, .0500, .0525), (-.222, .0450, .0475)], band=None)

    def leg(a, s):
        m.round([(-.244, .0385, .0410, .002), (-.216, .0420, .0445, .002)], "trim", a, soft=.005, melt=.003)
        m.mouth(a, -.244)
        a.ribbon([(.0570 * s, .010, .002), (.0635 * s, -.024, .002), (.0605 * s, -.074, .002), (.0545 * s, -.134, .002), (.0515 * s, -.190, .002), (.0465 * s, -.218, .002)], [(s, 0, 0)] * 6, .0125, .0030, "trim", 2)
        a.ribbon([(.0590 * s, .010, .002), (.0655 * s, -.024, .002), (.0625 * s, -.074, .002), (.0565 * s, -.134, .002), (.0535 * s, -.190, .002), (.0485 * s, -.218, .002)], [(s, 0, 0)] * 6, .0040, .0030, "third", 2)
    m.limbs("leg", leg)
    m.round([(.444, .0975, .0860, .001), (.472, .0955, .0845, .001)], "trim", soft=.007, melt=.002)
    m.rows = m._even(HIPS)
    for s in (-1, 1):
        m.tube([m.front(.004 * s, .386, .004), m.front(.011 * s, .370, .008), m.front(.008 * s, .346, .006)], .0034, "third", sides=5)
    return m


def flared():
    """Trousers that open like bells round the ankles, with a border at the hem."""
    m = Wear("wear_flared", tris=1700, cell=.0086)
    rows = [(.050, .040, .046), (.020, .054, .060), (-.020, .0580, .0615), (-.070, .0530, .0555), (-.130, .0480, .0500), (-.180, .0560, .0590), (-.246, .0760, .0800)]
    _trousers(m, rows)
    m.limbs("leg", lambda a, s: (_edge(m, rows, -.246, -.222, limb=a), m.round([(-.28, .0640, .0680, .002), (-.246, .0640, .0680, .002), (-.205, .050, .053, .002)], None, a, soft=.003, melt=.002, how="cut"),
                                m.round([(-.28, .0680, .0720, .002), (-.246, .0680, .0720, .002), (-.205, .054, .057, .002)], "inside", a, soft=.002, melt=0, how="paint")))
    m.rows = m._even(HIPS)
    _pockets(m, HIPS)
    return m


def swim_shorts():
    """Light shorts for the water, with a white cord."""
    m = Wear("wear_swim_shorts", tris=1300, cell=.0088, third=WHITE)
    rows = [(.050, .040, .046), (.020, .057, .063), (-.020, .0640, .0680), (-.060, .0690, .0715), (-.096, .0730, .0755)]
    _trousers(m, rows, band=None)
    m.limbs("leg", lambda a, s: _edge(m, rows, -.096, -.084, limb=a))
    m.round([(.444, .0985, .0870, .001), (.472, .0960, .0850, .001)], "cloth", soft=.007, melt=.002)
    m.rows = m._even(HIPS)
    for s in (-1, 1):
        m.tube([m.front(.004 * s, .386, .004), m.front(.013 * s, .366, .008), m.front(.010 * s, .340, .006)], .0036, "third", sides=5)
    return m


def tiered_skirt():
    """Four ruffles of four colours."""
    m = Wear("wear_tiered_skirt", tris=2500, cell=.0092, skirt=(.462, .345), one=("ffd34f", "dd9f2e"), two=("7db95c", "4f8a4c"), three=("649fbd", "467c9c"))
    _tiers(m, [("three", .355, .284, .150, .202), ("two", .398, .326, .126, .176), ("one", .436, .368, .108, .150), ("cloth", .472, .410, .092, .128)], 15, .0068)
    _hollow(m, .284, .202, .18, folds=(15, .0068, .35, .284, 0))
    m.round([(.452, .1010, .0900), (.476, .0985, .0875)], "trim", soft=.006, melt=.001)
    return m


def pleated_skirt():
    """Sharp folds all the way round, and two golden buttons at the hip."""
    m = Wear("wear_pleated_skirt", tris=2000, cell=.0088, skirt=(.462, .345), third=YELLOW)
    m.round([(.292, .172, .162), (.350, .150, .141), (.410, .122, .113), (.440, .106, .097), (.470, .096, .086)], folds=(16, .0085, .43, .33), soft=.004, melt=.004)
    m.round([(.408, .1240, .1150), (.440, .1080, .0985), (.476, .0985, .0880)], "cloth", soft=.005, melt=.001)
    _hollow(m, .292, .172, .165, folds=(16, .0085, .43, .33))
    m.round([(.456, .1035, .0930), (.476, .1010, .0905)], "trim", soft=.005, melt=.001)
    m.rows = m._even([(.408, .1245, .1155), (.440, .1085, .0990), (.476, .0990, .0885)])
    for y in (.440, .420):
        m.button(.050, y, .0090, "third", .002)
    return m


def long_skirt():
    """A skirt that whirls: long and wide, with a broad border and a sash."""
    m = Wear("wear_long_skirt", tris=2200, cell=.0100, skirt=(.462, .335))
    rows = [(.176, .212, .200), (.270, .176, .166), (.370, .130, .121), (.430, .104, .095), (.470, .093, .084)]
    m.round(rows, folds=(11, .0115, .45, .22), soft=.005, melt=.004)
    _edge(m, rows, .176, .206, folds=(11, .0115, .45, .22))
    _hollow(m, .176, .212, .29, thick=.020, folds=(11, .0115, .45, .22))
    m.round([(.446, .1050, .0950), (.480, .0990, .0890)], "trim", soft=.008, melt=.002)
    m.ball((-.070, .463, -.0720), (.0200, .0190, .0150), "trim", melt=.003, turn=(0, 38, 0))
    return m


# ------------------------------------------------------------ jackets and coats

def pirate_coat():
    """A captain's: long, with broad cuffs and lapels, gold buttons and gold braid."""
    m = Wear("wear_pirate_coat", tris=1900, cell=.0103, skirt=(.455, .355), third=YELLOW)
    m.round(COAT, folds=(7, .0050, .44, .30))
    m.mouth(None, .296, rim=.005)

    def arm(a, s):
        m.round(JACKET_SLEEVE[:-1] + [(-.186, .0510, .0520)], "cloth", a, melt=.014)
        m.round([(-.200, .0610, .0630), (-.178, .0630, .0650), (-.148, .0600, .0620)], "trim", a, soft=.006, melt=.002)
        a.ring((0, -.149, 0), .0605, .0045, "third", melt=.001)
        m.mouth(a, -.200)
        for k in range(2):
            a.bead((.0600 * s, -.186 + k * .020, -.016), (.0052, .0072, .0072), "third", sides=7)
    m.limbs("arm", arm)
    m.rows = m._even(COAT)
    # It stands open: a dark gap down the front, and a broad braided edge at each side.
    for s in (-1, 1):
        m.strap([(.020 * s, .306, False), (.018 * s, .390, False), (.018 * s, .455, False), (.022 * s, .515, False)], .0150, "trim", .0030, .42)
        m.panel(COAT, lambda x, y, s=s: np.maximum(np.maximum(.012 + np.maximum(y - .52, 0) * .30 - x * s, x * s - (.034 + np.clip((y - .49) * .62, 0, .034))), np.maximum(y - .606, .490 - y)), .0070, .0130, "trim", melt=.002)
        m.seam([(.0385 * s, .310, False), (.0370 * s, .390, False), (.0365 * s, .455, False), (.0390 * s, .492, False), (.0710 * s, .548, False), (.0640 * s, .585, False)], .0036, "third", .0085)
        for y in (.350, .395, .440):
            m.button(.056 * s, y, .0090, "third", .004)
            m.band([(.036 * s, y, False), (.056 * s, y, False)], .0030, .0026, "third", .003, 1)
        m.panel(COAT, box(.104 * s, .385, .030, .0110, .005), .006, .012, "trim", melt=.001)
    m.panel(COAT, lambda x, y: np.maximum(np.abs(x) - .0070 - np.maximum(y - .50, 0) * .28, np.maximum(y - .604, .300 - y)), .0010, .0070, "inside", melt=.001)
    m.ring((0, .622, .010), .0640, .0200, "trim", None, .005, (-8, 0, 0))
    return m


def bathrobe():
    """As soft as a towel: one side over the other, a shawl collar, a tied belt and a pocket for a rubber duck."""
    m = Wear("wear_bathrobe", tris=2900, cell=.0100, skirt=(.455, .350))
    rows = [(.236, .1880, .1770, 0), (.300, .1740, .1630, 0), (.380, .1520, .1410, 0), (.440, .1290, .1180, 0), (.500, .1240, .1125, .001), (.545, .1235, .1085, .002), (.584, .1120, .0940, .004), (.608, .0810, .0730, .006), (.622, .0660, .0640, .006)]
    m.round(rows, folds=(7, .0060, .44, .26))
    _edge(m, rows, .236, .262, folds=(7, .0060, .44, .26))
    m.mouth(None, .236, rim=.004)
    sleeve = [(.036, .024, .030), (.014, .0510, .0550), (-.030, .0580, .0600), (-.080, .0590, .0605), (-.130, .0600, .0615), (-.186, .0620, .0640)]
    m.limbs("arm", lambda a, s: (m.round(sleeve, "cloth", a, melt=.014), m.round([(-.196, .0640, .0660), (-.164, .0655, .0675)], "trim", a, soft=.007, melt=.002), m.mouth(a, -.196)))
    m.rows = m._even(rows)
    m.strap([(0, .616, True), (.048 * -1, .612, True), (-.064, .612, None, -.012), (-.056, .590, False), (-.030, .545, False), (.010, .500, False), (.034, .470, False)], .0235, "trim", .0040, .55)
    m.strap([(0, .616, True), (.048, .612, True), (.064, .612, None, -.012), (.056, .590, False), (.034, .553, False), (.016, .528, False)], .0235, "trim", .0010, .55)
    m.strap([(.034, .440, False), (.036, .380, False), (.036, .300, False), (.036, .245, False)], .0130, "trim", .0030, .45)
    m.round([(.440, .1370, .1260), (.474, .1320, .1205)], "trim", soft=.007, melt=.002)
    at = np.array((.030, .456, -.1300), F)
    m.ball(at, (.0170, .0185, .0130), "trim", melt=.002)
    for s in (-1, 1):
        m.rope([at, at + (.010 * s, -.036, -.014), at + (.018 * s, -.086, -.028)], [.0090, .0115, .0130], "trim", None, .003, per=4, flat=((0, .3, 1), .5))
    m.panel(rows, box(-.080, .372, .032, .030, .010), .0040, .0120, "cloth", melt=.001)
    m.panel(rows, box(-.080, .400, .034, .0080, .004), .0070, .0130, "trim", melt=.001)
    return m


def bolero():
    """A tiny jacket of the softest fluff, just for the shoulders."""
    m = Wear("wear_bolero", tris=2300, cell=.0100, third=YELLOW)
    rows = [(.470, .1200, .1080, .001), (.500, .1230, .1110, .001), (.545, .1230, .1080, .002), (.584, .1120, .0940, .004), (.608, .0820, .0740, .006), (.620, .0680, .0660, .006)]
    m.round(rows)
    _sleeves(m, JACKET_SLEEVE[:4] + [(-.110, .0520, .0530)], trim=0)
    m.limbs("arm", lambda a, s: (_fluffy(m, a, -.112, .0440, .0450, .0200, 9), m.mouth(a, -.130, rim=.001)))
    m.mouth(None, .470, rim=.004)
    m.rows = m._even(rows)
    # Round in front, open, with a fluffy edge that goes all the way round.
    _fluffy(m, None, .474, .1130, .1010, .0220, 17)
    for s in (-1, 1):
        for i, y in enumerate(np.linspace(.500, .585, 4)):
            m.ball(m.front((.020 + .002 * i) * s, y, .002), (.0205, .0205, .0140), "trim", None, .008)
    m.panel(rows, lambda x, y: np.maximum(np.abs(x) - .008, y - .60), .0008, .0070, "inside", melt=.001)
    _fluffy(m, None, .622, .0650, .0620, .0225, 11, back=.006)
    m.bead(m.front(0, .578, .018), (.0125, .0125, .0070), "third", sides=8)
    return m


def college():
    """A jacket of the team: sleeves of another colour, striped ribbing, and a big letter that is a paw."""
    m = Wear("wear_college", tris=2600, cell=.0088, third=WHITE)
    m.round(JACKET)
    _sleeves(m, JACKET_SLEEVE[:-1] + [(-.186, .0490, .0500)], "third", cuff=("trim", .0425, .022))
    m.limbs("arm", lambda a, s: m.round([(-.202, .0450, .0460), (-.194, .0455, .0465)], "third", a, soft=.003, melt=.001))
    m.round([(.374, .1215, .1085), (.404, .1290, .1160)], "trim", soft=.006, melt=.002)
    m.round([(.384, .1270, .1140), (.392, .1285, .1155)], "third", soft=.003, melt=.001)
    m.mouth(None, .374)
    m.rows = m._even(JACKET)
    _front_edge(m, JACKET, .404)
    for y in (.424, .464, .504, .544, .582):
        m.button(0, y, .0085, "third", .007)
    m.ring((0, .620, .006), .0640, .0200, "trim", None, .005)
    m.ring((0, .631, .006), .0670, .0050, "third", None, .001)
    for s in (-1, 1):
        m.seam([(.052 * s, .462, False), (.074 * s, .424, False)], .0050, "third")
    # The paw over the heart.
    m.patch(-.058, .514, (.0165, .0065, .0135), "third", melt=.002, sink=-.002)
    for k in range(4):
        a = (k - 1.5) * .58
        m.patch(-.058 + np.sin(a) * .0245, .519 + np.cos(a) * .0195, (.0062, .0050, .0078), "third", melt=.001, sink=-.002)
    return m


def duffel():
    """A coat for long walks: wooden pegs in loops of cord, a hood, two big pockets."""
    m = Wear("wear_duffel", tris=2750, cell=.0105, skirt=(.455, .355), peg=("d9b07a", "ab7f4e"), third=("fff6d8", "e2d3a4"))
    m.round(COAT, folds=(6, .0045, .44, .30))
    m.mouth(None, .296, rim=.005)
    _sleeves(m, [(.036, .024, .030), (.014, .0505, .0545), (-.030, .0565, .0585), (-.080, .0560, .0575), (-.115, .0545, .0555), (-.160, .0545, .0555), (-.196, .0530, .0540)], trim=0)
    m.limbs("arm", lambda a, s: _edge(m, JACKET_SLEEVE, -.172, -.160, "trim", out=.0045, limb=a))
    m.rows = m._even(COAT)
    m.panel(COAT, lambda x, y: np.maximum(np.maximum(np.abs(x + .004) - .026, y - .606), .300 - y), .0030, .0090, "cloth", melt=.001)
    _hood(m, lining="trim", big=1.16, y=.612)
    for y in (.365, .430, .495, .556):
        for s in (-1, 1):
            m.band([(.010 * s, y + .003, False), (.030 * s, y + .008, False), (.046 * s, y, False), (.030 * s, y - .008, False), (.010 * s, y - .003, False)], .0026, .0026, "third", .0095, 2)
        a, b = m.front(-.018, y - .002, .016), m.front(.018, y + .002, .016)
        m.roll(a, b, .0088, .0070, "peg", None, .001)
    for s in (-1, 1):
        m.panel(COAT, box(.090 * s, .374, .034, .030, .010), .004, .012, "cloth", melt=.001)
        m.panel(COAT, box(.090 * s, .403, .036, .0110, .005), .008, .012, "trim", melt=.001)
    return m


def quilted_vest():
    """Warm without sleeves: soft rolls, a high collar."""
    m = Wear("wear_quilted_vest", tris=2000, cell=.0092, third=WHITE)
    ys = (.382, .436, .490, .543, .590)
    rows = []
    for a, b, (w, d, z) in zip(ys, ys[1:], ((.134, .121, 0), (.131, .118, .001), (.126, .110, .002), (.104, .092, .005))):
        rows += [(a + .002, w - .016, d - .016, z), (a + (b - a) * .28, w - .002, d - .002, z), (a + (b - a) * .62, w, d, z)]
    rows.append((.606, .072, .068, .006))
    m.round(rows)
    m.round([(.372, .1130, .1000), (.390, .1160, .1030)], "trim", soft=.006, melt=.002)
    m.mouth(None, .372)
    m.rows = m._even(rows)
    for s in (-1, 1):
        m.ball((.160 * s, .556, .003), (.070, .062, .076), None, None, .003, how="cut")
        m.ball((.160 * s, .556, .003), (.078, .070, .084), "trim", None, 0, how="paint")
    m.ring((0, .616, .006), .0690, .0210, "cloth", None, .006)
    m.ring((0, .640, .008), .0650, .0170, "cloth", None, .004)
    m.ball((0, .656, .008), (.058, .020, .056), "trim", melt=0, how="paint")
    line = [m.front(0, y, .002) for y in np.linspace(.376, .590, 19)] + [np.array((0, .616, -.0855), F), np.array((0, .642, -.0785), F)]
    m.ribbon(line, [(0, 0, -1)] * len(line), .0068, .0036, "third", 1)
    m.bead((0, .626, -.0915), (.0075, .0135, .0045), "third", sides=7)
    for s in (-1, 1):
        m.seam([(.050 * s, .452, False), (.074 * s, .412, False)], .0050, "third", .004)
    return m


MODELS = {
    "wear_sailor_dress": sailor_dress,
    "wear_folk_dress": folk_dress,
    "wear_ballet_dress": ballet_dress,
    "wear_tiered_dress": tiered_dress,
    "wear_petal_dress": petal_dress,
    "wear_party_dress": party_dress,
    "wear_knit_dress": knit_dress,
    "wear_berry_dress": berry_dress,
    "wear_overall": overall,
    "wear_space_suit": space_suit,
    "wear_onesie": lambda: _onesie("wear_onesie"),
    "wear_dino_onesie": lambda: _onesie("wear_dino_onesie", spikes="third", tris=2700),
    "wear_bug_suit": bug_suit,
    "wear_pumpkin": pumpkin,
    "wear_robe": robe,
    "wear_swimsuit": swimsuit,
    "wear_wetsuit": wetsuit,
    "wear_hero_suit": hero_suit,
    "wear_knight": knight,
    "wear_chef": chef,
    "wear_sailor_shirt": sailor_shirt,
    "wear_jersey": jersey,
    "wear_pirate_shirt": pirate_shirt,
    "wear_waistcoat": waistcoat,
    "wear_explorer": explorer,
    "wear_flounce": flounce,
    "wear_dino_hoodie": dino_hoodie,
    "wear_yoke_sweater": yoke_sweater,
    "wear_cat_sweater": cat_sweater,
    "wear_cargo": cargo,
    "wear_skater": skater,
    "wear_breeches": breeches,
    "wear_track": track,
    "wear_flared": flared,
    "wear_swim_shorts": swim_shorts,
    "wear_tiered_skirt": tiered_skirt,
    "wear_pleated_skirt": pleated_skirt,
    "wear_long_skirt": long_skirt,
    "wear_pirate_coat": pirate_coat,
    "wear_bathrobe": bathrobe,
    "wear_bolero": bolero,
    "wear_college": college,
    "wear_duffel": duffel,
    "wear_quilted_vest": quilted_vest,
}
