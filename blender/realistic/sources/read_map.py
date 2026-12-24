"""Reads the map extracts and writes thamrin_kebonsirih.json.
Downloads are expected in the folder named by MACET_SOURCES, see README.md."""
import os
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../..')) + '/'
SRC = os.environ['MACET_SOURCES'] + '/'
import pyarrow.parquet as pq,json,math
from shapely import wkb
C=(106.8231,-6.1832);kx=111320*math.cos(math.radians(C[1]));ky=110574
def B(p): e=(p[0]-C[0])*kx;n=(p[1]-C[1])*ky;return (round(n,2),round(-e,2))
R=[];bl=[]
for r in pq.read_table(SRC + 'segments.parquet').to_pylist():
    if r['subtype']!='road':continue
    g=wkb.loads(r['geometry']);w=(r.get('width_rules') or [{}])[0].get('value')
    R.append(dict(cls=r['class'],name=(r['names'] or {}).get('primary') if r['names'] else None,width=w,pts=[B(c) for c in g.coords],flags=str(r['road_flags'])[:60],sub=r['subclass']))
for r in pq.read_table(SRC + 'buildings.parquet').to_pylist():
    g=wkb.loads(r['geometry'])
    for q in ([g] if g.geom_type=='Polygon' else g.geoms):
        bl.append(dict(h=r['height'] or (r['num_floors'] or 0)*3.8 or None,pts=[B(c) for c in q.exterior.coords][:-1]))
json.dump(dict(roads=R,buildings=bl,source='Overture Maps 2026-12-16.0 / OpenStreetMap contributors, ODbL'),open(REPO + 'blender/realistic/thamrin_kebonsirih.json','w'),separators=(',',':'))
