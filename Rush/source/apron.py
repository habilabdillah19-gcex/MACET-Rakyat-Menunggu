"""Run blender -b -t 4 -P source/apron.py -- STAGING from project root."""
import bpy as b,sys,os
from math import sin,cos,pi
from mathutils import Vector
out=os.path.abspath(sys.argv[-1]);os.makedirs(out,exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene;s.unit_settings.system='METRIC'
colors=['152737','ed520f','bbc7bc','994e31','211d20','faf1cd','314657','532c26']
mats=[]
for i,c in enumerate(colors):
 m=b.data.materials.new(['Twill','Rescue orange','Reflector','Skin','Rubber','Ivory','Denim','Lip'][i]);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=[(int(c[k:k+2],16)/255)**2.2 for k in (0,2,4)]+[1]
 p.inputs['Roughness'].default_value=.37 if i==2 else .71
 mats.append(m)
rig=b.data.armatures.new('Apron');a=b.data.objects.new('Damar',rig);s.collection.objects.link(a)
b.context.view_layer.objects.active=a;b.ops.object.mode_set(mode='EDIT')
def bone(n,x,z,end,parent=None):
 t=rig.edit_bones.new(n);t.head=(x,0,z);t.tail=(x,0,end)
 if parent:t.parent=rig.edit_bones[parent]
bone('Hip',0,.925,1.01);bone('Chest',0,.925,1.465,'Hip');bone('Head',0,1.505,1.745,'Chest')
V=[];F=[];M=[];G={}
def form(n,m,x,y,rows,N=16):
 k=len(V)
 for z,w,d in rows:
  for i in range(N):
   u=i*2*pi/N;V.append((x+w*cos(u),y+d*sin(u),z))
 G.setdefault(n,[]).extend(range(k,len(V)))
 F.append(tuple(reversed(range(k,k+N))));M.append(m)
 for j in range(len(rows)-1):
  for i in range(N):
   l=k+j*N+i;r=k+j*N+(i+1)%N
   F.append((l,r,r+N,l+N));M.append(m)
 F.append(tuple(range(len(V)-N,len(V))));M.append(m)
def oval(n,m,x,y,z,w,d,h,N=12):
 form(n,m,x,y,[(z+h*sin(i*.50),w*cos(i*.50),d*cos(i*.50)) for i in range(-3,4)],N)
def band(n,m,x,y,z,w,d,h,N=16):
 form(n,m,x,y,[(z,w,d),(z+h,w,d)],N)
oval('Hip',0,0,0,.929,.183,.131,.125)
band('Hip',4,0,0,.974,.178,.126,.045)
form('Chest',1,0,0,[(1,.178,.128),(1.035,.185,.135),(1.14,.163,.116),(1.32,.203,.14),(1.408,.218,.117),(1.463,.099,.089)],24)
for z,w,d in [(1.08,.181,.131),(1.25,.196,.136)]:band('Chest',2,0,0,z,w,d,.035,24)
band('Chest',0,0,.131,1.02,.007,.009,.416,8)
band('Chest',0,0,0,1.438,.1,.092,.051)
band('Chest',3,0,0,1.48,.064,.062,.105)
form('Head',3,0,.008,[(1.514,.039,.066),(1.55,.072,.085),(1.61,.091,.099),(1.691,.091,.097),(1.736,.067,.075),(1.752,.031,.032)],24)
oval('Head',3,0,.104,1.596,.014,.018,.028)
oval('Head',7,0,.099,1.565,.029,.006,.005)
oval('Head',4,0,-.047,1.649,.093,.064,.1)
oval('Head',0,0,0,1.692,.106,.119,.079,24)
band('Head',1,0,0,1.668,.107,.12,.012,24)
oval('Head',0,0,.105,1.66,.097,.087,.009)
for i,t in enumerate([-1,1]):
 x=t*.115;u=t*.215
 for n,l,h,p,q in [('Thigh',.925,.495,'Hip',x),('Shin',.495,.065,'Thigh',x),('Boot',.065,.115,'Shin',x),('Arm',1.405,1.15,'Chest',u),('Sleeve',1.15,.915,'Arm',u),('Palm',.915,.808,'Sleeve',u)]:
  bone(n+str(i),q,l,h,p+(str(i) if p not in ('Hip','Chest') else ''))
 def part(n):return n+str(i)
 oval('Head',3,t*.09,0,1.605,.014,.022,.031)
 oval('Head',5,t*.038,.097,1.625,.019,.006,.006)
 oval('Head',4,t*.038,.103,1.625,.006,.003,.006)
 oval('Head',4,t*.039,.098,1.642,.024,.006,.004)
 band('Chest',0,t*.09,.114,1.302,.054,.017,.072,8)
 band('Chest',2,t*.09,.129,1.352,.041,.006,.011,8)
 form(part('Thigh'),0,x,0,[(.462,.061,.064),(.54,.069,.078),(.74,.088,.096),(.90,.092,.111),(.968,.06,.078)])
 band(part('Thigh'),6,x+t*.078,0,.611,.022,.072,.13,8)
 form(part('Shin'),0,x,0,[(.119,.062,.069),(.16,.064,.078),(.32,.069,.086),(.438,.059,.068),(.529,.062,.065)])
 band(part('Shin'),2,x,0,.205,.068,.084,.027)
 band(part('Boot'),4,x,.052,0,.069,.146,.033)
 oval(part('Boot'),4,x,.059,.061,.067,.142,.046)
 band(part('Boot'),4,x,0,.053,.067,.082,.099)
 for z in range(3):band(part('Boot'),6,x,.097-z*.013,.094+z*.011,.04,.008,.006,8)
 form(part('Arm'),0,u,0,[(1.118,.054,.055),(1.28,.067,.069),(1.39,.071,.081),(1.434,.048,.053),(1.445,.022,.024)])
 band(part('Arm'),1,u,0,1.287,.069,.075,.045)
 form(part('Sleeve'),6,u,0,[(.908,.038,.04),(1.056,.054,.059),(1.18,.054,.054)])
 band(part('Sleeve'),0,u,0,.909,.041,.043,.048)
 oval(part('Palm'),3,u,0,.864,.029,.044,.069)
 oval(part('Palm'),3,u-t*.017,.035,.86,.014,.018,.039)
 for j in range(4):oval(part('Palm'),3,u,j*.018-.027,.806,.014,.009,.038-abs(j-1)*.004,8)
b.ops.object.mode_set(mode='OBJECT')
mesh=b.data.meshes.new('Uniform');mesh.from_pydata(V,[],F);mesh.update()
o=b.data.objects.new('Marshal',mesh);s.collection.objects.link(o);o.parent=a
for m in mats:mesh.materials.append(m)
for p,m in zip(mesh.polygons,M):p.material_index=m;p.use_smooth=len(p.vertices)==4
for n,ids in G.items():o.vertex_groups.new(name=n).add(ids,1,'REPLACE')
o.modifiers.new('Skin','ARMATURE').object=a
o.select_set(True);b.context.view_layer.objects.active=o
b.ops.object.mode_set(mode='EDIT');b.ops.mesh.select_all(action='SELECT');b.ops.mesh.quads_convert_to_tris();b.ops.uv.smart_project(island_margin=.002);b.ops.object.mode_set(mode='OBJECT')
b.ops.mesh.primitive_plane_add(size=200);b.context.object.data.materials.append(mats[6])
for x,y,z,w in [(2,3,4,420),(-2,-2,3,520),(-3,2,2,110)]:
 b.ops.object.light_add(type='AREA',location=(x,y,z));l=b.context.object;l.data.energy=w;l.data.size=3;l.rotation_euler=(Vector((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
b.ops.object.camera_add(location=(2,4,1.65));s.camera=b.context.object;s.camera.rotation_euler=(Vector((0,0,.9))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.lens=78
s.render.engine='CYCLES';s.cycles.samples=16;s.cycles.use_denoising=False;s.render.resolution_x=640;s.render.resolution_y=960;s.render.resolution_percentage=100
s.render.filepath=out+'/Damar.png'
b.ops.wm.save_as_mainfile(filepath=out+'/Damar.blend')
b.ops.render.render(write_still=True)
b.ops.object.select_all(action='DESELECT');a.select_set(True);o.select_set(True);b.context.view_layer.objects.active=a
b.ops.export_scene.gltf(filepath=out+'/Damar.glb',use_selection=True,export_animations=False,export_tangents=True)
