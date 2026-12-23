"""The camp and the shore: tents, a kettle, nets, boats, jetties, what lies on a beach, the lamp of a lighthouse."""
import numpy as np

from prop_kit import (BRASS, COFFEE, DARK, DENIM, GINGER, HONEY, IRON, LEAF, LEMON, MOSS, PALE, PINK, PLUM, Prop, RED, ROCK, ROCK2, ROCK3, ROPE, ROSE, SAND, SOIL, STRAW,
                      TURF, WHITE, WILLOW, WOOD, WOOD2, WOOD3, YELLOW, curve, ellipse, heart, smooth, unit)
from props_garden import facing
from props_market import ZINC, fish

DEEP = ("4a3a33", "31262a")            # what one sees inside a tent
WET = ("c8a878", "98794f")
SKY = ("8cc7d6", "5a97ab")
DECK = ("c39a6c", "946d49")
DECK2 = ("b2885d", "866040")
DECK3 = ("cfab7e", "a07b54")


def _peg(m, at, lean, paint="wood"):
    """A tent peg, and what it holds comes from `lean` (a way)."""
    lean = unit(np.asarray(lean, float) * (1, 0, 1)) * .022
    m.cord([np.asarray(at, float) + lean * -1 + (0, .075, 0), np.asarray(at, float) + lean * 1.4 - (0, .03, 0)], [.0105, .0075], paint, sides=5, per=1)


def _paw(m, at, size, paint, up, along):
    """A paw print painted on something."""
    at, up, along = np.asarray(at, float), unit(up), unit(along)
    over = np.cross(up, along)
    m.spot(at - over * size * .16, size * .52, size * .42, paint, up=up, along=along, sides=9, lift=.004)
    for x, y in ((-.36, .16), (-.13, .36), (.13, .36), (.36, .16)):
        m.spot(at + along * x * size + over * y * size, size * .19, size * .25, paint, up=up, along=along, sides=7, lift=.004)


def _facing_out(m, fn, out, nu, nv, paint, **how):
    """`m.sheet`, with its upper side toward `out`."""
    e = .02
    du, dv = (np.asarray(fn(.5 + a, .5 + b), float) - np.asarray(fn(.5 - a, .5 - b), float) for a, b in ((e, 0), (0, e)))
    over = np.dot(np.cross(du, dv), np.asarray(out, float)) < 0
    m.sheet((lambda u, v: fn(1 - u, v)) if over else fn, nu, nv, (lambda i, j: paint(nu - 1 - i, j)) if over and callable(paint) else paint, **how)


