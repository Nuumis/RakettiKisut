"""The animals of the farm: pony, sheep and lamb, cow and calf, pig and piglet, goat kid.
How to make them again: see make_models.py. What moves them: scripts/critters/. The tools: animal_clay.py."""
import numpy as np

from animal_clay import Beast, Model, Part, unit
from beasts import leg
from clay import curve


def hoofed(m, s, names, joints, thick, paint, parent, hoof, melt=.05, bend=.012, split=True, flare=1.0):
    """A leg that ends in a hoof (its last joint is the foot's); hoof: half its width, its height, half its length, its paint."""
    n = leg(m, s, names, joints, thick, paint, melt, parent, bend=bend)
    x, _, z = joints[-1]
    wide, tall, long, color = hoof
    m.paw((x * s, z), wide * flare, tall, long * flare, color, "%s_%s" % (names[-1], n), toes=2 if split else 1, melt=.008)
    m.ball((x * s, tall * .42, z), (wide * 1.7, tall * 1.40, long * 2.0), color, None, how="paint")
    return n


FRONT, HIND = ["arm", "fore", "hand", "toe"], ["thigh", "shin", "foot", "claw"]


def mane(m, line, groups, count, long, thick, lean=.012):
    """Locks that lie over the neck and hang down on both sides. line: along the middle of the neck, from the head down;
    groups: where along it (0 to 1) each bone of the mane begins, and what that hangs on: mane, mane2 ...; long: from, to."""
    line = np.asarray(line, float)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    far /= far[-1]

    def on(t):
        p = np.array([np.interp(t, far, line[:, i]) for i in range(3)])
        q = np.array([np.interp(min(t + .06, 1), far, line[:, i]) - np.interp(max(t - .06, 0), far, line[:, i]) for i in range(3)])
        up = np.cross(unit(q), (1.0, 0, 0))
        return p, unit(up if up[1] > 0 else -up)
    names = ["mane" if i == 0 else "mane%d" % (i + 1) for i in range(len(groups))]
    ways = []
    for i in range(count):
        t = i / (count - 1) * .96 + .02
        c, up = on(t)
        name = [n for n, g in zip(names, groups) if t >= g[0] - .021][-1]
        top = m.on_skin(c, up) + up * thick * .15
        ways.append((name, top, None, 0))
        for s in (-1, 1):
            much = long[0] + (long[1] - long[0]) * (.5 + .5 * np.sin(i * 2.3 + s * .9)) * (1.0 if t < .8 else .75)
            side = np.array([s, 0, 0], float)
            points = [top]
            for a in (55, 88):
                w = unit(up * np.cos(np.radians(a)) + side * np.sin(np.radians(a)))
                points.append(m.on_skin(c, w) + w * thick * .30)
            for part in (.5, 1.0):
                q = points[2] + np.array([0, -much * part * .72, lean * part * (1 + i % 2)])
                w = unit(np.array([s, .10, 0]))
                points.append(m.on_skin((0, q[1], q[2]), w) + w * thick * (.36 if part < 1 else .20))
            ways.append((name, None, points, s))
    for (t, on_), name in zip(groups, names):
        c, up = on(t)
        m.bone(name, on_, m.on_skin(c, up))
    tops = [w for w in ways if w[1] is not None]
    m.rope([w[1] for w in tops], [thick * .9] + [thick * 1.25] * (len(tops) - 2) + [thick * .5], "mane", [w[0] for w in tops], .012, per=2)
    for name, _, points, s in ways:
        if points is None:
            continue
        fat = [thick * 1.0, thick * 1.05, thick * .92, thick * .58, thick * .05]
        path = curve(np.column_stack([np.array(points), fat]), 3)
        for a, b in zip(path[:-1], path[1:]):
            m.roll(a[:3], b[:3], float(max(a[3], .001)), float(max(b[3], .001)), "mane", name, .006)


