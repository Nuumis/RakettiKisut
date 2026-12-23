"""The five wonders of the treasure hunt (scripts/treasure/wonders.gd): what the captain gives when a whole family of eight
treasures is found. They are large, for a child to ride, ring, sit on and open, and stand on the meadow behind his ship."""
import math

from clay import Model

GOLD = ("f2c94c", "bd8a2a")
SHINE = ("fff0b0", "e0b050")
RED = ("da2c38", "a31f33")
ROSE = ("ee8a8a", "c9606a")
WHITE = ("fffbe2", "d9cda6")
CREAM = ("f4e7c4", "d6bd8c")
WOOD = ("b98256", "80543a")
WOOD2 = ("a06b46", "6c432f")
DARK = ("5a3a2c", "43291f")
EYE = ("2b1a14", "1a0f0b")
SPARK = ("ffffff", "ffffff")
LEAF = ("6fa765", "487d50")
TURF = ("3d8b68", "226f54")
DENIM = ("6f93b0", "4a6c88")
TEAL = ("5fa9b0", "35727f")
STONE = ("c9c2ae", "98907c")
STONE2 = ("b7b09d", "877f6d")
LILAC = ("a893d4", "7560a4")
BRASS = ("d9a441", "9c6c28")
ROPE = ("dcc391", "ad8d5b")
GREY = ("cfc7b4", "a39a87")


def pt(a, r, y=0.0):
    return (math.cos(a) * r, y, math.sin(a) * r)


