"""The fish of the sea that look like themselves only."""
import numpy as np

from fish_shapes import Fish, curve, noise, paints, shelf, smooth, unit

MODELS, kind = shelf()
PI = np.pi
BLUSH = ("a06e5c", "a06e5c", "tone", "soft")


@kind
def mackerel():
    """Makrilli: quick as an arrow, with waves painted on its back."""
    f = Fish("mackerel", paints(("e9f1ea", "b0c4c4"), ("3fa3a6", "2a757c"), ("fff9ea", "e0d8c8"), ("6fa7ac", "4a7d86"), ("wave", "1f5267", "143c4e"), iris=("f6df8a", "c9ab56")), beat=(.016, .30, .10, 2.0))
    f.body(top=[(0, .006), (.05, .032), (.13, .060), (.27, .088), (.42, .090), (.60, .064), (.76, .030), (.88, .013)],
           low=[(0, -.012), (.05, -.036), (.15, -.066), (.30, -.092), (.46, -.090), (.62, -.062), (.76, -.030), (.88, -.013)],
           wide=.64, stem=.88, blunt=.022, gill=(.215, .040, .006), tip=-.004)
    f.dorsal("first", .300, .415, .088, back=.10, lean=.030, trail=.020, hollow=.16, rays=8, dip=.10)
    f.dorsal("second", .560, .640, .050, back=.34, lean=.030, trail=.020, hollow=.14, rays=7)
    f.dorsal("under", .580, .655, .048, back=.34, lean=.028, trail=.018, hollow=.14, below=True, rays=6)
    for i, z in enumerate((.672, .712, .752, .792, .830)):
        f.finlet(z, .020 - .002 * i, .026, "fin")
        f.finlet(z + .008, .020 - .002 * i, .026, "fin", below=True)
    f.tail_fin(.120, fork=.74, blunt=.05)
    f.limb("arm", (.248, .004), (.256, -.024), .092, -8, 40)
    f.limb("hip", (.300, None), (.325, None), .066, 50, 14, rays=5, flap=.02)
    f.eye(.092, .016, .031, ahead=.36)
    f.zones(back=[(0, .012), (.12, .022), (.35, .020), (.60, .014), (.88, .002)], belly=[(0, -.030), (.16, -.052), (.40, -.060), (.62, -.040), (.88, -.008)], soft=.006)
    f.fins("first second under tail arm hip")
    f.paint("wave", lambda s: (np.abs(np.mod(s.z + .011 * np.sin(s.y * 105 + 1.2 * np.sin(s.z * 23)) + .10 * s.y, .0365) - .018) < .0062 * smooth(.0, .022, s.y + .006)) & (s.y > -.006) & (s.z > .21))
    f.paint("wave", lambda s: (s.y > .040) & (s.z < .17) & (np.abs(np.mod(s.z * 1.6 + s.y, .035) - .017) < .005))
    f.gloss([(.24, -.018), (.42, -.022), (.62, -.012)], .005, pieces=((0, .55), (.62, 1)))
    f.face(mouth=[(-.01, -.014), (.028, -.024), (.060, -.026), (.076, -.014)], thick=.0032)
    return f


def moon_tail(f, high, long=.12, thin=.030):
    """A tail like a sickle, as the quickest of the sea have."""
    s = f.stem
    y = np.array([1, .86, .62, .34, 0, -.34, -.62, -.86, -1]) * high
    a = np.abs(y / high)
    z = s + .022 + (long - .022) * a**1.7
    z[[0, -1]] -= .012
    return f.tail(list(zip(z, y)), rays=15, rows=4)


@kind
def tuna():
    """Tonnikala: heavy and very quick, with little yellow sails."""
    f = Fish("tuna", paints(("d5e2e4", "9db3bf"), ("37699b", "254a72"), ("fff8ec", "ddd6cc"), ("f7d04a", "cda232"), dark=("33577f", "213d5e"), iris=("f3e6ae", "c4b478")), beat=(.012, .34, .10, 2.4))
    f.body(top=[(0, .006), (.05, .046), (.14, .092), (.28, .136), (.42, .140), (.58, .104), (.74, .046), (.88, .014)],
           low=[(0, -.016), (.05, -.050), (.15, -.098), (.30, -.142), (.44, -.140), (.60, -.098), (.75, -.042), (.88, -.014)],
           wide=.72, stem=.88, blunt=.030, gill=(.225, .046, .007), tip=-.006)
    f.dorsal("first", .300, .450, .092, back=.14, lean=.030, trail=.016, hollow=.26, rays=9, dip=.08)
    f.dorsal("second", .500, .565, .135, back=.10, lean=.110, trail=.040, hollow=.34, rays=8)
    f.dorsal("under", .530, .590, .130, back=.10, lean=.110, trail=.040, hollow=.34, below=True, rays=8)
    for i, z in enumerate((.632, .670, .708, .746, .784, .820)):
        f.finlet(z, .026 - .002 * i, .026, "fin")
        f.finlet(z + .012, .026 - .002 * i, .026, "fin", below=True)
    moon_tail(f, .190)
    f.limb("arm", (.262, -.020), (.272, -.052), .190, 0, 26, out=.24, side=.55, rays=8)
    f.limb("hip", (.320, None), (.345, None), .070, 50, 14, rays=5, flap=.02)
    f.eye(.098, .016, .032, ahead=.36)
    f.zones(back=[(0, .018), (.12, .034), (.35, .046), (.60, .034), (.88, .002)], belly=[(0, -.036), (.16, -.066), (.40, -.080), (.62, -.052), (.88, -.008)])
    f.fins("first tail arm hip", "dark", root=.02, sides=.06)
    f.fins("second under")
    f.gloss([(.24, .082), (.40, .100), (.58, .070), (.76, .028)], .008)
    f.gloss([(.30, -.028), (.46, -.030), (.62, -.018)], .006, pieces=((0, .5), (.6, 1)))
    f.face(mouth=[(-.01, -.018), (.030, -.032), (.066, -.034), (.086, -.018)], thick=.0036)
    return f


