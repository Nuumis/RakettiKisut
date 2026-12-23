"""The frame that everything on the hero is sculpted on: where her or his joints are, how
the skin and the clothes follow them, and how sharp the paint is. hero.py (body, head, ears, tails),
hero_hair.py and hero_wear.py use it; scripts/hero_body.gd is the other half, in the game.

The hero is sculpted with the arms held out and the legs a little apart (ARM_OUT, LEG_OUT), so
that sleeves and trouser legs do not melt into the rest. In the game the zero pose has the arms
and legs straight down, as girl.gd counts its angles; hero_body.gd turns the one into the other.

    m = Hero("wear_tee", tris=1600, paints={"cloth": (...), "trim": (...), "inside": (...)})
    m.ball((0, .5, 0), (.1, .1, .09), "cloth")            # on the body: measured from the ground
    a = m.limb("arm_r")                                   # on an arm: measured from the shoulder, the arm hanging
    a.roll((0, 0, 0), (0, -.07, 0), .05, .055, "cloth")

Nobody says which bone a thing follows: every point follows the bones nearest to it, by the same
rule in the skin and in all clothes, so that they bend alike and nothing pokes through. Only a skirt
(or the skirts of a coat) says from what height it hangs loose: Hero(..., skirt=(top, full)).
"""
import json
import os
import struct

import numpy as np

import clay
from clay import F, Model

MODELS = {}

_turned = clay.turned


def turned(turn):
    """As in clay.py, but a 3x3 matrix may be given too."""
    if isinstance(turn, np.ndarray) and turn.shape == (3, 3):
        return turn.astype(F)
    return _turned(turn)


clay.turned = turned

# ---- where the joints are (the same places as in girl.gd), and how far out the limbs are held here
ARM_OUT, LEG_OUT = 58.0, 9.0
SHOULDER, HIP = np.array((.12, .575, 0), F), np.array((.075, .31, 0), F)
UPPER, LOWER = .115, .126                    # shoulder to elbow, elbow to the middle of the hand
THIGH, SHIN = .13, .13                       # hip to knee, knee to ankle
CHEST = np.array((0, .47, 0), F)
# The skirt hangs from six bones round the waist. Straight ahead (-Z) is 0 degrees, her right side 90.
SKIRT_TURNS = (-30.0, 30.0, 90.0, 150.0, -150.0, -90.0)
SKIRT_AT, SKIRT_WIDE = .455, .085
BONES = ("body", "chest", "arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r", "shin_l", "shin_r", "foot_l", "foot_r",
         "skirt_0", "skirt_1", "skirt_2", "skirt_3", "skirt_4", "skirt_5")


def _z(deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]], F)


def frame(bone):
    """Where a bone is in the sculpted pose: its joint and its turn. Its own measures are those of the limb hanging straight down."""
    side = -1.0 if bone.endswith("_l") else 1.0
    mirror = np.array((side, 1, 1), F)
    out = _z(ARM_OUT * side) if bone[:3] in ("arm", "for") else _z(LEG_OUT * side)
    if bone[:3] == "arm":
        return SHOULDER * mirror, out
    if bone[:3] == "for":
        return SHOULDER * mirror + out @ np.array((0, -UPPER, 0), F), out
    if bone[:3] == "leg":
        return HIP * mirror, out
    if bone[:4] == "shin":
        return HIP * mirror + out @ np.array((0, -THIGH, 0), F), out
    if bone[:4] == "foot":
        return HIP * mirror + out @ np.array((0, -THIGH - SHIN, 0), F), out
    if bone == "chest":
        return CHEST, np.eye(3, dtype=F)
    if bone[:5] == "skirt":
        a = np.radians(SKIRT_TURNS[int(bone[6:])])
        return np.array((np.sin(a) * SKIRT_WIDE, SKIRT_AT, -np.cos(a) * SKIRT_WIDE), F), np.eye(3, dtype=F)
    return np.zeros(3, F), np.eye(3, dtype=F)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def _segment(p, a, b, thick, thin, squash=1.0):
    q = p - a
    ab = b - a
    t = np.clip((q @ ab) / float(ab @ ab), 0, 1)
    d = q - t[:, None] * ab
    d[:, 2] *= squash
    return np.linalg.norm(d, axis=1) - (thick + (thin - thick) * t)


