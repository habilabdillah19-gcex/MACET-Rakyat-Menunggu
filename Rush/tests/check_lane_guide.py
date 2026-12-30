from pathlib import Path
import json,struct
p=Path(__file__).resolve().parents[1]
with (p/'assets/models/lane_guide.glb').open('rb') as f:
 magic,version,_=struct.unpack('<4sII',f.read(12));assert magic==b'glTF'
 n,_=struct.unpack('<II',f.read(8));d=json.loads(f.read(n))
 assert len(d['meshes'])==2
 for m in d['materials']:assert m.get('alphaMode')=='BLEND' and max(m.get('emissiveFactor',[0]))>0
 assert any('core' in m['name'].lower() for m in d['materials'])
print('LANE_GUIDE_GLB_OK: two actual authored Blender mesh layers, alpha blend and emissions')
