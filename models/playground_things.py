"""More for the playground, all carpentry (timber.py): what makes the place dear (a ship's wheel in the
rocket, a kite in the tree, a star, a drinking fountain, an arm for the tyre), and the smaller toys:
the seesaw, the merry-go-round, the spring riders, the climbing dome and the playhouse.
"""
import numpy as np

from playground import ground, round_at, way
from timber import Timber, disc, front, rect, rounded, unit


def both(make):
    for side in (-1, 1):
        make(side)


# ---------------------------------------------------------------- in the rocket

def helm():
    """The post of the ship's wheel. Zero: on the floor under it; the wheel hangs at `hub`."""
    m = Timber("playground_helm", seed=81)
    m.lathe((0, 0, 0), (0, 1, 0), [(0, .095), (.03, .095), (.045, .06), (.12, .045), (.20, .058), (.34, .036), (.44, .05), (.50, .058), (.515, .02)], "wood", sides=10)
    m.hoop((0, .45, 0), .053, rect(.022, .012, .004), "brass", steps=10)
    m.lathe((0, .455, .02), (0, .455, .11), [(0, .036), (.05, .03), (.055, .02), (.09, .018)], "brass", sides=9)
    # A lever beside it, and a clock face with a needle.
    m.stick([(.052, .30, .0), (.135, .345, .02), (.15, .43, .03)], [.011, .010, .009], "brass", sides=6, per=2)
    m.ball((.151, .445, .031), .026, "red", 9)
    with m.at((-.10, .435, .035), (1, 0, -.35), (0, 1, 0)):
        m.lathe((0, 0, 0), (0, 0, 1), [(0, .058), (.02, .058), (.026, .05)], "brass", sides=14)
        m.lathe((0, 0, 0), (0, 0, 1), [(.0265, .047), (.0268, .001)], "white", sides=14)
        m.plank((-.004, -.004, .029), (.026, .026, .029), .009, .003, "red", face=(0, 0, 1))
    m.stick([(-.045, .42, 0), (-.10, .435, .03)], .011, "brass", sides=6, per=1)
    m.spot("hub", (0, .455, .115))
    return m


def helm_wheel():
    """Turns round its own Z; it is seen from +Z, where she stands."""
    m = Timber("playground_helm_wheel", seed=82)
    m.hoop((0, 0, 0), .150, rect(.034, .034, .009), "wood", axis=(0, 0, 1), steps=20, face="out")
    m.hoop((0, 0, .018), .150, rect(.013, .006, .002), "brass", axis=(0, 0, 1), steps=20, face="up")
    m.lathe((0, 0, -.025), (0, 0, 1), [(0, .034), (.045, .036), (.06, .026), (.068, .008)], "brass", sides=10)
    for k in range(8):
        a = np.radians(k * 45)
        d = np.array((np.sin(a), np.cos(a), 0))
        m.lathe(d * .03, d * 1.0, [(0, .010), (.05, .013), (.10, .009), (.140, .009), (.152, .012), (.185, .015), (.205, .010), (.208, .002)],
                "red" if k == 0 else "wood", sides=7)
    return m


def star():
    """A brass star on a short stick, for the very tip of the rocket."""
    m = Timber("playground_star", seed=83)
    m.lathe((0, 0, 0), (0, 1, 0), [(-.05, .03), (.06, .022), (.08, .04), (.10, .022)], "brass", sides=8)
    with m.at((0, .26, 0)):
        for z in (0,):
            m.plate(rounded(m.star(5, .21, .098), [.028, .0] * 5, 2), .07, "brass", soft=.010, sharp=70)
    return m


# ---------------------------------------------------------------- the place

def kite():
    """A kite that the tree has caught, seen from -Z. Zero: its middle."""
    m = Timber("playground_kite", seed=84)
    top, right, low, left = (0, .36), (-.27, .06), (0, -.44), (.27, .06)
    mid = (0, .06)
    with m.at((0, 0, 0), (-1, 0, 0), (0, 1, 0)):
        for q, paint in (((top, mid, right), "red"), ((top, left, mid), "lemon"), ((mid, low, right), "lemon"), ((left, low, mid), "red")):
            p = [np.array(v, float) for v in q]
            c = sum(p) / 3
            p = [c + (v - c) * .985 for v in p]
            area = (p[1][0] - p[0][0]) * (p[2][1] - p[0][1]) - (p[1][1] - p[0][1]) * (p[2][0] - p[0][0])
            m.plate(p if area > 0 else p[::-1], .010, paint, soft=.002, wear=0)
    m.stick([(0, .39, .010), (0, -.47, .010)], .0095, "wood", sides=5, per=1)
    m.stick([(-.29, .06, .012), (.29, .06, .012)], .0085, "wood", sides=5, per=1)
    # The tail with its bows hangs down through the leaves.
    tail = [(0, -.45, 0), (.05, -.66, -.03), (-.03, -.92, -.05), (.05, -1.20, -.05), (.0, -1.46, -.04)]
    m.stick(tail, .006, "rope", sides=4, per=3)
    for k, (x, y, z) in enumerate(((.045, -.68, -.03), (-.028, -.94, -.05), (.046, -1.19, -.05), (.002, -1.44, -.04))):
        paint = ("yellow", "sky", "red", "willow")[k]
        for s in (-1, 1):
            with m.at((x, y, z), (-1, 0, .2), (0, 1, 0)):
                m.plate([(0, 0), (.085 * s, .042), (.085 * s, -.042)][::s], .008, paint, soft=.0, wear=0)
        m.ball((x, y, z), .013, paint, 6)
    # Its string, caught in the twigs.
    m.stick([(0, .06, -.01), (-.16, -.12, -.16), (-.30, -.50, -.20), (-.26, -.98, -.18), (-.34, -1.30, -.12)], .0045, "white", sides=4, per=4)
    m.lathe((-.34, -1.40, -.12), (-.34, 1, -.12), [(0, .008), (.02, .028), (.05, .028), (.085, .03), (.11, .008)], "wood", sides=8)
    return m