class Limb:
    """The measures of one bone: every shape is given as if the limb hung straight down from its joint at (0, 0, 0)."""

    def __init__(self, model, bone):
        self.model, self.bone, self.side = model, bone, -1.0 if bone.endswith("_l") else 1.0
        self.at, self.turn = frame(bone)

    def p(self, at):
        return self.at + self.turn @ np.asarray(at, F)

    def _r(self, turn):
        return self.turn @ turned(turn)

    def ball(self, at, size, paint=None, melt=.02, turn=(0, 0, 0), how="add"):
        return self.model.ball(self.p(at), size, paint, None, melt, self._r(turn), how)

    def roll(self, a, b, thick, thin=None, paint=None, melt=.02, how="add", flat=None):
        flat = None if flat is None else (self.turn @ np.asarray(flat[0], F), flat[1])
        return self.model.roll(self.p(a), self.p(b), thick, thin, paint, None, melt, how, flat)

    def rope(self, points, thick, paint=None, melt=.02, how="add", per=4, flat=None):
        flat = None if flat is None else (self.turn @ np.asarray(flat[0], F), flat[1])
        return self.model.rope([self.p(q) for q in points], thick, paint, None, melt, how, per, flat)

    def slab(self, at, size, paint=None, melt=.02, turn=(0, 0, 0), soft=.02, how="add"):
        return self.model.slab(self.p(at), size, paint, None, melt, self._r(turn), soft, how)

    def drum(self, a, b, thick, thin=None, paint=None, melt=.01, soft=.01, how="add"):
        return self.model.drum(self.p(a), self.p(b), thick, thin, paint, None, melt, soft, how)

    def ring(self, at, wide, thick, paint=None, melt=.01, turn=(0, 0, 0), how="add"):
        return self.model.ring(self.p(at), wide, thick, paint, None, melt, self._r(turn), how)

    def bead(self, at, size, paint, turn=(0, 0, 0), sides=10):
        return self.model.bead(self.p(at), size, paint, None, self._r(turn), sides)

    def tube(self, points, thick, paint, sides=6, per=3):
        return self.model.tube([self.p(q) for q in points], thick, paint, None, sides, per)

    def fin(self, outline, paint, thick=.006, bow=None):
        return self.model.fin([self.p(q) for q in outline], paint, None, thick, None if bow is None else self.p(bow))

    def ribbon(self, points, outs, wide, thick, paint, per=3):
        return self.model.ribbon([self.p(q) for q in points], [self.turn @ np.asarray(q, F) for q in outs], wide, thick, paint, per)


