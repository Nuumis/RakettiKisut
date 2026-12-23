"""Flowers, grasses and other small plants of the nature kit, and those that stand in water
(scripts/nature.gd, and what they are made with: leafy.py).

They are a little bigger than life, as a picture book draws them, and cheap: a clump of a few of them is
one model of 30 to 150 triangles, because hundreds of them are seen at once."""
import math

import numpy as np

from leafy import *

GREEN = ("6fb35c", "478a55")
FRESH = ("93cb66", "61a05b")


def _stalk(p, at, way, high, paint="green", lean=.12, thick=.011, sway=.07, base=.0):
    """A stalk that bends a little to `way` (degrees): gives back its top and which way it points there."""
    at, o = np.asarray(at, F), ring(way, 1)
    top = at + (0, high, 0) + o * lean
    p.tube([at - (0, .03, 0), at + (0, high * .55, 0) + o * lean * .25, top], [thick * 1.2, thick, thick * .8], paint, 3, 1, [0, sway * .4, sway], end="open", layers="n")
    return top, unit((0, high * .5, 0) + o * lean * 1.4)


def _frame(up):
    """Two ways at right angles to `up`."""
    up = unit(up)
    side = unit(np.cross(up, (0, 0, 1) if abs(up[2]) < .9 else (1, 0, 0)))
    return side, np.cross(up, side)


def _button(p, at, up, wide, high, paint, sides=5, sway=.07, leaves=None):
    """The middle of a daisy: a small dome. `leaves`: dabs that the shader paints on it, see leafy.painted_leaves()."""
    up, (side, other), at = unit(up), _frame(up), np.asarray(at, F)
    points = [at + (math.cos(a) * side + math.sin(a) * other) * wide for a in np.arange(sides) / sides * 2 * math.pi] + [at + up * high]
    p.bit(points, [unit(q - at + up * wide * .9) for q in points], [(sides, i, (i + 1) % sides) for i in range(sides)], paint, sway, "n",
          None if leaves is None else painted_leaves(len(points), *leaves))


def _petals(p, at, up, r, count, paint, cup=.2, notch=.70, blunt=.25, tip=None, sway=.07, turn=0.0, wave=.10, dent=1.0, inner=None):
    """A flower's petals, grown together into one shape: its edge goes in between them, `notch` parts of the way to the tip.
    `cup`: how high the edge stands (parts of `r`); `blunt`: how wide the tips are, 0 is pointed; `dent` under 1 cuts into
    the tips; `wave`: how unevenly they lie. Two triangles for a pointed petal, three for a blunt one, four for a dented one."""
    up, (side, other), at = unit(up), _frame(up), np.asarray(at, F)
    points, names, normals = [at], [inner or paint], [up]
    edge = [(-.5, notch)] + ([(0, 1)] if blunt == 0 else [(-blunt, 1), (blunt, 1)] if dent == 1 else [(-blunt, 1), (0, dent), (blunt, 1)])
    for i in range(count):
        lift, far = (p.rng.random() - .5) * wave, 1 + (p.rng.random() - .5) * wave
        for part, k in edge:
            a = turn + (i + part) / count * 2 * math.pi
            out = math.cos(a) * side + math.sin(a) * other
            own = k > notch
            points.append(at + out * r * k * (far if own else 1) + up * r * (cup * k ** 1.6 + (lift if own else 0)))
            normals.append(unit(up * .8 + out * .55))
            names.append(tip if tip and own else paint)
    n = len(points) - 1
    p.bit(points, normals, [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)], names, sway)


def _bowl(p, at, up, r, high, paint, sides=6, tip=None, sway=.07, turn=0.0, wave=.12, belly=.62, inner=None):
    """A flower like a small bowl, with a wavy edge: three triangles for each side."""
    up, (side, other), at = unit(up), _frame(up), np.asarray(at, F)
    points, names, normals = [at], [inner or paint], [up]
    for ring_no, (k, h) in enumerate(((belly, .30), (1, 1))):
        for i in range(sides):
            a = turn + (i + ring_no * .5) / sides * 2 * math.pi
            out = math.cos(a) * side + math.sin(a) * other
            far = 1 + (p.rng.random() - .5) * 2 * wave * ring_no
            points.append(at + out * r * k * far + up * high * (h + (p.rng.random() - .5) * 2 * wave * ring_no))
            normals.append(unit(up * .75 + out * .6))
            names.append(tip if tip and ring_no else paint)
    corners = [(0, 1 + i, 1 + (i + 1) % sides) for i in range(sides)]
    for i in range(sides):
        n = (i + 1) % sides
        corners += [(1 + i, 1 + sides + i, 1 + n), (1 + n, 1 + sides + i, 1 + sides + n)]
    p.bit(points, normals, corners, names, sway)


def _rosette(p, count, long, wide, rise=.45, paint="green", tip=None, turn=0.0, sway=.03, fall=.55, steps=None, at=(0, 0, 0), start=.02):
    """Leaves round the foot: each rises, arches over and lets its tip hang, so that it is seen from the side too.
    `steps`: its width at places along it, for a toothed one; else three triangles each."""
    steps = steps or [.45, 1, 0]
    n = len(steps) - 1
    for k in range(count):
        o = ring(turn + k * 360 / count + p.rng.normal(0, 9), 1)
        far, lift = long * (.82 + .36 * p.rng.random()), rise * (.8 + .4 * p.rng.random())
        across = np.array([-o[2], 0, o[0]], F)
        line = []
        for i in range(n + 1):
            t = i / n
            line.append(np.asarray(at, F) + o * (start + far * (.35 * t + .65 * t ** 1.3)) + (0, far * lift * (math.sin(min(t * 2.2, 1.57)) - fall * t ** 2.4) - .012 * (i == 0), 0))
        p.blade(line, [wide * q for q in steps], paint, across, [sway * (i / n) ** 1.3 for i in range(n + 1)], unit(o * .35 + (0, 1, 0)), tip, .10)


TOOTHED = [.30, .85, .45, 1.0, 0]


def _afar(p, heads, leaves=.16, green="green", big=1.2, dome=.0, hang=False):
    """What a flower looks like from far away, and from the air: a dab of colour for each of its heads (the paints `heads`),
    and three leaves `leaves` metres long. Twenty triangles or less: so whole meadows can be seen from the rocket.
    `dome`: how high the middle of a head is, as a part of its width, so that it is seen from the side too; `hang`: bells."""
    names, done = list(p.paints), []
    for points, normals, _, which, sway, _ in list(p.layers["n"]):
        name = names[int(np.bincount(np.asarray(which, int)).argmax())]
        if name not in heads:
            continue
        at, up = points.mean(0), unit(np.asarray(normals).mean(0))
        if any(np.linalg.norm(at - q) < .035 for q in done):
            continue
        done.append(at)
        r = float(np.linalg.norm(points - at, axis=1).max()) * big
        move = float(np.max(sway))
        side, other = _frame((0, 1, 0) if hang else up)
        if hang:
            around = [ring(j * 120 + 40 * len(done), 1) for j in range(3)]
            p.bit([at + (0, r, 0)] + [at + o * r * .75 - (0, r * .6, 0) for o in around], [(0, 1, 0)] + [unit(o + (0, .4, 0)) for o in around], [(0, 1, 2), (0, 2, 3), (0, 3, 1)], name, move, "f")
        elif dome > 0:
            around = [side, other, -side, -other]
            p.bit([at + up * r * dome] + [at + q * r - up * r * dome * .4 for q in around], [up] + [unit(up * 1.2 + q * .6) for q in around], [(0, j + 1, (j + 1) % 4 + 1) for j in range(4)], name, move, "f")
        else:
            p.bit([at + side * r, at + other * r, at - side * r, at - other * r], up, [(0, 1, 2), (0, 2, 3)], name, move, "f")
    _leaves_afar(p, leaves, green)
    return p


