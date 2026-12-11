"""Keys the fighters' moves on the shared Mixamo skeleton (D-015) and exports
them for every body made by split_parts.py.

    blender --background --python scripts/tools/make_anims.py -- <full.gltf> <out.glb> [sheet_dir]

Moves are text: poses (bone rotations) and keys (tick, pose). The scene runs at
60 fps, so a key's frame is a sim tick: a move can land exactly where the sim
says it hits (game/sim/sim.gd ATTACKS).

A pose gives each bone (fwd, side, twist) in degrees, turned about the
armature's own axes as if its parent were at rest:
  fwd   about the body's left-right axis: a hanging limb swings forward (+),
        an upright bone (spine, head) leans back (+)
  side  about the front-back axis: toward the body's left (+)
  twist about the vertical axis: turns toward the body's left (+)
"loc" moves the hips (x left, y back, z up), in metres.
The body faces -y in Blender (+z in glTF and Godot).

With sheet_dir, renders a contact sheet of every move for review.
"""
import bpy, sys, os, math
from mathutils import Matrix, Vector, Quaternion

FPS = 60

GUARD = {
    "loc": (0, 0.0, -0.07),
    "Hips": (0, 0, 22), "Spine": (0, 0, -6), "Spine1": (-6, 0, -8), "Spine2": (-4, 0, -4),
    "Neck": (-4, 0, -2), "Head": (-6, 0, -8),
    "LeftArm": (38, -22, 0), "LeftForeArm": (112, 0, 10), "LeftHand": (0, 0, 0),
    "RightArm": (24, 26, 0), "RightForeArm": (124, 0, -10),
    "LeftUpLeg": (20, 6, 0), "LeftLeg": (-24, 0, 0), "LeftFoot": (6, 0, 0),
    "RightUpLeg": (-14, -8, 0), "RightLeg": (-18, 0, 0), "RightFoot": (10, 0, 0),
}

