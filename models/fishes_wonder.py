"""Fish that live in no book but ours: those of the magic pond, of the night and of Mars."""
import numpy as np

from fish_shapes import Fish, noise, paints, puffs, shelf, smooth, unit
from fishes_long import pike_body
from fishes_salmon import trout_face, trout_like

MODELS, kind = shelf()
PI = np.pi
BLUSH = ("a06e5c", "a06e5c", "tone", "soft")


# ------------------------------------------------------------ the magic pond

@kind
def fairy_pike():
    """Keijuhauki: a little pike with the wings of a butterfly."""
    f = Fish("fairy_pike", paints(("dcc0f4", "ac90cc"), ("a883da", "7f5fb0"), ("fff3f8", "e2d0de"), ("f7a8cf", "c97ba4"), ("wing", "ffd0e6", "e6a2c4"), ("rim", "8a68cc", "664a9e"), ("spark", "fff4a8", "ead77e", "glow"),
                                  ("blush", *BLUSH), iris=("7fdcc8", "4fa898")), middle=.44)
    f.body(top=[(0, .012), (.04, .026), (.09, .040), (.15, .062), (.22, .088), (.34, .106), (.52, .104), (.66, .086), (.78, .054), (.86, .040)],
           low=[(0, -.022), (.04, -.038), (.10, -.054), (.18, -.078), (.30, -.098), (.50, -.100), (.66, -.082), (.78, -.050), (.86, -.040)],
           wide=[(0, .034), (.03, .046), (.08, .050), (.14, .058), (.20, .068), (.32, .074), (.55, .070), (.70, .050), (.86, .008)],
           stem=.86, blunt=.030, gill=(.225, .040, .006), tip=-.006)
    f.dorsal("sail", .650, .770, .110, back=.62, lean=.045, trail=.050, hollow=-.14, peak=.2, front=.8)
    f.dorsal("under", .670, .775, .096, back=.60, lean=.040, trail=.045, hollow=-.14, peak=.2, front=.8, below=True)
    f.tail_fin(.140, fork=.40, blunt=.10)
    f.limb("arm", (.255, -.054), (.263, -.082), .100, 6, 50)
    f.limb("hip", (.470, None), (.500, None), .088, 60, 18, rays=6, flap=.03)
    root = lambda q: np.stack([.016 + .022 * np.sin(q * PI), .092 - .004 * q, .300 + .110 * q], -1)
    f.fan("wing", root, [(.150, .330, .200), (.250, .400, .260), (.300, .370, .360), (.280, .270, .440), (.210, .180, .470)], rays=9, rows=4, both=True, flap=(.11, -.07, 0), slow=True, tile=(64, 52), curl=(0, .04, 0), thick=.005)
    root = lambda q: np.stack([.030 + 0 * q, .084 - .008 * q, .400 + .060 * q], -1)
    f.fan("wing2", root, [(.190, .190, .470), (.235, .160, .540), (.215, .100, .600), (.140, .080, .610)], rays=7, rows=4, both=True, flap=(.08, -.05, 0), slow=True, tile=(46, 44), thick=.005)
    for x, z in ((.075, -.020),):
        f.hose("feeler", [(.018, .062, .150), (.030, .125, .115), (.055, .175, .060), (x, .186, z + .015)], [.0055, .0045, .0040, .0034], "rim", sides=5, steps=7, both=True)
        f.ball((x + .003, .186, z + .006), .0125, "spark", sides=8, rows=5, both=True)
    f.eye(.140, .034, .036, ahead=.36, up=.12)
    f.zones(back=[(0, .004), (.10, .022), (.22, .050), (.50, .062), (.70, .046), (.86, .014)], belly=[(0, -.030), (.12, -.050), (.30, -.062), (.50, -.064), (.70, -.046), (.86, -.022)])
    f.fins("sail under tail arm hip")
    f.fins("wing wing2", "wing", root=0, rays=False)
    f.paint("rim", lambda s: (s.r > .86 + .05 * np.cos(s.k * 6.28)) | (s.q < .05) | (s.q > .95), on="wing wing2")
    f.paint("rim", lambda s: (s.ray < .055) & (s.r < .90), on="wing wing2")
    f.paint("fin", lambda s: (np.hypot((s.q - .5) / .24, (s.r - .60) / .22) < 1), on="wing wing2")
    f.paint("spark", lambda s: (np.hypot((s.q - .5) / .10, (s.r - .60) / .095) < 1), on="wing wing2")
    f.paint("spark", lambda s: np.hypot((np.mod(s.k, 1) - .5) / .24, (s.r - .925) / .032) < 1, on="wing")
    for i, (z, y) in enumerate(((.290, .030), (.345, -.010), (.405, .034), (.462, -.012), (.520, .032), (.580, -.008), (.640, .026), (.700, -.004), (.765, .014))):
        f.star("spark", z, y, .0150 if i % 2 == 0 else .0110, tips=4, deep=.32, turn=PI / 4)
    f.blush(.172, -.030, .024)
    f.gloss([(.25, .076), (.42, .086), (.62, .074), (.80, .034)], .006)
    f.face(mouth=[(-.01, -.016), (.035, -.024), (.074, -.028), (.104, -.012)], thick=.0036)
    return f


@kind
def rainbow_trout():
    """Sateenkaaritaimen: it has swum through a rainbow, and the colours stayed."""
    f = trout_like("rainbow_trout", {"side": ("fff3de", "dfcdb6"), "fin": ("7ccfd6", "4f9fa8"), "red": ("f2584a", "c03e34"), "orange": ("fb9a42", "cd7029"), "yellow": ("fbd54e", "d0a732"), "green": ("74c26a", "4e9448"),
                                     "blue": ("4fa6de", "3479b0"), "violet": ("9574d6", "6c4fa8"), "blush": BLUSH, "gloss": ("a5a29a", "8d8a84", "tone"), "iris": ("fff0b8", "d2bc7c"), "ink": ("38231b", "261712"), "light": ("fff9ea", "f3e6cc")},
                   deep=1.16, eye=.038, tail=.150, fork=.30)
    colors = ["violet", "blue", "green", "yellow", "orange", "red"]
    level = lambda s: f.level(s.z, s.y) + .07 * np.sin(s.z * 13 + .5) + .03 * noise(s.p, 12, 3)
    for i, name in enumerate(colors):
        high = .95 - i * .285
        f.paint(name, lambda s: (level(s) < (high if i else 9)) & (level(s) > high - .285) & (s.z > .120 + .035 * np.cos(i * 1.9) + .02 * noise(s.p, 30, i)))
        # In the tail they fan out, in the sail they stand.
        a = i / 6
        f.paint(name, lambda s: (s.q >= a) & (s.q < a + 1 / 6), on="tail")
        f.paint(name, lambda s: (s.r < 1 - a * .98) & (s.r >= 1 - (a + 1 / 6) * .98), on="sail")
    f.fins("fat under arm hip", rays=False)
    f.paint("violet", lambda s: s.r > .72, on="under arm hip fat")
    f.blush(.128, -.034, .026)
    f.gloss([(.24, .098), (.40, .104), (.56, .080), (.76, .040)], .007)
    trout_face(f, .100)
    return f