def _canvas(m, a, b, c, d, out, sag, paint, under, hem=None, nu=6, nv=4, thick=.010):
    """Canvas between its ridge a-b and the ground c-d (c is under a): it sags away from `out`."""
    a, b, c, d, out = (np.asarray(v, float) for v in (a, b, c, d, out))
    out = unit(out)

    def fn(u, v):
        p = (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v
        return p - out * sag * np.sin(np.pi * u) ** .8 * np.sin(np.pi * v ** .9) + (0, -.018 * np.sin(np.pi * u) * (1 - v), 0)
    _facing_out(m, fn, out, nu, nv, lambda i, j: hem if hem and j == nv - 1 else paint, thick=thick, under=under, crease=70)


# ---- the camp

def tent():
    """A little tent for one cat, with a paw print on its roof; its door is laced, and one corner is turned up."""
    m = Prop("tent", {"cloth": RED, "hem": WHITE, "in": DEEP, "wood": HONEY, "rope": ROPE, "yellow": YELLOW, "patch": DENIM})
    h, w, f, b = 1.02, .60, -.70, .72
    for s in (-1, 1):
        _canvas(m, (0, h, f), (0, h - .02, b), (w * s, .02, f - .05), (w * s, .02, b + .05), (h * s, w, 0), .050, "cloth", "in", "hem")
        for z in (f - .02, b + .02):
            _peg(m, ((w + .05) * s, 0, z), (s, 0, 0))
        _peg(m, ((w + .05) * s, 0, .0), (s, 0, 0))
        up = unit((h * s, w, 0))
        _paw(m, np.array([w * .52 * s, h * .49, .02]) - up * .040, .27, "hem", up, (0, 0, -s))
    # the back, and the front of two halves
    m.poly([(0, h - .02, b - .004), (-w, .02, b + .046), (w, .02, b + .046)], [(0, 1, 2)], "cloth", away=(0, .3, 0))
    m.poly([(0, h, f + .030), (-w, .02, f - .02), (w, .02, f - .02)], [(0, 1, 2)], "in", away=(0, .3, .5))
    left = [(0, h, f), (-w, .02, f - .05), (-.03, .02, f - .058), (.012, .30, f - .044), (.010, .62, f - .025)]
    m.poly(left, [(0, 1, 2, 3, 4)], "cloth", away=(0, .3, 0))
    right = [(0, h, f), (.010, .62, f - .030), (.016, .32, f - .050), (.240, .02, f - .062), (w, .02, f - .05)]
    m.poly(right, [(0, 1, 2, 3, 4)], "cloth", away=(0, .3, 0))
    m.poly([(.016, .32, f - .054), (.240, .02, f - .066), (.235, .30, f - .110)], [(0, 1, 2), (2, 1, 0)], "hem")
    for k in range(4):      # (the laces)
        y = .44 + k * .10
        m.ribbon([(-.030, y, f - .044 + (y - .4) * .055), (.036, y + .040, f - .046 + (y - .4) * .055)], .011, "yellow", up=(0, 0, -1), lift=.006, pointed=False)
    for s in (-1, 1):
        m.ribbon([(0, h - .004, f - .001), ((w - .01) * s, .03, f - .052)], .030, "hem", up=(0, 0, -1), lift=.004, pointed=False)
    # poles with knobs, ropes
    for z, k in ((f - .015, -1), (b + .012, 1)):
        m.cord([(0, -.03, z + .02 * k), (0, h + .075, z)], .0145, "wood", sides=6, per=1)
        m.bead((0, h + .090, z), .026, "yellow", sides=7)
        for s in (-1, 1):
            end = np.array([.36 * s, .045, z + .52 * k])
            m.cord([(0, h + .02, z), end], .0048, "rope", sides=3, per=1, ends=False)
            _peg(m, end - (0, .045, 0), (.5 * s, 0, k))
    # it has been mended
    with m.put((-.385, .335, -.40)):
        up = unit((-h, w, 0))
        side = np.array([0, 0, 1.0])
        over = np.cross(up, side)
        q = [side * a + over * c for a, c in ((-.060, -.055), (.062, -.048), (.055, .058), (-.058, .050))]
        m.poly([p + up * .012 for p in q], [(0, 1, 2, 3)], "patch", away=-up)
        for k in range(8):
            a = k / 8 * 2 * np.pi
            m.spot(side * np.cos(a) * .062 + over * np.sin(a) * .056 + up * .013, .012, .007, "hem", up=up, along=side * np.cos(a) + over * np.sin(a), sides=4, lift=.002)
    m.wonky(.008)
    m.solid_box((0, .40, 0), (.90, .80, 1.46))
    m.marks["radius"] = [1.0]
    return m


def tent_open():
    """A bigger one, open in front: a mat, a sleeping bag, a pillow and a lantern inside. One crawls in and lies down."""
    m = Prop("tent_open", {"cloth": LEMON, "hem": TURF, "in": ("d9c385", "a88f58"), "wood": HONEY, "rope": ROPE, "bag": DENIM, "red": RED, "glass": ("fff0a8", "f0c75e")})
    h, w, f, b = 1.34, .86, -1.02, 1.02
    for s in (-1, 1):
        _canvas(m, (0, h, f - .05), (0, h - .02, b), (w * s, .02, f + .02), (w * s, .02, b + .05), (h * s, w, 0), .070, "cloth", "in", "hem", nu=7)
        for z in (f + .04, 0, b + .02):
            _peg(m, ((w + .05) * s, 0, z), (s, 0, 0))
        # the flaps of the door, tied back like curtains
        def flap(u, v, s=s):
            wide = .30 * (1 - .55 * np.exp(-((v - .60) / .17) ** 2)) * (v ** .75)
            x0 = w * v * s
            return (x0 - wide * u * s, h - (h - .03) * v, f + .012 + .035 * np.sin(u * 9) * v - .02 * u)
        _facing_out(m, flap, (0, .2, -1), 3, 6, "cloth", thick=.008, under="in", crease=60)
        m.hoop((w * .60 * s - .060 * s, h * .405, f + .012), .062, .013, "red", turn=(0, 0, 25 * s), sides=8, round_=4)
        m.ribbon([(0, h - .008, f - .054), ((w - .01) * s, .04, f + .012)], .034, "hem", up=(0, 0, -1), lift=.006, pointed=False)
    _facing_out(m, lambda u, v: ((2 * u - 1) * w * v, h - .02 - (h - .04) * v, b + .046 * v - .035 * np.sin(np.pi * u) * np.sin(np.pi * v)), (0, 0, 1), 4, 3, "cloth", thick=.010, under="in", crease=70)
    # the floor, the mat and the sleeping bag
    m.board((0, .010, .0), (1.52, .020, 1.96), "hem", edge=.006)
    m.sheet(lambda u, v: ((u - .5) * .62, .017 + .068 * np.sin(np.pi * u) ** .5 * (1 + .16 * np.cos(v * 34)) * (np.sin(np.pi * np.clip(v, .01, .99)) ** .25), .84 - v * 1.32), 6, 12, "bag", under=False, rim=False, crease=60, away=(0, -3, 0))
    m.cushion((.40, .26), .085, "red", at=(0, .040, -.500), many=5, under=False)
    m.ribbon([(-.262, .068, -.10), (0, .098, -.13), (.262, .068, -.10)], .040, "cloth", lift=.010, pointed=False, per=3)
    # a lantern hangs from the ridge
    with m.put((0, h - .055, -.20)):
        m.cord([(0, .02, 0), (0, -.12, 0)], .0045, "rope", sides=3, per=1, ends=False)
        m.lathe([(0, -.105), (.036, -.125), (.050, -.140)], "red", sides=8, crease=30, closed=False)
        m.lathe([(.040, -.138), (.046, -.175), (.040, -.215)], "glass", sides=8, crease=50, closed=False)
        m.lathe([(0, -.236), (.048, -.232), (.048, -.216), (.040, -.212)], "red", sides=8, crease=30, closed=False)
    # a book somebody was reading, and boots beside the door
    with m.put((.46, .019, .28), turn=(0, -28, 0)):
        m.board((0, .012, 0), (.15, .022, .20), "red", edge=.004, plain=True)
        m.board((0, .024, 0), (.135, .006, .185), "cloth", edge=0)
    for s in (-1, 1):
        with m.put((-.66 + .060 * s, .020, -.70 + .02 * s), turn=(0, 14 * s, 0)):
            m.lathe([(.040, .0), (.042, .03), (.036, .13), (.040, .135), (.030, .133)], "red", sides=8, closed=False, crease=40)
            m.bead((0, .028, -.050), (.036, .028, .056), "red", sides=7)
    for z, k in ((f - .055, -1), (b + .012, 1)):
        m.cord([(0, h - .10 if k < 0 else -.03, z if k < 0 else z + .02), (0, h + .085, z)], .0165, "wood", sides=6, per=1)
        m.bead((0, h + .10, z), .030, "red", sides=7)
        for s in (-1, 1):
            end = np.array([.62 * s, .045, z + .50 * k])
            m.cord([(0, h + .03, z), end], .0052, "rope", sides=3, per=1, ends=False)
            _peg(m, end - (0, .045, 0), (.5 * s, 0, k))
    for s in (-1, 1):   # (a pole of two legs in front, so that the door is free)
        m.cord([((w - .03) * s, -.03, f + .02), (0, h + .04, f - .05)], .0145, "wood", sides=6, per=1)
    m.wonky(.010)
    m.seat((0, .105, .045), 180)      # (her head is at the door: she looks out, and one sees her face)
    for s in (-1, 1):
        m.solid_box((.74 * s, .28, .02), (.20, .56, 2.0))
    m.solid_box((0, .5, 1.02), (1.3, 1.0, .10))
    m.marks["radius"] = [1.35]
    return m


def tent_tipi():
    """A round one on crossed poles, with a painted band: mountains, a sun and fish."""
    m = Prop("tent_tipi", {"cloth": WHITE, "band": GINGER, "blue": DENIM, "red": RED, "in": DEEP, "wood": WOOD2, "yellow": YELLOW, "rope": ROPE})
    n, R, H = 10, .82, 1.50
    at = lambda a, y, off=0.0: np.array([np.sin(a) * ((R + .0) * (1 - y / 1.66) + off), y, np.cos(a) * ((R + .0) * (1 - y / 1.66) + off)])
    ang = [(k + .5) / n * 2 * np.pi for k in range(n + 1)]
    ys = [.0, .12, .42, .60, 1.05, H]
    door = 4                 # (the face that looks along -Z: from 162 to 198 degrees)
    for k in range(n):
        a0, a1 = ang[k], ang[k + 1]
        if k == door:
            continue
        pts, faces, paints = [], [], []
        for j, y in enumerate(ys):
            pts += [at(a0, y), at((a0 + a1) / 2, y, -.022 * np.sin(np.pi * min(y / H, 1)) - .012), at(a1, y)]
        for j in range(len(ys) - 1):
            for i in (0, 1):
                q = j * 3 + i
                faces.append((q, q + 1, q + 4, q + 3))
                paints.append(("blue", "cloth", "band", "cloth", "cloth")[j])
        m.poly(pts, faces, paints, 25, away=(0, .5, 0))
        m.poly(pts, faces, "in", 25, away=np.array([np.sin((a0 + a1) / 2), .3, np.cos((a0 + a1) / 2)]) * 5) if k in (door - 5, door + 5, door - 4, door + 4) else None
        # mountains on the band
        q = lambda u, y: at(a0, y, .003) * (1 - u) + at(a1, y, .003) * u
        out = unit(at((a0 + a1) / 2, .5) * (1, 0, 1) + (0, .4, 0))
        m.poly([q(.06, .43), q(.50, .43), q(.28, .585)], [(0, 1, 2)], "red", away=-out * 9)
        m.poly([q(.50, .43), q(.94, .43), q(.72, .560)], [(0, 1, 2)], "yellow", away=-out * 9)
    # the door: dark inside, one half of the cloth folded out
    a0, a1 = ang[door], ang[door + 1]
    m.poly([at(a0, 0, -.05), at(a1, 0, -.05), at(a1, .98, -.05), at(a0, .98, -.05)], [(0, 1, 2, 3)], "in", away=(0, .4, 0))
    m.poly([at(a0, .98), at((a0 + a1) / 2, .98), at(a1, .98), at(a1, H), at((a0 + a1) / 2, H), at(a0, H)], [(0, 1, 4, 5), (1, 2, 3, 4)], "cloth", away=(0, .8, 0))
    mid = (a0 + a1) / 2
    m.poly([at(a1, .98, .002), at(mid - .06, .98, .004), at(a1 + .05, .02, .10), at(a1, .02, .004)], [(0, 1, 2, 3), (3, 2, 1, 0)], "band")
    m.poly([at(a0, .98, .002), at(mid + .02, .98, .004), at(a0 + .08, .02, .05), at(a0, .02, .004)], [(0, 1, 2, 3), (3, 2, 1, 0)], "band")
    for k in range(6):
        a = k / 6 * 2 * np.pi + .3
        m.cord([at(a, .02, .004), at(a, 1.0, -.012), (-np.sin(a) * .16, 1.93 + .05 * (k % 3), -np.cos(a) * .16)], [.018, .016, .012], "wood", sides=5, per=1)
    m.cord([(np.sin(b) * .096, H + .02 + .012 * np.sin(b * 2), np.cos(b) * .096) for b in np.linspace(0, 2 * np.pi, 9)], .017, "rope", sides=5, per=1, ends=False)
    for s in (-1, 1):   # (two ribbons in the wind)
        with m.wind(1.86, .30, .9):
            m.thin([(.13 * s, 1.88, .05), (.15 * s, 1.90, .06), (.24 * s, 1.72, .10), (.21 * s, 1.70, .08), (.27 * s, 1.60, .10)], [(0, 1, 2, 3), (3, 2, 4)], "red" if s < 0 else "yellow", up=(0, .2, -1))
    m.wonky(.010)
    m.solid_post((0, 0, 0), .70, 1.1)
    m.marks["radius"] = [.95]
    return m


def sleeping_bag():
    """Quilted, with a corner turned back and a pillow: one lies down on it."""
    m = Prop("sleeping_bag", {"cloth": TURF, "in": ROSE, "pillow": WHITE, "zip": YELLOW, "band": LEMON})
    rows, n = 14, 8

    def at(t, a, off=0.0):
        """A place on it: t from the feet to the neck, a from its right edge (0) over the top to the left (pi)."""
        j = t * rows
        wide = .275 * (1 - .42 * max(1 - t / .30, 0) ** 2) * (1 if t < .94 else .97)
        ridge = abs((j + 1) % 2 - 1)            # (1 on every second row, 0 between)
        high = (.074 + .030 * ridge) * (1 - .45 * max(1 - min(j, rows - j), 0))
        return np.array([-np.cos(a) * (wide * (1 + .02 * ridge) + off), .006 + np.sin(a) ** .62 * (high + off), -.66 + 1.12 * t])
    pts = [at(j / rows, i / n * np.pi) for j in range(rows + 1) for i in range(n + 1)]
    faces = []
    for j in range(rows):
        for i in range(n):
            a = j * (n + 1) + i
            faces.append((a, a + n + 1, a + n + 2, a + 1))
    over = lambda j, i: (j + .5) / rows > .995 - .375 * max((i + .5) / n - .40, 0) / .57 if (i + .5) / n > .40 else False
    m.poly(pts, faces, ["in" if over(j, i) else "cloth" for j in range(rows) for i in range(n)], 60, away=(0, -3, -.1))
    m.poly(pts[:n + 1], [tuple(range(n + 1))], "cloth", away=(0, .05, 0))
    m.poly(pts[-n - 1:], [tuple(range(n + 1))], "in", away=(0, .05, 0))
    # a band across it, the zip along its side
    for t0, t1 in ((3 / rows, 4 / rows),):
        q = [at(t, i / n * np.pi, .004) for t in (t0, (t0 + t1) / 2, t1) for i in range(n + 1)]
        m.poly(q, [(j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1) for j in (0, 1) for i in range(n)], "band", 60, away=(0, -3, 0))
    m.cord([at(t, np.pi * .90, .004) for t in np.linspace(.10, .64, 9)], .0055, "zip", sides=4, per=1)
    # the corner that is turned back shows its warm lining, and so does what was under it
    A, C, D = np.array([.995, .40]), np.array([.62, .97]), np.array([.66, .43])

    def flap(u, v):
        t, a = (A * (1 - u) + C * u) * (1 - v) + D * v
        return at(t, a * np.pi, .012 + .016 * np.sin(np.pi * min(v * 1.5, 1)) + .008 * v)
    m.sheet(flap, 5, 4, "in", thick=-.012, under=False, rim=False, crease=70, away=(-.05, -5, 0))
    m.cord([flap(0, v) for v in (0, .33, .66, 1)] + [flap(1, v) for v in (.66, .33, 0)], .0065, "zip", sides=4, per=1)
    m.cushion((.38, .25), .090, "pillow", at=(0, .006, .575), many=5, under=False)
    m.wonky(.006)
    m.seat((0, .098, -.02), 0)
    m.marks["radius"] = [.55]
    return m


def sleeping_bag_rolled():
    m = Prop("sleeping_bag_rolled", {"cloth": TURF, "in": ROSE, "strap": COFFEE, "zip": YELLOW})
    prof = [(.045, -.205), (.098, -.200), (.112, -.168), (.112, -.120), (.098, -.104), (.112, -.088), (.115, 0), (.112, .088), (.098, .104), (.112, .120), (.112, .168), (.098, .200), (.045, .205)]
    m.lathe(prof, "cloth", at=(0, .108, 0), turn=(0, 0, 90), sides=12, crease=50, closed=False)
    for s in (-1, 1):
        spiral = [(.206 * s, .108 + np.cos(t) * q, np.sin(t) * q) for t, q in ((k * .75, .012 + .0042 * k) for k in range(20))]
        m.lathe([(.100, 0), (0, .004)], "in", at=(.200 * s, .108, 0), turn=(0, 0, -90 * s), sides=12, closed=False)
        m.ribbon(spiral, .010, "cloth", up=(s, 0, 0), lift=.003)
        m.lathe([(.1005, -.011), (.1040, -.010), (.1040, .010), (.1005, .011)], "strap", at=(.104 * s, .108, 0), turn=(0, 0, 90), sides=12, crease=30, closed=False)
        m.board((.104 * s, .150, -.098), (.030, .026, .010), "zip", turn=(-30, 0, 0), edge=0)
    m.wonky(.004)
    m.marks["radius"] = [.22]
    return m


def backpack():
    """Packed for a long way: a blanket on top, a cup that dangles, a badge with a cat."""
    m = Prop("backpack", {"cloth": GINGER, "flap": WOOD3, "strap": COFFEE, "roll": WILLOW, "white": WHITE, "red": RED, "brass": BRASS, "dark": DARK}, cell=.0105, tris=620)
    m.slab((0, .185, 0), (.290, .350, .165), "cloth", soft=.055)
    m.ball((0, .10, -.055), (.135, .095, .070), "cloth", melt=.04)
    for s in (-1, 1):
        m.slab((.165 * s, .115, .005), (.075, .150, .110), "cloth", soft=.030, melt=.012)
        m.slab((.165 * s, .200, .004), (.085, .040, .122), "flap", soft=.016, melt=.004)
    m.slab((0, .098, -.108), (.185, .130, .060), "cloth", soft=.026, melt=.012)
    m.slab((0, .345, -.004), (.300, .060, .185), "flap", soft=.028, melt=.006)
    m.slab((0, .275, -.090), (.262, .150, .026), "flap", soft=.012, melt=.010)
    # the blanket on top
    m.lathe([(.020, -.205), (.056, -.200), (.066, -.180), (.064, 0), (.066, .180), (.056, .200), (.020, .205)], "roll", at=(0, .430, .006), turn=(0, 0, 90), sides=10, crease=45, closed=False)
    for s in (-1, 1):
        m.lathe([(.056, 0), (0, .004)], "white", at=(.2005 * s, .430, .006), turn=(0, 0, -90 * s), sides=10, closed=False)
        m.lathe([(.0665, -.010), (.0695, 0), (.0665, .010)], "strap", at=(.105 * s, .430, .006), turn=(0, 0, 90), sides=10, closed=False)
        # straps that close the flap, and the ones for its shoulders
        m.beam([(.075 * s, .368, -.080), (.075 * s, .300, -.112), (.075 * s, .175, -.146)], .024, .007, "strap", across=(1, 0, 0), edge=0, plain=True)
        m.board((.075 * s, .205, -.146), (.036, .032, .010), "brass", edge=0, turn=(-14, 0, 0))
        m.cord([(.070 * s, .335, .085), (.090 * s, .300, .140), (.095 * s, .160, .150), (.100 * s, .045, .090)], .0125, "strap", sides=5, per=2)
    # the badge
    with m.put((0, .290, -.1045), turn=(0, 180, 0)):
        m.lathe([(.040, 0), (.040, .005), (0, .006)], "white", turn=(90, 0, 0), sides=12, crease=30, closed=False)
        m.spot((0, -.006, .0062), .058, .044, "red", up=(0, 0, 1), along=(1, 0, 0), sides=10, lift=.001)
        for s in (-1, 1):
            m.poly([(.006 * s, .012, .0075), (.026 * s, .000, .0075), (.0225 * s, .029, .0075)], [(0, 1, 2)], "red", away=(0, 0, -1))
            m.spot((.011 * s, -.002, .0076), .0065, .0085, "white", up=(0, 0, 1), along=(1, 0, 0), sides=6, lift=.001)
    # the cup
    with m.put((-.232, .185, -.030), turn=(12, 25, 0)):
        m.lathe([(.026, 0), (.030, .006), (.031, .052), (.027, .052), (.024, .010), (0, .010)], lambda b, i: "white" if b < 2 else "dark", sides=9, crease=36, closed=False)
        m.cord([(.030, .042, 0), (.052, .036, 0), (.048, .012, 0), (.029, .012, 0)], .0050, "white", sides=4, per=2)
    m.cord([(-.205, .232, -.010), (-.200, .215, -.020)], .004, "strap", sides=3, per=1)
    m.solid_box((0, .20, 0), (.34, .40, .22))
    m.marks["radius"] = [.3]
    return m


def kettle_tripod():
    """A sooty kettle on three poles. It stands over a campfire (campfire.gd): 0.62 m to each foot, the kettle hangs 0.45 m up."""
    m = Prop("kettle_tripod", {"wood": WOOD2, "rope": ROPE, "iron": IRON, "black": ("4b4a50", "323138"), "speck": ("8f8d92", "66646c"), "red": RED})
    for k in range(3):
        a = k / 3 * 2 * np.pi + np.pi + .52
        d = np.array([np.sin(a), 0, np.cos(a)])
        m.cord([d * .62 - (0, .03, 0), d * .30 + (0, .60, 0), d * -.075 + (0, 1.30 + .03 * k, 0)], [.019, .017, .013], "wood", sides=6, per=1)
    for y, r in ((1.145, .036), (1.168, .032)):
        m.lathe([(r - .003, y - .012), (r + .006, y), (r - .003, y + .012)], "rope", sides=8, closed=False, crease=60)
    m.cord([(0, 1.14, 0), (.004, .92, .002), (0, .742, 0)], .0050, "iron", sides=4, per=1, ends=False)
    for k in range(5):
        m.hoop((0, 1.08 - k * .070, 0), .016, .0045, "iron", turn=(90, 90 * (k % 2), 0), sides=6, round_=3)
    with m.put((0, .420, 0), turn=(0, 24, 3)):
        m.lathe([(0, .004), (.098, .004), (.122, .030), (.126, .075), (.108, .130), (.078, .152), (.074, .160)], "black", sides=14, crease=44, closed=False)
        m.lathe([(.082, .156), (.080, .168), (.036, .186), (.012, .190), (.012, .200), (.020, .206), (.018, .218), (0, .222)], lambda b, i: "red" if b > 3 else "black", sides=12, crease=40, closed=False)
        m.cord([(0, .055, -.112), (0, .078, -.165), (0, .135, -.198), (0, .152, -.224)], [.030, .023, .016, .0135], "black", sides=7, per=1)
        m.cord([(-.110, .125, 0), (-.128, .205, 0), (-.070, .292, 0), (0, .318, 0), (.070, .292, 0), (.128, .205, 0), (.110, .125, 0)], .0070, "iron", sides=5, per=1)
        for k in range(16):     # (enamel with white specks)
            a, y = k * 2.4, .026 + .092 * ((k * .381) % 1)
            r = float(np.interp(y, [.004, .030, .075, .130], [.098, .122, .126, .108]))
            m.spot((np.sin(a) * r, y, np.cos(a) * r), .0085, .0085, "speck", up=(np.sin(a), .1, np.cos(a)), sides=4, lift=.003)
    m.wonky(.004)
    m.marks["radius"] = [.68]
    for k in range(3):
        a = k / 3 * 2 * np.pi + np.pi + .52
        m.solid_post((np.sin(a) * .58, 0, np.cos(a) * .58), .05, .4)
    return m


def fire_ring():
    """Stones round a place for a fire that has burnt down; for a burning one put campfire.gd in the middle and leave this out."""
    m = Prop("fire_ring", {"rock": ROCK, "rock2": ROCK2, "rock3": ROCK3, "ash": ("b9b4a4", "8b8677"), "coal": ("4a4144", "2f292d"), "wood": WOOD, "end": PALE})
    rng = m.rng
    m.lathe([(.40, .012), (.24, .030), (0, .040)], "ash", sides=12, closed=False, crease=60, folds=4, deep=[.05, .08, 0])
    for k in range(10):
        a = k / 10 * 2 * np.pi + rng.uniform(-.08, .08)
        r = rng.uniform(.085, .112)
        q = .465 + rng.uniform(-.015, .02)
        m.pebble((np.sin(a) * q, r * .48, np.cos(a) * q), (r * 1.10, r * rng.uniform(.72, .95), r), ("rock", "rock2", "rock3")[k % 3], sides=7)
    for a, lift, long in ((.4, .070, .29), (1.6, .088, .27), (2.7, .105, .25)):
        d = np.array([np.sin(a), 0, np.cos(a)])
        m.log(d * -long + (0, lift - .03, 0), d * long + (0, lift + .02, 0), .042, "coal", "coal", "coal", thin=.036, sides=7, seg=2)
        m.log(d * (long + .001) + (0, lift + .0205, 0), d * (long + .11) + (0, lift + .028, 0), .040, "wood", "wood", "end", thin=.040, sides=7, seg=1)
    m.wonky(.005)
    m.solid_post((0, 0, 0), .52, .12)
    m.marks["radius"] = [.6]
    return m


def chopping_block():
    """A block, split logs round it and chips on the ground. (The axe is in the shed.)"""
    m = Prop("chopping_block", {"bark": WOOD3, "bark2": DARK, "end": PALE, "ring": ("c0905c", "936a41"), "split": ("e4bd87", "b98b58"), "moss": MOSS})
    rng = m.rng
    m.log((-.16, -.02, .10), (-.155, .335, .10), .185, "bark", "bark2", "end", ring="ring", thin=.172, sides=13, seg=2, rough=.06)
    for k in range(5):      # (cuts in its top)
        a = rng.uniform(0, 3)
        c = np.array([-.155 + rng.uniform(-.07, .07), .3365, .10 + rng.uniform(-.07, .07)])
        m.ribbon([c - (np.sin(a) * .05, 0, np.cos(a) * .05), c + (np.sin(a) * .05, 0, np.cos(a) * .05)], .010, "bark2", lift=.004)
    for a in (.5, 3.4):
        m.cord([(-.158 + np.sin(a) * .15, .06, .10 + np.cos(a) * .15), (-.158 + np.sin(a) * .235, -.02, .10 + np.cos(a) * .235)], [.06, .03], "bark", sides=6, per=1)

    def quarter(at, turn, long=.30, r=.085):
        """A quarter of a log lying along x, its bark up."""
        with m.put(at, turn):
            ang = np.linspace(np.radians(45), np.radians(135), 5)
            arc = [(np.sin(b - np.pi / 2) * r, np.cos(b - np.pi / 2) * r) for b in ang]
            pts = [(x, y, z) for x in (-long / 2, long / 2) for z, y in [(0, 0)] + arc]
            n = len(arc) + 1
            faces = [(i, i + 1, i + 1 + n, i + n) for i in range(1, n - 1)]
            m.poly(pts, faces, "bark", 40, away=(0, 0, 0))
            m.poly(pts, [(0, 1, 1 + n, n), (0, n - 1, 2 * n - 1, n)], "split", 20, away=(0, r * .6, 0))
            for e, s in ((0, -1), (n, 1)):
                m.poly(pts, [tuple(e + i for i in range(n))], "end", away=(0, r * .5, 0))
    for at, turn in (((.20, .062, -.06), (180, 20, 0)), ((.30, .0, .13), (0, -14, 0)), ((.26, .064, .16), (64, 8, 0)), ((.12, .0, -.24), (0, 62, 0)), ((-.13, .345, .09), (0, 35, 0)), ((-.36, .0, -.16), (0, 100, 0)), ((.30, .098, .03), (0, 30, 5))):
        quarter(at, turn, long=rng.uniform(.26, .31), r=rng.uniform(.076, .090))
    for k in range(12):
        a, q = k * 2.4, .28 + .24 * ((k * .381) % 1)
        c = np.array([-.16 + np.sin(a) * q, .006, .02 + np.cos(a) * q * .8])
        d = np.array([rng.normal(), 0, rng.normal()])
        m.leaf(c - unit(d) * .02, c + unit(d) * .024 + (0, .008, 0), .022, "split", bow=.2, small=True, both=False)
    m.pebble((-.30, .06, .06), (.035, .05, .06), "moss", sides=6)
    m.wonky(.004)
    m.solid_post((-.155, 0, .10), .18, .34)
    m.solid_box((.24, .08, .05), (.34, .16, .30))
    m.marks["radius"] = [.5]
    return m


# ---- nets, floats, oars

def net_rack():
    """A net hung up to dry, with floats of cork; it has caught a boot."""
    m = Prop("net_rack", {"wood": WOOD2, "wood2": WOOD, "net": ("5f9a8d", "417268"), "cork": GINGER, "red": RED, "white": WHITE, "boot": YELLOW, "dark": COFFEE})
    rng = m.rng
    W = .88
    for s in (-1, 1):
        m.log((W * s, -.05, .02), (W * s * 1.01, 1.12, 0), .036, "wood", "wood", "wood2", thin=.028, sides=6, seg=2)
        for k in (-1, 1):   # (the fork it lies in)
            m.cord([(W * s * 1.01, 1.08, 0), (W * s * 1.01, 1.22, .055 * k)], [.026, .017], "wood", sides=5, per=1)
        m.cord([(W * s, .03, .30), (W * s, .62, .02)], .019, "wood2", sides=5, per=1)
    m.cord([(-W - .16, 1.165, 0), (0, 1.140, 0), (W + .14, 1.170, 0)], .024, "wood2", sides=6, per=2)

    def at(u, v):
        """A place on the net: u along the rack, v down over its front."""
        hang = 1.140 + .018 * (2 * u - 1) ** 2 - .030
        x = (u - .5) * 2 * (W - .05)
        swag = .055 * abs(np.sin(u * np.pi * 3)) * (1 - v)
        y = hang - swag - (.78 + .06 * np.sin(u * np.pi * 2.6)) * v
        z = -.030 - .20 * v ** 1.6 + .030 * np.sin(u * np.pi * 6 + .5) * v
        return np.array([x, y, z])
    N, M = 15, 6
    for way in (-1, 1):
        for k in range(-M, N + 1):
            line = []
            for j in range(M + 1):
                i = k + j if way > 0 else N - (k + j)
                if 0 <= i <= N:
                    line.append(at(i / N, j / M))
            if len(line) > 1:
                pts = []
                for p in line:
                    pts += [p + (-.0035, 0, 0), p + (.0035, 0, 0)]
                faces = [(2 * q, 2 * q + 1, 2 * q + 3, 2 * q + 2) for q in range(len(line) - 1)]
                m.poly(pts, faces + [f[::-1] for f in faces], "net", 80)
    m.cord([at(u, 0) for u in np.linspace(0, 1, 13)], .0065, "net", sides=4, per=1, ends=False)
    m.cord([at(u, 1) for u in np.linspace(0, 1, 13)], .0075, "net", sides=4, per=1, ends=False)
    for k in range(7):
        p = at((k + .5) / 7, 1.0)
        m.lathe([(.010, -.030), (.026, -.016), (.026, .016), (.010, .030)], ("cork", "red", "cork", "white", "cork", "red", "cork")[k], at=p, turn=(0, 0, 90 + rng.uniform(-14, 14)), sides=7, crease=50)
    # the boot
    with m.put(tuple(at(.70, .62) + np.array([0, -.02, -.045])), turn=(0, 62, 28), scale=1.1):
        m.lathe([(.032, -.02), (.034, .02), (.030, .10), (.034, .108), (.026, .106)], "boot", sides=8, closed=False, crease=40)
        m.bead((0, .0, -.038), (.030, .024, .050), "boot", sides=7)
        m.board((0, -.024, -.020), (.054, .010, .104), "dark", edge=0)
    m.wonky(.006)
    m.solid_box((0, .55, -.02), (1.80, 1.1, .20))
    m.marks["radius"] = [1.0]
    return m


def fish_trap():
    """A trap plaited of laths and net, for fish that can find their way out again."""
    m = Prop("fish_trap", {"wood": HONEY, "wood2": WOOD2, "net": ("5f9a8d", "417268"), "rope": ROPE, "red": RED, "white": WHITE})
    L, R = .34, .215
    # three hoops of bent wood on a floor of laths
    for x in (-L, 0, L):
        m.cord([(x, .02, -R), (x, .15, -R * .98), (x, .27, -R * .60), (x, .315, 0), (x, .27, R * .60), (x, .15, R * .98), (x, .02, R)], .0125, "wood", sides=5, per=1)
        m.beam([(x, .018, -R - .01), (x, .018, R + .01)], .036, .020, "wood2", edge=0, plain=True)
    for k in range(4):
        m.beam([(-L - .03, .036, -R + .055 + k * .107), (L + .03, .036, -R + .055 + k * .107)], .036, .014, "wood", edge=0, plain=True)
    ring = [(np.cos(a) * R * 1.03, .02 + np.sin(a) * .305) for a in np.linspace(np.radians(6), np.radians(174), 8)]
    for k, (z, y) in enumerate(ring):
        m.beam([(-L - .03, y, z), (L + .03, y, z)], .024, .012, "wood" if k % 3 else "wood2", across=(0, -z, y - .02), edge=0, plain=True)
    # the net at both ends, with a hole to swim in
    for s in (-1, 1):
        hub = np.array([(L - .15) * s, .150, 0])
        pts = [np.array([L * s, .02 + np.sin(a) * .300, np.cos(a) * R]) for a in np.linspace(np.radians(4), np.radians(176), 8)]
        pts += [np.array([L * s, .035, z]) for z in (-.12, 0, .12)]
        ins = [hub + np.array([0, (p[1] - .15) * .34, p[2] * .34]) for p in pts]
        for p, q in zip(pts, ins):
            m.poly([p + (0, .003, .003), p - (0, .003, .003), q - (0, .002, .002), q + (0, .002, .002)], [(0, 1, 2, 3), (3, 2, 1, 0)], "net")
        for t in (.33, .66, 1.0):
            loop = [p * (1 - t) + q * t for p, q in zip(pts, ins)]
            loop.append(loop[0])
            for a, b in zip(loop, loop[1:]):
                w = unit(np.cross(b - a, (1, 0, 0))) * (.0030 if t < 1 else .0065)
                m.poly([a + w, a - w, b - w, b + w], [(0, 1, 2, 3), (3, 2, 1, 0)], "net" if t < 1 else "wood2")
    # its rope, and the float that tells whose it is
    m.cord([(0, .325, 0), (.10, .345, -.10), (.20, .20, -.26), (.32, .012, -.31), (.40, .012, -.22)], .0085, "rope", sides=5, per=2)
    m.lathe([(0, -.060), (.030, -.052), (.046, 0, "white"), (.040, .026, "red"), (.026, .050), (0, .056)], "red", at=(.45, .046, -.19), turn=(0, 30, 78), sides=9, crease=50, closed=False)
    m.wonky(.004)
    m.solid_box((0, .15, 0), (.70, .30, .42))
    m.marks["radius"] = [.5]
    return m


def buoy():
    """It floats: zero is the waterline. A bell hangs in it, and a gull has found the best seat of the lake."""
    m = Prop("buoy", {"red": RED, "white": WHITE, "iron": IRON, "brass": BRASS, "grey": ("b4bcc0", "858f96"), "beak": YELLOW, "dark": DARK, "weed": MOSS})
    m.lathe([(0, -.24), (.16, -.22), (.27, -.10), (.300, .0, "white"), (.292, .070, "red"), (.250, .140), (.150, .185), (0, .195)], "red", sides=16, crease=42, closed=False)
    m.lathe([(.302, -.020), (.306, -.004), (.300, .010)], "weed", sides=16, closed=False)
    for k in range(4):
        a = k / 4 * 2 * np.pi + .785
        d = np.array([np.sin(a), 0, np.cos(a)])
        m.cord([d * .165 + (0, .165, 0), d * .090 + (0, .62, 0)], .0125, "iron", sides=5, per=1)
    m.hoop((0, .42, 0), .120, .0085, "iron", sides=10, round_=4)
    m.lathe([(.125, .600), (.135, .620), (.120, .640), (.050, .700), (0, .712)], "red", sides=10, crease=36, closed=False)
    m.lathe([(0, .605), (.125, .600)], "iron", sides=10, closed=False)
    m.lathe([(.008, .612), (.010, .588), (.030, .580), (.042, .530), (.050, .478), (.060, .462), (.052, .462), (.036, .500), (0, .520)], "brass", sides=10, crease=40, closed=False)
    m.bead((0, .458, 0), .016, "dark", sides=6)
    with m.put((0, .705, 0), turn=(0, 28, 0), scale=1.85):
        m.bead((0, .062, .010), (.034, .034, .060), "white", sides=8)
        m.bead((0, .108, -.036), (.0235, .0225, .0260), "white", sides=8)
        for s in (-1, 1):
            m.poly([(.022 * s, .086, -.030), (.040 * s, .064, .010), (.026 * s, .062, .092), (.016 * s, .080, .050)], [(0, 1, 2, 3), (3, 2, 1, 0)], "grey")
            m.spot((.0195 * s, .113, -.046), .0070, .0080, "dark", up=(.85 * s, .2, -.4), sides=5, lift=.002)
            m.poly([(.012 * s - .003, .034, .004), (.012 * s + .003, .034, .004), (.012 * s, 0, -.002)], [(0, 1, 2), (2, 1, 0)], "beak")
        m.poly([(-.0065, .109, -.058), (.0065, .109, -.058), (0, .100, -.058), (0, .101, -.092)], [(0, 1, 3), (1, 2, 3), (2, 0, 3)], "beak", 20, away=(0, .1, 0))
        m.poly([(-.012, .070, .060), (.012, .070, .060), (.016, .076, .100), (-.016, .076, .100)], [(0, 1, 2, 3), (3, 2, 1, 0)], "white")
    m.wonky(.003)
    m.solid_post((0, -.25, 0), .30, .95)
    m.marks["radius"] = [.32]
    return m


def buoys():
    """Floats of all colours on a rope, for a wall: zero is the nail they hang from; they reach .78 down."""
    m = Prop("buoys", {"red": RED, "white": WHITE, "yellow": YELLOW, "blue": DENIM, "green": LEAF, "rope": ROPE, "iron": IRON}).grown(1.25)
    m.lathe([(.010, -.05), (.012, .012), (0, .016)], "iron", turn=(-90, 0, 0), sides=6, closed=False)
    for x, y, z, a, one, two, long in ((-.095, -.30, -.062, 7, "red", "white", .125), (.080, -.34, -.066, -6, "blue", "yellow", .125), (-.010, -.46, -.072, 2, "yellow", "red", .130), (-.115, -.545, -.060, 9, "white", "green", .110), (.105, -.555, -.062, -10, "red", "yellow", .115)):
        m.cord([(0, -.004, -.018), (x * .55, y * .45, -.030), (x, y + long * .55, z)], .0060, "rope", sides=4, per=2, ends=False)
        with m.put((x, y, z), turn=(0, 0, a)):
            m.lathe([(0, -long * .62), (.018, -long * .56), (.050, -long * .20), (.052, .0, two), (.050, long * .16, one), (.030, long * .44), (.010, long * .56), (0, long * .58)], one, sides=9, crease=50, closed=False)
    m.marks["radius"] = [.2]
    return m


def _ring(m, at, turn, r=.235, thick=.062, one="red", two="white", rope="rope"):
    """A lifebuoy lying flat round y."""
    with m.put(at, turn):
        n, k = 20, 8
        pts, faces, paints = [], [], []
        for i in range(n):
            a = (i + .5) / n * 2 * np.pi
            o = np.array([np.sin(a), 0, np.cos(a)])
            for j in range(k):
                b = j / k * 2 * np.pi
                pts.append(o * (r + np.cos(b) * thick) + (0, np.sin(b) * thick * .82, 0))
        for i in range(n):
            for j in range(k):
                q = ((i + 1) % n) * k
                faces.append((i * k + j, q + j, q + (j + 1) % k, i * k + (j + 1) % k))
                paints.append(two if (i + 1) % 5 == 0 else one)
        m.poly(pts, faces, paints, 75, closed=True)
        for q in range(4):  # a rope from band to band
            a0 = (q * 5 + 4.5 + .5) / n * 2 * np.pi
            line = [(np.sin(a0 + t * np.pi / 2) * (r + thick * (1.02 + .55 * np.sin(np.pi * t))), .012, np.cos(a0 + t * np.pi / 2) * (r + thick * (1.02 + .55 * np.sin(np.pi * t)))) for t in np.linspace(0, 1, 6)]
            m.cord(line, .0070, rope, sides=4, per=1)


def life_ring():
    """For a wall: zero is the middle of its back."""
    m = Prop("life_ring", {"red": RED, "white": WHITE, "rope": ROPE})
    _ring(m, (0, 0, -.052), (90, 0, 0))
    m.marks["radius"] = [.3]
    return m


def life_ring_post():
    """On its post, with a coil of rope."""
    m = Prop("life_ring_post", {"red": RED, "white": WHITE, "rope": ROPE, "wood": WOOD2, "wood2": WOOD})
    m.beam([(0, -.05, .03), (0, 1.42, .03)], .085, .070, "wood", across=(1, 0, 0), edge=.012, plain=True)
    m.poly([(-.055, 1.40, -.018), (.055, 1.40, -.018), (.055, 1.40, .080), (-.055, 1.40, .080), (0, 1.475, .03)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (3, 2, 1, 0)], "red", away=(0, 1.42, .03))
    m.board((0, 1.03, -.012), (.42, .42, .022), "white", edge=.008, plain=True)
    _ring(m, (0, 1.02, -.076), (90, 0, 0))
    m.cord([(0, 1.24, -.02), (0, 1.27, -.085), (0, 1.245, -.130)], .012, "wood2", sides=5, per=2)
    for k in range(4):
        m.hoop((.002 * k, .600 - .006 * k, -.036 - .016 * k), .088 - .004 * k, .0095, "rope", turn=(90 + 6 * (k % 2), 0, 5 * k), sides=10, round_=4)
    m.lathe([(.010, 0), (.012, .090), (0, .094)], "wood2", at=(0, .672, 0), turn=(-90, 0, 0), sides=6, closed=False)
    m.wonky(.004)
    m.solid_box((0, .65, 0), (.30, 1.3, .16))
    m.marks["radius"] = [.35]
    m.marks["tall"] = [1]
    return m


def _oar(m, wood="wood", red="red", white="white", dark="dark", blade=1.0):
    """An oar along z: its zero is where it lies in the rowlock, its blade toward -Z; .92 m out, .46 m in."""
    m.cord([(0, 0, .30), (0, 0, 0), (0, 0, -.62)], [.0165, .0185, .0145], wood, sides=6, per=1)
    m.cord([(0, 0, .285), (0, 0, .46)], [.0135, .0145], dark, sides=6, per=1)
    m.lathe([(.0200, -.055), (.0225, -.050), (.0225, .050), (.0200, .055)], dark, turn=(90, 0, 0), sides=7, crease=40, closed=False)
    out = [(-.013, -.56), (.013, -.56), (.056 * blade, -.70), (.062 * blade, -.88), (.044 * blade, -.925), (-.044 * blade, -.925), (-.062 * blade, -.88), (-.056 * blade, -.70)]
    with m.put(turn=(-90, 0, 0)):
        m.cut([(x, -z) for x, z in out], .014, wood, edge=.004)
        m.cut([(-.0635 * blade, .815), (.0635 * blade, .815), (.0632 * blade, .865), (-.0632 * blade, .865)], .017, red, edge=.002)
        m.cut([(-.0605 * blade, .765), (.0605 * blade, .765), (.0635 * blade, .815), (-.0635 * blade, .815)], .0165, white, edge=.002)


OAR = {"wood": HONEY, "red": RED, "white": WHITE, "dark": COFFEE}


def oar():
    """One oar, for a hand or a rowlock: zero is where it lies in the rowlock, the blade is .92 m away along -Z."""
    m = Prop("oar", dict(OAR))
    _oar(m)
    m.marks["radius"] = [.2]
    return m


def oars():
    """Two that lean on a wall, crossed (the wall is behind them, along +Z)."""
    m = Prop("oars", dict(OAR))
    for s, z in ((-1, 0), (1, -.042)):
        with m.put((.17 * s, 0, z - .12), turn=(11, 0, 14 * s)):
            with m.put((0, .455, 0), turn=(90, 0, 0)):
                _oar(m)
    m.marks["radius"] = [.35]
    return m


# ---- boats

def _hull(m, long, wide, high, strakes, inside, trim, bow=.30, stern=None, stations=9, full=.55, lift=.24, rise=.10):
    """The skin of a boat whose bow looks along -Z: `strakes` = its boards from the keel up, one paint each. `stern`: how wide its flat
    stern is, against `wide` (None: it is pointed at both ends). Gives side(t, q): the place t from the bow (0) to the stern (1), q from the
    keel (0) to the edge (1), on its left side seen from the front (x > 0)."""
    def half(t):
        if stern is None:
            return wide / 2 * max(1 - abs(2 * t - 1) ** 2.4, 0) ** .72
        if t < .60:
            return wide / 2 * max(1 - (1 - t / .60) ** 2.3, 0) ** .82
        return wide / 2 * (1 - (1 - stern) * ((t - .60) / .40) ** 1.8)

    def top(t):
        e = max(1 - t / .5, 0) ** 2.0 * lift + max((t - .5) / .5, 0) ** 2.0 * (lift if stern is None else rise)
        return high * (1 + e)

    def keel(t):
        k = high * .62 * max(1 - t / .20, 0) ** 2
        if stern is None:
            k = max(k, high * .62 * max(1 - (1 - t) / .20, 0) ** 2)
        else:
            k = max(k, high * .20 * max((t - .72) / .28, 0) ** 1.6)
        return k + .012

    def side(t, q, off=0.0):
        w, y0, y1 = half(t), keel(t), top(t)
        x = w * (q ** full)
        y = y0 + (y1 - y0) * q ** 1.30
        z = (t - .5) * long - (.0 if stern is None else .05 * long * max(t - .8, 0) * q)
        rake = bow * high * (q - .45) * (max(1 - t / .22, 0) ** 1.4)       # (the stem leans forward)
        z -= rake
        if stern is None:
            z += bow * high * (q - .45) * (max(1 - (1 - t) / .22, 0) ** 1.4)
        n = unit(np.array([max(y1 - y0, .02) * 1.2, -w * .8 * (1 - q * .55), 0]))
        return np.array([x, y, z]) + n * off
    ts = np.linspace(0, 1, stations + 1)
    k = len(strakes)
    for s in (-1, 1):
        mirror = np.array([s, 1, 1])
        for i, paint in enumerate(strakes):
            q0, q1 = i / k, (i + 1) / k
            m.sheet(lambda u, v: side(u, q0 + (q1 - q0) * v, .013 * (1 - v) * (i > 0) + .001) * mirror, stations, (1 if k > 2 else 2) + (i == 0), paint, under=False, rim=False, crease=55, away=(0, high * .6, 0))
            if i:   # (the edge of the board that lies over the one below)
                m.sheet(lambda u, v: side(u, q0, .014 * v) * mirror, stations, 1, paint, under=False, rim=False, crease=55, away=(0, high * 3, 0))
        def lining(u, v):
            q = v ** 1.6
            p = side(.01 + .98 * u, q, -.018 * min(1, q / .10))
            return np.array([max(p[0], 0), p[1] + .006, p[2]]) * mirror
        m.sheet(lining, stations, 4, inside, under=False, rim=False, crease=55, away=(3 * s * wide, -high * 1.2, 0))
        m.cord([side(t, 1.0) * mirror + (0, .006, 0) for t in ts], np.interp(ts, [0, .1, .9, 1], [.013, .018, .018, .015 if stern is None else .018]), trim, sides=5, per=1)
    if stern is not None:
        rim = [side(1, q) for q in (1.0, .72, .45, .22, .05)]
        ring = rim + [r * (-1, 1, 1) for r in rim[::-1]]
        m.poly(ring, [tuple(range(len(ring)))], strakes[-1], away=(0, high * .5, 0))
        m.poly([r - (0, 0, .024) for r in ring], [tuple(range(len(ring)))], inside, away=(0, high * .5, long))
        m.cord([rim[0] * (-1, 1, 1) + (0, .006, 0), np.array([0, rim[0][1] + .035, rim[0][2]]), rim[0] + (0, .006, 0)], .018, trim, sides=5, per=2)
    # stem and keel
    stem = [side(0, q) + (0, 0, -.006) for q in (1.04, .7, .4, .1)]
    m.beam([stem[0] + (0, .055, -.010)] + stem + [np.array([0, .012, side(.18, 0)[2]])], .034, .040, trim, across=(1, 0, 0), edge=0, plain=True)
    if stern is None:
        back = [side(1, q) + (0, 0, .006) for q in (1.04, .7, .4, .1)]
        m.beam([back[0] + (0, .055, .010)] + back + [np.array([0, .012, side(.82, 0)[2]])], .034, .040, trim, across=(1, 0, 0), edge=0, plain=True)
    m.beam([(0, .010, side(.16, 0)[2]), (0, .004, side(.86, 0)[2])], .040, .028, trim, across=(1, 0, 0), edge=0, plain=True)
    return side


def _on(side, t, q, s, off):
    """A place on a boat's side: where it is, which way it looks, which way is the stern (s: -1 or 1, its side)."""
    e = .02
    along, up = unit(side(t + e, q) - side(t - e, q)), unit(side(t, q + e) - side(t, q - e))
    out = unit(np.cross(up, along))
    out = out if out[0] > 0 else -out
    mirror = np.array([s, 1, 1])
    return (side(t, q) + out * off) * mirror, out * mirror, along * mirror


def _bottom(m, side, high, paint, many=9):
    """The floor of a boat, from side to side, so high that no water shows over it when the boat lies on it."""
    ts = [t for t in np.linspace(.02, .985, 40) if side(t, 0)[1] < high - .010]
    t0, t1 = ts[0], ts[-1]

    def fn(u, v):
        t = t0 + (t1 - t0) * u
        y0, y1 = side(t, 0)[1], side(t, 1)[1]
        p = side(t, (max(high - y0, 0) / (y1 - y0)) ** (1 / 1.30))
        return np.array([(2 * v - 1) * max(p[0] - .006, 0), high, p[2]])
    m.sheet(fn, many, 1, paint, under=False, rim=False, crease=60, away=(0, -5, 0))


def _thwart(m, side, t, q, deep, paint, thick=.024):
    """A seat across the boat at t, q high up its side; it narrows as the boat does."""
    p = side(t, q)
    e = .02
    long = abs(side(t + e, q)[2] - side(t - e, q)[2]) / (2 * e)
    ends = [(side(t + k * deep / 2 / long, q)[0] - .016, p[2] + k * deep / 2) for k in (-1, 1)]
    top = [(-ends[0][0], ends[0][1]), (ends[0][0], ends[0][1]), (ends[1][0], ends[1][1]), (-ends[1][0], ends[1][1])]
    pts = [(x, p[1] + thick / 2, z) for x, z in top] + [(x, p[1] - thick / 2, z) for x, z in top]
    m.poly(pts, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6)], paint, 20, away=p * (0, 1, 1))
    return p


