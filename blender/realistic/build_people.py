"""Scooters with riders, pedestrians, the passenger, and the first-person cockpit."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from common import *
from human import dress, helmet, pose
import numpy as np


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


def scooter(m, paint, plate='Plate'):
    B = 'Black plastic'
    for y, r in ((-.66, .245), (.60, .245)):
        m.lathe((0, y, r), (1, 0, 0), [(-.045, r * .72), (-.05, r * .84), (-.032, r * .97), (0, r), (.032, r * .97), (.05, r * .84), (.045, r * .72)], 'Rubber', 28)
        m.lathe((0, y, r), (1, 0, 0), [(-.045, r * .73), (-.035, r * .68), (.035, r * .68), (.045, r * .73)], 'Alloy', 28)
        for k in range(5):
            a = 2 * math.pi * k / 5
            u = Vector((0, math.cos(a), math.sin(a)))
            m.tube([Vector((0, y, r)) + u * .02, Vector((0, y, r)) + u * r * .70], [.022, .012], 'Alloy', 6, False)
        m.lathe((0, y, r), (1, 0, 0), [(-.06, .035), (.06, .035), (.06, 0)], 'Steel', 12)
        m.lathe((.035, y, r), (1, 0, 0), [(0, r * .42), (.004, r * .42), (.004, r * .2)], 'Steel', 20, False)
    # fork, fender
    for s in (-1, 1):
        m.tube([(s * .075, -.66, .245), (s * .070, -.545, .62)], .021, 'Steel', 10)
    rows = []
    for i in range(12):
        a = math.radians(5 + 165 * i / 11)
        c = Vector((0, -.66, .245)) + Vector((0, math.cos(a), math.sin(a))) * .285
        n = Vector((0, math.cos(a), math.sin(a)))
        w = .062 * (1 - .5 * abs(i / 11 - .5) ** 2 * 2)
        rows.append([c + Vector((x * w, 0, 0)) + n * h for x, h in ((-1, -.05), (-.9, -.01), (-.5, .012), (0, .018), (.5, .012), (.9, -.01), (1, -.05))])
    m.grid(rows, paint)
    m.grid(rows, B, flip=True)
    # leg shield, nose with headlamp
    superloft(m, [(-.72, .74, .03, .05, .05), (-.70, .74, .10, .10, .11), (-.64, .76, .155, .17, .19), (-.56, .74, .185, .22, .24), (-.50, .72, .19, .22, .30), (-.47, .70, .17, .20, .28)], paint, 24)
    for s in (-1, 1):
        q = [(s * .035, -.735, .735), (s * .125, -.690, .775), (s * .130, -.668, .845), (s * .045, -.705, .800)]
        m.face(q if s > 0 else q[::-1], 'Head lamp')
        q = [(s * .035, -.739, .722), (s * .128, -.694, .760), (s * .129, -.692, .772), (s * .035, -.738, .734)]
        m.face(q if s > 0 else q[::-1], 'Lamp glass')
        rows = [[(s * (.165 + .035 * t), -.52 + .10 * t * (1 - u), .80 - .52 * u) for t in (0, .5, 1)] for u in (0, .33, .66, 1)]
        m.grid(rows, paint, flip=s > 0)
        m.grid(rows, B, flip=s < 0)
    # floor and centre body
    superloft(m, [(-.50, .36, .17, .05, .06), (-.30, .32, .175, .04, .07), (.02, .32, .17, .04, .07), (.14, .36, .15, .06, .10)], B, 20)
    # rear body and seat
    superloft(m, [(.02, .52, .13, .16, .18), (.12, .54, .155, .17, .20), (.36, .58, .165, .15, .16), (.62, .66, .15, .11, .11), (.86, .74, .105, .075, .07), (.96, .78, .05, .04, .035)], paint, 24)
    superloft(m, [(-.02, .70, .07, .05, .03), (.04, .73, .115, .055, .05), (.20, .745, .145, .050, .06), (.38, .755, .150, .055, .06), (.52, .79, .145, .062, .06), (.74, .82, .115, .05, .05), (.84, .82, .07, .03, .03)], 'Seat', 24)
    m.tube([(-.10, .66, .80), (-.13, .82, .86), (0, .95, .885), (.13, .82, .86), (.10, .66, .80)], .013, B, 8)
    m.box((0, .955, .775), (.13, .03, .05), 'Tail lamp')
    m.box((0, .90, .52), (.24, .012, .15), plate)
    m.tube([(0, .80, .68), (0, .90, .60), (0, .91, .45)], [.05, .035, .06], B, 8)
    superloft(m, [(.10, .28, .09, .08, .08), (.35, .26, .11, .09, .09), (.60, .26, .06, .06, .06)], 'Dark steel', 16)
    m.tube([(-.13, .15, .20), (-.155, .40, .22), (-.165, .52, .27), (-.17, .86, .36)], [.02, .03, .052, .048], 'Dark steel', 12)
    m.box((-.205, .68, .325), (.012, .26, .06), 'Steel', Matrix.Rotation(.28, 3, 'X'))
    # handlebar cover, grips, mirrors
    superloft(m, [(-.60, .985, .05, .03, .04), (-.55, 1.0, .13, .045, .06), (-.48, 1.01, .15, .045, .06), (-.43, 1.0, .11, .03, .05)], paint, 20)
    m.tube([(0, -.50, .85), (0, -.50, 1.0)], .05, B, 10)
    for s in (-1, 1):
        m.tube([(s * .12, -.49, 1.005), (s * .22, -.47, 1.015), (s * .345, -.44, 1.01)], [.016, .017, .018], B, 10)
        m.tube([(s * .15, -.53, 1.0), (s * .30, -.50, 1.0)], .006, 'Steel', 6)
        m.tube([(s * .16, -.49, 1.03), (s * .20, -.47, 1.13), (s * .27, -.45, 1.20)], .007, B, 6)
        m.ellipsoid((s * .30, -.45, 1.225), (.062, .012, .038), B, 16, 8)


RIDERS = dict(
    Rider_A=dict(paint='Paint Red', wear=dict(top='Cloth Green', bottom='Cloth Denim', shoes='Cloth Black', skin='Skin 0', gloves='Cloth Black'), helm='Helmet Green', hands=('grip', 'grip'), yaw=0, lean=6, sex='male'),
    Rider_B=dict(paint='Paint Black', wear=dict(top='Cloth Maroon', bottom='Cloth Khaki', shoes='Cloth Black', skin='Skin 1', gloves=None), helm='Helmet White', hands=('grip', 'grip'), yaw=-22, lean=2, sex='female'),
    Escort=dict(paint='Paint White', wear=dict(top='Cloth Black', bottom='Cloth Black', shoes='Cloth Black', skin='Skin 1', gloves='Cloth Black'), helm='Helmet Black', hands=('grip', 'grip'), yaw=0, lean=4, sex='male', ride=True),
    Rider_C=dict(paint='Paint White', wear=dict(top='Cloth Blue', bottom='Cloth Grey', shoes='Cloth White', skin='Skin 2', gloves=None, sleeve='short'), helm='Helmet Black', hands=('grip', 'thigh'), yaw=14, lean=3, sex='male'),
)


def rider(name):
    c = RIDERS[name]
    root = empty(name)
    m = Mesh()
    scooter(m, c['paint'])
    grip = lambda s: ((s * .285, -.375, 1.045), (s * .8, .5, -.6), (s * .05, -1, -.10), (0, .1, -1))
    thigh = lambda s: ((s * .20, -.06, .86), (s * 1, .5, 0), (-s * .25, -1, -.25), (0, 0, -1))
    hands = {'L': grip(1) if c['hands'][0] == 'grip' else thigh(1), 'R': grip(-1) if c['hands'][1] == 'grip' else thigh(-1)}
    hipz = .84 if c['sex'] == 'male' else .83
    from human import base
    root_h = base(c['sex'])[2]['upperleg01.L'][1]
    spec = dict(root=(0, .20 - root_h[1], hipz - root_h[2]), hip=-12 + 12, lean=c['lean'], yaw=c['yaw'], nod=4, hands=hands, curl={'L': 48, 'R': 48 if c['hands'][1] == 'grip' else 14},
                feet={'L': ((.30, -.10, .085), (.5, -1, .4), (.25, -1, 0)), 'R': ((-.14, -.30, .435), (-.5, -1, .6), (-.1, -1, 0))})
    if c.get('ride'):       # moving, so both feet are on the footboard
        spec['feet']['L'] = ((.14, -.30, .435), (.5, -1, .6), (.1, -1, 0))
    o, hp, Rh = dress(c['sex'], spec, c['wear'], 'Person', 4200)
    o.parent = root
    helmet(m, hp, Rh, c['helm'], visor=name != 'Rider_B')
    m.object('Scooter', root)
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
    scooter(m, 'Paint Red')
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
    m.object('Scooter', turned)
    return root


def cockpit():
    """What the player sees, relative to the eye: scooter dash, mirrors, left hand on the grip, right arm holding a shoe."""
    root = empty('Cockpit')
    B = 'Black plastic'
    m = Mesh()
    # dash: rounded cowl with instrument screen, facing the rider (+Y side)
    superloft(m, [(-.16, -.03, .05, .02, .05), (-.12, -.01, .135, .035, .09), (-.05, .0, .185, .045, .10), (.02, -.005, .185, .040, .10), (.075, -.03, .15, .03, .08), (.10, -.05, .10, .02, .05)], 'Paint Red', 36)
    # panel axes: right of the rider, up and away, toward the rider
    T = Matrix(((-1, 0, 0), (0, -.72, .694), (0, .694, .72)))
    q = Mesh()
    for i, (w, h, z, mat) in enumerate(((.235, .108, 0, B), (.215, .090, .006, 'Visor'))):
        rows = []
        for k in (1, .96):
            rows.append([T @ Vector((w / 2 * k * math.copysign(abs(math.cos(a)) ** .45, math.cos(a)), h / 2 * k * math.copysign(abs(math.sin(a)) ** .45, math.sin(a)), z + (.010 if k < 1 else 0))) + Vector((0, .035, .042)) for a in (2 * math.pi * j / 40 for j in range(40))])
        m.grid(rows, mat, close=True)
        m.face(rows[-1], mat)
    P = lambda x, y: T @ Vector((x, y, .0175)) + Vector((0, .035, .042))
    # gauge arc, fuel bars
    for i in range(24):
        a0, a1 = [math.radians(205 - 230 * (i + d) / 24) for d in (.1, .8)]
        mat = 'Lamp glass' if i > 1 else 'Accent'
        m.face([P(.034 * math.cos(a0), .032 * math.sin(a0) - .002), P(.040 * math.cos(a0), .038 * math.sin(a0) - .002), P(.040 * math.cos(a1), .038 * math.sin(a1) - .002), P(.034 * math.cos(a1), .032 * math.sin(a1) - .002)][::-1], mat)
    for i in range(6):
        x = .060 + i * .0065
        m.face([P(x, -.02), P(x + .0045, -.02), P(x + .0045, -.008 + i * .003), P(x, -.008 + i * .003)], 'Accent' if i < 4 else 'Trim')
    for i, mat in enumerate(('Signal red', 'Accent', 'Paint yellow glow')):
        c = P(-.085 + i * .016, -.022)
        m.lathe(c, T @ Vector((0, 0, 1)), [(0, .0045), (.0006, 0)], mat, 12, False)
    # bars, switches, brake levers, mirrors
    for s in (-1, 1):
        m.tube([(s * .15, 0, -.012), (s * .22, .02, -.006), (s * .40, .075, -.012)], [.017, .016, .015], B, 14)
        m.tube([(s * .245, .028, -.007), (s * .40, .075, -.012)], [.0205, .0205], 'Rubber', 18)
        for k in range(9):
            t = k / 8
            m.lathe((s * (.255 + .13 * t), .031 + .040 * t, -.0072 - .004 * t), (s, .3, 0), [(-.003, .0205), (-.002, .0222), (.002, .0222), (.003, .0205)], 'Rubber', 16)
        m.box((s * .205, .012, .0), (.055, .042, .052), B)
        m.box((s * .200, .036, .012), (.020, .010, .010), 'Signal off' if s > 0 else 'Tail lamp')
        m.box((s * .212, .036, -.008), (.014, .010, .012), 'Sign white')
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
    bars.location = (0, .86, -.44)
    bars.rotation_euler.z = 0
    # the player looks along +Y, the parts above were modelled for a rider at +Y looking to -Y
    bars.rotation_euler.z = math.pi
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
    which = [a for a in sys.argv if a in RIDERS or a in ('Walker_A', 'Walker_B', 'Walker_C', 'Walker_D', 'Passenger', 'Cockpit', 'Thrower')][0]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    r = rider(which) if which in RIDERS else walker(which) if which.startswith('Walker') else passenger() if which == 'Passenger' else thrower() if which == 'Thrower' else cockpit()
    if which in RIDERS or which == 'Thrower':
        contact(r, (.10, .78), .26, .8, (0, 0 if which != 'Thrower' else .03))
    if which.startswith('Walker'):
        contact(r, (.13, .10), .22, .75)
    # the six shoes in the hand lie inside each other
    export(which, [r], lambda o: not o.name.startswith('Held'), which not in ('Cockpit', 'Passenger'))
