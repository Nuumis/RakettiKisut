"""The lake of the home planet: the diving tower and its board, the judges' raft and their cards, the lifeguard's
chair, the changing hut, the ice box, the lighthouse on the islet, the cave, gulls. (scripts/lake_side.gd puts them there:
Props.make("lake_tower") and so on.)"""
import numpy as np

from prop_kit import (BRASS, COFFEE, DARK, DENIM, GINGER, HONEY, IRON, LEAF, LEMON, MOSS, PALE, PINK, Prop, RED, ROCK, ROCK2, ROCK3, ROPE, SAND, STRAW,
                      TURF, WHITE, WILLOW, WOOD, WOOD2, WOOD3, YELLOW, curve, ellipse, heart, smooth, unit)

DECK = ("c39a6c", "946d49")
DECK2 = ("b2885d", "866040")
GREY = ("8f979a", "666c74")


def pole(m, a, b, wide, paints, thin=None, sides=8, cap=None):
    """A round pole from a to b in bands: `paints` = [(where it begins, 0 to 1, paint), ...]."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    thin = wide if thin is None else thin
    stops = [p[0] for p in paints] + [1.0]
    way = b - a
    long = float(np.linalg.norm(way))
    d = way / long
    turn = (np.degrees(np.arccos(np.clip(d[1], -1, 1))), np.degrees(np.arctan2(d[0], d[2])), 0)
    profile = []
    for k, (s, name) in enumerate(paints):
        profile.append((wide + (thin - wide) * s, s * long, name))
    profile.append((thin, long))
    with m.put(a, turn=turn):
        m.lathe(profile, paints[0][1], sides=sides, crease=50, closed=False)
        if cap:
            m.lathe([(thin * .7, long - .004), (thin * 1.45, long + .025), (thin * 1.5, long + .06), (thin * .9, long + .105), (0, long + .12)], cap, sides=sides, crease=60, closed=False)


def fish_shape(s=1.0):
    return smooth([(-.5 * s, 0), (-.30 * s, .17 * s), (0, .20 * s), (.24 * s, .07 * s), (.46 * s, .20 * s), (.40 * s, 0), (.46 * s, -.20 * s), (.24 * s, -.07 * s), (0, -.20 * s), (-.30 * s, -.17 * s)], 2)


H = 2.35          # the platform of the tower over the planks of the jetty
FAR = 3.25        # where the stairs end and the platform begins
BACK = 4.95       # where the platform ends


def tower():
    """The diving tower: stairs that go up from the jetty along -Z, a platform on four striped poles, a mast with a tin fish."""
    m = Prop("lake_tower", {"red": RED, "white": WHITE, "deck": DECK, "deck2": DECK2, "wood": HONEY, "rope": ROPE, "yellow": YELLOW, "blue": DENIM})
    # the stairs: two strings, treads with gaps between them
    many = 13
    for s in (-1, 1):
        m.beam([(.47 * s, -.16, .16), (.47 * s, H - .10, -FAR - .02)], .055, .20, "wood", across=(1, 0, 0), edge=.01)
    for k in range(many):
        y = H * (k + .75) / many
        z = -FAR * (k + .75) / many
        m.beam([(-.445, y, z), (.445, y, z)], .245, .040, "deck" if k % 3 else "deck2", across=(0, 0, 1), edge=.008)
    # legs under the stairs
    for z, y in ((-1.25, .82), (-2.55, 1.76)):
        for s in (-1, 1):
            pole(m, (.66 * s, -3.5, z), (.49 * s, y, z), .060, [(0, "wood"), (.62, "white"), (.90, "red")], .052)
        m.beam([(-.60, y - .55, z), (.60, y - .55, z)], .09, .045, "deck2", across=(0, 1, 0), edge=.006, plain=True)
    # the rail of the stairs
    for s in (-1, 1):
        tops = []
        for k, f in enumerate((.02, .35, .68, 1.0)):
            y, z = H * f, -FAR * f
            pole(m, (.50 * s, y - .12, z), (.53 * s, y + .64, z), .030, [(0, "white"), (.72, "red")], .026, sides=6)
            tops.append((.53 * s, y + .66, z))
        m.cord([(.53 * s, .58, .22), (.53 * s, .67, .08)] + tops, .034, "wood", sides=6, per=2)
        m.cord([(t[0] - .012 * s, t[1] - .33, t[2]) for t in tops], .014, "rope", sides=4, per=1)
    # the platform: planks across, two of them a little longer
    n = 8
    for k in range(n):
        z = -FAR - (k + .5) / n * (BACK - FAR)
        more = [0, .03, -.01, .05, 0, .02, -.02, .03][k]
        m.beam([(-.86 - more, H - .022, z), (.86 + more * .5, H - .022, z)], (BACK - FAR) / n - .016, .046, ["deck", "deck2", "deck", "deck", "deck2", "deck", "deck", "deck2"][k], across=(0, 0, 1), edge=.009, grain=1, ink="deck2" if k % 3 else "deck")
    for z in (-FAR - .16, -BACK + .16):
        m.beam([(-.92, H - .115, z), (.92, H - .115, z)], .10, .14, "wood", across=(0, 0, 1), edge=.012)
    for s in (-1, 1):
        m.beam([(.70 * s, H - .235, -FAR + .10), (.70 * s, H - .235, -BACK - .14)], .10, .11, "wood", across=(1, 0, 0), edge=.012)
        # a white board with a scalloped edge under the platform
    many_ = 9
    for z, out in ((-BACK - .02, -1), ):
        m.scallops((-.90, H - .045, z), (.90, H - .045, z), (0, -.20, 0), many_, ["red", "white"], out=(0, 0, out * .02))
    for s in (-1, 1):
        m.scallops((.905 * s, H - .045, -BACK), (.905 * s, H - .045, -FAR), (0, -.20, 0), many_ - 1 if many_ % 2 == 0 else many_, ["white", "red"], out=(s * .02, 0, 0))
    # four legs, wider at the bottom, striped above the water
    stripes = [(0, "wood"), (.545, "white"), (.625, "red"), (.705, "white"), (.785, "red"), (.865, "white"), (.945, "red")]
    corners = {}
    for i, (s, z) in enumerate(((-1, -FAR - .12), (1, -FAR - .12), (-1, -BACK + .12), (1, -BACK + .12))):
        foot = (s * 1.10, -3.6, z + (.24 if i < 2 else -.24))
        corners[(s, i // 2)] = (np.array(foot), np.array((s * .74, H - .12, z)))
        pole(m, foot, (s * .74, H - .10, z), .098, stripes, .082, sides=9)
    # crossed planks between them, tied with rope

    def along(leg, y):
        a, b = corners[leg]
        return a + (b - a) * (y - a[1]) / (b[1] - a[1])
    for s in (-1, 1):
        for a, b, out in (((s, 0), (s, 1), .09), ((s, 1), (s, 0), .13)):
            p, q = along(a, .25), along(b, 1.75)
            m.beam([p + (s * out, 0, 0), q + (s * out, 0, 0)], .085, .032, "deck2", across=(0, 1, 0), edge=.006, plain=True)
        m.hoop(along((s, 1), 1.75) + (0, .0, 0), .100, .016, "rope", sides=9, round_=4)
        m.hoop(along((s, 1), 1.70) + (0, .0, 0), .100, .016, "rope", sides=9, round_=4)
    p, q = along((-1, 1), .35), along((1, 1), 1.65)
    m.beam([p + (0, 0, -.10), q + (0, 0, -.10)], .085, .032, "deck2", across=(0, 1, 0), edge=.006, plain=True)
    # the rail of the platform: posts with round heads, a rope and a board with a wave cut in it
    for s in (-1, 1):
        for z, high in ((-FAR - .05, .74), (-FAR - .86, .70), (-BACK + .10, .74)):
            pole(m, (.84 * s, H - .1, z), (.86 * s, H + high, z), .036, [(0, "white"), (.80, "red")], .032, sides=7, cap="yellow")
        for z0, z1, y in ((-FAR - .05, -FAR - .86, .66), (-FAR - .86, -BACK + .10, .66)):
            m.cord([(.86 * s, H + y, z0), (.87 * s, H + y - .07, (z0 + z1) / 2), (.86 * s, H + y, z1)], .020, "rope", twist="wood", sides=5, per=3)
        wave = [(0, .16), (.25, .16), (.25, .40)] + [(.25 + 1.15 * t, .40 + .035 * np.sin(t * np.pi * 6)) for t in np.linspace(.08, .92, 13)] + [(1.40, .40), (1.40, .16)]
        wave = [(a, b) for a, b in wave if a >= .25]
        with m.put((.85 * s, H, -FAR + .18), turn=(0, 90, 0)):
            m.cut(wave[::-1], .026, "blue", edge=.005, rim="white")
    # a tin fish on the mast looks where the wind comes from
    pole(m, (.74, H, -FAR - .12), (.72, H + 2.05, -FAR - .10), .040, [(0, "white"), (.55, "red"), (.68, "white")], .024, sides=7, cap="yellow")
    with m.put((.72, H + 2.30, -FAR - .10), turn=(0, 52, 0)):
        m.cut(fish_shape(.62), .022, "red", edge=.004)
        for s in (-1, 1):
            m.spot((-.17, .035, .0125 * s), .055, .055, "white", up=(0, 0, s), sides=8, lift=.002)
            m.spot((-.175, .035, .0135 * s), .026, .026, "blue", up=(0, 0, s), sides=6, lift=.004)
            m.ribbon([(-.07, .085, .0125 * s), (-.045, 0, .0125 * s), (-.07, -.085, .0125 * s)], .018, "white", up=(0, 0, s), per=2)
    m.cord([(.72, H + 2.10, -FAR - .10), (.72, H + 2.24, -FAR - .10)], .012, "blue", sides=5, per=1)
    # a towel somebody forgot on the rail
    m.sheet(lambda u, v: (-.865 + (.030 if v < .5 else -.030) * min(1, abs(v - .5) * 14) + (.012 * np.sin(u * 9)) * abs(v - .5), H + .705 - abs(v - .5) * .84 - .05 * np.sin(np.pi * u), -FAR - .20 - u * .38), 4, 8,
            lambda i, j: "yellow" if j % 2 else "white", thick=.010)
    m.wonky(.008)
    m.marks["radius"] = [2.4]
    m.marks["mast"] = [.72, H + 1.55, -FAR - .10]
    m.marks["board"] = [0, H + .075, -BACK + .16]
    return m


def board():
    """The springboard: zero is where it lies on the edge of the platform, it reaches 1.7 m out along -Z and .95 back."""
    m = Prop("lake_board", {"red": RED, "white": WHITE, "mat": TURF, "wood": PALE, "iron": IRON})
    m.beam([(0, .030, .95), (0, .030, .2), (0, .034, -.9), (0, .044, -1.70)], .46, [.050, .054, .044, .032], "wood", across=(1, 0, 0), edge=.012)
    m.beam([(0, .058, .80), (0, .0592, .2), (0, .058, -.9), (0, .061, -1.40)], .37, .010, "mat", across=(1, 0, 0), edge=0, plain=True)
    for k, z in enumerate((-1.48, -1.565, -1.65)):
        m.beam([(-.225, .0605, z), (.225, .0605, z)], .055, .012, "red" if k % 2 == 0 else "white", across=(0, 0, 1), edge=0, plain=True)
    # the roller it bends over, and the bow that holds its end
    with m.put((-.32, -.030, 0), turn=(0, 0, -90)):
        m.lathe([(0, 0), (.05, 0), (.05, .64), (0, .64)], "red", sides=9, closed=False)
    m.cord([(-.27, -.07, .80), (-.27, .09, .80), (.27, .09, .80), (.27, -.07, .80)], .018, "iron", sides=6, per=1)
    m.marks["radius"] = [1.0]
    return m


def raft():
    """The judges' raft: logs tied with rope on four little barrels, and a log to sit on. It lies .06 deep; its top is .20 over the water."""
    m = Prop("lake_raft", {"bark": ("a06f49", "714a30"), "bark2": ("8a5c3b", "5f3d29"), "cut": PALE, "ring": HONEY, "rope": ROPE, "red": RED, "white": WHITE, "moss": MOSS})
    n = 9
    for k in range(n):
        x = (k - (n - 1) / 2) * .262
        long = .92 + .07 * np.sin(k * 2.7)
        m.log((x, .085, -long + .02 * np.cos(k)), (x + .01, .085, long), .128, "bark" if k % 3 else "bark2", "bark2" if k % 3 else "bark", "cut", "ring", thin=.118, sides=9, seg=3, rough=.04)
    for z in (-.66, .66):
        m.log((-1.22, .250, z), (1.22, .250, z + .02), .052, "bark2", "bark", "cut", sides=7, seg=2, rough=.03)
        for k in range(0, n, 2):
            x = (k - (n - 1) / 2) * .262
            m.cord([(x - .11, .175, z + .055), (x - .02, .305, z + .02), (x + .05, .306, z - .03), (x + .12, .175, z - .055)], .015, "rope", sides=4, per=2, ends=False)
    # the bench
    m.log((-1.05, .43, .30), (1.05, .43, .31), .150, "bark", "bark2", "cut", "ring", thin=.140, sides=10, seg=4, flat=.35, top="cut")
    for x in (-.72, .74):
        m.log((x, .20, .30), (x, .36, .30), .105, "bark2", "bark", "cut", sides=8, seg=1)
    # little flags on two poles
    for s in (-1, 1):
        pole(m, (1.13 * s, .10, -.78), (1.17 * s, .98, -.80), .028, [(0, "white"), (.3, "red"), (.5, "white"), (.7, "red")], .022, sides=6)
        m.cord([(1.17 * s, .96, -.80), (1.168 * s, .99, -.80)], .036, "white", sides=6, per=1)
    # a cat's head on the front log
    m.wonky(.006)
    m.solid_box((0, .0, 0), (2.40, .52, 1.86))
    m.solid_box((0, .38, .31), (2.10, .34, .26))
    m.marks["radius"] = [1.5]
    for k in range(3):
        m.marks["place%d" % k] = [(k - 1) * .62, .50, .29]
    m.marks["pole0"] = [-1.17, .94, -.80]
    m.marks["pole1"] = [1.17, .94, -.80]
    return m


