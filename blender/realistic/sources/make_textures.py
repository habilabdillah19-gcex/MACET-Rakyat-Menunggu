"""Packs the photo textures and writes materials.json. Run after make_leaves.py.
Downloads are expected in the folder named by MACET_SOURCES, see README.md."""
import os
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../..')) + '/'
SRC = os.environ['MACET_SOURCES'] + '/'
# pack textures + write materials.json
import json,os
from PIL import Image
R=REPO + 'game/';T=R+'textures/';os.makedirs(R+'materials',exist_ok=True)
S=SRC + ''
def pack(col,rough,out,smooth,size=2048,gain=1.0):
    c=Image.open(col).convert('RGB').resize((size,size),3);r=Image.open(rough).convert('L').resize((1024,1024),3).point(lambda v:round(255-smooth*(255-v)))
    if gain!=1: c=c.point(lambda v:min(255,int(v*gain)))
    c.save(T+out+'.jpg',quality=92);r.save(T+out+'_R.jpg',quality=88)
M=[]
def m(name,color=(1,1,1),smooth=.3,metal=0,**k): M.append(dict(name=name,color=list(color),smoothness=smooth,metallic=metal,**k))
F={'001':('GlassGrid',1.25,.92),'005':('GlassTiles',1.25,.92),'006':('GlassBands',1.0,.9),'019A':('StoneOffice',1.15,.75),'021A':('CreamFins',1.5,.8),'023A':('DarkGlass',1.6,.92),'024A':('GreyTower',1.9,.7),'025A':('ConcreteGrid',1.8,.75)}
for k,(n,g,s) in F.items():
    f=S+f'facade/Facade{k}_2K-JPG_'
    pack(f+'Color.jpg',f+'Roughness.jpg',f'Facade_{n}',s,gain=g)
    Image.open(f+'NormalGL.jpg').resize((1024,1024),3).save(T+f'Facade_{n}_N.jpg',quality=88)
    m('Facade '+n,(1,1,1),s,.25 if 'Glass' in n else 0,albedo=f'Facade_{n}.jpg',normal=f'Facade_{n}_N.jpg',roughness=f'Facade_{n}_R.jpg')
for k,n,c,s in (('clean_asphalt','Asphalt',(1.0,1.0,1.0),.42),('concrete_pavers_02','Pavers',(1.1,1.05,1.0),.4),('concrete_wall_006','Concrete',(1,1,1),.35),('grass_medium_01','Grass',(.8,.95,.75),.15)):
    pack(S+f'tex/{k}_Diffuse.jpg',S+f'tex/{k}_Rough.jpg',n,s,gain=1.38 if n=='Asphalt' else 1.15);Image.open(S+f'tex/{k}_nor_gl.jpg').save(T+n+'_N.jpg',quality=88)
    m(n,[min(1,x) for x in c],s,0,albedo=n+'.jpg',normal=n+'_N.jpg',roughness=n+'_R.jpg')
