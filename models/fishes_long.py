"""The long ones: pike, eel, burbot, cod."""
import numpy as np

from fish_shapes import Fish, noise, paints, shelf, smooth

MODELS, kind = shelf()

BLUSH = ("a06e5c", "a06e5c", "tone", "soft")


def pike_body(f):
    """An arrow with a duck's beak: its fins are far back, for the leap."""
    f.body(top=[(0, .010), (.04, .021), (.09, .030), (.15, .044), (.22, .066), (.34, .084), (.52, .086), (.66, .078), (.78, .050), (.86, .038)],
           low=[(0, -.018), (.04, -.030), (.10, -.042), (.18, -.062), (.30, -.080), (.50, -.085), (.66, -.074), (.78, -.046), (.86, -.038)],
           wide=[(0, .030), (.03, .040), (.08, .040), (.14, .041), (.20, .050), (.32, .060), (.55, .060), (.70, .046), (.86, .008)],
           stem=.86, blunt=.028, gill=(.225, .040, .006), tip=-.006, rings=27)


@kind
def pike():
    """Hauki: the green hunter that lurks among the reeds."""
    f = Fish("pike", paints(("8fab50", "657d38"), ("4c7139", "35522c"), ("faf2cc", "d6c796"), ("d08a42", "9c612d"), ("pale", "f0eaae", "c3ba7e"), iris=("f6cc4a", "c5982e")), middle=.46)
    pike_body(f)
    f.dorsal("sail", .665, .775, .108, back=.62, lean=.045, trail=.045, hollow=-.10, peak=.15, front=.85)
    f.dorsal("under", .685, .780, .100, back=.60, lean=.040, trail=.040, hollow=-.10, peak=.15, front=.85, below=True)
    f.tail_fin(.132, fork=.42, blunt=.08)
    f.limb("arm", (.255, -.046), (.263, -.072), .100, 6, 50)
    f.limb("hip", (.470, None), (.500, None), .092, 60, 18, rays=6, flap=.03)
    f.eye(.142, .030, .0265, ahead=.32, up=.22)
    f.zones(back=[(0, .000), (.10, .016), (.22, .036), (.50, .048), (.70, .036), (.86, .012)], belly=[(0, -.024), (.12, -.038), (.30, -.048), (.50, -.052), (.70, -.040), (.86, -.022)])
    f.fins("sail under tail arm hip")
    rows = [(z + (.020 if k % 2 else 0), y) for k, y in enumerate((.052, .026, .000, -.026)) for z in np.arange(.262, .85, .044)]
    f.paint("pale", lambda s: np.any([((s.z - z - .2 * (s.y - y)) / .0135) ** 2 + ((s.y - y * (1 - .45 * max(0, z - .62) / .24)) / .0068) ** 2 < 1 + .5 * noise(s.p, 60, i) for i, (z, y) in enumerate(rows)], axis=0))
    f.paint("pale", lambda s: (np.abs(s.y + .008 + .10 * (s.z - .19)) < .0050) & (s.z > .165) & (s.z < .222))
    for on in ("sail", "under", "tail"):
        f.paint("ink", lambda s: (np.mod(s.r * 3.4 + .12 * np.sin(s.k * 2.1), 1) < .30) & (s.r > .30) & (np.abs(np.mod(s.k, 1) - .5) < .34), on=on)
    f.gloss([(.25, .058), (.42, .068), (.62, .060), (.80, .030)], .005)
    f.face(mouth=[(-.01, -.014), (.035, -.019), (.080, -.022), (.112, -.012)], thick=.0032, nostril=(.090, .020))
    return f


