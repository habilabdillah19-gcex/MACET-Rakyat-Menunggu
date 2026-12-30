"""Public OSM centerline / rendered road surface alignment audit, offline."""
from pathlib import Path
import json,struct,math,bisect
P=Path(__file__).resolve().parents[1]
data=json.loads((P/'data/osm_road.json').read_text());way={x['id']:x['nodes'] for x in data['ways']}
origin=way['28190908'][6];end=way['28190908'][7]
def en(p):return (p['lon']-origin['lon'])*111195*math.cos(math.radians(origin['lat'])),(p['lat']-origin['lat'])*111195
dx,dy=en(end);length=math.hypot(dx,dy);fx,fy=dx/length,dy/length
def project(p):
 x,y=en(p);return x*fy-y*fx,x*fx+y*fy
lines=[sorted(map(project,way['28190908']),key=lambda p:p[1]),sorted(set(project(p) for k in ['749982040','749982039','28196656'] for p in way[k]),key=lambda p:p[1])]
def center(line,y):
 for (x1,y1),(x2,y2) in zip(line,line[1:]):
  if y1<=y<=y2:return x1+(x2-x1)*(y-y1)/(y2-y1)
 return line[0][0] if y<line[0][1] else line[-1][0]
with open(P/'assets/models/city.glb','rb') as f:
 magic,version,filesize=struct.unpack('<4sII',f.read(12));assert magic==b'glTF' and version==2
 n,t=struct.unpack('<II',f.read(8));doc=json.loads(f.read(n));n,t=struct.unpack('<II',f.read(8));blob=f.read(n)
mesh=next(m for m in doc['meshes'] if m['name']=='city_Damp asphalt')
a=doc['accessors'][mesh['primitives'][0]['attributes']['POSITION']];v=doc['bufferViews'][a['bufferView']]
assert a['componentType']==5126 and a['type']=='VEC3'
start=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',12)
errors=[]
for i in range(a['count']):
 x,z_up,negative_y=struct.unpack_from('<fff',blob,start+i*stride)
 y=-negative_y
 errors.append(min(abs(x-(center(ln,y)+offset)) for ln in lines for offset in [-5.65,5.65]))
assert max(errors)<.02,(max(errors),len(errors))
print(f"ROAD_MESH_OK: {len(errors)} vertices, max lateral numerical residual {max(errors):.6f} m; model width illustrative")
audit=json.loads((P/'data/osm_geometry_audit.json').read_text());audit['exported_road_mesh_vertices_checked']=len(errors);audit['max_lateral_mesh_alignment_residual_m']=max(errors);audit['mesh_alignment_test']='passed, based on projected OSM centerlines and assumed width; not survey accuracy'
(P/'data/osm_geometry_audit.json').write_text(json.dumps(audit,indent=2)+'\n')
