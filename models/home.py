"""What is in her home and has soft or carved edges (scripts/home/): everything else there is made
with scripts/home/paint.gd. See clay.py for how these are made.
"""
import numpy as np
from clay import Model, F

GOLD = ("f0c75e", "c08a3a")
WOOD = ("b98253", "835539")
DARK = ("7d5236", "57362a")
CREAM = ("f7efcf", "d8c49a")
SCARLET = ("da2c38", "a31f33")
LINEN = ("f1e4c6", "cfb892")
LINE = ("4a2f26", "35211b")
PINK = ("f0a79a", "cf807a")


def face(m, x, y, out=0.0, back=0.0):
    """The place on the front of the clay made so far at (x, y), `out` metres in front of it."""
    z = np.linspace(-0.6, back, 700)
    d = m._shape_at(np.stack([np.full_like(z, x), np.full_like(z, y), z], -1).astype(F))
    k = int(np.argmax(d < 0.0)) if (d < 0.0).any() else len(z) - 1
    return (x, y, float(z[k]) - out)


def cat_head(m, at, fur, light, mark, inner, eyes="shut", ears=1.0):
    """A cat's head as big as the child's with her hair on, so that every hat sits on it as on her."""
    _, y, z = at
    m.ball((0, y, z), (.200, .172, .182), fur)
    m.both(lambda s: m.ball((s * .092, y - .062, z - .080), (.098, .078, .088), fur, melt=.05))
    m.both(lambda s: m.ball((s * .036, y - .066, z - .166), (.050, .040, .040), light, melt=.018))
    m.ball((0, y - .100, z - .140), (.046, .030, .040), light, melt=.02)

    def ear(s):
        m.roll((s * .112, y + .092, z + .006), (s * .158, y + .222 + .02 * ears, z + .008), .086, .020, fur, melt=.045, flat=((0, 0, 1), .62))
        m.roll((s * .124, y + .118, z - .040), (s * .158, y + .222, z - .024), .038, .008, inner, how="paint")
        m.roll((s * .126, y + .122, z - .058), (s * .157, y + .214, z - .034), .022, .006, inner, how="cut", melt=.012)
    m.both(ear)
    # Three stripes on the forehead and two on each cheek.
    for x, tall in ((0, .075), (-.052, .055), (.052, .055)):
        m.roll((x, y + .150, z - .11), (x * .8, y + .150 - tall, z - .19), .019, .006, mark, how="paint")
    m.both(lambda s: [m.roll((s * .205, y - .02 - k * .045, z - .06), (s * .140, y - .028 - k * .040, z - .15), .013, .004, mark, how="paint") for k in range(2)])


def face_lines(m, at, eyes, line, nose, whiskers=True):
    _, y, z = at
    p = face(m, 0, y - .040, .004)
    m.bead(p, (.019, .013, .012), nose)
    for s in (-1, 1):
        m.tube([face(m, 0, y - .052, .001), face(m, s * .010, y - .078, .002), face(m, s * .034, y - .088, .002), face(m, s * .052, y - .078, .001)], [.0045, .005, .0045, .003], line)
        if eyes == "shut":
            m.tube([face(m, s * (.082 + dx), y + .008 + up, .002) for dx, up in ((-.036, -.010), (-.020, .006), (0, .011), (.020, .006), (.036, -.010))], [.003, .006, .007, .006, .003], line)
        elif eyes == "buttons":
            c = face(m, s * .078, y + .012, .004)
            turn = (0, s * 24, 0)
            m.bead(c, (.026, .026, .009), line, turn=turn, sides=14)
            for dx, dy in ((-.007, -.007), (.007, -.007), (-.007, .007), (.007, .007)):
                m.bead((c[0] + dx, c[1] + dy, c[2] - .008), .0032, nose, sides=6)
        if whiskers:
            for k in range(2):
                a = face(m, s * .078, y - .058 - k * .020, .001)
                b = face(m, s * .140, y - .050 - k * .030, .006)
                m.tube([a, b, (s * .235, y - .046 - k * .046, b[2] + .045)], [.0032, .0030, .0014], line, sides=4)