@kind
def swordfish():
    """Miekkakala: a long sword and a high sail."""
    f = Fish("swordfish", paints(("c7d3e6", "93a3c0"), ("4c5a9c", "343f72"), ("fff6ea", "dcd2ca"), ("5a68a8", "3d497c"), ("sword", "e8ddc2", "b9ac90"), ("blush", *BLUSH), iris=("9ed8ee", "6aa8c4")), middle=.54, beat=(.014, .42, .11, 2.0))
    f.body(top=[(0, .0035), (.10, .007), (.23, .014), (.285, .030), (.34, .066), (.42, .096), (.52, .100), (.66, .072), (.80, .031), (.89, .013)],
           low=[(0, -.0035), (.10, -.007), (.23, -.013), (.275, -.030), (.33, -.056), (.42, -.084), (.54, -.086), (.68, -.060), (.80, -.029), (.89, -.013)],
           wide=[(0, .004), (.08, .011), (.22, .016), (.28, .032), (.34, .052), (.42, .064), (.54, .062), (.68, .042), (.80, .020), (.89, .009)],
           stem=.89, blunt=.012, gill=(.425, .040, .006), tip=0, rings=30)
    f.dorsal("sail", .400, .490, .185, back=.10, lean=.110, trail=.045, hollow=.30, rays=10, rows=4)
    f.dorsal("small", .770, .795, .028, back=.30, lean=.020, trail=.016, rays=4)
    f.dorsal("under", .650, .715, .090, back=.12, lean=.060, trail=.020, hollow=.28, below=True, rays=7)
    moon_tail(f, .175, .11)
    f.limb("arm", (.455, -.044), (.465, -.066), .150, 14, 42, out=.30, side=.58, rays=7)
    f.eye(.335, .014, .034, ahead=.36)
    f.zones(back=[(0, .02), (.24, .010), (.34, .032), (.50, .034), (.70, .022), (.89, .002)], belly=[(0, -.05), (.25, -.03), (.34, -.044), (.50, -.050), (.70, -.032), (.89, -.008)])
    f.fins("sail small under tail arm", root=.02, sides=.06)
    f.paint("sword", lambda s: s.z < .245 - .5 * np.abs(s.y))
    f.paint("tone", lambda s: (s.z < .225) & (np.abs(s.y) < .0022 * (1.2 - s.z / .3)))
    f.blush(.372, -.026, .022)
    f.gloss([(.42, .066), (.54, .072), (.68, .046), (.80, .018)], .006)
    f.face(mouth=[(.262, -.016), (.285, -.026), (.310, -.032), (.334, -.026)], thick=.0034, thin=.0018)
    f.marks["mouth"] = [0, -.02, .27]
    return f


@kind
def puffer():
    """Pallokala: a round ball with prickles and a mouth for kisses."""
    f = Fish("puffer", paints(("f0c55a", "c4963c"), ("c98a3a", "996426"), ("fff6da", "e0d0a8"), ("f5a04a", "c97a32"), ("spot", "8f5a2c", "6b4222"), ("lip", "f08a7a", "c4625a"), ("blush", *BLUSH), iris=("7ad0c8", "4a9e98")),
             middle=.40, beat=(.010, .45, .13, 1.6), size=256)
    f.body(top=[(0, .030), (.03, .100), (.09, .180), (.20, .264), (.34, .300), (.50, .262), (.62, .168), (.72, .082), (.79, .054)],
           low=[(0, -.050), (.03, -.125), (.09, -.220), (.20, -.316), (.35, -.352), (.50, -.300), (.62, -.180), (.72, -.080), (.79, -.052)],
           wide=[(0, .060), (.03, .120), (.09, .200), (.20, .282), (.35, .312), (.50, .262), (.62, .156), (.72, .064), (.79, .014)],
           stem=.79, blunt=.050, gill=None, tip=-.010, mid=[(0, -.010), (.35, -.02), (.79, 0)], rings=22, sides=11)
    f.dorsal("sail", .585, .665, .120, back=.62, lean=.050, trail=.060, hollow=-.16, peak=.3, front=.7, rays=7)
    f.dorsal("under", .600, .670, .100, back=.62, lean=.045, trail=.055, hollow=-.16, peak=.3, front=.7, below=True, rays=6)
    f.tail_fin(.115, fork=-.16, blunt=.14, rays=9, ripple=.04)
    f.limb("arm", (.345, .020), (.365, -.060), .155, -34, 44, out=.9, side=.88, rays=9, flap=.09)
    f.eye(.112, .100, .066, ahead=.34, up=.06, tile=46)
    f.zones(back=[(0, .12), (.10, .135), (.34, .130), (.56, .090), (.79, .012)], belly=[(0, -.090), (.12, -.110), (.34, -.120), (.56, -.090), (.79, -.030)], lumps=9, soft=.02)
    f.spots("spot", 22, (.014, .027), lambda z, y: .17 < z < .74 and y > .125 - .10 * max(0, z - .5) / .29, 3, apart=1.0, jitter=.4)
    f.fins("sail under tail arm")
    # The prickles: rows of little cones.
    for i, t in enumerate(np.linspace(.235, .590, 4)):
        for a in np.linspace(.11, .90, 4) + (.13 if i % 2 else 0):
            if a < .97:
                p, n = f.skin(np.array(t), np.array(a * PI))
                f.lathe(p - n * .010, n + np.array([0, 0, .35]), [(0, .0290), (.030, .0190), (.082, .0020)], "belly", sides=6, both=True)
    for a, z in ((.14, .130), (.80, .130)):
        p, n = f.skin(np.array(z), np.array(a * PI))
        f.lathe(p - n * .010, n, [(0, .0240), (.026, .0150), (.066, .0020)], "belly", sides=6, both=True)
    # Lips
    f.hose("lips", [(-.006, .014, .004), (.030, .004, .010), (.040, -.014, .016), (.028, -.034, .012), (-.006, -.042, .006)], [.017, .017, .014, .017, .017], "lip", sides=6, steps=7, both=True, tipped=False)
    f.paint("ink", lambda s: (np.hypot(s.x / .024, (s.y + .014) / .016) < 1) & (s.z < .05))
    f.blush(.135, -.010, .042)
    f.gloss([(.18, .205), (.34, .240), (.52, .192)], .011, pieces=((0, .55), (.64, 1)))
    f.face(pupil=.60)
    f.marks["mouth"] = [0, -.014, .0]
    return f


