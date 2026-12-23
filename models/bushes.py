"""The bushes and ferns of the nature kit (scripts/nature.gd, and what they are made with: leafy.py)."""
import math

import numpy as np

from leafy import *

TWIG = ("8a6b58", "5d463c")


def bush():
    """Round and soft."""
    p = Plant("bush", {"bark": TWIG, "leaf": ("78b965", "4b8f5b"), "light": ("a5d070", "73ab61"), "deep": ("5ba05c", "3b7c53")}, seed=101)
    clumps = [(-.42, .36, .10, .58, .46, .54), (.46, .34, .06, .56, .44, .52), (.04, .34, -.44, .54, .42, .48), (.02, .68, .02, .60, .50, .56)]
    p.crown(clumps, each=92, long=.32, outline=APPLE_TWIG, droop=.55, lift=.35, bare=.9, sides=8, rows=5, dabs=1, core="deep", fins=.42, sway=(.02, .05), bumps=.14, flat=.9, jitter=.24, far=.45, far_leaf=THREE)
    return p


def bush_low():
    p = Plant("bush_low", {"bark": TWIG, "leaf": ("8ac466", "5a985b"), "light": ("b6d978", "82b365"), "deep": ("69aa5c", "468957")}, seed=103)
    clumps = [(-.45, .20, .05, .50, .32, .46), (.12, .28, -.12, .56, .40, .52), (.58, .17, .16, .42, .28, .40)]
    p.crown(clumps, each=100, long=.26, outline=BLUNT, droop=.5, lift=.35, bare=.9, sides=8, rows=4, dabs=1, core="deep", fins=.42, sway=(.02, .05), bumps=.16, flat=.9, jitter=.24, far=.45, far_leaf=THREE)
    return p


def currant():
    """Red berries hang in it like strings of beads."""
    p = Plant("currant", {"bark": TWIG, "leaf": ("7dbb62", "519359"), "light": ("abd36f", "78af62"), "deep": ("60a55d", "407f54"), "berry": ("e0333a", "a52035")}, seed=105)
    for k in range(5):
        o = ring(k * 72 + 10, 1)
        p.tube([o * .06, o * .20 + (0, .35, 0), o * .42 + (0, .72, 0)], [.022, .018, .010], "bark", 4, 1)
    clumps = [(-.38, .58, .12, .46, .40, .44), (.40, .56, .02, .46, .40, .44), (.0, .52, -.38, .44, .38, .40), (.05, .56, .40, .42, .36, .38), (.0, .88, .0, .46, .38, .44)]
    p.crown(clumps, each=62, long=.27, outline=BLUNT, droop=.6, lift=.35, bare=.9, sides=7, rows=4, dabs=1, core="deep", fins=.45, sway=(.02, .05), bumps=.16, flat=.9, jitter=.24, far=.5, far_leaf=THREE, far_core="leaf")
    c = np.array([q[:6] for q in clumps], F)
    strings = []
    for k in range(13):
        # A string of them comes out from under the leaves, all the way round.
        o = ring(k * 360 / 13 + p.rng.normal(0, 6), 1)
        far = max((c[i, :3] @ o) + float(np.linalg.norm(c[i, 3:] * o)) for i in range(4))
        at = o * far * (.84 if k % 2 else .92) + np.array([0, .58 + (.16 if k % 2 == 0 else -.08) + p.rng.normal(0, .03), 0])
        for j in range(3):
            p.blob(at - (0, .088 * j, 0) + p.rng.normal(0, .010, 3), .055 - .007 * j, "berry", 4, 3, .05, turn=(0, 30 * j + 50 * k, 0), leaves=(.06, .46))
        strings.append(at - (0, .09, 0))
        p.blob(at - (0, .08, 0), (.07, .15, .07), "berry", 3, 2, .05, turn=(0, 50 * k, 0), layers="f")
    p.mark_all("fruit", strings)
    return p


