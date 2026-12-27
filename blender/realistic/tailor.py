"""Makes a person: the CC0 MakeHuman body in any pose, with clothes that hang by cloth simulation.
Everything is made at full detail, then baked onto a light mesh with one set of textures (see paint.py)."""
from common import *
from human import *
import bmesh
from human import SRC

MM = .001
PARTS = dict(torso=0, armL=1, armR=2, legL=3, legR=4, head=5, handL=6, handR=7, footL=8, footR=9)


def part_of(bone):
    s = bone[-1:] if bone[-2:] in ('.L', '.R') else ''
    if 'finger' in bone or 'metacarpal' in bone or 'wrist' in bone:
        return PARTS['hand' + s]
    if 'foot' in bone or 'toe' in bone:
        return PARTS['foot' + s]
    if 'upperarm' in bone or 'lowerarm' in bone:
        return PARTS['arm' + s]
    if 'upperleg' in bone or 'lowerleg' in bone:
        return PARTS['leg' + s]
    if not bone or s in ('L', 'R') and any(k in bone for k in ('eye', 'levator', 'oris', 'orbicularis', 'risorius', 'temporalis', 'oculi')) or bone in ('head', 'jaw') or 'neck' in bone or 'tongue' in bone or 'special' in bone:
        return PARTS['head']
    return PARTS['torso']


def looks(sex, mix, height):
    """A body of its own: mix holds MakeHuman target names and weights. Same bones and weights for all."""
    v, faces = read_obj()
    for name, w in mix.items():
        target('targets/' + name, v, w)
    v = np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)
    ids = sorted({i for g, f in faces if g == 'body' for i in f})
    lo, hi = v[ids, 2].min(), v[ids, 2].max()
    v = (v - (0, 0, lo)) * height / (hi - lo)
    sk = json.load(open(SRC + '/default.mhskel'))
    J = {k: v[i].mean(0) for k, i in sk['joints'].items()}
    bones = {k: (b['parent'], J[b['head']], J[b['tail']]) for k, b in sk['bones'].items()}
    return v, faces, bones, json.load(open(SRC + '/default_weights.mhw'))['weights']


def marks():
    """How much each vertex belongs to the lips and the brows, from the targets that move them."""
    out = []
    for names in (('mouth/mouth-upperlip-volume-incr', 'mouth/mouth-lowerlip-volume-incr'), ('eyebrows/eyebrows-trans-forward',)):
        d = np.zeros((19158, 3))
        for n in names:
            target('targets/' + n, d, 1)
        d = np.linalg.norm(d, axis=1)
        out.append(d / d.max())
    return out


