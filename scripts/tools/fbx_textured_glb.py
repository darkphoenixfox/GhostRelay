"""Turns a textured FBX whose texture files sit beside it into a glb (D-121).

    blender --background --python scripts/tools/fbx_textured_glb.py -- <model.fbx> <out.glb> <base.png> [metallic.png] [roughness.png] [normal.png]

Image-to-3D tools export an FBX that names textures it does not carry. This
builds one material from the PNGs given, shades the mesh smooth and writes a glb transfer_rig.py takes.
"""
import bpy, sys, os

a = [os.path.abspath(p) for p in sys.argv[sys.argv.index("--") + 1:]]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=a[0])
mesh = next(o for o in bpy.data.objects if o.type == "MESH")
mat = bpy.data.materials.new("body")
mat.use_nodes = True
nt = mat.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")


def tex(path, colour):
    n = nt.nodes.new("ShaderNodeTexImage")
    n.image = bpy.data.images.load(path)
    if not colour:
        n.image.colorspace_settings.name = "Non-Color"
    return n


nt.links.new(tex(a[2], True).outputs["Color"], bsdf.inputs["Base Color"])
if len(a) > 3:
    nt.links.new(tex(a[3], False).outputs["Color"], bsdf.inputs["Metallic"])
if len(a) > 4:
    nt.links.new(tex(a[4], False).outputs["Color"], bsdf.inputs["Roughness"])
if len(a) > 5:
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tex(a[5], False).outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
# Smooth shading (D-121): these FBX files come flat-shaded, every face showing.
# Vertices split along face edges are welded first, where their UVs agree.
import bmesh
bm = bmesh.new()
bm.from_mesh(mesh.data)
n0 = len(bm.verts)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
for f in bm.faces:
    f.smooth = True
bm.to_mesh(mesh.data)
print("smooth: %d verts -> %d, %d faces" % (n0, len(bm.verts), len(bm.faces)))
bm.free()
if hasattr(mesh.data, "free_normals_split"):
    mesh.data.free_normals_split()
for at in [x for x in mesh.data.attributes if x.name == "custom_normal"]:
    mesh.data.attributes.remove(at)
mesh.data.materials.clear()
mesh.data.materials.append(mat)
bpy.ops.object.select_all(action="DESELECT")
mesh.select_set(True)
bpy.ops.export_scene.gltf(filepath=a[1], export_format="GLB", use_selection=True)
print("wrote", a[1])
