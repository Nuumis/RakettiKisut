"""The trees of the nature kit (scripts/nature.gd, and what they are made with: leafy.py).

Each kind has two or three shapes, so that no two beside each other look the same. Measures are metres; a
tree stands on y = 0 with its roots a little below it, for the ground is round.
"""
import math

import numpy as np

from leafy import *

BARK_BROWN = ("8f6a4a", "5f4231")
BARK_GREY = ("9c8a72", "6b5a4c")
WHITE_BARK = ("f7f1de", "cfc3ae")


# ---------------------------------------------------------------- oak

OAK = {"bark": ("8c6848", "5c4030"), "leaf": ("66a859", "428254"), "light": ("97c764", "659f59"), "deep": ("4d9156", "35714d"), "hole": ("3d2a22", "2b1c18")}


def oak():
    """The old one: a landmark. A short thick trunk with a hollow, a wide crown with gaps, and one arm so low that she can hop
    up and sit on it."""
    p = Plant("oak", OAK, cell=0.06, tris=1500, seed=4, codes={"bark": OLD_BARK}, far_tris=280, shade_tris=200)
    p.rope([(0, -.3, 0), (.06, .7, .02), (-.08, 1.5, .06), (.03, 2.3, 0)], [.80, .62, .57, .64], "bark", melt=.25)
    for a, far, thick in [(12, 1.65, .30), (78, 1.25, .24), (140, 1.7, .28), (205, 1.3, .25), (262, 1.6, .30), (318, 1.2, .22)]:
        p.rope([ring(a, .25, .95), ring(a + 6, .72, .34), ring(a + 14, far, -.10)], [thick * 1.2, thick, thick * .35], "bark", melt=.25)
    arms = [
        [(0, 2.0, 0), (1.15, 2.75, .30), (2.15, 3.05, .75), (3.05, 3.9, .95), (3.7, 4.7, 1.0)],
        [(0, 2.1, 0), (-1.0, 2.95, .65), (-1.9, 3.25, 1.35), (-2.75, 4.15, 1.75)],
        [(0, 2.2, 0), (-.85, 3.3, -.55), (-1.55, 3.9, -1.45), (-2.2, 5.1, -1.95)],
        [(0, 2.2, 0), (.75, 3.4, -.75), (1.35, 4.1, -1.75), (2.2, 5.3, -2.2)],
        [(0, 2.3, 0), (.15, 3.7, .25), (-.30, 5.0, .45), (.05, 6.6, .25)],
        [(.2, 2.3, .3), (.55, 3.3, 1.25), (.45, 3.9, 2.2), (.75, 4.7, 2.9)],
    ]
    for arm in arms:
        p.rope(arm, np.linspace(.40, .10, len(arm)), "bark", melt=.2)
    # The low one dips almost to the ground, as old oaks do, and rises again at its end.
    p.rope([(-.1, 1.55, -.05), (-.85, 1.30, -.22), (-1.65, .86, -.34), (-2.45, .84, -.36), (-3.15, 1.24, -.22), (-3.75, 1.98, .0)], [.40, .31, .25, .22, .17, .09], "bark", melt=.2)
    p.rope([(-3.05, 1.18, -.24), (-3.4, 1.68, -.75), (-3.55, 2.15, -1.05)], [.13, .09, .05], "bark", melt=.12)
    p.ball((.03, 1.02, -.62), (.14, .21, .22), "hole", melt=.03, how="cut")
    p.ball((.03, 1.02, -.50), (.17, .25, .22), "hole", how="paint")
    p.ring((.03, 1.02, -.565), .19, .055, "bark", melt=.09, turn=(90, 0, 0))
    p.ball((-.50, 1.45, .28), (.20, .19, .18), "bark", melt=.12)
    p.ball((.46, .82, .30), (.17, .15, .17), "bark", melt=.12)
    clumps = [
        (3.75, 4.95, 1.05, 1.55, 1.0, 1.45), (4.35, 5.6, -.55, 1.05, .75, 1.0), (-2.95, 4.85, 1.95, 1.5, .95, 1.4), (-3.75, 5.6, .35, 1.2, .8, 1.15),
        (-2.35, 6.0, -2.15, 1.55, 1.05, 1.5), (2.35, 6.2, -2.35, 1.6, 1.1, 1.5), (.1, 7.75, .2, 1.95, 1.2, 1.8), (.85, 5.35, 3.15, 1.45, .95, 1.35),
        (-.25, 5.4, -3.35, 1.25, .85, 1.1), (2.6, 7.05, .75, 1.35, .9, 1.25), (-2.0, 7.15, .35, 1.4, .95, 1.4), (-1.35, 6.35, 2.65, 1.05, .7, .95),
        (-4.0, 2.5, -.25, .88, .56, .92),
    ]
    p.crown(clumps, each=21, long=.68, outline=BLUNT, dabs=.42, sides=8, rows=5, far=.42)
    p.mark("seat", (-2.05, 1.08, -.35))
    p.mark("branch", (2.6, 3.2, .85))
    return p


def oak_young():
    p = Plant("oak_young", OAK, seed=11, codes={"bark": BARK})
    trunk = p.tube([(0, -.25, 0), (.03, .5, .02), (.10, 1.5, 0), (-.02, 2.6, .06), (.08, 4.1, 0)], [.34, .27, .22, .19, .09], "bark", 9, shape=roots(5, .8, .4, 20))
    clumps = [(1.15, 3.55, .25, 1.05, .75, 1.0), (-1.1, 3.75, .45, 1.1, .8, 1.05), (.05, 3.7, -1.15, 1.0, .72, .95), (.2, 4.25, 1.0, .95, .7, .9), (0, 5.05, -.05, 1.35, .95, 1.25)]
    p.branches(trunk, clumps, .11)
    p.crown(clumps, each=46, long=.50, outline=BLUNT, dabs=.4, far=.30)
    return p


# ---------------------------------------------------------------- birch

