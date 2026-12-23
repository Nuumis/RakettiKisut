"""The stalls of the market: one frame with a striped roof, and for each trade a sign and what lies on its counter.
props.gd puts them together (SETS): so each part has eight paints of its own, and the whole is still one draw."""
import numpy as np

from prop_kit import (CRUST, DARK, DENIM, HONEY, LEAF, LEMON, PINK, Prop, RED, ROPE, ROSE, TURF, WHITE, WICKER, WICKER2, WILLOW, WOOD2, WOOD3, YELLOW, heart, smooth, unit)
from props_food import GREEN, apple, pear
from props_market import ZINC, fish

W, D = 1.62, .92
TOP = .561          # the counter, whose middle is at z = -.285


def stall_bare():
    """The frame, the counter and the roof; its front is -Z, and whoever sells stands behind it."""
    m = Prop("stall_bare", {"one": RED, "two": WHITE, "wood": HONEY, "wood2": WOOD2, "front": TURF, "trim": LEMON})
    for s in (-1, 1):
        m.beam([(W / 2 * s, 0, -.40), (W / 2 * s, 1.520, -.40)], .055, .050, "wood", across=(1, 0, 0), edge=.008)
        m.beam([(W / 2 * s, 0, .40), (W / 2 * s, 1.800, .40)], .055, .050, "wood", across=(1, 0, 0), edge=.008)
        m.beam([(W / 2 * s, .30, -.40), (W / 2 * s, .30, .40)], .045, .030, "wood2", across=(0, 1, 0), edge=0)
        m.beam([(W / 2 * s, 1.485, -.42), (W / 2 * s, 1.785, .42)], .045, .030, "wood2", across=(0, 1, 0), edge=0)
        # Struts under the roof, bowed a little.
        m.beam([((W / 2 - .01) * s, 1.22, -.40), ((W / 2 - .10) * s, 1.42, -.40), ((W / 2 - .26) * s, 1.52, -.40)], .036, .028, "wood2", across=(0, 0, 1), edge=0, per=2)
    m.beam([(-W / 2 - .03, 1.500, -.41), (W / 2 + .03, 1.500, -.41)], .050, .036, "wood2", across=(0, 1, 0), edge=0)
    m.beam([(-W / 2 - .03, 1.785, .41), (W / 2 + .03, 1.785, .41)], .050, .036, "wood2", across=(0, 1, 0), edge=0)
    # The counter, and the boards of its front.
    for i, z in enumerate((-.425, -.285, -.145)):
        m.beam([(-W / 2 - .06, .545, z), (W / 2 + .06, .545, z)], .130, .030, ("wood", "wood2", "wood")[i], edge=.007, plain=True)
    many = 11
    for i in range(many):
        x = (i - (many - 1) / 2) * (W - .02) / many
        m.beam([(x, .055 + m.rng.uniform(-.008, .008), -.402), (x, .528, -.402)], (W - .02) / many - .008, .020, "front", across=(1, 0, 0), edge=.004, plain=True)
    # The roof, striped, with a hem of round tongues.
    stripes, w, z0, z1, y0, y1 = 10, W / 2 + .13, -.62, .50, 1.488, 1.865

    def fn(u, v):
        x = (2 * u - 1) * w
        sag = .020 * np.sin(v * np.pi) * np.cos(x / w * np.pi / 2)
        return (x, y0 + (y1 - y0) * v - sag, z0 + (z1 - z0) * v)
    m.sheet(fn, stripes, 4, lambda i, j: "one" if i % 2 else "two", thick=.006, under=None, rim=False)
    y0, y1, z0, z1 = y0 + .0057, y1 + .0057, z0 - .0019, z1 - .0019     # (the upper side of the cloth)
    with m.wind(y0, .14, .9):
        m.scallops(np.array([-w, y0, z0]), np.array([w, y0, z0]), (0, -.135, 0), stripes, ["two", "one"], trim="trim", out=(0, 0, -.02))
    for s in (-1, 1):
        a, b = np.array([w * s, y0, z0]), np.array([w * s, y1, z1])
        if s > 0:
            a, b = b, a
        m.scallops(a, b, (0, -.115, 0), 6, ["two", "one"] if s < 0 else ["one", "two"], trim="trim", out=(.026 * s, 0, 0), fine=3)
    m.scallops(np.array([w, y1, z1]), np.array([-w, y1, z1]), (0, -.060, 0), stripes, ["one", "two"], out=(0, 0, .008), fine=2, part=.3)
    m.wonky(.004)
    m.solid_box((0, .28, -.29), (W + .1, .56, .42))
    for s in (-1, 1):
        m.solid_post((W / 2 * s, 0, .40), .05, 1.5)
        m.solid_post((W / 2 * s, .5, -.40), .05, 1.0)
    m.marks["radius"] = [1.05]
    m.marks["top"] = [0, TOP, -.285]
    m.marks["seller"] = [0, 0, .25]
    return m