def card():
    """The card a judge holds up: zero is where the paws hold it, its front looks along -Z."""
    m = Prop("lake_card", {"paper": WHITE, "red": RED, "wood": HONEY})
    m.cord([(0, -.06, .008), (0, .22, .008)], .010, "wood", sides=5, per=1)
    out = smooth([(-.17, -.13), (.17, -.13), (.17, .13), (-.17, .13)], 1)
    c = lambda w, h, r: [(x * (w - r) + r * np.cos(a), y * (h - r) + r * np.sin(a)) for x, y, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)) for a in np.radians([a0, a0 + 45, a0 + 90])]
    m.cut(c(.185, .150, .045), .012, "red", at=(0, .27, 0), edge=.002)
    m.cut(c(.160, .125, .035), .004, "paper", at=(0, .27, -.0075), edge=0)
    m.marks["word"] = [0, .27, -.0105]
    m.marks["radius"] = [.2]
    return m


def guard_chair():
    """The lifeguard's high chair: white and red, a ladder up its front, a roof of cloth, a ring on its side."""
    m = Prop("lake_guard_chair", {"white": WHITE, "red": RED, "wood": HONEY, "deck": DECK, "rope": ROPE, "yellow": YELLOW, "dark": DARK, "in": ("f2d9b0", "c9a877")})
    seat = 1.42
    for s in (-1, 1):
        m.beam([(.50 * s, -.06, -.52), (.33 * s, seat + .28, -.20)], .085, .060, "white", across=(1, 0, 0), edge=.010)
        m.beam([(.50 * s, -.06, .52), (.33 * s, seat + .30, .24), (.32 * s, 2.52, .20)], .085, .060, "white", across=(1, 0, 0), edge=.010)
        m.beam([(.33 * s, seat + .27, -.26), (.33 * s, seat + .30, .24)], .095, .042, "red", across=(1, 0, 0), edge=.012)
        for y, d in ((.40, .43), (.92, .33)):
            x = (.50 - .17 * y / (seat + .28)) * s
            m.beam([(x + .035 * s, y, -d - .01), (x + .035 * s, y + .05, d + .02)], .080, .034, "white", across=(0, 1, 0), edge=.007)
        m.beam([(.50 * s + .03 * s, .10, -.50), (.38 * s + .05 * s, 1.28, .30)], .060, .026, "white", across=(0, 1, 0), edge=.005, plain=True)
    for k in range(4):
        y = .22 + .31 * k
        x = .50 - .17 * y / (seat + .28)
        z = -.52 + .32 * y / (seat + .28)
        m.beam([(-x - .06, y, z - .045), (x + .06, y, z - .045)], .085, .036, "red" if k % 2 == 0 else "white", across=(0, 1, .15), edge=.008)
    for k in range(4):
        m.beam([(-.37, seat, -.23 + k * .125), (.37, seat, -.23 + k * .125)], .112, .036, "deck", across=(0, 0, 1), edge=.007)
    m.beam([(-.42, seat - .06, -.27), (.42, seat - .06, -.27)], .036, .10, "white", across=(0, 0, 1), edge=.007)
    for k in range(3):
        m.beam([(-.34, seat + .20 + k * .16, .235 - k * .006), (.34, seat + .20 + k * .16, .235 - k * .006)], .130, .030, ["white", "red", "white"][k], across=(0, 1, 0), edge=.008)
    # the footboard
    m.beam([(-.34, seat - .30, -.38), (.34, seat - .30, -.38)], .18, .032, "deck", across=(0, 0, 1), edge=.007)
    # the roof
    for s in (-1, 1):
        m.cord([(.32 * s, 2.50, .20), (.33 * s, 2.52, -.52)], .020, "wood", sides=6, per=1)
        m.cord([(.32 * s, 2.20, .20), (.33 * s, 2.50, -.20)], .015, "wood", sides=5, per=1)

    def cloth(u, v):
        return ((u - .5) * 1.14, 2.565 + .16 * np.cos((u - .5) * np.pi) - .10 * v - .05 * np.sin(np.pi * v), .42 - v * 1.10)
    m.sheet(cloth, 10, 4, lambda i, j: "red" if i % 2 == 0 else "white", thick=.012, under=lambda i, j: "in")
    a = [cloth(k / 10, 1) for k in range(11)]
    for k in range(10):
        m.scallops(a[k], a[k + 1], (0, -.12, 0), 1, ["red" if k % 2 == 0 else "white"], out=(0, 0, -.02))
    b = [cloth(1 - k / 10, 0) for k in range(11)]
    for k in range(10):
        m.scallops(b[k], b[k + 1], (0, -.10, 0), 1, ["white" if k % 2 == 0 else "red"], out=(0, 0, .02))
    # a ring, a rope and a tin megaphone
    with m.put((-.565, .72, .02), turn=(0, 90, 6)):
        m.hoop((0, 0, 0), .19, .055, "white", turn=(90, 0, 0), sides=16, round_=7)
        for k in range(4):
            q = np.radians(45 + 90 * k)
            m.hoop((np.cos(q) * .19, np.sin(q) * .19, 0), .058, .020, "red", turn=(0, 0, np.degrees(q)), sides=8, round_=4)
    m.cord([(.52, 1.22, -.10), (.55, .98, -.02), (.53, .80, .08), (.56, 1.0, .14), (.51, 1.24, .16)], .016, "rope", sides=5, per=3)
    m.cord([(0, 2.72, .20), (0, 2.96, .20)], .014, "wood", sides=5, per=1)
    m.wonky(.007)
    m.solid_box((0, .8, .02), (.98, 1.6, .98))
    m.marks["tall"] = [1]
    m.marks["radius"] = [.72]
    m.marks["cat"] = [0, seat + .02, .02]
    m.marks["pennant"] = [0, 2.94, .20]
    return m


