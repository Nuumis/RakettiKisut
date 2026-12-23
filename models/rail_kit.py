"""Exact shapes for the railway: boilers, boards, rods, wheels, cut-out boards, letters, cloth.

clay.py feels its way to one soft skin, which suits coal, moss and cushions. An engine is
turned, sawn and bent: there the corners are given exactly, with planed edges that catch the
light. A Rail can have both, and all of it is one model with up to eight paints: one draw.
Used by railway.py, bridge.py and stations.py.

    m = Rail("rail_thing", {"red": RED, "brass": BRASS})
    m.bar([(0, 0, 0), (0, 1, 0)], .1, .1, "red")                 # a beam with planed edges
    m.lathe([(0, 0), (.2, 0), (.2, .5), (0, .55)], "brass")      # a turned thing round y
    with m.put((1, 0, 0), turn=(0, 90, 0), bone="axle"):         # moved, turned, and on a bone
        m.cut(arch(.8, 1.2), .05, "red", holes=[arch(.5, .8, (0, .1))])

As everywhere: a model faces -Z, stands on y = 0, metres and degrees.
"""
import contextlib
import zlib

import numpy as np

from clay import F, Model, curve, turned

MODELS = {}  # (make_models.py looks into every file)

# ---- the colours of the game (scripts/pal.gd) and close relatives of them

RED = ("da2c38", "a31f33")
RED2 = ("c02536", "8d1b30")
CREAM = ("f4f0bb", "d9c88f")
WHITE = ("fffbe2", "e6dcb4")
DARK = ("5a3a2c", "43291f")
SOOT = ("4b3a3c", "332629")
COAL = ("45404a", "2c2730")
BRASS = ("f0c75e", "c4953a")
IRON = ("8f867a", "625a54")
PLANKS = ("b5835a", "875a3c")
PLANKS2 = ("a87650", "7a4f35")
PLANKS3 = ("c39267", "94664a")
WOOD = ("9a6845", "6b432d")
WOOD2 = ("8a5b3c", "5e3a28")
HONEY = ("cc9354", "9a673a")
TURF = ("2e7f61", "1f5f48")
WILLOW = ("87c38f", "549971")
MOSS = ("6fa765", "487d50")
TEAL = ("3f8f8a", "2c6a6c")
TEAL2 = ("357c79", "245a5e")
ROSE = ("ee8a8a", "c9606a")
PINK = ("f4b0a4", "d98982")
PLUM = ("8f5f7e", "623c58")
DENIM = ("6f93b0", "4a6c88")
YELLOW = ("f2c94c", "c99a2e")
ROCK = ("d2cba6", "a39c7d")
ROCK2 = ("bcb391", "8d8669")
GLASS = ("cfe6d2", "93b8ac")


def unit(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v)
    return v / n if n > 1e-12 else v


# ---- outlines (places x, y going round), for cut() and loft()

def smooth(points, per=4, closed=True):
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


def rrect(w, h, r=.03, seg=3, at=(0, 0)):
    """A rectangle with round corners, anticlockwise from the lower right."""
    r = max(min(r, w * .499, h * .499), 1e-4)
    out = []
    for cx, cy, a0 in ((w / 2 - r, -h / 2 + r, -90), (w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180)):
        for k in range(seg + 1):
            a = np.radians(a0 + 90 * k / seg)
            out.append((at[0] + cx + r * np.cos(a), at[1] + cy + r * np.sin(a)))
    return np.array(out)


