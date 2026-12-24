"""Generates the textures we can't photograph: Mira's notebook page and its
fibre normal map, an atlas of fallen leaves, and the cigarette filter paper.
Run with: python3 -I godot/tools/gen_textures.py   (writes godot/assets/gen/)"""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'gen')
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)
random.seed(7)


def fbm(h, w, octaves=5, base=8, seed=0):
    """Tileable value-noise fBm in [0,1]."""
    r = np.random.default_rng(seed)
    acc = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        n = base * (2 ** o)
        grid = r.random((n, n)).astype(np.float32)
        img = Image.fromarray((grid * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        # wrap so it tiles: resize a 3x3 tiled grid and crop centre
        big = Image.fromarray((np.tile(grid, (3, 3)) * 255).astype(np.uint8)).resize((w * 3, h * 3), Image.BICUBIC)
        img = np.asarray(big, np.float32)[h:2 * h, w:2 * w] / 255.0
        acc += img * amp
        tot += amp
        amp *= 0.5
    return acc / tot


def height_to_normal(hgt, strength):
    dx = np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)
    dy = np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0)
    nx, ny, nz = -dx * strength, dy * strength, np.ones_like(hgt)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / l, ny / l, nz / l], -1)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8))


# ---------------------------------------------------------------- notebook page
# 2048 px covers 0.21 m (A4 width): ~0.1 mm per pixel.
W = H = 2048
PX_PER_MM = W / 210.0
grain = fbm(H, W, 6, 16, 1)
fibre = np.asarray(Image.fromarray((rng.random((H // 2, W // 2)) * 255).astype(np.uint8))
                   .filter(ImageFilter.GaussianBlur(0.8)).resize((W, H)), np.float32) / 255.0
base = np.array([0.925, 0.915, 0.875], np.float32)
paper = np.ones((H, W, 3), np.float32) * base
paper *= (0.965 + 0.05 * grain[..., None] + 0.025 * (fibre[..., None] - 0.5))
# faint yellowing blotches
paper *= (1.0 - 0.04 * fbm(H, W, 3, 3, 2)[..., None] * np.array([0.0, 0.3, 1.0]))

img = Image.fromarray((np.clip(paper, 0, 1) * 255).astype(np.uint8))
d = ImageDraw.Draw(img, 'RGBA')
# ruled lines every 8 mm, red margin at 25 mm
y = 18 * PX_PER_MM
while y < H:
    for k in range(W // 8):
        x0 = k * 8
        a = int(120 + 40 * random.random())
        d.line([(x0, y + random.uniform(-0.4, 0.4)), (x0 + 8, y)], fill=(95, 140, 200, a), width=2)
    y += 8 * PX_PER_MM
mx = 25 * PX_PER_MM
d.line([(mx, 0), (mx, H)], fill=(205, 80, 80, 150), width=3)
d.line([(mx + 4, 0), (mx + 4, H)], fill=(205, 80, 80, 90), width=2)


def crayon(points, color, width, density=1.0):
    """Wax crayon: jittered stamps that skip the paper's valleys."""
    layer = Image.new('L', (W, H), 0)
    ld = ImageDraw.Draw(layer)
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        dist = math.hypot(x1 - x0, y1 - y0)
        steps = max(1, int(dist / 2))
        for i in range(steps):
            t = i / steps
            x = x0 + (x1 - x0) * t + random.gauss(0, width * 0.12)
            y = y0 + (y1 - y0) * t + random.gauss(0, width * 0.12)
            r = width * random.uniform(0.35, 0.55)
            ld.ellipse([x - r, y - r, x + r, y + r], fill=int(200 * density))
    m = np.asarray(layer, np.float32) / 255.0
    m = m * np.clip((grain - 0.38) * 4.0 + fibre * 0.6, 0, 1)  # wax sits on the peaks
    return m, np.array(color, np.float32) / 255.0


def fill_scribble(x0, y0, x1, y1, color, width, angle=0.6):
    """Back-and-forth colouring-in, slightly sloppy at the edges."""
    pts = []
    y = y0
    flip = False
    while y <= y1:
        a = (x0 + random.gauss(0, 6), y + random.gauss(0, 2))
        b = (x1 + random.gauss(0, 6), y + width * 0.35 + random.gauss(0, 2))
        pts += [b, a] if flip else [a, b]
        flip = not flip
        y += width * 0.7
    return crayon(pts, color, width, 0.85)


arr = np.asarray(img, np.float32) / 255.0
marks = []
cx, top = 1150, 560
# lighthouse tower: tapered, red and white bands
for i in range(6):
    yb = top + 140 + i * 110
    w = 70 + i * 14
    col = (200, 45, 40) if i % 2 == 0 else (235, 232, 225)
    if i % 2 == 0:
        marks.append(fill_scribble(cx - w, yb, cx + w, yb + 110, col, 18))
marks.append(crayon([(cx - 70, top + 140), (cx - 154, top + 800), (cx + 154, top + 800), (cx + 70, top + 140), (cx - 70, top + 140)], (40, 30, 30), 9))
# lamp room + roof
marks.append(fill_scribble(cx - 60, top + 50, cx + 60, top + 140, (250, 205, 40), 20))
marks.append(crayon([(cx - 85, top + 50), (cx, top - 40), (cx + 85, top + 50), (cx - 85, top + 50)], (40, 30, 30), 10))
# light beams
for s in (-1, 1):
    marks.append(crayon([(cx + s * 70, top + 80), (cx + s * 520, top - 60)], (250, 200, 30), 16))
    marks.append(crayon([(cx + s * 70, top + 110), (cx + s * 520, top + 260)], (250, 200, 30), 16))
# waves
for row in range(3):
    pts = []
    for k in range(40):
        x = 500 + k * 32
        pts.append((x, top + 860 + row * 70 + 22 * math.sin(k * 0.9 + row)))
    marks.append(crayon(pts, (40, 90, 190), 14))
# little boat with a stick figure
marks.append(crayon([(560, top + 820), (760, top + 820), (720, top + 870), (600, top + 870), (560, top + 820)], (110, 70, 40), 10))
# "PAPA" in pencil-ish crayon
letters = {
    'P': [(0, 120), (0, 0), (55, 10), (60, 50), (0, 60)],
    'A': [(0, 120), (30, 0), (60, 120), (45, 70), (15, 70)],
}
x = 520
for ch in 'PAPA':
    pts = [(x + px, 300 + py) for px, py in letters[ch]]
    marks.append(crayon(pts, (60, 60, 70), 9))
    x += 95
for m, c in marks:
    arr = arr * (1 - m[..., None] * 0.9) + c * (m[..., None] * 0.9)
# graphite smudges + a fold-dirty corner
sm = fbm(H, W, 4, 4, 9)
arr *= 1.0 - 0.06 * np.clip((sm - 0.6) * 4, 0, 1)[..., None]
Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, 'notebook_paper.png'))
hgt = grain * 0.7 + fibre * 0.3
height_to_normal(hgt, 3.0).save(os.path.join(OUT, 'paper_normal.png'))

# ---------------------------------------------------------------- leaves atlas
# 2x2 atlas, 512 px each. RGBA with alpha cut-out.
S = 512
atlas = Image.new('RGBA', (S * 2, S * 2), (0, 0, 0, 0))
palettes = [((120, 70, 25), (160, 100, 35)), ((150, 120, 40), (180, 150, 60)),
            ((90, 60, 30), (120, 85, 45)), ((95, 105, 40), (130, 125, 55))]
for idx, (c0, c1) in enumerate(palettes):
    leaf = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    ld = ImageDraw.Draw(leaf)
    pts = []
    lobes = idx % 2 == 0
    for k in range(120):
        t = k / 119 * math.pi * 2
        r = 0.5 * (1 - 0.15 * math.cos(t)) * (1 + (0.12 * abs(math.sin(t * 2.5)) if lobes else 0))
        r *= 1 + random.uniform(-0.025, 0.025)  # serration
        x = S / 2 + math.sin(t) * r * S * (0.42 if not lobes else 0.47)
        y = S / 2 - math.cos(t) * r * S * 0.9
        pts.append((x, y))
    ld.polygon(pts, fill=c0 + (255,))
    la = np.asarray(leaf, np.float32)
    n = fbm(S, S, 5, 4, 20 + idx)
    tone = np.array(c0, np.float32) * (1 - n[..., None]) + np.array(c1, np.float32) * n[..., None]
    # dark decay spots
    spots = np.clip((fbm(S, S, 4, 8, 40 + idx) - 0.62) * 6, 0, 1)
    tone *= (1 - 0.55 * spots[..., None])
    la[..., :3] = np.where(la[..., 3:] > 0, tone, 0)
    leaf = Image.fromarray(la.astype(np.uint8))
    ld = ImageDraw.Draw(leaf, 'RGBA')
    ld.line([(S / 2, S * 0.05), (S / 2, S * 0.98)], fill=tuple(int(v * 0.7) for v in c1) + (255,), width=5)
    for j in range(7):
        yy = S * (0.2 + j * 0.1)
        for s in (-1, 1):
            ld.line([(S / 2, yy), (S / 2 + s * S * 0.3, yy - S * 0.12)], fill=tuple(int(v * 0.8) for v in c1) + (200,), width=2)
    atlas.paste(leaf, ((idx % 2) * S, (idx // 2) * S))
atlas.save(os.path.join(OUT, 'leaves_atlas.png'))

# ---------------------------------------------------------------- cigarette butt
cw, ch = 256, 64
cig = np.ones((ch, cw, 3), np.float32)
x = np.arange(cw)[None, :] / cw
cork = np.array([0.78, 0.52, 0.28]) * (0.85 + 0.3 * rng.random((ch, cw, 1)))
paper_c = np.array([0.88, 0.86, 0.8]) * (0.92 + 0.08 * rng.random((ch, cw, 1)))
ash = np.array([0.22, 0.2, 0.19]) * (0.7 + 0.6 * rng.random((ch, cw, 1)))
cig = np.where((x < 0.6)[..., None], cork, np.where((x < 0.93)[..., None], paper_c, ash))
Image.fromarray((np.clip(cig, 0, 1) * 255).astype(np.uint8)).transpose(Image.Transpose.ROTATE_90).save(os.path.join(OUT, 'cigarette.png'))
print('textures written to', os.path.abspath(OUT))
