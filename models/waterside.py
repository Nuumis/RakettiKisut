"""The animals of the shore: frog, turtle, snail, crab, seal, dolphin, otter, beaver and newt. Each is one skin of clay with a few
exact parts (eyes, whiskers, toes), made with the tools of birds.py. scripts/critters/small_body.gd and the script of each move them."""
import numpy as np

from birds import Bird, INK, WHITE, unit
from clay import F


class Beast(Bird):
    def ball_eye(self, at, r, way, bone, white="white", paint="ink", pupil=58, sides=9, spark=20):
        """A whole ball of an eye, on a stalk: a white one with a dark pupil that looks `way` (or all dark: white=None)."""
        self._cap(np.array(at, F), r, unit(way), 180.0, white or paint, bone, sides, 4)
        out = unit(way)
        if white:
            self._cap(np.array(at, F), r * 1.04, out, pupil, paint, bone, sides)
        self._cap(np.array(at, F), r * 1.09, unit(out + np.array([out[0] * .2, .55, 0], F)), spark, "white" if "white" in self.paints else "pale", bone, 6, 1)

    def smile(self, start, ways, thick=.0024, paint="ink", bone="head", up=.0006):
        """A line across the face, exactly on the skin: from `start` (inside the head) toward each of `ways`, mirrored."""
        line = []
        for x, y, z in [(-x, y, z) for x, y, z in reversed(ways) if x > 0] + list(ways):
            p, out = self.on_skin(start, (x, y, z))
            line.append(p + out * up)
        n = len(line)
        self.tube(line, [thick * (.55 if i in (0, n - 1) else 1.0) for i in range(n)], paint, bone, 5, 2)


def frog():
    """It sits: long legs folded beside it, eyes like marbles on its head, and a mouth from one side to the other."""
    m = Beast("frog", 0.0052, 1500, {
        "skin": ("86c45a", "54924a"), "spot": ("5fa24a", "3d7a44"), "belly": ("f7f0c4", "d8c88c"), "gold": ("ffcf4a", "e29f2a"), "ink": INK, "white": WHITE, "pink": ("f3a08e", "cf7a70")}, ramp=.026, tie=.014)
    m.bone("body", None, (0, .070, .040))
    m.bone("throat", "body", (0, .092, -.066))
    m.ball((0, .078, .024), (.078, .058, .092), "skin", "body", .02, turn=(24, 0, 0))
    m.ball((0, .112, -.046), (.080, .046, .068), "skin", "body", .035)
    m.ball((0, .098, -.066), (.056, .034, .046), "belly", "throat", .024)
    m.both(lambda s: m.ball((.049 * s, .150, -.052), (.030, .030, .030), "skin", "body", .018))
    m.ball((0, .058, -.066), (.090, .058, .100), "belly", how="paint")
    m.both(lambda s: m.ball((.078 * s, .124, -.070), (.014, .012, .020), "pink", how="paint"))
    for x, y, z, r in ((0, .132, .050, .020), (.040, .120, .040, .016), (-.040, .118, .050, .018), (.018, .104, .092, .015), (-.022, .150, .000, .014)):
        m.ball((x, y, z), r, "spot", how="paint")
    m.smile((0, .112, -.050), [(0, -.02, -1), (.45, .0, -.9), (.85, .06, -.55), (1, .20, -.20)], .0026, bone="body")

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (.040, .152, -.050), (.62, .30, -.72), .0230, iris="gold", lid="skin", show=.42, sides=10, pupil=52, spark=20, bone="body", look=(.55, .22, -.80))
        m.bone("arm_" + n, "body", (.054 * s, .088, -.040))
        m.rope([(.050 * s, .090, -.036), (.076 * s, .052, -.044), (.070 * s, .012, -.070)], [.020, .0135, .0110], "skin", "arm_" + n, .012)
        for turn in (-34, 0, 34):
            a = np.radians(turn + 14 * s)
            m.tube([(.070 * s, .010, -.070), (.070 * s + np.sin(a) * .018, .007, -.070 - np.cos(a) * .018), (.070 * s + np.sin(a) * .030, .006, -.070 - np.cos(a) * .030)], [.0052, .0042, .0068], "skin", "arm_" + n, 5, 1)
        m.bone("thigh_" + n, "body", (.052 * s, .054, .070))
        m.bone("shin_" + n, "thigh_" + n, (.100 * s, .052, -.004))
        m.bone("foot_" + n, "shin_" + n, (.082 * s, .016, .066))
        m.roll((.054 * s, .054, .066), (.096 * s, .056, .002), .036, .025, "skin", "thigh_" + n, .014)
        m.tube([(.0985 * s, .052, -.010), (.100 * s, .042, .014), (.092 * s, .030, .044), (.083 * s, .018, .070)], [.0150, .0185, .0150, .0128], "skin", "shin_" + n, 7, 2)
        m.tube([(.0835 * s, .018, .068), (.092 * s, .014, .040), (.104 * s, .0095, .008)], [.0125, .0110, .0092], "skin", "foot_" + n, 6, 2)
        tips = []
        for turn in (4, 26, 48):
            a = np.radians(turn * s)
            tip = np.array((.104 * s + np.sin(a) * .044, .006, .012 - np.cos(a) * .044), F)
            tips.append(tip)
            m.tube([(.104 * s, .009, .012), (.104 * s + np.sin(a) * .026, .007, .012 - np.cos(a) * .026), tip], [.0056, .0044, .0070], "skin", "foot_" + n, 5, 1)
        hub = np.array((.104 * s, .008, .012), F)
        m.sheet([[hub + (t - hub) * k for t in tips] for k in (.15, .45, .74)], "spot", "foot_" + n, (0, 1, 0), .003)
        m.ball((.100 * s, .070, -.004), (.018, .014, .020), "spot", how="paint")
        m.mark("tip_" + n, (.150 * s, .006, -.030))
    m.both(side)
    m.bone("tongue", "body", (0, .102, -.104))
    m.tube([(0, .102, -.100), (0, .103, -.170), (0, .103, -.262)], [.0080, .0062, .0070], "pink", "tongue", 6, 2)
    m.bead((0, .103, -.266), (.012, .009, .012), "pink", "tongue", sides=7)
    m.mark("top", (0, .182, -.05))
    return m


