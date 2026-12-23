"""Pieces of fences, each from one post to the next along x, for Props.fence() (scripts/props/fence.gd).

A piece begins with its post at x = 0 and ends just before the next post; `long` in its marks says
where that is. The game bends the pieces along the ground and melts them into one skin, so all pieces
of one kind must have the same paints in the same order. A post of its own ends a fence, and a
gate has two gate posts and a leaf that hangs from x = 0.
"""
import numpy as np

from prop_kit import (BRASS, DARK, HONEY, IRON, LEAF, LEMON, MOSS, PALE, Prop, RED, ROCK, ROCK2, ROCK3, SOIL, WHITE, WICKER, WICKER2,
                      WILLOW, WOOD, WOOD2, WOOD3, YELLOW, ellipse, heart, smooth, unit)

PICKET = {"paint": WHITE, "paint2": ("f7efce", "dccfa4"), "rail": ("efe6c4", "cdbf94"), "bare": WOOD2, "moss": MOSS, "leaf": WILLOW, "red": RED, "yellow": YELLOW}
RAIL = {"wood": WOOD2, "wood2": WOOD, "end": PALE, "ring": HONEY, "dark": WOOD3, "moss": MOSS, "iron": IRON, "red": RED}
LOG = {"bark": WOOD3, "bark2": DARK, "end": PALE, "ring": HONEY, "moss": MOSS, "white": WHITE, "red": RED, "leaf": WILLOW}
STONE = {"rock": ROCK, "rock2": ROCK2, "rock3": ROCK3, "gap": ("9c9477", "787159"), "moss": MOSS, "leaf": WILLOW, "white": WHITE, "yellow": YELLOW}
WOVEN = {"withe": WICKER, "withe2": WICKER2, "stake": WOOD3, "end": PALE, "clay": ("cf7a4e", "a2553a"), "leaf": LEAF, "blue": ("8b7bb8", "655795"), "yellow": YELLOW}


# ---- white pickets

def _picket(m, x, high, wide=.088, paint="paint", lean=0.0, hole=False, chip=False, z=-.030, foot=.045):
    """One pale with a round-shouldered top; it stands before the rails."""
    w = wide / 2
    top = [(w, high - .058), (w * .60, high - .014), (0, high)]
    if chip:
        top = [(w, high - .150), (w * .45, high - .132), (w * .20, high - .158), (0, high - .118)]
    right = [(w, foot)] + top
    left = [(-px, py) for px, py in right[:-1]][::-1]
    if chip:
        left = [(-w * .35, high - .140), (-w, high - .100), (-w, foot)]
    line = np.array(right + left)
    t = .021
    with m.put((x, 0, z), turn=(0, 0, lean)):
        if hole:
            m.cut(line, t, paint, turn=(0, 180, 0), edge=.0045, holes=[heart(.050, at=(0, high - .135), small=True)], back="flat")
            return
        n = len(line)
        # (planed in front, plain behind)
        c = line.mean(axis=0)
        small = c + (line - c) * (1 - .010 / w * .6, 1 - .012 / high)
        pts = np.concatenate([np.column_stack([small, np.full(n, -t / 2)]), np.column_stack([line, np.full(n, -t / 2 + .006)]), np.column_stack([line, np.full(n, t / 2)])])
        faces = [tuple(range(n))[::-1], tuple(range(2 * n, 3 * n))]
        faces += [(j, (j + 1) % n, (j + 1) % n + n, j + n) for j in range(n)] + [(j + n, (j + 1) % n + n, (j + 1) % n + 2 * n, j + 2 * n) for j in range(n)]
        m.poly(pts, faces, paint if not chip else [paint] * len(faces), 34, closed=True)


def _picket_post(m, high=.66, at=0.0):
    m.beam([(at, -.12, 0), (at, high - .075, 0)], .074, .074, "paint", across=(1, 0, 0), edge=.009, plain=True)
    with m.put((at, high - .078, 0)):
        m.lathe([(.034, 0), (.058, .004), (.057, .020), (.028, .031), (.043, .056), (.034, .082), (0, .095)], "paint2", sides=8, crease=50, spin=22.5)


