"""Play and wonder: balloons, things to play with, an easel, a chest with a treasure, what turns in the wind."""
import numpy as np

from prop_kit import (BRASS, COFFEE, DARK, DENIM, GINGER, HONEY, IRON, LEAF, LEMON, PALE, PINK, PLUM, Prop, RED, ROCK, ROPE, ROSE, SAND, STRAW, TURF, WHITE,
                      WILLOW, WOOD, WOOD2, WOOD3, YELLOW, ellipse, heart, smooth, unit)

SKY = ("8cc7d6", "5a97ab")
SEA = ("5fa9b8", "3c8093")
PAPER = ("efd9a4", "c9a86c")
GOLD = ("ffd35a", "d79a2a")
INNER = ("5b3a2b", "3a2420")


def _torus(m, at, turn, r, thick, paint, many=20, sides=6, flat=1.0):
    """A hoop round y; `paint` is a name or a function of the piece round it."""
    paint = paint if callable(paint) else (lambda i, p=paint: p)
    with m.put(at, turn):
        pts, faces, paints = [], [], []
        for i in range(many):
            a = i / many * 2 * np.pi
            o = np.array([np.sin(a), 0, np.cos(a)])
            for j in range(sides):
                b = j / sides * 2 * np.pi
                pts.append(o * (r + np.cos(b) * thick * flat) + (0, np.sin(b) * thick, 0))
        for i in range(many):
            for j in range(sides):
                q = ((i + 1) % many) * sides
                faces.append((i * sides + j, q + j, q + (j + 1) % sides, i * sides + (j + 1) % sides))
                paints.append(paint(i))
        m.poly(pts, faces, paints, 75, closed=True)


def _face(m, at, size, up, along, dark="dark", nose="red", closed=False):
    """A little cat's face painted on something: eyes, a nose, a w of a mouth, whiskers."""
    at, up, along = np.asarray(at, float), unit(up), unit(along)
    over = np.cross(up, along)
    if over[1] < 0:
        over = -over
    for s in (-1, 1):
        c = at + along * s * size * .30 + over * size * .06
        if closed:
            m.ribbon([c - along * size * .10, c - over * size * .05, c + along * size * .10], size * .045, dark, up=up, lift=.0025, pointed=False)
        else:
            m.spot(c, size * .13, size * .17, dark, up=up, along=along, sides=7, lift=.0025)
        for k in (-1, 1):
            m.ribbon([at + along * s * size * .44 + over * size * (-.10 + .03 * k), at + along * s * size * .66 + over * size * (-.08 + .08 * k)], size * .022, dark, up=up, lift=.0025)
        m.ribbon([at - over * size * .10, at + along * s * size * .07 - over * size * .17, at + along * s * size * .15 - over * size * .13], size * .030, dark, up=up, lift=.0025)
    m.spot(at - over * size * .07, size * .09, size * .06, nose, up=up, along=along, sides=5, lift=.003)


# ---- in the air

def balloons():
    """Six balloons tied to a stone, one of them a cat, one a fish: they nod in the wind."""
    m = Prop("balloons", {"red": RED, "yellow": YELLOW, "green": LEAF, "white": WHITE, "rose": ROSE, "blue": DENIM, "dark": DARK, "rock": ROCK})
    m.pebble((0, .035, 0), (.085, .055, .075), "rock", sides=7)
    m.cord([(-.07, .06, 0), (0, .092, .01), (.07, .06, 0)], .008, "red", sides=4, per=2)
    prof = [(0, -1.10), (.09, -1.12), (.07, -1.02), (.40, -.82), (.82, -.34), (1.0, .14), (.90, .56), (.54, .88), (0, 1.0)]
    knot = np.array([0, .098, 0])
    with m.wind(.10, -1.7, 1.0):
        for x, y, z, r, paint, kind in ((-.20, 1.46, .04, .150, "yellow", "cat"), (.19, 1.40, -.05, .142, "red", ""), (.01, 1.70, .10, .150, "rose", ""), (-.24, 1.86, .10, .138, "green", ""), (.27, 1.76, .06, .148, "white", "dots"), (.03, 1.99, -.02, .150, "blue", "fish")):
            lean = (z * 40, 0, -x * 46)
            tip = np.array([x, y, z])
            with m.put(tuple(tip), turn=lean):
                if kind == "fish":
                    with m.put((0, 0, 0), scale=r):
                        m.lathe([(0, -1.15), (.42, -.86), (.78, -.34), (.86, .10), (.70, .56), (.36, .90), (0, 1.02)], paint, turn=(0, 0, 90), sides=10, crease=80, closed=False)
                        for k in (-1, 1):
                            m.poly([(1.0, .02, 0), (1.62, .62 * k, .04), (1.50, .10 * k, .02), (1.0, .10 * k, .05), (1.0, .10 * k, -.05)], [(0, 1, 2), (2, 1, 0)], "yellow")
                            m.spot((-.62, .20, .58 * k), .26, .26, "white", up=(-.45, .15, .9 * k), sides=8, lift=.02)
                            m.spot((-.64, .20, .60 * k), .13, .13, "dark", up=(-.45, .15, .9 * k), sides=7, lift=.05)
                        m.poly([(-.1, .82, 0), (.42, 1.24, 0), (.50, .72, 0)], [(0, 1, 2), (2, 1, 0)], "yellow")
                else:
                    with m.put((0, 0, 0), scale=r):
                        m.lathe(prof, paint, sides=10, crease=80, closed=False)
                        if kind == "cat":
                            for s in (-1, 1):
                                m.lathe([(.32, 0), (.20, .30), (0, .58)], paint, at=(.50 * s, .66, 0), turn=(0, 0, -20 * s), sides=6, crease=60, closed=False)
                        if kind == "dots":
                            for a, b in ((.5, .2), (1.9, -.3), (3.0, .4), (4.2, -.1), (5.3, .5), (3.7, -.55), (.0, -.5)):
                                o = np.array([np.cos(b) * np.sin(a), np.sin(b), np.cos(b) * np.cos(a)])
                                m.spot(o * (1.0 if b > -.4 else .90) + (0, .1, 0), .30, .30, "red", up=o, sides=8, lift=.015)
                    if kind == "cat":
                        _face(m, (0, .035, -r * .985), r * 1.25, (0, .1, -1), (1, 0, 0))
                    m.spot((-r * .42, r * .48, -r * .76), r * .20, r * .36, "white", up=(-.45, .45, -.8), along=(.6, -.6, 0), sides=6, lift=.016) if paint != "white" else None
            down = tip + np.array([np.sin(np.radians(lean[2])), -1, 0]) * r * (1.0 if kind == "fish" else 1.10)
            mid = knot * .5 + down * .5 + np.array([-x * .22, -.05, -z * .2])
            m.cord([down, mid, knot], .0088, "white", sides=3, per=3, ends=False)
    m.solid_post((0, 0, 0), .06, .10)
    m.marks["radius"] = [.4]
    m.marks["tall"] = [1]
    m.marks["tie"] = [0, .10, 0]
    return m


