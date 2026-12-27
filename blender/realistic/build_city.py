"""One of the five Jakarta junctions of junctions.py, from open map data. Player looks along +Y.
Building footprints are real and the streets follow the real axes; heights that the map lacks are estimated.
usage: build_city.py thamrin|senayan|simatupang|pancoran|harmoni"""
import sys, os, json, math, random
sys.path.insert(0, os.path.dirname(__file__))
from common import *
from mathutils.geometry import tessellate_polygon

from junctions import JUNCTIONS

KEY = sys.argv[-1]
J = JUNCTIONS[KEY]
random.seed(J['seed'])
bpy.ops.wm.read_factory_settings(use_empty=True)
DATA = json.loads((HERE / J['map']).read_text())
ANG = math.radians(J.get('angle', 0))
LANE = J.get('lane', (0, 0))     # map position of the convoy lane
MIDDLE_KIND = J['middle']


def tr(p):
    x, y = p[0] - LANE[0], p[1] - LANE[1]
    return (x * math.cos(ANG) - y * math.sin(ANG), x * math.sin(ANG) + y * math.cos(ANG))


SL = J['drift']          # how far the street ahead drifts to the right per metre
HALF = J['half']         # half width of a carriageway
FAR = J['far_axis']      # far carriageway axis
f1 = FAR + HALF          # far kerb
XL, XR = J['near']
FL, FR = J['far']
FC = (FL + FR) / 2
SHIFT = f1 - 39.35       # everything ahead was first laid out for Thamrin
left = lambda y: XL if y < HALF + 1 else FL + (SL * (y - 20) if y > 20 else 0)
right = lambda y: XR if y < HALF + 1 else FR + (SL * (y - 20) if y > 20 else 0)
# At Harmoni a canal and a second street lie to the left of the street ahead.
CANAL = MIDDLE_KIND == 'canal'
edge = (lambda y: -36.0) if CANAL else left
mx0, mx1 = min(XL, FL) - 5, max(XR, FR) + 5      # the open middle of the junction
WATER = [(-420, HALF + 5.5, mx0 - 3, FAR - HALF - 3), (mx1 + 3, HALF + 5.5, 420, FAR - HALF - 3), (-20, f1 + 7, -8, 330)] if CANAL else []

root = empty('City')
ground = Mesh()
W = 420


def flat(m, poly, z, mat, scale, holes=()):
    tris = tessellate_polygon([[Vector((*p, 0)) for p in poly]])
    for t in tris:
        q = [poly[i] for i in t]
        a = (q[1][0] - q[0][0]) * (q[2][1] - q[0][1]) - (q[1][1] - q[0][1]) * (q[2][0] - q[0][0])
        if a < 0:
            q.reverse()
        m.face([(x, y, z) for x, y in q], mat, [(x / scale, y / scale) for x, y in q])


def rect(m, x0, y0, x1, y1, z, mat, scale=1.0):
    m.face([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], mat, [(x0 / scale, y0 / scale), (x1 / scale, y0 / scale), (x1 / scale, y1 / scale), (x0 / scale, y1 / scale)])


# asphalt, in tiles so vertex lighting and culling behave
cuts = lambda n, lo, first, second: sorted({lo + 70 * i for i in range(n)} | {w[first] for w in WATER} | {w[second] for w in WATER})
xs, ys = cuts(13, -420, 0, 2), cuts(8, -90, 1, 3)
for x0, x1 in zip(xs, xs[1:]):
    for y0, y1 in zip(ys, ys[1:]):
        if not any(w[0] <= x0 and x1 <= w[2] and w[1] <= y0 and y1 <= w[3] for w in WATER):
            rect(ground, x0, y0, x1, y1, 0, 'Asphalt', 5.0)
for x0, y0, x1, y1 in WATER:
    rect(ground, x0, y0, x1, y1, -1.5, 'Water', 6.0)
    ring_ = [(x0, y0), (x0, y1), (x1, y1), (x1, y0)]
    for a, b in zip(ring_, ring_[1:] + ring_[:1]):
        l = math.dist(a, b)
        ground.face([(*a, -1.5), (*b, -1.5), (*b, .5), (*a, .5)], 'Concrete', [(0, 0), (l / 4, 0), (l / 4, .5), (0, .5)])
        ground.face([(*a, .5), (*b, .5), (*b, 0), (*a, 0)], 'Concrete', [(0, 0), (l / 4, 0), (l / 4, .12), (0, .12)])


contact_ = Mesh()        # dirt and shade where things meet the ground
litter = Mesh()
dice = random.Random(J['seed'] + 1)    # its own dice, so the trees and people stay where they were


def skirt(a, b, side, width, alpha, z):
    """Dark strip along the line a-b that fades out over width metres."""
    side = Vector(side) * width
    a, b = Vector(a), Vector(b)
    q = [(*a, z), (*b, z), (*(b + side), z), (*(a + side), z)]
    d = (q[1][0] - q[0][0]) * (q[2][1] - q[0][1]) - (q[1][1] - q[0][1]) * (q[2][0] - q[0][0])
    t = [(1, 1, 1, alpha), (1, 1, 1, alpha), (1, 1, 1, 0), (1, 1, 1, 0)]
    contact_.face(q if d > 0 else q[::-1], 'Contact', tint=t if d > 0 else t[::-1])


