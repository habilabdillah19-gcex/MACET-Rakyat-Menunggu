"""Skin and hair from photographs. The pictures belong to the MakeHuman body (CC0, see CREDITS.md), so every place on a
person is looked up on that body: hands and feet directly, the GNM face by the marks that both heads have.
Expected in MACET_SOURCES/mhdata: the folders skins, hair and eyebrows of the MakeHuman system assets, see README.md."""
from common import *
from human import SRC
from paint import ramp
import numpy as np
import os

DATA = os.environ.get('MACET_SOURCES', '.') + '/mhdata'
# Whose skin: a photograph and a pair of eyebrows from the MakeHuman assets.
PHOTO = dict(Hawker_A=('old_lightskinned_male_diffuse2', 9), Hawker_B=('middleage_lightskinned_male_diffuse2', 4), Passenger=('middleage_lightskinned_male_diffuse2', 8),
             Rider_A=('young_lightskinned_male_diffuse3', 1), Rider_B=('young_lightskinned_female_diffuse3', 1), Rider_C=('young_lightskinned_male_diffuse2', 8), Escort=('young_lightskinned_male_diffuse3', 4),
             Walker_A=('old_lightskinned_male_diffuse2', 12), Walker_B=('young_lightskinned_female_diffuse3', 1), Walker_C=('middleage_lightskinned_female_diffuse2', 10), Walker_D=('young_lightskinned_male_diffuse3', 8))
# Where the pictures show the inside of the eyes, the nose and the mouth: never the nearest skin.
INSIDE = ((.0, .158, .54, .64), (.25, .437, .16, .37), (.75, .932, .0, .14))
_uv = {}


def body_uv():
    """The faces of the body with the place of every corner in the picture."""
    if not _uv:
        vt, faces, corners, group = [], [], [], ''
        for line in open(SRC + '/base.obj'):
            if line.startswith('vt '):
                vt.append([float(x) for x in line.split()[1:3]])
            elif line.startswith('g '):
                group = line[2:].strip()
            elif line.startswith('f ') and group == 'body':
                q = [p.split('/') for p in line.split()[1:]]
                mid = np.mean([vt[int(p[1]) - 1] for p in q], 0)
                if any(a < mid[0] < b and c < mid[1] < d for a, b, c, d in INSIDE):
                    continue
                for k in range(2, len(q)):
                    tri = (q[0], q[k - 1], q[k])
                    faces.append([int(p[0]) - 1 for p in tri])
                    corners.append([int(p[1]) - 1 for p in tri])
        _uv.update(vt=np.array(vt), faces=np.array(faces), corners=np.array(corners))
    return _uv['vt'], _uv['faces'], _uv['corners']


def picture(path):
    """Linear colours, first row at the bottom, and how much each pixel covers."""
    from PIL import Image
    with Image.open(f'{DATA}/{path}') as im:
        a = np.asarray(im.convert('RGBA'), float)[::-1] / 255
    c = a[..., :3]
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4), a[..., 3]


def sample(img, uv):
    """Smooth lookup. img: rows of pixels with or without channels."""
    h, w = img.shape[:2]
    x, y = np.clip(uv[:, 0] * w - .5, 0, w - 1.001), np.clip(uv[:, 1] * h - .5, 0, h - 1.001)
    i, j = x.astype(int), y.astype(int)
    fx, fy = x - i, y - j
    if img.ndim > 2:
        fx, fy = fx[:, None], fy[:, None]
    return (img[j, i] * (1 - fx) + img[j, i + 1] * fx) * (1 - fy) + (img[j + 1, i] * (1 - fx) + img[j + 1, i + 1] * fx) * fy


def blur(img, r):
    """A box blur, twice."""
    for _ in range(2):
        for ax in (0, 1):
            pad = [(r + 1, r) if k == ax else (0, 0) for k in range(img.ndim)]
            s = np.cumsum(np.pad(img, pad, mode='edge'), ax)
            n = s.shape[ax]
            img = (np.take(s, range(2 * r + 1, n), ax) - np.take(s, range(n - 2 * r - 1), ax)) / (2 * r + 1)
    return img


class Warp:
    """A smooth map of space that takes every point of a to the same point of b."""

    def __init__(self, a, b):
        self.a = np.asarray(a, float)
        n = len(a)
        K = np.linalg.norm(self.a[:, None] - self.a[None], axis=2)
        P = np.hstack([np.ones((n, 1)), self.a])
        M = np.block([[K + np.eye(n) * 1e-4, P], [P.T, np.zeros((4, 4))]])
        self.w = np.linalg.solve(M, np.vstack([np.asarray(b, float) - self.a, np.zeros((4, 3))]))

    def __call__(self, p):
        out = np.empty((len(p), 3))
        for s in range(0, len(p), 100000):
            q = np.asarray(p[s:s + 100000], float)
            K = np.linalg.norm(q[:, None] - self.a[None], axis=2)
            out[s:s + 100000] = q + np.hstack([K, np.ones((len(q), 1)), q]) @ self.w
        return out


