"""Poses the CC0 MakeHuman base mesh and dresses it by body region. No real person's likeness."""
import json, math, os
import numpy as np
from mathutils import Matrix, Vector
from common import *

SRC = os.environ.get('MACET_SOURCES', '.') + '/mh'
_cache = {}


def read_obj():
    v, faces, group = [], [], ''
    for line in open(SRC + '/base.obj'):
        if line.startswith('v '):
            v.append([float(x) for x in line.split()[1:4]])
        elif line.startswith('g '):
            group = line[2:].strip()
        elif line.startswith('f '):
            faces.append((group, [int(p.split('/')[0]) - 1 for p in line.split()[1:]]))
    return np.array(v), faces


def target(name, v, w):
    for line in open(f'{SRC}/{name}.target'):
        if line[:1].isdigit():
            i, x, y, z = line.split()
            v[int(i)] += w * np.array((float(x), float(y), float(z)))


def base(sex):
    if sex in _cache:
        return _cache[sex]
    v, faces = read_obj()
    target(f'asian-{sex}-young', v, 1)
    target(f'universal-{sex}-young-averagemuscle-averageweight', v, 1)
    v = np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)     # Z up, facing -Y
    body = sorted({i for g, f in faces if g == 'body' for i in f})
    lo, hi = v[body, 2].min(), v[body, 2].max()
    s = (1.70 if sex == 'male' else 1.60) / (hi - lo)
    v = (v - (0, 0, lo)) * s
    sk = json.load(open(SRC + '/default.mhskel'))
    J = {k: v[i].mean(0) for k, i in sk['joints'].items()}
    bones = {k: (b['parent'], J[b['head']], J[b['tail']]) for k, b in sk['bones'].items()}
    W = json.load(open(SRC + '/default_weights.mhw'))['weights']
    _cache[sex] = (v, faces, bones, W)
    return _cache[sex]


def align(a, b):
    return np.array(Vector(a).rotation_difference(Vector(b)).to_matrix())


def frame(d, n):
    d = np.array(d, float) / np.linalg.norm(d)
    n = np.array(n, float) - d * np.dot(n, d)
    n /= np.linalg.norm(n)
    return np.stack([d, n, np.cross(d, n)], 1)


def ik(root, a, b, goal, pole, reach=.999):
    root, goal = np.array(root), np.array(goal, float)
    d = goal - root
    L = min(np.linalg.norm(d), (a + b) * reach)
    u = d / np.linalg.norm(d)
    x = (a * a - b * b + L * L) / (2 * L)
    h = math.sqrt(max(0, a * a - x * x))
    p = np.array(pole, float)
    p -= u * p.dot(u)
    p /= np.linalg.norm(p)
    return root + u * x + p * h, root + u * L