def _spire(p, at, top, wide, names, sway):
    """A tower of flowers from far away: two toothed shapes that cross each other, and a flat one for the view from the air."""
    up = unit(top - at)
    long = top - at
    side, other = _frame(up)
    p.bit([at + long * .18 + q * wide * 1.25 for q in (side + other, other - side, -side - other, side - other)], up, [(0, 1, 2), (0, 2, 3)], names[0], sway * .7, "f")
    for s in _frame(up):
        points, normals, paints, corners = [], [], [], []
        steps = [(.0, .40), (.13, 1.0), (.27, .52), (.42, .88), (.56, .42), (.72, .62), (1.0, 0)]
        for k, (t, w) in enumerate(steps):
            name = names[0] if t < .40 else names[1] if t < .70 else names[2]
            if w > 0:  # (its right side is a little higher than the left)
                points += [at + long * t - s * wide * w, at + long * (t + .07) + s * wide * w]
                normals += [unit(up * .6 - s * .7), unit(up * .6 + s * .7)]
                paints += [name, name]
                if k > 0:
                    b = 2 * (k - 1)
                    corners += [(b, b + 1, b + 2), (b + 1, b + 3, b + 2)]
            else:
                points.append(top)
                normals.append(up)
                paints.append(name)
                corners.append((2 * k - 2, 2 * k - 1, 2 * k))
        p.bit(points, np.array(normals, F), corners, paints, [sway * (.6 + .4 * min(j / len(points), 1)) for j in range(len(points))], "f")


def _leaves_afar(p, long, green="green", count=3):
    for k in range(count if long else 0):
        o = ring(k * 360 / count + 25, 1)
        across = np.array([-o[2], 0, o[0]], F) * long * .30
        p.bit([o * long * .1 + across, o * long * .1 - across, o * long + (0, long * .45, 0)], unit(o * .3 + (0, 1, 0)), [(0, 1, 2)], green, [0, 0, .03], "f")


# ---------------------------------------------------------------- flowers of the meadow

def daisy():
    p = Plant("daisy", {"green": GREEN, "petal": ("fffbec", "ddd6c6"), "middle": ("f6c53a", "cf952a")}, seed=201)
    for k, (h, a, r) in enumerate([(.34, 20, .100), (.26, 150, .090), (.19, 265, .076)]):
        top, up = _stalk(p, ring(a, .03), a, h, lean=.09)
        up = unit(up + (0, .35, 0))
        _petals(p, top, up, r, 8, "petal", .14, .62, .27, turn=k, sway=.07)
        _button(p, top + up * .010, up, r * .40, .028, "middle")
    _rosette(p, 5, .15, .060, .55)
    return _afar(p, ("petal",), 0.15, dome=.22)


def dandelion():
    p = Plant("dandelion", {"green": GREEN, "petal": ("f9cf3f", "d29a2b"), "heart": ("f2b02f", "c18527")}, seed=203)
    for k, h in enumerate((.27, .19)):
        top, up = _stalk(p, ring(k * 180, .03), k * 170 + 20, h, lean=.07, thick=.012)
        up = unit(up + (0, .6, 0))
        _petals(p, top, up, .098, 10, "petal", .16, .74, 0, turn=k, sway=.06, wave=.16)
        _petals(p, top + up * .014, up, .066, 7, "heart", .55, .72, 0, turn=k + .4, sway=.06, wave=.16)
    _rosette(p, 6, .26, .085, .36, steps=TOOTHED, turn=20)
    return _afar(p, ("petal",), 0.24, dome=.40)


def dandelion_puff():
    """The one to blow on: a ball of down, with a yellow one beside it."""
    p = Plant("dandelion_puff", {"green": GREEN, "puff": ("fffdf4", "dcd9cf"), "seed": ("d8cdb4", "ada28f"), "petal": ("f9cf3f", "d29a2b"), "heart": ("f2b02f", "c18527")}, seed=205)
    top, up = _stalk(p, (0, 0, 0), 40, .34, lean=.06, thick=.012)
    ball = top + (0, .070, 0)
    p.blob(ball, .062, "seed", 7, 4, .07, leaves=(.030, .15))
    p.blob(ball, .092, "puff", 5, 3, .07, layers="f")
    for i, n in enumerate(spread(26, .5)):  # little parasols, close to each other: their edges make it soft
        side, other = _frame(n)
        q = ball + n * (.078 + .010 * (i % 3))
        turn = i * 1.3
        four = [q + (side * math.cos(turn + k * math.pi / 2) + other * math.sin(turn + k * math.pi / 2)) * (.040 if k % 2 else .030) - n * .008 for k in range(4)]
        p.bit([q + n * .004] + four, unit(n + (0, .25, 0)), [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1)], "puff", .07)
    top, up = _stalk(p, (.03, 0, .02), 230, .17, lean=.07, thick=.012)
    up = unit(up + (0, .6, 0))
    _petals(p, top, up, .088, 9, "petal", .16, .74, 0, sway=.06, wave=.16)
    _petals(p, top + up * .012, up, .058, 6, "heart", .55, .72, 0, sway=.06, wave=.16)
    _rosette(p, 4, .24, .085, .36, steps=TOOTHED)
    return _afar(p, ("petal",), .22)


def _bell(p, at, down, long, wide, paint, sides=5, sway=.08, flare=1.25):
    """A flower that hangs like a bell."""
    down = unit(down)
    side = unit(np.cross(down, (0, 0, 1) if abs(down[2]) < .9 else (1, 0, 0)))
    other = np.cross(down, side)
    at = np.asarray(at, F)
    points, normals, corners = [at], [-down], []
    for r, y in ((.80, .42), (flare, 1.0)):
        for i in range(sides):
            a = i / sides * 2 * math.pi
            o = math.cos(a) * side + math.sin(a) * other
            points.append(at + down * long * y + o * wide * .5 * r)
            normals.append(unit(o - down * .25))
    for i in range(sides):
        n = (i + 1) % sides
        corners += [(0, 1 + i, 1 + n), (1 + i, 1 + sides + i, 1 + n), (1 + n, 1 + sides + i, 1 + sides + n)]
    p.bit(points, np.array(normals), corners, paint, sway)