@kind
def clownfish():
    """Klovnikala: orange with three white bands, and never far from home."""
    f = Fish("clownfish", paints(("fb8f34", "cf681f"), ("f07a28", "c0561a"), ("ffb35e", "d98a3c"), ("fb9a3c", "cf6f22"), ("rim", "38231b", "261712"), ("band", "fff8ea", "dcd6cf"), ("blush", *BLUSH), iris=("f7b24e", "c98230")),
             middle=.42, beat=(.024, .26, .13, 1.4))
    f.body(top=[(0, .008), (.04, .066), (.10, .120), (.22, .178), (.36, .188), (.52, .154), (.66, .102), (.77, .070)],
           low=[(0, -.034), (.05, -.090), (.13, -.138), (.26, -.176), (.40, -.176), (.54, -.142), (.68, -.092), (.77, -.064)],
           wide=.54, stem=.77, blunt=.040, gill=(.215, .044, .007), tip=-.012)
    f.back_fin("sail", .255, .710, [(.250, .262), (.31, .290), (.38, .286), (.45, .246), (.51, .232), (.58, .250), (.65, .236), (.72, .186), (.775, .118)], rays=17, dip=lambda q: .10 * smooth(.55, .45, q), curl=(0, .012, -.012))
    f.back_fin("under", .545, .705, [(.565, -.230), (.62, -.240), (.68, -.216), (.735, -.166), (.770, -.108)], below=True, rays=9, curl=(0, -.012, -.01))
    f.tail_fin(.122, fork=-.16, blunt=.14, rays=11)
    f.limb("arm", (.262, -.030), (.274, -.082), .155, -24, 52, side=.88, rays=9, flap=.08)
    f.limb("hip", (.300, None), (.340, None), .130, 70, 22, side=.84, rays=7, flap=.04)
    f.eye(.108, .034, .044, ahead=.42)
    f.zones(back=[(0, .080), (.12, .110), (.35, .130), (.60, .094), (.77, .040)], belly=[(0, -.060), (.16, -.112), (.40, -.128), (.62, -.090), (.77, -.040)])
    f.fins("sail under tail arm hip")
    for on in ("sail", "under", "tail", "arm", "hip"):
        f.paint("rim", lambda s: s.r > .80 + .03 * np.cos(s.k * 6.28), on=on)
        f.paint("band", lambda s: (s.r > .70 + .03 * np.cos(s.k * 6.28)) & (s.r <= .80 + .03 * np.cos(s.k * 6.28)), on=on)
    where = lambda s, i, grow: np.abs(s.z - (.205 + .030 * np.cos(s.y * 9), .470 - .050 * np.exp(-(s.y / .06) ** 2), .728)[i] - .004 * noise(s.p, 26, i)) < (.026, .034, .020)[i] + grow
    for i in range(3):
        f.paint("rim", lambda s: where(s, i, .010))
        f.paint("band", lambda s: where(s, i, 0))
    f.paint("band", lambda s: (np.abs(s.z - .470 + .05 * np.exp(-((s.y - .2) / .06) ** 2)) < .030) & (s.r < .70), on="sail")
    f.blush(.140, -.040, .028)
    f.gloss([(.26, .134), (.38, .142), (.56, .108)], .007, pieces=((0, .45), (.62, 1)))
    f.face(mouth=[(-.01, -.034), (.022, -.043), (.044, -.042), (.062, -.024)], thick=.0042, gill=None)
    return f


