"""Salmon and trout and their silvery cousins: a little fat fin behind the one on the back."""
import numpy as np

from fish_shapes import Fish, noise, paints, shelf, smooth

MODELS, kind = shelf()

BLUSH = ("a06e5c", "a06e5c", "tone", "soft")


def trout_like(name, colors, deep=1.0, long_jaw=.105, stem=.84, eye=.030, tail=.135, fork=.22, sail=.112, gill=.225, **more):
    """The body and the fins that they all have."""
    f = Fish(name, colors, **more)
    k = deep
    f.body(top=[(0, .012), (.045, .050 * (k + 1) / 2), (.12, .084 * k), (.26, .116 * k), (.40, .118 * k), (.56, .096 * k), (.72, .062 * (k + 1) / 2), (stem, .047)],
           low=[(0, -.024), (.05, -.052), (.15, -.084 * (k + 1) / 2), (.30, -.110 * k), (.46, -.108 * k), (.62, -.082 * k), (.76, -.053), (stem, -.045)],
           wide=.60, stem=stem, blunt=.036, gill=(gill, .045, .006), tip=-.002)
    f.dorsal("sail", .39, .52, sail, back=.50, lean=.040, trail=.040, hollow=.02)
    f.dorsal("fat", .700, .728, .040, back=.80, lean=.030, trail=.036, hollow=-.35, rays=5, rows=3)
    f.dorsal("under", .645, .735, .096, back=.42, lean=.035, trail=.025, hollow=.05, below=True, rays=7)
    f.tail_fin(tail, fork=fork, blunt=.08)
    f.limb("arm", (gill + .035, -.058), (gill + .044, -.088), .118, 6, 48)
    f.limb("hip", (.465, None), (.495, None), .088, 60, 18, flap=.03, rays=6)
    f.eye(.088, .024, eye, ahead=.40)
    return f


def trout_face(f, jaw=.105, **how):
    f.face(mouth=[(-.01, -.020), (.030, -.026), (jaw * .70, -.030), (jaw, -.018)], **how)


@kind
def trout():
    """Taimen: golden, with black and red spots in pale rings."""
    f = trout_like("trout", paints(("e0bd6e", "b0904c"), ("84733f", "5e502d"), ("faefc8", "dcc998"), ("cf8c48", "9f6533"),
                                   ("halo", "f6e3a6", "d0b574"), ("red", "d8452e", "a63022"), iris=("f0b94c", "bf882e")))
    f.zones(back=[(0, .030), (.12, .054), (.35, .066), (.60, .046), (.84, .016)], belly=[(0, -.036), (.16, -.066), (.40, -.070), (.62, -.046), (.84, -.026)])
    f.fins("sail fat under tail arm hip")
    f.spots("red", 13, (.0085, .0115), lambda z, y: .26 < z < .80 and -.048 < y < .022 * (1 - z * .5), 4, ring=("halo", .0062))
    f.spots("ink", 30, (.0062, .0108), lambda z, y: (.12 < z < .80) and .028 < f.level(z, y) * .1 < .092, 7, apart=1.6)
    f.spots("ink", 7, (.0075, .0100), lambda z, y: .40 < z < .60 and .125 < y < .215, 9, on="sail", apart=1.4)
    f.gloss([(.24, .080), (.40, .088), (.56, .068), (.76, .036)], .006)
    trout_face(f)
    return f


@kind
def brook_trout():
    """Purotaimen: small all its life, with the finger marks of its childhood."""
    f = trout_like("brook_trout", paints(("efd57e", "bfa455"), ("8c9348", "646d35"), ("fff3cf", "e0cd9c"), ("f0a54e", "c17a35"),
                                         ("mark", "7d97a6", "587183"), ("red", "e04a30", "ae3324"), ("blush", *BLUSH), iris=("f7cf62", "c99f3f")), deep=1.12, eye=.041)
    f.zones(back=[(0, .038), (.12, .066), (.35, .080), (.60, .056), (.84, .018)], belly=[(0, -.036), (.16, -.070), (.40, -.080), (.62, -.054), (.84, -.028)])
    f.fins("sail fat under tail arm hip")
    f.fins("fat", "red", rays=False)
    marks = [(z, .004, .017, .041 - .026 * max(0, z - .35)) for z in np.arange(.275, .82, .068)]
    f.paint("mark", lambda s: np.any([((s.z - z - .25 * (s.y - y)) / a) ** 2 + ((s.y - y) / b) ** 2 < 1 + .25 * noise(s.p, 36, i) for i, (z, y, a, b) in enumerate(marks)], axis=0))
    f.spots("red", 9, (.0085, .0105), lambda z, y: any(abs(z - m[0] - .034) < .006 for m in marks) and -.030 < y < .034, 3, apart=1.2)
    f.spots("ink", 16, (.0065, .0095), lambda z, y: .13 < z < .78 and .052 < f.level(z, y) * .1 < .092, 6, apart=1.8)
    f.blush(.132, -.036, .026)
    f.gloss([(.24, .094), (.40, .100), (.56, .078), (.76, .038)], .007)
    trout_face(f, .098)
    return f


