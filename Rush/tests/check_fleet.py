"""Validate static dimensions from exported glTF accessors, including axle offsets."""
import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
for model,width,length in [('sedan',1.85,4.5),('van',1.85,4.5),('truck',2.4,5.9),('carry_pickup',1.675,4.15)]:
    raw=(root/'assets/models'/('traffic_'+model+'.glb')).read_bytes()
    assert raw[:4]==b'glTF'
    g=json.loads(raw[20:20+int.from_bytes(raw[12:16],'little')])
    lo=[100]*3
    hi=[-100]*3
    tris=0
    for node in g['nodes']:
        assert not {'matrix','rotation','scale','children'}.intersection(node)
        offset=node.get('translation',[0]*3)
        for part in g['meshes'][node['mesh']]['primitives']:
            attr=g['accessors'][part['attributes']['POSITION']]
            tris+=g['accessors'][part['indices']]['count']//3
            for i in range(3):
                lo[i]=min(lo[i],attr['min'][i]+offset[i])
                hi[i]=max(hi[i],attr['max'][i]+offset[i])
    print(model,tris,'triangles',lo,hi,'target',width,length)
    assert abs(lo[1])<1e-5 and max(-lo[2],hi[2])<=length/2+1e-5
    assert tris<16000
    for node in g['nodes']:
        # Legacy pickup mirrors project past the 1.675 m body envelope.
        mirror=model=='carry_pickup' and node['name'] in ('Graphite','Smoked glazing')
        for part in g['meshes'][node['mesh']]['primitives']:
            a=g['accessors'][part['attributes']['POSITION']]
            assert max(-a['min'][0],a['max'][0]) <= (1.049 if mirror else width/2)+1e-5
