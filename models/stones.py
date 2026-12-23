"""Stones and dead wood of the nature kit (scripts/nature.gd, and what they are made with: leafy.py)."""
import math

import numpy as np

from leafy import *

STONE = {"stone": ("cdc6b1", "938d80")}
MOSSY_STONE = {"stone": MOSSY}


# ---------------------------------------------------------------- stones

def boulder_bear():
    """From one side a stone, from the other a bear that sleeps with its chin on its paws."""
    p = Plant("boulder_bear", dict(STONE, line=("5d564f", "463f3b")), cell=0.05, tris=620, seed=2, codes=MOSSY_STONE, shade_tris=120)
    p.stone((0, .55, .45), (1.08, .96, 1.20), "stone", 17, .18, .14, melt=.2)
    p.stone((.05, .95, .10), (.80, .56, .80), "stone", 13, .25, .10, melt=.35)
    p.stone((.16, .52, -.98), (.78, .60, .58), "stone", 15, .34, .08, melt=.22)
    p.stone((.18, .33, -1.40), (.50, .31, .36), "stone", 14, .55, .05, melt=.16)
    for s in (-1, 1):
        p.ball((.16 + s * .45, .95, -.79), (.160, .170, .12), "stone", melt=.16)
        p.ball((.16 + s * .46, .98, -.92), (.075, .080, .06), None, melt=.05, how="cut")
        p.stone((.16 + s * .52, .10, -1.28), (.24, .20, .46), "stone", 13, .35, .08, turn=(0, s * 14, 0), melt=.10)
    for s in (-1, 1):
        x = .18 + s * .205
        arc = []
        for k in (-1, 0, 1):
            at, out = p.on((x + k * .085, 1.24 + (.0 if k == 0 else .040), -2.4), (0, -.42, 1))
            arc.append(at + out * .004)
        p.tube(arc, [.014, .024, .014], "line", 4, 2)
    at, out = p.on((.21, .43, -3.0), (0, 0, 1))
    p.blob(at + (0, .02, .045), (.115, .08, .06), "line", 7, 4)
    return p


def boulder_split():
    """Frost broke it in two long ago, and a fern lives in the crack."""
    p = Plant("boulder_split", dict(STONE, fern=("79b862", "4a8a55"), tip=("a6d072", "6fa85f")), cell=0.055, tris=560, seed=5, codes=MOSSY_STONE, shade_tris=110)
    p.stone((-.72, .62, 0), (.82, 1.05, 1.08), "stone", 16, .10, .14, turn=(0, 0, 9), melt=.05)
    p.stone((.78, .45, .10), (.72, .78, .95), "stone", 15, .10, .14, turn=(0, 0, -13), melt=.05)
    p.slab((.02, .75, 0), (.26, 2.2, 3.2), None, melt=.05, turn=(0, 4, -3), soft=.05, how="cut")
    p.stone((.98, .10, -1.0), (.24, .20, .22), "stone", 12, .15, .1)
    for k in range(6):
        p.fern((.02, .02, -.62 + .22 * k), (-1) ** k * 78 + 90 + k * 13, .78 - .08 * (k % 3), .17, "fern", "tip", 1.25)
    return p


def boulder_flat():
    """Flat on top: a place to sit."""
    p = Plant("boulder_flat", STONE, cell=0.05, tris=420, seed=8, codes=MOSSY_STONE, shade_tris=90)
    p.stone((0, .12, 0), (1.25, .62, .92), "stone", 16, .10, .14, melt=.05)
    p.slice((0, .50, 0), (.03, 1, .02), .09)
    p.stone((-1.12, .08, .62), (.34, .26, .28), "stone", 12, .15, .1, melt=.03)
    p.mark("seat", (0, .50, 0))
    return p


def stone():
    p = Plant("stone", STONE, cell=0.035, tris=230, seed=12, codes=MOSSY_STONE, shade_tris=60)
    p.stone((0, .20, 0), (.52, .40, .44), "stone", 14, .10, .16)
    return p


def stone_tall():
    p = Plant("stone_tall", STONE, cell=0.035, tris=230, seed=14, codes=MOSSY_STONE, shade_tris=60)
    p.stone((0, .38, 0), (.36, .62, .30), "stone", 14, .10, .16, turn=(6, 20, 10))
    return p


