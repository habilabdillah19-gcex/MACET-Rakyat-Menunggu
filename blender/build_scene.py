"""Original fictional intersection scene. Built with Blender, export mesh for Unity.
No real location/official/vehicle targeting. All positions are fictional visual scene units."""
import bpy, math, random, os
from mathutils import Vector
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
R=random.Random(20261224)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=56
scene.cycles.use_denoising=False
scene.render.resolution_x=720
scene.render.resolution_y=1280
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.threads_mode='FIXED'
scene.render.threads=8
scene.view_settings.view_transform='AgX'
scene.world=bpy.data.worlds.new('Soft morning sky')
scene.world.use_nodes=True
back=scene.world.node_tree.nodes.get('Background')
back.inputs[0].default_value=(.56,.69,.80,1)
back.inputs[1].default_value=.52
# Materials: procedural Blender surface detail; Unity FBX exports base colors, not procedural shaders.
def mat(name,col,rough=.68,metal=0,noise=False,scale=65):
    m=bpy.data.materials.new(name);m.diffuse_color=(*col,1);m.use_nodes=True
    n=m.node_tree.nodes;ln=m.node_tree.links;bs=n.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*col,1);bs.inputs['Roughness'].default_value=rough;bs.inputs['Metallic'].default_value=metal
    if noise:
        tex=n.new('ShaderNodeTexNoise');tex.inputs['Scale'].default_value=scale;tex.inputs['Detail'].default_value=3
        coord=n.new('ShaderNodeTexCoord'); ln.new(coord.outputs['Object'],tex.inputs['Vector'])
        ramp=n.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].position=.18;ramp.color_ramp.elements[0].color=tuple(max(0,v*.68) for v in col)+(1,)
        ramp.color_ramp.elements[1].position=.82;ramp.color_ramp.elements[1].color=tuple(min(1,v*1.27) for v in col)+(1,)
        ln.new(tex.outputs['Fac'],ramp.inputs[0]);ln.new(ramp.outputs[0],bs.inputs['Base Color'])
        bump=n.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.20;bump.inputs['Distance'].default_value=.034
        ln.new(tex.outputs['Fac'],bump.inputs['Height']);ln.new(bump.outputs[0],bs.inputs['Normal'])
    return m
asphalt=mat('Asphalt fine aggregate',(0.105,.119,.122),.81,noise=True,scale=19)
sidewalk=mat('Concrete paving',(.39,.39,.34),.88,noise=True,scale=9)
curb=mat('Curb concrete',(.58,.57,.53),.76,noise=True,scale=11)
dark=mat('Dark trim',(.045,.064,.059),.5)
rubber=mat('Rubber tire',(.022,.025,.024),.96)
metal=mat('Brushed alloy',(.41,.46,.45),.39,.75)
chrome=mat('Satin metal',(.20,.24,.22),.34,.65)
glass=mat('Tinted glass',(.085,.17,.21),.22,.45)
roof=mat('Metal roofing',(.18,.23,.22),.64,noise=True,scale=24)
cream=mat('Road marking ivory',(.86,.84,.68),.8)
white=mat('Off white',(.74,.74,.65),.6)
red=mat('Tail lamp red',(.57,.044,.025),.35)
light_red=mat('Traffic red signal',(.8,.024,.011),.2)
bs=light_red.node_tree.nodes.get('Principled BSDF');bs.inputs['Emission Color'].default_value=(1,.018,.004,1);bs.inputs['Emission Strength'].default_value=2.3
amber=mat('Signal inactive amber',(.23,.16,.048),.6)
green=mat('Signal inactive green',(.07,.22,.10),.65)
trunk=mat('Tree bark',(.16,.103,.067),.88,noise=True,scale=12)
leaves=[mat('Leaf canopy '+str(i),c,.88) for i,c in enumerate([(.12,.23,.095),(.19,.31,.115),(.24,.35,.14),(.12,.28,.14),(.28,.38,.17)])]
plaster=[mat('Plaster '+str(i),c,.77,noise=True,scale=7) for i,c in enumerate([(.51,.49,.41),(.62,.59,.49),(.43,.48,.43),(.57,.60,.57),(.41,.38,.35),(.68,.62,.52)])]
window_m=[mat('Window '+str(i),c,.25,.25) for i,c in enumerate([(.07,.14,.17),(.17,.25,.27),(.31,.34,.29),(.09,.14,.13)])]
skin=[mat('Skin '+str(i),c,.58) for i,c in enumerate([(.48,.30,.18),(.67,.45,.29),(.37,.24,.17),(.57,.37,.23)])]
jackets=[mat('Jacket '+str(i),c,.91) for i,c in enumerate([(.13,.26,.29),(.21,.27,.16),(.35,.16,.10),(.26,.24,.19),(.33,.36,.32),(.49,.42,.23),(.14,.15,.18),(.53,.52,.43)])]
pants=[mat('Trouser '+str(i),c,.85) for i,c in enumerate([(.057,.077,.078),(.14,.19,.21),(.19,.17,.14),(.12,.14,.13)])]
paints=[mat('Vehicle paint '+str(i),c,.32,.11) for i,c in enumerate([(.14,.26,.21),(.49,.43,.21),(.37,.40,.38),(.15,.21,.24),(.65,.66,.61),(.29,.17,.12)])]
# Reusable primitive meshes per material, for source scene sharing and performance.
cache={}
def primitive(kind,material):
    key=(kind,material.name)
    if key in cache:return cache[key]
    if kind=='box':bpy.ops.mesh.primitive_cube_add(size=1)
    elif kind=='ball':bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,radius=.5)
    elif kind=='ico':bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=.5)
    elif kind=='cyl':bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=.5,depth=1)
    elif kind=='torus':bpy.ops.mesh.primitive_torus_add(major_segments=16,minor_segments=8,major_radius=.4,minor_radius=.10)
    else:raise ValueError(kind)
    ob=bpy.context.object;mesh=ob.data;mesh.materials.append(material);mesh.name=kind+'_'+material.name
    if kind!='box':
        for poly in mesh.polygons:poly.use_smooth=True
    bpy.data.objects.remove(ob,do_unlink=True);cache[key]=mesh;return mesh
