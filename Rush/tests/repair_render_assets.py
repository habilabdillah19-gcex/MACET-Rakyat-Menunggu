"""Repair the delivered GLB without touching OSM vertices/positions or game logic."""
import json,struct,hashlib,pathlib,numpy as np
root=pathlib.Path(__file__).resolve().parents[1]
assets=root/'assets/models'
def read(path):
 with path.open('rb') as f:
  magic,version,total=struct.unpack('<III',f.read(12))
  assert magic==0x46546c67 and version==2
  n,typ=struct.unpack('<II',f.read(8)); assert typ==0x4e4f534a
  j=json.loads(f.read(n))
  n,typ=struct.unpack('<II',f.read(8));assert typ==0x004e4942
  b=bytearray(f.read(n))
 return j,b
def array(j,b,i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']]
 dt={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]
 cols={'VEC3':3,'SCALAR':1,'VEC2':2,'VEC4':4}[a['type']]
 stride=v.get('byteStride',np.dtype(dt).itemsize*cols)
 return np.ndarray((a['count'],cols),dt,b,v.get('byteOffset',0)+a.get('byteOffset',0),strides=(stride,np.dtype(dt).itemsize))
def write(path,j,b):
 data=json.dumps(j,separators=(',',':'),ensure_ascii=False).encode();data+=b' '*((-len(data))%4)
 if len(b)%4:b+=b'\0'*((-len(b))%4)
 path.write_bytes(struct.pack('<III',0x46546c67,2,12+8+len(data)+8+len(b))+struct.pack('<II',len(data),0x4e4f534a)+data+struct.pack('<II',len(b),0x004e4942)+b)
def flip_indices(arr):
 tri=arr.reshape(-1,3)
 tri[:,[1,2]]=tri[:,[2,1]]
def minmax(j,i,a):
 acc=j['accessors'][i]
 if 'min' in acc:acc['min']=a.min(axis=0).tolist()
 if 'max' in acc:acc['max']=a.max(axis=0).tolist()
def cross_y(pos,index):
 t=pos[index.reshape(-1,3)]
 return np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])[:,1]
p=assets/'osm_corridor_v063.glb';j,b=read(p);count=0
names={'OSM forward asphalt','OSM reverse asphalt','OSM connected motorway exit asphalt','OSM Gatot Subroto surface asphalt','Fictional private facility driveway'}
for node in j['nodes']:
 if node['name'] not in names:continue
 pr=j['meshes'][node['mesh']]['primitives'][0];at=pr['attributes']
 pos=array(j,b,at['POSITION']);norm=array(j,b,at['NORMAL']);ind=array(j,b,pr['indices'])
 pos_hash=hashlib.sha256(pos.tobytes()).hexdigest()
 cross=cross_y(pos,ind)
 if np.all(cross<0):
  flip_indices(ind)
 if np.all(norm[:,1]<-.99):
  norm*=-1
  if 'TANGENT' in at:array(j,b,at['TANGENT'])[:,3]*=-1
  minmax(j,at['NORMAL'],norm)
 assert np.all(cross_y(pos,ind)>0) and np.all(norm[:,1]>.99)
 assert hashlib.sha256(pos.tobytes()).hexdigest()==pos_hash
 print(node['name'],'top-facing triangles',len(ind)//3,'positions SHA256',pos_hash)
 count+=1
assert count==5
j.setdefault('extras',{})['rush_v065_road_winding_repair']=True
write(p,j,b)
p=assets/'ambulance_exterior.glb';j,b=read(p)
label=next(n for n in j['nodes'] if n['name']=='Vehicle type label')
pr=j['meshes'][label['mesh']]['primitives'][0];at=pr['attributes']
if not j.get('extras',{}).get('rush_v065_rear_label_repair',False):
 pos=array(j,b,at['POSITION']);norm=array(j,b,at['NORMAL']);ind=array(j,b,pr['indices'])
 pos[:,0]*=-1;norm[:,0]*=-1
 flip_indices(ind)
 if 'TANGENT' in at:
  t=array(j,b,at['TANGENT']);t[:,0]*=-1;t[:,3]*=-1
 minmax(j,at['POSITION'],pos);minmax(j,at['NORMAL'],norm)
 j.setdefault('extras',{})['rush_v065_rear_label_repair']=True
 write(p,j,b)
print('Rear ambulance text mirrored in local X and winding corrected.')