@kind
def char():
    """Nieria: a red belly, pale dots and white edges on its fins."""
    f = trout_like("char", paints(("7fa38c", "587c69"), ("3f6f64", "2a4f49"), ("ef6a3e", "c04a2b"), ("e4562f", "b03a22"), ("dot", "f7dfae", "d4b57f"),
                                  iris=("f4d06a", "c49d40")), deep=1.02, fork=.40, sail=.108)
    f.zones(back=[(0, .026), (.12, .046), (.35, .056), (.60, .036), (.84, .010)], belly=[(0, -.026), (.16, -.040), (.40, -.034), (.62, -.020), (.84, -.012)])
    f.fins("sail fat", "back")
    f.fins("under tail arm hip")
    for fin in ("under", "arm", "hip"):
        f.paint("light", lambda s: s.q < .10 + .06 * s.r, on=fin)
    f.spots("dot", 46, (.0052, .0088), lambda z, y: .23 < z < .82 and -.028 < y < f.top(z) * .80, 5, apart=1.5)
    f.gloss([(.24, .082), (.40, .088), (.56, .068), (.76, .034)], .006)
    trout_face(f)
    return f


@kind
def salmon():
    """Lohi: the strong traveller of the sea."""
    f = trout_like("salmon", paints(("dfe4e2", "a9b6ba"), ("4a7f92", "315c6e"), ("f9b7a0", "d98b76"), ("6c8f9c", "4a6b79"), ("blush", *BLUSH),
                                    iris=("f1d27a", "bf9f4e")), deep=1.14, fork=.36, tail=.150, eye=.026, long_jaw=.12)
    f.zones(back=[(0, .022), (.12, .040), (.35, .052), (.60, .034), (.84, .010)], belly=[(0, -.032), (.16, -.056), (.40, -.052), (.62, -.030), (.84, -.018)])
    f.fins("sail fat under tail arm hip")
    f.crosses("ink", f.strewn(22, .034, lambda z, y: .10 < z < .78 and .30 < f.level(z, y) < .84, 8), .0085, .0032)
    f.scales(where=lambda s: (s.y > -.05) & (s.y < .05), long=.026, high=.026, thick=.0018)
    f.gloss([(.24, .092), (.40, .100), (.56, .078), (.76, .038)], .007)
    f.blush(.140, -.032, .026)
    trout_face(f, .115, thick=.0034)
    return f


@kind
def lake_salmon():
    """Jarvilohi: the rarest salmon of the world, slim and violet as an evening on Saimaa."""
    f = trout_like("lake_salmon", paints(("e6e0ea", "b3abc2"), ("5b5f93", "40426e"), ("fff2ea", "e2cbc4"), ("8d86b0", "655f88"), ("glow", "eab2cc", "c286a4"),
                                         iris=("f3d98f", "c4a75c")), deep=.92, fork=.52, tail=.152, eye=.028)
    f.zones(back=[(0, .024), (.12, .042), (.35, .050), (.60, .034), (.84, .012)], belly=[(0, -.036), (.16, -.064), (.40, -.068), (.62, -.046), (.84, -.026)])
    f.fins("sail fat under tail arm hip")
    f.paint("glow", lambda s: (np.abs(s.y + .008 - .010 * np.sin(s.z * 9)) < .020 * np.sin(np.clip((s.z - .10) / .74, 0, 1) * np.pi) ** .6) & (s.z > .10))
    f.crosses("ink", f.strewn(30, .036, lambda z, y: .22 < z < .82 and -.012 < y < f.top(z) * .82, 21), .0115, .0036)
    f.gloss([(.24, .070), (.40, .076), (.56, .060), (.76, .034)], .006)
    trout_face(f, .100)
    return f


