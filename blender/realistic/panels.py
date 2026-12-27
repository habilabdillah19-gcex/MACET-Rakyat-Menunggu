"""Draws the small relief of bodywork: creases, panel gaps, seams, screws and dirt, as one sheet of textures per vehicle.
Everything is given in metres on the vehicle, seen from the side, the front, the rear or above. Left and right are the same."""
import json
from common import *
import numpy as np
from paint import noise, ramp, save, srgb


def curve(pts, steps=10):
    """A smooth line through the points."""
    from scooters import between
    return np.array(between([tuple(map(float, p)) for p in pts], steps))


class Panels:
    VIEWS = ('side', 'top', 'front', 'rear')

    def __init__(self, length, width, height, size, tint=(1, 1, 1)):
        self.L, self.W, self.H, self.size = length / 2 + .03, width / 2 + .03, height + .03, size
        total = max(2 * self.L, 2 * self.H + self.W)
        self.k = size / total                # pixels in a metre
        w, h = 2 * self.L, self.H
        # where each view begins, in metres on the sheet: along u and v
        self.at = dict(side=(0, 0), top=(0, h), front=(0, h + self.W), rear=(self.W + .02, h + self.W))
        self.span = dict(side=(w, h), top=(w, self.W), front=(self.W, h), rear=(self.W, h))
        self.origin = dict(side=(-self.L, 0), top=(-self.L, 0), front=(0, 0), rear=(0, 0))
        self.h = {v: np.zeros(self._shape(v)) for v in self.VIEWS}
        self.shade = {v: np.ones(self._shape(v)) for v in self.VIEWS}
        self.rough = {v: np.zeros(self._shape(v)) for v in self.VIEWS}
        self.glass = {v: np.zeros(self._shape(v)) for v in self.VIEWS}
        self.black = {v: np.zeros(self._shape(v)) for v in self.VIEWS}
        self.tint = tint

    def _shape(self, v):
        return tuple(int(self.span[v][i] * self.k) for i in (1, 0))

    def _grid(self, v):
        h, w = self._shape(v)
        a = self.origin[v][0] + (np.arange(w) + .5) / self.k
        b = self.origin[v][1] + (np.arange(h) + .5) / self.k
        return np.meshgrid(a, b)

    def _near(self, v, pts, reach):
        """Distance to a line, which side of it (above is positive), and how far along, for the pixels around it."""
        pts = np.asarray(pts, float)
        lo, hi = pts.min(0) - reach, pts.max(0) + reach
        o, (H, W) = self.origin[v], self._shape(v)
        x0, x1 = (int(np.clip((q - o[0]) * self.k, 0, W)) for q in (lo[0], hi[0] + 1 / self.k))
        y0, y1 = (int(np.clip((q - o[1]) * self.k, 0, H)) for q in (lo[1], hi[1] + 1 / self.k))
        box = np.s_[y0:y1, x0:x1]
        a = o[0] + (np.arange(x0, x1) + .5) / self.k
        b = o[1] + (np.arange(y0, y1) + .5) / self.k
        A, B = np.meshgrid(a, b)
        d, s, t = np.full(A.shape, 9.), np.ones(A.shape), np.zeros(A.shape)
        gone = 0.
        for p, q in zip(pts, pts[1:]):
            e = q - p
            l = np.hypot(*e)
            if l < 1e-6:
                continue
            u = np.clip(((A - p[0]) * e[0] + (B - p[1]) * e[1]) / l ** 2, 0, 1)
            dx, dy = A - p[0] - u * e[0], B - p[1] - u * e[1]
            r = np.hypot(dx, dy)
            m = r < d
            d[m] = r[m]
            up = np.array((-e[1], e[0])) * (1 if e[0] > 0 or e[0] == 0 and e[1] > 0 else -1)
            s[m] = np.sign(dx * up[0] + dy * up[1])[m]
            t[m] = (gone + u * l)[m]
            gone += l
        return box, d, s, t / max(gone, 1e-6)

    def groove(self, v, pts, width=.005, depth=.003, dark=.12, smooth=False):
        """A gap between two panels, with softly rounded edges."""
        pts = curve(pts) if smooth else pts
        w = max(width, 1.7 / self.k)
        box, d, _, _ = self._near(v, pts, w * 3)
        inside = 1 - ramp(d, w * .35, w * .75)
        self.h[v][box] -= depth * inside + .0007 * np.exp(-(d / (w * 1.5)) ** 2)
        self.shade[v][box] *= 1 - (1 - dark) * inside
        self.shade[v][box] *= 1 - .22 * np.exp(-(d / (w * 2)) ** 2)

    def crease(self, v, pts, high=.008, up=.05, down=.10, fade=(.08, .08), sharp=.004):
        """A character line: the metal rises to an edge and falls away on both sides, faster above than below."""
        box, d, s, t = self._near(v, curve(pts), max(up, down) * 4)
        r = np.where(s > 0, up, down)
        q = np.sqrt(d * d + sharp * sharp) - sharp
        ends = ramp(t, 0, fade[0] + 1e-6) * ramp(1 - t, 0, fade[1] + 1e-6)
        self.h[v][box] += high * np.exp(-q / r) * ends

    def swell(self, v, at, size, high):
        """A soft bulge or, with a negative height, a dent."""
        A, B = self._grid(v)
        self.h[v] += high * np.exp(-(((A - at[0]) / size[0]) ** 2 + ((B - at[1]) / size[1]) ** 2))

    def plate(self, v, at, size, depth=.004, corner=.01, dark=1., soft=.003, rough=0.):
        """A sunken or raised field with rounded corners."""
        A, B = self._grid(v)
        qx, qy = abs(A - at[0]) - size[0] / 2 + corner, abs(B - at[1]) - size[1] / 2 + corner
        d = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - corner
        soft = max(soft, 1.5 / self.k)
        m = 1 - ramp(d, -soft, 0)
        self.h[v] += depth * m
        self.shade[v] *= (1 - (1 - dark) * m) * (1 - .3 * np.exp(-(d / (soft * 1.2)) ** 2))
        self.rough[v] += rough * m

    def ring(self, v, at, r, width, high, start=0., end=2 * math.pi):
        """The raised edge around a wheel opening."""
        A, B = self._grid(v)
        d = np.hypot(A - at[0], B - at[1]) - r
        self.h[v] += high * np.exp(-(d / width) ** 2) * (d > -width * 2)

    def _field(self, v, pts, corner):
        """1 inside a closed outline with rounded corners."""
        A, B = self._grid(v)
        inside = np.zeros(A.shape, bool)
        for (ax, ay), (bx, by) in zip(pts, [*pts[1:], pts[0]]):
            if ay != by:
                inside ^= ((ay > B) != (by > B)) & (A < (bx - ax) * (B - ay) / (by - ay) + ax)
        m = inside.astype(float)
        n = max(1, int(corner * self.k * .6))
        for ax in (0, 1) * 3:
            pad = [(0, 0), (0, 0)]
            pad[ax] = (n + 1, n)
            c = np.cumsum(np.pad(m, pad, 'edge'), ax)
            m = (np.take(c, range(2 * n + 1, c.shape[ax]), ax) - np.take(c, range(0, c.shape[ax] - 2 * n - 1), ax)) / (2 * n + 1)
        return m

    def window(self, v, pts, corner=.035, seal=.012, frit=.0):
        """Glass in a rubber seal. frit: how far the black print reaches in from the edge."""
        m = self._field(v, pts, corner)
        w = seal / corner * .55
        s = 1.2 / (corner * self.k)
        rim = ramp(m, .5 - w - s, .5 - w + s)
        pane = ramp(m, .5 - s, .5 + s)
        self.black[v] = np.maximum(self.black[v], rim)
        self.glass[v] = np.maximum(self.glass[v] * (1 - rim), pane)
        self.h[v] = self.h[v] * (1 - rim) + .0035 * (rim - pane) - .002 * pane
        self.shade[v] = self.shade[v] * (1 - rim) + rim
        if frit:
            k = ramp(m, .5 + frit / corner * .55 + .1, .5 + frit / corner * .55)
            self.rough[v] += .10 * pane * k

    def trim(self, v, pts, corner=.02, depth=0.):
        """A field of black plastic."""
        m = self._field(v, pts, corner)
        s = 1.2 / (corner * self.k)
        m = ramp(m, .5 - s, .5 + s)
        self.black[v] = np.maximum(self.black[v], m)
        self.h[v] += depth * m

    def screw(self, v, at, r=.007):
        A, B = self._grid(v)
        d = np.hypot(A - at[0], B - at[1])
        m = 1 - ramp(d, r * .8, r)
        self.h[v] += m * (.0015 - .0035 * (d < r * .45))
        self.shade[v] *= 1 - .65 * m * (d < r * .5) - .35 * np.exp(-((d - r) / (r * .25)) ** 2)

    def finish(self, name, colour, shine=.88, metallic=.05, stain=.12, dust=(.12, .85, .5)):
        """Saves the textures and registers the material. Gives its name."""
        n = self.size
        H, S, R, mask = np.zeros((n, n)), np.ones((n, n)), np.zeros((n, n)), np.zeros((n, n), bool)
        G, K = np.zeros((n, n)), np.zeros((n, n))
        P = np.zeros((n, n, 3))
        for i, v in enumerate(self.VIEWS):
            h, w = self._shape(v)
            x, y = (int(q * self.k) for q in self.at[v])
            h, w = min(h, n - y), min(w, n - x)
            box = np.s_[y:y + h, x:x + w]
            A, B = self._grid(v)
            H[box], S[box], R[box], mask[box] = self.h[v][:h, :w], self.shade[v][:h, :w], self.rough[v][:h, :w], True
            G[box], K[box] = self.glass[v][:h, :w], self.black[v][:h, :w]
            P[box] = np.stack([A[:h, :w], B[:h, :w], np.full((h, w), i * 3.)], -1)
        q = P.reshape(-1, 3)
        coarse, fine = noise(q, (.16, .22, 1), 5, 3).reshape(n, n), noise(q, .012, 6, 2).reshape(n, n)
        runs = noise(q, (.012, .30, 1), 7, 2).reshape(n, n)
        wave = noise(q, .05, 8, 2).reshape(n, n)
        H = H + .00022 * wave              # sheet metal is never quite flat
        nrm = np.ones((n, n, 3))
        for ax, k in ((1, 0), (0, 1)):
            s = (np.roll(H, -1, ax) - np.roll(H, 1, ax)) * self.k / 2
            nrm[..., k] = -np.clip(s, -1.5, 1.5)
        nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
        dirt = np.clip(.10 * coarse + .16 * np.clip(runs - .45, 0, 1), 0, 1)
        G, K = np.clip(G, 0, 1), np.clip(K, 0, 1)
        c = S * (1 - dirt * (1 - .6 * G))
        save(srgb(np.repeat(c[..., None], 3, 2) * self.tint), f'Body_{name}.jpg')
        save(nrm * .5 + .5, f'Body_{name}_N.jpg', 93)
        rough = np.clip(1 - shine + R + .10 * coarse * coarse + .05 * fine + .10 * np.clip(runs - .5, 0, 1) + .35 * (1 - S), 0, 1)
        rough = rough * (1 - K) + (.42 + .12 * fine) * K
        rough = rough * (1 - G) + (.05 + R + .07 * coarse * runs) * G
        save(np.stack([np.clip(rough, 0, 1), G, K], -1), f'Body_{name}_R.jpg', 90)
        key = 'Body ' + name
        enter(dict(name=key, color=list(colour), smoothness=shine, metallic=metallic, albedo=f'Body_{name}.jpg', normal=f'Body_{name}_N.jpg',
                   roughness=f'Body_{name}_R.jpg', shader='body', stain=stain, dust=list(dust)))
        return key

    def wrap(self, o, old, new, view=None):
        """Lays the sheet over an object and gives the surfaces with the old materials the new one.
        view: may name the view for a place and a normal, for sloping glass."""
        me = o.data
        uv = me.uv_layers[0].data
        slots = [i for i, m in enumerate(me.materials) if m.name.split('.')[0] in old]
        me.materials[slots[0]] = material(new)
        n = self.size / self.k
        for p in me.polygons:
            if p.material_index not in slots:
                continue
            p.material_index = slots[0]
            a = [abs(p.normal.x), abs(p.normal.y) * 1.04, abs(p.normal.z) * .92]
            i = a.index(max(a))
            v = 'side' if i == 0 else 'top' if i == 2 else 'front' if p.normal.y < 0 else 'rear'
            if view:
                v = view(p.center, p.normal) or v
                i = 0 if v == 'side' else 2 if v == 'top' else 1
            for l in p.loop_indices:
                c = me.vertices[me.loops[l].vertex_index].co
                q = (c.y, c.z) if i == 0 else (c.y, abs(c.x)) if i == 2 else (abs(c.x), c.z)
                at, org, span = self.at[v], self.origin[v], self.span[v]
                uv[l].uv = [(at[k] + min(max(q[k] - org[k], .002), span[k] - .002)) / n for k in (0, 1)]


def enter(entry):
    """Adds one material to the table. Values that the table already has for it stay, because they are tuned by eye."""
    import fcntl
    with open(ROOT / 'game/materials/materials.json', 'r+') as f:
        fcntl.flock(f, fcntl.LOCK_EX)
        table = json.load(f)
        old = next((m for m in table['materials'] if m['name'] == entry['name']), None)
        if old is None:
            table['materials'].append(entry)
        else:
            entry = {**entry, **old}
            old.update(entry)
        SPECS[entry['name']] = entry
        f.seek(0)
        f.truncate()
        json.dump(table, f, indent=1)
        f.write('\n')
