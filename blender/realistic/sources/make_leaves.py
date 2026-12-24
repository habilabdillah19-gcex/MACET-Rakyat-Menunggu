"""Composes the leaf card from the sprig rendered by sample_tree.py.
Downloads are expected in the folder named by MACET_SOURCES, see README.md."""
import os
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../..')) + '/'
SRC = os.environ['MACET_SOURCES'] + '/'
from PIL import Image,ImageEnhance
import random
random.seed(4);T=REPO + 'Assets/Macet/Textures/'
s=Image.open(SRC + 'leaf.png').convert('RGBA');s=s.crop((15,195,448,462))
r,g,b,a=s.split();s=Image.merge('RGBA',(r.point(lambda v:min(255,int(v*2.6+14))),g.point(lambda v:min(255,int(v*2.7+18))),b.point(lambda v:int(v*1.5+6)),a))
I=Image.new('RGBA',(1024,1024),(0,0,0,0))
for i in range(58):
    q=s.resize((int(433*(k:=random.uniform(.42,.62))),int(267*k)),3)
    if i%2:q=q.transpose(0)
    q=q.rotate(i*24+random.uniform(-12,12),expand=True,resample=3)
    f=.72+.28*i/57;q=Image.merge('RGBA',[c.point(lambda v:int(v*f)) for c in q.split()[:3]]+[q.split()[3]])
    import math;R=430*((57-i)/57)**.75;x=512+R*math.cos(i*2.4)-q.width/2;y=512+R*math.sin(i*2.4)-q.height/2
    I.alpha_composite(q,(max(0,min(1024-q.width,int(x))),max(0,min(1024-q.height,int(y)))))
# bleed colour under transparent texels so mips do not turn dark
bg=Image.new('RGB',(1024,1024),(82,102,42));bg.paste(I.convert('RGB'),mask=I.split()[3])
al=I.split()[3].point(lambda v:255 if v>110 else 0);bg.putalpha(al);bg.save(T+'Leaves.png')
