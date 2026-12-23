"""The ship of Kapteeni Kajuutta, that lies in the grass between the playground and the pond
(scripts/treasure/ship.gd). Its bow is toward -z, y = 0 is the ground, the deck is 1.2 m up.
The mast is a model of its own: its zero is on the deck; the floor of the crow's nest is 3.6 m up."""
import math

import numpy as np

from clay import Model

DECK = 1.2
BOW, STERN = 4.2, 3.9
HULL = ("a8593f", "74392c")
HULL2 = ("c47a4c", "8b5134")
PLANK = ("d8a86c", "a87843")
CREAM = ("f8f1cb", "d3c290")
DARK = ("5a3a2c", "43291f")
GOLD = ("f2c94c", "bd8a2a")
RED = ("da2c38", "a31f33")
TURF = ("3d8b68", "226f54")
GLOW = ("ffe08a", "f0b850")
BLUE = ("6f93b0", "4a6c88")


def beam(z):
    """Half as wide as the ship is there."""
    bow = 1.5 * np.power(np.clip(1 - np.power(np.clip(-z / BOW, 0, 1), 2.3), 0, 1), .85)
    stern = 1.5 * (1 - .22 * np.power(np.clip(z / STERN, 0, 1), 2.4))
    return np.where(z < 0, bow, stern)


def flare(y):
    return .60 + .40 * np.sqrt(np.clip((y + .4) / 1.9, 0, 1.4))


def edge(z):
    """How high the side is."""
    return 1.62 + .62 * np.clip(-z / BOW, 0, 1) ** 2 + .10 * np.clip(z / STERN, 0, 1)


def side(z, y, out=0.0):
    return float(beam(np.array(z)) * flare(np.array(y))) + out


