"""The camp under the pines: a tent one can lie in, with stars painted on its roof inside, a totem pole of three carved cats,
the camp kitchen, the ring of the fire and its flames, a stick with a sausage or a marshmallow, a comic, and a cat's guitar.
(scripts/lake/camp.gd puts them there.)"""
import numpy as np

from cats import Tool, oval
from prop_kit import BRASS, COFFEE, DARK, DENIM, GINGER, HONEY, IRON, LEAF, LEMON, PALE, PINK, PLUM, Prop, RED, ROCK, ROCK2, ROPE, TURF, WHITE, WOOD, WOOD2, WOOD3, YELLOW, curve, ellipse, smooth

NIGHT = ("40558a", "2f3f6b")
NIGHT2 = ("4b6299", "374a7a")


def star(size, at=(0, 0), turn=0.0):
    return [(at[0] + size * (1 if k % 2 == 0 else .46) * np.sin(turn + k * np.pi / 5), at[1] + size * (1 if k % 2 == 0 else .46) * np.cos(turn + k * np.pi / 5)) for k in range(10)]


TOP, HALF, LONG = 1.62, 1.22, 2.5


def tent():
    """A ridge tent, its open end toward -Z. Yellow outside; inside night blue with painted stars, a moon and a cat of stars.
    On the floor a mat, a pillow and a blanket; she lies there on her back with her head at the far end."""
    m = Prop("lake_tent", {"out": ("e9b949", "bd8a35"), "out2": ("f2d27c", "c79f4c"), "in": NIGHT, "in2": NIGHT2, "star": ("fff0a8", "ffd667"), "red": RED, "wood": WOOD2, "white": WHITE})
    z0, z1 = -LONG / 2, LONG / 2

    def side(s):
        def fn(u, v):
            z = z0 + (z1 - z0) * u
            sag = .055 * np.sin(np.pi * u) * (1 - v) + .05 * np.sin(np.pi * v)
            x = s * (HALF * v)
            y = TOP * (1 - v) - sag * (1 - .6 * v)
            y += .05 * abs(2 * u - 1) ** 2 * (1 - v)
            return (x, max(y, .01), z)
        return fn
    for s in (-1, 1):
        f = side(s)
        g = f if s > 0 else (lambda u, v, f=f: f(1 - u, v))
        # stripes outside along the slope, and one broad band at the foot
        m.sheet(g, 10, 7, lambda i, j: "red" if j == 6 else ("out" if i % 2 else "out2"), thick=.012, under=lambda i, j: "in")
        # stars on the inside
        rng = np.random.default_rng(3 if s < 0 else 8)
        e = np.array(side(s)(.5, 1.0)) - side(s)(.5, 0.0)
        down = e / np.linalg.norm(e)
        along = np.array([0, 0, 1.0])
        n = np.cross(along, down)
        if n[1] > 0:
            n = -n

        def on(u, v, d, f=side(s), n=n, along=along, down=down):
            return np.array(f(u, v)) + n * .020 + along * d[0] + down * d[1]
        spots = [(.12, .22, .075), (.30, .12, .05), (.48, .26, .065), (.66, .15, .085), (.84, .24, .055), (.22, .42, .05), (.40, .48, .085), (.60, .42, .055), (.78, .47, .07), (.12, .62, .06), (.52, .66, .05), (.90, .60, .055)]
        for u, v, size in spots:
            u += rng.uniform(-.03, .03)
            turn = rng.uniform(0, 1.2)
            q = [on(u, v, p) for p in star(size, turn=turn)]
            c = on(u, v, (0, 0))
            m.poly(q + [c], [(i, (i + 1) % 10, 10) for i in range(10)], "star", crease=80, away=tuple(c - n))
        # a cat drawn of stars on one side, a moon on the other
        if s < 0:
            cat = [(-.22, .10), (-.17, -.02), (-.20, -.17), (-.09, -.08), (.05, -.08), (.16, -.17), (.13, -.02), (.18, .10), (-.02, .19)]
            for k in range(len(cat)):
                a, b = np.array(cat[k]), np.array(cat[(k + 1) % len(cat)])
                m.ribbon([on(.46, .84, a), on(.46, .84, b)], .008, "star", up=tuple(n), pointed=False, lift=.002)
                q = [on(.46, .84, a + np.array(p)) for p in star(.030)]
                c = on(.46, .84, a)
                m.poly(q + [c], [(i, (i + 1) % 10, 10) for i in range(10)], "star", crease=80, away=tuple(c - n))
        else:
            moon = [(.15 * np.cos(a), .15 * np.sin(a)) for a in np.linspace(-1.9, 1.9, 13)]
            inner = [(-.045 + .115 * np.cos(a) * .9, .125 * np.sin(a)) for a in np.linspace(1.75, -1.75, 11)]
            q = [on(.44, .80, p) for p in moon] + [on(.44, .80, p) for p in inner]
            faces = [(i, i + 1, 23 - i) for i in range(12)] + [(i, 23 - i, min(24 - i, 23)) for i in range(1, 12)]
            c = on(.44, .80, (0, 0))
            m.poly(q, faces, "star", crease=80, away=tuple(c - n))
        # the open flap, rolled back and tied
        m.cord([(s * .18, TOP - .30, z0 - .01), (s * .60, .92, z0 - .05), (s * 1.02, .32, z0 - .05), (s * 1.16, .06, z0 - .03)], [.05, .10, .12, .07], "out2", sides=7, per=3)
        for k in (.42, .72):
            p = np.array([s * (.18 + .98 * k), (TOP - .30) * (1 - k) + .06 * k, z0 - .05])
            m.hoop(tuple(p), .13, .018, "red", turn=(0, 0, 38 * s + 90), sides=9, round_=4)
        # ropes and pegs
        for z, out in ((z0, -.35), (z1, .35)):
            m.cord([(s * HALF * .55, TOP * .45, z), (s * (HALF + .42), .02, z + out * .5)], .010, "white", sides=4, per=1)
            m.beam([(s * (HALF + .40), .10, z + out * .5), (s * (HALF + .46), -.08, z + out * .5)], .035, .025, "wood", edge=.004)
    # the back wall
    m.sheet(lambda u, v: ((2 * u - 1) * HALF * v, TOP * (1 - v) + .0, z1 - .02 + .03 * np.sin(np.pi * u) * v), 6, 6, "out2", thick=.012, under=lambda i, j: "in")
    # poles, a ridge that shows at both ends, a pennant
    for z in (z0 - .02, z1 + .02):
        m.beam([(0, 0, z), (0, TOP + .16, z)], .045, .045, "wood", edge=.008)
    m.dome((0, TOP + .15, z0 - .02), .075, .07, "red", sides=8, rows=2)
    m.poly([(0, TOP + .15, z1 + .02), (0, TOP + .02, z1 + .02), (.0, TOP + .085, z1 + .32)], [(0, 1, 2)], "red", crease=80, away=(-9, TOP, z1))
    m.poly([(0.004, TOP + .15, z1 + .02), (0.004, TOP + .02, z1 + .02), (.004, TOP + .085, z1 + .32)], [(0, 1, 2)], "red", crease=80, away=(9, TOP, z1))
    # inside: a floor, a mat, a pillow, a blanket at the foot
    m.beam([(0, .006, z0 + .02), (0, .006, z1 - .03)], 2 * HALF - .12, .012, "in2", across=(1, 0, 0), edge=0, plain=True)
    with m.put((.10, .012, .10)):
        m.cushion((.66, 1.75), .075, "red", many=4)
    with m.put((.10, .075, .78)):
        m.cushion((.44, .28), .10, "white", many=3)
    m.marks["lie"] = [.10, .085, .10]
    m.marks["lamp"] = [0, TOP - .10, -.45]
    m.marks["radius"] = [1.45]
    return m


