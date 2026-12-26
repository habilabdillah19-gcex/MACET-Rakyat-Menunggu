"""Scooters with riders, pedestrians, the passenger, and the first-person cockpit."""
import random, sys, os
sys.path.insert(0, os.path.dirname(__file__))
from common import *
from human import dress, helmet, pose
import numpy as np
from scooters import between, scooter, tourer, KINDS


def superloft(m, st, mat, n=20, flip=False, e=2.6, caps=True):
    """st: (y, centre z, half width, half height above, half height below)."""
    rows = []
    for y, z, w, a, b in st:
        r = []
        for k in range(n):
            t = 2 * math.pi * k / n
            c, s = math.cos(t), math.sin(t)
            r.append(Vector((w * math.copysign(abs(c) ** (2 / e), c), y, z + (a if s > 0 else b) * math.copysign(abs(s) ** (2 / e), s))))
        rows.append(r)
    m.grid(rows, mat, close=True, flip=True)
    if caps:
        m.face(rows[0], mat if not callable(mat) else 'Black plastic', smooth=False)
        m.face(rows[-1][::-1], mat if not callable(mat) else 'Black plastic', smooth=False)


RIDERS = dict(
    Rider_A=dict(bike='vario', paint='Paint Red', wear=dict(top='Cloth Green', bottom='Cloth Denim', shoes='Cloth Black', skin='Skin 0', gloves='Cloth Black'), helm='Helmet Green', hands=('grip', 'grip'), yaw=0, lean=6, sex='male'),
    Rider_B=dict(bike='scoopy', paint='Paint Beige', wear=dict(top='Cloth Maroon', bottom='Cloth Khaki', shoes='Cloth Black', skin='Skin 1', gloves=None), helm='Helmet White', hands=('grip', 'grip'), yaw=-22, lean=2, sex='female'),
    Escort=dict(bike='tourer', paint='Paint Escort', wear=dict(top='Cloth Black', bottom='Cloth Black', shoes='Cloth Black', skin='Skin 1', gloves='Cloth Black'), helm='Helmet White', hands=('grip', 'grip'), yaw=0, lean=4, sex='male', ride=True),
    Rider_C=dict(bike='nmax', paint='Paint Grey', wear=dict(top='Cloth Blue', bottom='Cloth Grey', shoes='Cloth White', skin='Skin 2', gloves=None, sleeve='short'), helm='Helmet Black', hands=('grip', 'thigh'), yaw=14, lean=3, sex='male'),
)


def rider(name):
    c = RIDERS[name]
    root = empty(name)
    m = Mesh()
    if name == 'Escort':
        tourer(root)
    else:
        scooter(root, c['bike'], c['paint'])
    grip = lambda s: ((s * .285, -.375, 1.045), (s * .8, .5, -.6), (s * .05, -1, -.10), (0, .1, -1))
    thigh = lambda s: ((s * .20, -.06, .86), (s * 1, .5, 0), (-s * .25, -1, -.25), (0, 0, -1))
    hands = {'L': grip(1) if c['hands'][0] == 'grip' else thigh(1), 'R': grip(-1) if c['hands'][1] == 'grip' else thigh(-1)}
    hipz = .84 if c['sex'] == 'male' else .83
    from human import base
    root_h = base(c['sex'])[2]['upperleg01.L'][1]
    spec = dict(root=(0, .20 - root_h[1], hipz - root_h[2]), hip=-12 + 12, lean=c['lean'], yaw=c['yaw'], nod=4, hands=hands, curl={'L': 48, 'R': 48 if c['hands'][1] == 'grip' else 14},
                feet={'L': ((.30, -.10, .085), (.5, -1, .4), (.25, -1, 0)), 'R': ((-.14, -.30, .435), (-.5, -1, .6), (-.1, -1, 0))})
    wide = .32 if name == 'Escort' else .185 if KINDS[c['bike']]['maxi'] else .14        # a tunnel between the feet, or a flat floor
    spec['feet']['R'] = ((-wide, -.30, .435), (-.5, -1, .6), (-.1, -1, 0))
    if c.get('ride'):       # moving, so both feet are on the footboard
        spec['feet'] = {k: ((s * wide, -.22, .405), (s * .5, -1, .6), (s * .1, -1, 0)) for k, s in (('L', 1), ('R', -1))}
    o, hp, Rh = dress(c['sex'], spec, c['wear'], 'Person', 4200)
    o.parent = root
    helmet(m, hp, Rh, c['helm'], visor=name != 'Rider_B')
    m.object('Helmet', root)
    return root


