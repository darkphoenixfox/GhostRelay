"""Room art compiler. Run in a fresh background Blender process."""

import argparse, sys, math, json
from pathlib import Path
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import industrial, station, materials
from geometry import lamp
from plan import HERE, read_plan, fingerprint, safe


def configure(sc):
    sc.render.engine = "CYCLES"
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 5
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.look = "AgX - Medium High Contrast"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    try:
        prefs.compute_device_type = "OPTIX"
        prefs.get_devices()
        if any(d.type == "OPTIX" for d in prefs.devices):
            for device in prefs.devices:
                device.use = device.type == "OPTIX"
            sc.cycles.device = "GPU"
    except (TypeError, RuntimeError):
        sc.cycles.device = "CPU"


def camera(sc, name):
    data = bpy.data.cameras.new(name)
    cam = bpy.data.objects.new(name, data)
    sc.collection.objects.link(cam)
    return cam


def cameras(sc, spec, cut):
    xs, zs = zip(*spec["floor"])

    def vec(t):
        return Vector((t[0], -t[2], t[1]))

    for i, c in enumerate(spec["cameras"], 1):
        cam = camera(sc, "Camera " + c["id"])
        cam.location = vec(c["pos"])
        cam.rotation_euler = (
            (vec(c["look"]) - cam.location).to_track_quat("-Z", "Y").to_euler()
        )
        cam.data.lens = 18 * 9 / 16 / math.tan(math.radians(c.get("fov", 50)) / 2)
        cam.data.clip_start = 0.025
        sc.timeline_markers.new(c["id"], frame=i).camera = cam
        sc.frame_set(i)
        sc.camera = cam
        if cut:
            x, _, z = c["pos"]
            show = {
                "West": x >= min(xs),
                "East": x <= max(xs),
                "North": z >= min(zs),
                "South": z <= max(zs),
            }
            clearance = dict(
                West=x - min(xs), East=max(xs) - x, North=z - min(zs), South=max(zs) - z
            )
            for ob in sc.objects:
                if ob.get("module") in show and ob.type in ("MESH", "FONT", "CURVE"):
                    side = ob["module"]
                    if "edge_plane" in ob:
                        axis = 0 if side in ("West", "East") else 2
                        normal = 1 if side in ("West", "North") else -1
                        gap = normal * (c["pos"][axis] - ob["edge_plane"])
                        away = normal * (c["look"][axis] - c["pos"][axis]) > 0
                        ob.visible_camera = not (
                            away and 0 <= gap < (0.26 if ob.get("overhead") else 0.12)
                        )
                        ob.keyframe_insert("visible_camera", frame=i)
                        continue
                    inside_rack = (
                        ob.get("overhead")
                        and clearance[side] < 0.26
                        and c["pos"][1] > spec["wall_h"] - 0.75
                    )
                    ob.visible_camera = show[side] and not inside_rack
                    ob.keyframe_insert("visible_camera", frame=i)
    sc.frame_start = 1
    sc.frame_end = len(spec["cameras"])
    sc.frame_set(1)


def render(sc, path):
    sc.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    if not path.is_file():
        raise RuntimeError("Render failed: " + str(path))


def thresholds(sc, out, preview):
    # Reuse the assembled meshes, materials and UVs. Isolate them after saving the room.
    groups = {}
    for ob in list(sc.objects):
        if ob.get("door_id") and ob.type in ("MESH", "FONT"):
            groups.setdefault(ob["door_id"], []).append(ob)
        ob.hide_render = True
    if not groups:
        return []
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = (
        (336, 552) if preview else (784, 1288)
    )
    sc.render.resolution_percentage = 100
    sc.cycles.samples = 8 if preview else 32
    cam = camera(sc, "Door portrait")
    sc.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.3
    cam.location = (0, -4, 1.1)
    cam.rotation_euler = (math.pi / 2, 0, 0)
    lamp(-1.35, 2.1, 2.6, (0.82, 0.92, 1), 115, 2, (0, 0, 1.1))
    lamp(1.3, 1.4, 1.4, (1, 0.84, 0.71), 53, 1.5, (0, 0, 1.1))
    files = []
    for key, objects in groups.items():
        anchor = next(ob for ob in objects if ob.get("layer") == "backing")
        inv = anchor.matrix_world.inverted()
        for ob in objects:
            ob.animation_data_clear()
            ob.visible_camera = True
            ob.matrix_world = inv @ ob.matrix_world
        layers = (
            ["leaf", "frame"]
            if any(o["layer"] == "leaf" for o in objects)
            else ["closed"]
        )
        for layer in layers:
            for ob in objects:
                ob.hide_render = layer != "closed" and ob["layer"] != layer
            file = (
                "door_"
                + safe(key)
                + {"leaf": "", "frame": "_frame", "closed": "_closed"}[layer]
                + ".png"
            )
            render(sc, out / file)
            files.append(file)
        for ob in objects:
            ob.hide_render = True
    return files


