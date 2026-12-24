"""Textures that tell Chapter 1's story: a soggy newspaper, the lane's street
plate, the harbour notice on Papa's shed, the Kestrel's lifebuoy, lit and
dark windows, Mira's chalk drawing, fishing net, a soda can and crayon
wrappers.   python3 -I godot/tools/gen_story_textures.py"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'gen')
os.makedirs(OUT, exist_ok=True)
random.seed(11)
rng = np.random.default_rng(11)
FONTS = '/usr/share/fonts/truetype/'


def font(name, size):
    for p in (FONTS + name,):
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default(size)


SERIF_B = 'liberation/LiberationSerif-Bold.ttf'
SERIF = 'liberation/LiberationSerif-Regular.ttf'
SANS_B = 'liberation/LiberationSans-Bold.ttf'
SANS = 'liberation/LiberationSans-Regular.ttf'
MONO = 'dejavu/DejaVuSansMono.ttf'


def noise(h, w, scale, seed):
    r = np.random.default_rng(seed)
    g = r.random((max(2, h // scale), max(2, w // scale)))
    return np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255


def save(img, name):
    img.save(os.path.join(OUT, name))
    print(name)


# ---------------------------------------------------------------- newspaper
W, H = 1024, 1400
img = Image.new('RGB', (W, H), (218, 214, 202))
d = ImageDraw.Draw(img)
d.text((W // 2, 60), 'THE HARBOUR GAZETTE', font=font(SERIF_B, 70), fill=(25, 25, 25), anchor='mm')
d.line([(40, 110), (W - 40, 110)], fill=(30, 30, 30), width=3)
d.text((40, 118), 'PORT ELLIS  ·  TUESDAY  ·  LATE EDITION', font=font(SANS, 22), fill=(40, 40, 40))
d.line([(40, 148), (W - 40, 148)], fill=(30, 30, 30), width=1)
d.text((W // 2, 225), 'STORM BATTERS COAST', font=font(SERIF_B, 80), fill=(15, 15, 15), anchor='mm')
d.text((W // 2, 305), 'Fishing boats overdue as harbour closes', font=font(SERIF, 44), fill=(30, 30, 30), anchor='mm')
# photo: grey heaving sea and a small boat silhouette
ph = noise(380, 600, 20, 3) * 0.5 + noise(380, 600, 5, 4) * 0.5
ph = (np.clip(ph * 0.6 + np.linspace(0.6, 0.1, 380)[:, None] * 0.6, 0, 1) * 170 + 30).astype(np.uint8)
photo = Image.fromarray(ph).convert('RGB')
pd = ImageDraw.Draw(photo)
pd.polygon([(260, 210), (360, 210), (345, 232), (275, 232)], fill=(20, 20, 20))
pd.line([(305, 210), (305, 150)], fill=(20, 20, 20), width=4)
img.paste(photo, (40, 360))
d.text((40, 750), 'The Kestrel and two other boats had not returned by nightfall.', font=font(SERIF, 24), fill=(50, 50, 50))
body = font(SERIF, 21)
cols = [(660, 360), (40, 800), (360, 800), (680, 800)]
words = ('coastguard lighthouse keeper harbour master wind swell vessels crew radio '
         'contact night tide quay families waiting storm warning shelter').split()
for (x0, y0) in cols:
    y = y0
    w = 300 if x0 != 660 else 320
    stop = 740 if x0 == 660 else H - 60
    while y < stop:
        line = ' '.join(random.choice(words) for _ in range(6))
        d.text((x0, y), line[:27], font=body, fill=(60, 60, 60))
        y += 30
# rain soaking: blotches and darker wet edge
arr = np.asarray(img, np.float32) / 255
blot = np.clip((noise(H, W, 90, 7) - 0.55) * 2, 0, 1)
arr *= (1 - 0.25 * blot[..., None])
arr = arr * (1 - 0.1 * noise(H, W, 3, 8)[..., None])
save(Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6)), 'newspaper.png')

# ---------------------------------------------------------------- street plate
img = Image.new('RGB', (1024, 256), (238, 236, 228))
d = ImageDraw.Draw(img)
d.rounded_rectangle([8, 8, 1015, 247], 24, outline=(20, 20, 20), width=10)
d.text((512, 105), 'HARBOUR STEPS', font=font(SANS_B, 100), fill=(18, 18, 18), anchor='mm')
d.text((512, 205), 'to the quay', font=font(SANS, 44), fill=(40, 40, 40), anchor='mm')
arr = np.asarray(img, np.float32) / 255
rust = np.clip((noise(256, 1024, 40, 12) - 0.8) * 4, 0, 1) * noise(256, 1024, 3, 18)
arr = arr * (1 - rust[..., None] * 0.5) + rust[..., None] * np.array([0.45, 0.25, 0.12]) * 0.5
save(Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8)), 'street_plate.png')

# ---------------------------------------------------------------- harbour notice
img = Image.new('RGB', (600, 800), (232, 228, 214))
d = ImageDraw.Draw(img)
d.text((300, 90), 'HARBOUR', font=font(SANS_B, 80), fill=(150, 20, 20), anchor='mm')
d.text((300, 175), 'CLOSED', font=font(SANS_B, 96), fill=(150, 20, 20), anchor='mm')
y = 270
for line in ['Storm warning in force.', '', 'All vessels to remain', 'in port until further', 'notice.', '',
             'Vessels at sea: keep', 'radio watch on ch. 16.', '', '— Harbour Master']:
    d.text((50, y), line, font=font(MONO, 34), fill=(30, 30, 30))
    y += 46
arr = np.asarray(img, np.float32) / 255
arr *= 1 - 0.18 * np.clip((noise(800, 600, 120, 13) - 0.55) * 2.5, 0, 1)[..., None]
save(Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8)), 'notice.png')

# ---------------------------------------------------------------- lifebuoy
img = Image.new('RGB', (1024, 128), (240, 238, 230))
d = ImageDraw.Draw(img)
for i in range(4):
    d.rectangle([i * 256, 0, i * 256 + 127, 127], fill=(200, 40, 30))
for i in range(4):
    d.text((i * 256 + 192, 64), 'KESTREL' if i % 2 == 0 else 'PORT ELLIS', font=font(SANS_B, 30 if i % 2 == 0 else 22), fill=(20, 20, 20), anchor='mm')
arr = np.asarray(img, np.float32) / 255
arr *= 1 - 0.12 * noise(128, 1024, 2, 14)[..., None]
save(Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8)), 'lifebuoy.png')

# ---------------------------------------------------------------- windows (2x2 atlas, used as emission)
S = 512
atlas = Image.new('RGB', (S * 2, S * 2))
y = np.linspace(0, 1, S)[:, None]
x = np.linspace(0, 1, S)[None, :]
# 0 warm lit room with curtains
room = np.stack([0.95 - 0.3 * y, 0.62 - 0.25 * y, 0.32 - 0.15 * y], -1) * (0.7 + 0.3 * np.exp(-((x - 0.6) ** 2 + (y - 0.3) ** 2) * 6))[..., None]
cur = (x < 0.22) | (x > 0.8)
folds = 0.75 + 0.25 * np.sin(x * 90)
curt = np.stack([0.55 * folds, 0.22 * folds, 0.15 * folds], -1) * np.ones_like(y)[..., None]
v0 = np.where(cur[..., None], curt, room)
v0[(y[:, 0] > 0.78)] *= 0.55  # sill furniture shadow
# 1 dim blue TV glow
v1 = np.stack([0.12 + 0 * x * y, 0.16 + 0 * x * y, 0.28 + 0.2 * np.exp(-((x - 0.3) ** 2) * 20) + 0 * y], -1)
v1 *= (0.6 + 0.4 * np.exp(-((y - 0.6) ** 2) * 8))[..., None]
# 2 dark room
v2 = np.stack([0.05 + 0 * x * y, 0.05 + 0 * x * y, 0.06 + 0 * x * y], -1) * (0.7 + 0.3 * noise(S, S, 64, 15))[..., None]
# 3 kitchen with blinds
slats = (np.sin(y * 140) > -0.2).astype(np.float32)
v3 = np.stack([0.9 + 0 * x, 0.82 + 0 * x, 0.62 + 0 * x], -1) * (0.35 + 0.65 * slats)[..., None] * np.ones_like(x)[..., None]
for i, v in enumerate([v0, v1, v2, v3]):
    atlas.paste(Image.fromarray((np.clip(v, 0, 1) * 255).astype(np.uint8)), ((i % 2) * S, (i // 2) * S))
save(atlas, 'windows.png')

# ---------------------------------------------------------------- chalk drawing (decal)
S = 1024
img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)


def chalk_line(pts, col, w):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        steps = int(math.hypot(x1 - x0, y1 - y0) / 2) + 1
        for i in range(steps):
            t = i / steps
            x = x0 + (x1 - x0) * t + random.gauss(0, w * 0.2)
            y = y0 + (y1 - y0) * t + random.gauss(0, w * 0.2)
            r = w * random.uniform(0.3, 0.6)
            d.ellipse([x - r, y - r, x + r, y + r], fill=col + (random.randint(120, 230),))


chalk_line([(200, 520), (820, 520), (720, 640), (300, 640), (200, 520)], (240, 240, 235), 14)
chalk_line([(500, 520), (500, 240), (720, 500), (500, 500)], (240, 240, 235), 12)
for row in range(3):
    chalk_line([(120 + k * 40, 700 + row * 70 + 20 * math.sin(k + row)) for k in range(20)], (120, 170, 230), 12)
chalk_line([(840 + 70 * math.cos(a / 10 * math.tau), 200 + 70 * math.sin(a / 10 * math.tau)) for a in range(11)], (250, 220, 90), 12)
lf = font(SANS_B, 90)
d.text((150, 120), 'PAPA', font=lf, fill=(240, 150, 170, 200))
arr = np.asarray(img, np.float32)
wash = np.clip(noise(S, S, 25, 16) * 1.4 - 0.25, 0, 1) * np.clip(noise(S, S, 4, 17) * 1.6, 0, 1)
arr[..., 3] *= wash
save(Image.fromarray(arr.astype(np.uint8)), 'chalk.png')

# ---------------------------------------------------------------- fishing net
S = 512
img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
for k in range(-S, 2 * S, 32):
    d.line([(k, 0), (k + S, S)], fill=(70, 80, 70, 255), width=3)
    d.line([(k, S), (k + S, 0)], fill=(70, 80, 70, 255), width=3)
save(img, 'net.png')

# ---------------------------------------------------------------- soda can
img = Image.new('RGB', (512, 256), (180, 20, 25))
d = ImageDraw.Draw(img)
d.rectangle([0, 0, 512, 22], fill=(190, 190, 195))
d.rectangle([0, 234, 512, 256], fill=(190, 190, 195))
for k in range(0, 512, 4):
    d.line([(k, 120 + 18 * math.sin(k / 40)), (k, 140 + 18 * math.sin(k / 40))], fill=(240, 240, 240), width=4)
d.text((256, 80), 'FIZZ', font=font(SANS_B, 70), fill=(250, 250, 250), anchor='mm')
d.text((256, 190), 'cola', font=font(SANS_B, 40), fill=(250, 250, 250), anchor='mm')
save(img, 'can_label.png')

# ---------------------------------------------------------------- crayon wrapper (grey print over wax tint)
img = Image.new('RGBA', (256, 256), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rectangle([0, 20, 256, 190], fill=(255, 255, 255, 255))
for y0 in (40, 160):
    d.rectangle([0, y0, 256, y0 + 8], fill=(30, 30, 30, 255))
d.text((128, 100), 'WAX', font=font(SANS_B, 40), fill=(30, 30, 30, 255), anchor='mm')
save(img, 'crayon_wrap.png')


# ---- Nell's letter: the old keeper's last letter, in faded pencil on old,
# foxed writing paper, folded small and kept fifty years in a tin
def nell_letter():
    W = 1024
    base = np.ones((W, W, 3), np.float32) * np.array([0.9, 0.84, 0.7], np.float32)
    n1 = noise(W, W, 64, 71)[..., None]
    n2 = noise(W, W, 8, 72)[..., None]
    base *= 0.93 + 0.1 * n1 + 0.04 * (n2 - 0.5)
    # foxing: small rust-brown spots, and a tide mark from the tin
    fox = np.zeros((W, W), np.float32)
    yy, xx = np.mgrid[0:W, 0:W]
    for _ in range(40):
        cx, cy, r = rng.integers(0, W), rng.integers(0, W), rng.uniform(3, 14)
        fox += np.exp(-((xx - cx) ** 2 + (yy - cy) ** 2) / (2 * r * r)) * rng.uniform(0.2, 0.6)
    ring = np.abs(np.sqrt((xx - W * 0.72) ** 2 + (yy - W * 0.3) ** 2) - W * 0.22)
    fox += np.exp(-ring ** 2 / 60.0) * 0.35
    base *= 1.0 - np.clip(fox, 0, 1)[..., None] * np.array([0.18, 0.3, 0.45], np.float32)
    # fold creases: the letter was folded in four
    for p in (W // 2,):
        base[:, p - 2:p + 2] *= 0.86
        base[p - 2:p + 2, :] *= 0.86
    img = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))
    # the letter, in soft grey pencil
    d = ImageDraw.Draw(img)
    f = font('liberation/LiberationSerif-Italic.ttf', 46)
    lines = ["Saltmere, the 9th", "", "My Nell —", "the light has failed and the", "wall won't hold. I'm going",
             "to ring the bell. If this finds", "you, you'll know why I didn't", "come home.", "",
             "Keep the light.", "", "            Love, Dad"]
    y = 90
    for i, ln in enumerate(lines):
        x = 90 + random.randint(-6, 6)
        d.text((x, y), ln, font=f, fill=(78, 74, 70))
        y += 70 + random.randint(-3, 3)
    img = img.filter(ImageFilter.GaussianBlur(0.9))
    save(img, 'nell_letter.png')


nell_letter()
