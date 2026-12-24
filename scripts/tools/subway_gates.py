"""Bake lt_subway painted gate depth only. Run from project root in Blender."""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_room as br

ROOM = Path("assets/rooms/lt_subway")
# Points are x,y on the 1920x1080 painting and optical depth in metres.
DATA = json.loads((Path(__file__).resolve().parents[2] / "editor/shared/subwayGates.json").read_text())


def matches(spec, c):
    view = DATA["views"].get(c["id"])
    if not view or spec["id"] != "lt_subway" or [c["pos"], c["look"], c.get("fov", 50)] != view["pose"]:
        return False
    prefix = tuple(DATA["prefix"] + view["extra"])
    for field, attr, source in [("steps", "id", spec.get("architecture", {})), ("props", "name", spec)]:
        def geometry(items):
            return {t[attr]: {k: v for k, v in t.items() if k not in ("color", "faces", "block")}
                    for t in items if t.get(attr, "").startswith(prefix)}
        if geometry(source.get(field, [])) != geometry(DATA[field]):
            return False
    return True


def bake(spec, c, folder=ROOM):
    br.build(spec)
    cam = br.camera(c)
    bpy.context.view_layer.update()
    key = c["id"]
    f = br.H / (2 * math.tan(cam.data.angle / 2))

    def world(point):
        x, y, d = point
        return cam.matrix_world @ Vector(((x-br.W/2)*d/f, (br.H/2-y)*d/f, -d))

    for obj in bpy.context.scene.objects:
        if obj.name.startswith(tuple(DATA["prefix"] + DATA["views"][key]["extra"])):
            obj.hide_render = True
    view = DATA["views"][key]
    br.mesh_object("gates", list(map(world, view["points"])), view["faces"],
                   br.material("occlusion", (.2,.2,.2)))
    bpy.context.view_layer.update()
    tree, _, _ = br.tree()
    br.depth_png(cam, tree, str((Path(folder) / f"cam_{key}_depth.png").resolve()))


if __name__ == "__main__":
    spec = json.loads((ROOM / "spec.json").read_text())
    for c in spec["cameras"]:
        if matches(spec, c):
            bake(spec, c)
