"""The hair of the hero: every style is a cap that sits on the head and, for some, loose pieces that
hang from it and swing (scripts/look.gd says which belong together and where they hang).

All is measured from the middle of the head; the face looks toward -Z. The bare head is a ball of about
0.2 m; plain hair lies on a ball of 0.21 round BALL, which is the one all hats are made for. Hair is
sculpted as a few soft thick locks laid side by side: `on(turn, up)` is a place on that ball.
A loose piece is made for her right side and hangs down from (0, 0, 0).
"""
import numpy as np

import clay
from clay import F
from hero_rig import Hero, smooth

HAIR = ("5a3a2c", "43291f")
RED = ("da2c38", "a31f33")
BALL = np.array((0, .025, .035), F)
WIDE = .209


def on(turn, up, out=0.0, ball=BALL, wide=WIDE):
    """A place on the round of the head: `turn` degrees from straight ahead (90 is her right side, 180 the back),
    `up` degrees above the middle, `out` metres outside the ball."""
    a, b = np.radians(turn), np.radians(up)
    return ball + (wide + out) * np.array((np.cos(b) * np.sin(a), np.sin(b), -np.cos(b) * np.cos(a)), F)


def way(start, end, bend=0.0, out=0.0, steps=4, **more):
    """Places along the shortest way over the ball between two (turn, up); `bend` lifts its middle sideways, in metres."""
    a, b = on(*start, **more) - BALL, on(*end, **more) - BALL
    la, lb = np.linalg.norm(a), np.linalg.norm(b)
    a, b = a / la, b / lb
    whole = np.arccos(np.clip(a @ b, -1, 1))
    side = np.cross(a, b)
    side /= max(np.linalg.norm(side), 1e-6)
    line = []
    for t in np.linspace(0, 1, steps):
        d = (np.sin((1 - t) * whole) * a + np.sin(t * whole) * b) / max(np.sin(whole), 1e-6)
        d = d + side * bend / WIDE * np.sin(np.pi * t)
        d /= np.linalg.norm(d)
        line.append(BALL + d * (la + (lb - la) * t + out * np.sin(np.pi * t)))
    return line


# ---- places on the head itself, face and all: (turn, up) seen from CENTRE, on whichever is further out, the hair's ground or the bare head
CENTRE = np.array((0, .012, .012), F)


def _way(turn, up):
    a, b = np.radians(turn), np.radians(up)
    return np.array((np.cos(b) * np.sin(a), np.sin(b), -np.cos(b) * np.cos(a)), F)


def _far_out(d, ground=.203):
    def hit(c, r):
        o, v = (CENTRE - np.asarray(c, F)) / r, d / r
        a, b, k = v @ v, o @ v, o @ o - 1
        return (-b + np.sqrt(max(b * b - a * k, 0))) / a
    return max(hit(BALL, np.full(3, ground)), hit((0, .004, 0), np.array((.198, .194, .196))))


def at(turn, up, out=0.0):
    d = _way(turn, up)
    return CENTRE + d * (_far_out(d) + out)


def over(start, end, bend=0.0, out=0.0, steps=5, swell=0.0):
    """Places along the head from one (turn, up) to another. `bend`: how far its middle goes aside, in degrees; `out`: metres above the
    head all along; `swell`: how much more in its middle."""
    a, b = _way(*start), _way(*end)
    whole = np.arccos(np.clip(a @ b, -1, 1))
    side = np.cross(a, b)
    side /= max(np.linalg.norm(side), 1e-6)
    line = []
    for t in np.linspace(0, 1, steps):
        d = a if whole < 1e-4 else (np.sin((1 - t) * whole) * a + np.sin(t * whole) * b) / np.sin(whole)
        d = d + side * np.tan(np.radians(bend)) * np.sin(np.pi * t)
        d = d / np.linalg.norm(d)
        line.append(CENTRE + d * (_far_out(d) + out + swell * np.sin(np.pi * t)))
    return line


class Hair(Hero):
    """At most three paints: in the places of the next four stands which of four groups a lock belongs to. Locks side by side are
    in different groups, and where two groups meet hero_hair.gdshader draws a thin line, as an artist would."""

    def __init__(self, name, cell=.0095, tris=2400, loose=False, **paints):
        super().__init__(name, cell, tris, {"hair": HAIR, "tied": RED, **paints}, worn=False, reach=.022, crease=0)
        if len(self.paints) > 3:
            raise ValueError("%s: three paints at most" % name)
        self.locks = []          # [the lumps of one lock]
        if not loose:
            # What lies inside the head is never seen.
            self.hidden = lambda p: np.linalg.norm((p - np.array((0, .004, 0), F)) / np.array((.198, .194, .196), F), axis=1) < .955

    def _colors(self, p):
        w = super()._colors(p)
        w[:, 3:7] = 0.0
        if len(self.locks) < 2 or not len(p):
            w[:, 3] = 1.0
            return w
        far = np.stack([np.min([l.far(p) for l in lumps], axis=0) for lumps in self.locks], 1)
        # Which locks touch each other, and how much.
        first = np.argsort(far, axis=1)[:, :3]
        near = np.take_along_axis(far, first, axis=1)
        many = len(self.locks)
        touch = np.zeros((many, many))
        for k in range(1, near.shape[1]):
            side = near[:, k] - near[:, 0] < .02
            np.add.at(touch, (first[side, 0], first[side, k]), 1)
        touch += touch.T
        group = np.full(many, -1)
        for i in np.argsort(-touch.sum(axis=1)):
            group[i] = int(np.argmin([touch[i][group == g].sum() + (g * .01) for g in range(4)]))
        away = np.stack([far[:, group == g].min(axis=1) if (group == g).any() else np.full(len(p), 1.0) for g in range(4)], 1)
        w[:, 3:7] = np.clip(1.0 - (away - away.min(axis=1, keepdims=True)) / self.reach, 0.0, 1.0)
        return w

    def lock(self, points, thick, flat=.55, paint="hair", melt=.007, per=4, centre=BALL, own=True):
        """A soft lock of hair along `points`, as wide as `thick` says at each and `flat` times as thick, lying on the round of the head.
        own=False: it belongs together with the lock before it."""
        line = clay.curve(np.column_stack([np.asarray(points, F), np.broadcast_to(np.asarray(thick, F), len(points))]), per)
        along = line[1:, :3] - line[:-1, :3]
        along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-6)
        out = (line[1:, :3] + line[:-1, :3]) / 2 - np.asarray(centre, F)
        out -= along * (out * along).sum(axis=1, keepdims=True)
        self.chain(line, paint, melt, "add", flat, out)
        if own or not self.locks:
            self.locks.append([])
        self.locks[-1].append(self.lumps[-1])

    def comb(self, start, end, thick, bend=0.0, tip=.002, flat=.44, root=.62, out=0.0, swell=0.0, more=(), melt=.003, own=True, **kw):
        """A lock that lies on the head from (turn, up) to (turn, up); its tip is `tip` thick. `more`: places in the open air where it
        goes on after that, [(x, y, z, thick)]."""
        line = over(start, end, bend, out, 5, swell)
        size = [thick * root, thick * .96, thick, thick * (.92 if more else .74), thick * .8 if more else tip]
        for x, y, z, r in more:
            line.append(np.array((x, y, z), F))
            size.append(r)
        self.lock(line, size, flat, melt=melt, own=own, **kw)

    def cut_below(self, line, soft=.004):
        """Cuts the hair off along an edge: line(turn in degrees, 0 ahead, always positive) -> its height."""
        def far(p):
            turn = np.abs(np.degrees(np.arctan2(p[:, 0], -(p[:, 2] - CENTRE[2]))))
            return (p[:, 1] - line(turn)).astype(F)
        return self._lump("cut", far, np.zeros(3, F), np.zeros(3, F), None, None, soft)

    def top(self, turn, up, out=0.0):
        """The place on the hair as it has been made so far, in the way (turn, up): for bands and bobbles."""
        d = _way(turn, up)
        far = np.arange(.50, .12, -.002, dtype=F)
        inside = self._shape_at((CENTRE + d * far[:, None]).astype(F)) < 0
        return CENTRE + d * ((far[np.argmax(inside)] if inside.any() else _far_out(d)) + out)

    def knot(self, place, size, paint="tied", melt=.004):
        return self.ball(place, size, paint, melt=melt)

    def cap(self, wide=.203, low=True):
        """The smooth ground that the locks lie on."""
        self.ball(BALL, (wide, wide, wide), "hair", melt=.02)
        self.locks.append([self.lumps[-1]])
        if low:
            self.ball((0, -.085, .066), (.168, .105, .118), "hair", melt=.03)
            self.locks[-1].append(self.lumps[-1])


