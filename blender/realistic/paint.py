"""Bakes a detailed person onto a light mesh and paints the skin and fabrics texel by texel.
What to paint comes from the place that each texel had on the undressed body in its rest pose."""
from common import *
import numpy as np
from tailor import apply, attr, get, only

SKIN, HAIR, EYE, DENIM, NYLON, POLO, VEST, SHOE, GLOVE, RUBBER, CAP, BAG, COTTON, SCARF, SHIRT, SUIT, TEETH, TONGUE = range(1, 19)


# ---- noise

def _hash(i, seed):
    n = (i[..., 0] * 73856093) ^ (i[..., 1] * 19349663) ^ (i[..., 2] * 83492791) ^ (seed * 2654435761 % 2 ** 31)
    n = (n ^ (n >> 13)) * 1274126177
    return ((n ^ (n >> 16)) & 0xffff) / 65535.


def noise(p, size, seed=0, octaves=1):
    """Smooth noise from 0 to 1. size: metres between bumps, one number or one per axis."""
    out, amp, tot = np.zeros(len(p)), 1., 0.
    q = p / np.asarray(size, float) + 100
    for o in range(octaves):
        i = np.floor(q).astype(np.int64)
        f = q - i
        f = f * f * (3 - 2 * f)
        s = np.zeros(len(p))
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                    s += w * _hash(i + (dx, dy, dz), seed + o)
        out += amp * s
        tot += amp
        amp *= .5
        q = q * 2.03 + 7.1
    return out / tot


def ramp(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def line(d, half, soft=.0012):
    """1 on the line where d is 0."""
    return 1 - ramp(np.abs(d), half, half + soft)


# ---- baking

def _emitter(kind):
    m = bpy.data.materials.new('bake ' + kind)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    a, e, o = t.nodes.new('ShaderNodeAttribute'), t.nodes.new('ShaderNodeEmission'), t.nodes.new('ShaderNodeOutputMaterial')
    a.attribute_name = kind
    add = t.nodes.new('ShaderNodeVectorMath')
    add.inputs[1].default_value = (5, 5, 5) if kind == 'rest' else (0, 0, 0)
    t.links.new(a.outputs['Vector' if kind == 'rest' else 'Color'], add.inputs[0])
    t.links.new(add.outputs[0], e.inputs['Color'])
    t.links.new(e.outputs[0], o.inputs['Surface'])
    return m


def occlusion(objs, reach=.10, rays=20):
    """How open each vertex is to its near surroundings, stored in the last channel of info."""
    from mathutils.bvhtree import BVHTree
    v, f = [], []
    for o in objs:
        n = len(v)
        v += [p.co.copy() for p in o.data.vertices]
        f += [[n + i for i in p.vertices] for p in o.data.polygons]
    tree = BVHTree.FromPolygons(v, f)
    dirs = []
    for i in range(rays):
        r, a = math.sqrt((i + .5) / rays), i * 2.39996
        dirs.append(Vector((r * math.cos(a), r * math.sin(a), math.sqrt(1 - r * r))))
    for o in objs:
        c = np.empty(len(o.data.vertices) * 4, 'f')
        a = o.data.attributes['info'].data
        a.foreach_get('color', c)
        for i, p in enumerate(o.data.vertices):
            q = p.normal.to_track_quat('Z', 'Y').to_matrix()
            s = p.co + p.normal * .003
            lit = 0.
            for d in dirs:
                w = q @ d
                hit = tree.ray_cast(s, w, reach)
                lit += 1 if hit[0] is None or hit[1].dot(w) > 0 else hit[3] / reach
            c[i * 4 + 3] = lit / rays
        a.foreach_set('color', c)


def light_mesh(person, budget, name):
    """One light mesh for all parts. budget: triangles for each part, in the order they were finished."""
    lows = []
    for o, n in zip(person.done, budget):
        q = link(bpy.data.objects.new('low ' + o.name, o.data.copy()))
        q.modifiers.clear()
        have = sum(len(p.vertices) - 2 for p in q.data.polygons)
        if have > n:
            apply(q, 'DECIMATE', ratio=n / have)
        q.data.materials.clear()
        for l in list(q.data.uv_layers):
            q.data.uv_layers.remove(l)
        q.data.uv_layers.new(name='UVMap')
        q.data.polygons.foreach_set('use_smooth', [True] * len(q.data.polygons))
        lows.append(q)
    return lows


def sides(person, rest, name):
    """Front or back for each place on a sewn part, or None for things with flat sides of their own."""
    J = person.J
    x, y, z = rest.T
    s = np.sign(x)
    if name.startswith('Trousers'):
        ay = np.interp(z, [J[k + '.L'][2] for k in ('foot', 'lowerleg01', 'upperleg01')], [J[k + '.L'][1] for k in ('foot', 'lowerleg01', 'upperleg01')])
        return (y > ay).astype(int) + 2 * (x > 0)
    if name.startswith(('Top', 'Vest', 'Hand', 'Glove')):
        out = (y > J['neck01'][1] + .01).astype(int)
        for side, k in (('L', 1), ('R', -1)):
            a, d, l = person.arm(side)
            q = (rest - a) @ d
            on = (q > .02) & (x * k > abs(a[0]) - .01)
            # the split of a sleeve runs along its top and its underside
            out[on] = 2 + 2 * (k > 0) + (y[on] > (a + np.outer(q[on], d))[:, 1])
            if name.startswith(('Hand', 'Glove')):
                w = J['wrist.' + side]
                i1, p1 = J['finger2-1.' + side], J['finger5-1.' + side]
                n = np.cross(i1 - w, p1 - w)
                n /= np.linalg.norm(n)
                m = (rest - w) @ d > -.01
                out[m & on] = 6 + ((rest[m & on] - (i1 + p1) / 2) @ n > 0)
        return out
    if name.startswith('Head'):
        lo = (person.face.eyes[0][0][1] + .045) if person.face else J['head'][1]
        return (y > lo + .012).astype(int)
    if name.startswith('Foot'):
        return (z > .022).astype(int)


def unwrap(person, lows, names, larger):
    """larger: how many times the size of the rest a part gets in the texture."""
    for q, name in zip(lows, names):
        kind = sides(person, attr(q, 'rest').astype(float), name)
        only(q)
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        if kind is None:
            bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=.002)
        else:
            import bmesh
            bm = bmesh.from_edit_mesh(q.data)
            bm.faces.ensure_lookup_table()
            face = [max(set(k), key=k.count) for k in ([kind[v.index] for v in f.verts] for f in bm.faces)]
            for _ in range(6):       # no crumbs along the border
                near = [[face[g.index] for e in f.edges for g in e.link_faces if g is not f] for f in bm.faces]
                face = [max(set(n), key=n.count) if n and n.count(face[i]) < 2 else face[i] for i, n in enumerate(near)]
            for e in bm.edges:
                e.seam = len({face[f.index] for f in e.link_faces}) > 1
            bmesh.update_edit_mesh(q.data)
            bpy.ops.uv.unwrap(method='ANGLE_BASED', margin=.002)
        bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.select_all(action='DESELECT')
    for q in lows:
        q.select_set(True)
    bpy.context.view_layer.objects.active = lows[0]
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode='OBJECT')
    for q, name in zip(lows, names):
        if name in larger:
            for l in q.data.uv_layers[0].data:
                l.uv = l.uv * larger[name]
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(margin=.004, rotate=True, shape_method='CONCAVE')
    bpy.ops.object.mode_set(mode='OBJECT')


