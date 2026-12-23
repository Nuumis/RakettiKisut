"""The fish of the jungle lagoon, and the one that looks like a cone."""
import numpy as np

from fish_shapes import Fish, noise, paints, shelf, smooth

MODELS, kind = shelf()
PI = np.pi
BLUSH = ("a06e5c", "a06e5c", "tone", "soft")


@kind
def piranha():
    """Piraija: a round one with two teeth, and a softer heart than they say."""
    f = Fish("piranha", paints(("7fa3b4", "577a8d"), ("4d7389", "355568"), ("f7693f", "c4472b"), ("e8472f", "b13123"), ("spark", "cfe6e4", "9ab8bc"), dark=("3f5a6c", "2c4252"), iris=("f7c64a", "c8962e")))
    f.body(top=[(0, -.010), (.03, .056), (.08, .108), (.16, .162), (.28, .198), (.42, .186), (.58, .124), (.72, .064), (.81, .046)],
           low=[(0, -.062), (.025, -.104), (.08, -.150), (.18, -.192), (.30, -.202), (.44, -.176), (.58, -.118), (.72, -.062), (.81, -.044)],
           wide=.50, stem=.81, blunt=.044, gill=(.215, .046, .008), tip=-.036)
    f.dorsal("sail", .385, .540, .120, back=.45, lean=.050, trail=.050, hollow=-.06, peak=.15, front=.85)
    f.dorsal("fat", .660, .695, .046, back=.80, lean=.030, trail=.036, hollow=-.35, rays=5, rows=3)
    f.dorsal("under", .500, .730, .120, back=.24, lean=.035, trail=.025, hollow=.20, below=True, rays=12)
    f.tail_fin(.150, fork=.26, blunt=.10)
    f.limb("arm", (.245, -.074), (.255, -.108), .125, 4, 54, side=.8)
    f.limb("hip", (.385, None), (.415, None), .090, 70, 22, rays=6, flap=.03)
    f.eye(.098, .036, .040, ahead=.42)
    f.zones(back=[(0, .050), (.12, .080), (.35, .112), (.60, .070), (.81, .020)], belly=[(0, -.044), (.10, -.058), (.22, -.060), (.40, -.066), (.56, -.052), (.70, -.040), (.81, -.034)])
    f.fins("sail fat tail", "dark")
    f.fins("under arm hip")
    f.paint("fin", lambda s: (s.r > .34) & (s.r < .74), on="tail")
    f.spots("spark", 30, (.0050, .0085), lambda z, y: .23 < z < .78 and -.050 < y < f.top(z) * .72, 4, apart=1.7)
    f.blush(.142, -.048, .028)
    f.gloss([(.23, .140), (.36, .158), (.54, .110), (.72, .046)], .008)
    # A wide mouth with two little teeth standing up from it.
    f.face(mouth=[(-.01, -.062), (.026, -.068), (.056, -.066), (.082, -.048)], thick=.0046)
    for z in (.018, .046):
        f.paint("light", lambda s: (np.abs(s.z - z) < (-.040 - s.y) * .0 + .0085 * np.clip((s.y + .036) / -.026, 0, 1)) & (s.y < -.036) & (s.y > -.063))
    return f


