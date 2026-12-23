"""The playground: the big wooden rocket with its slide, and what stands round it.

Made of carpentry (timber.py): all of it shares one set of paints and one material
(scripts/playground/timber.gd). Angles go round the rocket like this: 0 is -Z, its
front, toward the road and the village; 90 is +X; the three fins stand at 40, 160
and 280, and in the gaps between them are the ladder, the slide and the pole.
"""
import numpy as np

from timber import Timber, disc, front, rect, rounded, strip, unit

PLANET = 60.0         # its radius: far from the middle of a thing the ground is lower

# ------------------------------------------------------------------ the rocket

FLOOR = 3.6           # the platform's floor
LADDER, SLIDE, POLE = -20.0, 100.0, 220.0
FINS = (40.0, 160.0, 280.0)
# The outline of the hull: (how high, how wide from its middle).
HULL = [(1.74, .93), (1.95, 1.10), (2.2, 1.255), (2.5, 1.40), (2.8, 1.50), (3.1, 1.565), (3.46, 1.60), (3.8, 1.60), (4.2, 1.575), (4.6, 1.525), (5.2, 1.42)]
ROOF = 5.2            # where the nose begins
NOSE = [(ROOF, 1.66), (5.42, 1.635), (5.75, 1.565), (6.1, 1.455), (6.45, 1.305), (6.8, 1.115), (7.15, .885), (7.45, .66), (7.7, .455), (7.9, .285), (8.05, .17)]


def way(angle):
    a = np.radians(angle)
    return np.array((np.sin(a), 0.0, -np.cos(a)))


def round_at(angle, out, high):
    return way(angle) * out + (0, high, 0)


def ground(x, z):
    return -(x * x + z * z) / (2 * PLANET)


def wide(outline, high):
    return float(np.interp(high, [p[0] for p in outline], [p[1] for p in outline]))


def facing(m, angle, out, high):
    """Things made in it are measured from a spot `out` metres from the rocket's middle; -Z is away
    from it, +X the way the angles grow."""
    a = np.radians(angle)
    return m.at(way(angle) * out + (0, high, 0), (np.cos(a), 0, np.sin(a)), (0, 1, 0))


def lean(p):
    """The nose leans over a little toward its tip, as if somebody had once bumped into it."""
    p = np.array(p, float)
    k = np.clip((p[..., 1] - ROOF) / 2.8, 0, 1.3) ** 1.6
    p[..., 0] += .13 * k
    p[..., 2] += .05 * k
    return p


def rocket():
    m = Timber("playground_rocket", seed=5)
    hull(m)
    fins(m)
    platform(m)
    nose(m)
    ladder(m)
    pole(m)
    return m


def hull(m):
    def band(low, high, paint, out=0.0, wear=0.3, under="wood"):
        rows = [low] + [h for h, _ in HULL if low + .03 < h < high - .03] + [high]
        for k in range(6):
            m.lathe((0, 0, 0), (0, 1, 0), [(h, wide(HULL, h) + out) for h in rows], paint, sides=4, start=k * 60 - 20, end=k * 60 + 40,
                    boards=1.5, ao=([1.7, 2.1, 3.2, 3.46], [.62, 1.0, 1.0, .72]), wear=([low, high], [wear, wear * .6]), under=under)
    band(1.74, 2.07, "red", wear=.45)
    band(2.07, 3.2, "lemon", wear=.42)
    band(3.2, 3.46, "turf", wear=.35)
    m.hoop((0, 2.07, 0), wide(HULL, 2.07) + .012, rect(.075, .03, .012), "brass")
    m.hoop((0, 3.2, 0), wide(HULL, 3.2) + .012, rect(.075, .03, .012), "brass")
    m.hoop((0, 1.755, 0), .93, rect(.09, .05, .015), "plank")
    # Under it: the floor of the hull and the bell of the engine, flared like a skirt.
    m.lathe((0, 0, 0), (0, 1, 0), [(1.72, .02), (1.72, .95)][::-1], "dark", sides=18, ao=.7)
    outer = [(1.225, .90), (1.27, .915), (1.36, .80), (1.48, .69), (1.62, .625), (1.74, .60)]
    m.lathe((0, 0, 0), (0, 1, 0), outer, "beam", sides=18, ao=([1.2, 1.7], [1.0, .6]), boards=.0)
    m.lathe((0, 0, 0), (0, 1, 0), [(1.70, .50), (1.48, .60), (1.36, .71), (1.225, .86), (1.225, .90)], "tomato", sides=18, ao=([1.2, 1.7], [.9, .3]))
    m.hoop((0, 1.262, 0), .905, disc(.032, 6), "brass", steps=20)
    m.hoop((0, 1.55, 0), .66, rect(.05, .03, .01), "brass", steps=20)
    # Round windows: a brass frame with bolts, and lamplight behind the glass.
    for angle in (SLIDE - 4, POLE, LADDER):
        porthole(m, angle, 2.62, .235)
    # A row of pale teeth along the green band.
    for k in range(24):
        angle = k * 15 + 7.5
        r = wide(HULL, 3.33) + .004
        with facing(m, angle, r, 3.345):
            m.piece([(-.17, .085, -.002), (.17, .085, -.002), (0, -.115, .004)], [(0, 0, -1)] * 3, [(0, 1, 2)], "lemon", u=.3)


def porthole(m, angle, high, size):
    slope = (wide(HULL, high + .1) - wide(HULL, high - .1)) / .2
    out = wide(HULL, high)
    a = np.radians(angle)
    tilt = np.arctan(slope)
    x = (np.cos(a), 0, np.sin(a))
    y = way(angle) * np.sin(tilt) + np.array((0, np.cos(tilt), 0))
    with m.at(way(angle) * out + (0, high, 0), x, y):
        m.lathe((0, 0, .03), (0, 0, -1), [(0, size + .075), (.055, size + .07), (.085, size + .045), (.092, size + .012), (.075, size)], "brass", sides=16)
        m.piece(*fan(size + .004, 14, -.035), "glow", u=.5)
        for bar in ((1, 0), (0, 1)):
            m.plank((-bar[0] * size, -bar[1] * size, -.045), (bar[0] * size, bar[1] * size, -.045), .03, .022, "plank", face=(0, 0, -1), back=False, caps=(False, False))
        for k in range(8):
            b = np.radians(k * 45 + 22.5)
            m.nail((np.cos(b) * (size + .04), np.sin(b) * (size + .04), -.056), (0, 0, -1), .014, "beam")


