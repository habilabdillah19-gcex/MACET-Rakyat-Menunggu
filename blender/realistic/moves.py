"""Movements of real people, from the motion capture database of Carnegie Mellon University (free for every use, see CREDITS.md).
Writes game/data/moves.json, which game/world/puppet.gd plays on any person:
  python moves.py <folder with the .bvh files>
Turns are those of the whole person, seen from the MakeHuman body at rest, in the axes of the game (Y up, facing Z)."""
from pathlib import Path
import base64, json, math, sys
import numpy as np

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / 'game/data/moves.json'

# Bone of the game: the joint that turns like it, and the joints between which it lies. See BONES in rig.py.
JOINTS = {'Hips': ('Hips', None), 'Waist': ('LowerBack', None), 'Chest': ('Spine1', None), 'Neck': ('Neck1', None), 'Head': ('Head', None)}
for s, side in (('L', 'Left'), ('R', 'Right')):
    JOINTS.update({'Shoulder' + s: (side + 'Shoulder', None), 'UpperArm' + s: (side + 'Arm', (side + 'Arm', side + 'ForeArm')),
                   'LowerArm' + s: (side + 'ForeArm', (side + 'ForeArm', side + 'Hand')), 'Hand' + s: (side + 'Hand', (side + 'ForeArm', side + 'Hand')),
                   'Thigh' + s: (side + 'UpLeg', (side + 'UpLeg', side + 'Leg')), 'Shin' + s: (side + 'Leg', (side + 'Leg', side + 'Foot')), 'Foot' + s: (side + 'Foot', None)})


class Recording:
    """A .bvh file: where every joint is and how it is turned. The first picture is a T, arms to the sides."""

    def __init__(self, path, every=1):
        self.names, self.parent, self.offset, channels, stack = [], [], [], [], []
        lines = iter(open(path))
        for line in lines:
            w = line.split()
            if not w:
                continue
            if w[0] in ('ROOT', 'JOINT'):
                self.parent.append(stack[-1] if stack else -1)
                self.names.append(w[1])
                stack.append(len(self.names) - 1)
            elif w[0] == 'End':
                stack.append(-2)
            elif w[0] == 'OFFSET' and stack[-1] >= 0:
                self.offset.append([float(x) for x in w[1:]])
            elif w[0] == 'CHANNELS':
                channels += [(stack[-1], c) for c in w[2:]]
            elif w[0] == '}':
                stack.pop()
            elif w[0] == 'MOTION':
                break
        next(lines)
        self.rate = 1 / float(next(lines).split()[-1]) / every
        data = np.array([[float(x) for x in l.split()] for l in lines if l.strip()])
        data = np.concatenate([data[:1], data[1::every]])
        n = len(data)
        turn = np.tile(np.eye(3), (n, len(self.names), 1, 1))
        root = np.zeros((n, 3))
        for k, (j, c) in enumerate(channels):
            if c.endswith('position'):
                root[:, 'XYZ'.index(c[0])] = data[:, k]
                continue
            a = np.radians(data[:, k])
            i, u, v = {'X': (0, 1, 2), 'Y': (1, 2, 0), 'Z': (2, 0, 1)}[c[0]]
            R = np.zeros((n, 3, 3))
            R[:, i, i] = 1
            R[:, u, u] = R[:, v, v] = np.cos(a)
            R[:, u, v], R[:, v, u] = -np.sin(a), np.sin(a)
            turn[:, j] = turn[:, j] @ R
        self.turn, self.place = np.empty_like(turn), np.empty((n, len(self.names), 3))
        for j, p in enumerate(self.parent):
            if p < 0:
                self.turn[:, j], self.place[:, j] = turn[:, j], root
            else:
                self.turn[:, j] = self.turn[:, p] @ turn[:, j]
                self.place[:, j] = self.place[:, p] + self.turn[:, p] @ np.array(self.offset[j])

    def __getitem__(self, name):
        return self.names.index(name)

    def leg(self):
        """Hip to ankle, in the units of the file."""
        t = self.place[0]
        return np.linalg.norm(t[self['LeftUpLeg']] - t[self['LeftLeg']]) + np.linalg.norm(t[self['LeftLeg']] - t[self['LeftFoot']])