@kind
def neonfish():
    """Neonkala: as long as a finger, with a blue lamp along its side."""
    f = Fish("neonfish", paints(("e6ede2", "b2c0ba"), ("7a9a80", "567460"), ("fffaf0", "ded6c8"), ("f2dcc6", "c9b09a"), ("red", "f4485a", "c23044"), ("neon", "3fe0ff", "26aed0", "glow"), ("blush", *BLUSH), iris=("7ce8fa", "46b4cc")))
    f.body(top=[(0, .010), (.05, .056), (.14, .094), (.28, .118), (.45, .108), (.62, .074), (.80, .040)],
           low=[(0, -.026), (.05, -.066), (.16, -.108), (.32, -.128), (.46, -.116), (.62, -.074), (.80, -.038)],
           wide=.56, stem=.80, blunt=.040, gill=(.220, .042, .006), tip=-.006)
    f.dorsal("sail", .400, .510, .110, back=.45, lean=.045, trail=.045, hollow=-.04, rays=7)
    f.dorsal("fat", .680, .702, .036, back=.80, lean=.025, trail=.030, hollow=-.35, rays=4, rows=3)
    f.dorsal("under", .540, .710, .092, back=.30, lean=.035, trail=.025, hollow=.10, below=True, rays=9)
    f.tail_fin(.130, fork=.42, blunt=.10, rays=11)
    f.limb("arm", (.250, -.054), (.258, -.084), .110, 0, 50, side=.8, rays=6)
    f.limb("hip", (.400, None), (.428, None), .084, 68, 20, rays=5, flap=.03)
    f.eye(.108, .022, .055, ahead=.42)
    f.zones(back=[(0, .046), (.12, .066), (.35, .070), (.60, .044), (.80, .018)], belly=[(0, -.046), (.16, -.080), (.36, -.084), (.80, -.10)])
    f.paint("red", lambda s: (s.z > .400 + .055 * np.sin((s.y + .10) * 14)) & (s.y < .012 - .018 * (s.z - .4)))
    f.fins("sail fat under tail arm hip")
    f.paint("red", lambda s: s.r < .30, on="tail under")
    line = lambda s: .036 - .010 * s.z - .030 * np.maximum(0, s.z - .55)
    f.paint("neon", lambda s: (np.abs(s.y - line(s)) < .0205 * smooth(.02, .16, s.z) * smooth(.82, .62, s.z)) & (s.z > .05))
    f.blush(.160, -.044, .026)
    f.gloss([(.24, .088), (.40, .090), (.58, .060)], .006, pieces=((0, .6), (.68, 1)))
    f.face(mouth=[(-.01, -.024), (.018, -.032), (.036, -.030), (.050, -.014)], thick=.0040)
    return f


@kind
def leaffish():
    """Lehtikala: thin as a leaf and tall as a sail; it slips between the water plants."""
    f = Fish("leaffish", paints(("eef0cc", "bfc49c"), ("d8c35c", "a99440"), ("fffbe8", "ded8bc"), ("bccb8c", "8d9c64"), ("bar", "3f5a44", "2b4032"), ("blush", *BLUSH), iris=("ee5a3c", "b53c28")),
             middle=.40, beat=(.018, .30, .10, 1.6))
    f.body(top=[(0, .000), (.05, .062), (.13, .138), (.25, .216), (.38, .238), (.52, .178), (.64, .094), (.72, .062)],
           low=[(0, -.040), (.05, -.090), (.14, -.158), (.26, -.226), (.38, -.240), (.52, -.180), (.64, -.092), (.72, -.058)],
           wide=.27, stem=.72, blunt=.034, gill=(.205, .040, .006), tip=-.020, part=(None, 78))
    f.back_fin("sail", .250, .640, [(.360, .400), (.500, .560), (.640, .610), (.740, .470), (.755, .290), (.745, .140)], rays=15, rows=4, curl=(0, .05, -.05))
    f.back_fin("under", .270, .640, [(.360, -.400), (.480, -.560), (.610, -.640), (.720, -.480), (.750, -.290), (.745, -.140)], below=True, rays=15, rows=4, curl=(0, -.05, -.05))
    f.tail([(.930, .160), (1.0, .150), (.955, .060), (.945, 0), (.955, -.060), (1.0, -.150), (.930, -.160)], rays=11)
    f.limb("arm", (.240, -.040), (.250, -.082), .130, -4, 50, side=.8)
    f.fan("streamer", lambda q: np.stack([.016 + 0 * q, -.196 - .014 * q, .225 + .030 * q], -1), [(.040, -.560, .400), (.040, -.540, .420), (.030, -.380, .372)], rays=3, rows=5, both=True, flap=(.06, 0, 0), lag=1.4, curl=(0, .03, -.06), tile=(12, 44))
    f.eye(.100, .020, .040, ahead=.32)
    f.paint("back", lambda s: (s.y > .040 + .35 * np.maximum(0, s.z - .02) + .02 * noise(s.p, 12, 1)) & (s.z < .34), on="body")
    f.paint("belly", lambda s: s.y < -.100 - .35 * np.maximum(0, .2 - s.z) + .02 * noise(s.p, 12, 2))
    f.fins("sail under tail arm streamer", root=.0, sides=.0)
    lean = lambda s, z, w: np.abs(s.z - z - .10 * np.minimum(np.abs(s.y), .24) ** 2 / .058) < w * (1 + .16 * noise(s.p, 18, 3))
    for z, w in ((.098, .0135), (.300, .0200), (.520, .0260), (.700, .0100)):
        f.paint("bar", lambda s: lean(s, z, w))
    f.paint("bar", lambda s: np.abs(s.q - .62 - .06 * s.r) < .085, on="sail under")
    f.paint("bar", lambda s: (np.mod(s.r * 3.2, 1) < .30) & (s.r > .3), on="tail")
    f.scales(where=lambda s: np.abs(s.y) < .20, long=.036, high=.036, thick=.0018)
    f.blush(.150, -.044, .026)
    f.gloss([(.230, .150), (.330, .176), (.450, .150)], .007, pieces=((0, .5), (.6, 1)))
    f.face(mouth=[(-.01, -.034), (.014, -.041), (.028, -.039), (.038, -.026)], thick=.0036, gill=(.25, .80))
    return f


