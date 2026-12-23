"""Everything the hero wears: shirts, trousers, skirts, dresses, jackets, socks, shoes, gloves, hats, glasses, bags.
Made on the frame in hero_rig.py; scripts/outfit.gd (STYLES) says which item uses which model, and its beginning
tells how a garment gets into the shop. Most new garments need no new model at all: another colour and another
pattern on a shape that is here. A new shape is worth making when its outline is different.

HOW TO ADD A SHAPE

 1. Copy the function below that is nearest to it, change its rows, and add it to MODELS at the end.
 2. python models/make_models.py GODOT wear_name             makes models/wear_name.res in a second or two
    (the name of a file, hero_wear, makes all in it). "TORN near (x, y, z)" in what it prints: the cloth is too thin
    there, or two layers almost touch. One to five places are only pinholes that are gone when it is thinned out.
 3. Give it a row in STYLES of outfit.gd, and look at it alone and on both children (outfit.gd tells how), from
    behind and with the legs and arms moving. Then give it an item in clothes.gd.

THE TOOLS. A garment is a solid round shape whose open ends are painted dark ("inside"), so that it never looks
like paper and never shows the skin through a gap. Metres; x is her right side in front, -z is where she looks.

    m = Wear("wear_tee", tris=1300)                         # paints: cloth, trim, inside (and up to 4 more by name: button=YELLOW)
    m = Wear("wear_skirt", tris=1700, skirt=(.462, .345))   # the cloth hangs loose from the first height, wholly from the second
    m.round(rows)                                           # the trunk: rows (height, half width, half depth[, how far back])
    m.round(rows, "cloth", a, folds=(9, .004, -.02, -.06))  # a sleeve or a trouser leg, down the limb a; 9 folds, 4 mm deep, that
                                                            #   begin at the third number and are whole at the fourth
    m.limbs("arm", lambda a, s: ...)                        # calls it for both arms (or "fore", "leg", "shin"); s is -1 or 1. Make
                                                            #   sleeves in here: then they follow the arms, and a skirt does not
    m.mouth(a, -.075)                                       # the dark open end of a sleeve that ends there (None: of the trunk)
    m.panel(rows, box(0, .5, .05, .04), out=.006)           # a piece of cloth lying on the trunk: a bib, a pocket
    m.strap([(x, y, back) ...], .012)                       # a soft roll of cloth lying on it: the edge of a jacket
    m.band([...], .011) / m.seam([...])                     # sharp and thin: braces, a zip / the edge of a pocket
    m.front(x, y) / m.button(x, y)                          # a place on the front of the trunk made last / a button there
    m.rope, m.ball, m.ring, m.bead, m.tube, m.ribbon ...    # everything in clay.py and hero_rig.py
    m.feet(lambda a, s: ...)                                # shoes: a begins at the ankle, the ground is at y = -.05
    _sleeves _hem _trousers _skirt _hollow _edge _petals _puffs _lobes _hood _bib _pockets _sole boots() socks() leggings()

    m = Hat("wear_cap"); m.dome(rows); m.brim(...); m.plate(...)   # things for the head, from the middle of the head; no bones

A small thing that hangs or stands out (a bow, a bobble, the end of a scarf) is a model of its own, Wear(name, worn=False),
around its own knot; "fixed" and "hang" in STYLES put it in its place, and it swings when she runs. What hangs from a
necklace is made with _charm() in the same way and gets a row in STYLES["necklace"].
A necklace lies on whatever is worn: each model is saved with how far out its front is, so there is nothing to do for it.

THE BODY UNDER IT (half widths; the clothes must lie outside it by .012 or more)

    height   .335  .35   .375  .40   .43   .46   .49   .52   .575  .60        waist .46, shoulders .575, neck .043 at .61
    side     .113  .1045 .0875 .0805 .080  .077  .080  .086  .065  .0465
    front    .0695 .072  .071  .071  .072  .0685 .067  .068  .0525 .0405
    back     .077  .0785 .074  .0695 .068  .0665 .0685 .072  .0595 .050
    arm      from the shoulder 0 .038, -.06 .033, elbow -.115 .033, wrist -.205 .0225, middle of the hand -.241
    leg      from the hip 0 .045 (front .053, back .060), -.06 .0465, knee -.13 .041, -.175 .037 (calf .0425), ankle -.26 .0255
    head     from its middle: .195 at the sides, the face at z -.207, the back at +.195, the top at .20; under a hat all hair is
             pressed onto a ball round (0, .025, .035) with the radius .210, so a hat is .235-.240 wide at its lowest edge

GOOD SIZES: a shirt .106 / .094 (half width / half depth at the waist), a jacket .124 / .111; a shirt's sleeve .049, a jacket's .057;
trousers .062 at the hip, .052 at the knee; a skirt .19-.21 at the hem. Who follows these can wear everything over and under it.

WHAT WE LEARNED THE HARD WAY
 - No clay thinner than two cells (cell: how fine it is made, .0088): it tears. Skirts are solid and hollowed only below (_hollow).
 - Thin sharp things (laces, zips, seams, braces, straps of a bag) are ribbon / band / seam / tube / bead: exact shapes, no clay.
 - A stripe at an edge that is only painted (how="paint") gets ragged corners. Sew a band on it that is 3 mm thicker (_edge).
   Painted lumps win over all others, whatever comes later: a painted "inside" that is too wide stains the skirt under it.
 - Trousers and leggings need a ball between the legs, or the white pants look out: m.ball((0, .325, .004), (.060, .050, .072)).
 - No folds that are only a scratch: a fold is 4-14 mm deep and has light on one side. 7-12 folds round a skirt, not 30.
 - Three sizes of detail: the shape (a puff, a hem that swings), a middle one (a pocket, a collar), a small one (buttons).
 - 900-2500 triangles; under 1300 for what is mostly hidden. First look at the outline alone (--shade): is it seen what it is?
 - A name of a paint that no STYLES row mentions keeps the colour given here.
"""
import numpy as np

import clay
from clay import F
from hero_rig import Hero, Limb, smooth

CLOTH = ("d4323e", "a32134")
TRIM = ("fff6d8", "e2d3a4")
INSIDE = ("7c1a28", "5c1420")
WHITE = ("fffbf0", "e2dcc8")
WOOD = ("9a6845", "6b432d")
YELLOW = ("ffd34f", "dd9f2e")


def facing(out, up=(0, 1, 0)):
    """A turn whose y axis points along `out`, with x level: for things that lie flat on the body."""
    y = np.asarray(out, F) / np.linalg.norm(out)
    x = np.cross(y, np.asarray(up, F))
    if np.linalg.norm(x) < 1e-4:
        x = np.array((1, 0, 0), F)
    x /= np.linalg.norm(x)
    return np.stack([x, y, np.cross(x, y)], 1).astype(F)


def box(x, y, wide, high, corner=.010):
    """The edge of a panel with round corners: (half width, half height) round a middle."""
    def inside(px, py):
        a, b = np.abs(px - x) - (wide - corner), np.abs(py - y) - (high - corner)
        return np.sqrt(np.maximum(a, 0) ** 2 + np.maximum(b, 0) ** 2) + np.minimum(np.maximum(a, b), 0) - corner
    return inside


class Wear(Hero):
    def __init__(self, name, tris=1500, cell=.0088, skirt=None, worn=True, reach=.024, crease=.010, **paints):
        super().__init__(name, cell, tris, {"cloth": CLOTH, "trim": TRIM, "inside": INSIDE, **paints}, worn=worn, skirt=skirt, reach=reach, crease=crease)
        self.rows = None

    @staticmethod
    def _even(rows):
        """The rows with smooth curves between them, from the lowest up."""
        rows = np.array([tuple(r) + (0,) * (4 - len(r)) for r in rows], F)
        rows = clay.curve(rows, 6) if len(rows) > 2 else rows
        return np.asarray(rows, F)[np.argsort(np.asarray(rows)[:, 0])]

    def round(self, rows, paint="cloth", limb=None, folds=None, soft=.005, melt=.012, how="add"):
        """A round body through `rows`. folds = (how many, how deep, where they begin, where they are full[, turn])."""
        rows = self._even(rows)
        if limb is None and how == "add":
            self.rows = rows
        y, wide, deep, back = rows.T
        base, turn = (np.zeros(3, F), np.eye(3, dtype=F)) if limb is None else (limb.at, limb.turn)
        lowest, highest = y[0], y[-1]

        def far(p):
            q = (p - base) @ turn
            h = np.clip(q[:, 1], lowest, highest)
            w, d, b = np.interp(h, y, wide), np.interp(h, y, deep), np.interp(h, y, back)
            x, z = q[:, 0], q[:, 2] - b
            r = np.sqrt(x * x + z * z) + 1e-7
            rim = r / np.sqrt((x / w) ** 2 + (z / d) ** 2 + 1e-12)
            if folds is not None:
                n, much, begin, full = folds[:4]
                a = np.arctan2(x, -z) * n * .5 + (folds[4] if len(folds) > 4 else 0.0)
                rim = rim + (np.abs(np.cos(a)) * 1.6 - 1.0) * much * np.clip((h - begin) / (full - begin), 0, 1)
            e = .004
            slope = (np.interp(h + e, y, wide) - np.interp(h - e, y, wide)) / (2 * e)
            side = (r - rim) / np.sqrt(1.0 + slope * slope) + soft
            end = np.maximum(q[:, 1] - highest, lowest - q[:, 1]) + soft
            return (np.sqrt(np.maximum(side, 0) ** 2 + np.maximum(end, 0) ** 2) + np.minimum(np.maximum(side, end), 0.0) - soft).astype(F)
        more = 0.0 if folds is None else folds[1]
        w, d = wide.max() + more, np.maximum(np.abs(back + deep), np.abs(back - deep)).max() + more
        corners = np.array([(x, h, z) for x in (-w, w) for h in (lowest, highest) for z in (-d, d)], F) @ turn.T + base
        return self._lump(how, far, corners.min(axis=0), corners.max(axis=0), paint, None, melt)

    def mouth(self, limb, at, paint="inside", rim=.0035):
        """The open end of a sleeve or a trouser leg that ends at the height `at` (of the trunk without a limb): it is painted dark."""
        # (No wider than the sleeve itself: the arms are held out while this is made, right over the sides of a skirt.)
        wide = .30 if limb is None else .085
        self.round([(at - .04, wide, wide), (at + rim, wide, wide)], paint, limb, soft=.001, melt=0, how="paint")

    def panel(self, rows, inside, out=.004, thick=.008, paint="cloth", melt=.003, back=False):
        """A piece of cloth lying on the round of `rows`, `out` metres outside it: a bib, a pocket, a lapel.
        inside(x, y) -> metres to its edge, below zero inside (both as arrays)."""
        lump = self.round(rows, paint)
        self.lumps.pop()
        base = lump.far

        def far(p):
            edge = inside(p[:, 0], p[:, 1])
            side = p[:, 2] if back else -p[:, 2]
            return np.maximum(np.maximum(np.abs(base(p) - out) - thick * .5, edge), -side - .0).astype(F)
        return self._lump("add", far, lump.low - .02, lump.high + .02, paint, None, melt)

    def _lying(self, places, out):
        """Places on the trunk made last, `out` metres over it, and which way each faces. A place is (x, y, back?),
        or (x, y, None, z) on the top of a shoulder."""
        points, outs = [], []
        for place in places:
            x, y, back = place[:3]
            n = np.array((0, 1, 0), F) if back is None else self.outward(x, y, back)
            points.append((np.array((x, y, place[3]), F) if back is None else self.front(x, y, 0, back)) + n * out)
            outs.append(n)
        return np.array(points, F), np.array(outs, F)

    def strap(self, places, thick, paint="cloth", out=.004, flat=.45, melt=.002):
        """A soft band of clay lying on the trunk made last: the collar of a jacket. Nothing thinner than two cells;
        for that there are band() and seam()."""
        points, _outs = self._lying(places, out)
        line = clay.curve(np.column_stack([points, np.full(len(points), thick, F)]), 5)
        middle = np.array((0, .52, 0), F)
        away = (line[1:, :3] + line[:-1, :3]) / 2 - middle
        away[:, 1] = np.where(np.abs(away[:, 1]) > .07, away[:, 1], 0)
        return self.chain(line, paint, melt, "add", flat, away)

    def band(self, places, wide, thick=.0035, paint="trim", out=.003, per=3):
        """A sharp flat band lying on the trunk made last: braces, a zip. wide and thick are half of what they are."""
        points, outs = self._lying(places, out)
        self.ribbon(points, outs, wide, thick, paint, per)

    def seam(self, places, thick=.0035, paint="trim", out=.001, sides=5):
        """A thin sharp cord lying on the trunk made last: the edge of a pocket."""
        self.tube(self._lying(places, out)[0], thick, paint, None, sides, 3)

    def front(self, x, y, out=0.0, back=False):
        """A place on the front (or the back) of the trunk that was made last."""
        w, d, b = (np.interp(y, self.rows[:, 0], self.rows[:, k]) for k in (1, 2, 3))
        z = d * np.sqrt(max(0.0, 1 - (x / w) ** 2)) + out
        return np.array((x, y, b + z if back else b - z), F)

    def outward(self, x, y, back=False):
        """Which way the cloth faces there."""
        e = .004
        a = self.front(x + e, y, 0, back) - self.front(x - e, y, 0, back)
        b = self.front(x, y + e, 0, back) - self.front(x, y - e, 0, back)
        n = np.cross(a, b)
        n /= np.linalg.norm(n)
        return n if (n[2] > 0) == back else -n

    def patch(self, x, y, size, paint, how="add", back=False, melt=.003, sink=0.0, tilt=0.0):
        """A flat egg on the front of the trunk: (half width, thickness, half height)."""
        out = self.outward(x, y, back)
        turn = facing(out)
        if tilt:
            c, s = np.cos(np.radians(tilt)), np.sin(np.radians(tilt))
            turn = turn @ np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], F)
        return self.ball(self.front(x, y, -sink, back), size, paint, None, melt, turn, how)

    def button(self, x, y, size=.0085, paint="trim", out=.001, back=False):
        self.bead(self.front(x, y, out, back), (size, size * .5, size), paint, None, facing(self.outward(x, y, back)), 7)

    def collar(self, y=.603, wide=.050, thick=.010, paint="trim", z=.006, tip=0.0):
        """The round edge at the neck."""
        self.ring((0, y, z), wide, thick, paint, None, .004, (tip, 0, 0))

    def feet(self, make):
        """Calls make(foot, side) for both feet; a foot is a limb that begins at the ankle, its toes toward -z; the ground is at y = -.05."""
        for side in ("_l", "_r"):
            one = Limb(self, "foot" + side)
            a = np.radians(-7.0 * one.side)
            c, s = np.cos(a), np.sin(a)
            one.turn = one.turn @ np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], F)
            make(one, one.side)


# ------------------------------------------------------------ one piece