def _picket_piece(name, odd=None):
    m = Prop(name, PICKET)
    long, many = 1.26, 8
    _picket_post(m)
    for y in (.170, .400):
        m.beam([(.02, y, .0), (long / 2, y - .004, .0), (long - .02, y, .0)], .058, .028, "rail", across=(0, 1, 0), edge=.005, plain=True)
    for k in range(many):
        x = .105 + k * (long - .21) / (many - 1)
        # A line that hangs between the posts like a garland.
        high = .600 - .115 * np.sin((x / long) * np.pi) + m.rng.uniform(-.006, .006)
        paint = "paint2" if m.rng.random() < .22 else "paint"
        _picket(m, x, high, m.rng.uniform(.084, .092), paint if odd != "mended" or k != 5 else "bare", m.rng.uniform(-1.2, 1.2) if odd != "chip" or k != 2 else 5.0,
                hole=odd == "heart" and k in (3, 4), chip=odd == "chip" and k == 5)
        for y in (.170, .400)[:1 if odd == "chip" and k == 5 else 2]:
            m.dome((x, y + .004, -.0405), .0070, .004, "rail", sides=4, rows=1, turn=(-90, 0, 0))
    # Grass, moss and a few flowers where the mower does not reach.
    for k in range(5 if odd != "heart" else 9):
        x = m.rng.uniform(.06, long - .1)
        root = np.array([x, -.01, m.rng.uniform(-.055, -.02)])
        for j in range(3):
            a = (j - 1) * .55 + m.rng.uniform(-.2, .2)
            m.leaf(root, root + (np.sin(a) * .075, m.rng.uniform(.075, .125), -.03), .022, "leaf", bow=.12, up=(0, 0, -1), small=True)
        if odd == "heart" and k % 2 == 0:
            m.cord([root, root + (.01, .13, -.03)], .0035, "leaf", sides=3, per=1, ends=False)
            m.bloom(root + (.01, .135, -.036), .050, "yellow" if k % 4 else "red", "red" if k % 4 else "yellow", petals=5, turn=(-38, 0, m.rng.uniform(-20, 20)), cup=.2)
    if odd == "chip":
        m.sheet(lambda u, v: (.40 + (u - .5) * .10 * (1 - .4 * v), .418 + .0 * u - .055 * v * np.sin(np.clip(u, .05, .95) * np.pi) ** .5, -.0175 - .003 * np.sin(v * 3)), 4, 2, "moss", thick=0, under=False, away=(.4, .4, 1))
    m.marks["long"] = [long]
    m.marks["high"] = [.60]
    return m


def fence_picket_1():
    return _picket_piece("fence_picket_1")


def fence_picket_2():
    return _picket_piece("fence_picket_2", "heart")


def fence_picket_3():
    return _picket_piece("fence_picket_3", "chip")


def fence_picket_4():
    return _picket_piece("fence_picket_4", "mended")


def fence_picket_post():
    m = Prop("fence_picket_post", PICKET)
    _picket_post(m)
    m.marks["long"] = [0]
    return m


def fence_picket_gate_post():
    """The tall post beside a gate."""
    m = Prop("fence_picket_gate_post", PICKET)
    m.beam([(0, -.14, 0), (0, .80, 0)], .100, .100, "paint", across=(1, 0, 0), edge=.012, plain=True)
    m.beam([(0, .0, 0), (0, .12, 0)], .124, .124, "paint2", across=(1, 0, 0), edge=.010)
    with m.put((0, .795, 0)):
        m.lathe([(.052, 0), (.082, .006), (.082, .026), (.046, .038), (.036, .050), (.060, .078), (.062, .102), (.044, .128), (0, .138)], "paint2", sides=12, crease=50, spin=15)
    m.marks["long"] = [0]
    return m


