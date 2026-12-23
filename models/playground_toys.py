"""The toys of the playground: the big swing, the cat trampoline, the sandpit (and see playground_sand.py),
the seesaw, the merry-go-round. Carpentry like playground.py. What moves is a model of its own, whose zero is where it
hangs or turns; what stands still is melted into one shape by scripts/playground/yard.gd.
"""
import numpy as np

from playground import ground, pencil, way
from timber import Timber, disc, front, rect, rounded, strip, unit

# ------------------------------------------------------------------ the big swing

BEAM = 2.62           # how high the ropes hang
SEATS = (-1.62, -.52)
NEST = 1.12
DROP = 2.15           # from there down to the seat


def swing():
    """Two pairs of blue pencils cross like the ears of a cat and carry a round beam between them."""
    m = Timber("playground_swing", seed=61)
    end = 2.36
    cross = BEAM - .165
    for x in (-end, end):
        for z in (-1, 1):
            foot = np.array((x + .055 * z, 0.0, 1.06 * z))
            d = unit(np.array((x + .055 * z, cross, 0.0)) - foot)
            low = foot - d * .28
            top = foot + d * (np.linalg.norm((cross, 1.06)) + .52)
            pencil(m, low, top, .084, "denim", "denim", sides=6, turn=30, wear=.2)
            for at in (.46, .54):
                m.lathe(low + d * at, low + d * (at + .045), [(0, .088), (.01, .097), (.035, .097), (.045, .088)], "lemon" if at < .5 else "red", sides=10, wear=.2)
            y = ground(foot[0], foot[2])
            m.lathe((foot[0], y - .1, foot[2]), (foot[0], y + 1, foot[2]), [(0, .19), (.15, .18), (.185, .145), (.195, .06)], "stone", sides=9)
        # The rope that holds the crossing, and a bar low down between the feet.
        for k in range(4):
            m.hoop((x, cross - .045 + k * .03, 0), .125, disc(.021, 6), "rope", axis=unit((0.0, 1.0, .18 * (-1) ** k)), steps=12)
        y = .74
        z = 1.06 * (1 - y / cross)
        m.stick([(x - .02, y, -z - .12), (x, y, 0), (x + .02, y, z + .12)], .036, "plank", sides=8, per=1)
        for s in (-1, 1):
            m.nail((x + .055 * s + np.sign(x) * .09, y, z * s), (np.sign(x), 0, 0), .018, "brass")
    # The beam, with turned ends like the caps of acorns.
    m.lathe((-end - .30, BEAM, 0), (end + .30, BEAM, 0), [(0, .02, "yellow"), (.02, .07), (.07, .098), (.12, .098), (.125, .088, "wood"), (2 * end + .475, .088), (2 * end + .48, .098, "yellow"), (2 * end + .53, .098), (2 * end + .58, .07), (2 * end + .60, .02)],
            "wood", sides=11)
    # Iron-bound where the ropes hang.
    for x in [s + k * .225 for s in SEATS for k in (-1, 1)] + [NEST - .30, NEST + .30]:
        m.lathe((x - .05, BEAM, 0), (x + .05, BEAM, 0), [(0, .089), (.008, .098), (.092, .098), (.1, .089)], "brass", sides=11)
    return m


def rope(m, a, b, thick=.0155, per=3):
    a, b = np.asarray(a, float), np.asarray(b, float)
    m.stick([a + (b - a) * t for t in np.linspace(0, 1, per + 1)], thick, "rope", sides=6, per=1)


def swing_seat():
    """Hangs from its zero. (It bends a little in the wind: `limp` in the shader.)"""
    m = Timber("playground_swing_seat", seed=62)
    for x in (-1, 1):
        m.hoop((.225 * x, -.095, 0), .034, disc(.0105, 6), "brass", axis=(1, 0, 0), steps=12)
        rope(m, (.225 * x, -.125, 0), (.225 * x, -DROP - .05, 0), per=8)
        m.ball((.225 * x, -.165, 0), (.028, .042, .028), "rope", 7)
        m.ball((.225 * x, -DROP - .065, 0), (.033, .034, .033), "rope", 7)
        m.plank((.225 * x, -DROP - .034, -.10), (.225 * x, -DROP - .034, .10), .05, .026, "plank", face=(0, -1, 0))
    seat = rounded([(-.29, -.098), (.29, -.098), (.29, .098), (-.29, .098)], .05, 3)
    with m.at((0, -DROP, 0), (1, 0, 0), (0, 0, -1)):
        m.plate(seat, .036, "red", soft=.012, grain=(1, 0), wide=.2, wear=.45)
    m.spot("seat", (0, -DROP + .018, 0))
    m.spot("grip", (.225, -DROP + .42, 0))
    return m


