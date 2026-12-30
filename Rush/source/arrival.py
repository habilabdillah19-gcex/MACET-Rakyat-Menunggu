"""blender -b -P source/arrival.py -- STAGING. Reference files used only for the studio preview."""
import bpy as b, random, sys, math
from mathutils import Vector
from math import sin,cos,pi
from pathlib import Path
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[-1]).resolve()
out.mkdir(exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.unit_settings.system='METRIC'
rng=random.Random(667)
def mat(name,c,r=.55,metal=0,e=0):
 m=b.data.materials.new(name);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=(*c,1)
 p.inputs['Roughness'].default_value=r
 p.inputs['Metallic'].default_value=metal
 if e:
  p.inputs['Emission Color'].default_value=(*c,1)
  p.inputs['Emission Strength'].default_value=e
 return m
steel=mat('Graphite',(.033,.044,.05),.27,.6)
bronze=mat('Champagne',(.42,.23,.095),.36,.65)
led=mat('Linear LED',(1,.66,.32),.32,0,4)
stone=mat('Basalt',(.11,.12,.125),.77)
green=mat('Evergreen',(.026,.115,.037),.49)
lime=mat('New growth',(.12,.255,.047),.46)
groups={}
def geo(group,m,vs,fs):
 v,f=groups.setdefault((group,m),([],[]));n=len(v);v.extend(vs)
 f.extend(tuple(n+i for i in face) for face in fs)
layer='Detail'
def box(m,x,y,z,w,d,h):
 geo(layer,m,[(x+a*w/2,y+t*d/2,z+c*h/2) for c in [-1,1] for a,t in [(-1,-1),(1,-1),(1,1),(-1,1)]],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])
# Solar fins and sill flashings sit outside the original glazing.
for z in (1.7,4.7,7.2,11.8):
 y=84.63 if z<10 else 88.71
 for i in range(9):
  x=-42+i*2.5
  if z==1.7 and abs(x+32)<4:continue
  box(steel,x,y,z-.89,2.19,.38,.055)
  box(steel,x,y,z+.91,2.21,.57,.06)
  for j in [-1,1]:box(bronze,x+j*1.085,y,z,.056,.31,1.81)
  box(steel,x,y+.047,z+.45,2.02,.055,.035)
for x in [-43.77,-20.23]:
 for k in range(-3,4):box(bronze,x+k*.175,84.61,4.31,.07,.44,7.89)
# Canopy underside, inset linear light rails and steel column guards.
for k in range(57):
 x=-37.6+k*.2
 box(led if k in (10,18,38,46) else bronze,x,80.88,3.466,.085,7.35,.075)
for x in [-37.5,-26.5]:
 box(steel,x,77.2,.335,.45,.45,.565)
 box(bronze,x,77.2,.63,.46,.46,.039)
 for z in [1.15,2.25,3.35]:box(steel,x,77.2,z,.404,.404,.022)
for z in [3.362,4.072]:box(steel,-32,76.113,z,11.94,.2,.062)
box(led,-32,76.005,3.367,10.58,.028,.018)
for side in [-1,1]:
 for k in range(6):box(bronze,-32+side*(5.36+.098*k),76.08,3.72,.042,.24,.615)
# Full height sliding entrance, threshold and recessed track.
box(steel,-32,84.27,3.235,5.35,.31,.29)
box(led,-32,84.11,3.135,4.93,.038,.035)
box(stone,-32,84.48,.263,5.12,.36,.42)
for x in [-34.46,-33.27,-32,-30.73,-29.54]:box(steel,x,84.23,1.6,.074,.132,3.025)
for z in [.51,1.15,1.22,2.99]:box(bronze,-32,84.255,z,4.99,.067,.036)
for x in [-32.15,-31.85]:box(bronze,x,84.105,1.34,.042,.08,.82)
# Drainage and expansion joints lie below the route markings.
for x in [-39.18,-24.82]:
 box(steel,x,75.8,.049,.23,17.4,.002)
 for k in range(88):box(stone,x,67.2+k*.195,.051,.219,.097,.002)
for x in [-37,-34.5,-32,-29.5,-27]:box(stone,x,76,.049,.012,17.9,.001)
for y in range(68,85,3):box(stone,-32,y,.049,14.97,.012,.001)
# Folded, tapering leaves confined to the two existing planters.
for x in [-43,-21]:
 box(steel,x,81.7,.697,3.09,2.09,.081)
 for j in range(16):
  ox=x+rng.uniform(-1.24,1.24);oy=81.7+rng.uniform(-.72,.72)
  for k in range(11):
   angle=k*2.4+j;L=rng.uniform(.45,1.14);H=rng.uniform(.62,2.18)
   vs=[];fs=[]
   for q in range(6):
    t=q/5;rad=L*t**1.5
    w=.083*sin(pi*(.04+.95*t))**.6
    for a in [-1,0,1]:
     vs.append((ox+cos(angle)*rad-sin(angle)*a*w,oy+sin(angle)*rad+cos(angle)*a*w,.742+H*(1.55*t-.66*t*t)+abs(a)*w*.5))
    if q:
     for n in [3*q-3,3*q-2]:fs.append((n,n+3,n+4,n+1))
   geo('Foliage',rng.choice([green,green,lime]),vs,fs)
