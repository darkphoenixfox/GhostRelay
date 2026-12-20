"""Blender --background --factory-startup --python scripts/tools/security_desks.py"""
from pathlib import Path
import bpy
from math import pi

OUT = Path(__file__).resolve().parents[2] / "assets/models/props"


atlas = bpy.data.images.load(str(OUT.parents[1] / "source/props/security_atlas.png"))
regions = {}


def texture(mat, u, v, lit=False):
    regions[mat] = (u, v)
    tree = mat.node_tree
    tex = tree.nodes.new("ShaderNodeTexImage")
    tex.image = atlas
    shader = tree.nodes.get("Principled BSDF")
    tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    if lit:
        tree.links.new(tex.outputs["Color"], shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = 1.4


def unwrap(mesh, mat):
    # Project each face independently before beveling. Keep a mip margin
    # inside each quadrant and keep page tops away from the seated operator.
    u, v = regions[mat]
    uv = mesh.uv_layers.active.data
    for face in mesh.polygons:
        nx, ny, nz = face.normal
        for loop in face.loop_indices:
            x, y, z = mesh.vertices[mesh.loops[loop].vertex_index].co
            if nz:
                a, b = x, y
            elif ny:
                a, b = -ny*x, z
            else:
                a, b = nx*y, z
            uv[loop].uv = (u + .25 + .476*a, v + .25 + .476*b)


def finish(name, rgb, metal=.15, rough=.42, glow=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    inputs = m.node_tree.nodes.get("Principled BSDF").inputs
    inputs["Base Color"].default_value = (*rgb, 1)
    inputs["Roughness"].default_value = rough
    inputs["Metallic"].default_value = metal
    if glow:
        inputs["Emission Color"].default_value = (*rgb, 1)
        inputs["Emission Strength"].default_value = 1.8
    return m


steel = finish("Brushed steel", (.22, .25, .26), .78, .32)
enamel = finish("Slate enamel", (.11, .16, .175), .37)
rim = finish("Aluminium", (.43, .47, .48), .65)
rubber = finish("Rubber", (.014, .02, .026), 0, .78)
black = finish("Graphite", (.035, .045, .06), .42)
paper = finish("Paper", (.66, .61, .49), 0, .91)
amber = finish("Archive ochre", (.53, .21, .046))
cyan = finish("Telemetry", (.035, .69, .86), glow=True)
glass = finish("LCD", (.004, .052, .085), .28, .18)
ivory = finish("Aged ceramic", (.5, .47, .4), .36)
form = finish("Booking sheet", (.8, .75, .7), 0, .85)
texture(enamel, 0, .5)
texture(ivory, .5, .5)
texture(form, 0, 0)
texture(glass, .5, 0, True)


def bolt(x, y, z, radius=.012, depth=.009):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radius, depth=depth,
        rotation=(pi/2, 0, 0), location=(x,y,z))
    bpy.context.object.data.materials.append(rim)
    part(rubber, x, y-depth*.5-.001, z, radius*1.35, .002, .003, 0)


def part(mat, x, y, z, w, d, h, bevel=.004, yaw=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z))
    obj = bpy.context.object
    if mat in regions:
        unwrap(obj.data, mat)
    obj.dimensions = w, d, h
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler.z = yaw
    obj.data.materials.append(mat)
    if bevel:
        mod = obj.modifiers.new("Edge", 'BEVEL')
        mod.width = min(bevel, min(w, d, h) * .32)
        mod.segments = 2
        mod.harden_normals = True


