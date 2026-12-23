"""The wild animals with four legs: fox, rabbit, deer, hedgehog, squirrel, capybara, monkey, bear cub, badger, mouse.
How to make them again: see make_models.py. What moves them: scripts/critters/. The tools: animal_clay.py."""
from animal_clay import Beast, Model, Part


def leg(m, s, names, joints, thick, paint, melt=0.02, parent="chest", bend=0.008):
    """The bones of a leg and the rolls round them. joints: the places of the right one's joints from the top down, the last
    is where the foot is; names: its bones without the ending; thick: how thick it is at each joint."""
    n = "l" if s < 0 else "r"
    at = [(p[0] * s, p[1], p[2]) for p in joints]
    before = parent
    for i, name in enumerate(names):
        before = m.bone("%s_%s" % (name, n), before, at[i])
    for i in range(len(at) - 1):
        who = "%s_%s" % (names[min(i, len(names) - 1)], n)
        m.roll(at[i], at[i + 1], thick[i], thick[i + 1], paint[i] if isinstance(paint, (list, tuple)) else paint, who, melt if i == 0 else bend)
    return n


def fox():
    m = Beast("fox", cell=0.0085, tris=2700, paints={
        "fur": ("e8833c", "b4572b"), "white": ("fffbe8", "d9caa4"), "sock": ("5b3a2e", "3b2520"), "ear": ("f3d9b8", "c9a07e"),
        "nose": ("33201b", "1f1310"), "shine": ("ffffff", "f2ece0")})
    m.bone("hips", None, (0, .355, .165))
    m.bone("waist", "hips", (0, .378, .045))
    m.bone("chest", "waist", (0, .368, -.080))
    m.bone("neck", "chest", (0, .400, -.165))
    h = Part((0, .580, -.262), 1.24)
    m.bone("head", "neck", h(0, -.036, .026))
    m.bone("jaw", "head", h(0, -.040, -.037))
    # The body: a deep chest, a slim waist, round hips.
    m.ball((0, .350, -.090), (.078, .098, .122), "fur", "chest", .05)
    m.ball((0, .366, .040), (.064, .073, .120), "fur", "waist", .05)
    m.ball((0, .360, .160), (.074, .084, .092), "fur", "hips", .05)
    m.roll((0, .385, -.150), h(0, -.030, .030), .082, .070, "fur", ("neck", "head"), .05)
    # The ruff on its chest.
    m.ball((0, .352, -.190), (.062, .088, .052), "white", "chest", .04)
    m.tuft((0, .320, -.215), (0, .218, -.222), .042, "white", "chest", .025, bend=(0, .265, -.236))

    def ruff(s):
        m.tuft((.034 * s, .350, -.205), (.060 * s, .250, -.206), .034, "white", "chest", .020, bend=(.054 * s, .300, -.222))
        m.tuft((.050 * s, .400, -.185), (.092 * s, .318, -.180), .030, "white", "neck", .020, bend=(.080 * s, .358, -.194))
    m.both(ruff)
    # The head.
    m.ball(h(0, .010, 0), h.r(.093, .080, .086), "fur", "head", .035)
    m.roll(h(0, -.006, -.052), h(0, -.020, -.146), h.r(.046), h.r(.0215), "fur", "head", .040)
    m.roll(h(0, -.038, -.057), h(0, -.043, -.126), h.r(.030), h.r(.0145), "white", "jaw", .012)
    m.bead(h(0, -.010, -.166), h.r(.0175, .0130, .0120), "nose", "head", turn=(12, 0, 0), sides=10)
    m.bead(h(.004, -.0015, -.1735), h.r(.0045, .0024, .0026), "shine", "head", sides=6)

    def side(s):
        m.ball(h(.052 * s, -.022, -.014), h.r(.047, .043, .052), "fur", "head", .025)
        m.tuft(h(.070 * s, -.022, .000), h(.156 * s, -.060, .044), h.r(.042), "white", "head", .022, bend=h(.118 * s, -.034, .018))
        m.tuft(h(.066 * s, -.040, .002), h(.118 * s, -.108, .038), h.r(.034), "white", "head", .020, bend=h(.096 * s, -.070, .016))
        n = "l" if s < 0 else "r"
        m.bone("ear_" + n, "head", h(.054 * s, .062, .010))
        leg(m, s, ["arm", "fore", "hand"], [(.064, .325, -.140), (.069, .212, -.098), (.066, .084, -.126), (.066, .030, -.126)],
            [.050, .034, .0245, .0250], "fur", .035, "chest")
        m.bone("toe_" + n, "hand_" + n, (.066 * s, .024, -.130))
        m.paw((.066 * s, -.142), .032, .025, .041, "fur", "toe_" + n)
        leg(m, s, ["thigh", "shin", "foot"], [(.060, .345, .172), (.073, .220, .104), (.067, .122, .226), (.067, .030, .200)],
            [.066, .044, .0230, .0245], "fur", .035, "hips")
        m.ball((.055 * s, .295, .152), (.042, .072, .068), "fur", "thigh_" + n, .03)
        m.bone("claw_" + n, "foot_" + n, (.067 * s, .024, .196))
        m.paw((.067 * s, .182), .032, .025, .042, "fur", "claw_" + n)
        # Dark socks, higher on the front legs.
        m.ball((.067 * s, .052, -.136), (.060, .138, .090), "sock", None, how="paint")
        m.ball((.067 * s, .036, .200), (.060, .108, .110), "sock", None, how="paint")
        m.ball(h(.100 * s, .222, .030), h.r(.062, .070, .060), "sock", None, how="paint")
    m.both(side)
    # White: the sides of the muzzle, the brows, the throat, and the belly.
    m.ball(h(0, -.052, -.110), h.r(.062, .036, .082), "white", None, how="paint")
    m.ball((0, .470, -.262), (.075, .110, .065), "white", None, how="paint")
    m.ball((0, .262, -.020), (.034, .040, .210), "white", None, how="paint")
    m.ears = lambda: [m.ear(h(.052 * s, .046, .012), h(.104 * s, .214, .024), h.r(.052), (.34 * s, 0, -1), "fur", "ear", "ear_" + n, thick=.012, cup=.42, bend=h.r(.006))
                      for s, n in ((-1, "l"), (1, "r"))]
    # The tail: thin at its root, a big brush, and a white tip.
    tail = [(0, .385, .238), (0, .368, .300), (0, .315, .385), (0, .262, .490), (0, .246, .605), (0, .292, .715)]
    names = ["tail", "tail2", "tail3", "tail4", "tail5"]
    for i, name in enumerate(names):
        m.bone(name, "hips" if i == 0 else names[i - 1], tail[i])
    m.rope(tail, [.032, .052, .086, .098, .074, .010], "fur", names + ["tail5"], .022, per=5)
    m.tuft((0, .232, .540), (0, .196, .655), .050, "fur", "tail4", .02, bend=(0, .200, .600))
    m.tuft((0, .270, .640), (0, .338, .762), .046, "fur", "tail5", .02, bend=(0, .296, .706))
    m.shape(lambda p: (.600 + .35 * abs(p[:, 0]) - p[:, 2]) * .9, (-.2, .1, .5), (.2, .5, .9), "white", None, 0, "paint")
    m.ears()
    m.eye(h(.052, .010, -.087), (.54, .05, -.84), h.r(.0230), h.r(.0222), tilt=.10)
    # The mouth: from the nose down and back along the lips.
    m.line([h(0, -.022, -.162), h(0, -.034, -.158)], .0015, way=(0, 0, -1))
    m.line([h(0, -.034, -.158), h(.013, -.039, -.138), h(.028, -.040, -.104), h(.042, -.030, -.070)], .0015, end=.0011, way=(.5, -.35, -.4), per=2)
    m.toes((.066, -.142), .032, .025, .041)
    m.toes((.067, .182), .032, .025, .042)
    m.mark("top", h(0, .10, 0))
    m.mark("mouth", h(0, -.050, -.135))
    return m