def hull():
    m = Model("treasure_ship", cell=0.052, tris=5200, paints={"hull": HULL, "wale": DARK, "band": CREAM, "deck": PLANK, "gold": GOLD, "deck2": ("c08c55", "93683a"), "glow": GLOW, "green": TURF})

    def body(p):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        return np.maximum.reduce([(x - beam(z) * flare(y)) * .85, (y - edge(z)) * .9, -.45 - y, z - STERN])
    m.shape(body, (-1.9, -.45, -4.3), (1.9, 2.5, 4.0), "hull")

    def cabin(p):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        top = 2.42 + .10 * (z - 2.6) - .07 * x * x
        return np.maximum.reduce([(x - beam(z) * (flare(y) - .03 * np.clip(y - 1.6, 0, 2))) * .85, y - top, .2 - y, 2.55 - z, z - STERN])
    m.shape(cabin, (-1.9, .2, 2.5), (1.9, 2.7, 4.0), "hull", melt=.03)

    def well(p):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        return np.maximum.reduce([(x - (beam(z) * flare(y) - .13)) * .85, DECK - y, z - 2.55, -3.62 - z])
    m.shape(well, (-1.9, DECK, -3.7), (1.9, 3.0, 2.56), how="cut", melt=.01)
    # The planks of the deck, one light and one a little darker.
    for k in range(9):
        x = (k - 4) * .30

        def plank_(p, x=x):
            return np.maximum.reduce([np.abs(p[:, 0] - x) - .152, np.abs(p[:, 1] - DECK) - .06, p[:, 2] - 2.56, -3.75 - p[:, 2]])
        m.shape(plank_, (x - .2, DECK - .1, -3.8), (x + .2, DECK + .1, 2.6), "deck" if k % 2 else "deck2", how="paint")
    # A light band under the edge, and the strakes that go round it.
    m.shape(lambda p: np.maximum(np.abs(p[:, 1] - edge(p[:, 2]) + .33) - .075, 0) - .001 + np.where(np.abs(p[:, 0]) > beam(p[:, 2]) * flare(p[:, 1]) - .10, 0, 1), (-1.9, .9, -4.3), (1.9, 2.1, 4.0), "band", how="paint")

    def strake(s, down, thick, paint, a=-4.1, b=STERN - .02):
        pts = []
        for k in range(15):
            z = a + (b - a) * k / 14
            y = float(edge(np.array(z))) - down
            pts.append((s * side(z, y, .012), y, z))
        m.rope(pts, thick, paint, melt=.02, per=2)
    m.both(lambda s: strake(s, 0.0, .068, "gold"))
    m.both(lambda s: strake(s, .47, .045, "wale"))
    m.both(lambda s: strake(s, .86, .040, "wale"))
    m.both(lambda s: strake(s, 1.24, .040, "wale"))
    # The stem, the bowsprit and the cat under it that looks ahead.
    m.rope([(0, -.3, -3.7), (0, .7, -4.08), (0, 1.7, -4.28), (0, 2.36, -4.36)], [.12, .11, .11, .10], "wale", melt=.05)
    m.rope([(0, 2.05, -3.7), (0, 2.42, -4.6), (0, 2.82, -5.5)], [.10, .085, .055], "wale", melt=.05)
    m.ball((0, 2.83, -5.53), .085, "gold", melt=.01)
    m.rope([(0, 1.25, -4.30), (0, 1.62, -4.52), (0, 1.92, -4.70)], [.10, .17, .13], "gold", melt=.05)
    m.ball((0, 2.08, -4.78), (.20, .175, .18), "gold", melt=.05)
    m.both(lambda s: m.roll((.11 * s, 2.17, -4.75), (.17 * s, 2.36, -4.72), .085, .015, "gold", melt=.03, flat=((0, 0, 1), .5)))
    m.both(lambda s: m.roll((.10 * s, 1.72, -4.62), (.14 * s, 1.86, -4.86), .06, .055, "gold", melt=.03))
    m.both(lambda s: m.ball((.055 * s, 2.02, -4.94), (.06, .045, .04), "gold", melt=.02))
    m.both(lambda s: m.bead((.075 * s, 2.12, -4.945), (.024, .036, .02), "wale"))
    m.bead((0, 2.06, -4.985), (.024, .018, .018), "wale")
    m.rope([(-.16, 1.90, -4.66), (0, 1.80, -4.84), (.16, 1.90, -4.66)], .045, "green", melt=.01)
    # Holes for windows along the side, with a frame of brass; one had a cannon once.
    for z in (-2.35, -.95, .55, 1.75):
        y = .80
        m.both(lambda s: (m.drum((s * (side(z, y) - .06), y, z), (s * (side(z, y) + .055), y, z), .215, .205, "gold", melt=.01, soft=.03),
                          m.drum((s * (side(z, y) + .02), y, z), (s * (side(z, y) + .20), y, z), .145, .145, "wale", how="cut", melt=.01)))
    # A patch where the stone was.
    for k, (dy, dz, t) in enumerate(((.0, .0, 8), (.17, .06, -5), (-.17, -.02, 2))):
        z = -1.68 + dz
        m.slab((side(z, .52 + dy, .02), .52 + dy, z), (.09, .15, .86 - .08 * k), "deck", melt=.01, soft=.03, turn=(t, 12, -14))
    # The cabin: a door with a round top, a window, a stern with three lit windows.
    m.ball((-.42, 1.62, 2.55), (.30, .44, .07), "green", melt=.01)
    m.slab((-.42, 1.40, 2.55), (.58, .46, .12), "green", melt=.01, soft=.02)
    m.ring((-.42, 1.62, 2.52), .30, .045, "gold", melt=.02, turn=(90, 0, 0))
    m.slab((-.42, 1.32, 2.54), (.52, .30, .14), "green", melt=.005, soft=.02)
    m.bead((-.22, 1.52, 2.465), .035, "gold")
    m.drum((.62, 1.78, 2.60), (.62, 1.78, 2.50), .27, .26, "gold", melt=.01, soft=.03)
    m.drum((.62, 1.78, 2.56), (.62, 1.78, 2.46), .20, .20, "glow", how="cut", melt=.01)
    m.roll((.62, 1.58, 2.545), (.62, 1.98, 2.545), .020, .020, "gold", melt=.005)
    m.roll((.42, 1.78, 2.545), (.82, 1.78, 2.545), .020, .020, "gold", melt=.005)
    for x in (-.68, 0, .68):
        m.slab((x, 1.86, STERN), (.46, .52, .10), "gold", melt=.01, soft=.05)
        m.slab((x, 1.86, STERN + .05), (.32, .38, .10), "glow", how="cut", melt=.005, soft=.04)
        m.roll((x, 1.66, STERN + .02), (x, 2.06, STERN + .02), .018, .018, "gold", melt=.004)
    m.rope([(-1.1, 1.46, STERN + .02), (-.4, 1.40, STERN + .06), (.4, 1.40, STERN + .06), (1.1, 1.46, STERN + .02)], .06, "gold", melt=.02)
    m.slab((0, .45, STERN + .10), (.11, 1.6, .46), "wale", melt=.03, soft=.05)
    # Eaves round the top of the cabin.
    m.both(lambda s: m.rope([(s * 1.42, 2.36, 2.46), (s * 1.44, 2.44, 3.1), (s * 1.30, 2.50, 3.96)], .065, "gold", melt=.02))
    m.rope([(-1.42, 2.36, 2.46), (-.7, 2.44, 2.44), (0, 2.46, 2.44), (.7, 2.44, 2.44), (1.42, 2.36, 2.46)], .065, "gold", melt=.02)
    m.rope([(-1.30, 2.50, 3.96), (0, 2.58, 3.98), (1.30, 2.50, 3.96)], .065, "gold", melt=.02)
    # Here one comes aboard, on the right side.
    m.slab((1.62, 1.72, -.80), (.62, .92, .96), how="cut", melt=.03, soft=.06)
    m.mark("gate", (1.40, DECK, -.80))
    return m


