"""Draws the round inset map from the same road and building data as City.glb, in the look of a phone map.
usage: render_minimap.py thamrin|senayan|simatupang|pancoran|harmoni
Needs Pillow only. MAP_SPAN, MAP_AHEAD and MAP_ASIDE in hud.gd must match SPAN and CENTRE."""
import json, math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from junctions import JUNCTIONS

HERE = Path(__file__).resolve().parent
ASSETS = HERE.parents[1] / 'game/ui'
CENTRE, SPAN, SIZE, SS = (5.0, 8.0), 150.0, 512, 4
N = SIZE * SS
LAND, BLOCK, EDGE = '#f1f3f4', '#e3e6ea', '#d3d8de'
CASING, STREET, AVENUE, PARK, WATER = '#b9c3cf', '#ffffff', '#fdd663', '#b7e1b9', '#a5d0f7'
JAM, SLOW, FREE = '#d93025', '#fa9a3c', '#1ea362'


def px(x, y):
    return (N / 2 + (x - CENTRE[0]) / SPAN * N, N / 2 - (y - CENTRE[1]) / SPAN * N)


KEY = sys.argv[-1]
J = JUNCTIONS[KEY]
DATA = json.loads((HERE / J['map']).read_text())
angle, lane = math.radians(J.get('angle', 0)), J.get('lane', (0, 0))


def tr(p):
    x, y = p[0] - lane[0], p[1] - lane[1]
    return px(x * math.cos(angle) - y * math.sin(angle), x * math.sin(angle) + y * math.cos(angle))


im = Image.new('RGB', (N, N), LAND)
d = ImageDraw.Draw(im)
metres = N / SPAN


def water():
    """The canal between the carriageways and beside the street ahead."""
    for x0, y0, x1, y1 in ((-200, 13, 200, 27.4), (-20, 52, -8, 200)):
        d.rectangle((*px(x0, y1), *px(x1, y0)), WATER)


def line(pts, width, color):
    w = width * metres
    d.line(pts, color, round(w), 'curve')
    for x, y in (pts[0], pts[-1]):
        d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), color)


for b in DATA['buildings']:
    pts = [tr(p) for p in b['pts']]
    if any(-N < x < 2 * N and -N < y < 2 * N for x, y in pts):
        d.polygon(pts, BLOCK, EDGE, SS)

if J['middle'] == 'canal':
    water()
near, far, f1 = J['near'], J['far'], J['far_axis'] + J['half']
drawn = []
if KEY == 'thamrin':
    for r in DATA['roads']:
        if r['cls'] == 'footway':
            continue
        main = r['cls'] == 'primary'
        drawn.append((main, [tr(p) for p in r['pts']], 15.5 if 'Thamrin' in (r['name'] or '') else 11.0 if main else 4.0))
else:
    # The game straightens the main streets, and the map must match what the player sees. Side streets are the real ones.
    for r in DATA['roads']:
        pts = [p for p in r['pts'] if (p[1] > f1 + 12 or p[1] < -20) and not near[0] - 14 < p[0] < near[1] + 14]
        if r['cls'] in ('residential', 'tertiary', 'service', 'unclassified') and len(pts) > 1:
            drawn.append((False, [tr(p) for p in pts], 3.4))
    drawn += [(True, [px(-200, y), px(200, y)], J['half'] * 1.9) for y in (0, J['far_axis'])]
    middle = (far[0] + far[1]) / 2
    drawn.append((True, [px(middle, J['far_axis']), px(middle + J['drift'] * 80, J['far_axis'] + 100)], (far[1] - far[0]) * .85))
    if J['middle'] == 'canal':
        drawn.append((True, [px(-29, J['far_axis']), px(-29, 140)], 11))
drawn.append((True, [px(2, -54 if KEY == 'thamrin' else J['far_axis'] - 5), px(2, -90)], 19))
for main, pts, w in drawn:
    line(pts, w + 2.2, CASING)
for main, pts, w in sorted(drawn, key=lambda r: r[0]):
    line(pts, w, AVENUE if main else STREET)
if J['middle'] == 'garden':
    c = J['far_axis'] / 2
    for a, b in ((-200, min(near[0], far[0]) - 5.5), (max(near[1], far[1]) + 5.5, 200)):
        d.rounded_rectangle((*px(a, c + 2.1), *px(b, c - 2.1)), 2 * metres, PARK)
# elevated roads run over everything
over = dict(simatupang=([(-200, 26), (200, 26)], 27), pancoran=([(-115, 39), (-70, 36), (0, 38), (101, 52)], 15)).get(KEY)
if over:
    pts = [px(*p) for p in over[0]]
    line(pts, over[1] + 2.4, '#e8963a')
    line(pts, over[1], '#fbbc58')
if KEY == 'pancoran':
    pts = [px(*p) for p in ((-117, 18), (-68, 15), (-6, 18), (34, 22), (100, 36))]
    line(pts, 10, CASING)
    line(pts, 8, AVENUE)
    x, y = px(4, 51)
    d.ellipse((x - 5 * metres, y - 5 * metres, x + 5 * metres, y + 5 * metres), PARK, '#5b9a63', 2 * SS)

# traffic: the queue stands still so that the convoy can roll
line([px(-2, -70), px(-1, -9)], 2.6, JAM)
line([px(8, -70), px(9, -9)], 2.6, JAM)
line([px((far[0] + far[1]) / 2 + .5, f1 + 5), px((far[0] + far[1]) / 2 + 3.5, 110)], 2.6, SLOW)
line([px(-80, 0), px(90, 0)], 2.6, FREE)
line([px(-80, J['far_axis']), px(90, J['far_axis'])], 2.6, SLOW)


def label(text, x, y, angle):
    font = ImageFont.truetype(str(ASSETS.parent / 'fonts/Archivo-Bold.ttf'), round(8.6 * metres))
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


for name in J['labels']:
    label(*name)

out = im.resize((SIZE, SIZE), Image.LANCZOS)
disc = Image.new('L', (N, N), 0)
ImageDraw.Draw(disc).ellipse((SS, SS, N - SS, N - SS), 255)
out.putalpha(disc.resize((SIZE, SIZE), Image.LANCZOS))
out.save(ASSETS / 'junctions' / f'{KEY}_map.png')