def pony():
    """A small round pony as in the north: a barrel of a body, short strong legs, a mane like a haystack. Its back is flat
    enough to sit on, at 0.62 m (the mark "seat")."""
    m = Beast("pony", cell=0.0112, tris=3300, folds=.06, paints={
        "fur": ("c97a45", "8f4f34"), "pale": ("f6dcb8", "c9a582"), "mane": ("f7e0ad", "cfa877"), "hoof": ("6b5042", "46332c"),
        "ear": ("f0c4a8", "bf8f7a"), "white": ("fff8ea", "dccab2"), "nose": ("5a3f38", "3c2925")})
    m.bone("hips", None, (0, .490, .205))
    m.bone("waist", "hips", (0, .520, .040))
    m.bone("chest", "waist", (0, .505, -.130))
    m.bone("neck", "chest", (0, .545, -.235))
    m.bone("neck2", "neck", (0, .665, -.315))
    h = Part((0, .795, -.395), 1.34, tip=-28)
    m.bone("head", "neck2", h(0, -.020, .040))
    m.bone("jaw", "head", h(0, -.046, -.010))
    # A round barrel, a broad chest, a rump like an apple.
    m.ball((0, .468, -.155), (.142, .152, .160), "fur", "chest", .08)
    m.ball((0, .462, .040), (.162, .152, .205), "fur", "waist", .08)
    m.ball((0, .478, .205), (.150, .150, .150), "fur", "hips", .08)
    m.rope([(0, .515, -.185), (0, .655, -.295), h(0, -.012, .030)], [.140, .106, .088], "fur", ["neck", "neck2", "head"], .07, per=4)
    # The head: round cheeks, a straight nose, a soft blunt muzzle.
    m.ball(h(0, .006, .002), h.r(.070, .068, .078), "fur", "head", .035)
    m.roll(h(0, .002, -.040), h(0, -.012, -.150), h.r(.056), h.r(.044), "fur", "head", .040)
    m.ball(h(0, -.016, -.176), h.r(.049, .045, .040), "pale", "head", .025)
    m.roll(h(0, -.046, -.060), h(0, -.054, -.158), h.r(.040), h.r(.029), "pale", "jaw", .016)

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.034 * s, -.030, -.012), h.r(.036, .054, .058), "fur", "head", .022)
        m.ball(h(.026 * s, -.006, -.186), h.r(.024, .026, .024), "pale", "head", .012)
        m.bone("ear_" + n, "head", h(.040 * s, .060, .036))
        hoofed(m, s, FRONT, [(.088, .430, -.165), (.098, .325, -.138), (.088, .190, -.160), (.088, .072, -.160), (.088, .036, -.170)],
               [.088, .058, .0430, .0330, .0370], "fur", "chest", (.044, .046, .052, "hoof"), split=False)
        hoofed(m, s, HIND, [(.082, .450, .190), (.112, .325, .120), (.094, .205, .248), (.094, .072, .222), (.094, .036, .210)],
               [.112, .076, .0430, .0340, .0380], "fur", "hips", (.044, .046, .052, "hoof"), split=False)
        m.ball((.082 * s, .410, .170), (.070, .110, .100), "fur", "thigh_" + n, .04)
        # White stockings with a fringe over the hooves.
        for x, z, bone, low in ((.088, -.166, "toe_", .150), (.094, .222, "claw_", .175)):
            m.ball((x * s, .055, z), (.090, low * .5, .085), "white", None, how="paint")
            m.ball((x * s, .012, z - .008), (.080, .042, .090), "hoof", None, how="paint")
            for dx, dz in ((.030, .012), (-.030, .012), (.0, .036)):
                m.tuft(((x + dx * .5) * s, .078, z + dz * .5), ((x + dx * 1.35) * s, .020, z + dz * 1.4), .026, "white", bone + n, .012)
    m.both(side)
    m.ball((0, .330, .030), (.110, .065, .200), "pale", None, how="paint")
    # A blaze down its face.
    m.roll(h(0, .062, -.040), h(0, .034, -.158), h.r(.017), h.r(.024), "white", None, how="paint")
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.038 * s, .052, .036), h(.062 * s, .132, .008), h.r(.0265), (.45 * s, -.1, -1), "fur", "ear", "ear_" + n, thick=.012, cup=.42, shape="leaf", close=.5, rim=.68, rows=6)
    # The mane: thick locks that fall to both sides, each group with a bone of its own.
    line = curve(np.array([h(0, .010, .010), h(0, -.012, .040), (0, .665, -.305), (0, .580, -.235), (0, .515, -.150)]), 6)
    mane(m, line, [(.02, "head"), (.27, "neck2"), (.52, "neck2"), (.76, "neck")], 8, (.150, .235), .036)
    m.bone("forelock", "head", h(0, .068, .010))
    for dx, to, long, low in ((.004, .008, .100, .056), (.020, .050, .066, .050), (-.018, -.046, .074, .048)):
        path = curve(np.array([(*h(dx, .072, .022), h.r(.026)), (*h((dx + to) * .5, .088, -.032), h.r(.024)), (*h(to, low, -long), h.r(.0065))]), 4)
        for p, q in zip(path[:-1], path[1:]):
            m.roll(p[:3], q[:3], float(p[3]), float(q[3]), "mane", "forelock", .008)
    # (Between two locks behind her ears the neck would look through.)
    for x in (-.060, .060):
        m.ball(h(x, .040, .092), h.r(.058, .050, .054), "mane", None, how="paint")
    # The tail: long and thick, nearly to the ground.
    tail = [(0, .590, .325), (0, .560, .392), (0, .430, .440), (0, .290, .452), (0, .150, .468), (0, .070, .500)]
    names = ["tail", "tail2", "tail3", "tail4", "tail5"]
    for i, name in enumerate(names):
        m.bone(name, "hips" if i == 0 else names[i - 1], tail[i])
    m.rope(tail, [.026, .044, .064, .062, .040, .004], "mane", names + ["tail5"], .014, per=4)
    m.tuft((.02, .270, .455), (.060, .110, .450), .036, "mane", "tail4", .012)
    m.tuft((-.02, .290, .450), (-.056, .140, .440), .034, "mane", "tail4", .012)
    m.eye(h(.0625, .012, -.046), (.86, .10, -.50), h.r(.0215), h.r(.0220), tilt=.06)
    m.line([h(.030, .004, -.214), h(.036, -.008, -.206)], .0042, way=(.35, 0, -1), end=.0024)
    m.line([h(0, -.046, -.204), h(.030, -.046, -.190), h(.046, -.040, -.150)], .0019, end=.0012, way=(.4, -.2, -.6), per=2)
    m.mark("top", h(0, .080, 0))
    m.mark("mouth", h(0, -.056, -.200))
    m.mark("seat", (0, .622, .045))
    return m


