"""Street tree: decimated trunk of a scanned jacaranda (Poly Haven, CC0) with leaf cards placed where the scan has leaves."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from common import *
import numpy as np
SRC = sys.argv[-1]   # folder with trunk.npz and leafpts.npy, see README in this folder
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = np.random.default_rng(3)
root = empty('Tree')
d = np.load(SRC + '/trunk.npz')
M = Mesh()
for f, uv in zip(d['f'], d['uv']):
    M.face(d['v'][f], 'Bark', [tuple(u) for u in uv], True)
trunk = M.object('Trunk', root)
bpy.context.view_layer.objects.active = trunk
m = trunk.modifiers.new('d', 'DECIMATE')
m.ratio = .45
bpy.ops.object.modifier_apply(modifier='d')
P = np.load(SRC + '/leafpts.npy')
# glTF space (Y up) to Blender (Z up)
if P[:, 1].max() > P[:, 2].max() + 2 or P[:, 2].min() < -5:
    P = np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1)
print('leaf cloud', P.min(0), P.max(0), 'trunk', d['v'].min(0), d['v'].max(0))
c = P.mean(0)
c[2] -= 1.5
chosen = []
for p in P[rng.permutation(len(P))]:
    if all(np.linalg.norm(p - q) > 1.12 for q in chosen):
        chosen.append(p)
    if len(chosen) >= 420:
        break
v, f, uv, nor, col = [], [], [], [], []
rim = np.percentile(np.linalg.norm(P - c, axis=1), 97)
for p in chosen:
    out = (p - c) / np.linalg.norm(p - c)
    n = out + rng.normal(0, .45, 3)
    n /= np.linalg.norm(n)
    a = np.cross(n, rng.normal(0, 1, 3))
    a /= np.linalg.norm(a)
    b = np.cross(n, a)
    s = rng.uniform(.8, 1.25)
    k = len(v)
    v += [p + (-a - b) * s, p + (a - b) * s, p + (a + b) * s, p + (-a + b) * s]
    v += v[-4:]
    f += [(k, k + 1, k + 2, k + 3), (k + 7, k + 6, k + 5, k + 4)]
    uv += [(0, 0), (1, 0), (1, 1), (0, 1), (0, 1), (1, 1), (1, 0), (0, 0)]
    up = out * .75 + np.array((0, 0, .5))
    nor += [up / np.linalg.norm(up)] * 8
    # dark inside and below, and every twig has its own green
    deep = min(1, np.linalg.norm(p - c) / rim)
    light = (.16 + .84 * deep ** 2.2) * (.72 + .28 * min(1, max(0, .5 + out[2])))
    old, tone = rng.random() ** 2, rng.uniform(.72, 1.12)
    leaf = light * tone * np.array((1 + .22 * old, 1 + .04 * old, 1 - .25 * old))
    for corner in (0, 1, 2, 3, 0, 1, 2, 3):
        col += [*(np.clip(leaf * (.86 if corner < 2 else 1.08), 0, 1)), 1]
me = bpy.data.meshes.new('Leaves')
me.from_pydata([tuple(x) for x in v], [], f)
me.materials.append(material('Leaves'))
me.color_attributes.new('Shade', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', col)
l = me.uv_layers.new(name='UVMap')
l.data.foreach_set('uv', [q for t in uv for q in t])
me.polygons.foreach_set('use_smooth', [True] * len(f))
me.normals_split_custom_set([tuple(n) for n in nor])
o = link(bpy.data.objects.new('Leaves', me))
o.parent = root
contact(root, (.45, .45), 1.6, .7)
export('Tree', [root])
