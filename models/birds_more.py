"""More birds, made with the tools of birds.py: the penguin and its chick, the owl, the woodpecker, the parrot and the seagull."""
import numpy as np

from birds import Bird, INK, WHITE, small, duck_rest
from clay import F


def penguin():
    """Round as a bell, with a white heart for a face and gold at its throat. It has no folded wings, only flippers."""
    m = Bird("penguin", 0.0092, 1500, {
        "back": ("454c66", "2b3047"), "white": ("fffdf2", "d9d8d2"), "gold": ("ffc24a", "e08f2f"), "bill": ("f58f3c", "c9622b"), "ink": INK}, ramp=.055, tie=.026)
    m.bone("body", None, (0, .215, .004))
    m.bone("head", "body", (0, .400, -.004))
    m.ball((0, .190, .002), (.150, .165, .134), "back", "body", .03)
    m.ball((0, .305, -.004), (.118, .130, .108), "back", "body", .05)
    m.ball((0, .505, -.012), (.120, .108, .110), "back", "head", .03)
    m.roll((0, .330, 0), (0, .47, -.006), .098, .094, "back", ("body", "head"), .05)
    # A pointed tail that it leans on.
    m.roll((0, .100, .080), (0, .030, .172), .058, .012, "back", "body", .04, flat=((0, 1, .4), .55))
    m.ball((0, .185, -.085), (.122, .185, .115), "white", how="paint")
    m.ball((0, .375, -.105), (.088, .062, .060), "gold", how="paint")
    m.both(lambda s: m.ball((.052 * s, .512, -.096), (.054, .062, .070), "white", how="paint", turn=(0, 0, 14 * s)))
    m.ball((0, .470, -.108), (.066, .042, .060), "white", how="paint")
    m.both(lambda s: m.roll((.112 * s, .505, -.030), (.095 * s, .425, -.052), .024, .022, "gold", how="paint"))
    m.loft([(0, .4880, -.108, .0300, .0220, .0130), (0, .4845, -.136, .0200, .0130, .0070), (0, .4740, -.166, .0100, .0060, .0040), (0, .4640, -.176, .0010, .0010)], "bill", "head", 9)
    m.bone("jaw", "head", (0, .4770, -.108))
    m.loft([(0, .4735, -.110, .0220, .0060, .0090), (0, .4700, -.134, .0140, .0040, .0060), (0, .4640, -.156, .0012, .0012)], "bill", "jaw", 7)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, .521, -.020), (.50, .03, -.86), .0170, lid="white", lash="ink", show=.40, sides=10, spark=24)
        m.leg(s, (.062, .110, .006), (.066, .062, .020), (.070, .012, .000), .0150, "bill", toe=.072, spread=30, hallux=0, web="bill", sides=6, toe_thick=.85)
        m.roll((.062 * s, .115, .006), (.066 * s, .058, .016), .052, .026, "back", ("body", "leg_" + n), .03)
        m.bone("fold_" + n, "body", (.118 * s, .360, .000))
        # The flipper: a paddle, thin and a little bent, that hangs beside it.
        m.rope([(.112 * s, .362, .000), (.146 * s, .300, .000), (.163 * s, .220, .008), (.176 * s, .150, .022)], [.034, .042, .038, .020], "back", "fold_" + n, .006, flat=((s, .30, 0), .36))
        m.mark("wrist_" + n, (.176 * s, .15, .02))
    m.both(side)
    m.mark("top", (0, .615, -.01))
    m.mark("back", (0, .300, .11))
    m.mark("bill", (0, .464, -.176))
    return m