def bunches():
    """Today's hair: parted down the back, combed into two bunches, a pointed fringe and a curl on the top."""
    m = Hair("hair_bunches", tris=2800)
    m.cap(.200)
    tie = (113.0, -15.0)
    for s in (-1, 1):
        # From the parting over the back of the head to the bobble.
        for start, bend, thick in (((180, -50), -.022, .050), ((180, -22), -.012, .054), ((180, 8), .000, .056), ((180, 38), .012, .056), ((180, 66), .020, .054), ((26, 82), .018, .050), ((44, 56), .006, .044)):
            turn = start[0] * s if start[0] != 180 else 180 - 6 * s
            pts = way((turn, start[1]), (tie[0] * s, tie[1]), bend * -s, steps=5, wide=.200)
            m.lock(pts, (thick * .95, thick, thick, thick * .74, thick * .42), .40, melt=.003)
        # In front of the ear: a lock that falls beside the cheek.
        m.lock([(.142 * s, .135, -.062), (.190 * s, .030, -.083), (.199 * s, -.062, -.079), (.176 * s, -.150, -.096)], (.030, .034, .029, .002), .62, melt=.003)
        m.lock([(.155 * s, .10, -.030), (.200 * s, .000, -.040), (.203 * s, -.070, -.030), (.192 * s, -.118, -.040)], (.030, .034, .024, .002), .55, melt=.003)
        # The bobble: a big bead and a small one.
        m.ball((.198 * s, -.036, .087), .0300, "tied", melt=.004)
        m.ball((.214 * s, -.018, .058), .0185, "tied", melt=.004)
    # The fringe: thick locks from the crown, their points over the forehead.
    for u, tip, low, thick in ((-1.0, -.158, .000, .046), (-.56, -.098, .046, .050), (-.16, -.030, .062, .046), (.24, .052, .040, .050), (.66, .112, .052, .046), (1.0, .160, .000, .044)):
        over = u * u
        m.lock([(.022 + .034 * u, .212, .010), (.016 + .108 * u, .196 - .032 * over, -.102 + .045 * over), (.122 * u + (tip - .150 * u) * .4, .136 - .032 * over, -.170 + .060 * over),
                (tip, low + .010, -.199 + .062 * over)], (.026, thick, thick * .86, .002), .46, melt=.003)
    # The little curl.
    m.lock([(.004, .216, .030), (.004, .262, .024), (.036, .286, .004), (.064, .264, -.008)], (.015, .0140, .0105, .003), .8, melt=.012)
    return m


def bunch():
    m = Hair("hair_bunch", cell=.0075, tris=900, loose=True)
    c = np.array((-.06, -.09, 0), F)
    m.lock([(0, .004, 0), (.030, -.050, .004), (.043, -.122, .002), (.012, -.212, -.014)], (.024, .050, .045, .002), .82, melt=.006, centre=c)
    m.lock([(0, .000, .004), (.026, -.050, .034), (.048, -.112, .042), (.052, -.178, .026)], (.020, .037, .032, .002), .80, melt=.006, centre=c)
    m.lock([(0, .000, -.004), (.034, -.042, -.030), (.062, -.098, -.036), (.066, -.150, -.030)], (.018, .032, .026, .002), .80, melt=.006, centre=c)
    return m


# ------------------------------------------------------------ what a boy has

def tousled():
    """Thick and never quite combed: it turns round a crown at the back, and a few tufts stand up."""
    m = Hair("hair_tousled", tris=2700)
    m.cap(.199, low=False)
    crown = (158, 66)
    # Round the back and the sides, down to the neck, the tips turned a little out.
    for turn, up, thick, bend, out in ((104, -8, .050, 10, .004), (124, -22, .052, 12, .010), (146, -34, .052, 8, .012), (168, -38, .052, 4, .014), (-170, -36, .052, -4, .012), (-148, -36, .052, -8, .014),
                                       (-126, -24, .052, -12, .010), (-104, -8, .050, -10, .004)):
        m.comb(crown, (turn, up), thick, bend, out=out * .3, swell=.004)
    # In front of the place of the ears.
    for s in (-1, 1):
        m.comb((80 * s, 48), (74 * s, -20), .040, 5 * s, flat=.5)
        m.comb((100 * s, 40), (92 * s, -26), .042, 6 * s, flat=.5)
    # The fringe falls to one side in broad points.
    for start, end, thick, bend in (((-40, 66), (-62, 13), .044, -8), ((-22, 66), (-40, 18), .048, -10), ((-4, 66), (-19, 15), .050, -12), ((14, 64), (4, 20), .048, -12),
                                    ((34, 62), (25, 13), .048, -8), ((54, 58), (47, 17), .046, -4), ((66, 50), (66, 6), .040, 0)):
        m.comb(start, end, thick, bend, flat=.50, swell=.006)
    # On top: soft tufts that stand up and lean forward.
    for start, tip, thick in (((150, 78), (.030, .262, .020, .002), .036), ((-140, 72), (-.052, .254, .050, .002), .036), ((60, 80), (.074, .240, -.030, .002), .034), ((-60, 78), (-.010, .256, -.040, .002), .032),
                              ((172, 56), (.004, .232, .150, .002), .036)):
        p = at(*start)
        t = np.array(tip[:3], F)
        m.lock([p - (t - p) * .25, p + (t - p) * .45 + np.array((0, .008, 0)), t], (thick, thick * .84, .002), .62, melt=.010)
    return m