def kopo():
    """The rocking horse, 1.25 m high, on two runners. Marks: seat, grip (its right side), foot."""
    m = Model("wonder_kopo", cell=.0135, tris=4600, paints={"coat": WHITE, "spot": GREY, "red": RED, "mane": ("c07a45", "874b2c"), "gold": GOLD, "eye": EYE, "pink": ROSE, "blue": TEAL})
    m.both(lambda s: m.rope([(.17 * s, .285, -.72), (.185 * s, .130, -.52), (.19 * s, .045, -.22), (.19 * s, .032, .05), (.19 * s, .060, .30), (.185 * s, .150, .56), (.17 * s, .300, .74)],
                            [.030, .038, .040, .040, .040, .038, .030], "red", melt=.004, flat=((1, 0, 0), .62)))
    m.both(lambda s: (m.ball((.168 * s, .300, -.735), .046, "gold", melt=.006), m.ball((.168 * s, .315, .755), .046, "gold", melt=.006)))
    for z, y in ((-.30, .085), (.33, .100)):
        m.roll((-.19, y, z), (.19, y, z), .030, .030, "mane", melt=.006)
    # Legs in a gallop: the fore legs reach ahead, the hind legs push.
    m.both(lambda s: m.rope([(.095 * s, .600, -.215), (.135 * s, .430, -.330), (.165 * s, .285, -.315), (.180 * s, .115, -.355)], [.100, .066, .047, .050], "coat", melt=.045))
    m.both(lambda s: m.rope([(.100 * s, .600, .215), (.145 * s, .440, .330), (.165 * s, .300, .275), (.180 * s, .125, .345)], [.125, .078, .048, .052], "coat", melt=.045))
    m.both(lambda s: (m.ball((.180 * s, .090, -.360), (.075, .062, .085), "eye", how="paint"), m.ball((.180 * s, .100, .350), (.075, .062, .085), "eye", how="paint")))
    # The body, round in the belly, and the arched neck.
    m.rope([(0, .640, -.230), (0, .605, .000), (0, .650, .235)], [.180, .178, .195], "coat", melt=.05)
    m.rope([(0, .690, -.250), (0, .860, -.360), (0, 1.010, -.405)], [.150, .112, .100], "coat", melt=.07)
    m.rope([(0, 1.035, -.400), (0, .985, -.540), (0, .905, -.655)], [.112, .086, .070], "coat", melt=.035)
    m.ball((0, .888, -.685), (.070, .058, .050), "pink", melt=.03)
    m.both(lambda s: m.bead((.028 * s, .902, -.733), (.010, .013, .007), "eye"))
    m.both(lambda s: m.roll((.052 * s, 1.105, -.375), (.075 * s, 1.225, -.375), .040, .012, "coat", melt=.02))
    m.both(lambda s: m.ball((.066 * s, 1.170, -.398), (.016, .042, .016), "pink", how="paint"))
    # A mane in thick curls, a forelock and a tail that flies.
    for k in range(6):
        t = k / 5
        y, z = 1.115 - .40 * t, -.325 + .165 * t
        side = 1 if k % 2 else -1
        m.rope([(0, y, z), (.060 * side, y + .015, z + .045), (.118 * side, y - .055, z + .035), (.120 * side, y - .115, z - .010)], [.052, .050, .036, .010], "mane", melt=.018)
    m.rope([(0, 1.130, -.370), (0, .930, -.285), (0, .760, -.175)], [.050, .060, .042], "mane", melt=.02)
    m.rope([(0, 1.130, -.375), (.018, 1.150, -.455), (.030, 1.075, -.515)], [.045, .040, .010], "mane", melt=.012)
    m.rope([(0, .735, .380), (0, .800, .490), (.02, .720, .600), (.03, .540, .620), (-.02, .430, .700)], [.050, .072, .088, .066, .012], "mane", melt=.02)
    m.rope([(0, .740, .470), (-.05, .640, .560), (-.06, .500, .570)], [.05, .055, .012], "mane", melt=.012)
    # A blanket with a scalloped hem, the saddle, its girth.
    m.shape(lambda p: _shell(p, (0, .625, .02), (.205, .215, .175), .016), (-.23, .42, -.18), (.23, .86, .22), "blue", melt=.004)
    m.both(lambda s: [m.ball((.205 * s, .520, -.105 + k * .062), (.022, .045, .034), "gold", melt=.006) for k in range(5)])
    m.rope([(0, .860, -.125), (0, .812, -.010), (0, .822, .100), (0, .885, .180)], [.055, .085, .095, .060], "red", melt=.02, flat=((0, 1, 0), .45))
    m.both(lambda s: m.ball((.130 * s, .770, .025), (.055, .085, .100), "red", melt=.02))
    m.ball((0, .905, -.140), (.045, .050, .035), "gold", melt=.012)
    # The bridle, with a rosette, and a handle through the head to hold on to.
    m.ring((0, .945, -.600), .088, .013, "red", melt=.003, turn=(-58, 0, 0))
    m.both(lambda s: m.tube([(.085 * s, .960, -.590), (.105 * s, 1.010, -.480), (.100 * s, 1.075, -.400)], .013, "red"))
    m.both(lambda s: m.bead((.106 * s, 1.030, -.435), (.012, .034, .034), "gold"))
    m.roll((-.200, .965, -.345), (.200, .965, -.345), .020, .020, "mane", melt=.006)
    m.both(lambda s: m.ball((.205 * s, .965, -.345), .032, "red", melt=.006))
    # A collar with a bell, dapples, a friendly eye with lashes.
    m.ring((0, .800, -.330), .135, .020, "red", melt=.006, turn=(-32, 0, 0))
    m.ball((0, .715, -.455), .040, "gold", melt=.006)
    m.bead((0, .700, -.492), (.008, .018, .008), "eye")
    m.both(lambda s: [m.ball((x * s, y, z), r, "spot", how="paint") for x, y, z, r in ((.17, .72, .27, .034), (.19, .64, .33, .030), (.16, .60, .24, .028), (.17, .52, .32, .026), (.18, .69, .20, .022), (.12, .78, -.27, .026), (.13, .70, -.22, .030))])
    m.both(lambda s: (m.bead((.092 * s, 1.030, -.478), (.017, .042, .036), "eye"), m.bead((.106 * s, 1.046, -.492), .012, "coat", sides=7),
                      m.tube([(.094 * s, 1.056, -.470), (.112 * s, 1.074, -.462)], .004, "eye", sides=4), m.tube([(.094 * s, 1.058, -.486), (.114 * s, 1.078, -.490)], .004, "eye", sides=4)))
    m.both(lambda s: m.roll((.158 * s, .330, -.030), (.275 * s, .330, -.030), .018, .018, "mane", melt=.004))
    m.both(lambda s: m.tube([(.150 * s, .500, -.020), (.165 * s, .400, -.028), (.180 * s, .335, -.030)], .010, "red"))
    m.mark("seat", (0, .848, .045))
    m.mark("grip", (.165, .985, -.345))
    m.mark("foot", (.225, .352, -.030))
    return m


