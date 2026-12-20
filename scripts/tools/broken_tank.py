"""Build the failed Relay tanks from the shipped closed GLB, preserving the
frame, fittings, textures and transform byte for byte. Run with Python + NumPy.
The outer shards are permanent. A second state removes the inner fragments.
"""
import json
import math
from pathlib import Path
import random
import struct
import numpy as np

PROPS = Path(__file__).resolve().parents[2] / "assets/models/props"


def build():
    source = (PROPS / "relay_tank.glb").read_bytes()
    size, = struct.unpack_from("<I", source, 12)
    model = json.loads(source[20:20+size])
    data = bytearray(source[28+size:])
    pane = next(n for n in model["nodes"] if n["name"] == "glass")
    glass = model["meshes"][pane["mesh"]]
    original = glass["primitives"][0]
    pos = model["accessors"][original["attributes"]["POSITION"]]
    _, low, _ = pos["min"]
    xmax, high, radius = pos["max"]
    angle = math.asin(xmax/radius)
    width = 2*radius*angle
    height = high-low

    def accessor(values, kind, bounds=False, indices=False):
        array = np.asarray(values, dtype="<u2" if indices else "<f4")
        while len(data) % 4:
            data.append(0)
        model["bufferViews"].append(dict(buffer=0, byteOffset=len(data), byteLength=array.nbytes))
        data.extend(array.tobytes())
        entry = dict(bufferView=len(model["bufferViews"])-1, componentType=5123 if indices else 5126,
                     count=len(array), type=kind)
        if bounds:
            entry.update(min=array.min(axis=0).reshape(-1).tolist(), max=array.max(axis=0).reshape(-1).tolist())
        model["accessors"].append(entry)
        return len(model["accessors"])-1

    # Trace the breaks on the unrolled pane. Adjacent fragments have matching
    # edges and a narrow, cut-glass bevel only along the exposed boundaries.
    rng = random.Random(297)
    impact = np.array([width*.43, height*.58])
    spokes = []
    for side, count in enumerate([8,12,8,12]):
        for i in range(count):
            u = (i+rng.uniform(-.27,.27))/count if i else 0
            border = np.array([(u,0),(1,u),(1-u,1),(0,1-u)][side])*[width,height]
            direction = border-impact
            spokes.append([impact+direction*f for f in (rng.uniform(.115,.305),
                           rng.uniform(.38,.57),rng.uniform(.61,.96),1.)])
    edge = len(model["materials"])
    model["materials"].append(dict(name="Fracture", doubleSided=True,
        pbrMetallicRoughness=dict(baseColorFactor=[.59,.85,.89,1],metallicFactor=.36,roughnessFactor=.18),
        emissiveFactor=[.09,.135,.14]))

    def shard_mesh(layers):
        surfaces = []
        for bevel in (False, True):
            vertices, normals, uv, ids = [], [], [], []

            def vertex(p, offset=0):
                u,v = p/[width,height]
                t = (2*u-1)*angle
                normals.append([math.sin(t),0,math.cos(t)])
                vertices.append([(radius+offset)*math.sin(t),low+p[1],(radius+offset)*math.cos(t)])
                uv.append([u,1-v])

            for i,a in enumerate(spokes):
                b = spokes[(i+1)%len(spokes)]
                for layer in layers:
                    poly = np.array([a[layer],a[layer+1],b[layer+1],b[layer]])
                    mid = poly.mean(axis=0)
                    poly = mid+(poly-mid)*.986
                    if not bevel:
                        j = len(vertices)
                        for p in poly:
                            vertex(p)
                        ids.extend([j,j+1,j+2,j,j+2,j+3])
                        continue
                    for k in (3,0,1):
                        if k == 1 and layer != 1 or k == 0 and i%3:
                            continue
                        p,q = poly[k],poly[(k+1)%4]
                        delta = q-p
                        lip = np.array([-delta[1],delta[0]]) / np.linalg.norm(delta)
                        lip *= .0048 if k == 3 else .002
                        j = len(vertices)
                        vertex(p,.001)
                        vertex(q,.001)
                        vertex(q+lip,.003)
                        vertex(p+lip,.003)
                        ids.extend([j,j+1,j+2,j,j+2,j+3])
            attrs = dict(POSITION=accessor(vertices,"VEC3",True), NORMAL=accessor(normals,"VEC3"),
                         TEXCOORD_0=accessor(uv,"VEC2"))
            surfaces.append(dict(attributes=attrs, indices=accessor(ids,"SCALAR",indices=True),
                                 material=edge if bevel else original["material"]))
        return surfaces

    glass["primitives"] = shard_mesh([2])
    model["meshes"].append(dict(name="Inner shards", primitives=shard_mesh([0,1])))
    inner = len(model["nodes"])
    model["nodes"].append(dict(name="glass_inner",mesh=len(model["meshes"])-1))
    parent = next(n for n in model["nodes"] if model["nodes"].index(pane) in n.get("children", []))
    parent["children"].append(inner)
    # Room mesh states can select a static pose by name. No changes to the live
    # relay's open/close state machine or to the original model are needed.
    times = accessor([0.,.1],"SCALAR",True)
    scales = accessor([[.0001]*3,[.0001]*3],"VEC3")
    model["animations"] = [dict(name="breached",samplers=[dict(input=times,output=scales)],
                                channels=[dict(sampler=0,target=dict(node=inner,path="scale"))])]
    model["buffers"][0]["byteLength"] = len(data)
    header = json.dumps(model,separators=(",",":")).encode()
    header += b" "*(-len(header)%4)
    output = struct.pack("<4sIII4s",b"glTF",2,28+len(header)+len(data),len(header),b"JSON")
    (PROPS / "relay_tank_broken.glb").write_bytes(output+header+struct.pack("<I4s",len(data),b"BIN\0")+data)


if __name__ == "__main__":
    build()
