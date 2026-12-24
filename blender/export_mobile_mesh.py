"""Batch static scenery into coarse spatial/material groups for a mobile import candidate.
Keep source .blend intact. No gameplay transformations or human targets."""
import bpy, collections, math, json
from mathutils import Vector
from pathlib import Path
root=Path(__file__).resolve().parents[1]
world=bpy.data.objects['Fictional_Intersection']
# Markers and ambient scenery are retained, with world transform preserved.
keep=[o for o in world.children_recursive if o.name in ('CameraFrontMarker','CameraRearMarker','LookFrontMarker','LookRearMarker') or (o.type=='EMPTY' and o.name.startswith('AmbientCar_'))]
ambient_set=set()
for o in keep:
    if o.name.startswith('AmbientCar_'):ambient_set.update([o,*o.children_recursive])
groups=collections.defaultdict(lambda:[[],[],[],None])
deps=bpy.context.evaluated_depsgraph_get()
count=0
for o in world.children_recursive:
    if o.type!='MESH' or o in ambient_set:continue
    me=o.data
    mat=me.materials[0] if me.materials else None
    if mat is None:continue
    p=o.matrix_world.translation
    zone='Near' if p.y<-16 else 'Middle' if p.y<-5 else 'CrossStreet' if p.y<9 else 'Far'
    key=(zone,mat.name);v,f,smooth,m=groups[key];offset=len(v)
    v.extend(tuple(o.matrix_world@x.co) for x in me.vertices)
    f.extend(tuple(offset+i for i in poly.vertices) for poly in me.polygons)
    smooth.extend(poly.use_smooth for poly in me.polygons)
    groups[key][3]=mat;count+=1
bpy.ops.object.select_all(action='DESELECT')
batchroot=bpy.data.objects.new('Mobile_Static_Batches',None);bpy.context.scene.collection.objects.link(batchroot);batchroot.select_set(True)
for (zone,mname),(v,f,sm,mat) in groups.items():
    me=bpy.data.meshes.new(zone+'_'+mname);me.from_pydata(v,[],f);me.update();me.materials.append(mat)
    for p,value in zip(me.polygons,sm):p.use_smooth=value
    ob=bpy.data.objects.new('Batch_'+zone+'_'+mname,me);bpy.context.scene.collection.objects.link(ob);ob.parent=batchroot;ob.select_set(True)
for o in keep:
    o.select_set(True)
    for c in o.children_recursive:c.select_set(True)
bpy.context.view_layer.objects.active=batchroot
path=root/'Assets'/'Macet'/'Models'/'FictionalIntersection-Mobile.fbx'
bpy.ops.export_scene.fbx(filepath=str(path),use_selection=True,object_types={'MESH','EMPTY'},axis_forward='-Z',axis_up='Y',apply_unit_scale=True,add_leaf_bones=False,bake_anim=False,mesh_smooth_type='FACE')
stats={'sourceStaticMeshInstances':count,'combinedStaticBatches':len(groups),'ambientOriginalObjects':len(ambient_set),'markerCount':sum(1 for o in keep if o.name.endswith('Marker')),'nativePerformanceTested':False}
(root/'docs'/'handover'/'mobile-batch-stats.json').write_text(json.dumps(stats,indent=2))
print('BATCHING',stats)
