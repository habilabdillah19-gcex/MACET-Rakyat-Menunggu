"""Street life at the far kerb: a warung under a tarpaulin, a bench, laundry on a line, pots, jerrycans.
Everything stands well behind the convoy lane, where the player looks."""
import math
from mathutils import Matrix, Vector

SHIRTS = ('Cloth White', 'Cloth Blue', 'Cloth Batik', 'Cloth Orange', 'Cloth Green', 'Cloth Maroon', 'Cloth Grey', 'Cloth Khaki')

BEHIND = Vector((0, .003, .003))


class Corner:
    """Places things on the pavement: a along the kerb, b away from the road, z above the paving, in metres."""

    def __init__(self, city, x, y, degrees):
        self.m, self.dice, self.skirt = city['fur'], city['dice'], city['skirt']
        self.lines = city['wires']
        self.write, self.angle = city['text'], math.radians(degrees)
        self.turn = Matrix.Rotation(math.radians(degrees), 3, 'Z')
        self.at = Vector((x, y, .165))

    def p(self, a, b, z=0.):
        return self.at + self.turn @ Vector((a, b, 0)) + Vector((0, 0, z))

    def box(self, a, b, z, size, material):
        self.m.box(self.p(a, b, z), size, material, self.turn)

    def rod(self, a, b, r, material='Wood pole'):
        self.m.tube([self.p(*a), self.p(*b)], r, material, 6)

    def cloth(self, spot, across, down, material):
        """A sheet seen from both sides. spot(s, t) gives its points for s and t from 0 to 1."""
        for flip in (False, True):      # a hair apart, or the two sides would melt into one
            rows = [[tuple(spot(i / across, k / down) + BEHIND * flip) for k in range(down + 1)] for i in range(across + 1)]
            self.m.grid(rows, material, uv=lambda i, k: (i * .3, k * .3), flip=flip)

    def shade(self, a0, a1, b0, b1):
        p, q = self.p(a0, b0), self.p(a1, b0)
        z = self.at.z + .02
        self.skirt((p.x, p.y), (q.x, q.y), (self.p(a0, b1) - p).xy.normalized(), b1 - b0, .55, z)


def bench(c, a, b, wide=1.5):
    c.box(a, b, .44, (wide, .30, .04), 'Wood pole')
    for k in (-1, 1):
        for q in (-.1, .1):
            c.rod((a + k * (wide / 2 - .12), b + q, 0), (a + k * (wide / 2 - .16), b + q * .7, .43), .02)
    c.shade(a - wide / 2, a + wide / 2, b - .2, b + .25)