def tyre_arm():
    """The arm of a tree that carries the tyre. Zero: at the foot of the tree; it reaches out along -Z."""
    m = Timber("playground_tyre_arm", seed=85)
    m.stick([(0, 1.96, -.02), (.03, 2.22, -.42), (0, 2.42, -.95), (-.05, 2.54, -1.42), (-.02, 2.72, -1.78)], [.105, .085, .068, .055, .022], "beam", sides=8, per=3)
    m.stick([(0, 2.45, -1.05), (.16, 2.62, -1.22), (.24, 2.84, -1.26)], [.035, .026, .010], "beam", sides=6, per=2)
    for k in range(4):
        z = -1.205 - k * .030
        m.hoop((-.015, 2.478 + k * .008, z), .068, disc(.016, 5), "rope", axis=(0, .25, -1), steps=9)
    m.spot("rope", (-.02, 2.42, -1.25))
    return m


def bell_arm():
    """A scroll that the bell of the arch hangs from. Zero: on the post; it reaches out toward -Z."""
    m = Timber("playground_bell_arm", seed=101)
    m.lathe((0, 0, .02), (0, 0, -1), [(0, .062), (.028, .060), (.036, .046), (.038, .01)], "brass", sides=10)
    m.lathe((0, -.17, .02), (0, -.17, -1), [(0, .040), (.024, .038), (.030, .024), (.032, .006)], "brass", sides=9)
    m.stick([(0, 0, .0), (0, .050, -.10), (0, .055, -.20), (0, .012, -.265), (0, -.030, -.235), (0, -.018, -.205)], [.016, .015, .014, .013, .011, .008], "dark", sides=7, per=4)
    m.stick([(0, -.17, -.005), (0, -.12, -.07), (0, .02, -.125), (0, .045, -.15)], [.013, .012, .011, .010], "dark", sides=6, per=3)
    m.hoop((0, -.012, -.262), .020, disc(.006, 5), "brass", axis=(1, 0, 0), steps=9)
    m.spot("hook", (0, -.030, -.262))
    return m


def bell():
    """The bell itself. Zero: where it hangs."""
    m = Timber("playground_bell", seed=102)
    m.hoop((0, -.012, 0), .017, disc(.006, 5), "brass", axis=(0, 0, 1), steps=9)
    m.lathe((0, 0, 0), (0, -1, 0), [(.022, .010), (.026, .030), (.040, .052), (.075, .064), (.130, .078), (.168, .102), (.186, .122), (.196, .124), (.200, .112)], "brass", sides=18, sharp=70)
    m.lathe((0, 0, 0), (0, -1, 0), [(.060, .010), (.120, .062), (.170, .088), (.200, .112)][::-1], "dark", sides=14, ao=.6)
    m.hoop((0, -.150, 0), .092, rect(.020, .010, .004), "red", axis=(0, 1, 0), steps=18, face="out", wear=.2)
    return m


def bell_cord():
    """Its clapper, and the cord with a red bead to pull. Zero: where the bell hangs."""
    m = Timber("playground_bell_cord", seed=103)
    m.lathe((0, 0, 0), (0, -1, 0), [(.09, .007), (.190, .009), (.198, .026), (.222, .030), (.236, .018), (.240, .004)], "dark", sides=8)
    m.stick([(0, -.235, 0), (.004, -.36, .003), (0, -.49, 0)], .0065, "rope", sides=5, per=2)
    m.ball((0, -.510, 0), (.026, .028, .026), "red", 9, 6)
    m.spot("bead", (0, -.510, 0))
    return m


