"""The nine legends: one in each water, very old and very big, and each with a tale."""
import numpy as np

from fish_shapes import Fish, noise, paints, shelf, smooth, unit
from fishes_salmon import trout_like
from fishes_sea import moon_tail

MODELS, kind = shelf()
PI = np.pi
BLUSH = ("a06e5c", "a06e5c", "tone", "soft")


def brow(f, z, y, paint="light", size=(.013, .012, .034), lean=.35, x=.8):
    """A bushy eyebrow."""
    p, n = f.on(z, y)
    f.ball(p + n * size[1] * x, size, paint, turn=(np.degrees(lean), 0, 0), sides=8, rows=6, both=True)


@kind
def legend_pond():
    """Vanha Veikko: a giant old carp with moss on its back, a coin on its nose and a snail for a friend."""
    f = Fish("legend_pond", paints(("a88a55", "7b623a"), ("6b5936", "4b3e28"), ("e9d5a0", "c2a970"), ("8f6a42", "664a2f"), ("moss", "86a94c", "5f7f36"), ("gold", "ffd45a", "d09f30"), ("shell", "e08a5a", "ae6039"), ("blush", *BLUSH),
                                   iris=("f2b84e", "c18930")), middle=.44)
    f.body(top=[(0, -.004), (.04, .056), (.11, .112), (.22, .176), (.34, .196), (.50, .168), (.66, .110), (.82, .058)],
           low=[(0, -.050), (.05, -.082), (.16, -.126), (.32, -.160), (.46, -.152), (.61, -.112), (.73, -.072), (.82, -.054)],
           wide=.66, stem=.82, blunt=.044, gill=(.240, .050, .010), tip=-.024)
    f.dorsal("sail", .350, .670, .120, back=.46, lean=.050, trail=.040, hollow=.24, rays=14, dip=.14)
    f.dorsal("under", .640, .725, .095, back=.50, lean=.032, trail=.036, below=True, rays=7)
    f.tail_fin(.150, fork=.34, blunt=.12, dip=.06)
    f.limb("arm", (.278, -.080), (.290, -.116), .135, 5, 58, side=.8)
    f.limb("hip", (.375, None), (.412, None), .112, 72, 20, side=.8, flap=.03)
    f.eye(.112, .034, .038, ahead=.40)
    # A moustache that has grown for a hundred years.
    f.hose("w", [(.028, -.056, .022), (.070, -.086, .030), (.108, -.150, .070), (.104, -.215, .100), (.132, -.236, .085)], [.0170, .0160, .0135, .0095, .0030], "belly", sides=6, steps=9, both=True)
    f.hose("w", [(.046, -.054, .050), (.080, -.080, .072), (.098, -.120, .110), (.094, -.150, .150)], [.0125, .0110, .0085, .0030], "belly", sides=5, steps=7, both=True)
    brow(f, .100, .084, size=(.020, .019, .046), lean=.30)
    # The coin.
    f.lathe((0, .050, .034), (0, 1, -.62), [(-.014, .0), (-.014, .052), (.006, .055), (.011, .045), (.008, .041), (.008, .0)], "gold", sides=16)
    # Moss in tufts, and the snail that has lived on its back since spring.
    for i, (z, h) in enumerate(((.195, .056), (.262, .072), (.318, .054), (.715, .044), (.768, .034))):
        f.dorsal("tuft%d" % i, z, z + .062, h, back=.75, lean=-.004 + .012 * (i % 2), trail=.018, hollow=-.30, peak=.4, front=.6, rays=4, rows=2, dip=.42, thick=.024, tile=(24, 12))
    c = np.array([0, .166, .690])
    spiral = [c + np.array([0, np.cos(a) * r, np.sin(a) * r]) for a, r in zip(np.linspace(PI * 1.15, PI * 5.2, 14), np.linspace(.044, .006, 14))]
    f.hose("s", spiral, list(np.linspace(.0235, .0070, 14)), "shell", sides=7, steps=20, flat=1.5)
    f.hose("s", [q + np.array([.030, 0, 0]) for q in spiral[2:]], list(np.linspace(.0062, .0040, 12)), "back", sides=4, steps=18, both=True)
    f.hose("s", [(0, .104, .752), (0, .108, .690), (0, .118, .626), (0, .144, .604)], [.008, .018, .016, .013], "belly", sides=6, steps=6)
    f.hose("s", [(.006, .150, .604), (.014, .176, .590)], [.0050, .0046], "belly", sides=5, steps=2, both=True)
    f.ball((.014, .179, .589), (.0085, .0085, .0085), "ink", sides=6, rows=4, both=True)
    f.zones(back=[(0, .046), (.12, .076), (.35, .112), (.60, .076), (.82, .024)], belly=[(0, -.062), (.18, -.100), (.40, -.120), (.62, -.084), (.82, -.038)])
    f.fins("sail under tail arm hip")
    f.scales(long=.058, high=.058, thick=.0052, start=.250)
    f.paint("moss", lambda s: (noise(s.p, 9, 3) + .45 * noise(s.p, 27, 4) > .62 - 5.0 * (s.y - .072 + .10 * np.maximum(0, s.z - .4))) & (s.z > .15), on="body")
    f.paint("moss", lambda s: (s.r < .42 + .40 * noise(s.p, 13, 6)), on="sail")
    f.paint("moss", True, on=" ".join("tuft%d" % i for i in range(5)))
    f.blush(.152, -.044, .032)
    f.gloss([(.27, .060), (.40, .072), (.56, .052)], .006, pieces=((0, .5), (.6, 1)))
    f.face(mouth=[(-.01, -.052), (.024, -.062), (.050, -.062), (.076, -.040)], thick=.0046, lid=.50, lid_paint="fin")
    return f


