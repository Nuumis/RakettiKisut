"""The perch and its relatives: a spiky fan on the back."""
import numpy as np

from fish_shapes import Fish, noise, paints, shelf, smooth

MODELS, kind = shelf()


def bands(f, name, places, top=0.16, seed=3, shake=0.010):
    """Dark bands across the body, tapering downward: (z, how low, half width)."""
    def where(s):
        inside = np.zeros(s.z.shape, bool)
        for i, (z, low, wide) in enumerate(places):
            k = np.clip((s.y - low) / (top - low), 0, 1)
            lean = shake * noise(np.stack([s.y, s.z * 0 + i], -1), 18, seed) + 0.012 * (1 - k)
            inside |= (np.abs(s.z - z - lean) < wide * k**0.5 * (1 + 0.22 * noise(s.p, 30, seed + 1))) & (s.y > low)
        return inside
    f.paint(name, where)


def perch_body(f):
    """The high back, the spiky fan and the soft one behind it."""
    f.body(top=[(0, .004), (.03, .030), (.08, .056), (.15, .094), (.25, .137), (.34, .148), (.48, .130), (.62, .094), (.74, .060), (.83, .047)],
           low=[(0, -.014), (.04, -.040), (.10, -.066), (.20, -.094), (.32, -.112), (.46, -.108), (.58, -.083), (.70, -.053), (.83, -.043)],
           wide=[(0, .020), (.05, .045), (.12, .066), (.22, .080), (.34, .080), (.50, .063), (.66, .038), (.83, .008)],
           mid=[(0, -.006), (.1, -.006), (.3, .004), (.83, .002)], stem=.83, blunt=.030, gill=(.215, .045, .006), tip=-.004)
    f.back_fin("sail", .27, .535, [(.245, .220), (.30, .268), (.36, .278), (.43, .250), (.50, .198), (.555, .132)], rays=12, dip=.22, curl=(0, .012, -.012), thick=.008)
    f.back_fin("soft", .55, .725, [(.575, .180), (.63, .174), (.69, .142), (.755, .084)], rays=8, curl=(0, .012, -.01))
    f.back_fin("under", .60, .715, [(.615, -.168), (.66, -.163), (.71, -.128), (.745, -.074)], below=True, rays=7, curl=(0, -.012, -.01))
    f.tail([(.960, .128), (.992, .100), (.966, .040), (.955, 0), (.966, -.040), (.992, -.100), (.960, -.128)], rays=13)
    f.side_fin("arm", (.262, -.018), (.268, -.052), [(.345, .012, .055), (.395, -.022, .064), (.375, -.062, .052), (.320, -.080, .036)], rays=8)
    f.side_fin("hip", (.305, -.092), (.335, -.100), [(.355, -.172, .040), (.390, -.166, .036), (.405, -.136, .022), (.385, -.108, .010)], rays=6, flap=.03)
    f.eye(.094, .026, .036, ahead=.42, up=.05)


SMILE = [(-.01, -.021), (.020, -.023), (.044, -.023), (.060, -.017), (.068, -.006)]


@kind
def perch():
    """Ahven: the high back, dark bands, red fins, and the spiky fan it raises."""
    f = Fish("perch", paints(("c3c062", "95934a"), ("5b7f3c", "3d5c32"), ("f8f0cb", "dacb9d"), ("e8602f", "bb4025"),
                             ("band", "3f5f34", "2b452b"), sail=("93a468", "6b7c4c"), arm=("f0a044", "c97a2c")))
    perch_body(f)
    f.zones(back=[(0, .035), (.1, .050), (.3, .062), (.6, .044), (.83, .016)], belly=[(0, -.030), (.15, -.058), (.40, -.058), (.65, -.026), (.83, -.018)])
    bands(f, "band", [(.285, -.052, .018), (.375, -.078, .020), (.465, -.074, .019), (.555, -.060, .017), (.640, -.040, .015), (.725, -.022, .012)])
    f.fins("tail under hip")
    f.fins("sail soft", "sail")
    f.fins("arm", "arm")
    f.paint("ink", lambda s: ((s.q - .88) / .09) ** 2 + ((s.r - .52) / .36) ** 2 < 1, on="sail")
    f.gloss([(.25, .096), (.40, .096), (.58, .064), (.76, .030)], .0065)
    f.face(mouth=SMILE)
    return f