@kind
def flounder():
    """Kampela: it lies on the bottom, flat as a pancake, with both eyes on top."""
    f = Fish("flounder", paints(("bf9560", "926d42"), ("8f6d44", "694d31"), ("fff6e2", "ded2ba"), ("a8804f", "7a5a39"), ("blot", "76583a", "543c28"), ("dot", "f2783c", "c25429"), ("blush", *BLUSH), iris=("f3cf72", "c29b45")),
             flat=True, middle=.44, beat=(.020, .22, .105, 1.4), long=.95)
    f.body(top=[(0, .012), (.05, .034), (.14, .054), (.30, .064), (.50, .056), (.70, .038), (.84, .020)],
           low=[(0, -.010), (.10, -.022), (.30, -.028), (.50, -.026), (.70, -.020), (.84, -.014)],
           wide=[(0, .026), (.04, .070), (.12, .134), (.24, .196), (.38, .222), (.52, .204), (.66, .146), (.78, .072), (.84, .044)],
           stem=.84, blunt=.030, gill=None, tip=0, mid=[(0, 0), (.84, 0)], square=1.15, sides=11)
    edge = lambda q: .15 + .625 * q
    f.fan("rim", lambda q: np.stack([f.wide(edge(q)) * .965, 0 * q, edge(q)], -1),
          lambda q: np.stack([f.wide(edge(q)) + .014 + .068 * np.sin(np.clip(q * 1.04 + .02, 0, 1) * PI) ** .7 * (1.05 - .3 * q), 0 * q - .004, edge(q) + .030 + .018 * q], -1),
          rays=21, rows=3, both=True, flap=(0, .030, 0), lag=1.2, tile=(110, 18), thick=.005)
    f.fan("tail", lambda q: np.stack([.040 * (1 - q), 0 * q, .824 + 0 * q], -1), [(.104, 0, .972), (.100, 0, .992), (.066, 0, 1.0), (0, 0, 1.0)], rays=6, rows=3, both=True, flap=(0, .02, 0), tile=(36, 28))
    f.fan("arm", lambda q: np.stack([.080 + .030 * q, .044 - .006 * q, .235 + .012 * q], -1), [(.120, .085, .335), (.150, .080, .335), (.165, .060, .305), (.160, .046, .275)], rays=6, rows=3, both=True, flap=(0, .03, 0), slow=True)
    for name, x, z, r in (("eye", .046, .098, .036), ("eye2", -.040, .078, .031)):
        p, n = f.over(z, abs(x))
        side = np.array([np.sign(x), 1, 1.0])
        f.eye(0, 0, r, at=p * side, out=np.array([.55 * np.sign(x), 1.0, -.30]), ahead=0, both=False, name=name, bulge=.62, sink=-.22, tile=32)
    top = lambda s: s.a < PI * .52
    f.paint("belly", lambda s: ~top(s))
    f.marbled("back", 11, .10, 4, where=top, stretch=(1, .2, 1))
    f.spots("blot", 16, (.012, .024), lambda z, x: .17 < z < .80 and 0 < x < f.wide(z) * .92, 5, apart=1.0, axis="x", jitter=.5, only=top)
    f.spots("dot", 15, (.0110, .0160), lambda z, x: .18 < z < .80 and .014 < x < f.wide(z) * .93, 11, apart=1.5, axis="x", only=top)
    f.fins("rim tail", root=.0, sides=.0)
    f.fins("arm")
    f.spots("dot", 12, (.0100, .0130), lambda z, x: True, 3, on="rim", apart=1.7, axis="x")
    f.paint("dot", lambda s: (np.abs(np.mod(s.k + .5, 4) - 2) < .30) & (np.abs(s.r - .52) < .13), on="rim")
    f.paint("tone", lambda s: (np.abs(s.x - .030 * np.exp(-((s.z - .26) / .06) ** 2)) < .0032) & (s.z > .22) & top(s))
    f.paint("tone", lambda s: (np.abs(s.z - .185 + .3 * (s.x - .10) ** 2 / .05 * .1) < .0030) & (s.x > .04) & (s.x < .150) & top(s))
    f.blush(.0, .0, .0001)
    f.paint("blush", lambda s: (np.hypot((s.z - .098) / .022, (s.x - .100) / .020) < 1) & top(s))
    for eye in ("eye", "eye2"):
        f.face(on=eye, gill=None)
    f.stroke("ink", [(.020, -.01), (.022, .012), (.028, .030), (.040, .046), (.048, .050)], .0044, .0020, axis=("z", "x"), only=top)
    f.marks["mouth"] = [0, 0, .01]
    f.marks["eye"] = [.04, .06, .09]
    return f