def smooth(x, r):
    """Mean over the pictures around each one."""
    return np.stack([x[max(0, i - r):i + r + 1].mean(0) for i in range(len(x))])


def sticks(path, out, columns=16, start=1, end=None):
    """What happens in a recording, as a row of little drawings."""
    from PIL import Image, ImageDraw
    r = Recording(path, 4)
    end = end or len(r.place)
    W = Image.new('RGB', (columns * 110, 200), 'white')
    d = ImageDraw.Draw(W)
    size = 85 / r.leg()
    for c, f in enumerate(np.linspace(start, end - 1, columns).astype(int)):
        q = r.place[f] - r.place[f][0] * (1, 0, 1)
        fwd = r.turn[f][0] @ r.turn[0][0].T @ (0, 0, 1)
        a = math.atan2(fwd[0], fwd[2]) - .5
        x = q[:, 0] * math.cos(a) - q[:, 2] * math.sin(a)
        for j, p in enumerate(r.parent):
            if p >= 0:
                col = 'red' if r.names[j].startswith('Right') else 'blue' if r.names[j].startswith('Left') else 'black'
                d.line([(c * 110 + 55 + x[p] * size, 190 - q[p, 1] * size), (c * 110 + 55 + x[j] * size, 190 - q[j, 1] * size)], fill=col, width=2)
        d.text((c * 110 + 4, 2), '%.1f' % ((f - 1) / r.rate), fill='gray')
    W.save(out)


