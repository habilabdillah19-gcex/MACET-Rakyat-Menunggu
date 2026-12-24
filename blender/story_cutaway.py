"""Offline Blender render of the story cutaway. Run with the .blend file open."""
import bpy,math,sys
from mathutils import Vector
from pathlib import Path
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root))
from story_model import arm,forearm
scene=bpy.context.scene
# Cutaway camera: civilian storytelling viewpoint, not player or aiming camera.
d=bpy.data.cameras.new('StoryCamera');camera=bpy.data.objects.new('StoryCamera',d);scene.collection.objects.link(camera)
d.lens=30;d.sensor_fit='HORIZONTAL';d.sensor_width=36;scene.camera=camera
scene.render.engine='CYCLES';scene.cycles.samples=9;scene.cycles.use_denoising=False
scene.cycles.max_bounces=4;scene.cycles.diffuse_bounces=2;scene.cycles.glossy_bounces=2
scene.render.resolution_x=432;scene.render.resolution_y=768;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGB'
scene.render.threads_mode='FIXED';scene.render.threads=8
# Separate narrative cutaway: one stationary vehicle, slow cinematic side camera, no attack mechanics.
for i in range(42):
 t=i/12
 camera.location=(4.8-.45*(t/3.5),-5.5+.35*(t/3.5),2.85)
 center=Vector((.03,1.0,1.64))
 camera.rotation_euler=(center-camera.location).to_track_quat('-Z','Y').to_euler()
 arm.rotation_euler[1]=math.radians(-7+5*math.sin(t*3.6))
 forearm.rotation_euler[1]=math.radians(15*math.sin(t*6.5))
 scene.render.filepath=str(root/'frames'/f'{i:04d}.png')
 bpy.ops.render.render(write_still=True)
 if i%8==0:print('CUTAWAY',i+1,'/42',flush=True)
print('Narrative cutaway complete')
