"""The small ones: ladybug, butterflies, bee and bumblebee, dragonfly, caterpillar, and the jellyfish that floats in the air of Mars.
Made with the tools of birds.py and waterside.py; scripts/critters/small_body.gd and the script of each move them."""
import numpy as np

from birds import Bird, INK, WHITE, unit
from clay import F, curve
from waterside import Beast


def dome_point(middle, half, u, v, more=0.0):
    """A point on an egg: u from its front (0) to its back (1), v from the middle of its back (0) round to the side (90 degrees)."""
    a, b = u * np.pi, np.radians(v)
    n = np.array((np.sin(a) * np.sin(b), np.sin(a) * np.cos(b), -np.cos(a)), F)
    p = np.array(half, F) * n
    out = unit(n / np.array(half, F))
    return np.array(middle, F) + p + out * more, out


def ladybug():
    """A shiny red button that opens in two, with a round shy face."""
    m = Beast("ladybug", 0.0078, 900, {
        "shell": ("e8393f", "b02236"), "ink": ("3d333c", "261f2a"), "white": WHITE, "wing": ("f6ead0", "cdbda4"), "pink": ("f3938c", "c96a6e")}, ramp=.040, tie=.020)
    m.bone("body", None, (0, .085, .020))
    m.bone("head", "body", (0, .095, -.130))
    m.ball((0, .080, .024), (.132, .058, .160), "ink", "body", .02)
    m.ball((0, .118, -.158), (.086, .072, .066), "ink", "head", .030)
    m.both(lambda s: m.ball((.044 * s, .112, -.196), (.040, .038, .036), "white", how="paint"))
    m.smile((0, .106, -.160), [(0, -.52, -1), (.34, -.46, -.92), (.62, -.24, -.8)], .0046, paint="pink", up=.0016)
    middle, half = (0, .070, .030), (.166, .138, .186)

    def side(s):
        n = "l" if s < 0 else "r"
        flip = np.array((s, 1, 1), F)
        m.bone("shell_" + n, "body", (.012 * s, .150, -.118))
        grid = [[dome_point(middle, half, u, v)[0] * flip for v in (3, 26, 50, 74, 96)] for u in (.13, .24, .37, .50, .63, .76, .88, .97)]
        m.sheet(grid, "shell", "shell_" + n, (s * .4, 1, 0), .010)
        for u, v, r in ((.30, 40, .031), (.52, 24, .024), (.55, 66, .032), (.77, 38, .026)):
            c, out = dome_point(middle, half, u, v, .0052)
            a = unit(np.cross(out, (0, 0, 1)))
            b = np.cross(a, out)
            ring = []
            for k in range(9):
                t = k / 9 * 2 * np.pi
                p = c + a * np.cos(t) * r + b * np.sin(t) * r
                # (laid down onto the egg)
                q = (p - np.array(middle, F)) / np.array(half, F)
                q = q / np.linalg.norm(q)
                o = unit(q / np.array(half, F))
                ring.append((np.array(middle, F) + q * np.array(half, F) + o * .0056) * flip)
            m.fin(ring, "ink", "shell_" + n, .0010, c * flip + out * flip * .0010)
        # The wings that lie folded under it.
        m.bone("wing_" + n, "body", (.030 * s, .150, -.090))
        m.feather([(.030 * s, .150, -.090), (.140 * s, .160, -.040), (.300 * s, .165, .010)], .062, "wing", "wing_" + n, (0, 1, 0), base=.4, tip_from=.65, thick=.003, rows=2, rib_too=False)
        m.eye(s, (.014, .130, -.160), (.52, .06, -.85), .0215, lid="white", show=.42, sides=10, spark=24)
        m.bone("feeler_" + n, "head", (.030 * s, .180, -.170))
        m.tube([(.028 * s, .176, -.166), (.050 * s, .226, -.186), (.086 * s, .252, -.220)], [.0060, .0048, .0044], "ink", "feeler_" + n, 5, 2)
        m.bead((.088 * s, .254, -.223), .0125, "ink", "feeler_" + n, sides=7)
        for k, (z, fore) in enumerate(((-.060, -.085), (.030, .035), (.110, .145))):
            b = "leg_%s%d" % (n, k + 1)
            m.bone(b, "body", (.110 * s, .062, z))
            m.tube([(.100 * s, .062, z), (.172 * s, .060, (z + fore) / 2), (.198 * s, .006, fore)], [.0130, .0105, .0085], "ink", b, 6, 2)
    m.both(side)
    m.mark("top", (0, .24, 0))
    return m