BIRCH_PAINT = {"bark": WHITE_BARK, "twig": ("8a6b58", "5d463c"), "leaf": ("93c65e", "62a058"), "light": ("bddb75", "88b65f"), "deep": ("74b158", "4b8c56")}


def _birch(name, path, thick, clumps, seed, each=50, hang=1.05, many=5):
    p = Plant(name, BIRCH_PAINT, seed=seed, codes={"bark": BIRCH})
    trunk = p.tube(path, thick, "bark", 8, 3, shape=roots(4, .55, .22, 30))
    p.branches(trunk, clumps, .050, "twig", low=1.0, sides=4, up=.2)
    p.crown(clumps, each=each, long=.40, outline=BIRCH_TWIG, droop=1.1, lift=.45, fins=.6, sway=(.03, .10), dabs=.6, bare=.5, sides=6, rows=4, far=.4, size=.78, bumps=.22, flat=.6)
    heart = np.mean([c[:3] for c in clumps], axis=0)
    line = np.asarray(trunk, F)
    for i, c in enumerate(clumps):
        # They hang on the side that looks away from the trunk.
        near = line[int(np.argmin(np.abs(line[:, 1] - c[1])))]
        far = math.hypot(c[0] - near[0], c[2] - near[2])
        aside = math.degrees(math.atan2(c[2] - near[2], c[0] - near[0]))
        n = many if c[3] > .42 else many - 2
        for k in range(n):
            a = math.radians(aside + (k / (n - 1) - .5) * (200 if far > .3 else 300))
            _curtain(p, c, a, hang * (.50 + .75 * p.rng.random()) * min(c[3] / .55, 1), .14 + .06 * p.rng.random(), .21, ("leaf", "light", "leaf", "deep")[int(p.rng.integers(4))], heart, .72, .14)
    return p


def _curtain(p, clump, a, far, wide, leaf, paint, heart, slim=.7, sway=.2, low=.35, layers="nf"):
    """One hanging twig on the edge of a clump: a narrow band with leaves on both sides."""
    y = -.12 + .3 * p.rng.random()
    w = math.sqrt(1 - y * y)
    n0 = np.array([math.cos(a) * w, y, math.sin(a) * w], F)
    top = np.array(clump[:3], F) + n0 * np.array(clump[3:6], F) * .88
    aside = unit(np.array([n0[0], 0, n0[2]], F))
    far = min(far, top[1] - low)
    line = [top - aside * .10, top + aside * .06 * far - (0, far * .12, 0), top + aside * .11 * far - (0, far * .45, 0), top + aside * .10 * far - (0, far * .78, 0), top + aside * .07 * far - (0, far, 0)]
    face = unit(aside + (0, .25, 0) + unit(top - np.asarray(heart, F)) * .4)
    across = unit(np.cross(aside, (0, 1, 0)))
    p.blade(line, [wide * .5, wide, wide * .95, wide * .7, 0], paint, across, [sway * .1, sway * .25, sway * .5, sway * .8, sway], face, layers=layers, leaves=(leaf * .95, slim * .36))
    steps = int(far / leaf / .72)
    for j in range(steps):
        t = (j + .6) / steps
        k0 = min(int(t * 4), 3)
        spot = np.asarray(line[k0]) * (1 - (t * 4 - k0)) + np.asarray(line[k0 + 1]) * (t * 4 - k0)
        s = 1 if j % 2 else -1
        p.leaf(spot + across * s * wide * .26, unit((0, -1, 0) + across * s * .5 + aside * .1), aside, leaf * (1.1 - .3 * t), slim, paint, KITE, sway * (.1 + .9 * t), .05, normal=face)


def birch():
    return _birch("birch", [(0, -.25, 0), (.02, .4, 0), (.12, 1.8, .05), (.0, 3.6, .02), (.12, 5.2, -.04), (.02, 7.0, 0)], [.23, .17, .14, .115, .075, .02],
                  [(.92, 3.35, .28, .64, .48, .60), (-.80, 3.85, .22, .68, .54, .62), (.16, 3.75, -.86, .62, .50, .60), (-.10, 3.45, .82, .56, .44, .52), (.70, 4.75, -.16, .66, .54, .62),
                   (-.55, 5.10, -.30, .60, .50, .58), (-.02, 4.80, .62, .58, .48, .54), (.42, 5.90, .16, .50, .44, .48), (-.26, 6.25, .02, .42, .42, .40), (.10, 7.00, 0, .30, .44, .30)], 3)


def birch_slim():
    return _birch("birch_slim", [(0, -.25, 0), (-.02, .4, .02), (-.12, 1.7, .02), (.06, 3.4, -.05), (-.05, 5.4, .02), (.05, 7.8, 0)], [.20, .145, .12, .10, .07, .018],
                  [(.62, 3.95, .16, .52, .42, .48), (-.58, 4.45, .10, .54, .46, .50), (.10, 4.70, -.52, .50, .42, .48), (.16, 5.05, .50, .48, .42, .46), (-.42, 5.75, -.14, .48, .44, .46),
                   (.36, 6.15, .0, .44, .44, .42), (-.16, 6.95, .06, .36, .46, .36), (.06, 7.75, 0, .24, .46, .24)], 8, each=58, hang=1.0)


def birch_bent():
    """Leans far over, as if it were listening to something."""
    return _birch("birch_bent", [(0, -.25, 0), (.06, .35, 0), (.42, 1.6, .05), (1.02, 3.0, 0), (1.85, 4.2, -.05), (3.1, 5.0, 0)], [.24, .18, .15, .12, .08, .025],
                  [(.70, 3.95, .42, .60, .46, .56), (1.12, 4.15, -.58, .62, .48, .58), (1.55, 4.85, .40, .62, .48, .58), (2.15, 5.05, -.34, .66, .50, .62), (2.70, 4.95, .48, .60, .44, .56),
                   (3.20, 5.20, -.10, .58, .44, .54), (3.80, 4.75, .06, .46, .38, .44)], 5, hang=1.35, many=7)


# ---------------------------------------------------------------- rowan

