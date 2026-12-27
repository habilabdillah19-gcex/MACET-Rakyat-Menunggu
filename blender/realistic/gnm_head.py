"""Heads from GNM Head, Google's statistical model of the human head (Apache 2.0, see CREDITS.md): a face of its own for
everybody who is seen from close by. The people are drawn at random from the model, so nobody real is shown.
Expected in MACET_SOURCES/gnm: gnm_head.npz, identity_decoder_model.npz and expression_decoder_model.npz, see README.md."""
import numpy as np
from paint import ramp
from common import *
import os

GNM = os.environ.get('MACET_SOURCES', '.') + '/gnm'
ETHNICITIES = ('middle_eastern', 'asian', 'white', 'black')
EXPRESSIONS = ('surprise', 'disgust', 'suck', 'compress_face', 'stretch_face', 'happy', 'squint', 'platysma', 'blow', 'funneler', 'smile_wide', 'corners_down',
               'pucker', 'wink_left', 'wink_right', 'mouth_left', 'mouth_right', 'lips_roll_in', 'snarl', 'tongue_center')
_model = {}


def model():
    if not _model:
        with np.load(GNM + '/gnm_head.npz', allow_pickle=False) as d:
            for k in ('template_vertex_positions', 'vertex_identity_basis', 'expression_basis', 'quads', 'vertex_groups', 'vertex_group_names', 'joint_identity_basis', 'template_joint_positions'):
                _model[k] = d[k]
        _model['groups'] = {str(n): w for n, w in zip(_model['vertex_group_names'], _model['vertex_groups'])}
    return _model


def _decode(kind, z, label):
    """The small network that turns a throw of the dice and a label into the numbers of the model."""
    with np.load(f'{GNM}/{kind}_decoder_model.npz', allow_pickle=False) as d:
        x = np.concatenate([z, label])
        for i, act in enumerate(d['activations']):
            x = x @ d[f'kernel_{i}'] + d[f'bias_{i}']
            if str(act) == 'relu':
                x = np.maximum(x, 0)
    return x


def identity(seed, female=0., mix=None, spread=.8):
    """spread: how far this person is from the average."""
    label = np.zeros(6)
    label[0], label[1] = female, 1 - female
    for k, w in (mix or {'asian': 1}).items():
        label[2 + ETHNICITIES.index(k)] = w
    return _decode('identity', np.random.default_rng(seed).normal(size=64) * spread, label)


def expression(weights):
    """The sum of the average faces that people make, such as {'happy': .4}."""
    m = model()
    out = np.zeros(m['expression_basis'].shape[0])
    for name, w in weights.items():
        label = np.zeros(20)
        label[EXPRESSIONS.index(name)] = 1
        out += w * _decode('expression', np.zeros(64), label)
    return out


def shape(who, face=None):
    """All points of this head in metres, turned like the bodies: x to its left, y to the back, z up."""
    m = model()
    v = m['template_vertex_positions'] + np.tensordot(who, m['vertex_identity_basis'], 1)
    if face is not None:
        v = v + np.tensordot(face, m['expression_basis'], 1)
    return np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1).astype(float)