def cat_stand():
    """A carved cat's head on a turned foot, for a hat. Its middle, where the hat sits, is the mark `head`."""
    m = Model("home_cat_head", cell=.0088, tris=1500, paints={"wood": ("e2a765", "ae7445"), "light": CREAM, "mark": ("c17c45", "8f5735"), "inner": PINK, "line": LINE, "foot": DARK, "nose": ("e2766c", "b4524f")})
    at = (0, .262, .010)
    m.drum((0, 0, .02), (0, .022, .02), .098, .092, "foot", soft=.009)
    m.drum((0, .020, .02), (0, .045, .02), .066, .044, "foot", melt=.02, soft=.008)
    m.ring((0, .052, .02), .036, .014, "foot", melt=.01)
    m.drum((0, .045, .02), (0, .13, .02), .034, .046, "foot", melt=.012)
    cat_head(m, at, "wood", "light", "mark", "inner")
    face_lines(m, at, "shut", "line", "nose")
    m.mark("head", (0, .250, 0))
    return m


def dummy():
    """A dress form: a cat sewn of linen, on a turned post. Its body is a little thinner than the child's; the
    ground under the child's feet is the mark `feet`."""
    m = Model("home_dummy", cell=.0095, tris=2600, paints={"linen": LINEN, "light": ("fff6dc", "ddc9a2"), "mark": ("dcc49b", "b6976f"), "inner": PINK, "line": LINE, "wood": WOOD, "stitch": ("d9534f", "a83a40"), "brass": GOLD})
    up = .048
    m.ball((0, .540 + up, .004), (.088, .072, .066), "linen")
    m.roll((-.078, .574 + up, .004), (.078, .574 + up, .004), .034, paint="linen", melt=.03)
    m.ball((0, .470 + up, .002), (.073, .060, .060), "linen", melt=.04)
    m.ball((0, .405 + up, .004), (.086, .062, .070), "linen", melt=.04)
    m.slice((0, .358 + up, 0), (0, -1, 0))
    m.roll((0, .58 + up, .004), (0, .68 + up, .008), .036, .034, "linen", melt=.03)
    head = (0, .806 + up, .012)
    cat_head(m, head, "linen", "light", "mark", "inner", ears=.8)
    m.both(lambda s: m.drum((s * .088, .572 + up, .004), (s * .112, .572 + up, .004), .033, .030, "wood", soft=.006))
    # The cap under it, the post and the foot.
    m.drum((0, .345 + up, .004), (0, .362 + up, .004), .078, .084, "wood", soft=.006)
    m.drum((0, .03, .004), (0, .41, .004), .015, .015, "wood")
    m.ball((0, .245, .004), (.026, .020, .026), "wood", melt=.012)
    m.ring((0, .330, .004), .017, .009, "brass", melt=.004)
    m.drum((0, .010, .004), (0, .046, .004), .178, .170, "wood", soft=.011)
    m.ball((0, .046, .004), (.055, .026, .055), "wood", melt=.03)
    for k in range(4):
        a = np.pi / 4 + k * np.pi / 2
        m.ball((np.sin(a) * .145, .012, .004 + np.cos(a) * .145), (.024, .014, .024), "wood", melt=.012)
    face_lines(m, head, "buttons", "line", "stitch", whiskers=False)
    # Seams with red thread: down the front, and round the waist.
    for k in range(9):
        y = .600 + up - k * .026
        p = face(m, 0, y, .0005)
        m.tube([(p[0] - .008, p[1] + .004, p[2]), (p[0] + .008, p[1] - .004, p[2])], .0026, "stitch", sides=5, per=1)
    # A heart of cloth on its chest.
    c = face(m, .040, .545 + up, .001)
    for dx in (-.007, .007):
        m.bead((c[0] + dx, c[1] + .005, c[2]), (.011, .011, .006), "stitch", sides=8)
    m.bead((c[0], c[1] - .006, c[2]), (.011, .012, .006), "stitch", turn=(0, 0, 45), sides=8)
    m.mark("feet", (0, up, 0))
    m.mark("head", (0, .8 + up, 0))
    return m