def arch(w, h, at=(0, 0), rise=None, seg=8, foot=.0, seg_foot=2):
    """A window or a door: straight sides and a round top. `at` is the middle of its foot, `h` its
    whole height, `rise` how high the bow is (half a circle if not told); `foot` rounds the lower corners."""
    rise = w / 2 if rise is None else rise
    out = []
    if foot > 0:
        for cx, a0 in ((-w / 2 + foot, 180), (w / 2 - foot, 270)):
            for k in range(seg_foot + 1):
                a = np.radians(a0 + 90 * k / seg_foot)
                out.append((at[0] + cx + foot * np.cos(a), at[1] + foot + foot * np.sin(a)))
    else:
        out += [(at[0] - w / 2, at[1]), (at[0] + w / 2, at[1])]
    for k in range(seg + 1):
        a = np.pi * k / seg
        out.append((at[0] + w / 2 * np.cos(a), at[1] + h - rise + rise * np.sin(a)))
    return np.array(out)


def scallops(long, high, drop, n, per=5):
    """A board with a row of round tongues along its lower edge: its top is y = 0, its middle x = 0."""
    out = [(long / 2, 0), (-long / 2, 0)]
    w = long / n
    for i in range(n):
        for k in range(0 if i == 0 else 1, per + 1):
            a = np.pi * k / per
            out.append((-long / 2 + i * w + w / 2 - w / 2 * np.cos(a), -high - drop * np.sin(a)))
    return np.array(out)


def heart(size, at=(0, 0)):
    half = [(0, -.5), (.24, -.27), (.46, -.02), (.52, .2), (.42, .4), (.24, .45), (.08, .37), (0, .24)]
    pts = half + [(-x, y) for x, y in half[1:-1][::-1]]
    return np.array([(at[0] + x * size, at[1] + y * size) for x, y in pts])


def area(p):
    q = np.roll(p, -1, axis=0)
    return 0.5 * float(np.sum(p[:, 0] * q[:, 1] - q[:, 0] * p[:, 1]))


def inset(p, by):
    """The outline `p` (anticlockwise) drawn in by `by` metres."""
    before, after = p - np.roll(p, 1, axis=0), np.roll(p, -1, axis=0) - p
    before = before / np.maximum(np.linalg.norm(before, axis=1, keepdims=True), 1e-9)
    after = after / np.maximum(np.linalg.norm(after, axis=1, keepdims=True), 1e-9)
    way = np.stack([-(before[:, 1] + after[:, 1]), before[:, 0] + after[:, 0]], 1) * 0.5
    return p + way * by / np.maximum((way ** 2).sum(axis=1, keepdims=True), 0.3)


def _cross2(o, a, b):
    return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])


def triangles(rings):
    """Cuts an outline (rings[0], anticlockwise) with holes (the others) into triangles of numbers
    into all their points in a row."""
    pts = np.concatenate(rings)
    ring = list(range(len(rings[0])))
    holes, first = [], len(rings[0])
    for h in rings[1:]:
        ids = list(range(first, first + len(h)))
        if area(pts[ids]) > 0:
            ids = ids[::-1]
        holes.append(ids)
        first += len(h)
    # Each hole is joined to the outline by the shortest slit that crosses nothing.
    holes.sort(key=lambda h: -max(pts[i][0] for i in h))
    while holes:
        edges = [(ring[k - 1], ring[k]) for k in range(len(ring))]
        for h in holes:
            edges += [(h[k - 1], h[k]) for k in range(len(h))]
        hole = holes.pop(0)
        best = None
        pairs = sorted(((float(np.sum((pts[i] - pts[j]) ** 2)), a, b) for a, i in enumerate(ring) for b, j in enumerate(hole)))
        for _, a, b in pairs:
            p, q = pts[ring[a]], pts[hole[b]]
            ok = True
            for e, f in edges:
                if ring[a] in (e, f) or hole[b] in (e, f):
                    continue
                u, v = pts[e], pts[f]
                if _cross2(p, q, u) * _cross2(p, q, v) < 0 and _cross2(u, v, p) * _cross2(u, v, q) < 0:
                    ok = False
                    break
            if ok:
                best = (a, b)
                break
        a, b = best or (0, 0)
        ring = ring[:a + 1] + hole[b:] + hole[:b + 1] + ring[a:]
    out = []
    ring = list(ring)
    while len(ring) > 3:
        n = len(ring)
        order = []
        for k in range(n):
            a, b, c = pts[ring[k - 1]], pts[ring[k]], pts[ring[(k + 1) % n]]
            t = _cross2(a, b, c)
            if t > 1e-12:
                order.append((float(np.sum((c - a) ** 2)), k))
        done = False
        for _, k in sorted(order):
            ia, ib, ic = ring[k - 1], ring[k], ring[(k + 1) % n]
            a, b, c = pts[ia], pts[ib], pts[ic]
            q = pts[[i for i in ring if i not in (ia, ib, ic)]]
            if len(q):
                away = (np.abs(q - a).sum(axis=1) > 1e-9) & (np.abs(q - b).sum(axis=1) > 1e-9) & (np.abs(q - c).sum(axis=1) > 1e-9)
                q = q[away]

                def side(u, v):
                    return (v[0] - u[0]) * (q[:, 1] - u[1]) - (v[1] - u[1]) * (q[:, 0] - u[0])
                if len(q) and np.any((side(a, b) >= -1e-12) & (side(b, c) >= -1e-12) & (side(c, a) >= -1e-12)):
                    continue
            out.append((ia, ib, ic))
            del ring[k]
            done = True
            break
        if not done:
            break
    if len(ring) == 3:
        out.append(tuple(ring))
    return out