def _hollow(m, hem, wide, long, paint="inside", thick=.018, deep=.94, folds=None):
    """The open space under a skirt. It goes only as far up as anybody can see, so that the cloth is thick
    everywhere: a thin wall would tear into holes when the model is made."""
    rows = [(hem - .03, wide - thick), (hem + .001, wide - thick), (hem + long * .24, wide * .80), (hem + long * .48, wide * .56), (hem + long * .62, wide * .20)]
    m.round([(y, w, w * deep) for y, w in rows], None, folds=folds, soft=.004, melt=.002, how="cut")
    m.round([(y, w + .0035, w * deep + .0035) for y, w in rows], paint, folds=folds, soft=.002, melt=0, how="paint")
    m.round([(hem - .05, .4, .4), (hem + .0025, .4, .4)], paint, soft=.001, melt=0, how="paint")


def _petals(m, n, y, start, long, down, wide, thick, paint, turn=0.0, melt=.003, deep=.95):
    """A layer of n round petals: they begin `start` metres from the middle at the height y, are `long`
    and hang `down` degrees below level."""
    for i in range(n):
        a = (i + turn) / n * 2 * np.pi
        out, up = np.array((np.sin(a), 0, -np.cos(a) * deep), F), np.array((0, 1, 0), F)
        c, s = np.cos(np.radians(down)), np.sin(np.radians(down))
        along, lift = out * c - up * s, out * s + up * c
        at = out * start + up * y + along * (long / 2)
        m.ball(at, (wide, thick, long / 2), paint, None, melt, np.stack([np.cross(lift, along), lift, along], 1).astype(F))


def _skirt(m, top, hem, wide, folds, paint="cloth", waist=.092, hollow="inside", deep=.94, thick=.018, bell=.45, edge=None):
    """A skirt from the height `top` down to `hem`, `wide` at the hem, open below."""
    n, much = folds
    long = top - hem
    rows = [(hem, wide, wide * deep), (hem + long * .33, waist + (wide - waist) * (.70 + .06 * bell), (waist + (wide - waist) * (.70 + .06 * bell)) * deep),
            (hem + long * .67, waist + (wide - waist) * (.36 + .10 * bell), (waist + (wide - waist) * (.36 + .10 * bell)) * deep), (top, waist, waist * .90)]
    m.round(rows, paint, folds=(n, much, top - .02, hem), soft=.005, melt=.008)
    if edge:
        _edge(m, rows, hem, hem + edge, folds=(n, much, top - .02, hem))
    if hollow:
        _hollow(m, hem, wide, long, hollow, thick, deep, (n, much, top - .02, hem))


def _edge(m, rows, low, high, paint="trim", out=.0030, folds=None, limb=None):
    """A band sewn on a hem or round a sleeve, between the heights `low` and `high` of a round of `rows`. It is a little
    thicker than the cloth: a stripe that is only painted loses its corners when the model is thinned out."""
    rows = m._even(rows)
    at = [low, (low + high) / 2, high]
    m.round([(y, np.interp(y, rows[:, 0], rows[:, 1]) + out, np.interp(y, rows[:, 0], rows[:, 2]) + out, np.interp(y, rows[:, 0], rows[:, 3])) for y in at],
            paint, limb, folds, soft=.004, melt=.001)


BODICE = [(.455, .090, .080, .002), (.500, .094, .084, .002), (.545, .101, .088, .002), (.580, .094, .078, .004), (.604, .064, .058, .006), (.616, .050, .048, .006)]


def _puffs(m, wide=.056, long=.052, cuff="trim", n=9):
    """Two puff sleeves with a tight cuff."""
    def arm(a, s):
        a_rows = [(.036, .026, .028), (.018, .048, .050), (-.012, wide, wide + .001), (-long + .012, wide * .93, wide * .95), (-long, .040, .040)]
        m.round(a_rows, "cloth", a, (n, .0045, .03, -.03, .4 * s), melt=.010)
        a.ring((0, -long - .003, 0), .0365, .0085, cuff, melt=.003)
        m.mouth(a, -long - .010)
    m.limbs("arm", arm)


def _lobes(m, paint="trim", big=1.0, y=.594):
    """A round collar: two soft lobes in front, and round the back of the neck."""
    for s in (-1, 1):
        m.rope([(.006 * s, y + .008, -.066), (.030 * s, y - .002 * big, -.074), (.060 * s, y + .004, -.052), (.066 * s, y + .012, -.012), (.048 * s, y + .016, .040), (0, y + .017, .058)],
               [.0165 * big, .0255 * big, .0240 * big, .0190 * big, .0165 * big, .0160 * big], paint, None, .003, per=4, flat=((0, .80, -.45), .42))


def dress():
    """Her own dress: puff sleeves, a round collar, two buttons, a belt, a full skirt with a lace hem."""
    m = Wear("wear_dress", tris=2500, skirt=(.462, .345), petticoat=WHITE)
    m.round(BODICE)
    _puffs(m)
    _skirt(m, .470, .286, .200, (11, .0085), hollow=None)
    # The lace: a ruffle that looks out from under the hem, and the white petticoat inside it.
    m.round([(.258, .209, .197), (.275, .202, .190), (.300, .186, .175)], "trim", folds=(22, .0055, .30, .262), soft=.004, melt=.002)
    _hollow(m, .258, .207, .21, "petticoat")
    m.round([(.462, .097, .087, .002), (.480, .0965, .0865, .002), (.496, .097, .087, .002)], "trim", soft=.006, melt=.002)
    m.rows = m._even(BODICE)
    _lobes(m, big=1.32, y=.589)
    for y in (.544, .514):
        m.button(0, y, .0098)
    return m


# ------------------------------------------------------------ small things that hang from a garment (they have a place of their own)

def bow():
    """The big bow on her back. It looks toward +z."""
    m = Wear("wear_bow", tris=520, cell=.0075, worn=False, crease=.008)
    for s in (-1, 1):
        m.rope([(.004 * s, 0, .010), (.040 * s, .024, .018), (.082 * s, .030, .012), (.088 * s, .000, .008), (.074 * s, -.026, .012), (.036 * s, -.016, .018), (.004 * s, 0, .010)],
               [.012, .0165, .0190, .0175, .0170, .0150, .012], "trim", None, .004, per=4, flat=((0, 0, 1), .85))
        m.ball((.050 * s, .003, .010), (.030, .020, .010), "trim", melt=.004)
    m.ball((0, .001, .020), (.0190, .0215, .0165), "trim", melt=.003)
    return m


def ribbon():
    """One end of the bow, for her right side."""
    m = Wear("wear_ribbon", tris=220, cell=.0065, worn=False, crease=.008)
    m.rope([(0, .004, .004), (.018, -.045, .016), (.030, -.102, .018), (.050, -.165, .016)], [.0110, .0165, .0205, .0235], "trim", None, .003, per=5, flat=((.10, .10, 1), .34))
    # Its end is cut like a swallow's tail.
    m.rope([(.060, -.203, .016), (.0455, -.158, .016)], [.0155, .0010], None, None, .002, "cut", 3)
    return m


# ------------------------------------------------------------ feet

def socks(name="wear_socks", top=-.058, stripes=((-.0745, .0085),), tris=700):
    """Socks up to the height `top`, measured from the knee; a stripe is (its middle, half its width)."""
    m = Wear(name, tris=tris, cell=.0078)

    def shin(a, s):
        high = [(top, .0400, .0410, .003), (top - .007, .0420, .0430, .003), (top - .022, .0415, .0425, .004)] if top > -.05 else [(top, .0375, .0385, .003), (top - .006, .0395, .0405, .003), (top - .016, .0390, .0400, .003)]
        m.round(high + [(-.100, .0335, .0345, .003), (-.130, .0325, .0345, .002)], "cloth", a, melt=.010)
        for y, half in stripes:
            m.round([(y - half, .05, .05), (y + half, .05, .05)], "trim", a, soft=.001, melt=0, how="paint")

    def foot(a, s):
        a.ball((0, -.018, .008), (.0305, .0310, .0330), "cloth", melt=.014)
        a.rope([(0, -.020, 0), (0, -.028, -.040), (.002 * s, -.031, -.066)], [.0270, .0245, .0190], "cloth", melt=.012)
    m.limbs("shin", shin)
    m.feet(foot)
    return m


def _sole(a, s, paint, wide=1.0, thick=.011, long=1.0, y=-.046, out=0.0, melt=.003):
    """A sole in the shape of a foot, lying on the ground."""
    def far(p):
        q = (p - a.at) @ a.turn
        z = np.clip(q[:, 2] / long, -.082, .040)
        # Half as wide as this at each length: the heel, the waist, the ball of the foot, the toes.
        half = np.interp(z, (-.082, -.068, -.045, -.012, .015, .032, .040), (.012, .0265, .0345, .0290, .0265, .0225, .012)) * wide + out
        middle = np.interp(z, (-.082, -.03, .04), (-.005 * s, -.001 * s, 0))
        side = np.sqrt(np.maximum(np.abs(q[:, 0] - middle) - half + .012, 0) ** 2 + ((q[:, 2] / long - z) * 1.0) ** 2) - .012
        up = np.abs(q[:, 1] - y) - thick * .5
        return (np.sqrt(np.maximum(side + .003, 0) ** 2 + np.maximum(up + .003, 0) ** 2) + np.minimum(np.maximum(side, up) + .003, 0) - .003).astype(F)
    box = np.array([(x, h, z) for x in (-.05, .05) for h in (y - .02, y + .02) for z in (-.12, .06)], F) @ a.turn.T + a.at
    a.model.shape(far, box.min(axis=0), box.max(axis=0), paint, None, melt)


def strap_shoes():
    """Her round black shoes with a strap over the foot."""
    m = Wear("wear_strap_shoes", tris=1000, cell=.0070, sole=TRIM, button=YELLOW)

    def foot(a, s):
        _sole(a, s, "sole", 1.10, .012, 1.08)
        a.ball((0, -.0265, -.044), (.0355, .0225, .0405), "cloth", melt=.010)
        a.ball((0, -.0230, .010), (.0320, .0270, .0335), "cloth", melt=.018)
        a.rope([(-.024, -.0285, .010), (-.0300, -.030, -.026)], [.0105, .0100], "cloth", melt=.010)
        a.rope([(.024, -.0285, .010), (.0300, -.030, -.026)], [.0105, .0100], "cloth", melt=.010)
        # Open over the instep, where the white sock shows, and one strap across.
        a.ball((0, .006, -.012), (.0235, .0330, .0330), None, melt=.003, how="cut")
        a.ribbon([(-.0325, -.026, -.016), (-.0290, -.002, -.0175), (0, .0165, -.0190), (.0290, -.002, -.0175), (.0325, -.026, -.016)],
                 [(-1, .1, 0), (-.8, .6, -.1), (0, .95, -.3), (.8, .6, -.1), (1, .1, 0)], .0080, .0034, "cloth")
        a.bead((.0325 * s, -.0030, -.020), (.0065, .0078, .0078), "button", sides=7)
    m.feet(foot)
    return m


def sneakers():
    """Fat soft sneakers: a white toe and sole, laces, a tongue and a pad at the ankle."""
    m = Wear("wear_sneakers", tris=1400, cell=.0066, sole=WHITE)

    def foot(a, s):
        _sole(a, s, "sole", 1.20, .019, 1.13, y=-.0415)
        a.ball((0, -.020, -.030), (.0355, .0260, .0480), "cloth", melt=.012)
        a.ball((0, -.0130, .010), (.0335, .0330, .0340), "cloth", melt=.018)
        a.ring((0, .0145, .006), .0290, .0085, "cloth", melt=.006, turn=(8, 0, 0))
        # The toe cap, and a patch at the heel.
        a.ball((0, -.0330, -.071), (.0320, .0170, .0215), "sole", melt=.003)
        a.ball((0, -.0270, .0400), (.0185, .0170, .0075), "trim", melt=.002)
        # The tongue, and two big laces across it.
        a.rope([(0, .0065, -.052), (0, .0175, -.036), (0, .0350, -.026)], [.0165, .0180, .0160], "trim", melt=.003, flat=((0, .75, -.65), .45))
        for z, y, w in ((-.0500, .0145, .0190), (-.0355, .0285, .0195)):
            a.ribbon([(-w, y - .0120, z + .004), (-w * .6, y - .0010, z), (0, y + .0020, z - .001), (w * .6, y - .0010, z), (w, y - .0120, z + .004)],
                     [(-.8, .5, -.2), (-.4, .8, -.5), (0, .8, -.6), (.4, .8, -.5), (.8, .5, -.2)], .0052, .0034, "sole", 2)
        # A stripe on each side.
        for x in (-1, 1):
            a.ribbon([(.0355 * x, -.030, -.006), (.0368 * x, -.017, -.016), (.0320 * x, -.0015, -.026)], [(x, .1, 0), (x, .2, 0), (x, .6, 0)], .0062, .0030, "trim", 2)
    m.feet(foot)
    return m


# ------------------------------------------------------------ shirts

SHIRT = [(.385, .113, .099, .000), (.430, .106, .094, .000), (.490, .101, .090, .001), (.545, .105, .091, .002), (.580, .097, .080, .004), (.604, .066, .059, .006), (.616, .052, .050, .006)]


def _hem(m, rows, paint="inside", rim=.0035):
    """The open lower end of a shirt."""
    m.mouth(None, rows[0][0], paint, rim)
    m.rows = m._even(rows)


SHORT_SLEEVE = [(.034, .022, .027), (.014, .0420, .0460), (-.020, .0470, .0495), (-.055, .0500, .0520), (-.080, .0520, .0535)]
LONG_SLEEVE = [(.034, .022, .027), (.014, .0420, .0460), (-.030, .0465, .0485), (-.080, .0455, .0465), (-.115, .0430, .0440), (-.160, .0425, .0435), (-.204, .0385, .0395)]


def _sleeves(m, rows, paint="cloth", cuff=None, trim=.012, folds=None):
    """Two sleeves; `cuff` = (paint, how tight, how long) for a ribbed one, None for an open end."""
    end = rows[-1][0]

    def arm(a, s):
        m.round(rows, paint, a, folds, melt=.014)
        if cuff:
            m.round([(end - cuff[2], cuff[1], cuff[1] + .001), (end + .002, cuff[1] + .0025, cuff[1] + .0035)], cuff[0], a, soft=.004, melt=.004)
            m.mouth(a, end - cuff[2])
        else:
            if trim:
                m.round([(end - .01, .08, .08), (end + trim, .08, .08)], "trim", a, soft=.001, melt=0, how="paint")
            m.mouth(a, end)
    m.limbs("arm", arm)


def tee():
    """A T-shirt: wide short sleeves and an edge at the neck."""
    m = Wear("wear_tee", tris=1300)
    m.round(SHIRT)
    _sleeves(m, SHORT_SLEEVE)
    _hem(m, SHIRT)
    m.collar(.6075, .0500, .0098)
    return m


def long_shirt():
    m = Wear("wear_long", tris=1500)
    m.round(SHIRT)
    _sleeves(m, LONG_SLEEVE, cuff=("trim", .0350, .016))
    _hem(m, SHIRT)
    m.collar(.6075, .0500, .0098)
    return m