def rabbit():
    m = Beast("rabbit", cell=0.0062, tris=2300, folds=.035, paints={
        "fur": ("c8a27c", "9a7656"), "white": ("fffaf0", "d6cbbd"), "patch": ("c8a27c", "9a7656"), "ear": ("f2b9ae", "c98a86"),
        "nose": ("d98a8c", "a85f68"), "shine": ("ffffff", "f2ece0")})
    m.bone("hips", None, (0, .118, .088))
    m.bone("waist", "hips", (0, .150, .030))
    m.bone("chest", "waist", (0, .140, -.036))
    m.bone("neck", "chest", (0, .165, -.080))
    h = Part((0, .235, -.112), 1.10)
    m.bone("head", "neck", h(0, -.030, .024))
    m.bone("jaw", "head", h(0, -.026, -.020))
    # The body: a little loaf, high and round behind.
    m.ball((0, .122, -.040), (.056, .068, .070), "fur", "chest", .035)
    m.ball((0, .142, .030), (.063, .072, .080), "fur", "waist", .035)
    m.ball((0, .130, .090), (.074, .080, .070), "fur", "hips", .035)
    m.roll((0, .150, -.060), h(0, -.020, .012), .055, .050, "fur", ("neck", "head"), .035)
    m.ball((0, .118, -.092), (.040, .046, .032), "fur", "chest", .025)
    # A cotton tail.
    m.bone("tail", "hips", (0, .140, .150))
    m.ball((0, .152, .172), (.030, .033, .028), "white", "tail", .008)
    m.ball((0, .172, .180), (.018, .018, .016), "white", "tail", .008)
    # The head: like an egg, with round cheeks and a soft double muzzle.
    m.ball(h(0, .004, .004), h.r(.055, .052, .060), "fur", "head", .022)
    m.ball(h(0, -.012, -.046), h.r(.036, .031, .034), "fur", "head", .022)
    m.ball(h(0, -.034, -.052), h.r(.017, .010, .017), "white", "jaw", .008)

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.030 * s, -.014, -.018), h.r(.030, .029, .034), "fur", "head", .016)
        m.ball(h(.0125 * s, -.021, -.069), h.r(.0155, .0128, .0135), "white", "head", .006)
        m.bone("ear_" + n, "head", h(.022 * s, .046, .014))
        m.bone("ear2_" + n, "ear_" + n, h(.034 * s, .112, .030))
        leg(m, s, ["arm", "fore", "hand"], [(.034, .112, -.062), (.040, .070, -.034), (.036, .030, -.060), (.036, .014, -.066)],
            [.028, .0185, .0135, .0135], "fur", .022, "chest")
        m.paw((.036 * s, -.072), .0165, .0135, .024, "fur", "hand_" + n, melt=.006)
        # The hind leg is folded: a round thigh and a long foot that lies on the ground.
        leg(m, s, ["thigh", "shin", "foot"], [(.046, .125, .082), (.064, .066, .026), (.058, .030, .112), (.058, .013, .050)],
            [.050, .034, .0165, .0150], "fur", .025, "hips")
        m.ball((.058 * s, .104, .062), (.036, .056, .058), "fur", "thigh_" + n, .018)
        m.bone("claw_" + n, "foot_" + n, (.058 * s, .012, .052))
        m.paw((.058 * s, .044), .0190, .0150, .036, "fur", "claw_" + n, melt=.008)
    m.both(side)
    # White: the belly, the chin, under the eyes.
    m.ball((0, .070, -.010), (.042, .030, .110), "white", None, how="paint")
    m.ball(h(0, -.030, -.070), h.r(.036, .025, .034), "white", None, how="paint")
    m.bead(h(0, -.0085, -.0815), h.r(.0074, .0054, .0050), "nose", "head", turn=(20, 0, 0), sides=8)
    # Spots for the coat that has them (the others paint them like the fur).
    for at, size in (((-.050, .160, .100), (.050, .046, .040)), ((-.062, .130, .062), (.044, .034, .040)), ((-.030, .200, .060), (.036, .030, .034)),
                     ((.058, .170, -.004), (.036, .044, .030)), ((.060, .205, .022), (.040, .030, .030)), ((.050, .120, .128), (.040, .032, .034)),
                     ((.020, .150, .158), (.030, .030, .020))):
        m.ball(at, size, "patch", None, how="paint")
    m.ball(h(.044, .010, -.026), h.r(.026, .034, .034), "patch", None, how="paint")
    m.ball(h(.030, .040, .006), h.r(.026, .026, .034), "patch", None, how="paint")
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.019 * s, .040, .014), h(.050 * s, .182, .040), h.r(.0235), (.42 * s, .1, -1), "patch" if s > 0 else "fur", "ear", "ear_" + n, bones=("ear_" + n, "ear2_" + n),
              thick=.0075, cup=.46, shape="leaf", bend=.010, close=.7, rim=.66, rows=9)
    m.eye(h(.041, .009, -.034), (.80, .06, -.60), h.r(.0150), h.r(.0152), tilt=.0)
    m.line([h(0, -.0135, -.084), h(0, -.024, -.083)], .0011, way=(0, 0, -1))
    m.line([h(0, -.024, -.083), h(.009, -.031, -.074), h(.020, -.029, -.062)], .0011, end=.0008, way=(.4, -.4, -.6), per=2)
    m.toes((.036, -.072), .0165, .0135, .024, thick=.0007)
    m.toes((.058, .044), .0190, .0150, .036, thick=.0008)
    m.mark("top", h(0, .06, 0))
    m.mark("mouth", h(0, -.040, -.072))
    return m


