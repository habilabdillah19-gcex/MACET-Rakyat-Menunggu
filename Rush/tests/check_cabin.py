"""Checks the authored GLB mirror surfaces use physical anchor coordinates and projected view."""
import json,struct,math
from pathlib import Path
P=Path(__file__).resolve().parents[1]
d=json.loads((P/'data/carry_reference.json').read_text())
with open(P/'assets/models/carry_cockpit.glb','rb') as f:
 magic,v,L=struct.unpack('<4sII',f.read(12));assert magic==b'glTF'
 n,t=struct.unpack('<II',f.read(8));j=json.loads(f.read(n));n,t=struct.unpack('<II',f.read(8));bin=f.read(n)
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def norm(a):return tuple(x/math.sqrt(dot(a,a)) for x in a)
def godot(v):return (v[0],v[2],-v[1])
def project(xy,portrait,glance=0):
 yaw=math.radians((17 if portrait else 11.3)+glance);pitch=math.radians(10 if portrait else 12)
 forward=(-math.sin(yaw)*math.cos(pitch), math.sin(-pitch),-math.cos(yaw)*math.cos(pitch))
 right=norm(cross(forward,(0,1,0)));up=cross(right,forward)
 v=sub(godot(xy),godot(d['eye']));depth=dot(v,forward)
 aspect=9/16 if portrait else 16/9
 vtan=math.tan(math.radians(95)/2) if portrait else math.tan(math.radians(98)/2)/aspect
 htan=vtan*aspect
 return (.5+dot(v,right)/(2*depth*htan),.5-dot(v,up)/(2*depth*vtan))
out=[]
for spec in d['mirrors']:
 node=next(n for n in j['nodes'] if n['name']==spec['name']);mesh=j['meshes'][node['mesh']]
 a=j['accessors'][mesh['primitives'][0]['attributes']['POSITION']];v=j['bufferViews'][a['bufferView']]
 start=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',12)
 pts=[struct.unpack_from('<fff',bin,start+i*stride) for i in range(a['count'])]
 center=tuple(sum(p[i] for p in pts)/len(pts) for i in range(3))
 expected=godot(spec['position']);err=math.sqrt(dot(sub(center,expected),sub(center,expected)))
 assert err<.001,(spec['name'],err)
 l=project(spec['position'],False);p=project(spec['position'],True)
 out.append({'name':spec['name'],'mesh_anchor_error_m':err,'landscape_screen_center':l,'portrait_screen_center':p,'portrait_glance_right_screen_center':project(spec['position'],True,-38)})
assert out[1]['landscape_screen_center'][0]<.22
assert out[2]['landscape_screen_center'][0]>.78
assert .35<out[0]['landscape_screen_center'][0]<.6
assert out[1]['portrait_screen_center'][0]<.19
assert 0<out[2]['portrait_glance_right_screen_center'][0]<1
(P/'data/cabin_audit.json').write_text(json.dumps({'result':'PASS','limit':'Numerical anchor/ideal pinhole projection not a Godot GPU screenshot or CAD survey; far-side mirror naturally cropped in portrait; swipe to glance.','mirrors':out},indent=2))
print('CABIN_MIRROR_OK: 3 physically mounted surfaces; landscape both edges, center near midpoint; portrait glance to far side')
print(json.dumps(out,indent=2))