def polo():
    """A shirt with a pointed collar, buttons down the front and turned-up short sleeves."""
    m = Wear("wear_polo", tris=1700, cell=.0082)
    m.round(SHIRT)
    _sleeves(m, SHORT_SLEEVE, trim=0)

    def cuff(a, s):
        m.round([(-.080, .0580, .0590), (-.060, .0565, .0575)], "trim", a, soft=.004, melt=.001)
        m.mouth(a, -.080)
    m.limbs("arm", cuff)
    _hem(m, SHIRT)
    # The edge that the buttons are on.
    m.panel(SHIRT, lambda x, y: np.maximum(np.abs(x) - .0115, y - .60), .002, .006, "cloth")
    _points(m)
    for y in (.560, .515, .470, .425):
        m.button(0, y, .0075, out=.005)
    return m


def _points(m, paint="trim", y=.603, out=1.0):
    """A shirt collar: it stands round the neck and folds into two points in front."""
    m.ring((0, y + .004, .006), .0510, .0095, paint, None, .004)
    for s in (-1, 1):
        m.rope([(.050 * s, y + .008, .030), (.060 * s, y + .003, -.012), (.046 * s, y - .005, -.052 * out), (.034 * s, y - .036, -.0815 * out)], [.0125, .0180, .0215, .0030], paint, None, .003, per=5, flat=((.25 * s, .72, -.65), .40))


HOODIE = [(.380, .115, .101, .000), (.420, .116, .103, .000), (.480, .109, .097, .001), (.545, .110, .096, .002), (.584, .100, .084, .004), (.608, .072, .064, .006), (.622, .058, .056, .006)]


def _hood(m, paint="cloth", lining="trim", big=1.0, y=.600):
    """A hood lying on the shoulders: a soft bag behind the neck, its edge coming round to the front."""
    m.ball((0, y + .006, .070), (.094 * big, .052 * big, .052 * big), paint, melt=.016)
    m.rope([(-.018, y - .010, -.076), (-.062, y + .008, -.052), (-.088, y + .024, .012), (-.066, y + .040, .074), (0, y + .046, .096), (.066, y + .040, .074), (.088, y + .024, .012), (.062, y + .008, -.052), (.018, y - .010, -.076)],
           [.0120, .0200, .0235, .0250, .0255, .0250, .0235, .0200, .0120], paint, None, .010, per=4)
    m.ball((0, y + .058, .040), (.058, .034, .046), None, melt=.006, how="cut")
    m.ball((0, y + .056, .040), (.064, .042, .052), lining, melt=0, how="paint")


def hoodie():
    """A soft hooded shirt: a hood at the back, a big pocket, strings, ribbed cuffs and hem."""
    m = Wear("wear_hoodie", tris=2100, cell=.0088)
    m.round(HOODIE)
    _sleeves(m, [(.038, .026, .029), (.016, .050, .052), (-.030, .0530, .0540), (-.080, .0510, .0520), (-.115, .0485, .0495), (-.160, .0480, .0490), (-.200, .0440, .0450)], cuff=("trim", .0360, .018))
    m.round([(.372, .1045, .0915), (.398, .1075, .0945)], "trim", soft=.006, melt=.004)
    m.mouth(None, .371)
    m.rows = m._even(HOODIE)
    # The pocket the hands go into from both sides.
    m.panel(HOODIE, lambda x, y: np.maximum(np.maximum(np.abs(x) - .066, np.abs(y - .438) - .030), (np.abs(x) * .75 + (y - .438) * .66) - .054), .004, .010, "cloth", melt=.002)
    _hood(m)
    return m


def string():
    """One string of a hood with a knot at its end, for her right side."""
    m = Wear("wear_string", tris=140, cell=.0060, worn=False, crease=0)
    m.rope([(0, .004, 0), (.002, -.030, -.004), (0, -.062, -.002)], [.0052, .0052, .0052], "trim", None, .002, per=3)
    m.ball((0, -.068, -.002), (.0088, .0105, .0088), "trim", melt=.004)
    return m


def blouse():
    """The upper half of her dress: puff sleeves, a round collar and buttons."""
    m = Wear("wear_blouse", tris=1700)
    m.round(SHIRT)
    _puffs(m)
    _hem(m, SHIRT)
    _lobes(m)
    for y in (.553, .512, .471, .430):
        m.button(0, y, .0085)
    return m


SWEATER = [(.378, .114, .101, .000), (.412, .119, .106, .000), (.480, .111, .099, .001), (.545, .112, .098, .002), (.584, .102, .086, .004), (.610, .074, .067, .006), (.622, .058, .056, .006)]


def sweater():
    """A thick knitted jumper with a rolled collar."""
    m = Wear("wear_sweater", tris=1700, cell=.0090)
    m.round(SWEATER)
    _sleeves(m, [(.038, .026, .029), (.016, .052, .054), (-.030, .0555, .0565), (-.080, .0540, .0550), (-.115, .0520, .0530), (-.160, .0520, .0530), (-.196, .0480, .0490)], cuff=("trim", .0385, .021))
    m.round([(.370, .1050, .0925), (.399, .1085, .0960)], "trim", soft=.007, melt=.004)
    m.mouth(None, .371)
    m.ring((0, .617, .006), .0535, .0175, "trim", None, .004)
    m.rows = m._even(SWEATER)
    return m


TANK = [(.385, .110, .096, .000), (.430, .103, .091, .000), (.490, .097, .086, .001), (.545, .098, .086, .002), (.578, .084, .072, .004), (.600, .062, .058, .006), (.612, .052, .050, .006)]


def tank():
    """A sleeveless top for hot days and for sports."""
    m = Wear("wear_tank", tris=1000)
    m.round(TANK)
    _hem(m, TANK)
    # The arms come out of wide round holes with an edge; between them and the neck there are two straps.
    for s in (-1, 1):
        m.ball((.133 * s, .566, .002), (.058, .056, .070), None, .003, how="cut")
        m.ball((.133 * s, .566, .002), (.066, .064, .078), "trim", 0, how="paint")
    m.ball((0, .620, -.018), (.044, .046, .062), None, melt=.004, how="cut")
    m.ball((0, .620, -.018), (.052, .054, .070), "trim", melt=0, how="paint")
    return m


def tunic():
    """A long loose shirt that swings: short bell sleeves, a yoke and a hem of another colour."""
    m = Wear("wear_tunic", tris=1900, skirt=(.462, .36))
    rows = [(.292, .166, .152, 0), (.350, .148, .135, 0), (.420, .125, .113, 0), (.490, .110, .098, .001), (.545, .106, .092, .002), (.580, .097, .080, .004), (.604, .066, .059, .006), (.616, .052, .050, .006)]
    m.round(rows, folds=(9, .0065, .47, .30))
    _edge(m, rows, .292, .314, folds=(9, .0065, .47, .30))
    _hollow(m, .292, .166, .17, deep=.915, folds=(9, .0065, .47, .30))
    bell = [(.034, .022, .027), (.014, .0420, .0465), (-.020, .0480, .0500), (-.060, .0565, .0580), (-.090, .0630, .0640)]
    _sleeves(m, bell, trim=0)
    m.limbs("arm", lambda a, s: (_edge(m, bell, -.090, -.074, limb=a), m.mouth(a, -.090)))
    m.rows = m._even(rows)
    m.collar(.6075, .0500, .0098)
    m.panel(rows, lambda x, y: np.maximum(np.abs(x) - .010, np.maximum(y - .60, .535 - y)), .002, .006, "trim")
    for y in (.585, .562, .541):
        m.button(0, y, .0065, "cloth", out=.005)
    return m


# ------------------------------------------------------------ trousers and skirts

HIPS = [(.314, .070, .050, .002), (.332, .098, .073, .002), (.358, .105, .085, .002), (.386, .104, .089, .002), (.415, .101, .087, .001), (.445, .095, .083, .001), (.468, .092, .081, .001)]
SHORT_LEG = [(.050, .040, .046), (.020, .056, .062), (-.020, .0610, .0650), (-.070, .0625, .0650), (-.116, .0655, .0675)]
LONG_LEG = [(.050, .040, .046), (.020, .056, .062), (-.020, .0605, .0640), (-.070, .0570, .0595), (-.130, .0515, .0540), (-.190, .0490, .0520), (-.240, .0500, .0535)]


def _trousers(m, rows, hips=HIPS, band="cloth", turned=None, melt=.022):
    """The hips and two legs. turned = (paint, how much thicker, how high): the ends are rolled up."""
    m.round(hips, melt=.03)
    m.ball((0, .326, .004), (.060, .054, .074), "cloth", melt=.03)
    end = rows[-1][0]

    def leg(a, s):
        m.round([(y, w, d, .002) for y, w, d in rows], "cloth", a, melt=melt)
        if turned:
            m.round([(end - .002, rows[-1][1] + turned[1], rows[-1][2] + turned[1], .002), (end + turned[2], rows[-1][1] + turned[1] - .001, rows[-1][2] + turned[1] - .001, .002)], turned[0], a, soft=.005, melt=.001)
        m.mouth(a, end - (.002 if turned else 0))
    m.limbs("leg", leg)
    if band:
        m.round([(.448, .0965, .0850, .001), (.470, .0945, .0835, .001)], band, soft=.005, melt=.001)
    m.rows = m._even(hips)


def _pockets(m, rows, paint="trim"):
    """The edges of two pockets, and a seam down the front."""
    for s in (-1, 1):
        m.seam([(.050 * s, .443, False), (.066 * s, .420, False), (.093 * s, .408, False)], .0036, paint)


def shorts():
    m = Wear("wear_shorts", tris=1200, cell=.0088)
    _trousers(m, SHORT_LEG)
    _pockets(m, HIPS)
    return m


def trousers():
    m = Wear("wear_trousers", tris=1500, cell=.0088)
    _trousers(m, LONG_LEG)
    _pockets(m, HIPS)
    return m


def rolled():
    """Jeans rolled up below the knee."""
    m = Wear("wear_rolled", tris=1600, cell=.0085)
    _trousers(m, LONG_LEG[:5] + [(-.196, .0500, .0530)], turned=("trim", .0065, .022))
    _pockets(m, HIPS)
    return m


def leggings(name="wear_leggings", feet=False):
    """Tight and thin: they go under tunics and skirts."""
    m = Wear(name, tris=1300 if feet else 1100, cell=.0085, crease=0)
    m.round([(.335, .099, .082, .003), (.395, .092, .079, .001), (.440, .087, .076, 0), (.462, .0865, .0755, 0)], melt=.02)
    m.ball((0, .324, .004), (.060, .050, .072), "cloth", melt=.014)

    def leg(a, s):
        m.round([(.045, .044, .050, .003), (.0, .0565, .0580, .003), (-.065, .0525, .0530, 0), (-.130, .0455, .0470, 0), (-.152, .0435, .0455, .003), (-.178, .0410, .0415, .0055), (-.200, .0375, .0385, .0055), (-.225, .0335, .0345, .004), (-.250, .0315, .0325, .003)], "cloth", a, melt=.02)
        if not feet:
            m.round([(-.26, .06, .06), (-.234, .06, .06)], "trim", a, soft=.001, melt=0, how="paint")
    m.limbs("leg", leg)
    if feet:
        def foot(a, s):
            a.ball((0, -.018, .008), (.0305, .0310, .0330), "cloth", melt=.014)
            a.rope([(0, -.020, 0), (0, -.028, -.040), (.002 * s, -.031, -.066)], [.0270, .0245, .0190], "cloth", melt=.012)
        m.feet(foot)
    return m


def skirt():
    """A skirt of its own with deep folds."""
    m = Wear("wear_skirt", tris=1700, skirt=(.462, .345))
    _skirt(m, .470, .288, .186, (12, .0115))
    m.round([(.452, .1000, .0890), (.476, .0975, .0865)], "trim", soft=.006, melt=.001)
    return m


def tutu():
    """Three layers of net like the petals of a flower."""
    m = Wear("wear_tutu", tris=2600, cell=.0084, skirt=(.462, .40), second=("f7bccb", "dd8fa4"))
    _petals(m, 9, .462, .030, .196, 18, .068, .0172, "cloth", melt=.006)
    _petals(m, 10, .450, .030, .194, 33, .062, .0172, "second", .5, melt=.006)
    _petals(m, 9, .438, .034, .172, 48, .060, .0172, "cloth", .25, melt=.006)
    m.round([(.335, .100, .084, .003), (.372, .102, .090), (.440, .100, .090)], "cloth", soft=.01, melt=.01)
    m.round([(.448, .0985, .0880), (.474, .0965, .0860)], "trim", soft=.006, melt=.001)
    # Under them the pants of a dancer.
    m.ball((0, .322, .004), (.066, .052, .080), "cloth", melt=.016)
    m.limbs("leg", lambda a, s: m.round([(.040, .052, .058, .003), (.0, .0635, .0655, .003), (-.034, .0630, .0650, .002)], "cloth", a, melt=.016))
    return m


# ------------------------------------------------------------ one piece over a shirt

def _bib(m, rows, low, high, wide, paint="cloth", out=.002, thick=.018, pocket=True):
    """The front of dungarees or a pinafore, with straps over the shoulders that cross on the back."""
    middle, half = (low + high) / 2, (high - low) / 2
    m.panel(rows, lambda x, y: box(0, middle, 1, half, .012)(np.maximum(np.abs(x) - (wide - .010 * (y - low) / (high - low)) + 1, 0), y), out, thick, paint, melt=.002)
    if pocket:
        m.panel(rows, box(0, middle + .004, .030, .021, .009), .0110, .009, paint, melt=.001)
        m.seam([(-.028, middle + .0215, False), (0, middle + .0215, False), (.028, middle + .0215, False)], .0036, "trim", .0160)
    for s in (-1, 1):
        m.band([((wide - .016) * s, high - .012, False), (.050 * s, high + .012, False), (.058 * s, .598, False), (.060 * s, .6135, None, .000), (.056 * s, .600, True), (.040 * s, .565, True), (.012 * s, .515, True), (-.022 * s, .468, True)],
                .0115, .0042, paint, .0050)
        m.button((wide - .016) * s, high - .013, .0105, "button", .0120)


def pinafore():
    """A dress without sleeves over a shirt: a bib with two big buttons, crossed straps, a pocket on the skirt."""
    m = Wear("wear_pinafore", tris=2300, skirt=(.462, .345), button=YELLOW)
    m.round([(.440, .108, .098, 0), (.480, .1065, .0965, 0)], "cloth", soft=.006, melt=.004)
    m.rows = m._even(SHIRT)
    _skirt(m, .470, .288, .190, (10, .0095), waist=.100)
    m.rows = m._even(SHIRT)
    _bib(m, SHIRT, .470, .562, .062, pocket=False)
    m.round([(.4500, .1165, .1070, 0), (.4745, .1150, .1055, 0)], "trim", soft=.007, melt=.001)
    # A pocket for a found acorn, a little to her right.
    for how, size, paint in (("add", (.030, .028, .0085), "cloth"), ("add", (.031, .0065, .0095), "trim")):
        out = np.array((.42, .42, -.80), F)
        turn = facing(out / np.linalg.norm(out)) @ clay.turned((-90, 0, 0))
        at = np.array((.072, .372 if paint == "cloth" else .3985, -.1255 if paint == "cloth" else -.1090), F)
        m.slab(at, np.array(size) * 2, paint, None, .001, turn, .010 if paint == "cloth" else .004, how)
    return m


