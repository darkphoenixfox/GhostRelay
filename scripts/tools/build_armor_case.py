"""Builds the armor case for the game from the director's model (D-121).

    blender --background --python scripts/tools/build_armor_case.py -- assets/source/items/armor_container.glb assets/models/items/armor_case.glb [preview.png]

- The source is 3.5 million triangles with 4K textures: it is reduced to
  TRIS triangles and 2K textures.
- It has no glass in its front opening. The opening is found by looking into
  the front (rays on a grid: where they go deeper than the frame), and a pane
  of blue glass, object "glass", is set just behind the frame's face. Its
  texture carries faint diagonal streaks, the look of a reflection, since the
  game's rooms have nothing for it to mirror.
- Feet on the floor, centred, front to -Y (the game's +Z).
"""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

TRIS = 60000
TEX = 2048
GLASS = (0.10, 0.45, 0.95)   # its blue
GLASS_ALPHA = 0.16

a = sys.argv[sys.argv.index("--") + 1:]
src, out = os.path.abspath(a[0]), os.path.abspath(a[1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
body = next(o for o in bpy.data.objects if o.type == "MESH")
bpy.context.view_layer.objects.active = body
body.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
n0 = len(body.data.polygons)
mod = body.modifiers.new("d", "DECIMATE")
mod.ratio = TRIS / max(n0, 1)
bpy.ops.object.modifier_apply(modifier=mod.name)
co = np.array([v.co[:] for v in body.data.vertices])
lo, hi = co.min(0), co.max(0)
off = Vector((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2]))
body.data.transform(__import__("mathutils").Matrix.Translation(off))
body.data.update()
lo, hi = Vector(lo) + off, Vector(hi) + off
print("CASE tris %d -> %d, size %.3f x %.3f x %.3f m" % (n0, len(body.data.polygons), hi.x - lo.x, hi.y - lo.y, hi.z - lo.z))
for im in bpy.data.images:
    if max(im.size[:]) > TEX:
        k = TEX / max(im.size[:])
        im.scale(int(im.size[0] * k), int(im.size[1] * k))
# Each texture as a fresh PNG: the source's JPEG is one Godot cannot read, and
# the exporter writes an image in the format it came in.
for n in [n for m in bpy.data.materials if m.use_nodes for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image]:
    old = n.image
    new = bpy.data.images.new(old.name + "_png", old.size[0], old.size[1], alpha=False)
    new.colorspace_settings.name = old.colorspace_settings.name
    buf = np.empty(old.size[0] * old.size[1] * 4, dtype=np.float32)
    old.pixels.foreach_get(buf)
    new.pixels.foreach_set(buf)
    new.file_format = "PNG"
    new.pack()
    n.image = new
body.name = "case"

# The opening: rays into the front (-Y side, going +Y).
dg = bpy.context.evaluated_depsgraph_get()
bvh = BVHTree.FromObject(body, dg)
N = 160
xs = np.linspace(lo.x, hi.x, N)
zs = np.linspace(lo.z, hi.z, N)
depth = np.full((N, N), np.nan)
for i, x in enumerate(xs):
    for j, z in enumerate(zs):
        hit = bvh.ray_cast(Vector((x, lo.y - 1.0, z)), Vector((0, 1, 0)))
        if hit[0] is not None:
            depth[j, i] = hit[0].y - lo.y
deep = depth > 0.10 * (hi.y - lo.y) + 0.02   # further in than the frame
cols = np.where(deep.mean(0) > 0.5)[0]
rows = np.where(deep.mean(1) > 0.35)[0]
x0, x1, z0, z1 = xs[cols.min()], xs[cols.max()], zs[rows.min()], zs[rows.max()]
frame = np.nanmedian(depth[~deep & ~np.isnan(depth)])
inner = deep.copy()
inner[:, :cols.min()] = False
inner[:, cols.max() + 1:] = False
near_in = np.nanpercentile(depth[inner], 2)   # the nearest thing inside (the armor)
pad = (xs[1] - xs[0]) * 1.5
y = lo.y + min(frame + 0.035, (frame + near_in) / 2)
print("CASE opening x %.3f..%.3f z %.3f..%.3f, frame face %.3f m in, nearest inside %.3f m; glass %.3f m in" % (x0, x1, z0, z1, frame, near_in, y - lo.y))

# Its texture: blue, with soft diagonal streaks a little more opaque and lighter.
W, H = 256, 512
u, v = np.meshgrid(np.linspace(0, 1, W), np.linspace(0, 1, H))
d = u * 0.55 + v
streak = np.exp(-((d - 0.55) / 0.05) ** 2) * 0.9 + np.exp(-((d - 0.72) / 0.02) ** 2) * 0.6 + np.exp(-((d - 1.15) / 0.08) ** 2) * 0.5
streak = np.clip(streak, 0, 1) * 0.30
px = np.zeros((H, W, 4), dtype=np.float32)
for c in range(3):
    px[..., c] = GLASS[c] + (1.0 - GLASS[c]) * streak * 1.6
px[..., :3] = np.clip(px[..., :3], 0, 1)
px[..., 3] = np.clip(GLASS_ALPHA + streak * 0.55 + (1 - v) * 0.05, 0, 1)
img = bpy.data.images.new("glass", W, H, alpha=True)
img.pixels = px.ravel()
img.pack()

me = bpy.data.meshes.new("glass")
me.from_pydata([(x0 - pad, y, z0 - pad), (x1 + pad, y, z0 - pad), (x1 + pad, y, z1 + pad), (x0 - pad, y, z1 + pad)], [], [(0, 1, 2, 3)])
uv = me.uv_layers.new()
for l, t in zip(uv.data, [(0, 0), (1, 0), (1, 1), (0, 1)]):
    l.uv = t
glass = bpy.data.objects.new("glass", me)
bpy.context.scene.collection.objects.link(glass)
mat = bpy.data.materials.new("glass")
mat.use_nodes = True
nt = mat.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image = img
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
bsdf.inputs["Roughness"].default_value = 0.05
bsdf.inputs["Metallic"].default_value = 0.3
if hasattr(mat, "blend_method"):
    mat.blend_method = "BLEND"
if hasattr(mat, "surface_render_method"):
    mat.surface_render_method = "BLENDED"
me.materials.append(mat)

os.makedirs(os.path.dirname(out), exist_ok=True)
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True)
glass.select_set(True)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_image_format="AUTO")
print("CASE wrote", out, "%.1f MB" % (os.path.getsize(out) / 1e6))

if len(a) > 2:
    sc = bpy.context.scene
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    sc.world = w
    w.node_tree.nodes["Background"].inputs[1].default_value = 6.0
    sc.render.resolution_x = sc.render.resolution_y = 900
    try:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    except TypeError:
        sc.render.engine = "BLENDER_EEVEE"
    c = Vector((0, 0, hi.z / 2))
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    sc.collection.objects.link(cam)
    cam.location = c + Vector((-1.6, -3.6, 0.7))
    cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sc.render.filepath = os.path.abspath(a[2])
    bpy.ops.render.render(write_still=True)
