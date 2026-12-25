"""Builds an enemy model for the game from a rigged body and Mixamo clips (D-046).

    blender --background --python scripts/tools/build_enemy.py -- assets/source/characters/<who>/build.json

The spec (paths from the project root):
  "body":    the rigged, textured body (transfer_rig.py's output)
  "out":     the game's glb: the body plus every clip, by name
  "tex_max": textures larger than this are scaled down to it
  "clips":   {name: {"src": a Mixamo FBX, or "<file.glb>#<action>" for a clip
              inside another rigged model; "inplace": true to take out the
              clip's forward travel (loops the sim moves itself, like walk);
              "root": true to take out its travel on the floor exactly, frame by
              frame (a lunge the sim carries along its own curve, D-272): it
              prints that curve as [[s, m], ...] for the sim;
              "frames": [first, last] to keep part of a clip, zero-based
              relative to the source action's first frame}}

Every rig is Mixamo's (same bones), but each upload binds in its own pose, so
clips are retargeted in world space: each bone turns from its rest the way the
clip's bone turns from its own, after first lining its rest up with the clip's
(joint to joint: an A-pose rig takes T-pose clips with its arms where the
clip has them, not 55 degrees off). The hips' travel is scaled from the clip's
body to this one.
Prints each clip's length, its travel and, for in-place loops, the speed the
sim should move at so the feet don't slide.
"""
import json
import os
import sys

import bpy
import math
from mathutils import Matrix, Vector

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")


def short(n):
    return n.split(":")[-1].replace("mixamorig_", "")


def armatures():
    return [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]


def load_source(src):
    """Imports a clip's source; returns (armature, action, new objects)."""
    keep = set(bpy.context.scene.objects)
    before = set(bpy.data.actions)
    path, _, action = src.partition("#")
    path = os.path.join(ROOT, path)
    if path.lower().endswith(".blend"):
        # A packed catalog shares one source skeleton across many actions.
        if path not in catalogs:
            with bpy.data.libraries.load(path) as (available, data):
                data.objects = available.objects
                data.actions = available.actions
                labels = list(available.actions)
            rig, = data.objects
            bpy.context.scene.collection.objects.link(rig)
            rig.animation_data_create()
            catalogs[path] = rig, dict(zip(labels, data.actions))
        rig, actions = catalogs[path]
        act = actions[action]
        rig.animation_data.action = act
        rig.animation_data.action_slot = act.slots[0]
        bpy.context.view_layer.update()
        return rig, act, [], []
    if path.lower().endswith(".fbx"):
        bpy.ops.import_scene.fbx(filepath=path)
    else:
        bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.context.scene.objects if o not in keep]
    arm = next(o for o in new if o.type == "ARMATURE")
    if action:
        act = next(a for a in bpy.data.actions if a not in before and a.name.split("|")[0] == action)
    else:
        act = arm.animation_data.action
    arm.animation_data_create()
    arm.animation_data.action = act
    if hasattr(arm.animation_data, "action_slot") and act.slots:
        arm.animation_data.action_slot = act.slots[0]
    return arm, act, new, [a for a in bpy.data.actions if a not in before]


catalogs = {}