def parted():
    """Neatly combed from a parting on his left side: a big soft wave rolls over the forehead to the right."""
    m = Hair("hair_parted", tris=2700)
    m.cap(.200, low=False)
    # From the parting over the head to the right.
    for (t0, u0), (t1, u1), thick, bend, swell in (((-54, 62), (90, 8), .052, -8, .010), ((-80, 72), (106, 2), .052, -3, .006),
                                                   ((-118, 72), (124, -12), .054, 0, .004), ((-146, 66), (146, -26), .054, 4, .004), ((-160, 54), (168, -34), .052, 6, .002)):
        m.comb((t0, u0), (t1, u1), thick, bend, flat=.46, swell=swell, root=.86)
    # The wave: each lock rises from the parting and comes down over the forehead, the lowest one last.
    for (t0, u0), (t1, u1), thick, bend, swell in (((-46, 58), (74, 10), .054, -13, .020), ((-41, 50), (57, 12), .054, -14, .026), ((-38, 43), (38, 15), .050, -13, .026), ((-37, 36), (15, 19), .044, -10, .020)):
        m.comb((t0, u0), (t1, u1), thick, bend, flat=.56, swell=swell, root=.80)
    # The other side goes straight down.
    for (t0, u0), (t1, u1), thick, bend in (((-42, 40), (-50, 15), .036, 3), ((-50, 50), (-66, 6), .042, 4), ((-62, 58), (-82, -14), .044, 5), ((-84, 62), (-100, -18), .048, 6), ((-114, 62), (-124, -24), .050, 6), ((-138, 58), (-148, -32), .050, 4), ((-154, 44), (-172, -36), .050, 2)):
        m.comb((t0, u0), (t1, u1), thick, bend, flat=.42, root=.8)
    m.comb((84, 34), (82, -18), .042, 3, flat=.42)
    m.comb((104, 26), (102, -20), .044, 3, flat=.42)
    # One lock at the crown does not obey.
    m.lock([at(-150, 66, -.01), at(-150, 66, .022) + np.array((-.006, .010, .012)), np.array((-.034, .272, .118), F)], (.028, .024, .002), .7, melt=.010)
    return m


def bowl():
    """Cut round a bowl: smooth and straight all round."""
    m = Hair("hair_bowl", tris=2300)
    m.cap(.203, low=False)
    edge = lambda t: np.interp(t, (0, 45, 62, 84, 100, 130, 180), (.066, .064, .040, -.050, -.076, -.108, -.122))
    m.ball((0, .006, .030), (.216, .185, .200), "hair", melt=.01)
    m.locks[-1].append(m.lumps[-1])
    crown = (180, 76)
    n = 15
    for i in range(n):
        turn = -180 + (i + .5) * 360 / n
        low = {0: -46}.get(i, -46 if abs(turn) > 100 else (-30 if abs(turn) > 66 else -4))
        m.comb((turn * .92 if abs(turn) < 90 else turn, 72 if abs(turn) > 90 else 66), (turn, low), .062, 4 if i % 2 else -4, tip=.052, flat=.36, root=.55, out=.002, swell=.005)
    m.cut_below(edge)
    return m


def spikes():
    """Short and up in the air, like a hedgehog that is glad."""
    m = Hair("hair_spikes", tris=2600)
    m.cap(.201, low=False)
    for ring, (up, n, long, thick, lean, shift) in enumerate(((66, 5, .074, .044, .30, 0), (40, 9, .078, .046, .22, .5), (14, 9, .062, .044, -.10, 0))):
        for i in range(n):
            turn = (i + shift) * 360 / n + (36 if ring == 0 else 0)
            turn = (turn + 180) % 360 - 180
            if up < 30 and abs(turn) < 62:
                continue
            p, d = at(turn, up), _way(turn, up)
            tip = p + (d + np.array((0, lean, -.10 if ring < 2 else 0))) * long * (.9 + .25 * ((i * 37) % 10) / 10)
            m.lock([p - d * .030, p + (tip - p) * .35, tip], (thick, thick * .74, .002), .80, melt=.012)
    # Short hair at the neck and at the sides.
    for turn, up in ((94, -20), (118, -28), (142, -34), (166, -36), (-166, -36), (-142, -34), (-118, -28), (-94, -20)):
        m.comb((turn, 20), (turn, up), .046, 0, flat=.40)
    for s in (-1, 1):
        m.comb((76 * s, 40), (74 * s, -14), .036, 2 * s, flat=.44)
    # The forehead: four short points.
    for turn, up, thick in ((-46, 21, .038), (-24, 25, .040), (0, 22, .040), (24, 26, .040), (46, 21, .038), (62, 12, .032), (-62, 12, .032)):
        m.comb((turn * .8, 54), (turn, up), thick, 0, flat=.48)
    return m


def flat_cap():
    """Straight hair that has been under a cap all day: flat on the top, turned out all round the edge."""
    m = Hair("hair_cap_flat", tris=2400)
    m.cap(.200, low=False)
    crown = (180, 74)
    for i, (turn, up, kick) in enumerate(((88, -14, .030), (108, -20, .034), (130, -26, .036), (154, -31, .036), (180, -33, .034), (-154, -31, .036), (-130, -26, .036), (-108, -20, .034), (-88, -14, .030))):
        p, d = at(turn, up, .006), _way(turn, 0)
        tip = p + d * kick + np.array((0, .004, 0))
        m.comb((turn, 70), (turn, up + 7), .050, 3 if i % 2 else -3, flat=.38, more=[(*(p + d * kick * .35 - np.array((0, .012, 0))), .034), (*tip, .002)])
    for s in (-1, 1):
        p = at(70 * s, -4, .004)
        m.comb((66 * s, 56), (70 * s, 4), .042, 4 * s, flat=.42, more=[(*(p + np.array((.004 * s, -.012, -.004))), .026), (*(p + np.array((.026 * s, -.020, -.018))), .002)])
    for start, end, thick, bend in (((-30, 60), (-48, 17), .046, -5), ((-12, 62), (-27, 14), .048, -6), ((6, 62), (-6, 17), .048, -7), ((26, 60), (15, 13), .048, -7), ((46, 58), (36, 17), .046, -5), ((58, 54), (56, 12), .040, -2)):
        m.comb(start, end, thick, bend, flat=.42, swell=.004)
    return m


