"""Remove the fused tray and build the carrier's emissive spill. Requires Pillow."""

import io
import json
import math
from pathlib import Path
import random
import struct

from PIL import Image, ImageChops, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/source/props/specimen_carrier_tray.glb"
OUTPUT = ROOT / "assets/models/props/specimen_carrier.glb"
FLOOR_CUT = .013


def spill_texture():
    size = 512
    rng = random.Random(463)
    silhouette = Image.new("L", (size, size))
    draw = ImageDraw.Draw(silhouette)
    center_x, center_y = 242, 260
    outline = []
    for i in range(120):
        a = i * math.tau / 120
        edge = 1 + .16 * math.sin(7 * a) + .09 * math.cos(13 * a) + rng.uniform(-.11, .11)
        edge += .45 if i % 13 == 0 else 0
        outline.append((center_x + 105 * edge * math.cos(a), center_y + 93 * edge * math.sin(a)))
    draw.polygon(outline, fill=255)
    for _ in range(47):
        angle = rng.uniform(0, math.tau)
        distance = rng.uniform(90, 231)
        x = center_x + distance * math.cos(angle)
        y = center_y + .88 * distance * math.sin(angle)
        radius = rng.uniform(1.7, 11) * (1 - .45 * distance / 231)
        draw.ellipse((x - radius, y - .77 * radius, x + radius, y + .77 * radius), fill=255)
    spill = silhouette.filter(ImageFilter.GaussianBlur(1.0))
    halo = silhouette.filter(ImageFilter.GaussianBlur(14)).point(lambda a: round(a * .34))
    edge = ImageChops.subtract(spill, silhouette.filter(ImageFilter.MinFilter(13)))
    pixels = []
    for alpha, light, haze in zip(spill.tobytes(), edge.tobytes(), halo.tobytes()):
        if alpha > 70:
            red = round(106 + .41 * light + rng.randrange(16))
            pixels.append((min(255, red), 7, 10, max(alpha, haze)))
        else:
            pixels.append((174, 5, 15, max(alpha, haze)))
    image = Image.new("RGBA", (size, size))
    image.putdata(pixels)
    png = io.BytesIO()
    image.save(png, "PNG", optimize=True)
    return png.getvalue()