def bake(person, lows, size, reach=.012):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 1
    sc.cycles.use_denoising = False
    b = sc.render.bake
    b.use_selected_to_active, b.margin, b.use_clear = True, 0, False
    b.cage_extrusion, b.max_ray_distance = reach, reach * 2.2
    images = {k: bpy.data.images.new(k, size, size, alpha=True, float_buffer=True) for k in ('rest', 'info', 'open', 'normal')}
    for im in images.values():
        im.colorspace_settings.name = 'Non-Color'
        im.pixels.foreach_set(np.zeros(size * size * 4, 'f'))
    mats = {k: _emitter(k) for k in ('rest', 'info')}
    alpha = _emitter('info')
    t = alpha.node_tree
    t.links.new(next(n for n in t.nodes if n.type == 'ATTRIBUTE').outputs['Alpha'], next(n for n in t.nodes if n.type == 'EMISSION').inputs['Color'])
    mats['open'] = alpha
    plate = bpy.data.materials.new('low')
    plate.use_nodes = True
    node = plate.node_tree.nodes.new('ShaderNodeTexImage')
    plate.node_tree.nodes.active = node
    for q in lows:
        q.data.materials.clear()
        q.data.materials.append(plate)
    for o in [*person.done, *lows]:
        o.hide_render = True
    for o, q in zip(person.done, lows):
        o.hide_render = q.hide_render = False
        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True)
        q.select_set(True)
        bpy.context.view_layer.objects.active = q
        for k, im in images.items():
            node.image = im
            o.data.materials.clear()
            o.data.materials.append(mats.get(k, mats['rest']))
            bpy.ops.object.bake(type='NORMAL' if k == 'normal' else 'EMIT')
        o.hide_render = q.hide_render = True
    out = {}
    for k, im in images.items():
        a = np.empty(size * size * 4, 'f')
        im.pixels.foreach_get(a)
        out[k] = a.reshape(size, size, 4)[..., :3]
    out['rest'] -= 5
    return out


