"""Builds the relay tanks from the director's two models (D-320, D-321).

    blender --background --python scripts/tools/build_tank.py -- <closed.glb> <open.glb> <out_dir> [preview_dir]

writes <out_dir>/relay_tank.glb (closed, with its glass) and relay_tank_open.glb.

- The closed source is 1.3 million triangles: it is reduced to TRIS. The open
  one is small and kept as it is.
- Both are scaled by the same factor to HEIGHT (a body must fit inside), stood
  on the floor and centred on the closed tank's axis, front to -Y (the game's +Z).
- The closed tank has no glass in its front opening. The opening is found by
  casting rays out from the axis (where they leave the tank without hitting
  anything), and a slice of a cylinder, object "glass", is set just inside the
  frame: blue, faintly streaked like the armor case's glass (D-121).
- The open tank's door is the closed tank's own (D-321): its frame, handle and
  hinge are lifted out of the closed model (the pieces wholly in the opening's
  sector), its glass is copied, and both are swung about the hinge to where the
  open model's door hangs; the open model's own door, with its opaque panel, is
  removed.
"""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

TRIS = 90000
HEIGHT = 2.45          # metres, top of the pipe
SIZE = 1.06            # both scaled once more on export, to the painted tanks of the tank room (D-324): the door's thresholds below stay in HEIGHT metres
GLASS = (0.45, 0.70, 0.90)   # a pale blue: clear, like the glass in the painted tank
GLASS_ALPHA = 0.08

a = sys.argv[sys.argv.index("--") + 1:]
closed_src, open_src, out_dir = (os.path.abspath(p) for p in a[:3])
preview = os.path.abspath(a[3]) if len(a) > 3 else None
bpy.ops.wm.read_factory_settings(use_empty=True)


