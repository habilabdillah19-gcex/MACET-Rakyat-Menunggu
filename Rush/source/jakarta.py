"""Blender 4.3.2. Run from Rush/ with -- staging_directory. Only export the scenery."""
from pathlib import Path
import bpy as b, numpy as np, json, sys, random, math
from math import sin,cos,pi
from mathutils import Vector as V,Matrix
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[-1]).resolve();out.mkdir(exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene;s.unit_settings.system='METRIC'
R=random.Random(6671)
road=json.loads((root/'data/osm_corridor_v063.json').read_text())
def center(line,y):
 for a,c in zip(line,line[1:]):
  if a[1]<=y<=c[1]:return a[0]+(c[0]-a[0])*(y-a[1])/(c[1]-a[1])
 return line[0][0] if y<line[0][1] else line[-1][0]
def limits(y):
 f=center(road['forward'],y);r=center(road['reverse'],y)
 left=f-5.65
 if y>400:left=min(left,center(road['branch'],y)-5.2)
 return left,r+5.65
def mat(name,color,rough=.72,metal=0):
 m=b.data.materials.new(name);m.use_nodes=True
 p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=(*color,1)
 p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 return m
# Shared repeating curtain wall. Original mullions, spandrels and blinds.
def windows():
 n=768
 y,x=np.indices((n,n));u=x%48;v=y%48
 rng=np.random.default_rng(1763)
 def cells():return rng.random((16,16))[y//48,x//48]
 tint=cells();on=cells()<.19;blinds=(v>47-cells()*29)&(tint<.54)
 frame=(u<2)|(u==24)|(v<2)|(v==14)
 band=v<14
 value=(.46+.72*tint+.14*np.cos(x*.078)+.12*v/48)
 rgb=np.array([.089,.178,.229])*value[:,:,None]
 rgb[blinds]*=1.24;rgb[blinds&(v%3==0)]*=.72
 rgb[band]=[.047,.086,.117];rgb[frame]=[.022,.036,.046]
 rgb[(v==2)|(u==2)]=[.25,.30,.31]
 warm=np.where((tint<.57)[:,:,None],np.array([.9,.54,.22]),np.array([.46,.72,.83]))
 light=warm*(on&~frame&~band)[:,:,None]*((.48+.49*cells())*(1-.68*blinds))[:,:,None]
 def make(name,pixels):
  image=b.data.images.new(name,width=n,height=n,alpha=False)
  data=np.ones((n,n,4),dtype=np.float32);data[:,:,:3]=pixels
  image.pixels.foreach_set(data.ravel());image.update();image.pack()
  return image
 return make('Curtain wall',rgb),make('Occupied rooms',light)
albedo,lit=windows()
def glass():
 m=mat('Office glass',(.1,.16,.2),.29,.38)
 p=m.node_tree.nodes['Principled BSDF']
 for image,slot in [(albedo,'Base Color'),(lit,'Emission Color')]:
  node=m.node_tree.nodes.new('ShaderNodeTexImage');node.image=image
  m.node_tree.links.new(node.outputs[0],p.inputs[slot])
 p.inputs['Emission Strength'].default_value=1
 return m
glazing=glass()
def painted(name):
 m=mat(name,(.3,.3,.3));vc=m.node_tree.nodes.new('ShaderNodeVertexColor');vc.layer_name='Tint'
 m.node_tree.links.new(vc.outputs['Color'],m.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
 return m
solid=painted('Mineral');plant=painted('Canopy');rail=painted('Street')
lamp=mat('Lantern',(.88,.8,.55),.37)
p=lamp.node_tree.nodes['Principled BSDF'];p.inputs['Emission Color'].default_value=(1,.72,.32,1);p.inputs['Emission Strength'].default_value=2
groups={}
def face(m,vs,c,uv=None):
 seq=groups.setdefault((zone,m),[[],[],[],[]]);pts,fs,tints,coords=seq
 k=len(pts);pts.extend(vs);fs.append(tuple(range(k,k+len(vs))))
 tints.extend([(*c,1)]*len(vs));coords.extend(uv or [(0,0)]*len(vs))
def prism(m,poly,lo,hi,c,repeat=0):
 a=[(x,y,lo) for x,y in poly];d=[(x,y,hi) for x,y in poly]
 if m!=glazing:face(m,d,c);face(m,list(reversed(a)),c)
 for i in range(len(a)):
  j=(i+1)%len(a);uv=None
  if repeat:
   u=round(math.dist(poly[i],poly[j])/2.55)/16;v=repeat/16
   ox=R.randrange(16)/16
   uv=[(ox,0),(ox+u,0),(ox+u,v),(ox,v)]
  face(m,[a[i],a[j],d[j],d[i]],c,uv)
def box(m,x,y,z,w,d,h,c):
 prism(m,[(x-w/2,y-d/2),(x+w/2,y-d/2),(x+w/2,y+d/2),(x-w/2,y+d/2)],z-h/2,z+h/2,c)
def ring(x,y,w,d,cut):
 a=w*.5;b=d*.5;t=cut
 if not cut:return [(x-a,y-b),(x+a,y-b),(x+a,y+b),(x-a,y+b)]
 return [(x+i,y+j) for i,j in [(-a+t,-b),(a-t,-b),(a,-b+t),(a,b-t),(a-t,b),(-a+t,b),(-a,b-t),(-a,-b+t)]]
cream=(.51,.48,.4);ash=(.19,.234,.25);stone=(.33,.36,.36);charcoal=(.042,.061,.079)
def tower(x,y,w,d,floors,variant):
 c=[cream,ash,stone,(.27,.23,.175)][variant]
 def footprint(p):return ring(x,y,w+p,d+p,3 if variant in (1,3) else 0)
 prism(solid,footprint(1),-.35,1.2,charcoal)
 prism(glazing,footprint(.8),1.2,6.8,c,2)
 prism(solid,footprint(1.5),6.8,7.6,c)
 h=7.6+floors*3.32
 prism(glazing,footprint(0),7.6,h,c,floors)
 for j in range(2 if variant==1 else 4,floors,2 if variant==1 else 4):
  prism(solid,footprint(.44),7.6+j*3.32,7.86+j*3.32,c)
 if variant in (0,2):
  for a in (-1,1):
   for j in range(5):
    box(solid,x+a*w/2,y+d*(j-2)/4,(h+7.6)/2,.51,.58,h-7.5,c)
  for a in (-1,1):box(solid,x-w*.24,y+a*d/2,(h+7.6)/2,1.5,.8,h-7.4,c)
 prism(solid,footprint(.65),h,h+1,c)
 box(solid,x,y,h+2,w*.55,d*.61,3,ash)
 for j in [-1,1]:box(solid,x+j*w*.16,y,h+4,3,4,1.1,charcoal)
 if floors>16:box(solid,x,y,h+7,.19,.19,8,ash)
for sector in range(7):
 zone='Skyline%02d'%sector
 for side in [-1,1]:
  for i in range(3):
   y=-126+sector*155+i*49+R.uniform(-4,4)
   edge=limits(y)[0 if side<0 else 1]
   w=R.uniform(17,26);d=R.uniform(24,35)
   x=edge+side*(25+w/2+R.uniform(0,7))
   if side<0 and y>690:x-=20
   tower(x,y,w,d,R.choice([4,6,7,9,13,17,21]),R.randrange(4))
  y=-88+sector*155
  tower(side*105,y,33,37,R.randrange(14,34),R.randrange(4))
# Distant urban background past the fictional facility.
zone='Skyline07'
for i in range(6):tower(-114+i*43,948+17*(i%2),31,28,12+R.randrange(19),i%4)
zone='Ground'
box(solid,-10,376,-.57,420,1540,.7,(.058,.094,.059))
def tree(x,y,h):
 trunk=(.131,.089,.059)
 box(plant,x,y,h*.47,.27,.27,h*1.06,trunk)
 for j in range(13):
  a=j*2.4+sin(y);u=V((cos(a),sin(a),0));v=V((-sin(a),cos(a),0))
  rise=1.74-.26*j;reach=R.uniform(2.25,3.52)
  col=R.choice([(.035,.12,.021),(.092,.188,.037),(.114,.241,.063),(.043,.143,.035)])
  def blade(t):return V((x,y,h))+u*reach*t+V((0,0,rise*t+4*t*(1-t)))
  for k in range(5):
   t=k/5;A=blade(t);B=blade(t+.205)
   w=(.07+.37*sin((t+.06)*pi))
   for side in [-1,1]:
    C=A+side*w*v+u*.46-V((0,0,.22));D=B+side*w*.84*v+u*.31-V((0,0,.28))
    face(plant,[A,B,D,C] if side>0 else [C,D,B,A],col)
def post(x,y,side):
 c=(.095,.117,.13)
 box(rail,x,y,4.15,.135,.135,8.6,c)
 box(rail,x,y,.75,.235,.235,1.84,ash)
 box(rail,x,y,1.78,.205,.205,.16,(.91,.41,.036))
 box(rail,x-side*1.05,y,8.4,2.25,.12,.13,c)
 box(rail,x-side*2.16,y,8.34,.91,.38,.18,charcoal)
 box(lamp,x-side*2.16,y,8.235,.76,.3,.04,(1,1,1))
for j in range(7):
 zone='Boulevard%02d'%j
 for i in range(8):
  y=-98+j*128+i*16
  for side in [-1,1]:
   edge=limits(y)[0 if side==-1 else 1]
   if side==-1 and y>705:continue
   tree(edge+side*R.uniform(6.2,9.6),y+R.uniform(-2,2),R.uniform(6,10))
   if i%2==0:post(edge+side*1.82,y,side)
# Keep the actual fork open. Delineators sit on existing trunk barriers.
for j in range(4):
 zone='Median%02d'%j
 for y in range(-101+132*j,31+132*j,12):
  for side in [-1,1]:
   if side==-1 and y>400:continue
   x=center(road['forward'],y)+side*5.7
   box(rail,x,y,.834,.114,.114,.16,charcoal)
   box(rail,x,y-.059,.85,.093,.009,.081,(.96,.45,.021))
# Broadleaf crowns in the setback behind the palm line. Low polygon clusters
# use vertex colour and asymmetric rings instead of transparent billboards.
L=random.Random(76242)
def crown(x,y,z,w):
 for j in range(5):
  angle=j*2.4
  cx=x+cos(angle)*w*.48;cy=y+sin(angle)*w*.48
  cz=z+L.uniform(-.6,.85)
  r=L.uniform(.47,.78)*w
  rings=[]
  tone=L.choice([(.095,.18,.048),(.054,.153,.064),(.15,.26,.078),(.04,.106,.033)])
  for h,factor in [(-.31,.43),(-.09,1),(.29,.64),(.42,.21)]:
   pts=[]
   for k in range(7):
    a=k*2*pi/7+j;d=r*factor*L.uniform(.73,1.29)
    pts.append((cx+d*cos(a),cy+d*sin(a),cz+r*(h+L.uniform(-.1,.1))))
   rings.append(pts)
  face(plant,rings[0][::-1],tuple(c*.44 for c in tone))
  face(plant,rings[-1],tone)
  for i in range(3):
   for k in range(7):
    t=(k+1)%7
    face(plant,[rings[i][k],rings[i][t],rings[i+1][t],rings[i+1][k]],tuple(c*(.54+i*.27)*L.uniform(.82,1.13) for c in tone))
for j in range(7):
 zone='Boulevard%02d'%j
 for i in range(6):
  y=-98+j*128+i*21+7
  for side in [-1,1]:
   if side<0 and y>692:continue
   edge=limits(y)[0 if side==-1 else 1]
   x=edge+side*L.uniform(12.3,15.7)
   h=L.uniform(4.7,9.9)
   box(plant,x,y,h*.48,.48,.48,h*1.06,(.087,.067,.04))
   crown(x,y,h,L.uniform(4.1,6.7))
   for k in range(4):
    by=y-8+k*5.25
    bx=limits(by)[0 if side==-1 else 1]+side*4.35
    h2=L.uniform(1.45,2.08)
    box(plant,bx,by,h2/2-.1,1.75,5.29,h2,(.036,L.uniform(.081,.142),.032))
    box(rail,bx-side*.98,by,.24,.25,5.29,.78,(.27,.27,.225))
# Posts and two galvanized rail profiles behind the outer concrete barrier.
for j in range(4):
 zone='Median%02d'%j
 for y in range(-101+132*j,31+132*j,6):
  if y>=397:continue
  x=center(road['forward'],y)-6.27
  end=center(road['forward'],y+6)-6.27
  box(rail,x,y,.61,.12,.17,1.48,ash)
  for z in [.92,1.26]:
   prism(rail,[(x-.064,y),(x+.064,y),(end+.064,y+6),(end-.064,y+6)],z-.05,z+.05,stone)

for (group,m),(v,f,t,uv) in groups.items():
 me=b.data.meshes.new(group);me.from_pydata(v,[],f);me.update()
 if m==glazing:
  layer=me.uv_layers.new(name='Facade')
  for loop in me.loops:layer.data[loop.index].uv=uv[loop.vertex_index]
 elif m!=lamp:
  layer=me.color_attributes.new(name='Tint',type='FLOAT_COLOR',domain='POINT')
  layer.data.foreach_set('color',np.array(t,dtype=np.float32).ravel())
 me.materials.append(m)
 o=b.data.objects.new(group+' '+m.name,me);s.collection.objects.link(o)
 # Centre each batch for distance-based visibility and frustum tests.
 minimum=V([min(p[k] for p in v) for k in range(3)]);maximum=V([max(p[k] for p in v) for k in range(3)])
 o.location=(minimum+maximum)/2;me.transform(Matrix.Translation(-o.location))
b.ops.wm.save_as_mainfile(filepath=str(out/'jakarta.blend'),compress=True)
parts=list(s.objects)
def load(name):
 old=set(s.objects);b.ops.import_scene.gltf(filepath=str(root/'assets/models'/(name+'.glb')))
 return [o for o in s.objects if o not in old]
def paving(name):
 m=mat(name,(.2,.2,.2),.73);nodes=m.node_tree.nodes;links=m.node_tree.links
 uv=nodes.new('ShaderNodeTexCoord');mp=nodes.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(.38,.38,.38)
 links.new(uv.outputs['Object'],mp.inputs[0]);p=nodes['Principled BSDF']
 for channel in (['asphalt','asphalt_normal'] if name=='asphalt' else ['concrete']):
  im=nodes.new('ShaderNodeTexImage');im.image=b.data.images.load(str(root/'assets/textures'/(channel+'.png')))
  im.projection='BOX';links.new(mp.outputs[0],im.inputs[0])
  if channel.endswith('normal'):
   im.image.colorspace_settings.name='Non-Color';n=nodes.new('ShaderNodeNormalMap');n.inputs['Strength'].default_value=.34
   links.new(im.outputs[0],n.inputs['Color']);links.new(n.outputs[0],p.inputs['Normal'])
  else:links.new(im.outputs[0],p.inputs['Base Color'])
 return m
asphalt=paving('asphalt');cement=paving('concrete')
for o in load('osm_corridor_v063'):
 if o.name.startswith(('Fictional city block','Window strip','Generic streetlight','Lamp housing')):o.hide_render=True
 if 'asphalt' in o.name.lower():o.data.materials[0]=asphalt
 if 'generic barrier' in o.name:o.data.materials[0]=cement
fleet='--fleet' in sys.argv
near=[('sedan',301,0),('carry_pickup',303,3.5),('van',305,-3.5),('truck',315,3.5)] if fleet else [('sedan',309,-3.5),('carry_pickup',317,3.5),('van',337,0),('truck',377,-3.5)]
for model,y,lane in near+[('sedan',351,3.5),('escort',403,0),('van',434,3.5),('sedan',465,-3.5),('van',363,14),('truck',342,17)]:
 reverse=lane>10
 line=road['reverse'] if reverse else road['forward']
 x=center(line,y)+(lane-14 if reverse else lane)
 yaw=-math.atan((center(line,y+1)-center(line,y-1))*.5)+(pi if reverse else 0)
 transform=Matrix.Translation(V((x,y,.03)))@Matrix.Rotation(yaw,4,'Z')
 if fleet and model in ('sedan','carry_pickup','van','truck'):model='traffic_'+model
 for o in load(model):
  if o.parent is None:o.matrix_world=transform@o.matrix_world
  if o.type=='MESH' and o.active_material and 'paint' in o.active_material.name.lower():
   o.active_material.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=[(.14,.24,.34,1),(.45,.39,.31,1),(.36,.105,.071,1)][y%3]
s.world=b.data.worlds.new('Jakarta study');s.world.use_nodes=True
w=s.world.node_tree;sky=w.nodes.new('ShaderNodeTexSky');sky.sun_disc=False
w.links.new(sky.outputs[0],w.nodes['Background'].inputs[0])
b.ops.object.light_add(type='SUN');sun=b.context.object;sun.data.angle=.04
b.ops.object.camera_add();s.camera=b.context.object;s.camera.data.clip_end=1200
s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.max_bounces=3;s.cycles.use_denoising=False
s.render.resolution_percentage=100
s.use_nodes=True
nodes=s.node_tree.nodes;links=s.node_tree.links;nodes.clear()
s.view_layers[0].use_pass_z=True
rl=nodes.new('CompositorNodeRLayers');mist=nodes.new('CompositorNodeMapRange');mist.inputs[1].default_value=10;mist.inputs[2].default_value=550;mist.inputs[4].default_value=.49;mist.use_clamp=True
mix=nodes.new('CompositorNodeMixRGB');comp=nodes.new('CompositorNodeComposite')
links.new(rl.outputs['Depth'],mist.inputs[0]);links.new(mist.outputs[0],mix.inputs[0]);links.new(rl.outputs['Image'],mix.inputs[1]);links.new(mix.outputs[0],comp.inputs[0])
for dusk in [False,True]:
 sky.sun_elevation=.13 if dusk else .55;sky.sun_rotation=2.4
 w.nodes['Background'].inputs[1].default_value=.12 if dusk else .27
 sun.data.energy=1.9 if dusk else 3.7;sun.data.color=(1,.51,.24) if dusk else (1,.88,.69)
 sun.rotation_euler=V((.58,-.92,-.22 if dusk else -.69)).to_track_quat('-Z','Y').to_euler()
 glazing.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=.85 if dusk else 0
 lamp.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=3 if dusk else 0
 mix.inputs[2].default_value=(.58,.34,.21,1) if dusk else (.46,.58,.71,1)
 s.camera.location=V((center(road['forward'],294),294,(2.45 if fleet else 4.4) if dusk else 1.55))
 s.camera.rotation_euler=V((-.018,1,(-.055 if fleet else .08) if dusk else .028)).to_track_quat('-Z','Y').to_euler()
 s.camera.data.lens=29 if dusk else 25
 s.render.resolution_x,s.render.resolution_y=(648,1152) if dusk else (1088,612)
 s.render.filepath=str(out/('Dusk.png' if dusk else 'Day.png'))
 b.ops.render.render(write_still=True)
b.ops.object.select_all(action='DESELECT')
for o in parts:o.select_set(True)
b.context.view_layer.objects.active=parts[0]
b.ops.export_scene.gltf(filepath=str(out/'jakarta.glb'),use_selection=True,export_apply=True,export_animations=False)
