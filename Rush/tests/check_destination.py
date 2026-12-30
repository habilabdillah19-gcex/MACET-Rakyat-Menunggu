from pathlib import Path
import json, math, struct
p=Path(__file__).resolve().parents[1]
d=json.loads((p/'data/destinations.json').read_text())
assert d['junction_station']==448 and d['bay_station']==522
def x(s):
 u=min(1,max(0,s/d['branch_curve_length_station']))
 return d['branch_entry_offset']+(d['branch_final_offset']-d['branch_entry_offset'])*u*u*(3-2*u)
L=sum(math.hypot(x(i*.1)-x((i-1)*.1),.1) for i in range(1,741))
assert abs(L-d['access_length_m'])<.001
assert x(0)==-3.5 and x(74)==-32 and x(26)<-3.5
def read_model(n):
 b=(p/'assets/models'/n).read_bytes()
 assert b[:4]==b'glTF'
 return json.loads(b[20:20+struct.unpack_from('<I',b,12)[0]])
j=read_model('destination_access.glb')
assert any('Service access asphalt' in n.get('name','') for n in j['nodes'])
assert any('Arrival bay' in n.get('name','') for n in j['nodes'])
for mode in ['ambulans','patwal']:
 j=read_model(d[mode]['asset'])
 names={n.get('name','') for n in j['nodes']}
 assert {'Building name','Arrival signage','Covered arrival canopy','Main facility'}.issubset(names)
 print(mode,d[mode]['name'],len(j['nodes']))
print('DESTINATION_ASSETS_OK fictional arc length',round(L,3),'signed buildings and arrival zone')
