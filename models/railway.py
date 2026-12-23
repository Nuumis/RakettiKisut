"""The two trains: the little steam engine with its tender and its carriage, and the
wooden tram of the high bridge with its trailer. scripts/train_car.gd puts them together
and turns their wheels.

Every car stands on the rails at y = 0 with its front toward -Z. What turns is in a model
of its own with bones (..._gear), what shines in one more (..._glow, only its shape
matters: the game paints it with a plain glowing colour).
"""
import numpy as np

from rail_kit import *
from rail_kit import Rail, arch, bent, ellipse, inset, rrect, scallops, smooth, unit

# How far the rails are from the planet's middle: what is long bends with them.
LOW, HIGH = 60.0, 64.2
RAIL = .45            # each rail from the middle of the line

# ---- the running gear of the engine (train_car.gd has the same numbers)

BIG = .30             # the driving wheels
SMALL = .19
TENDER = .20
THROW = .13           # how far the crank pins are from the axles
AXLES = {"lead": (-.98, SMALL), "drive1": (-.12, BIG), "drive2": (.62, BIG)}
TENDER_AT = 2.08      # the middle of the tender, behind the middle of the engine
CYLINDER_Y = .36
ROD = .66             # the connecting rod


def vault(m, wide, rise, thick, z0, z1, y, paint, under=None, seg=10, steps=1, droop=0.0, bend=0.0, ends=None, power=2.0):
    """A bowed roof from z0 to z1: `rise` metres higher in the middle than at its eaves (y).
    droop: its ends hang so much lower; bend: the radius of the planet it follows."""
    rings = []
    for k in range(steps + 1):
        t = k / steps
        z = z0 + (z1 - z0) * t
        down = droop * (2 * t - 1) ** 2 + (z * z / (2 * bend) if bend else 0.0)
        x = np.linspace(1, -1, seg + 1)
        top = [(u * wide * .5, y + rise * (1 - abs(u) ** power) - down, z) for u in x]
        low = [(u * (wide * .5 - thick * .4), y - thick + rise * (1 - abs(u) ** power) - down, z) for u in x[::-1]]
        rings.append(top + low)
    m.loft(rings, lambda j, i: paint if i < seg or i == 2 * seg + 1 or i == seg else (under or paint), (ends or True, ends or True), 30)


def frame_line(m, w, h, paint, at, turn, thick=.018, r=.05, deep=.010):
    """A painted line round a panel, as a coach painter draws it (the panel looks along +Z)."""
    o = rrect(w, h, r, 2)
    m.cut(o, deep, paint, at, turn, edge=0, holes=[inset(o, thick)], back=False)


def lump(m, at, size, paint, sides=6):
    """A broken piece of coal or stone, with flat sides."""
    n = len(m.extra)
    m.bead(at, size, paint, sides=sides)
    e = m.extra.pop(n)
    p = np.asarray(e[0], float)
    c = p.mean(axis=0)
    key, moved = {}, []
    for v in p:
        k = tuple(np.round(v, 4))
        if k not in key:
            key[k] = c + (v - c) * m.rng.uniform(.78, 1.16)
        moved.append(key[k])
    keep = m._r, m._t, m._s
    m._r, m._t, m._s = np.eye(3), np.zeros(3), 1.0   # (its places are in the model already)
    m.poly(moved, [tuple(int(i) for i in f) for f in e[2]], paint, 12, closed=True)
    m._r, m._t, m._s = keep


# ------------------------------------------------------------ the steam engine

