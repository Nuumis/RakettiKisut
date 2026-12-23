"""The workshop of the fish: smooth bodies, fans of fins, eyes, and a picture painted on the skin.

A fish is easier to describe by its outline than by lumps of clay (clay.py): how high its
back is, how low its belly and how wide it is at each place from its nose (z = 0) to the
tip of its tail (z = 1). From that a skin is laid over it, fins grow out of it as thin
fans, and everything is painted. y is up; both sides are the same, so only x >= 0 is
described. When it is saved the nose points to -Z and the middle of the body is at 0,0,0.

    from fish_shapes import Fish
    f = Fish("perch", {"side": ("a9b35a", "7f8a42"), "back": (...), ...})
    f.body(top=[(0, .0), (.1, .06) ...], low=[...], wide=[...], stem=.82)
    f.fin("dorsal", ...)
    f.eye(...)
    f.paint("back", lambda s: s.y > .03)
    f.save()

The paint is kept as a few colours (names with [lit, shade], which the game may change) and
a small picture that tells how far each place is from the edges of every paint: so all
edges stay sharp however near one looks (shaders/fish.gdshader). Later paints lie on top
of the earlier ones. bake_fish.gd saves it all as models/NAME.res.

It also knows how it swims: every point has a way in which it swings and a moment when it
does. The game gives the beat (scripts/fish_models.gd).

Needs only numpy. The kinds themselves are in fishes_*.py.
"""
import json
import os
import struct

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "raw")
F = np.float64
PI = np.pi

FINE = 4        # the paint is laid this many times finer than the picture that is kept
FAR = 4.0       # how many dots of the picture away from an edge are still told apart
MARGIN = 2      # empty dots round each part of the picture
SWING = 0.25    # the furthest anything can swing (parts of the length); as in the shader
KINDS = {"soft": 1, "tone": 2, "glow": 4}     # as in the shader


# ------------------------------------------------------------ curves

def through(points):
    """A smooth function through (x, y) points that never bulges past them."""
    p = np.asarray(points, F)
    x, y = p[:, 0], p[:, 1]
    if len(x) == 1:
        return lambda t: np.full(np.shape(t), y[0])
    h = np.diff(x)
    d = np.diff(y) / h
    m = np.zeros(len(x))
    if len(x) > 2:
        a, b = d[:-1], d[1:]
        w1, w2 = 2 * h[1:] + h[:-1], h[1:] + 2 * h[:-1]
        same = a * b > 0
        m[1:-1] = np.where(same, (w1 + w2) / np.where(same, w1 / np.where(same, a, 1) + w2 / np.where(same, b, 1), 1), 0)
    m[0], m[-1] = d[0], d[-1]
    if len(x) > 2:
        # Ends that do not shoot over.
        m[0] = np.clip(1.5 * d[0] - 0.5 * m[1], *sorted((0, 3 * d[0])))
        m[-1] = np.clip(1.5 * d[-1] - 0.5 * m[-2], *sorted((0, 3 * d[-1])))

    def f(t):
        t = np.asarray(t, F)
        c = np.clip(t, x[0], x[-1])
        i = np.clip(np.searchsorted(x, c, side="right") - 1, 0, len(h) - 1)
        u = (c - x[i]) / h[i]
        u2, u3 = u * u, u * u * u
        return (2 * u3 - 3 * u2 + 1) * y[i] + (u3 - 2 * u2 + u) * h[i] * m[i] + (3 * u2 - 2 * u3) * y[i + 1] + (u3 - u2) * h[i] * m[i + 1]
    return f


def curve(points):
    """A smooth line through points in space: a function of 0..1 that gives (..., n) places."""
    p = np.asarray(points, F)
    n = len(p) - 1
    q = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])

    def f(t):
        t = np.clip(np.asarray(t, F), 0, 1) * n
        i = np.minimum(t.astype(int), n - 1)
        u = (t - i)[..., None]
        a, b, c, d = q[i], q[i + 1], q[i + 2], q[i + 3]
        return 0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u**2 + (3 * b - a - 3 * c + d) * u**3)
    return f


