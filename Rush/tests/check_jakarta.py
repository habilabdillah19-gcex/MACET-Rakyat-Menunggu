"""Check baked world vertices against the road station lines, without graphics libraries."""
from pathlib import Path
import struct,json
p=Path(__file__).resolve().parents[1]
routes=json.loads((p/'data/osm_corridor_v063.json').read_text())
end_station=json.loads((p/'data/destinations_osm.json').read_text())['bay_station']+34  # build_osm_corridor.py
def x_at(line,y):
    for (x,a),(u,b) in zip(line,line[1:]):
        if a<=y<=b:return x+(u-x)*(y-a)/(b-a)
    return line[0 if y<line[0][1] else -1][0]
def inspect(name):
    data=(p/'assets/models'/(name+'.glb')).read_bytes()
    signature,version,size,n,kind=struct.unpack_from('<4sIII4s',data)
    assert (signature,version,size,kind)==(b'glTF',2,len(data),b'JSON')
    d=json.loads(data[20:20+n])
    tris=vertices=checked=0
    minimum=999
    if name=='jakarta':
        assert len(d['images'])==2 and all('bufferView' in im for im in d['images'])
        assert not d.get('animations') and not d.get('cameras')
    for node in d['nodes']:
        for part in d['meshes'][node['mesh']]['primitives']:
            assert part.get('mode',4)==4
            tris+=d['accessors'][part['indices']]['count']//3
            a=d['accessors'][part['attributes']['POSITION']]
            vertices+=a['count']
            if name!='jakarta' or node['name'].startswith('Ground'):continue
            assert 'rotation' not in node and 'scale' not in node and 'matrix' not in node
            assert a['componentType']==5126 and a['type']=='VEC3'
            v=d['bufferViews'][a['bufferView']]
            start=28+n+v.get('byteOffset',0)+a.get('byteOffset',0)
            for k in range(a['count']):
                local=struct.unpack_from('<fff',data,start+k*v.get('byteStride',12))
                x,z,neg_y=[a+b for a,b in zip(local,node['translation'])]
                y=-neg_y
                if z>4.6 or not -250<=y<=end_station:continue
                spans=[('forward',5.4),('reverse',5.4)]
                if 448<=y<=760:spans.append(('branch',2.65))
                if 657<=y<=793:spans.append(('surface',5.0))
                if 752<=y<=774:spans.append(('branch',7.5))
                for line,w in spans:
                    delta=abs(x-x_at(routes[line],y))-w
                    assert delta>0,(node['name'],x,y,z,line,delta)
                    minimum=min(minimum,delta)
                checked+=1
    print(name,'bytes',size,'triangles',tris,'vertices',vertices,'meshes',len(d['meshes']))
    if name=='jakarta':
        assert checked>10000
        print('low vertex samples',checked,'minimum horizontal margin to test envelope',round(minimum,4),'m')
inspect('city')
inspect('jakarta')