def round_off(line, k=3):
    """A closed outline with its corners rounded."""
    p = [np.array(q, F) for q in line]
    n = len(p)
    out = []
    for i in range(n):
        a, b, c, d = p[i - 1], p[i], p[(i + 1) % n], p[(i + 2) % n]
        for j in range(k):
            t = j / k
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


def spot(middle, r, sides=9):
    return [(middle[0] + r * np.cos(k / sides * 2 * np.pi), middle[1] + r * np.sin(k / sides * 2 * np.pi)) for k in range(sides)]


def wings(m, s, cells, edge, root=(.006, .010, .000), high=.0):
    """The wings of a butterfly to the side `s`: for the front one and the back one a dark outline and the panes of colour in it."""
    n = "l" if s < 0 else "r"
    m.bone("wing_" + n, "body", (.006 * s, .010, -.004))
    m.bone("hind_" + n, "wing_" + n, (.006 * s, .010, .006))
    for bone, outline, panes in cells:
        flat = [np.array((x * s, .010 + high, z), F) for x, z in round_off(outline, 2)]
        m.fin(flat, edge, bone + n, .0030, np.mean(flat, axis=0))
        for paint, pane in panes:
            c = np.mean([np.array((x, z), F) for x, z in pane], axis=0)
            m.fin([np.array((x * s, .010 + high, z), F) for x, z in round_off(pane, 2)], paint, bone + n, .0085, (c[0] * s, .010 + high, c[1]))


def flyer(m, thorax, tail, head_z, r, coat, feelers=True):
    m.bone("body", None, (0, .010, .000))
    m.roll((0, .010, -.022), (0, .010, .016), .0150, .0150, coat, "body", .010)
    m.bone("tail", "body", (0, .008, .018))
    m.roll((0, .010, .018), (0, .000, tail), .0125, .0050, coat, "tail", .008)
    m.bone("head", "body", (0, .012, -.030))
    m.ball((0, .014, head_z), r, coat, "head", .008)
    m.both(lambda s: m.eye(s, (0, .016, head_z), (.72, .10, -.70), r * .56, show=.45, sides=8, spark=26))
    if feelers:
        for s in (-1, 1):
            m.tube([(.005 * s, .026, head_z - .004), (.018 * s, .052, head_z - .030), (.036 * s, .060, head_z - .058)], [.0026, .0020, .0018], "ink", "head", 4, 2)
            m.bead((.037 * s, .0605, head_z - .060), .0046, "ink", "head", sides=6)


