"""Draws the logo: the round window of the rocket with the girl's cat ears, and
the name of the game across it.  Every letter is drawn here as strokes of a
brush; no font is used.  Then each piece is cut out of paper, painted with
watercolour and outlined with ink, like the picture book look of the game.

It writes two files, which scripts/logo.gd puts together and moves:
  pieces.png  every piece side by side, and its paper underneath
  pieces.gd   where each piece is in that picture, and where it goes in the logo
and two pictures that the game itself does not show:
  ../icon.png      the icon of the game: the window with a rocket in it
  ../web/logo.webp the whole logo, for README.md and the page of the browser
                   version (web/make_page.py puts it there)

Needs numpy, Pillow, fontTools and shapely:  python logo/make_logo.py
"""
import math
import os
from multiprocessing import Pool

import numpy as np
from fontTools.pens.recordingPen import RecordingPen
from fontTools.svgLib.path import parse_path
from PIL import Image, ImageChops, ImageDraw, ImageFilter
from shapely.geometry import MultiPolygon, Point, Polygon, box
from shapely.ops import unary_union

HERE = os.path.dirname(os.path.abspath(__file__))

# One unit is a hundredth of the height of a letter, and y goes down.
SCALE = 3          # dots to a unit
PAPER_SCALE = 1.5  # the paper is plain, so fewer are enough
FINER = 2          # how much bigger it is drawn first, for smooth edges


def rgb(code):
    return tuple(int(code[i:i + 2], 16) for i in (0, 2, 4))


INK = rgb("3a1d1c")
PAPER = rgb("fbf6d6")
# The colour, and the deeper one where the water gathers.
LETTER = rgb("fff6cf"), rgb("e8cb8c")
LETTER_SIDE = rgb("4a2a3a")
GOLD = rgb("f2c04a"), rgb("c48a2c")
GOLD_LIGHT = rgb("ffe9a0")
RIVET = rgb("9a6845"), rgb("6b432d")
NIGHT = rgb("414d8c"), rgb("242a59")
NIGHT_LIGHT = rgb("7f8bcb")
STAR = rgb("f8f0bb")
RED = rgb("da2c38"), rgb("a31f33")
GREEN = rgb("2f7a5e"), rgb("1f5a47")
CREAM = rgb("f4e7b4"), rgb("d8bd7f")
GLASS_BLUE = rgb("8fd0de"), rgb("4f9cb8")
FIRE = rgb("f7a23b"), rgb("e0702a")
FUR = rgb("5f3d2e"), rgb("43291f")
FUR_SIDE = rgb("2e1c15")
PINK = rgb("f4b0a4"), rgb("d98982")


# ------------------------------------------------------------ lines and shapes

def points(path, step=1.2):
    """The lines of an SVG path, as points close to one another."""
    pen = RecordingPen()
    parse_path(path, pen)
    lines, line, at = [], [], None
    for what, where in pen.value:
        if what == "moveTo":
            at = np.array(where[0], float)
            line = [at]
        elif what == "lineTo":
            to = np.array(where[0], float)
            n = max(1, int(np.hypot(*(to - at)) / step))
            line += [at + (to - at) * k / n for k in range(1, n + 1)]
            at = to
        elif what == "curveTo":
            b, c, d = (np.array(p, float) for p in where)
            long = np.hypot(*(b - at)) + np.hypot(*(c - b)) + np.hypot(*(d - c))
            n = max(2, int(long / step))
            for k in range(1, n + 1):
                t = k / n
                u = 1 - t
                line.append(at * u**3 + b * 3 * u * u * t + c * 3 * u * t * t + d * t**3)
            at = d
        elif what in ("closePath", "endPath"):
            to = line[0]
            n = int(np.hypot(*(to - at)) / step)
            if what == "closePath" and n > 1:
                line += [at + (to - at) * k / n for k in range(1, n)]
            lines.append(np.array(line))
            line = []
    if line:
        lines.append(np.array(line))
    return lines


def solid(path):
    """The inside of a closed path."""
    return Polygon(points(path, 0.8)[0]).buffer(0)


def between(t, values):
    """The values spread evenly from 0 to 1, and softly from one to the next."""
    v = np.array(values, float)
    place = np.clip(t, 0, 1) * (len(v) - 1)
    i = np.clip(place.astype(int), 0, len(v) - 2)
    f = place - i
    if len(v) > 2:
        f = f * f * (3 - 2 * f)
    return v[i] * (1 - f) + v[i + 1] * f


