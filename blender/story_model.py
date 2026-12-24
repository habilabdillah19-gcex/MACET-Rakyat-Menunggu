"""Story-only vehicle and anonymous character, used by story_cutaway.py and export_runtime_props.py.
Non-interactive fictional civic scene. No aiming, projectile, collision or gameplay HUD."""
import bpy,math
from mathutils import Vector
scene=bpy.context.scene
# Keep city, generic residents and background; remove traffic, rider POV props from this cutaway.
for o in bpy.data.objects:
    if o.name.startswith(('AmbientCar_','Rider_','PreviewCockpit')):
        for c in [o,*o.children_recursive]:c.hide_render=True
# Use a stationary, invented open-roof parade vehicle for story only.
def mat(n,c,rough=.58,metal=0):
 m=bpy.data.materials.new(n);m.diffuse_color=(*c,1);m.use_nodes=True;b=m.node_tree.nodes.get('Principled BSDF');b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal;return m
paint=mat('Fictional muted turquoise',(.10,.24,.21),.31,.15)
trim=mat('Trim',(.035,.05,.055),.46);glass=mat('Blue gray glass',(.09,.17,.20),.2,.32)
rub=mat('Tire',(.025,.03,.028),.85);rim=mat('Rim',(.46,.49,.46),.31,.65)
warm=mat('Cream trim',(.8,.74,.63),.52);red=mat('Rear lamp',(.53,.065,.035),.38)
jacket=mat('Fictional civic character blue jacket',(.075,.15,.27),.86)
shirt=mat('Shirt',(.77,.75,.66),.84);tie=mat('Tie',(.30,.14,.12),.7)
skin=mat('Character skin',(.55,.34,.21),.64);hair=mat('Character hair',(.085,.07,.057),.84)
suitdark=mat('Suit shadow',(.05,.10,.18),.9)
def empty(n,loc=(0,0,0),parent=None):
 o=bpy.data.objects.new(n,None);scene.collection.objects.link(o);o.parent=parent;o.location=loc;return o
def mesh(name,kind,loc,scale,m,parent,rotation=None,bevel=0):
 if kind=='box':bpy.ops.mesh.primitive_cube_add(size=1)
 elif kind=='ball':bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,radius=.5)
 elif kind=='cyl':bpy.ops.mesh.primitive_cylinder_add(vertices=24,radius=.5,depth=1)
 else:bpy.ops.mesh.primitive_torus_add(major_segments=24,minor_segments=10,major_radius=.4,minor_radius=.10)
 o=bpy.context.object;o.name=name;o.parent=parent;o.location=loc;o.scale=scale
 if rotation is not None:o.rotation_euler=rotation
 o.data.materials.append(m)
 if kind!='box':
  for poly in o.data.polygons:poly.use_smooth=True
 if bevel:
  mod=o.modifiers.new('Soft edges','BEVEL');mod.width=bevel;mod.segments=3;o.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
 return o
def box(n,l,s,m,p,b=.05):return mesh(n,'box',l,s,m,p,bevel=b)
def ball(n,l,s,m,p,r=None):return mesh(n,'ball',l,s,m,p,r)
def rod(n,a,b,r,m,p):
 a,b=Vector(a),Vector(b)
 o=mesh(n,'cyl',(a+b)/2,(r*2,r*2,(b-a).length),m,p)
 o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return o
vehicle=empty('Story_vehicle_parked',(0,1.0,0))
# Rounded fictional MPV-like shape, no brand, plate, official markings or real details.
box('Chassis',(0,0,.65),(4.5,1.94,.84),paint,vehicle,.13)
box('Front hood',(1.48,0,1.05),(1.20,1.82,.30),paint,vehicle,.09)
box('Front lower trim',(2.22,0,.56),(.12,1.86,.19),trim,vehicle)
box('Rear trim',(-2.22,0,.56),(.12,1.86,.19),trim,vehicle)
for x in (-1.42,1.42):
 for y in (-.98,.98):
  mesh('Tire','torus',(x,y,.36),(.74,.74,1.05),rub,vehicle,(math.pi/2,0,0))
  mesh('Wheel disc','cyl',(x,y,.36),(.49,.49,.22),rim,vehicle,(math.pi/2,0,0))
# Partial cabin with a visible, broad cartoon roof cutout around the fictional character.
for y in (-.82,.82):
 box('Cabin lower side',(0,y,1.02),(2.83,.15,.39),paint,vehicle,.02)
 box('Side window front',(.82,y,1.38),(1.18,.08,.51),glass,vehicle,.02)
 box('Side window rear',(-.82,y,1.38),(1.18,.08,.51),glass,vehicle,.02)
 box('Window pillar',(.03,y,1.4),(.10,.14,.68),paint,vehicle,.01)
 box('Roof side rail',(0,y,1.75),(2.92,.17,.13),paint,vehicle,.04)
box('Front windshield',(1.44,0,1.39),(.10,1.62,.58),glass,vehicle,.04)
box('Rear windshield',(-1.44,0,1.39),(.10,1.62,.58),glass,vehicle,.04)
box('Roof front section',(.99,0,1.76),(.91,1.74,.13),paint,vehicle,.05)
box('Roof rear section',(-.99,0,1.76),(.91,1.74,.13),paint,vehicle,.05)
for y in (-.57,.57):
 box('Front light',(2.27,y,.91),(.08,.34,.18),warm,vehicle,.02)
 box('Rear light',(-2.27,y,.90),(.08,.31,.18),red,vehicle,.02)
# Anonymous stylized story character, no resemblance to a known person.
person=empty('Fictional_civic_character',(0,0,1.68),vehicle)
# Face toward camera along -Y; torso emerges from open roof, waist concealed.
ball('Torso',(0,0,.31),(.51,.34,.67),jacket,person)
box('Shirt triangle-ish insert',(0,-.168,.41),(.18,.025,.37),shirt,person,.01)
box('Tie',(0,-.19,.38),(.052,.025,.31),tie,person,.008)
rod('Neck',(0,0,.57),(0,0,.69),.072,skin,person)
ball('Head',(0,-.005,.82),(.30,.28,.35),skin,person)
ball('Hair',(0,.015,.95),(.31,.27,.13),hair,person)
ball('Nose',(0,-.15,.81),(.055,.07,.069),skin,person)
for s in (-1,1):
 ball('Eye',(s*.054,-.139,.86),(.027,.023,.022),trim,person)
 ball('Ear',(s*.151,0,.81),(.042,.06,.078),skin,person)
rod('Smile',(-.047,-.143,.758),(.047,-.143,.758),.009,hair,person)
rod('Resting left sleeve',(-.23,0,.47),(-.40,-.22,.16),.085,jacket,person)
ball('Resting hand',(-.40,-.24,.15),(.134,.095,.10),skin,person)
# simple stylized greeting wave, unrelated to the gameplay.
arm=empty('GreetingArm',(.21,0,.47),person)
rod('Upper sleeve',(0,0,0),(.19,-.035,.17),.082,jacket,arm)
forearm=empty('GreetingForearm',(.19,-.035,.17),arm)
rod('Forearm sleeve',(0,0,0),(.035,-.02,.25),.071,jacket,forearm)
ball('Greeting hand',(.035,-.025,.30),(.13,.08,.17),skin,forearm)
for i in range(4):
 ball('Finger',(-.015+i*.028,-.025,.382),(.027,.053,.078-i*.006),skin,forearm)