def turtle():
    """A dome of a shell with round fields on it, a wrinkled neck, a kind old face, and legs like tree stumps."""
    m = Beast("turtle", 0.0090, 1900, {
        "skin": ("9fc26a", "6d9150"), "shell": ("8a6a3e", "5f472c"), "field": ("c99a4e", "966b36"), "rim": ("ead9a0", "c4a868"), "ink": INK, "white": WHITE, "pink": ("eba58c", "c87c6c"), "nail": ("f4ead0", "cbbd9c")}, ramp=.045, tie=.022)
    m.bone("body", None, (0, .100, .010))
    m.ball((0, .104, .010), (.168, .128, .200), "shell", "body", .02)
    m.slice((0, .080, 0), (0, -1, 0))
    m.ball((0, .098, .010), (.196, .034, .230), "rim", "body", .016)
    m.ball((0, .070, .010), (.150, .040, .185), "rim", "body", .02)
    # The fields of the shell: five along its back, four on each side, with the dark of the shell showing between them.
    for z, r in ((-.136, .041), (-.053, .048), (.042, .050), (.136, .042)):
        y = .104 + .128 * np.sqrt(max(0.0, 1 - ((z - .010) / .200) ** 2))
        m.ball((0, y, z), (r * .98, .05, r * .86), "field", how="paint")
    for s in (-1, 1):
        for z in (-.094, -.008, .078, .150):
            k = np.sqrt(max(0.0, 1 - ((z - .010) / .200) ** 2))
            a = np.radians(43)
            m.ball((.168 * k * np.sin(a) * 1.18 * s, .104 + .128 * k * np.cos(a) * .98, z), (.049 * (.6 + .4 * k), .042 * (.6 + .4 * k), .042 * (.55 + .45 * k)), "field", how="paint", turn=(0, 0, -43 * s))
    m.bone("neck", "body", (0, .100, -.150))
    m.bone("head", "neck", (0, .140, -.240))
    m.rope([(0, .092, -.120), (0, .106, -.190), (0, .142, -.245)], [.050, .040, .042], "skin", ["body", "neck", "head"], .012)
    m.ball((0, .172, -.268), (.058, .052, .064), "skin", "head", .024)
    m.ball((0, .156, -.300), (.044, .034, .038), "skin", "head", .022)
    m.both(lambda s: m.ball((.046 * s, .150, -.292), (.014, .012, .016), "pink", how="paint"))
    m.smile((0, .160, -.290), [(0, -.26, -1), (.42, -.24, -.9), (.85, -.12, -.6), (1, .06, -.25)], .0026)
    m.both(lambda s: m.bead((.010 * s, .164, -.3365), (.0030, .0036, .0026), "ink", "head", sides=5))

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (.010, .182, -.270), (.74, .12, -.66), .0165, lid="skin", show=.40, sides=9, spark=24)
        m.bone("arm_" + n, "body", (.120 * s, .080, -.120))
        m.rope([(.108 * s, .084, -.108), (.158 * s, .060, -.146), (.172 * s, .026, -.166)], [.044, .042, .036], "skin", "arm_" + n, .012)
        m.bone("leg_" + n, "body", (.112 * s, .078, .124))
        m.rope([(.100 * s, .080, .118), (.144 * s, .058, .152), (.158 * s, .026, .172)], [.040, .038, .033], "skin", "leg_" + n, .012)
        for k, (x, z, b, r) in enumerate(((.172, -.166, "arm_", .036), (.158, .172, "leg_", .033))):
            for turn in (-38, 0, 38):
                a = np.radians(turn + 24 * s * (1 if k == 0 else .4))
                m.bead((x * s + np.sin(a) * r * 1.02, .012, z - np.cos(a) * r * 1.02), (.0090, .0076, .0110), "nail", b + n, turn=(0, -np.degrees(a), 0), sides=6)
    m.both(side)
    m.slice((0, .0015, 0), (0, -1, 0))
    m.bone("tail", "body", (0, .070, .200))
    m.roll((0, .072, .195), (0, .040, .268), .022, .005, "skin", "tail", .012)
    m.mark("top", (0, .24, 0))
    return m