POSES = {
    "guard": GUARD,
    "guard_b": {"from": "guard", "loc": (0, 0.01, -0.1), "Spine1": (-9, 0, -8), "LeftArm": (34, -22, 0),
                "RightArm": (22, 26, 0), "LeftUpLeg": (23, 6, 0), "LeftLeg": (-30, 0, 0), "RightLeg": (-24, 0, 0)},
    # The walk: four poses round a stride, arms kept up.
    "walk_a": {"from": "guard", "loc": (0, 0, -0.06), "Hips": (0, 0, 14), "LeftUpLeg": (30, 4, 0), "LeftLeg": (-8, 0, 0),
               "LeftFoot": (-12, 0, 0), "RightUpLeg": (-24, -4, 0), "RightLeg": (-28, 0, 0), "RightFoot": (24, 0, 0),
               "LeftArm": (30, -22, 0), "RightArm": (34, 26, 0)},
    "walk_p1": {"from": "guard", "loc": (0, 0, -0.02), "Hips": (0, 0, 16), "LeftUpLeg": (-4, 4, 0), "LeftLeg": (-6, 0, 0),
                "RightUpLeg": (22, -4, 0), "RightLeg": (-62, 0, 0), "RightFoot": (14, 0, 0)},
    "walk_b": {"from": "guard", "loc": (0, 0, -0.06), "Hips": (0, 0, 26), "RightUpLeg": (30, -4, 0), "RightLeg": (-8, 0, 0),
               "RightFoot": (-12, 0, 0), "LeftUpLeg": (-24, 4, 0), "LeftLeg": (-28, 0, 0), "LeftFoot": (24, 0, 0),
               "LeftArm": (44, -22, 0), "RightArm": (18, 26, 0)},
    "walk_p2": {"from": "guard", "loc": (0, 0, -0.02), "Hips": (0, 0, 22), "RightUpLeg": (-4, -4, 0), "RightLeg": (-6, 0, 0),
                "LeftUpLeg": (22, 4, 0), "LeftLeg": (-62, 0, 0), "LeftFoot": (14, 0, 0)},
    # The chain: a lead-hand jab, a rear-hand cross, a rear hook.
    "jab1": {"from": "guard", "loc": (0, -0.05, -0.08), "Hips": (0, 0, 30), "Spine1": (-10, 0, -22), "Spine2": (-6, 0, -10),
             "Head": (-6, 0, 18), "LeftArm": (88, -14, 0), "LeftForeArm": (6, 0, 0)},
    "jab2": {"from": "guard", "loc": (0, -0.1, -0.1), "Hips": (0, 0, 6), "Spine1": (-14, 0, 26), "Spine2": (-8, 0, 12),
             "Head": (-6, 0, -24), "RightArm": (90, 14, 0), "RightForeArm": (6, 0, 0),
             "LeftArm": (30, -22, 0), "RightUpLeg": (-22, -8, 22), "RightFoot": (24, 0, 0)},
    "hook_wind": {"from": "guard", "loc": (0, 0.04, -0.14), "Hips": (0, 0, 34), "Spine1": (-4, 0, -30), "Spine2": (0, 0, -10),
                  "Head": (-8, 0, 20), "RightArm": (30, -60, 0), "RightForeArm": (100, 0, 0),
                  "LeftUpLeg": (26, 6, 0), "LeftLeg": (-40, 0, 0), "RightLeg": (-30, 0, 0)},
    "hook": {"from": "guard", "loc": (0, -0.12, -0.08), "Hips": (0, 0, -10), "Spine1": (-16, 0, 40), "Spine2": (-8, 0, 16),
             "Head": (-8, 0, -30), "RightArm": (84, -58, 30), "RightForeArm": (70, 0, 0),
             "LeftArm": (20, -26, 0), "RightUpLeg": (-26, -8, 34), "RightLeg": (-10, 0, 0), "RightFoot": (30, 0, 0)},
    # Air.
    "jump": {"from": "guard", "loc": (0, 0, 0.0), "LeftUpLeg": (70, 6, 0), "LeftLeg": (-110, 0, 0),
             "RightUpLeg": (40, -6, 0), "RightLeg": (-96, 0, 0), "LeftArm": (60, -10, 0), "RightArm": (40, 20, 0)},
    "kick": {"from": "guard", "loc": (0, 0, 0.05), "Hips": (14, 0, 30), "Spine": (10, 0, 0), "Spine1": (6, 0, -10),
             "RightUpLeg": (92, -6, 0), "RightLeg": (-4, 0, 0), "RightFoot": (-30, 0, 0),
             "LeftUpLeg": (24, 8, 0), "LeftLeg": (-112, 0, 0),
             "LeftArm": (-30, 30, 0), "LeftForeArm": (40, 0, 0), "RightArm": (40, 30, 0)},
    # The special: crouch, then arms out for the spin (the game turns the body).
    "special_wind": {"from": "guard", "loc": (0, 0, -0.26), "Spine1": (-20, 0, 0), "LeftUpLeg": (50, 10, 0), "LeftLeg": (-90, 0, 0),
                     "RightUpLeg": (46, -10, 0), "RightLeg": (-86, 0, 0), "LeftArm": (62, 8, 0), "LeftForeArm": (100, 0, 30),
                     "RightArm": (62, -8, 0), "RightForeArm": (100, 0, -30)},
    "special": {"loc": (0, 0, 0.04), "Spine1": (4, 0, 0), "LeftArm": (0, 58, 0), "LeftForeArm": (6, 0, 0),
                "RightArm": (0, -58, 0), "RightForeArm": (6, 0, 0), "LeftUpLeg": (0, 12, 0), "RightUpLeg": (0, -12, 0),
                "Head": (-4, 0, 0)},
    # Getting hit.
    "hurt": {"from": "guard", "loc": (0, 0.06, -0.08), "Spine": (14, 0, 0), "Spine1": (14, 0, 10), "Head": (24, 0, 10),
             "LeftArm": (14, 14, 0), "LeftForeArm": (50, 0, 0), "RightArm": (-12, -20, 0), "RightForeArm": (40, 0, 0),
             "LeftLeg": (-30, 0, 0)},
    "hurt_b": {"from": "guard", "loc": (0, 0.05, -0.1), "Spine": (10, 0, 16), "Spine1": (16, 0, 20), "Head": (18, 0, 30),
               "LeftArm": (-10, 20, 0), "LeftForeArm": (30, 0, 0), "RightArm": (20, -24, 0)},
    "knock": {"loc": (0, 0, 0), "Hips": (50, 0, 0), "Spine": (14, 0, 0), "Spine1": (10, 0, 0), "Head": (20, 0, 0),
              "LeftArm": (120, 20, 0), "LeftForeArm": (30, 0, 0), "RightArm": (100, -30, 0), "RightForeArm": (40, 0, 0),
              "LeftUpLeg": (60, 6, 0), "LeftLeg": (-50, 0, 0), "RightUpLeg": (30, -6, 0), "RightLeg": (-20, 0, 0)},
    "knock_b": {"from": "knock", "Hips": (78, 0, 0), "LeftUpLeg": (40, 6, 0), "RightUpLeg": (20, -6, 0)},
    "down": {"loc": (0, 0.25, -0.8), "Hips": (88, 0, 0), "Spine": (2, 0, 0), "Head": (-14, 0, 10),
             "LeftArm": (14, 30, 0), "LeftForeArm": (20, 0, 0), "RightArm": (10, -24, 0), "RightForeArm": (30, 0, 0),
             "LeftUpLeg": (10, 6, 0), "LeftLeg": (-24, 0, 0), "RightUpLeg": (26, -6, 0), "RightLeg": (-54, 0, 0)},
    "kneel": {"loc": (0, 0.02, -0.5), "Spine": (-14, 0, 0), "Spine1": (-10, 0, 0), "Head": (6, 0, 0),
              "LeftUpLeg": (88, 6, 0), "LeftLeg": (-92, 0, 0), "RightUpLeg": (-6, -6, 0), "RightLeg": (-104, 0, 0),
              "RightFoot": (40, 0, 0), "LeftArm": (44, -10, 0), "LeftForeArm": (40, 0, 0),
              "RightArm": (20, 0, 0), "RightForeArm": (30, 0, 0)},
}