def rowing_boat():
    """A small rowing boat of overlapping boards. On land it stands on its keel; afloat it lies .075 deep. Seat 0 rows (and looks back), seat 1 is the passenger's."""
    m = Prop("rowing_boat", {"red": RED, "white": WHITE, "in": ("d8b684", "a98557"), "wood": HONEY, "trim": WOOD, "iron": IRON, "rope": ROPE, "blue": DENIM})
    side = _hull(m, 2.50, 1.12, .43, ["red", "red", "white"], "in", "trim", stern=.70, stations=9)
    for t in (.24, .36, .52, .67, .82):     # ribs
        for s in (-1, 1):
            m.ribbon([side(t, q, -.0205) * (s, 1, 1) for q in (.30, .55, .95)], .026, "wood", up=np.array([-s, 1.1, 0]), lift=.006, pointed=False)
    floor = .135       # (over the water she lies on: see _bottom())
    _bottom(m, side, floor - .004, "in")
    for x, a, b in ((-.155, .30, .88), (0, .20, .92), (.155, .30, .88)):
        m.beam([(x, floor, (a - .5) * 2.5), (x, floor, (b - .5) * 2.5)], .140, .014, "wood", across=(1, 0, 0), edge=0, plain=True)
    row = _thwart(m, side, .50, .82, .215, "wood")
    back = _thwart(m, side, .875, .80, .30, "wood")
    front = _thwart(m, side, .205, .80, .20, "wood")
    for s in (-1, 1):
        for p in (row,):    # (knees that hold the seat)
            m.poly([(p[0] * s * .98, p[1] + .012, p[2] - .012), (p[0] * s * .98, p[1] + .012, p[2] + .012), (p[0] * s * .66, p[1] + .013, p[2] + .012), (p[0] * s * .66, p[1] + .013, p[2] - .012), (side(.5, .97)[0] * s * .985, side(.5, .97)[1], p[2] - .012), (side(.5, .97)[0] * s * .985, side(.5, .97)[1], p[2] + .012)],
                   [(3, 2, 5, 4), (0, 3, 4), (1, 5, 2)], "trim", 20, away=(p[0] * s, p[1] - .2, p[2]))
        # rowlocks
        k = side(.585, 1.0) * (s, 1, 1)
        m.board(k + (0, .022, 0), (.040, .022, .110), "trim", edge=0, plain=True)
        m.cord([k + (0, .030, 0), k + (0, .052, -.024), k + (0, .092, -.026)], .0075, "iron", sides=5, per=1)
        m.cord([k + (0, .030, 0), k + (0, .052, .024), k + (0, .092, .026)], .0075, "iron", sides=5, per=1)
        # a white paw at the bow
        c, out, along = _on(side, .200, .840, s, .008)
        _paw(m, c, .115, "red", out, along * -s)
        m.lathe([(.024, 0), (.024, .010), (0, .012)], "iron", at=side(.03, .92) * (s, 1, 1), turn=facing((s, .1, -.4)), sides=7, closed=False) if s > 0 else None
        m.marks["oar%d" % (0 if s < 0 else 1)] = [float(v) for v in k + np.array([0, .060, 0])]
    # a coil of rope in the bow and a bailer under the seat
    for k in range(3):
        m.hoop((.0, front[1] + .022 + .016 * k, front[2] + .005), .070 - .006 * k, .0095, "rope", turn=(3 * k, 40 * k, 2), sides=10, round_=4)
    m.cord([(.065, front[1] + .030, front[2]), (.05, front[1] + .06, front[2] - .10), (0, side(0, 1)[1] + .035, side(0, 1)[2] + .03)], .0085, "rope", sides=4, per=2, ends=False)
    with m.put((.18, floor + .012, .36), turn=(0, 40, 0)):
        m.lathe([(.050, 0), (.060, .075), (.054, .075), (.046, .010), (0, .010)], "blue", sides=9, crease=36, closed=False)
        m.cord([(.058, .062, 0), (.115, .070, 0)], .011, "blue", sides=5, per=1)
    m.wonky(.005)
    m.seat((0, row[1] + .012, row[2] + .02), 180)
    m.seat((0, back[1] + .012, back[2] - .02), 0)
    m.solid_box((0, .24, .10), (1.00, .48, 1.95))
    m.solid_box((0, .28, -1.02), (.50, .56, .55))
    m.marks["radius"] = [1.30]
    m.marks["draught"] = [.075]
    m.marks["bow"] = [0, float(side(0, 1)[1]) + .035, float(side(0, 1)[2]) + .03]
    return m


