"""For whoever makes props: which lines of a model are heavy, where one can look into something hollow, and what floats.
It looks at all files models/props_*.py; nothing here is part of the game.

    python models/props_check.py heavy prop_well prop_lamp          the lines that make the most triangles
    python models/props_check.py count now.json [before.json]       the triangles of every model, and what has changed since
    python models/props_check.py holes [prop_basket | props_food]   looks at each from 16 sides and tells where the inside of a skin shows
    python models/props_check.py loose [prop_bench | props_market]   parts that touch nothing: they float in the air (the clay counts here; it takes
                                                                    a few minutes for all, a few seconds for one)
    python models/props_check.py picture OUT.png prop_basket:57:40  shows it (seen from azimuth 57, 40 degrees up): what is inside out is magenta

Azimuth 0 looks at a thing from behind (+Z), 180 from the front. Only the exact shapes are looked at, not the clay: what is
"hollow" there may lie on a clay body. Small leaves of one side before something solid are harmless; a few per cent of
a lathe, a cut board or a sheet are usually a real hole. Nothing at all where something should be is not found: look at a picture too.
What another model holds is told as loose as well and is no fault: a gate's leaf, the load and the sign of a stall.
"""
import collections
import glob
import importlib
import json
import linecache
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MODELS = {}  # (make_models.py looks into every file)
GAP = .010   # (a front this close behind it fills the hole)
NEAR = .007  # (parts this close to each other touch)


def _files():
    return [os.path.splitext(os.path.basename(p))[0] for p in sorted(glob.glob(os.path.join(HERE, "props_*.py"))) if not p.endswith(("props_check.py", "props_list.py"))]


def _all():
    return {name: where for where in _files() for name in importlib.import_module(where).MODELS}


def _make(where, name, top=False):
    """The model, and for each piece of its exact shapes the line that made it (`top`: the line of the model's own function)."""
    from prop_kit import Prop
    fn = importlib.import_module(where).MODELS[name]
    lines = []

    class Watch(list):
        def append(self, piece):
            super().append(piece)
            f, found = sys._getframe(1), None
            while f:
                file = os.path.basename(f.f_code.co_filename)
                if file.startswith("props_") and file != "props_check.py" and (found is None or (top and f.f_code.co_name == fn.__name__)):
                    found = (file, f.f_lineno)
                f = f.f_back
            lines.append(found)
    old = Prop.__init__

    def init(self, *a, **k):
        old(self, *a, **k)
        self.extra = Watch()
    Prop.__init__ = init
    try:
        return fn(), lines
    finally:
        Prop.__init__ = old


def _line(at, most=150):
    return "%s:%d  %s" % (at[0], at[1], linecache.getline(os.path.join(HERE, at[0]), at[1]).strip()[:most])


def heavy(names):
    where = _all()
    for name in names:
        m, lines = _make(where[name], name, True)
        sums = collections.Counter()
        for piece, at in zip(m.extra, lines):
            sums[at] += len(piece[2])
        print("== %s: %d exact, about %d of clay" % (name, sum(sums.values()), m.tris if m.lumps else 0))
        for at, n in sums.most_common(9):
            print("   %5d  %s" % (n, _line(at)))


def count(out, before=None):
    now = {name: sum(len(e[2]) for e in importlib.import_module(where).MODELS[name]().extra) for name, where in _all().items()}
    with open(out, "w") as f:
        json.dump(now, f)
    if before:
        with open(before) as f:
            old = json.load(f)
        print("  ".join("%s %d>%d" % (n[5:], old.get(n, 0), now[n]) for n in now if old.get(n) != now[n]))
        print(sum(old.values()), ">", sum(now.values()))
    else:
        print(sum(now.values()), "triangles in", len(now), "models")