@kind
def legend_river():
    """Koski-Kalle: the old king of the rapids, who wears the spoons he has taken as medals."""
    f = trout_like("legend_river", paints(("d08646", "9a5d30"), ("56664c", "394637"), ("f3d9a4", "ccae78"), ("b5532f", "833920"), ("halo", "efc07a", "c09250"), ("red", "d53d2b", "9e2a20"), ("gold", "ffd45a", "d09f30"), ("sky", "5fb8d8", "3b89ab"),
                                         iris=("f6cf52", "c69c34")), deep=1.22, eye=.031, sail=.120, tail=.158, fork=.14, gill=.240)
    # A hook at the end of its jaw, and white brows.
    f.hose("jaw", [(0, -.058, .060), (0, -.052, .018), (0, -.030, -.014), (0, .004, -.018)], [.024, .028, .022, .004], "belly", sides=8, steps=9)
    f.hose("nose", [(0, .024, .040), (0, .016, .008), (0, -.004, -.012)], [.020, .019, .010], "side", sides=8, steps=6)
    brow(f, .084, .065, size=(.016, .016, .040), lean=.35)
    # His medals: a gold one, a red one and a blue one.
    for i, (x, z, paint, long) in enumerate(((.000, .030, "gold", .078), (.040, .088, "red", .064), (.040, .165, "sky", .070))):
        y = float(f.low(z)) + .004
        w = lambda p: (np.tile([.030, 0, 0.0], (len(p), 1)), np.full(len(p), .8 + i))
        f.ball((x, y - .012, z), (.0065, .020, .0065), "gold", sides=5, rows=4, both=x > 0, way=w)
        f.ball((x, y - .030 - long * .5, z), (.0110, long * .60, long * .40), paint, sides=9, rows=7, both=x > 0, way=w)
        f.ball((x, y - .034 - long * .5, z), (.0135, long * .17, long * .13), "light", sides=6, rows=4, both=x > 0, way=w)
    f.zones(back=[(0, .034), (.12, .058), (.35, .068), (.60, .046), (.84, .014)], belly=[(0, -.044), (.16, -.076), (.40, -.080), (.62, -.052), (.84, -.028)])
    f.fins("sail fat under tail arm hip")
    f.marbled("red", 11, .34, 5, where=lambda s: (s.y > -.070) & (s.y < .050) & (s.z > .27))
    f.spots("ink", 26, (.0070, .0125), lambda z, y: .13 < z < .80 and .020 < f.level(z, y) * .1 < .090, 11, apart=1.5, ring=("halo", .0060), jitter=.35)
    f.spots("ink", 9, (.0075, .0105), lambda z, y: .40 < z < .60 and .135 < y < .225, 9, on="sail", apart=1.4)
    f.gloss([(.25, .094), (.40, .102), (.56, .080), (.76, .038)], .007)
    f.face(mouth=[(-.01, -.026), (.034, -.034), (.080, -.038), (.122, -.020)], thick=.0046)
    f.marks["mouth"] = [0, -.03, -.01]
    return f


@kind
def legend_lake():
    """Viiksi-Vallu: a giant wels with a moustache as wide as the handlebars of a bicycle."""
    f = Fish("legend_lake", paints(("8c8799", "625e72"), ("57546a", "3d3b4e"), ("f4e6cc", "cdbda2"), ("6f6a80", "4f4b5f"), ("cloud", "a9a2ae", "7d7786"), ("pearl", "f7eeda", "cfc2a8"), ("blush", *BLUSH), iris=("f7cf5a", "c79d38")),
             middle=.40, beat=(.022, .20, .120, 1.3), long=.95, size=288)
    f.body(top=[(0, .012), (.035, .052), (.10, .082), (.20, .104), (.32, .106), (.48, .084), (.66, .056), (.84, .032), (.93, .020)],
           low=[(0, -.048), (.04, -.078), (.14, -.104), (.27, -.122), (.40, -.112), (.55, -.074), (.72, -.044), (.93, -.020)],
           wide=[(0, .084), (.03, .120), (.10, .148), (.20, .144), (.34, .112), (.50, .068), (.70, .036), (.93, .006)],
           stem=.93, blunt=.050, gill=(.235, .044, .008), tip=-.016, rings=27, part=(None, 72))
    f.dorsal("sail", .300, .345, .070, back=.55, lean=.028, trail=.030, hollow=-.16, peak=.3, front=.7, rays=5)
    f.dorsal("under", .440, .915, .058, back=.62, lean=.030, trail=.020, hollow=-.12, peak=.12, front=.6, below=True, rays=21)
    f.tail_fin(.062, fork=-.35, blunt=.16, rays=8)
    f.limb("arm", (.262, -.030), (.274, -.072), .135, -10, 52, side=.84, rays=8)
    f.limb("hip", (.420, None), (.445, None), .080, 60, 24, rays=5, flap=.03)
    f.eye(.106, .050, .030, ahead=.42, up=.18)
    brow(f, .100, .087, size=(.017, .016, .042), lean=.10)
    sway = lambda l, p: (np.array([.02, .060, 0]) * np.clip(l, 0, 1)[:, None] ** 1.5, np.clip(l, 0, 1) * 2.6)
    f.hose("w", [(.066, .006, .036), (.150, .040, -.010), (.255, .020, .010), (.330, .036, .070), (.360, .110, .090), (.325, .150, .070), (.300, .120, .060)], [.0250, .0240, .0215, .0180, .0145, .0105, .0040], "pearl", sides=7, steps=17, both=True, swing=sway)
    for x, z, lean in ((.050, .050, .01),):
        f.hose("w", [(x, -.074, z), (x + .010, -.126, z + lean * .4), (x + .006, -.176, z + lean + .012)], [.0200, .0180, .0080], "pearl", sides=5, steps=5, both=True)
    f.zones(back=[(0, .034), (.12, .050), (.35, .056), (.60, .032), (.93, .008)], belly=[(0, -.052), (.16, -.076), (.36, -.082), (.55, -.046), (.93, -.014)], soft=.016)
    f.fins("sail under tail arm hip")
    f.marbled("cloud", 13, .20, 6, where=lambda s: (s.y > -.060) & (s.z > .22), stretch=(1, 1.2, .8))
    f.marbled("cloud", 15, .34, 8, on="under arm tail")
    f.blush(.160, -.028, .030)
    f.gloss([(.22, .082), (.36, .082), (.54, .058), (.78, .030)], .006)
    f.face(mouth=[(-.01, -.042), (.024, -.050), (.062, -.052), (.106, -.022)], thick=.0052, gill=(.28, .86))
    return f


