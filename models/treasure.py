"""The tools of the treasure hunt (scripts/treasure/): the spade, the chest, the signs in the
grass, and what one digs up in a wrong place. The forty treasures are in treasure_finds.py."""
import math

import numpy as np

from clay import Model

WOOD = ("a8734c", "744a30")
WOOD2 = ("8f5d3d", "633f2a")
DARK = ("5a3a2c", "43291f")
GOLD = ("f2c94c", "bd8a2a")
SHINE = ("fff0b0", "e0b050")
IRON = ("a9b4b8", "6f7d86")
RED = ("da2c38", "a31f33")
WHITE = ("fffbe2", "d9cda6")
SOIL = ("6d4632", "482c20")
EYE = ("2b1a14", "1a0f0b")


def spade():
    """Stands on the tip of its blade; its front (the hollow) is toward +z; the T of the handle is 0.66 up."""
    m = Model("treasure_spade", cell=0.0075, tris=900, paints={"iron": IRON, "edge": ("dfe6e2", "9fb0b2"), "wood": WOOD, "red": RED, "gold": GOLD})
    m.slab((0, .115, 0), (.155, .20, .020), "iron", melt=.004, soft=.010)
    m.ball((0, .035, 0), (.078, .055, .011), "iron", melt=.02)
    m.ball((0, .12, .045), (.052, .10, .040), how="cut", melt=.01)
    m.ball((0, -.004, 0), (.09, .030, .03), "edge", how="paint")
    m.both(lambda s: m.roll((.028 * s, .214, 0), (.080 * s, .210, 0), .0125, .0115, "iron", melt=.008))
    m.roll((0, .17, -.006), (0, .27, 0), .016, .021, "iron", melt=.015)
    m.rope([(0, .25, 0), (.004, .38, .003), (-.003, .52, 0), (0, .655, 0)], [.0165, .0145, .0145, .016], "wood", melt=.004)
    m.drum((0, .272, 0), (0, .288, 0), .0225, .0225, "gold", melt=.002, soft=.004)
    m.drum((0, .575, 0), (0, .615, 0), .0205, .0205, "red", melt=.003, soft=.006)
    m.rope([(-.066, .655, 0), (-.03, .662, 0), (.03, .662, 0), (.066, .655, 0)], [.016, .0145, .0145, .016], "wood", melt=.012)
    m.both(lambda s: m.ball((.068 * s, .655, 0), .0185, "red", melt=.004))
    return m


def chest_base():
    """The box: 0.46 wide, 0.30 deep, 0.22 high, open above, heaped with coins. Its front is toward -z."""
    m = Model("treasure_chest", cell=0.0085, tris=3000, paints={"wood": WOOD, "wood2": WOOD2, "iron": GOLD, "dark": DARK, "coins": GOLD, "bright": SHINE, "gem": RED, "gem2": ("6fb3c0", "3f8398")})
    m.slab((0, .114, 0), (.440, .204, .286), "wood", melt=.001, soft=.022)
    m.slab((0, .114, 0), (.50, .066, .36), "wood2", how="paint", soft=.004)
    for y in (.081, .147):
        for z in (-.146, .146):
            m.roll((-.25, y, z), (.25, y, z), .0085, .0085, "dark", how="cut", melt=.003)
        m.both(lambda s: m.roll((.222 * s, y, -.2), (.222 * s, y, .2), .0085, .0085, "dark", how="cut", melt=.003))
    m.slab((0, .20, 0), (.375, .26, .222), how="cut", soft=.02)
    m.both(lambda s: m.slab((.158 * s, .108, 0), (.040, .222, .306), "iron", melt=.001, soft=.008))
    m.both(lambda s: m.slab((.158 * s, .108, 0), (.042, .3, .4), "iron", how="paint", soft=.003))
    m.slab((0, .185, 0), (.342, .24, .214), how="cut", soft=.02)
    m.both(lambda s: [m.slab((.205 * s, .026, .130 * z), (.056, .052, .052), "iron", melt=.004, soft=.016) for z in (-1, 1)])
    m.both(lambda s: m.rope([(.232 * s, .150, -.052), (.262 * s, .118, -.036), (.262 * s, .118, .036), (.232 * s, .150, .052)], [.010, .011, .011, .010], "iron", melt=.004))
    for x, y in ((-.158, .05), (-.158, .165), (.158, .05), (.158, .165)):
        m.bead((x, y, -.154), (.010, .010, .006), "bright", sides=8)
    m.slab((0, .172, -.150), (.090, .088, .020), "iron", melt=.003, soft=.010)
    m.bead((0, .180, -.161), (.013, .013, .004), "dark", sides=10)
    m.roll((0, .176, -.163), (0, .152, -.163), .0045, .007, "dark", melt=.001)
    m.ball((0, .10, 0), (.170, .070, .105), "coins", melt=.01)
    m.ball((-.05, .150, .01), (.10, .040, .075), "coins", melt=.03)
    for k in range(15):
        a = k * 2.399
        r = .030 + .0098 * k
        x, z = math.cos(a) * r, math.sin(a) * min(r, .092) * .9
        m.drum((x, .150 + .026 * (1 - r / .18), z), (x + .012 * math.cos(a * 3), .160 + .030 * (1 - r / .18), z + .008 * math.sin(a * 5)), .026, .026, "bright" if k % 3 == 0 else "coins", melt=.001, soft=.003)
    m.ball((.085, .185, -.045), (.020, .024, .020), "gem", melt=.001)
    m.ball((-.10, .178, .035), (.018, .020, .018), "gem2", melt=.001)
    return m