def spread(img, mask, steps=8):
    """Carries the edge of every island outwards, so no seam shows when the texture is seen from afar."""
    img, mask = img.copy(), mask.copy()
    for _ in range(steps):
        total, count = np.zeros_like(img), np.zeros(mask.shape)
        for ax, d in ((0, 1), (0, -1), (1, 1), (1, -1)):
            m = np.roll(mask, d, ax)
            total += np.roll(img, d, ax) * m[..., None]
            count += m
        new = ~mask & (count > 0)
        img[new] = total[new] / count[new][:, None]
        mask |= new
    img[~mask] = img[mask].mean(0)
    return img


def save(img, name, quality=90):
    h, w = img.shape[:2]
    im = bpy.data.images.new(name, w, h, alpha=False)
    im.colorspace_settings.name = 'Non-Color'
    im.pixels.foreach_set(np.concatenate([np.clip(img, 0, 1), np.ones((h, w, 1))], 2).astype('f').ravel())
    im.file_format = 'JPEG'
    im.filepath_raw = str(TEXTURES / name)
    im.save(quality=quality)


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)


def textures(maps, name, painter, depth=1.):
    """painter(rest, fabric, lips, brows, open) gives colour (linear), height in metres and roughness per texel."""
    rest = maps['rest']
    mask = rest[..., 0] > -4.5
    gid = np.rint(maps['info'][..., 0] * 32).astype(int)
    P = rest[mask].astype(float)
    color, height, rough = painter(P, gid[mask], maps['info'][..., 1][mask], maps['info'][..., 2][mask], maps['open'][..., 0][mask])
    full = lambda x, n: (lambda a: (a.__setitem__(mask, x), a)[1])(np.zeros(mask.shape + ((n,) if n else ())))
    H = full(height, 0)
    nrm = maps['normal'].astype(float) * 2 - 1
    # Thin things such as collars are hit from behind now and then. Those places stay flat.
    nrm[nrm[..., 2] < .35] = (0, 0, 1)
    # the small relief, turned into slopes by the size of a texel on the body
    for ax, k in ((1, 0), (0, 1)):
        ok = mask & np.roll(mask, 1, ax) & np.roll(mask, -1, ax) & (np.roll(gid, 1, ax) == np.roll(gid, -1, ax))
        d = np.linalg.norm(np.roll(rest, -1, ax) - np.roll(rest, 1, ax), axis=-1)
        ok &= (d > 1e-4) & (d < .02)
        s = np.zeros(mask.shape)
        s[ok] = ((np.roll(H, -1, ax) - np.roll(H, 1, ax))[ok] / d[ok])
        nrm[..., k] -= np.clip(s, -1.2, 1.2) * depth
    nrm[..., 2] = np.maximum(nrm[..., 2], .15)
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    save(spread(srgb(full(color, 3)), mask), f'People_{name}.jpg')
    save(spread(nrm * .5 + .5, mask), f'People_{name}_N.jpg', 92)
    # roughness, skin and fluff of the fabric, for person.gdshader
    fluff = np.isin(gid, (DENIM, POLO, VEST, COTTON, SCARF, SHIRT, SUIT, CAP)) * .8 + (gid == NYLON) * .15
    save(spread(np.stack([full(rough, 0), (gid == SKIN) * mask, fluff * mask], 2), mask), f'People_{name}_R.jpg', 90)


def register(name):
    """Adds the material of this person to the table that the game reads."""
    key = 'People ' + name.replace('_', ' ')
    entry = dict(name=key, color=[1, 1, 1], smoothness=.3, metallic=0, albedo=f'People_{name}.jpg', normal=f'People_{name}_N.jpg', roughness=f'People_{name}_R.jpg', shader='person')
    from panels import enter
    enter(entry)
    return key


def join(lows, name, key):
    bpy.ops.object.select_all(action='DESELECT')
    for q in lows:
        q.hide_render = False
        q.data.materials.clear()
        q.data.materials.append(material(key))
        q.select_set(True)
    bpy.context.view_layer.objects.active = lows[0]
    bpy.ops.object.join()
    o = lows[0]
    o.name = o.data.name = name
    for a in [a.name for a in o.data.attributes if a.name in ('info', 'part', 'posed')]:
        o.data.attributes.remove(o.data.attributes[a])
    return o