def engine():
    m = Rail("rail_engine", {"red": RED, "leaf": WILLOW, "cream": CREAM, "dark": DARK, "soot": SOOT, "brass": BRASS, "wood": PLANKS, "coal": COAL})
    along = (90, 0, 0)       # lays a turned thing along the engine, its foot in front
    ahead = (-90, 0, 0)      # ... and the other way

    # The frame, and the board that runs round the boiler on it.
    for x in (-.33, .33):
        m.board((x, .47, -.02), (.05, .26, 2.56), "dark", edge=.012)
    m.cut(rrect(1.24, 2.60, .10, 2), .045, "dark", (0, .685, -.02), (-90, 0, 0), edge=.012)
    for s in (False, True):
        with m.put(mirror=s):
            m.board((.603, .632, -.02), (.022, .085, 2.42), "red", edge=.006)
            m.board((.616, .632, -.02), (.008, .016, 2.34), "cream", edge=0)
    # The buffer beam, the buffers, and the plough that keeps things off the rails.
    m.cut(rrect(1.30, .26, .07, 4), .07, "red", (0, .54, -1.335), edge=.014)
    frame_line(m, 1.18, .165, "cream", (0, .54, -1.373), (0, 180, 0), .016, .04)
    for x in (-.41, .41):
        m.lathe([(.075, 0), (.075, .02, "dark"), (.045, .03), (.045, .11), (.108, .118, "brass"), (.108, .14), (.07, .16), (0, .168)], "brass", (x, .54, -1.372), ahead, 12)
    m.tube([(0, .58, -1.37), (0, .60, -1.44), (0, .54, -1.475), (0, .49, -1.43)], .016, "dark")
    low = []
    for k in range(9):
        u = (k - 4) / 4
        foot = (u * .52, .075, -1.385 - .30 * (1 - abs(u) ** 1.5))
        low.append(foot)
        if k in (0, 8):
            continue
        m.bar([(u * .47, .425, -1.355), (u * .50, .24, -1.365 - .11 * (1 - abs(u) ** 1.5)), foot], .042, .026, "red", across=(1, 0, 0), edge=0, per=2)
    m.bar(low, .05, .04, "dark", across=(0, 1, 0), edge=0)
    m.bar([(-.50, .425, -1.36), (.50, .425, -1.36)], .05, .03, "dark", edge=0)

    # The cylinders with their steam pipes and slide bars.
    for s in (False, True):
        with m.put(mirror=s):
            m.lathe([(0, 0), (.06, .0), (.07, .02), (.128, .025), (.14, .045, "red"), (.14, .30, "brass"), (.128, .325, "dark"), (.045, .33), (.045, .36), (0, .36)], "brass", (.605, CYLINDER_Y, -.79), along, 14)
            m.board((.47, .44, -.62), (.2, .16, .26), "dark", edge=.02)
            m.tube([(.30, 1.16, -.94), (.47, 1.02, -.92), (.56, .78, -.80), (.59, .48, -.66)], .038, "soot", sides=6, per=2)
            m.board((.625, CYLINDER_Y + .075, -.17), (.05, .018, .54), "brass", edge=.004)
            m.bar([(.60, .66, .08), (.62, .45, .08)], .05, .03, "dark", across=(0, 0, 1))
            # Two steps up to the cab.
            for y in (.17, .40):
                m.board((.61, y, 1.10), (.17, .026, .30), "wood", edge=.007)
            for z in (.985, 1.215):
                m.board((.60, .39, z), (.018, .50, .026), "dark", edge=0)

    # The boiler: a dark smoke box with a round door, then scarlet with brass and cream bands.
    m.board((0, .77, -.98), (.50, .20, .40), "soot", edge=.04)
    m.board((0, .80, -.02), (.56, .26, .56), "dark", edge=.02)
    y = 1.10
    m.lathe([(0, -.030, "soot"), (.20, -.018), (.315, .012), (.335, .030, "brass"), (.355, .022), (.380, .032), (.386, .052, "soot"),
             (.418, .062), (.426, .085), (.426, .40, "brass"), (.440, .405), (.440, .445, "red"), (.408, .447), (.410, .74, "cream"), (.421, .743), (.421, .780, "red"),
             (.410, .783), (.406, 1.10, "cream"), (.416, 1.103), (.416, 1.140, "red"), (.404, 1.143), (.398, 1.46, "brass"), (.412, 1.463), (.412, 1.51)], "soot", (0, y, -1.24), along, 24)
    # The door has a paw for a handle, and whiskers for hinges.
    m.paw(.27, "brass", (0, y - .02, -1.258), (0, 180, 0), .022)
    for s in (False, True):
        with m.put((0, y - .035, -1.246), mirror=s):
            for a in (-17, 0, 17):
                with m.put(turn=(0, 0, a)):
                    m.bar([(.155, 0, -.014), (.305, .0, .010)], .017, .014, "brass", across=(0, 1, 0), edge=0)
    # Ears! (It is a cats' railway.)
    ear = smooth([(-.135, -.05), (.135, -.05), (.105, .09), (.045, .215), (.0, .255), (-.045, .215), (-.105, .09)], 2)
    for s in (False, True):
        with m.put(mirror=s):
            with m.put((.245, y + .355, -1.10), (6, 180, 22)):
                m.cut(ear, .07, "soot", edge=.018)
                m.cut(inset(ear, .038), .02, "red", (0, .006, .036), edge=.006, back=False)
    # Its lamp, between the ears.
    m.board((0, y + .45, -1.09), (.13, .09, .14), "soot", edge=.012)
    m.lathe([(0, 0), (.085, 0, "soot"), (.105, .02), (.105, .12, "brass"), (.130, .13), (.130, .165), (.098, .172, "soot"), (0, .14)], "soot", (0, y + .56, -1.03), ahead, 14)
    m.lathe([(.045, .0), (.03, .055, "brass"), (.045, .06), (.02, .08), (0, .085)], "soot", (0, y + .655, -1.10), sides=7)

    # The chimney: narrow at the neck, wide at the crown.
    m.lathe([(.215, -.02, "soot"), (.165, .045), (.122, .12), (.115, .25), (.140, .34), (.225, .525, "brass"), (.246, .54), (.246, .595), (.228, .61, "soot"),
             (.165, .70), (.135, .705), (.115, .62), (0, .60)], "soot", (0, y + .375, -.78), sides=16)
    # The steam dome and the whistle, all of brass.
    m.lathe([(.235, -.03, "red"), (.200, .03, "brass"), (.182, .07), (.182, .22), (.165, .29), (.115, .35), (.036, .385), (.046, .415), (0, .452)], "red", (0, y + .37, -.30), sides=16)
    m.lathe([(.028, 0), (.028, .05), (.042, .055), (.042, .165), (.012, .185), (.012, .215), (0, .24)], "brass", (.17, y + .36, .17), sides=7)
    # The yoke the bell hangs in (the bell itself swings: see engine_gear).
    m.bar([(-.115, y + .37, .02), (-.125, y + .55, .02), (0, y + .625, .02), (.125, y + .55, .02), (.115, y + .37, .02)], .035, .022, "dark", across=(0, 0, 1), edge=0, per=2)
    # A rail to hold on to.
    for s in (False, True):
        with m.put(mirror=s):
            m.tube([(.435, y + .20, -1.02), (.442, y + .20, -.4), (.432, y + .20, .22)], .014, "brass", per=1, sides=5)
            for z in (-.99, -.40, .20):
                m.bar([(.36, y + .17, z), (.440, y + .20, z)], .028, .028, "brass", edge=0)

    cab(m)
    with bent(m, TENDER_AT, LOW):
        tender(m)
    m.mark("chimney", (0, y + 1.09, -.78))
    m.mark("whistle", (.17, y + .62, .17))
    m.mark("driver", (0, .862, .86))
    return m