NEST = 1.36


def mast():
    m = Model("treasure_mast", cell=0.05, tris=3600, paints={"wood": HULL2, "wale": DARK, "deck": PLANK, "gold": GOLD, "rope": ("e8cf96", "b98f58"), "red": RED, "green": TURF, "cream": CREAM})
    m.rope([(0, -.2, 0), (.02, 2.0, .0), (0, 4.2, 0), (-.03, 6.3, .02)], [.155, .14, .115, .065], "wood", melt=.02)
    m.ball((-.03, 6.34, .02), .11, "gold", melt=.01)
    for y in (.10, 2.2, 3.1):
        m.ring((.01, y, 0), .135, .035, "gold", melt=.01)
    # The crow's nest: half a barrel with a gap toward the ladder.
    m.drum((0, 3.46, 0), (0, 3.60, 0), 1.20, 1.44, "deck", melt=.01, soft=.03)

    def wall(p):
        r = np.hypot(p[:, 0], p[:, 2])
        lean = NEST + .10 * (p[:, 1] - 3.6)
        return np.maximum.reduce([np.abs(r - lean) - .055, 3.5 - p[:, 1], p[:, 1] - 4.10 - .03 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 13)])
    m.shape(wall, (-1.6, 3.5, -1.6), (1.6, 4.2, 1.6), "wood", melt=.01)
    for k in range(20):
        a = k * math.tau / 20
        if abs(math.sin(a / 2 - math.pi / 4)) > .21:
            m.roll((math.cos(a) * 1.42, 3.46, math.sin(a) * 1.42), (math.cos(a) * 1.475, 4.06, math.sin(a) * 1.475), .026, .026, "wale", how="cut", melt=.015)
    m.ring((0, 3.68, 0), 1.425, .038, "gold", melt=.01)
    m.ring((0, 4.02, 0), 1.462, .038, "gold", melt=.01)
    m.slab((0, 4.03, 1.42), (.56, .90, .60), how="cut", melt=.02, soft=.05)
    for k in range(4):
        a = k * math.tau / 4 + math.pi / 4
        m.rope([(math.cos(a) * .10, 2.75, math.sin(a) * .10), (math.cos(a) * .55, 3.05, math.sin(a) * .55), (math.cos(a) * 1.05, 3.48, math.sin(a) * 1.05)], [.07, .06, .06], "wood", melt=.04)
    # The yards the sail hangs from: across the ship, before the mast.
    m.rope([(-1.85, 2.98, -.26), (0, 3.06, -.20), (1.85, 2.98, -.26)], [.05, .08, .05], "wale", melt=.02)
    m.rope([(-1.60, .98, -.30), (0, .92, -.24), (1.60, .98, -.30)], [.045, .065, .045], "wale", melt=.02)
    m.both(lambda s: (m.ball((1.88 * s, 2.98, -.26), .07, "gold", melt=.01), m.ball((1.63 * s, .98, -.30), .06, "gold", melt=.01)))
    # The rope ladder up to the gap, as ladder.gd of the playground climbs it.
    up = np.array((0, 1, -.1385))
    up = up / np.linalg.norm(up)
    low = np.array((0, .05, 2.35))

    def rung(k):
        return low + up * .235 * k
    for x in (-1, 1):
        pts = [rung(-.2) + (.25 * x, 0, 0), rung(5) + (.232 * x, 0, .015), rung(10) + (.222 * x, 0, .01), rung(15) + (.215 * x, 0, 0), (.215 * x, 4.02, 1.83), (.235 * x, 4.32, 1.62), (.30 * x, 4.05, 1.44)]
        m.tube(pts, .024, "rope", sides=6, per=2)
        m.bead(tuple(rung(0) + (.25 * x, -.03, 0)), (.06, .06, .06), "gold", sides=8)
    for k in range(1, 16):
        c = rung(k)
        m.tube([c - (.235, .006, 0), c, c + (.235, -.006, 0)], .021, ("deck", "red", "deck", "green")[k % 4], sides=6, per=1)
    # Shrouds from the nest to the sides.
    m.both(lambda s: [m.tube([(1.30 * s, 3.5, .35 * z), (1.36 * s, 2.0, .55 * z), (1.46 * s, .45, .75 * z)], .016, "rope", sides=5, per=2) for z in (-1, 1)])
    m.tube([(0, 5.6, 0), (0, 3.9, -2.4), (0, 1.55, -5.35)], .016, "rope", sides=5, per=3)
    m.tube([(0, 5.6, 0), (0, 3.7, 1.7), (0, 1.35, 3.6)], .016, "rope", sides=5, per=3)
    return m


