"""Draws the round inset map from the same road and building data as City.fbx, in the look of a phone map.
Needs Pillow only. HudView.MapCentre and MapSpan must match CENTRE and SPAN."""
import json, math
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ASSETS = HERE.parents[1] / 'Assets/Macet/Resources/Macet'
DATA = json.loads((HERE / 'thamrin_kebonsirih.json').read_text())
CENTRE, SPAN, SIZE, SS = (5.0, 8.0), 150.0, 512, 4
N = SIZE * SS
ANG, LANE = math.radians(-4.3), (-16.0, -8.3)       # same frame as build_city.py: lane at the origin, forward is up
LAND, BLOCK, EDGE = '#f1f3f4', '#e3e6ea', '#d3d8de'
CASING, STREET, AVENUE, PARK = '#b9c3cf', '#ffffff', '#fdd663', '#b7e1b9'
JAM, SLOW, FREE = '#d93025', '#fa9a3c', '#1ea362'


def px(x, y):
    return (N / 2 + (x - CENTRE[0]) / SPAN * N, N / 2 - (y - CENTRE[1]) / SPAN * N)


def tr(p):
    x, y = p[0] - LANE[0], p[1] - LANE[1]
    return px(x * math.cos(ANG) - y * math.sin(ANG), x * math.sin(ANG) + y * math.cos(ANG))


im = Image.new('RGB', (N, N), LAND)
d = ImageDraw.Draw(im)
metres = N / SPAN


def line(pts, width, color):
    w = width * metres
    d.line(pts, color, round(w), 'curve')
    for x, y in (pts[0], pts[-1]):
        d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), color)


for b in DATA['buildings']:
    pts = [tr(p) for p in b['pts']]
    if any(-N < x < 2 * N and -N < y < 2 * N for x, y in pts):
        d.polygon(pts, BLOCK, EDGE, SS)

roads = []
for r in DATA['roads']:
    if r['cls'] == 'footway':
        continue
    main = r['cls'] == 'primary'
    thamrin = 'Thamrin' in (r['name'] or '')
    roads.append((main, [tr(p) for p in r['pts']], 15.5 if thamrin else 11.0 if main else 4.0))
roads.append((True, [px(2, -54), px(2, -90)], 19))         # both directions, one line in the data
for main, pts, w in roads:
    line(pts, w + 2.2, CASING)
for main, pts, w in sorted(roads, key=lambda r: r[0]):
    line(pts, w, AVENUE if main else STREET)
# the planted median of Thamrin
for a, b in ((-200, -10.5), (20.5, 200)):
    d.rounded_rectangle((*px(a, 17.6), *px(b, 13.4)), 2 * metres, PARK)

# traffic: the queue stands still so that the convoy can roll
line([px(-2, -70), px(-1, -9)], 2.6, JAM)
line([px(8, -70), px(9, -9)], 2.6, JAM)
line([px(5.5, 44), px(8.5, 90)], 2.6, SLOW)
line([px(-80, 0), px(90, 0)], 2.6, FREE)
line([px(-80, 31), px(90, 31)], 2.6, SLOW)


def label(text, x, y, angle):
    font = ImageFont.truetype(str(ASSETS / 'Fonts/Archivo-Bold.ttf'), round(8.6 * metres))
    box = font.getbbox(text)
    pad = 8 * SS
    t = Image.new('L', (box[2] + 2 * pad, box[3] + 2 * pad), 0)
    halo = t.copy()
    ImageDraw.Draw(t).text((pad, pad), text, 255, font)
    ImageDraw.Draw(halo).text((pad, pad), text, 255, font, stroke_width=round(1.5 * metres), stroke_fill=255)
    cx, cy = px(x, y)
    for mask, color in ((halo, '#ffffff'), (t, '#3c4043')):
        m = mask.rotate(angle, Image.BICUBIC, expand=True)
        im.paste(color, (round(cx - m.width / 2), round(cy - m.height / 2)), m)


label('Thamrin', -34, 23, 0)
label('Kebon Sirih', 24, 50, 90)

out = im.resize((SIZE, SIZE), Image.LANCZOS)
disc = Image.new('L', (N, N), 0)
ImageDraw.Draw(disc).ellipse((SS, SS, N - SS, N - SS), 255)
out.putalpha(disc.resize((SIZE, SIZE), Image.LANCZOS))
out.save(ASSETS / 'Minimap.png')