@kind
def cloudfish():
    """Pilvikala: soft as cotton. When it is sad it rains."""
    f = Fish("cloudfish", paints(("fdfbf6", "d5dcf0"), ("ffffff", "e6eaf8"), ("c9d6f4", "a4b4de"), ("dfe8fb", "b4c2e6"), ("drop", "6fc0ee", "4892c4", "glow"), ("blush", *BLUSH), iris=("8fb8f0", "6288c4")), middle=.42, beat=(.016, .34, .10, 1.4))
    top = puffs([(.135, .000, .135), (.270, .105, .150), (.450, .080, .150), (.590, .010, .125), (.70, .0, .070)], 0, .755, many=34)
    low = puffs([(.115, .030, .130), (.250, .080, .135), (.410, .085, .140), (.560, .045, .120), (.69, .0, .075)], 0, .755, below=True, many=34)
    f.body(top=top, low=[(z, y - .02 * smooth(0, .1, z)) for z, y in low],
           wide=[(0, .02), (.03, .085), (.10, .135), (.18, .140), (.24, .170), (.33, .185), (.42, .172), (.50, .160), (.60, .125), (.68, .070), (.755, .028)],
           stem=.755, blunt=.018, gill=None, tip=-.010, mid=[(0, -.005), (.4, .01), (.755, 0)], rings=36, sides=11)
    puff = lambda name, z, y, r, x=0.0: f.ball((x, y, z), r, name, sides=9, rows=6, both=x > 0)
    # Its tail is a little cloud of its own.
    for z, y, r in ((.800, .000, .046), (.860, .058, .064), (.868, -.052, .060), (.930, .010, .060), (.925, .092, .044), (.930, -.082, .040)):
        puff("back", z, y, (r * .62, r, r))
    for z, y, x, r in ((.345, -.060, .178, .044), (.395, -.082, .204, .036)):
        puff("back", z, y, (r * .8, r * .8, r * 1.2), x)
    f.eye(.098, .022, .042, ahead=.42)
    # Drops of rain that never fall far.
    for z, y, x in ((.235, -.215, .045), (.385, -.255, .000), (.520, -.210, .050)):
        f.lathe((x, y - .030, z), (0, 1, 0), [(-.010, .000), (-.003, .022), (.018, .033), (.044, .025), (.092, .002)], "drop", sides=9, both=x > 0)
    f.paint("belly", lambda s: s.y < -.052 - .022 * np.abs(np.sin(s.z * 17 + .6)) + .015 * noise(s.p, 14, 1))
    f.paint("fin", lambda s: (s.y >= -.052 - .022 * np.abs(np.sin(s.z * 17 + .6)) + .015 * noise(s.p, 14, 1)) & (s.y < -.004 - .030 * np.abs(np.sin(s.z * 13 + 1.1)) + .015 * noise(s.p, 14, 4)) & (s.z > .19))
    # Curls, drawn as a child draws a cloud.
    for z, y, r, a, b in ((.300, .120, .062, -.6, 2.6), (.480, .080, .058, -.4, 2.4), (.610, .030, .044, -.2, 2.2), (.400, .010, .050, .2, 2.7)):
        f.paint("belly", lambda s: (np.abs(np.hypot(s.z - z, s.y - y) - r) < .0050) & (lambda t: (t > a) & (t < b))(np.arctan2(s.y - y, s.z - z)))
    f.blush(.140, -.036, .032)
    f.face(mouth=[(-.01, -.026), (.018, -.034), (.038, -.032), (.052, -.016)], thick=.0040)
    return f


@kind
def unicornfish():
    """Yksisarviskala: a golden horn, and a mane instead of a fin."""
    f = Fish("unicornfish", paints(("fff6f8", "dccbe0"), ("fbdcec", "d6b0c8"), ("ffffff", "e4dced"), ("ff9fc6", "cf739c"), ("lilac", "b89cf0", "8c72c4"), ("mint", "8fe0dc", "62b0ae"), ("gold", "fbd04e", "cda02f"), ("blush", *BLUSH), iris=("a98cf0", "7d62c4")), middle=.42)
    f.body(top=[(0, .004), (.04, .044), (.10, .088), (.20, .130), (.34, .146), (.50, .124), (.66, .080), (.80, .044)],
           low=[(0, -.026), (.05, -.056), (.14, -.090), (.30, -.122), (.44, -.120), (.58, -.092), (.70, -.060), (.80, -.042)],
           wide=.60, stem=.80, blunt=.036, gill=(.215, .044, .006), tip=-.012)
    # The mane: locks of three colours from its forehead to its tail.
    f.back_fin("mane", .130, .690, [(.150, .220), (.230, .275), (.330, .292), (.440, .282), (.550, .240), (.660, .190), (.770, .115)], rays=19, dip=lambda q: .20 + 0 * q, curl=(0, .05, -.05), ripple=.03, thick=.010, tile=(110, 32))
    f.dorsal("under", .590, .700, .100, back=.45, lean=.040, trail=.050, hollow=-.04, below=True, rays=7)
    f.tail_fin(.190, fork=.46, blunt=.10, power=1.2, rays=15, ripple=.04, dip=.10)
    f.limb("arm", (.242, -.054), (.252, -.086), .130, 0, 52, side=.8)
    f.limb("hip", (.385, None), (.420, None), .110, 68, 18, flap=.04)
    f.hose("horn", [(0, .088, .092), (0, .135, .045), (0, .188, -.008), (0, .240, -.060)], [.024, .017, .010, .0015], sides=10, steps=9, tile=(50, 26), up=(0, 1, 1))
    f.eye(.100, .026, .042, ahead=.42)
    f.zones(belly=[(0, -.036), (.16, -.064), (.40, -.076), (.62, -.050), (.80, -.026)])
    locks = lambda s: np.mod(np.floor(s.k * .75 + .25 * np.sin(s.r * 4)), 3)
    f.paint("fin", True, on="mane tail under arm hip")
    f.paint("lilac", lambda s: locks(s) == 1, on="mane tail")
    f.paint("mint", lambda s: locks(s) == 2, on="mane tail")
    f.paint("side", True, on="arm")
    f.rays("mane under arm hip tail")
    f.paint("lilac", lambda s: s.r > .74, on="arm hip under")
    f.paint("gold", True, on="horn")
    f.paint("tone", lambda s: np.mod(s.l * 7 + s.a / PI, 1) < .20, on="horn")
    for i, (z, y, r) in enumerate(((.560, .010, .020), (.625, -.018, .013), (.500, -.030, .012), (.640, .028, .011), (.700, .000, .014))):
        f.star("gold", z, y, r, turn=i * .4)
    f.scales(where=lambda s: (s.y > -.04) & (s.z < .50) & (s.y < .075), long=.034, high=.034, thick=.0016, name="back")
    f.blush(.138, -.034, .028)
    f.face(mouth=[(-.01, -.024), (.020, -.032), (.040, -.030), (.054, -.014)], thick=.0036, nostril=(.020, -.006))
    return f


