"""Stage the opposite portrait from a compiled Lazaret split door in Blender."""

import json
import sys
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts/room_art"))
from compiler import configure, thresholds


def connection(room, target):
    spec = json.loads((ROOT / "assets/rooms" / room / "spec.json").read_text("utf8"))
    (door,) = [d for d in spec["doors"] if d["to"] == target]
    if door.get("passage") != "split":
        raise ValueError("Both rooms must use a split door")
    return door


source, dest = sys.argv[sys.argv.index("--") + 1 :]
front = connection(source, dest)
back = connection(dest, source)
scene = bpy.context.scene
labels = []
for obj in scene.objects:
    if obj.get("door_id") == front["id"]:
        obj["door_id"] = back["id"]
        if obj.type == "FONT" and obj.data.body == front["sign"]:
            labels.append(obj)
    elif "door_id" in obj:
        del obj["door_id"]
(label,) = labels
label.data.body = back["sign"]
label.data.size = min(0.126, 1.32 / max(1, len(back["sign"])))
configure(scene)
out = ROOT / "temp/room-art" / dest / "reverse"
out.mkdir(parents=True, exist_ok=True)
print(thresholds(scene, out, False))