def butterfly():
    """Round wings with panes like a church window: a peacock's eye on each."""
    m = Beast("butterfly", 0.0044, 380, {
        "ink": ("4a3540", "2f222c"), "one": ("ffb23e", "e88a2c"), "two": ("ffd968", "f0b23e"), "three": ("ef6b3c", "c94a33"), "dot": ("fff6dc", "e6d4ae"), "white": WHITE}, ramp=.02, tie=.010)
    flyer(m, None, .072, -.040, .0165, "ink")
    fore = [(.004, -.012), (.034, -.062), (.086, -.112), (.140, -.128), (.164, -.106), (.160, -.062), (.136, -.022), (.092, .002), (.040, .008)]
    hind = [(.004, .004), (.052, -.004), (.104, .008), (.128, .042), (.118, .082), (.084, .108), (.046, .104), (.018, .060)]
    for s in (-1, 1):
        wings(m, s, [
            ("hind_", hind, [("two", [(.022, .012), (.056, .008), (.070, .040), (.046, .058), (.026, .042)]), ("three", [(.066, .010), (.100, .018), (.112, .044), (.080, .040)]),
                             ("three", [(.036, .066), (.050, .064), (.060, .094), (.048, .094)]), ("one", [(.056, .062), (.076, .048), (.108, .054), (.106, .076), (.082, .096), (.068, .094)])]),
            ("wing_", fore, [("two", [(.018, -.016), (.042, -.056), (.078, -.090), (.084, -.050), (.056, -.016), (.034, -.004)]), ("one", [(.088, -.096), (.130, -.114), (.142, -.092), (.094, -.054)]),
                             ("one", [(.096, -.044), (.144, -.078), (.144, -.058), (.124, -.028), (.090, -.012), (.068, -.012)]), ])], "ink")
        n = "l" if s < 0 else "r"
        for bone, x, z, r in (("wing_", .1230, -.094, .0120), ("hind_", .088, .074, .0100)):
            m.fin([np.array((a * s, .010, b), F) for a, b in spot((x, z), r)], "dot", bone + n, .0125, (x * s, .010, z))
    m.mark("top", (0, .06, 0))
    return m


def swallowtail():
    """Pointed wings with stripes and two long tails."""
    m = Beast("swallowtail", 0.0044, 380, {
        "ink": ("3c3a52", "25243a"), "one": ("9ed8f2", "69aed2"), "two": ("d8f2f8", "a4cfdf"), "three": ("5a92d8", "3e6cb0"), "dot": ("ffd45e", "e0a53c"), "white": WHITE}, ramp=.02, tie=.010)
    flyer(m, None, .078, -.040, .0160, "ink")
    fore = [(.004, -.012), (.030, -.060), (.084, -.118), (.154, -.152), (.172, -.138), (.150, -.070), (.118, -.018), (.074, .006), (.034, .008)]
    hind = [(.004, .004), (.048, .000), (.092, .016), (.108, .048), (.096, .084), (.092, .118), (.098, .160), (.086, .164), (.074, .122), (.058, .104), (.032, .090), (.014, .050)]
    for s in (-1, 1):
        wings(m, s, [
            ("hind_", hind, [("one", [(.020, .012), (.048, .010), (.060, .050), (.044, .076), (.024, .054)]), ("two", [(.058, .012), (.086, .024), (.096, .048), (.070, .050)]),
                             ("three", [(.054, .082), (.072, .058), (.094, .058), (.086, .082), (.072, .098)])]),
            ("wing_", fore, [("one", [(.018, -.016), (.036, -.056), (.066, -.088), (.066, -.040), (.046, -.010)]), ("two", [(.076, -.098), (.104, -.120), (.098, -.052), (.074, -.032)]),
                             ("one", [(.112, -.126), (.152, -.142), (.158, -.130), (.142, -.078), (.106, -.056)]), ("three", [(.056, -.006), (.076, -.024), (.104, -.044), (.132, -.062), (.110, -.026), (.074, -.004)])])], "ink")
        n = "l" if s < 0 else "r"
        m.fin([np.array((a * s, .010, b), F) for a, b in spot((.050, .090), .0085)], "dot", "hind_" + n, .0125, (.050 * s, .010, .090))
    m.mark("top", (0, .06, 0))
    return m