@kind
def eel():
    """Ankerias: a ribbon that can crawl over wet grass."""
    f = Fish("eel", paints(("7d8a52", "586339"), ("4f5a3c", "394129"), ("f3e3a0", "cbb56f"), ("5f6a45", "444c33"), ("blush", *BLUSH), iris=("f4cf60", "c39c3c")), middle=.46, size=320, long=.62, beat=(.030, .10, .085, .8))
    f.body(top=[(0, .016), (.025, .040), (.07, .054), (.15, .054), (.45, .053), (.70, .043), (.88, .026), (.965, .010)],
           low=[(0, -.016), (.025, -.036), (.07, -.050), (.18, -.056), (.45, -.056), (.70, -.043), (.88, -.026), (.965, -.010)],
           wide=.86, stem=.965, blunt=.026, gill=None, tip=.000, rings=34, sides=8, part=(None, 46))
    f.dorsal("sail", .30, .955, .030, back=.62, lean=.020, trail=.020, hollow=-.10, peak=.08, front=.30, rays=27, rows=3, tile=(150, 12), sink=.006)
    f.dorsal("under", .42, .955, .028, back=.62, lean=.020, trail=.020, hollow=-.10, peak=.08, front=.30, below=True, rays=23, rows=3, tile=(130, 12), sink=.006)
    f.tail_fin(.026, fork=-.30, blunt=.2, rays=7)
    f.limb("arm", (.140, .000), (.148, -.024), .066, -10, 50, side=.84, rays=6, flap=.02)
    f.eye(.060, .020, .0270, ahead=.40, up=.12, sides=12)
    f.zones(back=[(0, .014), (.10, .020), (.50, .020), (.96, .004)], belly=[(0, -.010), (.10, -.016), (.50, -.018), (.80, -.012), (.96, -.006)], soft=.005, lumps=20)
    f.fins("sail under tail arm")
    f.blush(.092, -.018, .017)
    f.gloss([(.12, .028), (.40, .030), (.70, .024), (.90, .012)], .0035, pieces=((0, .3), (.33, .37), (.42, .70), (.75, .95)))
    f.face(mouth=[(-.005, -.008), (.022, -.014), (.048, -.013), (.062, -.002)], thick=.0036, thin=.0016)
    f.paint("ink", lambda s: (np.abs(s.z - .122 - .004 * np.cos(s.y * 90)) < .0020) & (s.y < .014) & (s.y > -.026))
    f.warp = lambda p: p + np.stack([.050 * np.sin((p[:, 2] - .10) * 7.6) * smooth(.02, .30, p[:, 2]),
                                     .062 * np.sin((p[:, 2] - .04) * 7.9) * smooth(.0, .24, p[:, 2]), .04 * (p[:, 2] - .5)], -1)
    return f


@kind
def burbot():
    """Made: marbled brown, one whisker on its chin; it loves the winter."""
    f = Fish("burbot", paints(("c4a65e", "947a42"), ("8a6f3e", "63502f"), ("f8ebc4", "d6c290"), ("a98a4c", "7c6436"), ("cloud", "5f4c31", "443625"), ("blush", *BLUSH), iris=("f3c75a", "c1953a")),
             middle=.40, beat=(.022, .22, .115, 1.5), long=.95)
    f.body(top=[(0, .012), (.045, .046), (.12, .070), (.22, .094), (.34, .096), (.50, .076), (.70, .050), (.90, .028)],
           low=[(0, -.030), (.05, -.058), (.14, -.078), (.27, -.104), (.40, -.100), (.55, -.070), (.72, -.046), (.90, -.026)],
           wide=[(0, .044), (.05, .080), (.12, .100), (.20, .100), (.32, .086), (.50, .056), (.70, .032), (.90, .007)],
           stem=.90, blunt=.044, gill=(.225, .044, .007), tip=-.006, rings=27)
    f.dorsal("first", .330, .400, .066, back=.60, lean=.022, trail=.026, hollow=-.20, peak=.3, front=.65, rays=6)
    f.dorsal("second", .425, .885, .058, back=.62, lean=.028, trail=.022, hollow=-.14, peak=.14, front=.6, rays=19)
    f.dorsal("under", .480, .885, .050, back=.62, lean=.026, trail=.022, hollow=-.14, peak=.14, front=.6, below=True, rays=17)
    f.tail_fin(.070, fork=-.35, blunt=.16, rays=9)
    f.limb("arm", (.262, -.020), (.272, -.058), .118, -14, 48, side=.84, rays=8)
    f.limb("hip", (.215, None), (.240, None), .092, 60, 30, rays=5, flap=.03, power=1.2)
    f.eye(.098, .040, .028, ahead=.36, up=.20)
    f.hose("whisker", [(0, -.054, .030), (.004, -.078, .034), (0, -.104, .046)], [.0070, .0050, .0022], "belly", sides=6, steps=5)
    f.zones(back=[(0, .034), (.12, .044), (.35, .054), (.60, .034), (.90, .010)], belly=[(0, -.036), (.16, -.056), (.35, -.066), (.55, -.044), (.90, -.018)])
    f.fins("first second under tail arm hip")
    f.marbled("cloud", 17, .16, 3, on="body", where=lambda s: (s.y > -.036 + .02 * s.z) & (s.z > .17), stretch=(1, 1.1, .75))
    f.marbled("cloud", 20, .26, 9, on="first second under tail arm")
    f.blush(.140, -.022, .022)
    f.gloss([(.22, .070), (.36, .070), (.54, .050), (.80, .026)], .0055)
    f.face(mouth=[(-.01, -.028), (.024, -.033), (.058, -.032), (.080, -.016)], thick=.0040, gill=(.28, .86))
    return f


