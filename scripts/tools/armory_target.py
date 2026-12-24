"""Run from repo root in background Blender after exporting target.forma with Forma --scene."""
import bpy
from pathlib import Path

lib = Path("scripts/room_art/library").resolve()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(lib/"target.glb"))
art = bpy.data.images.load(str(lib/"inset_ordnance.png"))
for ob in bpy.context.scene.objects:
    if ob.type != "MESH":
        continue
    mesh = ob.data
    plate = ob.name.startswith("plate")
    material = bpy.data.materials.new("Range card" if plate else "Parkerized steel")
    material.use_nodes = True
    tree = material.node_tree
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = (.085,.078,.067,1)
    shader.inputs["Metallic"].default_value = 0 if plate else .74
    mesh.materials.clear()
    mesh.materials.append(material)
    if plate:
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = art
        tree.links.new(tex.outputs[0],shader.inputs["Base Color"])
        layer = mesh.uv_layers.active or mesh.uv_layers.new()
        for loop in mesh.loops:
            x,y,z = ob.matrix_world @ mesh.vertices[loop.vertex_index].co
            layer.data[loop.index].uv = ((1056+9*(z-.72)+201*x)/1344,1-(455-208*(z-.72)+12*x)/756)
    else:
        bevel = ob.modifiers.new("Edge","BEVEL")
        bevel.width = .003
        bevel.segments = 2
bpy.ops.export_scene.gltf(filepath=str(Path("assets/models/props/range_target.glb").resolve()),export_apply=True)