class Face:
    """One GNM head, laid over the head of a MakeHuman body at rest. Its neck runs into the neck of that body."""

    def __init__(self, p, seed, female=0., mix=None, face=None, spread=.8):
        from mathutils.bvhtree import BVHTree
        from mathutils.kdtree import KDTree
        m = model()
        g = m['groups']
        v = shape(identity(seed, female, mix, spread), expression(face) if face else None)
        still = shape(identity(seed, female, mix, spread))      # a smile must not move the head
        skin = g['skin'] > .5
        eye = lambda q, k: (q[g[k] > .5].min(0) + q[g[k] > .5].max(0)) / 2
        lips = lambda q: q[(g['upper_lip'] > .5) | (g['lower_lip'] > .5)].mean(0)
        mine = p.rest[(p.region == 'head') & (np.arange(len(p.part)) < 13380)]
        mouth = (p.rest * p.lips[:, None]).sum(0) / p.lips.sum()
        their = still[skin & (still[:, 2] > lips(still)[2])]
        above = mine[mine[:, 2] > mouth[2]]
        k = float(np.clip((above[:, 2].max() - mouth[2]) / (their[:, 2].max() - lips(still)[2]), .92, 1.10))
        move = np.array((0, (above[:, 1].min() + above[:, 1].max() - k * (their[:, 1].min() + their[:, 1].max())) / 2, mouth[2] - k * lips(still)[2]))
        v = v * k + move
        still = still * k + move
        self.lips = lips(still)
        self.eyes = [(eye(v, e), k * .0147) for e in ('left_eye', 'right_eye')]
        ez = (self.eyes[0][0][2] + self.eyes[1][0][2]) / 2
        # eyebrows: a bow over each eye, thin at the temple
        x0 = abs(self.eyes[0][0][0])
        t = np.linspace(0, 1, 24)
        bow = np.stack([x0 + k * (-.0185 + .041 * t), ez + k * (.0195 + .0075 * np.sin(np.pi * np.clip(t * 1.05, 0, 1) ** 1.5) - .0045 * t ** 3)], 1)
        d = np.stack([np.hypot(abs(v[:, 0]) - a, v[:, 2] - b) for a, b in bow])
        at = d.argmin(0)
        lift = v[:, 2] - still[:, 2]
        d = np.stack([np.hypot(abs(v[:, 0]) - a, v[:, 2] - lift - b) for a, b in bow])
        thick = k * (.0042 - .0022 * (at / 23.) ** 1.5) * (1 - .25 * female)
        self.brow_of = np.clip(1 - d.min(0) / thick * .5, 0, 1) * (v[:, 1] < self.eyes[0][0][1] + .03) * skin
        self.brow = np.array((0, self.eyes[0][0][1] - .012, ez + k * .021))
        self.lip_of = np.clip(g['upper_lip'] + g['lower_lip'], 0, 1)
        head = still[skin & (still[:, 2] > self.lips[2])]
        crown = head[:, 2].max()
        self.skull = crown, head[:, 1].min(), head[:, 1].max(), abs(head[head[:, 2] > crown - .09][:, 0]).max()
        # the neck becomes that of the body, so collars and shirts fit
        body = [f for q, f in p.faces if q == 'body' and all(p.part[i] in (0, 1, 2, 5) for i in f)]
        tree = BVHTree.FromPolygons([tuple(q) for q in p.rest], body)
        n = p.J['neck01']
        w = 1 - ramp(v[:, 2], n[2] - .005, n[2] + .055)
        for i in np.nonzero((w > 0) & skin)[0]:
            v[i] = v[i] * (1 - w[i]) + np.array(tree.find_nearest(Vector(v[i]))[0]) * w[i]
        self.rest = v
        gap = v[g['upper_lip'] > .5][:, 2].mean() - v[g['lower_lip'] > .5][:, 2].mean() - (still[g['upper_lip'] > .5][:, 2].mean() - still[g['lower_lip'] > .5][:, 2].mean())
        self.open = gap > .0015       # teeth show
        self.quads = m['quads']
        self.posed = self._carry(p, v, KDTree)

    def _carry(self, p, v, KDTree):
        """Where the pose of the body takes every point: each follows the bones of the skin next to it."""
        ids = sorted({i for q, f in p.faces if q == 'body' for i in f if p.part[i] in (0, 1, 2, 5)})
        tree = KDTree(len(ids))
        for i in ids:
            tree.insert(p.rest[i], i)
        tree.balance()
        names = [b for b in p.R if 'neck' in b or 'spine' in b or 'clavicle' in b or 'shoulder' in b or 'upperarm' in b]
        W = np.zeros((len(p.rest), len(names) + 1))
        from human import base
        for b, pairs in base(p.name)[3].items():
            col = names.index(b) if b in names else len(names)
            for i, x in pairs:
                W[int(i), col] += x
        names = [*names, 'head']
        out = np.zeros_like(v)
        moved = [(v - p.bones[b][1]) @ p.R[b].T + p.H[b] for b in names]
        w = np.zeros((len(v), len(names)))
        for i, q in enumerate(v):
            if q[2] > self.lips[2] - .02:
                w[i, -1] = 1
                continue
            for _, j, d in tree.find_n(q, 5):
                w[i] += W[j] / max(W[j].sum(), 1e-6) / (d + .003)
        w /= w.sum(1, keepdims=True)
        for c, q in enumerate(moved):
            out += q * w[:, c:c + 1]
        return out

    def tree(self):
        from mathutils.bvhtree import BVHTree
        on = model()['groups']['skin_exterior'] > .5
        return BVHTree.FromPolygons([tuple(q) for q in self.rest], [tuple(f) for f in self.quads if on[f].all()])

    def teeth(self):
        """Both rows as two bent bands: hundreds of tiny faces would fall apart in a light mesh. The gaps are painted."""
        g = model()['groups']
        m, rest = Mesh(), []
        for part, up in (('upper_teeth_and_gums', True), ('lower_teeth_and_gums', False)):
            on = (g[part] > .5) & (g['teeth'] > .5)
            r, q = self.rest[on], self.posed[on]
            half = np.abs(r[:, 0]).max() * .92
            grid = []
            for end in (0, 1, 2):
                row = []
                for x in np.linspace(-half, half, 17):
                    near = np.nonzero(np.abs(r[:, 0] - x) < half / 9)[0]
                    front = near[r[near, 1] < r[near, 1].min() + .0035]
                    z = np.percentile(r[front, 2], (6, 50, 94)[end])
                    at = front[np.argmin(np.abs(r[front, 2] - z) + np.abs(r[front, 0] - x))]
                    row.append(at)
                grid.append(row)
            for pick, out in ((q, m), (r, rest)):
                rows = np.array([[pick[i] for i in row] for row in grid])
                for _ in range(2):
                    rows[:, 1:-1] = (rows[:, :-2] + 2 * rows[:, 1:-1] + rows[:, 2:]) / 4
                if out is m:
                    m.grid([[Vector(c) for c in row] for row in rows], 'Black plastic')
                else:
                    rest.append(rows.reshape(-1, 3))
        o = m.object('Teeth', weld=False)
        o.data.materials.clear()
        n = len(o.data.vertices)
        o.data.attributes.new('rest', 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', np.concatenate(rest).astype('f').ravel())
        o.data.attributes.new('info', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', np.tile((0, 0, 0, 1), n).astype('f'))
        return o

    def mesh(self, name, keep, below=None):
        """The part of the head where keep is true, ready for Person.finish. below: a plane that cuts it off at rest."""
        import bmesh
        bm = bmesh.new()
        L = bm.verts.layers
        P, M, R = L.float_vector.new('posed'), L.float_color.new('info'), L.float_vector.new('rest')
        made = {}
        for f in self.quads:
            if not keep[f].all():
                continue
            for i in f:
                if i not in made:
                    q = made[i] = bm.verts.new(self.rest[i])
                    q[P] = self.posed[i]
                    q[M] = (0, self.lip_of[i], self.brow_of[i], 1)
            bm.faces.new([made[i] for i in f])
        if below:
            bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], dist=1e-5, plane_co=below[0], plane_no=below[1], clear_outer=True)
        P, R = L.float_vector['posed'], L.float_vector['rest']
        for x in bm.verts:
            x[R] = x.co.copy()
            x.co = x[P]
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        return link(bpy.data.objects.new(name, me))