def _lids(tree, e, r):
    """The edge of the eyelids and the skin beyond them in eight directions, as seen from the front."""
    out = []
    for k in range(8):
        a = 2 * math.pi * k / 8
        d = np.array((math.cos(a), 0, math.sin(a)))
        last = None
        for s in np.arange(1.9, .1, -.04):
            h = tree.ray_cast(Vector(e + d * r * s) - Vector((0, .2, 0)), Vector((0, 1, 0)))[0]
            if h is None or h.y > e[1] - r * math.sqrt(max(0, 1 - s * s)) + .15 * r and s < 1.3:
                break
            last = np.array(h)
        out.append(last)
        far = tree.ray_cast(Vector(e + d * r * 1.9) - Vector((0, .2, 0)), Vector((0, 1, 0)))[0]
        out.append(np.array(far))
    return out


def _marks(v, tree, lips, eyes, ear):
    """The marks of a head at rest that looks to -Y. v: its skin, tree: the same for looking at. eyes: (middle, radius) of both.
    ear: |x| from which on it is ear."""
    out = []
    for (e, r), s in zip(eyes, (1, -1)):
        out += _lids(tree, e, r)
        ears = v[(v[:, 0] * s > ear) & (v[:, 2] > lips[:, 2].mean() - .01) & (v[:, 2] < e[2] + .05)]
        out += [ears[(ears[:, 2]).argmax()], ears[ears[:, 2].argmin()], ears[(ears[:, 0] * s).argmax()]]
    out += [lips[lips[:, 0].argmin()], lips[lips[:, 0].argmax()], lips[lips[:, 2].argmax()], lips[lips[:, 2].argmin()]]
    mid = v[abs(v[:, 0]) < .012]
    ez, lz = (eyes[0][0][2] + eyes[1][0][2]) / 2, lips[:, 2].mean()
    tip = mid[(mid[:, 2] > lz + .012) & (mid[:, 2] < ez)]
    out.append(tip[tip[:, 1].argmin()])
    def at(z):
        q = mid[(abs(mid[:, 2] - z) < .006) & (mid[:, 1] < eyes[0][0][1] + .03)]
        return np.array((0, q[:, 1].min(), z))
    front = mid[mid[:, 1] < eyes[0][0][1] + .03]
    low = front[(front[:, 2] < lz - .03) & (front[:, 2] > lz - .07)]
    chin = low[(low[:, 1] + .6 * low[:, 2]).argmin()]
    out += [at(ez), at(ez + .035), np.array((0, chin[1], chin[2]))]
    out += [v[v[:, 2].argmax()] * (0, 1, 1), v[(v[:, 1] - (abs(v[:, 2] - ez) > .05)).argmax()] * (0, 1, 1)]
    for s in (1, -1):
        side = v[(abs(v[:, 2] - ez - .055) < .012)]
        out.append(side[(side[:, 0] * s).argmax()])
        cheek = v[(abs(v[:, 2] - lz - .022) < .005) & (abs(v[:, 0] - s * .040) < .005) & (v[:, 1] < eyes[0][0][1] + .03)]
        out.append(cheek.mean(0))
        jaw = v[(abs(v[:, 2] - lz) < .006) & (v[:, 1] > eyes[0][0][1] + .025) & (v[:, 1] < eyes[0][0][1] + .055)]
        out.append(jaw[(jaw[:, 0] * s).argmax()])
    return np.array(out)


def head_marks(p, tree):
    """The same marks on the GNM head and on the MakeHuman head of this person."""
    from gnm_head import model
    g = model()['groups']
    f = p.face
    skin = g['skin_exterior'] > .5
    lips = f.rest[(np.maximum(g['upper_lip'], g['lower_lip']) > .5) & skin]
    theirs = _marks(f.rest[skin & (f.rest[:, 2] > f.lips[2] - .09)], f.tree(), lips, f.eyes, f.skull[3] + .002)
    ids = np.arange(len(p.part)) < 13380
    v = p.rest[ids & (p.part == 5)]
    lip = p.rest[ids & (p.lips > .33)]
    lip = lip[lip[:, 1] < lip[:, 1].min() + .035]
    eyes = []
    for n in ('helper-l-eye', 'helper-r-eye'):
        i = sorted({k for q, c in p.faces if q == n for k in c})
        lo, hi = p.rest[i].min(0), p.rest[i].max(0)
        eyes.append(((lo + hi) / 2, (hi - lo)[0] / 2))
    half = abs(v[v[:, 2] > v[:, 2].max() - .09][:, 0]).max()
    mine = _marks(v[v[:, 2] > lip[:, 2].mean() - .09], tree, lip, eyes, half + .002)
    return theirs, mine


