"""What stands in the three forests and nowhere else (scripts/woods/): the giant with the tree house, the fallen one over
the stream, the den of the bear cub, the statue nobody remembers, the ant hill, the dead pine of the owl.
Made like the plants of the nature kit (leafy.py); metres; the front is toward -Z.
"""
import math

import numpy as np

from leafy import *
from stones import LOG, MOSSY_STONE, STONE, _toadstool
from trees import BIRCH_PAINT, MAGIC, SPRUCE, _curl, _curtain, _spruce


def _shelf(p, y, angle, far, wide, paint, under):
    """A bracket fungus on a trunk: a half disc with a pale rim, thick where it grows out."""
    o, side = ring(angle, 1), ring(angle + 90, 1)
    at = o * far + np.array([0, y, 0], F)
    rim, k = [], 7
    for i in range(k):
        q = (i / (k - 1) - .5) * math.pi
        rim.append(at + o * math.cos(q) * wide * .85 + side * math.sin(q) * wide)
    top, low = at + (0, wide * .42, 0) - o * .04, at - (0, wide * .20, 0) - o * .04
    p.bit(np.vstack([rim, top]), unit(np.vstack([np.array(rim) - at, [(0, 1, 0)]]) * .6 + (0, .7, 0)), [(k, i, i + 1) for i in range(k - 1)], [under] * k + [paint], 0, "n")
    p.bit(np.vstack([rim, low]), (0, -1, 0), [(k, i + 1, i) for i in range(k - 1)], under, 0, "n")


def _stubs(p, places, paint="bark"):
    """Dead branches, broken off long ago: (height, angle, how far the trunk is, how long)."""
    for y, a, r, long in places:
        o = ring(a, 1)
        p.tube([o * r * .6 + (0, y, 0), o * (r + long * .55) + (0, y + long * .02, 0), o * (r + long) + (0, y - long * .12, 0)], [.055 + long * .02, .04, .014], paint, 5, 2, layers="n")


def _old_foot(p, r, seed):
    """A thicker bark round the lower trunk, with great roots that run out over the ground."""
    def shape(a, m):
        out = 0
        for q, w in ((.3, 1.0), (1.45, .7), (2.4, 1.1), (3.7, .8), (4.6, 1.05), (5.6, .75)):
            d = np.arctan2(np.sin(a - q - seed), np.cos(a - q - seed))
            out = out + w * np.exp(-(d / .27) ** 2) * (1.15 * math.exp(-m / .26) + .30 * math.exp(-m / .95))
        return 1 + out + .035 * np.sin(5 * a + m * .8) + .03 * np.sin(9 * a - m * .5)
    p.tube([(0, -.28, 0), (0, .02, 0), (0, .35, 0), (0, 1.0, 0), (.03, 3.2, .02), (.06, 7.5, .03)], [r * 1.10, r * 1.07, r * 1.04, r * .99, r * .86, r * .60], "bark", 22, 2, shape=shape, end="open", layers="n")


def woods_giant():
    """The oldest spruce there is. Up to seven metres its trunk is bare: there is room for a tree house."""
    p = _spruce("woods_giant", 13.0, 7.35, 3.15, 71, 9, .88, .70, .10, beard=1, vary=.27, stagger=.36, power=.82, step=.36)
    _old_foot(p, .70, 0)
    _stubs(p, [(3.2, 200, .55, .7), (4.05, 95, .52, .5), (2.55, 320, .57, .45), (3.55, 20, .54, .35)])
    p.paints["fungus"] = ("e8c690", "b98f61")
    p.paints["under"] = ("fbf0d2", "d3c19c")
    for y, a, w in [(1.25, 215, .26), (1.62, 235, .19), (1.02, 238, .15), (2.1, 60, .17), (2.38, 75, .12)]:
        _shelf(p, y, a, .66 - .02 * y, w, "fungus", "under")
    return p


def woods_giant_slim():
    """Its sister on the other side of the trail."""
    p = _spruce("woods_giant_slim", 11.6, 7.2, 2.35, 74, 9, .86, .48, .08, beard=1, vary=.25, stagger=.34, power=.82, step=.38)
    _old_foot(p, .48, 1.2)
    _stubs(p, [(2.9, 120, .38, .55), (3.7, 250, .36, .6), (4.3, 20, .35, .4)])
    return p