def _shell(p, at, size, thick):
    """A blanket over an egg: its skin, open below."""
    import numpy as np
    q = p - np.asarray(at)
    r = np.asarray(size)
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.linalg.norm(q / (r * r), axis=1)
    egg = k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)
    ends = np.abs(q[:, 2]) - .150
    below = -.105 - q[:, 1]
    return np.maximum(np.maximum(np.abs(egg) - thick, ends), below)


def bell_frame():
    """Two ribs of a boat lean together over a beam; a ship's bell hangs from it (mark "hang"). 1.9 m high, 1.7 wide."""
    m = Model("wonder_bell_frame", cell=.016, tris=3000, paints={"wood": WOOD, "wood2": WOOD2, "rope": ROPE, "red": RED, "white": WHITE, "teal": TEAL, "stone": STONE, "eye": EYE})
    m.both(lambda s: m.rope([(.72 * s, -.12, 0), (.76 * s, .45, 0), (.70 * s, 1.05, 0), (.50 * s, 1.55, 0), (.30 * s, 1.80, 0)], [.085, .080, .072, .064, .055], "wood", melt=.01, flat=((0, 0, 1), .72)))
    m.rope([(-.62, 1.52, 0), (0, 1.60, 0), (.62, 1.52, 0)], [.060, .068, .060], "wood2", melt=.012)
    m.both(lambda s: m.ball((.655 * s, 1.515, 0), (.030, .072, .072), "wood2", melt=.01))
    # Feet between stones, rope round the joints.
    m.both(lambda s: [m.ball((.74 * s + x, y, z), r, "stone", melt=.012, turn=(0, t, 0)) for x, y, z, r, t in ((-.13 * s, .035, -.09, (.13, .08, .10), 20), (.12 * s, .045, .06, (.11, .09, .12), 50), (.02 * s, .03, .16, (.12, .065, .09), 10), (.10 * s, .025, -.13, (.09, .055, .08), 80))])
    m.both(lambda s: [m.ring(((.745 - .018 * k) * s, .84 + .038 * k, 0), .080, .021, "rope", melt=.004, turn=(0, 0, 7 * s)) for k in range(4)])
    m.both(lambda s: [m.ring((.47 * s + .020 * k * s, 1.553 - .004 * k, 0), .064, .018, "rope", melt=.004, turn=(0, 0, 90)) for k in range(3)])
    # On the top a carved fish, her tail up.
    m.rope([(-.24, 1.80, 0), (-.08, 1.86, 0), (.10, 1.85, 0), (.26, 1.92, 0)], [.045, .085, .070, .024], "teal", melt=.012, flat=((0, 0, 1), .62))
    m.both(lambda s: m.rope([(.24, 1.92, 0), (.34, 1.95 + .075 * s, 0), (.40, 1.95 + .12 * s, 0)], [.028, .034, .008], "teal", melt=.012, flat=((0, 0, 1), .62)))
    m.rope([(-.06, 1.92, 0), (.02, 2.01, 0), (.12, 1.98, 0)], [.034, .034, .010], "red", melt=.012, flat=((0, 0, 1), .75))
    m.both(lambda s: m.bead((-.155, 1.862, .052 * s), (.018, .018, .008), "white"))
    m.both(lambda s: m.bead((-.158, 1.862, .058 * s), (.009, .010, .006), "eye"))
    m.both(lambda s: m.rope([(.28 * s, 1.80, 0), (.16 * s, 1.79, 0), (0, 1.79, 0)], [.040, .036, .040], "wood2", melt=.02))
    # A starfish and a shell have grown on it.
    for k in range(5):
        a = k * math.tau / 5 + .3
        m.roll((.752, .54, -.070), (.752 + math.cos(a) * .07, .54 + math.sin(a) * .07, -.066), .024, .008, "red", melt=.012)
    m.ball((-.755, .36, -.072), (.045, .036, .020), "rope", melt=.006)
    m.both(lambda s: m.fin([(.70 * s, .0, -.12), (.66 * s, .24, -.15), (.60 * s, .36, -.20), (.68 * s, .16, -.13)], "teal", thick=.008))
    m.mark("hang", (0, 1.535, 0))
    return m


