"""Works out the light of a junction once, with Cycles, so the phone only has to look it up: how much of the sky every
place sees, the light that sunlit walls and roads throw back, and where the low sun is hidden by a building.
build_city.py calls bake(), tools/build_street.gd hands the pictures to Godot.

Everything flat on the ground shares two pictures from above, one of the crossing and a coarse one of the whole quarter.
Walls get their own part. All of it lies in one picture, SIZE."""
from common import *
import numpy as np
import os
import time

OUT = ROOT / 'build/light'
SIZE = (1024, 2048)
# x0, y0, x1, y1 in metres, and the corner and size of its part of the picture, in pixels from the bottom left
NEAR = ((-48, -34, 48, 44), (4, 4, 1016, 824))
FAR = ((-420, -90, 420, 400), (4, 836, 1016, 592))
WALLS = (4, 1436, 1016, 608)
FLOAT = .20             # a hand above the pavement, so kerbs and leaves do not shade the picture
FLAT = ('Ground', 'Paint', 'Contact', 'Litter', 'Hedges', 'Furniture', 'Grounds')
UPRIGHT = ('Buildings', 'Landmark')
# The light of the game, see world/world.tscn.
SKY = .33 * 2.7
# The haze of the afternoon takes some of the sky's light, most of all the blue. Matched to how the game looked before.
MOOD = (.70, .65, .60)
COVER = .5              # share of a card of leaves that is leaf
SUN = dict(color=(1, .82, .60), energy=2.2, towards=(-.1260786, .2588190, -.9576622))   # where it comes from, Y up


def spot(p, zone):
    (x0, y0, x1, y1), (u, v, w, h) = zone
    return (u + (p[0] - x0) / (x1 - x0) * w) / SIZE[0], (v + (p[1] - y0) / (y1 - y0) * h) / SIZE[1]


def inside(p, zone):
    x0, y0, x1, y1 = zone[0]
    return x0 <= p[0] <= x1 and y0 <= p[1] <= y1


def second(o):
    """A second set of coordinates, for the light."""
    uv = o.data.uv_layers
    if not uv:
        uv.new(name='UVMap')
    first = uv.active.name
    layer = uv.new(name='Light', do_init=False)
    uv.active = uv[first]
    uv[first].active_render = True
    return layer


