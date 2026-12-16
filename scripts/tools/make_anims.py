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

Motion-capture clips (Mixamo, on the same skeleton) are listed in MIXAMO and
carried over onto the body (D-017): each bone's turn from its rest pose, in
world space, so slightly different rests don't matter. The hips keep their
height (scaled to the body) and their sway, but not the clip's drift: the
game moves the fighter. "map" retimes the clip: (source frame at 30 fps,
tick) pairs, straight between, so its impact lands on the sim's tick.

With sheet_dir, renders a contact sheet of every move for review.
"""
import bpy, sys, os, math, json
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

MIXAMO_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "source", "anims", "mixamo")
# The kunoichi's kick chain (sim.gd ATTACKS kick1..3): the maps put the foot's
# furthest reach on the sim's first active tick.
KICK_SPEED = 1.4
RUN_KICK_SPEED = 1.1   # so it carries on at about the run's speed
TURN_RATE = 3.0        # degrees a tick she turns on the spot (RoomSim.TANK_COS / TANK_SIN)
DODGE_SPEED = 1.25     # her dodges (D-159)
DROP_SPEED = 1.5       # the drop kick after a perfect dodge (D-246)
REACT_SPEED = 1.4      # her hit reactions, a little quicker than the mocap


def _even(first, last, speed):
    """Source frames first..last (30 fps) at `speed` x their own pace, in 60 Hz ticks."""
    return [(first, 0), (last, round((last - first) * 2.0 / speed))]


MIXAMO = {
    # Loops: Mixamo's last frame is its first, so the loop closes. The walk
    # runs 1.57x: its planted foot then slides back at Sim.WALK_X (2.6 m/s).
    "idle": {"file": "kuno_idle.fbx", "map": [(1, 0), (276, 550)]},
    "idle0": {"file": "kuno_idle0.fbx", "map": [(1, 0), (500, 998)]},   # on guard, after any move (D-029)
    # Walk and run at their own pace (60 ticks a second = 2 per source
    # frame); the game's speeds match their strides (RoomSim.WALK / RUN, D-022).
    # Both slowed (director, D-023): the walk to 0.75 of its pace, the run to 0.7.
    "walk": {"file": "kuno_slow_walk.fbx", "map": [(1, 0), (36, 81)]},   # +15% (D-024)
    "run": {"file": "kuno_run.fbx", "map": [(1, 0), (17, 46)]},
    # Square's punches (D-024): the fist's furthest reach on the first active tick.
    "punch1": {"file": "kuno_punch1.fbx", "map": [(9, 0), (18, 6), (22, 10), (31, 20)]},
    # punch2 (updated, D-026): a wound-up left cross, furthest reach on frame 35.
    "punch2": {"file": "kuno_punch2.fbx", "map": [(13, 0), (35, 12), (41, 16), (57, 30)]},
    # punch3 (D-139): the right hook that ends the punches. The fist is drawn
    # back by frame 14 and furthest ahead on frame 17 (tick 16).
    "punch3": {"file": "kuno_punch3.fbx", "map": [(3, 0), (14, 12), (17, 16), (21, 20), (33, 36)]},
    # The director's second kick set (D-027), played at KICK_SPEED x the
    # mocap's own pace (the first set ran at about 2x and looked too fast).
    # "root": the clip's forward travel comes out of the hips and is written
    # to <out>_root.json, a tick at a time, for the game to move the body by.
    "kick1": {"file": "kuno_kick1.fbx", "map": _even(8, 42, KICK_SPEED)},
    "kick2": {"file": "kuno_kick2.fbx", "map": _even(6, 47, KICK_SPEED)},
    "kick3": {"file": "kuno_kick3.fbx", "map": _even(24, 62, KICK_SPEED)},   # updated: a jumping kick in place (D-028)
    "run_kick": {"file": "kuno_run_kick.fbx", "map": _even(8, 56, RUN_KICK_SPEED), "root": True},
    # The leg sweep (D-138): a low spinning kick at an enemy on the floor. The
    # clip stands still until frame 12; the foot is furthest ahead on frame 29
    # (tick 24) and she is back in her stance by frame 50.
    "sweep": {"file": "kuno_leg_sweep.fbx", "map": _even(12, 50, KICK_SPEED)},
    # The drop kick (D-246), after a perfect dodge: a step, a leap, both feet
    # out (furthest on frame 43), a landing in a crouch and up into a stance.
    # Its forward travel (out and back) goes to the game.
    "drop_kick": {"file": "kuno_drop_kick.fbx", "map": _even(7, 88, DROP_SPEED), "root": True},
    # Fighting stance and footwork (D-247): a guarded idle loop while she faces
    # an enemy, one sidestep each way (each ends as it starts, so it loops;
    # all its sideways travel goes to the game as the strafe's stride), and the
    # stop from a run, its forward travel to the game.
    # "narrow": the director found their feet too far apart (D-252).
    "combat_idle": {"file": "kuno_combat_idle.fbx", "map": [(1, 0), (90, 178)], "narrow": 0.55},
    "sidestep_left": {"file": "kuno_sidestep_left.fbx", "map": [(1, 0), (25, 48)], "root": "side", "narrow": 0.55},
    "sidestep_right": {"file": "kuno_sidestep_right.fbx", "map": [(1, 0), (26, 50)], "root": "side", "narrow": 0.55},
    "run_stop": {"file": "kuno_run_stop.fbx", "map": [(1, 0), (28, 54)], "root": True},
    # The handgun (D-141): aiming, and walking forward and back while aiming.
    # The walks are slowed (to 0.5 and 0.7 of their pace) to RoomSim.GUN_WALK / GUN_BACK.
    "gun_aim": {"file": "kuno_gun_shoot.fbx", "map": [(1, 0), (1, 30)]},   # held still (director, D-144): the clip's first pose
    "gun_walk": {"file": "kuno_gun_walk.fbx", "map": [(1, 0), (25, 96)]},
    "gun_back": {"file": "kuno_gun_walk_backward.fbx", "map": [(1, 0), (32, 89)]},
    # Being hit (D-109): a stagger back from a high blow (its steps back go to
    # the game), a low one in place (not used yet), and the fall when her life runs out.
    # The dodge (D-159): Mixamo's "Standing Dodge" back, left and right, a little
    # faster than the mocap. All of their travel goes to the game: backward as a
    # forward move (negative), sideways ("root": "side") as metres to that side.
    # The back clip's last third only settles: it stops at frame 19.
    "dodge_back": {"file": "kuno_dodge_back.fbx", "align": True, "map": _even(1, 19, DODGE_SPEED), "root": True},
    "dodge_left": {"file": "kuno_dodge_left.fbx", "align": True, "map": _even(1, 15, DODGE_SPEED), "root": "side"},
    "dodge_right": {"file": "kuno_dodge_right.fbx", "align": True, "map": _even(1, 15, DODGE_SPEED), "root": "side"},
    # Backing away (tank controls, D-154, D-159): in-place loops at their own pace;
    # RoomSim.WALK_BACK / WALK_BACK_HURT match their strides.
    "walk_back": {"file": "kuno_walk_back.fbx", "align": True, "map": [(1, 0), (30, 58)]},
    "walk_back_hurt": {"file": "kuno_injured_walk_back.fbx", "align": True, "map": [(1, 0), (51, 100)]},
    # Turning on the spot (tank controls, D-162): see "turn" in mocap().
    "turn_left": {"file": "kuno_turn_left.fbx", "turn": True},
    "turn_right": {"file": "kuno_turn_right.fbx", "turn": True},
    "turn_left_hurt": {"file": "kuno_injured_turn_left.fbx", "turn": True},
    "turn_right_hurt": {"file": "kuno_injured_turn_right.fbx", "turn": True},
    "react_high": {"file": "kuno_react_high.fbx", "map": _even(1, 42, REACT_SPEED), "root": True},
    "react_low": {"file": "kuno_react_low.fbx", "map": _even(1, 56, REACT_SPEED)},
    "fall": {"file": "kuno_fall.fbx", "map": _even(1, 67, 1.0), "root": True},
    # Injured (D-112): how she stands, walks and runs when her status is DANGER.
    # idle0_hurt is how she stands after any move, idle_hurt once she has stood a while (director).
    # The walk at 0.85 of its pace, the run at its own; RoomSim.WALK_HURT / RUN_HURT match their strides.
    "idle0_hurt": {"file": "kuno_injured_idle.fbx", "align": True, "clear_thighs": 0.13, "map": [(1, 0), (280, 558)]},
    "idle_hurt": {"file": "kuno_injured_hurting_idle.fbx", "align": True, "clear_thighs": 0.13, "map": [(1, 0), (176, 350)]},
    "walk_hurt": {"file": "kuno_injured_walk.fbx", "align": True, "map": [(1, 0), (50, 115)]},
    "run_hurt": {"file": "kuno_injured_run.fbx", "align": True, "map": [(1, 0), (20, 38)]},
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
    return {_short(pb.name): pb for pb in arm.pose.bones}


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


def _short(name):
    """mixamorig:Hips (Blender, FBX) or mixamorig_Hips (glTF) -> Hips; HeadTop_End stays whole."""
    name = name.split(":")[-1]
    return name[len("mixamorig_"):] if name.startswith("mixamorig_") else name


def _src_frame(mp, tick):
    for (s0, t0), (s1, t1) in zip(mp, mp[1:]):
        if tick <= t1:
            return s0 + (s1 - s0) * (tick - t0) / float(t1 - t0)
    return mp[-1][0]


def _rot(m):
    return m.to_3x3().normalized().to_quaternion()


def _fk(pb):
    """A pose bone's armature-space matrix from the values just set (no depsgraph)."""
    basis = Matrix.Translation(pb.location) @ pb.rotation_quaternion.to_matrix().to_4x4()
    if pb.parent is None:
        return pb.bone.matrix_local @ basis
    return _fk(pb.parent) @ pb.parent.bone.matrix_local.inverted() @ pb.bone.matrix_local @ basis


