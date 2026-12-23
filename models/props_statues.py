"""The cats of stone: the fountain in the square, and the statue of the cat who flew."""
import numpy as np

from prop_kit import (BRASS, COFFEE, DARK, LEAF, LEMON, MOSS, Prop, RED, ROCK, ROCK2, ROCK3, TURF, WHITE, WILLOW, YELLOW, curve, ellipse, heart, smooth, unit)


def stone_cat(m, at, scale, paint, turn=(0, 0, 0), eyes="line", inner=None):
    """A sitting cat, round and calm, about 0.62 m high at scale 1; it looks along -Z. Its tail lies round its feet."""
    with m.put(at, turn, scale):
        # The body is one pear: rump, belly and chest; the back a soft S.
        m.ball((0, .150, .085), (.168, .150, .165), paint)
        m.roll((0, .170, .050), (0, .335, -.020), .150, .100, paint, melt=.05)
        m.ball((0, .255, -.055), (.112, .125, .090), paint, melt=.05)
        for s in (-1, 1):
            # thigh, hind paw, front leg and its paw
            m.ball((.128 * s, .108, .045), (.072, .108, .128), paint, melt=.035)
            m.ball((.128 * s, .032, -.085), (.044, .034, .070), paint, melt=.02)
            m.roll((.068 * s, .270, -.075), (.056 * s, .050, -.142), .047, .037, paint, melt=.03)
            m.ball((.056 * s, .031, -.166), (.043, .032, .052), paint, melt=.015)
            for k in (-1, 0, 1):
                m.roll(((.056 + .015 * k) * s, .046, -.218), ((.056 + .013 * k) * s, .012, -.222), .0036, .0036, None, how="cut", melt=.004) if k else None
        # neck, head, cheeks, muzzle, chin
        m.roll((0, .330, -.020), (0, .420, -.040), .092, .092, paint, melt=.04)
        m.ball((0, .470, -.050), (.140, .113, .120), paint, melt=.03)
        for s in (-1, 1):
            m.ball((.066 * s, .440, -.085), (.078, .066, .072), paint, melt=.03)
            m.ball((.026 * s, .432, -.163), (.036, .028, .028), paint, melt=.014)
            # ears: hollow in front
            m.roll((.088 * s, .545, -.040), (.118 * s, .642, -.032), .052, .010, paint, melt=.028, flat=((0, 0, 1), .62))
            m.roll((.091 * s, .552, -.078), (.115 * s, .612, -.062), .026, .006, inner or paint, how="cut" if inner is None else "paint", melt=.008)
        m.ball((0, .404, -.150), (.028, .022, .026), paint, melt=.018)
        m.rope([(.02, .070, .235), (.150, .046, .215), (.232, .040, .075), (.205, .040, -.080), (.115, .040, -.190), (.02, .042, -.232)], [.044, .042, .040, .038, .036, .030], paint, melt=.018)


def _face(m, at, scale, ink, nose, turn=(0, 0, 0), open_=False):
    """The painted part of its face, for stone_cat() put with the same words."""
    with m.put(at, turn, scale):
        for s in (-1, 1):
            eye = [(.036 * s, .474, -.1690), (.050 * s, .488, -.1665), (.068 * s, .489, -.1600), (.084 * s, .474, -.1500)]
            m.ribbon(eye, .0125, ink, up=(.32 * s, .05, -1), lift=.0045, per=2)
            m.ribbon([(0, .428, -.1905), (.011 * s, .417, -.1905), (.027 * s, .416, -.1885), (.040 * s, .427, -.1845)], .0075, ink, up=(.1 * s, -.3, -1), lift=.003, per=2)
            for y0, y1 in ((.440, .447), (.428, .420)):
                m.ribbon([(.060 * s, y0, -.178), (.112 * s, (y0 + y1) / 2 + .002, -.156), (.142 * s, y1, -.118)], .0062, ink, up=(.75 * s, 0, -1), lift=.0055)
        m.poly([(-.017, .4555, -.1895), (.017, .4555, -.1895), (.008, .4405, -.1945), (-.008, .4405, -.1945)], [(0, 1, 2, 3)], nose, away=(0, .45, 0))


def _bowl_stones(m, r, y0, y1, rows, many, paints, high=.03, gap=.015):
    m.cobbles(lambda u, v: (np.sin(u * 2 * np.pi) * (r - .015 * v), y0 + (y1 - y0) * v, np.cos(u * 2 * np.pi) * (r - .015 * v)), rows, many, paints, high=high, gap=gap, soft=.24)


