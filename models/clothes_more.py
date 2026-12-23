"""Hats, glasses, shoes, gloves, scarves, things for the back and small charms of the area vaatteet.
Made with the tools of hero_wear.py (its beginning tells how); the clothes for the body are in clothes.py."""
import numpy as np

import clay
from clay import F
from hero_rig import smooth
from hero_wear import (SHIRT, WHITE, YELLOW, Hat, Wear, _charm, CHARM, _face, _fluff_ring, _fluffy, _lens, _sole, _temples, facing)

RED = ("d4323e", "a32134")
DARK = ("4a4460", "2e2a42")
GREEN = ("7db95c", "4f8a4c")
PINK = ("f59aa6", "cf6f7e")
BLACK = ("453f4c", "2d2833")
BROWN = ("9a6845", "6b432d")


def _ring_of(r, y, n, back=.035, deep=1.0, start=0.0, end=2 * np.pi):
    return [(np.sin(a) * r, y(a) if callable(y) else y, back - np.cos(a) * r * deep) for a in np.linspace(start, end, n)]


def _star_at(m, at, out, size, paint, thick=.32, turn=0.0):
    """A small fat star lying on something that faces `out`."""
    t = facing(out)
    for k in range(5):
        a = np.radians(72 * k + turn)
        way = t @ np.array((np.sin(a), 0, -np.cos(a)), F)
        m.rope([at, np.asarray(at, F) + way * size], [size * .46, size * .10], paint, None, .003, flat=(tuple(out), thick))


def _hoop(m, paint="cloth", thick=.0105, wide=.226, high=.262, lean=.02):
    """A thin hoop over the head from ear to ear."""
    m.rope([(np.sin(a) * wide, .020 + np.cos(a) * (high - .020), .020 + lean * np.cos(a)) for a in np.linspace(-1.75, 1.75, 15)], thick, paint, None, .003, per=2, flat=((0, 0, 1), 1.0))


# ------------------------------------------------------------ hats

def pirate_hat():
    """A captain's hat: its brim is turned up in front and behind, highest in the middle, with gold braid on the edge."""
    m = Hat("wear_pirate_hat", tris=1900, cell=.0115, third=YELLOW)
    m.dome([(.052, .2400), (.110, .2350), (.165, .2200), (.215, .1880), (.250, .1300), (.262, .060), (.264, .015)], melt=.01)

    def edge(a):
        c, s = np.abs(np.cos(a)), np.abs(np.sin(a))
        return .150 + .165 * c ** 1.5 + .010 * s ** 8, .262 + .070 * s ** 7
    def far(p):
        x, z = p[:, 0], p[:, 2] - .035
        r, a = np.sqrt(x * x + z * z), np.arctan2(x, -z)
        top, wide = edge(a)
        # The foot of the brim lies on the head, its edge stands out from it.
        h = np.clip((p[:, 1] - .050) / (top - .050), 0, 1)
        at = .243 + (wide - .243 + .022) * h ** .8
        side = np.abs(r - at) - .0075
        up = np.maximum(p[:, 1] - top, .048 - p[:, 1])
        return (np.sqrt(np.maximum(side, 0) ** 2 + np.maximum(up, 0) ** 2) + np.minimum(np.maximum(side, up), 0) - .003).astype(F)
    m.shape(far, np.array((-.37, .03, -.31), F), np.array((.37, .34, .38), F), "cloth", None, .006)
    line = []
    for a in np.linspace(0, 2 * np.pi, 33):
        top, wide = edge(a)
        line.append((np.sin(a) * (wide + .022), top, .035 - np.cos(a) * (wide + .022)))
    m.rope(line, .0125, "trim", None, .002, per=2)
    m.mouth(None, .050, rim=.001)
    # The flag on the front: a cat's skull and two fish bones.
    c = np.array((0, .186, -.2475), F)
    t = facing((0, -.10, -1))
    m.ball(c + (0, .016, 0), (.040, .034, .012), "third", None, .002)
    m.ball(c + (0, -.012, 0), (.023, .020, .012), "third", None, .004)
    for s in (-1, 1):
        m.roll(c + (.022 * s, .038, 0), c + (.034 * s, .068, -.001), .016, .004, "third", None, .003, flat=((0, 0, 1), .6))
        m.bead(c + (.0155 * s, .014, -.0115), (.0100, .0115, .0050), "inside", sides=7)
        m.roll(c + (-.052 * s, -.052, 0), c + (.052 * s, -.026, 0), .0065, .0065, "third", None, .001)
        for d in (-1, 1):
            m.ball(c + (.054 * s, -.026 * (1 if d > 0 else 2) + .005 * d, 0), .0095, "third", None, .002)
    m.bead(c + (0, -.003, -.0115), (.0050, .0050, .0040), "inside", sides=6)
    return m


def cowboy_hat():
    """A broad brim rolled up at the sides, a dent on top, and a star."""
    m = Hat("wear_cowboy_hat", tris=1900, cell=.0112, back=.030, third=YELLOW)
    m.dome([(.070, .2380), (.120, .2290), (.180, .2140), (.230, .2000), (.272, .1760), (.300, .130), (.306, .070), (.306, .015)], melt=.01)
    # The dent, and a pinch at each side of the front.
    m.ball((0, .318, .030), (.066, .042, .170), None, None, .035, how="cut")
    for s in (-1, 1):
        m.ball((.120 * s, .285, -.165), (.036, .055, .050), None, None, .03, how="cut")
    m.brim(lambda a: .372 + .030 * np.cos(a) ** 2, lambda r, a: .080 - .045 * np.cos(a) ** 2 * np.clip((r - .22) / .15, 0, 1) + 3.1 * np.sin(a) ** 4 * np.clip(r - .250, 0, 1) ** 1.6, thick=.0165, inner=.19)
    m.dome([(.088, .2400), (.094, .2425), (.122, .2360), (.128, .2310)], "trim", soft=.005, melt=.001)
    m.dome([(-.04, .30), (.030, .30), (.062, .256), (.072, .230)], "inside", soft=.001, melt=0, how="paint")
    _star_at(m, (0, .114, -.2190), (0, .15, -1), .040, "third", .42)
    return m


def wizard_hat():
    """Tall, crooked and full of stars; it has seen many a spell go wrong."""
    m = Hat("wear_wizard_hat", tris=2100, cell=.0118, back=.030, third=YELLOW)
    m.dome([(.070, .2390), (.110, .2250), (.170, .1960), (.240, .1580, .034), (.310, .1220, .040), (.370, .0920, .048), (.410, .0740, .058)], folds=(5, .0060, .12, .34), melt=.02)
    m.rope([(0, .400, .054), (.010, .462, .080), (.034, .508, .124), (.066, .522, .170), (.092, .505, .206)], [.0760, .0560, .0390, .0260, .0120], "cloth", None, .016, per=5)
    m.brim(lambda a: .368 + .012 * np.sin(a * 2 + 1), lambda r, a: .078 - .16 * np.clip(r - .22, 0, 1), thick=.0165, wave=.0130, waves=4, inner=.19)
    m.dome([(.082, .2420), (.090, .2440), (.128, .2280), (.136, .2220)], "trim", soft=.005, melt=.001)
    m.dome([(-.06, .30), (.028, .30), (.060, .256), (.072, .230)], "inside", soft=.001, melt=0, how="paint")
    # A buckle on the band; stars and a moon sewn on.
    m.slab((0, .108, -.2100), (.062, .054, .016), "third", None, .001, (-22, 0, 0), .006)
    m.slab((0, .108, -.2170), (.034, .027, .014), "trim", None, .001, (-22, 0, 0), .003)
    for a, y, r, size in ((28, .205, .1700, .034), (-38, .260, .1420, .028), (75, .270, .1360, .026), (-88, .190, .1800, .032), (180, .230, .1600, .036), (128, .180, .1840, .024), (-140, .300, .1250, .024), (5, .325, .1130, .020)):
        a = np.radians(a)
        out = np.array((np.sin(a) * .86, .5, -np.cos(a) * .86), F)
        _star_at(m, (np.sin(a) * (r + .010), y + .004, .034 - np.cos(a) * (r + .010)), out, size * 1.15, "third", .50, a * 40)
    return m


def chef_hat():
    """As high and soft as well-risen dough."""
    m = Hat("wear_chef_hat", tris=1700, cell=.0118)
    m.dome([(.028, .2380), (.060, .2400), (.110, .2340), (.160, .2300)], melt=.01)
    m.dome([(.018, .2405), (.026, .2460), (.108, .2420), (.118, .2370)], "trim", soft=.006, melt=.002)
    m.mouth(None, .018, rim=.002)
    m.ball((0, .245, .035), (.205, .095, .205), "cloth", None, .03)
    for i in range(8):
        a = i / 8 * 2 * np.pi
        big = 1.0 + .10 * np.sin(i * 2.3)
        m.ball((np.sin(a) * .176, .222 + .014 * np.sin(i * 1.7), .035 - np.cos(a) * .176), (.108 * big, .086 * big, .108 * big), "cloth", None, .024)
    m.ball((.020, .318, .030), (.140, .052, .130), "cloth", None, .03)
    return m


def space_helmet():
    """A round white helmet with a wide window, a lamp at each side and two bumps for the ears."""
    m = Hat("wear_space_helmet", tris=2300, cell=.0120, third=YELLOW, lamp=("8fe3d0", "5db4a6"))
    m.ball((0, .035, .035), (.300, .282, .300), "cloth", None, .01)
    m.dome([(-.215, .190), (-.190, .235), (-.140, .258), (-.080, .270)], "cloth", melt=.02)
    m.dome([(-.222, .200), (-.212, .216), (-.194, .228), (-.184, .222)], "trim", soft=.006, melt=.002)
    # The window: a thick frame round it.
    m.ball((0, .010, -.230), (.222, .176, .220), None, None, .010, how="cut")
    m.ball((0, .010, -.230), (.236, .190, .234), "trim", None, 0, how="paint")
    m.ball((0, .030, .030), (.252, .240, .262), None, None, .006, how="cut")
    m.ball((0, .030, .030), (.2570, .245, .267), "inside", None, 0, how="paint")
    m.dome([(-.26, .175), (-.150, .205), (.02, .20)], None, melt=.004, how="cut")
    m.dome([(-.26, .181), (-.150, .211), (.02, .205)], "inside", melt=0, how="paint")
    m.dome([(-.214, .206), (-.208, .220), (-.194, .230), (-.186, .224)], "trim", soft=.006, melt=.002)
    for s in (-1, 1):
        m.roll((.120 * s, .235, .030), (.150 * s, .338, .030), .070, .018, "cloth", None, .022)
        m.ball((.134 * s, .285, -.022), (.026, .042, .014), "third", None, .002, (-14, 0, -16 * s))
        m.drum((.285 * s, .010, .050), (.322 * s, .010, .050), .058, .050, "third", None, .004, .010)
        m.bead((.323 * s, .010, .050), (.010, .030, .030), "lamp", sides=10)
    m.roll((.0, .290, .105), (.0, .385, .150), .0135, .0110, "trim", None, .006)
    m.ball((.0, .394, .154), .0240, "lamp", None, .002)
    return m


def knight_helmet():
    """Of shining steel, the visor up and a guard over each cheek. Its feather is a piece of its own."""
    m = Hat("wear_knight_helmet", tris=2100, cell=.0112, third=YELLOW)
    m.dome([(.030, .2400), (.090, .2440), (.150, .2280), (.200, .1880), (.236, .1300), (.254, .070), (.258, .015)], melt=.01)
    m.dome([(.022, .2430), (.032, .2500), (.058, .2510), (.066, .2470)], "third", soft=.005, melt=.001)
    # A ridge from front to back.
    m.rope([(0, .080, -.2150), (0, .175, -.1880), (0, .245, -.0950), (0, .270, .035), (0, .245, .165), (0, .160, .245), (0, .070, .275)], [.013, .017, .019, .020, .019, .016, .013], "cloth", None, .006, per=4)
    for s in (-1, 1):
        # The guards for the cheeks.
        m.ball((.230 * s, -.060, .000), (.020, .110, .082), "cloth", None, .014, (0, 0, 6 * s))
        m.bead((.246 * s, .010, .010), (.010, .020, .020), "third", sides=8)
    m.dome([(-.22, .216), (-.02, .216), (.05, .216), (.14, .16)], None, melt=.004, how="cut")
    m.dome([(-.22, .221), (-.02, .221), (.03, .221), (.10, .165)], "inside", melt=0, how="paint")
    # The visor, turned up over the forehead.
    def visor(p):
        x, y, z = p[:, 0], p[:, 1] - .105, p[:, 2] - .035
        r = np.sqrt(x * x + z * z + (y * .9) ** 2)
        a = np.arctan2(x, -z)
        shell = np.abs(r - .2680) - .0065
        up = np.maximum(np.abs(y - .005 + .02 * np.abs(a)) - .056 + .010 * np.abs(a), np.abs(a) - 1.45)
        return (np.sqrt(np.maximum(shell, 0) ** 2 + np.maximum(up, 0) ** 2) + np.minimum(np.maximum(shell, up), 0) - .003).astype(F)
    m.shape(visor, np.array((-.29, .03, -.27), F), np.array((.29, .19, .08), F), "trim", None, .003)
    for k in range(-2, 3):
        a = k * .26
        m.slab((np.sin(a) * .2720, .104, .035 - np.cos(a) * .2720), (.012, .050, .016), "inside", None, 0, (0, -np.degrees(a), 0), .004, "paint")
    return m