DUNGAREE_HIPS = [(.312, .074, .054, .002), (.332, .104, .080, .002), (.360, .111, .093, .002), (.388, .111, .097, .002), (.415, .109, .096, .001), (.448, .1065, .095, .001), (.472, .1065, .0955, .001)]
WIDE_LEG = [(.050, .044, .050), (.020, .060, .066), (-.020, .0660, .0700), (-.070, .0640, .0670), (-.130, .0590, .0620), (-.196, .0560, .0590)]


def dungarees(name="wear_dungarees", rows=None, turned=("trim", .0065, .022), tris=1600):
    """Wide and soft, with a bib, a big pocket for treasures and turned-up legs."""
    m = Wear(name, tris=tris, cell=.0086, button=YELLOW)
    _trousers(m, rows or WIDE_LEG, DUNGAREE_HIPS, band=None, turned=turned)
    m.rows = m._even(SHIRT)
    _bib(m, SHIRT, .455, .566, .066)
    # The back goes a little higher in the middle.
    m.panel(SHIRT, box(0, .474, .052, .026, .014), .0040, .011, "cloth", melt=.004, back=True)
    m.rows = m._even(DUNGAREE_HIPS)
    for s in (-1, 1):
        m.button(.098 * s, .447, .0088, "button")
        m.seam([(.050 * s, .430, False), (.068 * s, .408, False), (.097 * s, .398, False)], .0036, "trim")
        # Two pockets behind.
        m.panel(DUNGAREE_HIPS, box(.050 * s, .392, .026, .026, .010), .0035, .008, "cloth", melt=.001, back=True)
        m.seam([(.026 * s, .4150, True), (.050 * s, .4150, True), (.074 * s, .4150, True)], .0034, "trim", .0075)
    return m


def braces():
    """Shorts with braces that cross on the back."""
    m = Wear("wear_braces", tris=1800, cell=.0086, button=YELLOW)
    _trousers(m, SHORT_LEG)
    _pockets(m, HIPS)
    m.rows = m._even(SHIRT)
    for s in (-1, 1):
        m.band([(.050 * s, .458, False), (.053 * s, .520, False), (.055 * s, .575, False), (.058 * s, .600, False), (.059 * s, .6135, None, .000), (.054 * s, .598, True), (.036 * s, .555, True), (.008 * s, .505, True), (-.036 * s, .456, True)],
               .0105, .0040, "trim", .0040)
        for x, back in ((.050, False), (-.036, True)):
            m.button(x * s, .461, .0100, "button", .0075, back=back)
    return m


def gown():
    """A ball gown: a fitted top, little puffs on the shoulders, a very full skirt and a scalloped layer over it."""
    m = Wear("wear_gown", tris=2900, cell=.0112, skirt=(.462, .330), gem=YELLOW)
    rows = [(.462, .088, .078, .002), (.500, .0915, .0815, .002), (.545, .0985, .0865, .002), (.578, .088, .074, .004), (.598, .062, .057, .006), (.606, .052, .050, .006)]
    m.round(rows)
    # Two layers of big petals on top, and the skirt itself in deep folds down to the ankles.
    long = .468 - .088
    full = [(.088, .238, .224), (.088 + long * .33, .206, .194), (.088 + long * .60, .166, .156), (.088 + long * .84, .110, .102), (.468, .086, .077)]
    m.round(full, "cloth", folds=(11, .0135, .44, .10), soft=.005, melt=.001)
    _edge(m, full, .088, .112, folds=(11, .0135, .44, .10))
    _hollow(m, .088, .238, long, thick=.020, folds=(11, .0135, .44, .10))
    _petals(m, 7, .478, .074, .238, 60, .078, .0218, "trim", .5)
    _petals(m, 7, .482, .078, .160, 58, .062, .0218, "trim")

    def arm(a, s):
        m.round([(.034, .024, .027), (.014, .046, .048), (-.014, .0540, .0550), (-.036, .0480, .0490), (-.044, .039, .040)], "cloth", a, (8, .0045, .03, -.02, .4 * s), melt=.010)
        a.ring((0, -.045, 0), .0365, .0075, "trim", melt=.002)
        m.mouth(a, -.052)
    m.limbs("arm", arm)
    m.round([(.452, .1000, .0900, .002), (.470, .0965, .0865, .002), (.484, .0960, .0855, .002)], "trim", soft=.005, melt=.002)
    m.rows = m._even(rows)
    # A soft edge round the neck, and a jewel on the belt and at the neck.
    m.rope([(-.060, .600, -.020), (-.040, .588, -.066), (0, .579, -.081), (.040, .588, -.066), (.060, .600, -.020), (.046, .612, .040), (0, .616, .060), (-.046, .612, .040), (-.060, .600, -.020)], .0125, "trim", None, .003, per=4)
    m.bead(m.front(0, .579, .010), (.0125, .0125, .0080), "gem", sides=8)
    m.bead(m.front(0, .468, .012), (.0165, .0140, .0080), "gem", sides=8)
    return m


def sundress():
    """For a hot day: two straps, a square neck, a wide skirt."""
    m = Wear("wear_sundress", tris=2100, skirt=(.462, .345), button=YELLOW)
    rows = [(.455, .090, .080, .002), (.500, .094, .084, .002), (.545, .0985, .0865, .002), (.562, .097, .084, .002)]
    m.round(rows, soft=.007)
    _skirt(m, .470, .300, .198, (12, .0105), edge=.022)
    m.rows = m._even(SHIRT)
    for s in (-1, 1):
        m.strap([(.052 * s, .548, False), (.054 * s, .580, False), (.056 * s, .598, False), (.057 * s, .607, None, .002), (.054 * s, .598, True), (.050 * s, .575, True), (.048 * s, .545, True)], .0130, "trim", -.001, .55)
    m.rows = m._even(rows)
    m.round([(.552, .1005, .0885, .002), (.568, .0985, .0860, .002)], "trim", soft=.005, melt=.001)
    m.round([(.462, .097, .087, .002), (.480, .0965, .0865, .002)], "trim", soft=.006, melt=.002)
    for y in (.535, .510):
        m.button(0, y, .0090, "button")
    return m


# ------------------------------------------------------------ a ninja

def _wrap(m, rows, low=.470):
    """The front of a ninja's jacket: one side over the other, with a broad edge, and a sash round the waist."""
    m.rows = m._even(rows)
    m.patch(0, .582, (.026, .012, .034), "third", melt=.002, sink=.004)
    m.strap([(-.046, .606, True), (-.058, .606, False), (-.034, .572, False), (.000, .535, False), (.044, low + .022, False), (.070, low, False)], .0135, "trim", .0040, .42)
    m.strap([(.046, .606, True), (.058, .606, False), (.034, .572, False), (.012, .550, False), (-.002, .540, False)], .0135, "trim", .0015, .42)
    m.rope([(-.046, .612, .036), (0, .617, .056), (.046, .612, .036)], .0135, "trim", None, .003, per=4)


def _sash(m, wide=.0985, deep=.088, y=.462):
    m.round([(y - .022, wide + .008, deep + .008, .001), (y - .008, wide + .010, deep + .010, .001), (y - .003, wide + .0055, deep + .0055, .001), (y + .004, wide + .010, deep + .010, .001), (y + .020, wide + .007, deep + .007, .001)], "trim", soft=.006, melt=.002)
    at = np.array((-.062, y - .002, -.080), F)
    m.ball(at, (.0185, .0190, .0135), "trim", melt=.002, turn=(0, 32, 0))


def _wound(m, limb, rows, times):
    """A strap wound round an arm or a leg, from its lower end up: smooth cloth and the edge of the strap going round it."""
    m.round(rows, "trim", limb, soft=.005, melt=.002)
    rows = m._even(rows)
    low, high = rows[0, 0] + .004, rows[-1, 0] - .003
    points, outs = [], []
    for t in np.linspace(0, 1, int(abs(times) * 8) + 1):
        y, a = low + (high - low) * t, times * t * 2 * np.pi
        w, d, b = (np.interp(y, rows[:, 0], rows[:, k]) for k in (1, 2, 3))
        points.append((np.sin(a) * (w + .001), y, b - np.cos(a) * (d + .001)))
        outs.append((np.sin(a), 0, -np.cos(a)))
    limb.ribbon(points, outs, .0036, .0022, "third", 1)


def ninja_dress():
    """A ninja girl's: a crossed front, short wide sleeves, a sash and a skirt cut open so that she can run."""
    m = Wear("wear_ninja_dress", tris=2300, skirt=(.462, .36), third=("6f688f", "4a4468"))
    m.round(BODICE)
    wide = [(.034, .022, .027), (.014, .0425, .046), (-.020, .0490, .0515), (-.066, .0600, .0615), (-.084, .0630, .0640)]
    m.limbs("arm", lambda a, s: (m.round(wide, "cloth", a, melt=.012), _edge(m, wide, -.084, -.069, limb=a), m.mouth(a, -.084)))
    _skirt(m, .470, .312, .164, (6, .0060), waist=.093, hollow=None, edge=.018)

    def slits(p):
        # Four cuts up from the hem, one at each corner.
        a = np.abs(np.arctan2(p[:, 0], -p[:, 2]))
        r = np.sqrt(p[:, 0] ** 2 + p[:, 2] ** 2)
        off = np.minimum(np.abs(a - .86), np.abs(a - 2.28)) * r
        return np.maximum(off - (.365 - p[:, 1]) * .28, .10 - r).astype(F)
    m._lump("cut", slits, np.array((-.2, .29, -.2), F), np.array((.2, .37, .2), F), None, None, .003)
    _hollow(m, .312, .164, .158, folds=(6, .0060, .45, .312))
    _wrap(m, BODICE)
    _sash(m)
    return m


def ninja_top():
    """A ninja boy's jacket: a crossed front, sleeves with straps wound round the wrists, a sash and a short tail."""
    m = Wear("wear_ninja_top", tris=2200, cell=.0086, third=("6f688f", "4a4468"))
    rows = [(.388, .124, .110, .000), (.425, .112, .099, .000), (.462, .1035, .092, .000), (.500, .103, .091, .001), (.545, .106, .092, .002), (.580, .098, .081, .004), (.604, .066, .059, .006), (.616, .052, .050, .006)]
    m.round(rows, folds=(8, .004, .455, .388))
    m.mouth(None, .388)
    _sleeves(m, [(.034, .022, .027), (.014, .0430, .0470), (-.030, .0490, .0510), (-.080, .0505, .0515), (-.120, .0510, .0520), (-.146, .0460, .0470), (-.158, .0380, .0390), (-.206, .0345, .0355)], trim=0)
    m.limbs("arm", lambda a, s: _wound(m, a, [(-.206, .0355, .0365), (-.156, .0400, .0410)], 2.4 * s))
    _wrap(m, rows)
    _sash(m, .1035, .0925)
    return m


def ninja_trousers():
    """Wide at the thighs, wound tight round the shins."""
    m = Wear("wear_ninja_trousers", tris=1500, cell=.0086, third=("6f688f", "4a4468"))
    _trousers(m, [(.050, .042, .048), (.020, .058, .064), (-.020, .0650, .0690), (-.070, .0660, .0690), (-.120, .0640, .0665), (-.150, .0560, .0580), (-.166, .0430, .0450), (-.236, .0370, .0395)])
    m.limbs("leg", lambda a, s: _wound(m, a, [(-.238, .0385, .0410, .001), (-.200, .0405, .0430, .002), (-.160, .0445, .0465, .001)], 3.4 * s))
    return m


def sash_end():
    """One end of the ninja's sash: a flat band, cut straight."""
    m = Wear("wear_sash_end", tris=200, cell=.0068, worn=False, crease=.008)
    m.ribbon([(0, .008, 0), (.004, -.036, -.010), (.001, -.086, -.013), (.010, -.142, -.010)], [(.1, 0, -1), (.05, .1, -1), (-.05, 0, -1), (.1, -.1, -1)], [.0115, .0140, .0160, .0185], .0042, "trim", 4)
    m.ball((0, .004, .002), (.0100, .0085, .0070), "trim", melt=.002)
    return m


# ------------------------------------------------------------ a shirt with buttons and long sleeves

def buttoned():
    """A shirt for a feast: a pointed collar, buttons, a pocket, cuffs."""
    m = Wear("wear_buttoned", tris=1900, cell=.0084, button=WHITE)
    m.round(SHIRT)
    _sleeves(m, LONG_SLEEVE, cuff=("trim", .0360, .018))
    _hem(m, SHIRT)
    m.panel(SHIRT, lambda x, y: np.maximum(np.abs(x) - .0115, y - .60), .002, .006, "cloth")
    m.panel(SHIRT, box(-.052, .520, .023, .022, .008), .002, .006, "cloth", melt=.001)
    _points(m)
    for y in (.560, .515, .470, .425):
        m.button(0, y, .0075, "button", out=.005)
    return m


# ------------------------------------------------------------ jackets. They go over everything else

JACKET = [(.386, .1270, .1140, .000), (.430, .1240, .1115, .000), (.490, .1200, .1080, .001), (.545, .1210, .1060, .002), (.584, .1110, .0930, .004), (.608, .0800, .0720, .006), (.624, .0650, .0630, .006)]
JACKET_SLEEVE = [(.036, .024, .030), (.014, .0500, .0540), (-.030, .0555, .0575), (-.080, .0545, .0560), (-.115, .0525, .0535), (-.160, .0520, .0530), (-.198, .0490, .0500)]
COAT = [(.296, .2080, .1950, .000), (.350, .1800, .1670, .000), (.405, .1540, .1420, .000), (.455, .1330, .1220, .000), (.500, .1240, .1125, .001), (.545, .1225, .1075, .002), (.584, .1110, .0930, .004), (.608, .0800, .0720, .006), (.624, .0650, .0630, .006)]


def _front_edge(m, rows, low, high=.608, wide=.0125, paint="cloth", out=.003, thick=.007):
    """The edge down the front that has the buttons on it."""
    m.panel(rows, lambda x, y: np.maximum(np.maximum(np.abs(x) - wide, y - high), low - y), out, thick, paint, melt=.001)


def _collar_points(m, y=.618, paint="trim", big=1.0, thick=1.0):
    """A turned-down collar: high at the neck, two broad points in front."""
    for s in (-1, 1):
        m.rope([(0, y + .010, .066), (.052 * s, y + .008, .044), (.074 * s, y + .002, -.004), (.066 * s, y - .010, -.056), (.044 * s, y - .040 * big, -.099)], np.array((.0215, .0225, .0245, .0265 * big, .0050)) * thick, paint, None, .004, per=5, flat=((.30 * s, .72, -.62), .46))


