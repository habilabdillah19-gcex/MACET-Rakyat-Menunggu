import bpy, json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(root/'Assets'/'Macet'/'Models'/'FictionalIntersection-Mobile.fbx'))
objects=list(bpy.data.objects)
names={x.name:x for x in objects}
expected=['CameraFrontMarker','CameraRearMarker','LookFrontMarker','LookRearMarker']
for n in expected:assert n in names, n
front=names['CameraFrontMarker'].matrix_world.translation
rear=names['CameraRearMarker'].matrix_world.translation
assert (front-rear).length>10
cars=[o.name for o in objects if o.name.startswith('AmbientCar_')]
assert len(cars)==5, cars
meshes=[o for o in objects if o.type=='MESH']
assert 100<len(meshes)<500
report={'objects':len(objects),'mesh_instances':len(meshes),'ambient_vehicles':cars,'markers':{n:[round(v,3) for v in names[n].matrix_world.translation] for n in expected},'mesh_datablocks':len(bpy.data.meshes),'materials':len(bpy.data.materials),'native_unity_tested':False}
(root/'docs'/'handover'/'mobile-fbx-validation.json').write_text(json.dumps(report,indent=2))
print('FBX_VALIDATED',report)