def deer(name="deer"):
    """The doe, the buck (a stronger neck; his antlers are a model of their own) and the fawn (all legs, eyes and ears)."""
    small, buck = name == "fawn", name == "deer"
    m = Beast(name, cell=0.0090 if small else 0.0120, tris=2600, folds=.06, paints={
        "fur": ("b9784e", "85503a"), "pale": ("fff3e2", "d8bfa4"), "hoof": ("4a352d", "2f211d"), "ear": ("f4d3bf", "c99a8a"),
        "nose": ("3a2622", "241714"), "shine": ("ffffff", "f2ece0"), "spot": ("fff3e2", "d8bfa4")})
    k = .64 if small else (1.05 if buck else 1.0)     # its size against a doe
    w = 1.0 if not small else 1.02                    # how wide it is against its size
    up = 0.0 if not small else .035                   # the legs of a fawn are longer

    def at(x, y, z):
        return (x * k * w, (y + (up if y > .5 else up * y * 2)) * k, z * k * (1.0 if not small else .86))

    def big(*v):
        return tuple(a * k for a in v)
    m.bone("hips", None, at(0, .775, .245))
    m.bone("waist", "hips", at(0, .805, .060))
    m.bone("chest", "waist", at(0, .800, -.140))
    m.bone("neck", "chest", at(0, .850, -.285))
    m.bone("neck2", "neck", at(0, .970, -.375))
    skull = (1.52 if not buck else 1.54) if not small else 1.42
    h = Part(at(0, 1.150, -.480), skull)
    snout = 1.0 if not small else .82                # how long the muzzle is
    m.bone("head", "neck2", h(0, -.045, .028))
    m.bone("jaw", "head", h(0, -.044, -.046))
    # The body: a deep chest, a slim waist, round quarters.
    m.ball(at(0, .755, -.205), big(.132, .172, .185), "fur", "chest", .07 * k)
    m.ball(at(0, .790, .020), big(.120, .138, .200), "fur", "waist", .07 * k)
    m.ball(at(0, .778, .225), big(.138, .158, .160), "fur", "hips", .07 * k)
    fat = 1.0 if not buck else 1.16
    neck = [at(0, .800, -.240), at(0, .955, -.360), h(0, -.030, .020)]
    m.rope(neck, [.122 * k * fat, .090 * k * fat, .058 * skull], "fur", ["neck", "neck2", "head"], .07 * k, per=4)
    if buck:
        m.ball(at(0, .800, -.330), big(.075, .110, .060), "fur", "neck", .05)
        m.tuft(at(0, .880, -.385), at(0, .700, -.400), .050, "fur", "neck", .03, bend=at(0, .790, -.420))
    # The head: a fine muzzle, a dark wet nose, a pale chin.
    m.ball(h(0, .004, .002), h.r(.080, .074, .088), "fur", "head", .035)
    m.roll(h(0, -.008, -.050), h(0, -.040, -.148 * snout), h.r(.056), h.r(.0335), "fur", "head", .040)
    m.roll(h(0, -.050, -.050), h(0, -.066, -.132 * snout), h.r(.034), h.r(.0205), "pale", "jaw", .014)
    m.ball(h(0, -.026, -.166 * snout), h.r(.0255, .0185, .0165), "nose", "head", .006, (18, 0, 0))
    m.shine(h(.007, -.018, -.166 * snout), h.r(.0062))
    m.bone("tail", "hips", at(0, .850, .365))
    m.bone("tail2", "tail", at(0, .815, .425))
    m.rope([at(0, .850, .350), at(0, .820, .415), at(0, .735, .450)], [.034 * k, .040 * k, .012 * k], "fur", ["tail", "tail2", "tail2"], .02, per=4)

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.034 * s, -.024, -.026), h.r(.040, .044, .056), "fur", "head", .022)
        m.bone("ear_" + n, "head", h(.050 * s, .046, .030))
        front = [(.076, .700, -.232), (.084, .530, -.168), (.079, .310, -.204), (.079, .072, -.212), (.079, .034, -.224)]
        hind = [(.076, .735, .228), (.096, .540, .122), (.083, .340, .316), (.083, .074, .272), (.083, .034, .260)]
        slim = 1.0 if not small else 1.10
        leg(m, s, ["arm", "fore", "hand", "toe"], [at(*p) for p in front], [.074 * k, .042 * k, .0275 * k * slim, .0225 * k * slim, .0235 * k * slim], "fur", .05 * k, "chest", bend=.012)
        leg(m, s, ["thigh", "shin", "foot", "claw"], [at(*p) for p in hind], [.098 * k, .056 * k, .0285 * k * slim, .0235 * k * slim, .0240 * k * slim], "fur", .05 * k, "hips", bend=.012)
        m.ball(at(.074 * s, .660, .190), big(.066, .130, .105), "fur", "thigh_" + n, .04 * k)
        for z, bone in ((-.234, "toe_"), (.250, "claw_")):
            x, _, zz = at((.079 if z < 0 else .083) * s, 0, z)
            tall = .030 * k * slim
            m.paw((x, zz), .031 * k * slim, tall, .041 * k * slim, "hoof", bone + n, toes=2, melt=.008)
            m.ball((x, tall * .5, zz), (.05 * k, tall * 1.45, .08 * k), "hoof", None, how="paint")
    m.both(side)
    # Pale: the belly, the throat, round the nose, the seat and the underside of the tail.
    m.ball(at(0, .615, .000), big(.085, .070, .300), "pale", None, how="paint")
    m.ball(at(0, .890, -.440), big(.052, .140, .080), "pale", None, how="paint")
    m.ball(h(0, -.058, -.140 * snout), h.r(.040, .030, .052), "pale", None, how="paint")
    m.ball(at(0, .745, .400), big(.090, .105, .070), "pale", None, how="paint")
    m.ball(h(0, -.026, -.172 * snout), h.r(.029, .020, .020), "nose", None, how="paint")
    for s, n in ((-1, "l"), (1, "r")):
        long = 1.0 if not small else 1.05
        m.ear(h(.046 * s, .036, .024), h(.180 * s * long, .108 * long, .058), h.r(.044), (.25 * s, -.1, -1), "fur", "ear", "ear_" + n, thick=.012 * k, cup=.42, shape="leaf",
              bend=h.r(.012), close=.6, rim=.70, rows=8)
    m.eye(h(.062, .006, -.050), (.70, .08, -.71), h.r(.0262 if not small else .0305), h.r(.0264 if not small else .0310), tilt=.04)
    m.line([h(0, -.042, -.178 * snout), h(0, -.054, -.172 * snout)], .0019, way=(0, 0, -1))
    m.line([h(0, -.054, -.172 * snout), h(.014, -.058, -.154 * snout), h(.030, -.052, -.112 * snout)], .0019, end=.0013, way=(.5, -.3, -.4), per=2)
    if small or buck or name == "doe":
        # The spots of a fawn; others may have them too.
        rows = [(.030, .905, (-.22, -.10, .02, .14, .26)), (.085, .860, (-.16, -.04, .08, .20, .31)), (.120, .795, (-.10, .02, .14, .26))]
        for x, y, zs in rows:
            for i, z in enumerate(zs):
                m.dab(at(x, y, z), wide=(.0170 + .0035 * ((i * 2 + int(x * 100)) % 3 - 1)) * k, paint="spot")
    m.mark("top", h(0, .080, 0))
    m.mark("mouth", h(0, -.078, -.140 * snout))
    m.mark("crown", h(0, .062, -.004))
    return m