def hut():
    """The changing hut on the beach: upright boards in red and white, a round window, a curtain that is separate (lake_curtain), a roof
    that sags with a scalloped edge, a swimsuit and a towel on its line. 1.7 wide, 1.5 deep, 2.6 high."""
    m = Prop("lake_hut", {"red": RED, "white": WHITE, "roof": TURF, "roof2": LEAF, "wood": HONEY, "dark": ("5b4436", "3b2b28"), "yellow": YELLOW, "blue": DENIM})
    w, d, floor, wall = .74, .64, .20, 1.72
    # stilts and a floor that sticks out before the door
    for x in (-w + .06, w - .06):
        for z in (-d - .30, -d + .06, d - .06):
            pole(m, (x * 1.03, -.30, z), (x, floor, z), .055, [(0, "wood")], sides=7)
    for k in range(7):
        x = -w - .03 + (k + .5) / 7 * (2 * w + .06)
        m.beam([(x, floor, -d - .42 - .02 * (k % 2)), (x, floor, d + .03)], (2 * w + .06) / 7 - .012, .045, "wood", across=(1, 0, 0), edge=.008, plain=True)
    m.beam([(-.42, .10, -d - .58), (.42, .10, -d - .58)], .24, .05, "wood", across=(0, 0, 1), edge=.010)
    m.beam([(-.36, .02, -d - .58), (.36, .02, -d - .58)], .18, .12, "wood", across=(0, 0, 1), edge=.010, plain=True)

    def ridge(x):
        return wall + (1 - abs(x) / (w + .02)) * .62

    # the boards; the front leaves a door of .72
    def boards(n, a, b, out, top, door=False):
        a, b = np.asarray(a, float), np.asarray(b, float)
        for k in range(n):
            c = a + (b - a) * (k + .5) / n
            wide = np.linalg.norm(b - a) / n - .008
            t = top(c)
            low = floor + .02
            if door and abs(c[0]) < .37:
                low = 1.62
            m.beam([c + (0, low, 0), c + (0, t, 0)], wide, .040, "red" if k % 2 == 0 else "white", across=b - a, edge=.007, plain=True)
    boards(11, (-w, 0, -d), (w, 0, -d), 0, lambda c: ridge(c[0]) - .03, door=True)
    boards(11, (w, 0, d), (-w, 0, d), 0, lambda c: ridge(c[0]) - .03)
    for s in (-1, 1):
        boards(9, (w * s, 0, -d * s), (w * s, 0, d * s), 0, lambda c: wall - .01)
        # corner posts
        for z in (-d, d):
            m.beam([(w * s, floor, z), (w * s, wall, z)], .085, .085, "white", across=(1, 0, 0), edge=.014)
    # inside it is dim
    m.beam([(0, floor + .03, d - .10), (0, 1.95, d - .10)], 2 * w - .1, .02, "dark", across=(1, 0, 0), edge=0, plain=True)
    # the door's frame
    for s in (-1, 1):
        m.beam([(.385 * s, floor, -d - .03), (.385 * s, 1.62, -d - .03)], .075, .050, "white", across=(1, 0, 0), edge=.010)
    m.beam([(-.47, 1.655, -d - .035), (0, 1.70, -d - .035), (.47, 1.655, -d - .035)], .095, .055, "yellow", across=(0, 1, 0), edge=.012, per=3)
    m.cord([(-.38, 1.56, -d - .045), (.38, 1.56, -d - .045)], .012, "wood", sides=5, per=1)
    # a heart in the gable
    m.cut(heart(.20, (0, 0), small=True), .030, "yellow", at=(0, 1.96, -d - .028), turn=(0, 0, 0), edge=.005)
    # the roof of shingles, its ridge sags
    for s in (-1, 1):
        def slope(u, v, s=s):
            x = (1 - v) * (w + .20) * s
            z = (-(d + .20) + u * (2 * d + .40)) * (-s)
            sag = .05 * np.cos(z / (d + .2) * np.pi * .5)
            return (x, wall - .165 + v * (.62 + .19) + .055 * np.sin(v * np.pi) * -1 - sag * v + .05, z)
        m.shingles(slope, 6, [7, 8, 7, 8, 7, 8], ["roof", "roof", "roof2"], thick=.026)
        lip = [slope(u, 0) for u in np.linspace(0, 1, 2)]
        for z in (-d - .17, d + .17):
            m.beam([((w + .17) * s, wall - .135, z), (.0, wall + .645, z)], .085, .030, "white", across=(0, 1, 0), edge=.006)
    m.cord([(0, wall + .70, -d - .24), (0, wall + .655, 0), (0, wall + .70, d + .24)], .045, "roof2", sides=7, per=4)
    # a little round window at the side
    for s in (-1, 1):
        with m.put((w * s, 1.22, .02), turn=(0, 0, -90 * s)):
            m.lathe([(0, .026), (.120, .028, "white"), (.125, .055), (.170, .055), (.175, .020)], "dark", sides=14, crease=40, closed=False)
            m.beam([(-.125, .034, 0), (.125, .034, 0)], .022, .014, "white", across=(0, 0, 1), edge=0, plain=True)
            m.beam([(0, .034, -.125), (0, .034, .125)], .022, .014, "white", across=(1, 0, 0), edge=0, plain=True)
    # a line on its side with a swimsuit and a towel
    x = w + .30
    for z in (-.55, .58):
        m.cord([(w, 1.50, z), (x + .03, 1.53, z)], .018, "wood", sides=5, per=1)
    m.cord([(x, 1.52, -.55), (x, 1.47, 0), (x, 1.52, .58)], .007, "white", sides=4, per=3, ends=False)
    with m.wind(1.49, .5, .6):
        m.sheet(lambda u, v: (x + (.012 if v < .5 else -.012), 1.485 - abs(v - .5) * .95, .08 + u * .36), 3, 6, lambda i, j: "blue" if j in (1, 4) else "white", thick=.008)
        suit = smooth([(-.13, 0), (-.085, 0), (-.06, -.10), (.06, -.10), (.085, 0), (.13, 0), (.12, -.17), (.10, -.25), (.145, -.36), (.05, -.42), (0, -.44), (-.05, -.42), (-.145, -.36), (-.10, -.25), (-.12, -.17)], 1)
        with m.put((x, 1.485, -.27), turn=(0, 90, 0)):
            m.cut(suit, .012, "red", edge=.002)
            for y, q in ((-.20, .102), (-.29, .118)):
                for s in (-1, 1):
                    m.ribbon([(-q, y, .0062 * s), (q, y, .0062 * s)], .030, "white", up=(0, 0, s), pointed=False)
    m.wonky(.008)
    m.solid_box((0, 1.0, d - .02), (2 * w + .1, 2.0, .12))
    for s in (-1, 1):
        m.solid_box((w * s, 1.0, 0), (.12, 2.0, 2 * d + .1))
        m.solid_box((s * (w - .17), 1.0, -d), (.34, 2.0, .12))
    m.marks["radius"] = [1.25]
    m.marks["door"] = [0, floor + .03, -d - .055]
    m.marks["inside"] = [0, floor + .03, .05]
    return m