ROWAN = {"bark": ("a08d78", "6f5d50"), "leaf": ("6db05e", "478a57"), "light": ("9dc968", "6ba35c"), "deep": ("559a5a", "3a7850"), "ripe": ("f4774c", "c8443c"), "berry": ("da2c38", "a31f33")}


def _rowan_leaves(p, clumps):
    p.crown(clumps, each=19, long=.52, outline=BLUNT, droop=.75, dabs=.5, sides=8, rows=5, size=.82, bumps=.18, far=.6)
    p.crown(clumps, each=19, long=.63, outline=ROWAN_TWIG, droop=.6, lift=.6, fins=.65, dabs=.6, bend=.4, sides=3, rows=2, size=.3, layers="n")
    p.fruit(clumps, 9, .100, "berry", -.75, .05, many=6, hang=.12)


def rowan():
    p = Plant("rowan", ROWAN, seed=21, codes={"bark": BARK})
    a = p.tube([(0, -.2, 0), (.05, .3, 0), (.28, 1.3, .05), (.42, 2.4, .1), (.50, 3.6, .05)], [.19, .13, .10, .08, .03], "bark", 7, shape=roots(4, .6, .25))
    b = p.tube([(-.04, .05, .02), (-.18, .8, -.05), (-.42, 1.8, -.15), (-.55, 3.0, -.2)], [.12, .10, .08, .03], "bark", 6)
    clumps = [(1.05, 2.95, .2, .82, .62, .78), (-.98, 2.85, -.25, .85, .62, .8), (.15, 2.9, .95, .78, .58, .74), (.05, 3.1, -1.0, .76, .56, .72), (-.35, 3.85, .1, .92, .68, .86), (.55, 4.1, -.05, .85, .66, .8)]
    p.branches(a, clumps[0:1] + clumps[2:3] + clumps[5:], .06, low=.8)
    p.branches(b, clumps[1:2] + clumps[3:5], .06, low=.8)
    _rowan_leaves(p, clumps)
    return p


def rowan_wide():
    p = Plant("rowan_wide", ROWAN, seed=25, codes={"bark": BARK})
    a = p.tube([(0, -.2, 0), (-.03, .3, 0), (-.10, 1.1, 0), (.05, 2.0, .05), (.0, 3.2, 0)], [.22, .155, .13, .10, .04], "bark", 7, shape=roots(5, .6, .25))
    clumps = [(1.2, 2.5, .3, .85, .58, .8), (-1.2, 2.65, .15, .88, .6, .82), (.2, 2.45, -1.15, .8, .56, .76), (.0, 2.6, 1.2, .82, .56, .78), (.35, 3.45, -.1, 1.02, .7, .95)]
    p.branches(a, clumps, .075, low=.7)
    _rowan_leaves(p, clumps)
    return p


# ---------------------------------------------------------------- apple

APPLE = {"bark": ("9a7657", "694a39"), "leaf": ("76b35b", "4d8d55"), "light": ("a6cd68", "74aa5d"), "deep": ("5c9f58", "3f7f51"), "apple": ("e23d3a", "ad2836")}


def _apple(name, path, thick, clumps, seed, blossom=False):
    paints = dict(APPLE)
    if blossom:
        paints = {"bark": APPLE["bark"], "leaf": ("ffe3df", "e5b0b7"), "light": ("fffaf2", "f1cdca"), "deep": ("f6c0c4", "cf8f9c"), "green": ("8fc168", "5f9d5a")}
    p = Plant(name, paints, seed=seed, codes={"bark": BARK})
    trunk = p.tube(path, thick, "bark", 9, 3, shape=roots(5, .7, .28, 10))
    p.branches(trunk, clumps, .105, low=.35, up=.5)
    if blossom:
        p.crown(clumps, each=34, long=.46, outline=CLOUD, dabs=.7, droop=.5, lift=.5, bumps=.16, far=.42)
        p.crown(clumps, each=11, long=.42, outline=APPLE_TWIG, light="green", deep="green", paint="green", core="green", size=.3, sides=3, rows=2, fins=.8, droop=.4, lift=.7, layers="n")
    else:
        p.crown(clumps, each=24, long=.50, outline=BLUNT, dabs=.5, droop=.7, bumps=.16, sides=8, far=.45)
        p.crown(clumps, each=20, long=.50, outline=APPLE_TWIG, dabs=.7, droop=.5, lift=.6, fins=.6, sides=3, rows=2, size=.3, layers="n")
        for at in p.fruit(clumps, 13, .115, "apple", -.75, .35, hang=.05, sides=7, rows=4):
            p.leaf(at + (0, .10, 0), unit(p.rng.normal(0, 1, 3) * (1, .2, 1)), (0, 1, 0), .16, 1.1, "light", KITE, .06)
    return p


def apple():
    return _apple("apple", [(0, -.2, 0), (.04, .3, .02), (-.10, .95, 0), (.12, 1.6, .06), (.02, 2.5, 0)], [.28, .21, .18, .17, .07],
                  [(1.25, 2.35, .25, .95, .62, .9), (-1.25, 2.45, .30, .98, .64, .92), (.05, 2.4, -1.25, .92, .6, .88), (.25, 2.5, 1.2, .9, .6, .85), (.0, 3.2, -.05, 1.2, .78, 1.12)], 31)


def apple_old():
    """Low and crooked: the ladder leans on this one."""
    return _apple("apple_old", [(0, -.2, 0), (.10, .3, 0), (.42, .85, .05), (.30, 1.45, .10), (-.15, 2.2, 0)], [.33, .25, .22, .20, .08],
                  [(1.55, 2.05, .1, 1.0, .6, .95), (-1.35, 2.35, -.3, .95, .62, .9), (.35, 2.1, 1.35, .95, .58, .9), (.35, 2.25, -1.3, .92, .6, .88), (-.25, 2.95, .1, 1.1, .7, 1.05), (.85, 2.85, .1, .85, .58, .8)], 34)