def crest():
    """The carving on top of the big mirror: a cat's face with a bow, between two twigs with leaves and hearts."""
    m = Model("home_crest", cell=.0085, tris=2800, paints={"gold": GOLD, "light": ("fbe08a", "d3a24a"), "deep": ("c98f3e", "97642f"), "bow": SCARLET, "inner": PINK, "line": LINE})
    y = .175
    m.ball((0, y, .02), (.150, .128, .080), "gold")
    m.both(lambda s: m.ball((s * .068, y - .045, -.025), (.072, .056, .045), "gold", melt=.04))
    m.both(lambda s: m.ball((s * .027, y - .048, -.068), (.036, .029, .026), "light", melt=.014))

    def ear(s):
        m.roll((s * .088, y + .078, .02), (s * .126, y + .188, .02), .054, .013, "gold", melt=.03, flat=((0, 0, 1), .5))
        m.roll((s * .093, y + .092, -.004), (s * .121, y + .168, -.002), .026, .007, "deep", how="paint")
        m.roll((s * .094, y + .094, -.016), (s * .120, y + .164, -.008), .015, .005, how="cut", melt=.01)
        # The twig: up and out, then curling in on itself.
        line = [(s * .10, y - .075, .012), (s * .20, y - .035, -.006), (s * .32, y - .060, -.004), (s * .43, y - .092, .000), (s * .515, y - .070, .000),
                (s * .530, y - .020, -.004), (s * .492, y + .000, -.008), (s * .468, y - .026, -.008)]
        m.rope(line, [.030, .028, .024, .021, .019, .016, .014, .012], "gold", melt=.02)
        for at, to, wide in (((.165, -.02), (.215, .085), .030), ((.255, -.035), (.330, .050), .028), ((.235, -.055), (.255, -.125), .024), ((.350, -.07), (.420, .012), .024), ((.340, -.075), (.375, -.140), .022)):
            a = np.array([s * at[0], y + at[1], .0])
            b = np.array([s * to[0], y + to[1], -.008])
            mid = (a + b) * .5
            m.roll(a, mid, .009, wide, "gold", melt=.012, flat=((0, 0, 1), .42))
            m.roll(mid, b, wide, .005, "gold", melt=.012, flat=((0, 0, 1), .42))
            m.roll(a + (0, 0, -.018), b + (0, 0, -.010), .0045, .003, how="cut", melt=.006)
        # Its berries, and half of the bow.
        for bx, by, r in ((.455, .055, .017), (.300, .072, .014), (.565, -.045, .014)):
            m.ball((s * bx, y + by, -.004), r, "light", melt=.004)
        m.roll((s * .012, y - .138, -.058), (s * .082, y - .118, -.050), .020, .044, "bow", melt=.012, flat=((0, 0, 1), .55))
        m.ball((s * .075, y - .118, -.082), (.026, .018, .014), how="cut", melt=.014)
        m.roll((s * .014, y - .150, -.050), (s * .058, y - .215, -.036), .015, .026, "bow", melt=.012, flat=((0, 0, 1), .4))
    m.both(ear)
    m.ball((0, y - .138, -.062), (.024, .026, .022), "bow", melt=.006)
    p = face(m, 0, y - .026, .002)
    m.bead(p, (.014, .010, .009), "bow")
    for s in (-1, 1):
        m.tube([face(m, 0, y - .036, .001), face(m, s * .008, y - .056, .001), face(m, s * .026, y - .062, .001), face(m, s * .038, y - .054, .001)], [.0035, .004, .0035, .002], "line")
        m.tube([face(m, s * (.060 + dx), y + .012 + up, .001) for dx, up in ((-.026, -.008), (-.014, .004), (0, .008), (.014, .004), (.026, -.008))], [.002, .0045, .005, .0045, .002], "line")
    for x, tall in ((0, .05), (-.036, .036), (.036, .036)):
        m.roll((x, y + .112, -.05), (x * .8, y + .112 - tall, -.10), .012, .004, "deep", how="paint")
    return m


def _stripes(n, turn=0.0):
    """Paints every other of `n` upright stripes round y."""
    return lambda p: -np.sin(np.arctan2(p[:, 0], p[:, 2]) * n + turn) * .02


def hatbox():
    m = Model("home_hatbox", cell=.0085, tris=1100, paints={"one": CREAM, "two": SCARLET, "inside": ("a33a3f", "7a2832"), "gold": GOLD})
    m.drum((0, .004, 0), (0, .225, 0), .178, .182, "one", soft=.012)
    m.shape(_stripes(9), (-.3, 0, -.3), (.3, .3, .3), "two", how="paint", melt=0)
    m.drum((0, .035, 0), (0, .32, 0), .158, .160, "inside", soft=.012, how="cut", melt=.004)
    m.drum((0, .030, 0), (0, .240, 0), .163, .163, "inside", how="paint")
    m.ring((0, .024, 0), .180, .008, "gold", melt=.006)
    return m


