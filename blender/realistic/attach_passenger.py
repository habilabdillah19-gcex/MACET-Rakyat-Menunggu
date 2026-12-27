"""Puts the passenger and a folded-away umbrella into the open roof of the fictional car."""
from common import *


def run(root):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(MODELS / 'Passenger.glb'))
    new = set(bpy.data.objects) - before
    p = empty('Passenger_', (0, .58, .955), root)
    pivot = next(o for o in new if o.name.split('.')[0] == 'WaveArm')
    elbow = pivot.matrix_world.translation.copy()
    arm = empty('WaveArm_', elbow, p)
    for o in new:
        if o.type == 'MESH':
            me = o.data.copy()
            me.transform(o.matrix_world)
            for a in list(me.color_attributes):
                me.color_attributes.remove(a)      # shaded again inside the car
            swings = o.parent == pivot
            if swings:
                me.transform(Matrix.Translation(-elbow))
            for s in range(len(me.materials)):
                n = me.materials[s].name.replace('imported ', '').split('.')[0]
                me.materials[s] = material(n)
            q = link(bpy.data.objects.new(o.name.split('.')[0], me))
            q.parent = arm if swings else p
    for o in new:
        bpy.data.objects.remove(o)
    p.name, arm.name = 'Passenger', 'WaveArm'
    u = empty('Umbrella', (.34, .62, 1.96), root)
    m = Mesh()
    m.tube([(0, 0, 0), (0, 0, 1.12)], .011, 'Chrome', 8)
    rows = []
    n = 32
    for i in range(7):
        a = i / 6
        r = .78 * math.sin(a * 1.25) / math.sin(1.25)
        rows.append([(r * math.cos(t) * (1 - .05 * a * abs(math.sin(4 * t))), r * math.sin(t) * (1 - .05 * a * abs(math.sin(4 * t))), 1.10 - .30 * a * a) for t in (2 * math.pi * k / n for k in range(n))])
    # Cloth with two sides. The inside lies 4 mm lower: two faces on the same corners would be merged into one.
    m.grid(rows, lambda i, j: 'Umbrella' if (j // 4) % 2 else 'Cloth Maroon', close=True, flip=True)
    m.grid([[(x, y, z - .004) for x, y, z in row] for row in rows], 'Umbrella', close=True)
    m.object('UmbrellaMesh', u)
