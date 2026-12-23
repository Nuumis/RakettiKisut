"""What she finds on the beach of the lake: three shells, and a paper cone of chips that the gulls like. (scripts/lake/shells.gd, chips.gd)"""
import numpy as np

from prop_kit import Prop, RED, WHITE


def shell_fan():
    """A fan shell lying on the sand, its hinge toward +Z. .22 wide. Zero is the ground."""
    m = Prop("lake_shell_fan", {"pink": ("f6b9a8", "d98d82"), "pale": ("fde3d4", "e6b8a6"), "in": ("fff3e6", "e8cdbb")})
    n, rows = 9, 5

    def fn(u, v, lift=0.0):
        a = (u - .5) * 2.35
        rib = .5 + .5 * np.cos((u * n) * 2 * np.pi)
        r = .015 + v * (.125 + .010 * rib)
        high = .050 * np.sin(np.pi * min(v * .86 + .14, 1)) + .007 * rib * v
        return np.array([np.sin(a) * r * 1.05, .008 + high + lift, .06 - np.cos(a) * r])
    points = [fn(i / (2 * n), j / rows) for j in range(rows + 1) for i in range(2 * n + 1)]
    w = 2 * n + 1
    faces, names = [], []
    for j in range(rows):
        for i in range(2 * n):
            faces.append((j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i))
            names.append("pale" if j in (1, 3) else "pink")
    m.poly(points, faces, names, crease=32, away=(0, -.2, 0))
    for s in (-1, 1):
        m.cut([(0, 0), (.040 * s, .004), (.034 * s, .034), (0, .030)], .012, "pink", at=(0, .012, .075), turn=(-78, 0, 0))
    m.marks["radius"] = [.12]
    return m


def shell_spiral():
    """A snail's shell of the lake, lying on its side, .20 long."""
    m = Prop("lake_shell_spiral", {"honey": ("f0c27a", "c98f4d"), "brown": ("a86a45", "7c4a31"), "in": ("fff0dc", "e3c3a2")})
    turns, sides = 4.2, 7
    rows = 34
    points, faces, names = [], [], []
    for j in range(rows + 1):
        t = j / rows
        a = t * turns * 2 * np.pi
        fat = .052 * (1 - t) ** 1.15 + .003
        r = .040 * (1 - t) ** 1.1
        middle = np.array([np.cos(a) * r, np.sin(a) * r + .080, -.055 + .175 * t ** .82])
        out = np.array([np.cos(a), np.sin(a), 0])
        for i in range(sides):
            b = i / sides * 2 * np.pi
            points.append(middle + out * np.cos(b) * fat + np.array([0, 0, 1]) * np.sin(b) * fat * .92)
    for j in range(rows):
        for i in range(sides):
            faces.append((j * sides + i, j * sides + (i + 1) % sides, (j + 1) * sides + (i + 1) % sides, (j + 1) * sides + i))
            names.append("brown" if i in (1,) else "honey")
    points.append(np.mean(points[:sides], axis=0) + (0, .012, 0))
    for i in range(sides):
        faces.append((len(points) - 1, i, (i + 1) % sides))
        names.append("in")
    m.poly([tuple(p * (1, .92, 1)) for p in points], faces, names, crease=48)
    m.marks["radius"] = [.11]
    return m


def shell_blue():
    """A river mussel, blue outside and a little open."""
    m = Prop("lake_shell_blue", {"blue": ("6f8fb5", "4c6689"), "line": ("a9c0d6", "7c97b3"), "in": ("f4eef6", "cfc3da")})
    for k, tip in ((0, 0), (1, 26)):
        with m.put((0, .012 + .012 * k, .05), turn=(tip if k else 0, 0, 180 if not k else 0)):
            rows, n = 4, 14
            points, faces, names = [(0, .030, -.055)], [], []
            for j in range(1, rows + 1):
                q = j / rows
                for i in range(n):
                    a = i / n * 2 * np.pi
                    points.append((np.sin(a) * .088 * q, .030 * (1 - q ** 2.2), -.055 - np.cos(a) * .064 * q))
            for i in range(n):
                faces.append((0, 1 + i, 1 + (i + 1) % n))
                names.append("line")
            for j in range(rows - 1):
                for i in range(n):
                    a, b = 1 + j * n, 1 + (j + 1) * n
                    faces.append((a + i, a + (i + 1) % n, b + (i + 1) % n, b + i))
                    names.append("line" if j == 1 else "blue")
            c = len(points)
            points.append((0, .004, -.055))
            for i in range(n):
                faces.append((c, 1 + (rows - 1) * n + (i + 1) % n, 1 + (rows - 1) * n + i))
                names.append("in")
            m.poly(points, faces, names, crease=40)
    m.marks["radius"] = [.10]
    return m


def chips():
    """A red and white paper boat full of chips. Zero is what it stands on."""
    m = Prop("lake_chips", {"red": RED, "white": WHITE, "chip": ("f7cf62", "d79a35"), "chip2": ("efbb4a", "c98a2c")})
    w, d, h = .105, .070, .075
    for k in range(4):
        a = k * 90
        long, off = (w, d) if k % 2 == 0 else (d, w)
        with m.put((0, 0, 0), turn=(0, a, 0)):
            for i in range(4 if k % 2 == 0 else 3):
                many = 4 if k % 2 == 0 else 3
                x0, x1 = -long + 2 * long * i / many, -long + 2 * long * (i + 1) / many
                m.poly([(x0 * .74, .004, -off * .74), (x1 * .74, .004, -off * .74), (x1 * 1.02, h, -off * 1.02), (x0 * 1.02, h, -off * 1.02),
                        (x0 * .70, .010, -off * .68), (x1 * .70, .010, -off * .68), (x1 * .97, h, -off * .95), (x0 * .97, h, -off * .95)],
                       [(0, 1, 2, 3), (5, 4, 7, 6), (3, 2, 6, 7), (1, 0, 4, 5)], "red" if (i + k) % 2 else "white", crease=40)
    m.beam([(-w * .74, .008, 0), (w * .74, .008, 0)], d * 1.45, .010, "white", across=(0, 0, 1), edge=0)
    rng = np.random.default_rng(3)
    for k in range(17):
        x, z = rng.uniform(-.075, .075), rng.uniform(-.045, .045)
        lean = np.array([x * .55 + rng.uniform(-.03, .03), 0, z * .6 + rng.uniform(-.03, .03)])
        a = np.array([x, .030, z])
        m.beam([tuple(a), tuple(a + lean + (0, rng.uniform(.062, .105), 0))], .016, .016, "chip" if k % 3 else "chip2", edge=.002)
    m.marks["radius"] = [.13]
    m.marks["top"] = [0, .11, 0]
    return m


def chip():
    """One chip, for a beak."""
    m = Prop("lake_chip", {"chip": ("f7cf62", "d79a35")})
    m.beam([(-.055, 0, 0), (0, .006, 0), (.050, 0, 0)], .018, .018, "chip", edge=.002)
    m.marks["radius"] = [.06]
    return m


MODELS = {
    "prop_lake_shell_fan": shell_fan,
    "prop_lake_shell_spiral": shell_spiral,
    "prop_lake_shell_blue": shell_blue,
    "prop_lake_chips": chips,
    "prop_lake_chip": chip,
}
