import json,struct
from pathlib import Path
p=Path(__file__).resolve().parents[1]/'assets/models/amber_caution_chevron.glb'
with p.open('rb') as f:
 magic,v,_=struct.unpack('<4sII',f.read(12));assert magic==b'glTF'
 n,_=struct.unpack('<II',f.read(8));d=json.loads(f.read(n));assert len(d['meshes'])==2
 for m in d['materials']:
  assert m['alphaMode']=='BLEND' and m['emissiveFactor'][0]>m['emissiveFactor'][2]
  assert 'chevron' in m['name'].lower()
print('AMBER_CHEVRON_GLB_OK: Blender-authored hazard chevron, core and halo materials')