def cab(m):
    y0, y1 = .60, 1.93
    # Its sides, with a wide window each.
    hole = arch(.80, .50, (-.80, 1.36), .13, 6, .05, 1)
    side = np.array([(-1.30, y0), (-.30, y0), (-.30, y1 + .02), (-1.30, y1 + .02)])
    for s in (False, True):
        with m.put(mirror=s):
            m.cut(side, .045, "red", (.612, 0, 0), (0, 90, 0), edge=.01, holes=[hole], rim="cream")
            m.cut(inset(hole, -.045), .018, "cream", (.640, 0, 0), (0, 90, 0), edge=0, holes=[hole], back=False)
            frame_line(m, .86, .56, "cream", (.636, .985, .80), (0, 90, 0), .02, .07)
            m.paw(.30, "brass", (.642, .985, .80), (0, 90, 0), .016)
            m.tube([(.655, .74, 1.335), (.665, 1.1, 1.345), (.655, 1.46, 1.335)], .014, "brass", per=1, sides=5)
    # In front two round windows to look out along the boiler, behind an open arch.
    front = np.array([(-.60, .70), (.60, .70), (.60, y1), (.36, y1 + .105), (0, y1 + .145), (-.36, y1 + .105), (-.60, y1)])
    eyes = [ellipse(.125, n=12, at=(x, 1.685)) for x in (-.40, .40)]
    m.cut(front, .045, "red", (0, 0, .315), (0, 180, 0), holes=eyes, edge=.008)
    for e in eyes:
        m.cut(inset(e, -.032), .016, "brass", (0, 0, .288), (0, 180, 0), holes=[e], edge=0, back=False)
    back = np.array([(-.60, y0), (.60, y0), (.60, y1), (.36, y1 + .105), (0, y1 + .145), (-.36, y1 + .105), (-.60, y1)])
    m.cut(back, .045, "red", (0, 0, 1.285), holes=[arch(.90, .60, (0, 1.24), .22, 8, .05)], edge=.008, rim="cream")
    m.board((0, .72, .80), (1.18, .04, .94), "wood", edge=0)
    # What the driver sits on, and the dials he looks at.
    m.rbox((0, .74, .88), (.50, .09, .40), .03, "dark")
    m.rbox((0, .820, .88), (.52, .05, .42), .024, "leaf")
    for x, yy, r in ((-.16, 1.50, .055), (.0, 1.545, .07), (.16, 1.50, .055)):
        m.lathe([(0, 0), (r, 0), (r, .02, "cream"), (r * .8, .026), (0, .026)], "brass", (x, yy, .36), (90, 0, 0), 10)
    m.bar([(.30, 1.10, .50), (.32, 1.42, .46)], .022, .022, "dark")
    m.bead((.322, 1.445, .458), .032, "red", sides=8)
    # The roof, which comes down a little over the edges.
    vault(m, 1.56, .175, .05, .10, 1.52, y1 + .045, "dark", "wood", 12, 2, .012, power=2.2)
    for z in (.10, 1.52):
        vault(m, 1.59, .178, .075, z - .014, z + .014, y1 + .050, "cream", None, 12, power=2.2)
    m.rbox((0, y1 + .20, .80), (.34, .075, .46), .025, "soot", bow=.0)
    for x in (-.62, .62):
        m.bar([(x * .98, y1 - .10, 1.30), (x * .98, y1 + .03, 1.47)], .03, .024, "cream", across=(1, 0, 0), edge=0)


