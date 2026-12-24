"""Sandal, rubber boot, wooden clog, loafer and high heel. Toe along -Y, centred like the sneaker. usage: build_shoes.py [Shoe_Clog ...]"""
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


def clog():
    """Bakiak: a carved wooden block with one rubber strap."""
    root = empty('Shoe_Clog')
    m = Mesh()
    slab(m, -.012, .012, 'Clog wood', 1.04, curl=.004, r=.006)
    for y0, y1 in ((-.095, -.045), (.045, .105)):       # the two blocks that make it clatter
        rows = [[(x * k, y, z) for x, y in ((-.044, y0 + d), (.044, y0 + d), (.044, y1 - d), (-.044, y1 - d))] for z, k, d in ((-.052, .90, .007), (-.047, .94, .003), (-.011, 1, 0))]
        m.grid(rows, 'Clog wood', close=True, smooth=False)
        m.face(rows[0][::-1], 'Clog wood')
    rows = []
    for i in range(17):
        a = math.pi * i / 16
        x, z = -.053 * math.cos(a), -.002 + .056 * math.sin(a) ** .8
        out = Vector((-math.cos(a), 0, math.sin(a)))
        c = Vector((x, -.040 - .012 * math.sin(a), z))
        rows.append([c + Vector((0, w, 0)) + out * h for w, h in ((-.031, 0), (-.030, .004), (0, .0055), (.030, .004), (.031, 0), (0, -.001))])
    m.grid(rows, 'Clog strap', close=True)
    for s in (-1, 1):
        for y in (-.060, -.040, -.020):
            m.lathe((s * .0545, y, .002), (s, 0, 0), [(0, .004), (.0025, .0035), (.0035, 0)], 'Steel', 8)
    o = m.object('ClogMesh', root)
    fix_normals(o)
    export('Shoe_Clog', [root])


def upper(m, leather, inside, floor, rim, mouth, point, lift):
    """Closed leather shoe: rings from the sole edge up to the opening.
    floor(y): height of the foot bed. rim: height of the opening. mouth: (centre y, half width, half length)."""
    o = outline(n=48)
    cy, mw, ml = mouth
    n = len(o)
    rows = []
    for k in range(9):
        t = k / 8
        row = []
        for i, (x, y) in enumerate(o):
            a = 2 * math.pi * i / n
            narrow = 1 - point * max(0, (-y - .04) / .10) ** 1.5
            ex, ey = mw * math.sin(a), cy - ml * math.cos(a)
            bulge = math.sin(math.pi * t) * .10 * (1 - t)
            u = t ** 1.25
            px = (x * narrow) * (1 - u) * (1 + bulge) + ex * u
            py = y * (1 - u) + ey * u
            top = rim + lift * max(0, py - cy) / ml
            z0 = floor(y)
            z = z0 + (floor(py) + top - z0) * math.sin(t * math.pi / 2) ** .75
            row.append((px, py, z))
        rows.append(row)
    m.grid(rows, leather, close=True)
    last = rows[-1]
    inner = [[(x * k, cy + (y - cy) * k, floor(cy + (y - cy) * k) + (z - floor(y)) * h) for x, y, z in last] for k, h in ((1, 1), (.93, 1.0), (.90, .5), (.86, .06))]
    m.grid(inner, inside, close=True)
    m.face(inner[-1], inside)


def soled(m, floor, thick, mat, point, edge=1.03):
    o = [(x * (1 - point * max(0, (-y - .04) / .10) ** 1.5), y) for x, y in outline(n=48)]
    rows = [[(x * k, y * k, floor(y) + z) for x, y in o] for k, z in ((.92, -thick), (edge, -thick + .001), (edge, 0), (.97, .002))]
    m.grid(rows, mat, close=True)
    m.face(rows[0][::-1], mat)


def loafer():
    root = empty('Shoe_Loafer')
    m = Mesh()
    floor = lambda y: -.030 + .006 * max(0, (-y - .06) / .08) ** 2
    upper(m, 'Loafer leather', 'Insole', floor, .046, (.045, .031, .072), .16, .016)
    soled(m, floor, .008, 'Loafer sole', .16, 1.05)
    heel = [[(x * k, y, z) for x, y in outline(n=48) if y > .045] for k, z in ((1.03, -.037), (1.0, -.058))]
    m.grid(heel, 'Loafer sole', close=True)
    m.face(heel[-1][::-1], 'Loafer sole')
    # saddle strap with the slot
    rows = []
    for i in range(15):
        a = math.pi * i / 14
        c = Vector((-.041 * math.cos(a), -.040, -.018 + .046 * math.sin(a) ** .85))
        out = Vector((-math.cos(a), 0, math.sin(a)))
        rows.append([c + Vector((0, w, 0)) + out * h for w, h in ((-.013, 0), (-.012, .004), (.012, .004), (.013, 0))])
    m.grid(rows, 'Loafer leather', close=True)
    m.box((0, -.041, .0325), (.026, .007, .003), 'Loafer sole')
    o = m.object('LoaferMesh', root)
    fix_normals(o)
    export('Shoe_Loafer', [root])


def heel():
    root = empty('Shoe_Heel')
    m = Mesh()

    def floor(y):
        """Flat under the toes, then up to the heel."""
        t = min(1, max(0, (y + .055) / .135))
        return -.050 + .072 * t * t * (3 - 2 * t)
    upper(m, 'Heel leather', 'Insole', floor, .030, (.030, .030, .088), .55, .014)
    soled(m, floor, .005, 'Loafer sole', .55, 1.0)
    rows = [[(r * math.sin(a), y - r * 1.1 * math.cos(a), z) for a in (2 * math.pi * i / 18 for i in range(18))] for r, y, z in ((.030, .106, .016), (.022, .110, .002), (.012, .116, -.018), (.0065, .119, -.040), (.006, .120, -.056))]
    m.grid(rows, 'Heel leather', close=True, flip=True)
    m.face(rows[-1], 'Loafer sole')
    o = m.object('HeelMesh', root)
    fix_normals(o)
    export('Shoe_Heel', [root])


which = sys.argv[1:] and [f for f in (sandal, boot, clog, loafer, heel) if 'Shoe_' + f.__name__.title() in sys.argv]
for make in which or (sandal, boot, clog, loafer, heel):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make()