def curtain():
    """The curtain of the hut: zero is the middle of its rail; it is drawn together by making it narrow (x)."""
    m = Prop("lake_curtain", {"yellow": YELLOW, "white": WHITE, "red": RED})
    with m.wind(-.1, 1.4, .35):
        m.sheet(lambda u, v: ((u - .5) * .74, -v * 1.30 - .012 * np.cos(u * np.pi * 14), .030 * np.sin(u * np.pi * 7) * (.5 + .5 * v)), 28, 4, lambda i, j: "white" if (i // 2) % 2 else "yellow", thick=.008)
    for k in range(8):
        m.hoop(((k / 7 - .5) * .70, .004, 0), .020, .005, "red", turn=(0, 0, 90), sides=7, round_=3)
    return m


def icebox():
    """A blue ice box with a white lid that is separate (lake_icebox_lid). Its front has a cone painted on it."""
    m = Prop("lake_icebox", {"blue": ("5b9fc0", "3a7398"), "white": WHITE, "red": RED, "cone": ("e0a35c", "b0743c"), "ice": ("e3f4f2", "b4dbe0"), "iron": IRON, "pink": PINK, "wood": HONEY})
    c = lambda w, d, r: [(x * (w - r) + r * np.cos(a), z * (d - r) + r * np.sin(a)) for x, z, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)) for a in np.radians([a0, a0 + 45, a0 + 90])]
    with m.put((0, .27, 0), turn=(-90, 0, 0)):
        m.cut(c(.42, .27, .06), .40, "blue", edge=.022, holes=[c(.355, .205, .04)[::-1]], rim="blue", crease=50)
    with m.put((0, .432, 0), turn=(-90, 0, 0)):
        m.cut(c(.43, .28, .07), .075, "white", edge=.018, holes=[c(.350, .20, .04)[::-1]], crease=50)
    m.beam([(-.36, .36, 0), (.36, .36, 0)], .42, .05, "ice", across=(0, 0, 1), edge=0, plain=True)
    for k in range(9):
        x, z = -.28 + .07 * k, .11 * np.sin(k * 2.3)
        m.dome((x, .38, z), .052, .055, "ice", sides=5, rows=2)
    for x, paint in ((-.20, "pink"), (.02, "white"), (.22, "red")):
        with m.put((x, .43, .03), turn=(16, 40 * x, 10 * x)):
            m.beam([(0, -.02, 0), (0, .07, 0)], .075, .030, paint, across=(1, 0, 0), edge=.012)
            m.beam([(0, .06, 0), (0, .115, 0)], .022, .008, "wood", across=(1, 0, 0), edge=0, plain=True)
    for s in (-1, 1):
        for z in (-.18, .18):
            m.lathe([(.045, .0), (.05, .07)], "iron", at=(.33 * s, 0, z), sides=7, closed=False)
        m.cord([(.42 * s, .30, -.10), (.47 * s, .30, -.09), (.47 * s, .30, .09), (.42 * s, .30, .10)], .014, "iron", sides=5, per=1)
    # the painted cone, and drops of frost
    with m.put((0, .255, -.272)):
        m.poly([(-.065, .02, 0), (.065, .02, 0), (0, -.145, 0)], [(0, 1, 2)], "cone", away=(0, 0, 1))
        m.spot((0, .055, 0), .16, .13, "white", up=(0, 0, -1), sides=11, lift=.002)
        m.spot((-.02, .105, 0), .11, .09, "pink", up=(0, 0, -1), sides=10, lift=.004)
        m.spot((.0, .150, 0), .036, .036, "red", up=(0, 0, -1), sides=7, lift=.006)
    m.solid_box((0, .24, 0), (.86, .50, .56))
    m.marks["radius"] = [.55]
    m.marks["hinge"] = [0, .475, .27]
    return m