def tender(m):
    """Coal and water for the engine. Here z = 0 is the middle of the tender."""
    m.rbox((0, .40, 0), (.94, .17, 1.30), .03, "dark", corner=.04)
    for s in (False, True):
        with m.put(mirror=s):
            # Boxes that hold the axles.
            for z in (-.36, .36):
                m.board((.555, .25, z), (.07, .30, .16), "dark", edge=.02)
                m.lathe([(.04, 0), (.04, .015), (0, .022)], "brass", (.59, TENDER, z), (0, 0, -90), 8)
            m.bar([(.56, .38, -.54), (.56, .345, -.36), (.56, .37, 0), (.56, .345, .36), (.56, .38, .54)], .03, .022, "soot", across=(1, 0, 0), edge=0, per=2)
    rings, paints = [], []
    for w, d, y, r, paint in ((1.06, 1.18, .565, .05, "red"), (1.12, 1.24, .585, .08, "red"), (1.12, 1.24, 1.13, .08, "red"), (1.17, 1.29, 1.215, .09, "red"), (1.27, 1.38, 1.275, .11, "red"),
                              (1.29, 1.40, 1.295, .12, "brass"), (1.275, 1.385, 1.318, .115, "brass"), (1.22, 1.33, 1.310, .10, "dark"), (1.10, 1.21, 1.18, .08, "coal")):
        rings.append([(x, y, -z) for x, z in rrect(w, d, r, 2)])
        paints.append(paint)
    m.loft(rings, paints[:-1], (True, "coal"), 34)
    for s in (False, True):
        with m.put(mirror=s):
            frame_line(m, .98, .42, "cream", (.561, .85, 0), (0, 90, 0), .02, .07)
            m.cut(ellipse(.155, .125, 14), .012, "cream", (.563, .85, 0), (0, 90, 0), edge=0, back=False)
            m.paw(.17, "red", (.570, .853, 0), (0, 90, 0), .01)
    # The coal: a good heap that has slid down toward the shovel.
    spots = [(-.30, .08, .42, .15), (.02, .11, .44, .17), (.33, .07, .40, .15), (-.38, .06, .12, .14), (-.13, .20, .22, .19), (.18, .22, .20, .20), (.40, .08, .10, .15), (-.28, .13, -.10, .16),
             (.02, .27, .02, .19), (.27, .16, -.12, .16), (-.36, .02, -.32, .13), (-.06, .10, -.30, .15), (.22, .04, -.36, .13), (.40, .02, -.33, .11), (-.12, .33, .16, .11), (.14, .34, .10, .10), (-.20, .0, -.47, .09), (.06, -.01, -.50, .08)]
    for x, y, z, r in spots:
        with m.put((x, 1.19 + y, z), tuple(m.rng.uniform(-40, 40, 3))):
            lump(m, (0, 0, 0), (r, r * m.rng.uniform(.62, .85), r * m.rng.uniform(.8, 1.1)), "coal", 6 if r > .12 else 5)
    # A shovel that stands in it, and a lamp behind.
    m.bar([(.20, 1.24, -.42), (.30, 1.72, -.60)], .026, .026, "wood", edge=.006)
    m.bar([(.245, 1.725, -.605), (.36, 1.722, -.60)], .03, .026, "wood", edge=.008)
    m.rbox((0, 1.30, .615), (.13, .05, .11), .015, "dark")
    m.lathe([(.055, 0), (.055, .035, "brass"), (.066, .04), (.03, .075, "brass"), (.03, .09), (0, .10)], "brass", (0, 1.465, .615), sides=8)
    for x in (-.045, .045):
        for z in (.575, .655):
            m.bar([(x, 1.34, z), (x, 1.475, z)], .010, .010, "brass", edge=0)
    # The hook for the carriage.
    m.board((0, .47, .70), (.09, .06, .20), "dark", edge=.012)
    frame_line(m, .86, .40, "cream", (0, .85, .622), (0, 0, 0), .02, .07)


def engine_glow():
    """The lamps' glass, and the light of the fire in the cab."""
    m = Rail("rail_engine_glow", {"glow": YELLOW})
    m.lathe([(.098, 0), (.085, .022), (.05, .036), (0, .040)], "glow", (0, 1.66, -1.187), (-90, 0, 0), 12)
    m.cut(arch(.26, .24, (0, 1.12), .09, 5, .03), .02, "glow", (0, 0, .352), edge=0)
    with bent(m, TENDER_AT, LOW):
        m.lathe([(0, 0), (.04, 0), (.047, .05), (.04, .115), (0, .115)], "glow", (0, 1.352, .615), sides=8)
    return m


def pair(m, bone, radius, z, spokes, sides, heavy=None, wide=.085, paints=("tyre", "red", "brass"), axle=True):
    """Two wheels on their axle, on a bone in the middle of it."""
    m.bone(bone, None, (0, radius, z))
    for k, s in enumerate((True, False)):
        with m.put((0, radius, z), (90 * k, 0, 0), bone=bone, mirror=False):
            with m.put((RAIL * (-1 if s else 1), 0, 0), mirror=s):
                m.wheel(radius, wide, paints[0], paints[1], paints[2], spokes, sides, heavy)
    if axle:
        with m.put((0, radius, z), bone=bone):
            m.bar([(-RAIL, 0, 0), (RAIL, 0, 0)], .06, .06, paints[0], edge=0)


def engine_gear():
    """Everything of the engine that turns: wheels, rods and the bell. On the right side the
    cranks are a quarter of a turn further than on the left."""
    m = Rail("rail_engine_gear", {"tyre": SOOT, "red": RED, "brass": BRASS, "cream": CREAM, "steel": ("cfc4b0", "948874")})
    pair(m, "lead", SMALL, AXLES["lead"][0], 6, 14)
    for name in ("drive1", "drive2"):
        pair(m, name, BIG, AXLES[name][0], 9, 18, "red")
    with bent(m, TENDER_AT, LOW):
        for k, z in enumerate((-.36, .36)):
            at = m._place((0, TENDER, z))
            m.bones.append(["tender%d" % (k + 1), -1, [float(v) for v in at]])
            for j, s in enumerate((True, False)):
                with m.put((RAIL * (-1 if s else 1), TENDER, z), mirror=s, bone="tender%d" % (k + 1)):
                    m.wheel(TENDER, .085, "tyre", "red", "brass", 6, 14)
    mid = (AXLES["drive1"][0] + AXLES["drive2"][0]) * .5
    half = (AXLES["drive2"][0] - AXLES["drive1"][0]) * .5
    for side, name, pin in ((-1, "l", (THROW, 0)), (1, "r", (0, THROW))):
        # The rod that couples the wheels: it goes round with the pins and stays level.
        x = side * .548
        at = (x, BIG + pin[0], mid + pin[1])
        m.bone("couple_" + name, None, at)
        with m.put(at, bone="couple_" + name):
            m.bar([(0, 0, -half), (0, 0, -half * .5), (0, 0, half * .5), (0, 0, half)], .026, [.050, .036, .036, .050], "brass", across=(1, 0, 0), edge=.006)
            for z in (-half, half):
                m.lathe([(.052, -.020), (.052, .020), (.030, .028, "steel"), (.028, .042), (0, .044)], "brass", (0, 0, z), (0, 0, -90 * side), 10)
        # The rod that drives them, from the crosshead behind the cylinder.
        x = side * .598
        slide = AXLES["drive2"][0] - ROD
        m.bone("drive_" + name, None, (x, CYLINDER_Y, slide))
        with m.put((x, CYLINDER_Y, slide), bone="drive_" + name):
            m.bar([(0, 0, 0), (0, 0, ROD)], .026, [.034, .052], "steel", across=(1, 0, 0), edge=.007)
            m.lathe([(.056, -.020), (.056, .020), (.032, .028, "steel"), (0, .032)], "brass", (0, 0, ROD), (0, 0, -90 * side), 10)
        m.bone("slide_" + name, None, (x, CYLINDER_Y, slide))
        with m.put((side * .615, CYLINDER_Y, slide), bone="slide_" + name):
            m.board((0, .0, 0), (.055, .135, .10), "brass", edge=.014)
            m.bar([(0, 0, .0), (0, 0, -.46)], .026, .026, "steel", edge=.007)
    m.bone("bell", None, (0, 1.70, .02))
    with m.put((0, 1.70, .02), bone="bell"):
        m.lathe([(0, -.150), (.030, -.150, "brass"), (.034, -.130), (.0, -.125, "brass"), (.092, -.128), (.098, -.118), (.078, -.090), (.060, -.040), (.045, -.012), (.018, .0), (.018, .02), (0, .02)], "brass", sides=12)
    return m


