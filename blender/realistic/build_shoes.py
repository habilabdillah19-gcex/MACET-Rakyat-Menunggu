"""Sandal, rubber boot, wooden clog, loafer and high heel: shape, and a painted surface with relief, wear and gloss.
Toe along -Y, centred like the sneaker, metres. usage: build_shoes.py [Shoe_Clog ...]"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from common import *
import numpy as np
import shoe_bake
from shoe_bake import noise, ramp, bake

DUST = np.array((.20, .155, .11))
# ---- shapes

# A left foot seen from above.
FOOT = ((.012, -.140), (.034, -.129), (.046, -.098), (.048, -.062), (.039, -.012), (.032, .038), (.033, .085), (.025, .123), (.000, .140),
        (-.025, .123), (-.034, .085), (-.037, .035), (-.043, -.015), (-.049, -.062), (-.044, -.103), (-.018, -.133))


def loop(pts, n):
    """A smooth closed line through the points, at equal steps."""
    P = np.array(pts, float)
    fine = []
    for i in range(len(P)):
        a, b, c, d = (P[(i + k) % len(P)] for k in (-1, 0, 1, 2))
        for t in np.arange(0, 1, .05):
            fine.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    fine = np.array(fine + fine[:1])
    s = np.append(0, np.cumsum(np.linalg.norm(np.diff(fine, axis=0), axis=1)))
    at = np.linspace(0, s[-1], n, endpoint=False)
    return np.stack([np.interp(at, s, fine[:, k]) for k in (0, 1)], 1)


def sole(n=72, wide=1., long=1., point=0.):
    """point: how far the toes narrow, 0 to 1."""
    o = loop(FOOT, n) * (wide, long)
    front = np.clip((-o[:, 1] - .035) / .105, 0, 1)
    o[:, 0] = o[:, 0] * (1 - point * front ** 1.3) - .004 * point * front
    return o


def outward(o):
    t = np.roll(o, -1, 0) - np.roll(o, 1, 0)
    n = np.stack([t[:, 1], -t[:, 0]], 1) / np.linalg.norm(t, axis=1, keepdims=True)
    return n if (n * (o - o.mean(0))).sum() > 0 else -n


def wall(m, o, levels, mat, height=lambda y: 0 * y, bottom=None, top=None):
    """A sole: levels are (how far out, z) from below to above. The lids are rings, so they can bend."""
    out = outward(o)
    n = len(o)
    ring = lambda d, z: np.column_stack([o + out * d, z + height(o[:, 1])])
    rows = [ring(d, z) for d, z in levels]
    q = lambda i, j: (j / n, i / (len(rows) - 1))
    m.grid(rows, mat, close=True, uv=q)

    def lid(row, name, flip):
        flat = row[:, :2]
        base = row[:, 2] - height(flat[:, 1])
        spine = np.column_stack([0 * flat[:, 0] + .002, np.clip(flat[:, 1], -.105, .108)])
        rings = []
        for k in (1, .93, .75, .5, .25, 0):
            f = spine + (flat - spine) * k
            rings.append(np.column_stack([f, base + height(f[:, 1])]))
        m.grid(rings, name, close=True, flip=flip)
    if bottom:
        lid(rows[0], bottom, True)
    if top:
        lid(rows[-1], top, False)


def skin(m, o, floor, mouth, mat, rise, lean, rows=22, puff=.004):
    """The upper of a closed shoe, from the edge of the sole to its opening, every strip along its own curve.
    mouth: points of the opening. rise: how steeply it leaves the sole at toe, side and heel. lean: how far the
    front of the opening pulls the leather forward and down."""
    n = len(o)
    mouth = np.array(mouth)
    out = outward(o)
    front = np.clip(-(o[:, 1]) / .14, 0, 1) ** 1.2
    back = np.clip(o[:, 1] / .14, 0, 1) ** 1.2
    up = rise[0] * front + rise[2] * back + rise[1] * (1 - front - back)
    a = np.column_stack([o, floor(o[:, 1])])
    b = a + np.column_stack([out * puff, up])
    c = mouth + np.column_stack([0 * front, -lean[0] * front ** 1.5, -lean[1] * front - lean[2] * (1 - front)])
    grid = []
    for i in range(rows):
        t = i / (rows - 1)
        grid.append(a * (1 - t) ** 3 + 3 * b * t * (1 - t) ** 2 + 3 * c * t * t * (1 - t) + mouth * t ** 3)
    m.grid(grid, mat, close=True, uv=lambda i, j: (j / n, i / (rows - 1)))
    return grid


def lining(m, grid, floor, mat, thick=.0025, deep=.08):
    """Over the edge of the opening, down inside, and the foot bed."""
    top = grid[-1]
    mid = np.array((top[:, 0].mean(), top[:, 1].mean()))
    n = len(top)
    way = top[:, :2] - mid
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    under = lambda d, k: np.column_stack([top[:, :2] - way * d, top[:, 2] * (1 - k) + (floor(top[:, 1]) + .002) * k])
    rows = [top, top + np.column_stack([-way * thick * .5, np.full(n, thick * .4)]), under(thick, 0), under(thick, .3), under(thick + .001, .7), under(thick + .002, 1)]
    m.grid(rows, mat, close=True, uv=lambda i, j: (j / n, i / (len(rows) - 1)))
    last = rows[-1]
    bed = []
    for k in (1, .8, .5, .2, 0):
        f = mid + (last[:, :2] - mid) * (k, k)
        bed.append(np.column_stack([f, floor(f[:, 1]) + .002]))
    m.grid(bed, mat + ' bed', close=True)


def oval(n, cy, rx, ry, z):
    """Starts at the toe like the outlines, and runs the same way."""
    a = 2 * np.pi * np.arange(n) / n
    return np.column_stack([rx * np.sin(a), cy - ry * np.cos(a), z(cy - ry * np.cos(a)) if callable(z) else np.full(n, z)])


def finish(m, name, painters, shift=0., size=1024):
    root = empty('Shoe_' + name)
    for part in painters:                     # stand-ins until the paint is on
        bpy.data.materials.new(part)['macet'] = True
    o = m.object(name + 'Mesh', root)
    fix_normals(o)
    if shift:
        o.data.transform(Matrix.Translation((0, 0, shift)))
    bake(o, name, painters, size)
    export('Shoe_' + name, [root], lambda o: False, ground=False)


# ---- paint

def col(s, *c):
    return np.tile(np.array(c, float), (len(s), 1))


def mix(a, b, k):
    return a + (b - a) * np.asarray(k)[:, None]


def bump(d, half):
    """A soft round ridge along the line where d is 0."""
    return np.exp(-(d / half) ** 2)


def scratches(p, seed, along, amount=.5, wide=.00045):
    """Fine lines, mostly along one direction."""
    out = np.zeros(len(p))
    for k in range(3):
        q = p @ np.array(Matrix.Rotation(k * .5 - .5, 3, 'Z') @ Matrix.Rotation(k * .8, 3, 'X'))
        size = np.full(3, wide)
        size[along] = .035
        n = noise(q, size * (1 + .5 * k), seed + k)
        out = np.maximum(out, ramp(n, .90, .97) * ramp(noise(q, .03, seed + 9 + k), 1 - amount, 1.1 - amount * .8))
    return out


def grain(p, seed, size=.0017):
    """Leather: small rounded cells with creases between them."""
    a = noise(p, size, seed) - .5
    b = noise(p + .013, size * 1.3, seed + 1) - .5
    return 1 - np.exp(-(np.minimum(abs(a), abs(b)) / .09) ** 2)


def stitches(along, across, pitch=.0032, half=.0004):
    """Thread and hole: how much thread, and the height of it. along and across in metres."""
    t = (along / pitch) % 1
    inside = np.clip(1 - (abs(t - .5) / .38) ** 6, 0, 1)
    return inside * np.exp(-(across / half) ** 2), np.exp(-((t - np.rint(t)) / .10) ** 2) * np.exp(-(across / (half * 1.3)) ** 2)


def dusty(s, color, rough, low, high, much, seed=40):
    """Street dust that settled near the sole and in the corners."""
    k = much * (1 - ramp(s.z, low, high)) * (.35 + .9 * noise(s.p, .016, seed, 3)) + much * .7 * (1 - ramp(s.open, .15, .55))
    k = np.clip(k * (.6 + .8 * noise(s.p, .003, seed + 5, 2)), 0, .85)
    return mix(color, DUST * (.8 + .4 * noise(s.p, .02, seed + 8)[:, None]), k), rough + (.92 - rough) * k


# ---- the shoes

def sandal():
    m = Mesh()
    o = sole()
    curl = lambda y: .009 * np.clip((-y - .05) / .09, 0, 1) ** 2 + .003 * np.clip((y - .03) / .11, 0, 1)
    wall(m, o, ((-.003, -.030), (-.0006, -.0288), (0, -.027), (0, -.0195), (-.0004, -.0188)), 'Under', curl, bottom='Tread')
    wall(m, o, ((-.0004, -.0188), (.0002, -.018), (.0002, -.0085), (-.0006, -.0065), (-.0028, -.0055)), 'Foam', curl, top='Bed')
    toe = Vector((.008, -.088, -.006))
    for s in (-1, 1):
        a, b, c, d = toe + Vector((0, 0, .010)), Vector((.006 + s * .006, -.066, .056)), Vector((s * .058, -.030, .046)), Vector((s * .0465, .026, -.013))
        rows = []
        for i in range(25):
            t = i / 24
            p = a * (1 - t) ** 3 + 3 * b * t * (1 - t) ** 2 + 3 * c * t * t * (1 - t) + d * t ** 3
            e = ((b - a) * (1 - t) ** 2 + 2 * (c - b) * t * (1 - t) + (d - c) * t * t).normalized()
            out = Vector((s * (.15 + 1.5 * t), -.10, 1.05 - .8 * t))
            out = (out - e * out.dot(e)).normalized()
            w = e.cross(out)
            half = .0048 + .0046 * math.sin(math.pi * min(1, t * 1.15)) ** .8 + .0015 * t
            rows.append([p + w * half * math.copysign(abs(math.cos(k)) ** .7, math.cos(k)) + out * .0021 * math.sin(k) * (1 + .25 * (math.sin(k) > 0) * abs(math.cos(k)) ** 4)
                         for k in (2 * math.pi * j / 16 for j in range(16))])
        m.grid(rows, 'Strap', close=True, uv=lambda i, j: (j / 16, i / 24))
        m.lathe((s * .0465, .027, -.0045 + .0002), (0, 0, 1), [(-.004, .0092), (.0010, .0088), (.0018, .0070), (.0018, 0)], 'Plug', 18)
    m.tube([toe + Vector((0, 0, -.004)), toe + Vector((0, -.0005, .008)), toe + Vector((0, .001, .0185))], [.0050, .0044, .0056], 'Strap', 14)
    for x, y in ((.008, -.088), (-.0400, .027), (.0310, .027)):
        m.lathe((x, y, -.0302 + float(curl(np.array(y)))), (0, 0, -1), [(-.001, .0085), (.0012, .0080), (.0014, 0)], 'Plug', 16)

    def foam(s):
        pores = noise(s.p, .0008, 3, 2)
        c = col(s, .70, .68, .62) * (.88 + .2 * pores[:, None])
        c = mix(c, np.array((.012, .10, .42)), bump(s.z - .0009 * np.sin(s.y * 90) + .0125 - .009 * np.clip((-s.y - .05) / .09, 0, 1) ** 2, .0011) > .5)
        c, r = dusty(s, c, .82 + .1 * pores, -.03, .004, .55)
        return c, r, .00012 * pores

    def under(s):
        c = col(s, .014, .11, .43) * (.8 + .4 * noise(s.p, .004, 5, 2))[:, None]
        rib = .5 + .5 * np.cos(2 * np.pi * s.u * 150)
        c, r = dusty(s, c, np.full(len(s), .62), -.032, -.008, .8)
        return c, r, .0005 * ramp(rib, .2, .8)

    def tread(s):
        rows = np.abs(((s.y + .0035 * np.abs(((s.x / .010) % 1) * 2 - 1) * 2) / .0056) % 1 - .5) * 2
        h = ramp(rows, .25, .5)
        worn = np.exp(-((s.x / .03) ** 2 + ((s.y + .06) / .035) ** 2)) + np.exp(-((s.x / .024) ** 2 + ((s.y - .10) / .03) ** 2))
        c = mix(col(s, .013, .10, .40), DUST * .8, np.clip(.30 + .5 * (1 - h) + .3 * noise(s.p, .012, 7, 3) - .2 * worn, 0, .9))
        return c, .8 - .2 * worn * h, .0011 * h * (1 - .75 * np.clip(worn, 0, 1))

    def bed(s):
        """Raised diamonds, pressed flat and darkened where the foot stands."""
        a, b = (s.x + s.y * .62) / .0046, (s.x - s.y * .62) / .0046
        cell = np.minimum(np.abs(a % 1 - .5), np.abs(b % 1 - .5))
        h = ramp(cell, .02, .22)
        blob = lambda x, y, w, l: np.exp(-(((s.x - x) / w) ** 2 + ((s.y - y) / l) ** 2) ** 1.5)
        foot = np.clip(blob(0, .098, .025, .032) + blob(-.012, .02, .013, .07) * .7 + blob(-.002, -.058, .037, .028)
                       + blob(.021, -.112, .011, .013) + sum(blob(x, y, .0065, .008) for x, y in ((.002, -.113), (-.012, -.107), (-.024, -.098), (-.034, -.087))), 0, 1)
        foot *= .75 + .4 * noise(s.p, .02, 11, 2)
        grime = noise(s.p, .007, 13, 3)
        c = mix(col(s, .70, .68, .61), np.array((.27, .215, .155)), np.clip(.80 * foot + .22 * (1 - h) + .28 * ramp(grime, .5, .8), 0, .9))
        c = mix(c, np.array((.16, .12, .085)), .5 * scratches(s.p, 15, 1, .35))
        return c, .86 - .26 * foot, .00055 * h * (1 - .8 * foot) + .00008 * noise(s.p, .0007, 17) - .0006 * foot

    def strap(s):
        side = np.abs(((s.u + .25) % .5) - .25) * 4            # 0 on the edges, 1 in the middle of the band
        groove = bump(side - .52, .07) + bump(side - .30, .05)
        speck = noise(s.p, .0009, 19)
        c = col(s, .013, .115, .47) * (.86 + .22 * noise(s.p, .015, 21, 2) - .25 * np.clip(groove, 0, 1))[:, None]
        c = mix(c, np.array((.10, .22, .50)), .5 * scratches(s.p, 23, 1, .45) + .10 * ramp(speck, .8, .95))
        c, r = dusty(s, c, .34 + .16 * noise(s.p, .006, 25, 2), -.03, .0, .5)
        return c, r, -.00045 * groove + .00005 * speck

    def plug(s):
        c, r = dusty(s, col(s, .012, .105, .43) * (.9 + .2 * noise(s.p, .005, 27, 2))[:, None], np.full(len(s), .42), -.034, -.004, .8)
        return c, r, .00006 * noise(s.p, .0009, 29)
    finish(m, 'Sandal', dict(Plug=plug, Under=under, Foam=foam, Tread=tread, Bed=bed, Strap=strap))


def boot():
    n = 72
    m = Mesh()
    o = sole(n, 1.06, 1.05)
    arch = lambda y: .007 * ramp(y, -.022, .000) * (1 - ramp(y, .040, .046)) - .004 * ramp(y, .040, .046) + .004 * np.clip((-y - .09) / .05, 0, 1) ** 2
    flat = lambda y: -.062 + .004 * np.clip((-y - .09) / .05, 0, 1) ** 2
    out = outward(o)
    lower = np.column_stack([o + out * -.0005, -.079 + arch(o[:, 1])])
    edge = [np.column_stack([o + out * d, flat(o[:, 1]) + z]) for d, z in ((.0028, -.009), (.0035, -.007), (.0035, -.001), (.0028, .0006), (.0005, .001))]
    m.grid([lower, *edge], 'Welt', close=True, uv=lambda i, j: (j / n, i / 5))
    spine = np.column_stack([0 * o[:, 0] + .002, np.clip(o[:, 1], -.105, .108)])
    rings = []
    for k in (1, .9, .7, .45, .2, 0):
        f = spine + (lower[:, :2] - spine) * k
        rings.append(np.column_stack([f, -.079 + arch(f[:, 1])]))
    m.grid(rings, 'Tread', close=True, flip=True)
    neck = oval(n, .066, .043, .058, lambda y: .052 + .20 * (y - .066) * -.12)
    foot = skin(m, o * .985, lambda y: flat(y) + .001, neck, 'Rubber', (.066, .052, .052), (.052, .018, .034), 22, .005)
    a = 2 * np.pi * np.arange(n) / n
    shaft = [neck]
    for z, rx, ry, cy in ((.066, .0425, .0545, .070), (.082, .0435, .0535, .073), (.100, .0455, .0550, .0745), (.125, .0480, .0575, .0750), (.150, .0502, .0595, .0750), (.172, .0520, .0612, .0745),
                          (.186, .0528, .0620, .0742), (.1872, .0552, .0644, .0742), (.190, .0560, .0652, .0742), (.201, .0563, .0655, .0742), (.2035, .0556, .0648, .0742), (.2045, .0540, .0632, .0742)):
        shaft.append(np.column_stack([rx * np.sin(a), cy - ry * np.cos(a), np.full(n, z)]))
    m.grid(shaft, 'Rubber', close=True, uv=lambda i, j: (j / n, 1 + i / 12))
    inside = [shaft[-1]] + [np.column_stack([rx * np.sin(a), cy - ry * np.cos(a), np.full(n, z)]) for z, rx, ry, cy in
                            ((.2035, .0522, .0614, .0742), (.17, .0495, .0587, .0745), (.10, .0425, .0515, .0755), (.066, .0390, .0480, .0730), (.045, .0380, .0490, .0680), (-.02, .0360, .0560, .060), (-.055, .0320, .0560, .060))]
    m.grid(inside, 'Cloth', close=True, uv=lambda i, j: (j / n, i / 6))
    m.face(inside[-1], 'Cloth')

    def rubber(s):
        wob = noise(s.p, .030, 3, 2) - .5
        c = col(s, .74, .455, .012) * (.94 + .16 * wob)[:, None]
        # creases where the ankle bends
        bend = np.clip(1 - np.abs(s.z + .03 - .064) / .030, 0, 1) * (.35 + .65 * np.abs(s.n[:, 1]))
        wave = np.sin((s.z + .010 * noise(s.p, .035, 5, 2) + .006 * np.cos(s.x * 60)) * 2 * np.pi / .0115)
        crease = bend * ramp(-wave, .35, 1)
        # the seam of the mould, front and back, and the raised toe cap and heel cap
        seam = bump(s.x - .004 * (s.y < -.02), .0009) * (np.abs(s.n[:, 1]) + np.abs(s.n[:, 2]) > .6)
        low = s.z + .030 + .062
        band = 1 - ramp(low, .0125, .0140)
        ribs = band * (.5 + .5 * np.cos(2 * np.pi * s.u * 210))
        cap = ramp(-(s.y + .088 + 9 * s.x ** 2), 0, .0014)
        heel = ramp(s.y - .118 + .30 * np.clip(low - .055, -.05, 1), 0, .0014) * (1 - ramp(low, .066, .0672))
        rim = ramp(s.z + .03, .1862, .1872)
        h = .0009 * band + .00045 * ribs + .0009 * np.maximum(cap, heel) * (1 - band) + .0005 * seam * (1 - rim) + .0011 * bend * wave * .9 - .0006 * crease
        h = h + .00005 * noise(s.p, .0011, 7, 2) + .00025 * wob
        h = h + rim * .0003 * (.5 + .5 * np.cos((s.z + .03) * 2 * np.pi / .0042))
        scuff = np.clip(scratches(s.p, 9, 1, .55) + scratches(s.p, 19, 2, .4) + .7 * ramp(noise(s.p, .006, 29, 3), .66, .80) * (1 - ramp(low, .02, .07)), 0, 1)
        c = mix(c, np.array((.86, .66, .20)), .45 * scuff)
        c = mix(c, np.array((.36, .19, .015)), .55 * crease + .20 * (1 - ramp(s.open, .2, .6)))
        rough = .30 + .16 * noise(s.p, .012, 31, 3) + .34 * scuff + .10 * crease
        # dried mud: a tide line with drips and splashes above it
        tide = .021 + .020 * noise(s.p * (1, 1, .3), .016, 33, 3) + .007 * noise(s.p, .004, 35)
        mud = 1 - ramp(low, tide * .72, tide * 1.05)
        spots = ramp(noise(s.p, .0050, 37, 3), .70, .74) * (1 - ramp(low, .05, .15)) + ramp(noise(s.p, .011, 39, 3), .71, .74) * (1 - ramp(low, .04, .10))
        crust = np.clip(mud * (.55 + .7 * noise(s.p, .005, 41, 3)) + spots, 0, 1)
        crack = noise(s.p, .0016, 43, 2)
        c = mix(c, np.array((.215, .150, .088)) * (.75 + .5 * crack)[:, None], crust * .93)
        return c, rough + (.95 - rough) * crust, h + .0005 * crust * (.6 + .6 * crack)

    def welt(s):
        c = col(s, .030, .028, .026)
        rib = .5 + .5 * np.cos(2 * np.pi * s.u * 130)
        c, r = dusty(s, c, np.full(len(s), .72), -.115, -.080, 1.1)
        return mix(c, np.array((.215, .150, .088)), .55 * ramp(noise(s.p, .01, 45, 3), .45, .7)), r, .0010 * ramp(rib, .25, .75) + .0003 * noise(s.p, .002, 47)

    def tread(s):
        bar = np.abs(((s.y + 1.4 * np.abs(s.x)) / .0125) % 1 - .5) * 2
        middle = ramp(np.abs(s.x), .0022, .0032)
        lug = ramp(bar, .30, .46) * middle
        c = mix(col(s, .035, .033, .031), np.array((.20, .140, .085)), np.clip(.95 - .75 * lug + .5 * (noise(s.p, .009, 49, 3) - .5), 0, .95))
        return c, .9 - .15 * lug, .0030 * lug + .0006 * (1 - lug) * noise(s.p, .003, 51, 2)

    def cloth(s):
        weave = np.sin(s.u * 2 * np.pi * 170) * np.sin(s.z * 2 * np.pi / .0022)
        lip = ramp(s.z + .03, .198, .2005)
        c = mix(col(s, .115, .108, .098) * (.8 + .25 * weave + .3 * noise(s.p, .01, 53, 2))[:, None], np.array((.70, .43, .012)), lip)
        return c, .95 - .55 * lip, .00025 * weave * (1 - lip)
    # balance point in the middle, as for the other shoes
    finish(m, 'Boot', dict(Rubber=rubber, Welt=welt, Tread=tread, Cloth=cloth), -.03)


def clog():
    """Bakiak: a carved wooden block with one strap cut from an old tyre."""
    m = Mesh()
    o = sole(72, 1.04, 1.0)
    curl = lambda y: .004 * np.clip((-y - .05) / .09, 0, 1) ** 2 - .0025 * np.exp(-((y - .095) / .035) ** 2)
    wall(m, o, ((-.0035, -.0125), (-.0010, -.0112), (0, -.0085), (0, .0070), (-.0008, .0095), (-.0030, .0114), (-.0065, .0122)), 'Wood', curl, bottom='Wood', top='Bed')
    for y0, y1 in ((-.095, -.045), (.045, .105)):       # the two blocks that make it clatter
        rows = []
        for z, w, d in ((-.0070, .0360, 0), (-.0130, .0425, 0), (-.030, .0412, .0010), (-.0465, .0398, .0022), (-.0500, .0386, .0036), (-.0515, .0365, .0058)):
            ring = []
            for cx, cy, a0 in ((1, 1, 0), (-1, 1, 1), (-1, -1, 2), (1, -1, 3)):
                for k in range(5):
                    a = (a0 + k / 4) * math.pi / 2
                    r = .005
                    ring.append((cx * (w - r) + r * math.cos(a), (y0 + y1) / 2 + cy * ((y1 - y0) / 2 - d - r) + r * math.sin(a), z))
            rows.append(ring)
        m.grid(rows, 'Wood', close=True)
        m.face(rows[-1], 'Worn')
    rows, steps = [], 32
    for i in range(steps + 1):
        a = math.pi * i / steps
        x, z = -.0560 * math.cos(a), -.004 + .056 * math.sin(a) ** .72
        out = Vector((-math.cos(a), -.10 * math.sin(a), math.sin(a) ** .8)).normalized()
        c = Vector((x, -.046 - .010 * math.sin(a), z))
        wide = .029 + .004 * math.sin(a) ** 2
        tilt = Vector((0, 1, .10 * math.sin(a)))
        rows.append([c + tilt * w * wide + out * h for w, h in ((-1, 0), (-1, .0030), (-.97, .0036), (-.5, .0038), (0, .0039), (.5, .0038), (.97, .0036), (1, .0030), (1, 0), (.5, 0), (0, 0), (-.5, 0))])
    m.grid(rows, 'Strap', close=True, uv=lambda i, j: (j / 12, i / steps))
    for s in (-1, 1):
        for y in (-.066, -.046, -.026):
            m.lathe((s * .0596, y, .0005), (s, 0, .06), [(-.002, .0045), (.0004, .0043), (.0014, .0032), (.0019, .0014), (.0020, 0)], 'Nail', 14)

    def timber(s, worn=0.):
        """Rings of a tree whose heart lies beside the block, cut along the grain."""
        wob = s.p + .0035 * np.stack([noise(s.p * (1, .12, 1), .012, k, 2) - .5 for k in (3, 5, 7)], 1) * 2
        r = np.hypot(wob[:, 0] - .060, wob[:, 2] + .085) + .010 * noise(s.p * (.6, .08, .6), .02, 9)
        ring = (r / .0034) % 1
        late = ramp(ring, .45, .93) * (1 - ramp(ring, .93, 1))
        fibre = noise(s.p * (1, .035, 1), .00075, 11, 2)
        pore = ramp(noise(s.p * (1, .06, 1), .0011, 13), .80, .90)
        ends = ramp(np.abs(s.n[:, 1]), .6, .9)
        c = mix(col(s, .46, .245, .095), np.array((.205, .085, .027)), .58 * late)
        c = c * (.80 + .30 * fibre + .22 * (noise(s.p, .035, 15, 2) - .5))[:, None]
        c = mix(c, np.array((.075, .032, .013)), .55 * pore * (1 - ends))
        c = mix(c, c * .62, ends)
        knot = np.hypot((s.x + .012) / 1.0, (s.y - .048) / 1.9)
        k = np.exp(-(knot / .0065) ** 2)
        c = mix(c, np.array((.085, .034, .014)) * (1 + .6 * np.sin(knot * 4200))[:, None], .9 * k)
        h = -.00022 * pore + .00016 * late * (1 - worn) + .00009 * fibre - .0002 * k
        return c, h, late

    def wood(s):
        c, h, late = timber(s)
        gouge = noise(s.p * (.25, 1, 1), .006, 17, 2)       # the marks of the knife
        edge = 1 - ramp(np.abs(s.n).max(1), .80, .96)
        c = mix(c, np.array((.56, .36, .18)), .55 * edge * noise(s.p, .008, 19, 2))
        c = mix(c, np.array((.10, .05, .025)), .6 * scratches(s.p, 21, 1, .5))
        c, r = dusty(s, c, .58 + .16 * noise(s.p, .008, 23, 2) - .1 * late, -.055, -.018, .75)
        for y in (-.066, -.046, -.026):                     # rust that ran out of the nail holes
            d = np.hypot(s.y - y, np.where(s.z < 0, s.z * .35, s.z))
            c = mix(c, np.array((.10, .030, .010)), .7 * np.exp(-(d / .006) ** 2) * (np.abs(s.x) > .035))
        return c, r, h + .00045 * gouge

    def bed(s):
        c, h, late = timber(s, .7)
        blob = lambda x, y, w, l: np.exp(-(((s.x - x) / w) ** 2 + ((s.y - y) / l) ** 2) ** 1.5)
        foot = np.clip(blob(0, .098, .026, .034) + blob(-.002, -.060, .038, .030) + blob(-.012, .02, .013, .06) * .6 + blob(.019, -.114, .012, .013), 0, 1)
        c = mix(c, c * np.array((.40, .36, .34)) + .012, .85 * foot * (.7 + .5 * noise(s.p, .015, 25, 2)))
        c = mix(c, np.array((.10, .05, .025)), .5 * scratches(s.p, 27, 0, .45))
        return c, .56 - .26 * foot + .1 * noise(s.p, .006, 29, 2), h * (1 - .5 * foot) - .0004 * foot

    def worn(s):
        c, h, late = timber(s, .3)
        c = mix(c, np.array((.12, .095, .075)), .70 + .25 * (noise(s.p, .006, 31, 3) - .5))
        return c, np.full(len(s), .9), h + .0007 * noise(s.p, .0025, 33, 3)

    def strap(s):
        """Old tread: blocks with cuts between them, fray at the edges where the knife went."""
        a = np.arctan2(s.z + .004, -s.x) * .056
        across = s.y + .046 + .010 * np.clip(s.z / .05, 0, 1)
        top = ramp((s.n * np.stack([s.x / .056, 0 * s.x, (s.z + .004) / .052], 1)).sum(1), .2, .6)
        zig = across + .0022 * (np.abs((a / .012) % 1 - .5) * 4 - 1)
        groove = np.maximum.reduce([bump(np.abs(zig) - .0095, .0011), bump(np.abs(zig) - .0215, .0010), bump(zig, .0010)])
        cut = bump(((a + .5 * zig) / .0085) % 1 - .5, .055) * (np.abs(zig) > .0105) * (np.abs(zig) < .0205)
        deep = np.clip(groove + cut, 0, 1) * top
        c = col(s, .028, .027, .027) * (.75 + .5 * noise(s.p, .003, 35, 3))[:, None]
        c = mix(c, np.array((.115, .108, .10)), (1 - deep) * top * (.35 * ramp(noise(s.p, .010, 37, 3), .4, .75) + .5 * scratches(s.p, 39, 1, .5)))
        c = mix(c, DUST * .75, deep * .45)
        threads = (1 - top) * ramp(np.sin(across * 2 * np.pi / .0016), .3, .9)
        c = mix(c, np.array((.20, .17, .13)), .35 * threads)
        return c, .74 + .15 * deep - .12 * (1 - deep) * top, -.0011 * deep + .00012 * noise(s.p, .0012, 41, 2)

    def nail(s):
        rust = ramp(noise(s.p, .0016, 43, 3), .42, .62)
        c = mix(col(s, .34, .33, .31), np.array((.15, .045, .014)), rust)
        return c, .34 + .5 * rust, .0002 * rust * noise(s.p, .0006, 45)
    finish(m, 'Clog', dict(Wood=wood, Bed=bed, Worn=worn, Strap=strap, Nail=nail))


def bed_paint(tone):
    """Leather insole with a stitched edge, dark where heel and ball of the foot rest."""
    def paint(s):
        blob = lambda x, y, w, l: np.exp(-(((s.x - x) / w) ** 2 + ((s.y - y) / l) ** 2) ** 1.5)
        foot = np.clip(blob(0, .095, .022, .030) + blob(0, -.055, .034, .035), 0, 1)
        c = col(s, *tone) * (.86 + .2 * noise(s.p, .02, 61, 3) + .08 * grain(s.p, 63, .0012))[:, None]
        c = mix(c, np.array(tone) * .42, .6 * foot)
        return c, .55 - .15 * foot, .00008 * grain(s.p, 63, .0012) - .0004 * foot
    return paint


def lining_paint(tone, binding, turn, gloss):
    """v runs from the edge of the opening down into the shoe."""
    def paint(s):
        edge = 1 - ramp(s.v, .36, .40)
        fine = grain(s.p, 65, .0011)
        thread, hole = stitches(s.u * turn, (s.v - .46) * .06)
        c = mix(col(s, *tone) * (.88 + .18 * noise(s.p, .012, 67, 2))[:, None], np.array(binding), edge)
        c = mix(c, np.array(tone) * 1.2, .7 * thread)
        return c, .60 + (gloss - .60) * edge, .00006 * fine + .0002 * thread - .0002 * hole
    return paint


def loafer():
    n = 96
    m = Mesh()
    o = sole(n, 1.02, 1.03, .16)
    floor = lambda y: -.034 + .006 * np.clip((-y - .06) / .08, 0, 1) ** 2
    out = outward(o)
    ring = lambda d, z: np.column_stack([o + out * d, floor(o[:, 1]) + z])
    m.grid([ring(.0022, -.0065), ring(.0034, -.0055), ring(.0036, -.0015), ring(.0026, 0), ring(-.0020, .0004)], 'Welt', close=True, uv=lambda i, j: (j / n, i / 4))
    spine = np.column_stack([0 * o[:, 0] + .002, np.clip(o[:, 1], -.10, .108)])
    m.grid([np.column_stack([spine + (ring(.0022, 0)[:, :2] - spine) * k, floor((spine + (o - spine) * k)[:, 1]) - .0065]) for k in (1, .8, .5, .2, 0)], 'Sole', close=True, flip=True)
    # heel of stacked leather with a rubber end
    back = o + out * .0018
    back = back[np.argsort(np.arctan2(back[:, 0], back[:, 1] - .05))]
    back = back[back[:, 1] > .050]
    left, right = back[0], back[-1]
    front = [right + (left - right) * t + np.array((0, -.004 * math.sin(math.pi * t))) for t in np.linspace(0, 1, 9)[1:-1]]
    heel = np.array([*back, *front])
    mid = heel.mean(0)
    rows = [np.column_stack([mid + (heel - mid) * k, np.full(len(heel), z)]) for z, k in ((-.0395, 1), (-.052, .985), (-.0575, .980), (-.0580, .980), (-.0630, .978), (-.0638, .965))]
    m.grid(rows, 'Heel', close=True, uv=lambda i, j: (j / len(heel), i / 5))
    m.face(rows[-1], 'Tip')
    mouth = oval(n, .041, .0300, .0720, lambda y: .008 + .030 * ramp(y, .02, .125) + .010 * ramp(-y, -.01, .035))
    body = skin(m, o * .985, floor, mouth, 'Leather', (.046, .046, .040), (.046, .004, .014), 26, .004)
    # the saddle strap lies on the leather: its place on the shoe is raised
    lining(m, body, floor, 'Lining')

    def apron(s):
        """Signed distance to the raised seam around the toes, metres."""
        k = np.hypot(s.x / .0290, (s.y + .046) / .0660)
        return (k - 1) * .034

    def leather(s):
        toe = np.clip((-s.y - .02) / .12, 0, 1)
        fine = grain(s.p, 3, .0015)
        cloud = noise(s.p, .025, 5, 3)
        c = mix(col(s, .098, .034, .014), np.array((.026, .008, .004)), np.clip(.75 * ramp(toe, .62, 1) + .55 * (1 - ramp(s.z, -.034, -.012)) + .5 * (cloud - .5), 0, 1))
        c = c * (.86 + .16 * fine)[:, None]
        h = .00007 * fine
        band = ramp(-np.abs(s.y + .053) + .0135, 0, .0010)
        d = apron(s)
        front = ramp(-s.y - .064, 0, .002)
        ridge = bump(d, .0014) * front * (1 - band)
        along = np.arctan2(s.x / .0290, -(s.y + .046) / .0660) * .042
        thread, hole = stitches(along, d - .0001, .0042, .0010)
        pucker = np.cos(along * 2 * np.pi / .0042) * np.exp(-(np.abs(d - .0025) / .0022) ** 2) * front * (1 - band)
        h = h + .0014 * ridge + .00030 * pucker - .0004 * hole * front * (1 - band)
        c = mix(c, np.array((.030, .010, .005)), .5 * bump(np.abs(d) - .0022, .0009) * front * (1 - band))
        c = mix(c, np.array((.21, .085, .035)), .5 * thread * front * (1 - band))
        # creases where the toes bend, across the vamp
        zone = np.exp(-((s.y + .080) / .010) ** 2) * ramp(s.z, -.020, -.004)
        wave = np.sin((s.y + .004 * noise(s.p, .014, 7, 2) + 1.2 * s.x ** 2) * 2 * np.pi / .0056)
        h = h + .00035 * zone * wave
        c = mix(c, np.array((.24, .115, .055)), .34 * zone * ramp(wave, .4, 1) + .4 * scratches(s.p, 9, 0, .42))
        # strap with its seams, and the slot
        h = h + .0016 * band
        t1, h1 = stitches(s.x, np.abs(s.y + .053) - .0112, .0030, .00045)
        c = mix(c, np.array((.26, .125, .055)), .8 * t1 * band)
        h = h + (.00022 * t1 - .00025 * h1) * band
        slot = np.maximum(np.abs(s.x) / .0135, np.abs(s.y + .053) / (.0032 + .0026 * np.clip(1 - np.abs(s.x) / .009, 0, 1)))
        gone = (1 - ramp(slot, .94, 1.06)) * (s.z > 0)
        c = mix(c, np.array((.006, .004, .003)), .96 * gone)
        h = h - .0016 * gone
        # seam at the back
        seam = (s.y > .11) * bump(np.abs(s.x) - .0045, .0006)
        t2, _ = stitches(s.z, np.abs(s.x) - .0062, .0030, .00045)
        c = mix(c, np.array((.22, .10, .045)), .8 * t2 * (s.y > .11))
        h = h - .0004 * seam
        top = ramp(s.v, .955, .97)
        t3, _ = stitches(s.u * .26, (s.v - .935) * .11, .0030, .00045)
        c = mix(c, np.array((.24, .11, .05)), .75 * t3)
        h = h + .0005 * top + .0002 * t3
        r = .25 + .12 * (1 - fine) + .16 * cloud + .22 * zone * ramp(wave, 0, 1) + .45 * gone - .05 * ramp(toe, .7, 1)
        c, r = dusty(s, c, r, -.036, -.018, .55)
        return c, r, h

    def welt(s):
        t, hole = stitches(s.u * .74, (s.v - .80) * .012, .0036, .0007)
        c = mix(col(s, .034, .018, .011) * (.8 + .4 * noise(s.p, .006, 11, 2))[:, None], np.array((.42, .30, .17)), .85 * t)
        c, r = dusty(s, c, np.full(len(s), .50), -.045, -.030, .5)
        return c, r, .0004 * t - .0004 * hole

    def under(s):
        d = noise(s.p * (1, .3, 1), .004, 13, 3)
        worn = np.exp(-((s.x / .032) ** 2 + ((s.y + .062) / .036) ** 2))
        c = mix(col(s, .33, .185, .085), np.array((.105, .085, .068)), np.clip(.25 + .75 * worn + .7 * (d - .5), 0, .95))
        c = mix(c, np.array((.05, .035, .025)), .6 * scratches(s.p, 15, 1, .8))
        return c, .55 + .35 * worn, .0004 * d * worn - .0003 * scratches(s.p, 15, 1, .8)

    def heel_side(s):
        layer = ((s.z + .0395) / .0046) % 1
        end = 1 - ramp(s.z, -.0582, -.0578)
        c = mix(col(s, .115, .050, .022) * (.75 + .5 * noise(s.p * (1, 1, 8), .006, 17, 2))[:, None], np.array((.022, .021, .020)), end)
        c = mix(c, np.array((.018, .008, .004)), .8 * bump(np.minimum(layer, 1 - layer), .07) * (1 - end))
        c, r = dusty(s, c, .38 + .3 * end, -.066, -.050, .6)
        return c, r, -.0003 * bump(np.minimum(layer, 1 - layer), .07) * (1 - end)

    def tip(s):
        h = ramp(np.abs((s.x + s.y) / .004 % 1 - .5), .10, .2) * ramp(np.abs((s.x - s.y) / .004 % 1 - .5), .10, .2)
        return mix(col(s, .030, .029, .028), DUST * .6, .4 + .4 * (1 - h) * noise(s.p, .01, 19, 2)), np.full(len(s), .85), .0005 * h
    finish(m, 'Loafer', {'Leather': leather, 'Welt': welt, 'Sole': under, 'Heel': heel_side, 'Tip': tip,
                         'Lining': lining_paint((.46, .30, .17), (.055, .018, .008), .26, .32), 'Lining bed': bed_paint((.42, .27, .15))})


def heel():
    n = 96
    m = Mesh()
    o = sole(n, .84, .985, .62)

    def floor(y):
        """Flat under the toes, then up to the heel."""
        t = np.clip((y + .052) / .150, 0, 1)
        return -.047 + .070 * t * t * (3 - 2 * t) + .003 * np.clip((-y - .10) / .04, 0, 1) ** 2
    out = outward(o)
    ring = lambda d, z: np.column_stack([o + out * d, floor(o[:, 1]) + z])
    m.grid([ring(-.0030, -.0036), ring(-.0012, -.0032), ring(-.0008, -.0012), ring(-.0015, .0004)], 'Edge', close=True, uv=lambda i, j: (j / n, i / 3))
    spine = np.column_stack([0 * o[:, 0], np.clip(o[:, 1], -.09, .108)])
    rows = []
    for k in (1, .8, .55, .3, .1, 0):
        f = spine + (ring(-.0030, 0)[:, :2] - spine) * k
        rows.append(np.column_stack([f, floor(f[:, 1]) - .0036 + .003 * (1 - k * k) * ramp(f[:, 1], -.04, .02) * (1 - ramp(f[:, 1], .07, .10))]))
    m.grid(rows, 'Sole', close=True, flip=True)
    # the heel: wide where it carries the seat, then slender, leaning back a little
    rows, k = [], 28
    for z, w, l0, l1 in ((.020, .0245, .080, .1335), (.012, .0232, .084, .1330), (.004, .0190, .0925, .1322), (-.006, .0138, .1015, .1312), (-.018, .0098, .1085, .1300), (-.032, .0074, .1130, .1288), (-.046, .0063, .1148, .1278), (-.0530, .0060, .1150, .1272)):
        ring_ = []
        for i in range(k):
            a = 2 * math.pi * i / k
            c, s = math.cos(a), math.sin(a)
            y = (l0 + l1) / 2 + (l1 - l0) / 2 * c
            flat = 1 if c > 0 else 1 - .25 * abs(c)
            ring_.append((w * math.copysign(abs(s) ** (.85 if c > 0 else .6), s) * flat, y, min(z, float(floor(np.array(y))) - .001) if z > .01 else z))
        rows.append(ring_)
    m.grid(rows, 'Shaft', close=True, uv=lambda i, j: (j / k, i / 7))
    cap = [[(x * s, .1211 + (y - .1211) * s, z) for x, y, _ in rows[-1]] for z, s in ((-.0530, 1.03), (-.0572, 1.03), (-.0580, .93))]
    m.grid(cap, 'Tip', close=True)
    m.face(cap[-1], 'Tip')
    mouth = oval(n, .031, .0232, .0920, lambda y: floor(y) + .0225 + .021 * ramp(y, .03, .125) + .003 * ramp(-y, -.01, .05))
    body = skin(m, o * .985, floor, mouth, 'Patent', (.026, .034, .036), (.030, -.004, .010), 26, .0035)
    lining(m, body, floor, 'Lining', .0016)

    def patent(s):
        """Lacquered leather: a hard mirror with faint waves, fine cracks where the toes bend, scuffs at the tip."""
        wave = noise(s.p, .011, 3, 2) - .5
        zone = np.exp(-((s.y + .072) / .011) ** 2) * np.clip(s.n[:, 2] + .3, 0, 1)
        fold = np.sin((s.y + .003 * noise(s.p, .012, 5, 2) + 2.2 * s.x ** 2) * 2 * np.pi / .0050)
        crack = zone * ramp(-fold, .72, 1)
        c = col(s, .56, .010, .020) * (.92 + .20 * wave)[:, None]
        c = mix(c, np.array((.20, .002, .006)), np.clip(.45 * crack + .5 * (1 - ramp(s.open, .2, .6)), 0, 1))
        tip = ramp(-s.y, .118, .134) * ramp(noise(s.p, .004, 7, 3), .44, .62)
        scuff = np.clip(scratches(s.p, 9, 1, .5) + .8 * tip, 0, 1)
        c = mix(c, np.array((.62, .16, .14)), .5 * scuff)
        seam = (s.y > .10) * bump(s.x, .0006)
        t0, _ = stitches(s.z, np.abs(s.x) - .0022, .0024, .00035)
        t1, _ = stitches(s.u * .28, (s.v - .925) * .075, .0024, .00035)
        thread = np.clip(t0 * (s.y > .10) + t1, 0, 1)
        c = mix(c, np.array((.36, .006, .014)), .8 * thread)
        top = ramp(s.v, .955, .97)
        h = .00030 * wave + .00016 * zone * fold - .0004 * seam + .00016 * thread + .0005 * top
        r = .085 + .05 * noise(s.p, .008, 11, 2) + .40 * scuff + .20 * crack
        c, r = dusty(s, c, r, -.052, -.038, .40)
        return c, r, h

    def shaft(s):
        c, r, _ = patent(Spot_like(s))
        nick = ramp(noise(s.p * (1, 1, .5), .005, 13, 3), .64, .74) * (1 - ramp(s.z, -.04, -.01))
        return mix(c, np.array((.50, .38, .27)), .8 * nick), r + .5 * nick, .0002 * (noise(s.p, .011, 3, 2) - .5) - .0002 * nick

    def edge(s):
        c, r = dusty(s, col(s, .022, .014, .012), np.full(len(s), .42), -.055, -.040, .5)
        return c, r, .00005 * noise(s.p, .001, 15)

    def under(s):
        worn = np.exp(-((s.x / .026) ** 2 + ((s.y + .072) / .034) ** 2))
        d = noise(s.p * (1, .35, 1), .0035, 17, 3)
        line = scratches(s.p, 19, 1, .8)
        c = mix(col(s, .52, .34, .19), np.array((.15, .12, .095)), np.clip(.10 + .85 * worn + .6 * (d - .5), 0, .95))
        c = mix(c, np.array((.07, .05, .035)), .6 * line * ramp(-s.y, 0, .03))
        return c, .34 + .5 * worn, .0004 * d * worn - .0002 * line

    def tip(s):
        c, r = dusty(s, col(s, .020, .019, .019), np.full(len(s), .6), -.062, -.045, .7)
        return c, r, .0002 * noise(s.p, .0012, 21)
    finish(m, 'Heel', {'Patent': patent, 'Shaft': shaft, 'Edge': edge, 'Sole': under, 'Tip': tip,
                       'Lining': lining_paint((.66, .50, .36), (.33, .006, .012), .28, .14), 'Lining bed': bed_paint((.62, .46, .32))})


def Spot_like(s):
    """The covering of the heel has no toe and no opening."""
    return shoe_bake.Spot(np.column_stack([s.p[:, 0] + .1, s.p[:, 1] * .2, s.p[:, 2]]), s.q * 0, s.n, s.open)


which = sys.argv[1:] and [f for f in (sandal, boot, clog, loafer, heel) if 'Shoe_' + f.__name__.title() in sys.argv]
for make in which or (sandal, boot, clog, loafer, heel):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make()