def drop_litter(x, y, z):
    """Dry leaves, scraps of paper and plastic."""
    size = dice.uniform(.03, .09)
    c = dice.choice(((.42, .24, .09), (.30, .17, .07), (.50, .33, .12), (1, 1, .95), (.9, .9, .85), (.75, .12, .08), (.12, .3, .65)))
    a, tip = dice.uniform(0, 6.3), dice.uniform(0, .02)
    p = [(x + size * k * math.cos(a + t), y + size * k * math.sin(a + t), z + .012 + (tip if i % 2 else 0)) for i, (t, k) in enumerate(((0, 1), (1.4, .6), (3.14, 1), (4.5, .55)))]
    litter.face(p, 'Litter', tint=[(*c, 1)] * 4)


def arc(cx, cy, r, a0, a1, n=8):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def curb(m, line, z=.17):
    """Black and white Jakarta kerb stones along an open polyline (road on the left of travel)."""
    d = 0
    for a, b in zip(line, line[1:]):
        a, b = Vector(a), Vector(b)
        l = (b - a).length
        if l < 1e-3:
            continue
        near = min(abs(a.y), abs(b.y)) < 60 and min(abs(a.x), abs(b.x)) < 90
        n = max(1, round(l / (1.0 if near else 8.0)))
        t = (b - a) / l
        w = Vector((t.y, -t.x)) * .22
        if near:
            skirt(a, b, (-t.y, t.x), .75, .62, .016)
            for _ in range(int(l * dice.uniform(.4, 1.5))):
                at = a + t * dice.uniform(0, l) - w / .22 * abs(dice.gauss(0, .35))
                drop_litter(*at, 0)
        for i in range(n):
            p, q = a + t * l * i / n, a + t * l * (i + 1) / n
            mat = 'Curb black' if int(d) % 2 else 'Curb white'
            if not near:
                mat = 'Concrete'
            m.face([(*p, 0), (*q, 0), (*(q + w * .18), z), (*(p + w * .18), z)][::-1], mat)
            m.face([(*(p + w * .18), z), (*(q + w * .18), z), (*(q + w), z), (*(p + w), z)][::-1], mat)
            d += 1


def guide(line, inset, width):
    """Yellow guiding tiles for blind people, along the kerb."""
    P = [Vector(p) for p in line]
    P = [p for i, p in enumerate(P) if i == 0 or (p - P[i - 1]).length > 1e-3]
    out = []
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        n = Vector((t.y, -t.x))
        out.append((p + n * inset, p + n * (inset + width)))
    for (a, b), (c, d) in zip(out, out[1:]):
        ground.face([(*a, .171), (*c, .171), (*d, .171), (*b, .171)][::-1], 'Tactile')


def block(line, back, strip):
    """line: kerb polyline. back: polygon points closing the block."""
    curb(ground, line)
    flat(ground, line + back, .165, 'Pavers', 2.4)
    flat(ground, strip, .18, 'Grass', 3.0)
    guide(line, 1.55, .42)


R = 7.0
n0 = -HALF
yN = -46
# near left, near right, far left, far right
xl, xr = left(0), right(0)
block([(-W, n0)] + [(xl - R, n0)] + arc(xl - R, n0 - R, R, 90, 0)[1:] + [(xl, yN)], [(-W, yN)], [(-W, n0 - 9), (xl - 9, n0 - 9), (xl - 9, yN), (-W, yN)])
block([(xr, yN)] + arc(xr + R, n0 - R, R, 180, 90) + [(W, n0)], [(W, yN)], [(xr + 9, n0 - 9), (W, n0 - 9), (W, yN), (xr + 9, yN)])
fl = [(edge(330), 330), (edge(f1 + R), f1 + R)] + arc(edge(f1) - R, f1 + R, R, 0, -90)[1:] + [(-W, f1)]
block(fl, [(-W, 330)], [(-W, f1 + 9), (edge(f1) - 9, f1 + 9), (edge(330) - 9, 330), (-W, 330)])
fr = [(W, f1)] + arc(right(f1) + R, f1 + R, R, 270, 180) + [(right(330), 330)]
block(fr, [(W, 330)], [(right(f1) + 9, f1 + 9), (W, f1 + 9), (W, 330), (right(330) + 9, 330)])

# planted middle, busway lanes on both sides
MY0, MY1 = HALF + 4.05, FAR - HALF - 4.05
for s, x in ((-1, mx0), (1, mx1)) if MIDDLE_KIND == 'garden' else ():
    y0, y1 = MY0, MY1
    nose = arc(x, (y0 + y1) / 2, (y1 - y0) / 2, 90, -90) if s < 0 else arc(x, (y0 + y1) / 2, (y1 - y0) / 2, 270, 90)
    line = [(-W, y1)] + nose + [(-W, y0)] if s < 0 else [(W, y0)] + nose + [(W, y1)]
    curb(ground, line)
    flat(ground, line, .165, 'Concrete', 3.0)
    a, b = sorted((x + s * 1.5, s * W))
    rect(ground, a, y0 + 1, b, y1 - 1, .30, 'Grass', 3.0)
    curb(ground, [(b, y1 - 1), (a, y1 - 1), (a, y0 + 1), (b, y0 + 1)] if s < 0 else [(a, y1 - 1), (a, y0 + 1), (b, y0 + 1), (b, y1 - 1)][0:0] or [(a, y0 + 1), (b, y0 + 1)], .30)
    # busway separators
    for yy in (HALF + .1, FAR - HALF - .1):
        k = x + s * 6
        while abs(k) < 150:
            ground.box((k, yy, .11), (1.6, .3, .22), 'Curb white' if int(k / 2.4) % 2 else 'Road paint yellow')
            k += s * 2.4