def canoe(name="canoe", paddle=True):
    """A canoe for two, with a paddle lying in it. Afloat it lies .05 deep. (jarvi: the one of the lake is without.)"""
    m = Prop(name, {"green": TURF, "band": YELLOW, "in": ("dcb988", "ad895a"), "wood": HONEY, "trim": WOOD, "red": RED, "rib": ("bd9160", "8f683f")})
    side = _hull(m, 2.95, .74, .33, ["green", "green"], "in", "trim", stations=11, full=.42, lift=.62, bow=.10)
    for s in (-1, 1):
        # a yellow band under the edge, ribs inside
        m.ribbon([side(t, .86, .006) * (s, 1, 1) for t in np.linspace(.055, .945, 12)], .034, "band", up=(s, .1, 0), lift=.004, pointed=True)
        for t in (.17, .28, .39, .5, .61, .72, .83):
            m.ribbon([side(t, q, -.0205) * (s, 1, 1) for q in (.34, .62, .96)], .022, "rib", up=np.array([-s, 1.0, 0]), lift=.006, pointed=False)
        for t in (.125, .875):
            c, out, along = _on(side, t, .56, s, .004)
            m.spot(c, .085, .085, "band", up=out, along=along, sides=9, lift=.005)
            m.spot(c, .050, .050, "red", up=out, along=along, sides=8, lift=.008)
    _bottom(m, side, .100, "in", many=9)
    m.beam([(0, .100, -.95), (0, .100, .95)], .110, .012, "rib", across=(1, 0, 0), edge=0, plain=True)
    a = _thwart(m, side, .285, .90, .19, "wood")
    b = _thwart(m, side, .730, .90, .19, "wood")
    _thwart(m, side, .50, .92, .055, "trim")
    # the paddle leans on the middle thwart
    for _ in range(int(paddle)):
      with m.put((.105, .255, .10), turn=(-7, 6, 0)):
        m.cord([(0, 0, .56), (0, 0, -.42)], .0130, "trim", sides=5, per=1)
        m.beam([(-.045, 0, .565), (.045, 0, .565)], .026, .024, "trim", edge=.004, plain=True)
        with m.put(turn=(-90, 0, 0)):
            m.cut([(-.013, .36), (.013, .36), (.058, .48), (.066, .68), (.036, .755), (-.036, .755), (-.066, .68), (-.058, .48)], .013, "red", edge=.003)
    m.wonky(.005)
    m.seat((0, a[1] + .012, a[2]), 0)
    m.seat((0, b[1] + .012, b[2]), 0)
    m.solid_box((0, .20, 0), (.62, .40, 2.1))
    m.marks["radius"] = [1.5]
    m.marks["draught"] = [.05]
    m.marks["bow"] = [0, float(side(0, 1)[1]) - .03, float(side(0, 1)[2]) + .015]
    return m


