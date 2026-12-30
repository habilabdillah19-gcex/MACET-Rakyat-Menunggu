from pathlib import Path
import json,struct
p=Path(__file__).resolve().parents[1]
for file in ['cruiser_cockpit.glb','escort_motor.glb','escort.glb']:
 with (p/'assets/models'/file).open('rb') as f:
  magic,version,_=struct.unpack('<4sII',f.read(12));assert magic==b'glTF'
  n,_=struct.unpack('<II',f.read(8));d=json.loads(f.read(n))
  names=[m.get('name','') for m in d['materials']]
  assert any('white' in x.lower() and ('pearl' in x.lower() or 'service' in x.lower()) for x in names),file
  for hue in ['cobalt','coral']:assert any(hue in name.lower() for name in names),(file,hue,names)
  used={prim.get('material') for mesh in d['meshes'] for prim in mesh['primitives']}
  for hue in ['cobalt','coral']:assert any(i in used and hue in name.lower() for i,name in enumerate(names)),file
 print('LIVERY_GLB_OK',file,'white/cobalt/coral in mesh primitives')