def snail():
    """A cinnamon bun of a shell on a soft foot, two long eyes and a smile."""
    m = Beast("snail", 0.0080, 1700, {
        "skin": ("f6dcb8", "d0a988"), "shell": ("ffc95c", "e79f3c"), "stripe": ("ff9f4a", "d87936"), "ink": INK, "white": ("fffdf2", "e6dcc4"), "pink": ("f39a92", "d17a78")}, ramp=.040, tie=.030)
    m.bone("body", None, (0, .050, .050))
    m.bone("tail", "body", (0, .035, .140))
    m.bone("neck", "body", (0, .055, -.130))
    m.bone("head", "neck", (0, .125, -.215))
    m.rope([(0, .006, .300), (0, .024, .200), (0, .044, .060), (0, .048, -.080), (0, .066, -.170), (0, .120, -.216), (0, .166, -.236)], [.007, .032, .050, .052, .049, .044, .046], "skin",
           ["tail", "tail", "body", "body", "neck", "head", "head"], .02)
    m.ball((0, .186, -.246), (.058, .054, .058), "skin", "head", .02)
    # The skirt of its foot.
    m.ball((0, .016, .020), (.066, .018, .220), "skin", "body", .025)
    m.slice((0, .001, 0), (0, -1, 0))
    m.bone("shell", "body", (0, .080, .060))
    # The spiral: it winds inward, and stands out toward both sides.
    line, thick = [], []
    for k in range(22):
        a = np.radians(-150 + k * 42.0)
        r = .1050 * (1 - k / 21.0) ** 1.05
        line.append((0, .1950 + np.sin(a) * r, .0620 + np.cos(a) * r))
        thick.append(.0760 - .0021 * k if k < 19 else .036)
    m.rope(line, thick, "shell", "shell", .004, per=2)
    for s in (-1, 1):
        spiral = []
        for k in range(30):
            a = np.radians(-120 + k * 30.0)
            r = .124 * (1 - k / 30.0)
            spiral.append((.078 * s * (0.62 + .012 * k), .1950 + np.sin(a) * r, .0620 + np.cos(a) * r))
        m.rope(spiral, [.0150 - .00022 * k for k in range(30)], "stripe", how="paint", per=2)
    m.smile((0, .182, -.250), [(0, -.24, -1), (.30, -.22, -.95), (.62, -.06, -.8)], .0030)
    m.both(lambda s: m.ball((.044 * s, .186, -.280), (.013, .011, .013), "pink", how="paint"))

    def side(s):
        n = "l" if s < 0 else "r"
        m.bone("stalk_" + n, "head", (.026 * s, .222, -.248))
        m.bone("eye_" + n, "stalk_" + n, (.052 * s, .330, -.276))
        m.tube([(.024 * s, .214, -.246), (.036 * s, .270, -.256), (.052 * s, .326, -.276)], [.0160, .0110, .0120], "skin", "stalk_" + n, 7, 3)
        m.ball_eye((.052 * s, .340, -.279), .0250, (.12 * s, .10, -1.0), "eye_" + n, pupil=64)
        m.bone("feeler_" + n, "head", (.026 * s, .166, -.290))
        m.tube([(.024 * s, .166, -.288), (.036 * s, .158, -.322)], [.0080, .0062], "skin", "feeler_" + n, 5, 1)
    m.both(side)
    m.mark("top", (0, .36, -.1))
    return m