@kind
def ray():
    """Rausku: it flies through the sea, and smiles underneath."""
    f = Fish("ray", paints(("7fa6c4", "587d9e"), ("5a83a6", "3f6080"), ("fff7e8", "dfd6c8"), ("4d7294", "365370"), ("dot", "e8f0de", "b3c0b4"), ("blush", *BLUSH), iris=("f6d874", "c6a648")),
             flat=True, middle=.30, size=256, beat=(.0, .5, .0, 1.4))

    def swim(p):
        way = np.zeros(p.shape)
        wing = np.clip(np.abs(p[..., 0]) / .36, 0, 1)
        way[..., 1] = .150 * wing**1.7
        way[..., 0] = .060 * np.clip((p[..., 2] - .60) / .40, 0, 1) ** 1.4
        return way, 2 * PI * (p[..., 2] * .85 + .12)
    f.swim = swim
    f.body(top=[(0, .012), (.05, .044), (.14, .076), (.26, .080), (.40, .058), (.54, .032), (.62, .019), (.75, .011), (.985, .004)],
           low=[(0, -.010), (.06, -.024), (.16, -.036), (.30, -.038), (.46, -.026), (.60, -.015), (.75, -.010), (.985, -.004)],
           wide=[(0, .030), (.03, .074), (.10, .170), (.19, .300), (.255, .362), (.31, .352), (.38, .272), (.46, .162), (.54, .078), (.60, .032), (.70, .015), (.985, .005)],
           stem=.985, blunt=.026, gill=None, tip=0, mid=[(0, 0), (1, 0)], square=[1.35, 1.2], rings=30, sides=13)
    # The wing tips bend up a little even when it rests.
    f.warp = lambda p: p + np.stack([0 * p[:, 0], .055 * np.clip(np.abs(p[:, 0]) / .36, 0, 1) ** 2.2, 0 * p[:, 0]], -1)
    f.fan("hip", lambda q: np.stack([.055 - .030 * q, 0 * q, .520 + .055 * q], -1), [(.125, -.004, .565), (.128, -.004, .610), (.092, -.004, .645), (.042, -.004, .655)], rays=6, rows=3, both=True)
    for z in (.70, .745):
        f.finlet(z, .028, .050, "fin")
    p, n = f.over(.115, .068)
    f.eye(0, 0, .034, at=p, out=np.array([.75, 1.0, -.35]), ahead=0, bulge=.60, sink=-.20)
    top = lambda s: s.a < PI * .5
    f.paint("back", lambda s: top(s) & (s.x < .070 * smooth(.0, .14, s.z) * smooth(.66, .40, s.z) + .020 * (s.z > .1) + .010 * noise(s.p, 14, 3)))
    f.paint("belly", lambda s: ~top(s))
    f.paint("fin", lambda s: top(s) & (s.z > .60), on="body")
    f.fins("hip")
    f.spots("dot", 34, (.0085, .0170), lambda z, x: .06 < z < .56 and .030 < x < f.wide(z) * .84 and not (z < .20 and x < .12), 6, apart=1.3, axis="x", only=top)
    f.paint("dot", lambda s: top(s) & (s.x < .008) & (np.mod(s.z, .048) < .020) & (s.z > .20) & (s.z < .60))
    f.paint("blush", lambda s: top(s) & (np.hypot((s.z - .140) / .026, (s.x - .130) / .026) < 1))
    # On the other side: a smile, two nostrils and the slits of its gills.
    f.stroke("ink", [(.098, -.01), (.100, .020), (.094, .044), (.080, .062)], .0050, .0022, axis=("z", "x"), only=lambda s: ~top(s))
    f.paint("ink", lambda s: ~top(s) & (np.hypot((s.z - .058) / .012, (s.x - .030) / .008) < 1))
    f.paint("blush", lambda s: ~top(s) & (np.hypot((s.z - .085) / .024, (s.x - .088) / .022) < 1))
    for i in range(5):
        f.paint("tone", lambda s: ~top(s) & (np.abs(s.z - .165 - .026 * i - .2 * (s.x - .07)) < .0036) & (np.abs(s.x - .072 + .004 * i) < .017))
    f.face(gill=None)
    f.marks["mouth"] = [0, -.01, .02]
    f.girth = [.12, .30]
    return f


@kind
def seahorse():
    """Merihevonen: it swims standing up, and the father carries the children."""
    f = Fish("seahorse", paints(("f8c94c", "d19c35"), ("ef9a3a", "c27428"), ("fff0ba", "e2c98a"), ("ee7f8c", "bd5a68"), ("blush", *BLUSH), iris=("7ccbd0", "4c98a0")), middle=0, long=1.0)
    f.mid = 0

    def swim(p):
        way = np.zeros(p.shape)
        low = np.clip((.12 - p[..., 1]) / .62, 0, 1)
        way[..., 0] = .070 * low**1.3
        way[..., 2] = .020 * low**1.5
        return way, 2 * PI * (.5 - p[..., 1]) * .8
    f.swim = swim
    f.hose("trunk", [(0, .335, .062), (0, .235, .045), (0, .120, -.002), (0, .000, -.020), (0, -.120, .022), (0, -.240, .072), (0, -.355, .080), (0, -.440, .030), (0, -.458, -.050), (0, -.405, -.092), (0, -.345, -.062), (0, -.352, -.018)],
           [.060, .066, .094, .108, .096, .070, .050, .038, .029, .022, .016, .010], steps=30, sides=12, tile=(200, 52), up=(0, 0, -1), flat=1.12)
    f.hose("head", [(0, .355, .100), (0, .392, .040), (0, .380, -.030), (0, .345, -.100), (0, .326, -.170), (0, .322, -.200)], [.040, .084, .070, .036, .030, .036], steps=12, sides=12, tile=(90, 46))
    f.ball((0, .321, -.203), (.028, .028, .012), "fin", sides=8, rows=5)
    for i, (y, z, long, lean) in enumerate(((.462, -.010, .050, -.35), (.474, .030, .066, .05), (.462, .070, .056, .45), (.425, .104, .046, 1.1))):
        f.lathe((0, y - .012, z), np.array([0, 1, lean]), [(0, .020), (long * .7, .009), (long, .012), (long + .010, .001)], "fin", sides=6)
    f.fan("sail", lambda q: np.stack([0 * q, .085 - .215 * q, .082 + .038 * np.sin(q * PI) + .030 * q], -1), [(0, .150, .170), (0, .090, .232), (0, .010, .254), (0, -.070, .238), (0, -.130, .186)], rays=9, rows=3, ripple=.045, lag=1.6)
    f.fan("ear", lambda q: np.stack([.060 + 0 * q, .340 - .045 * q, .070 + .010 * q], -1), [(.100, .372, .130), (.112, .335, .150), (.104, .296, .142), (.082, .268, .112)], rays=6, rows=3, both=True, flap=(.03, 0, .02), slow=True)
    f.eye(0, 0, .043, at=np.array([.066, .388, -.004]), out=np.array([1.0, .05, -.42]), ahead=0, sink=.25)
    # Its belly is pale in front, and there are rings all the way down to the tip of its tail.
    f.paint("belly", lambda s: (s.a < 1.05 + .15 * noise(s.p, 14, 2)) & (s.l > .10) & (s.l < .60), on="trunk")
    f.paint("back", lambda s: (s.a > 2.35 + .20 * noise(s.p, 14, 5)) & (s.l < .92), on="trunk")
    f.paint("back", lambda s: (s.a < .80 + .15 * noise(s.p, 14, 6)) & (s.l < .55), on="head")
    f.paint("tone", lambda s: np.abs(np.mod(s.l * 27, 1) - .5) < .075, on="trunk")
    f.paint("gloss", lambda s: (np.abs(np.mod(s.l * 27, 1) - .5) > .16) & (np.abs(s.a - 1.72) < .16) & (s.l < .86), on="trunk")
    f.fins("sail ear")
    f.paint("blush", lambda s: np.hypot((s.z + .060) / .022, (s.y - .338) / .020) < 1, on="head")
    f.stroke("ink", [(-.208, .312), (-.180, .306), (-.150, .308), (-.128, .322)], .0040, .0018, on="head")
    f.face(gill=None)
    f.marks["mouth"] = [0, .320, -.21]
    f.girth = [.22, .22]
    return f