@kind
def legend_forest():
    """Tukki-Tauno: everybody took it for a sunken log, until the log smiled."""
    f = Fish("legend_forest", paints(("a07c5c", "735540"), ("6f553f", "4d3a2c"), ("ecd6a6", "c4aa7a"), ("8b6c4a", "644c34"), ("moss", "7fa64a", "587c35"), ("cap", "e24a35", "ac3126"), ("wood", "f3dfb4", "cbb285"), ("blush", *BLUSH), iris=("f6cf52", "c69c34")),
             middle=.46, beat=(.014, .30, .095, 1.7))
    f.body(top=[(0, .012), (.04, .028), (.09, .042), (.15, .062), (.22, .086), (.34, .102), (.52, .104), (.66, .096), (.78, .064), (.86, .046)],
           low=[(0, -.024), (.04, -.040), (.10, -.056), (.18, -.080), (.30, -.100), (.50, -.104), (.66, -.092), (.78, -.058), (.86, -.044)],
           wide=[(0, .036), (.03, .050), (.08, .054), (.14, .058), (.20, .072), (.32, .086), (.55, .086), (.70, .064), (.86, .010)],
           stem=.86, blunt=.032, gill=(.235, .040, .008), tip=-.006, rings=26)
    f.dorsal("sail", .660, .770, .100, back=.70, lean=.045, trail=.045, hollow=-.14, peak=.2, front=.8, dip=.16)
    f.dorsal("under", .680, .775, .090, back=.66, lean=.040, trail=.040, hollow=-.14, peak=.2, front=.8, below=True, dip=.16)
    f.tail_fin(.140, fork=.30, blunt=.10, dip=.12)
    f.limb("arm", (.265, -.056), (.273, -.086), .105, 6, 52)
    f.limb("hip", (.470, None), (.500, None), .092, 60, 18, rays=6, flap=.03)
    f.eye(.146, .038, .032, ahead=.34, up=.16)
    brow(f, .138, .079, "moss", size=(.018, .017, .044), lean=.32)
    # Three mushrooms, a stump of a branch with a leaf on it, and grass.
    for i, (z, x, h, r) in enumerate(((.350, .0, .088, .066), (.432, .020, .060, .044), (.278, -.012, .046, .035))):
        p = np.array([x, float(f.top(z)) - .006, z])
        lean = np.array([x * 2.5, 1, .12 * (i - 1)])
        f.lathe(p, lean, [(0, r * .36), (h * .55, r * .26), (h, r * .30)], "wood", sides=7)
        top = p + unit(lean) * h
        f.lathe(top, lean, [(-.004, r * .30), (-.006, r * .94), (.004, r), (r * .42, r * .72), (r * .64, r * .30), (r * .68, .0005)], "cap", sides=10)
        for a, k in ((.4, .66), (2.2, .62), (3.9, .66), (5.3, .60), (1.2, .1)):
            f.ball(top + unit(lean) * r * (.44 if k > .3 else .68) + np.array([np.cos(a) * r * k, 0, np.sin(a) * r * k]), (r * .17, r * .11, r * .17), "light", sides=5, rows=3, half=False)
    p, n = f.on(.565, .040)
    f.lathe(p - n * .012, n + np.array([0, .8, .5]), [(0, .024), (.060, .017), (.062, .0005)], "back", sides=7, both=False)
    tip = p + unit(n + np.array([0, .8, .5])) * .046
    f.fan("leaf", lambda q: np.stack([tip[0] + 0 * q, tip[1] + .006 - .006 * q, tip[2] + .004 * q], -1), [tip + [.020, .058, .030], tip + [.050, .080, .066], tip + [.066, .040, .070], tip + [.040, .010, .046]], rays=5, rows=3, thick=.004, tile=(24, 24))
    for i, (z, h) in enumerate(((.205, .040), (.480, .050), (.540, .062), (.605, .046))):
        f.dorsal("tuft%d" % i, z, z + .056, h, back=.75, lean=-.004 + .012 * (i % 2), trail=.016, hollow=-.30, peak=.4, front=.6, rays=4, rows=2, dip=.42, thick=.022, tile=(24, 12))
    f.zones(belly=[(0, -.034), (.12, -.052), (.30, -.066), (.50, -.070), (.70, -.054), (.86, -.026)])
    f.fins("sail under tail arm hip")
    # Bark: long cracks, and rings where there were branches.
    crack = lambda s: s.round * 26 + 2.4 * noise(s.p * [1, 1, .25], 15, 4) + .9 * noise(s.p, 40, 7)
    f.paint("back", lambda s: (np.abs(np.mod(crack(s), 1) - .5) < .13) & (s.z > .11 + .08 * np.abs(noise(s.p, 30, 2))) & (s.y > -.076) & (noise(s.p * [1, 1, .5], 22, 9) > -.35))
    for z, y, r in ((.420, .026, .024), (.680, -.010, .018), (.305, -.026, .015)):
        far = lambda s: np.hypot((s.z - z) / 1.35, s.y - y) + .003 * noise(s.p, 30, 3)
        f.paint("back", lambda s: far(s) < r * 1.22)
        f.paint("wood", lambda s: far(s) < r)
        f.paint("fin", lambda s: (np.abs(far(s) - r * .62) < r * .10) | (np.abs(far(s) - r * .30) < r * .10))
    f.paint("moss", lambda s: noise(s.p, 9, 3) + .45 * noise(s.p, 27, 4) > .70 - 9.0 * (s.y - .062 + .04 * np.abs(s.z - .45)) + 9 * np.maximum(0, .20 - s.z))
    f.paint("moss", True, on="leaf " + " ".join("tuft%d" % i for i in range(4)))
    f.rays("leaf", thick=.10)
    f.blush(.190, -.024, .026)
    f.face(mouth=[(-.01, -.018), (.035, -.028), (.080, -.032), (.120, -.012)], thick=.0044, lid=.56, lid_paint="side")
    return f