def walker(name):
    """Pedestrians: A strolls, B looks at a phone, C films the convoy, D cheers."""
    root = empty(name)
    stand = {'L': ((.10, .02, .085), (0, -1, 0), (.15, -1, 0)), 'R': ((-.11, -.05, .085), (0, -1, 0), (-.2, -1, 0))}
    phone = None
    if name == 'Walker_A':
        wear, sex = dict(top='Cloth Batik', bottom='Cloth Black', shoes='Cloth Black', skin='Skin 1', hair='Hair', sleeve='short'), 'male'
        f = {'L': ((.10, -.22, .09), (0, -1, 0), (.05, -1, .15)), 'R': ((-.10, .24, .12), (0, -1, 0), (-.05, -1, -.3))}
        h = {'L': ((.27, .16, .90), (.3, 1, 0), (0, -.1, -1), (-1, 0, 0)), 'R': ((-.27, -.20, .93), (-.3, 1, 0), (0, -.4, -1), (1, 0, 0))}
    elif name == 'Walker_B':
        wear, sex, f = dict(top='Cloth White', bottom='Cloth Grey', shoes='Cloth Maroon', skin='Skin 0', hair='Hair'), 'female', stand
        h = {'L': ((.10, -.26, 1.12), (1, .4, -.4), (-.4, -1, .4), (0, .4, 1)), 'R': ((-.24, .02, .82), (-.3, 1, 0), (0, -.1, -1), (1, 0, 0))}
        phone = (.06, -.36, 1.17)
    elif name == 'Walker_C':
        wear, sex, f = dict(top='Cloth Blue', bottom='Cloth Denim', shoes='Cloth White', skin='Skin 2', hair='Hair', sleeve='short'), 'male', stand
        h = {'L': ((.10, -.34, 1.62), (1, .2, -.6), (-.2, -.2, 1), (-.2, -1, 0)), 'R': ((-.27, -.02, .88), (-.3, 1, 0), (0, -.1, -1), (1, 0, 0))}
        phone = (.05, -.40, 1.76)
    else:
        wear, sex, f = dict(top='Cloth Orange', bottom='Cloth Khaki', shoes='Cloth Black', skin='Skin 1', hair='Hair', sleeve='short'), 'female', stand
        h = {'L': ((.30, -.12, 1.72), (1, .3, -.3), (.1, -.1, 1), (-.2, -1, 0)), 'R': ((-.30, -.12, 1.70), (-1, .3, -.3), (-.1, -.1, 1), (.2, -1, 0))}
    o, hp, Rh = dress(sex, dict(root=(0, 0, -.03), lean=2, hands=h, feet=f, curl={'L': 28 if phone else 8, 'R': 24 if name != 'Walker_D' else 8}), wear, 'Person', 3000 if name in ('Walker_C', 'Walker_D') else 3800)
    o.parent = root
    if phone:
        m = Mesh()
        m.box(phone, (.075, .012, .15), 'Black plastic', Matrix.Rotation(-.7 if name == 'Walker_B' else -.1, 3, 'X'))
        if name == 'Walker_B':
            m.ellipsoid((-.24, .05, 1.02), (.05, .13, .13), 'Cloth Khaki', 14, 8)
        m.object('Phone', root)
    return root