def jean_jacket():
    """Short and sturdy: a collar of sheep's wool, two pockets on the chest, metal buttons."""
    m = Wear("wear_jean_jacket", tris=2700, cell=.0086, metal=YELLOW)
    m.round(JACKET)
    _sleeves(m, JACKET_SLEEVE, cuff=("cloth", .0455, .018), trim=0)
    # The band at the hem.
    m.round([(.381, .1245, .1115), (.405, .1285, .1155)], "cloth", soft=.006, melt=.001)
    m.mouth(None, .381)
    m.rows = m._even(JACKET)
    _front_edge(m, JACKET, .385)
    for s in (-1, 1):
        m.panel(JACKET, box(.062 * s, .5125, .028, .030, .009), .0010, .013, "cloth", melt=.001)
        m.seam([(.0350 * s, .5310, False), (.062 * s, .5215, False), (.0895 * s, .5310, False)], .0032, "trim", .0075)
        m.button(.062 * s, .5235, .0080, "metal", .0095)
        m.seam([(.048 * s, .455, False), (.066 * s, .420, False)], .0038, "trim")
    for y in (.392, .440, .490, .540):
        m.button(0, y, .0085, "metal", .007)
    _collar_points(m)
    m.ring((0, .628, .006), .0560, .0185, "trim", None, .006)
    return m


def puffer():
    """Fat with down: three rolls round the body, four round each arm, and a collar to hide the chin in."""
    m = Wear("wear_puffer", tris=2700, cell=.0092, third=TRIM)
    ys = (.384, .444, .503, .560, .606)
    rows = []
    for a, b, (w, d, z) in zip(ys, ys[1:], ((.136, .123, 0), (.133, .120, .001), (.131, .115, .002), (.110, .096, .005))):
        rows += [(a + .002, w - .017, d - .017, z), (a + (b - a) * .28, w - .002, d - .002, z), (a + (b - a) * .62, w, d, z)]
    rows.append((.612, .070, .066, .006))
    m.round(rows)

    def arm(a, s):
        cuts = (.018, -.036, -.088, -.140, -.186)
        some = [(.040, .026, .030)]
        for top, low, r in zip(cuts, cuts[1:], (.0610, .0615, .0590, .0560)):
            some += [(top - .001, r - .013, r - .011), (top - (top - low) * .35, r, r + .002), (top - (top - low) * .72, r - .002, r)]
        some.append((-.186, .043, .044))
        m.round(some, "cloth", a, melt=.012)
        m.round([(-.202, .0390, .0400), (-.184, .0420, .0430)], "trim", a, soft=.005, melt=.002)
        m.mouth(a, -.202)
    m.limbs("arm", arm)
    m.round([(.372, .1130, .1000), (.390, .1160, .1030)], "trim", soft=.006, melt=.002)
    m.mouth(None, .372)
    # The collar: two rings, the lining shows.
    m.ring((0, .620, .006), .0690, .0215, "cloth", None, .006)
    m.ring((0, .645, .008), .0660, .0190, "cloth", None, .004)
    m.ball((0, .664, .008), (.058, .022, .056), "trim", melt=0, how="paint")
    m.rows = m._even(rows)
    # The zip runs over the rolls.
    line = [m.front(0, y, .002) for y in np.linspace(.376, .604, 19)] + [np.array((0, .624, -.0865), F), np.array((0, .650, -.0815), F)]
    m.ribbon(line, [(0, 0, -1)] * len(line), .0068, .0036, "third", 1)
    m.bead((0, .630, -.0925), (.0075, .0135, .0045), "third", sides=7)
    return m


def cardigan():
    """Knitted by somebody's grandmother: a deep neck, big buttons, ribbed edges, two pockets."""
    m = Wear("wear_cardigan", tris=2500, cell=.0088, button=TRIM)
    m.round(JACKET)
    _sleeves(m, JACKET_SLEEVE[:-1] + [(-.192, .0480, .0490)], cuff=("trim", .0420, .022))
    m.round([(.374, .1215, .1085), (.404, .1290, .1160)], "trim", soft=.006, melt=.002)
    m.mouth(None, .374)
    m.rows = m._even(JACKET)
    # The knitted band goes round the neck and down the front.
    m.panel(JACKET, lambda x, y: np.maximum(np.abs(x) - .0135, y - .545), .003, .009, "trim", melt=.001)
    for s in (-1, 1):
        m.strap([(0, .545, False), (.024 * s, .574, False), (.048 * s, .598, False), (.062 * s, .612, None, -.010), (.050 * s, .613, True), (0, .614, True)], .0140, "trim", .0040, .55)
        m.panel(JACKET, box(.066 * s, .425, .024, .022, .008), .0025, .008, "cloth", melt=.001)
        m.panel(JACKET, box(.066 * s, .4455, .025, .0055, .003), .0040, .009, "trim", melt=.001)
    m.patch(0, .590, (.030, .010, .026), "inside", how="paint")
    for y in (.392, .434, .476, .518):
        m.button(0, y, .0115, "button", .008)
    return m


def hood_jacket():
    """A jacket with a hood and a zip."""
    m = Wear("wear_hood_jacket", tris=2700, cell=.0090, third=TRIM)
    m.round(JACKET)
    _sleeves(m, JACKET_SLEEVE[:-1] + [(-.192, .0480, .0490)], cuff=("trim", .0420, .020))
    m.round([(.376, .1200, .1070), (.402, .1270, .1140)], "trim", soft=.006, melt=.002)
    m.mouth(None, .376)
    m.rows = m._even(JACKET)
    _hood(m, big=1.12, y=.608)
    m.band([(0, y, False) for y in np.linspace(.378, .600, 9)], .0062, .0030, "third", .0015, 1)
    m.bead(m.front(0, .586, .0080), (.0070, .0125, .0040), "third", sides=7)
    for s in (-1, 1):
        m.seam([(.048 * s, .464, False), (.072 * s, .416, False)], .0050, "trim")
    return m


def raincoat():
    """Wide and shiny, down to the thighs, with a hood, big pockets and snaps."""
    m = Wear("wear_raincoat", tris=3000, cell=.0096, skirt=(.455, .355), snap=TRIM)
    m.round(COAT, folds=(8, .0055, .44, .30))
    m.mouth(None, .296, rim=.005)
    _sleeves(m, [(.036, .024, .030), (.014, .0510, .0550), (-.030, .0570, .0590), (-.080, .0570, .0585), (-.115, .0560, .0575), (-.160, .0580, .0595), (-.200, .0600, .0615)], trim=.012)
    m.rows = m._even(COAT)
    _front_edge(m, COAT, .300, .604, .0150)
    _hood(m, big=1.14, y=.610)
    for s in (-1, 1):
        m.panel(COAT, box(.082 * s, .374, .034, .030, .010), .003, .010, "cloth", melt=.002)
        m.panel(COAT, box(.082 * s, .404, .036, .0115, .006), .007, .010, "trim", melt=.001)
    for y in (.330, .390, .450, .510, .565):
        m.button(0, y, .0100, "snap", .008)
    return m


def _fluffy(m, limb, y, wide, deep, thick, n, paint="trim", back=0.0, tilt=0.0):
    """A thick edge of fur: a ring of soft bumps."""
    for i in range(n):
        a = i / n * 2 * np.pi
        r = thick * (1.0 + .12 * np.sin(i * 2.6))
        at = np.array((np.sin(a) * wide, y + .003 * np.cos(i * 1.9) + tilt * np.cos(a), back - np.cos(a) * deep), F)
        (limb or m).ball(at, r, paint, melt=thick * .45) if limb else m.ball(at, r, paint, None, thick * .45)


def fur_coat():
    """The warm coat of somebody who lives in the snow: thick white edges all round, big buttons, a belt."""
    m = Wear("wear_fur_coat", tris=3400, cell=.0104, skirt=(.455, .355), button=TRIM)
    m.round(COAT, folds=(7, .0050, .44, .30))
    _sleeves(m, JACKET_SLEEVE, trim=0)
    m.limbs("arm", lambda a, s: (_fluffy(m, a, -.196, .0420, .0430, .0205, 9), m.mouth(a, -.214, rim=.001)))
    _fluffy(m, None, .302, .196, .183, .0290, 22)
    m.mouth(None, .275, rim=.003)
    m.rows = m._even(COAT)
    # The fur down the front, and round the neck.
    for i, y in enumerate(np.linspace(.335, .575, 8)):
        m.ball(m.front(0, y, .003), (.0215, .0215, .0130), "trim", None, .008)
    _fluffy(m, None, .628, .0640, .0600, .0265, 11, back=.006)
    m.round([(.452, .1420, .1310), (.476, .1360, .1255)], "belt", soft=.006, melt=.001) if "belt" in m.paints else None
    for y in (.380, .450, .520):
        m.button(.036, y, .0135, "button", .002)
    return m


def wind_jacket():
    """Light, with a stand-up collar and two stripes round the chest and the sleeves."""
    m = Wear("wear_wind_jacket", tris=2400, cell=.0088, third=TRIM)
    m.round(JACKET)
    _sleeves(m, JACKET_SLEEVE, cuff=("trim", .0445, .014))
    _edge(m, JACKET, .522, .549, out=.0026)
    m.limbs("arm", lambda a, s: _edge(m, JACKET_SLEEVE, -.084, -.057, out=.0026, limb=a))
    m.round([(.377, .1210, .1080), (.396, .1265, .1135)], "trim", soft=.006, melt=.002)
    m.mouth(None, .377)
    m.round([(.600, .0720, .0680, .006), (.622, .0690, .0670, .006), (.648, .0720, .0700, .006)], "cloth", soft=.006, melt=.006)
    m.ball((0, .660, .006), (.060, .022, .058), "trim", melt=0, how="paint")
    m.rows = m._even(JACKET)
    line = [m.front(0, y, .002) for y in np.linspace(.379, .588, 9)] + [np.array((0, .612, -.0635), F), np.array((0, .645, -.0655), F)]
    m.ribbon(line, [(0, 0, -1)] * len(line), .0062, .0030, "third", 1)
    m.bead((0, .630, -.0720), (.0070, .0125, .0040), "third", sides=7)
    for s in (-1, 1):
        m.seam([(.050 * s, .464, False), (.072 * s, .418, False)], .0044, "third")
    return m


# ------------------------------------------------------------ socks and shoes for every weather

def sandals():
    """A thick sole, two bands over the foot and one round the heel."""
    m = Wear("wear_sandals", tris=1000, cell=.0066, sole=TRIM, button=YELLOW)

    def foot(a, s):
        _sole(a, s, "sole", 1.14, .014, 1.10, y=-.0445)
        for z, high, wide, half in ((-.052, -.0110, .0350, .0110), (-.016, .0070, .0325, .0090)):
            a.ribbon([(-wide, -.040, z + .002), (-wide * .93, high - .014, z), (0, high, z - .003), (wide * .93, high - .014, z), (wide, -.040, z + .002)],
                     [(-1, .1, 0), (-.8, .6, -.1), (0, .95, -.3), (.8, .6, -.1), (1, .1, 0)], half, .0040, "cloth")
        a.ribbon([(-.0320, -.020, -.014), (-.0325, -.010, .014), (0, -.004, .0415), (.0325, -.010, .014), (.0320, -.020, -.014)],
                 [(-1, 0, -.2), (-.9, 0, .4), (0, 0, 1), (.9, 0, .4), (1, 0, -.2)], .0075, .0034, "cloth")
        a.bead((.0300 * s, -.0040, -.020), (.0058, .0070, .0070), "button", sides=7)
        # A flower on the front band.
        for k in range(5):
            b = k / 5 * 2 * np.pi
            a.bead((np.cos(b) * .0100, -.0045 + np.sin(b) * .0030, -.0570 - np.sin(b) * .0095), (.0075, .0040, .0070), "trim", (-18, 0, 0), sides=6)
        a.bead((0, -.0010, -.0570), (.0058, .0040, .0054), "button", (-18, 0, 0), sides=6)
    m.feet(foot)
    return m


def boots(name="wear_boots", top=-.022, tris=1500, fluff=False):
    """Rubber boots: round toes, a thick sole, an edge round the top, open there."""
    m = Wear(name, tris=tris, cell=.0072, sole=("8a4a2a", "63351f") if fluff else TRIM)

    def shin(a, s):
        rows = [(-.128, .0400, .0430, .002), (-.095, .0425, .0450, .002), (-.055, .0465, .0485, .002), (top, .0490, .0510, .002)]
        m.round(rows, "cloth", a, soft=.004, melt=.016)
        if fluff:
            _fluffy(m, a, top - .004, .0430, .0450, .0190, 9, back=.002)
        else:
            m.round([(top - .013, .0505, .0525, .002), (top + .002, .0505, .0525, .002)], "trim", a, soft=.005, melt=.001)
        # The opening: dark, with the leg in it.
        m.round([(top - .006, .0425, .0445, .002), (top + .03, .0425, .0445, .002)], None, a, soft=.003, melt=.002, how="cut")
        m.round([(top - .012, .0435, .0455, .002), (top + .0 - .001, .0435, .0455, .002)], "inside", a, soft=.001, melt=0, how="paint")

    def foot(a, s):
        _sole(a, s, "sole", 1.24, .016, 1.16, y=-.0430)
        a.ball((0, -.0170, -.036), (.0385, .0290, .0480), "cloth", melt=.014)
        a.ball((0, -.0100, .008), (.0375, .0370, .0370), "cloth", melt=.020)
        # A heel cap and a little loop to pull it on with.
        a.ball((0, -.0290, .0400), (.0210, .0140, .0090), "trim" if not fluff else "cloth", melt=.002)
    m.limbs("shin", shin)
    m.feet(foot)
    return m


def ballet():
    """Soft slippers with ribbons crossed round the ankle."""
    m = Wear("wear_ballet", tris=900, cell=.0066)

    def foot(a, s):
        _sole(a, s, "cloth", 1.02, .009, 1.02, y=-.0465)
        a.ball((0, -.0290, -.046), (.0315, .0190, .0380), "cloth", melt=.010)
        a.ball((0, -.0260, .014), (.0290, .0240, .0280), "cloth", melt=.016)
        a.ball((0, .0000, -.010), (.0230, .0280, .0340), None, melt=.003, how="cut")
        # A small bow at the toes, and the ribbon round its edge.
        for x in (-1, 1):
            a.bead((.0085 * x, -.0060, -.0480), (.0085, .0045, .0060), "trim", (-25, 0, 18 * x), sides=7)
        a.bead((0, -.0055, -.0490), (.0045, .0048, .0045), "trim", sides=6)
    m.feet(foot)

    def shin(a, s):
        for b in (-1, 1):
            a.ribbon([(.0290 * b, -.150, -.006), (.0200 * b, -.128, -.0270), (-.0120 * b, -.108, -.0300), (-.0325 * b, -.092, -.002), (-.0220 * b, -.083, .0330), (0, -.080, .0405)],
                     [(.9 * b, .2, -.3), (.6 * b, .1, -.8), (-.4 * b, 0, -.9), (-1 * b, 0, 0), (-.6 * b, 0, .8), (0, 0, 1)], .0050, .0024, "trim", 3)
    m.limbs("shin", shin)
    return m