def crab():
    """As wide as it is cheerful: big claws, eyes on stalks, and six legs that go sideways."""
    m = Beast("crab", 0.0068, 2000, {
        "shell": ("ee5b45", "bd3a3a"), "pale": ("ffd9b0", "dfab84"), "spot": ("ff8a63", "d2604a"), "ink": INK, "white": ("fffdf2", "dcd8c8"), "pink": ("ffb09a", "dd8573")}, ramp=.034, tie=.016)
    m.bone("body", None, (0, .100, .000))
    m.ball((0, .104, .000), (.142, .070, .098), "shell", "body", .02)
    m.ball((0, .122, .010), (.118, .064, .086), "shell", "body", .03)
    m.ball((0, .068, -.022), (.150, .044, .120), "pale", how="paint")
    for x, z, r in ((.044, .030, .020), (-.052, .016, .023), (0, .062, .017), (.078, -.010, .013), (-.012, .004, .012)):
        m.ball((x, .182, z), (r, .03, r), "spot", how="paint")
    m.smile((0, .100, -.020), [(0, -.10, -1), (.28, -.09, -.95), (.62, .04, -.8)], .0028, bone="body")
    m.both(lambda s: m.ball((.066 * s, .108, -.084), (.014, .011, .014), "pink", how="paint"))

    def side(s):
        n = "l" if s < 0 else "r"
        m.bone("stalk_" + n, "body", (.040 * s, .166, -.052))
        m.tube([(.038 * s, .160, -.050), (.044 * s, .196, -.060), (.047 * s, .226, -.064)], [.0140, .0100, .0110], "shell", "stalk_" + n, 7, 2)
        m.ball_eye((.048 * s, .240, -.066), .0265, (.10 * s, .10, -1.0), "stalk_" + n, pupil=62)
        m.bone("arm_" + n, "body", (.118 * s, .098, -.052))
        m.bone("claw_" + n, "arm_" + n, (.196 * s, .128, -.118))
        m.rope([(.110 * s, .098, -.046), (.176 * s, .088, -.084), (.196 * s, .124, -.116)], [.024, .021, .020], "shell", "arm_" + n, .010)
        # The claw: a round fist, a finger that stays and one that snips.
        m.ball((.202 * s, .176, -.132), (.043, .055, .036), "shell", "claw_" + n, .012, turn=(0, 0, -8 * s))
        m.rope([(.224 * s, .206, -.134), (.236 * s, .244, -.140), (.214 * s, .276, -.146)], [.024, .018, .005], "shell", "claw_" + n, .012)
        m.bone("snip_" + n, "claw_" + n, (.184 * s, .206, -.132))
        m.rope([(.182 * s, .200, -.134), (.170 * s, .234, -.140), (.190 * s, .264, -.146)], [.020, .014, .004], "shell", "snip_" + n, .004)
        m.ball((.204 * s, .172, -.172), (.026, .032, .016), "spot", how="paint")
        for k, (z, out, fore) in enumerate(((-.030, .218, -.050), (.024, .232, .026), (.070, .212, .104))):
            b = "leg_%s%d" % (n, k + 1)
            m.bone(b, "body", (.110 * s, .092, z))
            m.rope([(.100 * s, .090, z), ((out * .76) * s, .124, (z + fore) / 2), (out * s, .060, fore), ((out + .012) * s, .004, fore)], [.017, .0145, .0110, .0045], "shell", b, .008)
    m.both(side)
    m.mark("top", (0, .27, 0))
    return m


def whiskers(m, at, lines, thick, paint, bone="head"):
    """Thin hairs, mirrored: each of `lines` is where one ends."""
    for s in (-1, 1):
        for x, y, z in lines:
            a = np.array((at[0] * s, at[1], at[2]), F)
            b = np.array((x * s, y, z), F)
            m.tube([a, (a + b) / 2 + np.array((0, .06 * abs(x - at[0]), 0), F), b], [thick, thick * .8, thick * .3], paint, bone, 4, 1)