def seesaw():
    """What stands still: the trestle, and half a tyre under either end. The beam lies along Z."""
    m = Timber("playground_seesaw", seed=87)
    for x in (-1, 1):
        for z in (-1, 1):
            foot = np.array((.27 * x, ground(.27 * x, .22 * z), .22 * z))
            top = np.array((.155 * x, SEE_HIGH + .075, 0.0))
            d = unit(top - foot)
            m.lathe(foot - d * .08, top, [(0, .044), (.20, .046), (np.linalg.norm(top - foot) + .06, .036)], "denim", sides=8)
            m.lathe(foot - (0, .05, 0), foot + (0, 1, 0), [(0, .085), (.06, .08), (.08, .05)], "stone", sides=8)
        m.lathe((.12 * x, SEE_HIGH, 0), (.30 * x, SEE_HIGH, 0), [(0, .046), (.12, .046), (.135, .03), (.14, .006)], "brass", sides=10)
        m.plank((.285 * x, .16, -.20), (.285 * x, .16, .20), .06, .03, "wood", face=(x, 0, 0))
    m.lathe((-.24, SEE_HIGH, 0), (.24, SEE_HIGH, 0), [(0, .030), (.48, .030)], "dark", sides=8)
    for z in (-1, 1):
        m.hoop((0, ground(0, 1.28) - .07, 1.30 * z), .19, rect(.16, .075, .028), "rubber", axis=(1, 0, 0), start=90, end=270, steps=10, face="out", wear=0)
    return m


def seesaw_beam():
    """One giant pencil with two seats. Zero: its axle; the sharp end is at -Z."""
    m = Timber("playground_seesaw_beam", seed=88)
    a, b = np.array((0, .055, -1.52)), np.array((0, .055, 1.52))
    r = .088
    m.lathe(b, a, [(0, .010), (.004, r * .82), (.02, r * .98), (.20, r * .98)], "rose", sides=12, sharp=60)
    m.lathe(b + (0, 0, -.19), a, [(0, r * 1.05), (.03, r * 1.12), (.05, r * 1.02), (.075, r * 1.12), (.10, r * 1.02), (.125, r * 1.12), (.15, r * 1.05)], "brass", sides=12)
    m.lathe(b + (0, 0, -.33), a, [(0, r * 1.03), (2.37, r * 1.03)], "yellow", sides=6, turn=30, sharp=20, wear=.35)
    m.lathe(b + (0, 0, -2.70), a, [(0, r * 1.02), (.24, .035, "pale"), (.30, .020, "dark"), (.335, .008)], "pale", sides=12)
    for z in (-.42, .42):
        m.hoop((0, .055, z), r * 1.01, rect(.05, .012, .004), "red", axis=(0, 0, 1), steps=12, face="out")
    m.lathe((-.115, 0, 0), (.115, 0, 0), [(0, .060), (.23, .060)], "plank", sides=10)
    for z in (-1, 1):
        # A seat with a low back, and a handle before it.
        with m.at((0, .150, SEE_ARM * z), (z, 0, 0), (0, 1, 0)):
            m.plank((0, 0, -.13), (0, 0, .15), .32, .042, "red", face=(0, 1, 0), wear=.4)
            with m.at((0, .085, .155), (-1, 0, 0), (0, 1, -.0)):
                m.plate(rounded([(-.155, -.10), (.155, -.10), (.165, .10), (.095, .165), (.05, .10), (-.05, .10), (-.095, .165), (-.165, .10)], [.02, .02, .035, .03, .03, .03, .03, .035], 2), .038, "red", soft=.010, wear=.3)
        m.stick([(0, .10, (SEE_ARM - .40) * z), (0, .33, (SEE_ARM - .34) * z)], [.022, .019], "wood", sides=8, per=1)
        m.stick([(-.135, .335, (SEE_ARM - .335) * z), (.135, .335, (SEE_ARM - .335) * z)], .0175, "wood", sides=8, per=1)
        for x in (-1, 1):
            m.ball((.142 * x, .335, (SEE_ARM - .335) * z), .026, "red", 8)
    m.spot("seat", (0, .172, SEE_ARM))
    m.spot("grip", (.10, .335, SEE_ARM - .335))
    return m


# ---------------------------------------------------------------- the merry-go-round

MERRY = 1.22
MERRY_HIGH = .24