def warung(c, roof, banner, words):
    """Four bamboo poles, a sagging tarpaulin with a banner in front, a table full of jars and a bench."""
    wide, deep, front, back = 3.4, 2.1, 2.45, 2.05
    for a in (-wide / 2, wide / 2):
        c.rod((a, -deep / 2, 0), (a, -deep / 2, front), .028)
        c.rod((a, deep / 2, 0), (a, deep / 2, back), .028)
        # guy ropes
        c.lines.tube([c.p(a, -deep / 2, front), c.p(a * 1.28, -deep / 2 - .5, .02)], .008, 'Cable', 3, False)
    sag = lambda s, t: .16 * math.sin(math.pi * s) * math.sin(math.pi * t) + .03 * math.sin(s * 17 + t * 5)
    c.cloth(lambda s, t: c.p((s - .5) * (wide + .3), (t - .5) * (deep + .4), front + (back - front) * t - sag(s, t)), 12, 6, roof)
    ripple = lambda s: .05 * math.sin(s * 21) + .03 * math.sin(s * 8 + 1)
    c.cloth(lambda s, t: c.p((s - .5) * wide, -deep / 2 - .1 + ripple(s) * t, front - .06 - t * .42), 24, 2, banner)
    c.cloth(lambda s, t: c.p((s - .5) * wide, deep / 2 + ripple(s) * t * 2, back - .05 - t * 1.5), 20, 3, roof)
    at = c.p(0, -deep / 2 - .19, front - .27)
    c.write(words, tuple(at), .27, 'Paint White' if banner != 'Cloth White' else 'Cloth Maroon', (math.pi / 2, 0, c.angle))
    # table with an oilcloth, jars, tins and a kettle
    c.box(0, -.35, .74, (2.5, .7, .04), 'Wood pole')
    c.cloth(lambda s, t: c.p((s - .5) * 2.52, -.71 + .02 * math.sin(s * 30) * t, .765 - t * .34), 20, 1, 'Cloth Orange')
    for a in (-1.15, 1.15):
        for b in (-.62, -.08):
            c.rod((a, b, 0), (a, b, .73), .025)
    for i in range(7):
        a, r = -1.05 + i * .33, c.dice.uniform(.065, .09)
        jar = c.p(a, -.35 + c.dice.uniform(-.1, .15), .76)
        c.m.lathe(jar, (0, 0, 1), [(0, 0), (0, r), (.2, r), (.23, r * .75)], 'Bottle', 10)
        c.m.lathe(jar, (0, 0, 1), [(.01, 0), (.01, r * .9), (c.dice.uniform(.08, .17), r * .9), (.17, 0)], c.dice.choice(('Paint Beige', 'Cloth Batik', 'Cloth Khaki')), 8)
        c.m.lathe(jar, (0, 0, 1), [(.225, r * .8), (.26, r * .8), (.26, 0)], c.dice.choice(('Paint Red', 'Awning blue', 'Paint White')), 10)
    # sachets hang from the front beam in strips
    c.rod((-wide / 2, -deep / 2 + .1, 2.2), (wide / 2, -deep / 2 + .1, 2.2), .015)
    for i in range(11):
        a = -1.45 + i * .29
        colour = c.dice.choice(('Paint Red', 'Awning blue', 'Cloth Green', 'Cloth Orange', 'Paint White', 'Cloth Maroon'))
        n = c.dice.randint(4, 7)
        for k in range(n):
            c.box(a, -deep / 2 + .1 + .01 * math.sin(k + i), 2.13 - k * .105, (.085, .012, .095), colour)
    # a tin of crackers and a gas bottle under the table
    c.m.lathe(c.p(1.0, .35, 0), (0, 0, 1), [(0, 0), (0, .17), (.4, .17), (.42, .14), (.42, 0)], 'Paint Beige', 14)
    c.m.lathe(c.p(.5, .3, 0), (0, 0, 1), [(0, 0), (0, .12), (.05, .15), (.22, .15), (.29, .09), (.33, .09), (.33, 0)], 'Cloth Green', 12)
    bench(c, -.1, -1.35, 2.2)
    c.shade(-1.7, 1.7, -1.0, 1.0)


def laundry(c, long=4.2):
    """A sagging line between two bamboo poles with shirts, trousers and a sarong."""
    for a in (-long / 2, long / 2):
        c.rod((a, 0, 0), (a * 1.02, 0, 2.15), .03)
    hang = lambda a: 2.05 - .16 * (1 - (2 * a / long) ** 2)
    c.lines.tube([c.p(a, 0, hang(a)) for a in (long * (i / 8 - .5) for i in range(9))], .008, 'Cable', 3, False)
    a = -long / 2 + .3
    while a < long / 2 - .55:
        colour = c.dice.choice(SHIRTS)
        kind = c.dice.choice(('shirt', 'shirt', 'sarong', 'trousers'))
        wide, tall = {'shirt': (.52, .68), 'sarong': (.75, .95), 'trousers': (.36, .95)}[kind]
        sway = c.dice.uniform(-.06, .1)
        wave = lambda s, t, k=c.dice.uniform(0, 6): (.035 * math.sin(s * 11 + k) + sway) * t
        body = lambda s, t, a=a: c.p(a + s * wide, wave(s, t), hang(a + s * wide) - t * tall)
        if kind == 'trousers':
            for leg in (0, .55):
                c.cloth(lambda s, t: body(leg + s * .45 if t > .3 else leg * .9 + s * .5, t), 3, 5, colour)
        else:
            c.cloth(body, 6, 5, colour)
        if kind == 'shirt':     # sleeves droop at both sides
            for side in (0, 1):
                e = 1 if side else -1
                c.cloth(lambda s, t: c.p(a + side * wide + e * s * .17, wave(side, t * .4), hang(a + side * wide) - .02 - s * .16 - t * .22), 2, 2, colour)
        a += wide + c.dice.uniform(.24, .34) + (.1 if kind == 'shirt' else 0)
    c.shade(-long / 2, long / 2, -.2, .3)