@kind
def legend_magic():
    """Lummekuningatar: she wears a water lily for a crown and petals for a gown."""
    f = Fish("legend_magic", paints(("fff0f2", "e2c8d4"), ("ffc0d8", "dc94b2"), ("fffdf4", "e8dfd4"), ("ffa9c8", "da7b9e"), ("rose", "f07aa6", "bf5480"), ("pad", "8fcf86", "63a262"), ("gold", "ffe071", "e6bd48", "glow"), ("blush", *BLUSH),
                                    iris=("8fd8c0", "5ba892")), middle=.38, beat=(.016, .26, .150, 1.4), size=288)
    f.body(top=[(0, .004), (.035, .046), (.09, .088), (.18, .126), (.30, .134), (.42, .108), (.54, .068), (.62, .046)],
           low=[(0, -.026), (.045, -.058), (.13, -.094), (.26, -.120), (.38, -.112), (.48, -.080), (.56, -.052), (.62, -.042)],
           wide=.62, stem=.62, blunt=.034, gill=(.185, .040, .006), tip=-.012)
    petals = dict(rays=7, dip=.10, ripple=.045, thick=.008)
    f.dorsal("sail", .220, .520, .200, back=.78, lean=.080, trail=.150, hollow=-.10, peak=.35, front=.70, rows=4, **petals)
    f.dorsal("under", .340, .540, .210, back=.80, lean=.090, trail=.170, hollow=-.10, peak=.35, front=.70, below=True, rows=4, **petals)
    f.tail([(.900, .300), (.975, .250), (.960, .150), (1.0, .060), (.985, 0), (1.0, -.060), (.960, -.150), (.975, -.250), (.900, -.300)], rays=9, rows=5, dip=.09, ripple=.05, thick=.008)
    f.limb("arm", (.212, -.050), (.222, -.088), .150, -4, 58, side=.8, flap=.09, dip=.12)
    f.limb("hip", (.270, None), (.310, None), .230, 74, 40, side=.60, rays=6, flap=.06, dip=.12)
    f.eye(.084, .026, .040, ahead=.42)
    # The crown: two rings of petals round a golden heart.
    c, up = np.array([0, .098, .112]), unit(np.array([0, 1, -.22]))
    s1 = np.array([1.0, 0, 0])
    s2 = np.cross(up, s1)
    for many, lift, long, wide, turn in ((8, .50, .150, .058, 0), (6, 1.25, .128, .050, .5)):
        for i in range(many):
            a = (i + turn) / many * 2 * PI
            d = s1 * np.sin(a) + s2 * np.cos(a)
            side = np.cross(up, d)
            way = unit(d + up * lift)
            out = unit(np.cross(side, way))
            line = [c + d * .014, c + d * .018 + way * long * .45 - up * .004, c + d * .018 + way * long]
            f.hose("lily", line, [.014, wide * .60, .0040], "belly" if turn else "back", sides=6, steps=6, up=tuple(out), flat=.22)
    f.ball(c + up * .036, (.034, .034, .034), "gold", sides=10, rows=6)
    f.zones(back=[(0, .050), (.12, .070), (.30, .084), (.48, .054), (.62, .018)], belly=[(0, -.040), (.14, -.068), (.32, -.080), (.50, -.046), (.62, -.022)])
    for on in ("sail", "under", "tail"):
        f.paint("fin", True, on=on)
        f.paint("belly", lambda s: s.r > .46 + .16 * np.cos(s.k * 6.28), on=on)
        f.paint("rose", lambda s: s.r < .22 + .10 * np.cos(s.k * 6.28), on=on)
        f.rays(on, "fin", thick=.10, start=.30, end=.86)
        f.paint("gold", lambda s: np.hypot((np.mod(s.k + .5, 1) - .5) / .13, (s.r - .84) / .030) < 1, on=on)
    f.paint("belly", True, on="arm")
    f.rays("arm", "fin")
    f.paint("pad", True, on="hip")
    f.rays("hip")
    f.scales(long=.036, high=.036, thick=.0022, name="back", where=lambda s: s.y > -.075)
    for i, (z, y, r) in enumerate(((.260, .010, .013), (.330, -.030, .010), (.340, .040, .010), (.410, -.002, .012), (.480, .020, .009), (.480, -.030, .008), (.550, .000, .009), (.120, .062, .008), (.150, .050, .006))):
        f.star("gold", z, y, r, tips=4, deep=.34, turn=PI / 4)
    f.blush(.118, -.032, .028)
    f.gloss([(.20, .098), (.32, .102), (.46, .070)], .006, pieces=((0, .5), (.6, 1)))
    f.face(mouth=[(-.01, -.024), (.014, -.032), (.030, -.031), (.042, -.018)], thick=.0036)
    f.lashes()
    return f


