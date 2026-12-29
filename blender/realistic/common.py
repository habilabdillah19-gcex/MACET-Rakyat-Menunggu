"""Shared helpers. Every material is described once in materials.json, which the Godot
project reads too, so Blender previews and the game use the same values."""
import bpy, json, math
from pathlib import Path
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TEXTURES = ROOT / 'game/textures'
MODELS = ROOT / 'game/models'
TABLE = json.loads((ROOT / 'game/materials/materials.json').read_text())
SPECS = {m['name']: m for m in TABLE['materials']}


def material(name):
    m = bpy.data.materials.get(name)
    if m and m.get('macet'):
        return m
    if m:
        m.name = 'imported ' + name   # the import made an empty material with our name
    s = SPECS[name]
    m = bpy.data.materials.new(name)
    m['macet'] = True
    m.use_nodes = True
    t = m.node_tree
    b = t.nodes['Principled BSDF']
    c = s['color']
    b.inputs['Base Color'].default_value = (*c[:3], 1)
    b.inputs['Roughness'].default_value = 1 - s['smoothness']
    b.inputs['Metallic'].default_value = s.get('metallic', 0)
    if s.get('clear'):
        b.inputs['Alpha'].default_value = s['clear']
    if s.get('emission') and not s.get('albedo'):
        b.inputs['Emission Color'].default_value = (*c[:3], 1)
        b.inputs['Emission Strength'].default_value = s['emission']
    if s.get('albedo'):
        im = t.nodes.new('ShaderNodeTexImage')
        im.image = bpy.data.images.load(str(TEXTURES / s['albedo']), check_existing=True)
        mix = t.nodes.new('ShaderNodeMix')
        mix.data_type = 'RGBA'
        mix.blend_type = 'MULTIPLY'
        mix.inputs[0].default_value = 1
        mix.inputs[7].default_value = (*c[:3], 1)
        t.links.new(im.outputs['Color'], mix.inputs[6])
        t.links.new(mix.outputs[2], b.inputs['Base Color'])
        if s.get('hair'):
            t.links.new(im.outputs['Alpha'], b.inputs['Alpha'])
        if s.get('cutout'):
            t.links.new(im.outputs['Alpha'], b.inputs['Alpha'])
            b.inputs['Transmission Weight'].default_value = 0
            b.inputs['Subsurface Weight'].default_value = 0
            glow = t.nodes.new('ShaderNodeBsdfTranslucent')
            t.links.new(mix.outputs[2], glow.inputs['Color'])
            clear, m1, m2 = t.nodes.new('ShaderNodeBsdfTransparent'), t.nodes.new('ShaderNodeMixShader'), t.nodes.new('ShaderNodeMixShader')
            m1.inputs[0].default_value = .45
            t.links.new(im.outputs['Alpha'], m2.inputs[0])
            b.inputs['Alpha'].default_value = 1
            t.links.remove(b.inputs['Alpha'].links[0])
            t.links.new(b.outputs[0], m1.inputs[1])
            t.links.new(glow.outputs[0], m1.inputs[2])
            t.links.new(clear.outputs[0], m2.inputs[1])
            t.links.new(m1.outputs[0], m2.inputs[2])
            t.links.new(m2.outputs[0], t.nodes['Material Output'].inputs['Surface'])
        if s.get('shader') == 'body':
            mask = t.nodes.new('ShaderNodeTexImage')
            mask.image = bpy.data.images.load(str(TEXTURES / s['roughness']), check_existing=True)
            mask.image.colorspace_settings.name = 'Non-Color'
            split, last = t.nodes.new('ShaderNodeSeparateColor'), mix.outputs[2]
            t.links.new(mask.outputs['Color'], split.inputs[0])
            for k, dark in ((2, .016), (1, .010)):
                over = t.nodes.new('ShaderNodeMix')
                over.data_type = 'RGBA'
                over.inputs[7].default_value = (dark, dark, dark, 1)
                t.links.new(split.outputs[k], over.inputs[0])
                t.links.new(last, over.inputs[6])
                last = over.outputs[2]
            t.links.new(last, b.inputs['Base Color'])
            t.links.new(split.outputs[0], b.inputs['Roughness'])
        elif s.get('roughness'):
            rough = t.nodes.new('ShaderNodeTexImage')
            rough.image = bpy.data.images.load(str(TEXTURES / s['roughness']), check_existing=True)
            rough.image.colorspace_settings.name = 'Non-Color'
            if s.get('shader') == 'person':     # the other channels say what is skin and what is cloth
                red = t.nodes.new('ShaderNodeSeparateColor')
                t.links.new(rough.outputs['Color'], red.inputs[0])
                t.links.new(red.outputs[0], b.inputs['Roughness'])
            else:
                t.links.new(rough.outputs['Color'], b.inputs['Roughness'])
    if s.get('normal') and not s.get('solid'):
        im = t.nodes.new('ShaderNodeTexImage')
        im.image = bpy.data.images.load(str(TEXTURES / s['normal']), check_existing=True)
        im.image.colorspace_settings.name = 'Non-Color'
        n = t.nodes.new('ShaderNodeNormalMap')
        t.links.new(im.outputs['Color'], n.inputs['Color'])
        t.links.new(n.outputs['Normal'], b.inputs['Normal'])
    return m