def fan(size, sides, z):
    a = np.arange(sides) / sides * 2 * np.pi
    pts = np.column_stack([np.cos(a) * size, np.sin(a) * size, np.full(sides, z)])
    return pts, np.tile((0, 0, -1.0), (sides, 1)), [(0, i, i + 1) for i in range(1, sides - 1)]


def fins(m):
    blade = rounded([(1.42, 3.26), (1.72, 3.16), (2.02, 2.84), (2.28, 2.36), (2.45, 1.78), (2.53, 1.1), (2.54, .1), (2.14, .1), (2.08, .62), (1.90, 1.06), (1.62, 1.42),
                     (1.28, 1.68), (.98, 1.84), (1.12, 2.2), (1.36, 2.8)], [0, .2, .2, .2, .2, .2, .02, .02, .2, .2, .2, .2, 0, 0, 0], 2)
    for angle in FINS:
        a = np.radians(angle)
        low = ground(2.3, 0)
        # (A plate lies in X and Y: here X goes out from the rocket.)
        with m.at((0, 0, 0), way(angle), (0, 1, 0)):
            m.plate(blade, .17, "turf", soft=.045, side="lemon", wear=.34, wide=1.5, ao=1.0)
            for z in (-1, 1):
                with m.at((1.93, 2.12, .087 * z), (z, 0, 0), (0, 1, 0)):
                    m.plate(m.star(5, .2, .092), .03, "yellow", soft=.01, back=False)
            # Its foot in a brass shoe, on a flat stone.
            m.plank((2.34, low - .02, 0), (2.34, .2, 0), .25, .47, "brass", face=(1, 0, 0), bevel=.04, planed=.03, end="brass")
            m.lathe((2.34, low - .1, 0), (2.34, 1, 0), [(0, .42), (.10, .41), (.135, .36), (.14, 0)], "stone", sides=9, turn=angle)
            # Where it meets the hull: a rail on each side, bolted on.
            for z in (-1, 1):
                rail = [(wide(HULL, h) + .01, h, .11 * z) for h in (1.92, 2.3, 2.7, 3.1)]
                m.stick(rail, .034, "plank", sides=6, per=1, up=(0, 0, 1))


BAYS = (LADDER, FINS[0], SLIDE, FINS[1], POLE, FINS[2])
HALF = 23.0           # how far each opening goes to both sides of its middle, in degrees


def platform(m):
    # The rim: a thick ring of wood that the lower staves end under, with brass studs.
    m.lathe((0, 0, 0), (0, 1, 0), [(3.44, 1.60), (3.45, 1.70), (3.49, 1.735), (3.56, 1.735), (3.592, 1.705), (FLOOR, 1.60)], "plank", sides=30, ao=([3.44, 3.5], [.6, 1.0]))
    for k in range(18):
        m.nail(round_at(k * 20 + 10, 1.735, 3.525), way(k * 20 + 10), .02, "brass", .5)
    # The floor of boards.
    a = np.radians(np.arange(24) * 15.0)
    ring = np.stack([np.sin(a), np.cos(a)], 1) * 1.62
    with m.at((0, FLOOR - .02, 0), (1, 0, 0), (0, 0, -1)):
        m.plate(ring, .04, "pale", soft=.004, back=False, wide=3.24, side="plank")
    for angle in BAYS:
        bay(m, angle, angle in FINS)
    m.hoop((0, ROOF - .03, 0), 1.45, rect(.11, .16, .02), "plank", steps=24, ao=.75)