def pose(sex, spec):
    """spec: root (offset), turn, tilt and hip (degrees of the pelvis), lean, side and twist (degrees of the spine), hands {L:(wrist, pole, dir, palm)}, feet {L:(ankle, pole, dir)}, head pitch/yaw, curl, shrug (degrees that raised arms lift the shoulders), reach (how straight an arm may get, 1 is straight)."""
    v, faces, bones, W = base(sex)
    R, H = {}, {}
    order = []
    left = dict(bones)
    while left:
        for k in list(left):
            if left[k][0] is None or left[k][0] in order:
                order.append(k)
                del left[k]
    aim, full, extra = {}, {}, {}
    rot = lambda ax, deg: np.array(Matrix.Rotation(math.radians(deg), 3, ax))
    R0 = rot('Z', spec.get('turn', 0)) @ rot('Y', spec.get('tilt', 0)) @ rot('X', spec.get('hip', 0))
    lean = spec.get('lean', 0)
    for b in ('spine05', 'spine04', 'spine03', 'spine02', 'spine01'):
        extra[b] = rot('Z', spec.get('twist', 0) / 5) @ rot('Y', spec.get('side', 0) / 5) @ rot('X', lean / 5)
    for b in ('neck01', 'neck02', 'neck03', 'head'):
        extra[b] = rot('Z', spec.get('yaw', 0) / 4) @ rot('X', spec.get('nod', 0) / 4)
    goals = {}

    def hand_turn(side):
        """How the hand is turned, and which way the palm of the resting hand looks."""
        g, h = spec['hands'][side], bones['wrist.' + side][1]
        i1, p1 = bones[f'finger2-1.{side}'][1], bones[f'finger5-1.{side}'][1]
        n = np.cross(i1 - h, p1 - h)
        if np.dot(n, (0, 0, -1)) < 0 and abs(n[2]) > .1 * np.linalg.norm(n):
            n = -n
        # palm faces the body in the rest pose
        if np.dot(n, (-1 if side == 'L' else 1, 0, -1)) < 0:
            n = -n
        return frame(g[2], g[3]) @ frame((i1 + p1) / 2 - h, n).T, n

    def solve(b):
        p, h, t = bones[b]
        if p is None:
            R[b], H[b] = R0, h + np.array(spec.get('root', (0, 0, 0)))
            return
        H[b] = H[p] + R[p] @ (h - bones[p][1])
        r = R[p]
        if b in extra:
            r = r @ extra[b]
        side = b[-1]
        if b == 'clavicle.' + side and side in spec.get('hands', {}):
            up = min(1, max(0, (spec['hands'][side][0][2] - H[b][2]) / .3))
            r = rot('Y', spec.get('shrug', 0) * up * (-1 if side == 'L' else 1)) @ r
        if b == 'upperarm01.' + side and side in spec.get('hands', {}):
            g = spec['hands'][side]
            j = {x: bones[f'{x}.{side}'][1] for x in ('upperarm01', 'lowerarm01', 'wrist')}
            e, w = ik(H[b], np.linalg.norm(j['lowerarm01'] - j['upperarm01']), np.linalg.norm(j['wrist'] - j['lowerarm01']), g[0], g[1], spec.get('reach', .999))
            r = align(R[p] @ (j['lowerarm01'] - j['upperarm01']), e - H[b]) @ R[p]
            goals['arm' + side] = w - e
        if b == 'lowerarm01.' + side and 'arm' + side in goals:
            r = align(r @ (bones['wrist.' + side][1] - h), goals['arm' + side]) @ r
        if b == 'lowerarm02.' + side and 'arm' + side in goals:
            # The two bones of the forearm share a turn of the hand, or the wrist would be wrung like a cloth.
            axis = goals['arm' + side] / np.linalg.norm(goals['arm' + side])
            q = Matrix((hand_turn(side)[0] @ r.T).tolist()).to_quaternion()
            twist = 2 * math.atan2(float(np.dot((q.x, q.y, q.z), axis)), q.w)
            twist = (twist + math.pi) % (2 * math.pi) - math.pi
            r = np.array(Matrix.Rotation(twist * .6, 3, Vector(axis))) @ r
        if b == 'wrist.' + side and side in spec.get('hands', {}):
            r, n = hand_turn(side)
            goals['palm' + side] = n / np.linalg.norm(n)
        if b.startswith('finger') and side in spec.get('hands', {}):
            c = spec.get('curl', {}).get(side, 25)
            thumb = b.startswith('finger1')
            seg = int(b.split('-')[1][0])
            c = (spec.get('thumb', {}).get(side, c * .45) if thumb else c * (1, 1.15, .8)[seg - 1])
            d = t - h
            ax = np.cross(d, goals['palm' + side])
            ax /= np.linalg.norm(ax)
            r = r @ np.array(Matrix.Rotation(math.radians(c), 3, Vector(ax)))
        if b == 'upperleg01.' + side and side in spec.get('feet', {}):
            g = spec['feet'][side]
            j = {x: bones[f'{x}.{side}'][1] for x in ('upperleg01', 'lowerleg01', 'foot')}
            e, w = ik(H[b], np.linalg.norm(j['lowerleg01'] - j['upperleg01']), np.linalg.norm(j['foot'] - j['lowerleg01']), g[0], g[1])
            r = align(R[p] @ (j['lowerleg01'] - j['upperleg01']), e - H[b]) @ R[p]
            goals['leg' + side] = w - e
        if b == 'lowerleg01.' + side and 'leg' + side in goals:
            r = align(r @ (bones['foot.' + side][1] - h), goals['leg' + side]) @ r
        if b == 'foot.' + side and side in spec.get('feet', {}):
            r = frame(spec['feet'][side][2], (0, 0, 1)) @ frame((0, -1, 0), (0, 0, 1)).T
        R[b] = r

    for b in order:
        solve(b)
    out = np.zeros_like(v)
    tot = np.zeros(len(v))
    dom = np.zeros(len(v))
    region = np.empty(len(v), object)
    region[:] = ''
    for b, pairs in W.items():
        if not pairs or b not in R:
            continue
        idx = np.array([p[0] for p in pairs], int)
        w = np.array([p[1] for p in pairs])
        out[idx] += w[:, None] * ((v[idx] - bones[b][1]) @ R[b].T + H[b])
        tot[idx] += w
        better = w > dom[idx]
        region[idx[better]] = b
        dom[idx[better]] = w[better]
    ok = tot > 0
    out[ok] /= tot[ok][:, None]
    return v, out, faces, region, H, R, bones


