"""Build the trauma pack with gauze. Run with Blender in background mode."""

from math import cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector
import numpy as np


ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/source/props/trauma_kit.glb"
OUTPUT = ROOT / "assets/models/props/trauma_pack.glb"


def gauze_material(name, stain):
    size = 512
    axis = (np.arange(size) + .5) / size
    u, v = np.meshgrid(axis, axis)
    thread_x, thread_y = u * 79, v * 83
    warp = (1 + np.cos(tau * thread_x)) / 2
    weft = (1 + np.cos(tau * thread_y)) / 2
    crossing = (np.floor(thread_x) + np.floor(thread_y)) % 2
    weave = np.maximum(.60 * warp, .60 * weft) + .18 * np.where(crossing, weft, warp)
    noise = np.random.default_rng(591).normal(0, .018, u.shape)
    dirt = .04 * (1 + np.sin(tau * (3 * u + 2 * v))) + .02 * np.cos(tau * 19 * v)
    shade = .66 + .29 * weave + noise - dirt
    cotton = shade[..., None] * np.array([.66, .61, .52])

    wavy_u = u + .035 * np.sin(27 * v) + .012 * np.sin(89 * v)
    wavy_v = v + .028 * np.sin(24 * u) + .014 * np.cos(74 * u)
    patches = np.zeros_like(u)
    for x, y, width, length in ((.37, .49, .11, .26), (.61, .61, .17, .12), (.52, .26, .12, .09)):
        patches += np.exp(-((wavy_u - x) / width)**2 - ((wavy_v - y) / length)**2)
    amount = np.clip((patches - .18 + 1.8 * noise) * .88, 0, .85) * stain
    dried = shade[..., None] * np.array([.45, .16, .10])
    rgb = cotton * (1 - amount[..., None]) + dried * amount[..., None]
    rgba = np.concatenate((rgb, np.ones((*u.shape, 1))), axis=-1).astype(np.float32)
    image = bpy.data.images.new(name, width=size, height=size, alpha=False)
    image.pixels.foreach_set(rgba.ravel())
    image.pack()

    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .91
    texture = material.node_tree.nodes.new("ShaderNodeTexImage")
    texture.image = image
    material.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
    return material


def cloth_grid(name, rows, columns, point, material, length_repeats=1):
    vertices = [point(i / rows, j / columns) for i in range(rows + 1) for j in range(columns + 1)]
    faces = []
    for row in range(rows):
        for column in range(columns):
            corner = row * (columns + 1) + column
            faces.append((corner, corner + 1, corner + columns + 2, corner + columns + 1))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(material)
    uv = mesh.uv_layers.new(name="Gauze weave")
    for face in mesh.polygons:
        face.use_smooth = True
        for loop_index in face.loop_indices:
            row, column = divmod(mesh.loops[loop_index].vertex_index, columns + 1)
            uv.data[loop_index].uv = (column / columns, row / rows * length_repeats)
    thickness = obj.modifiers.new("Cloth edges", "SOLIDIFY")
    thickness.thickness = .00055
    return obj


def roll(name, position, axis, radius, width, material):
    center = Vector(position)
    axle = Vector(axis).normalized()
    across = axle.cross(Vector((0, 0, 1)))
    if across.length < .1:
        across = Vector((1, 0, 0))
    across.normalize()
    around = axle.cross(across)
    layers = 8

    def point(t, u):
        angle = tau * layers * t
        r = radius * (.26 + .74 * t) + .0005 * sin(5 * angle + u)
        edge = (u - .5) * (width + .0013 * sin(3 * angle))
        return center + axle * edge + r * (across * cos(angle) + around * sin(angle))

    cloth_grid(name, 336, 6, point, material, length_repeats=layers)


def drape(name, position, angle, width, length, height, material):
    x, y, z = position
    across = Vector((cos(angle), sin(angle), 0))
    forward = Vector((-sin(angle), cos(angle), 0))

    def point(t, u):
        edge = (u - .5) * (width + .002 * sin(t * 41) + .001 * sin(t * 81))
        trailing = length * t + .0015 * sin(u * 29) * t
        fold = .001 + height * (.5 + .5 * sin(4.5 * pi * t + u * 1.3)) * (.35 + .65 * sin(pi * t))
        return Vector((x, y, z + fold)) + across * edge + forward * trailing

    cloth_grid(name, 34, 15, point, material)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE))
    bag, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    bag.name = "Trauma kit bag"
    world_vertices = [bag.matrix_world @ vertex.co for vertex in bag.data.vertices]
    low = Vector(tuple(min(vertex[i] for vertex in world_vertices) for i in range(3)))
    high = Vector(tuple(max(vertex[i] for vertex in world_vertices) for i in range(3)))
    scale = .394 / (high.x - low.x)
    pivot = Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
    bag.scale *= scale
    bag.location = (bag.location - pivot) * scale + Vector((-.080, .044, 0))

    clean = gauze_material("Gauze cotton", .14)
    marked = gauze_material("Gauze drying stains", 1.0)
    roll("Gauze roll upright", (.159, .043, .048), (0, 0, 1), .030, .094, marked)
    roll("Gauze roll behind", (.213, .126, .027), (.42, .90, 0), .027, .067, clean)
    roll("Gauze roll unspooling", (.145, -.072, .034), (.67, .74, 0), .034, .084, marked)
    drape("Unspooled gauze", (.160, -.098, .001), 2.85, .073, .208, .017, marked)
    drape("Rear gauze tail", (.185, .046, .001), -1.32, .055, .061, .010, clean)
    drape("Folded gauze lower", (.038, -.300, .001), .26, .102, .084, .004, clean)
    drape("Folded gauze upper", (.012, -.307, .006), -.19, .092, .081, .006, marked)

    bpy.ops.export_scene.gltf(
        filepath=str(OUTPUT), export_format="GLB", export_animations=False, export_tangents=True,
    )


if __name__ == "__main__":
    build()