def around_neck(m, at, way, thick, paint, bone, lift=.004, count=12):
    """A collar: a ring lying on the skin round `at`, across `way`."""
    w = unit(way)
    a = unit(np.cross(w, (1.0, 0, 0)))
    b = np.cross(w, a)
    points = []
    for i in range(count):
        t = i / count * 2 * np.pi
        o = a * np.cos(t) + b * np.sin(t)
        points.append(m.on_skin(at, o) + o * (thick * .2 + lift))
    m.tube(points + points[:2], thick, paint, bone, sides=6, per=1)
    return points[0] if points[0][1] < points[count // 2][1] else points[count // 2]


def sheep(name="sheep"):
    """A cloud on four dark legs, and its lamb; "shorn": the same in summer, when the wool has been cut."""
    small, bare = name == "lamb", name == "shorn"
    m = Beast(name, cell=0.0078 if small else 0.0117, tris=3300 if not small else 2400, folds=.05, paints={
        "wool": ("fff7e8", "e6d8c9"), "face": ("5d4842", "3f302e"), "hoof": ("3b2f2d", "271f1e"), "ear": ("a97a72", "7a5552"),
        "nose": ("e6a7a0", "b77a78"), "shine": ("ffffff", "f2ece0")})
    k = .60 if small else 1.0
    up = .070 if small else 0.0                      # a lamb is all legs

    def at(x, y, z):
        return (x * k, (y + up * min(y / .30, 1.0)) * k, z * k * (.92 if small else 1.0))
    m.bone("hips", None, at(0, .420, .165))
    m.bone("waist", "hips", at(0, .450, .020))
    m.bone("chest", "waist", at(0, .435, -.125))
    m.bone("neck", "chest", at(0, .465, -.215))
    h = Part(at(0, .585, -.325) if not small else at(0, .600, -.300), 1.20 if not small else .98, tip=-20)
    m.bone("head", "neck", h(0, -.022, .040))
    m.bone("jaw", "head", h(0, -.030, -.020))
    slim = .82 if small else (.90 if bare else 1.0)
    m.ball(at(0, .420, -.125), [v * k * slim for v in (.130, .135, .140)], "wool", "chest", .06 * k)
    m.ball(at(0, .425, .020), [v * k * slim for v in (.150, .142, .175)], "wool", "waist", .06 * k)
    m.ball(at(0, .425, .160), [v * k * slim for v in (.140, .138, .130)], "wool", "hips", .06 * k)
    m.roll(at(0, .450, -.170), h(0, -.014, .026), .100 * k * (1.0 if not bare else .85), h.r(.056), "wool", ("neck", "head"), .045 * k)
    if not bare:
        # The wool: big soft curls, none like its neighbour.
        rnd = np.random.RandomState(5)
        spots = []
        for i, z in enumerate((-.235, -.165, -.085, .000, .085, .165, .245)):
            c = np.array(at(0, .425 + (.035 if z < -.2 else 0), max(min(z, .19), -.17)))
            many = 5 if i in (0, 6) else 9
            for j in range(many):
                a = (j + .5 * (i % 2)) / many * 2 * np.pi
                if np.cos(a) < -.86:
                    continue
                way = unit((np.sin(a), np.cos(a), (-.9 if i == 0 else .9) if i in (0, 6) else 0))
                p = m.on_skin(c + np.array([0, 0, 0 if i in (0, 6) else z * k - c[2]]), way)
                spots.append((p + rnd.normal(size=3) * .006 * k, (.053 + rnd.uniform(-.006, .009)) * k * (.80 if small else 1.0), "chest" if z < -.05 else ("waist" if z < .06 else "hips")))
        for p, r, bone in spots:
            m.ball(p, (r, r * .94, r), "wool", bone, .020 * k)
        # The neck, and a cap between the ears.
        for x, y, z, r in ((0, .480, -.255, .066), (.052, .470, -.240, .054), (-.052, .470, -.240, .054), (0, .400, -.262, .052)):
            m.ball(at(x, y, z), r * k, "wool", "neck", .012 * k)
        for x, y, z, r in ((0, .070, .012, .036), (.030, .060, .026, .030), (-.030, .060, .026, .030), (.013, .070, -.022, .024), (-.017, .066, -.020, .022), (0, .036, .060, .040)):
            m.ball(h(x, y, z), h.r(r), "wool", "head", .008 * k)
    else:
        m.ball(h(0, .056, .016), h.r(.030, .018, .030), "wool", "head", .016)
    # A long gentle face.
    m.ball(h(0, .004, .000), h.r(.056, .054, .062), "face", "head", .022 * k)
    m.roll(h(0, -.004, -.030), h(0, -.018, -.100 if not small else -.078), h.r(.047), h.r(.034), "face", "head", .026 * k)
    m.roll(h(0, -.030, -.034), h(0, -.040, -.090 if not small else -.070), h.r(.030), h.r(.022), "face", "jaw", .010 * k)
    snout = -.137 if not small else -.114
    m.ball(h(0, .004, -.010), h.r(.064, .058, .066), "face", None, how="paint")
    m.roll(h(0, -.004, -.050), h(0, -.024, -.100), h.r(.056), h.r(.052), "face", None, how="paint")
    m.ball(h(0, .076, .036), h.r(.070, .046, .056), "wool", None, how="paint")

    def side(s):
        n = "l" if s < 0 else "r"
        m.bone("ear_" + n, "head", h(.046 * s, .024, .020))
        t = 1.12 if small else 1.0
        hoofed(m, s, FRONT, [at(.080, .345, -.125), at(.086, .262, -.104), at(.078, .152, -.124), at(.078, .056, -.124), at(.078, .028, -.132)],
               [v * k * t for v in (.062, .044, .0290, .0245, .0270)], "face", "chest", (.031 * k * t, .034 * k * t, .038 * k * t, "hoof"), melt=.03 * k)
        hoofed(m, s, HIND, [at(.080, .355, .160), at(.096, .262, .102), at(.082, .165, .200), at(.082, .058, .176), at(.082, .028, .166)],
               [v * k * t for v in (.082, .054, .0290, .0250, .0275)], "face", "hips", (.031 * k * t, .034 * k * t, .038 * k * t, "hoof"), melt=.03 * k)
        # Woolly thighs and shoulders.
        if not bare:
            m.ball(at(.088 * s, .310, -.118), (.058 * k, .070 * k, .062 * k), "wool", "arm_" + n, .02 * k)
            m.ball(at(.100 * s, .315, .130), (.064 * k, .082 * k, .078 * k), "wool", "thigh_" + n, .02 * k)
        m.ball(at(.085 * s, .320, -.115), (.09 * k, .110 * k, .10 * k), "wool", None, how="paint")
        m.ball(at(.095 * s, .320 if not small else .350, .130 if not small else .150), (.09 * k, .120 * k, .13 * k) if not small else (.12 * k, .150 * k, .16 * k), "wool", None, how="paint")
    m.both(side)
    m.bone("tail", "hips", at(0, .480, .290))
    m.bone("tail2", "tail", at(0, .420, .335))
    if bare:
        m.rope([at(0, .470, .265), at(0, .430, .315), at(0, .365, .325)], [.026 * k, .024 * k, .012 * k], "wool", ["tail", "tail2", "tail2"], .02 * k)
    else:
        for (x, y, z), r, b in (((0, .478, .305), .044, "tail"), ((0, .425, .335), .042, "tail2"), ((0, .375, .340), .032, "tail2")):
            m.ball(at(x, y, z), r * k, "wool", b, .014 * k)
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.044 * s, .028, .020), h(.132 * s, -.004 if not small else -.018, .012), h.r(.0265), (.15 * s, -.35, -1), "face", "ear", "ear_" + n, thick=.011 * k, cup=.42, shape="leaf",
              bend=h.r(.010), close=.6, rim=.66, rows=6)
    m.eye(h(.0475, .010, -.034), (.80, .10, -.60), h.r(.0200 if not small else .0230), h.r(.0200 if not small else .0235), tilt=.04)
    m.ball(h(0, -.014, snout), h.r(.017, .012, .014), "nose", None, how="paint")
    m.line([h(.006, -.012, snout), h(.013, -.006, snout + .004)], h.r(.0018), way=(.2, 0, -1), end=h.r(.0012))
    m.line([h(0, -.018, snout), h(0, -.030, snout + .002)], h.r(.0013), way=(0, 0, -1))
    m.line([h(0, -.030, snout + .002), h(.014, -.034, snout + .016), h(.030, -.028, snout + .050)], h.r(.0013), end=h.r(.0010), way=(.5, -.3, -.5), per=2)
    m.mark("top", h(0, .100, 0))
    m.mark("mouth", h(0, -.052, snout + .020))
    return m