def sail():
    """Hangs in the mast's place: between the two yards, full of wind, mended with three patches."""
    m = Model("treasure_sail", cell=0.034, tris=2200, paints={"cloth": CREAM, "stripe": ("e8b9a0", "c08c78"), "patch": RED, "patch2": BLUE, "bone": DARK, "stitch": DARK, "green": TURF})

    def belly(x, y):
        return -.26 - .55 * np.clip(1 - (x / 1.75) ** 2, 0, 1) * np.clip(np.sin(np.clip((2.98 - y) / 2.0, 0, 1) * math.pi) ** .8, 0, 1)

    def cloth(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        wide = 1.66 - .16 * np.clip((2.98 - y) / 2.0, 0, 1) - .10 * np.sin(np.clip((2.98 - y) / 2.0, 0, 1) * math.pi)
        low = 1.0 + .13 * (1 - (x / 1.6) ** 2)
        return np.maximum.reduce([(np.abs(z - belly(x, y)) - .030) * .8, np.abs(x) - wide, low - y, y - 2.98])
    m.shape(cloth, (-1.8, .95, -.95), (1.8, 3.05, -.15), "cloth")
    for x in (-1.32, -.66, 0, .66, 1.32):
        m.slab((x, 2, -.5), (.24, 2.6, 1.2), "stripe", how="paint", soft=.01)

    def sewn(x, y, wide, high, paint, turn=0.0, thick=.052, round_=False):
        """Something flat sewn onto both sides of the sail, following its belly."""
        c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        r = math.hypot(wide, high) / 2 + .08

        def far(p):
            u, v = p[:, 0] - x, p[:, 1] - y
            a, b = np.abs(u * c + v * s) / (wide / 2), np.abs(v * c - u * s) / (high / 2)
            flat = (np.hypot(a, b) if round_ else np.maximum(a, b)) - 1
            return np.maximum((np.abs(p[:, 2] - belly(p[:, 0], p[:, 1])) - thick) * .8, flat * min(wide, high) / 2)
        z = float(belly(np.array(x), np.array(y)))
        m.shape(far, (x - r, y - r, z - .3), (x + r, y + r, z + .3), paint, melt=.004)
    # A fish bone, the flag of all sea cats.
    sewn(.02, 2.02, 1.10, .085, "bone")
    for k, h in enumerate((.44, .58, .50, .32)):
        sewn(-.22 + k * .19, 2.02, .080, h, "bone", -14)
    sewn(-.62, 2.02, .44, .36, "bone", round_=True)
    sewn(-.69, 2.08, .10, .10, "cloth", thick=.066, round_=True)
    sewn(.64, 2.13, .34, .10, "bone", 40)
    sewn(.64, 1.91, .34, .10, "bone", -40)
    sewn(1.10, 2.62, .40, .34, "patch", 8)
    sewn(-1.08, 1.42, .38, .40, "patch2", -10)
    sewn(.92, 1.36, .30, .27, "green", 14)
    return m


def flag():
    m = Model("treasure_flag", cell=0.03, tris=700, paints={"cloth": ("8f5f7e", "623c58"), "bone": CREAM})

    def cloth(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        wave = .09 * np.sin(x * 5.2) * np.clip(x * 1.4, 0, 1)
        notch = 1.12 - .26 * (1 - np.clip(np.abs(y - .28) / .28, 0, 1))
        return np.maximum.reduce([(np.abs(z - wave) - .022) * .8, np.abs(y - .28 + .10 * x * .3) - .28, -x, x - notch])
    m.shape(cloth, (-.05, -.15, -.2), (1.2, .65, .2), "cloth")
    m.ball((.34, .27, 0), (.13, .11, .3), "bone", how="paint")
    m.both(lambda s: m.roll((.34 + .07 * s, .33, 0), (.34 + .11 * s, .43, 0), .05, .01, "bone", how="paint"))
    m.slab((.62, .24, 0), (.44, .045, .4), "bone", how="paint", soft=.01)
    for k in range(3):
        m.slab((.56 + k * .12, .24, 0), (.040, .24 - .04 * k, .4), "bone", how="paint", soft=.01)
    return m


def plank():
    """The gangplank: 3.0 m long from its lower end at the origin toward -z, level; with three cleats."""
    m = Model("treasure_plank", cell=0.03, tris=900, paints={"deck": PLANK, "wale": DARK, "rope": ("e8cf96", "b98f58")})
    for x in (-.255, 0, .255):
        m.slab((x, 0, -1.5 + .05 * x), (.235, .075, 3.0 - .12 * abs(x)), "deck", melt=.004, soft=.028)
    for k in range(8):
        m.slab((0, .048, -.28 - k * .345), (.72, .035, .07), "wale", melt=.004, soft=.014)
    return m


def wheel():
    """The steering wheel: it turns round z, its middle is the origin."""
    m = Model("treasure_wheel", cell=0.016, tris=1300, paints={"wood": HULL2, "gold": GOLD, "wale": DARK})
    m.ring((0, 0, 0), .245, .026, "wood", melt=.004, turn=(90, 0, 0))
    m.drum((0, 0, -.05), (0, 0, .05), .062, .062, "gold", melt=.006, soft=.014)
    for k in range(8):
        a = k * math.tau / 8
        c, s = math.cos(a), math.sin(a)
        m.rope([(c * .05, s * .05, 0), (c * .16, s * .16, 0), (c * .27, s * .27, 0), (c * .33, s * .33, 0), (c * .385, s * .385, 0)], [.015, .019, .014, .021, .016], "wale" if k else "gold", melt=.004)
    return m


MODELS = {"treasure_ship": hull, "treasure_mast": mast, "treasure_sail": sail, "treasure_flag": flag, "treasure_plank": plank, "treasure_wheel": wheel}
