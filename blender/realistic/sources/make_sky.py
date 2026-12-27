"""Turns the sky photo so its sun stands to the left of the player and a little behind, where the light in
world.tscn comes from. Downloads are expected in the folder named by MACET_SOURCES, see README.md."""
import os
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../..')) + '/'
SRC = os.environ['MACET_SOURCES'] + '/'
import bpy
import numpy as np
SUN = (118.0, 40.0)  # degrees to the left of the view (the edge of the picture), degrees above the horizon
i = bpy.data.images.load(SRC + 'hdri/kloofendal_48d_partly_cloudy_puresky.hdr')
w, h = i.size
a = np.empty(w * h * 4, 'f')
i.pixels.foreach_get(a)
y, x = np.unravel_index(a.reshape(h, w, 4)[..., :3].sum(2).argmax(), (h, w))
SUN_IN_PHOTO = (x / w, y / h * 180 - 90)  # share of the width, degrees above the horizon
a = np.roll(a.reshape(h, w, 4), round((1 - SUN[0] / 360 - SUN_IN_PHOTO[0]) * w), 1)
# row 0 is the bottom. The sky is stretched a little, which moves the sun.
angle = (np.arange(h) + .5) / h * 180 - 90
from_angle = np.where(angle > 0, 90 * (np.maximum(angle, 1e-3) / 90) ** (np.log(SUN_IN_PHOTO[1] / 90) / np.log(SUN[1] / 90)), angle)
row = np.clip((from_angle + 90) / 180 * h - .5, 0, h - 1.001)
low = row.astype(int)
a = a[low] + (a[low + 1] - a[low]) * (row - low)[:, None, None].astype('f')
a = np.minimum(a, 26.)
a[..., 3] = 1
# a thin milky haze low in the sky, as over every big city, and a full blue above
up = np.clip(angle / 90, 0, 1)[:, None, None] ** .5
grey = a[..., :3].mean(2, keepdims=True)
a[..., :3] = (a[..., :3] * 1.12 - grey * .12) * (np.array((1.05, 1.0, .95)) * (1 - up) + np.array((.95, 1.0, 1.05)) * up)
a[..., :3] = np.maximum(a[..., :3], 0)
# below the horizon lies the dark street, so lacquer and glass mirror a horizon line
street = np.clip(-angle / 2.5 + .3, 0, 1)[:, None, None]
a[..., :3] = a[..., :3] * (1 - street) + np.array((.30, .28, .25)) * street
o = bpy.data.images.new('s', w, h, float_buffer=True)
o.colorspace_settings.name = 'Non-Color'  # otherwise Blender writes the light through a screen curve
o.pixels.foreach_set(a.astype('f').ravel())
o.file_format = 'HDR'
o.filepath_raw = REPO + 'game/textures/Sky.hdr'
o.save()
y, x = np.unravel_index(a[..., :3].sum(2).argmax(), (h, w))
print('sun', x / w * 360 - 360, angle[y], 'median above', np.median(a[h // 2:, :, :3], (0, 1)))