# ---- the round signs on the front

def _sign(kind, rim, paints):
    m = Prop("stall_sign_" + kind, {"rim": rim, "board": WHITE, **paints})
    m.lathe([(.146, -.008), (.147, .008), (.133, .014, "board"), (0, .014)], "rim", at=(0, .300, -.418), turn=(-90, 0, 0), sides=20, crease=35, closed=False)
    return m


def _on_sign(m, outline, paint, thick=.010, at=(0, 0), size=1.0):
    # (a cut board looks toward +Z: turned round, it is seen in a mirror, so it is drawn mirrored)
    m.cut([(-x * size, y * size) for x, y in outline][::-1], thick, paint, at=(at[0], .300 + at[1], -.432 - thick * .5), turn=(0, 180, 0), edge=.003, back=False)


def sign_heart():
    m = _sign("heart", YELLOW, {"red": RED})
    _on_sign(m, heart(.165), "red", at=(0, -.004))
    return m


def sign_apple():
    m = _sign("apple", YELLOW, {"red": RED, "leaf": TURF, "stem": DARK, "white": WHITE})
    half = [(.0, .048), (.036, .068), (.075, .048), (.082, .0), (.058, -.054), (.022, -.074), (0, -.066)]
    _on_sign(m, half + [(-x, y) for x, y in half[-2:0:-1]], "red", at=(0, -.010))
    m.ribbon([(0, .336, -.4425), (.006, .368, -.4425), (.018, .392, -.4425)], .012, "stem", up=(0, 0, -1), pointed=False)
    m.poly([(.010, .362, -.4425), (.030, .394, -.4425), (.068, .398, -.4425), (.046, .366, -.4425)], [(0, 1, 2, 3)], "leaf", away=(0, .3, 0))
    m.ribbon([(-.052, .284, -.4425), (-.056, .306, -.4425), (-.046, .326, -.4425)], .012, "white", up=(0, 0, -1))
    return m


def sign_bread():
    m = _sign("bread", RED, {"crust": CRUST, "flour": ("f3d9a2", "d3ae6c")})
    _on_sign(m, smooth([(-.100, -.030), (-.108, .010), (-.082, .046), (0, .062), (.082, .046), (.108, .010), (.100, -.030), (0, -.044)], 2), "crust")
    for x in (-.050, 0, .050):
        m.ribbon([(x - .020, .276, -.4435), (x + .002, .306, -.4435), (x + .012, .338, -.4435)], .015, "flour", up=(0, 0, -1))
    return m


def sign_fish():
    m = _sign("fish", RED, {"blue": DENIM, "pale": WHITE, "dark": DARK})
    body = [(-.112, .0), (-.082, .038), (-.030, .054), (.030, .040), (.066, .012), (.104, .046), (.096, .0), (.104, -.046), (.066, -.012), (.030, -.040), (-.030, -.050), (-.082, -.034)]
    _on_sign(m, body, "blue")
    m.spot((-.066, .312, -.4425), .022, .022, "pale", up=(0, 0, -1), sides=8)
    m.spot((-.068, .312, -.4435), .012, .012, "dark", up=(0, 0, -1), sides=6)
    m.ribbon([(-.036, .336, -.4425), (-.024, .302, -.4425), (-.036, .266, -.4425)], .008, "pale", up=(0, 0, -1))
    for x in (.0, .028):
        m.ribbon([(x, .316, -.4425), (x + .010, .302, -.4425), (x, .288, -.4425)], .006, "pale", up=(0, 0, -1))
    return m