def merry():
    """Turns round its Y. A round floor in six colours, bows to hold on to, and a planet with a ring in the middle."""
    m = Timber("playground_merry", seed=89)
    colors = ("red", "lemon", "sky", "yellow", "turf", "lemon")
    for k in range(6):
        a = np.radians(np.linspace(k * 60 + 1.0, k * 60 + 59.0, 7))
        out = [(np.sin(t) * (MERRY - .05), np.cos(t) * (MERRY - .05)) for t in a]
        inn = [(np.sin(t) * .22, np.cos(t) * .22) for t in a[::3]]
        with m.at((0, MERRY_HIGH - .02, 0), (1, 0, 0), (0, 0, -1)):
            m.plate(out[::-1] + inn, .04, colors[k], soft=.008, back=False, wide=.21, wear=.35)
    m.hoop((0, MERRY_HIGH - .035, 0), MERRY - .005, rect(.085, .10, .026), "wood", steps=30, face="out", wear=0)
    m.hoop((0, MERRY_HIGH - .035, 0), MERRY + .048, rect(.022, .012, .004), "brass", steps=30, face="out")
    m.lathe((0, 0, 0), (0, 1, 0), [(.10, .30), (.11, .62), (MERRY_HIGH - .045, MERRY - .08)][::-1], "beam", sides=20, ao=.6)
    # The post, the planet and its ring.
    m.lathe((0, 0, 0), (0, 1, 0), [(MERRY_HIGH - .03, .17), (MERRY_HIGH + .03, .165), (MERRY_HIGH + .05, .10), (.60, .062), (.74, .085)], "wood", sides=12)
    m.ball((0, .90, 0), .190, "tomato", 16, 10)
    with m.at((0, .90, 0), unit((1, .30, 0)), unit((-.30, 1, 0))):
        m.hoop((0, 0, 0), .285, rect(.085, .016, .006), "yellow", steps=26, face="up", wear=.25)
        m.hoop((0, 0, 0), .215, rect(.02, .012, .004), "brass", steps=22, face="up")
    m.ball((.075, .99, -.135), (.036, .036, .02), "ginger", 9)
    m.ball((-.12, .86, -.135), (.028, .028, .02), "ginger", 9)
    # Three bows: from the rim up and in to the post.
    for k in range(3):
        for side in (-1, 1):
            a = k * 120 + side * 24
            w = way(a)
            b = way(k * 120 + side * 10)
            m.stick([w * (MERRY - .10) + (0, MERRY_HIGH - .01, 0), w * (MERRY - .09) + (0, .55, 0), w * (MERRY - .20) + (0, .76, 0), b * .62 + (0, .79, 0), b * .20 + (0, .70, 0)],
                    [.022, .022, .022, .021, .020], ("red", "yellow", "turf")[k], sides=8, per=3, wear=.4)
            m.lathe(w * (MERRY - .10) + (0, MERRY_HIGH - .02, 0), w * (MERRY - .10) + (0, 1, 0), [(0, .045), (.03, .042), (.045, .024)], "brass", sides=8)
        c = [way(k * 120 + t) * (MERRY - .105) + (0, .60, 0) for t in np.linspace(-24, 24, 5)]
        m.stick(c, .019, ("red", "yellow", "turf")[k], sides=8, per=2, wear=.5)
    return m


# ---------------------------------------------------------------- the spring riders

RIDE = .30        # how high the spring is


def spring():
    """The still part of a spring rider: a stone plate, and below the spring a cuff."""
    m = Timber("playground_rider_foot", seed=90)
    m.lathe((0, -.08, 0), (0, 1, 0), [(0, .24), (.09, .235), (.115, .20), (.117, .01)], "stone", sides=12, wear=0)
    m.lathe((0, .03, 0), (0, 1, 0), [(0, .115), (.03, .11), (.04, .07), (.042, .01)], "dark", sides=12)
    for k in range(4):
        w = way(k * 90 + 45)
        m.nail(w * .165 + (0, .037, 0), (0, 1, 0), .015, "brass")
    return m


def _coil(m):
    """The spring moves with the animal: its foot stays because it turns about it."""
    turns, r = 4.6, .088
    pts = []
    for k in range(int(turns * 9) + 1):
        a = k / 9.0 * 2 * np.pi
        t = k / (turns * 9)
        pts.append((np.sin(a) * r, .055 + t * (RIDE - .05), np.cos(a) * r))
    m.stick(pts, .0165, "dark", sides=6, per=1, wear=0)
    m.lathe((0, RIDE - .005, 0), (0, 1, 0), [(0, .115), (.02, .115), (.03, .08), (.032, .01)], "dark", sides=12)


def _handles(m, at, wide=.17, paint="red"):
    m.stick([at + np.array((-wide, 0, 0)), at + np.array((wide, 0, 0))], .0165, "wood", sides=8, per=1)
    for x in (-1, 1):
        m.lathe(at + np.array((wide * x * .62, 0, 0)), at + np.array((wide * x * 2, 0, 0)), [(0, .023), (wide * .42, .023), (wide * .46, .012)], paint, sides=8)