def apple_blossom():
    return _apple("apple_blossom", [(0, -.2, 0), (-.04, .3, .02), (.10, .95, 0), (-.10, 1.6, .06), (.0, 2.5, 0)], [.28, .21, .18, .17, .07],
                  [(1.2, 2.45, .3, .92, .62, .88), (-1.2, 2.35, .2, .96, .62, .92), (.1, 2.5, -1.2, .9, .6, .86), (-.2, 2.45, 1.22, .9, .6, .86), (.05, 3.25, 0, 1.15, .8, 1.08)], 36, True)


# ---------------------------------------------------------------- linden

LINDEN = {"bark": ("93816c", "645548"), "leaf": ("82c164", "559a5a"), "light": ("aed777", "7bb162"), "deep": ("64ab59", "448957")}


def linden():
    p = Plant("linden", LINDEN, seed=41, codes={"bark": BARK})
    trunk = p.tube([(0, -.25, 0), (.02, .5, 0), (-.03, 1.6, .03), (.03, 2.8, 0), (0, 4.8, 0)], [.40, .30, .25, .22, .10], "bark", 10, shape=roots(6, .75, .35))
    clumps = [(1.35, 3.45, .35, 1.05, .85, 1.0), (-1.3, 3.55, .5, 1.05, .85, 1.0), (.0, 3.45, -1.4, 1.05, .85, 1.0), (.2, 3.5, 1.4, 1.0, .8, .95), (1.0, 4.75, -.55, 1.1, .95, 1.05),
              (-.95, 4.85, -.35, 1.1, .95, 1.05), (.05, 4.7, .95, 1.1, .95, 1.05), (.05, 5.95, .0, 1.2, 1.0, 1.15)]
    p.branches(trunk, clumps[:4], .12)
    p.crown(clumps, each=32, long=.52, outline=TREFOIL, dabs=.5, calm=.62, droop=.75, lift=.38, sides=8, far=.35)
    return p


def linden_tall():
    p = Plant("linden_tall", LINDEN, seed=43, codes={"bark": BARK})
    trunk = p.tube([(0, -.25, 0), (-.02, .5, 0), (.04, 1.8, .03), (-.03, 3.2, 0), (.02, 5.6, 0)], [.38, .28, .23, .20, .08], "bark", 10, shape=roots(6, .75, .35, 40))
    clumps = [(1.0, 3.7, .2, 1.05, .9, 1.0), (-.95, 3.85, .4, 1.05, .9, 1.0), (-.05, 3.75, -1.05, 1.05, .9, 1.0), (.1, 4.4, 1.0, 1.0, .9, .95), (.65, 5.15, -.4, 1.05, 1.0, 1.0),
              (-.6, 5.5, .05, 1.05, 1.0, 1.0), (.05, 6.75, .0, .95, 1.05, .9)]
    p.branches(trunk, clumps[:4], .11)
    p.crown(clumps, each=33, long=.50, outline=TREFOIL, dabs=.5, calm=.62, droop=.75, lift=.38, sides=8, far=.35)
    return p


# ---------------------------------------------------------------- willow

WILLOW = {"bark": ("8e7b62", "5f4f42"), "leaf": ("a3cb70", "6fa362"), "light": ("c9df8b", "93bd6c"), "deep": ("83b866", "588f5b")}


def _willow(name, path, thick, clumps, seed, long, many):
    p = Plant(name, WILLOW, seed=seed, codes={"bark": OLD_BARK})
    trunk = p.tube(path, thick, "bark", 10, 3, shape=roots(6, .8, .35, 15))
    p.branches(trunk, clumps, .15, low=.55, up=.4)
    p.crown(clumps, each=44, long=.46, outline=OVAL, wide=.55, droop=1.1, lift=.3, dabs=.45, sway=(.02, .09), bare=.5)
    heart = np.mean([c[:3] for c in clumps], axis=0) - (0, 1.0, 0)
    for i, c in enumerate(clumps):
        rim = c[0] ** 2 + c[2] ** 2 > .6
        n = many if rim else many // 2
        out = math.degrees(math.atan2(c[2], c[0]))
        # Most of the hanging twigs are on the outer side, long and short in turns.
        for k in range(n):
            a = math.radians(out + (k / max(n - 1, 1) - .5) * (210 if rim else 360))
            _curtain(p, c, a, long * (.72 + .5 * p.rng.random()) * (1 if rim else .7), .30 + .16 * p.rng.random(), .42, ("leaf", "light", "leaf", "deep")[int(p.rng.integers(4))], heart, .42, .24)
    return p


def willow():
    return _willow("willow", [(0, -.3, 0), (.08, .5, .02), (-.12, 1.4, .05), (.10, 2.3, 0), (0, 3.6, 0)], [.62, .46, .40, .38, .16],
                   [(1.7, 4.4, .3, 1.15, .75, 1.1), (-1.65, 4.5, .5, 1.15, .75, 1.1), (.15, 4.4, -1.7, 1.1, .72, 1.05), (-.1, 4.45, 1.75, 1.1, .72, 1.05), (.1, 5.35, 0, 1.6, .95, 1.5)], 51, 3.3, 11)


def willow_leaning():
    """Leans out over the water."""
    return _willow("willow_leaning", [(0, -.3, 0), (.10, .45, 0), (.62, 1.4, .02), (1.05, 2.4, .05), (1.25, 3.3, 0)], [.55, .41, .35, .30, .14],
                   [(2.75, 3.85, .3, 1.1, .7, 1.05), (.0, 4.25, .65, 1.05, .7, 1.0), (1.2, 4.1, -1.45, 1.05, .7, 1.0), (1.35, 4.2, 1.5, 1.0, .68, .95), (1.35, 4.95, 0, 1.45, .85, 1.35)], 53, 2.9, 10)


# ---------------------------------------------------------------- spruce

SPRUCE = {"bark": ("7d6250", "543f36"), "leaf": ("3f9169", "2a6b51"), "light": ("63b07a", "438a63"), "deep": ("2d7558", "1f5746"), "beard": ("a9bd96", "7c927a")}