@kind
def candyfish():
    """Karkkikala: it looks good enough to eat, but it is wrapped up."""
    f = Fish("candyfish", paints(("fff2df", "e0cbb4"), ("f4566c", "c43a52"), ("fff2df", "e0cbb4"), ("ffa9c4", "d57c9a"), ("mint", "86dcc6", "5cae9a"), ("blush", *BLUSH), iris=("9fdc7a", "70a852")), middle=.36, beat=(.012, .40, .14, 1.5))
    r = .262
    circle = lambda z: np.sqrt(np.maximum(r * r - (z - r) ** 2, 0))
    zs = np.array([0, .012, .035, .07, .12, .18, .262, .34, .40, .45, .485])
    neck = [(.520, .066), (.555, .052), (.585, .060)]
    out = [(float(z), float(circle(z))) for z in zs] + neck
    f.body(top=out, low=[(z, -y) for z, y in out], wide=[(z, y * (.72 if z < .5 else .80)) for z, y in out], stem=.585, blunt=.012, gill=None, tip=0, mid=[(0, 0), (.585, 0)], rings=26, sides=11)
    # The paper is twisted behind it and opens out into its tail.
    f.tail([(.930, .245), (1.0, .185), (.965, .090), (1.0, 0), (.965, -.090), (1.0, -.185), (.930, -.245)], rays=13, rows=4, dip=.16, ripple=.03, pleat=.030, thick=.008)
    f.dorsal("sail", .200, .330, .120, back=.80, lean=.010, trail=.030, hollow=-.05, rays=7, dip=.20, pleat=.014)
    f.dorsal("under", .220, .320, .090, back=.80, lean=.010, trail=.030, hollow=-.05, rays=6, dip=.20, pleat=.014, below=True)
    f.limb("arm", (.262, -.040), (.276, -.090), .120, -10, 60, out=.8, side=.84, rays=7, flap=.08)
    f.eye(.098, .040, .050, ahead=.46)
    # The swirl of a peppermint.
    turn = lambda s: np.arctan2(s.y, s.z - r) + 6.2 * np.hypot(s.z - r, s.y)
    f.paint("back", lambda s: (np.sin(turn(s) * 4) > .06) & (s.z < .50) & (np.hypot((s.z - .06) / .135, (s.y + .01) / .125) > 1))
    f.paint("back", lambda s: (s.z >= .50) & (np.mod(s.a / PI * 5, 1) < .5))
    f.paint("fin", True, on="tail sail under")
    f.paint("belly", lambda s: np.mod(s.k * .5 + .25, 1) < .5, on="tail")
    f.paint("back", lambda s: s.r > .84, on="tail sail under")
    f.paint("mint", True, on="arm")
    f.rays("arm")
    f.blush(.128, -.048, .032)
    f.gloss([(.150, .165), (.260, .205), (.380, .170)], .011, pieces=((0, .6), (.7, 1)))
    f.face(mouth=[(-.01, -.034), (.012, -.044), (.030, -.046), (.050, -.030)], thick=.0046)
    return f


# ------------------------------------------------------------ the waters of the night

@kind
def glowfish():
    """Hohtokala: it lights its own way."""
    f = Fish("glowfish", paints(("6fd9d0", "44a6a2"), ("3fa8b0", "2b7a86"), ("d9fbe8", "a8d8c4"), ("a98af0", "7c62c0"), ("lamp", "f4ffc0", "d8e89a", "glow"), ("halo", "a8f7e0", "7cd4bc", "glow"), ("blush", *BLUSH), iris=("d9b3ff", "a57fd0")), middle=.40, beat=(.018, .27, .13, 1.5))
    f.body(top=[(0, .004), (.04, .058), (.10, .108), (.20, .152), (.34, .166), (.50, .134), (.64, .080), (.76, .046)],
           low=[(0, -.036), (.05, -.082), (.13, -.124), (.26, -.156), (.40, -.152), (.54, -.112), (.66, -.066), (.76, -.042)],
           wide=.60, stem=.76, blunt=.042, gill=(.215, .042, .007), tip=-.016)
    f.dorsal("sail", .240, .560, .150, back=.72, lean=.070, trail=.110, hollow=-.02, peak=.2, front=.75, rays=13, rows=4, ripple=.035, dip=.10)
    f.dorsal("under", .460, .620, .125, back=.72, lean=.060, trail=.100, hollow=-.04, below=True, rays=9, rows=4, ripple=.035, dip=.10)
    f.tail_fin(.205, fork=.34, blunt=.12, power=1.2, rays=13, ripple=.045, dip=.10)
    f.limb("arm", (.245, -.060), (.256, -.098), .160, -4, 54, side=.8, flap=.08)
    f.limb("hip", (.360, None), (.395, None), .150, 66, 26, side=.7, flap=.05)
    f.eye(.098, .032, .048, ahead=.44)
    f.zones(back=[(0, .060), (.12, .084), (.35, .100), (.60, .058), (.76, .018)], belly=[(0, -.056), (.14, -.092), (.38, -.106), (.60, -.064), (.76, -.022)])
    f.fins("sail under tail arm hip")
    for on in ("sail", "under", "tail"):
        f.paint("halo", lambda s: s.r > .90 + .02 * np.cos(s.k * 6.28), on=on)
        f.paint("lamp", lambda s: np.hypot((np.mod(s.k, 2) - 1) / .30, (s.r - .72) / .055) < 1, on=on)
    row = [(z, .010 - .020 * np.sin((z - .24) / .52 * PI), .0150 - .0085 * (z - .24) / .52) for z in np.linspace(.262, .745, 9)]
    for z, y, r in row:
        f.paint("halo", lambda s: np.hypot(s.z - z, s.y - y) < r * 1.55)
        f.paint("lamp", lambda s: np.hypot(s.z - z, s.y - y) < r * .85)
    for z, y in ((.300, .070), (.385, .078), (.470, .064), (.550, .042), (.320, -.068), (.410, -.072), (.500, -.056)):
        f.paint("halo", lambda s: np.hypot(s.z - z, s.y - y) < .0085)
    f.blush(.146, -.036, .030)
    f.gloss([(.22, .112), (.34, .124), (.50, .100)], .007, pieces=((0, .6), (.7, 1)))
    f.face(mouth=[(-.01, -.032), (.020, -.041), (.040, -.039), (.056, -.022)], thick=.0040)
    return f


