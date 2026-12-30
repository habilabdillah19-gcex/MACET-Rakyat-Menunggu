"""Check the render-only overlays in metres. Existing route anchors remain authoritative."""
from pathlib import Path
import json
import struct

models = Path(__file__).resolve().parents[1] / 'assets/models'
for name, count in [('arrival',7), ('ambulance_trim',3)]:
    data = (models / (name+'.glb')).read_bytes()
    magic, version, size, length, kind = struct.unpack_from('<4sIII4s', data)
    assert (magic, version, size, kind) == (b'glTF',2,len(data),b'JSON')
    doc = json.loads(data[20:20+length])
    assert len(doc['meshes']) == len(doc['nodes']) == count
    assert not doc.get('cameras') and not doc.get('animations')
    total = 0
    for node in doc['nodes']:
        assert not any(k in node for k in ('translation','rotation','scale','matrix')), node
        primitive, = doc['meshes'][node['mesh']]['primitives']
        assert primitive.get('mode',4) == 4
        pos = doc['accessors'][primitive['attributes']['POSITION']]
        lo, hi = pos['min'], pos['max']
        if name=='arrival':
            assert -51 < lo[0] < hi[0] < -13
            assert -91 < lo[2] < hi[2] < -61
            assert -.2 < lo[1] < hi[1] < 14
        else:
            assert -.9 < lo[0] < hi[0] < .9
            assert -1 < lo[2] < hi[2] < 2.2
            assert .4 < lo[1] < hi[1] < 2.3
        total += doc['accessors'][primitive['indices']]['count']//3
    print(name, 'primitives', count, 'triangles', total, 'bytes', size)
