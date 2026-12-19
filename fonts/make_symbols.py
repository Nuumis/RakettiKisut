"""Draws symbols.ttf: the button symbols and the few other signs that the
game's own font does not have. Windows borrows them from another font, but a
browser cannot.  Needs fontTools:  python fonts/make_symbols.py"""
import math
import os

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

WIDE = 860    # how far it is to the next letter
BAR = 84      # how thick the lines are


def shape(pen, points, hole=False):
    """A closed shape; the points go clockwise, and a hole the other way."""
    points = list(reversed(points)) if hole else points
    pen.moveTo(points[0])
    for point in points[1:]:
        pen.lineTo(point)
    pen.closePath()


def ring(pen, middle, radius, hole=False):
    shape(pen, [(round(middle[0] + radius * math.sin(k * math.tau / 48)), round(middle[1] + radius * math.cos(k * math.tau / 48))) for k in range(48)], hole)


def bar(pen, a, b, thick):
    """A straight line from a to b."""
    long = math.dist(a, b)
    x, y = (b[0] - a[0]) / long * thick / 2, (b[1] - a[1]) / long * thick / 2
    shape(pen, [(round(px), round(py)) for px, py in [(a[0] - y, a[1] + x), (b[0] - y, b[1] + x), (b[0] + y, b[1] - x), (a[0] + y, a[1] - x)]])


def triangle(pen):
    shape(pen, [(430, 760), (850, 20), (10, 20)])
    shape(pen, [(430, 760 - 168), (850 - 144, 20 + BAR), (10 + 144, 20 + BAR)], True)


def square(pen):
    shape(pen, [(90, 700), (770, 700), (770, 20), (90, 20)])
    shape(pen, [(90 + BAR, 700 - BAR), (770 - BAR, 700 - BAR), (770 - BAR, 20 + BAR), (90 + BAR, 20 + BAR)], True)


def circle(pen):
    ring(pen, (430, 360), 372)
    ring(pen, (430, 360), 372 - BAR, True)


def cross(pen):
    bar(pen, (130, 660), (730, 60), BAR * 1.15)
    bar(pen, (130, 60), (730, 660), BAR * 1.15)


def tick(pen):
    shape(pen, [(90, 400), (190, 460), (330, 230), (700, 740), (790, 680), (340, 20)])


def arrow(pen):
    bar(pen, (430, 0), (430, 600), BAR * 1.15)
    shape(pen, [(430, 760), (700, 420), (430, 530), (160, 420)])


SIGNS = {"△": triangle, "□": square, "○": circle, "✕": cross, "✔": tick, "↑": arrow}


def main():
    names = {sign: "sign%d" % k for k, sign in enumerate(SIGNS)}
    glyphs = {".notdef": TTGlyphPen(None).glyph()}
    for sign, draw in SIGNS.items():
        pen = TTGlyphPen(None)
        draw(pen)
        glyphs[names[sign]] = pen.glyph()
    font = FontBuilder(1000, isTTF=True)
    font.setupGlyphOrder(list(glyphs))
    font.setupCharacterMap({ord(sign): name for sign, name in names.items()})
    font.setupGlyf(glyphs)
    font.setupHorizontalMetrics({name: (WIDE, glyphs[name].xMin if hasattr(glyphs[name], "xMin") else 0) for name in glyphs})
    font.setupHorizontalHeader(ascent=1069, descent=-293)
    font.setupNameTable({"familyName": "RakettiKisut merkit", "styleName": "Regular"})
    font.setupOS2(sTypoAscender=1069, sTypoDescender=-293, usWinAscent=1069, usWinDescent=293)
    font.setupPost()
    font.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "symbols.ttf"))


main()