def harebell():
    """Its bells nod on stalks as thin as hair."""
    p = Plant("harebell", {"green": ("7ab56a", "4f8c5e"), "bell": ("8d95e0", "626ab4")}, seed=207)
    for k in range(3):
        a = k * 120 + 20
        o = ring(a, 1)
        high = .34 + .07 * k
        line = [o * .02, o * .07 + (0, high, 0), o * .17 + (0, high * .97, 0)]
        p.tube(line, [.009, .007, .005], "green", 3, 1, [0, .08, .09], end="open", layers="n")
        _bell(p, line[-1] + (0, .008, 0), o * .35 + (0, -1, 0), .105, .095, "bell", 5, .09)
        b = o * .055 + (0, high * .74, 0)
        q = b + ring(a + 80, .085) + (0, .03, 0)
        p.tube([b, q], [.006, .005], "green", 3, 1, [.05, .07], end="open", layers="n")
        _bell(p, q + (0, .008, 0), ring(a + 80, .3) + (0, -1, 0), .090, .080, "bell", 5, .08)
    _rosette(p, 4, .15, .040, .8)
    return _afar(p, ("bell",), 0.13, hang=True)


def poppy():
    p = Plant("poppy", {"green": ("7ab56a", "4f8c5e"), "petal": ("ea4335", "b52b33"), "edge": ("f25c43", "bd3538"), "dark": ("43291f", "2c1a16"), "pod": ("9fc27a", "6d9660")}, seed=209)
    for k, (h, a) in enumerate([(.46, 20), (.34, 160)]):
        top, up = _stalk(p, ring(a, .03), a, h, lean=.09, thick=.011, sway=.09)
        up = unit(up + (0, .45, 0))
        _bowl(p, top, up, .125 - .012 * k, .085, "petal", 7, "edge", .09, k, .15)
        _button(p, top + up * .016, up, .036, .040, "dark", 5, .09)
    top, up = _stalk(p, ring(280, .03), 280, .27, lean=.08, thick=.010)
    p.blob(top, (.030, .042, .030), "pod", 5, 3, .06)
    _rosette(p, 5, .21, .070, .62, steps=TOOTHED)
    return _afar(p, ("petal", "edge"), 0.2, dome=.35)


def cornflower():
    p = Plant("cornflower", {"green": ("8bb88c", "5c8f72"), "petal": ("5b7be0", "3f55ab"), "edge": ("7594ec", "4d66bd"), "heart": ("6a4fb0", "4b3780")}, seed=211)
    for k, (h, a) in enumerate([(.45, 60), (.36, 190), (.27, 310)]):
        top, up = _stalk(p, ring(a, .03), a, h, lean=.10, thick=.010, sway=.09)
        up = unit(up + (0, .4, 0))
        p.blob(top - up * .016, (.026, .032, .026), "green", 4, 2, .09)
        _petals(p, top, up, .104, 7, "petal", .34, .42, .30, "edge", .09, k, .14, .80)
        _petals(p, top + up * .010, up, .046, 5, "heart", .85, .6, 0, sway=.09, turn=k + .5)
        o = ring(a + 90, 1)
        p.leaf(np.asarray(ring(a, .04)) + (0, h * .3, 0), unit(o + (0, .9, 0)), o, .19, .40, "green", KITE, .05, .3, normal=unit(o + (0, 1, 0)))
    _rosette(p, 3, .20, .040, 1.0)
    return _afar(p, ("petal", "edge"), 0.18, dome=.35)


def _tower(p, at, top_at, count, size, low, mid, high, sway=.09, full=.30, turn=0.0, outline=ROUND, wide=1.0, stand=.55):
    """Small flowers all the way up a stalk, like scales: open ones below, buds above."""
    at, top_at = np.asarray(at, F), np.asarray(top_at, F)
    up = unit(top_at - at)
    side, other = _frame(up)
    _spire(p, at - up * size * .3, top_at + up * size * .5, size * .66, (low, mid, high), sway)
    for k in range(count):
        t = k / (count - 1)
        a = k * 2.4 + turn
        o = math.cos(a) * side + math.sin(a) * other
        big = size * (1 - .66 * max(t - full, 0) / (1 - full))
        name = low if t < .42 else mid if t < .74 else high
        way = unit(o + up * (stand + 1.1 * t ** 2))
        p.leaf(at + (top_at - at) * t + o * big * .05, way, unit(up - o * .7), big, wide, name, outline, sway * (.6 + .4 * t), -.30, .22, unit(o * .75 + up * .55))


def lupin():
    """A tower of pea flowers over leaves like open hands. Violet; nature.gd also has it in rose."""
    p = Plant("lupin", {"green": ("72b264", "498a5a"), "stalk": ("8cab6a", "5f8357"), "low": ("a987dc", "7a5cae"), "mid": ("8f6bcf", "6549a0"), "bud": ("cbb8ec", "9a86c4")}, seed=213)
    for k, (h, a) in enumerate([(.90, 40), (.68, 200)]):
        o = ring(a, 1)
        foot = o * .05
        top = o * .13 + (0, h, 0)
        p.tube([foot - (0, .03, 0), foot + (0, h * .4, 0), top], [.016, .014, .008], "stalk", 3, 1, [0, .03, .09], end="open", layers="n")
        _tower(p, foot * .6 + o * .03 + (0, h * .40, 0), top + (0, .01, 0), 17 if k == 0 else 13, .118, "low", "mid", "bud", .09, turn=k, wide=1.15)
    for k in range(4):
        a = k * 90 + 15
        o = ring(a, 1)
        hub = o * .19 + (0, .20 + .07 * (k % 3), 0)
        p.tube([o * .03, hub], [.010, .007], "stalk", 3, 1, [0, .04], end="open", layers="n")
        _petals(p, hub, unit(o * .55 + (0, 1, 0)), .175, 7, "green", .22, .34, 0, sway=.05, turn=k, wave=.14)
    for k in range(4):
        o = ring(k * 90 + 15, 1)
        hub = o * .19 + (0, .20 + .07 * (k % 3), 0)
        across = np.array([-o[2], 0, o[0]], F) * .10
        p.bit([hub - o * .12 - (0, .05, 0), hub - across, hub + o * .13 + (0, .03, 0), hub + across], unit(o * .3 + (0, 1, 0)), [(0, 1, 2), (0, 2, 3)], "green", .05, "f")
    return p


def lily_of_the_valley():
    """The flower of Finland: white bells along a bow, two wide leaves round them."""
    p = Plant("lily_of_the_valley", {"green": ("5fae68", "3b8058"), "light": ("8bc873", "5a9f61"), "stalk": ("a9d182", "78a866"), "bell": ("fffdf0", "d8d8cb")}, seed=215)
    for k in range(4):
        o = ring(k * 90 + 20, 1)
        long = .30 - .05 * (k % 2)
        across = np.array([-o[2], 0, o[0]], F)
        line = [o * .02, o * .09 + (0, long * .55, 0), o * .20 + (0, long * .88, 0), o * .32 + (0, long * .80, 0)]
        p.blade(line, [.03, .12, .11, 0], "green", across, [0, .01, .03, .05], unit(o * -.3 + (0, 1, 0)), "light", .12)
    for k in range(2):
        a = k * 180 + 65
        o = ring(a, 1)
        line = [o * .01, o * .03 + (0, .30, 0), o * .11 + (0, .42, 0), o * .24 + (0, .43, 0)]
        p.tube(line, [.009, .008, .006, .004], "stalk", 3, 1, [0, .02, .05, .07], end="open", layers="n")
        across = np.array([-o[2], 0, o[0]], F)
        for j, t in enumerate((.9, 1.5, 2.1, 2.7)):
            i = int(t)
            q = line[i] + (line[i + 1] - line[i]) * (t - i)
            side = across * (.034 if j % 2 else -.034)
            _bell(p, q + side - (0, .004, 0), side * 3 + (0, -1, 0), .076 - .006 * j, .080 - .006 * j, "bell", 4, .06, 1.15)
    return _afar(p, ("bell",), 0.28)