def seal():
    """A grey pup of a seal, round as a sausage in the middle: great dark eyes, whiskers, and hands to clap with."""
    m = Beast("seal", 0.0145, 2100, {
        "fur": ("a9b2bd", "7b8594"), "pale": ("eceae0", "c3c4c2"), "spot": ("8791a0", "626c7e"), "ink": INK, "white": WHITE, "pink": ("eeb0a8", "c98a88")}, ramp=.075, tie=.050)
    m.bone("body", None, (0, .180, .060))
    m.bone("tail1", "body", (0, .150, .240))
    m.bone("tail2", "tail1", (0, .090, .440))
    m.bone("chest", "body", (0, .200, -.110))
    m.bone("head", "chest", (0, .330, -.250))
    m.rope([(0, .060, .600), (0, .082, .470), (0, .130, .290), (0, .172, .080), (0, .195, -.110), (0, .275, -.215), (0, .385, -.270)], [.045, .072, .128, .176, .170, .130, .122], "fur",
           ["tail2", "tail2", "tail1", "body", "chest", "chest", "head"], .02)
    m.ball((0, .425, -.290), (.132, .116, .128), "fur", "head", .04)
    m.both(lambda s: m.ball((.038 * s, .372, -.395), (.050, .042, .046), "pale", "head", .018))
    m.ball((0, .160, -.030), (.150, .120, .330), "pale", how="paint")
    m.ball((0, .270, -.280), (.110, .110, .110), "pale", how="paint")
    m.both(lambda s: m.ball((.036 * s, .372, -.415), (.056, .044, .056), "pale", how="paint"))
    for x, y, z, r in ((.070, .350, .040, .036), (-.090, .330, .100, .040), (.110, .290, .170, .030), (-.030, .345, -.050, .028), (.020, .285, .230, .034), (-.120, .270, -.020, .030), (.055, .200, .350, .024), (-.060, .225, .320, .028), (.075, .500, -.200, .022), (-.050, .510, -.190, .018)):
        m.ball((x, y, z), r, "spot", how="paint")
    m.both(lambda s: m.ball((.098 * s, .372, -.350), (.024, .018, .024), "pink", how="paint"))
    m.bead((0, .402, -.436), (.026, .019, .018), "ink", "head", sides=8)
    m.tube([(0, .388, -.440), (0, .362, -.441)], [.0045, .0035], "ink", "head", 4, 1)
    m.smile((0, .362, -.380), [(0, -.12, -1), (.50, -.30, -.85), (1.0, -.05, -.60)], .0048)
    whiskers(m, (.060, .368, -.420), ((.150, .392, -.420), (.158, .362, -.412), (.146, .334, -.404)), .0042, "ink")

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (.010, .440, -.300), (.58, .10, -.80), .0370, lid="fur", show=.38, sides=11, spark=24)
        m.bone("arm_" + n, "chest", (.135 * s, .130, -.130))
        m.bone("hand_" + n, "arm_" + n, (.200 * s, .060, -.130))
        m.rope([(.120 * s, .135, -.135), (.190 * s, .075, -.135), (.225 * s, .030, -.115), (.262 * s, .016, -.060)], [.060, .056, .060, .030], "fur", ["arm_" + n, "arm_" + n, "hand_" + n, "hand_" + n], .02, flat=((.35 * s, 1, 0), .42))
        m.bone("foot_" + n, "tail2", (.030 * s, .060, .590))
        m.rope([(.022 * s, .060, .580), (.062 * s, .058, .670), (.092 * s, .062, .755)], [.040, .052, .036], "fur", "foot_" + n, .016, flat=((0, 1, 0), .48))
    m.both(side)
    m.slice((0, .002, 0), (0, -1, 0))
    m.mark("top", (0, .54, -.29))
    return m


def dolphin():
    """The dolphin: a blue arc with a smile. Its middle is at the origin; the water carries it."""
    m = Beast("dolphin", 0.0240, 2000, {
        "back": ("6ba6cc", "4680a8"), "side": ("a7cfe2", "7aa9c2"), "belly": ("fbf8ea", "d5d8d4"), "ink": INK, "white": WHITE, "pink": ("eeb0a8", "c98a88")}, ramp=.13, tie=.09)
    m.bone("body", None, (0, .000, -.150))
    m.bone("head", "body", (0, .010, -.480))
    m.bone("tail1", "body", (0, .000, .180))
    m.bone("tail2", "tail1", (0, .010, .560))
    m.bone("fluke", "tail2", (0, .030, .930))
    m.rope([(0, -.010, -.760), (0, .010, -.560), (0, .000, -.200), (0, .000, .180), (0, .010, .560), (0, .030, .930), (0, .032, 1.000)], [.150, .215, .275, .240, .150, .062, .040], "back",
           ["head", "head", "body", "tail1", "tail2", "fluke", "fluke"], .04)
    m.ball((0, .040, -.720), (.172, .160, .150), "back", "head", .06)
    m.roll((0, -.050, -.820), (0, -.062, -1.060), .070, .044, "back", "head", .045, flat=((0, 1, 0), .78))
    m.ball((0, -.190, -.250), (.300, .170, .620), "side", how="paint")
    m.ball((0, -.250, -.300), (.270, .170, .640), "belly", how="paint")
    m.ball((0, -.110, -.980), (.120, .050, .240), "belly", how="paint")
    m.both(lambda s: m.ball((.150 * s, -.060, -.720), (.045, .035, .045), "pink", how="paint"))
    # The fin on its back leans backward like a wave.
    m.rope([(0, .210, .020), (0, .360, .070), (0, .470, .170), (0, .520, .250)], [.150, .115, .078, .046], "back", "body", .05, flat=((1, 0, 0), .34))
    m.smile((0, -.045, -.900), [(0, -.02, -1), (.32, .0, -.9), (.8, .02, -.42)], .0085)
    m.smile((0, -.030, -.740), [(1, -.16, -.40), (1, -.02, -.02)], .0085)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (0, .035, -.740), (.94, .12, -.42), .0400, lid="back", show=.36, sides=10, spark=24)
        m.bone("arm_" + n, "body", (.200 * s, -.120, -.330))
        m.loft([(.160 * s, -.090, -.345, .110, .040), (.260 * s, -.160, -.300, .100, .026), (.370 * s, -.225, -.215, .066, .016), (.450 * s, -.262, -.100, .002, .002)], "back", "arm_" + n, 8, 3)
        m.loft([(-.010 * s, .032, .960, .090, .040), (.110 * s, .034, 1.010, .105, .026), (.230 * s, .040, 1.090, .066, .015), (.320 * s, .046, 1.180, .003, .003)], "back", "fluke", 8, 3)
    m.both(side)
    m.mark("top", (0, .3, 0))
    return m


