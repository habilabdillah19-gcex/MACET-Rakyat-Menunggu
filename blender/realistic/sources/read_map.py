"""Reads the map extracts and writes one <junction>.json per place, in the frame of junctions.py.
Downloads are expected in the folder named by MACET_SOURCES, see README.md. thamrin_kebonsirih.json is older and
keeps its own frame."""
import json, math, os
import pyarrow.parquet as pq
from shapely import wkb
from shapely.geometry import Point

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..')) + '/'
SRC = os.environ['MACET_SOURCES'] + '/'
REACH = 430
# centre of the extract (longitude, latitude), the player's stop on the lane (metres east and north), the way ahead
PLACES = dict(
    senayan=((106.8045, -6.2245), (68, -45), (-.62, .78)),
    simatupang=((106.7951, -6.2922), (7, -28), (.03, 1)),
    pancoran=((106.8434, -6.2435), (-8, -12), (.28, .96)),
    harmoni=((106.8209, -6.1665), (13, -126), (-.2, .98)),
)
segments = pq.read_table(SRC + 'segment.pq').to_pylist()
buildings = pq.read_table(SRC + 'building.pq').to_pylist()
for name, (centre, stop, ahead) in PLACES.items():
    east = 111320 * math.cos(math.radians(centre[1]))
    length = math.hypot(*ahead)
    fx, fy = ahead[0] / length, ahead[1] / length

    def frame(p):
        x, y = (p[0] - centre[0]) * east - stop[0], (p[1] - centre[1]) * 110574 - stop[1]
        return round(x * fy - y * fx, 2), round(x * fx + y * fy, 2)

    here = Point(*centre)
    roads, blocks = [], []
    for r in segments:
        g = wkb.loads(r['geometry'])
        if r['subtype'] != 'road' or g.distance(here) > .004:
            continue
        width = (r.get('width_rules') or [{}])[0].get('value')
        level = max([x['value'] for x in r.get('level_rules') or []] or [0])
        roads.append(dict(cls=r['class'], name=(r['names'] or {}).get('primary') if r['names'] else None, width=width, level=level, pts=[frame(c) for c in g.coords]))
    for r in buildings:
        g = wkb.loads(r['geometry'])
        if g.distance(here) > .0042:
            continue
        for q in [g] if g.geom_type == 'Polygon' else g.geoms:
            pts = [frame(c) for c in q.exterior.coords][:-1]
            if math.hypot(*pts[0]) < REACH and q.area * east * 110574 > 25:
                blocks.append(dict(h=r['height'] or (r['num_floors'] or 0) * 3.8 or None, pts=pts))
    with open(OUT + name + '.json', 'w') as f:
        json.dump(dict(roads=roads, buildings=blocks, source='Overture Maps 2026-12-16.0 / OpenStreetMap contributors, ODbL'), f, separators=(',', ':'))
    print(name, len(roads), 'roads', len(blocks), 'buildings', sum(1 for b in blocks if b['h']), 'with a height')
