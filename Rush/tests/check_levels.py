import json
from pathlib import Path
data=json.loads((Path(__file__).resolve().parents[1]/'data/levels.json').read_text())['levels']
assert len(data)==20 and [x['id'] for x in data]==list(range(1,21))
for i,x in enumerate(data):
 assert 0<x['rakyat_distance_m']<=350 and 0<x['patwal_distance_m']<=350
 assert x['traffic_actors']>=12 and x['patwal_budget_seconds']>0
 if i:
  prev=data[i-1]
  for key in ['rakyat_distance_m','patwal_distance_m','traffic_actors','wetness']:
   assert x[key]>=prev[key],(key,i)
  assert x['patwal_distance_m']/x['patwal_budget_seconds']>=prev['patwal_distance_m']/prev['patwal_budget_seconds']
assert data[0]['weather']=='clear' and data[19]['weather']=='heavy_rain'
assert data[19]['time_of_day']=='night'
print('LEVEL_CATALOG_OK: 20 profiles x 2 roles, monotonic authored challenge, finite course bounds')
