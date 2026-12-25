"""Reduces the shoe model and exports Shoe_Sneaker.glb.
Downloads are expected in the folder named by MACET_SOURCES, see README.md."""
import os
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../..')) + '/'
SRC = os.environ['MACET_SOURCES'] + '/'
# decimate shoe (Khronos MaterialsVariantsShoe, CC-BY 4.0) + textures
import bpy,sys
sys.path.insert(0,REPO + 'blender/realistic')
from common import *
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC + 'shoe.glb')
for n,out in(('diffuseMidnight.jpg','Shoe.jpg'),('normal.jpg','Shoe_N.jpg')):
    i=[x for x in bpy.data.images if x.name.startswith(n)][0];i.scale(1024,1024);i.file_format='JPEG';i.filepath_raw=str(TEXTURES/out);i.save()
o=[x for x in bpy.data.objects if x.type=='MESH'][0];me=o.data.copy();me.transform(o.matrix_world)
r=empty('Shoe');q=link(bpy.data.objects.new('ShoeMesh',me));q.parent=r
me.gltf2_variant_mesh_data.clear();me.gltf2_variant_default_materials.clear()   # the source's other colours
me.materials.clear();me.materials.append(material('Shoe leather'))
bpy.context.view_layer.objects.active=q;m=q.modifiers.new('d','DECIMATE');m.ratio=.28;bpy.ops.object.modifier_apply(modifier='d')
c=sum((v.co for v in me.vertices),Vector())/len(me.vertices)
# toe along -Y, centred, 1.0 scale = 30 cm
me=q.data;me.transform(Matrix.Rotation(math.radians(-90),4,'Z')@Matrix.Translation(-c));print(q.dimensions)
export('Shoe_Sneaker',[r])
