"""Street dressing for an English harbour town: shop fascia boards for the
railway arches and the high street, projecting blade signs, road markings,
pebble speckle, and the waterline algae band.
    python3 -I godot/tools/gen_street_textures.py"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'gen')
os.makedirs(OUT, exist_ok=True)
random.seed(5)
FONTS = '/usr/share/fonts/truetype/'
SERIF_B = 'liberation/LiberationSerif-Bold.ttf'
SANS_B = 'liberation/LiberationSans-Bold.ttf'
SANS = 'liberation/LiberationSans-Regular.ttf'


def font(name, size):
    p = FONTS + name
    return ImageFont.truetype(p, size) if os.path.exists(p) else ImageFont.load_default(size)


def weather(img, amount=0.18, seed=1):
    """Grime, rain streaks and fading, so nothing looks freshly printed."""
    a = np.asarray(img.convert('RGB'), np.float32) / 255
    h, w, _ = a.shape
    r = np.random.default_rng(seed)
    n = r.random((max(2, h // 64), max(2, w // 64)))
    n = Image.fromarray((n * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(12))
    n = np.asarray(n, np.float32) / 255
    streak = r.random((1, w)).repeat(h, 0) * np.linspace(0.3, 1.0, h)[:, None]
    a = a * (1 - amount * n[..., None]) * (1 - amount * 0.6 * streak[..., None] ** 3)
    a = a * 0.92 + 0.04
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


# ------------------------------------------------------- fascia boards (8 x 1024x128)
SIGNS = [
    ('THE ARCHES CAFÉ', (24, 58, 42), (222, 190, 110), SERIF_B),
    ('CYCLE REPAIRS', (22, 34, 64), (240, 240, 235), SANS_B),
    ('FISH & CHIPS', (150, 26, 24), (250, 238, 210), SERIF_B),
    ('HARDWARE · KEYS CUT', (70, 48, 32), (236, 214, 160), SANS_B),
    ('LAUNDERETTE', (20, 96, 104), (245, 245, 245), SANS_B),
    ('NEWSAGENT', (30, 60, 120), (250, 214, 60), SANS_B),
    ('PHARMACY', (20, 110, 60), (250, 250, 250), SANS_B),
    ('DENTAL SURGERY', (236, 236, 230), (30, 70, 140), SANS_B),
]
atlas = Image.new('RGB', (1024, 1024))
for i, (text, bg, fg, f) in enumerate(SIGNS):
    s = Image.new('RGB', (1024, 128), bg)
    d = ImageDraw.Draw(s)
    d.rectangle([4, 4, 1019, 123], outline=tuple(min(255, c + 40) for c in bg), width=4)
    size = 78
    while d.textlength(text, font=font(f, size)) > 900:
        size -= 4
    d.text((512, 66), text, font=font(f, size), fill=fg, anchor='mm')
    atlas.paste(weather(s, 0.1, i), (0, i * 128))
atlas.save(os.path.join(OUT, 'shop_signs.png'))
print('shop_signs.png')

# ------------------------------------------------------- blade signs (4 x 128x512)
blade = Image.new('RGB', (512, 512))
BL = [('CAFÉ', (24, 58, 42), (222, 190, 110)), ('DENTIST', (240, 240, 236), (30, 70, 140)),
      ('B&B', (110, 24, 30), (245, 235, 220)), ('TO LET', (250, 250, 250), (200, 30, 30))]
for i, (text, bg, fg) in enumerate(BL):
    s = Image.new('RGB', (128, 512), bg)
    d = ImageDraw.Draw(s)
    d.rectangle([3, 3, 124, 508], outline=fg, width=3)
    n = len(text)
    step = min(92, 470 // n)
    for k, ch in enumerate(text):
        d.text((64, 30 + step * k + step // 2), ch, font=font(SANS_B, int(step * 0.85)), fill=fg, anchor='mm')
    blade.paste(weather(s, 0.12, 10 + i), (i * 128, 0))
blade.save(os.path.join(OUT, 'blade_signs.png'))
print('blade_signs.png')

# ------------------------------------------------------- road marking "SLOW" (alpha)
# One word across the lane, letters stretched along the road the way UK
# markings are, so they read right to a driver coming up the lane.
img = Image.new('RGBA', (512, 256), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
f = font(SANS_B, 140)
d.text((256, 128), 'SLOW', font=f, fill=(235, 235, 228, 255), anchor='mm')
img = img.resize((512, 512), Image.BICUBIC)
a = np.asarray(img, np.float32)
wear = np.random.default_rng(3).random(a.shape[:2])
a[..., 3] *= np.where(wear > 0.12, 1.0, 0.25)
Image.fromarray(a.astype(np.uint8)).save(os.path.join(OUT, 'road_slow.png'))
print('road_slow.png')

# ------------------------------------------------------- pebble speckle (tileable)
rng = np.random.default_rng(21)
S = 256
base = np.ones((S, S, 3), np.float32) * 0.82
spk = rng.random((S, S))
base[spk > 0.93] *= 0.55          # dark grains
base[spk < 0.05] *= 1.18          # light grains
lo = rng.random((S // 32, S // 32))
lo = np.asarray(Image.fromarray((lo * 255).astype(np.uint8)).resize((S, S), Image.BICUBIC).filter(ImageFilter.GaussianBlur(6)), np.float32) / 255
base *= (0.85 + 0.3 * lo)[..., None]
Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6)).save(os.path.join(OUT, 'pebble.png'))
print('pebble.png')

# ------------------------------------------------------- algae band (alpha; v = 1 is the waterline)
W, H = 1024, 256
rng = np.random.default_rng(8)
y = np.linspace(0, 1, H)[:, None]                   # 0 top, 1 bottom (waterline)
# ragged upper edge: slime reaches higher in places, with drip fingers
edge = rng.random(W // 16)
edge = np.interp(np.arange(W), np.linspace(0, W, edge.size), edge)
edge = np.convolve(np.concatenate([edge[-24:], edge, edge[:24]]), np.ones(24) / 24, 'same')[24:-24]
fingers = (rng.random(W) < 0.02).astype(np.float32)
fingers = np.convolve(np.concatenate([fingers[-20:], fingers, fingers[:20]]), np.hanning(41), 'same')[20:-20]
reach = 0.3 + 0.4 * edge - 0.18 * np.clip(fingers, 0, 1)   # where the slime starts (from top)
cov = np.clip((y - reach[None, :]) / 0.2, 0, 1) ** 0.8
fine = rng.random((H // 3, W // 3))
fine = np.asarray(Image.fromarray((fine * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(2)), np.float32) / 255
alpha = np.clip(cov * (0.75 + 0.5 * fine), 0, 0.95)
dark = np.array([0.10, 0.16, 0.05])
bright = np.array([0.28, 0.42, 0.10])
brown = np.array([0.22, 0.2, 0.1])
mix = np.clip(fine * 1.6 - 0.45, 0, 1)[..., None] * (0.4 + 0.6 * cov[..., None])
col = dark * (1 - mix) + bright * mix
silt = np.clip((y - 0.78) / 0.15, 0, 1)[..., None] * 0.6
col = col * (1 - silt) + brown * silt   # silt at the line
rgba = np.dstack([np.clip(col, 0, 1), alpha[..., None] if alpha.ndim == 3 else alpha])
Image.fromarray((rgba * 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'algae.png'))
print('algae.png')