def _seen(points, corners, azimuth, height, size):
    """Which triangle one sees in each of size x size points of a picture (-1: none), and which triangles look away."""
    import numpy as np
    lo, hi = points.min(0), points.max(0)
    mid, half = (lo + hi) / 2, np.linalg.norm(hi - lo) / 2
    a, e = np.radians(azimuth), np.radians(height)
    eye = np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)])
    right = np.cross((0, 1, 0), eye)
    right /= np.linalg.norm(right)
    up = np.cross(eye, right)
    q = points[corners] - mid
    X, Y, Z = q @ right / half, q @ up / half, q @ eye
    area = (X[:, 1] - X[:, 0]) * (Y[:, 2] - Y[:, 0]) - (X[:, 2] - X[:, 0]) * (Y[:, 1] - Y[:, 0])
    best, who = np.full((size, size), -1e9), np.full((size, size), -1)
    for t in np.concatenate([np.nonzero(area > 1e-9)[0], np.nonzero(area < -1e-9)[0]]):
        x, y, z = X[t], Y[t], Z[t]
        x0, x1 = int(np.ceil((x.min() + 1) * size / 2 - .5)), int(np.floor((x.max() + 1) * size / 2 - .5))
        y0, y1 = int(np.ceil((y.min() + 1) * size / 2 - .5)), int(np.floor((y.max() + 1) * size / 2 - .5))
        if x1 < x0 or y1 < y0:
            continue
        gx = (np.arange(x0, x1 + 1) + .5) * 2 / size - 1
        gy = ((np.arange(y0, y1 + 1) + .5) * 2 / size - 1)[:, None]
        b = ((gx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (gy - y[0])) / area[t]
        c = ((x[1] - x[0]) * (gy - y[0]) - (gx - x[0]) * (y[1] - y[0])) / area[t]
        d = z[0] + b * (z[1] - z[0]) + c * (z[2] - z[0])
        there = np.s_[y0:y1 + 1, x0:x1 + 1]
        win = (b >= 0) & (c >= 0) & (b + c <= 1) & (d > best[there] + (0 if area[t] > 0 else GAP))
        best[there][win] = d[win]
        who[there][win] = t
    return who, area < 0


def _together(m):
    import numpy as np
    points, corners, first = [], [], 0
    for e in m.extra:
        points.append(e[0])
        corners.append(e[2] + first)
        first += len(e[0])
    return np.concatenate(points).astype(float), np.concatenate(corners)


def _look(job):
    where, name = job
    m, lines = _make(where, name)
    if not m.extra:
        return name, []
    points, corners = _together(m)
    of = [at for piece, at in zip(m.extra, lines) for _ in range(len(piece[2]))]
    out = []
    for height in (8, 40):
        for k in range(8):
            who, away = _seen(points, corners, k * 45 + 12, height, 90)
            seen = who >= 0
            back = seen & away[who]
            if back.sum() > 6 and back.sum() > .006 * seen.sum():
                out.append((back.sum() / seen.sum(), k * 45 + 12, height, collections.Counter(of[t] for t in who[back]).most_common(2)))
    return name, sorted(out, reverse=True)


def holes(wanted):
    from multiprocessing import Pool
    jobs = [(where, name) for name, where in _all().items() if not wanted or name in wanted or where in wanted]
    with Pool(min(6, len(jobs))) as pool:
        for name, out in pool.imap(_look, jobs):
            if out:
                share, azimuth, height, lines = out[0]
                print("%-28s %2d views, worst %4.1f%% from %d:%d  %s" % (name, len(out), share * 100, azimuth, height, " | ".join(_line(at, 70) for at, _ in lines)))


def _apart(job):
    """The parts of a model that neither stand on the ground, hang from its zero, nor touch a part that does."""
    import numpy as np
    where, name = job
    m, lines = _make(where, name)
    parts = []  # [its points close to each other, the line that made it, its lowest and highest corner]
    for piece, at in zip(m.extra, lines):
        p, c = np.asarray(piece[0], float), piece[2]
        _, same = np.unique(np.round(p, 5), axis=0, return_inverse=True)
        same = same.reshape(-1)
        boss = np.arange(same.max() + 1)

        def top(i):
            while boss[i] != i:
                boss[i] = boss[boss[i]]
                i = boss[i]
            return i
        for a, b, d in same[c]:
            boss[top(a)] = top(b)
            boss[top(d)] = top(b)
        of = np.array([top(i) for i in same[c[:, 0]]])
        for k in np.unique(of):
            t = p[c[of == k]]
            many = max(int(np.ceil(np.linalg.norm(t - np.roll(t, 1, axis=1), axis=2).max() / (NEAR * .8))), 1)
            i, j = np.meshgrid(np.arange(many + 1), np.arange(many + 1))
            keep = i + j <= many
            u, v = (i[keep] / many)[None, :, None], (j[keep] / many)[None, :, None]
            q = (t[:, None, 0] * (1 - u - v) + t[:, None, 1] * u + t[:, None, 2] * v).reshape(-1, 3)
            parts.append([np.unique(np.floor(q / NEAR).astype(np.int64) + 5000, axis=0), at, t.reshape(-1, 3).min(0), t.reshape(-1, 3).max(0)])
    if len(m.lumps):
        q = np.asarray(m._skin()[0], float)
        parts.append([np.unique(np.floor(q / NEAR).astype(np.int64) + 5000, axis=0), ("clay", 0), q.min(0), q.max(0)])
    if len(parts) < 2:
        return name, []
    key = np.concatenate([(p[0] @ np.array([100000000, 10000, 1])) for p in parts])
    owner = np.concatenate([np.full(len(p[0]), i) for i, p in enumerate(parts)])
    order = np.argsort(key, kind="stable")
    key, owner = key[order], owner[order]
    first = np.nonzero(np.concatenate([[True], key[1:] != key[:-1]]))[0]
    boss = list(range(len(parts)))

    def head(i):
        while boss[i] != i:
            boss[i] = boss[boss[i]]
            i = boss[i]
        return i
    leader = np.repeat(owner[first], np.diff(np.append(first, len(key))))
    for a, b in set(zip(owner.tolist(), leader.tolist())):
        boss[head(a)] = head(b)
    cells, one = key[first], owner[first]
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            for z in (-1, 0, 1):
                step = x * 100000000 + y * 10000 + z
                if step > 0:
                    i = np.minimum(np.searchsorted(cells, cells + step), len(cells) - 1)
                    hit = cells[i] == cells + step
                    for a, b in set(zip(one[hit].tolist(), one[i[hit]].tolist())):
                        boss[head(a)] = head(b)
    held = {head(i) for i, p in enumerate(parts) if p[2][1] < .012 or (p[2] <= .02).all() and (p[3] >= -.02).all()}
    out = collections.Counter()
    spot = {}
    for i, p in enumerate(parts):
        if head(i) not in held:
            out[p[1]] += 1
            spot.setdefault(p[1], (p[2] + p[3]) / 2)
    return name, [(n, at, spot[at]) for at, n in out.most_common(6)]


def loose(wanted):
    from multiprocessing import Pool
    jobs = [(where, name) for name, where in _all().items() if not wanted or name in wanted or where in wanted]
    with Pool(min(6, len(jobs))) as pool:
        for name, out in pool.imap(_apart, jobs):
            for n, at, spot in out:
                print("%-26s %3d x at %.2f, %.2f, %.2f  %s" % (name, n, *spot, _line(at, 90)))


def picture(out, jobs, size=330, across=5):
    import numpy as np
    from PIL import Image, ImageDraw
    where = _all()
    whole = Image.new("RGB", (across * size, (len(jobs) + across - 1) // across * size), "white")
    for i, job in enumerate(jobs):
        name, azimuth, height = job.split(":")
        m, _ = _make(where[name], name)
        points, corners = _together(m)
        paint = []
        for e in m.extra:
            c = m.paints[e[3]]
            c = str(c if isinstance(c, str) else c[0]).lstrip("#")
            paint += [[int(c[k:k + 2], 16) for k in (0, 2, 4)]] * len(e[2])
        t = points[corners]
        n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
        who, away = _seen(points, corners, float(azimuth), float(height), size)
        shown = np.full((size, size, 3), 225.0)
        seen = who >= 0
        shown[seen] = np.array(paint, float)[who[seen]] * (.62 + .38 * np.clip(n[who[seen]] @ np.array([.3, .8, .5]), 0, 1))[:, None]
        shown[seen & away[who]] = (255, 0, 255)
        tile = Image.fromarray(shown[::-1].clip(0, 255).astype(np.uint8))
        ImageDraw.Draw(tile).text((4, 4), job, fill=(0, 0, 0))
        whole.paste(tile, (i % across * size, i // across * size))
    whole.save(out)


if __name__ == "__main__":
    sys.path.insert(0, HERE)
    what, rest = (sys.argv[1] if len(sys.argv) > 1 else ""), sys.argv[2:]
    if what == "heavy" and rest:
        heavy(rest)
    elif what == "count" and rest:
        count(*rest[:2])
    elif what == "holes":
        holes(rest)
    elif what == "loose":
        loose(rest)
    elif what == "picture" and len(rest) > 1:
        picture(rest[0], rest[1:])
    else:
        print(__doc__)
