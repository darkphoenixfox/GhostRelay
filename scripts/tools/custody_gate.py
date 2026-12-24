"""Add a sliding carriage to the Forma assembly. Run from the repo root."""
import json
import struct
from pathlib import Path

src = Path("scripts/room_art/library/custody.glb").read_bytes()
size = struct.unpack_from("<I", src, 12)[0]
doc = json.loads(src[20:20+size])
data = bytearray(src[28+size:])
scene = doc["scenes"][doc.get("scene",0)]
carriage = len(doc["nodes"])
doc["nodes"].append(dict(name="Carriage", children=scene["nodes"]))
scene["nodes"] = [carriage]


def samples(values, channels):
    view = len(doc["bufferViews"])
    doc["bufferViews"].append(dict(buffer=0, byteOffset=len(data), byteLength=4*len(values)))
    data.extend(struct.pack(f"<{len(values)}f", *values))
    doc["accessors"].append(dict(bufferView=view, componentType=5126,
        count=len(values)//channels, type="SCALAR" if channels==1 else "VEC3",
        min=[min(values[i::channels]) for i in range(channels)],
        max=[max(values[i::channels]) for i in range(channels)]))
    return len(doc["accessors"])-1


times = samples([0,.065,.24,.335,.37],1)
travel = samples([v for x in [0,-.09,-.92,-1.15,-1.14] for v in (x,0,0)],3)
doc["animations"] = [dict(name="slide", samplers=[dict(input=times,output=travel)],
    channels=[dict(sampler=0,target=dict(node=carriage,path="translation"))])]
doc["buffers"][0]["byteLength"] = len(data)
j = json.dumps(doc,separators=(",",":")).encode()
j += b" "*(-len(j)%4)
Path("assets/models/props/custody_gate.glb").write_bytes(
    struct.pack("<4sIIII",b"glTF",2,28+len(j)+len(data),len(j),0x4e4f534a)
    + j + struct.pack("<II",len(data),0x004e4942) + data)