def bake_depth(sc, path, runoff=None):
    # Evaluate bevels, camera cutaways and object transforms for this frame.
    from mathutils.bvhtree import BVHTree

    sys.path.insert(0, str(HERE.parent / "tools"))
    import build_room

    graph = bpy.context.evaluated_depsgraph_get()
    verts, polys = [], []
    wet = []
    for ob in sc.objects:
        if (
            ob.type not in ("MESH", "FONT", "CURVE")
            or ob.hide_render
            or ob.get("glass_overlay")
            or not ob.visible_camera
        ):
            continue
        ev = ob.evaluated_get(graph)
        mesh = ev.to_mesh()
        try:
            if runoff:
                wet.extend([ob.get("reflection_mask") == "runoff"] * len(mesh.polygons))
            base = len(verts)
            verts.extend(ev.matrix_world @ v.co for v in mesh.vertices)
            polys.extend([base + i for i in p.vertices] for p in mesh.polygons)
        finally:
            ev.to_mesh_clear()
    # The game depth writer expects the vertical angle, Blender AUTO reports horizontal.
    cam = sc.camera
    lens = cam.data.lens
    try:
        cam.data.lens = lens * 16 / 9
        build_room.depth_png(cam, BVHTree.FromPolygons(verts, polys), str(path),
                             reflection=(wet, runoff) if runoff else None)
    finally:
        cam.data.lens = lens


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("room")
    parser.add_argument("--root", type=Path, default=HERE.parents[1])
    parser.add_argument("--final", action="store_true")
    parser.add_argument(
        "--survey",
        action="store_true",
        help="Small camera proofs without door portraits",
    )
    parser.add_argument("--camera", type=safe)
    parser.add_argument("--job", type=safe)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    if args.survey and args.final:
        parser.error("Survey images cannot be installed")
    root = args.root.resolve()
    stamp = fingerprint(root, args.room)
    spec, profile = read_plan(root, args.room)
    mode = "final" if args.final else "preview"
    out = root / "temp/room-art" / args.room / (args.job or mode)
    out.mkdir(parents=True, exist_ok=True)
    (out / "manifest.json").unlink(missing_ok=True)
    targets = [
        (i, c["id"])
        for i, c in enumerate(spec["cameras"], 1)
        if args.camera in [None, c["id"]]
    ]
    if not targets:
        raise ValueError("Unknown camera")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    warnings = []
    lib = str(HERE / "library")
    lab = profile["kit"] == "industrial"
    if lab:
        floor = industrial.build(spec, sc, lib, profile, warnings)
    else:
        if spec["doors"]:
            raise ValueError("The authored station has no door sockets")
        floor = station.build(spec, sc, lib)
    configure(sc)
    sc.view_settings.exposure = profile["exposure"]
    materials.apply(sc)
    if floor is not None:
        materials.wear(floor, lib, lab)
        if profile.get("incidents"):
            atlas = bpy.data.images.load(lib + "/outbreak.png", check_existing=True)
            materials.incidents(
                floor, [e for e in profile["incidents"] if e[1] == "floor"], atlas
            )
    for m in bpy.data.materials:
        if m.node_tree:
            materials.arrange(m.node_tree)
    cameras(sc, spec, lab)
    sc.cycles.samples = (64 if lab else 128) if args.final else 12
    sc.render.resolution_x, sc.render.resolution_y = (
        ((2560, 1440) if lab else (1920, 1080)) if args.final else (1024, 576)
    )
    sc.render.resolution_percentage = 100
    sc.render.filepath = "//cam_"
    bpy.ops.object.select_all(action="DESELECT")
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_perspective = "CAMERA"
    if args.survey:
        sc.render.resolution_x, sc.render.resolution_y = 640, 360
        sc.cycles.samples = 6
    else:
        bpy.ops.file.pack_all()
        bpy.ops.wm.save_as_mainfile(filepath=str(out / "room.blend"))
    files = []
    for i, key in targets:
        sc.frame_set(i)
        file = f"cam_{key}_paint.png"
        render(sc, out / file)
        files.append(file)
        if args.final:
            depth = f"cam_{key}_art_depth.png"
            runoff = None
            if profile.get("facility") in ("east_b3","east_b4") and any(s["id"] == "runoff" for s in spec.get("reflect", [])):
                runoff = out / f"cam_{key}_reflect_runoff.png"
                files.append(runoff.name)
            bake_depth(sc, out / depth, runoff)
            files.append(depth)
        for state, props in profile.get("sets", {}).items():
            hidden = [o for o in sc.objects if o.get("removable") in props]
            if {o["removable"] for o in hidden} != set(props):
                raise ValueError("Missing state geometry: " + state)
            for o in hidden:
                o.hide_render = True
            file = f"cam_{key}_paint_{safe(state)}.png"
            render(sc, out / file)
            files.append(file)
            for o in hidden:
                o.hide_render = False
        if profile.get("powered"):
            from geometry import mat

            signal = mat("Power restored", (0.03, 0.78, 1), 0.2, 0, 1.3)
            lamps = [
                (o, o.active_material) for o in sc.objects if o.get("powered_lamp")
            ]
            lights = [
                (o.data, tuple(o.data.color), o.data.energy)
                for o in sc.objects
                if "editor_light" in o or o.get("lift_signal")
            ]
            for obj, _ in lamps:
                obj.active_material = signal
            for light, _, energy in lights:
                if profile.get("facility") in ("generator", "stairwell"):
                    from synced_lights import linear
                    light.color = linear((0.72, 0.94, 1))
                    light.energy = energy * 1.55
                else:
                    light.color = (0.89, 0.94, 1)
                    light.energy = energy * 1.14
            file = f"cam_{key}_paint_powered.png"
            render(sc, out / file)
            files.append(file)
            for obj, original in lamps:
                obj.active_material = original
            for light, color, energy in lights:
                light.color = color
                light.energy = energy
    if not args.survey:
        # A lift can only travel once power is restored.
        if profile.get("powered"):
            for obj, _ in lamps:
                if obj.get("door_id"):
                    obj.active_material = signal
        files.extend(thresholds(sc, out, not args.final))
    if stamp != fingerprint(root, args.room):
        raise RuntimeError("Inputs changed during build. Rebuild the saved room.")
    manifest = dict(
        room=args.room,
        mode=mode,
        stamp=stamp,
        files=files,
        warnings=warnings,
        kit=profile["kit"],
    )
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2))
    print(json.dumps(manifest))


if __name__ == "__main__":
    main()