def load(path, name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.select_all(action="DESELECT")
    body.name = name
    return body


def bounds(o):
    co = np.array([v.co[:] for v in o.data.vertices])
    return co.min(0), co.max(0)


closed = load(closed_src, "tank")
n0 = len(closed.data.polygons)
bpy.context.view_layer.objects.active = closed
closed.select_set(True)
mod = closed.modifiers.new("d", "DECIMATE")
mod.ratio = min(1.0, TRIS / max(n0, 1))
bpy.ops.object.modifier_apply(modifier=mod.name)
closed.select_set(False)
lo, hi = bounds(closed)
k = HEIGHT / (hi[2] - lo[2])
cx, cy = (lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2
fit = Matrix.Scale(k, 4) @ Matrix.Translation(Vector((-cx, -cy, -lo[2])))
closed.data.transform(fit)
closed.data.update()
lo, hi = bounds(closed)
print("TANK closed tris %d -> %d, scale %.3f, size %.3f x %.3f x %.3f m" % (n0, len(closed.data.polygons), k, *(hi - lo)))

opened = load(open_src, "tank_open")
olo, ohi = bounds(opened)
# The open tank's body is the closed one's: line its base up with the closed tank's axis.
ocx, ocy = (olo[0] + ohi[0]) / 2, (olo[1] + ohi[1]) / 2
opened.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation(Vector((-ocx, -ocy, -olo[2]))))
opened.data.update()
# The door swings out of the bounding box: find the axis from the base ring instead.
co = np.array([v.co[:] for v in opened.data.vertices])
base = co[co[:, 2] < 0.08 * HEIGHT]
bx, by = (base[:, 0].min() + base[:, 0].max()) / 2, (base[:, 1].min() + base[:, 1].max()) / 2
opened.data.transform(Matrix.Translation(Vector((-bx, -by, 0))))
opened.data.update()
olo, ohi = bounds(opened)
print("TANK open tris %d, size %.3f x %.3f x %.3f m, base centre moved %.3f, %.3f" % (len(opened.data.polygons), *(ohi - olo), bx, by))

# The opening: rays out from the axis, all round and up the height.
dg = bpy.context.evaluated_depsgraph_get()
bvh = BVHTree.FromObject(closed, dg)
NA, NZ = 360, 120
angs = np.radians(np.arange(NA) * (360.0 / NA))   # 0 = -Y (the front), turning to +X
zs = np.linspace(0.02, 0.98, NZ) * HEIGHT
hit_r = np.full((NZ, NA), np.inf)
for j, z in enumerate(zs):
    for i, t in enumerate(angs):
        d = Vector((math.sin(t), -math.cos(t), 0.0))
        h = bvh.ray_cast(Vector((0, 0, z)), d)
        if h[0] is not None:
            hit_r[j, i] = Vector((h[0].x, h[0].y, 0)).length
free = np.isinf(hit_r)
rows = np.where(free.mean(1) > 0.05)[0]          # heights where some angle sees out
cols = np.where(free[rows].mean(0) > 0.5)[0]       # angles that see out over most of those
cols_deg = np.where(cols > NA / 2, cols - NA, cols)  # around the front: -180..180
t0, t1 = math.radians(cols_deg.min() * 360.0 / NA), math.radians(cols_deg.max() * 360.0 / NA)
z0, z1 = zs[rows.min()], zs[rows.max()]
# The frame's face: rays from outside, coming in along the opening's edges.
face = []
for t in (t0 - math.radians(4), t1 + math.radians(4)):
    for z in np.linspace(z0, z1, 9):
        d = Vector((math.sin(t), -math.cos(t), 0.0))
        h = bvh.ray_cast(Vector((0, 0, z)) + d * 2.0, -d)
        if h[0] is not None:
            face.append(Vector((h[0].x, h[0].y, 0)).length)
r_face = float(np.median(face))
wall_r = float(np.median(hit_r[rows][:, (np.arange(NA) > NA // 4) & (np.arange(NA) < 3 * NA // 4)][np.isfinite(hit_r[rows][:, (np.arange(NA) > NA // 4) & (np.arange(NA) < 3 * NA // 4)])]))
r = r_face - 0.025
pad_t, pad_z = math.radians(3.0), 0.03
t0, t1, z0, z1 = t0 - pad_t, t1 + pad_t, z0 - pad_z, z1 + pad_z
print("TANK opening %.1f..%.1f deg, z %.3f..%.3f m; frame face r %.3f, inner wall r %.3f; glass r %.3f" % (math.degrees(t0), math.degrees(t1), z0, z1, r_face, wall_r, r))

# Its texture: blue, with soft diagonal streaks a little more opaque and lighter.
W, H = 256, 512
u, v = np.meshgrid(np.linspace(0, 1, W), np.linspace(0, 1, H))
dd = u * 0.55 + v
streak = np.exp(-((dd - 0.55) / 0.05) ** 2) * 0.9 + np.exp(-((dd - 0.72) / 0.02) ** 2) * 0.6 + np.exp(-((dd - 1.15) / 0.08) ** 2) * 0.5
streak = np.clip(streak, 0, 1) * 0.30
px = np.zeros((H, W, 4), dtype=np.float32)
for c in range(3):
    px[..., c] = GLASS[c] + (1.0 - GLASS[c]) * streak * 1.6
px[..., :3] = np.clip(px[..., :3], 0, 1)
px[..., 3] = np.clip(GLASS_ALPHA + streak * 0.55 + (1 - v) * 0.05, 0, 1)
img = bpy.data.images.new("tank_glass", W, H, alpha=True)
img.pixels = px.ravel()
img.pack()

SEG = 32
verts, faces, uvs = [], [], []
for i in range(SEG + 1):
    t = t0 + (t1 - t0) * i / SEG
    verts += [(r * math.sin(t), -r * math.cos(t), z0), (r * math.sin(t), -r * math.cos(t), z1)]
for i in range(SEG):
    faces.append((2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1))
me = bpy.data.meshes.new("glass")
me.from_pydata(verts, [], faces)
uv = me.uv_layers.new()
for p in me.polygons:
    for li, vi in zip(p.loop_indices, p.vertices):
        uv.data[li].uv = ((vi // 2) / SEG, vi % 2)
glass = bpy.data.objects.new("glass", me)
bpy.context.scene.collection.objects.link(glass)
mat = bpy.data.materials.new("tank_glass")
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
mat.use_backface_culling = False
me.materials.append(mat)
glass.parent = closed


# The open tank's door (D-321): the closed tank's own door and glass, swung open.
def islands(o):
    """Each vertex's island (its connected piece of mesh)."""
    n = len(o.data.vertices)
    par = list(range(n))
    def find(x):
        while par[x] != x:
            par[x] = par[par[x]]
            x = par[x]
        return x
    ed = np.zeros(len(o.data.edges) * 2, dtype=np.int64)
    o.data.edges.foreach_get("vertices", ed)
    for u, v in ed.reshape(-1, 2):
        ru, rv = find(int(u)), find(int(v))
        if ru != rv:
            par[ru] = rv
    return np.array([find(i) for i in range(n)])


def pieces(o):
    """Per island: its vertex mask and its extents (angle round the axis, 0 = front, radius, height)."""
    co = np.array([v.co[:] for v in o.data.vertices])
    isl = islands(o)
    ang = np.degrees(np.arctan2(co[:, 0], -co[:, 1]))
    rad = np.hypot(co[:, 0], co[:, 1])
    out = []
    for i in np.unique(isl):
        m = isl == i
        out.append((m, ang[m].min(), ang[m].max(), rad[m].min(), rad[m].max(), co[m, 2].min(), co[m, 2].max(), co[m, 0].max(), co[m, 1].max()))
    return co, out


def keep_only(o, mask):
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.verts[i] for i in np.nonzero(~mask)[0]], context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    o.data.update()


# The closed door: the pieces wholly in the front opening's sector, at the frame's
# radius, between the base and the cap (frame, rivets, handle, hinge knuckles);
# not the thin lips of the sill and the lintel, which are the tank's.
cco, cp = pieces(closed)
door_mask = np.zeros(len(cco), bool)
for m, a0, a1, r0, r1, z0_, z1_, _, _ in cp:
    if a0 >= -64 and a1 <= 64 and r0 >= 0.40 and z0_ >= 0.19 and z1_ <= 1.80 and not (z1_ - z0_ < 0.02 and r1 > 0.53):
        door_mask |= m
door = closed.copy()
door.data = closed.data.copy()
door.name = "door"
bpy.context.scene.collection.objects.link(door)
keep_only(door, door_mask)
dco = np.array([v.co[:] for v in door.data.vertices])
dang = np.degrees(np.arctan2(dco[:, 0], -dco[:, 1]))
edge = dco[dang < dang.min() + 3.0]
hc = edge[np.argmax(np.hypot(edge[:, 0], edge[:, 1]))][:2]            # its hinge: the outer edge on the left
far_c = dco[np.argmax(np.hypot(dco[:, 0] - hc[0], dco[:, 1] - hc[1]))][:2]

# The open model's door: the pieces out beyond the body, in front of its left side.
oco, op = pieces(opened)
odoor = np.zeros(len(oco), bool)
for m, a0, a1, r0, r1, z0_, z1_, xmax, ymax in op:
    if r1 > 0.665 and xmax < -0.40 and ymax < -0.08 and z0_ > 0.15 and z1_ < 1.85:
        odoor |= m
od = oco[odoor]
orad = np.hypot(od[:, 0], od[:, 1])
ho = od[orad < orad.min() + 0.03][:, :2].mean(0)                       # where it hangs from the body
far_o = od[np.argmax(np.hypot(od[:, 0] - ho[0], od[:, 1] - ho[1]))][:2]
phi = math.atan2(far_o[1] - ho[1], far_o[0] - ho[0]) - math.atan2(far_c[1] - hc[1], far_c[0] - hc[0])
keep_only(opened, ~odoor)
swing = (Matrix.Translation(Vector((ho[0], ho[1], 0))) @ Matrix.Rotation(phi, 4, "Z")
         @ Matrix.Translation(Vector((-hc[0], -hc[1], 0))))
door.data.transform(swing)
door.data.update()
door.parent = opened
pane = glass.copy()
pane.data = glass.data.copy()
pane.name = "glass"
bpy.context.scene.collection.objects.link(pane)
pane.parent = None
pane.data.transform(swing)
pane.data.update()
pane.parent = opened
print("TANK door: %d of %d closed vertices; hinge %.3f, %.3f -> open hinge %.3f, %.3f; swung %.1f deg; the open model's own door (%d vertices) removed"
      % (door_mask.sum(), len(cco), hc[0], hc[1], ho[0], ho[1], math.degrees(phi), odoor.sum()))

for o in (closed, opened):   # their children (glass, door) scale with them
    o.scale = (SIZE, SIZE, SIZE)
bpy.context.view_layer.update()
os.makedirs(out_dir, exist_ok=True)
for objs, name in (([closed, glass], "relay_tank.glb"), ([opened, door, pane], "relay_tank_open.glb")):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    out = os.path.join(out_dir, name)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_image_format="AUTO")
    print("TANK wrote", out, "%.1f MB" % (os.path.getsize(out) / 1e6))

if preview:
    os.makedirs(preview, exist_ok=True)
    sc = bpy.context.scene
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    sc.world = w
    w.node_tree.nodes["Background"].inputs[1].default_value = 3.0
    sc.render.resolution_x, sc.render.resolution_y = 700, 900
    try:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    except TypeError:
        sc.render.engine = "BLENDER_EEVEE"
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sc.collection.objects.link(sun)
    sun.data.energy = 3
    sun.rotation_euler = (0.9, 0.2, -0.5)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    c = Vector((0, 0, HEIGHT / 2))
    for show, tag in ((closed, "closed"), (opened, "open")):
        for o in (closed, glass, opened, door, pane):
            o.hide_render = not ((o in (closed, glass)) == (show is closed))
        for ang in (-30, 40):
            t = math.radians(ang)
            cam.location = c + Vector((math.sin(t) * 5.0, -math.cos(t) * 5.0, 0.9))
            cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
            sc.render.filepath = os.path.join(preview, "%s_%d.png" % (tag, ang))
            bpy.ops.render.render(write_still=True)