def plume():
    """The feather of a helmet: it streams behind."""
    m = Wear("wear_plume", tris=420, cell=.0095, worn=False, crease=.010)
    m.rope([(0, -.010, -.010), (0, .062, .012), (0, .112, .072), (0, .118, .150), (0, .070, .222), (0, -.006, .262), (0, -.075, .262)], [.0160, .0340, .0540, .0600, .0520, .0360, .0060], "trim", None, .010, per=5, flat=((1, 0, 0), .60))
    m.rope([(0, .015, .020), (0, .062, .085), (0, .060, .160), (0, .015, .225)], [.0300, .0480, .0500, .0300], "trim", None, .010, per=4, flat=((1, 0, 0), .55))
    for k in range(4):
        # Notches between its locks.
        a = np.radians(20 + 32 * k)
        m.roll((0, .060 + np.sin(a) * .135, .140 - np.cos(a) * -.135), (0, .060 + np.sin(a) * .085, .140 + np.cos(a) * .090), .0110, .0030, None, None, .004, how="cut")
    return m


def tiara():
    """Silver and small, with one jewel that is bigger than the others."""
    m = Hat("wear_tiara", tris=700, cell=.0075, gem=PINK, third=WHITE)
    # A thin arch over the hair, and points on it, the highest in the middle.
    arch = [(np.sin(a) * .222, .118 + .070 * np.cos(a), .015 - np.cos(a) * .205) for a in np.linspace(-1.55, 1.55, 15)]
    m.tube(arch, .0085, "cloth", sides=7, per=2)
    for k, high in ((-3, .030), (-2, .044), (-1, .062), (0, .092), (1, .062), (2, .044), (3, .030)):
        a = k * .235
        foot = np.array((np.sin(a) * .222, .118 + .070 * np.cos(a), .015 - np.cos(a) * .205), F)
        tip = foot + (np.sin(a) * .012, high, -.004)
        for d in (-.105, .105):
            b = a + d
            m.tube([np.array((np.sin(b) * .222, .118 + .070 * np.cos(b), .015 - np.cos(b) * .205), F), tip], .0055, "cloth", sides=5, per=1)
        m.bead(tip, .0100 if k else .0150, "third" if k else "gem", sides=8)
        m.bead(foot + (0, high * .36, -.003), np.array((.0075, .0095, .0060)) * (1.75 if not k else 1), "gem" if k % 2 == 0 else "third", sides=8)
    return m


def side_bow(name="wear_side_bow", dots=False, stripes=False):
    """A big soft bow above one ear."""
    m = Hat(name, tris=900, cell=.0095)
    at = np.array((.085, .222, -.080), F)
    t = clay.turned((-28, -20, -18))
    q = lambda x, y, z: at + t @ np.array((x, y, z), F)
    for s in (-1, 1):
        m.rope([q(.008 * s, 0, 0), q(.060 * s, .044, -.004), q(.124 * s, .054, .004), q(.136 * s, .000, .006), q(.116 * s, -.046, .004), q(.054 * s, -.034, -.004), q(.008 * s, 0, 0)],
               [.016, .0245, .0280, .0265, .0265, .0225, .016], "cloth", None, .005, per=5, flat=(tuple(t @ np.array((0, 0, 1), F)), .72))
        m.ball(q(.076 * s, .004, .004), (.048, .032, .014), "cloth", None, .006, t)
        m.rope([q(.022 * s, .002, -.022), q(.054 * s, .008, -.024), q(.090 * s, .012, -.020)], [.002, .0070, .002], None, None, .005, "cut")
        m.rope([q(.010 * s, -.012, .006), q(.032 * s, -.062, .004), q(.050 * s, -.098, .010)], [.0130, .0190, .0235], "cloth", None, .004, per=4, flat=(tuple(t @ np.array((0, 0, 1), F)), .36))
    m.ball(q(0, 0, -.008), (.0230, .0265, .0210), "trim", None, .004, t)
    if stripes:
        # (Painted, for the stripes of the cloth would run round her head and not along the ribbon.)
        for s in (-1, 1):
            for x in (.040, .076, .112):
                m.slab(q(x * s, .010, 0), (.0165, .30, .30), "trim", None, 0, t @ clay.turned((0, 0, 14 * s)), .002, "paint")
    if dots:
        for x, y in ((.050, .024), (.096, .034), (.084, -.018), (.128, .006), (.040, -.076)):
            for s in (-1, 1):
                for z in (-1, 1):
                    m.ball(q(x * s, y, .002 + z * (.0185 if y > -.04 else .0055)), (.0165, .0165, .022), "trim", None, 0, t, "paint")
    return m


def _boppers(name, end):
    """Two springs on a hoop, with something merry at their ends."""
    m = Hat(name, tris=600, cell=.0085, third=YELLOW)
    _hoop(m)
    for s in (-1, 1):
        way = [(.052 * s, .258, .038), (.070 * s, .330, .030), (.104 * s, .392, .004), (.140 * s, .428, -.034)]
        m.tube(way, .0072, "cloth", sides=6, per=4)
        tip = np.array(way[-1], F)
        if end == "ball":
            m.ball(tip, .0330, "trim", None, .002)
        elif end == "star":
            _star_at(m, tip, (0, .1, -1), .052, "trim", .42)
        else:
            for d in (-1, 1):
                m.rope([tip + (0, -.040, 0), tip + (.016 * d, -.008, 0), tip + (.021 * d, .018, 0)], [.008, .0225, .0245], "trim", None, .003, per=4, flat=((0, 0, 1), .6))
    return m


def unicorn_band():
    """A golden horn with a wreath of small flowers, and two soft ears."""
    m = Hat("wear_unicorn_band", tris=1200, cell=.0090, third=YELLOW, white=WHITE)
    _hoop(m, "white")
    a, b = np.array((0, .230, -.090), F), np.array((0, .420, -.190), F)
    m.roll(a, b, .0350, .0070, "third", None, .004)
    # The line that winds round the horn.
    way = (b - a) / np.linalg.norm(b - a)
    x = np.array((1, 0, 0), F)
    y = np.cross(way, x)
    line = []
    for k in np.linspace(.04, .94, 26):
        r = .0350 + (.0070 - .0350) * k
        t = k * 4.2 * 2 * np.pi
        line.append(a + (b - a) * k + (x * np.cos(t) + y * np.sin(t)) * (r + .0005))
    m.tube(line, .0042, "trim", sides=5, per=1)
    for i, t in enumerate(np.linspace(-1.05, 1.05, 7)):
        at = np.array((np.sin(t) * .160, .205 + .030 * np.cos(t), -.055 - np.cos(t) * .070), F)
        out = np.array((np.sin(t) * .6, .6, -.7), F)
        turn = facing(out / np.linalg.norm(out))
        big = 1.35 if i % 2 == 0 else 1.0
        for k in range(5):
            c = k / 5 * 2 * np.pi
            m.bead(at + turn @ np.array((np.sin(c) * .0175, .002, np.cos(c) * .0175), F) * big, np.array((.0135, .0075, .0135)) * big, "cloth" if i % 2 == 0 else "trim", None, turn, 6)
        m.bead(at + turn @ np.array((0, .006, 0), F), np.array((.0095, .0080, .0095)) * big, "third", None, turn, 6)
    return m


def aviator_cap():
    """A leather cap with flaps, and the goggles pushed up on the forehead."""
    m = Hat("wear_aviator_cap", tris=2300, cell=.0110, third=YELLOW, glass=("8fc6dc", "649fbd"))
    m.dome([(.026, .2395), (.080, .2410), (.130, .2290), (.180, .1950), (.220, .1400), (.240, .080), (.246, .015)], melt=.01)
    m.rope(_ring_of(.238, lambda a: .030 + .012 * np.cos(a), 25), .0115, "cloth", None, .004, per=2)
    for s in (-1, 1):
        m.ball((.224 * s, -.050, .030), (.022, .104, .070), "cloth", None, .016, (0, 0, 7 * s))
        m.rope([(.205 * s, -.120, .020), (.196 * s, -.168, .010), (.190 * s, -.215, .012)], [.0140, .0110, .0115], "cloth", None, .008, per=3, flat=((1, 0, 0), .5))
        m.bead((.243 * s, -.090, .030), (.008, .012, .012), "third", sides=8)
        # A seam over the head at each side.
        m.tube([(.070 * s, .050, -.198), (.082 * s, .150, -.170), (.086 * s, .222, -.070), (.086 * s, .232, .050), (.082 * s, .180, .180), (.074 * s, .060, .262)], .0040, "trim", sides=5, per=3)
    m.dome([(-.24, .214), (-.02, .216), (.05, .214), (.14, .16)], None, melt=.004, how="cut")
    m.dome([(-.24, .219), (-.02, .221), (.05, .219), (.14, .165)], "inside", melt=0, how="paint")
    # The goggles.
    m.rope(_ring_of(.244, lambda a: .100 + .018 * np.cos(a), 25), .0170, "trim", None, .002, per=2, flat=((0, 1, 0), 1.0))
    for s in (-1, 1):
        a = .30 * s
        at = np.array((np.sin(a) * .262, .122, .035 - np.cos(a) * .262), F)
        out = np.array((np.sin(a), .22, -np.cos(a)), F)
        out /= np.linalg.norm(out)
        m.drum(at - out * .024, at + out * .014, .0620, .0560, "third", None, .003, .008)
        m.ball(at + out * .010, (.0440, .0120, .0440), "glass", None, .001, facing(out))
        m.bead(at + out * .0225 + np.array((-.012, .012, 0), F), (.0125, .0020, .0070), "trim", None, facing(out), 6)
    m.ball((0, .122, -.240), (.020, .010, .012), "third", None, .004)
    return m


def headphones(name="wear_headphones", fluffy=False):
    """Big soft headphones; the fluffy ones are for the winter."""
    m = Hat(name, tris=1000, cell=.0100, third=WHITE)
    _hoop(m, "cloth", .0165 if not fluffy else .0110, .246, .272, .0)
    for s in (-1, 1):
        if fluffy:
            m.ball((.252 * s, -.010, .020), (.050, .070, .070), "trim", None, .01)
            for i in range(16):
                a, up = i * 2.4, 1 - 2 * (i + .5) / 16
                r = np.sqrt(1 - up * up)
                m.ball(np.array((up * .040 * s + .252 * s, -.010 + np.cos(a) * r * .060, .020 + np.sin(a) * r * .060), F), .0285, "trim", None, .010)
        else:
            m.drum((.206 * s, -.010, .020), (.244 * s, -.010, .020), .074, .078, "trim", None, .004, .016)
            m.drum((.240 * s, -.010, .020), (.276 * s, -.010, .020), .068, .056, "cloth", None, .003, .012)
            _star_at(m, (.278 * s, -.010, .020), (s, .02, 0), .034, "third", .35)
    return m


def sailor_hat():
    """Round, white and flat, with a dark band and two ribbons behind."""
    m = Hat("wear_sailor_hat", tris=1200, cell=.0110, third=YELLOW)
    m.dome([(.070, .2370), (.110, .2380), (.135, .2480), (.160, .2820), (.190, .2880), (.218, .2620), (.240, .180), (.250, .100), (.254, .015)], "cloth", melt=.01)
    m.dome([(.060, .2395), (.068, .2440), (.112, .2430), (.120, .2390)], "trim", soft=.005, melt=.002)
    m.mouth(None, .060, rim=.001)
    m.ball((0, .258, .035), (.024, .013, .024), "trim", None, .003)
    # An anchor in gold on the band.
    at = np.array((0, .091, -.2100), F)
    m.tube([at + (0, .018, 0), at + (0, -.019, 0)], .0034, "third", sides=6, per=1)
    m.tube([at + (-.0115, .010, 0), at + (.0115, .010, 0)], .0028, "third", sides=5, per=1)
    m.tube([at + (np.sin(a) * .0185, -.002 - np.cos(a) * .0180, 0) for a in np.linspace(-1.25, 1.25, 9)], .0034, "third", sides=5, per=1)
    m.bead(at + (0, .0215, 0), (.0056, .0056, .004), "third", sides=7)
    return m


