"""Turns a shoe made of named parts into one light mesh with its own colour, relief and gloss picture.
Every texel knows where it lies on the shoe, so grain, seams and wear follow the shape and not the unwrapping."""
from common import *
import numpy as np
from paint import noise, ramp, save, spread, srgb


class Spot:
    """Places on the shoe: p in metres, q the coordinates that the part was built with, n the direction it faces."""

    def __init__(self, p, q, n, open_):
        self.p, self.q, self.n, self.open = p, q, n, open_
        self.x, self.y, self.z = p.T
        self.u, self.v = q.T

    def __len__(self):
        return len(self.p)


def _open(o, reach=.09, rays=48):
    """How much each corner of the mesh sees of its surroundings, 0 to 1."""
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons([v.co for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons])
    dirs = []
    for i in range(rays):
        r, a = math.sqrt((i + .5) / rays), i * 2.39996
        dirs.append(Vector((r * math.cos(a), r * math.sin(a), math.sqrt(1 - r * r))))
    out = np.zeros(len(o.data.vertices))
    for i, v in enumerate(o.data.vertices):
        turn = v.normal.to_track_quat('Z', 'Y').to_matrix()
        for d in dirs:
            hit = tree.ray_cast(v.co + v.normal * .0012, turn @ d, reach)
            out[i] += 1 if hit[0] is None else (hit[3] / reach) ** .7
    return out / rays


def bake(o, name, painters, size=1024):
    """painters: part name -> function(Spot) giving colour (linear), roughness and height in metres.
    Replaces the parts of the mesh by the one material 'Shoe <name>'."""
    me = o.data
    keep = me.uv_layers[0]
    keep.name = 'Made'
    me.uv_layers.new(name='UVMap')
    me.uv_layers.active = me.uv_layers['UVMap']
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.006, area_weight=.2, correct_aspect=True)
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(margin=.006)
    bpy.ops.object.mode_set(mode='OBJECT')
    me.calc_loop_triangles()
    n = len(me.loop_triangles)
    loops, verts, mats = np.empty(n * 3, int), np.empty(n * 3, int), np.empty(n, int)
    me.loop_triangles.foreach_get('loops', loops)
    me.loop_triangles.foreach_get('vertices', verts)
    me.loop_triangles.foreach_get('material_index', mats)
    loops, verts = loops.reshape(-1, 3), verts.reshape(-1, 3)

    def column(data, key, width):
        a = np.empty(len(data) * width, 'f')
        data.foreach_get(key, a)
        return a.reshape(-1, width).astype(float)
    uv, made = column(me.uv_layers['UVMap'].data, 'uv', 2), column(me.uv_layers['Made'].data, 'uv', 2)
    co, nor = column(me.vertices, 'co', 3), column(me.corner_normals, 'vector', 3)
    seen = _open(o)
    # one row per corner: place, direction, made, openness
    A = np.concatenate([co[verts], nor[loops], made[loops], seen[verts][..., None]], 2)
    T = uv[loops] * size
    image = np.zeros((size, size, 9))
    slope = np.zeros((size, size, 2, 5))        # change of place and made for a step to the right and up
    part = np.full((size, size), -1)
    for a, t, m in zip(A, T, mats):
        e1, e2 = t[1] - t[0], t[2] - t[0]
        det = e1[0] * e2[1] - e1[1] * e2[0]
        if abs(det) < 1e-6:
            continue
        x0, y0 = np.maximum(np.floor(t.min(0) - 1).astype(int), 0)
        x1, y1 = np.minimum(np.ceil(t.max(0) + 1).astype(int), size)
        X, Y = np.meshgrid(np.arange(x0, x1) + .5 - t[0, 0], np.arange(y0, y1) + .5 - t[0, 1])
        b = (X * e2[1] - Y * e2[0]) / det
        c = (Y * e1[0] - X * e1[1]) / det
        near = .7 * (abs(e1).max() + abs(e2).max()) / abs(det)      # reach half a texel over the edge
        ok = (b > -near) & (c > -near) & (b + c < 1 + near)
        exact = (b >= 0) & (c >= 0) & (b + c <= 1)
        box = np.s_[y0:y1, x0:x1]
        ok &= exact | (part[box] < 0)
        d1, d2 = a[1] - a[0], a[2] - a[0]
        image[box][ok] = a[0] + b[ok][:, None] * d1 + c[ok][:, None] * d2
        part[box][ok] = m
        keys = [0, 1, 2, 6, 7]
        slope[box][ok] = np.array([(d1 * e2[1] - d2 * e1[1])[keys] / det, (d2 * e1[0] - d1 * e2[0])[keys] / det])
    mask = part >= 0
    color, rough, normal = np.zeros((size, size, 3)), np.zeros((size, size)), np.zeros((size, size, 3))
    for i, m in enumerate(me.materials):
        here = part == i
        if not here.any():
            continue
        flat, step = image[here], slope[here]
        paint = painters[m.name]
        spot = lambda p, q: Spot(p, q, flat[:, 3:6] / np.linalg.norm(flat[:, 3:6], axis=1, keepdims=True), flat[:, 8])
        c, r, h = paint(spot(flat[:, :3], flat[:, 6:8]))
        # the small relief, turned into slopes: the same paint one texel to the right and one up
        nrm = np.zeros((len(flat), 3))
        nrm[:, 2] = 1
        for k in (0, 1):
            far = paint(spot(flat[:, :3] + step[:, k, :3], flat[:, 6:8] + step[:, k, 3:]))[2]
            nrm[:, k] = -np.clip((far - h) / np.maximum(np.linalg.norm(step[:, k, :3], axis=1), 1e-5), -1.3, 1.3)
        color[here] = np.clip(c, 0, 1) * (.34 + .66 * np.clip(flat[:, 8:9], 0, 1) ** 1.2)
        rough[here] = r
        normal[here] = nrm / np.linalg.norm(nrm, axis=1, keepdims=True)
    save(spread(srgb(color), mask, 6), f'Shoe_{name}.jpg', 92)
    save(spread(normal * .5 + .5, mask, 6), f'Shoe_{name}_N.jpg', 93)
    half = spread(np.repeat(np.clip(rough, .05, 1)[..., None], 3, 2), mask, 6)
    save((half[::2, ::2] + half[1::2, ::2] + half[::2, 1::2] + half[1::2, 1::2]) / 4, f'Shoe_{name}_R.jpg', 88)
    print('texels used: %.0f %%' % (mask.mean() * 100), flush=True)
    me.uv_layers.remove(me.uv_layers['Made'])
    me.materials.clear()
    me.materials.append(material('Shoe ' + name))
    me.polygons.foreach_set('material_index', [0] * len(me.polygons))