def _bun(m, middle, out, wide, thick, turn=0.0, way=1, up=.62, rounds=2.3, parts=4):
    """Hair wound up like a cinnamon roll: a rope that goes round and round toward its middle, standing out along `out`."""
    frame = _to(out)
    x, y, z = frame[:, 0], frame[:, 1], frame[:, 2]
    m.ball(middle, (wide * .92, wide * up * .9, wide * .92), "hair", melt=.002, turn=frame)
    inner = m.lumps[-1]
    ts = np.linspace(0, 1, parts * 4 + 1)
    pts = []
    for t in ts:
        a = turn + way * t * rounds * 2 * np.pi
        r = (wide - thick * .55) * (1 - t) ** .75 + .004
        pts.append(middle + (x * np.cos(a) + z * np.sin(a)) * r + y * wide * up * np.sqrt(max(0, 1 - (r / wide) ** 2)) * .92)
    for k in range(parts):
        some = pts[k * 4:k * 4 + 5]
        size = [thick * (1.0 - .18 * (k * 4 + i) / len(ts)) for i in range(len(some))]
        if k == parts - 1:
            size[-1] = thick * .55
        m.lock(some, size, .92, melt=.0015, per=5, centre=middle - y * wide)
    m.locks[-1].append(inner)


def topknot():
    """Short at the sides, the rest combed up into a little knot at the crown."""
    m = Hair("hair_topknot", tris=2700)
    m.cap(.200, low=False)
    knot = (180, 70)
    for i in range(11):
        turn = -164 + i * 32.8
        up = 27 if abs(turn) < 60 else (22 if abs(turn) < 100 else 14)
        m.comb((turn, up), knot, .056, 0, tip=.024, root=.74, flat=.42, swell=.006)
    # The short sides: they lie close to the head.
    for turn, low in ((76, -8), (95, -16), (115, -22), (137, -28), (159, -31), (180, -32), (-159, -31), (-137, -28), (-115, -22), (-95, -16), (-76, -8)):
        m.comb((turn, 24), (turn, low), .050, 0, flat=.24, tip=.010)
    for turn, up in ((-54, 15), (-36, 21), (-13, 23), (11, 22), (34, 20), (54, 14)):
        m.comb((turn, 42), (turn, up), .038, 0, flat=.46)
    q = at(180, 70)
    out = np.array((0, .92, .30), F)
    out /= np.linalg.norm(out)
    m.ring(q + out * .012, .031, .0140, "tied", None, .002, _to(out))
    # Wound like a ball of wool: three broad strands over it, and the end sticks out.
    e = q + out * .058
    m.ball(e, (.049, .047, .049), "hair", melt=.002)
    m.locks.append([m.lumps[-1]])
    for tilt, start, r in ((-24, .3, .0300), (20, 2.3, .0290), (4, 4.4, .0280)):
        c, s = np.cos(np.radians(tilt)), np.sin(np.radians(tilt))
        pts = [e + np.array((np.cos(a) * .035 * c - (k * .010 - .010) * s, np.cos(a) * .035 * s + (k * .010 - .010) * c + tilt * .0004, np.sin(a) * .035)) for k, a in enumerate(start + np.linspace(0, 2.7, 4))]
        m.lock(pts, (r * .55, r, r, r * .45), .86, melt=.0015, centre=e)
    m.lock([e + np.array((.034, .022, .006)), e + np.array((.054, .046, .010)), e + np.array((.066, .078, .002))], (.014, .012, .002), .8, melt=.006, centre=e)
    return m


def buzz():
    """As short as a kitten's coat."""
    m = Hair("hair_buzz", tris=1500)
    m.ball(BALL, (.2055, .2055, .2055), "hair", melt=.01)
    m.locks.append([m.lumps[-1]])
    m.ball((0, .004, 0), (.2035, .1995, .2010), "hair", melt=.01)
    m.locks[-1].append(m.lumps[-1])
    line = lambda t: np.interp(t, (0, 14, 34, 52, 62, 74, 84, 96, 108, 140, 180), (.092, .098, .090, .070, .018, -.030, -.034, -.022, -.060, -.092, -.100))
    m.cut_below(line, .006)
    # A whirl at the crown and a hint of a cowlick.
    m.lock([at(150, 74, -.004), at(170, 62, .002), at(-160, 56, -.006)], (.020, .024, .004), .40, melt=.006)
    m.lock([at(-24, 32, -.004), at(-14, 28, .005), at(-2, 27, .004)], (.012, .016, .002), .6, melt=.006)
    return m


def lion():
    """A mane that stands out all round the face."""
    m = Hair("hair_lion", tris=3200, cell=.0100)
    m.cap(.200)
    # The outer ring, long, and one inside it between the points of the first.
    for ring, (n, long, thick, back, shift) in enumerate(((13, .112, .062, .062, 0), (12, .088, .056, -.012, .5), (10, .070, .054, .140, .3))):
        for i in range(n):
            a = (i + shift) / n * 2 * np.pi
            x, y = np.sin(a), np.cos(a)
            if ring == 1 and y < -.72:
                continue
            base = np.array((x * .180, .016 + y * .180, back - .004), F)
            much = 1.0 + .16 * np.sin(i * 2.4 + ring)
            tip = base + np.array((x, y - .12, .30 if ring < 2 else .75), F) * long * much
            mid = base + (tip - base) * .45 + np.array((x, y, -.2)) * .010
            m.lock([base - np.array((x, y, 0)) * .030, mid, tip], (thick * .9, thick * .86, .002), .60, melt=.006, centre=np.array((0, .02, .30 if ring < 2 else .02), F))
    # Behind: points that fall outward from the middle of the back of the head, over each other like feathers.
    for n, start, end, thick, shift in ((9, 34, 66, .060, .2), (6, 8, 42, .062, .5)):
        for i in range(n):
            a = (i + shift) / n * 2 * np.pi
            x, y = np.sin(a), np.cos(a)
            place = lambda far, out: BALL + (.203 + out) * np.array((x * np.sin(np.radians(far)), y * np.sin(np.radians(far)), np.cos(np.radians(far))), F)
            m.lock([place(max(start - 18, 0), -.012), place(start + 6, .010), place((start + end) / 2 + 4, .018), place(end + 4, .034) + np.array((0, -.010, 0))], (thick * .7, thick, thick * .92, .002), .50, melt=.003)
    for start, end, thick, bend in (((-34, 66), (-50, 20), .046, -4), ((-16, 66), (-28, 16), .050, -6), ((2, 66), (-6, 21), .050, -6), ((22, 64), (16, 15), .050, -4), ((44, 60), (38, 20), .046, 0), ((56, 54), (58, 12), .040, 2), ((-52, 56), (-64, 8), .040, 0)):
        m.comb(start, end, thick, bend, flat=.5, swell=.008)
    return m


