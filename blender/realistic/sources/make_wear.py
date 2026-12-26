"""Draws Wear.png, the large repeating map that ages the street: R stains, G repaired patches with their
sealed edges, B cracks and drips. Also Tactile.jpg, the yellow
guiding tiles, and Smoke.png, one puff. Only Pillow and numpy."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
T = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../../game/textures')) + '/'
N = 1024
rng = np.random.default_rng(11)


def noise(beta, low=1, high=N):
    """Seamless cloud noise, 0..1, with power falling as frequency ** -beta."""
    f = np.hypot(np.fft.fftfreq(N)[:, None], np.fft.fftfreq(N)[None]) * N
    keep = (f >= low) & (f <= high)
    a = np.zeros_like(f)
    a[keep] = f[keep] ** -beta
    x = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(N, N))) * a))
    lo, hi = np.percentile(x, (1, 99))
    return np.clip((x - lo) / (hi - lo), 0, 1)


def wrapped(draw_one, blur=0):
    """Draws on a sheet that repeats without a seam."""
    im = Image.new('L', (N * 3, N * 3), 0)
    d = ImageDraw.Draw(im)
    for ox in (0, N, 2 * N):
        for oy in (0, N, 2 * N):
            draw_one(d, ox, oy)
    if blur:
        im = im.filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(im.crop((N, N, 2 * N, 2 * N)), 'f4') / 255


stains = .65 * noise(1.5, 2) + .35 * noise(.9, 12)
stains = np.clip((stains - .2) / .6, 0, 1)

boxes = [(rng.integers(0, N), rng.integers(0, N), *(rng.integers(40, 190), rng.integers(28, 80))[::rng.choice((1, -1))]) for _ in range(9)]
fill = wrapped(lambda d, ox, oy: [d.rectangle((ox + x, oy + y, ox + x + w, oy + y + h), fill=int(120 + 30 * (i % 3))) for i, (x, y, w, h) in enumerate(boxes)], .7)
seal = wrapped(lambda d, ox, oy: [d.rectangle((ox + x, oy + y, ox + x + w, oy + y + h), outline=255, width=2) for x, y, w, h in boxes], .9)
patches = np.maximum(fill * (.8 + .4 * noise(1, 6)), seal * (.45 + .8 * noise(1, 8)))

walks = []
for _ in range(16):
    p, ahead, turn = rng.uniform(0, N, 2), rng.uniform(0, 6.28), 0
    path = [tuple(p)]
    for _ in range(rng.integers(30, 120)):
        turn = .7 * turn + rng.normal(0, .4)
        a = ahead + turn
        p = p + 6 * np.array((np.cos(a), np.sin(a)))
        path.append(tuple(p))
    walks.append(path)
cracks = wrapped(lambda d, ox, oy: [d.line([(ox + x, oy + y) for x, y in w], fill=255, width=2) for w in walks], .8)
cracks = np.clip(cracks * 1.3, 0, 1) * (.35 + .8 * noise(1, 5))
im = np.stack([stains, np.clip(patches, 0, 1), np.clip(cracks, 0, 1)], 2)
Image.fromarray((im * 255).astype('u1')).save(T + 'Wear.png')

# 30 cm guiding tile with four raised bars, scuffed
s = 256
y, x = np.mgrid[0:s, 0:s] / s
bar = np.clip(1.6 - np.abs((x * 4) % 1 - .5) * 6, 0, 1) * np.clip((.46 - np.abs(y - .5)) * 40, 0, 1)
joint = np.clip((.5 - np.maximum(np.abs(x - .5), np.abs(y - .5))) * 90, 0, 1)
grit = np.asarray(Image.fromarray((noise(.8, 4) * 255).astype('u1')).resize((s, s)), 'f4') / 255
v = (.62 + .3 * bar + .16 * (grit - .5)) * (.35 + .65 * joint)
Image.fromarray((np.clip(np.stack([v * 1.0, v * .66, v * .13], 2), 0, 1) * 255).astype('u1')).save(T + 'Tactile.jpg', quality=90)

# one puff of smoke: a soft ball with ragged edges
s = 128
y, x = (np.mgrid[0:s, 0:s] + .5) / s * 2 - 1
rag = np.asarray(Image.fromarray((noise(1.6, 2, 40) * 255).astype('u1')).crop((0, 0, 512, 512)).resize((s, s)), 'f4') / 255
a = np.clip(1.05 - np.hypot(x, y) - .55 * rag, 0, 1)
a = a * a * (3 - 2 * a)
puff = np.dstack([np.full((s, s), 255.)] * 3 + [a / a.max() * 255]).astype('u1')
Image.fromarray(puff, 'RGBA').save(T + 'Smoke.png')
print('Wear.png, Tactile.jpg, Smoke.png')