def brush(path, *widths, slant=(0, 0)):
    """A stroke of a flat brush along a path. The widths are spread evenly along
    it, and it is cut off straight at the ends, or by `slant` degrees."""
    P = points(path, 2.0)[0]
    P = P[np.concatenate([[True], np.hypot(*np.diff(P, axis=0).T) > 1e-6])]
    along = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
    w = between(along / along[-1], widths)
    way = np.gradient(P, axis=0)
    way /= np.hypot(*way.T)[:, None]
    out = np.stack([-way[:, 1], way[:, 0]], 1)
    A, B = P + out * w[:, None] / 2, P - out * w[:, None] / 2
    for end, i in ((0, 0), (1, -1)):
        more = np.tan(np.radians(slant[end])) * w[i] / 2
        A[i] = A[i] + way[i] * more
        B[i] = B[i] - way[i] * more
    parts = []
    for i in range(len(P) - 1):
        piece = Polygon([A[i], A[i + 1], B[i + 1], B[i]])
        parts.append(piece if piece.is_valid else piece.buffer(0))
        r = w[i] / 2
        if i % 2 == 0 and along[i] > r * 1.05 and along[-1] - along[i] > r * 1.05:
            parts.append(Point(*P[i]).buffer(r * 0.998, 8))
    return unary_union(parts)


def join(*strokes, nook=3.5, corner=1.3):
    """Puts strokes together, fills the sharp nooks and rounds the corners."""
    return unary_union(strokes).buffer(nook, 8).buffer(-nook - corner, 8).buffer(corner, 8)


def turns_right(P):
    return np.sum(P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1]) > 0


def edges(shape):
    """The edges of a shape: the outer ones turn right and the holes left."""
    out = []
    for part in (shape.geoms if isinstance(shape, MultiPolygon) else [shape]):
        for k, ring in enumerate([part.exterior, *part.interiors]):
            P = np.array(ring.segmentize(1.2).coords)[:-1]
            out.append(P if turns_right(P) == (k == 0) else P[::-1])
    return out


def circle(x, y, r):
    k = 0.5523 * r
    return (f"M{x - r},{y} C{x - r},{y - k} {x - k},{y - r} {x},{y - r} C{x + k},{y - r} {x + r},{y - k} {x + r},{y} "
            f"C{x + r},{y + k} {x + k},{y + r} {x},{y + r} C{x - k},{y + r} {x - r},{y + k} {x - r},{y} Z")


def arc(x, y, r, start, end):
    """Part of a circle; the angles are in degrees, and 270 is straight up."""
    steps = [math.radians(start + (end - start) * k / 24) for k in range(25)]
    return "M" + " L".join(f"{x + r * math.cos(a):.2f},{y + r * math.sin(a):.2f}" for a in steps)


def star(x, y, r, tips=4):
    out = []
    for k in range(2 * tips):
        a, q = math.radians(-90 + k * 180 / tips), r if k % 2 == 0 else r * 0.42
        out.append(f"{x + q * math.cos(a):.2f},{y + q * math.sin(a):.2f}")
    return "M" + " L".join(out) + " Z"


# ------------------------------------------------------------ the letters

def feet(shape):
    """Cuts a leg off level with the foot of the other letters."""
    return shape.intersection(box(-99, -99, 300, 101.5))