def totem():
    """A pole of three carved and painted cats, one on the head of the other; the uppermost has wings. It looks toward -Z."""
    m = Prop("lake_totem", {"wood": HONEY, "red": RED, "blue": ("4f8f97", "356770"), "yellow": YELLOW, "white": WHITE, "dark": DARK, "leaf": LEAF, "pink": PINK})
    r = .235

    def head(y, body, face, ear, mood):
        h = .66
        m.lathe([(r * .93, y), (r * 1.06, y + .05, body), (r * 1.10, y + h * .45), (r * 1.04, y + h * .85), (r * .90, y + h), (0, y + h)], body, sides=14, crease=46, closed=False)
        z = -r * 1.10
        # the face: a pale muzzle, eyes with rings, a nose, whiskers
        for s in (-1, 1):
            with m.put((s * .098, y + h * .60, z + .022), turn=(0, -s * 22, 0)):
                m.cut(ellipse(.082, .092, 12), .040, face, edge=.008)
                m.cut(ellipse(.058, .068, 11), .030, "white", at=(0, 0, -.022), edge=.004)
                m.cut(ellipse(.030, .050 if mood != "sleep" else .010, 9), .020, "dark", at=(-.008 * s, -.004, -.036), edge=.002)
            with m.put((s * .066, y + h * .26, z - .006), turn=(0, -s * 14, 0)):
                m.dome((0, 0, .02), .15, .062, face, sides=10, rows=2, turn=(-90, 0, 0))
            for k in (-1, 0, 1):
                m.beam([(s * .130, y + h * (.26 + .035 * k), z + .010), (s * .300, y + h * (.26 + .085 * k), z + .075)], .016, .014, "white", edge=0, plain=True)
            # ears, set on its upper corners
            q = [(s * .235, y + h * .86, .02), (s * .075, y + h * 1.02, -.10), (s * .255, y + h * 1.36, -.055)]
            back = [(p[0], p[1], p[2] + .075) for p in q]
            o = (s * .18, y + h * .95, .0)
            faces = [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]
            m.poly(q + back, faces, [ear, body, body, body, body], crease=30, away=None if s > 0 else None, closed=True)
        m.dome((0, y + h * .345, z - .035), .075, .045, "pink", sides=7, rows=2, turn=(-90, 0, 0))
        if mood == "laugh":
            m.cut([(-.075, .03), (.075, .03), (.045, -.035), (0, -.05), (-.045, -.035)], .03, "dark", at=(0, y + h * .10, z - .012), edge=.004)
            m.cut([(-.035, -.012), (.035, -.012), (.0, -.045)], .008, "red", at=(0, y + h * .10, z - .030), edge=0)
        # carved bands under the head
        m.lathe([(r * 1.00, y - .028), (r * 1.13, y - .015), (r * 1.13, y + .030), (r * 1.00, y + .045)], ear, sides=14, crease=60, closed=False)
    m.log((0, -.10, 0), (0, .20, 0), .56, "wood", "wood", "wood", sides=11, seg=2)
    head(.22, "blue", "yellow", "red", "awake")
    head(.94, "red", "white", "yellow", "sleep")
    head(1.66, "yellow", "white", "blue", "laugh")
    # wings on the uppermost
    for s in (-1, 1):
        wing = [(.0, -.06), (.20, -.10), (.44, -.02), (.62, .14), (.56, .20), (.60, .30), (.46, .30), (.46, .40), (.30, .34), (.10, .22), (.0, .12)]
        with m.put((s * .215, 1.90, .03), turn=(0, 0 if s > 0 else 180, 0)):
            m.cut(wing, .055, "blue", edge=.012)
            for t in (.0, .11, .22):
                m.beam([(.14, .02 + t * .55, -.034 * 1), (.40 + t * .35, .08 + t * .95, -.034)], .040, .012, "white", across=(0, 1, 0), edge=0, plain=True)
                m.beam([(.14, .02 + t * .55, .034 * 1), (.40 + t * .35, .08 + t * .95, .034)], .040, .012, "white", across=(0, 1, 0), edge=0, plain=True)
    # a foot of stones and a little grass
    for i in range(9):
        a = i / 9 * 2 * np.pi
        m.pebble((np.sin(a) * .36, .03, np.cos(a) * .36), (.20, .14, .17), "white" if i % 4 == 0 else "wood")
    m.solid_post((0, 0, 0), .56, 2.5)
    m.marks["radius"] = [.45]
    return m


