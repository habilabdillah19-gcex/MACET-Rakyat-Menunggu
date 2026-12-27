"""Street life at the far kerb: laundry on a line, pots, jerrycans.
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


def build(city):
    f1, left, right = kerb(city)
    laundry(Corner(city, left - 6.0, f1 + 5.0, -4))
    oddments(Corner(city, left - 5.2, f1 + 3.6, 0))
    laundry(Corner(city, right + 17.6, f1 + 5.0, 6), 5.0)
    oddments(Corner(city, right + 3.2, f1 + 4.2, -8))