def kite_peg():
    """The spool of a kite, on a peg in the ground: its string begins at (0, .20, -.03)."""
    m = Prop("kite_peg", {"wood": HONEY, "red": RED, "string": WHITE, "dark": DARK})
    m.cord([(0, -.05, .02), (0, .26, -.01)], [.014, .017], "wood", sides=6, per=1)
    with m.put((0, .175, 0), turn=(8, 0, 90)):
        m.lathe([(.020, -.070), (.052, -.070), (.052, -.052), (.030, -.050)], "red", sides=10, crease=36, closed=False)
        m.lathe([(.030, -.050), (.040, -.030), (.043, 0), (.040, .030), (.030, .050)], "string", sides=10, crease=60, closed=False)
        m.lathe([(.030, .050), (.052, .052), (.052, .070), (0, .070)], "red", sides=10, crease=36, closed=False)
        m.lathe([(0, -.070), (.020, -.070)], "red", sides=10, closed=False)
    m.marks["radius"] = [.15]
    return m


def kite_lying():
    """The same kite, at rest in the grass with its long tail."""
    m = Prop("kite_lying", {"red": RED, "yellow": YELLOW, "white": WHITE, "blue": DENIM, "wood": HONEY, "dark": DARK, "rose": ROSE})
    with m.put((0, .030, 0), turn=(-86, 0, 24)):
        c, top, low, left, right = (0, .06, .035), (0, .42, 0), (0, -.44, 0), (-.31, .08, 0), (.31, .08, 0)
        for a, b, paint in ((top, right, "yellow"), (right, low, "red"), (low, left, "yellow"), (left, top, "red")):
            m.poly([c, a, b], [(0, 1, 2)], paint, away=(0, 0, -5))
            m.poly([np.array(v) - (0, 0, .006) for v in (c, a, b)], [(0, 1, 2)], paint, away=(0, 0, 5))
        m.cord([(0, .425, .004), (0, .06, .028), (0, -.445, .004)], .0065, "wood", sides=4, per=1)
        m.cord([(-.315, .08, .004), (0, .06, .028), (.315, .08, .004)], .0065, "wood", sides=4, per=1)
        for s in (-1, 1):
            m.spot((.085 * s, .125, .031), .046, .060, "white", up=(.08 * s, 0, 1), along=(1, 0, 0), sides=8, lift=.004)
            m.spot((.085 * s, .120, .034), .024, .034, "dark", up=(.08 * s, 0, 1), along=(1, 0, 0), sides=7, lift=.004)
        m.spot((0, .035, .037), .040, .028, "rose", up=(0, 0, 1), along=(1, 0, 0), sides=6, lift=.004)
    line = [(.18, .012, .40), (.30, .010, .56), (.18, .010, .72), (-.06, .010, .70), (-.20, .010, .86), (-.02, .010, 1.02)]
    m.cord(line, .0050, "white", sides=3, per=4)
    for k, (x, y, z) in enumerate(line[1:]):
        with m.put((x, .016, z), turn=(0, 40 * k + 20, 0)):
            for s in (-1, 1):
                m.thin([(0, 0, 0), (.070 * s, .004, .032), (.070 * s, .014, -.032)], [(0, 1, 2)], ("red", "yellow", "blue")[k % 3], up=(0, 1, 0))
            m.bead((0, .004, 0), .010, "white", sides=5)
    m.marks["radius"] = [.6]
    return m


# ---- things to play with

def ball():
    """A rubber ball with a band and stars, .28 across; its zero is where it touches the ground."""
    m = Prop("ball", {"red": RED, "white": WHITE, "yellow": YELLOW, "blue": DENIM})
    r = .14
    with m.put((0, r, 0), turn=(22, 0, 16)):
        at = lambda deg, *p: (r * np.cos(np.radians(deg)), r * np.sin(np.radians(deg)), *p)
        m.lathe([(0, -r), at(-68), at(-46), at(-27), at(-10, "white"), at(10, "blue"), at(27), at(46), at(68), (0, r)], "red", sides=18, crease=80)
        for k in range(5):
            a = k / 5 * 2 * np.pi
            o = np.array([np.sin(a), 0, np.cos(a)])
            star = []
            for j in range(10):
                b = j / 10 * 2 * np.pi
                q = .027 if j % 2 == 0 else .012
                star.append(o * (r + .002) + np.array([np.cos(a), 0, -np.sin(a)]) * np.sin(b) * q + np.array([0, np.cos(b) * q, 0]))
            m.poly(star + [o * (r + .003)], [(j, (j + 1) % 10, 10) for j in range(10)], "red", away=(0, 0, 0))
        for s in (-1, 1):
            m.spot((0, r * .995 * s, 0), r * .46, r * .46, "yellow", up=(0, s, 0), sides=10, lift=.002)
    m.marks["radius"] = [.16]
    m.marks["ball"] = [r]
    return m


def toy_boat():
    """A little sailing boat for a pond: zero is the waterline."""
    m = Prop("toy_boat", {"red": RED, "white": WHITE, "wood": HONEY, "blue": DENIM, "yellow": YELLOW, "string": ROPE, "deck": PALE}).grown(1.25)
    top = [(0, .066, -.185), (.044, .054, -.110), (.062, .048, .0), (.058, .048, .080), (.044, .052, .135)]
    low = [(0, -.012, -.130), (.026, -.036, -.090), (.040, -.040, .0), (.038, -.040, .072), (.028, -.034, .120)]
    ring = lambda v: v + [(-x, y, z) for x, y, z in v[:0:-1]]
    n = 9
    mid = [tuple(np.array(a) * .72 + np.array(b) * .28) for a, b in zip(top, low)]
    m.poly(ring(top) + ring(mid), [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)], "white", 40, away=(0, 0, 0))
    m.poly(ring(mid) + ring(low), [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)], "red", 40, away=(0, .02, 0))
    m.poly(ring(low), [tuple(range(n))], "red", away=(0, .1, 0))
    m.poly([np.array(v) - (0, .003, 0) for v in ring(top)], [tuple(range(n))], "deck", away=(0, -.5, 0))
    m.cord([(0, .04, -.030), (0, .385, -.030)], [.0062, .0045], "wood", sides=5, per=1)
    m.cord([(0, .085, -.028), (0, .080, .125)], .0042, "wood", sides=4, per=1)
    m.beam([(0, -.02, .128), (0, .062, .140)], .006, .026, "wood", across=(1, 0, 0), edge=0, plain=True)
    sail = lambda u, v: (.024 * np.sin(np.pi * u) * (1 - v) + .002, .092 + .262 * v, -.024 + .142 * u * (1 - v) ** .9)
    m.sheet(sail, 4, 4, "white", thick=.003, crease=70)
    jib = lambda u, v: (.016 * np.sin(np.pi * u) * (1 - v) + .002, .080 + .235 * v, -.036 - .118 * u * (1 - v))
    m.sheet(jib, 3, 3, "yellow", thick=.003, crease=70)
    for s in (-1, 1):       # (a fish on the sail)
        c = np.array(sail(.40, .30)) + (.0055 * s, 0, 0)
        m.spot(c, .056, .034, "blue", up=(s, 0, 0), along=(0, 0, 1), sides=9, lift=.001)
        m.poly([c + (.001 * s, 0, .022), c + (.001 * s, .020, .048), c + (.001 * s, -.020, .048)], [(0, 1, 2)], "blue", away=c - (s, 0, 0))
        m.spot(c + (.001 * s, .006, -.014), .008, .008, "white", up=(s, 0, 0), sides=5, lift=.001)
    m.thin([(0, .388, -.030), (0, .350, -.030), (.006, .366, .020)], [(0, 1, 2)], "red", up=(1, 0, 0))
    m.marks["radius"] = [.25]
    m.mark("bow", (0, .066, -.180))
    return m