def link(o):
    bpy.context.scene.collection.objects.link(o)
    return o


def empty(name, loc=(0, 0, 0), parent=None):
    o = link(bpy.data.objects.new(name, None))
    o.location = loc
    o.parent = parent
    return o


class Mesh:
    """Collects faces with UVs and materials, then becomes one object."""

    def __init__(self):
        self.v, self.f, self.uv, self.m, self.smooth, self.mats = [], [], [], [], [], []
        self.tint = {}      # vertex number -> (r, g, b, a), white where missing

    def slot(self, name):
        if name not in self.mats:
            self.mats.append(name)
        return self.mats.index(name)

    def face(self, pts, mat, uv=None, smooth=False, tint=None):
        """tint: one colour per point."""
        n = len(self.v)
        for i, c in enumerate(tint or ()):
            self.tint[n + i] = c
        self.v.extend(tuple(p) for p in pts)
        self.f.append(tuple(range(n, n + len(pts))))
        self.uv.extend(uv or [(0, 0)] * len(pts))
        self.m.append(self.slot(mat))
        self.smooth.append(smooth)

    def grid(self, rows, mat, close=False, smooth=True, uv=None, flip=False):
        """rows: list of equal-length point lists. mat may be a function (i, j) -> name or None to skip."""
        base = len(self.v)
        w = len(rows[0])
        for r in rows:
            self.v.extend(tuple(p) for p in r)
        for i in range(len(rows) - 1):
            for j in range(w if close else w - 1):
                k = (j + 1) % w
                name = mat(i, j) if callable(mat) else mat
                if name is None:
                    continue
                q = [(i, j), (i, k), (i + 1, k), (i + 1, j)]
                if flip:
                    q.reverse()
                self.f.append(tuple(base + a * w + b for a, b in q))
                self.uv.extend(uv(a, b) if uv else (b / w, a / len(rows)) for a, b in q)
                self.m.append(self.slot(name))
                self.smooth.append(smooth)

    def box(self, c, s, mat, rot=None):
        c = Vector(c)
        h = Vector(s) / 2
        R = rot or Matrix.Identity(3)
        P = lambda x, y, z: c + R @ Vector((x * h.x, y * h.y, z * h.z))
        for a, b, d in (((1, 0, 0), (0, 1, 0), (0, 0, 1)), ((-1, 0, 0), (0, 0, 1), (0, 1, 0)), ((0, 1, 0), (0, 0, 1), (1, 0, 0)),
                        ((0, -1, 0), (1, 0, 0), (0, 0, 1)), ((0, 0, 1), (1, 0, 0), (0, 1, 0)), ((0, 0, -1), (0, 1, 0), (1, 0, 0))):
            a, b, d = map(Vector, (a, b, d))
            self.face([P(*(a - b - d)), P(*(a + b - d)), P(*(a + b + d)), P(*(a - b + d))], mat, [(0, 0), (1, 0), (1, 1), (0, 1)])

    def tube(self, path, radius, mat, n=8, caps=True):
        path = [Vector(p) for p in path]
        rad = radius if hasattr(radius, '__len__') else [radius] * len(path)
        rows = []
        up = None
        for i, p in enumerate(path):
            t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            if up is None:
                up = t.orthogonal().normalized()
            up = (up - t * up.dot(t)).normalized()
            s = t.cross(up)
            rows.append([p + (up * math.cos(a) + s * math.sin(a)) * rad[i] for a in (2 * math.pi * k / n for k in range(n))])
        self.grid(rows, mat, close=True)
        if caps:
            self.face(list(reversed(rows[0])), mat)
            self.face(rows[-1], mat)

    def lathe(self, c, axis, profile, mat, n=24, smooth=True):
        """profile: list of (offset along axis, radius[, material])."""
        c, axis = Vector(c), Vector(axis).normalized()
        u = axis.orthogonal().normalized()
        w = axis.cross(u)
        rows = [[c + axis * p[0] + (u * math.cos(a) + w * math.sin(a)) * p[1] for a in (2 * math.pi * k / n for k in range(n))] for p in profile]
        self.grid(rows, lambda i, j: profile[i][2] if len(profile[i]) > 2 else mat, close=True, smooth=smooth)

    def ellipsoid(self, c, r, mat, n=16, m=10, rot=None, zmin=-1.0):
        R = rot or Matrix.Identity(3)
        rows = []
        for i in range(m + 1):
            a = -math.pi / 2 + math.pi * i / m
            z = max(zmin, math.sin(a))
            q = math.sqrt(max(0, 1 - z * z))
            rows.append([Vector(c) + R @ Vector((r[0] * q * math.cos(b), r[1] * q * math.sin(b), r[2] * z)) for b in (2 * math.pi * k / n for k in range(n))])
        self.grid(rows, mat, close=True)

    def object(self, name, parent=None, weld=True, loc=(0, 0, 0)):
        import bmesh
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.v, [], self.f)
        for m in self.mats:
            me.materials.append(material(m))
        me.polygons.foreach_set('material_index', self.m)
        me.polygons.foreach_set('use_smooth', self.smooth)
        layer = me.uv_layers.new(name='UVMap')
        layer.data.foreach_set('uv', [c for uv in self.uv for c in uv])
        if self.tint:
            col = me.color_attributes.new('Shade', 'FLOAT_COLOR', 'POINT')
            col.data.foreach_set('color', [c for i in range(len(self.v)) for c in self.tint.get(i, (1, 1, 1, 1))])
        if weld and not self.tint:
            bm = bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
            bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.0002)
            bm.to_mesh(me)
            bm.free()
        me.validate()
        o = link(bpy.data.objects.new(name, me))
        o.parent = parent
        o.location = loc
        return o