def antlers():
    """The buck's: they stand on the mark "crown" of his head."""
    m = Model("antlers", tris=900, paints={"horn": ("e9d3ae", "b2906a")})
    for s in (-1, 1):
        beam = [(.036 * s, -.03, .01), (.075 * s, .09, .055), (.170 * s, .22, .090), (.245 * s, .38, .060), (.225 * s, .53, -.030)]
        m.tube(beam, [.020, .0185, .0165, .0130, .0050], "horn", sides=7, per=4)
        for a, b, c in (((.056 * s, .045, .035), (.074 * s, .100, -.055), (.070 * s, .185, -.105)), ((.150 * s, .195, .086), (.165 * s, .290, .000), (.140 * s, .385, -.050)),
                        ((.232 * s, .325, .076), (.310 * s, .390, .085), (.360 * s, .490, .055)), ((.246 * s, .400, .050), (.300 * s, .490, .000), (.315 * s, .590, -.045))):
            m.tube([a, b, c], [.0135, .0110, .0040], "horn", sides=6, per=3)
        m.bead((.036 * s, -.012, .012), (.030, .014, .030), "horn", sides=8)
    return m


def hedgehog():
    m = Beast("hedgehog", cell=0.0056, tris=1500, folds=.03, paints={
        "fur": ("f0d2a4", "c39d72"), "spine": ("6a4a38", "46302a"), "tip": ("f2dcb8", "c8a682"), "ear": ("eab49a", "c08674"),
        "nose": ("33201b", "1f1310"), "shine": ("ffffff", "f2ece0")})
    m.bone("hips", None, (0, .088, .062))
    m.bone("waist", "hips", (0, .100, .016))
    m.bone("chest", "waist", (0, .094, -.030))
    m.bone("neck", "chest", (0, .090, -.066))
    h = Part((0, .092, -.106), 1.0)
    m.bone("head", "neck", h(0, .002, .024))
    m.bone("jaw", "head", h(0, -.014, -.010))
    # The pale little body under the dome.
    m.ball((0, .076, -.044), (.062, .052, .058), "fur", "chest", .03)
    m.ball((0, .078, .010), (.074, .056, .070), "fur", "waist", .03)
    m.ball((0, .078, .062), (.068, .056, .052), "fur", "hips", .03)
    m.ball((0, .110, -.038), (.080, .070, .062), "spine", "chest", .03)
    m.ball((0, .118, .014), (.091, .080, .076), "spine", "waist", .03)
    m.ball((0, .108, .066), (.081, .072, .058), "spine", "hips", .03)
    # The face: a pointed nose that sniffs upward.
    m.ball(h(0, .002, .000), (.051, .046, .046), "fur", "head", .02)
    m.ball(h(0, .030, .022), (.056, .036, .032), "spine", "head", .016)
    m.roll(h(0, -.004, -.028), h(0, -.004, -.074), .031, .0105, "fur", "head", .022)
    m.roll(h(0, -.017, -.022), h(0, -.016, -.056), .018, .0075, "fur", "jaw", .008)
    m.ball(h(0, .0015, -.083), (.0098, .0086, .0088), "nose", "head", .003)
    m.shine(h(.002, .006, -.083), .0030)

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.026 * s, -.010, -.014), (.026, .025, .026), "fur", "head", .014)
        m.bone("ear_" + n, "head", h(.038 * s, .026, -.006))
        leg(m, s, ["arm", "fore", "hand"], [(.046, .062, -.060), (.053, .041, -.046), (.051, .018, -.060), (.051, .012, -.062)], [.026, .0175, .0125, .0125], "fur", .02, "chest", bend=.006)
        m.paw((.051 * s, -.067), .0145, .0115, .021, "fur", "hand_" + n, melt=.005)
        leg(m, s, ["thigh", "shin", "foot"], [(.046, .066, .058), (.060, .044, .038), (.054, .018, .066), (.054, .012, .062)], [.031, .0195, .0130, .0130], "fur", .02, "hips", bend=.006)
        m.paw((.054 * s, .056), .0155, .0115, .025, "fur", "foot_" + n, melt=.005)
    m.both(side)
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.034 * s, .024, -.008), h(.055 * s, .050, -.002), .0165, (.45 * s, 0, -1), "fur", "ear", "ear_" + n, thick=.006, cup=.38, shape="round", rim=.72, rows=5)
    m.bone("tail", "hips", (0, .080, .118))
    m.eye(h(.030, .011, -.030), (.56, .12, -.82), .0118, .0126)
    m.line([h(0, -.0075, -.080), h(0, -.0125, -.076)], .0008, way=(0, 0, -1))
    m.line([h(0, -.0125, -.076), h(.008, -.0145, -.064), h(.019, -.011, -.046)], .0008, end=.0006, way=(.5, -.35, -.4), per=2)

    def spiny(p, n):
        # Not on the face, and not on the belly.
        dome = min(float(l.far(p[None])[0]) for l in m.lumps if l.how == "add" and l.paint == "spine")
        skin = min(float(l.far(p[None])[0]) for l in m.lumps if l.how == "add" and l.paint == "fur")
        return dome < skin - .002 and p[1] > .058
    m.quills(520, (0, .100, .010), spiny, .0285, .0062, "spine", "tip", lean=(0, .10, .75))
    m.quills(90, h(0, .012, .012), lambda p, n: spiny(p, n) and p[2] < -.070, .0220, .0052, "spine", "tip", lean=(0, .5, .55))
    m.mark("top", h(0, .066, 0))
    m.mark("mouth", h(0, -.020, -.070))
    return m