def blueberry():
    """Low, and full of blue berries: a mat for the floor of the forest. Cheap, because there are hundreds of them."""
    p = Plant("blueberry", {"leaf": ("74b36b", "4b8b5e"), "light": ("a3cb77", "70a566"), "deep": ("569359", "387252"), "berry": ("5b6cc0", "3c4685"), "red": ("d9774f", "a24f3f")}, seed=107)
    a = np.arange(8) / 8 * 2 * np.pi
    edge = [np.array([math.cos(q) * .46 * (1 + .16 * math.sin(3 * q)), -.02, math.sin(q) * .42 * (1 + .16 * math.sin(3 * q))]) for q in a]
    top = [q * (.60, 0, .60) + np.array([0, .17, 0]) for q in edge]
    points = edge + top + [np.array([0, .20, 0])]
    p.bit(points, np.array([unit(q * (1, 0, 1) + (0, .45, 0)) for q in points]), [c for i in range(8) for c in ((i, (i + 1) % 8, 8 + i), ((i + 1) % 8, 8 + (i + 1) % 8, 8 + i), (16, 8 + i, 8 + (i + 1) % 8))], "deep")
    berries = []
    for k in range(26):
        # Upright twigs, all over it.
        far = math.sqrt((k + .5) / 26)
        o = ring(k * 137.5, 1)
        at = o * far * .47 + (0, .20 * (1 - far ** 2) - .02, 0)
        way = unit(o * (.15 + .55 * far) + (0, 1, 0) + p.rng.normal(0, .16, 3))
        face = o + p.rng.normal(0, .5, 3)
        name = "red" if k % 13 == 5 else "light" if p.rng.random() < .45 - .2 * far else "leaf"
        p.leaf(at, way, face, .225 * (.8 + .4 * p.rng.random()), 1.05, name, APPLE_TWIG, .03, .12, .1, normal=unit(o * .5 * far + (0, 1, 0) + p.rng.normal(0, .15, 3)))
        if k % 5 in (1, 3):
            berries.append(at + way * .135 + ring(k * 77, .035) + o * .03)
            p.blob(berries[-1], .043, "berry", 5, 3, .02, leaves=(.05, .46))
    p.mark_all("fruit", berries)
    # From afar: the mat itself with a lighter top, a few twigs and dabs of blue.
    p.bit(points, np.array([unit(q * (1, 0, 1) + (0, .55, 0)) for q in points]), [c for i in range(8) for c in ((i, (i + 1) % 8, 8 + i), ((i + 1) % 8, 8 + (i + 1) % 8, 8 + i))], "deep", 0.0, "f")
    p.bit(top + [np.array([0, .23, 0])], (0, 1, 0), [(8, i, (i + 1) % 8) for i in range(8)], "leaf", .02, "f")
    for k in range(14):
        o = ring(k * 137.5, 1)
        out = math.sqrt((k + .5) / 14)
        at = o * .44 * out
        side = ring(k * 137.5 + 90 + p.rng.normal(0, 25), .115)
        low = .15 * (1 - out ** 2)
        p.bit([at + side + (0, low, 0), at - side + (0, low, 0), at + o * .12 * out + (0, low + .20 - .03 * out, 0)], unit(o * .6 * out + (0, 1, 0)), [(0, 1, 2)], ("light", "leaf", "light", "deep")[k % 4], .03, "f")
    for at in berries[::2]:
        p.bit([at + (0, .062, 0), at + (.052, -.02, .02), at + (-.044, -.02, .035), at + (.0, -.02, -.054)], (0, 1, 0), [(0, 1, 2), (0, 2, 3), (0, 3, 1)], "berry", .02, "f")
    return p