# ------------------------------------------------------------ for both

def _spread(n):
    """n ways spread evenly over a ball, as (turn, up)."""
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        yield (np.degrees(i * 2.399963) + 180) % 360 - 180, np.degrees(np.arcsin(y)), i


def _round_line(turn):
    """How low curly hair comes, in degrees above the middle of the head: the forehead, the cheeks, the neck."""
    return np.interp(abs(turn), (0, 28, 48, 60, 70, 80, 100, 180), (23, 23, 16, 3, -16, -30, -40, -46))


def curls():
    """Round curls like the wool of a lamb; the shader draws a little roll here and there on them."""
    m = Hair("hair_curls", tris=3600, cell=.0092)
    m.cap(.204)
    # Down to the forehead the ground is hair too.
    for turn in (-52, -34, -12, 12, 34, 52):
        m.comb((turn * .8, 60), (turn, _round_line(turn) + 5), .050, 0, tip=.030, flat=.40)
        m.locks[0] += m.locks.pop()

    def one(turn, up, size):
        d = _way(turn, up)
        m.ball(at(turn, up, .010), (size, size, size * .86), "hair", melt=.003, turn=_to(d)[:, [0, 2, 1]] * np.array((1, -1, 1)))
        m.locks.append([m.lumps[-1]])
    for turn, up, i in _spread(66):
        if up < _round_line(turn) + 9 or up < -44:
            continue
        one(turn, up, .053 + .007 * np.sin(i * 1.7))
    # The ones over the forehead and by the cheeks are smaller.
    for turn, up, size in ((-57, 12, .037), (-41, 20, .040), (-21, 22, .042), (0, 25, .042), (21, 21, .042), (41, 21, .040), (57, 11, .037), (69, -9, .037), (-69, -9, .037), (76, -28, .035), (-76, -28, .035)):
        one(turn, up, size)
    return m


def afro(name="hair_afro", big=.092, tris=2600, size=.078, n=64, melt=.035):
    """Big, round and soft as a cloud; its small curls are drawn on it by the shader."""
    m = Hair(name, tris=tris, cell=.0110)
    m.cap(.203, low=False)
    m.ball((0, -.060, .060), (.180, .130, .130), "hair", melt=.03)
    for turn, up, i in _spread(n):
        far = up - _round_line(turn)
        if far < 4:
            continue
        d = _way(turn, up)
        high = big * smooth(-6, 44, far) * (1.0 if up > -10 else .84)
        r = size * (.72 + .28 * smooth(0, 40, far)) + .004 * np.sin(i * 2.1)
        r = min(r, .040 + high * .62)
        c = at(turn, up, high - r * .72)
        m.ball(c, r, "hair", melt=melt)
        if high > r:
            m.roll(at(turn, up, -.03), c, r * .95, r * .95, "hair", melt=melt)
    m.locks = []
    return m


def half_long():
    """Down to the neck, tucked behind the place of the ears, a little turned up at the ends."""
    m = Hair("hair_half_long", tris=2700)
    m.cap(.201)
    for i, turn in enumerate((78, 98, 120, 144, 168, -168, -144, -120, -98, -78)):
        s = 1 if turn > 0 else -1
        d = _way(turn, 0)
        p = at(turn, -34 if abs(turn) > 90 else -30, .004)
        low = np.array((p[0] * .94, -.158 - .016 * (i % 2), p[2] * .92 + .006), F)
        m.comb((turn * .9 if abs(turn) < 100 else turn, 70), (turn, -26), .054, 4 * s, flat=.42, swell=.004, more=[(*(low + d * .010), .036), (*(low + d * .040 + np.array((0, -.014, 0))), .002)])
    # A long fringe, parted near the middle.
    for start, end, thick, bend in (((-6, 66), (-26, 22), .044, -6), ((-14, 66), (-48, 12), .048, -10), ((-28, 66), (-64, -8), .046, -8), ((4, 66), (20, 23), .044, 6), ((14, 66), (43, 13), .048, 10), ((28, 66), (63, -6), .046, 8)):
        m.comb(start, end, thick, bend, flat=.46, swell=.007)
    return m


# ------------------------------------------------------------ what a girl has

def bob():
    """Straight, cut at the chin, turned in at the ends, with an even fringe."""
    m = Hair("hair_bob", tris=2700, cell=.0098)
    m.cap(.204, low=False)
    m.ball((0, -.036, .040), (.219, .160, .192), "hair", melt=.03)
    m.locks[-1].append(m.lumps[-1])
    edge = lambda t: np.interp(t, (0, 40, 47, 54, 90, 180), (.064, .062, .030, -.158, -.166, -.160))
    # Hanging locks all round, wide at the ends.
    for i, turn in enumerate((62, 82, 103, 125, 147, 170, -170, -147, -125, -103, -82, -62)):
        a = np.radians(turn)
        out = np.array((np.sin(a), 0, -np.cos(a)), F)
        side = np.array((.219, 0, .190), F) * out + np.array((0, 0, .040), F)
        m.lock([at(turn * .8, 74, 0), at(turn, 44, .004), side + np.array((0, .02, 0)), side * np.array((1.02, 0, 1.02)) + np.array((0, -.085, 0)), side * np.array((.93, 0, .93)) + np.array((0, -.170, 0))],
               (.034, .052, .056, .057, .050), .34, melt=.003)
    for turn in (-43, -26, -9, 9, 26, 43):
        m.comb((turn * .7, 68), (turn, 6), .052, 0, tip=.040, flat=.38, swell=.005)
    # Room for the face and the neck.
    m.ball((0, -.120, -.150), (.158, .170, .165), None, melt=.010, how="cut")
    m.ball((0, -.205, .030), (.176, .085, .150), None, melt=.012, how="cut")
    m.cut_below(edge)
    return m


def _center_fringe(m, low=14):
    """Combed from a parting in the middle to both sides of the forehead."""
    for s in (-1, 1):
        for start, end, thick, bend in (((4, 62), (20, low + 9), .042, 7), ((8, 66), (40, low), .048, 10), ((18, 68), (58, low - 10), .048, 9)):
            m.comb((start[0] * s, start[1]), (end[0] * s, end[1]), thick, bend * s, flat=.46, swell=.006)