def capybara():
    m = Beast("capybara", cell=0.0110, tris=2300, folds=.05, paints={
        "fur": ("b08057", "80593c"), "dark": ("7d5640", "573a2d"), "pale": ("d3a878", "a37a56"), "nose": ("40291f", "2a1b16"),
        "orange": ("ffa53e", "d8742a"), "leaf": ("6fb35a", "467f47"), "shine": ("fff0cc", "f4d79a")})
    m.bone("hips", None, (0, .270, .205))
    m.bone("waist", "hips", (0, .305, .060))
    m.bone("chest", "waist", (0, .295, -.115))
    m.bone("neck", "chest", (0, .320, -.205))
    h = Part((0, .420, -.350), 1.26)
    m.bone("head", "neck", h(0, -.022, .058))
    m.bone("jaw", "head", h(0, -.050, -.010))
    # A barrel with a big blunt head.
    m.ball((0, .275, -.120), (.134, .142, .155), "fur", "chest", .06)
    m.ball((0, .284, .060), (.152, .150, .195), "fur", "waist", .06)
    m.ball((0, .272, .210), (.146, .150, .130), "fur", "hips", .06)
    m.roll((0, .310, -.160), h(0, -.014, .030), .126, .098, "fur", ("neck", "head"), .06)
    m.ball(h(0, .004, .004), h.r(.084, .076, .096), "fur", "head", .035)
    m.slab(h(0, -.014, -.088), h.r(.112, .122, .122), "fur", "head", .030, soft=h.r(.040))
    m.slab(h(0, -.050, -.072), h.r(.088, .062, .112), "pale", "jaw", .014, soft=h.r(.028))
    m.ball(h(0, .030, -.145), h.r(.044, .024, .026), "nose", None, how="paint")
    m.ball(h(0, .052, -.070), h.r(.048, .030, .080), "dark", None, how="paint")
    m.ball((0, .118, .040), (.110, .050, .270), "pale", None, how="paint")

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.048 * s, -.022, -.024), h.r(.042, .050, .060), "fur", "head", .025)
        m.bone("ear_" + n, "head", h(.056 * s, .062, .040))
        leg(m, s, ["arm", "fore", "hand"], [(.086, .222, -.158), (.098, .136, -.126), (.092, .052, -.150), (.092, .034, -.154)], [.072, .050, .0370, .0355], "fur", .045, "chest", bend=.014)
        m.paw((.092 * s, -.168), .040, .027, .050, "dark", "hand_" + n, toes=3)
        leg(m, s, ["thigh", "shin", "foot"], [(.086, .226, .205), (.114, .140, .132), (.098, .054, .226), (.098, .034, .218)], [.094, .060, .0380, .0360], "fur", .045, "hips", bend=.014)
        m.paw((.098 * s, .202), .040, .027, .056, "dark", "foot_" + n, toes=3)
        m.ball((.093 * s, .024, -.158), (.060, .046, .075), "dark", None, how="paint")
        m.ball((.098 * s, .024, .209), (.060, .046, .080), "dark", None, how="paint")
    m.both(side)
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.050 * s, .056, .042), h(.078 * s, .104, .050), h.r(.0245), (.62 * s, 0, -1), "fur", "dark", "ear_" + n, thick=.011, cup=.40, shape="round", rim=.66, rows=5)
    m.eye(h(.070, .028, -.034), (.80, .16, -.58), h.r(.0200), h.r(.0200))
    m.line([h(.020, .026, -.152), h(.026, .018, -.152)], .0038, way=(0, 0, -1), end=.0022)
    m.line([h(0, -.004, -.153), h(0, -.030, -.150)], .0014, way=(0, 0, -1))
    m.line([h(0, -.030, -.150), h(.020, -.042, -.142), h(.044, -.036, -.112), h(.056, -.026, -.080)], .0016, end=.0012, way=(.5, -.2, -.6), per=2)
    # A mandarin on its head, with its leaf: nobody knows how it stays there.
    m.bead(h(0, .104, .004), (.044, .037, .044), "orange", "head", sides=14)
    m.bead(tuple(a + b for a, b in zip(h(0, .104, .004), (.015, .024, -.024))), (.0085, .0060, .0070), "shine", "head", turn=(-40, 0, -25), sides=6)
    top = h(0, .136, .004)
    m.tube([top, (top[0] + .002, top[1] + .012, top[2] + .002)], .0035, "leaf", "head", sides=5, per=1)
    m.fin([(top[0], top[1] + .006, top[2]), (top[0] + .018, top[1] + .020, top[2] - .012), (top[0] + .042, top[1] + .018, top[2] - .010), (top[0] + .020, top[1] + .008, top[2] + .010)], "leaf", "head", thick=.004)
    m.mark("top", h(0, .076, 0))
    m.mark("mouth", h(0, -.072, -.130))
    return m


def squirrel():
    m = Beast("squirrel", cell=0.0052, tris=2300, folds=.028, paints={
        "fur": ("d0713f", "984a31"), "white": ("fff6e6", "dac6ae"), "tail": ("bd5f36", "85402b"), "ear": ("eab096", "c07f6c"),
        "nose": ("4a2822", "301a17"), "shine": ("ffffff", "f2ece0"), "dark": ("7d4029", "55291e")})
    m.bone("hips", None, (0, .088, .050))
    m.bone("waist", "hips", (0, .104, .006))
    m.bone("chest", "waist", (0, .098, -.036))
    m.bone("neck", "chest", (0, .110, -.062))
    h = Part((0, .154, -.088), 1.12)
    m.bone("head", "neck", h(0, -.020, .014))
    m.bone("jaw", "head", h(0, -.017, -.010))
    m.ball((0, .090, -.038), (.036, .042, .044), "fur", "chest", .022)
    m.ball((0, .097, .006), (.038, .043, .050), "fur", "waist", .022)
    m.ball((0, .090, .050), (.045, .049, .042), "fur", "hips", .022)
    m.roll((0, .104, -.050), h(0, -.014, .008), .034, .032, "fur", ("neck", "head"), .022)
    m.ball(h(0, .002, .002), h.r(.039, .036, .041), "fur", "head", .014)
    m.ball(h(0, -.010, -.028), h.r(.023, .019, .023), "fur", "head", .014)
    m.ball(h(0, -.020, -.026), h.r(.013, .009, .015), "white", "jaw", .005)
    m.bead(h(0, -.0055, -.0515), h.r(.0052, .0040, .0036), "nose", "head", turn=(15, 0, 0), sides=8)
    m.ball(h(0, -.020, -.034), h.r(.022, .013, .024), "white", None, how="paint")
    m.ball((0, .066, -.040), (.027, .050, .042), "white", None, how="paint")
    m.ball((0, .054, .012), (.030, .024, .070), "white", None, how="paint")

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.019 * s, -.011, -.010), h.r(.022, .021, .024), "fur", "head", .010)
        m.ball(h(.0085 * s, -.013, -.044), h.r(.0110, .0088, .0092), "white", "head", .004)
        m.bone("ear_" + n, "head", h(.019 * s, .028, .008))
        leg(m, s, ["arm", "fore", "hand"], [(.025, .082, -.050), (.033, .054, -.032), (.031, .023, -.052), (.031, .013, -.056)], [.021, .0145, .0100, .0098], "fur", .016, "chest", bend=.005)
        m.paw((.031 * s, -.060), .0120, .0100, .0185, "dark", "hand_" + n, melt=.004)
        leg(m, s, ["thigh", "shin", "foot"], [(.030, .090, .050), (.048, .054, .018), (.041, .021, .068), (.041, .011, .036)], [.036, .0225, .0118, .0108], "fur", .018, "hips", bend=.005)
        m.ball((.040 * s, .076, .036), (.026, .038, .037), "fur", "thigh_" + n, .012)
        m.bone("claw_" + n, "foot_" + n, (.041 * s, .010, .038))
        m.paw((.041 * s, .030), .0138, .0108, .0250, "dark", "claw_" + n, melt=.005)
    m.both(side)
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.017 * s, .024, .008), h(.033 * s, .066, .014), h.r(.0150), (.50 * s, 0, -1), "fur", "ear", "ear_" + n, thick=.0055, cup=.42, shape="leaf", rim=.66, rows=6)
        # The tufts on its ears.
        for dx, dz, tall in ((0, 0, 1.0), (.005, .004, .8), (-.004, .003, .75)):
            m.tube([h((.030 + dx) * s, .055, .013 + dz), h((.036 + dx * 1.6) * s, .078, .016 + dz * 1.5), h((.045 + dx * 2) * s, .055 + .046 * tall, .022 + dz * 2)],
                   [h.r(.0042), h.r(.0034), h.r(.0006)], "dark", "ear_" + n, sides=4, per=2)
    # The tail stands up behind its back like a feather, and curls over at the top.
    tail = [(0, .098, .086), (0, .106, .130), (0, .158, .164), (0, .226, .158), (0, .286, .150), (0, .316, .196)]
    names = ["tail", "tail2", "tail3", "tail4", "tail5"]
    for i, name in enumerate(names):
        m.bone(name, "hips" if i == 0 else names[i - 1], tail[i])
    m.rope(tail, [.013, .027, .046, .056, .049, .014], "tail", names + ["tail5"], .014, per=5)
    # Its long hair lies along it, and only the ends of the locks stand out.
    for y, z, long, bone in ((.150, .186, .046, "tail3"), (.205, .186, .050, "tail4")):
        m.tuft((0, y, z), (0, y + long, z + long * .62), .034, "tail", bone, .018, bend=(0, y + long * .45, z + long * .42))
        for s in (-1, 1):
            m.tuft((.022 * s, y - .010, z - .026), ((.030 + long * .62) * s, y + long * .86, z - .020), .034, "tail", bone, .018, bend=((.026 + long * .44) * s, y + long * .36, z - .024))
    m.tuft((0, .300, .168), (0, .296, .246), .036, "tail", "tail5", .016, bend=(0, .326, .214))
    # A paler stripe down the middle of it, on the side of its back.
    m.rope([(0, .150, .110), (0, .225, .106), (0, .300, .110)], [.014, .024, .020], "fur", None, how="paint")
    m.eye(h(.0285, .007, -.0215), (.74, .08, -.66), h.r(.0122), h.r(.0126))
    m.line([h(0, -.0105, -.0535), h(0, -.0165, -.052)], .0008, way=(0, 0, -1))
    m.line([h(0, -.0165, -.052), h(.007, -.0210, -.045), h(.015, -.0185, -.036)], .0008, end=.0006, way=(.4, -.4, -.6), per=2)
    m.mark("top", h(0, .040, 0))
    m.mark("mouth", h(0, -.028, -.042))
    return m


