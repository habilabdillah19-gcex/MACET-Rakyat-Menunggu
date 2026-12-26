"""Draws the textures of lamps, grilles and tyres:
  python3 build_details.py     (needs Pillow and numpy)"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

OUT = Path(__file__).resolve().parents[2] / 'game/textures'


def grid(w, h):
    return np.meshgrid((np.arange(w) + .5) / w, 1 - (np.arange(h) + .5) / h)


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def put(img, name, q=92):
    Image.fromarray((np.clip(img, 0, 1) * 255).astype('uint8')).save(OUT / name, quality=q)


def normal(h, depth, name):
    """h: relief, repeated at the edges. depth: slope of one unit per pixel."""
    x = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2 * depth
    y = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) / 2 * depth
    n = np.stack([-x, -y, np.ones_like(h)], -1)
    put(n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5, name, 94)


def head_lamp():
    """Three lenses in a dark housing with chrome steps, and the edge of light under them. Four times as wide as high."""
    w, h = 768, 192
    u, v = grid(w, h)
    x = u * 4
    step_ = np.floor(v * 9 + .8 * np.sin(u * 5))
    c = .06 + .10 * (np.sin(step_ * 2.1 + u * 9) * .5 + .5) + .16 * step((v * 9 + .8 * np.sin(u * 5)) % 1, .78, 1.)
    c = np.repeat(c[..., None], 3, 2) * (.92, 1, 1.06)
    for k, cx in enumerate((.72, 1.82, 2.92)):
        d = np.hypot(x - cx, v - .54)
        ring = step(d, .47, .45) * step(d, .36, .39)
        a = np.arctan2(v - .54, x - cx)
        c = np.where((d < .47)[..., None], 0.02, c)
        c += (ring * (.42 + .45 * np.cos(a * 2 - 1.2)))[..., None]
        r = np.clip(d / .35, 0, 1)
        lens = .10 + .30 * r ** 3
        glint = np.exp(-(((x - cx + .13) / .09) ** 2 + ((v - .72) / .06) ** 2)) + .55 * np.exp(-(((x - cx - .10) / .17) ** 2 + ((v - .30) / .05) ** 2))
        m = step(d, .36, .34)[..., None]
        c = c * (1 - m) + (lens[..., None] * (.62, .82, 1.15) + glint[..., None]) * m
    bar = step(v, .115, .085) * step(v, .015, .035)
    c = c * (1 - bar[..., None]) + bar[..., None] * (1.0, .99, .95)
    edge = np.minimum.reduce([u * 4, (1 - u) * 4, v, 1 - v])
    c *= step(edge, 0, .05)[..., None] * .8 + .2
    put(c, 'Lamp_Head.jpg')


def tail_lamp():
    """Red plastic over small prisms, with a deep inner frame."""
    w, h = 512, 256
    u, v = grid(w, h)
    a, b = u * 36, v * 18
    a = a + .5 * (np.floor(b) % 2)
    d = np.hypot(a % 1 - .5, b % 1 - .5)
    prism = .55 + .75 * step(d, .55, .1) * (.6 + .4 * np.sin(np.floor(a) * 3.1 + np.floor(b) * 1.7))
    c = np.stack([.33 * prism, .012 * prism, .014 * prism], -1)
    e = np.minimum(np.minimum(u, 1 - u) * 2, np.minimum(v, 1 - v))
    frame = step(e, .16, .19) * step(e, .27, .24)
    c = c * (1 - .72 * frame[..., None])
    inner = step(e, .27, .30)
    c *= (.75 + .55 * inner)[..., None]
    shine = np.exp(-((v - .80 + .10 * u) / .035) ** 2)
    c += shine[..., None] * (.20, .10, .10)
    c *= (.25 + .75 * step(e, 0, .06))[..., None]
    put(c ** (1 / 2.2), 'Lamp_Tail.jpg')


def grille():
    """Black honeycomb, one patch of it."""
    n = 256
    u, v = grid(n, n)
    best = np.full((n, n), 9.)
    for i in range(-1, 9):
        for j in range(-1, 9):
            for ox, oy in ((0, 0), (.5, .5)):
                dx, dy = abs(u * 8 - i - ox), abs(v * 8 - j - oy) * .72
                best = np.minimum(best, np.maximum(dx * .87 + dy * .5, dy))
    wall = step(best, .27, .37)
    c = .012 + .10 * wall
    put(np.repeat(c[..., None], 3, 2) ** (1 / 2.2), 'Grille.jpg')
    normal(np.asarray(Image.fromarray((wall * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.6)), 'f') / 255, 9, 'Grille_N.jpg')


def tyre():
    """One pitch of the tread. Across: 0 is the edge at the rim, .5 the middle of the tread, 1 the other rim."""
    w, h = 128, 512
    u, v = grid(w, h)
    s = abs(v - .5) * 2              # 0 middle, 1 at the rim
    tread = step(s, .48, .45)
    grooves = sum(np.exp(-((s - g) / .018) ** 4) for g in (.10, .32))
    slant = (u + np.sign(v - .5) * s * .9) % 1
    blocks = np.exp(-((slant - .5) / .10) ** 4) * step(s, .12, .15) * step(s, .60, .52)
    sipes = np.exp(-(((slant * 3) % 1 - .5) / .10) ** 4) * step(s, .13, .15) * step(s, .44, .40) * .35
    wall = step(s, .50, .54)
    ribs = wall * (np.exp(-((s - .60) / .008) ** 2) + np.exp(-((s - .90) / .010) ** 2) + .4 * np.exp(-((s - .93) / .006) ** 2))
    fine = wall * step(s, .62, .64) * step(s, .70, .68) * (.5 + .5 * np.sin(u * 2 * np.pi * 8))
    height = 1 - np.clip(grooves + blocks + sipes, 0, 1) * (1 - wall * .6) + .35 * ribs + .22 * fine
    c = .050 * (1 - .72 * np.clip(grooves + blocks + sipes, 0, 1)) * (1 - .25 * wall) + .012 * ribs
    dust = .035 * tread * (1 - np.clip(grooves + blocks, 0, 1))
    c = np.stack([c + dust * 1.0, c + dust * .84, c + dust * .64], -1)
    put(c ** (1 / 2.2), 'Tyre.jpg')
    normal(height, 6, 'Tyre_N.jpg')


def grain():
    """The leather-like surface of black plastic parts and seats."""
    n = 256
    rnd = np.random.default_rng(2)
    p = rnd.random((900, 2))
    u, v = grid(n, n)
    a, b = np.full((n, n), 9.), np.full((n, n), 9.)
    for x, y in p:
        dx, dy = abs(u - x), abs(v - y)
        d = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy))
        b = np.where(d < a, a, np.minimum(b, d))
        a = np.minimum(a, d)
    cell = np.clip((b - a) * 70, 0, 1)
    normal(np.asarray(Image.fromarray((cell * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1)), 'f') / 255, 2.2, 'Grain_N.jpg')


if __name__ == '__main__':
    for draw in (head_lamp, tail_lamp, grille, tyre, grain):
        draw()
