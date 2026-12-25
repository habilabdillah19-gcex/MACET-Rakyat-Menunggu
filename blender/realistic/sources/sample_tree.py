"""Takes trunk, leaf positions and one sprig from the scanned tree. Argument: leaf or trunk.
Downloads are expected in the folder named by MACET_SOURCES, see README.md."""
import os
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../..')) + '/'
SRC = os.environ['MACET_SOURCES'] + '/'
import bpy,sys,math,random,numpy as np
sys.path.insert(0,REPO + 'blender/realistic')
from common import *
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
what=sys.argv[-1]
if what=='leaf':
    # sprig card: slice of the scanned tree rendered with alpha
    reset();bpy.ops.import_scene.gltf(filepath=SRC + 'model/jacaranda_tree/jacaranda_tree.gltf')
    o=[x for x in bpy.data.objects if x.type=='MESH'][0];me=o.data
    n=len(me.vertices);co=np.empty(n*3,'f');me.vertices.foreach_get('co',co);co=co.reshape(-1,3)
    print(co.min(0),co.max(0))
    mi=np.empty(len(me.polygons),'i');me.polygons.foreach_get('material_index',mi)
    ls=np.empty(len(me.polygons),'i');me.polygons.foreach_get('loop_start',ls);lv=np.empty(len(me.loops),'i');me.loops.foreach_get('vertex_index',lv)
    pc=co[lv[ls]];leaf=[i for i,s in enumerate(o.material_slots) if 'leaves' in s.material.name][0]
    L=pc[mi==leaf];np.save(SRC + 'leafpts.npy',L[np.random.default_rng(1).choice(len(L),60000,replace=False)])
    # densest 1.7 m cell near the crown surface
    c=np.floor(L/1.6).astype(int);u,k=np.unique(c,axis=0,return_counts=True);best=u[np.argsort(-k)[:40]];ctr=(best[7]+.5)*1.6
    r=np.linalg.norm(pc-ctr,axis=1);
    # irregular edge
    keep=(r<.85+.18*np.sin(np.arctan2(pc[:,2]-ctr[2],pc[:,0]-ctr[0])*5))&(abs(pc[:,1]-ctr[1])<.55)
    import bmesh
    bm=bmesh.new();bm.from_mesh(me);bm.faces.ensure_lookup_table();bmesh.ops.delete(bm,geom=[f for f in bm.faces if not keep[f.index]],context='FACES');bm.to_mesh(me);bm.free()
    print('card faces',len(me.polygons))
    s=bpy.context.scene;d=bpy.data.cameras.new('c');cam=link(bpy.data.objects.new('c',d));d.type='ORTHO';d.ortho_scale=2.1
    cen=o.matrix_world@Vector(ctr);cam.location=cen+Vector((0,-6,0));cam.rotation_euler=(math.pi/2,0,0);s.camera=cam
    w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1);w.node_tree.nodes['Background'].inputs[1].default_value=1.5
    s.render.engine='CYCLES';s.cycles.samples=32;s.cycles.max_bounces=4;s.render.film_transparent=True;s.view_settings.view_transform='Standard'
    s.render.resolution_x=s.render.resolution_y=512;s.render.filepath=SRC + 'leaf.png';s.render.image_settings.color_mode='RGBA';bpy.ops.render.render(write_still=True)
if what=='trunk':
    reset();bpy.ops.import_scene.gltf(filepath=SRC + 'model/jacaranda_tree/jacaranda_tree.gltf')
    o=[x for x in bpy.data.objects if x.type=='MESH'][0]
    import bmesh
    t=[i for i,s in enumerate(o.material_slots) if 'trunk' in s.material.name][0]
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index!=t],context='FACES');bm.to_mesh(o.data);bm.free()
    bpy.context.view_layer.objects.active=o;o.select_set(True);md=o.modifiers.new('d','DECIMATE');md.ratio=3500/len(o.data.polygons);bpy.ops.object.modifier_apply(modifier='d')
    me=o.data;print('trunk',len(me.polygons),o.dimensions)
    np.savez(SRC + 'trunk.npz',v=np.array([tuple(o.matrix_world@v.co) for v in me.vertices]),f=np.array([p.vertices[:] for p in me.polygons if len(p.vertices)==3]),uv=np.array([[me.uv_layers[0].data[l].uv[:] for l in p.loop_indices] for p in me.polygons if len(p.vertices)==3]))