def cut(o):
    """Cuts the big faces along the edge of the near picture."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    x0, y0, x1, y1 = NEAR[0]
    for at, n in (((x0, 0, 0), (1, 0, 0)), ((x1, 0, 0), (1, 0, 0)), ((0, y0, 0), (0, 1, 0)), ((0, y1, 0), (0, 1, 0))):
        big = [f for f in bm.faces if f.calc_area() > 4]
        bmesh.ops.bisect_plane(bm, geom=[*big, *{e for f in big for e in f.edges}, *{v for f in big for v in f.verts}], dist=1e-4, plane_co=at, plane_no=n)
    bm.to_mesh(o.data)
    bm.free()


def from_above(o):
    layer = second(o)
    me, M = o.data, o.matrix_world
    for f in me.polygons:
        zone = NEAR if inside(M @ f.center, NEAR) else FAR
        for i in f.loop_indices:
            p = M @ me.vertices[me.loops[i].vertex_index].co
            layer.data[i].uv = [min(1, max(0, c)) for c in spot(p, zone)]


def unfold(walls):
    """Every wall gets a place in the picture, big when it is near the player."""
    for o in walls:
        layer = second(o)
        o.data.uv_layers.active = layer
    bpy.ops.object.select_all(action='DESELECT')
    for o in walls:
        o.select_set(True)
    bpy.context.view_layer.objects.active = walls[0]
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=0, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    for o in walls:
        me = o.data
        layer = me.uv_layers.active
        uv = np.empty(len(me.loops) * 2)
        layer.data.foreach_get('uv', uv)
        uv = uv.reshape(-1, 2)
        # faces that hang together in the picture
        boss = list(range(len(me.polygons)))

        def top(i):
            while boss[i] != i:
                boss[i] = boss[boss[i]]
                i = boss[i]
            return i
        seen = {}
        for f in me.polygons:
            ends = [(me.loops[i].vertex_index, tuple(np.round(uv[i], 5))) for i in f.loop_indices]
            for a, b in zip(ends, ends[1:] + ends[:1]):
                k = (a, b) if a < b else (b, a)
                if k in seen:
                    boss[top(f.index)] = top(seen[k])
                seen[k] = f.index
        groups = {}
        for f in me.polygons:
            groups.setdefault(top(f.index), []).append(f)
        for fs in groups.values():
            loops = [i for f in fs for i in f.loop_indices]
            area = sum(f.area for f in fs)
            q = uv[loops]
            drawn = sum(abs(sum(uv[a][0] * uv[b][1] - uv[b][0] * uv[a][1] for a, b in zip(list(f.loop_indices), list(f.loop_indices)[1:] + [f.loop_indices[0]]))) / 2 for f in fs)
            d = min((o.matrix_world @ f.center - Vector((0, -12, 2))).length for f in fs)
            want = 1 / max(18, d) ** .9
            k = want * math.sqrt(area / max(drawn, 1e-12)) if drawn > 1e-12 else 0
            uv[loops] = (q - q.mean(0)) * k
        layer.data.foreach_set('uv', uv.ravel())
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=.0035, shape_method='AABB')
    bpy.ops.object.mode_set(mode='OBJECT')
    u, v, w, h = WALLS
    for o in walls:
        me = o.data
        uv = np.empty(len(me.loops) * 2)
        me.uv_layers.active.data.foreach_get('uv', uv)
        uv = uv.reshape(-1, 2).clip(0, 1) * (w, h) + (u, v)
        me.uv_layers.active.data.foreach_set('uv', (uv / SIZE).ravel())


def sheet(zone, name):
    """The picture from above is taken by a sheet that nothing else can see."""
    x0, y0, x1, y1 = zone[0]
    me = bpy.data.meshes.new(name)
    me.from_pydata([(x0, y0, FLOAT), (x1, y0, FLOAT), (x1, y1, FLOAT), (x0, y1, FLOAT)], [], [(0, 1, 2, 3)])
    layer = me.uv_layers.new(name='Light')
    for i, p in enumerate(((x0, y0), (x1, y0), (x1, y1), (x0, y1))):
        layer.data[i].uv = spot(p, zone)
    o = link(bpy.data.objects.new(name, me))
    for ray in ('camera', 'diffuse', 'glossy', 'transmission', 'volume_scatter', 'shadow'):
        setattr(o, 'visible_' + ray, False)
    plain = bpy.data.materials.get('Sheet') or bpy.data.materials.new('Sheet')
    plain.use_nodes = True
    me.materials.append(plain)
    return o


def sky():
    w = bpy.data.worlds.new('Sky')
    bpy.context.scene.world = w
    w.use_nodes = True
    t = w.node_tree
    im, turn, at = t.nodes.new('ShaderNodeTexEnvironment'), t.nodes.new('ShaderNodeMapping'), t.nodes.new('ShaderNodeTexCoord')
    im.image = bpy.data.images.load(str(TEXTURES / 'Sky.hdr'))
    turn.inputs['Rotation'].default_value[2] = math.radians(-90)       # Godot begins the panorama a quarter turn elsewhere
    t.links.new(at.outputs['Generated'], turn.inputs['Vector'])
    t.links.new(turn.outputs['Vector'], im.inputs['Vector'])
    t.links.new(im.outputs['Color'], t.nodes['Background'].inputs['Color'])
    return t.nodes['Background'].inputs['Strength']


def thin(me):
    """Leaves without a picture: every card is as small as the leaves on it cover, so no ray has to look through it."""
    me.materials[0] = m = bpy.data.materials.new('Thin leaves')
    m.use_nodes = True
    t = m.node_tree
    a, b, mix = t.nodes.new('ShaderNodeBsdfDiffuse'), t.nodes.new('ShaderNodeBsdfTranslucent'), t.nodes.new('ShaderNodeMixShader')
    for n in (a, b):
        n.inputs['Color'].default_value = (.055, .085, .030, 1)
    mix.inputs[0].default_value = .4
    t.links.new(a.outputs[0], mix.inputs[1])
    t.links.new(b.outputs[0], mix.inputs[2])
    t.links.new(mix.outputs[0], t.nodes['Material Output'].inputs['Surface'])
    v = np.array([p.co for p in me.vertices])
    for f in me.polygons:
        i = list(f.vertices)
        v[i] = v[i].mean(0) + (v[i] - v[i].mean(0)) * COVER ** .5
    me.vertices.foreach_set('co', v.ravel())


def forest(markers):
    """The trees stand in the light too, but have none in the picture."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(MODELS / 'Tree.glb'))
    parts = []
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.type == 'MESH' and not o.name.startswith('Contact'):
            if o.name.startswith('Leaves'):
                thin(o.data)
            else:
                o.data.materials[0] = material('Bark')
            parts.append((o.data, o.matrix_world.copy()))
    for o in new:
        bpy.data.objects.remove(o)
    out = []
    for m in markers:
        for data, at in parts:
            o = link(bpy.data.objects.new('Shade tree', data))
            o.matrix_world = m.matrix_world @ at
            out.append(o)
    return out