def obj(name,k,loc,scale,m,parent=None,rot=None):
    ob=bpy.data.objects.new(name,primitive(k,m));scene.collection.objects.link(ob);ob.parent=parent;ob.location=loc;ob.scale=scale
    if rot:ob.rotation_euler=rot
    return ob
def box(n,l,s,m,p=None,r=None):return obj(n,'box',l,s,m,p,r)
def ball(n,l,s,m,p=None,r=None):return obj(n,'ball',l,s,m,p,r)
def cyl(n,l,s,m,p=None,r=None):return obj(n,'cyl',l,s,m,p,r)
def torus(n,l,s,m,p=None,r=None):return obj(n,'torus',l,s,m,p,r)
def empty(n,l=(0,0,0),p=None):
    o=bpy.data.objects.new(n,None);scene.collection.objects.link(o);o.parent=p;o.location=l;return o
def rod(n,a,b,r,m,p=None):
    a,b=Vector(a),Vector(b);o=cyl(n,(a+b)/2,(2*r,2*r,(b-a).length),m,p)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return o
world=empty('Fictional_Intersection')
# T-street, fictional layout, no location data. All values art units.
box('Terrain',(0,9,-.3),(88,84,.46),plaster[2],world)
box('Approach_Road',(0,-20,-.06),(12.0,40.5,.15),asphalt,world)
box('Cross_Street',(0,1,-.055),(64,10,.15),asphalt,world)
for x in (-7.4,7.4):
    box('Sidewalk',(x,-20,.04),(2.4,39,.15),sidewalk,world)
    box('Curb',(x+(1.24 if x<0 else -1.24),-20,.08),(.20,39,.17),curb,world)
    # Paving seams as geometry, not photo texture.
    for z in range(-39,-1,2):
        box('Paver seam',(x,z,.12),(2.35,.023,.012),dark,world)
# Near-side sidewalks stop at the T approach instead of blocking the road.
for side in (-1,1):
    box('Cross sidewalk',(side*19,-4.2,.05),(25.7,1.8,.19),sidewalk,world)
    box('Cross curb',(side*19,-3.29,.09),(25.7,.18,.18),curb,world)
box('Far sidewalk',(0,7.2,.05),(64,1.8,.19),sidewalk,world)
box('Far curb',(0,6.29,.09),(64,.18,.18),curb,world)
# road centre markings, stop line and pedestrian crossing, generic
for y in range(-38,-6,4):
    box('Lane dash',(0,y,.031),(.11,1.9,.017),cream,world)
for x in range(-29,30,4):
    box('Cross dash',(x,1,.032),(1.9,.12,.013),cream,world)
