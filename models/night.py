"""Who lives in the night town: the frogs of the choir, the owl of the observatory and the bats that are like small
friendly umbrellas. See clay.py and rail_kit.py. Loaded by scripts/night/*.gd.
"""
import numpy as np

from clay import Model
from rail_kit import Rail, smooth

DARK = ("33201b", "1f1310")
WHITE = ("fffbe8", "e4dcc0")


def frog():
    """A singer: it sits upright, its throat (bone "throat", grown up to three times) is a bubble. 0.30 m tall."""
    m = Model("night_frog", cell=.0064, tris=2300, paints={
        "skin": ("8cc46a", "55925c"), "belly": ("f4efb8", "cfc588"), "spot": ("5f9f58", "3f7750"), "eye": ("f7cf52", "d19b34"),
        "dark": DARK, "shine": ("ffffff", "f2ece0"), "throat": ("f9eebb", "dfc98a"), "rose": ("f0a58c", "cc7d70")})
    m.bone("hips", None, (0, .05, .03))
    m.bone("head", "hips", (0, .17, -.02))
    m.bone("throat", "head", (0, .150, -.075))
    # The body leans up from a wide seat to the wide head.
    m.ball((0, .085, .030), (.105, .085, .100), "skin", "hips", .04)
    m.ball((0, .130, -.010), (.088, .080, .080), "skin", "hips", .04)
    m.ball((0, .085, -.050), (.072, .075, .055), "belly", "hips", .02)
    m.ball((0, .205, -.035), (.108, .056, .088), "skin", "head", .03)
    m.ball((0, .185, -.052), (.098, .040, .078), "belly", "head", .012)
    # The mouth: one wide happy line round the front.
    a = np.linspace(-1.15, 1.15, 13)
    line = [(.104 * np.sin(t), .196 + .016 * abs(np.sin(t)) ** 2, -.041 - .083 * np.cos(t)) for t in a]
    m.rope(line, .0042, "dark", "head", .001, how="paint", per=5)
    for s in (-1, 1):
        m.ball((.056 * s, .252, -.040), (.036, .036, .036), "skin", "head", .016)
        m.ball((.059 * s, .258, -.053), (.0300, .0300, .0300), "eye", "head", .002)
        m.ball((.060 * s, .259, -.079), (.0165, .0190, .0100), "dark", "head", .001)
        m.ball((.056 * s, .267, -.086), .0052, "shine", "head", .001)
        m.ball((.088 * s, .198, -.088), (.018, .012, .018), "rose", "head", .001, how="paint")
        m.ball((.014 * s, .226, -.120), .0040, "dark", "head", .001, how="paint")
        # Haunches, long feet, and the front legs like two pillars, toes turned in.
        m.ball((.098 * s, .062, .040), (.046, .056, .074), "skin", "hips", .014)
        m.roll((.110 * s, .020, .070), (.128 * s, .013, -.050), .017, .014, "skin", "hips", .012)
        m.roll((.070 * s, .130, -.050), (.082 * s, .070, -.085), .022, .016, "skin", "hips", .016)
        m.roll((.082 * s, .070, -.085), (.066 * s, .014, -.098), .016, .013, "skin", "hips", .008)
        for k in (-1, 0, 1):
            m.ball((.128 * s + k * .015, .009, -.068 - .010 * (k == 0)), (.0085, .0085, .017), "skin", "hips", .006)
            m.ball((.064 * s + k * .013, .009, -.112 - .006 * (k == 0)), (.0080, .0080, .015), "skin", "hips", .006)
    for x, y, z, r in [(.03, .185, .055, .020), (-.045, .160, .075, .016), (.060, .120, .110, .018), (-.02, .110, .125, .022), (-.075, .09, .105, .014)]:
        m.ball((x, y, z), r, "spot", None, .001, how="paint")
    m.ball((0, .155, -.082), (.042, .030, .030), "throat", "throat", .010)
    return m