def _bough(p, start, angle, far, fall, half, teeth, heart, sway, lift, layers):
    """One bough: a ridge that hangs out from the trunk and turns up a little at its tip, and on both sides of it twigs that
    point outward and forward and hang like the hem of a skirt."""
    out = np.array([math.cos(angle), 0, math.sin(angle)], F)
    across = np.array([-out[2], 0, out[0]], F)
    mid = lambda u: start + out * far * u + np.array([0, -fall * u ** 1.15 + lift * far * max(u - .62, 0) ** 1.4 * 2.4, 0], F)
    points, paints, moves, corners, needles = [], [], [], [], []

    def put(three, names, us):
        b = len(points)
        points.extend(three), paints.extend(names), moves.extend([sway * u for u in us]), corners.append((b, b + 1, b + 2))
        foot, end = np.linalg.norm(three[1] - three[0]) / 2, np.linalg.norm(three[2] - (three[0] + three[1]) / 2)
        needles.extend([(-NEEDLES, -foot), (-NEEDLES, foot), (end - NEEDLES, 0)])
    step = .74 / teeth
    for k in range(teeth):
        u = .16 + step * (k + .35)
        wide = half * (.72 + .28 * math.sin(min(k / max(teeth - 1, 1) * 1.9 + .5, math.pi) )) * (1 - .52 * max(u - .42, 0) / .5)
        inside, outside = ("deep", "leaf") if u < .34 else ("leaf", "light")
        for s in (-1, 1):
            tip = mid(u + step * .85) + across * s * wide * (1 + (p.rng.random() - .5) * .24) - np.array([0, wide * .50, 0], F)
            put([mid(max(u - step * .72, .02)), mid(min(u + step * .72, .98)), tip], [inside, "leaf", outside], [u, u, u + .15])
    e = mid(.80)
    put([e + across * half * .20 - (0, half * .10, 0), e - across * half * .20 - (0, half * .10, 0), mid(1.0)], ["leaf", "leaf", "light"], [.8, .8, 1])
    points = np.array(points, F)
    normals = unit(unit(points - np.asarray(heart, F)) * .60 + out * .25 + (0, .45, 0))
    p.bit(points, normals, corners, paints, moves, layers, np.array(needles, F))


def _spruce(name, high, foot, reach, seed, count=9, droop=.62, trunk=.2, lean=.12, beard=0, vary=.18, stagger=0.0, power=.92, step=.52, teeth=4, slim=.13):
    """`reach`: how far the lowest boughs go, `step`: how close the storeys are, for each metre of them. So they come closer to
    each other toward the top, where the boughs are short, and the trunk does not show there."""
    p = Plant(name, SPRUCE, seed=seed, codes={"bark": OLD_BARK})
    bend = lambda y: (lean * math.sin(y / high * 2.6), lean * .6 * math.sin(y / high * 3.4 + 1))
    p.tube([(0, -.25, 0), (*[bend(.4)[0]], .4, bend(.4)[1]), (bend(high * .45)[0], high * .45, bend(high * .45)[1]), (bend(high)[0], high * .97, bend(high)[1])],
           [trunk * 1.35, trunk, trunk * .62, .015], "bark", 7, 3, shape=roots(5, .7, .28))
    wide_at = lambda y: reach * max(1 - (y - foot) / (high - foot), 0) ** power + slim
    # The dark inside, so that one does not see through it.
    core = [(bend(y)[0], y, bend(y)[1]) for y in np.linspace(foot + .35, high * .98, 6)]
    p.tube(core, [(wide_at(q[1]) - slim) * .24 + .015 for q in core], "deep", 6, 1, .01, layers="nf")
    shades = 4
    for k in range(shades):
        t0, t1 = k / shades, (k + 1) / shades
        y0, y1 = foot + (high - foot) * t0 * .94, foot + (high - foot) * min(t1 * .94 + .10, 1)
        b = bend((y0 + y1) / 2)
        p.tube([(b[0], y0 - .12, b[1]), (b[0], y1, b[1])], [reach * (1 - t0) ** power * .82, .03], "deep", 6, 1, .02, layers="s", end="tip")
    y, k = foot + .22, 0
    while y < high - .12:
        t = (y - foot) / (high - foot)
        wide = wide_at(y) * (1 + (p.rng.random() - .5) * stagger)
        fall = wide * droop * (1 - .30 * t)
        axis = np.array([bend(y)[0], y + fall * .55, bend(y)[1]], F)
        heart = np.array([bend(y)[0], y - wide * .5, bend(y)[1]], F)
        many = max(5, int(round(count * (1 - .40 * t))))
        for layer in "nf":
            n = many if layer == "n" else max(5, int(round(many * .72)))
            turn = k * 2.4 + p.rng.random()
            for i in range(n):
                a = turn + (i + (p.rng.random() - .5) * .40) / n * 2 * math.pi
                far = wide * (1 + (p.rng.random() - .5) * 2 * vary)
                half = max(math.pi * wide / n * .92, .07)
                own = fall * (.85 + .3 * p.rng.random()) * (1 if layer == "n" else 1.1)
                _bough(p, axis, a, far, own, half, (teeth if wide > .95 else 3 if wide > .55 else 2) if layer == "n" else 2 if wide > .75 else 1,
                       heart, .02 + .035 * (1 - t), .20, layer)
        if beard and .05 < t < .62:
            for _ in range(beard):
                a = p.rng.random() * 6.283
                q = np.array([bend(y)[0] + math.cos(a) * wide * .72, y - fall * .10, bend(y)[1] + math.sin(a) * wide * .72], F)
                long = .30 + .35 * p.rng.random()
                p.blade([q, q - (0, long * .6, 0), q - (0, long, 0)], [.13, .10, 0], "beard", (-math.sin(a), 0, math.cos(a)), [.03, .08, .14], (math.cos(a), .5, math.sin(a)))
        y += max(wide * step, .20) * (1 + (p.rng.random() - .5) * stagger)
        k += 1
    top = np.array([bend(high)[0], high, bend(high)[1]], F)
    for side in ((1, 0, 0), (0, 0, 1)):
        p.blade([top - (0, .30, 0), top + (0, .05, 0), top + (.02, .26, 0)], [.09, .06, 0], "light", side, [.05, .06, .08], (0, 1, 0), layers="nf")
    return p


