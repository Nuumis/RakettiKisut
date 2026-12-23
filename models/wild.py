"""Small surprises of the open country (scripts/wild.gd): what somebody has left there, or lives there, and what shines by night.
They are made as the plants are (leafy.py) and drawn by garden.gd: a bird house, a kite in a tree, the house of a gnome, three
kinds of shining mushrooms (one hangs over the road like a lamp, one is as wide as a table and springy, the small ones grow in
the grass), and the heather of the pine heath."""
import math

import numpy as np

from clay import turned
from leafy import BARK, F, FULL, GLOW, OLD_BARK, THREE, Plant, ring, roots, unit


def _face(p, points, paint, away, sway=0.0, layers="n"):
    """One flat side, that faces `away` from there: its corners in order round it."""
    points = np.asarray(points, F)
    normal = unit(np.cross(points[1] - points[0], points[2] - points[0]))
    if np.dot(normal, points.mean(0) - np.asarray(away, F)) < 0:
        normal = -normal
    p.bit(points, normal, [(0, i, i + 1) for i in range(1, len(points) - 1)], paint, sway, layers)


def _box(p, low, high, paint, layers="n", sides="xXyYzZ"):
    (x, y, z), (a, b, c) = low, high
    heart = (np.asarray(low, F) + np.asarray(high, F)) / 2
    for name, face in {"x": [(x, y, z), (x, b, z), (x, b, c), (x, y, c)], "X": [(a, y, z), (a, b, z), (a, b, c), (a, y, c)], "y": [(x, y, z), (a, y, z), (a, y, c), (x, y, c)],
                       "Y": [(x, b, z), (a, b, z), (a, b, c), (x, b, c)], "z": [(x, y, z), (a, y, z), (a, b, z), (x, b, z)], "Z": [(x, y, c), (a, y, c), (a, b, c), (x, b, c)]}.items():
        if name in sides:
            _face(p, face, paint, heart, layers=layers)


def _round(p, at, size, paint, corners=10, layers="n", turn=0.0):
    """A round plate that faces -Z."""
    p.bit([np.asarray(at, F) + (math.cos(a) * size, math.sin(a) * size, 0) for a in np.arange(corners) / corners * 2 * math.pi + turn], (0, 0, -1), [(0, i, i + 1) for i in range(1, corners - 1)], paint, 0.0, layers)


def bird_house():
    """It hangs on a trunk: its back is at z = 0, its door looks along -Z."""
    p = Plant("bird_house", {"wall": ("f3e3bd", "c4a985"), "roof": ("d8503f", "9c3438"), "hole": ("4a3230", "2f2226"), "wood": ("a97a4e", "775238")}, seed=301)
    for layers in ("n", "f"):
        # Its walls, with a gable before and behind.
        w, h, g, d = .15, .30, .43, .27
        front, back = [(-w, 0, -d), (w, 0, -d), (w, h, -d), (0, g, -d), (-w, h, -d)], [(-w, 0, 0), (w, 0, 0), (w, h, 0), (0, g, 0), (-w, h, 0)]
        heart = (0, .18, -d / 2)
        _face(p, front, "wall", heart, layers=layers)
        for s in (-1, 1):
            _face(p, [(s * w, 0, -d), (s * w, 0, 0), (s * w, h, 0), (s * w, h, -d)], "wall", heart, layers=layers)
            # The roof: two boards that reach out over all of it.
            slope = np.array([s * (w + .07), h - .055, 0])
            top = np.array([0, g + .045, 0])
            for lift, name in ((0.0, "roof"), (-.028, "wood")):
                a, b = top + (0, lift, 0), slope + (0, lift, 0)
                _face(p, [a + (0, 0, -d - .08), b + (0, 0, -d - .08), b + (0, 0, .02), a + (0, 0, .02)], name, (0, .18 if name == "roof" else .9, -d / 2), layers=layers)
            a, b = top + (0, 0, -d - .08), slope + (0, 0, -d - .08)
            _face(p, [a, b, b - (0, .028, 0), a - (0, .028, 0)], "roof", (0, .2, 0), layers=layers)
            _face(p, [b, b + (0, 0, d + .10), b + (0, -.028, d + .10), b - (0, .028, 0)], "roof", (0, .2, -d / 2), layers=layers)
        _face(p, [(-w - .02, 0, -d - .03), (w + .02, 0, -d - .03), (w + .02, 0, 0), (-w - .02, 0, 0)], "wood", (0, .3, -.1), layers=layers)
        _round(p, (0, .215, -d - .004), .062, "hole", 10 if layers == "n" else 6, layers)
    p.bit([(math.cos(a) * r, .215 + math.sin(a) * r, -.2755) for a in np.arange(11) / 10 * 2 * math.pi for r in (.062, .080)], (0, 0, -1), [c for i in range(10) for c in ((2 * i, 2 * i + 1, 2 * i + 2), (2 * i + 1, 2 * i + 3, 2 * i + 2))], "wood")
    p.tube([(0, .11, -.25), (0, .105, -.36)], [.013, .011], "wood", 5, 1, end="wood", layers="n")
    p.tube([(0, -.10, .01), (0, .02, .012)], [.022, .022], "wood", 4, 1, end="wood", layers="n")
    return p


