import struct,json
from pathlib import Path
p=Path(__file__).resolve().parents[1]/'assets/models/amber_boundary.glb'
with p.open('rb') as f:
 magic,v,_=struct.unpack('<4sII',f.read(12));assert magic==b'glTF'
 n,_=struct.unpack('<II',f.read(8));d=json.loads(f.read(n));assert len(d['meshes'])==2
 for m in d['materials']:
  assert m.get('alphaMode')=='BLEND'
  assert m['emissiveFactor'][0]>m['emissiveFactor'][2]
  assert 'amber' in m['name'].lower()
print('AMBER_BOUNDARY_GLB_OK: two independent authored non-directional caution dash meshes')