def rider_snail():
    """All riders look toward -Z; zero is on the ground, where the spring stands."""
    m = Timber("playground_rider_snail", seed=91)
    _coil(m)
    y = RIDE + .02
    side = [(-.40, .02), (-.30, -.005), (.22, -.005), (.42, .05), (.52, .16), (.515, .37), (.55, .47), (.49, .555), (.38, .535), (.335, .43), (.32, .27), (.22, .17), (-.10, .15), (-.52, .035)]
    for x in (-1, 1):
        with m.at((.052 * x, y, 0), (0, 0, -1), (0, 1, 0)):
            m.plate(rounded(side, [.02, .05, .05, .05, .06, .05, .05, .05, .05, .05, .05, .05, .06, .015], 2), .044, "ginger", soft=.012, wear=.25)
    # The house on its back: a round board with a painted coil.
    c = np.array((0, y + .335, .10))
    m.lathe(c + (-.085, 0, 0), c + (.085, 0, 0), [(0, .01), (.002, .235), (.02, .255), (.15, .255), (.168, .235), (.17, .01)], "red", sides=20, sharp=50, wear=.2)
    for x in (-1, 1):
        coil = []
        for k in range(26):
            a = k / 25.0 * 2.25 * 2 * np.pi + .6
            r = .215 * (1 - k / 25.0) ** .85 + .012
            coil.append(c + (.0905 * x, np.sin(a) * r, np.cos(a) * r))
        m.stick(coil, .0165, "lemon", sides=5, per=1, wear=0)
    # The seat, in front of the house.
    m.plank((0, y + .215, -.235), (0, y + .215, .0), .25, .04, "yellow", face=(0, 1, 0), wear=.4)
    _handles(m, np.array((0, y + .40, -.335)))
    m.lathe((-.21, y + .055, -.17), (.21, y + .055, -.17), [(0, .017), (.42, .017)], "wood", sides=8)
    for x in (-1, 1):
        m.ball((.077 * x, y + .455, -.475), (.012, .030, .026), "white", 9)
        m.ball((.088 * x, y + .455, -.482), (.006, .017, .014), "dark", 8)
        m.stick([(.04 * x, y + .54, -.44), (.055 * x, y + .64, -.455), (.075 * x, y + .70, -.49)], [.013, .010, .008], "ginger", sides=6, per=2)
        m.ball((.076 * x, y + .715, -.495), .024, "red", 8)
        m.stick([(.076 * x, y + .385, -.51), (.077 * x, y + .365, -.47), (.077 * x, y + .385, -.425)], .006, "dark", sides=4, per=2)
    m.spot("seat", (0, y + .235, -.125))
    m.spot("grip", (.125, y + .40, -.335))
    m.spot("foot", (.16, y + .075, -.17))
    return m


def rider_rocket():
    m = Timber("playground_rider_rocket", seed=92)
    _coil(m)
    y = RIDE + .185
    m.lathe((0, y, .46), (0, y, -1), [(0, .075), (.03, .125), (.22, .168), (.45, .172), (.62, .150), (.70, .128)], "lemon", sides=14, wear=.2, sharp=60)
    m.lathe((0, y, -.235), (0, y, -1), [(0, .130), (.10, .104), (.20, .062), (.255, .028), (.27, .004)], "red", sides=14, sharp=60)
    m.hoop((0, y, -.24), .132, rect(.04, .016, .005), "brass", axis=(0, 0, 1), steps=14, face="out")
    m.lathe((0, y, .455), (0, y, 1), [(0, .062), (.04, .082), (.10, .102), (.105, .085), (.04, .05)], "brass", sides=14)
    for k in range(3):
        a = np.radians(k * 120)
        o = np.array((np.sin(a), np.cos(a), 0))
        with m.at((0, y, 0), (0, 0, 1), o):
            m.plate(rounded([(.16, .13), (.42, .11), (.56, .20), (.565, .33), (.47, .315), (.30, .20)], [.01, .01, .04, .03, .05, .04], 3), .038, "turf", soft=.010, wear=.3)
    for x in (-1, 1):
        with m.at((.150 * x, y + .03, -.10), (0, 0, x), (0, 1, 0)):
            m.lathe((0, 0, 0), (0, 0, 1), [(-.02, .072), (.018, .072), (.026, .060), (.018, .052)], "brass", sides=14)
            m.lathe((0, 0, 0), (0, 0, 1), [(.012, .054), (.013, .001)], "sky", sides=12)
    m.plank((0, y + .175, .03), (0, y + .175, .30), .23, .045, "red", face=(0, 1, 0), wear=.4)
    m.stick([(0, y + .13, -.10), (0, y + .33, -.12)], [.020, .018], "wood", sides=8, per=1)
    _handles(m, np.array((0, y + .335, -.12)))
    m.lathe((-.22, y - .05, -.02), (.22, y - .05, -.02), [(0, .017), (.44, .017)], "wood", sides=8)
    m.plank((0, RIDE + .035, -.13), (0, RIDE + .035, .15), .12, .06, "plank", face=(0, 1, 0))
    m.spot("seat", (0, y + .198, .14))
    m.spot("grip", (.125, y + .335, -.12))
    m.spot("foot", (.17, y - .03, -.02))
    return m


