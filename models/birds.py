"""The birds. Each body is one skin of clay (clay.py) with what makes a bird on top of it:
bills, eyes with lids, thin legs with toes, a tail that opens to a fan, and wings that
exist twice: folded, lying close along the side of the body, and open, a fan of feathers.
scripts/critters/bird_body.gd moves them all, and shrinks away the wing that is not in use.

The bones every bird has: body (at its middle; all else hangs on it), head, jaw, lid_l, lid_r,
tail (and tail_l1, tail_l2, tail_r1, tail_r2, which fan it out), fold_l, fold_r (the folded wings),
wing_l, hand_l, wing_r, hand_r (the open ones), leg_l, shin_l, foot_l and the same with _r.
Long necks have neck1, neck2 ... between body and head, short ones only neck1 or none.

The marks: bill (its tip), look_l and look_r (which way each eye faces), top, back.
"l" is x below zero: the bird's own left as it looks along -Z.
"""
import json
import os
import struct

import numpy as np

from clay import Model, curve, turned, F, RAW

WHITE = ("fffbe8", "d6cdb4")
INK = ("33292c", "1f181d")


def unit(v):
    v = np.asarray(v, F)
    return v / max(float(np.linalg.norm(v)), 1e-9)


class Bird(Model):
    """ramp: how far (metres) one paint runs into the next in the numbers behind the skin. The border itself
    is always sharp; the wider the ramp, the smoother it stays when the skin is thinned out."""

    def __init__(self, name, cell, tris, paints, ramp=None, tie=0.018):
        super().__init__(name, cell, tris, paints, tie)
        self.ramp = ramp or cell * 7.0
        self.guides = []  # lumps that only the folded wings lean on

    # ---- paint

    def _colors(self, p):
        names = list(self.paints)
        away = np.full((len(p), 8), 1e3, F)
        for l in self.lumps:
            if l.how == "add" and l.paint is not None:
                i = names.index(l.paint)
                away[:, i] = np.minimum(away[:, i], l.far(p))
        w = np.clip(1.0 - (away - away.min(axis=1, keepdims=True)) / self.ramp, 0.0, 1.0)
        strokes = []  # those of one paint that follow each other are one stroke of the brush
        for l in self.lumps:
            if l.how == "paint":
                if strokes and strokes[-1][0] == l.paint:
                    strokes[-1][1].append(l)
                else:
                    strokes.append((l.paint, [l]))
        for paint, group in strokes:
            far = np.min([l.far(p) for l in group], axis=0)
            in_it = np.clip(0.5 - far / self.ramp, 0.0, 1.0)[:, None]
            one = np.zeros(8, F)
            one[names.index(paint)] = 1.0
            w = w * (1.0 - in_it) + one * in_it
        return w / np.maximum(w.max(axis=1, keepdims=True), 1e-9)

    def save(self):
        super().save()
        # Tell bake.gd to make no coarser copies: they would all hold every feather again.
        path = os.path.join(RAW, self.name + ".clay")
        with open(path, "rb") as f:
            size, = struct.unpack("<i", f.read(4))
            head, rest = json.loads(f.read(size)), f.read()
        head["lods"] = False
        text = json.dumps(head).encode()
        with open(path, "wb") as f:
            f.write(struct.pack("<i", len(text)) + text + rest)
        return self

    def on_skin(self, start, way):
        """Where a line from `start` (inside the clay) comes out of it, and which way the skin faces there."""
        d = unit(way)
        t = np.linspace(0, 0.6, 1200, dtype=F)
        p = np.asarray(start, F) + t[:, None] * d
        inside = np.nonzero(self._shape_at(p) < 0)[0]
        at = p[inside[-1]]
        return at, self._out(at[None, :], self.cell * 0.5)[0]

    # ---- thin sheets

    def sheet(self, grid, paint, bone, out, thick=0.002, under=None, both=True, round_rim=0.35):
        """A thin sheet through a grid of points: rows along it, each from one edge to the other. `out`: about which
        way its upper side faces. `under`: another paint for the lower side; both=False: it has no lower side."""
        g = np.asarray(grid, F)
        n, k = g.shape[:2]
        du, dv = np.gradient(g, axis=0), np.gradient(g, axis=1)
        nor = np.cross(du, dv)
        size = np.linalg.norm(nor, axis=2, keepdims=True)
        nor = nor / np.maximum(size, 1e-12)
        if float((nor.mean(axis=(0, 1)) @ np.asarray(out, F))) < 0:
            nor = -nor
        for i in range(n):  # where the rows shrink to a point
            for j in range(k):
                if size[i, j, 0] < 1e-10:
                    nor[i, j] = nor[max(i - 1, 0), k // 2]
        rim = np.zeros((n, k), bool)
        rim[:, 0] = rim[:, -1] = rim[-1, :] = True
        body = np.where(rim, 0.12 if k > 2 else 0.4, 1.0)[:, :, None]
        aside = g - g.mean(axis=1, keepdims=True)
        aside /= np.maximum(np.linalg.norm(aside, axis=2, keepdims=True), 1e-9)
        lean = np.where(rim, round_rim, 0.0)[:, :, None]
        corners = []
        for i in range(n - 1):
            for j in range(k - 1):
                a, b, c, d = i * k + j, i * k + j + 1, (i + 1) * k + j, (i + 1) * k + j + 1
                corners += [(a, b, c), (b, d, c)]
        corners = np.array(corners, np.int32)
        for way in ((1, -1) if both else (1,)):
            points = (g + nor * thick * 0.5 * body * way).reshape(-1, 3)
            normals = (nor * way + aside * lean).reshape(-1, 3)
            normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-9)
            p = points[corners]
            area = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1)
            keep = corners[area > 1e-10]
            used, back = np.unique(keep, return_inverse=True)
            self.extra.append([points[used].astype(F), normals[used].astype(F), back.reshape(-1, 3).astype(np.int32),
                               paint if way == 1 or under is None else under, bone])

    @staticmethod
    def _widths(t, base, tip_from, blunt):
        """How wide a feather is along its length (0 to 1): from `base` it widens to 1, and ends in a round tip."""
        t = np.asarray(t, F)
        w = base + (1.0 - base) * np.sin(np.clip(t / tip_from, 0, 1) * np.pi * 0.5)
        end = np.clip((t - tip_from) / (1.0 - tip_from), 0, 1)
        return w * np.power(np.clip(1.0 - np.power(end, blunt), 0, 1), 0.55)

    def feather(self, line, wide, paint, bone, out, tip=None, tip_at=0.72, base=0.5, tip_from=0.68, blunt=2.2, thick=0.002, bow=0.12,
                rows=2, under=None, both=True, lean=0.0, rib_too=True):
        """One feather along `line` (its rib, two points or more, from its root to its tip), `wide` metres from the rib
        to each edge (or a pair: the two edges). `tip` paints its end from `tip_at` on. `bow`: how much higher the rib
        is than the edges, for each metre of width. `lean`: how much one edge is higher than the other."""
        rib = curve(np.asarray(line, F), 8) if len(line) > 2 else np.asarray(line, F)
        length = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(rib, axis=0), axis=1))])
        length /= length[-1]
        left, right = (wide, wide) if np.isscalar(wide) else wide
        out = np.asarray(out, F)

        def row(t):
            c = np.array([np.interp(t, length, rib[:, i]) for i in range(3)], F)
            d = unit([np.interp(min(t + 0.02, 1.0), length, rib[:, i]) - np.interp(max(t - 0.02, 0.0), length, rib[:, i]) for i in range(3)])
            side = unit(np.cross(d, out))
            up = np.cross(side, d)
            w = float(self._widths(t, base, tip_from, blunt))
            m = max(left, right)
            edges = [c - side * left * w - up * bow * m * w - up * lean * left * w, c, c + side * right * w - up * bow * m * w + up * lean * right * w]
            return edges if rib_too else [edges[0], edges[2]]
        ends = [tip_from + (1.0 - tip_from) * e for e in (0.62, 0.9)]
        ts = [0.0] + [tip_from * (i + 1) / rows for i in range(rows)] + ends + [1.0]
        if tip is None:
            self.sheet([row(t) for t in ts], paint, bone, out, thick, under, both)
        else:
            first = [t for t in ts if t < tip_at - 0.04] + [tip_at]
            last = [tip_at] + [t for t in ts if t > tip_at + 0.04]
            self.sheet([row(t) for t in first], paint, bone, out, thick, under, both)
            self.sheet([row(t) for t in last], tip, bone, out, thick, tip if under is None else under, both)

    # ---- feathers that lie on the body

    def guide(self, how, *args, **kw):
        """A lump that is not made, but that the folded wings lie on: where they reach past the body."""
        getattr(self, how)(*args, **kw)
        self.guides.append(self.lumps.pop())

    def side_of(self, z, y):
        """How far from the middle the body's side is at these depths and heights."""
        z, y = np.asarray(z, F).ravel(), np.asarray(y, F).ravel()
        far = max(float(np.abs(l.high[0])) for l in self.lumps if l.how == "add") + 0.02
        xs = np.linspace(0.0, far, 140, dtype=F)
        p = np.zeros((len(z), len(xs), 3), F)
        p[:, :, 0], p[:, :, 1], p[:, :, 2] = xs, y[:, None], z[:, None]
        kept = self.lumps
        self.lumps = kept + self.guides
        d = self._shape_at(p.reshape(-1, 3)).reshape(len(z), len(xs))
        self.lumps = kept
        out = np.full(len(z), np.nan, F)
        for i in range(len(z)):
            inside = np.nonzero(d[i] < 0)[0]
            if len(inside):
                j = inside[-1]
                out[i] = xs[j] if j + 1 >= len(xs) else xs[j] + (xs[j + 1] - xs[j]) * d[i, j] / (d[i, j] - d[i, j + 1])
        return out

    def plume(self, s, line, above, below, lift, paint, bone, tip=None, tip_at=0.75, base=0.55, tip_from=0.7, blunt=2.2, rows=3, floor=0.01, both=False, sink=0.4, under=None, fine=True):
        """A bunch of feathers lying along the side `s` of the body, seen from the side: `line` is its middle as (z, y)
        points from front to back, `above` and `below` how wide it is there, `lift` how thick it lies on the body."""
        rib = curve(np.asarray(line, F), 8) if len(line) > 2 else np.asarray(line, F)
        length = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(rib, axis=0), axis=1))])
        length /= length[-1]
        ends = [tip_from + (1.0 - tip_from) * e for e in ((0.6, 0.88) if fine else (0.75,))]
        ts = [0.0] + [tip_from * (i + 1) / rows for i in range(rows)] + ends + [1.0]
        if tip is not None:
            ts = sorted([t for t in ts if abs(t - tip_at) > 0.04] + [tip_at])
        across = np.array([-1.0, -0.62, 0.0, 0.62, 1.0] if fine else [-1.0, 0.0, 1.0], F)
        flat = []
        for t in ts:
            c = np.array([np.interp(t, length, rib[:, i]) for i in range(2)], F)
            d = np.array([np.interp(min(t + 0.03, 1), length, rib[:, i]) - np.interp(max(t - 0.03, 0), length, rib[:, i]) for i in range(2)], F)
            d /= max(np.linalg.norm(d), 1e-9)
            up = np.array([-d[1], d[0]], F)
            if up[1] < 0:
                up = -up
            w = float(self._widths(t, base, tip_from, blunt))
            flat.append([c + up * (a * w * (above if a > 0 else below)) for a in across])
        flat = np.array(flat, F)
        x = self.side_of(flat[:, :, 0], flat[:, :, 1]).reshape(flat.shape[:2])
        # Past the body it goes on as it was, and never crosses the middle.
        for i in range(x.shape[0]):
            row = x[i]
            if np.all(np.isnan(row)):
                x[i] = x[i - 1] if i else floor
            else:
                good = np.nonzero(~np.isnan(row))[0]
                x[i] = np.interp(np.arange(len(row)), good, row[good])
                bad = np.isnan(row)
                x[i][bad] = np.minimum(x[i][bad], np.nanmin(row))
        for _ in range(2):
            y = x.copy()
            y[1:-1] = (x[:-2] + 2 * x[1:-1] + x[2:]) / 4
            x = y
        x = np.maximum(x, floor)
        high = lift * np.array([-sink, 0.85, 1.0, 0.85, -sink] if fine else [-sink * 0.3, 1.0, -sink * 0.3], F)
        fade = np.ones(len(ts), F)
        fade[-1] = 0.45
        rise = high * fade[:, None]
        rise[0] = -sink * lift  # its root goes into the body
        grid = np.stack([(x + rise) * s, flat[:, :, 1], flat[:, :, 0]], -1)
        if tip is None:
            self.sheet(grid, paint, bone, (s, 0, 0), lift * 0.5, under, both)
        else:
            k = ts.index(tip_at)
            self.sheet(grid[:k + 1], paint, bone, (s, 0, 0), lift * 0.5, under, both)
            self.sheet(grid[k:], tip, bone, (s, 0, 0), lift * 0.5, under, both)

    # ---- bills, and other things with a smooth skin that must be exact

    def loft(self, rings, paint, bone, sides=8, per=2, flat_under=1.0):
        """A smooth body through `rings`: (x, y, z, half its width, half its height) and maybe a third number: the
        height of its lower half. A ring with no width is a point."""
        r = np.array([list(q) + [q[4]] if len(q) == 5 else list(q) for q in rings], F)
        r = curve(r, per)
        way = np.gradient(r[:, :3], axis=0)
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
        a = np.arange(sides) / sides * 2 * np.pi
        rows = []
        for i in range(len(r)):
            side = unit(np.cross(way[i], (0, 1, 0)) if abs(way[i][1]) < 0.95 else (1, 0, 0))
            up = np.cross(side, way[i])
            if up[1] < 0:
                up = -up
            c, si = np.cos(a), np.sin(a)
            high = np.where(si > 0, r[i, 4], r[i, 5] * flat_under)
            rows.append(r[i, :3] + (c * max(r[i, 3], 1e-5))[:, None] * side + (si * np.maximum(high, 1e-5))[:, None] * up)
        self.skin(rows, paint, bone)

    def skin(self, rows, paint, bone):
        """Closed rings of points, one after another, with a lid on both ends."""
        g = np.array(rows, F)
        n, k = g.shape[:2]
        middle = g.mean(axis=1, keepdims=True)
        du = np.gradient(g, axis=0)
        dv = (np.roll(g, -1, 1) - np.roll(g, 1, 1)) * 0.5
        nor = np.cross(du, dv)
        size = np.linalg.norm(nor, axis=2, keepdims=True)
        out = g - middle
        nor = np.where(size > 1e-12, nor / np.maximum(size, 1e-12), 0)
        flip = np.sign(np.sum(nor * out, axis=2, keepdims=True).sum())
        nor = nor * (flip if flip else 1)
        ends = [unit(middle[0, 0] - middle[min(2, n - 1), 0]), unit(middle[-1, 0] - middle[max(-3, -n), 0])]
        for i in range(n):
            thin = np.linalg.norm(out[i], axis=1).max()
            if thin < 1e-4:
                nor[i] = ends[0] if i < n / 2 else ends[1]
        points, normals = g.reshape(-1, 3), nor.reshape(-1, 3)
        corners = []
        for i in range(n - 1):
            for j in range(k):
                a, b = i * k + j, i * k + (j + 1) % k
                corners += [(a, b, a + k), (b, b + k, a + k)]
        for e, first in ((0, 0), (1, (n - 1) * k)):
            hub = len(points)
            points = np.concatenate([points, [middle[0, 0] if e == 0 else middle[-1, 0]]])
            normals = np.concatenate([normals, [ends[e]]])
            for j in range(k):
                corners.append((hub, first + (j + 1) % k, first + j))
        corners = np.array(corners, np.int32)
        p = points[corners]
        area = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1)
        keep = corners[area > 1e-11]
        used, back = np.unique(keep, return_inverse=True)
        self.extra.append([points[used].astype(F), normals[used].astype(F), back.reshape(-1, 3).astype(np.int32), paint, bone])

    # ---- eyes

    def eye(self, s, start, way, r, paint="ink", shine=None, lid=None, iris=None, bone="head", lash=None, sides=8, pupil=34.0, spark=21.0,
            show=0.42, look=None, ring=None, spark_at=(0.5, 0.45), ring_wide=1.22):
        """An eye of radius `r`, set into the clay where a line from `start` toward `way` comes out of it (for the right side; mirrored
        for the left). `show`: how much of it stands out of the skin. `look`: which way it faces, if not straight out. With `iris` it has
        a ring of that paint round a pupil `pupil` degrees wide. `ring`: a thin ring of bare skin round it. `lid`: the paint of a hood
        that lies hidden behind it and turns over it."""
        n = "l" if s < 0 else "r"
        flip = np.array([s, 1, 1], F)
        shine = shine or ("white" if "white" in self.paints else "pale")
        p, skin = self.on_skin(np.asarray(start, F) * flip, np.asarray(way, F) * flip)
        out = unit(skin if look is None else np.asarray(look, F) * flip)
        at = p - unit(skin) * r * (1.0 - 2.0 * show)
        self.mark("look_" + n, out)
        up = unit(np.array([0, 1, 0], F) - out * out[1])
        fore = np.cross(up, out)
        if fore[2] > 0:
            fore = -fore
        self._cap(at, r, out, 104.0, iris or paint, bone, sides)
        if iris:
            self._cap(at, r * 1.025, out, pupil, paint, bone, sides)
        self._cap(at, r * 1.05, unit(out + up * spark_at[0] + fore * spark_at[1]), spark, shine, bone, 6, 1)
        if ring:
            self._cap(at - out * r * 0.34, r * ring_wide, out, 100.0, ring, bone, sides)
        if lid:
            self.bone("lid_" + n, bone, at)
            back = unit(-out + up * 0.15)
            self._cap(at, r * 1.12, back, 94.0, lid, "lid_" + n, sides)
            if lash:
                self._band(at, r * 1.16, back, 80.0, 97.0, lash, "lid_" + n, sides)
        return at

    def _dome(self, at, r, way, angles, sides):
        way = unit(way)
        a = unit(np.cross(way, (0, 1, 0) if abs(way[1]) < 0.9 else (1, 0, 0)))
        b = np.cross(way, a)
        rows = []
        for t in np.radians(angles):
            u = np.arange(sides) / sides * 2 * np.pi
            rows.append(np.cos(t) * way + np.sin(t) * (np.cos(u)[:, None] * a + np.sin(u)[:, None] * b))
        return np.array(rows, F)

    def _cap(self, at, r, way, wide, paint, bone, sides, rows=0):
        """A piece of a ball's skin, `wide` degrees from its middle to its rim."""
        rows = rows or (2 if wide < 60 else 3)
        rings = self._dome(at, r, way, [wide * (k + 1) / rows for k in range(rows)], sides)
        n = rings.reshape(-1, 3)
        n = np.concatenate([n, [unit(way)]])
        corners = []
        hub = len(n) - 1
        for j in range(sides):
            corners.append((hub, j, (j + 1) % sides))
        for i in range(len(rings) - 1):
            for j in range(sides):
                a, b = i * sides + j, i * sides + (j + 1) % sides
                corners += [(a, a + sides, b), (b, a + sides, b + sides)]
        self.extra.append([(np.asarray(at, F) + n * r).astype(F), n.astype(F), np.array(corners, np.int32), paint, bone])

    def _band(self, at, r, way, start, end, paint, bone, sides):
        rings = self._dome(at, r, way, [start, end], sides)
        n = rings.reshape(-1, 3)
        corners = []
        for j in range(sides):
            a, b = j, (j + 1) % sides
            corners += [(a, a + sides, b), (b, a + sides, b + sides)]
        self.extra.append([(np.asarray(at, F) + n * r).astype(F), n.astype(F), np.array(corners, np.int32), paint, bone])

    # ---- legs

    def leg(self, s, hip, ankle, foot, thick, paint, toe=0.03, spread=28.0, hallux=0.6, web=None, sides=5, claws=None, knob=1.25, parent="body", toe_thick=0.8):
        """The thin part of a leg: from the joint that bends backward (`ankle`) to the ground, with three toes forward and
        one back; `web`: the paint of the skin between them. The feathered part above belongs to the clay of the body."""
        n = "l" if s < 0 else "r"
        hip, ankle, foot = ([p[0] * s, p[1], p[2]] for p in (hip, ankle, foot))
        self.bone("leg_" + n, parent, hip)
        self.bone("shin_" + n, "leg_" + n, ankle)
        self.bone("foot_" + n, "shin_" + n, foot)
        a, f = np.array(ankle, F), np.array(foot, F)
        self.tube([a, a + (f - a) * 0.12, a + (f - a) * 0.5, f], [thick * knob, thick * 1.1, thick, thick * 1.1], paint, "shin_" + n, sides, per=1)
        low = thick * toe_thick
        tips = []
        for k, turn in enumerate((-spread, 0.0, spread)):
            way = np.array([np.sin(np.radians(turn)), 0, -np.cos(np.radians(turn))], F)
            long = toe * (1.0 if turn else 1.12)
            knee = f + way * long * 0.45
            knee[1] = low * 1.5
            tip = f + way * long
            tip[1] = low * 0.7
            tips.append(tip)
            self.tube([f, knee, tip], [low * 1.05, low * 1.0, low * 0.55], paint, "foot_" + n, 4, per=1)
        if hallux:
            way = np.array([0, 0, 1], F)
            tip = f + way * toe * hallux
            tip[1] = low * 0.7
            self.tube([f, (f + tip) * 0.5 + np.array([0, low * 0.5, 0], F), tip], [low, low * 0.9, low * 0.5], paint, "foot_" + n, 4, per=1)
        if web:
            hub = f + np.array([0, low * 0.2, toe * 0.02], F)
            grid = []
            for t in (0.12, 0.55, 0.93):
                row = []
                for k in range(5):
                    if k % 2 == 0:
                        p = hub + (tips[k // 2] - hub) * t
                    else:
                        p = hub + ((tips[k // 2] + tips[k // 2 + 1]) * 0.5 - hub) * t * (1.0 if t < 0.9 else 0.94)
                    p = p.copy()
                    p[1] = low * (1.5 if t < 0.9 else 0.9)
                    row.append(p)
                grid.append(row)
            self.sheet(grid, web, "foot_" + n, (0, 1, 0), low * 0.5)

    # ---- the tail

    def fan(self, root, tips, wide, paint, out, edge=None, bone="tail", tip=None, tip_at=0.75, stick=0.004, under=None, **kw):
        """A tail of five feathers: `tips` are the ends of the middle one and of those beside it, for the right side (three
        points). Bones tail_l1, tail_l2 ... turn them apart. edge: another paint for the outermost."""
        root = np.asarray(root, F)
        end = root + (np.asarray(tips[0], F) - root) * 0.93
        self.loft([(*root, wide * 0.9, stick), (*(root * 0.4 + end * 0.6), wide * 0.75, stick * 0.85), (*end, wide * 0.4, stick * 0.45)], under or paint, bone, 6, 1)
        for k, name in ((1, "1"), (2, "2")):
            for s in (-1, 1):
                n = ("tail_l" if s < 0 else "tail_r") + name
                self.bone(n, bone if k == 1 else n[:-1] + "1", root)
        out = unit(out)
        root = root + out * stick * 0.8
        tips = [np.asarray(t, F) + out * stick * 0.4 for t in tips]
        layer = kw.get("thick", 0.002) * 0.9
        for k in (2, 1, 0):
            for s in ((-1, 1) if k else (1,)):
                t = np.asarray(tips[k], F) * np.array([s, 1, 1], F)
                name = bone if k == 0 else ("tail_l" if s < 0 else "tail_r") + str(k)
                down = out * layer * k
                start = root + np.array([s * wide * 0.5 * (k > 0), 0, 0], F) * (0.8 if k == 1 else 1.3)
                self.feather([start - down, t - down], wide, edge if k == 2 and edge else paint, name, out, tip=tip, tip_at=tip_at, **kw)

    # ---- open wings

    def wing(self, s, shoulder, wrist, end, chord, long, coverts, flight, bar=None, under=None, tip=None, tip_at=0.72, inner=4, outer=5,
             lead=0.012, thick=0.0025, turns=(-6.0, 12.0, 22.0, 76.0), shield=0.5, droop=0.16, rise=0.0, broad=0.62, finger=0.8, hand_under=None, arm_tip=None, hand_flight=None, blunt=2.0, curl=0.06, ribs=False):
        """An open wing to the side `s`, flat, with its hand in line with its arm. shoulder, wrist, end: where its bones are (for
        the right side); chord: how long the feathers of the arm are; long: the longest of the hand; coverts, flight, bar: the paints
        of the small feathers in front, of the long ones, and of the band between them. turns: which way the first and the last
        feather of the arm and of the hand point, in degrees from straight back."""
        n = "l" if s < 0 else "r"
        S, W, E = (np.asarray(p, F) for p in (shoulder, wrist, end))
        flip = np.array([s, 1, 1], F)
        self.bone("wing_" + n, "body", S * flip)
        self.bone("hand_" + n, "wing_" + n, W * flip)
        up = np.array([0, 1, 0], F)

        def low(p, start):
            """The feathers hang a little toward their ends."""
            q = np.array(p, F)
            q[1] += rise * (q[0] - S[0]) - droop * max(np.hypot(q[0] - start[0], q[2] - start[2]) - chord * 0.2, 0.0) * 0.5
            return q * flip

        def way(deg):
            a = np.radians(deg)
            return np.array([np.sin(a), 0, np.cos(a)], F)
        feathers = []
        for i in range(inner):
            k = (i + 0.35) / inner
            feathers.append((S + (W - S) * k, turns[0] + (turns[1] - turns[0]) * k, chord * (0.9 + 0.1 * k), "wing_" + n, np.linalg.norm(W - S) / inner * broad))
        for i in range(outer):
            k = i / max(outer - 1, 1)
            grow = np.sin(min(k * 1.25, 1.0) * np.pi * 0.5)
            feathers.append((W + (E - W) * k, turns[2] + (turns[3] - turns[2]) * k, chord + (long - chord) * grow, "hand_" + n, np.linalg.norm(W - S) / inner * broad * finger))
        many = len(feathers)
        for i, (root, turn, length, bone, wide) in enumerate(feathers):
            d = way(turn)
            fore = way(turn + 90.0 * curl * 4)
            lift = up * thick * 0.55 * (many - i) * 0.6
            a, b, c = root, root + d * length * 0.55 + fore * length * curl * 0.5, root + d * length
            hand = bone.startswith("hand")
            self.feather([low(a, root) + lift, low(b, root) + lift, low(c, root) + lift], wide, (hand_flight or flight) if hand else flight, bone, up,
                         tip=tip if hand or arm_tip is None else arm_tip, tip_at=tip_at, base=0.62, blunt=blunt, thick=thick, bow=0.1, under=under, rows=1, rib_too=ribs)
        top = up * thick * 0.55 * many * 0.6

        def band(near, far, paint, over, thicker, bone, rows, below):
            grid = []
            for root, turn, length in rows:
                d = way(turn)
                row = [root - way(turn) * lead * (1.0 if near < 0 else 0.0) + up * 0.0] if near < 0 else []
                for t in ([0.0, far * 0.5, far] if near < 0 else [near, far]):
                    row.append(root + d * length * t + up * (over if t < far * 0.9 else over * 0.55))
                grid.append([low(p, root) + top * (1.0 if j else 0.2) for j, p in enumerate(row)] if near < 0 else [low(p, root) + top for p in row])
            self.sheet(grid, paint, bone, up, thicker, below)
        arm = [(S + (W - S) * k, turns[0] + (turns[1] - turns[0]) * k, chord) for k in (0.0, 0.35, 0.7, 1.02)]
        hand = [(W + (E - W) * k, turns[2] + (turns[3] - turns[2]) * k, chord + (long * 0.8 - chord) * k) for k in (-0.05, 0.35, 0.7, 1.0)]
        hand.append((E + (E - W) * 0.12, turns[3] + 14.0, long * 0.66))
        if bar:
            band(shield * 0.8, shield + 0.13, bar, thick * 0.4, thick * 0.6, "wing_" + n, arm, under)
            band(shield * 0.7, shield * 0.86 + 0.1, bar, thick * 0.4, thick * 0.6, "hand_" + n, hand[:-1], under)
        band(-1.0, shield, coverts, thick * 1.6, thick * 2.6, "wing_" + n, arm, under)
        band(-1.0, shield * 0.86, coverts, thick * 1.6, thick * 2.4, "hand_" + n, hand, under)
        self.mark("wrist_" + n, W * flip)


    # ---- foam

    def wake(self, draft, paint="white", wide=0.014, points=18, long=0.5, apart=0.16):
        """Foam round a bird that swims `draft` deep: a ring that hugs its body at the waterline (bone wake), and two streaks
        that spread behind it (bones wake_l and wake_r). They lie at y = 0, where the water is then. The driver hides them ashore."""
        self.bone("wake", None, (0, 0, 0))
        a = np.arange(points) / points * 2 * np.pi
        d = np.stack([np.sin(a), 0 * a, -np.cos(a)], -1).astype(F)
        t = np.linspace(0, 0.7, 700, dtype=F)
        zs = np.linspace(-0.5, 0.5, 400, dtype=F)
        line = np.stack([0 * zs, 0 * zs + draft, zs], -1)
        there = zs[self._shape_at(line) < 0]
        middle = np.array([0, draft, (there.min() + there.max()) * 0.5], F)
        far = []
        for way in d:
            inside = np.nonzero(self._shape_at(middle + t[:, None] * way) < 0)[0]
            far.append(t[inside[-1]] if len(inside) else 0.0)
        far = np.array(far, F)
        far = (np.roll(far, 1) + 2 * far + np.roll(far, -1)) / 4
        middle[1] = 0.004
        # Uneven, like foam: here broad, there thin.
        puff = 1.0 + 0.45 * np.sin(a * 5.0 + 0.6) + 0.25 * np.sin(a * 3.0)
        rows = [middle + d * (far * 0.96)[:, None], middle + d * (far + wide * puff)[:, None]]
        ring = np.array(rows, F)
        ring = np.concatenate([ring, ring[:, :1]], axis=1)
        self._flat(ring, paint, "wake")
        front = middle + np.array([0, 0, -1], F) * far[0] * 0.55
        for s in (-1, 1):
            n = "wake_l" if s < 0 else "wake_r"
            x = float(far[points // 4]) * 0.86
            start = np.array([x * s, .003, front[2]], F)
            self.bone(n, None, start)
            end = start + np.array([apart * s, 0, long], F)
            side = unit(np.cross(end - start, (0, 1, 0)))
            grid = []
            for k, w in ((0.0, .15), (0.18, 1.0), (0.55, .7), (1.0, .02)):
                c = start + (end - start) * k + side * s * np.sin(k * np.pi) * 0.012
                grid.append([c - side * wide * 0.5 * w, c + side * wide * 0.5 * w])
            self._flat(np.array(grid, F), paint, n)

    def _flat(self, g, paint, bone):
        """A sheet that lies on the water and is only seen from above."""
        n, k = g.shape[:2]
        corners = []
        for i in range(n - 1):
            for j in range(k - 1):
                a, b, c, e = i * k + j, i * k + j + 1, (i + 1) * k + j, (i + 1) * k + j + 1
                corners += [(a, b, c), (b, e, c)]
        points = g.reshape(-1, 3).astype(F)
        self.extra.append([points, np.tile(np.array([0, 1, 0], F), (len(points), 1)), np.array(corners, np.int32), paint, bone])


# ------------------------------------------------------------ small birds

def small(m, eye, eye_way, eye_r, ring, lid, hip, ankle, foot, leg, thigh, fold, folds, shoulder, span, wing, tail, tail_tip, tail_wide, tail_paint, tail_edge, tail_out=(0, 1, .32),
          thick=.0024, toe=.021, thigh_r=(.013, .006), wide=1.0):
    """What the small birds have alike: eyes, thin legs, folded and open wings, a tail. folds: from the shoulder back, each
    (paint, line, above, below, lift); wing: the paints of the open one: small feathers, long ones, band, underside."""
    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, eye, eye_way, eye_r, lid=lid, ring=ring, show=.36, ring_wide=1.18)
        m.leg(s, hip, ankle, foot, thick, leg, toe=toe, spread=30, hallux=.8, sides=4)
        a, b = np.array(hip, F), np.array(ankle, F)
        m.roll((a[0] * s * 1.05, a[1] + .003, a[2]), (b[0] * s, b[1] + .002, b[2]), thigh_r[0], thigh_r[1], thigh, ("body", "leg_" + n), .012)
        m.bone("fold_" + n, "body", (fold[0] * s, fold[1], fold[2]))
        x, y, z = shoulder
        m.wing(s, shoulder, (x + span * .33, y, z - span * .10), (x + span * .47, y, z - span * .055), .062 * wide, span * .62, wing[0], wing[1], wing[2], under=wing[3],
               inner=3, outer=5, lead=.007, thick=.0016, broad=.62 * wide)
    m.both(side)

    def lie(s):
        for i, (paint, line, above, below, lift) in enumerate(folds):
            last = i == 0
            m.plume(s, line, above, below, lift, paint, "fold_l" if s < 0 else "fold_r", base=.8 if i < 2 else .65, tip_from=.55 if last else .64, blunt=1.7 if last else 2.2,
                    rows=2, floor=.005, both=last)
    m.both(lie)
    m.bone("tail", "body", tail)
    root = np.array(tail, F)
    t = np.array(tail_tip, F)
    m.fan(root, [t, t + np.array([tail_wide * .76, 0, -.002], F), t + np.array([tail_wide * 1.53, 0, -.006], F)], tail_wide, tail_paint, tail_out, edge=tail_edge,
          thick=.0016, base=.7, tip_from=.8, blunt=3.0, bow=.2, rows=1, rib_too=False)


def tit():
    """The great tit; with other paints the blue tit."""
    m = Bird("bird_tit", 0.0036, 950, {
        "cap": ("3a4a5a", "26333f"), "brow": ("3a4a5a", "26333f"), "ink": INK, "white": ("fffdf0", "dcd8c6"),
        "belly": ("f7cf3e", "d29a2a"), "back": ("a3b25c", "748641"), "wing": ("7492ac", "4e6884"), "stripe": ("3a4a5a", "26333f")}, ramp=0.026, tie=0.012)
    m.bone("body", None, (0, .078, .004))
    m.bone("head", "body", (0, .118, -.030))
    # The body: a plump drop, its breast forward, its back running down into the tail.
    m.ball((0, .080, .004), (.046, .049, .058), "back", "body", .02, turn=(32, 0, 0))
    m.ball((0, .086, -.018), (.043, .045, .043), "back", "body", .02)
    m.roll((0, .082, .030), (0, .066, .072), .032, .012, "back", "body", .03)
    m.ball((0, .143, -.040), (.0405, .0385, .040), "cap", "head", .022)
    m.ball((0, .134, -.052), (.030, .027, .032), "cap", "head", .014)
    # What is painted on it.
    m.ball((0, .064, -.018), (.062, .058, .074), "belly", how="paint", turn=(24, 0, 0))
    m.ball((0, .058, .056), (.032, .022, .036), "white", how="paint")
    m.ball((0, .108, -.050), (.034, .018, .050), "stripe", how="paint", turn=(20, 0, 0))
    m.rope([(0, .112, -.072), (0, .086, -.070), (0, .056, -.058), (0, .032, -.030)], [.014, .0115, .0105, .010], "stripe", how="paint")
    # The band over the eye and the line through it are only seen on the blue tit.
    m.ring((0, .149, -.040), .0405, .0062, "brow", turn=(-16, 0, 0), how="paint")
    m.both(lambda s: m.ball((.034 * s, .1310, -.045), (.020, .0180, .027), "white", how="paint", turn=(-14, 0, 0)))
    m.ball((0, .121, -.002), (.018, .012, .014), "white", how="paint")
    m.loft([(0, .1360, -.080, .0098, .0075, .0060), (0, .1345, -.092, .0062, .0052, .0036), (0, .1318, -.1045, .0008, .0008)], "ink", "head", 6)
    m.bone("jaw", "head", (0, .1335, -.078))
    m.loft([(0, .1315, -.079, .0076, .0030, .0034), (0, .1305, -.090, .0046, .0022, .0024), (0, .1302, -.0995, .0006, .0006)], "ink", "jaw", 6)
    m.guide("roll", (0, .082, .030), (0, .050, .115), .028, .008, "back", "body", .03)
    small(m, (0, .1410, -.044), (.72, .02, -.70), .0102, "wing", "cap", (.018, .052, .006), (.020, .036, .012), (.021, .004, .000), "wing", "belly", (.040, .096, -.014), [
        ("ink", [(-.012, .083), (.030, .070), (.078, .052)], .014, .011, .0030),
        ("wing", [(-.014, .090), (.026, .078), (.064, .062)], .016, .014, .0044),
        ("white", [(-.026, .092), (-.004, .086), (.022, .080)], .019, .018, .0056),
        ("back", [(-.028, .094), (-.008, .089), (.013, .084)], .020, .0185, .0068)],
        (.028, .102, -.012), .150, ("back", "wing", "white", "white"), (0, .070, .061), (0, .046, .142), .0085, "wing", "white")
    m.mark("bill", (0, .132, -.1045))
    m.mark("top", (0, .182, -.036))
    m.mark("back", (0, .125, .02))
    return m


def finch():
    """The bullfinch: a red apple of a bird with a black cap; also its grey-brown wife, and the pink finch of the sakura planet."""
    m = Bird("bird_finch", 0.0037, 950, {
        "cap": ("35333c", "222028"), "breast": ("e8503f", "b23536"), "back": ("a3aab2", "737c89"), "ink": INK, "white": ("fffdf0", "d9d6c8"), "leg": ("8a6a5a", "644838")},
        ramp=0.026, tie=0.012)
    m.bone("body", None, (0, .076, .002))
    m.bone("head", "body", (0, .116, -.022))
    # As wide as it is long, and hardly any neck.
    m.ball((0, .080, -.004), (.0515, .052, .057), "back", "body", .02, turn=(30, 0, 0))
    m.ball((0, .078, -.018), (.047, .048, .042), "back", "body", .02)
    m.roll((0, .082, .026), (0, .066, .066), .034, .013, "back", "body", .03)
    m.ball((0, .141, -.030), (.0425, .0390, .0405), "back", "head", .030)
    m.ball((0, .131, -.044), (.033, .027, .031), "back", "head", .016)
    m.ball((0, .088, -.034), (.064, .056, .050), "breast", how="paint", turn=(16, 0, 0))
    m.ball((0, .126, -.036), (.055, .021, .028), "breast", how="paint", turn=(12, 0, 0))
    m.ball((0, .038, .022), (.050, .022, .060), "white", how="paint", turn=(20, 0, 0))
    m.ball((0, .078, .066), (.030, .020, .024), "white", how="paint")
    m.ball((0, .156, -.046), (.0405, .0260, .042), "cap", how="paint", turn=(-24, 0, 0))
    m.ball((0, .132, -.080), (.0215, .0165, .024), "cap", how="paint")
    # A short, thick bill for cracking seeds.
    m.loft([(0, .1325, -.067, .0128, .0100, .0070), (0, .1318, -.078, .0098, .0078, .0045), (0, .1262, -.0895, .0010, .0010)], "ink", "head", 6)
    m.bone("jaw", "head", (0, .1290, -.066))
    m.loft([(0, .1265, -.067, .0108, .0040, .0052), (0, .1255, -.076, .0076, .0030, .0036), (0, .1250, -.0845, .0008, .0008)], "ink", "jaw", 6)
    m.guide("roll", (0, .084, .026), (0, .050, .110), .030, .008, "back", "body", .03)
    small(m, (0, .1420, -.034), (.72, .03, -.70), .0100, "back", "cap", (.018, .048, .002), (.020, .034, .008), (.022, .004, -.004), "leg", "white", (.045, .096, -.018), [
        ("cap", [(-.014, .082), (.028, .069), (.080, .050)], .015, .013, .0032),
        ("cap", [(-.016, .089), (.024, .078), (.062, .062)], .017, .015, .0046),
        ("white", [(-.028, .091), (-.006, .086), (.022, .079)], .020, .019, .0058),
        ("back", [(-.030, .093), (-.010, .089), (.012, .084)], .021, .0195, .0070)],
        (.031, .102, -.016), .150, ("back", "cap", "white", "white"), (0, .069, .055), (0, .047, .134), .0085, "cap", None)
    m.mark("bill", (0, .1262, -.0895))
    m.mark("top", (0, .181, -.028))
    m.mark("back", (0, .127, .02))
    return m


def robin():
    """The robin: long thin legs, big dark eyes, and an orange bib up over its forehead."""
    m = Bird("bird_robin", 0.0036, 950, {
        "breast": ("f08a3c", "c55f2a"), "back": ("a58660", "7a5f45"), "wing": ("8d6e4e", "664e39"), "side": ("a9b6bd", "7c8b97"), "white": ("fffaea", "d9cfb8"), "ink": INK, "leg": ("7a5a48", "553c30")},
        ramp=0.024, tie=0.012)
    m.bone("body", None, (0, .084, .004))
    m.bone("head", "body", (0, .124, -.026))
    m.ball((0, .086, .002), (.0465, .0475, .055), "back", "body", .02, turn=(36, 0, 0))
    m.ball((0, .090, -.016), (.0435, .0440, .042), "back", "body", .02)
    m.roll((0, .088, .026), (0, .074, .064), .031, .012, "back", "body", .03)
    m.ball((0, .149, -.034), (.0400, .0380, .0395), "back", "head", .024)
    m.ball((0, .140, -.047), (.030, .026, .031), "back", "head", .014)
    m.ball((0, .058, .010), (.056, .040, .066), "white", how="paint", turn=(26, 0, 0))
    m.ball((0, .112, -.040), (.050, .056, .052), "side", how="paint", turn=(14, 0, 0))
    m.ball((0, .108, -.052), (.0405, .050, .044), "breast", how="paint", turn=(12, 0, 0))
    m.ball((0, .143, -.066), (.0340, .0215, .034), "breast", how="paint", turn=(-10, 0, 0))
    m.loft([(0, .1430, -.074, .0066, .0056, .0040), (0, .1418, -.086, .0040, .0036, .0024), (0, .1392, -.100, .0007, .0007)], "ink", "head", 6)
    m.bone("jaw", "head", (0, .1405, -.072))
    m.loft([(0, .1392, -.073, .0054, .0022, .0026), (0, .1384, -.084, .0032, .0016, .0018), (0, .1380, -.0955, .0005, .0005)], "ink", "jaw", 6)
    m.guide("roll", (0, .088, .026), (0, .058, .110), .028, .008, "back", "body", .03)
    small(m, (0, .1490, -.038), (.74, .04, -.68), .0112, None, "back", (.017, .056, .006), (.019, .043, .015), (.020, .004, -.002), "leg", "white", (.041, .102, -.014), [
        ("wing", [(-.012, .088), (.028, .076), (.072, .060)], .014, .012, .0030),
        ("wing", [(-.014, .094), (.022, .084), (.056, .069)], .016, .014, .0044),
        ("back", [(-.028, .098), (-.006, .093), (.020, .086)], .020, .019, .0060)],
        (.028, .106, -.012), .146, ("back", "wing", None, "side"), (0, .077, .055), (0, .058, .130), .0080, "wing", None, thick=.0022, toe=.022)
    m.mark("bill", (0, .1392, -.100))
    m.mark("top", (0, .188, -.032))
    m.mark("back", (0, .130, .02))
    return m


def longtail():
    """The long-tailed tit of the north: a snowball with a stick for a tail."""
    m = Bird("bird_longtail", 0.0036, 850, {
        "white": ("fffdf4", "dfdad2"), "pink": ("f3c3c4", "cf959c"), "wing": ("4a4650", "2f2b36"), "ink": INK, "tail": ("4a4650", "2f2b36")},
        ramp=0.026, tie=0.014)
    m.bone("body", None, (0, .070, .002))
    m.bone("head", "body", (0, .100, -.018))
    # A ball: the head sits in it without a neck.
    m.ball((0, .076, .000), (.0465, .0470, .050), "white", "body", .03, turn=(24, 0, 0))
    m.ball((0, .116, -.020), (.0445, .0420, .0430), "white", "head", .036)
    m.roll((0, .084, .022), (0, .074, .058), .028, .010, "white", "body", .03)
    m.ball((0, .112, .030), (.036, .030, .026), "pink", how="paint")
    m.ball((0, .052, .050), (.030, .024, .024), "pink", how="paint")
    m.loft([(0, .1130, -.0605, .0062, .0052, .0040), (0, .1122, -.0675, .0040, .0034, .0026), (0, .1105, -.0760, .0006, .0006)], "ink", "head", 6)
    m.bone("jaw", "head", (0, .1110, -.060))
    m.loft([(0, .1098, -.0605, .0050, .0020, .0026), (0, .1092, -.0665, .0030, .0016, .0018), (0, .1088, -.0730, .0005, .0005)], "ink", "jaw", 6)
    m.guide("roll", (0, .084, .022), (0, .066, .100), .026, .008, "white", "body", .03)
    small(m, (0, .1170, -.024), (.60, .02, -.80), .0092, None, "white", (.015, .040, .004), (.017, .029, .010), (.018, .004, .000), "ink", "white", (.038, .090, -.006), [
        ("wing", [(-.004, .080), (.030, .072), (.068, .062)], .012, .010, .0030),
        ("white", [(-.006, .086), (.022, .079), (.052, .070)], .013, .010, .0042),
        ("pink", [(-.018, .090), (.000, .085), (.022, .080)], .017, .016, .0056)],
        (.027, .096, -.006), .132, ("pink", "wing", "white", "white"), (0, .078, .050), (0, .074, .196), .0072, "tail", "white", tail_out=(0, 1, .1), thick=.0020, toe=.018, thigh_r=(.010, .005))
    m.mark("bill", (0, .1105, -.0760))
    m.mark("top", (0, .160, -.018))
    m.mark("back", (0, .115, .02))
    return m


# ------------------------------------------------------------ ducks

def duck_shape(m, head="head", neck="head", breast="flank", body="flank"):
    """The clay of a grown duck and its bones; it stands on its feet."""
    m.bone("body", None, (0, .145, .010))
    m.bone("neck1", "body", (0, .182, -.090))
    m.bone("neck2", "neck1", (0, .228, -.110))
    m.bone("head", "neck2", (0, .270, -.118))
    # A boat: broad and flat behind, high and round in front.
    m.ball((0, .138, .020), (.087, .070, .134), body, "body", .03, turn=(5, 0, 0))
    m.ball((0, .150, -.066), (.077, .072, .072), breast, "body", .04)
    m.roll((0, .154, .080), (0, .180, .176), .056, .022, body, "body", .05, flat=((0, 1, 0), .8))
    m.rope([(0, .168, -.082), (0, .206, -.108), (0, .240, -.114), (0, .274, -.126)], [.056, .039, .0350, .037], neck, ["body", "neck1", "neck2", "head"], .045)
    m.ball((0, .297, -.142), (.0445, .0435, .050), head, "head", .02)
    m.ball((0, .287, -.158), (.0385, .033, .040), head, "head", .02)


def duck_bill(m, paint):
    """Flat, wide at the end and a little turned up: a duck always smiles."""
    y = -.0245
    m.loft([(0, .3180 + y, -.183, .0220, .0155, .0090), (0, .3085 + y, -.204, .0190, .0095, .0050), (0, .3040 + y, -.225, .0206, .0058, .0036), (0, .3056 + y, -.242, .0186, .0036, .0028),
            (0, .3074 + y, -.250, .0080, .0016, .0016)], paint, "head", 8, 2)
    m.bone("jaw", "head", (0, .3080 + y, -.177))
    m.loft([(0, .3060 + y, -.181, .0180, .0040, .0060), (0, .3010 + y, -.204, .0164, .0028, .0040), (0, .2995 + y, -.227, .0174, .0020, .0026), (0, .3014 + y, -.243, .0050, .0010, .0012)], paint, "jaw", 7, 2)


def duck_rest(m, eye_lid, legs, thigh, folds, wing, tail, tail_edge, ring=None, under="white"):
    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, .3020, -.145), (.84, .10, -.53), .0142, lid=eye_lid, show=.36, sides=10, ring=ring, ring_wide=1.20)
        m.leg(s, (.036, .108, .022), (.038, .060, .034), (.040, .007, .012), .0070, legs, toe=.052, spread=27, hallux=.35, web=legs, sides=6, toe_thick=.62)
        m.roll((.036 * s, .108, .022), (.038 * s, .064, .033), .030, .011, thigh, ("body", "leg_" + n), .02)
        m.bone("fold_" + n, "body", (.070 * s, .178, -.040))
        m.wing(s, (.056, .190, -.044), (.190, .190, -.082), (.254, .190, -.066), .114, .188, wing[0], wing[1], wing[2], under=under, inner=4, outer=6, lead=.015, thick=.004, ribs=False)
        for k, (paint, line, above, below, lift, tip) in enumerate(folds):
            m.plume(s, line, above, below, lift, paint, "fold_" + n, base=.62, tip_from=.6, rows=3, floor=.008, both=k == 0, tip=tip, tip_at=.8)
    m.both(side)
    m.bone("tail", "body", (0, .180, .152))
    m.fan((0, .180, .150), [(0, .204, .234), (.014, .204, .232), (.028, .202, .224)], .017, tail, (0, 1, -.2), edge=tail_edge, thick=.003, base=.75, tip_from=.7, blunt=2.0, bow=.15, rows=1, rib_too=False, stick=.009)
    m.mark("top", (0, .340, -.138))
    m.mark("back", (0, .210, .02))
    m.mark("bill", (0, .283, -.250))


def duck():
    """The mallard drake; in white paints the white duck."""
    m = Bird("duck", 0.0062, 1300, {
        "head": ("2f9069", "1c6350"), "white": ("fffdf0", "d8d4c4"), "breast": ("93573d", "693a2b"), "flank": ("d9d3c4", "aaa496"), "back": ("a08a74", "75624f"),
        "dark": ("3d3a44", "28262f"), "bill": ("f3b03e", "cc8128"), "ink": INK}, ramp=.040, tie=.020)
    duck_shape(m)
    m.ball((0, .152, -.100), (.110, .064, .082), "breast", how="paint", turn=(-16, 0, 0))
    m.ball((0, .218, .040), (.070, .052, .150), "back", how="paint")
    m.ball((0, .170, .155), (.075, .064, .050), "dark", how="paint")
    m.drum((0, .200, -.104), (0, .2135, -.1095), .064, .060, "white", how="paint", soft=.002)
    duck_bill(m, "bill")
    m.guide("roll", (0, .157, .080), (0, .192, .230), .056, .012, "flank", "body", .05)
    duck_rest(m, "head", "bill", "flank", [
        ("dark", [(.020, .175), (.095, .183), (.182, .200)], .013, .011, .0050, None),
        ("white", [(.010, .154), (.062, .158), (.112, .168)], .023, .021, .0070, None),
        ("head", [(.006, .154), (.056, .158), (.100, .166)], .017, .015, .0084, None),
        ("back", [(-.030, .189), (.040, .193), (.128, .199)], .018, .016, .0092, None),
        ("flank", [(-.076, .170), (-.020, .165), (.052, .168)], .031, .031, .0104, None)],
        ("back", "back", "head"), "white", None)
    # The curl on a drake's tail.
    for s in (-1, 1):
        m.tube([(.005 * s, .200, .152), (.006 * s, .218, .164), (.007 * s, .229, .155), (.006 * s, .222, .146)], [.0070, .0060, .0048, .0024], "dark", "tail", 5, 2)
    m.wake(.105)
    return m


def duck_hen():
    """The mallard's mate: all shades of brown, scale upon scale."""
    m = Bird("duck_hen", 0.0062, 1200, {
        "body": ("bd9068", "8f694b"), "mark": ("7f5a42", "5a3d2f"), "face": ("dcbd93", "b08d68"), "pale": ("f6e8cc", "cfb995"), "spec": ("5f86c4", "42609a"),
        "bill": ("e0904e", "ae6638"), "ink": INK}, ramp=.040, tie=.020)
    duck_shape(m, "face", "body", "body", "body")
    m.ball((0, .322, -.130), (.034, .026, .052), "mark", how="paint", turn=(-10, 0, 0))
    m.both(lambda s: m.roll((.045 * s, .302, -.176), (.040 * s, .298, -.108), .0075, .0065, "mark", how="paint"))
    m.ball((0, .090, .060), (.070, .034, .110), "pale", how="paint")
    m.ball((0, .218, .040), (.066, .046, .150), "mark", how="paint")
    duck_bill(m, "bill")
    m.guide("roll", (0, .157, .080), (0, .192, .230), .056, .012, "body", "body", .05)

    def scales(s):
        # Dark feathers with pale rims, like tiles, on her breast and sides.
        for row, (y, z0, many, wide) in enumerate(((.176, -.112, 2, .015), (.150, -.122, 4, .0165), (.124, -.098, 4, .0165))):
            for i in range(many):
                z = z0 + i * .040 + (row % 2) * .010
                m.plume(s, [(z, y), (z + .036, y + .002)], wide, wide, .0030 + .0008 * (many - i), "mark", "body", base=.6, tip_from=.45, rows=1, fine=False)
                m.plume(s, [(z - .004, y), (z + .024, y + .0015)], wide * .72, wide * .72, .0052 + .0008 * (many - i), "body", "body", base=.6, tip_from=.45, rows=1, fine=False)
    m.both(scales)
    duck_rest(m, "face", "bill", "body", [
        ("mark", [(.020, .175), (.095, .183), (.182, .200)], .013, .011, .0050, None),
        ("pale", [(.010, .154), (.062, .158), (.112, .168)], .023, .021, .0070, None),
        ("spec", [(.006, .154), (.056, .158), (.100, .166)], .017, .015, .0084, None),
        ("mark", [(-.030, .189), (.040, .193), (.128, .199)], .018, .016, .0092, "pale"),
        ("body", [(-.076, .170), (-.020, .165), (.052, .168)], .031, .031, .0104, "mark")],
        ("body", "mark", "spec"), "face", "pale", under="pale")
    m.wake(.105, "pale")
    return m


def fluffy(name, paints, h=0.0, ramp=.030):
    """A chick a few days old: two balls of down, a stub of a tail, wings no bigger than a thumb. It stands on its feet."""
    m = Bird(name, 0.0042, 760, paints, ramp=ramp, tie=0.016)
    m.bone("body", None, (0, .074, .006))
    m.bone("head", "body", (0, .106 + h * .5, -.026))
    m.ball((0, .076, .008), (.045, .043, .054), "down", "body", .02, turn=(10, 0, 0))
    m.ball((0, .080, -.016), (.040, .040, .040), "down", "body", .02)
    m.roll((0, .086, .040), (0, .100, .076), .026, .007, "down", "body", .03)
    if h:
        m.roll((0, .100, -.024), (0, .130 + h, -.034), .030, .027, "down", ("body", "head"), .03)
    m.ball((0, .138 + h, -.032), (.0405, .0385, .0400), "down", "head", .026)
    m.ball((0, .128 + h, -.046), (.031, .026, .032), "down", "head", .014)
    return m


def duckling(name="duckling", paints=None, h=0.0, cap=True):
    """Yellow down with a brown cap, a line through its eye and brown wings. `h`: how much longer its neck is (a cygnet's)."""
    m = fluffy(name, paints or {"down": ("ffd95c", "e0a63c"), "brown": ("9a6f42", "6f4c30"), "bill": ("c98a4e", "96603a"), "pale": ("fff6d4", "e8d29c"), "ink": INK}, h)
    if cap:
        m.ball((0, .168, -.022), (.030, .022, .040), "brown", how="paint", turn=(-14, 0, 0))
        m.both(lambda s: m.roll((.040 * s, .1395, -.066), (.040 * s, .1390, -.020), .0052, .0058, "brown", how="paint"))
        m.ball((0, .128, .026), (.036, .040, .052), "brown", how="paint", turn=(-16, 0, 0))
    m.ball((0, .098, -.054), (.034, .022, .026), "pale", how="paint")
    m.loft([(0, .1300 + h, -.072, .0132, .0088, .0060), (0, .1250 + h, -.084, .0116, .0056, .0034), (0, .1230 + h, -.096, .0122, .0034, .0026), (0, .1240 + h, -.1045, .0050, .0012, .0012)], "bill", "head", 7, 2)
    m.bone("jaw", "head", (0, .1245 + h, -.070))
    m.loft([(0, .1232 + h, -.072, .0104, .0026, .0034), (0, .1205 + h, -.085, .0098, .0016, .0024), (0, .1200 + h, -.0985, .0060, .0010, .0012)], "bill", "jaw", 6, 1)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, .1430 + h, -.036), (.80, .06, -.60), .0092, lid="down", show=.36, sides=8)
        m.leg(s, (.019, .052, .010), (.020, .032, .015), (.021, .004, .004), .0040, "bill", toe=.025, spread=28, hallux=.3, web="bill", sides=5, toe_thick=.6)
        m.roll((.019 * s, .054, .010), (.020 * s, .034, .015), .015, .0065, "down", ("body", "leg_" + n), .014)
        # A wing like a thumb: it is flapped, not opened.
        m.bone("fold_" + n, "body", (.038 * s, .094, -.012))
        m.plume(s, [(-.014, .090), (.012, .087), (.036, .084)], .0135, .0135, .0080, "brown", "fold_" + n, base=.75, tip_from=.62, rows=2, floor=.006, both=True, fine=True)
    m.both(side)
    m.bone("tail", "body", (0, .096, .058))
    m.roll((0, .098, .062), (0, .108, .086), .013, .003, "brown", "tail", .014, flat=((0, 1, 0), .55))
    m.wake(.040, "pale", .009, 14, .13, .055)
    m.mark("top", (0, .180 + h, -.032))
    m.mark("back", (0, .120, .02))
    m.mark("bill", (0, .1240 + h, -.1045))
    return m


def cygnet():
    """A swan's child: grey down, a longer neck, a dark bill with a pink root."""
    return duckling("cygnet", {"down": ("cfcac2", "9c98a0"), "brown": ("b9b3ae", "88848e"), "bill": ("6f5f66", "4d4149"), "pale": ("f3efe6", "cbc6c2"), "ink": INK}, .030, False)


def chick():
    """The hen's yellow chick: rounder, more upright, a tiny sharp bill and pink feet."""
    m = fluffy("chick", {"down": ("ffdf66", "e6ab3e"), "soft": ("fff0a8", "f0c868"), "bill": ("f29b4c", "c46e34"), "white": WHITE, "ink": INK})
    m.ball((0, .068, -.034), (.034, .034, .026), "soft", how="paint")
    m.loft([(0, .1318, -.068, .0086, .0066, .0042), (0, .1302, -.079, .0052, .0042, .0026), (0, .1272, -.0895, .0006, .0006)], "bill", "head", 6, 1)
    m.bone("jaw", "head", (0, .1286, -.066))
    m.loft([(0, .1284, -.0675, .0058, .0020, .0026), (0, .1272, -.0745, .0034, .0014, .0016), (0, .1268, -.0805, .0005, .0005)], "bill", "jaw", 6, 1)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, .1410, -.036), (.80, .04, -.60), .0092, lid="down", show=.36, sides=8)
        m.leg(s, (.017, .050, .006), (.018, .032, .012), (.019, .004, .002), .0032, "bill", toe=.022, spread=32, hallux=.55, sides=4)
        m.roll((.017 * s, .052, .006), (.018 * s, .035, .012), .015, .006, "down", ("body", "leg_" + n), .014)
        m.bone("fold_" + n, "body", (.038 * s, .094, -.012))
        m.plume(s, [(-.014, .090), (.014, .083), (.036, .074)], .0140, .0140, .0080, "down", "fold_" + n, base=.75, tip_from=.6, rows=2, floor=.006, both=True, fine=True)
    m.both(side)
    m.bone("tail", "body", (0, .094, .056))
    m.roll((0, .094, .060), (0, .106, .078), .012, .003, "down", "tail", .016)
    # A tuft that will not lie down.
    m.fin([(-.006, .172, -.030), (.002, .188, -.024), (.007, .173, -.028)], "down", "head", .004)
    m.fin([(-.003, .173, -.024), (-.004, .184, -.014), (.005, .172, -.022)], "down", "head", .004)
    m.mark("top", (0, .180, -.032))
    m.mark("back", (0, .118, .02))
    m.mark("bill", (0, .1278, -.0855))
    return m


