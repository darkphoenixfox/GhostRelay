"""Extra Mixamo clips for the zombie (D-040), retargeted onto its rig and
written as a small glb that holds only those clips (zombie.glb stays as
HeroAR built it). ZombieView copies them into the zombie's AnimationPlayer.

  blender --background --python scripts/tools/zombie_clips.py

Both rigs are Mixamo's, so each bone's rotation copies across as it is; the
hips' travel is scaled from the clip's body to the zombie's.
"""
import os
import bpy
from mathutils import Vector

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
BODY = os.path.join(ROOT, "assets", "models", "characters", "zombie", "zombie.glb")
OUT = os.path.join(ROOT, "assets", "models", "characters", "zombie", "zombie_extra.glb")
CLIPS = {"stand": "assets/source/anims/mixamo/zombie_stand.fbx"}   # clip name: Mixamo FBX


def short(n):
    return n.split(":")[-1]


def arms():
    return [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=BODY)
body = arms()[0]
for a in list(bpy.data.actions):   # only the new clips go out
    bpy.data.actions.remove(a)
for o in bpy.context.scene.objects:
    if o.animation_data:
        for t in list(o.animation_data.nla_tracks):
            o.animation_data.nla_tracks.remove(t)
        o.animation_data.action = None
tb = {short(b.name): body.pose.bones[b.name] for b in body.data.bones}
t_hips_h = (body.matrix_world @ tb["Hips"].bone.head_local).z
made = []
for clip, rel in CLIPS.items():
    keep = set(bpy.context.scene.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(ROOT, rel))
    src = [o for o in arms() if o not in keep][0]
    sb = {short(b.name): src.pose.bones[b.name] for b in src.data.bones}
    fps = bpy.context.scene.render.fps
    # Rests must agree in orientation for local rotations to copy across.
    worst = 0.0
    for n, pb in tb.items():
        if n in sb:
            r1 = (body.matrix_world @ pb.bone.matrix_local).to_quaternion()
            r2 = (src.matrix_world @ sb[n].bone.matrix_local).to_quaternion()
            worst = max(worst, r1.rotation_difference(r2).angle)
    s_hips_h = (src.matrix_world @ sb["Hips"].bone.head_local).z
    k = src.matrix_world.to_scale().x * t_hips_h / s_hips_h
    print("CLIP", clip, "fps", fps, "rest mismatch deg %.2f" % (worst * 57.2958), "hips scale %.4f" % k)
    act = bpy.data.actions.new(clip)
    body.animation_data_create()
    body.animation_data.action = act
    f0, f1 = (int(round(v)) for v in src.animation_data.action.frame_range)
    for f in range(f0, f1 + 1):
        bpy.context.scene.frame_set(f)
        for n, pb in tb.items():
            if n not in sb:
                continue
            s = sb[n]
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = s.matrix_basis.to_quaternion()
            pb.keyframe_insert("rotation_quaternion", frame=f - f0)
            if n == "Hips":
                pb.location = s.matrix_basis.to_translation() * k
                pb.keyframe_insert("location", frame=f - f0)
    made.append(act)
    for o in [o for o in bpy.context.scene.objects if o not in keep]:
        bpy.data.objects.remove(o, do_unlink=True)
    print("CLIP", clip, "frames", f1 - f0 + 1, "seconds %.2f" % ((f1 - f0) / fps))
# One NLA strip per clip so the exporter writes each by name.
body.animation_data.action = None
for act in made:
    tr = body.animation_data.nla_tracks.new()
    tr.name = act.name
    tr.strips.new(act.name, 0, act)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_image_format="NONE",
    export_animation_mode="NLA_TRACKS", export_materials="NONE", export_apply=False)
print("CLIP wrote", os.path.abspath(OUT))