def penguin_chick():
    """The chick of an emperor: a silver ball of down with a black cap and a white mask, far too big for its feet."""
    m = Bird("penguin_chick", 0.0078, 1100, {
        "down": ("c3c7cf", "959aa8"), "pale": ("e2e4e6", "b4b8c2"), "cap": ("454c66", "2b3047"), "white": ("fffdf2", "d9d8d2"), "bill": ("5a5566", "3d3949"), "ink": INK}, ramp=.05, tie=.022)
    m.bone("body", None, (0, .140, .004))
    m.bone("head", "body", (0, .235, -.006))
    m.ball((0, .130, .004), (.118, .118, .108), "down", "body", .03)
    m.ball((0, .200, .000), (.092, .080, .084), "down", "body", .05)
    m.ball((0, .308, -.010), (.090, .080, .082), "cap", "head", .03)
    m.roll((0, .066, .070), (0, .036, .120), .036, .010, "down", "body", .04)
    m.ball((0, .120, -.080), (.080, .105, .070), "pale", how="paint")
    m.both(lambda s: m.ball((.042 * s, .306, -.076), (.042, .046, .058), "white", how="paint", turn=(0, 0, 12 * s)))
    m.ball((0, .282, -.078), (.052, .034, .050), "white", how="paint")
    m.loft([(0, .2930, -.084, .0150, .0110, .0070), (0, .2900, -.100, .0100, .0066, .0040), (0, .2830, -.116, .0010, .0010)], "bill", "head", 7)
    m.bone("jaw", "head", (0, .2870, -.084))
    m.loft([(0, .2850, -.084, .0110, .0030, .0046), (0, .2830, -.098, .0070, .0024, .0030), (0, .2800, -.108, .0008, .0008)], "bill", "jaw", 6)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, .314, -.016), (.50, .03, -.86), .0145, lid="white", lash="ink", show=.40, sides=9, spark=25)
        m.leg(s, (.042, .070, .004), (.045, .040, .012), (.048, .009, .000), .0100, "bill", toe=.046, spread=30, hallux=0, web="bill", sides=5, toe_thick=.85)
        m.roll((.042 * s, .078, .004), (.045 * s, .038, .010), .038, .018, "down", ("body", "leg_" + n), .025)
        m.bone("fold_" + n, "body", (.086 * s, .220, .000))
        m.rope([(.082 * s, .222, .000), (.108 * s, .180, .000), (.122 * s, .128, .010)], [.026, .030, .015], "down", "fold_" + n, .005, flat=((s, .35, 0), .42))
    m.both(side)
    m.mark("top", (0, .392, -.01))
    m.mark("back", (0, .22, .08))
    m.mark("bill", (0, .283, -.116))
    return m


def owl():
    """The owl: two great golden eyes in a heart of pale feathers, ear tufts, a speckled breast and feathered feet."""
    m = Bird("owl", 0.0064, 1500, {
        "back": ("a9754a", "78492f"), "belly": ("f0d9ac", "cba87a"), "disc": ("fff1d2", "dcc49c"), "wing": ("7d5236", "573524"), "gold": ("ffc53d", "ea9a1e"), "ink": INK, "bill": ("6a5a50", "483a36"), "white": WHITE},
        ramp=.040, tie=.020)
    m.bone("body", None, (0, .165, .004))
    m.bone("head", "body", (0, .262, -.004))
    m.ball((0, .156, .004), (.108, .118, .102), "back", "body", .03, turn=(8, 0, 0))
    m.ball((0, .210, -.006), (.102, .086, .094), "back", "body", .04)
    m.ball((0, .318, -.008), (.114, .086, .096), "back", "head", .040)
    m.ball((0, .344, -.010), (.098, .062, .080), "back", "head", .03)
    m.both(lambda s: m.roll((.066 * s, .384, -.022), (.104 * s, .446, -.014), .030, .004, "wing", "head", .022, flat=((0, 0, 1), .6)))
    m.ball((0, .135, -.072), (.078, .118, .080), "belly", how="paint")
    # The face: two round fields that meet over the bill, with a dark rim.
    m.both(lambda s: m.ball((.046 * s, .322, -.084), (.066, .066, .062), "wing", how="paint", turn=(0, 0, -16 * s)))
    m.both(lambda s: m.ball((.046 * s, .321, -.086), (.055, .055, .058), "disc", how="paint", turn=(0, 0, -16 * s)))
    m.ball((0, .294, -.092), (.034, .036, .040), "disc", how="paint")
    m.roll((0, .420, -.085), (0, .352, -.100), .022, .006, "back", how="paint")
    # Speckles on its breast: small drops in rows.
    for y, xs in ((.206, (-.040, 0, .040)), (.172, (-.060, -.020, .020, .060)), (.136, (-.044, 0, .044)), (.100, (-.026, .026))):
        for x in xs:
            m.roll((x, y + .009, -.10), (x, y - .006, -.10), .0050, .0095, "wing", how="paint", flat=((0, 0, 1), 6.0))
    m.loft([(0, .3080, -.092, .0120, .0110, .0080), (0, .3040, -.108, .0100, .0090, .0060), (0, .2900, -.119, .0060, .0050, .0040), (0, .2760, -.1165, .0008, .0008)], "bill", "head", 7)
    m.bone("jaw", "head", (0, .2960, -.090))
    m.loft([(0, .2930, -.091, .0080, .0030, .0050), (0, .2860, -.104, .0050, .0030, .0030), (0, .2800, -.108, .0006, .0006)], "bill", "jaw", 6)
    m.guide("roll", (0, .150, .040), (0, .050, .080), .078, .020, "back", "body", .04)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (.018, .322, -.020), (.33, .01, -.94), .0300, iris="gold", lid="back", show=.30, sides=12, pupil=50, spark=17, look=(.28, .02, -.96), spark_at=(.55, .35))
        m.leg(s, (.036, .080, .000), (.040, .044, .012), (.042, .008, -.006), .0100, "bill", toe=.034, spread=26, hallux=.7, sides=5, toe_thick=.75)
        m.roll((.036 * s, .085, .000), (.041 * s, .026, .004), .036, .018, "belly", ("body", "leg_" + n), .025)
        m.bone("fold_" + n, "body", (.086 * s, .232, .000))
        m.wing(s, (.070, .222, -.006), (.200, .222, -.050), (.265, .222, -.035), .120, .200, "back", "wing", "disc", under="belly", inner=4, outer=6, lead=.016, thick=.004)
        m.plume(s, [(.040, .130), (.066, .080), (.092, .026)], .021, .021, .0070, "wing", "fold_" + n, base=.8, tip_from=.6, rows=3, floor=.010, both=True)
        m.plume(s, [(.006, .176), (.036, .124), (.064, .074)], .040, .032, .0085, "belly", "fold_" + n, base=.7, tip_from=.6, rows=3, floor=.010)
        m.plume(s, [(-.006, .230), (.014, .176), (.046, .112)], .046, .042, .0110, "back", "fold_" + n, base=.60, tip_from=.62, rows=3, floor=.010)
    m.both(side)
    m.bone("tail", "body", (0, .080, .074))
    m.fan((0, .080, .072), [(0, .012, .108), (.016, .014, .106), (.032, .020, .102)], .019, "wing", (0, .5, 1), edge="wing", thick=.004, base=.8, tip_from=.75, blunt=2.6, bow=.2, rows=1, rib_too=False, stick=.010)
    m.mark("top", (0, .452, -.01))
    m.mark("back", (0, .230, .09))
    m.mark("bill", (0, .276, -.1165))
    return m