# ------------------------------------------------------------ long necks

def long_neck(m, line, joints, paint, melt=.04):
    """A neck along `line` (x, y, z, r: from inside the breast to the head) with a bone at each of `joints`; the last is the head's."""
    names = ["body"]
    for i, at in enumerate(joints):
        name = "head" if i == len(joints) - 1 else "neck%d" % (i + 1)
        m.bone(name, names[-1], at)
        names.append(name)
    pts = curve(np.array(line, F), 4)
    starts = [0] + [int(np.argmin(np.linalg.norm(pts[:, :3] - np.array(at, F), axis=1))) for at in joints]
    for i in range(len(pts) - 1):
        bone = names[max(k for k in range(len(names)) if starts[k] <= i)]
        m.roll(pts[i][:3], pts[i + 1][:3], float(pts[i][3]), float(pts[i + 1][3]), paint, bone, melt if i < 2 else .006)


def swan():
    """The whooper swan, the national bird of Finland: white all over, its neck an S, its bill yellow with a black tip."""
    m = Bird("swan", 0.0100, 1500, {
        "white": ("fffef6", "cdd5dd"), "soft": ("f3f1ea", "b4bfca"), "bill": ("f8c63e", "cf942d"), "black": ("38343c", "242129"), "ink": INK, "leg": ("5a5660", "3d3a45")},
        ramp=.05, tie=.034)
    m.bone("body", None, (0, .300, .020))
    # A boat with a proud breast and a tail that turns up.
    m.ball((0, .292, .040), (.150, .114, .240), "white", "body", .04, turn=(7, 0, 0))
    m.ball((0, .310, -.115), (.124, .120, .122), "white", "body", .06)
    m.roll((0, .312, .180), (0, .388, .375), .098, .026, "white", "body", .08, flat=((0, 1, 0), .75))
    long_neck(m, [(0, .335, -.130, .088), (0, .400, -.226, .058), (0, .490, -.262, .044), (0, .590, -.240, .0385), (0, .690, -.196, .0365), (0, .775, -.192, .0375), (0, .806, -.222, .036)],
              [(0, .365, -.180), (0, .450, -.254), (0, .545, -.254), (0, .640, -.218), (0, .730, -.190), (0, .790, -.200)], "white")
    m.ball((0, .806, -.232), (.0385, .0375, .054), "white", "head", .02, turn=(-8, 0, 0))
    m.ball((0, .795, -.262), (.0300, .0260, .036), "white", "head", .02, turn=(-14, 0, 0))
    # The bill: long, straight, yellow as far as the nostrils.
    m.loft([(0, .7975, -.280, .0215, .0185, .0140), (0, .7870, -.308, .0180, .0128, .0088), (0, .7790, -.336, .0165, .0086, .0060)], "bill", "head", 8, 2)
    m.loft([(0, .7790, -.334, .0168, .0089, .0062), (0, .7735, -.360, .0162, .0060, .0045), (0, .7725, -.376, .0125, .0036, .0032), (0, .7730, -.384, .0030, .0010, .0010)], "black", "head", 8, 1)
    m.bone("jaw", "head", (0, .7830, -.276))
    m.loft([(0, .7800, -.284, .0165, .0040, .0070), (0, .7715, -.318, .0140, .0030, .0046), (0, .7665, -.350, .0135, .0022, .0036), (0, .7665, -.374, .0040, .0010, .0012)], "black", "jaw", 7, 1)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, .8110, -.240), (.84, .10, -.53), .0112, lid="white", show=.36, sides=9)
        m.leg(s, (.062, .232, .060), (.064, .120, .086), (.068, .013, .040), .0135, "leg", toe=.092, spread=27, hallux=.3, web="leg", sides=6, toe_thick=.6)
        m.roll((.062 * s, .235, .060), (.064 * s, .130, .084), .052, .020, "white", ("body", "leg_" + n), .04)
        m.bone("fold_" + n, "body", (.100 * s, .345, -.090))
        m.wing(s, (.092, .372, -.085), (.370, .372, -.165), (.505, .372, -.130), .200, .370, "white", "white", "soft", under="soft", inner=4, outer=7, lead=.026, thick=.007, ribs=False)
        # Folded they cover its whole back: long quills behind, then rounder and rounder ones.
        for paint, line, above, below, lift, both in (
                ("soft", [(.08, .356), (.24, .378), (.400, .414)], .025, .021, .012, True),
                ("white", [(-.01, .320), (.15, .330), (.345, .376)], .058, .054, .018, True),
                ("soft", [(-.04, .370), (.12, .390), (.310, .420)], .036, .034, .027, True),
                ("white", [(-.09, .336), (.06, .341), (.235, .372)], .058, .056, .032, False),
                ("white", [(-.175, .328), (-.06, .331), (.100, .350)], .056, .060, .038, False)):
            m.plume(s, line, above, below, lift, paint, "fold_" + n, base=.60, tip_from=.62, rows=3, floor=.014, both=both)
    m.guide("roll", (0, .345, .180), (0, .400, .470), .078, .016, "white", "body", .06)
    m.both(side)
    m.bone("tail", "body", (0, .382, .345))
    m.fan((0, .382, .343), [(0, .416, .455), (.022, .416, .451), (.044, .413, .435)], .027, "white", (0, 1, -.2), edge="soft", thick=.005, base=.75, tip_from=.66, blunt=2.0, bow=.15, rows=1, rib_too=False, stick=.014)
    m.wake(.238, "white", .022, 20, .52, .20)
    m.mark("top", (0, .846, -.225))
    m.mark("back", (0, .410, .03))
    m.mark("bill", (0, .7730, -.384))
    return m


