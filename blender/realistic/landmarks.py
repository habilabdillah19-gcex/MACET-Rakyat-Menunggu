"""What makes each junction recognisable: the gate of Senayan, the elevated toll road, the Pancoran statue, the canal of
Harmoni. Simplified shapes without logos. Each function gets the names of build_city.py."""
import math
from mathutils import Vector
from common import Mesh


def deck(m, path, width, z, depth=1.5, piers=30.0, skip=lambda x, y: False):
    """An elevated road or railway along a line of points, with parapets, and piers where skip allows them."""
    path = [Vector(p) for p in path]
    sides = []
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        sides.append(Vector((t.y, -t.x)))
    h = width / 2
    # across the deck: under the girder, up the flank, the parapet, the road
    shape = [(-h * .55, -depth), (-h * .62, -.55), (-h, -.35), (-h, .95), (-h + .25, .95), (-h + .25, 0), (h - .25, 0), (h - .25, .95), (h, .95), (h, -.35), (h * .62, -.55), (h * .55, -depth)]
    along = 0.0
    for i in range(len(path) - 1):
        l = (path[i + 1] - path[i]).length
        n = max(1, round(l / 12))
        for k in range(n):
            a, b = path[i].lerp(path[i + 1], k / n), path[i].lerp(path[i + 1], (k + 1) / n)
            sa, sb = sides[i].lerp(sides[i + 1], k / n), sides[i].lerp(sides[i + 1], (k + 1) / n)
            u0, u1 = along + l * k / n, along + l * (k + 1) / n
            v = 0.0
            for (x0, z0), (x1, z1) in zip(shape, shape[1:] + shape[:1]):
                w = math.dist((x0, z0), (x1, z1))
                m.face([(*(a + sa * x1), z + z1), (*(b + sb * x1), z + z1), (*(b + sb * x0), z + z0), (*(a + sa * x0), z + z0)],
                       'Asphalt' if z0 == z1 == 0 else 'Bridge', [(u0 / 4, (v + w) / 4), (u1 / 4, (v + w) / 4), (u1 / 4, v / 4), (u0 / 4, v / 4)])
                v += w
            # joints between the segments, or it would look like one long bar
            for x0, z0, x1, z1 in ((-h - .01, -.35, -h - .01, .95), (h + .01, -.35, h + .01, .95)):
                m.box((*(a + sa * x0), z + .3), (.09, .05, 1.3), 'Dark steel')
        at = piers / 2
        while at < l:
            c, s = path[i].lerp(path[i + 1], at / l), sides[i].lerp(sides[i + 1], at / l)
            if not skip(c.x, c.y):
                pier(m, c, s, z - depth, width)
            at += piers
        along += l


def pier(m, c, s, top, width):
    t = Vector((-s.y, s.x))
    q = lambda a, b, z: (*(c + s * a + t * b), z)
    r = min(1.3, width * .11)
    rows = []
    for z, half, thick in ((0, r, r), (top - 2.6, r, r), (top - 1.1, width * .34, r * .9), (top, width * .4, r * .9)):
        rows.append([q(half * math.copysign(abs(math.cos(a)) ** .5, math.cos(a)), thick * math.copysign(abs(math.sin(a)) ** .5, math.sin(a)), z) for a in (2 * math.pi * k / 20 for k in range(20))])
    m.grid(rows, 'Bridge', close=True, uv=lambda i, j: (i * .15, j * .9))
    # reflective stripes, so nobody drives into it
    for k in range(4):
        band = [[q((r + .02) * math.copysign(abs(math.cos(a)) ** .5, math.cos(a)), (r + .02) * math.copysign(abs(math.sin(a)) ** .5, math.sin(a)), z) for a in (2 * math.pi * i / 20 for i in range(20))] for z in (.3 + k * .4, .7 + k * .4)]
        m.grid(band, 'Curb black' if k % 2 else 'Road paint yellow', close=True)


def thamrin(g):
    pass


