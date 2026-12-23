"""The forty treasures (scripts/treasures.gd), each 0.2 to 0.3 metres high, in five families of eight.
They stand on y = 0 and face -z. What must shine or be of glass is added by treasures.gd."""
import math

from clay import Model

GOLD = ("f2c94c", "bd8a2a")
SHINE = ("fff0b0", "e0b050")
RED = ("da2c38", "a31f33")
ROSE = ("ee8a8a", "c9606a")
WHITE = ("fffbe2", "d9cda6")
CREAM = ("f4f0bb", "d9c88f")
WOOD = ("b98256", "80543a")
DARK = ("5a3a2c", "43291f")
EYE = ("2b1a14", "1a0f0b")
SPARK = ("ffffff", "ffffff")
LEAF = ("6fa765", "487d50")
TURF = ("3d8b68", "226f54")
DENIM = ("6f93b0", "4a6c88")
TEAL = ("6fb3c0", "3f8398")
PLUM = ("8f5f7e", "623c58")
GREY = ("bdb7a8", "8e887a")
TIN = ("a9b4b8", "6f7d86")
LILAC = ("b9a0de", "8069ad")
GINGER = ("ea9550", "c06a3a")
BRASS = ("d9a441", "9c6c28")


def clay(name, paints, tris=900, cell=.0065):
    return Model("find_" + name, cell=cell, tris=tris, paints=paints)


def pt(a, r, y=0.0):
    return (math.cos(a) * r, y, math.sin(a) * r)


def eyes(m, x, y, z, r=.009, bone=None):
    m.both(lambda s: (m.bead((x * s, y, z), (r, r * 1.25, r * .7), "eye"), m.bead((x * s + r * .35, y + r * .5, z - r * .55), r * .35, "shine", sides=6)))


# ---- the cat king's

def cup():
    m = clay("cup", {"gold": GOLD, "bright": SHINE, "gem": RED, "gem2": TEAL, "milk": WHITE})
    m.drum((0, 0, 0), (0, .016, 0), .064, .058, "gold", soft=.007)
    m.rope([(0, .01, 0), (0, .05, 0), (0, .085, 0)], [.036, .015, .022], "gold", melt=.012)
    m.ring((0, .055, 0), .016, .009, "bright", melt=.004)
    m.rope([(0, .10, 0), (0, .15, 0), (0, .215, 0)], [.050, .078, .080], "gold", melt=.008)
    m.drum((0, .205, 0), (0, .32, 0), .1, .1, how="cut", soft=.002)
    m.rope([(0, .15, 0), (0, .24, 0)], [.060, .068], how="cut", melt=.002)
    m.drum((0, .12, 0), (0, .186, 0), .072, .072, "milk", melt=.001, soft=.004)
    m.ring((0, .205, 0), .073, .008, "bright", melt=.003)
    m.both(lambda s: m.rope([(.074 * s, .190, 0), (.125 * s, .185, 0), (.118 * s, .130, 0), (.064 * s, .118, 0)], [.010, .011, .010, .009], "gold", melt=.006))
    m.both(lambda s: m.roll((.034 * s, .205, -.062), (.046 * s, .250, -.066), .022, .004, "gold", melt=.008, flat=((0, 0, 1), .4)))
    for k in range(5):
        a = -math.pi / 2 + (k - 2) * .62
        m.ball(pt(a, .077, .150), (.013, .016, .013), "gem" if k % 2 == 0 else "gem2", melt=.001)
    m.slice((0, 0, 0), (0, -1, 0))
    return m


def comb():
    m = clay("comb", {"gold": GOLD, "bright": SHINE, "gem": RED, "eye": EYE, "shine": SPARK, "wood": DARK})
    m.slab((0, .008, 0), (.15, .018, .07), "wood", soft=.008)
    m.ball((0, .205, 0), (.092, .050, .018), "gold", melt=.01)
    m.roll((.07, .205, 0), (.135, .250, 0), .020, .012, "gold", melt=.02, flat=((0, 0, 1), .5))
    m.roll((.07, .205, 0), (.135, .160, 0), .020, .012, "gold", melt=.02, flat=((0, 0, 1), .5))
    m.roll((-.02, .245, 0), (.035, .272, 0), .018, .006, "bright", melt=.012, flat=((0, 0, 1), .45))
    for k in range(9):
        m.slab((-.064 + k * .0165, .100, 0), (.0085, .170 - .004 * abs(k - 4), .013), "gold", melt=.004, soft=.004)
    for x in (-.02, .01, .04):
        m.ring((x, .205, -.012), .020, .0035, "bright", melt=.002, turn=(90, 0, 0))
    m.both(lambda s: (m.bead((-.062, .215, .017 * s), (.010, .011, .005), "eye"), m.bead((-.065, .219, .0205 * s), .004, "shine", sides=6)))
    return m


def ring():
    m = clay("ring", {"gold": GOLD, "bright": SHINE, "gem": RED, "gem2": ("ff8d8d", "da2c38"), "cushion": TURF, "seam": CREAM}, cell=.006)
    m.slab((0, .022, 0), (.23, .044, .15), "cushion", soft=.022)
    m.ball((0, .046, 0), (.10, .012, .06), "cushion", melt=.02)
    for x, z in ((-.108, -.068), (.108, -.068), (-.108, .068), (.108, .068)):
        m.ball((x, .020, z), .013, "seam", melt=.003)
    for k in range(4):
        m.ring(((k - 1.5) * .046, .085, 0), .027, .008, "gold", melt=.006, turn=(90, 0, 0))
    m.slab((0, .118, 0), (.105, .014, .034), "bright", melt=.008, soft=.007)
    m.ball((0, .138, 0), (.036, .026, .028), "gem", melt=.002)
    m.ball((-.008, .152, -.006), (.014, .010, .012), "gem2", how="paint")
    m.both(lambda s: m.ball((.046 * s, .124, 0), .012, "gem", melt=.002))
    return m


def sceptre():
    m = clay("sceptre", {"gold": GOLD, "bright": SHINE, "velvet": RED, "pad": ROSE, "fur": WHITE, "gem": TEAL})
    m.drum((0, 0, 0), (0, .018, 0), .055, .046, "gold", soft=.008)
    m.rope([(0, .01, 0), (0, .10, 0), (0, .19, 0)], [.016, .012, .015], "velvet", melt=.006)
    for y in (.030, .100, .180):
        m.ring((0, y, 0), .013, .008, "bright", melt=.003)
    m.ball((0, .245, 0), (.052, .050, .032), "fur", melt=.012)
    for k in range(4):
        a = (k - 1.5) * .46
        m.ball((math.sin(a) * .060, .252 + math.cos(a) * .050, -.002), (.019, .026, .022), "fur", melt=.006)
        m.ball((math.sin(a) * .062, .254 + math.cos(a) * .052, -.022), (.009, .012, .006), "pad", melt=.001)
    m.ball((0, .234, -.028), (.026, .020, .009), "pad", melt=.002)
    m.ball((0, .020, -.045), (.012, .010, .010), "gem", melt=.001)
    return m


def bell():
    m = clay("bell", {"gold": GOLD, "bright": SHINE, "wood": DARK, "ribbon": RED, "eye": EYE, "shine": SPARK, "pink": ROSE})
    m.rope([(0, .035, 0), (0, .10, 0), (0, .15, 0)], [.088, .062, .048], "gold", melt=.01)
    m.drum((0, .018, 0), (0, .036, 0), .096, .090, "bright", melt=.004, soft=.008)
    m.drum((0, -.08, 0), (0, .018, 0), .2, .2, how="cut")
    m.ball((0, .012, 0), .022, "wood", melt=.002)
    m.both(lambda s: m.roll((.034 * s, .160, 0), (.056 * s, .215, 0), .028, .004, "gold", melt=.012, flat=((0, 0, 1), .45)))
    m.roll((0, .17, 0), (0, .235, 0), .014, .012, "wood", melt=.006)
    m.ball((0, .250, 0), (.022, .024, .022), "wood", melt=.006)
    m.both(lambda s: m.ball((.024 * s, .198, -.014), (.020, .013, .010), "ribbon", melt=.003, turn=(0, 0, 22 * s)))
    eyes(m, .022, .125, -.057, .008)
    m.bead((0, .108, -.066), (.007, .005, .005), "pink")
    m.both(lambda s: m.tube([(0, .104, -.068), (.010 * s, .097, -.069), (.020 * s, .101, -.066)], .0026, "eye", sides=4))
    return m


