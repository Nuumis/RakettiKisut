"""The hero of the game, a girl or a boy with a cat's ears: the bare body, the two heads (their
faces are painted by shaders/hero_face.gdshader), the ears and the tails. See hero_rig.py for the
frame they are made on, hero_hair.py for the hair and hero_wear.py for the clothes.
"""
import numpy as np

from hero_rig import Hero, smooth

SKIN = ("f8dcb8", "e3ae8d")
HAIR = ("5a3a2c", "43291f")


def body():
    """Arms, legs, neck and feet; under the clothes a white vest and pants. The same for both."""
    m = Hero("hero_body", cell=.0066, tris=2600, paints={"skin": SKIN, "under": ("fffbe2", "e6dcb4")}, reach=.025, crease=.009)
    m.ball((0, .525, .002), (.086, .075, .070), "under", melt=.03)
    m.ball((0, .425, -.002), (.080, .085, .070), "under", melt=.04)
    m.ball((0, .345, .004), (.092, .058, .074), "under", melt=.04)
    m.roll((0, .585, .006), (0, .67, .004), .043, .040, "skin", melt=.028)

    def arm(a, s):
        a.roll((0, -.004, 0), (0, -.115, 0), .0355, .0300, "skin", melt=.02)
        a.ball((0, .012, 0), (.030, .026, .034), "under", melt=.02)

    def fore(a, s):
        a.rope([(0, 0, 0), (0, -.035, .002), (0, -.075, .001), (0, -.104, 0)], [.0295, .0300, .0245, .0205], "skin", melt=.012)
        # The hand hangs with its palm toward the thigh: soft, the fingers together and a little bent.
        a.ball((-.001 * s, -.124, .000), (.0195, .029, .0275), "skin", melt=.016)
        for z, low, thick in ((-.0195, .036, .0088), (-.0065, .041, .0094), (.0065, .039, .0092), (.0185, .031, .0082)):
            a.rope([(.001 * s, -.136, z * .92), (-.004 * s, -.151, z), (-.0125 * s, -.128 - low, z * .95)], [.0100, thick, thick * .86], "skin", melt=.004)
        a.rope([(-.004 * s, -.112, -.018), (-.010 * s, -.127, -.033), (-.014 * s, -.143, -.036)], [.0110, .0102, .0086], "skin", melt=.009)
    m.limbs("arm", arm)
    m.limbs("fore", fore)

    def leg(a, s):
        a.ball((-.012 * s, .010, .004), (.050, .045, .056), "under", melt=.03)
        a.rope([(-.006 * s, -.010, .003), (0, -.065, -.001), (0, -.13, 0)], [.0500, .0465, .0375], "skin", melt=.016)
        a.ball((0, -.128, -.020), (.022, .022, .020), "skin", melt=.02)

    def shin(a, s):
        a.rope([(0, 0, 0), (0, -.045, .006), (0, -.085, .004), (0, -.118, .002)], [.0375, .0365, .0305, .0255], "skin", melt=.012)

    def foot(a, s):
        turn = np.radians(-7.0 * s)
        at = lambda x, y, z: (x * np.cos(turn) + z * np.sin(turn), y, -x * np.sin(turn) + z * np.cos(turn))
        a.ball(at(0, -.020, .010), (.0265, .027, .028), "skin", melt=.018)
        a.roll(at(0, -.022, .000), at(.001 * s, -.033, -.050), .0245, .0205, "skin", melt=.016, flat=((0, 1, 0), .78))
        # The toes: the big one on the inside.
        for i, (x, z, thick) in enumerate(((-.0165, -.074, .0118), (-.0035, -.074, .0090), (.0065, -.070, .0082), (.0155, -.064, .0075), (.0225, -.056, .0070))):
            a.ball(at(x * s, -.0405 + thick * .15, z), (thick, thick * .85, thick * 1.35), "skin", melt=.006)
    m.limbs("leg", leg)
    m.limbs("shin", shin)
    m.limbs("foot", foot)
    # The vest ends at a round neck, the pants at the top of the legs.
    return m