def _cap(ring):
    """Closes a flat ring of places in space: one piece if it bulges everywhere, else triangles."""
    k = len(ring)
    n = np.zeros(3)
    for i in range(k):
        n += np.cross(ring[i] - ring[0], ring[(i + 1) % k] - ring[0])
    n = unit(n)
    x = unit(ring[1] - ring[0]) if np.linalg.norm(ring[1] - ring[0]) > 1e-9 else unit(ring[2] - ring[0])
    y = np.cross(n, x)
    flat = np.stack([(ring - ring[0]) @ x, (ring - ring[0]) @ y], 1)
    if all(_cross2(flat[i - 1], flat[i], flat[(i + 1) % k]) > -1e-9 for i in range(k)):
        return [tuple(range(k))]
    return triangles([flat])


# ---- letters cut from wood: strokes in a square 1 high; a smooth one begins with "~"

LETTERS = {
    "A": (.78, [[(0, 0), (.39, 1)], [(.39, 1), (.78, 0)], [(.17, .34), (.61, .34)]]),
    "E": (.56, [[(0, 0), (0, 1)], [(0, .06), (.56, .06)], [(0, .5), (.46, .5)], [(0, .94), (.56, .94)]]),
    "I": (.0, [[(0, 0), (0, 1)]]),
    "J": (.5, ["~", [(.5, 1), (.5, .32), (.42, .08), (.22, .03), (.04, .13), (0, .3)]]),
    "L": (.52, [[(0, 0), (0, 1)], [(0, .06), (.52, .06)]]),
    "M": (.86, [[(0, 0), (.06, 1)], [(.06, 1), (.43, .3)], [(.43, .3), (.80, 1)], [(.80, 1), (.86, 0)]]),
    "N": (.66, [[(0, 0), (0, 1)], [(0, 1), (.66, 0)], [(.66, 0), (.66, 1)]]),
    "S": (.56, ["~", [(.53, .82), (.40, .96), (.18, .95), (.04, .78), (.12, .58), (.32, .49), (.51, .37), (.54, .18), (.38, .03), (.15, .04), (0, .2)]]),
    "T": (.66, [[(0, .94), (.66, .94)], [(.33, 0), (.33, .94)]]),
    "U": (.62, ["~", [(0, 1), (0, .36), (.08, .1), (.31, .02), (.54, .1), (.62, .36), (.62, 1)]]),
}


