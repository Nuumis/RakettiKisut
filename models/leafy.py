"""What the plants of the nature kit are made with (trees.py, bushes.py, flowers.py, stones.py).

A Plant is a clay.Model without bones, with two more things. It can have thin leaves, petals,
blades and twigs that are drawn just as they are given (clay loses such small things when it is
thinned out), and every point knows how far the wind moves it. The game shows plants with
shaders/plant.gdshader and through scripts/nature.gd, never through clay.gd.

    p = Plant("daisy", {"stalk": ("5da56a", "3b7f58"), "petal": ("fffbe2", "e6dcb4")})
    p.tube([(0, 0, 0), (0, .2, .02)], [.006, .004], "stalk", sway=.05)
    p.save()

A plant is made in up to three layers, each a string of their letters:
    n  near: what she sees when she stands by it
    f  far: the same with a fifth of the triangles, for trees more than 25 metres away
    s  shade: a few big lumps inside it. Only these cast its shadow, so the leaves do not
       shade each other and the light on a tree stays calm
Most functions here make all three by themselves.

A leaf that is lit as itself makes a crown of a thousand little lights and shades. So the
leaves here borrow their way of facing (the normal) from the clump they grow on: light and
shade are large, and only the edge between them is leafy.
"""
import json
import math
import os
import struct

import numpy as np

from clay import Model, RAW, curve, turned

F = np.float32
MODELS = {}  # (this file makes nothing itself)

## What the plant shader does with a paint besides its two colours.
PLAIN, BARK, BIRCH, PINE, MOSSY, GLOW, OLD_BARK, MOSSY_BARK, GROUND = range(9)
## (GROUND: grass. It wears the colour of the ground it grows from, where that is green, see garden.gd tone().)

# The outlines of leaves: along (0 at the stalk, 1 at the tip) and aside, going round.
KITE = [(0, 0), (.45, .30), (1, 0), (.45, -.30)]
OVAL = [(0, 0), (.24, .22), (.66, .25), (1, 0), (.66, -.25), (.24, -.22)]
ROUND = [(0, 0), (.16, .34), (.62, .40), (1, 0), (.62, -.40), (.16, -.34)]
LOBED = [(0, 0), (.27, .10), (.42, .27), (.58, .15), (.78, .28), (1, 0), (.78, -.28), (.58, -.15), (.42, -.27), (.27, -.10)]  # (an oak's)
# Sprays of three leaves with blunt tips, with sharp ones, and of five: much edge for few triangles.
BLUNT = [(0, 0), (.30, .50), (.58, .60), (.66, .22), (1.0, .17), (1.0, -.17), (.66, -.22), (.58, -.60), (.30, -.50)]
THREE = [(0, 0), (.62, .62), (.52, .17), (1.05, 0), (.52, -.17), (.62, -.62)]
FULL = [(0, 0), (.34, .52), (.80, .50), (.62, .17), (1.06, 0), (.62, -.17), (.80, -.50), (.34, -.52)]
STAR = [(0, 0), (.30, .62), (.44, .22), (.86, .52), (.70, .12), (1.12, 0), (.70, -.12), (.86, -.52), (.44, -.22), (.30, -.62)]
# A dab of a wide brush, not alike on its two sides.
DAB = [(0, 0), (.20, .36), (.62, .46), (.70, .20), (1.0, .10), (.90, -.26), (.45, -.40)]



# Where a point is on its leaf, for the shader: it paints veins on it, or needles, when one stands near. (These go where a
# trunk has its place on the bark; the numbers taken off tell which is which.)
VEINS, NEEDLES, FOLIAGE = 3.0, 12.0, 32.0


def spray(*leaves):
    """An outline of several leaves on one twig: (along, aside, degrees, long, wide) each: where the leaf grows from
    the twig, how far it turns from the way the twig goes, and its size. Two triangles for a leaf."""
    points, corners = [], []
    for u, v, turn, long, wide in leaves:
        a = math.radians(turn)
        way, side = np.array([math.cos(a), math.sin(a)]), np.array([-math.sin(a), math.cos(a)])
        o, b = np.array([u, v]), len(points)
        points += [tuple(o), tuple(o + way * long * .42 + side * wide * .5), tuple(o + way * long), tuple(o + way * long * .42 - side * wide * .5)]
        corners += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    return points, corners


# What the twigs of the trees look like.
BIRCH_TWIG = spray((.08, 0, 48, .40, .30), (.24, 0, -50, .40, .30), (.44, 0, 40, .38, .28), (.58, 0, -40, .36, .27), (.66, 0, 4, .40, .28))
ROWAN_TWIG = spray((.10, 0, 66, .34, .17), (.10, 0, -66, .34, .17), (.34, 0, 60, .38, .18), (.34, 0, -60, .38, .18), (.58, 0, 52, .34, .17), (.58, 0, -52, .34, .17), (.70, 0, 0, .38, .18))
APPLE_TWIG = spray((.0, 0, 46, .58, .38), (.10, 0, -44, .58, .38), (.30, 0, 4, .74, .42))
# Three round leaves, and a bunch of petals.
TREFOIL = [(0, 0), (.20, .46), (.48, .62), (.72, .42), (.68, .20), (.96, .22), (1.08, 0), (.96, -.22), (.68, -.20), (.72, -.42), (.48, -.62), (.20, -.46)]
CLOUD = [(0, 0), (.10, .42), (.42, .60), (.56, .40), (.84, .46), (1.02, .12), (.90, -.10), (.94, -.40), (.62, -.52), (.46, -.40), (.18, -.50)]