def _head(name, boy):
    """The face is one smooth egg with soft cheeks; its middle is at (0, 0, 0). Eyes, mouth and blush are painted by the shader."""
    m = Hero(name, cell=.0125, tris=2100, paints={"skin": SKIN}, worn=False, crease=0)
    m.ball((0, .004, 0), (.198, .194, .196), "skin")
    if boy:
        # A little more jaw and a little less cheek.
        m.both(lambda s: m.ball((.080 * s, -.070, -.086), (.090, .088, .096), "skin", melt=.10))
        m.ball((0, -.118, -.096), (.088, .070, .080), "skin", melt=.10)
    else:
        m.both(lambda s: m.ball((.083 * s, -.064, -.086), (.096, .092, .100), "skin", melt=.10))
        m.ball((0, -.112, -.100), (.080, .070, .078), "skin", melt=.10)
    # The nose is hardly there: a button.
    m.ball((0, -.030, -.1995), (.0125, .0105, .0110), "skin", melt=.012)
    # The part under the hair is never seen.
    m.hidden = lambda p: (p[:, 2] > .075) & (p[:, 1] > -.06)
    return m


MODELS = {
    "hero_body": body,
    "hero_head_girl": lambda: _head("hero_head_girl", False),
    "hero_head_boy": lambda: _head("hero_head_boy", True),
}


# ---- a cat's ears. Made for her right side: the ear stands on (0, 0, 0), leans outward in the game, and opens to the front

def _ear(name, tris=520, **more):
    return Hero(name, cell=.0065, tris=tris, paints={"fur": HAIR, "inside": ("f4b0a4", "d98982"), "tip": ("43291f", "2e1c15"), "white": ("fffbe2", "e6dcb4")}, worn=False, reach=.016, crease=0, **more)


def _shell(m, outline, thick, depth=.016, paint="fur"):
    """An ear as a bowl: `outline` is its width at each height [(height, half width)], `thick` how deep it is from front to back."""
    high = np.array([o[0] for o in outline], np.float32)
    wide = np.array([o[1] for o in outline], np.float32)

    def far(p):
        w = np.interp(p[:, 1], high, wide)
        d = np.interp(p[:, 1], high, wide * thick / wide.max())
        w, d = np.maximum(w, .0015), np.maximum(d, .0015)
        k = np.sqrt((p[:, 0] / w) ** 2 + (p[:, 2] / d) ** 2)
        side = (k - 1.0) * np.minimum(w, d) * .82
        ends = np.maximum(p[:, 1] - high[-1], high[0] - p[:, 1])
        return np.maximum(side, ends).astype(np.float32)
    m.shape(far, (-wide.max(), high[0], -thick), (wide.max(), high[-1], thick), paint, melt=.006)


def _hollow(m, points, thick, front, paint="inside", melt=.006):
    """The pink inside: a shallow dent in the front."""
    m.rope([(x, y, front) for x, y in points], thick, None, None, melt, "cut", 4)
    m.rope([(x, y, front + .004) for x, y in points], [t * 1.02 for t in thick], paint, None, 0, "paint", 4)


def _pink(m, outline, top, share=.66):
    """The pink skin that shows in front, up to the height `top`: a narrow dark rim is left round it."""
    high = np.array([o[0] for o in outline], np.float32)
    wide = np.array([o[1] for o in outline], np.float32)

    def far(p):
        pinch = np.clip((top - p[:, 1]) / (top * .5), 0, 1) ** .62
        return np.maximum(np.maximum(np.abs(p[:, 0]) - np.interp(p[:, 1], high, wide) * share * pinch, p[:, 1] - top), p[:, 2] + .002).astype(np.float32)
    m.shape(far, (-wide.max(), high[0], -.09), (wide.max(), top, .0), "inside", None, 0, "paint")


def _fluff(m, tufts):
    """Soft white hair inside an ear: (where it begins, how high it reaches, how far it leans)."""
    for how in ("add", "paint"):
        for x, up, lean in tufts:
            m.rope([(x, -.016, -.036), (x + lean * .4, up * .5, -.044), (x + lean, up, -.036)], np.array((.0125, .0105, .002)) + (.002 if how == "paint" else 0), "white", melt=.004, how=how)


def ear_cat():
    m = _ear("ear_cat")
    edge = [(-.05, .076), (-.01, .080), (.03, .074), (.070, .056), (.110, .034), (.140, .0165), (.158, .003)]
    _shell(m, edge, .052)
    _hollow(m, [(0, .000), (0, .045), (0, .085), (.0, .118)], (.050, .044, .026, .008), -.066)
    _pink(m, edge, .128)
    _fluff(m, ((.026, .050, .010), (.006, .066, .002), (-.014, .056, -.008)))
    return m


