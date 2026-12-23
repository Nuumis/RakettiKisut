"""Soft clay for the models of the game: animals, trees, statues, fish.

A model is a list of lumps and rolls that melt into each other, some of them only
paint. From these one unbroken skin is made, with its colours and its bones, and
saved as models/NAME.res, which the game loads (scripts/clay.gd). A model faces
-Z, stands on y = 0, x is to its left side seen from the front, and all measures
are metres.

    from clay import Model
    m = Model("fox", cell=0.011, tris=2200, paints={"fur": ("e27b3a", "b2562a"), "white": ("fffbe8", "cfc4a2")})
    m.bone("hips", None, (0, .31, .16))
    m.ball((0, .32, .1), (.085, .095, .13), "fur", bone="hips", melt=.03)
    m.save()

Needs only numpy. See make_models.py for how all of them are made.
"""
import json
import os
import struct

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "raw")
F = np.float32


def turned(turn):
    """A 3x3 rotation from degrees about x, y and z (as rotation_degrees in Godot)."""
    x, y, z = np.radians(turn)
    cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return (ry @ rx @ rz).astype(F)


def curve(points, per=6):
    """A smooth line through `points` (of any width: x, y, z and e.g. a radius), `per` steps between two."""
    p = np.asarray(points, F)
    out = []
    for i in range(len(p) - 1):
        a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
        for k in range(per):
            t = k / per
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3))
    out.append(p[-1])
    return np.array(out, F)


class _Lump:
    def __init__(self, how, far, low, high, paint, bone, melt):
        self.how, self.far, self.paint, self.bone, self.melt = how, far, paint, bone, melt
        self.low, self.high = np.asarray(low, F), np.asarray(high, F)


