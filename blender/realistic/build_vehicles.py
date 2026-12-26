"""Cars that drive in Jakarta, by their real measurements and typical lights and grilles, without badges or names, and a city bus.
Car_Target: Toyota Alphard with an open roof, Car_Convoy: Toyota Camry, Car_Suv: Honda HR-V, Car_Mpv: Toyota Avanza, Car_Taxi: Toyota Vios Limo.
Front faces -Y (+Z in Godot).
usage: build_vehicles.py <Car_Target|Car_Mpv|Car_Suv|Car_Taxi|Car_Convoy|Bus>"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from common import *
import bmesh
from mathutils.bvhtree import BVHTree

# y runs from the nose (-) to the tail (+). Heights and widths in metres.
CARS = {
    'Car_Target': dict(L=4.95, W=1.85, H=1.935, paint='Paint Black', belt=1.13, hood=1.13, nose=1.00, sill=.22, base=-1.62, top=-.80, rtop=2.10, rbase=2.36, tailz=1.17, wheel=.348, wy=(-1.575, 1.425), roofw=.62, glass_end=1.96, roof_open=(.02, 1.15), arch=None, plate='Plate'),
    'Car_Convoy': dict(L=4.885, W=1.84, H=1.445, paint='Paint Black', belt=.93, hood=.90, nose=.76, sill=.20, base=-.98, top=-.14, rtop=1.10, rbase=1.80, tailz=1.02, wheel=.335, wy=(-1.48, 1.345), roofw=.56, glass_end=1.24, arch=None, plate='Plate'),
    'Car_Suv': dict(L=4.33, W=1.79, H=1.59, paint='Paint Red', belt=1.02, hood=.99, nose=.86, sill=.27, base=-.90, top=-.16, rtop=1.22, rbase=1.94, tailz=1.05, wheel=.345, wy=(-1.295, 1.315), roofw=.56, glass_end=1.30, arch='Trim', plate='Plate'),
    'Car_Mpv': dict(L=4.395, W=1.73, H=1.665, paint='Paint Silver', belt=.99, hood=.95, nose=.82, sill=.24, base=-1.10, top=-.26, rtop=1.80, rbase=2.08, tailz=1.03, wheel=.318, wy=(-1.37, 1.38), roofw=.56, glass_end=1.68, arch=None, plate='Plate black'),
    'Car_Taxi': dict(L=4.41, W=1.70, H=1.475, paint='Paint Taxi', belt=.92, hood=.90, nose=.75, sill=.20, base=-.88, top=-.04, rtop=.96, rbase=1.58, tailz=1.01, wheel=.31, wy=(-1.335, 1.215), roofw=.52, glass_end=1.14, arch=None, plate='Plate'),
}

BLACK = ('Car_Target', 'Car_Convoy')     # the official's SUV and his escort sedans


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(o, levels):
    m = o.modifiers.new('s', 'SUBSURF')
    m.levels = m.render_levels = levels
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier='s')


def cage(c):
    """Stations along the car, 14 points from the keel to the roof centre line."""
    L, W, H = c['L'] / 2, c['W'] / 2, c['H']
    B, base, top, rt, rb = c['belt'], c['base'], c['top'], c['rtop'], c['rbase']
    mid = (top + rt) / 2
    # (y of the lower body, y at the roof line, cabin 0..1, body half width, belt height, bonnet or boot centre height, sill)
    st = [
        (-L, -L, 0, .74, c['nose'] - .16, c['nose'] - .12, c['sill'] + .10),
        (-L + .05, -L + .05, 0, .84, c['nose'] - .07, c['nose'] - .01, c['sill'] + .02),
        (-L + .22, -L + .24, 0, .94, c['nose'] + .02, c['nose'] + .075, c['sill']),
        (-L + .62, -L + .66, 0, .985, lerp(c['nose'], B, .55), lerp(c['nose'], c['hood'], .78) + .02, c['sill']),
        ((-L + .62 + base) / 2, (-L + .62 + base) / 2, 0, 1.0, lerp(c['nose'], B, .80), c['hood'] + .005, c['sill']),
        (base - .05, base - .05, 0, 1.0, B - .035, c['hood'] + .045, c['sill']),
        (base + .06, base + .10, .06, 1.0, B - .015, c['hood'] + .07, c['sill']),
        (base + .22, lerp(base, top, .55), .56, 1.0, B, H, c['sill']),
        (base + .42, top, .97, 1.0, B, H, c['sill']),
        (lerp(base + .42, mid, .5), lerp(top, mid, .45), 1.0, 1.0, B, H, c['sill']),
        (mid - .04, mid - .04, 1.0, 1.0, B + .005, H, c['sill']),
        (mid + .05, mid + .05, 1.0, 1.0, B + .005, H, c['sill']),
        (lerp(mid, c['glass_end'], .55), lerp(mid, rt, .55), 1.0, 1.0, B + .015, H, c['sill']),
        (c['glass_end'], lerp(mid, rt, .90), .985, .995, B + .02, H - .01, c['sill']),
        (c['glass_end'] + .13, rt, .95, .985, B + .025, H - .02, c['sill']),
        (rb - .04, lerp(rt, rb, .62), .42, .965, B + .02, H, c['sill']),
        (rb + .03, rb + .03, .03, .95, c['tailz'] - .01, c['tailz'] + .03, c['sill'] + .02),
    ]
    if L - rb > .35:
        st += [(lerp(rb, L, .55), lerp(rb, L, .55), 0, .94, c['tailz'] - .03, c['tailz'] + .03, c['sill'] + .03)]
    st += [(L - .06, L - .06, 0, .90, c['tailz'] - .06, c['tailz'] - .005, c['sill'] + .05), (L, L, 0, .82, c['tailz'] - .16, c['tailz'] - .13, c['sill'] + .13)]
    rows = []
    for (yl, yr, cab, w, belt, hood, sill) in st:
        w *= W
        rw = c['roofw'] / .93 * W if W > .9 else c['roofw'] / .86 * W
        rw = c['roofw'] + .02
        hoodp = [(w * .915, belt + .012), (w * .87, belt + .02), (w * .76, lerp(belt, hood, .62) + .02), (w * .60, lerp(belt, hood, .86) + .012), (w * .34, hood), (0, hood + .006)]
        cabp = [(w * .905, belt + .018), (lerp(w * .905, rw + .045, .52), lerp(belt, H, .52)), (rw + .045, H - .085), (rw - .02, H - .028), (rw * .55, H - .004), (0, H + .004)]
        t = cab
        up = [(lerp(a[0], b[0], min(1, t * 1.02)), lerp(a[1], b[1], t)) for a, b in zip(hoodp, cabp)]
        low = [(0, sill), (w * .72, sill), (w * .93, sill + .015), (w * .975, sill + .10), (w * 1.0, lerp(sill, belt, .42)), (w * .992, lerp(sill, belt, .72)), (w * .975, belt - .07), (w * .945, belt - .008)]
        # nose and tail curve inward toward the corners
        bow = lambda x: (.17 * (x / W) ** 2.6 if yl < -L + .3 else -.10 * (x / W) ** 3 if yl > L - .1 else 0)
        row = [Vector((x, yl + bow(x), z)) for x, z in low]
        for k, (x, z) in enumerate(up):
            u = (0, .5, 1, 1, 1, 1)[k]
            row.append(Vector((x, lerp(yl, yr, u) + bow(x) + (.10 * (1 - (x / W) ** 2) * (-1 if yr < 0 else 1) if .05 < cab < .97 or k > 1 and cab >= .97 and (yr <= top + .01 or yr >= rt - .01) and False else 0), z)))
        rows.append(row)
    return st, rows


def body(c, levels):
    st, rows = cage(c)
    n = len(rows[0])
    m = Mesh()
    cabs = [s[2] for s in st]
    ia = next(i for i, v in enumerate(cabs) if v > .05)           # base of the windscreen
    ib = next(i for i, v in enumerate(cabs) if v > .9)            # windscreen header
    ie = max(i for i, v in enumerate(cabs) if v > .9)             # rear header
    ig = ie + 2                                                   # base of the rear window

    def mat(i, j):
        if j <= 1:
            return 'Trim'
        if ia <= i < ib and j >= 10:
            return 'Car glass'
        if ie <= i < ig - (0 if c['H'] < 1.6 else 1) and j >= 10:
            return 'Car glass'
        if ib <= i < ie - 1 and j in (8, 9) and i != ib + 2:
            return 'Car glass'
        if ib <= i < ie - 1 and j in (8, 9):
            return 'Paint Black'
        if j == 2:
            return 'Trim'
        if c.get('roof_open') and ib + 1 <= i < ie - 1 and j >= 11 and i >= ib + 1:
            return 'Car glass' if False else c['paint']
        return c['paint']
    full = []
    for r in rows:
        full.append([Vector(p) for p in r] + [Vector((-p.x, p.y, p.z)) for p in reversed(r[1:-1])])
    w = len(full[0])
    side = lambda j: j if j < n - 1 else 2 * (n - 1) - 1 - j
    m.grid(full, lambda i, j: mat(i, side(j)), close=True, flip=True)
    m.face([p for p in full[0]], c['paint'], smooth=True) if False else None
    # caps: strips between the two halves so subdivision stays clean
    for row, fl in ((full[0], False), (full[-1], True)):
        half = n - 1
        for j in range(half):
            a, b = row[j], row[j + 1]
            a2, b2 = row[(w - j) % w], row[(w - j - 1) % w]
            if j == 0:
                q = [a, b, b2]
            elif j == half - 1:
                q = [a, b, a2]
            else:
                q = [a, b, b2, a2]
            m.face(q if not fl else q[::-1], c['paint'] if j > 2 else 'Trim', smooth=True)
    o = m.object('Body')
    fix_normals(o)
    smooth(o, levels)
    return o


def cut(o, cutters):
    for k in cutters:
        md = o.modifiers.new('b', 'BOOLEAN')
        md.object, md.solver, md.operation = k, 'EXACT', 'DIFFERENCE'
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier='b')
        bpy.data.objects.remove(k)


class Skin:
    """Projects detail on the finished body, so lamps, gaps and trim follow its curves."""

    def __init__(self, o):
        self.bvh = BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices], [p.vertices[:] for p in o.data.polygons])

    def hit(self, axis, a, b, off):
        if axis == 'front':
            r = self.bvh.ray_cast(Vector((a, -5, b)), Vector((0, 1, 0)))
        elif axis == 'rear':
            r = self.bvh.ray_cast(Vector((a, 5, b)), Vector((0, -1, 0)))
        elif axis == 'top':
            r = self.bvh.ray_cast(Vector((a, b, 5)), Vector((0, 0, -1)))
        else:
            r = self.bvh.ray_cast(Vector((5 * axis, a, b)), Vector((-axis, 0, 0)))
        if r[0] is None:
            return None
        nn = r[1] if r[1].dot({'front': Vector((0, -1, 0)), 'rear': Vector((0, 1, 0)), 'top': Vector((0, 0, 1))}.get(axis, Vector((axis if axis in (1, -1) else 0, 0, 0)))) > 0 else -r[1]
        return r[0] + nn * off

    def patch(self, m, axis, corners, mat, off=.006, n=8, k=4):
        """corners: 4 (a, b) points in the projection plane, bilinear patch."""
        A, B, C, D = [Vector(p) for p in corners]
        rows = []
        for i in range(k + 1):
            v = i / k
            row = []
            for j in range(n + 1):
                u = j / n
                p = (A * (1 - u) + B * u) * (1 - v) + (D * (1 - u) + C * u) * v
                h = self.hit(axis, p.x, p.y, off)
                if h is None:
                    return
                row.append(h)
            rows.append(row)
        e1, e2 = rows[0][-1] - rows[0][0], rows[-1][0] - rows[0][0]
        out = {'front': Vector((0, -1, 0)), 'rear': Vector((0, 1, 0)), 'top': Vector((0, 0, 1))}.get(axis) or Vector((axis, 0, 0))
        m.grid(rows, mat, flip=e1.cross(e2).dot(out) < 0)

    def line(self, m, axis, pts, w, mat, off=.0025):
        for a, b in zip(pts, pts[1:]):
            a, b = Vector(a), Vector(b)
            t = (b - a).normalized()
            s = Vector((-t.y, t.x)) * w / 2
            self.patch(m, axis, [a - s, b - s, b + s, a + s], mat, off, max(2, int((b - a).length / .08)), 1)


def wheel(c, name, x, y, root):
    """Tyre with rounded shoulders, ten-spoke alloy, disc."""
    r = c['wheel']
    s = 1 if x > 0 else -1
    m = Mesh()
    w = .115
    m.lathe((0, 0, 0), (s, 0, 0), [(-w, r * .66), (-w * 1.05, r * .86), (-w * .82, r * .975), (-w * .5, r), (w * .5, r), (w * .82, r * .975), (w * 1.05, r * .86), (w * .96, r * .70), (w * .80, r * .665)], 'Rubber', 32)
    m.lathe((0, 0, 0), (s, 0, 0), [(w * .80, r * .67), (w * .92, r * .655), (w * .80, r * .60), (-w * .7, r * .58), (-w * .7, 0)], 'Alloy', 32)
    m.lathe((0, 0, 0), (s, 0, 0), [(w * .22, r * .50, 'Steel'), (w * .22, .06, 'Steel')], 'Steel', 24)
    for k in range(5):
        for d in (-.13, .13):
            a = 2 * math.pi * k / 5 + d
            b = 2 * math.pi * k / 5 + d * 1.9
            u, v = Vector((0, math.cos(a), math.sin(a))), Vector((0, math.cos(b), math.sin(b)))
            t = Vector((0, -math.sin(a), math.cos(a)))
            p0, p1 = u * r * .10 + Vector((s * w * .72, 0, 0)), v * r * .625 + Vector((s * w * .84, 0, 0))
            rows = []
            for p, hw in ((p0, .022), (p1, .015)):
                rows.append([p - t * hw - Vector((s * .03, 0, 0)), p - t * hw, p + t * hw, p + t * hw - Vector((s * .03, 0, 0))])
            m.grid(rows, 'Alloy', smooth=False, flip=s < 0)
    m.lathe((0, 0, 0), (s, 0, 0), [(w * .5, r * .17), (w * .80, r * .16), (w * .88, r * .10), (w * .88, 0)], 'Alloy', 20)
    return m.object(name, root, loc=(x, y, r))




class Face:
    """Draws on both sides of the nose and the tail. x is a part of the half width, z is in metres."""

    def __init__(self, m, skin, c):
        self.m, self.skin, self.W, self.L, self.nz, self.tz, self.sill = m, skin, c['W'] / 2, c['L'] / 2, c['nose'], c['tailz'], c['sill']

    def both(self, axis, pts, mat, off=.006, n=8, k=3):
        for s in (-1, 1):
            self.skin.patch(self.m, axis, [(s * a * self.W, z) for a, z in pts], mat, off, n, k)

    def stroke(self, axis, pts, w, mat, off=.012):
        for s in (-1, 1):
            self.skin.line(self.m, axis, [(s * a * self.W, z) for a, z in pts], w, mat, off)

    def side(self, pts, mat, off=.006, n=6, k=3):
        for s in (-1, 1):
            self.skin.patch(self.m, s, pts, mat, off, n, k)

    def slats(self, x0, x1, z0, z1, n, mat, r=.0075, off=.014):
        """Bars across the grille; it is x0 wide at the bottom and x1 at the top."""
        for i in range(n):
            t = (i + .5) / n
            x, z = lerp(x0, x1, t) * self.W * .97, lerp(z0, z1, t)
            pts = [self.skin.hit('front', x * u, z, off) for u in (-1, -.6, -.2, .2, .6, 1)]
            if all(pts):
                self.m.tube(pts, r, mat, 6)

    def frame(self, pts, mat, r=.012):
        p = [(a * self.W, z) for a, z in pts]
        p = p + [(-a, z) for a, z in reversed(p)]
        out = []
        for a, b in zip(p, p[1:] + p[:1]):
            out += [self.skin.hit('front', lerp(a[0], b[0], t), lerp(a[1], b[1], t), .010) for t in (0, .25, .5, .75)]
        if all(out):
            self.m.tube(out + out[:1], r, mat, 8, False)


def alphard(f):
    """A wall of upright chrome teeth from the bonnet to the bumper, slim lamps in two steps, a bolt in the window line."""
    z0, z1, zm = f.sill + .16, f.nz - .035, f.nz - .30
    f.both('front', [(0, z0), (.66, z0), (.50, zm), (0, zm)], 'Black plastic', .005, 12, 4)
    f.both('front', [(0, zm), (.50, zm), (.54, z1), (0, z1)], 'Black plastic', .005, 12, 4)
    for s in (-1, 1):
        for k in range(6):
            t = (k + .5) / 6
            pts = [f.skin.hit('front', s * f.W * x * t, z, .014) for x, z in ((.53, z1 - .02), (.505, lerp(z1, zm, .5)), (.50, zm), (.565, lerp(zm, z0, .5)), (.64, z0 + .02))]
            if all(pts):
                f.m.tube(pts, [.013, .012, .012, .014, .017], 'Chrome', 6)
    for z in (lerp(z0, z1, .28), lerp(z0, z1, .52), lerp(z0, z1, .76)):
        f.both('front', [(0, z - .008), (.52, z - .008), (.52, z + .008), (0, z + .008)], 'Black plastic', .030, 10, 1)
    f.frame([(0, z0), (.66, z0), (.50, zm), (.54, z1), (0, z1)], 'Chrome', .014)
    f.stroke('front', [(0, f.nz - .012), (.56, f.nz + .004)], .034, 'Chrome', .012)
    # lamps
    f.both('front', [(.55, f.nz - .200), (.91, f.nz - .150), (.91, f.nz + .035), (.56, f.nz - .035)], 'Black plastic', .005, 10, 4)
    f.both('front', [(.58, f.nz - .100), (.88, f.nz - .050), (.88, f.nz + .015), (.58, f.nz - .050)], 'Head lamp', .011, 10)
    f.both('front', [(.58, f.nz - .175), (.84, f.nz - .135), (.86, f.nz - .080), (.58, f.nz - .120)], 'Head lamp', .011, 10)
    f.stroke('front', [(.57, f.nz - .110), (.88, f.nz - .063)], .014, 'Lamp glass', .016)
    # hooks beside the grille, with the fog lamps
    f.both('front', [(.72, z0), (.90, z0 + .03), (.88, z0 + .26), (.62, z0 + .24)], 'Black plastic', .005, 6, 4)
    f.stroke('front', [(.60, f.nz - .26), (.76, f.nz - .32), (.90, z0 + .30), (.90, z0 + .05)], .026, 'Chrome', .013)
    f.both('front', [(.76, z0 + .06), (.85, z0 + .07), (.85, z0 + .13), (.76, z0 + .12)], 'Lamp glass', .012, 4, 2)
    f.both('front', [(0, f.sill + .03), (.80, f.sill + .03), (.72, f.sill + .10), (0, f.sill + .10)], 'Trim', .006, 10, 2)
    # tail: large lamps that reach up beside the window, tied by a chrome bar
    f.both('rear', [(.50, f.tz - .24), (.92, f.tz - .28), (.91, f.tz - .02), (.50, f.tz - .10)], 'Tail lamp', .008, 8, 5)
    f.both('rear', [(.80, f.tz - .05), (.91, f.tz - .02), (.86, f.tz + .30), (.80, f.tz + .20)], 'Tail lamp', .008, 4, 6)
    f.stroke('rear', [(.54, f.tz - .135), (.86, f.tz - .085), (.84, f.tz + .20)], .018, 'Tail glow', .015)
    f.stroke('rear', [(.54, f.tz - .205), (.86, f.tz - .225)], .016, 'Tail glow', .015)
    f.side([(f.L - .34, f.tz - .20), (f.L - .10, f.tz - .26), (f.L - .10, f.tz - .04), (f.L - .22, f.tz - .06)], 'Tail lamp')
    f.stroke('rear', [(0, f.tz - .13), (.50, f.tz - .13)], .050, 'Chrome', .010)
    f.both('rear', [(0, f.sill + .04), (.80, f.sill + .04), (.82, f.sill + .20), (0, f.sill + .20)], 'Trim', .006, 10, 3)
    for s in (-1, 1):
        f.skin.line(f.m, s, [(.98, 1.145), (1.13, 1.02), (1.30, 1.10), (1.60, 1.155), (2.02, 1.17)], .024, 'Chrome', .010)
        f.skin.line(f.m, s, [(1.10, .92), (2.20, .92)], .014, 'Black plastic', .003)      # rail of the sliding door
        f.skin.line(f.m, s, [(-1.20, f.sill + .10), (1.05, f.sill + .10)], .026, 'Chrome', .008)


def camry(f):
    """Slim upper opening between pointed lamps, and a very wide lower grille with level bars."""
    z0, z1 = f.sill + .05, f.nz - .15
    f.both('front', [(0, z0), (.74, z0), (.52, z1), (0, z1)], 'Black plastic', .005, 12, 5)
    f.slats(.72, .54, z0, z1, 6, 'Dark steel', .010)
    f.frame([(0, z0), (.74, z0), (.52, z1), (0, z1)], 'Chrome', .008)
    f.both('front', [(0, f.nz - .085), (.44, f.nz - .075), (.46, f.nz - .035), (0, f.nz - .055)], 'Black plastic', .006, 10, 2)
    f.stroke('front', [(.02, f.nz - .040), (.44, f.nz - .024)], .016, 'Chrome', .012)
    f.both('front', [(.47, f.nz - .105), (.90, f.nz - .080), (.90, f.nz + .010), (.47, f.nz - .030)], 'Black plastic', .005, 10)
    f.both('front', [(.56, f.nz - .085), (.86, f.nz - .062), (.86, f.nz + .000), (.56, f.nz - .038)], 'Head lamp', .011, 10)
    for d in (0, .028, .056):
        f.stroke('front', [(.68 + d, f.nz - .088 + d), (.87, f.nz - .076 + d)], .010, 'Lamp glass', .016)
    f.both('front', [(.80, f.sill + .10), (.90, f.sill + .12), (.88, f.sill + .34), (.84, f.sill + .34)], 'Black plastic', .005, 4)
    f.both('rear', [(.44, f.tz - .19), (.90, f.tz - .22), (.90, f.tz - .06), (.44, f.tz - .10)], 'Tail lamp', .008)
    f.stroke('rear', [(.50, f.tz - .115), (.86, f.tz - .085), (.86, f.tz - .195), (.62, f.tz - .180)], .016, 'Tail glow', .015)
    f.side([(f.L - .32, f.tz - .16), (f.L - .10, f.tz - .20), (f.L - .10, f.tz - .08), (f.L - .28, f.tz - .10)], 'Tail lamp')
    f.stroke('rear', [(0, f.tz - .105), (.43, f.tz - .115)], .024, 'Chrome', .010)
    f.both('rear', [(0, f.sill + .05), (.66, f.sill + .05), (.60, f.sill + .20), (0, f.sill + .20)], 'Trim', .006, 10, 3)
    f.both('rear', [(.44, f.sill + .07), (.60, f.sill + .07), (.60, f.sill + .13), (.44, f.sill + .13)], 'Chrome', .012, 4, 1)


def hrv(f):
    """Clean nose with bars in the colour of the car, and one light across the whole tail."""
    z0, z1 = f.sill + .24, f.nz - .06
    f.both('front', [(0, z0), (.56, z0), (.60, z1), (0, z1)], 'Black plastic', .004, 10, 4)
    f.slats(.56, .60, z0, z1, 6, 'Paint Red', .012, .010)
    f.both('front', [(.58, f.nz - .115), (.91, f.nz - .085), (.90, f.nz + .000), (.58, f.nz - .050)], 'Black plastic', .005, 10)
    f.both('front', [(.62, f.nz - .100), (.87, f.nz - .075), (.87, f.nz - .035), (.62, f.nz - .070)], 'Head lamp', .011, 10)
    f.both('front', [(.59, f.nz - .062), (.90, f.nz - .020), (.90, f.nz - .004), (.59, f.nz - .048)], 'Lamp glass', .014, 10, 1)
    f.both('front', [(0, f.sill + .03), (.70, f.sill + .03), (.62, f.sill + .17), (0, f.sill + .17)], 'Trim', .006, 10, 3)
    f.both('front', [(.74, f.sill + .12), (.89, f.sill + .14), (.87, f.sill + .22), (.74, f.sill + .20)], 'Black plastic', .005, 4)
    f.both('front', [(.77, f.sill + .145), (.85, f.sill + .155), (.85, f.sill + .185), (.77, f.sill + .180)], 'Lamp glass', .012, 4, 1)
    f.both('rear', [(0, f.tz - .125), (.89, f.tz - .150), (.89, f.tz - .050), (0, f.tz - .070)], 'Tail lamp', .008, 14)
    f.stroke('rear', [(0, f.tz - .098), (.45, f.tz - .100), (.86, f.tz - .078)], .014, 'Tail glow', .015)
    f.side([(f.L - .28, f.tz - .12), (f.L - .10, f.tz - .14), (f.L - .10, f.tz - .07), (f.L - .24, f.tz - .08)], 'Tail lamp')
    f.both('rear', [(0, f.sill + .04), (.80, f.sill + .04), (.80, f.sill + .24), (0, f.sill + .24)], 'Trim', .006, 10, 3)


def avanza(f):
    """Tall dark grille between sharp lamps, tied by a chrome line, and level tail lamps."""
    z0, z1 = f.sill + .13, f.nz - .10
    f.both('front', [(0, z0), (.60, z0), (.50, z1), (0, z1)], 'Black plastic', .005, 10, 5)
    f.slats(.60, .50, z0, z1, 6, 'Trim', .009)
    f.frame([(0, z0), (.60, z0), (.50, z1), (0, z1)], 'Dark steel', .010)
    f.stroke('front', [(0, f.nz - .070), (.50, f.nz - .058), (.66, f.nz - .10)], .020, 'Chrome', .012)
    f.both('front', [(.52, f.nz - .120), (.91, f.nz - .105), (.90, f.nz + .015), (.52, f.nz - .035)], 'Black plastic', .005, 10)
    f.both('front', [(.60, f.nz - .105), (.87, f.nz - .090), (.87, f.nz - .020), (.60, f.nz - .055)], 'Head lamp', .011, 10)
    f.stroke('front', [(.54, f.nz - .046), (.88, f.nz - .002)], .012, 'Lamp glass', .015)
    f.both('front', [(.70, f.sill + .10), (.90, f.sill + .12), (.86, f.sill + .36), (.78, f.sill + .34)], 'Black plastic', .005, 4)
    f.both('front', [(.76, f.sill + .15), (.85, f.sill + .16), (.85, f.sill + .21), (.76, f.sill + .20)], 'Lamp glass', .012, 4, 1)
    f.both('rear', [(.46, f.tz - .17), (.90, f.tz - .20), (.90, f.tz - .04), (.46, f.tz - .08)], 'Tail lamp', .008)
    f.stroke('rear', [(.50, f.tz - .105), (.86, f.tz - .070)], .016, 'Tail glow', .015)
    f.stroke('rear', [(.50, f.tz - .145), (.86, f.tz - .165)], .012, 'Tail glow', .015)
    f.side([(f.L - .30, f.tz - .16), (f.L - .10, f.tz - .19), (f.L - .10, f.tz - .06), (f.L - .22, f.tz - .08)], 'Tail lamp')
    f.both('rear', [(0, f.tz - .150), (.45, f.tz - .150), (.45, f.tz - .090), (0, f.tz - .090)], 'Black plastic', .007, 8, 2)
    f.both('rear', [(0, f.sill + .05), (.72, f.sill + .05), (.76, f.sill + .20), (0, f.sill + .20)], 'Trim', .006, 10, 3)
    f.both('rear', [(.80, f.sill + .22), (.89, f.sill + .22), (.89, f.sill + .34), (.80, f.sill + .34)], 'Tail lamp', .008, 3)


def vios(f):
    """Thin upper line in a V, large open lower mouth, lamps that sweep far back."""
    z0, z1 = f.sill + .06, f.nz - .15
    f.both('front', [(0, z0), (.56, z0), (.66, z1), (0, z1)], 'Black plastic', .005, 10, 5)
    f.slats(.56, .66, z0, z1, 5, 'Trim', .010)
    f.both('front', [(0, f.nz - .115), (.46, f.nz - .070), (.48, f.nz - .035), (0, f.nz - .075)], 'Black plastic', .006, 10, 2)
    f.stroke('front', [(.0, f.nz - .092), (.46, f.nz - .050)], .014, 'Chrome', .012)
    f.both('front', [(.50, f.nz - .125), (.91, f.nz - .080), (.90, f.nz + .035), (.50, f.nz - .030)], 'Black plastic', .005, 10)
    f.both('front', [(.53, f.nz - .110), (.88, f.nz - .065), (.88, f.nz + .022), (.53, f.nz - .042)], 'Head lamp', .011, 10)
    f.both('front', [(.76, f.sill + .10), (.90, f.sill + .12), (.88, f.sill + .27), (.76, f.sill + .24)], 'Black plastic', .005, 4)
    f.both('front', [(.79, f.sill + .14), (.86, f.sill + .15), (.86, f.sill + .21), (.79, f.sill + .20)], 'Lamp glass', .012, 4, 2)
    f.both('rear', [(.50, f.tz - .20), (.90, f.tz - .23), (.90, f.tz - .05), (.50, f.tz - .08)], 'Tail lamp', .008)
    f.stroke('rear', [(.56, f.tz - .105), (.86, f.tz - .085), (.86, f.tz - .20)], .016, 'Tail glow', .015)
    f.side([(f.L - .34, f.tz - .16), (f.L - .10, f.tz - .21), (f.L - .10, f.tz - .07), (f.L - .28, f.tz - .09)], 'Tail lamp')
    f.stroke('rear', [(0, f.tz - .17), (.40, f.tz - .17)], .024, 'Chrome', .010)
    f.both('rear', [(0, f.sill + .04), (.60, f.sill + .04), (.56, f.sill + .16), (0, f.sill + .16)], 'Trim', .006, 10, 3)


FACES = {'Car_Target': alphard, 'Car_Convoy': camry, 'Car_Suv': hrv, 'Car_Mpv': avanza, 'Car_Taxi': vios}


def car(name, levels):
    c = CARS[name]
    root = empty(name)
    b = body(c, levels)
    b.parent = root
    L, W, H = c['L'] / 2, c['W'] / 2, c['H']
    skin = Skin(b)
    r = c['wheel']
    # arches
    ks = []
    for y in c['wy']:
        k = Mesh()
        k.lathe((-2, y, r + .015), (1, 0, 0), [(0, 0), (0, r + .062), (4, r + .062), (4, 0)], 'Trim', 36, False)
        o = k.object('k')
        fix_normals(o)
        ks.append(o)
    if c.get('roof_open'):
        k = Mesh()
        y0, y1 = c['roof_open']
        k.box((0, (y0 + y1) / 2, H), (.94, y1 - y0, .5), 'Trim')
        ks.append(k.object('k'))
        # hollow cabin so the opening is a real opening
        k = Mesh()
        k.box((0, .70, c['H'] - .62), (1.10, 1.75, 1.05), 'Interior')
        ks.append(k.object('k'))
    # shell volume between arches is filled, wheels sit in the cuts
    cut(b, ks)
    m = Mesh()
    P = c['paint']
    # wheel arch linings and lips
    for y in c['wy']:
        # Ends at the sill, so nothing hangs below the body.
        low, high = c['sill'] + .02, 2 * r + .07
        m.box((0, y, (low + high) / 2), (W * 1.12, 2 * r + .10, high - low), 'Black plastic')
        for s in (-1, 1):
            R = r + .062
            seg = [math.pi * k / 18 for k in range(-2, 21)]
            pts = [(y + R * math.cos(a), r + .015 + R * math.sin(a)) for a in seg]
            pts = [p for p in pts if p[1] > c['sill'] + .01]
            wide = .055 if c['arch'] else .012
            inner, outer = [], []
            for yy, zz in pts:
                d = Vector((yy - y, zz - r - .015)).normalized()
                h = skin.hit(s, y + d.x * (R + .02), r + .015 + d.y * (R + .02), 0)
                x = h.x if h else s * W * .97
                inner.append(Vector((x + s * .012, y + d.x * (R - .004), r + .015 + d.y * (R - .004))))
                h2 = skin.hit(s, y + d.x * (R + wide), r + .015 + d.y * (R + wide), .012 if c['arch'] else .004)
                outer.append(h2 or inner[-1] + Vector((0, d.x * wide, d.y * wide)))
            back = [p + Vector((-s * .30, 0, 0)) for p in inner]
            m.grid([outer, inner], c['arch'] or P, flip=s > 0)
            m.grid([inner, back], 'Trim', flip=s > 0)
    # lamps and grille, which make each car the one it is
    nz = c['nose']
    FACES[name](Face(m, skin, c))
    for s in (-1, 1):
        # panel gaps, handles, sill line
        top = c['belt'] - .015
        mid = (c['top'] + c['rtop']) / 2
        y0, y1 = c['base'] + .12, c['wy'][1] - r - .10
        G = .007
        skin.line(m, s, [(y0, c['sill'] + .13), (y0 + .01, top)], G, 'Black plastic')
        skin.line(m, s, [(mid, c['sill'] + .13), (mid, top)], G, 'Black plastic')
        skin.line(m, s, [(y1, c['sill'] + .13), (y1 + .03, c['sill'] + .30), (y1 + .24, top - .22), (y1 + .27, top)], G, 'Black plastic')
        skin.line(m, s, [(y0, c['sill'] + .13), (y1, c['sill'] + .13)], G, 'Black plastic')
        skin.line(m, s, [(-L + .55, nz + .0), (c['base'] + .0, c['belt'] - .055)], G, 'Black plastic')
        for yy in (mid - .16, y1 + .10):
            hz = top - .10
            skin.patch(m, s, [(yy - .11, hz - .025), (yy + .11, hz - .025), (yy + .10, hz + .028), (yy - .10, hz + .028)], 'Black plastic', .003, 4, 2)
            h = [skin.hit(s, yy + d, hz + .006, e) for d, e in ((-.10, .008), (-.07, .034), (.07, .034), (.10, .008))]
            if all(h):
                m.tube(h, [.009, .012, .012, .009], 'Chrome' if name in BLACK else P, 8)
        # chrome belt line
        skin.line(m, s, [(c['base'] + .40, c['belt'] + .004), (mid, c['belt'] + .009), (c['glass_end'] + .02, c['belt'] + .02)], .016, 'Chrome' if name in (*BLACK, 'Car_Taxi') else 'Trim', .006)
        # mirror
        mx, my, mz = W * .97, c['base'] + .50, c['belt'] + .115
        m.tube([(s * W * .90, my + .02, mz - .09), (s * mx, my, mz - .05)], [.03, .022], 'Trim', 8)
        q = Mesh()
        rows = []
        for t, k in ((0, .55), (.06, .92), (.16, 1.0), (.23, .90), (.26, .6)):
            rows.append([(s * (mx - .02 + t), my + .055 * k * math.cos(a) * (1.2 if math.cos(a) < 0 else .55), mz + .072 * k * math.sin(a)) for a in (2 * math.pi * i / 14 for i in range(14))])
        m.grid(rows, P, close=True, flip=s < 0)
        m.face(rows[0] if s < 0 else rows[0][::-1], P)
        m.face(rows[-1][::-1] if s < 0 else rows[-1], P)
    # bonnet shut line and wipers
    skin.line(m, 'top', [(-W * .80, c['base'] - .02), (0, c['base'] - .10), (W * .80, c['base'] - .02)], .03, 'Black plastic')
    for s, x in ((1, -.62), (1, .10)):
        a = skin.hit('top', x, c['base'] + .05, .02)
        e = skin.hit('top', x + .52, c['base'] + .13, .018)
        if a and e:
            m.tube([a, (a + e) / 2 + Vector((0, 0, .02)), e], .008, 'Black plastic', 6)
    skin.line(m, 'rear', [(-W * .82, c['sill'] + .38), (W * .82, c['sill'] + .38)], .008, 'Black plastic')
    # plates
    for ax, y, z in (('front', -1, c['sill'] + .24), ('rear', 1, c['sill'] + .49)):
        h = skin.hit(ax, 0, z, .02)
        m.box(h, (.44, .012, .15), c['plate'])
        text_plate(name, h + Vector((0, y * .008, 0)), ax, 'Plate' if c['plate'] == 'Plate black' else 'Plate black', root)
    # exhaust, under body
    m.box((0, 0, c['sill'] + .05), (W * 1.3, L * 1.5, .10), 'Black plastic')
    if name in ('Car_Mpv', 'Car_Suv'):
        for s in (-1, 1):
            m.tube([(s * (c['roofw'] - .02), c['top'] + .18, H - .02), (s * (c['roofw'] - .01), c['top'] + .28, H + .035), (s * (c['roofw'] - .01), c['rtop'] - .28, H + .03), (s * (c['roofw'] - .02), c['rtop'] - .16, H - .03)], .014, 'Black plastic', 8)
    if name == 'Car_Taxi':
        m.box((0, .35, H + .075), (.52, .16, .13), 'Sign white')
        for y, rot in ((.35 - .082, (math.pi / 2, 0, 0)), (.35 + .082, (math.pi / 2, 0, math.pi))):
            text3('TAKSI', (0, y, H + .075), .10, 'Paint Taxi', rot, root)
    if name == 'Car_Target':
        interior(m, c)
        escort_flags(m, skin, c)
    if name == 'Car_Target':
        y0, y1 = c['roof_open']
        ring = [(-.47, y0), (.47, y0), (.47, y1), (-.47, y1), (-.47, y0)]
        m.tube([(x, y, H + .004) for x, y in ring], .014, 'Black plastic', 8, False)
        # tilted glass panel behind the opening
        m.box((0, y1 + .20, H + .055), (.92, .44, .012), 'Car glass', Matrix.Rotation(-.10, 3, 'X'))
    m.object('Details', root)
    for i, y in enumerate(c['wy']):
        for s in (-1, 1):
            wheel(c, 'Wheel_' + 'FR'[i] + ('L' if s > 0 else 'R'), s * (W - .125), y, root)
    contact(root, (W - .12, L - .18), .55, .88)
    # auto-smooth equivalent
    bpy.context.view_layer.objects.active = b
    b.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
    return root


def text3(body_, loc, size, mat, rot, root):
    cu = bpy.data.curves.new('t', 'FONT')
    cu.body, cu.size, cu.align_x, cu.align_y, cu.resolution_u = body_, size, 'CENTER', 'CENTER', 1
    o = link(bpy.data.objects.new('t', cu))
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    me.materials.clear()
    me.materials.append(material(mat))
    if not me.uv_layers:
        me.uv_layers.new(name='UVMap')
    q = link(bpy.data.objects.new('Text', me))
    q.location, q.rotation_euler, q.parent = loc, rot, root


def text_plate(name, loc, ax, mat, root):
    words = {'Car_Target': 'T 1 MPUK', 'Car_Convoy': 'T 2 MPUK', 'Car_Suv': 'S 4 BAR', 'Car_Mpv': 'M 3 PET', 'Car_Taxi': 'T 4 KSI', 'Bus': 'B 1 S'}
    text3(words[name], loc, .105, mat, (math.pi / 2, 0, 0 if ax == 'front' else math.pi), root)


def interior(m, c):
    for y in (-.15, .80):
        for x in (-.36, .36) if y < 0 else (0,):
            w = .5 if y < 0 else 1.05
            m.ellipsoid((x, y + .02, .62), (w / 2, .25, .10), 'Seat', 14, 8)
            m.ellipsoid((x, y + .28, .90), (w / 2, .08, .32), 'Seat', 14, 8, Matrix.Rotation(-.18, 3, 'X'))
    m.tube([(-.36 + .17 * math.cos(a), -.62 + .05 * math.sin(a), 1.0 + .15 * math.sin(a)) for a in (2 * math.pi * k / 20 for k in range(21))], .014, 'Black plastic', 6, False)


def escort_flags(m, skin, c):
    """Plain fictional pennants on the front wings, in the game's accent colour."""
    for s in (-1, 1):
        h = skin.hit('top', s * .74, -2.02, 0)
        if not h:
            continue
        m.tube([h, h + Vector((0, 0, .38))], .006, 'Chrome', 6)
        rows = [[h + Vector((s * .012 * math.sin(j * 1.3 + i), .035 * j, .24 + .12 * i * (1 - .045 * j))) for j in range(9)] for i in (0, 1)]
        m.grid(rows, 'Accent')
        m.grid(rows, 'Accent', flip=True)