def owl():
    """It sits on a post and turns its head (bone "head") nearly all the way round. 0.44 m tall."""
    m = Model("night_owl", cell=.0072, tris=3000, paints={
        "fur": ("a97e5c", "75523f"), "wing": ("835c46", "573a31"), "pale": ("f7e8c4", "d0b68c"), "eye": ("ffc94d", "d99a35"),
        "dark": DARK, "shine": ("ffffff", "f2ece0"), "beak": ("e79a3f", "b86f30"), "spot": ("c79d72", "93694c")})
    m.bone("body", None, (0, .10, .0))
    m.bone("head", "body", (0, .275, .0))
    m.ball((0, .150, .010), (.112, .140, .105), "fur", "body", .04)
    m.ball((0, .235, .000), (.095, .075, .090), "fur", "body", .04)
    m.ball((0, .145, -.030), (.086, .118, .085), "pale", "body", .012)
    for row, (y, n) in enumerate([(.205, 3), (.165, 4), (.125, 3), (.088, 2)]):
        for k in range(n):
            x = (k - (n - 1) / 2) * .040
            m.ball((x, y, -.118 + 3.4 * x * x + .030 * abs(y - .15) / .06 * .5), (.0095, .0125, .022), "spot", "body", .001, how="paint")
    m.roll((0, .06, .070), (0, .015, .150), .042, .030, "wing", "body", .03, flat=((0, 1, .4), .45))
    for s in (-1, 1):
        m.rope([(.085 * s, .245, .010), (.122 * s, .165, .015), (.092 * s, .070, .060)], [.040, .052, .018], "wing", "body", .016, flat=((s, 0, .15), .6))
        for k in (-1, 0, 1):
            m.ball((.042 * s + k * .017, .012, -.075), (.0095, .012, .022), "beak", "body", .005)
        # The face: two plates that make a heart, big eyes, tufts like eyebrows gone wild.
        m.ball((.046 * s, .335, -.062), (.056, .058, .040), "pale", "head", .010)
        m.ball((.047 * s, .338, -.092), (.0350, .0350, .0180), "eye", "head", .002)
        m.ball((.045 * s, .338, -.1065), (.0195, .0210, .0085), "dark", "head", .001)
        m.ball((.038 * s, .347, -.1135), .0062, "shine", "head", .001)
        m.rope([(.012 * s, .372, -.090), (.060 * s, .400, -.062), (.098 * s, .452, -.030)], [.012, .021, .006], "wing", "head", .010)
    m.ball((0, .335, .000), (.108, .092, .094), "fur", "head", .02)
    m.rope([(0, .335, -.098), (0, .322, -.116), (0, .303, -.113)], [.010, .012, .004], "beak", "head", .004)
    return m


def bat():
    """A small friendly umbrella: wings (bones wing_l, wing_r, joints at the shoulders) with ribs and a scalloped hem."""
    m = Rail("night_bat", {"fur": ("8a70a6", "5c4a7a"), "wing": ("b493c9", "7f679c"), "rib": ("6a5488", "493a63"), "belly": ("d9c3dc", "a98fb0"),
                           "dark": DARK, "shine": ("ffffff", "f2ece0"), "rose": ("f2a9ae", "cb7c88")}, cell=.0062, tris=1200)
    m.bone("body", None, (0, 0, 0))
    m.bone("wing_l", "body", (-.045, .015, 0))
    m.bone("wing_r", "body", (.045, .015, 0))
    m.ball((0, 0, 0), (.058, .062, .055), "fur", "body", .02)
    m.ball((0, -.010, -.026), (.042, .042, .036), "belly", "body", .006)
    m.ball((0, .075, -.012), (.054, .048, .048), "fur", "body", .018)
    for s in (-1, 1):
        m.ball((.021 * s, .080, -.056), (.0125, .0155, .0075), "dark", "body", .001)
        m.ball((.018 * s, .086, -.0628), .0042, "shine", "body", .001)
        m.ball((.036 * s, .064, -.047), (.010, .006, .006), "rose", "body", .001)
        m.tube([(.026 * s, .108, -.008), (.040 * s, .145, -.006), (.052 * s, .172, -.004)], [.021, .015, .003], "fur", per=2, sides=6)
        m.tube([(.018 * s, -.055, .0), (.020 * s, -.085, -.004)], [.007, .005], "rib", per=1, sides=5)
    m.ball((0, .070, -.0605), (.0055, .004, .004), "rose", "body", .001)
    m.ball((0, .060, -.0565), (.013, .003, .004), "dark", "body", .001)
    for s, n in ((-1, "wing_l"), (1, "wing_r")):
        # Ribs fan out from the wrist; between their tips the hem hangs in arcs, like an umbrella's.
        tips = [(.115, .150), (.235, .118), (.262, .010), (.190, -.072), (.100, -.090), (.045, -.050)]
        edge = [(.045, .035), (.085, .112)]
        for i, t in enumerate(tips):
            edge.append(t)
            if 0 < i < len(tips) - 1:
                u = tips[i + 1]
                mid = ((t[0] + u[0]) / 2, (t[1] + u[1]) / 2)
                edge.append((mid[0] + (.10 - mid[0]) * .24, mid[1] + (.05 - mid[1]) * .24))
        o = np.array([(s * x, y) for x, y in edge])
        with m.put(bone=n):
            m.cut(o if s > 0 else o[::-1], .006, "wing", (0, 0, .004), edge=0)
            wrist = (s * .088, .105)
            for t in tips[1:5]:
                m.tube([(wrist[0], wrist[1], .004), (s * (t[0] + .088) / 2, (t[1] + .105) / 2 + .012, .002), (s * t[0], t[1], .004)], [.0068, .0055, .0035], "rib", per=2, sides=4)
            m.tube([(s * .040, .030, .004), (s * .062, .085, .002), (wrist[0], wrist[1], .004), (s * .118, .155, .004)], [.012, .009, .009, .003], "rib", per=2, sides=5)
    return m


MODELS = {"night_frog": frog, "night_owl": owl, "night_bat": bat}