def rider_cat():
    m = Timber("playground_rider_cat", seed=93)
    _coil(m)
    y = RIDE + .02
    side = [(-.36, .06), (-.31, -.005), (-.20, -.005), (-.17, .06), (.14, .06), (.17, -.005), (.28, -.005), (.33, .07), (.36, .27), (.30, .33), (-.24, .33), (-.35, .26)]
    for x in (-1, 1):
        with m.at((.062 * x, y, 0), (0, 0, -1), (0, 1, 0)):
            m.plate(rounded(side, [.03, .02, .02, .03, .03, .02, .02, .03, .05, .06, .06, .06], 2), .046, "denim", soft=.012, wear=.25)
        for z in (.30, .22, .14):
            m.plank((.0865 * x, y + .31, z), (.0865 * x, y + .19, z + .02), .034, .004, "plum", face=(x, 0, 0), wear=0)
        m.plank((.0865 * x, y + .015, -.225), (.0865 * x, y + .075, -.235), .105, .004, "white", face=(x, 0, 0), wear=0)
        m.plank((.0865 * x, y + .015, .25), (.0865 * x, y + .07, .255), .105, .004, "white", face=(x, 0, 0), wear=0)
    # The head is a board across, with its face ahead.
    face = [(-.195, -.05), (-.12, -.135), (.12, -.135), (.195, -.05), (.205, .10), (.185, .285), (.075, .175), (-.075, .175), (-.185, .285), (-.205, .10)]
    h = np.array((0, y + .455, -.355))
    with m.at(h, (-1, 0, 0), unit((0, 1, .10))):
        m.plate(rounded(face, [.05, .05, .05, .05, .04, .030, .03, .03, .030, .04], 3), .062, "denim", soft=.010, wear=.2)
        with m.at((0, 0, .032)):
            for x in (-1, 1):
                m.plate(rounded([(.105 * x - .035, .175), (.105 * x + .035, .175), (.158 * x, .245)], [.008, .008, .008], 1), .006, "rose", soft=.0, back=False, wear=0)
                m.ball((.085 * x, .035, .004), (.026, .036, .010), "lemon", 10)
                m.ball((.082 * x, .035, .012), (.013, .027, .007), "dark", 8)
                m.ball((.034 * x, -.055, .006), (.046, .036, .018), "white", 9, 6)
                for k in range(2):
                    m.stick([(.075 * x, -.052 - .02 * k, .018), (.205 * x, -.040 - .035 * k, .022)], .0035, "white", sides=4, per=1)
            m.ball((0, -.034, .022), (.016, .011, .009), "rose", 8)
            m.plate(rounded([(-.012, .11), (.012, .11), (.012, .17), (-.012, .17)], .004, 1), .005, "plum", soft=0, back=False, wear=0)
    # The tail stands up behind her back.
    m.stick([(0, y + .28, .31), (0, y + .36, .45), (0, y + .54, .50), (.02, y + .70, .44), (.05, y + .74, .36)], [.038, .040, .038, .034, .024], "denim", sides=8, per=3, wear=.2)
    m.ball((.055, y + .742, .345), .036, "white", 8)
    m.plank((0, y + .345, -.08), (0, y + .345, .22), .25, .045, "red", face=(0, 1, 0), wear=.4)
    _handles(m, np.array((0, y + .505, -.265)))
    m.stick([(0, y + .30, -.24), (0, y + .505, -.265)], [.020, .018], "wood", sides=8, per=1)
    m.lathe((-.22, y + .115, -.05), (.22, y + .115, -.05), [(0, .017), (.44, .017)], "wood", sides=8)
    m.spot("seat", (0, y + .368, .06))
    m.spot("grip", (.125, y + .505, -.265))
    m.spot("foot", (.17, y + .135, -.05))
    return m


# ---------------------------------------------------------------- the climbing dome

DOME = 1.62       # how wide it is, from its middle
DOME_HIGH = 1.52


def dome_at(a, up):
    """A place on it: `up` from 0 (the ground) to 1 (the top)."""
    t = up * np.pi / 2
    r = DOME * np.cos(t) ** .82 if up < 1 else 0.0
    p = way(a) * r
    p[1] = DOME_HIGH * np.sin(t) + (ground(p[0], p[2]) if up == 0 else 0)
    return p


