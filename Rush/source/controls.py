"""Build cockpit additions and render the parked vehicle from the landscape eye."""
import bpy as b,sys,json,math
from math import sin,cos,pi,radians,tan
from mathutils import Vector as V, Matrix
from pathlib import Path
P=Path(__file__).resolve().parents[1]
out=Path(sys.argv[-2]).resolve()
out.mkdir(exist_ok=True)
bike=sys.argv[-1]=='bike'
key='bike' if bike else 'cab'
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.unit_settings.system='METRIC'
def material(name,c,rough=.55,metal=0,em=0):
 m=b.data.materials.new(name);m.use_nodes=True
 p=m.node_tree.nodes['Principled BSDF']
 p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 if em:p.inputs['Emission Color'].default_value=(*c,1);p.inputs['Emission Strength'].default_value=em
 return m
leather=material('Grained glove',(.019,.023,.028) if bike else (.048,.114,.129),.68)
pad=material('Glove panels',(.05,.061,.077) if bike else (.026,.066,.077),.46)
alloy=material('Machined alloy',(.38,.425,.45),.3,.83)
black=material('Graphite satin',(.014,.017,.022),.39,.3)
white=material('Dial ivory',(.84,.89,.81),.42,0,.35)
red=material('Cutoff lacquer',(.84,.061,.019),.42,0,.6)
buff={}
def mesh(m,verts,faces):
 vs,fs=buff.setdefault((section,m),([],[]));base=len(vs);vs.extend(verts);fs.extend(tuple(base+i for i in face) for face in faces)
def swept(m,points,widths,n=9,closed=False):
 pts=list(map(V,points));vs=[];fs=[];u=None
 for j,c in enumerate(pts):
  tangent=(pts[(j+1)%len(pts) if closed else min(j+1,len(pts)-1)]-pts[j-1 if closed else max(0,j-1)]).normalized()
  u=tangent.orthogonal().normalized() if u is None else (u-tangent*tangent.dot(u)).normalized()
  v=tangent.cross(u)
  r=widths[j] if type(widths)==list else widths
  vs.extend(c+r*(u*cos(i*2*pi/n)+v*sin(i*2*pi/n)) for i in range(n))
  if j or closed:
   for i in range(n):
    a=(j-1)%len(pts)*n;d=j*n;t=(i+1)%n;fs.append((a+i,a+t,d+t,d+i))
 if not closed:fs.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
 mesh(m,vs,fs)
def oval(m,c,r,rot=0):
 vs=[];fs=[];N=14
 for j in range(9):
  a=-1.553+j*3.106/8
  for i in range(N):
   t=i*2*pi/N
   vs.append(V(c)+Matrix.Rotation(rot,3,'Z')@V((r[0]*cos(t)*cos(a),r[1]*sin(t)*cos(a),r[2]*sin(a))))
   if j:
    x=(j-1)*N+i;y=(j-1)*N+(i+1)%N;fs.append((x,y,y+N,x+N))
 fs.extend([tuple(reversed(range(N))),tuple(range(8*N,9*N))]);mesh(m,vs,fs)
def ring(m,c,u,v,r,w,N=56):
 swept(m,[c+r*(u*cos(i*2*pi/N)+v*sin(i*2*pi/N)) for i in range(N)],w,6,True)