def fence_picket_gate():
    """The leaf of a gate, 1.16 wide, hanging from x = 0; its latch is at the other end."""
    m = Prop("fence_picket_gate", PICKET)
    W, many = 1.16, 8
    for y in (.150, .470):
        m.beam([(.005, y, .004), (W, y, .004)], .062, .028, "rail", across=(0, 1, 0), edge=.005)
    m.beam([(.03, .165, .026), (W - .04, .455, .026)], .055, .022, "rail", across=(0, 1, 0), edge=.004)
    for k in range(many):
        x = .058 + k * (W - .116) / (many - 1)
        high = .580 + .115 * np.sin(k / (many - 1) * np.pi)
        _picket(m, x, high, .096, "paint" if k % 3 else "paint2", 0, hole=k in (3, 4), z=-.022, foot=.075)
        for y in (.150, .470):
            m.dome((x, y, -.0325), .0065, .004, "rail", sides=5, rows=1, turn=(-90, 0, 0))
    # Strap hinges with curled ends, and the latch.
    for y in (.150, .470):
        m.beam([(-.012, y, -.036), (.10, y, -.036), (.20, y + .004, -.036), (.232, y + .022, -.036)], [.026, .024, .017, .010], .006, "bare", across=(0, 1, 0), edge=0, per=2)
        m.lathe([(.013, -.026), (.013, .026)], "bare", at=(-.012, y, -.030), sides=8, crease=40, closed=False)
    m.beam([(W - .10, .395, -.036), (W + .045, .395, -.036)], .018, .010, "red", across=(0, 1, 0), edge=0)
    m.lathe([(0, -.0), (.016, .002), (.018, .014), (.010, .024), (0, .026)], "red", at=(W - .10, .395, -.038), turn=(-90, 0, 0), sides=9, crease=70)
    m.marks["long"] = [W]
    return m


# ---- rails on posts

def _rail_post(m, x=0.0, high=.60, turn=0.0, r=.052):
    with m.put((x, 0, 0), turn=(m.rng.uniform(-2, 2), turn, m.rng.uniform(-2.5, 2.5))):
        # split from a trunk: five sides, its top cut slanting so that the rain runs off
        a = np.radians([10, 85, 150, 215, 290])
        ring = np.stack([np.sin(a), np.cos(a)], 1) * r * np.array([[1.0], [.9], [1.05], [.95], [1.02]])
        n = len(a)
        low = [(q[0] * 1.08, -.14, q[1] * 1.08) for q in ring]
        mid = [(q[0] * .98, high * .55, q[1] * .98) for q in ring]
        top = [(q[0] * .92, high + q[0] * .75, q[1] * .92) for q in ring]
        cap = [(q[0] * .74, high + .010 + q[0] * .62, q[1] * .74) for q in ring]
        pts = low + mid + top + cap
        faces, paints = [], []
        for j in range(3):
            for i in range(n):
                k = (i + 1) % n
                faces.append((j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i))
                paints.append("end" if j == 2 else ("wood" if (i + j) % 3 else "dark") if j < 2 else "wood")
        faces += [tuple(3 * n + i for i in range(n)), tuple(range(n))[::-1]]
        paints += ["end", "dark"]
        m.poly(pts, faces, paints, 40, closed=True)