def between(a, b):
    """The shortest turn that brings direction a to direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), a @ b
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)


def about_y(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def quaternions(R):
    """x, y, z, w of a row of turns, without jumps from one to the next."""
    n = len(R)
    K = np.empty((n, 4, 4))
    m = lambda i, j: R[:, i, j]
    K[:, 0] = np.stack([m(0, 0) - m(1, 1) - m(2, 2), m(1, 0) + m(0, 1), m(2, 0) + m(0, 2), m(2, 1) - m(1, 2)], 1)
    K[:, 1] = np.stack([m(1, 0) + m(0, 1), m(1, 1) - m(0, 0) - m(2, 2), m(2, 1) + m(1, 2), m(0, 2) - m(2, 0)], 1)
    K[:, 2] = np.stack([m(2, 0) + m(0, 2), m(2, 1) + m(1, 2), m(2, 2) - m(0, 0) - m(1, 1), m(1, 0) - m(0, 1)], 1)
    K[:, 3] = np.stack([m(2, 1) - m(1, 2), m(0, 2) - m(2, 0), m(1, 0) - m(0, 1), m(0, 0) + m(1, 1) + m(2, 2)], 1)
    q = np.linalg.eigh(K / 3)[1][:, :, -1]
    for i in range(1, n):
        if q[i] @ q[i - 1] < 0:
            q[i] = -q[i]
    return q


def limbs():
    """Which way the limbs of the MakeHuman body point at rest, arms half lowered."""
    import os
    folder = Path(os.environ['MACET_SOURCES']) / 'mh'
    v = np.array([[float(x) for x in l.split()[1:4]] for l in open(folder / 'base.obj') if l.startswith('v ')])
    sk = json.load(open(folder / 'default.mhskel'))
    head = lambda b: v[sk['joints'][sk['bones'][b]['head']]].mean(0)
    out = {}
    for s in 'LR':
        for bone, a, b in (('UpperArm', 'upperarm01', 'lowerarm01'), ('LowerArm', 'lowerarm01', 'wrist'), ('Hand', 'lowerarm01', 'wrist'), ('Thigh', 'upperleg01', 'lowerleg01'), ('Shin', 'lowerleg01', 'foot')):
            out[bone + s] = head(f'{b}.{s}') - head(f'{a}.{s}')
    return out


def fit(r, start, end, along=False):
    """The turns of our bones and the place between the hips, in lengths of a leg. start and end in seconds.
    along: who walks looks where they go, everybody else looks ahead on average."""
    rest = limbs()
    turn = r.turn @ np.swapaxes(r.turn[0], 1, 2)[None]
    feet = {}
    for side in ('Left', 'Right'):
        # What was glued on the shoes was never quite level. A foot that stands is.
        y = r.place[1:, r[side + 'Foot'], 1]
        speed = np.linalg.norm(np.gradient(r.place[1:, r[side + 'Foot']], axis=0), axis=1)
        stands = (y < np.percentile(y, 40)) & (speed <= np.percentile(speed, 40))
        ups = turn[1:, r[side + 'Foot'], :, 1][stands].mean(0)
        yaw = turn[1:, r[side + 'Foot']][stands].mean(0)
        a = math.atan2(yaw[0, 2], yaw[2, 2])
        feet[side] = about_y(a).T @ between(ups, np.array([0., 1, 0])) @ about_y(a)      # in the axes of the foot
    a, b = 1 + int(start * r.rate), 1 + int(end * r.rate)
    mid = (r.place[:, r['LeftUpLeg']] + r.place[:, r['RightUpLeg']])[a:b] / 2 / r.leg()
    if along:
        d = mid[-1] - mid[0]
    else:
        d = turn[a:b, 0, :, 2].mean(0)
    ahead = about_y(-math.atan2(d[0], d[2]))
    G = {}
    for bone, (joint, line) in JOINTS.items():
        A = np.eye(3)
        if line:
            A = between(rest[bone], r.place[0, r[line[1]]] - r.place[0, r[line[0]]])
        if bone.startswith('Foot'):
            A = feet['Left' if bone[-1] == 'L' else 'Right']
        G[bone] = ahead @ turn[a:b, r[joint]] @ A
    mid = mid @ ahead.T
    return G, mid - [mid[:, 0].mean(), 0, 0 if along else mid[:, 2].mean()]


def strides(r):
    """Every pair of steps in a recording: from when, how long, how far in lengths of a leg."""
    d = r.place[-1, 0] - r.place[1, 0]
    d[1] = 0
    d /= np.linalg.norm(d)
    ahead = smooth((r.place[1:, r['LeftFoot']] - r.place[1:, 0]) @ d, 2)
    top = [i for i in range(8, len(ahead) - 8) if ahead[i] == ahead[i - 8:i + 9].max() and ahead[i] > .5 * ahead.max()]
    return [(i / r.rate, (j - i) / r.rate, (r.place[1 + j, 0] - r.place[1 + i, 0]) @ d / r.leg()) for i, j in zip(top, top[1:])]


# What the game plays: which recording, from when to when, pictures per second, and how it begins again.
# 'steps' is one step with each foot, 'loop' melts the end into the beginning, 'once' stops at the end.
CLIPS = dict(
    Walk_A=('07_04', 1.87, 3.30, 20, 'steps'), Walk_B=('08_04', 1.60, 2.93, 20, 'steps'), Walk_C=('16_15', 2.27, 3.47, 20, 'steps'), Walk_D=('82_08', 11.5, 12.83, 20, 'steps'),
    Wait_A=('111_28', .7, 15.6, 10, 'loop'), Wait_B=('113_21', .7, 11.2, 10, 'loop'), Wait_C=('18_08', 1.5, 16.8, 10, 'loop'), Wait_D=('77_02', .7, 7.7, 10, 'loop'),
    Cheer=('79_69', 1.3, 5.7, 20, 'loop'), Clap=('80_43', 1.6, 6.9, 20, 'loop'), Laugh=('79_70', 1.4, 5.2, 20, 'loop'),
    Upset=('79_74', 1.4, 6.0, 15, 'once'), Stretch=('113_23', .3, 6.7, 15, 'once'))
MELT = .6
BONES = [b for b in JOINTS]
for s in 'LR':
    BONES.insert(BONES.index('Hand' + s), 'Twist' + s)


def multiply(a, b):
    ax, ay, az, aw = np.moveaxis(a, -1, 0)
    bx, by, bz, bw = np.moveaxis(b, -1, 0)
    return np.stack([aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz], -1)


def blend(a, b, t):
    """Between two rows of turns, the short way."""
    b = np.where((a * b).sum(-1, keepdims=True) < 0, -b, b)
    q = a + (b - a) * t
    return q / np.linalg.norm(q, axis=-1, keepdims=True)


def turns(G, n):
    """All bones as quaternions. The forearm shares the turn of the hand between its two halves."""
    q = {b: quaternions(m) for b, m in G.items()}
    for s in 'LR':
        arm, hand = q['LowerArm' + s], q['Hand' + s]
        axis = limbs()['LowerArm' + s]
        axis /= np.linalg.norm(axis)
        d = multiply(arm * (-1, -1, -1, 1), hand)
        d = np.where(d[:, 3:] < 0, -d, d)
        half = np.arctan2(d[:, :3] @ axis, d[:, 3]) * .6
        q['Twist' + s] = multiply(arm, np.concatenate([np.sin(half)[:, None] * axis, np.cos(half)[:, None]], 1))
    return np.stack([q[b] for b in BONES], 1)


def clip(folder, name):
    take, start, end, rate, kind = CLIPS[name]
    r = Recording(folder / f'{take}.bvh', 4)
    if kind == 'steps':
        start, length, _ = min(strides(r), key=lambda s: abs(s[0] - start))
        end = start + length
    lead = MELT if kind != 'once' else 0
    G, place = fit(r, start - lead, end + 2 / r.rate, kind == 'steps')
    q = turns(G, len(place))
    sm = lambda x: smooth(smooth(x, 1), 1 + (kind == 'steps'))
    q, place = sm(q), sm(place)
    n = round((end - start) * rate)
    at = (np.arange(n + (kind == 'once')) / rate + lead) * r.rate
    at = np.minimum(at, len(q) - 1.001)

    def look(t):
        i = t.astype(int)
        f = (t - i)
        return blend(q[i], q[i + 1], f[:, None, None]), place[i] * (1 - f)[:, None] + place[i + 1] * f[:, None]
    Q, P = look(at)
    far = 0.
    if kind == 'steps':
        # The ground goes away under them, so they walk on the spot.
        ends = look(np.array([lead, lead + end - start]) * r.rate)[1]
        far = float(ends[1, 2] - ends[0, 2])
        P[:, 2] -= np.arange(n) / n * far
        P[:, 2] -= P[:, 2].mean()
    if kind != 'once':
        m = round(MELT * rate)
        q0, p0 = look((np.arange(m) / rate) * r.rate)
        if far:
            p0[:, 2] -= (np.arange(m) / rate - lead) / (end - start) * far
            p0[:, 2] += P[0, 2] - look(np.array([lead * r.rate]))[1][0, 2]
        x = (np.arange(1, m + 1) / (m + 1))
        x = x * x * (3 - 2 * x)
        Q[-m:] = blend(Q[-m:], q0, x[:, None, None])
        P[-m:] = P[-m:] * (1 - x)[:, None] + p0 * x[:, None]
    Q /= np.linalg.norm(Q, axis=-1, keepdims=True)
    pack = lambda a: base64.b64encode(np.round(a).clip(-32767, 32767).astype('<i2').tobytes()).decode()
    print(name, take, len(Q), 'pictures, strays', np.round(np.ptp(P, axis=0), 2), 'step', round(far, 2), flush=True)
    return dict(source=take, rate=rate, repeats=kind != 'once', step=round(far, 4), turns=pack(Q * 32767), places=pack(P * 8192))


if __name__ == '__main__':
    folder = Path(sys.argv[1])
    OUT.write_text(json.dumps(dict(credit='Carnegie Mellon University Graphics Lab Motion Capture Database, mocap.cs.cmu.edu', bones=BONES, clips={n: clip(folder, n) for n in CLIPS}), indent=0) + '\n')
    print(OUT.stat().st_size // 1024, 'kB')