# Kebon Sirih median on the far side
for a, b in ((f1 + 4, 300),) if not CANAL else ():
    c = lambda y: FC + SL * (y - 20)
    curb(ground, [(c(a) + .8, b * 0 + a), (c(b) + .8, b)])
    curb(ground, [(c(b) - .8, b), (c(a) - .8, a), (c(a) + .8, a)])
    flat(ground, [(c(a) - .8, a), (c(a) + .8, a), (c(b) + .8, b), (c(b) - .8, b)], .165, 'Concrete', 3.0)
curb(ground, [(5.6, yN), (5.6, -17), (4.4, -17), (4.4, yN)])
rect(ground, 4.4, yN, 5.6, -17, .165, 'Concrete', 3)

paint = Mesh()
P = .012


def dash(x0, y0, x1, y1, w, mat='Road paint'):
    a, b = Vector((x0, y0)), Vector((x1, y1))
    t = (b - a).normalized()
    s = Vector((-t.y, t.x)) * w / 2
    paint.face([(*(a - s), P), (*(b - s), P), (*(b + s), P), (*(a + s), P)], mat)


for axis in (0, FAR):
    for k in (-1, 0, 1):
        y = axis + k * 4.1
        x = -200
        while x < 200:
            if not (mx0 - 3 < x < mx1 + 3):
                dash(x, y, x + 3, y, .13)
            x += 8
    for e in (-HALF + .35, HALF - .35):
        for a, b in ((-W, mx0 - 4), (mx1 + 4, W)):
            dash(a, axis + e, b, axis + e, .13)
# zebra crossings, stop lines, motorcycle waiting box
for i in range(15):
    x = xl + .9 + i * 1.33
    rect(paint, x, n0 - 3.2, x + .62, n0 - .2, P, 'Road paint')
    x = left(f1) + .9 + i * 1.33
    if x < right(f1) - 1:
        rect(paint, x, f1 + .4, x + .62, f1 + 3.4, P, 'Road paint')
for xx in (mx0 - 3.6, mx1 + .8):
    for axis in (0, FAR):
        for i in range(12):
            y = axis - HALF + .7 + i * 1.33
            rect(paint, xx, y, xx + 2.8, y + .62, P, 'Road paint')
dash(xl + .3, n0 - 3.9, 4.3, n0 - 3.9, .32)
rect(paint, xl + .3, n0 - 13, 4.3, n0 - 4.15, .008, 'Zebra red', 5.0)
dash(xl + .3, n0 - 13.2, 4.3, n0 - 13.2, .2)
for y0, y1 in ((-46, -22),):
    dash(-.4, y0, -.4, y1, .13)
    dash(10.2, y0, 10.2, -12, .13)
y = f1 + 6
while y < 260:
    for x in (FC - 4.8, FC + 5) if not CANAL else (FC - 2.4, FC + 2.4, -29):
        dash(x + SL * (y - 20), y, x + SL * (y - 17), y + 3, .13)
    y += 8
# motorcycle pictogram in the waiting box
def ring(cx, cy, r, w):
    n = 20
    for i in range(n):
        a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        paint.face([(cx + (r) * math.cos(a), cy + r * math.sin(a), P + .004), (cx + (r + w) * math.cos(a), cy + (r + w) * math.sin(a), P + .004),
                    (cx + (r + w) * math.cos(b), cy + (r + w) * math.sin(b), P + .004), (cx + r * math.cos(b), cy + r * math.sin(b), P + .004)], 'Road paint')

for _ in range(160):
    drop_litter(dice.uniform(-26, 26), dice.uniform(-HALF - 4, f1 + 4), 0)
# manholes and patches break up the asphalt
for x, y in ((-3, 1.2), (6.5, -5.5), (2.2, 27), (-14, 5), (24, -3)):
    ground.lathe((x, y, 0), (0, 0, 1), [(.0, .42), (.012, .40), (.012, .0)], 'Dark steel', 20, False)

road = ground.object('Ground', root, weld=False)
paint.object('Paint', root, weld=False)

# ---------------------------------------------------------------- buildings
# metres covered by one texture tile (width, height)
TILE = {'Facade GlassGrid': (24, 38), 'Facade GlassTiles': (48, 46), 'Facade GlassBands': (24, 30), 'Facade StoneOffice': (22, 22.5), 'Facade CreamFins': (46, 45),
        'Facade DarkGlass': (30, 30), 'Facade GreyTower': (38, 45), 'Facade ConcreteGrid': (40, 45)}
TALL = ['Facade GlassGrid', 'Facade GlassBands', 'Facade CreamFins', 'Facade GlassTiles', 'Facade ConcreteGrid', 'Facade DarkGlass']
MIDDLE = ['Facade StoneOffice', 'Facade ConcreteGrid', 'Facade GlassBands', 'Facade GreyTower', 'Facade CreamFins']
# published roof heights for landmarks the map has no height for: map position -> metres
KNOWN = [] if KEY != 'thamrin' else [((-95, 51), 72), ((-91, -112), 84), ((-96, -53), 46), ((-146, 129), 91), ((114, 171), 95), ((204, 177), 95), ((-263, 106), 99)]
bld = Mesh()
count = 0