def cap_back():
    """A cap put on back to front: the strap is on the forehead, with some hair under it."""
    m = Hat("wear_cap_back", tris=1300)
    m.dome([(.022, .238), (.060, .2415), (.110, .233), (.155, .209), (.195, .166), (.222, .108), (.235, .050), (.239, .012)])
    m.dome([(.016, .239), (.024, .2435), (.040, .2445), (.048, .241)], "cloth", soft=.004, melt=.002)
    m.plate(lambda x, z: np.sqrt((x / .165) ** 2 + ((z - .255) / .170) ** 2) * .160 - .160, lambda x, z: .030 - 1.5 * x * x - .22 * np.maximum(z - .270, -.03), (.45, -.10, .10), .0165, "trim", melt=.003)
    m.mouth(None, .016, rim=.002)
    m.ball((0, .240, .035), (.017, .010, .017), "trim", melt=.002)
    # The opening in front, and the strap.
    m.ball((0, .058, -.205), (.066, .044, .050), None, None, .003, how="cut")
    m.ball((0, .058, -.205), (.073, .051, .056), "trim", None, 0, how="paint")
    m.rope([(-.072, .034, -.1950), (-.036, .036, -.2060), (0, .037, -.2090), (.036, .036, -.2060), (.072, .034, -.1950)], .0125, "cloth", None, .003, per=3, flat=((0, 0, 1), .6))
    m.slab((.022, .037, -.2170), (.026, .022, .008), "trim", None, .001, (0, 6, 0), .003)
    return m


def flat_cap():
    """A soft newsboy's cap: eight pieces, a small peak, a button."""
    m = Hat("wear_flat_cap", tris=1200, cell=.0108)
    m.dome([(.052, .2380), (.085, .2520), (.115, .2760), (.150, .2800), (.188, .2600), (.222, .2000), (.244, .110), (.250, .015)], folds=(8, .0065, .226, .13), melt=.012)
    m.dome([(.040, .2390), (.048, .2430), (.070, .2440), (.080, .2420)], "trim", soft=.005, melt=.002)
    m.plate(lambda x, z: np.sqrt((x / .180) ** 2 + ((z + .150) / .165) ** 2) * .165 - .165, lambda x, z: .062 - 1.7 * x * x + .40 * np.minimum(z + .200, .03), (.40, -.10, .12), .0180, "cloth", melt=.004)
    m.mouth(None, .040, rim=.001)
    m.ball((0, .252, .035), (.024, .014, .024), "trim", None, .003)
    return m


def party_hat():
    """A small pointed hat put on slantwise, with a pompom."""
    m = Hat("wear_party_hat", tris=700, cell=.0090, back=0, third=YELLOW)
    a, b = np.array((-.062, .222, -.055), F), np.array((-.118, .425, -.090), F)
    way = (b - a) / np.linalg.norm(b - a)
    m.roll(a, b, .0880, .0080, "cloth", None, .004)
    m.slice(a, -way)
    x = np.cross(way, np.array((0, 0, 1), F))
    x /= np.linalg.norm(x)
    y = np.cross(way, x)
    line = []
    for k in np.linspace(.03, .90, 30):
        r = .0880 + (.0080 - .0880) * k
        t = k * 3.4 * 2 * np.pi
        line.append(a + (b - a) * k + (x * np.cos(t) + y * np.sin(t)) * (r + .0005))
    m.ribbon(line, [(p - (a + way * np.dot(p - a, way))) for p in line], .0095, .0030, "trim", 1)
    for i in range(14):
        u, up = i * 2.4, 1 - 2 * (i + .5) / 14
        r = np.sqrt(1 - up * up)
        m.ball(b + np.array((np.cos(u) * r, up, np.sin(u) * r), F) * .020, .0160, "third", None, .004)
    return m


def mushroom_hat():
    """The cap of a big mushroom. Somebody in the forest is looking for it."""
    m = Hat("wear_mushroom_hat", tris=1700, cell=.0120, back=.030)
    m.dome([(.058, .3300), (.072, .3520), (.100, .3560), (.150, .3300), (.210, .2720), (.262, .1880), (.288, .100), (.294, .015)], melt=.006)
    # Pale gills below, going in to the head.
    m.dome([(.030, .235), (.052, .310), (.066, .3370)], None, soft=.004, melt=.004, how="cut")
    m.dome([(.030, .2400), (.056, .3180), (.074, .3440)], "trim", soft=.002, melt=0, how="paint")
    m.dome([(-.02, .20), (.050, .214), (.064, .210)], "inside", soft=.002, melt=0, how="paint")
    m.dome([(.0, .226), (.040, .236), (.060, .234)], "trim", soft=.004, melt=.002, how="paint")
    for a, y, r, size in ((0, .172, .3080, .050), (52, .205, .2720, .038), (-48, .190, .2920, .042), (100, .160, .3200, .046), (-104, .196, .2840, .036), (150, .200, .2780, .048), (-150, .165, .3160, .040), (30, .272, .1560, .040), (-120, .276, .1450, .034), (20, .118, .3480, .030), (-80, .118, .3500, .028), (126, .112, .3520, .028)):
        a = np.radians(a)
        out = np.array((np.sin(a) * (.35 + r), (y - .06) * 3.0, -np.cos(a) * (.35 + r)), F)
        out /= np.linalg.norm(out)
        m.ball((np.sin(a) * r, y, .030 - np.cos(a) * r), (size, .0120, size), "trim", None, .002, facing(out))
    return m


def berry_hat():
    """A knitted berry: leaves on the top and a stalk."""
    m = Hat("wear_berry_hat", tris=1500, cell=.0105, leaf=GREEN)
    m.dome([(.030, .2400), (.080, .2480), (.130, .2430), (.180, .2150), (.222, .1600), (.246, .095), (.254, .015)], melt=.01)
    m.dome([(.016, .2360), (.024, .2440), (.044, .2470), (.052, .2430)], "trim", soft=.006, melt=.003)
    m.mouth(None, .016, rim=.002)
    for k in range(6):
        a = (k + .5) / 6 * 2 * np.pi
        w = lambda r, y: (np.sin(a) * r, y, .035 - np.cos(a) * r)
        m.rope([w(.0, .262), w(.064, .262), w(.122, .232), w(.158, .186 + .012 * (k % 2))], [.0240, .0330, .0270, .0050], "leaf", None, .004, per=4, flat=((np.sin(a) * .45, .9, -np.cos(a) * .45), .40))
    m.rope([(0, .258, .035), (.004, .296, .038), (.022, .326, .034)], [.0165, .0130, .0150], "leaf", None, .006, per=4)
    return m


def rain_hat():
    """The hat of an old skipper: its brim is short in front and long behind."""
    m = Hat("wear_rain_hat", tris=1300, cell=.0108)
    m.dome([(.060, .2400), (.110, .2380), (.160, .2240), (.205, .1860), (.236, .1250), (.250, .060), (.252, .015)], folds=(6, .0045, .245, .10), melt=.01)
    m.brim(lambda a: .322 + .085 * np.clip(-np.cos(a), 0, 1), lambda r, a: .074 - (.34 + .52 * np.clip(-np.cos(a), 0, 1)) * (r - .225), thick=.0165, inner=.20)
    m.dome([(.074, .2440), (.080, .2460), (.098, .2445), (.104, .2410)], "trim", soft=.004, melt=.001)
    m.dome([(-.14, .33), (-.02, .33), (.030, .28), (.066, .236)], "inside", soft=.001, melt=0, how="paint")
    m.brim(lambda a: .33 + .085 * np.clip(-np.cos(a), 0, 1), lambda r, a: .084 - (.34 + .52 * np.clip(-np.cos(a), 0, 1)) * (r - .225), thick=.001, inner=.40)
    return m


def cone_hat():
    """A princess's tall pointed hat; its veil hangs from the tip and is a piece of its own."""
    m = Hat("wear_cone_hat", tris=1000, cell=.0110, third=YELLOW)
    a, b = np.array((0, .175, .050), F), np.array((0, .520, .235), F)
    way = (b - a) / np.linalg.norm(b - a)
    m.roll(a, b, .1180, .0120, "cloth", None, .004)
    m.slice(a - way * .012, -way)
    for k, paint, thick in ((.02, "trim", .0145), (.34, "third", .0075), (.62, "third", .0065)):
        r = .1180 + (.0120 - .1180) * k
        m.ring(a + (b - a) * k, r + .002, thick, paint, None, .002, (28, 0, 0))
    m.ball(b, .0190, "third", None, .003)
    return m


def veil():
    m = Wear("wear_veil", tris=260, cell=.0085, worn=False, crease=0)
    m.ribbon([(0, 0, 0), (.004, -.070, .050), (-.006, -.190, .080), (.006, -.320, .070), (0, -.430, .085)], [(0, .6, 1), (0, .3, 1), (.12, 0, 1), (-.12, 0, 1), (0, 0, 1)], [.0120, .0420, .0640, .0760, .0860], .0045, "trim", 4)
    return m


def swim_cap():
    """A bathing cap with rubber flowers."""
    m = Hat("wear_swim_cap", tris=1050, cell=.0105, third=YELLOW)
    m.dome([(.022, .2370), (.080, .2400), (.130, .2280), (.180, .1940), (.220, .1390), (.240, .080), (.246, .015)], melt=.01)
    m.dome([(.012, .2370), (.018, .2410), (.034, .2415), (.040, .2390)], "trim", soft=.004, melt=.001)
    m.mouth(None, .012, rim=.001)
    for i, (a, y) in enumerate(((0, .115), (62, .130), (-62, .130), (122, .115), (-122, .115), (180, .130), (30, .205), (-35, .212), (150, .205))):
        a = np.radians(a)
        r = np.interp(y, (.08, .13, .18, .22), (.240, .228, .194, .139))
        out = np.array((np.sin(a) * r, max(0.02, (y - .06)) * 1.1, -np.cos(a) * r), F)
        t = facing(out / np.linalg.norm(out))
        at = np.array((np.sin(a) * r, y, .035 - np.cos(a) * r), F)
        for k in range(5):
            c = k / 5 * 2 * np.pi
            m.bead(at + t @ np.array((np.sin(c) * .0230, .004, np.cos(c) * .0230), F), (.0180, .0085, .0180), "trim", None, t, 7)
        m.bead(at + t @ np.array((0, .008, 0), F), (.0130, .0090, .0130), "third", None, t, 7)
    return m


def _hood_of(name, tris=2300, **paints):
    """The warm hood of an animal costume: round, open for the face, with room for the ears of the animal."""
    m = Hat(name, tris=tris, cell=.0118, **paints)
    m.ball((0, .040, .040), (.262, .236, .262), "cloth", None, .01)
    m.dome([(-.190, .150), (-.160, .205), (-.110, .238), (-.050, .254), (.0, .258)], "cloth", melt=.02)
    return m


def _open(m, wide=.196, high=.142, y=-.010, rim="trim", edge=.016):
    """Cuts the opening for the face and the room for the head."""
    m.ball((0, y, -.215), (wide, high, .200), None, None, .010, how="cut")
    if rim:
        m.ball((0, y, -.215), (wide + edge, high + edge, .200 + edge), rim, None, 0, how="paint")
    m.dome([(-.24, .140), (-.160, .175), (-.10, .200), (.02, .205), (.12, .15)], None, melt=.004, how="cut")
    m.dome([(-.24, .146), (-.160, .181), (-.10, .206), (.02, .211), (.12, .156)], "inside", melt=0, how="paint")
    return m


def _hood_eyes(m, y, x, size, white=True):
    for s in (-1, 1):
        a = np.arctan2(x * s, .24)
        out = np.array((np.sin(a), .55, -np.cos(a)), F)
        at = np.array((x * s, y, .040 - .262 * np.sqrt(max(0, 1 - (x / .262) ** 2 - ((y - .04) / .236) ** 2))), F)
        t = facing(out / np.linalg.norm(out))
        m.ball(at, (size, size * .50, size * 1.18), "dark", None, .001, t)
        m.bead(at + t @ np.array((-.32 * size, size * .46, -.42 * size), F), (size * .30, size * .16, size * .30), "white", None, t, 6)


def bear_hood():
    m = _hood_of("wear_hood_bear", dark=DARK, white=WHITE)
    for s in (-1, 1):
        m.ball((.168 * s, .218, .020), (.076, .076, .044), "cloth", None, .016, (0, 14 * s, 0))
        m.ball((.170 * s, .220, -.022), (.046, .046, .018), "trim", None, .003, (0, 14 * s, 0))
    m.ball((0, .182, -.176), (.058, .036, .040), "trim", None, .008)
    m.ball((0, .200, -.208), (.022, .0150, .0140), "dark", None, .002)
    _hood_eyes(m, .208, .080, .0165)
    return _open(m)


def fox_hood():
    m = _hood_of("wear_hood_fox", dark=DARK, white=WHITE)
    for s in (-1, 1):
        m.roll((.140 * s, .190, .010), (.206 * s, .352, -.004), .074, .012, "cloth", None, .018, flat=((0, 0, 1), .62))
        m.roll((.148 * s, .205, -.030), (.198 * s, .318, -.030), .042, .006, "trim", None, .003, flat=((0, 0, 1), .45))
        m.ball((.208 * s, .350, .0), (.040, .046, .040), "dark", None, 0, how="paint")
        # White cheeks with a tuft.
        m.ball((.205 * s, -.060, -.080), (.050, .070, .070), "white", None, .014)
        m.roll((.225 * s, -.080, -.060), (.268 * s, -.118, -.050), .034, .006, "white", None, .010)
    m.roll((0, .180, -.165), (0, .176, -.232), .054, .027, "cloth", None, .016)
    m.ball((0, .182, -.258), (.0180, .0150, .0140), "dark", None, .002)
    _hood_eyes(m, .212, .082, .0160)
    return _open(m, rim=None)