def unit(v):
    v = np.asarray(v, F)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def spread(count, turn=0.0):
    """`count` directions, evenly over a ball."""
    i = np.arange(count) + 0.5
    y = 1 - 2 * i / count
    r = np.sqrt(np.maximum(0, 1 - y * y))
    a = i * math.pi * (3 - math.sqrt(5)) + turn
    return np.stack([r * np.cos(a), y, r * np.sin(a)], 1).astype(F)


def roots(count, much=0.9, high=0.45, turn=0.0, sharp=2.0):
    """The foot of a trunk, for tube(shape=...): it spreads into `count` roots, `much` of its thickness further out."""
    def shape(a, metres):
        ridge = (0.5 + 0.5 * np.cos(count * (a - math.radians(turn)))) ** sharp
        return 1 + np.exp(-(max(metres, 0) / high) ** 1.3) * (0.30 * much + much * ridge)
    return shape


def ring(angle, far, up=0.0):
    """A place `far` metres from the middle, `angle` degrees round it."""
    a = math.radians(angle)
    return np.array([math.cos(a) * far, up, math.sin(a) * far], F)


class Plant(Model):
    def __init__(self, name, paints, cell=0.05, tris=600, seed=1, codes=None, far_tris=None, shade_tris=None):
        super().__init__(name, cell, tris, paints)
        if len(paints) > 7:
            raise ValueError("%s: a plant has seven paints at most" % name)
        self.rng = np.random.default_rng(seed)
        self.codes = codes or {}
        self.layers = {"n": [], "f": [], "s": []}  # each: [points, normals, corners, paint of each point, its sway, its place on the bark]
        self.clay_tris = {"n": tris, "f": far_tris or tris // 5, "s": shade_tris or tris // 6}
        self.clay_sway = None   # sway of the clay: a function of its points
        self.clay_out = None    # changes the way the clay faces: a function of its points and normals

    # ---- exact shapes

    def bit(self, points, normals, corners, paint, sway=0.0, layers="n", grain=None):
        """Any shape. `paint` is a name, or one for each point (the colours then melt into each other). `grain`: how far
        along a trunk each point is (metres), and how far round it (turns): the cracks of the bark follow it."""
        points = np.asarray(points, F).reshape(-1, 3)
        normals = unit(np.broadcast_to(np.asarray(normals, F), points.shape))
        names = list(self.paints)
        which = np.array([names.index(q) for q in ([paint] * len(points) if isinstance(paint, str) else paint)], np.int32)
        one = [points, normals, np.asarray(corners, np.int32).reshape(-1, 3), which, np.broadcast_to(np.asarray(sway, F), (len(points),)).astype(F),
               np.full((len(points), 2), (-1000, 0), F) if grain is None else np.asarray(grain, F).reshape(-1, 2)]
        for layer in layers:
            self.layers[layer].append(one)

    def tube(self, points, thick, paint, sides=6, per=3, sway=0.0, shape=None, end="tip", facing=None, first=None, layers=None, leaves=None):
        """A trunk, a branch or a stalk along a smooth curve through `points`, `thick` at each of them. `shape(angle, metres)`
        makes it uneven (1 is round), so many metres from its beginning. `end`: "tip" closes it to a point, "open" leaves it,
        and any other word is the paint of a flat cut. `sway`, `paint`: one, or one for each point. Returns the smooth line.
        `leaves`: it is no trunk but a mass of leaves, see painted_leaves()."""
        points = np.asarray(points, F)
        k = len(points)
        whole = np.column_stack([points, np.broadcast_to(np.asarray(thick, F), k), np.broadcast_to(np.asarray(sway, F), k)])
        thickest = float(whole[:, 3].max())
        if layers is None:
            layers = "n" + ("f" if thickest > 0.035 else "") + ("s" if thickest > 0.07 else "")
        line = None
        for layer in layers:
            if layer == "n":
                line = self._tube(curve(whole, per), paint, sides, shape, end, facing, first, layer, k, leaves)
            else:
                self._tube(curve(whole, max(1, per - 2) if layer == "f" else 1), paint, max(3, sides // 2 + 1) if layer == "f" else 4 if thickest > .15 else 3,
                           shape, end, facing, first, layer, k)
        return line

    def _tube(self, line, paint, sides, shape, end, facing, first, layer, given, leaves=None):
        at, r, move = line[:, :3], np.maximum(line[:, 3], 1e-4), np.maximum(line[:, 4], 0.0)
        if layer == "s":
            r = r * 0.84  # (well inside the trunk, or it would cast ragged shadows on it)
        way = unit(np.gradient(at, axis=0))
        side = np.asarray(first if first is not None else ((0, 0, 1) if abs(way[0][2]) < 0.8 else (1, 0, 0)), F)
        around = sides + 1  # (the last point of a ring is the first again, or the bark would have a seam)
        a = np.arange(around) / sides * 2 * np.pi
        rows = []
        gone = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(at, axis=0), axis=1))])
        for i in range(len(at)):
            side = unit(side - way[i] * (side @ way[i]))
            other = np.cross(way[i], side)
            wide = r[i] * (np.ones(around) if shape is None else shape(a, gone[i]))
            rows.append(at[i] + (np.cos(a)[:, None] * side + np.sin(a)[:, None] * other) * wide[:, None])
        rows = np.array(rows, F)
        one = rows[:, :-1]
        across = np.roll(one, -1, 1) - np.roll(one, 1, 1)
        along = np.gradient(one, axis=0)
        normals = unit(np.cross(across, along))
        normals *= np.where((normals * (one - at[:, None])).sum(-1, keepdims=True) < 0, -1, 1)
        if facing is not None:
            normals = unit(normals + np.asarray(facing, F))
        normals = np.concatenate([normals, normals[:, :1]], 1)
        corners = []
        for j in range(len(at) - 1):
            for i in range(sides):
                p, q = j * around + i, j * around + i + 1
                corners += [(p, q, p + around), (q, q + around, p + around)]
        points, flat_normals, moves = rows.reshape(-1, 3), normals.reshape(-1, 3), np.repeat(move, around)
        grain = np.stack([np.repeat(gone, around), np.tile(np.arange(around) / sides, len(at))], 1)
        if end == "tip":
            hub, last = len(points), (len(at) - 1) * around
            points = np.vstack([points, at[-1] + way[-1] * r[-1] * 1.5])
            flat_normals = np.vstack([flat_normals, way[-1]])
            moves = np.append(moves, move[-1])
            grain = np.vstack([grain, (gone[-1] + r[-1], 0)])
            corners += [(hub, last + i + 1, last + i) for i in range(sides)]
        if not isinstance(paint, str):
            near = [paint[min(int(round(i / max(len(at) - 1, 1) * (given - 1))), given - 1)] for i in range(len(at))]
            paint = [q for q in near for _ in range(around)] + ([near[-1]] if end == "tip" else [])
        self.bit(points, flat_normals, corners, paint, moves, layer, grain if leaves is None else painted_leaves(len(points), *leaves))
        if end not in ("tip", "open") and layer != "s":
            self.bit(np.vstack([rows[-1], at[-1]]), way[-1], [(around, i, i + 1) for i in range(sides)], end, move[-1], layer)
        return at

    def rings(self, edge, middle, up, dark, light, count=4, layers="n"):
        """The flat end of a sawn trunk with its year rings: `edge` goes round it."""
        edge, middle = np.asarray(edge, F), np.asarray(middle, F)
        k = len(edge)
        shares = [1.0]
        for i in range(count):
            shares += [shares[-1] - 0.16 / count * 3.2, shares[-1] - 0.16 / count * 4.6]
        shares = [q for q in shares if q > 0.08]
        for i in range(len(shares)):
            out = middle + (edge - middle) * shares[i]
            name = light if i % 2 == 0 else dark
            if i == len(shares) - 1:
                self.bit(np.vstack([out, middle]), up, [(k, j, (j + 1) % k) for j in range(k)], name, 0.0, layers)
            else:
                inner = middle + (edge - middle) * shares[i + 1]
                corners = []
                for j in range(k):
                    n = (j + 1) % k
                    corners += [(j, n, k + j), (n, k + n, k + j)]
                self.bit(np.vstack([out, inner]), up, corners, name, 0.0, layers)

    def blob(self, at, size, paint, sides=8, rows=5, sway=0.0, heart=None, flat=1.0, bumps=0.0, turn=(0, 0, 0), layers="n", leaves=None):
        """A round thing of few triangles: a berry, an apple, the inside of a clump of leaves. `heart`: lit as if it
        were round that point; `flat` under 1 presses its lower half together; `bumps` makes it uneven. `leaves`: the shader
        paints leaves on it, (how long, how wide): see painted_leaves()."""
        r = np.full(3, size, F) if np.isscalar(size) else np.asarray(size, F)
        at, m = np.asarray(at, F), turned(turn)
        v = np.linspace(0, np.pi, rows + 1)[1:-1]
        a = np.arange(sides) / sides * 2 * np.pi
        ball = [(0, 1, 0)]
        for j, w in enumerate(v):
            b = a + (j % 2) * np.pi / sides
            ball += list(np.stack([np.sin(w) * np.cos(b), np.full(sides, np.cos(w)), np.sin(w) * np.sin(b)], 1))
        ball = np.array(ball + [(0, -1, 0)], F)
        far = 1.0 + (self.rng.random(len(ball)) - 0.5) * 2 * bumps
        q = ball * far[:, None] * r
        q[:, 1] = np.where(q[:, 1] < 0, q[:, 1] * flat, q[:, 1])
        normals = unit(ball / r) @ m.T
        points = q @ m.T + at
        if heart is not None:
            normals = unit(unit(points - np.asarray(heart, F)) * 1.2 + normals)
        grain = None if leaves is None else painted_leaves(len(points), *leaves)
        corners = [(0, 1 + (i + 1) % sides, 1 + i) for i in range(sides)]
        for j in range(len(v) - 1):
            for i in range(sides):
                p, q1 = 1 + j * sides + i, 1 + j * sides + (i + 1) % sides
                c, d = p + sides, q1 + sides
                corners += [(p, q1, c), (q1, d, c)] if j % 2 == 0 else [(p, d, c), (p, q1, d)]
        last = len(points) - 1
        base = 1 + (len(v) - 1) * sides
        corners += [(last, base + i, base + (i + 1) % sides) for i in range(sides)]
        self.bit(points, normals, corners, paint, sway, layers, grain)

    def leaf(self, at, way, up, long, wide=1.0, paint="leaf", outline=KITE, sway=0.0, bend=0.15, fold=0.0, normal=None, tip=None, layers="n", veins=True):
        """A leaf that grows from `at` along `way` with its upper side toward `up`. `wide` 1: as its outline is. `bend`: how far
        its tip hangs, `fold`: how far its sides lift, both as parts of its length. `normal`: lit as if it faced there.
        `tip`: another paint for its outer end. `veins`: True, False or "needles"."""
        way = unit(way)
        side = unit(np.cross(np.asarray(up, F), way))
        over = np.cross(way, side)
        o, corners = _outline(outline)
        lift = -bend * o[:, 0] ** 2 + fold * np.abs(o[:, 1])
        points = np.asarray(at, F) + (o[:, :1] * way + o[:, 1:] * wide * side + lift[:, None] * over) * long
        names = paint if tip is None else [paint if u < 0.55 else tip for u in o[:, 0]]
        self.bit(points, over if normal is None else normal, corners, names, sway, layers, _veins(outline, o, long, wide, veins))

    def blade(self, points, wide, paint, side=None, sway=0.0, normal=(0, 1, 0), tip=None, fold=0.0, layers="n", leaves=None):
        """A blade of grass, a reed leaf, a hanging twig with leaves: a band along a smooth curve, `wide` at each of the points
        (0 at the last one: a sharp end). `tip`: the colour turns to this one toward its end. `leaves`: see painted_leaves()."""
        p = np.asarray(points, F)
        k = len(p)
        wide = np.broadcast_to(np.asarray(wide, F), k)
        sway = np.broadcast_to(np.asarray(sway, F), k)
        way = unit(np.gradient(p, axis=0))
        side = unit(np.cross(way, (0, 1, 0)) if side is None else np.broadcast_to(np.asarray(side, F), p.shape))
        over = np.cross(side, way)
        rows, corners, paints, move = [], [], [], []
        for i in range(k):
            name = paint if tip is None or i < k * 0.5 else tip
            if i == k - 1 and wide[i] <= 1e-5:
                rows.append(p[i:i + 1])
                corners.append((2 * i - 2, 2 * i - 1, 2 * i))
            else:
                rows.append(np.array([p[i] - side[i] * wide[i] * 0.5 + over[i] * fold * wide[i], p[i] + side[i] * wide[i] * 0.5 + over[i] * fold * wide[i]]))
                if i > 0:
                    b = 2 * (i - 1)
                    corners += [(b, b + 1, b + 2), (b + 1, b + 3, b + 2)]
            paints += [name] * len(rows[-1])
            move += [sway[i]] * len(rows[-1])
        rows = np.concatenate(rows)
        self.bit(rows, normal, corners, paints, move, layers, None if leaves is None else painted_leaves(len(rows), *leaves))

    def flower(self, at, up, petals, inner, outer, paint, cup=0.2, wide=1.0, outline=OVAL, sway=0.0, turn=0.0, normal=None, tip=None, bend=0.1, vary=0.0, layers="n"):
        """Petals round a middle: from `inner` to `outer` metres out; `cup` 0 is flat and 1 stands up."""
        up = unit(up)
        side = unit(np.cross(up, (0, 0, 1) if abs(up[2]) < 0.9 else (1, 0, 0)))
        other = np.cross(up, side)
        for i in range(petals):
            a = (i / petals) * 2 * np.pi + turn
            out = np.cos(a) * side + np.sin(a) * other
            way = unit(out * (1 - cup) + up * cup) if cup < 1 else up
            long = (outer - inner) * (1 + (self.rng.random() - 0.5) * vary)
            self.leaf(np.asarray(at, F) + out * inner, way, up if cup < 0.7 else -out, long, wide * 2 * np.pi * outer / petals / max(outer - inner, 1e-6) * 1.15,
                      paint, outline, sway, bend, 0.0, unit(up * 0.8 + way * 0.5) if normal is None else normal, tip, layers, False)

    # ---- stones

    def stone(self, at, size, paint, planes=15, soft=0.10, rough=0.2, turn=(0, 0, 0), melt=0.02, how="add", seed=None):
        """Clay: an egg that is cut flat from many sides, as stones are. `size`: its half widths; `soft`: how round its
        edges are; `rough`: how unevenly it is cut."""
        rng = self.rng if seed is None else np.random.default_rng(seed)
        r, c, m = np.asarray(size, F) * np.ones(3, F), np.asarray(at, F), turned(turn)
        ways = unit(spread(planes, rng.random() * 6.3) + rng.normal(0, 0.16, (planes, 3)))
        far_out = np.linalg.norm(ways * r, axis=1) * (1 - rough * rng.random(planes))
        k = max(soft * float(r.min()), 1e-3)

        def far(p):
            q = ((p - c) @ m) @ ways.T - far_out
            most = q.max(axis=1)
            return most + k * np.log(np.exp((q - most[:, None]) / k).sum(axis=1))
        reach = np.abs(m) @ r
        return self.shape(far, c - reach, c + reach, paint, None, melt, how)

    def on(self, start, way):
        """Where one comes to the clay from `start` going along `way`, and which way it faces there."""
        at, way = np.asarray(start, F), unit(way)
        for _ in range(80):
            d = float(self._shape_at(at[None])[0])
            if d < 0.001:
                break
            at = at + way * d * 0.8
        return at, self._out(at[None], self.cell * 0.5)[0]

    def fern(self, at, angle, long, wide, paint, tip, rise=1.0, pairs=11, sway=0.10, layers="n", stalk=True):
        """A fern's leaf, like a feather: it rises from `at`, arches over and carries narrow leaflets on both sides, long ones in
        the middle and short ones toward its tip."""
        o, at = ring(angle, 1), np.asarray(at, F)
        line = curve([at, at + o * long * .16 + (0, long * rise * .46, 0), at + o * long * .50 + (0, long * rise * .70, 0), at + o * long * .82 + (0, long * rise * .55, 0), at + o * long * .98 + (0, long * rise * .30, 0)], 5)
        across = np.array([-o[2], 0, o[0]], F)
        n = len(line) - 1
        points, corners, paints, moves, faces = [], [], [], [], []
        def put(three, names, face, t):
            b = len(points)
            points.extend(three), corners.append((b, b + 1, b + 2)), paints.extend(names), moves.extend([sway * t * t] * 3), faces.extend([face] * 3)
        first = .16
        step = long * 1.18 * (1 - first) / pairs
        for i in range(pairs + 1):
            t = first + (1 - first) * i / pairs
            k = min(int(t * n), n - 1)
            q = line[k] + (line[k + 1] - line[k]) * (t * n - k)
            way = unit(line[k + 1] - line[k])
            over = np.cross(way, across)
            over = unit(over if over[1] > 0 else -over)
            if i == pairs:
                put([q - across * step * .5 - way * step * .4, q + across * step * .5 - way * step * .4, q + way * step * 1.1], [paint, paint, tip], unit(over + (0, .6, 0)), t)
                continue
            half = wide * (min(t / .34, 1) ** .7) * (1 - .90 * max(t - .30, 0) / .70)
            for s in (-1, 1):
                put([q - way * step * .66, q + way * step * .66, q + across * s * half * .90 + way * (half * .34 + step * .1) - over * half * (.50 + .12 * (i % 2))], [paint, paint, tip],
                    unit(over * .7 + (0, .7, 0) + across * s * .25), t)
        self.bit(points, np.array(faces), corners, paints, moves, layers)
        if stalk:
            self.tube([line[0], line[4]], [.013, .009], paint, 3, 1, [0, sway * .06], end="open", layers="n")

    # ---- a crown: branches, leaves on clumps, and what hangs from them

    def branches(self, trunk, clumps, thick=0.09, paint="bark", low=0.45, sides=5, up=0.35, sway=0.02, into=0.25):
        """A branch from the trunk (the line that tube() gave back) to each clump. `low`: how far below the clump it leaves
        the trunk, for each metre it goes aside; `up`: how much it bends upward on its way."""
        line = np.asarray(trunk, F)
        for q in clumps:
            goal = np.array(q[:3], F)
            aside = float(np.min(np.linalg.norm((line - goal)[:, [0, 2]], axis=1)))
            height = goal[1] - aside * low - 0.25
            i = int(np.argmin(np.abs(line[:, 1] - np.clip(height, line[0, 1] + 0.5, line[-1, 1]))))
            a = line[i]
            if np.linalg.norm(goal - a) < 0.35:
                continue
            b = goal - np.array([0, q[4] * into, 0], F)
            mid = a * 0.5 + b * 0.5 + np.array([0, -aside * up * 0.35, 0], F) + self.rng.normal(0, 0.05, 3)
            t = thick * (0.7 + 0.3 * min(aside, 2.0))
            self.tube([a, mid, b], [t, t * 0.72, t * 0.35], paint, sides, 3, [0, sway * 0.5, sway], layers="nf" if t > 0.06 else "n")

    def strands(self, clump, count, long, leaf=0.3, wide=0.7, paints=("leaf",), step=0.75, out=0.35, sway=(0.03, 0.16), low=-0.25, high=0.35, vary=0.35, outline=KITE,
                calm=0.6, heart=None, turn=0.0, layers="n"):
        """Thin twigs that hang from a clump, with leaves on both sides: `long` metres each, from places between `low` and
        `high` on the clump (-1 is its underside, 1 its top)."""
        at, r = np.array(clump[:3], F), np.array(clump[3:6], F)
        middle = at if heart is None else np.asarray(heart, F)
        for i in range(count):
            a = (i + self.rng.random() * 0.7) / count * 2 * np.pi + turn
            y = low + (high - low) * self.rng.random()
            w = math.sqrt(max(0.0, 1 - y * y))
            n0 = np.array([math.cos(a) * w, y, math.sin(a) * w], F)
            p = at + n0 * r * 0.92
            aside = unit(np.array([n0[0], 0, n0[2]], F) + 1e-6)
            far = long * (1 + (self.rng.random() - 0.5) * 2 * vary)
            many = max(2, int(far / (leaf * step)))
            face = unit(unit(p - middle) * calm + aside * (1 - calm) + (0, .15, 0) + self.rng.normal(0, .08, 3))
            paint = paints[int(self.rng.integers(len(paints)))]
            across = unit(np.cross(aside, (0, 1, 0)))
            for k in range(many):
                t = (k + 0.3) / many
                spot = p + aside * out * math.sin(min(t * 1.8, 1.57)) * r.min() * 0.6 - np.array([0, far * t ** 1.15, 0], F)
                side = across * (1 if k % 2 else -1)
                way = unit(np.array([0, -1, 0], F) + side * 0.55 + aside * 0.15 + self.rng.normal(0, .08, 3))
                move = sway[0] + (sway[1] - sway[0]) * t
                self.leaf(spot, way, aside, leaf * (1 - 0.35 * t) * (0.85 + 0.3 * self.rng.random()), wide, paint, outline, move, 0.1, 0.0, face, layers=layers)

    def bunch(self, at, many, size, paint, sway=0.06, high=0.8, layers="n"):
        """Berries side by side in a hanging bunch, round like a cushion. Every third one is "ripe", if there is such a paint."""
        at = np.asarray(at, F)
        wide = size * 0.98 * many ** 0.5
        for k in range(many):
            b, f = k * 2.4 + self.rng.random() * 0.8, math.sqrt((k + 0.2) / many)
            o = np.array([math.cos(b) * f * wide, -((k * 0.618) % 1.0) * wide * high, math.sin(b) * f * wide], F)
            self.blob(at + o, size * (0.88 + 0.3 * self.rng.random()), "ripe" if k % 3 == 1 and "ripe" in self.paints else paint, 5, 3, sway, turn=(0, k * 40, 0), layers=layers, leaves=(size * .85, .46))

    def fruit(self, clumps, count, size, paint, low=-0.6, high=0.5, sides=6, rows=3, sway=0.06, stalk=None, hang=0.0, many=1, far=True):
        """Apples, or berries in bunches of `many`, on the outside of the clumps. Their places are the marks "fruit"."""
        c = np.array([q[:6] for q in clumps], F)
        weight = (c[:, 3] * c[:, 5]) / (c[:, 3] * c[:, 5]).sum()
        done, tries, places, hung = 0, 0, [], []
        while done < count and tries < count * 30:
            tries += 1
            i = int(self.rng.choice(len(c), p=weight))
            y = low + (high - low) * self.rng.random()
            a, w = self.rng.random() * 6.283, math.sqrt(max(0.0, 1 - y * y))
            p = c[i, :3] + np.array([math.cos(a) * w, y, math.sin(a) * w], F) * c[i, 3:] * 1.0
            if self._inside(p, c, i) or any(np.linalg.norm(p - q) < size * 3.2 * many ** 0.5 for q in places):
                continue
            places.append(p)
            done += 1
            p = p - np.array([0, hang, 0], F)
            hung.append(p)
            if stalk is not None and hang > 0:
                self.tube([p + (0, hang * 1.6, 0), p + (0, size * 0.6, 0)], [0.008, 0.008], stalk, 3, 1, sway)
            if many == 1:
                self.blob(p, size, paint, sides, rows, sway)
            else:
                self.bunch(p, many, size, paint, sway)
            if far:
                self.blob(p, size * (1.25 if many == 1 else 1.0 * many ** 0.5), paint, 4, 2, sway, layers="f")
        self.mark_all("fruit", hung)
        return places

    def mark_all(self, name, places):
        """Many places under one name: Nature.marks("apple", "fruit") gives them back."""
        self.mark(name, [v for q in places for v in q])

    def crown(self, clumps, each=40, long=0.5, outline=BLUNT, paint="leaf", light="light", deep="deep", core=None, droop=0.6, lift=0.45,
              sway=(0.03, 0.08), heart=None, bare=0.25, wide=1.0, sides=9, rows=6, bend=0.25, jitter=0.18, calm=0.5, dabs=0.35, fins=0.5, far=0.22, shade=0.80,
              bumps=0.13, size=0.86, flat=0.75, layers="nfs", veins=True, leaves=None, far_leaf=None, far_core=None):
        """Clumps of leaves that make a crown: (x, y, z, rx, ry, rz) each, and perhaps the paint of all of it as the seventh.
        each: sprays of leaves on a clump of one metre; long: how long they are
        fins: how many of them stand out from the clump. They make its edge leafy, and the others the paint inside it
        droop, lift: how much a spray points down the slope, and away from the clump; bend: how far its tip hangs
        bare: how much of the underside has none
        calm: how much the whole crown decides the light, not each clump
        dabs: how many of the sprays that lie on the clump have another colour than it
        core: the paint of the clumps inside their leaves. With "deep" and dabs=1 every leaf is seen on it: for bushes, which
        she sees from near by
        size, bumps: how big and how uneven the clumps are inside their leaves; flat: how much of their lower half there is
        far, shade: how many of them the far layer keeps, and how big the shade's lumps are; far_leaf: their outline there,
        far_core: the paint of the clumps there
        leaves: how long and wide the leaves are that the shader paints on the clumps (see painted_leaves())"""
        leaves = leaves or (long * (.62 if isinstance(outline, tuple) else .50), .36)
        clumps = [tuple(c) for c in clumps]
        c = np.array([q[:6] for q in clumps], F)
        centre = (c[:, :3] * (c[:, 3:4] ** 2)).sum(0) / (c[:, 3:4] ** 2).sum() - (0, 0.35 * c[:, 4].mean(), 0) if heart is None else np.asarray(heart, F)
        top, low = (c[:, 1] + c[:, 4]).max(), (c[:, 1] - c[:, 4]).min()
        for i, q in enumerate(clumps):
            at, r = c[i, :3], c[i, 3:]
            mine = q[6] if len(q) > 6 else None
            height = (at[1] - low) / max(top - low, 1e-3)
            body = mine or core or (deep if deep and height < 0.34 else paint)
            if "n" in layers:
                self.blob(at, r * size, body, sides, rows, sway[0], centre, flat, bumps, leaves=leaves)
            if "f" in layers:
                self.blob(at, r * 0.97, far_core or body, max(5, sides - 3), max(3, rows - 2), sway[0], centre, flat, bumps, layers="f")
            if "s" in layers:
                self.blob(at, r * shade, body, 6, 4, sway[0], centre, flat, 0.0, layers="s")
            area = (((r[0] * r[1]) ** 1.6 + (r[0] * r[2]) ** 1.6 + (r[1] * r[2]) ** 1.6) / 3) ** (1 / 1.6)
            for layer in layers.replace("s", ""):
                many = max(4, int(each * area * (1 if layer == "n" else far)))
                size0 = long if layer == "n" else long * 1.35
                shape = outline if layer == "n" else far_leaf or (BLUNT if long > 0.4 and not isinstance(outline, tuple) else ROUND)
                out = spread(many, self.rng.random() * 6.3)
                out = unit(out + self.rng.normal(0, 0.10, out.shape))
                for n0 in out:
                    if n0[1] < -0.35 and self.rng.random() < bare * 2:
                        continue
                    n = unit(n0 / r)
                    p = at + n0 * r * (0.86 + 0.10 * self.rng.random())
                    if self._inside(p, c, i):
                        continue
                    down = np.array([0, -1, 0], F) + n * n[1]
                    any_way = self.rng.normal(0, 1, 3)
                    any_way = unit(any_way - n * (any_way @ n))
                    fin = self.rng.random() < fins
                    if fin:
                        way = unit(n * (0.55 + lift) + down * droop * 0.8 + any_way * 0.35)
                        up = np.cross(way, unit(np.cross(way, any_way) + down * 0.4))
                    else:
                        way = unit(n * lift * 0.5 + down * droop + any_way * (0.35 + 0.6 * max(n[1], 0)))
                        up = n
                    far_out = size0 * (0.78 + 0.44 * self.rng.random())
                    toward = unit(unit(p - centre) * calm + n * (1 - calm) + self.rng.normal(0, jitter, 3))
                    high = (p[1] - low) / max(top - low, 1e-3)
                    name = body
                    if mine is None and self.rng.random() < (dabs * 0.4 if fin else dabs + 0.5 * max(n[1] - 0.6, 0)):
                        k = 0.6 * n[1] + 0.8 * (high - 0.5) + self.rng.normal(0, 0.2)
                        name = light if light and k > 0.25 else deep if deep and k < -0.25 else paint
                    move = sway[0] + (sway[1] - sway[0]) * (0.4 + 0.6 * self.rng.random())
                    o, _ = _outline(shape)
                    self.leaf(p - way * far_out * (0.30 if fin else 0.22), way, up, far_out, wide * (-1 if self.rng.random() < 0.5 else 1), name, shape,
                              move * (0.4 + 0.6 * np.clip(o[:, 0], 0, 1)), bend, 0.0, toward, layers=layer,
                              veins=veins if fin or isinstance(outline, tuple) or veins == "needles" else leaves)

    @staticmethod
    def _inside(p, c, i):
        for j in range(len(c)):
            if j != i and (((p - c[j, :3]) / (c[j, 3:] * 0.86)) ** 2).sum() < 1:
                return True
        return False

    # ---- done

    def save(self):
        """Leaves everything for models/bake.gd, as clay.py does: the clay, and then the exact shapes of each layer.
        (The eighth paint is not one: it is the sway.)"""
        points, normals, corners = self._skin()
        names = list(self.paints)
        if len(points):
            if self.clay_out is not None:
                normals = unit(self.clay_out(points, normals))
            colors = self._colors(points)
            colors[:, 7] = np.clip(self.clay_sway(points), 0, 1) if self.clay_sway is not None else 0.0
            corners = _outward(points, normals, corners)
        else:
            colors = np.zeros((0, 8), F)
        parts, layers = [(points, normals, corners, colors)], []
        for layer, bits in self.layers.items():
            if not bits and not len(points):
                continue
            base, ep, en, ec, eo, eg = 0, [], [], [], [], []
            for p, n, c, which, sway, grain in bits:
                one = np.zeros((len(p), 8), F)
                one[np.arange(len(p)), which] = 1.0
                one[:, 7] = np.clip(sway, 0, 1)
                ep.append(p), en.append(n), ec.append(c + base), eo.append(one), eg.append(grain)
                base += len(p)
            parts.append((np.concatenate(ep), np.concatenate(en), np.concatenate(ec), np.concatenate(eo), np.concatenate(eg)) if ep else (points[:0], normals[:0], corners[:0], colors[:0], points[:0, :2]))
            layers.append([{"n": "near", "f": "far", "s": "shade"}[layer], self.clay_tris[layer], base, int(sum(len(c) for c in ec))])
        head = {"name": self.name, "tris": self.tris, "cell": self.cell, "paints": [[n, *self.paints[n]] for n in names], "bones": [], "marks": self.marks,
                "plant": [self.codes.get(n, PLAIN) for n in names], "skin": [len(points), len(corners)], "layers": layers}
        os.makedirs(RAW, exist_ok=True)
        with open(os.path.join(RAW, self.name + ".clay"), "wb") as f:
            text = json.dumps(head).encode()
            f.write(struct.pack("<i", len(text)) + text)
            for p, n, c, col, *grain in parts:
                f.write(p.astype("<f4").tobytes() + n.astype("<f4").tobytes())
                f.write(c[:, ::-1].astype("<i4").tobytes())
                f.write((np.clip(col, 0, 1) * 255).round().astype(np.uint8).tobytes())
                f.write(np.zeros((len(p), 4), "<i4").tobytes() + np.zeros((len(p), 4), "<f4").tobytes())
                if grain:
                    f.write(grain[0].astype("<f4").tobytes())
        print("%-16s %6d triangles of clay before thinning, exact:" % (self.name, len(corners)), *("%s %d" % (q[0], q[3]) for q in layers))
        return self