class Rail(Model):
    def __init__(self, name, paints, cell=.02, tris=1200):
        if len(paints) > 8:
            raise ValueError("%s: eight paints at most" % name)
        super().__init__(name, cell=cell, tris=tris, paints=paints)
        self.rng = np.random.default_rng(zlib.crc32(name.encode()))
        self._r, self._t, self._s, self._bone = np.eye(3), np.zeros(3), 1.0, None

    # ---- moving about what comes next

    @contextlib.contextmanager
    def put(self, at=(0, 0, 0), turn=(0, 0, 0), scale=1.0, bone=None, mirror=False):
        """Everything made inside `with m.put(...)` is resized, turned and moved there (and
        first mirrored left to right), and follows `bone`."""
        was = self._r, self._t, self._s, self._bone
        r, t, s, b = was
        own = turned(turn).astype(float)
        if mirror:
            own = own @ np.diag([-1.0, 1.0, 1.0])
        self._r, self._t, self._s, self._bone = r @ own, t + s * (r @ np.asarray(at, float)), s * scale, bone or b
        try:
            yield self
        finally:
            self._r, self._t, self._s, self._bone = was

    def _place(self, p):
        return np.asarray(p, float) * self._s @ self._r.T + self._t

    def _move(self, since):
        for e in self.extra[since:]:
            e[0] = self._place(e[0]).astype(F)
            e[1] = (np.asarray(e[1], float) @ self._r.T).astype(F)
            if e[4] is None:
                e[4] = self._bone

    def _lump(self, how, far, low, high, paint, bone, melt):
        r, t, s = self._r, self._t, self._s
        if s != 1.0 or np.any(t) or not np.array_equal(r, np.eye(3)):
            inner, r32, t32 = far, r.astype(F), t.astype(F)

            def far(p):
                return inner((p - t32) @ r32 / s) * s
            corners = self._place([[(low, high)[i][0], (low, high)[j][1], (low, high)[k][2]] for i in (0, 1) for j in (0, 1) for k in (0, 1)])
            low, high, melt = corners.min(axis=0), corners.max(axis=0), melt * s
        return super()._lump(how, far, low, high, paint, bone or self._bone, melt)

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

    def mark(self, name, at):
        self.marks[name] = [float(v) for v in self._place(at)]

    # ---- the one thing all exact shapes are made of

    def poly(self, points, faces, paint, crease=40.0, closed=False):
        """Flat pieces with three or more corners (numbers into `points`), going round anticlockwise
        seen from outside; closed=True finds out by itself which side is out. `paint`: a name, or one
        for each piece. Pieces that meet at less than `crease` degrees are shaded as one soft surface."""
        p = np.asarray(points, float)
        paints = [paint] * len(faces) if isinstance(paint, str) else list(paint)
        for name in set(paints):
            if name not in self.paints:
                raise ValueError("%s: no paint called %s" % (self.name, name))
        keys = {}
        weld = [keys.setdefault(tuple(v), len(keys)) for v in (np.round(p, 5) + 0.0).tolist()]
        kept, colours = [], []
        for f, c in zip(faces, paints):
            g = [i for k, i in enumerate(f) if weld[i] != weld[f[k - 1]]]
            if len(g) >= 3:
                kept.append(g)
                colours.append(c)
        size = np.zeros((len(kept), 3))
        for k, f in enumerate(kept):
            q = p[f]
            d = q - q[0]
            size[k] = np.cross(d[1:-1], d[2:]).sum(axis=0) * 0.5
        if closed and sum(float(p[f[0]] @ size[k]) for k, f in enumerate(kept)) < 0:
            kept = [f[::-1] for f in kept]
            size = -size
        much = np.linalg.norm(size, axis=1)
        flat = size / np.maximum(much, 1e-15)[:, None]
        near = [[] for _ in keys]
        for k, f in enumerate(kept):
            for i in f:
                near[weld[i]].append(k)
        limit = np.cos(np.radians(crease))
        made = {}
        for k, f in enumerate(kept):
            if much[k] < 1e-12:
                continue
            op, on, oc, seen = made.setdefault(colours[k], ([], [], [], {}))
            corner = []
            for i in f:
                around = near[weld[i]]
                n = unit(sum((size[g] for g in around if flat[g] @ flat[k] > limit), np.zeros(3)))
                key = (weld[i], round(float(n[0]), 2), round(float(n[1]), 2), round(float(n[2]), 2))
                if key not in seen:
                    seen[key] = len(op)
                    op.append(p[i])
                    on.append(n)
                corner.append(seen[key])
            if len(f) == 4:
                a, b, c, d = (p[i] for i in f)
                pieces = [(0, 1, 2), (0, 2, 3)] if np.sum((a - c) ** 2) <= np.sum((b - d) ** 2) + 1e-9 else [(0, 1, 3), (1, 2, 3)]
            else:
                pieces = [(0, j, j + 1) for j in range(1, len(f) - 1)]
            for x, y, z in pieces:
                if len({corner[x], corner[y], corner[z]}) == 3:
                    oc.append((corner[x], corner[y], corner[z]))
        since = len(self.extra)
        for name, (op, on, oc, _) in made.items():
            if oc:
                self.extra.append([np.array(op, F), np.array(on, F), np.array(oc, np.int32), name, None])
        self._move(since)

    def loft(self, rings, paint, caps=(True, True), crease=40.0, open_=False):
        """A skin over a row of rings, each with the same number of places. `paint`: a name, a list with one for
        each step from ring to ring, or a function (step, side) -> name. `caps` close the first and the last ring
        (a name paints them). open_: the rings are lines that do not close (a sheet, seen from one side)."""
        rings = np.asarray(rings, float)
        m, k = rings.shape[:2]
        faces, paints = [], []
        for j in range(m - 1):
            for i in range(k - 1 if open_ else k):
                a, b = j * k + i, j * k + (i + 1) % k
                faces.append((a, b, b + k, a + k))
                paints.append(paint if isinstance(paint, str) else paint(j, i) if callable(paint) else paint[j])
        for which, ids in ((0, list(range(k))[::-1]), (1, [(m - 1) * k + i for i in range(k)])):
            if caps[which] and not open_:
                own = paints[0] if which == 0 else paints[(m - 1) * k - 1]
                for part in _cap(rings.reshape(-1, 3)[ids]):
                    faces.append(tuple(ids[i] for i in part))
                    paints.append(caps[which] if isinstance(caps[which], str) else own)
        self.poly(rings.reshape(-1, 3), faces, paints, crease, closed=not open_ and bool(caps[0]) and bool(caps[1]))

    # ---- wood and iron

    def bar(self, line, wide, thick, paint, across=None, edge=.007, end=None, per=0, seg=1, crease=50.0, wob=0.0):
        """A beam along `line` (two places or more; `per` makes a smooth curve of it). `wide` is measured along
        `across`, `thick` at right angles to it; both may be lists. `edge`: how much is planed off its edges;
        `end` paints its sawn ends; `wob`: how far it is from quite straight."""
        line = np.asarray(line, float)
        n = len(line)
        w = np.broadcast_to(np.asarray(wide, float), n)
        h = np.broadcast_to(np.asarray(thick, float), n)
        if per:
            whole = curve(np.column_stack([line, w, h]), per).astype(float)
            line, w, h = whole[:, :3], whole[:, 3], whole[:, 4]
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
        if wob:
            line = line + side * self.rng.uniform(-wob, wob, (n, 1)) + up * self.rng.uniform(-wob, wob, (n, 1))
        edge = min(edge, float(min(w.min(), h.min())) * .4)

        def ring(c, s, u, ww, hh, e):
            x, y = ww * .5, hh * .5
            q = [(x - e, y), (x, y - e), (x, -y + e), (x - e, -y), (-x + e, -y), (-x, -y + e), (-x, y - e), (-x + e, y)] if edge > 0 else [(x, y), (x, -y), (-x, -y), (-x, y)]
            return [c + s * a + u * b for a, b in q]
        rows = []
        for i in range(n):
            c = line[i]
            if edge > 0 and i == 0:
                rows.append(ring(c, side[0], up[0], w[0] - 2 * edge, h[0] - 2 * edge, edge * .3))
                c = c + way[0] * edge
            if edge > 0 and i == n - 1:
                rows.append(ring(c - way[-1] * edge, side[-1], up[-1], w[-1], h[-1], edge))
                rows.append(ring(c, side[-1], up[-1], w[-1] - 2 * edge, h[-1] - 2 * edge, edge * .3))
            else:
                rows.append(ring(c, side[i], up[i], w[i], h[i], edge))
        self.loft(rows, paint, (end or True, end or True), crease)

    def board(self, at, size, paint, turn=(0, 0, 0), edge=.007, end=None, seg=1, wob=0.0):
        """A board with its middle at `at`, `size` = its measures along x, y and z."""
        thin, wide, long = np.argsort(np.asarray(size, float), kind="stable")
        ways = np.eye(3)
        with self.put(at, turn):
            reach = ways[long] * size[long] * .5
            self.bar([-reach, reach], size[wide], size[thin], paint, across=ways[wide], edge=edge, end=end, seg=seg, wob=wob)

    def cut(self, outline, thick, paint, at=(0, 0, 0), turn=(0, 0, 0), edge=.006, holes=(), rim=None, crease=38.0, back=True):
        """A board sawn along `outline` with `holes`. It lies in the XY plane, its middle at `at`; seen
        from +Z the outline is as it was given. `rim` paints the sawn edges."""
        rings = [np.asarray(outline, float)] + [np.asarray(h, float) for h in holes]
        rings = [r if (area(r) > 0) == (i == 0) else r[::-1] for i, r in enumerate(rings)]
        h = thick * .5
        edge = min(edge, h * .9)
        inner = [inset(r, edge) for r in rings] if edge > 0 else rings
        flat = triangles(inner)
        points, faces, paints = [], [], []
        n = sum(len(r) for r in rings)
        for z, rs in ((h, inner), (h - edge, rings), (-h + edge, rings), (-h, inner)):
            for r in rs:
                points += [(x, y, z) for x, y in r]
        faces += list(flat)
        paints += [paint] * len(flat)
        if back:
            faces += [(3 * n + c, 3 * n + b, 3 * n + a) for a, b, c in flat]
            paints += [paint] * len(flat)
        first = 0
        for r in rings:
            k = len(r)
            for layer in range(3):
                if (layer == 2 and not back) or (layer != 1 and edge <= 0):
                    continue
                for i in range(k):
                    a, b = first + i, first + (i + 1) % k
                    faces.append((layer * n + b, layer * n + a, (layer + 1) * n + a, (layer + 1) * n + b))
                    paints.append((rim or paint) if layer == 1 else paint)
            first += k
        with self.put(at, turn):
            self.poly(points, faces, paints, crease)

    # ---- turned things

    def lathe(self, profile, paint, at=(0, 0, 0), turn=(0, 0, 0), sides=16, crease=38.0, start=0.0, squash=1.0):
        """Turns `profile` (places [how far from the axis, how high]) round y, going from its lower end up (or, when
        both ends are on the axis, either way). An entry may have a third member: the paint from there on.
        squash: how much narrower it is along z."""
        a = np.radians(start) + np.arange(sides) / sides * 2 * np.pi
        rings, paints, now = [], [], paint
        for k, entry in enumerate(profile):
            if len(entry) > 2:
                now = entry[2]
            paints.append(now)
            rings.append(np.stack([np.cos(a) * entry[0], np.full(sides, float(entry[1])), -np.sin(a) * entry[0] * squash], 1))
        ends = [profile[0][0] > 1e-6, profile[-1][0] > 1e-6]
        m = len(rings)
        points = np.concatenate(rings)
        faces, colours = [], []
        for j in range(m - 1):
            for i in range(sides):
                b = (i + 1) % sides
                faces.append((j * sides + i, j * sides + b, (j + 1) * sides + b, (j + 1) * sides + i))
                colours.append(paints[j])
        # (Open ends are left open: give the profile a last place on the axis to close it.)
        with self.put(at, turn):
            self.poly(points, faces, colours, crease, closed=not any(ends))

    def hoop(self, section, paint, at=(0, 0, 0), turn=(0, 0, 0), sides=16, crease=38.0):
        """A ring round y whose cross-section `section` (places [how far from the axis, how high], going
        round) closes: a tyre, a rim, a life belt."""
        s = np.asarray([e[:2] for e in section], float)
        if area(s) < 0:
            s = s[::-1]
        a = np.arange(sides) / sides * 2 * np.pi
        k = len(s)
        points = [(np.cos(t) * r, y, -np.sin(t) * r) for t in a for r, y in s]
        faces = [(j * k + i, ((j + 1) % sides) * k + i, ((j + 1) % sides) * k + (i + 1) % k, j * k + (i + 1) % k) for j in range(sides) for i in range(k)]
        with self.put(at, turn):
            self.poly(points, faces, paint, crease, closed=True)

    def rbox(self, at, size, r, paint, turn=(0, 0, 0), seg=1, corner=None, crease=50.0, top=None, bow=0.0, round_=2):
        """A box with round edges (`r`) standing on `at`: the middle of its foot. `corner`: how round its upright
        edges are, `top` paints the upper side, `bow`: how much its sides swell in the middle."""
        w, h, d = size
        corner = r if corner is None else corner
        rings = []
        rows = [(np.sin(t), np.cos(t)) for t in np.linspace(-np.pi / 2, 0, seg + 1)]
        ys = [(r + r * s, r * (1 - c)) for s, c in rows] + ([(h * .5, -bow)] if bow else []) + [(h - r + r * -s, r * (1 - c)) for s, c in rows[::-1]]
        for y, i in ys:
            o = rrect(w - 2 * i, d - 2 * i, max(corner - i * .6, .004), round_)
            rings.append([(x, y, -z) for x, z in o])
        with self.put(at, turn):
            self.loft(rings, paint, (True, top or True), crease)

    def ball(self, *a, **k):
        return super().ball(*a, **k)

    # ---- things made of these

    def wheel(self, radius, wide, tyre, inside, hub, spokes=8, sides=18, heavy=None, web=False):
        """A spoked wheel round x with its outer face toward +x, round the place it is put to; `heavy` paints a counterweight."""
        w, r = wide * .5, radius
        with self.put(turn=(0, 0, -90)):
            self.hoop([(r, -w * .6), (r, w * .8), (r * .955, w * 1.15), (r * .80, w * 1.1), (r * .78, -w), (r * 1.10, -w)], tyre, sides=sides)
            self.lathe([(r * .24, -w), (r * .24, w * .2), (r * .19, w * 1.2), (r * .13, w * 1.75), (0, w * 1.75)], hub, sides=8)
        for k in range(spokes):
            a = 2 * np.pi * (k + .5) / spokes
            y, z = np.cos(a), np.sin(a)
            self.bar([(w * .1, y * r * .16, z * r * .16), (0, y * r * .82, z * r * .82)], [r * .17, r * .12], w * .9, inside, across=(0, -z, y), edge=0)
        if heavy:
            t = np.linspace(-.85, .85, 7)
            far = [(-np.sin(q) * r * .80, -np.cos(q) * r * .80) for q in t]
            self.cut(np.array(far + [(np.sin(.62) * r * .46, -np.cos(.62) * r * .46), (-np.sin(.62) * r * .46, -np.cos(.62) * r * .46)]), w * 1.3, heavy, (w * .25, 0, 0), (0, 90, 0), edge=.004)

    def paw(self, size, paint, at=(0, 0, 0), turn=(0, 0, 0), thick=.012):
        """A cat's paw print, the mark of the railway, on a wall that looks along +Z."""
        with self.put(at, turn):
            pad = np.array([(.0, -.37), (.17, -.43), (.31, -.39), (.36, -.23), (.24, -.02), (.10, .09), (-.10, .09), (-.24, -.02), (-.36, -.23), (-.31, -.39), (-.17, -.43)])
            self.cut(pad * size, thick, paint, edge=0, back=False)
            for x, y, r, t in ((-.40, .08, .12, 24), (-.16, .32, .13, 8), (.16, .32, .13, -8), (.40, .08, .12, -24)):
                self.cut(ellipse(r * size, r * 1.35 * size, 8), thick, paint, (x * size, y * size, 0), (0, 0, t), edge=0, back=False)

    def words(self, text, high, paint, at=(0, 0, 0), turn=(0, 0, 0), fat=.2, thick=.02, gap=.32):
        """Wooden letters `high` metres tall on a wall that looks along +Z, their middle at `at`."""
        wide = sum(LETTERS[c][0] for c in text) + gap * (len(text) - 1)
        x = -wide * .5
        with self.put(at, turn, high):
            for c in text:
                w, strokes = LETTERS[c]
                soft = strokes[0] == "~"
                tilt = self.rng.uniform(-3.5, 3.5)
                with self.put((x + w * .5, -.5 + self.rng.uniform(-.02, .03), 0), (0, 0, tilt)):
                    for k, s in enumerate(strokes[1:] if soft else strokes):
                        line = [(px - w * .5, py, .0008 * k / high) for px, py in s]
                        if soft:
                            self._ribbon(line, fat, thick / high, paint)
                        else:
                            self.bar(line, fat, thick / high, paint, across=np.cross((0, 0, 1), unit(np.subtract(line[-1], line[0]))), edge=.03)
                x += w + gap

    def _ribbon(self, line, wide, thick, paint):
        """A flat bent stroke in the XY plane."""
        p = smooth(np.asarray(line)[:, :2], 3, closed=False)
        way = np.gradient(p, axis=0)
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        out = np.stack([way[:, 1], -way[:, 0]], 1) * wide * .5
        h, e = thick * .5, min(.03, thick * .4)
        rows = []
        for i in range(len(p)):
            a, b = p[i] + out[i], p[i] - out[i]
            ai, bi = p[i] + out[i] * (1 - e / (wide * .5)), p[i] - out[i] * (1 - e / (wide * .5))
            rows.append([(*ai, h), (*a, h - e), (*a, -h), (*b, -h), (*b, h - e), (*bi, h)])
        self.loft(rows, paint, (True, True), 45)

    def cloth(self, rows, paint, thick=.006, hem=None):
        """A hanging cloth: `rows` of places from its upper edge down (each as many), seen from both sides.
        `hem` paints the last step."""
        g = np.asarray(rows, float)
        m, k = g.shape[:2]
        du, dv = np.gradient(g, axis=1), np.gradient(g, axis=0)
        n = np.cross(du, dv)
        n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
        for side in (1.0, -1.0):
            faces, paints = [], []
            for j in range(m - 1):
                for i in range(k - 1):
                    f = (j * k + i, j * k + i + 1, (j + 1) * k + i + 1, (j + 1) * k + i)
                    faces.append(f if side > 0 else f[::-1])
                    paints.append(hem if hem and j == m - 2 else paint)
            self.poly((g + n * thick * .5 * side).reshape(-1, 3), faces, paints, 70)


def bent(m, z, r):
    """The frame of something that stands `z` metres further back on a round planet of `r` metres
    than the middle of the model it is a part of: with bent(m, z, r): ..."""
    a = z / r
    return m.put((0, r * np.cos(a) - r, r * np.sin(a)), (np.degrees(a), 0, 0))
