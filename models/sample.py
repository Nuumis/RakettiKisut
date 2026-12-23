"""A sample for trying the clay (scripts/studio.gd --model=sample_fox)."""
from clay import Model


def fox():
    m = Model("sample_fox", cell=0.010, tris=2200, tie=0.02, paints={
        "fur": ("e27b3a", "b2562a"), "white": ("fffbe8", "d8cba6"), "sock": ("5a3a2c", "3b241c"), "eye": ("2b1a14", "1a0f0b"), "shine": ("ffffff", "ffffff")})
    m.bone("hips", None, (0, .30, .15))
    m.bone("chest", "hips", (0, .31, -.05))
    m.bone("neck", "chest", (0, .36, -.16))
    m.bone("head", "neck", (0, .45, -.22))
    m.bone("tail", "hips", (0, .33, .24))
    m.bone("tail2", "tail", (0, .33, .40))
    m.rope([(0, .30, .20), (0, .305, .06), (0, .30, -.08), (0, .32, -.16)], [.078, .080, .092, .074], "fur", ["hips", "hips", "chest", "chest"], .03)
    m.roll((0, .33, -.15), (0, .43, -.215), .066, .056, "fur", ("neck", "head"), .04)
    m.ball((0, .465, -.235), (.088, .074, .080), "fur", "head", .02)
    m.both(lambda s: m.ball((.050 * s, .440, -.250), (.045, .038, .045), "white", "head", .02))
    m.roll((0, .452, -.29), (0, .438, -.365), .034, .015, "fur", "head", .03)
    m.ball((0, .420, -.31), (.026, .018, .050), "white", "head", .015)
    m.ball((0, .26, -.17), (.05, .08, .06), "white", "chest", .02, how="paint")
    m.rope([(0, .33, .22), (0, .31, .32), (0, .33, .46), (0, .40, .58)], [.030, .062, .072, .018], "fur", ["tail", "tail", "tail2", "tail2"], .02)
    m.ball((0, .405, .575), (.09, .09, .085), "white", "tail2", how="paint")

    def side(s):
        n = "l" if s < 0 else "r"
        m.bone("arm_" + n, "chest", (.05 * s, .27, -.12))
        m.bone("paw_" + n, "arm_" + n, (.05 * s, .14, -.12))
        m.bone("thigh_" + n, "hips", (.055 * s, .28, .17))
        m.bone("shin_" + n, "thigh_" + n, (.055 * s, .17, .14))
        m.bone("foot_" + n, "shin_" + n, (.055 * s, .09, .21))
        m.roll((.045 * s, .28, -.12), (.050 * s, .14, -.115), .040, .024, "fur", "arm_" + n, .03)
        m.roll((.050 * s, .14, -.115), (.050 * s, .025, -.125), .024, .020, "sock", "paw_" + n, .008)
        m.ball((.050 * s, .020, -.138), (.024, .020, .034), "sock", "paw_" + n, .01)
        m.ball((.052 * s, .255, .165), (.045, .075, .062), "fur", "thigh_" + n, .03)
        m.roll((.055 * s, .19, .145), (.055 * s, .095, .205), .032, .020, "fur", "shin_" + n, .02)
        m.roll((.055 * s, .095, .205), (.055 * s, .025, .185), .019, .018, "sock", "foot_" + n, .008)
        m.ball((.055 * s, .020, .168), (.024, .020, .036), "sock", "foot_" + n, .01)
        m.roll((.056 * s, .515, -.215), (.074 * s, .600, -.205), .036, .008, "fur", "head", .015, flat=((0, .1, 1), .45))
        m.ball((.071 * s, .578, -.222), (.018, .034, .012), "sock", "head", how="paint")
        m.bead((.046 * s, .474, -.300), (.0125, .0165, .008), "eye", "head", turn=(0, -28 * s, 0))
        m.bead((.044 * s + .004, .481, -.3075), .0042, "shine", "head", sides=6)
    m.both(side)
    m.bead((0, .447, -.378), (.014, .011, .010), "eye", "head")
    m.mark("top", (0, .54, -.22))
    return m


MODELS = {"sample_fox": fox}
