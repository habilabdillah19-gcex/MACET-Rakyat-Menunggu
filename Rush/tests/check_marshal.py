"""Validate the isolated GLB without extra dependencies."""
from pathlib import Path
import json,struct,hashlib
path=Path(__file__).resolve().parents[1]/"assets/models/Damar.glb"
data=path.read_bytes()
magic,version,size,n,kind=struct.unpack_from('<4sIII4s',data)
assert (magic,version,size,kind)==(b'glTF',2,len(data),b'JSON')
g=json.loads(data[20:20+n])
assert len(g['skins'])==len(g['meshes'])==1
assert not g.get('cameras') and not g.get('animations')
names={g['nodes'][j]['name'] for j in g['skins'][0]['joints']}
assert names=={'Hip','Chest','Head'}|{key+str(i) for i in range(2) for key in ('Thigh','Shin','Boot','Arm','Sleeve','Palm')}
prims=g['meshes'][0]['primitives']
assert len(prims)==8
bounds=[]
tri=0
for p in prims:
 a=p['attributes']
 assert set('POSITION NORMAL TANGENT TEXCOORD_0 JOINTS_0 WEIGHTS_0'.split())<=a.keys()
 assert len({g['accessors'][i]['count'] for i in a.values()})==1
 assert p.get('mode',4)==4
 tri+=g['accessors'][p['indices']]['count']//3
 bounds.append(g['accessors'][a['POSITION']])
low=[min(b['min'][i] for b in bounds) for i in range(3)]
high=[max(b['max'][i] for b in bounds) for i in range(3)]
print('bounds',low,high,'triangles',tri,'bytes',size,'SHA256',hashlib.sha256(data).hexdigest())
assert abs(low[1])<.0001 and 1.70<high[1]<1.85
print('MARSHAL_ASSET_OK')