def stone_pair():
    p = Plant("stone_pair", STONE, cell=0.035, tris=300, seed=16, codes=MOSSY_STONE, shade_tris=70)
    p.stone((-.22, .18, 0), (.46, .36, .40), "stone", 14, .10, .16)
    p.stone((.44, .10, .16), (.30, .24, .28), "stone", 13, .10, .16)
    return p


def pebbles():
    """Small ones that lie together."""
    p = Plant("pebbles", {"stone": ("cdc6b1", "938d80"), "pale": ("ded8c6", "a8a294"), "dark": ("ada99c", "7a7670")}, seed=21)
    for x, z, r, name in [(0, 0, .15, "stone"), (.24, .10, .10, "pale"), (-.19, .16, .11, "dark"), (.10, -.24, .09, "stone"), (-.27, -.14, .075, "pale"), (.36, -.14, .06, "dark"), (.02, .33, .07, "stone")]:
        p.blob((x, r * .32, z), (r * 1.1, r * .68, r * .92), name, 6, 4, bumps=.10, turn=(0, x * 700, 0))
    return p


def step_stone():
    p = Plant("step_stone", STONE, cell=0.03, tris=130, seed=24, codes={}, shade_tris=40)
    p.stone((0, -.02, 0), (.44, .19, .36), "stone", 15, .10, .10)
    p.slice((0, .085, 0), (0, 1, 0), .03)
    return p


def step_stone_long():
    p = Plant("step_stone_long", STONE, cell=0.03, tris=140, seed=29, codes={}, shade_tris=40)
    p.stone((0, -.02, 0), (.56, .19, .34), "stone", 16, .10, .12, turn=(0, 12, 0))
    p.slice((0, .085, 0), (.03, 1, 0), .03)
    return p


def cairn():
    """Somebody has piled flat stones on each other, and everybody who passes adds one."""
    p = Plant("cairn", {"stone": ("cdc6b1", "938d80"), "pale": ("ddd6c2", "a59e8f"), "dark": ("b1ab9b", "7d786e")}, seed=33, codes={"stone": MOSSY})
    y, x, z = -.03, 0, 0
    for k, (r, h) in enumerate([(.45, .150), (.37, .120), (.31, .110), (.235, .090), (.175, .078), (.115, .070)]):
        o = ring(k * 137 + 40, .045 if k else 0)
        x, z = x * .5 + o[0], z * .5 + o[2]
        tilt = (p.rng.normal(0, 5), k * 63, p.rng.normal(0, 5))
        p.blob((x, y + h, z), (r, h * 1.06, r * .86), ("stone", "dark", "pale", "stone", "dark", "pale")[k], 9 if k < 3 else 7, 5, bumps=.09, turn=tilt)
        p.blob((x, y + h, z), (r * .98, h * 1.05, r * .85), ("stone", "dark", "pale", "stone", "dark", "pale")[k], 5, 3, turn=tilt, layers="fs")
        y += h * 1.80
    p.blob((.54, .04, .22), (.12, .08, .10), "pale", 6, 4, bumps=.1)
    p.blob((-.44, .03, .36), (.10, .07, .08), "stone", 6, 4, bumps=.1)
    return p


# ---------------------------------------------------------------- dead wood

LOG = {"bark": ("8a7058", "5d483b"), "wood": ("dcbd8d", "ab875c"), "ring": ("bf9a68", "8e6b47"), "dark": ("4a372d", "33261f")}