def frog_hood():
    m = _hood_of("wear_hood_frog", dark=DARK, white=WHITE)
    for s in (-1, 1):
        m.ball((.108 * s, .246, -.086), (.070, .068, .062), "cloth", None, .018)
        m.ball((.112 * s, .254, -.120), (.050, .050, .040), "white", None, .002)
        m.ball((.108 * s, .254, -.146), (.0260, .0300, .0190), "dark", None, .002)
        m.bead((.100 * s - .008, .266, -.166), (.0080, .0080, .0050), "white", sides=6)
        m.ball((.196 * s, .148, -.128), (.022, .018, .014), "trim", None, .002, (0, -50 * s, 0))
    # A long smile over the forehead.
    m.tube([(x, y, .040 - .264 * np.sqrt(1 - (x / .262) ** 2 - ((y - .04) / .236) ** 2)) for x, y in ((-.128, .186), (-.070, .166), (0, .159), (.070, .166), (.128, .186))], .0062, "dark", sides=6, per=4)
    return _open(m)


def rabbit_hood():
    m = _hood_of("wear_hood_rabbit", 2400, dark=DARK, white=WHITE)
    # One ear stands, the other is tired.
    m.rope([(.092, .220, .020), (.112, .330, .030), (.118, .440, .036), (.112, .520, .030)], [.046, .060, .056, .024], "cloth", None, .014, per=5, flat=((0, 0, 1), .50))
    m.rope([(.098, .270, -.006), (.114, .350, .002), (.117, .430, .010), (.112, .485, .012)], [.020, .034, .032, .010], "trim", None, .002, per=5, flat=((0, 0, 1), .40))
    m.rope([(-.092, .220, .020), (-.118, .318, .026), (-.168, .398, .014), (-.232, .402, -.010), (-.276, .345, -.026)], [.046, .058, .056, .054, .024], "cloth", None, .014, per=5, flat=((0, .25, 1), .50))
    m.rope([(-.100, .270, -.008), (-.124, .330, -.006), (-.170, .384, -.020), (-.226, .384, -.040), (-.262, .345, -.052)], [.018, .032, .032, .030, .010], "trim", None, .002, per=5, flat=((0, .25, 1), .40))
    m.ball((0, .182, -.205), (.0170, .0120, .0120), "trim", None, .002)
    for s in (-1, 1):
        m.ball((.022 * s, .162, -.206), (.026, .020, .018), "white", None, .006)
    _hood_eyes(m, .204, .076, .0165)
    return _open(m)


def penguin_hood():
    m = _hood_of("wear_hood_penguin", dark=DARK, white=WHITE)
    # A white face with a point in the middle, like a heart, and a beak.
    for s in (-1, 1):
        m.ball((.092 * s, .070, -.190), (.108, .102, .120), "white", None, 0, how="paint")
    m.roll((0, .170, -.200), (0, .154, -.262), .042, .012, "trim", None, .006, flat=((0, 1, 0), .62))
    for k, (x, y) in enumerate(((-.018, .305), (.0, .325), (.020, .302))):
        m.roll((0, .262, .030), (x * 2.2, y, .050 + .012 * k), .018, .005, "cloth", None, .008)
    _hood_eyes(m, .204, .090, .0170)
    return _open(m, rim="white")


def dino_hood():
    m = _hood_of("wear_hood_dino", 2600, dark=DARK, white=WHITE, third=YELLOW)
    # Spikes from the forehead down to the neck.
    for y, z, up, back, big in ((.268, -.050, .95, -.20, .046), (.282, .040, 1.0, .10, .054), (.244, .150, .72, .66, .054), (.150, .238, .35, .94, .050), (.030, .286, .05, 1.0, .044), (-.090, .270, -.15, .98, .038)):
        at, way = np.array((0, y, z), F), np.array((0, up, back), F)
        m.roll(at - way * .012, at + way * big * 1.3, big, .006, "third", None, .004, flat=((1, 0, 0), .42))
    # The upper jaw over the face, and teeth under its edge.
    m.ball((0, .176, -.150), (.138, .052, .112), "cloth", None, .022)
    for k in range(-3, 4):
        a = k * .42
        at = np.array((np.sin(a) * .118, .146 - .012 * abs(np.sin(a)), -.150 - np.cos(a) * .092), F)
        m.roll(at + (0, .010, 0), at + (0, -.020, .002), .0140, .0030, "white", None, .001)
    for s in (-1, 1):
        m.ball((.094 * s, .222, -.130), (.044, .044, .040), "cloth", None, .014)
        m.bead((.040 * s, .200, -.2420), (.0085, .0070, .0060), "dark", sides=6)
    _hood_eyes(m, .222, .096, .0220)
    return _open(m, rim=None, high=.132)


def lion_hood():
    m = _hood_of("wear_hood_lion", 2900, dark=DARK, white=WHITE)
    # The mane: a wreath of thick locks round the face.
    for i in range(17):
        a = (i / 17) * 2 * np.pi
        if abs(a - np.pi) < .55:
            continue
        r = 1.0 + .08 * np.sin(i * 2.7)
        at = np.array((np.sin(a) * .214, .020 + np.cos(a) * .190, -.060), F)
        out = np.array((np.sin(a) * .85, np.cos(a) * .85, .28), F)
        m.roll(at, at + out * .080 * r, .060, .036, "trim", None, .010)
    for s in (-1, 1):
        m.ball((.150 * s, .236, .040), (.054, .056, .034), "cloth", None, .012)
        m.ball((.152 * s, .238, .008), (.030, .032, .014), "trim", None, .003)
    return _open(m, rim="trim", edge=.012)


# ------------------------------------------------------------ on the face

def heart_glasses():
    out = [(.0790 + x, y) for x, y in ((0, -.064), (-.030, -.034), (-.055, .000), (-.056, .032), (-.036, .053), (-.014, .050), (0, .030), (.014, .050), (.036, .053), (.056, .032), (.055, .000), (.030, -.034))]
    m = Hat("wear_heart_glasses", tris=100, lens=PINK, light=WHITE)
    for s in (-1, 1):
        _lens(m, s, out, .0072, "cloth", "lens", streak="light")
    _temples(m, "cloth", .0060, .1360, .020, .0230)
    return m


def flower_glasses():
    out = []
    for k in range(20):
        a = np.radians(90 + 18 * k)
        r = (.0660, .0620, .0440, .0620)[k % 4]
        out.append((.0780 + np.cos(a) * r, np.sin(a) * r - .002))
    m = Hat("wear_flower_glasses", tris=100, lens=("8fc6dc", "649fbd"), light=WHITE)
    for s in (-1, 1):
        points = [_face(x * s, y, .0095) for x, y in out]
        m.tube(points + points[:1], .0100, "cloth", sides=6, per=1)
        m.fin([_face(x * s, y, .0085) for x, y in out], "lens", thick=.006, bow=_face(.078 * s, -.002, .0125))
        m.ribbon([_face(.078 * s - .016, .008, .0150), _face(.078 * s + .004, -.018, .0150)], [(0, 0, -1), (0, 0, -1)], [.0070, .0055], .0008, "light", 1)
    _temples(m, "cloth", .0060, .1400, .012, .0140)
    return m


def swim_goggles():
    """Goggles for looking at the fishes."""
    outline = [(.022, .018), (.036, .040), (.072, .046), (.110, .040), (.132, .016), (.128, -.016), (.100, -.040), (.060, -.040), (.030, -.022)]
    m = Hat("wear_swim_goggles", tris=100, lens=("8fc6dc", "649fbd"), light=WHITE)
    for s in (-1, 1):
        _lens(m, s, outline, .0135, "cloth", "lens", out=.0110, streak="light")
    m.tube([_face(-.018, .008, .010), _face(0, .012, .011), _face(.018, .008, .010)], .0080, "cloth", sides=6, per=3)
    for s in (-1, 1):
        m.tube([_face(.134 * s, .002, .010), _face(.164 * s, .006, .006), np.array((.206 * s, .012, -.050), F), np.array((.232 * s, .022, .035), F), np.array((.190 * s, .030, .180), F), np.array((0, .034, .262), F)], .0088, "trim", sides=6, per=4)
    return m


def hero_mask():
    """A mask nobody can see through. Well, almost nobody."""
    m = Hat("wear_hero_mask", tris=100)
    top = [(.000, .046), (.040, .064), (.090, .070), (.140, .078), (.176, .090)]
    low = [(.000, -.020), (.030, -.050), (.078, -.064), (.126, -.050), (.166, .010)]
    eye = [(.024, .004), (.040, .034), (.080, .046), (.118, .034), (.132, .000), (.114, -.030), (.076, -.040), (.040, -.028)]
    # A ring of cloth round each eye, made of strips between the eye and the edge of the mask.
    outer = [(.000, .012), (.012, .052), (.074, .068), (.140, .076), (.172, .050), (.146, -.036), (.076, -.064), (.018, -.040)]
    for s in (-1, 1):
        for i in range(8):
            j = (i + 1) % 8
            a, b, c, d = outer[i], outer[j], eye[j], eye[i]
            q = [_face(x * s, y, .0070) for x, y in (a, b, c, d)]
            mid = _face((a[0] + b[0] + c[0] + d[0]) / 4 * s, (a[1] + b[1] + c[1] + d[1]) / 4, .0080)
            m.fin(q if s > 0 else q[::-1], "cloth", thick=.007, bow=mid)
        m.tube([_face(x * s, y, .0085) for x, y in eye] + [_face(eye[0][0] * s, eye[0][1], .0085)], .0040, "trim", sides=5, per=2)
        # Its points at the temples, and the ribbon back to the knot.
        m.fin([_face(.140 * s, .076, .007), _face(.172 * s, .050, .007), np.array((.222 * s, .100, -.110), F)], "cloth", thick=.007)
        m.tube([_face(.165 * s, .050, .004), np.array((.214 * s, .052, -.040), F), np.array((.222 * s, .050, .050), F), np.array((.170 * s, .046, .190), F), np.array((0, .044, .256), F)], .0085, "cloth", sides=6, per=4)
    m.fin([_face(-.018, .046, .0072), _face(.018, .046, .0072), _face(.022, -.018, .0072), _face(0, -.034, .0072), _face(-.022, -.018, .0072)], "cloth", thick=.007)
    return m


def funny_glasses():
    """Round glasses with a big nose and a moustache: nobody will know who this is."""
    m = Hat("wear_funny_glasses", tris=420, cell=.0080, nose=("f7b98f", "db9069"))
    ring = [(.0765 + np.cos(a) * .0560, .006 + np.sin(a) * .0590) for a in np.linspace(0, 2 * np.pi, 13)[:-1]]
    for s in (-1, 1):
        _lens(m, s, ring, .0092, "cloth")
    _temples(m, "cloth", .0070, .1325, .014, .0220)
    at = _face(0, -.022, .010)
    m.ball(at + (0, .004, -.012), (.0260, .0300, .0280), "nose", None, .006)
    for s in (-1, 1):
        m.ball(at + (.019 * s, -.012, .004), (.0140, .0120, .0130), "nose", None, .006)
        m.rope([_face(.004 * s, -.054, .012), _face(.030 * s, -.062, .012), _face(.058 * s, -.054, .010), _face(.076 * s, -.034, .009)], [.0130, .0155, .0105, .0030], "trim", None, .005, per=4)
    return m


# ------------------------------------------------------------ round the neck

def bandana():
    """A kerchief: its point hangs in front, the knot is behind."""
    m = Wear("wear_bandana", tris=800, cell=.0084)
    for y, wide, thick, tilt in ((.612, .0740, .0165, 7),):
        m.ring((0, y, .004), wide, thick, "cloth", None, .006, (tilt, 0, 0))
    m.rows = m._even([(r[0], r[1] + .008, r[2] + .008) + tuple(r[3:]) for r in SHIRT])
    m.panel(m.rows, lambda x, y: np.maximum(np.maximum((np.abs(x) * .80 - (y - .488)) * .75, y - .606), np.abs(x) - .085), .0040, .0125, "cloth", melt=.004)
    for s in (-1, 1):
        m.rope([(0, .612, .080), (.026 * s, .592, .094), (.040 * s, .566, .100)], [.0110, .0150, .0060], "cloth", None, .004, per=4, flat=((0, 0, 1), .5))
    m.ball((0, .614, .080), (.0170, .0150, .0130), "cloth", None, .004)
    m.loose.append((lambda p: np.ones(len(p), F), "chest"))
    return m


def bow_tie():
    m = Wear("wear_bow_tie", tris=620, cell=.0078)
    m.ring((0, .604, .002), .0660, .0095, "trim", None, .003, (10, 0, 0))
    at = np.array((0, .568, -.1030), F)
    for s in (-1, 1):
        m.rope([at, at + (.036 * s, .002, -.002), at + (.074 * s, .003, .008)], [.0140, .0240, .0330], "cloth", None, .003, per=4, flat=((0, 0, 1), .50))
        m.rope([at + (.014 * s, .002, -.018), at + (.040 * s, .003, -.021)], [.0055, .0015], None, None, .003, "cut")
    m.ball(at + (0, 0, -.006), (.0155, .0185, .0130), "trim", None, .002)
    m.loose.append((lambda p: np.ones(len(p), F), "chest"))
    return m