box('Stop line',(0,-4.9,.045),(11.6,.19,.02),cream,world)
for x in [-5.3,-4.45,-3.6,-2.75,-1.9,-1.05,-.2,.65,1.5,2.35,3.2,4.05,4.9]:
    box('Crossway stripe',(x,-2.85,.04),(.48,2.1,.02),cream,world)
# Buildings facing both approaches; believable modular facade, repetitive window modules, awnings.
def building(n,x,y,w,d,h,front='x+',floors=4):
    p=empty(n,(x,y,0),world);m=R.choice(plaster)
    box('Volume',(0,0,h*.5),(w,d,h),m,p);box('Parapet',(0,0,h+.14),(w+.14,d+.14,.30),roof,p)
    # facade facing street, inset window with trim, and sill.
    facade_x=front.startswith('x');sign=1 if front.endswith('+') else -1
    span=d if facade_x else w;ncols=max(2,int(span/2.0));floorH=h/floors
    for floor in range(floors):
        zh=(floor+.60)*floorH
        for col in range(ncols):
            u=-span/2+(col+.5)*span/ncols
            loc=(sign*(w/2+.02),u,zh) if facade_x else (u,sign*(d/2+.02),zh)
            sc=(.07,1.07,min(1.36,floorH*.65)) if facade_x else (1.07,.07,min(1.36,floorH*.65))
            box('Window casing',loc,tuple(v+(.06 if j!= (0 if facade_x else 1) else 0) for j,v in enumerate(sc)),dark,p)
            loc2=list(loc);loc2[0 if facade_x else 1]+=sign*.05
            box('Window pane',loc2,sc,R.choice(window_m),p)
            loc3=list(loc2);loc3[2]-=.69
            box('Window sill',loc3,(.25,1.22,.09) if facade_x else (1.22,.25,.09),curb,p)
        loc=(sign*(w/2+.035),0,floor*floorH+.12) if facade_x else (0,sign*(d/2+.035),floor*floorH+.12)
        box('Facade band',loc,(.12,d+.05,.13) if facade_x else (w+.05,.12,.13),R.choice(plaster),p)
    # glazed street-level door
    loc=(sign*(w/2+.10),0,1.1) if facade_x else (0,sign*(d/2+.10),1.1)
    box('Shopfront',loc,(.09,2.5,2.0) if facade_x else (2.5,.09,2.0),glass,p)
    loc=(sign*(w/2+.68),0,2.5) if facade_x else (0,sign*(d/2+.68),2.5)
    box('Awning',loc,(1.35,3.1,.13) if facade_x else (3.1,1.35,.13),R.choice(paints),p)
for side in (-1,1):
    for i,y in enumerate(range(-34,-5,8)):
        building('Street building',side*(13+R.uniform(0,1)),y,8,7,R.uniform(8,13),'x+' if side<0 else 'x-',R.choice([3,4]))
for i,x in enumerate(range(-26,27,8)):
    building('Far block',x,13+R.uniform(0,1),7.6,9,R.uniform(11,20),'y-',R.choice([4,5,6]))
# Distant office blocks, simplified silhouette (not actual skyline)
for i,x in enumerate(range(-32,34,9)):
    p=empty('Distant skyline',(x,28+R.uniform(-2,3),0),world)
    h=R.uniform(18,31)
    box('Distant tower',(0,0,h/2),(6.8,9,h),plaster[i%len(plaster)],p)
    for z in range(2,int(h)-2,3):
        box('Distant window band',(0,-4.52,z),(5.5,.08,.9),window_m[i%len(window_m)],p)
# Plantings and street furniture
def tree(x,y,scale):
    p=empty('Tree',(x,y,0),world)
    rod('Trunk',(0,0,0),(0,0,2.9*scale),.13*scale,trunk,p)
    for i in range(8):
        a=R.uniform(0,math.tau);d=R.uniform(.1,1.1)*scale
        end=(d*math.cos(a),d*math.sin(a),R.uniform(2.45,3.9)*scale)
        rod('Branch',(0,0,1.8*scale),end,.036*scale,trunk,p)
        obj('Foliage canopy','ico',end,(R.uniform(1.6,2.6)*scale,R.uniform(1.5,2.6)*scale,R.uniform(1.5,2.7)*scale),R.choice(leaves),p)
        for j in range(4):
            q=(end[0]+R.uniform(-.75,.75)*scale,end[1]+R.uniform(-.75,.75)*scale,end[2]+R.uniform(-.55,.65)*scale)
            obj('Foliage detail','ico',q,(R.uniform(.63,1.14)*scale,R.uniform(.62,1.05)*scale,R.uniform(.65,1.10)*scale),R.choice(leaves),p)