def kitchen():
    """The camp's kitchen: a table of split logs under a striped sail on crooked poles; pans, a ladle and mugs on a rail; the cook stands behind it."""
    m = Prop("lake_kitchen", {"wood": WOOD2, "wood2": HONEY, "red": RED, "white": WHITE, "iron": IRON, "blue": ("4f8f97", "356770"), "copper": ("d58a5b", "a35c3b"), "leaf": LEAF})
    for x, z, h in ((-.95, -.52, 1.95), (.95, -.52, 1.90), (-.95, .62, 1.55), (.95, .62, 1.60)):
        m.beam([(x, -.05, z), (x * 1.02, h * .5, z + .02), (x * .99, h, z)], [.075, .066, .055], .06, "wood", edge=.012)

    def sail(u, v):
        x = (2 * u - 1) * 1.14
        z = -.80 + 1.68 * v
        y = 1.95 - .36 * v - .10 * np.sin(np.pi * v) - .07 * np.sin(np.pi * u) + .05 * (2 * u - 1) ** 2
        return (x, y, z)
    m.sheet(lambda u, v: sail(1 - u, v), 10, 5, lambda i, j: "red" if i % 2 else "white", thick=.012)
    m.scallops((-1.14, 1.98, -.80), (1.14, 1.98, -.80), (0, -.14, 0), 10, ["red", "white"], out=(0, 0, -1))
    # the table
    for k in range(4):
        z = -.42 + .135 * k
        m.beam([(-.86, .52, z), (.86, .52, z)], .125, .055, "wood2", across=(0, 0, 1), edge=.012)
    for s in (-1, 1):
        for z in (-.40, .0):
            m.beam([(s * .74, 0, z - .06 * (1 if z < -.2 else -1)), (s * .70, .50, z)], .065, .055, "wood", edge=.010)
        m.beam([(s * .72, .20, -.42), (s * .72, .20, .02)], .05, .04, "wood", edge=.008)
    # a rail with pans, a ladle and mugs over it, at the back
    m.beam([(-.95, 1.30, .60), (.95, 1.33, .60)], .045, .045, "wood", edge=.010)
    for x, big, paint in ((-.62, .15, "iron"), (-.24, .12, "copper"), (.12, .10, "iron")):
        with m.put((x, 1.27, .555), turn=(4, 0, 4 * x)):
            m.beam([(0, .02, 0), (0, -.20, 0)], .028, .014, paint, across=(1, 0, 0), edge=.003)
            m.lathe([(0, .0), (big * .94, .004), (big, .045), (big * .90, .040), (big * .86, .014), (0, .012)], paint, at=(0, -.20 - big, .0), turn=(-90, 0, 0), sides=14, crease=40, closed=False)
    for x, paint in ((.42, "red"), (.60, "blue"), (.78, "white")):
        m.lathe([(0, 0), (.044, .003), (.048, .085), (.041, .085), (.038, .012)], paint, at=(x, 1.16, .56), turn=(0, 0, 9), sides=10, closed=False)
        m.cord([(x + .046, 1.215, .56), (x + .085, 1.235, .56), (x + .030, 1.30, .565)], .012, paint, sides=5, per=2)
    # on the table: a cutting board with carrots, a pot, a jug
    m.board((-.48, .556, -.24), (.36, .018, .24), "wood", edge=.006)
    for i, (x, z) in enumerate(((-.56, -.27), (-.47, -.20), (-.40, -.28))):
        with m.put((x, .585, z), turn=(90, 20 + 40 * i, 0)):
            m.lathe([(0, -.075), (.022, .05), (.012, .062), (0, .064)], "copper", sides=7, closed=False)
            m.leaf((0, .06, 0), (.01, .13, .01), .03, "leaf")
    m.lathe([(0, 0), (.115, .004), (.128, .12), (.135, .125), (.120, .12), (.112, .02), (0, .018)], "blue", at=(.02, .548, -.20), sides=14, closed=False)
    m.lathe([(.130, .125), (.120, .145), (.03, .160), (.0, .162)], "blue", at=(.02, .548, -.20), sides=14, closed=False)
    m.bead((.02, .725, -.20), (.020, .018, .020), "red", sides=7)
    m.lathe([(0, 0), (.062, .004), (.070, .06), (.045, .15), (.052, .175), (.044, .17), (.0, .165)], "white", at=(.50, .548, -.26), sides=12, closed=False)
    m.cord([(.548, .69, -.26), (.60, .67, -.26), (.565, .60, -.26)], .014, "white", sides=5, per=2)
    m.solid_box((0, .28, -.21), (1.76, .56, .56))
    for x, z in ((-.95, -.52), (.95, -.52), (-.95, .62), (.95, .62)):
        m.solid_post((x, 0, z), .10, 1.6)
    m.marks["cook"] = [0, 0, .42]
    m.marks["radius"] = [1.25]
    return m