@kind
def whitefish():
    """Siika: silver, a long nose over a small mouth, dark tips on its fins."""
    f = Fish("whitefish", paints(("e9ece6", "b4bdbd"), ("7b93a0", "56707e"), ("fffaea", "e0d9c4"), ("a9b6b8", "7f8e94"), ("tip", "4e5f6b", "38464f"), iris=("f2e3a4", "c4b06c")))
    f.body(top=[(0, .004), (.045, .036), (.12, .072), (.24, .118), (.36, .130), (.52, .108), (.68, .070), (.82, .042)],
           low=[(0, -.016), (.05, -.046), (.15, -.078), (.32, -.110), (.46, -.108), (.62, -.080), (.74, -.050), (.82, -.040)],
           wide=.54, stem=.82, blunt=.026, gill=(.190, .042, .006), tip=.000)
    f.dorsal("sail", .385, .490, .128, back=.34, lean=.050, trail=.030, hollow=.06)
    f.dorsal("fat", .690, .715, .040, back=.80, lean=.028, trail=.034, hollow=-.35, rays=5, rows=3)
    f.dorsal("under", .635, .725, .090, back=.36, lean=.035, trail=.02, below=True, rays=7)
    f.tail_fin(.146, fork=.58)
    f.limb("arm", (.222, -.052), (.231, -.080), .118, 2, 44)
    f.limb("hip", (.435, None), (.465, None), .092, 62, 18, flap=.03, rays=6)
    f.eye(.082, .018, .032, ahead=.38)
    f.zones(back=[(0, .020), (.12, .046), (.35, .066), (.60, .044), (.82, .014)], belly=[(0, -.034), (.16, -.064), (.40, -.074), (.62, -.048), (.82, -.024)])
    f.fins("sail fat under tail arm hip")
    f.paint("tip", lambda s: s.r > .60 + .05 * np.cos(s.k * 6.28), on="sail under tail arm hip")
    f.scales(where=lambda s: s.y > -.06, long=.027, high=.027, thick=.0018)
    f.side_line([(.21, .018), (.40, .004), (.60, .002), (.82, .000)], .0022, dash=.020)
    f.gloss([(.23, .088), (.38, .098), (.55, .078), (.75, .036)], .007)
    f.face(mouth=[(.012, -.024), (.028, -.032), (.044, -.030), (.052, -.020)], nostril=(.026, .008))
    return f


@kind
def vendace():
    """Muikku: small and slim, gleaming violet and green, its chin a little forward."""
    f = Fish("vendace", paints(("f0ecec", "bdb8c8"), ("4f9a92", "35716e"), ("fffaf0", "e2d8cc"), ("f0dfa0", "c5b071"), ("sheen", "cdb4e2", "9d86ba"), iris=("fbe69a", "cfb35c")))
    f.body(top=[(0, .010), (.04, .034), (.12, .062), (.28, .090), (.44, .088), (.62, .064), (.82, .032)],
           low=[(0, -.012), (.04, -.036), (.13, -.062), (.30, -.090), (.46, -.090), (.62, -.064), (.82, -.030)],
           wide=.58, stem=.82, blunt=.024, gill=(.185, .036, .005), tip=-.004)
    f.dorsal("sail", .410, .500, .110, back=.36, lean=.045, trail=.028, hollow=.06, rays=8)
    f.dorsal("fat", .690, .712, .034, back=.80, lean=.025, trail=.030, hollow=-.35, rays=5, rows=3)
    f.dorsal("under", .640, .725, .078, back=.36, lean=.030, trail=.02, below=True, rays=7)
    f.tail_fin(.128, fork=.60)
    f.limb("arm", (.212, -.044), (.220, -.068), .112, 2, 42)
    f.limb("hip", (.435, None), (.460, None), .080, 60, 18, flap=.03, rays=5)
    f.eye(.074, .014, .040, ahead=.38)
    f.zones(back=[(0, .022), (.12, .036), (.35, .046), (.60, .030), (.82, .010)], belly=[(0, -.030), (.16, -.056), (.40, -.066), (.62, -.042), (.82, -.018)], soft=.008)
    f.fins("sail fat under tail arm hip")
    f.paint("sheen", lambda s: (np.abs(s.y - .016 + .010 * s.z) < .018 * np.sin(np.clip((s.z - .17) / .66, 0, 1) * np.pi) ** .5) & (s.z > .17))
    f.gloss([(.22, .056), (.38, .066), (.56, .050), (.76, .022)], .006)
    f.gloss([(.24, -.026), (.42, -.034), (.60, -.022)], .006, pieces=((0, .5), (.58, 1)))
    f.face(mouth=[(-.012, -.004), (.012, -.018), (.030, -.022)], thick=.0030)
    return f