for side in (-1,1):
    for y in (-29,-20,-11,-6):tree(side*8.15,y,R.uniform(.85,1.13))
for x in range(-22,24,7):tree(x,8.7,R.uniform(.9,1.2))
def lamp(x,y,d):
    p=empty('Street lamp',(x,y,0),world)
    rod('Pole',(0,0,.06),(0,0,5.2),.062,metal,p)
    rod('Lamp arm',(0,0,5.2),(d*.82,0,5.4),.038,metal,p)
    box('Light fixture',(d*.88,0,5.37),(.43,.20,.12),roof,p)
    box('Diffuser',(d*.88,0,5.30),(.32,.14,.035),white,p)
for side in (-1,1):
    for y in (-32,-17,-5):lamp(side*6.7,y,-side)
def flag(x,y):
    p=empty('Street flag',(x,y,0),world)
    rod('Pole',(0,0,0),(0,0,3.8),.022,metal,p)
    box('Red upper flag',(.36,0,3.48),(.70,.035,.24),red,p)
    box('White lower flag',(.36,0,3.25),(.70,.035,.24),white,p)
for x in (-10,10):flag(x,7.4)
def signal(x,y):
    p=empty('Generic traffic signal',(x,y,0),world)
    rod('Pole',(0,0,0),(0,0,4.45),.075,metal,p)
    box('Signal housing',(0,-.16,4.12),(.35,.42,.94),dark,p)
    for i,m in enumerate((light_red,amber,green)):
        cyl('Signal lens',(0,-.39,4.42-i*.28),(.22,.22,.10),m,p,(math.pi/2,0,0))
signal(5.4,-3.6);signal(-5.4,-3.4)
# Generic traffic models, no real motorcade or official depiction.
def wheel(p,x,y,z=.33,r=.32):
    torus('Tire',(x,y,z),(r/.5,r/.5,.18/.2),rubber,p,(0,math.pi/2,0))
    cyl('Rim',(x,y,z),(r*1.22,r*1.22,.19),metal,p,(0,math.pi/2,0))
def car(name,x,y,col,kind='sedan'):
    p=empty(name,(x,y,0),world)
    # front points in +X, scenery only
    L,W,H={'sedan':(3.9,1.72,1.4),'hatch':(3.2,1.66,1.55),'minivan':(4.4,1.86,1.90),'van':(4.8,1.95,2.15)}[kind]
    base=box('Lower body',(0,0,.62),(L,W,.73),col,p)
    bev=base.modifiers.new('Soft body edges','BEVEL');bev.width=.10;bev.segments=2;base.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
    cabin=box('Cabin',(-.10,0,(H+.94)/2),(L*(.64 if kind in ('sedan','hatch') else .82),W*.84,max(.46,H-.94)),glass,p)
    cabin.modifiers.new('Cabin corner radius','BEVEL').width=.08
    for xx in (-.55,.45):
        for yy in (-W*.425,W*.425):
            box('Window pillar',(xx,yy,(H+.94)/2),(.055,.028,max(.40,H-.97)),col,p)
    
    top=box('Painted roof',(-.1,0,H),(L*(.65 if kind in ('sedan','hatch') else .82),W*.85,.12),col,p)
    for xx in (-L*.26,L*.26):
        for yy in (-W*.5,W*.5):
            torus('Tire',(xx,yy,.34),(.33/.5,.33/.5,.20/.2),rubber,p,(math.pi/2,0,0))
            cyl('Wheel rim',(xx,yy,.34),(.43,.43,.205),metal,p,(math.pi/2,0,0))
    for yy in (-W*.34,W*.34):
        box('Headlamp',(L*.5+.012,yy,.72),(.05,.28,.17),cream,p)
        box('Rear lamp',(-L*.5-.02,yy,.74),(.045,.22,.17),red,p)
    box('Lower trim',(0,0,.35),(L*.95,W*.98,.1),dark,p)
    return p
for i,(x,y,k) in enumerate([(-16,2.1,'hatch'),(-9,2.1,'minivan'),(-2.1,2.1,'sedan'),(6,2.1,'van'),(14,2.1,'sedan')]):
    car('AmbientCar_'+str(i),x,y,paints[i%len(paints)],k)