@kind
def lanternfish():
    """Lyhtykala: it carries a lantern on its forehead, and shows others the way home."""
    f = Fish("lanternfish", paints(("6a6fb4", "4a4e8a"), ("484d92", "33376c"), ("a9a6dc", "807db4"), ("8f78cc", "68559c"), ("glow", "ffdf6a", "e8bc48", "glow"), ("frame", "5a3f33", "3f2b23"), ("spark", "ffd98a", "dcb465", "glow"), ("blush", *BLUSH), iris=("ffcf5a", "d2a038")),
             middle=.42, beat=(.012, .40, .13, 1.6))
    f.body(top=[(0, .020), (.03, .092), (.08, .158), (.18, .230), (.32, .246), (.48, .180), (.62, .098), (.74, .060)],
           low=[(0, -.110), (.03, -.170), (.09, -.224), (.20, -.272), (.34, -.272), (.48, -.200), (.62, -.104), (.74, -.058)],
           wide=[(0, .080), (.03, .138), (.08, .180), (.18, .220), (.32, .220), (.48, .150), (.62, .070), (.74, .014)],
           stem=.74, blunt=.050, gill=None, tip=-.045, mid=[(0, -.045), (.3, -.02), (.74, 0)], sides=11, rings=24)
    f.dorsal("sail", .400, .580, .120, back=.62, lean=.060, trail=.070, hollow=-.12, peak=.2, front=.75, rays=9, dip=.12)
    f.dorsal("under", .480, .620, .100, back=.62, lean=.050, trail=.060, hollow=-.12, peak=.2, front=.75, below=True, rays=7, dip=.12)
    f.tail_fin(.140, fork=-.16, blunt=.14, rays=9, dip=.10, ripple=.03)
    f.limb("arm", (.310, -.060), (.328, -.130), .150, -20, 50, out=.85, side=.86, rays=8, flap=.08, dip=.10)
    # The rod on its forehead and a real little lantern in the end of it.
    sway = lambda l, p: (np.array([.075, 0, 0]) * np.clip(l, 0, 1)[:, None] ** 1.5, np.clip(l, 0, 1) * 1.6)
    f.hose("rod", [(0, .195, .130), (0, .300, .110), (0, .378, .040), (0, .388, -.050), (0, .345, -.112)], [.0125, .0100, .0080, .0065, .0055], "frame", sides=6, steps=10, swing=sway)
    c = np.array([0, .262, -.118])
    hang = lambda p: (np.tile([.075, 0, 0.0], (len(p), 1)), np.full(len(p), 1.6))
    f.ball(c, (.044, .050, .044), "glow", sides=8, rows=6, way=hang)
    for y, r, h in ((.052, .040, .018), (-.052, .034, .012)):
        f.ball(c + [0, y, 0], (r, h, r), "frame", sides=8, rows=4, way=hang)
    f.ball(c + [0, .074, 0], (.010, .014, .010), "frame", sides=6, rows=4, way=hang)
    for a in np.arange(4) * PI / 2 + PI / 4:
        f.ball(c + [np.sin(a) * .042, 0, np.cos(a) * .042], (.0050, .052, .0050), "frame", sides=4, rows=4, way=hang)
    f.eye(.112, .056, .054, ahead=.40, tile=42)
    f.zones(back=[(0, .080), (.12, .120), (.35, .130), (.60, .070), (.74, .024)], belly=[(0, -.110), (.14, -.140), (.38, -.150), (.60, -.080), (.74, -.026)], soft=.018)
    f.fins("sail under tail arm")
    f.spots("spark", 16, (.0080, .0135), lambda z, y: .28 < z < .72 and -.090 < y < .110, 6, apart=1.8, jitter=.1)
    f.blush(.158, -.034, .036)
    f.gloss([(.180, .175), (.300, .192), (.460, .150)], .010, pieces=((0, .5), (.6, 1)))
    f.face(mouth=[(-.01, -.092), (.022, -.104), (.056, -.106), (.092, -.074)], thick=.0056)
    for z in (.026, .056):
        f.paint("light", lambda s: (np.abs(s.z - z) < .0095 * np.clip((s.y + .074) / -.026, 0, 1)) & (s.y < -.074) & (s.y > -.102))
    return f


@kind
def moonfish():
    """Kuukala: bent like the new moon."""
    f = Fish("moonfish", paints(("fdeeb0", "dcc27c"), ("f3d680", "cca655"), ("fffbe4", "e6dcb8"), ("c9b8f0", "9a88c8"), ("crater", "eccf83", "c5a158"), ("star", "fff6b8", "ecdc8c", "glow"), ("blush", *BLUSH), iris=("8fa8ee", "6078bc")), middle=.47, beat=(.03, .30, .10, 1.4))
    f.body(top=[(0, .006), (.04, .036), (.12, .072), (.26, .108), (.42, .122), (.58, .108), (.74, .066), (.88, .026)],
           low=[(0, -.026), (.05, -.056), (.14, -.096), (.28, -.142), (.44, -.160), (.60, -.140), (.76, -.082), (.88, -.026)],
           wide=.62, stem=.88, blunt=.032, gill=(.225, .040, .006), tip=-.010, rings=28)
    f.dorsal("sail", .420, .560, .080, back=.70, lean=.030, trail=.040, hollow=-.18, peak=.3, front=.7, rays=8, dip=.10)
    f.dorsal("under", .400, .620, .085, back=.62, lean=.050, trail=.060, hollow=-.16, peak=.3, front=.7, below=True, rays=11, dip=.10)
    f.tail_fin(.115, fork=.30, blunt=.12, rays=9)
    f.limb("arm", (.262, -.062), (.274, -.098), .130, -6, 54, side=.8, flap=.07)
    f.eye(.112, .016, .034, ahead=.40)
    f.zones(back=[(0, .060), (.12, .070), (.40, .086), (.70, .046), (.88, .012)], belly=[(0, -.060), (.16, -.080), (.40, -.108), (.70, -.066), (.88, -.012)])
    f.fins("sail under tail arm")
    for z, y, r in ((.330, .040, .026), (.420, -.040, .034), (.520, .036, .024), (.600, -.030, .026), (.390, .084, .012), (.700, .016, .016), (.310, -.050, .013), (.505, -.086, .014), (.660, .048, .010)):
        f.paint("crater", lambda s: np.hypot(s.z - z, s.y - y) < r * (1 + .10 * noise(s.p, 30, 2)))
        f.paint("tone", lambda s: (np.hypot(s.z - z, s.y - y) < r) & (np.hypot(s.z - z - r * .22, s.y - y + r * .26) > r * .86))
    f.star("star", .775, .000, .022, turn=.3)
    f.blush(.158, -.038, .026)
    f.gloss([(.25, .084), (.42, .102), (.60, .086)], .006, pieces=((0, .55), (.65, 1)))
    f.face(mouth=[(-.01, -.022), (.020, -.031), (.042, -.031), (.060, -.016)], thick=.0038, lid=.42, lid_paint="back")

    # The whole fish is bent into a sickle: both ends up.
    front, rear, still = 1.75, 3.6, .40

    def sickle(p):
        z = p[:, 2] - still
        k = np.where(z < 0, front, rear)
        a = z * k * (1 - .28 * np.abs(z))
        # Along the bend, and up from it.
        r = 1 / k
        q = p.copy()
        q[:, 2] = still + (r - p[:, 1]) * np.sin(a)
        q[:, 1] = r - (r - p[:, 1]) * np.cos(a)
        return q
    f.warp = sickle
    f.fit = .90
    return f