def senayan(g):
    """The gate across Jalan Pintu Satu with the fence of the sports park, and the ring of the stadium behind the lawn."""
    m, text, left, right = Mesh(), g['text'], g['left'], g['right']
    y = g['f1'] + 27
    a, b = left(y) - 1.4, right(y) + 1.4
    for x in (a, b):
        m.box((x, y, 4.6), (1.9, 2.4, 9.2), 'White wall')
        m.box((x, y, .7), (2.5, 3.0, 1.4), 'Pavers')
        m.box((x, y, 9.4), (2.5, 3.0, .4), 'Concrete')
        for k in range(6):
            m.box((x, y - 1.22, 2.3 + k * 1.05), (1.2, .06, .5), 'Sign green')
    m.box(((a + b) / 2, y, 7.6), (b - a, 1.5, 1.9), 'White wall')
    m.box(((a + b) / 2, y, 8.75), (b - a, 2.0, .4), 'Concrete')
    m.box(((a + b) / 2, y - .78, 7.6), (b - a - 2.2, .06, 1.6), 'Sign green')
    text('GERBANG SENAYAN', ((a + b) / 2, y - .84, 7.6), 1.25, 'Sign white')
    m.box(((a + b) / 2, y - 6, .6), (2.4, 3.4, 1.2), 'Concrete')
    m.box(((a + b) / 2, y - 6, 2.2), (2.2, 3.0, 2.0), 'Car glass')
    m.box(((a + b) / 2, y - 6, 3.3), (3.2, 4.2, .25), 'White wall')
    for x0, x1 in ((a - 95, a - 1.2), (b + 1.2, b + 120)):
        m.box(((x0 + x1) / 2, y, .45), (x1 - x0, .35, .6), 'Concrete')
        for z in (1.0, 2.5):
            m.box(((x0 + x1) / 2, y, z), (x1 - x0, .05, .07), 'Dark steel')
        x = x0
        while x < x1:
            m.box((x, y, 1.75), (.035, .035, 2.1), 'Dark steel')
            x += .32 if abs(x) < 60 else 1.2
        x = x0
        while x < x1:
            m.box((x, y, 1.5), (.45, .45, 2.8), 'White wall')
            x += 8
    # 764 m away in reality. Drawn at 55 % of the distance and of the size, which looks the same.
    k = .55
    c = Vector((154 * k, 764 * k))
    ring = lambda r, z: [(c.x + r * 1.08 * k * math.cos(t), c.y + r * k * math.sin(t), z * k) for t in (2 * math.pi * i / 72 for i in range(72))]
    m.grid([ring(138, 0), ring(146, 22), ring(152, 34)], lambda i, j: 'Concrete' if (j % 3 or i) else 'Dark steel', close=True, smooth=False)
    m.grid([ring(152, 40), ring(158, 47), ring(150, 55), ring(96, 58)], lambda i, j: 'White wall' if i < 2 else 'Steel', close=True)
    for i in range(72):
        p, q = ring(150, 33)[i], ring(156, 42)[i]
        m.tube([p, q], .35, 'Steel', 6)
    m.object('Landmark', g['root'], weld=False)


def simatupang(g):
    """The elevated toll road between the two carriageways, and the railway that curves over it."""
    m = Mesh()
    middle = lambda x, y: g['mx0'] + 2 < x < g['mx1'] - 2
    for y in (18.5, 33.5):
        deck(m, [(-420, y), (420, y)], 14.0, 8.4, 1.7, 32, middle)
    deck(m, [(-420, -14), (-287, -8), (-158, -5), (-127, 0), (-103, 7), (-81, 17), (-61, 30), (-42, 45), (-28, 63), (-18, 82), (-10, 105), (-4, 129), (1, 152), (4, 177), (13, 299)][5:], 9.4, 16.5, 2.0, 28,
         lambda x, y: g['f1'] - 17 < y < g['f1'] + 1 or y < 28)
    m.object('Landmark', g['root'], weld=False)