def bee_like(name, r, long, bands, paints, ruff, tail_paint, tris=650):
    """A ball of fur with wings far too small for it."""
    m = Beast(name, 0.0050, tris, paints, ramp=.022, tie=.014)
    m.bone("body", None, (0, .070, .000))
    m.bone("tail", "body", (0, .070, .012))
    m.bone("head", "body", (0, .074, -r * .95))
    m.ball((0, .070, -r * .35), (r * .92, r * .92, r * .85), ruff, "body", .02)
    m.ball((0, .066, long * .45), (r * .98, r * .95, long * .78), bands[0], "tail", .02)
    m.ball((0, .072, -r * 1.35), (r * .76, r * .72, r * .62), "pale", "head", .012)
    step = long * 1.05 / len(bands)
    for i, paint in enumerate(bands):
        z = -.004 + i * step
        m.drum((0, .066, z), (0, .066, z + step * 1.02), r * 1.3, r * 1.3, paint, how="paint", soft=.001)
    if tail_paint:
        m.ball((0, .060, long * 1.22), r * .72, tail_paint, how="paint")
    m.ball((0, .072, -r * .55), (r * 1.2, r * 1.2, r * .42), ruff, how="paint")
    m.ball((0, .072 + r * .80, -r * 1.10), (r * .62, r * .50, r * .60), "ink", how="paint")
    m.both(lambda s: m.ball((r * .52 * s, .072 - r * .20, -r * 1.80), (r * .17, r * .13, r * .2), "pink", how="paint"))
    m.smile((0, .070, -r * 1.40), [(0, -.42, -1), (.42, -.28, -.9)], .0017, up=.0008)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, .078, -r * 1.35), (.56, .10, -.80), r * .24, lid="pale", show=.42, sides=9, spark=27)
        m.tube([(r * .16 * s, .072 + r * .55, -r * 1.6), (r * .34 * s, .072 + r * 1.1, -r * 1.9), (r * .66 * s, .072 + r * 1.12, -r * 2.3)], [.0022, .0019, .0017], "ink", "head", 4, 2)
        m.bead((r * .67 * s, .072 + r * 1.12, -r * 2.32), .0040, "ink", "head", sides=6)
        m.bone("wing_" + n, "body", (r * .42 * s, .070 + r * .78, -r * .30))
        m.feather([(r * .42 * s, .070 + r * .80, -r * .30), (r * 1.4 * s, .076 + r * .95, -r * .10), (r * 2.5 * s, .080 + r * .95, r * .25)], r * .66, "wing", "wing_" + n, (0, 1, 0), base=.45, tip_from=.72, thick=.0022, rows=2, rib_too=False)
        m.feather([(r * .42 * s, .068 + r * .76, -r * .05), (r * 1.15 * s, .070 + r * .86, r * .45), (r * 1.7 * s, .072 + r * .86, r * .95)], r * .46, "wing", "wing_" + n, (0, 1, 0), base=.45, tip_from=.72, thick=.0022, rows=1, rib_too=False)
        for k, z in enumerate((-r * .7, -r * .2, r * .35)):
            m.tube([(r * .5 * s, .070 - r * .70, z), (r * .85 * s, .070 - r * 1.15, z + r * .05), (r * .78 * s, .070 - r * 1.45, z + r * .22)], [.0030, .0026, .0034], "ink", "body", 4, 1)
    m.both(side)
    m.mark("top", (0, .070 + r * 1.3, 0))
    return m


def bee():
    return bee_like("bee", .034, .052, ["gold", "ink", "ink", "ink", "gold", "ink", "ink", "ink", "gold"], {
        "gold": ("ffc637", "e0952a"), "ink": ("40333a", "281f27"), "fur": ("ffd968", "dba040"), "wing": ("f4fbfb", "c6dce0"), "pale": ("fff0c8", "dcc08c"), "pink": ("f7a48f", "d07c70"), "white": WHITE}, "fur", None, 800)


def bumblebee():
    return bee_like("bumblebee", .046, .058, ["gold", "ink", "ink", "ink"], {
        "gold": ("ffcc3e", "e29a2c"), "ink": ("40333a", "281f27"), "fur": ("40333a", "281f27"), "wing": ("f4fbfb", "c6dce0"), "pale": ("fff0c8", "dcc08c"), "pink": ("f7a48f", "d07c70"), "white": ("fffdf2", "e0dac8")}, "gold", "white", 650)