def juniper():
    """Prickly, blue-green, and shaped like a flame."""
    p = Plant("juniper", {"leaf": ("5d9b7c", "3c7365"), "light": ("8fc09a", "5f9681"), "deep": ("477f6b", "2f6058"), "berry": ("56639f", "3b4375")}, seed=109)
    for x, z, r, h in [(0, 0, .34, 2.15), (.30, .10, .27, 1.55), (-.26, .16, .27, 1.75), (.02, -.28, .26, 1.35)]:
        lean = np.array([x * .35, 0, z * .35])
        for layer in "nfs":
            p.tube([(x, 0, z), np.array([x, h * .30, z]) + lean * .3, np.array([x, h * .66, z]) + lean * .7, np.array([x, h * .95, z]) + lean],
                   [q * (1.12 if layer == "f" else 1) for q in (r * .62, r * .92, r * .62, .02)], "deep", 7 if layer == "n" else 5, 2 if layer == "n" else 1, [.0, .01, .03, .05], layers=layer, leaves=(.22, .13))
        many = int(48 * h * r * 1.6)
        for n0 in range(many):
            t = (n0 + p.rng.random()) / many
            a = n0 * 2.4 + p.rng.random()
            y = t ** .85
            wide = r * (.62 + 1.2 * y) if y < .25 else r * (1.06 - (y - .25) / .75 * .98)
            o = ring(math.degrees(a), 1)
            at = np.array([x, h * y * .92 + .04, z]) + lean * y + o * wide * .90
            long = .34 * (1 - .35 * y) * (.8 + .4 * p.rng.random())
            name = ("light" if p.rng.random() < .25 + .35 * y else "leaf") if p.rng.random() < .8 else "deep"
            way = unit(o * (.62 - .35 * y) + (0, 1, 0) + p.rng.normal(0, .12, 3))
            p.leaf(at - way * long * .3, way, o if p.rng.random() < .5 else np.cross(o, (0, 1, 0)), long, .95, name, THREE, [.02 + .03 * y] * 6, .0, normal=unit(o + (0, .35, 0)), veins="needles")
            if n0 % 3 == 0:  # (from afar: fewer, larger, one triangle each)
                side = unit(np.cross(way, o)) * long * .42
                p.bit([at - way * long * .4 - side, at - way * long * .4 + side, at + way * long * 1.05], np.array([unit(o + (0, .35, 0))] * 3), [(0, 1, 2)], "leaf" if name == "deep" else name, .03, "f")
            if p.rng.random() < .10 and .1 < y < .7:
                p.blob(at + o * .07, .030, "berry", 4, 2, .02)
    return p


def lilac():
    """In bloom: the whole yard smells of it."""
    p = Plant("lilac", {"bark": ("8d7a68", "64544a"), "leaf": ("7aba69", "4f925d"), "light": ("a5d174", "74ab64"), "deep": ("60a462", "408057"), "bloom": ("bfa0de", "8f74b8"), "bud": ("dccaf0", "ab93cd")}, seed=111, codes={"bark": BARK})
    for k in range(4):
        o = ring(k * 90 + 25, 1)
        p.tube([o * .10 + (0, -.1, 0), o * .22 + (0, .7, 0), o * .52 + (0, 1.5, 0)], [.060, .048, .025], "bark", 5, 1)
    clumps = [(-.72, 1.30, .15, .72, .66, .68), (.74, 1.35, .05, .72, .66, .68), (.02, 1.27, -.74, .68, .64, .62), (.05, 1.23, .72, .66, .62, .60), (.0, 2.0, .0, .80, .70, .76)]
    p.crown(clumps, each=33, long=.46, outline=APPLE_TWIG, droop=.6, lift=.4, bare=.6, sides=7, rows=4, dabs=1, core="deep", fins=.40, sway=(.03, .06), bumps=.14, flat=.9, jitter=.24, far=.55, far_leaf=THREE)
    c = np.array([q[:6] for q in clumps], F)
    for i in range(len(c)):
        for n0 in spread(7 if i < 4 else 11, i * 1.9):
            if n0[1] < -.05:
                continue
            at = c[i, :3] + n0 * c[i, 3:] * .94
            if p._inside(at, c, i):
                continue
            n = unit(n0 / c[i, 3:] * (1, .8, 1) + (0, .75, 0))
            _cluster(p, at - n * .06, n, .50 + .14 * p.rng.random(), .165, "bloom", "bud")
    return p