def low_beast(m, legs, coat, foot_paint, tail):
    """The four short legs and the bones an otter and a beaver have alike. legs: for front and back (hip, foot, thick, thin)."""
    def side(s):
        n = "l" if s < 0 else "r"
        for name, parent, (hip, foot, thick, thin) in (("arm_", "chest", legs[0]), ("leg_", "hip", legs[1])):
            h, f = (hip[0] * s, hip[1], hip[2]), (foot[0] * s, foot[1], foot[2])
            m.bone(name + n, parent, h)
            m.bone(("hand_" if name == "arm_" else "foot_") + n, name + n, (f[0], f[1] + thin * 1.3, f[2] + thin * .6))
            low = "hand_" if name == "arm_" else "foot_"
            m.roll(h, (f[0], f[1] + thin * 1.1, f[2] + thin * .6), thick, thin, coat, (name + n, low + n), .018)
            m.ball((f[0], f[1] + thin * .55, f[2] - thin * .4), (thin * 1.12, thin * .62, thin * 1.65), foot_paint, low + n, .010)
            for k in (-1, 0, 1):
                m.bead((f[0] + k * thin * .62, f[1] + thin * .42, f[2] - thin * (1.95 if k == 0 else 1.75)), (thin * .36, thin * .32, thin * .42), foot_paint, low + n, sides=5)
    m.both(side)


def otter():
    """The otter: a long brown stocking with a flat head, whiskers and a wise pale face. It has a mussel of its own."""
    m = Beast("otter", 0.0086, 2300, {
        "coat": ("946244", "694231"), "pale": ("efdcb8", "c8ab86"), "dark": ("5e3f34", "422b28"), "ink": INK, "white": WHITE, "shell": ("6f86b8", "4c608e"), "pink": ("eea295", "c87c76")}, ramp=.050, tie=.040)
    m.bone("body", None, (0, .140, .030))
    m.bone("hip", "body", (0, .140, .090))
    m.bone("chest", "body", (0, .145, -.050))
    m.bone("neck", "chest", (0, .170, -.150))
    m.bone("head", "neck", (0, .215, -.215))
    m.bone("tail1", "hip", (0, .135, .200))
    m.bone("tail2", "tail1", (0, .095, .310))
    m.bone("tail3", "tail2", (0, .055, .420))
    m.rope([(0, .024, .520), (0, .050, .420), (0, .092, .310), (0, .132, .195), (0, .140, .090), (0, .142, -.030), (0, .155, -.130), (0, .200, -.205), (0, .228, -.235)], [.010, .024, .040, .062, .082, .078, .076, .063, .062], "coat",
           ["tail3", "tail3", "tail2", "tail1", "hip", "body", "chest", "neck", "head"], .015)
    m.ball((0, .246, -.256), (.074, .058, .070), "coat", "head", .022)
    m.both(lambda s: m.ball((.022 * s, .224, -.318), (.031, .026, .026), "pale", "head", .012))
    m.ball((0, .115, -.090), (.062, .058, .190), "pale", how="paint")
    m.ball((0, .175, -.235), (.080, .050, .085), "pale", how="paint")
    m.both(lambda s: m.ball((.034 * s, .220, -.318), (.044, .030, .044), "pale", how="paint"))
    m.both(lambda s: m.ball((.064 * s, .290, -.236), (.019, .020, .011), "coat", "head", .008))
    m.both(lambda s: m.ball((.066 * s, .291, -.245), (.010, .011, .008), "pink", how="paint"))
    m.bead((0, .2440, -.3420), (.0190, .0130, .0110), "ink", "head", sides=8)
    m.tube([(0, .236, -.3440), (0, .222, -.3420)], [.0030, .0024], "ink", "head", 4, 1)
    m.smile((0, .216, -.300), [(0, -.02, -1), (.50, -.20, -.85), (1.0, .04, -.55)], .0028)
    whiskers(m, (.036, .222, -.334), ((.104, .238, -.330), (.108, .218, -.324), (.100, .200, -.318)), .0026, "white")
    m.both(lambda s: m.eye(s, (.004, .256, -.262), (.60, .14, -.78), .0170, lid="coat", show=.40, sides=9, spark=25))
    low_beast(m, (((.052, .120, -.125), (.060, .000, -.140), .036, .021), ((.056, .115, .120), (.064, .000, .122), .044, .023)), "coat", "dark", None)
    # The mussel lies on its chest when it floats on its back.
    m.bone("toy", "chest", (0, .062, -.060))
    for tilt in (-1, 1):
        m.loft([(0, .054 + tilt * .001, -.030, .004, .003), (0, .054 + tilt * .008, -.055, .024, .010 if tilt > 0 else .002, .002 if tilt > 0 else .010), (0, .054 + tilt * .006, -.085, .026, .009 if tilt > 0 else .002, .002 if tilt > 0 else .009), (0, .054, -.108, .006, .003)], "shell", "toy", 8, 2)
    m.mark("top", (0, .31, -.24))
    return m


