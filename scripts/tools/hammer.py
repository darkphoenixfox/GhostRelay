"""Blender -b --factory-startup -P scripts/tools/hammer.py [-- preview_dir]."""
import sys
from math import radians
from pathlib import Path
import bpy
from mathutils import Vector, Quaternion

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_anims as rig

base = Path(__file__).resolve().parents[2] / "assets"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(base / "models/characters/kunoichi/full.gltf"))
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
body = next(o for o in bpy.data.objects if o.type == "MESH" and o.parent == arm)
bones = rig.bone_map(arm)
arm.animation_data_clear()
arm.animation_data_create()
scene = bpy.context.scene
scene.render.fps = 60


def capture(name, spec, length):
    action = rig.mocap(arm, bones, name, spec)
    arm.animation_data.action = action
    frames = []
    for t in range(length + 1):
        scene.frame_set(t + 1)
        frames.append({n: (b.rotation_quaternion.copy(), b.location.copy()) for n, b in bones.items()})
    arm.animation_data.action = None
    bpy.data.actions.remove(action)
    return frames


def crouch(name, end, length):
    return capture(name, dict(file=str(base / f"source/anims/crouch_{name}.fbx"),
                              align=True, map=[(1, 0), (end, length)]), length)


down = crouch("down", 13, 19)
up = crouch("up", 17, 22)[2:]  # skip the rise clip's initial settling dip

world = arm.matrix_world.copy()


def point(name):
    return world @ rig._fk(bones[name]).translation


def rotate(name, delta):
    bone = bones[name]
    basis = rig._rot(world @ rig._fk(bone))
    bone.rotation_quaternion = bone.rotation_quaternion @ basis.inverted() @ delta @ basis


def ease(t, a, b):
    x = min(1, max(0, (t-a)/(b-a)))
    return x*x*(3-2*x)


# First active tick at default timing. The swing continues through it.
IMPACT = 21

# Hand path in metres relative to the left shoulder, -Y forward.
# Draw across the ribs, fold the forearm inside the guard, then
# lead with the elbow and snap the back of the glove out low.
arc = [(0, (.02,-.25,.04)), (6, (.09,-.28,-.105)),
       (10, (-.055,-.29,-.21)), (14, (-.262,-.19,-.045)),
       (16, (-.275,-.159,.05)), (18, (-.249,-.196,-.042)),
       (19, (-.197,-.218,-.18)), (20, (-.108,-.265,-.286)),
       (21, (-.063,-.265,-.34)), (22, (-.025,-.255,-.316)),
       (24, (.014,-.229,-.258)), (28, (-.01,-.213,-.195)),
       (34, (.018,-.258,-.079)), (45, (.02,-.25,.04))]


def wrist(t):
    for i, ((a, v), (b, w)) in enumerate(zip(arc, arc[1:])):
        if t <= b:
            before, p = arc[max(0,i-1)]
            after, q = arc[min(len(arc)-1,i+2)]
            x = (t-a)/(b-a)
            start = (Vector(w)-Vector(p)) * ((b-a)/(b-before))
            end = (Vector(q)-Vector(v)) * ((b-a)/(after-a))
            return (Vector(v).lerp(Vector(w), ease(t,a,b))
                    + x*(1-x)*((1-x)*start-x*end))


def arm_ik(side, target, pole):
    chain = [side+n for n in ("Arm","ForeArm","Hand")]
    solve(chain, target, pole)


def solve(chain, target, pole):
    upper, lower, end = chain
    shoulder, elbow, hand = map(point, chain)
    a, b = (elbow-shoulder).length, (hand-elbow).length
    d = min(a+b-.004, max(abs(a-b)+.02, target.length))
    axis = target.normalized()
    along = (a*a-b*b+d*d)/(2*d)
    bend = (pole-axis*pole.dot(axis)).normalized()
    joint = axis*along + bend*(max(0,a*a-along*along)**.5)
    rotate(upper, (elbow-shoulder).rotation_difference(joint))
    rotate(lower, (point(end)-point(lower)).rotation_difference(axis*d-joint))


boots = {}