def long_legs(m, hip, ankle, foot, thick, paint, thigh, bare, toe, thigh_r):
    """The legs of a wader: a feathered thigh, then bare and thin all the way. `bare`: how far down the thigh is feathered (0 to 1)."""
    def side(s):
        n = "l" if s < 0 else "r"
        m.leg(s, hip, ankle, foot, thick, paint, toe=toe, spread=32, hallux=.45, sides=5, knob=1.45, toe_thick=.7)
        h, a = np.array(hip, F) * (s, 1, 1), np.array(ankle, F) * (s, 1, 1)
        low = h + (a - h) * bare
        m.roll(h, low, thigh_r[0], thigh_r[1], thigh, ("body", "leg_" + n), .03)
        m.tube([h + (a - h) * (bare - .12), a], [thick * 1.05, thick * 1.12], paint, "leg_" + n, 5, per=1)
    m.both(side)


def crane():
    """The crane of the sakura planet: white and black with a red cap, black plumes over its tail; in other paints the grey one."""
    m = Bird("crane", 0.0092, 1250, {
        "white": ("fffdf4", "cfd6dc"), "dark": ("3a3843", "25242c"), "red": ("e8503f", "b0333a"), "bill": ("b7a77e", "8a7c5e"), "ink": INK, "leg": ("4e4b55", "35323c"), "soft": ("f1efe8", "b9c2cc")},
        ramp=.045, tie=.03)
    m.bone("body", None, (0, .600, .010))
    m.ball((0, .603, .015), (.093, .094, .178), "white", "body", .03, turn=(8, 0, 0))
    m.ball((0, .632, -.090), (.074, .080, .080), "white", "body", .05)
    m.roll((0, .600, .120), (0, .556, .262), .062, .018, "white", "body", .06, flat=((0, 1, 0), .8))
    long_neck(m, [(0, .650, -.105, .056), (0, .712, -.172, .036), (0, .800, -.205, .0270), (0, .890, -.196, .0235), (0, .975, -.170, .0220), (0, 1.040, -.168, .0230), (0, 1.066, -.190, .024)],
              [(0, .680, -.140), (0, .760, -.196), (0, .848, -.204), (0, .934, -.184), (0, 1.010, -.167), (0, 1.052, -.176)], "dark")
    m.ball((0, 1.068, -.196), (.0310, .0305, .0430), "white", "head", .014, turn=(-6, 0, 0))
    m.ball((0, 1.062, -.218), (.0225, .0215, .0280), "white", "head", .014)
    # Its throat and neck are black, the back of its head is white, and it wears a red cap.
    m.ball((0, .690, -.140), (.030, .030, .030), "dark", how="paint")
    m.both(lambda s: m.ball((.022 * s, 1.052, -.222), (.018, .020, .030), "dark", how="paint"))
    m.ball((0, 1.030, -.200), (.030, .022, .040), "dark", how="paint")
    m.ball((0, 1.098, -.206), (.0285, .0185, .037), "red", how="paint", turn=(-14, 0, 0))
    m.loft([(0, 1.0610, -.236, .0130, .0125, .0100), (0, 1.0560, -.270, .0088, .0078, .0058), (0, 1.0480, -.320, .0050, .0044, .0036), (0, 1.0420, -.364, .0008, .0008, .0008)], "bill", "head", 7, 1)
    m.bone("jaw", "head", (0, 1.0520, -.234))
    m.loft([(0, 1.0500, -.238, .0105, .0030, .0060), (0, 1.0465, -.274, .0070, .0022, .0042), (0, 1.0400, -.322, .0040, .0016, .0024), (0, 1.0370, -.352, .0006, .0006, .0006)], "bill", "jaw", 6, 1)
    long_legs(m, (.036, .545, .020), (.040, .318, .050), (.044, .012, .018), .0084, "leg", "white", .42, .072, (.040, .016))
    m.guide("roll", (0, .612, .140), (0, .520, .360), .050, .016, "white", "body", .05)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, 1.0715, -.204), (.84, .08, -.53), .0108, lid="dark", iris="bill", pupil=46.0, show=.36, sides=9)
        m.bone("fold_" + n, "body", (.070 * s, .650, -.070))
        m.wing(s, (.060, .676, -.066), (.300, .676, -.142), (.425, .676, -.110), .185, .340, "white", "dark", None, under="soft", inner=4, outer=6, lead=.022, thick=.006, hand_flight="white")
        for paint, line, above, below, lift, both in (
                ("dark", [(.05, .618), (.18, .600), (.300, .520)], .036, .034, .014, True),
                ("dark", [(.04, .640), (.17, .632), (.330, .548)], .030, .030, .024, True),
                ("white", [(-.03, .618), (.08, .612), (.205, .580)], .050, .050, .020, False),
                ("white", [(-.125, .640), (-.05, .636), (.090, .622)], .044, .050, .027, False)):
            m.plume(s, line, above, below, lift, paint, "fold_" + n, base=.60, tip_from=.62, rows=3, floor=.010, both=both)
    m.both(side)
    # The plumes that hang over its tail like a skirt.
    for s in (-1, 1):
        n = "fold_l" if s < 0 else "fold_r"
        for x, z, y, w in ((.030, .370, .470, .022), (.052, .330, .478, .020), (.012, .390, .500, .020)):
            m.feather([(x * .8 * s, .642, .120), (x * s, .624, .250), (x * 1.15 * s, y, z)], w, "dark", n, (s * .3, 1, .4), base=.7, tip_from=.6, blunt=1.8, thick=.005, bow=.2, rows=2, rib_too=False)
    m.bone("tail", "body", (0, .574, .220))
    m.fan((0, .574, .218), [(0, .528, .350), (.018, .528, .346), (.036, .526, .334)], .022, "white", (0, 1, .3), edge="soft", thick=.004, base=.75, tip_from=.66, blunt=2.0, bow=.15, rows=1, rib_too=False, stick=.010)
    m.mark("top", (0, 1.102, -.200))
    m.mark("back", (0, .700, .02))
    m.mark("bill", (0, 1.0420, -.364))
    return m