def buttercup():
    p = Plant("buttercup", {"green": GREEN, "petal": ("f8d63c", "cfa02a"), "edge": ("fbe25d", "d8b03c"), "middle": ("e5b32c", "b28422")}, seed=217)
    for k, (h, a) in enumerate([(.38, 10), (.31, 130), (.24, 250), (.34, 310)]):
        top, up = _stalk(p, ring(a, .02), a, h, lean=.13, thick=.009, sway=.08)
        up = unit(up + (0, .4, 0))
        _bowl(p, top, up, .074, .048, "petal", 5, "edge", .08, k, .08)
        _button(p, top + up * .010, up, .026, .018, "middle", 4, .08)
    _rosette(p, 5, .18, .090, .55, steps=[.3, 1, .55, 0])
    return _afar(p, ("petal", "edge"), 0.17)


def clover():
    """Three leaves; one of them has four, if one looks for long enough."""
    p = Plant("clover", {"green": ("68b062", "448859"), "pale": ("9ccd7d", "6ea568"), "bloom": ("e79bc0", "b46a94"), "top": ("f6c6da", "c98fae")}, seed=219)
    for k in range(5):
        a = k * 72
        o = ring(a, 1)
        hub = o * (.11 + .05 * (k % 2)) + (0, .11 + .04 * (k % 3), 0)
        p.tube([ring(a, .03), hub], [.008, .006], "green", 3, 1, [0, .03], end="open", layers="n")
        _petals(p, hub, unit(o * .5 + (0, 1, 0)), .098, 4 if k == 0 else 3, "green", .20, .22, .34, sway=.03, turn=a, dent=.84, inner="pale")
    for k in range(3):
        top, up = _stalk(p, ring(k * 120 + 40, .03), k * 120 + 40, .20 + .05 * k, lean=.07, thick=.009, sway=.05)
        p.blob(top + (0, .022, 0), (.058, .054, .058), "bloom", 6, 3, .05, bumps=.12, leaves=(.040, .17))
        _petals(p, top + (0, .044, 0), (0, 1, 0), .050, 4, "top", .5, .6, 0, sway=.05, turn=k)
    return _afar(p, ("bloom",), 0.19)


def anemone():
    """White stars that come before the leaves of the trees."""
    p = Plant("anemone", {"green": ("6cae5e", "458657"), "petal": ("fffdf6", "d9d3df"), "middle": ("f0d65e", "bfa03e")}, seed=221)
    for k, (h, a) in enumerate([(.25, 30), (.20, 150), (.16, 270)]):
        o = ring(a, 1)
        top, up = _stalk(p, o * .05, a, h, lean=.07, thick=.009, sway=.05)
        up = unit(up + (0, .35, 0))
        _petals(p, top, up, .092, 6, "petal", .26, .52, .26, turn=k, sway=.05)
        _button(p, top + up * .008, up, .024, .018, "middle", 4, .05)
        for j in range(3):
            q = ring(a + 60 + j * 120, 1)
            p.leaf(o * .06 + (0, h * .55, 0), unit(q + (0, .45, 0)), (0, 1, 0), .15, .9, "green", FULL, .03, .45, .08, unit(q * .4 + (0, 1, 0)))
    return _afar(p, ("petal",), 0.17, dome=.25)


def fireweed():
    """Stands high where a wood once was."""
    p = Plant("fireweed", {"green": ("6fae62", "478859"), "stalk": ("b0705f", "7c4b48"), "low": ("e573b4", "ad4c8b"), "mid": ("d65aa3", "9c3e7c"), "bud": ("b4447f", "7f3263")}, seed=223)
    for k, (h, a) in enumerate([(1.22, 30), (1.0, 170), (.80, 280)]):
        o = ring(a, 1)
        foot, top = o * .07, o * .17 + (0, h, 0)
        p.tube([foot - (0, .03, 0), foot + o * .02 + (0, h * .5, 0), top], [.015, .013, .006], "stalk", 3, 1, [0, .04, .12], end="open", layers="n")
        _tower(p, foot + o * .035 + (0, h * .54, 0), top, 13 - 2 * k, .112, "low", "mid", "bud", .12, turn=k * 2, wide=1.1, stand=.35)
        for j in range(6):
            t = .10 + .40 * j / 5
            b = ring(j * 137 + a, 1)
            p.leaf(foot + o * .03 * t + (0, h * t, 0), unit(b + (0, .75, 0)), (0, 1, 0), .24 * (1.1 - .5 * t), .50, "green", KITE, .05 + .05 * t, .5, normal=unit(b * .5 + (0, 1, 0)))
        across = np.array([-o[2], 0, o[0]], F)
        p.bit([foot - across * .022, foot + across * .022, foot + o * .03 + (0, h * .60, 0)], unit(o + (0, .6, 0)), [(0, 1, 2)], "stalk", [0, 0, .06], "f")
        for j in range(3):
            b = ring(j * 120 + a, 1)
            q = foot + o * .02 + (0, h * (.08 + .14 * j), 0)
            p.bit([q, q + (0, .07, 0), q + b * .19 + (0, .15, 0)], unit(b * .4 + (0, 1, 0)), [(0, 1, 2)], "green", [.02, .02, .08], "f")
    return p


def sunflower():
    """Taller than she is, and it looks where the sun is."""
    p = Plant("sunflower", {"green": ("6fae55", "478650"), "stalk": ("86b85f", "588d51"), "petal": ("f8c832", "cd9227"), "heart": ("7a4a2c", "54321f"), "seed": ("a0683a", "6f4628")}, seed=225)
    line = p.tube([(0, -.05, 0), (.02, .7, 0), (-.02, 1.35, -.02), (0, 1.66, -.10)], [.034, .028, .024, .022], "stalk", 5, 2, [0, .02, .05, .07], end="open", layers="n")
    face = unit((0, .38, -1))
    hub = np.array([0, 1.68, -.13], F)
    p.flower(hub, face, 13, .115, .285, "petal", .06, 1.05, OVAL, .07, .1)
    p.flower(hub - face * .014, face, 11, .115, .270, "petal", .0, .95, KITE, .07, .35)
    _button(p, hub, face, .135, .045, "heart", 9, .07, (.045, .34))
    _button(p, hub + face * .022, face, .075, .036, "seed", 7, .07, (.035, .34))
    _button(p, hub - face * .02, -face, .120, .06, "green", 6, .07)
    for k, (y, long) in enumerate([(.42, .40), (.66, .38), (.90, .33), (1.14, .26)]):
        o = ring(k * 137 + 60, 1)
        p.leaf((0, y, 0), unit(o + (0, .55, 0)), (0, 1, 0), long, 1.15, "green", ROUND, .05, .55, .08, unit(o * .4 + (0, 1, 0)))
    p.tube([(0, -.05, 0), (0, 1.66, -.10)], [.034, .024], "stalk", 3, 1, [0, .07], end="open", layers="f")
    side, other = _frame(face)
    star = [hub + (side * math.cos(j * math.pi / 9) + other * math.sin(j * math.pi / 9)) * (.31 if j % 2 else .225) for j in range(18)]
    p.bit([hub] + star, face, [(0, j + 1, (j + 1) % 18 + 1) for j in range(18)], "petal", .07, "f")
    p.bit([hub + face * .03 + (side * math.cos(j * math.pi / 3) + other * math.sin(j * math.pi / 3)) * .145 for j in range(6)], face, [(0, j, j + 1) for j in range(1, 5)], "heart", .07, "f")
    for k, y in enumerate((.5, .8, 1.1)):
        o = ring(k * 137 + 60, 1)
        p.leaf((0, y, 0), unit(o + (0, .4, 0)), (0, 1, 0), .40 - .05 * k, 1.2, "green", KITE, .05, .5, 0, unit(o * .4 + (0, 1, 0)), layers="f")
    return p