@kind
def star_perch():
    """Tahtiahven: a perch with a piece of the night sky on its sides."""
    f = Fish("star_perch", paints(("5c64ae", "424888"), ("363c78", "272c5a"), ("b9a8e0", "8f7fb8"), ("8a72cc", "654f9e"), ("line", "8f9ae0", "6a74b8", "glow"), ("star", "fff3a6", "e8d47c", "glow"),
                                  iris=("ffd95e", "d6ab3c")))
    perch_body(f)
    f.zones(back=[(0, .030), (.1, .042), (.3, .052), (.6, .036), (.83, .012)], belly=[(0, -.030), (.15, -.058), (.40, -.066), (.65, -.032), (.83, -.018)])
    f.fins("sail soft under tail arm hip")
    # Two pictures of stars: a dipper and a crown.
    dipper = [(.285, .050), (.345, .020), (.405, .028), (.462, .002), (.520, -.030), (.585, -.022), (.572, .024), (.500, .026)]
    for a, b in zip(dipper, dipper[1:] + [dipper[3]]):
        f.stroke("line", [a, b], .0016, .0016)
    for i, (z, y) in enumerate(dipper):
        f.star("star", z, y, .0185 if i % 3 else .0245, turn=i * .5)
    for i, (z, y, r) in enumerate(((.300, -.040), (.400, -.045), (.655, .010), (.720, -.008), (.640, .046), (.440, .092), (.310, .100), (.560, .070), (.775, .012), (.360, .072)) and
                                  ((.300, -.040, .012), (.400, -.045, .009), (.655, .010, .016), (.725, -.006, .011), (.640, .050, .009), (.440, .090, .012), (.310, .104, .010), (.560, .072, .011), (.780, .014, .008), (.360, .074, .007))):
        f.star("star", z, y, r, tips=4 if i % 2 else 5, deep=.36, turn=i)
    f.paint("star", lambda s: (s.ray < .26) & (s.r > .86), on="sail")
    f.paint("star", lambda s: (np.hypot((s.q - .5) / .5 * .8, s.r - .80) < .085), on="tail")
    for q in (.16, .84):
        f.paint("star", lambda s: np.hypot((s.q - q) * 1.4, s.r - .84) < .075, on="tail")
    f.gloss([(.25, .102), (.40, .106), (.58, .070), (.76, .032)], .005)
    f.face(mouth=SMILE)
    return f