# ---- the jetty: laid by scripts/props/jetty.gd

JETTY = {"deck": DECK, "deck2": DECK2, "deck3": DECK3, "beam": WOOD, "nail": DARK, "rope": ROPE, "cap": WHITE, "weed": ("5d8f6b", "40694f")}
JETTY_LONG = 1.12


def jetty_piece(which):
    """A length of it: along x from 0 to 1.12, one metre wide along z (the game stretches that), zero is where one walks."""
    m = Prop("jetty_%d" % which, dict(JETTY), seed=40 + which)
    rng = m.rng
    many = 8
    step = JETTY_LONG / many
    for k in range(many):
        x = (k + .5) * step
        new = which == 2 and k == 3
        short = -.10 if which == 3 and k == 5 else 0.0
        a, b = -.5 - rng.uniform(-.012, .022), .5 + rng.uniform(-.012, .022) + short
        w = step - .013
        tilt = rng.uniform(-.006, .006)
        m.beam([(x + tilt, -.018 + rng.uniform(-.003, .003), a), (x - tilt, -.018 + rng.uniform(-.003, .003), b)], w, .034, "deck3" if new else ("deck", "deck2", "deck", "deck3", "deck2")[(k * 2 + which) % 5], across=(1, 0, 0), edge=.005, plain=True)
        for z in (a + .11, b - .11):
            m.spot((x + rng.uniform(-.02, .02), .0005, z), .016, .012, "nail", sides=4, lift=.003)
        if (k + which) % 3 == 0:      # (the grain)
            z = rng.uniform(-.25, .1)
            m.ribbon([(x - .02, .001, z), (x - .012, .001, z + .16), (x - .018, .001, z + .30)], .007, "beam", lift=.002)
    for z in (-.36, .36):
        m.board((JETTY_LONG / 2, -.085, z), (JETTY_LONG + .004, .100, .070), "beam", edge=0)
    m.marks["radius"] = [.6]
    return m