def tulip():
    """Red; nature.gd also has it in yellow, rose and white."""
    p = Plant("tulip", {"green": ("7fb977", "528f65"), "petal": ("e64a3c", "ad2f38"), "edge": ("f2794f", "c04f41")}, seed=227)
    for k, (h, a) in enumerate([(.42, 30), (.35, 170), (.30, 280)]):
        top, up = _stalk(p, ring(a, .05), a, h, lean=.05, thick=.011, sway=.05)
        for j in range(6):
            q = ring(a + j * 60, 1)
            inner = j % 2
            p.leaf(top + q * .012, unit(q * (.42 if inner else .55) + (0, 1, 0)), -q, .135, 1.15, "petal", OVAL, .05, -.42 if not inner else -.30, 0, unit(q + (0, .35, 0)), "edge")
        o = ring(a + 100, 1)
        across = np.array([-o[2], 0, o[0]], F)
        p.blade([ring(a, .05), ring(a, .05) + o * .05 + (0, .16, 0), ring(a, .05) + o * .13 + (0, .27, 0)], [.05, .065, 0], "green", across, [0, .02, .05], unit(o * .4 + (0, 1, 0)), None, .15)
    return _afar(p, ("petal", "edge"), 0.22)


def marigold():
    """Orange buttons for the edge of a bed; nature.gd also has it in yellow."""
    p = Plant("marigold", {"green": ("6aa95a", "438355"), "petal": ("f59a34", "c76a2a"), "edge": ("fbb24a", "d07f35"), "heart": ("e87722", "b05122")}, seed=229)
    for k in range(3):
        a = k * 120 + 20
        far = .03 if k == 0 else .11
        top = ring(a, far) + (0, .24 - .04 * k, 0)
        p.tube([ring(a, far * .4), top], [.012, .010], "green", 3, 1, [0, .03], end="open", layers="n")
        up = unit(ring(a, far * 3) + (0, 1, 0))
        _petals(p, top, up, .092, 9, "petal", .10, .80, .24, "edge", .03, k, .16)
        _petals(p, top + up * .012, up, .064, 7, "edge", .50, .76, 0, "petal", .03, k + .4, .2, inner="heart")
    _rosette(p, 6, .19, .075, .8, steps=TOOTHED, sway=.02)
    return _afar(p, ("petal",), 0.18, dome=.45)


# ---------------------------------------------------------------- grasses and moss

def _tuft(p, blades, high, wide, spread_out, paint="green", tip="tip", foot=.05, sway=.09, bend=1.0, steps=4, vary=.4, twist=35):
    """Soft blades that start close to each other, rise and bow outward: the ones in the middle stand, the outer ones hang.
    They are widest at their middle and end like the tip of a tongue: neither sharp nor cut off."""
    ts, ws = {4: ([0, .42, .80, 1], [.60, 1, .74, 0]), 5: ([0, .34, .66, .89, 1], [.55, .95, 1, .66, 0])}[steps]
    for k in range(blades):
        inner = k / max(blades - 1, 1)  # the first ones stand in the middle
        a = k * 137.5 + p.rng.normal(0, 14)
        o = ring(a, 1)
        far = spread_out * (.22 + .85 * inner) * (.8 + .4 * p.rng.random())
        h = high * (1 - .38 * inner) * (1 - vary * .5 + vary * p.rng.random())
        start = o * foot * (.2 + inner) + ring(p.rng.random() * 360, foot * .4)
        across = ring(a + 90 + p.rng.choice((-1, 1)) * twist * (.4 + .6 * p.rng.random()), 1)
        arc = 1.45 + .42 * bend * inner
        line = [start + o * far * t ** 1.7 + np.array([0, h * math.sin(t * arc) / math.sin(min(arc, 1.57)) - .015 * (t == 0), 0], F) for t in ts]
        w = wide * (.85 + .3 * p.rng.random())
        p.blade(line, [w * q for q in ws], paint, across, [sway * t ** 1.4 for t in ts], unit(o * .25 + (0, 1, 0)), tip)


## Grass has the colour of the ground where it stands (garden.gd); these are its own, for bare earth.
GRASS = {"green": GROUND, "tip": GROUND}


def grass():
    """A tuft of soft grass, for everywhere."""
    p = Plant("grass", {"green": ("84bd64", "579859"), "tip": ("a2cf70", "70ab5f")}, seed=241, codes=GRASS)
    _tuft(p, 9, .28, .062, .22, bend=1.35, steps=5)
    return p


def grass_low():
    p = Plant("grass_low", {"green": ("8cc268", "5d9d5b"), "tip": ("a9d476", "77b062")}, seed=243, codes=GRASS)
    _tuft(p, 8, .16, .058, .17, sway=.05, bend=1.2)
    return p


def grass_tall():
    """Long blades that hang over, and a few ears of seed."""
    p = Plant("grass_tall", {"green": ("7ab55f", "509257"), "tip": ("9cca6b", "6ba55c"), "seed": ("d9cd8d", "a99a62")}, seed=245, codes=dict(GRASS, seed=GROUND))
    _tuft(p, 9, .56, .056, .36, sway=.14, bend=1.5, steps=5)
    for k in range(3):
        o = ring(k * 120 + 50, 1)
        top = o * .15 + (0, .66 - .07 * k, 0)
        p.tube([o * .02, o * .06 + (0, .4, 0), top], [.006, .005, .004], "seed", 3, 1, [0, .06, .16], end="open", layers="n")
        p.leaf(top - (0, .02, 0), unit(o * .5 + (0, 1, 0)), o, .15, .42, "seed", KITE, .16, normal=unit(o + (0, .8, 0)))
        p.leaf(top - (0, .02, 0), unit(o * .5 + (0, 1, 0)), np.cross(o, (0, 1, 0)), .15, .42, "seed", KITE, .16, normal=unit(o + (0, .8, 0)))
    return p