def tit():
    """A blue tit that lives in the bird house: round, with a blue cap. It looks along -Z, its feet are at zero."""
    p = Plant("tit", {"breast": ("f7d758", "c9a33f"), "cap": ("5a9ad2", "3a6c9f"), "cheek": ("fffaf0", "d5ccc4"), "ink": ("3b3038", "2a2229"), "wing": ("6fa9a0", "487b7c")}, seed=307)
    p.blob((0, .055, 0), (.052, .056, .062), "breast", 9, 6)
    p.blob((0, .118, -.030), (.043, .040, .043), "cheek", 9, 6)
    p.blob((0, .138, -.024), (.040, .026, .040), "cap", 9, 5)
    p.blob((0, .118, -.036), (.0442, .0085, .043), "ink", 9, 3)  # (the dark stripe through its eyes)
    for s in (-1, 1):
        p.blob((s * .025, .126, -.064), (.0085, .0095, .0075), "ink", 6, 4)
        p.blob((s * .046, .062, .012), (.016, .034, .050), "wing", 7, 4, turn=(18, 0, 0))
    p.bit([(-.011, .112, -.068), (.011, .112, -.068), (0, .121, -.068), (0, .110, -.094)], [(-.6, .3, -.5), (.6, .3, -.5), (0, 1, -.3), (0, 0, -1)], [(0, 2, 3), (2, 1, 3), (1, 0, 3)], "ink")
    p.bit([(-.018, .055, .050), (.018, .055, .050), (.022, .040, .125), (-.022, .040, .125)], (0, 1, .2), [(0, 1, 2), (0, 2, 3)], "cap")
    return p


