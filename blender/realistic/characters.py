"""The people who are seen from close by: hawkers, riders, the escort and the thrower."""
from wardrobe import *
from rig import rig
from build_props import uv, swatch

YOUNG = {'macrodetails/asian-male-young': 1, 'macrodetails/universal-male-young-averagemuscle-averageweight': 1}
OLD = {'macrodetails/asian-male-old': .8, 'macrodetails/asian-male-young': .2, 'macrodetails/universal-male-old-averagemuscle-averageweight': .7,
       'macrodetails/universal-male-young-averagemuscle-averageweight': .3, 'head/head-age-incr': .5}
WOMAN = {'macrodetails/asian-female-young': 1, 'macrodetails/universal-female-young-averagemuscle-averageweight': 1}
SIDE = {'L': 1, 'R': -1}

JEANS = dict(color=(.028, .040, .075), worn=(.13, .165, .24), thread=(.42, .20, .05))
BLACK_JEANS = dict(color=(.013, .013, .015), worn=(.075, .078, .085), thread=(.05, .05, .055))
KHAKI = dict(color=(.17, .12, .07), worn=(.3, .24, .16), thread=(.10, .07, .04))
FINE = dict(Head=1.9, Eyes=1.9, Teeth=1.2, HandL=1.1, HandR=1.1, Cap=1.2)
TRIS = dict(Trousers=1500, Top=1500, Collar=240, Vest=1100, Head=2600, Eyes=120, Teeth=140, Tongue=60, HandL=760, HandR=760, FootL=420, FootR=420, SandalL=240, SandalR=240,
            ShoeL=330, ShoeR=330, Cap=800, Strap=190, Bag=150, Scarf=420)


# Who they are: a throw of the dice of the head model, and the face that they make.
LOCAL = dict(asian=.75, middle_eastern=.25)
FACES = dict(Hawker_A=dict(seed=16, mix=LOCAL, face=dict(happy=.75)), Hawker_B=dict(seed=11, mix=LOCAL, face=dict(surprise=.8, happy=.3)),
             Passenger=dict(seed=12, mix=dict(asian=1), face=dict(happy=.60), spread=.95),
             Rider_A=dict(seed=6, mix=LOCAL), Rider_B=dict(seed=1, female=1., mix=dict(asian=1), face=dict(corners_down=.3)),
             Rider_C=dict(seed=10, mix=LOCAL, face=dict(squint=.4, corners_down=.4)), Escort=dict(seed=3, mix=LOCAL, face=dict(compress_face=.3)))


# ---- goods

def turn(x=0., y=0., z=0.):
    return Matrix.Rotation(z, 3, 'Z') @ Matrix.Rotation(y, 3, 'Y') @ Matrix.Rotation(x, 3, 'X')


def pack(m, cell, c, size, R=None):
    """A filled plastic bag, flat at the seals. Its front looks to -Y."""
    R = R or Matrix.Identity(3)
    w, d, h = size
    for s in (-1, 1):
        rows = [[Vector(c) + R @ Vector((w / 2 * x * (1 - .06 * (1 - z * z)), s * d / 2 * (1 - x ** 4) * (1 - z ** 4) ** .8, h / 2 * z)) for x in np.linspace(-1, 1, 5)] for z in np.linspace(-1, 1, 6)]
        m.grid(rows, 'Props', flip=s > 0, uv=lambda i, j, s=s: uv(cell, j / 4 if s < 0 else 1 - j / 4, i / 5))


def block(m, c, size, color, R=None, front=None, over=None):
    """A box in one colour, with a picture on the front (-Y) and on top when given."""
    n = len(m.uv)
    m.box(c, size, 'Props', R)
    plain = swatch(color) if isinstance(color, str) else color
    for f in range(6):
        cell = front if f == 3 else over if f == 4 else None
        for k, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
            m.uv[n + f * 4 + k] = uv(cell, *q) if cell else plain


def bottle(m, c, sport=False, k=1., R=None):
    """Its place is the bottom. Water is seen through the plastic."""
    R = R or Matrix.Identity(3)
    axis = R @ Vector((0, 0, 1))
    r = .032 * k
    P = lambda z: Vector(c) + axis * z
    body = [(0, r * .55), (.003, r * .92), (.012, r), (.032, r), (.036, r * .93), (.040, r), (.064, r)]
    neck = [(.142, r), (.150, r * .98), (.168, r * .80), (.184, r * .44), (.198, r * .42)]
    fill = 'Props' if sport else 'Bottle'
    n = len(m.uv)
    m.lathe(c, axis, body, fill, 12)
    m.lathe(c, axis, neck, fill, 12)
    if sport:
        m.uv[n:] = [swatch('sky')] * (len(m.uv) - n)
    rows = [[P(z) + (R @ Vector((math.sin(a), -math.cos(a), 0))) * r * 1.015 for a in (2 * math.pi * i / 12 for i in range(13))] for z in (.064, .142)]
    m.grid(rows, 'Props', uv=lambda i, j: uv('mizon' if sport else 'qua', j / 12, i))
    n = len(m.uv)
    m.lathe(P(.194), axis, [(0, r * .50), (.017, r * .50), (.018, r * .44), (.018, 0)], 'Props', 10)
    m.uv[n:] = [swatch('orange' if sport else 'blue')] * (len(m.uv) - n)


def straps(m, y, z, half, color='black'):
    """From the sides of the tray up around the neck."""
    n = len(m.uv)
    side = [(half, y + .05, z), (.165, -.215, 1.20), (.118, -.125, 1.345), (.092, -.045, 1.412), (.075, .035, 1.432), (.045, .078, 1.434), (0, .092, 1.434)]
    path = np.array([(-a, b, c) for a, b, c in side] + side[-2::-1])
    t = np.arange(len(path))
    path = np.stack([np.interp(np.linspace(0, len(path) - 1, 37), t, path[:, k]) for k in range(3)], 1)
    for _ in range(3):
        path[1:-1] = (path[:-2] + 2 * path[1:-1] + path[2:]) / 4
    m.tube([Vector(q) for q in path], .008, 'Props', 6)
    m.uv[n:] = [swatch(color)] * (len(m.uv) - n)