def _skittle(m, tone, foot=False):
    """One of them, a cat in a striped pullover. `foot`: closed under it, for one that falls."""
    prof = ([(0, 0)] if foot else []) + [(.038, 0), (.050, .070, tone), (.050, .096, "white"), (.047, .116, tone), (.041, .140, "wood"), (.030, .176), (.041, .222), (.036, .254), (0, .276)]
    m.lathe(prof, "wood", sides=9, crease=50, closed=False)
    for s in (-1, 1):
        m.lathe([(.016, 0), (0, .034)], tone, at=(.021 * s, .250, 0), turn=(0, 0, -16 * s), sides=5, crease=60, closed=False)
    _face(m, (0, .222, -.0405), .055, (0, 0, -1), (1, 0, 0))


def _skittle_ball(m, at, r=.068, sides=11, bands=6):
    m.lathe([(r * np.cos(a), r * np.sin(a)) for a in np.linspace(-np.pi / 2, np.pi / 2, bands + 1)], "ball", at=at, turn=(30, 0, 20), sides=sides, crease=80)
    for a in (-.35, .0, .35):
        o = unit(np.array([.3 + a * .7, .75, -.55 + a * .4]))
        m.spot(np.array(at) + o * r, .015, .015, "dark", up=o, sides=6, lift=.002)


def skittle():
    """For playing (scripts/props/skittles.gd): one of the six."""
    m = Prop("skittle", {"wood": PALE, "stripe": RED, "white": WHITE, "dark": DARK, "red": RED}).grown(1.22)
    _skittle(m, "stripe", foot=True)
    m.marks["radius"] = [.06]
    return m


def skittle_ball():
    m = Prop("skittle_ball", {"ball": WOOD, "dark": DARK}).grown(1.22)
    _skittle_ball(m, (0, .068, 0), sides=16, bands=8)
    m.marks["ball"] = [.083]
    m.marks["radius"] = [.083]
    return m


def skittles():
    """Six cats in stripes and a wooden ball."""
    m = Prop("skittles", {"wood": PALE, "red": RED, "yellow": YELLOW, "blue": DENIM, "green": LEAF, "dark": DARK, "ball": WOOD, "white": WHITE}).grown(1.22)
    tones = ["red", "yellow", "blue", "green", "red", "yellow"]
    k = 0
    for row in range(3):
        for i in range(row + 1):
            x, z = (i - row / 2) * .215, .02 + row * .185
            fallen = k == 5
            with m.put((x + (.05 if fallen else 0), .045 if fallen else 0, z + (.05 if fallen else 0)), turn=(-86, 38, 0) if fallen else (0, (k * 37) % 30 - 15, 0)):
                _skittle(m, tones[k])
            k += 1
    _skittle_ball(m, (.12, .068, -.42))
    m.marks["radius"] = [.55]
    return m


