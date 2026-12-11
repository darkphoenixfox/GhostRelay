"""Prints what a character file holds: armature, bones, meshes, materials, textures.
   blender --background --python scripts/tools/inspect_model.py -- <file.fbx|glb>"""
import bpy, sys
path = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
if path.lower().endswith(".fbx"):
    bpy.ops.import_scene.fbx(filepath=path)
else:
    bpy.ops.import_scene.gltf(filepath=path)
for o in bpy.data.objects:
    print("OBJ", o.type, o.name, "dims", tuple(round(d, 3) for d in o.dimensions), "scale", tuple(round(s, 3) for s in o.scale), "parent", o.parent.name if o.parent else None)
    if o.type == "ARMATURE":
        print("  bones", len(o.data.bones))
        for b in o.data.bones:
            print("   ", b.name, "head", tuple(round(v, 3) for v in b.head_local), "parent", b.parent.name if b.parent else None)
    if o.type == "MESH":
        me = o.data
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        print("  verts", len(me.vertices), "tris", tris, "groups", len(o.vertex_groups), "uv", [u.name for u in me.uv_layers], "mats", [m.name if m else None for m in me.materials])
for m in bpy.data.materials:
    imgs = [n.image.name for n in (m.node_tree.nodes if m.node_tree else []) if n.type == "TEX_IMAGE" and n.image]
    print("MAT", m.name, imgs)
for i in bpy.data.images:
    print("IMG", i.name, i.size[:], "packed", i.packed_file is not None, i.filepath)
print("ACTIONS", [a.name for a in bpy.data.actions])