def stump():
    """Sawn long ago: year rings on top, moss on its roots, and a new shoot at its side."""
    p = Plant("stump", dict(LOG, leaf=("8fc764", "5fa05a")), seed=41, codes={"bark": OLD_BARK})
    edge = []
    foot = roots(6, 1.15, .22, 0, 1.4)
    line = p.tube([(0, -.16, 0), (0, .08, 0), (.01, .27, 0), (.02, .50, .01)], [.42, .365, .335, .355], "bark", 12, 2, shape=foot, end="open", layers="nf")
    for k in range(3):
        o = ring(30 + 120 * k, 1)
        p.tube([o * .30 + (0, .16, 0), o * .62 + (0, .06, 0), o * 1.02 + ring(120 * k + 90, .18) + (0, -.08, 0)], [.13, .095, .03], "bark", 6, 2, layers="n")
    p.tube([(0, 0, 0), (.02, .48, .01)], [.40, .33], "bark", 6, 1, end="bark", layers="s")
    a = np.arange(12) / 12 * 2 * np.pi
    # The same way round as the last ring of the tube.
    top = np.array([line[-1] + (np.cos(q) * np.array([0, 0, 1]) + np.sin(q) * np.array([1, 0, 0])) * .355 for q in a], F)
    p.rings(top, line[-1] + (.05, .012, -.03), (0, 1, 0), "ring", "wood", 3)
    p.bit(np.vstack([top, line[-1]]), (0, 1, 0), [(12, i, (i + 1) % 12) for i in range(12)], "wood", 0, "f")
    # The splinter that was left when it fell.
    p.bit([(-.30, .50, .10), (-.22, .50, .20), (-.25, .66, .16), (-.34, .52, .16)], (-1, .3, .6), [(0, 1, 2), (1, 3, 2), (3, 0, 2)], "wood")
    p.tube([(.38, .0, -.30), (.46, .30, -.36), (.42, .62, -.34)], [.020, .015, .008], "bark", 4, 1, [0, .01, .03])
    for k in range(7):
        o = ring(k * 140, 1)
        p.leaf((.445, .26 + .055 * k, -.35), o + (0, .45, 0), (0, .7, 0) + ring(k * 140 + 90, .8 if k % 2 else -.8), .23 - .012 * k, 1.1, "leaf", OVAL, .04, .3, normal=o * .5 + (0, .8, 0))
    return p


def log_mossy():
    """A trunk that fell long ago: moss has made its bed on it."""
    p = Plant("log_mossy", dict(LOG, leaf=("8fc764", "5fa05a"), cap=("d9593f", "a53b35")), seed=43, codes={"bark": MOSSY_BARK})
    def bulge(a, m):
        return 1 + .07 * np.sin(3 * a + m * 1.4) + .05 * np.sin(5 * a - m * 2.1)
    line = p.tube([(0, .20, -1.75), (.05, .22, -.6), (-.04, .21, .6), (.03, .17, 1.7)], [.30, .285, .27, .24], "bark", 11, 3, shape=bulge, end="open", layers="nf")
    p.tube([(0, .20, -1.75), (.03, .17, 1.7)], [.29, .23], "bark", 5, 1, end="bark", layers="s")
    a = np.arange(11) / 11 * 2 * np.pi
    for end, r, turn in ((line[0], .30, -1), (line[-1], .24, 1)):
        edge = np.array([end + (np.cos(q) * np.array([1, 0, 0]) + np.sin(q) * np.array([0, 1, 0])) * r * .99 for q in a], F)
        p.rings(edge, end + (.02, .02, .012 * turn), (0, 0, turn), "ring", "wood", 3)
        p.bit(np.vstack([edge, end]), (0, 0, turn), [(11, i, (i + 1) % 11) for i in range(11)], "wood", 0, "f")
    p.tube([(.12, .32, -.75), (.34, .60, -.86), (.46, .82, -.80)], [.075, .055, .035], "bark", 6, 2, end="wood")
    p.tube([(-.14, .34, .55), (-.36, .52, .66)], [.06, .045], "bark", 5, 1, end="wood")
    for z, x, s in [(.05, .22, 1.0), (.20, .27, .75), (-.10, .28, .65)]:
        _toadstool(p, (x, .36 * (1 if x < .24 else .8), z), .10 * s, .085 * s, "cap", "wood", None)
    for k in range(5):
        p.fern((-.28, .0, -.35 + k * .08), 180 + (k - 2) * 38, .50, .12, "leaf", "leaf", 1.1, 6)
    return p