@kind
def armor_catfish():
    """Panssarimonni: two rows of plates, whiskers, and a wink."""
    f = Fish("armor_catfish", paints(("e8bd8c", "b88f62"), ("a8794c", "7c5836"), ("fff1d8", "dccbac"), ("f0c99a", "c09c70"), ("mask", "5f4636", "443126"), ("blush", *BLUSH), iris=("f3cf5e", "c39c3c")), middle=.42)
    f.body(top=[(0, .000), (.04, .062), (.12, .132), (.24, .178), (.38, .168), (.56, .118), (.72, .076), (.82, .064)],
           low=[(0, -.056), (.05, -.082), (.16, -.102), (.32, -.108), (.50, -.092), (.70, -.066), (.82, -.056)],
           wide=.62, stem=.82, blunt=.044, gill=(.235, .040, .008), tip=-.034, mid=[(0, -.036), (.2, .0), (.82, 0)])
    f.dorsal("sail", .285, .430, .150, back=.36, lean=.050, trail=.060, hollow=.02, rays=8)
    f.dorsal("fat", .680, .715, .056, back=.50, lean=.040, trail=.034, hollow=-.10, rays=5, rows=3)
    f.dorsal("under", .600, .690, .092, back=.50, lean=.035, trail=.045, below=True, rays=6)
    f.tail_fin(.140, fork=.40, blunt=.10, rays=11)
    f.limb("arm", (.262, -.060), (.275, -.088), .165, 6, 48, out=.7, side=.70, rays=8, flap=.07)
    f.limb("hip", (.420, None), (.450, None), .100, 66, 20, rays=5, flap=.03)
    f.eye(.132, .062, .044, ahead=.36, up=.05)
    for i, (z, y, x, dz, dy) in enumerate(((.020, -.066, .024, -.020, -.060), (.034, -.070, .042, .014, -.074), (.044, -.064, .056, .050, -.058))):
        f.hose("w", [(x, y, z), (x + .016, y + dy * .55, z + dz * .4), (x + .022, y + dy, z + dz * 1.1)], [.0135, .0115, .0050], "fin", sides=6, steps=5, both=True)
    f.zones(back=[(0, .052), (.12, .084), (.35, .108), (.60, .074), (.82, .026)], belly=[(0, -.052), (.16, -.076), (.40, -.076), (.62, -.054), (.82, -.034)])
    # Two rows of plates that meet at the middle line.
    mid = lambda s: .010 - .010 * s.z
    f.paint("tone", lambda s: (s.z > .245) & (s.z < .81) & (np.abs(s.y - mid(s)) < .0030))
    f.paint("tone", lambda s: (s.z > .262) & (s.z < .81) & (s.y > -.082) & (np.abs(np.mod(s.z - .55 * np.abs(s.y - mid(s)) + .008, .0385) - .019) < .0032) & (s.y < f.top(s.z) * .90))
    f.fins("sail fat under tail arm hip")
    f.paint("mask", lambda s: np.hypot((s.z - .132 - .15 * (s.y - .06)) / .046, (s.y - .068) / .092) < 1 + .12 * noise(s.p, 30, 3))
    f.paint("mask", lambda s: (s.r < .55) & (s.q < .42), on="sail")
    f.spots("mask", 26, (.0060, .0115), lambda z, y: .27 < z < .80 and .040 < y < f.top(z) * .92, 4, apart=1.1, jitter=.4)
    for r in (.42, .62, .82):
        f.paint("mask", lambda s: ((np.mod(s.k, 1) - .5) / .30) ** 2 + ((s.r - r) / .065) ** 2 < 1, on="tail")
    f.blush(.172, -.020, .028)
    f.gloss([(.25, .134), (.38, .132), (.55, .096), (.74, .052)], .007)
    f.face(mouth=[(-.01, -.050), (.022, -.056), (.044, -.054), (.060, -.040)], thick=.0042)
    return f