# Each letter and how wide it is. The strokes open out toward their ends, as in
# the lettering of old picture books.
LETTERS = {
    "R": (join(brush("M19,-1 C17,30 17,70 17,102", 37, 23, 23, 37, slant=(4, -3)),
               brush("M12,10 C44,0 74,6 72,30 C70,50 44,56 22,55", 16, 20, 27, 12),
               feet(brush("M36,52 C50,62 60,86 94,112", 16, 25, 36))), 88),
    "A": (join(brush("M50,0 C41,36 29,72 15,102", 26, 17, 31, slant=(-12, 17)),
               brush("M50,0 C61,36 72,72 84,102", 26, 23, 38, slant=(12, -15)),
               brush("M24,72 L74,70", 12, 12), nook=1.5), 99),
    "K": (join(brush("M19,-1 C17,30 17,70 17,102", 37, 23, 23, 37, slant=(4, -3)),
               brush("M78,0 C62,26 40,44 22,56", 38, 18, 12, slant=(28, 0)),
               feet(brush("M38,45 C52,58 64,86 95,113", 16, 25, 36))), 92),
    "E": (join(brush("M19,0 C17,30 17,70 17,101", 37, 24, 24, 36),
               brush("M12,10 C34,11 50,11 69,10", 19, 16, 32, slant=(0, -6)),
               brush("M18,51 L58,49", 14, 12, 25),
               brush("M12,92 C34,94 50,91 73,86", 19, 16, 32, slant=(0, 12))), 76),
    "T": (join(brush("M42,6 C42,36 40,66 40,102", 26, 23, 24, 38, slant=(0, -4)),
               brush("M1,13 C22,9 60,8 83,9", 33, 18, 18, 33, slant=(-8, 6))), 84),
    "I": (join(brush("M19,0 C17,30 17,70 18,101", 37, 24, 24, 37, slant=(4, -3))), 37),
    "S": (join(brush("M69,20 C50,2 14,4 15,30 C16,54 68,46 68,73 C68,100 26,102 4,80",
                     30, 15, 24, 28, 24, 15, 32, slant=(-14, -14))), 74),
    "U": (join(brush("M17,-1 C16,48 10,93 46,92 C76,91 72,46 72,0", 37, 23, 18, 17, 34, slant=(4, 4))), 90),
}


# ------------------------------------------------------------ paint and ink

class Noise:
    def __init__(self, seed):
        self.grid = np.random.RandomState(seed).rand(64, 64)

    def once(self, x, y):
        i, j = np.floor(x).astype(int), np.floor(y).astype(int)
        f, g = x - i, y - j
        f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
        G = self.grid
        top = G[j % 64, i % 64] * (1 - f) + G[j % 64, (i + 1) % 64] * f
        low = G[(j + 1) % 64, i % 64] * (1 - f) + G[(j + 1) % 64, (i + 1) % 64] * f
        return top * (1 - g) + low * g

    def __call__(self, x, y, layers):
        x, y = np.asarray(x, float), np.asarray(y, float)
        total = part = 0.0
        size = 0.5
        for k in range(layers):
            total = total + size * self.once(x * 2**k + k * 7.3, y * 2**k + k * 3.1)
            part += size
            size *= 0.5
        return total / part


noise = Noise(4)


def by_hand(P, much, seed):
    """Softens the corners a little, and makes the line as uneven as a hand does."""
    for _ in range(2):
        P = (np.roll(P, 1, 0) + 2 * P + np.roll(P, -1, 0)) / 4
    x, y = P[:, 0] / 14 + seed, P[:, 1] / 14
    return P + np.stack([noise(x, y + 3, 2) - 0.5, noise(x + 40, y + 9, 2) - 0.5], 1) * 2 * much


