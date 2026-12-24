"""Builds a room for the fixed-camera game (D-021) from its text spec.

    blender --background --python scripts/tools/build_room.py -- assets/rooms/<id>

Reads <id>/spec.json and writes, next to it:
  cam_<cam>.png        the background each fixed camera shows (1920x1080);
                       a placeholder to paint over ("mix" art: the director
                       may repaint these, keeping the framing)
  cam_<cam>_depth.png  that view's depth: metres along the camera's axis,
                       packed 24-bit into RGB (R high byte), DEPTH_FAR = 64 m;
                       never repaint this one: it hides characters behind things
  room.json            what the game needs: cameras, walkable floor, obstacles,
                       camera zones, doors, spawns, lights
  cam_<cam>_glass.png  (rooms with glass props, D-042) where the view shows
                       glass, greyscale (white = glass); the director may
                       repaint it to match the painting's glass
  cam_<cam>_behind.png the depth behind the glass (packed like _depth)

    ... build_room.py -- assets/rooms/<id> --glass-only   # only the two glass images
    ... build_room.py -- assets/rooms/<id> --renders-only --cams=a,b   # those cameras' images only (D-310):
                       the render, depth and glass; room.json and the PSDs are left alone

Spec coordinates are Godot's: x right, y up, z toward the viewer; metres.
Blender's are x, -z, y. Spec fields:
  floor    [[x, z], ...]   the room's outline; walls rise on every edge
  wall_h   wall height
  colors   {"floor", "wall"}: [r, g, b]
  props    [{"name", "pos": [x, y, z] (centre of its base), "size": [w, h, d],
             "color": [r, g, b], "emit": strength (glows), "block": true
             (characters can't walk through its footprint), "glass": true
             (see-through: characters behind it show, blurred, D-042),
             "shape": "box" | "cylinder" | "sphere" | "cone" (round: w =
             diameter) | "wedge" (a ramp, tall at its back, -z), "rot": yaw degrees,
             "parts": [{"shape", "pos", "size", "rot"}] (a joined prop, D-188:
             its primitives, in its own frame),
             "model": a .glb the game draws live (not in the backdrop),
             "interact": an event id (D-058)}]
  lights   [{"pos", "color", "power" (Blender W), "energy" (Godot), "range"}]
  cameras  [{"id", "pos", "look", "fov" (vertical, degrees), "zone": [[x, z], ...]
             (the floor area where this camera is the one in use)}]
  doors    [{"id", "zone": [[x, z], ...], "to": room id, "spawn": spawn id}]
  spawns   {"id": [x, z, yaw degrees (0 = facing +z, toward the viewer)]}
"""
import bpy, bmesh, sys, os, json, math
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

W, H = 1920, 1080


def paint_resolution(scene):
    """Higher resolution colour only. Keep the editor's registered depth grid."""
    scene.render.resolution_x = 2560
    scene.render.resolution_y = 1440
    scene.render.resolution_percentage = 100

DEPTH_FAR = 64.0


def b(p):
    """Godot (x, y, z) -> Blender (x, -z, y)."""
    return Vector((p[0], -p[2], p[1]))