def bay(m, middle, closed):
    """A sixth of the wall round the platform: the staves of the hull go on up to the nose, with an
    opening cut into them, down to the floor where the ladder, the slide or the pole is."""
    thick, low, high = .07, FLOOR - .04, ROOF

    def sill(a):
        k = abs(a) / HALF
        if closed:
            return FLOOR + .555 + .055 * k * k
        k = np.clip((k - .56) / .44, 0, 1)
        return FLOOR + .61 * k * k * (3 - 2 * k)

    def arch(a):
        return FLOOR + 1.0 + .37 * max(0.0, 1 - (abs(a) / HALF) ** 2.5) ** .5
    cols = list(np.linspace(-HALF, HALF, 13))
    # The faces, outside and in.
    for face in (1, -1):
        pts, nrm, us, vs, cor, ao = [], [], [], [], [], []

        def quad(a0, a1, lows, highs):
            b = len(pts)
            for a, y0, y1 in ((a0, lows[0], highs[0]), (a1, lows[1], highs[1])):
                for y in (y0, y1):
                    w = way(middle + a)
                    pts.append(w * (wide(HULL, y) - (0 if face > 0 else thick)) + (0, y, 0))
                    nrm.append((w + (0, .12 * (y > 4.4), 0)) * face)
                    us.append(y - low)
                    vs.append(a / 30)
                    ao.append(.72 if y > high - .1 else (.8 if y < FLOOR + .02 and face < 0 else 1.0))
            cor.extend([(b, b + 2, b + 1), (b + 2, b + 3, b + 1)])
        for a0, a1 in ((-30, -HALF), (HALF, 30)):
            ys = [low, FLOOR + .61, FLOOR + 1.0, high]
            for y0, y1 in zip(ys, ys[1:]):
                quad(a0, a1, (y0, y0), (y1, y1))
        for a0, a1 in zip(cols, cols[1:]):
            if max(sill(a0), sill(a1)) > low + .06 or closed:
                quad(a0, a1, (low, low), (sill(a0), sill(a1)))
            quad(a0, a1, (arch(a0), arch(a1)), (high, high))
        m.piece(pts, nrm, cor, "lemon" if face > 0 else "wood", u=us, v=vs, wide=1.62, wear=.42 if face > 0 else 0, ao=ao, seed=int(middle) % 250)
    # The edge of the opening, and a flat board bent round it.
    line = [(a, sill(a)) for a in cols] + [(a, arch(a)) for a in cols[::-1]]
    n = len(line)
    mean = 1.57
    flat = np.array([(np.radians(a) * mean, y) for a, y in line])
    step = np.roll(flat, -1, 0) - np.roll(flat, 1, 0)
    out = np.stack([step[:, 1], -step[:, 0]], 1)
    out /= np.linalg.norm(out, axis=1, keepdims=True)

    def on(q, lift):
        return way(middle + np.degrees(q[0] / mean)) * (wide(HULL, q[1]) + lift) + (0, q[1], 0)

    def ribbon(rows, normals, paint, **more):
        pts, nrm, cor, us, vs = [], [], [], [], []
        k = len(rows)
        for i in range(n + 1):
            for r in range(k):
                pts.append(rows[r][i % n])
                nrm.append(normals[r][i % n])
                us.append(i * .1)
                vs.append(r / (k - 1) * 2 - 1)
            if i and (closed or not (line[i % n][1] < FLOOR + .01 and line[i - 1][1] < FLOOR + .01)):
                b = i * k
                for r in range(k - 1):
                    cor += [(b - k + r, b + r, b - k + r + 1), (b + r, b + r + 1, b - k + r + 1)]
        m.piece(pts, nrm, cor, paint, u=us, v=vs, **more)
    ways = [way(middle + a) for a, _ in line]
    inward = [-(ways[i] * 0 + np.cross((0, 1, 0), ways[i]) * -out[i][0] + np.array((0, out[i][1], 0))) for i in range(n)]
    ribbon([[on(flat[i], .014) for i in range(n)], [on(flat[i], -thick) for i in range(n)]], [inward, inward], "plank")
    ribbon([[on(flat[i], .016) for i in range(n)], [on(flat[i] + out[i] * .055, .016) for i in range(n)], [on(flat[i] + out[i] * .06, .0) for i in range(n)]],
           [ways, ways, [-v for v in inward]], "wood", wide=.055)
    # A rail to hold on to, red and worn by many paws.
    rails = [[a for a in cols]] if closed else [[a for a in cols if a <= -HALF * .62], [a for a in cols if a >= HALF * .62]]
    for rail in rails:
        m.stick([way(middle + a) * (wide(HULL, 4.1) - thick * .5) + (0, sill(a) + .018, 0) for a in rail], .05, "red", sides=7, per=1, wear=.7)
    if closed:
        # What the kittens have painted there.
        r = wide(HULL, 3.88)
        with facing(m, middle, r + .012, 3.885):
            m.piece(*fan(.17, 16, 0), {40.0: "red", 160.0: "denim", 280.0: "turf"}[middle], u=.3, wear=.3, wide=0.0)
            if middle == 40.0:
                s = m.star(5, .135, .062)
                m.piece(np.column_stack([s, np.full(10, -.004)]), np.tile((0, 0, -1), (10, 1)), STAR, "white", u=.4)
            elif middle == 160.0:
                m.piece(*fan(.085, 12, -.004), "yellow", u=.5)
                m.lathe((0, 0, -.006), (.25, 1, -.02), [(-.004, .10), (0, .15), (.004, .10)], "white", sides=12)
            else:
                # A cat, as one draws it when one is four.
                m.piece(*fan(.10, 12, -.004), "white", u=.5)
                for x in (-1, 1):
                    m.piece([(x * .095, .02, -.004), (x * .085, .15, -.004), (x * .02, .09, -.004)], [(0, 0, -1)] * 3, [(0, 1, 2)], "white", u=.5)
                    m.piece(*[q if i else q + np.array((x * .038, .015, 0)) for i, q in enumerate(fan(.014, 6, -.008))], "dark", u=.5)
    for a in (-30 + (30 - HALF) * .5, 30 - (30 - HALF) * .5):
        pass


STAR = [(0, 1, 9), (2, 3, 1), (4, 5, 3), (6, 7, 5), (8, 9, 7), (1, 3, 5), (1, 5, 7), (1, 7, 9)]