def fountain():
    """The fountain of the square, three metres wide. A cat balances a fish on its head, and the fish spouts.
    The water is made by the game (scripts/props/fountain.gd)."""
    m = Prop("fountain", {"rock": ROCK, "rock2": ROCK2, "rock3": ROCK3, "cat": ("e2dcbb", "b3ab8b"), "ink": ("7c755f", "5b5546"), "moss": MOSS, "brass": BRASS, "deep": ("3d9c8b", "2b7a6d")}, cell=.011, tris=2300)
    # ---- the basin: a step, a wall of stones, and a broad rim to sit on
    n = 28
    for i in range(n):
        a0, a1 = (i + .5 + .020) / n * 2 * np.pi, (i + .5 + .980) / n * 2 * np.pi
        y = .058 + m.rng.uniform(-.004, .004)
        r0, r1 = 1.36, 1.570 + m.rng.uniform(-.010, .010)
        ring = [(np.sin(a) * r, np.cos(a) * r) for a, r in ((a0, r0), (a0, r1), (a1, r1), (a1, r0))]
        c = np.mean(ring, axis=0)
        pts = [(c[0] + (x - c[0]) * .93, y, c[1] + (z - c[1]) * .93) for x, z in ring] + [(x, y - .012, z) for x, z in ring] + [(x, -.02, z) for x, z in ring]
        m.poly(pts, [(0, 1, 2, 3)] + [(j, (j + 1) % 4, (j + 1) % 4 + 4, j + 4) for j in (0, 1, 2)] + [(5, 6, 10, 9)], ("rock2", "rock3", "rock", "rock2", "rock")[i % 5], 40, away=(c[0], .0, c[1]))
    m.lathe([(1.56, .035), (1.36, .035)], "rock2", sides=28, closed=False)
    m.lathe([(1.385, .05), (1.375, .30)], "rock2", sides=36, closed=False)
    _bowl_stones(m, 1.392, .062, .290, 2, 34, ["rock", "rock2", "rock", "rock3"], high=.034, gap=.017)
    n = 22
    for i in range(n):
        a0, a1 = (i + .022) / n * 2 * np.pi, (i + .978) / n * 2 * np.pi
        y = .345 + m.rng.uniform(-.003, .003)
        r0, r1 = 1.170, 1.450 + m.rng.uniform(-.006, .006)
        ring = [(np.sin(a) * r, np.cos(a) * r) for a, r in ((a0, r0), (a0, r1), ((a0 + a1) / 2, r1 * 1.002), (a1, r1), (a1, r0), ((a0 + a1) / 2, r0 * 1.002))]
        c = np.mean(ring, axis=0)
        k = len(ring)
        pts = [(c[0] + (x - c[0]) * .90, y + .010, c[1] + (z - c[1]) * .90) for x, z in ring] + [(x, y - .008, z) for x, z in ring] + [(x, .275, z) for x, z in ring]
        faces = [tuple(range(k))] + [(j, (j + 1) % k, (j + 1) % k + k, j + k) for j in range(k)] + [(j + k, (j + 1) % k + k, (j + 1) % k + 2 * k, j + 2 * k) for j in range(k)]
        m.poly(pts, faces, ("rock3", "rock", "rock3", "rock3", "rock2")[i % 5], 40, away=(c[0], .30, c[1]))
    m.lathe([(1.175, .30), (1.165, .06), (0, .05)], "deep", sides=36, closed=False, inner=True)
    # ---- the foot in the middle, a second bowl, and the cat on it
    m.lathe([(.36, .04), (.37, .14), (.30, .19), (.21, .24), (.175, .34), (.175, .44), (.21, .485), (.29, .515)], "rock", sides=20, crease=45, closed=False)
    m.lathe([(.36, .12), (.385, .135), (.385, .165), (.35, .185)], "rock3", sides=20, crease=40, closed=False)
    lip, scal = .600, 12
    m.lathe([(.20, .500), (.42, .525), (.55, .575), (lip, .640), (lip + .012, .668), (lip - .015, .686), (lip - .060, .676), (.44, .632), (0, .618)], "rock3", sides=48, folds=scal, deep=[0, 0, .010, .022, .028, .028, .02, 0, 0], crease=50, closed=False)
    m.lathe([(.235, .61), (.245, .70), (.225, .735), (0, .745)], "rock", sides=18, crease=40, closed=False)
    at, size = (0, .735, .010), 1.0
    stone_cat(m, at, size, "cat")
    _face(m, at, size, "ink", "ink")
    # The fish stands on the cat's head, bent like a spring, its mouth open to the sky.
    with m.put(at):
        m.rope([(0, .580, -.045), (0, .655, -.090), (0, .765, -.085), (0, .862, -.040), (0, .925, -.020)], [.030, .064, .090, .078, .050], "cat", melt=.012, flat=((1, 0, 0), .80))
        for s in (-1, 1):
            # its tail lies over the cat's crown
            m.roll((.0, .580, -.035), (.080 * s, .600, .080), .026, .036, "cat", melt=.02, flat=((0, 1, 0), .50))
            m.roll((.062 * s, .765, -.105), (.135 * s, .715, -.085), .028, .012, "cat", melt=.012, flat=((0, 0, 1), .5))
            m.lathe([(.0215, 0), (.0195, .008), (0, .011)], "rock3", at=(.0590 * s, .862, -.066), turn=(0, 0, -78 * s), sides=11, crease=60)
            m.lathe([(.0115, .0085), (.010, .0145), (0, .016)], "ink", at=(.0590 * s, .862, -.066), turn=(0, 0, -78 * s), sides=9, crease=60)
            for r_, (y, z, w) in enumerate(((.800, -.090, .030), (.755, -.098, .034), (.710, -.100, .028))):
                m.ribbon([(.0705 * s, y + .014, z - w * .8), (.0755 * s, y - .006, z), (.0700 * s, y + .014, z + w)], .0065, "ink", up=(s, 0, 0), lift=.0045 if r_ < 2 else .000, per=2)
        m.roll((0, .745, .005), (0, .825, .070), .034, .012, "cat", melt=.015, flat=((1, 0, 0), .45))
        m.ring((0, .936, -.017), .036, .0165, "cat", melt=.008, turn=(12, 0, 0))
        m.roll((0, .955, -.014), (0, .880, -.032), .026, .012, "ink", how="cut", melt=.002)
    # ---- moss in the seams, and small green things that have found a home there
    for k, (a, r, y, w) in enumerate(((.66, 1.45, .058, .10), (.86, 1.46, .056, .075), (1.02, 1.44, .060, .05), (3.9, 1.45, .058, .095), (4.08, 1.47, .056, .06), (5.35, 1.46, .057, .085), (2.35, 1.455, .058, .07))):
        d, t = np.array([np.sin(a), 0, np.cos(a)]), np.array([np.cos(a), 0, -np.sin(a)])
        with m.put(d * r + (0, y - .006, 0), turn=(0, np.degrees(a), 0)):
            m.lathe([(w, 0), (w * .82, .020), (w * .45, .034), (0, .038)], "moss", sides=9, folds=4, deep=[.12, .12, .1, 0], phase=k, flat=.62, crease=80, closed=False)
        if k in (0, 3, 5):
            for j in range(5):
                b = (j / 4 - .5) * 2.0
                root = d * (r - .015) + t * (w * .5) + (0, y + .015, 0)
                m.leaf(root, root + t * np.sin(b) * .10 + d * .03 + (0, .055 + .06 * np.cos(b), 0), .030, "moss", bow=.18)
    m.marks["radius"] = [1.65]
    m.marks["water"] = [0, .262, 0, 1.18]
    m.marks["bowl"] = [0, .655, 0, .545]
    m.marks["lip"] = [0, .680, 0, .612]
    m.marks["spout"] = [0, .735 + .940, -.006]
    for k in range(10):
        a = (k + .5) / 10 * 2 * np.pi
        m.seat((np.sin(a) * 1.335, .357, np.cos(a) * 1.335), np.degrees(a) + 180)
    m.solid_post((0, 0, 0), 1.46, .35)
    m.solid_post((0, .3, 0), .60, .40)
    m.solid_post((0, .7, 0), .24, .9)
    return m