class Sheet:
    """A picture of one piece, with its upper left corner at (left, top)."""

    def __init__(self, left, top, right, bottom):
        self.left, self.top = left, top
        self.w, self.h = int((right - left) * SCALE), int((bottom - top) * SCALE)
        self.color = np.zeros((self.h, self.w, 3), np.float32)
        self.alpha = np.zeros((self.h, self.w), np.float32)

    def part(self, P, more):
        """A small piece of this sheet round the points, to paint on quickly. What
        is painted there is also here."""
        x0, y0 = (np.maximum((P.min(0) - more - [self.left, self.top]) * SCALE, 0)).astype(int)
        x1, y1 = ((P.max(0) + more - [self.left, self.top]) * SCALE).astype(int) + 1
        out = Sheet.__new__(Sheet)
        out.left, out.top = self.left + x0 / SCALE, self.top + y0 / SCALE
        out.color, out.alpha = self.color[y0:y1, x0:x1], self.alpha[y0:y1, x0:x1]
        out.h, out.w = out.alpha.shape
        return out

    def dots(self, P):
        return [((x - self.left) * SCALE * FINER, (y - self.top) * SCALE * FINER) for x, y in P]

    def blank(self):
        return Image.new("L", (self.w * FINER, self.h * FINER), 0)

    def small(self, mask):
        return np.asarray(mask.resize((self.w, self.h), Image.BOX), np.float32) / 255

    def filled(self, rings):
        mask = self.blank()
        draw = ImageDraw.Draw(mask)
        for hole in (False, True):
            for P in rings:
                if turns_right(P) != hole:
                    draw.polygon(self.dots(P), fill=0 if hole else 255)
        return mask

    def line(self, P, width, closed=True, uneven=0.0, thin_ends=False, seed=0.0, mask=None):
        mask = mask or self.blank()
        draw = ImageDraw.Draw(mask)
        along = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
        w = width * (1 + uneven * 3.2 * (noise(along / 22 + seed, along * 0 + seed * 3, 2) - 0.5))
        if thin_ends:
            w = w * np.clip(np.sin(np.pi * np.clip(along / along[-1], 0.02, 0.98)) ** 0.6, 0.08, 1)
        Q, r = np.array(self.dots(P)), w * SCALE * FINER / 2
        for i in range(len(P) if closed else len(P) - 1):
            j = (i + 1) % len(P)
            a, b = Q[i], Q[j]
            long = np.hypot(*(b - a))
            if long > 1e-6:
                o = np.array([a[1] - b[1], b[0] - a[0]]) / long
                draw.polygon([tuple(a + o * r[i]), tuple(b + o * r[j]), tuple(b - o * r[j]), tuple(a - o * r[i])], fill=255)
            draw.ellipse((b[0] - r[j], b[1] - r[j], b[0] + r[j], b[1] + r[j]), fill=255)
        return mask

    def lay(self, mask, color):
        color = np.asarray(color, np.float32)
        if color.ndim == 1:
            color = color[None, None, :] / 255
        m = mask[..., None]
        self.color[...] = self.color * (1 - m) + color * m
        self.alpha[...] = self.alpha * (1 - mask) + mask

    def wash(self, mask, color, deep, seed, pool=0.5):
        """Watercolour: uneven, and darker where it gathers at the edges."""
        color, deep = np.array(color, np.float32) / 255, np.array(deep, np.float32) / 255
        picture = Image.fromarray((mask * 255).astype(np.uint8))
        wide, near = (np.asarray(picture.filter(ImageFilter.GaussianBlur(r * SCALE)), np.float32) / 255 for r in (3.2, 0.9))
        y, x = np.mgrid[0:self.h, 0:self.w].astype(np.float32)
        x, y = x / SCALE + self.left, y / SCALE + self.top
        cloud = noise(x / 26 + seed, y / 26 + seed * 2, 4)
        edge = (np.clip((1 - wide) * 1.5, 0, 1) * 0.45 + np.clip((1 - near) * 2, 0, 1) * 0.4) * pool
        k = np.clip(edge + (cloud - 0.5) * 0.55 + (noise(x / 5 + seed, y / 5, 3) - 0.5) * 0.14, 0, 1)[..., None]
        out = color * (1 - k) + deep * k
        out = out + (1 - out) * np.clip((0.5 - cloud) * 2.2, 0, 1)[..., None] * 0.12
        return np.clip(out * (1 + (noise(x * 1.3, y * 1.3, 2) - 0.5)[..., None] * 0.1), 0, 1)

    def picture(self):
        a = self.alpha[..., None]
        color = np.where(a > 1e-4, self.color / np.maximum(a, 1e-4), np.array(INK) / 255)
        return Image.fromarray((np.clip(np.concatenate([color, a], 2), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def piece(rings, colors, side, seed, depth, ink=1.9, margin=6.0, parts=()):
    """One piece of the logo: a thick shape with painted `parts` on it, each
    (path, (colour, deeper colour), width of its ink line) or, for a plain line,
    (path, colour, width). Returns the picture of it and of its paper, and
    where its upper left corner is."""
    rings = [by_hand(P, 0.55, seed) for P in rings]
    back = np.array(depth, float)
    every = np.concatenate(rings)
    every = np.concatenate([every, every + back])
    sheet = Sheet(*np.floor(every.min(0) - margin - 3), *np.ceil(every.max(0) + margin + 3))
    thick = ImageChops.lighter(sheet.filled(rings), sheet.filled([P + back for P in rings]))
    draw = ImageDraw.Draw(thick)
    paper = sheet.blank()
    for P in rings:
        a, b = sheet.dots(P), sheet.dots(P + back)
        for i in range(len(a)):
            j = (i + 1) % len(a)
            draw.polygon([a[i], a[j], b[j], b[i]], fill=255)
    # The scissors do not go into small nooks, nor cut out the holes.
    cut = unary_union([Polygon(P + back * k).buffer(0) for P in rings if turns_right(P) for k in (0, 0.5, 1)])
    cut = cut.buffer(margin + 9).buffer(-9)
    ImageDraw.Draw(paper).polygon(sheet.dots(np.array(cut.exterior.coords)), fill=255)
    all_of_it = sheet.small(thick)
    sheet.lay(all_of_it, sheet.wash(all_of_it, side, np.array(side) * [0.78, 0.72, 0.8], seed))
    around = thick.filter(ImageFilter.MaxFilter(2 * int(0.45 * SCALE * FINER) + 3))
    sheet.lay(sheet.small(ImageChops.subtract(around, thick)), INK)
    front = sheet.small(sheet.filled(rings))
    sheet.lay(front, sheet.wash(front, *colors, seed))
    for P in rings:
        sheet.lay(sheet.small(sheet.line(P, ink, uneven=0.5, seed=seed)), INK)
    for path, color, width in parts:
        P = points(path)[0]
        P = P if turns_right(P) else P[::-1]
        spot = sheet.part(P, width + 8)
        if isinstance(color[0], tuple):
            P = by_hand(P, 0.3, seed)
            mask = spot.small(spot.filled([P]))
            spot.lay(mask, spot.wash(mask, *color, seed + 1, 0.4))
            spot.lay(spot.small(spot.line(P, width, uneven=0.5, seed=seed)), INK)
        else:
            spot.lay(spot.small(spot.line(P, width, closed=False, thin_ends=True, seed=seed) if width else spot.filled([P])), color)
    flat = paper.resize((round(sheet.w / SCALE * PAPER_SCALE), round(sheet.h / SCALE * PAPER_SCALE)), Image.BOX)
    under = Image.merge("RGBA", [Image.new("L", flat.size, c) for c in PAPER] + [flat])
    return sheet.picture(), under, (sheet.left, sheet.top)


# ------------------------------------------------------------ the logo

# The round window. The middle of it is the middle of the logo.
R = 200.0
GLASS = 0.855 * R


def window():
    """What `piece` needs to make the window; so do `ear` and `row`."""
    rivets = [math.radians(k * 22.5 + 11.25) for k in range(16)]
    parts = [(circle(0, 0, GLASS), NIGHT, 2.2)]
    parts += [(arc(0, 0, R * 0.965, 190, 262), GOLD_LIGHT, 3.2)]
    parts += [(circle(math.cos(a) * R * 0.927, math.sin(a) * R * 0.927, 4.6), RIVET, 1.2) for a in rivets]
    parts += [(arc(0, 0, GLASS * 0.89, 196, 238), NIGHT_LIGHT, 5.0), (arc(0, 0, GLASS * 0.89, 244, 252), NIGHT_LIGHT, 4.0)]
    # Most stars are where no letter covers them.
    for x, y, size in [(-62, -116, 5), (-18, -141, 9), (34, -124, 5.5), (78, -112, 8), (6, -112, 3.5), (-96, -94, 3.5), (56, -146, 3.5),
                       (112, -84, 3.5), (-40, 133, 5), (8, 148, 8), (52, 130, 4.5), (-6, 126, 3), (-70, 112, 3), (84, 108, 3),
                       (-112, -24, 4), (-28, 34, 4), (44, -30, 4), (120, 22, 4)]:
        parts.append((star(x, y, size), STAR, 0))
    return [points(circle(0, 0, R))[0]], GOLD, FUR_SIDE, 1.0, (4, 9), 2.6, 7.0, parts


def ear(side):
    """An ear behind the window: -1 is the left one and 1 the right one."""
    def there(*spots):
        return [f"{side * x * R:.2f},{y * R:.2f}" for x, y in spots]
    outer = "M{} C{} {} {} C{} {} {} Z".format(*there((-0.97, -0.10), (-1.03, -0.66), (-1.0, -1.16), (-0.885, -1.40),
                                                      (-0.62, -1.28), (-0.28, -1.04), (-0.06, -0.78)))
    inner = "M{} C{} {} {} C{} {} {} Z".format(*there((-0.86, -0.46), (-0.90, -0.80), (-0.885, -1.02), (-0.835, -1.19),
                                                      (-0.66, -1.10), (-0.48, -0.98), (-0.34, -0.84)))
    return edges(solid(outer).buffer(-7).buffer(7)), FUR, FUR_SIDE, 2.0 + side, (4, 9), 2.4, 7.0, [(inner, PINK, 1.7)]


def row(text, wide, size, foot, gap, swell, hang, seed):
    """The letters of one word side by side, as `piece` wants them. The word swells
    toward its middle, upward or (if it hangs) downward, like the window."""
    total = sum(LETTERS[c][1] + gap for c in text) * size - gap * size
    size *= wide / total
    x, out = -wide / 2, []
    for i, c in enumerate(text):
        shape, broad = LETTERS[c]
        rings = []
        for P in edges(shape):
            P = P * size + [x, foot - 100 * size]
            u = np.clip(P[:, 0] / (wide / 2), -1.1, 1.1)
            k = 1 + swell * (1 - u * u)
            level = foot - 100 * size if hang else foot
            P = np.stack([P[:, 0], level + (P[:, 1] - level) * k], 1)
            rings.append(P if turns_right(P) == turns_right(edges(shape)[len(rings)]) else P[::-1])
        out.append((rings, LETTER, LETTER_SIDE, seed + 3.3 * i, (4 * size, 8.5 * size), 1.9, 6.0))
        x += (broad + gap) * size
    return out


def turned(path, angle, size=1.0):
    """The same path, turned clockwise round (0, 0) by `angle` degrees."""
    a = math.radians(angle)
    turn = np.array([[math.cos(a), math.sin(a)], [-math.sin(a), math.cos(a)]]) * size
    return " ".join("M" + " L".join(f"{x:.2f},{y:.2f}" for x, y in P @ turn) + " Z" for P in points(path))


def badge():
    """The icon: the window and the ears again, with bolder lines, fewer stars
    and her rocket in it, so that it can be told from others when it is tiny."""
    rocket = [  # upright here, its middle at (0, 0)
        ("M-19,74 C-34,96 -22,120 0,150 C22,120 34,96 19,74 Z", FIRE, 4.0),
        ("M-9,78 C-15,94 -10,106 0,120 C10,106 15,94 9,78 Z", (rgb("ffe9a0"), rgb("f7c95a")), 0.1),
        ("M-34,14 C-66,30 -78,62 -72,98 C-58,82 -44,74 -24,72 Z", GREEN, 4.4),
        ("M34,14 C66,30 78,62 72,98 C58,82 44,74 24,72 Z", GREEN, 4.4),
        ("M0,-128 C34,-96 48,-48 44,-2 C42,30 34,58 24,78 L-24,78 C-34,58 -42,30 -44,-2 C-48,-48 -34,-96 0,-128 Z", RED, 5.0),
        ("M-40,30 C-14,38 14,38 40,30 C37,44 34,54 30,64 C12,70 -12,70 -30,64 C-34,54 -37,44 -40,30 Z", CREAM, 2.6),
        ("M-30,-84 C-12,-76 12,-76 30,-84 C33,-76 36,-68 38,-60 C14,-51 -14,-51 -38,-60 C-36,-68 -33,-76 -30,-84 Z", CREAM, 2.6),
        (circle(0, -12, 25), GOLD, 3.6),
        (circle(0, -12, 15.5), GLASS_BLUE, 2.6),
    ]
    rings, colors, side, seed, depth, _ink, _margin, _parts = window()
    parts = [(circle(0, 0, 0.82 * R), NIGHT, 5.0), (arc(0, 0, R * 0.93, 196, 258), GOLD_LIGHT, 7.0)]
    parts += [(star(x, y, size), STAR, 0) for x, y, size in [(-88, -82, 25), (102, 72, 21), (-22, -136, 11), (134, -8, 8), (-138, -14, 8)]]
    parts += [(turned(path, 40, 1.22), color, width) for path, color, width in rocket]
    plans = [ear(k)[:5] + (5.0, 13.0, [(ear(k)[7][0][0], PINK, 3.6)]) for k in (-1, 1)]
    plans.append((rings, colors, side, seed, (5, 11), 5.4, 13.0, parts))
    return plans


def make():
    """Every piece by its name, in the order they lie on one another."""
    plans = {"ear_left": ear(-1), "ear_right": ear(1), "window": window()}
    for k, made in enumerate(row("RAKETTI", 500, 1, -8, 5, 0.30, False, 11)):
        plans[f"raketti_{k}"] = made
    for k, made in enumerate(row("KISUT", 490, 1, 122, 8, 0.20, True, 47)):
        plans[f"kisut_{k}"] = made
    for k, made in enumerate(badge()):
        plans[f"icon_{k}"] = made
    with Pool(min(8, os.cpu_count() or 1)) as pool:  # many at a time: it takes a while
        return dict(zip(plans, pool.starmap(piece, plans.values(), 1)))


def square(picture, size):
    """The picture in the middle of a see-through square, as big as it can be there."""
    out = Image.new("RGBA", (max(picture.size),) * 2)
    out.paste(picture, ((out.width - picture.width) // 2, (out.height - picture.height) // 2))
    return smaller(out, size)


def smaller(picture, wide):
    """(The colours are weighed by how much they show, so no dark edge appears.)"""
    size = (wide, round(picture.height * wide / picture.width))
    return picture.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")


def whole(pieces):
    """The finished logo: all the paper first, and then all the pieces."""
    edge = np.array([[x, y, x + p.width / SCALE, y + p.height / SCALE] for p, _, (x, y) in pieces.values()])
    left, top = edge[:, 0].min(), edge[:, 1].min()
    size = (int((edge[:, 2].max() - left) * SCALE) + 4, int((edge[:, 3].max() - top) * SCALE) + 4)
    out = Image.new("RGBA", size)
    for layer in (1, 0):
        for made in pieces.values():
            picture = made[layer] if layer == 0 else made[1].resize(made[0].size, Image.BICUBIC)
            spot = (round((made[2][0] - left) * SCALE), round((made[2][1] - top) * SCALE))
            over = Image.new("RGBA", size)
            over.paste(picture, spot)
            out = Image.alpha_composite(out, over)
    return out.crop(out.getbbox())


def pack(pictures, wide=2048, apart=8):
    """Puts the pictures on shelves, the highest first. Returns the big picture
    and the place of each."""
    places, x, y, shelf = {}, apart, apart, 0
    for name in sorted(pictures, key=lambda n: -pictures[n].height):
        w, h = pictures[name].size
        if x + w + apart > wide:
            x, y, shelf = apart, y + shelf + apart, 0
        places[name] = (x, y)
        x, shelf = x + w + apart, max(shelf, h)
    sheet = Image.new("RGBA", (wide, (y + shelf + apart + 3) // 4 * 4))
    for name, spot in places.items():
        sheet.paste(pictures[name], spot)
    return sheet, places


def write(pieces):
    pictures = {}
    for name, (picture, paper, _) in pieces.items():
        pictures[name] = picture
        pictures["paper " + name] = paper
    sheet, places = pack(pictures)
    sheet.save(os.path.join(HERE, "pieces.png"), optimize=True)
    lines = ["extends RefCounted",
             "## Where the pieces of the logo are in pieces.png, and where they go.",
             "## Written by make_logo.py: do not change by hand.", "",
             "## Dots of the picture to one unit of the logo, for the pieces and for their paper.",
             f"const SCALE := {SCALE:.1f}", f"const PAPER_SCALE := {PAPER_SCALE:.1f}", "",
             "## name: [place in the picture, place of its paper, upper left corner in the logo].",
             "## The middle of the window is at (0, 0). In the order they lie on one another.", "const PIECES := {"]
    for name, (picture, paper, (x, y)) in pieces.items():
        a, b = places[name], places["paper " + name]
        lines.append(f'\t"{name}": [Rect2({a[0]}, {a[1]}, {picture.width}, {picture.height}), '
                     f"Rect2({b[0]}, {b[1]}, {paper.width}, {paper.height}), Vector2({x:g}, {y:g})],")
    lines += ["}", ""]
    with open(os.path.join(HERE, "pieces.gd"), "w", encoding="utf-8", newline="\n") as file:
        file.write("\n".join(lines))


if __name__ == "__main__":
    made = make()
    icon = {name: made.pop(name) for name in list(made) if name.startswith("icon")}
    write(made)
    square(whole(icon), 256).save(os.path.join(HERE, "..", "icon.png"), optimize=True)
    smaller(whole(made), 880).save(os.path.join(HERE, "..", "web", "logo.webp"), quality=86, method=6)