def build(dispatch):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    # Operator sits on the -Y side. Offset pedestal leaves a full knee bay.
    part(steel, 0, 0, .738, 1.56, .76, .055, .016)
    part(enamel, 0, 0, .771, 1.53, .735, .012)
    for side in (-1, 1):
        for end in (-1, 1):
            part(rim, side*.736, end*.34, .779, .016, .016, .004)
            part(black, side*.736, end*.34, .782, .011, .003, .002)
    part(black, 0, .293, .51, 1.37, .075, .38)
    part(ivory, 0, .337, .512, 1.32, .018, .327)
    part(steel, 0, .352, .66, 1.34, .018, .024)
    for x in [-.67, .67]:
        for y in [-.29, .29]:
            part(rubber, x, y, .025, .102, .103, .05)
            part(steel, x, y, .38, .072, .077, .68)
        part(black, x, 0, .08, .08, .68, .067)
    part(black, -.507, -.018, .402, .405, .662, .623)
    for i in range(3):
        z = .202 + i * .201
        part(ivory, -.507, -.35, z, .393, .035, .19)
        part(rubber, -.507, -.37, z+.032, .183, .012, .04)
        part(rim, -.507, -.38, z+.042, .17, .013, .013)
        part(steel, -.61, -.371, z-.034, .119, .006, .038)
        part(paper, -.61, -.376, z-.034, .108, .004, .027)
        bolt(-.381, -.376, z-.033, .018)
        for side in (-1, 1):
            bolt(-.507+side*.104, -.376, z+.032, .008)
        for j in range(8):
            part(rubber, -.651+j*.008, -.379, z-.034, .003, .002, .018, 0)
    for side in (-1, 1):
        for j in range(7):
            part(steel, -.507+side*.204, -.02, .189+j*.025, .006, .411, .012)
    part(black, -.22, .351, .48, .64, .014, .19)
    part(steel, .476, .351, .487, .179, .018, .078)
    for j in range(3):
        part(rubber, .42+j*.055, .363, .488, .034, .009, .039)
    for i in range(12):
        part(steel, -.50+i*.041, .36, .48, .016, .01, .13)
    for x in [-.61, .61]:
        for z in [.393, .624]:
            bolt(x, .352, z)
    for i in range(3):
        part(cyan, .49+i*.045, .349, .567, .027, .01, .012)
    # Paperwork, ID slips and a pen.
    for i in range(4):
        part(form if i == 3 else amber if not i else paper, -.49, -.09+i*.009, .781+i*.005,
             .242, .31, .005, yaw=-.16+i*.034)
    part(black, -.306, -.112, .785, .012, .175, .012, yaw=-.28)
    if dispatch:
        part(black, .1, .187, .795, .39, .21, .036)
        part(steel, .1, .208, .911, .08, .059, .24)
        part(black, .1, .18, 1.091, .65, .056, .367, .012)
        part(glass, .1, .15, 1.092, .61, .009, .326)
        part(steel, .1, .148, .919, .626, .008, .015)
        part(cyan, .385, .142, .919, .017, .005, .006)
        part(steel, .1, .217, 1.1, .323, .026, .174)
        for x in [-.034, .234]:
            for z in [1.035, 1.161]:
                bolt(x, .232, z, .006)
        part(rubber, .44, -.16, .779, .185, .231, .004, yaw=-.13)
        for i in range(10):
            part(black, -.005+i*.023, .233, 1.119, .012, .006, .08)
        part(black, .1, -.175, .795, .46, .153, .03)
        for i in range(5):
            for j in range(15):
                part(steel, -.1+j*.028, -.232+i*.028, .814, .024, .023, .009, .001)
        part(black, .44, -.162, .797, .068, .111, .041, .019)
        wire = bpy.data.curves.new("Mouse cable", "CURVE")
        wire.dimensions = '3D'
        wire.bevel_depth = .0035
        path = wire.splines.new('BEZIER')
        path.bezier_points.add(3)
        for point, co in zip(path.bezier_points, [(.44,-.13,.794), (.49,.087,.781),
                                                  (.395,.281,.781), (.23,.247,.789)]):
            point.co = co
            point.handle_left_type = point.handle_right_type = 'AUTO'
        cable = bpy.data.objects.new("Cable", wire)
        bpy.context.collection.objects.link(cable)
        wire.materials.append(rubber)
    else:
        # Evidence trays and a docked radio on the booking desk.
        for i in range(3):
            z = .79+i*.065
            part(steel, .53, .11, z, .34, .39, .013)
            for side in [-1, 1]:
                part(black, .53+side*.164, .11, z+.031, .012, .39, .057)
            part(paper if i else amber, .52, .085, z+.02, .26, .32, .023)
        part(rubber, -.56, .22, .81, .21, .154, .06)
        part(black, -.56, .22, .91, .104, .076, .177)
        part(cyan, -.56, .181, .95, .069, .004, .032)
        for i in range(5):
            part(steel, -.56, .181, .867+i*.009, .078, .006, .003, 0)
        for i in range(3):
            part(amber if i == 2 else rim, -.583+.022*i, .179, .921, .014, .007, .01)
        part(rubber, -.59, .22, 1.06, .012, .012, .147)
        for i in range(3):
            part(amber, .58, -.079, .812+i*.065, .109, .039, .015)
            part(rubber, .58, -.087, .821+i*.065, .082, .004, .004)
        part(black, .017, -.076, .788, .39, .49, .02)
        part(form, .017, -.076, .801, .28, .36, .006)
        part(steel, .017, .096, .81, .14, .04, .015)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = "dispatch_desk" if dispatch else "booking_desk"
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.export_scene.gltf(filepath=str(OUT / (obj.name + ".glb")), export_format='GLB')


build(True)
build(False)