def barrel(m, half, deep, high, paint, x=0.0, how="add"):
    """Half a barrel lying along x: the shape of a lid."""
    def far(p):
        r = np.sqrt(((p[:, 2] + .146) / deep) ** 2 + ((p[:, 1] - .006) / high) ** 2)
        return np.maximum((r - 1.0) * high, np.abs(p[:, 0] - x) - half)
    m.shape(far, (x - half, -.12, -.146 - deep), (x + half, high + .006, -.146 + deep), paint, melt=.002, how=how)


def chest_lid():
    """The lid: its hinge is at (0, 0, 0), and it reaches 0.30 toward -z."""
    m = Model("treasure_chest_lid", cell=0.0085, tris=2200, paints={"wood": WOOD, "wood2": WOOD2, "iron": GOLD, "dark": DARK, "bright": SHINE, "ear": RED})
    barrel(m, .222, .147, .118, "wood")
    for k in (1, 3):
        a = math.pi * k / 5
        z, y = -.146 - math.cos(a) * .147, .006 + math.sin(a) * .118
        z2, y2 = -.146 - math.cos(a + math.pi / 5) * .147, .006 + math.sin(a + math.pi / 5) * .118
        m.slab((0, (y + y2) / 2, (z + z2) / 2), (.50, .070, .088), "wood2", how="paint", soft=.004, turn=(math.degrees(math.atan2(y - y2, z2 - z)), 0, 0))
    for k in range(1, 5):
        a = math.pi * k / 5
        m.roll((-.25, .006 + math.sin(a) * .119, -.146 - math.cos(a) * .148), (.25, .006 + math.sin(a) * .119, -.146 - math.cos(a) * .148), .0080, .0080, "dark", how="cut", melt=.003)
    m.both(lambda s: barrel(m, .021, .156, .127, "iron", s * .158))
    m.both(lambda s: m.slab((.158 * s, .06, -.146), (.044, .3, .4), "iron", how="paint", soft=.003))
    barrel(m, .195, .114, .090, "dark", how="cut")
    m.slab((0, -.10, -.146), (.6, .212, .5), how="cut", soft=.004)

    def band(s):
        for k in (2, 4, 6):
            a = math.pi * k / 8
            m.bead((.158 * s, .006 + .128 * math.sin(a), -.146 - .157 * math.cos(a)), .010, "bright", sides=8)
        # Two ears, so that one knows whose chest it was.
        m.roll((.062 * s, .108, -.232), (.088 * s, .178, -.236), .044, .006, "iron", melt=.012, flat=((0, 0, 1), .40))
        m.roll((.065 * s, .118, -.251), (.084 * s, .162, -.247), .023, .003, "ear", melt=.001, flat=((0, 0, 1), .35))
    m.both(band)
    m.slab((0, .012, -.296), (.070, .056, .018), "iron", melt=.004, soft=.012)
    return m