def stance(t):
    # Plant the lead boot and pivot on the rear toes as the knee drops.
    # Transfer weight from the rear boot into the lead leg, then recenter.
    weight = -.075*ease(t,3,12) + .16*ease(t,12,21) - .085*ease(t,24,41)
    shift = Vector((0,-weight,-.026*ease(t,32,36)*(1-ease(t,37,42))))
    hips = bones["Hips"]
    hips.location += rig._rot(hips.bone.matrix_local).inverted() @ (world.to_3x3().inverted() @ shift)
    for side in ("Left", "Right"):
        chain = [side+n for n in ("UpLeg","Leg","Foot")]
        hip = point(chain[0])
        if t == 0:
            boots[side] = (point(chain[2]), rig._rot(world @ rig._fk(bones[chain[2]])),
                           (point(chain[1])-hip).normalized())
            if side == "Right":
                boots["pivot"] = point("RightToeBase") - point("RightFoot")
                boots["toe"] = rig._rot(world @ rig._fk(bones["RightToeBase"]))
        home, orient, knee = boots[side]
        if side == "Left":
            step = ease(t, 9, 17)*(1-ease(t, 34, 42))
            out, pole, angle = (.225,-.52,.129), (.85,-1,.12), .71
        else:
            step = ease(t, 3, 10)*(1-ease(t, 26, 34))
            out, pole, angle = (-.19,.25,.129), (-.36,-1,-.85), 1.28
        ankle = home.lerp(Vector(out),step)
        ankle.z += .035*4*step*(1-step)
        turn = Quaternion((0,0,1), angle*step)
        if side == "Right":
            lift = ease(t, 12, 21)*(1-ease(t, 24, 33))
            tilt = Quaternion(turn @ Vector((0,1,0)), -.68*lift)
            toe = turn @ boots["pivot"]
            ankle += toe - tilt @ toe
            turn = tilt @ turn
        solve(chain,ankle-hip,knee.lerp(Vector(pole),step))
        rotate(chain[2],turn @ orient @ rig._rot(world @ rig._fk(bones[chain[2]])).inverted())
        if side == "Right":
            flat = tilt.inverted() @ turn @ boots["toe"]
            rotate("RightToeBase", flat @ rig._rot(world @ rig._fk(bones["RightToeBase"])).inverted())


def strike(t):
    drive = ease(t, 16, IMPACT) * (1-ease(t, 23, 36))
    coil = ease(t, 6, 16) * (1-ease(t, 16, 21))
    for i,spine in enumerate(("Spine", "Spine1", "Spine2")):
        release = ease(t, 14+i, 20+i) * (1-ease(t, 23, 36))
        rotate(spine, Quaternion((0,0,1), -.205*coil+.075*release))
        rotate(spine, Quaternion((1,0,0), -.06*coil+.014*drive))
        rotate(spine, Quaternion((0,1,0), .13*drive))
    rotate("Neck", Quaternion((0,0,1), .44*coil-.12*drive))
    rotate("Neck", Quaternion((1,0,0), .20*coil+.13-.16*drive))
    guard = Vector((-.04,-.26,.04)).lerp(Vector((-.19,-.105,.075)),drive)
    # Lower the guard during the blow, blending back to the shared stance.
    guard.z -= .055*ease(t,0,9)*(1-ease(t,33,45))
    guard.y += .12*ease(t,9,15)*(1-ease(t,18,22))
    arm_ik("Right",guard,Vector((-.77,.2,-.6+.83*drive)))
    pole = Vector((.6,.12,-1)).lerp(Vector((.85,.15,-.4)),drive)
    tuck = ease(t,18,21)*(1-ease(t,28,34))
    pole = pole.lerp(Vector((-.38,.7,-.42)),tuck)
    arm_ik("Left", wrist(t), pole)
    for side in ("Left","Right"):
        close_glove(side)
    roll_striking_edge(t)


def close_glove(side):
    forward = (point(side+"Hand")-point(side+"ForeArm")).normalized()
    palm = point(side+"HandMiddle1")-point(side+"Hand")
    rotate(side+"Hand", palm.rotation_difference(forward))
    for digit in ("Pointer","Middle","Ring","Pinky","Thumb"):
        angles = (28,34,32) if digit == "Thumb" else (57,76,45)
        for i,angle in enumerate(angles,1):
            b = bones[side+"Hand"+digit+str(i)]
            b.rotation_quaternion = Quaternion((1,0,0), radians(angle))


    # Fold the thumb across the curled index finger, outside the fist.
    base = side+"HandThumb1"
    span = point(side+"HandThumb4")-point(base)
    wrap = point(side+"HandMiddle2")-point(base)
    rotate(base, span.rotation_difference(wrap))


