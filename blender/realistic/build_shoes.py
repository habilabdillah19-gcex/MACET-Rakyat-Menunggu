"""Rubber sandal and rubber boot. Toe along -Y, centred like the sneaker. usage: build_shoes.py"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from common import *


def outline(n=36, scale=1.0):
    """Left sole seen from above, 28 cm long."""
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        y = -math.cos(a) * .14
        w = .050 - .012 * math.exp(-((y - .02) / .045) ** 2) + (.006 if y < -.03 else -.004 if y > .06 else 0)
        s = math.copysign(abs(math.sin(a)) ** .72, math.sin(a))
        pts.append((s * w * scale + (.008 if -.11 < y < -.02 else 0) * (1 if s > 0 else .2), y * scale))
    return pts


def slab(m, z0, z1, mat, scale=1.0, curl=0.0, r=.004):
    o = outline(scale=scale)
    rise = lambda y: curl * max(0, (-y - .06) / .08) ** 2
    rows = []
    for k, z in ((.86, z0), (.97, z0 + .001), (1, z0 + r), (1, z1 - r), (.97, z1 - .001), (.90, z1)):
        rows.append([(x * k, y * (1 - (1 - k) * .4), z + rise(y)) for x, y in o])
    m.grid(rows, mat, close=True)
    m.face(rows[-1], mat, smooth=True)
    m.face(rows[0][::-1], mat, smooth=True)


def sandal():
    root = empty('Shoe_Sandal')
    m = Mesh()
    slab(m, -.030, -.017, 'Sandal strap', curl=.008)
    slab(m, -.017, -.004, 'Sandal sole', curl=.008)
    toe = Vector((-.004, -.092, -.002))
    for s in (-1, 1):
        path = []
        for i in range(13):
            t = i / 12
            p = toe.lerp(Vector((s * .047, .022, -.006)), t)
            p.z += math.sin(math.pi * min(1, t * 1.05)) * .046 + (.006 if t < .2 else 0)
            p.x += s * .012 * math.sin(math.pi * t)
            path.append(p)
        rows = []
        for i, p in enumerate(path):
            t = i / 12
            d = (path[min(i + 1, 12)] - path[max(i - 1, 0)]).normalized()
            w = d.cross(Vector((0, 0, 1))).normalized()
            up = w.cross(d)
            h = .0055 + .007 * math.sin(math.pi * t) + .003 * t
            rows.append([p + w * h * math.cos(a) + up * .0032 * math.sin(a) for a in (2 * math.pi * j / 10 for j in range(10))])
        m.grid(rows, 'Sandal strap', close=True)
    m.tube([toe + Vector((0, 0, -.004)), toe + Vector((0, 0, .012))], [.0045, .006], 'Sandal strap', 10)
    o = m.object('SandalMesh', root)
    fix_normals(o)
    export('Shoe_Sandal', [root])


def boot():
    root = empty('Shoe_Boot')
    m = Mesh()
    slab(m, -.075, -.055, 'Boot sole', 1.08)
    # foot and shaft as one skin that turns from horizontal to vertical
    base = outline(scale=1.05)
    rows = [[(x, y, -.056) for x, y in base]]
    for z, k, top in ((-.045, 1.03, 0), (-.025, 1.0, .10), (-.002, .93, .30), (.020, .82, .58)):
        rows.append([(x * k, y * k + max(0, -y) * top * .55 + .012 * top, z + .010 * top * (1 if y < 0 else 0)) for x, y in base])
    n = len(base)
    for z, rx, ry, cy in ((.045, .050, .066, .075), (.075, .047, .058, .083), (.12, .050, .058, .084), (.17, .054, .061, .083), (.205, .056, .063, .082), (.212, .060, .067, .082), (.225, .060, .067, .082), (.226, .053, .060, .082), (.16, .049, .056, .083), (.07, .042, .052, .083)):
        rows.append([(rx * math.sin(a), cy - ry * math.cos(a), z) for a in (2 * math.pi * i / n for i in range(n))])
    m.grid(rows, lambda i, j: 'Boot rubber' if i < 12 else 'Boot sole', close=True)
    m.face(rows[-1][::-1], 'Boot sole')
    o = m.object('BootMesh', root)
    s = o.modifiers.new('s', 'SUBSURF')
    s.levels = 1
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier='s')
    # balance point in the middle, as for the other shoes
    o.data.transform(Matrix.Translation((0, 0, -.03)))
    export('Shoe_Boot', [root])


for make in (sandal, boot):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make()
