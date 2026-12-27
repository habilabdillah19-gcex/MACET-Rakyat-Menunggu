"""What people wear, and how skin, hair and fabrics are painted. No brands."""
from common import *
import bmesh
import numpy as np
from tailor import *
from paint import *
from gnm_head import Face, model


# ---- parts of the body that stay visible

def head(p, collar=.06):
    """Head and neck down to a little below the collar, with the eyes."""
    k = p.J['neck01']
    if p.face:
        g = model()['groups']
        p.finish(p.face.mesh('Head', g['skin'] > .5, ((0, k[1], k[2] - collar), (0, -.35, -1))), SKIN, levels=1)
        front = np.zeros(len(p.face.rest), bool)
        for e, r in p.face.eyes:
            front |= (np.linalg.norm(p.face.rest - e, axis=1) < r * 1.3) & (p.face.rest[:, 1] < e[1] + r * .25)
        p.finish(p.face.mesh('Eyes', (g['eye_exteriors'] > .5) & front), EYE, levels=1)
        if p.face.open:
            p.finish(p.face.teeth(), TEETH, levels=0)
            p.finish(p.face.mesh('Tongue', g['tongue'] > .5), TONGUE, levels=0)
        return
    top = np.isin(p.part, (0, 1, 2, 5)) & (p.rest[:, 2] > k[2] - .12)
    o = p.mesh('Head', top, [((0, k[1], k[2] - collar), (0, -.35, -1), {0, 1, 2, 5})])
    p.finish(o, SKIN, levels=2)
    e = p.mesh('Eyes', np.ones(len(p.rest), bool), group=lambda g: g in ('helper-l-eye', 'helper-r-eye'))
    p.finish(e, EYE, levels=1)


def hands(p, side, up=0., gid=SKIN, ease=0.):
    """The hand, and the arm up to this share of its length above the wrist."""
    n = 'LR'.index(side)
    a, d, l = p.arm(side)
    o = p.mesh('Hand' + side, np.isin(p.part, (1 + n, 6 + n)), [(a + d * l * (1 - up) - d * .03, -d, {1 + n, 6 + n})], relax=1 if ease else 0, ease=ease)
    p.finish(o, gid, levels=2 if not up else 1)


def feet(p, side, up=.16):
    """The foot, and the leg up to this height."""
    n = 'LR'.index(side)
    p.finish(p.mesh('Foot' + side, np.isin(p.part, (3 + n, 8 + n)), [((0, 0, up), (0, 0, 1), {3 + n, 8 + n})]), SKIN, levels=1)


def hijab(p):
    """A headscarf that falls over the shoulders and leaves the face free."""
    crown, front, back, half = skull(p)
    lips, k = lips_at(p), p.J['neck01']
    low = k[2] - .13
    keep = np.isin(p.part, (0, 1, 2, 5)) & (p.rest[:, 2] > low - .06)
    o = p.mesh('Hijab', keep, [((0, 0, low), (0, -.12, -1), {0, 1, 2, 5})], relax=22, ease=.024)
    r, c = attr(o, 'rest'), get(o.data)
    chin, brow = lips[2] - .056, brow_at(p)[2] + .030
    mid, tall = (chin + brow) / 2, (brow - chin) / 2
    face = (r[:, 1] < front + .062) & ((r[:, 0] / (half * .84)) ** 2 + ((r[:, 2] - mid) / tall) ** 2 < 1)
    trim(o, lambda i: not face[i])
    # it stands off the chest, and further from it towards the edge
    r, c = attr(o, 'rest'), get(o.data)
    n = np.empty(len(c) * 3, 'f')
    o.data.vertices.foreach_get('normal', n)
    put(o.data, c + n.reshape(-1, 3) * (.036 * np.clip((k[2] + .03 - r[:, 2]) / .10, 0, 1))[:, None])
    return p.finish(o, SCARF, thick=.003)


