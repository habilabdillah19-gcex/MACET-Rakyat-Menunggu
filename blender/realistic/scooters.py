"""Scooters that are common in Jakarta, by their real measurements: Honda PCX 160, Honda Vario 160, Honda Scoopy, Yamaha NMAX 155,
and the BMW K 1600 B of the escort. The shapes are our own, made after what each one is known for. No badges or names.
The front faces -Y. All grips are in the same place, so one riding pose fits every scooter."""
from common import *
from build_vehicles import Skin, tyre

B = 'Black plastic'
# axles: y of the front and the rear one. tyres: radius and half width, front and rear.
# apron, from the floor to the bars: height, y in the middle, y halfway, y at the edge, half width.
# tail and seat: y, height of the middle, half width, up, down.
KINDS = {
    'pcx': dict(axles=(-.70, .613), tyres=((.255, .055), (.256, .065)), maxi=True, paint='Paint Red',
                apron=[(.33, -.47, -.47, -.42, .13), (.44, -.47, -.48, -.42, .185), (.545, -.50, -.53, -.43, .215), (.585, -.70, -.63, -.44, .226), (.64, -.80, -.70, -.46, .232), (.71, -.83, -.73, -.48, .232), (.79, -.79, -.71, -.49, .218), (.87, -.71, -.65, -.49, .19), (.94, -.62, -.58, -.48, .155), (.985, -.55, -.53, -.47, .12)],
                tail=[(-.46, .50, .12, .17, .18), (-.25, .46, .125, .13, .15), (.0, .47, .135, .14, .16), (.16, .55, .165, .15, .22), (.40, .61, .192, .12, .20), (.66, .67, .185, .11, .15), (.90, .745, .135, .08, .09), (1.06, .80, .06, .04, .04)],
                seat=[(-.03, .69, .06, .05, .03), (.06, .715, .125, .055, .05), (.26, .725, .165, .055, .05), (.42, .74, .170, .07, .05), (.52, .79, .160, .075, .06), (.76, .83, .135, .06, .06), (.90, .84, .08, .035, .03)], screen=(.20, .20)),
    'nmax': dict(axles=(-.72, .62), tyres=((.242, .055), (.256, .065)), maxi=True, paint='Paint Grey',
                 apron=[(.33, -.48, -.47, -.42, .13), (.45, -.48, -.49, -.42, .19), (.55, -.52, -.55, -.42, .235), (.60, -.76, -.66, -.43, .245), (.66, -.86, -.71, -.44, .240), (.74, -.85, -.72, -.46, .232), (.83, -.77, -.68, -.47, .215), (.91, -.69, -.63, -.48, .185), (.98, -.61, -.57, -.47, .150), (1.02, -.55, -.52, -.46, .12)],
                 tail=[(-.46, .50, .13, .18, .18), (-.25, .46, .13, .15, .15), (.0, .48, .14, .15, .16), (.16, .55, .175, .15, .22), (.38, .60, .20, .13, .19), (.62, .67, .19, .11, .14), (.86, .77, .13, .08, .08), (1.02, .85, .05, .035, .035)],
                 seat=[(-.03, .70, .06, .05, .03), (.06, .72, .13, .055, .05), (.26, .73, .17, .055, .05), (.42, .745, .172, .075, .05), (.52, .81, .155, .075, .06), (.76, .86, .125, .055, .06), (.90, .875, .07, .03, .03)], screen=(.19, .25)),
    'vario': dict(axles=(-.67, .607), tyres=((.258, .050), (.262, .060)), maxi=False, paint='Paint Black',
                  apron=[(.32, -.45, -.44, -.40, .13), (.42, -.47, -.45, -.40, .180), (.53, -.52, -.49, -.40, .225), (.62, -.61, -.55, -.41, .240), (.71, -.69, -.60, -.42, .226), (.79, -.71, -.62, -.44, .200), (.86, -.65, -.59, -.45, .165), (.92, -.57, -.54, -.45, .120), (.955, -.52, -.50, -.45, .08)],
                  tail=[(.02, .50, .12, .17, .17), (.12, .53, .155, .17, .19), (.34, .57, .18, .15, .17), (.58, .65, .17, .12, .12), (.82, .755, .115, .075, .07), (.98, .82, .045, .035, .03)],
                  seat=[(-.03, .70, .06, .05, .03), (.05, .725, .12, .055, .05), (.24, .735, .155, .055, .05), (.42, .75, .16, .06, .05), (.54, .795, .15, .065, .06), (.76, .845, .11, .05, .05), (.88, .86, .06, .03, .03)], screen=None),
    'scoopy': dict(axles=(-.655, .596), tyres=((.242, .050), (.252, .055)), maxi=False, paint='Paint Beige',
                   apron=[(.30, -.45, -.44, -.40, .14), (.40, -.48, -.46, -.40, .185), (.52, -.53, -.50, -.41, .205), (.64, -.555, -.52, -.42, .195), (.76, -.555, -.525, -.43, .165), (.86, -.54, -.515, -.44, .125), (.93, -.52, -.50, -.45, .085)],
                   tail=[(.02, .50, .12, .17, .17), (.12, .53, .165, .17, .20), (.34, .56, .20, .15, .19), (.58, .61, .195, .13, .15), (.82, .69, .145, .095, .11), (.96, .74, .075, .05, .06), (1.0, .75, .03, .02, .02)],
                   seat=[(-.03, .69, .06, .05, .03), (.05, .715, .125, .055, .05), (.24, .725, .165, .055, .05), (.44, .735, .165, .06, .05), (.66, .76, .15, .065, .06), (.82, .775, .11, .05, .05), (.90, .78, .06, .03, .03)], screen=None),
}