def cushion():
    m = clay("cushion", {"red": RED, "rose": ROSE, "gold": GOLD, "bright": SHINE, "leg": BRASS}, cell=.0075)
    m.slab((0, .072, 0), (.26, .070, .20), "red", soft=.034)
    m.ball((0, .125, .004), (.080, .034, .062), "rose", how="cut", melt=.02)
    m.ball((0, .098, .004), (.074, .012, .056), "rose", how="paint")
    m.both(lambda s: [m.roll((.115 * s, .072, .086 * z), (.140 * s, .066, .108 * z), .014, .009, "gold", melt=.004) for z in (-1, 1)])
    m.both(lambda s: [m.rope([(.140 * s, .066, .108 * z), (.148 * s, .046, .114 * z), (.150 * s, .026, .115 * z)], [.010, .013, .009], "bright", melt=.003) for z in (-1, 1)])
    for z in (-.098, .098):
        m.rope([(-.11, .072, z), (0, .078, z * 1.04), (.11, .072, z)], [.007, .007, .007], "gold", melt=.002)
    m.both(lambda s: m.rope([(.128 * s, .072, -.08), (.133 * s, .078, 0), (.128 * s, .072, .08)], [.007, .007, .007], "gold", melt=.002))
    m.slab((0, .022, 0), (.19, .030, .14), "leg", soft=.012, melt=.004)
    m.both(lambda s: [m.ball((.082 * s, .010, .056 * z), .017, "leg", melt=.004) for z in (-1, 1)])
    return m


def crown():
    m = clay("crown", {"gold": GOLD, "bright": SHINE, "gem": RED, "gem2": TEAL, "velvet": PLUM, "fur": WHITE, "spot": DARK}, tris=1500)
    m.ring((0, .024, 0), .082, .020, "fur", melt=.004)
    for k in range(7):
        m.ball(pt(k * math.tau / 7 + .3, .101, .026), (.007, .008, .007), "spot", how="paint")
    m.drum((0, .03, 0), (0, .095, 0), .080, .088, "gold", soft=.004, melt=.004)
    m.drum((0, .06, 0), (0, .20, 0), .070, .080, how="cut")
    m.ball((0, .070, 0), (.070, .052, .070), "velvet", melt=.002)
    for k in range(6):
        a = k * math.tau / 6 - math.pi / 2
        big = k in (1, 5)
        x, _, z = pt(a, .086)
        h = .165 if big else .135
        m.roll((x, .09, z), (x * 1.1, h, z * 1.1), .030, .006, "gold", melt=.008, flat=((math.cos(a), 0, math.sin(a)), .34))
        m.ball((x * 1.11, h + .008, z * 1.11), .0105, "bright", melt=.003)
        m.ball((x * 1.09, .072, z * 1.09), (.011, .013, .011), "gem" if k % 2 == 0 else "gem2", melt=.001)
    return m


def king():
    m = clay("king", {"gold": GOLD, "bright": SHINE, "base": DARK, "red": RED, "eye": EYE, "shine": SPARK}, tris=1300)
    m.drum((0, 0, 0), (0, .030, 0), .080, .072, "base", soft=.008)
    m.ring((0, .030, 0), .066, .006, "red", melt=.002)
    m.rope([(0, .06, .022), (0, .11, .012), (0, .155, -.004)], [.056, .050, .034], "gold", melt=.01)
    m.both(lambda s: (m.ball((.040 * s, .055, .012), (.028, .034, .042), "gold", melt=.014), m.ball((.042 * s, .038, -.035), (.018, .012, .026), "gold", melt=.006)))
    m.both(lambda s: m.rope([(.026 * s, .12, -.02), (.024 * s, .08, -.042), (.020 * s, .040, -.046)], [.018, .015, .016], "gold", melt=.008))
    m.ball((0, .190, -.012), (.048, .042, .044), "gold", melt=.014)
    m.both(lambda s: m.roll((.028 * s, .215, -.008), (.042 * s, .252, -.006), .020, .004, "gold", melt=.008, flat=((0, 0, 1), .45)))
    m.both(lambda s: m.ball((.014 * s, .178, -.052), (.015, .012, .012), "bright", melt=.005))
    m.bead((0, .188, -.062), (.006, .005, .004), "eye")
    m.both(lambda s: m.tube([(.013 * s, .200, -.053), (.021 * s, .206, -.049), (.029 * s, .201, -.044)], .003, "eye", sides=4))
    m.rope([(.03, .045, .055), (.075, .050, .050), (.085, .090, .035), (.066, .115, .030)], [.014, .014, .013, .010], "gold", melt=.006)
    m.ring((0, .235, -.008), .020, .007, "bright", melt=.002)
    for k in range(5):
        x, _, z = pt(k * math.tau / 5 - math.pi / 2, .021)
        m.roll((x, .238, z - .008), (x * 1.2, .264, z * 1.2 - .008), .007, .002, "bright", melt=.003)
    m.ball((0, .150, -.040), (.011, .011, .008), "red", melt=.002)
    return m


# ---- wonders of space

def star_jar():
    m = clay("star_jar", {"lid": RED, "cloth": ("f6d7c4", "d3a68f"), "cork": WOOD, "string": GOLD, "ring": ("cfe8ea", "9cc3ca")})
    m.drum((0, 0, 0), (0, .012, 0), .070, .072, "ring", soft=.005)
    m.ring((0, .175, 0), .054, .007, "ring", melt=.002)
    m.drum((0, .178, 0), (0, .206, 0), .058, .056, "lid", soft=.010)
    m.ball((0, .200, 0), (.058, .020, .058), "lid", melt=.01)
    for k in range(9):
        a = k * math.tau / 9
        m.ball(pt(a, .064, .172 - .004 * (k % 2)), (.018, .010, .018), "lid", melt=.010)
        m.ball(pt(a + .35, .050, .202), (.006, .005, .006), "cloth", how="paint")
    m.ring((0, .183, 0), .059, .0055, "string", melt=.001)
    m.both(lambda s: m.ball((.015 * s, .183, -.064), (.014, .009, .006), "string", melt=.002, turn=(0, 0, 24 * s)))
    return m


def planet():
    m = clay("planet", {"land": ("8fd0a0", "559a78"), "sea": TEAL, "ring": GOLD, "ring2": ROSE, "pole": WHITE, "wood": DARK, "house": RED, "eye": EYE}, tris=1300)
    m.drum((0, 0, 0), (0, .014, 0), .052, .046, "wood", soft=.006)
    m.rope([(0, .01, 0), (0, .05, .002), (0, .085, 0)], [.018, .008, .012], "ring", melt=.006)
    m.ball((0, .158, 0), .075, "sea", melt=.004)
    for a, y, r in ((-1.9, .02, .038), (-.9, -.02, .030), (.4, .015, .042), (1.7, -.015, .036), (2.7, .03, .030)):
        x, _, z = pt(a, .068)
        m.ball((x, .158 + y, z), (r, r * .8, r), "land", how="paint")
    m.ball((0, .235, 0), (.040, .018, .040), "pole", how="paint")
    t = (18, 0, -16)
    m.ring((0, .158, 0), .118, .0095, "ring", melt=.001, turn=t)
    m.ring((0, .158, 0), .100, .0085, "ring2", melt=.001, turn=t)
    m.roll((-.034, .205, -.052), (-.041, .222, -.060), .010, .008, "pole", melt=.001)
    m.roll((-.041, .222, -.060), (-.046, .238, -.067), .013, .002, "house", melt=.001)
    return m


def moon():
    m = clay("moon", {"cheese": ("f8e08a", "d9b04e"), "hole": ("d9b04e", "b08234"), "eye": EYE, "shine": SPARK, "cap": DENIM, "cloud": WHITE, "blush": ROSE})
    m.rope([(.060, .272, 0), (-.030, .250, 0), (-.060, .165, 0), (-.035, .080, 0), (.055, .050, 0)], [.010, .040, .056, .042, .012], "cheese", melt=.004)
    for x, y, z, r in ((-.075, .215, -.036, .016), (-.092, .130, -.030, .014), (-.03, .072, -.034, .011), (-.10, .175, .030, .018), (-.045, .245, .034, .012)):
        m.ball((x, y, z), r, "hole", how="cut", melt=.002)
    m.both(lambda s: m.ball((-.045 - .020 * s, .030, .020 * s), (.052, .030, .040), "cloud", melt=.016))
    m.ball((.030, .026, 0), (.048, .026, .036), "cloud", melt=.016)
    m.slice((0, 0, 0), (0, -1, 0))
    for x in (-.070, -.034):
        m.tube([(x - .009, .186, -.053), (x, .178, -.056), (x + .009, .186, -.052)], .0034, "eye", sides=4)
    m.both(lambda s: m.ball((-.052 + .032 * s, .163, -.052), (.010, .007, .012), "blush", how="paint"))
    m.tube([(-.062, .160, -.057), (-.052, .152, -.057), (-.042, .160, -.056)], .0034, "eye", sides=4)
    return m


