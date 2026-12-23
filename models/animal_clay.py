"""Clay for animals: what clay.py can do, and what a body with fur needs besides.

    from animal_clay import Beast
    m = Beast("fox", cell=0.008, tris=2600, paints={...})      at most seven paints
    m.bone(...)  m.ball(...)  m.rope(...)                      as in clay.py
    m.ear(...)   m.tuft(...)  m.paw(...)                       parts that every animal has
    m.eye(at, out, wide, high)                                 a painted eye (and its mirror picture)
    m.line([points], thick)                                    a thin ink line: a mouth, the gaps between toes
    m.dab(a, b, wide, paint="white")                           a spot or a stripe finer than the triangles

Three things are different from other clay:
- The borders between two paints are kept as distances, so they stay smooth lines when the skin has
  been thinned out, and beast.gdshader can make them wavy like the edges of a real coat.
- Each point knows how deep in a fold it is (the eighth paint): there the shade begins earlier.
- Eyes, ink lines and dabs are not shapes but numbers in the model's marks. The shader paints them on the skin by the
  place where it was while the animal stood still, so they are sharp from near and move with the skin.

The names of the bones that scripts/critters/four_legs.gd looks for:
    hips, loin, waist, chest       the back, from the tail forward (loin may be missing)
    neck, neck2, head, jaw         (neck2 may be missing)
    ear_l, ear_r, ear2_l, ear2_r   (the tips of long ears may be missing)
    arm_, fore_, hand_, toe_       the front legs (+ l or r): shoulder, elbow, wrist, and the last joint of a hoofed foot
    thigh_, shin_, foot_, claw_    the hind legs: hip, knee, heel, and the last joint
    tail, tail2, tail3 ...         as many as there are
l is x < 0. All else hangs on these. A model stands on straight legs with its head up. Marks: "mouth" (what
touches the grass when it eats), "top" (the top of its head); paw() makes "sole_" + the bone of the foot."""
import json
import os
import struct

import numpy as np

from clay import F, RAW, Model, curve

MODELS = {}


def unit(v):
    v = np.asarray(v, F)
    return v / max(float(np.linalg.norm(v)), 1e-9)


class Part:
    """A part with measures of its own: h = Part((0, .6, -.3), 1.2, tip=8); h(.05, .01, -.08) is a place on the model, counted from
    the part's middle in its own size; h.r(.05) a length in its size. tip: how much it is tipped back about x (degrees)."""

    def __init__(self, at, size=1.0, tip=0.0):
        self.at, self.size, self.tip = np.asarray(at, F), size, tip
        self.c, self.s = np.cos(np.radians(tip)), np.sin(np.radians(tip))

    def __call__(self, x, y, z):
        return tuple(float(v) for v in self.at + self.size * np.array([x, y * self.c - z * self.s, y * self.s + z * self.c], F))

    def r(self, *v):
        return v[0] * self.size if len(v) == 1 else tuple(a * self.size for a in v)

    def way(self, x, y, z):
        return (x, y * self.c - z * self.s, y * self.s + z * self.c)