def material(name, color, emit=0.0, rough=0.6, checker=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    if emit > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit
    if checker:
        ck = nt.nodes.new("ShaderNodeTexChecker")
        ck.inputs["Scale"].default_value = 1.0
        ck.inputs["Color1"].default_value = (*color, 1.0)
        ck.inputs["Color2"].default_value = (*[c * 0.7 for c in color], 1.0)
        tc = nt.nodes.new("ShaderNodeTexCoord")
        nt.links.new(tc.outputs["Object"], ck.inputs["Vector"])
        nt.links.new(ck.outputs["Color"], bsdf.inputs["Base Color"])
    return m


def mesh_object(name, verts, faces, mat):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    return ob


def solid_geometry(sd):
    """A primitive's vertices (Godot coords) and faces (D-058, D-188): its base
    centre at sd["pos"], turned sd["rot"] degrees about y. Faces may be wound
    either way: prop() points them out."""
    shape = sd.get("shape", "box")
    cx, cy, cz = sd["pos"]
    w, h, d = sd["size"]
    if shape in ("cylinder", "cone"):
        foot = _footprint({"pos": sd["pos"], "size": sd["size"], "shape": "cylinder"})
        n = len(foot)
        if shape == "cone":
            return [(x, cy, z) for x, z in foot] + [(cx, cy + h, cz)], \
                [tuple(range(n))] + [(i, (i + 1) % n, n) for i in range(n)]
        return [(x, cy, z) for x, z in foot] + [(x, cy + h, z) for x, z in foot], \
            [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
    if shape == "sphere":   # w across, h tall
        segs, rings = CYL_SIDES * 2, CYL_SIDES
        verts = [(cx, cy, cz)]
        for r in range(1, rings):
            t = math.pi * r / rings
            for k in range(segs):
                u = 2 * math.pi * k / segs
                verts.append((cx + w / 2 * math.sin(t) * math.cos(u), cy + h / 2 * (1 - math.cos(t)), cz + w / 2 * math.sin(t) * math.sin(u)))
        verts.append((cx, cy + h, cz))
        top = len(verts) - 1
        ring = lambda r, k: 1 + (r - 1) * segs + k % segs
        faces = [(0, ring(1, k + 1), ring(1, k)) for k in range(segs)]
        for r in range(1, rings - 1):
            faces += [(ring(r, k), ring(r, k + 1), ring(r + 1, k + 1), ring(r + 1, k)) for k in range(segs)]
        faces += [(top, ring(rings - 1, k), ring(rings - 1, k + 1)) for k in range(segs)]
        return verts, faces
    foot = _footprint({"pos": sd["pos"], "size": sd["size"], "rot": sd.get("rot", 0.0)})
    if shape == "wedge":   # corners 0, 1 at the back (-z): full height there, none at the front
        return [(x, cy, z) for x, z in foot] + [(foot[0][0], cy + h, foot[0][1]), (foot[1][0], cy + h, foot[1][1])], \
            [(0, 1, 2, 3), (0, 4, 5, 1), (3, 2, 5, 4), (0, 3, 4), (1, 5, 2)]
    return [(x, cy, z) for x, z in foot] + [(x, cy + h, z) for x, z in foot], \
        [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]


def prop(name, pr, mat):
    """A prop as one mesh object: its primitive, or all its joined parts (D-188)."""
    verts, faces, smooth = [], [], []
    for sd in _solids(pr):
        v, f = solid_geometry(sd)
        faces += [tuple(len(verts) + i for i in fc) for fc in f]
        # Round sides shade smooth; flat caps (the n-gons) and boxes stay flat.
        smooth += [sd.get("shape") in ("sphere", "cylinder", "cone") and len(fc) <= 4 for fc in f]
        verts += v
    ob = mesh_object(name, [b(p) for p in verts], faces, mat)
    bm = bmesh.new()   # every face pointing out
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()
    for poly, sm in zip(ob.data.polygons, smooth):
        poly.use_smooth = sm
    return ob


def signed_area(poly):
    return 0.5 * sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1]
                     for i in range(len(poly)))