def icebox_lid():
    """Zero is its hinge at the back."""
    m = Prop("lake_icebox_lid", {"white": WHITE, "red": RED})
    c = lambda w, d, r: [(x * (w - r) + r * np.cos(a), z * (d - r) + r * np.sin(a)) for x, z, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)) for a in np.radians([a0, a0 + 45, a0 + 90])]
    with m.put((0, .035, -.27), turn=(-90, 0, 0)):
        m.cut(c(.44, .29, .08), .065, "white", edge=.022, crease=50)
    for x in (-.12, .12):
        m.beam([(x, .074, -.54), (x, .074, -.01)], .05, .008, "red", across=(1, 0, 0), edge=0, plain=True)
    m.cord([(-.10, .055, -.555), (-.10, .065, -.60), (.10, .065, -.60), (.10, .055, -.555)], .013, "red", sides=5, per=1)
    return m


def lighthouse():
    """The little lighthouse of the islet without its lamp room (that is "lighthouse_lamp", it stands on the mark "lamp"): white with red bands,
    a foot of stones, a green door with a doormat, and a bracket for the bell (lake_bell) on its right side."""
    m = Prop("lake_lighthouse", {"white": WHITE, "red": RED, "stone": ROCK, "stone2": ROCK2, "door": TURF, "dark": DARK, "brass": BRASS, "moss": MOSS})
    top = 2.35

    def r(y):
        return .405 + .300 * (1 - y / top) ** 1.7
    ys = [.30, .55, .80, .82, 1.05, 1.28, 1.30, 1.55, 1.78, 1.80, 2.05, 2.25]
    names = ["white", "white", "white", "red", "red", "red", "white", "white", "white", "red", "red", "white"]
    profile = [(r(y), y, n) for y, n in zip(ys, names)] + [(.44, 2.28, "stone"), (.46, 2.35), (.0, 2.36)]
    m.lathe(profile, "white", sides=22, crease=36, closed=False)
    # stones round its foot
    for row, (y0, y1, out) in enumerate(((-.12, .10, .10), (.10, .24, .07), (.24, .36, .035))):
        def ring_(u, v, y0=y0, y1=y1, out=out, row=row):
            a = u * 2 * np.pi
            y = y0 + (y1 - y0) * v
            q = r(max(y, 0)) + out
            return (np.sin(a) * q, y, -np.cos(a) * q)
        m.lathe([(r(0) + out - .035, y0), (r(0.1) + out - .035, y1 - .01), (r(.3) - .02, y1)], "stone2", sides=16, crease=60, closed=False)
        m.cobbles(lambda u, v, f=ring_: f(-u, v), 1, 13 - row, ["stone", "stone2", "stone"], high=.030, gap=.022, shift=.5)
    # moss
    for a in (-.9, 1.9, 3.0):
        with m.put((np.sin(a) * (r(.3) + .05), .335, -np.cos(a) * (r(.3) + .05))):
            m.dome((0, 0, 0), .10, .035, "moss", sides=7, rows=2)
    # the door with its round top, at the front
    z = -r(.12) - .030
    arch = [(-.17, 0), (.17, 0)] + [(.17 * np.cos(a), .46 + .17 * np.sin(a)) for a in np.linspace(0, np.pi, 8)]
    frame = [(-.225, -.02), (.225, -.02)] + [(.225 * np.cos(a), .46 + .225 * np.sin(a)) for a in np.linspace(0, np.pi, 10)]
    with m.put((0, .10, z), turn=(13, 0, 0)):
        m.cut(frame, .14, "stone", at=(0, 0, .035), edge=.014)
        m.cut(arch, .03, "door", at=(0, 0, -.040), edge=.004)
        for x in (-.057, .057):
            m.ribbon([(x, .02, -.055), (x, .57, -.055)], .008, "dark", up=(0, 0, -1), pointed=False, lift=.002)
        m.dome((.115, .30, -.055), .022, .022, "brass", sides=7, rows=2, turn=(-90, 0, 0))
        m.cut(ellipse(.042, .042, 10), .014, "brass", at=(0, .47, -.056), edge=.003)
        m.cut(ellipse(.030, .030, 9), .006, "dark", at=(0, .47, -.066), edge=0)
    m.beam([(-.26, .055, z - .16), (.26, .055, z - .16)], .26, .11, "stone", across=(0, 0, 1), edge=.025)
    m.beam([(-.20, -.02, z - .36), (.20, -.02, z - .36)], .22, .10, "stone2", across=(0, 0, 1), edge=.025)
    # small windows that climb round it
    for a, y in ((.0, 1.52), (1.75, .98), (-1.75, 1.05), (3.14, 1.60)):
        q = r(y)
        tip = 7
        with m.put((np.sin(a) * q, y, -np.cos(a) * q), turn=(0, -np.degrees(a), 0)):
            with m.put(turn=(tip, 0, 0)):
                win = [(-.075, -.10), (.075, -.10)] + [(.075 * np.cos(b), .05 + .075 * np.sin(b)) for b in np.linspace(0, np.pi, 6)]
                fr = [(-.115, -.145), (.115, -.145)] + [(.115 * np.cos(b), .05 + .115 * np.sin(b)) for b in np.linspace(0, np.pi, 7)]
                m.cut(fr, .06, "stone", at=(0, 0, .0), edge=.010)
                m.cut(win, .012, "dark", at=(0, 0, -.030), edge=0)
                m.beam([(-.075, .01, -.040), (.075, .01, -.040)], .014, .010, "white", across=(0, 1, 0), edge=0, plain=True)
                m.beam([(0, -.10, -.040), (0, .12, -.040)], .014, .010, "white", across=(1, 0, 0), edge=0, plain=True)
    # the arm of the bell
    q = r(1.30)
    with m.put((q - .02, 1.42, -.10), turn=(0, 0, 0)):
        m.beam([(-.05, 0, 0), (.42, .02, 0)], .040, .040, "dark", across=(0, 0, 1), edge=.006)
        m.cord([(-.02, -.26, 0), (.12, -.20, 0), (.30, -.01, 0)], .014, "dark", sides=5, per=3)
    m.wonky(.010)
    m.solid_post((0, -.2, 0), .70, .9)
    m.solid_post((0, .7, 0), .54, 1.9)
    m.solid_box((0, .05, z - .16), (.52, .16, .34))
    m.marks["radius"] = [.85]
    m.marks["lamp"] = [0, 2.34, 0]
    m.marks["bell"] = [q + .36, 1.42, -.10]
    m.marks["door"] = [0, .1, z - .4]
    return m