# ------------------------------------------------------------ the carriage

# Its floor is 1.26 x 2.4 metres and its top is .62 above the rails: the doorways in the middle
# of both sides, the low walls and the bench are where train_car.gd makes them solid.
FLOOR = .62
EAVES = 1.90
WAGON_WHEEL = .22
WAGON_AXLES = (-.80, .80)


def floor(m, wide=1.26, long=2.40, paints=("wood", "wood2"), dark="dark"):
    """The boards one walks on, along the car, on a frame with a rounded lip."""
    n = 7
    for i in range(n):
        w = wide / n
        m.board((-wide / 2 + w * (i + .5), FLOOR - .025, 0), (w - .010, .05, long + m.rng.uniform(-.012, .012)), paints[i % 2 if i != 3 else 1], edge=.006)
    m.cut(rrect(wide + .03, long + .05, .06, 2), .05, dark, (0, FLOOR - .062, 0), (-90, 0, 0), edge=.012)
    for x in (-.40, .40):
        m.board((x, .475, 0), (.07, .17, long + .10), dark, edge=.012)


def carriage():
    m = Rail("rail_wagon", {"red": RED, "cream": CREAM, "dark": DARK, "wood": PLANKS, "wood2": PLANKS2, "brass": BRASS, "leaf": WILLOW, "soot": SOOT})
    floor(m)
    # Below: the ends with their buffers and hooks, the straining rods, the boxes of the axles.
    for z in (-1.30, 1.30):
        out = np.sign(z)
        m.cut(rrect(1.20, .20, .05, 2), .07, "red", (0, .48, z), edge=.012)
        for x in (-.36, .36):
            m.lathe([(.055, 0), (.055, .02, "dark"), (.034, .025), (.034, .07), (.08, .076, "brass"), (.08, .092), (0, .11)], "brass", (x, .48, z + out * .035), (90 * out, 0, 0), 10)
        m.board((0, .44, z + out * .10), (.06, .05, .22), "dark", edge=.012)
    for s in (False, True):
        with m.put(mirror=s):
            m.tube([(.52, .42, -1.12), (.52, .30, -.42), (.52, .30, .42), (.52, .42, 1.12)], .014, "brass", per=1, sides=5)
            for z in WAGON_AXLES:
                m.board((.535, .26, z), (.06, .26, .14), "dark", edge=.018)
                m.lathe([(.035, 0), (.035, .014), (0, .02)], "brass", (.565, WAGON_WHEEL, z), (0, 0, -90), 8)
            # The steps up to the door.
            for y, x in ((.17, .735), (.39, .685)):
                m.board((x, y, 0), (.17, .028, .70), "wood", edge=.007)
            for z in (-.30, .30):
                m.bar([(.62, .56, z), (.70, .38, z), (.78, .16, z)], .024, .02, "dark", across=(0, 0, 1), edge=0)
            coach_side(m)
    # The ends: a wide window to look back along the line, a smaller one to look at the engine.
    top = [(.61, EAVES), (.40, EAVES + .085), (.20, EAVES + .125), (0, EAVES + .137), (-.20, EAVES + .125), (-.40, EAVES + .085), (-.61, EAVES)]
    wall = np.array([(-.61, FLOOR - .02), (.61, FLOOR - .02)] + top)
    for z, hole, turn in ((1.18, arch(.80, EAVES - 1.27, (0, 1.12), .18, 8, .05, 1), 0), (-1.18, arch(.62, EAVES - 1.31, (0, 1.12), .18, 8, .05, 1), 180)):
        m.cut(wall, .05, "cream", (0, 0, z), (0, turn, 0), holes=[hole], edge=.007)
        m.cut(rrect(1.24, .47, .03, 1), .03, "red", (0, .825, z + np.sign(z) * .030), (0, turn, 0), edge=.008)
        frame_line(m, 1.06, .31, "cream", (0, .825, z + np.sign(z) * .046), (0, turn, 0), .016, .05, .006)
        m.board((0, 1.085, z + np.sign(z) * .035), (1.0, .028, .10), "wood2", edge=.008)
    # A tail lamp.
    m.lathe([(.05, 0), (.055, .02), (.055, .10, "brass"), (.066, .11), (.066, .125), (0, .13)], "soot", (.44, 1.24, 1.20), (90, 0, 0), 10)
    m.board((.44, 1.24, 1.215), (.05, .16, .03), "dark", edge=.006)

    inside(m)
    m.mark("lamp", (0, EAVES - .02, -.02))
    return m