def nest():
    """A ring wound with rope and a net in it, wide enough to lie in and look at the sky."""
    m = Timber("playground_nest", seed=63)
    wide, y = .60, -DROP + .02
    for k in range(12):
        m.hoop((0, y, 0), wide, disc(.047, 7), "red" if k % 2 else "lemon", start=k * 30, end=k * 30 + 30, steps=3, caps=(False, False), wear=.1)
    for k in range(6):
        a = np.radians(k * 60 + 15)
        m.hoop((np.sin(a) * wide, y, -np.cos(a) * wide), .053, disc(.011, 5), "rope", axis=(np.cos(a), 0, np.sin(a)), steps=9)
    # The net hangs through in the middle.
    sag = lambda x, z: y - .135 * (1 - (x * x + z * z) / (wide * wide))
    for turn in (0, 90):
        for k in range(-3, 4):
            s = k * .155
            half = np.sqrt(wide * wide - s * s)
            p = []
            for t in np.linspace(-half, half, 7):
                x, z = (s, t) if turn == 0 else (t, s)
                p.append((x, sag(x, z) + (.006 if turn else -.004), z))
            m.stick(p, .0105, "rope", sides=5, per=1, caps=(False, False))
    for x in (-1, 1):
        top = np.array((.30 * x, -.125, 0))
        knot = np.array((.36 * x, -1.0, 0))
        m.hoop((.30 * x, -.095, 0), .034, disc(.0105, 6), "brass", axis=(1, 0, 0), steps=12)
        rope(m, top, knot, .018, per=4)
        m.ball(knot, (.034, .046, .034), "rope", 8)
        for z in (-1, 1):
            a = np.radians(35)
            rope(m, knot, (wide * np.cos(a) * x, y, wide * np.sin(a) * z), .0145, per=4)
    m.spot("seat", (0, y - .10, 0))
    return m


# ------------------------------------------------------------------ the trampoline: the head of a ginger cat

PAD = 1.50            # the ring is so far from its middle, the mat a bit less
MAT = .50             # how high it is


def trampoline():
    m = Timber("playground_trampoline", seed=64)
    n = 14
    for k in range(n):
        a0, a1 = k * 360 / n + 1.1, (k + 1) * 360 / n - 1.1
        m.hoop((0, MAT + .012 + .004 * np.sin(k * 2.3), 0), PAD, rect(.27, .085, .036), "ginger" if k % 2 else "lemon", start=a0, end=a1, steps=3, face="up", wear=0)
    # Under the pads a ring of wood, and springs from there to the mat.
    m.hoop((0, MAT - .055, 0), PAD + .02, rect(.13, .06, .012), "plank", steps=28, face="up")
    for k in range(32):
        a = k * 360 / 32 + 2
        w = way(a)
        m.stick([w * 1.22 + (0, MAT - .006, 0), w * 1.40 + (0, MAT - .028, 0)], [.013, .013], "brass", sides=5, per=1, caps=(False, False))
    for k in range(7):
        a = k * 360 / 7 + 180 / 7 + (0 if k else 0)
        w = way(a)
        foot = w * (PAD + .16)
        foot[1] = ground(foot[0], foot[2])
        top = w * (PAD + .02) + (0, MAT - .07, 0)
        d = unit(top - foot)
        m.lathe(foot - d * .08, top, [(0, .062), (.10, .062), (.12, .050), (.24, .058), (.36, .046), (np.linalg.norm(top - foot) + .08, .052)], "wood", sides=9)
        m.lathe((foot[0], foot[1] - .06, foot[2]), (foot[0], foot[1] + 1, foot[2]), [(0, .115), (.075, .11), (.10, .07), (.105, .03)], "stone", sides=8)
    # The ears, on the far side; they tip up a little.
    for x in (-1, 1):
        a = 180 + 33 * x
        w = way(a)
        side = np.array((np.cos(np.radians(a)), 0, np.sin(np.radians(a))))
        y = unit(w + (0, .55, 0))
        with m.at(w * (PAD + .07) + (0, MAT + .01, 0), side, y):
            m.plate(rounded([(-.36, -.02), (.36, -.02), (.10 - .05 * x, .52)], [.05, .05, .09], 4), .10, "ginger", soft=.03, wear=0, sharp=70)
            with m.at((0, 0, -.022)):
                m.plate(rounded([(-.19, .07), (.19, .07), (.075 - .04 * x, .355)], [.04, .04, .06], 3), .10, "rose", soft=.02, back=True, wear=0, sharp=70)
    # Two steps up to it at its chin.
    low = ground(0, -2.0)
    for k, (z, y, w) in enumerate(((-2.18, .15, .62), (-1.90, .31, .54))):
        m.plank((-w / 2, y, z), (w / 2, y, z), .27, .045, "wood", wear=0, face=(0, 1, 0))
    for x in (-1, 1):
        p = [(-2.30, low - .05), (-2.06, low - .05), (-1.74, low - .05), (-1.74, .285), (-2.02, .285), (-2.06, .125), (-2.30, .125)]
        with m.at((.235 * x, 0, 0), (0, 0, 1), (0, 1, 0)):
            m.plate(rounded(p, [.01, 0, .01, .01, .03, .03, .02], 2), .042, "turf", soft=.008, grain=(1, 0), wide=.3, wear=.3)
    return m


