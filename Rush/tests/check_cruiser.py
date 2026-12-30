import json,struct,math
from pathlib import Path
P=Path(__file__).resolve().parents[1]
d=json.loads((P/'data/cruiser_reference.json').read_text())
with open(P/'assets/models/cruiser_cockpit.glb','rb') as f:
 magic,version,length=struct.unpack('<4sII',f.read(12));assert magic==b'glTF'
 n,t=struct.unpack('<II',f.read(8));j=json.loads(f.read(n));n,t=struct.unpack('<II',f.read(8));buf=f.read(n)
results=[]
for spec in d['mirrors']:
 node=next(n for n in j['nodes'] if n['name']==spec['name']);mesh=j['meshes'][node['mesh']]
 ap=mesh['primitives'][0]['attributes'];assert 'TEXCOORD_0' in ap
 a=j['accessors'][ap['POSITION']];v=j['bufferViews'][a['bufferView']]
 start=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',12)
 pts=[struct.unpack_from('<fff',buf,start+i*stride) for i in range(a['count'])]
 center=tuple(sum(p[k] for p in pts)/len(pts) for k in range(3))
 e=(spec['position'][0],spec['position'][2],-spec['position'][1])
 error=math.dist(center,e);assert error<0.001,(spec['name'],center,e)
 results.append({'name':spec['name'],'anchor_residual_m':error,'uv':True})
for name in ['SteeringWheelRig','SpeedNeedleRig','WarningIndicatorLeft','WarningIndicatorRight','WarningLensLeft','WarningLensRight']:
 assert any(n['name']==name for n in j['nodes']),name
out={'result':'PASS','mirrors':results,'rigs':'found','limits':'Physical anchor and UV check only; not GPU/device visual evidence.'}
(P/'data/cruiser_audit.json').write_text(json.dumps(out,indent=2)+'\n')
print('CRUISER_MIRROR_OK: two physical UV surfaces, steering/instrument rigs, four warning lenses')