def cow(name="cow"):
    """The cow of the north without big horns: brown sides, and white from her forehead along the back to her tail; and her calf."""
    small = name == "calf"
    m = Beast(name, cell=0.0116 if small else 0.0190, tris=3300 if not small else 2700, folds=.07, paints={
        "fur": ("b9694a", "82452f"), "white": ("fff6e8", "dccab8"), "pink": ("f3b9a8", "c78b80"), "hoof": ("5b463e", "3d2f2b"), "horn": ("eed9b2", "bd9d76"),
        "red": ("d8343a", "9c1f2c"), "gold": ("f7c64a", "c08a2c")})
    k = .60 if small else 1.0
    fat = .86 if small else 1.0
    up = .10 if small else 0.0

    def at(x, y, z):
        return (x * k * (.92 if small else 1.0), (y + up * min(y / .45, 1.0)) * k, z * k * (.84 if small else 1.0))

    def big(*v):
        return tuple(a * k * fat for a in v)
    m.bone("hips", None, at(0, .760, .330))
    m.bone("waist", "hips", at(0, .790, .050))
    m.bone("chest", "waist", at(0, .770, -.260))
    m.bone("neck", "chest", at(0, .800, -.420))
    m.bone("neck2", "neck", at(0, .880, -.520))
    h = Part(at(0, 1.000, -.640) if not small else at(0, .990, -.590), 1.62 if not small else 1.22, tip=-24)
    m.bone("head", "neck2", h(0, -.020, .040))
    m.bone("jaw", "head", h(0, -.046, -.010))
    # A big calm barrel with a straight back.
    m.ball(at(0, .700, -.265), big(.208, .245, .235), "fur", "chest", .10 * k)
    m.ball(at(0, .680, .050), big(.245, .260, .300), "fur", "waist", .10 * k)
    m.ball(at(0, .735, .310), big(.200, .205, .210), "fur", "hips", .10 * k)
    m.roll(at(0, .850, -.260), at(0, .860, .330), .085 * k * fat, .080 * k * fat, "fur", ("chest", "hips"), .09 * k)
    m.rope([at(0, .770, -.360), at(0, .880, -.510), h(0, -.010, .030)], [.155 * k * fat, .120 * k * fat, .072 * h.size], "fur", ["neck", "neck2", "head"], .09 * k, per=4)
    m.ball(at(0, .640, -.440), big(.050, .125, .095), "fur", "neck", .05 * k)
    # A broad forehead, a wide soft muzzle.
    m.ball(h(0, .010, .000), h.r(.072, .064, .068), "fur", "head", .035 * h.size)
    m.roll(h(0, .000, -.036), h(0, -.018, -.122 if not small else -.092), h.r(.056), h.r(.048), "fur", "head", .035 * h.size)
    nose = -.140 if not small else -.108
    m.ball(h(0, -.020, nose), h.r(.057, .042, .034), "pink", "head", .018 * h.size)
    m.roll(h(0, -.048, -.050), h(0, -.054, nose + .010), h.r(.038), h.r(.031), "white", "jaw", .012 * h.size)

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.034 * s, -.024, -.014), h.r(.034, .046, .054), "fur", "head", .020 * h.size)
        m.bone("ear_" + n, "head", h(.062 * s, .040, .026))
        t = 1.10 if small else 1.0
        hoofed(m, s, FRONT, [at(.120, .620, -.270), at(.134, .460, -.225), at(.118, .265, -.265), at(.118, .092, -.262), at(.118, .046, -.274)],
               [v * k * t for v in (.110, .078, .0550, .0440, .0480)], "fur", "chest", (.056 * k * t, .058 * k * t, .066 * k * t, "hoof"), melt=.06 * k)
        hoofed(m, s, HIND, [at(.120, .650, .320), at(.150, .465, .215), at(.128, .290, .420), at(.128, .094, .372), at(.128, .046, .356)],
               [v * k * t for v in (.140, .096, .0540, .0440, .0490)], "fur", "hips", (.056 * k * t, .058 * k * t, .066 * k * t, "hoof"), melt=.06 * k)
        m.ball(at(.120 * s, .885, .270), .050 * k, "fur", "hips", .07 * k)
        # White socks.
        for x, z in ((.118, -.266), (.128, .378)):
            m.ball(at(x * s, .100, z), (.10 * k, .125 * k, .10 * k), "white", None, how="paint")
            m.ball(at(x * s, .012, z), (.10 * k, .062 * k * t, .12 * k), "hoof", None, how="paint")
        # Freckles along the edge of the white.
        for x, y, z, r in ((.17, .84, -.20, .022), (.20, .80, .02, .030), (.19, .83, .16, .018), (.17, .80, .30, .024), (.19, .74, -.11, .016)):
            m.dab(at(x * s, y, z), wide=r * k, paint="white") if s > 0 else None
    m.both(side)
    # White: along the back, the belly, the face and the end of the tail.
    m.roll(at(0, 1.010, -.300), at(0, 1.000, .560), .150 * k, .175 * k, "white", None, how="paint")
    m.ball(at(.03, .985, .020), (.165 * k, .150 * k, .120 * k), "white", None, how="paint")
    m.ball(at(0, .440, .020), (.200 * k, .120 * k, .360 * k), "white", None, how="paint")
    m.ball(at(0, .600, -.480), (.120 * k, .180 * k, .100 * k), "white", None, how="paint")
    m.rope([h(0, .100, .040), h(0, .066, -.050), h(0, .030, nose)], [h.r(.030), h.r(.022), h.r(.034)], "white", None, how="paint")
    m.ball(h(0, -.022, nose - .010), h.r(.066, .046, .036), "pink", None, how="paint")
    if not small:
        # The udder, on a bone of its own: it folds away when she lies down.
        m.bone("udder", "hips", (0, .520, .215))
        m.ball(at(0, .455, .215), (.112, .085, .120), "pink", "udder", .03)
        for s in (-1, 1):
            for z in (.170, .250):
                m.roll((.048 * s, .395, z), (.054 * s, .345, z), .021, .015, "pink", "udder", .012)
        m.ball((0, .420, .215), (.135, .095, .135), "pink", None, how="paint")
    # Little curls on the forehead.
    for x, y, z, r in ((0, .074, -.004, .026), (.022, .070, -.022, .019), (-.020, .068, -.026, .020), (.002, .060, -.046, .016)):
        m.ball(h(x, y, z), h.r(r), "white", "head", .006 * h.size)
    tail = [at(0, .900, .500), at(0, .850, .565), at(0, .660, .585), at(0, .480, .585), at(0, .330, .600), at(0, .235, .615)]
    names = ["tail", "tail2", "tail3", "tail4"]
    for i, name_ in enumerate(names):
        m.bone(name_, "hips" if i == 0 else names[i - 1], tail[i])
    m.rope(tail, [v * k for v in (.034, .028, .020, .022, .046, .008)], "fur", names + ["tail4", "tail4"], .02 * k, per=4)
    m.ball(at(0, .300, .600), (.10 * k, .13 * k, .10 * k), "white", None, how="paint")
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.060 * s, .040, .026), h(.158 * s, .020, .036), h.r(.034), (.12 * s, -.30, -1), "fur", "pink", "ear_" + n, thick=.015 * k, cup=.46, shape="leaf",
              bend=h.r(.012), close=.6, rim=.66, rows=7)
        if not small:
            m.tube([h(.036 * s, .060, .010), h(.062 * s, .088, .006), h(.074 * s, .120, -.012), h(.066 * s, .142, -.028)], [h.r(.0150), h.r(.0130), h.r(.0090), h.r(.0030)], "horn", "head", sides=7, per=2)
    m.eye(h(.0600, .010, -.040), (.80, .06, -.62), h.r(.0195 if not small else .0235), h.r(.0205 if not small else .0245), tilt=.05)
    m.line([h(.022, -.008, nose - .03), h(.031, -.014, nose - .028)], h.r(.0036), way=(.25, 0, -1), end=h.r(.0022))
    m.line([h(0, -.046, nose - .030), h(.030, -.046, nose - .018), h(.050, -.036, nose + .030)], h.r(.0015), end=h.r(.0010), way=(.4, -.3, -.6), per=2)
    # A bell on a red collar.
    low = around_neck(m, at(0, .860, -.480), (0, .55, -.75), .0135 * k * (1.0 if not small else 1.2), "red", "neck")
    b = np.asarray(low) + np.array([0, -.012, -.010]) * k
    m.bone("mane", "neck", tuple(b))
    r = 1.0 if not small else .55
    m.tube([b, b + (0, -.020 * r, 0), b + (0, -.055 * r, 0), b + (0, -.085 * r, 0), b + (0, -.094 * r, 0)], [.012 * r, .034 * r, .042 * r, .054 * r, .056 * r], "gold", "mane", sides=10, per=2)
    m.bead(b + (0, -.098 * r, 0), .016 * r, "hoof", "mane", sides=8)
    m.mark("top", h(0, .110, 0))
    m.mark("mouth", h(0, -.062, nose))
    m.mark("bell", tuple(b))
    return m