def between(rows, steps):
    """A smooth curve through rows of numbers."""
    out = []
    for i in range(len(rows) - 1):
        a, b, c, d = rows[max(0, i - 1)], rows[i], rows[i + 1], rows[min(len(rows) - 1, i + 2)]
        for k in range(steps):
            t = k / steps
            out.append(tuple(q + .5 * t * (r - p + t * (2 * p - 5 * q + 4 * r - s + t * (3 * (q - r) + s - p))) for p, q, r, s in zip(a, b, c, d)))
    return out + [rows[-1]]


def loft(m, st, mat, n=22, e=2.5, steps=2, x=0):
    rows = []
    for y, z, w, up, down in between(st, steps):
        rows.append([Vector((x + w * math.copysign(abs(math.cos(a)) ** (2 / e), math.cos(a)), y, z + (up if math.sin(a) > 0 else down) * math.copysign(abs(math.sin(a)) ** (2 / e), math.sin(a)))) for a in (2 * math.pi * k / n for k in range(n))])
    m.grid(rows, mat, close=True, flip=True)
    m.face(rows[0], mat if not callable(mat) else B, smooth=True)
    m.face(rows[-1][::-1], mat if not callable(mat) else B, smooth=True)


def apron(m, levels, paint):
    rows, inner = [], []
    for z, yc, ym, ye, w in between(levels, 2):
        half = between([(0, yc), (w * .55, ym), (w * .93, (ym * .45 + ye * .55)), (w, ye)], 3)
        line = [Vector((-x, y, z)) for x, y in reversed(half[1:])] + [Vector((x, y, z)) for x, y in half]
        rows.append(line)
        inner.append([Vector((p.x * .90, max(p.y + .02, ye + .015 - .03 * (1 - abs(p.x) / w)), z)) for p in line])
    m.grid(rows, paint)
    m.grid(inner, B, flip=True)
    for k in (0, -1):
        m.grid([[r[k] for r in rows], [r[k] for r in inner]], paint, flip=k != 0)
    m.grid([rows[-1], inner[-1]], B)
    m.grid([rows[0], inner[0]], B, flip=True)


def wheel(m, y, r, w, disc=True):
    tyre(m, (0, y, r), (1, 0, 0), r, w)
    m.lathe((0, y, r), (1, 0, 0), [(-w * .85, r * .71), (-w * .6, r * .655), (w * .6, r * .655), (w * .85, r * .71)], 'Alloy', 30)
    for k in range(5):
        for d in (-.16, .16):
            a, b = 2 * math.pi * k / 5 + d * .8, 2 * math.pi * k / 5 + d * 1.5
            m.tube([Vector((0, y + r * .12 * math.cos(a), r + r * .12 * math.sin(a))), Vector((0, y + r * .67 * math.cos(b), r + r * .67 * math.sin(b)))], [.016, .010], 'Dark steel', 5, False)
    m.lathe((0, y, r), (1, 0, 0), [(-w - .015, .032), (w + .015, .032), (w + .015, 0)], 'Dark steel', 12)
    if disc:
        m.lathe((w * .75, y, r), (1, 0, 0), [(0, r * .46), (.004, r * .46), (.004, r * .30)], 'Steel', 24, False)
        m.box((w * .85, y + r * .32, r + r * .28), (.035, .06, .075), 'Dark steel')