@kind
def legend_night():
    """Taysikuu-Tyyne: round and calm as the full moon, and just as far from everything."""
    f = Fish("legend_night", paints(("fdf0c4", "d5c08e"), ("f0dca4", "c4ab74"), ("fffbe8", "e6dcc0"), ("c5b6ea", "9583be"), ("crater", "e6cf96", "bb9f66"), ("glow", "fff7cc", "f0e2a0", "glow"), ("dusk", "a99ed6", "7f74ae"), ("blush", *BLUSH), iris=("8fa8ee", "6078bc")),
             middle=.36, beat=(.010, .40, .085, 1.6), size=288)
    r = .335
    circle = lambda z: np.sqrt(np.maximum(r * r - (z - r) ** 2, 0))
    zs = np.array([0, .010, .035, .08, .15, .24, .335, .43, .52, .585])
    out = [(float(z), float(circle(z)) * (1 if z < .5 else 1.02)) for z in zs] + [(.645, .185)]
    f.body(top=out, low=[(z, -y) for z, y in out], wide=[(0, .02), (.03, .075), (.10, .120), (.22, .150), (.36, .146), (.50, .105), (.60, .055), (.645, .022)], stem=.645, blunt=.014, gill=None, tip=-.02, mid=[(0, -.02), (.645, 0)], rings=24, sides=12, part=(None, 104))
    f.back_fin("sail", .455, .625, [(.560, .560), (.625, .690), (.690, .660), (.720, .480), (.705, .300), (.690, .185)], rays=11, rows=4, dip=.06, curl=(0, .04, -.05), thick=.012, sink=.02)
    f.back_fin("under", .455, .625, [(.560, -.560), (.625, -.690), (.690, -.660), (.720, -.480), (.705, -.300), (.690, -.185)], below=True, rays=11, rows=4, dip=.06, curl=(0, -.04, -.05), thick=.012, sink=.02)
    f.tail_fin(.225, fork=-.42, blunt=.10, end=.780, rays=13, dip=.14, ripple=.03)
    f.limb("arm", (.330, -.020), (.350, -.075), .120, -14, 54, out=.6, side=.88, rays=8, flap=.08)
    f.eye(.112, .070, .050, ahead=.34, tile=44)
    f.zones(belly=[(0, -.18), (.16, -.20), (.40, -.225), (.645, -.12)], soft=.02, lumps=8)
    # The side that the sun does not reach.
    f.paint("dusk", lambda s: np.hypot(s.z - .245, s.y - .035) > .372 + .012 * noise(s.p, 12, 3), on="body")
    f.fins("sail under tail arm")
    for i, (z, y, rr) in enumerate(((.255, .185, .042), (.400, .110, .054), (.330, -.120, .046), (.470, -.050, .040), (.215, -.215, .026), (.440, .225, .024), (.300, .040, .022), (.520, .070, .022), (.420, -.190, .030), (.165, .235, .016), (.540, -.140, .018), (.375, .270, .014))):
        f.paint("crater", lambda s: np.hypot(s.z - z, s.y - y) < rr * (1 + .09 * noise(s.p, 22, i)))
        f.paint("tone", lambda s: (np.hypot(s.z - z, s.y - y) < rr) & (np.hypot(s.z - z - rr * .20, s.y - y + rr * .26) > rr * .88))
    for on in ("sail", "under"):
        for i, (q, rr, size) in enumerate(((.35, .55, .070), (.62, .72, .085), (.55, .36, .055), (.30, .82, .050))):
            f.paint("glow", lambda s: (lambda a, b: np.hypot(a, b) < size * (.36 + .64 * np.abs(np.mod(np.arctan2(a, b) + i, 2 * PI / 5) * 5 / (2 * PI) - .5) * 2))((s.q - q) * .62, s.r - rr), on=on)
    f.paint("glow", lambda s: np.hypot((np.mod(s.k, 2) - 1) / .30, (s.r - .72) / .09) < 1, on="tail")
    f.blush(.150, -.020, .038)
    f.gloss([(.090, .175), (.180, .255), (.300, .288)], .011, pieces=((0, .55), (.66, 1)))
    f.face(mouth=[(-.005, -.046), (.018, -.062), (.044, -.066), (.072, -.044)], thick=.0060, lid=.22, lid_paint="back", pupil=.58)
    f.lashes()
    f.girth = [.66, .30]
    return f


