"""Export the two extra runtime models Unity needs, from the original .blend:
Cockpit.fbx     - the player's own handlebar, origin at the rider's eye point.
StoryScene.fbx  - street without the motorcycle queue, plus the story-only vehicle and character.
Usage: blender -b blender/MACET-Fictional-Intersection.blend --python blender/export_runtime_props.py
Or, with the bpy module: python blender/export_runtime_props.py
"""
import bpy, collections, sys
from pathlib import Path
from mathutils import Matrix, Vector
here = Path(__file__).resolve().parent
sys.path.insert(0, str(here))
if not bpy.data.filepath:
    bpy.ops.wm.open_mainfile(filepath=str(here / 'MACET-Fictional-Intersection.blend'))
out = here.parent / 'Assets' / 'Macet' / 'Models'
link = lambda o: bpy.context.scene.collection.objects.link(o)


def batch(objects, prefix, parent, offset=Matrix(), zone=lambda p: ''):
    """Merge meshes by material (and zone), modifiers applied, into children of parent."""
    deps = bpy.context.evaluated_depsgraph_get()
    groups = collections.defaultdict(lambda: ([], [], []))
    for o in objects:
        if o.type != 'MESH':
            continue
        ev = o.evaluated_get(deps)
        me = ev.to_mesh()
        mat = o.data.materials[0]
        v, f, s = groups[(zone(o.matrix_world.translation), mat)]
        n = len(v)
        m = offset @ o.matrix_world
        v.extend(tuple(m @ x.co) for x in me.vertices)
        f.extend(tuple(n + i for i in p.vertices) for p in me.polygons)
        s.extend(p.use_smooth for p in me.polygons)
        ev.to_mesh_clear()
    made = []
    for (z, mat), (v, f, s) in groups.items():
        me = bpy.data.meshes.new('mesh')
        me.from_pydata(v, [], f)
        me.materials.append(mat)
        for p, sm in zip(me.polygons, s):
            p.use_smooth = sm
        o = bpy.data.objects.new('_'.join(x for x in (prefix, z, mat.name) if x), me)
        link(o)
        o.parent = parent
        made.append(o)
    return made


def empty(name, loc=(0, 0, 0), parent=None):
    o = bpy.data.objects.new(name, None)
    link(o)
    o.location = loc
    o.parent = parent
    return o


def export(name, objects):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:
        o.hide_set(False)
        o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=str(out / name), use_selection=True, object_types={'MESH', 'EMPTY'},
                             axis_forward='-Z', axis_up='Y', apply_unit_scale=True, add_leaf_bones=False,
                             bake_anim=False, mesh_smooth_type='FACE')
    tris = sum(len(p.vertices) - 2 for o in objects if o.type == 'MESH' for p in o.data.polygons)
    print('EXPORTED', name, 'objects', len(objects), 'triangles', tris)


world = bpy.data.objects['Fictional_Intersection']

# Player cockpit, relative to the front camera marker.
eye = bpy.data.objects['CameraFrontMarker'].matrix_world.translation
cockpits = sorted((o for o in bpy.data.objects if o.name.startswith('PreviewCockpit') and o.children),
                  key=lambda o: (o.matrix_world.translation - eye).length)
root = empty('Cockpit')
export('Cockpit.fbx', [root] + batch(cockpits[0].children_recursive, 'Cockpit', root, Matrix.Translation(-eye)))

# Story set: no riders, no ambient traffic, only what the story camera can see.
skip = set()
for o in world.children:
    if o.name.startswith(('Rider_', 'AmbientCar_')):
        skip.update([o, *o.children_recursive])
city = [o for o in world.children_recursive if o not in skip and o.matrix_world.translation.y > -9]
root = empty('Story_City')
story = [root] + batch(city, 'Story', root)

import story_model as sm
bpy.context.view_layer.update()
for part in (sm.vehicle, sm.person, sm.arm, sm.forearm):
    meshes = [c for c in part.children if c.type == 'MESH']
    story += [part] + batch(meshes, part.name, part, part.matrix_world.inverted())
story += [empty('StoryCamStart', (4.8, -5.5, 2.85)), empty('StoryCamEnd', (4.35, -5.15, 2.85)),
          empty('StoryCamLook', (.03, 1, 1.64))]
bpy.context.view_layer.update()
export('StoryScene.fbx', story)