def comet():
    m = clay("comet", {"star": ("ffe27a", "e0a83a"), "tail": ("8fc4ea", "5a8ec4"), "tail2": LILAC, "white": WHITE, "eye": EYE, "shine": SPARK, "wood": DARK})
    m.drum((0, 0, 0), (0, .016, 0), .056, .048, "wood", soft=.007)
    m.rope([(0, .01, 0), (.004, .06, 0), (0, .10, 0)], [.010, .006, .007], "white", melt=.005)
    m.rope([(-.055, .175, 0), (.02, .150, .01), (.085, .165, .02), (.13, .215, .01), (.115, .270, -.01)], [.046, .040, .030, .018, .003], "tail", melt=.01)
    m.rope([(-.050, .160, .02), (.03, .118, .02), (.10, .115, .01), (.15, .150, 0)], [.034, .026, .018, .003], "tail2", melt=.01)
    m.rope([(-.05, .200, -.01), (.02, .205, -.02), (.07, .235, -.02), (.075, .275, -.01)], [.030, .022, .014, .003], "white", melt=.008)
    for k in range(5):
        a = k * math.tau / 5 + 1.75
        m.roll((-.065, .172, -.028), (-.065 + math.cos(a) * .066, .172 + math.sin(a) * .066, -.032), .030, .009, "star", melt=.014, flat=((0, 0, 1), .75))
    eyes_at = (-.079, -.053)
    for x in eyes_at:
        m.bead((x, .178, -.056), (.0075, .010, .005), "eye")
        m.bead((x + .003, .182, -.060), .0028, "shine", sides=6)
    m.tube([(-.074, .162, -.055), (-.066, .157, -.056), (-.058, .162, -.055)], .0028, "eye", sides=4)
    return m


def sock():
    m = clay("sock", {"green": ("9fdc8c", "69ab66"), "stripe": PLUM, "heel": ("f2c94c", "c99a2e"), "peg": WOOD, "dot": WHITE}, tris=1300)
    m.rope([(-.030, .275, .02), (-.030, .20, .02), (-.028, .12, .018)], [.043, .040, .044], "green", melt=.008)
    m.rope([(-.028, .10, .018), (-.010, .060, .0), (.050, .042, -.01)], [.046, .046, .038], "green", melt=.02)
    for k in range(7):
        a = (k - 3) * .29
        m.roll((.050, .040, -.01), (.050 + math.cos(a) * .098, .026 + .016 * (k % 2), -.01 - math.sin(a) * .085), .024, .0125, "green" if k % 2 else "heel", melt=.004)
    m.ball((-.055, .070, .025), (.045, .045, .05), "heel", how="paint")
    for y in (.165, .215, .262):
        m.slab((-.03, y, .02), (.12, .020, .12), "stripe", how="paint", soft=.004)
    m.ball((-.030, .315, .02), (.034, .035, .034), how="cut")
    m.ring((-.030, .282, .02), .036, .010, "dot", melt=.003)
    m.slice((0, 0, 0), (0, -1, 0))
    return m


def teapot():
    m = clay("teapot", {"white": WHITE, "red": RED, "tin": TIN, "glass": TEAL, "flame": ("f2a23c", "da5a2c"), "gold": GOLD}, tris=1200)
    m.ball((0, .135, 0), (.070, .082, .070), "white", melt=.01)
    m.rope([(0, .205, 0), (0, .235, 0), (0, .268, 0)], [.046, .028, .008], "red", melt=.006)
    m.ball((0, .278, 0), .011, "gold", melt=.003)
    m.rope([(.060, .115, 0), (.100, .130, 0), (.125, .180, 0), (.148, .190, 0)], [.022, .017, .012, .013], "white", melt=.010)
    m.ball((.158, .193, 0), (.010, .009, .009), how="cut")
    m.rope([(-.052, .180, 0), (-.110, .185, 0), (-.112, .115, 0), (-.058, .095, 0)], [.010, .011, .010, .009], "red", melt=.006)
    for k in range(3):
        a = k * math.tau / 3 + .5
        x, _, z = pt(a, 1)
        m.rope([(x * .045, .085, z * .045), (x * .085, .055, z * .085), (x * .092, .008, z * .092)], [.017, .014, .011], "red", melt=.008, flat=((-z, 0, x), .6))
    m.ring((0, .150, -.062), .024, .006, "tin", melt=.002, turn=(78, 0, 0))
    m.ball((0, .150, -.060), (.021, .021, .010), "glass", melt=.001)
    m.roll((0, .068, 0), (0, .050, 0), .030, .034, "tin", melt=.004)
    m.roll((0, .052, 0), (0, .014, 0), .024, .004, "flame", melt=.004)
    return m


def egg():
    m = clay("egg", {"tin": TIN, "band": BRASS, "dark": DARK, "glow": ("ffe27a", "e0a83a"), "nest": WOOD, "nest2": DARK, "red": RED}, tris=1300)
    m.rope([(0, .085, 0), (0, .130, 0), (0, .175, 0)], [.066, .070, .048], "tin", melt=.02)
    m.ring((0, .128, 0), .069, .008, "band", melt=.002)
    for k in range(8):
        m.bead(pt(k * math.tau / 8 + .2, .077, .128), .0065, "dark", sides=6)
    m.ball((0, .172, -.050), (.030, .017, .03), "dark", how="paint")
    m.both(lambda s: m.bead((.011 * s, .172, -.056), (.0065, .008, .005), "glow"))
    m.tube([(-.034, .158, -.054), (-.018, .150, -.060), (-.004, .160, -.062), (.010, .149, -.062), (.024, .159, -.058), (.036, .152, -.052)], .0035, "dark", sides=4)
    m.rope([(0, .22, 0), (.004, .250, 0), (.026, .262, 0)], [.006, .0045, .004], "band", melt=.003)
    m.ball((.036, .264, 0), .011, "red", melt=.002)
    for k in range(5):
        m.ring((.003 * math.sin(k * 9), .018 + k * .010, .003 * math.cos(k * 7)), .070 - .003 * abs(k - 2), .0095, "nest" if k % 2 else "nest2", melt=.002, turn=(5 * math.sin(k * 5), 0, 6 * math.cos(k * 3)))
    m.roll((.06, .05, -.03), (.115, .068, .02), .005, .003, "nest", melt=.002)
    m.roll((-.05, .05, .05), (-.105, .072, .02), .005, .003, "nest", melt=.002)
    return m


def black_hole():
    m = clay("black_hole", {"wood": PLUM, "gold": GOLD, "hole": ("302b4c", "17132a"), "swirl": LILAC, "star": ("fff0b0", "f2c94c"), "sock": RED, "white": WHITE}, tris=1200)
    m.slab((0, .050, 0), (.20, .100, .16), "wood", soft=.012)
    m.slab((0, .090, 0), (.168, .070, .128), "hole", how="cut", soft=.012)
    m.slab((0, .062, 0), (.18, .020, .14), "hole", melt=.0)
    m.slab((0, .150, .095), (.20, .120, .020), "wood", melt=.002, soft=.009, turn=(16, 0, 0))
    m.both(lambda s: [m.slab((.090 * s, y, -.072), (.028, .028, .028), "gold", melt=.002, soft=.008) for y in (.014, .088)])
    pts = [(math.cos(k * .72) * (.066 - .0062 * k), .078 + .0008 * k, math.sin(k * .72) * (.052 - .0049 * k)) for k in range(10)]
    m.rope(pts, .0072, "swirl", melt=.003, per=3)
    for x, z in ((-.045, -.036), (.052, .034), (.030, -.040), (-.058, .022)):
        m.bead((x, .080, z), (.005, .005, .005), "star", sides=6)
    m.rope([(.018, .075, .0), (.030, .125, -.004), (.060, .150, -.014)], [.012, .016, .013], "sock", melt=.004)
    m.ring((.022, .100, -.002), .013, .005, "white", melt=.002, turn=(0, 0, -15))
    m.slab((0, .058, -.082), (.030, .034, .012), "gold", melt=.002, soft=.006)
    for x, y in ((-.05, .165), (.04, .185), (0, .140)):
        m.bead((x, y, .082 + (y - .15) * .28), .0055, "star", sides=6)
    return m


# ---- old toys