def spruce_young():
    return _spruce("spruce_young", 3.0, .06, 1.02, 61, 8, .70, .08, .05, stagger=.14, step=.34, teeth=3, slim=.10)


def spruce():
    return _spruce("spruce", 7.6, .42, 1.85, 62, 9, .80, .19, .14, stagger=.24, step=.35)


def spruce_old():
    """Dark, tall and ragged, with grey beards of lichen; one can creep under its skirts."""
    return _spruce("spruce_old", 10.4, 1.15, 2.40, 65, 10, .92, .30, .28, beard=1, vary=.27, stagger=.40, power=.80, step=.34)


# ---------------------------------------------------------------- pine

PINE_PAINT = {"foot": ("94705a", "644a3f"), "bark": ("dd9259", "b16842"), "leaf": ("5da56b", "3c7f59"), "light": ("8cc577", "5da065"), "deep": ("458c5e", "2f6d50")}


def _pine(name, path, thick, clumps, seed, stubs=3):
    p = Plant(name, PINE_PAINT, seed=seed, codes={"bark": PINE, "foot": PINE})
    n = len(path)
    paints = ["foot"] * 2 + ["bark"] * (n - 2)
    trunk = p.tube(path, thick, paints, 9, 3, shape=roots(5, .5, .28))
    p.branches(trunk, clumps, .10, low=.25, up=.9)
    for k in range(stubs):
        a = p.rng.random() * 6.283
        i = int(len(trunk) * (.42 + .13 * k))
        q = trunk[min(i, len(trunk) - 1)]
        out = np.array([math.cos(a), .25, math.sin(a)], F)
        p.tube([q, q + out * .25, q + out * .45 + (0, -.05, 0)], [.035, .028, .012], "foot", 4, 1)
    p.crown(clumps, each=62, long=.46, outline=STAR, wide=.85, lift=.85, droop=.05, bend=.05, dabs=.5, bare=.5, sides=8, rows=5, sway=(.03, .07), jitter=.12, veins="needles", far=.42, far_leaf=THREE)
    return p


def pine():
    return _pine("pine", [(0, -.25, 0), (.03, .5, 0), (.16, 2.2, .04), (.02, 4.3, .10), (-.22, 6.2, .02), (-.05, 8.0, 0)], [.36, .26, .21, .18, .15, .07],
                 [(1.35, 6.55, .3, 1.15, .46, 1.0), (-1.45, 7.0, .35, 1.1, .46, 1.0), (.15, 7.1, -1.25, 1.1, .44, .95), (.2, 7.65, 1.0, 1.05, .44, .95), (-.05, 8.35, -.05, 1.35, .55, 1.2)], 71)


def pine_crooked():
    return _pine("pine_crooked", [(0, -.25, 0), (-.05, .45, 0), (-.42, 1.8, .05), (-.30, 3.3, .1), (.38, 4.6, 0), (.55, 5.9, 0)], [.36, .27, .22, .19, .16, .07],
                 [(1.85, 5.15, .2, 1.1, .42, .95), (-.95, 5.35, .35, 1.1, .44, 1.0), (.55, 5.55, -1.25, 1.0, .42, .95), (.6, 6.3, .15, 1.45, .55, 1.25)], 74)


# ---------------------------------------------------------------- the magic forest

MAGIC = {"bark": ("7a6283", "4d3c60"), "leaf": ("8f8ad4", "615da6"), "light": ("b9abea", "8a7fc8"), "deep": ("6c6fbd", "4a4a8f"), "bloom": ("fff2b8", "ffd98a"), "lamp": ("ffc9e6", "f08fc4")}
MAGIC_ROSE = dict(MAGIC, leaf=("e29ccb", "b0699f"), light=("f6c6e0", "cf8dbb"), deep=("c57fb9", "8f5591"), lamp=("bff0ff", "7fcfe8"))


def _curl(p, at, way, arm, size, thick, turns=1.5, side=None):
    """An arm that leaves the trunk and curls up at its end like a fern in spring."""
    way, at = unit(way), np.asarray(at, F)
    side = unit(np.cross(way, (0, 1, 0)) if side is None else side)
    over = np.cross(side, way)
    foot = at + way * arm
    points, thicks = [at, at + way * arm * .5 - over * arm * .10], [thick * 1.25, thick * 1.1]
    n = int(turns * 9)
    for i in range(n + 1):
        t = i / n
        a = t * turns * 2 * math.pi
        r = size * ((1 - t) ** .85 * .90 + .10)
        points.append(foot + over * (size - r * math.cos(a)) + way * r * math.sin(a))
        thicks.append(thick * (1 - .72 * t))
    p.tube(points, thicks, "bark", 6, 1, layers="n")
    # (From afar a flat band that curls up in the same way.)
    line, wide = np.array(points[::2] + points[-1:], F), np.array(thicks[::2] + thicks[-1:], F)
    along = np.gradient(line, axis=0)
    off = np.array([unit(np.cross(side, q)) for q in along]) * wide[:, None]
    band = np.concatenate([line - off, line + off])
    m = len(line)
    p.bit(band, np.array([side] * (2 * m)), [c for i in range(m - 1) for c in ((i, i + 1, m + i), (i + 1, m + i + 1, m + i))], "bark", 0, "f")