def shade(poly):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(poly, poly[1:] + poly[:1])) / 2


def walls(poly, z0, z1, mat, u0=0.0):
    tw, th = TILE.get(mat, (4, 4))
    u = u0
    for a, b in zip(poly, poly[1:] + poly[:1]):
        l = math.dist(a, b)
        if l < .05:
            continue
        # whole number of bays per wall keeps the windows from being cut at corners
        bays = max(1, round(l / tw * 8)) / 8 if mat in TILE else l / tw
        bld.face([(*a, z0), (*b, z0), (*b, z1), (*a, z1)], mat, [(u, z0 / th), (u + bays, z0 / th), (u + bays, z1 / th), (u, z1 / th)])


def scaled(poly, k):
    cx, cy = sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly)
    return [(cx + (x - cx) * k, cy + (y - cy) * k) for x, y in poly]


def cap(poly, z, mat):
    flat(bld, poly, z, mat, 4)


def shopfront(a, t, n, l):
    """Roller shutters, a sloping awning and a name board without a name."""
    at = lambda u, out, z: (a[0] + t[0] * u + n[0] * out, a[1] + t[1] * u + n[1] * out, z)
    bays = max(2, int(l // 3.6))
    for i in range(bays):
        u0, u1 = l * i / bays + .2, l * (i + 1) / bays - .2
        inside_ = dice.random() < .45
        bld.face([at(u0, .05, .15), at(u1, .05, .15), at(u1, .05, 2.6), at(u0, .05, 2.6)], 'Interior' if inside_ else 'Shutter')
        if not inside_:
            for k in range(1, 12):
                z = .15 + k * .2
                bld.face([at(u0, .06, z), at(u1, .06, z), at(u1, .08, z + .03), at(u0, .08, z + .03)], 'Steel')
        if dice.random() < .8:
            mat = dice.choice(('Awning', 'Awning blue', 'Roof', 'Awning'))
            bld.face([at(u0, 1.5, 2.45), at(u1, 1.5, 2.45), at(u1, .05, 3.0), at(u0, .05, 3.0)], mat)
            bld.face([at(u0, 1.5, 2.45), at(u1, 1.5, 2.45), at(u1, .05, 3.0), at(u0, .05, 3.0)][::-1], mat)
            bld.face([at(u0, 1.5, 2.25), at(u1, 1.5, 2.25), at(u1, 1.5, 2.45), at(u0, 1.5, 2.45)], mat)
        board = dice.choice(('Paint Bus', 'Sign green', 'Paint Beige', 'Paint Taxi', 'Paint Red'))
        bld.face([at(u0, .12, 3.1), at(u1, .12, 3.1), at(u1, .12, 3.85), at(u0, .12, 3.85)], board)


footprints = []
for b in DATA['buildings']:
    poly = [tr(p) for p in b['pts']]
    if shade(poly) < 0:
        poly.reverse()
    area = shade(poly)
    cx, cy = sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly)
    dist = math.hypot(cx, cy)
    if area < 30 or cy < -12 or dist > 420 or (dist > 260 and area < 350):
        continue
    if any(-HALF - 5 < y < f1 + 5 for _, y in poly) or any(edge(y) - 5 < x < right(y) + 5 for x, y in poly):
        continue
    mapc = (sum(p[0] for p in b['pts']) / len(poly), sum(p[1] for p in b['pts']) / len(poly))
    h = b['h']
    for (kx, ky), kh in KNOWN:
        if math.dist(mapc, (kx, ky)) < 14 and area > 300:
            h = kh
    rnd = random.random()
    if not h:
        h = 4 + 3 * rnd if area < 160 else 7 + 8 * rnd if area < 450 else 16 + 26 * rnd if area < 1100 else 30 + 45 * rnd
        h = max(h * J['estimate'], 3.6)
    footprints.append((poly, cx, cy, h))
    count += 1
    if dist < 200:
        for a, c in zip(poly, poly[1:] + poly[:1]):
            l = math.dist(a, c)
            if l > .3:
                skirt(a, c, ((c[1] - a[1]) / l, -(c[0] - a[0]) / l), 1.6, .7, .19)
    if h < 9:
        walls(poly, .1, h, dice.choice(('White wall', 'White wall', 'Cream wall', 'Green wall', 'Ochre wall')))
        k = scaled(poly, 1.06)
        ridge = scaled(poly, .25)
        if len(poly) <= 6:
            for i in range(len(poly)):
                j = (i + 1) % len(poly)
                bld.face([(*k[i], h - .1), (*k[j], h - .1), (*ridge[j], h + 1.9), (*ridge[i], h + 1.9)], 'Roof tile', [(0, 0), (math.dist(k[i], k[j]) / 2.4, 0), (math.dist(k[i], k[j]) / 2.4 * .7, 1.6), (math.dist(k[i], k[j]) / 2.4 * .3, 1.6)])
            cap(ridge, h + 1.9, 'Roof tile')
        else:
            cap(poly, h, 'Roof')
        # simple windows
        for a, c in zip(poly, poly[1:] + poly[:1]):
            l = math.dist(a, c)
            if l < 4 or dist > 170:
                continue
            t = ((c[0] - a[0]) / l, (c[1] - a[1]) / l)
            n = (t[1], -t[0])
            shop = l > 7 and h > 5 and n[1] < .3      # shops open towards the player's side
            if shop:
                shopfront(a, t, n, l)
            for s in range(int(l // 3)):
                q = (s + .5) * l / (l // 3)
                for zz in (1.0, 4.0):
                    if zz + 1.6 > h or shop and zz < 2:
                        continue
                    pt = lambda o, z: (a[0] + t[0] * (q + o) + n[0] * .04, a[1] + t[1] * (q + o) + n[1] * .04, z)
                    bld.face([pt(-.7, zz), pt(.7, zz), pt(.7, zz + 1.4), pt(-.7, zz + 1.4)], 'Car glass')
        continue
    mat = random.choice(TALL if h > 40 else MIDDLE)
    if h > 40:
        # lobby, podium line, tower, crown
        walls(scaled(poly, .97), .1, 6.2, 'Facade DarkGlass')
        walls(scaled(poly, 1.02), 6.2, 7.6, 'Concrete')
        cap(scaled(poly, 1.02), 7.6, 'Concrete')
        walls(poly, 7.6, h, mat)
        walls(scaled(poly, 1.01), h, h + 1.6, 'White wall')
        cap(scaled(poly, 1.01), h + 1.6, 'Roof')
        crown = scaled(poly, .6)
        walls(crown, h + 1.6, h + 6.5, 'Concrete')
        cap(crown, h + 6.5, 'Roof')
    else:
        walls(poly, .1, 4.4, 'Facade DarkGlass')
        walls(scaled(poly, 1.015), 4.4, 5.2, 'White wall')
        walls(poly, 5.2, h, mat)
        walls(scaled(poly, 1.01), h, h + 1.1, 'White wall')
        cap(poly, h + .6, 'Roof')
        for _ in range(3):
            q = scaled(poly, .5)[random.randrange(len(poly))]
            bld.box((q[0], q[1], h + 1.5), (3, 2.4, 2), 'Steel')
bld.object('Buildings', root, weld=False)

# hazy skyline beyond the data, so streets do not end in the void
sky = Mesh()
bld2, bld = bld, sky
for i in range(80):
    a = math.radians(random.uniform(-70, 70))
    d = random.uniform(430, 640)
    x, y = math.sin(a) * d, math.cos(a) * d
    w, l, h = random.uniform(22, 46), random.uniform(22, 40), random.choice([28, 40, 60, 85, 110, 150, 190]) * random.uniform(.8, 1.15)
    if abs(x - SL * y - FC) < 45:
        x += 90 if x > SL * y else -90
    q = [(x - w / 2, y - l / 2), (x + w / 2, y - l / 2), (x + w / 2, y + l / 2), (x - w / 2, y + l / 2)]
    walls(q, 0, h, random.choice(TALL))
    cap(q, h, 'Roof')
sky.object('Skyline', root, weld=False)

# ---------------------------------------------------------------- street furniture
fur = Mesh()


def inside(x, y, m=2.5):
    for poly, cx, cy, h in footprints:
        if math.hypot(cx - x, cy - y) > 120:
            continue
        c = False
        for a, b in zip(poly, poly[1:] + poly[:1]):
            if (a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]:
                c = not c
        if c or min(math.dist((x, y), p) for p in poly) < m:
            return True
    return False


spawn_n = 0


def spawn(model, x, y, z=0., deg=0., s=1.):
    """An empty that build_street.gd and the preview renderer replace with a model."""
    global spawn_n
    spawn_n += 1
    o = empty(f'Spawn_{model}_{spawn_n:03d}', (x, y, z), root)
    o.rotation_euler.z = math.radians(deg)
    o.scale = (s, s, s)


def lamp(x, y, dx, dy):
    fur.tube([(x, y, .1), (x, y, .9), (x, y, 1.0), (x, y, 9.2)], [.15, .15, .085, .055], 'Steel', 10)
    for s in (1, -1) if (dx, dy) == (0, 0) else (1,):
        ax, ay = (0, s) if (dx, dy) == (0, 0) else (dx, dy)
        fur.tube([(x, y, 9.0), (x + ax * .5, y + ay * .5, 9.55), (x + ax * 2.2, y + ay * 2.2, 9.8)], .04, 'Steel', 8)
        fur.box((x + ax * 2.4, y + ay * 2.4, 9.8), (.32 + abs(ax) * .5, .32 + abs(ay) * .5, .09), 'Dark steel')
        fur.box((x + ax * 2.4, y + ay * 2.4, 9.745), (.24 + abs(ax) * .4, .24 + abs(ay) * .4, .03), 'Lamp glass')


def signal(x, y, facing, arm=0.0, h=5.6):
    """facing: -1 lamps look toward -Y."""
    fur.tube([(x, y, .1), (x, y, h)], .08, 'Dark steel', 10)
    heads = [(x, 2.6)]
    if arm:
        fur.tube([(x, y, h - .1), (x + arm, y, h + .25)], .06, 'Dark steel', 10)
        heads.append((x + arm * .95, h - .25))
    for hx, hz in heads:
        fur.box((hx, y + facing * .16, hz + .5), (.36, .2, 1.05), 'Black plastic')
        for i, c in enumerate(('Signal off', 'Signal off', 'Signal red')):
            z = hz + .18 + i * .32
            fur.lathe((hx, y + facing * .262, z), (0, facing, 0), [(0, .115), (.03, .085), (.035, 0)], c, 14)
            rows = [[(hx + r * math.cos(a), y + facing * (.262 + d), z + r * math.sin(a)) for a in (math.pi * k / 8 for k in range(9))] for r, d in ((.13, 0), (.13, .16))]
            fur.grid(rows, 'Black plastic')
            fur.grid(rows, 'Black plastic', flip=True)


signal(xl - 1.1, n0 - 2.2, -1)
signal(left(f1) - 1.3, f1 + 1.2, -1, 5.2, 6.2)
if MIDDLE_KIND == 'garden':
    signal(mx1 + .5, HALF + 5.65, -1, 0)
    signal(mx0 - .3, FAR - HALF - 5.65, -1, 0)
signal(right(f1) + 1.4, f1 + 1.2, -1, -5.0, 6.2)

x = -190
while x <= 190:
    if x < mx0 - 5 or x > mx1 + 5:
        lamp(x, (MY0 + MY1) / 2 if MIDDLE_KIND == 'garden' else HALF + 1.2, *((0, 0) if MIDDLE_KIND == 'garden' else (0, -1)))
    x += 32
for y in range(round(56 + SHIFT), 240, 30):
    lamp(left(y) - .9, y, 1, 0)
    lamp(right(y) + .9, y + 12, -1, 0)
lamp(xl - 1, -24, 1, 0)
lamp(xr + 1, -30, -1, 0)

# bollards round the corners
for poly in (arc(xl - R, n0 - R, R + .0, 85, 5, 6), arc(xr + R, n0 - R, R, 175, 95, 6), arc(edge(f1) - R, f1 + R, R, -85, -5, 6), arc(right(f1) + R, f1 + R, R, 265, 185, 6)):
    c = poly[len(poly) // 2]
    for x, y in poly:
        s = .9
        cx = x + (s if x > 5 else -s) * .5
        cy = y + (s if y > 15 else -s) * .5
        fur.lathe((cx, cy, .16), (0, 0, 1), [(0, .11), (.62, .10), (.66, .12), (.74, .11), (.80, .05), (.81, 0)], 'Concrete', 12)

# overhead direction sign over the far carriageway, text only
def text(body, loc, size, mat, rot=(math.pi / 2, 0, 0)):
    cu = bpy.data.curves.new('t', 'FONT')
    cu.body, cu.size, cu.align_x, cu.align_y, cu.resolution_u = body, size, 'CENTER', 'CENTER', 2
    o = link(bpy.data.objects.new('t', cu))
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    me.materials.clear()
    me.materials.append(material(mat))
    q = link(bpy.data.objects.new('Text_' + body[:8].strip().replace(' ', ''), me))
    q.location, q.rotation_euler, q.parent = loc, rot, root
    if not me.uv_layers:
        me.uv_layers.new(name='UVMap')


def direction_sign():
    sx, sy = left(f1 + 16) - 1.2, f1 + 16
    fur.tube([(sx, sy, .1), (sx, sy, 7.4)], .16, 'Steel', 12)
    fur.tube([(sx, sy, 7.2), (sx + 8.2, sy, 7.2)], .09, 'Steel', 10)
    fur.tube([(sx, sy, 6.2), (sx + 8.2, sy, 6.2)], .07, 'Steel', 10)
    fur.box((sx + 5.3, sy - .15, 6.7), (5.6, .06, 2.5), 'Sign white')
    fur.box((sx + 5.3, sy - .16, 6.7), (5.44, .07, 2.34), 'Sign green')
    text(J['ahead'][0], (sx + 5.3, sy - .21, 7.25), .72, 'Sign white')
    text(J['ahead'][1], (sx + 5.3, sy - .21, 6.2), .56, 'Sign white')


if KEY != 'senayan':     # the gate says it there
    direction_sign()
for bx_, by_, lines in ((xl - 1.9, n0 - 1.2, J['road']),):
    fur.tube([(bx_, by_, .1), (bx_, by_, 3.3)], .035, 'Steel', 8)
    fur.box((bx_ - .75, by_, 3.1), (1.7, .04, .34), 'Sign green')
    text(lines, (bx_ - .75, by_ - .03, 3.1), .2, 'Sign white')

def open_view(x, y):
    """No trees where a landmark must be seen."""
    return KEY == 'senayan' and -1 < (x - right(f1)) and x < 6 + y * .33 or KEY == 'pancoran' and abs(x) < 26 and y < 130 or KEY == 'harmoni' and right(f1) - 2 < x < 46 and y < 120 and int(x + y) % 5


# ---------------------------------------------------------------- power line, food carts
wires = Mesh()


def pole(x, y, along):
    """Concrete pole with crossarm and insulators. Returns where the wires hang."""
    along = Vector(along).normalized()
    out = Vector((-along.y, along.x))
    fur.tube([(x, y, .1), (x, y, 9.4)], [.17, .11], 'Concrete', 10)
    fur.tube([(x - out.x * 1.0, y - out.y * 1.0, 8.9), (x + out.x * 1.0, y + out.y * 1.0, 8.9)], .055, 'Dark steel', 6)
    hang = []
    for k in (-.9, -.35, .35, .9):
        fur.lathe((x + out.x * k, y + out.y * k, 8.95), (0, 0, 1), [(0, .05), (.05, .07), (.10, .035), (.16, .055), (.18, 0)], 'Paint White', 8)
        hang.append(Vector((x + out.x * k, y + out.y * k, 9.12)))
    # telephone cables lower down, with the coils that nobody cleans up
    hang += [Vector((x + out.x * .2, y + out.y * .2, z)) for z in (6.7, 6.5, 6.35)]
    ring_ = [(x + out.x * .2 + .34 * math.cos(a) * along.x, y + out.y * .2 + .34 * math.cos(a) * along.y, 6.35 + .3 * math.sin(a)) for a in (2 * math.pi * i / 12 for i in range(13))]
    for k in range(2):
        wires.tube([(p[0] + out.x * .03 * k, p[1] + out.y * .03 * k, p[2] - .05 * k) for p in ring_], .016, 'Cable', 3, False)
    if dice.random() < .4:
        fur.lathe((x + out.x * .5, y + out.y * .5, 7.3), (0, 0, 1), [(0, 0), (0, .28), (.9, .28), (.98, .12), (.98, 0)], 'Steel', 12)
    skirt((x - .3, y - .3), (x + .3, y - .3), (0, 1), .6, .5, .19)
    return hang


def string(posts, along):
    ends = [pole(x, y, along) for x, y in posts]
    for a, b in zip(ends, ends[1:]):
        for i, (p, q) in enumerate(zip(a, b)):
            sag = dice.uniform(.35, .6) if i < 4 else dice.uniform(.5, 1.0)
            wires.tube([p.lerp(q, k / 6) - Vector((0, 0, sag * 4 * (k / 6) * (1 - k / 6))) for k in range(7)], .013 if i < 4 else .02, 'Cable', 3, False)


gap = [x for x in range(-118, 119, 26) if not (edge(f1) - 5 < x < right(f1) + 5)]
string([(x, f1 + 2.9) for x in gap], (1, 0))
string([(right(y) + 1.9, y) for y in range(round(f1 + 9), 220, 27)], (SL, 1))


def cart(x, y, deg, roof):
    """Food cart: glass case on a painted cupboard with two wheels, under a parasol."""
    turn = Matrix.Rotation(math.radians(deg), 3, 'Z')
    P = lambda a, b, z: Vector((x, y, .165 + z)) + turn @ Vector((a, b, 0))
    fur.box(P(0, 0, .72), (1.5, .72, .62), 'Paint Beige' if roof == 'Awning' else 'Paint Taxi', turn)
    fur.box(P(0, 0, 1.05), (1.6, .82, .05), 'Steel', turn)
    fur.box(P(-.3, 0, 1.32), (.8, .6, .5), 'Car glass', turn)
    for k in (-.72, .72):
        for b in (-.36, .36):
            fur.tube([P(k, b, 1.05), P(k, b, 2.0)], .022, 'Wood pole', 6)
    fur.box(P(0, 0, 2.03), (1.8, 1.1, .05), roof, turn)
    for k in (-.38, .38):
        fur.lathe(P(.3, k, .3), turn @ Vector((0, 1, 0)), [(-.03, 0), (-.03, .3), (.03, .3), (.03, 0)], 'Rubber', 16)
    fur.tube([P(-1.5, .2, .1), P(-1.5, .2, 2.3)], .025, 'Steel', 6)
    c = P(-1.5, .2, 2.05)
    fur.lathe(c, (0, 0, 1), [(-.02, 1.15), (.26, .62), (.42, 0)], roof, 10)
    fur.lathe(c, (0, 0, 1), [(.42, 0), (.24, .62), (-.02, 1.15)], roof, 10)
    for k in range(3):      # plastic stools
        s = P(-1.9 + .55 * k, -.7, 0)
        fur.lathe(s, (0, 0, 1), [(0, .17), (.42, .13), (.43, 0)], 'Paint Red', 10)
    for b in (-.75, .75):
        skirt((x - 1, y + b * .4), (x + 1, y + b * .4), (0, 1 if b > 0 else -1), .6, .65, .185)


cart(edge(f1) - 10.5, f1 + 4.0, 4, 'Awning')
cart(right(f1) + 12.5, f1 + 4.1, -5, 'Awning blue')
if not CANAL:
    cart(edge(f1) - 24, f1 + 4.2, 0, 'Awning blue')

import kampung
kampung.build(globals())

# trees, hedges
for x in range(-170, 175, 10):
    if x < mx0 - 7 or x > mx1 + 7:
        if MIDDLE_KIND == 'garden':
            spawn('Tree', x + random.uniform(-1.5, 1.5), (MY0 + MY1) / 2 + random.uniform(-.5, .5), .25, random.uniform(0, 360), random.uniform(.40, .52))
    if (x < edge(f1) - 9 or x > right(f1) + 9) and not open_view(x, f1 + 5) and not kampung.taken(globals(), x):
        spawn('Tree', x + random.uniform(-2, 2), f1 + 5.5, .15, random.uniform(0, 360), random.uniform(.55, .8))
    if (x < xl - 12 or x > xr + 12) and abs(x) < 60:
        spawn('Tree', x + random.uniform(-2, 2), n0 - 7, .15, random.uniform(0, 360), random.uniform(.5, .62))
for y in range(round(56 + SHIFT), 260, 11):
    spawn('Tree', edge(y) - 3.2, y + random.uniform(-2, 2), .15, random.uniform(0, 360), random.uniform(.5, .75))
    if not open_view(right(y) + 3, y):
        spawn('Tree', right(y) + 3.2, y + random.uniform(-2, 2), .15, random.uniform(0, 360), random.uniform(.5, .75))
for _ in range(70):
    x, y = random.uniform(-150, 170), random.uniform(f1 + 14, 210)
    if edge(y) - 10 < x < right(y) + 10 or inside(x, y, 5) or open_view(x, y):
        continue
    spawn('Tree', x, y, .15, random.uniform(0, 360), random.uniform(.55, .95))
hed = Mesh()


def hedge(x0, x1, y, z, h, d):
    n = max(2, int(abs(x1 - x0) / .45))
    rows = []
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        r = lambda s=.07: random.uniform(-s, s)
        rows.append([(x + r(), y - d / 2 + r(), z), (x + r(), y - d / 2 * 1.05 + r(), z + h * .5), (x + r(), y - d / 2 * .8 + r(), z + h + r()), (x + r(), y + r(), z + h * 1.08 + r()), (x + r(), y + d / 2 * .8 + r(), z + h + r()), (x + r(), y + d / 2 + r(), z)])
    hed.grid(rows, 'Hedge', uv=lambda a, b: (a * .3, b * .35), flip=False)


for a, b in ((mx0 - 4, mx0 - 95), (mx1 + 4, mx1 + 95)) if MIDDLE_KIND == 'garden' else ():
    a, b = sorted((a, b))
    hedge(a, b, MY0 + 1.5, .28, .55, .7)
    hedge(a, b, MY1 - 1.5, .28, .55, .7)
for a, b in ((edge(f1) - 95, edge(f1) - 12), (right(f1) + 12, right(f1) + 95)):
    hedge(a, b, f1 + 9.4, .16, .8, .9)
hed.object('Hedges', root)

# fence and lawns are done, now people and parked traffic
K = (FR - FL) / 20       # lanes of the street ahead, as a share of the width at Thamrin
SCENERY = [('Car_Mpv', -7, 52, 180), ('Car_Taxi', -3.4, 53.5, 180), ('Car_Suv', -6.9, 59.5, 180), ('Bus', -3, 66, 180), ('Car_Suv', 3.6, 58, 0), ('Car_Mpv', 7.2, 66, 0), ('Car_Taxi', 3.7, 74, 0)]
for m, x, y, a in SCENERY:
    # models face -Y; 180 makes them drive away from the player
    spawn(m, FC + x * K + SL * (y - 12), y + SHIFT, 0, 180 if CANAL else a)
for i, x in enumerate((mx0 - 36, mx0 - 28.5, mx0 - 21, mx1 + 21, mx1 + 29, mx1 + 38, mx1 + 50)):
    spawn(('Car_Mpv', 'Car_Suv', 'Car_Taxi')[i % 3], x, FAR + (2, -2.1, 2)[i % 3], 0, 90)
if MIDDLE_KIND == 'garden':
    spawn('Bus', -48, HALF + 2.2, 0, -90)
# the queue: riders on both sides and ahead of the player, engines off, waiting
for m, x, y, a in (('Rider_A', -1.75, -7.2, 176), ('Rider_B', 2.0, -7.9, 184), ('Rider_C', 3.6, -7.0, 180), ('Rider_B', -3.3, -8.2, 181), ('Rider_C', -1.7, -13.3, 181), ('Rider_A', 1.9, -14.6, 182), ('Rider_C', 3.7, -14.9, 178), ('Rider_B', -3.4, -14.3, 183),
                   ('Rider_A', -1.8, -17.9, 180), ('Rider_B', 2.1, -18.9, 179), ('Rider_C', -2.0, -22.8, 182), ('Rider_A', 1.8, -23.6, 178), ('Car_Mpv', -2.7, -27.5, 180), ('Car_Suv', 2.65, -28.2, 180)):
    spawn(m, x, y, 0, a)
for m, x, y, a in (('Walker_A', xl - 3.1, n0 - 2.0, 130), ('Walker_B', xl - 4.4, n0 - 2.6, 165), ('Walker_A', edge(f1) - 4.5, f1 + 2.2, 20), ('Walker_B', edge(f1) - 7.6, f1 + 3.9, 60), ('Walker_B', right(f1) + 4.4, f1 + 2.4, -20),
                   # who faces along the kerb walks there, between two poles and behind the ones who stopped
                   ('Walker_A', 25, f1 + 2.85, 90), ('Walker_B', -27, f1 + 2.85, 90), ('Walker_D', 51, f1 + 2.85, -90), ('Walker_C', -53, f1 + 2.85, -90)):
    spawn(m, x, y, .165, a)
# people who stopped to watch, along the far kerb and at the near corners
crowd = random.Random(5)
for i in range(46):
    x = crowd.uniform(-34, 40)
    if edge(f1) - 3 < x < right(f1) + 3:
        continue
    y = f1 + crowd.choice((.8, 1.5, 2.3))
    spawn('Walker_' + crowd.choice('CDCDB'), x, y, .165, crowd.uniform(-22, 22))
for i in range(9):
    spawn('Walker_' + crowd.choice('CD'), xl - 2.6 - i * .85, n0 - .9 - crowd.uniform(0, .9), .165, 180 + crowd.uniform(-25, 25))
fur.object('Furniture', root)
wires.object('Cables', root)
litter.object('Litter', root)

from landmarks import LANDMARKS

LANDMARKS[KEY](globals())

contact_.object('Contact', root)
empty('LaneMarker', (0, 0, 0), root)
empty('QueueMarker', (0, -12, 0), root)
print('buildings', count, 'spawns', spawn_n)
export('City_' + KEY, [root], lambda o: o.name.startswith('Furniture'))
