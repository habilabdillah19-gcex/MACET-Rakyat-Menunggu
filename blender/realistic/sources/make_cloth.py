"""Draws Cloth.jpg and Cloth_N.jpg: worn cotton with creases, 60 cm across and repeating. Only Pillow and numpy."""
import os
import numpy as np
from PIL import Image
T = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../../game/textures')) + '/'
N = 1024
rng = np.random.default_rng(7)


def noise(beta, low, high, stretch=1.0):
    fy, fx = np.fft.fftfreq(N)[:, None] * N, np.fft.fftfreq(N)[None] * N
    f = np.hypot(fx * stretch, fy)
    a = np.where((f >= low) & (f <= high), np.maximum(f, 1) ** -beta, 0)
    x = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(N, N))) * a))
    return x / x.std()


def bent(h, amount):
    """Pushes the picture sideways by smooth noise, so creases run crooked."""
    y, x = np.mgrid[0:N, 0:N]
    return h[(y + amount * noise(2, 1, 6)).astype(int) % N, (x + amount * noise(2, 1, 6)).astype(int) % N]


# rounded ridges, not wires
crease = lambda low, high, stretch: 1.3 - np.sqrt(np.clip(noise(1.6, low, high, stretch), -1.8, 1.8) ** 2 + .16)
height = 9 * bent(crease(2, 7, 2.6), 70) + 3.0 * bent(crease(6, 16, 2.2), 30) + 5 * noise(2.2, 1, 8) / 3
y, x = np.mgrid[0:N, 0:N]
weave = np.sin(2 * np.pi * x * 256 / N) * np.sin(2 * np.pi * y * 256 / N)
h = height * 2.2 + .10 * weave
gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
n = np.stack([-gx, gy, np.ones_like(h) * 1.5], 2)
n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n * .5 + .5) * 255).astype('u1')).save(T + 'Cloth_N.jpg', quality=90)
flat = (height - height.min()) / np.ptp(height)
fade = np.clip(.80 + .20 * noise(1.6, 1, 30) / 2, .5, 1)
c = np.clip((.74 + .26 * flat) * (.6 + .4 * fade) + .035 * weave + .02 * rng.normal(size=(N, N)), 0, 1)
Image.fromarray((np.repeat(c[..., None], 3, 2) * 255).astype('u1')).save(T + 'Cloth.jpg', quality=88)
print('Cloth.jpg', c.mean())
