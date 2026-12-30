"""Blender 4.3.2: blender -b -P source/fleet.py -- ../stage
Metres, forward +Y. Original traffic vehicles. Pickup reuses the RUSH cab-over.
"""
import bpy as b, math, sys, json
from pathlib import Path
from mathutils import Vector as V, Matrix
from math import sin,cos,pi
P=Path(__file__).resolve().parents[1]
out=Path(sys.argv[-1]).resolve();out.mkdir(exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene;s.unit_settings.system='METRIC'
def mat(name,c,r=.42,m=0,e=0):
 a=b.data.materials.new(name);a.use_nodes=True
 p=a.node_tree.nodes['Principled BSDF']
 p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=r;p.inputs['Metallic'].default_value=m
 if e:p.inputs['Emission Color'].default_value=(*c,1);p.inputs['Emission Strength'].default_value=e
 if name.startswith('Paint'):p.inputs['Coat Weight'].default_value=.32
 return a
black=mat('Graphite',(.014,.018,.024),.5)
steel=mat('Brushed alloy',(.4,.44,.49),.27,.7)
glass=mat('Smoked glazing',(.022,.051,.073),.16,.42)
tail=mat('Tail lamp',(.56,.006,.003),.25,.1,.32)
head=mat('Headlight',(.87,.91,.96),.2,.16,.32)
amber=mat('Amber reflector',(.86,.225,.014),.27,.1)
white=mat('Enamel',(.69,.73,.74),.51,.12)
rubber=mat('Wheel composite',(.1,.1,.1),.52,.22)
vc=rubber.node_tree.nodes.new('ShaderNodeVertexColor');vc.layer_name='Finish'
rubber.node_tree.links.new(vc.outputs[0],rubber.node_tree.nodes['Principled BSDF'].inputs[0])
dark=(.013,.016,.019);silver=(.48,.53,.58);rim=(.074,.087,.1)
def geo(m,v,f,ax=None,col=dark):
 pts,faces,colors=groups.setdefault((m,ax),([],[],[]));k=len(pts)
 pts.extend(v);colors.extend([(*col,1)]*len(v));faces.extend([tuple(k+i for i in face) for face in f])
def quad(m,*pts):geo(m,pts,[(0,1,2,3)])
def box(m,x,y,z,w,d,h,ax=None,col=dark):
 geo(m,[(x+i*w/2,y+j*d/2,z+k*h/2) for k in [-1,1] for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],ax,col)
def line(m,a,c,r):
 a,c=V(a),V(c);n=(c-a).normalized();u=n.orthogonal().normalized();v=n.cross(u)
 geo(m,[p+r*(u*cos(i*pi/3)+v*sin(i*pi/3)) for p in [a,c] for i in range(6)],[(i,(i+1)%6,(i+1)%6+6,i+6) for i in range(6)])
def shell(m,rows):
 vs=[];fs=[]
 for j,(z,w,y0,y1,cut) in enumerate(rows):
  vs.extend([(x,y,z) for x,y in [(-w+cut,y0),(w-cut,y0),(w,y0+cut),(w,y1-cut),(w-cut,y1),(-w+cut,y1),(-w,y1-cut),(-w,y0+cut)]])
  if j:
   for i in range(8):
    a=(j-1)*8+i;d=(j-1)*8+(i+1)%8;fs.append((a,d,d+8,a+8))
 fs.extend([tuple(reversed(range(8))),tuple(range(len(vs)-8,len(vs)))])
 geo(m,vs,fs)
def axle(name,y,r,w):
 # A pair of wheels share one mesh and a true axle-centred rotation pivot.
 pivots[name]=(0,y,r)
 for side in (-1,1):
  def pt(d,rad,a):return (side*(w+d*r),y+rad*r*cos(a),r+rad*r*sin(a))
  profile=[(-.57,.01),(-.57,.89),(-.49,.986),(-.38,1),(-.12,1),(-.027,.96),(0,.84),(-.005,.69),(.01,.665),(-.018,.606),(-.09,.585),(-.10,.04)]
  for j,((d1,r1),(d2,r2)) in enumerate(zip(profile,profile[1:])):
   c=dark if j<7 else silver if j<9 else rim
   v=[pt(d,rad,k*pi/14) for d,rad in [(d1,r1),(d2,r2)] for k in range(28)]
   fs=[(k,(k+1)%28,(k+1)%28+28,k+28) for k in range(28)]
   geo(rubber,v,fs if side>0 else [f[::-1] for f in fs],name,c)
  for k in range(10):
   a=k*pi/5
   geo(rubber,[pt(-.015,rad,a+theta) for rad,theta in [(.14,-.27),(.59,-.05),(.59,.114),(.14,.24)]],[(0,1,2,3) if side>0 else (3,2,1,0)],name,silver)
  for rad,d,col in [(.19,.005,rim),(.104,.012,silver)]:
   geo(rubber,[pt(d,rad,k*pi/8) for k in range(16)],[tuple(range(16)) if side>0 else tuple(reversed(range(16)))],name,col)
  for k in range(5):
   x1,y1,z1=pt(.017,.147,k*2*pi/5)
   box(rubber,x1,y1,z1,.013,.019,.019,name,silver)
def arch(side,y,r,w):
 for j in range(12):
  a=j*pi/12;d=(j+1)*pi/12
  x=side*w
  def pos(angle,extra):return (x,y+(r+extra)*cos(angle),r+(r+extra)*sin(angle))
  quad(paint,pos(a,.036),pos(d,.036),(x,y+(r+.036)*cos(d),r*2+.11),(x,y+(r+.036)*cos(a),r*2+.11))
  line(black,pos(a,.037),pos(d,.037),.013)
def plate(y,z):
 f=1 if y>0 else -1
 box(black,0,y,z,.443,.026,.145)
 box(white,0,y+.015*f,z,.396,.007,.104)
 for i in [-.14,-.113,-.043,-.016,.011,.038,.115,.142]:box(black,i,y+.021*f,z,.014,.006,.056)
def roadcar(van):
 r=.324;w=.902
 box(black,0,0,.44,1.36,4.16,.44)
 shell(paint,[(.70,.88,-2.156,2.14,.15),(.796,.907,-2.19,2.18,.16),(.91,.892,-2.165,2.16,.155),(.982,.849,-2.116,2.04,.18)])
 for end in [-1,1]:
  for z,width,offset,h,m in [(.33,1.68,2.12,.124,black),(.529,1.76,2.11,.29,paint),(.69,1.75,2.106,.11,paint)]:
   box(m,0,end*offset,z,width,.15,h)
  box(black,0,end*2.193,.473,1.27,.025,.14)
  box(steel,0,end*2.205,.388,1.5,.012,.017)
  plate(end*2.218,.49)
 for k in (-1,1):
  for y in [-1.385,1.366]:arch(k,y,r,w)
  for a,c in [(-2.105,-1.745),(-1.025,1.006),(1.726,2.105)]:
   box(paint,k*.787,(a+c)/2,.529,.219,c-a,.44)
  box(black,k*.893,0,.328,.041,2.07,.087)
  box(steel,k*.91,0,.373,.018,1.98,.015)
  for y in [-1.02,-.052,1.005]:box(black,k*.901,y,.613,.009,.012,.51)
  for y in [-.882,.086]:box(steel,k*.917,y,.834,.013,.145,.032)
  box(black,k*.627,-2.188,.813,.421,.031,.145)
  for z in [.791,.834]:box(tail,k*.63,-2.209,z,.38,.024,.023)
  box(tail,k*.803,-2.21,.813,.03,.028,.08)
  box(amber,k*.769,-2.209,.863,.11,.012,.013)
  box(tail,k*.663,-2.196,.398,.145,.019,.024)
  box(black,k*.643,2.173,.831,.367,.055,.122)
  box(head,k*.636,2.205,.839,.314,.03,.056)
  box(amber,k*.79,2.208,.839,.04,.023,.074)
  box(black,k*.859,.718,1.039,.112,.163,.089)
  box(glass,k*.865,.634,1.039,.091,.009,.067)
 box(black,0,2.181,.798,.881,.048,.208)
 for j in range(4):box(steel,0,2.208,.737+j*.045,.822,.012,.012)
 z=1.816 if van else 1.427
 rear=-2.044 if van else -1.479
 end=-1.92 if van else -.793
 front=.645 if van else .465
 shell(glass,[(.973,.843,rear,1.264,.107),(z,.702,end,front,.115)])
 shell(paint,[(z-.015,.719,end-.03,front+.018,.119),(z+.047,.69,end+.01,front-.03,.135),(z+.085,.573,end+.13,front-.147,.148)])
 for side in [-1,1]:
  for y1,y2,radius in [(rear+.097,end+.11,.054),(-.14,-.14,.042),(1.146,front-.112,.042)]:
   line(paint if y1!=-.14 else black,(side*.842,y1,.973),(side*.705,y2,z),radius)
  line(steel,(side*.85,rear+.075,.982),(side*.85,1.19,.982),.011)
  if van:
   line(black,(side*.843,-1.1,.98),(side*.705,-1.06,z),.048)
   box(steel,side*.583,-.6,z+.095,.042,2.23,.037)
   box(black,side*.52,-.6,z+.116,.043,2.21,.023)
  else:
   line(paint,(side*.72,rear,.976),(side*.58,end,z),.062)
 box(tail,0,rear-.015,1.008,.364,.034,.028)
 box(paint,0,-2.115,.987,1.53,.059,.045)
 for label,y in [('FrontAxle',1.366),('RearAxle',-1.385)]:axle(label,y,r,.896)
def freight():
 r=.414
 box(black,0,0,.594,1.7,5.65,.34)
 box(white,0,-.853,1.99,2.255,4.045,2.142)
 for k in [-1,1]:
  for z in [.961,3.042]:box(steel,k*1.13,-.855,z,.038,4.07,.085)
  for j in range(21):box(white,k*1.134,-2.795+j*.19,2,.024,.041,2.012)
  for j in range(4):box(steel,k*1.124,-1.38+j*.53,.656,.056,.055,.504)
  for z in [.47,.704]:box(steel,k*1.141,-.556,z,.04,2.08,.063)
  box(steel,k*1.119,-2.881,1.99,.051,.059,2.15)
  box(black,k*.536,-2.888,1.993,1.061,.032,2.009)
  box(white,k*.536,-2.91,1.993,1.019,.022,1.949)
  for j in [.23,.815]:
   box(steel,k*j,-2.927,2,.038,.032,1.99)
   box(black,k*j,-2.937,1.567,.09,.014,.114)
  for z in [1.14,2.04,2.861]:box(steel,k*1.026,-2.932,z,.204,.033,.051)
  for j in range(7):box(amber if j%2 else white,k*(.101+j*.148),-2.929,1.061,.144,.013,.056)
  box(black,k*.871,-2.828,.692,.503,.106,.216)
  box(tail,k*.915,-2.889,.711,.24,.031,.122)
  box(amber,k*.714,-2.889,.711,.105,.031,.122)
  box(steel,k*.987,-2.576,.505,.081,.219,.49)
  box(black,k*.961,1.973,.54,.115,.976,.105)
  arch(k,1.914,r,1.124)
 box(steel,0,-2.788,.379,2.22,.122,.104);plate(-2.871,.67)
 shell(paint,[(.85,1.09,1.218,2.838,.121),(1.58,1.109,1.218,2.846,.131)])
 shell(glass,[(1.571,1.092,1.23,2.825,.146),(2.436,1.012,1.245,2.68,.106)])
 shell(paint,[(2.42,1.04,1.223,2.727,.154),(2.56,1.045,1.204,2.694,.19),(2.915,.84,1.241,1.89,.142)])
 for k in [-1,1]:
  for y in [1.35,2.651]:line(paint,(k*1.086,y,1.55),(k*1.017,y-.055,2.425),.063)
  box(black,k*1.143,2.65,1.999,.094,.157,.365)
  box(head,k*.85,2.87,.753,.35,.047,.18)
 box(paint,0,2.766,.691,2.21,.221,.443)
 box(black,0,2.852,1.081,1.41,.074,.504)
 for j in range(4):box(steel,0,2.899,.948+.083*j,1.39,.026,.033)
 plate(2.91,.698)
 for n,y in [('FrontAxle',1.914),('RearAxle',-1.973)]:axle(n,y,r,1.114)
def pickup():
 b.ops.import_scene.gltf(filepath=str(P/'assets/models/carry_pickup.glb'))
 b.context.view_layer.update()
 for o in list(s.objects):
  if o.type=='MESH' and not o.name.startswith(('165/','13 inch','Hub center','Lug')):
   n=o.active_material.name.lower();m=black
   if 'paint' in n:m=paint
   elif 'steel' in n:m=steel
   elif 'glass' in n:m=glass
   elif 'headlamp' in n:m=head
   elif 'tail lamp' in n:m=tail
   elif 'amber' in n:m=amber
   geo(m,[tuple(o.matrix_world@v.co) for v in o.data.vertices],[tuple(f.vertices) for f in o.data.polygons])
  b.data.objects.remove(o,do_unlink=True)
 for n,y in [('FrontAxle',1.14),('RearAxle',-1.065)]:axle(n,y,.297,.825)
for model,colour in [('carry_pickup',(.58,.63,.65)),('sedan',(.083,.17,.24)),('van',(.374,.131,.089)),('truck',(.046,.243,.233))]:
 groups={};pivots={}
 paint=mat('Paint '+model,colour,.264,.44)
 if model=='carry_pickup':pickup()
 elif model=='truck':freight()
 else:roadcar(model=='van')
 for (m,ax),(verts,faces,colors) in groups.items():
  me=b.data.meshes.new(ax or m.name);me.from_pydata(verts,[],faces);me.update();me.materials.append(m)
  o=b.data.objects.new(ax or m.name,me);s.collection.objects.link(o)
  if ax:
   o.location=pivots[ax];me.transform(Matrix.Translation(-o.location))
   vc=me.color_attributes.new(name='Finish',type='FLOAT_COLOR',domain='POINT')
   for item,c in zip(vc.data,colors):item.color=c
  elif model!='carry_pickup':
   mod=o.modifiers.new('Edge radius','BEVEL');mod.width=.013 if m==paint else .003;mod.segments=2 if m==paint else 1;mod.limit_method='ANGLE'
   o.modifiers.new('Panel normals','WEIGHTED_NORMAL')
 b.ops.wm.save_as_mainfile(filepath=str(out/('traffic_'+model+'.blend')),compress=True)
 parts=list(s.objects)
 b.ops.mesh.primitive_plane_add(size=120);b.context.object.data.materials.append(mat('Stage',(.125,.137,.155)))
 for x,y,z,w in [(3,-4,6,640),(-4,-2,3,380),(-1,5,6,970)]:
  b.ops.object.light_add(type='AREA',location=(x,y,z));l=b.context.object;l.data.energy=w;l.data.size=5;l.rotation_euler=(V((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
 s.world=b.data.worlds.new('Softbox');s.world.color=(.24,.28,.33)
 b.ops.object.camera_add(location=(6.4,-7.3,3.05));s.camera=b.context.object
 s.camera.rotation_euler=(V((0,0,1.37 if model=='truck' else .84))-s.camera.location).to_track_quat('-Z','Y').to_euler()
 s.camera.data.lens=42 if model=='truck' else 56
 s.render.engine='CYCLES';s.cycles.samples=10;s.cycles.use_denoising=False;s.cycles.max_bounces=3
 s.render.resolution_x=768;s.render.resolution_y=432;s.render.resolution_percentage=100
 s.render.filepath=str(out/(model+'.png'));b.ops.render.render(write_still=True)
 b.ops.object.select_all(action='DESELECT')
 for o in parts:o.select_set(True)
 b.context.view_layer.objects.active=parts[0]
 b.ops.export_scene.gltf(filepath=str(out/('traffic_'+model+'.glb')),use_selection=True,export_apply=True,export_animations=False)
 b.ops.object.select_all(action='SELECT');b.ops.object.delete(use_global=False)