class Skin:
    """The photograph of a skin, laid on one person."""

    def __init__(self, p, who, brows=None):
        """who: file name in skins/textures without _diffuse. brows: number of the eyebrows to draw."""
        from mathutils.bvhtree import BVHTree
        self.p = p
        self.vt, self.faces, self.corners = body_uv()
        self.color, _ = picture(f'skins/textures/{who}.png')
        self.tree = BVHTree.FromPolygons([tuple(q) for q in p.rest], [tuple(int(i) for i in f) for f in self.faces])
        self.warp = None
        if p.face:
            a, b = head_marks(p, self.tree)
            self.warp = Warp(a, b)
        lum = self.color @ (.3, .6, .1)
        self.fine = lum - blur(lum, 3)         # pores and little lines
        # what this photograph calls plain skin: the forehead
        self.plain = np.median(self.color[int(2048 * .42):int(2048 * .56), int(2048 * .74):int(2048 * .78)].reshape(-1, 3), 0)
        self.brows = Brows(p, brows) if brows else None

    def body_place(self, P):
        """Where these places of the person are on the MakeHuman body."""
        if self.warp is None:
            return P
        k = ramp(P[:, 2], self.p.J['neck01'][2] + .02, self.p.J['neck01'][2] + .075) * (abs(P[:, 0]) < .13)
        out = np.array(P, float)
        on = k > 0
        out[on] += (self.warp(P[on]) - P[on]) * k[on][:, None]
        return out

    def uv(self, Q):
        """The place in the picture of what is nearest on the body."""
        out = np.zeros((len(Q), 2))
        rest = self.p.rest
        for n, q in enumerate(Q):
            c, _, i, _ = self.tree.find_nearest(Vector(q))
            a, b, d = rest[self.faces[i]]
            u, v, w = b - a, d - a, np.array(c) - a
            uu, uv, vv, wu, wv = u @ u, u @ v, v @ v, w @ u, w @ v
            k = uu * vv - uv * uv
            s, t = ((vv * wu - uv * wv) / k, (uu * wv - uv * wu) / k) if k > 1e-18 else (0, 0)
            out[n] = (1 - s - t) * self.vt[self.corners[i][0]] + s * self.vt[self.corners[i][1]] + t * self.vt[self.corners[i][2]]
        return out

    def __call__(self, P, tone):
        """Linear colour in this tone, height in metres and how much eyebrow there is."""
        Q = self.body_place(P)
        uv = self.uv(Q)
        rel = np.clip(sample(self.color, uv) / self.plain, .02, 2.2)
        # dark skin differs less from place to place than the pale one in the picture, and is never pink
        rel = rel ** np.array((.80, .84, .86))
        h = np.clip(sample(self.fine, uv), -.05, .05) * .006
        return np.asarray(tone, float)[None] * rel, h, self.brows(Q) if self.brows else np.zeros(len(P))


def proxy(p, path):
    """A mesh that MakeHuman fits to the body, on the body of this person at rest: points, faces, corners in the picture."""
    refs, scale, on = [], {}, False
    for line in open(f'{DATA}/{path}.mhclo'):
        w = line.split()
        if not w:
            continue
        if w[0][1:] == '_scale' and len(w) == 4:
            scale[w[0][0]] = (int(w[1]), int(w[2]), float(w[3]))
        elif w[0] == 'verts':
            on = True
        elif on and w[0].isdigit():
            refs.append([float(x) for x in w])
        elif refs:
            break
    i = np.array([[int(x) for x in (r[:3] if len(r) > 1 else r * 3)] for r in refs])
    w = np.array([r[3:6] if len(r) > 1 else (1, 0, 0) for r in refs])
    d = np.array([r[6:9] if len(r) > 6 else (0, 0, 0) for r in refs])
    # the offsets are in the axes of MakeHuman and grow with the head
    axis = {'x': 0, 'y': 2, 'z': 1}
    k = np.ones(3)
    for a, (m, n, size) in scale.items():
        k['xyz'.index(a)] = abs(p.rest[m][axis[a]] - p.rest[n][axis[a]]) / size
    d = d * k
    v = np.einsum('nk,nkc->nc', w, p.rest[i]) + np.stack([d[:, 0], -d[:, 2], d[:, 1]], 1)
    with np.load(f'{DATA}/{path}.npz') as z:
        return v, z['fvert'].astype(int), z['texco'][z['fuvs'].astype(int)]