class Person:
    def __init__(self, name, sex, mix, height, spec):
        import human
        human._cache[name] = looks(sex, mix, height)
        self.name, self.sex = name, sex
        self.rest, self.v, self.faces, self.region, self.H, self.R, self.bones = pose(name, spec)
        self.part = np.array([part_of(r) for r in self.region])
        self.lips, self.brows = marks()
        self.J = {k: b[1] for k, b in self.bones.items()}
        self.done = []          # finished high detail objects
        self.collide = None
        self.face = None        # a GNM head instead of the one of the body, see gnm_head.py

    def poses(self, specs):
        """Where the body goes in other poses, vertex by vertex."""
        return [pose(self.name, s)[1] for s in specs]

    def arm(self, side):
        a, b = self.J['upperarm01.' + side], self.J['wrist.' + side]
        d = b - a
        return a, d / np.linalg.norm(d), np.linalg.norm(d)

    def mesh(self, name, keep, cuts=(), relax=0, ease=0.0, group='body', slit=None):
        """Part of the body as a new mesh. keep: which vertices. cuts: (point, normal, parts), all in the rest pose;
        what lies beyond the plane goes. slit: half the width of an opening down the front. Every vertex remembers its place in the rest pose."""
        bm = bmesh.new()
        L = bm.verts.layers
        P, M, K = L.float_vector.new('posed'), L.float_color.new('info'), L.int.new('part')
        made, nf = {}, 0
        for g, f in self.faces:
            if not group(g) if callable(group) else g != group:
                continue
            if not all(keep[i] for i in f):
                continue
            for i in f:
                if i not in made:
                    q = made[i] = bm.verts.new(self.rest[i])
                    q[P], q[K] = self.v[i], int(self.part[i])
                    q[M] = (0, self.lips[i], self.brows[i], 1)
            bm.faces.new([made[i] for i in f])
        for co, no, parts in cuts:
            fs = [f for f in bm.faces if all(x[K] in parts for x in f.verts)]
            es = {e for f in fs for e in f.edges}
            vs = {x for f in fs for x in f.verts}
            bmesh.ops.bisect_plane(bm, geom=[*vs, *es, *fs], dist=1e-5, plane_co=co, plane_no=no, clear_outer=True)
        if slit:
            for x in (-slit, slit):
                bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], dist=1e-5, plane_co=(x, 0, 0), plane_no=(1, 0, 0))
            y = self.J['spine03'][1]
            gone = [f for f in bm.faces if abs(f.calc_center_median().x) < slit and f.calc_center_median().y < y]
            bmesh.ops.delete(bm, geom=gone, context='FACES')
        R = L.float_vector.new('rest')
        P = L.float_vector['posed']
        for x in bm.verts:
            x[R] = x.co.copy()
            x.co = x[P]
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        o = link(bpy.data.objects.new(name, me))
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        if relax or ease:
            co = get(me)
            nb = neighbours(me)
            for _ in range(relax):
                co = co * .4 + nb(co) * .6
            put(me, co)
            n = np.empty(len(co) * 3, 'f')
            me.vertices.foreach_get('normal', n)
            put(me, co + n.reshape(-1, 3) * ease)
        return o

    def body(self):
        """The whole body, which cloth falls on."""
        o = self.mesh('Collide', np.ones(len(self.v), bool))
        m = o.modifiers.new('c', 'COLLISION')
        o.collision.thickness_outer = .004
        o.collision.cloth_friction = 12
        o.hide_render = True
        self.collide = o
        return o

    def hang(self, o, pin, loose=.06, frames=26, stiff=12, bend=.4, levels=1, mass=.25, inner=()):
        """Lets a garment fall on the body. pin: function of rest and part that says how firmly a vertex is held.
        loose: how much larger the cloth is than the body under it, which makes the folds."""
        if self.collide is None:
            self.body()
        apply(o, 'SUBSURF', levels=levels, render_levels=levels, boundary_smooth='PRESERVE_CORNERS')
        rest = attr(o, 'rest')
        g = o.vertex_groups.new(name='pin')
        for i, w in enumerate(pin(rest)):
            if w > 0:
                g.add([i], float(min(1, w)), 'REPLACE')
        for q in inner:
            if not q.collision:
                q.modifiers.new('c', 'COLLISION')
            q.collision.thickness_outer = .003
        m = o.modifiers.new('cloth', 'CLOTH')
        s, c = m.settings, m.collision_settings
        s.quality, s.mass, s.air_damping = 7, mass, 2
        s.tension_stiffness = s.compression_stiffness = stiff
        s.shear_stiffness, s.bending_stiffness = stiff * .4, bend
        s.vertex_group_mass, s.pin_stiffness = 'pin', 1
        s.shrink_min = -loose
        c.distance_min, c.collision_quality = .004, 3
        c.use_self_collision, c.self_distance_min = True, .003
        sc = bpy.context.scene
        sc.frame_start, sc.frame_end = 1, frames
        m.point_cache.frame_start, m.point_cache.frame_end = 1, frames
        for f in range(1, frames + 1):
            sc.frame_set(f)
        freeze(o)
        # the fabric keeps its straight threads
        rest, nb = attr(o, 'rest').astype(float), neighbours(o.data)
        edge = np.zeros(len(rest), bool)
        edge[[i for ring in loops(o) for i in ring]] = True
        for _ in range(3):
            rest = np.where(edge[:, None], rest, rest * .4 + nb(rest) * .6)
        o.data.attributes['rest'].data.foreach_set('vector', rest.astype('f').ravel())
        for q in inner:
            for k in [k for k in q.modifiers if k.type == 'COLLISION']:
                q.modifiers.remove(k)
        sc.frame_set(1)
        return o

    def thing(self, m, name, gid, bone=None):
        """Something stiff, modelled on the resting body and carried along by one bone."""
        o = m.object(name)
        me = o.data
        c = get(me)
        me.attributes.new('rest', 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', c.ravel())
        me.attributes.new('info', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', np.tile((gid / 32, 0, 0, 1), len(c)).astype('f'))
        if bone:
            put(me, (c - self.bones[bone][1]) @ self.R[bone].T + self.H[bone])
        me.materials.clear()
        self.done.append(o)
        return o

    def finish(self, o, gid, levels=1, thick=0.0):
        """Marks an object with the number of its fabric and adds it to the person."""
        if levels:
            apply(o, 'SUBSURF', levels=levels, render_levels=levels, boundary_smooth='PRESERVE_CORNERS')
        if thick:
            apply(o, 'SOLIDIFY', thickness=thick, offset=-1, use_rim=True, use_rim_only=True)
        me = o.data
        a = me.attributes['info']
        c = np.empty(len(me.vertices) * 4, 'f')
        a.data.foreach_get('color', c)
        c[0::4] = gid / 32
        a.data.foreach_set('color', c)
        self.done.append(o)
        return o


def get(me):
    c = np.empty(len(me.vertices) * 3, 'f')
    me.vertices.foreach_get('co', c)
    return c.reshape(-1, 3)


def put(me, c):
    me.vertices.foreach_set('co', np.asarray(c, 'f').ravel())
    me.update()


def attr(o, name):
    a = np.empty(len(o.data.vertices) * 3, 'f')
    o.data.attributes[name].data.foreach_get('vector', a)
    return a.reshape(-1, 3)


def neighbours(me):
    e = np.empty(len(me.edges) * 2, 'i')
    me.edges.foreach_get('vertices', e)
    a, b = e[0::2], e[1::2]
    n = np.bincount(np.concatenate([a, b]), minlength=len(me.vertices)).astype(float)[:, None]
    n[n == 0] = 1

    def mean(x):
        s = np.zeros_like(x, dtype=float)
        np.add.at(s, a, x[b])
        np.add.at(s, b, x[a])
        return s / n
    return mean


def only(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def apply(o, kind, **values):
    m = o.modifiers.new('m', kind)
    for k, v in values.items():
        setattr(m, k, v)
    only(o)
    bpy.ops.object.modifier_apply(modifier='m')


def freeze(o):
    """Keeps the shape that the modifiers give now."""
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()), preserve_all_data_layers=True, depsgraph=bpy.context.evaluated_depsgraph_get())
    o.modifiers.clear()
    o.data = me


def loops(o):
    """The open edges as rings of vertex numbers."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    left = {e for e in bm.edges if e.is_boundary}
    out = []
    while left:
        e = left.pop()
        ring = [e.verts[0], e.verts[1]]
        while True:
            n = next((x for x in ring[-1].link_edges if x in left), None)
            if n is None:
                break
            left.discard(n)
            q = n.other_vert(ring[-1])
            if q is ring[0]:
                break
            ring.append(q)
        out.append([x.index for x in ring])
    bm.free()
    return out
