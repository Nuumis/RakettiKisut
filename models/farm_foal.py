"""Nöpö, the foal of the farm: long thin legs, a short body, a big head, a mane like a brush and a tail like a powder puff.
How to make it again: see make_models.py. It moves like the pony (scripts/critters/pony.gd)."""
import numpy as np

from animal_clay import Beast, Part
from clay import curve
from farm_beasts import FRONT, HIND, hoofed


def foal():
    m = Beast("foal", cell=0.0092, tris=2900, folds=.05, paints={
        "fur": ("d79257", "9a6040"), "pale": ("f8e3c4", "cfab8b"), "mane": ("f9e8c4", "d3b088"), "hoof": ("6b5042", "46332c"),
        "ear": ("f3cbb2", "c39782"), "white": ("fff8ea", "dccab2"), "nose": ("5a3f38", "3c2925")})
    m.bone("hips", None, (0, .412, .118))
    m.bone("waist", "hips", (0, .424, .018))
    m.bone("chest", "waist", (0, .416, -.085))
    m.bone("neck", "chest", (0, .440, -.142))
    m.bone("neck2", "neck", (0, .520, -.190))
    h = Part((0, .618, -.238), 1.20, tip=-24)
    m.bone("head", "neck2", h(0, -.020, .036))
    m.bone("jaw", "head", h(0, -.046, -.006))
    # A narrow chest, a tucked-up belly, a small round rump.
    m.ball((0, .392, -.098), (.080, .094, .094), "fur", "chest", .05)
    m.ball((0, .398, .010), (.084, .080, .120), "fur", "waist", .05)
    m.ball((0, .406, .114), (.084, .088, .088), "fur", "hips", .05)
    m.rope([(0, .420, -.112), (0, .515, -.182), h(0, -.010, .026)], [.078, .060, .060], "fur", ["neck", "neck2", "head"], .045, per=4)
    # The head of a child: a high round brow, a short nose, a soft muzzle.
    m.ball(h(0, .012, .002), h.r(.068, .070, .074), "fur", "head", .034)
    m.roll(h(0, .000, -.036), h(0, -.018, -.104), h.r(.052), h.r(.039), "fur", "head", .034)
    m.ball(h(0, -.022, -.122), h.r(.043, .038, .034), "pale", "head", .020)
    m.roll(h(0, -.046, -.046), h(0, -.052, -.110), h.r(.035), h.r(.026), "pale", "jaw", .014)

    def side(s):
        n = "l" if s < 0 else "r"
        m.ball(h(.032 * s, -.026, -.010), h.r(.036, .046, .050), "fur", "head", .020)
        m.ball(h(.022 * s, -.012, -.132), h.r(.020, .021, .020), "pale", "head", .010)
        m.bone("ear_" + n, "head", h(.038 * s, .062, .032))
        hoofed(m, s, FRONT, [(.050, .370, -.100), (.060, .285, -.080), (.054, .172, -.098), (.054, .064, -.096), (.054, .030, -.104)],
               [.052, .037, .0275, .0205, .0240], "fur", "chest", (.030, .036, .036, "hoof"), split=False)
        hoofed(m, s, HIND, [(.048, .384, .106), (.070, .290, .058), (.058, .190, .148), (.058, .064, .130), (.058, .030, .120)],
               [.068, .048, .0275, .0210, .0245], "fur", "hips", (.030, .036, .036, "hoof"), split=False)
        for x, z, low in ((.054, -.098, .105), (.058, .128, .120)):
            m.ball((x * s, .050, z), (.062, low * .5, .062), "white", None, how="paint")
            m.ball((x * s, .008, z - .006), (.060, .034, .068), "hoof", None, how="paint")
        # Knees one can see: it is all legs.
        m.ball((.054 * s, .174, -.102), (.0305, .034, .031), "fur", "hand_" + n, .014)
        m.ball((.058 * s, .194, .146), (.0300, .036, .032), "fur", "foot_" + n, .014)
    m.both(side)
    m.ball((0, .315, .010), (.070, .040, .130), "pale", None, how="paint")
    # A star on its brow and a snip on its nose.
    m.ball(h(0, .046, -.066), h.r(.021, .026, .030), "white", None, how="paint")
    m.roll(h(0, .012, -.094), h(0, .000, -.126), h.r(.007), h.r(.011), "white", None, how="paint")
    for s, n in ((-1, "l"), (1, "r")):
        m.ear(h(.036 * s, .054, .032), h(.066 * s, .146, .006), h.r(.0270), (.5 * s, -.1, -1), "fur", "ear", "ear_" + n, thick=.010, cup=.42, shape="leaf", close=.5, rim=.68, rows=6)
    # The mane stands up like a brush.
    line = curve(np.array([h(0, .030, .044), h(0, -.002, .062), (0, .530, -.150), (0, .468, -.094)]), 5)
    m.bone("mane", "neck2", (0, .560, -.160))
    m.bone("mane2", "neck", (0, .490, -.110))
    count = 9
    for i in range(count):
        t = i / (count - 1)
        p = np.array([np.interp(t, np.linspace(0, 1, len(line)), line[:, k]) for k in range(3)])
        lean = .022 * (-1 if i % 2 else 1)
        top = m.on_skin(p, (0, .55, .83))
        long = .052 + .016 * np.sin(i * 2.1)
        m.tuft(top - np.array([0, .010, .008]), top + np.array([lean, long * .62, long * .80]), .0255 if i < count - 1 else .020, "mane", "mane" if t < .55 else "mane2", .012)
    m.bone("forelock", "head", h(0, .072, .008))
    for dx, to, long, low in ((.004, .012, .062, .072), (-.014, -.034, .046, .070), (.018, .040, .040, .074)):
        path = curve(np.array([(*h(dx, .070, .026), h.r(.022)), (*h((dx + to) * .5, .092, -.016), h.r(.020)), (*h(to, low, -long), h.r(.005))]), 4)
        for p, q in zip(path[:-1], path[1:]):
            m.roll(p[:3], q[:3], float(p[3]), float(q[3]), "mane", "forelock", .007)
    # The tail: short and fluffy.
    tail = [(0, .470, .186), (0, .462, .222), (0, .412, .252), (0, .345, .262), (0, .275, .270)]
    names = ["tail", "tail2", "tail3", "tail4"]
    for i, name in enumerate(names):
        m.bone(name, "hips" if i == 0 else names[i - 1], tail[i])
    m.rope(tail, [.016, .026, .036, .034, .004], "mane", names + ["tail4"], .010, per=4)
    m.tuft((.010, .345, .262), (.034, .262, .252), .022, "mane", "tail4", .010)
    m.tuft((-.012, .355, .260), (-.036, .275, .262), .020, "mane", "tail3", .010)
    m.eye(h(.0600, .010, -.036), (.84, .10, -.54), h.r(.0245), h.r(.0255), tilt=.05)
    m.line([h(.024, .000, -.156), h(.030, -.012, -.150)], .0034, way=(.35, 0, -1), end=.0020)
    m.line([h(0, -.046, -.148), h(.026, -.045, -.136), h(.038, -.038, -.104)], .0017, end=.0011, way=(.4, -.2, -.6), per=2)
    m.mark("top", h(0, .084, 0))
    m.mark("mouth", h(0, -.052, -.146))
    m.mark("seat", (0, .475, .02))
    return m


MODELS = {"foal": foal}