def heap():
    """Soil beside the hole, 0.5 wide, with a clod or two."""
    m = Model("treasure_heap", cell=0.013, tris=900, paints={"soil": SOIL, "light": ("86593f", "5b3a29"), "stone": ("d2cba6", "a39c7d"), "grass": ("87c38f", "549971")})
    m.ball((0, .02, 0), (.24, .13, .20), "soil", melt=.02)
    m.ball((.10, .02, .07), (.16, .09, .13), "light", melt=.03)
    m.ball((-.10, .03, -.05), (.13, .12, .12), "soil", melt=.03)
    for x, y, z, r, p in ((.16, .10, .02, .040, "soil"), (-.15, .06, .13, .035, "light"), (.02, .15, .03, .045, "light"), (.26, .02, -.05, .030, "soil"), (-.27, .015, .02, .028, "light"), (.05, .02, .24, .026, "soil"), (-.05, .12, .10, .028, "stone"), (.20, .05, .12, .022, "stone")):
        m.ball((x, y, z), (r, r * .8, r * .9), p, melt=.008, turn=(20, k_turn(x), 10))
    m.ball((-.02, .135, -.09), (.07, .018, .05), "grass", melt=.004, turn=(-35, 0, 12))
    m.slice((0, -.03, 0), (0, -1, 0))
    return m


def k_turn(x):
    return x * 900.0


def sign_twigs():
    """Two white birch branches that stand crossed like an X, higher than her knees, tied with a big red ribbon."""
    m = Model("treasure_twigs", cell=0.012, tris=1500, paints={"bark": ("fbf4dc", "cdbf9c"), "mark": DARK, "red": RED, "leaf": ("8fcf6a", "549a52"), "soil": SOIL})
    for s in (-1, 1):
        z = .030 * s
        low, high = (-.30 * s, -.03, z), (.33 * s, .92, z * .8)
        m.rope([low, (-.10 * s, .26, z), (.09 * s, .56, z), high], [.041, .038, .034, .024], "bark", melt=.004)
        for t in (.16, .30, .62, .76, .90):
            x, y = low[0] + (high[0] - low[0]) * t, low[1] + (high[1] - low[1]) * t
            m.ball((x + .02 * math.sin(t * 40), y, z + .034 * s), (.026, .010, .016), "mark", how="paint")
            m.ball((x - .02 * math.sin(t * 30), y + .03, z - .034 * s), (.022, .009, .016), "mark", how="paint")
        # A side twig with leaves.
        m.roll((.20 * s, .72, z), (.36 * s, .76, z + .03 * s), .015, .008, "bark", melt=.01)
        for (x, y, turn) in ((.322, .905, 62), (.318, .895, 118), (.345, .757, 30), (.350, .755, -25), (.262, .800, 150)):
            c, d = math.cos(math.radians(turn)), math.sin(math.radians(turn))
            m.fin([(x * s, y, z), ((x + .055 * c - .034 * d) * s, y + .055 * d + .034 * c, z + .02), ((x + .125 * c) * s, y + .125 * d, z + .01), ((x + .055 * c + .034 * d) * s, y + .055 * d - .034 * c, z - .01)], "leaf", thick=.007)
        m.ball((-.29 * s, .0, z), (.075, .035, .065), "soil", melt=.01)
    # The ribbon round the crossing, its bow and its two tails.
    m.ball((0, .425, 0), (.088, .066, .088), "red", melt=.004)
    for s in (-1, 1):
        for z in (-1, 1):
            m.ball((.105 * s, .475, .075 * z), (.080, .048, .024), "red", melt=.010, turn=(0, 0, 28 * s))
            m.fin([(.01 * s, .43, .085 * z), (.055 * s, .42, .090 * z), (.115 * s, .20, .105 * z), (.075 * s, .225, .105 * z), (.045 * s, .185, .100 * z)], "red", thick=.009)
        m.ball((0, .445, .088 * s), (.034, .034, .024), "red", melt=.004)
    return m