def mouse():
    z = 1.22                                         # how much bigger it is than it was drawn
    m = Beast("mouse", cell=0.0042 * z, tris=1500, folds=.018, paints={
        "fur": ("b79a85", "86695d"), "white": ("fff3e4", "dac5b3"), "ear": ("f2b5ac", "c98582"), "skin": ("f0b9a8", "c78a80"), "nose": ("d98a8c", "a85f68")})

    def p(x, y, zz):
        return (x * z, y * z, zz * z)

    def r(*v):
        return v[0] * z if len(v) == 1 else tuple(a * z for a in v)
    m.bone("hips", None, p(0, .036, .030))
    m.bone("waist", "hips", p(0, .044, .006))
    m.bone("chest", "waist", p(0, .039, -.018))
    m.bone("neck", "chest", p(0, .044, -.032))
    h = Part(p(0, .061, -.050), z * 1.06)
    m.bone("head", "neck", h(0, -.010, .010))
    m.bone("jaw", "head", h(0, -.009, -.008))
    m.ball(p(0, .036, -.020), r(.021, .023, .026), "fur", "chest", r(.013))
    m.ball(p(0, .041, .006), r(.026, .029, .032), "fur", "waist", r(.013))
    m.ball(p(0, .039, .030), r(.028, .030, .026), "fur", "hips", r(.013))
    m.roll(p(0, .042, -.026), h(0, -.006, .006), r(.021), r(.019), "fur", ("neck", "head"), r(.012))
    m.ball(h(0, .001, .001), h.r(.024, .022, .025), "fur", "head", r(.008))
    m.roll(h(0, -.004, -.014), h(0, -.0075, -.033), h.r(.0128), h.r(.0050), "fur", "head", r(.009))
    m.ball(h(0, -.0125, -.017), h.r(.0070, .0046, .0100), "white", "jaw", r(.003))
    m.bead(h(0, -.0060, -.0385), h.r(.0042, .0036, .0034), "nose", "head", sides=8)
    m.ball(p(0, .018, .000), r(.022, .016, .050), "white", None, how="paint")
    m.ball(h(0, -.0135, -.020), h.r(.010, .0070, .019), "white", None, how="paint")
    m.ball(p(0, .026, -.042), r(.015, .014, .014), "white", None, how="paint")

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.010 * s, -.006, -.006), h.r(.0130, .0125, .0140), "fur", "head", r(.006))
        m.bone("ear_" + n, "head", h(.014 * s, .013, .004))
        leg(m, s, ["arm", "fore", "hand"], [p(.013, .030, -.028), p(.0175, .020, -.020), p(.0165, .009, -.030), p(.0165, .006, -.032)], r(.0105, .0075, .0052, .0050), "fur", r(.008), "chest", bend=r(.003))
        m.paw((.0165 * s * z, -.0345 * z), r(.0064), r(.0052), r(.0098), "skin", "hand_" + n, melt=r(.002))
        leg(m, s, ["thigh", "shin", "foot"], [p(.016, .034, .028), p(.0260, .021, .012), p(.0215, .009, .034), p(.0215, .006, .028)], r(.0165, .0110, .0060, .0056), "fur", r(.009), "hips", bend=r(.003))
        m.paw((.0215 * s * z, .0245 * z), r(.0070), r(.0052), r(.0142), "skin", "foot_" + n, melt=r(.002))
    m.both(side)
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.0125 * s, .011, .004), h(.0340 * s, .0425, .0100), h.r(.0185), (.40 * s, 0, -1), "fur", "ear", "ear_" + n, thick=r(.0032), cup=.34, shape="round", rim=.76, rows=6)
    names = ["tail", "tail2", "tail3", "tail4", "tail5"]
    tail = [p(0, .030, .052), p(0, .020, .074), p(0, .012, .098), p(0, .011, .122), p(0, .017, .144), p(0, .026, .162)]
    for i, name in enumerate(names):
        m.bone(name, "hips" if i == 0 else names[i - 1], tail[i])
    m.whip(tail, r(.0052, .0040, .0034, .0028, .0023, .0010), "skin", names + ["tail5"])
    m.eye(h(.0165, .0030, -.0140), (.70, .12, -.70), h.r(.0068), h.r(.0074))
    m.line([h(0, -.0095, -.0375), h(0, -.0120, -.0350)], .0006, way=(0, 0, -1))
    m.line([h(0, -.0120, -.0350), h(.0050, -.0130, -.0290), h(.0095, -.0110, -.0210)], .0006, end=.0005, way=(.5, -.35, -.4), per=2)
    m.mark("top", h(0, .023, 0))
    m.mark("mouth", h(0, -.0150, -.0300))
    return m


