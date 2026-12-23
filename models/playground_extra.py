"""Two more things of the playground that are carved and not carpentered: the drinking fountain, a fat stone
cat that hugs a bowl and lets the water run out of its mouth, and its eyelids (scripts/playground/drinking.gd).
"""
import numpy as np

from clay import Model

STONE = {
    "stone": ("e0d8b4", "ab9f80"),
    "moss": ("86b266", "5a8a55"),
    "glaze": ("4f9f86", "2f7a68"),
    "rim": ("f4e3a0", "cda85c"),
    "ink": ("4d3730", "35242a"),
    "rose": ("e79a86", "bb6a66"),
    "white": ("fffbe8", "ddd0b2"),
    "yellow": ("f7c948", "cf952f"),
}


def _bowl(p):
    """The lower half of an egg that lies on its side, with a flat rim."""
    q = (p - np.array((0, .535, -.10), np.float32)) / np.array((.288, .195, .288), np.float32)
    r = np.linalg.norm(q, axis=1)
    return np.maximum((r - 1.0) * .195 * np.maximum(r, .35), p[:, 1] - .540)


def _moss(m, at, size):
    """A patch with an edge that wanders."""
    at, size = np.asarray(at, np.float32), np.asarray(size, np.float32)

    def far(p):
        wander = np.sin(p[:, 0] * 47 + 1.3 * np.sin(p[:, 2] * 31)) * np.sin(p[:, 1] * 41 + 2.0) + .7 * np.sin(p[:, 2] * 63 + p[:, 0] * 37)
        return (np.linalg.norm((p - at) / size, axis=1) - 1.0 + .19 * wander) * float(size.min())
    m.shape(far, at - size * 1.3, at + size * 1.3, "moss", how="paint")


def fountain():
    """Zero: on the ground under the bowl. She comes from -Z and stands on the flat stone there."""
    m = Model("playground_fountain", cell=0.019, tris=3300, paints=STONE)
    # The cat behind the bowl: a pear of a body, a wide head, haunches with feet that peep out.
    m.ball((0, .26, .35), (.310, .30, .255), "stone", melt=.08)
    m.ball((0, .53, .30), (.225, .20, .185), "stone", melt=.09)
    m.ball((0, .860, .235), (.285, .212, .205), "stone", melt=.05)
    for x in (-1, 1):
        m.ball((.120 * x, .800, .110), (.105, .080, .085), "stone", melt=.03)            # its cheeks are full of water
        m.roll((.175 * x, .985, .26), (.222 * x, 1.120, .275), .078, .020, "stone", melt=.05, flat=((0, 0, 1), .55))
        m.ball((.196 * x, 1.045, .205), (.036, .056, .034), "rose", melt=.004, how="paint")
        m.ball((.225 * x, .14, .22), (.105, .15, .19), "stone", melt=.05)
        m.roll((.215 * x, .060, .12), (.225 * x, .055, -.03), .062, .066, "stone", melt=.035)
        # It hugs the bowl, and its paws lie on the edge.
        m.rope([(.165 * x, .62, .26), (.300 * x, .565, .13), (.345 * x, .525, -.03), (.290 * x, .555, -.20), (.195 * x, .574, -.275)],
               [.070, .068, .056, .054, .058], "stone", melt=.03)
        for t in (-.6, .6):
            m.roll((.178 * x + .020 * t, .602, -.322), (.184 * x + .022 * t, .567, -.338), .006, .006, "ink", melt=.002, how="paint")
    m.rope([(.05, .10, .52), (.30, .075, .47), (.43, .065, .24), (.42, .065, .02), (.36, .08, -.11), (.335, .135, -.155)],
           [.055, .058, .055, .052, .050, .030], "stone", melt=.03)
    # Lips round the hole.
    m.ring((0, .792, .036), .024, .015, "stone", melt=.018, turn=(90, 0, 0))
    m.ball((0, .792, .030), .020, None, how="cut", melt=.008)
    # The bowl on its foot.
    m.drum((0, -.05, -.10), (0, .10, -.10), .185, .150, "stone", melt=.05, soft=.03)
    m.drum((0, .06, -.10), (0, .42, -.10), .115, .130, "stone", melt=.05, soft=.01)
    m.shape(_bowl, (-.30, .33, -.40), (.30, .56, .20), "glaze", melt=.012)
    m.ball((0, .575, -.10), (.238, .125, .238), None, how="cut", melt=.014)
    m.ring((0, .530, -.10), .264, .030, "rim", melt=.008)
    # A flat stone to stand on.
    m.slab((0, .045, -.700), (.60, .155, .42), "stone", melt=.03, turn=(1.2, 4, -.8), soft=.065)
    # Moss where the rain stays.
    for at, r in (((.06, 1.06, .32), (.15, .09, .13)), ((-.25, .60, .32), (.12, .09, .14)), ((.30, .34, .42), (.10, .12, .16)), ((-.28, .10, .42), (.13, .16, .16)),
                  ((-.23, .10, -.05), (.10, .05, .12)), ((.42, .13, .10), (.08, .05, .14)), ((.24, .125, -.84), (.15, .07, .10)), ((-.24, .10, -.52), (.17, .10, .09)),
                  ((0, .03, -.10), (.24, .07, .24))):
        _moss(m, at, r)
    # Its face: a small nose, a smile on either side of the hole, whiskers cut into the stone. (The eyes and lids: below.)
    m.bead((0, .845, .043), (.022, .014, .012), "rose", sides=9)
    for x in (-1, 1):
        m.bead((.112 * x, .893, .050), (.032, .039, .016), "ink", sides=12, turn=(0, -24 * x, 0))
        m.bead((.102 * x, .908, .034), (.010, .011, .007), "white", sides=7)
        for k in (0, 1):
            m.tube([(.172 * x, .815 - .032 * k, .052), (.216 * x, .815 - .040 * k, .090)], .0055, "ink", sides=4, per=1)
    # Somebody has put a chain of daisies on its head.
    for k in range(11):
        a = np.radians(k * 360 / 11 + 8)
        at = np.array((np.sin(a) * .200, 1.012 - .028 * np.cos(a) + .012 * (k % 2), .235 - np.cos(a) * .142))
        out = np.array((np.sin(a) * .55, .75, -np.cos(a) * .55))
        out /= np.linalg.norm(out)
        m.bead(at, (.036, .012, .036), "white", sides=8, turn=(np.degrees(np.arctan2(out[2], out[1])), 0, -np.degrees(np.arcsin(out[0]))))
        m.bead(at + out * .011, (.013, .010, .013), "yellow", sides=6)
    m.mark("mouth", (0, .792, .030))
    m.mark("water", (0, .505, -.10, .226))
    m.mark("paw", (.195, .628, -.275))
    m.mark("stand", (0, .125, -.675))
    m.mark("eye", (0, .893, .050))
    return m


def lid():
    """One of its eyelids, shut. Zero: the middle of the eye, which looks along -Z."""
    m = Model("playground_fountain_lid", cell=0.0055, tris=150, paints=dict(list(STONE.items())[:8]))
    m.ball((0, 0, 0), (.041, .047, .024), "stone", melt=.004)
    m.tube([(-.030, -.012, -.014), (0, -.026, -.0215), (.030, -.012, -.014)], .0052, "ink", sides=4, per=2)
    return m


MODELS = {"playground_fountain": fountain, "playground_fountain_lid": lid}