def pig(name="pig"):
    """Round, pink and pleased, with ears that fall over its eyes and a tail like a spring; and the piglet."""
    small = name == "piglet"
    m = Beast(name, cell=0.0060 if small else 0.0110, tris=2100 if small else 2450, folds=.05, paints={
        "fur": ("f6b8ae", "cf8680"), "snout": ("ee9591", "bf6468"), "hoof": ("8d5f58", "643f3f"), "ear": ("ef9f9a", "c2716f"), "spot": ("6d5a5e", "4a3c43"), "shine": ("fff1ea", "f6d8cd")})
    k = .44 if small else 1.0

    def at(x, y, z):
        return (x * k, y * k * (1.06 if small else 1.0), z * k * (.86 if small else 1.0))

    def r(*v):
        return v[0] * k if len(v) == 1 else tuple(a * k for a in v)
    m.bone("hips", None, at(0, .300, .200))
    m.bone("waist", "hips", at(0, .330, .030))
    m.bone("chest", "waist", at(0, .315, -.145))
    m.bone("neck", "chest", at(0, .325, -.225))
    h = Part(at(0, .378, -.365) if not small else at(0, .400, -.345), 1.34 if not small else .76, tip=-8)
    m.bone("head", "neck", h(0, -.020, .050))
    m.bone("jaw", "head", h(0, -.045, -.020))
    m.ball(at(0, .312, -.150), r(.150, .158, .160), "fur", "chest", r(.07))
    m.ball(at(0, .305, .030), r(.172, .172, .205), "fur", "waist", r(.07))
    m.ball(at(0, .318, .195), r(.158, .165, .155), "fur", "hips", r(.07))
    m.roll(at(0, .330, -.190), h(0, -.010, .020), r(.118), h.r(.072), "fur", ("neck", "head"), r(.05))
    m.ball(h(0, .002, .000), h.r(.082, .078, .080), "fur", "head", h.r(.03))
    end = -.128 if not small else -.106
    m.roll(h(0, -.012, -.040), h(0, -.010, end + .012), h.r(.052), h.r(.037), "fur", "head", h.r(.030))
    m.ball(h(0, -.006, end), h.r(.047, .042, .0135), "snout", "head", h.r(.006))
    m.ball(h(0, -.006, end - .003), h.r(.054, .050, .015), "snout", None, how="paint")
    m.roll(h(0, -.048, -.036), h(0, -.044, end + .034), h.r(.032), h.r(.021), "fur", "jaw", h.r(.010))

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.040 * s, -.024, -.020), h.r(.044, .046, .050), "fur", "head", h.r(.022))
        m.bone("ear_" + n, "head", h(.046 * s, .062, .014))
        hoofed(m, s, FRONT, [at(.092, .235, -.160), at(.108, .165, -.140), at(.098, .095, -.158), at(.098, .050, -.156), at(.098, .026, -.162)],
               r(.074, .052, .0385, .0310, .0330), "fur", "chest", (*r(.035, .030, .040), "hoof"), melt=r(.045), bend=r(.012))
        hoofed(m, s, HIND, [at(.092, .245, .190), at(.116, .165, .130), at(.104, .104, .212), at(.104, .052, .190), at(.104, .026, .182)],
               r(.094, .060, .0385, .0320, .0340), "fur", "hips", (*r(.035, .030, .040), "hoof"), melt=r(.045), bend=r(.012))
    m.both(side)
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.046 * s, .062, .012), h(.128 * s, .030, -.050) if not small else h(.132 * s, .098, -.020), h.r(.050), (-.25 * s, -.75, .45) if not small else (.1 * s, -.55, -1), "ear" if not small else "fur", "ear", "ear_" + n,
              thick=h.r(.012), cup=.30, shape="point", bend=h.r(.022 if not small else -.010), rim=.72, rows=7)
    # The tail: one turn and a half.
    points = [at(0, .400, .335)]
    for i in range(8):
        a = i / 7 * 3 * np.pi
        points.append(at(np.sin(a) * .030, .410 + (1 - np.cos(a)) * .024, .352 + i * .0085))
    m.bone("tail", "hips", points[0])
    m.bone("tail2", "tail", points[4])
    m.tube(points, r(.016, .015, .0145, .014, .0135, .013, .012, .010, .006), "fur", "tail", sides=6, per=2)
    m.eye(h(.0600, .020, -.040), (.72, .08, -.69), h.r(.0165 if not small else .0200), h.r(.0175 if not small else .0215), tilt=.03)
    m.line([h(.0155, .003, end - .013), h(.0165, -.013, end - .013)], h.r(.0052), way=(0, 0, -1), end=h.r(.0056))
    m.line([h(0, -.050, end + .012), h(.024, -.048, end + .026), h(.050, -.030, end + .070), h(.056, -.018, end + .080)], h.r(.0016), end=h.r(.0010), way=(.5, -.4, -.5), per=2)
    for x, y, z, w in ((.150, .380, .060, .040), (.128, .430, .098, .030), (.120, .400, -.150, .034), (.150, .300, .210, .036), (.090, .455, -.050, .026)):
        m.dab(at(x, y, z), wide=r(w), paint="spot")
    m.mark("top", h(0, .092, 0))
    m.mark("mouth", h(0, -.052, end + .010))
    return m