@kind
def legend_sea():
    """Vieno Valashai: the biggest fish of all seas, and the gentlest."""
    f = Fish("legend_sea", paints(("5f9ab6", "42738d"), ("3f7896", "2b566e"), ("fff8e8", "dcd5c8"), ("4d87a4", "356379"), ("dot", "f2f3dc", "b9c8c0"), ("pilot", "f7d04a", "cda232"), ("blush", *BLUSH), iris=("f4dc8c", "c4aa5c")),
             middle=.40, beat=(.012, .30, .100, 1.7), size=288)
    f.body(top=[(0, .012), (.03, .056), (.10, .088), (.22, .112), (.36, .116), (.50, .096), (.66, .060), (.80, .032), (.88, .020)],
           low=[(0, -.030), (.03, -.060), (.10, -.084), (.24, -.104), (.40, -.100), (.54, -.074), (.70, -.042), (.88, -.018)],
           wide=[(0, .104), (.02, .134), (.08, .150), (.20, .144), (.36, .116), (.52, .076), (.68, .042), (.80, .024), (.88, .012)],
           stem=.88, blunt=.040, gill=None, tip=-.010, rings=26, sides=11, part=(None, 78), square=[1.0, .86])
    f.dorsal("sail", .470, .570, .118, back=.16, lean=.070, trail=.030, hollow=.16, rays=8)
    f.dorsal("small", .690, .735, .050, back=.20, lean=.034, trail=.022, hollow=.12, rays=5)
    f.dorsal("under", .680, .725, .044, back=.20, lean=.034, trail=.022, hollow=.12, below=True, rays=5)
    s = f.stem
    f.tail([(.985, .215), (.985, .190), (.945, .100), (.915, .025), (.915, -.010), (.930, -.060), (.955, -.110), (.945, -.120)], rays=11, rows=4)
    f.limb("arm", (.270, -.040), (.310, -.062), .215, 34, 62, out=.75, side=.52, rays=9, power=1.6, flap=.05)
    f.limb("hip", (.560, None), (.590, None), .070, 50, 20, rays=5, flap=.02)
    f.eye(.060, .004, .024, ahead=.10, bulge=.7)
    top = lambda s: s.y > -.040 + .020 * np.sin(s.z * 7)
    f.paint("back", lambda s: s.y > .062 - .06 * s.z + .010 * noise(s.p, 14, 1), on="body")
    f.fins("sail small under tail arm hip", root=.02, sides=.10)
    f.paint("belly", lambda s: ~top(s))
    # Its coat: pale dots between pale lines, as on a chessboard.
    grid = lambda s: (np.mod(s.z / .040, 1) - .5, np.mod(s.round / .042, 1) - .5)
    f.paint("dot", lambda s: top(s) & (s.z > .195) & (s.z < .86) & (np.hypot(*grid(s)) < .235 * (1.1 - .5 * s.z)))
    f.paint("dot", lambda s: top(s) & (s.z > .195) & (s.z < .74) & (np.abs(np.mod(s.z / .040, 1) - .0) < .06) | top(s) & (s.z > .195) & (s.z < .74) & (np.abs(np.mod(s.z / .040, 1) - 1.0) < .06))
    f.spots("dot", 40, (.0036, .0062), lambda z, y: .015 < z < .185 and -.020 < y < f.top(z) * .96, 4, apart=1.5, jitter=.1)
    f.paint("dot", lambda s: np.hypot((np.mod(s.k, 1) - .5) / .24, (np.mod(s.r * 4, 1) - .5) / .24) < 1, on="sail arm tail")
    for i in range(5):
        f.paint("tone", lambda s: (np.abs(s.z - .210 - .018 * i + .02 * s.y) < .0024) & (s.y > -.050) & (s.y < .030))
    # Two little pilot fish travel with her.
    for x, y, z, k in ((.120, -.125, .115, 0), (.060, -.150, .190, 1)):
        way = lambda p, z=z, k=k: (np.stack([.030 * np.clip((p[:, 2] - z) / .05, -.3, 1), 0 * p[:, 2], 0 * p[:, 2]], -1), (p[:, 2] - z) * 40 + k * 2)
        f.ball((x, y, z), (.0115, .0160, .036), "pilot", sides=8, rows=7, way=way)
        for dz in (-.012, .010):
            f.ball((x, y, z + dz), (.0121, .0163 - abs(dz) * .06, .0040), "ink", sides=8, rows=4, way=way)
        f.ball((x + .0095, y + .003, z - .025), .0040, "light", sides=5, rows=4, way=way)
        f.ball((x - .0095, y + .003, z - .025), .0040, "light", sides=5, rows=4, way=way)
        t = np.array([[x, y, z + .030], [x, y + .020, z + .058], [x, y - .020, z + .058]])
        w, m = way(t)
        for side in (1, -1):
            f.add(t + [side * .001, 0, 0], np.tile([side, 0, 0.0], (3, 1)), "pilot", .5, .5, [(0, 1, 2)], w, m)
    f.blush(.105, -.016, .026)
    f.face(mouth=[(-.01, -.022), (.010, -.026), (.030, -.026), (.056, -.026), (.078, -.014)], thick=.0050, gill=None, pupil=.66)
    f.lashes()
    return f