@kind
def dreamfish():
    """Unikala: it sleeps all day long in its night cap."""
    f = Fish("dreamfish", paints(("b9c8f6", "8d9ccc"), ("94a4e2", "6d7cb6"), ("f2f0ff", "cdc9e6"), ("e3c4f2", "b596c6"), ("cap", "6c74cc", "4d549c"), ("stripe", "f7f1e2", "d6ccb8"), ("star", "ffe88a", "e2c55e", "glow"), ("blush", *BLUSH)), middle=.42, beat=(.014, .32, .10, 1.4))
    f.body(top=[(0, .004), (.04, .066), (.10, .118), (.20, .166), (.34, .176), (.50, .142), (.64, .090), (.78, .054)],
           low=[(0, -.044), (.05, -.096), (.13, -.140), (.26, -.174), (.40, -.170), (.54, -.130), (.67, -.080), (.78, -.050)],
           wide=.76, stem=.78, blunt=.050, gill=None, tip=-.020)
    f.dorsal("sail", .400, .580, .092, back=.75, lean=.040, trail=.050, hollow=-.20, peak=.3, front=.75, rays=9)
    f.dorsal("under", .500, .620, .080, back=.75, lean=.040, trail=.050, hollow=-.20, peak=.3, front=.75, below=True, rays=7)
    f.tail_fin(.130, fork=-.16, blunt=.16, rays=9, ripple=.03)
    f.limb("arm", (.245, -.066), (.262, -.120), .130, 6, 74, side=.86, rays=8, flap=.05)
    f.eye(.100, .010, .050, ahead=.42, bulge=.34, tile=40)
    # Its night cap hangs down over its back; a star shines on it, and there is a ball at the end.
    sway = lambda l, p: (np.array([.060, 0, 0]) * np.clip((l - .3) / .7, 0, 1)[:, None] ** 1.4, np.clip(l, 0, 1) * 2.2 + .9)
    f.hose("cap", [(0, .108, .165), (0, .186, .158), (0, .262, .180), (0, .305, .250), (0, .278, .340), (0, .212, .385)], [.122, .104, .078, .054, .032, .016], steps=13, sides=14, tile=(80, 44), up=(0, 0, -1), swing=sway)
    f.hose("cuff", [(0, .104, .166), (0, .122, .164), (0, .142, .162)], [.128, .137, .126], "stripe", sides=14, steps=5, tipped=False)
    f.ball((0, .196, .394), .034, "stripe", sides=9, rows=6, way=lambda p: (np.tile([.060, 0, 0.0], (len(p), 1)), np.full(len(p), 3.1)))
    f.zones(back=[(0, .090), (.12, .110), (.35, .110), (.60, .070), (.78, .024)], belly=[(0, -.064), (.14, -.100), (.38, -.116), (.60, -.076), (.78, -.028)], soft=.016)
    f.fins("sail under tail arm")
    f.paint("cap", True, on="cap")
    f.paint("stripe", lambda s: np.mod(s.l * 5.5, 1) < .34, on="cap")
    # Pyjamas: soft stripes across.
    f.paint("belly", lambda s: (np.abs(np.mod(s.z + .02 * np.sin(s.y * 14), .078) - .039) < .0095) & (s.z > .275) & (s.z < .77))
    for i, (z, y, r) in enumerate(((.352, .040, .019), (.508, -.030, .017), (.430, -.066, .013), (.585, .034, .013), (.668, -.010, .011))):
        f.star("star", z, y, r, turn=i * .5)
    f.blush(.146, -.056, .036)
    f.asleep()
    f.stroke("ink", [(.004, -.050), (.022, -.056), (.040, -.052), (.050, -.040)], .0042, .0020)
    f.marks["mouth"] = [0, -.05, 0]
    return f


# ------------------------------------------------------------ the springs of Mars

@kind
def marsfish():
    """Marskala: red as the dust, with stripes of mint and two feelers."""
    f = Fish("marsfish", paints(("f7935f", "c9663e"), ("dc6a42", "ab4a2d"), ("ffe6c2", "dfbc92"), ("8fe0b6", "5fae88"), ("band", "a9efc9", "72bf97"), ("blush", *BLUSH), iris=("9ff0c4", "66b890")), middle=.42)
    f.body(top=[(0, .006), (.04, .062), (.10, .112), (.20, .158), (.34, .170), (.50, .138), (.64, .088), (.79, .050)],
           low=[(0, -.036), (.05, -.082), (.13, -.122), (.26, -.150), (.40, -.146), (.54, -.112), (.67, -.070), (.79, -.046)],
           wide=.64, stem=.79, blunt=.044, gill=(.225, .044, .007), tip=-.014)
    f.back_fin("sail", .270, .620, [(.280, .275), (.350, .305), (.430, .290), (.510, .245), (.590, .190), (.680, .115)], rays=6, dip=.42, curl=(0, .02, -.02), thick=.012)
    f.dorsal("under", .530, .660, .105, back=.55, lean=.040, trail=.050, hollow=-.08, below=True, rays=4, dip=.36, thick=.012)
    f.tail_fin(.170, fork=.20, blunt=.10, rays=5, dip=.34, thick=.012)
    f.limb("arm", (.255, -.060), (.266, -.100), .130, 0, 56, side=.84, rays=4, dip=.30, flap=.07)
    f.limb("hip", (.380, None), (.415, None), .100, 70, 22, side=.84, rays=4, dip=.30, flap=.04)
    for x, z in ((.080, .010),):
        f.hose("feeler", [(.030, .118, .130), (.046, .205, .120), (.068, .272, .070), (x, .292, z)], [.0090, .0072, .0060, .0050], "back", sides=6, steps=8, both=True, swing=lambda l, p: (np.array([.05, 0, .02]) * np.clip(l, 0, 1)[:, None] ** 1.5, np.clip(l, 0, 1) * 1.5))
        f.ball((x + .002, .293, z - .010), .0210, "band", sides=8, rows=6, both=True, way=lambda p: (np.tile([.05, 0, .02], (len(p), 1)), np.full(len(p), 1.5)))
    f.eye(.112, .038, .054, ahead=.42, tile=40)
    f.zones(back=[(0, .066), (.12, .092), (.35, .106), (.60, .062), (.79, .020)], belly=[(0, -.054), (.14, -.086), (.38, -.096), (.60, -.060), (.79, -.024)])
    for z, w in ((.335, .021), (.470, .019), (.600, .015)):
        f.paint("band", lambda s: (np.abs(s.z - z - .022 * np.sin(s.y * 26) - .10 * s.y) < w) & (s.y > -.092 + .06 * (s.z - .33)))
    f.fins("sail under tail arm hip")
    f.spots("back", 14, (.0065, .0110), lambda z, y: .24 < z < .76 and -.055 < y < .050, 7, apart=1.8, jitter=.4)
    f.blush(.160, -.036, .032)
    f.gloss([(.23, .122), (.36, .132), (.52, .104), (.70, .052)], .007)
    f.face(mouth=[(-.01, -.032), (.022, -.042), (.044, -.041), (.062, -.022)], thick=.0042)
    return f