def woodpecker():
    """The great spotted woodpecker: a chisel for a bill, a red neck and red trousers, a stiff tail it props itself up with."""
    m = Bird("woodpecker", 0.0048, 1050, {
        "ink": ("37323c", "221f29"), "white": ("fffdf0", "dcd8c6"), "red": ("e03a3a", "a92534"), "belly": ("f6e6c6", "d2ba94"), "bill": ("7b7480", "544e5c"), "wing": ("37323c", "221f29")}, ramp=.032, tie=.015)
    m.bone("body", None, (0, .096, .010))
    m.bone("head", "body", (0, .146, -.052))
    m.ball((0, .094, .016), (.050, .049, .086), "ink", "body", .02, turn=(24, 0, 0))
    m.ball((0, .110, -.030), (.045, .047, .048), "ink", "body", .03)
    m.roll((0, .120, -.036), (0, .176, -.076), .034, .030, "ink", ("body", "head"), .03)
    m.ball((0, .186, -.082), (.040, .036, .044), "ink", "head", .022)
    m.ball((0, .068, -.016), (.060, .050, .096), "belly", how="paint", turn=(24, 0, 0))
    m.ball((0, .046, .056), (.044, .034, .046), "red", how="paint")
    m.both(lambda s: m.ball((.036 * s, .180, -.090), (.022, .021, .034), "white", how="paint", turn=(8, 0, 0)))
    m.both(lambda s: m.ball((.040 * s, .143, -.052), (.022, .016, .024), "white", how="paint"))
    m.ball((0, .184, -.044), (.030, .026, .022), "red", how="paint")
    m.ball((0, .176, -.126), (.020, .012, .014), "belly", how="paint")
    m.loft([(0, .1800, -.118, .0110, .0100, .0066), (0, .1775, -.142, .0070, .0060, .0040), (0, .1740, -.170, .0034, .0024, .0018), (0, .1732, -.176, .0010, .0010)], "bill", "head", 6)
    m.bone("jaw", "head", (0, .1745, -.118))
    m.loft([(0, .1735, -.118, .0086, .0026, .0040), (0, .1725, -.142, .0050, .0020, .0026), (0, .1712, -.166, .0008, .0008)], "bill", "jaw", 6)
    m.guide("roll", (0, .092, .050), (0, .062, .150), .036, .010, "ink", "body", .03)
    small(m, (0, .1880, -.086), (.74, .04, -.67), .0108, "white", "belly", (.024, .060, .014), (.030, .036, .018), (.036, .004, .000), "bill", "belly", (.044, .118, -.014), [
        ("ink", [(.010, .096), (.062, .076), (.128, .050)], .016, .013, .0036),
        ("white", [(-.016, .110), (.006, .101), (.030, .090)], .019, .015, .0052),
        ("wing", [(-.034, .118), (-.016, .111), (.004, .103)], .020, .019, .0066)],
        (.030, .122, -.018), .190, ("wing", "ink", "white", "belly"), (0, .072, .084), (0, .022, .176), .0105, "ink", "white", tail_out=(0, 1, .55), thick=.0034, toe=.027, thigh_r=(.016, .008))
    m.mark("bill", (0, .1732, -.176))
    m.mark("top", (0, .226, -.074))
    m.mark("back", (0, .140, .02))
    return m