def heron():
    """The grey heron: a yellow dagger of a bill, a black plume over its eye, its neck folded like an S."""
    m = Bird("heron", 0.0090, 1250, {
        "grey": ("a9b4c0", "7a8697"), "white": ("fbf8ee", "cfd1d2"), "dark": ("3b3b48", "26252f"), "bill": ("f2b03f", "c57f2b"), "ink": INK, "slate": ("7d8a9c", "596577"), "leg": ("a08a5c", "766242"), "gold": ("ffd75a", "d9a231")},
        ramp=.045, tie=.03)
    m.bone("body", None, (0, .510, .010))
    m.ball((0, .515, .015), (.088, .090, .165), "grey", "body", .03, turn=(20, 0, 0))
    m.ball((0, .560, -.075), (.072, .082, .076), "grey", "body", .05)
    m.roll((0, .495, .110), (0, .425, .230), .060, .017, "grey", "body", .06, flat=((0, 1, 0), .8))
    long_neck(m, [(0, .575, -.090, .056), (0, .602, -.165, .042), (0, .660, -.208, .0310), (0, .728, -.186, .0265), (0, .790, -.138, .0245), (0, .850, -.128, .0245), (0, .888, -.156, .025)],
              [(0, .590, -.130), (0, .634, -.196), (0, .696, -.202), (0, .760, -.162), (0, .822, -.128), (0, .872, -.138)], "grey")
    m.ball((0, .894, -.168), (.0305, .0290, .0450), "white", "head", .014, turn=(-4, 0, 0))
    m.ball((0, .888, -.196), (.0225, .0205, .0300), "white", "head", .014)
    # White in front, with dashes of black down its throat.
    m.rope([(0, .860, -.176), (0, .800, -.168), (0, .730, -.216), (0, .660, -.242), (0, .600, -.205), (0, .540, -.150)], [.026, .024, .026, .032, .040, .040], "white", how="paint")
    m.both(lambda s: m.rope([(.007 * s, .745, -.216), (.010 * s, .690, -.242), (.012 * s, .630, -.232), (.014 * s, .585, -.200)], [.0065, .0075, .0075, .0060], "dark", how="paint"))
    m.both(lambda s: m.roll((.026 * s, .908, -.186), (.022 * s, .910, -.122), .0085, .0110, "dark", how="paint"))
    m.ball((0, .455, .020), (.060, .044, .110), "white", how="paint", turn=(20, 0, 0))
    m.loft([(0, .8900, -.214, .0145, .0135, .0105), (0, .8850, -.252, .0100, .0090, .0068), (0, .8780, -.310, .0058, .0052, .0040), (0, .8730, -.362, .0008, .0008, .0008)], "bill", "head", 7, 1)
    m.bone("jaw", "head", (0, .8800, -.212))
    m.loft([(0, .8780, -.216, .0118, .0032, .0066), (0, .8745, -.256, .0080, .0024, .0048), (0, .8685, -.312, .0046, .0018, .0028), (0, .8660, -.350, .0006, .0006, .0006)], "bill", "jaw", 6, 1)
    long_legs(m, (.034, .458, .015), (.037, .270, .042), (.040, .011, .012), .0076, "leg", "grey", .42, .070, (.040, .015))
    m.guide("roll", (0, .505, .120), (0, .380, .320), .050, .016, "grey", "body", .05)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, .8985, -.180), (.86, .06, -.50), .0100, lid="white", iris="gold", pupil=48.0, show=.36, sides=9)
        m.bone("fold_" + n, "body", (.068 * s, .570, -.060))
        m.wing(s, (.058, .590, -.056), (.290, .590, -.126), (.410, .590, -.094), .185, .320, "grey", "dark", "slate", under="slate", inner=4, outer=6, lead=.022, thick=.006)
        for paint, line, above, below, lift, both in (
                ("dark", [(.05, .500), (.16, .452), (.285, .365)], .034, .030, .014, True),
                ("slate", [(.02, .528), (.13, .490), (.265, .400)], .034, .036, .020, True),
                ("grey", [(-.05, .556), (.05, .528), (.180, .452)], .038, .050, .017, False),
                ("grey", [(-.115, .585), (-.03, .572), (.080, .532)], .042, .048, .027, False)):
            m.plume(s, line, above, below, lift, paint, "fold_" + n, base=.60, tip_from=.62, rows=3, floor=.010, both=both)
        # The black patch on its shoulder.
        m.plume(s, [(-.135, .572), (-.100, .560), (-.055, .545)], .020, .022, .030, "dark", "fold_" + n, base=.60, tip_from=.6, rows=2, floor=.010)
        # The plume behind its eye, and the long thin feathers on its breast.
        m.feather([(.020 * s, .908, -.128), (.016 * s, .900, -.080), (.012 * s, .872, -.030)], .0060, "dark", "head", (s, .5, 0), base=.9, tip_from=.4, blunt=1.2, thick=.003, bow=0, rows=2, rib_too=False)
        m.feather([(.018 * s, .600, -.196), (.022 * s, .545, -.190), (.020 * s, .478, -.165)], .0085, "white", "body", (s * .3, 0, -1), base=.7, tip_from=.5, blunt=1.3, thick=.003, bow=0, rows=2, rib_too=False)
    m.both(side)
    m.bone("tail", "body", (0, .450, .195))
    m.fan((0, .450, .193), [(0, .382, .305), (.017, .382, .302), (.034, .380, .292)], .021, "slate", (0, 1, .5), edge="slate", thick=.004, base=.75, tip_from=.66, blunt=2.0, bow=.15, rows=1, rib_too=False, stick=.010)
    m.mark("top", (0, .925, -.168))
    m.mark("back", (0, .600, .02))
    m.mark("bill", (0, .8730, -.362))
    return m