@kind
def electric_catfish():
    """Sahkomonni: a plump sausage with whiskers. It tickles."""
    f = Fish("electric_catfish", paints(("d3aeb8", "a18391"), ("94788a", "6d5668"), ("fce6d8", "dbc2b4"), ("eea08c", "bd7466"), ("spot", "7a6072", "594556"), ("bolt", "ffe45a", "e6c23c", "glow"), ("blush", *BLUSH), iris=("8ed8ee", "5aa4c0")),
             middle=.44, beat=(.020, .24, .11, 1.4))
    f.body(top=[(0, .010), (.04, .074), (.12, .116), (.28, .142), (.48, .138), (.66, .108), (.78, .080), (.84, .070)],
           low=[(0, -.050), (.04, -.088), (.14, -.122), (.30, -.148), (.48, -.142), (.66, -.108), (.78, -.078), (.84, -.068)],
           wide=.80, stem=.84, blunt=.056, gill=(.230, .036, .005), tip=-.020)
    f.dorsal("fat", .670, .760, .062, back=.70, lean=.045, trail=.045, hollow=-.35, peak=.3, front=.7, rays=7, rows=3)
    f.dorsal("under", .640, .760, .072, back=.62, lean=.040, trail=.045, hollow=-.25, peak=.3, front=.7, below=True, rays=8)
    f.tail_fin(.120, fork=-.24, blunt=.16, rays=11)
    f.limb("arm", (.262, -.060), (.272, -.098), .120, 0, 60, out=.6, side=.84, rays=7)
    f.limb("hip", (.480, None), (.510, None), .080, 66, 24, rays=5, flap=.03)
    f.eye(.112, .056, .030, ahead=.42, up=.10)
    for (z, y, x), (dz, dy, dx) in (((.036, -.004, .062), (-.015, .010, .100)), ((.024, -.056, .036), (-.010, -.085, .030))):
        f.hose("w", [(x, y, z), (x + dx * .55, y + dy * .75, z + dz * .5), (x + dx, y + dy, z + dz * .9), (x + dx * 1.35, y + dy * 1.12, z + dz * .8 + .07)], [.0165, .0145, .0110, .0045], "fin", sides=6, steps=6, both=True)
    f.hose("lips", [(-.004, -.010, -.004), (.030, -.014, .006), (.056, -.022, .034), (.060, -.028, .052)], [.017, .017, .014, .006], "fin", sides=6, steps=6, both=True)
    f.zones(back=[(0, .050), (.12, .072), (.35, .092), (.60, .072), (.84, .034)], belly=[(0, -.062), (.16, -.086), (.40, -.098), (.62, -.078), (.84, -.046)], lumps=10)
    f.spots("spot", 22, (.010, .019), lambda z, y: .24 < z < .82 and .044 < y < f.top(z) * .92, 8, apart=.9, jitter=.45)
    f.fins("fat under tail arm hip")
    bolt = [(.290, .040), (.352, -.022), (.386, .018), (.452, -.044), (.486, .000), (.556, -.056), (.588, -.012), (.672, -.050)]
    f.paint("bolt", lambda s: np.min([np.hypot(*(np.abs(v) for v in _off(s, a, b))) for a, b in zip(bolt[:-1], bolt[1:])], axis=0) < .0115 * smooth(.70, .30, s.z) + .0045)
    f.paint("bolt", lambda s: np.hypot((s.z - .160) / .026, (s.y + .034) / .024) < 1)
    f.gloss([(.22, .098), (.40, .108), (.58, .092), (.76, .058)], .008)
    f.face(mouth=[(-.01, -.030), (.030, -.038), (.058, -.040), (.078, -.024)], thick=.0040, gill=(.3, .84))
    return f