def _straight_fringe(m, low=15, uneven=(0, 3, 1, 4, 0, 3), thick=.048):
    for i, turn in enumerate((-48, -29, -10, 9, 28, 47)):
        m.comb((turn * .62, 68), (turn + 2, low + uneven[i]), thick, 2, flat=.46, swell=.006)


def _side_locks(m, low=-.150, thick=.034):
    """A lock before each ear place, beside the cheek."""
    for s in (-1, 1):
        m.lock([(.142 * s, .135, -.062), (.190 * s, .030, -.083), (.199 * s, -.062, -.079), (.178 * s, low, -.094)], (thick * .88, thick, thick * .85, .002), .62, melt=.003)


def loose_long():
    """The cap of long hair: a fringe, locks beside the cheeks, and all the rest streaming back and down."""
    m = Hair("hair_long", tris=2500)
    m.cap(.201)
    for i, turn in enumerate((76, 98, 122, 148, 172, -172, -148, -122, -98, -76)):
        s = 1 if turn > 0 else -1
        m.comb((turn, 72), (turn, -36), .056, 3 * s, tip=.036, flat=.42, swell=.004)
    _straight_fringe(m)
    _side_locks(m)
    return m


def long_back():
    """The long hair behind her back; it hangs from the back of the head."""
    m = Hair("hair_long_back", tris=1800, cell=.0092, loose=True)
    c = np.array((0, -.16, -.40), F)
    for x, low, out, thick in ((-.152, -.300, -.022, .044), (-.112, -.352, .004, .050), (-.066, -.396, .014, .052), (-.018, -.372, .018, .054), (.030, -.404, .018, .054), (.078, -.374, .012, .052), (.118, -.350, .002, .050), (.154, -.306, -.022, .044)):
        m.lock([(x * .86, .050, .010 - abs(x) * .5), (x, -.060, .026 + out - abs(x) * .42), (x * 1.10, -.180, .024 + out - abs(x) * .42), (x * 1.06, low * .84, .020 + out - abs(x) * .36), (x * .86, low, .030 + out - abs(x) * .30)],
               (thick * .8, thick, thick * 1.02, thick * .72, .002), .52, melt=.003, centre=c)
    return m


def long_side():
    """A long lock that falls over her right shoulder."""
    m = Hair("hair_long_side", tris=520, cell=.0080, loose=True)
    c = np.array((-.10, -.12, .06), F)
    m.lock([(-.004, .030, 0), (.010, -.050, -.002), (.004, -.140, -.012), (-.014, -.232, -.022)], (.028, .036, .030, .002), .62, melt=.003, centre=c)
    m.lock([(.004, .026, .024), (.016, -.050, .024), (.014, -.120, .014), (.000, -.188, .004)], (.026, .032, .026, .002), .60, melt=.003, centre=c)
    return m


def braided_cap():
    """Parted in the middle from the forehead to the neck and combed to both sides."""
    m = Hair("hair_braided_cap", tris=2600)
    m.cap(.200)
    for s in (-1, 1):
        for start, bend, thick in (((178, -44), -4, .050), ((177, -18), -3, .054), ((176, 10), 0, .056), ((174, 40), 3, .056), ((168, 68), 6, .054), ((12, 80), 8, .050), ((16, 58), 4, .046)):
            m.comb((start[0] * s, start[1]), (100 * s, -24), thick, bend * -s, tip=.022, root=.94, flat=.42)
        for start, end, thick, bend in (((5, 56), (26, 26), .040, 7), ((6, 64), (46, 15), .046, 10), ((10, 70), (64, 2), .046, 9)):
            m.comb((start[0] * s, start[1]), (end[0] * s, end[1]), thick, bend * s, flat=.46, swell=.005, root=.9)
        m.lock([at(70 * s, 26), at(76 * s, 2, .002), at(76 * s, -24, .000)], (.030, .028, .002), .6)
        m.ball(at(100 * s, -25, .010), .026, "tied", melt=.004)
    return m


def braid(name="hair_braid", long=.250, thick=.036, tris=900, bobble=.021, tail=.062):
    """A braid: fat strands laid over each other, a bobble and a brush of hair at its end."""
    m = Hair(name, tris=tris, cell=.0075, loose=True)
    n = int(round(long / (thick * .92)))
    c = np.array((-.3, -long * .5, 0), F)
    for i in range(n):
        t = i / (n - 1)
        r = thick * (1.0 - .28 * t)
        y = -.010 - t * (long - .010)
        s = 1 if i % 2 else -1
        curve = .012 * np.sin(np.pi * t)
        m.lock([(curve - .020 * s * r / .036, y + r * .72, 0), (curve + .012 * s * r / .036, y + r * .10, .000), (curve + .008 * s * r / .036, y - r * .62, 0)], (r * .66, r * .92, r * .50), .92, melt=.002, centre=c)
    y = -long - .010
    m.ball((0, y, 0), (bobble, bobble * .78, bobble), "tied", melt=.003)
    m.lock([(0, y, 0), (.006, y - tail * .42, .002), (.002, y - tail, .004)], (.014, .024 * thick / .036, .002), .9, melt=.002, centre=c)
    m.lock([(0, y, 0), (-.012, y - tail * .36, .0), (-.018, y - tail * .8, .0)], (.012, .016 * thick / .036, .002), .9, melt=.002, centre=c, own=False)
    return m


def back_cap(name="hair_back_cap", to=(180, -24), knot=.030, fringe=0, low=True):
    """All combed back to one place (a braid, a tail): `to`."""
    m = Hair(name, tris=2600)
    m.cap(.200, low=low)
    for turn, up, bend, thick in ((72, 40, 0, .050), (78, 12, 0, .050), (86, -14, 0, .046), (52, 62, 0, .052), (20, 76, 0, .050), (112, -36, 0, .044)):
        for s in (-1, 1):
            if (turn, up) == (20, 76) and s > 0 and to[0] == 180:
                m.comb((0, 74), to, .052, 0, tip=.020, root=.9, flat=.42)
            m.comb((turn * s, up), to, thick, bend * s, tip=.020, root=.8, flat=.42)
    if fringe == 0:
        _straight_fringe(m)
    else:
        _center_fringe(m)
    for s in (-1, 1):
        m.lock([at(70 * s, 32), at(76 * s, 6, .002), at(75 * s, -30, .000)], (.030, .030, .002), .6)
    p = at(to[0], to[1], .012)
    m.ball(p, knot, "tied", melt=.004)
    return m