# ------------------------------------------------------------------ the sandpit

PIT = 1.95


def sandpit():
    """A ring of short round posts, no two of one height, a flat board to sit on here and there."""
    m = Timber("playground_sandpit", seed=65)
    r = m.rng
    a = 13.0
    tops = {}
    while a < 347:
        thick = r.uniform(.062, .084)
        step = np.degrees(2 * thick / PIT) * 1.02
        w = way(a + step / 2)
        high = .19 + .055 * np.sin(np.radians(a * 5)) + r.uniform(-.02, .02)
        paint = "wood" if r.random() < .55 else ("plank" if r.random() < .75 else "pale")
        lean_ = r.uniform(-.012, .012)
        foot = w * PIT + (0, -.12, 0)
        m.lathe(foot, w * (PIT + lean_) + (0, high, 0), [(0, thick * 1.03), (high + .095, thick), (high + .115, thick * .82, "pale"), (high + .12, .01)], paint, sides=8, turn=r.uniform(0, 45))
        a += step
    for at in (72, 192, 288):
        m.hoop((0, .285, 0), PIT + .005, rect(.25, .042, .014), "red" if at == 192 else ("yellow" if at == 72 else "turf"), start=at - 11, end=at + 11, steps=4, face="up", wear=.35)
        for s in (-8, 8):
            w = way(at + s)
            m.lathe(w * PIT + (0, .02, 0), w * PIT + (0, .27, 0), [(0, .085), (.25, .08)], "plank", sides=8)
            m.nail(w * PIT + (0, .306, 0), (0, 1, 0), .013, "brass")
    return m


def bucket():
    m = Timber("playground_bucket", seed=66)
    m.lathe((0, 0, 0), (0, 1, 0), [(0, .01), (.004, .082), (.012, .088), (.15, .112), (.158, .122, "lemon"), (.176, .122), (.178, .110), (.15, .102, "red"), (.13, .099)], "red", sides=14, sharp=60, wear=.12)
    m.lathe((0, .128, 0), (0, 1, 0), [(0, .101), (.012, .07), (.02, .01)], "lemon", sides=12, sharp=80)
    m.stick([(-.116, .155, 0), (-.112, .10, .075), (-.06, .055, .125), (.06, .055, .125), (.112, .10, .075), (.116, .155, 0)], .0075, "brass", sides=5, per=2)
    for x in (-1, 1):
        m.nail((.117 * x, .155, 0), (x, 0, 0), .013, "brass")
    for k in (-1, 0, 1):
        a = np.radians(k * 36)
        with m.at((np.sin(a) * .103, .088, -np.cos(a) * .103), (-np.cos(a), 0, -np.sin(a)), unit((np.sin(a) * .16, 1, -np.cos(a) * .16))):
            m.plate(m.star(5, .026, .011), .006, "lemon", soft=.001, back=False)
    return m