def kite():
    """Its string has caught in a tree: zero is the middle of it, and it looks along -Z. The tail hangs and flutters."""
    p = Plant("kite", {"red": ("e5533f", "a93a3e"), "sun": ("f8c93f", "c9952f"), "sea": ("4f9fd0", "36729f"), "cream": ("fff3d6", "d6c3a6"), "string": ("fbf3df", "cbb99c")}, seed=303)
    top, right, low, left, heart = [np.array(q, F) for q in ((0, .62, .03), (.44, .14, .03), (0, -.62, .03), (-.44, .14, .03), (0, .12, -.05))]
    for layers in ("n", "f"):
        for a, b, name in ((top, right, "red"), (right, low, "sun"), (low, left, "red"), (left, top, "sun")):
            _face(p, [heart, a, b], name, (0, 0, 9), .10, layers)
    p.tube([top - (0, 0, .012), low - (0, 0, .012)], [.012, .012], "cream", 4, 2, .10, layers="n")
    p.tube([left - (0, 0, .012), heart - (0, 0, .015), right - (0, 0, .012)], [.011, .011, .011], "cream", 4, 2, .10, layers="n")
    # The tail with its bows, and the string that hangs down with its stick.
    tail = [np.array(q, F) for q in ((0, -.62, .03), (.10, -1.00, .06), (-.06, -1.40, .02), (.10, -1.80, .08), (.02, -2.15, .04))]
    sways = [.10, .18, .28, .38, .48]
    p.tube(tail, [.008] * 5, "string", 3, 2, sways, layers="nf")
    for k in range(1, 5):
        for s in (-1, 1):
            at = tail[k]
            p.bit([at, at + (s * .15, .075, .03), at + (s * .15, -.075, -.02)], (0, .2, -1), [(0, 1, 2)], ("sea", "red", "sun", "sea")[k - 1], [sways[k], sways[k] + .04, sways[k] + .05], "nf")
    line = [heart, (.18, -.4, -.12), (.30, -1.2, -.10), (.26, -2.2, -.14)]
    p.tube(line, [.006] * 4, "string", 3, 3, [.10, .12, .16, .20], layers="n")
    p.tube([(.12, -2.21, -.14), (.40, -2.19, -.14)], [.022, .022], "cream", 5, 1, .20, end="cream", layers="n")
    return p


