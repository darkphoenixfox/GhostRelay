"""A director-made item model, readied for the game: scaled to its real
length, placed on its origin, textures cut to 1024 px.

  blender --background --python scripts/tools/build_item.py -- <source.glb> <out.glb> <metres> [--under=<m>]

<metres> is its longest side. It keeps the way it was modelled (standing or
lying), centred on its origin with its underside on the floor, or --under
metres below the origin (for a model that replaces one placed by its middle).
"""
import bpy, sys
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index("--") + 1:]
under = [float(a[8:]) for a in args if a.startswith("--under=")]
args = [a for a in args if not a.startswith("--")]
src, out, length = args[0], args[1], float(args[2])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
for o in meshes:
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    mw = o.matrix_world.copy()
    o.parent = None
    o.matrix_world = mw
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
lo = Vector((1e9,) * 3); hi = Vector((-1e9,) * 3)
for o in meshes:
    for v in o.data.vertices:
        lo = Vector(map(min, lo, v.co)); hi = Vector(map(max, hi, v.co))
k = length / max(hi - lo)
mid = (lo + hi) / 2
for o in meshes:
    o.data.transform(Matrix.Translation(Vector((0, 0, -(under[0] if under else 0.0)))) @ Matrix.Scale(k, 4) @ Matrix.Translation(Vector((-mid.x, -mid.y, -lo.z))))
for o in [o for o in bpy.data.objects if o.type != "MESH"]:
    bpy.data.objects.remove(o)
for im in bpy.data.images:
    if im.size[0] > 1024:
        im.scale(1024, 1024)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_image_format="AUTO")
print("ITEM out", [round((hi - lo)[i] * k, 3) for i in range(3)])