# ------------------------------------------------------------ hands

def mittens():
    """Knitted mittens with a thumb and a long cuff."""
    m = Wear("wear_mittens", tris=800, cell=.0072)

    def fore(a, s):
        m.round([(-.104, .0330, .0350), (-.092, .0345, .0365), (-.072, .0360, .0380)], "trim", a, soft=.005, melt=.004)
        a.ball((-.002 * s, -.132, -.001), (.0270, .0390, .0360), "cloth", melt=.012)
        a.rope([(-.004 * s, -.112, -.020), (-.010 * s, -.130, -.0400), (-.014 * s, -.148, -.0430)], (.0140, .0145, .0125), "cloth", melt=.006)
        m.round([(-.060, .06, .06), (-.0755, .06, .06)], "inside", a, soft=.001, melt=0, how="paint")
    m.limbs("fore", fore)
    return m


def gloves():
    """Thin gloves with fingers."""
    m = Wear("wear_gloves", tris=1100, cell=.0062)

    def fore(a, s):
        m.round([(-.100, .0285, .0295), (-.084, .0310, .0320)], "trim", a, soft=.004, melt=.003)
        a.ball((-.001 * s, -.124, .000), (.0230, .0320, .0310), "cloth", melt=.016)
        for z, low, thick in ((-.0205, .036, .0112), (-.0068, .042, .0118), (.0068, .040, .0116), (.0195, .032, .0106)):
            a.rope([(.001 * s, -.136, z * .92), (-.004 * s, -.151, z), (-.0125 * s, -.129 - low, z * .95)], [.0120, thick, thick * .88], "cloth", melt=.0035)
        a.rope([(-.004 * s, -.112, -.018), (-.010 * s, -.127, -.0345), (-.014 * s, -.144, -.0380)], [.0132, .0126, .0108], "cloth", melt=.008)
    m.limbs("fore", fore)
    return m


# ------------------------------------------------------------ hats, glasses and other things on the head

class Hat(Wear):
    """Something for the head. Its places are measured from the middle of the head: the face looks to -z, the eyes are
    at y 0 and +-.075 in x, the top of the hair is at .235, the ears stand at x +-.105, y .15.
    Hair under a hat is pressed onto a ball .210 wide round (0, .025, .035): a hat is hollow from there outward, so
    nothing of it may be nearer. Which hair is under it is told in STYLES (`cover`, outfit.gd)."""

    def __init__(self, name, tris=900, cell=.0098, back=.035, **paints):
        super().__init__(name, tris=tris, cell=cell, worn=False, **paints)
        self.kind = 2            # patterns are drawn round it as round a ball
        self.back = back

    def dome(self, rows, paint="cloth", folds=None, soft=.006, melt=.008, how="add", deep=1.0):
        """A round body through rows (height, radius[, how far back]) round the middle of the head."""
        return self.round([(r[0], r[1], r[1] * deep, r[2] if len(r) > 2 else self.back) for r in rows], paint, None, folds, soft, melt, how)

    def plate(self, inside, height, size, thick=.014, paint="cloth", melt=.004, soft=.005):
        """A thin sheet lying more or less level: a brim, a peak. inside(x, z) -> metres to its edge, below zero inside;
        height(x, z) -> how high it is there. size: (how far it reaches from the middle, its lowest and its highest place)."""
        def far(p):
            x, z = p[:, 0], p[:, 2]
            h, e = height(x, z), .004
            slope = ((height(x + e, z) - h) / e) ** 2 + ((height(x, z + e) - h) / e) ** 2
            up = np.abs(p[:, 1] - h) / np.sqrt(1 + slope) - thick * .5 + soft
            out = inside(x, z) + soft
            return (np.sqrt(np.maximum(up, 0) ** 2 + np.maximum(out, 0) ** 2) + np.minimum(np.maximum(up, out), 0) - soft).astype(F)
        reach, low, high = size
        return self._lump("add", far, np.array((-reach, low, -reach), F), np.array((reach, high, reach), F), paint, None, melt)

    def brim(self, wide, height, thick=.014, paint="cloth", melt=.006, wave=0.0, waves=5, inner=.12):
        """A round brim: `wide` from the middle outward (a number, or wide(turn) with turn 0 in front), height(r, turn)."""
        def polar(x, z):
            return np.sqrt(x * x + (z - self.back) ** 2) + 1e-6, np.arctan2(x, -(z - self.back))

        def inside(x, z):
            r, a = polar(x, z)
            return np.maximum(r - (wide(a) if callable(wide) else wide), inner - r)

        def high(x, z):
            r, a = polar(x, z)
            return height(r, a) + wave * np.sin(a * waves) * np.clip((r - .2) / .15, 0, 1)
        return self.plate(inside, high, (.42, -.10, .30), thick, paint, melt)


def beanie():
    """A knitted hat with a turned-up edge; its bobble is a piece of its own."""
    m = Hat("wear_beanie", tris=900)
    m.dome([(.020, .237), (.060, .240), (.110, .231), (.155, .206), (.195, .162), (.222, .105), (.236, .050), (.240, .012)])
    m.dome([(.004, .240), (.020, .2535), (.060, .2540), (.078, .243)], "trim", soft=.010, melt=.002)
    m.mouth(None, .004, rim=.002)
    return m


def bobble():
    m = Wear("wear_bobble", tris=420, cell=.0085, worn=False, crease=.009)
    m.ball((0, .040, 0), .048, "trim")
    for i in range(18):
        a, up = i * 2.4, 1 - 2 * (i + .5) / 18
        r = np.sqrt(1 - up * up)
        m.ball(np.array((np.cos(a) * r, up, np.sin(a) * r)) * .038 + (0, .040, 0), .0225, "trim", melt=.005)
    return m


def cap():
    """A cap: six pieces of cloth, a round peak and a button on top. The picture in front is a pattern."""
    m = Hat("wear_cap", tris=1300)
    m.dome([(.022, .238), (.060, .2415), (.110, .233), (.155, .209), (.195, .166), (.222, .108), (.235, .050), (.239, .012)])
    m.dome([(.016, .239), (.024, .2435), (.040, .2445), (.048, .241)], "cloth", soft=.004, melt=.002)

    def inside(x, z):
        # A round tongue in front.
        return np.sqrt((x / .165) ** 2 + ((z + .185) / .170) ** 2) * .160 - .160
    # (It slopes down in front, and its sides more: from the front one sees it from above.)
    m.plate(inside, lambda x, z: .034 - 1.5 * x * x + .34 * np.minimum(z + .215, .03), (.40, -.10, .10), .0165, "trim", melt=.003)
    m.mouth(None, .016, rim=.002)
    m.ball((0, .240, .035), (.017, .010, .017), "trim", melt=.002)
    # The seams between the pieces.
    for k in range(3):
        a = np.radians(90 + 60 * k)
        ring = []
        for up in np.linspace(-1, 1, 11):
            h = .240 - .185 * abs(up) ** 2.1
            r = np.interp(h, m.rows[:, 0], m.rows[:, 1]) + .0004
            ring.append((np.sin(a) * r * np.sign(up), h, .035 - np.cos(a) * r * np.sign(up)))
        m.tube(ring, .0028, "seam", sides=4, per=1) if "seam" in m.paints else None
    return m


def straw_hat():
    """A wide sun hat with a wavy brim and a ribbon."""
    m = Hat("wear_straw_hat", tris=1700, cell=.0105, back=.028)
    m.brim(lambda a: .345 + .010 * np.sin(a * 3 + .8), lambda r, a: .134 + .055 * np.cos(a) * r - .55 * np.clip(r - .215, 0, 1) ** 2, wave=.0085, waves=5)
    m.dome([(.118, .1905), (.150, .1860), (.195, .1745), (.228, .1560), (.248, .122), (.256, .070), (.258, .015)], melt=.012)
    m.dome([(.140, .1945), (.146, .1965), (.170, .1920), (.176, .1880)], "trim", soft=.004, melt=.001)
    # A bow at the back; its ends hang from it.
    for s in (-1, 1):
        m.rope([(0, .160, .222), (.034 * s, .176, .232), (.058 * s, .164, .224), (.036 * s, .150, .228), (0, .160, .222)], [.0085, .0125, .0140, .0120, .0085], "trim", None, .003, per=4, flat=((0, 0, 1), .8))
    m.ball((0, .160, .230), (.0145, .0155, .0125), "trim", melt=.002)
    m.dome([(.02, .30), (.118, .30)], "inside", soft=.001, melt=0, how="paint")
    return m


def bucket_hat():
    """A soft fishing hat: a short brim that hangs down all round."""
    m = Hat("wear_bucket_hat", tris=1300, cell=.0100)
    m.dome([(.070, .2400), (.110, .2345), (.160, .2230), (.205, .2030), (.232, .1700), (.246, .110), (.250, .050), (.251, .012)], melt=.010)
    m.brim(.305, lambda r, a: .078 - .95 * (r - .235) + .012 * np.cos(a), thick=.016, inner=.20, wave=.004, waves=6)
    m.dome([(.084, .2465), (.090, .2485), (.112, .2425), (.118, .2385)], "trim", soft=.004, melt=.001)
    m.dome([(-.06, .29), (.030, .29), (.060, .262), (.075, .238)], "inside", soft=.001, melt=0, how="paint")
    return m


def _float(m, at, out, big=1.0):
    """A little red and white float, stuck on by its end: the sign of one who fishes. `out`: which way it stands."""
    at, turn = np.asarray(at, F), facing(out)
    m.bead(at, (.0135 * big, .0110 * big, .0135 * big), "white", None, turn, 8)
    m.bead(at + (0, .0085 * big, 0), (.0118 * big, .0098 * big, .0105 * big), "red", None, turn, 8)
    m.bead(at + (0, .0215 * big, 0), (.0035 * big, .0035 * big, .0075 * big), "red", None, turn, 6)


def _fly(m, at, out, big=1.0):
    """A fly tied of feathers round a hook: a tuft that spreads downward, and a gold bead."""
    at, out = np.asarray(at, F), np.asarray(out, F)
    side = np.cross(out, (0, 1, 0))
    side = side / np.linalg.norm(side)
    for k, paint in ((-1, "white"), (1, "red"), (0, "feather")):
        tip = at + np.array((0, -.030, 0)) * big + side * .015 * k * big + out * (.006 if k else .010)
        m.ribbon([at, (at + tip) / 2 + out * .006, tip], [out] * 3, [.0030 * big, .0072 * big, .0018 * big], .0016, paint, 2)
    m.bead(at + out * .004, .0058 * big, "feather", None, (0, 0, 0), 6)


def fisher_hat():
    """The hat of a master of the hook: a soft crown with a dent, a broad brim that goes down in front and behind and up at
    the sides, and in its band a feather, a float and two flies."""
    m = Hat("wear_fisher_hat", tris=1500, cell=.0112, red=("d4323e", "a32134"), white=WHITE, feather=YELLOW)
    m.dome([(.070, .2400), (.110, .2350), (.160, .2240), (.205, .2050), (.236, .1750), (.253, .118), (.258, .055), (.259, .012)], melt=.010)
    m.ball((0, .276, .030), (.040, .034, .125), None, .030, how="cut")
    m.brim(lambda a: .338 + .014 * np.cos(2 * a), lambda r, a: .084 - .62 * (r - .235) + .30 * (r - .235) * np.sin(a) ** 2 - .10 * np.clip(r - .235, 0, 1) * np.cos(a), thick=.0165, inner=.20, wave=.0035, waves=5)
    m.dome([(.088, .2465), (.094, .2490), (.128, .2415), (.134, .2375)], "trim", soft=.004, melt=.001)
    m.dome([(-.06, .32), (.030, .32), (.060, .262), (.079, .238)], "inside", soft=.001, melt=0, how="paint")

    def there(turn, up, out=.0):
        """On the band, `turn` degrees from the front toward her left, and which way is out there."""
        a = np.radians(turn)
        way = np.array((-np.sin(a), 0, -np.cos(a)), F)
        r = np.interp(up, (.08, .134, .205), (.2475, .2400, .2050)) + out
        return np.array((0, up, .035), F) + way * r, way
    # The feather stands up from the band beside her ear, leaning back.
    root, way = there(52, .104, .006)
    back = np.array((0, 0, 1), F)
    m.ribbon([root, root + (0, .050, 0) + back * .010 - way * .004, root + (0, .105, 0) + back * .032 - way * .004, root + (0, .150, 0) + back * .066 + way * .004], [way] * 4,
             [.0040, .0180, .0195, .0020], .0020, "feather", 5)
    m.tube([root, root + (0, .050, 0) + back * .010, root + (0, .108, 0) + back * .034, root + (0, .150, 0) + back * .066 + way * .004], [.0030, .0030, .0022, .0012], "white", sides=5, per=4)
    at, way = there(24, .101, .012)
    _float(m, at, way, 1.45)
    for turn, big in ((-14, 1.35), (-44, 1.35)):
        at, way = there(turn, .122, .006)
        _fly(m, at, way, big)
    return m


def fisher_vest():
    """A waistcoat without sleeves and full of pockets: two big ones below, two on the chest, a zip, and a float and a fly
    that live on it."""
    m = Wear("wear_fisher_vest", tris=1700, cell=.0094, metal=YELLOW, red=("d4323e", "a32134"), white=WHITE, feather=YELLOW)
    m.round(JACKET)
    m.round([(.381, .1245, .1115), (.402, .1280, .1150)], "cloth", soft=.006, melt=.001)
    m.mouth(None, .381)
    m.rows = m._even(JACKET)
    # Wide holes for the arms, with an edge.
    for s in (-1, 1):
        m.ball((.156 * s, .556, .003), (.072, .066, .076), None, .003, how="cut")
        m.ball((.156 * s, .556, .003), (.080, .074, .084), "trim", 0, how="paint")
    for s in (-1, 1):
        m.panel(JACKET, box(.0640 * s, .4330, .0330, .0290, .009), .0040, .0170, "cloth", melt=.001)
        m.band([((.0640 + k * .0175) * s, .4585, False) for k in (-2, -1, 0, 1, 2)], .0118, .0030, "trim", .0150, 1)
        m.button(.0640 * s, .4545, .0078, "metal", .0185)
        m.panel(JACKET, box(.0520 * s, .5230, .0235, .0220, .008), .0030, .0150, "cloth", melt=.001)
        m.band([((.0520 + k * .0130) * s, .5410, False) for k in (-2, -1, 0, 1, 2)], .0100, .0028, "trim", .0125, 1)
        m.button(.0520 * s, .5380, .0070, "metal", .0155)
    m.band([(0, .392, False), (0, .470, False), (0, .540, False), (0, .600, False)], .0042, .0030, "metal", .003)
    m.bead(m.front(0, .578, .009), (.0060, .0040, .0105), "metal", None, facing(m.outward(0, .578)), 8)
    m.ring((0, .620, .006), .0570, .0150, "trim", None, .006)
    _float(m, m.front(-.0520, .5090, .0200), m.outward(-.0520, .5090), 1.05)
    _fly(m, m.front(.0520, .5120, .0150), m.outward(.0520, .5120), .95)
    return m