def sign_stones():
    """White stones on top of one another as high as her waist, a red paw painted on the biggest, small ones round them."""
    m = Model("treasure_stones", cell=0.014, tris=1500, paints={"stone": ("fffaea", "cfc4a4"), "grey": ("ddd5b8", "a89f84"), "red": RED, "moss": ("8fbf6a", "5a8f50")})
    m.ball((0, .080, 0), (.250, .118, .215), "grey", melt=.002, turn=(0, 20, 3))
    m.ball((.012, .285, 0), (.205, .125, .170), "stone", melt=.002, turn=(0, -15, -4))
    m.ball((-.020, .475, .006), (.145, .080, .125), "grey", melt=.002, turn=(0, 40, 6))
    m.ball((.016, .605, 0), (.108, .066, .096), "stone", melt=.002, turn=(0, 10, -8))
    m.ball((-.006, .705, .004), (.062, .046, .058), "grey", melt=.002, turn=(0, 70, 5))
    for s in (-1, 1):
        m.ball((.012, .262, .165 * s), (.062, .045, .040), "red", how="paint")
        for x, y in ((-.072, .312), (-.027, .342), (.050, .342), (.096, .312)):
            m.ball((x, y, .155 * s), (.021, .027, .050), "red", how="paint")
    m.ball((-.10, .170, .10), (.085, .030, .060), "moss", how="paint")
    for k in range(8):
        a = k * math.tau / 8 + .15 * math.sin(k * 7)
        r = .390 + .022 * math.sin(k * 5)
        s = .064 + .015 * math.sin(k * 3.3)
        m.ball((math.cos(a) * r, .030, math.sin(a) * r), (s, s * .72, s * .86), "stone" if k % 3 else "grey", melt=.002, turn=(6, k * 50, 4))
    return m


def sign_flowers():
    """A tuft of big sky blue flowers with yellow hearts on tall stems, of a kind that grows nowhere else."""
    m = Model("treasure_flowers", cell=0.012, tris=2300, paints={"leaf": ("6fb45c", "417f4a"), "blue": ("58b8f0", "2f7fc4"), "pale": ("a8defa", "62a8d8"), "heart": ("ffd23f", "d1932f"), "dot": ("e07a2c", "b0561c")})
    m.ball((0, .0, 0), (.24, .050, .22), "leaf", melt=.02)
    heads = [(0, .92, .02, .200, 0), (.26, .62, .10, .180, 1), (-.27, .64, .08, .185, 2), (.02, .50, .28, .170, 3), (.10, .56, -.27, .180, 4), (-.18, .40, -.20, .150, 5)]
    for x, h, z, r, k in heads:
        out = math.hypot(x, z) + .001
        lean = (x / out * 1.5, z / out * 1.5) if out > .03 else (.0, .25)
        m.tube([(x * .25, 0, z * .25), (x * .55, h * .55, z * .55), (x, h, z)], .017, "leaf", sides=5, per=3)
        # The flower looks up and out: two directions that lie in it, one that it looks along.
        n = np.array([lean[0], 1.0, lean[1]]); n /= np.linalg.norm(n)
        u = np.cross(n, [0.0, 0.0, 1.0]); u /= np.linalg.norm(u)
        v = np.cross(n, u)
        top = np.array([x, h, z])
        for j in range(7):
            b = j * math.tau / 7 + k
            d, e = u * math.cos(b) + v * math.sin(b), -u * math.sin(b) + v * math.cos(b)
            tip = top + d * r - n * r * .16
            m.fin([tuple(top + d * r * .18 + n * .006), tuple(top + d * r * .62 + e * r * .40 + n * .012), tuple(tip + e * r * .24), tuple(tip - e * r * .24), tuple(top + d * r * .62 - e * r * .40 + n * .012)], "blue" if j % 3 else "pale", thick=.012)
        m.ball(tuple(top + n * .014), (r * .34, r * .24, r * .34), "heart", melt=.001)
        m.ball(tuple(top + n * (.014 + r * .24)), (r * .13, r * .08, r * .13), "dot", how="paint")
    for k in range(9):
        a = k * math.tau / 9 + .3
        r = .30 + .05 * math.sin(k * 3)
        c, d = math.cos(a), math.sin(a)
        m.fin([(c * .05, .02, d * .05), (c * r * .55 - d * .045, .17, d * r * .55 + c * .045), (c * r, .13, d * r), (c * r * .55 + d * .045, .17, d * r * .55 - c * .045)], "leaf", thick=.007)
    return m