def hay():
    """Tall grass that is ready to be cut: it reaches to her waist."""
    p = Plant("hay", {"green": ("b5c36c", "858f52"), "tip": ("dccb80", "ab9857"), "ear": ("e6cf8a", "b2945a")}, seed=247)
    _tuft(p, 8, .64, .052, .32, sway=.17, foot=.07, steps=5)
    for k in range(6):
        o = ring(k * 60 + 20, 1)
        h = .80 - .05 * (k % 4)
        far = .07 + .10 * (k % 3) / 2 + .05
        top = o * far + (0, h, 0)
        across = np.array([-o[2], 0, o[0]], F)
        p.blade([o * .04, o * far * .45 + (0, h * .6, 0), top], [.012, .010, .008], "green", across, [0, .08, .18], unit(o * .3 + (0, 1, 0)))
        for side in (o, across):
            p.leaf(top - (0, .03, 0), unit(o * .55 + (0, 1, 0)), side, .20, .34, "ear", KITE, .19, .2, normal=unit(o * .5 + (0, 1, 0)))
    # From far away: five stalks with an ear each, and broad golden blades that hang over, so that a field is full from above.
    for k in range(5):
        o = ring(k * 72 + 20, 1)
        across = np.array([-o[2], 0, o[0]], F)
        foot, top = o * .05, o * (.10 + .06 * (k % 3)) + (0, .84 - .08 * (k % 3), 0)
        face = unit(o * .4 + (0, 1, 0))
        p.bit([foot - across * .026, foot + across * .026, top], face, [(0, 1, 2)], ["green", "green", "ear"], [0, 0, .17], "f")
        p.bit([top - (0, .22, 0) - o * .03, top - (0, .08, 0) - across * .050, top + (0, .07, 0) + o * .03, top - (0, .08, 0) + across * .050], face, [(0, 1, 2), (0, 2, 3)], "ear", [.12, .16, .19, .16], "f")
    for k in range(6):
        o = ring(k * 60 + 50, 1)
        across = np.array([-o[2], 0, o[0]], F)
        far, high = .36 + .07 * (k % 2), .46 - .08 * (k % 2)
        p.bit([o * .02, o * far * .55 + across * .105 + (0, high, 0), o * far * .55 - across * .105 + (0, high, 0), o * far + (0, high * .72, 0)], unit(o * .30 + (0, 1, 0)),
              [(0, 1, 2), (1, 3, 2)], ["green", "tip", "tip", "ear"], [0, .06, .06, .12], "f")
    return p


def _dome(p, at, r, high, paint, sides=8, bumps=.06, leaves=None):
    """The upper half of a ball, pressed flat: what one sees of a cushion."""
    at = np.asarray(at, F)
    points = [at + (0, high, 0)]
    for j, (k, h) in enumerate(((.62, .82), (1.0, .0))):
        for i in range(sides):
            a = (i + .5 * j) / sides * 2 * math.pi
            far = 1 + (p.rng.random() - .5) * 2 * bumps
            points.append(at + (math.cos(a) * r * k * far, high * h, math.sin(a) * r * k * far))
    normals = [unit((q - at) * (1, 1.8, 1) + (0, r * .35, 0)) for q in points]
    corners = [(0, 1 + i, 1 + (i + 1) % sides) for i in range(sides)]
    for i in range(sides):
        n = (i + 1) % sides
        corners += [(1 + i, 1 + sides + i, 1 + n), (1 + n, 1 + sides + i, 1 + sides + n)]
    p.bit(points, normals, corners, paint, grain=None if leaves is None else painted_leaves(len(points), *leaves))


def moss():
    """A cushion one would like to sleep on."""
    p = Plant("moss", {"moss": ("86b85c", "578a4e"), "light": ("a9cc6a", "76a558"), "stalk": ("c98a5a", "935d42")}, seed=249)
    for x, z, r, name in [(0, 0, .24, "moss"), (.23, .08, .15, "light"), (-.18, .15, .14, "light"), (.05, -.21, .13, "moss")]:
        _dome(p, (x, -.01, z), r, r * .52, name, 8, .08, (.06, .20))
    for k in range(3):
        o = ring(k * 137, .05 + .10 * ((k * .618) % 1))
        at = o + (0, .09, 0)
        p.blade([at, at + (.004, .06, .0), at + (.014, .08, .006)], [.008, .008, .018], "stalk", ring(k * 137 + 90, 1), [0, .01, .015], (0, 1, 0))
    for x, z, r, name in [(0, 0, .25, "moss"), (.23, .08, .16, "light"), (-.18, .15, .15, "light")]:
        around = [ring(j * 60, r) + (x, -.01, z) for j in range(6)]
        shoulder = [ring(j * 60, r * .62) + (x, r * .40, z) for j in range(6)]
        p.bit(around + shoulder + [np.array([x, r * .54, z])], [unit(q - (x, 0, z) + (0, .06, 0)) for q in around + shoulder] + [(0, 1, 0)],
              [c for j in range(6) for c in ((j, (j + 1) % 6, 6 + j), (6 + j, (j + 1) % 6, 6 + (j + 1) % 6), (12, 6 + j, 6 + (j + 1) % 6))], name, 0.0, "f")
    return p


def _toadstool(p, at, high, wide, cap, stalk, dots=None, lean=(0, 0), sides=8, flat=.74):
    from stones import _toadstool as make
    make(p, at, high, wide, cap, stalk, dots, lean, sides)
    # From afar: a cap of five sides on a stalk of two.
    top = np.asarray(at, float) + (lean[0], high, lean[1])
    around = [top + ring(j * 72, wide * 1.04) - (0, high * .12, 0) for j in range(5)]
    p.bit(around + [top + (0, wide * flat * .62, 0)], [unit(q - top + (0, wide * .7, 0)) for q in around] + [(0, 1, 0)], [(5, j, (j + 1) % 5) for j in range(5)], cap, 0.0, "f")
    side = ring(35, wide * .26)
    p.bit([np.asarray(at, float) - side, np.asarray(at, float) + side, top + side, top - side], ring(125, 1), [(0, 1, 2), (0, 2, 3)], stalk, 0.0, "f")


def toadstools():
    """Red with white dots: to look at, not to eat."""
    p = Plant("toadstools", {"cap": ("e0402f", "a92a2f"), "stalk": ("fbf3df", "cfc2ac"), "dot": ("fffbe8", "ddd3c0")}, seed=251)
    _toadstool(p, (0, 0, 0), .20, .115, "cap", "stalk", "dot", (.015, 0))
    _toadstool(p, (.15, 0, .07), .13, .080, "cap", "stalk", "dot", (.02, .01), 7)
    _toadstool(p, (-.09, 0, .12), .08, .050, "cap", "stalk", None, (-.01, .01), 6)
    return p


def ceps():
    """The ones that go into the basket."""
    p = Plant("ceps", {"cap": ("b57a48", "7f5236"), "stalk": ("f1e2c4", "c0ab8b"), "cap2": ("cf9a5c", "986a42")}, seed=253)
    _toadstool(p, (0, 0, 0), .12, .105, "cap", "stalk", None)
    _toadstool(p, (.17, 0, .05), .09, .080, "cap2", "stalk", None, (.01, .0), 7)
    _toadstool(p, (.04, 0, .16), .06, .055, "cap", "stalk", None, (.0, .01), 6)
    return p