def _outward(points, normals, corners):
    a = points[corners]
    face = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
    wrong = np.einsum("ij,ij->i", face, normals[corners].sum(axis=1)) < 0
    corners = corners.copy()
    corners[wrong] = corners[wrong][:, ::-1]
    return corners


def _outline(outline):
    """Its points and triangles: a fan from the stalk, bands across it for those that bend, or what spray() made."""
    if isinstance(outline, tuple):
        return np.array(outline[0], F), outline[1]
    k = len(outline)
    return np.array(outline, F), _bands(k) if outline is OVAL or outline is ROUND else [(0, i, i + 1) for i in range(1, k - 1)]


def painted_leaves(many, long, wide=.36):
    """For bit(grain=...): close up, the shader paints leaves on this surface, so many metres long, one over the other like
    tiles; `wide`: half of that in parts of about two thirds of their length (.36 is a round leaf, .16 a needle)."""
    return np.tile(np.array([(long - FOLIAGE, wide)], F), (many, 1))


def _veins(outline, o, long, wide, veins):
    if isinstance(veins, tuple):
        return painted_leaves(len(o), *veins)
    if veins == "needles":
        return np.column_stack([o[:, 0] * long - NEEDLES, o[:, 1] * wide * long])
    if not veins:
        return None
    if isinstance(outline, tuple):  # (what spray() made: four points for each leaf)
        return np.tile(np.array([(0, 0), (.42, 1), (1, 0), (.42, -1)], F) - (VEINS, 0), (len(o) // 4, 1))
    if outline is KITE or outline is OVAL or outline is ROUND or outline is LOBED:
        return np.column_stack([o[:, 0] - VEINS, o[:, 1] / np.abs(o[:, 1]).max()])
    return None


def _bands(k):
    """Triangles of a leaf outline with a point at each end and pairs between them."""
    out = [(0, 1, k - 1)]
    for i in range(1, k // 2 - 1):
        out += [(i, i + 1, k - i), (i + 1, k - i - 1, k - i)]
    out.append((k // 2 - 1, k // 2, k // 2 + 1))
    return out