def sign_flower():
    m = _sign("flower", TURF, {"red": ROSE, "yellow": YELLOW, "leaf": LEAF})
    for s in (-1, 1):
        m.poly([(.0, .262, -.4335), (.050 * s, .206, -.4335), (.092 * s, .212, -.4335), (.052 * s, .246, -.4335)], [(0, 1, 2, 3)], "leaf", away=(0, .23, 0))
    m.bloom((0, .312, -.4415), .170, "red", None, petals=6, turn=(-90, 0, 0), cup=.02, notch=.5, both=False)
    m.dome((0, .312, -.4400), .030, .012, "yellow", sides=9, rows=2, turn=(-90, 0, 0))
    return m


# ---- what lies on the counter

def _tray(m, x, wide=.48, deep=.30, lean=-25, y=.632, z=-.262):
    """A tray that leans toward the one who buys. What is put in it stands on y = .019 of its own frame: use with `with`."""
    frame = m.put((x, y, z), turn=(lean, 0, 0))
    with m.put((x, y, z), turn=(lean, 0, 0)):
        m.board((0, .012, 0), (wide - .02, .014, deep), "wood2", edge=0)
        for s in (-1, 1):
            m.board((0, .034, deep / 2 * s), (wide, .058, .014), "wood", edge=0)
            m.board(((wide / 2 - .007) * s, .034, 0), (.014, .058, deep), "wood", edge=0)
    return frame


def load_fruit():
    """Apples, pears and oranges in trays, and a bunch of bananas on a hook."""
    m = Prop("stall_load_fruit", {"wood": HONEY, "wood2": WOOD2, "red": RED, "green": GREEN, "yellow": ("f0cf58", "d2a63c"), "orange": ("ef9440", "c46a28"), "stem": DARK, "leaf": LEAF})
    rng = m.rng
    for i, x in enumerate((-.54, 0, .54)):
        with _tray(m, x):
            for k in range(14):
                # (rows of four and five, so that they lie in each other's gaps)
                row = 0 if k < 5 else (1 if k < 9 else 2)
                n = k - (0, 5, 9)[row]
                cx, cz = (n - (2 if row != 1 else 1.5)) * .087, (row - 1) * .084
                y = .020 + (.012 if row == 1 else 0)
                turn = (rng.uniform(-22, 22), 70 * k, rng.uniform(-22, 22))
                if i == 0:
                    apple(m, (cx, y, cz), .0435, "green" if k in (3, 10) else "red", "stem", turn=turn, sides=6, heap=True, leaf="leaf" if k in (6, 12) else None)
                elif i == 1:
                    pear(m, (cx, y, cz), .037, "green" if k % 4 == 1 else "yellow", "stem", turn=turn, sides=6, heap=True)
                else:
                    m.lathe([(.030, .008), (.044, .036), (.034, .066), (0, .078)], "orange", at=(cx, y, cz), sides=7, crease=80, closed=False)
                    m.spot((cx + .004, y + .078, cz), .016, .016, "leaf", sides=5, lift=.002)
    # The bananas hang from the beam.
    at = np.array([.40, 1.290, -.405])
    m.cord([at + (0, .200, 0), at + (0, .02, 0)], .006, "stem", sides=4, per=1)
    m.bead(at + (0, .012, 0), (.022, .020, .022), "stem", sides=6)
    for k in range(6):
        a = k * 1.05 + .4
        out = np.array([np.sin(a), 0, np.cos(a)])
        m.cord([at + (0, .010, 0), at + out * .050 + (0, -.030, 0), at + out * .066 + (0, -.095, 0), at + out * .044 + (0, -.150, 0)], [.008, .0185, .0185, .006], "yellow", sides=5, per=2, ends=False)
    m.wonky(.003)
    m.marks["radius"] = [1.0]
    return m