def _cluster(p, at, up, high, thick, low, top, sway=.05, florets=6):
    """A cone of small flowers: a soft body, and the outermost flowers standing out of it all the way up."""
    up, at = unit(up), np.asarray(at, F)
    side = unit(np.cross(up, (0, 0, 1) if abs(up[2]) < .9 else (1, 0, 0)))
    other = np.cross(up, side)
    p.tube([at, at + up * high * .28, at + up * high * .66, at + up * high * .98], [thick * .55, thick * .88, thick * .54, .012], low, 4, 1, sway, end="open", layers="n", first=side, leaves=(.075, .36))
    p.tube([at, at + up * high * .35, at + up * high], [thick * .7, thick * 1.05, .012], low, 3, 1, sway, end="open", layers="f")
    for k in range(florets):
        t = (k + .3) / florets
        a = k * 2.4
        o = math.cos(a) * side + math.sin(a) * other
        r = thick * (.62 + 1.2 * t if t < .3 else .98 - (t - .3) / .7 * .84)
        way = unit(o * .8 + up * (.45 - t * .1) + unit(p.rng.normal(0, 1, 3)) * .45)
        p.leaf(at + up * high * t + o * r * .72 - way * .03, way, o + up if k % 2 else np.cross(o, up), .17 * (1.1 - .45 * t), 1.6, top if k % 3 != 1 else low, ROUND if k % 4 == 0 else KITE,
               sway, 0, normal=unit(o + up * .5 + (0, .3, 0)))


def _rose(p, at, up, size, outer, inner, sway=.04):
    """Petals round petals."""
    from flowers import _petals
    turn = p.rng.random() * 6
    _petals(p, at, up, size, 5, outer, .30, .80, .30, sway=sway, turn=turn, wave=.16)
    _petals(p, np.asarray(at, F) + unit(up) * size * .10, up, size * .64, 4, inner, .55, .78, .28, sway=sway, turn=turn + .6, wave=.12)
    _petals(p, np.asarray(at, F) + unit(up) * size * .22, up, size * .34, 3, outer, .9, .7, 0, sway=sway, turn=turn + 1)


def rose_bush():
    p = Plant("rose_bush", {"bark": TWIG, "leaf": ("6bab62", "458358"), "light": ("95c46e", "669d60"), "deep": ("50905a", "367050"), "rose": ("f08f9c", "c25f77"), "heart": ("fbc6c6", "d793a0")}, seed=113)
    for k in range(4):
        o = ring(k * 90 + 40, 1)
        p.tube([o * .10 - (0, .05, 0), o * .22 + (0, .35, 0)], [.026, .018], "bark", 4, 1)
    clumps = [(-.36, .37, .08, .46, .42, .44), (.38, .38, .0, .46, .43, .44), (.0, .35, -.36, .44, .40, .38), (.02, .36, .36, .42, .40, .36), (.0, .72, .0, .44, .40, .42)]
    p.crown(clumps, each=64, long=.29, outline=APPLE_TWIG, droop=.5, lift=.4, bare=.9, sides=7, rows=4, dabs=1, core="deep", fins=.42, sway=(.02, .05), bumps=.16, flat=.95, jitter=.24, far=.45, far_leaf=THREE)
    c = np.array([q[:6] for q in clumps], F)
    for i in range(len(c)):
        for n0 in spread(9, i * 1.7 + .3):
            at = c[i, :3] + n0 * c[i, 3:] * 1.08
            if n0[1] < -.15 or p._inside(at, c, i):
                continue
            n = unit(n0 / c[i, 3:] + (0, .4, 0))
            _rose(p, at, n, .135 + .03 * p.rng.random(), "rose", "heart")
            side = unit(np.cross(n, p.rng.normal(0, 1, 3)))
            p.leaf(at + n * .02 - side * .15, side, n, .30, 1.15, "rose", ROUND, .04, 0, normal=n, layers="f")
            p.leaf(at + n * .05 - side * .075, side, n, .16, 1.2, "heart", KITE, .04, 0, normal=n, layers="f")
    return p