def jetty_head(boards, name):
    """The round end: a disc one metre in radius (the game makes it larger or smaller), its boards along z, with a rim."""
    m = Prop("jetty_" + name, dict(JETTY), seed=60 + boards)
    rng = m.rng
    step = 2.0 / boards
    for k in range(boards):
        x0, x1 = -1 + k * step + step * .06, -1 + (k + 1) * step - step * .06
        x0, x1 = max(x0, -.965), min(x1, .965)
        z = lambda x: np.sqrt(max(.955 ** 2 - x * x, .0)) + .004
        y = rng.uniform(-.003, .003)
        top = [(x0, z(x0)), ((x0 + x1) / 2, z((x0 + x1) / 2)), (x1, z(x1)), (x1, -z(x1)), ((x0 + x1) / 2, -z((x0 + x1) / 2)), (x0, -z(x0))]
        e = .10 * step
        pts = [(x + (e if x == x0 else -e if x == x1 else 0), y, q) for x, q in top] + [(x, y - .008, q) for x, q in top] + [(x, -.036, q) for x, q in top]
        faces = [tuple(range(6))] + [(i, (i + 1) % 6, (i + 1) % 6 + 6, i + 6) for i in range(6)] + [(6 + i, 6 + (i + 1) % 6, (i + 1) % 6 + 12, i + 12) for i in (2, 5)]
        m.poly(pts, faces, ("deck", "deck2", "deck", "deck3", "deck2")[(k * 2) % 5], 35, away=((x0 + x1) / 2, -.03, 0))
        if k % 2 == 0:
            for q in (-.30, .34):
                m.spot(((x0 + x1) / 2 + .01, y, q), .014, .012, "nail", sides=4, lift=.003)
    many = 24 if boards < 16 else 32
    m.lathe([(.955, -.004), (.962, .004), (1.0, .004), (1.006, -.004), (1.006, -.100), (.990, -.104)], "beam", sides=many, crease=30, closed=False)
    m.lathe([(.955, -.045), (0, -.050)], "beam", sides=16, closed=False)
    m.marks["radius"] = [1.0]
    return m


def jetty_post():
    """The upper end of one of its posts: it goes on downward from -.60. A white cap and two turns of rope."""
    m = Prop("jetty_post", dict(JETTY))
    m.lathe([(.070, -.60), (.066, .150), (.058, .172, "cap"), (.066, .178), (.060, .205), (0, .226)], "beam", sides=9, crease=34, closed=False)
    for y in (.088, .114):
        m.lathe([(.064, y - .013), (.077, y), (.064, y + .013)], "rope", sides=9, crease=70, closed=False)
    m.marks["radius"] = [.1]
    return m


def jetty_pile():
    """What is under the water: one metre of post, stretched by the game."""
    m = Prop("jetty_pile", dict(JETTY))
    m.lathe([(.074, -1.0), (.074, -.45, "weed"), (.074, -.02, "beam"), (.070, 0)], "beam", sides=7, crease=40, closed=False)
    m.marks["radius"] = [.1]
    return m


def jetty_rope():
    """A rope from post to post: from x = 0 to 1, hanging .13 in the middle."""
    m = Prop("jetty_rope", dict(JETTY))
    m.cord([(t, .114 - .13 * 4 * t * (1 - t), 0) for t in np.linspace(0, 1, 7)], .012, "rope", sides=4, per=1, ends=False)
    m.marks["radius"] = [.5]
    return m


def jetty_ladder():
    """A ladder down into the water at the edge of the deck: the edge is z = 0, the water along -Z."""
    m = Prop("jetty_ladder", dict(JETTY))
    for s in (-1, 1):
        m.cord([(.17 * s, .01, .22), (.17 * s, .20, .16), (.17 * s, .24, .04), (.17 * s, .12, -.055), (.17 * s, -.40, -.065), (.17 * s, -1.0, -.060)], .0165, "cap", sides=6, per=1)
        m.lathe([(.032, 0), (.028, .014), (0, .016)], "nail", at=(.17 * s, .0, .22), sides=7, closed=False)
    for y in (-.13, -.32, -.51, -.70, -.89):
        m.beam([(-.175, y, -.070), (.175, y, -.070)], .062, .024, "deck", across=(0, 0, 1), edge=.004, plain=True)
    m.marks["radius"] = [.25]
    return m


