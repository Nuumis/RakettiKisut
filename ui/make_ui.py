"""Paints the pictures of the screen: ui/icons.png, where each one is in it
(ui/icons.gd) and the grain of the paper (ui/paper.png).

The shapes are drawn by scripts/icon.gd. This starts the game's own program to
save each of them large and flat (ui/bake.tscn), and then paints them as in a
picture book: uneven ink lines, and watercolour that gathers at the edges.

After adding or changing a picture in icon.gd, run this again. Until then a new
picture is drawn flat, which works but looks plainer.

Needs numpy and Pillow:  python ui/make_ui.py PATH-TO-GODOT
"""
import os
import subprocess
import sys
import tempfile
from multiprocessing import Pool

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
CELL = 192        # how big each picture is in icons.png
COLUMNS = 12
INK = np.array([0x43, 0x29, 0x1f], np.float32) / 255


def clouds(shape, size, seed, layers=4):
    """Soft uneven clouds from 0 to 1. They meet themselves at the edges."""
    out = np.zeros(shape, np.float32)
    total, part = 0.0, 1.0
    rng = np.random.RandomState(seed)
    for k in range(layers):
        n = max(2, int(round(shape[0] / size * 2**k)))
        grid = rng.rand(n, n).astype(np.float32)
        y = np.linspace(0, n, shape[0], endpoint=False)
        x = np.linspace(0, n, shape[1], endpoint=False)
        i, j = y.astype(int), x.astype(int)
        f, g = y - i, x - j
        f, g = (f * f * (3 - 2 * f))[:, None], (g * g * (3 - 2 * g))[None, :]
        a, b = grid[i][:, j], grid[i][:, (j + 1) % n]
        c, d = grid[(i + 1) % n][:, j], grid[(i + 1) % n][:, (j + 1) % n]
        out += part * ((a * (1 - g) + b * g) * (1 - f) + (c * (1 - g) + d * g) * f)
        total += part
        part *= 0.5
    return out / total


def soft(mask, radius):
    """Blurs a mask, 0 to 1."""
    return np.asarray(Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius)), np.float32) / 255


def crisp(mask, at, width):
    return np.clip((mask - at) / width + 0.5, 0, 1)


def shifted(picture, dx, dy):
    """The picture with every dot taken from a little way off."""
    h, w = picture.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    x, y = np.clip(x + dx, 0, w - 1.001), np.clip(y + dy, 0, h - 1.001)
    i, j = y.astype(int), x.astype(int)
    f, g = (y - i), (x - j)
    if picture.ndim == 3:
        f, g = f[..., None], g[..., None]
    return (picture[i, j] * (1 - f) * (1 - g) + picture[i, j + 1] * (1 - f) * g
            + picture[i + 1, j] * f * (1 - g) + picture[i + 1, j + 1] * f * g)