def bell():
    """The ship's bell; it hangs from (0, 0, 0) downward. 0.46 high."""
    m = Model("wonder_bell", cell=.0105, tris=2000, paints={"gold": GOLD, "bright": SHINE, "brass": BRASS, "rope": ROPE, "red": RED, "eye": EYE, "dark": DARK})
    m.ring((0, -.045, 0), .034, .015, "brass", melt=.004, turn=(90, 0, 0))
    m.rope([(0, -.10, 0), (0, -.14, 0)], [.045, .110], "gold", melt=.02)
    m.rope([(0, -.15, 0), (0, -.30, 0), (0, -.40, 0)], [.120, .142, .185], "gold", melt=.03)
    m.drum((0, -.455, 0), (0, -.415, 0), .222, .205, "bright", melt=.010, soft=.016)
    m.drum((0, -.70, 0), (0, -.455, 0), .4, .4, how="cut")
    m.rope([(0, -.50, 0), (0, -.36, 0), (0, -.24, 0)], [.192, .135, .095], how="cut", melt=.004)
    m.ring((0, -.19, 0), .133, .010, "bright", melt=.004)
    m.ring((0, -.345, 0), .160, .010, "bright", melt=.004)
    # Ears on its shoulders, and a paw on its side.
    m.both(lambda s: m.roll((.070 * s, -.120, 0), (.115 * s, -.035, 0), .050, .010, "gold", melt=.02, flat=((0, 0, 1), .6)))
    m.both(lambda s: m.ball((0, -.275, .148 * s), (.034, .028, .010), "red", melt=.004))
    for k, (x, y) in enumerate(((-.040, .035), (-.014, .052), (.014, .052), (.040, .035))):
        m.both(lambda s, x=x, y=y: m.ball((x, -.275 + y, .143 * s), (.011, .014, .010), "red", melt=.003))
    return m


def clapper():
    m = Model("wonder_clapper", cell=.009, tris=500, paints={"dark": DARK, "rope": ROPE, "red": RED})
    m.rope([(0, -.20, 0), (0, -.42, 0)], [.012, .014], "dark", melt=.004)
    m.ball((0, -.44, 0), .042, "dark", melt=.01)
    m.rope([(0, -.47, 0), (.005, -.58, 0), (0, -.70, 0)], [.014, .013, .014], "rope", melt=.004)
    m.ball((0, -.71, 0), .028, "red", melt=.004)
    m.rope([(0, -.72, 0), (0, -.79, 0)], [.020, .030], "rope", melt=.004)
    return m