# ---- the beach

def towel():
    """A beach towel with stripes and a fringe, a little rumpled; one lies on it in the sun."""
    m = Prop("towel", {"one": YELLOW, "two": WHITE, "three": SKY, "fish": RED})
    L, W = 1.32, .64
    def fn(u, v):
        x, z = (u - .5) * W, (v - .5) * L
        y = .012 + .010 * np.sin(z * 5.1 + x * 3) * np.sin(x * 6.4 + 1) + .024 * np.exp(-((z - .54) / .05) ** 2) + .030 * np.exp(-(((x - .27) / .07) ** 2 + ((z + .56) / .10) ** 2))
        return (x + .012 * np.sin(z * 4.3), y, z + .012 * np.sin(x * 9))
    names = ["two", "one", "two", "three", "two", "one", "two", "three", "two", "one", "two", "three", "two", "one", "two", "one"]
    m.sheet(fn, 5, 16, lambda i, j: names[j % 16], thick=-.010, under=False, crease=70, away=(0, -9, 0))
    for v, k in ((0, -1), (1, 1)):
        for i in range(13):
            p = np.array(fn((i + .5) / 13, v))
            m.poly([p + (-.013, .003, 0), p + (.013, .003, 0), p + (.004, -.004, .055 * k), p + (-.006, -.004, .050 * k)], [(0, 1, 2, 3)], "one", away=(p[0], -1, p[2]))
    m.wonky(.003)
    m.seat((0, .020, .04), 0)
    m.marks["radius"] = [.6]
    return m


def towel_rolled():
    m = Prop("towel_rolled", {"one": YELLOW, "two": WHITE, "three": SKY}).grown(1.2)
    prof = [(.058, -.150), (.060, -.145, "two"), (.062, -.105, "one"), (.062, -.060, "two"), (.063, -.022, "three"), (.063, .022, "two"), (.062, .060, "one"), (.062, .105, "two"), (.060, .145), (.058, .150)]
    m.lathe(prof, "one", at=(0, .062, 0), turn=(0, 0, 90), sides=11, crease=50, closed=False)
    for s in (-1, 1):
        m.lathe([(.059, 0), (0, .002)], "two", at=(.149 * s, .062, 0), turn=(0, 0, -90 * s), sides=11, closed=False)
        m.ribbon([(.151 * s, .062 + np.cos(t) * q, np.sin(t) * q) for t, q in ((k * .75, .006 + .0028 * k) for k in range(18))], .0065, "one", up=(s, 0, 0), lift=.003)
    m.marks["radius"] = [.16]
    return m


def parasol():
    """A parasol that leans a little, its foot in a heap of sand."""
    m = Prop("parasol", {"one": YELLOW, "two": WHITE, "trim": ROSE, "wood": HONEY, "sand": SAND, "red": RED})
    m.lathe([(.27, -.01), (.20, .055), (.10, .105), (.03, .120)], "sand", sides=11, folds=3, deep=[.08, .08, .04, 0], crease=60, closed=False)
    n, R = 8, .92
    with m.put((0, .03, 0), turn=(-9, 0, 7)):
        m.cord([(0, -.05, 0), (0, 1.78, 0)], [.019, .016], "wood", sides=7, per=1)
        m.lathe([(.024, .92), (.026, .935), (.026, .985), (.020, 1.0)], "red", sides=7, closed=False, crease=40)
        with m.put((0, 1.42, 0)):
            rings = [(R, 0), (R * .80, .150), (R * .50, .285), (R * .20, .355), (0, .372)]
            for k in range(n):
                a0, a1 = k / n * 2 * np.pi, (k + 1) / n * 2 * np.pi
                am = (a0 + a1) / 2
                pts, faces = [], []
                for r, y in rings:
                    flat = np.cos((a1 - a0) / 2)
                    pts += [(np.sin(a0) * r, y, np.cos(a0) * r), (np.sin(am) * r * flat * .985, y - .020 * (r / R), np.cos(am) * r * flat * .985), (np.sin(a1) * r, y, np.cos(a1) * r)]
                for j in range(len(rings) - 1):
                    for i in (0, 1):
                        faces.append((j * 3 + i, j * 3 + i + 1, j * 3 + i + 4, j * 3 + i + 3))
                m.poly(pts, faces, "one" if k % 2 else "two", 24, away=(0, -1, 0))
                m.poly([np.array(p) - (0, .010, 0) for p in pts], faces, "two" if k % 2 else "one", 24, away=(0, 3, 0))
                a, b = np.array(pts[0]), np.array(pts[2])
                m.scallops(a, b, (0, -.085, 0), 3, ["trim"], out=(np.sin(am) * .25, 0, np.cos(am) * .25), part=.40, fine=3)
            for k in range(n):
                a = k / n * 2 * np.pi
                m.cord([(np.sin(a) * R * .985, -.002, np.cos(a) * R * .985), (np.sin(a) * .03, .275, np.cos(a) * .03)], .0065, "wood", sides=3, per=1, ends=False) if k % 2 else None
        m.lathe([(.022, 1.775), (.032, 1.800), (.024, 1.830), (0, 1.850)], "red", sides=8, crease=60, closed=False)
    m.wonky(.004)
    m.solid_post((0, 0, 0), .07, 1.5)
    m.marks["radius"] = [.35]
    m.marks["tall"] = [1]
    return m


def sand_castle():
    """A castle with four towers, a gate with ears, shells, a moat and a flag of paper."""
    m = Prop("sand_castle", {"sand": SAND, "sand2": ("e0cf95", "b9a066"), "wet": WET, "dark": ("8a6c48", "66503a"), "shell": PINK, "white": WHITE, "red": RED, "water": SKY})
    rng = m.rng
    m.lathe([(.60, -.01), (.55, .030), (.47, .012)], "wet", sides=18, folds=5, deep=[.06, .05, .03], crease=60, closed=False)
    m.lathe([(.475, .014), (.36, .014)], "water", sides=18, closed=False, folds=5, deep=[.03, 0])
    m.lathe([(.385, .0), (.345, .085), (.290, .105), (0, .110)], "wet", sides=14, crease=40, closed=False)

    def tower(x, z, r, h, y=.10, cone=False, many=6):
        m.lathe([(r * 1.10, y - .02), (r * .94, y + h * .8), (r * 1.10, y + h * .86), (r * 1.10, y + h)], "sand", at=(x, 0, z), sides=10, crease=36, closed=False)
        m.lathe([(r * 1.10, y + h), (0, y + h)], "sand2", at=(x, 0, z), sides=10, closed=False)
        if cone:
            m.lathe([(r * 1.16, y + h), (r * .62, y + h + r * .95), (0, y + h + r * 2.1)], "wet", at=(x, 0, z), sides=10, crease=50, closed=False)
        else:
            for k in range(many):
                a = (k + .5) / many * 2 * np.pi
                m.board((x + np.sin(a) * r * .92, y + h + r * .16, z + np.cos(a) * r * .92), (r * .52, r * .42, r * .34), "sand", turn=(0, np.degrees(a), 0), edge=0, plain=True)
    for sx in (-1, 1):
        for sz in (-1, 1):
            tower(.215 * sx, .205 * sz, .072, .150 + .02 * (sx * sz > 0), cone=sz > 0)
    tower(.0, .04, .112, .285, many=7)
    tower(.0, .04, .062, .10, y=.385, cone=True)
    # walls between the towers, and the gate
    for a, b in (((-.215, .205), (.215, .205)), ((-.215, -.205), (-.215, .205)), ((.215, -.205), (.215, .205)), ((-.215, -.205), (-.075, -.205)), ((.075, -.205), (.215, -.205))):
        m.beam([(a[0], .145, a[1]), (b[0], .145, b[1])], .046, .110, "sand2", edge=.006, plain=True)
    with m.put((0, .080, -.225), turn=(0, 180, 0)):
        m.cut([(-.095, 0), (.095, 0), (.100, .110), (.094, .172), (.052, .128), (-.052, .128), (-.094, .172), (-.100, .110)], .060, "sand", edge=.007, back="flat")
        m.cut([(-.045, .002), (.045, .002), (.045, .062), (.024, .090), (-.024, .090), (-.045, .062)], .064, "dark", edge=.001, back=False)
    for a, h in ((-.095, 0), (.0, .25), (.095, 0)):     # windows of the tall tower
        m.spot((a * .0 + np.sin(np.pi + a * 6) * .108, .27, .04 + np.cos(np.pi + a * 6) * .108), .026, .042, "dark", up=(np.sin(np.pi + a * 6), .05, np.cos(np.pi + a * 6)), sides=7, lift=.005)
    # shells and pebbles pressed into it, and a flag
    for k in range(9):
        a = k / 9 * 2 * np.pi + .2
        q = np.array([np.sin(a), .55, np.cos(a)])
        m.bloom((np.sin(a) * .362, .068, np.cos(a) * .362), .058, ("shell", "white", "shell")[k % 3], None, petals=5, turn=facing(q), cup=.12, both=False)
    m.cord([(0, .58, .04), (.006, .74, .04)], .0055, "dark", sides=4, per=1)
    m.thin([(.006, .735, .04), (.006, .670, .04), (.125, .690, .055), (.105, .712, .050)], [(0, 1, 2, 3)], "red", up=(0, 0, -1))
    m.wonky(.008)
    m.solid_post((0, 0, 0), .36, .34)
    m.marks["radius"] = [.62]
    return m


