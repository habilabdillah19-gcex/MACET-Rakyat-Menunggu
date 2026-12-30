"""blender -b source/Damar.blend -P source/replay.py -- <jsonl> <output directory>"""
import bpy as b,json,sys,os
from mathutils import Matrix
path,out=sys.argv[-2:]
out=os.path.abspath(out)
a=b.data.objects['Damar']
s=b.context.scene
C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
s.render.fps=30
for i,line in enumerate(open(path),1):
 data=json.loads(line)
 for p in a.pose.bones:
  D=Matrix([v+[int(k==3)] for k,v in enumerate(data[p.name])]).transposed()
  T=C@D@C.inverted()@p.bone.matrix_local
  if p.parent:
   T=p.bone.convert_local_to_pose(T,p.bone.matrix_local,parent_matrix=p.parent.matrix,parent_matrix_local=p.parent.bone.matrix_local,invert=True)
   p.matrix_basis=T
  else:p.matrix=T
  b.context.view_layer.update()
  for attr in ['location','rotation_quaternion','scale']:p.keyframe_insert(data_path=attr,frame=i)
s.frame_end=i;s.frame_set(58)
a.animation_data.action.name='Godot_IK_probe_in_place'
b.ops.wm.save_as_mainfile(filepath=out+'/DamarMotion.blend')
s.render.resolution_percentage=60;s.cycles.samples=4
for i in [58,65,72]:
 s.frame_set(i);s.render.filepath=out+'/stride%d.png'%i;b.ops.render.render(write_still=True)
