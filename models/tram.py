"""The second railway: the honey-coloured tram with the face of a cat, its trailer, and the long
wooden bridge they run on. (The steam train is in railway.py, whose helpers are used here.)
scripts/train_car.gd puts the cars together, scripts/bridge_train.gd the bridge. The bell and the
luggage of all the stations are here too.
"""
import numpy as np

from rail_kit import *
from rail_kit import Rail, arch, bent, ellipse, inset, rrect, scallops, smooth, unit
from railway import EAVES, FLOOR, HIGH, LAMP_AT, WAGON_WHEEL, floor, frame_line, hang, lump, pair, vault, whistle_cords

SLAT, SLAT2 = ("dda45f", "a9703f"), ("d09350", "9a6539")
PAINTS = {"wood": SLAT, "wood2": SLAT2, "cream": CREAM, "teal": TEAL, "dark": DARK, "brass": BRASS, "rose": ROSE, "soot": SOOT}
ahead = (-90, 0, 0)      # turns a turned thing so that its top looks forward (-Z)
WIRE = 3.05              # the wire over the line, above the rails (bridge_train.gd has it too)
WIDE = 1.25
AXLE_Z = .74


# ------------------------------------------------------------ the shell of a tram

def plan(z0, z1, r, bow, seg=4, step=.14):
    """Its outline from above, as places (x, z): round corners, bowed ends, points close enough for the slats."""
    o = rrect(WIDE, z1 - z0, r, seg)
    out = []
    for i in range(len(o)):
        a, b = o[i], o[(i + 1) % len(o)]
        n = max(1, int(round(np.hypot(*(b - a)) / step)))
        t = [k / n for k in range(n)]
        long = np.hypot(*(b - a))
        if long > .2:   # (close to a corner, so that its roundness does not shade the whole wall)
            t = sorted(set(t + [.03 / long, 1 - .03 / long]))
        out += [a + (b - a) * k for k in t]
    out = np.array(out)
    out[:, 1] += (z0 + z1) / 2
    k = 1 - (2 * out[:, 0] / WIDE) ** 2
    out[:, 1] += np.where(out[:, 1] < z0 + .02, -bow * k, np.where(out[:, 1] > z1 - .02, bow * k, 0))
    return out