def _rail(m, a, b, r, paint, paint2="dark", bend=.012):
    """A split rail from a to b, not quite straight, with its ends shaved thin."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    t = np.array([0, .06, .30, .62, .94, 1.0])
    line = a + (b - a) * t[:, None] + np.stack([np.zeros(6), np.array([0, 0, 1, .4, 0, 0]) * bend * m.rng.uniform(-1, 1) - .010 * np.sin(t * np.pi), np.array([0, 0, .6, 1, 0, 0]) * bend * m.rng.uniform(-1, 1)], 1)
    w = np.array([.55, .95, 1.06, 1.0, .92, .5]) * r
    sides = 6
    pts, faces, paints = [], [], []
    turn = m.rng.uniform(0, 1)
    way = unit(b - a)
    side = unit(np.cross((0, 1, 0), way))
    up = np.cross(way, side)
    lump = m.rng.uniform(.86, 1.12, sides)
    for c, ww in zip(line, w):
        for i in range(sides):
            q = (i + turn) / sides * 2 * np.pi
            pts.append(c + (side * np.cos(q) * .85 + up * np.sin(q) * 1.1) * ww * lump[i])
    for j in range(5):
        for i in range(sides):
            k = (i + 1) % sides
            faces.append((j * sides + i, j * sides + k, (j + 1) * sides + k, (j + 1) * sides + i))
            paints.append("end" if j in (0, 4) else (paint2 if i == 4 or (i == 1 and j == 2) else paint))
    faces += [tuple(range(sides))[::-1], tuple(5 * sides + i for i in range(sides))]
    paints += ["end", "end"]
    m.poly(pts, faces, paints, 48, closed=True)


def _rail_piece(name, odd=None):
    m = Prop(name, RAIL)
    long = 1.70
    _rail_post(m, 0, .61 + m.rng.uniform(-.02, .02), m.rng.uniform(0, 70))
    for k, y in enumerate((.225, .470)):
        s = 1 if k else -1
        fall = odd == "fallen" and k == 1
        a = (-.115, y + .030 * s, .048 if k else -.048)
        b = (long + .115, (y - .024 * s) if not fall else .245, .048 if k else -.048)
        if fall:
            b = (long + .06, .030, -.085)
        _rail(m, a, b, .040, "wood2" if k else "wood")
    # A peg holds each rail, and iron wire is wound round one of them.
    m.cord([(.0, .245, -.10), (.0, .235, -.02)], [.011, .009], "end", sides=5, per=1)
    m.cord([(.0, .490, .10), (.0, .480, .02)], [.011, .009], "end", sides=5, per=1)
    if odd == "scarf":
        # Somebody lost a red mitten; somebody else hung it here, with its cuff over the rail.
        with m.put((.95, .455, .066), turn=(0, 4, 0)):
            m.beam([(0, .040, -.050), (0, .035, -.060), (.004, -.045, -.064), (.006, -.090, -.060)], [.060, .066, .076, .034], [.022, .024, .030, .018], "red", across=(1, 0, 0), edge=.008, per=2)
            m.beam([(.030, -.012, -.062), (.062, -.040, -.062), (.070, -.062, -.062)], [.030, .028, .016], [.022, .022, .014], "red", across=(.6, .8, 0), edge=.006, per=2)
            m.beam([(0, .052, -.002), (0, .067, -.030), (0, .035, -.060)], .068, .022, "end", across=(1, 0, 0), edge=.005)
    if odd == "moss":
        m.sheet(lambda u, v: (.52 + u * .34, .520 + .020 * np.sin(np.clip(v, .02, .98) * np.pi) ** .5 * np.sin(np.clip(u, .05, .95) * np.pi) ** .5 - .030 * (2 * v - 1) ** 2 - .008, .048 + (2 * v - 1) * .046), 5, 4, "moss", thick=0, under=False, crease=80, away=(.7, .3, .048))
    m.marks["long"] = [long]
    m.marks["high"] = [.52]
    return m


def fence_rail_1():
    return _rail_piece("fence_rail_1")


def fence_rail_2():
    return _rail_piece("fence_rail_2", "moss")


def fence_rail_3():
    return _rail_piece("fence_rail_3", "scarf")


def fence_rail_4():
    return _rail_piece("fence_rail_4", "fallen")


def fence_rail_post():
    m = Prop("fence_rail_post", RAIL)
    _rail_post(m, 0, .62, 30)
    m.marks["long"] = [0]
    return m


def fence_rail_gate_post():
    m = Prop("fence_rail_gate_post", RAIL)
    m.log((0, -.14, 0), (0, .86, 0), .078, "wood", "dark", "end", "ring", thin=.070, sides=9, seg=3, rough=.05)
    m.cord([(np.cos(t) * .083, .70 + .010 * np.sin(t * 2), np.sin(t) * .083) for t in np.linspace(0, 2 * np.pi, 11)], .009, "iron", sides=4, per=1, ends=False)
    m.marks["long"] = [0]
    return m


def fence_rail_gate():
    """A farm gate with five bars and a brace, hanging from x = 0."""
    m = Prop("fence_rail_gate", RAIL)
    W = 1.16
    for k, y in enumerate((.115, .235, .355, .475, .600)):
        m.beam([(.02, y + m.rng.uniform(-.004, .004), 0), (W, y + m.rng.uniform(-.006, .006), 0)], .068 if k in (0, 4) else .055, .024, ("wood", "wood2", "wood", "wood", "wood2")[k], across=(0, 1, 0), edge=.005, end="end")
    for x, h in ((.035, .74), (W - .035, .655), (W * .5, .640)):
        m.beam([(x, .070, -.022), (x, h, -.022)], .072 if x != W * .5 else .055, .026, "wood2" if x != W * .5 else "wood", across=(1, 0, 0), edge=.006, end="end")
    m.beam([(.055, .700, .022), (W * .5, .420, .022), (W - .06, .115, .022)], .055, .020, "dark", across=(0, 1, 0), edge=.004)
    for y in (.200, .590):
        m.beam([(-.020, y, -.040), (.20, y, -.040)], [.028, .016], .007, "iron", across=(0, 1, 0), edge=0)
        m.lathe([(.013, -.03), (.013, .03)], "iron", at=(-.020, y, -.036), sides=8, crease=40, closed=False)
    m.beam([(W - .12, .520, -.040), (W + .050, .520, -.040)], .020, .011, "iron", across=(0, 1, 0), edge=0)
    m.lathe([(0, 0), (.017, .002), (.019, .014), (.011, .025), (0, .027)], "red", at=(W - .12, .520, -.044), turn=(-90, 0, 0), sides=9, crease=70)
    m.marks["long"] = [W]
    return m


# ---- whole logs, laid as in the corner of a log cabin

def _log_piece(name, odd=None):
    m = Prop(name, LOG)
    long = 1.90
    rng = m.rng
    # Short logs across, with the long ones lying in their notches.
    m.log((0, .070, -.26), (0, .070, .26), .080, "bark", "bark2", "end", "ring", sides=9, seg=1)
    m.log((-.13, .185, .02), (long + .13, .185, -.02), .092, "bark", "bark2", "end", "ring", thin=.086, sides=9, seg=4, moss="moss" if odd == "moss" else None)
    m.log((0, .300, -.21), (0, .300, .21), .068, "bark", "bark2", "end", "ring", sides=9, seg=1)
    m.log((-.10, .415, -.02), (long + .10, .405, .02), .082, "bark", "bark2", "end", "ring", thin=.088, sides=9, seg=4)
    if odd == "moss":
        # A fern and red-capped mushrooms in its shelter.
        for x, h, r in ((1.18, .085, .036), (1.27, .060, .027)):
            m.cord([(x, -.01, -.125), (x + .004, h, -.128)], [.012, .010], "white", sides=6, per=1)
            m.lathe([(0, .010), (r * .7, .003), (r, .003), (r * .85, r * .45), (r * .45, r * .78), (0, r * .86)], "red", at=(x + .004, h - .004, -.128), sides=10, crease=70)
            for a in (.3, 2.4, 4.4):
                m.dome((x + .004 + np.cos(a) * r * .55, h + r * .57, -.128 + np.sin(a) * r * .55), r * .18, r * .10, "white", sides=5, rows=1)
    if odd == "fern":
        for k in range(8):
            a = (k / 7 - .5) * 2.4
            root = np.array([.62, -.01, -.12])
            m.leaf(root, root + (np.sin(a) * .20, .20 * np.cos(a) + .05, -.07 - .04 * np.cos(a)), .055, "leaf" if k % 2 else "moss", bow=.22)
    m.marks["long"] = [long]
    m.marks["high"] = [.50]
    return m


def fence_log_1():
    return _log_piece("fence_log_1")


def fence_log_2():
    return _log_piece("fence_log_2", "moss")


def fence_log_3():
    return _log_piece("fence_log_3", "fern")


def fence_log_post():
    m = Prop("fence_log_post", LOG)
    m.log((0, .070, -.26), (0, .070, .26), .080, "bark", "bark2", "end", "ring", sides=9, seg=1)
    m.log((0, .300, -.21), (0, .300, .21), .068, "bark", "bark2", "end", "ring", sides=9, seg=1)
    m.marks["long"] = [0]
    return m


def fence_log_gate_post():
    m = Prop("fence_log_gate_post", LOG)
    m.log((0, -.14, 0), (0, .84, 0), .105, "bark", "bark2", "end", "ring", thin=.092, sides=10, seg=3, rough=.06)
    m.leaf((.05, .0, -.10), (.14, .13, -.16), .05, "leaf", bow=.2)
    m.leaf((.02, .0, -.11), (-.05, .15, -.16), .05, "leaf", bow=.2)
    m.marks["long"] = [0]
    return m


# ---- a dry stone wall

def _stone_piece(name, odd=None):
    m = Prop(name, STONE)
    long, H, T = 1.50, .44, .15
    rng = m.rng
    paints = ["rock", "rock2", "rock", "rock3"]
    # The heart of the wall, seen between the stones.
    m.poly([(0, -.12, -T), (long, -.12, -T), (long, H, -T * .74), (0, H, -T * .74), (0, -.12, T), (long, -.12, T), (long, H, T * .74), (0, H, T * .74)],
           [(1, 0, 3, 2), (4, 5, 6, 7), (3, 7, 6, 2), (0, 4, 7, 3), (5, 1, 2, 6)], "gap", 20)
    for s in (-1, 1):
        def side(u, v, s=s):
            x = (1 - u) * long if s < 0 else u * long
            return (x, -.03 + (H + .03) * v, s * T * (1 - .26 * v))
        m.cobbles(side, 4, [5, 6, 5, 6] if s < 0 else [6, 5, 6, 5], paints, high=.040, gap=.014, jitter=.16, ends=True, soft=.24)
    # Flat stones on top, standing a little over the sides.
    many = 5
    x = 0.0
    wide = rng.uniform(.8, 1.2, many)
    wide = wide / wide.sum() * long
    for k in range(many):
        w, h, t = wide[k] - .012, rng.uniform(.060, .085), T * rng.uniform(1.12, 1.28)
        c = np.array([x + wide[k] / 2, H - .006, rng.uniform(-.012, .012)])
        ring = np.array([(-w / 2, -t * .8), (-w * .36, -t), (w * .34, -t * 1.02), (w / 2, -t * .78), (w / 2, t * .82), (w * .36, t), (-w * .35, t * 1.02), (-w / 2, t * .75)])
        n = len(ring)
        tip = rng.uniform(-.03, .03, 2)
        lift = lambda p: h + p[0] * tip[0] + p[1] * tip[1]
        pts = [c + (p[0] * .86, lift(p) + .004, p[1] * .84) for p in ring] + [c + (p[0], lift(p) - .018, p[1]) for p in ring] + [c + (p[0] * .97, 0, p[1] * .95) for p in ring]
        faces = [tuple(range(n))[::-1]] + [(j, (j + 1) % n, (j + 1) % n + n, j + n) for j in range(n)] + [(j + n, (j + 1) % n + n, (j + 1) % n + 2 * n, j + 2 * n) for j in range(n)]
        m.poly(pts, faces, paints[(k * 2 + len(name)) % 4] if k % 2 else "rock3", 42, away=c + (0, h * .4, 0))
        x += wide[k]
    if odd in ("moss", "flowers"):
        for x, r in ((.30, .085), (.41, .055), (1.12, .075)) if odd == "moss" else ((.88, .070), (.98, .045)):
            with m.put((x, H + .058, -.075), turn=(-14, 0, 0)):
                m.lathe([(r, 0), (r * .84, .017), (r * .46, .029), (0, .032)], "moss", sides=9, folds=4, deep=[.12, .12, .1, 0], phase=x * 9, flat=.8, crease=80, closed=False)
    if odd == "flowers":
        # A cushion of stonecrop hangs out of a gap.
        for k in range(11):
            a = k * 2.4
            q = .085 * np.sqrt((k + .5) / 11)
            p = np.array([.46 + np.sin(a) * q * 1.25, .300 + np.cos(a) * q * .85, -.178 - .035 * (1 - (q / .085) ** 2)])
            m.leaf((p[0], p[1] + .012, -.128), p + (np.sin(a) * .045, -.030 + np.cos(a) * .02, -.018), .034, "leaf" if k % 3 else "moss", bow=.1, up=(0, .3, -1), both=False)
            if k % 2 == 0:
                m.bloom(p + (0, .006, -.012), .042, "white" if k % 4 else "yellow", "yellow" if k % 4 else "white", petals=5, turn=(-72, 0, 0), cup=.15, both=False)
        for k in range(4):
            a = (k / 3 - .5) * 1.7
            root = np.array([1.22, -.01, -.19])
            m.leaf(root, root + (np.sin(a) * .10, .13 * np.cos(a), -.04), .030, "leaf", bow=.2)
    m.marks["long"] = [long]
    m.marks["high"] = [.52]
    return m


def fence_stone_1():
    return _stone_piece("fence_stone_1")


def fence_stone_2():
    return _stone_piece("fence_stone_2", "moss")


def fence_stone_3():
    return _stone_piece("fence_stone_3", "flowers")


def _pillar(m, r, high, rows, many, ball=False):
    m.lathe([(r * .92, -.12), (r * .86, high)], "gap", sides=10, closed=False)
    m.cobbles(lambda u, v: (np.sin(u * 2 * np.pi) * r * (1 - .06 * v), -.03 + (high + .03) * v, np.cos(u * 2 * np.pi) * r * (1 - .06 * v)), rows, many, ["rock", "rock2", "rock3", "rock"], high=.030, gap=.012, soft=.22)
    m.lathe([(r * 1.02, high - .012), (r * 1.20, high + .004), (r * 1.22, high + .040), (r * 1.05, high + .056), (r * .4, high + .072), (0, high + .075)], "rock3", sides=11, folds=5, deep=[.03, .03, .03, .03, .02, 0], crease=45, closed=False)
    if ball:
        m.bead((0, high + .135, 0), (.085, .080, .085), "rock", sides=12)
        m.lathe([(.055, high + .060), (.060, high + .075), (.045, high + .090)], "rock2", sides=10, closed=False, crease=60)


def fence_stone_post():
    m = Prop("fence_stone_post", STONE)
    _pillar(m, .175, .50, 4, 6)
    m.marks["long"] = [0]
    return m


def fence_stone_gate_post():
    m = Prop("fence_stone_gate_post", STONE)
    _pillar(m, .165, .74, 6, 6, ball=True)
    with m.put((-.05, .80, -.11), turn=(-10, 0, 0)):
        m.lathe([(.055, 0), (.046, .014), (.025, .023), (0, .026)], "moss", sides=8, folds=4, deep=[.12, .12, .1, 0], crease=80, closed=False)
    m.marks["long"] = [0]
    return m


# ---- withes woven between stakes

def _woven_piece(name, odd=None):
    m = Prop(name, WOVEN)
    long, stakes, rows = 1.32, 5, 9
    rng = m.rng
    gap = long / stakes
    highs = [.600 + rng.uniform(-.035, .045) for _ in range(stakes)]
    for k in range(stakes):
        m.log((k * gap, -.12, 0), (k * gap + rng.uniform(-.012, .012), highs[k], 0), .025 if k else .032, "stake", "stake", "end", sides=7, seg=1, rough=.05)
    y0, y1 = .050, .470
    for j in range(rows):
        y = y0 + (y1 - y0) * j / (rows - 1)
        pts, faces = [], []
        thick = .0265 * rng.uniform(.88, 1.1)
        for i in range(stakes + 1):
            x = i * gap
            z = .034 * (-1) ** (i + j)
            # (the ends match those of the next piece)
            yy = y + (rng.uniform(-.007, .007) if 0 < i < stakes else 0)
            for dy, dz in ((1, 0), (.25, -.62), (-1, 0), (.25, .62)):
                pts.append((x, yy + dy * thick, z + dz * thick))
        for i in range(stakes):
            for q in range(4):
                a, b = i * 4 + q, i * 4 + (q + 1) % 4
                faces.append((a, b, b + 4, a + 4))
        paint = ("withe", "withe2", "withe", "withe", "withe2")[(j * 2 + len(name)) % 5]
        m.poly(pts, _round_out(pts, faces), paint, 80)
    # Loose ends of withes.
    for k in range(3):
        x, y = rng.uniform(.15, long - .15), y0 + (y1 - y0) * rng.integers(2, rows) / (rows - 1)
        s = 1 if k % 2 else -1
        m.cord([(x, y, .030 * s), (x + .05, y + .012, .056 * s), (x + .11, y + .035, .070 * s)], [.010, .009, .007], "withe", sides=4, per=1)
    if odd == "jug":
        # A clay jug dries upside down on a stake.
        k = 3
        with m.put((k * gap, highs[k] - .115, 0), turn=(4, 20, -7)):
            m.lathe([(.047, 0), (.050, .010), (.038, .028), (.040, .045), (.066, .080), (.070, .108), (.052, .140), (.030, .152), (0, .154)], "clay", sides=12, crease=60)
            m.lathe([(.0685, .082), (.0720, .090), (.0722, .104), (.0700, .110)], "yellow", sides=12, crease=60, closed=False)
            m.cord([(.040, .020, 0), (.078, .034, 0), (.086, .070, 0), (.064, .100, 0)], .0085, "clay", sides=5, per=2)
    if odd == "vine":
        # A vine with blue bells climbs along it.
        path = [(.25 + .16 * t, .02 + .075 * t + .02 * np.sin(t * 2.4), -.058 - .008 * np.sin(t * 3.1)) for t in range(6)]
        m.cord(path, [.008, .007, .006, .006, .005, .003], "leaf", sides=4, per=2)
        for t in np.linspace(.3, 5, 12):
            p = np.array([.25 + .16 * t, .02 + .075 * t + .02 * np.sin(t * 2.4), -.066])
            s = 1 if int(t * 7) % 2 else -1
            m.leaf(p, p + (.03, .05 * s, -.020), .052, "leaf", bow=.10, up=(0, 0, -1))
        for t in (.9, 1.9, 2.8, 3.6, 4.6):
            p = np.array([.25 + .16 * t, .035 + .075 * t + .02 * np.sin(t * 2.4), -.082])
            m.cord([p + (0, -.015, .022), p + (0, .002, .002)], .0032, "leaf", sides=3, per=1, ends=False)
            m.lathe([(.006, .0), (.012, -.018), (.030, -.036), (0, -.030)], "blue", at=p, turn=(62, 0, 20), sides=8, folds=4, deep=[0, 0, .12, 0], crease=70, closed=False)
    m.marks["long"] = [long]
    m.marks["high"] = [.52]
    return m


def _round_out(pts, faces):
    """Turns the faces of a long rope of rings so that they look away from its middle line (rings of four)."""
    p = np.asarray(pts, float)
    out = []
    for f in faces:
        q = p[list(f)]
        ring = min(f) // 4
        mid = (p[ring * 4:ring * 4 + 4].mean(axis=0) + p[ring * 4 + 4:ring * 4 + 8].mean(axis=0)) / 2
        n = np.cross(q[1] - q[0], q[2] - q[0])
        out.append(f if n @ (q.mean(axis=0) - mid) > 0 else f[::-1])
    return out


def fence_woven_1():
    return _woven_piece("fence_woven_1")


def fence_woven_2():
    return _woven_piece("fence_woven_2", "jug")


def fence_woven_3():
    return _woven_piece("fence_woven_3", "vine")


def fence_woven_post():
    m = Prop("fence_woven_post", WOVEN)
    m.log((0, -.12, 0), (0, .62, 0), .034, "stake", "stake", "end", sides=8, seg=1, rough=.05)
    m.marks["long"] = [0]
    return m


def fence_woven_gate_post():
    m = Prop("fence_woven_gate_post", WOVEN)
    m.log((0, -.14, 0), (0, .84, 0), .062, "stake", "stake", "end", thin=.056, sides=9, seg=2, rough=.06)
    for y in (.30, .62):
        for k in range(3):
            m.hoop((0, y + k * .021, 0), .064, .0115, "withe" if k % 2 else "withe2", sides=10, round_=4)
    m.marks["long"] = [0]
    return m


MODELS = {
    "prop_fence_picket_1": fence_picket_1, "prop_fence_picket_2": fence_picket_2, "prop_fence_picket_3": fence_picket_3, "prop_fence_picket_4": fence_picket_4,
    "prop_fence_picket_post": fence_picket_post, "prop_fence_picket_gate_post": fence_picket_gate_post, "prop_fence_picket_gate": fence_picket_gate,
    "prop_fence_rail_1": fence_rail_1, "prop_fence_rail_2": fence_rail_2, "prop_fence_rail_3": fence_rail_3, "prop_fence_rail_4": fence_rail_4,
    "prop_fence_rail_post": fence_rail_post, "prop_fence_rail_gate_post": fence_rail_gate_post, "prop_fence_rail_gate": fence_rail_gate,
    "prop_fence_log_1": fence_log_1, "prop_fence_log_2": fence_log_2, "prop_fence_log_3": fence_log_3,
    "prop_fence_log_post": fence_log_post, "prop_fence_log_gate_post": fence_log_gate_post,
    "prop_fence_stone_1": fence_stone_1, "prop_fence_stone_2": fence_stone_2, "prop_fence_stone_3": fence_stone_3,
    "prop_fence_stone_post": fence_stone_post, "prop_fence_stone_gate_post": fence_stone_gate_post,
    "prop_fence_woven_1": fence_woven_1, "prop_fence_woven_2": fence_woven_2, "prop_fence_woven_3": fence_woven_3,
    "prop_fence_woven_post": fence_woven_post, "prop_fence_woven_gate_post": fence_woven_gate_post,
}
