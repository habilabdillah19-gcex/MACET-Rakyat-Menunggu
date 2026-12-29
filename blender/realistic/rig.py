"""Bones for people, so the game can move them. The rest of every bone looks along the axes of the model, so a
rotation means the same for each of them. Poses go along with the skeleton as extra data."""
from common import *
import json
import numpy as np
from tailor import attr, get

# name: (parent, bone of the body where it starts, bone that turns like it, and which bones of the body it carries)
BONES = {
    'Hips': (None, 'root', 'root', ('root', 'pelvis')),
    'Waist': ('Hips', 'spine05', 'spine03', ('spine05', 'spine04', 'spine03')),
    'Chest': ('Waist', 'spine02', 'spine01', ('spine02', 'spine01', 'breast')),
    'Neck': ('Chest', 'neck01', 'neck02', ('neck',)),
    'Head': ('Neck', 'head', 'head', None),        # everything else: jaw, eyes, tongue
}
for s in 'LR':
    BONES.update({'Shoulder' + s: ('Chest', 'clavicle.' + s, 'shoulder01.' + s, ('clavicle', 'shoulder')),
                  'UpperArm' + s: ('Shoulder' + s, 'upperarm01.' + s, 'upperarm01.' + s, ('upperarm',)),
                  'LowerArm' + s: ('UpperArm' + s, 'lowerarm01.' + s, 'lowerarm01.' + s, ('lowerarm01',)),
                  'Twist' + s: ('LowerArm' + s, 'lowerarm02.' + s, 'lowerarm02.' + s, ('lowerarm02',)),
                  'Hand' + s: ('Twist' + s, 'wrist.' + s, 'wrist.' + s, ('wrist', 'finger1-1', 'metacarpal')),
                  'Thumb' + s: ('Hand' + s, 'finger1-2.' + s, 'finger1-3.' + s, ('finger1-2', 'finger1-3')),
                  'Fingers' + s: ('Hand' + s, 'finger3-1.' + s, 'finger3-1.' + s, tuple(f'finger{i}-1' for i in range(2, 6))),
                  'Tips' + s: ('Fingers' + s, 'finger3-2.' + s, 'finger3-3.' + s, tuple(f'finger{i}-{k}' for i in range(2, 6) for k in (2, 3))),
                  'Thigh' + s: ('Hips', 'upperleg01.' + s, 'upperleg01.' + s, ('upperleg',)),
                  'Shin' + s: ('Thigh' + s, 'lowerleg01.' + s, 'lowerleg01.' + s, ('lowerleg',)),
                  'Foot' + s: ('Shin' + s, 'foot.' + s, 'foot.' + s, ('foot', 'toe'))})
NAMES = list(BONES)


def carrier(bone):
    side = bone[-1] if bone[-2:] in ('.L', '.R') else ''
    for n, (_, _, _, parts) in BONES.items():
        if parts and bone.startswith(parts) and (n[-1] == side or n in ('Hips', 'Waist', 'Chest', 'Neck')):
            return n
    return 'Head'


def weights(p, o):
    """Every vertex of the light mesh hangs on the same bones as the skin that is next to it at rest."""
    from mathutils.kdtree import KDTree
    rest = attr(o, 'rest').astype(float)
    rest[rest[:, 2] > 5, 2] -= 9       # collars, see neckband
    body = np.array(sorted({i for g, f in p.faces if g == 'body' for i in f}))
    import human
    W = human._cache[p.name][3]
    B = np.zeros((len(p.rest), len(NAMES)))
    for b, pairs in W.items():
        for i, w in pairs:
            B[int(i), NAMES.index(carrier(b))] += w
    B = B[body] / np.maximum(1e-9, B[body].sum(1))[:, None]
    tree = KDTree(len(body))
    for k, i in enumerate(body):
        tree.insert(p.rest[i], k)
    tree.balance()
    out = np.zeros((len(rest), len(NAMES)))
    for k, c in enumerate(rest):
        found = tree.find_n(c, 8)
        w = np.array([1 / (d + .004) ** 2 for _, _, d in found])
        out[k] = w @ B[[i for _, i, _ in found]] / w.sum()
    out[out < np.sort(out, 1)[:, -4:-3]] = 0       # four bones at most
    return out / out.sum(1)[:, None]


def turned(p, spec):
    """How each bone is turned in this pose, seen from the pose of the model. Quaternions in the axes of the game."""
    from human import pose
    _, _, _, _, H, R, _ = pose(p.name, spec)
    D = {n: R[b[2]] @ p.R[b[2]].T for n, b in BONES.items()}
    out = {}
    for n, (parent, *_) in BONES.items():
        q = Matrix((D[parent].T @ D[n] if parent else D[n]).tolist()).to_quaternion()
        out[n] = [round(v, 5) for v in (q.x, q.z, -q.y, q.w)]
    d = H['root'] - p.H['root']
    out['move'] = [round(float(v), 5) for v in (d[0], d[2], -d[1])]
    return out


def bind(p):
    """How each bone of the model is turned as it was built, seen from the MakeHuman body at rest. With this the
    recordings of moves.py fit every person."""
    out = {}
    for n, b in BONES.items():
        q = Matrix(p.R[b[2]].tolist()).to_quaternion()
        out[n] = [round(v, 5) for v in (q.x, q.z, -q.y, q.w)]
    return out | {'move': [0, 0, 0]}


def rig(p, o, root, poses, stiff=()):
    """Hangs the person on bones. stiff: (object, bone) for what one bone carries. poses: name and spec."""
    data = bpy.data.armatures.new('Bones')
    a = link(bpy.data.objects.new('Bones', data))
    a.parent = root
    bpy.context.view_layer.objects.active = a
    bpy.ops.object.mode_set(mode='EDIT')
    for n, (parent, start, *_) in BONES.items():
        b = data.edit_bones.new(n)
        b.head = p.H[start]
        b.tail = Vector(p.H[start]) + Vector((0, 0, .1))      # so its own axes are those of the game
        b.align_roll(Vector((0, -1, 0)))
        if parent:
            b.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    w = weights(p, o)
    for q, bone in [(o, None), *stiff]:
        for i, n in enumerate(NAMES):
            if bone and n != bone:
                continue
            g = q.vertex_groups.new(name=n)
            for k in range(len(q.data.vertices)) if bone else np.nonzero(w[:, i])[0]:
                g.add([int(k)], 1. if bone else float(w[k, i]), 'REPLACE')
        q.parent = a
        q.modifiers.new('Bones', 'ARMATURE').object = a
    root['poses'] = json.dumps({'Bind': bind(p)} | {n: turned(p, s) for n, s in poses.items()})
    return a