# Metres that the eyebrows sit above their place on the MakeHuman face, which has them right on the eyes.
HIGHER = .004


class Brows:
    """Eyebrows are a strip of cards just in front of the face: drawn into the skin instead."""

    def __init__(self, p, number):
        name = f'eyebrows/eyebrow{number:03d}/eyebrow{number:03d}'
        self.v, f, uv = proxy(p, name)
        self.f = np.concatenate([f[:, (0, 1, 2)], f[:, (0, 2, 3)]])
        self.uv = np.concatenate([uv[:, (0, 1, 2)], uv[:, (0, 2, 3)]])
        _, self.alpha = picture(name + '.png')
        from mathutils.bvhtree import BVHTree
        self.tree = BVHTree.FromPolygons([tuple(q) for q in self.v], [tuple(int(i) for i in q) for q in self.f])
        self.lo, self.hi = self.v.min(0) - .006, self.v.max(0) + .006 + (0, 0, HIGHER)

    def __call__(self, Q):
        out = np.zeros(len(Q))
        ids = np.nonzero(((Q > self.lo) & (Q < self.hi)).all(1))[0]
        uv, ok = np.zeros((len(ids), 2)), np.zeros(len(ids), bool)
        for n, i in enumerate(ids):
            c, _, k, _ = self.tree.ray_cast(Vector(Q[i]) + Vector((0, -.02, -HIGHER)), Vector((0, 1, 0)), .035)
            if c is None:
                continue
            a, b, d = self.v[self.f[k]]
            u, v, w = b - a, d - a, np.array(c) - a
            uu, uv_, vv, wu, wv = u @ u, u @ v, v @ v, w @ u, w @ v
            m = uu * vv - uv_ * uv_
            s, t = (vv * wu - uv_ * wv) / m, (uu * wv - uv_ * wu) / m
            uv[n], ok[n] = (1 - s - t) * self.uv[k][0] + s * self.uv[k][1] + t * self.uv[k][2], True
        out[ids[ok]] = sample(self.alpha, uv[ok])
        return out


def strands(style):
    """The picture of this hair without its colour, so that everybody has their own."""
    from PIL import Image
    c, a = picture(f'hair/{style}/{style}_diffuse.png')
    lum = c @ (.3, .6, .1)
    lum = lum / np.average(lum, weights=a + 1e-6)
    lum = np.clip(.42 * lum ** 1.4, 0, 1)
    # the colour runs on where the strands end, or their tips would have a pale rim
    fill, w = lum * (a > .5), (a > .5).astype(float)
    for r in (2, 6, 20, 60):
        near = blur(w, r)
        fill = np.where(w > 0, fill, np.where(near > 1e-4, blur(fill * (w > 0), r) / np.maximum(near, 1e-4), 0))
        w = np.maximum(w, (near > 1e-4))
    from paint import srgb
    g = srgb(fill)[::-1]
    im = Image.fromarray((np.dstack([g, g, g, a[::-1]]) * 255 + .5).astype('u1')).resize((1024, 1024), Image.LANCZOS)
    im.save(TEXTURES / f'Hair_{style}.png', optimize=True)


def hair(p, style, color, root, lift=.002):
    """Cards of hair from the MakeHuman assets, moved from its head to this one. Gives the object."""
    from panels import enter
    v, faces, uv = proxy(p, f'hair/{style}/{style}')
    f = p.face
    from mathutils.bvhtree import BVHTree
    _, bf, _ = body_uv()
    a, b = head_marks(p, BVHTree.FromPolygons([tuple(q) for q in p.rest], [tuple(int(i) for i in q) for q in bf]))
    v = Warp(b, a)(v)
    # nothing of it inside the skull
    tree = f.tree()
    for i, q in enumerate(v):
        c, n, _, _ = tree.find_nearest(Vector(q))
        d = (Vector(q) - c).dot(n)
        if d < lift:
            v[i] = np.array(c + n * lift)
    j = p.bones['head'][1]
    v = (v - j) @ p.R['head'].T + p.H['head']
    strands(style)
    key = f'Hair {p.name.replace("_", " ")}'
    enter(dict(name=key, color=list(color), smoothness=.42, metallic=0, albedo=f'Hair_{style}.png', hair=True))
    me = bpy.data.meshes.new('Hair')
    me.from_pydata([tuple(q) for q in v], [], [tuple(int(i) for i in q) for q in faces])
    me.materials.append(material(key))
    me.uv_layers.new(name='UVMap').data.foreach_set('uv', uv.reshape(-1).astype('f'))
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    me.validate()
    o = link(bpy.data.objects.new('Hair', me))
    o.parent = root
    return o