def dragonfly():
    """A jewel on a stick: eyes like two marbles, four wings of glass."""
    m = Beast("dragonfly", 0.0046, 600, {
        "coat": ("3fb6b0", "2a8590"), "band": ("2c6f8c", "204f68"), "ink": INK, "wing": ("e4f7f4", "aad3d4"), "tip": ("4a7d92", "345c70"), "eye": ("e25b4e", "ab3c43"), "white": WHITE}, ramp=.02, tie=.014)
    m.bone("body", None, (0, .040, -.010))
    m.bone("tail1", "body", (0, .040, .030))
    m.bone("tail2", "tail1", (0, .038, .110))
    m.bone("head", "body", (0, .042, -.046))
    m.ball((0, .040, -.010), (.022, .023, .036), "coat", "body", .01)
    m.rope([(0, .040, .020), (0, .040, .050), (0, .038, .110), (0, .036, .175), (0, .036, .205)], [.0130, .0090, .0085, .0090, .0062], "coat", ["body", "tail1", "tail2", "tail2", "tail2"], .008)
    for z in (.052, .086, .120, .154, .186):
        m.drum((0, .038, z), (0, .038, z + .012), .020, .020, "band", how="paint", soft=.001)
    m.ball((0, .040, -.058), (.018, .015, .014), "coat", "head", .008)

    def side(s):
        n = "l" if s < 0 else "r"
        at = np.array((.0175 * s, .049, -.062), F)
        m._cap(at, .0185, (s, .3, -.6), 180, "eye", "head", 9, 5)
        m._cap(at, .0200, unit((.45 * s, .75, -.6)), 24, "white", "head", 6, 1)
        for name, z, back, long in (("wing_", -.022, -.010, .160), ("hind_", .004, .030, .148)):
            b = name + n
            m.bone(b, "body", (.012 * s, .058, z))
            line = [(.010 * s, .058, z), (long * .5 * s, .062, z + back * .6), (long * s, .062, z + back * 1.4)]
            m.feather(line, .0175, "wing", b, (0, 1, 0), tip="tip", tip_at=.84, base=.35, tip_from=.72, thick=.0018, rows=2, rib_too=False)
        for z in (-.034, -.020, -.006):
            m.tube([(.010 * s, .024, z), (.022 * s, .010, z - .006), (.018 * s, -.004, z - .012)], [.0022, .0018, .0016], "ink", "body", 4, 1)
    m.both(side)
    m.mark("top", (0, .10, 0))
    return m


def caterpillar():
    """Seven green balls in a row, the first of them with a face; all of them have shoes."""
    m = Beast("caterpillar", 0.0056, 1300, {
        "one": ("9fd05a", "6fa445"), "two": ("c7e274", "95b650"), "spot": ("ffcf4a", "e09e34"), "ink": INK, "white": WHITE, "shoe": ("e8734a", "b9503a"), "pink": ("f39a8a", "cc6f69")}, ramp=.028, tie=.014)
    m.bone("body", None, (0, .040, -.010))
    zs = (-.066, -.020, .026, .072, .116, .154)
    rs = (.036, .040, .041, .039, .034, .027)
    for k, (z, r) in enumerate(zip(zs, rs)):
        b = "part%d" % (k + 1)
        m.bone(b, "body", (0, .040, z))
        m.ball((0, r + .008, z), (r * 1.02, r, r * .86), "one" if k % 2 == 0 else "two", b, .007)
        for s in (-1, 1):
            m.ball((r * .92 * s, r + .016, z), .0105, "spot", how="paint")
            m.bead((r * .52 * s, .0075, z), (.0115, .0080, .0135), "shoe", b, sides=6)
    m.bone("head", "body", (0, .060, -.090))
    m.ball((0, .078, -.112), (.050, .047, .044), "one", "head", .010)
    m.smile((0, .070, -.110), [(0, -.18, -1), (.40, -.12, -.92), (.72, .06, -.7)], .0024, up=.0008)
    m.both(lambda s: m.ball((.036 * s, .068, -.140), (.010, .009, .012), "pink", how="paint"))

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (.006, .086, -.112), (.46, .10, -.88), .0150, lid="two", show=.42, sides=9, spark=26)
        m.bone("feeler_" + n, "head", (.018 * s, .118, -.112))
        m.tube([(.016 * s, .114, -.110), (.026 * s, .142, -.118), (.044 * s, .156, -.132)], [.0036, .0030, .0028], "ink", "feeler_" + n, 5, 2)
        m.bead((.045 * s, .157, -.133), .0076, "spot", "feeler_" + n, sides=7)
    m.both(side)
    m.mark("top", (0, .15, -.1))
    return m