def buns():
    """Two cinnamon buns, one on each side of the head, and thin locks by the cheeks."""
    m = Hair("hair_buns", tris=3700)
    m.cap(.200)
    for s in (-1, 1):
        base = (106, 6)
        for start, bend, thick in (((178, -42), -4, .050), ((177, -16), -2, .054), ((176, 12), 0, .056), ((174, 42), 2, .056), ((160, 70), 4, .054), ((40, 78), 6, .050), ((62, 50), 4, .048), ((104, -36), 0, .044)):
            m.comb((start[0] * s, start[1]), (base[0] * s, base[1]), thick, bend * -s, tip=.030, root=.9, flat=.42)
        out = np.array((.93 * s, .10, .35), F)
        out /= np.linalg.norm(out)
        q = at(106 * s, 6, .000)
        m.ring(q + out * .004, .050, .0130, "tied", None, .003, _to(out))
        _bun(m, q + out * .024, out, .072, .0215, 2.2 if s > 0 else .9, s, .62, 2.6, 5)
        m.lock([at(62 * s, 30), at(70 * s, 4, .003), np.array((.192 * s, -.090, -.084)), np.array((.172 * s, -.172, -.094))], (.024, .023, .019, .002), .66)
    _straight_fringe(m, uneven=(0, 4, 2, 2, 4, 0))
    return m


def high_buns():
    """Two big round buns high on the head, outside the ears, and an even fringe: Santtu of Piilo (shop_piilo.gd)."""
    m = Hair("hair_high_buns", tris=3900)
    m.cap(.200)
    for s in (-1, 1):
        base = (114, 30)
        for start, bend, thick in (((178, -42), -4, .050), ((177, -16), -2, .054), ((176, 12), 0, .056), ((176, 42), 2, .056), ((165, 70), 4, .054), ((40, 78), 4, .050), ((66, 50), 2, .046), ((100, -30), 0, .046), ((134, -40), 0, .050)):
            m.comb((start[0] * s, start[1]), (base[0] * s, base[1]), thick, bend * -s, tip=.030, root=.9, flat=.42)
        out = np.array((.84 * s, .46, .28), F)
        out /= np.linalg.norm(out)
        q = at(base[0] * s, base[1], .000)
        m.ring(q + out * .004, .050, .0140, "tied", None, .003, _to(out))
        _bun(m, q + out * .040, out, .092, .0270, 2.2 if s > 0 else .9, s, .78, 2.6, 5)
        m.lock([at(62 * s, 30), at(70 * s, 4, .003), np.array((.192 * s, -.090, -.084)), np.array((.172 * s, -.172, -.094))], (.024, .023, .019, .002), .66)
    _straight_fringe(m, uneven=(0, 4, 2, 2, 4, 0))
    return m


def _to(out):
    """A turn whose y axis points along `out`."""
    y = np.asarray(out, F) / np.linalg.norm(out)
    x = np.cross(y, (0, 0, 1) if abs(y[2]) < .9 else (1, 0, 0))
    x /= np.linalg.norm(x)
    return np.stack([x, y, np.cross(x, y)], 1).astype(F)


def pony():
    """The tail of a high ponytail: it springs up like a fountain and then falls in one big curve."""
    m = Hair("hair_pony", tris=1300, cell=.0085, loose=True)
    c = np.array((0, -.14, -.10), F)
    for (x, low, back, thick, high) in ((-.036, -.300, .040, .046, -.018), (.038, -.330, .046, .048, -.012), (.0, -.268, .078, .046, .010)):
        m.lock([(x * .2, -.006, -.004), (x * .9, .050 + high, .020 + back * .3), (x * 1.4, .030 + high, .078 + back * .6), (x * 1.6, -.090, .098 + back * .6), (x * 1.4, -.205, .072 + back * .5), (x * .8, low, .050 + back * .4)],
               (.021, thick * .80, thick, thick, thick * .76, .002), .80, melt=.003, centre=c)
    return m


def side_cap():
    """Combed over to a bobble high on her right side."""
    m = Hair("hair_side_cap", tris=2700)
    m.cap(.200)
    to = (118, 22)
    for start, thick in (((-84, 40), .054), ((-96, 8), .054), ((-112, -20), .052), ((-140, -40), .050), ((-60, 66), .052), ((176, -46), .048), ((130, -40), .044), ((92, -22), .042), ((74, 34), .044), ((30, 74), .048)):
        m.comb(start, to, thick, 0, tip=.022, root=.86, flat=.42)
    # A long fringe that goes the same way.
    for start, end, thick, bend in (((-42, 58), (-58, 6), .044, -4), ((-34, 64), (-34, 17), .048, -8), ((-24, 66), (-12, 21), .050, -10), ((-10, 68), (12, 18), .050, -10), ((8, 68), (34, 14), .050, -8), ((26, 66), (54, 4), .046, -4)):
        m.comb(start, end, thick, bend, flat=.48, swell=.007)
    for s in (-1, 1):
        m.lock([at(70 * s, 30), at(76 * s, 4, .002), at(76 * s, -30, .000)], (.030, .030, .002), .6)
    m.ball(at(118, 22, .014), .032, "tied", melt=.004)
    m.ball(at(112, 34, .012), .020, "tied", melt=.004)
    return m


def side_pony():
    """A wavy tail for the side."""
    m = Hair("hair_side_pony", tris=1000, cell=.0082, loose=True)
    c = np.array((-.05, -.12, 0), F)
    for (x, z, low, thick, turn) in ((.018, -.018, -.262, .044, 0), (.042, .014, -.292, .044, 1.2), (.004, .030, -.238, .042, 2.4)):
        pts, size = [], (.020, thick * .9, thick, thick * .96, thick * .72, .002)
        for k, t in enumerate((0, .2, .4, .62, .84, 1.0)):
            pts.append((x * min(1, t * 3) + .034 * min(1, t * 3) + .013 * np.sin(t * 8.5 + turn) * min(1, t * 2), .010 * np.sin(t * 6) + low * t, z * min(1, t * 3) + .010 * np.cos(t * 8.5 + turn) * min(1, t * 2)))
        m.lock(pts, size, .80, melt=.003, centre=c)
    return m


def puffs_cap():
    """Parted into small squares and drawn to two puffs."""
    m = Hair("hair_puffs_cap", tris=2200)
    m.cap(.1985)
    to = (126, 30)
    for s in (-1, 1):
        for start, bend, thick in (((178, -44), -3, .050), ((177, -14), -2, .054), ((176, 16), 0, .054), ((174, 46), 2, .052), ((8, 80), 4, .050), ((8, 58), 0, .046), ((14, 34), -4, .044), ((44, 22), -3, .042), ((64, 10), -2, .040), ((80, -14), 0, .040), ((104, -34), 2, .044)):
            m.comb((start[0] * s, start[1]), (to[0] * s, to[1]), thick, bend * -s, tip=.024, root=.92, flat=.30)
        m.ring(at(126 * s, 30, .012), .032, .0130, "tied", None, .003, _to(_way(126 * s, 30)))
    return m