def beaver():
    """The beaver: a round thoughtful builder with two orange teeth, a stick of its own and a tail like a paddle."""
    m = Beast("beaver", 0.0092, 2300, {
        "coat": ("a26b42", "744530"), "pale": ("d9b283", "ab805c"), "dark": ("54403c", "392a2b"), "ink": INK, "white": WHITE, "tooth": ("ffb04a", "de852f"), "bark": ("e8d3a4", "bfa372"), "pink": ("e79a8c", "c0746c")}, ramp=.055, tie=.040)
    m.bone("body", None, (0, .160, .040))
    m.bone("hip", "body", (0, .140, .090))
    m.bone("chest", "body", (0, .165, -.060))
    m.bone("neck", "chest", (0, .200, -.120))
    m.bone("head", "neck", (0, .235, -.150))
    m.bone("tail1", "hip", (0, .085, .200))
    m.bone("tail2", "tail1", (0, .050, .320))
    m.ball((0, .150, .070), (.128, .128, .148), "coat", "hip", .03)
    m.ball((0, .170, -.060), (.108, .108, .110), "coat", "chest", .05)
    m.ball((0, .265, -.170), (.092, .082, .092), "coat", "head", .045)
    m.ball((0, .234, -.238), (.064, .046, .046), "coat", "head", .028)
    m.both(lambda s: m.ball((.046 * s, .226, -.205), (.050, .044, .048), "coat", "head", .022))
    m.both(lambda s: m.ball((.082 * s, .326, -.138), (.021, .021, .013), "coat", "head", .010))
    m.both(lambda s: m.ball((.084 * s, .326, -.149), (.012, .012, .010), "pink", how="paint"))
    m.ball((0, .100, -.040), (.088, .080, .160), "pale", how="paint")
    m.ball((0, .218, -.262), (.070, .034, .056), "pale", how="paint")
    m.both(lambda s: m.ball((.070 * s, .230, -.225), (.017, .013, .017), "pink", how="paint"))
    m.bead((0, .2680, -.2790), (.0230, .0160, .0130), "ink", "head", sides=8)
    m.smile((0, .226, -.225), [(0, -.14, -1), (.45, -.18, -.85), (.95, .06, -.55)], .0030)
    for s in (-1, 1):
        m.loft([(.0088 * s, .2220, -.2770, .0080, .0045), (.0088 * s, .2060, -.2800, .0078, .0042), (.0088 * s, .1960, -.2790, .0066, .0034)], "tooth", "head", 6, 1)
    whiskers(m, (.040, .236, -.268), ((.112, .252, -.258), (.114, .230, -.252)), .0028, "dark")
    m.both(lambda s: m.eye(s, (.002, .284, -.185), (.58, .12, -.80), .0240, lid="coat", show=.42, sides=11, spark=25))
    # The tail: a flat dark paddle with a net of lines pressed into it.
    m.roll((0, .100, .170), (0, .056, .290), .060, .030, "coat", "tail1", .04, flat=((0, 1, 0), .7))
    m.ball((0, .046, .405), (.100, .017, .146), "dark", "tail2", .012, turn=(-5, 0, 0))
    for k in range(6):
        z = .304 + k * .041
        w = .098 * np.sqrt(max(0.0, 1 - ((z - .405) / .143) ** 2)) + .001
        m.tube([(-w * .9, .055, z + .012), (0, .066, z), (w * .9, .055, z + .012)], [.0020, .0030, .0020], "coat", "tail2", 4, 1)
    low_beast(m, (((.070, .125, -.105), (.072, .000, -.135), .042, .022), ((.082, .110, .100), (.094, .000, .060), .056, .028)), "coat", "dark", None)
    # A stick with its bark gnawed off in the middle. It is only there while it gnaws.
    m.bone("toy", "chest", (0, .180, -.190))
    m.tube([(-.130, .176, -.196), (-.050, .182, -.190)], [.0140, .0130], "dark", "toy", 6, 1)
    m.tube([(-.052, .182, -.190), (.052, .182, -.190)], [.0095, .0095], "bark", "toy", 6, 1)
    m.tube([(.050, .182, -.190), (.135, .188, -.188)], [.0130, .0120], "dark", "toy", 6, 1)
    m.mark("top", (0, .36, -.15))
    return m