def chanterelles():
    """Yellow trumpets in the moss."""
    p = Plant("chanterelles", {"cap": ("f6b73c", "c7842c"), "stalk": ("f9ce6c", "cc9743")}, seed=255)
    for x, z, h, r in [(0, 0, .11, .075), (.12, .05, .08, .058), (-.08, .10, .07, .050), (-.06, -.09, .09, .055)]:
        a = np.arange(7) / 7 * 2 * np.pi
        low = [np.array([x + math.cos(q) * r * .25, -.02, z + math.sin(q) * r * .25]) for q in a]
        rim = [np.array([x + math.cos(q) * r * (1 + .14 * math.sin(3 * q + x * 40)), h + .018 * math.sin(3 * q + 1 + z * 30), z + math.sin(q) * r * (1 + .14 * math.sin(3 * q + x * 40))]) for q in a]
        out = [unit((math.cos(q), .1, math.sin(q))) for q in a]
        p.bit(low + rim, np.array(out + out), [c for i in range(7) for c in ((i, (i + 1) % 7, 7 + i), ((i + 1) % 7, 7 + (i + 1) % 7, 7 + i))], "stalk")
        p.bit(rim + [np.array([x, h * .62, z])], (0, 1, 0), [(7, i, (i + 1) % 7) for i in range(7)], "cap")
    return p


# ---------------------------------------------------------------- by the water, and in it

def reeds():
    """A group of reeds with feathery tops. Stands in the water: its foot is half a metre under y = 0."""
    p = Plant("reeds", {"green": ("8fb866", "5f915a"), "tip": ("b7cf7c", "82a663"), "stalk": ("c3bd7c", "8f8a57"), "plume": ("b98f77", "85604f")}, seed=261)
    for k in range(9):
        a = k * 137.5
        o = ring(a, 1)
        foot = o * (.06 + .24 * ((k * .618) % 1))
        h = 1.55 + .35 * ((k * .37) % 1)
        lean = o * .16 + (.10, 0, .02)
        top = foot + lean + (0, h, 0)
        p.tube([foot - (0, .5, 0), foot + lean * .35 + (0, h * .55, 0), top], [.013, .011, .006], "stalk", 3, 1, [0, .05, .16], end="open", layers="n")
        for j in range(4):
            t = .25 + .17 * j
            b = foot + lean * t * .8 + (0, h * t, 0)
            q = ring(a + 60 + j * 165, 1)
            across = np.array([-q[2], 0, q[0]], F)
            p.blade([b, b + q * .16 + (0, .26, 0), b + q * .40 + (0, .30, 0)], [.018, .036, 0], "green", across, [.05 * t, .08, .15], unit(q * .3 + (0, 1, 0)), "tip")
        if k % 3 != 2:
            way = unit(lean * 2 + (0, 1, 0))
            for j in range(5):
                q = top - way * (.16 - .055 * j)
                p.leaf(q, unit(way * .9 + ring(j * 144 + k * 50, .45) + (.35, 0, .1)), ring(j * 90, 1), .24 - .015 * j, .42, "plume", KITE, .18, .45, normal=unit(o * .5 + (0, 1, 0)))
    for k in range(9):  # from far away: the same stalks, one leaf on each, and a plume
        o = ring(k * 137.5, 1)
        across = np.array([-o[2], 0, o[0]], F)
        foot = o * (.06 + .24 * ((k * .618) % 1))
        h = 1.55 + .35 * ((k * .37) % 1)
        top = foot + o * .16 + (.10, h, .02)
        face = unit(o * .4 + (0, 1, 0))
        p.bit([foot - (0, .5, 0) - across * .022, foot - (0, .5, 0) + across * .022, top], face, [(0, 1, 2)], ["green", "green", "stalk"], [0, 0, .15], "f")
        b, q = foot + o * .06 + (.03, h * (.40 + .12 * (k % 3)), 0), ring(k * 137.5 + 70 + 120 * (k % 2), 1)
        p.bit([b, b + (0, .09, 0), b + q * .34 + (0, .30, 0)], unit(q * .3 + (0, 1, 0)), [(0, 1, 2)], ["green", "green", "tip"], [.05, .05, .13], "f")
        if k % 3 != 2:
            p.leaf(top - (0, .16, 0), unit(o * .3 + (0, 1, 0)), across, .36, .5, "plume", KITE, .18, normal=unit(o * .5 + (0, 1, 0)), layers="f")
    return p


def bulrush():
    """Brown velvet heads on straight stalks. Its foot is under the water, as the reeds'."""
    p = Plant("bulrush", {"green": ("78ac62", "4d8558"), "tip": ("a1c873", "6d9f5d"), "head": ("8a5a3a", "5e3b2b"), "stalk": ("9dbb74", "6b9058")}, seed=263)
    for k, (x, z, h) in enumerate([(0, 0, 1.55), (.17, .09, 1.32), (-.15, .11, 1.20), (.05, -.17, 1.40)]):
        lean = np.array([x * .35, 0, z * .35])
        top = np.array([x, h, z]) + lean
        p.tube([(x, -.5, z), np.array([x, h * .5, z]) + lean * .3, top], [.012, .011, .009], "stalk", 3, 1, [0, .03, .09], end="open", layers="n")
        p.tube([top - (0, .02, 0), top + (0, .02, 0), top + (0, .20, 0), top + (0, .235, 0)], [.014, .036, .036, .012], "head", 5, 1, .10, end="tip", layers="n")
        p.tube([top + (0, .23, 0), top + (0, .36, 0)], [.006, .003], "stalk", 3, 1, .11, end="open", layers="n")
    for k in range(9):
        a = k * 137.5 + 30
        o = ring(a, 1)
        foot = o * .13 * ((k * .618) % 1)
        h = 1.05 + .45 * ((k * .37) % 1)
        across = np.array([-o[2], 0, o[0]], F)
        p.blade([foot - (0, .5, 0), foot + o * .05 + (0, h * .5, 0), foot + o * .15 + (0, h * .9, 0), foot + o * .34 + (0, h, 0)], [.036, .040, .028, 0], "green", across, [0, .03, .08, .13], unit(o * .3 + (0, 1, 0)), "tip")
    for k, (x, z, h) in enumerate([(0, 0, 1.55), (.17, .09, 1.32), (-.15, .11, 1.20), (.05, -.17, 1.40)]):
        top = np.array([x * 1.35, h, z * 1.35])
        p.blade([(x, -.5, z), top + (0, .25, 0)], [.03, .015], "stalk", (1, 0, .3), [0, .10], (0, 1, .3), layers="f")
        p.leaf(top - (0, .02, 0), (0, 1, 0), (.3, 0, -1), .26, .55, "head", OVAL, .10, layers="f", normal=(0, .4, 1))
        p.leaf(top - (0, .02, 0), (0, 1, 0), (1, 0, .3), .26, .55, "head", KITE, .10, layers="f", normal=(1, .4, 0))
    for k in range(5):
        o = ring(k * 72 + 30, 1)
        h = 1.05 + .4 * ((k * .37) % 1)
        p.blade([o * .06 - (0, .5, 0), o * .12 + (0, h * .6, 0), o * .34 + (0, h, 0)], [.06, .07, 0], "green", np.array([-o[2], 0, o[0]], F), [0, .03, .12], unit(o * .3 + (0, 1, 0)), "tip", layers="f")
    return p


