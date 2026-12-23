"""The balloon over the playground: a scarlet cat's head as big as a room, on a rope from the tip of the rocket, with
a basket under it and a mouse who flies it (scripts/playground/balloon.gd). It is seen from the village, over the roofs.

Zero is where the rope is tied; the cat looks toward -Z.
"""
import numpy as np
from clay import Model

C = np.array((0, 3.95, 0))
R = np.array((1.26, 1.13, 1.12))
BASKET = 1.62


def balloon():
    m = Model("playground_balloon", cell=.042, tris=3000, tie=0, paints={
        "red": ("e2473a", "b02c38"), "cream": ("fff3d6", "dcc3a2"), "dark": ("a8283a", "7c1f38"), "pink": ("f7a9a4", "d07a86"),
        "line": ("4a2a2c", "35202c"), "basket": ("c98a4e", "96603f"), "lemon": ("f8cf4a", "cf9a34"), "mouse": ("b9aebf", "867b96")})

    def on(x, y, out=0.0):
        """The place on the front of the balloon that is x to the side and y above its middle."""
        z = -R[2] * np.sqrt(max(0.0, 1 - (x / R[0]) ** 2 - (y / R[1]) ** 2))
        n = np.array((x, y, z)) / R ** 2
        return C + (x, y, z) + n / np.linalg.norm(n) * out

    m.ball(C, R, "red", melt=.0)
    m.ball(C + (0, -.42, 0), (1.12, .86, 1.0), "red", melt=.2)
    # Its neck, held open by a lemon ring.
    m.drum(C + (0, -1.36, 0), C + (0, -.95, 0), .30, .52, "red", melt=.22, soft=.03)
    m.ring(C + (0, -1.37, 0), .285, .055, "lemon", melt=.01)

    def side(s):
        # Ears: broad at the root, a little out to the side, with pink inside.
        m.roll(C + (.60 * s, .74, .05), C + (.98 * s, 1.52, .02), .47, .07, "red", melt=.16, flat=((0, 0, 1), .56))
        m.roll(C + (.66 * s, .92, -.17), C + (.93 * s, 1.36, -.17), .25, .04, "pink", melt=.02, how="paint", flat=((0, 0, 1), .8))
        # Cream cheeks and a chin.
        m.ball(on(.30 * s, -.42), (.42, .33, .30), "cream", melt=.10)
        # Stripes on its cheeks.
        for y, long in ((.02, .30), (-.22, .24)):
            m.roll(on(1.22 * s, y), on((1.22 - long) * s, y - .03), .062, .02, "dark", how="paint", flat=((0, 0, 1), 6))
        # Eyes shut with joy.
        eye = [on(x * s, y, .035) for x, y in ((.28, .11), (.37, .25), (.50, .29), (.63, .23), (.70, .08))]
        m.tube(eye, [.035, .058, .064, .058, .035], "line", sides=6, per=3)
        mouth = [on(x * s, y, d) for x, y, d in ((.0, -.40, .26), (.07, -.50, .27), (.19, -.53, .28), (.31, -.46, .27))]
        m.tube(mouth, [.03, .036, .036, .02], "line", sides=5, per=3)
        for k in range(2):
            a = on(.62 * s, -.36 - .15 * k, .10)
            m.tube([a, a + (.42 * s, .05 - .05 * k, -.06), a + (.86 * s, .02 - .16 * k, .10)], [.022, .018, .008], "line", sides=4, per=2)
        # The ropes of the basket.
        for z in (-1, 1):
            m.tube([(.21 * s, BASKET + .30, .21 * z), (.19 * s, C[1] - 1.36, .19 * z)], .018, "basket", sides=4, per=1)
        # The mouse looks over the edge, with its paws on it.
        m.ball((.115 * s, BASKET + .60, -.06), (.085, .085, .03), "mouse", melt=.01)
        m.ball((.10 * s, BASKET + .33, -.235), (.035, .035, .035), "mouse", melt=.01)
        m.bead((.055 * s, BASKET + .50, -.215), (.020, .028, .018), "line", sides=8)
    m.both(side)
    # Three stripes on its forehead.
    for x, low, high in ((0, .46, .92), (-.26, .56, .90), (.26, .56, .90)):
        m.roll(on(x, low), on(x * 1.25, high), .035, .095, "dark", how="paint")
    m.bead(on(0, -.27, .27), (.125, .085, .085), "pink", sides=12)
    # The basket and who sits in it.
    m.drum((0, BASKET, 0), (0, BASKET + .30, 0), .235, .29, "basket", melt=.01, soft=.05)
    m.ring((0, BASKET + .30, 0), .285, .038, "lemon", melt=.01)
    m.ring((0, BASKET + .04, 0), .235, .032, "lemon", melt=.01)
    m.ball((0, BASKET + .47, -.08), (.125, .125, .14), "mouse", melt=.02)
    m.ball((0, BASKET + .27, -.02), (.13, .14, .12), "red", melt=.02)
    m.bead((0, BASKET + .455, -.235), (.024, .020, .020), "pink", sides=8)
    m.tube([(0, 0, 0), (.05, .5, .02), (-.03, 1.1, 0), (0, BASKET + .02, 0)], .022, "basket", sides=5, per=3)
    return m


MODELS = {"playground_balloon": balloon}
