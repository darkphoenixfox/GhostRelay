"""Build the Tank Room armor case and its empty variant in Blender."""

from pathlib import Path

import bpy
from mathutils import Matrix, Vector
import numpy as np


ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/source/items"
OUTPUT = ROOT / "assets/models/items"


def load_mesh(filename, name):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.import_scene.gltf(filepath=str(SOURCE / filename))
    obj, = [item for item in bpy.context.selected_objects if item.type == "MESH"]
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.name = name
    for material in obj.data.materials:
        for node in material.node_tree.nodes:
            if node.type != "TEX_IMAGE" or node.image is None or max(node.image.size) <= 2048:
                continue
            image = node.image
            scale = 2048 / max(image.size)
            image.scale(*(round(dim * scale) for dim in image.size))
            image.pack()
    return obj


def fit(obj, dimensions, floor):
    vertices = np.array([vertex.co[:] for vertex in obj.data.vertices])
    low, high = vertices.min(0), vertices.max(0)
    pivot = Vector((*(low[:2] + high[:2]) / 2, low[2]))
    scale = Matrix.Diagonal(Vector((*dimensions, 1)))
    obj.data.transform(Matrix.Translation(Vector(floor)) @ scale @ Matrix.Translation(-pivot))


def glass_pane():
    left, right, bottom, top = -.467, .408, .157, 1.755
    cut, depth = .060, -.294
    outline = (
        (left + cut, bottom), (right - cut, bottom), (right, bottom + cut), (right, top - cut),
        (right - cut, top), (left + cut, top), (left, top - cut), (left, bottom + cut),
    )
    mesh = bpy.data.meshes.new("Blue glass")
    triangles = [(0, i, i + 1) for i in range(1, len(outline) - 1)]
    mesh.from_pydata([(x, depth, z) for x, z in outline], [], triangles)
    mesh.update()
    uv = mesh.uv_layers.new()
    for loop in mesh.loops:
        x, z = outline[loop.vertex_index]
        uv.data[loop.index].uv = ((x - left) / (right - left), (z - bottom) / (top - bottom))

    width, height = 256, 512
    u, v = np.meshgrid(np.linspace(0, 1, width), np.linspace(0, 1, height))
    diagonal = .52 * u + v
    streak = .64 * np.exp(-((diagonal - .65) / .044)**2)
    streak += .32 * np.exp(-((diagonal - .76) / .017)**2)
    rim = np.maximum(np.exp(-u * 20), np.exp(-(1 - u) * 20))
    pixels = np.empty((height, width, 4), dtype=np.float32)
    pixels[..., :3] = [.012, .65, 1.0] + (.26 * streak + .05 * rim)[..., None]
    pixels[..., 3] = .045 + .13 * streak + .23 * rim
    image = bpy.data.images.new("armor_case_blue_glass", width, height, alpha=True)
    image.pixels.foreach_set(np.clip(pixels, 0, 1).ravel())
    image.pack()

    material = bpy.data.materials.new("Clear blue glass")
    material.use_nodes = True
    material.surface_render_method = "BLENDED"
    nodes = material.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .18
    shader.inputs["Metallic"].default_value = .08
    shader.inputs["Emission Strength"].default_value = .52
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = image
    material.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
    material.node_tree.links.new(texture.outputs["Color"], shader.inputs["Emission Color"])
    material.node_tree.links.new(texture.outputs["Alpha"], shader.inputs["Alpha"])
    mesh.materials.append(material)
    glass = bpy.data.objects.new("glass_blue", mesh)
    bpy.context.collection.objects.link(glass)
    return glass


def remove_goggles(suit):
    # The source is a single mesh. Recess the fused lens and rims into the cowl.
    material = bpy.data.materials.new("Matte helmet fabric")
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (.020, .025, .030, 1)
    shader.inputs["Roughness"].default_value = .91
    mesh = suit.data
    mesh.materials.append(material)
    fabric = len(mesh.materials) - 1

    def weight(x, y, z):
        span = max(0, min(1, (.108 - abs(x)) / .031))
        height = max(0, min(1, (z - .755) / .017, (.831 - z) / .014))
        front = max(0, min(1, (-y - .066) / .036))
        return span * height * front

    weights = [weight(*vertex.co) for vertex in mesh.vertices]
    for face in mesh.polygons:
        if weight(*face.center) > .27:
            face.material_index = fabric
    for vertex, strength in zip(mesh.vertices, weights):
        vertex.co.y += .035 * strength
    mesh.update()


def export(name, *objects):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUTPUT / name), export_format="GLB",
                              use_selection=True, export_animations=False, export_tangents=True)


def fit_suit(suit):
    height = np.ptp([vertex.co.z for vertex in suit.data.vertices])
    fit(suit, (1.52 / height,) * 3, (-.030, -.036, .196))


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    case = load_mesh("armor_case_empty_source.glb", "Armor case shell")
    case_size = (1.226, .776, 1.906)
    case_bounds = np.ptp([vertex.co[:] for vertex in case.data.vertices], axis=0)
    fit(case, np.array(case_size) / case_bounds, (0, 0, 0))
    glass = glass_pane()
    export("armor_case_empty.glb", case, glass)

    suit = load_mesh("armor_1.glb", "Armor display")
    remove_goggles(suit)
    fit_suit(suit)
    export("armor_case.glb", case, glass, suit)

    field_suit = load_mesh("armor_2.glb", "Suit II display")
    fit_suit(field_suit)
    export("armor_case_field.glb", case, glass, field_suit)


if __name__ == "__main__":
    build()