def puff():
    """One puff, for her right side: it sits loosely on the head and shakes."""
    m = Hair("hair_puff", tris=800, cell=.0092, loose=True)
    middle = np.array((.052, .036, .036), F)
    m.ball(middle, .084, "hair", melt=.02)
    for turn, up, i in _spread(30):
        m.ball(middle + _way(turn, up) * .074, .034 + .005 * np.sin(i * 2.1), "hair", melt=.012)
    m.ball((0, 0, 0), .028, "hair", melt=.02)
    m.locks = []
    return m


def pixie():
    """Short and light as a feather: swept to one side, with wisps at the neck."""
    m = Hair("hair_pixie", tris=2600)
    m.cap(.1995, low=False)
    crown = (166, 68)
    for turn, up, thick, bend in ((98, -10, .046, 8), (116, -24, .046, 8), (136, -34, .046, 6), (156, -42, .044, 4), (176, -45, .044, 2), (-164, -42, .044, -2), (-144, -36, .046, -6), (-122, -26, .046, -8), (-100, -12, .046, -8)):
        m.comb(crown, (turn, up), thick, bend, flat=.40)
    # From a parting high on her right side a long soft sweep over the forehead.
    for start, end, thick, bend, swell in (((34, 60), (-22, 19), .046, 12, .010), ((36, 66), (-42, 10), .050, 13, .012), ((40, 72), (-60, 2), .050, 11, .012), ((60, 78), (-76, -10), .050, 8, .010), ((30, 54), (2, 25), .040, 9, .008),
                                           ((42, 56), (52, 12), .042, 3, .005), ((56, 58), (70, -4), .044, 4, .004), ((74, 58), (84, -22), .042, 5, .003), ((-80, 60), (-88, -22), .044, -4, .004)):
        m.comb(start, end, thick, bend, flat=.46, swell=swell)
    # A feather at the crown.
    p = at(168, 70)
    m.lock([p - np.array((0, .01, 0)), p + np.array((.010, .030, .016)), p + np.array((.036, .046, .036))], (.022, .018, .002), .7, melt=.010)
    return m


def waves():
    """Big soft waves down to the shoulders, held back by a wide band."""
    m = Hair("hair_waves", tris=3100, cell=.0098)
    m.cap(.201)
    for i, turn in enumerate((70, 90, 112, 135, 158, 180, -158, -135, -112, -90, -70)):
        a = np.radians(turn)
        out = np.array((np.sin(a), 0, -np.cos(a)), F)
        side = np.array((.212, 0, .186), F) * out + np.array((0, 0, .044), F)
        w = 1 if i % 2 else -1
        low = -.196 + .018 * (i % 3)
        along = np.array((np.cos(a), 0, np.sin(a)), F)
        m.lock([at(turn, 70, 0), at(turn, 38, .004), side + along * .010 * w, side * np.array((1.07, 0, 1.07)) + np.array((0, -.062, 0)) - along * .012 * w, side * np.array((1.0, 0, 1.0)) + np.array((0, -.124, 0)) + along * .012 * w,
                side * np.array((1.10, 0, 1.08)) + np.array((0, low, 0))], (.036, .052, .056, .058, .050, .004), .56, melt=.003)
    m.ball((0, -.115, -.150), (.150, .165, .170), None, melt=.010, how="cut")
    for start, end, thick, bend in (((-30, 52), (-50, 13), .044, -4), ((-14, 54), (-30, 20), .046, -6), ((4, 54), (-8, 23), .046, -6), ((22, 53), (15, 17), .048, -4), ((40, 50), (38, 20), .046, 0), ((52, 46), (58, 8), .040, 2)):
        m.comb(start, end, thick, bend, flat=.48, swell=.007)
    # The band over the top, wider in the middle.
    ways = ((-88, -6), (-86, 10), (-82, 27), (-73, 45), (-50, 61), (0, 69), (50, 61), (73, 45), (82, 27), (86, 10), (88, -6))
    pts = [m.top(t, u, -.002) for t, u in ways]
    m.lock(pts, (.0150, .0170, .0190, .0210, .0230, .0240, .0230, .0210, .0190, .0170, .0150), .50, paint="tied", melt=.002)
    m.locks.pop()
    # A bow on it, on the left side of her forehead.
    q = m.top(-66, 40, .006)
    d = _way(-66, 40)
    f = _to(d) @ clay.turned((0, 38, 0))
    for k in (-1, 1):
        m.rope([q, q + f[:, 0] * .036 * k + f[:, 2] * .018 + d * .012, q + f[:, 0] * .064 * k + f[:, 2] * .014 + d * .010, q + f[:, 0] * .062 * k - f[:, 2] * .018 + d * .008, q + f[:, 0] * .030 * k - f[:, 2] * .012 + d * .008, q],
               (.009, .0125, .0140, .0135, .0115, .009), "tied", None, .003, per=4)
        m.ball(q + f[:, 0] * .040 * k + d * .009, (.024, .011, .015), "tied", melt=.003, turn=f)
    m.ball(q + d * .014, (.0140, .0120, .0155), "tied", melt=.002, turn=f)
    return m


MODELS = {
    "hair_bunches": bunches,
    "hair_bunch": bunch,
    "hair_tousled": tousled,
    "hair_parted": parted,
    "hair_bowl": bowl,
    "hair_spikes": spikes,
    "hair_cap_flat": flat_cap,
    "hair_topknot": topknot,
    "hair_buzz": buzz,
    "hair_lion": lion,
    "hair_curls": curls,
    "hair_afro": afro,
    "hair_afro_short": lambda: afro("hair_afro_short", .034, 1900, .050, 104, .022),
    "hair_half_long": half_long,
    "hair_bob": bob,
    "hair_long": loose_long,
    "hair_long_back": long_back,
    "hair_long_side": long_side,
    "hair_braided_cap": braided_cap,
    "hair_braid": braid,
    "hair_thick_braid": lambda: braid("hair_thick_braid", .300, .052, 1100, .028, .080),
    "hair_back_cap": back_cap,
    "hair_pony_cap": lambda: back_cap("hair_pony_cap", (180, 50), .036, 1),
    "hair_pony": pony,
    "hair_side_cap": side_cap,
    "hair_side_pony": side_pony,
    "hair_buns": buns,
    "hair_high_buns": high_buns,
    "hair_puffs_cap": puffs_cap,
    "hair_puff": puff,
    "hair_pixie": pixie,
    "hair_waves": waves,
}