def santa_hat():
    """An elf's cap: a thick fluffy edge, and a tip that flops over by itself."""
    m = Hat("wear_santa_hat", tris=1500, cell=.0110)
    m.dome([(.040, .238), (.090, .236), (.140, .214), (.190, .176, .038), (.240, .130, .046), (.290, .088, .060), (.330, .060, .074), (.345, .030, .080)], melt=.02, folds=(5, .006, .08, .26))
    _fluff_ring(m, .038, .236, .0345, 13)
    m.mouth(None, .006, rim=.001)
    return m


def santa_tip():
    m = Wear("wear_santa_tip", tris=420, cell=.0095, worn=False, crease=.009)
    m.rope([(-.012, -.008, -.004), (.040, .010, .006), (.092, -.012, .014), (.122, -.058, .018)], [.0570, .0520, .0360, .0200], "cloth", None, .010)
    m.ball((.126, -.088, .018), .036, "trim")
    for i in range(12):
        a, up = i * 2.4, 1 - 2 * (i + .5) / 12
        r = np.sqrt(1 - up * up)
        m.ball(np.array((np.cos(a) * r, up, np.sin(a) * r)) * .026 + (.126, -.088, .018), .0175, "trim", melt=.006)
    return m


def headband(name="wear_headband", knot=True, tris=500, **paints):
    """A cloth band round the head, tied behind; its ends are pieces of their own."""
    m = Hat(name, tris=tris, cell=.0095, **paints)
    def far(p):
        x, z = p[:, 0], p[:, 2] - .035
        a = np.arctan2(x, -z)
        front = np.clip(np.cos(a), 0, 1) ** 2
        r = np.sqrt(x * x + z * z)
        # (Snug on the pressed hair, and just before the forehead; a little higher in front.)
        y = p[:, 1] - .060 - .014 * np.cos(a)
        r0 = .2170 + .0110 * front - .25 * y * (y > 0)
        return (np.sqrt(np.maximum(np.abs(r - r0) - .003, 0) ** 2 + np.maximum(np.abs(y) - .0205, 0) ** 2) - .0055).astype(F)
    m.shape(far, np.array((-.25, .015, -.22), F), np.array((.25, .125, .285), F), "cloth", None, .004)
    if knot:
        m.ball((0, .047, .262), (.0290, .0240, .0190), "cloth", melt=.004)
        for s in (-1, 1):
            m.ball((.022 * s, .047, .257), (.0210, .0165, .0160), "cloth", melt=.004)
    return m


def ninja_band():
    """The band of master Tassu's pupils: a golden plate with a paw on it."""
    m = headband("wear_ninja_band", plate=YELLOW)
    m.ball((0, .074, -.1975), (.043, .031, .0095), "plate", melt=.001)
    m.bead((0, .0665, -.2070), (.0150, .0115, .0050), "trim", sides=8)
    for k in range(4):
        a = (k - 1.5) * .60
        m.bead((np.sin(a) * .0215, .0665 + np.cos(a) * .0205, -.2065), (.0060, .0075, .0045), "trim", sides=7)
    return m


def band_end():
    """One long end of a band or a ribbon; it flutters."""
    m = Wear("wear_band_end", tris=100, worn=False, crease=0)
    m.ribbon([(0, .006, 0), (.040, -.080, .020), (.060, -.190, .026), (.084, -.300, .012)], [(0, .2, 1), (-.15, .1, 1), (.15, 0, 1), (-.1, 0, 1)], [.0120, .0230, .0260, .0215], .0040, "cloth", 4)
    return m


def hat_ribbon():
    """The shorter end of a hat's ribbon or of a bow."""
    m = Wear("wear_hat_ribbon", tris=100, worn=False, crease=0)
    m.ribbon([(0, .004, 0), (.026, -.060, .012), (.044, -.130, .010), (.052, -.196, 0)], [(0, .1, 1), (-.15, .1, 1), (.15, 0, 1), (0, 0, 1)], [.0110, .0200, .0225, .0250], .0038, "trim", 4)
    return m


def hair_bow():
    """A big ribbon tied at the back of the hair: its tips show from the front too."""
    m = Hat("wear_hair_bow", tris=1000, cell=.0100)
    for s in (-1, 1):
        m.rope([(.012 * s, .040, .262), (.090 * s, .086, .284), (.196 * s, .124, .268), (.236 * s, .078, .246), (.222 * s, .006, .248), (.110 * s, -.002, .276), (.012 * s, .040, .262)],
               [.022, .034, .040, .038, .038, .032, .022], "cloth", None, .006, per=5, flat=((0, 0, 1), .62))
        m.ball((.130 * s, .050, .264), (.085, .052, .018), "cloth", melt=.008)
        # The fold in the middle of each loop.
        m.rope([(.030 * s, .042, .292), (.090 * s, .052, .302), (.150 * s, .064, .290)], [.003, .0095, .003], None, None, .006, "cut")
    m.ball((0, .040, .276), (.036, .042, .032), "trim", melt=.004)
    return m


def flower_wreath():
    """A ring of leaves with flowers all the way round."""
    m = Hat("wear_flower_wreath", tris=900, cell=.0100, second=YELLOW, third=WHITE)
    tilt = lambda a: .122 + .026 * np.cos(a)
    line = [(np.sin(a) * .206, tilt(a), .030 - np.cos(a) * .212) for a in np.linspace(0, 2 * np.pi, 19)]
    m.rope(line, .0115, "cloth", None, .004, per=2)
    for i in range(10):
        a = (i + .5) / 10 * 2 * np.pi
        for s in (-1, 1):
            m.ball((np.sin(a + .07 * s) * .216, tilt(a) + .012 * s, .030 - np.cos(a + .07 * s) * .222), (.011, .024, .007), "cloth", None, .003, (0, -np.degrees(a), 52 * s))
    paints = ("trim", "third", "second")
    for i in range(10):
        a = i / 10 * 2 * np.pi
        out = np.array((np.sin(a) * .86, .50, -np.cos(a) * .86), F)
        out /= np.linalg.norm(out)
        turn = facing(out)
        at = np.array((np.sin(a) * .212, tilt(a) + .012, .030 - np.cos(a) * .218), F)
        big = 1.18 if i % 3 == 0 else .95
        for k in range(5):
            b = k / 5 * 2 * np.pi
            m.bead(at + turn @ np.array((np.sin(b) * .0205, .002, np.cos(b) * .0205), F) * big, np.array((.0150, .0065, .0150)) * big, paints[i % 3], None, turn, 6)
        m.bead(at + out * .005 * big, np.array((.0105, .0080, .0105)) * big, "second" if i % 3 != 2 else "third", None, turn, 6)
    return m


def builder_helmet():
    """A hard yellow hat with three ribs and a lamp."""
    m = Hat("wear_builder_helmet", tris=1400, cell=.0105, lamp=WHITE, back=.030)
    m.dome([(.064, .262), (.082, .2655), (.094, .2560), (.130, .2500), (.175, .2290), (.215, .1900), (.246, .1360), (.262, .070), (.266, .015)], melt=.004)
    m.plate(lambda x, z: np.sqrt((x / .200) ** 2 + ((z + .150) / .160) ** 2) * .17 - .17, lambda x, z: .078 - .7 * x * x + .10 * (z + .20), (.36, .0, .12), .016, "cloth", melt=.004)
    for x, wide in ((-.088, .0165), (0, .0260), (.088, .0165)):
        def rib(p, x=x, wide=wide):
            ball = np.sqrt((p[:, 0]) ** 2 + ((p[:, 1] - .070) / .80) ** 2 + (p[:, 2] - .030) ** 2) - .2560
            return np.maximum(np.maximum(np.abs(ball) - .010, np.abs(p[:, 0] - x) - wide), .118 - p[:, 1]).astype(F)
        m.shape(rib, np.array((x - .04, .10, -.25), F), np.array((x + .04, .32, .31), F), "trim", None, .004)
    m.mouth(None, .064, rim=.001)
    m.drum((0, .150, -.205), (0, .142, -.248), .036, .040, "third", None, .002, .006) if "third" in m.paints else m.drum((0, .150, -.205), (0, .142, -.250), .036, .040, "trim", None, .002, .006)
    m.bead((0, .1415, -.2520), (.030, .030, .008), "lamp", None, (10, 0, 0), 12)
    return m


def crash_helmet():
    """For the dirt bike: covers for cat's ears, a peak, and a guard before the chin."""
    m = Hat("wear_crash_helmet", tris=2300, cell=.0115)
    m.ball((0, .040, .040), (.262, .232, .262), "cloth", None, .01)
    m.dome([(-.150, .205), (-.120, .232), (-.060, .252), (.0, .258)], melt=.02)
    # The window for the face.
    m.ball((0, -.012, -.200), (.200, .108, .20), None, None, .012, how="cut")
    m.ball((0, -.012, -.200), (.212, .120, .212), "trim", None, 0, how="paint")
    m.dome([(-.20, .200), (-.135, .200), (.02, .205), (.12, .15)], None, melt=.004, how="cut")
    m.dome([(-.20, .206), (-.135, .206), (.02, .211), (.12, .156)], "inside", melt=0, how="paint")
    for s in (-1, 1):
        # Ears of its own.
        m.roll((.098 * s, .190, .006), (.136 * s, .322, .000), .072, .012, "cloth", None, .022)
        m.ball((.118 * s, .246, -.046), (.030, .052, .018), "trim", None, .002, (-14, 0, -16 * s))
        m.rope([(.232 * s, -.085, -.070), (.170 * s, -.116, -.190), (.060 * s, -.128, -.250), (0, -.129, -.257)], [.030, .029, .030, .031], "cloth", None, .012)
        for k in range(2):
            m.bead(((.030 + k * .034) * s, -.126, -.2850 + k * .010), (.0105, .0065, .004), "inside", sides=7)
    m.plate(lambda x, z: np.sqrt((x / .165) ** 2 + ((z + .20) / .175) ** 2) * .165 - .165, lambda x, z: .182 - .9 * x * x - .22 * (z + .20), (.42, .08, .30), .020, "trim", melt=.004)
    # A broad stripe over the top.
    m.slab((0, .20, .12), (.070, .30, .36), "trim", None, 0, how="paint", soft=.01)
    return m


def beret():
    """Soft and round, pulled a little to one side."""
    m = Hat("wear_beret", tris=900, cell=.0105)
    m.dome([(.078, .234), (.110, .235), (.150, .226), (.195, .196), (.225, .140), (.240, .070), (.243, .015)], melt=.02)
    m.ball((-.028, .172, .052), (.262, .070, .248), "cloth", None, .030, (-8, 0, -6))
    m.dome([(.066, .236), (.082, .2430), (.100, .2420), (.110, .236)], "trim", soft=.005, melt=.002)
    m.mouth(None, .066, rim=.001)
    m.rope([(-.030, .236, .050), (-.027, .258, .050), (-.012, .272, .047)], [.0105, .0090, .0080], "trim", None, .004)
    return m


def _fluff_ring(m, y, wide, thick, n, back=.035, lift=0.0, paint="trim", squash=1.15):
    """A soft thick roll of fur round the head, higher in front by `lift`: a roll with low bumps on it, no beads."""
    line = [(np.sin(a) * wide, y + lift * np.cos(a), back - np.cos(a) * wide) for a in np.linspace(0, 2 * np.pi, 25)]
    m.rope(line, thick * .92, paint, None, .012, per=2)
    for i in range(n):
        a = (i + .5) / n * 2 * np.pi
        big = thick * (1.0 + .10 * np.sin(i * 2.4))
        m.ball((np.sin(a) * (wide + thick * .14), y + lift * np.cos(a) + thick * .12 * np.sin(i * 3.7), back - np.cos(a) * (wide + thick * .14)), (big * 1.12, big * squash, big), paint, None, thick * .55, (0, -np.degrees(a), 0))


def ear_flap_hat():
    """A winter hat with fluffy flaps over the cheeks and a fluffy forehead."""
    m = Hat("wear_ear_flap_hat", tris=2000, cell=.0110)
    m.dome([(.030, .240), (.080, .243), (.130, .232), (.180, .198), (.220, .142), (.240, .080), (.247, .020)])
    for s in (-1, 1):
        # A flap: the cloth outside, a roll of fluff at its edge.
        m.ball((.226 * s, -.050, .030), (.026, .100, .078), "cloth", None, .016, (0, 0, 7 * s))
        m.rope([(.214 * s, .030, -.048), (.214 * s, -.050, -.050), (.206 * s, -.112, -.026), (.202 * s, -.138, .030), (.206 * s, -.112, .086), (.214 * s, -.050, .110), (.214 * s, .030, .108)], .0245, "trim", None, .010, per=4)
        for k in range(8):
            a = np.radians(-105 + 30 * k)
            m.ball((.212 * s, -.052 - .086 * np.cos(a), .030 + .080 * np.sin(a)), (.0225, .0285, .0285), "trim", None, .016)
    # The broad fluffy piece on the forehead, and the edge behind.
    m.ball((0, .080, -.196), (.150, .046, .040), "trim", None, .02, (12, 0, 0))
    for i in range(7):
        a = np.radians(-66 + 22 * i)
        m.ball((np.sin(a) * .238, .080 + .008 * np.sin(i * 2.6), .035 - np.cos(a) * .240), (.046, .050, .034), "trim", None, .020, (0, -np.degrees(a), 0))
    line = [(np.sin(a) * .236, .024, .035 - np.cos(a) * .236) for a in np.radians(np.linspace(85, 275, 15))]
    m.rope(line, .0245, "trim", None, .012, per=2)
    m.dome([(-.20, .216), (-.02, .216), (.06, .214), (.14, .16)], None, melt=.004, how="cut")
    m.dome([(-.20, .221), (-.02, .221), (.06, .219), (.14, .165)], "inside", melt=0, how="paint")
    return m