def dome():
    """Sticks and brass balls, like half a planet to climb: three rings, eight ribs, crossed between them."""
    m = Timber("playground_dome", seed=94)
    rings = [(0.0, 0.0), (.30, 22.5), (.58, 0.0), (.82, 22.5)]
    paints = ("red", "yellow", "turf", "red")
    def stick(a, b, paint, thick=.026):
        m.lathe(a, b, [(0, thick), (np.linalg.norm(b - a), thick)], paint, sides=7, wear=.45, caps=(False, False)) if False else m.stick([a, b], [thick, thick], paint, sides=7, per=1, caps=(False, False), wear=.45)
    for i, (up, turn) in enumerate(rings):
        spots = [dome_at(k * 45 + turn, up) for k in range(8)]
        for k in range(8):
            a, b = spots[k], spots[(k + 1) % 8]
            if i > 0:
                stick(a, b, paints[i])
            if i + 1 < len(rings):
                up2, turn2 = rings[i + 1]
                for d in ((0, -1) if turn2 < turn or turn2 == 0 and turn > 0 else (0, -1)):
                    other = dome_at((k + d) * 45 + turn2 if turn2 > turn else (k + d + 1) * 45 + turn2, up2)
                    stick(a, other, "lemon" if (k + d) % 2 else ("denim" if i % 2 else "sky"), .024)
            else:
                pass
            m.ball(a if i else a + (0, .02, 0), .050 if i else .062, "brass" if i else "stone", 9)
    top = np.array((0, DOME_HIGH, 0))
    m.lathe(top - (0, .035, 0), top + (0, 1, 0), [(0, .20), (.03, .215), (.05, .20), (.055, .01)], "wood", sides=14)
    for k in range(4):
        a = dome_at(k * 90 + 22.5, .82)
        stick(a, top + unit(a * (1, 0, 1)) * .16, "red")
    m.spot("top", top + (0, .02, 0))
    return m


def dome_flag_pole():
    """On its top: a short mast with a wheel for the rope. Zero: on top of the dome."""
    m = Timber("playground_dome_mast", seed=95)
    m.lathe((0, 0, 0), (0, 1, 0), [(0, .035), (.06, .03), (.08, .020), (1.05, .015), (1.06, .032), (1.09, .034), (1.12, .012)], "wood", sides=8)
    m.ball((0, 1.13, 0), .036, "brass", 9)
    m.stick([(.030, .10, 0), (.030, 1.04, 0)], .0045, "rope", sides=4, per=1)
    return m


# ---------------------------------------------------------------- the playhouse