# Landscaped perimeter on the non-drivable side of each planting strip.
for side in [-1,1]:
 x=-32+side*12.9
 box(stone,x,75,.39,1.55,18,.96)
 box(steel,x,75,.89,1.62,18,.055)
 for k in range(4):
  y=68.2+4.12*k
  h=rng.uniform(3.2,5.65)
  vs=[];fs=[]
  for j in range(7):
   for i in range(8):
    a=2*pi*i/8;r=.155-.008*j
    vs.append((x+cos(a)*r+.36*(j/6)**2,y+sin(a)*r,.88+h*j/6))
    if j:
     n=j*8+i;t=j*8+(i+1)%8;fs.append((n-8,t-8,t,n))
  geo('Foliage',stone,vs,fs)
  for j in range(17):
   a=2.399*j;L=rng.uniform(2,3.22);rise=1.89-j*.19
   vs=[];fs=[]
   for n in range(10):
    t=n/9;rad=t*L;z=.87+h+rise*t+3.34*t*(1-t)
    center=Vector((x+.36+cos(a)*rad,y+sin(a)*rad,z))
    for q in [-1,1]:
     vs.append(tuple(center+Vector((-sin(a)*q*.036,cos(a)*q*.036,0))))
    if n:fs.append((2*n-2,2*n,2*n+1,2*n-1))
   for n in range(1,10):
    c=Vector(vs[2*n]).lerp(Vector(vs[2*n+1]),.5)
    for q in [-1,1]:
     width=.47*sin(pi*n/10)**.61
     end=c+Vector((cos(a)*.38-sin(a)*q*width,sin(a)*.38+cos(a)*q*width,-.32))
     i=len(vs);vs.extend([tuple(c),tuple(end),tuple(c+Vector((cos(a)*.24,sin(a)*.24,.074-.022*n)))])
     fs.append((i,i+1,i+2))
   geo('Foliage',rng.choice([green,green,lime]),vs,fs)
# Exterior trim uses the existing ambulance local origin. No additional lights.
layer='Ambulance'
red=mat('Reflective red',(.56,.014,.011),.34,.14)
ivory=mat('Safety silver',(.72,.73,.69),.29,.4)
box(steel,0,-2.025,.596,1.68,.165,.105)
box(steel,0,-2.094,.738,.415,.035,.145)
box(ivory,0,-2.115,.74,.358,.02,.096)
for side in [-1,1]:
 box(steel,side*.399,-1.999,1.741,.535,.008,.484)
 box(steel,side*.793,-2.006,1.39,.021,.029,1.49)
 box(red,side*.651,-2.024,2.051,.191,.048,.072)
 box(steel,side*.72,-2.028,.84,.121,.05,.343)
 for j,m in enumerate([red,ivory,red]):
  box(m,side*.72,-2.058,.737+.101*j,.091,.025,.083)
 for z in [.97,1.79]:
  box(steel,side*.779,-2.035,z,.084,.052,.114)
  box(ivory,side*.779,-2.067,z,.029,.018,.12)
 for j in range(9):
  box(red if j%2==0 else ivory,side*.847,-1.82+.222*j,.72,.026,.214,.062)
 for y in [-1.58]:
  box(red,side*.847,y,1.711,.035,.21,.07)
  box(red,side*.849,y,1.711,.036,.07,.21)
 box(steel,side*.851,-.31,1.432,.028,.91,.03)
 box(steel,side*.851,-.31,1.96,.028,.91,.03)
 box(steel,side*.846,-.75,2.155,.029,2.38,.035)
box(steel,0,-2.007,1.382,.021,.014,1.481)
for (group,m),(v,f) in groups.items():
 mesh=b.data.meshes.new(m.name);mesh.from_pydata(v,[],f);mesh.update();mesh.materials.append(m)
 o=b.data.objects.new(group+' '+m.name,mesh);s.collection.objects.link(o)
 if group!='Foliage':
  bevel=o.modifiers.new('Edge highlights','BEVEL');bevel.width=.006;bevel.segments=1
  o.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
 else:
  for face in mesh.polygons:face.use_smooth=True