def _toadstool(p, at, high, wide, cap, stalk, dots, lean=(0, 0), sides=8, sway=0.0):
    at = np.asarray(at, F)
    top = at + (lean[0], high, lean[1])
    p.tube([at - (0, .02, 0), top], [wide * .30, wide * .20], stalk, 5, 1, sway, end="open")
    v = [(1.0, 0.0), (.92, .34), (.56, .62), (0, .74)]
    a = np.arange(sides) / sides * 2 * np.pi
    points, normals, corners = [], [], []
    for r, y in v[:-1]:
        points += [top + (math.cos(q) * r * wide, y * wide - wide * .12, math.sin(q) * r * wide) for q in a]
        normals += [(math.cos(q) * r, .25 + y, math.sin(q) * r) for q in a]
    points.append(top + (0, v[-1][1] * wide - wide * .12, 0)), normals.append((0, 1, 0))
    points.append(top + (0, -wide * .02, 0)), normals.append((0, -1, 0))
    for j in range(2):
        for i in range(sides):
            n = (i + 1) % sides
            corners += [(j * sides + i, (j + 1) * sides + i, j * sides + n), (j * sides + n, (j + 1) * sides + i, (j + 1) * sides + n)]
    corners += [(2 * sides + i, 3 * sides, 2 * sides + (i + 1) % sides) for i in range(sides)]
    p.bit(points, np.array(normals), corners, cap, sway)
    p.bit([points[i] for i in range(sides)] + [points[-1]], (0, -.6, 0), [(sides, i, (i + 1) % sides) for i in range(sides)], stalk, sway)
    if dots:
        for k in range(5):
            q = k * 2.4 + .4
            f = .30 + .42 * ((k * .618) % 1)
            o = np.array([math.cos(q) * f, .74 - .62 * f * f - .10, math.sin(q) * f]) * wide
            n = unit((math.cos(q) * f, .9, math.sin(q) * f))
            p.flower(top + o + n * wide * .02, n, 5, 0, wide * .15, dots, 0, .8, KITE, sway, normal=n)


def log_hollow():
    """An old giant that has rotted empty: she can walk through it. The way through goes along z, 1.4 metres high."""
    p = Plant("log_hollow", dict(LOG, leaf=("8fc764", "5fa05a"), light=("b3d873", "7fb25f"), earth=("7d6248", "56433a")), seed=47, codes={"bark": MOSSY_BARK})
    k = 18
    a = np.arange(k + 1) / k * 2 * np.pi
    rng = p.rng
    out = [1 + .05 * math.sin(3 * q + 1) + .04 * math.sin(5 * q) for q in a[:-1]]
    out.append(out[0])
    zs = [-1.9, -1.2, 0, 1.2, 1.85]
    for layer, step in (("n", 1), ("f", 2), ("s", 2)):
        pick = list(range(0, k + 1, step))
        for r0, name, way in ((.98, "bark", 1), (.80, "dark", -1)):
            if layer == "s" and way < 0:
                continue
            points, normals, grain = [], [], []
            for z in zs:
                for i in pick:
                    edge = 0.0
                    if abs(z) > 1.5:  # its ends are broken, not sawn
                        edge = (.17 * math.sin(2 * a[i] + 1.2 + z) + .10 * math.sin(5 * a[i]) + .05 * math.sin(9 * a[i] + 1)) * (1 if z > 0 else -1)
                    r = r0 * out[i] * (1 + .03 * math.sin(z * 2 + i))
                    points.append((math.cos(a[i]) * r, .58 + math.sin(a[i]) * r, z + edge))
                    normals.append((math.cos(a[i]) * way, math.sin(a[i]) * way, 0))
                    grain.append((z, i / k))
            n = len(pick)
            corners = []
            for j in range(len(zs) - 1):
                for i in range(n - 1):
                    q = j * n + i
                    corners += [(q, q + 1, q + n), (q + 1, q + n + 1, q + n)]
            p.bit(points, np.array(normals), corners, name, 0, layer, grain)
            if name == "bark":
                rim = points
            elif layer != "s":  # the broken wood between the bark and the hollow
                for j in (0, len(zs) - 1):
                    face, corners = [], []
                    for i in range(n):
                        face += [rim[j * n + i], points[j * n + i]]
                    for i in range(n - 1):
                        corners += [(2 * i, 2 * i + 2, 2 * i + 1), (2 * i + 1, 2 * i + 2, 2 * i + 3)]
                    p.bit(face, (0, 0, 1 if j else -1), corners, "wood", 0, layer)
    # Earth has gathered on its floor.
    floor, corners = [], []
    for j, z in enumerate([-2.1, -1.0, 0, 1.0, 2.1]):
        low = -.03 if abs(z) > 2 else .05
        floor += [(-.72, low - .03, z), (0, low, z), (.72, low - .03, z)]
        if j:
            for i in (0, 1):
                q = (j - 1) * 3 + i
                corners += [(q, q + 1, q + 3), (q + 1, q + 4, q + 3)]
    p.bit(floor, (0, 1, 0), corners, "earth", 0, "nf")
    p.tube([(.60, 1.25, -.5), (1.0, 1.65, -.62), (1.12, 2.0, -.5)], [.16, .11, .06], "bark", 7, 2, end="wood")
    p.tube([(-.62, 1.20, .7), (-.98, 1.42, .85)], [.13, .10], "bark", 6, 1, end="wood")
    for k0, (x, z, turn) in enumerate([(.95, -1.6, 0), (-.98, 1.4, 180), (-1.0, -.9, 170), (.98, .9, 10)]):
        for j in range(5):
            p.fern((x, .0, z), turn + (j - 2) * 36, .62 - .08 * (j % 2), .14, "leaf", "light", 1.15, 6)
    for j in range(6):
        p.leaf((.1 + .1 * j, 1.52 - .05 * j, -.9 + .3 * j), ring(j * 80, 1, .5), (0, 1, 0), .20, 1.0, "light", OVAL, .03)
    return p