def hawker(name):
    """Asongan: A sells peanuts, melon seeds and sweets, B water and sports drinks, from a tray on a strap.
    The body holds four moments of a step as morph targets, so the game can let them walk."""
    from mathutils.kdtree import KDTree
    from build_vehicles import text3
    root = empty(name)
    a = name == 'Hawker_A'
    wear = dict(top='Cloth Khaki', bottom='Cloth Denim', shoes='Cloth Black', skin='Skin 1', hair='Hair', sleeve='short') if a else dict(top='Cloth Batik', bottom='Cloth Black', shoes='Cloth Black', skin='Skin 0', hair='Hair', sleeve='short')
    hands = {'L': ((.285, -.27, 1.00), (1, .7, -.4), (-.35, -1, .15), (-.7, 0, -.6)), 'R': ((-.27, -.31, 1.40), (-1, .3, -.7), (.10, -.25, 1), (.9, -.5, 0))}
    flat, front = (0, -1, 0), (.1, -1, 0)
    down = lambda t: (0, -1, -t)
    side = {'L': 1, 'R': -1}

    def steps(l, r, z):
        return dict(root=(0, 0, z), lean=3, hands=hands, curl={'L': 30, 'R': 52}, feet={k: ((side[k] * .095, y, h), flat, (side[k] * .08, -1, t)) for k, (y, h, t) in (('L', l), ('R', r))})
    rest = steps((.02, .085, 0), (-.03, .085, 0), -.015)
    walk = [steps((-.27, .105, .30), (.27, .150, -.62), -.055), steps((.02, .085, 0), (.10, .215, -.45), -.012),
            steps((.27, .150, -.62), (-.27, .105, .30), -.055), steps((.10, .215, -.45), (.02, .085, 0), -.012)]
    points = []
    for spec in (rest, *walk):
        o, _, _ = dress('male', spec, wear, 'Person', 10 ** 9)
        points.append([p.co.copy() for p in o.data.vertices])
        bpy.data.objects.remove(o)
    o, hp, Rh = dress('male', rest, wear, 'Person', 4600)
    o.parent = root
    # Each vertex that is left moves like the ones it was made from.
    tree = KDTree(len(points[0]))
    for i, p in enumerate(points[0]):
        tree.insert(p, i)
    tree.balance()
    near = []
    for p in o.data.vertices:
        found = tree.find_n(p.co, 4)
        w = [1 / (d + 1e-4) for _, _, d in found]
        near.append([(i, k / sum(w)) for (_, i, _), k in zip(found, w)])
    o.shape_key_add(name='Basis', from_mix=False)
    for k in range(4):
        key = o.shape_key_add(name='Step_%d' % k, from_mix=False)
        key.value = 0
        for p, parts in zip(o.data.vertices, near):
            key.data[p.index].co = p.co + sum(((points[k + 1][i] - points[0][i]) * w for i, w in parts), Vector())
    m = Mesh()
    # cap
    c, rot = Vector(hp) + Vector((0, -.002, .066)), Matrix([list(r) for r in Rh])
    cloth = 'Cloth Maroon' if a else 'Cloth Blue'
    m.ellipsoid(c, (.103, .125, .118), cloth, 22, 12, rot, zmin=.12)
    rows = [[c + rot @ Vector((.092 * math.sin(t) * k, -.10 - (.095 * math.cos(t) + .015) * r, .022 - .028 * r - .02 * math.sin(t) ** 2)) for t in (-1.45 + 2.9 * i / 12 for i in range(13))] for r, k in ((0, 1.08), (1, 1.0))]
    m.grid(rows, cloth)
    m.grid(rows, cloth, flip=True)
    # tray with a strap round the neck
    Y, Z, W, D = -.36, 1.02, .50, .32
    m.box((0, Y, Z - .045), (W, D, .012), 'Awning' if a else 'Awning blue')
    for x, y, sx, sy in ((0, Y - D / 2, W, .012), (0, Y + D / 2, W, .012), (-W / 2, Y, .012, D), (W / 2, Y, .012, D)):
        m.box((x, y, Z), (sx, sy, .10), 'Awning' if a else 'Awning blue')
    for s in (-1, 1):
        m.tube([(s * W / 2, Y + .06, Z + .05), (s * .19, -.21, 1.24), (s * .125, -.09, 1.42), (s * .09, .06, 1.475), (0, .10, 1.465)], .009, 'Cloth Black', 6)

    def bottle(x, y, z, sport, k=1.0):
        body, cap, label = ('Paint Taxi', 'Cloth Orange', 'Sign white') if sport else ('Lamp glass', 'Paint Taxi', 'Paint Taxi')
        r = .031 * k
        m.lathe((x, y, z), (0, 0, 1), [(0, r * .9, body), (.012, r, body), (.075, r, label), (.076, r * 1.02, label), (.125, r * 1.02, body), (.126, r, body), (.150, r, body), (.178, r * .45, body), (.186, r * .45, cap), (.187, r * .55, cap), (.206, r * .55, cap), (.207, 0, cap)], body, 12)
    rnd = random.Random(3)
    if a:
        colors = ('Paint Red', 'Accent', 'Sign green', 'Sign white', 'Paint Taxi', 'Cloth Orange')
        for i in range(6):                     # peanuts, seeds and sweets in rows of little bags
            for j in range(3):
                m.box((-.20 + i * .08, Y - .09 + j * .09, Z + .025 + .012 * j), (.066, .030, .115), colors[(i + 2 * j) % 6], Matrix.Rotation(-.25 + rnd.uniform(-.08, .08), 3, 'X') @ Matrix.Rotation(rnd.uniform(-.12, .12), 3, 'Z'))
                m.box((-.20 + i * .08, Y - .108 + j * .09, Z + .030 + .012 * j), (.040, .004, .040), 'Sign white' if (i + 2 * j) % 6 != 3 else 'Paint Red', Matrix.Rotation(-.25, 3, 'X'))
        for i in range(5):                     # strips of sachets over the edge
            for j in range(4):
                m.box((-.19 + i * .095, Y - D / 2 - .012, Z - .045 - j * .052), (.052, .006, .046), colors[(i * 5 + 1) % 6], Matrix.Rotation(rnd.uniform(-.1, .1), 3, 'X'))
        m.box((-.215, -.375, 1.545), (.075, .030, .125), 'Accent', Matrix.Rotation(.1, 3, 'Y'))
        m.box((-.215, -.393, 1.550), (.046, .004, .045), 'Paint Red', Matrix.Rotation(.1, 3, 'Y'))
    else:
        for i in range(6):
            for j in range(3):
                bottle(-.20 + i * .08, Y - .10 + j * .095, Z - .035, (i + j) % 3 == 0)
        bottle(-.215, -.385, 1.40, True, 1.05)
    m.object('Goods', root)
    text3('CANGCIMEN' if a else 'QUA MIZON', (0, Y - D / 2 - .010, Z + .012), .062, 'Sign white', (math.pi / 2, 0, 0), root)
    return root