def newt():
    """The crested newt, a dragon that fits in one's hand: head held high, a comb of leaves from its neck to the tip of its tail,
    and toes it seems to be proud of."""
    m = Beast("newt", 0.0066, 2000, {
        "skin": ("3f3a4a", "2a2633"), "spot": ("ffc53d", "e2962a"), "fin": ("ff9f43", "d97534"), "belly": ("ffb066", "dd8343"), "gold": ("ffd75a", "e8a534"), "ink": INK, "white": WHITE, "pink": ("f59a8c", "c96e6c")}, ramp=.034, tie=.030)
    m.bone("body", None, (0, .060, -.035))
    m.bone("head", "body", (0, .088, -.104))
    m.bone("hip", "body", (0, .056, .050))
    m.bone("tail1", "hip", (0, .044, .115))
    m.bone("tail2", "tail1", (0, .032, .195))
    m.bone("tail3", "tail2", (0, .038, .270))
    m.rope([(0, .082, .345), (0, .050, .290), (0, .034, .215), (0, .040, .135), (0, .054, .055), (0, .060, -.035), (0, .080, -.095), (0, .104, -.130)], [.005, .012, .020, .030, .042, .046, .038, .036], "skin",
           ["tail3", "tail3", "tail2", "tail1", "hip", "body", "head", "head"], .010)
    m.ball((0, .122, -.150), (.068, .052, .058), "skin", "head", .018)
    m.ball((0, .106, -.182), (.056, .032, .036), "skin", "head", .016)
    m.ball((0, .026, -.040), (.044, .026, .150), "belly", how="paint")
    m.ball((0, .078, -.178), (.074, .026, .060), "belly", how="paint")
    m.ball((0, .052, -.120), (.030, .040, .040), "belly", how="paint")
    for x, y, z, r in ((.034, .084, -.030, .014), (-.036, .080, -.012, .015), (.036, .070, .026, .013), (-.032, .076, .046, .012), (.026, .064, .078, .012), (-.024, .056, .104, .011), (.020, .050, .140, .011), (-.016, .044, .172, .010), (.014, .040, .214, .009), (-.012, .046, .250, .008), (.030, .166, -.166, .010), (-.034, .160, -.120, .011)):
        m.ball((x, y, z), (r, r * 1.2, r * 1.35), "spot", how="paint")
    m.smile((0, .110, -.154), [(0, -.16, -1), (.45, -.14, -.9), (.88, .02, -.62), (1.0, .16, -.34)], .0030)
    m.both(lambda s: m.ball((.056 * s, .100, -.176), (.012, .011, .014), "pink", how="paint"))
    # The comb: small round leaves, each on the bone below it, so that it bends with the back.
    for z, y, h, bone in ((-.082, .114, .020, "body"), (-.048, .102, .030, "body"), (-.010, .100, .034, "body"), (.030, .094, .032, "hip"), (.068, .084, .028, "hip"),
                          (.104, .070, .028, "tail1"), (.140, .060, .031, "tail1"), (.176, .052, .032, "tail1"), (.212, .048, .030, "tail2"), (.246, .049, .026, "tail2"), (.280, .056, .021, "tail3"), (.310, .068, .015, "tail3")):
        w = .023 if h > .018 else .017
        m.fin([(0, y - .012, z - w), (0, y + h * .52, z - w * .52), (0, y + h * .98, z + w * .10), (0, y + h * .92, z + w * .62), (0, y + h * .35, z + w * .95), (0, y - .012, z + w)], "fin", bone, .010)

    def side(s):
        n = "l" if s < 0 else "r"
        m.eye(s, (.014, .138, -.150), (.62, .36, -.70), .0265, iris="gold", lid="skin", show=.44, sides=11, pupil=47, spark=20, look=(.64, .24, -.73))
        for name, parent, z, fore in (("arm_", "body", -.070, -.034), ("leg_", "hip", .058, .020)):
            b = name + n
            m.bone(b, parent, (.032 * s, .054, z))
            m.rope([(.026 * s, .056, z), (.074 * s, .056, z + fore * .3), (.086 * s, .010, z + fore)], [.0175, .0135, .0105], "skin", b, .010)
            for turn in (-44, -8, 28):
                a = np.radians(turn + 26 * s)
                end = np.array((.086 * s + np.sin(a) * .030, .006, z + fore - np.cos(a) * .030), F)
                m.tube([(.086 * s, .009, z + fore), end], [.0066, .0072], "spot", b, 5, 1)
    m.both(side)
    m.mark("top", (0, .17, -.15))
    return m


MODELS = {"frog": frog, "turtle": turtle, "snail": snail, "crab": crab, "seal": seal, "dolphin": dolphin, "otter": otter, "beaver": beaver, "newt": newt}