def ear_tipped():
    m = _ear("ear_tipped")
    edge = [(-.05, .076), (-.01, .080), (.03, .074), (.070, .056), (.110, .035), (.140, .0175), (.160, .003)]
    _shell(m, edge, .052)
    _hollow(m, [(0, .000), (0, .045), (0, .082), (.0, .106)], (.050, .044, .028, .012), -.066)
    _pink(m, edge, .104)
    m.slab((0, .150, 0), (.2, .112, .2), "tip", None, 0, (0, 0, 8), .01, "paint")
    _fluff(m, ((.026, .046, .010), (.006, .060, .002), (-.014, .050, -.008)))
    return m


def ear_folded():
    """Its tip has fallen forward, as on a puppy or a soft old cloth cat."""
    m = _ear("ear_folded")
    edge = [(-.05, .076), (-.01, .080), (.03, .075), (.062, .064), (.088, .046), (.100, .020)]
    _shell(m, edge, .050)
    _hollow(m, [(0, .000), (0, .030), (0, .058)], (.050, .045, .034), -.066)
    _pink(m, edge, .066)
    # The flap: broad where it folds, its point hanging over the pink. (It is darker, or nobody would see it.)
    for how, more in (("add", 0), ("paint", .004)):
        m.rope([(-.002, .080, .000), (.000, .094, -.026), (.008, .076, -.056), (.022, .040, -.074), (.032, .008, -.080)], np.array((.042, .047, .040, .024, .003)) + more, "fur" if how == "add" else "tip", melt=.006, flat=((0, .5, -.8), .30 + more * 20), per=5, how=how)
    return m


def ear_lynx():
    """A long dark tuft on the tip and a beard of white at its foot."""
    m = _ear("ear_lynx", tris=640)
    edge = [(-.05, .078), (-.01, .082), (.03, .076), (.070, .058), (.110, .036), (.140, .019), (.160, .006)]
    _shell(m, edge, .052)
    _hollow(m, [(0, .000), (0, .045), (0, .080), (.0, .104)], (.050, .044, .028, .012), -.066)
    _pink(m, edge, .112)
    m.slab((0, .176, 0), (.2, .110, .2), "tip", None, 0, (0, 0, 8), .01, "paint")
    for lean, high, back in ((.004, .222, .010), (.018, .200, .014), (-.010, .196, .000)):
        m.rope([(lean * .2, .118, .002), (lean * .5, .160, .000), (lean, high, back)], (.0130, .0105, .0015), "tip", melt=.004)
    _fluff(m, ((.040, .060, .014), (.020, .076, .008), (.000, .070, .000), (-.020, .058, -.012)))
    return m


def ear_bear():
    """Small and quite round, like a bear cub's."""
    m = _ear("ear_bear")
    edge = [(-.05, .062), (-.01, .070), (.025, .072), (.055, .066), (.080, .052), (.098, .032), (.107, .010)]
    _shell(m, edge, .050)
    _hollow(m, [(0, .000), (0, .030), (0, .056)], (.046, .044, .036), -.070)
    _pink(m, edge, .086)
    return m


def ear_fennec():
    """The big sails of a desert fox."""
    m = _ear("ear_fennec", tris=640)
    edge = [(-.05, .070), (-.01, .080), (.035, .090), (.085, .084), (.135, .062), (.180, .034), (.208, .015), (.226, .003)]
    _shell(m, edge, .056)
    _hollow(m, [(0, -.004), (0, .050), (0, .105), (.0, .160), (0, .180)], (.050, .056, .048, .024, .008), -.068)
    _pink(m, edge, .184)
    _fluff(m, ((.046, .074, .020), (.026, .100, .012), (.004, .084, .000), (-.018, .092, -.010), (-.036, .064, -.016)))
    return m


MODELS.update({"ear_cat": ear_cat, "ear_tipped": ear_tipped, "ear_folded": ear_folded, "ear_lynx": ear_lynx, "ear_bear": ear_bear, "ear_fennec": ear_fennec})


# ---- the tails. They grow from (0, 0, 0) backward (+z); the shader waves them from side to side, more toward the tip

def _tail(name, tris=700, cell=.0080, **more):
    return Hero(name, cell=cell, tris=tris, paints={"fur": HAIR, "tip": ("43291f", "2e1c15"), "white": ("fffbf0", "e2dcc8")}, worn=False, reach=.018, crease=0, **more)


# Out and a little down, and up again with a hook at its end, like a question mark.
HOOK = [(0, .004, -.030), (0, -.016, .035), (0, -.040, .100), (0, -.022, .165), (.002, .045, .212), (.004, .130, .222), (.008, .205, .196), (.014, .240, .150), (.018, .232, .112)]