@kind
def lilyfish():
    """Lummekala: green as a pond, with a leaf and a flower of a water lily on its back."""
    f = Fish("lilyfish", paints(("8cc9a0", "5b9a7c"), ("5fa886", "417f69"), ("fdf3d2", "d9cba6"), ("f6b8cc", "d08aa6"), ("leaf", "6fb866", "4a8c50"), ("petal", "fff4f6", "e2c3d2"), ("heart", "ffd45e", "dba43c"), ("blush", *BLUSH), iris=("ffe08a", "d2a94c")), middle=.42)
    f.body(top=[(0, .006), (.04, .060), (.10, .106), (.20, .146), (.34, .156), (.50, .130), (.64, .086), (.79, .048)],
           low=[(0, -.036), (.05, -.084), (.13, -.126), (.26, -.154), (.40, -.150), (.54, -.114), (.67, -.070), (.79, -.044)],
           wide=.68, stem=.79, blunt=.044, gill=(.225, .044, .007), tip=-.014)
    f.dorsal("under", .530, .660, .100, back=.60, lean=.040, trail=.050, hollow=-.08, below=True, rays=5, dip=.30, thick=.012)
    f.tail_fin(.170, fork=.12, blunt=.16, rays=6, dip=.26, thick=.012)
    f.limb("arm", (.255, -.060), (.266, -.100), .130, 0, 56, side=.84, rays=5, dip=.26, flap=.07)
    f.limb("hip", (.380, None), (.415, None), .100, 70, 22, side=.84, rays=5, dip=.26, flap=.04)
    top = np.array([0, float(f.top(.400)) - .006, .400])
    f.lathe(top, unit(np.array([0, 1, .06])), [(0, .020), (.012, .118), (.022, .122), (.028, .060), (.030, .004)], "leaf", sides=14, both=False)
    for ring, many, out, high, size in ((0, 7, .056, .046, .030), (1, 5, .030, .072, .026)):
        for k in range(many):
            a = 2 * PI * (k + .5 * ring) / many
            f.ball(tuple(top + np.array([np.sin(a) * out, high, np.cos(a) * out])), size, "petal", sides=8, rows=6)
    f.ball(tuple(top + np.array([0, .088, 0])), .024, "heart", sides=8, rows=6)
    f.eye(.112, .036, .052, ahead=.42, tile=40)
    f.zones(back=[(0, .064), (.12, .086), (.35, .096), (.60, .058), (.79, .018)], belly=[(0, -.052), (.14, -.080), (.38, -.090), (.60, -.056), (.79, -.022)])
    f.fins("under tail arm hip")
    f.spots("back", 12, (.0070, .0115), lambda z, y: .24 < z < .76 and -.055 < y < .050, 11, apart=1.8, jitter=.4)
    f.blush(.160, -.036, .032)
    f.gloss([(.23, .110), (.33, .118), (.60, .078), (.70, .050)], .007)
    f.face(mouth=[(-.01, -.032), (.022, -.042), (.044, -.041), (.062, -.022)], thick=.0042)
    return f


@kind
def autumnfish():
    """Ruskakala: yellow in front and red behind like a leaf in autumn, with the veins of a leaf."""
    f = Fish("autumnfish", paints(("f3a53c", "c97a2c"), ("d8562f", "a83d28"), ("ffe09a", "dcb466"), ("e8702f", "b34f25"), ("vein", "fff0b8", "dfc07c"), ("blush", *BLUSH), iris=("ffe58a", "cfa040")), middle=.42)
    f.body(top=[(0, .006), (.04, .066), (.10, .122), (.20, .182), (.34, .204), (.50, .166), (.64, .098), (.79, .044)],
           low=[(0, -.036), (.05, -.090), (.13, -.144), (.26, -.186), (.40, -.182), (.54, -.134), (.67, -.078), (.79, -.040)],
           wide=.46, stem=.79, blunt=.044, gill=(.225, .044, .007), tip=-.014)
    f.back_fin("sail", .240, .640, [(.250, .270), (.320, .335), (.400, .290), (.470, .300), (.560, .215), (.680, .130)], rays=6, dip=.46, curl=(0, .02, -.02), thick=.012)
    f.dorsal("under", .500, .660, .125, back=.55, lean=.040, trail=.060, hollow=-.08, below=True, rays=4, dip=.42, thick=.012)
    f.tail_fin(.215, fork=-.10, blunt=.10, rays=5, dip=.50, thick=.012)
    f.limb("arm", (.255, -.060), (.266, -.100), .130, 0, 56, side=.84, rays=3, dip=.42, flap=.07)
    f.limb("hip", (.380, None), (.415, None), .100, 70, 22, side=.84, rays=3, dip=.42, flap=.04)
    f.eye(.112, .040, .054, ahead=.42, tile=40)
    f.zones(back=[(0, .070), (.12, .098), (.35, .086), (.60, .030), (.79, -.020)], belly=[(0, -.058), (.14, -.098), (.38, -.130), (.60, -.090), (.79, -.036)])
    f.paint("vein", lambda s: (np.abs(s.y - .006) < .0065) & (s.z > .26))
    for z in (.330, .430, .530, .630):
        f.paint("vein", lambda s, z=z: (np.abs(s.z - z - .75 * np.abs(s.y - .006)) < .0070) & (np.abs(s.y - .006) < .105 - .10 * (s.z - .33)))
    f.fins("sail under tail arm hip")
    f.blush(.160, -.036, .032)
    f.gloss([(.23, .136), (.36, .156), (.52, .118), (.70, .046)], .007)
    f.face(mouth=[(-.01, -.032), (.022, -.042), (.044, -.041), (.062, -.022)], thick=.0042)
    return f


@kind
def copperfish():
    """Kuparikala: plates and rivets, and a key in its side. It rings when one knocks."""
    f = Fish("copperfish", paints(("d98a52", "a45f36"), ("b56a3c", "834728"), ("f0b47c", "c08452"), ("c67844", "92532e"), ("green", "7cc4a8", "549a80"), ("brass", "f4cf6a", "c69c40"), iris=("bff0e0", "84bca8")), middle=.43, beat=(.012, .34, .11, 1.8))
    f.body(top=[(0, .020), (.03, .070), (.10, .116), (.22, .158), (.36, .166), (.52, .138), (.68, .086), (.80, .052)],
           low=[(0, -.050), (.03, -.090), (.10, -.124), (.24, -.150), (.38, -.150), (.54, -.122), (.69, -.076), (.80, -.048)],
           wide=.66, stem=.80, blunt=.034, gill=(.235, .020, .010), tip=-.016, square=.72)
    f.dorsal("sail", .300, .500, .125, back=.80, lean=.040, trail=.060, hollow=-.05, rays=5, thick=.014, edge=1.0)
    f.dorsal("under", .540, .660, .100, back=.80, lean=.040, trail=.050, hollow=-.05, below=True, rays=4, thick=.014)
    f.tail_fin(.170, fork=.26, blunt=.06, rays=7, thick=.014)
    f.limb("arm", (.265, -.050), (.276, -.092), .125, 0, 54, side=.86, rays=5, thick=.012, flap=.07)
    # The key that winds it up.
    n = unit(np.array([0, 1, .30]))
    p = np.array([0, float(f.top(.610)) - .012, .610])
    f.lathe(p, n, [(0, .026), (.016, .026), (.020, .015), (.082, .015), (.086, .010)], "brass", sides=8, both=False)
    k, along = p + n * .100, np.array([0, -.30, 1]) / np.hypot(1, .30)
    for s in (1, -1):
        ring = [k + along * (.050 * s + np.cos(a) * .040 * -s) + n * (.012 + np.sin(a) * .038) for a in np.linspace(0, 2 * PI, 9)]
        f.hose("ring", ring, [.0135] * 9, "brass", sides=6, steps=13, tipped=False)
    f.eye(.112, .040, .046, ahead=.38, rim=1.30)
    f.zones(belly=[(0, -.058), (.14, -.084), (.38, -.092), (.60, -.066), (.80, -.028)], soft=.004)
    # Plates: seams across and along, a rivet on each side of every seam.
    seams = (.385, .530, .665)
    f.paint("back", lambda s: (s.y > .066 - .050 * np.clip((s.z - .4) / .4, 0, 1)) & (s.z > .245))
    f.paint("green", lambda s: (noise(s.p, 11, 5) + .4 * noise(s.p, 29, 6) > .42) & (s.z > .16))
    f.paint("green", lambda s: noise(s.p, 15, 8) > .38, on="sail tail under")
    lines = [lambda s, z=z: s.z - z - .012 * (s.y / .1) ** 2 for z in seams]
    for g in lines:
        f.paint("ink", lambda s: np.abs(g(s)) < .0024)
        for side in (-.0150, .0150):
            f.paint("brass", lambda s: (np.hypot(g(s) - side, np.mod(s.round, .044) - .022) < .0056))
    f.paint("ink", lambda s: (np.abs(s.y - .066 + .050 * np.clip((s.z - .4) / .4, 0, 1)) < .0020) & (s.z > .245))
    f.paint("brass", lambda s: np.hypot(s.t - .216, np.mod(s.round, .044) - .022) < .0056)
    f.fins("sail under tail arm", root=.0, sides=.0, rays=False)
    for on in ("sail", "under", "tail"):
        f.paint("ink", lambda s: (s.ray < .035) & (s.r < .92), on=on)
        f.paint("brass", lambda s: np.hypot(s.ray / .20, (s.r - .22) / .060) < 1, on=on)
    f.paint("brass", lambda s: (s.er > 1.04) & (s.er < 1.28), on="eye")
    f.gloss([(.255, .112), (.360, .120)], .008, pieces=((0, .7), (.8, 1)))
    f.gloss([(.405, .110), (.510, .094)], .007, pieces=((0, 1),))
    f.face(mouth=[(-.01, -.046), (.022, -.052), (.050, -.050), (.072, -.032)], thick=.0040, gill_thick=.0032, gill=(.04, .96), ring=(.97, 1.06))
    return f