def gnome_house():
    """Somebody lives in an old stump, under a toadstool as wide as a table: a blue door that is open a little, windows with a
    light in them and a chimney. The door looks along -Z."""
    p = Plant("gnome_house", {"bark": ("9b7450", "6b4c3c"), "cap": ("dd4a38", "a03036"), "dot": ("fff7e2", "d9c8ae"), "door": ("4d8fb4", "33657f"), "wood": ("c79a63", "8f6a48"), "light": ("ffd878", "f0b04e"), "stone": ("b9b2a6", "857f7c")},
              seed=305, codes={"bark": OLD_BARK, "light": GLOW})
    foot = roots(7, .95, .24, 12, 1.4)
    line = p.tube([(0, -.16, 0), (0, .10, 0), (.01, .42, 0), (0, .84, 0)], [.46, .40, .355, .40], "bark", 13, 2, shape=foot, end="open", layers="nf")
    p.tube([(0, 0, 0), (0, .84, 0)], [.42, .38], "bark", 6, 1, end="bark", layers="s")
    # The roof: gills below, red above, white dots on it.
    n, eave, crown = 14, .74, 1.30
    for layers in ("n", "f"):
        m = n if layers == "n" else 8
        a = np.arange(m) / m * 2 * np.pi
        rows = [(eave, .80), (eave * .93, .98), (eave * .66, 1.18), (eave * .30, crown - .02)]
        points = [np.array([math.cos(q) * r, h + .025 * math.sin(3 * q), math.sin(q) * r]) for r, h in rows for q in a] + [np.array([0, crown, 0])]
        normals = [unit(np.array([q[0], (q[1] - .62) * 1.1, q[2]])) for q in points]
        corners = [c for k in range(3) for i in range(m) for c in ((k * m + i, k * m + (i + 1) % m, (k + 1) * m + i), (k * m + (i + 1) % m, (k + 1) * m + (i + 1) % m, (k + 1) * m + i))]
        corners += [(3 * m + i, 3 * m + (i + 1) % m, 4 * m) for i in range(m)]
        p.bit(points, normals, corners, "cap", 0.0, layers)
        p.bit(points[:m] + [np.array([0, .74, 0])], (0, -1, 0), [(m, i, (i + 1) % m) for i in range(m)], "dot", 0.0, layers)
    p.tube([(0, .78, 0), (0, crown, 0)], [.66, .30], "cap", 6, 1, end="cap", layers="s")
    for angle, out, size in ((250, .60, .10), (300, .50, .075), (215, .46, .07), (272, .33, .085), (10, .58, .10), (60, .42, .08), (120, .60, .09), (170, .50, .10), (150, .20, .07), (330, .28, .06)):
        x, z = math.cos(math.radians(angle)) * out, math.sin(math.radians(angle)) * out
        h = float(np.interp(out, [0, eave * .30, eave * .66, eave * .93, eave], [crown, crown - .02, 1.18, .98, .80]))
        up = unit(np.array([x, (h - .62) * 1.1, z]))
        side = unit(np.cross(up, (0, 1, .01)))
        other = np.cross(up, side)
        at = np.array([x, h, z]) + up * .014
        p.bit([at + (side * math.cos(q) + other * math.sin(q)) * size for q in np.arange(7) / 7 * 2 * np.pi], up, [(0, i, i + 1) for i in range(1, 6)], "dot", 0.0, "nf")
    # The door and its frame, a knob, and a step.
    def arch(w, h, z, name, layers="n"):
        points = [(-w, .02, z), (w, .02, z)] + [(math.cos(q) * w, h - w + math.sin(q) * w, z) for q in np.linspace(0, np.pi, 7)]
        _face(p, points, name, (0, .3, 0), layers=layers)
    arch(.170, .52, -.405, "wood", "nf")
    arch(.132, .47, -.412, "light")
    # (It stands ajar: light falls through the gap.)
    hinge = np.array([-.130, 0, -.415])
    way = np.array([math.cos(.42), 0, -math.sin(.42)])
    outline = [(0, .02), (.245, .02), (.245, .33), (.205, .42), (.125, .462), (.045, .42), (0, .33)]
    _face(p, [hinge + way * x + (0, y, 0) for x, y in outline], "door", (0, .3, 0), layers="nf")
    p.blob(hinge + way * .205 + (0, .22, -.02), (.018, .018, .018), "light", 5, 3)
    _box(p, (-.22, -.06, -.62), (.22, .035, -.40), "stone", sides="xXYz")
    # Windows with a cross in each, one to the left, one to the right and one behind.
    for angle in (-62, 58, 178):
        t = math.radians(angle)
        out, side = np.array([math.sin(t), 0, -math.cos(t)]), np.array([math.cos(t), 0, math.sin(t)])
        at = out * .385 + (0, .42, 0)
        for r, off, name in ((.115, .010, "wood"), (.085, .018, "light")):
            p.bit([at + out * off + side * math.cos(q) * r + np.array([0, math.sin(q) * r, 0]) for q in np.arange(9) / 9 * 2 * np.pi], out, [(0, i, i + 1) for i in range(1, 8)], name, 0.0, "nf")
        for a, b in ((side * .085, np.array([0, .009, 0])), (np.array([0, .085, 0]), side * .009)):
            q = at + out * .024
            p.bit([q - a - b, q + a - b, q + a + b, q - a + b], out, [(0, 1, 2), (0, 2, 3)], "wood")
    # The chimney.
    p.tube([(.30, 1.02, .12), (.31, 1.42, .12)], [.075, .070], "stone", 7, 1, end="stone", layers="nf")
    p.tube([(.31, 1.40, .12), (.31, 1.46, .12)], [.095, .095], "stone", 7, 1, end="bark", layers="n")
    return p