def shoot(objs, image, passes, samples, kind='DIFFUSE'):
    began = time.time()
    s = bpy.context.scene
    s.cycles.samples = samples
    for m in {m for o in objs for m in o.data.materials}:
        n = m.node_tree.nodes.get('Light') or m.node_tree.nodes.new('ShaderNodeTexImage')
        n.name, n.image = 'Light', image
        m.node_tree.nodes.active = n
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
        o.data.uv_layers.active = o.data.uv_layers['Light']
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.bake(type=kind, pass_filter=passes, margin=3, use_clear=True, uv_layer='Light')
    print('took', kind, passes, round(time.time() - began), 's', flush=True)
    p = np.empty(SIZE[0] * SIZE[1] * 4, np.float32)
    image.pixels.foreach_get(p)
    return p.reshape(SIZE[1], SIZE[0], 4)[:, :, :3].copy()


def fill(p, bad):
    """What lies inside a building takes the light of the street next to it, or the wall would get a black hem."""
    p = p.copy()
    known = ~bad
    for _ in range(24):
        near = np.zeros_like(p)
        n = np.zeros(known.shape)
        for a, b in ((0, 1), (0, -1), (1, 1), (1, -1)):
            k = np.roll(known, b, a)
            near += np.roll(p, b, a) * k[..., None]
            n += k
        new = ~known & (n > 0)
        p[new] = near[new] / n[new][:, None]
        known |= new
    return p


