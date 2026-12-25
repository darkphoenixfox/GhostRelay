"""Bake the registered front projection into the officer's existing UV atlas.

Run in Blender background mode. The square projection uses an orthographic
view looking along +Y at Z=.75 with a .52-metre span.
"""

from pathlib import Path

import bpy


SOURCE = Path(__file__).resolve().parents[2] / "assets/source/characters/containment_officer"
SPAN = .52
CENTER_Z = .75
TEXTURE_SIZE = 2048


def bake():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE / "textured.glb"))
    body, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    material = body.data.materials[0]
    nodes, links = material.node_tree.nodes, material.node_tree.links
    color = nodes.get("Principled BSDF").inputs["Base Color"].links[0].from_socket

    def assign(socket, value):
        if isinstance(value, bpy.types.NodeSocket):
            links.new(value, socket)
        else:
            socket.default_value = value

    def math(operation, first, second=0.0):
        node = nodes.new("ShaderNodeMath")
        node.operation = operation
        assign(node.inputs[0], first)
        assign(node.inputs[1], second)
        return node.outputs[0]

    def remap(value, low, high, start=0.0, end=1.0, smooth=True):
        node = nodes.new("ShaderNodeMapRange")
        node.interpolation_type = "SMOOTHSTEP" if smooth else "LINEAR"
        for socket, item in zip(node.inputs, (value, low, high, start, end)):
            assign(socket, item)
        return node.outputs[0]

    def separate(vector):
        node = nodes.new("ShaderNodeSeparateXYZ")
        links.new(vector, node.inputs[0])
        return node.outputs

    geometry = nodes.new("ShaderNodeNewGeometry")
    x, y, z = separate(geometry.outputs["Position"])
    _, normal_y, _ = separate(geometry.outputs["Normal"])
    coordinates = nodes.new("ShaderNodeCombineXYZ")
    links.new(remap(x, -SPAN / 2, SPAN / 2, smooth=False), coordinates.inputs["X"])
    links.new(remap(z, CENTER_Z - SPAN / 2, CENTER_Z + SPAN / 2, smooth=False), coordinates.inputs["Y"])
    projection = nodes.new("ShaderNodeTexImage")
    projection.image = bpy.data.images.load(str(SOURCE / "zombie_projection.png"))
    projection.extension = "EXTEND"
    links.new(coordinates.outputs[0], projection.inputs["Vector"])

    # Keep the new face on the visor and upper throat. Fade across rounded
    # cheek surfaces to the original material before reaching the helmet sides.
    across = remap(math("ABSOLUTE", x), .092, .143, 1.0, 0.0)
    throat = remap(z, .592, .661)
    helmet = remap(z, .826, .865, 1.0, 0.0)
    facing = remap(normal_y, -.44, -.09, 1.0, 0.0)
    front = remap(y, -.072, -.018, 1.0, 0.0)
    weight = math("MULTIPLY", across, math("MULTIPLY", throat, helmet))
    weight = math("MULTIPLY", weight, math("MULTIPLY", facing, front))

    blend = nodes.new("ShaderNodeMixRGB")
    links.new(weight, blend.inputs[0])
    links.new(color, blend.inputs[1])
    links.new(projection.outputs["Color"], blend.inputs[2])
    emission = nodes.new("ShaderNodeEmission")
    links.new(blend.outputs[0], emission.inputs[0])
    links.new(emission.outputs[0], nodes.get("Material Output").inputs["Surface"])
    target = nodes.new("ShaderNodeTexImage")
    target.image = bpy.data.images.new("Officer zombie albedo", TEXTURE_SIZE, TEXTURE_SIZE, alpha=False)
    nodes.active = target

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 1
    bpy.ops.object.bake(type="EMIT", margin=8)
    target.image.filepath_raw = str(SOURCE / "zombie_albedo.png")
    target.image.file_format = "PNG"
    target.image.save()


if __name__ == "__main__":
    bake()