def _turned(p, at, rows, sides, tilt=(0, 0, 0), wave=0.0, waves=5, sway=0.0, layers="n", turn=0.0):
    """Something turned, as on a potter's wheel: `rows` are (how far out, how high, paint), one after another along its
    outline, and the colours melt into each other. Its middle is at `at`, leaning `tilt` degrees; `wave`: its rim goes in and
    out so many times (`waves`), most where it is widest. Told from the top down it faces outward. Gives back a function: a place on it, and which way it faces there,
    for a row that may lie between two of them and an angle."""
    at, m = np.asarray(at, F), turned(tilt)
    a = np.arange(sides) / sides * 2 * np.pi + turn
    widest = max(r for r, _, _ in rows)

    def place(k, q):
        i = min(int(k), len(rows) - 2)
        r, y = (rows[i][j] + (rows[i + 1][j] - rows[i][j]) * (k - i) for j in (0, 1))
        full = r * (1 + wave * (r / widest) ** 3 * math.cos(waves * q))
        return np.array([math.cos(q) * full, y + wave * 0.35 * widest * (r / widest) ** 3 * math.cos(waves * q + 1.0), math.sin(q) * full], F)

    def way(k, q):
        lo, hi = max(k - .5, 0), min(k + .5, len(rows) - 1)
        along = np.array([rows[-1][0], rows[-1][1]]) * 0
        def flat(j):
            i = min(int(j), len(rows) - 2)
            return np.array([rows[i][n] + (rows[i + 1][n] - rows[i][n]) * (j - i) for n in (0, 1)])
        along = flat(hi) - flat(lo)
        n = np.array([-along[1], along[0]])
        return unit(np.array([math.cos(q) * n[0], n[1], math.sin(q) * n[0]], F))
    points, normals, paints, corners = [], [], [], []
    for k, (r, y, name) in enumerate(rows):
        for q in a:
            points.append(at + m @ place(k, q)), normals.append(m @ way(k, q)), paints.append(name)
    for k in range(len(rows) - 1):
        for i in range(sides):
            x, z = k * sides + i, k * sides + (i + 1) % sides
            corners += [(x, z, x + sides), (z, z + sides, x + sides)]
    p.bit(points, normals, corners, paints, sway, layers)
    return lambda k, q: (at + m @ place(k, q), m @ way(k, q))


def _dots(p, on, list_, paint, layers="nf", sides=7, lift=.012, sway=0.0):
    """Round spots on something turned: (row, angle in degrees, size)."""
    for k, angle, size in list_:
        at, up = on(k, math.radians(angle))
        side = unit(np.cross(up, (0, 1, .01)))
        other = np.cross(up, side)
        p.bit([at + up * lift + (side * math.cos(q) + other * math.sin(q) * .86) * size for q in np.arange(sides) / sides * 2 * np.pi], up, [(0, i, i + 1) for i in range(1, sides - 1)], paint, sway, layers)


def _bell_cap(p, at, size, tilt, sides, layers, dots=True, sway=0.0):
    """The hat of a lamp mushroom, hanging from `at`: dark above, bright toward its rim, and brightest inside."""
    rows = [(.012, .0, "top"), (.13, -.025, "top"), (.235, -.12, "top"), (.30, -.28, "cap"), (.335, -.46, "cap"), (.39, -.60, "rim"), (.485, -.69, "rim"), (.45, -.70, "gill"), (.30, -.60, "gill"), (.10, -.52, "gill")]
    if layers == "f":
        rows = [rows[k] for k in (0, 2, 4, 6, 9)]
    on = _turned(p, at, [(r * size, y * size, name) for r, y, name in rows], sides, tilt, .05, 5, sway, layers)
    if dots:
        _dots(p, on, [(3.1, 20, .040 * size), (3.7, 75, .055 * size), (2.6, 118, .036 * size), (3.6, 160, .046 * size), (2.8, 205, .050 * size), (3.9, 238, .034 * size), (3.2, 285, .056 * size), (3.9, 330, .040 * size), (2.0, 340, .032 * size)],
              "dot", "n", 7, .010, sway)


