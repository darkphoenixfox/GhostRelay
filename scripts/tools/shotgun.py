"""Run from the project root with Blender --background --python scripts/tools/shotgun.py."""
from pathlib import Path
import math
import bpy
import bmesh
from mathutils import Matrix

def material(name, color, metal):
    mat = bpy.data.materials.new(name)
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = 0.32
    return mat

def split_pump(gun):
    # The source is watertight once the UV seams are welded. Keep its painted
    # exterior on both pieces and give the newly exposed faces a metal finish.
    mesh = bmesh.new()
    mesh.from_mesh(gun.data)
    bmesh.ops.remove_doubles(mesh, verts=mesh.verts[:], dist=0.00001)
    assert all(edge.is_manifold for edge in mesh.edges)
    mesh.to_mesh(gun.data)
    mesh.free()
    steel = material("Gunmetal", (0.055, 0.063, 0.075), 0.74)
    gun.data.materials.append(steel)
    pump = gun.copy()
    pump.data = gun.data.copy()
    pump.name = "ForeEnd"
    bpy.context.collection.objects.link(pump)

    def cut(obj, cutter, operation):
        cutter.data.materials.append(steel)
        mod = obj.modifiers.new("Split", "BOOLEAN")
        mod.operation = operation
        mod.solver = "EXACT"
        mod.material_mode = "TRANSFER"
        mod.object = cutter
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(cutter, do_unlink=True)

    def box(start, end, top):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(0, -(start + end)/2, top - 0.06))
        obj = bpy.context.object
        obj.dimensions = (0.1, end - start, 0.12)
        return obj

    def tube(name, radius, height, start, end):
        bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=radius, depth=end - start,
            rotation=(math.pi/2, 0, 0), location=(0, -(start + end)/2, height))
        obj = bpy.context.object
        obj.name = name
        return obj

    # Blender -Y is forward. Rebuild the fixed surfaces under the moving slide.
    cut(gun, box(.234, .449, .037), "DIFFERENCE")
    cut(pump, box(.301, .445, .036), "INTERSECT")
    for name, radius, height in [("Tube", .0145, .001), ("Barrel", .012, .037)]:
        cut(pump, tube("Clearance", radius + .001, height, .29, .46), "DIFFERENCE")
        fixed = tube(name, radius, height, .231, .451)
        fixed.data.materials.append(steel)
        for face in fixed.data.polygons:
            face.use_smooth = len(face.vertices) == 4


root = Path.cwd()
out = root / "assets/models/items"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root / "assets/source/items/shotgun.glb"))
gun = next(o for o in bpy.context.scene.objects if o.type == "MESH")
# 86 cm overall. Grip origin, muzzle toward Godot +Z.
gun.data.transform(Matrix.Scale(0.45, 4) @ Matrix.Rotation(math.pi / 2, 4, 'Z') @ Matrix.Translation((-0.37, 0, -0.01)) @ gun.matrix_world)
gun.matrix_world = Matrix.Identity(4)
split_pump(gun)
for image in bpy.data.images:
    if max(image.size) > 1024:
        image.scale(1024, 1024)
        image.pack()
bpy.ops.export_scene.gltf(filepath=str(out / "shotgun.glb"), export_format="GLB")

bpy.ops.wm.read_factory_settings(use_empty=True)

brass = material("Brass", (0.78, 0.42, 0.09), 0.8)
case = material("Red polymer", (0.58, 0.018, 0.009), 0.05)
lead = material("Slug", (0.19, 0.22, 0.25), 0.75)
band = material("White band", (0.88, 0.82, 0.65), 0.1)

def cylinder(radius, start, end, mat):
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=radius, depth=end-start, location=(0, 0, (start+end)/2))
    part = bpy.context.object
    part.data.materials.append(mat)
    bevel = part.modifiers.new("Edge", 'BEVEL')
    bevel.width = 0.00035
    bevel.segments = 2

cylinder(.011, 0, .002, brass)
cylinder(.0102, .002, .018, brass)
cylinder(.010, .018, .065, case)
cylinder(.0101, .054, .057, band)
cylinder(.0101, .059, .060, band)
cylinder(.0086, .065, .067, lead)
cylinder(.006, .067, .069, lead)
cylinder(.003, -.0003, 0, lead)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.convert(target='MESH')
bpy.ops.object.join()
bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
bpy.ops.export_scene.gltf(filepath=str(out / "slug.glb"), export_format="GLB")
for x, y in [(-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1)]:
    obj = bpy.context.object.copy()
    bpy.context.collection.objects.link(obj)
    obj.location = (x*.023, y*.023, 0)
bpy.ops.export_scene.gltf(filepath=str(out / "slugs.glb"), export_format="GLB")