def throne():
    """The throne of the cat king: 1.75 high, the seat 0.36 up (mark "seat"), with ears, lion's feet and a cushion."""
    m = Model("wonder_throne", cell=.0155, tris=4600, paints={"gold": GOLD, "bright": SHINE, "velvet": RED, "velvet2": ("c22437", "8d1a2e"), "wood": ("8a4a3a", "5e2f28"), "gem": TEAL, "eye": EYE, "stone": STONE})
    # Two round steps.
    m.drum((0, -.10, 0), (0, .070, 0), .74, .72, "stone", soft=.030)
    m.drum((0, .05, .02), (0, .140, .02), .56, .54, "stone", melt=.004, soft=.026)
    m.ball((0, .145, -.36), (.20, .012, .16), "velvet", melt=.008)
    # Paws for feet.
    for z in (-.24, .30):
        m.both(lambda s, z=z: (m.rope([(.275 * s, .40, z), (.300 * s, .27, z * 1.03), (.300 * s, .185, z * 1.08)], [.062, .046, .055], "gold", melt=.02),
                               m.ball((.300 * s, .170, z * 1.08 - .025), (.068, .042, .080), "gold", melt=.02),
                               [m.ball(((.300 + x) * s, .160, z * 1.08 - .095), (.022, .024, .026), "bright", melt=.008) for x in (-.040, 0, .040)]))
    m.slab((0, .405, .03), (.66, .12, .62), "wood", melt=.012, soft=.045)
    m.slab((0, .365, -.275), (.60, .055, .030), "gold", melt=.006, soft=.012)
    # The cushion, with the hollow of the king in it.
    m.slab((0, .500, -.01), (.56, .13, .52), "velvet", melt=.008, soft=.060)
    m.ball((0, .620, -.02), (.21, .085, .19), how="cut", melt=.05)
    m.both(lambda s: (m.ball((.270 * s, .505, -.255), .030, "gold", melt=.006), m.rope([(.270 * s, .49, -.265), (.275 * s, .42, -.285)], [.014, .030], "gold", melt=.004)))
    # The back: a tall padded egg in a golden frame with two ears, a cat's face carved at the top.
    m.rope([(-.275, .42, .30), (-.330, .85, .335), (-.300, 1.25, .365), (-.150, 1.47, .375), (0, 1.50, .378), (.150, 1.47, .375), (.300, 1.25, .365), (.330, .85, .335), (.275, .42, .30)], [.052, .056, .056, .056, .056, .056, .056, .056, .052], "gold", melt=.012)
    m.ball((0, .96, .345), (.300, .50, .060), "wood", melt=.012, turn=(4, 0, 0))
    m.ball((0, .95, .310), (.250, .43, .070), "velvet", melt=.010, turn=(4, 0, 0))
    for x, y in ((0, 1.18), (-.12, 1.06), (.12, 1.06), (0, .94), (-.12, .82), (.12, .82)):
        m.ball((x, y, .238), .030, "velvet2", how="paint")
        m.bead((x, y, .243 + abs(x) * .06), (.016, .016, .010), "gold")
    m.both(lambda s: m.rope([(.120 * s, 1.47, .372), (.235 * s, 1.55, .376), (.290 * s, 1.74, .378)], [.095, .080, .014], "gold", melt=.03, flat=((0, 0, 1), .45)))
    m.both(lambda s: m.ball((.222 * s, 1.575, .335), (.034, .060, .012), "velvet", melt=.006, turn=(0, 0, -20 * s)))
    m.ball((0, 1.490, .350), (.120, .095, .062), "gold", melt=.02)
    m.both(lambda s: (m.bead((.045 * s, 1.505, .290), (.013, .017, .010), "eye"), m.ball((.030 * s, 1.462, .296), (.034, .024, .020), "bright", melt=.01),
                      m.tube([(.055 * s, 1.462, .283), (.150 * s, 1.480, .285)], .0045, "eye", sides=4), m.tube([(.055 * s, 1.452, .283), (.145 * s, 1.440, .285)], .0045, "eye", sides=4)))
    m.bead((0, 1.480, .272), (.016, .012, .010), "velvet")
    m.ball((0, 1.625, .352), (.030, .042, .024), "gem", melt=.006)
    # Arms that end in curled paws.
    m.both(lambda s: m.rope([(.315 * s, .86, .30), (.345 * s, .800, .10), (.345 * s, .775, -.14), (.345 * s, .745, -.255)], [.045, .048, .050, .060], "gold", melt=.02))
    m.both(lambda s: m.slab((.345 * s, .822, .000), (.075, .040, .24), "velvet", melt=.010, soft=.018))
    m.both(lambda s: [m.ball(((.345 + x) * s, .735, -.312), (.020, .026, .022), "bright", melt=.008) for x in (-.036, 0, .036)])
    m.both(lambda s: m.rope([(.345 * s, .74, -.22), (.320 * s, .58, -.235), (.315 * s, .43, -.225)], [.042, .034, .044], "gold", melt=.02))
    m.both(lambda s: m.bead((.394 * s, .770, -.14), (.012, .028, .028), "gem"))
    m.mark("seat", (0, .545, -.02))
    return m