def goat():
    """A goat kid: springs for legs, two little horns, and always an idea."""
    m = Beast("goat", cell=0.0076, tris=2600, folds=.045, paints={
        "fur": ("fbf3e6", "d5c5b6"), "patch": ("b5794f", "80503a"), "hoof": ("4d3d38", "332826"), "ear": ("f3c4b4", "c78f84"), "horn": ("cbb090", "957a62"), "nose": ("d98f88", "a7605f")})
    m.bone("hips", None, (0, .345, .135))
    m.bone("waist", "hips", (0, .362, .015))
    m.bone("chest", "waist", (0, .350, -.105))
    m.bone("neck", "chest", (0, .378, -.185))
    h = Part((0, .535, -.262), 1.16, tip=-14)
    m.bone("head", "neck", h(0, -.030, .022))
    m.bone("jaw", "head", h(0, -.036, -.018))
    m.ball((0, .338, -.115), (.082, .098, .110), "fur", "chest", .045)
    m.ball((0, .340, .015), (.090, .094, .130), "fur", "waist", .045)
    m.ball((0, .345, .130), (.088, .094, .095), "fur", "hips", .045)
    m.roll((0, .370, -.150), h(0, -.018, .014), .070, .050, "fur", ("neck", "head"), .045)
    m.ball(h(0, .004, .000), h.r(.062, .058, .066), "fur", "head", .025)
    m.roll(h(0, -.006, -.034), h(0, -.018, -.094), h.r(.045), h.r(.032), "fur", "head", .026)
    m.roll(h(0, -.034, -.034), h(0, -.038, -.084), h.r(.028), h.r(.020), "fur", "jaw", .010)
    m.ball(h(0, -.010, -.124), h.r(.0165, .0110, .0100), "nose", None, how="paint")
    m.tuft(h(0, -.050, -.070), h(0, -.092, -.076), h.r(.014), "fur", "jaw", .008)

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.028 * s, -.020, -.018), h.r(.030, .034, .042), "fur", "head", .016)
        m.bone("ear_" + n, "head", h(.050 * s, .020, .018))
        hoofed(m, s, FRONT, [(.054, .292, -.115), (.061, .216, -.092), (.055, .126, -.112), (.055, .046, -.112), (.055, .022, -.119)],
               [.046, .032, .0225, .0185, .0205], "fur", "chest", (.0235, .026, .029, "hoof"), melt=.03, bend=.009)
        hoofed(m, s, HIND, [(.055, .310, .130), (.070, .216, .075), (.058, .138, .168), (.058, .047, .148), (.058, .022, .140)],
               [.062, .039, .0225, .0190, .0210], "fur", "hips", (.0235, .026, .029, "hoof"), melt=.03, bend=.009)
    m.both(side)
    # A brown saddle, a brown cap round the eyes, brown knees.
    m.ball((.02, .420, .070), (.115, .100, .095), "patch", None, how="paint")
    m.ball((-.03, .425, -.120), (.085, .085, .070), "patch", None, how="paint")
    for s in (-1, 1):
        m.ball(h(.060 * s, .024, -.008), h.r(.036, .052, .052), "patch", None, how="paint")
        m.ball((.055 * s, .126, -.112), (.04, .042, .04), "patch", None, how="paint")
    m.bone("tail", "hips", (0, .418, .205))
    m.bone("tail2", "tail", (0, .450, .238))
    m.rope([(0, .405, .195), (0, .445, .232), (0, .492, .240)], [.024, .026, .007], "fur", ["tail", "tail2", "tail2"], .015, per=3)
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.048 * s, .024, .018), h(.142 * s, .006, .012), h.r(.0265), (.15 * s, -.30, -1), "patch", "ear", "ear_" + n, thick=.010, cup=.42, shape="leaf", bend=h.r(.010), close=.6, rim=.66, rows=6)
        m.tube([h(.021 * s, .050, .004), h(.027 * s, .076, .016), h(.035 * s, .090, .042)], [h.r(.0130), h.r(.0105), h.r(.0045)], "horn", "head", sides=6, per=2)
    m.eye(h(.0500, .010, -.038), (.80, .08, -.60), h.r(.0215), h.r(.0215), tilt=.04)
    m.line([h(0, -.016, -.130), h(0, -.030, -.126)], h.r(.0013), way=(0, 0, -1))
    m.line([h(0, -.030, -.126), h(.014, -.034, -.110), h(.028, -.026, -.074)], h.r(.0013), end=h.r(.0010), way=(.5, -.3, -.5), per=2)
    m.mark("top", h(0, .080, 0))
    m.mark("mouth", h(0, -.054, -.100))
    return m


MODELS = {"pony": pony, "sheep": sheep, "lamb": lambda: sheep("lamb"), "shorn": lambda: sheep("shorn"), "cow": cow, "calf": lambda: cow("calf"),
          "pig": pig, "piglet": lambda: pig("piglet"), "goat": goat}