def bell():
    """A brass bell, its zero the hook it swings from; a rope with a knot hangs from its clapper."""
    m = Prop("lake_bell", {"brass": BRASS, "dark": DARK, "rope": ROPE, "red": RED})
    m.hoop((0, -.02, 0), .026, .010, "dark", turn=(90, 0, 0), sides=9, round_=4)
    m.lathe([(0, -.045), (.030, -.045), (.060, -.070), (.080, -.12), (.092, -.19), (.115, -.245), (.150, -.275), (.150, -.292), (.120, -.285)], "brass", sides=16, crease=36, closed=False)
    m.lathe([(.120, -.285), (.085, -.19), (.055, -.10), (0, -.09)], "dark", sides=12, crease=60, closed=False)
    m.hoop((0, -.215, 0), .105, .007, "dark", sides=14, round_=3)
    m.lathe([(0, -.33), (.030, -.315), (.034, -.29), (0, -.26)], "dark", sides=8, closed=False)
    m.cord([(0, -.32, 0), (.006, -.45, 0), (0, -.60, 0)], .011, "rope", sides=5, per=2)
    m.lathe([(0, -.66), (.022, -.65), (.030, -.625), (.022, -.60), (0, -.59)], "red", sides=7, crease=60, closed=False)
    m.marks["radius"] = [.2]
    return m


def _rock(m, at, size, paint, lean=(0, 0, 0), melt=.05):
    m.ball(at, size, paint, melt=melt)


def cave():
    """A heap of round rocks with a hollow in it, just big enough for one who crawls: its mouth looks along -Z. Moss and a little fern
    on top; the lantern and what else is in there are put there by the game (marks "lantern", "inside")."""
    m = Prop("lake_cave", {"rock": ROCK, "rock2": ROCK2, "moss": MOSS, "dark": ("54483f", "332b2b"), "leaf": LEAF, "pale": ROCK3}, cell=.030, tris=2600)
    m.ball((0, .42, .12), (.86, .60, .72), "rock", melt=.08)
    m.ball((-.72, .26, .05), (.44, .42, .50), "rock2", melt=.06)
    m.ball((.74, .22, .10), (.46, .36, .46), "pale", melt=.06)
    m.ball((.28, .74, .22), (.50, .38, .46), "pale", melt=.07)
    m.ball((-.34, .78, .16), (.46, .30, .44), "rock", melt=.07)
    m.ball((-.10, 1.00, .22), (.52, .15, .42), "moss", melt=.05)
    m.ball((.58, .60, .16), (.24, .09, .24), "moss", melt=.04)
    m.ball((0, .24, -.40), (.40, .44, .80), "dark", melt=.05, how="cut")
    m.marks["radius"] = [1.15]
    m.marks["lantern"] = [.16, .60, -.12]
    m.marks["inside"] = [0, .02, -.12]
    return m


MODELS = {
    "prop_lake_tower": tower,
    "prop_lake_board": board,
    "prop_lake_raft": raft,
    "prop_lake_card": card,
    "prop_lake_guard_chair": guard_chair,
    "prop_lake_hut": hut,
    "prop_lake_curtain": curtain,
    "prop_lake_icebox": icebox,
    "prop_lake_icebox_lid": icebox_lid,
    "prop_lake_lighthouse": lighthouse,
    "prop_lake_bell": bell,
    "prop_lake_cave": cave,
}


FUR = ("7f8388", "5b5d66")
RINGS = ("cfccc0", "9f9c98")