def scooter(root, kind, paint=None, plate='Plate'):
    """Adds the scooter to root as two objects."""
    c = KINDS[kind]
    P = paint or c['paint']
    (yf, yr), ((rf, wf), (rr, wr)) = c['axles'], c['tyres']
    maxi = c['maxi']
    b = Mesh()
    apron(b, c['apron'], P)
    loft(b, c['tail'], P, 26, 2.7 if kind != 'scoopy' else 2.2)
    body = b.object('Body', root)
    skin = Skin(body)
    t = Mesh()
    loft(t, c['tail'], P, 26, 2.7)
    t = t.object('t')
    stern = Skin(t)         # without the apron, which a ray past the tail would meet
    bpy.data.objects.remove(t)
    m = Mesh()
    wheel(m, yf, rf, wf)
    wheel(m, yr, rr, wr, maxi)
    # fork and front fender
    for s in (-1, 1):
        m.tube([(s * (wf + .028), yf, rf), (s * (wf + .022), yf + .10, rf + .33)], [.022, .019], 'Dark steel' if maxi else 'Steel', 10)
    rows = []
    for i in range(13):
        a = math.radians(12 + 128 * i / 12)
        n = Vector((0, math.cos(a), math.sin(a)))
        w = (wf + .018) * (1 - .55 * abs(i / 12 - .45) ** 2.2)
        rows.append([Vector((x * w, yf, rf)) + n * (rf + h) for x, h in ((-1, -.045), (-.92, 0), (-.5, .026), (0, .034), (.5, .026), (.92, 0), (1, -.045))])
    m.grid(rows, P if kind in ('scoopy', 'pcx') else B)
    m.grid([[p * 1 for p in r] for r in rows], B, flip=True)
    # rear hugger, swing arm with the belt case on the left, engine, silencer on the right
    rows = []
    for i in range(8):
        a = math.radians(20 + 95 * i / 7)
        n = Vector((0, math.cos(a), math.sin(a)))
        rows.append([Vector((x * (wr + .015), yr, rr)) + n * (rr + h) for x, h in ((-1, -.02), (-.6, .022), (0, .028), (.6, .022), (1, -.02))])
    m.grid(rows, B)
    m.grid(rows, B, flip=True)
    loft(m, [(yr - .44, .29, .085, .07, .07), (yr - .20, .27, .10, .08, .08), (yr, .26, .06, .055, .055)], 'Dark steel', 16)
    loft_side(m, .115, yr - .46, yr + .05, rr, 'Dark steel')
    m.tube([(-.07, yr - .42, .20), (-.12, yr - .28, .16), (-.145, yr - .14, .20)], [.018, .020, .026], 'Dark steel', 10)
    m.tube([(-.150, yr - .18, .20), (-.165, yr - .10, .235), (-.172, yr + .10, .30), (-.172, yr + .22, .345), (-.172, yr + .235, .35)], [.035, .056, .058, .050, .030], 'Dark steel', 14)
    m.tube([(-.215, yr - .08, .255), (-.219, yr + .06, .30), (-.215, yr + .19, .345)], [.022, .034, .022], 'Steel' if kind != 'scoopy' else 'Chrome', 8)
    for s in (-1, 1) if maxi else (1,):
        m.tube([(s * (wr + .055), yr - .02, rr + .05), (s * (wr + .06), yr - .10, rr + .33)], .012, 'Dark steel', 8)
        q0, q1 = Vector((s * (wr + .056), yr - .035, rr + .09)), Vector((s * (wr + .06), yr - .09, rr + .29))
        m.tube([q0.lerp(q1, k / 28) + Vector((.024 * math.cos(k * 1.35), 0, .010 * math.sin(k * 1.35))) + Vector((0, .022 * math.sin(k * 1.35), 0)) for k in range(29)], .0055, 'Steel', 5)
    # floor
    if maxi:
        for s in (-1, 1):
            w = .235
            rows = [[(s * .10, y, z0), (s * w, y, z0), (s * (w + .012), y, z0 - .02), (s * w, y, z0 - .075), (s * .10, y, z0 - .09)] for y, z0 in ((-.50, .47), (-.40, .372), (-.20, .355), (.10, .355), (.22, .385))]
            m.grid(rows, B, smooth=False, flip=s > 0)
            m.face(rows[-1] if s < 0 else rows[-1][::-1], B)
            m.box((s * (w - .07), -.12, .357), (.09, .34, .006), 'Rubber')
            # lower side cover, which joins the nose and the tail
            rows = [[(s * (w - .008 - i), y, zt), (s * (w + .010 - i), y, (zt + zb) / 2), (s * (w - .035 - i), y, zb)] for y, zt, zb, i in ((-.44, .40, .27, .05), (-.30, .345, .21, .008), (-.20, .335, .20, 0), (.10, .335, .20, 0), (.28, .40, .25, .02), (.40, .47, .36, .055))]
            m.grid(rows, P if kind != 'nmax' else B, flip=s < 0)
            m.grid(rows, B, flip=s > 0)
    else:
        loft(m, [(-.46, .33, .165, .05, .06), (-.30, .315, .185, .042, .07), (.0, .315, .182, .042, .07), (.13, .35, .16, .06, .10)], B, 20, 3.4)
        m.box((0, -.17, .361), (.26, .26, .006), 'Rubber')
    loft(m, c['seat'], 'Seat', 24, 2.6)
    # grab rail
    yt, zt = c['seat'][-1][0], c['seat'][-1][1]
    if maxi:
        for s in (-1, 1):
            m.tube([(s * .13, yt - .30, zt - .055), (s * .165, yt - .16, zt - .015), (s * .13, yt + .02, zt + .01), (s * .05, yt + .07, zt + .005)], [.016, .017, .016, .014], 'Trim' if kind == 'nmax' else 'Dark steel', 8)
    else:
        m.tube([(-.10, yt - .16, zt - .03), (-.125, yt - .02, zt + .02), (0, yt + .07, zt + .035), (.125, yt - .02, zt + .02), (.10, yt - .16, zt - .03)], .014, 'Chrome' if kind == 'scoopy' else 'Dark steel', 8)
    # tail lamp, plate holder
    ye = c['tail'][-1][0]
    zl = c['tail'][-2][1]
    k = c['tail'][-2][2] * .86
    if kind == 'scoopy':
        m.ellipsoid((0, ye - .035, zl + .005), (.085, .05, .050), 'Tail lamp', 20, 10)
        m.ellipsoid((0, ye - .012, zl + .005), (.05, .035, .024), 'Tail glow', 16, 8)
    else:
        for s in (-1, 1):
            # Two wings that meet in the middle.
            q = [(s * .0, zl + .022), (s * k, zl + .028), (s * k * .94, zl - .020), (s * .0, zl - .034)]
            stern.patch(m, 'rear', q, 'Tail lamp', .010, 8, 3)
            q = [(s * .008, zl - .000), (s * k * .90, zl + .014), (s * k * .88, zl + .002), (s * .008, zl - .014)]
            stern.patch(m, 'rear', q, 'Tail glow', .018, 8, 1)
    m.tube([(0, ye - .10, zl - .06), (0, ye + .03, zl - .16), (0, ye + .06, zl - .27)], [.05, .035, .06], B, 8)
    m.box((0, ye + .075, zl - .24), (.235, .010, .115), plate, Matrix.Rotation(.18, 3, 'X'))
    for s in (-1, 1):
        m.ellipsoid((s * .085, ye + .03, zl - .13), (.035, .018, .016), 'Lamp glass', 10, 6)
    FACES[kind](m, skin, P)
    bars(m, kind, P)
    if c['screen']:
        screen(m, c, kind)
    o = m.object('Scooter', root)
    relief(body, root.name.split('.')[0], P, kind)
    fix = [body, o]
    for q in fix:
        bpy.context.view_layer.objects.active = q
        q.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(42))
        q.select_set(False)
    return m


