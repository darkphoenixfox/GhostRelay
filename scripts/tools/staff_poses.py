"""Bake two inert poses from the existing staff enemy. Run from repository root in background Blender."""

import bpy
from mathutils import Vector, Matrix
from math import radians
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(
    filepath=str(
        Path("assets/models/characters/clinical_staff/clinical_staff.glb").resolve()
    )
)
rig = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
rig.animation_data_clear()
for bone in rig.pose.bones:
    bone.matrix_basis = Matrix.Identity(4)
bpy.context.view_layer.update()


def get(name):
    return rig.pose.bones["mixamorig:" + name]


def pos(name):
    return rig.matrix_world @ get(name).head


def turn(name, axis, degrees):
    b = get(name)
    r = Matrix.Rotation(radians(degrees), 3, axis)
    world = rig.matrix_world @ b.matrix
    b.matrix = rig.matrix_world.inverted() @ (
        Matrix.Translation(world.translation) @ (r @ world.to_3x3()).to_4x4()
    )
    bpy.context.view_layer.update()


def aim(name, target, delta):
    current = pos(target) - pos(name)
    rot = current.rotation_difference(Vector(delta))
    axis, ang = rot.to_axis_angle()
    turn(name, axis, ang * 180 / 3.141592653589793)


def bake(seated):
    for b in rig.pose.bones:
        b.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    if seated:
        turn("Spine", "X", -13)
        turn("Spine1", "X", 10)
        turn("Spine2", "X", 11)
        turn("Spine2", "Y", 10)
        turn("Neck", "X", 43)
        turn("Head", "Y", 28)
    else:
        turn("Hips", "X", 60)
        turn("Spine", "X", 14)
        turn("Spine1", "X", 13)
        turn("Spine2", "X", 15)
        turn("Head", "Z", 6)
        turn("Neck", "Y", -51)
        turn("Head", "Y", -20)
    for side, d in [("Left", 1), ("Right", -1)]:

        def limb(a, b, vec):
            aim(side + a, side + b, vec)

        if seated:
            limb("UpLeg", "Leg", (d * 0.125, -0.405, 0.18 if d > 0 else 0.015))
            limb("Leg", "Foot", (d * 0.048, -0.35, -0.24 if d > 0 else -0.066))
            limb("Foot", "ToeBase", (d * 0.078, -0.064, 0.133))
            limb("Arm", "ForeArm", (d * 0.097, -0.055, -0.26))
            limb("ForeArm", "Hand", (d * 0.048, -0.177, -0.191))
            turn(side + "Hand", "X", 34)
        else:
            limb("UpLeg", "Leg", (d * 0.074, -0.134, -0.43))
            limb("Leg", "Foot", (d * 0.057, 0.414 if d > 0 else 0.359, -0.28))
            limb("Foot", "ToeBase", (d * 0.04, -0.136, -0.098))
            limb("Arm", "ForeArm", (d * 0.215, -0.129 if d > 0 else 0.081, -0.035))
            limb("ForeArm", "Hand", (-d * 0.085, -0.244, -0.047))
            limb("Hand", "HandIndex1", (-d * 0.055, -0.091, -0.019))
    obj = next(o for o in rig.children_recursive if o.type == "MESH")
    graph = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(graph), depsgraph=graph)
    mesh.transform(obj.matrix_world)
    origin = pos("Hips")
    shift = Vector((-origin.x, -origin.y, -min(v.co.z for v in mesh.vertices)))
    mesh.transform(Matrix.Translation(shift))
    if seated:
        for v in mesh.vertices:
            if v.co.y < -0.31:
                v.co.z = max(0, v.co.z - 0.081 * min(1, (-v.co.y - 0.31) * 3))
            v.co.z = max(0, v.co.z - 0.067)
    else:
        # Conform soft contact areas on forearms and face to a 750 mm worktop.
        for v in mesh.vertices:
            if v.co.y < -0.255 and v.co.z > 0.67:
                v.co.z = max(0.751, v.co.z - min(0.046, (-v.co.y - 0.255) * 0.2))
    name = "staff_seated" if seated else "staff_slumped"
    out = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(out)
    # Bind the already conformed vertices, so an untouched body keeps the
    # exact original silhouette. Flat bones are driven by world-space joints.
    def local(point):
        p = point + shift
        if seated:
            if p.y < -0.31:
                p.z -= 0.081 * min(1, (-p.y - 0.31) * 3)
            p.z -= 0.067
        elif p.y < -0.255 and p.z > 0.67:
            p.z = max(0.751, p.z - min(0.046, (-p.y - 0.255) * 0.2))
        return p

    joints = {"Hips": local(pos("Hips")), "Neck": local(pos("Neck"))}
    joints["Head"] = local(pos("Head") + (pos("Head") - pos("Neck")) * 0.78)
    for side in ("Left", "Right"):
        for suffix in ("Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase"):
            key = side + suffix
            joints[key] = local(pos(key))
    # Keep fingertips, skull and toes weighted to the last moving segment.
    weights = []
    for group in obj.vertex_groups:
        key = group.name.split(":")[-1]
        if "Hand" in key:
            key = key.split("Hand")[0] + "ForeArm"
        elif "Toe" in key:
            key = key.split("Toe")[0] + "Foot"
        elif key in ("Head", "HeadTop_End"):
            key = "Neck"
        weights.append(key if key in joints else "Hips")
    assert len(mesh.vertices) == len(obj.data.vertices)
    groups = {key: out.vertex_groups.new(name=key) for key in joints}
    for v in obj.data.vertices:
        merged = {}
        for w in v.groups:
            key = weights[w.group]
            merged[key] = merged.get(key, 0) + w.weight
        for key, group in groups.items():
            group.remove([v.index])
        for key, weight in merged.items():
            groups[key].add([v.index], weight, "REPLACE")

    arm = bpy.data.armatures.new("Inert")
    puppet = bpy.data.objects.new("Fallen", arm)
    bpy.context.collection.objects.link(puppet)
    bpy.context.view_layer.objects.active = puppet
    bpy.ops.object.mode_set(mode="EDIT")
    for key, point in joints.items():
        bone = arm.edit_bones.new(key)
        bone.head = point
        bone.tail = point + Vector((0, 0, 0.055))
    bpy.ops.object.mode_set(mode="OBJECT")
    out.parent = puppet
    out.modifiers.new("Skin", "ARMATURE").object = puppet
    bpy.ops.object.select_all(action="DESELECT")
    puppet.select_set(True)
    out.select_set(True)
    bpy.context.view_layer.objects.active = out
    bpy.ops.export_scene.gltf(
        filepath=str(Path("assets/models/props/" + name + ".glb").resolve()),
        use_selection=True,
        export_animations=False,
        export_skins=True,
        export_def_bones=False,
    )
    bpy.data.objects.remove(out, do_unlink=True)
    bpy.data.objects.remove(puppet, do_unlink=True)


bake(True)
bake(False)