def main(prepare_export=None):
    spec_path = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
    with open(spec_path, encoding="utf-8") as fh:
        spec = json.load(fh)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    source = os.path.join(ROOT, spec["body"])
    if source.lower().endswith(".fbx"):
        bpy.ops.import_scene.fbx(filepath=source, use_anim=False)
    else:
        bpy.ops.import_scene.gltf(filepath=source)
    body = armatures()[0]
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and (o.parent == body or any(m.type == "ARMATURE" for m in o.modifiers))]
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH" and o not in meshes]:
        bpy.data.objects.remove(o)
    if "materials" in spec:
        keep = set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, spec["materials"]))
        donors = set(bpy.context.scene.objects) - keep
        donor, = [o.data for o in donors if o.type == "MESH"]
        target, = [o.data for o in meshes]
        def layout(mesh):
            mesh.calc_loop_triangles()
            uv = mesh.uv_layers.active.data
            return sorted(sorted(tuple(round(x, 4) for x in uv[i].uv) for i in t.loops)
                          for t in mesh.loop_triangles)
        if len(donor.materials) != 1 or layout(donor) != layout(target):
            raise ValueError("Expected one material with matching UV triangles")
        target.materials.clear()
        target.materials.append(donor.materials[0])
        for obj in donors:
            bpy.data.objects.remove(obj, do_unlink=True)
    if body.animation_data:
        body.animation_data.action = None
        for t in list(body.animation_data.nla_tracks):
            body.animation_data.nla_tracks.remove(t)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    for pb in body.pose.bones:
        pb.matrix_basis.identity()
    # Transforms applied: the armature at identity, metres, z up.
    for o in [body] + meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.context.view_layer.update()
    lo = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
    body.location.z -= lo   # feet on the ground
    bpy.context.view_layer.update()
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    bpy.context.view_layer.update()
    # Textures down to tex_max.
    cap = int(spec.get("tex_max", 2048))
    for im in bpy.data.images:
        if im.size[0] > cap or im.size[1] > cap:
            k = cap / max(im.size[0], im.size[1])
            print("ENEMY texture", im.name, tuple(im.size), "->", int(im.size[0] * k), int(im.size[1] * k))
            im.scale(int(im.size[0] * k), int(im.size[1] * k))

    tb = {short(b.name): body.pose.bones[b.name] for b in body.data.bones}
    t_hips = tb["Hips"]
    t_hips_h = t_hips.bone.head_local.z
    hips_rest = t_hips.bone.matrix_local.to_3x3()
    head_top = max((v.co.z for o in meshes for v in o.data.vertices))
    print("ENEMY body", spec["body"], "height %.3f m, hips %.3f m" % (head_top, t_hips_h))
    sc = bpy.context.scene
    made = []
    for clip, c in spec["clips"].items():
        src, act, new, new_actions = load_source(c["src"])
        sb = {short(b.name): src.pose.bones[b.name] for b in src.data.bones}
        worst = 0.0
        for n, pb in tb.items():
            if n in sb:
                r1 = (body.matrix_world @ pb.bone.matrix_local).to_quaternion()
                r2 = (src.matrix_world @ sb[n].bone.matrix_local).to_quaternion()
                a = r1.rotation_difference(r2).angle
                worst = max(worst, min(a, 2 * math.pi - a))
        def leg(arm, bs):   # hip joint to knee to ankle, world metres: the bodies' scale, whatever
            W = arm.matrix_world   # their origins (glTF bone tails are guesses: joints only)
            j = [W @ bs[n].bone.head_local for n in ("LeftUpLeg", "LeftLeg", "LeftFoot")]
            return (j[1] - j[0]).length + (j[2] - j[1]).length
        ratio = leg(body, tb) / leg(src, sb)            # the clip's body to this one
        fps = sc.render.fps
        f0, f1 = (int(round(v)) for v in act.frame_range)
        source_start = f0
        if "frames" in c:
            first, last = c["frames"]
            if not 0 <= first < last <= f1 - f0:
                raise ValueError(f"{clip}: invalid source frame range {c['frames']}")
            f0, f1 = f0 + first, f0 + last
        hips_w = []
        for f in range(f0, f1 + 1):
            sc.frame_set(f)
            hips_w.append((src.matrix_world @ sb["Hips"].head) * ratio)
        root_origin = hips_w[0]
        if c.get("root") and f0 != source_start:
            sc.frame_set(source_start)
            root_origin = (src.matrix_world @ sb["Hips"].head) * ratio
        travel = hips_w[-1] - hips_w[0]
        travel.z = 0.0
        secs = (f1 - f0) / fps
        out = bpy.data.actions.new(clip)
        body.animation_data_create()
        body.animation_data.action = out
        # Parents before children, so each bone's world pose builds on its parent's.
        order = []
        def walk(b):
            order.append(b)
            for ch in b.children:
                walk(ch)
        for b in body.data.bones:
            if b.parent is None:
                walk(b)
        names = [short(b.name) for b in order if short(b.name) in sb]
        s_rest = {n: (src.matrix_world @ sb[n].bone.matrix_local).to_quaternion() for n in names}
        t_rest = {n: tb[n].bone.matrix_local.to_quaternion() for n in names}
        # Rest alignment: turn each of our bones so it points (joint to its
        # main child's joint) the way the clip's bone does at rest.
        def main_child(bone):
            kids = [short(c.name) for c in bone.children if short(c.name) in sb]
            for want in ("Spine", "Neck", "Head", "Middle1"):
                for k in kids:
                    if k.startswith(want) or k.endswith(want):
                        return k
            return kids[0] if kids else None
        for n in names:
            ch = main_child(tb[n].bone)
            if ch is None:
                continue
            d_t = (tb[ch].bone.head_local - tb[n].bone.head_local).normalized()
            Ws = src.matrix_world
            d_s = ((Ws @ sb[ch].bone.head_local) - (Ws @ sb[n].bone.head_local)).normalized()
            t_rest[n] = d_t.rotation_difference(d_s) @ t_rest[n]
        for pb in tb.values():
            pb.rotation_mode = "QUATERNION"
        for f in range(f0, f1 + 1):
            sc.frame_set(f)
            s_pose = {n: (src.matrix_world @ sb[n].matrix).to_quaternion() for n in names}
            for n in names:
                pb = tb[n]
                rot = s_pose[n] @ s_rest[n].inverted() @ t_rest[n]   # world rotation for ours
                if n == "Hips":
                    pos = hips_w[f - f0].copy()
                    if "drift" in c:
                        start, end = c["drift"]
                        pos.y = start + (end - start) * (pos.y - hips_w[0].y) / travel.y
                        pos.x -= hips_w[0].x + travel.x * (f - f0) / (f1 - f0)
                    elif c.get("inplace"):
                        pos -= travel * ((f - f0) / max(f1 - f0, 1))
                    elif c.get("root"):   # its travel on the floor, as it goes
                        pos -= Vector((pos.x - root_origin.x, pos.y - root_origin.y, 0.0))
                else:
                    pos = pb.matrix.to_translation()
                if c["src"].partition("#")[0].endswith(".blend"):
                    # Packed clips share this exact bind pose. Copy local rotations
                    # directly to avoid evaluating the whole scene per joint.
                    if worst > 0.001 or abs(ratio - 1) > 0.001:
                        raise ValueError(f"Packed clips require matching rest transforms: {worst=} {ratio=}")
                    pb.rotation_quaternion = sb[n].matrix_basis.to_quaternion()
                    if n == "Hips":
                        pb.location = pb.bone.matrix_local.inverted() @ pos
                else:
                    pb.matrix = Matrix.Translation(pos) @ rot.to_matrix().to_4x4()
                    bpy.context.view_layer.update()
                pb.keyframe_insert("rotation_quaternion", frame=f - f0)
                if n == "Hips":
                    pb.keyframe_insert("location", frame=f - f0)
        for pb in tb.values():
            pb.matrix_basis.identity()
        made.append(out)
        line = "ENEMY clip %-14s %5.2f s, rest mismatch %.1f deg, travel %.2f m" % (clip, secs, worst * 57.3, travel.length)
        if c.get("inplace"):
            line += ", in place: move at %.3f m/s" % (travel.length / max(secs, 1e-3))
        print(line)
        if c.get("root"):   # the travel the sim carries it along (its way: the whole travel's)
            way = Vector((travel.x, travel.y, 0.0)).normalized() if travel.length > 1e-4 else Vector((0, -1, 0))
            step = max(1, (f1 - f0) // 24)
            curve = [[round((f - f0) / sc.render.fps, 3), round((hips_w[f - f0] - hips_w[0]).dot(way), 3)] for f in list(range(f0, f1 + 1, step)) + [f1]]
            print("ENEMY root %s %s" % (clip, json.dumps(curve)))
        for o in new:
            bpy.data.objects.remove(o, do_unlink=True)
        for a in new_actions:
            bpy.data.actions.remove(a)
        out.name = clip   # (a source's own action of the same name took it first)
    body.animation_data.action = None
    for act in made:
        tr = body.animation_data.nla_tracks.new()
        tr.name = act.name
        tr.strips.new(act.name, 0, act)
    if prepare_export:
        meshes.extend(prepare_export(body, made))
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    for o in meshes:
        o.select_set(True)
    out = os.path.join(ROOT, spec["out"])
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True,
                              export_animation_mode="NLA_TRACKS", export_image_format="AUTO")
    print("ENEMY wrote", os.path.abspath(out), "%.1f MB" % (os.path.getsize(out) / 1e6))


if __name__ == "__main__":
    main()