b.ops.wm.save_as_mainfile(filepath=str(out/'arrival.blend'))
parts=[o for o in s.objects if not o.name.startswith('Ambulance')]
trim=[o for o in s.objects if o.name.startswith('Ambulance')]
for o in trim:o.location=(-32,73,.05)
def reference(name):
 path=root/'source'/(name+'.blend')
 if path.exists():
  with b.data.libraries.load(str(path)) as (src,dst):dst.objects=src.objects
  for o in dst.objects:
   if o:s.collection.objects.link(o)
  return [o for o in dst.objects if o]
 old=set(s.objects)
 model='ambulance_exterior' if name.startswith('Fictional') else name
 b.ops.import_scene.gltf(filepath=str(root/'assets/models'/(model+'.glb')))
 return list(set(s.objects)-old)
hospital=reference('hospital_destination')
for o in hospital:
 if o.name.startswith('Glazed window') or o.name.startswith('Reception entry') or o.name.startswith('Side window'):
  p=o.active_material.node_tree.nodes.get('Principled BSDF')
  p.inputs['Base Color'].default_value=(.038,.094,.12,1);p.inputs['Metallic'].default_value=.65;p.inputs['Roughness'].default_value=.14
 if o.name.startswith('Urban planting') or o.name.startswith('Icosphere'):o.hide_render=True
car=reference('Fictional-Ambulance-Exterior')
for o in car:
 if o.name.startswith("Vehicle type label"):
  o.rotation_mode="XYZ";o.rotation_euler=(pi/2,0,0);o.scale*=1.24
 if not o.parent:o.location+=Vector((-32,73,.05))
floor=mat('Paving',(.29,.30,.31),.58)
tree=floor.node_tree;p=tree.nodes.get('Principled BSDF')
coords=tree.nodes.new('ShaderNodeTexCoord')
noise=tree.nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=17
tree.links.new(coords.outputs['Object'],noise.inputs['Vector'])
bump=tree.nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.4;bump.inputs['Distance'].default_value=.012
tree.links.new(noise.outputs['Fac'],bump.inputs['Height']);tree.links.new(bump.outputs['Normal'],p.inputs['Normal'])
def slab(x,y,z,w,d,m):
 b.ops.mesh.primitive_plane_add(size=1,location=(x,y,z));o=b.context.object;o.scale=(w,d,1);o.data.materials.append(m)
slab(-32,78,.048,15,22,floor);slab(-32,78,-.08,450,450,stone)
paint=mat('Bay ochre',(.83,.45,.04))
for x in [-34.6,-29.4]:slab(x,74,.055,.14,8,paint)
for y in [70,78]:slab(-32,y,.055,5.2,.14,paint)
for x in range(-34,-29):slab(x,84,.055,.55,1.8,mat('Paint',(.73,.71,.68)))
s.world=b.data.worlds.new('Late afternoon');s.world.use_nodes=True
w=s.world.node_tree;sky=w.nodes.new('ShaderNodeTexSky');sky.sun_elevation=.235;sky.sun_rotation=3.9;sky.sun_disc=False
w.links.new(sky.outputs[0],w.nodes['Background'].inputs[0]);w.nodes['Background'].inputs[1].default_value=.24
b.ops.object.light_add(type='SUN');sun=b.context.object;sun.data.energy=3.6;sun.data.angle=.05;sun.data.color=(1,.72,.48);sun.rotation_euler=Vector((.75,1,-.54)).to_track_quat('-Z','Y').to_euler()
for x in [-35,-29]:
 b.ops.object.light_add(type='AREA',location=(x,78,3.36));l=b.context.object;l.data.energy=95;l.data.size=3;l.data.color=(1,.68,.4)
b.ops.object.camera_add(location=(-26.25,65.5,1.65));s.camera=b.context.object
s.camera.rotation_euler=(Vector((-32.5,78,3.05))-s.camera.location).to_track_quat('-Z','Y').to_euler()
s.camera.data.lens=24
s.render.engine='CYCLES';s.cycles.samples=32;s.cycles.max_bounces=4;s.cycles.use_denoising=False
s.render.resolution_x=1152;s.render.resolution_y=720;s.render.resolution_percentage=100
s.render.filepath=str(out/'Arrival.png')
b.ops.render.render(write_still=True)
for o in trim:o.location=(0,0,0)
b.ops.object.select_all(action='DESELECT')
for o in parts:o.select_set(True)
b.context.view_layer.objects.active=parts[0]
b.ops.export_scene.gltf(filepath=str(out/'arrival.glb'),use_selection=True,export_apply=True,export_yup=True,export_animations=False)

b.ops.object.select_all(action='DESELECT')
for o in trim:o.select_set(True)
b.context.view_layer.objects.active=trim[0]
b.ops.export_scene.gltf(filepath=str(out/'ambulance_trim.glb'),use_selection=True,export_apply=True,export_yup=True,export_animations=False)