def coach_side(m):
    """The right side of the carriage: two windows with round tops, and the doorway between them."""
    h = EAVES - .08
    door = [(.43, FLOOR - .02), (.43, h - .17), (.395, h - .09), (.30, h - .028), (.15, h - .005), (0, h), (-.15, h - .005), (-.30, h - .028), (-.395, h - .09), (-.43, h - .17), (-.43, FLOOR - .02)]
    outline = np.array([(-1.20, FLOOR - .02)] + door[::-1] + [(1.20, FLOOR - .02), (1.20, EAVES + .01), (-1.20, EAVES + .01)])
    holes = [arch(.60, EAVES - 1.25, (x, 1.12), .18, 8, .05, 1) for x in (-.815, .815)]
    m.cut(outline, .05, "cream", (.605, 0, 0), (0, 90, 0), holes=holes, edge=.007)
    for z in (-.815, .815):
        m.cut(rrect(.75, .47, .03, 1), .03, "red", (.632, .825, z), (0, 90, 0), edge=.008)
        frame_line(m, .60, .32, "cream", (.648, .825, z), (0, 90, 0), .016, .05, .006)
        m.paw(.19, "brass", (.649, .825, z), (0, 90, 0), .010)
        m.board((.645, 1.085, z), (.10, .028, .74), "wood2", edge=.008)
        m.board((.555, 1.085, z), (.07, .026, .66), "wood2", edge=.007)
    for z in (-.485, .485):
        m.tube([(.632, .96, z), (.675, 1.0, z), (.675, 1.46, z), (.632, 1.50, z)], .013, "brass", per=1, sides=5)


def inside(m):
    """What is in the carriage: a soft bench by the window, a stove, another bench for a cat, a rug, luggage."""
    # The bench at the back, where she sits: a box with a round front, and cushions with a button.
    m.board((0, .775, .945), (1.10, .30, .40), "wood2", edge=.012)
    for x in (-.275, .275):
        m.rbox((x, .912, .925), (.53, .078, .46), .030, "leaf", corner=.05)
        m.rbox((x, 1.115, 1.128), (.52, .15, .055), .020, "leaf", (0, 0, 0))
        m.cut(rrect(.40, .17, .03, 1), .014, "wood", (x, .775, .742), (0, 180, 0), edge=0, back=False)
        m.bead((x, .775, .730), .015, "brass", sides=6)
    # The stove in the corner: a round-bellied one, with a kettle on it.
    with m.put((-.335, FLOOR, -.90)):
        m.cut(rrect(.44, .42, .05, 1), .018, "brass", (0, .008, 0), (-90, 0, 0), edge=0)
        for a in (45, 135, 225, 315):
            c, d = np.cos(np.radians(a)), np.sin(np.radians(a))
            m.bar([(c * .15, .0, d * .15), (c * .10, .10, d * .10)], .03, .024, "soot", edge=0)
        m.lathe([(.0, .08), (.12, .085), (.145, .13), (.168, .22), (.160, .31), (.125, .38, "brass"), (.135, .385), (.135, .405, "soot"), (.12, .41), (0, .41)], "soot", sides=14)
        m.cut(arch(.15, .15, (0, .155), .07, 5, .02, 1), .03, "soot", (.0, 0, .158), (0, 0, 0), edge=.006, holes=[arch(.09, .085, (0, .185), .04, 4)], back=False)
        m.bar([(.082, .20, .18), (.082, .25, .18)], .012, .012, "brass", edge=0)
        m.tube([(-.035, .40, -.055), (-.035, .85, -.055), (-.035, EAVES - .58, -.055)], .042, "soot", per=1, sides=8)
        m.lathe([(.052, -.015), (.052, .015)], "brass", (-.035, .80, -.055), sides=8)
        m.lathe([(0, 0), (.066, .0), (.080, .025), (.072, .075), (.045, .10), (.012, .106), (.016, .12), (0, .128)], "red", (.05, .41, .045), sides=10)
        m.tube([(.115, .45, .045), (.155, .475, .045), (.17, .51, .045)], [.018, .013, .009], "red", per=1, sides=5)
        m.tube([(-.015, .49, .045), (.0, .56, .045), (.10, .56, .045), (.115, .49, .045)], .007, "dark", per=2, sides=4)
    # Firewood beside it.
    for k, (x, y, t) in enumerate(((-.42, .665, 0), (-.33, .665, 4), (-.375, .735, -3))):
        m.lathe([(0, 0), (.040, 0, "wood2"), (.040, .24, "wood"), (0, .24)], "wood", (x, y, -.40), (-90, 0, t), 6)
    # The small bench across from it, for a passenger who has four paws.
    m.board((.325, .765, -.93), (.44, .28, .36), "wood2", edge=.012)
    m.rbox((.325, .900, -.92), (.48, .070, .42), .028, "red", corner=.06)
    # Luggage on the rack over the little bench.
    m.board((.355, 1.715, -1.04), (.40, .022, .22), "wood2", edge=.006)
    for x in (.20, .51):
        m.bar([(x, 1.705, -.95), (x, 1.60, -1.155)], .02, .018, "brass", across=(1, 0, 0), edge=0)
    m.rbox((.37, 1.726, -1.04), (.30, .11, .17), .02, "red", (0, 5, 0))
    for x in (.29, .45):
        m.board((x, 1.781, -1.04), (.022, .117, .177), "wood", (0, 5, 0), edge=0)
    m.lathe([(0, 0), (.080, 0), (.080, .06, "leaf"), (.086, .062), (.086, .085), (0, .088)], "cream", (.36, 1.836, -1.04), sides=12)
    # The brackets that the cords of the whistle hang from.
    for z in (-1, 1):
        m.bar([(0, EAVES - .02, z * 1.16), (0, EAVES - .02, z * 1.035)], .022, .022, "brass", edge=0)
        m.lathe([(.026, -.012), (.026, .012)], "brass", (0, EAVES - .035, z * 1.055), (0, 0, 90), 9)
    # The rug inside the doors.
    m.cut(rrect(1.04, .70, .06, 2), .012, "red", (0, FLOOR + .004, .02), (-90, 0, 0), edge=0, back=False)
    for z in (-.24, .28):
        m.board((0, FLOOR + .011, z), (.94, .004, .035), "cream", edge=0)
    # A little picture by the door (a round planet with a rocket over it).
    m.cut(rrect(.20, .24, .02, 1), .018, "brass", (.44, 1.38, -1.150), (0, 0, 0), edge=0, back=False)
    m.cut(rrect(.16, .20, .01, 1), .004, "cream", (.44, 1.38, -1.139), (0, 0, 0), edge=0, back=False)
    m.cut(ellipse(.055, n=10, at=(0, -.03)), .003, "leaf", (.44, 1.38, -1.136), edge=0, back=False)
    m.cut(smooth([(-.014, .02), (.014, .02), (.012, .05), (0, .075), (-.012, .05)], 1), .003, "red", (.45, 1.38, -1.136), (0, 0, -20), edge=0, back=False)