@kind
def grayling():
    """Harjus: the flag on its back is dotted with red and blue."""
    f = Fish("grayling", paints(("c6cdc4", "95a09e"), ("6d7f8c", "4c5d6a"), ("f8efd2", "d8c8a2"), ("a98a9c", "7e6276"), ("flag", "7f7298", "5b5074"), ("rose", "e8553f", "b5382c"), ("sky", "62c4c8", "3d959d"),
                                iris=("f5dc74", "c6a645")))
    f.body(top=[(0, .006), (.045, .040), (.12, .076), (.24, .116), (.36, .124), (.52, .104), (.68, .068), (.82, .042)],
           low=[(0, -.020), (.05, -.046), (.15, -.074), (.32, -.100), (.46, -.098), (.62, -.074), (.74, -.048), (.82, -.040)],
           wide=.56, stem=.82, blunt=.030, gill=(.195, .042, .006), tip=-.004)
    f.dorsal("flag_fin", .285, .520, .205, back=.86, lean=.030, trail=.115, hollow=-.10, peak=.30, front=.62, rays=15, rows=4)
    f.dorsal("fat", .690, .715, .038, back=.80, lean=.028, trail=.034, hollow=-.35, rays=5, rows=3)
    f.dorsal("under", .640, .725, .088, back=.40, lean=.035, trail=.02, below=True, rays=7)
    f.tail_fin(.138, fork=.48)
    f.limb("arm", (.226, -.048), (.235, -.076), .112, 2, 44)
    f.limb("hip", (.420, None), (.455, None), .110, 62, 18, flap=.03, rays=7)
    f.eye(.082, .020, .034, ahead=.38)
    f.zones(back=[(0, .024), (.12, .044), (.35, .056), (.60, .036), (.82, .012)], belly=[(0, -.034), (.16, -.060), (.40, -.068), (.62, -.046), (.82, -.024)])
    f.fins("fat under tail arm hip")
    f.fins("flag_fin", "flag")
    for row, (r, size) in enumerate(((.24, .10), (.46, .115), (.68, .13), (.88, .12))):
        shift = .5 * (row % 2)
        f.paint("rose" if row % 2 == 0 else "sky", lambda s: ((np.mod(s.k + shift, 1) - .5) / .30) ** 2 + ((s.r - r - .02 * np.sin(s.k)) / (size * .62)) ** 2 < 1, on="flag_fin")
    f.paint("rose", lambda s: s.r > .965, on="flag_fin")
    f.scales(where=lambda s: s.y > -.055, long=.026, high=.026, thick=.0020)
    f.spots("ink", 10, (.0050, .0070), lambda z, y: .21 < z < .42 and -.03 < y < .06, 4, apart=2.2)
    f.gloss([(.23, .078), (.36, .088), (.55, .068), (.75, .032)], .006)
    f.face(mouth=[(-.005, -.022), (.018, -.028), (.036, -.027), (.047, -.016)])
    return f


@kind
def herring():
    """Silakka: a small blue and silver one with its chin forward."""
    f = Fish("herring", paints(("e8eff0", "aebfca"), ("3f7fb0", "295a84"), ("fffbee", "dcdcd4"), ("a7c4d2", "7a9aac"), ("cheek", "f2cf8e", "cda463"), iris=("fdf0b8", "d0bb74")))
    f.body(top=[(0, .012), (.04, .036), (.12, .064), (.28, .094), (.42, .096), (.60, .070), (.82, .032)],
           low=[(0, -.016), (.04, -.044), (.13, -.080), (.30, -.120), (.44, -.120), (.60, -.084), (.74, -.046), (.82, -.030)],
           wide=.46, stem=.82, blunt=.026, gill=(.205, .038, .006), tip=-.004)
    f.dorsal("sail", .425, .540, .096, back=.42, lean=.040, trail=.030, hollow=.08)
    f.dorsal("under", .660, .760, .058, back=.34, lean=.024, trail=.016, below=True, rays=8)
    f.tail_fin(.138, fork=.62)
    f.limb("arm", (.236, -.066), (.245, -.092), .108, 4, 40)
    f.limb("hip", (.480, None), (.502, None), .058, 60, 18, flap=.02, rays=5)
    f.eye(.084, .014, .042, ahead=.36)
    f.zones(back=[(0, .026), (.12, .038), (.35, .042), (.60, .026), (.82, .008)], belly=[(0, -.036), (.16, -.072), (.40, -.088), (.62, -.056), (.82, -.018)], soft=.008)
    f.fins("sail under tail arm hip")
    f.scales(where=lambda s: (s.y > -.085), long=.040, high=.038, thick=.0024)
    f.paint("cheek", lambda s: ((s.z - .150) / .034) ** 2 + ((s.y + .034) / .030) ** 2 < 1 + .3 * noise(s.p, 40, 2))
    f.gloss([(.24, .062), (.40, .068), (.58, .050), (.76, .020)], .007)
    f.face(mouth=[(-.012, -.002), (.012, -.018), (.034, -.026)], thick=.0032)
    return f