def lantern_post():
    """A crooked old branch, 2.1 high, from which the fairy lantern hangs (mark "hang"); mushrooms and a snail at its foot."""
    m = Model("wonder_lantern_post", cell=.015, tris=3600, paints={"bark": ("8c6246", "5b3b2e"), "moss": LEAF, "cap": RED, "white": WHITE, "stalk": CREAM, "shell": ("e2a25a", "b06a35"), "eye": EYE})
    m.rope([(0, -.10, .10), (-.03, .40, .12), (.05, .95, .16), (-.03, 1.45, .17), (.03, 1.85, .06), (.04, 2.03, -.18), (.0, 1.98, -.42), (-.05, 1.86, -.50), (-.03, 1.80, -.44)], [.135, .100, .086, .078, .066, .054, .042, .032, .020], "bark", melt=.02)
    for a, r in ((.3, .30), (1.5, .24), (2.6, .30), (3.9, .26), (5.1, .32)):
        x, _, z = pt(a, r)
        m.rope([(0, .22, .11), (x * .55, .075, .10 + z * .55), (x, -.03, .10 + z)], [.080, .058, .026], "bark", melt=.05)
    m.rope([(.04, 1.02, .16), (.20, 1.22, .20), (.24, 1.42, .16), (.34, 1.52, .14)], [.045, .036, .026, .012], "bark", melt=.03)
    m.rope([(-.02, 1.40, .17), (-.18, 1.56, .22), (-.20, 1.74, .20)], [.036, .026, .012], "bark", melt=.03)
    m.ball((.028, .66, .062), (.052, .068, .040), "bark", melt=.02)
    m.ball((.028, .66, .022), (.026, .038, .030), how="cut", melt=.01)
    # Moss on its back and leaves on its twigs.
    m.ball((0, 2.045, -.10), (.075, .040, .16), "moss", melt=.03, turn=(8, 0, 0))
    m.ball((-.05, .16, .30), (.13, .10, .10), "moss", melt=.05)
    for x, y, z, t in ((.34, 1.54, .14, .2), (.27, 1.48, .16, 1.9), (.22, 1.36, .16, 3.4), (-.20, 1.76, .20, 1.2), (-.19, 1.62, .21, 2.8), (.05, 1.92, .0, .4), (-.03, 2.08, -.24, 2.6), (.10, 1.99, -.22, 5.9)):
        c, s = math.cos(t), math.sin(t)
        m.fin([(x, y, z), (x + c * .07 - s * .035, y + .045, z + s * .07 + c * .035), (x + c * .15, y + .03, z + s * .15), (x + c * .07 + s * .035, y + .02, z + s * .07 - c * .035)], "moss", thick=.007)
    for x, z, h, r in ((.30, -.10, .17, .085), (.40, .06, .11, .060), (.20, -.20, .09, .048)):
        m.rope([(x, -.02, z), (x + .01, h * .6, z), (x, h, z)], [.026, .020, .024], "stalk", melt=.004)
        m.shape(lambda p, x=x, z=z, h=h, r=r: _cap(p, (x, h, z), r), (x - r - .02, h - .03, z - r - .02), (x + r + .02, h + r + .02, z + r + .02), "cap", melt=.004)
        for k in range(5):
            a = k * 1.257 + x * 9
            m.ball((x + math.cos(a) * r * .62, h + r * .56, z + math.sin(a) * r * .62), r * .17, "white", how="paint")
        m.ball((x, h + r * .82, z), r * .2, "white", how="paint")
    # The snail climbs up toward the light.
    m.rope([(-.105, .52, .02), (-.108, .62, .025), (-.095, .70, .03)], [.012, .024, .020], "stalk", melt=.006)
    m.ball((-.150, .600, .025), (.034, .058, .058), "shell", melt=.004)
    m.ball((-.178, .600, .025), (.016, .026, .026), "white", how="paint")
    m.both(lambda s: m.tube([(-.095, .715, .03 + .010 * s), (-.100, .765, .03 + .030 * s)], .005, "stalk", sides=5))
    m.both(lambda s: m.bead((-.100, .770, .03 + .031 * s), .009, "eye", sides=6))
    m.mark("hang", (-.03, 1.79, -.44))
    return m


