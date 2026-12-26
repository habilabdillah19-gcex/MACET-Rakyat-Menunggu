"""Turns the sky photo so its low sun stands over the street, a little left of the player's view, where the light in
world.tscn comes from. Downloads are expected in the folder named by MACET_SOURCES, see README.md."""
import os
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../..')) + '/'
SRC = os.environ['MACET_SOURCES'] + '/'
import bpy
import numpy as np
SUN_IN_PHOTO = (.596, 10.0)  # share of the width, degrees above the horizon
SUN = (7.5, 15.0)            # degrees to the left of the view (the edge of the picture), degrees above the horizon
i = bpy.data.images.load(SRC + 'hdri/evening_road_01_puresky.hdr')
w, h = i.size
a = np.empty(w * h * 4, 'f')
i.pixels.foreach_get(a)
a = np.roll(a.reshape(h, w, 4), round((1 - SUN[0] / 360 - SUN_IN_PHOTO[0]) * w), 1)
# row 0 is the bottom. The sky is stretched upwards a little, which lifts the sun.
angle = (np.arange(h) + .5) / h * 180 - 90
from_angle = np.where(angle > 0, 90 * (np.maximum(angle, 1e-3) / 90) ** (np.log(SUN_IN_PHOTO[1] / 90) / np.log(SUN[1] / 90)), angle)
row = np.clip((from_angle + 90) / 180 * h - .5, 0, h - 1.001)
low = row.astype(int)
a = a[low] + (a[low + 1] - a[low]) * (row - low)[:, None, None].astype('f')
a = np.minimum(a, 26.)
a[..., 3] = 1
# haze of a dry afternoon in the city: golden low in the sky, clearer blue above
up = np.clip(angle / 90, 0, 1)[:, None, None] ** .55
grey = a[..., :3].mean(2, keepdims=True)
a[..., :3] = (a[..., :3] * 1.22 - grey * .22) * (np.array((1.16, .97, .76)) * (1 - up) + np.array((.96, .99, 1.04)) * up)
# below the horizon lies the dark street, so lacquer and glass mirror a horizon line
street = np.clip(-angle / 2.5 + .3, 0, 1)[:, None, None]
a[..., :3] = a[..., :3] * (1 - street) + np.array((.30, .25, .20)) * street
o = bpy.data.images.new('s', w, h, float_buffer=True)
o.pixels.foreach_set(a.astype('f').ravel())
o.file_format = 'HDR'
o.filepath_raw = REPO + 'game/textures/Sky.hdr'
o.save()
y, x = np.unravel_index(a[..., :3].sum(2).argmax(), (h, w))
print('sun', x / w * 360 - 360, angle[y], 'median above', np.median(a[h // 2:, :, :3], (0, 1)))