def load_bread():
    """Round loaves, long loaves in a basket, cinnamon rolls, and rings of rye bread that hang under the roof."""
    m = Prop("stall_load_bread", {"wood": HONEY, "wood2": WICKER2, "crust": CRUST, "gold": ("e2ad5e", "b57b39"), "flour": ("f6e3b4", "d6b67c"), "cinnamon": ("7d4527", "57301d"), "rye": ("a2714a", "734a2f"), "red": RED})
    rng = m.rng
    with _tray(m, -.54):
        for k, (x, z, y) in enumerate(((-.145, .062, 0), (0, .066, 0), (.145, .060, 0), (-.076, -.066, 0), (.076, -.068, 0), (.010, .004, .046))):
            with m.put((x, .019 + y, z), turn=(rng.uniform(-6, 6), rng.uniform(0, 180), rng.uniform(-6, 6))):
                m.lathe([(.050, 0), (.068, .016), (.063, .040), (.036, .058), (0, .063)], "crust" if k % 3 else "gold", sides=11, crease=80, closed=False)
                for turn in (0, 90):
                    with m.put(turn=(0, turn, 0)):
                        m.ribbon([(-.044, .053, 0), (-.018, .0625, 0), (.018, .0625, 0), (.044, .053, 0)], .013, "flour", lift=.003)
    # The basket with a red and white cloth over its edge.
    with m.put((0, TOP, -.280)):
        m.wicker([(.100, 0), (.114, .035), (.124, .075), (.131, .115), (.136, .150)], "wood", "wood2", sides=14, bump=.004, flat=.86, inside="wood2")
        m.hoop((0, .152, 0), .137, .010, "wood", sides=14, round_=5, flat=.86)

        def cloth(u, v):
            a = (u - .5) * 1.9 + np.pi
            r = (.128, .147, .150)[int(round(v * 2))]
            return (np.sin(a) * r, (.150, .166, .080)[int(round(v * 2))] - .018 * np.cos(a * 6) * (v > .9), np.cos(a) * r * .88)
        m.sheet(cloth, 8, 2, lambda i, j: "red" if (i + j) % 2 else "flour", thick=0, under=None, rim=False, crease=60, away=(0, .1, 0))
        for x, z, tip, turn, long in ((-.075, .030, -19, 30, .36), (.066, .040, 17, -20, .42), (.012, -.062, 4, 80, .35), (-.006, .062, -2, 60, .45)):
            with m.put((x * .7, .035, z * .7), turn=(-z * 190, turn, tip)):
                m.lathe([(.028, .02), (.035, .09), (.035, long * .74), (.024, long * .94), (0, long)], "crust" if turn % 60 else "gold", sides=8, crease=75, closed=False)
                for k in range(3):
                    y = long * (.50 + .14 * k)
                    for side in (0, 180):
                        with m.put(turn=(0, side - turn, 0)):
                            m.ribbon([(-.024, y, -.0275), (0, y + .014, -.0350), (.022, y + .026, -.0275)], .015, "flour", up=(0, 0, -1), lift=.002)
    with _tray(m, .54):
        for k in range(11):
            row = 0 if k < 4 else (1 if k < 7 else 2)
            n = k - (0, 4, 7)[row]
            x, z = (n - (1.5 if row != 1 else 1)) * .108, (row - 1) * .092
            with m.put((x, .019, z), turn=(rng.uniform(-5, 5), rng.uniform(0, 360), rng.uniform(-5, 5))):
                m.lathe([(.042, 0), (.051, .016), (.046, .036), (.020, .044), (0, .043)], "gold", sides=9, crease=80, closed=False)
                spiral = [(np.sin(a) * r, .0375 + .0075 * (1 - r / .042) ** .6, np.cos(a) * r) for a, r in zip(np.linspace(0, 9.6, 11), np.linspace(.041, .004, 11))]
                m.ribbon(spiral, .008, "cinnamon", lift=.004)
                if k % 2 == 0:
                    m.dome((.012, .043, .010), .009, .007, "flour", sides=5, rows=1)
    # Flat rounds of rye bread with a hole in the middle, each on a loop of string.
    for x, drop, turn in ((-.60, .235, 8), (-.35, .275, -12), (.36, .245, 14), (.61, .285, -6)):
        c = np.array([x, 1.480 - drop, -.408])
        m.cord([(x - .012, 1.470, -.412), c + (0, .022, 0), (x + .012, 1.470, -.412)], .0035, "flour", sides=3, per=1, ends=False)
        with m.put(c - (0, .020, 0), turn=(-90, 0, turn)):
            m.lathe([(.022, -.009), (.050, -.013), (.092, -.011), (.100, 0), (.092, .011), (.050, .013), (.022, .009), (.022, -.009)], "rye", sides=14, crease=60, closed=False)
            for k in range(10):
                # (pricked with a fork)
                a = k * .628 + x
                for s in (-1, 1):
                    m.spot((np.sin(a) * (.050 + .020 * (k % 2)), .0128 * s, np.cos(a) * (.050 + .020 * (k % 2))), .009, .009, "cinnamon", up=(0, s, 0), sides=4, lift=.0012)
    m.wonky(.003)
    m.marks["radius"] = [1.0]
    return m