def jelly():
    """A lamp of a jellyfish: a bell with a flower inside, a frilly hem, and arms like ribbons. The middle of the bell's hem is at the origin."""
    m = Beast("jelly", 0.0190, 1500, {
        "bell": ("ff8fb4", "ee6f9a"), "pale": ("ffd3e0", "f7abc4"), "glow": ("fff6d8", "ffe3b0"), "ink": INK, "white": WHITE, "pink": ("ff6f8f", "e25578")}, ramp=.09, tie=.05)
    m.bone("body", None, (0, .10, 0))
    m.ball((0, .060, 0), (.345, .310, .345), "bell", "body", .02)
    m.slice((0, -.020, 0), (0, -1, 0))
    m.ball((0, -.060, 0), (.270, .160, .270), None, None, .03, how="cut")
    m.ring((0, -.008, 0), .322, .036, "pale", "body", .035)
    # The hem hangs in scallops.
    for k in range(12):
        a = k / 12 * 2 * np.pi
        m.ball((np.sin(a) * .322, -.036, np.cos(a) * .322), (.056, .046, .056), "pale", "body", .022)
    for k in range(5):
        a = (k + .5) / 5 * 2 * np.pi
        m.ball((np.sin(a) * .125, .330, np.cos(a) * .125), (.062, .070, .062), "glow", how="paint")
    m.ball((0, .380, 0), .045, "glow", how="paint")
    m.smile((0, .090, -.150), [(0, -.02, -1), (.18, .0, -.98), (.33, .07, -.94)], .0085, bone="body", up=.002)
    m.both(lambda s: m.ball((.175 * s, .085, -.285), (.040, .028, .040), "pink", how="paint"))
    m.both(lambda s: m.eye(s, (.02, .130, -.150), (.34, .06, -.93), .0400, lid="bell", show=.36, sides=11, spark=24, bone="body"))
    for k in range(6):
        a = (k + .5) / 6 * 2 * np.pi
        c, si = np.cos(a), np.sin(a)
        long = 1.0 if k % 2 == 0 else .74
        names = ["arm%d%s" % (k + 1, x) for x in "abc"]
        r = .185
        ys = [-.010, -.010 - .22 * long, -.010 - .46 * long, -.010 - .74 * long]
        for i, b in enumerate(names):
            m.bone(b, "body" if i == 0 else names[i - 1], (si * r, ys[i], c * r))
        # A ribbon that waves: wide above, thin below.
        across = np.array((c, 0, -si), F)
        for i, b in enumerate(names):
            grid = []
            for t in (0, .34, .67, 1.0):
                y = ys[i] + (ys[i + 1] - ys[i]) * t
                all_t = (i + t) / 3
                w = (.050 * (1 - all_t) ** .7 + .006) * (1 + .22 * np.sin(all_t * 16))
                bow = .016 * np.sin(all_t * 9 + k)
                mid = np.array((si * (r + bow), y, c * (r + bow)), F)
                grid.append([mid - across * w, mid, mid + across * w])
            m.sheet(grid, "pale" if k % 2 == 0 else "bell", b, (si, 0, c), .006)
    m.mark("top", (0, .37, 0))
    return m


MODELS = {"ladybug": ladybug, "butterfly": butterfly, "swallowtail": swallowtail, "bee": bee, "bumblebee": bumblebee, "dragonfly": dragonfly, "caterpillar": caterpillar, "jelly": jelly}
