"""Splits a Mixamo-rigged character into swappable body parts (D-013).

    blender --background --python scripts/tools/split_parts.py -- <in.fbx|glb> <out_dir> [height_m] [--cloth <spec.json>] [--tex-max <px>]

- Scales the character to `height_m` (default 1.7) standing on the ground.
- Gives every face to one part by its vertices' bone weights: head, torso,
  arm_l, arm_r, leg_l, leg_r. Each part keeps every vertex group, so it stays
  skinned to the same skeleton as the others.
- Exports <out_dir>/full.gltf (the whole body) and <out_dir>/<part>.gltf (each
  with the skeleton; images shared in <out_dir>/textures/), plus preview.png
  with the parts coloured.
- With --cloth, first gives the character's loose cloth its own bone chains
  (cloth_rig.py, D-044) so the game can swing it with spring bones.
- With --share-textures <character_dir>, reuse byte-identical maps from that character.
Nothing in the input file changes.

The kunoichi:
    ... split_parts.py -- assets/source/characters/kunoichi_rigged.glb assets/models/characters/kunoichi --cloth assets/source/characters/kunoichi_cloth.json
"""
import bpy, bmesh, sys, os, math
from mathutils import Vector

PARTS = {
    "head": ["Neck", "Head", "HeadTop_End"],
    "torso": ["Hips", "Spine", "Spine1", "Spine2", "LeftShoulder", "RightShoulder"],
    "arm_l": ["LeftArm", "LeftForeArm", "LeftHand"],
    "arm_r": ["RightArm", "RightForeArm", "RightHand"],
    "leg_l": ["LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "LeftToe_End"],
    "leg_r": ["RightUpLeg", "RightLeg", "RightFoot", "RightToeBase", "RightToe_End"],
}
COLOURS = {"head": (1, 0.8, 0.2, 1), "torso": (0.3, 0.6, 1, 1), "arm_l": (1, 0.3, 0.3, 1), "arm_r": (0.3, 1, 0.4, 1),
           "leg_l": (0.8, 0.4, 1, 1), "leg_r": (1, 0.55, 0.2, 1)}


CLOTH_PARTS = {}   # cloth chain bone -> part (filled by --cloth)


def part_of_bone(name):
    if name in CLOTH_PARTS:
        return CLOTH_PARTS[name]
    if name.startswith("Band") and "_" in name:
        return "head"
    short = name.split(":")[-1]
    for part, bones in PARTS.items():
        for b in bones:
            if short == b or (short.startswith(b) and ("Hand" in b)):
                return part
    return "torso"


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    cloth = None
    if "--cloth" in args:
        i = args.index("--cloth")
        cloth = os.path.abspath(args[i + 1])
        args = args[:i] + args[i + 2:]
    tex_max = 0   # --tex-max: no image larger than this on a side (D-259; 4096 for the main character)
    if "--tex-max" in args:
        i = args.index("--tex-max")
        tex_max = int(args[i + 1])
        args = args[:i] + args[i + 2:]
    src, out = os.path.abspath(args[0]), os.path.abspath(args[1])
    if "--share-textures" in args:
        import tempfile
        from pathlib import Path
        i = args.index("--share-textures")
        shared = Path(args[i + 1]).resolve()
        del args[i:i + 2]
        os.makedirs(out, exist_ok=True)
        with tempfile.TemporaryDirectory(dir=out, prefix=".parts-") as stage:
            _split(src, stage, args, cloth, tex_max)
            _publish_parts(Path(stage), Path(out), shared)
    else:
        _split(src, out, args, cloth, tex_max)


def _publish_parts(stage, out, shared):
    import filecmp
    import json
    import shutil
    from pathlib import Path

    (out / "textures").mkdir(parents=True, exist_ok=True)
    maps = {}
    for path in stage.glob("textures/*"):
        uri = path.relative_to(stage).as_posix()
        other = shared / uri
        if other.is_file() and filecmp.cmp(path, other, shallow=False):
            maps[uri] = Path(os.path.relpath(other, out)).as_posix()
        else:
            shutil.copyfile(path, out / uri)
    for path in stage.glob("*.gltf"):
        data = json.loads(path.read_bytes())
        for image in data.get("images", []):
            if image.get("uri") in maps:
                image["uri"] = maps[image["uri"]]
        (out / path.name).write_text(json.dumps(data, separators=(",", ":")), encoding="utf8")
    for path in [*stage.glob("*.bin"), stage / "preview.png"]:
        shutil.copyfile(path, out / path.name)


def _split(src, out, args, cloth, tex_max):
    height = float(args[2]) if len(args) > 2 else 1.7
    os.makedirs(out, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if src.lower().endswith(".fbx"):
        bpy.ops.import_scene.fbx(filepath=src, ignore_leaf_bones=False)
    else:
        bpy.ops.import_scene.gltf(filepath=src)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    # Only meshes bound to the armature: Blender's glTF import also adds a
    # loose "Icosphere" as a bone display shape, which is not part of the body.
    meshes = [o for o in bpy.data.objects if o.type == "MESH"
              and (o.parent == arm or any(m.type == "ARMATURE" for m in o.modifiers))]
    for o in [o for o in bpy.data.objects if o.type == "MESH" and o not in meshes]:
        bpy.data.objects.remove(o)
    # The rest pose only: no animation comes along.
    if arm.animation_data:
        arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.matrix_basis.identity()
    bpy.context.view_layer.update()
    for im in bpy.data.images:
        if tex_max and max(im.size) > tex_max:
            k = tex_max / max(im.size)
            print("image %s %dx%d -> %dx%d" % (im.name, im.size[0], im.size[1], int(im.size[0] * k), int(im.size[1] * k)))
            im.scale(int(im.size[0] * k), int(im.size[1] * k))

    # Scale to height, feet on the ground; then apply the scale everywhere.
    lo = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
    hi = max((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
    k = height / (hi - lo)
    arm.scale = arm.scale * k
    bpy.context.view_layer.update()
    lo = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
    arm.location.z -= lo
    bpy.context.view_layer.update()
    for o in [arm] + meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    print("height", round(height, 3), "scale", round(k, 4))

    # One mesh: join if the file has several.
    if len(meshes) > 1:
        bpy.ops.object.select_all(action="DESELECT")
        for o in meshes:
            o.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.join()
    body = meshes[0]
    body.name = "body"

    if cloth:
        import json
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import cloth_rig
        with open(cloth, encoding="utf-8") as fh:
            spec = json.load(fh)
        hips = next(b.name for b in arm.data.bones if b.name.endswith("Hips"))
        CLOTH_PARTS.update(cloth_rig.rig(arm, body, spec, hips[:-4]))

    if os.path.basename(src) == "kunoichi_rigged.glb":
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import finger_rig
        finger_rig.rig(arm, body)

    # The full body first.
    _export(arm, [body], os.path.join(out, "full.glb"))

    # Each face to the part with the most weight on its vertices.
    group_part = {g.index: part_of_bone(g.name) for g in body.vertex_groups}
    vert_part = []
    for v in body.data.vertices:
        score = {}
        for g in v.groups:
            p = group_part.get(g.group, "torso")
            score[p] = score.get(p, 0.0) + g.weight
        vert_part.append(max(score, key=score.get) if score else "torso")
    face_part = []
    for f in body.data.polygons:
        score = {}
        for vi in f.vertices:
            score[vert_part[vi]] = score.get(vert_part[vi], 0) + 1
        face_part.append(max(score, key=score.get))

    counts = {}
    for part in PARTS:
        bpy.ops.object.select_all(action="DESELECT")
        dup = body.copy()
        dup.data = body.data.copy()
        dup.name = part
        bpy.context.collection.objects.link(dup)
        bm = bmesh.new()
        bm.from_mesh(dup.data)
        bm.faces.ensure_lookup_table()
        drop = [f for f in bm.faces if face_part[f.index] != part]
        bmesh.ops.delete(bm, geom=drop, context="FACES")
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        bm.to_mesh(dup.data)
        bm.free()
        counts[part] = len(dup.data.polygons)
        if os.path.basename(src) == "noor_third_rigged.glb" and part in ("leg_l", "leg_r"):
            # The live skeleton supplies the flexion angle independently per leg.
            side = "Left" if part == "leg_l" else "Right"
            pivot = arm.matrix_world @ arm.data.bones["mixamorig:" + side + "Leg"].head_local
            dup.shape_key_add(name="Basis")
            bend = dup.shape_key_add(name="KneeFlex")
            for point in bend.data:
                delta = point.co - pivot
                h = delta.z - .14 * (abs(point.co.x) - abs(pivot.x))
                t = max(0., 1. - abs(h) / .094)
                w = t * t * (3. - 2. * t)
                # Counter the loss of depth under linear skinning, with
                # less expansion inside the crease than over the patella.
                point.co.y += w * (min(delta.y, 0.) * .45 + max(delta.y, 0.) * .15)
                point.co.x += w * delta.x * .10
        _export(arm, [dup], os.path.join(out, part + ".glb"))
        mat = bpy.data.materials.new(part)
        mat.diffuse_color = COLOURS[part]
        dup.data.materials.clear()
        dup.data.materials.append(mat)
    print("faces per part", counts)
    body.hide_render = True
    _preview(os.path.join(out, "preview.png"), height)


## Parts are .gltf + .bin with their images in one shared textures/ folder,
## so a character's textures are stored once, not in every part.
def _export(arm, objs, path):
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path.replace(".glb", ".gltf"), use_selection=True, export_format="GLTF_SEPARATE",
                              export_texture_dir="textures", export_skins=True, export_animations=False, export_yup=True)


def _preview(path, height):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "MATERIAL"
    sc.render.resolution_x, sc.render.resolution_y = 1400, 900
    sc.world = bpy.data.worlds.new("w")
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = height * 1.15 * 1400 / 900   # (ortho scale is across the wider side)
    sc.collection.objects.link(cam)
    sc.camera = cam
    a = math.radians(25)
    cam.location = Vector((5 * math.sin(a), -5 * math.cos(a), height * 0.5))
    cam.rotation_euler = (math.radians(90), 0, a)
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


main()