def carriage_roof():
    m = Rail("rail_wagon_roof", {"dark": DARK, "wood": PLANKS3, "cream": CREAM, "soot": SOOT, "brass": BRASS, "red": RED})
    vault(m, 1.50, .175, .045, -1.44, 1.44, EAVES + .055, "dark", "wood", 12, 2, .020, power=2.2)
    # A cream edge all round, cut in tongues along the sides.
    for z in (-1.445, 1.445):
        vault(m, 1.53, .178, .070, z - .013, z + .013, EAVES + .040, "cream", None, 12, power=2.2)
    for x in (-.755, .755):
        m.cut(scallops(2.86, .022, .040, 15, 4), .016, "cream", (x, EAVES + .036, 0), (0, 90, 0), edge=0)
    # The raised middle with its row of little windows.
    y = EAVES + .185
    for x in (-.255, .255):
        m.cut(rrect(1.90, .115, .02, 1), .03, "red", (x, y + .025, 0), (0, 90, 0), edge=0, holes=[rrect(.34, .055, .02, 1, (z, .008)) for z in (-.69, -.23, .23, .69)])
    for z in (-.95, .95):
        m.board((0, y + .025, z), (.53, .115, .03), "red", edge=0)
    vault(m, .70, .070, .035, -1.06, 1.06, y + .095, "dark", "wood", 8, 2, .014, power=2.2)
    for z in (-1.062, 1.062):
        vault(m, .72, .072, .05, z - .01, z + .01, y + .090, "cream", None, 8, power=2.2)
    # The chimney of the stove.
    m.lathe([(.070, 0), (.070, .02, "soot"), (.045, .025), (.045, .24, "brass"), (.055, .245), (.055, .265, "soot"), (.045, .27), (.045, .30)], "brass", (-.37, EAVES + .115, -.955), sides=9)
    m.lathe([(.02, .30), (.085, .325), (.055, .365), (0, .39)], "soot", (-.37, EAVES + .115, -.955), sides=9)
    m.mark("chimney", (-.37, EAVES + .50, -.955))
    return m


def carriage_gear():
    m = Rail("rail_wagon_gear", {"tyre": SOOT, "red": RED, "brass": BRASS})
    for k, z in enumerate(WAGON_AXLES):
        pair(m, "axle%d" % (k + 1), WAGON_WHEEL, z, 7, 15, wide=.08)
    return m


# What hangs in a wagon: the lamp in the middle, and the handle that blows the whistle, over both end windows.
LAMP_AT, CORD_AT, CORD2_AT = (0, EAVES + .13, -.10), (0, EAVES - .045, 1.055), (0, EAVES - .045, -1.055)


def hang(m):
    for name, at in (("lamp", LAMP_AT), ("cord", CORD_AT), ("cord2", CORD2_AT)):
        m.bone(name, None, at)


def whistle_cords(m, handle, cord, brass):
    """Two of them, each from a small wheel on a bracket."""
    for at, bone, out in ((CORD_AT, "cord", 1), (CORD2_AT, "cord2", -1)):
        with m.put(at, bone=bone):
            m.tube([(0, .01, 0), (.004, -.10, 0), (0, -.20, 0)], .008, cord, per=1, sides=5)
            m.lathe([(0, -.285), (.030, -.28), (.036, -.255), (.024, -.22), (.010, -.20), (0, -.195)], handle, sides=9)
            m.lathe([(.008, -.335), (.016, -.325), (.010, -.285)], brass, sides=6)