@kind
def legend_mars():
    """Ruoste-Roope: fell from a spaceship a hundred years ago, and has swum ever since."""
    look = paints(("9fb4b2", "6f8688"), ("7f9698", "586d72"), ("d3d8cc", "a4aba2"), ("8aa0a0", "5f7578"), ("rust", "cf6f3e", "9c4c2a"), ("brass", "f2c95a", "c19538"), ("red", "ff5a4a", "e0402f", "glow"), ("glass", "bdf2de", "86cdb6", "glow"), ("dark", "4a5358", "343b40"),
                                   iris=("ffd75e", "d6a83a"))
    del look["fin"]
    f = Fish("legend_mars", look, middle=.42, beat=(.010, .42, .120, 1.3), size=288)
    f.body(top=[(0, .030), (.02, .074), (.08, .114), (.20, .148), (.36, .156), (.50, .138), (.60, .110), (.655, .084)],
           low=[(0, -.078), (.02, -.112), (.08, -.138), (.22, -.156), (.38, -.154), (.52, -.128), (.61, -.098), (.655, -.078)],
           wide=.70, stem=.655, blunt=.026, gill=(.235, .012, .012), tip=-.024, square=.60, rings=24, sides=11)
    # Between its body and its tail there is a spring.
    a = np.linspace(0, 2 * PI * 3.25, 27)
    f.hose("spring", [np.array([np.cos(t) * .052, np.sin(t) * .052, .645 + .150 * i / 26]) for i, t in enumerate(a)], [.0105] * 27, "brass", sides=5, steps=46, tipped=False)
    f.ball((0, 0, .805), (.050, .066, .024), "dark", sides=8, rows=6)
    f.fan("tail", lambda q: np.stack([0 * q, .052 - .104 * q, .805 + 0 * q], -1), [(0, .165, .955), (0, .170, 1.0), (0, .060, .965), (0, 0, .955), (0, -.060, .965), (0, -.170, 1.0), (0, -.165, .955)], rays=9, rows=3, thick=.018)
    f.dorsal("sail", .330, .480, .105, back=.82, lean=.040, trail=.050, hollow=-.04, rays=4, thick=.018)
    f.dorsal("under", .470, .580, .085, back=.82, lean=.035, trail=.040, hollow=-.04, below=True, rays=4, thick=.018)
    f.limb("arm", (.300, -.050), (.316, -.106), .140, 4, 60, side=.88, rays=5, thick=.016, flap=.07)
    # A periscope, and a lamp that blinks when it is glad.
    f.lathe((0, .130, .195), (0, 1, 0), [(0, .034), (.012, .034), (.014, .021), (.110, .021), (.112, .026), (.124, .026)], "dark", sides=9)
    f.hose("scope", [(0, .240, .195), (0, .275, .190), (0, .284, .155), (0, .284, .112)], [.022, .023, .023, .027], "dark", sides=9, steps=8, tipped=False)
    f.ball((0, .284, .112), (.024, .024, .008), "glass", sides=9, rows=5)
    f.lathe((0, .100, .560), (0, 1, .25), [(0, .014), (.050, .007), (.064, .007)], "dark", sides=6)
    f.ball((0, .176, .579), .020, "red", sides=9, rows=6)
    f.eye(.112, .030, .056, ahead=.34, rim=1.34, tile=46, bulge=.42)
    p, n = f.on(.112, .030)
    f.zones(belly=[(0, -.092), (.14, -.112), (.38, -.116), (.60, -.072), (.655, -.05)], soft=.004)
    f.paint("back", lambda s: s.y > .086 - .14 * np.maximum(0, s.z - .40), on="body")
    f.fins("sail under tail arm", name="back", root=0, sides=0, rays=False)
    # Rust that has run down from the seams.
    seams = (.352, .470, .572)
    f.paint("rust", lambda s: noise(s.p, 10, 5) + .5 * noise(s.p, 26, 6) + .35 * np.exp(-np.min([np.abs(s.z - z) for z in seams], axis=0) / .018) > .50 - .8 * (s.y > .09))
    f.paint("rust", lambda s: noise(s.p, 12, 9) + .5 * noise(s.p, 30, 2) > .34, on="sail under arm")
    for z in seams:
        f.paint("ink", lambda s: np.abs(s.z - z) < .0026)
        for side in (-.0170, .0170):
            f.paint("brass", lambda s: np.hypot(s.z - z - side, np.mod(s.round, .050) - .025) < .0066)
    f.paint("ink", lambda s: (np.abs(s.y - .086 + .14 * np.maximum(0, s.z - .40)) < .0022) & (s.z > .245))
    # The jaw is a plate of its own; the tail is striped, so that nobody bumps into it.
    f.paint("brass", lambda s: np.hypot(s.t - .216, np.mod(s.round, .050) - .025) < .0066)
    f.paint("brass", True, on="tail")
    f.paint("dark", lambda s: np.mod(s.r * 2.6 + s.q * 5.2, 1) < .46, on="tail")
    for on in ("sail", "under", "arm"):
        f.paint("brass", lambda s: np.hypot((np.mod(s.k, 1) - .5) / .13, (s.r - .20) / .055) < 1, on=on)
    f.paint("brass", lambda s: (s.er > 1.06) & (s.er < 1.34), on="eye")
    f.paint("dark", lambda s: (s.er > 1.12) & (s.er < 1.27) & (np.abs(np.mod(np.arctan2(s.ex, s.ey) / PI * 4, 1) - .5) < .10), on="eye")
    f.gloss([(.262, .108), (.335, .114)], .008, pieces=((0, 1),))
    f.gloss([(.375, .108), (.450, .100)], .008, pieces=((0, .6), (.72, 1)))
    f.face(mouth=[(-.01, -.066), (.024, -.074), (.058, -.074), (.094, -.050)], thick=.0052, gill_thick=.0032, gill=(.03, .97), ring=(.97, 1.06), pupil=.56)
    f.fit = 1.0
    return f