def relief(body, name, paint, kind):
    """Gaps between the covers, creases, screws and dirt of the fairing, see panels.py."""
    from panels import Panels
    big = kind == 'tourer'
    p = Panels(2.44 if big else 2.2, 1.0 if big else .56, 1.12, 1024)
    if big:
        # fairing: side cover, vents, the edge under the tank
        p.groove('side', [(-.98, .74), (-.80, .70), (-.62, .74), (-.50, .90), (-.46, 1.0)], .004, .004, smooth=True)
        p.groove('side', [(-.62, .74), (-.44, .66), (-.36, .60)], .004, .004)
        p.crease('side', [(-1.02, .84), (-.80, .905), (-.56, .945), (-.38, .925)], .008, .018, .05)
        p.crease('side', [(-.92, .76), (-.70, .80), (-.42, .83)], .007, .016, .05)
        for k in range(3):
            p.trim('side', [(-.60 + k * .045, .665 + k * .008), (-.575 + k * .045, .665 + k * .008), (-.545 + k * .045, .725 + k * .008), (-.570 + k * .045, .725 + k * .008)], .006, -.006)
        p.crease('side', [(-.36, .90), (-.10, .915), (.08, .86)], .007, .018, .05)
        # panniers: lid, hinges, lock
        p.groove('side', [(.37, .665), (.50, .665), (.90, .690), (1.18, .672)], .005, .005)
        p.groove('side', [(.46, .44), (.44, .56), (.47, .665)], .003, .003, smooth=True)
        p.crease('side', [(.42, .53), (.70, .555), (1.16, .615)], .008, .020, .06)
        for y in (.58, .98):
            p.plate('side', (y, .672 + (y - .5) * .05), (.05, .018), .003, .006, .5)
        p.screw('side', (.79, .655), .008)
        for q in ((-.86, .72), (-.66, .92), (-.50, .72), (-.40, .72), (.50, .50), (1.08, .56)):
            p.screw('side', q, .0055)
        # tank: cap and a line along the middle
        p.groove('top', [(-.40, .10), (-.12, .13), (.06, .09)], .003, .003, smooth=True)
        p.ring('top', (-.16, 0), .040, .004, .004)
        p.groove('front', [(.0, .925), (.12, .925), (.26, .955)], .003, .004)
        p.groove('front', [(.0, .755), (.10, .735), (.24, .77)], .003, .004)
        p.groove('rear', [(.21, .72), (.44, .72)], .004, .005)
        p.groove('rear', [(0, .67), (.15, .69)], .003, .004)
    else:
        c = KINDS[kind]
        tail = c['tail']
        a = c['apron']
        # shield: where the cover of the bars, the nose and the lower part meet
        lo, mid, hi = a[1][0], a[len(a) // 2][0], a[-3][0]
        w = a[len(a) // 2][4]
        p.groove('front', [(0, lo + .10), (w * .55, lo + .125), (w, lo + .19)], .0035, .004, smooth=True)
        p.groove('front', [(0, hi), (w * .5, hi - .005), (w * .85, hi - .05)], .0035, .004, smooth=True)
        p.crease('front', [(w * .30, lo + .02), (w * .52, mid - .05), (w * .86, mid + .05)], .007, .016, .045)
        p.crease('front', [(w * .40, hi - .02), (w * .62, mid + .10), (w * .92, mid + .07)], .006, .014, .04)
        for x, z in ((w * .72, lo + .06), (w * .42, hi + .03)):
            p.screw('front', (x, z), .005)
        # seen from the side: shield edge, middle cover, side cover
        ye = a[len(a) // 2][3]
        p.groove('side', [(ye - .035, lo), (ye - .045, mid), (ye - .035, hi)], .003, .003, smooth=True)
        y0 = .13 if c['maxi'] else .10
        z = lambda y: next(p_[1] for p_ in between(tail, 6) if p_[0] >= y)
        p.groove('side', [(y0, z(y0) - .16), (y0 + .035, z(y0) + .02), (y0 + .05, z(y0) + .13)], .0035, .004, smooth=True)
        p.groove('side', [(.30, z(.30) - .12), (.52, z(.52) - .075), (.80, z(.80) - .055)], .0035, .004, smooth=True)
        p.groove('side', [(.78, z(.78) - .06), (.80, z(.80) + .02), (.83, z(.83) + .06)], .003, .003, smooth=True)
        p.crease('side', [(y0 + .04, z(y0) + .055), (.45, z(.45) + .062), (.92, z(.90) + .045)], .007, .016, .04)
        p.crease('side', [(y0 + .06, z(y0) - .06), (.42, z(.42) - .03), (.76, z(.76) - .02)], .008, .018, .05)
        if c['maxi']:
            p.groove('side', [(-.46, .555), (-.20, .535), (.12, .575)], .0035, .004, smooth=True)
            p.crease('side', [(-.44, .44), (-.15, .42), (.12, .45)], .007, .016, .045)
        for y in (y0 + .09, .60, .74):
            p.screw('side', (y, z(y) - .085), .005)
        p.groove('rear', [(0, tail[-2][1] - .045), (.10, tail[-2][1] - .035)], .003, .004)
    paint_ = SPECS[paint]
    p.wrap(body, (paint,), p.finish(name, paint_['color'], .88, paint_['metallic'], .20, (.15, .70, .20)))


def loft_side(m, x, y0, y1, r, mat):
    """The flat case of the belt drive on the left."""
    out = [(y0, .30), (y0 + .05, .355), (y0 + .22, .345), (y1 - .02, r + .085), (y1 + .035, r + .02), (y1 + .01, r - .055), (y1 - .10, r - .075), (y0 + .10, .19), (y0 + .01, .22)]
    cy, cz = sum(p[0] for p in out) / len(out), sum(p[1] for p in out) / len(out)
    ring = lambda x_, k: [(x_, cy + (y - cy) * k, cz + (z - cz) * k) for y, z in out]
    m.grid([ring(.07, 1), ring(x, 1), ring(x + .018, .88)], mat, close=True, flip=True)
    m.face(ring(x + .018, .88)[::-1], mat)
    for y, z, q in ((y0 + .09, .275, .045), (y1 - .05, r, .040)):
        m.lathe((x + .017, y, z), (1, 0, 0), [(0, q), (.008, q * .92), (.008, 0)], B, 18)


def mirrored(s, pts):
    return [(s * a, z) for a, z in pts]


def face_pcx(m, skin, P):
    """One wide lamp like spread wings, over a dark lower lip."""
    for s in (-1, 1):
        skin.patch(m, 'front', mirrored(s, [(.004, .665), (.205, .735), (.200, .800), (.004, .735)]), B, .004, 14, 5)
        skin.patch(m, 'front', mirrored(s, [(.012, .676), (.190, .742), (.186, .768), (.012, .706)]), 'Head lamp', .010, 14, 4)
        skin.patch(m, 'front', mirrored(s, [(.004, .722), (.204, .789), (.200, .802), (.004, .736)]), 'Lamp glass', .013, 14, 1)
        skin.patch(m, 'front', mirrored(s, [(.004, .612), (.13, .640), (.10, .662), (.004, .650)]), B, .005, 8, 3)
        skin.line(m, s, [(-.46, .60), (-.62, .665), (-.72, .69)], .010, 'Chrome', .005)
        # The long line from the nose to the tail, and the step below the seat.
        skin.patch(m, s, [(.10, .50), (.52, .575), (.86, .70), (.12, .555)], 'Trim', .004, 12, 3)
        skin.line(m, s, [(.10, .56), (.50, .632), (.88, .748)], .010, 'Chrome', .006)


def face_nmax(m, skin, P):
    """Two narrow eyes with a bar of light above each, and a tall dark mask."""
    for s in (-1, 1):
        skin.patch(m, 'front', mirrored(s, [(.0, .655), (.13, .700), (.215, .800), (.0, .830)]), B, .004, 14, 6)
        skin.patch(m, 'front', mirrored(s, [(.028, .690), (.125, .722), (.150, .758), (.030, .735)]), 'Head lamp', .011, 10, 4)
        skin.patch(m, 'front', mirrored(s, [(.035, .752), (.165, .782), (.205, .812), (.035, .766)]), 'Lamp glass', .013, 10, 1)
        skin.patch(m, 'front', mirrored(s, [(.165, .690), (.232, .760), (.228, .790), (.160, .712)]), 'Lamp glass', .008, 6, 2)
        # The boomerang on the side.
        skin.patch(m, s, [(-.06, .39), (.20, .48), (.20, .56), (-.02, .47)], 'Dark steel', .005, 8, 3)
        skin.patch(m, s, [(.20, .48), (.62, .63), (.60, .665), (.20, .56)], 'Dark steel', .005, 10, 3)
        skin.line(m, s, [(-.45, .62), (-.60, .70), (-.72, .76)], .012, B, .004)
        skin.line(m, s, [(.18, .60), (.56, .70), (.84, .80)], .008, B, .004)


def face_vario(m, skin, P):
    """Sharp lamps in a V, with a second V of light below, and edges on the shield."""
    for s in (-1, 1):
        skin.patch(m, 'front', mirrored(s, [(.0, .690), (.175, .775), (.165, .845), (.0, .775)]), B, .004, 12, 5)
        skin.patch(m, 'front', mirrored(s, [(.012, .712), (.120, .764), (.150, .806), (.012, .748)]), 'Head lamp', .010, 10, 4)
        skin.patch(m, 'front', mirrored(s, [(.004, .692), (.176, .776), (.176, .787), (.004, .704)]), 'Lamp glass', .013, 10, 1)
        skin.patch(m, 'front', mirrored(s, [(.05, .50), (.19, .585), (.205, .66), (.08, .575)]), 'Trim', .005, 8, 3)
        skin.patch(m, 'front', mirrored(s, [(.120, .598), (.215, .655), (.215, .672), (.125, .617)]), 'Lamp glass', .010, 6, 1)
        skin.patch(m, s, [(.14, .46), (.50, .56), (.72, .66), (.16, .54)], 'Trim', .004, 10, 3)
        skin.line(m, s, [(.12, .585), (.50, .665), (.84, .79)], .010, 'Paint Red', .005)
        skin.line(m, s, [(.30, .47), (.58, .585)], .012, 'Paint Red', .007)


def face_scoopy(m, skin, P):
    """Plain round shield with a chrome strip. The lamp sits on the bars."""
    for s in (-1, 1):
        skin.patch(m, 'front', mirrored(s, [(.105, .665), (.165, .655), (.150, .720), (.105, .725)]), 'Chrome', .004, 6, 4)
        skin.patch(m, 'front', mirrored(s, [(.112, .672), (.156, .664), (.144, .712), (.112, .717)]), 'Lamp glass', .010, 6, 4)
        skin.line(m, s, [(.12, .56), (.45, .60), (.80, .69)], .012, 'Chrome', .006)
        skin.patch(m, s, [(.14, .42), (.46, .44), (.44, .50), (.14, .49)], 'Paint Red', .004, 8, 3)
    skin.line(m, 'front', [(0, .42), (0, .60), (0, .78)], .012, 'Chrome', .007)


FACES = dict(pcx=face_pcx, nmax=face_nmax, vario=face_vario, scoopy=face_scoopy)


def screen(m, c, kind):
    """Smoked windscreen that grows out of the nose."""
    w, h = c['screen']
    z, y = c['apron'][-3][0] + .015, c['apron'][-3][1] - .005
    rows = []
    for i in range(6):
        t = i / 5
        ww = w * (.80 + .12 * math.sin(t * math.pi * .9)) * (1 - .30 * t ** 3) * .8
        rows.append([Vector((ww * u, y + .24 * t * (1 + .3 * t) + .085 * abs(u) ** 2.2, z + h * t * (1 - .10 * abs(u) ** 3))) for u in (-1, -.75, -.5, -.25, 0, .25, .5, .75, 1)])
    m.grid(rows, 'Visor')
    m.grid(rows, 'Visor', flip=True)
    m.tube([r[0] for r in rows] + rows[-1][1:-1] + [r[-1] for r in reversed(rows)], .0045, B, 6)


def bars(m, kind, P):
    from build_people import superloft
    if kind == 'pcx':
        # The bare chrome tube with its square clamp.
        m.tube([(-.24, -.468, 1.012), (-.13, -.49, 1.018), (-.06, -.50, .992), (.06, -.50, .992), (.13, -.49, 1.018), (.24, -.468, 1.012)], .0135, 'Chrome', 12)
        m.box((0, -.50, .995), (.085, .052, .040), 'Dark steel')
        superloft(m, [(-.60, .955, .06, .02, .05), (-.55, .965, .125, .03, .07), (-.49, .95, .12, .025, .07)], B, 18)
    elif kind == 'scoopy':
        superloft(m, [(-.59, .99, .07, .06, .06), (-.55, 1.0, .125, .055, .065), (-.48, 1.01, .15, .045, .06), (-.43, 1.0, .11, .03, .05)], P, 22, e=2.1)
        # An upright oval lamp in a chrome ring.
        for r, off, mat in ((1.0, 0, 'Chrome'), (.86, .010, 'Head lamp'), (.34, .016, 'Lamp glass')):
            ring = lambda k, d: [(.088 * k * math.cos(a), -.592 - d, .985 + .075 * k * math.sin(a)) for a in (2 * math.pi * i / 26 for i in range(26))]
            rows = [ring(r, off - .035), ring(r * .97, off), ring(r * .80, off + .007), ring(r * .3, off + .010)]
            m.grid(rows, mat, close=True)
            m.face(rows[-1], mat)
    else:
        superloft(m, [(-.58, .985, .06, .03, .04), (-.54, 1.0, .13, .04, .06), (-.48, 1.01, .155, .04, .055), (-.43, 1.0, .11, .03, .05)], B if kind != 'vario' else P, 20, e=3)
        if kind == 'vario':
            rows = [[Vector((x * w, y + .03 * abs(x) ** 2, z)) for x in (-1, -.6, -.2, .2, .6, 1)] for y, z, w in ((-.615, .985, .07), (-.60, 1.03, .085), (-.565, 1.085, .06))]
            m.grid(rows, 'Visor')
            m.grid(rows, 'Visor', flip=True)
    m.tube([(0, -.50, .85), (0, -.50, 1.0)], .045, B, 10)
    chrome = kind in ('pcx', 'scoopy')
    for s in (-1, 1):
        m.tube([(s * .12, -.49, 1.005 if kind != 'pcx' else 1.012), (s * .22, -.47, 1.015), (s * .345, -.44, 1.01)], [.016, .017, .018], B, 10)
        m.box((s * .205, -.476, 1.018), (.050, .038, .046), B)
        m.tube([(s * .15, -.53, 1.0), (s * .30, -.50, 1.0)], .006, 'Steel', 6)
        m.lathe((s * .345, -.44, 1.01), (s, .3, 0), [(0, .019), (.016, .019), (.020, .012), (.020, 0)], 'Steel', 12)
        m.tube([(s * .18, -.49, 1.03), (s * .205, -.475, 1.13), (s * .27, -.455, 1.205)], .0068, 'Chrome' if chrome else B, 6)
        c = Vector((s * .305, -.45, 1.235))
        k = 1.0 if kind == 'scoopy' else .62
        ring = lambda q, y: [c + Vector((.066 * q * math.copysign(abs(math.cos(a)) ** k, math.cos(a)) + s * .012 * q * math.sin(a) * (kind != 'scoopy'), y, (.052 if kind == 'scoopy' else .040) * q * math.copysign(abs(math.sin(a)) ** k, math.sin(a)))) for a in (2 * math.pi * i / 20 for i in range(20))]
        rows = [ring(.4, -.024), ring(.88, -.014), ring(1, 0), ring(.94, .004)]
        m.grid(rows, 'Chrome' if kind == 'scoopy' else B, close=True)
        m.face(rows[0][::-1], 'Chrome' if kind == 'scoopy' else B)
        m.face(rows[-1], 'Chrome')


def tourer(root):
    """BMW K 1600 B: a long, low six-cylinder with a wide fairing and swept panniers. White with blue checks, no emblem."""
    P, yf, yr, rf, rr = 'Paint Escort', -.955, .663, .300, .325
    b = Mesh()
    # fairing, tank, tail
    loft(b, [(-1.05, .80, .05, .05, .04), (-1.00, .815, .125, .11, .09), (-.90, .84, .215, .155, .15), (-.76, .865, .305, .185, .21), (-.60, .87, .375, .185, .28), (-.44, .84, .36, .14, .30), (-.34, .80, .28, .10, .26)], P, 34, 2.9)
    loft(b, [(-.42, .86, .13, .08, .20), (-.30, .90, .185, .115, .20), (-.12, .90, .195, .105, .20), (.02, .84, .15, .075, .16), (.12, .78, .11, .04, .12)], P, 28, 2.6)
    loft(b, [(.02, .62, .16, .08, .10), (.25, .62, .19, .09, .10), (.60, .66, .20, .08, .12), (1.0, .69, .15, .06, .09), (1.14, .70, .10, .035, .05), (1.19, .70, .05, .015, .02)], P, 24, 3)
    for s in (-1, 1):
        loft(b, [(.34, .55, .045, .08, .08), (.42, .56, .10, .14, .16), (.62, .58, .125, .165, .18), (.88, .60, .125, .16, .17), (1.08, .62, .10, .125, .13), (1.19, .635, .055, .07, .07), (1.215, .64, .02, .03, .03)], P, 26, 3.2, x=s * .325)
    body = b.object('Body', root)
    skin = Skin(body)
    m = Mesh()
    # the long engine block, its cover, and the lower fairing
    loft(m, [(-.62, .50, .16, .16, .14), (-.52, .48, .24, .20, .20), (-.20, .47, .27, .20, .22), (.10, .47, .25, .20, .20), (.28, .48, .16, .14, .14)], 'Dark steel', 26, 4)
    for s in (-1, 1):
        m.lathe((s * .262, -.10, .46), (s, 0, 0), [(0, .125), (.020, .120), (.030, .095), (.030, .05), (.024, 0)], 'Steel', 24)
        m.box((s * .262, -.36, .52), (.03, .20, .10), 'Black plastic')
        for k in range(3):
            y = -.46 + .11 * k
            m.tube([(s * .25, y, .60), (s * .29, y - .015, .50), (s * .27, y + .02, .36), (s * .20, y + .08, .25)], .021, 'Chrome', 8)
        # low silencers, cut off at an angle
        m.tube([(s * .20, -.25, .24), (s * .24, .05, .235), (s * .285, .30, .26)], [.03, .035, .045], 'Dark steel', 12)
        m.tube([(s * .285, .28, .26), (s * .305, .40, .272), (s * .325, .85, .325), (s * .330, 1.02, .350), (s * .330, 1.05, .354)], [.045, .062, .066, .058, .044], 'Chrome', 18)
        # crash bars
        m.tube([(s * .24, -.52, .62), (s * .40, -.50, .56), (s * .42, -.40, .42), (s * .27, -.34, .32)], .014, 'Dark steel', 8)
        m.tube([(s * .25, .32, .40), (s * .46, .40, .38), (s * .475, .60, .39), (s * .30, .70, .40)], .013, 'Dark steel', 8)
        # floor boards
        m.box((s * .315, -.24, .325), (.13, .30, .022), 'Rubber')
        m.tube([(s * .18, -.20, .34), (s * .30, -.20, .315)], .016, 'Dark steel', 8)
    # front wheel guard and suspension
    rows = []
    for i in range(13):
        a = math.radians(2 + 140 * i / 12)
        n = Vector((0, math.cos(a), math.sin(a)))
        w = .10 * (1 - .5 * abs(i / 12 - .45) ** 2.2)
        rows.append([Vector((x * w, yf, rf)) + n * (rf + h) for x, h in ((-1, -.075), (-.94, 0), (-.5, .030), (0, .040), (.5, .030), (.94, 0), (1, -.075))])
    m.grid(rows, P)
    m.grid(rows, 'Black plastic', flip=True)
    for s in (-1, 1):
        m.tube([(s * .095, yf, rf), (s * .105, yf + .09, rf + .26), (s * .09, yf + .20, .74)], [.030, .034, .034], 'Dark steel', 10)
    m.tube([(0, .24, .40), (.12, .45, .36), (.135, yr, rr)], [.07, .055, .06], 'Dark steel', 12)
    # low seat with a step, and the back rest
    loft(m, [(-.02, .735, .08, .05, .05), (.08, .735, .15, .05, .06), (.24, .74, .185, .05, .06), (.38, .755, .18, .07, .06), (.47, .81, .165, .075, .07), (.74, .82, .155, .07, .07), (.86, .83, .11, .05, .05)], 'Seat', 26, 2.8)
    # mirrors, low on the fairing
    for s in (-1, 1):
        loft(m, [(-.66, .93, .03, .03, .03), (-.62, .935, .075, .055, .055), (-.55, .94, .085, .062, .060), (-.53, .94, .080, .057, .055)], P, 18, 2.6, x=s * .455)
        m.box((s * .455, -.527, .94), (.135, .004, .088), 'Chrome')
        m.box((s * .455, -.663, .93), (.05, .012, .03), 'Accent')
    # face: main lamp in the middle, a ring lamp on either side, winglets
    skin.patch(m, 'front', [(-.060, .775), (.060, .775), (.110, .905), (-.110, .905)], 'Black plastic', .004, 10, 5)
    skin.patch(m, 'front', [(-.046, .788), (.046, .788), (.088, .888), (-.088, .888)], 'Head lamp', .011, 10, 5)
    for s in (-1, 1):
        skin.patch(m, 'front', mirrored(s, [(.085, .755), (.225, .815), (.265, .920), (.125, .900)]), 'Black plastic', .004, 8, 5)
        c = skin.hit('front', s * .168, .848, .012)
        n = (skin.hit('front', s * .168, .848, 1) - skin.hit('front', s * .168, .848, 0)).normalized()
        m.lathe(c, n, [(-.02, .046), (.004, .046), (.006, .036), (-.002, .032)], 'Lamp glass', 22)
        m.lathe(c, n, [(-.002, .032), (.003, .018), (.004, 0)], 'Head lamp', 18)
        skin.line(m, 'front', mirrored(s, [(.13, .755), (.30, .845)]), .012, 'Accent', .012)
        # checks and an arrow in blue and red
        for k in range(12):
            for r in range(2):
                if (k + r) % 2:
                    y, z = .44 + k * .057, .545 + r * .042 + k * .0035
                    skin.patch(m, s, [(y, z), (y + .057, z + .0035), (y + .057, z + .0455), (y, z + .042)], 'Paint Navy', .003, 2, 1)
        for k in range(6):
            for r in range(2):
                if (k + r) % 2:
                    y, z = -.74 + k * .057, .80 + r * .042
                    skin.patch(m, s, [(y, z), (y + .057, z), (y + .057, z + .042), (y, z + .042)], 'Paint Navy', .003, 2, 1)
        skin.patch(m, s, [(-.66, .925), (-.44, .900), (-.44, .925), (-.66, .955)], 'Paint Red', .003, 6, 1)
        skin.patch(m, s, [(.50, .665), (1.02, .690), (1.02, .710), (.50, .690)], 'Paint Red', .003, 8, 1)
        skin.patch(m, 'rear', mirrored(s, [(.265, .60), (.395, .60), (.385, .70), (.275, .70)]), 'Tail lamp', .008, 5, 4)
        skin.patch(m, 'rear', mirrored(s, [(.285, .640), (.375, .640), (.375, .658), (.285, .658)]), 'Tail glow', .014, 5, 1)
        # flashing lights: two on the nose, one on a mast at the back
        m.box((s * .21, -.80, 1.055), (.075, .05, .035), 'Black plastic')
        m.box((s * .21, -.828, 1.055), (.066, .008, .028), 'Lamp glass')
        # bars and levers
        m.tube([(s * .05, -.46, .985), (s * .16, -.47, 1.02), (s * .24, -.455, 1.025), (s * .345, -.42, 1.01)], [.016, .016, .017, .018], 'Black plastic', 10)
        m.box((s * .205, -.462, 1.028), (.055, .045, .050), 'Black plastic')
        m.tube([(s * .16, -.51, 1.01), (s * .32, -.48, 1.0)], .007, 'Steel', 6)
    m.box((0, -.50, .97), (.26, .05, .08), 'Black plastic')
    m.tube([(.20, .98, .70), (.20, 1.02, 1.20)], .010, 'Dark steel', 6)
    m.lathe((.20, 1.02, 1.20), (0, 0, 1), [(0, .045), (.02, .048), (.07, .044), (.09, .025), (.092, 0)], 'Paint Navy', 16)
    m.box((0, 1.195, .56), (.235, .010, .115), 'Plate black', Matrix.Rotation(.15, 3, 'X'))
    # short windscreen
    rows = []
    for i in range(6):
        t = i / 5
        rows.append([Vector(((.27 - .06 * t * t) * u, -.80 + .20 * t + .13 * abs(u) ** 2.2, 1.03 + .24 * t * (1 - .12 * abs(u) ** 3))) for u in (k / 5 - 1 for k in range(11))])
    m.grid(rows, 'Windscreen')
    m.tube([r[0] for r in rows] + rows[-1][1:-1] + [r[-1] for r in reversed(rows)], .004, 'Black plastic', 6)
    relief(body, root.name.split('.')[0], P, 'tourer')
    o = m.object('Bike', root)
    for q in (body, o):
        bpy.context.view_layer.objects.active = q
        q.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(42))
        q.select_set(False)
    for name, y, r, w in (('Wheel_F', yf, rf, .060), ('Wheel_R', yr, rr, .095)):
        q = Mesh()
        wheel(q, 0, r, w)
        q.lathe((-w * .75, 0, r), (-1, 0, 0), [(0, r * .46), (.004, r * .46), (.004, r * .30)], 'Steel', 24, False)
        for i, v in enumerate(q.v):
            q.v[i] = (v[0], v[1], v[2] - r)
        q.object(name, root, loc=(0, y, r))
