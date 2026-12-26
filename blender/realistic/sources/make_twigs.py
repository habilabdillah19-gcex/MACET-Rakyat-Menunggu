"""Draws the leaf cards: Twigs.png (four twigs with single leaves), Blades.png (four tufts of grass) and Fallen.png
(four dry leaves). Each picture is a sheet of two by two. Only Pillow and numpy."""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
T = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../../game/textures')) + '/'
rng = np.random.default_rng(5)


def leaf(length, width, color, dry=0.0):
    """One leaf that points up, with a midrib, side veins and a lighter half where it catches the light."""
    s = 4
    w, h = int((width * 1.6 + 6) * s), int((length + 6) * s)
    t = np.linspace(0, 1, 40)
    # egg shaped with a drawn-out tip
    half = width / 2 * np.sin(np.pi * t ** .8) ** .85 * (1 - .25 * t)
    bend = (width * .16 + dry * width * .2) * np.sin(np.pi * t) * rng.choice((-1, 1))
    ragged = 1 + dry * rng.normal(0, .06, 40)
    left = [(w / 2 + (b - a * r) * s, h - (3 + v * length) * s) for a, b, r, v in zip(half, bend, ragged, t)]
    right = [(w / 2 + (b + a * r) * s, h - (3 + v * length) * s) for a, b, r, v in zip(half, bend, ragged, t)]
    rib = [(w / 2 + b * s, h - (3 + v * length) * s) for b, v in zip(bend, t)]
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = np.array(color)
    d.polygon(left + rib[::-1], fill=(*(c * .84).astype(int), 255))
    d.polygon(rib + right[::-1], fill=(*np.minimum(255, c * 1.1).astype(int), 255))
    vein = (*np.minimum(255, c * 1.3 + 12).astype(int), 255)
    for k in range(5, 34, 5):
        for side in (left, right):
            d.line([rib[k], side[min(39, k + 6)]], fill=(*np.minimum(255, c * 1.12 + 4).astype(int), 255), width=s // 2)
    d.line(rib, fill=vein, width=s)
    return im.resize((w // s * 2, h // s * 2), Image.LANCZOS)


def paste(sheet, item, x, y, angle):
    """Puts the foot of a leaf at (x, y)."""
    r = item.rotate(-angle, expand=True, resample=Image.BICUBIC)
    a = math.radians(angle)
    cx, cy = x + math.sin(a) * item.height / 2, y - math.cos(a) * item.height / 2
    sheet.alpha_composite(r, (max(0, min(sheet.width - r.width, int(cx - r.width / 2))), max(0, min(sheet.height - r.height, int(cy - r.height / 2)))))


def solid(im, back):
    """Bleeds colour under the clear parts, so distant pictures do not get a dark edge."""
    under = Image.new('RGB', im.size, back)
    wide = im
    for _ in range(4):
        blurred = wide.filter(ImageFilter.GaussianBlur(5))
        blurred.alpha_composite(wide)
        wide = blurred
    under.paste(wide.convert('RGB'), mask=wide.split()[3].point(lambda v: min(255, v * 4)))
    under.paste(im.convert('RGB'), mask=im.split()[3])
    under.putalpha(im.split()[3])
    return under


def twig(n):
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for main in range(3):
        a = math.radians((main - 1) * 38 + rng.uniform(-8, 8))
        x, y, joints = n * .5, n * .97, []
        for k in range(16):
            a += rng.normal(0, .05)
            nx, ny = x + math.sin(a) * n * .05, y - math.cos(a) * n * .05
            d.line([(x, y), (nx, ny)], fill=(74, 60, 38, 255), width=max(2, int(6 - k * .3)))
            x, y = nx, ny
            joints.append((x, y, math.degrees(a), k))
        for x, y, a, k in joints:
            for side in (-1, 1):
                if rng.random() < .12 or not (30 < x < n - 30 and 30 < y):
                    continue
                shade = rng.uniform(.62, 1.12)
                green = np.array((92, 122, 44)) * shade + np.array((rng.uniform(0, 26), 0, 0))
                size = n * rng.uniform(.085, .13)
                paste(im, leaf(size / 2, size / 2 * .56, np.clip(green, 0, 200)), x, y, a + side * rng.uniform(35, 75))
    return im


def tuft(n):
    im = Image.new('RGBA', (n * 2, n * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for _ in range(46):
        x, lean, tall = n + rng.normal(0, n * .22), rng.normal(0, .42), n * 2 * rng.uniform(.3, .92)
        dry = rng.random() < .3
        c = np.array((150, 132, 74) if dry else (86, 116, 42)) * rng.uniform(.6, 1.1)
        t = np.linspace(0, 1, 12)
        px, py = x + lean * tall * t ** 2, 2 * n - tall * t
        thick = n * .022 * (1 - t) + .4
        d.polygon([*zip(px - thick, py), *zip((px + thick)[::-1], py[::-1])], fill=(*c.astype(int), 255))
    return im.resize((n, n), Image.LANCZOS)


def fallen(n):
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    c = np.array([(148, 100, 48), (120, 78, 42), (168, 132, 58), (132, 116, 58)][rng.integers(4)]) * rng.uniform(.85, 1.1)
    paste(im, leaf(n * .43, n * .43 * .62, np.clip(c, 0, 220), 1.0), n / 2, n * .95, 0)
    return im


def sheet(draw, n, name, back):
    im = Image.new('RGBA', (n * 2, n * 2), (0, 0, 0, 0))
    for k in range(4):
        im.paste(draw(n), (k % 2 * n, k // 2 * n))
    solid(im, back).save(T + name)


sheet(twig, 512, 'Twigs.png', (70, 92, 34))
sheet(tuft, 256, 'Blades.png', (84, 104, 42))
sheet(fallen, 128, 'Fallen.png', (128, 92, 46))
print('Twigs.png, Blades.png, Fallen.png')