def passenger():
    """Anonymous fictional official: suit, sunglasses, waving. Origin at the cabin floor."""
    root = empty('Passenger')
    h = {'R': ((-.46, -.17, 1.67), (-1, 0, -.5), (-.05, -.05, 1), (.1, -1, .05)), 'L': ((.30, -.24, 1.09), (1, .4, -.2), (-.3, -1, -.05), (0, 0, -1))}
    f = {'L': ((.12, 0, .085), (0, -1, 0), (.1, -1, 0)), 'R': ((-.12, 0, .085), (0, -1, 0), (-.1, -1, 0))}
    spec = dict(lean=3, hands=h, feet=f, curl={'L': 20, 'R': 4}, nod=-4)
    wear = dict(top='Cloth Suit', bottom='Cloth Suit', shoes='Cloth Black', skin='Skin 1', hair='Hair', suit=True)
    # The forearm is its own part, so the game can swing it at the elbow.
    forearm = lambda regions: any(r.endswith('.R') and r.startswith(('lowerarm', 'wrist', 'finger', 'metacarpal')) for r in regions)
    o, hp, Rh = dress('male', spec, wear, 'Official', 8000, lambda r: not forearm(r))
    o.parent = root
    elbow = Vector(pose('male', spec)[4]['lowerarm01.R'])
    arm = empty('WaveArm', elbow, root)
    a, _, _ = dress('male', spec, wear, 'Forearm', 1600, forearm)
    a.data.transform(Matrix.Translation(-elbow))
    a.parent = arm
    joint = Mesh()
    joint.ellipsoid((0, 0, 0), (.060, .060, .060), 'Cloth Suit', 16, 10)
    joint.object('Elbow', arm)
    m = Mesh()
    rot = Matrix([list(r) for r in Rh])
    hp = Vector(hp)
    # sunglasses keep the character anonymous
    for s in (-1, 1):
        c = hp + rot @ Vector((s * .032, -.112, .078))
        rows = [[c + rot @ Vector((s * .031 * k * math.cos(a) * 1.0, .010 * (1 - k) * -1 + .012 * abs(math.cos(a)) * k * (1 if math.cos(a) > 0 else .2), .022 * k * math.sin(a))) for a in (2 * math.pi * i / 16 for i in range(16))] for k in (0.02, .6, 1)]
        m.grid(rows, 'Visor', close=True)
        m.grid(rows, 'Visor', close=True, flip=True)
        m.tube([hp + rot @ Vector((s * .062, -.100, .085)), hp + rot @ Vector((s * .076, -.02, .085))], .003, 'Black plastic', 6)
    m.tube([hp + rot @ Vector((-.008, -.118, .084)), hp + rot @ Vector((.008, -.118, .084))], .003, 'Black plastic', 6)
    m.object('Glasses', root)
    return root