def hoop():
    """A big hoop that leans on a stake, with a little one on the ground, and the stick to drive it with."""
    m = Prop("hoop", {"red": RED, "white": WHITE, "yellow": YELLOW, "blue": DENIM, "wood": HONEY})
    with m.put((0, .335, -.055), turn=(-82, 0, 0)):
        _torus(m, (0, 0, 0), (0, 0, 0), .325, .0135, lambda i: "red" if (i // 2) % 2 else "white", many=24, sides=5)
    m.cord([(.05, -.05, .035), (.05, .72, .045)], [.017, .014], "wood", sides=6, per=1)
    m.bead((.05, .735, .045), .022, "red", sides=7)
    _torus(m, (.30, .014, -.30), (2, 0, 0), .20, .0125, lambda i: "blue" if (i // 2) % 2 else "yellow", many=20, sides=5)
    m.cord([(-.34, .012, -.40), (-.10, .012, -.16)], .0105, "wood", sides=5, per=1)
    m.marks["radius"] = [.5]
    return m


# ---- to look at and to look through

def easel(blank=False):
    """An easel with a picture of a rocket over the hills. (:blank: an empty canvas for a picture of the game's own.)"""
    m = Prop("easel_blank" if blank else "easel", {"wood": HONEY, "paper": WHITE, "sky": SKY, "green": WILLOW, "red": RED, "yellow": YELLOW, "dark": DARK, "rose": ROSE})
    for s in (-1, 1):
        m.beam([(.29 * s, -.03, -.11), (.045 * s, 1.10, .055)], .036, .026, "wood", across=(1, 0, 0), edge=.005, plain=True)
    m.beam([(0, -.03, .40), (0, 1.05, .078)], .034, .026, "wood", across=(1, 0, 0), edge=.005, plain=True)
    m.beam([(-.135, .72, .024), (.135, .72, .024)], .036, .020, "wood", across=(0, 1, 0), edge=0, plain=True)
    m.board((0, .386, -.078), (.60, .022, .070), "wood", edge=.004, turn=(-8, 0, 0), plain=True)
    m.wonky(.003)
    W, H = .56, .44
    with m.put((0, .620, -.052), turn=(-8.4, 180, 0)):
        m.board((0, 0, -.004), (W, H, .022), "paper", edge=.004, plain=True)
        z = .0085
        if not blank:
            face = lambda pts, paint, k: m.poly([(a, b, z + .0008 * k) for a, b in pts], [tuple(range(len(pts)))], paint, away=(0, 0, -5))
            w, h = W / 2 - .022, H / 2 - .022
            hills = [(-w + 2 * w * t, -.055 + .035 * np.sin(t * 5.2 + .4)) for t in np.linspace(0, 1, 9)]
            m.poly([(a, b, z) for a, b in hills] + [(a, h, z) for a, b in hills], [(i, i + 1, i + 10, i + 9) for i in range(8)], "sky", away=(0, 0, -5))
            m.poly([(a, b, z) for a, b in hills] + [(a, -h, z) for a, b in hills], [(i, i + 1, i + 10, i + 9) for i in range(8)], "green", away=(0, 0, -5))
            m.spot((-.165, .115, z), .085, .085, "yellow", up=(0, 0, 1), sides=11, lift=.001)
            for k in range(8):
                a = k / 8 * 2 * np.pi
                d = np.array([np.cos(a), np.sin(a), 0])
                m.ribbon([np.array([-.165, .115, z]) + d * .054, np.array([-.165, .115, z]) + d * .076], .009, "yellow", up=(0, 0, 1), lift=.0012)
            with m.put((.070, .055, 0), turn=(0, 0, -24)):      # the rocket
                face([(-.026, -.050), (.026, -.050), (.034, .0), (.026, .046), (0, .086), (-.026, .046), (-.034, .0)], "paper", 2)
                face([(-.026, .046), (.026, .046), (0, .086)], "red", 3)
                face([(-.026, -.050), (-.058, -.068), (-.032, -.006)], "red", 3)
                face([(.026, -.050), (.032, -.006), (.058, -.068)], "red", 3)
                m.spot((0, .012, z + .0024), .026, .026, "dark", up=(0, 0, 1), sides=8, lift=.001)
                face([(-.018, -.054), (.018, -.054), (.006, -.078), (0, -.112), (-.008, -.080)], "yellow", 2)
            with m.put((-.105, -.118, 0)):     # a cat that looks up at it
                face([(-.044, -.040), (.044, -.040), (.030, .020), (-.030, .020)], "dark", 3)
                m.spot((0, .036, z + .003), .062, .052, "dark", up=(0, 0, 1), sides=9, lift=.001)
                for s in (-1, 1):
                    face([(.006 * s, .052), (.030 * s, .042), (.026 * s, .078)], "dark", 3)
                m.ribbon([(.040, -.036, z + .003), (.072, -.020, z + .003), (.066, .016, z + .003)], .012, "dark", up=(0, 0, 1), lift=.001, pointed=False)
            for x, y, p in ((.13, -.13, "red"), (.175, -.10, "rose"), (.205, -.15, "yellow"), (.06, -.155, "rose"), (.01, -.10, "yellow")):
                m.spot((x, y, z), .020, .020, p, up=(0, 0, 1), sides=6, lift=.001)
    # paints and brushes on the shelf
    with m.put((.215, .400, -.092), turn=(-8, 0, 0)):
        m.lathe([(.024, 0), (.026, .046), (.021, .046), (.019, .012), (0, .012)], "sky", sides=8, crease=36, closed=False)
        for x, z, a, p in ((-.008, .004, 9, "red"), (.009, -.002, -11, "yellow"), (.0, .009, 2, "rose")):
            with m.put((x, .012, z), turn=(6, 0, a)):
                m.cord([(0, 0, 0), (0, .086, 0)], .0036, "wood", sides=4, per=1)
                m.lathe([(.0045, .084), (.0065, .096), (0, .116)], p, sides=5, crease=60, closed=False)
    for x, p in ((-.21, "red"), (-.165, "yellow"), (-.12, "green")):
        m.lathe([(.016, .396), (.016, .414), (0, .415)], p, at=(x, 0, -.092), sides=8, crease=30, closed=False)
    m.solid_box((0, .5, .06), (.52, 1.0, .28))
    m.marks["radius"] = [.42]
    m.marks["tall"] = [1]
    m.marks["picture"] = [0, .620 + .0015, -.0685, 8.4, W - .04, H - .04]
    return m


def telescope():
    """A telescope of brass on three legs: it looks up over the hills, toward -Z."""
    m = Prop("telescope", {"brass": BRASS, "red": RED, "wood": WOOD2, "dark": DARK, "blue": SKY, "white": WHITE})
    for k in range(3):
        a = np.radians(60 + k * 120)
        d = np.array([np.sin(a), 0, np.cos(a)])
        m.beam([d * .33 - (0, .03, 0), d * .055 + (0, .66, 0)], .030, .024, "wood", edge=.004, plain=True)
        m.beam([d * .245 + (0, .185, 0), d * .02 + (0, .235, 0)], .014, .008, "brass", edge=0, plain=True)
    m.lathe([(.030, .235), (.030, .245), (0, .246)], "brass", sides=8, crease=30, closed=False)
    m.lathe([(.066, .64), (.070, .650), (.070, .682), (.040, .694), (.026, .700), (.026, .760)], "brass", sides=10, crease=34, closed=False)
    with m.put((0, .800, 0), turn=(-58, 0, 0)):
        m.lathe([(.0, -.330), (.020, -.330, "dark"), (.028, -.318, "brass"), (.020, -.296), (.020, -.250), (.032, -.246), (.032, -.150), (.035, -.146), (.035, -.130, "red"), (.046, -.126), (.052, .240, "brass"), (.058, .246), (.062, .330), (.070, .338), (.070, .360), (.058, .362), (.056, .340)], "dark", sides=12, crease=34, closed=False)
        m.lathe([(.057, .342), (.030, .354), (0, .358)], "blue", sides=12, crease=60, closed=False)
        m.spot((-.020, .3555, .020), .026, .013, "white", up=(0, 1, 0), along=(1, 0, -1), sides=6, lift=.002)
        for y in (-.02, .13):   # a small star or two on its tube
            for a in (.7, 2.6, 4.6):
                r = .049 + y * .012
                o = np.array([np.sin(a + y * 5), 0, np.cos(a + y * 5)])
                m.spot(o * r + (0, y, 0), .020, .020, "brass", up=o, sides=5, lift=.002)
        for y in (-.055, .085):
            m.lathe([(.053, y - .012), (.058, y), (.053, y + .012)], "brass", sides=10, closed=False)
    for s in (-1, 1):
        m.beam([(.044 * s, .715, .0), (.060 * s, .800, 0)], .020, .010, "brass", edge=0, plain=True)
        m.lathe([(.017, 0), (.017, .012), (0, .014)], "brass", at=(.062 * s, .800, 0), turn=(0, 0, -90 * s), sides=8, crease=30, closed=False)
    m.wonky(.003)
    m.solid_post((0, 0, 0), .16, .9)
    m.marks["radius"] = [.4]
    m.marks["tall"] = [1]
    m.marks["eye"] = [0, .800 - .33 * np.cos(np.radians(58)), .33 * np.sin(np.radians(58))]
    return m


def _coin(m, at, turn, paint="gold"):
    m.lathe([(.027, -.004), (.027, .004), (0, .005)], paint, at=at, turn=turn, sides=9, crease=30, closed=False)


def treasure_chest():
    """A chest full of gold, stones and pearls. Its lid is a model of its own and opens (Props.make("treasure_chest").open())."""
    m = Prop("treasure_chest", {"wood": WOOD2, "wood2": WOOD, "brass": BRASS, "in": INNER, "gold": GOLD})
    W, D, H = .62, .40, .27
    for k in range(3):
        y = .012 + (k + .5) * (H - .012) / 3
        p = "wood" if k % 2 == 0 else "wood2"
        for z in (-D / 2 + .012, D / 2 - .012):
            m.board((0, y, z), (W - .02, (H - .012) / 3 - .004, .024), p, edge=.004, plain=True)
        for x in (-W / 2 + .012, W / 2 - .012):
            m.board((x, y, 0), (.024, (H - .012) / 3 - .004, D - .02), p, edge=.004, plain=True)
    m.board((0, .015, 0), (W, .030, D), "wood2", edge=.006, plain=True)
    m.poly([(-W / 2 + .025, .16, -D / 2 + .025), (W / 2 - .025, .16, -D / 2 + .025), (W / 2 - .025, .16, D / 2 - .025), (-W / 2 + .025, .16, D / 2 - .025)], [(0, 1, 2, 3)], "in", away=(0, -5, 0))
    for x in (-.205, .205):
        m.beam([(x, .002, -D / 2 - .004), (x, H, -D / 2 - .004)], .046, .012, "brass", across=(1, 0, 0), edge=0, plain=True)
        m.beam([(x, .002, D / 2 + .004), (x, H, D / 2 + .004)], .046, .012, "brass", across=(1, 0, 0), edge=0, plain=True)
        for y in (.05, .135, .22):
            m.bead((x, y, -D / 2 - .012), (.010, .010, .005), "gold", sides=6)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.board((sx * (W / 2 - .018), .030, sz * (D / 2 - .018)), (.056, .066, .056), "brass", edge=.004, plain=True)
        m.cord([((W / 2 + .004) * sx, .205, -.06), ((W / 2 + .030) * sx, .175, -.05), ((W / 2 + .030) * sx, .175, .05), ((W / 2 + .004) * sx, .205, .06)], .0095, "brass", sides=5, per=2)
    with m.put((0, .205, -D / 2 - .006), turn=(0, 180, 0)):
        m.cut([(-.045, -.050), (0, -.066), (.045, -.050), (.045, .055), (-.045, .055)], .014, "gold", edge=.003)
        m.spot((0, .010, .008), .020, .020, "in", up=(0, 0, 1), sides=8, lift=.002)
        m.poly([(-.006, .006, .0095), (.006, .006, .0095), (.010, -.026, .0095), (-.010, -.026, .0095)], [(0, 1, 2, 3)], "in", away=(0, 0, -1))
    m.wonky(.003)
    m.solid_box((0, .20, 0), (W, .40, D))
    m.marks["radius"] = [.4]
    m.marks["hinge"] = [0, H, D / 2 - .010]
    return m


def treasure():
    """What is in the chest: gold, four stones, and a string of pearls that hangs over its rim."""
    m = Prop("treasure", {"gold": GOLD, "red": RED, "blue": SKY, "white": WHITE})
    W, D = .62, .40
    heap = lambda u, v: ((u - .5) * (W - .07), .185 + .115 * np.sin(np.pi * u) ** .8 * np.sin(np.pi * v) ** .7 + .012 * np.sin(u * 17 + v * 9) * np.sin(v * 13), (v - .5) * (D - .07))
    m.sheet(heap, 9, 6, "gold", under=False, rim=False, crease=24, away=(0, -9, 0))
    rng = m.rng
    for k in range(17):
        u, v = .10 + .80 * ((k * .618) % 1), .12 + .74 * ((k * .381 + .2) % 1)
        p = np.array(heap(u, v)) + (0, .006, 0)
        _coin(m, tuple(p), (rng.uniform(-34, 34), rng.uniform(0, 90), rng.uniform(-34, 34)))
    for u, v, paint, r in ((.30, .30, "red", .034), (.66, .26, "blue", .036), (.50, .60, "red", .028), (.80, .55, "blue", .028)):
        p = np.array(heap(u, v)) + (0, r * .55, 0)
        m.lathe([(0, -r), (r * .95, .0), (r * .62, r * .48), (0, r * .52)], paint, at=tuple(p), turn=(rng.uniform(-24, 24), 20 * u, rng.uniform(-24, 24)), sides=6, crease=10, closed=False)
    string = [np.array(heap(.5 + .28 * np.cos(a) * (1 - a * .05), .34 + .22 * np.sin(a))) + (0, .010, 0) for a in np.linspace(-.6, 3.3, 15)]
    string += [np.array(v) for v in ((-.235, .262, -.140), (-.245, .283, -.172), (-.250, .286, -.200), (-.252, .262, -.216), (-.252, .234, -.218), (-.251, .206, -.218), (-.249, .178, -.218))]
    m.cord(string, .0040, "white", sides=3, per=1)
    for p in string:
        m.bead(tuple(p), .0125, "white", sides=5)
    m.marks["radius"] = [.4]
    return m


def treasure_chest_lid():
    """Zero is its hinge; closed it reaches .39 toward -Z."""
    m = Prop("treasure_chest_lid", {"wood": WOOD2, "wood2": WOOD, "brass": BRASS, "in": INNER, "gold": GOLD})
    W, D = .632, .404
    n = 6
    ang = np.linspace(0, np.pi, n + 1)
    at = lambda a, off=0.0: (.006 + np.sin(a) * (.140 + off), -(D / 2 - .010) + np.cos(a) * (D / 2 + off))
    for k in range(n):
        a, b = ang[k], ang[k + 1]
        mid = (a + b) / 2
        y, z = at(mid, -.010)
        p0, p1 = np.array(at(a)), np.array(at(b))
        long = float(np.linalg.norm(p1 - p0))
        pts = [(x, *q) for x in (-W / 2, W / 2) for q in (at(a), at(b))]
        m.poly(pts, [(0, 1, 3, 2)], "wood" if k % 2 == 0 else "wood2", away=(0, -.05, -(D / 2 - .010)))
        for x in (-.205, .205):
            pts = [(x + e, *q) for e in (-.023, .023) for q in (at(a, .007), at(b, .007))]
            m.poly(pts, [(0, 1, 3, 2)], "brass", 50, away=(0, -.05, -(D / 2 - .010)))
        pts = [(x, *q) for x in (-W / 2, W / 2) for q in (at(a, -.016), at(b, -.016))]
        m.poly([np.array(v) for v in pts], [(0, 1, 3, 2)], "in", away=(0, 1.0, -(D / 2 - .010)))
    for s in (-1, 1):
        ring = [(W / 2 * s, *at(a)) for a in ang]
        m.poly(ring, [tuple(range(n + 1))], "wood2", away=(0, .05, -(D / 2 - .010)))
        m.poly([np.array(v) * (.985, 1, 1) for v in ring], [tuple(range(n + 1))], "in", away=(s * 3, .05, -(D / 2 - .010)))
        for x in (-.205, .205):
            m.board((x, .018, .004 if s > 0 else -.398), (.050, .030, .014), "brass", edge=0)
    m.board((0, .000, -.402), (.060, .070, .014), "gold", edge=.003, plain=True)
    m.bead((0, -.022, -.411), (.014, .014, .008), "brass", sides=7)
    m.marks["radius"] = [.3]
    return m


def map_open():
    """A treasure map with a stone on two of its corners: an island, a dotted way and a red cross."""
    m = Prop("map", {"paper": PAPER, "sea": ("9cc9c0", "6fa39c"), "land": WILLOW, "red": RED, "dark": DARK, "rock": ROCK, "white": WHITE, "yellow": YELLOW})
    W, D = .66, .48

    def fn(u, v):
        curl = .030 * max(1 - u / .10, 0) ** 2 + .044 * max(1 - (1 - u) / .13, 0) ** 2
        x = (u - .5) * W
        return (x - (.02 * max(1 - (1 - u) / .13, 0)), .005 + .004 * np.sin(u * 11 + v * 5) + curl, (v - .5) * D)
    m.sheet(fn, 9, 4, "paper", thick=-.004, under=False, crease=70, away=(0, -9, 0))
    m.sheet(lambda u, v: np.array(fn(u, v)) - (0, .002, 0), 9, 4, lambda i, j: "paper" if i in (0, 8) else None, thick=0, under=False, crease=70, away=(0, 9, 0))
    at = lambda x, z, k=1: (x, .0095 + .0010 * k + .004 * np.sin((x / W + .5) * 11 + (z / D + .5) * 5), z)
    flat = lambda pts, paint, k: m.poly([at(x, z, k) for x, z in pts] + [at(float(np.mean([p[0] for p in pts])), float(np.mean([p[1] for p in pts])), k)], [(i, (i + 1) % len(pts), len(pts)) for i in range(len(pts))], paint, away=(0, -5, 0))
    blob = lambda x, z, a, b, n, wave: [(x + np.cos(t) * a * (1 + wave * np.sin(t * 3 + 1)), z + np.sin(t) * b * (1 + wave * np.sin(t * 2 + .5))) for t in np.linspace(0, 2 * np.pi, n + 1)[:-1]]
    flat(blob(0, 0, .245, .185, 18, .05), "sea", 1)
    flat(blob(-.03, .0, .165, .110, 16, .16), "land", 2)
    flat(blob(.165, .110, .035, .024, 9, .1), "land", 2)
    way = [(-.145, .045), (-.105, .010), (-.060, .035), (-.020, .010), (.010, -.035), (.050, -.045), (.075, -.015)]
    for a, b in zip(way, way[1:]):
        a, b = np.array(a), np.array(b)
        for t in (.15, .62):
            m.ribbon([at(*(a + (b - a) * t), 4), at(*(a + (b - a) * (t + .26)), 4)], .008, "dark", lift=.0012, pointed=False)
    for s in (-1, 1):
        m.ribbon([at(.075, -.005 + .024 * s, 4), at(.120, -.005 - .024 * s, 4)], .013, "red", lift=.0016, pointed=False)
    for x, z in ((-.055, -.045), (-.020, -.060), (-.085, -.030)):      # hills
        flat([(x - .020, z + .012), (x, z - .020), (x + .020, z + .012)], "dark", 3)
        flat([(x - .006, z - .009), (x, z - .020), (x + .006, z - .009)], "white", 4)
    for k in range(8):      # a compass
        a = k / 8 * 2 * np.pi
        r = .040 if k % 2 == 0 else .022
        c = np.array([.215, -.130])
        d, e = np.array([np.sin(a), -np.cos(a)]), np.array([np.cos(a), np.sin(a)])
        flat([tuple(c + d * r), tuple(c + e * .009), tuple(c - e * .009)], "red" if k == 0 else "dark", 4 + (k % 2 == 0))
    flat([(-.215, -.120), (-.190, -.135), (-.165, -.120), (-.150, -.134), (-.150, -.104), (-.165, -.118), (-.190, -.102)], "white", 3)       # a fish in the sea
    m.pebble((-.295, .030, .205), (.040, .030, .034), "rock", sides=7)
    m.pebble((.268, .034, -.205), (.036, .030, .040), "rock", sides=7)
    m.marks["radius"] = [.36]
    return m


def map_rolled():
    """Rolled up, with a red ribbon."""
    m = Prop("map_rolled", {"paper": PAPER, "red": RED, "dark": DARK}).grown(1.25)
    m.lathe([(.024, -.190), (.036, -.190), (.034, -.10), (.034, .10), (.036, .190), (.024, .190)], "paper", at=(0, .036, 0), turn=(0, 0, 90), sides=10, crease=50, closed=False)
    for s in (-1, 1):
        m.lathe([(0, -.02), (.024, 0)], "dark", at=(.190 * s, .036, 0), turn=(0, 0, -90 * s), sides=10, closed=False, inner=True)
        m.ribbon([(.1905 * s, .036 + np.cos(t) * q, np.sin(t) * q) for t, q in ((k * .8, .008 + .0026 * k) for k in range(11))], .0045, "paper", up=(s, 0, 0), lift=.003)
    m.lathe([(.0345, -.012), (.0375, -.011), (.0375, .011), (.0345, .012)], "red", at=(.01, .036, 0), turn=(0, 0, 90), sides=10, crease=30, closed=False)
    for s in (-1, 1):
        m.thin([(.01, .074, 0), (.045 * s + .01, .098, -.012), (.050 * s + .01, .070, .012)], [(0, 1, 2)], "red", up=(0, .4, -1))
        m.thin([(.01, .074, -.004), (.030 * s + .01, .040, -.046), (.016 * s + .01, .036, -.046)], [(0, 1, 2)], "red", up=(0, .6, -1))
    m.marks["radius"] = [.2]
    return m


def globe_stand():
    """What a globe stands in (its ball is a model of its own and turns)."""
    m = Prop("globe", {"wood": WOOD2, "brass": BRASS, "wood2": WOOD})
    m.lathe([(.105, 0), (.110, .010), (.100, .026), (.045, .034), (.022, .044), (.018, .075), (.026, .082), (.012, .092)], "wood", sides=12, crease=36, closed=False)
    arc = [(0, .245 + np.cos(a) * .166, np.sin(a) * .166) for a in np.linspace(np.radians(-23), np.radians(203), 13)]
    m.beam(arc, .014, .010, "brass", across=(1, 0, 0), edge=0, plain=True)
    axis = np.array([0, np.cos(np.radians(23)), -np.sin(np.radians(23))])
    for s in (-1, 1):
        m.lathe([(.010, 0), (.010, .014), (0, .020)], "brass", at=tuple(np.array([0, .245, 0]) + axis * s * .160), turn=(-23, 0, 0) if s > 0 else (157, 0, 0), sides=7, crease=40, closed=False)
    m.marks["radius"] = [.17]
    m.marks["ball"] = [0, .245, 0, -23]
    return m


def globe_ball():
    m = Prop("globe_ball", {"sea": SEA, "land": WILLOW, "sand": SAND, "white": WHITE, "red": RED, "dark": DARK})
    r, bands, sides = .148, 10, 18
    m.lathe([(r * np.cos(a), r * np.sin(a)) for a in np.linspace(-np.pi / 2, np.pi / 2, bands + 1)], "sea", sides=sides, crease=80)

    def patch(way, big, paint, off, coast, many=14, squash=1.0, turn=0.0, part=(.55, 1.0)):
        # a land with bays and headlands, that lies on the ball; `part`: from where to where it goes (a shore is only a ring)
        o = unit(way)
        a1 = unit(np.cross(o, (0, 1, 0) if abs(o[1]) < .9 else (1, 0, 0)))
        a2 = np.cross(o, a1)
        a1, a2 = a1 * np.cos(turn) + a2 * np.sin(turn), a2 * np.cos(turn) - a1 * np.sin(turn)
        bs = [i / many * 2 * np.pi for i in range(many)]
        size = [big * (1 + sum(a * np.sin(w * b + p) for a, w, p in coast)) for b in bs]
        rings = [unit(o * np.cos(q * t) + (a1 * np.cos(b) + a2 * np.sin(b) * squash) * np.sin(q * t)) for t in part for q, b in zip(size, bs)]
        pts = [v * (r + off) for v in [o] + rings]
        faces = [(1 + i, 1 + many + i, 1 + many + (i + 1) % many, 1 + (i + 1) % many) for i in range(many)]
        if part[0] < .6:
            faces += [(0, 1 + i, 1 + (i + 1) % many) for i in range(many)]
        m.poly(pts, faces, paint, 80, away=(0, 0, 0))
    for way, big, squash, turn, coast in (
            ((.7, .32, -.62), .58, .72, .4, ((.20, 2, .3), (.20, 3, 1.0), (.09, 5, 0))), ((-.8, .16, -.45), .46, 1.0, 1.2, ((.24, 2, 1.1), (.14, 3, 2.6), (.10, 5, 2))),
            ((.1, -.52, .85), .52, .85, .1, ((.16, 2, 2.0), (.22, 3, .2), (.08, 6, 1))), ((-.35, .50, .75), .46, .8, 2.0, ((.26, 2, .4), (.12, 3, 3.0), (.10, 5, 1))),
            ((.95, -.40, .25), .30, .8, 0, ((.20, 2, .8), (.16, 3, 2.0))), ((-.30, -.60, -.68), .28, .8, .7, ((.22, 2, 2.4), (.14, 3, .9)))):
        patch(way, big, "sand", .0012, coast, squash=squash, turn=turn, part=(.74, 1.0))
        patch(way, big * .85, "land", .0030, coast, squash=squash, turn=turn)
    for s in (-1, 1):      # the white poles
        patch((0, s, .001), .40, "white", .0036, ((.09, 3, 1.0), (.07, 5, 2.0)), many=12)
    o = unit((.55, .55, -.62))      # a rocket has landed on it
    m.lathe([(.007, 0), (.010, .012), (.008, .026, "red"), (0, .040)], "white", at=tuple(o * r), turn=(-48, -42, 0), sides=6, crease=50, closed=False)
    m.marks["radius"] = [.15]
    return m


def chalk():
    """Three pieces of chalk, left beside a drawing."""
    m = Prop("chalk", {"white": WHITE, "rose": ROSE, "yellow": YELLOW})
    for x, z, turn, long, p in ((.0, .0, 20, .085, "white"), (.055, -.030, -50, .060, "rose"), (-.045, -.050, 80, .070, "yellow")):
        m.lathe([(0, -long / 2), (.0125, -long / 2), (.0125, long / 2), (0, long / 2)], p, at=(x, .0125, z), turn=(90, turn, 0), sides=7, crease=40, closed=False)
    m.marks["radius"] = [.1]
    return m


# ---- in the wind

def wind_chimes():
    """Hangs from its zero: tubes round a wooden heart, a little fish catches the wind."""
    m = Prop("wind_chimes", {"wood": HONEY, "brass": BRASS, "string": WHITE, "red": RED, "blue": SKY, "dark": DARK}).grown(1.3)
    m.hoop((0, -.012, 0), .012, .0035, "brass", turn=(90, 0, 0), sides=8, round_=4)
    for k in range(3):
        a = k / 3 * 2 * np.pi
        m.cord([(0, -.022, 0), (np.sin(a) * .058, -.108, np.cos(a) * .058)], .0025, "string", sides=3, per=1, ends=False)
    m.lathe([(0, -.120), (.074, -.120), (.080, -.113), (.074, -.106), (0, -.106)], "wood", sides=12, crease=36, closed=False)
    with m.wind(-.143, .442, .75):
        for k in range(6):
            a = k / 6 * 2 * np.pi + .3
            x, z, long = np.sin(a) * .060, np.cos(a) * .060, .150 + .022 * k
            m.cord([(x, -.118, z), (x, -.142, z)], .0022, "string", sides=3, per=1, ends=False)
            m.lathe([(.0095, -.142 - long), (.0095, -.142), (0, -.141)], "brass" if k % 2 else "blue", at=(x, 0, z), sides=6, crease=40, closed=False)
        m.cord([(0, -.118, 0), (0, -.330, 0)], .0025, "string", sides=3, per=1, ends=False)
        m.lathe([(0, -.232), (.030, -.228), (.032, -.220), (.030, -.212), (0, -.208)], "red", sides=9, crease=40, closed=False)
        fish_ = smooth([(-.050, 0), (-.020, .026), (.020, .020), (.034, .004), (.060, .026), (.060, -.026), (.034, -.004), (.020, -.020), (-.020, -.026)], 1)
        with m.put((0, -.355, 0), turn=(0, 90, 0)):
            m.cut(fish_, .007, "red", edge=.0015)
            for s in (-1, 1):
                m.spot((-.026, .006, .0036 * s), .010, .010, "dark", up=(0, 0, s), sides=6, lift=.001)
    m.marks["radius"] = [.15]
    return m


def windmill():
    """The stick of a paper windmill in the ground; its wheel turns by itself (a model of its own)."""
    m = Prop("windmill", {"wood": HONEY, "red": RED, "white": WHITE})
    m.cord([(0, -.06, .012), (0, .80, .012)], [.0115, .0095], "wood", sides=6, per=1)
    m.lathe([(.013, .690), (.015, .700), (.013, .710)], "red", at=(0, 0, .012), sides=6, closed=False)
    for s in (-1, 1):
        m.thin([(0, .70, .0), (.040 * s, .722, -.008), (.044 * s, .690, -.006)], [(0, 1, 2)], "red", up=(0, .2, -1))
    m.marks["radius"] = [.2]
    m.marks["axle"] = [0, .765, -.012]
    return m


def windmill_wheel():
    """Folded out of paper, two colours; it turns round z."""
    m = Prop("windmill_wheel", {"red": RED, "white": WHITE, "yellow": YELLOW, "blue": SKY})
    r = .200
    for k in range(4):
        with m.put(turn=(0, 0, 90 * k)):
            corner, half = np.array([0, r, 0]), np.array([r * .70, r * .70, 0])
            a = [np.array([0, 0, 0]), np.array([0, r, .004]), np.array([r * .30, r * .78, -.040]), np.array([r * .42, r * .40, -.052]), np.array([.012, .012, -.034])]
            m.poly(a, [(0, 1, 2), (0, 2, 3), (0, 3, 4)], "red" if k % 2 == 0 else "yellow", 60, away=(.05, .05, 1))
            m.poly([v + (0, 0, .002) for v in a], [(0, 1, 2), (0, 2, 3), (0, 3, 4)], "white", 60, away=(.05, .05, -1))
            b = [np.array([0, 0, .004]), np.array([0, r, .004]), np.array([-r * .52, r * .52, .004])]
            m.poly(b, [(0, 1, 2)], "white" if k % 2 == 0 else "blue", away=(0, 0, 1))
            m.poly([v + (0, 0, .002) for v in b], [(0, 1, 2)], "white" if k % 2 == 0 else "blue", away=(0, 0, -1))
    m.lathe([(.016, 0), (.012, .012), (0, .015)], "blue", at=(0, 0, -.036), turn=(-90, 0, 0), sides=8, crease=60, closed=False)
    m.marks["radius"] = [.2]
    return m


def wind_spinner():
    """A rocket on a stake that turns its nose wheel in the wind."""
    m = Prop("wind_spinner", {"wood": HONEY, "white": WHITE, "red": RED, "blue": SKY, "yellow": YELLOW, "dark": DARK, "brass": BRASS})
    m.cord([(0, -.06, .02), (0, 1.02, .02)], [.017, .013], "wood", sides=6, per=1)
    with m.put((0, 1.090, .02), turn=(-90, 0, 0)):
        m.lathe([(0, -.185), (.036, -.180, "red"), (.050, -.150, "white"), (.066, -.04), (.064, .060), (.048, .130, "red"), (.026, .175), (.014, .190)], "red", sides=12, crease=60, closed=False)
        for k in range(3):
            with m.put(turn=(0, 120 * k + 60, 0)):
                m.cut([(.040, -.060), (.072, -.075), (.122, -.185), (.108, -.215), (.044, -.160)], .013, "red", edge=.003)
        for s in (-1, 1):
            m.lathe([(.027, 0), (.028, .007), (.020, .010)], "brass", at=(.062 * s, .030, 0), turn=(0, 0, -90 * s), sides=9, crease=36, closed=False)
            m.lathe([(.020, .008), (0, .012)], "blue", at=(.062 * s, .030, 0), turn=(0, 0, -90 * s), sides=9, crease=60, closed=False)
        for k, (a, p) in enumerate(((-30, "yellow"), (0, "red"), (30, "yellow"))):
            x = np.sin(np.radians(a)) * .03
            m.thin([(x - .012, -.182, 0), (x + .012, -.182, 0), (x * 3.4, -.300 - .03 * (k == 1), 0)], [(0, 1, 2)], p, up=(0, 0, 1))
    m.marks["radius"] = [.3]
    m.marks["tall"] = [1]
    m.marks["axle"] = [0, 1.090, -.178]
    return m


def spinner_wheel():
    """Eight slanted blades round z, of all colours."""
    m = Prop("spinner_wheel", {"red": RED, "white": WHITE, "yellow": YELLOW, "blue": SKY, "green": LEAF, "rose": ROSE, "brass": BRASS})
    for k, p in enumerate(("red", "white", "yellow", "white", "blue", "white", "rose", "white")):
        with m.put(turn=(0, 0, 45 * k)):
            with m.put(turn=(0, 28, 0)):
                m.cut([(-.010, .020), (.012, .020), (.046, .150), (.034, .200), (-.026, .200), (-.032, .150)], .006, p, edge=.0015)
    m.lathe([(.030, -.012), (.032, .004), (.018, .024), (0, .032)], "brass", turn=(-90, 0, 0), sides=9, crease=50, closed=False)
    m.marks["radius"] = [.2]
    return m


def weather_house():
    """For a wall: zero is the middle of its back. When the sun shines one cat comes out, and the other one when it rains (they are a model of their own)."""
    m = Prop("weather_house", {"wood": HONEY, "white": WHITE, "red": RED, "dark": ("4a3428", "33231f"), "green": LEAF, "rose": ROSE, "tile": WOOD, "roof": WOOD3})
    W, D = .34, .135
    out = [(-W / 2, -.15), (W / 2, -.15), (W / 2, .077), (0, .220), (-W / 2, .077)]      # (up to the roof)
    door = lambda x: [(x - .042, -.128), (x + .042, -.128), (x + .042, -.020), (x + .026, .008), (x, .018), (x - .026, .008), (x - .042, -.020)]
    with m.put((0, 0, -D), turn=(0, 180, 0)):
        m.cut(out, .012, "wood", edge=.002, holes=[door(.078), door(-.078)])
    m.poly([(x, y, -.004) for x, y in out], [tuple(range(5))], "dark", away=(0, 0, 5))
    m.poly([(x, y, -.002) for x, y in out], [tuple(range(5))], "wood", away=(0, 0, -5))
    for s in (-1, 1):
        m.board((s * (W / 2 - .006), -.037, -D / 2), (.012, .226, D), "wood", edge=0)
        for k in range(4):
            a, b = np.array([0, .226, 0]), np.array([s * (W / 2 + .056), .034, 0])
            lo, hi = a + (b - a) * (k + 1.12) / 4, a + (b - a) * k / 4
            lift = unit((s * .72, 1, 0))
            m.beam([hi + lift * .001 + (0, 0, -D / 2 - .004), lo + lift * .010 + (0, 0, -D / 2 - .004)], .190 + .006 * (k % 2), .010, "roof" if k % 2 else "tile", across=(0, 0, 1), edge=0, plain=True)
        c = np.array([.078 * s, 0, -D - .0075])
        m.beam([c + (-.050, -.018, 0), c + (-.030, .014, 0), c + (0, .027, 0), c + (.030, .014, 0), c + (.050, -.018, 0)], .008, .012, "white", across=(0, 0, 1), edge=0, plain=True)
    m.board((0, -.146, -D / 2 - .040), (W + .06, .018, D + .080), "roof", edge=.003, plain=True)
    # between the doors a strip with a thermometer, a heart in the gable, flowers on the step
    m.board((0, -.060, -D - .009), (.022, .110, .006), "white", edge=.001, plain=True)
    m.ribbon([(0, -.104, -D - .012), (0, -.045, -D - .012)], .007, "red", up=(0, 0, -1), lift=.002, pointed=False)
    m.spot((0, -.106, -D - .012), .015, .015, "red", up=(0, 0, -1), sides=8, lift=.002)
    with m.put((0, .098, -D - .007), turn=(0, 180, 0)):
        m.poly([(x, y, .002) for x, y in heart(.036)], [tuple(range(len(heart(.036))))], "red", away=(0, 0, -1))
    for x, p in ((-.155, "rose"), (-.130, "white"), (.0, "rose"), (.020, "white"), (.140, "white"), (.160, "rose")):
        m.leaf((x, -.138, -D - .055), (x + .006, -.116, -D - .062), .016, "green", bow=.2, small=True)
        m.bloom((x, -.112, -D - .060), .022, p, None, petals=5, turn=(-40, 0, 0), cup=.1, both=False)
    m.marks["radius"] = [.24]
    m.marks["turn"] = [0, -.136, -.110]
    return m


def weather_cats():
    """The two of them on their beam: zero is the pin it turns on; the sunny one on the right (+x is her left)."""
    m = Prop("weather_cats", {"ginger": GINGER, "white": WHITE, "grey": ("8b8f9c", "646877"), "red": RED, "yellow": YELLOW, "dark": DARK, "straw": STRAW, "green": LEAF})
    m.beam([(-.078, .004, .0), (.078, .004, .0)], .024, .007, "dark", across=(0, 0, 1), edge=0, plain=True)
    for s, coat, dress in ((1, "ginger", "red"), (-1, "grey", "yellow")):
        with m.put((.078 * s, .008, 0), turn=(0, 45 * s, 0)):
            m.lathe([(.024, 0), (.025, .006), (.014, .044), (0, .048)], dress, sides=8, crease=50, closed=False)
            m.bead((0, .060, -.002), (.022, .0185, .019), coat, sides=8)
            for e in (-1, 1):
                m.poly([(.006 * e, .074, -.002), (.020 * e, .067, -.002), (.017 * e, .088, -.002), (.012 * e, .072, .006)], [(0, 1, 2), (0, 2, 3), (1, 3, 2)], coat, away=(.012 * e, .070, .001))
                m.spot((.0085 * e, .063, -.0195), .0050, .0065, "dark", up=(.2 * e, 0, -1), along=(1, 0, 0), sides=5, lift=.0015)
                m.cord([(.012 * e, .036, 0), (.024 * e, .024, -.012)], .0048, coat, sides=4, per=1)
            m.spot((0, .056, -.0205), .005, .0035, "red", up=(0, 0, -1), sides=5, lift=.001)
            if s > 0:
                m.lathe([(.028, .074), (.013, .077), (.011, .086), (0, .088)], "straw", at=(0, 0, .002), sides=8, crease=40, closed=False)
                m.lathe([(0, .073), (.028, .074)], "straw", at=(0, 0, .002), sides=8, closed=False)
                m.bloom((.026, .028, -.018), .018, "white", "yellow", petals=5, turn=(-70, 0, 0), cup=.1, both=False)
            else:
                m.cord([(.025, .020, -.014), (.020, .110, -.008)], .0022, "dark", sides=3, per=1)
                m.lathe([(.040, .098), (.026, .112), (0, .120)], lambda b, i: "red" if i % 2 else "white", at=(.018, 0, -.006), sides=8, crease=24, closed=False)
                m.lathe([(0, .108), (.040, .098)], "red", at=(.018, 0, -.006), sides=8, closed=False)
    m.marks["radius"] = [.1]
    return m


MODELS = {
    "prop_balloons": balloons,
    "prop_kite_peg": kite_peg,
    "prop_kite_lying": kite_lying,
    "prop_ball": ball,
    "prop_toy_boat": toy_boat,
    "prop_skittles": skittles,
    "prop_skittle": skittle,
    "prop_skittle_ball": skittle_ball,
    "prop_hoop": hoop,
    "prop_easel": easel,
    "prop_easel_blank": lambda: easel(True),
    "prop_telescope": telescope,
    "prop_treasure_chest": treasure_chest,
    "prop_treasure_chest_lid": treasure_chest_lid,
    "prop_treasure": treasure,
    "prop_map": map_open,
    "prop_map_rolled": map_rolled,
    "prop_globe": globe_stand,
    "prop_globe_ball": globe_ball,
    "prop_chalk": chalk,
    "prop_wind_chimes": wind_chimes,
    "prop_windmill": windmill,
    "prop_windmill_wheel": windmill_wheel,
    "prop_wind_spinner": wind_spinner,
    "prop_spinner_wheel": spinner_wheel,
    "prop_weather_house": weather_house,
    "prop_weather_cats": weather_cats,
}
