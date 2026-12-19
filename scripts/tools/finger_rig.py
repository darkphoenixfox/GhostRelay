"""Blender finger rig for the 1.7 m armored kunoichi (D-370)."""
import bpy
from mathutils import Vector

# Wrist-local joint centres in mm, mirrored across local X for the left glove.
# The old Index chain stays as an attachment reference for the gun and magazine.
DIGITS = {
    "Pointer": [(27,106,-3), (29,136,6), (29,157,21), (27,175,35)],
    "Middle": [(4,106,-4), (5,138,7), (4,161,23), (1,180,40)],
    "Ring": [(-17,103,-2), (-18,131,9), (-20,150,23), (-22,166,39)],
    "Pinky": [(-35,98,1), (-39,121,11), (-43,138,24), (-46,151,37)],
}


def rig(arm, body):
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    for side, sign in (("Right", 1), ("Left", -1)):
        hand = "mixamorig:" + side + "Hand"
        rest = arm.data.bones[hand].matrix_local.copy()
        local = rest.inverted() @ arm.matrix_world.inverted() @ body.matrix_world
        bpy.ops.object.mode_set(mode="EDIT")
        bones = arm.data.edit_bones
        for digit, points in DIGITS.items():
            parent = bones[hand]
            for i, (start, end) in enumerate(zip(points, points[1:]), 1):
                bone = bones.new(hand + digit + str(i))
                bone.parent = parent
                bone.use_connect = i > 1
                bone.head, bone.tail = [rest @ (Vector((sign*x,y,z)) * .001) for x,y,z in (start,end)]
                bone.align_roll(rest.to_3x3() @ Vector((0,0,1)))
                parent = bone
        bpy.ops.object.mode_set(mode="OBJECT")
        groups = body.vertex_groups
        chains = {d: [groups[hand]] + [groups.new(name=hand+d+str(i)) for i in range(1,4)] for d in DIGITS}
        counts = dict.fromkeys(DIGITS, 0)
        for v in body.data.vertices:
            x,y,z = (local @ v.co) * 1000
            x *= sign
            if y < 82 or y > 190 or abs(x) > 60 or abs(z) > 65:
                continue
            if not any(groups[g.group].name.startswith(hand) for g in v.groups):
                continue
            if x > 24 and z > 22 and y < 132:  # thumb
                continue
            if z < -15 and y < 112:  # rigid knuckle plate
                continue
            digit = "Pointer" if x > 16 else "Middle" if x > -7 else "Ring" if x > -29 else "Pinky"
            chain = chains[digit]
            # Blend across each knuckle, keeping duplicate UV seam vertices identical.
            weights = [1.0]
            for j, (_, centre, _) in enumerate(DIGITS[digit][:3]):
                radius = (15, 10, 8)[j]
                t = min(1., max(0., .5 + (y-centre)/(2*radius)))
                weights[-1] -= t
                weights.append(t)
            for index in [g.group for g in v.groups]:
                groups[index].remove([v.index])
            for group, w in zip(chain, weights):
                if w > 0:
                    group.add([v.index], w, "REPLACE")
            counts[digit] += 1
        print(hand, counts)
        assert min(counts.values()) > 60, counts