# Keys: (tick, pose[, "lin" = straight into the next key, for a strike]).
ANIMS = {
    "idle": {"loop": True, "keys": [(0, "guard"), (36, "guard_b"), (72, "guard")]},
    "walk": {"loop": True, "keys": [(0, "walk_a"), (10, "walk_p1"), (20, "walk_b"), (30, "walk_p2"), (40, "walk_a")]},
    "jab1": {"keys": [(0, "guard", "lin"), (3, "jab1"), (6, "jab1"), (15, "guard")]},
    "jab2": {"keys": [(0, "guard", "lin"), (3, "jab2"), (6, "jab2"), (16, "guard")]},
    "hook": {"keys": [(0, "guard"), (4, "hook_wind", "lin"), (7, "hook"), (11, "hook"), (30, "guard")]},
    "jump": {"keys": [(0, "guard"), (8, "jump")]},
    "jump_kick": {"keys": [(0, "jump", "lin"), (4, "kick"), (60, "kick")]},
    "special": {"keys": [(0, "guard"), (4, "special_wind", "lin"), (8, "special"), (16, "special"), (30, "guard")]},
    "hurt": {"keys": [(0, "hurt"), (6, "hurt"), (18, "guard")]},
    "hurt_b": {"keys": [(0, "hurt_b"), (6, "hurt_b"), (18, "guard")]},
    "knock": {"keys": [(0, "knock"), (24, "knock_b")]},
    "down": {"keys": [(0, "down"), (40, "down")]},
    "getup": {"keys": [(0, "down"), (10, "kneel"), (22, "guard")]},
}


def resolve(name):
    p = POSES[name]
    if "from" in p:
        out = dict(resolve(p["from"]))
        out.update({k: v for k, v in p.items() if k != "from"})
        return out
    return dict(p)


def rot(fwd, side, twist):
    m = Matrix.Rotation(math.radians(twist), 4, "Z") @ Matrix.Rotation(math.radians(-fwd), 4, "X") \
        @ Matrix.Rotation(math.radians(-side), 4, "Y")
    return m.to_quaternion()


def bone_map(arm):
    return {pb.name.split(":")[-1].split("_")[-1]: pb for pb in arm.pose.bones}