def _cap(p, at, r):
    import numpy as np
    q = p - np.asarray(at)
    k = np.linalg.norm(q * np.asarray((1.0, 1.15, 1.0)), axis=1) - r
    return np.maximum(k, -.012 - q[:, 1])


def lantern():
    """The fairy lantern under a flower for a roof; it hangs from (0, 0, 0) downward, 0.62 high. Its glass and light are made in the game."""
    m = Model("wonder_lantern", cell=.0105, tris=3000, paints={"brass": BRASS, "bright": GOLD, "petal": ("cfa8ec", "9678c4"), "petal2": ("b48ade", "7d5fb0"), "leaf": TURF, "leaf2": LEAF, "wood": DARK, "pink": ROSE})
    m.ring((0, -.030, 0), .026, .009, "bright", melt=.003, turn=(90, 0, 0))
    m.rope([(0, -.050, 0), (0, -.110, 0)], [.018, .040], "leaf", melt=.01)
    for k in range(8):
        a = k * math.tau / 8
        x, _, z = pt(a, 1)
        m.rope([(0, -.110, 0), (x * .090, -.145, z * .090), (x * .165, -.225, z * .165), (x * .205, -.250, z * .205)], [.045, .056, .046, .010], "petal" if k % 2 else "petal2", melt=.008)
    m.both(lambda s: m.rope([(0, -.080, 0), (.070 * s, -.050, .02 * s), (.130 * s, -.090, .03 * s)], [.020, .022, .005], "leaf2", melt=.01, flat=((0, 1, 0), .5)))
    for k in range(4):
        x, _, z = pt(k * math.tau / 4 + .785, 1)
        m.rope([(x * .100, -.215, z * .100), (x * .150, -.360, z * .150), (x * .115, -.500, z * .115)], .0135, "brass", melt=.006)
    m.ring((0, -.360, 0), .150, .009, "brass", melt=.004)
    m.drum((0, -.530, 0), (0, -.495, 0), .125, .135, "brass", melt=.006, soft=.012)
    m.drum((0, -.560, 0), (0, -.530, 0), .080, .110, "bright", melt=.006, soft=.010)
    m.rope([(0, -.56, 0), (0, -.61, 0)], [.028, .010], "bright", melt=.01)
    m.drum((0, -.495, 0), (0, -.440, 0), .034, .028, "wood", melt=.004, soft=.008)
    return m


def jar_foot():
    """Three moon stones that hold the jar of the falling star; the jar stands on them (mark "stand")."""
    m = Model("wonder_jar_foot", cell=.016, tris=2200, paints={"stone": LILAC, "stone2": ("9184c4", "5f5294"), "gold": GOLD, "bright": SHINE})
    m.drum((0, -.10, 0), (0, .075, 0), .60, .56, "stone2", soft=.035)
    m.drum((0, .05, 0), (0, .205, 0), .44, .40, "stone", melt=.010, soft=.040)
    for a, r, y, s in ((.4, .50, .080, .055), (1.7, .52, .078, .040), (2.9, .49, .082, .060), (4.3, .51, .078, .046), (5.4, .50, .080, .035)):
        x, _, z = pt(a, r)
        m.ball((x, y + s * .45, z), (s, s * .55, s), how="cut", melt=.014)
    m.ring((0, .205, 0), .335, .030, "gold", melt=.010)
    # Little stars all round it.
    for k in range(7):
        a = k * math.tau / 7 + .22
        x, _, z = pt(a, .425)
        for j in range(5):
            b = j * math.tau / 5 + math.pi / 2
            u, v = math.cos(b) * .042, math.sin(b) * .042
            m.roll((x, .128, z), (x - math.sin(a) * u, .128 + v, z + math.cos(a) * u), .017, .006, "bright", melt=.006)
    m.mark("stand", (0, .215, 0))
    return m