def trim(o, keep):
    """Takes away the vertices that fail the test."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not keep(v.index)], context='VERTS')
    bm.to_mesh(o.data)
    bm.free()


# ---- clothes that hang

def trousers(p, gid, ease=.017, loose=.07, hem=.075):
    hip = p.J['upperleg01.L'][2]
    legs = np.isin(p.part, (0, 3, 4)) & (p.rest[:, 2] < hip + .16)
    o = p.mesh('Trousers', legs, [((0, 0, hip + .09), (0, 0, 1), {0, 3, 4}), ((0, 0, hem), (0, 0, -1), {3, 4, 8, 9})], relax=7, ease=ease)
    # wider towards the hem than the leg itself
    r, c = attr(o, 'rest'), get(o.data)
    n = np.empty(len(c) * 3, 'f')
    o.data.vertices.foreach_get('normal', n)
    put(o.data, c + n.reshape(-1, 3) * (.014 * np.clip((p.J['lowerleg01.L'][2] - r[:, 2]) / .3, 0, 1))[:, None])
    p.hang(o, lambda r: np.clip((r[:, 2] - (hip + .06)) / .02, 0, 1), loose=loose, stiff=9, bend=.25)
    return p.finish(o, gid, thick=.004)


def top(p, gid, sleeve='long', ease=.020, loose=.07, hem=.02, over=(), slit=None, sleeveless=False, name='Top', stiff=12, bend=.4, collar=None, frames=26):
    hip, k = p.J['upperleg01.L'][2], p.J['neck01']
    keep = np.isin(p.part, (0, 1, 2, 5, 6, 7, 3, 4)) & (p.rest[:, 2] > hip - .20)
    cuts = [((0, 0, hip - hem), (0, 0, -1), {0, 3, 4}), ((0, k[1], k[2] + (.030 if not sleeveless else .012)), (0, -.35, 1), {0, 5})]
    for s, parts in (('L', {1, 6}), ('R', {2, 7})):
        a, d, l = p.arm(s)
        if sleeveless:
            x = 1 if s == 'L' else -1
            cuts.append(((a[0] - x * .012, 0, a[2]), (x, 0, -.12), {0, *parts}))
        else:
            cuts.append((a + d * (l - .012 if sleeve == 'long' else l * .43), d, parts))
    o = p.mesh(name, keep, cuts, relax=8, ease=ease, slit=slit)

    def pin(r):
        w = np.clip((r[:, 2] - (k[2] - .005)) / .02, 0, 1) * (abs(r[:, 0]) < .11)
        if slit:       # the zip keeps the edges from flying open
            w = np.maximum(w, .35 * (abs(r[:, 0]) < slit + .012) * (r[:, 1] < k[1]))
        # an open vest has nothing but the shoulders to hang on, and would slide into a rope
        return np.maximum(w, .35) if sleeveless else w
    p.hang(o, pin, loose=loose, stiff=stiff, bend=bend, inner=over, frames=frames)
    if sleeve == 'long' and not sleeveless:
        taper(p, o)
    if collar:
        neckband(p, o, gid, collar)
    return p.finish(o, gid, thick=.004)


def taper(p, o):
    """Sleeves narrow towards the wrist like an arm does, and gather in a cuff around it."""
    rest, co = attr(o, 'rest'), get(o.data).astype(float)
    step = lambda x: np.clip(x, 0, 1) ** 2 * (3 - 2 * np.clip(x, 0, 1))
    for s in 'LR':
        a, d, l = p.arm(s)
        t = (rest - a) @ d / l                    # 0 at the shoulder, about .52 at the elbow, 1 at the wrist
        on = (rest[:, 0] * (1 if s == 'L' else -1) > abs(a[0])) & (t > .1)
        for start, end, lo, hi in (('upperarm01', 'lowerarm01', 0, .5), ('lowerarm01', 'wrist', .5, 1.2)):
            q = on & (t > lo) & (t <= hi)
            u, w = p.H[f'{start}.{s}'], p.H[f'{end}.{s}']
            axis = (w - u) / np.linalg.norm(w - u)
            rel = co[q] - u
            along = (rel @ axis)[:, None] * axis
            r = np.linalg.norm(rel - along, axis=1)
            k = 1 - .20 * step((t[q] - .12) / .3) - .28 * step((t[q] - .5) / .33) - .25 * step((t[q] - .90) / .05)
            # never into the arm
            skin = p.part == 1 + 'LR'.index(s)
            ts = (p.rest[skin] - a) @ d / l
            rs = p.v[skin] - u
            rs = np.linalg.norm(rs - (rs @ axis)[:, None] * axis, axis=1)
            bins = np.linspace(lo, min(hi, 1), 9)
            thick = np.array([np.percentile(rs[abs(ts - b) < .05], 80) if (abs(ts - b) < .05).any() else 0 for b in bins])
            k = np.maximum(k, np.minimum(1, (np.interp(t[q], bins, thick) + .007) / np.maximum(r, 1e-6)))
            co[q] = u + along + (rel - along) * k[:, None]
    put(o.data, co)


def neckband(p, o, gid, kind):
    """kind: 'polo' folds over, 'stand' is the collar of a jacket."""
    rest, co = attr(o, 'rest'), get(o.data)
    ring = max(loops(o), key=lambda q: rest[q, 2].mean() if len(q) > 12 else -9)
    r, c = rest[ring], co[ring]
    for _ in range(6):
        r, c = [(np.roll(x, 1, 0) + x * 2 + np.roll(x, -1, 0)) / 4 for x in (r, c)]
    i = int(np.argmin(r[:, 1] + abs(r[:, 0]) * 2))          # start at the throat
    r, c = np.roll(r, -i, 0), np.roll(c, -i, 0)
    up = p.H['neck03'] - p.H['neck01']
    up /= np.linalg.norm(up)
    mid = c.mean(0)
    out = c - mid
    out -= up * (out @ up)[:, None]
    out /= np.linalg.norm(out, axis=1)[:, None]
    n = len(c)
    back = np.clip(1 - np.abs(np.arange(n) - n / 2) / (n / 2), 0, 1) ** .4      # 0 at the throat, 1 at the nape
    if kind == 'polo':
        rows = [(-.012, 0), (.012, .001), (.026, .002), (.031, .006), (.026, .011), (.004, .017), (-.020, .024), (-.028, .026), (-.027, .023), (-.004, .013)]
        gap = max(2, n // 40)
        keep = range(gap, n - gap)
    else:
        rows = [(-.012, 0), (.015, .001), (.040, .004), (.045, .007), (.041, .010), (.012, .009), (-.010, .009)]
        gap = 1
        keep = range(gap, n - gap)
    m = Mesh()
    grid = [[Vector(c[j] + up * (h * (.55 + .45 * back[j]) if h > 0 else h) + out[j] * w * (1 if kind == 'stand' else 1 + .5 * (1 - back[j]))) for j in keep] for h, w in rows]
    m.grid(grid, 'Black plastic')
    q = m.object('Collar', weld=False)
    q.data.materials.clear()
    q.data.attributes.new('rest', 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', np.concatenate([r[list(keep)] + (0, 0, 9 + h) for h, w in rows]).astype('f').ravel())     # 9 m up: painted as a collar
    q.data.attributes.new('info', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', np.tile((gid / 32, 0, 0, 1), len(q.data.vertices)).astype('f'))
    apply(q, 'SUBSURF', levels=1, render_levels=1)
    p.done.append(q)
    return q


# ---- shoes and sandals

def foot_shape(p, side, n=14):
    """Outline of the bare foot at rest: for each y from the heel to the toes the middle, half width and height."""
    i = 8 + 'LR'.index(side)
    v = p.rest[(p.part == i) & (np.arange(len(p.part)) < 13380)]
    v = v[v[:, 2] < .12]
    y = np.linspace(v[:, 1].max() + .004, v[:, 1].min() - .004, n)
    out = []
    for t in y:
        q = v[abs(v[:, 1] - t) < .022]
        lo, hi = q[:, 0].min(), q[:, 0].max()
        out.append((t, (lo + hi) / 2, (hi - lo) / 2, q[:, 2].max()))
    a = np.array(out)
    a[0, 2] *= .72
    a[-1, 2] *= .55
    a[1:-1, 1:] = (a[:-2, 1:] + 2 * a[1:-1, 1:] + a[2:, 1:]) / 4
    return a


def shoes(p, side, high=False):
    a = foot_shape(p, side)
    m = Mesh()
    n = 24
    rows = []
    H = len(a)
    for i, (y, x, w, h) in enumerate(a):
        t = i / (H - 1)
        h = min(h, .115 if high else .085) if t < .45 else h
        h = h * .92 + .014 + .006 * math.sin(math.pi * t)
        w = w + .007
        rows.append([Vector((x + w * math.copysign(abs(math.cos(b)) ** .8, math.cos(b)), y, -.012 + (h + .012) * max(0, math.sin(b)) ** .62)) for b in (math.pi * k / n for k in range(n + 1))])
    m.grid(rows, 'Black plastic', flip=True)
    m.face(rows[0], 'Black plastic')
    m.face(rows[-1][::-1], 'Black plastic')
    # sole, a little wider than the upper
    ring = [(x + w + .011, y) for y, x, w, h in a] + [(x - w - .011, y) for y, x, w, h in a[::-1]]
    c = np.array(ring)
    c = (np.roll(c, 1, 0) + 2 * c + np.roll(c, -1, 0)) / 4
    c[len(a) - 1:len(a) + 1, 1] -= .010
    m.grid([[Vector((*q, z)) for q in c * (1, 1) + (c - c.mean(0)) * k] for z, k in ((-.016, -.05), (-.014, 0), (.004, .004), (.010, -.03))], 'Black plastic', close=True, flip=True)
    m.face([Vector((*q, -.016)) for q in (c + (c - c.mean(0)) * -.05)], 'Black plastic')
    p.thing(m, 'Shoe' + side, SHOE, 'foot.' + side)


def sandals(p, side):
    """Sendal jepit: a flat rubber sole and the strap that starts between the toes."""
    from mathutils.bvhtree import BVHTree
    a = foot_shape(p, side)
    s = 1 if side == 'L' else -1
    m = Mesh()
    ring = [(x + w + .007, y) for y, x, w, h in a] + [(x - w - .007, y) for y, x, w, h in a[::-1]]
    c = np.array(ring)
    c = (np.roll(c, 1, 0) + 2 * c + np.roll(c, -1, 0)) / 4
    c[len(a) - 1:len(a) + 1, 1] -= .012
    c[[0, -1], 1] += .008
    rows = [[Vector((*q, z)) for q in c + (c - c.mean(0)) * k] for z, k in ((-.017, -.03), (-.015, 0), (-.009, .006), (-.0085, .002), (-.001, .004), (.001, -.03))]
    m.grid(rows, 'Black plastic', close=True, flip=True)
    m.face(rows[0], 'Black plastic')
    m.face(rows[-1][::-1], 'Black plastic')
    i = 8 + 'LR'.index(side)
    fs = [f for g, f in p.faces if g == 'body' and all(p.part[k] in (i, i - 5) for k in f)]
    tree = BVHTree.FromPolygons([tuple(v) for v in p.rest], fs)

    def over(x, y):
        hit = tree.ray_cast(Vector((x, y, .13)), Vector((0, 0, -1)))
        return hit[0].z if hit[0] is not None else 0
    y0, y1 = a[0, 0], a[-1, 0]
    at = lambda t: y0 + (y1 - y0) * t
    mid = lambda t: np.interp(t, np.linspace(0, 1, len(a)), a[:, 1])
    half = lambda t: np.interp(t, np.linspace(0, 1, len(a)), a[:, 2])
    knot = Vector((mid(.80) - s * half(.80) * .36, at(.80), 0))       # between the big toe and the next
    knot.z = max(over(knot.x, knot.y), .010) + .004
    m.tube([knot + Vector((0, -.004, -knot.z - .001)), knot + Vector((0, -.002, -.004)), knot], .0042, 'Black plastic', 8)
    for k in (-1, 1):
        end = Vector((mid(.42) + k * (half(.42) + .003), at(.42), -.002))
        path = []
        for j in range(12):
            t = j / 11
            q = knot.lerp(end, t)
            q.x += k * .010 * math.sin(math.pi * t)
            q.z = max(over(q.x, q.y) + .0035 if t < .93 else 0, -.002 if t > .9 else .004)
            path.append(q)
        z = np.array([q.z for q in path])
        for _ in range(2):
            z[1:-1] = (z[:-2] + 2 * z[1:-1] + z[2:]) / 4
        z = np.maximum(z, [over(q.x, q.y) + .002 if j < 10 else -1 for j, q in enumerate(path)])
        rows = []
        for j, q in enumerate(path):
            q = Vector((q.x, q.y, z[j]))
            d = (path[min(j + 1, 11)] - path[max(j - 1, 0)])
            d.z = z[min(j + 1, 11)] - z[max(j - 1, 0)]
            d.normalize()
            side_ = d.cross(Vector((0, 0, 1))).normalized()
            up = side_.cross(d).normalized()
            w = .0048 + .0032 * math.sin(math.pi * min(1, j / 11 * 1.15) * .5)
            rows.append([q + side_ * w * math.cos(b) + up * .0026 * math.sin(b) for b in (2 * math.pi * e / 8 for e in range(8))])
        m.grid(rows, 'Black plastic', close=True)
    p.thing(m, 'Sandal' + side, RUBBER, 'foot.' + side)


# ---- hats and bags

def skull(p):
    """Crown, front, back and half the width of the head."""
    if p.face:
        return p.face.skull
    v = p.rest[(p.region == 'head') & (np.arange(len(p.part)) < 13380)]
    return v[:, 2].max(), v[:, 1].min(), v[:, 1].max(), abs(v[v[:, 2] > v[:, 2].max() - .09][:, 0]).max()


def brow_at(p):
    return p.face.brow if p.face else (p.rest[:13380] * p.brows[:13380, None]).sum(0) / p.brows[:13380].sum()


def lips_at(p):
    return p.face.lips if p.face else (p.rest * p.lips[:, None]).sum(0) / p.lips.sum()


def eyes_at(p):
    """Middle and radius of both eyes."""
    if p.face:
        return p.face.eyes
    out = []
    for g in ('helper-l-eye', 'helper-r-eye'):
        i = sorted({k for q, f in p.faces if q == g for k in f})
        out.append(((p.rest[i].min(0) + p.rest[i].max(0)) / 2, (p.rest[i].max(0) - p.rest[i].min(0))[0] / 2))
    return out


def cap(p):
    """A soft cap with six panels and a curved peak, pulled down to the brows."""
    crown, front, back, half = skull(p)
    b = brow_at(p)
    from mathutils.bvhtree import BVHTree
    tree = p.face.tree() if p.face else BVHTree.FromPolygons([tuple(v) for v in p.rest], [f for g, f in p.faces if g == 'body' and all(p.part[i] == 5 for i in f)])
    c = Vector((0, (front + back) / 2 + .004, b[2] + .020))
    n, k = 48, 12
    rows = []
    for i in range(k + 1):
        e = math.pi / 2 * i / k
        row = []
        for j in range(n):
            a = 2 * math.pi * j / n
            d = Vector((math.cos(e) * math.sin(a), -math.cos(e) * math.cos(a), math.sin(e)))
            base = c + Vector((0, 0, .010 * math.cos(a) - .004))        # higher in front than at the nape
            hit = tree.ray_cast(base, d)
            r = (hit[3] if hit[0] is not None else .1)
            row.append((base, d, r))
        rows.append(row)
    R = np.array([[q[2] for q in row] for row in rows])
    for _ in range(4):
        R = (R + np.roll(R, 1, 1) + np.roll(R, -1, 1)) / 3
    R[1:-1] = (R[:-2] + 2 * R[1:-1] + R[2:]) / 4
    R[-1] = R[-1].mean()
    lift = np.array([.006 + .013 * math.sin(math.pi / 2 * min(1, i / k * 1.6)) for i in range(k + 1)])[:, None]
    seam = np.array([.0016 * abs(math.cos(j / n * 2 * math.pi * 3)) ** .3 for j in range(n)])[None, :]
    front_up = np.array([.010 * max(0, math.cos(2 * math.pi * j / n)) ** 2 for j in range(n)])[None, :] * np.sin(np.linspace(0, math.pi, k + 1))[:, None]
    R = R + lift + seam * np.linspace(1, .2, k + 1)[:, None] + front_up
    g = [[rows[i][j][0] + rows[i][j][1] * R[i, j] for j in range(n)] for i in range(k + 1)]
    m = Mesh()
    m.grid(g, 'Black plastic', close=True)
    m.grid([[q + (c - q) * .035 for q in g[0]], g[0]], 'Black plastic', close=True, flip=True)
    # peak
    rows = []
    N = 16
    for r in range(7):
        t = r / 6
        row = []
        for i in range(N + 1):
            a = -1.05 + 2.1 * i / N
            j = a / (2 * math.pi) * n
            j0 = math.floor(j)
            q = g[0][j0 % n].lerp(g[0][(j0 + 1) % n], j - j0)
            reach = .072 * math.cos(a / 1.05 * math.pi / 2) ** .6
            q = q + (c - q) * .05 * (1 - t)
            row.append(q + Vector((q.x * .10 * t, -reach * t, .006 - .016 * t * t * 1.0 - .30 * q.x * q.x * (3 + 9 * t))))
        rows.append(row)
    under = [[q + Vector((0, 0, -.0035)) for q in r] for r in rows]
    m.grid(rows, 'Black plastic', flip=True)
    m.grid(under, 'Black plastic')
    m.grid([rows[-1], under[-1]], 'Black plastic', flip=True)
    m.ellipsoid(g[-1][0], (.006, .006, .004), 'Black plastic', 10, 6)
    o = p.thing(m, 'Cap', CAP, 'head')
    apply(o, 'SUBSURF', levels=1, render_levels=1)
    return o


def band(p, objs, a, b, width, lift=.004, name='Strap', thick=.0025):
    """A flat strap pulled round the body in the plane through a and b, over what the person wears."""
    a, b = Vector(a), Vector(b)
    u = (b - a).normalized()
    w = Vector((0, 1, 0))
    w = (w - u * w.dot(u)).normalized()
    n = u.cross(w)
    v = np.concatenate([get(o.data) for o in objs])
    d = (v - np.array(a)) @ np.array(n)
    near = v[(abs(d) < .02)]
    P = np.stack([(near - np.array(a)) @ np.array(u), (near - np.array(a)) @ np.array(w)], 1)
    P = P[(P[:, 0] > -.10) & (P[:, 0] < (b - a).length + .10)]
    q = sorted(map(tuple, P))
    cross = lambda o, a, b: (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    def chain(q):
        h = []
        for x in q:
            while len(h) > 1 and cross(h[-2], h[-1], x) <= 0:
                h.pop()
            h.append(x)
        return h[:-1]
    hull = np.array(chain(q) + chain(q[::-1]))
    L = np.linalg.norm(np.roll(hull, -1, 0) - hull, axis=1)
    s = np.concatenate([[0], np.cumsum(L)])
    t = np.linspace(0, s[-1], 72, endpoint=False)
    H = np.vstack([hull, hull[:1]])
    c = np.stack([np.interp(t, s, H[:, k]) for k in (0, 1)], 1)
    for _ in range(3):
        c = (np.roll(c, 1, 0) + 2 * c + np.roll(c, -1, 0)) / 4
    out = c - c.mean(0)
    out /= np.linalg.norm(out, axis=1)[:, None]
    c = c + out * lift
    at = lambda i, k, h: a + u * float(c[i, 0] + out[i, 0] * h) + w * float(c[i, 1] + out[i, 1] * h) + n * k
    m = Mesh()
    m.grid([[at(i, k, h) for i in range(len(c))] for k, h in ((-width / 2, 0), (-width / 2, thick), (0, thick * 1.2), (width / 2, thick), (width / 2, 0))], 'Black plastic', close=True, flip=True)
    p.thing(m, name, BAG)
    return a + u * float(c[:, 0].max()), n


def bag(p, at, size, turn=0., tilt=0.):
    """A soft sling bag with a flap and a zip."""
    m = Mesh()
    R = Matrix.Rotation(turn, 3, 'Z') @ Matrix.Rotation(tilt, 3, 'Y')
    w, d, h = size
    rows = []
    for t, k in ((-1, .55), (-.93, .86), (-.75, 1), (0, 1.06), (.75, .98), (.93, .84), (1, .5)):
        rows.append([Vector(at) + R @ Vector((w / 2 * k ** .35 * math.copysign(abs(math.cos(a)) ** .35, math.cos(a)), d / 2 * k * math.copysign(abs(math.sin(a)) ** .5, math.sin(a)), h / 2 * t)) for a in (2 * math.pi * i / 28 for i in range(28))])
    m.grid(rows, 'Black plastic', close=True)
    m.face(rows[0][::-1], 'Black plastic')
    m.face(rows[-1], 'Black plastic')
    fl = [[Vector(at) + R @ Vector((w * .5 * x, -d / 2 * (1.10 + .02 * r) if r else 0, h * (.505 - .5 * r / 5) if r else h * .515)) for x in np.linspace(-1, 1, 9)] for r in range(6)]
    m.grid(fl, 'Black plastic', flip=True)
    m.grid([[q + R @ Vector((0, .006, 0)) for q in r] for r in fl[1:]], 'Black plastic')
    p.thing(m, 'Bag', BAG)


# ---- paint

def painter(p, look):
    """look: tone (skin colour), old, beard, hair, and for each fabric a dict with its colours."""
    J = p.J
    lips, brow, eyes = lips_at(p), brow_at(p), dict(enumerate(eyes_at(p)))
    crown, front, back, half = skull(p)
    hip, knee, ankle = (J[k + '.L'] for k in ('upperleg01', 'lowerleg01', 'foot'))
    neck = J['neck01']
    arms = {s: p.arm(s) for s in 'LR'}
    v3 = lambda c: np.array(c, float)[None, :]
    old = look.get('old', 0.)

    def leg(P):
        """Angle around the leg (0 front, a quarter turn outside) and the radius there."""
        s = np.sign(P[:, 0])
        z = P[:, 2]
        ax = np.interp(z, [ankle[2], knee[2], hip[2]], [ankle[0], knee[0], hip[0]])
        ay = np.interp(z, [ankle[2], knee[2], hip[2]], [ankle[1], knee[1], hip[1]])
        dx, dy = s * P[:, 0] - ax, P[:, 1] - ay
        return np.arctan2(dx, -dy), np.hypot(dx, dy)

    def sleeve(P):
        """Metres along the arm from the shoulder, and whether the place is on an arm at all."""
        t, off = np.full(len(P), -1.), np.full(len(P), 9.)
        for s, (a, d, l) in arms.items():
            q = (P - a) @ d
            o = np.linalg.norm(P - a - np.outer(q, d), axis=1)
            m = (o < .12) & (q > 0) & (P[:, 0] * (1 if s == 'L' else -1) > abs(a[0]) - .01)
            t[m], off[m] = q[m], o[m]
        return t, off

    def skin(P, lip, brw, op):
        base = np.array(look['tone'], float)
        n1, n2, n3 = noise(P, .035, 3, 3), noise(P, .009, 4, 2), noise(P, .0022, 5, 2)
        c = base * (.84 + .32 * n1)[:, None] * (.93 + .14 * n2)[:, None]
        c *= 1 + (n3 - .5)[:, None] * v3((.10, .14, .16))
        h = .00035 * (n3 - .5) + .0003 * (n2 - .5)
        rough = .50 + .12 * n2
        face = ramp(P[:, 2], lips[2] - .06, lips[2] - .03)
        # blood under the skin: nose, cheeks, ears, knuckles
        near = lambda q, r: np.exp(-((P - q) ** 2).sum(1) / r ** 2)
        nose = near(np.array((0, front, (lips[2] + brow[2]) / 2 - .004)), .020)
        warm = nose + .7 * near(np.array((.036, front + .032, lips[2] + .034)), .022) + .7 * near(np.array((-.036, front + .032, lips[2] + .034)), .022) + .6 * ramp(abs(P[:, 0]), half - .004, half + .006) * face
        c *= 1 + warm[:, None] * v3((.16, -.05, -.10))
        rough -= .10 * nose + .06 * ramp(P[:, 2], brow[2] + .008, brow[2] + .03) * face
        socket = sum(np.exp(-np.maximum(0, np.linalg.norm((P - e) * (1, .8, 1.15), axis=1) - r) ** 2 / .009 ** 2) for e, r in eyes.values())
        c *= 1 - np.minimum(1, socket)[:, None] * v3((.26, .32, .30)) * (1 + .3 * old)
        lash = sum(np.exp(-np.maximum(0, np.linalg.norm(P - e, axis=1) - r * 1.0) ** 2 / .0013 ** 2) for e, r in eyes.values())
        c *= 1 - .82 * np.minimum(1, lash)[:, None]
        L = ramp(lip, .30, .62)
        c = c * (1 - L[:, None]) + v3((base[0] * .82, base[1] * .56, base[2] * .62)) * (.85 + .3 * noise(P, (.0016, .01, .01), 8))[:, None] * L[:, None]
        rough -= .14 * L
        # the line between the lips
        mouth = line(P[:, 2] - lips[2], .0008, .0018) * (abs(P[:, 0]) < .025) * L
        c *= 1 - .6 * mouth[:, None]
        hairs = noise(P, (.0011, .006, .0045), 11, 2)
        thin = look.get('brow', 0.)
        B = ramp(brw + .35 * (hairs - .5), .34 + .36 * thin, .62 + .30 * thin) * (P[:, 2] > brow[2] - .012)
        if p.face:          # single hairs with skin between them
            B *= .30 + .62 * ramp(hairs, .30, .62)
        dark = np.array((.012, .009, .008)) if old < .5 else np.array((.07, .065, .06))
        c = c * (1 - .88 * B[:, None]) + dark * .88 * B[:, None]
        # stubble around the mouth and on the jaw
        jaw = ramp(-P[:, 2], -lips[2] - .018, -lips[2] - .004) * ramp(P[:, 1], front - .01, front + .02) * (P[:, 2] > lips[2] - .075) * ramp(-P[:, 1], -(front + .11), -(front + .07))
        lipup = np.exp(-((P[:, 2] - lips[2] - .013) / .007) ** 2) * (abs(P[:, 0]) < .030) * (P[:, 1] < front + .035)
        chin = np.exp(-((P[:, 2] - lips[2] + .032) / .016) ** 2) * (abs(P[:, 0]) < .022) * (P[:, 1] < front + .045)
        beard = look.get('beard', .3) * np.clip(.45 * jaw + lipup + .9 * chin, 0, 1) * (1 - L) * (.20 + 1.15 * ramp(noise(P, (.0010, .0010, .0028), 12, 2), .30, .75))
        c = c * (1 - .8 * np.clip(beard, 0, 1)[:, None]) + dark * .8 * np.clip(beard, 0, 1)[:, None]
        # wrinkles
        if old:
            wave = P[:, 2] + .0025 * np.sin(P[:, 0] * 70) + .004 * noise(P, .03, 14)
            brow_lines = np.maximum(0, np.sin(wave * 2 * np.pi / .0095)) ** 6 * ramp(P[:, 2], brow[2] + .010, brow[2] + .018) * ramp(-P[:, 2], -brow[2] - .055, -brow[2] - .04) * (P[:, 1] < front + .07)
            side = sum(np.maximum(0, np.sin(np.arctan2(P[:, 2] - e[2], np.sign(e[0]) * P[:, 0] - abs(e[0])) * 14)) ** 5 * np.exp(-((np.linalg.norm(P[:, [0, 2]] - e[[0, 2]], axis=1) - .028) / .008) ** 2) * (np.sign(e[0]) * P[:, 0] > abs(e[0]) + .012) for e, r in eyes.values())
            necks = np.maximum(0, np.sin(P[:, 2] * 2 * np.pi / .017 + 3 * n1)) ** 8 * (P[:, 2] < lips[2] - .05) * (P[:, 2] > neck[2] - .02)
            w = np.clip(brow_lines + .8 * side + .6 * necks, 0, 1) * old
            h -= .0011 * w
            c *= 1 - .30 * w[:, None]
        # short hair above the hairline
        t = np.clip((P[:, 1] - front) / (back - front) * 2.2 - .55, 0, 1)
        low = crown - (.050 + .135 * t * t * (3 - 2 * t)) + .010 * (noise(P, .012, 15, 2) - .5)
        ear = (abs(P[:, 0]) > half + .001) & (P[:, 2] < crown - .075)
        K = ramp(P[:, 2] - low, -.004, .012) * ~ear * look.get('hair', 1.)
        strand = noise(P, (.0016, .010, .012), 16, 2)
        grey = look.get('grey', 0.)
        tint = np.array((.010, .008, .007))[None, :] * (1 - grey) + v3((.16, .155, .15)) * grey
        c = c * (1 - K[:, None]) + tint * (.4 + 1.5 * strand)[:, None] * K[:, None]
        h += .0016 * strand * K
        rough = rough * (1 - K) + (.42 + .2 * strand) * K
        # sun on the arms, dust on the feet
        t_, _ = sleeve(P)
        c *= 1 - .12 * (t_ > .05)[:, None]
        foot = P[:, 2] < .16
        dust = foot * (.25 + .5 * noise(P, .02, 17, 2)) * ramp(-P[:, 2], -.09, -.0)
        c = c * (1 - .45 * dust[:, None]) + v3((.24, .19, .14)) * .45 * dust[:, None]
        rough += .2 * dust
        nail = 0
        c *= (.42 + .58 * op ** .8)[:, None] ** v3((.75, 1.0, 1.1))
        return c, h, rough

    def eye(P, *_):
        c, rough = np.zeros((len(P), 3)), np.full(len(P), .12)
        for e, r in eyes.values():
            d = P - e
            l = np.linalg.norm(d, axis=1)
            m = l < r * 1.35
            a = np.arccos(np.clip(-d[m, 1] / l[m], -1, 1))
            ang = np.arctan2(d[m, 2], d[m, 0])
            white = v3((.64, .56, .50)) * (1 - .35 * ramp(d[m, 2], 0, r * .7))[:, None]
            fibre = .6 + .8 * noise(np.stack([ang * 6, a * 4, a * 0], 1), 1., 3, 2)
            iris = v3((.075, .032, .014)) * fibre[:, None] * (1 - .6 * ramp(a, .38, .50))[:, None]
            k = ramp(a, .47, .54)[:, None]
            q = iris * (1 - k) + white * k
            k = ramp(a, .17, .21)[:, None]
            c[m] = q * k + .002 * (1 - k)
        return c, np.zeros(len(P)), rough

    def mouth_inside(P, op, g):
        tone = v3((.50, .43, .33)) if g == TEETH else v3((.24, .070, .060))
        deep = ramp(P[:, 1], front + .022, front + .055)      # it is dark behind the front teeth
        # a gap every 7 to 8 mm, narrower at the sides
        gap = np.exp(-((((np.abs(P[:, 0]) ** .93 / .0072) + .5) % 1 - .5) / .07) ** 2) * (g == TEETH)
        c = tone * (.85 + .3 * noise(P, .004, 71, 2) - .45 * gap)[:, None] * (1 - .85 * deep)[:, None] * (.35 + .65 * op)[:, None]
        return c, .0003 * noise(P, .002, 72), np.full(len(P), .22)

    def cloth(P, s, op):
        """Every woven fabric: uneven dye, wear on the edges, fine relief."""
        n1, n2, n3 = noise(P, .11, 21, 3), noise(P, .012, 22, 2), noise(P, .0028, 23, 2)
        shade = (.80 + .40 * n1) * (.93 + .14 * n2) * (.90 + .20 * n3)
        return shade * (.35 + .65 * op ** .9), .0005 * (n3 - .5) + .0007 * (n2 - .5), n1, n2, n3

    def folds(P, across, size, seed):
        """Sharp creases a few centimetres apart, lying across an axis. 1 on the ridge."""
        k = noise(P, tuple(size if i == across else size * 3.2 for i in range(3)), seed, 2)
        return (1 - np.minimum(1, abs(k - .5) * 5.5)) ** 2.2

    def stitch(along, across, at, thread, c, h):
        """A seam with its thread. across: metres from the seam."""
        g = line(across - at, .0007, .0010) * ((along * 230) % 1 < .66)
        c = c * (1 - .85 * g[:, None]) + v3(thread) * .85 * g[:, None]
        return c, h + .0005 * g

    def legs(P, op, s, jeans):
        shade, h, n1, n2, n3 = cloth(P, s, op)
        a, r = leg(P)
        z = P[:, 2]
        c = v3(s['color']) * shade[:, None]
        # cloth bunches up on the shoe, behind the knee and at the groin
        end = s.get('end', .075)
        near = lambda q, w: np.exp(-((z - q) / w) ** 2)
        bunch = np.clip(near(end + .06, .085) + near(knee[2], .075) * (.45 + .55 * (np.cos(a) < 0)) + .8 * near(hip[2] - .05, .065), 0, 1)
        fold = folds(P, 2, .021, 34) * bunch
        h += .0040 * fold
        c *= (1 + .30 * fold - .16 * bunch)[:, None]
        out, inn = (a - np.pi / 2) * r, (a + np.pi / 2) * r
        inn[z > hip[2] - .09] = 1
        frontal = np.cos(a)
        if jeans:
            twill = noise(P, (.0016, .0016, .010), 31, 2)
            thigh = np.exp(-((z - (knee[2] + .20)) / .16) ** 2) * np.maximum(0, frontal) ** 1.5
            kneecap = np.exp(-((z - knee[2]) / .07) ** 2) * np.maximum(0, frontal) ** 2
            seat = np.exp(-((z - hip[2]) / .08) ** 2) * np.maximum(0, -frontal) ** 2
            whisk = np.maximum(0, np.sin((z + .35 * abs(P[:, 0]) + .012 * n1) * 2 * np.pi / .034)) ** 3 * np.exp(-((z - hip[2] + .04) / .05) ** 2) * np.maximum(0, frontal)
            back_knee = np.maximum(0, np.sin((z + .01 * n1) * 2 * np.pi / .028)) ** 3 * np.exp(-((z - knee[2]) / .06) ** 2) * np.maximum(0, -frontal)
            f = np.clip((thigh + .9 * kneecap + .6 * seat) * (.55 + .7 * n1) + .5 * whisk + .5 * back_knee, 0, 1)
            c = c * (1 - .75 * f[:, None]) + v3(s['worn']) * shade[:, None] * .75 * f[:, None]
            c *= (.72 + .56 * twill)[:, None]
            h += .0004 * twill
        else:
            crease = line(a * r, .0015, .004) * (z < hip[2] - .1)
            h += .0010 * crease
            c *= (1 + .10 * crease)[:, None]
        for d in (out, inn):
            ridge = line(d, .0008, .0016)
            h -= .0014 * ridge
            c *= (1 - .45 * ridge)[:, None]
            if jeans:
                rub = np.exp(-(d / .005) ** 2)
                c *= (1 + .35 * rub * n3)[:, None]
                c, h = stitch(z, d, .0055, s['thread'], c, h)
        # slanted pockets in front, patch pockets behind, fly
        x = abs(P[:, 0])
        slant = (x - (hip[0] + .000)) * .8 + (z - (hip[2] + .045)) * .6
        on = (frontal > .1) & (z > hip[2] - .035) & (z < hip[2] + .075) & (x > hip[0] - .055)
        c *= (1 - .5 * line(slant, .0010, .0015) * on)[:, None]
        h -= .0015 * line(slant, .0010, .0015) * on
        c, h = stitch(z, np.where(on, slant, 1), -.005, s['thread'], c, h)
        px, pz = x - (hip[0] - .012), z - (hip[2] - .010)
        edge = np.maximum(abs(px) - .064, np.maximum(pz - .070, -pz - .070 + .30 * (.064 - abs(px)) * 0 - .25 * abs(px) * -1))
        on = (frontal < -.35)
        c *= (1 - .45 * line(edge, .0008, .0014) * on)[:, None]
        h += (.0012 * (1 - ramp(edge, -.0005, .0005))) * on
        c, h = stitch(z + x, np.where(on, edge, 1), -.004, s['thread'], c, h)
        fly = (abs(P[:, 0]) < .1) & (P[:, 1] < hip[1]) & (z > hip[2] - .03)
        c *= (1 - .5 * line(np.where(fly, P[:, 0], 1), .0010, .0015))[:, None]
        # hem: a turned edge that rubs on the ground
        low = z - end
        c, h = stitch(a * r, low, .020, s['thread'], c, h)
        h += .0011 * (1 - ramp(low, .0215, .0235))
        dirt = ramp(-z, -.30, -.09) * (.35 + .8 * noise(P, .04, 33, 3))
        if 'cargo' in s:       # big pockets with a flap on the outside of the thigh
            px, pz = out, z - (hip[2] - .24)
            e = np.maximum(abs(px) - .075, abs(pz) - .085)
            f = np.maximum(abs(px) - .079, abs(pz - .066) - .026)
            h += .0040 * (1 - ramp(e, -.0015, .0004)) + .0028 * (1 - ramp(f, -.0015, .0004))
            c *= (1 - .45 * line(e, .0010, .0022) - .5 * line(f, .0010, .0022))[:, None]
            c, h = stitch(z + px, f, -.005, s['thread'], c, h)
        c = c * (1 - .38 * dirt[:, None]) + v3((.20, .16, .12)) * shade[:, None] * .38 * dirt[:, None]
        return c, h, .84 + .10 * n3

    def torso(P, op, s, gid):
        collar = P[:, 2] > 5
        P = P.copy()
        P[collar, 2] -= 9
        shade, h, n1, n2, n3 = cloth(P, s, op)
        t, off = sleeve(P)
        arm = t > .015
        z, x = P[:, 2], P[:, 0]
        fr = P[:, 1] < neck[1] - .005
        c = np.repeat(v3(s['color']), len(P), 0)
        rough = np.full(len(P), .88)
        length = arms['L'][2]
        if gid == POLO or gid == SHIRT:
            if 'stripes' in s:
                u = np.where(arm, t * .9 + .013, z)
                k = (u / s.get('pitch', .052)) % 1
                for a0, a1, col in s['stripes']:
                    m = ramp(k, a0 - .02, a0 + .01) * (1 - ramp(k, a1 - .01, a1 + .02))
                    c = c * (1 - m[:, None]) + v3(col) * m[:, None]
            if 'print' in s:       # batik-like: rings and leaves in rows
                q = np.stack([np.where(arm, off * 6.28, x) / .075, np.where(arm, t, z) / .075], 1)
                q[:, 0] += .5 * (np.floor(q[:, 1]) % 2)
                f = q - np.floor(q) - .5
                r = np.hypot(f[:, 0], f[:, 1])
                an = np.arctan2(f[:, 1], f[:, 0])
                pat = np.clip(line(r - .30 - .05 * np.cos(an * 8), .02, .03) + (r < .13 + .05 * np.cos(an * 5)) + line(abs(f[:, 0]) + abs(f[:, 1]) - .62, .015, .03), 0, 1)
                c = c * (1 - .85 * pat[:, None]) + v3(s['print']) * .85 * pat[:, None]
            if gid == POLO:
                c[collar] = s.get('collar', s['color'])
                pl = fr & (abs(x) < .017) & (z > neck[2] - .155) & ~collar
                c[pl] = s.get('collar', s['color'])
                edge = np.where(fr & (z > neck[2] - .155), abs(x) - .017, 1)
                h -= .0012 * line(edge, .0008, .0012)
                c *= (1 - .4 * line(edge, .0008, .0012))[:, None]
                for k in range(3):
                    d = np.hypot(x, z - (neck[2] - .035 - .045 * k))
                    b = fr * (1 - ramp(d, .0050, .0062))
                    c = c * (1 - b[:, None]) + v3((.62, .60, .55)) * b[:, None]
                    h += .0014 * b
                    rough = rough * (1 - b) + .35 * b
            knit = noise(P, (.0022, .0022, .0014), 41)
            h += .0004 * knit
            sweat = np.exp(-((np.where(arm, t, 1) - .02) / .06) ** 2) * (off < .1) + .6 * np.exp(-(x / .07) ** 2 - ((z - neck[2] + .16) / .12) ** 2) * ~fr
            shade *= 1 - .22 * np.clip(sweat, 0, 1) * n1
        elif gid == SUIT:           # jacket with lapels over a shirt and a tie, all drawn on one cloth
            button = neck[2] - .30
            up = np.clip((z - button) / (neck[2] - button), 0, 1.3)
            front_ = fr & ~arm & ~collar
            v = np.where(front_, abs(x) - .062 * up, 1)             # below 0 the shirt shows
            wide = .058 * np.clip(up * 1.9, 0, 1) * np.where(z > neck[2] - .055, .74, 1)
            lapel = np.where(front_, v - wide, 1)
            shirt = 1 - ramp(v, -.0012, .0004)
            tie = shirt * (1 - ramp(abs(x) - (.017 + .013 * np.clip(1 - up, 0, 1)), -.0008, .0008))
            weave = noise(P, (.0016, .0016, .0016), 46)
            c = c * (.86 + .28 * weave)[:, None]
            c = c * (1 - shirt[:, None]) + v3(s['shirt']) * shirt[:, None]
            stripe = ((x + z) / .021) % 1 < .22
            c = c * (1 - tie[:, None]) + (v3(s['tie']) * np.where(stripe, 1.9, 1.)[:, None]) * tie[:, None]
            c[collar] = s['shirt']
            on = (v > 0) & (z > button - .004)
            h += .0024 * (1 - ramp(lapel, -.0014, .0004)) * on + .0016 * tie - .0030 * shirt
            shade *= 1 - .60 * line(lapel, .0010, .0030) * on - .55 * line(v - .001, .0008, .0030) * (z > button)
            notch = line(z - (neck[2] - .055) - .35 * (abs(x) - .06), .0011, .0016) * on * (lapel < 0) * (v > .012)
            shade *= 1 - .6 * notch
            h -= .0016 * notch
            closing = np.where(front_ & (z < button), x - .012, 1)
            shade *= 1 - .5 * line(closing, .0010, .0020)
            h -= .0014 * line(closing, .0010, .0020)
            for k in range(2):
                b = front_ * (1 - ramp(np.hypot(x + .004, z - (button - .012 - .10 * k)), .0075, .0088))
                c = c * (1 - b[:, None]) + v3((.010, .010, .012)) * b[:, None]
                h += .0018 * b
                rough = rough * (1 - b) + .3 * b
            # a white handkerchief in the breast pocket
            px, pz = x - .098, z - (neck[2] - .165)
            on = front_ & (abs(px) < .034)
            shade *= 1 - .5 * line(np.where(on, pz, 1), .0010, .0018)
            m = on & (abs(px) < .025) & (pz > 0) & (pz < .014 - .22 * abs(px))
            c[m] = s['shirt']
            shade = np.where(shirt > .5, .5 + .5 * shade, np.where(collar, .85 + .15 * shade, shade))
            rough = np.where(tie > .5, .50, rough)
        else:                       # jacket or vest in nylon
            yoke = z > neck[2] - .085 + .25 * abs(x) * 0
            if 'yoke' in s:
                m = (yoke & ~arm) | (arm & (t < .10))
                c[m] = s['yoke']
                e = np.where(arm, t - .10, neck[2] - .085 - z)
                h -= .0014 * line(e, .0009, .0014)
                shade *= 1 - .4 * line(e, .0009, .0014)
                c, h = stitch(x + t, e, .005, np.array(s['color']) * 1.5, c, h)
            if 'cuff' in s:
                c[arm & (t > length - .075)] = s['cuff']
            c[collar] = s.get('yoke', s['color'])
            if 'flash' in s:       # reflective tape
                for m in (~arm & (abs(z - (neck[2] - .235)) < .021), arm & (abs(t - .20) < .018)):
                    c[m] = np.array(s['flash']) * (.85 + .3 * n3[m])[:, None]
                    rough[m] = .32
                    h[m] += .0006
                    shade[m] = shade[m] * .5 + .5
            cr = noise(P, (.030, .030, .011), 43, 3)
            h += .0022 * (cr - .5)
            shade *= .88 + .24 * cr
            rough = np.where(rough == .88, .50 + .16 * n2, rough)
            # zip
            gap = s.get('gap', 0.)
            zz = fr & ~arm
            d = np.where(zz, abs(x) - gap, 1)
            tape = 1 - ramp(abs(d), .008, .010)
            c = c * (1 - tape[:, None]) + v3(s.get('zip', (.015, .015, .015))) * tape[:, None]
            teeth = line(d, .0022, .0010)
            c = c * (1 - teeth[:, None]) + v3((.42, .40, .36)) * teeth[:, None]
            h += .0014 * teeth - .0010 * line(abs(d) - .010, .0006, .001)
            # pockets with a flap
            for pz, pw, ph in s.get('pockets', ((hip[2] + .10, .058, .062),)):
                px = abs(x) - (gap + .034 + pw)
                e = np.maximum(abs(px) - pw, abs(z - pz) - ph)
                on = fr & ~arm
                h += .0020 * (1 - ramp(e, -.0012, .0004)) * on
                shade *= 1 - .45 * line(e, .0009, .0016) * on
                f = np.maximum(abs(px) - pw - .003, abs(z - (pz + ph - .012)) - .020)
                h += .0020 * (1 - ramp(f, -.0012, .0004)) * on
                shade *= 1 - .5 * line(f, .0009, .0016) * on
                c, h = stitch(z + x, np.where(on, e, 1), -.004, np.array(s['color']) * 1.8 + .01, c, h)
        # creases: rings inside the elbow, a gather above the hem, drag lines from the armpit
        elbow = np.exp(-((t - length * .53) / .055) ** 2) * arm
        gather = np.exp(-((z - hip[2] - .07) / .075) ** 2) * ~arm * ~collar
        pit = np.exp(-((np.hypot(abs(x) - abs(arms['L'][0][0]) + .03, z - arms['L'][0][2] + .09)) / .085) ** 2) * ~collar
        lean_ = np.stack([x, P[:, 1], z - .55 * abs(x)], 1)
        fold = np.clip(folds(np.stack([P[:, 1], P[:, 1], t], 1), 2, .017, 48) * elbow + folds(P, 2, .024, 49) * gather + folds(lean_, 2, .026, 50) * pit, 0, 1)
        h += .0038 * fold * (gid != SUIT)
        shade = shade * (1 + (.26 * fold - .13 * np.clip(elbow + gather + pit, 0, 1)) * (gid != SUIT))
        # the sun takes the colour out of the shoulders and the back
        fade = ramp(z, neck[2] - .20, neck[2] - .02) * ~collar * (.35 + .8 * n1) * s.get('fade', .22) * (gid != SUIT)
        c = c * (1 - fade[:, None]) + (c.mean(1, keepdims=True) * .6 + .10) * fade[:, None]
        if gid in (POLO, SHIRT):          # damp between the shoulder blades and under the arms
            damp = np.clip(np.exp(-(x / .085) ** 2 - ((z - neck[2] + .17) / .13) ** 2) * ~fr * ~arm + .9 * np.exp(-(np.hypot(abs(x) - abs(arms['L'][0][0]) + .01, z - arms['L'][0][2] + .07) / .05) ** 2), 0, 1) * ramp(n1 + .3 * n2, .35, .75)
            shade *= 1 - .30 * damp
        # seams of the shoulder, the sides and the edges
        sh = np.where(off < .14, t - .012, 1)
        h -= .0013 * line(sh, .0009, .0015)
        shade *= 1 - .35 * line(sh, .0009, .0015)
        sd = np.where(~arm & (abs(x) > .10), P[:, 1] - neck[1] - .01, 1)
        h -= .0012 * line(sd, .0009, .0015)
        shade *= 1 - .30 * line(sd, .0009, .0015)
        end = np.where(arm, (length - .012 if s.get('long') else length * .43) - t, z - (hip[2] - s.get('hem', .02)))
        c, h = stitch(x + z, end, .018, np.clip(np.array(s['color']) * .55, 0, 1), c, h)
        h += .0010 * (1 - ramp(end, .0195, .0215))
        dust = ramp(-z, -(hip[2] + .10), -(hip[2] - .10)) * n1 * .25 + .16 * ramp(n1, .55, .8)
        c = c * shade[:, None]
        c = c * (1 - dust[:, None] * .5) + v3((.24, .20, .15)) * shade[:, None] * dust[:, None] * .5
        return c, h, rough

    def plain(P, op, s, gid):
        shade, h, n1, n2, n3 = cloth(P, s, op)
        c = v3(s['color']) * shade[:, None]
        rough = np.full(len(P), s.get('rough', .8))
        z = P[:, 2]
        if gid == SHOE:
            sole = z < .009
            c[sole] = np.array(s['sole']) * (.7 + .5 * n1[sole])[:, None]
            h += .0018 * sole * ((P[:, 1] * 95 + P[:, 0] * 95) % 1 < .5)
            top_ = (z > .045) & ~sole
            mid = np.sign(P[:, 0]) * np.interp(P[:, 1], [ankle[1] - .16, ankle[1]], [ankle[0] + .030, ankle[0]])
            lx = P[:, 0] - mid
            k = P[:, 1]
            on = top_ & (k < ankle[1] - .035) & (k > ankle[1] - .125)
            lace = on & (abs(lx) < .020) & (((k * 72 + abs(lx) * 14) % 1) < .45)
            tongue = on & (abs(lx) < .017) & ~lace
            c[tongue] *= .45
            h[tongue] -= .002
            c[lace] = np.array(s['sole']) * .85
            h[lace] += .0025
            for y0 in (.030, .150):
                e = np.where(~sole, k - (ankle[1] - y0) - .4 * z, 1)
                h -= .0012 * line(e, .0009, .0014)
                c *= (1 - .4 * line(e, .0009, .0014))[:, None]
                c, h = stitch(z + lx, e, .004, np.array(s['sole']) * .8, c, h)
            dirt = ramp(-z, -.05, 0) * (.2 + .9 * n1)
            c = c * (1 - .5 * dirt[:, None]) + v3((.22, .18, .13)) * .5 * dirt[:, None]
        elif gid == RUBBER:
            foot_bed = (z > -.004) & (z < .003)
            c[foot_bed] = np.array(s['bed']) * (.65 + .5 * n1[foot_bed])[:, None]
            h += .0010 * foot_bed * (np.maximum(np.sin(P[:, 0] * 1400), 0) * np.maximum(np.sin(P[:, 1] * 1400), 0))
            c[z < -.008] = np.array(s['color']) * .8
            rough[:] = .55
        elif gid == CAP:
            a = np.arctan2(P[:, 0], -(P[:, 1] - (front + back) / 2))
            r = np.hypot(P[:, 0], P[:, 1] - (front + back) / 2)
            peak = P[:, 1] < front - .012
            d = np.where(peak, 1, (((a / (2 * np.pi) * 6 + .5) % 1) - .5) * 2 * np.pi / 6 * r)
            h -= .0012 * line(d, .0008, .0014)
            c *= (1 - .4 * line(d, .0008, .0014))[:, None]
            c, h = stitch(z + r, d, .0045, np.array(s['color']) * 1.7 + .01, c, h)
            c, h = stitch(z + r, d, -.0045, np.array(s['color']) * 1.7 + .01, c, h)
            if 'front' in s:
                m = ~peak & (abs(a) < np.pi / 3)
                c[m] = np.array(s['front']) * shade[m][:, None]
            for k in range(1, 6):
                c, h = stitch(P[:, 0], np.where(peak, r - .105 - .012 * k, 1), 0, np.array(s['color']) * 1.6 + .01, c, h)
            salt = np.exp(-((z - (brow[2] + .040 + .012 * n1)) / .010) ** 2) * ~peak
            c = c * (1 - .30 * salt[:, None]) + v3((.45, .42, .38)) * .30 * salt[:, None]
            fade = ramp(z, crown - .03, crown + .01)
            c = c * (1 + .5 * fade)[:, None] + .02 * fade[:, None]
        elif gid == BAG:
            web = noise(P, (.002, .002, .002), 44)
            h += .0006 * web
            rough[:] = .62 + .15 * n2
        elif gid == GLOVE:
            h += .0015 * (noise(P, .012, 45, 2) - .5)
            rough[:] = .55 + .2 * n2
        elif gid == SCARF:
            k = np.minimum(abs((P[:, 0] * 45) % 1 - .5), abs(((P[:, 1] + z) * 45) % 1 - .5))
            if 'worn' in s:
                c = c * (1 - .6 * (k < .09)[:, None]) + v3(s['worn']) * .6 * (k < .09)[:, None]
            else:               # a plain headscarf, folded round the face and gathered under the chin
                fold = folds(np.stack([P[:, 0], P[:, 1], z - .8 * abs(P[:, 0])], 1), 2, .022, 51) * ramp(-z, -lips[2] - .01, -lips[2] + .05)
                h += .0036 * fold
                c *= (1 + .22 * fold)[:, None]
        return c, h, rough

    def paint(P, gid, lip, brw, op):
        op = np.clip(op, 0, 1)
        c, h, r = np.zeros((len(P), 3)), np.zeros(len(P)), np.full(len(P), .8)
        for g in np.unique(gid):
            m = gid == g
            if g == SKIN:
                q = skin(P[m], lip[m], brw[m], op[m])
            elif g == EYE:
                q = eye(P[m])
            elif g in (TEETH, TONGUE):
                q = mouth_inside(P[m], op[m], g)
            elif g in (DENIM, COTTON):
                q = legs(P[m], op[m], look[g], g == DENIM)
            elif g in (POLO, SHIRT, NYLON, VEST, SUIT):
                q = torso(P[m], op[m], look[g], g)
            elif g in look:
                q = plain(P[m], op[m], look[g], g)
            else:
                continue
            c[m], h[m], r[m] = q
        return c, h, np.clip(r, .05, 1)
    return paint


def complete(p, name, look, budget, larger, size=1024, depth=1.):
    """Bakes, paints and registers the person. Gives the light mesh with its material."""
    occlusion(p.done)
    if p.collide:
        bpy.data.objects.remove(p.collide)
    lows = light_mesh(p, [budget[o.name.split('.')[0]] for o in p.done], name)
    names = [o.name.split('.')[0] for o in p.done]
    unwrap(p, lows, names, larger)
    maps = bake(p, lows, size)
    textures(maps, name, painter(p, look), depth)
    o = join(lows, 'Person', register(name))
    return o


def drop(p):
    for q in p.done:
        bpy.data.objects.remove(q)