def hatbox_lid():
    m = Model("home_hatbox_lid", cell=.0085, tris=1500, paints={"one": SCARLET, "ribbon": ("87c38f", "549971"), "inside": ("a33a3f", "7a2832"), "gold": GOLD})
    m.drum((0, 0, 0), (0, .062, 0), .194, .190, "one", soft=.018)
    m.drum((0, -.03, 0), (0, .034, 0), .180, .180, "inside", how="cut", melt=.004)
    m.ring((0, .008, 0), .193, .007, "gold", melt=.005)
    # The ribbon across, and a bow.
    m.slab((0, .061, 0), (.046, .012, .384), "ribbon", soft=.005, melt=.004)
    m.slab((0, .061, 0), (.384, .012, .046), "ribbon", soft=.005, melt=.004)

    def half(s):
        m.roll((s * .014, .082, 0), (s * .100, .120, .004), .020, .050, "ribbon", melt=.012, flat=((0, 0, 1), .75))
        m.ball((s * .098, .119, 0), (.042, .026, .08), how="cut", melt=.008, turn=(0, 0, s * 24))
        m.roll((s * .012, .076, -.012), (s * .090, .068, -.096), .013, .025, "ribbon", melt=.01, flat=((0, 1, 0), .4))
    m.both(half)
    m.ball((0, .084, -.004), (.026, .024, .024), "ribbon", melt=.006)
    return m


def pouf():
    """A round stuffed seat with a button in the middle and a skirt with points."""
    m = Model("home_pouf", cell=.0135, tris=1900, paints={"cloth": ("87c38f", "549971"), "band": CREAM, "button": SCARLET, "foot": DARK, "deep": ("64a878", "3f805f")})
    for k in range(5):
        a = k * np.pi * 2 / 5
        m.ball((np.sin(a) * .27, .024, np.cos(a) * .27), (.034, .034, .034), "foot")
    m.drum((0, .035, 0), (0, .235, 0), .335, .345, "cloth", soft=.03, melt=.01)
    m.ball((0, .238, 0), (.372, .078, .372), "cloth", melt=.03)
    m.shape(lambda p: p[:, 1] - (.075 + .030 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9))), (-.5, 0, -.5), (.5, .2, .5), "band", how="paint", melt=0)
    for k in range(10):
        a = k * np.pi * 2 / 10
        m.rope([(np.sin(a) * .03, .312, np.cos(a) * .03), (np.sin(a) * .20, .305, np.cos(a) * .20), (np.sin(a) * .325, .290, np.cos(a) * .325)], [.010, .010, .004], "deep", how="cut", melt=.03)
    m.ring((0, .180, 0), .350, .011, "band", melt=.01)
    m.ball((0, .306, 0), (.05, .024, .05), how="cut", melt=.05)
    m.ball((0, .288, 0), (.034, .018, .034), "button", melt=.004)
    return m



def _button(m, x, y, paint, deep=.05, size=.022):
    """A button pulled deep into a stuffed back."""
    p = face(m, x, y, 0, .4)
    m.ball((x, y, p[2] - .004), (deep, deep, .026), how="cut", melt=.05)
    q = face(m, x, y, -.004, .4)
    m.bead(q, (size, size, .010), paint, sides=8)