def root_plate():
    """The wind threw a big spruce over, and its roots took the earth with them."""
    p = Plant("root_plate", {"bark": LOG["bark"], "wood": LOG["wood"], "ring": LOG["ring"], "earth": ("8a6b4e", "5c4637"), "leaf": ("8fc764", "5fa05a"), "root": ("ad9071", "77604d"), "stone": ("cdc6b1", "938d80")}, cell=0.055, tris=330, seed=51,
              codes={"bark": MOSSY_BARK, "root": BARK}, shade_tris=80)
    p.stone((0, .74, .12), (1.10, .98, .28), "earth", 19, .2, .26, melt=.05)
    p.ball((.1, .62, .30), (.62, .60, .30), "earth", melt=.2)
    line = p.tube([(0, .62, .20), (.02, .52, 1.0), (-.03, .42, 2.2), (.04, .33, 3.3)], [.40, .30, .27, .22], "bark", 10, 3, end="open", layers="nfs")
    a = np.arange(10) / 10 * 2 * np.pi
    edge = np.array([line[-1] + (np.cos(q) * np.array([1, 0, 0]) + np.sin(q) * np.array([0, 1, 0])) * .218 for q in a], F)
    p.rings(edge, line[-1] + (.01, .01, .01), (0, 0, 1), "ring", "wood", 2)
    p.bit(np.vstack([edge, line[-1]]), (0, 0, 1), [(10, i, (i + 1) % 10) for i in range(10)], "wood", 0, "f")
    # The roots run over the earth from the middle like rays, and end in the air.
    for k in range(11):
        q = k / 11 * 2 * math.pi + .25 + p.rng.normal(0, .08)
        o, side = np.array([math.cos(q), math.sin(q), 0], F), np.array([-math.sin(q), math.cos(q), 0], F)
        far = 1.35 + .40 * p.rng.random()
        far = min(far, .72 / max(-o[1], .1)) if o[1] < 0 else far
        w = p.rng.normal(0, .16, 3)
        thick = .10 + .05 * p.rng.random()
        c = np.array([0, .74, 0], F)
        path = [c + o * .12 + (0, 0, -.16), c + o * far * .38 + side * w[0] + (0, 0, -.22), c + o * far * .72 + side * w[1] * 1.4 + (0, 0, -.14 - .1 * p.rng.random()),
                c + o * far + side * (w[1] + w[2]) * 1.6 + (0, 0, -.16 + .22 * p.rng.random())]
        p.tube(path, [thick * 1.1, thick * .85, thick * .5, .015], "root", 5, 3, layers="nf" if k % 2 else "n")
        if k % 3 != 1:
            b = path[2]
            p.tube([b, b + o * far * .16 + side * .14 + (0, 0, -.10), b + o * far * .22 + side * .30 + (0, 0, -.06)], [thick * .5, thick * .32, .010], "root", 4, 2)
    for x, y, r in [(.52, 1.12, .13), (-.46, .42, .15), (-.58, 1.10, .10), (.30, .30, .10)]:
        p.blob((x, y, -.12), (r, r * .8, r * .8), "stone", 6, 4, bumps=.1)
    for k in range(4):
        p.fern((-.35 + .22 * k, 1.60 - .10 * abs(k - 1.5), .08), 40 + 95 * k, .46, .12, "leaf", "leaf", 1.0, 5)
    return p