def beach_ball():
    """Six stripes and two white caps. Its zero is where it touches the ground; it is .36 across."""
    m = Prop("beach_ball", {"one": RED, "two": WHITE, "three": YELLOW, "four": DENIM})
    r = .18
    rows = [(0, -r)] + [(r * np.cos(np.radians(a)), r * np.sin(np.radians(a))) for a in (-72, -50, -25, 0, 25, 50, 72)] + [(0, r)]
    stripes = ["one", "two", "three", "two", "four", "two"]
    m.lathe(rows, lambda b, i: "two" if b in (0, 7) else stripes[(i // 3) % 6], at=(0, r, 0), turn=(24, 0, 18), sides=18, crease=80)
    m.marks["radius"] = [.2]
    m.marks["ball"] = [r]
    return m


def sand_toys():
    """A bucket with a paw on it, a spade, a sand pie and a starfish."""
    m = Prop("sand_toys", {"red": RED, "white": WHITE, "blue": DENIM, "sand": SAND, "wet": WET, "yellow": YELLOW, "in": ("a82b36", "7d2230")})
    with m.put((-.06, 0, .05), turn=(0, 10, 0)):
        m.lathe([(.072, 0), (.076, .006), (.098, .150), (.106, .154), (.106, .164), (.096, .164)], "red", sides=14, crease=36, closed=False)
        m.lathe([(.096, .162), (.092, .140)], "in", sides=14, closed=False, inner=True)
        m.lathe([(.093, .140), (.05, .158), (0, .165)], "sand", sides=12, closed=False, crease=60)
        m.cord([(-.103, .150, 0), (-.112, .160, -.040), (-.070, .168, -.105), (0, .172, -.128), (.070, .168, -.105), (.112, .160, -.040), (.103, .150, 0)], .0068, "white", sides=5, per=1)
        _paw(m, (0, .085, -.0885), .070, "white", (0, .14, -1), (-1, 0, 0))
    with m.put((.155, .008, -.020), turn=(0, 32, 0)):
        m.cord([(0, .020, .15), (0, .016, .0)], .0100, "blue", sides=6, per=1)
        m.beam([(-.034, .021, .155), (.034, .021, .155)], .022, .020, "blue", edge=.004, plain=True)
        m.sheet(lambda u, v: ((u - .5) * .085 * (1 - .35 * max(v - .6, 0) / .4), .006 + .016 * (2 * u - 1) ** 2 + .006 * (1 - v), .005 - .125 * v), 4, 3, "blue", thick=.006, under=False, crease=60)
    with m.put((.040, 0, -.185)):
        m.lathe([(.078, 0), (.074, .006), (.060, .070), (0, .074)], "wet", sides=12, folds=6, deep=[.09, .09, .09, 0], crease=36, closed=False)
        m.cord([(0, .070, 0), (.004, .150, 0)], .0035, "white", sides=3, per=1)
        m.thin([(.004, .150, 0), (.004, .108, 0), (.060, .128, .006)], [(0, 1, 2)], "yellow", up=(0, 0, -1))
    star = [(np.sin(a) * q, np.cos(a) * q) for a, q in ((k / 10 * 2 * np.pi, .062 if k % 2 == 0 else .027) for k in range(10))]
    pts = [(x, .004, z) for x, z in star] + [(0, .020, 0)]
    with m.put((-.205, 0, -.115), turn=(0, 20, 0)):
        m.poly(pts, [(i, (i + 1) % 10, 10) for i in range(10)], "yellow", 20, away=(0, -1, 0))
    m.wonky(.003)
    m.marks["radius"] = [.28]
    return m


def surfboards():
    """Two boards in a rack: one with a wave, one with stripes."""
    m = Prop("surfboards", {"wood": WOOD2, "white": WHITE, "red": RED, "blue": SKY, "yellow": YELLOW, "deep": TURF, "dark": DARK})
    for x in (-.52, 0, .52):
        m.beam([(x * 1.0, -.05, .10), (x * 1.0, .82, .16)], .056, .050, "wood", across=(1, 0, 0), edge=.007, plain=True)
    m.beam([(-.62, .75, .118), (.62, .75, .118)], .070, .034, "wood", across=(0, 1, 0), edge=.006, plain=True)
    m.beam([(-.62, .080, -.050), (.62, .080, -.050)], .060, .050, "wood", across=(0, 0, 1), edge=.006, plain=True)
    for x in (-.52, .52):
        m.beam([(x, .055, -.09), (x, .055, .14)], .050, .046, "wood", across=(1, 0, 0), edge=0, plain=True)
    shape = lambda w, h: smooth([(0, 0), (w * .30, .02), (w * .47, h * .16), (w * .5, h * .42), (w * .42, h * .72), (w * .20, h * .94), (0, h), (-w * .20, h * .94), (-w * .42, h * .72), (-w * .5, h * .42), (-w * .47, h * .16), (-w * .30, .02)], 2)
    for k, (x, w, h, base) in enumerate(((-.27, .36, 1.36, "white"), (.27, .34, 1.26, "yellow"))):
        with m.put((x, .105, -.040), turn=(8, 180 + (3 if k else -3), 0)):
            since = len(m.extra)
            m.cut(shape(w, h), .040, base, edge=.014, crease=60, rim="red" if k == 0 else "white")
            z = .0215
            if k == 0:
                # a wave, a sun
                rim = np.array(shape(w, h))
                rim = rim[rim[:, 0] > 0]
                rim = rim[np.argsort(rim[:, 1])]
                wide = lambda y: float(np.interp(y, rim[:, 1], rim[:, 0])) - .016
                for wave, low, paint, lift in ((.40, .10, "deep", 0), (.33, .085, "blue", .0015)):
                    line = [(q, wave + dy) for q, dy in ((-1, -.02), (-.62, .06), (-.22, -.015), (.20, .07), (.58, .0), (1, .055))]
                    top = [(q * wide(y), y, z + lift) for q, y in line]
                    mid = [(q * wide(.24), .24, z + lift) for q, y in line]
                    end = [(q * wide(low), low, z + lift) for q, y in line]
                    m.poly(top + mid + end, [(i, i + 1, i + 7, i + 6) for i in range(5)] + [(i + 6, i + 7, i + 13, i + 12) for i in range(5)], paint, away=(0, .5, -1))
                m.spot((.02, .86, z), .150, .150, "red", up=(0, 0, 1), sides=12, lift=.002)
            else:
                for u, paint in ((-.045, "red"), (0, "white"), (.045, "red")):
                    m.ribbon([(u, .06, z), (u * 1.1, h * .5, z), (u * .6, h * .93, z)], .024, paint, up=(0, 0, 1), lift=.002, pointed=False)
            from props_garden import bend
            bend(m, lambda p, h=h: p + np.stack([np.zeros(len(p)), np.zeros(len(p)), .060 * np.clip((p[:, 1] - h * .62) / (h * .38), 0, 1) ** 2], 1), since)
    m.wonky(.004)
    m.solid_box((0, .45, .03), (1.10, .90, .26))
    m.marks["radius"] = [.65]
    return m


# ---- light for ships

def lighthouse_lamp():
    """The lamp room of a small lighthouse: a gallery with a rail, panes all round, a red cap with a cat on it. It stands on the ground, a jetty or a tower;
    .96 m across. The lens and its beam are made by the game (scripts/props/beacon.gd)."""
    m = Prop("lighthouse_lamp", {"white": WHITE, "red": RED, "iron": IRON, "rock": ROCK, "brass": BRASS, "dark": DARK, "glass": ("fff3c0", "f2d27c")})
    m.lathe([(.40, -.02), (.385, .060), (.350, .070, "red"), (.335, .200, "white"), (.330, .215), (.330, .330), (.440, .352, "rock"), (.480, .358), (.480, .398), (.440, .402), (.300, .402)], "rock", sides=16, crease=30, closed=False)
    # the rail
    for y, r in ((.545, .0085), (.660, .0115)):
        m.hoop((0, y, 0), .448, r, "iron", sides=16, round_=4)
    for k in range(8):
        a = (k + .5) / 8 * 2 * np.pi
        m.cord([(np.sin(a) * .448, .40, np.cos(a) * .448), (np.sin(a) * .448, .665, np.cos(a) * .448)], .0095, "iron", sides=4, per=1, ends=False)
    # the room: a low wall, eight posts between the panes
    m.lathe([(.295, .400), (.295, .500), (.310, .506), (.310, .522), (.270, .524)], "white", sides=8, spin=22.5, crease=25, closed=False)
    for k in range(8):
        a = (k + .5) / 8 * 2 * np.pi
        d = np.array([np.sin(a), 0, np.cos(a)])
        m.beam([d * .286 + (0, .515, 0), d * .286 + (0, .900, 0)], .030, .024, "red", across=np.cross(d, (0, 1, 0)), edge=0, plain=True)
    m.lathe([(.282, .700), (.292, .702), (.292, .714), (.282, .716)], "red", sides=8, spin=22.5, crease=25, closed=False)
    m.lathe([(0, .530), (.262, .528)], "dark", sides=8, spin=22.5, closed=False, inner=True)
    m.lathe([(.262, .528), (0, .530)], "brass", sides=8, spin=22.5, closed=False)
    # the cap
    m.lathe([(.270, .890), (.350, .896), (.356, .914), (.330, .930), (.250, .985), (.130, 1.050), (.050, 1.078), (.045, 1.100), (.056, 1.108), (.045, 1.125), (.014, 1.136), (.012, 1.24)], "red", sides=16, crease=32, closed=False)
    m.lathe([(0, .892), (.300, .890)], "white", sides=16, closed=False, inner=True)
    # the cat on top looks out over the water
    cat = smooth([(-.105, 0), (.105, 0), (.112, .055), (.088, .110), (.104, .150), (.104, .208), (.068, .180), (.036, .182), (.012, .212), (.000, .160), (.002, .120), (-.066, .092), (-.082, .060), (-.120, .118), (-.150, .176), (-.170, .168), (-.142, .098)], 1)
    with m.put((0, 1.205, 0), turn=(0, 28, 0)):
        m.cut(cat, .016, "dark", edge=.003)
        m.beam([(-.150, 0, 0), (.150, 0, 0)], .018, .014, "dark", edge=0, plain=True)
    m.wonky(.003)
    m.solid_post((0, 0, 0), .46, .66)
    m.solid_post((0, .66, 0), .32, .45)
    m.marks["radius"] = [.52]
    m.marks["lens"] = [0, .705, 0]
    m.marks["light"] = [0, .705, 0]
    return m


def beacon_lens():
    """What turns inside it: brass rings with a bull's eye on two sides."""
    m = Prop("beacon_lens", {"brass": BRASS, "glass": ("fff3c0", "f2d27c"), "white": WHITE})
    m.lathe([(.060, -.165), (.070, -.150), (.040, -.135), (.040, -.110)], "brass", sides=10, crease=36, closed=False)
    m.lathe([(0, -.110), (.110, -.100), (.135, -.045), (.140, 0), (.135, .045), (.110, .100), (.050, .130), (0, .134)], "glass", sides=12, crease=60, closed=False)
    for y, r in ((-.070, .128), (.070, .128)):
        m.hoop((0, y, 0), r + .004, .0085, "brass", sides=12, round_=4)
    for s in (-1, 1):
        with m.put((0, 0, .128 * s), turn=(90 * s, 0, 0)):
            m.lathe([(.078, 0), (.082, .012), (.066, .020)], "brass", sides=12, crease=36, closed=False)
            m.lathe([(.066, .012), (.040, .034), (0, .042)], "white", sides=12, crease=60, closed=False)
    m.marks["radius"] = [.15]
    return m


MODELS = {
    "prop_tent": tent,
    "prop_tent_open": tent_open,
    "prop_tent_tipi": tent_tipi,
    "prop_sleeping_bag": sleeping_bag,
    "prop_sleeping_bag_rolled": sleeping_bag_rolled,
    "prop_backpack": backpack,
    "prop_kettle_tripod": kettle_tripod,
    "prop_fire_ring": fire_ring,
    "prop_chopping_block": chopping_block,
    "prop_net_rack": net_rack,
    "prop_fish_trap": fish_trap,
    "prop_buoy": buoy,
    "prop_buoys": buoys,
    "prop_life_ring": life_ring,
    "prop_life_ring_post": life_ring_post,
    "prop_oar": oar,
    "prop_oars": oars,
    "prop_rowing_boat": rowing_boat,
    "prop_canoe": canoe,
    "prop_jetty_1": lambda: jetty_piece(1),
    "prop_jetty_2": lambda: jetty_piece(2),
    "prop_jetty_3": lambda: jetty_piece(3),
    "prop_jetty_head": lambda: jetty_head(12, "head"),
    "prop_jetty_head_big": lambda: jetty_head(20, "head_big"),
    "prop_jetty_post": jetty_post,
    "prop_jetty_pile": jetty_pile,
    "prop_jetty_rope": jetty_rope,
    "prop_jetty_ladder": jetty_ladder,
    "prop_towel": towel,
    "prop_towel_rolled": towel_rolled,
    "prop_parasol": parasol,
    "prop_sand_castle": sand_castle,
    "prop_beach_ball": beach_ball,
    "prop_sand_toys": sand_toys,
    "prop_surfboards": surfboards,
    "prop_lighthouse_lamp": lighthouse_lamp,
    "prop_beacon_lens": beacon_lens,
}