@kind
def octopus():
    """Mustekala: eight arms, three hearts and a clever head."""
    f = Fish("octopus", paints(("f2774f", "c34f34"), ("e05f42", "ab402d"), ("ffd9b4", "dcab86"), ("fbab74", "cf8050"), ("blush", *BLUSH), iris=("fbe08c", "cdb056")), middle=0)
    f.mid = 0
    still = lambda p: (np.zeros(p.shape), np.zeros(p.shape[:-1]))
    f.swim = still

    def breathe(l, p):
        way = np.zeros(p.shape)
        up = smooth(.05, .45, p[:, 1])
        way[:, 0], way[:, 2], way[:, 1] = p[:, 0] * .16 * up, p[:, 2] * .10 * up, .035 * up
        return way, np.zeros(len(p))
    f.hose("head", [(0, .500, .120), (0, .430, .090), (0, .300, .045), (0, .160, .010), (0, .040, -.005), (0, -.050, -.005)], [.0, .150, .208, .196, .150, .118], steps=14, sides=16, tile=(120, 74), up=(0, 0, -1), swing=breathe)
    for k, (turn, out, down, curl) in enumerate(((24, .92, .92, 1), (68, 1.04, .84, -1), (112, 1.0, .90, 1), (156, .90, 1.0, -1))):
        a = np.radians(turn)
        d, side = np.array([np.sin(a), 0, -np.cos(a)]), np.array([np.cos(a), 0, np.sin(a)])
        path = [d * .060 + [0, .010, 0], d * .150 * out + [0, -.090 * down, 0], d * .250 * out + [0, -.215 * down, 0] + side * .02 * curl, d * .350 * out + [0, -.330 * down, 0] + side * .05 * curl,
                d * .450 * out + [0, -.365 * down, 0] + side * .10 * curl, d * .530 * out + [0, -.315 * down, 0] + side * .15 * curl, d * .560 * out + [0, -.245 * down, 0] + side * .17 * curl]

        def wave(l, p, d=d, side=side, k=k):
            much = np.clip(l, 0, 1)[:, None] ** 1.5
            return much * (side * .075 + np.array([0, .060, 0])), np.clip(l, 0, 1) * 3.6 + k * 1.25
        f.hose("arm", path, [.072, .060, .046, .034, .025, .017, .007], steps=10, sides=8, tile=(96, 34), both=True, swing=wave, share=k > 0)
    # Its face looks ahead.
    f.eye(0, 0, .060, at=np.array([.094, .150, -.158]), out=np.array([.50, .06, -1.0]), ahead=0, tile=46, sink=.02)
    f.paint("back", lambda s: (s.y > .33 + .03 * noise(s.p, 10, 2)), on="head")
    f.paint("belly", lambda s: s.a > 2.05 + .10 * np.sin(s.l * 40), on="arm")
    f.paint("fin", lambda s: (np.hypot((np.mod(s.l * 13, 1) - .5) / .30, (s.a - 2.62) / .26) < 1) & (s.l < .93) & (s.l > .08), on="arm")
    f.spots("fin", 16, (.013, .026), lambda x, y: y > .24 and abs(x) < .2, 4, on="head", apart=1.0, axis="y")
    f.paint("fin", lambda s: np.hypot((np.mod(s.l * 7, 1) - .5) / .26, (s.a - .55 - .3 * np.floor(s.l * 7) % 2) / .20) < 1, on="arm")
    front = lambda s: s.z < 0
    f.stroke("ink", [(-.01, .058), (.024, .060), (.044, .070), (.054, .086)], .0062, .0030, on="head", axis=("x", "y"), only=front)
    f.paint("blush", lambda s: front(s) & (np.hypot((s.x - .128) / .030, (s.y - .072) / .022) < 1), on="head")
    f.paint("gloss", lambda s: np.hypot((s.a - .95) / .22, (s.y - .355) / .050) < 1, on="head")
    f.face(gill=None, slit=1.0)
    f.fit = .93
    f.marks["mouth"] = [0, .06, -.15]
    f.girth = [.40, .40]
    return f