def load_fish():
    """Fish on broken ice with halves of lemon, and three little ones on a string: a cat's dream."""
    m = Prop("stall_load_fish", {"wood": HONEY, "wood2": WOOD2, "ice": ("e8f3ea", "a9cbc6"), "blue": ("7d9fb8", "4f7391"), "rose": ("ee9a86", "c26a62"), "green": ("8dbf8b", "5a916c"), "lemon": YELLOW, "dark": DARK})
    rng = m.rng
    with _tray(m, 0, wide=1.60, deep=.345, lean=-24, y=.640, z=-.268):
        m.board((0, .034, 0), (1.565, .036, .325), "ice", edge=0)
        for k in range(46):
            # (more of it along the edges)
            x, z = rng.uniform(-.75, .75), rng.choice([-1, 1]) * (.155 - rng.uniform(0, .06))
            r = rng.uniform(.020, .036)
            with m.put((x, .052, z), turn=(rng.uniform(-30, 30), rng.uniform(0, 90), rng.uniform(-30, 30))):
                m.pillow([(-r, 0, r), (r, 0, r), (r * .9, 0, -r), (-r, 0, -r * .8)], r, "ice", soft=.30, round_=False)
        kinds = (("blue", "ice"), ("rose", "ice"), ("green", "lemon"), ("blue", "ice"), ("rose", "ice"), ("blue", "ice"), ("green", "lemon"))
        for i, (back, belly) in enumerate(kinds):
            fish(m, (-.640 + .212 * i + rng.uniform(-.008, .008), .060, .004), (0, 52 + rng.uniform(-5, 5), -9), .345 + .035 * (i % 3 == 1), back, belly, back)
        for x, z, tip in ((-.500, -.128, 20), (-.065, -.130, -12), (.375, -.126, 16), (-.292, .128, 6), (.590, .130, -10)):
            with m.put((x, .056, z), turn=(tip - 10, 0, tip)):
                m.lathe([(.022, 0), (.036, .022), (.0325, .0245, "ice"), (.0275, .0250, "lemon"), (0, .0250)], "lemon", sides=10, crease=45, closed=False)
                for k in range(3):
                    a = k * np.pi / 3
                    m.ribbon([(np.sin(a) * .026, .0250, np.cos(a) * .026), (-np.sin(a) * .026, .0250, -np.cos(a) * .026)], .0035, "ice", pointed=False, lift=.001)
    # A string from post to post, and what every cat looks at.
    line = [np.array([-.80, 1.400, -.415]), np.array([-.30, 1.365, -.420]), np.array([.10, 1.358, -.420]), np.array([.80, 1.400, -.415])]
    m.cord(line, .0045, "lemon", sides=3, per=3, ends=False)
    for x, back, belly, turn, long in ((-.40, "rose", "ice", 5, .190), (-.16, "blue", "ice", -7, .215), (.08, "green", "lemon", 4, .180)):
        y = 1.362 - long * .5
        fish(m, (x, y, -.420), (-90, 0, turn), long, back, belly, back, whole=True)
    m.wonky(.003)
    m.marks["radius"] = [1.0]
    return m