def jar_lid():
    """The lid of the jar, its rim at y = 0, with a moon for a knob."""
    m = Model("wonder_jar_lid", cell=.0100, tris=2200, paints={"gold": GOLD, "bright": SHINE, "cork": WOOD, "eye": EYE, "pink": ROSE})
    m.drum((0, -.060, 0), (0, .010, 0), .200, .205, "cork", soft=.010)
    m.drum((0, .0, 0), (0, .075, 0), .270, .235, "gold", melt=.006, soft=.026)
    m.ring((0, .018, 0), .268, .016, "bright", melt=.006)
    # The sleeping moon.
    m.shape(_moon, (-.17, .06, -.08), (.17, .40, .08), "bright", melt=.02)
    m.tube([(-.082, .238, -.052), (-.070, .226, -.056), (-.055, .234, -.053)], .0055, "eye", sides=4)
    m.ball((-.050, .195, -.045), (.018, .014, .010), "pink", how="paint")
    return m


def _moon(p):
    import numpy as np
    out = np.linalg.norm((p - np.asarray((0, .225, 0))) * np.asarray((1, 1, 1.9)), axis=1) - .150
    cut = np.linalg.norm((p - np.asarray((.085, .260, 0))) * np.asarray((1, 1, .4)), axis=1) - .118
    return np.maximum(out, -cut) * .7


def plinth():
    """The flat stone on which a wonder will stand one day: a paw in the colour of its family in the middle. 1.1 m wide."""
    m = Model("wonder_plinth", cell=.017, tris=1100, paints={"stone": STONE, "stone2": STONE2, "sign": GOLD, "moss": LEAF})
    import numpy as np
    def flat(p):
        a = np.arctan2(p[:, 2], p[:, 0])
        r = np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2) - (.53 + .022 * np.sin(a * 3 + .5) + .014 * np.sin(a * 7))
        y = np.abs(p[:, 1] + .02) - .070
        q = np.stack([np.maximum(r + .035, 0), np.maximum(y + .035, 0)], axis=1)
        return np.linalg.norm(q, axis=1) + np.minimum(np.maximum(r, y) + .035, 0) - .035
    m.shape(flat, (-.60, -.10, -.60), (.60, .07, .60), "stone")
    m.ring((0, .052, 0), .430, .016, how="cut", melt=.010)
    m.ball((0, .052, .075), (.150, .030, .120), "sign", how="paint")
    m.ball((0, .046, .075), (.150, .020, .120), "sign", melt=.006)
    for x, z in ((-.180, -.050), (-.070, -.135), (.070, -.135), (.180, -.050)):
        m.ball((x, .046, z), (.052, .020, .066), "sign", melt=.006)
    for a in (.7, 2.4, 4.6):
        x, _, z = pt(a, .52)
        m.ball((x, .02, z), (.12, .045, .09), "moss", melt=.02, turn=(0, -math.degrees(a) + 90, 0))
    return m


MODELS = {"wonder_kopo": kopo, "wonder_bell_frame": bell_frame, "wonder_bell": bell, "wonder_clapper": clapper, "wonder_throne": throne, "wonder_lantern_post": lantern_post, "wonder_lantern": lantern,
          "wonder_jar_foot": jar_foot, "wonder_jar_lid": jar_lid, "wonder_plinth": plinth}