def badger():
    m = Beast("badger", cell=0.0095, tris=2400, folds=.045, paints={
        "fur": ("a7a19b", "746f78"), "dark": ("453a3c", "2e2629"), "white": ("fff8ea", "d5cabf"), "ear": ("6d5a58", "4a3c3e"),
        "nose": ("2b2022", "1c1416"), "shine": ("ffffff", "f2ece0"), "claw": ("d8c6ae", "a8957f")})
    m.bone("hips", None, (0, .180, .165))
    m.bone("waist", "hips", (0, .206, .040))
    m.bone("chest", "waist", (0, .192, -.105))
    m.bone("neck", "chest", (0, .206, -.190))
    h = Part((0, .252, -.288), 1.30)
    m.bone("head", "neck", h(0, -.022, .034))
    m.bone("jaw", "head", h(0, -.030, -.024))
    # Low and wide, like a cushion that has decided to go somewhere.
    m.ball((0, .180, -.115), (.104, .101, .122), "fur", "chest", .05)
    m.ball((0, .190, .035), (.130, .116, .150), "fur", "waist", .05)
    m.ball((0, .180, .165), (.120, .110, .106), "fur", "hips", .05)
    m.roll((0, .198, -.160), h(0, -.012, .018), .096, .076, "fur", ("neck", "head"), .045)
    m.ball(h(0, .002, .004), h.r(.066, .057, .072), "white", "head", .025)
    m.roll(h(0, -.008, -.042), h(0, -.022, -.112), h.r(.041), h.r(.0215), "white", "head", .030)
    m.roll(h(0, -.030, -.040), h(0, -.038, -.094), h.r(.026), h.r(.0145), "white", "jaw", .010)
    m.ball(h(0, -.013, -.128), h.r(.0205, .0160, .0140), "nose", "head", .004)
    m.shine(h(.006, -.006, -.128), h.r(.0055))
    m.ball((0, .082, .020), (.120, .058, .300), "dark", None, how="paint")
    m.ball((0, .140, -.215), (.075, .070, .070), "dark", None, how="paint")

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.032 * s, -.014, -.012), h.r(.036, .036, .044), "white", "head", .018)
        m.bone("ear_" + n, "head", h(.044 * s, .040, .020))
        leg(m, s, ["arm", "fore", "hand"], [(.070, .148, -.135), (.084, .092, -.105), (.078, .040, -.130), (.078, .026, -.134)], [.056, .040, .0290, .0285], "dark", .035, "chest", bend=.010)
        m.paw((.078 * s, -.146), .032, .0225, .040, "dark", "hand_" + n)
        leg(m, s, ["thigh", "shin", "foot"], [(.068, .154, .160), (.094, .096, .102), (.082, .040, .178), (.082, .026, .172)], [.070, .045, .0300, .0290], "dark", .035, "hips", bend=.010)
        m.paw((.082 * s, .156), .031, .0225, .044, "dark", "foot_" + n)
        for k in (-1, 0, 1):
            # The claws it digs with.
            m.tube([((.078 + k * .017) * s, .017, -.180), ((.078 + k * .019) * s, .015, -.196), ((.078 + k * .020) * s, .003, -.207)], [.0050, .0042, .0010], "claw", "hand_" + n, sides=5, per=1)
    m.both(side)
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.040 * s, .036, .020), h(.062 * s, .068, .024), h.r(.0190), (.50 * s, 0, -1), "white", "ear", "ear_" + n, thick=.010, cup=.40, shape="round", rim=.62, rows=5)
    for name, at in (("tail", (0, .214, .262)), ("tail2", (0, .200, .310))):
        m.bone(name, "hips" if name == "tail" else "tail", at)
    m.rope([(0, .212, .245), (0, .204, .305), (0, .172, .372)], [.036, .042, .008], "fur", ["tail", "tail2", "tail2"], .02, per=5)
    # The two dark stripes over its eyes.
    m.dab(h(.015, .002, -.112), [h(.032, .016, -.062), h(.042, .034, -.012), h(.047, .044, .040), h(.046, .030, .085)], h.r(.0085), h.r(.0220), "dark")
    m.eye(h(.036, .010, -.052), (.60, .16, -.78), h.r(.0118), h.r(.0120))
    m.line([h(0, -.024, -.130), h(0, -.033, -.124)], .0014, way=(0, 0, -1))
    m.line([h(0, -.033, -.124), h(.013, -.037, -.106), h(.028, -.032, -.070)], .0014, end=.0010, way=(.5, -.35, -.4), per=2)
    m.mark("top", h(0, .056, 0))
    m.mark("mouth", h(0, -.050, -.100))
    return m


def bear():
    m = Beast("bear", cell=0.0110, tris=2600, folds=.055, paints={
        "fur": ("96633f", "68432e"), "pale": ("e3bd92", "b58c69"), "collar": ("f2dcb9", "c6a984"), "ear": ("c08a66", "8e6049"),
        "nose": ("33211c", "201412"), "shine": ("ffffff", "f2ece0"), "dark": ("6b4530", "492e23")})
    m.bone("hips", None, (0, .345, .160))
    m.bone("waist", "hips", (0, .375, .030))
    m.bone("chest", "waist", (0, .370, -.115))
    m.bone("neck", "chest", (0, .405, -.200))
    h = Part((0, .505, -.318), 1.20)
    m.bone("head", "neck", h(0, -.042, .034))
    m.bone("jaw", "head", h(0, -.046, -.040))
    # A round belly on sturdy legs, and a big head.
    m.ball((0, .358, -.120), (.132, .150, .140), "fur", "chest", .06)
    m.ball((0, .352, .025), (.144, .150, .160), "fur", "waist", .06)
    m.ball((0, .352, .155), (.146, .154, .128), "fur", "hips", .06)
    m.ball((0, .425, -.105), (.090, .085, .105), "fur", "chest", .06)
    m.roll((0, .395, -.170), h(0, -.016, .026), .128, .104, "fur", ("neck", "head"), .06)
    m.ball(h(0, .006, .004), h.r(.106, .096, .098), "fur", "head", .035)
    m.ball(h(0, -.026, -.086), h.r(.052, .043, .050), "pale", "head", .024)
    m.ball(h(0, -.052, -.074), h.r(.034, .020, .042), "pale", "jaw", .010)
    m.ball(h(0, -.008, -.132), h.r(.0220, .0155, .0130), "nose", "head", .004)
    m.shine(h(.007, .000, -.132), h.r(.0062))
    m.ball(h(0, -.030, -.092), h.r(.056, .048, .056), "pale", None, how="paint")
    # The pale collar of a young bear.
    m.dab((0, .345, -.285), [(.050, .358, -.275), (.095, .395, -.235), (.120, .440, -.180)], .024, .010, "collar")
    m.bone("tail", "hips", (0, .395, .275))
    m.ball((0, .395, .288), (.034, .032, .030), "fur", "tail", .016)

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.052 * s, -.024, -.016), h.r(.058, .056, .060), "fur", "head", .025)
        m.bone("ear_" + n, "head", h(.066 * s, .072, .010))
        leg(m, s, ["arm", "fore", "hand"], [(.092, .320, -.140), (.106, .195, -.100), (.098, .068, -.130), (.098, .042, -.134)], [.080, .060, .0470, .0450], "fur", .05, "chest", bend=.014)
        m.paw((.098 * s, -.148), .052, .035, .056, "dark", "hand_" + n, toes=4)
        leg(m, s, ["thigh", "shin", "foot"], [(.090, .320, .155), (.118, .190, .092), (.102, .064, .170), (.102, .040, .158)], [.100, .066, .0480, .0450], "fur", .05, "hips", bend=.014)
        m.paw((.102 * s, .138), .050, .035, .066, "dark", "foot_" + n, toes=4)
        m.ball((.098 * s, .030, -.150), (.080, .056, .085), "dark", None, how="paint")
        m.ball((.102 * s, .030, .140), (.080, .056, .100), "dark", None, how="paint")
    m.both(side)
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.056 * s, .062, .012), h(.102 * s, .132, .018), h.r(.0390), (.30 * s, 0, -1), "fur", "ear", "ear_" + n, thick=.016, cup=.36, shape="round", rim=.66, rows=6)
    m.eye(h(.045, .014, -.078), (.42, .08, -.90), h.r(.0180), h.r(.0186))
    m.line([h(0, -.022, -.137), h(0, -.044, -.130)], .0018, way=(0, 0, -1))
    m.line([h(0, -.044, -.130), h(.016, -.052, -.114), h(.034, -.046, -.092)], .0018, end=.0013, way=(.4, -.35, -.6), per=2)
    m.mark("top", h(0, .096, 0))
    m.mark("mouth", h(0, -.070, -.100))
    return m