def statue():
    """The cat who flew: she rides on her red rocket, with goggles and a scarf in the wind."""
    m = Prop("statue", {"rock": ROCK, "rock2": ROCK2, "cat": ("e2dcbb", "b3ab8b"), "green": TURF, "ink": ("7c755f", "5b5546"), "brass": BRASS, "stone": ("eee9cd", "c1baa0"), "red": RED}, cell=.0115, tris=2100)
    # ---- the plinth, with a star of brass on its front
    m.lathe([(.50, 0), (.50, .055), (.485, .070), (.435, .070), (.425, .115), (.405, .130), (.34, .135)], "rock2", sides=8, spin=22.5, crease=30, closed=False)
    m.lathe([(.352, .12), (.345, .42), (.372, .445), (.410, .460), (.410, .505), (.392, .520), (0, .525)], "rock", sides=8, spin=22.5, crease=30, closed=False)
    star = [(np.sin(k * np.pi / 5) * (.082 if k % 2 == 0 else .038), .270 + np.cos(k * np.pi / 5) * (.082 if k % 2 == 0 else .038)) for k in range(10)]
    m.cut(star, .022, "brass", at=(0, 0, -.3345), turn=(0, 180, 0), edge=.005, back=False)
    # ---- the smoke it leaves behind it
    for x, y, z, r in ((-.225, .625, .010, .118), (-.105, .580, .115, .105), (-.110, .575, -.120, .098), (.045, .560, .030, .092), (-.300, .555, .110, .072), (-.310, .550, -.105, .066),
                       (.120, .545, -.080, .062), (.130, .545, .110, .055)):
        m.ball((x, y, z), (r, r * .86, r), "stone", melt=.022)
    m.slab((0, .465, 0), (1.2, .1, 1.2), None, how="cut", melt=0, soft=.001)
    # ---- the rocket: up to the right, so that all of it is seen from the front
    rise = 42.0
    a = np.array([-.205, .700, 0])
    with m.put(a, turn=(0, 0, rise - 90)):
        m.lathe([(0, -.050), (.062, -.050), (.074, -.024), (.066, .0)], "brass", sides=18, crease=40, closed=False)
        m.lathe([(.066, -.002), (.098, .070), (.118, .180), (.122, .300), (.112, .420), (.088, .520), (.052, .605), (.018, .655), (0, .662)], "red", sides=20, crease=50, closed=False)
        m.lathe([(.1040, .478), (.1085, .485), (.1045, .511), (.0945, .517)], "brass", sides=20, crease=40, closed=False)
        m.lathe([(.090, .055), (.099, .058), (.106, .082), (.100, .090)], "brass", sides=20, crease=40, closed=False)
        for k in range(4):
            with m.put(turn=(0, 90 * k + 45, 0)):
                m.cut(smooth([(.080, .040), (.108, .175), (.200, .080), (.238, -.055), (.208, -.085), (.150, -.020)], 2), .028, "green", edge=.007)
        for s in (-1, 1):
            # a round window on each side, and three studs
            m.lathe([(.047, -.006), (.047, .010), (.037, .016), (.033, .008), (0, .010)], paint=lambda q, i: ("brass", "brass", "brass", "stone")[q], at=(-.006, .400, .1085 * s), turn=(90 * s, 0, 0), sides=16, crease=35, closed=False)
    # ---- the cat sits astride: in here x is the way the rocket flies and y stands up from it
    way = np.array([np.cos(np.radians(rise)), np.sin(np.radians(rise)), 0])
    over = np.array([-way[1], way[0], 0])
    seat = a + way * .285 + over * .105
    with m.put(seat, turn=(0, 0, rise), scale=.93):
        m.ball((-.035, .105, 0), (.130, .122, .128), "cat")
        m.roll((-.020, .130, 0), (.095, .315, 0), .112, .084, "cat", melt=.05)
        m.ball((.085, .235, 0), (.088, .095, .090), "cat", melt=.04)
        for s in (-1, 1):
            # thighs grip the rocket, the hind paws hang down beside it
            m.ball((.015, .062, .118 * s), (.112, .080, .056), "cat", melt=.03)
            m.roll((.055, .030, .138 * s), (-.045, -.070, .150 * s), .040, .033, "cat", melt=.022)
            m.ball((-.022, -.096, .152 * s), (.054, .031, .035), "cat", melt=.014)
            # front legs reach for the nose of the rocket
            m.roll((.100, .262, .066 * s), (.205, .050, .074 * s), .040, .032, "cat", melt=.03)
            m.ball((.226, .018, .070 * s), (.046, .032, .034), "cat", melt=.014)
        m.roll((.085, .315, 0), (.120, .400, 0), .076, .080, "cat", melt=.04)
        # her tail streams behind her
        m.rope([(-.135, .080, 0), (-.235, .085, .020), (-.325, .150, .035), (-.345, .255, .030), (-.285, .325, .015)], [.042, .040, .038, .035, .020], "cat", melt=.02)
    neck = seat + (way * .108 + over * .372) * .93
    head = neck + np.array([.012, .078, -.006])
    turn = (4, -34, -6)
    with m.put(head, turn=turn, scale=.98):
        m.ball((0, 0, 0), (.140, .114, .120), "cat", melt=.03)
        for s in (-1, 1):
            m.ball((.066 * s, -.030, -.035), (.078, .066, .072), "cat", melt=.03)
            m.ball((.026 * s, -.038, -.113), (.036, .028, .028), "cat", melt=.014)
            m.roll((.090 * s, .078, .010), (.124 * s, .176, .020), .052, .010, "cat", melt=.028, flat=((0, 0, 1), .62))
            m.roll((.092 * s, .084, -.028), (.119 * s, .144, -.012), .025, .006, None, how="cut", melt=.008)
        m.ball((0, -.066, -.100), (.028, .022, .026), "cat", melt=.018)
        _face(m, (0, -.470, .050), 1.0, "ink", "ink")
        # goggles pushed up on her forehead, with their band round the head
        for s in (-1, 1):
            m.lathe([(.041, -.012), (.044, .004), (.037, .014), (.032, .008), (0, .010)], paint=lambda q, i: ("brass", "brass", "brass", "ink")[q], at=(.044 * s, .077, -.080), turn=(-58, 0, -14 * s), sides=14, crease=35, closed=False)
        band = [(np.sin(t) * .1215, .062 + .010 * np.cos(t), -np.cos(t) * .106) for t in np.linspace(.60, 2 * np.pi - .60, 15)]
        m.cord(band, .0105, "ink", sides=5, per=1)
    # ---- the scarf: a roll round her neck, and an end that flies
    m.ring(neck + np.array([0, .004, 0]), .078, .027, "red", melt=.004, turn=(0, 0, -8))

    def flying(u, v):
        t = v * .44
        w = .075 + .055 * v
        return neck + np.array([-.055 - t, .020 + .062 * v + .030 * np.sin(v * 7.5) + (u - .5) * w * .72, .062 + (u - .5) * w * .70 + .030 * np.sin(v * 6 + 1)])
    m.sheet(flying, 2, 8, "red", thick=.012, crease=70)
    m.marks["radius"] = [.55]
    m.solid_post((0, 0, 0), .42, .52)
    m.solid_post((0, .5, 0), .26, .9)
    return m