def sofa():
    """For two: its back is two cats who sit side by side. The seat is .30 high, its front is -z."""
    m = Model("home_sofa", cell=.021, tris=3600, paints={"cloth": ("c8444a", "8f2c3a"), "seat": ("d65a58", "9c3743"), "piping": CREAM, "inner": PINK, "button": GOLD, "foot": DARK})
    m.slab((0, .165, .02), (1.62, .17, .66), "cloth", soft=.05)
    m.both(lambda s: m.slab((s * .405, .262, -.035), (.79, .115, .66), "seat", soft=.05, melt=.004))
    # The back leans a little; a round head with two ears for each of the two.
    m.slab((0, .47, .292), (1.62, .46, .17), "cloth", soft=.07, melt=.03, turn=(-7, 0, 0))

    def side(s):
        m.ball((s * .405, .660, .318), (.415, .180, .098), "cloth", melt=.05)
        for t in (-1, 1):
            m.roll((s * .405 + t * .235, .760, .325), (s * .405 + t * .300, .900, .330), .105, .026, "cloth", melt=.05, flat=((0, 0, 1), .6))
            m.roll((s * .405 + t * .245, .790, .262), (s * .405 + t * .292, .872, .280), .050, .012, "inner", how="paint")
        # The arm: a roll with a spiral at its front end.
        m.slab((s * .855, .255, .0), (.150, .36, .70), "cloth", soft=.05, melt=.02)
        m.roll((s * .875, .440, -.33), (s * .875, .455, .32), .100, .096, "cloth", melt=.03)
        m.drum((s * .875, .440, -.425), (s * .875, .440, -.30), .070, .070, "seat", soft=.012, how="paint")
    m.both(side)
    m.slice((0, .0, -.415), (0, 0, -1), .02)
    m.both(lambda s: m.ring((s * .875, .440, -.408), .078, .011, "piping", turn=(90, 0, 0), melt=.004))
    m.both(lambda s: m.bead((s * .875, .440, -.414), (.022, .022, .012), "button"))
    for x in (-.62, -.405, -.19, .19, .405, .62):
        _button(m, x, .640, "button")
    for x in (-.51, -.30, .30, .51):
        _button(m, x, .500, "button")
    m.both(lambda s: [m.drum((s * .74, 0, z), (s * .74, .09, z), .028, .042, "foot", soft=.008) for z in (-.28, .27)])
    m.mark("seat", (.40, .318, -.06))
    m.mark("seat2", (-.40, .318, -.06))
    return m


def armchair():
    """A deep chair with wings and ears. The seat is .30 high, its front is -z."""
    m = Model("home_armchair", cell=.0165, tris=3000, paints={"cloth": ("e7a13f", "b06e30"), "seat": ("f2b958", "c08439"), "piping": CREAM, "inner": PINK, "button": SCARLET, "foot": DARK})
    m.slab((0, .165, .02), (.66, .17, .60), "cloth", soft=.05)
    m.slab((0, .262, -.04), (.56, .125, .60), "seat", soft=.055, melt=.004)
    m.slab((0, .52, .275), (.62, .56, .16), "cloth", soft=.07, melt=.03, turn=(-9, 0, 0))
    m.ball((0, .760, .325), (.330, .150, .095), "cloth", melt=.05)

    def side(s):
        m.roll((s * .205, .850, .335), (s * .275, 1.010, .345), .100, .024, "cloth", melt=.05, flat=((0, 0, 1), .6))
        m.roll((s * .215, .880, .278), (s * .266, .975, .298), .046, .011, "inner", how="paint")
        # The wing, and the arm.
        m.roll((s * .325, .470, .16), (s * .320, .740, .235), .085, .105, "cloth", melt=.05, flat=((1, 0, 0), .5))
        m.slab((s * .345, .250, .0), (.140, .34, .64), "cloth", soft=.05, melt=.02)
        m.roll((s * .360, .420, -.29), (s * .355, .440, .24), .090, .086, "cloth", melt=.03)
        m.drum((s * .360, .420, -.40), (s * .360, .420, -.28), .062, .062, "seat", soft=.012, how="paint")
    m.both(side)
    m.slice((0, .0, -.365), (0, 0, -1), .02)
    m.both(lambda s: m.ring((s * .360, .420, -.358), .069, .010, "piping", turn=(90, 0, 0), melt=.004))
    m.both(lambda s: m.bead((s * .360, .420, -.364), (.020, .020, .011), "button"))
    for x, y in ((-.15, .70), (0, .72), (.15, .70), (-.08, .56), (.08, .56)):
        _button(m, x, y, "button", .042, .019)
    m.both(lambda s: [m.drum((s * .27, 0, z), (s * .27, .09, z), .025, .037, "foot", soft=.007) for z in (-.24, .24)])
    m.mark("seat", (0, .325, -.06))
    return m


