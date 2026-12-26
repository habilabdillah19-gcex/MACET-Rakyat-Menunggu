"""Turns the sky photo so its sun stands to the left of the player, where the light in world.tscn comes from,
and clamps the sun disc. Downloads are expected in the folder named by MACET_SOURCES, see README.md."""
import os
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../..')) + '/'
SRC = os.environ['MACET_SOURCES'] + '/'
import bpy
import numpy as np
SUN_IN_PHOTO = .600      # share of the width
SUN_LEFT = 97            # degrees to the left of the view
i = bpy.data.images.load(SRC + 'hdri/scythian_tombs_puresky.hdr')
w, h = i.size
a = np.empty(w * h * 4, 'f')
i.pixels.foreach_get(a)
a = np.minimum(a, 24.)
a[3::4] = 1
a = np.roll(a.reshape(h, w, 4), round((1 - SUN_LEFT / 360 - SUN_IN_PHOTO) * w), 1)
# the warm haze of a dry afternoon, thicker towards the horizon (row 0 is the bottom)
up = np.clip((np.arange(h) / h - .5) * 2, 0, 1)[:, None, None] ** .6
grey = a[..., :3].mean(2, keepdims=True)
a[..., :3] = (a[..., :3] * .55 + grey * .45) * (np.array((1.10, .93, .64)) * (1 - up) + np.array((1.0, .95, .82)) * up)
# below the horizon lies the dark street, so lacquer and glass mirror a horizon line
street = np.clip((.5 - np.arange(h) / h) * 180 / 2.5 + .3, 0, 1)[:, None, None]
a[..., :3] = a[..., :3] * (1 - street) + np.array((.30, .26, .21)) * street
o = bpy.data.images.new('s', w, h, float_buffer=True)
o.pixels.foreach_set(a.ravel())
o.file_format = 'HDR'
o.filepath_raw = REPO + 'game/textures/Sky.hdr'
o.save()