def paper_boat():
    """A boat folded of a page of an old letter, with a red pennant. It floats at y = 0."""
    m = Prop("paper_boat", {"paper": WHITE, "fold": ("efe3bd", "cdbd92"), "ink": ("8fa9bd", "6f8aa3"), "red": RED, "wood": DARK})
    L, B, H = .112, .048, .056
    bow, stern = np.array([0, H, -L]), np.array([0, H, L])
    keel0, keel1 = np.array([0, -.014, -L * .62]), np.array([0, -.014, L * .62])
    for s in (-1, 1):
        rim = np.array([B * s, H * .52, 0])
        low = np.array([B * .72 * s, .000, 0])
        pts = [bow, rim, stern, keel1, low, keel0]
        m.poly(pts, [(0, 1, 4, 5), (1, 2, 3, 4)], "paper", 12, away=(0, .03, 0))
        # the turned-up brim, folded over
        out = np.array([.007 * s, 0, 0])
        m.thin([bow + out * .3, rim + out + (0, .004, 0), stern + out * .3, rim + out * 1.2 + (0, -.021, 0)], [(0, 1, 3), (1, 2, 3)], "fold", (s, 0, 0), crease=12)
        # the inside, and the sail-like peak in the middle
        m.poly([bow, rim, stern, (0, .012, 0)], [(0, 1, 3), (1, 2, 3)], "fold", 12, away=(0, -9, 0))
        peak = np.array([0, .118, 0])
        m.poly([(.014 * s, .018, -.060), (.014 * s, .018, .060), peak], [(0, 1, 2)], "paper", 12, away=(0, .05, 0))
        m.poly([(-.014, .018, .060 * s), (.014, .018, .060 * s), peak], [(0, 1, 2)], "fold", 12, away=(0, .05, 0))
        for k in range(3):
            y = .036 + k * .017
            w = .040 * (1 - (y - .018) / .10) - .006
            x = .014 * (1 - (y - .018) / .10) * s
            m.ribbon([(x, y, -w), (x, y, w * (.9 if k % 2 else .55))], .0042, "ink", up=(s, .1, 0), pointed=False, lift=.0014)
    m.cord([(0, .110, 0), (0, .172, 0)], .0022, "wood", sides=4, per=1)
    for s in (-1, 1):
        m.poly([(.0006 * s, .170, 0), (.0006 * s, .138, 0), (.0006 * s, .153, .046)], [(0, 1, 2)], "red", away=(-s, .15, 0))
    m.marks["radius"] = [.12]
    return m


MODELS = {
    "prop_paper_boat": paper_boat,
    "prop_fountain": fountain,
    "prop_statue": statue,
}
