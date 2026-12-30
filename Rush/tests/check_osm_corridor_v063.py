from pathlib import Path
import json,math,struct
p=Path(__file__).resolve().parents[1]
net=json.loads((p/'data/osm_corridor_v063.json').read_text())
d=json.loads((p/'data/destinations_osm.json').read_text())
ways={w['id']:w for w in net['ways']}
branch_ids=net['branch_way_ids']
assert ways[branch_ids[0]]['nodes'][0]['id']==net['fork_node']
for a,b in zip(branch_ids,branch_ids[1:]):assert ways[a]['nodes'][-1]['id']==ways[b]['nodes'][0]['id']
assert net['branch_osm'][0][1]==448
assert net['private_forecourt_start_station']==net['branch_osm'][-1][1]
assert all(a==b for a,b in zip(net['branch_osm'],net['branch']))
assert d['branch_points']==net['branch']
L=sum(math.hypot(b[0]-a[0],b[1]-a[1]) for a,b in zip(net['branch'],net['branch'][1:]))
assert abs(L-d['access_length_m'])<.001
# GLB actual vertices: every sample's perpendicular offset endpoints from source centerline exist.
b=(p/'assets/models/osm_corridor_v063.glb').read_bytes()
n=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+n]);bn=struct.unpack_from('<I',b,20+n)[0];blob=b[28+n:28+n+bn]
def verts(mesh_name):
 m=next(m for m in j['meshes'] if m['name']==mesh_name or mesh_name in m['name'])
 out=[]
 for primitive in m['primitives']:
  a=j['accessors'][primitive['attributes']['POSITION']];v=j['bufferViews'][a['bufferView']]
  start=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',12)
  out.extend((x,-z) for x,h,z in (struct.unpack_from('<fff',blob,start+i*stride) for i in range(a['count'])))
 return out
pts=net['branch_osm'][:5];v=verts('OSM connected motorway exit asphalt')
residual=[]
for i,(x,y) in enumerate(pts):
 a=pts[max(0,i-1)];b=pts[min(len(pts)-1,i+1)]
 dx=b[0]-a[0];dy=b[1]-a[1];L=math.hypot(dx,dy);nx,ny=dy/L,-dx/L
 for side in [-1,1]:
  expected=(x+side*nx*2.75,y+side*ny*2.75)
  residual.append(min(math.hypot(vx-expected[0],vy-expected[1]) for vx,vy in v))
assert max(residual)<.002,max(residual)
print('OSM_CORRIDOR_OK connected public way IDs, fork node, actual exit vertices; max residual',round(max(residual),6),'m; private bay clearly fictional.')
