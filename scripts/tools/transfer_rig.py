"""Rigs a textured model with the skeleton and weights of a rigged copy of the
same model (D-013). Image-to-3D tools give a textured mesh; Mixamo gives a
rigged one without its textures. This puts the two together.

    blender --background --python scripts/tools/transfer_rig.py -- <rigged.fbx> <textured.glb> <out.glb>

- Bakes the rigged mesh into its rest pose, so its shape is the one the bones
  are bound in.
- Fits the textured mesh onto it (scale and offset from the bounds) and
  reports how far apart the two surfaces are.
- Copies the vertex groups across by nearest surface and binds the textured
  mesh to the armature.
- `--mirror-torso=Left` (or Right) after the three paths: the torso's weights
  on the other side are replaced by that side's, mirrored (D-122). For an
  auto-rig that weighted one side of the chest to its arm: the good side's
  weights are taken at the mirrored spot, with Left and Right bones swapped.
  From the spine to the neck, inside the shoulder joints; it fades out over
  the last quarter of the way to the shoulder, so the arm keeps its own.
"""
import bpy, sys, os
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def bounds(o):
    pts = [o.matrix_world @ v.co for v in o.data.vertices]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def mirror_torso(arm, tex, good):
    bad = "Right" if good == "Left" else "Left"
    W = arm.matrix_world
    J = {b.name.split(":")[-1]: W @ b.head_local for b in arm.data.bones}
    mid = J["Spine"].x
    reach = abs(J[bad + "Arm"].x - mid)          # the middle to the shoulder joint
    lo, hi = J["Spine"].z, J["Neck"].z
    sign = 1.0 if J[bad + "Arm"].x > mid else -1.0
    names = {g.index: g.name for g in tex.vertex_groups}
    index = {g.name: g.index for g in tex.vertex_groups}

    def other(n):   # the same bone on the other side
        for a, b in ((good, bad), (bad, good)):
            if a in n:
                return n.replace(a, b)
        return n

    own = [{names[g.group]: g.weight for g in v.groups} for v in tex.data.vertices]
    bvh = BVHTree.FromObject(tex, bpy.context.evaluated_depsgraph_get())
    polys = tex.data.polygons
    changed = 0
    moved = 0.0
    for v in tex.data.vertices:
        side = (v.co.x - mid) * sign
        if side <= 0.0 or side >= reach or not (lo < v.co.z < hi):
            continue
        keep = min(max((side / reach - 0.75) / 0.25, 0.0), 1.0)   # 0 on the chest, 1 at the shoulder joint
        keep = keep * keep * (3.0 - 2.0 * keep)
        at = Vector((2.0 * mid - v.co.x, v.co.y, v.co.z))
        hit = bvh.find_nearest(at)
        if hit[0] is None:
            continue
        # The weights at the mirrored spot: its face's corners, nearer ones counting more.
        acc = {}
        total = 0.0
        for vi in polys[hit[2]].vertices:
            k = 1.0 / max((tex.data.vertices[vi].co - hit[0]).length, 1e-6)
            total += k
            for n, w in own[vi].items():
                acc[other(n)] = acc.get(other(n), 0.0) + w * k
        new = {n: w / total * (1.0 - keep) for n, w in acc.items()}
        for n, w in own[v.index].items():
            new[n] = new.get(n, 0.0) + w * keep
        arm_before = sum(w for n, w in own[v.index].items() if bad + "Arm" in n or bad + "ForeArm" in n or bad + "Hand" in n)
        arm_after = sum(w for n, w in new.items() if bad + "Arm" in n or bad + "ForeArm" in n or bad + "Hand" in n)
        moved += max(arm_before - arm_after, 0.0)
        for g in list(v.groups):
            tex.vertex_groups[g.group].remove([v.index])
        for n, w in new.items():
            if w > 1e-4 and n in index:
                tex.vertex_groups[index[n]].add([v.index], w, "REPLACE")
        changed += 1
    print("mirror torso: %d vertices on the %s side take the %s side's weights; %.2f of arm weight taken off the chest" % (changed, bad.lower(), good.lower(), moved))


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    rigged, textured, out = (os.path.abspath(a) for a in args[:3])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=rigged, ignore_leaf_bones=False)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    grey = next(o for o in bpy.data.objects if o.type == "MESH")
    if arm.animation_data:
        arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.matrix_basis.identity()
    bpy.context.view_layer.update()

    # The grey mesh as the bones deform it at rest, with its weights, in world space.
    dg = bpy.context.evaluated_depsgraph_get()
    src = bpy.data.meshes.new_from_object(grey.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    src.transform(grey.matrix_world)
    ref = bpy.data.objects.new("ref", src)
    bpy.context.collection.objects.link(ref)
    for g in grey.vertex_groups:
        ref.vertex_groups.new(name=g.name)
    for v in grey.data.vertices:
        for g in v.groups:
            ref.vertex_groups[g.group].add([v.index], g.weight, "REPLACE")

    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=textured)
    tex = next(o for o in set(bpy.data.objects) - before if o.type == "MESH")
    # Bake the textured mesh's own transform, then fit it to the reference's bounds.
    tex.data.transform(tex.matrix_world)
    tex.matrix_world.identity()
    if tex.parent:
        tex.parent = None
    rlo, rhi = bounds(ref)
    tlo, thi = bounds(tex)
    k = (rhi.z - rlo.z) / (thi.z - tlo.z)
    rc, tc = (rlo + rhi) / 2, (tlo + thi) / 2
    for v in tex.data.vertices:
        v.co = (v.co - Vector((tc.x, tc.y, tlo.z))) * k + Vector((rc.x, rc.y, rlo.z))
    # How well do they line up?
    bvh = BVHTree.FromObject(ref, bpy.context.evaluated_depsgraph_get())
    dists = sorted(bvh.find_nearest(v.co)[3] for v in tex.data.vertices)
    height = rhi.z - rlo.z
    print("fit: scale %.4f, median gap %.4f%%, 99th %.4f%% of height" % (
        k, 100 * dists[len(dists) // 2] / height, 100 * dists[int(len(dists) * 0.99)] / height))

    # Weights across, by nearest surface.
    for g in ref.vertex_groups:
        tex.vertex_groups.new(name=g.name)
    dt = tex.modifiers.new("weights", "DATA_TRANSFER")
    dt.object = ref
    dt.use_vert_data = True
    dt.data_types_verts = {"VGROUP_WEIGHTS"}
    dt.vert_mapping = "POLYINTERP_NEAREST"
    dt.layers_vgroup_select_src = "ALL"
    dt.layers_vgroup_select_dst = "NAME"
    bpy.context.view_layer.objects.active = tex
    bpy.ops.object.modifier_apply(modifier=dt.name)

    good = next((a.split("=")[1] for a in args[3:] if a.startswith("--mirror-torso=")), "")
    if good:
        mirror_torso(arm, tex, good)

    # The rest pose becomes the bind pose of the textured mesh.
    bpy.data.objects.remove(grey)
    bpy.data.objects.remove(ref)
    tex.parent = arm
    tex.matrix_parent_inverse = arm.matrix_world.inverted()
    mod = tex.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    tex.name = "body"
    for o in list(bpy.data.objects):
        if o not in (arm, tex):
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    tex.select_set(True)
    bpy.ops.export_scene.gltf(filepath=out, use_selection=True, export_format="GLB",
                              export_skins=True, export_animations=False, export_yup=True)
    print("wrote", out)


main()