def _off(s, a, b):
    """How far each dot is from the line a-b, sideways and beyond its ends."""
    d = np.array(b) - np.array(a)
    t = np.clip(((s.z - a[0]) * d[0] + (s.y - a[1]) * d[1]) / (d @ d), 0, 1)
    return s.z - a[0] - t * d[0], s.y - a[1] - t * d[1]


@kind
def conefish():
    """Kapykala: like a cone that has fallen into the water, with fins of spruce needles."""
    f = Fish("conefish", paints(("b8733f", "87502b"), ("9a5a32", "6f3f24"), ("d99a58", "ad7440"), ("5a9a56", "3e7040"), ("edge", "f0c17e", "c69556"), ("blush", *BLUSH), iris=("a7d86a", "76a446")),
             middle=.42, beat=(.018, .28, .115, 1.5))
    f.body(top=[(0, .004), (.04, .062), (.10, .104), (.20, .150), (.34, .170), (.50, .148), (.66, .100), (.79, .050)],
           low=[(0, -.040), (.05, -.090), (.12, -.130), (.22, -.166), (.36, -.178), (.52, -.150), (.67, -.098), (.79, -.046)],
           wide=.84, stem=.79, blunt=.044, gill=None, tip=-.018, teeth=(.215, .785, 8, .020), rings=26)
    f.dorsal("sail", .300, .520, .125, back=.62, lean=.060, trail=.080, hollow=-.10, rays=11, dip=.36)
    f.dorsal("under", .470, .590, .100, back=.62, lean=.050, trail=.070, hollow=-.10, below=True, rays=7, dip=.36)
    f.tail_fin(.165, fork=.16, blunt=.10, rays=13, dip=.34)
    f.limb("arm", (.225, -.050), (.240, -.092), .140, -10, 56, out=.7, side=.8, rays=8, dip=.34, flap=.07)
    f.limb("hip", (.350, None), (.385, None), .100, 70, 22, rays=6, dip=.34, flap=.04)
    f.eye(.112, .032, .046, ahead=.42)
    f.zones(back=[(0, .080), (.12, .098), (.35, .110), (.60, .074), (.79, .024)], belly=[(0, -.058), (.12, -.082), (.35, -.110), (.60, -.070), (.79, -.024)])
    # Each layer has broad scales with pale lips, those of the next one between them.
    a, b, many, _ = f.teeth
    step = (b - a) / many

    def lip(s):
        k = np.clip((s.t - a) / step, 0, many - 1e-6)
        row = np.floor(k)
        across = 7.0
        u = np.mod(s.a / PI * across + .5 * (row % 2), 1) - .5
        edge = 1 - .50 * (np.abs(u) * 2) ** 2.4
        return row, k - row, u, edge
    f.paint("edge", lambda s: (lambda row, v, u, edge: (s.t > a) & (v < edge) & (v > edge - .24) & (np.abs(u) < .47))(*lip(s)))
    f.paint("tone", lambda s: (lambda row, v, u, edge: (s.t > a) & ((v > edge) | (np.abs(u) > .47)))(*lip(s)))
    f.paint("gloss", lambda s: (lambda row, v, u, edge: (s.t > a) & (np.abs(u) < .06) & (v < edge - .30) & (v > .12) & (s.y > 0))(*lip(s)))
    f.fins("sail under tail arm hip", root=.04, sides=.08)
    f.blush(.160, -.034, .030)
    f.face(mouth=[(-.01, -.036), (.020, -.045), (.042, -.043), (.058, -.026)], thick=.0044)
    return f