def flower_garland():
    """A garland from an island far away: a ring of flowers down over the shoulders."""
    m = Wear("wear_garland", tris=500, cell=.0086, third=YELLOW, leaf=GREEN)
    line = [(np.sin(a) * .1080, .602 - .036 * np.cos(a) ** 2 * (1 if np.cos(a) > 0 else .3), .004 - np.cos(a) * (.1060 if np.cos(a) > 0 else .0980)) for a in np.linspace(0, 2 * np.pi, 25)]
    m.rope(line, .0100, "leaf", None, .003, per=2)
    for i in range(16):
        p = np.array(line[int(i * 1.5)], F) if i % 2 == 0 else (np.array(line[int(i * 1.5)], F) + np.array(line[int(i * 1.5) + 1], F)) / 2
        out = np.array((p[0], .045, p[2]), F)
        out /= np.linalg.norm(out)
        t = facing(out)
        at = p + out * .006
        for k in range(5):
            c = k / 5 * 2 * np.pi + i
            m.bead(at + t @ np.array((np.sin(c) * .0165, .003, np.cos(c) * .0165), F), (.0128, .0062, .0128), ("cloth", "trim", "third")[i % 3], None, t, 6)
        m.bead(at + t @ np.array((0, .007, 0), F), (.0080, .0060, .0080), "third" if i % 3 != 2 else "trim", None, t, 6)
    m.loose.append((lambda p: np.ones(len(p), F), "chest"))
    return m


def bell_collar():
    """A cat's collar with a golden bell."""
    m = Wear("wear_bell_collar", tris=700, cell=.0078, third=YELLOW, dark=("6b432d", "4a2e20"))
    m.ring((0, .600, .002), .0740, .0145, "cloth", None, .003, (10, 0, 0))
    at = np.array((0, .552, -.1080), F)
    m.ball(at, (.0340, .0340, .0310), "third", None, .002)
    m.ring(at, .0330, .0048, "third", None, .002)
    m.bead(at + (0, -.0150, -.0270), (.0075, .0120, .0055), "dark", sides=7)
    m.bead(at + (0, .002, -.0320), (.0200, .0026, .0030), "dark", sides=6)
    for k in range(7):
        a = (k + 1.5) / 9 * 2 * np.pi
        p = np.array((np.sin(a) * .0870, .600 - .014 * np.cos(a), .002 - np.cos(a) * .0870), F)
        m.bead(p, (.0065, .0065, .0065), "trim", sides=6)
    m.loose.append((lambda p: np.ones(len(p), F), "chest"))
    return m


# ------------------------------------------------------------ on the back

def cape_collar():
    """The upper edge of a cape, with a clasp. The cape hangs from it and is a piece of its own."""
    m = Wear("wear_cape_collar", tris=520, cell=.0084, third=YELLOW)
    m.rope([(-.010, .590, -.0860), (-.052, .604, -.0660), (-.086, .616, -.010), (-.080, .624, .046), (-.040, .628, .078), (0, .629, .086), (.040, .628, .078), (.080, .624, .046), (.086, .616, -.010), (.052, .604, -.0660), (.010, .590, -.0860)],
           [.0110, .0130, .0160, .0185, .0200, .0200, .0200, .0185, .0160, .0130, .0110], "cloth", None, .004, per=4)
    m.ball((0, .588, -.0900), (.0185, .0185, .0100), "third", None, .002)
    m.loose.append((lambda p: np.ones(len(p), F), "chest"))
    return m