def roll_striking_edge(t):
    forward = (point("LeftHand")-point("LeftForeArm")).normalized()
    # Pronation belongs in the arm, not a twisting wrist. Preserve the
    # solved elbow and wrist positions while the upper arm rolls in.
    turn = ease(t, 6, 20) * (1-ease(t, 24, 37))
    upper = (point("LeftForeArm")-point("LeftArm")).normalized()
    forearm = rig._rot(world @ rig._fk(bones["LeftForeArm"]))
    rotate("LeftArm", Quaternion(upper, radians(-26)*turn))
    now = rig._rot(world @ rig._fk(bones["LeftForeArm"]))
    roll = Quaternion(forward, radians(-68)*turn)
    rotate("LeftForeArm", roll @ forearm @ now.inverted())


def sample(frames, phase, name):
    f = phase * (len(frames)-1)
    q, loc = frames[int(f)][name]
    r, pos = frames[min(int(f)+1,len(frames)-1)][name]
    return q.slerp(r,f-int(f)), loc.lerp(pos,f-int(f))


def descent(t):
    # The source already eases out. Compress its slow tail so the knees
    # keep folding through the last frame before hit-stop.
    keys = [(0,0), (4,1), (12,7), (16,10.5), (18,12.9),
            (19,14.2), (20,16), (IMPACT,19)]
    for (a, start), (b, end) in zip(keys, keys[1:]):
        if t <= b:
            return (start + (end-start)*(t-a)/(b-a)) / (len(down)-1)
    return 1.0


action = bpy.data.actions.new("hammer")
arm.animation_data.action = action
previous = {}
heights, extensions, fists = [], [], []
# Delay the deepest part of the crouch until the downswing. Keep the
# loaded lower-body pose through contact before driving back to guard.
for t in range(46):
    phase = descent(t)
    blend = ease(t, IMPACT, 26)
    for n, bone in bones.items():
        q, loc = sample(down, phase, n)
        r, pos = sample(up, ease(t, IMPACT, 45), n)
        bone.rotation_quaternion = q.slerp(r, blend)
        bone.location = loc.lerp(pos, blend)
    stance(t)
    strike(t)
    if 18 <= t <= 25:
        assert (point("LeftForeArm")-point("LeftLeg")).length > .16
        assert abs(point("LeftFoot").z-.129) < .003
        assert abs(point("RightToeBase").z-.004) < .003
    if t == IMPACT:
        assert .05 < point("RightLeg").z < .16
        assert point("LeftHandMiddle1").y < -.67
    heights.append(point("Hips").z)
    extensions.append((point("LeftHand")-point("LeftArm")).length)
    fists.append(point("LeftHandMiddle1").z)
    for n, bone in bones.items():
        q = bone.rotation_quaternion.copy()
        if n in previous and q.dot(previous[n]) < 0:
            q.negate()
        previous[n] = q
        bone.rotation_quaternion = q
        bone.keyframe_insert("rotation_quaternion", frame=t+1)
        if n == "Hips":
            bone.keyframe_insert("location", frame=t+1)
# Catch any timing drift if the source crouch or rig changes.
for values, peak in ((heights,min), (extensions,max), (fists,min)):
    assert values.index(peak(values)) == IMPACT, (values.index(peak(values)),values[19:25])
# A matching minimum alone can hide a visually stationary crouch.
assert heights[IMPACT-1] - heights[IMPACT] > .03
arm.animation_data.action = None
track = arm.animation_data.nla_tracks.new()
track.name = "hammer"
# Godot samples from zero. Map Blender key 1 to tick 0 for contact at tick 21.
strip = track.strips.new("hammer", 0, action)
strip.action_slot = action.slots[0]
if "--" in sys.argv:
    rig.MIXAMO["hammer"] = {"map": [(t,t) for t in (0,7,12,16,18,19,20,21,24,28,33,38,45)]}
    rig._sheet(arm, body, {"hammer":action}, str(Path(sys.argv[sys.argv.index("--")+1]).resolve()))
bpy.ops.object.select_all(action="DESELECT")
arm.select_set(True)
body.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(base/"models/anims/hammer.glb"), use_selection=True,
    export_materials="NONE", export_animation_mode="NLA_TRACKS", export_force_sampling=True)