def stove():
    """The kitchen stove: cream enamel on bowed iron feet. The fire looks out of a cat's face. The top is .625 high."""
    m = Model("home_stove", cell=.0135, tris=3600, paints={"enamel": ("f7ecd2", "cfb68f"), "iron": ("5b5257", "3b343b"), "door": ("7fae9b", "557f72"), "brass": GOLD, "glow": ("ffd877", "f59a45"), "hole": ("4a2f26", "35211b")})
    m.slab((0, .350, .0), (.86, .46, .52), "enamel", soft=.065)
    m.slab((0, .150, .0), (.82, .05, .48), "iron", soft=.02, melt=.01)
    m.slab((0, .600, -.005), (.95, .050, .60), "iron", soft=.018, melt=.006)
    m.both(lambda s: [m.rope([(s * .34, .16, z * .17), (s * .42, .11, z * .225), (s * .40, .045, z * .215), (s * .445, .018, z * .240)], [.045, .036, .026, .030], "iron", melt=.02) for z in (-1, 1)])
    for x, z, r in ((-.24, -.05, .105), (.02, .08, .080), (.27, -.05, .105)):
        m.ring((x, .627, z), r, .008, "iron", melt=.006)
        m.ring((x, .627, z), r * .5, .006, "iron", melt=.006)
    # The door of the oven, with a rail to hang a towel on.
    m.slab((.205, .345, -.262), (.36, .30, .035), "door", soft=.014, melt=.006)
    m.slab((.205, .345, -.284), (.285, .225, .02), "enamel", soft=.010, melt=.004)
    m.rope([(.085, .415, -.300), (.095, .425, -.325), (.205, .427, -.330), (.315, .425, -.325), (.325, .415, -.300)], [.011, .010, .010, .010, .011], "brass", melt=.004)
    # The door of the fire: a cat's face.
    c = (-.225, .385)
    m.ball((c[0], c[1], -.262), (.130, .108, .028), "door", melt=.006)
    for t in (-1, 1):
        m.roll((c[0] + t * .078, c[1] + .068, -.262), (c[0] + t * .108, c[1] + .150, -.262), .046, .011, "door", melt=.02, flat=((0, 0, 1), .45))
        m.ball((c[0] + t * .050, c[1] + .022, -.292), (.028, .017, .030), "glow", how="paint", turn=(0, 0, t * -14))
        m.ball((c[0] + t * .050, c[1] + .022, -.300), (.026, .015, .022), "glow", how="cut", melt=.004, turn=(0, 0, t * -14))
        for k in range(2):
            m.roll((c[0] + t * .052, c[1] - .022 - k * .024, -.296), (c[0] + t * .098, c[1] - .012 - k * .034, -.284), .0075, .005, "glow", how="cut", melt=.002)
            m.roll((c[0] + t * .052, c[1] - .022 - k * .024, -.290), (c[0] + t * .098, c[1] - .012 - k * .034, -.276), .010, .008, "glow", how="paint")
    m.bead((c[0], c[1] - .012, -.294), (.013, .010, .009), "brass")
    m.bead((c[0] + .118, c[1] - .004, -.285), (.014, .014, .018), "brass")
    # The drawer for the ash, and four taps.
    m.slab((-.225, .225, -.262), (.26, .075, .035), "door", soft=.012, melt=.006)
    m.bead((-.225, .225, -.286), (.016, .016, .014), "brass")
    for k in range(4):
        m.bead((.09 + k * .077, .540, -.270), (.017, .017, .014), "brass")
    m.mark("pipe", (.02, .62, .19))
    m.mark("top", (0, .628, 0))
    return m