def dress(sex, spec, wear, name, tris=4500, only=None):
    """only: keeps the faces whose list of vertex regions passes the test.
    wear: top, sleeve ('long'|'short'), bottom, shoes, skin, gloves, hair, suit."""
    rest, v, faces, region, H, R, bones = pose(sex, spec)
    mats, fs = [], []
    top, bottom, skin = wear['top'], wear['bottom'], wear['skin']
    hipz = bones['spine05'][1][2] - .015
    neckz = bones['neck01'][1][2]
    headj = bones['head'][1]
    knee = bones['lowerleg01.L'][1][2]
    ankle = bones['foot.L'][1][2]

    skull = np.array([rest[i] for i in range(len(rest)) if region[i] == 'head' and i < 13380])
    crown, front, back = skull[:, 2].max(), np.percentile(skull[:, 1], 2), skull[:, 1].max()

    def kind(i):
        b = region[i]
        z = rest[i][2]
        if 'foot' in b or 'toe' in b or z < ankle + .02 and 'leg' in b:
            return wear['shoes']
        if 'leg' in b or 'pelvis' in b or b == 'root' or (z < hipz and not ('arm' in b or 'finger' in b or 'wrist' in b or 'metacarpal' in b)):
            return bottom
        if 'finger' in b or 'metacarpal' in b or 'wrist' in b:
            return wear.get('gloves') or skin
        if 'lowerarm' in b:
            return top if wear.get('sleeve', 'long') == 'long' else skin
        if 'upperarm02' in b and wear.get('sleeve') == 'short':
            e = np.linalg.norm(rest[i] - bones['lowerarm01.' + b[-1]][1])
            return skin if e < .13 else top
        if 'neck' in b or 'head' in b or z > neckz + .035:
            if z > neckz + .02:
                # hair cap
                # hairline: high on the forehead, low at the nape
                t = min(1, max(0, (rest[i][1] - front) / (back - front) * 2.2 - .55))
                if wear.get('hair') and z > crown - (.055 + .135 * t * t * (3 - 2 * t)):
                    return wear['hair']
                return skin
        if wear.get('suit') and rest[i][1] < 0 and abs(rest[i][0]) < (z - (neckz - .27)) * .30:
            return 'Cloth Maroon' if abs(rest[i][0]) < .022 else 'Cloth White'
        return top
    K = [None] * len(v)
    for g, f in faces:
        if g == 'body' or 'eye' in g and 'lash' not in g:
            for i in f:
                if K[i] is None:
                    K[i] = kind(i) if g == 'body' else 'Eyes'
    used, idx = {}, []
    for g, f in faces:
        eye = 'eye' in g and 'lash' not in g
        if g != 'body' and not eye:
            continue
        ks = [K[i] for i in f]
        m = max(set(ks), key=ks.count)
        if only and not only([region[i] for i in f]):
            continue
        for i in f:
            used.setdefault(i, len(used))
        fs.append([used[i] for i in f])
        mats.append(m)
    ids = np.array(list(used))
    co = v[ids]
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in co], [], fs)
    names = sorted(set(mats))
    for n in names:
        me.materials.append(material(n))
    me.polygons.foreach_set('material_index', [names.index(m) for m in mats])
    me.polygons.foreach_set('use_smooth', [True] * len(fs))
    me.update()
    # cloth: relax the skin detail, push outward, add folds
    cloth = np.array([str(K[i]).startswith('Cloth') for i in ids])
    adj = [[] for _ in ids]
    for e in me.edges:
        a, b = e.vertices
        adj[a].append(b)
        adj[b].append(a)
    p = co.copy()
    for _ in range(7):
        q = p.copy()
        for i in np.nonzero(cloth)[0]:
            if adj[i]:
                q[i] = p[i] * .4 + p[adj[i]].mean(0) * .6
        p = q
    me.vertices.foreach_set('co', p.ravel())
    me.update()
    nor = np.empty(len(ids) * 3, 'f')
    me.vertices.foreach_get('normal', nor)
    nor = nor.reshape(-1, 3)
    from mathutils import noise
    out = np.zeros(len(ids))
    for k, i in enumerate(ids):
        n = str(K[i])
        if n.startswith('Cloth'):
            z = rest[i]
            f = noise.noise(Vector((z[0] * 9, z[1] * 9, z[2] * 26))) + .5 * noise.noise(Vector((z[0] * 22 + 5, z[1] * 22, z[2] * 40)))
            loose = .016 if n == bottom else .019
            if n == wear['shoes']:
                loose = .013
                f *= .1
            if n in ('Cloth White', 'Cloth Maroon') and wear.get('suit'):
                loose = .012
                f *= .2
            if 'leg' in region[i] and rest[i][2] < knee:
                loose += .010
            out[k] = loose + .009 * f
        elif n == 'Hair':
            out[k] = .020 + .006 * noise.noise(Vector(rest[i] * 60))
        elif n == 'Helmet':
            out[k] = 0
    p = p + nor * out[:, None]
    me.vertices.foreach_set('co', p.ravel())
    layer = me.uv_layers.new(name='UVMap')
    r2 = rest[ids]
    uv = []
    for poly in me.polygons:
        for l in poly.loop_indices:
            c = r2[me.loops[l].vertex_index]
            uv += [math.atan2(c[1], c[0] - math.copysign(.12, c[0]) * (c[2] < .8)) * .6, c[2] * 5]
    layer.data.foreach_set('uv', uv)
    o = link(bpy.data.objects.new(name, me))
    n = sum(len(f) - 2 for f in fs)
    if n > tris:
        bpy.context.view_layer.objects.active = o
        d = o.modifiers.new('d', 'DECIMATE')
        d.ratio = tris / n
        bpy.ops.object.modifier_apply(modifier='d')
    hp = H['head']
    return o, hp, R['head']