def woods_snag():
    """A pine that has been dead for a hundred years, silver grey and full of holes. The owl's hole is toward -Z."""
    p = Plant("woods_snag", {"wood": ("b9ac94", "857a6c"), "dark": ("3d2f2a", "2a201f"), "pale": ("dcc49a", "ab9068"), "fungus": ("e8a45f", "b9713f"), "under": ("fbf0d2", "d3c19c"), "leaf": ("8fc764", "5fa05a")},
              seed=81, codes={"wood": OLD_BARK})
    bend = lambda y: np.array([.16 * math.sin(y * .55), y, .10 * math.sin(y * .7 + 1)], F)
    p.tube([(0, -.3, 0), bend(.45), bend(2.2), bend(3.6), bend(4.9), bend(5.7)], [.62, .44, .35, .31, .25, .19], "wood", 12, 3, shape=roots(6, .6, .3), end="open", layers="nfs")
    top = bend(5.7)
    for k in range(6):  # broken, not sawn
        o, q = ring(k * 60, .16), ring(k * 60 + 60, .16)
        p.bit([top + o, top + q, top + (o + q) * .45 + (0, .22 + .34 * p.rng.random(), 0), top + (0, -.1, 0)], (o + q) * 3 + (0, .4, 0), [(0, 2, 1), (0, 3, 2), (1, 2, 3)], ["wood", "wood", "pale", "dark"], 0, "nf")
    _stubs(p, [(2.0, 40, .33, .8), (2.75, 215, .33, 1.0), (3.9, 330, .29, .55), (4.5, 130, .27, .75), (5.1, 20, .22, .5), (1.4, 160, .36, .4)], "wood")
    for y, a, r, name in [(3.25, -90, .155, "owl"), (4.55, -40, .075, "small"), (2.3, -140, .065, "low"), (4.95, 170, .07, "back")]:
        o, side = ring(a, 1), ring(a + 90, 1)
        thick = .33 - (y - 3.0) * .04
        c = bend(y) + o * (thick + .012)
        k = 12
        q = np.arange(k) / k * 2 * np.pi
        curve_in = lambda s: -o * (s ** 2) * .5 / thick
        edge = np.array([c + side * math.cos(t) * r + (0, math.sin(t) * r * 1.18, 0) + curve_in(math.cos(t) * r) for t in q], F)
        out = np.array([c - o * .02 + side * math.cos(t) * r * 1.42 + (0, math.sin(t) * r * 1.6, 0) + curve_in(math.cos(t) * r * 1.42) for t in q], F)
        lip = edge + o * .03
        p.bit(np.vstack([edge + o * .012, c + o * .012]), o, [(k, i, (i + 1) % k) for i in range(k)], "dark", 0, "nf")
        ringed = [(i, (i + 1) % k, k + i) for i in range(k)] + [((i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)]
        p.bit(np.vstack([lip, out]), unit(np.vstack([lip - c, out - c]) * 1.5 + o), ringed, ["pale"] * k + ["wood"] * k, 0, "n")
        if name == "owl":
            p.marks["owl"] = [float(v) for v in c]
        if name == "small":
            p.marks["peck"] = [float(v) for v in c]
            p.marks["peck_out"] = [float(v) for v in o]
    for y, a, w in [(1.0, 250, .22), (1.30, 262, .17), (1.55, 246, .12), (3.0, 100, .14)]:
        _shelf(p, y, a, .37 - .02 * y, w, "fungus", "under")
    for k in range(9):
        o = ring(k * 40 + 10, .50 + .10 * p.rng.random())
        p.fern((o[0], -.05, o[2]), k * 40 + 10, .42, .11, "leaf", "leaf", 1.1, 5)
    return p


def woods_fallen():
    """A giant that fell over the stream long ago. One walks up over its roots, along its broad mossy back and down at the
    other end. It lies along z; its back is .80 high in the middle."""
    p = Plant("woods_fallen", {"bark": ("8a7058", "5d483b"), "moss": ("86b553", "578f4d"), "wood": LOG["wood"], "ring": LOG["ring"], "earth": ("8a6b4e", "5c4637"), "leaf": ("8fc764", "5fa05a"), "root": ("ad9071", "77604d")},
              cell=0.07, tris=420, seed=83, codes={"bark": MOSSY_BARK, "root": BARK, "moss": PLAIN}, shade_tris=90)
    # flat on top, for feet
    def shape(a, m):
        up = np.sin(a)  # (first=x, so a = 90 degrees is up)
        return (1 + .06 * np.sin(3 * a + m * .9) + .04 * np.sin(5 * a - m * 1.3)) * np.where(up > 0, 1 - .16 * up ** 4, 1)
    line = [(0.10, .10, 5.3), (.06, .24, 3.6), (0, .33, 1.2), (-.05, .33, -1.2), (-.02, .22, -3.4), (.05, .06, -5.2)]
    p.tube(line, [.60, .57, .54, .52, .49, .44], "bark", 14, 3, shape=shape, end="wood", first=(1, 0, 0), layers="nfs")
    # A carpet of moss on its back, with a ragged hem.
    run = curve(np.array([(x, y, z, r) for (x, y, z), r in zip(line, [.60, .57, .54, .52, .49, .44])], F), 5)
    points, normals, paints = [], [], []
    wide = 5
    for i, (x, y, z, r) in enumerate(run):
        for j in range(wide):
            s = (j / (wide - 1) - .5) * 2
            q = s * (.95 + .32 * math.sin(i * 1.9 + (s > 0) * 2)) if abs(s) == 1 else s * .8
            points.append((x + math.sin(q) * r * 1.03, y + math.cos(q) * r * (1 - .13 * max(math.cos(q), 0) ** 4) + (.035 if abs(s) < 1 else -.02), z))
            normals.append((math.sin(q), math.cos(q) + .3, 0))
            paints.append("moss" if abs(s) < 1 else "leaf")
    corners = [(i * wide + j, i * wide + j + 1, (i + 1) * wide + j) for i in range(len(run) - 1) for j in range(wide - 1)] + \
              [(i * wide + j + 1, (i + 1) * wide + j + 1, (i + 1) * wide + j) for i in range(len(run) - 1) for j in range(wide - 1)]
    p.bit(points, normals, corners, paints, 0, "nf")
    # The earth its roots took along, now a ramp; and another where its top has sunk into the bank.
    p.stone((.05, .02, 5.7), (1.15, .60, 1.05), "earth", 19, .35, .15, melt=.1)
    p.stone((.0, -.12, -5.5), (.85, .50, .95), "earth", 17, .35, .15, melt=.1)
    for k in range(9):
        q = math.radians(-20 + k * 27)
        o = np.array([math.cos(q), math.sin(q), 0], F)
        long = 1.0 + .45 * p.rng.random()
        if .55 < o[1]:
            long *= .45
        c = np.array([.05, .15, 5.35], F)
        w = p.rng.normal(0, .14, 3)
        p.tube([c + o * .3, c + o * long * .6 + (w[0], .06, .12), c + o * long + (w[1], .12, .34 + w[2])], [.15, .095, .02], "root", 5, 3, layers="nf" if k % 2 else "n")
    for (x, y, z), a, long in [((.42, .40, 2.0), 20, .9), ((-.45, .42, .2), 165, .7), ((.40, .30, -2.6), -15, 1.0), ((-.38, .3, -3.6), 190, .6)]:
        o = ring(a, 1)
        s = np.array([x, y, z], F)
        p.tube([s - o * .2, s + o * long * .5 + (0, .22, 0), s + o * long + (0, .34, .1)], [.10, .07, .03], "bark", 6, 2, end="wood", layers="nf")
    for x, z, a in [(-.62, 4.7, 180), (.72, 4.3, 0), (.60, .9, 0), (-.60, -1.4, 180), (.5, -4.4, 10), (-.55, -4.7, 170), (-.6, 2.6, 185)]:
        for j in range(4):
            p.fern((x * .85, .22 if abs(z) < 4 else .05, z), a + (j - 1.5) * 42, .55, .13, "leaf", "leaf", 1.0, 6)
    return p


def woods_den():
    """The den of the bear cub: a cave under a boulder as big as a shed, with the roots of an old tree over its door."""
    p = Plant("woods_den", dict(STONE, dark=("4a3b36", "2f2526"), leaf=("8fc764", "5fa05a"), root=("9a7a5c", "674f40")), cell=0.075, tris=1100, seed=85,
              codes=dict(MOSSY_STONE, root=BARK), shade_tris=160)
    p.stone((-.15, 1.05, .95), (2.05, 1.42, 1.65), "stone", 19, .14, .12, melt=.15)
    p.stone((-1.55, .55, -.35), (.80, .85, .95), "stone", 15, .16, .12, melt=.10)
    p.stone((1.35, .62, -.25), (.85, .95, .95), "stone", 15, .16, .12, melt=.10)
    p.stone((-.05, 1.62, -.62), (1.55, .52, .80), "stone", 15, .20, .10, turn=(8, 0, -5), melt=.12)
    p.ball((-.12, .36, -.55), (.66, .82, 1.60), "dark", melt=.06, how="cut")
    p.stone((2.05, .10, -1.15), (.34, .28, .34), "stone", 12, .2, .1)
    p.stone((-2.05, .08, -1.25), (.26, .22, .28), "stone", 12, .2, .1)
    # the dark inside: a wall of shadow half a metre behind the door
    edge = [(-.12 + math.cos(q) * .80, .30 + math.sin(q) * .98, -.62 + .10 * math.sin(q)) for q in np.linspace(-.5, math.pi + .5, 14)]
    p.bit(edge + [(-.12, .35, -.50)], (0, 0, -1), [(14, i, i + 1) for i in range(13)] + [(14, 13, 0)], "dark", 0, "nf")
    # the floor of the cave
    p.bit([(-.12 + math.cos(q) * .66, .025, -.55 - math.sin(q) * .62) for q in np.linspace(0, math.pi, 9)] + [(-.12, .025, -.5)], (0, 1, 0), [(9, i, i + 1) for i in range(8)], "dark", 0, "nf")
    for path, r in [([(-1.5, 2.2, .1), (-.95, 2.12, -.95), (-.92, 1.45, -1.42), (-1.02, .7, -1.38), (-1.30, .0, -1.55)], .12),
                    ([(-1.2, 2.3, .2), (-.2, 2.22, -1.0), (.35, 1.62, -1.42), (.78, 1.05, -1.28), (.95, .0, -1.55)], .10),
                    ([(-.9, 2.25, -.5), (-.35, 1.95, -1.36), (-.28, 1.45, -1.46), (-.20, 1.22, -1.44)], .05)]:
        p.tube(path, [r * 1.15, r, r * .85, r * .6] + ([.02] if len(path) > 4 else []), "root", 6, 3, layers="nf")
    for k in range(6):
        p.fern((-.7 + .28 * k, 2.32 - .03 * k, -.35 + .1 * (k % 2)), 230 + 16 * k, .62, .14, "leaf", "leaf", .9, 7)
    for x, z, a in [(-1.95, -1.0, 200), (1.75, -1.15, 320), (-2.1, .6, 180), (1.95, .5, 0)]:
        for j in range(5):
            p.fern((x, -.02, z), a + (j - 2) * 36, .62, .14, "leaf", "leaf", 1.15, 6)
    return p


def woods_statue():
    """A stone cat who has sat here longer than anybody remembers, a bowl before its paws. Moss lies on its head like a cap."""
    p = Plant("woods_statue", dict(STONE, line=("5d564f", "463f3b"), leaf=("8fc764", "5fa05a")), cell=0.032, tris=2100, seed=87, codes=MOSSY_STONE, shade_tris=160)
    s = "stone"
    p.slab((0, .10, .05), (1.25, .26, 1.35), s, soft=.07, turn=(2, 7, -3), melt=.01)
    p.ball((0, .62, .18), (.36, .44, .40), s, melt=.08)          # its round behind
    p.ball((0, .92, .02), (.27, .40, .27), s, melt=.12)          # chest
    p.ball((0, 1.42, -.06), (.36, .30, .32), s, melt=.07)        # head
    p.ball((0, 1.33, -.32), (.155, .095, .09), s, melt=.06)      # muzzle
    for k in (-1, 1):
        p.roll((k * .125, .88, -.13), (k * .13, .30, -.30), .105, .095, s, melt=.05)
        p.ball((k * .13, .28, -.38), (.115, .075, .15), s, melt=.04)
        p.ball((k * .32, .42, .10), (.17, .22, .27), s, melt=.07)
        p.ball((k * .30, .28, -.12), (.10, .07, .17), s, melt=.05)
    p.rope([(-.05, .30, .58), (-.42, .30, .52), (-.55, .30, .18), (-.47, .29, -.12)], [.085, .09, .085, .06], s, melt=.03)
    for k, tall in ((-1, .30), (1, .17)):                          # one ear has lost its tip
        p.ball((k * .235, 1.62 + tall * .34, -.03), (.115, tall * .85, .07), s, melt=.05, turn=(0, 0, -k * 14))
    p.slab((.36, 1.95, -.03), (.5, .24, .5), None, turn=(0, 0, 24), soft=.02, how="cut")
    # closed eyes, a nose, a mouth, a crack over its chest
    for k in (-1, 1):
        arc = []
        for t in (-1, -.35, .35, 1):
            at, out = p.on((k * .155 + t * .072, 1.435 - .030 * (1 - t * t), -1.2), (0, 0, 1))
            arc.append(at + out * .004)
        p.tube(arc, [.007, .015, .015, .007], "line", 4, 2)
        arc = []
        for t in (0, .5, 1):
            at, out = p.on((k * t * .085, 1.295 - .035 * math.sin(t * math.pi * .8), -1.2), (0, 0, 1))
            arc.append(at + out * .003)
        p.tube(arc, [.010, .011, .005], "line", 4, 2)
    at, out = p.on((0, 1.362, -1.2), (0, 0, 1))
    p.blob(at, (.038, .024, .02), "line", 6, 3)
    crack = []
    for x, y in [(.10, 1.12), (.04, 1.02), (.09, .94), (.02, .84), (.05, .76)]:
        at, out = p.on((x, y, -1.2), (0, 0, 1))
        crack.append(at + out * .002)
    p.tube(crack, [.004, .010, .009, .008, .003], "line", 4, 1)
    # the bowl
    p.drum((0, .24, -.66), (0, .37, -.66), .16, .225, s, melt=.01, soft=.02)
    p.ball((0, .41, -.66), (.185, .12, .185), "line", how="cut", melt=.01)
    p.marks["bowl"] = [0, .33, -.66]
    # moss hangs from its head and shoulders, a fern at its side
    for x, y, z, a in [(.52, .0, .45, 20), (-.62, .0, -.35, 200), (.60, .0, -.40, -20)]:
        for j in range(5):
            p.fern((x, y, z), a + (j - 2) * 38, .55, .13, "leaf", "leaf", 1.1, 6)
    for k in range(7):
        p.leaf((-.10 + .05 * k, 1.70 + .015 * (k % 2), -.02 + .03 * (k % 3)), ring(k * 51, 1, .6), (0, 1, 0), .13, 1.1, "leaf", OVAL, .02)
    return p


def woods_anthill():
    """A town of needles against a stump, as high as she is."""
    p = Plant("woods_anthill", {"needle": ("b98450", "845637"), "light": ("d5a56b", "a0744a"), "dark": ("7a5038", "553629"), "bark": LOG["bark"], "wood": LOG["wood"], "leaf": ("8fc764", "5fa05a")}, seed=89, codes={"bark": MOSSY_BARK})
    def lumpy(a, m):
        return 1 + .05 * np.sin(3 * a + m * 3) + .045 * np.sin(7 * a - m * 4) + .02 * np.sin(13 * a + m * 9)
    p.tube([(0, -.15, 0), (0, .06, 0), (.02, .34, .01), (.03, .66, .02), (.03, .86, .02)], [1.02, .92, .68, .36, .15], ["dark", "needle", "needle", "light", "light"], 18, 3, shape=lumpy, end="tip", layers="nfs")
    rng = p.rng
    for k in range(120):
        a, t = rng.random() * 360, rng.random() ** .7
        r = np.interp(t, [0, .35, .75, 1], [.97, .70, .36, .14])
        y = np.interp(t, [0, .35, .75, 1], [.03, .36, .68, .88])
        o, side = ring(a, 1), ring(a + 90, 1)
        at = o * r + (0, y + .012, 0)
        way = unit(side * rng.normal(0, 1) + (o * -.6 + (0, .55, 0)) * rng.normal(0, 1)) * (.055 + .06 * rng.random())
        p.blade([at - way, at + way], [.016, .008], ("light", "dark", "needle", "light")[k % 4], o * .5 + (0, 1, 0), 0, o + (0, .8, 0))
    for y, a, r in [(.30, 262, .74), (.52, 290, .54), (.42, 235, .62)]:  # their doors
        o = ring(a, r)
        p.blob(o + (0, y, 0), (.05, .035, .05), "dark", 6, 3)
    p.tube([(.55, -.1, .55), (.60, .30, .62), (.58, .52, .60)], [.36, .27, .28], "bark", 9, 2, shape=roots(5, .4, .3), end="wood", layers="nfs")
    for k in range(6):
        p.fern((.85, -.02, .75), k * 45 - 60, .5, .12, "leaf", "leaf", 1.1, 6)
    return p


def _clumps_on(p, clumps, long=.40, each=46, hang=.9):
    """Birch leaves on clumps, with hanging twigs (as in trees.py)."""
    p.crown(clumps, each=each, long=long, outline=BIRCH_TWIG, droop=1.1, lift=.45, fins=.6, sway=(.03, .10), dabs=.6, bare=.5, sides=6, rows=4, far=.4, size=.78, bumps=.22, flat=.6)
    heart = np.mean([c[:3] for c in clumps], axis=0)
    for i, c in enumerate(clumps):
        aside = math.degrees(math.atan2(c[2] - heart[2], c[0] - heart[0]))
        for k in range(4):
            a = math.radians(aside + (k / 3 - .5) * 220)
            _curtain(p, c, a, hang * (.50 + .75 * p.rng.random()), .15, .21, ("leaf", "light", "leaf", "deep")[int(p.rng.integers(4))], heart, .72, .14)


def _hollow(p, rows, thick, half, bark, inner, rim, lumpy, cols=22, jag=.0, seed=1):
    """A hollow trunk with a door toward -Z. `rows`: heights; `thick(y)`: its radius; `half(y)`: half of the door's width there,
    as an angle; `lumpy(a, y)`: how uneven it is. Its wall is .13 thick."""
    rng = np.random.default_rng(seed)
    edge = rng.random(cols + 1) * jag
    edge[-1] = edge[0]
    def sheet(less):
        points, normals, grain = [], [], []
        for r, y in enumerate(rows):
            h = half(y)
            for j in range(cols + 1):
                a = -math.pi / 2 + h + (2 * math.pi - 2 * h) * j / cols
                o = np.array([math.cos(a), 0, math.sin(a)], F)
                up = edge[j] if r == len(rows) - 1 else 0
                points.append(o * (thick(y) * lumpy(a, y) - less) + (0, y + up, 0))
                normals.append(o)
                grain.append((y, a / (2 * math.pi)))
        return np.array(points, F), np.array(normals, F), np.array(grain, F)
    n = cols + 1
    quads = [(r * n + j, (r + 1) * n + j, r * n + j + 1) for r in range(len(rows) - 1) for j in range(cols)] + [(r * n + j + 1, (r + 1) * n + j, (r + 1) * n + j + 1) for r in range(len(rows) - 1) for j in range(cols)]
    out, face, grain = sheet(0)
    ins, _, _ = sheet(.13)
    p.bit(out, face, quads, bark, 0, "nfs", grain)
    p.bit(ins, -face, [(a, c, b) for a, b, c in quads], inner, 0, "nf")
    # the edge of the door and the broken top
    top = (len(rows) - 1) * n
    strip = [(top + j, top + j + 1) for j in range(cols)]
    p.bit(np.vstack([out[top:], ins[top:]]), (0, 1, 0), [c for j in range(cols) for c in ((j, n + j, j + 1), (j + 1, n + j, n + j + 1))], rim, 0, "nf")
    for j, way in ((0, 1), (cols, -1)):
        a = [r * n + j for r in range(len(rows)) if half(rows[r]) > 0] + [next(r for r in range(len(rows)) if half(rows[r]) <= 0) * n + j]
        k = len(a)
        lip = out[a] * 1.0
        normal = np.array([-way, 0, -.35], F)
        c = [t for i in range(k - 1) for t in ((i, i + 1, k + i), (i + 1, k + i + 1, k + i))]
        p.bit(np.vstack([lip, ins[a]]), normal, c if way < 0 else [(x, z, y) for x, y, z in c], rim, 0, "nf")


def woods_library():
    """An old birch, hollow and still green, with a door in it: the smallest library in the world."""
    p = Plant("woods_library", dict({k: BIRCH_PAINT[k] for k in ("bark", "twig", "leaf", "light", "deep")}, inner=("c79a6b", "8f6649"), rim=("e2bd88", "ae8558")), seed=91, codes={"bark": BIRCH})
    def lumpy(a, y):
        d = 1 + .03 * math.sin(3 * a + y) + .02 * math.sin(7 * a - y * 2)
        for q in (.4, 1.3, 2.5, 3.6):
            e = math.atan2(math.sin(a - q), math.cos(a - q))
            d += .42 * math.exp(-(e / .26) ** 2) * math.exp(-max(y, 0) / .28)
        return d
    half = lambda y: 0 if y >= 1.52 else (.50 if y <= .95 else .50 * math.sqrt(max(1 - ((y - .95) / .57) ** 2, 0)))
    _hollow(p, [-.25, .0, .2, .5, .95, 1.12, 1.28, 1.40, 1.48, 1.52, 1.9, 2.5, 3.05], lambda y: 1.02 - .07 * max(y, 0), half, "bark", "inner", "rim", lumpy, 24, .35, 5)
    floor = [(math.cos(q) * .92, .03, math.sin(q) * .92) for q in np.linspace(0, 2 * np.pi, 17)[:-1]]
    p.bit(floor + [(0, .04, 0)], (0, 1, 0), [(16, (i + 1) % 16, i) for i in range(16)], "inner", 0, "nf")
    clumps = [(1.35, 4.05, .10, .82, .60, .76), (-1.25, 3.95, .30, .80, .58, .74), (.15, 4.45, .85, .84, .62, .78), (.05, 4.75, -.45, .92, .66, .84), (.65, 5.45, .2, .66, .54, .62), (-.55, 5.35, .05, .68, .56, .64)]
    for (x, y, z, *_), a in zip(clumps[:4], (8, 170, 85, 250)):
        o = ring(a, .72)
        p.tube([o + (0, 2.4, 0), o * 1.05 + (0, 3.0, 0), np.array([x, y, z]) * (.72, .86, .72), (x, y, z)], [.17, .14, .09, .03], "bark", 7, 2, layers="nf")
    p.tube([(.1, 3.7, 0), (.3, 4.6, .1), (.6, 5.5, .2)], [.07, .05, .02], "bark", 5, 2)
    p.tube([(-.1, 3.7, 0), (-.3, 4.6, .1), (-.5, 5.4, .1)], [.07, .05, .02], "bark", 5, 2)
    _clumps_on(p, clumps, each=52)
    return p


def woods_beetree():
    """An old linden with a hole full of honey. The hole looks toward -Z."""
    p = Plant("woods_beetree", {"bark": ("9c866f", "6b5648"), "dark": ("5a3a26", "3b2519"), "leaf": ("7fbf5e", "4f955a"), "light": ("b4d873", "7fb35f"), "deep": ("5fa35a", "3d7c52"), "comb": ("f6c04a", "cf8a2c"), "honey": ("ffd76a", "e9a63a")},
              seed=93, codes={"bark": BARK})
    bend = lambda y: np.array([.12 * math.sin(y * .8), y, .10 * math.sin(y * .6 + 1) - .08], F)
    line = p.tube([(0, -.3, 0), bend(.4), bend(1.4), bend(2.5), bend(3.6), bend(5.2)], [.78, .56, .47, .42, .30, .10], "bark", 14, 3, shape=roots(6, .7, .35), end="tip", layers="nfs")
    clumps = [(1.35, 3.9, .15, .95, .66, .88), (-1.3, 3.75, .25, .98, .68, .90), (.2, 3.95, 1.2, .92, .64, .86), (.1, 4.5, -.85, .98, .70, .90), (.55, 5.2, .3, .90, .70, .84), (-.5, 5.35, -.05, .86, .66, .80), (.0, 6.0, .1, .62, .54, .60)]
    p.branches(line, clumps, .10, low=.8)
    p.crown(clumps, each=44, long=.46, outline=OVAL, droop=.7, lift=.5, fins=.6, dabs=.6, sides=7, rows=5, far=.5, size=.82, bumps=.2)
    c = bend(1.42) + (0, 0, -.475)
    k = 16
    q = np.arange(k) / k * 2 * np.pi
    at = lambda s, z: np.array([c + (math.cos(t) * .235 * s, math.sin(t) * .37 * s, z + (math.cos(t) * .235 * s) ** 2 * 1.05) for t in q], F)
    inner, lip = at(1, -.045), at(1.32, .015)
    p.bit(np.vstack([inner, [c + (0, 0, -.03)]]), (0, 0, -1), [(k, (i + 1) % k, i) for i in range(k)], "dark", 0, "nf")
    p.bit(np.vstack([at(1, -.075), lip]), unit(np.vstack([inner - c, lip - c]) * 1.6 + (0, 0, -1.0)), [t for i in range(k) for t in ((i, k + i, (i + 1) % k), ((i + 1) % k, k + i, k + (i + 1) % k))], "bark", 0, "nf")
    # three combs side by side, and honey that runs over the edge
    for x, long, thick in ((-.115, .40, .045), (.005, .54, .05), (.12, .36, .045)):
        p.blob(c + (x, .30 - long * .5, -.075), (thick, long * .5, .05), "comb", 7, 6, bumps=.12)
    for x, y, long, r in ((-.05, -.30, .26, .030), (.06, -.31, .38, .036), (.13, -.27, .15, .024)):
        a = c + (x, y, -.085)
        p.tube([a + (0, .10, .02), a, a + (0, -long * .7, -.012), a + (0, -long, -.012)], [r * 1.2, r * 1.1, r * .8, r * 1.15], "honey", 6, 3)
        p.blob(a + (0, -long - .01, -.012), r * 1.25, "honey", 7, 5)
    p.marks["hole"] = [float(v) for v in c + (0, 0, -.12)]
    p.marks["drip"] = [float(v) for v in c + (.06, -.72, -.10)]
    for y, a, w in [(.9, 30, .2), (1.15, 42, .15)]:
        _shelf(p, y, a, .50, w, "light", "honey")
    for j in range(7):
        o = ring(j * 52 + 20, .72)
        p.fern((o[0], -.03, o[2]), j * 52 + 20, .48, .12, "deep", "leaf", 1.1, 6)
    return p


def woods_boat():
    """A boat of birch bark with a leaf for a sail, as long as a forearm. It swims with y = 0 at the water."""
    p = Plant("woods_boat", {"bark": ("f3eadb", "c2b3a2"), "inner": ("d9a56c", "a37345"), "line": ("5b4a40", "43352f"), "twig": ("8a6243", "5f4230"), "sail": ("8fc764", "5fa05a")}, seed=95, codes={"bark": BIRCH})
    rows, k, m = [], 9, 6
    for i in range(k):
        t = i / (k - 1) * 2 - 1
        w = .135 * (1 - abs(t) ** 2.6) + .004
        deep = -.055 * (1 - abs(t) ** 4) - .005
        rise = .095 + .055 * abs(t) ** 2.4
        rows.append([(math.sin(q) * w, deep + (rise - deep) * (1 - math.cos(q)) ** 1.0, t * .33) for q in np.linspace(-math.pi / 2, math.pi / 2, m)])
    pts = np.array(rows, F).reshape(-1, 3)
    quads = [c for i in range(k - 1) for j in range(m - 1) for c in ((i * m + j, i * m + j + 1, (i + 1) * m + j), (i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j))]
    n = unit(pts * (1, 1, .25) - (0, .10, 0))
    grain = np.array([(z * 1.0, x * 2) for x, y, z in pts], F)
    p.bit(pts, n, quads, "bark", 0, "nf", grain)
    p.bit(pts * (.93, 1, .96) + (0, .008, 0), -n, [(a, c, b) for a, b, c in quads], "inner", 0, "nf")
    for s in (0, m - 1):
        p.tube([rows[i][s] for i in range(k)], [.007, .010, .011, .011, .011, .011, .011, .010, .007], "twig", 5, 1, layers="nf")
    p.tube([(-.13, .10, .02), (.13, .10, .02)], [.012, .012], "twig", 5, 1)
    p.tube([(0, -.02, -.02), (.005, .25, -.02), (.0, .47, -.03)], [.011, .009, .006], "twig", 5, 2, layers="nf")
    p.leaf((0, .12, -.03), (0, 1, .04), (0, 0, 1), .33, 1.25, "sail", OVAL, .0, -.18, .10, layers="nf")
    p.leaf((0, .12, -.028), (0, 1, .04), (0, 0, -1), .33, 1.25, "sail", OVAL, .0, .18, -.10)
    return p


def woods_singer():
    """A stone that sings in its sleep: a round face with closed eyes and a small round mouth, a cap of moss."""
    p = Plant("woods_singer", {"stone": ("a9a6c9", "77749f"), "pale": ("c6c3df", "918db8"), "line": ("4d4a72", "38355a"), "moss": ("7ec8a9", "4f9384"), "leaf": ("8fb0e0", "5f7cb4"), "star": ("fff2a8", "fff2a8")}, cell=0.035, tris=900, seed=97,
              codes={"stone": MOSSY_STONE["stone"]} if "stone" in MOSSY_STONE else {}, shade_tris=90)
    p.stone((0, .52, .02), (.46, .72, .38), "stone", 17, .14, .10, melt=.06)
    p.ball((0, .60, -.12), (.35, .44, .27), "stone", melt=.10)
    p.ball((0, .47, -.375), (.070, .055, .055), "stone", melt=.04)      # nose
    for k in (-1, 1):
        p.ball((k * .20, .42, -.30), (.09, .065, .07), "stone", melt=.05)  # cheeks
        arc = []
        for t in (-1, -.4, .4, 1):
            at, out = p.on((k * .150 + t * .068, .645 - .034 * (1 - t * t), -1.0), (0, 0, 1))
            arc.append(at + out * .004)
        p.tube(arc, [.007, .015, .015, .007], "line", 4, 2)
        brow = []
        for t in (-1, 0, 1):
            at, out = p.on((k * .155 + t * .075, .775 + .02 * (1 - t * t) + k * t * .012, -1.0), (0, 0, 1))
            brow.append(at + out * .002)
        p.tube(brow, [.008, .02, .008], "pale", 4, 2)
    at, out = p.on((0, .335, -1.0), (0, 0, 1))
    k = 12
    p.bit([at + (math.cos(q) * .042, math.sin(q) * .050, 0) + out * .006 for q in np.linspace(0, 2 * np.pi, k + 1)[:-1]] + [at + out * .007], out, [(k, (i + 1) % k, i) for i in range(k)], "line", 0, "nf")
    p.marks["mouth"] = [float(v) for v in at]
    spiral = []
    for i in range(12):
        q, r = i * .62, .012 + i * .0075
        at, out = p.on((math.cos(q) * r, .93 + math.sin(q) * r, -1.0), (0, 0, 1))
        spiral.append(at + out * .003)
    p.tube(spiral, [.007] * 11 + [.003], "star", 4, 1)
    p.blob((.02, 1.17, .02), (.27, .09, .24), "moss", 9, 5, bumps=.25, flat=.6, layers="nf")
    for j in range(5):
        p.leaf((.05 * (j - 2), 1.21, -.03 + .02 * (j % 2)), ring(j * 70 - 90, 1, .8), (0, 1, 0), .15, 1.0, "moss", OVAL, .02)
    for x, z, a in [(-.42, -.12, 190), (.42, .10, 10)]:
        for j in range(4):
            p.fern((x, -.02, z), a + (j - 1.5) * 40, .40, .10, "leaf", "leaf", 1.1, 5)
    return p


def woods_wish():
    """The wishing tree: silver, with long low boughs one can reach, and blossoms like small clouds. Marks "ribbon": where ribbons hang."""
    p = Plant("woods_wish", {"bark": ("cfc6dc", "9088ac"), "bloom": ("ffe3ef", "dba8c8"), "light": ("fff6fb", "e8c4dc"), "deep": ("f3bdd8", "b987b6"), "glow": ("fff0b0", "fff0b0")}, seed=99, codes={"bark": BARK, "glow": GLOW})
    trunk = p.tube([(0, -.25, 0), (.03, .3, 0), (.14, .95, .06), (-.06, 1.7, -.04), (.08, 2.5, .02), (0, 3.3, 0)], [.50, .33, .26, .24, .18, .06], "bark", 11, 4, shape=roots(6, .8, .28), layers="nfs")
    places, clumps = [], []
    for i in range(7):
        a = i * 360 / 7 + 12
        o, side = ring(a, 1), ring(a + 90, 1)
        long = 1.75 + .35 * ((i * .618) % 1)
        y = 1.55 + .16 * (i % 3)
        path = curve(np.array([o * .12 + (0, y - .15, 0), o * long * .42 + (0, y + .38, 0) + side * .10, o * long * .75 + (0, y + .22, 0) - side * .05, o * long + (0, y - .02, 0)], F), 5)
        p.tube(path, list(np.linspace(.105, .020, len(path))), "bark", 6, 1, layers="nf")
        for t in (.42, .55, .68, .80, .92):
            q = path[int(t * (len(path) - 1))]
            places += [float(q[0]), float(q[1]) - .03, float(q[2])]
        clumps.append((o[0] * long * .80, y + .55, o[2] * long * .80, .48, .30, .46))
    clumps += [(.55, 2.95, .2, .74, .50, .70), (-.55, 2.9, -.1, .74, .50, .70), (.05, 2.95, -.6, .70, .48, .66), (.0, 3.0, .65, .70, .48, .66), (.05, 3.6, .0, .72, .52, .70)]
    p.paints["leaf"] = ("fbd3e4", "cf9ac4")
    p.crown(clumps, each=34, long=.26, outline=OVAL, droop=.45, lift=.5, fins=.5, dabs=.7, sides=7, rows=5, far=.5, size=.84, bumps=.24)
    p.marks["ribbon"] = places
    return p


def woods_bough():
    """An old trunk that has bent over into a bridge to nowhere: it rises from the ground, runs level toward -Z with a flat mossy back,
    3.6 m high, and curls up at its end. One comes there from the biggest of the bouncing mushrooms."""
    p = Plant("woods_bough", dict(MAGIC, moss=("7ec8a9", "4f9384")), seed=109, codes={"bark": BARK, "bloom": GLOW, "lamp": GLOW, "moss": PLAIN})
    def flat(a, m):
        up = np.sin(a)
        k = min(max((m - 4.2) / .8, 0), 1)
        r = 1 + .07 * np.sin(3 * a + m * 1.1) + .05 * np.sin(5 * a - m)
        foot = 1 + .55 * math.exp(-m / .45) * (.6 + .6 * np.cos(4 * a))
        return r * foot * np.where(up > 0, 1 - k * .24 * up ** 4, 1)
    line = [(0, -.35, .0), (.05, .7, .05), (-.05, 1.9, .12), (0, 2.9, -.25), (.02, 3.22, -1.3), (0, 3.24, -3.0), (0, 3.26, -5.0), (.0, 3.5, -6.0)]
    trunk = p.tube(line, [.62, .52, .46, .46, .46, .43, .38, .27], "bark", 14, 3, shape=flat, end="tip", first=(1, 0, 0), layers="nfs")
    _curl(p, (0, 3.42, -5.7), (0, .55, -1), .55, .55, .20, 1.5, side=(1, 0, 0))
    pts, nor, names, wide = [], [], [], 5
    for i in range(13):
        z = -1.0 - i * .36
        for j in range(wide):
            q = (j / (wide - 1) - .5) * 2 * (.80 + .22 * math.sin(i * 1.9 + j))
            r = .47 - .012 * i
            pts.append((math.sin(q) * r * 1.02, 3.235 + math.cos(q) * r * (1 - .24 * max(math.cos(q), 0) ** 4) + .02, z))
            nor.append((math.sin(q) * .8, 1, 0))
            names.append("moss")
    p.bit(pts, nor, [c for i in range(12) for j in range(wide - 1) for c in ((i * wide + j, (i + 1) * wide + j, i * wide + j + 1), (i * wide + j + 1, (i + 1) * wide + j, (i + 1) * wide + j + 1))], names, 0, "nf")
    # (open in the middle: there is the camera when she walks out on it)
    clumps = [(1.55, 4.35, .75, .72, .55, .70), (-1.60, 4.10, .60, .70, .52, .68), (-1.05, 5.05, .30, .52, .42, .50)]
    p.branches(trunk[: len(trunk) // 2], clumps, .10, low=.5, up=.6)
    p.crown(clumps, each=32, long=.50, outline=TREFOIL, dabs=.5, calm=.55, bumps=.16, far=.45)
    for x, z, long in ((.34, -2.0, .55), (-.36, -3.3, .75), (.33, -4.5, .5)):  # lamps that hang from it
        a = np.array([x, 3.05, z], F)
        p.tube([a, a - (0, long * .5, 0), a - (0, long, 0)], [.012, .010, .010], "bark", 4, 1, sway=[0, .02, .05])
        p.blob(a - (0, long + .08, 0), (.085, .11, .085), "lamp", 7, 5, sway=.05)
    p.marks["end"] = [0, 3.6, -5.1]
    return p


def woods_home():
    """A stump where somebody small lives: a round door toward -Z (the leaf of the door is made in woods/doors.gd), a window with light,
    a mushroom for a roof."""
    p = Plant("woods_home", {"bark": ("8d7fae", "5d5284"), "cap": ("e0607a", "a83a62"), "spot": ("fff3dc", "d8bfae"), "under": ("f6e2cc", "bc9c96"), "dark": ("3b3052", "2a2140"), "glow": ("ffdf87", "ffdf87"), "wood": ("c99d6d", "91694c")},
              seed=101, codes={"bark": BARK, "glow": GLOW})
    p.tube([(0, -.2, 0), (0, .15, 0), (.02, .7, 0), (.0, 1.25, .02), (0, 1.5, .02)], [.62, .47, .40, .37, .36], "bark", 14, 3, shape=roots(6, .55, .24, 30), end="open", layers="nfs")
    # its roof
    k = 18
    prof = [(.02, .62), (.30, .56), (.56, .40), (.74, .16), (.78, .02), (.70, -.03), (.30, .02)]
    pts, nor, names = [], [], []
    for i, (r, y) in enumerate(prof):
        for j in range(k):
            q = j / k * 2 * np.pi
            w = 1 + .05 * math.sin(3 * q + 1)
            pts.append((math.cos(q) * r * w, 1.42 + y + .03 * math.sin(2 * q), math.sin(q) * r * w + .02))
            nor.append((math.cos(q) * (r + .1), (.75 - r if i < 5 else -.8), math.sin(q) * (r + .1)))
            names.append("cap" if i < 5 else "under")
    p.bit(pts, nor, [c for i in range(len(prof) - 1) for j in range(k) for c in ((i * k + j, i * k + (j + 1) % k, (i + 1) * k + j), (i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j))], names, 0, "nfs")
    for a, t, r in [(250, .5, .085), (300, .75, .065), (200, .72, .07), (20, .45, .08), (90, .7, .075), (140, .4, .06), (285, .28, .055), (340, .74, .06)]:
        R = np.interp(t, [0, .36, .68, .92], [.02, .32, .58, .75])
        y = np.interp(R, [.02, .30, .56, .74], [.62, .56, .40, .16])
        o = ring(a, R)
        out = unit(o * 1.0 + (0, .75 - R, 0))
        p.blob(o + (0, 1.42 + y + .005, .02), (r, r * .35, r), "spot", 7, 3, turn=(math.degrees(math.asin(out[2])), 0, -math.degrees(math.asin(out[0]))))
    # door hole, its frame, the window
    def disc(at, r, tall, paint, z, layers="nf"):
        q = np.linspace(0, 2 * np.pi, 15)[:-1]
        p.bit([at + (math.cos(t) * r, math.sin(t) * tall, z + (math.cos(t) * r) ** 2 * 1.0) for t in q] + [at + (0, 0, z)], (0, 0, -1), [(14, (i + 1) % 14, i) for i in range(14)], paint, 0, layers)
        return [at + (math.cos(t) * r * 1.06, math.sin(t) * tall * 1.05, z + (math.cos(t) * r) ** 2 - .01) for t in np.linspace(0, 2 * np.pi, 15)]
    front = np.array([0, .42, -.44], F)
    p.tube(disc(front, .215, .30, "dark", -.03), [.032] * 15, "wood", 5, 1, layers="nf")
    window = np.array([.03, 1.02, -.385], F)
    p.tube(disc(window, .095, .10, "glow", -.02), [.020] * 15, "wood", 5, 1)
    p.tube([window + (0, -.1, -.03), window + (0, .1, -.03)], [.009, .009], "wood", 4, 1)
    p.tube([window + (-.095, 0, -.022), window + (.095, 0, -.022)], [.009, .009], "wood", 4, 1)
    p.tube([(.22, 1.7, .22), (.25, 2.02, .24), (.30, 2.2, .25)], [.07, .06, .075], "bark", 6, 2, layers="nf")  # chimney
    p.marks["door"] = [float(v) for v in front]
    return p


def woods_lilypad():
    """A leaf as wide as a table that carries one who stands still."""
    p = Plant("woods_lilypad", {"leaf": ("6fc3a4", "468f8a"), "light": ("a9e3bd", "6fb59c"), "vein": ("d2f3d0", "93c9ac"), "under": ("b98cc0", "80609a")}, seed=103)
    k = 26
    gap = .16
    ang = [gap + (2 * np.pi - 2 * gap) * j / (k - 1) - np.pi / 2 for j in range(k)]
    pts, nor, names = [], [], []
    for r, y, paint in [(.03, .0, "light"), (.50, -.012, "leaf"), (.80, -.005, "leaf"), (.90, .045, "light"), (.93, .115, "vein")]:
        for q in ang:
            w = 1 + .02 * math.sin(5 * q)
            pts.append((math.cos(q) * r * w, y, math.sin(q) * r * w))
            nor.append((-math.cos(q) * (.9 if r > .85 else 0), 1, -math.sin(q) * (.9 if r > .85 else 0)))
            names.append(paint)
    quads = [c for i in range(4) for j in range(k - 1) for c in ((i * k + j, (i + 1) * k + j, i * k + j + 1), (i * k + j + 1, (i + 1) * k + j, (i + 1) * k + j + 1))]
    p.bit(pts, nor, quads, names, 0, "nf")
    low = np.array(pts, F) * (1.01, 1, 1.01) - (0, .012, 0)
    p.bit(low, -np.array(nor, F) + (0, .2, 0), [(a, c, b) for a, b, c in quads], "under", 0, "nf")
    for i in range(9):
        q = gap + .15 + (2 * np.pi - 2 * gap - .3) * i / 8 - np.pi / 2
        o = np.array([math.cos(q), 0, math.sin(q)], F)
        p.blade([o * .04 + (0, .006, 0), o * .45 + (0, .002, 0), o * .82 + (0, .012, 0)], [.030, .020, 0], "vein", (-o[2], 0, o[0]), 0, (0, 1, 0))
    return p


def woods_huhu():
    """The old owl Huhu without its head: round, with folded wings and a waistcoat of spots. It sits with its feet at y = 0."""
    p = Plant("woods_huhu", {"brown": ("a7815f", "755541"), "pale": ("f2dfbd", "c4a987"), "dark": ("7a5842", "553c30"), "spot": ("c99b6b", "96704e"), "foot": ("f0b04c", "bd7b34")}, cell=0.022, tris=1500, seed=105, shade_tris=80)
    p.ball((0, .33, .03), (.235, .315, .215), "brown", melt=.05)
    p.ball((0, .28, -.075), (.175, .235, .15), "pale", melt=.03)
    p.ball((0, .12, .22), (.10, .10, .13), "dark", melt=.05, turn=(-30, 0, 0))
    for k in (-1, 1):
        p.ball((k * .215, .32, .05), (.070, .225, .160), "dark", melt=.02, turn=(-10, 0, k * 8))
        for j in range(3):
            p.roll((k * (.07 + (j - 1) * .038), .03, -.13), (k * (.075 + (j - 1) * .055), .018, -.215), .024, .017, "foot", melt=.01)
    for row in range(4):
        for j in range(4 - row % 2):
            x = (j - (3 - row % 2) / 2) * .078
            at, out = p.on((x, .40 - row * .075, -1.0), (0, 0, 1))
            p.leaf(at + out * .004 + (0, .02, 0), (0, -1, 0), out, .055, 1.0, "spot", OVAL, 0, .0, normal=out)
    return p


def woods_huhu_head():
    """Its head; zero is the neck. Marks "left" and "right": the middles of its eyes, that are made in woods/huhu.gd."""
    p = Plant("woods_huhu_head", {"brown": ("a7815f", "755541"), "pale": ("f2dfbd", "c4a987"), "dark": ("7a5842", "553c30"), "beak": ("f0b04c", "bd7b34"), "gold": ("e9c45f", "b28a3a"), "white": ("fffaf0", "d9cdbd")}, cell=0.02, tris=1300, seed=107, shade_tris=70)
    p.ball((0, .165, .0), (.245, .195, .205), "brown", melt=.03)
    for k in (-1, 1):
        p.ball((k * .098, .155, -.125), (.118, .125, .085), "pale", melt=.025)
        p.roll((k * .15, .30, -.03), (k * .225, .435, -.005), .055, .012, "dark", melt=.035)
        p.roll((k * .03, .235, -.195), (k * .155, .305, -.150), .024, .020, "dark", melt=.015)
    p.roll((0, .155, -.205), (0, .095, -.245), .034, .012, "beak", melt=.01)
    for k, name in ((-1, "left"), (1, "right")):
        c = np.array([k * .098, .160, -.212], F)
        p.marks[name] = [float(v) for v in c]
        p.tube([c + (math.cos(q) * .083, math.sin(q) * .083, -.012) for q in np.linspace(0, 2 * np.pi, 19)], [.0095] * 19, "gold", 6, 1, layers="nf")
        p.tube([c + (k * .083, .01, -.012), (k * .21, .185, -.12), (k * .245, .20, .02)], [.008, .008, .007], "gold", 5, 2)
    p.tube([(-.018, .172, -.224), (0, .184, -.232), (.018, .172, -.224)], [.009] * 3, "gold", 5, 2)
    return p


MODELS = {f.__name__: f for f in (woods_giant, woods_giant_slim, woods_snag, woods_fallen, woods_den, woods_statue, woods_anthill,
                                        woods_library, woods_beetree, woods_boat, woods_singer, woods_wish, woods_bough, woods_home, woods_lilypad, woods_huhu, woods_huhu_head)}