# ------------------------------------------------------------ the farm

def fowl(m, h, body, neck, comb, wattle, tail_root, thigh="body"):
    """What a hen and a rooster share. `h`: how much taller it holds itself. comb: its teeth as (z, height); wattle: how long."""
    m.bone("body", None, (0, .185 + h * .5, .010))
    long_neck(m, [(0, .215 + h * .6, -.060, .064), (0, .262 + h * .8, -.094, .044), (0, .305 + h, -.110, .0335), (0, .338 + h, -.114, .031)],
              [(0, .228 + h * .7, -.074), (0, .276 + h * .9, -.100), (0, .318 + h, -.110)], neck)
    m.ball((0, .342 + h, -.120), (.0315, .0305, .0360), neck, "head", .014)
    # A red face round the eye, a comb, and what hangs under the bill.
    m.both(lambda s: m.ball((.026 * s, .341 + h, -.134), (.016, .0165, .021), "red", how="paint"))
    m.loft([(0, .3440 + h, -.146, .0115, .0100, .0075), (0, .3405 + h, -.160, .0080, .0070, .0045), (0, .3310 + h, -.1775, .0010, .0010, .0010)], "bill", "head", 7, 1)
    m.bone("jaw", "head", (0, .3370 + h, -.146))
    m.loft([(0, .3345 + h, -.148, .0090, .0030, .0045), (0, .3315 + h, -.159, .0060, .0020, .0030), (0, .3290 + h, -.1695, .0006, .0006, .0006)], "bill", "jaw", 6, 1)
    low = [(0, .366 + h, z) for z, _ in comb]
    grid = []
    for i, (z, high) in enumerate(comb):
        grid.append([(0, .360 + h - .010 * abs(i / (len(comb) - 1) - .4), z + .003), (0, .368 + h + high, z + .006 * (i / len(comb)))])
    m.sheet(grid, "red", "head", (1, 0, 0), .010 + h * .12, round_rim=.2)
    for s in (-1, 1):
        m.bead((.0085 * s, .322 + h - wattle * .62, -.1475), (.0058, wattle, .0085), "red", "jaw", (8, 0, 6 * s), 7)
    m.both(lambda s: m.eye(s, (0, .3480 + h, -.130), (.90, .06, -.42), .0092, lid=neck, iris="bill", pupil=50.0, show=.36, sides=9))