def shell(m, path, section, paint, closed=True, crease=40):
    """A wall that follows `path` ((x, z) places, going round as rrect does). `section` is the outline of its cut:
    (metres outward, height), up the outer side and down the inner one. `paint(step, side)`."""
    p = np.asarray(path, float)
    if closed:
        way = np.roll(p, -1, 0) - np.roll(p, 1, 0)
    else:
        way = np.gradient(p, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    out = np.stack([way[:, 1], -way[:, 0]], 1)
    rings = [[(x + a * o, y, z + b * o) for o, y in section] for (x, z), (a, b) in zip(p, out)]
    if closed:
        rings.append(rings[0])
    m.loft(rings, paint, (not closed, not closed), crease)
    return out


def slats(j, i):
    return "wood" if j % 2 else "wood2"


def upright(m, x, z, nx, nz, y0=1.02, y1=1.76, wide=.075, brackets=(1, 1)):
    """A post between two windows, with a small round bracket to each side at its top."""
    m.bar([(x - nx * .025, y0, z - nz * .025), (x - nx * .025, y1, z - nz * .025)], wide, .055, "cream", across=(-nz, 0, nx), edge=0)
    turn = np.degrees(np.arctan2(nx, nz))
    for s, on in zip((-1, 1), brackets):
        if on:
            a = np.linspace(0, np.pi / 2, 5)
            r = .13
            line = [(0, 0)] + [(r - r * np.sin(t), -r + r * np.cos(t)) for t in a]
            line = np.array([(s * (x_ + wide * .5 - .004), y_) for x_, y_ in line])
            m.cut(line, .04, "cream", (x - nx * .025, y1 - .015, z - nz * .025), (0, turn, 0), edge=0)


def lid(m, path, rows, paints, cap="teal"):
    """A roof over the outline `path`: `rows` are (how wide, height) from the eaves up."""
    p = np.asarray(path, float)
    mid = (p[:, 1].min() + p[:, 1].max()) / 2
    rings = []
    for s, y in rows:
        rings.append([(x * s, y, mid + (z - mid) * (1 - (1 - s) * .42)) for x, z in p][::-1])
    m.loft(rings, lambda j, i: paints[j], (True, cap), 34)


def undercarriage(m, ends, rods=True):
    for s in (False, True):
        with m.put(mirror=s):
            if rods:
                m.tube([(.52, .42, -1.05), (.52, .30, -.40), (.52, .30, .40), (.52, .42, 1.05)], .014, "brass", per=1, sides=5)
            for z in (-AXLE_Z, AXLE_Z):
                m.board((.535, .27, z), (.06, .26, .16), "soot", edge=.018)
                m.lathe([(.040, 0), (.040, .014), (0, .022)], "brass", (.565, WAGON_WHEEL, z), (0, 0, -90), 8)
    for z in ends:
        m.board((0, .42, z), (.07, .06, .24), "soot", edge=.012)
        m.lathe([(.05, -.02), (.05, .02)], "brass", (0, .42, z + np.sign(z) * .12), sides=8)


def tram():
    m = Rail("rail_tram", PAINTS)
    p, fine = plan(-1.40, 1.28, .30, .10, 3, .32), plan(-1.40, 1.28, .30, .10)
    # Skirt, slats, a teal waist, the band over the windows.
    shell(m, p, [(-.02, .36), (.012, .39), (.012, .50), (-.05, .50), (-.05, .36)], lambda j, i: "teal")
    shell(m, fine, [(0, .50), (0, .97), (-.05, .97), (-.05, .50)], slats)
    shell(m, p, [(.022, .955), (.034, .975), (.034, 1.025), (.022, 1.045), (-.07, 1.045), (-.07, .955)], lambda j, i: "teal")
    shell(m, p, [(.010, .535), (.010, .555), (-.01, .555), (-.01, .535)], lambda j, i: "cream")
    shell(m, p, [(0, 1.74), (0, 1.92), (-.05, 1.92), (-.05, 1.74)], lambda j, i: "cream")
    m.cut(np.array([(x, -z) for x, z in p])[::-1] * .97, .04, "dark", (0, .53, 0), (-90, 0, 0), edge=0)
    # The posts between the windows: two big ones in front, like eyes.
    f = -1.50
    upright(m, 0, f, 0, -1, wide=.085)
    for s in (-1, 1):
        upright(m, s * .535, -1.312, s * .71, -.71, wide=.09, brackets=(1, 0) if s > 0 else (0, 1))
        for z in (-.93, -.35, .23, .78):
            upright(m, s * .625, z, s, 0)
        upright(m, s * .535, 1.19, s * .71, .71, wide=.09)
    upright(m, 0, 1.38, 0, 1, wide=.085)
    # The doors, with a round-topped panel and a brass handle.
    for s in (-1, 1):
        with m.put(mirror=s < 0):
            m.cut(rrect(.46, .46, .03, 1), .03, "teal", (.632, .745, .505), (0, 90, 0), edge=.008)
            frame_line(m, .36, .34, "cream", (.648, .745, .505), (0, 90, 0), .016, .06, .006)
            m.tube([(.655, .87, .32), (.69, .89, .32), (.69, 1.00, .32), (.655, 1.02, .32)], .012, "brass", per=1, sides=5)
            m.board((.72, .24, .505), (.20, .028, .44), "wood2", edge=.007)
            for z in (.33, .68):
                m.bar([(.62, .42, z), (.74, .22, z)], .024, .02, "soot", across=(0, 0, 1), edge=0)
            m.paw(.20, "brass", (.636, .745, -.42), (0, 90, 0), .012)
    # The face: the lamp is its nose; whiskers, a bow of brass under it, and two ears on the roof.
    m.lathe([(.205, 0, "teal"), (.225, .03), (.225, .06, "brass"), (.185, .075), (.178, .15), (.198, .155), (.198, .185), (.17, .19), (.165, .150, "cream"), (0, .150)], "brass", (0, .765, f + .03), ahead, 18)
    front = lambda x: -1.40 - .10 * (1 - (2 * x / WIDE) ** 2) - .012
    for s in (-1, 1):
        for dy, x1, t in ((.055, .47, .085), (0, .49, .0), (-.055, .47, -.085)):
            m.tube([(s * .235, .765 + dy * .6, front(.235)), (s * .36, .765 + dy + t * .15, front(.36) - .004), (s * x1, .765 + dy + t * .45, front(x1) + .016)], [.011, .010, .005], "cream", per=2, sides=5)
        ear = np.array([(-.17, 0), (.17, 0), (.155, .06), (.05, .33), (.0, .355), (-.05, .32), (-.165, .05)])
        with m.put((s * .37, 2.00, -1.06), (8, 0, -16 * s)):
            m.cut(smooth(ear, 2), .085, "teal", (0, 0, 0), (0, 180, 0), edge=.022)
            m.cut(smooth(ear * (.56, .60) + (0, .045), 2), .012, "rose", (0, 0, -.044), (0, 180, 0), edge=0, back=False)
    m.bar([(-.50, .40, -1.40), (-.25, .355, -1.555), (0, .34, -1.60), (.25, .355, -1.555), (.50, .40, -1.40)], [.10, .12, .13, .12, .10], .06, "soot", across=(0, 1, 0), per=3, edge=.012)
    for x in (-.28, .28):
        m.lathe([(.045, 0), (.045, .05), (.075, .056, "brass"), (.075, .072), (0, .085)], "brass", (x, .37, -1.56), ahead, 10)
    # The board over the windows: day town and night town, a sun and a moon on their way over the sky.
    m.cut(rrect(.62, .22, .08, 3), .05, "teal", (0, 2.02, -1.475), (0, 180, 0), edge=.014)
    m.cut(inset(rrect(.62, .22, .08, 3), .022), .012, "cream", (0, 2.02, -1.503), (0, 180, 0), edge=0, back=False)
    rays = np.array([((.072 if k % 2 else .050) * np.cos(k * np.pi / 8), (.072 if k % 2 else .050) * np.sin(k * np.pi / 8)) for k in range(16)])
    m.cut(rays, .010, "brass", (.17, 2.02, -1.512), (0, 180, 0), edge=0, back=False)
    a = np.linspace(-2.2, 2.2, 9)
    moon = np.array([(-.062 * np.cos(t), .062 * np.sin(t)) for t in a] + [(-.030 - .042 * np.cos(t) * .8 + .035, .052 * np.sin(t)) for t in a[::-1][1:-1]])
    m.cut(moon, .010, "teal", (-.17, 2.02, -1.512), (0, 180, 0), edge=0, back=False)
    m.bar([(-.07, 2.02, -1.510), (.07, 2.02, -1.510)], .016, .010, "wood2", across=(0, 1, 0), edge=0)
    # Roof.
    lid(m, p, [(1.03, 1.90), (1.085, 1.915), (1.085, 1.945), (1.05, 1.965), (.95, 2.03), (.78, 2.085), (.50, 2.125), (.22, 2.14)], ["cream", "cream", "cream", "teal", "teal", "teal", "teal"])
    m.cut(np.array([(x * .96, -z * .97) for x, z in p])[::-1], .02, "cream", (0, 1.90, 0), (-90, 0, 0), edge=0)
    for z in (-.42, .02, .98):
        m.lathe([(.055, 0), (.055, .05), (.080, .055), (.075, .085), (0, .10)], "cream", (0, 2.12, z), sides=9)
    # The pole that takes its strength from the wire: a sprung foot, a long rod, a small wheel.
    m.rbox((0, 2.13, .42), (.24, .06, .34), .02, "soot")
    m.tube([(0, 2.20, .42), (0, 2.28, .50), (0, 2.42, .66), (0, WIRE - .06, 1.46)], [.038, .030, .020, .013], "brass", per=2, sides=6)
    for x in (-.07, .07):
        m.tube([(x, 2.19, .30), (x * .6, 2.30, .53)], .014, "soot", per=1, sides=5)
    m.lathe([(.050, -.022), (.034, -.006), (.034, .006), (.050, .022)], "soot", (0, WIRE - .045, 1.47), (0, 0, 90), 10)
    # Inside: the driver's stool, the brass wheel he turns, a bench across the back with a cushion.
    m.lathe([(.05, 0), (.05, .06), (.20, .075), (.20, .115, "rose"), (.185, .150), (0, .155)], "wood2", (0, .55, -.62), sides=12)
    m.lathe([(.06, 0), (.045, .36), (.10, .37, "brass"), (.10, .41), (0, .42)], "soot", (0, .55, -1.12), sides=10)
    m.tube([(0, .97, -1.12), (.0, 1.0, -1.12), (.15, 1.02, -1.08)], .014, "brass", per=1, sides=5)
    m.board((0, .74, .98), (1.0, .06, .38), "wood", edge=.012)
    m.board((0, .63, .98), (.94, .18, .30), "wood2", edge=.012)
    m.rbox((0, .77, .98), (.92, .06, .34), .024, "rose", corner=.06)
    undercarriage(m, (1.44,), False)
    m.mark("driver", (0, .705, -.62))
    m.mark("lamp", (0, .765, -1.66))
    m.mark("spark", (0, WIRE, 1.47))
    return m


def tram_glow():
    m = Rail("rail_tram_glow", {"glow": YELLOW})
    m.lathe([(.165, 0), (.13, .028), (.07, .042), (0, .046)], "glow", (0, .765, -1.622), ahead, 16)
    # A row of small lamps under the ceiling.
    for z in (-.95, -.30, .35, .95):
        m.lathe([(0, -.06), (.045, -.045), (.055, 0)], "glow", (0, 1.89, z), sides=8)
    m.lathe([(.05, 0), (.04, .012), (0, .018)], "glow", (.40, .76, 1.36), (90, 0, 0), 9)
    return m


def tram_gear(name="rail_tram_gear"):
    m = Rail(name, {"tyre": SOOT, "red": TEAL, "brass": BRASS})
    for k, z in enumerate((-AXLE_Z, AXLE_Z)):
        pair(m, "axle%d" % (k + 1), WAGON_WHEEL, z, 6, 15, wide=.08)
    return m


def trailer():
    m = Rail("rail_trailer", PAINTS)
    floor(m)
    whole = plan(-1.185, 1.185, .20, .03, 3, .6)

    def half(path, end):
        """Half of the outline: from one doorway round the end to the other."""
        q = np.array([q for q in path if q[1] * end > .44])
        q = np.roll(q, -np.argmax(np.hypot(*(q - np.roll(q, 1, 0)).T)), 0)
        door = lambda a: (np.sign(a[0]) * WIDE / 2, end * .43)
        return np.vstack([[door(q[0])], q, [door(q[-1])]])
    for end in (-1, 1):
        part, fine = half(whole, end), half(plan(-1.185, 1.185, .20, .03), end)
        shell(m, part, [(-.01, .44), (.012, .46), (.012, .60), (-.05, .60), (-.05, .44)], lambda j, i: "teal", False)
        shell(m, fine, [(0, .60), (0, 1.01), (-.05, 1.01), (-.05, .60)], slats, False)
        shell(m, part, [(.022, .985), (.034, 1.005), (.034, 1.055), (.022, 1.075), (-.07, 1.075), (-.07, .985)], lambda j, i: "teal", False)
        shell(m, part, [(.010, .64), (.010, .66), (-.01, .66), (-.01, .64)], lambda j, i: "cream", False)
        for s in (-1, 1):
            upright(m, s * .625, end * .465, s, 0, 1.05, wide=.085)
            upright(m, s * .625, end * .82, s, 0, 1.05, wide=.06)
            upright(m, s * .565, end * 1.135, s * .71, end * .71, 1.05, wide=.09)
            # The post of the doorway goes down to the floor, with a brass pole to hold on to.
            m.bar([(s * .60, .60, end * .455), (s * .60, 1.06, end * .455)], .06, .06, "cream", edge=.008)
            m.tube([(s * .655, .74, end * .47), (s * .70, .78, end * .47), (s * .70, 1.44, end * .47), (s * .655, 1.48, end * .47)], .013, "brass", per=1, sides=5)
        upright(m, 0, end * 1.215, 0, end, 1.05, wide=.07)
        m.paw(.20, "brass", (0, .81, end * 1.218), (0, 0 if end > 0 else 180, 0), .012)
    shell(m, whole, [(0, 1.74), (0, 1.92), (-.05, 1.92), (-.05, 1.74)], lambda j, i: "cream")
    for s in (False, True):
        with m.put(mirror=s):
            for y, x in ((.17, .735), (.39, .685)):
                m.board((x, y, 0), (.17, .028, .74), "wood2", edge=.007)
            for z in (-.32, .32):
                m.bar([(.62, .56, z), (.70, .38, z), (.78, .16, z)], .024, .02, "soot", across=(0, 0, 1), edge=0)
    undercarriage(m, (-1.30, 1.30))
    m.lathe([(.05, 0), (.055, .02), (.055, .07, "brass"), (.066, .08), (.066, .095), (0, .10)], "soot", (.40, 1.20, 1.215), (90, 0, 0), 10)
    # Inside: slatted benches with a cushion, rods with straps, a basket of apples on the way to the other town.
    m.board((0, .76, .945), (1.10, .28, .36), "wood2", edge=.012)
    for k in range(4):
        m.board((0, .905, .775 + k * .105), (1.12, .035, .085), "wood" if k % 2 else "wood2", edge=.010)
    for x in (-.29, .29):
        m.rbox((x, .920, .94), (.44, .062, .36), .026, "rose", corner=.07)
    for y in (1.10, 1.20, 1.30):
        m.board((0, y, 1.135), (1.02, .07, .03), "wood" if y != 1.20 else "wood2", edge=.010)
    m.board((.325, .765, -.93), (.44, .28, .36), "wood2", edge=.012)
    m.rbox((.325, .900, -.92), (.48, .070, .42), .028, "teal", corner=.06)
    for x in (-.33, .33):
        m.tube([(x, EAVES - .10, -1.12), (x, EAVES - .10, 1.12)], .012, "brass", per=1, sides=5)
        for z in (-.98, -.66, -.34):
            m.bar([(x, EAVES - .095, z), (x, EAVES - .25, z)], .030, .008, "dark", across=(0, 0, 1), edge=0)
            m.hoop([(.040, .006), (.046, 0), (.040, -.006), (.034, 0)], "cream", (x, EAVES - .285, z), (0, 0, 90), 7)
    m.lathe([(.10, 0), (.15, .12), (.155, .15), (.135, .15), (.12, .10), (0, .10)], "wood", (-.38, FLOOR, -.95), sides=12)
    for k in range(6):
        a = k * 1.05
        m.bead((-.38 + .075 * np.cos(a) * (k > 0), FLOOR + .15 + .035 * (k == 0), -.95 + .075 * np.sin(a) * (k > 0)), .045, "rose", sides=7)
    m.cut(rrect(1.04, .70, .06, 2), .012, "teal", (0, FLOOR + .004, 0), (-90, 0, 0), edge=0, back=False)
    m.cut(rrect(.92, .58, .05, 2), .004, "cream", (0, FLOOR + .012, 0), (-90, 0, 0), edge=0, back=False, holes=[rrect(.86, .52, .04, 2)])
    for z in (-1, 1):
        m.bar([(0, EAVES - .02, z * 1.16), (0, EAVES - .02, z * 1.035)], .022, .022, "brass", edge=0)
        m.lathe([(.026, -.012), (.026, .012)], "brass", (0, EAVES - .035, z * 1.055), (0, 0, 90), 9)
    m.mark("lamp", LAMP_AT)
    return m


def trailer_roof():
    m = Rail("rail_trailer_roof", {"teal": TEAL, "cream": CREAM, "wood": SLAT2, "dark": DARK, "brass": BRASS, "rose": ROSE})
    p = plan(-1.185, 1.185, .20, .03, 3, .6)
    lid(m, p, [(1.05, 1.90), (1.12, 1.915), (1.12, 1.945), (1.08, 1.965), (.97, 2.03), (.80, 2.08), (.52, 2.115), (.22, 2.13)], ["cream", "cream", "cream", "teal", "teal", "teal", "teal"], "teal")
    m.cut(np.array([(x * 1.0, -z) for x, z in p])[::-1], .02, "wood", (0, 1.915, 0), (-90, 0, 0), edge=0)
    # A roof rack with a rolled rug and a suitcase, and two small vents.
    for z in (-.85, .85):
        m.lathe([(.055, 0), (.055, .05), (.080, .055), (.075, .085), (0, .10)], "cream", (0, 2.11, z), sides=9)
    for x in (-.36, .36):
        m.bar([(x, 2.20, -.45), (x, 2.20, .55)], .022, .022, "brass", edge=0)
        for z in (-.42, .05, .52):
            m.bar([(x, 2.05, z), (x, 2.20, z)], .018, .018, "brass", edge=0)
    m.rbox((-.05, 2.12, .28), (.50, .16, .32), .03, "rose", (0, 8, 0))
    for x in (-.16, .08):
        m.board((x - .01, 2.20, .28), (.03, .168, .328), "dark", (0, 8, 0), edge=0)
    m.lathe([(0, 0), (.085, 0, "cream"), (.085, .62, "teal"), (0, .62)], "teal", (-.31, 2.20, -.22), (0, 0, -90), 10)
    return m


def trailer_swing():
    m = Rail("rail_trailer_swing", {"brass": BRASS, "teal": TEAL, "cream": CREAM})
    hang(m)
    with m.put(LAMP_AT, bone="lamp"):
        m.bar([(0, 0, 0), (0, -.09, 0)], .014, .014, "brass", edge=0)
        m.lathe([(.055, -.13), (.075, -.115), (.03, -.085), (0, -.08)], "brass", sides=10)
    whistle_cords(m, "teal", "cream", "brass")
    return m


def trailer_glow():
    m = Rail("rail_trailer_glow", {"glow": YELLOW})
    hang(m)
    m.bone("still", None, (0, 0, 0))
    with m.put(LAMP_AT, bone="lamp"):
        m.lathe([(0, -.245), (.055, -.23), (.082, -.185), (.070, -.140), (.055, -.13)], "glow", sides=10)
    with m.put(bone="still"):
        m.lathe([(.056, 0), (.04, .012), (0, .018)], "glow", (.40, 1.20, 1.315), (90, 0, 0), 9)
    return m


# ------------------------------------------------------------ the long bridge
# A bay is as long as the way from one pair of legs to the next. y = 0 is the smooth height of the line, z along it.

BAY = 2 * np.pi * HIGH / 88
DECK, DECK_TOP = 2.10, .02
WOODS = {"wood": PLANKS, "wood2": PLANKS2, "new": PLANKS3, "dark": WOOD2, "deep": DARK, "teal": TEAL, "moss": MOSS, "iron": SOOT}


def moss(m, at, wide, high, long, turn=0):
    """A flat cushion of moss: a few soft lumps that run into each other."""
    size = np.array((wide, high, long)) / 2
    k = int(np.argmax(size))
    many = 3 if size[k] > .22 else 1
    with m.put(at, (0, turn, 0)):
        for i in range(many):
            t = (i - (many - 1) / 2) / max(many, 1) * 1.35
            shift = np.zeros(3)
            shift[k] = t * size[k]
            part = size * m.rng.uniform(.72, 1.05, 3)
            if many > 1:
                part[k] = size[k] * m.rng.uniform(.42, .60)
            m.bead(shift, part, "moss", sides=6)


def bay(which):
    m = Rail("bridge_bay_" + which, WOODS)
    m.rng = np.random.default_rng(3 if which == "a" else 8)
    n = 14
    for i in range(n):
        z = (i + .5) / n * BAY - BAY / 2
        with bent(m, z, HIGH):
            long = DECK + m.rng.uniform(-.03, .05)
            paint = "wood" if i % 3 else "wood2"
            if (which, i) in (("a", 4), ("b", 9), ("b", 10)):
                paint = "new"
            m.board((m.rng.uniform(-.015, .015), DECK_TOP - .03 + m.rng.uniform(-.006, .003), 0), (long, .06, BAY / n - .022), paint, (0, m.rng.uniform(-.9, .9), 0), edge=.010)
    for i in range(6):
        with bent(m, (i + .5) / 6 * BAY - BAY / 2, HIGH):
            m.board((0, DECK_TOP + .012, 0), (1.34, .05, .16), "dark", (0, m.rng.uniform(-1, 1), 0), edge=0)
            for x in (-.45, .45):
                m.board((x, DECK_TOP + .035, 0), (.16, .03, .12), "iron", edge=.004)
    k = 3
    for i in range(k):
        z = (i + .5) / k * BAY - BAY / 2
        with bent(m, z, HIGH):
            for s in (-1, 1):
                m.board((s * .62, -.155, 0), (.16, .23, BAY / k + .02), "dark", edge=.016)
                m.board((s * (DECK * .5 - .05), .055, 0), (.10, .11, BAY / k - .012), "teal", (0, 0, m.rng.uniform(-1.5, 1.5)), edge=.018)
                m.board((s * (DECK * .5 - .05), .085, -BAY / k / 2 + .06), (.13, .09, .07), "iron", edge=.012)
            m.board((0, -.08, BAY / k * .25), (1.9, .09, .12), "deep", edge=.010)
    spots = [(-1.0, -1.2, .5), (1.02, .7, .7), (.95, 1.9, .3)] if which == "a" else [(1.0, -1.7, .6), (-1.02, .2, .35), (-.98, 1.3, .8)]
    for x, z, w in spots:
        with bent(m, z, HIGH):
            moss(m, (x, .115, 0), .13, .05, w)
            moss(m, (x * 1.045, .06, .05), .05, .14, w * .6)
    return m


LEG_HIGH = 4.2


def foot(side, part):
    """Where a leg is, `part` of its way down."""
    return np.array((side * (.70 + .65 * part), -LEG_HIGH * part, 0))


def trestle(which):
    """The legs under the bridge: y = 0 is the under side of its beams, their feet are LEG_HIGH metres lower (the game stretches them)."""
    m = Rail("bridge_legs_" + which, WOODS)
    m.rng = np.random.default_rng(ord(which))
    for s in (-1, 1):
        m.tube([foot(s, 0) + (0, .02, 0), foot(s, .35) + (.02 * s, 0, .02), foot(s, .7) + (-.01 * s, 0, -.015), foot(s, 1.08)], [.095, .105, .12, .135], "wood" if s > 0 else "wood2", per=2, sides=8)
        for p in (.12, .93):
            m.hoop([(.125, .04), (.135, 0), (.125, -.04), (.10, 0)], "iron", foot(s, p), (0, 0, 8.7 * s), 8)
        moss(m, foot(s, .985) + (.03 * s, 0, 0), .50, .34, .46, 20)
        moss(m, foot(s, .90) + (.09 * s, 0, .05), .16, .55, .20)
    m.board((0, -.10, 0), (2.15, .20, .26), "dark", edge=.022, end="new")
    for z, (a, b) in ((-.12, (.17, .66)), (.12, (.17, .66))):
        s = np.sign(z)
        m.bar([foot(s, a) + (0, 0, z), foot(-s, b) + (0, 0, z)], .13, .06, "dark", across=(0, 1, 0), edge=.012, wob=.01)
    for p, w in ((.68, .16), (.16, .14)):
        x = foot(1, p)[0] + .16
        m.bar([(-x, -LEG_HIGH * p, -.13), (x, -LEG_HIGH * p + .02, -.13)], w, .07, "wood2", across=(0, 1, 0), edge=.014, end="new")
    for s in (-1, 1):
        for p in (.17, .66):
            m.lathe([(.035, 0), (.03, .018), (0, .022)], "iron", foot(s, p) + (0, 0, -.17), ahead, 7)
    if which == "a":
        moss(m, (.35, 0 - LEG_HIGH * .68 + .10, -.13), .8, .07, .12)
        # Ivy that has climbed up one leg.
        for k in range(9):
            p = .95 - k * .075
            at = foot(1, p) + (.10 * np.cos(k * 1.9), 0, .12 * np.sin(k * 1.9))
            moss(m, at, .22 - .012 * k, .24, .20 - .01 * k, k * 40)
    else:
        # A bird house, and a coil of rope on a peg.
        with m.put(foot(-1, .40) + (-.02, 0, -.13), (0, 0, 0)):
            m.board((0, 0, -.11), (.26, .30, .22), "teal", edge=.016)
            for s in (-1, 1):
                m.board((s * .085, .205, -.13), (.24, .03, .32), "new", (0, 0, -36 * s), edge=.008)
            m.lathe([(.045, 0), (.045, .012), (0, .013)], "deep", (0, .03, -.222), ahead, 9)
            m.bar([(0, -.07, -.22), (0, -.07, -.31)], .02, .02, "new", edge=0)
        m.hoop([(.13, .03), (.16, 0), (.13, -.03), (.10, 0)], "new", foot(1, .52) + (-.03, 0, -.13), (90, 0, 0), 10)
        m.bar([foot(1, .50) + (-.03, .13, 0), foot(1, .50) + (-.03, .13, -.20)], .03, .03, "deep", edge=0)
    return m


def pier():
    """A pier of old stones with moss on its ledges, as wide as the legs."""
    m = Rail("bridge_legs_stone", {"rock": ROCK, "rock2": ROCK2, "rock3": ("c6b98e", "968a66"), "dark": WOOD2, "moss": MOSS, "deep": ("8a8068", "655d4b")})
    m.rng = np.random.default_rng(12)
    m.board((0, -.10, 0), (2.15, .20, .30), "dark", edge=.022)
    rows, y = 9, -.20
    m.rbox((0, -LEG_HIGH - .2, 0), (1.3, LEG_HIGH - .1, .74), .06, "deep", top=.80)
    for r in range(rows):
        h = (LEG_HIGH + .15 - .2) / rows
        t = (r + .5) / rows
        w, d = 1.22 + .62 * t ** 1.4, .66 + .34 * t ** 1.4
        if r == 0:
            w, d, h = w + .22, d + .16, h * .7
        cuts = [0, .52, 1] if r % 2 else [0, .36, .70, 1]
        cuts = [c + (m.rng.uniform(-.06, .06) if 0 < c < 1 else 0) for c in cuts]
        for k in range(len(cuts) - 1):
            a, b = cuts[k], cuts[k + 1]
            m.rbox(((a + b) / 2 * w - w / 2, y - h + .01, m.rng.uniform(-.02, .02)), ((b - a) * w - .03, h - .025, d + m.rng.uniform(-.05, .05)), .055,
                   ("rock", "rock2", "rock3")[int(m.rng.integers(3))], (0, m.rng.uniform(-3, 3), m.rng.uniform(-1.2, 1.2)))
        y -= h
        if r in (2, 5, 7):
            moss(m, (m.rng.uniform(-.5, .5) * w, y + h - .01, -d * .47), .5, .12, .16)
            moss(m, (m.rng.uniform(-.5, .5) * w, y + h - .01, d * .47), .4, .12, .16)
    for k in range(8):
        a = k * .8
        moss(m, (1.0 * np.cos(a), -LEG_HIGH + .05, .55 * np.sin(a)), .55, .30 + .1 * (k % 3), .40, k * 50)
    return m


def bridge_lamp():
    """A lamp post at the edge of the bridge (x = 0; the line is toward -X). Its arm carries the wire."""
    m = Rail("bridge_lamp", {"teal": TEAL2, "brass": BRASS, "iron": SOOT, "leaf": WILLOW, "rose": ROSE, "wood": WOOD2})
    m.board((.10, -.10, 0), (.12, .44, .20), "iron", edge=.016)
    m.lathe([(.075, .05), (.085, .12), (.055, .20), (.042, .28), (.036, 1.4, "brass"), (.050, 1.42), (.050, 1.46, "teal"), (.034, 1.50), (.028, WIRE + .42, "brass"), (.045, WIRE + .44), (.03, WIRE + .50), (0, WIRE + .56)], "teal", (.10, 0, 0), sides=8)
    y = WIRE + .12 + .10
    m.tube([(.10, y, 0), (-.40, y + .12, 0), (-.80, y + .10, 0), (-1.10, y - .02, 0)], [.022, .020, .016, .012], "teal", per=3, sides=6)
    m.tube([(.10, y - .55, 0), (-.18, y - .28, 0), (-.40, y + .02, 0), (-.30, y + .08, 0), (-.24, y - .0, 0)], [.018, .016, .013, .010, .008], "teal", per=3, sides=5)
    m.lathe([(.022, -.10), (.035, -.07), (.022, -.04), (.035, -.01), (.018, .03)], "brass", (-1.10, y - .02, 0), sides=7)
    # The lantern hangs on the outer side.
    m.tube([(.10, 2.62, 0), (.30, 2.78, 0), (.46, 2.74, 0), (.48, 2.64, 0)], .015, "teal", per=3, sides=5)
    with m.put((.48, 2.62, 0)):
        m.lathe([(.125, -.09), (.135, -.075), (.05, -.015), (.02, 0), (0, .01)], "teal", sides=8)
        m.lathe([(0, -.40), (.05, -.395), (.085, -.36), (.080, -.345)], "brass", sides=8)
        for k in range(4):
            a = k * np.pi / 2 + .4
            c, s = np.cos(a), np.sin(a)
            m.bar([(c * .08, -.35, s * .08), (c * .115, -.09, s * .115)], .012, .012, "teal", edge=0)
    # A basket of flowers under it.
    m.lathe([(0, 0), (.07, .015), (.115, .08), (.12, .10)], "wood", (.30, 1.36, 0), sides=9)
    m.tube([(.10, 1.60, 0), (.22, 1.66, 0), (.30, 1.62, 0), (.30, 1.47, 0)], .010, "teal", per=2, sides=5)
    for k in range(7):
        a = k * 2.4
        with m.put((.30 + .075 * np.cos(a), 1.47 + .02 * (k % 3), .075 * np.sin(a)), (0, k * 60, 0)):
            m.bead((0, 0, 0), (.065, .045, .06), "leaf", sides=6)
    for k in range(6):
        a = k * 1.05 + .3
        m.bead((.30 + .10 * np.cos(a), 1.52 + .015 * (k % 2), .10 * np.sin(a)), .030, "rose", sides=6)
    return m


def bridge_lamp_glow():
    m = Rail("bridge_lamp_glow", {"glow": YELLOW})
    m.lathe([(0, -.36), (.075, -.35), (.105, -.10), (0, -.095)], "glow", (.48, 2.62, 0), sides=8)
    return m


# ------------------------------------------------------------ the line and the stations

def sleeper():
    m = Rail("rail_sleeper", {"wood": WOOD, "end": PLANKS2, "iron": SOOT})
    m.bar([(-.70, 0, 0), (0, .004, .008), (.70, 0, 0)], [.22, .20, .23], .10, "wood", across=(0, 0, 1), edge=.018, end="end", wob=.004)
    for x in (-.45, .45):
        m.board((x, .052, 0), (.17, .022, .12), "iron", edge=0)
    return m


def bell():
    """The bell of a station, on a wall at z = 0 behind it, with a rope to pull."""
    m = Rail("rail_bell", {"brass": BRASS, "iron": SOOT, "wood": WOOD2, "rope": CREAM, "red": RED})
    m.bone("still", None, (0, 0, 0))
    m.bone("bell", None, (0, .10, -.30))
    with m.put(bone="still"):
        m.cut(smooth([(-.10, -.22), (.10, -.22), (.12, .10), (0, .26), (-.12, .10)], 3), .05, "wood", (0, .02, -.02), (0, 180, 0), edge=.014)
        m.tube([(0, .10, -.04), (0, .19, -.12), (0, .18, -.24), (0, .11, -.30)], [.022, .020, .018, .016], "iron", per=3, sides=6)
        m.tube([(0, -.10, -.04), (0, -.02, -.11), (0, .10, -.16), (0, .17, -.15)], [.016, .014, .012, .010], "iron", per=3, sides=5)
    with m.put((0, .10, -.30), bone="bell"):
        m.hoop([(.022, .008), (.030, 0), (.022, -.008), (.014, 0)], "iron", (0, -.005, 0), (0, 0, 90), 8)
        m.lathe([(0, -.33), (.045, -.33, "iron"), (.040, -.29), (0, -.27, "brass"), (.155, -.275), (.168, -.262), (.160, -.240), (.115, -.17), (.095, -.085), (.075, -.045), (.030, -.03), (.024, 0), (0, 0)], "brass", sides=16)
        m.hoop([(.112, .008), (.118, 0), (.112, -.008), (.10, 0)], "red", (0, -.15, 0), sides=16)
        m.tube([(0, -.32, 0), (.006, -.52, 0), (-.004, -.72, 0), (0, -.86, 0)], .013, "rope", per=2, sides=6)
        m.lathe([(0, -1.04), (.016, -1.04), (.030, -.97), (.034, -.90), (.026, -.86), (.030, -.84), (.018, -.82), (0, -.82)], "red", sides=9)
    return m


def ticket():
    m = Rail("rail_ticket", {"paper": CREAM, "red": RED})
    o = [(.0, -.045)]
    def side(s):
        return [(s * .085, -s * .045)] + [(s * (.085 - .016 * np.cos(a)), s * .016 * np.sin(a)) for a in (-1.2, 0, 1.2)] + [(s * .085, s * .045)]
    m.cut(np.array(side(1) + side(-1)), .006, "paper", edge=0)
    frame_line(m, .125, .066, "red", (0, 0, .003), (0, 0, 0), .006, .01, .002)
    m.paw(.045, "red", (0, 0, .003), (0, 0, 0), .002)
    m.paw(.045, "red", (0, 0, -.003), (0, 180, 0), .002)
    return m


def barrow():
    """The luggage of the station, on its barrow: front toward -Z."""
    m = Rail("rail_barrow", {"wood": PLANKS, "wood2": WOOD2, "iron": SOOT, "red": RED, "teal": TEAL, "cream": CREAM, "brass": BRASS, "yellow": YELLOW})
    for i in range(5):
        m.board((0, .36, -.24 + i * .12), (1.22 + m.rng.uniform(-.02, .02), .035, .105), "wood", edge=.008)
    for z in (-.25, .25):
        m.bar([(-.62, .32, z), (.62, .32, z), (.86, .52, z), (.98, .74, z)], .045, .05, "wood2", per=3, edge=.010)
    m.tube([(.97, .73, -.27), (.98, .74, 0), (.97, .73, .27)], .022, "red", per=1, sides=6)
    m.bar([(-.30, .19, -.33), (-.30, .19, .33)], .035, .035, "iron", edge=0)
    for s in (-1, 1):
        with m.put((-.30, .19, s * .33), (0, -90 * s, 0)):
            m.wheel(.19, .05, "iron", "red", "brass", 6, 14)
    for z in (-.22, .22):
        m.bar([(.42, .32, z), (.44, .0, z)], .04, .04, "wood2", edge=.008)
    # A big red suitcase, a smaller one on it, a round hat box, a milk can, a teddy's umbrella.
    def case(at, size, paint, turn, strap="cream"):
        with m.put(at, (0, turn, 0)):
            m.rbox((0, 0, 0), size, .03, paint)
            for x in (-.27, .27):
                m.board((x * size[0], size[1] / 2, 0), (.04, size[1] + .010, size[2] + .010), strap, edge=0)
            for x in (-1, 1):
                for z in (-1, 1):
                    m.rbox((x * (size[0] / 2 - .035), -.004, z * (size[2] / 2 - .035)), (.085, .07, .085), .015, "brass")
            m.tube([(-.06, size[1] * .62, -size[2] / 2), (-.05, size[1] * .72, -size[2] / 2 - .035), (.05, size[1] * .72, -size[2] / 2 - .035), (.06, size[1] * .62, -size[2] / 2)], .011, "brass", per=2, sides=5)
    case((-.24, .38, .0), (.66, .24, .42), "red", 3)
    case((-.20, .625, .01), (.50, .19, .34), "teal", -11, "yellow")
    m.cut(ellipse(.055, n=10), .006, "cream", (-.34, .73, -.165), (0, 169, 0), edge=0, back=False)
    m.paw(.07, "red", (-.34, .73, -.170), (0, 169, 0), .006)
    with m.put((.30, .38, .02), (0, 20, 0)):
        for k in range(4):
            m.lathe([(.165, k * .055), (.165, (k + 1) * .055)], "cream" if k % 2 else "yellow", sides=16)
        m.lathe([(.180, .20), (.180, .245), (0, .255)], "red", sides=16)
        m.tube([(-.02, .25, 0), (-.08, .31, 0), (-.10, .27, 0), (0, .25, 0), (.10, .27, 0), (.08, .31, 0), (.02, .25, 0)], .014, "cream", per=2, sides=5)
    m.tube([(-.52, .40, -.27), (-.02, .47, -.275), (.44, .60, -.27)], [.012, .032, .014], "yellow", per=2, sides=7)
    m.tube([(.44, .60, -.27), (.55, .63, -.27), (.58, .57, -.27)], .012, "wood2", per=2, sides=5)
    return m


MODELS = {"rail_tram": tram, "rail_tram_glow": tram_glow, "rail_tram_gear": tram_gear, "rail_trailer": trailer, "rail_trailer_roof": trailer_roof,
          "rail_trailer_gear": lambda: tram_gear("rail_trailer_gear"), "rail_trailer_swing": trailer_swing, "rail_trailer_glow": trailer_glow,
          "bridge_bay_a": lambda: bay("a"), "bridge_bay_b": lambda: bay("b"), "bridge_legs_a": lambda: trestle("a"), "bridge_legs_b": lambda: trestle("b"),
          "bridge_legs_stone": pier, "bridge_lamp": bridge_lamp, "bridge_lamp_glow": bridge_lamp_glow,
          "rail_sleeper": sleeper, "rail_bell": bell, "rail_barrow": barrow, "rail_ticket": ticket}
