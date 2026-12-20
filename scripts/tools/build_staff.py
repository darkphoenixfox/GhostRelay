"""Build the two staff GLBs from cleaned, skinned sources. Requires ffmpeg on PATH.

Run python scripts/tools/build_staff.py from the repository root.
Keep the cyberzombie skin and animations byte-identical. Reduce only the
material maps, leaving the smaller ID atlas at native resolution.
"""
import json
from pathlib import Path
import struct
import subprocess


def build(name):
    source = Path("assets/source/characters") / name / (name + "_rigged.glb")
    target = Path("assets/models/characters") / name / (name + ".glb")
    data = source.read_bytes()
    size, tag = struct.unpack_from("<I4s", data, 12)
    if data[:4] != b"glTF" or tag != b"JSON":
        raise ValueError(source)
    model = json.loads(data[20:20 + size])
    binary = memoryview(data)[28 + size:]
    maps = {image["bufferView"]: image for image in model["images"]}
    out = bytearray()
    for i, view in enumerate(model["bufferViews"]):
        start = view.get("byteOffset", 0)
        block = binary[start:start + view["byteLength"]]
        if i in maps and maps[i]["name"] != "Clinical_ID":
            codec = "png" if maps[i]["mimeType"] == "image/png" else "mjpeg"
            block = subprocess.run([
                "ffmpeg", "-v", "error", "-i", "pipe:0", "-frames:v", "1",
                "-vf", "scale=2048:2048:force_original_aspect_ratio=decrease:flags=lanczos",
                "-threads", "2", "-f", "image2pipe", "-vcodec", codec, "-q:v", "2", "pipe:1"
            ], input=bytes(block), stdout=subprocess.PIPE, check=True).stdout
        view.update(byteOffset=len(out), byteLength=len(block))
        out.extend(block)
        out.extend(bytes(-len(out) % 4))
    model["buffers"][0]["byteLength"] = len(out)
    meta = json.dumps(model, separators=(",", ":")).encode()
    meta += b" " * (-len(meta) % 4)
    target.parent.mkdir(parents=True, exist_ok=True)
    with target.open("wb") as stream:
        stream.write(struct.pack("<4sIII4s", b"glTF", 2, 28 + len(meta) + len(out), len(meta), b"JSON"))
        stream.write(meta)
        stream.write(struct.pack("<I4s", len(out), b"BIN\0"))
        stream.write(out)
    print(target, target.stat().st_size)


if __name__ == "__main__":
    for body in ("clinical_staff", "decontamination_worker"):
        build(body)
