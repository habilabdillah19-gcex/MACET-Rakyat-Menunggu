import json,struct
from pathlib import Path
p=Path(__file__).resolve().parents[1]
m=json.loads((p/'data/game_modes.json').read_text())
l=json.loads((p/'data/levels.json').read_text())['levels']
assert len(l)==20 and [x['id'] for x in l]==list(range(1,21))
assert m['ambulans']['scenario']=='ambulance'
assert all(m[k]['scenario']=='arcade' for k in ['arcade_rakyat','arcade_patwal'])
assert all(4<=x['race_npcs']<=8 and x['ambulance_budget_seconds']>0 and x['arcade_budget_seconds']>0 for x in l)
for key in ['ambulance_distance_m','arcade_distance_m','ambulance_budget_seconds','arcade_budget_seconds','race_npcs']:
 assert [x[key] for x in l]==sorted(x[key] for x in l)
def bounds(name):
 b=(p/'assets/models'/f'{name}.glb').read_bytes()
 j=json.loads(b[20:20+struct.unpack_from('<I',b,12)[0]])
 a=[j['accessors'][q['attributes']['POSITION']] for mesh in j['meshes'] for q in mesh['primitives']]
 return [max(x['max'][i] for x in a)-min(x['min'][i] for x in a) for i in range(3)]
assert all(abs(a-b)<0.1 for a,b in zip(bounds('race_bike'),bounds('escort_motor')))
assert bounds('ambulance_exterior')[2]>4
assert (p/'assets/audio/ambulance_game_cue.wav').stat().st_size>1000
assert (p/'assets/menu/ambulans.jpg').stat().st_size>1000
print('NEW_MODE_CONFIG_ASSET_OK 20 levels, three new choices, mesh bounds and assets')