def spade():
    """In her hand: its zero is where she holds it, its blade is at -Y."""
    m = Timber("playground_spade", seed=67)
    m.stick([(0, .065, 0), (0, -.20, 0)], [.0125, .0125], "wood", sides=7, per=1)
    m.stick([(-.045, .068, 0), (.045, .068, 0)], .014, "red", sides=7, per=1)
    m.lathe((0, -.155, 0), (0, -.215, 0), [(0, .017), (.05, .021), (.06, .012)], "yellow", sides=8)
    blade = [(-.050, -.205), (.050, -.205), (.056, -.29), (.03, -.335), (0, -.35), (-.03, -.335), (-.056, -.29)]
    with m.at((0, 0, .006)):
        m.plate(rounded(blade, .012, 2), .014, "yellow", soft=.005, wear=.2, under="pale")
    return m


def sand_toys():
    """What lies about in the sand: a rake, a star to press into it, a sieve, a wooden lorry with a load."""
    m = Timber("playground_sand_toys", seed=68)
    # The lorry.
    with m.at((0, 0, 0)):
        m.plank((0, .105, -.27), (0, .105, .20), .17, .034, "plank", face=(0, 1, 0))
        m.plate(rounded([(-.085, .12), (.085, .12), (.085, .27), (.06, .31), (-.06, .31), (-.085, .27)], .02, 2), .0, "red") if False else None
        with m.at((0, 0, -.185), (0, 0, 1), (0, 1, 0)):
            m.plate(rounded([(-.085, .122), (.075, .122), (.075, .30), (-.03, .30), (-.055, .215), (-.085, .20)], [.01, .01, .025, .025, .02, .02], 3), .172, "red", soft=.014, wear=.25)
        for x in (-1, 1):
            with m.at((.0875 * x, .255, -.165), (0, 0, x), (0, 1, 0)):
                m.plate(rounded([(-.035, -.03), (.045, -.03), (.045, .03), (-.02, .03)] if x > 0 else [(-.045, -.03), (.035, -.03), (.02, .03), (-.045, .03)], .008, 1), .006, "sky", soft=.002, back=True)
        for x in (-1, 1):
            m.plank((.086 * x, .165, -.085), (.092 * x, .165, .205), .10, .017, "yellow", face=(x, 0, 0), wear=.3)
        m.plank((-.09, .165, .20), (.09, .165, .20), .10, .017, "yellow", face=(0, 0, 1), wear=.3)
        m.ball((0, .175, .06), (.082, .075, .13), "lemon", 9, 6)
        for x in (-1, 1):
            for z in (-.185, .10):
                m.lathe((.088 * x, .058, z), (.14 * x, .058, z), [(0, .056), (.006, .062), (.036, .062), (.044, .052), (.045, .026, "yellow"), (.052, .022), (.053, .004)], "rubber", sides=11)
    # A rake that lies down, a star mould and a sieve.
    with m.at((.46, .02, .12), unit((.9, 0, .4))):
        m.stick([(-.02, .012, 0), (.36, .022, 0)], .0115, "wood", sides=6, per=1)
        m.plank((-.02, .02, -.085), (-.02, .02, .085), .032, .017, "turf", face=(0, 1, 0), wear=.2)
        for z in np.linspace(-.075, .075, 6):
            m.lathe((-.03, .02, z), (-.075, -.005, z), [(0, .007), (.05, .004)], "turf", sides=5)
    with m.at((.32, .012, -.30), (1, 0, 0), (0, 0, -1)):
        m.plate(rounded(m.star(5, .10, .052, 10), .012, 2), .05, "denim", soft=.012, wear=.1)
    m.hoop((-.36, .035, .30), .105, rect(.012, .06, .004), "rose", steps=16, face="out")
    for k in range(-2, 3):
        h = np.sqrt(max(.105 ** 2 - (k * .04) ** 2, 0))
        m.stick([(-.36 + k * .04, .015, .30 - h), (-.36 + k * .04, .015, .30 + h)], .003, "brass", sides=4, per=1, caps=(False, False))
        m.stick([(-.36 - h, .017, .30 + k * .04), (-.36 + h, .017, .30 + k * .04)], .003, "brass", sides=4, per=1, caps=(False, False))
    return m


MODELS = {"playground_swing": swing, "playground_swing_seat": swing_seat, "playground_nest": nest, "playground_trampoline": trampoline,
          "playground_sandpit": sandpit, "playground_bucket": bucket, "playground_spade": spade, "playground_sand_toys": sand_toys}