def horse():
    m = clay("horse", {"coat": WHITE, "spot": GREY, "red": RED, "mane": WOOD, "gold": GOLD, "eye": EYE, "shine": SPARK, "hoof": DARK}, tris=1500)
    m.both(lambda s: m.rope([(.036 * s, .050, -.125), (.038 * s, .016, -.065), (.038 * s, .010, 0), (.038 * s, .016, .065), (.036 * s, .050, .125)], .0095, "red", melt=.002))
    for z in (-.062, .062):
        m.roll((-.038, .022, z), (.038, .022, z), .008, .008, "gold", melt=.003)
    m.both(lambda s: (m.rope([(.020 * s, .130, -.050), (.030 * s, .080, -.062), (.034 * s, .028, -.062)], [.019, .013, .013], "coat", melt=.008),
                      m.rope([(.020 * s, .130, .055), (.030 * s, .080, .066), (.034 * s, .028, .062)], [.022, .013, .013], "coat", melt=.008),
                      m.ball((.034 * s, .030, -.062), .013, "hoof", how="paint"), m.ball((.034 * s, .030, .062), .013, "hoof", how="paint")))
    m.rope([(0, .142, -.055), (0, .136, 0), (0, .144, .060)], [.040, .038, .042], "coat", melt=.01)
    m.rope([(0, .155, -.060), (0, .200, -.088), (0, .230, -.098)], [.033, .027, .026], "coat", melt=.02)
    m.rope([(0, .235, -.100), (0, .222, -.135), (0, .205, -.160)], [.027, .021, .017], "coat", melt=.01)
    m.both(lambda s: m.roll((.014 * s, .252, -.092), (.020 * s, .278, -.092), .009, .003, "coat", melt=.004))
    m.rope([(0, .262, -.110), (0, .260, -.080), (0, .215, -.055), (0, .165, -.030)], [.010, .014, .014, .008], "mane", melt=.004)
    m.rope([(0, .165, .095), (0, .160, .130), (0, .105, .145)], [.010, .016, .005], "mane", melt=.006)
    m.slab((0, .172, .008), (.062, .020, .070), "red", melt=.006, soft=.010)
    m.both(lambda s: m.ball((.042 * s, .135, .008), (.008, .034, .026), "red", melt=.002))
    m.both(lambda s: (m.bead((.023 * s, .238, -.115), (.005, .0075, .0065), "eye"), m.bead((.0265 * s, .241, -.118), .0025, "shine", sides=6)))
    m.both(lambda s: [m.ball((.038 * s, y, z), .010, "spot", how="paint") for y, z in ((.150, .055), (.132, .075), (.150, -.040))])
    m.ring((0, .216, -.142), .021, .004, "gold", melt=.001, turn=(62, 0, 0))
    return m


def robot():
    m = clay("robot", {"tin": TIN, "red": RED, "yellow": GOLD, "blue": TEAL, "dark": DARK, "eye": EYE, "shine": SPARK, "white": WHITE}, tris=1400)
    m.slab((0, .125, 0), (.110, .100, .080), "tin", soft=.012)
    m.slab((0, .215, 0), (.098, .070, .074), "tin", soft=.014)
    m.roll((0, .165, 0), (0, .185, 0), .024, .024, "dark", melt=.002)
    m.slab((0, .213, -.034), (.078, .042, .014), "dark", melt=.001, soft=.006)
    m.both(lambda s: (m.bead((.018 * s, .216, -.043), (.0115, .0115, .006), "yellow"), m.bead((.018 * s, .216, -.048), (.005, .006, .003), "eye")))
    m.both(lambda s: (m.roll((.028 * s, .082, 0), (.030 * s, .030, 0), .016, .014, "dark", melt=.003), m.slab((.031 * s, .014, -.008), (.046, .028, .068), "red", soft=.012, melt=.002)))
    m.both(lambda s: (m.ball((.063 * s, .155, 0), .016, "red", melt=.002), m.rope([(.066 * s, .152, 0), (.092 * s, .115, -.010), (.088 * s, .082, -.034)], [.010, .009, .010], "tin", melt=.002), m.ball((.087 * s, .076, -.040), (.015, .014, .015), "red", melt=.002)))
    m.slab((0, .128, -.040), (.072, .052, .012), "white", melt=.001, soft=.005)
    m.bead((-.018, .136, -.047), (.009, .009, .005), "red")
    m.bead((.006, .136, -.047), (.009, .009, .005), "yellow")
    m.bead((.028, .136, -.047), (.007, .007, .005), "blue")
    m.roll((-.026, .114, -.047), (.026, .114, -.047), .0035, .0035, "dark", melt=.001)
    m.roll((0, .250, 0), (0, .275, 0), .007, .004, "dark", melt=.003)
    m.ball((0, .283, 0), .012, "red", melt=.001)
    m.roll((0, .13, .04), (0, .13, .070), .007, .007, "yellow", melt=.002)
    m.both(lambda s: m.ring((.019 * s, .13, .078), .014, .006, "yellow", melt=.003, turn=(90, 0, 0)))
    return m


def top():
    m = clay("top", {"red": RED, "yellow": GOLD, "blue": TEAL, "white": WHITE, "wood": WOOD, "green": TURF}, tris=1000)
    t = .14
    m.roll((0, 0, 0), (0, .05, 0), .005, .018, "wood", melt=.004)
    m.rope([(0, .045, 0), (0, .085, 0), (0, .115, 0)], [.030, .088, .060], "red", melt=.004)
    m.ball((0, .100, 0), (.112, .036, .112), "red", melt=.02)
    m.slab((0, .102, 0), (.3, .012, .3), "white", how="paint", soft=.001)
    m.slab((0, .121, 0), (.3, .016, .3), "yellow", how="paint", soft=.001)
    m.slab((0, .080, 0), (.3, .018, .3), "blue", how="paint", soft=.001)
    m.rope([(0, .125, 0), (0, .150, 0), (0, .20, 0)], [.036, .016, .010], "wood", melt=.012)
    m.roll((0, .20, 0), (0, .225, 0), .010, .010, "wood", melt=.002)
    m.ball((0, .238, 0), (.022, .018, .022), "green", melt=.004)
    for k in range(8):
        m.ball(pt(k * math.tau / 8, .110, .101), (.012, .008, .012), "red", how="paint")
    return m


def teddy():
    m = clay("teddy", {"fur": ("c98d55", "965f38"), "pale": CREAM, "eye": EYE, "shine": SPARK, "patch": DENIM, "seam": DARK, "red": RED}, tris=1500)
    m.ball((0, .100, .010), (.066, .076, .056), "fur", melt=.01)
    m.ball((0, .100, -.040), (.040, .050, .018), "pale", how="paint")
    m.ball((0, .215, -.004), (.066, .058, .056), "fur", melt=.012)
    m.both(lambda s: (m.ball((.056 * s, .262, .004), (.025, .025, .014), "fur", melt=.006), m.ball((.056 * s, .261, -.010), (.014, .014, .006), "pale", melt=.001)))
    m.ball((0, .198, -.050), (.032, .025, .022), "pale", melt=.006)
    m.bead((0, .208, -.071), (.010, .007, .006), "eye")
    m.bead((.027, .228, -.052), (.0095, .012, .006), "eye")
    m.bead((.030, .232, -.057), .0035, "shine", sides=6)
    # The other eye winked, and stayed so.
    m.tube([(-.038, .229, -.049), (-.027, .222, -.054), (-.016, .229, -.055)], .0034, "eye", sides=4)
    m.both(lambda s: m.rope([(.050 * s, .145, 0), (.086 * s, .112, -.020), (.092 * s, .078, -.040)], [.022, .022, .024], "fur", melt=.008))
    m.both(lambda s: (m.rope([(.036 * s, .045, -.010), (.054 * s, .034, -.060), (.058 * s, .036, -.085)], [.032, .028, .029], "fur", melt=.010), m.ball((.058 * s, .038, -.112), (.018, .020, .006), "pale", how="paint")))
    m.ball((.030, .075, -.045), (.020, .020, .014), "patch", how="paint")
    m.both(lambda s: m.ball((.020 * s, .160, -.046), (.021, .013, .010), "red", melt=.003, turn=(0, 0, 16 * s)))
    m.bead((0, .160, -.055), (.009, .010, .007), "red")
    m.slice((0, 0, 0), (0, -1, 0))
    return m


def jack():
    m = clay("jack", {"box": TURF, "gold": GOLD, "red": RED, "face": WHITE, "eye": EYE, "shine": SPARK, "blue": DENIM, "nose": ROSE}, tris=1500)
    m.slab((0, .055, 0), (.130, .110, .130), "box", soft=.012)
    m.slab((0, .095, 0), (.104, .060, .104), how="cut", soft=.006)
    m.both(lambda s: [m.slab((.058 * s, .012, .058 * z), (.024, .024, .024), "gold", melt=.002, soft=.008) for z in (-1, 1)])
    m.ball((0, .055, -.068), (.024, .024, .008), "gold", melt=.002)
    m.slab((0, .150, .078), (.130, .016, .110), "box", melt=.002, soft=.007, turn=(-68, 0, 0))
    m.roll((.066, .06, 0), (.090, .06, 0), .006, .006, "gold", melt=.002)
    m.roll((.090, .06, 0), (.090, .088, 0), .006, .006, "gold", melt=.002)
    m.ball((.098, .092, 0), .011, "red", melt=.002)
    for k in range(5):
        m.ring((.004 * math.sin(k * 2), .078 + k * .020, 0), .030, .009, "red" if k % 2 == 0 else "blue", melt=.004, turn=(0, 0, 7 if k % 2 else -7))
    m.ball((0, .206, -.004), (.046, .042, .042), "face", melt=.006)
    m.both(lambda s: (m.roll((.024 * s, .235, 0), (.062 * s, .262, -.004), .024, .008, "red" if s < 0 else "blue", melt=.006), m.ball((.070 * s, .262, -.006), .012, "gold", melt=.001)))
    m.roll((0, .236, .002), (0, .250, .002), .040, .018, "gold", melt=.006)
    m.both(lambda s: (m.bead((.017 * s, .213, -.040), (.007, .010, .005), "eye"), m.bead((.017 * s + .003, .217, -.044), .0026, "shine", sides=6)))
    m.ball((0, .201, -.046), .010, "nose", melt=.001)
    m.tube([(-.020, .190, -.040), (0, .180, -.044), (.020, .190, -.040)], .0032, "eye", sides=4)
    return m


