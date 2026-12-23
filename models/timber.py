"""Carpentry: boards, turned posts, ropes, brass and shingles for the playground.

Clay (clay.py) is good for everything soft; this is for what a carpenter makes. Each
piece is an exact shape with planed edges, and every point of it knows where it is on
its own board: how far along the grain, how far from the edge. The shader
(shaders/timber.gdshader) paints the grain, the joints between boards and the worn
paint from that, so that a board needs only a few triangles.

    from timber import Timber, rect, disc
    m = Timber("playground_bench")
    m.plank((-.6, .3, 0), (.6, .3, 0), .12, .03, "lemon", wear=.5)
    m.lathe((0, 0, 0), (0, 1, 0), [(0, .06), (.1, .06), (.1, .04), (1, .035)], "wood")

All of these models share one set of paints (PAINTS), so any number of them can be
melted into one shape at the start of the game: see scripts/playground/timber.gd.
A model faces -Z, stands on y = 0, and all measures are metres.
"""
import contextlib
import json
import os
import struct

import numpy as np

from clay import RAW, Model, curve

F = np.float32

# Every paint of the playground: lit, shade. The first ones are bare wood.
PAINTS = {
    "wood": ("c9965f", "95683f"),     # honey, planed and oiled
    "plank": ("ab774c", "774d32"),    # the brown one
    "beam": ("80553a", "573726"),     # dark and old
    "pale": ("deb680", "ac8253"),     # fresh wood: ends, worn places
    "red": ("da2c38", "a31f33"),
    "tomato": ("e4513f", "b33638"),
    "lemon": ("f4f0bb", "d9c88f"),
    "yellow": ("f2c94c", "c99a2e"),
    "turf": ("3d8b68", "226f54"),
    "willow": ("87c38f", "549971"),
    "denim": ("6f93b0", "4a6c88"),
    "rose": ("ee8a8a", "c9606a"),
    "dark": ("5a3a2c", "38231a"),
    "brass": ("ecbd52", "b27f2f"),    # shines
    "enamel": ("f8efc8", "dccb95"),   # shines: the slide
    "stone": ("d2cba6", "a39c7d"),
    "white": ("fffbe2", "e6dcb4"),
    "rope": ("e3cd97", "b0935f"),     # twisted
    "glow": ("ffe08a", "ffd36b"),     # a lit window
    "rubber": ("4b4047", "2f282f"),   # a tyre
    "ginger": ("ea9a55", "c0703c"),
    "sky": ("8fc6dc", "649fbd"),
    "plum": ("a06a90", "704565"),
}
NAMES = list(PAINTS)


