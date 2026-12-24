"""Bake the existing Mess 04 chair onto its side for the dynamic prop library."""
import json
from pathlib import Path
import struct
from math import sqrt


def bake():
    props = Path(__file__).resolve().parents[2] / "assets/models/props"
    data = (props / "cafeteria_chair.glb").read_bytes()
    size, kind = struct.unpack_from("<I4s", data, 12)
    doc = json.loads(data[20:20+size])
    root = doc["scenes"][doc.get("scene", 0)]
    # Rotate about Z. Recenter the footprint and rest the seat rim on the floor.
    doc["nodes"].append(dict(name="Overturned chair", children=root["nodes"],
                             rotation=[0, 0, sqrt(.5), sqrt(.5)], translation=[.41,.23,0]))
    root["nodes"] = [len(doc["nodes"])-1]
    out = json.dumps(doc, separators=(",", ":")).encode()
    out += b" " * (-len(out) % 4)
    chunk = struct.pack("<I4s", len(out), kind) + out + data[20+size:]
    (props / "cafeteria_chair_fallen.glb").write_bytes(
        data[:8] + struct.pack("<I", len(chunk)+12) + chunk)


if __name__ == "__main__":
    bake()