def duck():
    m = clay("duck", {"body": ("ffd95e", "d9a336"), "wing": WHITE, "beak": GINGER, "red": RED, "eye": EYE, "shine": SPARK, "string": WOOD, "blue": DENIM}, tris=1300)
    m.rope([(0, .115, -.040), (0, .108, .020), (0, .130, .090)], [.056, .060, .018], "body", melt=.02)
    m.ball((0, .205, -.055), (.044, .042, .043), "body", melt=.03)
    m.ball((0, .196, -.105), (.024, .009, .024), "beak", melt=.004)
    m.ball((0, .184, -.099), (.018, .007, .018), "beak", melt=.002)
    m.both(lambda s: m.rope([(.050 * s, .128, -.030), (.062 * s, .125, .020), (.048 * s, .145, .070)], [.020, .024, .006], "wing", melt=.004, flat=((1, 0, 0), .5)))
    m.both(lambda s: (m.bead((.034 * s, .216, -.080), (.005, .009, .007), "eye"), m.bead((.0375 * s, .220, -.082), .003, "shine", sides=6)))
    m.slab((0, .042, .010), (.070, .018, .150), "blue", melt=.002, soft=.008)
    m.roll((0, .05, 0), (0, .07, 0), .03, .03, "body", melt=.008)
    for z in (-.045, .065):
        m.both(lambda s: (m.drum((.040 * s, .030, z), (.056 * s, .030, z), .030, .030, "red", melt=.001, soft=.004), m.bead((.058 * s, .030, z), (.004, .010, .010), "wing")))
    m.rope([(0, .045, -.065), (.02, .012, -.105), (.07, .008, -.110), (.10, .008, -.075)], .0045, "string", melt=.001)
    m.ball((.104, .010, -.070), .010, "red", melt=.001)
    m.both(lambda s: m.ball((.016 * s, .160, -.082), (.016, .010, .008), "red", melt=.002, turn=(0, 0, 20 * s)))
    return m


def engine():
    m = clay("engine", {"red": RED, "green": TURF, "yellow": GOLD, "wood": WOOD, "dark": DARK, "white": WHITE, "eye": EYE, "shine": SPARK}, tris=1500)
    m.slab((0, .046, .004), (.086, .022, .220), "wood", soft=.008)
    m.roll((0, .095, -.075), (0, .095, .030), .037, .037, "green", melt=.002)
    m.drum((0, .095, -.096), (0, .095, -.080), .041, .041, "yellow", melt=.001, soft=.004)
    m.ball((0, .095, -.098), (.032, .032, .008), "white", melt=.001)
    m.slab((0, .115, .070), (.088, .120, .076), "red", melt=.002, soft=.010)
    m.both(lambda s: m.slab((.044 * s, .138, .070), (.030, .042, .044), how="cut", soft=.008))
    m.slab((0, .182, .070), (.108, .018, .098), "yellow", melt=.002, soft=.008)
    m.rope([(0, .125, -.055), (0, .165, -.055), (0, .195, -.055)], [.014, .014, .022], "dark", melt=.003)
    m.ball((0, .208, -.055), (.014, .012, .014), how="cut")
    m.ball((0, .138, -.005), (.016, .018, .016), "yellow", melt=.004)
    for z, r in ((-.060, .026), (0, .026), (.066, .034)):
        m.both(lambda s: (m.drum((.044 * s, r, z), (.058 * s, r, z), r, r, "red" if r < .03 else "dark", melt=.001, soft=.004), m.bead((.060 * s, r, z), (.004, .010, .010), "yellow")))
    m.both(lambda s: (m.bead((.013 * s, .102, -.106), (.0055, .008, .004), "eye"), m.bead((.013 * s + .002, .105, -.109), .0022, "shine", sides=6)))
    m.tube([(-.013, .086, -.106), (0, .079, -.107), (.013, .086, -.106)], .0028, "eye", sides=4)
    for x, y, z, r in ((.004, .235, -.050, .016), (.018, .258, -.040, .013)):
        m.ball((x, y, z), r, "white", melt=.012)
    m.roll((0, .20, -.054), (.004, .235, -.050), .008, .010, "white", melt=.004)
    return m


def sock_cat():
    m = clay("sock_cat", {"wool": DENIM, "white": WHITE, "red": RED, "eye": EYE, "button": GOLD, "seam": DARK, "pink": ROSE}, tris=1500)
    m.rope([(0, .050, .010), (0, .115, .006), (0, .170, 0)], [.056, .050, .040], "wool", melt=.012)
    m.ball((0, .205, -.004), (.056, .048, .042), "wool", melt=.016)
    for y in (.070, .105, .140):
        m.slab((0, y, 0), (.2, .016, .2), "white", how="paint", soft=.002)
    m.both(lambda s: (m.roll((.032 * s, .235, 0), (.058 * s, .282, .004), .023, .007, "wool", melt=.008, flat=((0, 0, 1), .5)), m.ball((.059 * s, .283, .004), (.012, .016, .012), "red", how="paint")))
    m.both(lambda s: m.rope([(.040 * s, .140, 0), (.078 * s, .110, -.008), (.090 * s, .070, -.010)], [.018, .016, .019], "wool", melt=.006))
    m.both(lambda s: (m.rope([(.028 * s, .030, -.010), (.038 * s, .024, -.060), (.042 * s, .026, -.090)], [.026, .021, .024], "wool", melt=.010), m.ball((.042 * s, .026, -.095), (.03, .03, .024), "red", how="paint"), m.ball((.090 * s, .066, -.010), .022, "red", how="paint")))
    m.drum((-.022, .212, -.042), (-.022, .212, -.052), .015, .015, "button", melt=.001, soft=.004)
    m.drum((.022, .212, -.042), (.022, .212, -.050), .012, .012, "red", melt=.001, soft=.004)
    for x in (-.022, .022):
        m.both(lambda s: m.bead((x + .004 * s, .212, -.053), .0026, "seam", sides=5))
    m.bead((0, .196, -.046), (.007, .005, .005), "pink")
    m.both(lambda s: m.tube([(0, .190, -.045), (.009 * s, .184, -.045), (.017 * s, .188, -.043)], .0026, "seam", sides=4))
    m.both(lambda s: [m.tube([(.034 * s, .198 + .008 * k, -.036), (.060 * s, .200 + .012 * k, -.040), (.080 * s, .196 + .016 * k, -.034)], .0022, "white", sides=4) for k in (-1, 0)])
    m.rope([(.02, .040, .055), (.07, .040, .080), (.105, .075, .070), (.100, .115, .055)], [.015, .015, .014, .012], "wool", melt=.008)
    m.ball((.100, .115, .055), .020, "white", how="paint")
    m.slice((0, 0, 0), (0, -1, 0))
    return m


# ---- pearls of the sea

def shell():
    m = clay("shell", {"shell": ("f0a79a", "c9736f"), "ridge": ("ffd2c0", "dd9a8c"), "inside": WHITE, "pearl": ("ffffff", "d8d0ea"), "tongue": ROSE, "eye": EYE}, tris=1500, cell=.007)
    m.ball((0, .034, -.010), (.118, .034, .095), "shell", melt=.004)
    m.ball((0, .064, -.012), (.100, .036, .078), "inside", how="cut", melt=.002)
    m.ball((0, .046, .006), (.066, .014, .050), "tongue", melt=.004)
    m.ball((0, .140, .062), (.122, .098, .030), "shell", melt=.004, turn=(20, 0, 0))
    m.ball((0, .134, .034), (.104, .082, .026), "inside", how="cut", melt=.002, turn=(20, 0, 0))
    for k in range(7):
        a = (k - 3) * .36
        x, y = math.sin(a) * .118, math.cos(a) * .096
        m.roll((x * .1, .060, .078), (x, .138 + y, .064 + y * .36 - .02), .013, .015, "ridge", melt=.006)
        m.roll((x * .1, .024, .070), (x, .030, -.012 - math.cos(a) * .092), .010, .013, "ridge", melt=.006)
    m.ball((0, .040, .082), (.030, .024, .022), "ridge", melt=.01)
    m.ball((0, .086, -.008), .033, "pearl", melt=.001)
    m.slice((0, 0, 0), (0, -1, 0))
    return m