@kind
def craterfish():
    """Kraaterikala: it looks like a stone until it blinks."""
    f = Fish("craterfish", paints(("c4826a", "935a48"), ("a86a56", "7c4a3d"), ("e2ac8c", "b57f64"), ("94584a", "6b3d34"), ("pit", "7e4a40", "5a332d"), ("lip", "eab997", "bf8a6c"), ("blush", *BLUSH), iris=("ffc85c", "cf9638")), middle=.42, beat=(.010, .40, .12, 1.7), size=256)
    f.body(top=[(0, .018), (.03, .086), (.08, .134), (.16, .196), (.24, .210), (.33, .238), (.43, .226), (.52, .184), (.60, .150), (.69, .086), (.78, .056)],
           low=[(0, -.066), (.03, -.122), (.09, -.170), (.18, -.196), (.27, -.224), (.37, -.214), (.47, -.196), (.57, -.146), (.67, -.082), (.78, -.052)],
           wide=[(0, .060), (.03, .112), (.09, .160), (.18, .200), (.30, .216), (.42, .200), (.54, .150), (.66, .078), (.78, .014)],
           stem=.78, blunt=.046, gill=None, tip=-.024, sides=9, rings=20,
           bumps=[(.250, .150, .050, .050, .022), (.420, .060, .060, .055, .020), (.330, -.120, .055, .050, .022), (.560, -.040, .050, .050, .016)])
    f.dorsal("sail", .330, .530, .085, back=.75, lean=.030, trail=.040, hollow=-.06, rays=5, dip=.16, thick=.026, edge=1.0)
    f.dorsal("under", .500, .620, .070, back=.75, lean=.030, trail=.040, hollow=-.06, below=True, rays=4, dip=.16, thick=.022)
    f.tail_fin(.128, fork=.06, blunt=.10, rays=5, dip=.12, thick=.022)
    f.limb("arm", (.300, -.060), (.318, -.116), .120, 0, 66, out=.7, side=.88, rays=5, dip=.12, thick=.018, flap=.06)
    f.eye(.108, .050, .050, ahead=.40, tile=40)
    f.zones(back=[(0, .110), (.12, .130), (.35, .150), (.60, .090), (.78, .024)], belly=[(0, -.100), (.14, -.130), (.38, -.140), (.60, -.090), (.78, -.026)], soft=.022, lumps=11)
    for i, (z, y, r) in enumerate(((.290, .062, .044), (.430, -.020, .050), (.395, .128, .030), (.555, .052, .030), (.300, -.082, .026), (.555, -.066, .024), (.228, .140, .018), (.655, .004, .020), (.228, -.010, .015), (.500, .110, .013), (.375, -.150, .022))):
        wob = lambda s: 1 + .13 * noise(s.p, 26, i)
        f.paint("lip", lambda s: np.hypot(s.z - z, s.y - y) < (r + .0105) * wob(s))
        f.paint("pit", lambda s: np.hypot(s.z - z, s.y - y) < r * wob(s))
        f.paint("fin", lambda s: np.hypot(s.z - z - r * .16, s.y - y + r * .22) < r * .72 * wob(s))
    f.fins("sail under tail arm", root=.0, sides=.0, rays=False)
    f.paint("tone", lambda s: noise(s.p, 40, 3) > .52, on="sail under tail arm")
    f.blush(.160, -.036, .034)
    f.face(mouth=[(-.01, -.056), (.024, -.066), (.050, -.065), (.074, -.044)], thick=.0050, lid=.36, lid_paint="back")
    return f


