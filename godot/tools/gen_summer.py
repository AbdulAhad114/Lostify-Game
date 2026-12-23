"""Textures for Chapter 4's summer valley.

leaf_cluster.png: a spray of broad leaves on twigs for the oak, alder and
willow crowns (cut out by alpha; the foliage shader lights it through).
willow_spray.png: long hanging strands of narrow willow leaves.
flowers.png: a strip of meadow flower heads (buttercup, ox-eye daisy,
red campion, clover, cornflower) for the bank's flower cards.

Run: python3 tools/gen_summer.py   (needs Pillow and numpy)
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "assets" / "gen"


def leaf(draw, cx, cy, ang, length, width, col, vein):
    pts = []
    for i in range(17):
        t = i / 16
        w = width * math.sin(math.pi * t) ** 0.8 * (1.0 - 0.25 * t)
        pts.append((t * length, w))
    poly = [(p[0], p[1]) for p in pts] + [(p[0], -p[1]) for p in reversed(pts)]
    ca, sa = math.cos(ang), math.sin(ang)
    poly = [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in poly]
    draw.polygon(poly, fill=col)
    draw.line([(cx, cy), (cx + length * 0.92 * ca, cy + length * 0.92 * sa)], fill=vein, width=1)


def leaf_cluster(seed=4):
    rnd = random.Random(seed)
    n = 512
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    twig = (78, 62, 40, 255)
    # a few twigs from the bottom centre, leaves along them
    for k in range(7):
        a0 = -math.pi / 2 + rnd.uniform(-1.0, 1.0)
        x, y = n / 2 + rnd.uniform(-30, 30), n - 10
        for step in range(9):
            a = a0 + rnd.uniform(-0.25, 0.25)
            nx, ny = x + math.cos(a) * 34, y + math.sin(a) * 34
            d.line([(x, y), (nx, ny)], fill=twig, width=max(1, 4 - step // 3))
            for side in (-1, 1):
                if rnd.random() < 0.9:
                    g = rnd.uniform(0.75, 1.15)
                    base = (int(58 * g), int(104 * g), int(34 * g))
                    if rnd.random() < 0.25:
                        base = (int(86 * g), int(128 * g), int(44 * g))   # young leaves, lighter
                    leaf(d, nx, ny, a + side * rnd.uniform(0.6, 1.2), rnd.uniform(30, 46), rnd.uniform(11, 16),
                         base + (255,), (int(base[0] * 0.8), int(base[1] * 0.85), int(base[2] * 0.7), 255))
            x, y = nx, ny
    im = im.filter(ImageFilter.SMOOTH)
    # tree cards run along u (the image's x): the twigs start at the left
    im.rotate(-90).save(OUT / "leaf_cluster.png")


def willow_spray(seed=5):
    rnd = random.Random(seed)
    w, h = 256, 512
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k in range(9):
        x = 20 + k * 26 + rnd.uniform(-6, 6)
        y = 0.0
        while y < h - 20:
            ny = y + 22
            nx = x + rnd.uniform(-3, 3)
            d.line([(x, y), (nx, ny)], fill=(120, 110, 60, 255), width=1)
            for side in (-1, 1):
                g = rnd.uniform(0.8, 1.15)
                col = (int(96 * g), int(130 * g), int(58 * g), 255)
                leaf(d, nx, ny, math.pi / 2 + side * rnd.uniform(0.25, 0.5), rnd.uniform(26, 36), 4.5, col,
                     (int(col[0] * 0.85), int(col[1] * 0.85), int(col[2] * 0.8), 255))
            x, y = nx, ny
    im.rotate(90, expand=True).save(OUT / "willow_spray.png")


def flowers(seed=6):
    rnd = random.Random(seed)
    n = 128
    kinds = [((246, 206, 40), 5, 5),     # buttercup: five glossy yellow petals
             ((248, 248, 240), 16, 9),   # ox-eye daisy: white rays, yellow eye
             ((220, 70, 120), 5, 7),     # red campion
             ((215, 160, 200), 0, 6),    # clover head
             ((70, 110, 220), 8, 7)]     # cornflower
    im = Image.new("RGBA", (n * len(kinds), n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i, (col, petals, r) in enumerate(kinds):
        ox = i * n
        # a stem and a couple of leaves down the card
        d.line([(ox + n / 2, n * 0.35), (ox + n / 2 + 4, n)], fill=(70, 110, 40, 255), width=3)
        leaf(d, ox + n / 2 + 2, n * 0.75, -0.6, 28, 6, (70, 112, 42, 255), (60, 96, 36, 255))
        for c in range(3):
            cx = ox + n / 2 + rnd.uniform(-22, 22)
            cy = n * 0.28 + rnd.uniform(-14, 14)
            s = r * 3.2
            if petals == 0:
                for k in range(26):
                    a = rnd.uniform(0, 2 * math.pi)
                    rr = rnd.uniform(0, s * 0.7)
                    d.ellipse([cx + math.cos(a) * rr - 4, cy + math.sin(a) * rr - 4, cx + math.cos(a) * rr + 4, cy + math.sin(a) * rr + 4],
                              fill=col + (255,))
            else:
                for k in range(petals):
                    a = 2 * math.pi * k / petals + rnd.uniform(-0.1, 0.1)
                    leaf(d, cx, cy, a, s, s * (0.22 if petals > 10 else 0.45), col + (255,), tuple(int(v * 0.9) for v in col) + (255,))
                eye = (238, 190, 30) if petals > 10 else tuple(int(v * 0.7) for v in col)
                d.ellipse([cx - s * 0.22, cy - s * 0.22, cx + s * 0.22, cy + s * 0.22], fill=eye + (255,))
    im.save(OUT / "flowers.png")


def bleed(path, rounds=24):
    """Spread the colour of the opaque pixels out into the transparent ones,
    so the mipmaps of a cut-out don't fade to black at a distance."""
    from PIL import ImageFilter
    im = Image.open(path).convert("RGBA")
    a = im.split()[3]
    cur = Image.composite(im.convert("RGB"), Image.new("RGB", im.size), a.point(lambda v: 255 if v > 8 else 0))
    m = a.point(lambda v: 255 if v > 8 else 0)
    W, H = im.size
    for _ in range(rounds):
        bl, mb = cur.filter(ImageFilter.BoxBlur(2)), m.filter(ImageFilter.BoxBlur(2))
        px, pm, po, pmo = bl.load(), mb.load(), cur.load(), m.load()
        grow = []
        for y in range(H):
            for x in range(W):
                if pmo[x, y] == 0 and pm[x, y] > 0:
                    k = 255.0 / pm[x, y]
                    r, g, b = px[x, y]
                    grow.append((x, y, (min(255, int(r * k)), min(255, int(g * k)), min(255, int(b * k)))))
        for x, y, c in grow:
            po[x, y] = c
            pmo[x, y] = 255
    Image.merge("RGBA", (*cur.split(), a)).save(path)


if __name__ == "__main__":
    leaf_cluster()
    willow_spray()
    flowers()
    for f in ("leaf_cluster.png", "willow_spray.png", "flowers.png"):
        bleed(OUT / f)
    print("ok")