@kind
def ruffe():
    """Kiiski: small, round-eyed and full of spikes, with one long fan."""
    f = Fish("ruffe", paints(("cfa86c", "9d7c4b"), ("8a6a42", "644a30"), ("f7e9c2", "d6c293"), ("dfbd82", "b08f5a"), ("dot", "573d2a", "3f2b20"), ("blush", "a06e5c", "a06e5c", "tone", "soft"),
                             iris=("a98fd0", "7a64a2")))
    f.body(top=[(0, .000), (.04, .044), (.11, .092), (.22, .138), (.33, .142), (.50, .116), (.66, .078), (.82, .044)],
           low=[(0, -.032), (.05, -.064), (.14, -.094), (.28, -.114), (.42, -.108), (.58, -.082), (.72, -.052), (.82, -.042)],
           wide=.60, stem=.82, blunt=.038, gill=(.225, .050, .008), tip=-.014)
    f.back_fin("fan", .245, .725, [(.215, .220), (.27, .302), (.33, .326), (.40, .300), (.47, .240), (.535, .190), (.59, .200), (.66, .192), (.72, .150), (.765, .098)],
               rays=17, dip=lambda q: .30 * smooth(.62, .50, q), curl=(0, .012, -.012), thick=.008)
    f.back_fin("under", .58, .705, [(.565, -.182), (.63, -.176), (.69, -.146), (.745, -.082)], below=True, rays=7, dip=lambda q: .25 * smooth(.35, .25, q), curl=(0, -.012, -.01))
    f.tail_fin(.120, fork=.20, blunt=.10, rays=11)
    f.limb("arm", (.262, -.040), (.270, -.076), .135, -8, 52, side=.8)
    f.limb("hip", (.300, None), (.335, None), .120, 62, 16, rays=6, flap=.03)
    f.eye(.108, .036, .048, ahead=.40, up=.10)
    for y, long in ((-.010, .040), (-.045, .030)):
        p, n = f.on(.268, y)
        f.lathe(p - n * .006, n * .45 + np.array([0, .1, 1.0]), [(0, .010), (long * .5, .0056), (long, .0006)], "belly", sides=5, both=True)
    f.zones(back=[(0, .046), (.12, .074), (.35, .078), (.60, .050), (.82, .016)], belly=[(0, -.040), (.16, -.072), (.40, -.070), (.62, -.046), (.82, -.026)])
    f.fins("fan under tail arm hip")
    f.spots("dot", 44, (.0060, .0125), lambda z, y: .24 < z < .81 and -.045 < y < f.top(z) * .93, 5, apart=1.1, jitter=.4)
    f.spots("dot", 9, (.0050, .0075), lambda z, y: .07 < z < .22 and .060 < y < f.top(z) * .95, 8, apart=1.2)
    for row in (.30, .56, .80):
        f.paint("dot", lambda s: ((np.mod(s.k, 1) - .5) / .24) ** 2 + ((s.r - row) / .070) ** 2 < 1, on="fan")
    f.paint("dot", lambda s: ((np.mod(s.k, 1) - .5) / .30) ** 2 + ((np.mod(s.r * 3.2, 1) - .5) / .26) ** 2 < (s.r > .3), on="tail")
    f.blush(.150, -.036, .026)
    f.gloss([(.25, .094), (.40, .098), (.58, .070), (.76, .036)], .006)
    f.face(mouth=[(-.01, -.026), (.020, -.034), (.044, -.034), (.060, -.020)], thick=.0036)
    return f