def parrot():
    """The macaw: a great hooked bill, a bare white cheek, wings in three colours and a tail longer than itself."""
    m = Bird("parrot", 0.0066, 1300, {
        "body": ("e23d3f", "a92636"), "face": ("fff6e2", "dccbb0"), "mid": ("f7c63c", "cf952b"), "far": ("3f86c4", "2a5f96"), "bill": ("f6ead2", "cdb795"), "belly": ("e23d3f", "a92636"), "ink": INK, "foot": ("8b8288", "625a62")},
        ramp=.040, tie=.020)
    m.bone("body", None, (0, .180, .012))
    m.bone("head", "body", (0, .276, -.018))
    m.ball((0, .172, .010), (.066, .100, .062), "body", "body", .02, turn=(20, 0, 0))
    m.ball((0, .220, -.012), (.060, .064, .056), "body", "body", .03)
    m.roll((0, .236, -.010), (0, .306, -.026), .050, .048, "body", ("body", "head"), .03)
    m.ball((0, .332, -.030), (.060, .056, .062), "body", "head", .024)
    m.roll((0, .120, .050), (0, .060, .092), .040, .014, "body", "body", .04)
    m.ball((0, .170, -.052), (.060, .110, .052), "belly", how="paint", turn=(18, 0, 0))
    m.both(lambda s: m.ball((.044 * s, .322, -.066), (.030, .034, .034), "face", how="paint"))
    m.loft([(0, .3420, -.072, .0300, .0240, .0220), (0, .3440, -.096, .0260, .0260, .0200), (0, .3300, -.122, .0170, .0180, .0130), (0, .3060, -.133, .0085, .0090, .0070), (0, .2860, -.128, .0010, .0010)], "bill", "head", 9)
    m.bone("jaw", "head", (0, .3100, -.074))
    m.loft([(0, .3060, -.074, .0220, .0080, .0150), (0, .3000, -.096, .0170, .0060, .0100), (0, .2990, -.110, .0012, .0012)], "ink", "jaw", 7)
    m.guide("roll", (0, .150, .030), (0, .030, .105), .054, .012, "body", "body", .04)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, .3400, -.036), (.86, .02, -.50), .0118, lid="face", lash="ink", shine="face", show=.38, sides=9)
        m.leg(s, (.026, .092, .004), (.028, .046, .016), (.030, .009, .000), .0100, "foot", toe=.034, spread=22, hallux=.9, sides=5, toe_thick=.85)
        m.roll((.026 * s, .096, .004), (.028 * s, .048, .014), .030, .014, "body", ("body", "leg_" + n), .02)
        m.bone("fold_" + n, "body", (.058 * s, .240, -.004))
        m.wing(s, (.046, .234, -.006), (.160, .234, -.044), (.225, .234, -.030), .100, .180, "body", "far", "mid", under="mid", inner=4, outer=6, lead=.013, thick=.0035)
        m.plume(s, [(.026, .160), (.070, .088), (.112, .016)], .024, .021, .0055, "far", "fold_" + n, base=.8, tip_from=.55, rows=3, floor=.008, both=True, blunt=1.8)
        m.plume(s, [(-.002, .200), (.036, .146), (.072, .090)], .035, .030, .0075, "mid", "fold_" + n, base=.7, tip_from=.6, rows=3, floor=.008)
        m.plume(s, [(-.014, .244), (.004, .204), (.030, .160)], .036, .035, .0095, "body", "fold_" + n, base=.60, tip_from=.62, rows=3, floor=.008)
    m.both(side)
    m.bone("tail", "body", (0, .076, .080))
    # Its tail nearly reaches the ground behind it, and is laid on in three lengths.
    m.fan((0, .080, .076), [(0, .022, .330), (.014, .024, .262), (.028, .028, .186)], .0185, "body", (0, 1, .25), edge="far", thick=.0034, base=.8, tip_from=.6, blunt=1.7, bow=.2, rows=2, rib_too=False, stick=.012)
    m.mark("top", (0, .388, -.030))
    m.mark("back", (0, .240, .07))
    m.mark("bill", (0, .286, -.128))
    return m


