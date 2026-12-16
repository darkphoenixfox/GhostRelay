"""Mounts a weapon model on a rigged body's bones (D-272): each copy is bound
wholly to one bone, so it moves with it in every clip.

    blender --background --python scripts/tools/mount_weapon.py -- <rigged.glb> <weapon.glb> <out.glb> <mounts.json> [--look=<png>]

mounts.json: {"scale": s, "mounts": [{"bone": "LeftForeArm", "to": "LeftHand",
  "at": a, "up": u, "out": o, "roll": deg}, ...]}
- The weapon's long axis is its own X, its tip at -X, its top +Z (as the
  termininja's sword comes).
- Its tip points from `bone` toward `to`; its +X end sits `at` metres from the
  bone's joint along that way (negative: behind it); `up` lifts it off the
  bone along the world's up, `out` moves it along the bone's side (away from
  the body's middle), `roll` turns it about its own length.
- --look renders the result from the front (orthographic) to compare with a
  reference drawing.
"""
import bpy, sys, os, json, math
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
look = next((a.split("=", 1)[1] for a in argv if a.startswith("--look=")), "")
argv = [a for a in argv if not a.startswith("--")]
rigged, weapon, out, spec_path = argv[:4]
spec = json.load(open(spec_path))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=rigged)
arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
body_meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
cx = sum((o.matrix_world @ Vector(c)).x for o in body_meshes for c in o.bound_box) / (8 * len(body_meshes))


def bone(name):
    return next(b for b in arm.data.bones if b.name.split(":")[-1].replace("mixamorig_", "") == name)


s = float(spec.get("scale", 1.0))
for m in spec["mounts"]:
    keep = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=weapon)
    parts = [o for o in bpy.context.scene.objects if o not in keep and o.type == "MESH"]
    for o in [o for o in bpy.context.scene.objects if o not in keep and o.type != "MESH"]:
        for c in o.children:
            mw = c.matrix_world.copy()
            c.parent = None
            c.matrix_world = mw
        bpy.data.objects.remove(o)
    b = bone(m["bone"])
    joint = arm.matrix_world @ b.head_local
    toward = (arm.matrix_world @ bone(m["to"]).head_local - joint).normalized()
    up = Vector((0, 0, 1))
    up = (up - toward * up.dot(toward)).normalized()
    side = toward.cross(up)
    if (joint.x - cx) * side.x < 0:
        side = -side
    # Its own axes: -X along `toward`, +Z along `up`, then turned about its length.
    xa = -toward
    za = up
    ya = za.cross(xa)
    rot = Matrix((xa, ya, za)).transposed().to_4x4() @ Matrix.Rotation(math.radians(m.get("roll", 0.0)), 4, "X")
    xmax = max(c[0] for o in parts for c in o.bound_box) * s
    origin = joint + toward * (m.get("at", 0.0) + xmax) + up * m.get("up", 0.0) + side * m.get("out", 0.0)
    place = Matrix.Translation(origin) @ rot @ Matrix.Scale(s, 4)
    for o in parts:
        o.matrix_world = place @ o.matrix_world
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        o.select_set(False)
        g = o.vertex_groups.new(name=b.name)
        g.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
        o.parent = arm
        o.matrix_parent_inverse = arm.matrix_world.inverted()
        md = o.modifiers.new("Armature", "ARMATURE")
        md.object = arm
        o.name = "weapon_" + m["bone"]
    print("MOUNT", m["bone"], "joint", tuple(round(v, 3) for v in joint), "tip", tuple(round(v, 3) for v in origin + toward * (xmax * 2)))

if look:
    sc = bpy.context.scene
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else engines[0]
    sc.render.resolution_x, sc.render.resolution_y = 1360, 765
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 1.2
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    pts = [o.matrix_world @ Vector(c) for o in bpy.context.scene.objects if o.type == "MESH" for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    mid = (lo + hi) / 2
    front = -1.0 if spec.get("faces", "-y") == "-y" else 1.0
    cam.location = (mid.x, mid.y + front * 5, mid.z)
    cam.rotation_euler = (math.radians(90), 0, 0 if front < 0 else math.pi)
    cam.data.ortho_scale = max(hi.x - lo.x, (hi.z - lo.z) * 1360 / 765) * 1.1
    sc.render.filepath = look
    bpy.ops.render.render(write_still=True)

for o in bpy.context.scene.objects:
    o.select_set(o.type in ("MESH", "ARMATURE"))
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_animations=False)
print("wrote", out)