def playhouse():
    """A crooked little house with cat's ears: a round door, two windows, a hatch in the roof. Its front is -Z."""
    m = Timber("playground_playhouse", seed=96)
    w, d, high = .78, .66, 1.02
    # Corner posts, none of them quite upright.
    lean = {(-1, -1): (-.05, .02), (1, -1): (.07, -.02), (-1, 1): (-.04, .03), (1, 1): (.05, .02)}
    top = {}
    for (x, z), (lx, lz) in lean.items():
        foot = np.array((w * x, ground(w * x, d * z) - .06, d * z))
        head = np.array((w * x + lx, high + .02 * x, d * z + lz))
        top[(x, z)] = head
        m.plank(foot, head, .11, .10, "wood", face=(0, 0, z), wear=0)
    def wall(x0, x1, z, holes, n, face, paints):
        step = (x1 - x0) / n
        for k in range(n):
            c = x0 + step * (k + .5)
            bits = [(.0, high - .03)]
            for (hx, hy, r) in holes:
                q = abs(c - hx) / r
                if q < .98:
                    h = r * (1 - q * q) ** .5
                    new = []
                    for (lo, hi) in bits:
                        if hy - h <= lo + .03:
                            new += [(hy + h, hi)]
                        else:
                            new += [(lo, hy - h), (hy + h, hi)]
                    bits = new
            for (lo, hi) in bits:
                tilt = .03 * (k / max(n - 1, 1) - .3)
                m.plank((c, lo, z), (c + tilt * (hi - lo) + .05 * (hi - .5), hi + .012 * np.sin(k * 2.1), z), abs(step) * .95, .034, paints[k % len(paints)], face=(0, 0, face), wear=.35)
    # Front: a round door you must bend down for, and a small window beside it.
    wall(-w + .05, w - .05, -d, [(-.20, .30, .345), (.45, .66, .165)], 11, -1, ("sky", "sky", "white", "sky"))
    m.hoop((-.20, .30, -d - .012), .355, rect(.055, .055, .014), "red", axis=(0, 0, 1), start=-122, end=122, steps=18, face="out", wear=.3)
    m.hoop((.45, .66, -d - .012), .172, rect(.045, .05, .012), "yellow", axis=(0, 0, 1), steps=14, face="out", wear=.3)
    # The back has a window too.
    wall(w - .05, -w + .05, d, [(.10, .62, .20)], 11, 1, ("sky", "white", "sky", "sky"))
    m.hoop((.10, .62, d + .012), .207, rect(.045, .05, .012), "yellow", axis=(0, 0, 1), steps=14, face="out", wear=.3)
    for x in (-1, 1):
        with m.at((0, 0, 0), (0, 0, 1), (0, 1, 0)):
            for k in range(8):
                c = -d + .05 + (2 * d - .10) / 8 * (k + .5)
                m.plank((c, 0, -x * w), (c + .01, high - .03 + .01 * np.sin(k * 1.7 + x), -x * (w + .05)), .148, .034, ("sky", "white", "sky", "sky", "white")[k % 5], face=(0, 0, -x), wear=.35)
    m.plank((-w + .02, .03, -.0), (w - .02, .03, 0), d * 2 - .04, .05, "pale", face=(0, 1, 0), wear=0)
    # The roof: rows of shingles on two slopes; its ridge sags and its gables are ears.
    ridge = 1.62
    for x in (-1, 1):
        for row in range(6):
            t0, t1 = row / 6.0, (row + 1.35) / 6.0
            for k in range(7):
                z = -d - .16 + (2 * d + .32) / 7 * (k + .5) + (.05 if row % 2 else -.03)
                sag = .05 * np.cos((z / (d + .16)) * np.pi / 2)
                p0 = np.array((x * (.05 + (w + .20) * t0), ridge - sag - (ridge - high + .13) * t0 ** 1.12 + .02, z))
                p1 = np.array((x * (.05 + (w + .20) * min(t1, 1.10)), ridge - sag - (ridge - high + .13) * min(t1, 1.10) ** 1.12 + .035, z))
                if row in (1, 2) and k in (2, 3) and x > 0:
                    continue
                f = unit(np.cross(p1 - p0, (0, 0, 1)) * -x)
                if f[1] < 0:
                    f = -f
                m.plank(p0, p1, .235, .026, ("red", "tomato", "red", "red", "tomato")[(row * 3 + k * 2) % 5], face=f, wear=.3, seed=row * 11 + k)
    m.stick([(0, ridge + .02, -d - .20), (0, ridge - .035, 0), (0, ridge + .03, d + .20)], .045, "wood", sides=8, per=4)
    for z in (-1, 1):
        # Gable boards, and an ear on either side of the ridge.
        with m.at((0, 0, (d + .10) * z), (-z, 0, 0) if z < 0 else (1, 0, 0), (0, 1, 0)):
            m.plate(rounded([(-w - .02, high - .05), (w + .02, high - .05), (.02, ridge - .03), (-.02, ridge - .03)], [.02, .02, .0, .0], 2), .04, "lemon", soft=.008, wear=.3)
        for x in (-1, 1):
            with m.at((.26 * x, ridge - .17, (d + .13) * z), (1, 0, 0) if z > 0 else (-1, 0, 0), unit((.30 * x, 1, 0))):
                m.plate(rounded([(-.15, -.08), (.15, -.08), (.0, .29)], [.03, .03, .04], 3), .06, "red", soft=.009, wear=.25)
                with m.at((0, .02, .012)):
                    m.plate(rounded([(-.075, -.05), (.075, -.05), (.0, .15)], [.02, .02, .026], 2), .05, "rose", soft=.006, back=False, wear=0)
    # Eyes and whiskers on the front gable make it a cat.
    g = -d - .123
    for x in (-1, 1):
        m.ball((.20 * x, 1.20, g), (.040, .052, .014), "dark", 10)
        m.ball((.188 * x, 1.218, g - .012), (.012, .014, .006), "white", 7)
        for k in range(2):
            m.stick([(.11 * x, 1.105 - .03 * k, g - .008), (.34 * x, 1.125 - .065 * k, g - .012)], .006, "dark", sides=4, per=1)
    m.ball((0, 1.125, g), (.030, .020, .014), "rose", 9)
    # A chimney with a bend, a flower box, and a mat before the door.
    m.lathe((.44, 1.14, .30), (.47, 1.72, .33), [(0, .085), (.40, .080), (.42, .10), (.50, .10), (.505, .07)], "stone", sides=9, wear=0)
    m.plank((.27, .455, -d - .085), (.63, .455, -d - .085), .12, .11, "plank", face=(0, 0, -1), wear=0)
    for k in range(6):
        x = .30 + k * .06
        m.stick([(x, .50, -d - .085), (x + .01 * (-1) ** k, .60 + .02 * (k % 3), -d - .10)], .006, "turf", sides=4, per=1)
        m.ball((x + .01 * (-1) ** k, .615 + .02 * (k % 3), -d - .10), (.030, .024, .030), ("rose", "yellow", "white")[k % 3], 7)
    m.lathe((-.20, .0, -d - .32), (-.20, 1, -d - .32), [(-.03, .27), (.016, .265), (.022, .25), (.023, .01)], "rope", sides=16, wear=0)
    m.spot("door", (-.20, 0, -d - .32))
    m.spot("window", (.45, .66, -d))
    m.spot("back", (.10, .62, d))
    m.spot("hatch", (.36, 1.30, -.06))
    return m


MODELS = {"playground_bell_arm": bell_arm, "playground_bell": bell, "playground_bell_cord": bell_cord, "playground_helm": helm, "playground_helm_wheel": helm_wheel, "playground_star": star, "playground_kite": kite, "playground_tyre_arm": tyre_arm,
          "playground_seesaw": seesaw, "playground_seesaw_beam": seesaw_beam, "playground_merry": merry,
          "playground_rider_foot": spring, "playground_rider_snail": rider_snail, "playground_rider_rocket": rider_rocket, "playground_rider_cat": rider_cat,
          "playground_dome": dome, "playground_dome_mast": dome_flag_pole, "playground_playhouse": playhouse}