def bottle_ship():
    m = clay("bottle_ship", {"hull": WOOD, "sail": WHITE, "red": RED, "sea": TEAL, "foam": WHITE, "cork": ("d8b184", "a97f56"), "stand": DARK}, tris=1300, cell=.006)
    for z in (-.055, .060):
        m.slab((0, .014, z), (.105, .026, .020), "stand", soft=.008)
        m.both(lambda s: m.roll((.036 * s, .02, z), (.050 * s, .046, z), .009, .008, "stand", melt=.005))
    m.ball((0, .076, .010), (.052, .018, .088), "sea", melt=.004)
    for k in range(5):
        m.ball((.022 * math.sin(k * 2.4), .090, -.055 + k * .030), (.018, .006, .010), "foam", melt=.003)
    m.rope([(0, .106, -.040), (0, .098, .006), (0, .108, .056)], [.014, .022, .018], "hull", melt=.006)
    m.slab((0, .128, .010), (.08, .022, .15), how="cut", soft=.004)
    for z, h in ((-.014, .158), (.030, .150)):
        m.roll((0, .10, z), (0, h, z), .0045, .0035, "hull", melt=.002)
        m.ball((0, .134, z - .006), (.027, .017, .007), "sail", melt=.001)
    m.roll((0, .108, -.040), (0, .122, -.066), .004, .003, "hull", melt=.002)
    m.ball((0, .160, -.008), (.004, .006, .012), "red", melt=.001)
    m.drum((0, .102, -.158), (0, .102, -.130), .017, .015, "cork", soft=.004)
    m.ring((0, .102, -.126), .021, .006, "red", melt=.001, turn=(90, 0, 0))
    return m


def starfish():
    m = clay("starfish", {"skin": ("f28a5c", "c95a3c"), "dot": ("ffd2a0", "e6a468"), "eye": EYE, "shine": SPARK, "blush": RED, "sand": ("efe3ae", "cdb786"), "weed": TURF}, tris=1300)
    m.ball((0, .008, .010), (.110, .022, .080), "sand", melt=.01)
    for k in range(5):
        a = math.pi / 2 + k * math.tau / 5
        wave = .05 * math.sin(k * 2.3)
        r = .112 if k else .118
        m.rope([(0, .135, .006), (math.cos(a) * r * .55, .135 + math.sin(a) * r * .55, .0), (math.cos(a + wave * 3) * r, .135 + math.sin(a + wave * 3) * r, -.010)], [.048, .032, .014], "skin", melt=.012, flat=((0, 0, 1), .62))
        for j in (.045, .068, .090):
            m.ball((math.cos(a) * j, .135 + math.sin(a) * j, -.024 + j * .10), (.0095 - j * .03, .0095 - j * .03, .010), "dot", melt=.002)
    m.both(lambda s: (m.bead((.018 * s, .146, -.026), (.009, .012, .006), "eye"), m.bead((.018 * s + .003, .151, -.031), .0034, "shine", sides=6), m.ball((.034 * s, .130, -.026), (.010, .007, .010), "blush", how="paint")))
    m.tube([(-.014, .126, -.029), (0, .117, -.031), (.014, .126, -.029)], .0036, "eye", sides=4)
    m.rope([(-.080, .010, .030), (-.095, .055, .032), (-.080, .095, .030), (-.092, .125, .030)], [.011, .009, .007, .003], "weed", melt=.004)
    m.rope([(-.066, .010, .036), (-.068, .040, .040), (-.056, .070, .040)], [.009, .007, .003], "weed", melt=.004)
    m.slice((0, 0, 0), (0, -1, 0))
    return m


def conch():
    m = clay("conch", {"shell": ("f4d7b0", "cf9f78"), "stripe": ("d98a6a", "a8604a"), "inside": ("f7a6a0", "d3716f"), "white": WHITE}, tris=1400)
    pts = []
    for k in range(20):
        a = k * .82
        r = .060 * (1 - k / 21)
        pts.append((math.cos(a) * r, .085 + k * .0098, math.sin(a) * r, .046 * (1 - k / 21) + .006))
    m.rope([p[:3] for p in pts], [p[3] for p in pts], "shell", melt=.010, per=2)
    m.roll((0, .10, 0), (0, .24, 0), .050, .008, "shell", melt=.012)
    m.rope([(p[0] * 1.42, p[1] + .004, p[2] * 1.42) for p in pts[2:18]], [.012 - .0005 * k for k in range(16)], "stripe", melt=.006, per=2)
    m.rope([(.020, .100, -.020), (.050, .070, -.045), (.040, .025, -.040)], [.052, .046, .014], "shell", melt=.02)
    m.rope([(.040, .118, -.082), (.060, .074, -.094), (.050, .026, -.072)], [.020, .032, .010], "inside", how="cut", melt=.004)
    m.ball((.050, .072, -.080), (.044, .054, .030), "inside", how="paint")
    m.slice((0, 0, 0), (0, -1, 0))
    return m


def seahorse():
    m = clay("seahorse", {"gold": GOLD, "bright": SHINE, "red": RED, "eye": EYE, "shine": SPARK, "stone": ("6fb3c0", "3f8398"), "rock": GREY}, tris=1500)
    m.ball((0, .010, .010), (.070, .026, .060), "rock", melt=.01)
    m.rope([(0, .046, .020), (0, .030, -.016), (0, .058, -.034), (0, .075, -.004), (0, .062, .040), (0, .100, .050), (0, .150, .012), (0, .190, -.004), (0, .222, -.004)],
           [.006, .009, .012, .015, .019, .026, .036, .026, .022], "gold", melt=.004)
    for y, z, r in ((.112, .010, .012), (.135, -.018, .013), (.158, -.022, .012), (.178, -.026, .010)):
        m.ball((0, y, z), (.024, .007, .012), "bright", melt=.004)
    m.ball((0, .238, -.012), (.027, .025, .030), "gold", melt=.012)
    m.rope([(0, .234, -.030), (0, .226, -.062), (0, .224, -.080)], [.016, .010, .014], "gold", melt=.008)
    m.both(lambda s: (m.bead((.024 * s, .243, -.022), (.006, .010, .009), "eye"), m.bead((.0285 * s, .247, -.025), .0035, "shine", sides=6)))
    for k, (y, z) in enumerate(((.274, -.018), (.276, .004), (.262, .022), (.234, .030), (.200, .030))):
        m.roll((0, y - .016, z * .7), (0, y, z), .010, .004, "red", melt=.004)
    m.both(lambda s: m.ball((.036 * s, .150, .026), (.008, .024, .018), "bright", melt=.004, turn=(20, 24 * s, 0)))
    m.ball((0, .205, -.024), (.010, .010, .008), "stone", melt=.001)
    m.slice((0, 0, 0), (0, -1, 0))
    return m


def anchor():
    m = clay("anchor", {"iron": DENIM, "bright": ("a9c6da", "6f93b0"), "rope": ("e8cf96", "b98f58"), "red": RED, "wood": WOOD})
    m.drum((0, 0, .01), (0, .014, .01), .072, .066, "wood", soft=.006)
    m.rope([(0, .045, 0), (0, .13, 0), (0, .205, 0)], [.015, .012, .013], "iron", melt=.006)
    m.rope([(-.100, .100, 0), (-.074, .050, 0), (0, .028, 0), (.074, .050, 0), (.100, .100, 0)], [.008, .014, .017, .014, .008], "iron", melt=.006)
    m.both(lambda s: m.roll((.080 * s, .092, 0), (.108 * s, .118, 0), .020, .004, "iron", melt=.004, flat=((0, 0, 1), .5)))
    m.roll((-.056, .185, 0), (.056, .185, 0), .010, .010, "iron", melt=.004)
    m.both(lambda s: m.ball((.060 * s, .185, 0), .014, "bright", melt=.002))
    m.ring((0, .236, 0), .022, .0065, "bright", melt=.003, turn=(90, 0, 0))
    m.rope([(.012, .250, -.006), (.036, .215, -.020), (.010, .175, -.022), (-.022, .140, -.014), (.004, .105, -.020), (.024, .075, -.022), (-.010, .040, -.030), (-.050, .018, -.030)], .0075, "rope", melt=.002)
    m.both(lambda s: m.ball((.012 * s, .176, -.030), (.014, .009, .006), "red", melt=.002, turn=(0, 0, 20 * s)))
    return m


def mirror():
    m = clay("mirror", {"frame": ("8fd0c8", "559a98"), "glass": ("dff4f2", "a9d4dc"), "shine": SPARK, "pearl": WHITE, "coral": ("f28a7c", "c95a58"), "gold": GOLD}, tris=1200)
    m.drum((0, 0, 0), (0, .014, 0), .050, .044, "gold", soft=.006)
    m.rope([(0, .01, 0), (.006, .045, 0), (-.004, .085, 0), (0, .115, 0)], [.018, .010, .012, .016], "frame", melt=.006)
    m.ball((0, .190, 0), (.074, .086, .016), "frame", melt=.01)
    m.ball((0, .190, -.016), (.058, .070, .008), "glass", how="cut", melt=.001)
    m.ball((0, .190, -.008), (.060, .072, .005), "glass", melt=.0)
    m.ball((-.018, .212, -.012), (.007, .030, .004), "shine", how="paint", turn=(0, 0, -28))
    m.ball((-.002, .222, -.012), (.004, .016, .004), "shine", how="paint", turn=(0, 0, -28))
    for k in range(11):
        a = k * math.tau / 11 + math.pi / 2
        m.ball((math.cos(a) * .072, .190 + math.sin(a) * .084, -.006), .0085, "pearl", melt=.002)
    m.both(lambda s: (m.rope([(.016 * s, .270, 0), (.034 * s, .290, 0), (.030 * s, .312, 0)], [.009, .007, .004], "coral", melt=.006), m.roll((.034 * s, .290, 0), (.052 * s, .300, 0), .006, .003, "coral", melt=.004)))
    m.ball((0, .284, -.004), (.018, .015, .010), "coral", melt=.006)
    m.both(lambda s: m.bead((.030 * s, .150, -.014), .006, "pearl", sides=6))
    return m