Image.open(S+'tex/denim_fabric_03_nor_gl.jpg').resize((512,512)).save(T+'Fabric_N.jpg',quality=88)
Image.open(S+'model/jacaranda_tree/textures/jacaranda_tree_trunk_diff_1k.jpg').resize((512,512)).save(T+'Bark.jpg',quality=88)
Image.open(S+'model/jacaranda_tree/textures/jacaranda_tree_trunk_nor_gl_1k.jpg').resize((512,512)).save(T+'Bark_N.jpg',quality=88)
m('Bark',(1,1,1),.15,albedo='Bark.jpg',normal='Bark_N.jpg')
m('Leaves',(1,1,1),.25,albedo='Leaves.png',cutout=True)
m('Road paint',(.82,.82,.78),.3);m('Road paint yellow',(.80,.55,.08),.3);m('Zebra red',(.85,.20,.15),.35,albedo="Asphalt.jpg",normal="Asphalt_N.jpg",roughness="Asphalt_R.jpg")
m('Curb black',(.04,.04,.04),.3);m('Curb white',(.75,.75,.72),.3)
m('Hedge',(.75,1,.7),.15,albedo='Hedge.jpg',normal='Grass_N.jpg');m('Black plastic',(.02,.02,.022),.4)
I=Image.open(T+'Leaves.png').convert('RGB').crop((260,260,764,764)).resize((512,512));I.save(T+'Hedge.jpg',quality=88)
m('Roof',(.33,.33,.32),.2);m('White wall',(.74,.73,.69),.25);m('Roof tile',(.36,.13,.07),.25);m('Steel',(.48,.50,.52),.65,.9);m('Dark steel',(.06,.065,.07),.5,.6)
m('Paint yellow glow',(1,.62,.05),.4,emission=3);m('Lamp glass',(.9,.9,.85),.8);m('Signal red',(1,.03,.02),.6,emission=4);m('Signal off',(.03,.05,.03),.6);m('Sign green',(.01,.20,.10),.45);m('Sign white',(.9,.9,.9),.4)
for n,c in dict(Black=(.012,.013,.016),Silver=(.52,.54,.56),White=(.80,.80,.79),Taxi=(.10,.42,.66),Red=(.38,.02,.02),Navy=(.02,.05,.14),Grey=(.13,.14,.15),Beige=(.52,.45,.34),Bus=(.75,.16,.03)).items():
    m('Paint '+n,c,.93,.35 if n in('Silver','Grey','Navy') else .05)
m('Car glass',(.015,.02,.022),.97,.1);m('Trim',(.018,.018,.02),.45);m('Rubber',(.018,.018,.018),.18);m('Alloy',(.62,.63,.65),.8,1);m('Chrome',(.75,.75,.76),.95,1)
m('Head lamp',(.85,.88,.9),.97,.4);m('Tail lamp',(.42,.008,.01),.92);m('Tail glow',(1,.03,.02),.8,emission=1.5);m('Plate',(.85,.85,.83),.4);m('Plate black',(.02,.02,.02),.4);m('Seat',(.025,.024,.024),.4);m('Interior',(.06,.055,.05),.3)
for i,c in enumerate(((.40,.25,.165),(.52,.345,.24),(.30,.18,.115))): m(f'Skin {i}',c,.42)
m('Hair',(.012,.010,.009),.45);m('Eyes',(.7,.7,.68),.8)
for n,c in dict(Green=(.03,.22,.07),Black=(.022,.022,.025),Denim=(.055,.085,.16),Khaki=(.30,.25,.17),White=(.72,.72,.70),Maroon=(.22,.025,.03),Orange=(.62,.17,.03),Blue=(.04,.12,.34),Grey=(.17,.17,.18),Batik=(.28,.12,.04),Suit=(.022,.028,.05)).items(): m('Cloth '+n,c,.18,normal='Fabric_N.jpg')
for n,c in dict(Black=(.015,.015,.017),White=(.78,.78,.77),Red=(.42,.02,.02),Green=(.02,.24,.08),Blue=(.03,.10,.35)).items(): m('Helmet '+n,c,.88)
m('Visor',(.02,.02,.025),.97,.3);m('Umbrella',(.02,.02,.025),.35);m('Accent',(1.0,.55,.02),.4,emission=.6);m('Sandal sole',(.78,.76,.70),.2);m('Sandal strap',(.02,.16,.55),.45);m('Boot rubber',(.72,.50,.02),.72);m('Boot sole',(.03,.03,.03),.3);m('Shoe leather',(1,1,1),.4,albedo='Shoe.jpg',normal='Shoe_N.jpg');m('Clog wood',(.42,.20,.07),.35);m('Clog strap',(.03,.03,.03),.35);m('Loafer leather',(.10,.035,.015),.82);m('Loafer sole',(.02,.015,.01),.4);m('Heel leather',(.62,.01,.03),.88);m('Insole',(.70,.52,.34),.3)
m('Bridge',(.27,.265,.25),.25,normal='Concrete_N.jpg');m('Water',(.035,.06,.045),.95);m('Bronze',(.10,.085,.06),.45,.6)
json.dump(dict(materials=M),open(R+'materials/materials.json','w'),indent=1)
print(len(M))