def tub():
    """A bathtub on four cat's paws, higher at the end where one leans (+x)."""
    m = Model("home_tub", cell=.0185, tris=3400, paints={"outside": ("d9534f", "a03540"), "inside": ("fdf8ec", "ddd0bb"), "paw": GOLD, "pad": ("c08a3a", "8a5f2c")})
    m.ball((0, .50, 0), (.80, .43, .42), "outside")
    m.ball((.12, .52, 0), (.70, .40, .41), "outside", melt=.05)
    m.slice((0, .555, 0), (-.16, 1, 0), 0)
    m.ball((0, .56, 0), (.735, .405, .355), "inside", how="cut", melt=.004)
    m.ball((.12, .58, 0), (.645, .385, .348), "inside", how="cut", melt=.03)
    m.shape(lambda p: np.maximum(p[:, 1] - (.535 + .16 * p[:, 0]) - .06, np.sqrt((p[:, 0] / .800) ** 2 + ((p[:, 1] - .56) / .455) ** 2 + (p[:, 2] / .402) ** 2) * .4 - .4), (-1, 0, -.6), (1, 1, .6), "inside", how="paint", melt=0)
    rim = []
    for k in range(29):
        a = k * 2 * np.pi / 28
        x = np.cos(a) * .800 + (.02 if np.cos(a) > 0 else 0)
        rim.append((x, .550 + .16 * x, np.sin(a) * .402))
    m.rope(rim, [.031] * 29, "inside", melt=.012)
    for x in (-1, 1):
        for z in (-1, 1):
            m.rope([(x * .40, .20, z * .235), (x * .485, .130, z * .290), (x * .500, .060, z * .310)], [.060, .045, .046], "paw", melt=.02)
            for k in (-1, 0, 1):
                a = np.arctan2(z * .62, x) + k * .52
                m.ball((x * .505 + np.cos(a) * .046, .032, z * .315 + np.sin(a) * .046), (.029, .032, .029), "paw", melt=.010)
    m.mark("water", (0, .44, 0))
    m.mark("seat", (.30, .16, 0))
    return m


def rocker():
    """A rocking cat: she sits on its back (.44 high) and holds on to the bar behind its ears. Its front is -z."""
    m = Model("home_rocker", cell=.0145, tris=3800, paints={"fur": ("e9a25c", "b56f3f"), "light": CREAM, "mark": ("c97b3f", "935331"), "inner": PINK, "line": LINE, "wood": WOOD, "saddle": SCARLET, "gold": GOLD})
    m.ball((0, .345, .06), (.150, .135, .300), "fur")
    m.ball((0, .390, -.14), (.125, .130, .130), "fur", melt=.06)
    m.shape(lambda p: np.abs(np.sin(p[:, 2] * 17.0)) * .05 - .012 - (p[:, 1] - .40) * .12, (-.3, .36, .06), (.3, .6, .4), "mark", how="paint", melt=0)
    m.ball((0, .250, .02), (.09, .07, .24), "light", how="paint")
    head = (0, .640, -.265)
    cat_head(m, head, "fur", "light", "mark", "inner")
    m.roll((0, .44, -.16), (0, .56, -.22), .100, .110, "fur", melt=.06)

    def side(s):
        m.roll((s * .085, .30, -.17), (s * .150, .090, -.330), .058, .044, "fur", melt=.03)
        m.roll((s * .090, .30, .27), (s * .150, .090, .400), .064, .044, "fur", melt=.03)
        m.ball((s * .152, .085, -.350), (.045, .036, .058), "light", melt=.016)
        m.ball((s * .152, .085, .392), (.045, .036, .058), "light", melt=.016)
        m.rope([(s * .165, .175, -.600), (s * .165, .062, -.420), (s * .165, .022, -.150), (s * .165, .018, .100), (s * .165, .050, .400), (s * .165, .130, .610)], [.024, .029, .030, .030, .029, .022], "wood", melt=.006, flat=((1, 0, 0), .8))
        m.drum((s * .10, .600, -.110), (s * .275, .600, -.110), .017, .019, "wood", soft=.006)
        m.ball((s * .280, .600, -.110), .027, "saddle", melt=.004)
    m.both(side)
    for z in (-.42, .44):
        m.drum((-.165, .062, z), (.165, .062, z), .015, .015, "wood", soft=.004)
    # Its saddle, and its tail.
    m.ball((0, .420, .075), (.155, .085, .165), "saddle", melt=.012)
    m.roll((-.10, .492, .215), (.10, .492, .215), .036, .036, "saddle", melt=.03)
    m.ring((0, .405, .075), .150, .012, "gold", melt=.006)
    m.rope([(0, .38, .33), (0, .44, .45), (.02, .57, .50), (.05, .68, .44), (.03, .72, .37)], [.048, .044, .040, .036, .030], "fur", melt=.03)
    m.ball((.03, .725, .365), .036, "light", melt=.02)
    face_lines(m, head, "buttons", "line", "saddle", whiskers=False)
    m.mark("seat", (0, .498, .060))
    return m