def octo_cup():
    m = clay("octo_cup", {"skin": ("d98ac0", "a35c92"), "pale": ("f6c6e2", "cf90b8"), "tea": ("b06a34", "84492a"), "eye": EYE, "shine": SPARK, "blush": RED, "saucer": WHITE, "rim": GOLD}, tris=1900)
    m.ball((0, .008, 0), (.110, .014, .110), "saucer", melt=.002)
    m.ring((0, .014, 0), .104, .005, "rim", melt=.002)
    m.rope([(0, .060, 0), (0, .10, 0), (0, .155, 0)], [.050, .064, .064], "skin", melt=.01)
    m.drum((0, .150, 0), (0, .26, 0), .2, .2, how="cut")
    m.rope([(0, .115, 0), (0, .18, 0)], [.050, .054], how="cut", melt=.001)
    m.drum((0, .09, 0), (0, .136, 0), .058, .058, "tea", melt=.0, soft=.003)
    m.ring((0, .150, 0), .058, .006, "pale", melt=.003)
    for k in range(8):
        a = k * math.tau / 8 + math.pi / 8
        x, _, z = pt(a, 1)
        m.rope([(x * .058, .125, z * .058), (x * .100, .130, z * .100), (x * .104, .080, z * .104), (x * .060, .055, z * .060)], [.009, .010, .009, .009], "skin" if k % 2 else "pale", melt=.005, per=3)
    m.both(lambda s: (m.bead((.018 * s, .098, -.062), (.009, .012, .006), "eye"), m.bead((.018 * s + .003, .103, -.067), .0034, "shine", sides=6), m.ball((.034 * s, .084, -.056), (.010, .007, .012), "blush", how="paint")))
    m.tube([(-.010, .080, -.064), (0, .074, -.064), (.010, .080, -.064)], .003, "eye", sides=4)
    return m


# ---- secrets of the forest

def acorn():
    m = clay("acorn", {"gold": GOLD, "bright": SHINE, "cap": WOOD, "cap2": DARK, "leaf": TURF})
    m.rope([(0, .030, 0), (0, .085, 0), (0, .125, 0)], [.020, .064, .062], "gold", melt=.012)
    m.roll((0, .020, 0), (0, .002, 0), .014, .004, "bright", melt=.008)
    m.ball((-.026, .100, -.050), (.012, .030, .012), "bright", how="paint", turn=(0, 0, 10))
    m.ball((0, .150, 0), (.076, .044, .076), "cap", melt=.002)
    for r, y in ((.070, .152), (.054, .174), (.032, .189)):
        n = max(5, int(r * 170))
        for k in range(n):
            m.ball(pt(k * math.tau / n + r * 40, r, y), (.011, .0085, .011), "cap2" if k % 2 else "cap", melt=.004)
    m.rope([(0, .185, 0), (.006, .225, 0), (.026, .245, 0)], [.012, .009, .011], "cap2", melt=.006)
    m.fin([(.010, .215, 0), (.040, .245, -.030), (.075, .235, -.040), (.105, .250, -.030), (.095, .220, -.010), (.060, .205, 0)], "leaf", thick=.006)
    m.fin([(.004, .215, 0), (-.030, .235, -.014), (-.070, .250, -.010), (-.055, .225, .006), (-.028, .210, .010)], "leaf", thick=.006)
    return m


def glasses():
    m = clay("glasses", {"brass": BRASS, "glass": ("d6ecd0", "9cc7a4"), "shine": SPARK, "wood": WOOD, "bark": DARK, "moss": LEAF, "feather": GINGER}, tris=1200)
    m.drum((0, 0, .015), (0, .060, .015), .070, .064, "bark", soft=.008)
    m.drum((0, .054, .015), (0, .066, .015), .058, .058, "wood", melt=.001, soft=.004)
    m.ring((0, .064, .015), .030, .004, "bark", melt=.001)
    m.ball((-.050, .030, -.040), (.030, .030, .022), "moss", melt=.01)
    m.both(lambda s: (m.ring((.049 * s, .130, -.030), .040, .0085, "brass", melt=.003, turn=(82, 0, 0)), m.ball((.049 * s, .130, -.030), (.038, .038, .005), "glass", melt=.0), m.ball((.049 * s - .012, .142, -.036), (.006, .016, .005), "shine", how="paint", turn=(0, 0, -30))))
    m.rope([(-.012, .138, -.034), (0, .148, -.036), (.012, .138, -.034)], .007, "brass", melt=.004)
    m.both(lambda s: m.rope([(.088 * s, .134, -.026), (.090 * s, .138, .030), (.084 * s, .110, .070), (.078 * s, .080, .070)], [.007, .006, .006, .007], "brass", melt=.003))
    m.both(lambda s: m.roll((.070 * s, .166, -.026), (.094 * s, .200, -.020), .012, .003, "feather", melt=.004, flat=((0, 0, 1), .5)))
    m.roll((0, .066, -.016), (0, .125, -.030), .008, .006, "wood", melt=.004)
    m.slice((0, 0, 0), (0, -1, 0))
    return m


def lantern():
    m = clay("lantern", {"brass": BRASS, "leaf": TURF, "leaf2": LEAF, "wood": DARK, "petal": ("cfa8ec", "9678c4"), "pink": ROSE}, tris=1100)
    m.drum((0, 0, 0), (0, .018, 0), .056, .050, "wood", soft=.007)
    m.drum((0, .018, 0), (0, .032, 0), .046, .042, "brass", melt=.002, soft=.005)
    for k in range(4):
        x, _, z = pt(k * math.tau / 4 + .78, 1)
        m.rope([(x * .042, .030, z * .042), (x * .056, .090, z * .056), (x * .040, .150, z * .040)], .0055, "brass", melt=.003)
    for k in range(6):
        x, _, z = pt(k * math.tau / 6, 1)
        m.rope([(0, .195, 0), (x * .040, .175, z * .040), (x * .074, .135, z * .074), (x * .086, .128, z * .086)], [.020, .024, .018, .005], "petal", melt=.005)
    m.ball((0, .200, 0), (.022, .016, .022), "leaf", melt=.006)
    m.rope([(0, .205, 0), (.004, .240, 0), (.034, .262, 0), (.056, .240, 0)], [.007, .006, .005, .008], "leaf2", melt=.004)
    m.fin([(.012, .212, 0), (-.020, .235, -.012), (-.058, .232, -.006), (-.030, .216, .010)], "leaf2", thick=.005)
    m.both(lambda s: m.ball((.044 * s, .020, -.036), (.012, .012, .012), "pink", melt=.002))
    return m


def hedgehog():
    m = clay("hedgehog", {"cone": WOOD, "tip": ("d8b184", "a97f56"), "face": ("f0d2a4", "c99e6c"), "eye": EYE, "shine": SPARK, "leaf": LEAF, "red": RED, "dark": DARK}, tris=1900)
    m.rope([(0, .070, .070), (0, .080, .010), (0, .070, -.045)], [.040, .066, .046], "cone", melt=.012)
    for j in range(7):
        z = .100 - j * .025
        r = .068 * math.sqrt(max(.10, 1 - ((z - .012) / .115) ** 2))
        n = 9
        for k in range(n):
            a = math.pi * (-.12 + 1.24 * (k + .5 * (j % 2)) / (n - 1))
            x, y = math.cos(a) * r, .076 + math.sin(a) * r
            m.roll((x * .8, .076 + (y - .076) * .8, z), (x * 1.24, .076 + (y - .076) * 1.24, z + .024), .014, .005, "cone" if (j + k) % 3 else "tip", melt=.003)
    m.ball((0, .066, -.072), (.040, .038, .034), "face", melt=.012)
    m.roll((0, .060, -.090), (0, .056, -.128), .022, .010, "face", melt=.012)
    m.bead((0, .060, -.138), (.010, .009, .009), "eye")
    m.both(lambda s: (m.bead((.022 * s, .078, -.099), (.007, .009, .006), "eye"), m.bead((.022 * s + .003, .082, -.104), .003, "shine", sides=6), m.ball((.036 * s, .098, -.066), (.014, .014, .008), "face", melt=.006)))
    m.both(lambda s: [m.ball((.034 * s, .016, z), (.017, .018, .022), "face", melt=.008) for z in (-.050, .045)])
    m.fin([(-.010, .150, .010), (-.050, .175, -.020), (-.085, .165, -.030), (-.060, .150, .006)], "leaf", thick=.005)
    m.ball((.020, .162, .000), .018, "red", melt=.002)
    m.roll((.020, .175, 0), (.024, .192, .002), .003, .003, "dark", melt=.002)
    m.slice((0, 0, 0), (0, -1, 0))
    return m


