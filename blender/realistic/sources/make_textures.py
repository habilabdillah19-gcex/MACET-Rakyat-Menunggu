"""Packs the photo textures and writes materials.json. Run after make_leaves.py,
make_wear.py and make_cloth.py.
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
for k,n,c,s in (('asphalt_01','Asphalt',(.34,.44,.56),.42),('herringbone_pavement','Pavers',(.72,.56,.50),.4),('concrete_wall_006','Concrete',(1,1,1),.35),('grass_medium_01','Grass',(.8,.95,.75),.15)):
    pack(S+f'tex/{k}_Diffuse.jpg',S+f'tex/{k}_Rough.jpg',n,s,gain={'Asphalt':1.4,'Pavers':1.35}.get(n,1.15));Image.open(S+f'tex/{k}_nor_gl.jpg').save(T+n+'_N.jpg',quality=88)
    m(n,c,s,0,albedo=n+'.jpg',normal=n+'_N.jpg',roughness=n+'_R.jpg',**({} if n=='Concrete' else dict(shader='ground',tile=dict(Asphalt=4,Pavers=2.2,Grass=3)[n],wear=dict(Asphalt=1,Pavers=.8,Grass=.7)[n])))
Image.open(S+'model/jacaranda_tree/textures/jacaranda_tree_trunk_diff_1k.jpg').resize((512,512)).save(T+'Bark.jpg',quality=88)
Image.open(S+'model/jacaranda_tree/textures/jacaranda_tree_trunk_nor_gl_1k.jpg').resize((512,512)).save(T+'Bark_N.jpg',quality=88)
m('Bark',(1,1,1),.15,albedo='Bark.jpg',normal='Bark_N.jpg')
m('Leaves',(.33,.42,.27),.25,albedo='Leaves.png',cutout=True)
# road paint is worn away where the asphalt below is dark
A=dict(albedo='Asphalt.jpg',normal='Asphalt_N.jpg',roughness='Asphalt_R.jpg',shader='ground',tile=4,wear=1)
m('Road paint',(1,1,1),.3,paint=[.40,.40,.385,.46],**A);m('Road paint yellow',(1,1,1),.3,paint=[.40,.24,.04,.45],**A);m('Zebra red',(1,1,1),.35,paint=[.095,.038,.032,.5],**A)
m('Curb black',(1,1,1),.3,paint=[.035,.034,.032,.3],**A);m('Curb white',(1,1,1),.3,paint=[.42,.40,.35,.42],**A)
m('Tactile',(1,1,1),.35,albedo='Tactile.jpg',shader='ground',tile=.3,wear=.9)
m('Contact',(.012,.010,.008),0,fade=True)
m('Hedge',(.75,1,.7),.15,albedo='Hedge.jpg',normal='Grass_N.jpg');m('Black plastic',(.02,.02,.022),.4)
I=Image.open(T+'Leaves.png').convert('RGB').crop((260,260,764,764)).resize((512,512));I.save(T+'Hedge.jpg',quality=88)
pack(S+'tex/white_plaster_02_Diffuse.jpg',S+'tex/white_plaster_02_Rough.jpg','Plaster',.25,1024,1.45);pack(S+'tex/clay_roof_tiles_02_Diffuse.jpg',S+'tex/clay_roof_tiles_02_Rough.jpg','RoofTile',.25,1024,.85)
for k,n in (('white_plaster_02','Plaster'),('clay_roof_tiles_02','RoofTile')): Image.open(S+f'tex/{k}_nor_gl.jpg').save(T+n+'_N.jpg',quality=88)
W=dict(shader='weathered',stain=.55,dust=[0,3.2,.55])
m('Roof',(.33,.33,.32),.2,**W);m('Roof tile',(.85,.62,.55),.25,albedo='RoofTile.jpg',normal='RoofTile_N.jpg',roughness='RoofTile_R.jpg',**W)
for n,c in dict(zip(('White wall','Cream wall','Green wall','Ochre wall'),((.95,.93,.86),(.86,.72,.50),(.52,.66,.56),(.72,.46,.24)))).items(): m(n,c,.25,albedo='Plaster.jpg',normal='Plaster_N.jpg',roughness='Plaster_R.jpg',**W)
m('Shutter',(.20,.22,.24),.4,.3,**W);m('Awning',(.30,.07,.05),.2,**W);m('Awning blue',(.05,.13,.24),.2,**W);m('Wood pole',(.12,.09,.065),.15,**W);m('Cable',(.012,.012,.013),.3);m('Litter',(.55,.52,.45),.2);m('Steel',(.36,.36,.35),.45,.6,**W);m('Dark steel',(.06,.065,.07),.5,.6)
m('Paint yellow glow',(1,.62,.05),.4,emission=3);m('Lamp glass',(.9,.9,.85),.8);m('Signal red',(1,.03,.02),.6,emission=4);m('Signal off',(.03,.05,.03),.6);m('Sign green',(.01,.20,.10),.45);m('Sign white',(.7,.68,.62),.4)
D=dict(shader='weathered',stain=.25,dust=[.12,.95,.75])
for n,c in dict(Black=(.012,.013,.016),Silver=(.52,.54,.56),White=(.80,.80,.79),Taxi=(.10,.42,.66),Red=(.38,.02,.02),Navy=(.02,.05,.14),Grey=(.13,.14,.15),Beige=(.52,.45,.34),Bus=(.75,.16,.03)).items():
    m('Paint '+n,c,.88,.35 if n in('Silver','Grey','Navy') else .05,**(D|dict(stain=.1,dust=[.12,.8,.4]) if n=='Black' else D|dict(rust=0 if n in ('Taxi','Silver') else .5)))
m('Car glass',(.13,.145,.155),.96,.8,shader='weathered',stain=.12,dust=[.5,1.5,.06]);m('Trim',(.018,.018,.02),.45,**D);m('Rubber',(.018,.018,.018),.18,shader='weathered',stain=.3,dust=[9,10,.32]);m('Alloy',(.45,.45,.45),.62,.9,shader='weathered',stain=.4,dust=[9,10,.25]);m('Chrome',(.75,.75,.76),.95,1)
m('Head lamp',(.85,.88,.9),.97,.4);m('Tail lamp',(.42,.008,.01),.92);m('Tail glow',(1,.03,.02),.8,emission=1.5);m('Plate',(.50,.49,.45),.4,shader='weathered',stain=.7,dust=[.1,1.0,.5]);m('Plate black',(.02,.02,.02),.4);m('Seat',(.025,.024,.024),.4);m('Interior',(.06,.055,.05),.3)
for i,c in enumerate(((.34,.19,.115),(.42,.25,.155),(.25,.14,.085))): m(f'Skin {i}',c,.42)
m('Hair',(.012,.010,.009),.45);m('Eyes',(.7,.7,.68),.8)
for n,c in dict(Green=(.03,.22,.07),Black=(.022,.022,.025),Denim=(.055,.085,.16),Khaki=(.30,.25,.17),White=(.72,.72,.70),Maroon=(.22,.025,.03),Orange=(.62,.17,.03),Blue=(.04,.12,.34),Grey=(.17,.17,.18),Batik=(.28,.12,.04),Suit=(.022,.028,.05)).items(): m('Cloth '+n,[x*1.1 for x in c],.14,albedo='Cloth.jpg',normal='Cloth_N.jpg',repeat=.45)
for n,c in dict(Black=(.015,.015,.017),White=(.78,.78,.77),Red=(.42,.02,.02),Green=(.02,.24,.08),Blue=(.03,.10,.35)).items(): m('Helmet '+n,[x*.85 for x in c],.80,shader='weathered',stain=.45,dust=[0,1.9,.10])
m('Visor',(.02,.02,.025),.97,.3);m('Umbrella',(.02,.02,.025),.35);m('Accent',(1.0,.55,.02),.4,emission=.6);m('Sandal sole',(.78,.76,.70),.2);m('Sandal strap',(.02,.16,.55),.45);m('Boot rubber',(.72,.50,.02),.72);m('Boot sole',(.03,.03,.03),.3);m('Shoe leather',(1,1,1),.4,albedo='Shoe.jpg',normal='Shoe_N.jpg');m('Clog wood',(.42,.20,.07),.35);m('Clog strap',(.03,.03,.03),.35);m('Loafer leather',(.10,.035,.015),.82);m('Loafer sole',(.02,.015,.01),.4);m('Heel leather',(.62,.01,.03),.88);m('Insole',(.70,.52,.34),.3)
m('Bridge',(.36,.35,.32),.25,albedo='Plaster.jpg',normal='Plaster_N.jpg',shader='weathered',stain=.8,dust=[0,1,.3]);m('Water',(.035,.06,.045),.95);m('Bronze',(.10,.085,.06),.45,.6)
json.dump(dict(materials=M),open(R+'materials/materials.json','w'),indent=1)
print(len(M))