def thrower():
    """The player seen from outside during the last throw. Looks along +Y like the player does. The right arm
    is its own part, stretched forward, and the game swings it at the shoulder."""
    root = empty('Thrower')
    turned = empty('Turned', (0, 0, 0), root)
    turned.rotation_euler.z = math.pi
    m = Mesh()
    scooter(turned, 'pcx', 'Paint Red')
    from human import base
    root_h = base('male')[2]['upperleg01.L'][1]
    grip = ((.285, -.375, 1.045), (.8, .5, -.6), (.05, -1, -.10), (0, .1, -1))
    spec = dict(root=(0, .20 - root_h[1], .84 - root_h[2]), hip=0, lean=8, yaw=-8, nod=2, hands={'L': grip, 'R': ((-.3, -.5, 1.3), (-1, .2, -.6), (0, -1, 0), (1, 0, 0))}, curl={'L': 48, 'R': 22},
                feet={'L': ((.30, -.10, .085), (.5, -1, .4), (.25, -1, 0)), 'R': ((-.30, -.10, .085), (-.5, -1, .4), (-.25, -1, 0))})
    shoulder = Vector(pose('male', spec)[4]['upperarm01.R'])
    spec['hands']['R'] = (tuple(shoulder + Vector((-.03, -.53, .06))), (-.6, .2, -1), (.05, -1, .1), (1, 0, .2))
    wear = dict(top='Cloth Denim', bottom='Cloth Khaki', shoes='Cloth White', skin='Skin 0', gloves=None)
    of_arm = lambda regions: any(r.endswith('.R') and r.startswith(('upperarm', 'lowerarm', 'wrist', 'finger', 'metacarpal')) for r in regions)
    o, hp, Rh = dress('male', spec, wear, 'Person', 9000, lambda r: not of_arm(r))
    o.parent = turned
    arm = empty('ThrowArm', shoulder, turned)
    a, _, _ = dress('male', spec, wear, 'Arm', 3000, of_arm)
    a.data.transform(Matrix.Translation(-shoulder))
    a.parent = arm
    joint = Mesh()
    joint.ellipsoid((.02, .01, -.01), (.085, .085, .085), 'Cloth Denim', 20, 12)
    joint.object('Shoulder', arm)
    helmet(m, hp, Rh, 'Helmet White', visor=True)
    m.object('Helmet', turned)
    return root