def iris():
    """The yellow iris of the shore."""
    p = Plant("iris", {"green": ("6fae6c", "478a60"), "tip": ("95c579", "659d63"), "petal": ("f7cf3d", "cd9a2a"), "heart": ("e2a72a", "a87524")}, seed=265)
    for k in range(9):
        a = k * 40
        o = ring(a, 1)
        h = .62 + .20 * ((k * .618) % 1)
        across = np.array([-o[2], 0, o[0]], F)
        foot = o * .06
        p.blade([foot - (0, .3, 0), foot + o * .05 + (0, h * .55, 0), foot + o * .13 + (0, h, 0)], [.040, .046, 0], "green", across, [0, .02, .07], unit(o * .4 + (0, 1, 0)), "tip")
    for k, (h, a) in enumerate([(.82, 40), (.66, 200)]):
        o = ring(a, 1)
        top = o * .08 + (0, h, 0)
        p.tube([o * .02 - (0, .3, 0), top], [.012, .010], "green", 3, 1, [0, .06], end="open", layers="n")
        for j in range(3):
            q = ring(a + j * 120, 1)
            p.leaf(top, unit(q + (0, .35, 0)), (0, 1, 0), .15, 1.15, "petal", ROUND, .07, .75, 0, unit(q * .6 + (0, .8, 0)))
            p.leaf(top, unit(q * .15 + ring(a + j * 120 + 60, .25) + (0, 1, 0)), ring(a + j * 120 + 60, 1), .11, .75, "petal", OVAL, .07, .1, 0, unit(ring(a + j * 120 + 60, .7) + (0, .7, 0)))
            p.leaf(top + q * .02 + (0, .012, 0), unit(q + (0, .45, 0)), (0, 1, 0), .06, .8, "heart", KITE, .07, .4, normal=(0, 1, 0))
    for k in range(5):
        o = ring(k * 72, 1)
        p.blade([o * .06 - (0, .3, 0), o * .10 + (0, .38, 0), o * .19 + (0, .68 + .10 * (k % 2), 0)], [.06, .075, 0], "green", np.array([-o[2], 0, o[0]], F), [0, .02, .07], unit(o * .4 + (0, 1, 0)), "tip", layers="f")
    for h, a in ((.82, 40), (.66, 200)):
        at = ring(a, .08) + (0, h, 0)
        for j in range(3):
            p.leaf(at, unit(ring(a + j * 120, 1) + (0, .25, 0)), (0, 1, 0), .16, 1.2, "petal", KITE, .07, .5, normal=(0, 1, 0), layers="f")
    return p


def _pad(p, at, r, turn, paint, edge, sides=9, sway=.0, layers="n"):
    """A leaf that lies on the water, with its notch."""
    at = np.asarray(at, F)
    points, corners, names = [at], [], [paint]
    for i in range(sides + 1):
        a = math.radians(turn) + .22 + (2 * math.pi - .44) * i / sides
        points.append(at + (math.cos(a) * r, .012 + .006 * math.sin(3 * a + turn), math.sin(a) * r))
        names.append(edge)
        if i:
            corners.append((0, i, i + 1))
    p.bit(points, (0, 1, 0), corners, names, sway, layers)


def lily_pads():
    """Leaves of the water lily. They float: y = 0 is the water."""
    p = Plant("lily_pads", {"leaf": ("67ac62", "41835a"), "edge": ("8dc56c", "5c9b5e"), "red": ("b98a62", "835f4a")}, seed=267)
    _pad(p, (0, .008, 0), .30, 30, "leaf", "edge", 10)
    _pad(p, (.46, .012, .16), .22, 200, "leaf", "edge")
    _pad(p, (-.20, .010, .45), .19, 100, "leaf", "red", 8)
    _pad(p, (.30, .006, -.40), .15, 320, "edge", "edge", 8)
    for x, z, r in ((0, 0, .30), (.46, .16, .22), (-.20, .45, .19), (.30, -.40, .15)):
        _pad(p, (x, .01, z), r, 60, "leaf", "leaf", 5, layers="f")
    return p


def water_lily():
    """With a flower: at home a frog often sits beside it."""
    p = Plant("water_lily", {"leaf": ("67ac62", "41835a"), "edge": ("8dc56c", "5c9b5e"), "petal": ("fffaf2", "e0cdd2"), "blush": ("f8c8d2", "cf92a6"), "heart": ("f7c93f", "ca942b")}, seed=269)
    _pad(p, (0, .008, 0), .32, 150, "leaf", "edge", 10)
    _pad(p, (-.44, .012, .22), .22, 20, "leaf", "edge")
    _pad(p, (.18, .006, -.44), .17, 250, "edge", "edge", 8)
    c = np.array([.10, .035, .10], F)
    p.flower(c, (0, 1, 0), 8, .02, .175, "blush", .22, .95, OVAL, 0, .2, bend=-.35)
    p.flower(c + (0, .012, 0), (0, 1, 0), 7, .01, .135, "petal", .48, .95, OVAL, 0, .6, bend=-.35)
    p.flower(c + (0, .02, 0), (0, 1, 0), 5, .0, .090, "petal", .75, .95, OVAL, 0, .1, bend=-.2)
    _button(p, c + (0, .035, 0), (0, 1, 0), .032, .035, "heart", 5, 0)
    for x, z, r in ((0, 0, .32), (-.44, .22, .22), (.18, -.44, .17)):
        _pad(p, (x, .01, z), r, 60, "leaf", "leaf", 5, layers="f")
    for j in range(3):
        for up, name in ((.35, "blush"), (1.1, "petal")):
            p.leaf(c, unit(ring(j * 120 + 60 * up, 1) + (0, up, 0)), (0, 1, 0), .19, 1.4, name, KITE, 0, .1, normal=(0, 1, 0), layers="f")
    return p


def marsh_marigold():
    """Shines yellow in wet places in spring."""
    p = Plant("marsh_marigold", {"green": ("5fae5d", "3c8355"), "light": ("8ac866", "5a9d5a"), "petal": ("f9cc2f", "d09525"), "edge": ("fcdc55", "dbab36"), "heart": ("e6ab28", "b27c22")}, seed=271)
    for k in range(7):
        o = ring(k * 51 + 10, 1)
        hub = o * (.10 + .08 * (k % 2)) + (0, .08 + .05 * (k % 3), 0)
        p.leaf(hub - o * .07, unit(o + (0, .55, 0)), (0, 1, 0), .21, 1.35, "green" if k % 3 else "light", ROUND, .02, .55, .10, unit(o * .4 + (0, 1, 0)))
    for k, (h, a) in enumerate([(.30, 0), (.24, 100), (.20, 190), (.27, 280)]):
        top, up = _stalk(p, ring(a, .03), a, h, lean=.10, thick=.010, sway=.04)
        up = unit(up + (0, .5, 0))
        _bowl(p, top, up, .084, .048, "petal", 5, "edge", .04, k, .08)
        _button(p, top + up * .008, up, .030, .018, "heart", 4, .04)
    return _afar(p, ("petal", "edge"), 0.24)


MODELS = {f.__name__: f for f in (
    daisy, dandelion, dandelion_puff, harebell, poppy, cornflower, lupin, lily_of_the_valley, buttercup, clover, anemone, fireweed, sunflower, tulip, marigold,
    grass, grass_low, grass_tall, hay, moss, toadstools, ceps, chanterelles, reeds, bulrush, iris, lily_pads, water_lily, marsh_marigold)}