def crown():
    """A small golden crown that sits between the ears."""
    m = Hat("wear_crown", tris=1000, cell=.0080, gem=("ff5a4e", "c02f38"), back=.020)
    n = 5

    def far(p):
        x, z = p[:, 0], p[:, 2] - .020
        r, a = np.sqrt(x * x + z * z), np.arctan2(x, -z)
        k = 2 * np.pi / n
        off = np.abs((a + k / 2) % k - k / 2) / (k / 2)              # 0 in the middle of a point, 1 between two
        top = .292 - .062 * off ** .85
        r0 = .104 + .16 * (p[:, 1] - .20)
        side = np.abs(r - r0) - .0055
        up = np.maximum(p[:, 1] - top, .188 - p[:, 1]) * .8
        return (np.sqrt(np.maximum(side, 0) ** 2 + np.maximum(up, 0) ** 2) + np.minimum(np.maximum(side, up), 0) - .0035).astype(F)
    m.shape(far, np.array((-.15, .17, -.13), F), np.array((.15, .31, .17), F), "cloth", None, .003)
    m.ring((0, .196, .020), .1040, .0100, "trim", None, .003)
    for i in range(n):
        a = i / n * 2 * np.pi
        r = .104 + .16 * .094
        m.ball((np.sin(a) * r, .297, .020 - np.cos(a) * r), .0135, "trim", None, .003)
        m.bead((np.sin(a) * .1155, .232, .020 - np.cos(a) * .1155), (.0125, .0150, .0070), "gem", None, facing((np.sin(a), 0, -np.cos(a))) @ clay.turned((90, 0, 0)), 8)
    return m


_FACE = {}


def _face(x, y, out=.0):
    """The place on the front of the face at (x, y), `out` metres off it, measured from the middle of the head."""
    if not _FACE:
        import hero
        head = hero.MODELS["hero_head_girl"]()
        xs, ys = np.linspace(-.20, .20, 41), np.linspace(-.12, .12, 25)
        gx, gy = np.meshgrid(xs, ys, indexing="ij")
        z = np.full(gx.shape, -.40)
        for _step in range(60):
            d = head._shape_at(np.stack([gx.ravel(), gy.ravel(), z.ravel()], 1).astype(F)).reshape(gx.shape)
            z = np.minimum(z + np.maximum(d, 0) * .8, .10)
        _FACE["z"], _FACE["x"], _FACE["y"] = z, xs, ys
    z, xs, ys = _FACE["z"], _FACE["x"], _FACE["y"]
    i, j = np.clip((x + .20) / .01, 0, 39.99), np.clip((y + .12) / .01, 0, 23.99)
    a, b, u, v = int(i), int(j), i % 1, j % 1
    at = z[a, b] * (1 - u) * (1 - v) + z[a + 1, b] * u * (1 - v) + z[a, b + 1] * (1 - u) * v + z[a + 1, b + 1] * u * v
    return np.array((x, y, at - out), F)


def _lens(m, s, outline, thick, paint, glass=None, out=.0095, streak=None, sharp=False):
    """One eye of a pair of glasses: a cord round `outline` (places on the face, on her right side) and perhaps a glass in it."""
    points = [_face(x * s, y, out) for x, y in outline]
    if sharp:
        for a, b in zip(points, points[1:] + points[:1]):
            m.tube([a, b], thick, paint, sides=5, per=1)
        for q in points:
            m.bead(q, thick * 1.05, paint, sides=6)
    else:
        m.tube(points + points[:1], thick, paint, sides=6, per=2)
    if glass:
        middle = np.mean(outline, axis=0)
        m.fin([_face(x * s, y, out - .001) for x, y in outline], glass, thick=.006, bow=_face(middle[0] * s, middle[1], out + .003))
    if streak:
        # A streak of light, the same way on both.
        x, y = np.mean(outline, axis=0)
        m.ribbon([_face(x * s - .016, y + .010, out + .0055), _face(x * s + .004, y - .016, out + .0055)], [(0, 0, -1), (0, 0, -1)], [.0070, .0055], .0008, streak, 1)


def _temples(m, paint, thick, x=.128, y=.012, bridge=.024, out=.0095):
    """The bridge over the nose and the arms back into the hair."""
    m.tube([_face(-bridge, y, out), _face(0, y + .007, out + .002), _face(bridge, y, out)], thick, paint, sides=5, per=3)
    for s in (-1, 1):
        m.tube([_face(x * s, y, out), _face((x + .030) * s, y + .004, out * .7), np.array((.200 * s, y + .006, -.060), F), np.array((.206 * s, y + .005, -.010), F), np.array((.176 * s, y + .002, .020), F)], thick, paint, sides=5, per=3)


def round_glasses():
    m = Hat("wear_round_glasses", tris=100)
    ring = [(.0765 + np.cos(a) * .0590, .000 + np.sin(a) * .0640) for a in np.linspace(0, 2 * np.pi, 13)[:-1]]
    for s in (-1, 1):
        _lens(m, s, ring, .0086, "cloth")
    _temples(m, "cloth", .0066, .1345, .010, .0205)
    return m


def sunglasses():
    """Dark glass with a streak of light across it."""
    m = Hat("wear_sunglasses", tris=100, lens=("4a4560", "2e2a42"), light=WHITE)
    outline = [(.020, .044), (.048, .054), (.092, .056), (.134, .050), (.139, .018), (.122, -.034), (.084, -.056), (.044, -.046), (.022, -.008)]
    for s in (-1, 1):
        _lens(m, s, outline, .0062, "cloth", "lens", streak="light")
    _temples(m, "cloth", .0054, .1385, .034, .0195)
    return m


def star_glasses():
    out = []
    for k in range(10):
        a = np.radians(90 + 36 * k)
        r = .0800 if k % 2 == 0 else .0420
        out.append((.0790 + np.cos(a) * r, np.sin(a) * r - .004))
    m = Hat("wear_star_glasses", tris=100, lens=YELLOW, light=WHITE)
    for s in (-1, 1):
        _lens(m, s, out, .0074, "cloth", "lens", streak="light", sharp=True)
    _temples(m, "cloth", .0060, .1500, .020, .0080)
    return m


# ------------------------------------------------------------ round the neck and on the back

def scarf():
    """A thick knitted scarf wound twice round the neck; its two ends are pieces of their own."""
    m = Wear("wear_scarf", tris=900, cell=.0098)
    for y, tilt, wide, thick in ((.602, (9, 0, 3), .108, .0310), (.638, (-4, 0, -4), .098, .0280)):
        m.ring((0, y, .002), wide, thick, "cloth", None, .004, tilt)
    # The knot, over her heart.
    m.ball((-.062, .588, -.112), (.0320, .0350, .0280), "cloth", melt=.006, turn=(0, 0, 20))
    m.loose.append((lambda p: np.ones(len(p), F), "chest"))
    return m


def scarf_end(name="wear_scarf_end", long=.170):
    """One end of a scarf: two stripes and a fringe."""
    m = Wear(name, tris=int(260 + long * 700), cell=.0090, worn=False, crease=.008)
    m.rope([(0, .006, 0), (0, -long * .5, -.004), (0, -long, 0)], [.0260, .0365, .0400], "cloth", None, .003, per=4, flat=((0, 0, 1), .32))
    m.slab((0, -long - .024, 0), (.12, .050, .08), None, None, .001, soft=.002, how="cut")
    for k in range(2):
        m.slab((0, -long * (.62 + .22 * k), 0), (.12, .016, .06), "trim", None, 0, soft=.001, how="paint")
    for k in range(5):
        x = (k - 2) * .0165
        m.tube([(x, -long + .004, 0), (x * 1.06, -long - .030, .002)], [.0058, .0046], "trim", sides=5, per=1)
    return m


def backpack():
    """A bag for everything found on the way: a lid with two buckles, a pocket, and two straps over the shoulders."""
    m = Wear("wear_backpack", tris=1900, cell=.0098, buckle=YELLOW, strap=WOOD)
    m.slab((0, .480, .150), (.200, .190, .100), "cloth", None, .004, (0, 0, 0), .040)
    # The lid hangs over it.
    m.slab((0, .548, .158), (.212, .084, .122), "trim", None, .004, (-6, 0, 0), .034)
    m.slab((0, .432, .206), (.136, .080, .040), "cloth", None, .004, (0, 0, 0), .016)
    m.slab((0, .4680, .210), (.144, .018, .046), "trim", None, .002, (0, 0, 0), .008)
    for s in (-1, 1):
        # A leather strap from the lid down to the pocket, and its buckle.
        x = .050 * s
        m.ribbon([(x, .575, .2170), (x, .545, .2255), (x, .512, .2245), (x, .490, .2150), (x, .474, .2340)], [(0, .6, 1), (0, .1, 1), (0, -.3, 1), (0, -.3, 1), (0, 0, 1)], .0100, .0055, "strap", 3)
        m.bead((x, .516, .2290), (.0150, .0135, .0070), "buckle", sides=8)
        m.rows = m._even([(r[0], r[1] + .003, r[2] + .003, r[3]) for r in SHIRT])
        m.band([(.066 * s, .560, True), (.064 * s, .600, True), (.062 * s, .6200, None, .000), (.064 * s, .596, False), (.070 * s, .555, False), (.082 * s, .500, False), (.092 * s, .455, False), (.0995 * s, .430, False)], .0120, .0050, "trim", .0050)
    m.rope([(-.030, .582, .150), (-.024, .606, .152), (.024, .606, .152), (.030, .582, .150)], .0090, "strap", None, .003, per=3)
    m.loose.append((lambda p: smooth(.075, .115, p[:, 2]), "chest"))
    return m


# ------------------------------------------------------------ what hangs from a necklace: its ring is at (0, 0, 0), it looks toward -z

GOLD = ("f0c75e", "c4953a")
CHARM = np.array((0, -.056, 0), F)


def _charm(what, make, **paints):
    m = Wear("wear_charm_" + what, tris=420, cell=.0046, worn=False, crease=.006, gold=GOLD, **paints)
    make(m)
    m.bead((0, -.004, 0), (.0075, .0085, .0060), "gold", sides=7)
    return m


def _heart(m):
    """A red cushion of a heart in a golden frame."""
    for paint, more, z, flat in (("gold", .0065, .0035, .40), ("cloth", 0, -.0040, .56)):
        for s in (-1, 1):
            m.rope([(0, -.099 - more * .4, z), (.0135 * s, -.076, z), (.0235 * s, -.049, z)], [.0055 + more, .0195 + more, .0245 + more], paint, None, .003, per=5, flat=((0, 0, 1), flat))


def _star(m):
    for k in range(5):
        a = np.radians(72 * k)
        m.rope([CHARM, CHARM + np.array((np.sin(a), np.cos(a), 0), F) * .050], [.0215, .0050], "cloth", None, .007, flat=((0, 0, 1), .62))
    m.bead(CHARM + (0, 0, -.0150), (.0115, .0115, .0060), "trim", sides=8)


def _moon(m):
    m.ball(CHARM, (.0430, .0430, .0140), "cloth")
    m.ball(CHARM + (.0200, .0080, 0), (.0340, .0340, .0500), None, None, .002, how="cut")
    m.bead(CHARM + (.0165, .0050, 0), .0110, "trim", sides=8)


def _flower(m):
    for k in range(5):
        a = np.radians(72 * k)
        m.ball(CHARM + np.array((np.sin(a), np.cos(a), 0), F) * .0265, (.0205, .0205, .0110), "cloth", None, .002)
    m.ball(CHARM + (0, 0, -.0060), (.0165, .0165, .0120), "middle", None, .001)
    for s in (-1, 1):
        m.ball((.0290 * s, -.0100, .001), (.0215, .0110, .0060), "trim", None, .002, (0, 0, -18 * s))


def _paw(m):
    m.ball(CHARM, (.0440, .0440, .0125), "cloth")
    m.ball(CHARM + (0, -.0130, -.0100), (.0205, .0165, .0080), "trim", None, .001)
    for k in range(4):
        a = (k - 1.5) * .55
        m.ball(CHARM + (np.sin(a) * .0285, -.0100 + np.cos(a) * .0325, -.0090), (.0085, .0108, .0066), "trim", None, .001)


MODELS = {
    "wear_dress": dress,
    "wear_bow": bow,
    "wear_ribbon": ribbon,
    "wear_socks": socks,
    "wear_strap_shoes": strap_shoes,
    "wear_sneakers": sneakers,
    "wear_tee": tee,
    "wear_long": long_shirt,
    "wear_polo": polo,
    "wear_hoodie": hoodie,
    "wear_string": string,
    "wear_blouse": blouse,
    "wear_sweater": sweater,
    "wear_tank": tank,
    "wear_tunic": tunic,
    "wear_shorts": shorts,
    "wear_trousers": trousers,
    "wear_rolled": rolled,
    "wear_leggings": leggings,
    "wear_skirt": skirt,
    "wear_tutu": tutu,
    "wear_pinafore": pinafore,
    "wear_dungarees": dungarees,
    "wear_dungaree_shorts": lambda: dungarees("wear_dungaree_shorts", SHORT_LEG[:-1] + [(-.108, .0650, .0675)], ("trim", .0055, .020), 1500),
    "wear_braces": braces,
    "wear_gown": gown,
    "wear_sundress": sundress,
    "wear_ninja_dress": ninja_dress,
    "wear_ninja_top": ninja_top,
    "wear_ninja_trousers": ninja_trousers,
    "wear_sash_end": sash_end,
    "wear_buttoned": buttoned,
    "wear_jean_jacket": jean_jacket,
    "wear_puffer": puffer,
    "wear_cardigan": cardigan,
    "wear_hood_jacket": hood_jacket,
    "wear_raincoat": raincoat,
    "wear_fur_coat": fur_coat,
    "wear_wind_jacket": wind_jacket,
    "wear_knee_socks": lambda: socks("wear_knee_socks", -.012, ((-.030, .0065), (-.050, .0065)), 900),
    "wear_tights": lambda: leggings("wear_tights", True),
    "wear_sandals": sandals,
    "wear_boots": boots,
    "wear_winter_boots": lambda: boots("wear_winter_boots", -.030, 1700, True),
    "wear_ballet": ballet,
    "wear_mittens": mittens,
    "wear_gloves": gloves,
    "wear_beanie": beanie,
    "wear_bobble": bobble,
    "wear_cap": cap,
    "wear_straw_hat": straw_hat,
    "wear_hat_ribbon": hat_ribbon,
    "wear_bucket_hat": bucket_hat,
    "wear_fisher_hat": fisher_hat,
    "wear_fisher_vest": fisher_vest,
    "wear_santa_hat": santa_hat,
    "wear_santa_tip": santa_tip,
    "wear_headband": headband,
    "wear_ninja_band": ninja_band,
    "wear_band_end": band_end,
    "wear_hair_bow": hair_bow,
    "wear_flower_wreath": flower_wreath,
    "wear_builder_helmet": builder_helmet,
    "wear_crash_helmet": crash_helmet,
    "wear_beret": beret,
    "wear_ear_flap_hat": ear_flap_hat,
    "wear_crown": crown,
    "wear_round_glasses": round_glasses,
    "wear_sunglasses": sunglasses,
    "wear_star_glasses": star_glasses,
    "wear_scarf": scarf,
    "wear_scarf_end": scarf_end,
    "wear_scarf_long": lambda: scarf_end("wear_scarf_long", .300),
    "wear_backpack": backpack,
    "wear_charm_heart": lambda: _charm("heart", _heart),
    "wear_charm_star": lambda: _charm("star", _star),
    "wear_charm_moon": lambda: _charm("moon", _moon),
    "wear_charm_flower": lambda: _charm("flower", _flower, middle=YELLOW),
    "wear_charm_paw": lambda: _charm("paw", _paw),
}
