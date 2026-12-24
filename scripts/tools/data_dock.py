"""Build the animated washbay wall dock from the director's box and in-game core. Run from repo root."""
import json
import struct
from pathlib import Path


def read(path):
    with open(path, 'rb') as f:
        f.seek(12)
        size, _ = struct.unpack('<II', f.read(8))
        doc = json.loads(f.read(size))
        f.read(8)
        return doc, bytearray(f.read())


out = Path('assets/models/props')
doc, data = read('assets/source/props/data_core_box.glb')
for img, name in zip(doc['images'], ['normal.png', 'color.jpg', 'orm.png'], strict=True):
    view = doc['bufferViews'][img['bufferView']]
    start = view['byteOffset']
    file = out / ('dock_' + name)
    file.write_bytes(data[start:start + view['byteLength']])
    img.clear()
    img['uri'] = file.name
del data[doc['bufferViews'][4]['byteOffset']:]
del doc['bufferViews'][4:]
doc['nodes'][0].update(name='Dock', scale=[.43]*3)
core, buf = read('assets/models/items/data_core.glb')
for view in core['bufferViews']:
    view['byteOffset'] += len(data)
data.extend(buf)
for a in core['accessors']:
    a['bufferView'] += len(doc['bufferViews'])
for img in core['images']:
    img['uri'] = '../items/' + img['uri']
for t in core['textures']:
    t['source'] += len(doc['images'])
mat = core['materials'][0]
mat['name'] = 'Cartridge'
for tex in [mat['normalTexture'], *mat['pbrMetallicRoughness'].values()]:
    tex['index'] += len(doc['textures'])
p = core['meshes'][0]['primitives'][0]
for k in p['attributes']:
    p['attributes'][k] += len(doc['accessors'])
p['indices'] += len(doc['accessors'])
p['material'] = len(doc['materials'])
for k in ['bufferViews', 'accessors', 'images', 'textures', 'materials', 'meshes']:
    doc[k] += core[k]


def node(name, mesh, pos, scale=1):
    i = len(doc['nodes'])
    doc['nodes'].append(dict(name=name, mesh=mesh, translation=pos, scale=[scale]*3))
    doc['scenes'][0]['nodes'].append(i)
    return i


def floats(rows):
    width = len(rows[0])
    raw = b''.join(struct.pack('<'+'f'*width, *row) for row in rows)
    doc['bufferViews'].append(dict(buffer=0, byteOffset=len(data), byteLength=len(raw)))
    data.extend(raw)
    doc['accessors'].append(dict(bufferView=len(doc['bufferViews'])-1, componentType=5126,
        count=len(rows), type='SCALAR' if width == 1 else 'VEC3',
        min=list(map(min, zip(*rows))), max=list(map(max, zip(*rows)))))
    return len(doc['accessors'])-1


def tab(name, color, size, glow=False):
    # Chamfered metal latch or inset status strip, centred on the local origin.
    x,y,z = [s/2 for s in size]
    r = min(y*.45,.006)
    ring = [(-x+r,-y),(x-r,-y),(x,-y+r),(x,y-r),(x-r,y),(-x+r,y),(-x,y-r),(-x,-y+r)]
    points = []
    for i, a in enumerate(ring):
        b = ring[(i+1)%len(ring)]
        points.extend([(0,0,z),(*a,z),(*b,z),(0,0,-z),(*b,-z),(*a,-z),
                       (*a,-z),(*b,-z),(*b,z),(*a,-z),(*b,z),(*a,z)])
    doc['materials'].append(dict(name=name, emissiveFactor=color if glow else [0]*3,
        pbrMetallicRoughness=dict(baseColorFactor=color+[1], metallicFactor=.45, roughnessFactor=.38)))
    doc['meshes'].append(dict(name=name, primitives=[dict(attributes=dict(POSITION=floats(points)),
        material=len(doc['materials'])-1)]))
    return len(doc['meshes'])-1


cartridge = node('Cartridge',1,[-.026,-.163,.066])
metal = tab('Latch',[.065,.08,.096],[.085,.057,.024])
red = tab('Locked',[1,.012,.003],[.062,.012,.003],True)
green = tab('Released',[.01,1,.32],[.062,.012,.003],True)
doc['animations'] = [dict(name=name, samplers=[], channels=[]) for name in ['open','empty']]


def track(anim, target, prop, start, end, duration):
    anim['channels'].append(dict(sampler=len(anim['samplers']),target=dict(node=target,path=prop)))
    anim['samplers'].append(dict(input=floats([(0,), (duration,)]), output=floats([start,end])))


for side, sign in [('Left',-1),('Right',1)]:
    for label, mesh, depth in [('Catch',metal,.12),('Red',red,.134),('Green',green,.134)]:
        pos = [-.026+sign*.115,-.029,depth]
        opened = [-.026+sign*.171,-.029,depth]
        i = node(side+label,mesh,pos,.001 if mesh==green else 1)
        for anim in doc['animations']:
            track(anim,i,'translation',pos if anim['name']=='open' else opened,opened,.24)
            if mesh != metal:
                end = [.001 if mesh==red else 1]*3
                track(anim,i,'scale',[.001 if mesh==green else 1]*3 if anim['name']=='open' else end,end,.09)
for anim in doc['animations']:
    track(anim,cartridge,'scale',[1]*3,[.001 if anim['name']=='empty' else 1]*3,.13)

doc['buffers'][0]['byteLength'] = len(data)
j = json.dumps(doc,separators=(',',':')).encode()
j += b' '*(-len(j)%4)
(out/'data_case.glb').write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(j)+len(data),len(j),0x4e4f534a)
    + j + struct.pack('<II',len(data),0x004e4942) + data)