def seal_rock():
    """The low flat rock the seal lies on, at the edge of the water; wet at its foot."""
    m = Prop("lake_seal_rock", {"rock": ROCK, "wet": ("a39c80", "7d7761"), "moss": MOSS, "pale": ROCK3}, cell=.032, tris=700)
    m.ball((0, .02, 0), (.92, .30, .62), "rock", melt=.05)
    m.ball((.42, -.02, -.20), (.60, .30, .46), "pale", melt=.06)
    m.ball((-.50, -.04, .16), (.52, .26, .50), "rock", melt=.06)
    m.slab((0, .42, 0), (2.4, .32, 1.8), melt=.03, how="cut", soft=.05)
    m.ball((0, -.16, 0), (1.6, .22, 1.2), "wet", how="paint")
    m.ball((-.70, .20, .20), (.20, .10, .18), "moss", how="paint")
    m.solid_box((0, .08, 0), (1.7, .36, 1.05))
    m.marks["radius"] = [1.0]
    m.marks["top"] = [0, .25, 0]
    return m


def seal():
    """A ringed seal on its belly, its chest up; its head and its near flipper are separate. It looks along -Z, the tail is behind."""
    m = Prop("lake_seal", {"fur": FUR, "belly": ("d9d3bd", "a9a294"), "ring": RINGS, "dark": ("565860", "3d3e48")}, cell=.014, tris=1500)
    m.rope([(0, .24, -.30), (0, .20, -.12), (0, .185, .10), (0, .15, .36), (0, .10, .58), (0, .07, .70)], [.125, .185, .205, .155, .085, .045], "fur", melt=.03)
    m.ball((0, .34, -.33), (.120, .14, .115), "fur", melt=.05)
    m.ball((0, .10, -.10), (.165, .16, .42), "belly", how="paint")
    m.ball((0, .26, -.44), (.10, .16, .10), "belly", how="paint")
    for s in (-1, 1):
        m.rope([(0, .07, .68), (.05 * s, .07, .78), (.12 * s, .09, .88)], [.035, .034, .018], "dark", melt=.02, flat=((0, 1, 0), 2.2))
    m.rope([(-.16, .13, -.16), (-.25, .05, -.20), (-.30, .02, -.12)], [.045, .042, .020], "dark", melt=.025, flat=((0, 1, 0), 1.8))
    for x, y, z, w in ((.10, .375, .02, .040), (-.09, .372, .10, .046), (.02, .395, -.10, .036), (.14, .30, .20, .042), (-.15, .305, -.02, .038), (-.03, .345, .27, .038), (.10, .26, .38, .032), (-.12, .27, .33, .034), (.17, .27, .06, .034), (-.17, .26, .18, .032), (.0, .245, .47, .028)):
        out = unit((x, max(y - .19, .02), 0))
        m.hoop((x * .98, .19 + (y - .19) * .985, z), w * .74, .0075, "ring", turn=(0, 0, -np.degrees(np.arctan2(out[0], out[1]))), sides=9, round_=3, flat=.6)
    m.marks["radius"] = [.6]
    m.marks["neck"] = [0, .425, -.375]
    m.marks["fin"] = [.155, .16, -.17]
    return m


def seal_head():
    """Zero is where it sits on the neck."""
    m = Prop("lake_seal_head", {"fur": FUR, "snout": ("d9d3bd", "a9a294"), "eye": ("2d2430", "1b161f"), "white": WHITE, "ring": RINGS}, cell=.010, tris=700)
    m.ball((0, .03, -.02), (.118, .108, .120), "fur")
    m.ball((-.034, .002, -.125), (.046, .038, .040), "snout", melt=.02)
    m.ball((.034, .002, -.125), (.046, .038, .040), "snout", melt=.02)
    m.ball((0, -.028, -.108), (.040, .026, .035), "snout", melt=.02)
    m.bead((0, .024, -.158), (.021, .015, .013), "eye", sides=8)
    for s in (-1, 1):
        m.bead((.058 * s, .058, -.105), (.024, .027, .015), "eye", turn=(0, -28 * s, 0), sides=10)
        m.bead((.050 * s, .069, -.120), (.007, .008, .004), "white", sides=6)
        for k in range(3):
            m.cord([(.050 * s, .004 - .010 * k, -.145), (.105 * s, .010 - .020 * k, -.150), (.150 * s, .000 - .034 * k, -.135)], [.0032, .0026, .0012], "white", sides=3, per=2, ends=False)
    m.cord([(-.030, -.012, -.163), (-.014, -.022, -.163), (0, -.014, -.165), (.014, -.022, -.163), (.030, -.012, -.163)], .0032, "eye", sides=3, per=2, ends=False)
    m.marks["radius"] = [.15]
    return m


def seal_fin():
    """The flipper it waves with: zero is its shoulder, it lies out along +X."""
    m = Prop("lake_seal_fin", {"dark": ("565860", "3d3e48")}, cell=.010, tris=220)
    m.rope([(-.02, 0, 0), (.09, -.055, -.02), (.17, -.095, .03)], [.045, .046, .022], "dark", flat=((.4, 1, 0), 1.8))
    m.marks["radius"] = [.15]
    return m


GULL = {"white": ("fffdf0", "d8d3c4"), "grey": ("a9b5bd", "7d8893"), "dark": ("44414b", "2f2c36"), "beak": YELLOW, "red": RED}


def _gull_body(m, flying):
    tip = 0 if flying else 14
    with m.put((0, 0 if flying else .155, 0), turn=(tip, 0, 0)):
        m.ball((0, .02, .01), (.070, .066, .135), "white", melt=.02)
        m.ball((0, .030, .115), (.046, .026, .075), "white", melt=.03)
        neck, head = ((0, .035, -.11), (0, .055, -.165)) if flying else ((0, .070, -.085), (0, .135, -.105))
        m.roll((0, .035, -.07), neck, .050, .043, "white", melt=.03)
        m.ball(head, (.046, .044, .052), "white", melt=.025)
    r = turned_(tip)
    h = r(head, 0 if flying else .155)
    m.cord([h + (0, -.004, -.042), h + (0, -.008, -.080), h + (0, -.022, -.098)], [.015, .012, .004], "beak", sides=6, per=2)
    m.bead(h + (0, -.021, -.086), (.0065, .005, .006), "red", sides=5)
    for s in (-1, 1):
        m.bead(h + (.034 * s, .012, -.026), (.0075, .0095, .009), "dark", sides=7)
    return h