def nose(m):
    # Under the roof: a painted night sky.
    m.lathe((0, 0, 0), (0, 1, 0), [(ROOF, 1.65), (ROOF + .28, .8), (ROOF + .35, .02)][::-1], "denim", sides=18, ao=.8)
    rng = np.random.default_rng(3)
    for k in range(9):
        r, a = (.35 + .9 * ((k * .37) % 1)), k * 40 + 13
        high = np.interp(r, [.02, .8, 1.65], [ROOF + .35, ROOF + .28, ROOF]) - .012
        with m.at(way(a) * r + (0, high, 0), (1, 0, 0), (0, 0, 1)):
            s = m.star(5, .10 + .05 * (k % 3), .045 + .02 * (k % 3), k * 31)
            m.piece(np.column_stack([s, np.zeros(len(s))]), np.tile((0, 0, -1), (len(s), 1)), STAR, "yellow", u=.5)
    # Rows of shingles, each lapping over the one below it.
    high = np.array([p[0] for p in NOSE])
    out = np.array([p[1] for p in NOSE])
    along = np.concatenate([[0], np.cumsum(np.hypot(np.diff(high), np.diff(out)))])
    rows = 8
    long = along[-1]
    step = long / rows * 1.0

    def at(s, angle, lift):
        y, r = np.interp(s, along, high), np.interp(s, along, out)
        d = .02
        dy, dr = np.interp(s + d, along, high) - np.interp(s - d, along, high), np.interp(s + d, along, out) - np.interp(s - d, along, out)
        n = unit((dy, -dr))
        return lean(way(angle) * (r + n[0] * lift) + (0, y + n[1] * lift, 0)), way(angle) * n[0] + (0, n[1], 0)
    for row in range(rows):
        s0 = row * step - .03
        r = np.interp(s0 + step * .4, along, out)
        many = max(6, int(round(2 * np.pi * r / .43)))
        for k in range(many):
            middle = (k + .5 * (row % 2)) * 360 / many + rng.uniform(-1, 1)
            half = 180 / many * 1.045
            loose, drop = (k % 2) * .008 + rng.uniform(.0, .012), rng.uniform(-.018, .018)
            paint = "tomato" if rng.random() < .24 else "red"
            pts, nrm, us, vs, ao = [], [], [], [], []
            cols = 5 if row < 6 else 3
            for i in range(cols):
                x = i / (cols - 1) * 2 - 1
                scallop = .125 * abs(x) ** 2.4 * step / .4
                for s, lift, light in ((s0 + step * 1.46, .004, .6), (s0 + scallop + drop, .042 + loose, 1.0), (s0 + scallop + drop + .004, .0, .7)):
                    p, n = at(np.clip(s, 0, long + .1), middle + half * x, lift)
                    pts.append(p)
                    nrm.append(n + way(middle + 90) * x * .10 if lift > .003 else np.array((0, -1, 0)) + n * .6)
                    us.append(1.2 - s + s0)
                    vs.append(x)
                    ao.append(light)
            cor = []
            for i in range(cols - 1):
                b = i * 3
                cor += [(b, b + 3, b + 1), (b + 3, b + 4, b + 1), (b + 1, b + 4, b + 2), (b + 4, b + 5, b + 2)]
            # (The lip has its own way to look.)
            nrm = np.array(nrm)
            m.piece(pts, nrm, cor, paint, u=us, v=vs, wide=.24, wear=.16 + .25 * (rng.random() < .2), ao=ao)
    # The edge of the roof: a board bent round it, and pale scallops under it.
    m.hoop((0, ROOF + .005, 0), 1.665, rect(.07, .035, .012), "plank", steps=30)
    many = 22
    for k in range(many):
        pts, nrm, cor, vs = [], [], [], []
        a0 = k * 360 / many
        paint = "lemon" if k % 2 else "white"
        for i in range(6):
            x = i / 5
            w = way(a0 + 360 / many * x)
            deep = .085 + .11 * np.sin(np.pi * x) ** .7
            for y, r, n in ((ROOF - .015, 1.635, w), (ROOF - .015 - deep, 1.665, w), (ROOF - .015 - deep, 1.665, -w), (ROOF - .015, 1.635, -w)):
                pts.append(w * r + (0, y, 0))
                nrm.append(n)
            if i:
                b = i * 4
                cor += [(b - 4, b, b - 3), (b, b + 1, b - 3), (b - 2, b + 2, b - 1), (b + 2, b + 3, b - 1)]
        m.piece(pts, nrm, cor, "lemon", u=.4, ao=np.tile((.8, 1, 1, .8), 6))
    # A round window in the nose, looking toward the village.
    eye = -4.0
    with facing(m, eye, 1.03, 6.2):
        m.lathe((0, 0, 0), (0, .07, -1), [(0, .40), (.42, .375), (.47, .36)], "lemon", sides=14, wear=.4)
        m.lathe((0, 0, 0), (0, .07, -1), [(.455, .385), (.50, .385), (.535, .35), (.535, .30), (.47, .285)], "brass", sides=16)
        with m.at((0, .036, -.485), (1, 0, 0), (0, 1, .07)):
            m.piece(*fan(.292, 14, 0), "glow", u=.5)
            for bar in ((1, 0), (0, 1)):
                m.plank((-bar[0] * .29, -bar[1] * .29, -.012), (bar[0] * .29, bar[1] * .29, -.012), .036, .024, "plank", face=(0, 0, -1), back=False, caps=(False, False))
        # Its eyebrow: a bent shingle roof.
        brow = [(np.cos(t) * .425, .03 + np.sin(t) * .425, -.35) for t in np.radians(np.linspace(8, 172, 9))]
        m.sweep(brow, rect(.34, .035, .012), "red", up=[(np.cos(t), np.sin(t), 0) for t in np.radians(np.linspace(8, 172, 9))], end="tomato", wear=.3)
    # Its tip: brass, and a stalk for the star and the flag.
    tip = lean(np.array((0, 7.93, 0)))
    axis = unit(lean(np.array((0, 8.4, 0))) - lean(np.array((0, 7.7, 0))))
    m.lathe(tip, tip + axis, [(-.08, .255), (-.02, .262), (.02, .24), (.1, .16), (.2, .10), (.27, .07), (.29, .095), (.33, .095), (.36, .05), (.43, .055), (.50, .085), (.56, .085), (.62, .05), (.64, .02)],
            "brass", sides=12)
    m.stick([tip + axis * .6, tip + axis * 1.12], [.018, .013], "brass", sides=6, per=1)
    m.spot("star", tip + axis * 1.12)
    m.spot("flag", tip + axis * .98)
    m.spot("flag_low", tip + axis * .70)


RUNGS = 15
RUNG = .235


def ladder_at(along):
    """A place on the ladder: metres up along it from the ground, in the middle between its rails."""
    low, high = np.array((0, 0.0, -2.27)), np.array((0, 3.62, -1.86))
    return low + unit(high - low) * along


def ladder(m):
    with facing(m, LADDER, 0, 0):
        up = unit(ladder_at(1) - ladder_at(0))
        for x in (-1, 1):
            # The rails end in handles that bend in over the platform.
            line = [ladder_at(-.12) + (.235 * x, 0, 0), ladder_at(1.8) + (.225 * x, 0, 0), ladder_at(3.62) + (.215 * x, 0, 0), ladder_at(4.02) + (.215 * x, .0, .02),
                    (.225 * x, 4.30, -1.72), (.235 * x, 4.36, -1.60), (.245 * x, 4.33, -1.50)]
            m.stick(line, [.036, .034, .033, .033, .033, .033, .035], "plank", sides=8, per=3, up=(1, 0, 0))
            m.ball(line[-1] + np.array((0, -.004, .012)), (.047, .047, .047), "brass", 8)
            m.lathe(ladder_at(-.06) + (.235 * x, 0, 0), ladder_at(1) + (.235 * x, 0, 0), [(0, .05), (.12, .05), (.14, .037)], "brass", sides=8)
        for k in range(RUNGS):
            c = ladder_at((k + 1) * RUNG)
            half = .225 - .008 * k / RUNGS
            paint = ("red", "yellow", "turf", "lemon")[k % 4]
            m.stick([c - (half, 0, 0), c - (.12, .003, 0), c + (.12, -.003, 0), c + (half, 0, 0)], .0235, paint, sides=6, per=1, up=(0, 0, 1), caps=(False, False), wear=[.35, .95, .95, .35])
        # Two short arms hold it to the hull.
        for h in (1.9, 3.1):
            c = ladder_at(h)
            r = wide(HULL, c[1])
            for x in (-1, 1):
                m.stick([(c[0] + .22 * x, c[1], c[2] + .01), (.22 * x, c[1] - .02, -r + .04)], .02, "brass", sides=6, per=1)
        for k in range(RUNGS + 1):
            m.spot("rung%02d" % k, ladder_at(k * RUNG))
        m.spot("ladder_up", up)


POLE_OUT = 2.16