def hen():
    """The hen: a round boat with its tail up, a small red comb, a bustle of feathers and yellow feet."""
    m = Bird("hen", 0.0068, 1200, {
        "body": ("cc7a42", "9c5632"), "neck": ("eab062", "c0803f"), "wing": ("b7652f", "874524"), "tail": ("4f4048", "342a33"), "red": ("e2483e", "aa2f35"), "bill": ("f3b64c", "c4842e"), "ink": INK, "white": WHITE},
        ramp=.034, tie=.024)
    fowl(m, 0.0, "body", "neck", [(-.146, .004), (-.140, .016), (-.133, .008), (-.126, .021), (-.118, .010), (-.110, .018), (-.102, .004)], .013, None)
    m.ball((0, .178, .015), (.092, .082, .112), "body", "body", .03, turn=(-10, 0, 0))
    m.ball((0, .182, -.062), (.078, .078, .070), "body", "body", .05)
    m.roll((0, .205, .075), (0, .300, .158), .066, .022, "body", "body", .06, flat=((1, 0, 0), .8))

    def side(s):
        n = "l" if s < 0 else "r"
        m.leg(s, (.034, .135, .020), (.036, .078, .036), (.038, .0075, .012), .0066, "bill", toe=.044, spread=33, hallux=.55, sides=5, toe_thick=.7)
        m.roll((.034 * s, .138, .020), (.036 * s, .086, .034), .040, .014, "body", ("body", "leg_" + n), .03)
        # The collar: pointed feathers that lie over its shoulders.
        for z, y, z2, y2, w in ((-.100, .262, -.092, .176, .017), (-.076, .262, -.056, .180, .018), (-.050, .258, -.018, .196, .018)):
            m.plume(s, [(z, y), ((z + z2) / 2, (y + y2) / 2), (z2, y2)], w, w, .0085, "neck", "body", base=.8, tip_from=.45, blunt=1.4, rows=1, floor=.004, fine=False)
        m.bone("fold_" + n, "body", (.066 * s, .218, -.030))
        m.wing(s, (.050, .226, -.034), (.150, .226, -.070), (.200, .226, -.055), .090, .135, "body", "wing", "neck", under="neck", inner=3, outer=5, lead=.012, thick=.004)
        m.plume(s, [(.010, .196), (.070, .200), (.138, .226)], .024, .022, .0060, "wing", "fold_" + n, base=.65, tip_from=.6, rows=3, floor=.010, both=True)
        m.plume(s, [(-.015, .204), (.050, .204), (.108, .222)], .032, .030, .0085, "neck", "fold_" + n, base=.65, tip_from=.62, rows=2, floor=.010)
        m.plume(s, [(-.052, .208), (.005, .204), (.080, .214)], .037, .037, .0110, "body", "fold_" + n, base=.60, tip_from=.62, rows=3, floor=.010)
    m.both(side)
    m.bone("tail", "body", (0, .262, .120))
    # A tent of a tail, standing on its edge.
    for s in (-1, 1):
        for x, y, z, w in ((.006, .372, .182, .026), (.014, .352, .216, .026), (.020, .318, .232, .024)):
            m.feather([(.010 * s, .262, .112), (x * s * .9, (.262 + y) / 2 + .006, (.112 + z) / 2), (x * s, y, z)], w, "tail", "tail", (s, .25, .1), base=.62, tip_from=.7, blunt=2.2, thick=.004, bow=.1, rows=1, rib_too=False)
    m.mark("top", (0, .392, -.124))
    m.mark("back", (0, .262, .02))
    m.mark("bill", (0, .331, -.1775))
    return m