def bake(key, root, samples=int(os.environ.get('LIGHT_SAMPLES', 40))):
    objs = [o for o in root.children_recursive if o.type == 'MESH']
    named = lambda names: [o for o in objs if o.name.split('.')[0] in names]
    for o in named(('Ground', 'Paint')):
        cut(o)
    for o in named(FLAT):
        from_above(o)
    walls = named(UPRIGHT)
    unfold(walls)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.device = 'CPU'
    s.cycles.max_bounces, s.cycles.diffuse_bounces, s.cycles.transparent_max_bounces = 4, 3, 8
    s.cycles.use_adaptive_sampling = False
    s.render.threads_mode = 'AUTO'
    s.cycles.sample_clamp_indirect = 4
    s.cycles.use_denoising = False
    extra = forest([o for o in root.children_recursive if o.name.startswith('Spawn_Tree')])
    # one thing to take, or every wall would be a round of its own
    twins = []
    bpy.ops.object.select_all(action='DESELECT')
    for o in walls:
        t = link(o.copy())
        t.data = o.data.copy()
        t.data.transform(o.matrix_world)
        t.parent, t.matrix_world = None, Matrix()
        o.hide_render = True
        twins.append(t)
        t.select_set(True)
    bpy.context.view_layer.objects.active = twins[0]
    bpy.ops.object.join()
    twins = twins[:1]
    # These take the light of the ground they stand on, so they must not darken it.
    hidden = named(('Contact', 'Litter', 'Cables', 'Hedges', 'Furniture'))
    for o in hidden:
        o.hide_render = True
    sheets = [sheet(NEAR, 'Near'), sheet(FAR, 'Far')]
    image = bpy.data.images.new('Light', *SIZE, float_buffer=True, alpha=False)
    image.colorspace_settings.name = 'Non-Color'
    power = sky()
    sun = link(bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN')))
    x, y, z = SUN['towards']
    sun.rotation_euler = Vector((x, -z, y)).to_track_quat('Z', 'Y').to_euler()
    sun.data.color, sun.data.angle = SUN['color'], math.radians(1.2)
    takes = {}
    power.default_value, sun.data.energy = SKY, 0
    takes['sky'] = shoot([*twins, *sheets], image, {'DIRECT', 'INDIRECT'}, samples)
    power.default_value, sun.data.energy = 0, SUN['energy'] * math.pi
    takes['bounce'] = shoot([*twins, *sheets], image, {'INDIRECT'}, samples * 2 // 3)
    sun.data.color = (1, 1, 1)
    sun.data.energy = math.pi
    takes['sun'] = shoot([*twins, *sheets], image, {'DIRECT'}, 16)
    for o in [*extra, *twins, *sheets, sun]:
        bpy.data.objects.remove(o)
    for o in [*hidden, *walls]:
        o.hide_render = False
    for o in objs:
        if 'Light' in o.data.uv_layers and len(o.data.uv_layers) > 1:
            o.data.uv_layers.active = o.data.uv_layers[0]
            o.data.uv_layers[0].active_render = True
    OUT.mkdir(parents=True, exist_ok=True)
    np.savez_compressed(OUT / f'{key}.npz', **{k: v.astype(np.float16) for k, v in takes.items()})
    print('LIGHT', key, {k: v.mean().round(3) for k, v in takes.items()}, flush=True)


def quiet(p, seen, r):
    """Evens out the grain of the few rays that hit something bright, within what is drawn."""
    k = np.exp(-np.arange(-2 * r, 2 * r + 1) ** 2 / (2 * (r * .9) ** 2))
    n = seen.astype(float)
    p = p * n[..., None]
    for axis in (0, 1):
        p = sum(w * np.roll(p, i - 2 * r, axis) for i, w in enumerate(k))
        n = sum(w * np.roll(n, i - 2 * r, axis) for i, w in enumerate(k))
    return p / np.maximum(n, 1e-6)[..., None]


def finish(key):
    """From the takes to the two pictures for the game: the light, and where the sun gets."""
    d = {k: v.astype(np.float64) for k, v in np.load(OUT / f'{key}.npz').items()}
    seen = d['sky'].sum(2) > .012
    light = np.zeros_like(d['sky'])
    for zone, part, soft in ((NEAR, NEAR[1], 3), (FAR, FAR[1], 1), (None, WALLS, 1)):
        u, v, w, h = part
        at = np.s_[v:v + h, u:u + w]
        s = seen[at]
        sky, bounce = d['sky'][at], np.minimum(d['bounce'][at], 1.2)
        if zone:
            sky, bounce = quiet(sky, s, 1), quiet(bounce, s, soft)
            light[at] = fill(sky + bounce, ~s)
            d['sun'][at] = fill(d['sun'][at] / SUN['towards'][1], ~s)
        else:
            light[at] = sky + bounce
            # What faces away from the sun is dark anyway.
            n = d['sun'][at].max(2, keepdims=True)
            d['sun'][at] = np.minimum(1, n * 8)
    light *= MOOD
    OUT.mkdir(parents=True, exist_ok=True)
    for name, p, kind in (('light', light, 'OPEN_EXR'), ('sun', d['sun'].clip(0, 1), 'PNG')):
        im = bpy.data.images.new(name, *SIZE, float_buffer=kind != 'PNG', alpha=False)
        im.colorspace_settings.name = 'Non-Color'
        im.pixels.foreach_set(np.concatenate([p, np.ones((*p.shape[:2], 1))], 2).astype(np.float32).ravel())
        im.filepath_raw, im.file_format = str(OUT / f'{key}_{name}.{"exr" if kind != "PNG" else "png"}'), kind
        im.save()
        bpy.data.images.remove(im)


if __name__ == '__main__':
    import sys
    finish(sys.argv[1])