def build(spec):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    floor = spec["floor"]
    cols = spec.get("colors", {})
    fmat = material("floor", cols.get("floor", (0.12, 0.12, 0.15)), rough=0.35)   # plain, no tiles (D-071)
    wmat = material("wall", cols.get("wall", (0.18, 0.17, 0.22)), rough=0.8)
    # Floor: the outline as one face (y = 0).
    verts = [b((x, 0.0, z)) for x, z in floor]
    face = list(range(len(verts)))
    if signed_area([(v.x, v.y) for v in verts]) < 0:
        face.reverse()
    baked = spec.get("baked", {})
    if not any(step.get("cut") == "floor" for step in spec.get("architecture", {}).get("steps", [])):
        mesh_object("floor", verts, [tuple(face)], fmat)
    for i, surface in enumerate(baked.get("surfaces", [])):
        points = [b(p) for p in surface["vertices"]]
        triangles = [(j, j+1, j+2) for j in range(0, len(points), 3)]
        mesh_object(surface["id"], points, triangles, material("guide%d" % i, surface["color"]))
    # Walls: a slab outside every edge of the outline; a ceiling on top.
    wall_h = spec.get("wall_h", 3.2)
    cmat = material("ceiling", cols.get("ceiling", (0.05, 0.05, 0.06)), rough=0.9)
    cverts = [b((x, wall_h, z)) for x, z in floor]
    if not spec.get("outdoor"):
        mesh_object("ceiling", cverts, [tuple(reversed(face))], cmat)
    ccw = signed_area(floor) > 0   # in x, z
    walls = spec.get("architecture", {}).get("walls", [])
    for i in range(len(floor)):
        wall = walls[i] if i < len(walls) else {}
        height = wall.get("height", wall_h)
        if not height:
            continue
        paint = material("wall%d" % i, wall["color"]) if "color" in wall else wmat
        (ax, az), (bx, bz) = floor[i], floor[(i + 1) % len(floor)]
        ex, ez = bx - ax, bz - az
        ln = math.hypot(ex, ez)
        # Outward normal of the edge, in x, z.
        nx, nz = (ez / ln, -ex / ln) if ccw else (-ez / ln, ex / ln)
        t = 0.2
        p = [(ax, az), (bx, bz), (bx + nx * t, bz + nz * t), (ax + nx * t, az + nz * t)]
        vs = [b((x, 0.0, z)) for x, z in p] + [b((x, height, z)) for x, z in p]
        w = mesh_object("wall%d" % i, vs, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], paint)
        w["edge"] = (ax, az, nx, nz)   # where it stands and which way is out: cut for a camera behind it (D-313)
    for i, pr in enumerate(spec.get("props", [])):
        m = material(pr.get("name", "prop%d" % i), pr.get("color", (0.3, 0.3, 0.3)), emit=pr.get("emit", 0.0),
                     rough=pr.get("rough", 0.6))
        if pr.get("model"):
            continue   # drawn live by the game, not painted into the room (D-058)
        prop(pr.get("name", "prop%d" % i), pr, m)
    for i, li in enumerate(spec.get("lights", [])):
        ld = bpy.data.lights.new("light%d" % i, "POINT")
        ld.color = li.get("color", (1, 1, 1))
        ld.energy = li.get("power", 300.0)
        ld.shadow_soft_size = 0.3
        lo = bpy.data.objects.new("light%d" % i, ld)
        lo.location = b(li["pos"])
        sc.collection.objects.link(lo)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.004, 0.003, 0.008, 1)
    sc.world = world
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = W, H
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGB"
    try:
        sc.eevee.taa_render_samples = 64
        sc.eevee.use_raytracing = True
    except AttributeError:
        pass


def tree(skip=()):
    """Every mesh, in world space, as one BVH for the depth rays; with which
    object each polygon belongs to (an index into the names list)."""
    verts, polys, owner, names = [], [], [], []
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH" or ob.name in skip:
            continue
        if not ob.hide_render:   # a wall cut for this camera (D-313) keeps its name, so layer ids stay put
            base = len(verts)
            verts += [ob.matrix_world @ v.co for v in ob.data.vertices]
            polys += [[base + i for i in p.vertices] for p in ob.data.polygons]
            owner += [len(names)] * len(ob.data.polygons)
        names.append(ob.name)
    return BVHTree.FromPolygons(verts, polys), owner, names


