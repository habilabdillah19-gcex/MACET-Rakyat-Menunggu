"""Turns the sky photo to the sun position used in the game and clamps the sun disc.
Downloads are expected in the folder named by MACET_SOURCES, see README.md."""
import os
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../..')) + '/'
SRC = os.environ['MACET_SOURCES'] + '/'
import bpy,numpy as np
T=REPO + 'Assets/Macet/Textures/'
i=bpy.data.images.load(SRC + 'hdri/kloofendal_48d_partly_cloudy_puresky.hdr');w,h=i.size
a=np.empty(w*h*4,'f');i.pixels.foreach_get(a);a=np.minimum(a,12.);a[3::4]=1
# turned so the sun stands behind the player's left shoulder; Unity then needs no rotation
a=np.roll(a.reshape(h,w,4),round((.3686-.5947)*w),1)
def save(a,n):
    o=bpy.data.images.new('s',a.shape[1],a.shape[0],float_buffer=True);o.pixels.foreach_set(a.ravel().astype('f'));o.file_format='HDR';o.filepath_raw=T+n;o.save()
save(a,'Sky.hdr');save(a.reshape(h//4,4,w//4,4,4).mean((1,3)),'SkyReflection.hdr')