def great_crown():
    """The great crown of the king of cats: its front has two ears, and between them sits the biggest ruby."""
    m = Model("home_great_crown", cell=.0052, tris=3400, tie=.01, paints={"gold": ("f6c63c", "c4852a"), "bright": ("ffe68a", "dca640"), "ruby": ("e5283a", "9d1a34"), "sea": ("3fb3b8", "277487"),
                                                                          "plum": ("8a5399", "5c356e"), "fur": ("fffaf0", "d9ccc4"), "spot": LINE})
    # The points round it: [degrees from the front, how high, how wide in degrees].
    points = [(-34, .158, 27), (34, .158, 27), (0, .070, 20), (-90, .105, 25), (90, .105, 25), (-138, .118, 22), (138, .118, 22), (180, .100, 20)]

    def top(a):
        high = np.full_like(a, .062)
        for at, tall, wide in points:
            off = np.abs((a - at + 180.0) % 360.0 - 180.0) / wide
            # (An ear: its sides are a little round, and its tip is not sharp.)
            high = np.maximum(high, .062 + tall * np.clip(1.0 - off ** 1.25, 0.0, 1.0) * .92)
        return high

    def wide_at(y):
        return .134 + .10 * y

    def band(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        a = np.degrees(np.arctan2(x, -z))
        shell = np.abs(np.hypot(x, z) - wide_at(y)) - .0068
        return np.maximum(np.maximum(shell, (y - top(a)) * .55), .012 - y).astype(F)
    m.shape(band, (-.18, .0, -.18), (.18, .25, .18), "gold", melt=.004)
    m.ball((0, .055, 0), (.124, .088, .124), "plum", melt=.004)
    for k in range(6):
        a = np.radians(k * 60.0 + 30.0)
        m.rope([(np.sin(a) * .118, .085, np.cos(a) * .118), (np.sin(a) * .07, .135, np.cos(a) * .07), (0, .143, 0)], [.004, .005, .006], "plum", how="cut", melt=.010)
    m.ball((0, .143, 0), .013, "bright", melt=.002)
    # The rim of ermine, in soft tufts.
    m.ring((0, .024, 0), .140, .021, "fur", melt=.004)
    for k in range(22):
        a = np.radians(k * 360.0 / 22.0)
        m.ball((np.sin(a) * .147, .022 + .004 * (k % 2), np.cos(a) * .147), (.021, .021, .021), "fur", melt=.010)
    for k in range(11):
        a = np.radians(k * 360.0 / 11.0 + 8.0)
        m.ball((np.sin(a) * .166, .026, np.cos(a) * .166), (.0085, .014, .0085), "spot", how="paint")
    m.ring((0, .060, 0), .1465, .0052, "bright", melt=.003)
    for at, tall, wide in points:
        a = np.radians(at)
        y = .062 + tall * .92
        r = wide_at(y)
        m.ball((np.sin(a) * r, y + .008, -np.cos(a) * r), .0135 if tall > .14 else .0105, "bright", melt=.004)
    # Its stones, each in a setting.
    def stone(at, y, size, paint, tall=1.0):
        a = np.radians(at)
        r = wide_at(y) + .006
        p = (np.sin(a) * r, y, -np.cos(a) * r)
        m.ball(p, (size * 1.32, size * 1.32 * tall, .0085), "bright", melt=.003, turn=(0, -at, 0))
        m.bead((np.sin(a) * (r + .004), y, -np.cos(a) * (r + .004)), (size, size * tall, .0125), paint, turn=(0, -at, 0), sides=14)
    stone(0, .092, .0190, "ruby", 1.15)
    for s in (-1, 1):
        stone(34 * s, .118, .0125, "sea", 1.35)
        stone(90 * s, .098, .0130, "ruby")
        stone(138 * s, .100, .0110, "sea", 1.2)
    stone(180, .096, .0130, "ruby")
    return m


MODELS = {"home_great_crown": great_crown, "home_cat_head": cat_stand, "home_dummy": dummy, "home_crest": crest, "home_hatbox": hatbox, "home_hatbox_lid": hatbox_lid, "home_pouf": pouf,
          "home_sofa": sofa, "home_armchair": armchair, "home_stove": stove, "home_tub": tub, "home_rocker": rocker}