def worm():
    m = Model("treasure_worm", cell=0.006, tris=800, paints={"pink": ("f0a08e", "cc7268"), "band": ("ffc7b0", "e09a86"), "eye": EYE, "shine": ("ffffff", "ffffff"), "red": RED})
    m.rope([(0, -.02, .02), (.012, .05, .01), (-.012, .12, .015), (-.02, .18, 0), (0, .225, -.025)], [.026, .028, .027, .029, .033], "pink", melt=.006)
    for y, x, z in ((.045, .010, .010), (.085, .002, .012), (.125, -.013, .013)):
        m.ring((x, y, z), .020, .010, "band", melt=.004)
    m.ball((0, .236, -.03), (.036, .034, .036), "pink", melt=.01)
    m.both(lambda s: (m.bead((.016 * s, .246, -.060), (.009, .012, .006), "eye"), m.bead((.016 * s + .003, .251, -.065), .003, "shine", sides=6)))
    # It wears a small bow: it was on its way to a party.
    m.both(lambda s: m.ball((.022 * s, .192, -.030), (.018, .013, .009), "red", melt=.002, turn=(0, 0, 18 * s)))
    m.bead((0, .192, -.034), (.008, .009, .008), "red", sides=8)
    return m


def boot():
    m = Model("treasure_boot", cell=0.0085, tris=1000, paints={"leather": ("7a5340", "573a2d"), "sole": DARK, "lace": WHITE, "patch": RED, "inside": ("43291f", "2e1c15"), "grass": ("87c38f", "549971")})
    m.rope([(0, .24, .055), (0, .15, .050), (0, .075, .035)], [.062, .056, .058], "leather", melt=.01)
    m.rope([(0, .062, .05), (0, .058, -.04), (0, .050, -.115)], [.056, .052, .050], "leather", melt=.03)
    m.ball((0, .066, -.13), (.055, .046, .052), "leather", melt=.02)
    m.slab((0, .012, -.030), (.112, .026, .262), "sole", melt=.004, soft=.012)
    m.ring((0, .272, .055), .054, .013, "leather", melt=.006)
    m.ball((0, .30, .055), (.045, .07, .045), "inside", how="cut")
    for k in range(4):
        m.tube([(-.026, .105 + k * .036, -.028 + k * .013), (0, .117 + k * .036, -.040 + k * .014), (.026, .105 + k * .036, -.028 + k * .013)], .005, "lace", sides=5)
    m.ball((.055, .10, .03), (.012, .026, .026), "patch", how="paint")
    m.slab((0, .043, -.165), (.15, .022, .085), "inside", how="cut", turn=(12, 0, 0))   # (the toe is open: it laughs)
    m.fin([(.01, .27, .055), (.03, .36, .05), (.07, .40, .04), (.035, .33, .06)], "grass", thick=.004)
    m.fin([(-.02, .27, .055), (-.04, .34, .06), (-.075, .36, .08), (-.035, .31, .05)], "grass", thick=.004)
    return m


def potato():
    m = Model("treasure_potato", cell=0.008, tris=700, paints={"skin": ("d9a866", "a87843"), "spot": ("a87843", "7c5530"), "leaf": ("6fa765", "487d50"), "eye": EYE, "shine": ("ffffff", "ffffff"), "blush": ("ee8a8a", "c9606a")})
    m.ball((0, .105, 0), (.088, .100, .080), "skin", melt=.02)
    m.ball((.020, .165, .005), (.066, .062, .062), "skin", melt=.04)
    for a in ((.07, .07, -.03), (-.075, .12, .02), (.03, .20, .045), (-.03, .05, .06)):
        m.ball(a, (.016, .012, .016), "spot", how="paint")
    m.both(lambda s: (m.bead((.028 * s + .008, .150, -.074), (.010, .013, .006), "eye"), m.bead((.028 * s + .012, .156, -.079), .0036, "shine", sides=6), m.ball((.048 * s + .006, .128, -.070), (.016, .011, .02), "blush", how="paint")))
    m.tube([(-.006, .126, -.081), (.008, .120, -.082), (.022, .126, -.081)], .004, "eye", sides=5)
    for k in range(3):
        a = k * 2.1
        m.fin([(.02, .22, 0), (.02 + .04 * math.cos(a), .27, .04 * math.sin(a)), (.02 + .075 * math.cos(a), .275, .075 * math.sin(a)), (.02 + .035 * math.cos(a + .5), .245, .035 * math.sin(a + .5))], "leaf", thick=.005)
    return m