def smooth(a, b, x):
    t = np.clip((np.asarray(x, F) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def noise(p, much=1.0, seed=0):
    """Soft lumps between -1 and 1, `much` of them in a length; p: (..., 2 or 3)."""
    p = np.asarray(p, F) * much + seed * 17.31
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    n = p.shape[-1]
    total = 0
    for k in range(2**n):
        bits = [(k >> d) & 1 for d in range(n)]
        w, h = 1.0, np.zeros(p.shape[:-1], np.int64)
        for d in range(n):
            w = w * (f[..., d] if bits[d] else 1 - f[..., d])
            h = h * 1619 + (i[..., d] + bits[d]) * (31337 + 6971 * d) + seed * 1013
        h = (h ^ (h >> 13)) * 60493
        h = (h ^ (h >> 11)) * 19990303 + 1376312589
        total = total + w * ((h & 0xffff) / 32767.5 - 1)
    return total


def near_line(y, x, line):
    """How far the places (y, x) are from a bent line through `line`, and how far along it (0..1) that is."""
    p = np.asarray(line, F)
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    best, along = np.full(np.shape(y), 1e9), np.zeros(np.shape(y))
    for a, b, s0, s1 in zip(p[:-1], p[1:], long[:-1], long[1:]):
        d = b - a
        t = np.clip(((y - a[0]) * d[0] + (x - a[1]) * d[1]) / max(d @ d, 1e-12), 0, 1)
        far = np.hypot(y - a[0] - t * d[0], x - a[1] - t * d[1])
        near = far < best
        best, along = np.where(near, far, best), np.where(near, (s0 + t * (s1 - s0)) / max(long[-1], 1e-12), along)
    return best, along


# ------------------------------------------------------------ the picture

def _apart(mask):
    """How many fine dots each place is inside (+) or outside (-) of the mask, told apart up to FAR."""
    reach = int(FAR * FINE) + 2
    big = float(reach + 1)

    def to(m):
        # Along the rows first, and then up and down.
        n = m.shape[1]
        at = np.arange(n)[None, :]
        last = np.maximum.accumulate(np.where(m, at, -10**6), axis=1)
        nxt = np.minimum.accumulate(np.where(m, at, 10**6)[:, ::-1], axis=1)[:, ::-1]
        row = np.minimum(np.minimum(at - last, nxt - at), big).astype(np.float32)
        best = row * row
        pad = np.pad(row * row, ((reach, reach), (0, 0)), constant_values=big * big)
        for k in range(-reach, reach + 1):
            if k:
                np.minimum(best, pad[reach + k:reach + k + m.shape[0]] + k * k, out=best)
        return np.sqrt(best)
    if mask.all():
        return np.full(mask.shape, big, np.float32)
    if not mask.any():
        return np.full(mask.shape, -big, np.float32)
    return np.where(mask, to(~mask) - 0.5, -(to(mask) - 0.5))


class _Part:
    """A part of the picture (the body, a fin, an eye) and what is known of each dot in it."""

    def __init__(self, name, wide, high):
        self.name, self.wide, self.high = name, wide, high
        self.at = None
        self.dots = {}
        self.fields = {}

    def grid(self):
        """The middle of every fine dot, 0..1 across and down (a little over the edges in the margin)."""
        w, h = self.wide + 2 * MARGIN, self.high + 2 * MARGIN
        u = ((np.arange(w * FINE) + 0.5) / FINE - MARGIN) / self.wide
        v = ((np.arange(h * FINE) + 0.5) / FINE - MARGIN) / self.high
        return np.meshgrid(np.clip(u, 0, 1), np.clip(v, 0, 1))


class Fish:
    """name; paints: up to 13, the first is under all the others: {"side": (lit, shade)}. After the two
    colours may come words: "soft" (its edge fades), "tone" (it is not a colour of its own but darkens or
    lightens what is under it: middle grey 7f7f7f changes nothing), "glow" (it shines by itself).
    size: how many dots wide the picture is; middle: where on its length the fish is held; flat: it lies on
    the bottom and swims by waving up and down."""

    def __init__(self, name, paints, size=256, middle=0.45, long=1.1, beat=(0.018, 0.27, 0.105, 1.7), flat=False):
        self.name, self.size, self.middle = "fish_" + name, size, middle
        self.paints = dict(paints)
        if len(self.paints) > 13:
            raise ValueError("%s: too many paints" % name)
        self.parts = {}
        self.meshes = []        # [points, normals, uv part, u, v, corners, swing, moment, slow]
        self.marks = {}
        self.flat, self.gill = flat, None
        self.fit = None         # how long it has become, if not 1 (it is made that small in the end)
        self.warp = None        # a function that moves the finished points: an eel that curves, a tail that curls
        self.long, self.beat = long, beat   # the length of the wave; how far the head swings, where nothing does, the tail, how late it grows
        self.mid = 0.0

    # ---- how it swims

    def swim(self, p):
        """The way each place swings when the wave goes through the body, and when."""
        head, still, tail, late = self.beat
        z = p[..., 2]
        far = np.where(z > still, tail * (np.maximum(z - still, 0) / (1 - still)) ** late, -head * np.maximum(still - z, 0) / still)
        way = np.zeros(p.shape)
        way[..., 1 if self.flat else 0] = far
        return way, 2 * PI * z / self.long

    # ---- adding skin

    def part(self, name, wide, high):
        self.parts[name] = _Part(name, int(wide), int(high))
        return self.parts[name]

    def add(self, points, normals, part, u, v, corners, swing=None, moment=None, slow=False, both=False):
        """A piece of skin. u, v: 0..1 on its part of the picture, or a paint's name as the part (one plain colour).
        both: the same again on the other side."""
        p, n = np.asarray(points, F).reshape(-1, 3), np.asarray(normals, F).reshape(-1, 3)
        c = np.asarray(corners, np.int64).reshape(-1, 3)
        u, v = np.broadcast_to(np.asarray(u, F).reshape(-1), len(p)), np.broadcast_to(np.asarray(v, F).reshape(-1), len(p))
        if swing is None:
            swing, moment = self.swim(p)
        swing = np.asarray(swing, F).reshape(-1, 3)
        moment = np.broadcast_to(np.asarray(moment, F).reshape(-1), len(p))
        # The outside is where the normals point.
        a = p[c]
        face = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
        wrong = np.einsum("ij,ij->i", face, n[c].sum(axis=1)) < 0
        c = c.copy()
        c[wrong] = c[wrong][:, ::-1]
        keep = np.linalg.norm(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]), axis=1) > 1e-9
        c = c[keep]
        self.meshes.append([p, n, part, u, v, c, swing, moment, slow])
        if both:
            m = np.array([-1.0, 1, 1])
            # What swings sideways with the whole body goes the same way on both sides; what flaps, the other way round.
            whole, _ = self.swim(p)
            own = swing - whole
            if slow:
                whole, own = whole * 0, swing
            self.meshes.append([p * m, n * m, part, u, v, c[:, ::-1], whole + own * m, moment, slow])

    @staticmethod
    def sheet(rows, across, closed=False):
        """The corners of a net of rows x across points."""
        i, j = np.meshgrid(np.arange(rows - 1), np.arange(across if closed else across - 1), indexing="ij")
        i, j = i.ravel(), j.ravel()
        a, b = i * across + j, i * across + (j + 1) % across
        c, d = a + across, b + across
        return np.concatenate([np.stack([a, b, c], 1), np.stack([b, d, c], 1)])

    # ---- the body

    def body(self, top, low, wide, stem=0.82, mid=None, blunt=0.03, gill=None, bumps=(), rings=26, sides=10,
             part=(None, None), square=None, tip=None, teeth=None):
        """top, low, wide: (z, how far) points of its outline seen from the side and of half its width (or one
        number: how wide it is compared with its height).
        mid: the height where it is widest; blunt: how round the nose is; stem: where the tail fin begins.
        gill: (z, how far back its cover bulges, how thick it is) or None.
        square: (z, k) points: 1 an egg, less = boxy, more = a sharp back and belly (or [top, below]).
        bumps: (z, y, size along, size up, how high) soft swellings on its sides.
        teeth: (from z, to z, how many, how high): layers that lie over each other like the scales of a cone."""
        self.top, self.low = through(top), through(low)
        if np.isscalar(wide):
            # As wide as told compared with its height, thinner toward the tail.
            fat = float(wide)
            places = np.array([0, .04, .10, .18, .28, .40, .55, .70, .85, 1.0]) * stem
            thin = np.array([1.25, 1.22, 1.16, 1.06, 1.0, .95, .84, .66, .42, .20])
            wide = list(zip(places, (self.top(places) - self.low(places)) * 0.5 * fat * thin))
        self.wide = through(wide)
        self.mid_at = through(mid) if mid else (lambda z: (self.top(z) + self.low(z)) * 0.5)
        self.stem, self.blunt, self.gill, self.bumps, self.teeth = stem, blunt, gill, list(bumps), teeth
        s = square if square is not None else 1.0
        pair = s if isinstance(s, (list, tuple)) and len(s) == 2 and not isinstance(s[0], (tuple, list)) or (isinstance(s, (list, tuple)) and len(s) == 2 and isinstance(s[0], list)) else (s, s)
        self._square = [through(q) if isinstance(q, (list, tuple)) else (lambda z, q=q: np.full(np.shape(z), float(q))) for q in pair]
        self.nose_y = float(self.mid_at(0.0)) if tip is None else tip
        self.mid = float(self.mid_at(self.middle))

        # Where the rings go: close together at the nose, and two at the edge of the gill cover.
        first = 1.45 * blunt
        fine = np.linspace(first, stem, 400)
        bend = sum(np.abs(np.gradient(np.gradient(g(fine), fine), fine)) for g in (self.top, self.low, self.wide))
        bend = np.convolve(np.pad(np.minimum(bend, 14), 20, mode="edge"), np.ones(41) / 41, mode="valid")
        need = np.concatenate([[0], np.cumsum(1 + 0.35 * bend[1:])])
        z = np.concatenate([np.array([0, 0.07, 0.28, 0.62, 1.02]) * blunt, np.interp(np.linspace(0, need[-1], rings - 5), need, fine)])
        if teeth:
            a, b, many, _ = teeth
            edges = np.linspace(a, b, many + 1)
            z = np.concatenate([z[z < a - 0.012], np.ravel(np.stack([edges - 0.0015, edges + 0.0015], 1))[1:], z[z > b + 0.012]])
        if gill:
            near = int(np.argmin(np.abs(z - gill[0])))
            z = np.concatenate([z[:near], [gill[0], gill[0] + 0.0035], z[near + 1:]])
        z = np.sort(z)
        self.rings = z
        a = np.linspace(0, PI, sides)
        zz, aa = np.meshgrid(z, a, indexing="ij")
        p, n = self.skin(zz, aa)
        w = part[0] or self.size - 2 * MARGIN
        round_it = np.linalg.norm(np.diff(self.skin(np.full(60, 0.35 * stem), np.linspace(0, PI, 60))[0], axis=0), axis=1).sum()
        h = part[1] or int(np.clip(w / stem * round_it * 0.9, self.size * 0.2, self.size * 0.36))
        chart = self.part("body", w, h)
        self.add(p, n, "body", zz / stem, aa / PI, self.sheet(len(z), sides), both=True)
        # The end of the stem is closed.
        end, m = p[-1], np.array([-1.0, 1, 1])
        hub = end.mean(axis=0) * np.array([0, 1, 1]) + np.array([0, 0, 0.004])
        self.add(np.concatenate([end, [hub]]), np.tile([0, 0, 1.0], (sides + 1, 1)), "body", 1.0, np.append(a / PI, 0.5),
                 [(i, i + 1, sides) for i in range(sides - 1)], both=True)
        # The dots of the picture lie on the flat faces of the mesh, not on the curve it stands for.
        gu, gv = chart.grid()
        t, ang = gu * stem, gv * PI
        i = np.clip(np.searchsorted(z, t, side="right") - 1, 0, len(z) - 2)
        k = np.clip((t - z[i]) / np.maximum(z[i + 1] - z[i], 1e-9), 0, 1)[..., None]
        j = np.clip((ang / PI * (sides - 1)).astype(int), 0, sides - 2)
        m = (ang / PI * (sides - 1) - j)[..., None]
        blend = lambda g: (g[i, j] * (1 - k) + g[i + 1, j] * k) * (1 - m) + (g[i, j + 1] * (1 - k) + g[i + 1, j + 1] * k) * m
        q, qn = blend(p), unit(blend(n))
        self._know(chart, q, qn, t=t, a=ang)
        # How far round from the back each dot is.
        chart.dots["round"] = np.concatenate([np.zeros((1, q.shape[1])), np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=2), axis=0)])
        return chart

    def _know(self, chart, p, n, **more):
        chart.dots.update({"x": p[..., 0], "y": p[..., 1], "z": p[..., 2], "n": n, "p": p}, **more)

    def _nose(self, z):
        """How much of its size the body has reached at z: a round tip."""
        k = np.clip(np.asarray(z, F) / self.blunt, 0, 1)
        return np.sqrt(np.maximum(1 - (1 - k) ** 2, 0))

    def _bent(self, t, a):
        """The rings are not straight: they follow the gill cover's edge."""
        if not self.gill:
            return t
        g = self.gill[0]
        near = np.where(t < g, (t / g) ** 1.6, np.clip(1 - (t - g) / 0.26, 0, 1) ** 2)
        return t + self.gill[1] * near * np.sin(np.clip(a / PI, 0, 1) ** 0.86 * PI) ** 1.5

    def bare(self, t, a):
        """The place on the body on ring t, a (0 the back .. pi the belly) round, without bumps."""
        t, a = np.asarray(t, F), np.asarray(a, F)
        z = self._bent(t, a)
        c = self._nose(z)
        mid = self.nose_y + (self.mid_at(z) - self.nose_y) * smooth(0, self.blunt * 1.5, z)
        s, k = np.sin(a), np.cos(a)
        up = k >= 0
        high = np.where(up, self.top(z) - mid, mid - self.low(z)) * c
        e = np.where(up, self._square[0](z), self._square[1](z))
        x = self.wide(z) * c * np.abs(s) ** e
        y = mid + high * np.sign(k) * np.abs(k) ** e
        return np.stack([x, y, z], -1)

    def skin(self, t, a):
        """The place and the way out on the finished skin."""
        t, a = np.asarray(t, F), np.asarray(a, F)
        p = self._raised(t, a)
        e = 0.0012
        dt = self._raised(np.minimum(t + e, self.stem), a) - self._raised(np.maximum(t - e, 1e-5), a)
        da = self._raised(t, np.minimum(a + 0.02, PI)) - self._raised(t, np.maximum(a - 0.02, 0))
        n = unit(np.cross(dt, da))
        # At the very tip and on the middle line the way out is known.
        tip = t < 1e-4
        n = np.where(tip[..., None], np.array([0, 0, -1.0]), n)
        flat = (a < 1e-6) | (a > PI - 1e-6)
        n = np.where((flat & ~tip)[..., None], unit(n * np.array([0, 1, 1.0])), n)
        return p, n

    def _raised(self, t, a):
        p = self.bare(t, a)
        out = np.stack([np.sin(a), np.cos(a), np.zeros(np.shape(a))], -1)
        lift = np.zeros(np.shape(t))
        for z, y, along, up, high in self.bumps:
            lift = lift + high * np.exp(-((p[..., 2] - z) / along) ** 2 - ((p[..., 1] - y) / up) ** 2)
        if self.gill:
            g, _, thick = self.gill
            side = np.sin(np.clip(a / PI, 0, 1) ** 0.86 * PI)
            on = smooth(0.25, 0.7, side)
            ramp = np.clip(1 - (g - t) / 0.075, 0, 1) ** 1.6 * (t <= g + 1e-6)
            lift = lift + thick * on * ramp
        if self.teeth:
            a, b, many, high = self.teeth
            k = (t - a) / (b - a) * many
            lift = lift + np.where((k > 0) & (k < many), high * (k - np.floor(k)) ** 1.3, 0)
        return p + out * lift[..., None]

    def level(self, z, y):
        """How high a place on the body is: 1 the back, 0 the middle, -1 the belly."""
        mid = self.mid_at(z)
        return np.where(y > mid, (y - mid) / np.maximum(self.top(z) - mid, 1e-6), (y - mid) / np.maximum(mid - self.low(z), 1e-6))

    def on(self, z, y):
        """Where on the side (x > 0) a place seen at z, y is, and which way out is there."""
        a = np.linspace(0, PI, 721)
        # (Rings are bent: look for the ring that comes to this z.)
        t = np.full(a.shape, float(z))
        for _ in range(12):
            t = t - (self._bent(t, a) - z) * 0.9
        p, n = self.skin(np.clip(t, 1e-3, self.stem), a)
        i = int(np.argmin(np.abs(p[:, 1] - y)))
        return p[i], n[i]

    def over(self, z, x, below=False):
        """The same as on() for a flat fish: the place seen from above (or below) at z, x."""
        a = np.linspace(0, PI / 2, 361) + (PI / 2 if below else 0)
        t = np.full(a.shape, float(z))
        for _ in range(12):
            t = t - (self._bent(t, a) - z) * 0.9
        p, n = self.skin(np.clip(t, 1e-3, self.stem), a)
        i = int(np.argmin(np.abs(p[:, 0] - x)))
        return p[i], n[i]

    # ---- fins

    def fan(self, name, root, tip, rays=9, rows=3, dip=0.0, thick=0.006, curl=(0, 0, 0), both=False, tile=None, ripple=0.012,
            lag=0.7, flap=None, slow=False, pleat=0.0, edge=1.0, ends=None):
        """A thin fan of `rays` from the line `root` to the line `tip` (points in space, or functions of 0..1).
        dip: how deep the skin is cut in between two rays at the edge (a number, or a function of 0..1 along it); curl: how the rays bend on their way;
        ripple: how much its edge flutters with the wave, `lag` later than the body; flap: the way its edge
        swings by itself, with `slow` in the calm beat of its own; edge: how thick its rim is, as a part of `thick`.
        ends: how long each ray is (0..1), a function of 0..1."""
        root = root if callable(root) else curve(root)
        tip = tip if callable(tip) else curve(tip)
        curl = np.asarray(curl, F)
        cut = dip if callable(dip) else (lambda q: 0 * q + dip)
        dip = 1.0 if callable(dip) else dip
        across = rays * 2 - 1 if dip > 0 else rays

        def place(q, r):
            a, b = root(q), tip(q)
            k = q * (rays - 1)
            between = np.sin(np.clip(k - np.floor(k), 0, 1) * PI) if dip > 0 else 0 * q
            long = (ends(q) if ends else 1.0) * (1 - cut(q) * between)
            s = (r * long)[..., None]
            return a + (b - a) * s + curl * (s * s - s)

        q, r = np.meshgrid(np.linspace(0, 1, across), np.linspace(0, 1, rows), indexing="ij")
        p = place(q, r)
        # (The picture is not squeezed where the edge dips.)
        between = np.sin(np.clip(q * (rays - 1) - np.floor(q * (rays - 1) + 1e-9), 0, 1) * PI) if dip > 0 else 0 * q
        e = 1e-3
        dq = place(np.minimum(q + e, 1), r * 0.98 + 0.01) - place(np.maximum(q - e, 0), r * 0.98 + 0.01)
        if dip > 0:
            # (The dips are not to be seen in the light on it.)
            long = lambda q, r: root(q) + (tip(q) - root(q)) * ((ends(q) if ends else 1.0) * r)[..., None] + curl * ((r * r - r)[..., None])
            dq = long(np.minimum(q + e, 1), r * 0.98 + 0.01) - long(np.maximum(q - e, 0), r * 0.98 + 0.01)
        dr = place(q, np.minimum(r + e, 1)) - place(q, np.maximum(r - e, 0))
        n = unit(np.cross(dq, dr))
        if n[..., 0].sum() < 0:
            n = -n
        if pleat:
            ray = np.abs(((q * (rays - 1)) % 1.0) - 0.5) * 2 if dip > 0 else (np.arange(across) % 2)[:, None] * np.ones(q.shape)
            p = p + n * ((ray - 0.5) * pleat * r)[..., None]
        half = thick * 0.5 * (edge + (1 - edge) * (1 - r) ** 0.8) * np.where((q == 0) | (q == 1) | (r == 1), 0.0, 1.0)
        w = tile[0] if tile else max(rays * 6, 16)
        h = tile[1] if tile else 28
        chart = self.part(name, w, h)
        way, when = self.swim(p)
        if flap is not None:
            own = np.asarray(flap, F) * (r**1.4)[..., None]
            if slow:
                way, when = own, np.asarray(q * 0.9 + r * 0.8)
            else:
                way = way + own
                when = when + lag * r
        else:
            way = way + np.array([1.0, 0, 0]) * (ripple * r**1.5)[..., None]
            when = when + lag * r
        sheet = self.sheet(across, rows)
        for side in (1, -1):
            m = n * side
            # A little rounder toward the edge, so that light catches it.
            self.add(p + m * half[..., None], m, name, q, r * (1 - cut(q) * between), sheet, way, when, slow, both)
        gu, gv = chart.grid()
        gp = root(gu) + (tip(gu) - root(gu)) * (gv * (ends(gu) if ends else 1.0))[..., None] + curl * ((gv * gv - gv)[..., None])
        k = gu * (rays - 1)
        self._know(chart, gp, np.zeros(gp.shape), q=gu, r=gv, k=k, ray=np.abs(k - np.round(k)), number=np.round(k))
        return chart

    def back_fin(self, name, start, end, tips, sink=0.012, below=False, **how):
        """A fin that stands along the back from z = start to end (below: hangs along the belly).
        tips: (z, y) points of its edge from front to back."""
        edge = self.low if below else self.top
        side = 1 if below else -1

        def root(q):
            z = start + (end - start) * q
            return np.stack([0 * z, edge(z) * self._nose(z) + side * sink, z], -1)
        return self.fan(name, root, [(0, y, z) for z, y in tips], **how)

    def tail(self, tips, root=None, rays=13, rows=4, **how):
        """The tail fin: (z, y) points of its edge from its upper corner to its lower one."""
        s = self.stem
        high = root if root is not None else (float(self.top(s)), float(self.low(s)))
        line = lambda q: np.stack([0 * q, high[0] + (high[1] - high[0]) * q, s - 0.018 + 0 * q], -1)
        how.setdefault("ripple", 0.02)
        return self.fan("tail", line, [(0, y, z) for z, y in tips], rays=rays, rows=rows, **how)

    def side_fin(self, name, at, to, tips, sink=0.006, flap=0.05, slow=True, **how):
        """A pair of fins on the sides: the root goes from `at` to `to` (z, y seen from the side), and
        `tips` are (z, y, how far out from there) from the front edge to the back one."""
        a, na = self.on(*at)
        b, nb = self.on(*to)
        n = unit((na + nb) * 0.5)
        root = lambda q: (a + (b - a) * np.asarray(q)[..., None]) - n * sink
        out = [((a if i < len(tips) / 2 else b)[0] + x, y, z) for i, (z, y, x) in enumerate(tips)]
        return self.fan(name, root, out, both=True, flap=n * flap if flap else None, slow=slow and bool(flap), **how)

    # ---- fins again, told in a few numbers

    def dorsal(self, name, start, end, high, back=0.4, lean=0.05, trail=0.03, hollow=0.12, peak=0.0, front=0.5, below=False, rays=9, **how):
        """A fin on the back (or below it) from z = start to end. high: how high it stands at its highest; back: how
        high its rear corner is compared with that; lean: how far its front corner has moved back from its root, trail:
        the same for the rear one; hollow: how much its edge is cut in (less than 0: it bulges); peak: where along the
        edge it is highest (0 the front corner), and front: how high the front corner is then."""
        edge, sign = (self.low, -1) if below else (self.top, 1)
        q = np.linspace(0, 1, 9)
        u = np.clip((q - peak) / (1 - peak), 0, 1)
        h = 1 - (1 - back) * u - hollow * np.sin(PI * u)
        if peak > 0:
            h = np.where(q < peak, front + (1 - front) * np.sin(np.clip(q / peak, 0, 1) * PI / 2), h)
        root = start + (end - start) * q
        z = start + lean + (end + trail - start - lean) * q
        curl = how.pop("curl", (0, 0.06 * high * sign, -0.12 * high))
        return self.back_fin(name, start, end, list(zip(z, edge(root) + sign * high * h)), below=below, rays=rays, curl=curl, **how)

    def tail_fin(self, high, fork=0.4, low=None, end=1.0, low_end=None, blunt=0.06, rays=13, drop=0.0, power=1.5, **how):
        """The tail: high, low: how far its corners are from the middle line; end, low_end: how far back they reach;
        fork: how deep it is cut in (0 straight, less than 0 rounded out); blunt: how round its corners are."""
        s = self.stem
        mid = float(self.top(s) + self.low(s)) * 0.5 + drop
        low = high if low is None else low
        low_end = end if low_end is None else low_end
        t = np.array([1.0, 0.94, 0.80, 0.55, 0.28, 0.0, -0.28, -0.55, -0.80, -0.94, -1.0])
        a = np.abs(t)
        far = np.where(t >= 0, end, low_end) - s
        z = s + far * (1 - fork * (1 - a) ** (1 / power) - blunt * np.clip((a - 0.86) / 0.14, 0, 1) ** 2)
        if fork < 0:
            far = np.minimum(end, low_end) - s
            z = s + far * (1 + fork * a**2.2 - blunt * np.clip((a - 0.8) / 0.2, 0, 1) ** 2)
        y = mid + np.where(t >= 0, high, low) * t
        return self.tail(list(zip(z, y)), rays=rays, **how)

    def limb(self, name, at, to, long, first, last, out=0.45, side=0.74, rays=7, flap=0.05, power=2.0, **how):
        """A pair of fins on the sides, from the root `at`-`to` (z, y; y None: at the belly). Its rays turn from
        `first` to `last` degrees (0 straight back, 90 down); side: how long the outer rays are compared with the middle ones."""
        at, to = [(z, float(self.low(z)) * 0.90 + float(self.mid_at(z)) * 0.10) if y is None else (z, y) for z, y in (at, to)]
        q = np.linspace(0, 1, 7)
        turn = np.radians(first + (last - first) * q)
        r = long * (1 - (1 - side) * np.abs(2 * q - 1) ** power)
        z = at[0] + (to[0] - at[0]) * q + r * np.cos(turn)
        y = at[1] + (to[1] - at[1]) * q - r * np.sin(turn)
        return self.side_fin(name, at, to, list(zip(z, y, r * out)), rays=rays, flap=flap, **how)

    # ---- eyes and other small things

    def eye(self, z, y, r, ahead=0.25, up=0.0, bulge=0.5, rim=1.2, sink=0.12, tile=34, sides=12, both=True, at=None, out=None, name="eye", turn=0.0):
        """A round eye on the side at z, y. ahead: how far it looks forward (0 straight out to the side)."""
        if at is None:
            at, out = self.on(z, y)
        straight = unit(np.asarray(out, F))
        out = unit(straight + np.array([0, up, -ahead]))
        # Turned away from the skin it needs to stand out, or its edge would sink into the head.
        lean = float(np.sqrt(max(0.0, 1 - (out @ straight) ** 2)))
        sink = sink - lean * 1.02
        fore = unit(np.array([0, 0, -1.0]) - out * (np.array([0, 0, -1.0]) @ out))
        high = unit(np.cross(out, fore))
        if high[1] < 0:
            high = -high
        if turn:
            c, s = np.cos(np.radians(turn)), np.sin(np.radians(turn))
            fore, high = fore * c + high * s, high * c - fore * s
        # Its outline from the skin over the rim to the middle of the ball: (how wide, how high).
        line = [(rim + 0.1 + lean * 0.34, -0.30 - lean * 2.0), (rim - 0.02, 0.10), (1.0, 0.10), (0.84, 0.10 + bulge * 0.44), (0.50, 0.10 + bulge * 0.82)]
        a = np.arange(sides) / sides * 2 * PI
        points, normals, us, vs = [], [], [], []
        span = rim + 0.1 + lean * 0.34
        prof = np.array(line + [(0.0, 0.10 + bulge)], F)
        slope = np.gradient(prof, axis=0)
        for i, (w, h) in enumerate(prof):
            nr, nh = slope[i][1], -slope[i][0]
            size = np.hypot(nr, nh)
            for t in (a if w > 0 else a[:1]):
                d = fore * np.cos(t) + high * np.sin(t)
                points.append(at + (d * w + out * (h - sink)) * r)
                normals.append(unit(d * nr / size + out * nh / size))
                us.append(0.5 + 0.5 * np.cos(t) * w / span)
                vs.append(0.5 - 0.5 * np.sin(t) * w / span)
        k = len(line)
        corners = [c for c in self.sheet(k, sides, True)]
        hub = k * sides
        corners += [((k - 1) * sides + i, (k - 1) * sides + (i + 1) % sides, hub) for i in range(sides)]
        chart = self.part(name, tile, tile)
        # The whole eye moves with the place it sits on.
        way, when = self.swim(np.tile(at, (len(points), 1)))
        self.add(points, normals, name, us, vs, corners, way, when, both=both)
        gu, gv = chart.grid()
        ex, ey = (gu * 2 - 1) * span, (1 - gv * 2) * span
        gp = at + (fore * ex[..., None] + high * ey[..., None]) * r
        self._know(chart, gp, np.zeros(gp.shape), ex=ex, ey=ey, er=np.hypot(ex, ey))
        if both and "eye" not in self.marks:
            self.marks["eye"] = [float(c) for c in at]
        return chart

    def hose(self, name, points, thick, paint=None, sides=8, steps=14, tile=(32, 16), up=(0, 1, 0), flat=1.0, both=False, swing=None, tipped=True, share=False):
        """A tube along a smooth line, as thick as told at each of its points: a whisker, a leg, an arm.
        Its colour is one paint, or a part of the picture of its own (l along it 0..1, a round it from `up`).
        flat: how high it is compared with its width; swing: (l, places) -> ways, moments; share: the part of
        the picture called `name` is there already, and this one looks the same."""
        line = curve(points)
        size = through([(i / (len(thick) - 1), t) for i, t in enumerate(thick)])
        l = np.linspace(0, 1, steps)
        c = line(l)
        ahead = unit(line(np.minimum(l + 1e-3, 1)) - line(np.maximum(l - 1e-3, 0)))
        u = np.asarray(up, F)
        side = unit(np.cross(ahead, np.where((np.abs(ahead @ u) > 0.97)[:, None], np.array([0, 0, 1.0]), u)))
        for i in range(1, steps):
            # The frame turns with the line and never flips over.
            s = side[i - 1] - ahead[i] * (side[i - 1] @ ahead[i])
            side[i] = unit(s) if np.linalg.norm(s) > 0.2 else side[i]
        over = np.cross(side, ahead)
        half = sides // 2 + 1
        a = np.concatenate([np.linspace(0, PI, half), np.linspace(PI, 2 * PI, half)[1:-1]])
        r = size(l)
        pts = c[:, None] + (side[:, None] * np.sin(a)[None, :, None] + over[:, None] * np.cos(a)[None, :, None] * flat) * r[:, None, None]
        # (Where it grows thicker, its skin looks back a little.)
        slope = np.gradient(r) / np.maximum(np.linalg.norm(np.gradient(c, axis=0), axis=1), 1e-6)
        nrm = unit(unit(side[:, None] * np.sin(a)[None, :, None] * flat + over[:, None] * np.cos(a)[None, :, None]) - ahead[:, None] * slope[:, None, None])
        n = len(a)
        fold = np.abs(((a + PI) % (2 * PI)) - PI) / PI
        ll, ff = np.meshgrid(l, fold, indexing="ij")
        p, m, uu, vv = pts.reshape(-1, 3), nrm.reshape(-1, 3), ll.ravel(), ff.ravel()
        corners = [tuple(t) for t in self.sheet(steps, n, True)]
        if tipped:
            p = np.concatenate([p, [c[-1] + ahead[-1] * r[-1] * 0.8]])
            m = np.concatenate([m, [ahead[-1]]])
            uu, vv = np.append(uu, 1.0), np.append(vv, 0.5)
            corners += [((steps - 1) * n + i, (steps - 1) * n + (i + 1) % n, len(p) - 1) for i in range(n)]
        way = when = None
        if swing is not None:
            way, when = swing(np.append(ll.ravel(), 1.0) if tipped else ll.ravel(), p)
        if paint is not None:
            self.add(p, m, paint, 0.5, 0.5, corners, way, when, both=both)
            return None
        chart = self.parts[name] if share else self.part(name, *tile)
        self.add(p, m, name, uu, vv, corners, way, when, both=both)
        if share:
            return chart
        gu, gv = chart.grid()
        ga = gv * PI
        gi = np.clip((gu * (steps - 1)).astype(int), 0, steps - 1)
        gp = line(gu) + (side[gi] * np.sin(ga)[..., None] + over[gi] * np.cos(ga)[..., None] * flat) * size(gu)[..., None]
        self._know(chart, gp, np.zeros(gp.shape), l=gu, a=ga, around=gv)
        return chart

    def finlet(self, z, high, long, paint, below=False, lean=1.0):
        """One of the tiny fins that a tuna has in a row behind the big ones."""
        edge, sign = (self.low, -1) if below else (self.top, 1)
        a, b = float(edge(z)), float(edge(z + long * 0.6))
        p = np.array([[0, a - sign * 0.004, z], [0, b - sign * 0.004, z + long * 0.6], [0, b + sign * high, z + long * (0.6 + 0.6 * lean)]])
        for side in (1, -1):
            self.add(p + [side * 0.0012, 0, 0], np.tile([side, 0, 0.0], (3, 1)), paint, 0.5, 0.5, [(0, 1, 2)])

    def ball(self, at, size, paint, turn=None, sides=10, rows=6, both=False, half=False, way=None):
        """A small egg in one paint: a nostril, a knob, a tooth, a lamp."""
        r = np.full(3, size, F) if np.isscalar(size) else np.asarray(size, F)
        v = np.linspace(0, PI * (0.5 if half else 1.0), rows)
        a = np.arange(sides) / sides * 2 * PI
        d = np.stack([np.sin(v)[:, None] * np.cos(a), np.cos(v)[:, None] * np.ones(sides), np.sin(v)[:, None] * np.sin(a)], -1)
        m = np.eye(3) if turn is None else _turned(turn)
        p = (d * r) @ m.T + np.asarray(at, F)
        n = unit(d / r) @ m.T
        w = t = None
        if way is None:
            w, t = self.swim(np.tile(np.asarray(at, F), (p.reshape(-1, 3).shape[0], 1)))
        else:
            w, t = way(p.reshape(-1, 3))
        self.add(p, n, paint, 0.5, 0.5, self.sheet(rows, sides, True), w, t, both=both)

    def lathe(self, at, ahead, line, paint, sides=10, both=False, up=(0, 1, 0)):
        """Something turned round the way `ahead` from `at`: line = (how far along, how wide) points."""
        ahead = unit(np.asarray(ahead, F))
        u = np.asarray(up, F)
        s = unit(np.cross(ahead, u if abs(ahead @ u) < 0.95 else np.array([1.0, 0, 0])))
        o = np.cross(s, ahead)
        a = np.arange(sides) / sides * 2 * PI
        prof = np.asarray(line, F)
        g = np.gradient(prof, axis=0)
        p = np.asarray(at, F) + prof[:, 0][:, None, None] * ahead + prof[:, 1][:, None, None] * (np.cos(a)[None, :, None] * s + np.sin(a)[None, :, None] * o)
        n = g[:, 0][:, None, None] * (np.cos(a)[None, :, None] * s + np.sin(a)[None, :, None] * o) - g[:, 1][:, None, None] * ahead
        n = unit(n)
        w, t = self.swim(np.tile(np.asarray(at, F), (p.reshape(-1, 3).shape[0], 1)))
        self.add(p, n, paint, 0.5, 0.5, self.sheet(len(prof), sides, True), w, t, both=both)

    # ---- paint

    def paint(self, name, where, on="body", how="add"):
        """Lays the paint `name` where the function `where` says so. It is given everything that is known of
        each dot: s.x, s.y, s.z its place; on the body s.t, s.a (0 the back .. pi) and s.round (how far round from the back);
        on a fin s.q (front to back), s.r (root to edge), s.ray (0 on a ray .. 0.5 between), s.number;
        on an eye s.ex (to the nose), s.ey, s.er. how: "add" it, or "cut" it away again. on: "body", "tail body", or "*"."""
        parts = list(self.parts) if on == "*" else on.split()
        for part in parts:
            chart = self.parts[part]
            s = _Seen(chart.dots)
            mask = np.broadcast_to(np.asarray(where(s) if callable(where) else where, bool), next(iter(chart.dots.values())).shape[:2])
            old = chart.fields.get(name)
            if how == "cut":
                chart.fields[name] = old & ~mask if old is not None else None
            else:
                chart.fields[name] = mask.copy() if old is None else old | mask

    def stroke(self, name, line, thick, thin=None, on="body", how="add", axis=("z", "y"), only=None):
        """A brush stroke along the points (z, y) as seen from the side, `thick` in the middle and `thin` at its ends.
        axis: ("z", "x") seen from above, ("x", "y") from the front."""
        thin = thick if thin is None else thin

        def where(s):
            far, along = near_line(getattr(s, axis[0]), getattr(s, axis[1]), line)
            ok = far < thin + (thick - thin) * np.sin(np.clip(along, 0, 1) * PI) ** 0.6
            return ok & only(s) if only else ok
        self.paint(name, where, on, how)

    def star(self, name, z, y, size, on="body", tips=5, deep=0.45, turn=0.0, axis=("z", "y")):
        """A star."""
        def where(s):
            a, b = getattr(s, axis[0]) - z, getattr(s, axis[1]) - y
            k = np.mod(np.arctan2(a, b) + turn, 2 * PI / tips) * tips / (2 * PI)
            return np.hypot(a, b) < size * (deep + (1 - deep) * np.abs(k - 0.5) * 2)
        self.paint(name, where, on)

    # ---- what most fish have in common

    def zones(self, back=None, belly=None, soft=0.012, on=None, lumps=16, names=("back", "belly"), seed=1):
        """A dark back above and a pale belly below two lines: (z, y) points. `soft`: how much the brush shook."""
        on = on or " ".join(["body"] + (["tail"] if "tail" in self.parts else []))
        if back is not None:
            line = through(back)
            self.paint(names[0], lambda s: s.y > line(s.z) + soft * noise(s.p, lumps, seed), on)
        if belly is not None:
            under = through(belly)
            self.paint(names[1], lambda s: s.y < under(s.z) + soft * 0.7 * noise(s.p, lumps, seed + 1), on)

    def fins(self, parts, name="fin", root=0.07, sides=0.16, rays=True, thick=0.15, wave=0.03):
        """Paints whole fins, with their rays. On the tail the skin of the body reaches out a little (paint its back
        and belly on "tail" too, before this)."""
        near = lambda s: s.r < root + sides * np.abs(s.q - 0.5) * 2 + wave * np.cos(s.k * 2 * PI)
        for part in parts.split():
            if part.startswith("tail"):
                for other in list(self.parts[part].fields):
                    self.paint(other, lambda s: ~near(s), on=part, how="cut")
                self.paint(name, lambda s: ~near(s), on=part)
                if rays:
                    self.rays(part, start=root + sides * 0.6 + 0.08, thick=thick)
            else:
                self.paint(name, True, on=part)
                if rays:
                    self.rays(part, thick=thick)

    def rays(self, on, name="tone", thick=0.15, start=0.10, end=0.94, every=1):
        """Fine lines along the rays of fins."""
        self.paint(name, lambda s: (s.ray < thick * (1.15 - s.r)) & (s.r > start) & (s.r < end) & (s.number % every == 0), on)

    def scales(self, name="tone", long=0.034, high=0.036, start=None, end=None, thick=0.0028, where=None, big=0.66, on="body"):
        """Rows of round scales: `long` and `high` is how far one is from the next. where: a function that says where they show."""
        a = (self.gill[0] if self.gill else 0.2) if start is None else start
        b = self.stem if end is None else end

        def lines(s):
            v = s.round / high
            u = (s.z - a) / long
            best = np.full(u.shape, 1e9)
            edge = np.zeros(u.shape, bool)
            # Each scale lies over the one behind it.
            row0 = np.floor(v)
            for dr in (0, 1, -1):
                row = row0 + dr
                shift = 0.5 * (np.mod(row, 2))
                col0 = np.floor(u - shift)
                for dc in (-1, 0, 1):
                    col = col0 + dc
                    du = (u - shift - col) / big / 1.35
                    dv = (v - row - 0.0) / big / 1.05
                    r = np.hypot(du, dv)
                    inside = r < 1
                    key = np.where(inside, col + shift, 1e9)
                    first = key < best
                    best = np.where(first, key, best)
                    edge = np.where(first, (1 - r) * big * min(long, high) < thick, edge)
            ok = (s.z > a) & (s.z < b) & edge
            return ok & where(s) if where is not None else ok
        self.paint(name, lines, on)

    def face(self, mouth=None, thick=0.0030, thin=0.0014, gill=(0.22, 0.88), gill_thick=0.0030, pupil=0.62, iris="iris", ink="ink", light="light",
             nostril=None, lid=None, lid_paint=None, on="eye", glint=0.21, ring=(0.97, 1.09), slit=1.0):
        """Eyes, the edge of the gill cover and the mouth. mouth: (z, y) points from its middle to its corner.
        lid: how far down the upper lid hangs (1 wide open .. -1 shut), in the paint `lid_paint` (None: the bare skin)."""
        shines = lambda s: (np.hypot(s.ex - 0.24, s.ey - 0.30) < glint) | (np.hypot(s.ex + 0.24, s.ey + 0.28) < glint * 0.45)
        if on in self.parts:
            self.paint(iris, lambda s: s.er < 1.0, on=on)
            self.paint(ink, lambda s: np.hypot(s.ex / slit, s.ey) < pupil, on=on)
            self.paint(light, shines, on=on)
            if lid is not None:
                edge = lambda s: lid - 0.10 * s.ex**2 * 2
                over = lambda s: (s.ey > edge(s)) & (s.er < 1.03)
                for name in list(self.parts[on].fields):
                    self.paint(name, over, on=on, how="cut")
                if lid_paint:
                    self.paint(lid_paint, over, on=on)
                self.paint(ink, lambda s: (np.abs(s.ey - edge(s)) < 0.075) & (s.er < 1.03), on=on)
            self.paint(ink, lambda s: (s.er > ring[0]) & (s.er < ring[1]), on=on)
        if self.gill and gill:
            g, (a, b) = self.gill[0], gill
            self.paint(ink, lambda s: (np.abs(s.t - g - 0.001) < gill_thick * np.sin(np.clip((s.a / PI - a) / (b - a), 0, 1) * PI) ** 0.5) & (s.a / PI > a) & (s.a / PI < b))
        if mouth is not None:
            c = curve(np.asarray(mouth, F))(np.linspace(0, 1, 14))
            self.stroke(ink, c, thick, thin)
            self.marks.setdefault("mouth", [0.0, float(mouth[0][1]), max(0.0, float(mouth[0][0]))])
        if nostril is not None:
            self.paint(ink, lambda s: ((s.z - nostril[0]) / 0.0045) ** 2 + ((s.y - nostril[1]) / 0.0032) ** 2 < 1)

    def blush(self, z, y, size=0.022, name="blush", high=0.7):
        """A rosy cheek."""
        self.paint(name, lambda s: ((s.z - z) / size) ** 2 + ((s.y - y) / (size * high)) ** 2 < 1)

    def marbled(self, name, much=14, over=0.18, seed=1, on="body", where=None, stretch=(1.0, 1.0, 1.0), rough=0.35):
        """Clouds of another colour, as on a stone: `much` of them in its length; over: -1 everywhere .. 1 nowhere."""
        def f(s):
            p = s.p * np.asarray(stretch, F)
            m = noise(p, much, seed) + rough * noise(p, much * 2.7, seed + 1)
            return (m > over) & (where(s) if where is not None else True)
        self.paint(name, f, on)

    def asleep(self, on="eye", ink="ink"):
        """A closed eye with lashes."""
        self.paint(ink, lambda s: (np.abs(np.hypot(s.ex, s.ey - 0.30) - 0.72) < 0.085) & (s.ey < 0.06), on=on)
        for a in (-0.75, 0.0, 0.75):
            c, d = np.sin(a), -np.cos(a)
            self.paint(ink, lambda s: near_line(s.ex, s.ey, [(c * 0.70, 0.30 + d * 0.70), (c * 1.02, 0.30 + d * 1.02)])[0] < 0.055, on=on)

    def lashes(self, on="eye", ink="ink", many=3):
        """Long lashes at the back of the eye."""
        for a in np.linspace(0.42, 1.25, many):
            c, d = -np.cos(a), np.sin(a)
            self.paint(ink, lambda s: near_line(s.ex, s.ey, [(c * 1.0, d * 1.0), (c * 1.42 - 0.04, d * 1.42 + 0.03)])[0] < 0.075 * np.clip(1.75 - s.er, 0.2, 1), on=on)

    def side_line(self, points, thick=0.0018, name="tone", dash=0.0):
        """The line along the side of a fish, with which it feels the water move. dash: how long its pieces are."""
        c = curve(np.asarray(points, F))(np.linspace(0, 1, 20))

        def where(s):
            far, _ = near_line(s.z, s.y, c)
            line = far < thick
            return line & (np.mod(s.z, dash) < dash * 0.62) if dash else line
        self.paint(name, where)

    def crosses(self, name, places, size=0.012, thick=0.0022, on="body"):
        """Little black crosses, as the salmon has: (z, y) places."""
        def where(s):
            inside = np.zeros(s.z.shape, bool)
            for i, (z, y) in enumerate(places):
                for lean in (0.7, 2.3):
                    lean += 0.5 * np.sin(i * 2.4)
                    c, d = np.cos(lean) * size, np.sin(lean) * size
                    far, _ = near_line(s.z, s.y, [(z - c, y - d), (z + c, y + d)])
                    inside |= far < thick
            return inside
        self.paint(name, where, on)

    def strewn(self, count, apart, where, seed=1):
        """`count` (z, y) places at least `apart` from each other, where `where(z, y)` allows it."""
        rng = np.random.default_rng(seed)
        found = []
        for _ in range(5000):
            z, y = rng.uniform(0, 1), rng.uniform(-0.3, 0.3)
            if where(z, y) and all(np.hypot(z - a, y - b) > apart for a, b in found):
                found.append((z, y))
                if len(found) == count:
                    break
        return found

    def spots(self, name, count, size, where, seed=1, on="body", apart=1.0, squash=1.0, jitter=0.25, ring=None, axis="y", only=None):
        """Round spots strewn about where `where(z, y)` allows it. size: (smallest, biggest); ring: (paint, how wide) a halo round each.
        axis: "x" for a flat fish seen from above; only: a function of the dots that must be true too."""
        rng = np.random.default_rng(seed)
        z0, z1 = 0.0, 1.0
        chosen = []
        tries = 0
        while len(chosen) < count and tries < 6000:
            tries += 1
            z = rng.uniform(z0, z1)
            y = rng.uniform(-0.4, 0.4)
            r = rng.uniform(*size)
            if not where(z, y):
                continue
            if all(np.hypot(z - c[0], (y - c[1])) > (r + c[2]) * (1 + 0.6 * apart) for c in chosen):
                chosen.append((z, y, r, rng.uniform(0, 100)))

        def blobs(grow):
            def f(s):
                inside = np.zeros(s.z.shape, bool)
                up = getattr(s, axis)
                for z, y, r, k in chosen:
                    near = np.hypot(s.z - z, (up - y) / squash)
                    close = near < (r + grow) * 1.6
                    if close.any():
                        wob = 1 + jitter * noise(np.stack([s.z, up], -1) + k, 0.7 / max(r, 1e-4), 5)
                        inside |= near < (r + grow) * wob
                return inside & only(s) if only else inside
            return f
        if ring:
            self.paint(ring[0], blobs(ring[1]), on)
        self.paint(name, blobs(0.0), on)
        return chosen

    def gloss(self, points, thick=0.006, pieces=((0, 0.62), (0.67, 0.74), (0.79, 1)), name="gloss", on="body"):
        """The light on a wet back, as brush strokes along (z, y) points: `pieces` of the way, 0..1."""
        c = curve(np.asarray(points, F))(np.linspace(0, 1, 24))

        def where(s):
            far, along = near_line(s.z, s.y, c)
            line = np.zeros(far.shape, bool)
            for a, b in pieces:
                line |= far < thick * np.sin(np.clip((along - a) / (b - a), 0, 1) * PI) ** 0.5 - 1e-6
            return line
        self.paint(name, where, on)

    # ---- saving

    def _warped(self, p, n, swing):
        """Moves the points as self.warp says, and turns their normals and ways with them."""
        e = 1e-4
        q = self.warp(p)
        turn = np.stack([(self.warp(p + e * axis) - q) / e for axis in np.eye(3)], -1)
        back = np.linalg.pinv(turn)
        return q, unit(np.einsum("nji,nj->ni", back, n)), np.einsum("nij,nj->ni", turn, swing)

    def _join(self):
        """Every part finds its place in the picture."""
        swatches = _Part("swatches", 6 * len(self.paints), 6)
        swatches.dots["x"] = swatches.grid()[0]
        self.parts["swatches"] = swatches
        names = list(self.paints)
        for i, name in enumerate(names):
            if i:
                u = swatches.grid()[0] * len(names)
                swatches.fields[name] = np.floor(np.clip(u, 0, len(names) - 1e-6)).astype(int) == i
        order = sorted(self.parts.values(), key=lambda c: (-(c.high), -c.wide))
        size = self.size
        shelves = []
        y = 0
        for c in order:
            w, h = c.wide + 2 * MARGIN, c.high + 2 * MARGIN
            if w > size:
                raise ValueError("%s: %s is too wide for the picture" % (self.name, c.name))
            for shelf in shelves:
                if shelf[2] + w <= size and h <= shelf[1]:
                    c.at = (shelf[2], shelf[0])
                    shelf[2] += w
                    break
            else:
                shelves.append([y, h, w])
                c.at = (0, y)
                y += h
        return size, int(np.ceil(y / 8) * 8)

    def save(self):
        wide, high = self._join()
        names = list(self.paints)
        many = max(1, (len(names) + 2) // 4)
        pages = np.zeros((many, high, wide, 4), np.uint8)
        for c in self.parts.values():
            x, y = c.at
            for i, name in enumerate(names[1:]):
                mask = c.fields.get(name)
                if mask is None or not mask.any():
                    continue
                d = _apart(mask) / FINE
                h, w = d.shape
                d = d.reshape(h // FINE, FINE, w // FINE, FINE).mean(axis=(1, 3))
                pages[i // 4, y:y + h // FINE, x:x + w // FINE, i % 4] = np.clip(np.round((d / (2 * FAR) + 0.5) * 255), 0, 255).astype(np.uint8)
        picture = np.concatenate(pages)
        points, normals, uvs, ways, corners = [], [], [], [], []
        first = 0
        size = np.array([wide, high], F)
        for p, n, part, u, v, c, swing, moment, slow in self.meshes:
            if self.warp:
                p, n, swing = self._warped(p, n, swing)
            if part in self.parts:
                chart = self.parts[part]
                at = np.stack([chart.at[0] + MARGIN + u * chart.wide, chart.at[1] + MARGIN + v * chart.high], 1)
            else:
                chart = self.parts["swatches"]
                at = np.tile([chart.at[0] + MARGIN + 6 * names.index(part) + 3.0, chart.at[1] + MARGIN + 3.0], (len(p), 1))
            points.append(p - np.array([0, self.mid, self.middle]))
            normals.append(unit(n))
            uvs.append(at / size)
            way = np.round(np.clip(swing / SWING, -1, 1) * 127) + 127
            when = 0.76 + 0.24 * ((moment / (2 * PI)) % 1.0) if slow else 0.75 * np.clip(moment / (4 * PI), 0, 1)
            ways.append(np.column_stack([way, np.round(when * 255)]).astype(np.uint8))
            corners.append(c + first)
            first += len(p)
        points, normals, uvs, ways, corners = (np.concatenate(k) for k in (points, normals, uvs, ways, corners))
        if self.fit:
            points = points / self.fit
            self.marks = {k: [c / self.fit for c in (v[0], v[1] - self.mid, v[2] - self.middle)] for k, v in self.marks.items()}
            self.marks = {k: [v[0], v[1] + self.mid, v[2] + self.middle] for k, v in self.marks.items()}
        if self.warp:
            self.marks = {k: self.warp(np.array([v], F))[0] for k, v in self.marks.items()}
        marks = {k: [round(float(v[0]), 4), round(float(v[1] - self.mid), 4), round(float(v[2] - self.middle), 4)] for k, v in self.marks.items()}
        low, big = points.min(axis=0), points.max(axis=0)
        if hasattr(self, "top") and "girth" not in self.__dict__:
            z = np.linspace(0.05, self.stem, 80)
            self.girth = [float(np.max(self.top(z) - self.low(z))), float(np.max(self.wide(z)) * 2)]
        head = {
            "name": self.name, "picture": [wide, high * many], "pages": many,
            "paints": [[n, self.paints[n][0], self.paints[n][1], sum(KINDS[w] for w in self.paints[n][2:])] for n in names], "marks": marks,
            "points": len(points), "corners": len(corners), "long": self.long, "far": FAR,
            "girth": [round(float(v), 4) for v in getattr(self, "girth", [big[1] - low[1], big[0] - low[0]])],
            "box": [[round(float(v), 4) for v in low], [round(float(v), 4) for v in big]],
        }
        os.makedirs(RAW, exist_ok=True)
        with open(os.path.join(RAW, self.name + ".clay"), "wb") as f:
            text = json.dumps(head).encode()
            f.write(struct.pack("<i", len(text)) + text)
            f.write(np.round(points, 5).astype("<f4").tobytes() + np.round(normals, 4).astype("<f4").tobytes() + np.round(uvs, 5).astype("<f4").tobytes())
            # Godot wants the corners the other way round.
            f.write(ways.tobytes() + corners[:, ::-1].astype("<i4").tobytes() + picture.tobytes())
        print("%-22s %5d points %5d triangles, picture %d x %d" % (self.name, len(points), len(corners), wide, high * many))
        return self


class _Seen:
    """What is known of the dots, as s.name."""

    def __init__(self, dots):
        self.__dict__.update(dots)


def _turned(turn):
    x, y, z = np.radians(turn)
    cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return ry @ rx @ rz


def paints(side, back, belly, fin, *patterns, iris=("f2a53c", "c67c22"), **more):
    """The paints that nearly every fish has, in the right order: `patterns` are (name, lit, shade ...) between
    the belly and the lines; `more` replaces any of them or lies between the fins and the back."""
    p = {"side": side, "fin": fin}
    p.update({k: v for k, v in more.items() if k not in ("tone", "gloss", "ink", "light")})
    p["back"], p["belly"] = back, belly
    for name, *look in patterns:
        p[name] = tuple(look)
    p["tone"] = more.get("tone", ("5d5552", "5d5552", "tone"))
    p["gloss"] = more.get("gloss", ("a5a29a", "8d8a84", "tone"))
    p["iris"], p["ink"], p["light"] = iris, more.get("ink", ("38231b", "261712")), more.get("light", ("fff9ea", "f3e6cc"))
    return p


def puffs(circles, start, end, below=False, many=26):
    """The outline of a heap of balls: (z, y, r) circles; points for body()."""
    z = np.linspace(start, end, many)
    sign = -1 if below else 1
    y = np.max([np.where(np.abs(z - a) < r, sign * b + np.sqrt(np.maximum(r * r - (z - a) ** 2, 0)), -1) for a, b, r in circles], axis=0)
    return [(float(a), float(sign * b)) for a, b in zip(z, y) if b > -0.9]


def shelf():
    """A dictionary of models, and the word that puts a function (named after its fish) into it."""
    models = {}

    def kind(make):
        models["fish_" + make.__name__.strip("_")] = make
        return make
    return models, kind


MODELS = {}