def cape(name="wear_cape", long=.44, tris=1300, stars=False, **paints):
    """A cape hanging from its upper edge at (0, 0, 0): folds, a lining of another colour, a hem that swings."""
    m = Wear(name, tris=tris, cell=.0098, worn=False, crease=.010, **paints)

    def far(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        t = np.clip(-y / long, 0, 1)
        half = .088 + .120 * t ** .8                                     # half as wide as this
        u = np.clip(x / half, -1.2, 1.2)
        # Round the shoulders above, straighter below, in soft folds.
        at = .036 * t - (.070 * (1 - t) ** 1.5 + .020) * u * u + .0125 * t * np.cos(u * 3 * np.pi)
        side = np.abs(z - at) * .82 - .0085
        out = np.maximum(np.abs(x) - half, np.maximum(y, -y - long - .012 * np.cos(u * 3 * np.pi)))
        return (np.sqrt(np.maximum(side, 0) ** 2 + np.maximum(out, 0) ** 2) + np.minimum(np.maximum(side, out), 0) - .003).astype(F)
    m.shape(far, np.array((-.24, -long - .03, -.13), F), np.array((.24, .015, .08), F), "cloth", None, .002)

    def lining(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        t = np.clip(-y / long, 0, 1)
        half = .088 + .120 * t ** .8
        u = np.clip(x / half, -1.2, 1.2)
        at = .036 * t - (.070 * (1 - t) ** 1.5 + .020) * u * u + .0125 * t * np.cos(u * 3 * np.pi)
        return np.maximum(z - at + .0010, -.1 - z).astype(F)
    m._lump("paint", lining, np.array((-.24, -long - .03, -.13), F), np.array((.24, .015, .08), F), "trim", None, 0)
    if stars:
        for x, y, size in ((.0, -.110, .026), (-.070, -.165, .021), (.078, -.190, .024), (-.012, -.235, .030), (-.110, -.275, .025), (.120, -.300, .021), (.045, -.330, .023), (-.050, -.365, .024), (.145, -.385, .022), (-.150, -.385, .020)):
            t = -y / long
            half = .088 + .120 * t ** .8
            u = x / half
            _star_at(m, (x, y, .036 * t - (.070 * (1 - t) ** 1.5 + .020) * u * u + .0125 * t * np.cos(u * 3 * np.pi) + .0165), (x * 1.5, .1, 1), size * 1.15, "third", .42, x * 900)
    return m


def _wing_pair(name, upper, lower, dark="trim", **paints):
    """Small wings on the back: thin blades with a vein or two. They look toward +z and stand out from the back."""
    m = Wear(name, tris=300, cell=.0085, worn=False, crease=0, **paints)
    for s in (-1, 1):
        for outline, thick in ((upper, .010), (lower, .009)):
            q = [np.array((x * s, y, .012 + abs(x) * .42), F) for x, y in outline]
            mid = np.mean(q, axis=0)
            m.fin(q if s > 0 else q[::-1], "cloth", thick=thick, bow=mid)
            m.tube(q + q[:1], .0052, dark, sides=5, per=2)
            m.tube([q[0], (q[0] + mid * 2) / 3, mid * .4 + q[len(q) // 2] * .6], .0036, dark, sides=4, per=2)
    m.ball((0, 0, .004), (.022, .034, .016), dark, None, .004)
    return m


def bee_wings():
    return _wing_pair("wear_bee_wings", [(0, .008), (.050, .062), (.120, .108), (.180, .108), (.202, .066), (.172, .022), (.100, .000)], [(0, -.004), (.060, -.004), (.122, -.022), (.140, -.060), (.106, -.084), (.052, -.056)])


def fairy_wings():
    return _wing_pair("wear_fairy_wings", [(0, .010), (.040, .090), (.110, .190), (.196, .250), (.236, .230), (.214, .140), (.140, .048)], [(0, -.006), (.080, .010), (.160, -.014), (.208, -.080), (.196, -.142), (.140, -.130), (.060, -.068)])


def angel_wings():
    """Wings of white paper feathers, cut with scissors: broad round ones in three layers."""
    m = Wear("wear_angel_wings", tris=1700, cell=.0095, worn=False, crease=.010, third=YELLOW)
    for s in (-1, 1):
        q = lambda x, y, z: np.array((x * s, y, .014 + x * .34 + z), F)
        # The arm of the wing, and the feathers that hang from it: long ones outside, short ones near the back.
        arm = [(.010, -.010), (.060, .062), (.128, .110), (.196, .118)]
        for row, (first, last, n, long, wide, paint) in enumerate(((.30, 1.0, 6, .185, .0310, "cloth"), (.16, .92, 5, .120, .0290, "trim"), (.06, .80, 4, .066, .0270, "cloth"))):
            for k in range(n):
                t = first + (last - first) * k / (n - 1)
                i = min(int(t * 3), 2)
                u = t * 3 - i
                x = arm[i][0] * (1 - u) + arm[i + 1][0] * u
                y = arm[i][1] * (1 - u) + arm[i + 1][1] * u
                a = np.radians(-88 + 66 * t)
                size = long * (.72 + .28 * t)
                way = np.array((np.cos(a), np.sin(a)), F)
                z = row * .0085
                m.rope([q(x, y, z), q(x + way[0] * size * .55, y + way[1] * size * .55, z), q(x + way[0] * size, y + way[1] * size, z)], [wide * .80, wide, wide * .62], paint, None, .002, per=3, flat=((-.32 * s, 0, .95), .30))
        m.rope([q(*a, .010) for a in arm], [.020, .026, .025, .017], "cloth", None, .006, per=4)
    _star_at(m, (0, .018, .034), (0, .05, 1), .032, "third", .5)
    return m


def shell():
    """The two shells of a ladybird, a little open."""
    m = Wear("wear_shell", tris=1300, cell=.0100, worn=False, crease=.010, dark=BLACK)
    m.ball((0, -.040, -.012), (.150, .172, .080), "cloth", None, .004)
    m.slab((0, -.04, -.10), (.5, .5, .16), None, None, .003, soft=.004, how="cut")
    m.roll((0, .120, .070), (0, -.230, .070), .0040, .0170, None, None, .004, how="cut")
    m.slab((0, -.055, .060), (.0085, .36, .060), "dark", None, 0, how="paint", soft=.002)
    for s in (-1, 1):
        for x, y, r in ((.062, .055, .029), (.100, -.030, .031), (.052, -.075, .027), (.088, -.140, .025)):
            z = -.012 + .080 * np.sqrt(max(0, 1 - (x / .150) ** 2 - ((y + .040) / .172) ** 2))
            out = np.array((x * s / .150 ** 2, (y + .040) / .172 ** 2, (z + .012) / .080 ** 2), F)
            m.ball((x * s, y, z), (r, .0040, r), "dark", None, .001, facing(out / np.linalg.norm(out)))
    m.ball((0, .122, .008), (.056, .040, .040), "dark", None, .004)
    return m


def _straps(m, paint="trim", wide=.0120):
    m.rows = m._even([(r[0], r[1] + .003, r[2] + .003, r[3]) for r in SHIRT])
    for s in (-1, 1):
        m.band([(.066 * s, .560, True), (.064 * s, .600, True), (.062 * s, .6200, None, .000), (.064 * s, .596, False), (.070 * s, .555, False), (.082 * s, .500, False), (.092 * s, .455, False), (.0995 * s, .430, False)], wide, .0050, paint, .0050)
    m.loose.append((lambda p: smooth(.075, .115, p[:, 2]), "chest"))


def cat_pack():
    """A bag with the face of a cat: it looks backwards, so nobody can sneak up."""
    m = Wear("wear_cat_pack", tris=1700, cell=.0098, dark=DARK, pink=PINK)
    m.ball((0, .478, .160), (.128, .116, .072), "cloth", None, .006)
    m.slab((0, .470, .118), (.190, .170, .060), "cloth", None, .02, soft=.03)
    for s in (-1, 1):
        m.roll((.072 * s, .552, .160), (.100 * s, .636, .158), .048, .008, "cloth", None, .012, flat=((0, 0, 1), .60))
        m.roll((.075 * s, .562, .188), (.096 * s, .618, .180), .024, .005, "pink", None, .002, flat=((0, 0, 1), .45))
        m.ball((.050 * s, .490, .2200), (.0160, .0205, .0100), "dark", None, .001)
        m.bead((.050 * s - .005, .498, .2305), (.0050, .0055, .0030), "trim", sides=6)
        m.ball((.021 * s, .452, .2260), (.0270, .0215, .0140), "trim", None, .004)
        for k in (0, 1):
            m.tube([(.052 * s, .458 - k * .013, .2230), (.092 * s, .462 - k * .022, .2100), (.124 * s, .462 - k * .030, .186)], .0024, "dark", sides=4, per=2)
    m.ball((0, .468, .2390), (.0125, .0095, .0085), "pink", None, .001)
    m.tube([(-.104, .520, .190), (-.060, .546, .212), (0, .556, .2190), (.060, .546, .212), (.104, .520, .190)], .0040, "dark", sides=5, per=3)
    _straps(m)
    return m


def frog_pack():
    """A frog that holds on to the shoulders."""
    m = Wear("wear_frog_pack", tris=2100, cell=.0098, dark=DARK, white=WHITE, pink=PINK)
    m.ball((0, .462, .162), (.118, .108, .082), "cloth", None, .006)
    m.ball((0, .440, .205), (.080, .070, .046), "trim", None, .003)
    for s in (-1, 1):
        m.ball((.062 * s, .566, .168), (.042, .042, .040), "cloth", None, .014)
        m.ball((.064 * s, .572, .192), (.028, .028, .022), "white", None, .002)
        m.ball((.064 * s, .572, .209), (.0145, .0165, .0085), "dark", None, .001)
        m.ball((.082 * s, .508, .214), (.0170, .0125, .0080), "pink", None, .002)
        # Its legs hang down, the feet have round toes.
        m.rope([(.092 * s, .408, .160), (.128 * s, .384, .196), (.112 * s, .350, .204)], [.034, .024, .018], "cloth", None, .010, per=4)
        for k in (-1, 0, 1):
            m.ball((.112 * s + .018 * k, .338, .214), .0115, "cloth", None, .005)
        # The hands over the shoulders.
        m.rope([(.088 * s, .540, .130), (.090 * s, .606, .088), (.082 * s, .628, .030), (.080 * s, .606, -.050)], [.022, .020, .018, .019], "cloth", None, .008, per=4)
        for k in (-1, 0, 1):
            m.ball((.080 * s + .014 * k, .588, -.068 - .003 * abs(k)), .0095, "cloth", None, .004)
    m.tube([(-.070, .520, .2220), (-.034, .504, .2420), (0, .500, .2470), (.034, .504, .2420), (.070, .520, .2220)], .0040, "dark", sides=5, per=3)
    m.loose.append((lambda p: np.ones(len(p), F), "chest"))
    return m


def honey_pack():
    """A pot of honey to take along: some of it runs over the edge, and a bee has found it."""
    m = Wear("wear_honey_pack", tris=1900, cell=.0098, honey=YELLOW, dark=BROWN, white=WHITE)
    m.round([(.372, .070, .070), (.384, .096, .096), (.440, .1160, .1160), (.500, .1120, .1120), (.540, .086, .086), (.552, .084, .084)], "cloth")
    for l in m.lumps[-1:]:
        base = l.far
        l.far = lambda p, base=base: base(p - np.array((0, 0, .172), F))
        l.low, l.high = l.low + (0, 0, .172), l.high + (0, 0, .172)
    m.ring((0, .556, .172), .0840, .0140, "trim", None, .003)
    m.ball((0, .560, .172), (.080, .020, .080), "honey", None, .004)
    for a, long in ((160, .050), (200, .074), (232, .038), (120, .062), (75, .040), (285, .044)):
        t = np.radians(a)
        p = lambda r, y: (np.sin(t) * r, y, .172 - np.cos(t) * r)
        m.rope([p(.078, .566), p(.101, .556), p(.106, .540), p(.114, .540 - long)], [.0140, .0150, .0130, .0170], "honey", None, .004, per=4)
    m.ball((0, .462, .286), (.046, .032, .008), "white", None, .001)
    m.tube([(-.026, .462, .2960), (-.010, .470, .2965), (.004, .456, .2965), (.026, .464, .2955)], .0032, "dark", sides=5, per=3)
    # The bee on the edge.
    m.ball((.062, .596, .218), (.0190, .0165, .0225), "honey", None, .002)
    m.ball((.062, .596, .222), (.024, .024, .0050), "dark", None, 0, how="paint")
    for s in (-1, 1):
        m.bead((.062 + .014 * s, .616, .216), (.0130, .0040, .0165), "white", None, (0, 0, 30 * s), 7)
    _straps(m, "dark")
    return m


def balloon(name="wear_balloon", star=False):
    """A balloon on a string, tied to the shoulder. Its knot is at (0, 0, 0)."""
    m = Wear(name, tris=700, cell=.0140, worn=False, crease=0, third=WHITE)
    m.tube([(0, 0, 0), (.022, .120, .014), (.010, .260, .030), (.030, .420, .030)], .0042, "trim", sides=5, per=5)
    c = np.array((.032, .600, .030), F)
    m.ball(c + (0, .012, 0), (.142, .150, .142), "cloth")
    m.roll(c + (0, -.060, 0), c + (0, -.166, 0), .100, .012, "cloth", None, .03)
    m.roll(c + (0, -.166, 0), c + (0, -.184, 0), .008, .018, "cloth", None, .003)
    m.bead(c + (.066, .080, -.094), (.026, .034, .010), "third", None, (-32, -34, -24), 8)
    m.ball((0, 0, 0), .0120, "trim", None, .003)
    if star:
        for z in (-1, 1):
            _star_at(m, c + (0, .010, .139 * z), (0, 0, z), .066, "trim", .24)
    return m


def teddy_pack():
    """A teddy bear that is carried on the back in a sling."""
    m = Wear("wear_teddy_pack", tris=2100, cell=.0098, dark=DARK, cream=("fff6d8", "e2d3a4"))
    m.ball((0, .445, .158), (.078, .084, .064), "cloth", None, .006)
    m.ball((0, .575, .162), (.076, .068, .062), "cloth", None, .008)
    m.ball((0, .558, .216), (.034, .026, .022), "cream", None, .004)
    m.ball((0, .570, .2360), (.0115, .0085, .0070), "dark", None, .001)
    for s in (-1, 1):
        m.ball((.058 * s, .632, .154), (.029, .029, .019), "cloth", None, .008)
        m.ball((.059 * s, .633, .170), (.017, .017, .009), "cream", None, .002)
        m.bead((.030 * s, .592, .2160), (.0085, .0095, .0060), "dark", sides=7)
        m.rope([(.060 * s, .492, .150), (.098 * s, .470, .176), (.104 * s, .440, .200)], [.028, .026, .025], "cloth", None, .010, per=4)
        m.rope([(.044 * s, .392, .166), (.066 * s, .374, .206), (.070 * s, .384, .240)], [.034, .031, .029], "cloth", None, .010, per=4)
        m.ball((.071 * s, .386, .262), (.018, .018, .008), "cream", None, .002)
        # The ribbon round its neck.
        m.ball((.021 * s, .512, .2190), (.0200, .0125, .0085), "trim", None, .002, (0, 0, 14 * s))
    m.ball((0, .512, .2230), (.0090, .0095, .0080), "trim", None, .001)
    m.round([(.398, .0925, .0785), (.436, .0945, .0805)], "trim", soft=.006, melt=.001)
    l = m.lumps[-1]
    base = l.far
    l.far = lambda p, base=base: base(p - np.array((0, 0, .154), F))
    l.low, l.high = l.low + (0, 0, .154), l.high + (0, 0, .154)
    _straps(m)
    return m


# ------------------------------------------------------------ tails of costumes: they grow from (0, 0, 0) backwards (+z)

def _tail(name, points, thick, tip=0, **paints):
    m = Wear(name, tris=520, cell=.0095, worn=False, crease=.010, **paints)
    m.rope(points, thick, "cloth", None, .006, per=6)
    if tip:
        at = np.array(points[-1], F)
        m.ball(at, (tip, tip, tip), "trim", None, 0, how="paint")
    return m


def tail_fox():
    m = _tail("wear_tail_fox", [(0, 0, -.010), (0, -.010, .060), (.014, .020, .130), (.020, .090, .180), (.008, .160, .190), (0, .215, .170)], [.026, .040, .060, .064, .044, .008], .0)
    m.ball((.004, .190, .180), (.060, .062, .060), "trim", None, 0, how="paint")
    return m


def tail_dino():
    m = _tail("wear_tail_dino", [(0, .012, -.020), (0, -.020, .060), (.010, -.050, .140), (.034, -.050, .215), (.066, -.020, .270)], [.076, .064, .046, .029, .008], third=YELLOW)
    for at, way, big in (((0, .046, .046), (0, .95, .30), .034), ((.006, .008, .118), (0, .92, .38), .031), ((.024, -.014, .186), (0, .97, .20), .025)):
        at, way = np.array(at, F), np.array(way, F)
        m.roll(at, at + way * big * 1.25, big * .8, .004, "third", None, .003, flat=((1, 0, 0), .42))
    return m


def tail_puff():
    m = Wear("wear_tail_puff", tris=420, cell=.0090, worn=False, crease=.009)
    m.ball((0, .006, .024), .042, "trim")
    for i in range(16):
        a, up = i * 2.4, 1 - 2 * (i + .5) / 16
        r = np.sqrt(1 - up * up)
        m.ball(np.array((np.cos(a) * r, up, np.sin(a) * r)) * .034 + (0, .006, .024), .0205, "trim", melt=.006)
    return m


def tail_lion():
    m = _tail("wear_tail_lion", [(0, 0, -.010), (0, -.030, .060), (.010, -.030, .130), (.020, .030, .180), (.010, .090, .186)], [.018, .0155, .0140, .0140, .0140])
    for i, (x, y, z) in enumerate(((0, 0, 0), (.012, .022, .006), (-.012, .020, -.004), (.004, .042, .002), (0, .016, .016))):
        m.ball((.010 + x, .096 + y, .186 + z), (.024, .030, .024), "trim", None, .008)
    return m


# ------------------------------------------------------------ hands

def long_gloves():
    """Silk gloves over the elbow."""
    m = Wear("wear_long_gloves", tris=1300, cell=.0066)

    def fore(a, s):
        a.ball((-.001 * s, -.124, .000), (.0230, .0320, .0310), "cloth", melt=.016)
        for z, low, thick in ((-.0205, .036, .0112), (-.0068, .042, .0118), (.0068, .040, .0116), (.0195, .032, .0106)):
            a.rope([(.001 * s, -.136, z * .92), (-.004 * s, -.151, z), (-.0125 * s, -.129 - low, z * .95)], [.0120, thick, thick * .88], "cloth", melt=.0035)
        a.rope([(-.004 * s, -.112, -.018), (-.010 * s, -.127, -.0345), (-.014 * s, -.144, -.0380)], [.0132, .0126, .0108], "cloth", melt=.008)
        m.round([(-.100, .0275, .0285), (-.060, .0325, .0335), (-.014, .0375, .0385)], "cloth", a, melt=.008)
        m.round([(-.022, .0395, .0405), (-.006, .0405, .0415)], "trim", a, soft=.004, melt=.002)
        a.bead((.0385 * s, -.030, 0), (.005, .0075, .0075), "trim", sides=7)
    m.limbs("fore", fore)
    return m


def paws():
    """Big soft paws with pink pads."""
    m = Wear("wear_paws", tris=1100, cell=.0076)

    def fore(a, s):
        m.round([(-.110, .0350, .0370), (-.094, .0380, .0400), (-.074, .0370, .0390)], "cloth", a, soft=.006, melt=.006)
        a.ball((-.002 * s, -.140, 0), (.0350, .0420, .0440), "cloth", melt=.012)
        for z, y in ((-.0290, -.170), (-.0100, -.180), (.0110, -.180), (.0300, -.170)):
            a.ball((-.004 * s, y, z), (.0190, .0190, .0145), "cloth", melt=.004)
            a.bead((-.0205 * s, y - .002, z), (.0055, .0090, .0078), "trim", sides=7)
        a.ball((-.0330 * s, -.146, 0), (.0070, .0165, .0200), "trim", melt=.002)
        a.rope([(-.004 * s, -.118, -.030), (-.008 * s, -.136, -.0480)], [.0170, .0155], "cloth", melt=.006)
        m.round([(-.060, .06, .06), (-.0765, .06, .06)], "inside", a, soft=.001, melt=0, how="paint")
    m.limbs("fore", fore)
    return m


def gauntlets():
    """A knight's gloves: broad stiff cuffs and plates over the hand."""
    m = Wear("wear_gauntlets", tris=1200, cell=.0070, third=YELLOW)

    def fore(a, s):
        cuff = [(-.104, .0320, .0340), (-.080, .0390, .0410), (-.046, .0520, .0540)]
        m.round(cuff, "cloth", a, melt=.004)
        m.round([(-.058, .0530, .0550), (-.044, .0560, .0580)], "third", a, soft=.004, melt=.001)
        m.round([(-.054, .0440, .0460), (-.02, .0440, .0460)], None, a, soft=.002, melt=.002, how="cut")
        m.round([(-.058, .0465, .0485), (-.02, .0465, .0485)], "inside", a, soft=.001, melt=0, how="paint")
        a.ball((-.002 * s, -.130, 0), (.0280, .0350, .0365), "trim", melt=.010)
        for z in (-.0230, -.0075, .0080, .0235):
            a.rope([(0, -.146, z * .92), (-.006 * s, -.164, z), (-.014 * s, -.172, z * .95)], [.0135, .0125, .0110], "trim", melt=.0035)
        a.rope([(-.004 * s, -.112, -.022), (-.010 * s, -.130, -.0400), (-.014 * s, -.148, -.0420)], [.0145, .0140, .0120], "trim", melt=.007)
        for k in range(3):
            a.ball((.0170 * s, -.112 - k * .015, 0), (.0155, .0095, .0330 - k * .002), "cloth", melt=.001)
    m.limbs("fore", fore)
    return m


# ------------------------------------------------------------ shoes

def _foot(a, wide=1.0, high=1.0, paint="cloth"):
    """The soft body of a shoe."""
    a.ball((0, -.0220, -.034), (.0360 * wide, .0265 * high, .0470), paint, melt=.012)
    a.ball((0, -.0160, .010), (.0335 * wide, .0320 * high, .0345), paint, melt=.018)


def _open_top(m, a, top, wide, deep, back=.002):
    """The dark opening of a boot at the height `top` of the shin a."""
    m.round([(top - .006, wide, deep, back), (top + .03, wide, deep, back)], None, a, soft=.003, melt=.002, how="cut")
    m.round([(top - .012, wide + .001, deep + .001, back), (top - .001, wide + .001, deep + .001, back)], "inside", a, soft=.001, melt=0, how="paint")


def cowboy_boots():
    """High boots with a heel, pointed toes, and a pattern sewn on the shaft."""
    m = Wear("wear_cowboy_boots", tris=1900, cell=.0074, sole=BROWN, third=YELLOW)

    def shin(a, s):
        m.round([(-.130, .0385, .0415, .002), (-.095, .0400, .0430, .002), (-.050, .0465, .0490, .002), (-.014, .0500, .0525, .002)], "cloth", a, soft=.004, melt=.016)
        # Higher in front and behind than at the sides.
        for d in (-1, 1):
            a.ball((.052 * d, -.004, .002), (.026, .022, .030), None, melt=.006, how="cut")
        _open_top(m, a, -.012, .0430, .0455)
        for d in (-1, 1):
            a.tube([(.0415 * d, -.110, -.010), (.0440 * d, -.080, -.024), (.0480 * d, -.055, .002), (.0440 * d, -.080, .028), (.0415 * d, -.110, .014)], .0032, "trim", sides=5, per=3)
            a.rope([(.0500 * d, -.030, .002), (.0535 * d, -.012, .002)], [.0085, .0085], "trim", melt=.002, flat=((1, 0, 0), .5))
        _star_at(m, a.p((0, -.056, -.0500)), tuple(a.turn @ np.array((0, .1, -1), F)), .0190, "third", .4)

    def foot(a, s):
        _sole(a, s, "sole", 1.12, .012, 1.22, y=-.0385)
        a.slab((0, -.0445, .018), (.048, .014, .036), "sole", melt=.002, soft=.005)
        _foot(a, 1.03)
        a.ball((0, -.0250, -.076), (.0225, .0170, .0250), "cloth", melt=.014)
        a.ball((0, -.0270, -.084), (.0190, .0140, .0190), "trim", melt=.004)
    m.limbs("shin", shin)
    m.feet(foot)
    return m


def high_tops():
    """High sneakers: a round patch at the ankle, fat laces, a striped sole."""
    m = Wear("wear_high_tops", tris=1900, cell=.0068, sole=WHITE, third=YELLOW)

    def shin(a, s):
        m.round([(-.130, .0375, .0400, .003), (-.104, .0370, .0390, .003), (-.086, .0390, .0410, .003)], "cloth", a, soft=.005, melt=.016)
        m.round([(-.094, .0400, .0420, .003), (-.082, .0405, .0425, .003)], "trim", a, soft=.005, melt=.001)
        _open_top(m, a, -.082, .0345, .0365, .003)

    def foot(a, s):
        _sole(a, s, "sole", 1.22, .021, 1.14, y=-.0405)
        a.model.tube([a.p((np.sin(t) * .0395 - .002 * s, -.0400, -.022 - np.cos(t) * (.0660 if np.cos(t) > 0 else .0610))) for t in np.linspace(0, 2 * np.pi, 17)], .0030, "trim", None, 5, 1)
        _foot(a, 1.0, 1.04)
        a.ball((0, -.0310, -.070), (.0325, .0190, .0225), "sole", melt=.003)
        for k in range(4):
            z, y = -.054 + k * .0125, .0080 + k * .0125 - (.004 if k == 3 else 0)
            a.ribbon([(-.0205, y - .0120, z + .003), (-.012, y - .0010, z - .001), (0, y + .0025, z - .002), (.012, y - .0010, z - .001), (.0205, y - .0120, z + .003)],
                     [(-.8, .5, -.2), (-.4, .7, -.6), (0, .7, -.7), (.4, .7, -.6), (.8, .5, -.2)], .0042, .0032, "sole", 2)
        a.ball((.0335 * s, .0120, .004), (.0060, .0145, .0145), "sole", melt=.001)
        _star_at(a.model, a.p((.0385 * s, .0120, .004)), tuple(a.turn @ np.array((s, 0, 0), F)), .0125, "third", .4)
    m.limbs("shin", shin)
    m.feet(foot)
    return m


def roller_skates():
    """Boots on four wheels."""
    m = Wear("wear_roller_skates", tris=2100, cell=.0070, sole=WHITE, third=YELLOW, metal=("a9aebc", "7c8195"))

    def shin(a, s):
        m.round([(-.130, .0385, .0410, .002), (-.095, .0400, .0420, .002), (-.066, .0430, .0450, .002)], "cloth", a, soft=.005, melt=.016)
        m.round([(-.076, .0445, .0465, .002), (-.062, .0450, .0470, .002)], "trim", a, soft=.005, melt=.001)
        _open_top(m, a, -.062, .0380, .0400)

    def foot(a, s):
        _sole(a, s, "sole", 1.16, .012, 1.16, y=-.0300)
        a.ball((0, -.0100, -.034), (.0370, .0240, .0470), "cloth", melt=.012)
        a.ball((0, -.0060, .008), (.0340, .0300, .0345), "cloth", melt=.018)
        for z in (-.056, .018):
            a.slab((0, -.0380, z), (.026, .012, .022), "metal", melt=.001, soft=.003)
            for x in (-1, 1):
                a.drum((.0165 * x, -.0430, z), (.0360 * x, -.0430, z), .0165, .0165, "third", melt=.001, soft=.004)
                a.bead((.0365 * x, -.0430, z), (.0035, .0070, .0070), "metal", sides=7)
        a.ball((0, -.0350, -.092), (.0120, .0110, .0100), "trim", melt=.002)
        for k in range(3):
            z, y = -.050 + k * .0135, .0125 + k * .0110
            a.ribbon([(-.0205, y - .0120, z + .003), (0, y + .0025, z - .002), (.0205, y - .0120, z + .003)], [(-.7, .6, -.2), (0, .8, -.6), (.7, .6, -.2)], .0042, .0032, "sole", 2)
        # A bolt of colour on the side.
        a.ribbon([(.0360 * s, -.018, .016), (.0375 * s, -.004, -.008), (.0365 * s, -.020, -.030)], [(s, .1, 0)] * 3, .0065, .0030, "trim", 2)
    m.limbs("shin", shin)
    m.feet(foot)
    return m


def bunny_slippers():
    """Slippers with ears, eyes and a nose. They always look where one is going."""
    m = Wear("wear_bunny_slippers", tris=1700, cell=.0074, dark=DARK, white=WHITE)

    def foot(a, s):
        _sole(a, s, "white", 1.26, .014, 1.16, y=-.0440)
        a.ball((0, -.0190, -.044), (.0430, .0310, .0460), "cloth", melt=.012)
        a.ball((0, -.0230, .012), (.0375, .0270, .0340), "cloth", melt=.016)
        a.ball((0, .0080, .004), (.0270, .0280, .0300), None, melt=.004, how="cut")
        a.ring((0, -.0010, .004), .0300, .0095, "white", melt=.004)
        for x in (-1, 1):
            a.rope([(.0160 * x, .006, -.038), (.0235 * x, .036, -.026), (.0330 * x, .054, -.004), (.0390 * x, .052, .020)], [.0110, .0150, .0140, .0050], "cloth", melt=.004, flat=((0, .5, -.8), .55))
            a.rope([(.0190 * x, .020, -.0380), (.0245 * x, .038, -.0320), (.0320 * x, .054, -.013)], [.0040, .0070, .0050], "trim", melt=.001, flat=((0, .5, -.8), .45))
            a.bead((.0165 * x, -.0050, -.0820), (.0052, .0066, .0045), "dark", sides=7)
        a.bead((0, -.0145, -.0910), (.0058, .0044, .0042), "trim", sides=7)
        a.ball((0, -.0240, .0480), .0150, "white", melt=.003)
    m.feet(foot)
    return m


def football_boots():
    """Low, light, with studs and one swift stripe."""
    m = Wear("wear_football_boots", tris=1300, cell=.0066, third=WHITE)

    def foot(a, s):
        _sole(a, s, "trim", 1.08, .009, 1.12, y=-.0400)
        for x, z in ((-.018, -.066), (.018, -.066), (-.022, -.040), (.022, -.040), (-.014, .024), (.014, .024)):
            a.bead((x, -.0465, z), (.0060, .0052, .0060), "trim", sides=6)
        _foot(a, .96, .92)
        a.ring((0, .0080, .008), .0275, .0070, "trim", melt=.005, turn=(10, 0, 0))
        for d in (-1, 1):
            a.ribbon([(.0290 * d, -.030, .014), (.0345 * d, -.016, -.006), (.0335 * d, -.022, -.034), (.0260 * d, -.018, -.058)], [(d, .1, 0), (d, .2, 0), (d, .3, 0), (d * .8, .5, -.2)], [.0030, .0070, .0055, .0030], .0028, "third", 3)
        for k in range(3):
            z, y = -.050 + k * .0125, -.0010 + k * .0085
            a.ribbon([(-.0165, y - .0040, z + .002), (0, y + .0050, z - .001), (.0165, y - .0040, z + .002)], [(-.6, .7, -.2), (0, .9, -.4), (.6, .7, -.2)], .0036, .0028, "third", 2)
    m.feet(foot)
    return m


def pirate_boots():
    """Wide boots with the top turned down, and a buckle."""
    m = Wear("wear_pirate_boots", tris=1700, cell=.0076, sole=BROWN, third=YELLOW)

    def shin(a, s):
        m.round([(-.130, .0390, .0420, .002), (-.095, .0410, .0435, .002), (-.040, .0490, .0510, .002), (-.012, .0530, .0550, .002)], "cloth", a, soft=.004, melt=.016)
        m.round([(-.054, .0640, .0665, .002), (-.034, .0625, .0650, .002), (-.008, .0565, .0585, .002)], "trim", a, (7, .0025, -.01, -.05), soft=.006, melt=.002)
        _open_top(m, a, -.008, .0460, .0480)

    def foot(a, s):
        _sole(a, s, "sole", 1.20, .014, 1.16, y=-.0415)
        a.slab((0, -.0440, .020), (.052, .012, .036), "sole", melt=.002, soft=.004)
        _foot(a, 1.07, 1.05)
        a.ribbon([(-.0370, -.024, -.014), (-.0290, .0060, -.0260), (0, .0205, -.0330), (.0290, .0060, -.0260), (.0370, -.024, -.014)], [(-1, .1, 0), (-.8, .6, -.2), (0, .85, -.5), (.8, .6, -.2), (1, .1, 0)], .0095, .0034, "trim")
        a.slab((0, .0205, -.0380), (.026, .008, .024), "third", melt=.001, turn=(-32, 0, 0), soft=.003)
        a.slab((0, .0235, -.0400), (.013, .007, .012), "trim", melt=.001, turn=(-32, 0, 0), soft=.002)
    m.limbs("shin", shin)
    m.feet(foot)
    return m


def moon_boots():
    """As fat as pillows: for the first step on a new planet."""
    m = Wear("wear_moon_boots", tris=1700, cell=.0082, sole=("8f98a8", "646c80"), third=WHITE)

    def shin(a, s):
        rows = []
        for top, low, r in ((-.024, -.062, .0590), (-.062, -.100, .0580), (-.100, -.134, .0520)):
            rows += [(top - .002, r - .010, r - .008, .002), (top - (top - low) * .5, r, r + .002, .002), (low + .002, r - .010, r - .008, .002)]
        m.round(rows, "cloth", a, soft=.004, melt=.014)
        m.round([(-.036, .0560, .0580, .002), (-.018, .0565, .0585, .002)], "trim", a, soft=.006, melt=.002)
        _open_top(m, a, -.018, .0480, .0500)

    def foot(a, s):
        _sole(a, s, "sole", 1.42, .022, 1.24, y=-.0395)
        a.ball((0, -.0130, -.034), (.0450, .0310, .0520), "cloth", melt=.012)
        a.ball((0, -.0070, .010), (.0430, .0370, .0420), "cloth", melt=.018)
        a.ribbon([(-.0445, -.022, -.020), (-.0330, .0130, -.0260), (0, .0235, -.0300), (.0330, .0130, -.0260), (.0445, -.022, -.020)], [(-1, .1, 0), (-.8, .6, -.1), (0, .95, -.3), (.8, .6, -.1), (1, .1, 0)], .0110, .0036, "third")
        a.ball((0, .0240, -.0320), (.0120, .0070, .0120), "trim", melt=.001, turn=(-18, 0, 0))
    m.limbs("shin", shin)
    m.feet(foot)
    return m


def elf_shoes():
    """Shoes whose toes curl up, each with a bell."""
    m = Wear("wear_elf_shoes", tris=1200, cell=.0072, third=YELLOW)

    def foot(a, s):
        _sole(a, s, "cloth", 1.06, .012, 1.04, y=-.0440)
        _foot(a, .98, .95)
        a.rope([(0, -.0300, -.070), (0, -.0260, -.104), (0, -.0060, -.122), (0, .0140, -.112)], [.0235, .0165, .0120, .0085], "cloth", melt=.010, per=5)
        a.ball((0, .0190, -.106), .0125, "third", melt=.002)
        # A collar with points round the ankle.
        for k in range(7):
            t = k / 7 * 2 * np.pi
            p = lambda r, y: (np.sin(t) * r, y, .006 - np.cos(t) * r)
            a.rope([p(.0290, .0160), p(.0400, .0100), p(.0480, -.0060)], [.0130, .0125, .0030], "trim", melt=.003, per=3, flat=((np.sin(t) * .5, .85, -np.cos(t) * .5), .45))
        a.ring((0, .0170, .006), .0290, .0075, "trim", melt=.003)
    m.feet(foot)
    return m


def paw_shoes():
    """The feet of an animal costume: round toes and claws of felt."""
    m = Wear("wear_paw_shoes", tris=1200, cell=.0078)

    def foot(a, s):
        a.ball((0, -.0220, -.032), (.0470, .0270, .0520), "cloth", melt=.012)
        a.ball((0, -.0140, .010), (.0420, .0350, .0390), "cloth", melt=.018)
        a.ball((0, -.052, -.02), (.07, .0070, .09), None, melt=.004, how="cut")
        for x, z in ((-.0290, -.070), (0, -.082), (.0290, -.070)):
            a.ball((x, -.0290, z), (.0200, .0200, .0190), "cloth", melt=.005)
            a.ball((x * 1.04, -.0330, z - .0170), (.0075, .0070, .0080), "trim", melt=.001)
    m.feet(foot)

    def shin(a, s):
        m.round([(-.130, .0440, .0465, .002), (-.104, .0450, .0470, .002), (-.090, .0470, .0490, .002)], "cloth", a, soft=.006, melt=.014)
        _open_top(m, a, -.088, .0400, .0420)
    m.limbs("shin", shin)
    return m


def dance_shoes():
    """Shining shoes with a small heel, a strap and a rose."""
    m = Wear("wear_dance_shoes", tris=1200, cell=.0066, third=YELLOW)

    def foot(a, s):
        _sole(a, s, "trim", .98, .008, 1.08, y=-.0375)
        a.roll((0, -.0360, .020), (0, -.0460, .022), .0170, .0140, "trim", melt=.003)
        a.ball((0, -.0220, -.044), (.0320, .0200, .0400), "cloth", melt=.010)
        a.ball((0, -.0170, .012), (.0295, .0250, .0300), "cloth", melt=.016)
        a.ball((0, .0080, -.010), (.0235, .0290, .0340), None, melt=.003, how="cut")
        a.ribbon([(-.0300, -.022, -.004), (-.0280, .0020, -.0040), (0, .0195, -.0060), (.0280, .0020, -.0040), (.0300, -.022, -.004)], [(-1, .1, 0), (-.8, .6, 0), (0, 1, -.1), (.8, .6, 0), (1, .1, 0)], .0062, .0032, "cloth")
        a.bead((.0300 * s, -.0010, -.005), (.0055, .0065, .0065), "third", sides=7)
        for k in range(5):
            b = k / 5 * 2 * np.pi
            a.bead((np.cos(b) * .0095, -.0020 + np.sin(b) * .0035, -.0620 - np.sin(b) * .0085), (.0078, .0050, .0072), "trim", (-25, 0, 0), sides=6)
        a.bead((0, .0020, -.0625), (.0056, .0045, .0052), "third", (-25, 0, 0), sides=6)
    m.feet(foot)
    return m


def hiking_boots():
    """For the mountains: a thick sole, red laces and a cuff to keep the snow out."""
    m = Wear("wear_hiking_boots", tris=1900, cell=.0070, sole=BLACK, third=RED)

    def shin(a, s):
        m.round([(-.130, .0390, .0415, .002), (-.104, .0390, .0410, .003), (-.084, .0410, .0430, .003)], "cloth", a, soft=.005, melt=.016)
        m.round([(-.096, .0430, .0450, .003), (-.078, .0445, .0465, .003)], "trim", a, soft=.007, melt=.002)
        _open_top(m, a, -.078, .0365, .0385, .003)

    def foot(a, s):
        _sole(a, s, "sole", 1.28, .018, 1.17, y=-.0410)
        for z in (-.076, -.052, -.028, .010, .034):
            for x in (-1, 1):
                a.slab((.0375 * x * (.86 if z < -.07 or z > .03 else 1), -.0440, z), (.012, .013, .014), "sole", melt=.002, soft=.003)
        _foot(a, 1.05, 1.06)
        a.ball((0, -.0290, -.068), (.0350, .0200, .0245), "trim", melt=.003)
        for k in range(4):
            z, y = -.052 + k * .0125, .0085 + k * .0125 - (.004 if k == 3 else 0)
            a.ribbon([(-.0220, y - .0130, z + .003), (0, y + .0030, z - .002), (.0220, y - .0130, z + .003)], [(-.7, .6, -.2), (0, .7, -.7), (.7, .6, -.2)], .0038, .0032, "third", 2)
    m.limbs("shin", shin)
    m.feet(foot)
    return m


def flippers():
    """A frog's feet, for the lake."""
    m = Wear("wear_flippers", tris=1000, cell=.0076)

    def foot(a, s):
        def far(p):
            q = (p - a.at) @ a.turn
            t = np.clip((-q[:, 2] - .010) / .150, 0, 1)
            half = .0300 + .0440 * t + .0060 * np.cos(q[:, 0] * 70) * t
            y = -.0400 + .010 * t - .0040 * np.abs(np.cos(q[:, 0] * 62)) * t
            out = np.maximum(np.abs(q[:, 0]) - half, np.maximum(-q[:, 2] - .160 - .012 * np.cos(q[:, 0] * 62), q[:, 2] - .035))
            side = np.abs(q[:, 1] - y) - .0060
            return (np.sqrt(np.maximum(side, 0) ** 2 + np.maximum(out, 0) ** 2) + np.minimum(np.maximum(side, out), 0) - .003).astype(F)
        corners = np.array([(x, h, z) for x in (-.09, .09) for h in (-.06, .0) for z in (-.19, .05)], F) @ a.turn.T + a.at
        m.shape(far, corners.min(axis=0), corners.max(axis=0), "cloth", None, .004)
        a.ball((0, -.0230, -.030), (.0365, .0250, .0430), "cloth", melt=.010)
        a.ball((0, .0050, .004), (.0260, .0300, .0330), None, melt=.004, how="cut")
        a.ribbon([(-.0330, -.026, -.006), (-.0330, -.014, .018), (0, -.010, .0420), (.0330, -.014, .018), (.0330, -.026, -.006)], [(-1, 0, -.2), (-.9, 0, .4), (0, 0, 1), (.9, 0, .4), (1, 0, -.2)], .0085, .0036, "trim")
        for x in (-1, 0, 1):
            a.tube([(.012 * x, -.026, -.070), (.036 * x, -.0245, -.158)], .0045, "trim", sides=5, per=1)
    m.feet(foot)
    return m


# ------------------------------------------------------------ charms

def _shell_charm(m):
    for k in range(-3, 4):
        a = np.radians(24 * k)
        m.rope([CHARM + (0, -.036, 0), CHARM + (np.sin(a) * .040, -.036 + np.cos(a) * .070, -.003)], [.0060, .0125], "cloth" if k % 2 else "trim", None, .002, flat=((0, 0, 1), .7))
    m.ball(CHARM + (0, -.038, 0), (.0190, .0100, .0090), "cloth", None, .004)


def _medal(m):
    for s in (-1, 1):
        m.ribbon([(.0230 * s, .012, .002), (.0120 * s, -.026, 0)], [(0, 0, -1), (0, 0, -1)], .0130, .0030, "trim", 1)
    c = CHARM + (0, -.016, 0)
    m.drum(c + (0, 0, .0075), c + (0, 0, -.0075), .0400, .0400, "gold", None, .002, .004)
    m.ring(c + (0, 0, -.0070), .0350, .0045, "gold", None, .001, (90, 0, 0))
    _star_at(m, c + (0, 0, -.0085), (0, 0, -1), .0230, "cloth", .45)


def _bun(m):
    """A cinnamon bun, the best jewel of all."""
    line = []
    for t in np.linspace(0, 1, 26):
        a = t * 2.4 * 2 * np.pi
        r = .036 * (1 - t) + .004
        line.append(CHARM + np.array((np.cos(a) * r, np.sin(a) * r, -.008 * t), F))
    m.rope(line, .0118, "cloth", None, .002, per=2)
    for x, y in ((.024, .020), (-.022, .022), (.006, -.028), (-.030, -.010), (.030, -.014), (.002, .010)):
        m.bead(CHARM + (x, y, -.0140), (.0050, .0040, .0035), "trim", sides=5)


def _key(m):
    m.ring(CHARM + (0, .012, 0), .0200, .0075, "cloth", None, .002, (90, 0, 0))
    m.roll(CHARM + (0, -.006, 0), CHARM + (0, -.066, 0), .0070, .0070, "cloth", None, .003)
    for y in (-.044, -.062):
        m.slab(CHARM + (.0130, y, 0), (.022, .0105, .011), "cloth", None, .002, soft=.003)
    m.bead(CHARM + (0, .012, 0), (.0100, .0100, .0060), "trim", sides=8)


MODELS = {
    "wear_pirate_hat": pirate_hat, "wear_cowboy_hat": cowboy_hat, "wear_wizard_hat": wizard_hat, "wear_chef_hat": chef_hat,
    "wear_space_helmet": space_helmet, "wear_knight_helmet": knight_helmet, "wear_plume": plume, "wear_tiara": tiara, "wear_side_bow": side_bow, "wear_dot_bow": lambda: side_bow("wear_dot_bow", True), "wear_striped_bow": lambda: side_bow("wear_striped_bow", stripes=True),
    "wear_boppers": lambda: _boppers("wear_boppers", "ball"), "wear_star_boppers": lambda: _boppers("wear_star_boppers", "star"),
    "wear_heart_boppers": lambda: _boppers("wear_heart_boppers", "heart"), "wear_unicorn_band": unicorn_band, "wear_aviator_cap": aviator_cap,
    "wear_headphones": headphones, "wear_earmuffs": lambda: headphones("wear_earmuffs", True), "wear_sailor_hat": sailor_hat,
    "wear_cap_back": cap_back, "wear_flat_cap": flat_cap, "wear_party_hat": party_hat, "wear_mushroom_hat": mushroom_hat, "wear_berry_hat": berry_hat,
    "wear_rain_hat": rain_hat, "wear_cone_hat": cone_hat, "wear_veil": veil, "wear_swim_cap": swim_cap,
    "wear_hood_bear": bear_hood, "wear_hood_fox": fox_hood, "wear_hood_frog": frog_hood, "wear_hood_rabbit": rabbit_hood,
    "wear_hood_penguin": penguin_hood, "wear_hood_dino": dino_hood, "wear_hood_lion": lion_hood,
    "wear_heart_glasses": heart_glasses, "wear_flower_glasses": flower_glasses, "wear_swim_goggles": swim_goggles, "wear_hero_mask": hero_mask, "wear_funny_glasses": funny_glasses,
    "wear_bandana": bandana, "wear_bow_tie": bow_tie, "wear_garland": flower_garland, "wear_bell_collar": bell_collar,
    "wear_cape_collar": cape_collar, "wear_cape": cape, "wear_star_cape": lambda: cape("wear_star_cape", tris=1500, stars=True, third=YELLOW), "wear_bee_wings": bee_wings, "wear_fairy_wings": fairy_wings, "wear_angel_wings": angel_wings, "wear_shell": shell,
    "wear_cat_pack": cat_pack, "wear_frog_pack": frog_pack, "wear_honey_pack": honey_pack, "wear_balloon": balloon, "wear_star_balloon": lambda: balloon("wear_star_balloon", True), "wear_teddy_pack": teddy_pack,
    "wear_tail_fox": tail_fox, "wear_tail_dino": tail_dino, "wear_tail_puff": tail_puff, "wear_tail_lion": tail_lion,
    "wear_long_gloves": long_gloves, "wear_paws": paws, "wear_gauntlets": gauntlets,
    "wear_cowboy_boots": cowboy_boots, "wear_high_tops": high_tops, "wear_roller_skates": roller_skates, "wear_bunny_slippers": bunny_slippers,
    "wear_football_boots": football_boots, "wear_pirate_boots": pirate_boots, "wear_moon_boots": moon_boots, "wear_elf_shoes": elf_shoes,
    "wear_paw_shoes": paw_shoes, "wear_dance_shoes": dance_shoes, "wear_hiking_boots": hiking_boots, "wear_flippers": flippers,
    "wear_charm_shell": lambda: _charm("shell", _shell_charm), "wear_charm_medal": lambda: _charm("medal", _medal),
    "wear_charm_bun": lambda: _charm("bun", _bun), "wear_charm_key": lambda: _charm("key", _key),
}