section='Grip'
X=V((1,0,0));Y=V((0,1,0));Z=V((0,0,1))
for k in [-1,1]:
 if bike:
  oval(leather,(k*.553,-.302,.077),(.084,.064,.056),-k*.68)
  oval(pad,(k*.55,-.321,.114),(.07,.046,.023),-k*.68)
  for j in range(4):
   x=k*(.497+j*.035);y=-.202-j*.03
   swept(leather,[(x-.019*k,y-.068,.118),(x,y-.024,.13),(x+.008*k,y+.01,.107),(x+.01*k,y+.019,.075),(x+.008*k,y+.006,.052),(x,y-.009,.05)],[.012,.017,.016,.015,.012,.004])
   oval(pad,(x,y-.036,.133),(.018,.026,.013),-k*.64)
  swept(leather,[(k*.516,-.32,.07),(k*.474,-.284,.056),(k*.46,-.224,.065),(k*.473,-.207,.083)],[.025,.022,.016,.006])
  swept(pad,[(k*.55,-.324,.073),(k*.545,-.358,.066),(k*.543,-.38,.06)],[.061,.063,.052],16)
  for j in range(4):
   x=k*(.497+j*.035);y=-.202-j*.03
   swept(pad,[(x-k*.02,y-.057,.138),(x,y-.032,.144),(x+.006*k,y-.014,.129)],.006)
  ring(black,V((k*.545,-.362,.065)),X,Z,.061,.004,28)
  for z in [.027,.074]:
   ring(alloy,V((k*.42,-.211,z)),X,Z,.005,.001,12)
  for j in range(6):
   a=(.508+.013*j)*k
   swept(white,[(a,-.336,.132-.001*j),(a+.006*k,-.334,.132-.001*j)],.0012,5)
 else:
  oval(leather,(k*.17,-.042,.01),(.047,.054,.064),k*.18)
  oval(pad,(k*.176,-.081,.011),(.037,.018,.048),k*.22)
  for j in range(4):
   z=-.033+.024*j;y=.28*z
   x=k*(.163-.003*abs(j-1))
   swept(leather,[(x+k*.012,y-.055,z),(x+k*.036,y-.026,z),(x+k*.039,y+.005,z),(x+k*.024,y+.03,z),(x,y+.035,z),(x-k*.016,y+.02,z)],[.014,.014,.013,.012,.011,.005])
   oval(pad,(x+.032*k,y-.034,z),(.017,.016,.012))
  swept(leather,[(k*.15,-.067,.006),(k*.13,-.05,.034),(k*.119,-.021,.051),(k*.133,.007,.057)],[.025,.02,.016,.006])
  swept(pad,[(k*.175,-.058,-.018),(k*.185,-.089,-.042),(k*.19,-.099,-.05)],[.045,.048,.043],16)
  ring(black,V((k*.187,-.091,-.044)),X,V((0,-.61,.79)),.046,.003,28)
  swept(alloy,[(k*.061,-.042,.006),(k*.087,-.032,.018),(k*.118,-.017,.039)],.003)
  for j in range(7):
   z=-.018+j*.008
   swept(white,[(k*.162,-.098,z),(k*.162,-.098,z+.004)],.00085,5)
if not bike:
 up=V((0,sin(radians(16)),cos(radians(16))));normal=X.cross(up)
 for i in range(104):
  a=2*pi*i/104
  if abs(sin(a))<.33:continue
  swept(pad,[normal*.0232+.150*(X*cos(t)+up*sin(t)) for t in [a,a+.032]],.0015,5)
 ring(alloy,normal*.078,X,up,.025,.002)
 swept(black,[normal*.055,normal*.079],.023,32)
