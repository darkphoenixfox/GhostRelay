"""Fit the director's access card and project its two reference faces in Blender."""

from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector
import numpy as np


ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts/room_art"))
from orison import strokes
SOURCE = ROOT / "assets/source/items/access_card.glb"
REFERENCE = ROOT / "assets/source/items/access_card_reference.png"
OUTPUT = ROOT / "assets/models/items/lab_access_card.glb"

# Insets from the rounded corners, clockwise from the upper left.
FRONT = ((67, 298), (485, 184), (609, 465), (155, 598))
BACK = ((744, 298), (1163, 184), (1284, 465), (832, 598))


def project(corners, image_size):
    rows = []
    targets = []
    for (u, v), (x, y) in zip(((0, 0), (1, 0), (1, 1), (0, 1)), corners):
        x /= image_size[0]
        y = 1 - y / image_size[1]
        rows.extend(((u, v, 1, 0, 0, 0, -x * u, -x * v),
                     (0, 0, 0, u, v, 1, -y * u, -y * v)))
        targets.extend((x, y))
    a, b, c, d, e, f, g, h = np.linalg.solve(rows, targets)

    def uv(u, v):
        w = g * u + h * v + 1
        return (a * u + b * v + c) / w, (d * u + e * v + f) / w

    return uv


def badge(card):
    """Print the shared eye over the old R&D seal in unscaled card coordinates."""
    verts, faces = [], []
    def add(points, z):
        i = len(verts)
        verts.extend((x-.804, y+.155, z) for x,y in points)
        faces.append(tuple(range(i,len(verts))))

    add([(-.117,-.114),(.117,-.114),(.117,.114),(-.117,.114)], .036)
    for weight, points in strokes():
        path = np.array(points)*.221
        tangent = np.gradient(path, axis=0)
        offset = tangent[:,::-1]*(-1,1)*(.221*weight/2)/np.linalg.norm(tangent, axis=1)[:,None]
        left, right = path+offset, path-offset
        for i in range(len(path)-1):
            add([right[i],right[i+1],left[i+1],left[i]], .037)
    ring = [(.012*np.cos(a),.012*np.sin(a)) for a in np.linspace(0,2*np.pi,24,endpoint=False)]
    for i,point in enumerate(ring):
        add([(0,0),ring[i-1],point],.037)
    mesh = bpy.data.meshes.new("Orison foil")
    mesh.from_pydata(verts,[],faces)
    for name,color in [("Slate",(.029,.048,.061,1)),("Ivory",(.84,.86,.88,1))]:
        ink = bpy.data.materials.new(name)
        ink.diffuse_color = color
        ink.use_nodes = True
        ink.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = color
        mesh.materials.append(ink)
    for face in mesh.polygons:
        face.material_index = int(face.index != 0)
    foil = bpy.data.objects.new("Orison foil",mesh)
    bpy.context.scene.collection.objects.link(foil)
    foil.select_set(True)
    bpy.context.view_layer.objects.active = card
    bpy.ops.object.join()


def build(reference=REFERENCE, output=OUTPUT, label="Lab access card", flat_atlas=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE), merge_vertices=True)
    card, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    bpy.context.view_layer.objects.active = card
    card.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    reduction = card.modifiers.new("Pickup geometry", "DECIMATE")
    reduction.ratio = .025
    bpy.ops.object.modifier_apply(modifier=reduction.name)
    mesh = card.data

    image = bpy.data.images.load(str(reference))
    image.pack()
    front_uv = project(FRONT, image.size)
    back_uv = project(BACK, image.size)
    material = bpy.data.materials.new("Printed access card faces")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .45 if flat_atlas else .68
    if flat_atlas:
        shader.inputs["Coat Weight"].default_value = .22
        shader.inputs["Coat Roughness"].default_value = .38
    printed_uv = mesh.uv_layers.new(name="Reference face projection")
    coordinates = nodes.new("ShaderNodeUVMap")
    coordinates.uv_map = printed_uv.name
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = image
    texture.extension = "EXTEND"
    links.new(coordinates.outputs["UV"], texture.inputs["Vector"])
    links.new(texture.outputs["Color"], shader.inputs["Base Color"])
    mesh.materials.append(material)
    print_slot = len(mesh.materials) - 1

    for face in mesh.polygons:
        # The supplied strap and edges retain their original texture and UVs.
        center = face.center
        front = face.normal.z > .86 and abs(center.z - .0322) < .003
        back = face.normal.z < -.86 and abs(center.z + .0646) < .003
        if (not front and not back) or center.y > .45:
            continue
        face.material_index = print_slot
        for loop_index in face.loop_indices:
            point = mesh.vertices[mesh.loops[loop_index].vertex_index].co
            u = min(1, max(0, (point.x + .952) / 1.904))
            v = min(1, max(0, (.448 - point.y) / 1.333))
            if flat_atlas:
                # The two straightened faces fill the left and right halves.
                u_min, u_max = (.002, .498) if front else (.502, .998)
                printed_uv.data[loop_index].uv = (
                    u_min + (u_max - u_min) * (u if front else 1 - u),
                    .002 + .996 * (1 - v),
                )
            else:
                printed_uv.data[loop_index].uv = front_uv(u, v) if front else back_uv(1 - u, v)

    if not flat_atlas:
        badge(card)
    mesh = card.data
    low = Vector(tuple(min(vertex.co[i] for vertex in mesh.vertices) for i in range(3)))
    high = Vector(tuple(max(vertex.co[i] for vertex in mesh.vertices) for i in range(3)))
    floor = Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
    mesh.transform(Matrix.Scale(.09 / (high.x - low.x), 4) @ Matrix.Translation(-floor))
    card.name = label
    bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB",
                              use_selection=True, export_animations=False, export_tangents=True)


if __name__ == "__main__":
    options = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if options == ["orison"]:
        build(ROOT / "assets/source/items/orison_card_faces.png",
              ROOT / "assets/models/items/orison_card.glb",
              label="Orison Security Card", flat_atlas=True)
    elif not options:
        build()
    else:
        raise ValueError(f"Unknown card build options: {options}")
