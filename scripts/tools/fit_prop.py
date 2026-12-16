"""Fits a generated prop model to the room (D-257): scaled evenly to a real
height, its footprint centred on the origin and its base on the floor (y 0), so
a room places it by its foot. Generators give models a metre or two long,
centred on their middle.

    blender --background --python scripts/tools/fit_prop.py -- <in.glb> <out.glb> --height=1.37
"""
import sys

import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, out = args[0], args[1]
height = float(next(a.split("=")[1] for a in args if a.startswith("--height=")))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
pts = [o.matrix_world @ v.co for o in meshes for v in o.data.vertices]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
k = height / (hi.z - lo.z)
move = Matrix.Scale(k, 4) @ Matrix.Translation(Vector((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -lo.z)))
for o in meshes:
    o.data.transform(move @ o.matrix_world)
    o.matrix_world = Matrix.Identity(4)
    o.parent = None
for o in [o for o in bpy.data.objects if o.type != "MESH"]:
    bpy.data.objects.remove(o)
size = (hi - lo) * k
print("FIT %s: x %.2f  depth %.2f  height %.2f m (scale %.3f)" % (out, size.x, size.y, size.z, k))
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True)