@kind
def jellyfish():
    """Meduusa: an umbrella that swims, without a heart or a brain, but with a smile."""
    f = Fish("jellyfish", paints(("d3dcfb", "a8b2e4"), ("f3b0d2", "c884ac"), ("f4f0ff", "c9c4ea"), ("e6a2cc", "bd7ca8"), ("ring", "f48fc0", "c8699a", "glow"), ("blush", *BLUSH), iris=("8f86d8", "675fb0")), middle=0)
    f.mid = 0
    f.swim = lambda p: (np.zeros(p.shape), np.zeros(p.shape[:-1]))

    def pulse(l, p):
        way = np.zeros(p.shape)
        low = smooth(.42, .08, p[:, 1])
        way[:, 0], way[:, 2], way[:, 1] = -p[:, 0] * .34 * low, -p[:, 2] * .34 * low, .035 * (1 - low) - .020 * low
        return way, np.zeros(len(p))
    f.hose("bell", [(0, .500, 0), (0, .490, 0), (0, .440, 0), (0, .350, 0), (0, .230, 0), (0, .150, 0), (0, .120, 0)], [.0, .080, .185, .262, .300, .300, .284], steps=13, sides=20, tile=(110, 80), up=(0, 0, -1), swing=pulse, tipped=False)
    n = 16
    a = np.arange(n) / n * 2 * PI
    ring = lambda r, y: np.stack([np.sin(a) * r, 0 * a + y, -np.cos(a) * r], 1)
    p = np.concatenate([ring(.284, .120), ring(.20, .165), [[0, .19, 0]]])
    w, t = pulse(None, p)
    f.add(p, np.tile([0, -1.0, 0], (len(p), 1)), "back", .5, .5, np.concatenate([f.sheet(2, n, True), [(n + i, n + (i + 1) % n, 2 * n) for i in range(n)]]), w, t)
    # Lace: four broad ribbons; and round the edge, long threads.
    for k, turn in enumerate((40, 140)):
        d = np.array([np.sin(np.radians(turn)), 0, -np.cos(np.radians(turn))])
        side = np.array([d[2], 0, -d[0]])

        def lace(l, p, d=d, side=side, k=k):
            much = np.clip(l, 0, 1)[:, None] ** 1.2
            return much * (side * .060 + d * -.050), np.clip(l, 0, 1) * 4.0 + .6 + k
        line = lambda q, d=d, side=side: np.stack([d[0] * .06 + side[0] * .020 * np.sin(q * 9), .180 - .52 * q, d[2] * .06 + side[2] * .020 * np.sin(q * 9)], -1)
        f.hose("lace", [line(np.array(q)) for q in np.linspace(0, 1, 8)], [.030, .058, .046, .058, .044, .048, .030, .006], steps=13, sides=6, tile=(70, 20), flat=.22, up=tuple(d + np.array([0, .001, 0])), both=True, swing=lace, share=k > 0)
    for k, turn in enumerate((24, 72, 114, 158)):
        d = np.array([np.sin(np.radians(turn)), 0, -np.cos(np.radians(turn))])
        long = .40 + .13 * ((k * 3) % 4) / 3

        def thread(l, p, d=d, k=k):
            l = np.clip(l, 0, 1)[:, None]
            return -d * .095 * (1 - .3 * l) + np.array([.05, 0, .03]) * l**1.4, l[:, 0] * 3.4
        f.hose("t", [d * .272 + [0, .135, 0], d * .262 + [0, .135 - long * .35, 0], d * .285 + [0, .135 - long * .7, 0], d * .250 + [0, .135 - long * 1.15, 0]], [.0230, .0250, .0215, .0100], "fin", sides=5, steps=6, both=True, swing=thread)
    f.eye(0, 0, .040, at=np.array([.092, .262, -.266]), out=np.array([.34, .10, -1.0]), ahead=0, sink=.12)
    f.paint("belly", lambda s: s.l > .86 + .05 * np.cos(s.a * 16), on="bell")
    f.paint("fin", lambda s: np.abs(s.l - .86 - .05 * np.cos(s.a * 16)) < .014, on="bell")
    # The four rings on its top, by which one knows it.
    for turn in (45, 135):
        c = np.array([np.sin(np.radians(turn)), -np.cos(np.radians(turn))]) * .135
        far = lambda s, c=c: np.hypot(s.x - c[0], s.z - c[1])
        f.paint("ring", lambda s: (np.abs(far(s) - .056) < .019) & (s.y > .3), on="bell")
    f.paint("tone", lambda s: (np.abs(np.mod(s.a / PI * 8, 1) - .5) < .06) & (s.l > .52) & (s.l < .84) & (s.a > .9), on="bell")
    f.fins("lace", rays=False)
    f.paint("belly", lambda s: np.mod(s.l * 11 + .3 * np.sin(s.a * 2), 1) < .34, on="lace")
    f.paint("gloss", lambda s: ((s.l - .46) / .075) ** 2 + ((s.a - 1.42) / .20) ** 2 < 1, on="bell")
    f.paint("gloss", lambda s: ((s.l - .60) / .030) ** 2 + ((s.a - 1.50) / .09) ** 2 < 1, on="bell")
    front = lambda s: s.z < 0
    f.stroke("ink", [(-.01, .200), (.018, .201), (.034, .210), (.042, .222)], .0050, .0024, on="bell", axis=("x", "y"), only=front)
    f.paint("blush", lambda s: front(s) & (np.hypot((s.x - .128) / .026, (s.y - .208) / .018) < 1), on="bell")
    f.face(gill=None)
    f.fit = .98
    f.marks["mouth"] = [0, .2, -.27]
    f.girth = [.38, .58]
    return f