def mole():
    """Myyrä, who was asleep: bones body, head, arm_l, arm_r (its paw points). It comes up to its waist."""
    m = Model("treasure_mole", cell=0.0095, tris=2000, tie=0.02, paints={"fur": ("57505f", "3b3546"), "belly": ("8f8595", "675d70"), "pink": ("f4b0a4", "d98982"), "eye": EYE, "shine": ("ffffff", "ffffff"), "cap": ("fffbe2", "d9cda6"), "stripe": ("6f93b0", "4a6c88"), "claw": ("fffbe8", "d8cba6")})
    m.bone("body", None, (0, .02, 0))
    m.bone("head", "body", (0, .23, -.02))
    m.rope([(0, -.03, .02), (0, .10, .015), (0, .20, 0)], [.125, .128, .105], "fur", "body", .02)
    m.ball((0, .11, -.085), (.080, .10, .06), "belly", "body", how="paint")
    m.ball((0, .285, -.015), (.108, .092, .100), "fur", "head", .04)
    m.roll((0, .268, -.075), (0, .262, -.165), .055, .030, "fur", "head", .035)
    m.ball((0, .264, -.190), (.030, .025, .024), "pink", "head", .006)
    m.both(lambda s: m.ball((.052 * s, .240, -.105), (.035, .026, .030), "belly", "head", .015))
    m.both(lambda s: (m.bead((.043 * s, .312, -.106), (.0105, .0085, .007), "eye", "head"), m.bead((.043 * s + .003, .315, -.112), .003, "shine", "head", sides=6)))
    # Brows that are cross, only a little.
    m.both(lambda s: m.roll((.070 * s, .340, -.092), (.026 * s, .324, -.112), .008, .007, "eye", "head", melt=.002))
    m.both(lambda s: m.tube([(.040 * s, .250, -.150), (.10 * s, .262, -.170), (.145 * s, .250, -.165)], .003, "claw", "head", sides=4))
    # A nightcap with a tassel.
    m.ring((0, .345, .005), .078, .020, "cap", "head", melt=.004, turn=(-8, 0, 0))
    m.rope([(0, .35, .01), (.01, .43, .02), (.06, .475, .035), (.125, .44, .05), (.15, .375, .05)], [.082, .058, .040, .024, .012], "stripe", "head", .006)
    m.ball((.152, .355, .05), .026, "cap", "head", .004)

    def arm(s):
        n = "arm_l" if s < 0 else "arm_r"
        m.bone(n, "body", (.10 * s, .185, -.02))
        m.rope([(.095 * s, .185, -.015), (.150 * s, .145, -.045), (.158 * s, .100, -.095)], [.042, .038, .034], "fur", n, .02)
        m.ball((.160 * s, .088, -.120), (.046, .022, .042), "pink", n, .01)
        for k in range(4):
            x = (.160 + (k - 1.5) * .021) * s
            m.roll((x, .086, -.145), (x + .002 * s, .080, -.180), .0095, .0035, "claw", n, melt=.004)
    m.both(arm)
    m.mark("top", (0, .47, 0))
    return m


def map_roll():
    """A rolled map with a red ribbon, 0.26 long, lying along x, as it is in her hand."""
    m = Model("treasure_map", cell=0.006, tris=750, paints={"paper": ("e8cf96", "b98f58"), "edge": ("c89f63", "8f6a3f"), "red": RED, "ink": DARK})
    m.drum((-.125, 0, 0), (.125, 0, 0), .027, .027, "paper", melt=.002, soft=.004)
    m.drum((-.110, -.014, .024), (.110, -.014, .024), .021, .021, "paper", melt=.006, soft=.004)
    m.both(lambda s: (m.drum((.120 * s, 0, 0), (.130 * s, 0, 0), .028, .028, "edge", melt=.001, soft=.003), m.drum((.12 * s, 0, 0), (.16 * s, 0, 0), .013, .013, how="cut")))
    m.drum((-.013, 0, 0), (.013, 0, 0), .031, .031, "red", melt=.002, soft=.003)
    m.both(lambda s: m.ball((0, .038, .018 * s), (.012, .012, .018), "red", melt=.003, turn=(24 * s, 0, 0)))
    m.fin([(.004, .034, .008), (.03, .02, .034), (.034, -.03, .05), (.016, -.028, .052), (-.002, .015, .030)], "red", thick=.004)
    return m


MODELS = {"treasure_spade": spade, "treasure_chest": chest_base, "treasure_chest_lid": chest_lid, "treasure_heap": heap, "treasure_twigs": sign_twigs, "treasure_stones": sign_stones,
          "treasure_flowers": sign_flowers, "treasure_worm": worm, "treasure_boot": boot, "treasure_potato": potato, "treasure_mole": mole, "treasure_map": map_roll}