def pancoran(g):
    """The flyover, the toll road, and between them the airman on his curved column."""
    from human import dress
    from common import empty
    import numpy
    m = Mesh()
    middle = lambda x, y: g['mx0'] + 1 < x < g['mx1'] - 1
    deck(m, [(-420, 25), (-178, 23), (-117, 18), (-68, 15), (-6, 18), (34, 22), (100, 36), (200, 62), (420, 118)], 8.4, 7.2, 1.4, 30, middle)
    deck(m, [(-420, 60), (-212, 53), (-115, 39), (-70, 36), (0, 38), (101, 52), (191, 71), (420, 138)], 17.0, 6.6, 1.5, 32, middle)
    x, y = 4.0, 51.0
    m.box((x, y, .35), (9, 9, .7), 'Concrete')
    m.box((x, y, .9), (7, 7, .5), 'Pavers')
    line = [(0, 1.0, 1.7), (-.8, 5, 1.6), (-1.4, 9, 1.5), (-1.5, 13, 1.4), (-1.0, 16.6, 1.3), (.2, 19.4, 1.2), (1.9, 21.2, 1.15), (2.2, 21.5, .5)]
    rows = []
    for i, (dx, z, r) in enumerate(line):
        a, b = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
        up = Vector((b[0] - a[0], 0, b[1] - a[1])).normalized()
        out = Vector((up.z, 0, -up.x))
        rows.append([Vector((x + dx, y, z)) + out * r * math.copysign(abs(math.cos(t)) ** .35, math.cos(t)) + Vector((0, r * 1.15 * math.copysign(abs(math.sin(t)) ** .35, math.sin(t)), 0)) for t in (2 * math.pi * k / 24 for k in range(24))])
    m.grid(rows, 'Bridge', close=True, uv=lambda i, j: (i * .1, j * 1.3))
    m.face(rows[-1], 'Bridge')
    m.object('Landmark', g['root'], weld=False)
    metal = 'Bronze'
    spec = dict(root=(0, 0, 0), lean=16, yaw=0, nod=-14, curl={'L': 10, 'R': 6},
                hands={'R': ((-.30, -.72, 1.72), (-1, 0, -.6), (-.1, -1, .25), (0, 0, -1)), 'L': ((.46, .46, 1.02), (.6, 1, 0), (.3, .8, -.6), (0, -1, 0))},
                feet={'L': ((.12, -.42, .12), (0, -1, 0), (.05, -1, 0)), 'R': ((-.14, .50, .26), (0, -1, 0), (-.05, -1, -.6))})
    o, head, turn = dress('male', spec, dict(top=metal, bottom=metal, shoes=metal, skin=metal, hair=metal), 'Statue', 6000)
    for i in range(len(o.data.materials)):
        o.data.materials[i] = g['material'](metal)
    figure = empty('Airman', (x + 1.7, y, 21.1), g['root'])
    figure.scale = (4.6, 4.6, 4.6)
    figure.rotation_euler.z = math.radians(68)
    o.parent = figure


def harmoni(g):
    """The bus station over the canal and railings on the walls of the canal."""
    m, water = Mesh(), g['WATER']
    for x0, y0, x1, y1 in water:
        for a, b in (((x0, y0), (x1, y0)), ((x0, y1), (x1, y1)), ((x0, y0), (x0, y1)), ((x1, y0), (x1, y1))):
            a, b = Vector(a), Vector(b)
            l = (b - a).length
            t = (b - a) / l
            for z in (.95, 1.35):
                m.tube([(*a, z), (*b, z)], .035, 'Steel', 6)
            for k in range(int(l / 2.5) + 1):
                p = a + t * k * 2.5
                if abs(p.x) < 110 and p.y < 170:
                    m.box((*p, .95), (.07, .07, .9), 'Steel')
    # the bus station stands on beams above the canal beside the street ahead
    x0, x1, y0, y1 = -20.6, -7.4, g['f1'] + 12, g['f1'] + 66
    cx, cy, w, l = (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0
    m.box((cx, cy, .75), (w, l, .5), 'Bridge')
    m.box((cx, y0 - .02, .92), (w, .1, .16), 'Road paint yellow')
    for x in (x0 + .5, x1 - .5):
        m.box((x, cy, 2.05), (.06, l, 1.7), 'Car glass')
        m.box((x, cy, 1.1), (.1, l, .2), 'Steel')
        m.box((x, cy, 3.0), (.1, l, .2), 'Steel')
        y = y0
        while y <= y1 + .1:
            m.tube([(x, y, 1.0), (x, y, 4.3)], .11, 'Steel', 10)
            y += 6
    # a vaulted roof with an orange edge
    vault = lambda y, up=0.: [(cx + (w / 2 + .9) * math.cos(t), y, 4.2 + up + 1.9 * math.sin(t)) for t in (math.pi * k / 14 for k in range(15))]
    m.grid([vault(y0 - 1.5), vault(y1 + 1.5)], 'White wall', flip=True)
    m.grid([vault(y0 - 1.5, -.12), vault(y1 + 1.5, -.12)], 'Steel')
    for y in (y0 - 1.55, y1 + 1.55):
        m.tube(vault(y), .16, 'Paint Bus', 8)
    m.box((cx, y0 - .6, 3.75), (w * .72, .12, .9), 'Sign green')
    g['text']('HARMONI', (cx, y0 - .68, 3.75), .72, 'Sign white')
    m.object('Landmark', g['root'], weld=False)


LANDMARKS = dict(thamrin=thamrin, senayan=senayan, simatupang=simatupang, pancoran=pancoran, harmoni=harmoni)