section='Panel'
E=V(json.loads((P/'data'/('cruiser_reference.json' if bike else 'carry_reference.json')).read_text())['eye'])
axis=(E-V((-.125,.56,1.4))).normalized() if bike else -Y
up=axis.cross(X).normalized();right=up.cross(axis)
labels=[]
for tach in range(2 if bike else 1):
 c=V((.125 if tach else -.125,.56,1.4)) if bike else V((.367,.241,1.143))
 c+=axis*(.038 if bike else .01)
 r=(.091 if tach else .098) if bike else .069
 ring(black,c,right,up,r,.0032)
 ring(alloy,c+axis*.001,right,up,r-.003,.0013)
 count=12 if tach else (15 if bike else 16)
 for j in range(count*2+1):
  a=radians(-130+260*j/(2*count));v=right*sin(a)+up*cos(a)
  if j%2:
   swept(red if tach and j>=19 else white,[c+v*r*.847,c+v*r*.905],.00078,5)
  if tach and j%6==0:labels.append((str(j//3),c+v*.052,.013))
 labels.append(('×1000 RPM' if tach else 'km/h',c-up*r*.39,.008 if bike else .0065))
 if tach:swept(black,[c,c+axis*.015],.009,24)
if not bike:
 for k in [-1,1]:
  for z in [1.087,1.197]:
   c=V((.367+.187*k,.255,z))
   ring(alloy,c,X,Z,.004,.0009,12)
   swept(black,[c-X*.003,c+X*.003],.001,6)
for (section,m),(v,f) in buff.items():
 me=b.data.meshes.new(m.name);me.from_pydata(v,[],f);me.update();me.materials.append(m)
 o=b.data.objects.new(section+' '+m.name,me);s.collection.objects.link(o)
 for face in me.polygons:face.use_smooth=len(face.vertices)==4
for text,pos,size in labels:
 b.ops.object.text_add(location=pos)
 o=b.context.object;o.data.body=text;o.data.align_x='CENTER';o.data.align_y='CENTER';o.data.size=size;o.data.resolution_u=3
 o.rotation_euler=axis.to_track_quat('Z','Y').to_euler();o.data.materials.append(white)
 b.ops.object.convert(target='MESH');o.name='Panel lettering'
b.ops.object.select_all(action='DESELECT')
letters=[o for o in s.objects if o.name.startswith('Panel lettering')]
for o in letters:o.select_set(True)
b.context.view_layer.objects.active=letters[0];b.ops.object.join();b.ops.object.transform_apply(location=True,rotation=True,scale=True)
custom=list(s.objects)
b.ops.wm.save_as_mainfile(filepath=str(out/(key+'_controls.blend')))
def load(n):
 old=set(s.objects);b.ops.import_scene.gltf(filepath=str(P/'assets/models'/(n+'.glb')))
 return [o for o in s.objects if o not in old]
cab=load('cruiser_cockpit' if bike else 'carry_cockpit')
rig=next(o for o in cab if o.name=='SteeringWheelRig')
for o in custom:
 if o.name.startswith('Grip'):o.matrix_world=rig.matrix_world@o.matrix_world
for o in cab:
 if o.name.startswith(('Finger','Palm','Thumb','Gloved palm','Knuckle glove','ExteriorRiderRig')) or (o.parent and o.parent.name.startswith('ExteriorRiderRig')):o.hide_render=True
 if 'windscreen' in o.name.lower():
  m=o.active_material;m.use_nodes=True
  p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Alpha'].default_value=.13
 if o.name.startswith('MirrorSurface'):
  m=o.active_material.node_tree.nodes.get('Principled BSDF');m.inputs['Metallic'].default_value=1;m.inputs['Roughness'].default_value=.07
# Parked reference, matching idle RPM and the in-game digital readout.
if bike:
 t=next(o for o in cab if o.name=='Tachometer needle')
 a=radians(-130+260*1100/8000);v=right*sin(a)+up*cos(a)
 t.location=V((.125,.56,1.4))+axis*.049+v*.036
 t.rotation_mode='XYZ';t.rotation_euler=v.to_track_quat('Z','Y').to_euler();t.scale.z=.072
 for text,z,size in [('0',1.295,.023),('km/h',1.278,.009)]:
  b.ops.object.text_add(location=(0,.504,z));o=b.context.object;o.data.body=text;o.data.size=size;o.data.align_x='CENTER';o.data.align_y='CENTER';o.rotation_euler=(E-o.location).to_track_quat('Z','Y').to_euler();o.data.materials.append(white)
for n in ['hospital_destination','arrival']:
 for o in load(n):
  if not o.parent:o.location+=V((32,-65,0))
  if o.name.startswith('Icosphere'):o.hide_render=True
origin=json.loads((P/'data/destinations_osm.json').read_text())['facility_origin']
for o in load('osm_corridor_v063'):
 if not o.parent:o.location+=V((32-origin[0],origin[1]-65,0))
# Stage rear traffic along the actual private access line in project coordinates.
route=json.loads((P/'data/destinations_osm.json').read_text())['branch_points']
for n,y in [('carry_pickup',-6),('escort',-14)]:
 station=65-origin[1]+y
 a,bp=next((a,bp) for a,bp in zip(route,route[1:]) if a[1]<=station<=bp[1])
 slope=(bp[0]-a[0])/(bp[1]-a[1])
 x=a[0]+(station-a[1])*slope+32-origin[0]
 placement=Matrix.Translation(V((x,y,.035)))@Matrix.Rotation(-math.atan(slope),4,'Z')
 for o in load(n):
  if not o.parent:o.matrix_world=placement@o.matrix_world
s.world=b.data.worlds.new('Daylight');s.world.use_nodes=True
bg=s.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.53,.68,.89,1);bg.inputs[1].default_value=.65
b.ops.object.light_add(type='SUN');sun=b.context.object;sun.data.energy=3;sun.data.color=(1,.81,.63);sun.data.angle=.065
sun.rotation_euler=V((-1,-.35,-.52)).to_track_quat('-Z','Y').to_euler()
b.ops.object.light_add(type='AREA',location=(0,-.36,1.7));l=b.context.object;l.data.energy=2.5 if bike else 5;l.data.size=.85
l.rotation_euler=(V((0,.25,1.12))-l.location).to_track_quat('-Z','Y').to_euler()
b.ops.object.camera_add(location=E);s.camera=b.context.object
a=radians(0 if bike else 11.3);s.camera.rotation_euler=V((-sin(a),cos(a),-tan(radians(9 if bike else 12)))).to_track_quat('-Z','Y').to_euler()
s.camera.data.sensor_fit='HORIZONTAL';s.camera.data.angle=radians(92 if bike else 98);s.camera.data.clip_start=.035
s.render.engine='CYCLES';s.cycles.samples=32;s.cycles.use_denoising=False;s.cycles.max_bounces=4
# Reference-only rear views corresponding to the game's five viewport cameras.
front=s.camera
fixture=json.loads((P/'data'/('cruiser_reference.json' if bike else 'carry_reference.json')).read_text())
hidden={o:o.hide_render for o in cab+custom}
for o in hidden:o.hide_render=True
s.cycles.samples=5
for i,spec in enumerate(fixture['mirrors']):
 b.ops.object.camera_add(location=spec['position'])
 rear=b.context.object;s.camera=rear
 rear.rotation_euler=V(spec['rear_direction']).to_track_quat('-Z','Y').to_euler()
 rear.data.sensor_fit='HORIZONTAL';rear.data.angle=radians(72 if bike else (60 if not i else 78))
 s.render.resolution_x=320
 s.render.resolution_y=round(320*spec['size'][1]/spec['size'][0])
 path=out/(key+'_rear_'+str(i)+'.png')
 s.render.filepath=str(path);b.ops.render.render(write_still=True)
 m=material('Rear view '+str(i),(.1,.1,.1));nodes=m.node_tree.nodes;links=m.node_tree.links
 texture=nodes.new('ShaderNodeTexImage');texture.image=b.data.images.load(str(path))
 uv=nodes.new('ShaderNodeTexCoord');flip=nodes.new('ShaderNodeMapping')
 flip.inputs['Scale'].default_value=(-1,1,1);flip.inputs['Location'].default_value=(1,0,0)
 links.new(uv.outputs['UV'],flip.inputs['Vector']);links.new(flip.outputs['Vector'],texture.inputs['Vector'])
 emit=nodes.new('ShaderNodeEmission');emit.inputs['Strength'].default_value=.87
 links.new(texture.outputs['Color'],emit.inputs['Color'])
 links.new(emit.outputs[0],nodes['Material Output'].inputs['Surface'])
 obj=next(o for o in cab if o.name==spec['name'])
 obj.data.materials.clear();obj.data.materials.append(m)
for o,state in hidden.items():o.hide_render=state
s.camera=front;s.cycles.samples=20
s.render.resolution_x=1024;s.render.resolution_y=576;s.render.resolution_percentage=100
s.render.filepath=str(out/(key+'.png'));b.ops.render.render(write_still=True)
b.ops.object.select_all(action='DESELECT')
for o in custom:
 if o.name.startswith('Grip'):o.matrix_world=Matrix.Identity(4)
 o.select_set(True)
b.context.view_layer.objects.active=custom[0]
b.ops.export_scene.gltf(filepath=str(out/(key+'_controls.glb')),use_selection=True,export_apply=True,export_animations=False)