def _fern_afar(p, count, long, wide, rise, sway=.10):
    """The leaves of a fern as arched kites, for one that stands far away."""
    for k in range(count):
        o = ring(k * 360 / count + 9, 1)
        across = np.array([-o[2], 0, o[0]], F)
        far = long * (.88 + .24 * p.rng.random())
        foot, mid, tip = o * .05, o * far * .48 + (0, far * rise * .66, 0), o * far * .97 + (0, far * rise * .30, 0)
        p.bit([foot, mid + across * wide * .52, mid - across * wide * .52, mid + o * far * .24 + across * wide * .30 - (0, far * rise * .10, 0), mid + o * far * .24 - across * wide * .30 - (0, far * rise * .10, 0), tip],
              unit(o * .35 + (0, 1, 0)), [(0, 1, 2), (1, 3, 4), (1, 4, 2), (3, 5, 4)], ["deep", "leaf", "leaf", "leaf", "light", "light"], [0, sway * .3, sway * .3, sway * .6, sway * .6, sway], "f")


def fern():
    p = Plant("fern", {"leaf": ("7dbd60", "4f8f56"), "light": ("abd672", "74b061"), "deep": ("63a75a", "417f53")}, seed=115)
    for k in range(8):
        p.fern(ring(k * 45, .05), k * 45 + p.rng.normal(0, 7), .72 * (.82 + .3 * p.rng.random()), .19, ("leaf", "leaf", "deep")[k % 3], "light", .95 + .25 * p.rng.random(), 9)
    _fern_afar(p, 10, .72, .19, 1.05)
    return p


def fern_big():
    """As high as her shoulders, with new leaves still rolled up in the middle."""
    p = Plant("fern_big", {"leaf": ("6fb35e", "458654"), "light": ("9fcf6d", "6aa75e"), "deep": ("569a57", "39764f"), "new": ("c0dd84", "8bb769")}, seed=117)
    for k in range(9):
        p.fern(ring(k * 40, .07), k * 40 + p.rng.normal(0, 6), 1.10 * (.85 + .28 * p.rng.random()), .28, ("leaf", "deep", "leaf")[k % 3], "light", 1.0 + .22 * p.rng.random(), 12, .13)
    for k in range(3):
        o = ring(k * 120 + 30, 1)
        high = .62 + .12 * k
        roll = [o * .05, o * .10 + (0, high, 0)]
        for a in range(4):
            q = a / 3 * 5.0
            r = .080 * (1 - a / 3 * .70)
            roll.append(o * (.10 + .080 - r * math.cos(q)) + (0, high + r * math.sin(q) + .01, 0))
        p.tube(roll, [.018, .015] + [.016, .016, .014, .012], "new", 3, 1, [0, .03] + [.04] * 4)
    _fern_afar(p, 11, 1.10, .28, 1.1, .13)
    return p


def raspberry():
    """Canes that bend under their berries."""
    p = Plant("raspberry", {"bark": ("a07a5c", "6d4f40"), "leaf": ("84c069", "56985c"), "light": ("abd57c", "79b065"), "deep": ("68a95e", "458656"), "berry": ("e2526a", "ab3350")}, seed=119)
    clumps = [(-.26, .34, .10, .40, .34, .38), (.28, .32, -.04, .40, .34, .36), (.02, .52, .02, .38, .32, .36)]
    p.crown(clumps, each=66, long=.32, outline=APPLE_TWIG, droop=.6, lift=.45, bare=.9, sides=7, rows=4, dabs=1, core="deep", fins=.45, sway=(.02, .05), bumps=.18, size=.80, flat=1, far=.5, far_leaf=THREE)
    berries = []
    for k in range(6):
        a = k * 60 + p.rng.normal(0, 8)
        o, far = ring(a, 1), .52 + .14 * p.rng.random()
        high = .92 + .30 * p.rng.random()
        line = p.tube([o * .16, o * far * .45 + (0, high * .72, 0), o * far * .95 + (0, high, 0), o * far * 1.35 + (0, high * .78, 0)], [.018, .015, .012, .006], "bark", 3, 3, [0, .02, .05, .07])
        for j, i in enumerate((4, 5, 6, 7, 8, 9)):
            q = line[min(i, len(line) - 1)]
            way = unit(ring(a + (80 if j % 2 else -80) + p.rng.normal(0, 15), 1) + o * .4 + (0, -.25, 0))
            p.leaf(q, way, unit((0, 1, 0) + o * .5), .33 * (.85 + .3 * p.rng.random()), 1.0, ("leaf", "light", "leaf", "light")[(j + k) % 4], APPLE_TWIG, .02 + .05 * i / 9, .4, normal=unit((0, .8, 0) + way * .5))
        p.leaf(line[-1], unit(o + (0, -.6, 0)), (0, 1, 0), .32, 1.0, "light", APPLE_TWIG, .08, .3, normal=unit((0, 1, 0) + o * .5))
        for q, way, name in ((line[5], unit(o + (0, .1, 0)), "leaf"), (line[7], unit(o + (0, -.35, 0)), "light")):
            p.leaf(q - way * .22, way, (0, 1, 0), .52, 1.15, name, THREE, .05, .3, normal=unit((0, 1, 0) + o * .5), layers="f")
        p.blob(line[8] - (0, .09, 0), (.085, .075, .085), "berry", 3, 2, .06, layers="f")
        for j in range(3):
            q = line[7 + j] + ring(a + 90 * j, .05) - (0, .08, 0)
            p.blob(q, (.050, .062, .050), "berry", 5, 3, .07, leaves=(.035, .46))
            berries.append(q)
    p.mark_all("fruit", berries)
    return p


