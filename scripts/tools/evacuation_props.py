"""Blender --background --factory-startup --python scripts/tools/evacuation_props.py
Reusable, non-interactive dressing. Dimensions in metres, origin at floor level.
"""
import math
from pathlib import Path
import random

import bpy

DEST = Path(__file__).resolve().parents[2] / "assets/models/props"
rng = random.Random(147)
bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, hex_colour, metal=0.0, rough=0.55):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    rgb = [(v / 255.0) ** 2.2 for v in bytes.fromhex(hex_colour)]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    return m


steel = material("Nickel", "9ea8ae", .68, .28)
rubber = material("Gaskets", "191d23")
blue = material("Case", "235064", .15)
white = material("Card", "e1dbbe")
red = material("Rescue", "bc3928")
blood = material("Dried", "560d10", .05, .32)
amber = material("Transit", "eca333")
parts = []


def part(loc, size, mat, angle=0, radius=.002, tube=False):
    if tube:
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=size[0], depth=size[2])
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    ob = bpy.context.object
    if not tube:
        ob.dimensions = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    ob.data.materials.append(mat)
    if radius:
        mod = ob.modifiers.new("Edge", 'BEVEL')
        mod.width, mod.segments = radius, 2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    ob.location = loc
    ob.rotation_euler.z = angle
    parts.append(ob)
    return ob


def save(name):
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.context.object.name = name
    bpy.ops.export_scene.gltf(filepath=str(DEST / (name + ".glb")), export_format="GLB",
                              export_animations=False, export_yup=True)
    bpy.ops.object.delete()
    parts.clear()


def paperwork(x, y, a, height):
    def layer(dx, dy, z, w, h, mat):
        c, s = math.cos(a), math.sin(a)
        part((x+c*dx-s*dy, y+s*dx+c*dy, height+z), (w, h, .0006), mat, a, 0)
    layer(0, 0, 0, .185, .253, white)
    layer(0, .091, .0008, .152, .023, blue)
    layer(-.05, .091, .0016, .035, .013, amber)
    for i in range(9):
        layer(-.022, .059-i*.014, .0009, .103, .0022, rubber)
        if i < 6:
            layer(.056, .059-i*.014, .001, .026, .004, red)
    for i in range(14):
        layer(-.071+i*.005, -.092, .0009, rng.uniform(.001,.004), .021, rubber)


def stain(x, y, n):
    for i in range(n):
        t = i/n
        size = .003 + .037*(1-t)**2
        p = part((x+t*.47, y+rng.uniform(-.082,.082), .0015+i*.00007),
                 (size, size, .0004), blood, t*.5, 0, True)
        p.scale.x = 2.6-t


# A discarded radio on a striped dispatch clipboard and a trail of unsigned forms.
part((0,0,.013),(.26,.35,.023),blue,.0,.009)
paperwork(0,-.013,0,.026)
part((0,.135,.034),(.13,.04,.019),steel)
part((0,.135,.046),(.094,.014,.006),rubber)
paperwork(-.25,.04,.32,.003)
paperwork(-.41,-.09,-.43,.006)
paperwork(.285,-.13,-.29,.003)
part((.18,.075,.037),(.093,.18,.072),rubber,0,.009)
part((.18,.116,.075),(.069,.048,.005),steel)
part((.18,.116,.079),(.061,.039,.005),cyan)
for i in range(6):
    part((.18,.017+i*.011,.075),(.064,.004,.004),steel)
part((.155,.19,.04),(.028,.052,.027),steel)
part((.155,.28,.04),(.012,.17,.012),rubber)
part((.205,.18,.04),(.018,.035,.021),amber)
stain(-.14,-.27,18)
save("dispatch_board")