@kind
def cod():
    """Turska: three fins on the back and a beard."""
    f = Fish("cod", paints(("b9b47c", "8b8759"), ("76793f", "55582f"), ("fbf4da", "dccfa9"), ("a39d62", "787348"), ("cloud", "8d7a3e", "685a2f"), ("line", "f6eecb", "cfc294"), ("blush", *BLUSH), iris=("f5d873", "c6a647")))
    f.body(top=[(0, .012), (.045, .052), (.13, .088), (.25, .122), (.38, .120), (.54, .088), (.70, .052), (.84, .031)],
           low=[(0, -.030), (.05, -.060), (.15, -.094), (.30, -.122), (.44, -.114), (.58, -.080), (.72, -.044), (.84, -.029)],
           wide=.64, stem=.84, blunt=.042, gill=(.235, .046, .007), tip=-.008)
    f.dorsal("one", .265, .380, .118, back=.16, lean=.045, trail=.020, hollow=.10, rays=8)
    f.dorsal("two", .405, .560, .096, back=.16, lean=.040, trail=.012, hollow=.12, rays=9)
    f.dorsal("three", .580, .725, .078, back=.18, lean=.034, trail=.016, hollow=.12, rays=8)
    f.dorsal("four", .455, .590, .092, back=.16, lean=.036, trail=.010, hollow=.12, below=True, rays=8)
    f.dorsal("five", .610, .725, .076, back=.18, lean=.030, trail=.016, hollow=.12, below=True, rays=7)
    f.tail_fin(.108, fork=.10, blunt=.08, rays=11)
    f.limb("arm", (.272, -.034), (.281, -.068), .115, -4, 46, side=.80)
    f.limb("hip", (.240, None), (.265, None), .084, 56, 26, rays=5, flap=.03, power=1.2)
    f.eye(.104, .036, .036, ahead=.38)
    f.hose("whisker", [(0, -.062, .040), (.003, -.082, .042), (0, -.106, .054)], [.0070, .0050, .0022], "belly", sides=6, steps=5)
    f.zones(back=[(0, .038), (.12, .054), (.35, .066), (.60, .038), (.84, .010)], belly=[(0, -.040), (.16, -.066), (.40, -.068), (.62, -.040), (.84, -.018)])
    f.fins("one two three four five tail arm hip")
    f.marbled("cloud", 24, .30, 4, where=lambda s: (s.y > -.04) & (s.z > .22))
    f.side_line([(.235, .050), (.34, .056), (.46, .038), (.58, .006), (.70, -.002), (.84, .000)], .0052, "line")
    f.blush(.150, -.032, .024)
    f.gloss([(.25, .092), (.40, .094), (.56, .066)], .006, pieces=((0, .55), (.63, 1)))
    f.face(mouth=[(-.01, -.032), (.026, -.040), (.060, -.040), (.084, -.022)], thick=.0040)
    return f