def monkey():
    """It goes on all fours and sits up like a little person; the same body talks, sits and races on dirt bikes (monkey.gd)."""
    m = Beast("monkey", cell=0.0085, tris=2700, folds=.05, paints={
        "fur": ("a06a42", "71462c"), "skin": ("f6d9b4", "d3ad86"), "hand": ("e2b78f", "b98d6c"), "blush": ("f2b199", "cf8c78"),
        "nose": ("5a3a30", "3e2822"), "shine": ("ffffff", "f2ece0")})
    m.bone("hips", None, (0, .270, .110))
    m.bone("waist", "hips", (0, .295, .025))
    m.bone("chest", "waist", (0, .305, -.070))
    m.bone("neck", "chest", (0, .345, -.120))
    h = Part((0, .462, -.170), 1.16)
    m.bone("head", "neck", h(0, -.050, .020))
    m.bone("jaw", "head", h(0, -.050, -.050))
    # A small pear of a body with a pale tummy.
    m.ball((0, .292, -.072), (.086, .092, .084), "fur", "chest", .05)
    m.ball((0, .282, .020), (.092, .096, .100), "fur", "waist", .05)
    m.ball((0, .272, .100), (.098, .100, .084), "fur", "hips", .05)
    m.roll((0, .320, -.100), h(0, -.020, .012), .066, .070, "fur", ("neck", "head"), .04)
    m.ball((0, .240, .002), (.094, .074, .070), "fur", "waist", .04)
    m.ball((0, .180, .000), (.044, .048, .120), "skin", None, how="paint")
    m.ball((0, .250, -.140), (.054, .090, .058), "skin", None, how="paint")
    # A big round head; the pale face has the shape of a heart, and a muzzle that is always about to smile.
    m.ball(h(0, .006, .006), h.r(.108, .100, .100), "fur", "head", .03)
    m.ball(h(0, -.044, -.076), h.r(.056, .040, .046), "skin", "head", .022)
    m.ball(h(0, -.068, -.066), h.r(.040, .020, .038), "skin", "jaw", .010)
    m.ball(h(0, -.050, -.096), h.r(.070, .046, .060), "skin", None, how="paint")
    m.dab(h(0, -.024, -.122), wide=h.r(.0105), paint="nose")
    # The tail: longer than the whole monkey, and curled at its end like a question mark.
    tail = [(0, .305, .180), (0, .322, .275), (0, .405, .350), (0, .515, .365), (0, .600, .320), (0, .600, .245), (0, .535, .240)]
    names = ["tail", "tail2", "tail3", "tail4", "tail5"]
    for i, name in enumerate(names):
        m.bone(name, "hips" if i == 0 else names[i - 1], tail[i])
    m.rope(tail, [.030, .025, .022, .021, .021, .022, .020], "fur", names + ["tail5", "tail5"], .015, per=4)

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.042 * s, .012, -.070), h.r(.046, .050, .046), "skin", None, how="paint")
        m.ball(h(.058 * s, -.030, -.034), h.r(.048, .046, .048), "fur", "head", .025)
        m.ball(h(.074 * s, -.034, -.070), h.r(.020, .014, .030), "blush", None, how="paint")
        m.bone("ear_" + n, "head", h(.098 * s, .000, .008))
        leg(m, s, ["arm", "fore", "hand"], [(.074, .288, -.078), (.092, .160, -.050), (.084, .044, -.084), (.084, .026, -.090)], [.046, .036, .0300, .0290], "fur", .035, "chest", bend=.012)
        m.paw((.084 * s, -.100), .0310, .026, .045, "hand", "hand_" + n, toes=4)
        leg(m, s, ["thigh", "shin", "foot"], [(.066, .255, .105), (.100, .150, .040), (.086, .044, .104), (.086, .026, .094)], [.066, .042, .0315, .0300], "fur", .035, "hips", bend=.012)
        m.paw((.086 * s, .078), .0320, .026, .056, "hand", "foot_" + n, toes=4)
        m.ball((.084 * s, .020, -.100), (.055, .032, .070), "hand", None, how="paint")
        m.ball((.086 * s, .020, .082), (.055, .032, .080), "hand", None, how="paint")
    m.both(side)
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.092 * s, -.012, .010), h(.168 * s, .026, .014), h.r(.0430), (.25 * s, 0, -1), "fur", "skin", "ear_" + n, thick=.013, cup=.34, shape="round", rim=.70, rows=6)
    # Three locks that never lie down.
    for x, y in ((-.026, .010), (0, .024), (.026, .010)):
        m.tuft(h(x * .5, .088, -.030), h(x * 1.6, .136 + y, -.052), h.r(.019), "fur", "head", .014, bend=h(x, .118 + y, -.052))
    m.eye(h(.043, .010, -.084), (.36, .06, -.93), h.r(.0185), h.r(.0205))
    m.line([h(0, -.056, -.128), h(.020, -.053, -.118), h(.038, -.040, -.098)], .0026, end=.0016, way=(.3, -.1, -.9), per=3)
    m.mark("top", h(0, .100, 0))
    m.mark("mouth", h(0, -.066, -.112))
    return m


MODELS = {"fox": fox, "rabbit": rabbit, "deer": deer, "doe": lambda: deer("doe"), "fawn": lambda: deer("fawn"), "antlers": antlers, "hedgehog": hedgehog,
          "capybara": capybara, "squirrel": squirrel, "mouse": mouse, "badger": badger, "bear": bear, "monkey": monkey}