def apply(arm, bones, pose):
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    for short, v in pose.items():
        if short == "loc" or short not in bones:
            continue
        pb = bones[short]
        rest = pb.bone.matrix_local.to_quaternion()
        pb.rotation_quaternion = rest.inverted() @ rot(*v) @ rest
    if "loc" in pose:
        hips = bones["Hips"]
        # The pose's x left / y back / z up, into the hips bone's own axes.
        d = Vector(pose["loc"])
        hips.location = hips.bone.matrix_local.to_3x3().inverted() @ d


def fcurves_of(action):
    if hasattr(action, "fcurves") and len(getattr(action, "fcurves", [])):
        return list(action.fcurves)
    out = []
    for layer in getattr(action, "layers", []):
        for strip in layer.strips:
            for cb in strip.channelbags:
                out += list(cb.fcurves)
    return out


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    src, out = os.path.abspath(args[0]), os.path.abspath(args[1])
    sheet = os.path.abspath(args[2]) if len(args) > 2 else None
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for o in [o for o in bpy.data.objects if o.type == "MESH" and o.parent != arm]:
        bpy.data.objects.remove(o)   # the importer's bone shape
    body = next(o for o in bpy.data.objects if o.type == "MESH")
    sc = bpy.context.scene
    sc.render.fps = FPS
    bones = bone_map(arm)
    arm.animation_data_create()
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    actions = {}
    for name, spec in ANIMS.items():
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        arm.animation_data.action = act
        prev = {}
        lin_frames = set()
        for key in spec["keys"]:
            tick, pose_name = key[0], key[1]
            apply(arm, bones, resolve(pose_name))
            for pb in arm.pose.bones:
                q = pb.rotation_quaternion.copy()
                if pb.name in prev:
                    q.make_compatible(prev[pb.name])
                pb.rotation_quaternion = q
                prev[pb.name] = q
                pb.keyframe_insert("rotation_quaternion", frame=tick + 1)
                pb.keyframe_insert("location", frame=tick + 1)
            if len(key) > 2 and key[2] == "lin":
                lin_frames.add(tick + 1)
        for fc in fcurves_of(act):
            for kp in fc.keyframe_points:
                kp.interpolation = "LINEAR" if int(kp.co.x) in lin_frames else "BEZIER"
        actions[name] = act
        arm.animation_data.action = None
    # One NLA track per move: the exporter writes each as its own animation.
    for name, act in actions.items():
        tr = arm.animation_data.nla_tracks.new()
        tr.name = name
        strip = tr.strips.new(name, 1, act)
        if hasattr(strip, "action_slot") and act.slots:
            strip.action_slot = act.slots[0]
        tr.mute = False
    if sheet:
        _sheet(arm, body, actions, sheet)
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    body.select_set(True)   # kept so the bones import as a skeleton; no materials
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out, use_selection=True, export_format="GLB", export_skins=True,
                              export_materials="NONE", export_animations=True, export_animation_mode="NLA_TRACKS",
                              export_force_sampling=True, export_yup=True)
    print("wrote", out, "moves", list(actions))


def _sheet(arm, body, actions, folder):
    os.makedirs(folder, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "SINGLE"
    sc.display.shading.single_color = (0.75, 0.75, 0.8)
    sc.display.shading.show_cavity = True
    sc.render.resolution_x, sc.render.resolution_y = 300, 380
    sc.world = bpy.data.worlds.new("w")
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.4
    sc.collection.objects.link(cam)
    sc.camera = cam
    target = Vector((0, -0.2, 0.85))
    cam.location = target + Vector((-4.0, -2.2, 0.5))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    for track in arm.animation_data.nla_tracks:
        track.mute = True
    for name, act in actions.items():
        arm.animation_data.action = act
        if hasattr(arm.animation_data, "action_slot") and act.slots:
            arm.animation_data.action_slot = act.slots[0]
        ticks = sorted({k[0] for k in ANIMS[name]["keys"]})
        for i, t in enumerate(ticks):
            sc.frame_set(t + 1)
            sc.render.filepath = os.path.join(folder, "%s_%02d_t%03d.png" % (name, i, t))
            bpy.ops.render.render(write_still=True)
        arm.animation_data.action = None
    for track in arm.animation_data.nla_tracks:
        track.mute = False


main()