@kind
def zander():
    """Kuha: long and grey, with eyes like glass that see in the dark, and rows of dots on its fins."""
    f = Fish("zander", paints(("d3d4a8", "a0a47a"), ("7b8a68", "59664a"), ("fcf5da", "dccfa8"), ("cfcfa0", "a0a276"), ("bar", "86946e", "647152"), iris=("d9f2d2", "a4c8a8")), middle=.44)
    f.body(top=[(0, .006), (.05, .032), (.12, .058), (.24, .098), (.36, .108), (.52, .092), (.68, .062), (.84, .036)],
           low=[(0, -.024), (.05, -.044), (.15, -.070), (.30, -.092), (.46, -.090), (.62, -.068), (.76, -.044), (.84, -.036)],
           wide=.58, stem=.84, blunt=.028, gill=(.225, .046, .006), tip=-.008)
    f.back_fin("spiny", .275, .485, [(.262, .176), (.31, .216), (.37, .216), (.43, .188), (.50, .128)], rays=11, dip=.24, curl=(0, .012, -.012), thick=.007)
    f.dorsal("soft", .515, .715, .098, back=.36, lean=.030, trail=.030, hollow=.02, rays=11)
    f.dorsal("under", .590, .690, .088, back=.42, lean=.030, trail=.030, below=True, rays=7)
    f.tail_fin(.122, fork=.40, blunt=.08)
    f.limb("arm", (.262, -.046), (.270, -.074), .110, 2, 46)
    f.limb("hip", (.300, None), (.332, None), .104, 56, 14, rays=6, flap=.03)
    f.eye(.102, .024, .034, ahead=.38, up=.05)
    f.zones(back=[(0, .022), (.12, .036), (.35, .052), (.60, .034), (.84, .012)], belly=[(0, -.036), (.16, -.056), (.40, -.054), (.62, -.036), (.84, -.018)])
    bands(f, "bar", [(.300, -.030, .014), (.365, -.038, .015), (.430, -.040, .015), (.495, -.038, .014), (.560, -.034, .013), (.625, -.028, .012), (.690, -.022, .011), (.755, -.016, .010)], top=.12, shake=.014)
    f.fins("spiny soft under tail arm hip")
    for on, rows in (("spiny", (.26, .50, .74)), ("soft", (.24, .46, .68, .88)), ("tail", (.42, .60, .78, .93))):
        for r in rows:
            f.paint("ink", lambda s: ((np.mod(s.k, 1) - .5) / .28) ** 2 + ((s.r - r) / .062) ** 2 < 1, on=on)
    f.gloss([(.25, .066), (.40, .074), (.56, .056), (.78, .026)], .006)
    f.face(mouth=[(-.01, -.026), (.030, -.034), (.075, -.034), (.100, -.018)], thick=.0034, pupil=.52)
    # One small tooth shows.
    f.paint("light", lambda s: (np.abs(s.z - .048) < (s.y + .050) * .32) & (s.y < -.035) & (s.y > -.050))
    return f


@kind
def stickleback():
    """Kolmipiikki: three spines, a thin tail and, on the father, a red throat and a blue eye."""
    f = Fish("stickleback", paints(("bcd6c0", "87a692"), ("4f8a82", "376660"), ("f2563a", "bd3a28"), ("e8d08c", "b99f5f"), ("plate", "e4f0da", "aec4b0"), ("blush", "a06e5c", "a06e5c", "tone", "soft"),
                                   iris=("58c0e6", "3a8fb6")), beat=(.014, .30, .115, 2.0))
    f.body(top=[(0, .014), (.05, .058), (.13, .094), (.26, .126), (.40, .122), (.56, .084), (.70, .036), (.84, .020)],
           low=[(0, -.020), (.05, -.058), (.15, -.102), (.30, -.130), (.44, -.120), (.58, -.078), (.72, -.034), (.84, -.020)],
           wide=.56, stem=.84, blunt=.036, gill=(.225, .044, .007), tip=-.004)
    for i, (z, high) in enumerate(((.275, .125), (.385, .125), (.500, .070))):
        f.dorsal("spine%d" % i, z, z + .055, high, back=.10, lean=.040, trail=.004, hollow=.30, rays=4, rows=3, thick=.012)
    f.dorsal("soft", .555, .735, .088, back=.30, lean=.030, trail=.020, rays=8)
    f.dorsal("under", .570, .735, .080, back=.30, lean=.030, trail=.020, below=True, rays=8)
    f.tail_fin(.094, fork=.08, blunt=.10, rays=9)
    f.limb("arm", (.255, -.036), (.262, -.082), .130, -6, 50, side=.86, rays=8, flap=.07)
    f.dorsal("sting", .345, .375, .085, back=.12, lean=.030, trail=.010, below=True, rays=4, rows=3, thick=.012)
    f.eye(.104, .024, .048, ahead=.42)
    f.zones(back=[(0, .046), (.12, .060), (.35, .054), (.60, .028), (.84, .008)], belly=[(0, -.020), (.10, -.034), (.22, -.044), (.32, -.074), (.42, -.100), (.56, -.080), (.84, -.040)])
    f.paint("plate", lambda s: (np.mod(s.z + .12 * s.y, .042) < .016) & (np.abs(s.y + .010) < .062 - .070 * np.maximum(0, s.z - .32)) & (s.z > .26) & (s.z < .80))
    f.fins("spine0 spine1 spine2 soft under tail arm sting")
    f.blush(.155, -.028, .022)
    f.gloss([(.25, .086), (.40, .086), (.56, .052)], .006, pieces=((0, .6), (.68, 1)))
    f.face(mouth=[(-.01, -.012), (.018, -.020), (.036, -.018), (.050, -.004)], thick=.0040)
    return f


