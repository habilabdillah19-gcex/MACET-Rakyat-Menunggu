"""Renders the exported FBX files with Cycles. A look at the assets, not a Unity screenshot.
usage: render_preview.py <shot> <out.png> [samples]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
from common import *
SHOTS = dict(
    story=dict(d=12, story=True),
    # distance, target x, direction, extra vehicles (model, x), sample, options
    level1=dict(d=12, target=(1.1, 1), duck=0, flight=None, power=True),
    hit=dict(d=15, target=(0.35, 1), flight=.955, aim=1.25, power=False),
    level10=dict(d=22, target=(2.6, -1), others=[('Car_Mpv', -4.6, -1)], power=True),
    level18=dict(d=28, target=(-2.2, 1), others=[('Car_Taxi', 5.2, 1), ('Car_Suv', -9.4, 1)], bus=9.5, umbrella=True, power=True),
)
args = sys.argv[-3:] if sys.argv[-1].isdigit() else sys.argv[-2:] + ['48']
shot, out, samples = args[0], args[1], int(args[2])
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
LIB = {}


def load(name):
    """Imports a model once and keeps it as a collection for instancing."""
    if name not in LIB:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.fbx(filepath=str(MODELS / (name + '.fbx')))
        col = bpy.data.collections.new(name)
        for o in set(bpy.data.objects) - before:
            for c in list(o.users_collection):
                c.objects.unlink(o)
            col.objects.link(o)
            if o.type == 'MESH':
                for s in o.material_slots:
                    if s.material:
                        s.material = material(s.material.name.replace('imported ', '').split('.')[0])
        if name == 'Car_Target' and not SHOTS.get(shot, {}).get('umbrella'):
            for o in [o for o in col.objects if o.name.startswith('UmbrellaMesh')]:
                o.hide_render = True
        elif name == 'Car_Target':
            for o in [o for o in col.objects if o.name.split('.')[0] == 'Umbrella']:
                o.matrix_world = o.matrix_world @ Matrix.Rotation(math.radians(-50), 4, 'Y')
        if name == 'Cockpit':
            hidden = 'Held' if SHOTS.get(shot, {}).get('flight') else ('HeldSandal', 'HeldBoot')     # sneakers in hand
            for o in [o for o in col.objects if o.name.startswith(hidden)]:
                o.hide_render = True
        LIB[name] = col
    return LIB[name]


def place(name, matrix):
    if not (MODELS / (name + '.fbx')).exists():
        return None
    o = bpy.data.objects.new('i_' + name, None)
    sc.collection.objects.link(o)
    o.instance_type, o.instance_collection = 'COLLECTION', load(name)
    o.matrix_world = matrix
    return o


for m in list(bpy.data.materials):
    bpy.data.materials.remove(m)
city = load('City')
sc.collection.children.link(city)
bpy.context.view_layer.update()
for o in list(city.objects):
    if o.name.startswith('Spawn_'):
        model = o.name[6:].rsplit('_', 1)[0].split('.')[0]
        t, r, s = o.matrix_world.decompose()
        place(model, Matrix.LocRotScale(t, r, s))

S = SHOTS.get(shot, SHOTS['level1'])
cam_d = bpy.data.cameras.new('c')
cam = bpy.data.objects.new('c', cam_d)
sc.collection.objects.link(cam)
sc.camera = cam
eye = Vector((0, -S['d'], 1.7))
look = Vector((0, 0, 1.5))
if shot.startswith('free'):
    v = [float(x) for x in os.environ['CAM'].split(',')]
    eye, look = Vector(v[:3]), Vector(v[3:6])
if S.get('story'):
    eye, look = Vector((2.6, -6.6, 2.0)), Vector((.35, 0, 1.75))
cam.location = eye
cam.rotation_euler = (look - eye).to_track_quat('-Z', 'Y').to_euler()
cam_d.sensor_fit, cam_d.clip_start, cam_d.clip_end = 'VERTICAL', .05, 1500
fov = 58 - 14 * min(1, max(0, (S['d'] - 12) / 18))      # same rule as WorldSceneController.FieldOfView
cam_d.angle = math.radians(float(os.environ.get('FOV', fov)))
zoom = math.tan(math.radians(fov / 2)) / math.tan(math.radians(29))
spin = lambda direction: Matrix.Rotation(math.radians(90 * direction), 4, 'Z')   # model front is -Y
if S.get('story'):
    place('Car_Target', Matrix.Translation((.6, 0, 0)) @ spin(1))
elif not shot.startswith('free'):
    x, di = S['target']
    place('Car_Target', Matrix.Translation((x, 0, 0)) @ spin(di))
    for m, x, di in S.get('others', []):
        place(m, Matrix.Translation((x, 0, 0)) @ spin(di))
    if S.get('bus'):
        place('Bus', Matrix.Translation((S['bus'], -4.2, 0)) @ spin(1))
    place('Cockpit', Matrix.Translation(eye) @ Matrix.Diagonal((zoom, 1, zoom, 1)))
    G, H, EL = 9.81, 1.55, math.radians(22)

    def pos(p, t):
        v = 8 + 17 * p
        return H + v * math.sin(EL) * t - G / 2 * t * t, v * math.cos(EL) * t

    def power_for(d, h):
        a, b = 0, 1
        for _ in range(40):
            p = (a + b) / 2
            v = 8 + 17 * p
            y, _z = pos(p, d / (v * math.cos(EL)))
            a, b = (p, b) if y < h else (a, p)
        return p
    p = power_for(S['d'], S.get('aim', 1.81))
    v = 8 + 17 * p
    T = S['d'] / (v * math.cos(EL))
    side = lambda z: .26 * max(0, 1 - z / S['d']) ** 1.0   # drawn from the hand, meets the aim line at the lane
    if S.get('power'):
        path = Mesh()
        share = dict(level1=1, level10=.72, level18=.45).get(shot, 1)
        pts = [pos(p, T * (.10 + (share - .10) * i / 60)) for i in range(61)]
        for i in range(0, 60, 2):
            a, b = pts[i], pts[i + 1]
            w = .014 + .03 * i / 60
            path.tube([(side(a[1]), a[1] - S['d'], a[0]), (side(b[1]), b[1] - S['d'], b[0])], w, 'Accent', 8)
        o = path.object('path', weld=False)
        o.visible_shadow = False
        e = pts[-1]
        ring = Mesh()
        ring.tube([(side(e[1]) + math.cos(a) * .42, e[1] - S['d'], e[0] + math.sin(a) * .42) for a in (2 * math.pi * k / 40 for k in range(41))], .03, 'Accent', 6, False)
        ring.object('ring').visible_shadow = False
    if S.get('flight'):
        y, z = pos(p, T * S['flight'])
        place('Shoe_Sneaker', Matrix.Translation((side(z), z - S['d'], y)) @ Matrix.Rotation(1.0, 4, 'X') @ Matrix.Rotation(.5, 4, 'Z'))

# sky: real HDR photo for light and reflections, same file as the Unity skybox
w = bpy.data.worlds.new('w')
sc.world = w
w.use_nodes = True
nt = w.node_tree
bg = nt.nodes['Background']
env = nt.nodes.new('ShaderNodeTexEnvironment')
env.image = bpy.data.images.load(str(TEXTURES / 'Sky.hdr'))
mp = nt.nodes.new('ShaderNodeMapping')
tc = nt.nodes.new('ShaderNodeTexCoord')
nt.links.new(tc.outputs['Generated'], mp.inputs['Vector'])
nt.links.new(mp.outputs['Vector'], env.inputs['Vector'])
nt.links.new(env.outputs['Color'], bg.inputs['Color'])
mp.inputs['Rotation'].default_value.z = math.radians(float(os.environ.get('SKYROT', TABLE['skyRotation'])))
bg.inputs[1].default_value = TABLE['skyExposure']
sun = bpy.data.lights.new('s', 'SUN')
sun.energy, sun.color, sun.angle = TABLE['sunStrength'], TABLE['sunColor'], .012
so = bpy.data.objects.new('s', sun)
sc.collection.objects.link(so)
so.rotation_euler = Vector(TABLE['sunDirection']).to_track_quat('-Z', 'Y').to_euler()

# distance haze, cheap: mist pass blended in the compositor-free way (a thin emissive mix in materials would cost more)
r = sc.render
r.engine = 'CYCLES'
sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.max_bounces = samples, True, 4
sc.cycles.transparent_max_bounces = 12
sc.cycles.caustics_reflective = sc.cycles.caustics_refractive = False
sc.view_settings.view_transform, sc.view_settings.look = 'AgX', 'AgX - Medium High Contrast'
sc.view_settings.exposure = TABLE['exposure']
scale = float(os.environ.get('SCALE', 1))
r.resolution_x, r.resolution_y = (int(900 * scale), int(1600 * scale)) if os.environ.get('WIDE') is None else (int(1600 * scale), int(900 * scale))
r.filepath = out
bpy.context.view_layer.use_pass_mist = False
if __name__ == '__main__':
    bpy.ops.render.render(write_still=True)
