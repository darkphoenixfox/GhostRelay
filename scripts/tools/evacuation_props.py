"""Blender --background --factory-startup --python scripts/tools/evacuation_props.py
Reusable, non-interactive dressing. Dimensions in metres, origin at floor level.
"""
import math
from pathlib import Path
import random

import bpy
from mathutils import Vector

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
cyan = material("Seal", "54dce3", .28)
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


def cross(x, y, z, scale):
    for a in [0, math.pi/2]:
        part((x,y,z), (scale,scale*.33,.002), white, a, 0)
        z += .0003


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

# Clamshell trauma pack left open. Foam insert, compresses, sealed ampoules.
part((0,0,.055),(.45,.295,.105),red,0,.022)
part((0,0,.109),(.425,.273,.022),rubber,0,.009)
part((0,.293,.03),(.45,.275,.052),red,0,.018)
part((0,.293,.062),(.412,.24,.014),white)
part((0,.293,.072),(.15,.15,.008),red)
cross(0,.293,.078,.115)
for x in [-.15,.15]:
    part((x,.15,.057),(.084,.03,.044),steel)
    part((x,-.15,.072),(.056,.015,.048),steel)
    part((x,-.157,.068),(.038,.009,.023),rubber)
for i in range(3):
    part((-.11,-.071+i*.072,.14),(.148,.058,.045),white,0,.009)
    part((-.11,-.071+i*.072,.164),(.048,.059,.006),red)
for i in range(4):
    x=.027+i*.046
    part((x,.0,.136),(.026,.162,.026),steel)
    part((x,.064,.14),(.032,.039,.032),cyan)
    part((x,-.022,.15),(.028,.055,.006),white)
for i in range(3):
    p=part((-.31+i*.014,-.03-i*.105,.031),(.03,.03,.124),white,.22*i, .002,True)
    p.rotation_euler.y=math.pi/2
stain(-.18,-.265,26)
save("trauma_pack")

# Broken cold-chain carrier. Several sample tubes escaped their foam sockets.
part((0,0,.066),(.394,.245,.13),blue,0,.016)
part((0,0,.137),(.36,.222,.015),steel)
for i in range(6):
    for j in range(3):
        x,y=-.147+i*.059,-.065+j*.065
        part((x,y,.146),(.024,.024,.004),rubber,0,0,True)
        if (i+j*3)%5 in [1,2]:
            part((x,y,.163),(.019,.019,.037),white,0,.002,True)
            part((x,y,.19),(.021,.021,.022),amber,0,.002,True)
for i in range(5):
    ang=rng.uniform(-1.6,1.3)
    v=Vector((.034+i*.11,-.25+rng.uniform(-.08,.04),.021))
    for offset, length, mat in [(0,.106,blood),(.06,.018,amber),(-.01,.036,white)]:
        r=.018 if mat==blood else .021
        p=part(v+Vector((math.cos(ang),math.sin(ang),0))*offset,(r,r,length),mat,ang,.001,True)
        p.rotation_euler.y=math.pi/2
part((0,-.125,.074),(.29,.006,.056),amber)
for i in range(11):
    part((-.122+i*.024,-.13,.074),(.013,.005,.054),rubber).rotation_euler.y=.38
stain(-.045,-.31,20)
save("specimen_carrier")