# Modular scooters and seated riders, no real people. Wheels oriented along x axis; front points +Y.
def scooter(p,paint):
    for yy in (-.64,.64):
        torus('Scooter tire',(0,yy,.28),(.54,.54,.57),rubber,p,(0,math.pi/2,0))
        cyl('Scooter rim',(0,yy,.28),(.31,.31,.15),metal,p,(0,math.pi/2,0))
    ball('Back body',(0,-.26,.67),(.49,.91,.51),paint,p)
    box('Foot board',(0,.13,.45),(.41,.63,.10),dark,p)
    ball('Front fairing',(0,.46,.79),(.37,.30,.61),paint,p)
    ball('Seat',(0,-.19,.92),(.44,.65,.18),dark,p)
    rod('Front fork',(.0,.66,.28),(0,.45,.99),.035,metal,p)
    rod('Steering',(0,.45,.99),(0,.32,1.18),.038,dark,p)
    rod('Handlebar',(-.31,.31,1.18),(.31,.31,1.18),.025,dark,p)
    box('Tail lamp',(0,-.68,.76),(.26,.06,.12),red,p)
    box('Number placeholder',(0,-.72,.60),(.23,.025,.10),dark,p)
    ball('Headlamp',(0,.63,.94),(.22,.08,.14),cream,p)
def rider(n,x,y,jacket,skinmat,helmet):
    p=empty(n,(x,y,0),world);scooter(p,R.choice(paints))
    ball('Hips',(0,-.24,1.0),(.40,.31,.33),pants[0],p)
    ball('Jacket torso',(0,-.15,1.28),(.49,.34,.61),jacket,p,(-.13,0,0))
    rod('Neck',(0,-.09,1.48),(0,-.04,1.58),.08,skinmat,p)
    ball('Helmet',(0,-.025,1.68),(.31,.35,.33),helmet,p)
    ball('Helmet visor',(0,.121,1.69),(.28,.07,.16),glass,p)
    for side in (-1,1):
        rod('Upper arm',(side*.21,-.12,1.42),(side*.31,.04,1.24),.076,jacket,p)
        rod('Sleeve',(side*.31,.04,1.24),(side*.28,.31,1.18),.067,jacket,p)
        ball('Hand',(side*.28,.32,1.18),(.10,.12,.085),skinmat,p)
        rod('Thigh',(side*.15,-.24,.99),(side*.25,.18,.78),.088,pants[1],p)
        rod('Leg',(side*.25,.18,.78),(side*.23,.19,.48),.067,pants[1],p)
        ball('Shoe',(side*.23,.25,.46),(.13,.24,.105),dark,p)
    return p
# stylized queue in small fictional scene; leave center camera lane clear for scenic viewing
for row,y in enumerate([-6.2,-8.7,-11.2,-13.7,-16.2,-18.7,-21.2,-23.7,-26.2,-28.7]):
    xs=[-4,-2.2,2.15,4] if row%2==0 else [-4.5,-2.8,1.95,3.7]
    for col,x in enumerate(xs):
        rider('Rider_'+str(row)+'_'+str(col),x+R.uniform(-.17,.17),y+R.uniform(-.16,.16),R.choice(jackets),R.choice(skin),R.choice([dark,white,paints[0],paints[5],metal]))
# Pedestrians along sidewalks, anonymous/stylized
def pedestrian(name,x,y,rot=0,controller=False):
    p=empty(name,(x,y,0),world);p.rotation_euler[2]=rot
    j=plaster[2] if controller else R.choice(jackets);s=R.choice(skin);tr=R.choice(pants)
    ball('Torso',(0,0,1.15),(.43,.29,.63),j,p)
    rod('Neck',(0,0,1.42),(0,0,1.54),.075,s,p)
    ball('Head',(0,0,1.61),(.245,.26,.29),s,p)
    ball('Hair or cap',(0,-.015,1.70),(.255,.25,.14),dark,p)
    for side in (-1,1):
        rod('Arm',(side*.21,0,1.34),(side*.28,.025,.89),.067,j,p)
        ball('Hand',(side*.28,.025,.85),(.12,.11,.13),s,p)
        rod('Trouser',(side*.11,0,.88),(side*.12,0,.12),.085,tr,p)
        ball('Foot',(side*.12,.06,.08),(.17,.28,.13),dark,p)
    if controller:box('Visibility panel',(0,-.156,1.19),(.30,.028,.17),cream,p)
    return p
for side in (-1,1):
    for i in range(23):
        x=side*R.uniform(6.75,8.05);y=-4.5-i*.9+R.uniform(-.2,.2)
        pedestrian('Resident',x,y,side*math.pi/2)