def bus():
    """12 metre city bus, plain orange livery."""
    root = empty('Bus')
    m = Mesh()
    L, W, H = 5.7, 1.25, 3.12
    # rounded box shell from cross sections
    sec = [(0, .32), (W * .9, .32), (W, .40), (W, .98), (W, 1.0), (W - .01, 2.52), (W - .02, 2.56), (W - .10, 2.92), (W - .30, H), (0, H + .03)]
    st = [(-L, .90, .06), (-L + .06, .965, .02), (-L + .25, 1, 0), (L - .20, 1, 0), (L - .05, .97, .02), (L, .92, .05)]
    ys = [s[0] for s in st]
    rows = []
    for y, k, dz in st:
        half = [Vector((x * k, y + (.10 * (abs(x) / W) ** 2 if y < -L + .1 else 0), z - dz if z > 2 else z + dz)) for x, z in sec]
        rows.append(half + [Vector((-p.x, p.y, p.z)) for p in reversed(half[1:-1])])
    n = len(sec)
    side = lambda j: j if j < n - 1 else 2 * (n - 1) - 1 - j
    m.grid(rows, lambda i, j: 'Trim' if side(j) < 2 else 'Paint White' if side(j) >= 6 else 'Paint Bus', close=True, flip=True)
    m.face(rows[0][::-1][::-1], 'Paint Bus')
    m.face(rows[-1][::-1], 'Paint Bus')
    o = m.object('Shell', root)
    fix_normals(o)
    ks = []
    for y in (-3.05, 2.75):
        k = Mesh()
        k.lathe((-2, y, .50), (1, 0, 0), [(0, 0), (0, .58), (4, .58), (4, 0)], 'Trim', 32, False)
        q = k.object('k')
        fix_normals(q)
        ks.append(q)
    cut(o, ks)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    d = Mesh()
    for s in (-1, 1):
        x = s * (W + .004)
        F = lambda y0, y1, z0, z1, mat, e=0.0: d.face([(x + s * e, y0, z0), (x + s * e, y1, z0), (x + s * e, y1, z1), (x + s * e, y0, z1)][::s], mat)
        F(-5.35, 5.35, 1.16, 2.50, 'Black plastic')
        y = -5.25
        door = (-4.7, -3.75, .3, 1.3)
        while y < 5.2:
            y2 = min(5.25, y + 1.45)
            F(y + .03, y2 - .03, 1.22, 2.10, 'Car glass', .004)
            F(y + .03, y2 - .03, 2.14, 2.45, 'Car glass', .004)
            y = y2
        for a in ((-4.75, -3.80), (.1, 1.5)) if s > 0 else ((.1, 1.5),):
            F(a[0], a[1], .42, 2.5, 'Black plastic', .006)
            mid = (a[0] + a[1]) / 2
            for p, q in ((a[0] + .04, mid - .02), (mid + .02, a[1] - .04)):
                F(p, q, .52, 2.42, 'Car glass', .010)
        F(-5.5, 5.5, .98, 1.05, 'Sign white', .004)
        F(-5.5, 5.5, 2.62, 2.66, 'Paint Bus', .004)
        for y in (-2, 0.0, 3.9):
            F(y - .05, y + .05, .80, .85, 'Lamp glass', .004)
        # mirrors
        d.tube([(s * 1.05, -5.55, 2.75), (s * 1.30, -5.85, 2.70), (s * 1.34, -5.88, 2.40)], .022, 'Black plastic', 8)
        d.box((s * 1.36, -5.88, 2.12), (.20, .10, .42), 'Black plastic')
        for yy, sg in ((-3.05, 0), (2.75, 0)):
            R = .58
            rows = [[(s * W * 1.002, yy + r_ * math.cos(a), .5 + r_ * math.sin(a)) for a in (math.pi * k / 16 for k in range(17))] for r_ in (R + .05, R)]
            d.grid(rows, 'Black plastic', flip=s > 0)
            d.grid([rows[1], [(p[0] - s * .4, p[1], p[2]) for p in rows[1]]], 'Trim', flip=s > 0)
    Y = -L - .006
    fx = lambda x0, x1, z0, z1, mat, e=0.0: d.face([(x0, Y - e, z0), (x1, Y - e, z0), (x1, Y - e, z1), (x0, Y - e, z1)], mat)
    fx(-1.08, 1.08, 1.05, 2.86, 'Black plastic')
    fx(-1.03, 1.03, 1.12, 2.42, 'Car glass', .004)
    fx(-.80, .80, 2.50, 2.80, 'Trim', .004)
    text3('HARMONI', (0, Y - .012, 2.65), .22, 'Paint yellow glow', (math.pi / 2, 0, 0), root)
    for s in (-1, 1):
        fx(*sorted((s * .62, s * 1.06)), .62, .84, 'Head lamp', .006)
        fx(*sorted((s * .62, s * 1.06)), .57, .61, 'Lamp glass', .008)
        d.box((s * .84, L + .004, .95), (.34, .02, .14), 'Tail lamp')
        d.tube([(s * .5, Y - .02, 1.16), (s * .1, Y - .02, 1.85)], .012, 'Black plastic', 6)
    d.box((0, -L - .01, .46), (2.1, .03, .20), 'Trim')
    d.box((0, L + .01, 1.95), (2.0, .02, .85), 'Car glass')
    for i in range(6):
        d.box((0, L + .01, .62 + i * .07), (1.2, .02, .03), 'Black plastic')
    for y in (-2.5, 1.8):
        d.box((0, y, H + .11), (1.7, 1.9, .20), 'Paint White')
    d.box((0, -L - .02, .50), (.46, .02, .15), 'Plate')
    text_plate('Bus', Vector((0, -L - .034, .50)), 'front', 'Plate black', root)
    d.object('Details', root)
    for i, y in enumerate((-3.05, 2.75)):
        for s in (-1, 1):
            w = Mesh()
            r = .485
            w.lathe((0, 0, 0), (s, 0, 0), [(-.14, r * .6), (-.145, r * .9), (-.11, r), (.11, r), (.145, r * .9), (.13, r * .62), (.06, r * .58), (.05, r * .35), (.10, r * .30), (.10, 0)], 'Rubber', 28)
            w.lathe((0, 0, 0), (s, 0, 0), [(.132, r * .62), (.08, r * .57), (.07, r * .36), (.12, r * .30), (.125, 0)], 'Steel', 28)
            for k in range(8):
                a = 2 * math.pi * k / 8
                w.lathe((s * .10, r * .25 * math.cos(a), r * .25 * math.sin(a)), (s, 0, 0), [(.0, .02), (.045, .018), (.046, 0)], 'Dark steel', 6, False)
            w.object('Wheel_' + 'FR'[i] + ('L' if s > 0 else 'R'), root, loc=(s * 1.09, y, r))
    contact(root, (W - .1, L - .15), .7, .88)
    return root


if __name__ == '__main__':
    name = next(a for a in sys.argv if a in CARS or a == 'Bus')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = bus() if name == 'Bus' else car(name, 2 if name in BLACK else 1)
    if name == 'Car_Target' and (MODELS / 'Passenger.glb').exists():
        import attach_passenger
        attach_passenger.run(root)
    export(name, [root])
