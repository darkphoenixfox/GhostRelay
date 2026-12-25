"""Fit the two supplied credential chips to their pickup dimensions."""

import json
from pathlib import Path
import struct

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/source/items"
OUTPUT = ROOT / "assets/models/items"
PICKUP_SIZE = (0.060, 0.125, 0.015)


def fit_chip(source, target):
    data = source.read_bytes()
    magic, version, length, json_length, chunk = struct.unpack_from("<4sIII4s", data)
    if (magic, version, length, chunk) != (b"glTF", 2, len(data), b"JSON"):
        raise ValueError(f"{source.name} is not a valid GLB 2.0 file")
    document = json.loads(data[20:20 + json_length])
    binary = data[20 + json_length:]
    node, = document["nodes"]
    primitive, = document["meshes"][node["mesh"]]["primitives"]
    bounds = document["accessors"][primitive["attributes"]["POSITION"]]
    minimum, maximum = bounds["min"], bounds["max"]
    scale = [size / (hi - lo) for size, lo, hi in zip(PICKUP_SIZE, minimum, maximum)]
    origin = [(lo + hi) / 2 for lo, hi in zip(minimum, maximum)]
    node.update(name=target.stem, scale=scale, translation=[-offset * factor for offset, factor in zip(origin, scale)])
    for image, name in zip(document["images"], ("normal", "albedo", "metallic_roughness"), strict=True):
        image["name"] = name

    metadata = json.dumps(document, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    metadata += b" " * (-len(metadata) % 4)
    header = struct.pack("<4sIII4s", b"glTF", 2, 20 + len(metadata) + len(binary), len(metadata), b"JSON")
    target.write_bytes(header + metadata + binary)


if __name__ == "__main__":
    fit_chip(SOURCE / "access_chip.glb", OUTPUT / "lift_key.glb")
    fit_chip(SOURCE / "executive_lift_key.glb", OUTPUT / "exec_key.glb")