def lamp_mushroom():
    """It stands beside a road and hangs its hat over it like a street lamp, toward +X. A little frill round its stalk, and two
    small ones at its foot that have not opened yet."""
    p = Plant("lamp_mushroom", {"stalk": ("e9dcc0", "a99a9c"), "top": ("e8743f", "e8743f"), "cap": ("f6a044", "f6a044"), "rim": ("ffd367", "ffd367"), "gill": ("fff2b0", "fff2b0"), "dot": ("fff0b4", "fff0b4"), "moss": ("6f9f63", "456f55")},
              seed=311, codes={"top": GLOW, "cap": GLOW, "rim": GLOW, "gill": GLOW, "dot": GLOW})
    line = [(0, -.10, 0), (.01, .30, .01), (-.02, .85, .02), (.03, 1.42, 0), (.22, 1.86, -.01), (.52, 2.05, 0), (.80, 1.93, 0)]
    foot = lambda a, metres: 1 + .55 * math.exp(-max(metres, 0) / .16) + .05 * np.cos(3 * a)
    p.tube(line, [.115, .085, .072, .064, .052, .042, .036], "stalk", 8, 3, shape=foot, end="open", layers="nf", sway=[0, 0, 0, 0, .004, .009, .012])
    for layers, sides in (("n", 14), ("f", 7)):
        _bell_cap(p, (.815, 1.95, 0), 1.0, (0, 0, -9), sides, layers, layers == "n", .012)
    _turned(p, (.012, 1.50, 0), [(.062, .02, "stalk"), (.12, -.015, "stalk"), (.165, -.075, "dot"), (.125, -.065, "stalk")], 10, (0, 0, -14), .10, 5)
    for x, z, high, size, lean in ((-.24, .14, .46, .40, 14), (.13, -.27, .27, .27, -20)):
        p.tube([(x, -.05, z), (x * 1.06, high * .5, z * 1.06), (x * 1.25, high, z * 1.25)], [.045 * size * 2, .032 * size * 2, .026 * size * 2], "stalk", 6, 1, end="open", layers="n")
        _bell_cap(p, (x * 1.26, high + .02, z * 1.26), size, (0, 0, lean * .5), 9, "n", False)
    p.blob((-.02, -.02, .01), (.30, .10, .27), "moss", 9, 4, bumps=.10, layers="n")
    return p


def table_mushroom():
    """A mushroom as wide as a table, low enough to jump on, and springy (wild.gd): rose above with pale spots, light below."""
    p = Plant("table_mushroom", {"stalk": ("eadfca", "a69aa6"), "cap": ("e0588a", "983a78"), "edge": ("f79ab4", "f79ab4"), "gill": ("ffe3a0", "ffe3a0"), "dot": ("fff3c4", "fff3c4"), "moss": ("6f9f63", "456f55")},
              seed=312, codes={"edge": GLOW, "gill": GLOW, "dot": GLOW})
    foot = lambda a, metres: 1 + .40 * math.exp(-max(metres, 0) / .14) + .05 * np.cos(4 * a + 1)
    p.tube([(0, -.08, 0), (.02, .20, .01), (.01, .46, 0), (0, .70, 0)], [.215, .165, .140, .175], "stalk", 10, 2, shape=foot, end="open", layers="nf")
    rows = [(.002, .958, "cap"), (.24, .945, "cap"), (.46, .895, "cap"), (.66, .795, "cap"), (.77, .69, "cap"), (.795, .635, "edge"), (.76, .600, "edge"), (.70, .625, "gill"), (.42, .665, "gill"), (.13, .69, "gill")]
    on = _turned(p, (0, 0, 0), rows, 18, (0, 0, 0), .028, 5, 0.0, "n", .1)
    _turned(p, (0, 0, 0), [rows[k] for k in (0, 2, 4, 6, 9)], 9, (0, 0, 0), .028, 5, 0.0, "f", .1)
    # (Each spot lies in the middle of one of the flat pieces the hat is made of, or its edge would sink into the next.)
    spots = [(k + .5, (i + .5) * 20 + math.degrees(.1), size) for k, i, size in ((0, 6, .075), (1, 1, .080), (1, 10, .085), (1, 14, .060), (2, 3, .082), (2, 7, .066), (2, 12, .072), (2, 17, .078), (3, 5, .058), (3, 9, .060), (3, 15, .056), (3, 0, .050))]
    _dots(p, on, spots, "dot", "n", 8, .008)
    _dots(p, on, [(k, q, size * 1.4) for k, q, size in spots[1:3] + spots[4:8]], "dot", "f", 5, .02)
    # Two small ones that lean out from under it.
    for angle, out, high, size in ((200, .34, .36, .20), (245, .30, .22, .13)):
        o = ring(angle, 1)
        p.tube([o * out * .75 + (0, -.05, 0), o * out + (0, high * .55, 0), o * out * 1.32 + (0, high, 0)], [size * .26, size * .19, size * .16], "stalk", 6, 1, end="open", layers="n")
        _turned(p, o * out * 1.34 + (0, high, 0), [(.01, size * .52, "cap"), (size * .55, size * .42, "cap"), (size, size * .02, "edge"), (size * .85, -size * .04, "gill"), (.02, size * .04, "gill")], 9, (0, 0, 0), .04, 4)
    p.blob((0, -.03, 0), (.42, .11, .40), "moss", 10, 4, bumps=.12, layers="n")
    return p