def pole(m):
    with facing(m, POLE, 0, 0):
        low = ground(POLE_OUT, 0)
        m.stick([(0, low - .1, -POLE_OUT), (0, 4.98, -POLE_OUT)], .032, "brass", sides=8, per=1)
        # Held by two bent arms that come from under the roof.
        for x in (-1, 1):
            m.stick([(0, 4.92, -POLE_OUT), (.05 * x, 5.04, -2.02), (.2 * x, 5.13, -1.72), (.3 * x, 5.17, -1.42)], .026, "plank", sides=6)
        m.ball((0, 5.0, -POLE_OUT), .062, "brass", 8)
        m.lathe((0, low - .04, -POLE_OUT), (0, 1, -POLE_OUT), [(0, .34), (.08, .335), (.115, .29), (.12, .05), (.16, .045), (.17, .03)], "stone", sides=10)
        m.spot("pole", (0, 0, -POLE_OUT))


# ------------------------------------------------------------------ the slide

STEP = 0.1            # how far apart the places are that the game knows of its curve


def smooth(values, much):
    n = max(1, int(much / STEP / 2))
    k = np.hanning(2 * n + 3)[1:-1]
    pad = np.concatenate([np.full(n, values[0]), values, np.full(n, values[-1])])
    return np.convolve(pad, k / k.sum(), "valid")


def chute_line():
    """The curve of the slide: for every STEP metres its place, the way down it, and its own up,
    which leans into the bends."""
    parts = [(.95, 0.0, 0.0), (4.9, -138.0, 0.0), (1.9, 48.0, 0.0), (1.55, 0.0, 0.0)]   # (metres, turn in degrees)
    bend = np.concatenate([np.full(int(round(p[0] / STEP)), np.radians(p[1]) / p[0]) for p in parts])
    n = len(bend)
    bend = smooth(bend, 1.1)
    s = np.arange(n + 1) * STEP
    # How steep it is along the way: level where she sits down, steep, a gentle wave, steep, and level at the end.
    where = [0, .38, .7, 1.4, 3.6, 4.9, 5.9, 7.0, 7.9, 8.6, s[-1]]
    steep = [0, 0, 14, 31, 30, 15, 24, 25, 9, 2.5, 1.0]
    slope = smooth(np.interp(s[:-1], where, steep), .55)
    end = .30 - .02
    drop = FLOOR + .045 - end
    for _ in range(30):
        fall = np.sum(np.sin(np.radians(slope))) * STEP
        slope = np.where(slope > 3, slope * (drop / fall) ** .9, slope)
    turn = np.radians(SLIDE) + np.concatenate([[0], np.cumsum(bend * STEP)])
    slope = np.radians(np.concatenate([slope, slope[-1:]]))
    d = np.stack([np.sin(turn) * np.cos(slope), -np.sin(slope), -np.cos(turn) * np.cos(slope)], 1)
    at = np.zeros((n + 1, 3))
    at[0] = way(SLIDE) * 1.42 + (0, FLOOR + .045, 0)
    for i in range(n):
        at[i + 1] = at[i] + (d[i] + d[i + 1]) * .5 * STEP
    bends = np.concatenate([bend, bend[-1:]])
    roll = smooth(bends, 1.0) * np.radians(38)          # (a bend to the left has a minus sign)
    side = np.cross(d, (0, 1, 0))
    side /= np.linalg.norm(side, axis=1, keepdims=True)  # to her right as she goes down
    up = np.cross(side, d)
    # Leaning into the bend: in a bend to the left its left side goes down.
    lean_ = up * np.cos(roll)[:, None] + side * np.sin(roll)[:, None]
    return s, at, d, lean_, bends


def slide():
    m = Timber("playground_slide", seed=9)
    s, at, d, up, bends = chute_line()
    n = len(s)
    side = np.cross(d, up)
    for i in range(n):
        m.spot("at%02d" % i, at[i])
        m.spot("up%02d" % i, up[i])
    # Every other place is enough for the shape of it.
    pick = np.arange(0, n, 2) if (n - 1) % 2 == 0 else np.concatenate([np.arange(0, n - 1, 2), [n - 1]])
    line, ups = at[pick], up[pick]
    # The trough: smooth and shining. Its sides are low where she gets in and out.
    inside = [(-.335, .275), (-.325, .20), (-.30, .105), (-.245, .034), (-.15, .004), (0, 0), (.15, .004), (.245, .034), (.30, .105), (.325, .20), (.335, .275)]
    high = np.interp(s[pick], [0, .35, .9, s[-1] - .9, s[-1]], [.62, .74, 1, 1, .62])
    trough(m, line, ups, inside, high, "enamel", 1)
    outside = [(-.372, .262), (-.366, .17), (-.335, .05), (-.265, -.03), (-.15, -.052), (.15, -.052), (.265, -.03), (.335, .05), (.366, .17), (.372, .262)]
    trough(m, line, ups, outside, high, "red", -1, wear=.22)
    # Its rims, round and good to hold.
    sides = np.cross(np.gradient(line, axis=0), ups)
    sides /= np.linalg.norm(sides, axis=1, keepdims=True)
    for x in (-1, 1):
        rim = line + sides * .354 * x + ups * (.282 * high)[:, None]
        first = rim[0] + (rim[0] - rim[1]) * .1
        m.stick(np.concatenate([[first], rim[1:-1], [rim[-1] + (rim[-1] - rim[-2]) * .15]]), .034, "yellow", sides=7, per=1, wear=.3)
        for i in (0, -1):
            m.ball(rim[i], .046, "brass", 8)
    # Its lip at the end, rolled down.
    e, w, u, r = line[-1], d[-1], ups[-1], sides[-1]
    lip = [(x * .3, y) for x, y in zip(np.linspace(-1, 1, 7), (.03, .008, 0, 0, 0, .008, .03))]
    rows = []
    for out, down in ((0, 0), (.03, -.004), (.05, -.022), (.052, -.05), (.03, -.075)):
        rows.append([e + w * out + r * x + u * (y + down) for x, y in lip])
    skin(m, np.array(rows), "enamel")
    # Bands where its lengths are bolted together, and the legs that carry it.
    for i in range(int(1.7 / STEP), n - int(.7 / STEP), int(1.2 / STEP)):
        band(m, at[i], d[i], up[i], np.interp(s[i], [0, .35, .9, s[-1] - .9, s[-1]], [.62, .74, 1, 1, .62]))
    for where in (2.15, 3.75, 5.35, 6.95, 8.55):
        legs(m, at, d, up, int(where / STEP))
    return m