def helmet(m, hp, Rh, color, visor=True, open_face=True):
    """Open face helmet around the head joint, following the head's rotation."""
    rot = Matrix([list(r) for r in Rh])
    c = Vector(hp) + rot @ Vector((0, .005, .098))
    rx, ry, rz = .128, .150, .142
    n, k = 28, 14
    rows = []
    for i in range(k + 1):
        th = math.pi * i / k          # from the crown down
        rows.append([c + rot @ Vector((rx * math.sin(th) * math.sin(a), -ry * math.sin(th) * math.cos(a), rz * math.cos(th))) for a in (2 * math.pi * j / n for j in range(n))])

    def mat(i, j):
        th = math.pi * (i + .5) / k
        a = abs((j + .5) / n * 2 * math.pi)
        a = min(a, 2 * math.pi - a)
        if a < 1.22 and 1.05 < th:
            return None               # face opening
        if th > 2.25:
            return None
        return color
    m.grid(rows, mat, close=True, flip=True)
    m.grid([[c + (p - c) * .93 for p in r] for r in rows], lambda i, j: 'Black plastic' if mat(i, j) else None, close=True)
    if visor:
        vr = []
        for i in range(7):
            th = 1.0 + 1.05 * i / 6
            vr.append([c + rot @ Vector((rx * 1.045 * math.sin(th) * math.sin(a), -ry * 1.05 * math.sin(th) * math.cos(a), rz * math.cos(th))) for a in (-1.3 + 2.6 * j / 16 for j in range(17))])
        m.grid(vr, 'Visor', flip=True)
        m.grid(vr, 'Visor')
    # rim, chin strap and side pivots
    for s in (-1, 1):
        q = c + rot @ Vector((s * rx * 1.02, -.02, .012))
        m.lathe(q, rot @ Vector((s, 0, 0)), [(0, .022), (.010, .020), (.012, 0)], 'Black plastic', 14)
