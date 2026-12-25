"""Build the scripted Containment Officer with bone-parented equipment.

Run Blender in background mode with this file and the officer's build.json
after --, as for build_enemy.py.
"""

from pathlib import Path
from array import array
import sys

import bpy
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_enemy import main, short


SOURCE = Path(__file__).resolve().parents[2] / "assets/source/characters/containment_officer"


def pack_color(node, name):
    source = node.image
    width, height = source.size
    image = bpy.data.images.new(name, width, height, alpha=False)
    image.colorspace_settings.name = source.colorspace_settings.name
    pixels = array("f", [0.0]) * (width * height * 4)
    source.pixels.foreach_get(pixels)
    image.pixels.foreach_set(pixels)
    image.file_format = "PNG"
    image.pack()
    node.image = image


def prepare_materials(obj, limit, albedo=None):
    for material in obj.data.materials:
        for node in material.node_tree.nodes:
            if node.type == "NORMAL_MAP" and obj.name not in ("Riot shield", "Baton"):
                node.inputs["Strength"].default_value = 0.72
            if node.type != "TEX_IMAGE" or not node.image:
                continue
            base_color = any(link.to_socket.name == "Base Color" for link in node.outputs["Color"].links)
            if base_color and albedo is not None:
                node.image = albedo
                continue
            image = node.image
            size = max(image.size)
            if size > limit:
                image.scale(*(round(dimension * limit / size) for dimension in image.size))
                image.pack()
            if base_color:
                # Normalize the donor color encoding for Godot's JPEG importer.
                pack_color(node, obj.name + " color")


def baton_mount(hand_frame):
    # The right-hand bone starts at the wrist. Position the wrapped grip
    # at the curled fingers, with the offset guard outside the knuckles.
    grip = Vector((.014, .16, .018))
    shaft = Vector((.48, .08, -.874)).normalized()
    guard = Vector((-.20, .97, -.10))
    across = -(guard - shaft * guard.dot(shaft)).normalized()
    rotation = Matrix((across, shaft.cross(across), shaft)).transposed()
    return hand_frame @ Matrix.Translation(grip) @ rotation.to_4x4()


def aim_shield_arm(arm, wrist_rotation, directions, frame, weight):
    shoulder, elbow, hand = arm
    for bone, child, direction in zip((shoulder, elbow), (elbow, hand), directions):
        toward = (child.head - bone.head).normalized()
        turn = toward.rotation_difference(Vector(direction).normalized())
        original = bone.matrix.to_quaternion()
        aimed = original.slerp(turn @ original, weight)
        bone.matrix = Matrix.Translation(bone.head) @ aimed.to_matrix().to_4x4()
        bone.keyframe_insert("rotation_quaternion", frame=frame)
        bpy.context.view_layer.update()
    aimed = hand.matrix.to_quaternion().slerp(wrist_rotation, weight)
    hand.matrix = Matrix.Translation(hand.head) @ aimed.to_matrix().to_4x4()
    hand.keyframe_insert("rotation_quaternion", frame=frame)


def pose_shield_clips(body, actions, shield, bones):
    scene = bpy.context.scene
    animation = body.animation_data
    arm = tuple(bones[joint] for joint in ("LeftArm", "LeftForeArm", "LeftHand"))
    hand_frame = body.matrix_world @ arm[-1].matrix
    shield_in_hand = (hand_frame.inverted() @ shield.matrix_world).to_quaternion()
    for action in actions:
        recoil = action.name == "shield_recoil"
        if not recoil and action.name not in ("idle", "walk", "run", "baton_strike", "shield_kick", "hit"):
            continue
        animation.action = action
        first, last = map(round, action.frame_range)
        # Recoil throws the shield out. Carry poses hang it close to his side.
        directions = ((.65, .18, -.71), (.93, .17, -.22)) if recoil else ((.39, .09, -.92), (.77, -.44, -.46))
        angle = (0, .24, .93) if recoil else (.12, .10, 1.43)
        wrist_rotation = Euler(angle).to_quaternion() @ shield_in_hand.inverted()
        envelope = [(0, .35), (2, .79), (4, 1.0), (8, 1.0), (17, .97)] if recoil else [(first, 1.0), (last + 1, 1.0)]
        for (start, low), (end, high) in zip(envelope, envelope[1:]):
            for frame in range(start, end):
                scene.frame_set(frame)
                weight = low + (high - low) * (frame - start) / (end - start)
                aim_shield_arm(arm, wrist_rotation, directions, frame, weight)


def equipment(body, actions):
    albedo = bpy.data.images.load(str(SOURCE / "zombie_albedo.png"))
    albedo.name = "Mesh_0 color"
    albedo.pack()
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            prepare_materials(obj, 2048, albedo)
    scene = bpy.context.scene
    animation = body.animation_data
    animation.use_nla = False
    animation.action = next(action for action in actions if action.name == "idle")
    scene.frame_set(0)
    bpy.context.view_layer.update()
    hands = {short(bone.name): bone for bone in body.pose.bones}
    mounts = (
        ("shield", "Riot shield", "LeftHand", (0.105, 0.099, -0.088), 0.57, (0.08, -0.02, -0.14)),
        ("baton", "Baton", "RightHand", (0.012, 0, -0.56), 0.34, None),
    )
    props = []
    for filename, name, joint, pivot, scale, tilt in mounts:
        bpy.ops.object.select_all(action="DESELECT")
        bpy.ops.import_scene.gltf(filepath=str(SOURCE / (filename + ".glb")))
        prop, = [obj for obj in bpy.context.selected_objects if obj.type == "MESH"]
        prop.name = name
        hand = hands[joint]
        if joint == "RightHand":
            mount = baton_mount(body.matrix_world @ hand.matrix)
        else:
            palm = (hand.tail - hand.head).normalized() * 0.045
            center = body.matrix_world @ (hand.head + palm)
            mount = Matrix.Translation(center) @ Euler(tilt).to_matrix().to_4x4()
        prop.parent = body
        prop.parent_type = "BONE"
        prop.parent_bone = hand.name
        bpy.context.view_layer.update()
        prop.matrix_world = mount @ Matrix.Scale(scale, 4) @ Matrix.Translation(-Vector(pivot))
        prepare_materials(prop, 1024)
        props.append(prop)
        print(f"OFFICER {name} to {hand.name} at {tuple(round(v, 3) for v in mount.translation)}")
    pose_shield_clips(body, actions, props[0], hands)
    animation.action = None
    animation.use_nla = True
    for bone in body.pose.bones:
        bone.matrix_basis.identity()
    bpy.context.view_layer.update()
    return props


if __name__ == "__main__":
    main(equipment)