def trough(m, line, ups, section, high, paint, shows, **more):
    p = np.asarray(section, float)
    n, k = len(line), len(p)
    ways = np.gradient(line, axis=0)
    ways /= np.linalg.norm(ways, axis=1, keepdims=True)
    side = np.cross(ways, ups)
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    pts, nrm, us, vs = [], [], [], []
    for i in range(n):
        q = p * (1.0, high[i])
        t = np.gradient(q, axis=0)
        o = np.stack([-t[:, 1], t[:, 0]], 1) * shows
        o /= np.linalg.norm(o, axis=1, keepdims=True)
        pts.append(line[i] + q[:, :1] * side[i] + q[:, 1:] * ups[i])
        nrm.append(o[:, :1] * side[i] + o[:, 1:] * ups[i])
        us.append(np.full(k, long[i]))
        vs.append(np.linspace(-1, 1, k))
    cor = []
    for j in range(n - 1):
        for i in range(k - 1):
            a = j * k + i
            cor += [(a, a + 1, a + k), (a + 1, a + 1 + k, a + k)]
    m.piece(np.concatenate(pts), np.concatenate(nrm), cor, paint, u=np.concatenate(us), v=np.concatenate(vs), **more)


def skin(m, rows, paint, **more):
    """A smooth sheet through rows of points."""
    a, b = rows.shape[:2]
    du, dv = np.gradient(rows, axis=0), np.gradient(rows, axis=1)
    nrm = np.cross(dv, du).reshape(-1, 3)
    cor = []
    for j in range(a - 1):
        for i in range(b - 1):
            q = j * b + i
            cor += [(q, q + 1, q + b), (q + 1, q + 1 + b, q + b)]
    if nrm[:, 1].sum() < 0:
        nrm = -nrm
    m.piece(rows.reshape(-1, 3), nrm, cor, paint, u=.5, **more)


def band(m, at, d, up, high):
    side = np.cross(d, up)
    line = [(-.385, .235), (-.378, .16), (-.345, .035), (-.272, -.044), (-.15, -.066), (.15, -.066), (.272, -.044), (.345, .035), (.378, .16), (.385, .235)]
    pts = [at + side * x + up * (y * high) for x, y in line]
    outs = np.gradient(np.array(line), axis=0)
    outs = np.stack([outs[:, 1], -outs[:, 0]], 1)
    m.sweep(pts, rect(.075, .026, .01), "plank", up=[side * o[0] + up * o[1] for o in outs])


def legs(m, at, d, up, i):
    """Two legs that stand astride under the chute, with a crossbar between them."""
    side = np.cross(d[i], (0, 1, 0))
    side /= np.linalg.norm(side)
    c = at[i]
    low = ground(c[0], c[2])
    tall = c[1] - low
    tops, feet = [], []
    for x in (-1, 1):
        top = c + np.cross(d[i], up[i]) * .30 * x + up[i] * -.045
        foot = c + side * (.36 + .13 * tall / 2.5) * x
        foot = np.array((foot[0], ground(foot[0], foot[2]) - .12, foot[2]))
        tops.append(top)
        feet.append(foot)
        m.lathe(foot, top, [(0, .075), (.2, .072), (.22, .055), (np.linalg.norm(top - foot), .046)], "wood", sides=8, ao=([0, .3, np.linalg.norm(top - foot) - .2, np.linalg.norm(top - foot)], [.75, 1, 1, .7]))
        m.lathe((foot[0], foot[1] + .06, foot[2]), foot + (0, 1, 0), [(0, .15), (.09, .145), (.115, .11), (.12, .04)], "stone", sides=8)
    # A saddle under the trough.
    a, b = tops[0] + (tops[0] - tops[1]) * .16, tops[1] + (tops[1] - tops[0]) * .16
    m.plank(a - up[i] * .045, b - up[i] * .045, .11, .07, "plank", face=up[i])
    if tall > 1.15:
        for t0, t1 in ((.30, .30),) if tall < 1.9 else ((.26, .62), (.62, .26)):
            p, q = feet[0] + (tops[0] - feet[0]) * t0, feet[1] + (tops[1] - feet[1]) * t1
            m.plank(p + (p - q) * .06, q + (q - p) * .06, .055, .035, "beam", face=d[i] * (1, 0, 1))


# ------------------------------------------------------------------ the fence, the arch, the edges

def pencil(m, foot, top, thick, paint, tip=None, sides=6, wear=.3, **more):
    """A coloured pencil as big as a fence post, sharpened."""
    foot, top = np.asarray(foot, float), np.asarray(top, float)
    long = np.linalg.norm(top - foot)
    cone = thick * 2.7
    m.lathe(foot, top, [(0, thick), (long - cone, thick), (long - cone + .002, thick * .97, "pale"), (long - cone * .34, thick * .36), (long - cone * .335, thick * .36, tip or paint), (long, .004)],
            paint, sides=sides, sharp=30, wear=wear, **more)


def rails(m, half, back=.075, heights=(.15, .385)):
    for y in heights:
        m.plank((-half - .02, y + m.rng.uniform(-.008, .008), back), (half + .02, y + m.rng.uniform(-.008, .008), back), .062, .034, "wood", face=(0, 0, 1), wear=0)


def pencils(name, paints, seed, cat=None):
    """1.2 m of the fence. `cat`: in its middle a wide board with the ears and the face of a cat."""
    def make():
        m = Timber(name, seed=seed)
        half, r = .6, .064
        rails(m, half)
        places = [-.5, -.3, -.1, .1, .3, .5] if cat is None else [-.51, -.33, .33, .51]
        for i, x in enumerate(places):
            h = .575 + .075 * np.sin(i * 2.1 + seed * 1.7) + m.rng.uniform(-.015, .015)
            pencil(m, (x, -.12, 0), (x + m.rng.uniform(-.014, .014), h, m.rng.uniform(-.012, .012)), r, paints[i % len(paints)], turn=m.rng.uniform(0, 60), wear=.22 + .2 * m.rng.random())
        if cat:
            w, h = .2, .50
            head = [(-w, -.1), (w, -.1), (w, h - .1), (w - .012, h + .13), (w * .36, h + .035), (-w * .36, h + .035), (-w + .012, h + .13), (-w, h - .1)]
            m.plate(rounded(head, [0, 0, .06, .034, .05, .05, .034, .06], 3), .044, cat, soft=.009, grain=(0, 1), wide=.4, wear=.25)
            # Its face looks toward the road (-Z).
            with m.at((0, 0, 0), (-1, 0, 0), (0, 1, 0)):
                for x in (-1, 1):
                    m.plate([(x * w * .47 + .021 * np.cos(a), .355 + .031 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 9)[:-1]], .054, "dark", soft=.004, back=False)
                    m.plate([(x * w * .47 + .006 + .007 * np.cos(a), .368 + .008 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 7)[:-1]], .058, "white", soft=.002, back=False)
                    m.plate([(x * (w - .035), h + .085), (x * (w - .10), h + .032), (x * (w - .025), h + .015)], .052, "rose", soft=.003, back=False)
                    for k in (-1, 1):
                        m.plank((x * .075, .292 + k * .009, .0225), (x * .162, .292 + k * .032, .0225), .009, .006, "dark", face=(0, 0, 1), back=False, bevel=.002)
                m.plate(rounded([(-.028, .318), (0, .290), (.028, .318)], .008, 2), .056, "rose", soft=.004, back=False)
                m.stick([(-.045, .272, .024), (-.022, .258, .025), (0, .274, .025), (.022, .258, .025), (.045, .272, .024)], .005, "dark", sides=4, per=2)
        return m
    return make