def fix_normals(o):
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()


def contact(root, half, spread, alpha=.8, at=(0, 0), z=.018, n=20):
    """Dark patch under a thing that stands on the ground: solid under the rounded rectangle, thinner to the edge."""
    m = Mesh()
    ring = lambda k, e: [(at[0] + (half[0] + k) * math.copysign(abs(math.cos(a)) ** e, math.cos(a)), at[1] + (half[1] + k) * math.copysign(abs(math.sin(a)) ** e, math.sin(a)), z)
                         for a in (2 * math.pi * (i + .5) / n for i in range(n))]
    steps = [(-min(half) * .45, .45, alpha), (0, .45, alpha * .72), (spread * .45, .6, alpha * .24), (spread, .75, 0)]
    m.face(ring(*steps[0][:2]), 'Contact', tint=[(1, 1, 1, alpha)] * n)
    for (k0, e0, a0), (k1, e1, a1) in zip(steps, steps[1:]):
        p, q = ring(k0, e0), ring(k1, e1)
        for i in range(n):
            j = (i + 1) % n
            m.face([p[i], q[i], q[j], p[j]], 'Contact', tint=[(1, 1, 1, a) for a in (a0, a1, a1, a0)])
    return m.object('Contact', root)


def daylight(objs, reach=1.1, rays=28, ground=True, floor=.22):
    """Stores in every vertex how much of the sky it sees, so folds, arches and undersides are dark in the game.
    Things that brought their own vertex colours keep them."""
    import random
    from mathutils.bvhtree import BVHTree
    parts = [o for o in objs if o.type == 'MESH' and o.name.split('.')[0] != 'Contact' and 'Shade' not in o.data.color_attributes]
    if not parts:
        return
    v, f = [], []
    for o in parts:
        n = len(v)
        v += [o.matrix_world @ p.co for p in o.data.vertices]
        f += [[n + i for i in p.vertices] for p in o.data.polygons]
    if ground:
        n = len(v)
        v += [Vector((x, y, 0)) for x, y in ((-20, -20), (20, -20), (20, 20), (-20, 20))]
        f.append([n, n + 1, n + 2, n + 3])
    tree = BVHTree.FromPolygons(v, f)
    rnd = random.Random(4)
    dirs = []
    for i in range(rays):          # cosine weighted, evenly spread
        r, a = math.sqrt((i + .5) / rays), i * 2.39996 + rnd.random() * .2
        dirs.append(Vector((r * math.cos(a), r * math.sin(a), math.sqrt(1 - r * r))))
    for o in parts:
        turn = o.matrix_world.to_3x3()
        col = o.data.color_attributes.new('Shade', 'FLOAT_COLOR', 'POINT')
        out = []
        for p in o.data.vertices:
            normal = (turn @ p.normal).normalized() if p.normal.length else Vector((0, 0, 1))
            frame = normal.to_track_quat('Z', 'Y').to_matrix()
            start = o.matrix_world @ p.co + normal * .012
            light = 0.0
            for d in dirs:
                w = frame @ d
                hit = tree.ray_cast(start, w, reach)
                # a ray that meets the inside of a face started inside another part
                if hit[0] is not None and hit[1].dot(w) < 0:
                    light += (hit[3] / reach) ** 1.5
                else:
                    light += 1
            c = max(floor, min(1, light / rays * 1.12))
            out += (c, c, c, 1)
        col.data.foreach_set('color', out)


def export(name, roots, shade=lambda o: True, ground=True):
    """shade: which objects get their daylight worked out."""
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action='DESELECT')
    objs = []
    for r in roots:
        objs += [r, *r.children_recursive]
    for o in objs:
        o.select_set(True)
    daylight([o for o in objs if shade(o)], ground=ground)
    for o in objs:
        if o.type == 'MESH' and 'Shade' in o.data.color_attributes:
            c = o.data.color_attributes
            c.active_color_index = c.render_color_index = list(c).index(c['Shade'])
    # Materials go along by name only: the game puts its own on every surface.
    bpy.ops.export_scene.gltf(filepath=str(MODELS / (name + '.glb')), export_format='GLB', use_selection=True, export_apply=True,
                              export_yup=True, export_materials='EXPORT', export_image_format='NONE', export_animations=False,
                              export_skins=any(o.type == 'ARMATURE' for o in objs), export_extras=True, export_rest_position_armature=False, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_morph=False, export_cameras=False, export_lights=False)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == 'MESH')
    print('EXPORTED', name, len(objs), 'objects', tris, 'triangles', flush=True)
