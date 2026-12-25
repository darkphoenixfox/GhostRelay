"""Fit the Tank Room locker states and add matching glass to their lids."""

import io
import json
from pathlib import Path
import struct

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/source/items"
TARGET = ROOT / "assets/models/items"
LOCKER_SIZE = (0.692, 0.1835, 0.4925)
GLASS_OUTLINE = (
    (-0.642, -0.448), (0.642, -0.448), (0.698, -0.392), (0.698, 0.392),
    (0.642, 0.448), (-0.642, 0.448), (-0.698, 0.392), (-0.698, -0.392),
)
RAISED_GLASS_OUTLINE = (
    (-0.639, -0.247), (0.639, -0.247), (0.682, -0.207), (0.682, 0.608),
    (0.639, 0.649), (-0.639, 0.649), (-0.682, 0.608), (-0.682, -0.207),
)


def fit_housing(document, opened):
    node, = document["nodes"]
    primitive, = document["meshes"][node["mesh"]]["primitives"]
    bounds = document["accessors"][primitive["attributes"]["POSITION"]]
    minimum, maximum = bounds["min"], bounds["max"]
    scale = [size / (hi - lo) for size, lo, hi in zip(LOCKER_SIZE, minimum, maximum)]
    origin = [(minimum[0] + maximum[0]) / 2, minimum[1], (minimum[2] + maximum[2]) / 2]
    if opened:
        # Match the closed housing at its feet without flattening the raised lid.
        scale[1:] = [0.394, 0.3825]
        origin[2] = 0.0205
    name = "Open_Locker" if opened else "Closed_Locker"
    node.update(name=name, scale=scale, translation=[-offset * factor for offset, factor in zip(origin, scale)])


def fit_panel(document, payloads, opened):
    # Source-space plane sits in the inner lip of the supplied lid.
    if opened:
        points = [(x, y, -0.589 + 0.173 * y) for x, y in RAISED_GLASS_OUTLINE]
        normal = (0, -0.1705, 0.9853)
        indices = [index for i in range(1, len(points) - 1) for index in (0, i, i + 1)]
    else:
        points = [(x, 0.17, z) for x, z in GLASS_OUTLINE]
        normal = (0, 1, 0)
        indices = [index for i in range(1, len(points) - 1) for index in (0, i + 1, i)]

    def accessor(data, count, component, shape, target, limits=None):
        view = len(document["bufferViews"])
        document["bufferViews"].append({"buffer": 0, "target": target})
        payloads.append(data)
        descriptor = {"bufferView": view, "componentType": component, "count": count, "type": shape}
        if limits is not None:
            descriptor["min"], descriptor["max"] = limits
        document["accessors"].append(descriptor)
        return len(document["accessors"]) - 1

    positions = struct.pack("<" + "fff" * len(points), *(v for point in points for v in point))
    bounds = [[fn(point[axis] for point in points) for axis in range(3)] for fn in (min, max)]
    attributes = {
        "POSITION": accessor(positions, len(points), 5126, "VEC3", 34962, bounds),
        "NORMAL": accessor(struct.pack("<fff", *normal) * len(points), len(points), 5126, "VEC3", 34962),
    }
    triangles = accessor(struct.pack("<" + "H" * len(indices), *indices), len(indices), 5123, "SCALAR", 34963)
    material = len(document["materials"])
    document["materials"].append({
        "name": "Light blue safety glass",
        "alphaMode": "BLEND",
        "doubleSided": True,
        "pbrMetallicRoughness": {
            "baseColorFactor": [0.09, 0.42, 0.76, 0.13],
            "metallicFactor": 0.08,
            "roughnessFactor": 0.2,
        },
        "emissiveFactor": [0.006, 0.018, 0.032],
    })
    mesh = len(document["meshes"])
    document["meshes"].append({"name": "Lid Glass", "primitives": [
        {"attributes": attributes, "indices": triangles, "material": material},
    ]})
    document["nodes"][0]["children"] = [len(document["nodes"])]
    document["nodes"].append({"name": "glass_panel", "mesh": mesh})


def resize_textures(document, payloads):
    for image, name in zip(document["images"], ("normal", "albedo", "metallic_roughness"), strict=True):
        image["name"] = name
        view = image["bufferView"]
        with Image.open(io.BytesIO(payloads[view])) as texture:
            if max(texture.size) <= 2048:
                continue
            texture.thumbnail((2048, 2048), Image.Resampling.LANCZOS)
            encoded = io.BytesIO()
            if image["mimeType"] == "image/jpeg":
                texture.save(encoded, "JPEG", quality=94, subsampling=0, optimize=True)
            else:
                texture.save(encoded, "PNG", optimize=True)
            payloads[view] = encoded.getvalue()


def build_locker(source, target, opened=False):
    data = source.read_bytes()
    magic, version, length, size, chunk = struct.unpack_from("<4sIII4s", data)
    if (magic, version, length, chunk) != (b"glTF", 2, len(data), b"JSON"):
        raise ValueError(f"{source.name} is not a valid GLB 2.0 file")
    document = json.loads(data[20:20 + size])
    original_data = memoryview(data)[28 + size:]
    payloads = [original_data[view["byteOffset"]:view["byteOffset"] + view["byteLength"]] for view in document["bufferViews"]]
    fit_housing(document, opened)
    fit_panel(document, payloads, opened)
    resize_textures(document, payloads)

    binary = bytearray()
    for view, payload in zip(document["bufferViews"], payloads, strict=True):
        view.update(byteOffset=len(binary), byteLength=len(payload))
        binary.extend(payload)
        binary.extend(b"\0" * (-len(payload) % 4))
    document["buffers"][0]["byteLength"] = len(binary)
    metadata = json.dumps(document, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    metadata += b" " * (-len(metadata) % 4)
    header = struct.pack("<4sIII4s", b"glTF", 2, 28 + len(metadata) + len(binary), len(metadata), b"JSON")
    target.write_bytes(header + metadata + struct.pack("<I4s", len(binary), b"BIN\0") + binary)


if __name__ == "__main__":
    build_locker(SOURCE / "gun_locker_closed.glb", TARGET / "gun_locker.glb")
    build_locker(SOURCE / "gun_locker_open.glb", TARGET / "gun_locker_open.glb", opened=True)