def fire():
    """The ring of stones and the logs of the campfire, embers between them. The flames are lake_flame, some of them."""
    m = Prop("lake_fire", {"stone": ROCK, "stone2": ROCK2, "log": WOOD, "end": ("e2bf8b", "b58d5b"), "coal": ("4a3a38", "332726"), "ember": ("ff9a45", "e5602f")})
    rng = np.random.default_rng(12)
    m.lathe([(.46, .0), (.40, .035), (.20, .055), (0, .06)], "coal", sides=14, closed=False)
    n = 12
    for i in range(n):
        a = (i + rng.uniform(-.12, .12)) / n * 2 * np.pi
        m.pebble((np.sin(a) * .55, .05, np.cos(a) * .55), (rng.uniform(.23, .30), rng.uniform(.16, .23), rng.uniform(.20, .25)), "stone" if i % 3 else "stone2", sides=9)
    for i in range(5):
        a = i / 5 * 2 * np.pi + .3
        d = np.array([np.sin(a), 0, np.cos(a)])
        m.log(tuple(d * .40 + (0, .07, 0)), tuple(d * .05 + (0, .34, 0)), .105, "log", "coal", "end", sides=8, seg=2)
    for i in range(9):
        a = i * 2.4
        m.pebble((np.sin(a) * .12 * (i % 3 + .6), .07, np.cos(a) * .12 * (i % 3 + .6)), (.09, .06, .08), "ember" if i % 3 else "coal", sides=7)
    m.solid_post((0, 0, 0), 1.24, .50)
    m.marks["radius"] = [.75]
    return m