def glow_caps():
    """A handful of thin ones that shine like mint and grow in the grass by night, each hat with a bright rim."""
    p = Plant("glow_caps", {"stalk": ("cfe9d8", "7fa6a6"), "cap": ("6fd9c0", "6fd9c0"), "rim": ("d9fff0", "d9fff0")}, seed=313, codes={"cap": GLOW, "rim": GLOW})
    for angle, out, high, size, lean in ((10, .03, .44, .098, .05), (80, .11, .30, .078, .07), (150, .13, .20, .062, .06), (215, .10, .34, .084, .08), (275, .15, .24, .066, .09)):
        o = ring(angle, 1)
        top = o * (out + lean) + (0, high, 0)
        p.tube([o * out + (0, -.03, 0), o * (out + lean * .3) + (0, high * .55, 0), top], [.013, .010, .009], "stalk", 4, 1, sway=[0, .02, .05], end="open", layers="n")
        _turned(p, top, [(.004, size * .95, "cap"), (size * .55, size * .62, "cap"), (size, -size * .10, "rim"), (.01, size * .10, "rim")], 7, (o[2] * 14, 0, -o[0] * 14), 0.0, 4, .05)
        if high > .18:
            _turned(p, top, [(.004, size * 1.0, "cap"), (size * 1.25, -size * .10, "rim")], 4, (0, 0, 0), 0.0, 4, .05, "f")
            p.tube([o * out + (0, -.03, 0), top], [.012, .010], "stalk", 3, 1, sway=[0, .05], end="open", layers="f")
    return p


def heather():
    """A cushion of heather: slender spikes of small rose bells that stand close together, green below."""
    p = Plant("heather", {"green": ("6f9a62", "476f55"), "bloom": ("cf6fae", "93508c"), "tip": ("eca0cc", "b36aa8")}, seed=314)
    heart = np.array([0, -.12, 0], F)
    spike = [(0, 0), (.20, .150), (.27, .070), (.50, .130), (.57, .055), (.78, .085), (1, 0), (.78, -.085), (.57, -.055), (.50, -.130), (.27, -.070), (.20, -.150)]
    for i in range(11):
        # (Three-sided and not flat: from every side a spike, and never a thin line.)
        o = ring(i * 137.5 + p.rng.uniform(-14, 14), 1)
        out = math.sqrt((i + .2) / 11) * .19
        high = .38 * (1 - .34 * (out / .19) ** 2) * p.rng.uniform(.86, 1.14)
        root, top = o * out * .55 + (0, .03, 0), o * (out * 1.12) + (0, high, 0)
        name = "bloom" if i % 5 in (0, 2, 3) else "tip"
        p.tube([root, root + (top - root) * .36, root + (top - root) * .54, root + (top - root) * .72, top], [.012, .040, .023, .031, .004], ["green", name, name, name, "tip"], 3, 1,
               [.01, .03, .04, .05, .07], end="open", first=o, layers="n", facing=(0, .5, 0))
    for i in range(7):
        o = ring(i * 51.4 + 20, 1)
        p.leaf(o * .05 + (0, .01, 0), unit(o + (0, .75, 0)), (0, 1, 0), .21, .8, "green", THREE, sway=.02, bend=.10, normal=unit(o * .6 + (0, 1, 0)), veins=False)
    for k, angle in enumerate((20, 95, 170, 245, 320)):
        o = ring(angle, 1)
        at = o * .05 + (0, .05, 0)
        p.leaf(at, unit(o * .62 + (0, 1, 0)), o + (0, .4, 0), .32, 1.35, "tip" if k % 2 else "bloom", spike, sway=.05, bend=.1, normal=unit(o + (0, .9, 0)), layers="f", veins=False)
    p.leaf((0, .02, 0), (.3, .5, .2), (0, 1, 0), .24, 1.0, "green", THREE, sway=.02, normal=(0, 1, 0), layers="f", veins=False)
    return p