def driftwood():
    """The water has made it smooth and the sun has made it pale."""
    p = Plant("driftwood", {"wood": ("ded2bd", "a79a8b"), "dark": ("b8aa97", "857a70")}, seed=55, codes={"wood": BARK})
    p.tube([(-.95, .08, .05), (-.4, .15, -.05), (.25, .13, .06), (.85, .26, -.02), (1.25, .52, .06)], [.07, .13, .15, .10, .03], "wood", 8, 3, shape=lambda a, m: 1 + .12 * np.sin(2 * a + m * 3), layers="nfs")
    p.tube([(.30, .18, .02), (.52, .44, .22), (.60, .74, .24), (.80, .92, .34)], [.085, .06, .042, .012], "wood", 6, 3, layers="nf")
    p.tube([(.56, .58, .23), (.42, .78, .34), (.44, .94, .36)], [.036, .026, .008], "wood", 4, 2)
    p.tube([(-.42, .20, -.03), (-.62, .40, -.26), (-.90, .46, -.38)], [.070, .045, .012], "wood", 6, 3, layers="nf")
    p.tube([(-.92, .08, .05), (-1.16, .20, .12), (-1.36, .16, .24)], [.065, .042, .012], "wood", 5, 3)
    p.tube([(-.92, .08, .05), (-1.14, .02, -.10)], [.06, .015], "wood", 5, 2)
    return p


def firewood():
    """Split and stacked between two poles, ready for the winter."""
    p = Plant("firewood", dict(LOG, birch=WHITE_LOG), seed=57, codes={"bark": BARK, "birch": BIRCH})
    r = .115
    for row in range(5):
        many = 6 - (1 if row % 2 else 0)
        for i in range(many):
            x = (i - (many - 1) / 2) * r * 2.03 + p.rng.normal(0, .008)
            y = r * .9 + row * r * 1.76
            z = p.rng.normal(0, .03)
            q = r * (.94 + .1 * p.rng.random())
            name = "birch" if p.rng.random() < .35 else "bark"
            turn = p.rng.random() * 6.28
            split = p.rng.random() < .55
            shape = (lambda a, m, t=turn: 1 - .42 * np.clip(np.cos(a - t), 0, 1) ** 1.5) if split else None
            line = [(x, y, z - .30), (x, y, z + .30)]
            p.tube(line, [q, q], name, 6, 1, shape=shape, end="open", first=(1, 0, 0), layers="n")
            a = np.arange(6) / 6 * 2 * np.pi
            for zz, way in ((z - .30, -1), (z + .30, 1)):
                w = q * (np.ones(6) if shape is None else shape(a, 0))
                edge = np.array([(x + math.cos(a[k]) * w[k], y + (math.sin(a[k]) * w[k]), zz) for k in range(6)], F)
                p.bit(np.vstack([edge, (x, y, zz)]), (0, 0, way), [(6, k, (k + 1) % 6) for k in range(6)], "wood" if (i + row) % 3 else "ring")
    for layer, w, d, h in (("f", .62, .28, 1.0), ("s", .56, .22, .92)):
        c = [(-w, 0, -d), (w, 0, -d), (w * .9, h, -d), (-w * .9, h, -d), (-w, 0, d), (w, 0, d), (w * .9, h, d), (-w * .9, h, d)]
        for four, way, name in (((0, 1, 2, 3), (0, 0, -1), "wood"), ((4, 5, 6, 7), (0, 0, 1), "wood"), ((3, 2, 6, 7), (0, 1, 0), "bark"), ((0, 4, 7, 3), (-1, 0, 0), "bark"), ((1, 5, 6, 2), (1, 0, 0), "bark")):
            p.bit([c[i] for i in four], way, [(0, 1, 2), (0, 2, 3)], name, 0, layer)
    for s in (-1, 1):
        p.tube([(s * .80, -.1, 0), (s * .80, .6, .01), (s * .79, 1.22, 0)], [.045, .042, .038], "bark", 5, 1, end="wood", layers="nf")
    return p


WHITE_LOG = ("f7f1de", "cfc3ae")

MODELS = {f.__name__: f for f in (
    boulder_bear, boulder_split, boulder_flat, stone, stone_tall, stone_pair, pebbles, step_stone, step_stone_long, cairn,
    stump, log_mossy, log_hollow, root_plate, driftwood, firewood)}
