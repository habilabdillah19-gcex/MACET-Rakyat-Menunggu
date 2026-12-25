import bpy
from pathlib import Path
root=Path(__file__).resolve().parents[1]
scene=bpy.context.scene;scene.cycles.use_denoising=False;scene.cycles.samples=36;scene.render.threads_mode='FIXED';scene.render.threads=8
def hide(name,value):
    p=bpy.data.objects[name]
    for o in [p,*p.children_recursive]:o.hide_render=value
for camera,cockpit,other,label in [('PreviewFront','PreviewCockpitFront','PreviewCockpitRear','Level01-Front'),('PreviewRear','PreviewCockpitRear','PreviewCockpitFront','Level20-Rear')]:
    scene.camera=bpy.data.objects[camera];hide(cockpit,False);hide(other,True)
    scene.render.filepath=str(root/'docs'/'handover'/'previews'/('MACET-3D-'+label+'.png'))
    bpy.ops.render.render(write_still=True)
scene.camera=bpy.data.objects['PreviewFront'];hide('PreviewCockpitFront',False);hide('PreviewCockpitRear',True)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'blender'/'MACET-Fictional-Intersection.blend'))