def arch():
    """Between two huge pencils a board with the ears of a cat. The letters are set on it by the game."""
    m = Timber("playground_arch", seed=11)
    for x, paint in ((-1, "yellow"), (1, "yellow")):
        foot, top = np.array((1.42 * x, -.25, 0.0)), np.array((1.47 * x, 2.98, 0.0))
        pencil(m, foot, top, .118, paint, "red", sides=6, turn=30, wear=.16)
        d = unit(top - foot)
        # Red rings near the ground and under the board, and a stone foot.
        for at in (.62, .74, 1.78):
            m.lathe(foot + d * at, foot + d * (at + .055), [(0, .124), (.012, .136), (.043, .136), (.055, .124)], "red" if at != .74 else "lemon", sides=12, wear=.2)
        m.lathe(foot + d * .12, foot + d * .40, [(0, .25), (.17, .24), (.215, .20), (.23, .12)], "stone", sides=9)
        # Brackets that carry the board.
        m.stick([foot + d * 1.85 + (-.05 * x, 0, 0), foot + d * 2.02 + (-.22 * x, 0, 0), foot + d * 2.22 + (-.42 * x, .02, 0)], [.03, .034, .026], "plank", sides=6)
    def edge(grow):
        xs = np.linspace(-1.40 - grow, 1.40 + grow, 17)
        low = [(x, 2.02 + .20 * np.cos(x / 1.40 * np.pi / 2) - grow) for x in xs]
        t = lambda x: 2.40 + .245 * np.cos(x / 1.40 * np.pi / 2) + grow
        up = [(1.40 + grow, t(1.40)), (1.33 + grow * .8, 2.78 + grow * 1.9), (.86 - grow * .2, t(.90))]
        up += [(x, t(x)) for x in np.linspace(.66, -.66, 9)]
        up += [(-.86 + grow * .2, t(.90)), (-1.33 - grow * .8, 2.78 + grow * 1.9), (-1.40 - grow, t(1.40))]
        by = [.05] + [.02] * 15 + [.05] + [.06, .045, .07] + [.02] * 9 + [.07, .045, .06]
        return rounded(low + up, by, 3)
    m.plate(edge(.045), .07, "yellow", soft=.014, grain=(1, 0), wide=.5, wear=.2)
    m.plate(edge(-.01), .105, "red", soft=.012, grain=(1, 0), wide=.5, wear=.08, under="tomato")
    for x in (-1, 1):
        for z in (-1, 1):
            ear = [(x * 1.30, 2.685), (x * 1.055, 2.585), (x * 1.315, 2.53)]
            with m.at((0, 0, 0), (z, 0, 0), (0, 1, 0)):
                p = [(z * a, b) for a, b in ear]
                area = sum(p[i][0] * p[(i + 1) % 3][1] - p[(i + 1) % 3][0] * p[i][1] for i in range(3))
                m.plate(rounded(p if area > 0 else p[::-1], .02, 2), .122, "rose", soft=.004, back=False)
            m.nail((x * 1.33, 2.21, .053 * z), (0, 0, z), .02, "brass")
    # A small rocket flies over the middle of it.
    with m.at((0, 2.70, 0)):
        m.lathe((0, 0, 0), (0, .5, 0), [(0, .05), (.03, .085), (.12, .105), (.24, .098), (.25, .098, "red"), (.34, .062), (.42, .012)], "lemon", sides=10, wear=.12)
        m.lathe((0, -.045, 0), (0, .01, 0), [(0, .052), (.055, .04)], "dark", sides=10)
        for k in range(3):
            a = np.radians(k * 120 + 90)
            with m.at((0, 0, 0), (np.cos(a), 0, np.sin(a)), (0, 1, 0)):
                m.plate(rounded([(.07, .02), (.16, -.085), (.185, .0), (.10, .15)], .014, 2), .026, "turf", soft=.006)
        for z in (-1, 1):
            m.ball((0, .175, .094 * z), (.036, .036, .02), "denim", 8)
            m.hoop((0, .175, .10 * z), .038, disc(.008, 5), "brass", axis=(0, 0, 1), steps=10)
    return m


def log(name, long, thick, seed):
    def make():
        m = Timber(name, seed=seed)
        r = m.rng
        xs = np.linspace(-long / 2, long / 2, 4)
        line = [(x, thick * .42 + r.uniform(-.008, .008), .035 * long * np.cos(x / long * np.pi) + r.uniform(-.006, .006)) for x in xs]
        m.stick(line, [thick * k for k in (1.0, .94, .97, .90)], "plank" if seed % 2 else "wood", sides=8, per=1)
        x = long * r.uniform(-.25, .25)
        m.stick([(x, thick * 1.1, .02), (x + .015, thick * 1.62, .035)], [thick * .34, thick * .27], "plank" if seed % 2 else "wood", sides=6, per=1)
        return m
    return make


def stones(name, seed):
    def make():
        m = Timber(name, seed=seed)
        r = m.rng
        x = -.36
        for k in range(4):
            w = r.uniform(.085, .15)
            m.ball((x + w, w * .28, r.uniform(-.04, .04)), (w * 1.06, w * r.uniform(.62, .85), w * r.uniform(.85, 1.0)), "stone", sides=8, rows=5)
            x += w * 1.95
        return m
    return make