def carriage_swing():
    """What hangs from the ceiling and swings: a lamp, and the cords that blow the whistle."""
    m = Rail("rail_wagon_swing", {"brass": BRASS, "dark": DARK, "red": RED, "cream": CREAM, "leaf": TURF})
    hang(m)
    with m.put(LAMP_AT, bone="lamp"):
        m.bar([(0, 0, 0), (0, -.10, 0)], .014, .014, "brass", edge=0)
        m.lathe([(.125, -.165, "leaf"), (.135, -.158), (.085, -.115), (.035, -.095), (.02, -.085), (0, -.085)], "cream", sides=12)
        m.lathe([(0, -.150), (.110, -.155), (.125, -.165)], "cream", sides=12)
    whistle_cords(m, "red", "cream", "brass")
    return m


def carriage_glow():
    """The lamp, the fire in the stove, the little windows in the roof and the tail lamp."""
    m = Rail("rail_wagon_glow", {"glow": YELLOW})
    hang(m)
    m.bone("still", None, (0, 0, 0))
    with m.put(LAMP_AT, bone="lamp"):
        m.lathe([(0, -.225), (.028, -.215), (.040, -.185), (.030, -.150)], "glow", sides=9)
    with m.put(bone="still"):
        m.cut(rrect(.10, .10, .01, 1), .004, "glow", (-.335, FLOOR + .225, -.90 + .150), edge=0, back=False)
        m.lathe([(.056, 0), (.04, .012), (0, .018)], "glow", (.44, 1.24, 1.33), (90, 0, 0), 9)
    return m


def carriage_roof_glow():
    m = Rail("rail_wagon_roof_glow", {"glow": YELLOW})
    for x, t in ((-.252, -90), (.252, 90)):
        m.cut(rrect(1.80, .08, .01, 1), .004, "glow", (x, EAVES + .215, 0), (0, t, 0), edge=0, back=False)
    return m


def curtain(m, at, wide, high, side, paint, hem, rows=6, cols=7, turn=0.0):
    """One curtain, tied back to `side` (-1 or 1). It is made upside down (y goes down from the rod), because the
    wind of clay.gdshader moves a thing more the higher it is: train_car.gd turns it over."""
    grid = []
    for j in range(rows + 1):
        t = j / rows
        # Gathered at two thirds of its height, wider at the hem.
        w = np.interp(t, [0, .35, .66, .74, 1], [1.0, .72, .22, .22, .46]) * wide
        row = []
        for i in range(cols):
            u = i / (cols - 1)
            fold = .018 * np.cos(u * np.pi * 3.5) * (1.0 if t < .6 else .7)
            row.append((side * (.5 * wide - w * u), t * high, fold))
        grid.append(row)
    with m.put(at, (0, turn, 0)):
        m.cloth(grid, paint, .008, hem)
        m.bar([(side * (.5 * wide + .01), high * .70, .024), (side * (.5 * wide - wide * .25), high * .70, .030)], .035, .016, hem, across=(0, 1, 0), edge=0)


def carriage_cloth():
    m = Rail("rail_wagon_cloth", {"cloth": WILLOW, "hem": CREAM, "rod": BRASS})
    for x in (-.555, .555):
        for z in (-.815, .815):
            for side in (-1, 1):
                curtain(m, (x, 0, z + side * .17), .28, .64, side, "cloth", "hem", turn=-90)
            m.bar([(x, -.012, z - .33), (x, -.012, z + .33)], .016, .016, "rod", edge=0)
    m.mark("rod", (0, EAVES - .10, 0))
    return m


# ------------------------------------------------------------ clouds

def puff():
    """A cloud of steam, about one metre wide."""
    m = Rail("rail_puff", {"steam": ("fbf6e0", "d3cdb9")}, cell=.05, tris=300)
    m.ball((0, 0, 0), (.33, .29, .31), "steam")
    for x, y, z, r in ((-.27, -.05, .06, .22), (.25, -.08, -.04, .23), (.05, .21, .05, .22), (-.12, .10, -.22, .20), (.12, .06, .24, .20), (-.02, -.20, -.10, .19)):
        m.ball((x, y, z), (r, r * .94, r), "steam", melt=.05)
    return m


def heart_puff():
    """The cloud that comes when she has pulled the cord herself: a heart, one metre wide."""
    m = Rail("rail_heart", {"steam": ("f9c9c0", "e39c99")}, cell=.04, tris=420)
    for s in (-1, 1):
        m.ball((s * .22, .17, 0), (.27, .26, .20), "steam", melt=.05)
        m.roll((s * .27, .08, 0), (0, -.40, 0), .20, .06, "steam", melt=.06)
    m.ball((0, .0, 0), (.24, .24, .17), "steam", melt=.05)
    return m


MODELS = {"rail_engine": engine, "rail_engine_glow": engine_glow, "rail_engine_gear": engine_gear,
          "rail_wagon": carriage, "rail_wagon_roof": carriage_roof, "rail_wagon_roof_glow": carriage_roof_glow, "rail_wagon_gear": carriage_gear, "rail_wagon_swing": carriage_swing,
          "rail_wagon_glow": carriage_glow, "rail_wagon_cloth": carriage_cloth, "rail_puff": puff, "rail_heart": heart_puff}