@kind
def sculpin():
    """Kivisimppu: a wide flat head, fins like fans and the colours of the river stones."""
    f = Fish("sculpin", paints(("d3b17c", "a28456"), ("9a7448", "715234"), ("f7ebca", "d8c49a"), ("e8cb94", "bb9b66"), ("saddle", "6b4e36", "4c3627"), ("blush", "a06e5c", "a06e5c", "tone", "soft"),
                               iris=("f0b24a", "c0832e")), middle=.40, beat=(.012, .34, .12, 1.8))
    f.body(top=[(0, .018), (.05, .060), (.12, .092), (.22, .108), (.36, .098), (.54, .068), (.70, .048), (.82, .040)],
           low=[(0, -.030), (.05, -.058), (.14, -.080), (.28, -.088), (.44, -.074), (.60, -.052), (.72, -.042), (.82, -.038)],
           wide=[(0, .050), (.04, .092), (.10, .130), (.18, .150), (.28, .132), (.42, .090), (.58, .054), (.72, .030), (.82, .008)],
           stem=.82, blunt=.050, gill=(.215, .046, .008), tip=-.010, mid=[(0, -.012), (.2, -.020), (.5, -.004), (.82, 0)])
    f.dorsal("first", .265, .410, .070, back=.62, lean=.018, trail=.018, hollow=-.25, peak=.4, front=.6, rays=8, dip=.16)
    f.dorsal("second", .435, .735, .092, back=.50, lean=.030, trail=.030, hollow=-.18, peak=.2, front=.7, rays=13)
    f.dorsal("under", .480, .730, .074, back=.55, lean=.028, trail=.030, hollow=-.14, peak=.2, front=.7, below=True, rays=11)
    f.tail_fin(.096, fork=-.14, blunt=.14, rays=9)
    f.limb("arm", (.225, .010), (.245, -.050), .205, -34, 62, out=.85, side=.88, rays=12, flap=.05, curl=(.03, 0, 0))
    f.limb("hip", (.255, None), (.285, None), .100, 66, 26, rays=5, flap=.02)
    f.eye(.110, .070, .040, ahead=.30, up=.55)
    f.zones(back=[(0, .040), (.12, .050), (.35, .040), (.60, .026), (.82, .010)], belly=[(0, -.040), (.16, -.054), (.40, -.050), (.62, -.036), (.82, -.026)])
    for i, (z, wide) in enumerate(((.250, .040), (.420, .044), (.590, .040), (.745, .030))):
        f.paint("saddle", lambda s: np.abs(s.z - z + .16 * (s.y - .05) + .012 * noise(s.p, 26, i)) < wide * smooth(-.060, .085, s.y) ** .8)
    f.marbled("saddle", 26, .62, 5, where=lambda s: (s.z > .05) & (s.y > -.020))
    f.fins("first second under tail arm hip")
    for on, n in (("first", 2), ("second", 3), ("under", 3), ("tail", 4), ("arm", 4)):
        f.paint("saddle", lambda s: (np.mod(s.r * n + .10 * np.sin(s.k * 3), 1) < .32) & (s.r > .18) & (np.abs(np.mod(s.k, 1) - .5) > .18), on=on)
    f.blush(.150, -.020, .024)
    f.gloss([(.18, .086), (.34, .080), (.52, .056)], .006, pieces=((0, .5), (.58, 1)))
    f.face(mouth=[(-.01, -.030), (.022, -.034), (.052, -.034), (.080, -.016)], thick=.0042, gill=(.3, .85))
    return f
