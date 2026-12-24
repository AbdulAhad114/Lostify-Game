"""Generates the textures for the boat names and the trees the newer
chapters use, all drawn in code:

    python3 godot/tools/gen_world_textures.py

  letters/letter_A..Z.png  worn sign-written capitals, laid one by one
                     along a fishing boat's sheer so its name follows the hull
  name_kestrel.png   the Kestrel's name, sign-written in white enamel on the
                     bow: worn letters with chips and brush marks, transparent
                     round them, projected onto the hull as a decal
  fir_branch.png     a spray of fir: stem, side shoots and needles, on
                     transparent, for the branch cards of the conifers
  fir_branch_snow.png  the same spray with snow lying along the top
  palm_frond.png     a date-palm frond: the midrib and its leaflets
  bark_ring.png      the ringed, fibrous trunk of a date palm (tiles around)
"""
import math, os, random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'gen')
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'


def name_plate(text, path, w=1024, h=160, seed=3):
    rnd = random.Random(seed)
    S = 2
    img = Image.new('L', (w * S, h * S), 0)
    d = ImageDraw.Draw(img)
    size = int(h * S * 0.78)
    font = ImageFont.truetype(FONT, size)
    # spread the letters to fill the plate, as a sign-writer would
    widths = [d.textlength(c, font=font) for c in text]
    gap = size * 0.06
    x = (w * S - sum(widths) - gap * (len(text) - 1)) * 0.5
    for c, cw in zip(text, widths):
        d.text((x, h * S * 0.5 + rnd.uniform(-2, 2) * S), c, fill=255, font=font, anchor='lm')
        x += cw + gap
    img = img.resize((w, h), Image.LANCZOS)
    # wear: chips knocked out, the brush drag along the strokes, a faded edge
    px = img.load()
    for _ in range(int(w * h * 0.0015)):
        cx, cy, r = rnd.randrange(w), rnd.randrange(h), rnd.uniform(0.5, 2.2)
        for yy in range(int(cy - r), int(cy + r) + 1):
            for xx in range(int(cx - r), int(cx + r) + 1):
                if 0 <= xx < w and 0 <= yy < h and (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r:
                    px[xx, yy] = int(px[xx, yy] * rnd.uniform(0.0, 0.35))
    # the brush: faint drag marks along the strokes, uneven from letter to letter
    drag = Image.effect_noise((w, h), 60).resize((w // 24, h), Image.BILINEAR).resize((w, h), Image.BILINEAR)
    dp = drag.load()
    for y in range(h):
        for x in range(w):
            if px[x, y]:
                px[x, y] = int(px[x, y] * min(1.0, 0.78 + dp[x, y] / 255.0 * 0.35))
    alpha = img.filter(ImageFilter.GaussianBlur(0.5))
    rgba = Image.new('RGBA', (w, h), (240, 236, 226, 0))
    rgba.putalpha(alpha)
    rgba.save(path)


def fir_branch(path, snow=False, seed=7, size=512):
    rnd = random.Random(seed)
    S = 2
    W = size * S
    img = Image.new('RGBA', (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def needle_col():
        g = rnd.uniform(0.75, 1.15)
        return (int(34 * g), int(58 * g), int(30 * g), 255)

    def shoot(x0, y0, ang, length, width, depth):
        # a shoot: a stem with needles both sides, side shoots off it
        steps = int(length / (3 * S))
        x, y = x0, y0
        pts = []
        for i in range(steps):
            t = i / max(steps - 1, 1)
            a = ang + math.sin(t * 2.0 + seed) * 0.06
            x += math.cos(a) * 3 * S
            y += math.sin(a) * 3 * S
            pts.append((x, y, a, t))
        d.line([(x0, y0)] + [(p[0], p[1]) for p in pts], fill=(70, 48, 30, 255), width=max(int(width * (1.0)), 1))
        for (x, y, a, t) in pts:
            nl = (14 + 10 * (1 - abs(t - 0.4))) * S * (0.6 if depth else 1.0)
            for side in (-1, 1):
                if rnd.random() < 0.9:
                    na = a + side * rnd.uniform(0.7, 1.15) + rnd.uniform(-0.1, 0.1) - 0.25
                    d.line([(x, y), (x + math.cos(na) * nl, y + math.sin(na) * nl)], fill=needle_col(), width=max(S + 1, 2))
            if depth == 0 and rnd.random() < 0.14 and 0.08 < t < 0.85:
                side = rnd.choice((-1, 1))
                shoot(x, y, a + side * rnd.uniform(0.5, 0.8), length * (1 - t) * rnd.uniform(0.45, 0.6), width * 0.6, 1)
    # the main stem runs from the left edge (where it meets the trunk) to the tip
    shoot(0, W * 0.5, 0.0, W * 0.96, 5 * S, 0)
    img = img.resize((size, size), Image.LANCZOS)
    if snow:
        # snow lies on the upper face: a soft white crust on the needles
        a = img.split()[3]
        crust = a.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(2))
        sn = Image.new('RGBA', img.size, (236, 240, 246, 0))
        mask = Image.new('L', img.size, 0)
        mp = mask.load()
        cp = crust.load()
        blobs = Image.effect_noise((size // 16, size // 16), 90).resize((size, size), Image.BICUBIC).load()
        for y in range(size):
            for x in range(size):
                v = cp[x, y]
                if v > 40 and blobs[x, y] > 118:
                    mp[x, y] = min(255, int(v * 0.9 * min(1.0, (blobs[x, y] - 118) / 30.0)))
        sn.putalpha(mask)
        base = img.copy()
        img = Image.alpha_composite(base, sn)
        # keep the cut-out from the needles, slightly fattened by the snow
        img.putalpha(Image.eval(Image.merge('L', [a]).filter(ImageFilter.MaxFilter(3)), lambda v: v))
    img.save(path)


def palm_frond(path, seed=11, w=1024, h=256):
    rnd = random.Random(seed)
    S = 2
    img = Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cy = h * S * 0.5
    # the midrib: thick at the base (left), tapering to the tip
    for i in range(0, w * S, 2):
        t = i / (w * S)
        th = (9 - 7 * t) * S
        d.line([(i, cy - th * 0.5), (i, cy + th * 0.5)], fill=(150, 140, 80, 255))
    x = w * S * 0.12
    while x < w * S * 0.98:
        t = x / (w * S)
        ll = (h * S * 0.46) * (1.0 - (t - 0.35) ** 2 * 1.4) * rnd.uniform(0.85, 1.05)
        for side in (-1, 1):
            a = side * rnd.uniform(0.5, 0.75)
            ex = x + math.cos(a) * ll * 0.9
            ey = cy + math.sin(a) * ll
            g = rnd.uniform(0.8, 1.1)
            col = (int(70 * g), int(98 * g), int(42 * g), 255)
            # a narrow, folded leaflet: a long thin quad with a pointed tip
            nx, ny = -(ey - cy), (ex - x)
            n = math.hypot(nx, ny)
            nx, ny = nx / n * 4 * S, ny / n * 4 * S
            d.polygon([(x - nx, cy - ny), (x + nx, cy + ny), (ex, ey)], fill=col)
            d.line([(x, cy), (ex, ey)], fill=(int(96 * g), int(120 * g), int(60 * g), 255), width=S)
        x += rnd.uniform(9, 13) * S
    img.resize((w, h), Image.LANCZOS).save(path)


def bark_ring(path, seed=5, w=256, h=512):
    rnd = random.Random(seed)
    img = Image.new('RGB', (w, h), (110, 92, 70))
    d = ImageDraw.Draw(img)
    y = 0
    while y < h:
        ring = rnd.randint(18, 26)
        # each old leaf base: a rough diamond boss, dark in its seams
        for x in range(-ring, w + ring, ring):
            off = (ring // 2) if (y // ring) % 2 else 0
            g = rnd.uniform(0.75, 1.1)
            d.polygon([(x + off, y), (x + off + ring // 2, y + ring // 2), (x + off, y + ring), (x + off - ring // 2, y + ring // 2)],
                      fill=(int(122 * g), int(104 * g), int(80 * g)))
        d.line([(0, y), (w, y)], fill=(52, 42, 32), width=2)
        y += ring
    img = img.filter(ImageFilter.GaussianBlur(0.8))
    px = img.load()
    for _ in range(w * h // 3):
        x, yy = rnd.randrange(w), rnd.randrange(h)
        r, g, b = px[x, yy]
        k = rnd.uniform(0.85, 1.12)
        px[x, yy] = (min(255, int(r * k)), min(255, int(g * k)), min(255, int(b * k)))
    img.save(path)


def letters(outdir, seed=21):
    """Sign-writer's capitals, one image per letter (letter_A.png ...), the
    same worn white enamel as the name plates. The game lays them one by
    one along a hull's sheer line so a name follows the boat's curve. Every
    image is 200 px high for the same cap height; widths fit the letter."""
    os.makedirs(outdir, exist_ok=True)
    rnd = random.Random(seed)
    S = 2
    H = 200
    font = ImageFont.truetype(FONT, int(H * S * 0.78))
    for c in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ':
        d0 = ImageDraw.Draw(Image.new('L', (1, 1)))
        cw = int(d0.textlength(c, font=font))
        w = cw // S + 16
        img = Image.new('L', (w * S, H * S), 0)
        d = ImageDraw.Draw(img)
        d.text((w * S * 0.5, H * S * 0.5), c, fill=255, font=font, anchor='mm')
        img = img.resize((w, H), Image.LANCZOS)
        px = img.load()
        for _ in range(int(w * H * 0.0015)):
            cx, cy, r = rnd.randrange(w), rnd.randrange(H), rnd.uniform(0.5, 2.2)
            for yy in range(int(cy - r), int(cy + r) + 1):
                for xx in range(int(cx - r), int(cx + r) + 1):
                    if 0 <= xx < w and 0 <= yy < H and (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r:
                        px[xx, yy] = int(px[xx, yy] * rnd.uniform(0.0, 0.35))
        drag = Image.effect_noise((w, H), 60).resize((max(w // 24, 1), H), Image.BILINEAR).resize((w, H), Image.BILINEAR)
        dp = drag.load()
        for y in range(H):
            for x in range(w):
                if px[x, y]:
                    px[x, y] = int(px[x, y] * min(1.0, 0.78 + dp[x, y] / 255.0 * 0.35))
        alpha = img.filter(ImageFilter.GaussianBlur(0.5))
        rgba = Image.new('RGBA', (w, H), (240, 236, 226, 0))
        rgba.putalpha(alpha)
        rgba.save(os.path.join(outdir, 'letter_%s.png' % c))


def main():
    import sys
    os.makedirs(OUT, exist_ok=True)
    name_plate('KESTREL', os.path.join(OUT, 'name_kestrel.png'))
    letters(os.path.join(OUT, 'letters'))
    if 'names' in sys.argv[1:]:
        print('ok')
        return
    fir_branch(os.path.join(OUT, 'fir_branch.png'))
    fir_branch(os.path.join(OUT, 'fir_branch_snow.png'), snow=True)
    palm_frond(os.path.join(OUT, 'palm_frond.png'))
    bark_ring(os.path.join(OUT, 'palm_bark.png'))
    print('ok')


if __name__ == '__main__':
    main()