def _fk_tail(arm, pb):
    return _fk(pb) @ Vector((0.0, pb.bone.length, 0.0))


def mocap(arm, bones, name, spec):
    """Carries a Mixamo clip over onto `arm` as a new action, one key a tick."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(MIXAMO_DIR, spec["file"]))
    new = [o for o in bpy.data.objects if o not in before]
    src = next(o for o in new if o.type == "ARMATURE")
    sbones = {_short(pb.name): pb for pb in src.pose.bones}
    sc = bpy.context.scene
    Ws, Wt = src.matrix_world, arm.matrix_world
    wt_rot = _rot(Wt)
    order = [pb for pb in arm.pose.bones]   # parents come before children
    # "align" (D-113): the clip was made on a body with a different rest pose
    # (a T-pose, hers is an A-pose), so each of her bones is first turned to
    # point, joint to joint, the way the clip's bone does at rest. Without it
    # the arms keep the difference and cross (as the zombie's did, D-047).
    align = {}
    if spec.get("align", False):
        worst = 0.0
        for pb in order:
            n = _short(pb.name)
            if n not in sbones:
                continue
            if "Hand" in n:   # hands and fingers go with the forearm: her finger bones differ from the clip's
                if pb.parent is not None and pb.parent.name in align:
                    align[pb.name] = align[pb.parent.name]
                continue
            kids = [c for c in pb.bone.children if _short(c.name) in sbones]
            main = None
            for want in ("Spine", "Neck", "Head", "Middle1"):
                for c in kids:
                    k = _short(c.name)
                    if main is None and (k.startswith(want) or k.endswith(want)):
                        main = c
            if main is None and kids:
                main = kids[0]
            if main is None:
                continue
            d_t = (Wt.to_3x3() @ (main.head_local - pb.bone.head_local)).normalized()
            sp, sch = sbones[n], sbones[_short(main.name)]
            d_s = (Ws.to_3x3() @ (sch.bone.head_local - sp.bone.head_local)).normalized()
            align[pb.name] = d_t.rotation_difference(d_s)
            worst = max(worst, d_t.angle(d_s))
        print("align %s: rests differ by up to %.1f deg" % (name, math.degrees(worst)))
    shared = [pb for pb in order if _short(pb.name) in sbones]
    s_hips, t_hips = sbones["Hips"], bones["Hips"]
    # The FBX importer sets the scene to the clip's 30 fps: put it back, or
    # every move exported after this would play at half speed.
    sc.render.fps, sc.render.fps_base = FPS, 1.0
    # Sizes compare by leg length (Mixamo's rest skeleton is placed oddly,
    # so heights at rest mean nothing).
    def leg(W, bs):
        return sum(b.bone.length for b in (bs["LeftUpLeg"], bs["LeftLeg"])) * W.to_scale().x
    ratio = leg(Wt, bones) / leg(Ws, sbones)
    # The body's lowest point, whichever end it is (a flip puts the head lowest).
    ends = ("LeftToeBase", "RightToeBase", "LeftFoot", "RightFoot", "LeftHand", "RightHand", "HeadTop_End", "Hips")
    # "turn" (D-162): a turn on the spot. The game turns her TURN_RATE degrees
    # a tick, so the clip is retimed for its hips to turn at exactly that pace,
    # and that turn is taken out of it: what is left is her feet stepping
    # round under a body that the game turns. It loops: it ends as it began.
    spin = 0.0
    if spec.get("turn", False):
        def yaw_at(fr):
            sc.frame_set(int(fr))
            f = (Ws.to_3x3() @ s_hips.matrix.to_3x3()) @ Vector((0.0, 0.0, 1.0))
            return math.atan2(f.y, f.x)
        a_, b_ = [int(v) for v in src.animation_data.action.frame_range]
        yaws = [yaw_at(a_)]
        for fr in range(a_ + 1, b_ + 1):
            y = yaw_at(fr)
            while y - yaws[-1] > math.pi:
                y -= 2.0 * math.pi
            while y - yaws[-1] < -math.pi:
                y += 2.0 * math.pi
            yaws.append(y)
        spin = 1.0 if yaws[-1] > yaws[0] else -1.0
        gone, mp_ = 0.0, [(a_, 0)]
        for i in range(1, len(yaws)):
            gone = max(gone, (yaws[i] - yaws[0]) * spin)   # never back
            t_ = int(round(math.degrees(gone) / TURN_RATE))
            if t_ > mp_[-1][1]:
                mp_.append((a_ + i, t_))
        spec = dict(spec, map=mp_)
        print("turn %s: %.0f degrees in %d ticks (the clip took %d)" % (name, math.degrees(gone), mp_[-1][1], (b_ - a_) * 2))
    mp = spec["map"]
    last = mp[-1][1]
    # The clip's drift along the street, start to end, is taken out.
    def hips_at(fr):
        sc.frame_set(int(fr), subframe=fr - int(fr))
        return Ws @ s_hips.head
    h0, h1 = hips_at(_src_frame(mp, 0)), hips_at(_src_frame(mp, last))
    pivot = Vector((0.0, 0.0, 0.0))
    if spin:
        # Over the whole clip she turns and also ends a little way off: together that
        # is one turn about a point beside her, the pivot (near the foot she turns on).
        # The game turns her about that point (TURNS in the json), so the clip loops
        # with no jump and a planted foot stays where it is (D-164).
        rest_at = Wt @ t_hips.bone.head_local
        p0 = Vector((rest_at.x, rest_at.y))
        p1 = p0 + Vector(((h1.x - h0.x) * ratio, (h1.y - h0.y) * ratio))
        th = spin * math.radians(TURN_RATE) * last
        co, si = math.cos(th), math.sin(th)
        bx = p1.x - (co * p0.x - si * p0.y)
        by = p1.y - (si * p0.x + co * p0.y)
        det = (1.0 - co) * (1.0 - co) + si * si
        pivot = Vector((((1.0 - co) * bx - si * by) / det, (si * bx + (1.0 - co) * by) / det, 0.0))
        TURNS[name] = [round(pivot.x, 4), round(-pivot.y, 4), last]   # the game's x and z, and the loop's ticks
    root = spec.get("root", False)
    travel = []
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data.action = act
    prev = {}
    for tick in range(last + 1):
        fr = _src_frame(mp, tick)
        sc.frame_set(int(fr), subframe=fr - int(fr))
        unspin = Quaternion((0.0, 0.0, 1.0), -spin * math.radians(TURN_RATE) * tick)   # (no turn when spin is 0)
        arm_q = {}
        for pb in order:
            rest = _rot(pb.bone.matrix_local)
            sp = sbones.get(_short(pb.name))
            if sp is not None:
                delta = _rot(Ws @ sp.matrix) @ _rot(Ws @ sp.bone.matrix_local).inverted()
                arm_q[pb.name] = wt_rot.inverted() @ unspin @ delta @ align.get(pb.name, Quaternion()) @ wt_rot @ rest
            elif pb.parent is not None:
                rel = _rot(pb.parent.bone.matrix_local).inverted() @ rest
                arm_q[pb.name] = arm_q[pb.parent.name] @ rel
            else:
                arm_q[pb.name] = rest
            if pb.parent is None:
                basis = rest.inverted() @ arm_q[pb.name]
            else:
                rel = _rot(pb.parent.bone.matrix_local).inverted() @ rest
                basis = (arm_q[pb.parent.name] @ rel).inverted() @ arm_q[pb.name]
            if pb.name in prev:
                basis.make_compatible(prev[pb.name])
            prev[pb.name] = basis
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = basis
            pb.keyframe_insert("rotation_quaternion", frame=tick + 1)
        # "clear_thighs" (D-119): the clip's body has thin legs, so hands that
        # rest on its thighs sink into hers. Where a palm is nearer than this
        # (metres) to a thigh's axis, the whole arm turns at the shoulder just
        # enough to bring it out to that distance.
        clear = spec.get("clear_thighs", 0.0)
        if clear:
            size = Wt.to_scale().x
            for sd in [s_ for _ in range(3) for s_ in ("Left", "Right")]:   # three passes: turning the arm moves the nearest point
                armb, hand = bones[sd + "Arm"], bones[sd + "Hand"]
                palm = _fk_tail(arm, hand)
                sh = _fk(armb).translation
                near = None
                for leg in ("Left", "Right"):
                    a_ = _fk(bones[leg + "UpLeg"]).translation
                    b_ = _fk(bones[leg + "Leg"]).translation
                    t = max(0.0, min(1.0, (palm - a_).dot(b_ - a_) / (b_ - a_).length_squared))
                    c = a_ + (b_ - a_) * t
                    if near is None or (palm - c).length < near[0]:
                        near = ((palm - c).length, c)
                d, c = near
                if d * size < clear and d > 1e-5:
                    out = (palm - c).normalized() * (clear / size - d)
                    turn = (palm - sh).rotation_difference(palm + out - sh)
                    arm_q[armb.name] = turn @ arm_q[armb.name]
                    rel = _rot(armb.parent.bone.matrix_local).inverted() @ _rot(armb.bone.matrix_local)
                    basis = (arm_q[armb.parent.name] @ rel).inverted() @ arm_q[armb.name]
                    basis.make_compatible(prev[armb.name])
                    prev[armb.name] = basis
                    armb.rotation_quaternion = basis
                    armb.keyframe_insert("rotation_quaternion", frame=tick + 1)
        # "narrow" (D-252): the share of the feet's sideways distance from the
        # hips that is kept. Each leg turns at the hip to bring its ankle in
        # (the foot keeps its own turn on the floor); a "side" clip's travel
        # shrinks by the same share, so a planted foot stays planted.
        keep = spec.get("narrow", 0.0)
        if keep:
            side_ax = (Wt.to_3x3().inverted() @ Vector((1.0, 0.0, 0.0))).normalized()   # the world's sideways, in her armature
            mid = _fk(bones["Hips"]).translation
            for sd in ("Left", "Right"):
                upb, leg_b, foot = bones[sd + "UpLeg"], bones[sd + "Leg"], bones[sd + "Foot"]
                hip = _fk(upb).translation
                ank = _fk(foot).translation
                lat = (ank - mid).dot(side_ax)
                want = ank - side_ax * lat * (1.0 - keep)
                turn = (ank - hip).rotation_difference(want - hip)
                foot_q = arm_q[foot.name]
                arm_q[upb.name] = turn @ arm_q[upb.name]
                arm_q[leg_b.name] = turn @ arm_q[leg_b.name]
                for pb, parent in ((upb, upb.parent), (foot, leg_b)):
                    q = foot_q if pb is foot else arm_q[pb.name]
                    rel = _rot(parent.bone.matrix_local).inverted() @ _rot(pb.bone.matrix_local)
                    basis = (arm_q[parent.name] @ rel).inverted() @ q
                    basis.make_compatible(prev[pb.name])
                    prev[pb.name] = basis
                    pb.rotation_quaternion = basis
                    pb.keyframe_insert("rotation_quaternion", frame=tick + 1)
        # Hips: the sway along the street scaled to the body, without the
        # clip's drift or any sideways (depth) move. Height: whatever puts the
        # body's lowest point where the clip's lowest point is (scaled), so
        # planted feet stay on the ground and leaps keep their height (D-020).
        h = Ws @ s_hips.head
        k = tick / float(last) if last else 0.0
        drift = h0.lerp(h1, k)
        if root:   # all of the forward move goes to the game, none stays in the clip
            drift = h.copy()
            travel.append(round(abs(h.x - h0.x) * ratio * (spec.get("narrow", 0.0) or 1.0) if root == "side" else (h0.y - h.y) * ratio, 4))
        inv = Wt.to_3x3().normalized().inverted()
        hips_rest = _rot(t_hips.bone.matrix_local).inverted()
        d_world = Vector((0.0, (h.y - drift.y) * ratio, 0.0))
        if spin:   # a turn keeps all of its hips' small moves, turned back with the rest: then a planted foot stays where it is
            # (the game turns her about her own origin, and her hips do not sit on it: so the
            # hips are kept where they were in the room, not where they are in her frame)
            rest_at = Wt @ t_hips.bone.head_local
            there = Vector((rest_at.x + (h.x - h0.x) * ratio, rest_at.y + (h.y - h0.y) * ratio, 0.0))
            d_world = unspin @ (there - pivot) + pivot - Vector((rest_at.x, rest_at.y, 0.0))
        t_hips.location = hips_rest @ (inv @ d_world)
        want = min((Ws @ sbones[b].tail).z for b in ends) * ratio
        have = min((Wt @ _fk_tail(arm, bones[b])).z for b in ends)
        d_world.z = want - have
        t_hips.location = hips_rest @ (inv @ d_world)
        for pb in arm.pose.bones:
            if pb.name != t_hips.name:   # (bone handles are new objects each time: compare names)
                pb.location = Vector()
            pb.keyframe_insert("location", frame=tick + 1)
    for fc in fcurves_of(act):
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
    arm.animation_data.action = None
    for o in new:
        bpy.data.objects.remove(o)
    if root:
        ROOT[name] = travel
    return act


TURNS = {}  # turn on the spot -> [pivot x, pivot z, ticks a loop], the pivot in metres from her origin in her own frame
ROOT = {}   # move -> forward metres from its start, one value a tick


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
    only = [a[7:].split(",") for a in args if a.startswith("--only=")]
    args = [a for a in args if not a.startswith("--only=")]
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
    arm.animation_data_clear()   # (a model that comes with clips of its own: they and their tracks go)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    for pb in arm.pose.bones:
        pb.location, pb.rotation_quaternion, pb.scale = Vector(), Quaternion(), Vector((1.0, 1.0, 1.0))
    arm.animation_data_create()
    actions = {}
    for name, spec in ANIMS.items():
        if name in MIXAMO or only:
            continue   # the motion-captured clip replaces the keyed one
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
    for name, spec in MIXAMO.items():
        if only and name not in only[0]:
            continue   # (--only=a,b: just these clips, for a body that has its own for the rest)
        actions[name] = mocap(arm, bones, name, spec)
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
    with open(os.path.splitext(out)[0] + "_root.json", "w") as f:
        json.dump(dict(ROOT, turns=TURNS) if ROOT else {"turns": TURNS}, f)
    print("wrote", out, "moves", list(actions), "root", {k: v[-1] for k, v in ROOT.items()})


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
        if name in MIXAMO:
            ticks = [t for _, t in MIXAMO[name]["map"]]
        else:
            ticks = sorted({k[0] for k in ANIMS[name]["keys"]})
        for i, t in enumerate(ticks):
            sc.frame_set(t + 1)
            sc.render.filepath = os.path.join(folder, "%s_%02d_t%03d.png" % (name, i, t))
            bpy.ops.render.render(write_still=True)
        arm.animation_data.action = None
    for track in arm.animation_data.nla_tracks:
        track.mute = False


main()