def flame():
    """One tongue of fire, 1 metre high and .42 wide, bent a little like an S; zero is its foot."""
    m = Prop("lake_flame", {"fire": ("f08a3c", "f08a3c")})
    n, rows = 9, [(0, .10), (.06, .165), (.16, .205), (.30, .190), (.46, .135), (.64, .080), (.82, .035), (1.0, .0)]
    points, faces = [], []
    for y, r in rows:
        cx, cz = .055 * np.sin(y * 5.4), .040 * np.sin(y * 4.2 + 1) - .03
        for i in range(n):
            a = i / n * 2 * np.pi
            q = r * (1 + .10 * np.sin(3 * a + y * 4))
            points.append((cx + np.sin(a) * q, y, cz + np.cos(a) * q))
    for j in range(len(rows) - 1):
        for i in range(n):
            faces.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    m.poly(points, faces, "fire", crease=80, away=(0, .3, 0))
    return m


def stick():
    """A long stick to roast on: zero is the hand, its tip 1.15 ahead (-Z) and .05 up. The mark "tip"."""
    m = Prop("lake_stick", {"wood": WOOD, "pale": PALE})
    m.beam([(0, -.01, .12), (.006, .0, -.2), (-.006, .02, -.62), (0, .05, -1.02)], [.022, .020, .017, .013], .016, "wood", across=(1, 0, 0), edge=.004)
    m.beam([(0, .05, -1.02), (0, .06, -1.20)], [.012, .004], .010, "pale", across=(1, 0, 0), edge=0, plain=True)
    m.beam([(.002, .012, -.45), (.05, .05, -.50)], [.010, .005], .008, "wood", across=(0, 1, 0), edge=0, plain=True)
    m.marks["tip"] = [0, .052, -1.10]
    return m


def sausage():
    """A sausage on the stick: it lies along Z, zero is its middle. Its two paints are changed as it roasts (roast.gd)."""
    m = Prop("lake_sausage", {"skin": ("d98872", "b0604f"), "cut": ("eab09a", "c98572")})
    line = [(0, -.014, -.115), (0, -.004, -.09), (0, .006, 0), (0, -.004, .09), (0, -.014, .115)]
    m.cord(line, [.020, .052, .058, .052, .020], "skin", sides=9, per=2)
    for z in (-.055, -.005, .045):
        m.ribbon([(-.022, .029, z - .012), (0, .035, z), (.022, .029, z + .012)], .011, "cut", up=(0, 1, 0), lift=.002)
    return m


def marshmallow():
    m = Prop("lake_marshmallow", {"skin": ("fff6ec", "e9d3cf"), "cut": ("ffffff", "f0dedb")})
    with m.put((0, 0, .045), turn=(-90, 0, 0)):
        m.lathe([(0, -.002), (.030, .0), (.042, .012), (.045, .045), (.042, .078), (.030, .090), (0, .092)], "skin", sides=12, crease=60, closed=False)
    m.ribbon([(-.020, .042, -.02), (.0, .046, .0), (.020, .042, .018)], .010, "cut", up=(0, 1, 0), lift=.002)
    return m