def build():
    data = SOURCE.read_bytes()
    magic, version, length, size, kind = struct.unpack_from("<4sIII4s", data)
    assert (magic, version, length, kind) == (b"glTF", 2, len(data), b"JSON")
    doc = json.loads(data[20:20 + size])
    blob = bytearray(data[28 + size:28 + size + doc["buffers"][0]["byteLength"]])
    primitive, = doc["meshes"][0]["primitives"]
    node, = doc["nodes"]

    def values(accessor_index, fmt):
        accessor = doc["accessors"][accessor_index]
        view = doc["bufferViews"][accessor["bufferView"]]
        assert "byteStride" not in view
        offset = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        return list(struct.iter_unpack(fmt, blob[offset:offset + accessor["count"] * struct.calcsize(fmt)]))

    def add_view(payload, target=None):
        blob.extend(b"\0" * (-len(blob) % 4))
        view = dict(buffer=0, byteOffset=len(blob), byteLength=len(payload))
        if target:
            view["target"] = target
        doc["bufferViews"].append(view)
        blob.extend(payload)
        return len(doc["bufferViews"]) - 1

    def add_accessor(payload, component, count, kind, target, limits=None):
        accessor = dict(bufferView=add_view(payload, target), componentType=component, count=count, type=kind)
        if limits:
            accessor.update(min=limits[0], max=limits[1])
        doc["accessors"].append(accessor)
        return len(doc["accessors"]) - 1

    positions = values(primitive["attributes"]["POSITION"], "<3f")
    world = [tuple(a * scale + offset for a, scale, offset in zip(point, node["scale"], node["translation"]))
             for point in positions]
    flat_indices = [i for i, in values(primitive["indices"], "<H")]
    original_indices = list(zip(flat_indices[::3], flat_indices[1::3], flat_indices[2::3]))

    def keep_vertex(point):
        x, y, z = point
        return y >= .054 or (y >= FLOOR_CUT and -.217 < x < .55 and -.076 < z < .346)

    kept = [triangle for triangle in original_indices if all(keep_vertex(world[i]) for i in triangle)]
    assert 6800 < len(kept) < 7300, len(kept)
    used = sorted({i for triangle in kept for i in triangle})
    remap = {old: new for new, old in enumerate(used)}
    new_indices = [remap[i] for triangle in kept for i in triangle]
    primitive["indices"] = add_accessor(struct.pack(f"<{len(new_indices)}H", *new_indices),
                                         5123, len(new_indices), "SCALAR", 34963)
    for attribute, kind, components in (("POSITION", "VEC3", 3), ("NORMAL", "VEC3", 3), ("TEXCOORD_0", "VEC2", 2)):
        fmt = f"<{components}f"
        original = values(primitive["attributes"][attribute], fmt)
        compact = [original[i] for i in used]
        limits = None
        if attribute == "POSITION":
            limits = ([min(p[axis] for p in compact) for axis in range(3)],
                      [max(p[axis] for p in compact) for axis in range(3)])
        payload = b"".join(struct.pack(fmt, *point) for point in compact)
        primitive["attributes"][attribute] = add_accessor(payload, 5126, len(compact), kind, 34962, limits)
    node["translation"][1] -= FLOOR_CUT

    image = len(doc["images"])
    doc["images"].append(dict(name="specimen_blood_splatter", bufferView=add_view(spill_texture()), mimeType="image/png"))
    texture = len(doc["textures"])
    doc["textures"].append(dict(sampler=0, source=image))
    material = len(doc["materials"])
    doc.setdefault("extensionsUsed", []).append("KHR_materials_emissive_strength")
    doc["materials"].append(dict(
        name="Glowing red splatter", alphaMode="BLEND", doubleSided=True,
        pbrMetallicRoughness=dict(baseColorTexture=dict(index=texture), metallicFactor=0, roughnessFactor=.94),
        emissiveTexture=dict(index=texture), emissiveFactor=[1, .10, .12],
        extensions={"KHR_materials_emissive_strength": {"emissiveStrength": 2.1}},
    ))
    x0, x1, z0, z1 = .035, .645, -.128, .417
    floor = .003
    points = (x0, floor, z0, x0, floor, z1, x1, floor, z1, x1, floor, z0)
    attributes = {
        "POSITION": add_accessor(struct.pack("<12f", *points), 5126, 4, "VEC3", 34962,
                                 ([x0, floor, z0], [x1, floor, z1])),
        "NORMAL": add_accessor(struct.pack("<12f", *(0, 1, 0) * 4), 5126, 4, "VEC3", 34962),
        "TEXCOORD_0": add_accessor(struct.pack("<8f", 0, 0, 0, 1, 1, 1, 1, 0), 5126, 4, "VEC2", 34962),
    }
    indices = add_accessor(struct.pack("<6H", 0, 1, 2, 0, 2, 3), 5123, 6, "SCALAR", 34963)
    doc["nodes"].append(dict(name="Floor splatter", mesh=len(doc["meshes"])))
    doc["meshes"].append(dict(name="Floor splatter", primitives=[dict(attributes=attributes, indices=indices, material=material)]))
    doc["scenes"][doc.get("scene", 0)]["nodes"].append(len(doc["nodes"]) - 1)

    doc["buffers"][0]["byteLength"] = len(blob)
    blob.extend(b"\0" * (-len(blob) % 4))
    raw = json.dumps(doc, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    raw += b" " * (-len(raw) % 4)
    header = struct.pack("<4sIII4s", b"glTF", 2, 28 + len(raw) + len(blob), len(raw), b"JSON")
    OUTPUT.write_bytes(header + raw + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(f"Retained {len(kept)} of {len(original_indices)} carrier triangles; added emissive splatter.")


if __name__ == "__main__":
    build()