def gnome():
    """Half a metre with his hat on: a pointed hat with a soft tip, a beard, a coat and boots. He looks along -Z (gnomes.gd)."""
    p = Plant("gnome", {"hat": ("dc4a3c", "9c2f40"), "coat": ("6686b4", "435a86"), "beard": ("f8f1e4", "cbbfc6"), "skin": ("f4c6a4", "cc9486"), "nose": ("f0a08a", "c4727c"), "boot": ("7d5641", "563b31"), "eye": ("3a2a30", "2a1e26")}, seed=315)
    for s in (-1, 1):
        p.blob((s * .056, .030, -.022), (.044, .034, .066), "boot", 7, 4)
    _turned(p, (0, 0, 0), [(.060, .270, "coat"), (.098, .235, "coat"), (.132, .165, "coat"), (.150, .085, "coat"), (.142, .050, "coat"), (.060, .046, "coat")], 10)
    _turned(p, (0, 0, 0), [(.133, .162, "boot"), (.139, .158, "boot"), (.144, .137, "boot"), (.139, .132, "boot")], 10)
    p.blob((0, .298, -.004), (.088, .078, .084), "skin", 9, 5)
    # Arms that hang a little out from the coat, and mittens.
    for s in (-1, 1):
        p.tube([(s * .085, .238, 0), (s * .132, .195, -.012), (s * .150, .140, -.030)], [.036, .034, .030], "coat", 6, 1, end="open", layers="n")
        p.blob((s * .152, .122, -.034), (.030, .032, .030), "hat", 6, 4)
    # The beard falls over his chest in three locks; a round nose above it; the eyes are just under the brim.
    p.blob((0, .262, -.058), (.082, .058, .046), "beard", 9, 5, heart=(0, .30, .06))
    for x, low, wide in ((-.042, .185, .026), (.042, .185, .026), (0, .150, .034)):
        p.tube([(x, .262, -.082), (x * .9, (low + .262) / 2, -.112), (x * .5, low, -.120)], [wide * 1.15, wide, wide * .35], "beard", 6, 1, end="tip", layers="n")
    p.blob((0, .300, -.098), (.027, .025, .025), "nose", 7, 5)
    for s in (-1, 1):
        p.blob((s * .038, .321, -.084), (.010, .0145, .007), "eye", 6, 4)
    # (The brim is told from below upward, so that it lies in its own shade.)
    _turned(p, (0, .350, 0), [(.088, -.012, "hat"), (.112, -.008, "hat"), (.114, .012, "hat"), (.098, .030, "hat")], 10, (-5, 0, 0))
    p.tube([(0, .362, 0), (0, .438, .006), (.008, .515, .030), (.026, .565, .072), (.038, .567, .104)], [.104, .074, .042, .022, .010], "hat", 8, 2, end="tip", layers="n")
    # From far away: a hat, a beard and a coat.
    _turned(p, (0, 0, 0), [(.02, .30, "coat"), (.10, .24, "coat"), (.142, .02, "coat")], 5, layers="f")
    p.blob((0, .258, -.062), (.080, .085, .056), "beard", 5, 3, layers="f")
    _turned(p, (0, .335, 0), [(.004, .25, "hat"), (.044, .17, "hat"), (.112, 0, "hat")], 5, layers="f")
    return p


MODELS = {make.__name__: make for make in (bird_house, tit, kite, gnome_house, lamp_mushroom, table_mushroom, glow_caps, heather, gnome)}