class Beast(Model):
    def __init__(self, name, cell=0.008, tris=2600, paints=None, tie=0.018, ramp=None, folds=0.05):
        """ramp: how far from a border its distance is still known (about the size of the triangles that are
        left); folds: how far out of the skin it is felt whether something is near (metres)."""
        super().__init__(name, cell, tris, paints, tie)
        if len(self.paints) > 7:
            raise ValueError("%s: seven paints at most, the eighth is for the folds" % name)
        self.ramp = ramp or cell * 2.6
        self.folds = folds
        self.marks["lines"] = []

    # ---- finding the skin

    def _shape_at(self, p):
        """The same as in clay.py, but each lump is only felt near itself: several times quicker."""
        d = np.full(len(p), 1e3, F)
        for l in self.lumps:
            if l.how == "paint":
                continue
            k = max(l.melt, 1e-5)
            if l.how == "cut":
                e = l.far(p).astype(F)
                h = np.maximum(k - np.abs(-d - e), 0.0) / k
                d = np.maximum(d, -e) + h * h * k * 0.25
                continue
            off = np.maximum(np.maximum(l.low - p, p - l.high), 0.0)
            e = np.sqrt((off * off).sum(axis=1))
            near = e < 0.045 + k
            if near.any():
                e = e.astype(F)
                e[near] = l.far(p[near])
                e[~near] = np.maximum(e[~near], 0.045 + k)
            h = np.maximum(k - np.abs(d - e), 0.0) / k
            d = np.minimum(d, e) - h * h * k * 0.25
        return d

    def on_skin(self, at, way=None):
        """The place on the skin nearest to `at`; with `way`, the one that is met when coming from there against it."""
        p = np.asarray([at], F)
        if way is not None:
            w = unit(way)
            p = p + w * 0.25
            for _ in range(160):
                d = float(self._shape_at(p)[0])
                if d < 0.0002:
                    break
                p = p - w * max(d * 0.8, 0.0004)
            return p[0]
        for _ in range(12):
            p = p - self._out(p, self.cell * 0.4) * self._shape_at(p)[:, None]
        return p[0]

    def out_at(self, at):
        return self._out(np.asarray([at], F), self.cell * 0.8)[0]

    # ---- parts

    def tuft(self, at, to, thick, paint, bone, melt=0.012, bend=None):
        """A lock of fur that ends in a point."""
        points = [at, to] if bend is None else [at, bend, to]
        line = curve(np.column_stack([np.asarray(points, F), np.linspace(thick, thick * 0.12, len(points))]), 4)
        for i in range(len(line) - 1):
            self.roll(line[i][:3], line[i + 1][:3], float(line[i][3]), float(max(line[i + 1][3], 0.001)), paint, bone, melt if i == 0 else min(melt, 0.005))

    def ear(self, base, tip, wide, front, paint, inner, bone, thick=0.006, cup=0.35, shape="point", bones=None,
            rim=0.70, bend=0.0, rows=8, close=0.0):
        """A leaf of skin from `base` to `tip`, `wide` metres from its middle to its edge where it is widest, its hollow side
        toward `front`; exact, so that its outline is smooth from near. shape: "point" (fox), "leaf" (rabbit, deer), "round"
        (bear, mouse). bones: a pair for a long ear, the second moves the tip. bend: how far its middle bows backward (metres).
        close: how much its edges are rolled together at the root (0 to 1). What is painted over it with how="paint" shows on it too."""
        base, tip = np.asarray(base, F), np.asarray(tip, F)
        long = float(np.linalg.norm(tip - base))
        up = (tip - base) / long
        f = np.asarray(front, F)
        f = unit(f - up * float(f @ up))
        s = np.cross(up, f)

        def half(t):
            if shape == "point":
                return wide * min(1.0, 0.82 + t * 1.1) * max(1.0 - max(t - 0.16, 0.0) / 0.84, 0.0) ** 0.80
            if shape == "leaf":
                return wide * max(np.sin(np.pi * (0.12 + 0.88 * t) ** 1.15), 0.0) ** 0.70
            return wide * max(1.0 - ((t - 0.42) / 0.58) ** 2, 0.0) ** 0.5
        across = np.array([-1.0, -0.86, -0.5, 0.0, 0.5, 0.86, 1.0])
        ts = [i / rows for i in range(rows)] + [0.975 if shape == "point" else 0.985]
        names = list(self.paints)
        points, normals, colors, pulls = [], [], [], []

        def add(p, n, much, t):
            c = np.zeros(8, F)
            c[names.index(paint)] = 1.0 if inner is None else 1.0 - much
            if inner is not None:
                c[names.index(inner)] = much
            points.append(p), normals.append(unit(n)), colors.append(c / c.max())
            pulls.append(0.0 if not bones else float(np.clip((t - 0.30) / 0.36, 0.0, 1.0)))
        for face in (1.0, -1.0):
            for t in ts:
                w = half(t)
                fat = thick * (1.0 - 0.55 * t)
                roll = cup * (1.0 + close * 2.0 * max(1.0 - t * 2.2, 0.0))
                for u in across:
                    edge = abs(u) ** 3
                    x = w * u * (1.0 - close * 0.35 * max(1.0 - t * 2.2, 0.0) * u * u)
                    z = roll * wide * (min(w / wide, 1.0) ** 0.5) * (u * u - 0.25) - bend * np.sin(np.pi * t) + face * fat * (1.0 - edge) * 0.5
                    slope = 2.0 * roll * u * wide / max(w, wide * 0.25)
                    n = f * face - s * slope * face + s * u * edge * 0.9 + up * (0.0 if t < 0.9 else 0.4)
                    inside = min((rim - abs(u)) * w, (t - 0.03) * long, (0.93 - t) * long)
                    add(base + up * (t * long) + s * x + f * z, n, float(np.clip(0.5 + inside / (2.0 * self.ramp), 0.0, 1.0)) if face > 0 else 0.0, t)
        k, r = len(across), len(ts)
        corners = []
        for side in (0, 1):
            for j in range(r - 1):
                for i in range(k - 1):
                    a = side * r * k + j * k + i
                    corners += [(a, a + 1, a + k), (a + 1, a + k + 1, a + k)]
        top = len(points)
        add(tip - f * (cup * wide * 0.1), up, 0.0, 1.0)
        for side in (0, 1):
            a = side * r * k + (r - 1) * k
            corners += [(a + i, a + i + 1, top) for i in range(k - 1)]
        points, normals = np.array(points, F), np.array(normals, F)
        self.exact(points, normals, np.array(corners, np.int32), self._over(points, np.array(colors, F)), bones or (bone, bone), np.array(pulls, F))

    def exact(self, points, normals, corners, colors, bones, along):
        """Any little shape of your own: colors is one row of eight for each point, bones a list, `along` which of them each point
        follows (0.4: six parts the first and four parts the second)."""
        self.extra.append([points, normals, corners, colors, bones, along])

    def shine(self, at, size, bone="head", way=(0, .35, -1)):
        """The light on a wet nose, lying on the skin at `at`. The paint is called "shine"."""
        p = self.on_skin(at, way)
        self.bead(p - unit(way) * size * 0.25, (size, size * 0.55, size * 0.6), "shine", bone, sides=6)

    def whip(self, points, thick, paint, bones, sides=6, per=3):
        """A thin exact tail through `points`, one bone for each of them."""
        before = len(self.extra)
        self.tube(points, thick, paint, bones[0], sides, per)
        p, n, c = self.extra.pop(before)[:3]
        colors = np.zeros((len(p), 8), F)
        colors[:, list(self.paints).index(paint)] = 1.0
        rows = (len(points) - 1) * per + 1
        along = np.concatenate([np.repeat(np.arange(rows) / per, sides), [0.0, len(points) - 1.0]])
        self.exact(p, n, c, colors, bones, along)

    def quills(self, count, middle, where, long, thick, paint, tip, lean=(0, 0.1, 0.7), wild=0.18):
        """Spines on the skin round `middle`, wherever where(place, way out) says yes: little points with a pale tip."""
        names, rnd = list(self.paints), np.random.RandomState(7)
        c = np.asarray(middle, F)
        base, tipped = np.zeros(8, F), np.zeros(8, F)
        base[names.index(paint)], tipped[names.index(tip)] = 1.0, 1.0
        for i in range(count):
            y = 1.0 - 2.0 * (i + 0.5) / count
            a = i * 2.399963
            r = np.sqrt(1.0 - y * y)
            d = np.array([np.cos(a) * r, y, np.sin(a) * r], F)
            p = self.on_skin(c, d)
            n = self.out_at(p)
            if not where(p, n):
                continue
            way = unit(n + np.asarray(lean, F) + rnd.normal(size=3) * wild)
            side = unit(np.cross(way, (0.3, 0.2, 1.0) if abs(way[2]) < 0.8 else (1.0, 0.1, 0.0)))
            other = np.cross(way, side)
            big = 1.0 + rnd.uniform(-0.15, 0.15)
            ring = [p - n * thick * 0.5 + (side * np.cos(t) + other * np.sin(t)) * thick * big for t in (0.0, 2.094, 4.189)]
            points = np.array(ring + [p + way * long * big], F)
            normals = np.array([unit(n * 0.8 + unit(q - p) * 0.6) for q in ring] + [unit(n + way * 0.4)], F)
            bones, much = self._pulls(points[3:] * 0 + p)
            pair = [self.bones[int(bones[0][0])][0], self.bones[int(bones[0][1])][0]]
            share = float(much[0][1] / max(much[0][0] + much[0][1], 1e-6))
            self.exact(points, normals, np.array([(0, 1, 3), (1, 2, 3), (2, 0, 3)], np.int32), np.array([base] * 3 + [tipped], F), pair, np.full(4, share, F))

    def paw(self, at, wide, high, long, paint, bone, toes=3, melt=0.008, toe_paint=None, turn=0.0):
        """A soft foot that stands on the ground at `at` (x, z of its middle), its toes forward."""
        x, z = at
        s, c = np.sin(np.radians(turn)), np.cos(np.radians(turn))
        # Where it rolls over its toes when the heel lifts, and how high it is.
        self.marks["sole_" + bone] = [float(x - long * 0.62 * s), float(high), float(z - long * 0.62 * c)]
        self.ball((x, high * 0.92, z + long * 0.10), (wide * 0.94, high * 0.98, long * 0.80), paint, bone, melt, (0, turn, 0))
        for k in range(toes):
            a = 0.0 if toes == 1 else k / (toes - 1) * 2.0 - 1.0
            dx, dz = a * wide * 0.58, -long * (0.62 - 0.14 * a * a)
            self.ball((x + dx * c + dz * s, high * 0.70, z + dz * c - dx * s), (wide * (0.95 / toes + 0.12), high * 0.74, long * 0.42),
                      toe_paint or paint, bone, melt * 0.5, (0, turn, 0))
        # Flat soles.
        self._lump("cut", lambda p, x=x, z=z: np.maximum(p[:, 1], np.maximum(np.abs(p[:, 0] - x) - wide * 2.0, np.abs(p[:, 2] - z) - long * 2.4)),
                   (x, 0, z), (x, 0, z), None, None, 0.001)

    # ---- what the shader paints

    def eye(self, at, out, wide, high, tilt=0.0, both_same=1.0):
        """Eyes: `at` is near the middle of the right one (x > 0), looking toward `out`; half its width and height; tilt
        lifts the outer corner (radians). both_same: 1 if both have their shine on the same side, 0 if as in a mirror."""
        o = unit(out)
        place = self.on_skin(at, o)
        side = unit((-o[2], 0.0, o[0]))              # toward the outer corner
        up = unit(np.cross(side, o))
        s, c = np.sin(tilt), np.cos(tilt)
        side, up = side * c + up * s, up * c - side * s
        self.marks["eye"] = [float(v) for v in (*place, wide, *o, high, *side, both_same, *up)]
        return place

    def line(self, points, thick=0.0011, way=None, end=None, low=False, per=1):
        """An ink line over the skin through `points` (x >= 0; its mirror picture is drawn as well). `end`: how thick it is at
        its end. Lines on the feet (low=True) are kept apart from those on the face."""
        p = np.asarray(points, F)
        if per > 1:
            p = curve(p, per)
        on = [self.on_skin(q, way) for q in p]
        n = len(on)
        for i in range(n - 1):
            a = thick if end is None else thick + (end - thick) * i / (n - 1)
            b = thick if end is None else thick + (end - thick) * (i + 1) / (n - 1)
            self.marks["lines"].append([float(v) for v in (*on[i], a, *on[i + 1], b)] + [1.0 if low else 0.0])

    def dab(self, a, b=None, wide=0.02, end=None, paint="", way=None):
        """A dab of coat paint finer than the triangles are: a spot at `a`, or a stroke from `a` to `b` (a list: through all of them).
        `wide`: from its middle to its edge, `end`: the same at its other end. Mirrored; at most twenty."""
        points = [self.on_skin(p, way) for p in ([a] if b is None else [a, *b] if isinstance(b, list) else [a, b])]
        if len(points) == 1:
            points = points * 2
        end = wide if end is None else end
        number = list(self.paints).index(paint)
        for i in range(len(points) - 1):
            r = [wide + (end - wide) * k / (len(points) - 1) for k in (i, i + 1)]
            self.marks.setdefault("dabs", []).extend([float(v) for v in (*points[i], r[0], *points[i + 1], number + r[1])])

    def toes(self, at, wide, high, long, count=2, thick=0.0010, turn=0.0):
        """The gaps between the toes of a paw() with the same measures (only of the right foot: the other is its mirror)."""
        x, z = at
        s, c = np.sin(np.radians(turn)), np.cos(np.radians(turn))
        for k in range(count):
            a = (k + 0.5) / count * 2.0 - 1.0 if count > 1 else 0.0
            a = a * (0.62 if count == 2 else 0.80)
            points = []
            for fz, y in ((-0.42, 1.8), (-0.86, 1.05), (-1.12, 0.28)):
                dx, dz = a * wide * 0.62, fz * long
                points.append((x + dx * c + dz * s, high * y, z + dz * c - dx * s))
            self.line(points, thick * 0.6, end=thick, low=True)

    def save(self):
        lines = self.marks["lines"]
        lines.sort(key=lambda l: l[8])
        low = [max(l[1], l[5]) for l in lines if l[8] > 0.5]
        self.marks["lines"] = [v for l in lines for v in l[:8]]
        self.marks["line_count"] = [len(lines) - len(low), len(lines), max(low) + 0.004 if low else -1.0]
        self.marks["ramp"] = [self.ramp, 0, 0]
        # How far under each joint of the back the belly is: that is how high it is when the animal lies down.
        for name, _, at in self.bones:
            if name in ("hips", "loin", "waist", "chest"):
                skin = self.on_skin((at[0], 0.0, at[2]), (0, -1, 0))
                self.marks["under_" + name] = [0.0, float(at[1] - skin[1]), 0.0]
            elif name.startswith("tail"):
                # How thick the tail is there: so high it lies on the ground.
                self.marks["under_" + name] = [0.0, max(-float(self._shape_at(np.asarray([at], F))[0]), 0.0), 0.0]
        return self._write()

    # ---- the colours of the skin, as distances

    def _over(self, p, w):
        """What is painted over the colours `w` at the points `p` (all paint that was given before now)."""
        names = list(self.paints)
        for l in self.lumps:
            if l.how != "paint":
                continue
            t = np.clip(0.5 - l.far(p) / (2.0 * self.ramp), 0.0, 1.0).astype(F)
            i = names.index(l.paint)
            w = w / np.maximum(w.max(axis=1, keepdims=True), 1e-6)
            own = w[:, i].copy()
            w = w * (1.0 - t)[:, None]
            w[:, i] = np.maximum(own * (1.0 - t), t)
        return w

    def _colors(self, p):
        names = list(self.paints)
        away = np.full((len(p), 8), 1e3, F)
        for l in self.lumps:
            if l.how == "add" and l.paint is not None:
                i = names.index(l.paint)
                away[:, i] = np.minimum(away[:, i], l.far(p))
        w = np.clip(1.0 - (away - away.min(axis=1, keepdims=True)) / (2.0 * self.ramp), 0.0, 1.0)
        w = self._over(p, w)
        # How deep in a fold: what comes near within a few centimetres in front of the skin.
        n = self._out(p, self.cell * 0.5)
        deep = np.zeros(len(p), F)
        for part, much in ((0.35, 0.40), (0.7, 0.35), (1.3, 0.25)):
            d = self.folds * part
            deep += much * np.clip(1.0 - self._shape_at(p + n * d) / d, 0.0, 1.0)
        w[:, 7] = np.clip(deep, 0.0, 1.0) * 0.4
        return w

    def _write(self):
        """The same file as clay.py makes, but the exact shapes may have several colours and bend."""
        points, normals, corners = self._skin()
        colors = self._colors(points)
        bones, weights = self._pulls(points)
        names, joints = list(self.paints), [b[0] for b in self.bones]
        parts, base = [], 0
        for one in self.extra:
            p, n, c, paint, bone = one[:5]
            if isinstance(paint, str):
                colour = np.zeros((len(p), 8), F)
                colour[:, names.index(paint)] = 1.0
            else:
                colour = paint
            row = np.array([joints.index(j) if j else 0 for j in (bone if isinstance(bone, (list, tuple)) else [bone])])
            along = np.clip(one[5] if len(one) > 5 else np.zeros(len(p), F), 0.0, len(row) - 1.0)
            low = np.minimum(along.astype(int), max(len(row) - 2, 0))
            b, w = np.zeros((len(p), 4), np.int32), np.zeros((len(p), 4), F)
            b[:, 0], w[:, 0] = row[low], 1.0 - (along - low)
            b[:, 1], w[:, 1] = row[np.minimum(low + 1, len(row) - 1)], along - low
            parts.append([p, n, self._outside(p, n, c) + base, colour, b, w])
            base += len(p)
        corners = self._outside(points, normals, corners)
        head = {"name": self.name, "tris": self.tris, "paints": [[n, *self.paints[n]] for n in names], "bones": self.bones, "marks": self.marks,
                "skin": [len(points), len(corners)], "extra": [base, int(sum(len(p[2]) for p in parts))]}
        os.makedirs(RAW, exist_ok=True)
        with open(os.path.join(RAW, self.name + ".clay"), "wb") as f:
            text = json.dumps(head).encode()
            f.write(struct.pack("<i", len(text)) + text)
            more = [np.concatenate([p[i] for p in parts]) for i in range(6)] if parts else [points[:0], normals[:0], corners[:0], colors[:0], bones[:0], weights[:0]]
            for p, n, c, col, b, w in ((points, normals, corners, colors, bones, weights), more):
                f.write(p.astype("<f4").tobytes() + n.astype("<f4").tobytes() + c[:, ::-1].astype("<i4").tobytes())
                f.write((np.clip(col, 0, 1) * 255).round().astype(np.uint8).tobytes() + b.astype("<i4").tobytes() + w.astype("<f4").tobytes())
        print("%-22s %6d points %6d triangles before thinning, %d more" % (self.name, len(points), len(corners), head["extra"][1]))
        return self

    @staticmethod
    def _outside(points, normals, corners):
        """Corners that go round so that the outside shows."""
        a = points[corners]
        face = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
        wrong = np.einsum("ij,ij->i", face, normals[corners].sum(axis=1)) < 0
        corners = corners.copy()
        corners[wrong] = corners[wrong][:, ::-1]
        return corners