@kind
def legend_jungle():
    """Rouva Rubiini: a giant arapaima with rubies in her tail."""
    f = Fish("legend_jungle", paints(("8db8a0", "638b78"), ("4f7f70", "355a50"), ("fbeed2", "d6c5a4"), ("5e8a7a", "406457"), ("ruby", "ea3a50", "b0243a"), ("gem", "ff8fa0", "e8405a", "glow"), ("copper", "d99a5c", "a87040"), ("blush", *BLUSH), iris=("f8d25a", "c9a03a")),
             middle=.44, beat=(.014, .28, .105, 1.6), size=288)
    f.body(top=[(0, .034), (.03, .050), (.09, .064), (.18, .086), (.32, .112), (.48, .116), (.64, .102), (.78, .074), (.90, .042)],
           low=[(0, .004), (.03, -.026), (.10, -.062), (.20, -.092), (.34, -.116), (.50, -.118), (.64, -.102), (.78, -.072), (.90, -.040)],
           wide=.66, stem=.90, blunt=.030, gill=(.215, .044, .007), tip=.020, rings=27, part=(None, 78))
    f.dorsal("sail", .600, .880, .072, back=.80, lean=.050, trail=.030, hollow=-.12, peak=.2, front=.6, rays=17)
    f.dorsal("under", .620, .880, .070, back=.80, lean=.050, trail=.030, hollow=-.12, peak=.2, front=.6, below=True, rays=16)
    f.tail_fin(.082, fork=-.40, blunt=.18, rays=9)
    f.limb("arm", (.255, -.070), (.264, -.098), .115, 6, 48, side=.78)
    f.limb("hip", (.540, None), (.570, None), .080, 56, 20, rays=6, flap=.03)
    f.eye(.100, .026, .031, ahead=.38, up=.06)
    f.zones(back=[(0, .038), (.12, .044), (.35, .058), (.60, .050), (.90, .016)], belly=[(0, -.004), (.12, -.044), (.35, -.076), (.60, -.080), (.90, -.036)])
    f.paint("copper", lambda s: (s.z < .235 + .05 * noise(s.p, 8, 1)) & (s.y > .000) & (noise(s.p, 13, 5) + .4 * noise(s.p, 31, 3) > -.05) & (s.y < f.top(s.z) * .9))
    f.fins("sail under tail arm hip", root=.03, sides=.10)
    f.scales(long=.044, high=.044, thick=.0036, start=.225)
    # Toward her tail the edges of the scales turn red.
    red = lambda s: smooth(.34, .80, s.z)
    f.scales("ruby", long=.044, high=.044, thick=.0125, start=.225, where=lambda s: noise(s.p, 21, 7) * .5 + .5 < red(s) * 1.12)
    f.spots("ruby", 26, (.010, .017), lambda z, y: .60 < z < .99, 3, on="sail", apart=.9)
    for on in ("sail", "under"):
        f.paint("ruby", lambda s: s.r > .74 + .06 * np.cos(s.k * 6.28), on=on)
    f.paint("ruby", lambda s: s.r > .34, on="tail")
    f.rays("tail", start=.40)
    # Her necklace.
    for i, a in enumerate(np.linspace(.62, PI - .02, 7)):
        p, n = f.skin(np.array(.216), np.array(a))
        r = .0115 if i < 6 else .017
        f.ball(p + n * r * .55 + np.array([0, 0, .004]), r, "gem", sides=7, rows=5, both=i < 6)
    f.blush(.140, -.016, .026)
    f.gloss([(.24, .080), (.40, .090), (.58, .078), (.78, .050)], .006)
    f.face(mouth=[(-.005, .012), (.026, -.004), (.056, -.016), (.084, -.012)], thick=.0044, gill=(.2, .86))
    f.lashes()
    return f