def hedge():
    """A piece of a clipped hedge, 1.2 metres long (along x), 0.9 high. Its ends are open, so that pieces grow into each other."""
    p = Plant("hedge", {"leaf": ("66a95d", "428356"), "light": ("8fc268", "609b5b"), "deep": ("4d9256", "34724e")}, seed=121)
    half, high = .32, .92
    for layer, w in (("n", .92), ("f", 1.0), ("s", .84)):
        c = [(z * w, y * w) for z, y in [(-half, 0), (-half * 1.04, high * .5), (-half * .92, high * .90), (-half * .55, high), (half * .55, high), (half * .92, high * .90), (half * 1.04, high * .5), (half, 0)]]
        for i in range(len(c) - 1):
            (z0, y0), (z1, y1) = c[i], c[i + 1]
            n0, n1 = unit((0, max(y0 - .55, 0) * 2.2, z0 * 1.4)), unit((0, max(y1 - .55, 0) * 2.2, z1 * 1.4))
            p.bit([(-.6, y0, z0), (.6, y0, z0), (.6, y1, z1), (-.6, y1, z1)], np.array([n0, n0, n1, n1]), [(0, 1, 2), (0, 2, 3)], "leaf" if i in (2, 3, 4) else ["deep", "deep", "leaf", "leaf"], 0, layer, painted_leaves(4, .19))
    for k in range(92):
        x = -.6 + 1.2 * ((k * .618) % 1)
        t = (k + .5) / 92
        if t < .30:
            at, n = np.array([x, .10 + .80 * p.rng.random(), -half]), np.array([0, .15, -1.])
        elif t < .60:
            at, n = np.array([x, .10 + .80 * p.rng.random(), half]), np.array([0, .15, 1.])
        else:
            at, n = np.array([x, high, half * (2 * p.rng.random() - 1) * .95]), np.array([0, 1., 0])
        any_way = unit(p.rng.normal(0, 1, 3) - n * (p.rng.normal(0, 1)))
        way = unit(n * .62 + any_way * .55 + (0, .25, 0))
        way[0] = np.clip(way[0], -.5, .5)
        size = .23 * (.8 + .4 * p.rng.random())
        name = "light" if at[1] > .7 and p.rng.random() < .55 else "deep" if at[1] < .35 and p.rng.random() < .5 else "leaf"
        up = n if p.rng.random() < .5 else np.cross(n, any_way)
        face = unit(n + (0, .3, 0) + p.rng.normal(0, .12, 3))
        p.leaf(at - way * size * .45, way, up, size, 1.0, name, BLUNT, .015, .1, normal=face)
        if k % 2 == 0:  # (from afar: half of them, larger and each one triangle)
            side = unit(np.cross(way, up)) * size * .62
            p.bit([at - way * size * .5 - side, at - way * size * .5 + side, at + way * size * 1.05], np.array([face] * 3), [(0, 1, 2)], name, 0, "f")
    return p


MODELS = {f.__name__: f for f in (bush, bush_low, currant, blueberry, juniper, lilac, rose_bush, fern, fern_big, raspberry, hedge)}