for i in range(18):
    pedestrian('Resident',-13+i*1.45,7.2+R.uniform(-.45,.35),math.pi)
pedestrian('Generic_traffic_controller',-5.15,-4.1,0,True)
# markers for runtime Unity camera. Empty markers contain only fictional art coordinates.
front_pos=(.35,-10.4,1.70);rear_pos=(.22,-27.4,1.72)
front_target=(.35,2.8,1.47);rear_target=(.22,1.5,1.40)
for name,pos in [('CameraFrontMarker',front_pos),('CameraRearMarker',rear_pos),('LookFrontMarker',front_target),('LookRearMarker',rear_target)]:
    empty(name,pos,world)
# Render-only cockpit (not included in FBX; Unity starter has unobstructed gameplay camera).
def cockpit(name,pos):
    p=empty(name,(pos[0],pos[1]+.80,pos[2]-.63))
    ball('Instrument hull',(0,0,.0),(.67,.38,.26),dark,p)
    ball('Dial',(0,-.04,.126),(.27,.20,.035),glass,p)
    rod('Handlebar',(-.51,.02,.04),(.51,.02,.04),.032,chrome,p)
    for side in (-1,1):
        rod('Grip',(side*.32,.025,.04),(side*.55,.02,.04),.056,rubber,p)
        rod('Mirror arm',(side*.36,.02,.04),(side*.57,.13,.33),.018,metal,p)
        ball('Mirror shell',(side*.57,.13,.33),(.24,.07,.15),dark,p)
        ball('Mirror glass',(side*.57,.10,.33),(.215,.018,.13),glass,p)
    return p
cock_front=cockpit('PreviewCockpitFront',front_pos)
cock_rear=cockpit('PreviewCockpitRear',rear_pos)
def set_visibility(p,hidden):
    for o in [p,*p.children_recursive]:o.hide_render=hidden
# Camera and lighting. World fixed fictional coordinates, camera preview is a rendering aid.
def cam(n,pos,look):
    data=bpy.data.cameras.new(n);o=bpy.data.objects.new(n,data);scene.collection.objects.link(o)
    o.location=pos;o.rotation_euler=(Vector(look)-o.location).to_track_quat('-Z','Y').to_euler()
    data.lens=25;data.sensor_fit='HORIZONTAL';data.sensor_width=36
    data.clip_end=120
    return o
cam1=cam('PreviewFront',front_pos,front_target);cam2=cam('PreviewRear',rear_pos,rear_target)
def light(n,kind,loc,energy,size,look=None):
    d=bpy.data.lights.new(n,kind);d.energy=energy
    if kind=='AREA':d.shape='DISK';d.size=size
    if kind=='SUN':d.angle=.13
    o=bpy.data.objects.new(n,d);scene.collection.objects.link(o);o.location=loc
    if look:o.rotation_euler=(Vector(look)-o.location).to_track_quat('-Z','Y').to_euler()
    return o
sun=light('Warm daylight','SUN',(-12,-18,25),2.2,1,(0,0,0));sun.data.color=(1,.90,.80)
fill=light('Soft sky bounce','AREA',(4,-7,16),1700,17,(0,-8,0));fill.data.color=(.77,.89,1)
# Save and export assets from actual generated geometry.
scene.camera=cam1;set_visibility(cock_front,False);set_visibility(cock_rear,True)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'blender'/'MACET-Fictional-Intersection.blend'))
bpy.ops.object.select_all(action='DESELECT')
for o in [world,*world.children_recursive]:o.select_set(True)
bpy.context.view_layer.objects.active=world
bpy.ops.export_scene.fbx(filepath=str(ROOT/'art-source'/'FictionalIntersection.fbx'),use_selection=True,object_types={'MESH','EMPTY'},axis_forward='-Z',axis_up='Y',apply_unit_scale=True,add_leaf_bones=False,bake_anim=False,mesh_smooth_type='FACE')
# Rendering actual 3D, not mockup compositing.
for cam_obj,cp,other,label in [(cam1,cock_front,cock_rear,'Level01-Front'),(cam2,cock_rear,cock_front,'Level20-Rear')]:
    scene.camera=cam_obj;set_visibility(cp,False);set_visibility(other,True)
    scene.render.filepath=str(ROOT/'docs'/'handover'/'previews'/('MACET-3D-'+label+'.png'))
    bpy.ops.render.render(write_still=True)
print('SCENE_GENERATED',len(bpy.data.objects),'objects')