def _bunch(m, at, kind, paints, high=.30, wide=.10):
    """A zinc bucket full of one kind of flower."""
    rng = m.rng
    with m.put(at, turn=(0, rng.uniform(0, 360), 0)):
        m.lathe([(.070, 0), (.090, .136), (.096, .141), (.094, .152), (.080, .148), (.076, .124)], "zinc", sides=11, crease=38, closed=False)
        m.lathe([(.080, .130), (0, .150)], "leaf2", sides=8, closed=False)
        with m.wind(.15, -high * .9, .8):
            narrow = kind == "spike"
            for k in range(10):
                a = k * 2.39996 + .8
                out = np.array([np.sin(a), 0, np.cos(a)])
                m.leaf(out * .040 + (0, .13, 0), out * rng.uniform(.100, .155) + (0, .13 + high * rng.uniform(.34, .72), 0), .026 if narrow else .060, "leaf" if k % 2 else "leaf2", bow=.16)
            many = {"tulip": 13, "daisy": 10, "rose": 9, "spike": 15}[kind]
            for k in range(many):
                a = k * 2.39996
                q = wide * np.sqrt((k + .3) / many)
                out = np.array([np.sin(a), 0, np.cos(a)])
                tip = out * q * 1.32 + (0, .13 + high * (1 - .50 * (q / wide) ** 2) + rng.uniform(-.015, .015), 0)
                m.cord([out * q * .5 + (0, .13, 0), tip], .0045, "leaf2", sides=3, per=1, ends=False)
                tilt = (34 if kind in ("tulip", "spike") else 52) * q / wide
                paint = paints[k % len(paints)]
                with m.put(tip, turn=(tilt * np.cos(a), 0, -tilt * np.sin(a))):
                    if kind == "tulip":
                        m.lathe([(.006, -.012), (.031, .014), (.019, .055), (0, .046)], paint, sides=6, crease=60, closed=False)
                    elif kind == "daisy":
                        m.bloom((0, 0, 0), .098, paint, "yellow", petals=7, cup=.10, notch=.45)
                    elif kind == "rose":
                        # A round head: the outer petals, and a rolled bud in the middle of another shade.
                        m.lathe([(.008, -.030), (.045, .006), (.028, .022)], paint, sides=8, folds=4, deep=[0, .12, .10], crease=60, closed=False)
                        m.lathe([(.030, .016), (.017, .034), (0, .022)], paints[(k + 1) % len(paints)], sides=6, crease=40, closed=False)
                    else:
                        m.lathe([(.006, -.070), (.0190, -.044), (.0130, -.016), (.0165, .004), (0, .052)], paint, sides=5, crease=60, closed=False)


def load_flowers():
    """Buckets of cut flowers on the counter, and two in front of it."""
    m = Prop("stall_load_flowers", {"zinc": ZINC, "leaf": WILLOW, "leaf2": LEAF, "red": RED, "yellow": YELLOW, "white": WHITE, "violet": ("9a7fb8", "6d5689"), "rose": PINK})
    _bunch(m, (-.62, TOP, -.290), "daisy", ["white"], .25)
    _bunch(m, (-.21, TOP, -.270), "rose", ["rose", "red"], .23)
    _bunch(m, (.20, TOP, -.295), "spike", ["violet"], .31)
    _bunch(m, (.61, TOP, -.275), "tulip", ["yellow", "yellow", "red"], .25)
    _bunch(m, (-.56, 0, -.640), "tulip", ["red", "rose", "red"], .30)
    _bunch(m, (.50, 0, -.655), "rose", ["white", "yellow"], .25)
    m.solid_post((-.56, 0, -.640), .10, .25)
    m.solid_post((.50, 0, -.655), .10, .25)
    m.marks["radius"] = [1.0]
    return m


MODELS = {"prop_stall_bare": stall_bare, "prop_stall_sign_heart": sign_heart, "prop_stall_sign_apple": sign_apple, "prop_stall_sign_bread": sign_bread, "prop_stall_sign_fish": sign_fish,
          "prop_stall_sign_flower": sign_flower, "prop_stall_load_fruit": load_fruit, "prop_stall_load_bread": load_bread, "prop_stall_load_fish": load_fish, "prop_stall_load_flowers": load_flowers}