def comic():
    """A comic that lies open on its face, a cat in a rocket on its cover."""
    m = Prop("lake_comic", {"cover": RED, "page": WHITE, "yellow": YELLOW, "blue": ("4f8f97", "356770"), "dark": DARK})
    for s in (-1, 1):
        m.beam([(0, .050, 0), (s * .07, .044, 0), (s * .145, .006, 0)], .22, .006, "cover", across=(0, 0, 1), edge=0)
        m.beam([(0, .042, 0), (s * .07, .036, 0), (s * .138, .002, 0)], .205, .006, "page", across=(0, 0, 1), edge=0, plain=True)
    up = (.45, .9, 0)
    m.spot((.085, .044, 0), .10, .13, "blue", up=up, along=(0, 0, 1), sides=11, lift=.004)
    m.spot((.085, .044, .0), .055, .075, "yellow", up=up, along=(0, 0, 1), sides=9, lift=.007)
    m.spot((-.085, .044, .0), .09, .14, "yellow", up=(-.45, .9, 0), along=(0, 0, 1), sides=4, lift=.004)
    return m


def guitar():
    """The guitar of a cat: its body in front of the belly, the neck to +X; the paws are told where by scripts/lake/guitar_work.gd. And three notes."""
    m = Tool("guitar", {"wood": ("d9964f", "a86a34"), "side": ("8a4f31", "613626"), "neck": ("6b432d", "4c2e20"), "string": WHITE, "red": RED, "note": COFFEE}, tris=700)
    with m.part("guitar", (0, .12, 0)):
        shape = smooth([(-.105, 0), (-.085, .062), (-.025, .058), (.012, .040), (.050, .048), (.082, .030), (.090, 0), (.082, -.030), (.050, -.048), (.012, -.040), (-.025, -.058), (-.085, -.062)], 3)
        m.cut(shape, .046, "side", edge=.006)
        m.cut([(x * .95, y * .93) for x, y in shape], .006, "wood", at=(0, 0, -.025), edge=0)
        m.cut(ellipse(.021, .021, 12), .003, "neck", at=(.022, 0, -.029), edge=0)
        m.cut(ellipse(.026, .026, 12), .002, "red", at=(.022, 0, -.0282), edge=0)
        m.board((-.045, 0, -.031), (.010, .046, .007), "neck", edge=.002, plain=True)
        m.board((.150, 0, -.024), (.165, .021, .012), "neck", edge=.003)
        m.cut([(0, -.013), (.045, -.019), (.052, 0), (.045, .019), (0, .013)], .012, "side", at=(.232, 0, -.020), edge=.003)
        for s in (-1, 1):
            for k in (0, 1):
                m.bead((.245 + .018 * k, s * .024, -.020), (.005, .006, .005), "string", sides=5)
        for k in (-1.5, -.5, .5, 1.5):
            m.beam([(-.045, k * .0055, -.0355), (.235, k * .0042, -.0315)], .0016, .0012, "string", edge=0, plain=True)
        # a red strap that hangs behind
        m.beam([(-.100, .0, .015), (-.06, -.075, .035), (.02, -.075, .040), (.080, -.02, .020)], .014, .003, "red", across=(0, 0, 1), per=3, plain=True)
    for i in range(3):
        with m.part("note%d" % (i + 1), (.2 + .06 * i, .30, 0)):
            m.spot((0, 0, 0), .020, .015, "note", up=(0, 0, -1), sides=8, lift=0)
            m.spot((0, 0, 0.001), .020, .015, "note", up=(0, 0, 1), sides=8, lift=0)
            m.board((.0085, .022, 0), (.0035, .044, .0025), "note", edge=0, plain=True)
            if i != 1:
                m.board((.016, .040, 0), (.016, .007, .0025), "note", turn=(0, 0, -24), edge=0, plain=True)
    return m


MODELS = {
    "prop_lake_tent": tent,
    "prop_lake_totem": totem,
    "prop_lake_kitchen": kitchen,
    "prop_lake_fire": fire,
    "prop_lake_flame": flame,
    "prop_lake_stick": stick,
    "prop_lake_sausage": sausage,
    "prop_lake_marshmallow": marshmallow,
    "prop_lake_comic": comic,
    "cat_guitar": guitar,
}
