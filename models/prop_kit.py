"""Exact shapes for things made by hand: boards, bars, turned wood, cloth, wicker, stones.

clay.py feels its way to one soft skin, which is right for bread, cats and sacks. A bench is
made of boards with planed edges: those are crisper and cheaper when their corners are given
exactly. A Prop can have both, and all of it is still one model with up to eight paints, so
it costs one draw. Used by props_*.py:

    from prop_kit import Prop, WOOD
    m = Prop("bench", {"wood": WOOD, "iron": IRON})
    m.board((0, .29, 0), (1.5, .03, .09), "wood", grain=2)
    m.beam([(0, 0, 0), (0, .2, .1), (0, .3, 0)], .05, .02, "iron", per=5)
    with m.put((.4, 0, 0), turn=(0, 30, 0)):      # everything in here is moved and turned
        m.lathe([(0, 0), (.05, 0), (.06, .1), (0, .1)], "red")
    m.wonky(.006)                                 # nothing made by hand is quite straight

As everywhere: a model faces -Z, stands on y = 0, metres and degrees.

The shapes at a glance:
    wood and roofs   board beam cut log wheel shingles gable
    round things     lathe dome hoop cord bead tube pebble; walls: cobbles pillow
    cloth, baskets   sheet cushion scallops tassel fringe wicker
    painted on       ribbon (lines) spot (dots)
    plants           leaf bloom rosette cluster posy bed leaves_on
    by hand          poly thin
    soft lumps       those of clay.py: ball roll rope slab drum ring ...
`with m.wind(top, reach):` what is made in there moves in the wind; m.wonky() comes last, before the marks.

What the game reads of a model:
    m.seat(at, turn)    m.solid_box(at, size, turn)    m.solid_post(at, wide, high)
    m.marks["radius"] = [.4]        how far it reaches: animals and its neighbours keep off
    m.marks["top"] = [x, y, z]      the middle of a table's top, for Kit.on(); "seller": where one stands behind a stall
    m.marks["floor"] = [1]          one sits on it as on the ground (a blanket, a cushion)
    m.marks["tall"] = [1]           a post, a parasol: she bumps into it and the camera does not
    light, flag, hook, clock, ...   places for what make() in scripts/props.gd adds to that one thing

Looking at it: `gd.sh studio AREA NAME --make=res://scripts/props.gd:sample --with=bench,crate:apples --row --near`, and see
props_check.py (heavy lines, holes, parts that float) and props_list.py (the list in props.gd, the sheet of everything).
"""
import contextlib
import json
import os
import struct
import zlib

import numpy as np

from clay import F, RAW, Model, curve, turned

MODELS = {}  # (make_models.py looks into every file)

# ---- the colours of the game, as in scripts/pal.gd, and some close relatives for props

RED = ("da2c38", "a31f33")
TURF = ("2e7f61", "1f5f48")
LEAF = ("3d8b68", "226f54")
WILLOW = ("87c38f", "549971")
LEMON = ("f4f0bb", "d9c88f")
WHITE = ("fffbe2", "e6dcb4")
WOOD = ("9a6845", "6b432d")
WOOD2 = ("a97a52", "775038")
WOOD3 = ("8b5a3c", "5f3a28")
PALE = ("d3a673", "a67a50")      # freshly sawn: ends of boards
HONEY = ("c08a52", "8f6038")
DARK = ("5a3a2c", "43291f")
COFFEE = ("43291f", "2e1c15")
ROPE = ("dcc48d", "b0925f")
ROCK = ("d2cba6", "a39c7d")
ROCK2 = ("c2b993", "938b6d")
ROCK3 = ("ddd8b8", "b0a98a")
MOSS = ("6fa765", "487d50")
BRASS = ("e9bd55", "b98533")
IRON = ("6d6f73", "4a4a52")
ROSE = ("ee8a8a", "c9606a")
PINK = ("f4b0a4", "d98982")
YELLOW = ("f2c94c", "c99a2e")
DENIM = ("6f93b0", "4a6c88")
PLUM = ("8f5f7e", "623c58")
GINGER = ("ea9550", "c06a3a")
SAND = ("efe3ae", "cdb786")
SOIL = ("6b4a36", "4a3023")
WICKER = ("cf9f62", "a07342")
WICKER2 = ("b98a50", "8a5f36")
STRAW = ("ecc96a", "bd9540")
CRUST = ("d99a4e", "a96a30")


def unit(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v)
    return v / n if n > 1e-12 else v


def smooth(points, per=4, closed=True):
    """A smooth outline through `points` (2D or 3D), for cut() and for bars."""
    p = np.asarray(points, float)
    n = len(p)
    out = []
    for i in range(n if closed else n - 1):
        if closed:
            a, b, c, d = p[(i - 1) % n], p[i], p[(i + 1) % n], p[(i + 2) % n]
        else:
            a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, n - 1)]
        for k in range(per):
            t = k / per
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(p[-1])
    return np.array(out)


def ellipse(rx, ry=None, n=16, at=(0, 0), start=0.0):
    ry = rx if ry is None else ry
    a = np.radians(start) + np.arange(n) / n * 2 * np.pi
    return np.stack([at[0] + rx * np.cos(a), at[1] + ry * np.sin(a)], 1)


def heart(size, at=(0, 0), small=False):
    """The outline of a heart, `size` high, for a hole in a board or a cut-out. `small`: of fewer points, for one of a few centimetres."""
    half = [(0, -.5), (.24, -.27), (.46, -.02), (.52, .2), (.42, .4), (.24, .45), (.08, .37), (0, .24)]
    if small:
        half = [(0, -.5), (.47, .0), (.47, .32), (.22, .45), (0, .24)]
    pts = half + [(-x, y) for x, y in half[1:-1][::-1]]
    return np.array([(at[0] + x * size, at[1] + y * size) for x, y in pts])


def _area(p):
    q = np.roll(p, -1, axis=0)
    return 0.5 * float(np.sum(p[:, 0] * q[:, 1] - q[:, 0] * p[:, 1]))


def _inset(p, by):
    """The outline `p` (anticlockwise) drawn in by `by` metres."""
    before, after = p - np.roll(p, 1, axis=0), np.roll(p, -1, axis=0) - p
    before = before / np.maximum(np.linalg.norm(before, axis=1, keepdims=True), 1e-9)
    after = after / np.maximum(np.linalg.norm(after, axis=1, keepdims=True), 1e-9)
    way = np.stack([-(before[:, 1] + after[:, 1]), before[:, 0] + after[:, 0]], 1) * 0.5
    return p + way * by / np.maximum((way ** 2).sum(axis=1, keepdims=True), 0.35)


def triangles(p, holes=()):
    """Cuts an outline (anticlockwise, with holes) into triangles: [(a, b, c)] of numbers into
    the outline's points followed by those of the holes."""
    points = np.concatenate([p] + [np.asarray(h) for h in holes]) if len(holes) else np.asarray(p)
    ring = list(range(len(p)))
    first = len(p)
    todo = []
    for h in holes:
        todo.append(list(range(first, first + len(h))))
        first += len(h)
    # Each hole is joined to the outline by a slit, those furthest to the right first.
    for hole in sorted(todo, key=lambda h: -max(points[i][0] for i in h)):
        if _area(points[hole]) > 0:
            hole = hole[::-1]
        k = max(range(len(hole)), key=lambda i: points[hole[i]][0])
        hole = hole[k:] + hole[:k]
        at = points[hole[0]]
        best, far = None, 1e9
        for j, i in enumerate(ring):
            d = float(np.linalg.norm(points[i] - at))
            if d < far and not _crosses(points, ring, todo, hole[0], i):
                best, far = j, d
        ring = ring[:best + 1] + hole + [hole[0]] + ring[best:]
    out = []
    guard = 0
    while len(ring) > 3 and guard < 20000:
        done = False
        # The best-shaped ear first: long thin splinters make ugly shading.
        order = []
        for k in range(len(ring)):
            guard += 1
            a, b, c = points[ring[k - 1]], points[ring[k]], points[ring[(k + 1) % len(ring)]]
            turn = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            if turn <= 1e-12:
                continue
            order.append((float(np.sum((c - a) ** 2)), k))
        for _, k in sorted(order):
            ia, ib, ic = ring[k - 1], ring[k], ring[(k + 1) % len(ring)]
            a, b, c = points[ia], points[ib], points[ic]
            inside = False
            for i in ring:
                q = points[i]
                if i in (ia, ib, ic) or any(np.allclose(q, z, atol=1e-9) for z in (a, b, c)):
                    continue
                if _in_triangle(q, a, b, c):
                    inside = True
                    break
            if not inside:
                out.append((ia, ib, ic))
                del ring[k]
                done = True
                break
        if not done:
            break
    if len(ring) == 3:
        out.append(tuple(ring))
    return out


def _in_triangle(p, a, b, c):
    def s(u, v):
        return (v[0] - u[0]) * (p[1] - u[1]) - (v[1] - u[1]) * (p[0] - u[0])
    return s(a, b) >= -1e-12 and s(b, c) >= -1e-12 and s(c, a) >= -1e-12


def _crosses(points, ring, holes, i, j):
    a, b = points[i], points[j]
    edges = [(ring[k - 1], ring[k]) for k in range(len(ring))]
    for h in holes:
        edges += [(h[k - 1], h[k]) for k in range(len(h))]

    def side(u, v, w):
        return (v[0] - u[0]) * (w[1] - u[1]) - (v[1] - u[1]) * (w[0] - u[0])
    for e, f in edges:
        if i in (e, f) or j in (e, f):
            continue
        c, d = points[e], points[f]
        if side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0:
            return True
    return False


