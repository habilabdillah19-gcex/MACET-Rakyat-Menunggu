"""Shared helpers. Every material is described once in materials.json, which the Unity
project builder reads too, so Blender previews and the game use the same values."""
import bpy, json, math
from pathlib import Path
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TEXTURES = ROOT / 'Assets/Macet/Textures'
MODELS = ROOT / 'Assets/Macet/Models'
TABLE = json.loads((ROOT / 'Assets/Macet/Materials/materials.json').read_text())
SPECS = {m['name']: m for m in TABLE['materials']}


def material(name):
    m = bpy.data.materials.get(name)
    if m and m.get('macet'):
        return m
    if m:
        m.name = 'imported ' + name   # FBX import made an empty material with our name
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
    if s.get('emission'):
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
        elif s.get('smoothnessInAlpha'):
            inv = t.nodes.new('ShaderNodeMath')
            inv.operation = 'MULTIPLY_ADD'
            inv.inputs[1].default_value = -s['smoothness']
            inv.inputs[2].default_value = 1
            t.links.new(im.outputs['Alpha'], inv.inputs[0])
            t.links.new(inv.outputs[0], b.inputs['Roughness'])
            im.image.alpha_mode = 'CHANNEL_PACKED'
    if s.get('normal'):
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

    def slot(self, name):
        if name not in self.mats:
            self.mats.append(name)
        return self.mats.index(name)

    def face(self, pts, mat, uv=None, smooth=False):
        n = len(self.v)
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
        if weld:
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


def export(name, roots):
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action='DESELECT')
    objs = []
    for r in roots:
        objs += [r, *r.children_recursive]
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=str(MODELS / (name + '.fbx')), use_selection=True, object_types={'MESH', 'EMPTY'},
                             axis_forward='-Z', axis_up='Y', apply_unit_scale=True, add_leaf_bones=False, bake_anim=False,
                             mesh_smooth_type='FACE', use_mesh_modifiers=True, path_mode='STRIP')
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs if o.type == 'MESH')
    print('EXPORTED', name, len(objs), 'objects', tris, 'triangles', flush=True)