def stump(name, high, wide, seed):
    """To step from one to the next. One sees its rings from above."""
    def make():
        m = Timber(name, seed=seed)
        r = m.rng
        profile = [(-.12, wide * 1.17), (.02, wide * 1.09), (high * .45, wide), (high - .02, wide * .985), (high, wide * .93)]
        m.lathe((0, 0, 0), (0, 1, 0), profile, "beam", sides=11, turn=r.uniform(0, 30), boards=0)
        m.lathe((0, high - .004, 0), (0, high + 1, 0), [(0, wide * .94), (.012, wide * .90), (.0125, wide * .62, "wood"), (.013, wide * .60, "pale"), (.0135, wide * .33, "wood"), (.014, wide * .30, "pale"), (.0142, .01)], "pale", sides=11, turn=r.uniform(0, 30))
        return m
    return make


def mittens():
    """Lost mittens, a sock and a cap on a post with pegs: whose are they?"""
    m = Timber("playground_mittens", seed=3)
    m.lathe((0, -.2, 0), (0, 1.16, 0), [(0, .062), (1.22, .054), (1.23, .066), (1.29, .066), (1.33, .035), (1.36, .01)], "willow", sides=8, wear=.3)
    m.lathe((0, 0, 0), (0, .07, 0), [(0, .14), (.045, .13), (.07, .08)], "stone", sides=9)
    m.plank((-.36, .93, -.052), (.36, .955, -.052), .10, .034, "lemon", face=(0, 0, -1), wear=.3)
    m.plate(rounded([(-.15, 1.03), (.15, 1.03), (.15, 1.17), (0, 1.235), (-.15, 1.17)], [.02, .02, .03, .03, .03], 2), .034, "white", soft=.008, wear=.15)
    def mitten(x, tilt, paint, cuff, flip=1):
        with m.at((x, .905, -.105), (np.cos(tilt), np.sin(tilt), 0), (-np.sin(tilt), np.cos(tilt), 0)):
            hand = [(.052, -.055), (.060, -.13), (.050, -.185), (.018, -.215), (-.018, -.215), (-.050, -.185), (-.058, -.15), (-.088, -.128), (-.104, -.098), (-.086, -.078), (-.062, -.086), (-.052, -.055)]
            p = [(a * flip, b) for a, b in hand]
            m.plate(rounded(p if flip > 0 else p[::-1], .014, 2)[::-1], .052, paint, soft=.02, sharp=75)
            m.plate(rounded([(-.058, -.058), (.058, -.058), (.060, 0), (-.060, 0)], .012, 2), .062, cuff, soft=.018, sharp=75)
        m.stick([(x, .955, -.06), (x, .945, -.115), (x, .965, -.128)], [.011, .010, .009], "beam", sides=5, per=1)
    mitten(-.27, .10, "red", "white")
    mitten(-.11, -.14, "denim", "yellow", -1)
    # A striped sock, and a cap with a bobble on the top of the post.
    with m.at((.10, .905, -.10), (np.cos(.08), np.sin(.08), 0)):
        for k, paint in enumerate(("turf", "white", "turf", "white")):
            m.plate(rounded([(-.044, -.05 * k - .05), (.044, -.05 * k - .05), (.044, -.05 * k), (-.044, -.05 * k)], .02, 2), .046, paint, soft=.014, sharp=75)
        m.plate(rounded([(-.044, -.20), (.044, -.20), (.044, -.30), (-.03, -.305), (-.095, -.295), (-.115, -.262), (-.09, -.235), (-.044, -.225)][::-1], .016, 2), .046, "turf", soft=.018, sharp=75)
    m.stick([(.10, .955, -.06), (.10, .945, -.115), (.10, .965, -.128)], [.011, .010, .009], "beam", sides=5, per=1)
    m.stick([(.27, .955, -.06), (.27, .945, -.115), (.27, .965, -.128)], [.011, .010, .009], "beam", sides=5, per=1)
    m.lathe((0, 1.13, 0), (.035, 1.40, .01), [(0, .092), (.045, .098), (.05, .090, "rose"), (.13, .082), (.19, .052), (.215, .02)], "white", sides=11, sharp=70)
    m.ball((.038, 1.365, .01), .044, "white", 8)
    return m


def tyre():
    """An old tyre that hangs from the arm of a tree by three ropes. Its zero is where the rope is tied."""
    m = Timber("playground_tyre", seed=8)
    y = -2.05
    m.hoop((0, y, 0), .285, rect(.17, .15, .055), "rubber", axis=(0, 1, 0), steps=18, face="out", wear=0)
    m.hoop((0, y, 0), .366, rect(.10, .02, .008), "dark", axis=(0, 1, 0), steps=18, face="out")
    knot = np.array((0, -1.12, 0))
    m.stick([(0, .1, 0), knot + (0, .02, 0)], [.019, .019], "rope", sides=6, per=1)
    m.ball(knot, (.042, .055, .042), "rope", 8)
    for k in range(3):
        a = np.radians(k * 120 + 30)
        w = np.array((np.sin(a), 0, -np.cos(a)))
        m.stick([knot, w * .285 + (0, y + .07, 0)], [.014, .014], "rope", sides=5, per=1)
        m.hoop(w * .285 + (0, y, 0), .098, disc(.014, 5), "rope", axis=np.cross(w, (0, 1, 0)), steps=9)
    m.spot("seat", (0, y + .075, 0))
    return m


EDGES = {
    "playground_fence_a": pencils("playground_fence_a", ("red", "lemon", "yellow"), 1),
    "playground_fence_b": pencils("playground_fence_b", ("willow", "yellow", "turf", "lemon"), 2, "lemon"),
    "playground_fence_c": pencils("playground_fence_c", ("denim", "lemon", "red"), 3),
    "playground_arch": arch,
    "playground_log_a": log("playground_log_a", .72, .088, 21),
    "playground_log_b": log("playground_log_b", .98, .098, 22),
    "playground_log_c": log("playground_log_c", 1.22, .092, 23),
    "playground_stones_a": stones("playground_stones_a", 31),
    "playground_stones_b": stones("playground_stones_b", 32),
    "playground_stump_a": stump("playground_stump_a", .22, .21, 41),
    "playground_stump_b": stump("playground_stump_b", .36, .19, 42),
    "playground_stump_c": stump("playground_stump_c", .50, .20, 43),
    "playground_mittens": mittens,
    "playground_tyre": tyre,
}


MODELS = {"playground_rocket": rocket, "playground_slide": slide, **EDGES}