def _pods(p, places, size=.13, paint="lamp", long=(.25, .7)):
    """Lanterns of seed that hang on threads and shine."""
    for q in places:
        far = long[0] + (long[1] - long[0]) * p.rng.random()
        q = np.asarray(q, F)
        p.tube([q, q - (0, far, 0)], [.010, .010], "bark", 3, 1, [.03, .12])
        p.blob(q - (0, far + size * 1.1, 0), (size * .82, size * 1.15, size * .82), paint, 6, 4, .13)
        p.blob(q - (0, far + size * 1.1, 0), size * 1.3, paint, 4, 2, .13, layers="f")


def _blooms(p, clumps, count, size=.10, paint="bloom"):
    c = np.array([q[:6] for q in clumps], F)
    for i in range(len(c)):
        for n0 in spread(int(count * c[i, 3]), i * 2.1 + .4):
            at = c[i, :3] + n0 * c[i, 3:] * 1.02
            if n0[1] < -.55 or p._inside(at, c, i):
                continue
            n = unit(n0 / c[i, 3:])
            p.flower(at, n, 5, size * .12, size, paint, .15, .8, KITE, .06, p.rng.random() * 6, n)


def magic_spiral():
    p = Plant("magic_spiral", MAGIC, seed=81, codes={"bark": BARK, "bloom": GLOW, "lamp": GLOW})
    line, thick = [], []
    for i in range(13):
        t = i / 12
        a = t * 3.6 * math.pi
        r = .34 * math.sin(min(t * 1.25, 1) * math.pi) + .02
        line.append((math.cos(a) * r, -.25 + 5.3 * t, math.sin(a) * r))
        thick.append(.36 * (1 - t) ** .8 + .09)
    trunk = p.tube(line, thick, "bark", 9, 2, shape=roots(5, 1.0, .35))
    clumps = [(1.45, 3.7, .25, .95, .62, .9), (-1.4, 4.15, .35, 1.0, .66, .92), (.1, 4.5, -1.35, .9, .6, .85), (.15, 5.5, .15, 1.35, .82, 1.25), (.35, 4.0, 1.35, .8, .55, .75)]
    p.branches(trunk, clumps, .12, low=.3, up=.8)
    p.crown(clumps, each=31, long=.54, outline=TREFOIL, dabs=.5, calm=.55, bumps=.16, far=.45)
    _curl(p, trunk[len(trunk) * 5 // 12], (-.80, .22, -.50), .75, .40, .10, 1.7)
    _curl(p, trunk[len(trunk) * 7 // 24], (.80, .16, .52), .80, .34, .09, 1.6)
    _curl(p, trunk[len(trunk) * 6 // 12], (.25, .30, -.95), .55, .28, .075, 1.5)
    _blooms(p, clumps, 5)
    _pods(p, [(1.9, 3.3, .6), (1.05, 3.2, -.25), (-1.75, 3.7, .8), (-1.05, 3.65, -.2), (.3, 4.05, -1.8), (.6, 3.6, 1.8)])
    return p


def magic_umbrella():
    """Two trunks wound round each other, and a wide roof."""
    p = Plant("magic_umbrella", MAGIC_ROSE, seed=83, codes={"bark": BARK, "bloom": GLOW, "lamp": GLOW})
    for s in (0, math.pi):
        line, thick = [], []
        for i in range(11):
            t = i / 10
            a = s + t * 2.4 * math.pi
            r = .42 * (1 - t) ** 1.4 + .12 + .55 * max(t - .72, 0) * 2.2
            line.append((math.cos(a) * r, -.25 + 5.6 * t, math.sin(a) * r))
            thick.append(.24 * (1 - t) ** .7 + .075)
        trunk = p.tube(line, thick, "bark", 7, 2, shape=roots(3, .9, .3))
    clumps = [(1.75, 5.35, .4, 1.15, .52, 1.05), (-1.7, 5.45, .55, 1.15, .52, 1.05), (.3, 5.4, -1.75, 1.1, .5, 1.0), (.0, 5.4, 1.8, 1.1, .5, 1.0), (0, 5.95, 0, 1.75, .72, 1.6)]
    p.branches(trunk, clumps[:4], .11, low=.75, up=-.5)
    p.crown(clumps, each=34, long=.50, outline=TREFOIL, dabs=.5, calm=.5, bumps=.16, far=.32)
    for c in clumps[:4]:
        p.strands(c, 7, 1.15, .24, 1.0, ("leaf", "light", "bloom"), .62, .2, (.03, .15), low=-.5, high=-.1)
    _blooms(p, clumps, 4)
    return p


def magic_candle():
    """Arms that curl outward and up, a ball of leaves in each hand."""
    p = Plant("magic_candle", dict(MAGIC, leaf=("7fa8d8", "5478ad"), light=("addcee", "7cb0cf"), deep=("6d86cb", "4a5c9d"), lamp=("ffe2a0", "ffc46a")), seed=86, codes={"bark": BARK, "bloom": GLOW, "lamp": GLOW})
    trunk = p.tube([(0, -.25, 0), (.03, .5, 0), (-.12, 1.3, .06), (.12, 2.2, -.06), (0, 3.3, .02), (.05, 4.6, 0)], [.42, .31, .25, .23, .17, .08], "bark", 10, 3, shape=roots(6, 1.1, .4))
    clumps = []
    for k, (a, far, y, size) in enumerate([(15, 1.75, 3.35, .72), (100, 1.55, 3.95, .66), (170, 1.8, 3.15, .74), (240, 1.5, 3.8, .64), (310, 1.7, 3.5, .70)]):
        o = ring(a, 1)
        h = y - 1.15
        p.tube([(0, h - .25, 0), o * far * .45 + (0, h - .42, 0), o * far * .95 + (0, h - .1, 0), o * far * 1.05 + (0, y - .55, 0), o * far * .98 + (0, y, 0)], [.15, .13, .105, .085, .05], "bark", 6, 3)
        clumps.append((o[0] * far, y + .15, o[2] * far, size, size * .82, size))
    clumps.append((.05, 5.05, 0, 1.0, .88, .98))
    p.crown(clumps, each=34, long=.49, outline=TREFOIL, dabs=.5, calm=.25, bumps=.16, far=.45)
    _blooms(p, clumps, 6)
    _pods(p, [np.array(c[:3]) - (0, c[4] * .75, 0) + ring(k * 70, .3) for k, c in enumerate(clumps[:5])], .12, long=(.18, .5))
    _curl(p, trunk[len(trunk) // 5], (.35, .20, -.90), .45, .27, .075, 1.6)
    _curl(p, trunk[len(trunk) // 4], (-.75, .20, .70), .40, .24, .070, 1.6)
    return p


# ---------------------------------------------------------------- saplings

def _sapling(name, paints, codes, path, thick, twigs, leaf, outline, slim, seed, first=.30, droop=0.0):
    """A thin stem and twigs all the way up, each with leaves on both sides."""
    p = Plant(name, paints, seed=seed, codes=codes)
    line = p.tube(path, thick, "bark", 5, 2, [0, .01, .03, .05], layers="nfs")
    heart = np.array([0, path[-1][1] * .55, 0], F)
    for k in range(twigs):
        t = first + (1 - first) * (k + .2) / twigs
        at = line[min(int(t * (len(line) - 1) + .5), len(line) - 1)]
        o = ring(k * 137.5 + 20, 1)
        long = path[-1][1] * .26 * (1.15 - .62 * (t - first) / (1 - first)) * (.85 + .3 * p.rng.random())
        way = unit(o + (0, .55 + .7 * t, 0))
        move = .02 + .05 * t
        name_ = "deep" if t < .45 else "leaf" if k % 3 else "light"
        p.tube([at, at + way * long * .6, at + way * long + (0, -long * .12, 0)], [.012, .010, .006], "twig" if "twig" in paints else "bark", 3, 1, [0, move * .5, move], end="open")
        for j in range(4):
            u = (.40, .62, .84, 1.0)[j]
            q = at + way * long * u - (0, long * .12 * u * u, 0)
            side = np.cross(way, (0, 1, 0)) * (0 if j == 3 else 1 if j % 2 else -1)
            to = unit(way * .75 + side * .85 - np.array([0, droop, 0], F))
            p.leaf(q, to, (0, .5, 0) + o, leaf * (1.1 - .15 * j + .2 * p.rng.random()), slim, name_ if j < 2 else "light" if t > .5 else "leaf", outline, move * (1 + .5 * u), .22, .10,
                   normal=unit((q - heart) * (1, .4, 1) + (0, .55, 0)), layers="nf")
    p.leaf(line[-1] - (0, .03, 0), (0.1, 1, 0), (1, 0, .3), leaf * 1.2, slim, "light", outline, .09, .1, .1, normal=(0, 1, .2), layers="nf")
    p.blob((0, path[-1][1] * .68, 0), (path[-1][1] * .20, path[-1][1] * .30, path[-1][1] * .20), "leaf", 6, 4, .03, layers="s")
    return p


def sapling_birch():
    return _sapling("sapling_birch", BIRCH_PAINT, {"bark": BIRCH}, [(0, -.1, 0), (.04, .7, 0), (-.03, 1.4, .03), (.05, 2.1, 0)], [.045, .035, .025, .010], 11, .27, ROUND, 1.0, 91, droop=.25)


def sapling_oak():
    """A little oak: crooked twigs, and at the end of each a rosette of real oak leaves."""
    p = Plant("sapling_oak", OAK, seed=93, codes={"bark": BARK})
    stem = p.tube([(0, -.1, 0), (-.07, .42, .03), (.05, .92, -.03), (-.04, 1.40, .03), (.03, 1.78, 0)], [.055, .045, .036, .025, .012], "bark", 6, 2, [0, .01, .03, .05, .07], layers="nfs")
    heart = np.array([0, 1.0, 0], F)

    def rosette(at, way, many, long, move, turn, rise=.25):
        for j in range(many):  # by turns one that rises and one that hangs
            to = unit(ring(turn + j * 360 / many, 1) + way * rise + (0, (.45, -.50, .05)[j % 3], 0))
            paint = "light" if at[1] > 1.35 or j % 3 == 0 else "deep" if at[1] < .85 else "leaf"
            normal = unit((at + to * long * .5 - heart) * (1, .5, 1) + (0, .7, 0))
            p.leaf(at, to, way, long * (.88 + .24 * p.rng.random()), 1.3, paint, LOBED, move, .28, .12, normal=normal, layers="n")
            p.leaf(at, to, way, long, 1.5, paint, KITE, move, .28, .12, normal=normal, layers="f")

    for k, (t, angle, long) in enumerate([(.36, 25, .40), (.46, 165, .46), (.56, 285, .40), (.68, 95, .34), (.78, 220, .30)]):
        at = stem[int(t * (len(stem) - 1) + .5)]
        o = ring(angle, 1)
        move = .03 + .05 * t
        elbow = at + o * long * .55 + (0, long * .22, 0)
        end = at + o * long * .95 + (0, long * .62, 0)
        p.tube([at, elbow, end], [.018, .014, .008], "bark", 4, 2, [0, move * .5, move], end="open")
        rosette(end, unit(end - elbow), 6, .31, move, angle + 20)
        p.leaf(elbow, unit(o + (0, -.4, 0) + np.cross(o, (0, 1, 0)) * (1 if k % 2 else -1)), (0, 1, 0), .25, 1.3, "deep", LOBED, move, .3, .12, normal=unit(o * .7 + (0, .6, 0)), layers="n")
    rosette(np.asarray(stem[-1], F), np.array([0, 1, 0], F), 7, .32, .09, 10, .85)
    p.blob((0, 1.25, 0), (.42, .55, .42), "leaf", 6, 4, .03, layers="s")
    return p


MODELS = {f.__name__: f for f in (
    oak, oak_young, birch, birch_slim, birch_bent, rowan, rowan_wide, apple, apple_old, apple_blossom, linden, linden_tall, willow, willow_leaning,
    spruce_young, spruce, spruce_old, pine, pine_crooked, magic_spiral, magic_umbrella, magic_candle, sapling_birch, sapling_oak)}