def rooster():
    """The rooster: chest out, a comb like a crown, a golden cape and a fountain of green feathers."""
    h = .090
    m = Bird("rooster", 0.0072, 1300, {
        "body": ("3f5a5a", "28393f"), "neck": ("f6b448", "cf7d2e"), "wing": ("b8522f", "853524"), "tail": ("2f7f68", "1e5148"), "red": ("ea4a3c", "b02f35"), "bill": ("f3b64c", "c4842e"), "ink": INK, "white": WHITE},
        ramp=.034, tie=.024)
    fowl(m, h, "body", "neck", [(-.152, .006), (-.146, .030), (-.137, .014), (-.128, .042), (-.117, .018), (-.106, .044), (-.095, .018), (-.084, .034), (-.076, .006)], .023, None)
    m.ball((0, .218, .015), (.088, .082, .112), "body", "body", .03, turn=(10, 0, 0))
    m.ball((0, .236, -.062), (.077, .084, .070), "body", "body", .05)
    m.roll((0, .240, .080), (0, .300, .150), .060, .024, "wing", "body", .06, flat=((1, 0, 0), .8))
    m.ball((0, .310, .030), (.056, .060, .090), "wing", how="paint")

    def side(s):
        n = "l" if s < 0 else "r"
        m.leg(s, (.034, .172, .016), (.037, .098, .038), (.039, .008, .010), .0074, "bill", toe=.050, spread=33, hallux=.55, sides=5, toe_thick=.7)
        m.roll((.034 * s, .176, .016), (.037 * s, .108, .035), .044, .015, "body", ("body", "leg_" + n), .03)
        m.tube([(.037 * s, .046, .024), (.036 * s, .050, .044)], [.0042, .0012], "bill", "shin_" + n, 4, 1)
        for z, y, z2, y2, w in ((-.104, .330, -.104, .210, .018), (-.084, .334, -.070, .206, .019), (-.060, .330, -.030, .220, .020), (-.036, .322, .008, .246, .020)):
            m.plume(s, [(z, y), ((z + z2) / 2, (y + y2) / 2), (z2, y2)], w, w, .0095, "neck", "body", base=.8, tip_from=.4, blunt=1.3, rows=2, floor=.004, fine=False)
        m.bone("fold_" + n, "body", (.066 * s, .262, -.030))
        m.wing(s, (.050, .274, -.034), (.160, .274, -.070), (.215, .274, -.055), .095, .150, "wing", "tail", "neck", under="body", inner=3, outer=5, lead=.012, thick=.004)
        m.plume(s, [(.010, .232), (.070, .226), (.140, .238)], .024, .022, .0060, "tail", "fold_" + n, base=.65, tip_from=.6, rows=3, floor=.010, both=True)
        m.plume(s, [(-.015, .238), (.050, .234), (.108, .240)], .030, .028, .0085, "neck", "fold_" + n, base=.65, tip_from=.62, rows=2, floor=.010)
        m.plume(s, [(-.052, .246), (.005, .240), (.080, .240)], .036, .036, .0110, "wing", "fold_" + n, base=.60, tip_from=.62, rows=3, floor=.010)
        # Long golden feathers hang over his flanks.
        for z, y, z2, y2 in ((.066, .296, .100, .206), (.094, .300, .136, .222)):
            m.plume(s, [(z, y), ((z + z2) / 2 - .004, (y + y2) / 2 + .01), (z2, y2)], .014, .014, .0090, "neck", "body", base=.8, tip_from=.35, blunt=1.2, rows=2, floor=.012, fine=False)
    m.both(side)
    m.bone("tail", "body", (0, .298, .120))
    # The fountain: long feathers that rise, bend over and hang.
    for s in (-1, 1):
        for i, (x, y1, z1, y2, z2, y3, z3, w, paint) in enumerate((
                (.004, .460, .150, .520, .240, .450, .335, .017, "tail"), (.012, .425, .190, .470, .285, .385, .365, .018, "tail"), (.020, .385, .205, .405, .295, .315, .350, .018, "body"),
                (.026, .350, .200, .350, .270, .268, .310, .017, "tail"), (.010, .420, .150, .455, .205, .410, .262, .020, "body"))):
            m.feather([(.010 * s, .292, .112), (x * s * .8, y1, z1), (x * s * 1.1, y2, z2), (x * s * 1.5, y3, z3)], w, paint, "tail", (s, .15, 0), base=.75, tip_from=.80, blunt=1.5, thick=.005, bow=.1, rows=7, rib_too=False)
    m.mark("top", (0, .500, -.124))
    m.mark("back", (0, .310, .02))
    m.mark("bill", (0, .331 + h, -.1775))
    return m


MODELS = {"bird_tit": tit, "bird_finch": finch, "bird_robin": robin, "bird_longtail": longtail, "duck": duck, "duck_hen": duck_hen, "duckling": duckling, "cygnet": cygnet, "chick": chick,
          "swan": swan, "crane": crane, "heron": heron, "hen": hen, "rooster": rooster}