@kind
def ufofish():
    """Ufokala: a saucer with a window. It turns up where nobody looked."""
    f = Fish("ufofish", paints(("c9d2dc", "93a0b0"), ("9fb0c4", "71829a"), ("eef0ea", "c8ccc6"), ("f58c5a", "c5633a"), ("glass", "c8f4ee", "96cfca"), ("lamp", "ffe67a", "e6c650", "glow"), ("pink", "ff9ec8", "de76a2", "glow"), ("blush", *BLUSH), iris=("8fe89c", "5cb46c")), flat=True, middle=.40, beat=(.0, .55, .10, 1.4))
    f.body(top=[(0, .010), (.03, .026), (.12, .048), (.26, .074), (.40, .082), (.54, .070), (.66, .046), (.74, .032), (.80, .024)],
           low=[(0, -.010), (.03, -.026), (.12, -.050), (.26, -.082), (.40, -.092), (.54, -.080), (.66, -.050), (.74, -.032), (.80, -.022)],
           wide=[(0, .040), (.03, .118), (.09, .210), (.18, .288), (.30, .338), (.40, .346), (.50, .326), (.60, .264), (.68, .170), (.74, .086), (.80, .040)],
           stem=.80, blunt=.016, gill=None, tip=0, mid=[(0, 0), (1, 0)], square=1.25, sides=11, rings=24)
    # The window, and the one who looks out of it.
    f.hose("dome", [(0, .300, .372), (0, .292, .370), (0, .250, .364), (0, .180, .358), (0, .100, .356), (0, .050, .356)], [.0, .070, .142, .184, .198, .200], steps=11, sides=16, tile=(70, 80), up=(0, 0, -1), tipped=False, swing=lambda l, p: (np.zeros(p.shape), np.zeros(len(p))))
    f.hose("collar", [(0, .056, .356), (0, .078, .356), (0, .094, .356)], [.226, .222, .204], "back", steps=4, sides=16, tipped=False, swing=lambda l, p: (np.zeros(p.shape), np.zeros(len(p))))
    f.hose("aerial", [(0, .292, .372), (0, .345, .378), (0, .390, .396)], [.0075, .0062, .0050], "back", sides=6, steps=5, swing=lambda l, p: (np.array([.03, 0, 0]) * np.clip(l, 0, 1)[:, None], np.zeros(len(p))))
    f.ball((0, .404, .400), .021, "pink", sides=8, rows=6, way=lambda p: (np.tile([.03, 0, 0.0], (len(p), 1)), np.zeros(len(p))))
    for i, a in enumerate(np.linspace(.34, 2.75, 6)):
        x, z = np.sin(a) * .335, .385 - np.cos(a) * .345
        f.ball((x, .006, z), (.024, .020, .024), "lamp" if i % 2 == 0 else "pink", sides=8, rows=5, both=True)
    f.fan("tail", lambda q: np.stack([0 * q, .022 - .044 * q, .790 + 0 * q], -1), [(0, .150, .960), (0, .110, 1.0), (0, 0, .955), (0, -.110, 1.0), (0, -.150, .960)], rays=7, rows=3, flap=(.05, 0, 0), thick=.012)
    f.fan("arm", lambda q: np.stack([.325 - .015 * q, .0 * q, .350 + .080 * q], -1), [(.440, .040, .440), (.460, .030, .500), (.430, .014, .545), (.370, .006, .540)], rays=6, rows=3, both=True, flap=(0, .07, 0), slow=True, thick=.012)
    f.eye(0, 0, .056, at=np.array([.082, .172, .196]), out=np.array([.42, .10, -1.0]), ahead=0, sink=.16, tile=42)
    f.fins("tail arm", root=0, sides=0)
    f.paint("glass", True, on="dome")
    f.paint("light", lambda s: ((s.l - .46) / .16) ** 2 + ((s.a - 1.72) / .13) ** 2 < 1, on="dome")
    f.paint("light", lambda s: ((s.l - .74) / .06) ** 2 + ((s.a - 1.80) / .07) ** 2 < 1, on="dome")
    f.paint("back", lambda s: (s.a < PI / 2) & (np.hypot(s.x, s.z - .385) > .285) & (np.hypot(s.x, s.z - .385) < .308) & (s.z < .75))
    f.paint("belly", lambda s: (s.a > PI / 2) & (np.mod(np.hypot(s.x, s.z - .385), .086) < .030))
    f.paint("tone", lambda s: (s.a < PI / 2) & (np.abs(np.mod(np.arctan2(s.x, s.z - .385) / PI * 8, 1) - .5) < .035) & (np.hypot(s.x, s.z - .385) < .285))
    # The smile is on the glass, below its eyes.
    front = lambda s: s.z < .356
    f.stroke("ink", [(-.01, .096), (.022, .097), (.042, .106), (.052, .120)], .0052, .0024, on="dome", axis=("x", "y"), only=front)
    f.paint("blush", lambda s: front(s) & (np.hypot((s.x - .122) / .026, (s.y - .108) / .018) < 1), on="dome")
    f.face(gill=None)
    f.marks["mouth"] = [0, .0, 0]
    f.girth = [.18, .50]
    return f


@kind
def tri_eye():
    """Kolmisilma: one eye looks ahead, one looks back and one looks for sweets."""
    f = Fish("tri_eye", paints(("a8dc72", "75a84c"), ("7cb85a", "548a3e"), ("eef7b8", "c4d08a"), ("b48ae6", "8462b4"), ("spot", "8a6acb", "644a9c"), ("blush", *BLUSH), iris=("ff9a5a", "cc6c36")), middle=.42, beat=(.014, .36, .15, 1.4))
    f.body(top=[(0, .010), (.03, .068), (.09, .124), (.20, .170), (.34, .172), (.48, .122), (.62, .070), (.80, .036)],
           low=[(0, -.066), (.03, -.114), (.10, -.158), (.22, -.186), (.36, -.180), (.50, -.126), (.64, -.070), (.80, -.034)],
           wide=[(0, .070), (.03, .114), (.09, .154), (.20, .182), (.34, .168), (.48, .110), (.64, .050), (.80, .010)],
           stem=.80, blunt=.048, gill=None, tip=-.030, rings=24)
    f.back_fin("sail", .420, .790, [(.440, .180), (.520, .176), (.620, .150), (.720, .130), (.830, .090)], rays=9, dip=.14, ripple=.03)
    f.dorsal("under", .500, .780, .070, back=.70, lean=.040, trail=.040, hollow=-.10, below=True, rays=8, dip=.14, ripple=.03)
    f.tail_fin(.130, fork=-.24, blunt=.16, rays=9, dip=.10, ripple=.04)
    f.limb("arm", (.285, -.064), (.302, -.116), .130, -6, 66, out=.8, side=.88, rays=6, dip=.16, flap=.09)
    sway = lambda w: (lambda l, p: (np.array([w, 0, .02]) * np.clip(l, 0, 1)[:, None] ** 1.4, np.clip(l, 0, 1) * 1.2 + w * 8))
    hold = lambda w: (np.array([w, 0, .02]), 1.2 + w * 8)
    ends = ((np.array([.106, .268, .078]), np.array([.40, .10, -1.0]), [(.052, .110, .130), (.076, .185, .120), (.102, .250, .092)], True, .035),
            (np.array([0, .345, .150]), np.array([0, .12, -1.0]), [(0, .150, .150), (0, .250, .162), (0, .330, .160)], False, .045))
    for i, (at, out, path, both, w) in enumerate(ends):
        f.hose("stalk", path, [.030, .021, .020], "side", sides=8, steps=6, both=both, swing=sway(w), tipped=False)
        out = unit(out)
        f.ball(at + out * -.012, .050, "side", sides=10, rows=7, both=both, way=lambda p, w=w: (np.tile(hold(w)[0], (len(p), 1)), np.full(len(p), hold(w)[1])))
        name = "eye" if i == 0 else "eye2"
        n = len(f.meshes)
        f.eye(0, 0, .043, at=at + out * .026, out=out, ahead=0, both=both, name=name, sink=.10, tile=36)
        # The eyes go where their stalks go.
        for k, mesh in enumerate(f.meshes[n:]):
            way = hold(w)[0] * ([1, 1, 1] if k == 0 else [-1, 1, 1])
            mesh[6], mesh[7] = np.tile(way, (len(mesh[0]), 1)), np.full(len(mesh[0]), hold(w)[1])
    f.zones(back=[(0, .090), (.12, .110), (.35, .104), (.60, .044), (.80, .012)], belly=[(0, -.070), (.14, -.104), (.38, -.104), (.60, -.044), (.80, -.014)], soft=.018)
    f.spots("spot", 17, (.010, .022), lambda z, y: .20 < z < .76 and -.060 < y < f.top(z) * .86, 12, apart=1.2, jitter=.25)
    f.fins("sail under tail arm")
    f.blush(.128, .004, .034)
    f.gloss([(.19, .116), (.32, .122), (.46, .084)], .009, pieces=((0, .55), (.66, 1)))
    f.face(mouth=[(-.01, -.050), (.024, -.062), (.056, -.060), (.092, -.028)], thick=.0056, gill=None)
    f.face(on="eye2", gill=None)
    return f