def turned_(deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    return lambda p, up: np.array([p[0], up + p[1] * c - p[2] * s, p[1] * s + p[2] * c])


def gull():
    """A gull that stands: folded grey wings with black tips. Its feet are at zero."""
    m = Prop("lake_gull", GULL, cell=.010, tris=520)
    _gull_body(m, False)
    for s in (-1, 1):
        with m.put((0, .155, 0), turn=(8, 0, 0)):
            m.rope([(.062 * s, .055, -.055), (.074 * s, .045, .02), (.055 * s, .040, .12), (.022 * s, .040, .205)], [.030, .040, .030, .010], "grey", melt=.012, flat=((1, .2, 0), 2.0))
            m.cord([(.050 * s, .046, .125), (.026 * s, .044, .20), (.004 * s, .040, .262)], [.020, .014, .004], "dark", sides=5, per=2)
        m.cord([(.026 * s, .11, .01), (.028 * s, .055, .018), (.028 * s, .006, .004)], .0062, "beak", sides=5, per=1)
        m.poly([(.028 * s, .007, .014), (.028 * s - .026, .004, -.040), (.028 * s, .004, -.050), (.028 * s + .026, .004, -.040)], [(0, 1, 2), (0, 2, 3)], "beak", away=(.028 * s, -1, 0))
    m.marks["radius"] = [.15]
    return m


def gull_fly():
    m = Prop("lake_gull_fly", GULL, cell=.010, tris=420)
    _gull_body(m, True)
    m.thin([(0, .032, .10), (-.030, .030, .13), (-.062, .028, .225), (0, .030, .240), (.062, .028, .225), (.030, .030, .13)], [(0, 1, 2, 3), (0, 3, 4, 5)], "white")
    m.marks["radius"] = [.2]
    return m


def gull_wing(s):
    """One wing: zero is its shoulder, it reaches .42 m out; bent at the wrist, black at the tip."""
    m = Prop("lake_gull_wing_" + ("r" if s > 0 else "l"), GULL)
    lead = [(0, .008, -.055), (.10, .024, -.080), (.20, .030, -.085), (.30, .022, -.045), (.38, .010, .010), (.445, .0, .070)]
    back = [(0, .000, .060), (.10, .012, .062), (.20, .016, .050), (.29, .012, .062), (.355, .006, .080), (.42, -.002, .092)]
    points = [np.array(p) * (s, 1, 1) for p in lead + back]
    n = len(lead)
    faces = [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)]
    m.thin(points, faces, ["grey", "grey", "grey", "grey", "dark"], apart=.008)
    m.cord([np.array(p) * (s, 1, 1) for p in lead], [.012, .011, .010, .008, .005, .002], "white", sides=4, per=1)
    m.marks["radius"] = [.2]
    return m


MODELS.update({
    "prop_lake_seal_rock": seal_rock,
    "prop_lake_seal": seal,
    "prop_lake_seal_head": seal_head,
    "prop_lake_seal_fin": seal_fin,
    "prop_lake_gull": gull,
    "prop_lake_gull_fly": gull_fly,
    "prop_lake_gull_wing_l": lambda: gull_wing(-1),
    "prop_lake_gull_wing_r": lambda: gull_wing(1),
})


def lily(size, seed, flower=None):
    """A big lily pad to hop on, `size` metres to its rim: its edge turned up a little and torn in places, a deep notch, pale veins,
    and perhaps a flower in bloom. Zero is the water under it."""
    paints = {"leaf": ("5aa86e", "3f8757"), "deep": ("4a955f", "34774a"), "vein": ("8cc98a", "62a26c"), "rim": ("a9c777", "7f9f55"), "under": ("9a5f5f", "6f4148")}
    if flower:
        paints.update({"petal": flower, "petal2": (flower[1], flower[1]), "heart": YELLOW})
    m = Prop("lake_lily_%d" % seed, paints, seed=seed)
    n, rings = 34, (.0, .30, .62, .90, 1.0)
    notch = .19
    rng = np.random.default_rng(seed)
    wob = [rng.uniform(-.5, .5) for _ in range(4)]

    def at(a, r):
        edge = 1 + .035 * np.sin(3 * a + wob[0] * 6) + .022 * np.sin(5 * a + wob[1] * 6)
        q = r * size * (1 + (edge - 1) * r)
        y = .052 + .012 * np.cos(a * 9) * r + (.050 * max(0, (r - .86) / .14) ** 1.5) * (1 + .5 * np.sin(4 * a + wob[2] * 6)) - .010 * np.sin(np.pi * min(r / .9, 1))
        return (np.sin(a) * q, y, -np.cos(a) * q)
    angles = [notch + (2 * np.pi - 2 * notch) * i / n for i in range(n + 1)]
    points, faces, names = [], [], []
    for j, r in enumerate(rings):
        for i, a in enumerate(angles):
            aa = np.pi + (a - np.pi) * (1 if r > .5 else (1 + (notch * .5 / np.pi) * (1 - r / .5)))
            points.append(at(aa, r))
    k = n + 1
    for j in range(len(rings) - 1):
        for i in range(n):
            faces.append((j * k + i, j * k + i + 1, (j + 1) * k + i + 1, (j + 1) * k + i))
            names.append("rim" if j == 3 else ("deep" if (i // 2) % 2 and j > 0 else "leaf"))
    m.poly(points, faces, names, crease=70, away=(0, -40, 0))
    skirt = [at(a, 1.0) for a in angles]
    m.poly(skirt + [(p[0] * .985, .0, p[2] * .985) for p in skirt], [(i, i + 1, k + i + 1, k + i) for i in range(n)], "under", crease=70, away=(0, .03, 0))
    for v in range(9):
        a = notch + .12 + (2 * np.pi - 2 * notch - .24) * v / 8
        line = [np.array(at(a, r)) + (0, .003, 0) for r in (.05, .32, .60, .88)]
        m.ribbon(line, .030 * size, "vein", lift=.004)
    if flower:
        with m.put((size * .36, .062, size * .30)):
            for ring_, (many, long, up_, wide) in enumerate(((8, .20, .055, .085), (7, .165, .115, .075), (5, .11, .150, .06))):
                for i in range(many):
                    a = (i + .5 * ring_) / many * 2 * np.pi
                    d = np.array([np.sin(a), 0, np.cos(a)])
                    s_ = np.array([d[2], 0, -d[0]])
                    root, mid, tip = d * .02 + (0, .02, 0), d * long * .62 + (0, .02 + up_ * .45, 0), d * long + (0, .02 + up_, 0)
                    m.thin([root, mid - s_ * wide * .5, tip, mid + s_ * wide * .5], [(0, 1, 2, 3)], "petal" if (i + ring_) % 3 else "petal2")
            m.dome((0, .03, 0), .045, .06, "heart", sides=8, rows=2)
    m.marks["radius"] = [size]
    return m


MODELS.update({
    "prop_lake_lily_1": lambda: lily(1.0, 1, PINK),
    "prop_lake_lily_2": lambda: lily(1.0, 2),
    "prop_lake_lily_3": lambda: lily(1.0, 3, WHITE),
    "prop_lake_lily_4": lambda: lily(1.0, 4),
})