def cockpit():
    """What the player sees, relative to the eye: scooter dash, mirrors, left hand on the grip, right arm holding a shoe."""
    root = empty('Cockpit')
    B = 'Black plastic'
    m = Mesh()
    # Honda PCX 160: a wide meter ahead of a bare chrome handlebar, and a low windscreen in front of both.
    # nose behind the meter, then the cowl that holds it
    superloft(m, [(-.34, -.10, .10, .02, .10), (-.27, -.045, .19, .035, .12), (-.19, -.015, .225, .035, .12), (-.12, -.02, .215, .03, .10)], 'Paint Red', 36)
    superloft(m, [(-.155, .015, .10, .020, .06), (-.13, .012, .175, .028, .07), (-.085, -.008, .185, .024, .07), (-.045, -.035, .165, .016, .06), (-.02, -.055, .12, .01, .05)], B, 36, e=3)
    # panel axes: right of the rider, up and away, toward the rider
    T = Matrix(((-1, 0, 0), (0, -.80, .60), (0, .60, .80)))
    O = Vector((0, -.078, .028))
    P = lambda x, y, z=.0125: T @ Vector((x, y, z)) + O
    # The rim is wide at the top and folds down at the sides, towards the turn signals.
    def outline(k, z):
        half = [(0, .050), (.075, .049), (.128, .041), (.158, .020), (.150, -.004), (.118, -.032), (.070, -.047), (0, -.050)]
        half = between(half, 4)
        return [P(x * k, y * k, z) for x, y in half] + [P(-x * k, y * k, z) for x, y in half[-2:0:-1]]
    q = Mesh()
    rows = [outline(1.03, -.030), outline(1.03, .004), outline(1.0, .012), outline(.95, .013), outline(.92, .007)]
    q.grid(rows, B, close=True)
    q.face(rows[-1], 'Display')
    rim = [outline(.945, .0135), outline(.925, .0135)]
    q.grid(rim, 'Dark steel', close=True)
    def bar(x0, y0, x1, y1, mat='Display light'):
        q.face([P(x0, y0, .0085), P(x1, y0, .0085), P(x1, y1, .0085), P(x0, y1, .0085)], mat, smooth=False)
    def digit(c, x, y, h, t):
        """Seven segments, like the real display."""
        w = h * .52
        on = {'0': 'abcdef', '1': 'bc', '2': 'abged', '3': 'abgcd', '4': 'fgbc', '5': 'afgcd', '6': 'afgedc', '7': 'abc', '8': 'abcdefg', '9': 'abcdfg'}[c]
        for seg, (a, b_, c_, d) in dict(a=(t, h - t, w - t, h), b=(w - t, h / 2 + t / 2, w, h - t), c=(w - t, t, w, h / 2 - t / 2), d=(t, 0, w - t, t), e=(0, t, t, h / 2 - t / 2), f=(0, h / 2 + t / 2, t, h - t), g=(t, h / 2 - t / 2, w - t, h / 2 + t / 2)).items():
            if seg in on:
                bar(x + a, y + b_, x + c_, y + d)
    digit('0', -.013, -.014, .044, .0052)          # speed: the queue stands still
    for i, c in enumerate('1705'):                 # clock
        digit(c, .050 + i * .0115 + (.004 if i > 1 else 0), .012, .015, .0020)
    for y in (.016, .022):
        bar(.0731, y, .0749, y + .0018)
    for i, c in enumerate('08152'):                # kilometres
        digit(c, -.098 + i * .0095, .012, .012, .0016)
    for i in range(7):                             # fuel
        bar(.050 + i * .0082, -.010, .0565 + i * .0082, -.002, 'Display light' if i < 5 else 'Dark steel')
        bar(-.100 + i * .0082, -.010, -.0935 + i * .0082, -.002, 'Display light' if i < 2 else 'Dark steel')
    # the long bar under everything
    for i in range(22):
        x = -.0850 + i * .0078
        bar(x, -.029, x + .0060, -.022, 'Display light' if i < 6 else 'Dark steel')
    for s in (-1, 1):                              # turn signals, off
        a = [P(s * .139, .014, .0085), P(s * .126, .022, .0085), P(s * .126, .006, .0085)]
        q.face(a if s < 0 else a[::-1], 'Signal off', smooth=False)
    q.lathe(P(-.112, -.018, .0085), T @ Vector((0, 0, 1)), [(0, .0036), (.0006, 0)], 'Accent', 12, False)
    # windscreen: clear, low enough to look over
    rows = []
    for i in range(7):
        t = i / 6
        rows.append([Vector(((.165 - .035 * t ** 2) * u, -.235 - .085 * t + .055 * abs(u) ** 2.2, -.005 + .150 * t * (1 - .10 * abs(u) ** 3))) for u in (k / 6 - 1 for k in range(13))])
    q.grid(rows, 'Windscreen')
    q.tube([r[0] for r in rows] + rows[-1][1:-1] + [r[-1] for r in reversed(rows)], .0022, B, 6, False)
    # the handlebar and its square clamp
    m.tube([(-.215, .018, -.006), (-.15, .002, .000), (-.095, .0, -.012), (-.050, .0, -.034), (.050, .0, -.034), (.095, .0, -.012), (.15, .002, .000), (.215, .018, -.006)], .0112, 'Chrome', 16)
    superloft(m, [(-.034, -.040, .030, .010, .035), (-.026, -.030, .043, .014, .045), (.026, -.030, .043, .014, .045), (.034, -.040, .030, .010, .035)], 'Dark steel', 28, e=6)
    for x in (-.027, .027):
        for y in (-.014, .014):
            m.lathe((x, y, -.0165), (0, 0, 1), [(0, .0052), (.004, .0052), (.004, .0028), (.002, .0028), (.002, 0)], 'Steel', 12, False)
    # inner shield, and the tunnel with the fuel lid that runs back between the knees
    superloft(m, [(-.16, -.16, .235, .05, .20), (-.08, -.16, .225, .055, .22), (-.03, -.20, .200, .05, .20)], 'Paint Red', 32, e=3)
    superloft(m, [(-.09, -.125, .13, .04, .20), (-.02, -.13, .175, .04, .22), (.04, -.165, .17, .035, .20), (.10, -.235, .145, .04, .16), (.20, -.315, .13, .045, .12), (.40, -.345, .13, .045, .10), (.62, -.335, .14, .05, .10)], B, 32, e=3)
    superloft(m, [(.17, -.272, .045, .006, .02), (.19, -.268, .062, .010, .02), (.30, -.292, .064, .012, .02), (.33, -.300, .045, .008, .02)], 'Dark steel', 24, e=4)
    # bars, switches, brake levers, mirrors
    for s in (-1, 1):
        m.tube([(s * .19, .011, -.004), (s * .24, .026, -.006), (s * .40, .075, -.012)], [.0135, .015, .015], B, 14)
        m.tube([(s * .245, .028, -.007), (s * .40, .075, -.012)], [.0205, .0205], 'Rubber', 18)
        for k in range(9):
            t = k / 8
            m.lathe((s * (.255 + .13 * t), .031 + .040 * t, -.0072 - .004 * t), (s, .3, 0), [(-.003, .0205), (-.002, .0222), (.002, .0222), (.003, .0205)], 'Rubber', 16)
        # switch box, and the brake fluid box ahead of it
        superloft_x = [(s * .186, .010, .018), (s * .192, .010, .024), (s * .226, .021, .025), (s * .234, .023, .021)]
        rows = [[(x, y + r * math.copysign(abs(math.cos(a)) ** .6, math.cos(a)), -.003 + r * math.copysign(abs(math.sin(a)) ** .6, math.sin(a))) for a in (2 * math.pi * k / 20 for k in range(20))] for x, y, r in superloft_x]
        m.grid(rows, B, close=True, flip=s < 0)
        m.face(rows[0] if s < 0 else rows[0][::-1], B)
        m.box((s * .195, -.030, .016), (.048, .030, .024), 'Dark steel', Matrix.Rotation(s * .25, 3, 'Z'))
        for dx, dz, w, h, mat in ((.0, .010, .020, .008, 'Trim'), (-.006, -.002, .012, .008, 'Signal off' if s > 0 else 'Tail lamp'), (.010, -.013, .014, .010, 'Dark steel')):
            m.box((s * (.210 + dx), .0405, dz), (w, .008, h), mat, Matrix.Rotation(s * .30, 3, 'Z'))
        m.tube([(s * .20, -.02, -.004), (s * .27, -.045, -.004), (s * .40, .015, -.012)], [.010, .007, .006], 'Alloy', 10)
        m.tube([(s * .19, -.01, .02), (s * .215, -.03, .10), (s * .255, -.02, .165)], [.0075, .006, .006], B, 10)
        c = Vector((s * .285, -.015, .205))
        q_ = Matrix.Rotation(-s * .35, 3, 'Z')
        rows = [[c + q_ @ Vector((.082 * k * math.copysign(abs(math.cos(a)) ** .8, math.cos(a)), y, .048 * k * math.copysign(abs(math.sin(a)) ** .8, math.sin(a)))) for a in (2 * math.pi * j / 32 for j in range(32))] for k, y in ((.35, -.026), (.85, -.016), (1, .0), (.97, .006), (.92, .004))]
        m.grid(rows, B, close=True)
        m.face(rows[0][::-1], B)
        m.face([p for p in rows[-1]], 'Chrome')
    m.tube([(.03, -.12, -.05), (.10, -.18, -.12)], .007, B, 8)
    bars = m.object('Bars', root)
    fix_normals(bars)
    # Flat parts and glass keep the side they were drawn with.
    meter = q.object('Meter', root)
    for o in (bars, meter):
        o.location = (0, .86, -.44)
    # the player looks along +Y, the parts above were modelled for a rider at +Y looking to -Y
    for o in (bars, meter):
        o.rotation_euler.z = math.pi
    bpy.context.view_layer.update()
    # left hand on the left grip (player's left is -X). The body faces -Y, so work there and turn it round.
    from human import base
    bones = base('male')[2]
    sh = (bones['upperarm01.L'][1] + bones['upperarm01.R'][1]) / 2
    eye = Vector((0, 0, 0))
    offset = Vector((0, -.38, -.30)) - Vector(sh)   # shoulders sit forward, only the forearms are kept
    G = Vector((.315, -.86 + .048, -.44 - .009))   # grip centre in body space (left = +X)
    for side, node in (('L', 'GripHand'), ('R', 'ThrowArm')):
        if side == 'L':
            # bar behind the finger roots: wrist sits behind and a little above
            spec = dict(root=tuple(offset), lean=0, hands={'L': (tuple(G + Vector((.0, .088, .030))), (.8, .4, -.8), (-.06, -1, -.05), (0, .15, -1)), 'R': ((-.3, -.2, -.6), (-.8, .3, -.5), (0, -1, 0), (0, 0, -1))}, curl={'L': 58, 'R': 30})
        else:
            spec = dict(root=tuple(offset), lean=0, hands={'R': ((-.235, -.63, -.275), (-.9, .5, -.7), (.22, -1, .02), (1, .1, .30)), 'L': ((.3, -.2, -.6), (.8, .3, -.5), (0, -1, 0), (0, 0, -1))}, curl={'R': 40, 'L': 30})
        arm = lambda b, e='.' + side: b.endswith(e) and b.startswith(('lowerarm', 'wrist', 'metacarpal', 'finger'))
        o, _, _ = dress('male', spec, dict(top='Cloth Denim', bottom='Cloth Black', shoes='Cloth Black', skin='Skin 0'), node, 60000, only=lambda regions: all(arm(r) for r in regions))
        # turn to look along +Y
        o.data.transform(Matrix.Rotation(math.pi, 4, 'Z'))
        o.parent = root
        s = o.modifiers.new('s', 'SUBSURF')
        s.levels = 1
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier='s')
    for model in ('Sneaker', 'Sandal', 'Boot', 'Clog', 'Loafer', 'Heel'):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(MODELS / ('Shoe_' + model + '.glb')))
        new = set(bpy.data.objects) - before
        held = empty('Held_' + model, (0, 0, 0), root)
        held.matrix_world = Matrix.Translation((.125, .80, -.255 + (.03 if model == 'Boot' else 0))) @ Matrix.Rotation(math.radians(-158), 4, 'Z') @ Matrix.Rotation(math.radians(-22), 4, 'X') @ Matrix.Rotation(math.radians(14), 4, 'Y')
        for x in new:
            if x.type != 'MESH':
                continue
            me = x.data.copy()
            me.transform(x.matrix_world)
            for a in list(me.color_attributes):
                me.color_attributes.remove(a)
            for i in range(len(me.materials)):
                me.materials[i] = material(me.materials[i].name.replace('imported ', '').split('.')[0])
            link(bpy.data.objects.new('Held' + model + 'Mesh', me)).parent = held
        for x in new:
            bpy.data.objects.remove(x)
    return root


if __name__ == '__main__':
    which = [a for a in sys.argv if a in RIDERS or a in ('Walker_A', 'Walker_B', 'Walker_C', 'Walker_D', 'Hawker_A', 'Hawker_B', 'Passenger', 'Cockpit', 'Thrower')][0]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    r = rider(which) if which in RIDERS else walker(which) if which.startswith('Walker') else hawker(which) if which.startswith('Hawker') else passenger() if which == 'Passenger' else thrower() if which == 'Thrower' else cockpit()
    if which in RIDERS or which == 'Thrower':
        contact(r, (.10, .78) if which != 'Escort' else (.22, 1.05), .26, .8, (0, 0 if which != 'Thrower' else .03))
    if which.startswith(('Walker', 'Hawker')):
        contact(r, (.13, .10), .22, .75)
    # the six shoes in the hand lie inside each other
    export(which, [r], lambda o: not o.name.startswith('Held'), which not in ('Cockpit', 'Passenger'), morph=which.startswith('Hawker'))