def mushroom():
    m = clay("mushroom", {"cap": RED, "dot": WHITE, "stem": CREAM, "door": TURF, "window": ("ffe27a", "e0a83a"), "wood": DARK, "moss": LEAF, "snail": GINGER}, tris=1600)
    m.ball((0, .006, 0), (.105, .022, .090), "moss", melt=.008)
    m.rope([(0, .015, 0), (0, .070, 0), (0, .130, 0)], [.062, .050, .044], "stem", melt=.01)
    m.ball((0, .150, 0), (.116, .076, .112), "cap", melt=.004)
    m.ball((0, .100, 0), (.102, .044, .098), "stem", how="cut", melt=.006)
    m.rope([(0, .10, 0), (0, .145, 0)], [.044, .050], "stem", melt=.010)
    m.ball((0, .094, 0), (.098, .040, .094), "stem", how="paint")
    for a, u, r in ((-1.4, .5, .021), (-2.3, .15, .018), (-.6, .2, .020), (.7, .5, .020), (1.7, .2, .022), (2.7, .55, .018), (0, 1.35, .022)):
        x, z = math.cos(a) * math.cos(u) * .114, math.sin(a) * math.cos(u) * .110
        m.ball((x, .150 + math.sin(u) * .074, z), (r, r * .6, r), "dot", melt=.001, turn=(0, 0, 0))
    m.ball((0, .046, -.055), (.022, .036, .012), "door", melt=.001)
    m.bead((.011, .044, -.069), .0035, "window", sides=6)
    m.ball((-.040, .086, -.034), (.012, .013, .010), "window", melt=.001)
    m.roll((.050, .195, .020), (.054, .245, .022), .013, .011, "wood", melt=.004)
    m.roll((.054, .243, .022), (.054, .252, .022), .016, .015, "wood", melt=.002)
    m.rope([(.060, .024, -.060), (.075, .026, -.075), (.082, .034, -.086)], [.008, .008, .007], "stem", melt=.003)
    m.ring((.064, .040, -.060), .009, .0075, "snail", melt=.003, turn=(90, 50, 0))
    m.slice((0, 0, 0), (0, -1, 0))
    return m


def amber():
    m = clay("amber", {"amber": ("f5a53a", "c8701f"), "light": ("ffd27a", "eba040"), "ant": EYE, "wood": DARK, "brass": BRASS}, tris=1000)
    m.drum((0, 0, 0), (0, .016, 0), .064, .056, "wood", soft=.006)
    for k in range(3):
        x, _, z = pt(k * math.tau / 3 + math.pi / 2, 1)
        m.rope([(x * .030, .014, z * .030), (x * .058, .040, z * .058), (x * .062, .078, z * .062)], [.007, .006, .005], "brass", melt=.004)
    m.rope([(0, .080, 0), (.006, .130, 0), (-.004, .195, .004)], [.058, .072, .034], "amber", melt=.02)
    m.ball((-.018, .150, -.050), (.046, .062, .034), "light", how="paint")
    m.ball((-.034, .185, -.030), (.008, .020, .010), "light", melt=.004)
    m.bead((-.016, .118, -.074), (.016, .020, .008), "ant")
    m.bead((-.014, .143, -.077), (.009, .011, .007), "ant")
    m.bead((-.012, .163, -.074), (.013, .012, .008), "ant")
    m.both(lambda s: [m.tube([(-.014, .143 - .004 * k, -.079), (-.014 + .020 * s, .150 - .014 * k, -.081), (-.014 + .028 * s, .138 - .018 * k, -.076)], .0022, "ant", sides=4) for k in range(3)])
    m.both(lambda s: m.tube([(-.012, .172, -.076), (-.012 + .010 * s, .184, -.075), (-.012 + .018 * s, .188, -.070)], .0020, "ant", sides=4))
    m.both(lambda s: m.bead((-.012 + .005 * s, .165, -.081), .0032, "light", sides=6))
    return m


def flute():
    m = clay("flute", {"wood": WOOD, "bark": DARK, "pale": ("d8b184", "a97f56"), "leaf": LEAF, "leaf2": TURF, "red": RED, "stone": GREY}, tris=1000)
    m.ball((0, .016, .01), (.066, .026, .050), "stone", melt=.008)
    m.ball((.030, .034, -.010), (.030, .014, .024), "leaf", melt=.006)
    a, b = (-.030, .028, .006), (.045, .285, -.006)
    d = [b[i] - a[i] for i in range(3)]
    m.rope([a, tuple(a[i] + d[i] * .5 + (.004, 0, 0)[i] for i in range(3)), b], [.021, .018, .020], "wood", melt=.004)
    m.ball(b, (.022, .012, .020), "pale", how="paint")
    m.ball((b[0] + .002, b[1] + .008, b[2]), (.012, .016, .012), "bark", how="cut")
    for k in range(5):
        t = .30 + k * .115
        m.ball((a[0] + d[0] * t - .005, a[1] + d[1] * t + .002, a[2] + d[2] * t - .019), (.0075, .0075, .008), "bark", how="cut", melt=.001)
    for t in (.18, .84):
        m.ring(tuple(a[i] + d[i] * t for i in range(3)), .019, .006, "red", melt=.002, turn=(0, 0, -16))
    m.rope([(.018, .200, .010), (.050, .205, .020), (.066, .222, .020)], [.008, .006, .004], "wood", melt=.006)
    m.fin([(.064, .220, .020), (.080, .250, .014), (.112, .262, .012), (.105, .232, .018), (.085, .216, .022)], "leaf2", thick=.005)
    m.fin([(.050, .206, .020), (.078, .200, .026), (.100, .180, .026), (.074, .184, .024)], "leaf", thick=.005)
    m.slice((0, 0, 0), (0, -1, 0))
    return m


def snail_clock():
    m = clay("snail_clock", {"skin": ("e8cf96", "b98f58"), "shell": BRASS, "dial": WHITE, "hand": DARK, "red": RED, "eye": EYE, "shine": SPARK, "leaf": LEAF}, tris=1500)
    m.rope([(0, .018, .105), (0, .022, .030), (0, .026, -.050), (0, .060, -.090), (0, .100, -.100)], [.007, .024, .026, .023, .026], "skin", melt=.008)
    m.drum((-.026, .112, .012), (.026, .112, .012), .078, .078, "shell", melt=.004, soft=.014)
    m.both(lambda s: (m.drum((.027 * s, .112, .012), (.033 * s, .112, .012), .064, .064, "dial", melt=.0, soft=.002), m.ring((.028 * s, .112, .012), .066, .007, "shell", melt=.001, turn=(0, 0, 90))))
    for k in range(12):
        a = k * math.tau / 12
        big = k % 3 == 0
        m.both(lambda s: m.bead((.034 * s, .112 + math.cos(a) * .053, .012 + math.sin(a) * .053), (.003, .006 if big else .0035, .006 if big else .0035), "red" if big else "hand", sides=6))
    m.both(lambda s: (m.roll((.036 * s, .112, .012), (.036 * s, .148, .002), .0036, .0024, "hand", melt=.001), m.roll((.036 * s, .112, .012), (.036 * s, .104, .038), .0040, .0030, "hand", melt=.001), m.bead((.037 * s, .112, .012), (.004, .007, .007), "red")))
    m.roll((0, .185, .012), (0, .206, .012), .010, .012, "shell", melt=.004)
    m.ring((0, .222, .012), .016, .0055, "shell", melt=.002, turn=(0, 40, 90))
    m.both(lambda s: (m.rope([(.012 * s, .118, -.104), (.022 * s, .145, -.108), (.024 * s, .160, -.110)], [.008, .0055, .006], "skin", melt=.004), m.bead((.025 * s, .168, -.113), (.010, .011, .010), "eye"), m.bead((.028 * s, .172, -.121), .0035, "shine", sides=6)))
    m.tube([(-.012, .094, -.124), (0, .088, -.127), (.012, .094, -.124)], .003, "eye", sides=4)
    m.fin([(.02, .004, .06), (.09, .006, .05), (.13, .008, .09), (.08, .006, .11)], "leaf", thick=.006)
    m.slice((0, 0, 0), (0, -1, 0))
    return m


MODELS = {"find_" + f.__name__: f for f in (cup, comb, ring, sceptre, bell, cushion, crown, king, star_jar, planet, moon, comet, sock, teapot, egg, black_hole,
                                             horse, robot, top, teddy, jack, duck, engine, sock_cat, shell, bottle_ship, starfish, conch, seahorse, anchor, mirror, octo_cup,
                                             acorn, glasses, lantern, hedgehog, mushroom, amber, flute, snail_clock)}