def oddments(c):
    """Pots with plants, jerrycans, a stack of crates and a broom that leans on it."""
    for i in range(4):
        a, r = i * .48 + c.dice.uniform(-.05, .05), c.dice.uniform(.13, .19)
        c.m.lathe(c.p(a, 0), (0, 0, 1), [(0, 0), (0, r * .75), (r * 1.7, r), (r * 1.7, r * .85), (r * 1.55, 0)], c.dice.choice(('Roof tile', 'Paint Beige', 'Ochre wall')), 12)
        for k in range(11):     # long leaves that bend over
            t, h, out = c.dice.uniform(0, 6.3), c.dice.uniform(.35, .75), c.dice.uniform(.12, .32)
            way, over = Vector((math.cos(t), math.sin(t), 0)), Vector((-math.sin(t), math.cos(t), 0)) * .022
            foot = c.p(a, 0, r * 1.5)
            row = [foot + way * out * s * s + Vector((0, 0, h * (s - .35 * s * s))) for s in (0, .4, .75, 1)]
            for flip in (False, True):
                c.m.grid([[tuple(q - over * w + BEHIND * flip) for q, w in zip(row, (1, 1.3, .9, .1))], [tuple(q + over * w + BEHIND * flip) for q, w in zip(row, (1, 1.3, .9, .1))]], 'Hedge', uv=lambda i, k: (i * .1, k * .2), flip=flip)
    for i, colour in enumerate(('Awning blue', 'Paint White', 'Awning blue')):
        c.box(2.15 + i * .3, .1 * (i % 2), .19, (.2, .3, .38), colour)
        c.box(2.15 + i * .3, .1 * (i % 2), .41, (.05, .16, .04), colour)
    for i in range(3):
        c.box(-.75 + .02 * i, .05, .14 + .27 * i, (.5, .36, .25), ('Paint Red', 'Awning blue', 'Cloth Orange')[i])
    c.rod((-1.15, -.05, .02), (-1.02, .1, 1.35), .012)
    c.shade(-1.05, 3.0, -.3, .35)



def kerb(city):
    """Where the pavement starts, and where the street ahead leaves it to the left and to the right."""
    return city['f1'], city['edge'](city['f1']), city['right'](city['f1'])


def taken(city, x):
    """No tree grows through a warung."""
    f1, left, right = kerb(city)
    return min(abs(x - left + 17.2), abs(x - right - 7.4)) < 4


def build(city):
    f1, left, right = kerb(city)
    warung(Corner(city, left - 17.2, f1 + 4.9, 3), 'Awning blue', 'Cloth Orange', 'NASI UDUK')
    laundry(Corner(city, left - 6.0, f1 + 5.0, -4))
    oddments(Corner(city, left - 5.2, f1 + 3.6, 0))
    warung(Corner(city, right + 7.4, f1 + 4.9, -4), 'Awning', 'Cloth White', 'KOPI  MIE REBUS')
    laundry(Corner(city, right + 17.6, f1 + 5.0, 6), 5.0)
    oddments(Corner(city, right + 3.2, f1 + 4.2, -8))