def tail_slim(name="tail_slim", rings=False):
    m = _tail(name, 620)
    line = [np.array(q) for q in HOOK]
    m.rope(HOOK, (.024, .0265, .0255, .0245, .0240, .0230, .0220, .0205, .0150), "fur", melt=.01, per=5)
    if rings:
        # Rings of the darker colour, closer together toward the dark tip.
        for a, b, t, half in ((2, 3, .1, .0130), (3, 4, .15, .0135), (4, 5, .05, .0135), (4, 5, .82, .0130), (5, 6, .62, .0125)):
            at = line[a] + (line[b] - line[a]) * t
            way = line[b] - line[a]
            m.slab(at, (.12, half * 2, .12), "tip", None, 0, (np.degrees(np.arctan2(way[2], way[1])), 0, 0), .002, "paint")
        m.ball((.017, .238, .134), (.05, .036, .052), "tip", melt=0, how="paint")
    return m


def _fur(m, line, thick, rows, tufts=5, paint="fur"):
    """Broad soft points of fur along a tail that lie toward its tip, in rows at these parts of its length."""
    line, thick = np.array(line, np.float32), np.array(thick, np.float32)
    ts = np.linspace(0, 1, len(line))
    at = lambda t: np.array([np.interp(t, ts, line[:, k]) for k in range(3)])
    for r, t in enumerate(rows):
        size = float(np.interp(t, ts, thick))
        ahead = t + size * 1.5 / float(np.linalg.norm(np.diff(line, axis=0), axis=1).sum())
        for i in range(tufts):
            a = (i + .5 * (r % 2)) / tufts * 2 * np.pi

            def side(u, much):
                way = at(min(u + .05, 1)) - at(max(u - .05, 0))
                way /= np.linalg.norm(way)
                x = np.array((1.0, 0, 0))
                y = np.cross(way, x)
                return at(min(u, 1)) + (x * np.cos(a) + y * np.sin(a)) * much
            m.rope([side(t - .04, size * .35), side(t + (ahead - t) * .45, size * .74), side(ahead, size * 1.12)], (size * .60, size * .52, .003), paint, melt=.010, per=4)


def tail_bushy():
    """As thick as a bottle brush, with a soft point."""
    m = _tail("tail_bushy", 1000, .0088)
    line = [(0, .004, -.030), (0, -.012, .036), (0, -.020, .100), (0, .012, .162), (.002, .078, .206), (.004, .158, .214), (.008, .232, .186), (.012, .282, .140)]
    thick = (.024, .032, .044, .052, .056, .053, .042, .003)
    m.rope(line, thick, "fur", melt=.01, per=5)
    _fur(m, line, thick, (.34, .52, .70))
    return m


def tail_fox():
    """A long brush with a white tip."""
    m = _tail("tail_fox", 1000, .0088)
    line = [(0, .004, -.030), (0, -.030, .040), (0, -.062, .112), (0, -.058, .190), (.002, -.010, .254), (.004, .060, .284), (.006, .126, .280), (.008, .182, .254)]
    thick = (.022, .028, .046, .060, .064, .056, .036, .003)
    m.rope(line, thick, "fur", melt=.01, per=5)
    _fur(m, line, thick, (.36, .56))
    # The white of the tip begins with points between the fur.
    m.rope([(.004, .072, .285)] + line[6:], (.074, .070, .040), "white", melt=0, how="paint", per=4)
    for i in range(5):
        a = i / 5 * 2 * np.pi
        m.rope([(.050 * np.cos(a), .050, .284 - .050 * np.sin(a)), (.058 * np.cos(a), .000, .262 - .058 * np.sin(a))], (.030, .004), "white", melt=0, how="paint", per=2)
    return m


def tail_bobtail():
    """A ball of wool."""
    m = _tail("tail_bobtail", 420, .0078)
    m.ball((0, .010, .036), .046, "fur", melt=.01)
    for i in range(22):
        y = 1 - 2 * (i + .5) / 22
        r = np.sqrt(1 - y * y)
        d = np.array((np.cos(i * 2.399963) * r, y, np.sin(i * 2.399963) * r))
        if d[2] > -.6:
            m.ball(np.array((0, .010, .036)) + d * .040, .0190, "fur", melt=.006)
    return m


MODELS.update({"tail_slim": tail_slim, "tail_striped": lambda: tail_slim("tail_striped", True), "tail_bushy": tail_bushy, "tail_fox": tail_fox, "tail_bobtail": tail_bobtail})