def unit(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


class Section:
    """What a board or a rope looks like where it is sawn off: points round it (x across, y toward its
    face), which way each looks, and where on its own side it is (-1 to 1) and how wide that side is."""

    def __init__(self, at, out, v, wide, closed=True):
        self.at, self.out = np.asarray(at, float), np.asarray(out, float)
        self.v, self.wide, self.closed = np.asarray(v, float), np.asarray(wide, float), closed


def rect(wide, thick, bevel=None):
    """A board: `wide` across, `thick` toward its face, its edges planed off by `bevel`."""
    x, y = wide * .5, thick * .5
    b = min(.012, x * .5, y * .5) if bevel is None else min(bevel, x * .9, y * .9)
    at = [(x, -y + b), (x, y - b), (x - b, y), (-x + b, y), (-x, y - b), (-x, -y + b), (-x + b, -y), (x - b, -y)]
    out = [(1, 0), (1, 0), (0, 1), (0, 1), (-1, 0), (-1, 0), (0, -1), (0, -1)]
    v = [(-y + b) / y, (y - b) / y, (x - b) / x, (-x + b) / x, (y - b) / y, (-y + b) / y, (-x + b) / x, (x - b) / x]
    return Section(at, out, v, [thick, thick, wide, wide, thick, thick, wide, wide])


def front(wide, thick, bevel=None):
    """Only the face and the edges of a board whose back nobody sees."""
    s = rect(wide, thick, bevel)
    return Section(s.at[:6], s.out[:6], s.v[:6], s.wide[:6], False)


def disc(thick, sides=8, flat=1.0):
    """A round stick or a rope, `thick` from its middle."""
    a = np.arange(sides + 1) / sides * 2 * np.pi
    way = np.stack([np.cos(a), np.sin(a)], 1)
    out = way * (1.0, 1.0 / flat)
    return Section(way * thick * (1.0, flat), out / np.linalg.norm(out, axis=1, keepdims=True), a / np.pi - 1.0, np.zeros(sides + 1), False)


def strip(points, wide=0.0):
    """An open line of (x, y): a trough, a lip. It shows on its left side as one goes along it."""
    p = np.asarray(points, float)
    way = np.gradient(p, axis=0)
    out = np.stack([-way[:, 1], way[:, 0]], 1)
    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
    along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    return Section(p, out, along / along[-1] * 2 - 1, np.full(len(p), wide), False)


def ears(p):
    """The corners of triangles that fill the outline `p` (2D, anticlockwise, may have bays)."""
    left, out = list(range(len(p))), []

    def turn(a, b, c):
        return (p[b][0] - p[a][0]) * (p[c][1] - p[a][1]) - (p[b][1] - p[a][1]) * (p[c][0] - p[a][0])
    guard = 0
    while len(left) > 3 and guard < 5000:
        guard += 1
        best, much = None, -1.0
        for i in range(len(left)):
            a, b, c = left[i - 1], left[i], left[(i + 1) % len(left)]
            if turn(a, b, c) <= 1e-12:
                continue
            if any(turn(a, b, k) >= -1e-12 and turn(b, c, k) >= -1e-12 and turn(c, a, k) >= -1e-12 for k in left if k not in (a, b, c)):
                continue
            # The roundest corner first: no long splinters.
            sides = sorted([np.hypot(*(p[a] - p[b])), np.hypot(*(p[b] - p[c])), np.hypot(*(p[c] - p[a]))])
            good = turn(a, b, c) / (sides[2] ** 2 + 1e-9)
            if good > much:
                best, much = i, good
        if best is None:
            break
        out.append((left[best - 1], left[best], left[(best + 1) % len(left)]))
        left.pop(best)
    if len(left) == 3:
        out.append(tuple(left))
    return out


def rounded(points, by, steps=3):
    """The same outline with its corners rounded off by `by` metres (one number, or one for each)."""
    p = np.asarray(points, float)
    by = np.broadcast_to(np.asarray(by, float), len(p))
    out = []
    for i in range(len(p)):
        a, b, c = p[i - 1], p[i], p[(i + 1) % len(p)]
        r = min(by[i], np.hypot(*(a - b)) * .49, np.hypot(*(c - b)) * .49)
        if r < 1e-4:
            out.append(b)
            continue
        s, e = b + unit(a - b) * r, b + unit(c - b) * r
        for k in range(steps + 1):
            t = k / steps
            out.append((1 - t) ** 2 * s + 2 * t * (1 - t) * b + t * t * e)
    return np.array(out)


class Timber(Model):
    def __init__(self, name, seed=1):
        super().__init__(name, paints=PAINTS)
        self.grain = []
        self.rng = np.random.default_rng(seed)
        self.where = [(np.zeros(3), np.eye(3))]

    # ---- where things go

    @contextlib.contextmanager
    def at(self, place, x=(1, 0, 0), y=(0, 1, 0), z=None):
        """Everything made inside `with m.at(...)` is measured from `place`, along these three ways."""
        x, y = unit(x), unit(y)
        z = unit(np.cross(x, y)) if z is None else unit(z)
        o, b = self.where[-1]
        self.where.append((o + b @ np.asarray(place, float), b @ np.stack([x, y, z], 1)))
        try:
            yield
        finally:
            self.where.pop()

    def spot(self, name, at):
        """Remembers a place for the game (Timber.spot() there)."""
        o, b = self.where[-1]
        self.mark(name, o + b @ np.asarray(at, float))

    def piece(self, points, normals, corners, paint, u=0.0, v=0.0, wide=0.0, wear=0.0, under="wood", ao=1.0, seed=None):
        n = len(points)
        o, b = self.where[-1]
        normals = np.asarray(normals, float) @ b.T
        normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-9)
        info = np.zeros((n, 8))
        names = [paint] * n if isinstance(paint, str) else paint
        info[:, 0] = [NAMES.index(p) for p in names]
        info[:, 1] = NAMES.index(under) if NAMES.index(names[0]) > 3 else info[:, 0]
        info[:, 2] = self.rng.integers(0, 256) if seed is None else seed
        info[:, 3] = np.clip(np.asarray(ao, float) * 255, 0, 255)
        info[:, 4] = np.clip(np.asarray(u, float) / .04, 0, 255)
        info[:, 5] = np.clip((np.asarray(v, float) * .5 + .5) * 255, 0, 255)
        info[:, 6] = np.clip(np.asarray(wide, float) / .016, 0, 255)
        info[:, 7] = np.clip(np.asarray(wear, float) * 255, 0, 255)
        self.extra.append([(o + np.asarray(points, float) @ b.T).astype(F), normals.astype(F), np.asarray(corners, np.int32), "wood", None])
        self.grain.append(info.round().astype(np.uint8))

    # ---- boards and sticks

    def sweep(self, line, section, paint, up=(0, 1, 0), size=None, caps=(True, True), end="pale", planed=.008, **more):
        """Draws `section` along `line`. `up`: which way its face looks (one way, or one for each point).
        `size`: how big it is at each point. `caps`: is it closed at its beginning and end."""
        line = np.asarray(line, float)
        n = len(line)
        round_ = np.linalg.norm(line[0] - line[-1]) < 1e-6
        way = np.gradient(line, axis=0)
        if round_:
            way[0] = way[-1] = line[1] - line[-2]
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
        ups = np.broadcast_to(np.asarray(up, float), (n, 3)).copy()
        ups -= way * np.einsum("ij,ij->i", ups, way)[:, None]
        ups /= np.maximum(np.linalg.norm(ups, axis=1, keepdims=True), 1e-9)
        side = np.cross(way, ups)
        size = np.broadcast_to(np.asarray(1.0 if size is None else size, float), n)
        long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
        k = len(section.at)
        rows, outs, us = [], [], []
        for i in range(n):
            at = line[i]
            if i == 0 and caps[0]:
                at = at + way[0] * planed
            if i == n - 1 and caps[1]:
                at = at - way[-1] * planed
            rows.append(at + size[i] * (section.at[:, :1] * side[i] + section.at[:, 1:] * ups[i]))
            outs.append(section.out[:, :1] * side[i] + section.out[:, 1:] * ups[i])
            us.append(np.full(k, long[i]))
        points, normals = np.concatenate(rows), np.concatenate(outs)
        corners = []
        for j in range(n - 1):
            for i in range(k if section.closed else k - 1):
                a, b = j * k + i, j * k + (i + 1) % k
                corners += [(a, b, a + k), (b, b + k, a + k)]
        ao = more.pop("ao", 1.0)
        ao = np.repeat(np.broadcast_to(np.asarray(ao, float), n), k) if np.ndim(ao) else ao
        wear = more.pop("wear", 0.0)
        wear = np.repeat(np.broadcast_to(np.asarray(wear, float), n), k) if np.ndim(wear) else wear
        seed = more.pop("seed", None)
        seed = int(self.rng.integers(0, 256)) if seed is None else seed
        self.piece(points, normals, corners, paint, u=np.concatenate(us), v=np.tile(section.v, n), wide=np.tile(section.wide, n), ao=ao, wear=wear, seed=seed, **more)
        # The sawn-off ends, with a planed edge round them.
        most = np.maximum(np.abs(section.at).max(axis=0), 1e-6)
        for which, i in ((0, 0), (1, n - 1)):
            if not caps[which] or size[i] < 1e-3:
                continue
            out = -way[0] if which == 0 else way[-1]
            small = section.at * np.maximum(1.0 - planed / (most * size[i]), .3)
            rim = line[i] + size[i] * (small[:, :1] * side[i] + small[:, 1:] * ups[i])
            ring = rows[0] if which == 0 else rows[-1]
            pts = np.concatenate([ring, rim])
            nrm = np.concatenate([outs[i], np.broadcast_to(out, (k, 3))])
            cor = []
            for q in range(k if section.closed else k - 1):
                a, b = q, (q + 1) % k
                cor += [(a, b, a + k), (b, b + k, a + k)]
            cor += [(k, k + q, k + q + 1) for q in range(1, k - 1)]
            self.piece(pts, nrm, cor, end if end else paint, ao=ao if np.ndim(ao) == 0 else float(np.asarray(ao)[i * k]), seed=seed)

    def plank(self, a, b, wide, thick, paint="wood", face=(0, 1, 0), bevel=None, bow=0.0, steps=1, taper=1.0, back=True, caps=(True, True), **more):
        """A board from `a` to `b` whose broad side looks toward `face`; `bow` metres: how much its
        middle rises that way; `taper`: how wide its far end is against its beginning."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        steps = max(steps, 4 if bow else 1)
        t = np.linspace(0, 1, steps + 1)[:, None]
        f = np.asarray(face, float)
        w = unit(b - a)
        f = unit(f - w * (f @ w))
        self.sweep(a + (b - a) * t + f * bow * 4 * t * (1 - t), rect(wide, thick, bevel) if back else front(wide, thick, bevel), paint, f,
                   1.0 + (taper - 1.0) * t[:, 0], caps, **more)

    def stick(self, points, thick, paint="wood", sides=8, per=3, caps=(True, True), up=(0, 1, 0), **more):
        """A round stick, a branch or a rope through `points`, `thick` from its middle at each of them."""
        p = np.asarray(points, float)
        line = curve(np.column_stack([p, np.broadcast_to(np.asarray(thick, float), len(p))]), per) if per > 1 else np.column_stack([p, np.broadcast_to(np.asarray(thick, float), len(p))])
        ways = np.diff(line[:, :3], axis=0)
        if abs(unit(ways[0]) @ unit(up)) > .9:
            up = (1, 0, 0) if abs(unit(ways[0])[0]) < .9 else (0, 0, 1)
        self.sweep(line[:, :3], disc(1.0, sides), paint, up, line[:, 3], caps, planed=more.pop("planed", min(.006, float(line[:, 3].min()) * .5)), end=more.pop("end", None), **more)

    def hoop(self, at, wide, section, paint, axis=(0, 1, 0), start=0.0, end=360.0, steps=24, face="out", caps=None, **more):
        """`section` drawn along a circle round `axis`, `wide` from its middle, from `start` to `end` degrees
        (0 is -Z, 90 is +X). `face`: its face looks "out", "in" or "up"."""
        y = unit(axis)
        z = unit(np.cross((1, 0, 0) if abs(y[0]) < .9 else (0, 0, 1), y))
        if abs(y[1]) > .99:
            z = np.array((0, 0, 1.0))
        x = np.cross(y, z)
        a = np.radians(np.linspace(start, end, steps + 1))[:, None]
        way = np.sin(a) * x - np.cos(a) * z
        whole = abs(end - start) >= 359.9
        line = np.asarray(at, float) + way * wide
        if whole:
            line[-1] = line[0]
        self.sweep(line, section, paint, {"out": way, "in": -way, "up": y}[face], caps=(not whole, not whole) if caps is None else caps, **more)

    def lathe(self, a, b, profile, paint="wood", sides=10, turn=0.0, start=0.0, end=360.0, sharp=42.0, ao=1.0, boards=0.0, **more):
        """Something turned on a lathe that stands on `a` with its axis toward `b`. `profile`: (how far
        from a along the axis, radius) or (…, …, paint from here on), from a's end on. `boards`: how
        many boards it is made of round it, as a barrel is of staves."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        y = unit(b - a)
        x = unit(np.cross(y, (0, 0, 1) if abs(y[2]) < .9 else (1, 0, 0)))
        z = np.cross(x, y)
        whole = abs(end - start) >= 359.9
        angles = np.radians(np.linspace(start, end, sides + 1) + turn)
        ways = np.sin(angles)[:, None] * x - np.cos(angles)[:, None] * z
        # Runs of the profile in one paint; inside each, sharp edges get two rings of points.
        runs, now = [], paint
        for p in profile:
            if len(p) > 2 and p[2] != now:
                if runs:
                    runs[-1][1].append((p[0], p[1]))
                now = p[2]
                runs.append([now, []])
            if not runs:
                runs.append([now, []])
            runs[-1][1].append((p[0], p[1]))
        seed = more.pop("seed", int(self.rng.integers(0, 256)))
        for colour, line in runs:
            line = np.array(line, float)
            if len(line) < 2:
                continue
            step = np.diff(line, axis=0)
            normal = np.stack([step[:, 0], -step[:, 1]], 1)       # (out, along the axis)
            normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)
            along = np.concatenate([[0], np.cumsum(np.linalg.norm(step, axis=1))])
            rings = [(0, normal[0])]
            for i in range(1, len(line) - 1):
                if normal[i - 1] @ normal[i] > np.cos(np.radians(sharp)):
                    rings.append((i, unit(normal[i - 1] + normal[i])))
                else:
                    rings += [(i, normal[i - 1]), (i, normal[i])]
            rings.append((len(line) - 1, normal[-1]))
            pts, nrm, us, vs = [], [], [], []
            for i, m in rings:
                pts.append(a + y * line[i][0] + ways * line[i][1])
                nrm.append(ways * m[0] + y * m[1])
                us.append(np.full(sides + 1, along[i]))
                vs.append(np.linspace(-1, 1, sides + 1))
            cor = []
            k = sides + 1
            for j in range(len(rings) - 1):
                if rings[j][0] == rings[j + 1][0]:
                    continue
                for i in range(sides):
                    p, q = j * k + i, j * k + i + 1
                    if line[rings[j][0]][1] > 1e-5:
                        cor.append((p, q, p + k))
                    if line[rings[j + 1][0]][1] > 1e-5:
                        cor.append((q, q + k, p + k))
            shade = ao if np.ndim(ao) == 0 else np.repeat(np.interp([line[i][0] for i, _ in rings], ao[0], ao[1]), k)
            wear = more.get("wear", 0.0)
            rub = wear if np.ndim(wear) == 0 else np.repeat(np.interp([line[i][0] for i, _ in rings], wear[0], wear[1]), k)
            rest = {q: w for q, w in more.items() if q != "wear"}
            self.piece(np.concatenate(pts), np.concatenate(nrm), cor, colour, u=np.concatenate(us), v=np.concatenate(vs), wide=boards, ao=shade, wear=rub, seed=seed, **rest)

    def plate(self, outline, thick, paint, soft=.015, side=None, back=True, grain=(0, 1), sharp=40.0, wide=None, **more):
        """A board sawn along `outline` (x, y), lying in the XY plane with its middle there: a fin, a
        star, the end of a fence board. `side`: the paint of its edge. `grain`: which way its wood runs."""
        p = np.asarray(outline, float)
        area = np.sum(p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1])
        if area < 0:
            p = p[::-1]
        n = len(p)
        step = np.roll(p, -1, 0) - p
        step /= np.maximum(np.linalg.norm(step, axis=1, keepdims=True), 1e-9)
        out = np.stack([step[:, 1], -step[:, 0]], 1)          # each edge's own way out
        before = np.roll(out, 1, 0)
        both = before + out
        both /= np.maximum(np.linalg.norm(both, axis=1, keepdims=True), 1e-9)
        inner = p - both * (soft / np.maximum(np.einsum("ij,ij->i", both, out), .45))[:, None]
        h = thick * .5
        s = min(soft, h * .98)
        g = unit(grain)
        across = np.array((g[1], -g[0]))
        middle = (p @ across).min() * .5 + (p @ across).max() * .5
        half = max((p @ across).max() - middle, 1e-4)
        low = (p @ g).min()

        def on(q, z):
            return np.column_stack([q, np.full(len(q), z)])
        seed = int(more.pop("seed", self.rng.integers(0, 256)))
        faces = ears(inner)
        spread = half * 2 if wide is None else wide
        for z, way in ((h, 1.0), (-h, -1.0)) if back else ((h, 1.0),):
            self.piece(on(inner, z), np.tile((0, 0, way), (n, 1)), faces, paint, u=inner @ g - low, v=(inner @ across - middle) / half, wide=spread, seed=seed, **more)
        edge = side or paint
        pts, nrm, cor = [], [], []
        for i in range(n):
            j = (i + 1) % n
            smooth_a = before[i] @ out[i] > np.cos(np.radians(sharp))
            smooth_b = out[i] @ out[j] > np.cos(np.radians(sharp))
            na = both[i] if smooth_a else out[i]
            nb = both[j] if smooth_b else out[i]
            rows = [(inner, h, 0), (p, h - s, 1), (p, s - h, 1)] + ([(inner, -h, -1)] if back else [])
            first = len(pts)
            for ring, z, kind in rows:
                for q, m in ((ring[i], na), (ring[j], nb)):
                    pts.append((q[0], q[1], z))
                    nrm.append((m[0], m[1], 0) if kind == 1 else (0, 0, 1 if kind == 0 else -1))
            for r in range(len(rows) - 1):
                a = first + r * 2
                cor += [(a, a + 1, a + 2), (a + 1, a + 3, a + 2)]
        self.piece(np.array(pts), np.array(nrm), cor, edge, u=.3, v=0, wide=0, seed=seed, **more)

    # ---- small things

    def ball(self, at, size, paint="brass", sides=10, rows=None, **more):
        r = np.full(3, size, float) if np.isscalar(size) else np.asarray(size, float)
        rows = rows or max(3, sides // 2)
        v = np.linspace(0, np.pi, rows + 1)[:, None]
        u = (np.arange(sides) / sides * 2 * np.pi)[None, :]
        way = np.stack([np.sin(v) * np.cos(u), np.cos(v) * np.ones_like(u), np.sin(v) * np.sin(u)], -1).reshape(-1, 3)
        cor = []
        for j in range(rows):
            for i in range(sides):
                a, b = j * sides + i, j * sides + (i + 1) % sides
                if j > 0:
                    cor.append((a, b, a + sides))
                if j < rows - 1:
                    cor.append((b, b + sides, a + sides))
        self.piece(np.asarray(at, float) + way * r, way / r, cor, paint, u=.5, **more)

    def nail(self, at, out, size=.014, paint="dark", high=.35):
        """The round head of a nail or a bolt."""
        y = unit(out)
        x = unit(np.cross(y, (0, 1, 0) if abs(y[1]) < .8 else (1, 0, 0)))
        z = np.cross(x, y)
        a = np.arange(6) / 6 * 2 * np.pi
        ring = np.cos(a)[:, None] * x + np.sin(a)[:, None] * z
        at = np.asarray(at, float)
        pts = np.concatenate([at + ring * size, [at + y * size * high]])
        nrm = np.concatenate([ring * .8 + y * .6, [y]])
        self.piece(pts, nrm, [(i, (i + 1) % 6, 6) for i in range(6)], paint, u=.5)

    def star(self, points, outer, inner, turn=0.0):
        a = np.radians(90 + turn) + np.arange(points * 2) * np.pi / points
        r = np.where(np.arange(points * 2) % 2 == 0, outer, inner)
        return np.stack([np.cos(a) * r, np.sin(a) * r], 1)

    # ---- saving

    def save(self):
        if self.lumps:
            raise ValueError("%s: no clay in a piece of carpentry" % self.name)
        super().save()
        # clay.py has written a paint for each point; here each has its place on its own board instead.
        path = os.path.join(RAW, self.name + ".clay")
        with open(path, "rb") as f:
            raw = bytearray(f.read())
        size = struct.unpack("<i", raw[:4])[0]
        points = sum(len(e[0]) for e in self.extra)
        corners = sum(len(e[2]) for e in self.extra)
        start = 4 + size + points * 24 + corners * 12
        raw[start:start + points * 8] = np.concatenate(self.grain).tobytes()
        with open(path, "wb") as f:
            f.write(raw)
        return self


MODELS = {}