class Hero(Model):
    """worn: it follows the bones and knows its places for patterns (clothes, the skin); without it, it is
    a thing that hangs from a joint of its own (hair, ears, a tail).
    reach: how far round a border between two paints their amounts change; about as long as the
    edges of the thinned skin, then the border comes out as a clean line.
    crease: how deep a groove must be (metres) to be drawn as a dark line in it."""

    def __init__(self, name, cell=.01, tris=1800, paints=None, worn=True, skirt=None, reach=.03, crease=.012):
        super().__init__(name, cell, tris, paints)
        if len(self.paints) > 7:
            raise ValueError("%s: seven paints at most, the eighth is for the creases" % name)
        self.worn, self.skirt, self.reach, self.crease = worn, skirt, reach, crease
        self.kind = None         # 2: a hat; it has no bones, but patterns can be drawn on it (hero_worn.gdshader)
        self.hidden = None       # hidden(points) -> true where nobody ever sees the skin: it is left out
        self.loose = []          # [(points) -> weight 0..1, bone]: what follows one bone whatever is nearest
        self.sleeves = []        # the lumps that belong to the arms (limbs() tells)
        self._on_arm = False
        if worn:
            for bone in BONES:
                self.bones.append([bone, -1, [float(v) for v in frame(bone)[0]]])

    def limb(self, bone):
        return Limb(self, bone)

    def limbs(self, what, make):
        """Calls make(limb, side) for both arms, legs ... : limbs("arm", ...)."""
        self._on_arm = what in ("arm", "fore")
        for side in ("_l", "_r"):
            one = Limb(self, what + side)
            make(one, one.side)
        self._on_arm = False

    def _lump(self, how, *rest):
        lump = super()._lump(how, *rest)
        if self._on_arm and how == "add":
            self.sleeves.append(lump)
        return lump

    # ---- ropes in one piece: many times quicker than a lump for every little bit of them
    def chain(self, line, paint=None, melt=.02, how="add", flat=1.0, out=None):
        """A rope along the places `line` (x, y, z, how thick), `flat` times as thick in the ways `out` (one for each bit of it)."""
        line = np.asarray(line, F)
        a, ab = line[:-1, :3], line[1:, :3] - line[:-1, :3]
        over = 1.0 / np.maximum((ab * ab).sum(axis=1), 1e-10)
        r, more = np.maximum(line[:-1, 3], 1e-4), np.maximum(line[1:, 3], 1e-4) - np.maximum(line[:-1, 3], 1e-4)
        press = None
        if out is not None and flat != 1.0:
            out = np.broadcast_to(np.asarray(out, F), a.shape)
            press = out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)

        def far(p):
            q = p[:, None, :] - a
            t = np.clip(np.einsum("nmk,mk->nm", q, ab) * over, 0.0, 1.0)
            q -= t[:, :, None] * ab
            if press is not None:
                q += (np.einsum("nmk,mk->nm", q, press) * (1.0 / flat - 1.0))[:, :, None] * press
            return (np.sqrt(np.einsum("nmk,nmk->nm", q, q)) - (r + more * t)).min(axis=1)
        thick = line[:, 3:4]
        return self._lump(how, far, (line[:, :3] - thick).min(axis=0), (line[:, :3] + thick).max(axis=0), paint, None, melt)

    def rope(self, points, thick, paint=None, bone=None, melt=0.02, how="add", per=4, flat=None):
        if bone is not None:
            return super().rope(points, thick, paint, bone, melt, how, per, flat)
        line = clay.curve(np.column_stack([np.asarray(points, F), np.broadcast_to(np.asarray(thick, F), len(points))]), per)
        return self.chain(line, paint, melt, how, 1.0 if flat is None else flat[1], None if flat is None else flat[0])

    def ribbon(self, points, outs, wide, thick, paint, per=3):
        """An exact flat band along a smooth curve, its broad side facing `outs`: a strap, a brace, a lace. Like beads
        and tubes it keeps its sharp edges and its colour, however few triangles the clay under it is left with.
        wide and thick are half of what they are, and may be lists as long as `points`."""
        n = len(points)
        line = clay.curve(np.column_stack([np.asarray(points, F), np.asarray(outs, F), np.broadcast_to(np.asarray(wide, F), n), np.broadcast_to(np.asarray(thick, F), n)]), per)
        at, out, w, t = line[:, :3], line[:, 3:6], line[:, 6:7], line[:, 7:8]
        way = np.gradient(at, axis=0)
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        side = np.cross(way, out)
        side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
        out = np.cross(side, way)
        ring = [(-1, -1, (-.9, -.2)), (-.86, .8, (-.45, .9)), (0, 1.1, (0, 1)), (.86, .8, (.45, .9)), (1, -1, (.9, -.2)), (0, -1, (0, -1))]
        rows = np.stack([at + side * (x * w) + out * (y * t) for x, y, _n in ring], 1)
        ways = np.stack([side * k[0] + out * k[1] for _x, _y, k in ring], 1)
        ways /= np.linalg.norm(ways, axis=2, keepdims=True)
        k = len(ring)
        corners = []
        for j in range(len(at) - 1):
            for i in range(k):
                a, b = j * k + i, j * k + (i + 1) % k
                corners += [(a, b, a + k), (b, b + k, a + k)]
        for j in (0, len(at) - 1):
            corners += [(j * k, j * k + i, j * k + i + 1) for i in range(1, k - 1)]
        self.extra.append([rows.reshape(-1, 3).astype(F), ways.reshape(-1, 3).astype(F), np.array(corners, np.int32), paint, None])

    def _out(self, p, e):
        # (Four places round a point tell the way out as well as six.)
        g = np.zeros_like(p)
        for k in ((1, -1, -1), (-1, -1, 1), (-1, 1, -1), (1, 1, 1)):
            k = np.array(k, F)
            g += k * self._shape_at(p + k * e * .577)[:, None]
        return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)

    # ---- the same sums as in clay.py, but a lump is only asked about the places near it
    def _shape_at(self, p):
        if len(p) < 400 or len(self.lumps) < 8:
            return super()._shape_at(p)
        out = np.full(len(p), 1e3, F)
        solid = [l for l in self.lumps if l.how != "paint"]
        low, high = np.array([l.low - l.melt for l in solid]), np.array([l.high + l.melt for l in solid])
        endless = np.array([bool((l.low == l.high).all()) for l in solid])
        near = max(.02, self.cell * 7.5)
        block = np.floor(p / .07).astype(np.int64)
        block -= block.min(axis=0)
        n = block.max(axis=0) + 1
        key = (block[:, 0] * n[1] + block[:, 1]) * n[2] + block[:, 2]
        order = np.argsort(key, kind="stable")
        cuts = np.flatnonzero(np.diff(key[order])) + 1
        for who in np.split(order, cuts):
            q = p[who]
            a, b = q.min(axis=0) - near, q.max(axis=0) + near
            d = np.full(len(q), 1e3, F)
            for i in np.flatnonzero(endless | ((low <= b) & (high >= a)).all(axis=1)):
                l = solid[i]
                e = l.far(q).astype(F)
                k = max(l.melt, 1e-5)
                if l.how == "add":
                    h = np.maximum(k - np.abs(d - e), 0.0) / k
                    d = np.minimum(d, e) - h * h * k * .25
                else:
                    h = np.maximum(k - np.abs(-d - e), 0.0) / k
                    d = np.maximum(d, -e) + h * h * k * .25
            out[who] = d
        return out

    def _skin(self):
        points, normal, corners = super()._skin()
        if len(corners):
            points, normal, corners = self._mend(points, normal, corners)
        if self.hidden is not None and len(corners):
            gone = self.hidden(points)
            corners = corners[~gone[corners].all(axis=1)]
        return points, normal, corners

    def _mend(self, p, n, c):
        """Makes the skin whole, so that no pinholes are left when it is thinned out: all of it faces the same way,
        pieces folded over themselves are smoothed, and where two walls meet in one point each gets its own."""
        def wrong():
            a = p[c]
            return np.einsum("ij,ij->i", np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]), n[c].sum(axis=1)) < 0
        if wrong().mean() > .5:
            c = c[:, ::-1].copy()
        sides = np.concatenate([c[:, [0, 1]], c[:, [1, 2]], c[:, [2, 0]]])
        for _again in range(4):
            bad = np.unique(c[wrong()])
            if not len(bad):
                break
            total, times = np.zeros_like(p), np.zeros(len(p), F)
            for i, j in ((0, 1), (1, 0)):
                np.add.at(total, sides[:, i], p[sides[:, j]])
                np.add.at(times, sides[:, i], 1)
            p = p.copy()
            p[bad] = total[bad] / times[bad][:, None]
            n = n.copy()
            n[bad] = self._out(p[bad], self.cell * .5)
        # The corners round a point that hang together over sides shared by just two pieces belong to one point.
        count = len(c)
        key = np.sort(sides, axis=1)
        key = key[:, 0].astype(np.int64) << 32 | key[:, 1]
        order = np.argsort(key, kind="stable")
        same = key[order]
        first = np.flatnonzero(np.r_[True, same[1:] != same[:-1]])
        pair = first[np.diff(np.r_[first, len(same)]) == 2]
        one, two = order[pair], order[pair + 1]
        # (Side k of piece t goes from its corner k to its corner k + 1.)
        def place(side, end):
            t, k = side % count, side // count
            return t, (k + end) % 3
        links = []
        for end in (0, 1):
            t1, k1 = place(one, end)
            t2, k2 = place(two, 0)
            other = np.where(c[t2, k2] == c[t1, k1], k2, (k2 + 1) % 3)
            links.append(np.stack([t1 * 3 + k1, t2 * 3 + other], 1))
        # Where four pieces share a side, two walls touch: each piece goes with the one on the other side of the clay.
        size = np.diff(np.r_[first, len(same)])
        for at in first[size == 4]:
            four = order[at:at + 4]
            t, k = four % count, four // count
            a, b = c[t[0], k[0]], c[t[0], (k[0] + 1) % 3]
            way = p[b] - p[a]
            x = np.cross(way, (0, 0, 1) if abs(way[2]) < .7 * np.linalg.norm(way) else (1, 0, 0))
            y = np.cross(way, x)
            third = p[c[t, (k + 2) % 3]] - p[a]
            turn = np.arctan2(third @ y, third @ x)
            q = p[c[t]]
            face = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
            clay_after = face @ y * np.cos(turn) - face @ x * np.sin(turn) < 0
            round_it = np.argsort(turn)
            for i in range(4):
                if clay_after[round_it[i]]:
                    f, g = round_it[i], round_it[(i + 1) % 4]
                    for end in (0, 1):
                        kf = (k[f] + end) % 3
                        kg = k[g] if c[t[g], k[g]] == c[t[f], kf] else (k[g] + 1) % 3
                        links.append(np.array([[t[f] * 3 + kf, t[g] * 3 + kg]]))
        links = np.concatenate(links)
        label = np.arange(count * 3)
        while True:
            low = np.minimum(label[links[:, 0]], label[links[:, 1]])
            before = label.copy()
            np.minimum.at(label, links[:, 0], low)
            np.minimum.at(label, links[:, 1], low)
            if (before == label).all():
                break
        whose, corner = np.unique(label, return_inverse=True)
        old = c.reshape(-1)[whose]
        return p[old], n[old], corner.reshape(-1, 3).astype(np.int32)

    # ---- paint: the amounts change evenly over `reach`, so the border between two is where it should be however few triangles are left
    def _colors(self, p):
        names = list(self.paints)
        away = np.full((len(p), 8), 1e3, F)
        for l in self.lumps:
            if l.how == "add" and l.paint is not None:
                i = names.index(l.paint)
                away[:, i] = np.minimum(away[:, i], l.far(p))
        w = np.clip(1.0 - (away - away.min(axis=1, keepdims=True)) / self.reach, 0.0, 1.0)
        # (Places of the same paint that follow each other are one place.)
        places = []
        for l in self.lumps:
            if l.how == "paint":
                if places and places[-1][0] == l.paint:
                    places[-1][1] = np.minimum(places[-1][1], l.far(p))
                else:
                    places.append([l.paint, l.far(p)])
        for paint, far in places:
            in_it = np.clip(.5 - far / (self.reach * 2.0), 0.0, 1.0)[:, None]
            one = np.zeros(8, F)
            one[names.index(paint)] = 1.0
            w = w * (1.0 - in_it) + one * in_it
        w /= np.maximum(w.max(axis=1, keepdims=True), 1e-9)
        # The last one tells how deep in a groove a place is.
        w[:, 7] = 0.0
        if self.crease and len(p):
            n = self._out(p, self.cell * .5)
            open_air = np.minimum(self._shape_at(p + n * self.crease), self.crease) / self.crease
            wide = np.minimum(self._shape_at(p + n * self.crease * 2.0), self.crease * 2.0) / (self.crease * 2.0)
            w[:, 7] = np.clip(1.0 - .5 * (open_air + wide), 0.0, 1.0)
        return w

    # ---- which bones a place follows
    def _pulls(self, p):
        if not self.worn:
            return (np.zeros((len(p), 4), np.int32), np.tile(np.array((1, 0, 0, 0), F), (len(p), 1))) if self.kind else super()._pulls(p)
        index = {b: i for i, b in enumerate(BONES)}
        pull = np.zeros((len(p), len(BONES)), F)
        soft = .015
        trunk = np.exp(-np.maximum(_segment(p, np.array((0, .375, 0), F), np.array((0, .545, 0), F), .088, .09, 1.12), 0) / soft)
        up = smooth(.42, .52, p[:, 1])
        pull[:, 0], pull[:, 1] = trunk * (1 - up), trunk * up
        for side in ("_l", "_r"):
            for bone, a, b, thick, thin in (("arm", (0, -.004, 0), (0, -UPPER, 0), .036, .032), ("fore", (0, 0, 0), (0, -LOWER, 0), .031, .029),
                                            ("leg", (0, -.035, 0), (0, -THIGH, 0), .05, .042), ("shin", (0, 0, 0), (0, -SHIN + .01, 0), .040, .034),
                                            ("foot", (0, -.012, .0), (0, -.02, -.06), .034, .036)):
                at, turn = frame(bone + side)
                e = _segment(p, at + turn @ np.array(a, F), at + turn @ np.array(b, F), thick, thin)
                pull[:, index[bone + side]] = np.exp(-np.maximum(e, 0) / soft)
        for much, bone in self.loose:
            m = much(p)[:, None]
            one = np.zeros(len(BONES), F)
            one[index[bone]] = 1.0
            pull = pull / np.maximum(pull.sum(axis=1, keepdims=True), 1e-9) * (1 - m) + one * m
        if self.skirt:
            # Below the waist a sleeve follows its arm and everything else hangs loose, however near they are to each other.
            sleeve = np.zeros(len(p), F)
            if self.sleeves:
                rest = [l for l in self.lumps if l.how == "add" and not any(l is one for one in self.sleeves)]
                sleeve = smooth(-.006, .006, np.min([l.far(p) for l in rest], axis=0) - np.min([l.far(p) for l in self.sleeves], axis=0))
            below = smooth(self.skirt[0] + .03, self.skirt[0] - .005, p[:, 1])
            for i in (index["arm_l"], index["arm_r"], index["fore_l"], index["fore_r"]):
                pull[:, i] *= 1.0 - below * (1.0 - sleeve)
            loose = (smooth(self.skirt[0], self.skirt[1], p[:, 1]) * (1.0 - sleeve))[:, None]
            a = np.degrees(np.arctan2(p[:, 0], -p[:, 2]))
            round_it = np.zeros((len(p), len(BONES)), F)
            for i, turn in enumerate(SKIRT_TURNS):
                off = np.abs((a - turn + 180.0) % 360.0 - 180.0)
                round_it[:, index["skirt_%d" % i]] = smooth(60.0, 0.0, off)
            round_it /= np.maximum(round_it.sum(axis=1, keepdims=True), 1e-9)
            body = np.zeros(len(BONES), F)
            body[0] = 1.0
            on_top = pull / np.maximum(pull.sum(axis=1, keepdims=True), 1e-9)
            pull = on_top * (1 - loose) + round_it * loose
        best = np.argsort(-pull, axis=1)[:, :4]
        much = np.take_along_axis(pull, best, axis=1)
        much /= np.maximum(much.max(axis=1, keepdims=True), 1e-9)
        much = np.maximum(much - .05, 0.0)
        much /= np.maximum(much.sum(axis=1, keepdims=True), 1e-9)
        return best.astype(np.int32), much.astype(F)

    def _check(self, corners, points):
        """Tells if the clay has places where it is torn, and where: walls and grooves thinner than a cell. They become holes."""
        if not len(corners):
            return
        e = np.sort(np.concatenate([corners[:, [0, 1]], corners[:, [1, 2]], corners[:, [2, 0]]]), axis=1)
        which, times = np.unique(e[:, 0].astype(np.int64) << 32 | e[:, 1], return_counts=True)
        torn, pinched = int((times == 1).sum()), int((times > 2).sum())
        if self.hidden is None and (torn or pinched > 30):
            print("%-22s TORN in %d places, pinched in %d: something in it is thinner than a cell (%.4f)" % (self.name, torn, pinched, self.cell))
            at = points[(which[times == 1] >> 32).astype(int)]
            for place in np.unique(np.round(at / .03), axis=0)[:6] * .03:
                print("%-22s   torn near (%.2f, %.2f, %.2f)" % ((self.name,) + tuple(place)))

    def _part(self, p):
        """0 the trunk or a skirt, 1 a sleeve, -1 a leg: patterns are drawn round each in its own way (hero_worn.gdshader)."""
        if not len(p):
            return np.zeros(0, F)
        if self.kind:
            return np.full(len(p), self.kind, F)
        bones, much = self._pulls(p)
        kind = np.array([0, 0, 1, 1, 1, 1, -1, -1, -1, -1, -1, -1] + [0] * 6)[bones]
        amounts = np.stack([(much * (kind == k)).sum(axis=1) for k in (0, 1, -1)], 1)
        return np.array((0, 1, -1), F)[amounts.argmax(axis=1)]

    # ---- what a necklace lies on: every garment tells how far out its front is (outfit.gd takes the outermost of what is worn)
    def _fronts(self, places):
        """How far toward -z the cloth is at each place (x, y), on either side; 0 where there is none."""
        out = np.arange(.02, .19, .002)
        p = np.array([(x * s, y, -z) for x, y in places for s in (-1, 1) for z in out], F)
        inside = self._shape_at(p).reshape(len(places), 2 * len(out)) < 0
        far = np.where(inside, np.tile(out, 2), 0.0).max(axis=1)
        for q in (one[0] for one in self.extra):
            for i, (x, y) in enumerate(places):
                near = (np.abs(np.abs(q[:, 0]) - x) < .011) & (np.abs(q[:, 1] - y) < .011) & (q[:, 2] < -.02)
                if near.any():
                    far[i] = max(far[i], -float(q[near, 2].min()))
        return far

    def _mark_front(self):
        """"chain": x, y, z of seven places from the middle of the chest to the side of the neck; "front": y, z down the belly."""
        chain = [(x, .532 + .078 * (x / .078) ** 2.3) for x in np.linspace(0, .078, 7)]
        belly = [(0.0, y) for y in (.50, .48, .46, .44, .42)]
        far = self._fronts(chain + belly)
        if far.max() > 0:
            self.marks["chain"] = [round(float(v), 4) for (x, y), z in zip(chain, far) for v in (x, y, -z)]
            self.marks["front"] = [round(float(v), 4) for (_x, y), z in zip(belly, far[7:]) for v in (y, -z)]

    # ---- leaving it for models/bake.gd: as in clay.py, and after it where every point is, for patterns
    def save(self):
        if not self.worn and not self.kind:
            return super().save()
        if self.worn:
            self._mark_front()
        points, normals, corners = self._skin()
        # (Only what is still used, or the check of the corners below would be slow.)
        names = list(self.paints)
        colors = self._colors(points) if len(points) else np.zeros((0, 8), F)
        bones, weights = self._pulls(points) if len(points) else (np.zeros((0, 4), np.int32), np.zeros((0, 4), F))
        ep, en, ec, ecol, eb, ew = [np.zeros((0, 3), F)], [np.zeros((0, 3), F)], [np.zeros((0, 3), np.int32)], [np.zeros((0, 8), F)], [np.zeros((0, 4), np.int32)], [np.zeros((0, 4), F)]
        base = 0
        for p, n, c, paint, bone in self.extra:
            one = np.zeros((len(p), 8), F)
            one[:, names.index(paint)] = 1.0
            if bone:
                b, w = np.zeros((len(p), 4), np.int32), np.zeros((len(p), 4), F)
                b[:, 0], w[:, 0] = BONES.index(bone), 1.0
            elif len(p) and np.linalg.norm(p.max(axis=0) - p.min(axis=0)) < .05:
                # A button or a buckle does not bend: all of it follows what its middle follows.
                b, w = self._pulls(p.mean(axis=0, keepdims=True).astype(F))
                b, w = np.repeat(b, len(p), 0), np.repeat(w, len(p), 0)
            else:
                b, w = self._pulls(p)
            a = p[c]
            face = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
            wrong = np.einsum("ij,ij->i", face, n[c].sum(axis=1)) < 0
            c = c.copy()
            c[wrong] = c[wrong][:, ::-1]
            ep.append(p), en.append(n), ec.append(c + base), ecol.append(one), eb.append(b), ew.append(w)
            base += len(p)
        self._check(corners, points)
        head = {"name": self.name, "tris": self.tris, "paints": [[n, *self.paints[n]] for n in names], "bones": self.bones, "marks": self.marks,
                "skin": [len(points), len(corners)], "extra": [base, int(sum(len(c) for c in ec))], "places": True}
        os.makedirs(clay.RAW, exist_ok=True)
        with open(os.path.join(clay.RAW, self.name + ".clay"), "wb") as f:
            text = json.dumps(head).encode()
            f.write(struct.pack("<i", len(text)) + text)
            whole = [(points, normals, corners, colors, bones, weights), tuple(np.concatenate(v) for v in (ep, en, ec, ecol, eb, ew))]
            for p, n, c, col, b, w in whole:
                f.write(p.astype("<f4").tobytes() + n.astype("<f4").tobytes())
                f.write(c[:, ::-1].astype("<i4").tobytes())
                f.write((np.clip(col, 0, 1) * 255).round().astype(np.uint8).tobytes())
                f.write(b.astype("<i4").tobytes() + w.astype("<f4").tobytes())
            for p, _n, _c, _col, _b, _w in whole:
                f.write(self._part(p).astype("<f4").tobytes())
        print("%-22s %6d points %6d triangles before thinning, %d more" % (self.name, len(points), len(corners), head["extra"][1]))
        return self