# Middle of the tray: its back edge rests against the belly. Its bottom lies on the left hand.
TRAY = (-.345, .985)


def snacks(root, p):
    """A cardboard box of peanuts, seeds and sweets. Gives the one that the hawker holds up."""
    rnd = __import__('random').Random(3)
    m = Mesh()
    Y, Z, W, D, H = TRAY[0], TRAY[1], .50, .33, .13
    carton = uv('carton', .5, .5)
    block(m, (0, Y, Z - H / 2), (W, D, .006), carton)
    for x, y, sx, sy in ((0, Y - D / 2, W, .006), (0, Y + D / 2, W, .006), (-W / 2, Y, .006, D), (W / 2, Y, .006, D)):
        n = len(m.uv)
        m.box((x, y, Z), (sx, sy, H), 'Props')
        for f in range(6):
            for k, q in enumerate(((0, .3), (1, .3), (1, .6), (0, .6))):
                m.uv[n + f * 4 + k] = uv('carton', *q)
    straps(m, Y, Z + .055, W / 2)
    kinds = ('kacang', 'kuaci', 'permen', 'keripik', 'tisu2', 'kopi')
    for j in range(4):
        for i in range(6):
            cell = kinds[(i // 2 + j * 2) % 6]
            pack(m, cell, (-.205 + i * .082 + rnd.uniform(-.004, .004), Y - .115 + j * .074, Z + .030 + .012 * j), (.076, .030, .125), turn(rnd.uniform(-.34, -.18), rnd.uniform(-.10, .10), rnd.uniform(-.1, .1)))
    for i in range(5):           # strips of sachets over the edge, and the sign
        if i in (1, 2, 3):
            continue
        for j in range(4):
            pack(m, 'kopi' if i else 'permen', (-.215 + i * .107, Y - D / 2 - .012, Z - .005 - j * .058), (.050, .008, .056), turn(rnd.uniform(-.1, .1), 0, 0))
    block(m, (0, Y - D / 2 - .010, Z - .075), (.23, .005, .23), carton, turn(.03, .03), front='sign')
    m.object('Goods', root)
    m = Mesh()
    # Flat on the pads of the fingers, under the thumb.
    pads, thumb, along, palm = grip(p)
    across = palm.cross(along)
    pack(m, 'kacang', pads + palm * .017 + along * .004, (.085, .030, .135), Matrix((-across, -palm, along)).transposed())
    return m.object('Offered', root)


def drinks(root, p):
    """A plastic crate of bottles and tissues, as in the photo that Habil sent."""
    rnd = __import__('random').Random(5)
    m = Mesh()
    Y, Z, W, D, H = TRAY[0], TRAY[1] + .02, .48, .33, .17
    b, t = Z - H / 2, Z + H / 2
    block(m, (0, Y, b), (W, D, .008), 'purple')
    for z, h in ((b + .012, .026), (Z, .012), (t - .010, .022)):
        for s in (-1, 1):
            block(m, (0, Y + s * D / 2, z), (W + .012, .010, h), 'purple')
            block(m, (s * W / 2, Y, z), (.010, D, h), 'purple')
    for i in range(13):
        for s in (-1, 1):
            block(m, (-W / 2 + W * i / 12, Y + s * D / 2, Z), (.009, .007, H), 'purple')
    for i in range(1, 9):
        for s in (-1, 1):
            block(m, (s * W / 2, Y - D / 2 + D * i / 9, Z), (.007, .009, H), 'purple')
    straps(m, Y, t - .01, W / 2)
    for i in range(6):
        for j in range(2):
            bottle(m, (-.195 + i * .070, Y + .045 + j * .075, b + .006), sport=(i + j) % 3 == 0, R=turn(rnd.uniform(-.05, .05), rnd.uniform(-.05, .05), rnd.uniform(-.6, .6)))
    for i in range(4):
        pack(m, ('tisu', 'tisu2', 'basah', 'tisu')[i], (-.165 + i * .108, Y - .105, Z + .040), (.104, .050, .130), turn(-.22, rnd.uniform(-.06, .06), rnd.uniform(-.08, .08)))
        pack(m, ('keripik', 'kuaci', 'kacang', 'permen')[i], (-.170 + i * .108, Y - .035, Z + .070), (.096, .036, .130), turn(-.16, rnd.uniform(-.08, .08), 0))
    block(m, (.03, Y - D / 2 - .012, Z - .020), (.20, .005, .15), uv('carton', .5, .5), turn(.02, -.03), front='sign2')
    m.object('Goods', root)
    m = Mesh()
    # In the fist, with the neck above the thumb.
    pads, thumb, along, palm = grip(p)
    axis = palm.cross(along)
    axis = axis if axis.z > 0 else -axis
    middle = (Vector(p.H['finger3-1.R']) + Vector(p.H['finger3-3.R']) + thumb) / 3
    bottle(m, middle + palm * .010 - axis * .105, sport=True, k=1.0, R=Matrix((-along, axis.cross(-along), axis)).transposed())
    return m.object('Offered', root)


def grip(p):
    """The right hand as it is posed: middle of the finger pads, tip of the thumb, along the fingers, and out of the palm."""
    at = lambda b: Vector(p.H[b + '.R'])
    pads = sum((at(f'finger{i}-3') for i in (2, 3, 4)), Vector()) / 3
    along = (pads - at('finger3-1')).normalized()
    palm = along.cross(at('finger2-1') - at('finger5-1')).normalized()
    if palm.dot(at('finger1-3') - at('finger3-1')) < 0:
        palm = -palm
    return pads, at('finger1-3'), along, palm


def pole(root):
    """A stick on the back with goods that hang from a crossbar, high above the head. The game slides it up level by level."""
    rnd = __import__('random').Random(7)
    m = Mesh()
    Y, TOP = .19, 2.58
    n = len(m.uv)
    m.tube([(0, Y, .98), (0, Y, TOP)], .011, 'Props', 8)
    m.tube([(-.25, Y, TOP - .03), (.25, Y, TOP - .03)], .007, 'Props', 6)
    m.tube([(-.21, Y, TOP - .27), (.21, Y, TOP - .27)], .006, 'Props', 6)
    m.uv[n:] = [swatch('orange')] * (len(m.uv) - n)
    kinds = ('kacang', 'keripik', 'permen', 'kuaci', 'kopi')
    for row, (z, half) in enumerate(((TOP - .03, .21), (TOP - .27, .17))):
        for i in range(5):
            x = -half + i * half / 2
            for k, side in enumerate((-1, 1)):       # seen from the front and from the back
                for j in range(2):
                    R = turn(rnd.uniform(-.10, .10), rnd.uniform(-.08, .08), rnd.uniform(-.12, .12) + (math.pi if side > 0 else 0))
                    pack(m, kinds[(i + row * 2 + j) % 5], (x, Y + side * .024, z - .062 - j * .098), (.078, .024, .096), R)
    return m.object('Pole', root)


# ---- people

PHASES = 16
REACH = .31         # metres that a foot is ahead of the hips when it lands


def walk(lean, nod, hands_=None, reach=REACH):
    """One step with each foot in sixteen moments. Without hands the arms swing against the legs."""
    def foot(t):
        """Where the foot is, how high the ankle, and how far the toes point up."""
        if t < .6:          # on the ground, and it stays where it is while the body passes
            u = t / .6
            off = max(0, (u - .68) / .32)
            return -reach + 2 * reach * u, .085 + .062 * off ** 1.4, .30 * max(0, 1 - u / .16) - .75 * off
        u = (t - .6) / .4
        return reach - 2 * reach * u * u * (3 - 2 * u), .085 + .062 * (1 - u) ** 1.5 + .048 * math.sin(math.pi * u) ** 1.2, -.75 * (1 - u) ** 1.3 + .30 * u ** 2
    out = []
    for i in range(PHASES):
        t = i / PHASES
        f = {'L': foot(t), 'R': foot((t + .5) % 1)}
        swing = math.cos(2 * math.pi * t)           # 1 when the left foot is ahead
        arms = hands_ or {k: ((s * (.255 + .01 * swing * s), .02 + s * swing * .20, .875 + .035 * abs(swing)), (s * .45, 1, 0), (0, -.28 + s * swing * .22, -1), (-s, .1, 0)) for k, s in SIDE.items()}
        out.append(dict(root=(.016 * math.sin(2 * math.pi * t), 0, -.019 - .016 * math.cos(4 * math.pi * t)), turn=-7 * swing, tilt=-3.5 * math.sin(2 * math.pi * t), twist=(11 if hands_ is None else 6) * swing, side=3 * math.sin(2 * math.pi * t),
                        lean=lean, nod=nod, hands=arms, curl={'L': 24, 'R': 24},
                        feet={k: ((SIDE[k] * .085, y, z), (SIDE[k] * .12, -1, 0), (SIDE[k] * .07, -1, up)) for k, (y, z, up) in f.items()}))
    return out


SHORTS = dict(color=(.075, .080, .052), worn=(.2, .2, .15), thread=(.04, .04, .03), end=.42, cargo=True)
WALKERS = dict(
    Walker_A=dict(sex='male', mix={**OLD, 'head/head-square': .3}, tall=1.66, tone=(.215, .110, .062), old=.7, beard=.3, grey=.22, wear=SHIRT, legs=COTTON, trouser=BLACK_JEANS, feet='sandals',
                  cloth=dict(color=(.105, .048, .022), print=(.40, .27, .13), hem=.10), rubber=dict(color=(.05, .025, .015), bed=(.16, .10, .06)), face=dict(seed=21, mix=LOCAL, face=dict(corners_down=.3))),
    Walker_B=dict(sex='female', mix=WOMAN, tall=1.57, tone=(.34, .19, .115), beard=0, wear=SHIRT, sleeve='long', legs=DENIM, trouser=JEANS, feet='shoes',
                  cloth=dict(color=(.36, .33, .30), long=True, hem=.09), scarf=(.10, .17, .19), shoe=dict(color=(.42, .39, .35), sole=(.45, .43, .39)), face=dict(seed=5, female=1., mix=dict(asian=1), face=dict(happy=.2)), phone=True),
    Walker_C=dict(sex='female', mix=WOMAN, tall=1.60, tone=(.30, .165, .098), beard=0, wear=SHIRT, sleeve='long', legs=COTTON, trouser=KHAKI, feet='shoes',
                  cloth=dict(color=(.30, .10, .085), print=(.44, .24, .18), long=True, hem=.09), scarf=(.36, .27, .20), shoe=dict(color=(.05, .05, .055), sole=(.45, .43, .39)), face=dict(seed=8, female=1., mix=dict(asian=1), face=dict(surprise=.5)), phone=True),
    Walker_D=dict(sex='male', mix=YOUNG, tall=1.69, tone=(.225, .112, .062), beard=.25, wear=SHIRT, legs=COTTON, trouser=SHORTS, feet='sandals',
                  cloth=dict(color=(.030, .031, .035), hem=.11, fade=.35), rubber=dict(color=(.015, .015, .017), bed=(.05, .05, .052)), face=dict(seed=14, mix=LOCAL, face=dict(happy=.6))))
SMALL = dict(Trousers=1100, Top=1300, Collar=180, Head=1500, Eyes=70, Teeth=80, Tongue=30, HandL=420, HandR=420, FootL=300, FootR=300, SandalL=140, SandalR=140, ShoeL=220, ShoeR=220, Hijab=900)


def walker(name):
    """People on the pavement: they stand on one leg, look at a phone, film the convoy, cheer and walk."""
    root = empty(name)
    c = WALKERS[name]
    k = c['tall'] / 1.70
    down = {n: ((s * .245, .015, .865 * k), (s * .5, 1, 0), (0, -.22, -1), (-s, .1, 0)) for n, s in SIDE.items()}
    # the weight is on the right leg
    rest = dict(root=(-.028, 0, -.022), tilt=4, side=-6, twist=3, lean=2, nod=3, hands=down, curl={'L': 26, 'R': 22},
                feet={'L': ((.135, -.05, .085), (.25, -1, 0), (.30, -1, 0)), 'R': ((-.075, .02, .085), (-.05, -1, 0), (-.16, -1, 0))})
    p = Person(name, c['sex'], c['mix'], c['tall'], rest)
    p.face = Face(p, **c['face'])
    end = c['trouser'].get('end', .075)
    pants = trousers(p, c['legs'], ease=.030 if 'cargo' in c['trouser'] else .021, loose=.10, hem=end)
    shirt = top(p, c['wear'], c.get('sleeve', 'short'), collar='polo' if name == 'Walker_A' else None, over=[pants], hem=c['cloth']['hem'], ease=.036 if 'cargo' in c['trouser'] else .026, loose=.10)
    head(p)
    skin_ = next(q for q in p.done if q.name.startswith('Head'))
    if 'scarf' in c:
        hijab(p)
    else:
        hair(p, skin_)
    for s in 'LR':
        hands(p, s, .62 if c.get('sleeve') != 'long' else .05)
        if c['feet'] == 'sandals':
            feet(p, s, end + .05 if end > .1 else .16)
            sandals(p, s)
        else:
            shoes(p, s)
    look = dict(tone=c['tone'], old=c.get('old', .1), beard=c['beard'], grey=c.get('grey', 0.), hair=0. if 'scarf' in c else 1.)
    look |= {c['wear']: c['cloth'], c['legs']: c['trouser'], SHOE: c.get('shoe'), RUBBER: c.get('rubber'), SCARF: dict(color=c.get('scarf', (0, 0, 0)))}
    o = complete(p, name, look, SMALL, dict(Head=1.7, Eyes=1.7, HandL=1., HandR=1.), size=512)
    stiff = []
    if c.get('phone'):
        w, i1, i5 = (p.H[b + '.L'] for b in ('wrist', 'finger2-1', 'finger5-1'))
        along = Vector((i1 + i5) / 2 - w).normalized()
        across = Vector(i1 - i5).normalized()
        palm = along.cross(across) * -1
        if palm.x > 0:          # towards the body when the arm hangs
            palm = -palm
        m = Mesh()
        m.box(Vector(w) + along * .115 + palm * .030, (.074, .150, .009), 'Black plastic', Matrix((across, along, palm)).transposed())
        stiff.append((m.object('Phone', root), 'HandL'))
    up = lambda s, x, y, z: ((s * x, y, z * k), (s, .3, -.5), (s * .06, -.12, 1), (-s * .2, -1, 0))
    but = lambda **q: {**rest, **q, 'hands': {**down, **q.get('hands', {})}}
    rig(p, o, root, {**{'Walk_%d' % i: q for i, q in enumerate(walk(3, 2))},
                     'Shift': but(root=(.028, 0, -.022), tilt=-4, side=6, twist=-3, feet={'L': ((.075, .02, .085), (.05, -1, 0), (.16, -1, 0)), 'R': ((-.135, -.05, .085), (-.25, -1, 0), (-.30, -1, 0))}),
                     'Phone': but(lean=6, nod=22, hands={'L': ((.10, -.27, 1.10 * k), (1, .4, -.5), (-.45, -1, .55), (-.1, .7, 1))}, curl={'L': 34, 'R': 22}),
                     'Film': but(lean=-2, nod=-3, hands={'L': ((.13, -.36, 1.50 * k), (1, .2, -.7), (-.1, -.15, 1), (-.1, 1, 0)), 'R': ((-.02, -.33, 1.46 * k), (-1, .2, -.7), (.5, -.3, 1), (.2, 1, 0))}, curl={'L': 34, 'R': 34}),
                     'Cheer': but(lean=-3, nod=-6, shrug=26, reach=.93, curl={'L': 26 if c.get('phone') else 9, 'R': 12}, hands={'L': up(1, .32, -.12, 1.90), 'R': up(-1, .30, -.10, 1.92)}),
                     'Fist': but(lean=5, shrug=20, reach=.92, hands={'R': up(-1, .28, -.22, 1.68)}, curl={'L': 26, 'R': 90}, thumb={'R': 60})}, stiff)
    drop(p)
    return root


def hawker(name):
    root = empty(name)
    a = name == 'Hawker_A'
    # The left hand carries the tray from below, the right one holds something up: a bag on open fingers, a bottle in the fist.
    hands_ = {'L': ((.235, TRAY[0] + .11, TRAY[1] - .065 - .042), (1, .7, -.4), (-.35, -1, .06), (-.10, 0, 1)),
              'R': ((-.29, -.29, 1.36), (-1, .3, -.7), (.10, -.12, 1), (.25, -1, .05)) if a else ((-.27, -.27, 1.37), (-1, .3, -.7), (.25, -1, .35), (1, .3, 0))}
    flat = (0, -1, 0)

    rest = dict(root=(0, 0, -.015), lean=3, nod=3, hands=hands_, curl={'L': 12, 'R': 13 if a else 52}, thumb={'R': 40 if a else 34}, feet={k: ((SIDE[k] * .10, y, .085), flat, (SIDE[k] * t, -1, 0)) for k, y, t in (('L', .02, .12), ('R', -.03, .20))})
    p = Person(name, 'male', OLD if a else {**YOUNG, 'macrodetails/asian-male-old': .35, 'macrodetails/asian-male-young': .65, 'nose/nose-scale-horiz-incr': .5, 'chin/chin-width-incr' if False else 'head/head-round': .5}, 1.64 if a else 1.68, rest)
    p.face = Face(p, **FACES[name])
    pants = trousers(p, DENIM if a else COTTON, ease=.023, loose=.12)
    if a:
        shirt = top(p, POLO, 'short', collar='polo', over=[pants], hem=.06)
        vest = top(p, VEST, sleeveless=True, over=[pants, shirt], slit=.05, ease=.034, loose=.03, hem=.03, name='Vest', stiff=25, bend=3)
        worn = [shirt, vest]
    else:
        shirt = top(p, NYLON, 'long', collar='stand', over=[pants], hem=.05, ease=.026, loose=.09, stiff=16, bend=1.2)
        worn = [shirt]
    head(p)
    for s in 'LR':
        hands(p, s, .62 if a else .04)
        feet(p, s)
        sandals(p, s)
    cap(p)
    end, _ = band(p, worn, (.10, 0, 1.40), (-.20, 0, .86), .036)
    bag(p, end + Vector((-.030, -.02, -.05)), (.21, .070, .16), turn=-1.35, tilt=.1)
    if not a:
        scarf(p)
    hip, neck = p.J['upperleg01.L'][2], p.J['neck01'][2]
    look = dict(tone=(.215, .105, .058), old=.95, beard=.38, grey=.55) if a else dict(tone=(.19, .090, .048), old=.35, beard=.45)
    look.update({DENIM: JEANS, COTTON: BLACK_JEANS, RUBBER: dict(color=(.02, .10, .30), bed=(.42, .41, .37)) if a else dict(color=(.30, .02, .02), bed=(.38, .36, .32)),
                 POLO: dict(color=(.40, .36, .29), stripes=((.1, .3, (.045, .06, .15)), (.5, .62, (.28, .045, .035))), collar=(.045, .06, .15), hem=.06),
                 VEST: dict(color=(.25, .022, .018), gap=.05, hem=.03, yoke=(.018, .025, .07), pockets=((hip + .12, .05, .065), (neck - .17, .042, .045))),
                 NYLON: dict(color=(.060, .062, .030), long=True, hem=.05, pockets=((hip + .13, .062, .070), (neck - .16, .046, .050))),
                 CAP: dict(color=(.028, .032, .060), front=(.24, .22, .19)) if a else dict(color=(.045, .048, .050)),
                 BAG: dict(color=(.020, .020, .022)), SCARF: dict(color=(.32, .29, .24), worn=(.10, .02, .02))})
    o = complete(p, name, look, TRIS, FINE)
    # one hand stays at the tray, the other shows the goods: up, and out to a rider
    offer = {**hands_, 'R': ((-.24, -.48, 1.27), (-1, .3, -.7), (.05, -1, .45), (.35, .4, 1)) if a else ((-.24, -.48, 1.27), (-1, .3, -.7), (.15, -1, .30), (1, .2, 0))}
    rig(p, o, root, {**{'Walk_%d' % i: {**q, 'curl': rest['curl'], 'thumb': rest['thumb']} for i, q in enumerate(walk(3, 3, hands_))},
                     'Shift': dict(rest, root=(-.035, 0, -.022), tilt=4, side=-6), 'Offer': dict(rest, lean=9, hands=offer), 'Duck': dict(rest, root=(0, .05, -.10), lean=15, nod=-8)}, [((snacks if a else drinks)(root, p), 'HandR')])
    drop(p)
    pole(root)
    return root


def official():
    """Anonymous fictional official in the open roof: suit, tie, sunglasses, one arm up to wave. The forearm is its own
    part, so the game can swing it at the elbow. Only what looks out of the roof has detail."""
    root = empty('Passenger')
    spec = dict(lean=3, nod=-4, curl={'L': 20, 'R': 4}, hands={'R': ((-.46, -.17, 1.67), (-1, 0, -.5), (-.05, -.05, 1), (.1, -1, .05)), 'L': ((.30, -.24, 1.09), (1, .4, -.2), (-.3, -1, -.05), (0, 0, -1))},
                feet={'L': ((.12, 0, .085), (0, -1, 0), (.1, -1, 0)), 'R': ((-.12, 0, .085), (0, -1, 0), (-.1, -1, 0))})
    p = Person('Passenger', 'male', {**YOUNG, 'macrodetails/asian-male-old': .35, 'macrodetails/asian-male-young': .65, 'head/head-square': .3}, 1.74, spec)
    p.face = Face(p, **FACES['Passenger'])
    pants = trousers(p, COTTON)
    top(p, SUIT, 'long', collar='polo', over=[pants], hem=.10, ease=.024, loose=.045, stiff=22, bend=3)
    # The shirt collar lies closer to the neck than the jacket.
    c = get(p.done[-2].data)
    mid = c.mean(0)
    put(p.done[-2].data, (c - mid) * (.90, .90, 1) + mid + (0, 0, .004))
    head(p)
    hair(p, p.done[-2])
    for s in 'LR':
        hands(p, s, .06)
        a, d, l = p.arm(s)
        m = Mesh()
        m.lathe(Vector(a + d * (l - .012)), Vector(d), [(-.030, .036), (-.004, .038), (.010, .038), (.012, .036), (.006, .031)], 'Black plastic', 20)
        p.thing(m, 'Cuff' + s, BAG, 'lowerarm02.' + s)
    knot(p)
    dark = (.012, .014, .024)
    o = complete(p, 'Passenger', dict(tone=(.24, .125, .072), old=.35, beard=0, hair=1., grey=.05, brow=.2) | {
        BAG: dict(color=(.60, .60, .58)),
        SUIT: dict(color=dark, shirt=(.60, .60, .58), tie=(.20, .012, .016), long=True, hem=.10), COTTON: dict(BLACK_JEANS, color=dark), SCARF: dict(color=(.20, .012, .016), worn=(.34, .03, .03))},
        dict(TRIS, Trousers=300, Top=2600, Collar=420, Head=2600, HandL=700, HandR=900, Knot=120, CuffL=120, CuffR=120), dict(FINE, Head=2.0, Eyes=1., Trousers=.3))
    o.parent = root
    elbow, d = Vector(p.H['lowerarm01.R']), p.J['wrist.R'] - p.J['lowerarm01.R']
    d /= np.linalg.norm(d)
    along = (attr(o, 'rest') - p.J['lowerarm01.R']) @ d
    on = attr(o, 'rest')[:, 0] < p.J['upperarm01.R'][0] - .02
    m = Mesh()
    glasses(m, p)
    m.object('Glasses', root)
    drop(p)
    arm = empty('WaveArm', elbow, root)
    f = link(bpy.data.objects.new('Forearm', o.data.copy()))
    # Both parts keep a little of the elbow, so it stays closed when it bends.
    trim(o, lambda i: not (on[i] and along[i] > .050))
    trim(f, lambda i: on[i] and along[i] > -.050)
    f.data.transform(Matrix.Translation(-elbow))
    f.parent = arm
    return root


def hair(p, o):
    """Lifts the skin above the hairline: short hair, combed to one side."""
    crown, front, back, half = skull(p)
    r = attr(o, 'rest').astype(float)
    t = np.clip((r[:, 1] - front) / (back - front) * 2.2 - .55, 0, 1)
    low = crown - (.050 + .135 * t * t * (3 - 2 * t))
    ear = (abs(r[:, 0]) > half + .001) & (r[:, 2] < crown - .075)
    k = ramp(r[:, 2] - low, -.004, .046) ** .8 * ~ear
    high = ramp(r[:, 2], crown - .10, crown - .02)
    thick = (.007 + .013 * high + .005 * high * ramp(-r[:, 0], -.05, .05)) * (.86 + .28 * noise(r, (.018, .05, .03), 61, 2))
    n = np.empty(len(r) * 3, 'f')
    o.data.vertices.foreach_get('normal', n)
    put(o.data, get(o.data) + n.reshape(-1, 3) * (k * thick)[:, None])


def knot(p):
    """The knot of the tie, between the points of the collar."""
    top_ = next(q for q in p.done if q.name.startswith('Top'))
    r, c = attr(top_, 'rest'), get(top_.data)
    i = int(np.argmin(abs(r[:, 0]) * 2 + abs(r[:, 2] - (p.J['neck01'][2] - .004)) + (r[:, 1] > p.J['neck01'][1]) * 9))
    q = Vector(c[i])
    m = Mesh()
    rows = [[q + Vector((w * math.cos(a), -.004 + .011 * math.sin(a) - .10 * (h - .012), h)) for a in (2 * math.pi * k / 14 for k in range(14))] for h, w in ((.026, .013), (.024, .019), (.010, .017), (-.010, .012), (-.018, .010))]
    m.grid(rows, 'Black plastic', close=True, flip=True)
    m.face(rows[0], 'Black plastic')
    p.thing(m, 'Knot', SCARF)


def glasses(m, p):
    """Dark sunglasses keep the character anonymous."""
    j, R = p.bones['head'][1], Matrix([list(r) for r in p.R['head']])
    place = lambda q: Vector(p.H['head']) + R @ (Vector(q) - Vector(j))
    crown, front, back, half = skull(p)
    e = [q for q, _ in eyes_at(p)]
    skin_ = p.face.rest if p.face else p.rest[:13380]
    z, x0 = (e[0][2] + e[1][2]) / 2 - .003, abs(e[0][0])
    y = min(q[1] for q in skin_ if abs(abs(q[0]) - x0) < .02 and abs(q[2] - z) < .024) - .006
    for s in (-1, 1):
        def at(k, a, lift=0.):
            u, w = math.cos(a), math.sin(a)
            u, w = math.copysign(abs(u) ** .75, u), math.copysign(abs(w) ** .75, w)
            x = x0 + .002 + .029 * k * u
            return place((s * x, y + 5.5 * max(0, x - .030) ** 2 - lift, z + .0215 * k * w * (1 - .12 * (w < 0) * abs(u))))
        rows = [[at(k, 2 * math.pi * i / 28, .002 * (1 - k * k)) for i in range(28)] for k in (.02, .5, .85, 1)]
        m.grid(rows, 'Visor', close=True, flip=s < 0)
        m.grid(rows, 'Visor', close=True, flip=s > 0)
        rim = [at(1.02, 2 * math.pi * i / 28) for i in range(28)]
        m.tube([*rim, rim[0], rim[1]], .0019, 'Black plastic', 6, caps=False)
        m.tube([at(1.02, .35), place((s * (half + .004), y + .034, z + .008)), place((s * (half + .006), y + .085, z + .006))], .0022, 'Black plastic', 6)
    m.tube([place((-.0085, y + .001, z + .006)), place((0, y - .003, z + .009)), place((.0085, y + .001, z + .006))], .0020, 'Black plastic', 6)


def scarf(p):
    """A cotton towel around the neck, against the sweat."""
    top_ = np.concatenate([get(q.data) for q in p.done if q.name.startswith(('Top', 'Collar', 'Head'))])
    z0 = p.H['neck01'][2]
    c = Vector((0, p.H['neck01'][1] + .006, 0))
    m = Mesh()
    rows = []
    n = 40
    for i in range(n + 1):
        a = -2.55 + 5.10 * i / n + math.pi           # open in front
        d = Vector((math.sin(a), -math.cos(a), 0))
        near = top_[(abs(top_[:, 2] - z0 - .02) < .05)]
        rel = near - np.array(c)
        k = rel[:, 0] * d.x + rel[:, 1] * d.y
        side = abs(rel[:, 0] * d.y - rel[:, 1] * d.x)
        r = min(.115, float(k[side < .02].max()) if (side < .02).any() else .08) + .012
        front = .5 - .5 * math.cos(a)
        z = z0 + .030 - .050 * (1 - front) + .004 * math.sin(i * 1.7)
        w = .020 + .005 * math.sin(i * .9)
        rows.append([c + d * (r + w * .75 * math.cos(b)) + Vector((0, 0, z + w * 1.5 * math.sin(b))) * 1 for b in (2 * math.pi * k / 10 for k in range(10))])
    # the two ends hang down on the chest
    for s, r0, back in ((1, rows[-1], False), (-1, rows[0], True)):
        mid = sum(r0, Vector()) / 10
        tail = []
        for j in range(1, 9):
            t = j / 8
            y = mid.y - .035 * math.sin(math.pi * min(1, t * .8)) - .025 * t
            q = Vector((mid.x + (.012 if mid.x > 0 else -.012) * t, y, mid.z - .24 * t))
            f = 1 - .72 * min(1, t * 2)
            tail.append([q + Vector((.036 * math.cos(b), .018 * f * math.sin(b) - .004 * math.cos(3 * b + j), 0)) for b in (2 * math.pi * k / 10 + (0 if mid.x > 0 else math.pi) for k in range(10))])
        rows = rows + tail if not back else tail[::-1] + rows
    m.grid(rows, 'Black plastic', close=True)
    m.face(rows[0][::-1], 'Black plastic')
    m.face(rows[-1], 'Black plastic')
    p.thing(m, 'Scarf', SCARF)


def helmet(m, p, color, visor='Visor Clear', stripe=None):
    """Open helmet as most riders wear: shell, rubber edge, liner, hinged visor, strap under the chin."""
    crown, front, back, half = skull(p)
    brow, lips = brow_at(p)[2], lips_at(p)[2]
    j = p.bones['head'][1]
    R = Matrix([list(r) for r in p.R['head']])
    place = lambda q: Vector(p.H['head']) + R @ (Vector(q) - Vector(j))
    c = Vector((0, (front + back) / 2 + .004, brow - .004))
    rx, ry, rz = half + .034, (back - front) / 2 + .030, crown - c.z + .030
    smooth = lambda t: max(0, min(1, t)) ** 2 * (3 - 2 * max(0, min(1, t)))
    n, k = 56, 18

    def shell(a, th, g=1.):
        s, z = math.sin(th), math.cos(th)
        flare = .012 * smooth((th - 1.7) / .7) * (1 + .6 * math.cos(a) * -1)
        low = 1.10 if z < 0 else 1
        return c + Vector(((rx * g + flare) * s * math.sin(a), -(ry * g + flare) * s * math.cos(a), rz * g * z * low))

    def edge(a):
        a = abs((a + math.pi) % (2 * math.pi) - math.pi)
        return 1.30 + .98 * smooth((a - .98) / .36) - .16 * smooth((a - 1.9) / 1.0)
    rows = [[place(shell(2 * math.pi * i / n, edge(2 * math.pi * i / n) * r / k)) for i in range(n)] for r in range(k + 1)]
    m.grid(rows, (lambda r, i: stripe if min(i, n - 1 - i) < 2 or 26 <= i <= 29 else color) if stripe else color, close=True, flip=True)
    m.grid([[place(shell(2 * math.pi * i / n, edge(2 * math.pi * i / n) * r / k, .90)) for i in range(n)] for r in range(6, k + 1, 3)], 'Black plastic', close=True)
    m.grid([rows[-1], [place(shell(2 * math.pi * i / n, edge(2 * math.pi * i / n), .90)) for i in range(n)]], 'Black plastic', close=True, flip=True)
    rim = [place(shell(2 * math.pi * i / n, edge(2 * math.pi * i / n) + .01, 1.005)) for i in range(n)]
    m.tube([*rim, rim[0], rim[1]], .0042, 'Black plastic', 6, caps=False)
    # vents on the brow and at the back
    for x in (-.032, .032):
        q = shell(x / rx, .72, 1.012)
        m.box(place(q), (.026, .030, .010), 'Black plastic', R @ Matrix.Rotation(.80, 3, 'X'))
    if visor:
        vr = []
        for r in range(9):
            t = r / 8
            row = []
            for i in range(25):
                a = -1.42 + 2.84 * i / 24
                th = 1.16 + (1.02 - .30 * smooth((abs(a) - .8) / .62)) * t
                row.append(place(shell(a, th, 1.05 + .035 * math.cos(a) * t)))
            vr.append(row)
        m.grid(vr, visor, flip=True)
        m.tube(vr[-1], .0022, 'Black plastic', 5)
        m.tube(vr[0], .0035, 'Black plastic', 5)
        for s in (-1, 1):
            q = shell(s * 1.45, 1.42, 1.055)
            axis = R @ Vector((s, 0, 0))
            m.lathe(place(q), axis, [(-.010, .024), (.002, .024), (.006, .019), (.007, 0)], 'Black plastic', 14)
            m.lathe(place(q) + axis * .007, axis, [(0, .007), (.002, .006), (.002, 0)], 'Chrome', 10)
    # strap
    chin = Vector((0, front + .055, lips - .062))
    for s in (-1, 1):
        a = shell(s * 1.62, 2.05, .93)
        m.tube([place(a), place(a.lerp(chin, .55) + Vector((s * .014, 0, -.004))), place(chin)], .0055, 'Black plastic', 6)


RIDERS = dict(
    Rider_A=dict(sex='male', mix=YOUNG, tall=1.70, tone=(.23, .115, .064), beard=.45, wear=NYLON, sleeve='long', legs=DENIM, gloves=True, helm='Helmet Green', stripe='Helmet White', trouser=JEANS,
                 cloth=dict(color=(.012, .115, .040), yoke=(.012, .012, .014), cuff=(.012, .012, .014), flash=(.55, .56, .56), long=True, hem=.02), shoe=dict(color=(.022, .022, .025), sole=(.42, .41, .38))),
    Rider_B=dict(sex='female', mix=WOMAN, tall=1.60, tone=(.32, .175, .105), beard=0, wear=SHIRT, sleeve='long', legs=COTTON, gloves=False, helm='Helmet White', stripe=None, trouser=KHAKI,
                 cloth=dict(color=(.16, .020, .034), print=(.42, .27, .12), long=True, hem=.10), shoe=dict(color=(.42, .39, .35), sole=(.45, .43, .39))),
    Rider_C=dict(sex='male', mix={**YOUNG, 'head/head-square': .6, 'nose/nose-scale-horiz-incr': .4}, tall=1.72, tone=(.26, .135, .076), beard=.7, wear=POLO, sleeve='short', legs=COTTON, gloves=False, helm='Helmet Black', stripe=None, trouser=BLACK_JEANS,
                 cloth=dict(color=(.028, .070, .19), stripes=((.05, .16, (.50, .48, .43)),), pitch=.16, collar=(.014, .022, .055), hem=.05), shoe=dict(color=(.48, .46, .42), sole=(.50, .49, .45))),
    Escort=dict(sex='male', mix=YOUNG, tall=1.74, tone=(.25, .128, .072), beard=.2, wear=NYLON, sleeve='long', legs=COTTON, gloves=True, helm='Helmet White', stripe='Helmet Blue', trouser=dict(BLACK_JEANS, color=(.012, .013, .018)),
                cloth=dict(color=(.014, .016, .024), yoke=(.030, .032, .038), cuff=(.03, .03, .035), flash=(.52, .54, .55), long=True, hem=.02), shoe=dict(color=(.012, .012, .013), sole=(.020, .020, .020)), boots=True),
)


def gestures(spec):
    """What the riders in the queue do while they wait, from the pose in which they sit."""
    up = lambda s, x, y, z: ((s * x, y, z), (s, .4, -.6), (s * .05, -.15, 1), (-s * .3, -1, 0))
    free = lambda s: ((s * .20, -.06, .86), (s, .5, 0), (-s * .25, -1, -.25), (0, 0, -1))
    def but(**k):
        q = {**spec, **{a: b for a, b in k.items() if a != 'hands'}}
        q['hands'] = {**spec['hands'], **k.get('hands', {})}
        return q
    return dict(
        Cheer=but(lean=-2, nod=-8, shrug=26, reach=.93, curl={'L': 9, 'R': 14}, hands={'L': up(1, .40, -.08, 1.90), 'R': up(-1, .37, -.04, 1.92)}),
        Fist=but(lean=8, nod=2, shrug=22, reach=.92, curl={**spec['curl'], 'R': 92}, thumb={'R': 62}, hands={'R': up(-1, .30, -.20, 1.72)}),
        FistDown=but(lean=10, nod=4, shrug=10, curl={**spec['curl'], 'R': 92}, thumb={'R': 62}, hands={'R': up(-1, .33, -.30, 1.52)}),
        Point=but(lean=6, reach=.97, curl={**spec['curl'], 'R': 26}, hands={'R': ((-.26, -.62, 1.44), (-1, .2, -.7), (.05, -1, .08), (.2, 0, -1))}),
        Wipe=but(lean=8, nod=18, hands={'L': ((.10, -.27, 1.40), (1, -.1, -.5), (-.55, .10, .8), (0, 1, .2))}),
        Rest=but(lean=0, nod=0, curl={'L': 16, 'R': 16}, hands={'L': free(1), 'R': free(-1)}),
        Slump=but(lean=17, nod=16),
        Stretch=but(lean=-7, nod=-10, curl={'L': 16, 'R': 16}, hands={'L': free(1), 'R': free(-1)}))


def rider(name, root, spec):
    """Dresses the rider of a motorbike in this pose."""
    c = RIDERS[name]
    p = Person(name, c['sex'], c['mix'], c['tall'], spec)
    p.face = Face(p, **FACES[name])
    dressed(p, c)
    look = {'tone': c['tone'], 'beard': c['beard'], c['wear']: c['cloth'], c['legs']: c['trouser'], SHOE: c['shoe'], GLOVE: dict(color=(.015, .015, .017))}
    o = complete(p, name, look, TRIS, dict(FINE, Head=1.35))
    m = Mesh()
    helmet(m, p, c['helm'], 'Visor' if name == 'Escort' else 'Visor Clear', c['stripe'])
    h = m.object('Helmet', root)
    if name == 'Escort':        # has both hands full
        o.parent = root
    else:
        rig(p, o, root, gestures(spec), [(h, 'Head')])
    drop(p)
    return p, o


def dressed(p, c):
    pants = trousers(p, c['legs'], loose=.08)
    top(p, c['wear'], c['sleeve'], collar={NYLON: 'stand', SHIRT: 'polo', POLO: 'polo'}[c['wear']], over=[pants], hem=c['cloth']['hem'],
        ease=.028 if c['wear'] == NYLON else .020, loose=.08, stiff=16 if c['wear'] == NYLON else 11, bend=1.2 if c['wear'] == NYLON else .35)
    head(p)
    for s in 'LR':
        hands(p, s, .62 if c['sleeve'] == 'short' else .10, GLOVE if c['gloves'] else SKIN, .0035 if c['gloves'] else 0)
        shoes(p, s, c.get('boots', False))