def paint(job):
    path, seed = job
    flat = np.asarray(Image.open(path).convert("RGBA"), np.float32) / 255
    # (All the sizes below are in dots of a picture this big.)
    assert flat.shape[0] == 576, flat.shape
    h, w = flat.shape[:2]
    alpha, color = flat[..., 3], flat[..., :3]
    ink = np.clip(1 - np.abs(color - INK).max(2) * 18, 0, 1) * (alpha > 0.5)
    # The colours without the lines: each spreads under the line beside it.
    bare = (alpha > 0.95) * (soft(ink, 1.5) < 0.06)
    under, weight = np.zeros_like(color), np.zeros((h, w), np.float32)
    for radius in (2, 6, 15, 45):
        known = soft(bare, radius)
        blurred = np.stack([soft(color[..., k] * bare, radius) for k in range(3)], 2)
        share = np.clip(known * 6, 0, 1) * (1 - weight)
        under += blurred / np.maximum(known, 1e-3)[..., None] * share[..., None]
        weight += share
    under = np.where(bare[..., None] > 0, color, under / np.maximum(weight, 1e-3)[..., None])
    # By hand: round corners, and lines that are not quite straight.
    much = 3.2
    dx = (clouds((h, w), 90, seed) - 0.5) * 2 * much * 2
    dy = (clouds((h, w), 90, seed + 1) - 0.5) * 2 * much * 2
    ink, whole, under = shifted(ink, dx, dy), shifted(alpha, dx, dy), shifted(under, dx, dy)
    press = clouds((h, w), 68, seed + 2, 3)
    line = crisp(soft(ink, 3.0), 0.43 + (press - 0.5) * 0.3, 0.16)
    whole = crisp(soft(whole, 3.0), 0.5, 0.14)
    # Watercolour: darker at the lines, lighter in between, with a grain.
    near = soft(line, 12) * 1.35 + soft(1 - whole, 9) * 0.7
    cloud = clouds((h, w), 142, seed + 3)
    grain = clouds((h, w), 8, seed + 4, 2)
    deep = under * np.array([0.78, 0.70, 0.72], np.float32)
    k = np.clip(near * 0.75 + (cloud - 0.5) * 0.8, 0, 1)[..., None]
    wash = under * (1 - k) + deep * k
    wash = wash + (1 - wash) * np.clip((0.46 - cloud) * 2.4, 0, 1)[..., None] * 0.2
    wash = np.clip(wash * (1 + (grain - 0.5)[..., None] * 0.13), 0, 1)
    tone = INK * (0.92 + 0.3 * press[..., None])
    out = wash * (1 - line[..., None]) + tone * line[..., None]
    full = np.maximum(whole, line)
    picture = np.concatenate([np.clip(out, 0, 1) * full[..., None], full[..., None]], 2)
    small = np.stack([np.asarray(Image.fromarray(picture[..., c]).resize((CELL, CELL), Image.LANCZOS)) for c in range(4)], 2)
    a = np.clip(small[..., 3:], 0, 1)
    small[..., :3] = np.where(a > 0.003, small[..., :3] / np.maximum(a, 0.003), INK)
    small[..., 3:] = a
    return (np.clip(small, 0, 1) * 255 + 0.5).astype(np.uint8)


def paper():
    """White paper with a grain, to be coloured by what is cut out of it."""
    n = 512
    y, x = np.mgrid[0:n, 0:n]
    cloud = clouds((n, n), 170, 5, 4)
    grain = clouds((n, n), 7, 6, 2)
    thread = clouds((n, n), 26, 7, 3)
    light = 1 - np.clip((0.56 - cloud) * 0.30, 0, 0.08) - np.clip(0.5 - grain, 0, 1) * 0.10 - np.clip(np.abs(thread - 0.5) * -8 + 0.35, 0, 1) * 0.035
    light = np.clip(light + 0.012, 0, 1)
    tint = np.stack([light, light ** 1.06, light ** 1.2], 2)
    Image.fromarray((tint * 255 + 0.5).astype(np.uint8)).save(os.path.join(HERE, "paper.png"), optimize=True)


def main():
    paper()
    if len(sys.argv) < 2:
        return
    with tempfile.TemporaryDirectory() as flat:
        if len(sys.argv) > 2:
            flat = sys.argv[2]  # (already saved there)
        else:
            subprocess.run([sys.argv[1], "--path", os.path.dirname(HERE), "--position", "4000,3000", "res://ui/bake.tscn", "--", "--nosave",
                            "--bake=" + flat.replace("\\", "/")], timeout=170, check=False)
        names = sorted(n[:-4] for n in os.listdir(flat) if n.endswith(".png"))
        with Pool(8) as pool:
            pictures = pool.map(paint, [(os.path.join(flat, n + ".png"), 10 + i * 7) for i, n in enumerate(names)])
    rows = (len(names) + COLUMNS - 1) // COLUMNS
    sheet = np.zeros((rows * CELL, COLUMNS * CELL, 4), np.uint8)
    for i, picture in enumerate(pictures):
        sheet[i // COLUMNS * CELL:(i // COLUMNS + 1) * CELL, i % COLUMNS * CELL:(i % COLUMNS + 1) * CELL] = picture
    Image.fromarray(sheet).save(os.path.join(HERE, "icons.png"), optimize=True)
    with open(os.path.join(HERE, "icons.gd"), "w", encoding="utf8", newline="\n") as file:
        file.write("extends RefCounted\n## Where each picture is in icons.png. Written by make_ui.py.\n\n")
        file.write("const CELL := %d\nconst COLUMNS := %d\nconst NAMES := [\n" % (CELL, COLUMNS))
        for k in range(0, len(names), 10):
            file.write("\t" + ", ".join('"%s"' % n for n in names[k:k + 10]) + ",\n")
        file.write("]\n")
    print(len(names), "pictures")


if __name__ == "__main__":
    main()