def gull():
    """The seagull: a white boat with grey wings whose black tips cross over its tail, and a yellow bill with a red dot."""
    m = Bird("gull", 0.0062, 1250, {
        "white": ("fffef6", "d6dadb"), "grey": ("aab7c4", "7f8fa2"), "tip": ("3e3f4c", "292a35"), "bill": ("f8c640", "d1912c"), "red": ("e2483e", "aa2f35"), "ink": INK, "leg": ("f2a08a", "c97763")}, ramp=.040, tie=.020)
    m.bone("body", None, (0, .165, .010))
    m.bone("neck1", "body", (0, .200, -.076))
    m.bone("neck2", "neck1", (0, .236, -.094))
    m.bone("head", "neck2", (0, .272, -.104))
    m.ball((0, .158, .016), (.074, .064, .130), "white", "body", .03, turn=(8, 0, 0))
    m.ball((0, .172, -.060), (.068, .068, .066), "white", "body", .04)
    m.roll((0, .164, .080), (0, .168, .176), .046, .018, "white", "body", .05, flat=((0, 1, 0), .8))
    m.rope([(0, .186, -.070), (0, .220, -.092), (0, .250, -.102), (0, .284, -.112)], [.054, .042, .038, .037], "white", ["body", "neck1", "neck2", "head"], .045)
    m.ball((0, .304, -.120), (.043, .040, .050), "white", "head", .02)
    m.loft([(0, .3020, -.164, .0125, .0125, .0085), (0, .2990, -.190, .0092, .0100, .0060), (0, .2930, -.216, .0060, .0070, .0050), (0, .2800, -.2285, .0010, .0010)], "bill", "head", 7)
    m.bone("jaw", "head", (0, .2950, -.162))
    m.loft([(0, .2930, -.162, .0100, .0034, .0060), (0, .2890, -.190, .0070, .0026, .0064), (0, .2880, -.2130, .0010, .0010)], "bill", "jaw", 6)
    m.both(lambda s: m.bead((.0058 * s, .2855, -.196), (.0028, .0040, .0060), "red", "jaw", sides=6))
    m.guide("roll", (0, .164, .080), (0, .176, .260), .050, .010, "white", "body", .05)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, .3120, -.126), (.80, .08, -.58), .0098, lid="white", lash="ink", show=.38, sides=9)
        m.leg(s, (.030, .124, .014), (.032, .070, .030), (.034, .007, .008), .0062, "leg", toe=.046, spread=28, hallux=.3, web="leg", sides=5, toe_thick=.66)
        m.roll((.030 * s, .126, .014), (.032 * s, .080, .027), .030, .010, "white", ("body", "leg_" + n), .02)
        m.bone("fold_" + n, "body", (.062 * s, .196, -.036))
        m.wing(s, (.048, .204, -.036), (.215, .204, -.090), (.325, .204, -.060), .100, .150, "grey", "grey", None, under="white", inner=4, outer=6, lead=.016, thick=.004,
               turns=(-4.0, 10.0, 24.0, 70.0), hand_flight="tip", arm_tip="white", tip_at=.80, finger=.7)
        m.plume(s, [(.070, .186), (.150, .186), (.236, .196)], .013, .011, .0050, "tip", "fold_" + n, base=.8, tip_from=.55, rows=3, floor=.007, both=True, blunt=1.7)
        m.plume(s, [(.040, .176), (.090, .178), (.140, .188)], .024, .022, .0070, "white", "fold_" + n, base=.7, tip_from=.6, rows=2, floor=.008)
        m.plume(s, [(-.070, .190), (.010, .184), (.112, .192)], .035, .035, .0100, "grey", "fold_" + n, base=.60, tip_from=.62, rows=4, floor=.008)
    m.both(side)
    m.bone("tail", "body", (0, .170, .160))
    m.fan((0, .170, .158), [(0, .174, .242), (.015, .174, .240), (.030, .172, .234)], .018, "white", (0, 1, -.1), edge="white", thick=.003, base=.8, tip_from=.75, blunt=3.0, bow=.15, rows=1, rib_too=False, stick=.008)
    m.wake(.115)
    m.mark("top", (0, .345, -.118))
    m.mark("back", (0, .215, .02))
    m.mark("bill", (0, .280, -.2285))
    return m


MODELS = {"penguin": penguin, "penguin_chick": penguin_chick, "owl": owl, "woodpecker": woodpecker, "parrot": parrot, "gull": gull}