class Model:
    """cell: how fine the clay is felt (the smallest detail is about two of these); tris: how many
    triangles are kept, more or less; tie: how softly the skin follows two bones where they meet;
    paints: up to eight colours by name, each (lit, shade) as in scripts/pal.gd. The game can give others."""

    def __init__(self, name, cell=0.012, tris=2000, paints=None, tie=0.018):
        self.name, self.cell, self.tris, self.tie = name, cell, tris, tie
        self.paints = dict(paints or {"clay": ("fffbe8", "cfc4a2")})
        self.bones = []      # [name, parent number, place]
        self.lumps = []
        self.extra = []      # exact little shapes: [points, normals, corners, paint, bone, both sides]
        self.marks = {}      # named places, for hats, seats and speech bubbles

    # ---- bones and marks

    def bone(self, name, parent, at):
        """A joint at `at`. Bones turn about their joints; a parent must be made before its children."""
        names = [b[0] for b in self.bones]
        self.bones.append([name, -1 if parent is None else names.index(parent), [float(v) for v in at]])
        return name

    def mark(self, name, at):
        self.marks[name] = [float(v) for v in at]

    # ---- clay. how: "add" it, "cut" it away, or only "paint" what is inside it

    def ball(self, at, size, paint=None, bone=None, melt=0.02, turn=(0, 0, 0), how="add"):
        """An egg: `size` is its half width along x, y and z (or one number)."""
        r = np.full(3, size, F) if np.isscalar(size) else np.asarray(size, F)
        c, m = np.asarray(at, F), turned(turn)

        def far(p):
            q = (p - c) @ m
            k0 = np.linalg.norm(q / r, axis=1)
            k1 = np.linalg.norm(q / (r * r), axis=1)
            return np.where(k1 > 1e-6, k0 * (k0 - 1.0) / np.maximum(k1, 1e-6), -r.min())
        reach = np.abs(m) @ r
        return self._lump(how, far, c - reach, c + reach, paint, bone, melt)

    def roll(self, a, b, thick, thin=None, paint=None, bone=None, melt=0.02, how="add", flat=None):
        """A roll from `a` to `b`, `thick` metres from its middle at a and `thin` at b. `bone` may be a pair:
        the skin then follows the first at a and the second at b. flat=(way, how much) presses it flat."""
        a, b = np.asarray(a, F), np.asarray(b, F)
        thin = thick if thin is None else thin
        ab = b - a
        over = 1.0 / max(float(ab @ ab), 1e-9)
        press = None if flat is None else (np.asarray(flat[0], F) / np.linalg.norm(flat[0]), 1.0 / flat[1])

        def along(p):
            return np.clip(((p - a) @ ab) * over, 0.0, 1.0)

        def far(p):
            t = along(p)
            d = p - (a + t[:, None] * ab)
            if press is not None:
                d = d + ((d @ press[0]) * (press[1] - 1.0))[:, None] * press[0]
            return np.linalg.norm(d, axis=1) - (thick + (thin - thick) * t)
        r = max(thick, thin)
        lump = self._lump(how, far, np.minimum(a, b) - r, np.maximum(a, b) + r, paint, bone, melt)
        lump.along = along
        return lump

    def rope(self, points, thick, paint=None, bone=None, melt=0.02, how="add", per=4, flat=None):
        """Rolls along a smooth curve through `points`, `thick` at each of them (a neck, a tail, a horn).
        `bone` may be a list with a bone for each point."""
        line = curve(np.column_stack([np.asarray(points, F), np.broadcast_to(np.asarray(thick, F), len(points))]), per)
        for i in range(len(line) - 1):
            who = bone
            if isinstance(bone, (list, tuple)):
                k = i / per
                who = bone[min(int(k + 0.5), len(bone) - 1)]
            self.roll(line[i][:3], line[i + 1][:3], float(max(line[i][3], 1e-4)), float(max(line[i + 1][3], 1e-4)), paint, who,
                      melt if i == 0 else min(melt, 0.004), how, flat)

    def slab(self, at, size, paint=None, bone=None, melt=0.02, turn=(0, 0, 0), soft=0.02, how="add"):
        """A box with rounded edges: `size` is its whole width along x, y and z, `soft` how round it is."""
        half, c, m = np.asarray(size, F) * 0.5, np.asarray(at, F), turned(turn)
        soft = min(soft, float(half.min()) * 0.98)

        def far(p):
            q = np.abs((p - c) @ m) - (half - soft)
            return np.linalg.norm(np.maximum(q, 0.0), axis=1) + np.minimum(q.max(axis=1), 0.0) - soft
        reach = np.abs(m) @ half
        return self._lump(how, far, c - reach, c + reach, paint, bone, melt)

    def drum(self, a, b, thick, thin=None, paint=None, bone=None, melt=0.01, soft=0.01, how="add"):
        """A round post with flat ends from `a` to `b` (a trunk, a stump, a wheel); `soft` rounds its edges."""
        a, b = np.asarray(a, F), np.asarray(b, F)
        thin = thick if thin is None else thin
        long = float(np.linalg.norm(b - a))
        way = (b - a) / long

        def far(p):
            q = p - a
            y = q @ way
            r = np.linalg.norm(q - y[:, None] * way, axis=1)
            wide = thick + (thin - thick) * np.clip(y / long, 0.0, 1.0) - soft
            dx, dy = r - wide, np.abs(y - long * 0.5) - (long * 0.5 - soft)
            return np.sqrt(np.maximum(dx, 0) ** 2 + np.maximum(dy, 0) ** 2) + np.minimum(np.maximum(dx, dy), 0.0) - soft
        r = max(thick, thin)
        return self._lump(how, far, np.minimum(a, b) - r, np.maximum(a, b) + r, paint, bone, melt)

    def ring(self, at, wide, thick, paint=None, bone=None, melt=0.01, turn=(0, 0, 0), how="add"):
        """A ring lying flat round y, `wide` from the middle to the middle of its rope."""
        c, m = np.asarray(at, F), turned(turn)

        def far(p):
            q = (p - c) @ m
            return np.sqrt((np.sqrt(q[:, 0] ** 2 + q[:, 2] ** 2) - wide) ** 2 + q[:, 1] ** 2) - thick
        reach = np.abs(m) @ np.array([wide + thick, thick, wide + thick], F)
        return self._lump(how, far, c - reach, c + reach, paint, bone, melt)

    def slice(self, at, way, melt=0.0):
        """Cuts away everything on the side of `at` that `way` points to."""
        c, n = np.asarray(at, F), np.asarray(way, F) / np.linalg.norm(way)
        return self._lump("cut", lambda p: -((p - c) @ n), c, c, None, None, melt)

    def shape(self, far, low, high, paint=None, bone=None, melt=0.02, how="add"):
        """Any shape of your own: far(points) -> metres to its surface, below zero inside; low, high: a box round it."""
        return self._lump(how, far, low, high, paint, bone, melt)

    def _lump(self, how, far, low, high, paint, bone, melt):
        if paint is not None and paint not in self.paints:
            raise ValueError("%s: no paint called %s" % (self.name, paint))
        lump = _Lump(how, far, low, high, paint, bone, melt)
        self.lumps.append(lump)
        return lump

    # ---- exact little shapes on top of the clay: eyes, noses, whiskers, feathers, leaves

    def bead(self, at, size, paint, bone=None, turn=(0, 0, 0), sides=10):
        """A small egg that is as round and as sharp as can be: an eye, the shine in it, a nose."""
        r = np.full(3, size, F) if np.isscalar(size) else np.asarray(size, F)
        rows = max(3, sides // 2)
        v = np.linspace(0, np.pi, rows + 1)[:, None]
        u = (np.arange(sides) / sides * 2 * np.pi)[None, :]
        unit = np.stack([np.sin(v) * np.cos(u), np.cos(v) * np.ones_like(u), np.sin(v) * np.sin(u)], -1).reshape(-1, 3).astype(F)
        m = turned(turn)
        points = unit * r @ m.T + np.asarray(at, F)
        normals = unit / r
        normals = (normals / np.linalg.norm(normals, axis=1, keepdims=True)) @ m.T
        corners = []
        for j in range(rows):
            for i in range(sides):
                a, b = j * sides + i, j * sides + (i + 1) % sides
                c, d = a + sides, b + sides
                if j > 0:
                    corners.append((a, b, c))
                if j < rows - 1:
                    corners.append((b, d, c))
        self.extra.append([points, normals, np.array(corners, np.int32), paint, bone])

    def tube(self, points, thick, paint, bone=None, sides=6, per=3):
        """A thin exact tube along a smooth curve: a whisker, a twig, an antler, a stalk."""
        line = curve(np.column_stack([np.asarray(points, F), np.broadcast_to(np.asarray(thick, F), len(points))]), per)
        at, r = line[:, :3], line[:, 3]
        way = np.gradient(at, axis=0)
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        side = np.cross(way[0], (0, 0, 1) if abs(way[0][2]) < 0.8 else (1, 0, 0))
        rows, outs = [], []
        for i in range(len(at)):
            side = side - way[i] * (side @ way[i])
            side /= np.linalg.norm(side)
            other = np.cross(way[i], side)
            a = np.arange(sides) / sides * 2 * np.pi
            out = np.cos(a)[:, None] * side + np.sin(a)[:, None] * other
            rows.append(at[i] + out * max(r[i], 1e-4))
            outs.append(out)
        points, normals = np.concatenate(rows), np.concatenate(outs)
        corners = []
        for j in range(len(at) - 1):
            for i in range(sides):
                a, b = j * sides + i, j * sides + (i + 1) % sides
                corners += [(a, b, a + sides), (b, b + sides, a + sides)]
        for end, n in ((0, -way[0]), (len(at) - 1, way[-1])):
            hub = len(points)
            points = np.concatenate([points, [at[end] + n * r[end] * 0.5]])
            normals = np.concatenate([normals, [n]])
            for i in range(sides):
                a, b = end * sides + i, end * sides + (i + 1) % sides
                corners.append((hub, b, a) if end == 0 else (hub, a, b))
        self.extra.append([points.astype(F), normals.astype(F), np.array(corners, np.int32), paint, bone])

    def fin(self, outline, paint, bone=None, thick=0.006, bow=None):
        """A thin blade through the corners of `outline` (3D points going round it, more or less flat):
        a wing feather, a fish's fin, a leaf. Seen from both sides. `bow`: a point its middle is pulled to."""
        p = np.asarray(outline, F)
        middle = p.mean(axis=0) if bow is None else np.asarray(bow, F)
        n = np.zeros(3, F)
        for i in range(len(p)):
            n += np.cross(p[i] - middle, p[(i + 1) % len(p)] - middle)
        n /= np.linalg.norm(n)
        points = np.concatenate([p + n * thick * 0.15, [middle + n * thick * 0.5], p - n * thick * 0.15, [middle - n * thick * 0.5]])
        k = len(p)
        out = (p - middle)
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
        normals = np.concatenate([n + out * 0.35, [n], -n + out * 0.35, [-n]])
        normals /= np.linalg.norm(normals, axis=1, keepdims=True)
        corners = []
        for i in range(k):
            j = (i + 1) % k
            corners += [(i, j, k), (k + 1 + j, k + 1 + i, 2 * k + 1), (i, k + 1 + i, j), (j, k + 1 + i, k + 1 + j)]
        self.extra.append([points.astype(F), normals.astype(F), np.array(corners, np.int32), paint, bone])

    def both(self, make):
        """Calls make(side) with side = -1 and 1: for legs, ears and eyes."""
        for side in (-1, 1):
            make(side)

    # ---- the skin

    def _shape_at(self, p):
        """How far `p` is from the clay (below zero inside)."""
        d = np.full(len(p), 1e3, F)
        for l in self.lumps:
            if l.how == "paint":
                continue
            e = l.far(p).astype(F)
            k = max(l.melt, 1e-5)
            if l.how == "add":
                h = np.maximum(k - np.abs(d - e), 0.0) / k
                d = np.minimum(d, e) - h * h * k * 0.25
            else:
                h = np.maximum(k - np.abs(-d - e), 0.0) / k
                d = np.maximum(d, -e) + h * h * k * 0.25
        return d

    def _skin(self):
        solid = [l for l in self.lumps if l.how == "add"]
        if not solid:
            return np.zeros((0, 3), F), np.zeros((0, 3), F), np.zeros((0, 3), np.int32)
        h = self.cell
        low = np.min([l.low for l in solid], axis=0) - 2.5 * h - max(l.melt for l in solid) * 0.25
        high = np.max([l.high for l in solid], axis=0) + 2.5 * h + max(l.melt for l in solid) * 0.25
        n = np.ceil((high - low) / h).astype(int) + 1
        if np.prod(n) > 14e6:
            raise ValueError("%s: too fine a cell (%s points)" % (self.name, n))
        # Felt roughly first, and closely only near the surface.
        rough = 4
        cn = np.ceil(n / rough).astype(int) + 1
        axes = [low[i] + (np.arange(cn[i]) * rough + rough * 0.5) * h for i in range(3)]
        cp = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3).astype(F)
        near = np.concatenate([self._shape_at(c) for c in np.array_split(cp, max(1, len(cp) // 200000))])
        near = (np.abs(near) < rough * h * 1.7).reshape(cn)
        full = n
        near_full = near.repeat(rough, 0).repeat(rough, 1).repeat(rough, 2)[:full[0], :full[1], :full[2]]
        rough_sign = None
        grid = np.full(full, 1.0, F)
        ix = np.argwhere(near_full)
        pts = (low + ix * h).astype(F)
        vals = np.concatenate([self._shape_at(c) for c in np.array_split(pts, max(1, len(pts) // 200000))])
        # Far from the surface only inside or outside matters.
        cs = np.concatenate([self._shape_at(c) for c in np.array_split(cp, max(1, len(cp) // 200000))]).reshape(cn)
        rough_sign = np.sign(cs).repeat(rough, 0).repeat(rough, 1).repeat(rough, 2)[:full[0], :full[1], :full[2]]
        grid[:] = rough_sign
        grid[ix[:, 0], ix[:, 1], ix[:, 2]] = vals

        # Surface nets: one point in every cell the surface passes through.
        inside = grid < 0
        corner = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
        count = sum(inside[i:full[0] - 1 + i, j:full[1] - 1 + j, k:full[2] - 1 + k].astype(np.int8) for i, j, k in corner)
        cells = np.argwhere((count > 0) & (count < 8))
        number = np.full(np.array(full) - 1, -1, np.int32)
        number[cells[:, 0], cells[:, 1], cells[:, 2]] = np.arange(len(cells))
        total, times = np.zeros((len(cells), 3), F), np.zeros(len(cells), F)
        for a in range(8):
            for axis in range(3):
                b = list(corner[a])
                if b[axis] == 1:
                    continue
                b[axis] = 1
                va = grid[tuple((cells + corner[a]).T)]
                vb = grid[tuple((cells + b).T)]
                cross = (va < 0) != (vb < 0)
                t = np.where(cross, va / np.where(cross, va - vb, 1), 0)
                at = np.array(corner[a], F) + t[:, None] * (np.array(b, F) - np.array(corner[a], F))
                total += at * cross[:, None]
                times += cross
        points = low + (cells + total / times[:, None]) * h
        quads = []
        for axis in range(3):
            u, v = (axis + 1) % 3, (axis + 2) % 3
            first = [slice(None)] * 3
            second = [slice(None)] * 3
            first[axis], second[axis] = slice(0, full[axis] - 1), slice(1, full[axis])
            cross = inside[tuple(first)] != inside[tuple(second)]
            e = np.argwhere(cross)
            e = e[(e[:, u] > 0) & (e[:, v] > 0) & (e[:, u] < full[u] - 1) & (e[:, v] < full[v] - 1)]
            du, dv = np.zeros(3, int), np.zeros(3, int)
            du[u], dv[v] = 1, 1
            four = [number[tuple((e - s).T)] for s in (du + dv, dv, 0 * du, du)]
            flip = ~inside[tuple(e.T)]
            q = np.stack(four, 1)
            q[flip] = q[flip][:, ::-1]
            quads.append(q)
        quads = np.concatenate(quads)
        quads = quads[(quads >= 0).all(axis=1)]
        # Onto the true surface, and which way it faces there.
        points = points.astype(F)
        for k in range(3):
            normal = self._out(points, h * 0.35)
            points -= normal * np.clip(self._shape_at(points), -h, h)[:, None]
        normal = self._out(points, h * 0.5)
        # Each four-cornered piece is split along its shorter side.
        a, b, c, d = (points[quads[:, i]] for i in range(4))
        short = np.linalg.norm(a - c, axis=1) <= np.linalg.norm(b - d, axis=1)
        q = quads
        corners = np.concatenate([q[short][:, [0, 1, 2]], q[short][:, [0, 2, 3]], q[~short][:, [0, 1, 3]], q[~short][:, [1, 2, 3]]])
        return points, normal, corners

    def _out(self, p, e):
        g = np.zeros_like(p)
        for i in range(3):
            s = np.zeros(3, F)
            s[i] = e
            g[:, i] = self._shape_at(p + s) - self._shape_at(p - s)
        return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)

    def _colors(self, p):
        names = list(self.paints)
        away = np.full((len(p), 8), 1e3, F)
        for l in self.lumps:
            if l.how == "add" and l.paint is not None:
                i = names.index(l.paint)
                away[:, i] = np.minimum(away[:, i], l.far(p))
        w = np.exp(-(away - away.min(axis=1, keepdims=True)) / (self.cell * 0.8))
        for l in self.lumps:
            if l.how == "paint":
                in_it = np.clip(0.5 - l.far(p) / (self.cell * 2.0), 0.0, 1.0)[:, None]
                one = np.zeros(8, F)
                one[names.index(l.paint)] = 1.0
                w = w * (1.0 - in_it) + one * in_it
        return w / np.maximum(w.max(axis=1, keepdims=True), 1e-9)

    def _pulls(self, p):
        """Which bones each point follows, and how much: four at most."""
        names = [b[0] for b in self.bones]
        n = len(names)
        pull = np.zeros((len(p), n), F)
        for l in self.lumps:
            if l.how != "add" or l.bone is None:
                continue
            much = np.exp(-np.maximum(l.far(p), 0.0) / self.tie)
            if isinstance(l.bone, (list, tuple)):
                t = l.along(p)
                pull[:, names.index(l.bone[0])] = np.maximum(pull[:, names.index(l.bone[0])], much * (1 - t))
                pull[:, names.index(l.bone[1])] = np.maximum(pull[:, names.index(l.bone[1])], much * t)
            else:
                pull[:, names.index(l.bone)] = np.maximum(pull[:, names.index(l.bone)], much)
        k = min(4, n)
        best = np.argsort(-pull, axis=1)[:, :k]
        much = np.take_along_axis(pull, best, axis=1)
        much[much < 0.04 * much.max(axis=1, keepdims=True)] = 0
        much /= np.maximum(much.sum(axis=1, keepdims=True), 1e-9)
        bones, weights = np.zeros((len(p), 4), np.int32), np.zeros((len(p), 4), F)
        bones[:, :k], weights[:, :k] = best, much
        weights[weights.sum(axis=1) == 0, 0] = 1.0
        return bones, weights

    def save(self):
        """Makes the skin and leaves it for models/bake.gd, which thins it out and saves it for the game."""
        points, normals, corners = self._skin()
        colors = self._colors(points) if len(points) else np.zeros((0, 8), F)
        bones, weights = self._pulls(points) if self.bones and len(points) else (np.zeros((len(points), 4), np.int32), np.tile(np.array([1, 0, 0, 0], F), (len(points), 1)))
        names, joints = list(self.paints), [b[0] for b in self.bones]
        ep, en, ec, ecol, eb, ew = [], [], [], [], [], []
        base = 0
        for p, n, c, paint, bone in self.extra:
            one = np.zeros((len(p), 8), F)
            one[:, names.index(paint)] = 1.0
            b = np.zeros((len(p), 4), np.int32)
            b[:, 0] = joints.index(bone) if bone else 0
            w = np.zeros((len(p), 4), F)
            w[:, 0] = 1.0
            # Whichever way the corners were given, they go round so that the outside shows.
            a = p[c]
            face = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
            wrong = np.einsum("ij,ij->i", face, n[c].sum(axis=1)) < 0
            c = c.copy()
            c[wrong] = c[wrong][:, ::-1]
            ep.append(p), en.append(n), ec.append(c + base), ecol.append(one), eb.append(b), ew.append(w)
            base += len(p)
        # The same check for the clay.
        if len(corners):
            a = points[corners]
            face = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
            wrong = np.einsum("ij,ij->i", face, normals[corners].sum(axis=1)) < 0
            corners[wrong] = corners[wrong][:, ::-1]
        head = {"name": self.name, "tris": self.tris, "paints": [[n, *self.paints[n]] for n in names], "bones": self.bones, "marks": self.marks,
                "skin": [len(points), len(corners)], "extra": [base, int(sum(len(c) for c in ec))]}
        os.makedirs(RAW, exist_ok=True)
        with open(os.path.join(RAW, self.name + ".clay"), "wb") as f:
            text = json.dumps(head).encode()
            f.write(struct.pack("<i", len(text)) + text)
            for p, n, c, col, b, w in ((points, normals, corners, colors, bones, weights),
                                      (np.concatenate(ep), np.concatenate(en), np.concatenate(ec), np.concatenate(ecol), np.concatenate(eb), np.concatenate(ew)) if ep else
                                      (points[:0], normals[:0], corners[:0], colors[:0], bones[:0], weights[:0])):
                f.write(p.astype("<f4").tobytes() + n.astype("<f4").tobytes())
                # Godot wants the corners the other way round.
                f.write(c[:, ::-1].astype("<i4").tobytes())
                f.write((np.clip(col, 0, 1) * 255).round().astype(np.uint8).tobytes())
                f.write(b.astype("<i4").tobytes() + w.astype("<f4").tobytes())
        print("%-22s %6d points %6d triangles before thinning, %d more" % (self.name, len(points), len(corners), head["extra"][1]))
        return self