def camera(c):
    cd = bpy.data.cameras.new(c["id"])
    cd.sensor_fit = "VERTICAL"
    cd.angle = math.radians(c.get("fov", 50.0))
    cd.clip_start, cd.clip_end = 0.05, 200.0
    co = bpy.data.objects.new("cam_" + c["id"], cd)
    co.location = b(c["pos"])
    co.rotation_euler = (b(c["look"]) - co.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(co)
    # A camera behind a wall (on the far side of its floor edge) sees the room
    # through it, as the editor's view shows walls only from inside (D-313).
    for ob in bpy.context.scene.objects:
        if "edge" in ob:
            ax, az, nx, nz = ob["edge"]
            ob.hide_render = (c["pos"][0] - ax) * nx + (c["pos"][2] - az) * nz > 0.0
    return co


NONE = 255   # no object hit (the sky beyond)


def depth_png(cam, bvh, path, owner=None, layers=None, walkable=None, reflection=None):
    """Planar depth per pixel by ray casts, packed 24-bit into RGB.

    With `layers` (a path), also saves for the layered PSD (D-032): which
    object each pixel shows, four sub-pixel rays on edges between objects
    (so cut-outs are anti-aliased), the depth in metres, and where the hit
    is walkable floor (`walkable(x, z)` in Godot coordinates)."""
    bpy.context.view_layer.update()
    rot = cam.matrix_world.to_3x3().normalized()
    origin = cam.matrix_world.translation
    fwd = rot @ Vector((0, 0, -1))
    ty = math.tan(cam.data.angle / 2.0)
    tx = ty * W / H
    out = np.zeros((H, W), dtype=np.float64)
    ids = np.full((H, W), NONE, dtype=np.uint8)
    walk = np.zeros((H, W), dtype=bool)

    def cast(px, py):
        x = (px / W * 2.0 - 1.0) * tx
        y = (py / H * 2.0 - 1.0) * ty
        return bvh.ray_cast(origin, (rot @ Vector((x, y, -1.0))).normalized(), 300.0)

    mask = np.zeros((H, W), dtype=np.float32) if reflection else None
    for j in range(H):               # j = 0 is the bottom row (Blender's pixel order)
        for i in range(W):
            hit = cast(i + 0.5, j + 0.5)
            out[j, i] = (hit[0] - origin).dot(fwd) if hit[0] is not None else DEPTH_FAR
            if reflection and hit[2] is not None:
                mask[j, i] = reflection[0][hit[2]]
            if layers and hit[0] is not None:
                ids[j, i] = owner[hit[2]]
                if walkable is not None:
                    walk[j, i] = walkable(hit[0].x, -hit[0].y) and abs(hit[0].z) < 0.01
    if reflection:
        img = bpy.data.images.new("reflection", W, H, alpha=False, float_buffer=False)
        img.colorspace_settings.name = "Non-Color"
        img.pixels.foreach_set(np.repeat(mask.ravel(), 4))
        img.filepath_raw = str(reflection[1])
        img.file_format = "PNG"
        img.save()
        bpy.data.images.remove(img)
    if layers:
        # Edges: where a neighbour shows another object, four sub-pixel rays.
        diff = np.zeros((H, W), dtype=bool)
        diff[:, 1:] |= ids[:, 1:] != ids[:, :-1]
        diff[:, :-1] |= ids[:, 1:] != ids[:, :-1]
        diff[1:, :] |= ids[1:, :] != ids[:-1, :]
        diff[:-1, :] |= ids[1:, :] != ids[:-1, :]
        edge = np.argwhere(diff)
        sub_ids = np.full((len(edge), 4), NONE, dtype=np.uint8)
        for k, (j, i) in enumerate(edge):
            for s, (ox, oy) in enumerate(((0.25, 0.25), (0.75, 0.25), (0.25, 0.75), (0.75, 0.75))):
                hit = cast(i + ox, j + oy)
                if hit[0] is not None:
                    sub_ids[k, s] = owner[hit[2]]
        # Rows top first, like the PNGs.
        edge[:, 0] = H - 1 - edge[:, 0]
        np.savez_compressed(layers, ids=ids[::-1], depth=out[::-1].astype(np.float32), walk=walk[::-1],
                            edge=edge.astype(np.int32), sub_ids=sub_ids)
    v = np.round(np.clip(out / DEPTH_FAR, 0.0, 1.0) * 16777215.0).astype(np.int64)
    rgb = np.stack([(v >> 16) & 255, (v >> 8) & 255, v & 255], axis=-1).astype(np.float32) / 255.0
    rgba = np.concatenate([rgb, np.ones((H, W, 1), dtype=np.float32)], axis=-1)
    img = bpy.data.images.new("depth", W, H, alpha=False, float_buffer=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def _pack(depth):
    v = np.round(np.clip(depth / DEPTH_FAR, 0.0, 1.0) * 16777215.0).astype(np.int64)
    return np.stack([(v >> 16) & 255, (v >> 8) & 255, v & 255], axis=-1).astype(np.float32) / 255.0


def _save_rgb(rgb, path):
    """rgb: (H, W, 3) floats 0..1, bottom row first (Blender's order)."""
    rgba = np.concatenate([rgb, np.ones((H, W, 1), dtype=np.float32)], axis=-1)
    img = bpy.data.images.new("out", W, H, alpha=False, float_buffer=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def glass_pngs(cam, spec, folder, cid):
    """See-through glass (D-042): where this view shows a glass prop (four
    rays a pixel, so the edge is soft) and the depth of what is behind it.
    Only the glass props' screen rectangle is cast; False if none shows."""
    glass = {pr.get("name", "prop%d" % i) for i, pr in enumerate(spec.get("props", [])) if pr.get("glass")}
    if not glass:
        return False
    bpy.context.view_layer.update()
    full, owner, names = tree()
    behind, _, _ = tree(skip=glass)
    gids = {i for i, n in enumerate(names) if n in glass}
    rot = cam.matrix_world.to_3x3().normalized()
    origin = cam.matrix_world.translation
    fwd = rot @ Vector((0, 0, -1))
    ty = math.tan(cam.data.angle / 2.0)
    tx = ty * W / H
    inv = rot.inverted()
    xs, ys = [], []
    for ob in bpy.context.scene.objects:
        if ob.name in glass:
            for c in ob.bound_box:
                l = inv @ (ob.matrix_world @ Vector(c) - origin)
                if l.z < -0.01:
                    xs.append((l.x / -l.z / tx + 1.0) / 2.0 * W)
                    ys.append((l.y / -l.z / ty + 1.0) / 2.0 * H)
    if not xs:
        return False
    i0, i1 = max(0, int(min(xs)) - 2), min(W, int(max(xs)) + 3)
    j0, j1 = max(0, int(min(ys)) - 2), min(H, int(max(ys)) + 3)
    if i0 >= i1 or j0 >= j1:
        return False
    mask = np.zeros((H, W), dtype=np.float32)
    back = np.zeros((H, W), dtype=np.float64)

    def ray(px, py):
        x = (px / W * 2.0 - 1.0) * tx
        y = (py / H * 2.0 - 1.0) * ty
        return (rot @ Vector((x, y, -1.0))).normalized()

    for j in range(j0, j1):
        for i in range(i0, i1):
            n = 0
            for ox, oy in ((0.25, 0.25), (0.75, 0.25), (0.25, 0.75), (0.75, 0.75)):
                hit = full.ray_cast(origin, ray(i + ox, j + oy), 300.0)
                if hit[0] is not None and owner[hit[2]] in gids:
                    n += 1
            mask[j, i] = n / 4.0
            if n:
                hit = behind.ray_cast(origin, ray(i + 0.5, j + 0.5), 300.0)
                back[j, i] = (hit[0] - origin).dot(fwd) if hit[0] is not None else DEPTH_FAR
    if mask.max() <= 0.0:
        return False
    _save_rgb(np.repeat(mask[:, :, None], 3, axis=2), os.path.join(folder, "cam_%s_glass.png" % cid))
    _save_rgb(_pack(back), os.path.join(folder, "cam_%s_behind.png" % cid))
    for kind in ("_glass", "_behind"):
        import_file(os.path.join(folder, "cam_%s%s.png" % (cid, kind)), folder)
    print("camera", cid, "glass pixels", int((mask > 0).sum()))
    return True


IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="%s"

[params]

compress/mode=0
compress/high_quality=false
mipmaps/generate=false
detect_3d/compress_to=0
process/fix_alpha_border=false
"""


def import_file(png, folder):
    """Godot import settings: lossless, no mipmaps, never recompressed for 3D:
    the depth image's bytes must arrive exactly as written."""
    root = folder
    while not os.path.exists(os.path.join(root, "project.godot")):
        if os.path.dirname(root) == root:   # no project above it: nothing to set up
            return
        root = os.path.dirname(root)
    res = "res://" + os.path.relpath(png, root).replace(os.sep, "/")
    if os.path.exists(png + ".import"):
        return   # Godot keeps these settings and adds its own ids: leave it
    with open(png + ".import", "w", encoding="utf-8", newline="\n") as fh:
        fh.write(IMPORT % res)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    folder = os.path.abspath(args[0])
    json_only = "--json-only" in args   # room.json only: no renders, depth or PSDs (D-033)
    with open(os.path.join(folder, "spec.json"), encoding="utf-8") as fh:
        spec = json.load(fh)
    build(spec)
    if "--glass-only" in args:   # just the glass images (D-042): nothing else is touched
        for c in spec["cameras"]:
            glass_pngs(camera(c), spec, folder, c["id"])
        return
    bvh, owner, names = tree()
    src = os.path.join(folder, "..", "..", "source", "rooms", spec["id"])
    os.makedirs(src, exist_ok=True)
    obstacles = [_footprint(sd) for pr in spec.get("props", []) if pr.get("block", False) for sd in _solids(pr)]

    obstacles.extend(spec.get("baked", {}).get("blocks", []))

    def walkable(x, z):
        return _inside(spec["floor"], x, z) and not any(_inside(o, x, z) for o in obstacles)
    sc = bpy.context.scene
    cams = []
    renders_only = "--renders-only" in args   # the editor re-rendering unpainted cameras on save (D-310)
    only = next((a.split("=", 1)[1].split(",") for a in args if a.startswith("--cams=")), None)
    for c in spec["cameras"]:
        if renders_only and only is not None and c["id"] not in only:
            continue
        co = camera(c)
        sc.camera = co
        if not json_only:
            bvh, owner, _ = tree()   # without the walls this camera is behind (D-313)
        cams.append({"id": c["id"], "pos": c["pos"], "look": c["look"], "fov": c.get("fov", 50.0), "zone": c["zone"],
                     **{k: c[k] for k in ("combat_hold", "combat_margin", "combat") if k in c}})   # D-224, D-239
        if json_only:
            continue
        sc.render.filepath = os.path.join(folder, "cam_%s.png" % c["id"])
        bpy.ops.render.render(write_still=True)
        depth_png(co, bvh, os.path.join(folder, "cam_%s_depth.png" % c["id"]), owner,
                  os.path.join(src, "cam_%s_layers.npz" % c["id"]), walkable)
        for kind in ("", "_depth"):
            import_file(os.path.join(folder, "cam_%s%s.png" % (c["id"], kind)), folder)
        glass_pngs(co, spec, folder, c["id"])
        print("camera", c["id"], "done")
    # Rebuild the approved painted gate depths after standard greybox exports.
    if not json_only and spec["id"] == "lt_subway":
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import subway_gates
        for c in spec["cameras"]:
            if renders_only and only is not None and c["id"] not in only:
                continue
            if subway_gates.matches(spec, c):
                subway_gates.bake(spec, c, folder)
    if renders_only:
        return
    room = {
        "id": spec["id"],
        "floor": spec["floor"],
        **({"walls": spec["architecture"]["walls"], "surfaces": spec["baked"]["surfaces"]} if "architecture" in spec else {}),
        "obstacles": obstacles,
        "cameras": cams,
        "doors": spec.get("doors", []),
        "enemies": spec.get("enemies", []),
        "items": spec.get("items", []),   # pickups (D-057): kind, pos [x, y, z], yaw
        # D-152: 3D meshes, areas, events and the room's own panels, as the editor wrote them;
        # D-202: particle emitters
        **{k: spec[k] for k in ("outdoor", "light_item", "meshes", "areas", "emitters", "events", "panels", "containment", "return_kind", "return_chance") if spec.get(k) or (k == "return_chance" and k in spec)},
        "spawns": spec.get("spawns", {}),
        "lights": [{"pos": li["pos"], "color": li.get("color", [1, 1, 1]), "energy": li.get("energy", 1.0) * (spec["environment"].get("brightness", 1)
                        if spec.get("environment", {}).get("lights") == "sync" else 1),
                    "range": li.get("range", 8.0)} for li in spec.get("lights", [])],
        "depth_far": DEPTH_FAR,
        # The room as boxes, for the shadow catcher (D-033).
        "wall_h": spec.get("wall_h", 3.2),
        # Character shadows' strength here (D-263), only when not full.
        **({"shadow": spec["shadow"]} if spec.get("shadow", 1) != 1 else {}),
        "props": [dict({"name": pr.get("name", "prop%d" % i), "pos": pr["pos"], "size": pr["size"]},
                       **{k: pr[k] for k in ("shape", "rot", "model", "parts", "vessel")
                          if pr.get(k) and pr.get(k) != "box"})
                  for i, pr in enumerate(spec.get("props", []))],
        "size": [W, H],
    }
    with open(os.path.join(folder, "room.json"), "w", encoding="utf-8") as fh:
        json.dump(room, fh, indent=1)
    print("wrote room", spec["id"], "cameras", [c["id"] for c in cams])
    if json_only:
        return
    with open(os.path.join(src, "objects.json"), "w", encoding="utf-8") as fh:
        json.dump(names, fh)
    # The layered PSDs (D-032), made by the system Python (it has psd-tools).
    import subprocess
    tool = os.path.join(os.path.dirname(os.path.abspath(__file__)), "room_psd.py")
    r = subprocess.run(["python", tool, "make", folder])
    if r.returncode != 0:
        print("room_psd.py failed: run  python scripts/tools/room_psd.py make", folder)


CYL_SIDES = 12


def _solids(pr):
    """A prop as the primitives it is made of, in the room's frame (D-188):
    itself, or each of its parts turned and moved by the prop (schema.ts matches)."""
    if pr.get("parts") is None:
        return [{"shape": pr.get("shape"), "pos": pr["pos"], "size": pr["size"], "rot": pr.get("rot")}]
    a = math.radians(pr.get("rot", 0) or 0)
    c, s = math.cos(a), math.sin(a)
    x, y, z = pr["pos"]
    return [{"shape": q.get("shape"), "size": q["size"], "rot": (pr.get("rot", 0) or 0) + (q.get("rot", 0) or 0),
             "pos": [x + q["pos"][0] * c + q["pos"][2] * s, y + q["pos"][1], z - q["pos"][0] * s + q["pos"][2] * c]}
            for q in pr["parts"]]


def _footprint(pr):
    """Its outline on the floor (x, z): a box's or wedge's 4 corners turned by
    its yaw, or a round shape's CYL_SIDES (D-058; editor/shared/schema.ts matches)."""
    x, _, z = pr["pos"]
    w, _, d = pr["size"]
    if pr.get("shape") in ("cylinder", "sphere", "cone"):
        r = w / 2
        return [[x + r * math.cos(2 * math.pi * i / CYL_SIDES), z + r * math.sin(2 * math.pi * i / CYL_SIDES)]
                for i in range(CYL_SIDES)]
    a = math.radians(pr.get("rot", 0.0) or 0.0)
    if a == 0.0:
        return [[x - w / 2, z - d / 2], [x + w / 2, z - d / 2], [x + w / 2, z + d / 2], [x - w / 2, z + d / 2]]
    c, s = math.cos(a), math.sin(a)
    return [[x + lx * c + lz * s, z - lx * s + lz * c] for lx, lz in
            ((-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2))]


def _inside(poly, x, z):
    c = False
    n = len(poly)
    for i in range(n):
        (ax, az), (bx, bz) = poly[i], poly[(i + 1) % n]
        if (az > z) != (bz > z) and x < ax + (z - az) * (bx - ax) / (bz - az):
            c = not c
    return c


if __name__ == "__main__":
    main()