class Prop(Model):
    """A thing of the props kit. The file is called prop_NAME; versions are NAME_VERSION."""

    def __init__(self, name, paints, cell=.012, tris=600, seed=None):
        if len(paints) > 8:
            raise ValueError("%s: eight paints at most" % name)
        super().__init__("prop_" + name, cell=cell, tris=tris, paints=paints)
        self.rng = np.random.default_rng(zlib.crc32(name.encode()) if seed is None else seed)
        self._frame = (np.eye(3), np.zeros(3), 1.0)
        self._wonk = None
        self.done = {}
        self.loose = {}      # number in `extra` -> how much each of its points moves in the wind

    # ---- moving about what comes next

    @contextlib.contextmanager
    def put(self, at=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
        """Everything made inside `with m.put(...)` is resized, turned and moved there."""
        was = self._frame
        r, t, s = was
        self._frame = (r @ turned(turn).astype(float), t + s * (r @ np.asarray(at, float)), s * scale)
        try:
            yield self
        finally:
            self._frame = was

    def grown(self, much=1.0, turn=0.0):
        """Everything made after this is that much bigger (and turned round y): its numbers stay as they were first drawn."""
        r, t, s = self._frame
        self._frame = (r @ turned((0, turn, 0)).astype(float), t, s * much)
        return self

    def _place(self, p):
        r, t, s = self._frame
        return np.asarray(p, float) * s @ r.T + t

    def _move(self, since):
        r, t, s = self._frame
        for e in self.extra[since:]:
            e[0] = (e[0].astype(float) * s @ r.T + t).astype(F)
            e[1] = (e[1].astype(float) @ r.T).astype(F)

    def _lump(self, how, far, low, high, paint, bone, melt):
        r, t, s = self._frame
        if s != 1.0 or np.any(t) or not np.array_equal(r, np.eye(3)):
            inner, r32, t32 = far, r.astype(F), t.astype(F)

            def far(p):
                return inner((p - t32) @ r32 / s) * s
            corners = np.array([[(low, high)[i][0], (low, high)[j][1], (low, high)[k][2]] for i in (0, 1) for j in (0, 1) for k in (0, 1)], float)
            corners = self._place(corners)
            low, high, melt = corners.min(axis=0), corners.max(axis=0), melt * s
        return super()._lump(how, far, low, high, paint, bone, melt)

    def bead(self, *a, **k):
        n = len(self.extra)
        super().bead(*a, **k)
        self._move(n)

    def tube(self, *a, **k):
        n = len(self.extra)
        super().tube(*a, **k)
        self._move(n)

    def fin(self, *a, **k):
        n = len(self.extra)
        super().fin(*a, **k)
        self._move(n)

    # ---- what the game must know about it

    def mark(self, name, at):
        self.marks[name] = [float(v) for v in self._place(at)]

    def _next(self, kind):
        self.done[kind] = self.done.get(kind, -1) + 1
        return "%s%d" % (kind, self.done[kind])

    def _yaw(self):
        r = self._frame[0]
        return float(np.degrees(np.arctan2(r[0, 2], r[2, 2])))

    def seat(self, at, turn=0.0):
        """Somebody can sit at `at` (a place on the seat, under the middle of her), looking along -Z turned by `turn`."""
        self.marks[self._next("seat")] = [float(v) for v in self._place(at)] + [self._yaw() + turn]

    def solid_box(self, at, size, turn=0.0):
        """She bumps into a box here: `at` its middle, `size` its width, height and depth."""
        self.marks[self._next("box")] = [float(v) for v in self._place(at)] + [float(v) * self._frame[2] for v in size] + [self._yaw() + turn]

    def solid_post(self, at, wide, high):
        """...or into a round post that stands on `at`, `wide` metres from its middle to its side."""
        s = self._frame[2]
        self.marks[self._next("post")] = [float(v) for v in self._place(at)] + [wide * s, high * s]

    # ---- the one thing all exact shapes are made of

    def poly(self, points, faces, paint, crease=42.0, closed=False, away=None):
        """Flat pieces with three or more corners, given as numbers into `points`, going round
        anticlockwise seen from outside (closed=True finds out by itself which side that is, and
        away=(x, y, z) turns each so that it looks away from that place).
        `paint` is a name, or a list with one for each piece. Where two pieces meet at less than
        `crease` degrees the light goes over the edge softly."""
        p = np.asarray(points, float)
        faces = [tuple(f) for f in faces]
        paints = [paint] * len(faces) if isinstance(paint, str) else list(paint)
        for name in set(paints):
            if name not in self.paints:
                raise ValueError("%s: no paint called %s" % (self.name, name))
        keys = {}
        weld = [keys.setdefault(tuple(v), len(keys)) for v in (np.round(p, 5) + 0.0).tolist()]
        area = np.zeros((len(faces), 3))
        for k, f in enumerate(faces):
            q = p[list(f)]
            d = q - q[0]
            area[k] = np.cross(d[1:-1], d[2:]).sum(axis=0) * 0.5
        if closed:
            volume = sum(float(p[f[0]] @ area[k]) for k, f in enumerate(faces))
            if volume < 0:
                faces = [f[::-1] for f in faces]
                area = -area
        if away is not None:
            for k, f in enumerate(faces):
                if (p[list(f)].mean(axis=0) - np.asarray(away, float)) @ area[k] < 0:
                    faces[k], area[k] = f[::-1], -area[k]
        size = np.linalg.norm(area, axis=1)
        flat = area / np.maximum(size, 1e-15)[:, None]
        near = [[] for _ in keys]
        for k, f in enumerate(faces):
            for i in f:
                near[weld[i]].append(k)
        limit = np.cos(np.radians(crease))
        made = {}
        for k, f in enumerate(faces):
            if size[k] < 1e-12:
                continue
            out_p, out_n, out_c, seen = made.setdefault(paints[k], ([], [], [], {}))
            corner = []
            for i in f:
                around = near[weld[i]]
                good = [g for g in around if flat[g] @ flat[k] > limit]
                n = unit(area[good].sum(axis=0))
                key = (weld[i], round(float(n[0]), 2), round(float(n[1]), 2), round(float(n[2]), 2))
                if key not in seen:
                    seen[key] = len(out_p)
                    out_p.append(p[i])
                    out_n.append(n)
                corner.append(seen[key])
            if len(f) == 4:
                a, b, c, d = (p[i] for i in f)
                if np.sum((a - c) ** 2) <= np.sum((b - d) ** 2):
                    pieces = [(0, 1, 2), (0, 2, 3)]
                else:
                    pieces = [(0, 1, 3), (1, 2, 3)]
            else:
                pieces = [(0, j, j + 1) for j in range(1, len(f) - 1)]
            for x, y, z in pieces:
                if corner[x] != corner[y] and corner[y] != corner[z] and corner[x] != corner[z]:
                    out_c.append((corner[x], corner[y], corner[z]))
        since = len(self.extra)
        for name, (op, on, oc, _) in made.items():
            if oc:
                self.extra.append([np.array(op, F), np.array(on, F), np.array(oc, np.int32), name, None])
        self._move(since)

    def thin(self, points, faces, paint, up=(0, 1, 0), apart=.002, crease=70.0):
        """Something thin, seen from both its sides (a fern, a paper): as poly(), but any way round. `up` tells which side is the upper one."""
        p, up = np.asarray(points, float), unit(np.asarray(up, float))
        good = []
        for f in faces:
            q = p[list(f)]
            good.append(tuple(f) if np.cross(q[1] - q[0], q[2] - q[0]) @ up >= 0 else tuple(f)[::-1])
        self.poly(p, good, paint, crease)
        self.poly(p - up * apart, [f[::-1] for f in good], paint, crease)

    # ---- wood and iron

    def beam(self, line, wide, thick, paint, across=None, edge=.007, end=None, per=0, seg=1, wob=0.0, grain=0, ink=None, crease=50.0, plain=False):
        """A board or a bar along `line` (two places or more; `per` steps between two make it a smooth
        curve, `seg` cuts a straight one into pieces). `wide` is measured along `across`, `thick` at right
        angles to it; both can be lists, one for each place. `edge`: how much is planed off its edges.
        `end` paints its sawn ends, `grain` draws so many strokes of the paint `ink` on its upper side. plain=True
        leaves the edges of the ends sharp, which takes half the triangles."""
        line = np.asarray(line, float)
        n = len(line)
        w = np.broadcast_to(np.asarray(wide, float), n)
        h = np.broadcast_to(np.asarray(thick, float), n)
        if per:
            all_of_it = curve(np.column_stack([line, w, h]), per).astype(float)
            line, w, h = all_of_it[:, :3], all_of_it[:, 3], all_of_it[:, 4]
        elif seg > 1 and n == 2:
            t = np.linspace(0, 1, seg + 1)
            line = line[0] + (line[1] - line[0]) * t[:, None]
            w, h = np.interp(t, [0, 1], w), np.interp(t, [0, 1], h)
        n = len(line)
        way = np.gradient(line, axis=0)
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-12)
        if across is None:
            across = np.cross((0, 1, 0), way[0]) if abs(way[0][1]) < .8 else np.array((1.0, 0, 0))
        side = np.broadcast_to(np.asarray(across, float), (n, 3)).copy()
        side -= way * np.sum(side * way, axis=1, keepdims=True)
        side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-12)
        up = np.cross(way, side)
        if up[n // 2][1] < -1e-6 or (abs(up[n // 2][1]) <= 1e-6 and up[n // 2][2] > 0):
            up = -up
        if wob:
            line = line + side * self.rng.uniform(-wob, wob, (n, 1)) + up * self.rng.uniform(-wob, wob, (n, 1)) * .5
            w = w * (1 + self.rng.uniform(-1, 1, n) * wob * 4)
        edge = min(edge, float(min(w.min(), h.min())) * .45)

        def ring(c, s, u, ww, hh, e):
            x, y = ww * .5, hh * .5
            if e <= 0:
                q = [(x, y), (x, -y), (-x, -y), (-x, y)]
            else:
                q = [(x - e, y), (x, y - e), (x, -y + e), (x - e, -y), (-x + e, -y), (-x, -y + e), (-x, y - e), (-x + e, y)]
            return [c + s * a + u * b for a, b in q]
        rows = []
        for i in range(n):
            c = line[i]
            if i == 0 and edge > 0 and not plain:
                rows.append(ring(c, side[0], up[0], w[0] - 2 * edge, h[0] - 2 * edge, edge * .4))
                c = c + way[0] * edge
            if i == n - 1 and edge > 0 and not plain:
                rows.append(ring(c - way[-1] * edge, side[-1], up[-1], w[-1], h[-1], edge))
                rows.append(ring(c, side[-1], up[-1], w[-1] - 2 * edge, h[-1] - 2 * edge, edge * .4))
            else:
                rows.append(ring(c, side[i], up[i], w[i], h[i], edge))
        k = len(rows[0])
        points = [q for row in rows for q in row]
        pieces, paints = [], []
        for j in range(len(rows) - 1):
            for i in range(k):
                a, b = j * k + i, j * k + (i + 1) % k
                pieces.append((a, b, b + k, a + k))
                paints.append(paint)
        pieces += [tuple(range(k))[::-1], tuple((len(rows) - 1) * k + i for i in range(k))]
        paints += [end or paint] * 2
        self.poly(points, pieces, paints, crease, closed=True)
        for _ in range(grain):
            self._stroke(line, side, up, w, h, edge, ink)

    def _stroke(self, line, side, up, w, h, edge, ink):
        """One stroke of the grain on the upper side of a board."""
        long = self.rng.uniform(.18, .42)
        a = self.rng.uniform(.04, .96 - long)
        v = self.rng.uniform(-.36, .36)
        t = np.linspace(0, 1, len(line))
        fat = float(min(.0045, w.min() * .05)) * self.rng.uniform(.8, 1.3)

        def at(s, off):
            c = np.array([np.interp(s, t, line[:, i]) for i in range(3)])
            sd = np.array([np.interp(s, t, side[:, i]) for i in range(3)])
            u = np.array([np.interp(s, t, up[:, i]) for i in range(3)])
            return c + sd * (v * (np.interp(s, t, w) - 2 * edge) + off) + u * (np.interp(s, t, h) * .5 + .0012)
        drift = self.rng.uniform(-.006, .006)
        q = [at(a, drift), at(a + long * .4, fat), at(a + long, drift), at(a + long * .45, -fat)]
        n = np.cross(q[1] - q[0], q[2] - q[0])
        u = up[len(up) // 2]
        self.poly(q, [(0, 1, 2, 3) if n @ u > 0 else (3, 2, 1, 0)], ink)

    def board(self, at, size, paint, turn=(0, 0, 0), **more):
        """A board with its middle at `at`, `size` = its measures along x, y and z. More words as for beam()."""
        thin, wide, long = np.argsort(np.asarray(size, float), kind="stable")
        ways = np.eye(3)
        with self.put(at, turn):
            reach = ways[long] * size[long] * .5
            self.beam([-reach, reach], size[wide], size[thin], paint, across=ways[wide], **more)

    def cut(self, outline, thick, paint, at=(0, 0, 0), turn=(0, 0, 0), edge=.006, holes=(), rim=None, crease=38.0, back=True):
        """A board sawn along `outline` (places x, y going round) with `holes`; it lies in the XY plane with its middle at `at`.
        `rim` paints the sawn edge. back=False: nobody sees its other side; back="flat": that side is there, but without a planed edge."""
        rings = [np.asarray(outline, float)] + [np.asarray(h, float) for h in holes]
        rings = [r if (_area(r) > 0) == (i == 0) else r[::-1] for i, r in enumerate(rings)]
        h = thick * .5
        edge = min(edge, h * .9)
        inner = [_inset(r, edge) for r in rings]
        count = sum(len(r) for r in rings)
        flat, full = np.concatenate(inner), np.concatenate(rings)
        points = np.concatenate([np.column_stack([flat, np.full(count, h)]), np.column_stack([full, np.full(count, h - edge)]),
                                 np.column_stack([full, np.full(count, (edge - h) if back != "flat" else -h)]), np.column_stack([flat, np.full(count, -h)])])
        faces, paints = [], []
        caps = triangles(inner[0], inner[1:])
        for a, b, c in caps:
            faces.append((a, b, c))
            paints.append(paint)
            if back:
                k = 3 * count if back != "flat" else 2 * count
                faces.append((c + k, b + k, a + k))
                paints.append(paint)
        first = 0
        for r in rings:
            for i in range(len(r)):
                a, b = first + i, first + (i + 1) % len(r)
                for level in range(3 if back is True else 2):
                    faces.append((a + (level + 1) * count, b + (level + 1) * count, b + level * count, a + level * count))
                    paints.append((rim or paint) if level == 1 else paint)
            first += len(r)
        with self.put(at, turn):
            self.poly(points, faces, paints, crease)

    # ---- turned things

    def lathe(self, profile, paint=None, at=(0, 0, 0), turn=(0, 0, 0), sides=16, folds=0, deep=0.0, phase=0.0, crease=40.0, arc=None,
              inside=None, spin=0.0, closed=True, flat=1.0, ribs=False, calm=0.0, inner=False):
        """Something turned round its y axis. `profile`: (radius, height) from one end to the other; a third
        value paints the band that begins there. `paint` can also be a function (band, side) -> name. With `folds`
        its side goes in and out so many times, by the part `deep` of its radius (one number, or one for each ring).
        arc=(from, to) in degrees makes only that part of it (a cake with a slice gone), and `inside`
        paints the cut: a name, or one for each band. `flat` squeezes it along z. ribs=True makes round ribs with
        narrow valleys (a pumpkin) of the folds; `calm` (0 to 1) lets the light fall on them as if they were not there.
        closed=False: it is open somewhere (a disc is seen from above if it is given from its rim to its middle);
        inner=True: one looks at it from inside (the wall inside a barrel)."""
        rows, bands, now = [], [], paint if isinstance(paint, str) else None
        for ring in profile:
            if len(ring) > 2:
                now = ring[2]
            rows.append((float(ring[0]), float(ring[1])))
            bands.append(now)
        deeps = np.broadcast_to(np.asarray(deep, float), len(rows))
        whole = arc is None
        a0, a1 = (0.0, 360.0) if whole else arc
        many = sides if whole else sides + 1
        angles = np.radians(spin + a0 + (a1 - a0) * np.arange(many) / sides)
        points, index = [], []
        for (r, y), d in zip(rows, deeps):
            if r < 1e-6:
                index.append([len(points)] * many)
                points.append((0.0, y, 0.0))
            else:
                index.append(list(range(len(points), len(points) + many)))
                if ribs and folds:
                    rr = r * (1 - 2 * d + 2 * d * np.abs(np.sin((folds * angles + phase) / 2)) ** .55)
                else:
                    rr = r * (1 + d * np.cos(folds * angles + phase)) if folds else np.full(many, r)
                points += [(np.sin(a) * q, y, np.cos(a) * q * flat) for a, q in zip(angles, rr)]
        faces, paints = [], []
        for j in range(len(rows) - 1):
            for i in range(sides):
                k = (i + 1) % many
                f = [index[j][i], index[j][k], index[j + 1][k], index[j + 1][i]]
                f = [v for q, v in enumerate(f) if v != f[q - 1]]
                if len(f) < 3:
                    continue
                faces.append(tuple(f))
                paints.append(paint(j, i) if callable(paint) else bands[j])
        with self.put(at, turn):
            if whole:
                since = len(self.extra)
                if not closed:
                    room = sum((b[1] - a[1]) * (a[0] ** 2 + a[0] * b[0] + b[0] ** 2) for a, b in zip(rows, rows[1:]))
                    if (room < -1e-12) != inner and abs(room) > 1e-12:
                        faces = [f[::-1] for f in faces]
                self.poly(points, faces, paints, crease, closed=closed)
                if calm:
                    self._calm(since, rows, flat, calm)
                return
            # (which way it faces: from the first band that has any height)
            self.poly(points, self._outward(points, faces), paints, crease)
            if inside is None:
                return
            for end in (0, 1):
                a = angles[0 if end == 0 else -1]
                way = np.array([np.sin(a), 0, np.cos(a) * flat])
                for j in range(len(rows) - 1):
                    if abs(rows[j][1] - rows[j + 1][1]) < 1e-6:
                        continue
                    q = [(0, rows[j][1], 0), way * rows[j][0] + (0, rows[j][1], 0), way * rows[j + 1][0] + (0, rows[j + 1][1], 0), (0, rows[j + 1][1], 0)]
                    q = [np.asarray(v, float) for v in q]
                    if rows[j][0] < 1e-6:
                        q = q[:1] + q[2:]
                    elif rows[j + 1][0] < 1e-6:
                        q = q[:3]
                    look = np.cross(way, (0, 1, 0)) * (1 if end == 0 else -1)
                    n = np.cross(q[1] - q[0], q[2] - q[0])
                    f = tuple(range(len(q)))
                    self.poly(q, [f if n @ look > 0 else f[::-1]], inside if isinstance(inside, str) else inside[j])

    def _calm(self, since, rows, flat, much):
        """The light on a folded thing as if it had no folds: for what was made since `since`."""
        r, t, s = self._frame
        line = np.array(rows)
        d = np.gradient(line, axis=0)
        out = np.stack([d[:, 1], -d[:, 0]], 1)
        if np.sum(out[:, 0] * line[:, 0]) < 0:
            out = -out
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
        for e in self.extra[since:]:
            p = (e[0].astype(float) - t) @ r / s
            a = np.arctan2(p[:, 0], p[:, 2] / flat)
            q = np.hypot(p[:, 0], p[:, 2] / flat)
            k = np.argmin((p[:, 1:2] - line[None, :, 1]) ** 2 + (.5 * (q[:, None] - line[None, :, 0])) ** 2, axis=1)
            n = np.stack([np.sin(a) * out[k, 0], out[k, 1], np.cos(a) * out[k, 0]], 1) @ r.T
            n = e[1] * (1 - much) + n * much
            e[1] = (n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)).astype(F)

    @staticmethod
    def _outward(points, faces):
        p = np.asarray(points, float)
        middle = p.mean(axis=0) * (0, 1, 0)
        total = 0.0
        for f in faces:
            q = p[list(f)]
            n = np.cross(q[1] - q[0], q[2] - q[0])
            total += float(n @ (q.mean(axis=0) - middle))
        return faces if total >= 0 else [f[::-1] for f in faces]

    def dome(self, at, wide, high, paint, sides=8, rows=2, turn=(0, 0, 0)):
        """Half a ball lying on `at`: a nail, a button, the top of an apple."""
        profile = [(wide * np.cos(a), high * np.sin(a)) for a in np.linspace(0, np.pi / 2, rows + 1)]
        profile[-1] = (0, high)
        with self.put(at, turn):
            points, faces = [], []
            for r, y in profile[:-1]:
                points += [(np.sin(a) * r, y, np.cos(a) * r) for a in np.arange(sides) / sides * 2 * np.pi]
            for j in range(rows - 1):
                for i in range(sides):
                    a, b = j * sides + i, j * sides + (i + 1) % sides
                    faces.append((a, b, b + sides, a + sides))
            points.append((0, high, 0))
            last = (rows - 1) * sides
            faces += [(last + i, last + (i + 1) % sides, len(points) - 1) for i in range(sides)]
            self.poly(points, faces, paint, 80)

    def hoop(self, at, wide, thick, paint, turn=(0, 0, 0), sides=20, round_=6, flat=1.0):
        """A ring lying flat round y, `wide` to the middle of its rope. `flat` stretches its section along y."""
        points, faces = [], []
        for i in range(sides):
            a = i / sides * 2 * np.pi
            out = np.array([np.sin(a), 0, np.cos(a)])
            for j in range(round_):
                b = j / round_ * 2 * np.pi
                points.append(out * (wide + np.cos(b) * thick) + np.array([0, np.sin(b) * thick * flat, 0]))
        for i in range(sides):
            for j in range(round_):
                a, b = i * round_ + j, i * round_ + (j + 1) % round_
                c = (i + 1) % sides * round_
                faces.append((a, a - i * round_ + c, b - i * round_ + c, b))
        with self.put(at, turn):
            self.poly(points, faces, paint, 75, closed=True)

    def cord(self, points, thick, paint, twist=None, sides=6, per=4, ends=True):
        """A rope along a smooth curve. With `twist`, another paint, it is seen to be twisted of strands."""
        n = len(points)
        line = curve(np.column_stack([np.asarray(points, float), np.broadcast_to(np.asarray(thick, float), n)]), per).astype(float) if per > 1 \
            else np.column_stack([np.asarray(points, float), np.broadcast_to(np.asarray(thick, float), n)])
        at, r = line[:, :3], line[:, 3]
        way = np.gradient(at, axis=0)
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-12)
        side = np.cross(way[0], (0, 0, 1) if abs(way[0][2]) < 0.8 else (1, 0, 0))
        out = []
        for i in range(len(at)):
            side = unit(side - way[i] * (side @ way[i]))
            other = np.cross(way[i], side)
            for k in range(sides):
                a = k / sides * 2 * np.pi
                out.append(at[i] + (np.cos(a) * side + np.sin(a) * other) * r[i])
        faces, paints = [], []
        for j in range(len(at) - 1):
            for i in range(sides):
                a, b = j * sides + i, j * sides + (i + 1) % sides
                faces.append((a, b, b + sides, a + sides))
                paints.append(twist if twist and (i + j) % 3 == 0 else paint)
        if ends:
            faces += [tuple(range(sides))[::-1], tuple((len(at) - 1) * sides + i for i in range(sides))]
            paints += [paint, paint]
        self.poly(out, faces, paints, 75, closed=ends)

    def log(self, a, b, wide, bark, bark2, end, ring=None, thin=None, sides=12, seg=4, rough=.05, flat=None, top=None, moss=None):
        """A piece of a trunk from `a` to `b`, `wide` metres thick from its middle (`thin` at b), with streaks of `bark2` in its
        bark and rings on its sawn ends. `flat`: a part of its radius (0.4): everything above that is split off, and `top` paints what
        shows. `moss` paints some of its upper side."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        thin = wide if thin is None else thin
        way = unit(b - a)
        side = unit(np.cross((0, 1, 0), way)) if abs(way[1]) < .8 else np.array((1.0, 0, 0))
        up = np.cross(way, side)
        if up[1] < 0:
            up, side = -up, -side
        rng = self.rng
        ang = np.arange(sides) / sides * 2 * np.pi
        if flat is not None:
            # The angles from one edge of the flat side round under it to the other.
            edge = np.arcsin(flat)
            ang = np.linspace(edge, -np.pi - edge, sides)
        lumps = 1 + rng.uniform(-rough, rough, sides)
        rows, centres = [], []
        for j in range(seg + 1):
            t = j / seg
            c = a + (b - a) * t + (side * rng.uniform(-1, 1) + up * rng.uniform(-1, 1)) * wide * rough * .5
            r = (wide + (thin - wide) * t) * (1 + rng.uniform(-rough, rough) * .5)
            rr = r * lumps * (1 + rng.uniform(-rough, rough, sides) * .5)
            if flat is not None:
                rr[0] = rr[-1] = r
            rows.append([c + (side * np.cos(q) + up * np.sin(q)) * w for q, w in zip(ang, rr)])
            centres.append(c)
        points = [p for row in rows for p in row]
        faces, paints = [], []
        many = sides if flat is None else sides - 1
        streaks = []
        for j in range(seg):
            for i in range(many):
                k = (i + 1) % sides
                faces.append((j * sides + i, j * sides + k, (j + 1) * sides + k, (j + 1) * sides + i))
                high = np.sin((ang[i] + ang[k]) / 2) if k > i else np.sin(ang[i])
                mossy = moss and high > .35 and rng.random() < .75
                paints.append(moss if mossy else bark)
                if bark2 != bark and not mossy and rng.random() < .55:
                    # A crack in the bark, pointed at both its ends.
                    t0, t1 = rng.uniform(.03, .22), rng.uniform(.74, .97)
                    u, w = rng.uniform(.34, .66), rng.uniform(.13, .26)
                    four = [rows[j][i], rows[j][k], rows[j + 1][k], rows[j + 1][i]]
                    lift = unit(sum(four) / 4 - (centres[j] + centres[j + 1]) / 2) * wide * .022
                    crack = []
                    for t, q in ((t0, u), (t0 + (t1 - t0) * .28, u - w), (t0 + (t1 - t0) * .70, u - w * .75), (t1, u + .04), (t0 + (t1 - t0) * .62, u + w), (t0 + (t1 - t0) * .22, u + w * .8)):
                        crack.append((four[0] * (1 - q) + four[1] * q) * (1 - t) + (four[3] * (1 - q) + four[2] * q) * t + lift)
                    streaks.append((crack, lift))
            if flat is not None:
                faces.append(((j + 1) * sides, (j + 1) * sides + sides - 1, j * sides + sides - 1, j * sides))
                paints.append(top or end)
        # The sawn ends: the bark's edge, then the wood with a ring.
        for e, row, c, n in ((0, rows[0], centres[0], -way), (1, rows[-1], centres[-1], way)):
            row = np.array(row)
            hub = c if flat is None else (row[0] + row[-1]) / 2
            bands = [(.90, end), (.62, ring or end), (.52, end)] if ring else [(.90, end)]
            base = len(points)
            prev = [e * seg * sides + i for i in range(sides)]
            paint = bark
            for k, (part, nxt) in enumerate(bands):
                points += [hub + (p - hub) * part + n * wide * .012 for p in row]
                now = [base + k * sides + i for i in range(sides)]
                for i in range(many):
                    q = (i + 1) % sides
                    faces.append((prev[i], prev[q], now[q], now[i]))
                    paints.append(paint)
                prev, paint = now, nxt
            points.append(hub + n * wide * .012)
            for i in range(many):
                faces.append((prev[i], prev[(i + 1) % sides], len(points) - 1))
                paints.append(paint)
            if flat is not None:
                # (a thin face that closes the split side at the rim)
                faces.append((e * seg * sides, base, base + sides - 1, e * seg * sides + sides - 1))
                paints.append(top or end)
        # Which way round they go: out from the middle line.
        p = np.asarray(points)
        mid = p.mean(axis=0)
        good = []
        for f in faces:
            q = p[list(f)]
            n = np.cross(q[1] - q[0], q[2] - q[0])
            t = np.clip((q.mean(axis=0) - a) @ way, 0, np.linalg.norm(b - a))
            core = a + way * t - (up * wide * .3 if flat is not None else 0)
            out = q.mean(axis=0) - core
            if abs(unit(n) @ way) > .7:
                out = q.mean(axis=0) - (a + b) / 2
                good.append(f if (n @ way) * (out @ way) > 0 else f[::-1])
            else:
                good.append(f if n @ out > 0 else f[::-1])
        self.poly(points, good, paints, 50)
        for crack, out in streaks:
            n = np.cross(crack[1] - crack[0], crack[2] - crack[0])
            self.poly(crack, [tuple(range(6)) if n @ out > 0 else tuple(range(5, -1, -1))], bark2, 80)

    # ---- painted marks and soft things

    def ribbon(self, points, wide, paint, up=(0, 1, 0), pointed=True, lift=.0014, per=0):
        """A painted line on a surface that faces `up`: an eye that is shut, a whisker, a seam, writing on a paper."""
        p = np.asarray(points, float)
        if per:
            p = curve(p, per).astype(float)
        up = unit(up)
        n = len(p)
        w = np.broadcast_to(np.asarray(wide, float), n).copy() * .5
        way = np.gradient(p, axis=0)
        side = np.cross(up, way)
        side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
        p = p + up * lift
        if pointed and n > 2:
            pts = [p[0]] + [q for i in range(1, n - 1) for q in (p[i] + side[i] * w[i], p[i] - side[i] * w[i])] + [p[-1]]
            faces = [(0, 2, 1)] + [(1 + 2 * i, 2 + 2 * i, 4 + 2 * i, 3 + 2 * i) for i in range(n - 3)] + [(len(pts) - 3, len(pts) - 2, len(pts) - 1)]
        else:
            pts = [q for i in range(n) for q in (p[i] + side[i] * w[i], p[i] - side[i] * w[i])]
            faces = [(2 * i, 1 + 2 * i, 3 + 2 * i, 2 + 2 * i) for i in range(n - 1)]
        pts = np.array(pts)
        f = faces[len(faces) // 2]
        if np.cross(pts[f[1]] - pts[f[0]], pts[f[2]] - pts[f[0]]) @ up < 0:
            faces = [g[::-1] for g in faces]
        self.poly(pts, faces, paint)

    def spot(self, at, wide, high, paint, up=(0, 1, 0), along=(1, 0, 0), sides=8, lift=.0014):
        """A painted dot on a surface that faces `up`; `wide` along `along`."""
        up = unit(up)
        a = np.asarray(along, float)
        a = unit(a - up * (a @ up))
        b = np.cross(up, a)
        c = np.asarray(at, float) + up * lift
        q = [c + a * np.cos(t) * wide * .5 + b * np.sin(t) * high * .5 for t in np.arange(sides) / sides * 2 * np.pi]
        self.poly(q, [tuple(range(sides))], paint)

    def cushion(self, size, high, paint, border=None, button=None, at=(0, 0, 0), turn=(0, 0, 0), many=6, under=True):
        """A square cushion (`size` = its width along x and z) lying on `at`, with drawn-out corners."""
        w, d = (size, size) if np.isscalar(size) else size

        def half(sign):
            def fn(u, v):
                a, b = 2 * u - 1, 2 * v - 1
                edge = (1 - abs(a) ** 2.6) * (1 - abs(b) ** 2.6)
                x = a * w * .5 * (1 - .10 * (1 - b * b) * abs(a) ** 3)
                z = b * d * .5 * (1 - .10 * (1 - a * a) * abs(b) ** 3)
                h = max(edge, 0) ** .5
                if button and sign > 0:
                    h *= 1 - .38 * np.exp(-(a * a + b * b) * 14)
                return (x, high * .5 + sign * high * .5 * h, z)
            return fn

        def skin(i, j):
            rim = i in (0, many - 1) or j in (0, many - 1)
            return border if border and rim else paint
        with self.put(at, turn):
            points, faces, paints = [], [], []
            for sign in (1, -1) if under else (1,):
                fn = half(sign)
                base = len(points)
                for i in range(many + 1):
                    for j in range(many + 1):
                        points.append(fn(i / many, j / many))
                for i in range(many):
                    for j in range(many):
                        a = base + i * (many + 1) + j
                        f = (a, a + 1, a + many + 2, a + many + 1)
                        faces.append(f if sign > 0 else f[::-1])
                        paints.append(skin(i, j))
            self.poly(points, faces, paints, 50)
            if button:
                self.dome((0, high * .80, 0), size * .035 if np.isscalar(size) else w * .035, high * .05, button, sides=8, rows=1)

    def tassel(self, at, way, long, paint, sides=5):
        """A tassel that hangs from `at` along `way`: a knot and a skirt of threads."""
        way = unit(way)
        self.lathe([(0, 0), (.17 * long, .10 * long), (.12 * long, .28 * long), (.27 * long, long), (0, .92 * long)], paint, at=at,
                   turn=(np.degrees(np.arccos(way[1])), np.degrees(np.arctan2(way[0], way[2])), 0), sides=sides, crease=50)

    def fringe(self, line, drop, paint, gap=.045, wide=.024, up=None, jitter=.25):
        """Tassels along a line, each going along `drop`. They are seen from both sides, or only from `up`."""
        p = np.asarray(line, float)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        many = max(int(round(s[-1] / gap)), 1)
        drop = np.asarray(drop, float)
        points, faces = [], []
        for i in range(many):
            t = (i + .5) / many * s[-1]
            c = np.array([np.interp(t, s, p[:, k]) for k in range(3)])
            along = unit(np.array([np.interp(t + .01, s, p[:, k]) - np.interp(t - .01, s, p[:, k]) for k in range(3)])) * wide * .5
            d = drop * self.rng.uniform(1 - jitter, 1 + jitter) + along * self.rng.uniform(-.5, .5)
            k = len(points)
            points += [c - along * .4, c + along * .4, c + d + along, c + d - along]
            f = (k, k + 1, k + 2, k + 3)
            if up is None:
                faces += [f, f[::-1]]
            else:
                faces.append(f if np.cross(along, d) @ np.asarray(up, float) > 0 else f[::-1])
        self.poly(points, faces, paint, 20)

    def scallops(self, a, b, drop, many, paints, trim=None, out=(0, 0, 0), part=.45, fine=4, top=.0015):
        """The hem of an awning: `many` round tongues that hang from the line a-b down along `drop` (a way and a length), seen
        from both sides. `paints`: their colours by turns; `trim` paints their edge; `out` leans them outward at the bottom (and
        tells which side is outside). a-b is the very edge of the cloth above: the hem reaches `top` over it, so that nothing shines through between them."""
        a, b, drop, out = (np.asarray(v, float) for v in (a, b, drop, out))
        points, faces, names = [], [], []
        n = unit(np.cross(b - a, drop))
        turned_ = n @ out < 0
        if turned_:
            a, b, n = b, a, -n
        for i in range(many):
            p0, p1 = a + (b - a) * (i / many), a + (b - a) * ((i + 1) / many)
            base = len(points)
            rows = 3 if trim else 2
            for k in range(fine + 1):
                t = (1 - np.cos(k / fine * np.pi)) / 2     # (closer together where it bends)
                q = p0 + (p1 - p0) * t
                deep = (1 - part) + part * np.sqrt(max(1 - (2 * t - 1) ** 2, 0))
                levels = [-top / max(np.linalg.norm(drop), 1e-6), deep - .22 * (.5 + .5 * deep), deep] if trim else [-top / max(np.linalg.norm(drop), 1e-6), deep]
                points += [q + drop * v + out * max(v, 0) for v in levels]
            for k in range(fine):
                for r in range(rows - 1):
                    f = (base + k * rows + r, base + (k + 1) * rows + r, base + (k + 1) * rows + r + 1, base + k * rows + r + 1)
                    faces.append(f)
                    names.append(trim if trim and r == rows - 2 else paints[(many - 1 - i if turned_ else i) % len(paints)])
        count = len(points)
        # (its inner side begins a little lower, under the cloth)
        points += [p - n * .0025 + (unit(drop) * (top + .004) if i % rows == 0 else 0) for i, p in enumerate(points)]
        faces += [tuple(v + count for v in f[::-1]) for f in faces]
        names += names
        self.poly(points, faces, names, 50)

    @contextlib.contextmanager
    def wind(self, top, reach, much=1.0):
        """What is made in here moves in the wind: not at all at the height `top`, `much` (0 to 1) of the way where it is `reach` below
        that (a cloth that hangs), or above it if `reach` is negative (a flower that stands)."""
        n = len(self.extra)
        yield self
        for i in range(n, len(self.extra)):
            self.loose[i] = np.clip((top - self.extra[i][0][:, 1]) / reach, 0, 1) * much

    # ---- cloth, wicker, stones, shingles

    def sheet(self, fn, nu, nv, paint, thick=.005, under=None, crease=62.0, rim=True, away=None):
        """Cloth: fn(u, v) -> place, u and v from 0 to 1, in nu x nv pieces. `paint` is a name or a function
        (i, j) -> name; `under` the same for its other side (as above if not given; False: it has none, nor
        has it where the function says None). away=(x, y, z), for cloth with one side: that side looks away from there."""
        p = np.array([[fn(i / nu, j / nv) for j in range(nv + 1)] for i in range(nu + 1)], float)
        du, dv = np.gradient(p, axis=0), np.gradient(p, axis=1)
        n = np.cross(du, dv)
        n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-12)
        low = p - n * thick
        points = np.concatenate([p.reshape(-1, 3), low.reshape(-1, 3)])
        k = (nu + 1) * (nv + 1)
        top = paint if callable(paint) else (lambda i, j: paint)
        below = top if under is None else (under if callable(under) else (lambda i, j: under))
        faces, paints = [], []

        def at(i, j):
            return i * (nv + 1) + j
        for i in range(nu):
            for j in range(nv):
                f = (at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1))
                if top(i, j):
                    faces.append(f)
                    paints.append(top(i, j))
                if under is not False and below(i, j):
                    faces.append(tuple(v + k for v in f[::-1]))
                    paints.append(below(i, j))
        if rim and thick > 0:
            for i in range(nu):
                for j, turned_ in ((0, True), (nv, False)):
                    f = (at(i, j), at(i + 1, j), at(i + 1, j) + k, at(i, j) + k)
                    faces.append(f[::-1] if turned_ else f)
                    paints.append(top(i, min(j, nv - 1)))
            for j in range(nv):
                for i, turned_ in ((0, False), (nu, True)):
                    f = (at(i, j), at(i, j + 1), at(i, j + 1) + k, at(i, j) + k)
                    faces.append(f[::-1] if turned_ else f)
                    paints.append(top(min(i, nu - 1), j))
        self.poly(points, faces, paints, crease, away=away)

    def wicker(self, profile, paint, paint2, sides=20, at=(0, 0, 0), turn=(0, 0, 0), bump=.004, flat=1.0, inside=None, rows=None):
        """A basket's woven side: `profile` (radius, height) from the bottom up, in rows of one strand each.
        `inside` paints its inner side."""
        line = np.asarray(profile, float)
        if rows:
            t = np.linspace(0, len(line) - 1, rows + 1)
            line = np.stack([np.interp(t, np.arange(len(line)), line[:, i]) for i in (0, 1)], 1)
        points, faces, paints = [], [], []
        for j, (r, y) in enumerate(line):
            for i in range(sides):
                a = i / sides * 2 * np.pi
                q = r + (bump if (i + j) % 2 else -bump)
                points.append((np.sin(a) * q, y, np.cos(a) * q * flat))
        for j in range(len(line) - 1):
            for i in range(sides):
                k = (i + 1) % sides
                a, b, c, d = j * sides + i, j * sides + k, (j + 1) * sides + k, (j + 1) * sides + i
                faces.append((a, b, c, d))
                paints.append(paint if (i + j) % 2 else paint2)
        with self.put(at, turn):
            self.poly(points, self._outward(points, faces), paints, 60)
            if inside:
                r, y = line[:, 0] - bump * 2.5, line[:, 1]
                pts, fs = [], []
                for rr, yy in zip(r[::2] if len(r) % 2 else np.append(r[::2], r[-1]), y[::2] if len(y) % 2 else np.append(y[::2], y[-1])):
                    pts += [(np.sin(a) * rr, yy, np.cos(a) * rr * flat) for a in np.arange(sides) / sides * 2 * np.pi]
                # (up to the edge of the woven side, so that no gap is seen under the rim)
                pts += [(np.sin(a) * line[-1, 0], line[-1, 1], np.cos(a) * line[-1, 0] * flat) for a in np.arange(sides) / sides * 2 * np.pi]
                many = len(pts) // sides
                for j in range(many - 1):
                    for i in range(sides):
                        k = (i + 1) % sides
                        fs.append((j * sides + i, j * sides + k, (j + 1) * sides + k, (j + 1) * sides + i))
                self.poly(pts, [f[::-1] for f in self._outward(pts, fs)], inside, 60)

    def pillow(self, corners, high, paint, soft=.25, round_=True):
        """A stone, a cobble, a patch: a low cushion on four `corners` (going round), `high` metres above them."""
        c = np.asarray(corners, float)
        n = unit(np.cross(c[1] - c[0], c[2] - c[0]) + np.cross(c[2] - c[0], c[3] - c[0]))
        middle = c.mean(axis=0)
        if round_:
            rim = []
            for i in range(4):
                a, b = c[i], c[(i + 1) % 4]
                rim += [a + (b - a) * .2, a + (b - a) * .8]
            rim = np.array(rim)
        else:
            rim = c
        k = len(rim)
        top = middle + (rim - middle) * (1 - soft) + n * high
        points = np.concatenate([rim, top])
        faces = [(i, (i + 1) % k, (i + 1) % k + k, i + k) for i in range(k)] + [tuple(range(k, 2 * k))]
        self.poly(points, faces, paint, 75)

    def cobbles(self, fn, rows, per_row, paints, high=.02, gap=.012, jitter=.18, shift=.5, ends=False, soft=.25):
        """Stones laid in rows over a surface fn(u, v) -> place (u along a row, v from row to row, 0 to 1; seen from
        outside u goes to the right and v up). `per_row`: how many in a row. ends=True: the rows have ends (a wall)."""
        rng = self.rng
        for j in range(rows):
            many = per_row[j] if isinstance(per_row, (list, tuple)) else per_row
            joints = (np.arange(many + 1) + rng.uniform(-jitter, jitter, many + 1)) / many
            if ends:
                joints = joints + (shift / many if j % 2 else 0)
                joints = np.concatenate([[0.0], joints[(joints > .5 / many) & (joints < 1 - .5 / many)], [1.0]])
            else:
                joints[-1] = joints[0] + 1
                joints = joints + (shift / many) * (j % 2)
            for i in range(len(joints) - 1):
                u0, u1, v0, v1 = joints[i], joints[i + 1], j / rows, (j + 1) / rows
                a, b, d = np.asarray(fn(u0, v0)), np.asarray(fn(u1, v0)), np.asarray(fn(u0, v1))
                gu, gv = gap * .5 / max(np.linalg.norm(b - a), 1e-6) * (u1 - u0), gap * .5 / max(np.linalg.norm(d - a), 1e-6) * (v1 - v0)
                q = [fn(u0 + gu, v0 + gv), fn(u1 - gu, v0 + gv), fn(u1 - gu, v1 - gv), fn(u0 + gu, v1 - gv)]
                self.pillow(q, high * rng.uniform(.75, 1.25), paints[rng.integers(len(paints))], soft)

    def shingles(self, fn, rows, per_row, paints, thick=.02, jitter=.12, over=.35):
        """A roof of shingles over a surface fn(u, v) -> place: u along the eaves, v from the eaves (0) up to the ridge (1);
        seen from outside u goes to the right. Each row lies `over` the one below it, with an uneven edge."""
        rng = self.rng
        for j in range(rows):
            many = per_row[j] if isinstance(per_row, (list, tuple)) else per_row
            joints = (np.arange(many + 1) + (.5 if j % 2 else 0) + rng.uniform(-jitter, jitter, many + 1)) / many
            joints = np.concatenate([[0.0], joints[(joints > .3 / many) & (joints < 1 - .3 / many)], [1.0]])
            for i in range(len(joints) - 1):
                u0, u1 = joints[i], joints[i + 1]
                g = .012 * (u1 - u0)
                u0, u1 = u0 + g, u1 - g
                low = max(j / rows - rng.uniform(0, over * .35) / rows, -.3 / rows)
                high = min((j + 1 + over) / rows, 1.0)
                a, b, c, d = (np.asarray(fn(u, v), float) for u, v in ((u0, low), (u1, low), (u1, high), (u0, high)))
                n = unit(np.cross(b - a, d - a))
                lift = n * thick * rng.uniform(.85, 1.25)
                r = .16
                a0, b0 = a + (b - a) * r, b + (a - b) * r
                a1, b1 = a + (d - a) * r * .7, b + (c - b) * r * .7
                front = [a1, a0, b0, b1]
                tops = [v + lift for v in front]
                points = [*tops, c + n * thick * .15, d + n * thick * .15, *front]
                faces = [(0, 1, 2, 3, 4, 5), (6, 7, 1, 0), (7, 8, 2, 1), (8, 9, 3, 2), (9, 4, 3), (6, 0, 5)]
                self.poly(points, faces, paints[rng.integers(len(paints))], 30)

    # ---- wheels, flowers and leaves

    def wheel(self, at, wide, thick, paint, tyre=None, hub=None, spokes=8, turn=(0, 0, 0), sides=18, rim=.11):
        """A wooden wheel that rolls along z (its axle lies along x), `wide` metres from hub to ground."""
        w = thick * .5
        with self.put(at, turn):
            with self.put(turn=(0, 0, -90)):
                r0, r1 = wide * (1 - rim * 1.6), wide - (.008 if tyre else 0)
                self.lathe([(r1, w), (r0, w * .8), (r0, -w * .8), (r1, -w)] + ([(r1, w)] if not tyre else []), paint, sides=sides, crease=30, closed=False, inner=True)
                if tyre:
                    self.lathe([(r1, -w), (wide, -w * .7), (wide, w * .7), (r1, w)], tyre, sides=sides, crease=30, closed=False)
                self.lathe([(0, -w * 1.7), (wide * .13, -w * 1.6), (wide * .19, -w * .9), (wide * .19, w * .9), (wide * .13, w * 1.6), (0, w * 1.7)], hub or paint, sides=8, crease=50)
            for i in range(spokes):
                a = i / spokes * 2 * np.pi + .2
                d = np.array([0, np.cos(a), np.sin(a)])
                self.cord([d * wide * .15, d * r0 * 1.01], [thick * .44, thick * .36], paint, sides=4, per=1, ends=False)

    def leaf(self, root, tip, wide, paint, bow=.15, up=(0, 1, 0), both=True, small=False):
        """A leaf from `root` to `tip`, bowing up by `bow` of its length. `small`: of two triangles instead of four, for a bush."""
        a, b, up = np.asarray(root, float), np.asarray(tip, float), np.asarray(up, float)
        long = np.linalg.norm(b - a)
        side = unit(np.cross(b - a, up))
        if np.linalg.norm(side) < .5:
            side = np.array((1.0, 0, 0))
        n = unit(np.cross(side, b - a))
        m = a + (b - a) * .45 + n * long * bow
        q = [a, m + side * wide * .5 - n * long * .05, m, m - side * wide * .5 - n * long * .05, b]
        faces = [(0, 1, 2), (0, 2, 3), (1, 4, 2), (2, 4, 3)]
        if small:
            q, faces = [a, q[1], b, q[3]], [(0, 1, 3), (1, 2, 3)]
        # (both sides: a leaf is thin, and seen from below too)
        w = np.cross(q[1] - q[0], q[2] - q[0])
        if w @ n < 0:
            faces = [f[::-1] for f in faces]
        self.poly(q, faces, paint, 70)
        if both:
            self.poly([v - n * .0015 for v in q], [f[::-1] for f in faces], paint, 70)

    def bloom(self, at, wide, paint, heart_=None, petals=6, turn=(0, 0, 0), cup=.25, notch=.45, both=True):
        """A flower's head looking up along y, `wide` metres across. With a `cup` below 0 and without `both` it is a little solid thing
        with a calyx under it, which is seen from the side as well."""
        r = wide * .5
        solid = cup < 0 and not both
        points, faces = [(0, 0, 0)], []
        for i in range(petals):
            for off, q, up in ((0, notch + .1, .5), (.28, 1.0, 1.0), (.72, 1.0, 1.0)) if solid else ((0, notch, .1), (.24, .94, .9), (.5, 1.0, 1.0), (.76, .94, .9)) if petals < 7 else ((0, notch, .1), (.33, 1.0, 1.0), (.67, 1.0, 1.0)):
                a = (i + off) / petals * 2 * np.pi
                points.append((np.sin(a) * q * r, r * cup * up, np.cos(a) * q * r))
        k = len(points) - 1
        faces = [(0, 1 + i, 1 + (i + 1) % k) for i in range(k)]
        with self.put(at, turn):
            self.poly(points, faces, paint, 70)
            if solid:
                # (from corner to corner of the petals, past the notches between them)
                rim = [i for i in range(1, k + 1) if i % 3 != 1]
                self.poly([(0, r * (cup - .42), 0)] + points[1:], [(0, rim[(i + 1) % len(rim)], rim[i]) for i in range(len(rim))], paint, 40)
            if both:
                self.poly([(x, y - r * .08, z) for x, y, z in points], [f[::-1] for f in faces], paint, 70)
            if heart_:
                self.dome((0, r * .02, 0), r * .34, r * .3, heart_, sides=6, rows=1)

    def rosette(self, at, wide, paint, turn=(0, 0, 0), tiers=3, petals=7, high=1.0):
        """A full round flower (a geranium, a rose, a carnation): frilled rings of petals on top of each other; `wide` across,
        its stalk comes from below."""
        r = wide * .5
        with self.put(at, turn):
            self.lathe([(r * .20, -r * .52 * high), (r, 0)], paint, sides=petals * 2, folds=petals, deep=[0, .14], crease=70, closed=False)
            for k in range(tiers):
                a, y = r * (1 - .30 * k), r * high * .30 * k
                last = k == tiers - 1
                # (each ring reaches up to under the edge of the next one)
                self.lathe([(a, y), (a * .84, y + r * .20 * high)] + ([(a * .50, y + r * .22 * high), (0, y + r * .14 * high)] if last else [(r * (.62 - .30 * k), y + r * .28 * high)]), paint,
                           sides=petals * 2, folds=petals, deep=[.14, .12, .06, 0][:4 if last else 3], phase=np.pi * k, crease=34, closed=False)

    def cluster(self, at, wide, paint, eye=None, many=8, petals=5, size=.60, down=.45, turn=(0, 0, 0)):
        """A ball of small flowers (a geranium, a hydrangea, elder): `many` of them round a ball `wide` metres across, each with an
        `eye`, a dot of another paint. `size`: of one flower, against the ball; `down`: how far below the middle they reach."""
        r = wide * .5
        small = r * size
        with self.put(at, turn):
            # The ball behind them is in the shade wherever the sun is: its normals look down along its sides. (No further than
            # that: clay.py turns each piece round so that it agrees with its normals.)
            n = len(self.extra)
            self.lathe([(r * .30, -r * .84), (r * .95, -r * .12), (r * .68, r * .64), (0, r * .93)], paint, sides=8, closed=False, crease=80)
            for piece in self.extra[n:]:
                way = piece[1].astype(float)
                way = way * (way[:, 1:2] + .4) + (0, -1, 0)
                piece[1] = (way / np.maximum(np.linalg.norm(way, axis=1), 1e-9)[:, None]).astype(F)
            for k in range(many):
                y = 1 - (k + .35) / many * (1 + down)
                a = k * 2.39996 + self.rng.uniform(-.15, .15)
                q = max(1 - y * y, 0) ** .5
                d = np.array([np.sin(a) * q, y, np.cos(a) * q])
                side = unit(np.cross(d, (0, 0, 1) if abs(d[2]) < .8 else (1, 0, 0)))
                other = np.cross(d, side)
                c = d * r * .96
                spin = self.rng.uniform(0, 2 * np.pi)
                points = [c]
                for i in range(petals):
                    for off, far, up in ((0, .52, -.04), (.25, 1, -.36), (.75, 1, -.36)):
                        t = (i + off) / petals * 2 * np.pi + spin
                        points.append(c + (side * np.cos(t) + other * np.sin(t)) * far * small + d * up * small)
                m = len(points) - 1
                self.poly(points, [(0, 1 + i, 1 + (i + 1) % m) for i in range(m)], paint, 75, away=(0, 0, 0))
                if eye:
                    self.spot(c, small * .52, small * .52, eye, up=d, along=side, sides=5, lift=small * .07)

    # ---- things that many models have

    def pebble(self, at, size, paint, sides=8):
        """A stone, a little out of round."""
        r = np.full(3, size) if np.isscalar(size) else np.asarray(size, float)
        n = len(self.extra)
        self.bead(at, r, paint, turn=(self.rng.uniform(-12, 12), self.rng.uniform(0, 360), self.rng.uniform(-12, 12)), sides=sides)
        c = self._place(at)
        k = self.rng.uniform(-1, 1, 3) * .35
        e = self.extra[n]
        p = e[0].astype(float) - c
        e[0] = (c + p * (1 + (p @ k)[:, None] / max(float(r.max()) * self._frame[2], 1e-6) * .35)).astype(F)

    def posy(self, at, wide, high, blooms, leaf, stem=None, many=9, size=.06, leaves=12, petals=6, lean=.9, cup=.25, notch=.45, round_=None):
        """A bunch of flowers that grows out of `at`: `blooms` = [(paint, paint of its heart), ...] by turns, reaching `wide` metres from
        the middle and `high` up, over leaves. round_: a paint for balls instead of petals (their size as `size`)."""
        rng = self.rng
        at = np.asarray(at, float)
        for k in range(leaves):
            a = k * 2.39996 + rng.uniform(-.2, .2)
            q = wide * rng.uniform(.55, 1.05)
            root = at + np.array([np.sin(a), 0, np.cos(a)]) * wide * .18
            tip = at + np.array([np.sin(a) * q, high * rng.uniform(.18, .62), np.cos(a) * q])
            self.leaf(root, tip, wide * rng.uniform(.30, .46), leaf if isinstance(leaf, str) else leaf[k % len(leaf)], bow=.20)
        for k in range(many):
            a = k * 2.39996 + 1.1
            q = wide * np.sqrt((k + .35) / many) * .92
            out = np.array([np.sin(a), 0, np.cos(a)])
            tip = at + out * q + np.array([0, high * (1 - .42 * (q / wide) ** 2) * rng.uniform(.90, 1.08), 0])
            if stem:
                self.cord([at + out * q * .25, at + out * q * .72 + np.array([0, high * .5, 0]), tip], [.0045, .004, .0035], stem, sides=3, per=1, ends=False)
            face, heart_ = blooms[k % len(blooms)]
            s = size * rng.uniform(.85, 1.15)
            tilt = np.degrees(np.arctan(lean * q / wide)) * .9
            turn = (tilt * np.cos(a), np.degrees(rng.uniform(0, 1)), -tilt * np.sin(a))
            if round_:
                self.bead(tip, (s * .5, s * .5, s * .5), face, sides=6)
            else:
                self.bloom(tip, s, face, heart_, petals=petals, turn=turn, cup=cup, notch=notch, both=False)

    def bed(self, at, wide, high, blooms, leaf, many=12, size=.07, leaves=40, petals=5, deep=None, base=None, cup=-.30, long=.30, lift=.22):
        """A mound of leaves with flowers all over it, `wide` metres from its middle to its edge along x (`deep` along z) and `high` in the
        middle: for beds, boxes and baskets, where no soil should show. `base` paints what is seen between the leaves. With a `cup` below
        0 the petals hang down round the heart: such flowers are seen from the side too."""
        rng = self.rng
        at = np.asarray(at, float)
        deep = wide if deep is None else deep

        def top(q, a):
            # a place on the mound, q from its middle (0) to its edge (1), and the way it faces
            p = np.array([np.sin(a) * q * wide, high * (1 - q ** 2.2), np.cos(a) * q * deep])
            n = unit(np.array([np.sin(a) * high * 2.2 * q ** 1.2 / wide, 1.0, np.cos(a) * high * 2.2 * q ** 1.2 / deep]))
            return at + p, n
        n = 12
        points = [top(1.02, i / n * 2 * np.pi)[0] - (0, .015, 0) for i in range(n)] + [top(.72, (i + .5) / n * 2 * np.pi)[0] - (0, .02, 0) for i in range(n)] + [at + (0, high * .86, 0)]
        faces = [(i, (i + 1) % n, n + i) for i in range(n)] + [((i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [(n + i, n + (i + 1) % n, 2 * n) for i in range(n)]
        self.poly(points, faces, base or (leaf if isinstance(leaf, str) else leaf[-1]), 80, away=at - np.array([0, high, 0]))
        size_ = long * (wide + deep) * .5
        for k in range(leaves):
            a, q = k * 2.39996, np.sqrt((k + .5) / leaves)
            p, up = top(q * 1.0, a)
            out = unit(np.array([np.sin(a), 0, np.cos(a)]) * (.35 + q) + rng.normal(size=3) * .35)
            out = unit(out - up * (out @ up) + up * rng.uniform(.10, .55))
            root = p - out * size_ * .35 - up * .006
            self.leaf(root, root + out * size_ * rng.uniform(.85, 1.2), size_ * .62, leaf if isinstance(leaf, str) else leaf[k % len(leaf)], bow=.16, up=up, both=q > .82)
        for k in range(many):
            a, q = k * 2.39996 + .9, .93 * np.sqrt((k + .4) / many)
            p, up = top(q, a)
            face, heart_ = blooms[k % len(blooms)]
            tilt = np.degrees(np.arctan2(np.hypot(up[0], up[2]), up[1]))
            b = np.arctan2(up[0], up[2])
            self.bloom(p + up * size * (lift + rng.uniform(.0, .16) - min(cup, 0) * .5), size * rng.uniform(.85, 1.15), face, heart_, petals=petals, turn=(tilt * np.cos(b), rng.uniform(0, 360) * 0, -tilt * np.sin(b)), cup=cup, both=False)

    def skin_points(self, many, since=0, until=None, low=None, keep=None):
        """`many` places spread evenly over the clay lumps from number `since` on, and which way the skin faces there:
        [(place, way)]. `low`: none below this height; keep(p) -> bool leaves some out."""
        lumps = self.lumps
        self.lumps = lumps[since:until]
        try:
            solid = [l for l in self.lumps if l.how == "add"]
            a, b = np.min([l.low for l in solid], axis=0), np.max([l.high for l in solid], axis=0)
            p = self.rng.uniform(a, b, (many * 60, 3)).astype(F)

            def ways(q):
                h = 2e-3
                g = np.stack([self._shape_at((q + h * e).astype(F)) - self._shape_at((q - h * e).astype(F)) for e in np.eye(3)], 1)
                return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)
            for _ in range(6):
                p = (p - ways(p) * self._shape_at(p)[:, None] * .9).astype(F)
            p = p[np.abs(self._shape_at(p)) < .004]
            n = ways(p)
        finally:
            self.lumps = lumps
        good = np.ones(len(p), bool)
        if low is not None:
            good &= p[:, 1] > low
        if keep is not None:
            good &= np.array([bool(keep(q)) for q in p], bool)
        p, n = p[good].astype(float), n[good].astype(float)
        # The one furthest from all others, again and again.
        out = [0]
        far = np.linalg.norm(p - p[0], axis=1)
        for _ in range(min(many, len(p)) - 1):
            k = int(np.argmax(far))
            out.append(k)
            far = np.minimum(far, np.linalg.norm(p - p[k], axis=1))
        return [(p[k], n[k]) for k in out]

    def leaves_on(self, many, size, paints, since=0, low=None, lift=.35, fall=.6, wide=.62, keep=None):
        """Covers the clay from lump number `since` on with little leaves, each `size` metres long, that point down and outward by
        `fall`: a hedge, a bush cut into a shape."""
        n0 = len(self.extra)
        frame, self._frame = self._frame, (np.eye(3), np.zeros(3), 1.0)
        for k, (p, n) in enumerate(self.skin_points(many, since, low=low, keep=keep)):
            d = self.rng.normal(size=3) * .6 + np.array([0, -fall, 0])
            d = unit(d - n * (d @ n))
            s = size * self.rng.uniform(.8, 1.2)
            root = p - d * s * .4 + n * .002
            self.leaf(root, root + d * s + n * s * lift * self.rng.uniform(.5, 1.3), s * wide, paints[k % len(paints)] if not isinstance(paints, str) else paints, bow=.12, up=n, both=False, small=True)
        self._frame = frame
        return n0

    def gable(self, long, wide, y0, y1, rows, per_row, paints, thick=.022, axis="x"):
        """A roof of shingles over a ridge along x (or z): `long` along the ridge, `wide` from eave to eave, from y0 up to y1."""
        for s in (-1, 1):
            def fn(u, v):
                a, b = (u - .5) * long * s, (1 - v) * wide * .5 * s
                p = (a, y0 + (y1 - y0) * v, b)
                return p if axis == "x" else (b, p[1], -a)
            self.shingles(fn, rows, per_row, paints, thick)

    # ---- the hand that made it

    def warp(self, fn, since=0):
        """Bends everything exact made since number `since` (len(m.extra) then): fn(places) -> places."""
        for e in self.extra[since:]:
            p = e[0].astype(float)
            h = 1e-3
            j = np.stack([(fn(p + h * a) - fn(p - h * a)) / (2 * h) for a in np.eye(3)], axis=-1)
            n = np.einsum("nji,nj->ni", np.linalg.inv(j), e[1].astype(float))
            e[0] = fn(p).astype(F)
            e[1] = (n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)).astype(F)

    def wonky(self, much=.006, size=.55, since=0):
        """Nothing made by hand is quite straight: moves everything by up to about `much` metres, in soft waves."""
        k = 2 * np.pi / size * self.rng.uniform(.75, 1.25, (3, 2))
        a = self.rng.uniform(0, 2 * np.pi, (3, 2))

        def off(p):
            x, y, z = p[:, 0], p[:, 1], p[:, 2]
            feet = np.clip(y / .12, 0, 1)
            return np.stack([np.sin(y * k[0, 0] + a[0, 0]) * .6 + np.sin(z * k[0, 1] + a[0, 1]) * .4,
                             (np.sin(x * k[1, 0] + a[1, 0]) * .6 + np.sin(z * k[1, 1] + a[1, 1]) * .4) * feet,
                             np.sin(x * k[2, 0] + a[2, 0]) * .6 + np.sin(y * k[2, 1] + a[2, 1]) * .4], 1) * much
        self.warp(lambda p: p + off(p), since)
        if since == 0 and self.lumps:
            self._wonk = lambda p: off(p.astype(float)).astype(F)

    def _shape_at(self, p):
        return super()._shape_at(p if self._wonk is None else p - self._wonk(p))

    def _colors(self, p):
        return super()._colors(p if self._wonk is None else p - self._wonk(p))

    def save(self):
        """As always, but what moves in the wind has less paint on it (shaders/props.gdshader sees that and moves it), and a thing that is
        mostly made of exact shapes gets no coarser clay for far away: models/bake.gd would keep all its other shapes once more for each."""
        super().save()
        path = os.path.join(RAW, self.name + ".clay")
        with open(path, "rb") as f:
            raw = f.read()
        size = struct.unpack("<i", raw[:4])[0]
        head, body = json.loads(raw[4:4 + size].decode()), bytearray(raw[4 + size:])
        (skin, corners), (many, more) = head["skin"], head["extra"]
        if self.loose:
            at = skin * 64 + corners * 12 + many * 24 + more * 12
            paint = np.frombuffer(bytes(body[at:at + many * 8]), np.uint8).reshape(-1, 8).astype(float)
            left = np.concatenate([1 - .5 * self.loose[i] if i in self.loose else np.ones(len(e[0])) for i, e in enumerate(self.extra)])
            body[at:at + many * 8] = (paint * left[:, None]).round().astype(np.uint8).tobytes()
        if corners and more > self.tris * .8:
            head["one_skin"] = True
        text = json.dumps(head).encode()
        with open(path, "wb") as f:
            f.write(struct.pack("<i", len(text)) + text + bytes(body))
        return self

    def count(self):
        """How many triangles the exact shapes have so far."""
        return sum(len(e[2]) for e in self.extra)