@kind
def crayfish():
    """Jokirapu: big claws, long feelers, and backward when it is in a hurry."""
    f = Fish("crayfish", paints(("bd5f40", "8d3f2c"), ("96482f", "6e3022"), ("f0b987", "c78d60"), ("a4502f", "783723"), ("claw", "d9714a", "a64c31"), ("tip", "f7dcae", "d1ae7c"), ("blush", *BLUSH), iris=("f4cf6e", "c49c42")),
             flat=True, middle=.24, beat=(.006, .40, .130, 1.5), long=1.6)
    f.body(top=[(0, .030), (.03, .058), (.09, .096), (.20, .128), (.33, .124), (.41, .094), (.55, .086), (.68, .064), (.74, .048)],
           low=[(0, -.024), (.04, -.042), (.12, -.060), (.28, -.064), (.41, -.050), (.58, -.040), (.74, -.028)],
           wide=[(0, .040), (.03, .066), (.09, .098), (.20, .124), (.33, .120), (.41, .094), (.55, .088), (.68, .066), (.74, .054)],
           stem=.74, blunt=.032, gill=None, tip=.004, rings=22)
    # The horn between its eyes.
    f.lathe((0, .046, .050), (0, .22, -1), [(0, .024), (.05, .012), (.085, .001)], "side", sides=6)
    # The fan of its tail, seen from above.
    f.fan("tail", lambda q: np.stack([.048 * (1 - q), 0 * q, .725 + 0 * q], -1), [(.150, 0, .800), (.158, 0, .855), (.118, 0, .895), (.070, 0, .900), (.036, 0, .905), (0, 0, .910)], rays=6, rows=3, both=True, dip=.10, flap=(0, .02, 0), tile=(44, 28), thick=.010)
    for i, (z, out) in enumerate(((.140, .92), (.190, 1.0), (.240, 1.04), (.290, 1.0))):
        lean = (z - .200) * 1.5
        f.hose("leg", [(.060, -.030, z), (.130 * out, .010, z + lean * .4), (.190 * out, -.020, z + lean * .9), (.225 * out, -.082, z + lean * 1.3)], [.0170, .0155, .0125, .0045], "fin", sides=6, steps=6, both=True)
    f.hose("arm", [(.070, -.012, .085), (.135, -.006, .050), (.185, .016, -.005), (.190, .034, -.055)], [.024, .025, .026, .030], "back", sides=6, steps=6, both=True)
    f.hose("claw", [(.190, .030, -.040), (.200, .050, -.090), (.210, .076, -.145), (.222, .104, -.195), (.214, .134, -.245), (.180, .152, -.275)], [.026, .070, .074, .050, .032, .010], sides=9, steps=11, flat=.66, tile=(60, 24), both=True)
    f.hose("claw", [(.170, .076, -.135), (.140, .096, -.172), (.132, .118, -.212), (.150, .136, -.244)], [.032, .031, .025, .008], "claw", sides=7, steps=6, flat=.8, both=True)
    f.hose("feeler", [(.020, .030, .010), (.060, .085, -.080), (.140, .140, -.060), (.215, .170, .060), (.250, .150, .200)], [.0090, .0078, .0066, .0052, .0020], "claw", sides=5, steps=10, both=True)
    f.eye(0, 0, .046, at=np.array([.060, .090, .034]), out=np.array([.75, .42, -.75]), ahead=0, sink=-.42, bulge=.6)
    f.warp = lambda p: p - np.stack([0 * p[:, 0], .42 * np.clip(p[:, 2] - .46, 0, 1) ** 2, 0 * p[:, 0]], -1)
    f.paint("belly", lambda s: s.y < -.034 + .006 * noise(s.p, 20, 1))
    f.paint("back", lambda s: (s.y > .040 + .012 * noise(s.p, 14, 2)) & (s.z > .08))
    # The edges of its armour.
    f.paint("ink", lambda s: np.abs(s.z - .395 + .030 * (s.y / .07) ** 2) < .0036)
    for i, z in enumerate((.455, .512, .568, .622, .674)):
        f.paint("ink", lambda s: np.abs(s.z - z + .020 * (s.y / .06) ** 2) < .0026)
        f.paint("gloss", lambda s: (np.abs(s.z - z + .014 + .020 * (s.y / .06) ** 2) < .0040) & (s.y > .0) & (s.y < .055))
    f.paint("tone", lambda s: np.abs(s.z - .250 + .9 * np.maximum(0, .085 - s.y) ** 1.2) < .0028)
    f.gloss([(.10, .058), (.20, .076), (.34, .074)], .007, pieces=((0, .6), (.7, 1)))
    f.fins("tail", root=0, sides=0)
    f.paint("tip", lambda s: s.r > .84, on="tail")
    f.paint("claw", True, on="claw")
    f.paint("tip", lambda s: s.l > .80, on="claw")
    f.paint("tone", lambda s: (np.abs(s.l - .10) < .02), on="claw")
    f.spots("tip", 7, (.006, .010), lambda z, x: -.19 < z < -.07 and .16 < x < .25, 5, on="claw", axis="x", apart=1.2)
    f.blush(.088, -.008, .024)
    f.face(mouth=[(-.01, -.008), (.018, -.014), (.040, -.016), (.060, -.004)], thick=.0040, gill=None)
    f.fit = 1.215
    f.girth = [.17, .21]
    return f
