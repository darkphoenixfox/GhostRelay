"""Run once on fresh split_parts.py kunoichi exports. Requires NumPy.
python scripts/tools/noor_trim.py assets/models/characters/kunoichi
"""
import json
from pathlib import Path
import sys
import numpy as np


def body_vertices(v, faces):
    # The holster, knife sheaths, belt bags and sash are separate islands.
    # Weld UV seams only for this lookup, never across the exported normals.
    links = {}
    points = [tuple(row) for row in v]
    for tri in faces:
        a, b, c = [points[i] for i in tri]
        links.setdefault(a, set()).update((b,c))
        links.setdefault(b, set()).update((a,c))
        links.setdefault(c, set()).update((a,b))
    skin = set()
    seen = set()
    for pos in points:
        if pos in seen or not (.84 < pos[1] < .91 and .10 < abs(pos[0]) < .16):
            continue
        island = set()
        queue = [pos]
        while queue:
            pt = queue.pop()
            if pt not in island:
                island.add(pt)
                queue.extend(links[pt])
        seen.update(island)
        if len(island)>600:
            skin.update(island)
    return np.array([pt in skin for pt in points])


def planes(vertices, side):
    # Bind-space half planes outlining the exposed panels above the holsters.
    x, y, z = (vertices.T * 1000)
    x = x * side
    return np.stack([x-113+.65*(y-880), 186-x, 925-y, z-75+.37*(y-860),
                     187-z, y-(847 if side < 0 else 809)], axis=1)


def split(poly, distances):
    """Clip in barycentric space so all original rig attributes interpolate together."""
    inside, outside = [], []
    prev = poly[-1]
    d = prev @ distances
    for cur in poly:
        e = cur @ distances
        if d*e < 0:
            cross = prev + (cur-prev)*(d/(d-e))
            inside.append(cross)
            outside.append(cross)
        if e >= 0:
            inside.append(cur)
        if e <= 0:
            outside.append(cur)
        prev, d = cur, e
    return inside, outside


def tailor(folder, dest, part):
    doc = json.loads((folder/(part+'.gltf')).read_text())
    if doc['asset'].get('extras', {}).get('noor_trim'):
        raise ValueError('Use fresh split_parts exports')
    buf = (folder/(part+'.bin')).read_bytes()
    views = doc['bufferViews']
    assert len(views) == 7
    attrs = [np.frombuffer(buf, dtype, offset=view['byteOffset'],
              count=view['byteLength']//np.dtype(dtype).itemsize).reshape(-1, width).copy()
             for view, dtype, width in zip(views, ['<f4','<f4','<f4','u1','<f4','<u2','<f4'], [3,3,2,4,4,3,16])]
    v, n, uv, joints, weights, faces, binds = attrs
    extra = []
    triangles = []
    cache = {}

    def add(a):
        extra.append(a)
        return len(v)+len(extra)-1

    def vertex(ids, bary, clean):
        if not clean and max(bary) == 1:
            return ids[np.argmax(bary)]
        key = (tuple(sorted((int(i), round(float(t),7)) for i,t in zip(ids,bary) if t>1e-8)), clean)
        if key not in cache:
            pos = bary @ v[ids]
            normal = bary @ n[ids]
            normal /= np.linalg.norm(normal)
            # Sample a clean patch on this same thigh atlas for all three PBR channels.
            st = np.array([.549, .62]) + (pos[1:]-[.87,.11])*.035 if clean else bary @ uv[ids]
            influence = np.bincount(joints[ids].flatten(), (weights[ids]*bary[:,None]).flatten(), minlength=4)
            bones = influence.argsort()[-4:][::-1]
            w = influence[bones]
            cache[key] = add((pos,normal,st,bones,w/w.sum()))
        return cache[key]

    def emit(ids, poly, clean):
        points = [vertex(ids,b,clean) for b in poly]
        for j in range(1,len(points)-1):
            triangles.append((points[0],points[j],points[j+1]))

    masks = [planes(v,side) for side in (-1,1)]
    # A thin buckle imprint on the inner edge of the diagonal strap.
    x,y,z = v.T*1000
    masks.append(np.stack([x+100-.65*(y-880), -x-89, y-866, 896-y, z-183],axis=1))
    candidates = [np.all(m[faces].max(axis=1)>=0,axis=1) for m in masks]
    skin = body_vertices(v,faces)
    for i, ids in enumerate(faces):
        if not skin[ids[0]]:
            triangles.append(ids)
            continue
        for mask, possible in zip(masks,candidates):
            if not possible[i]:
                continue
            poly = list(np.eye(3))
            rest = []
            for distances in mask[ids].T:
                poly, tail = split(poly,distances)
                if len(poly)<3:
                    break
                if len(tail)>=3:
                    rest.append(tail)
            if len(poly)>=3:
                for tail in rest:
                    emit(ids,tail,False)
                emit(ids,poly,True)
                break
        else:
            triangles.append(ids)

    if part in ('head','full'):
        # The lower tail met the headband at a single point with two
        # different skin weights. Rebuild the connection at its original width.
        def at(u0, v0):
            ids = np.flatnonzero(np.linalg.norm(uv-[u0,v0], axis=1)<.00001)
            assert len(ids)==1
            return int(ids[0])

        root = at(.321045,.994497)
        seam = at(.057023,.297867)
        upper, lower = at(.327875,.999756), at(.331254,.986927)
        mid = at(.329946,.993196)
        tip, edge, spine = at(.05249,.292901), at(.061911,.302884), at(.064884,.295141)
        # Replace the pointed flap with a continuous two-quad ribbon.
        # The lower row shares actual vertices with the moving tail. Give
        # the entire cross section one bend weight so it cannot shear apart.
        triangles = [face for face in triangles if root not in face]
        for i in (edge, tip):
            joints[i], weights[i] = joints[seam], weights[seam]
        # Only duplicate the fixed row at the atlas boundary. Keep exact
        # positions and bone weights, sampling solid cloth on the tail island.
        def cloth(i, y):
            return add((v[i], n[seam], [.076,y], joints[i], weights[i]))
        u, m, l = cloth(upper,.297), cloth(mid,.294), cloth(lower,.291)
        triangles.extend([(edge,spine,seam), (edge,seam,u), (u,seam,m),
                          (seam,tip,m), (m,tip,l)])

    if extra:
        for i,col in enumerate(zip(*extra)):
            attrs[i] = np.concatenate((attrs[i], np.asarray(col,dtype=attrs[i].dtype)))
    assert len(attrs[0])<65536
    attrs[5] = np.array(triangles,dtype='<u2')
    data = bytearray()
    for i,(view,a) in enumerate(zip(views,attrs)):
        data.extend(bytes(-len(data)%4))
        view.update(byteOffset=len(data),byteLength=a.nbytes)
        data.extend(a.tobytes())
        doc['accessors'][i]['count'] = a.size if i==5 else len(a)
    doc['buffers'][0]['byteLength'] = len(data)
    doc['asset']['extras'] = {'noor_trim': True}
    (dest/(part+'.bin')).write_bytes(data)
    (dest/(part+'.gltf')).write_text(json.dumps(doc,indent='\t',separators=(',',':'))+'\n')
    print(part,len(extra),'new vertices')


if __name__ == '__main__':
    source = Path(sys.argv[1])
    output = Path(sys.argv[2]) if len(sys.argv)>2 else source
    for name in ('head','leg_r','leg_l','torso','full'):
        tailor(source,output,name)
