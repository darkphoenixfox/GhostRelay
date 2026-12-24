"""Join the original Meshy tablet, Forma hardware and a UV-mapped emissive display."""
from pathlib import Path
import json
import struct

source = Path("assets/source/props")


def read(name):
    data = (source / name).read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    return json.loads(data[20:20+size]), data[28+size:]


doc, frame = read("tablet_frame.glb")
parts, hardware = read("tablet_parts.glb")
binary = bytearray(frame)


def append(data):
    start = len(binary)
    binary.extend(data)
    binary.extend(bytes(-len(data) % 4))
    return start


def view(data):
    index = len(doc["bufferViews"])
    doc["bufferViews"].append(dict(buffer=0, byteLength=len(data), byteOffset=append(data)))
    return index


# Preserve all of the artist's original material maps and tangents.
start = append(hardware)
views = len(doc["bufferViews"])
attributes = len(doc["accessors"])
materials = len(doc["materials"])
for v in parts["bufferViews"]:
    v["byteOffset"] = start + v.get("byteOffset", 0)
    doc["bufferViews"].append(v)
for a in parts["accessors"]:
    a["bufferView"] += views
    doc["accessors"].append(a)
doc["materials"].extend(parts["materials"])
doc["extensionsUsed"] = parts["extensionsUsed"]

for node in parts["nodes"]:
    node["mesh"] += len(doc["meshes"])
    if "translation" in node:
        x, y, z = node["translation"]
        node["translation"] = [-x, y, -z]
    # The inspection preset rolls the tablet 90 degrees after standing it up.
    node["rotation"] = [0, 1, 0, 0]
    doc["scenes"][0]["nodes"].append(len(doc["nodes"]))
    doc["nodes"].append(node)

for mesh in parts["meshes"]:
    doc["meshes"].append(mesh)
    for p in mesh["primitives"]:
        p["indices"] += attributes
        p["material"] += materials
        for key in p["attributes"]:
            p["attributes"][key] += attributes
        if mesh["name"] != "display":
            continue
        a = doc["accessors"][p["attributes"]["POSITION"]]
        v = doc["bufferViews"][a["bufferView"]]
        pos = v["byteOffset"] + a.get("byteOffset", 0)
        coords = bytearray()
        for x, _, z in struct.iter_unpack("<fff", binary[pos:pos+12*a["count"]]):
            coords.extend(struct.pack("<ff", .5+x/1.118, .5+z/1.438))
        p["attributes"]["TEXCOORD_0"] = len(doc["accessors"])
        doc["accessors"].append(dict(bufferView=view(coords), componentType=5126,
                                      count=a["count"], type="VEC2"))
        texture = len(doc["textures"])
        doc["textures"].append(dict(source=len(doc["images"])))
        doc["images"].append(dict(bufferView=view((source/"tablet_notice.png").read_bytes()),
                                  mimeType="image/png"))
        doc["materials"][p["material"]] = dict(
            name="Duty display", emissiveTexture=dict(index=texture), emissiveFactor=[.93]*3,
            pbrMetallicRoughness=dict(baseColorFactor=[.005,.009,.017,1],
                                      metallicFactor=0, roughnessFactor=.39))

# Keep the rear charging pad on the desk at the existing 0.2 instance scale.
scene = doc["scenes"][doc["scene"]]
root = dict(name="Tablet", children=scene["nodes"], translation=[0, .0795, 0])
scene["nodes"] = [len(doc["nodes"])]
doc["nodes"].append(root)
doc["buffers"][0]["byteLength"] = len(binary)
info = json.dumps(doc, separators=(",", ":")).encode()
info += b" " * (-len(info) % 4)
header = struct.pack("<4sIII4s", b"glTF", 2, 28+len(info)+len(binary), len(info), b"JSON")
Path("assets/models/props/tablet.glb").write_bytes(
    header + info + struct.pack("<I4s", len(binary), b"BIN") + binary)

