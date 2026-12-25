import bpy
import assemblies
import fittings
import dressing
import washbay
import worksite
import ward
import mess
import commissary
import synced_lights
import random
from math import copysign, radians, pi, sin, cos, tau
from mathutils import Matrix, Vector
from geometry import box, mat, make, pipe, lamp, loc
from materials import finish_surface, incidents


def build(s, sc, D, profile, warnings):
    random.seed(41)
    H = s["wall_h"]

    def image(name):
        im = bpy.data.images.load(D + "/" + name + ".png")
        im.pack()
        return im

    atlas = image("surfaces")
    wallimg = image("wall")
    concrete = image("concrete")
    panel = image("a-ref")

    def material(label, idx, gain, rough, relief, scale=1, metal=0.6, source=atlas):
        m = mat(label, (0.2, 0.22, 0.23), 0.3, metal)
        finish_surface(m, source, idx, scale, gain, rough, relief)
        if source != atlas:
            nt = m.node_tree
            tex = next(n for n in nt.nodes if n.type == "TEX_IMAGE")
            uv = tex.inputs[0].links[0].from_node
            for i in [0, 1]:
                add = uv.inputs[i].links[0].from_node
                add.inputs[1].default_value = 0.015
                add.inputs[0].links[0].from_node.inputs[1].default_value = 0.97
        return m

    steel = material("Brushed alloy", (0, 1), (0.98, 1.04, 1.09), (0.22, 0.37), 0.00062)
    dark = material(
        "Parkerized", (1, 0), (0.38, 0.44, 0.49), (0.29, 0.48), 0.0014, 0.75
    )
    blue = material("Blue steel", (0, 1), (0.16, 0.22, 0.27), (0.25, 0.36), 0.0008)
    teal = material("Insulated pipe", (1, 1), (0.19, 0.62, 0.56), (0.22, 0.36), 0.0008)
    wall = material(
        "Aged enamel",
        (0, 0),
        (0.83, 0.78, 0.71),
        (0.34, 0.58),
        0.0008,
        0.245,
        0.21,
        wallimg,
    )
    floor = material(
        "Burnished concrete",
        (0, 0),
        (1.48, 1.71, 2.45) if profile.get("lab") else (0.43, 0.405, 0.38),
        (0.209, 0.283),
        0.0032,
        0.224,
        0.19,
        concrete,
    )
    sand = material(
        "Canvas",
        (0, 0),
        (1.05, 1.33, 1.94),
        (0.78, 0.93),
        0.004,
        2.1,
        0,
        image("canvas"),
    )
    nt = wall.node_tree
    tex = next(n for n in nt.nodes if n.type == "TEX_IMAGE")
    new = nt.nodes.new("ShaderNodeTexImage")
    new.image = image("enamel")
    nt.links.new(tex.inputs[0].links[0].from_socket, new.inputs[0])
    links = [l.to_socket for l in tex.outputs[0].links]
    mix = nt.nodes.new("ShaderNodeMixRGB")
    mix.inputs[0].default_value = 0.84
    nt.links.new(tex.outputs[0], mix.inputs[1])
    nt.links.new(new.outputs[0], mix.inputs[2])
    for t in links:
        nt.links.new(mix.outputs[0], t)
    seam = mat("Seams", (0.122, 0.108, 0.081), 0.86)

    black = mat("Rubber", (0.007, 0.009, 0.012), 0.55)
    yellow = mat("Hazard", (0.76, 0.38, 0.034), 0.42, 0.25)
    red = mat("Alarm", (1, 0.01, 0.004), 0.2, 0, 5)
    violet = mat("UV", tuple(profile["accent"]), 0.2, 0, 4)
    cyan = mat("Status", (0.04, 0.79, 1), 0.21, 0, 4.2)
    tube = mat("Flood", (1, 0.915, 0.82), 0.21, 0, 4)
    env = s.get("environment", {})
    lab = profile.get("lab", False)
    hall = profile.get("hall", False)
    tank = lab and not hall and not profile.get("facility")
    if lab:
        gun = material(
            "Satin graphite",
            (0, 0),
            (0.32, 0.36, 0.4),
            (0.24, 0.42),
            0.00052,
            0.69,
            0.44,
            image("drawers"),
        )
        bronze = material(
            "Machined edges", (0, 1), (1.1, 0.78, 0.48), (0.24, 0.4), 0.00045
        )
        lume = mat("Optical fibre", (0.04, 0.56, 0.86), 0.22, 0.15, 1.3)
        white = mat("Ivory markings", (0.85, 0.87, 0.75), 0.4, 0.12, 0.28)
        warm = mat("Worklight", (1, 0.64, 0.31), 0.25, 0, 6)
    cache = {}
    palette = dict(
        steel=steel,
        dark=dark,
        blue=blue,
        wall=wall,
        concrete=floor,
        teal=teal,
        canvas=sand,
    )
    if "stainless" in env.values() or any(
        p.get("art", {}).get("material") == "stainless" for p in s["props"]
    ):
        palette["stainless"] = material(
            "Mottled stainless",
            (0, 0),
            (0.68, 0.66, 0.61),
            (0.23, 0.43),
            0.00073,
            0.53,
            0.51,
            image("drawers"),
        )
    detailed = profile.get("layered_finish", False)
    if detailed:
        wall["painted_panel"] = True
        stock = image("lz_surface")
        utility = profile.get("facility") in {
            "stairwell",
            "decontamination",
            "lift_lobby",
            "maintenance",
            "service",
            "generator",
            "exit_shaft",
        }
        finish_surface(
            wall,
            stock,
            (1 if utility else 0, 1),
            1 / H,
            (0.65, 0.69, 0.76) if utility else (0.34, 0.36, 0.38),
            (0.31, 0.53),
            0.0014,
        )
        finish_surface(
            gun, stock, (0, 0), 0.64, (0.49, 0.53, 0.57), (0.25, 0.46), 0.001
        )
        finish_surface(
            steel, stock, (1, 0), 0.49, (0.45, 0.48, 0.54), (0.246, 0.415), 0.00068
        )
        floor["resin"] = s["id"] != "lz_stairwell"
        if s["id"] == "lz_stairwell":
            finish_surface(wall, stock, (1, 1), .32, (.72,.7,.62), (.52,.75), .003)
        if s["id"] == "lz_cafeteria":
            finish_surface(
                wall, stock, (1, 1), 0.333, (0.52, 0.62, 0.75), (0.34, 0.55), 0.0014
            )
            finish_surface(
                steel, stock, (1, 0), 0.74, (0.44, 0.43, 0.45), (0.39, 0.54), 0.0012
            )
            floor["mess"] = True
        if profile.get("facility") == "kitchen":
            floor["mess"] = True
    routes = profile.get("facility") in {
        "pharmacy", "north_b4", "west_b3", "maintenance", "server", "lift_lobby", "exit_shaft"
    }
    if routes:
        floor["clean_lab"] = True
        floor["weathering"] = .53 if profile["facility"] == "maintenance" else .42
    if profile.get("clean_lab"):
        wall["painted_panel"] = True
        wall["clean_lab"] = True
        retain = float(profile.get("weathering", 0.0))
        if not 0 <= retain <= 1:
            raise ValueError("Lab weathering must be between 0 and 1")
        finish_surface(
            wall,
            image("lz_surface"),
            (0, 1),
            1 / H,
            (0.39, 0.42, 0.45),
            (0.36, 0.5),
            0.00065,
            retain=retain,
        )
        floor["clean_lab"] = True
        floor["weathering"] = retain
    if hall:
        floor["sealed_tile"] = True
        for n in wall.node_tree.nodes:
            if n.type == "MIX_RGB" and not n.inputs[0].is_linked and abs(n.inputs[0].default_value-.23)<.001:
                n.inputs[0].default_value = .59
    cladding = palette.get(env.get("wall"), wall)
    ceiling = palette.get(env.get("ceiling"), blue)
    floor = palette.get(env.get("floor"), floor).copy()
    props = {p["name"]: p for p in s["props"]}

    def label(x, z, h, string, size, m):
        data = bpy.data.curves.new(string, "FONT")
        data.body = string
        data.align_x = "CENTER"
        data.align_y = "CENTER"
        data.size = size
        data.extrude = 0.001
        data.materials.append(m)
        o = bpy.data.objects.new(string, data)
        sc.collection.objects.link(o)
        o.rotation_euler.x = pi / 2
        o.location = loc(x, z, h)
        return o

    def part(x, z, h, w, d, t, m, b=0.004):
        return box(x, z, h, w, d, t, m, b, m.name)

    def group(start, x, z, ang, tag):
        rot = Matrix.Translation(loc(x, z, 0)) @ Matrix.Rotation(ang, 4, "Z")
        for o in list(sc.objects)[start:]:
            o.matrix_world = rot @ o.matrix_basis
            o["module"] = tag

    def screen(x, z, h):
        m = mat("Diagnostics", (0.1, 0.1, 0.1), 0.3, 0, 1.5)
        nt = m.node_tree
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = panel
        P = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs
        for k in ["Base Color", "Emission Color"]:
            nt.links.new(tex.outputs[0], P[k])
        o = make(
            "Telemetry",
            [
                loc(x + dx, z, h + dy)
                for dx, dy in [(-0.32, 0), (0.32, 0), (0.32, 0.33), (-0.32, 0.33)]
            ],
            [[0, 1, 2, 3]],
            m,
            0,
        )
        uv = o.data.uv_layers.new()
        for i, (u, v) in enumerate([(222, 114), (248, 114), (248, 101), (222, 101)]):
            uv.data[i].uv = (u / 640, 1 - v / 360)

    if lab:
        # Keep a local copy of each Forma plate for flush, scaled instances.
        before = len(sc.objects)
        bpy.ops.import_scene.gltf(filepath=D + "/fascia.glb")
        plates = {}
        for obj in list(sc.objects)[before:]:
            mesh = obj.data.copy()
            mesh.transform(obj.matrix_basis)
            mesh.materials.clear()
            plates[obj.name.split(".")[0]] = mesh
            bpy.data.objects.remove(obj, do_unlink=True)

    def fascia(x, z, h, w, t, finish, trim=None, depth=1):
        for key, m in (("shell", black), ("border", trim or steel), ("insert", finish)):
            obj = bpy.data.objects.new("Inlay " + key, plates[key].copy())
            sc.collection.objects.link(obj)
            obj.location = loc(x, z, h)
            obj.scale = (w, depth, t)
            obj.data.materials.append(m)
            edge = obj.modifiers.new("Lip", "BEVEL")
            edge.width = 0.0016
            edge.segments = 2
            edge.limit_method = "ANGLE"

    def inset(name, x, z, y, w, t, uv, lit=0.84, glazed=False):
        # UV corners in the painting's 320 x 180 contact sheet, clockwise from top left.
        key = "inset_" + name
        if key not in cache:
            cache[key] = image(key)
        stock = cache[key]
        m = mat("Inset " + name, (0.07, 0.08, 0.09), 0.32, 0.08, lit)
        tex = m.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = stock
        shader = next(
            node for node in m.node_tree.nodes if node.type == "BSDF_PRINCIPLED"
        )
        for slot in ("Base Color", "Emission Color"):
            m.node_tree.links.new(tex.outputs[0], shader.inputs[slot])
        if glazed:
            shader.inputs["Coat Weight"].default_value = 0.42
            shader.inputs["Coat Roughness"].default_value = 0.19
        # Rectify oblique photo references instead of stretching two triangles.
        a, b, c, d = [Vector(q) for q in uv]
        g, k = Matrix(((b.x - c.x, d.x - c.x), (b.y - c.y, d.y - c.y))).inverted() @ (
            a - b + c - d
        )
        n = 12
        verts, faces, coords = [], [], []
        for j in range(n + 1):
            for i in range(n + 1):
                u, v = i / n, j / n
                q = (a * (1 - u - v) + b * ((1 + g) * u) + d * ((1 + k) * v)) / (
                    1 + g * u + k * v
                )
                coords.append((q.x / 320, 1 - q.y / 180))
                verts.append(loc(x + w * (u - 0.5), z, y + t * (0.5 - v)))
                if i and j:
                    ix = len(verts) - 1
                    faces.append((ix - n - 2, ix - 1, ix, ix - n - 1))
        quad = make(name + " artwork", verts, faces, m, 0)
        layer = quad.data.uv_layers.new()
        for loop in quad.data.loops:
            layer.data[loop.index].uv = coords[loop.vertex_index]

    def swing(text, office):
        status = warm if hall or s["id"] in {"lz_service", "lz_office"} else red
        # Vented single leaf for hinged utility doors.
        part(0, 0.04, 0, 1.23, 0.09, 2.24, black)["layer"] = "backing"
        for sign in (-1, 1):
            u = sign * 0.56
            part(u, 0.104, 0, 0.095, 0.1, 2.16, dark, 0.01)
            part(u, 0.154, 0.04, 0.025, 0.009, 2.07, bronze)
            for h in (0.18, 1, 1.94):
                part(u, 0.16, h, 0.076, 0.03, 0.11, gun)
                pipe((u, 0.175, h + 0.052), (u, 0.18, h + 0.052), 0.011, steel)
        part(0, 0.115, 2.065, 1.27, 0.14, 0.166, dark, 0.018)
        part(0, 0.185, 2.09, 0.96, 0.01, 0.105, black)
        part(0, 0.193, 2.109, 0.894, 0.009, 0.062, status)
        part(0.691, 0.118, 1.06, 0.17, 0.116, 0.31, gun)
        part(0.691, 0.181, 1.09, 0.118, 0.02, 0.246, status)
        leaf = len(sc.objects)
        part(0, 0.11, 0.006, 1.036, 0.054, 2.055, wall if office else gun, 0.012)
        for u in (-0.188, 0.188):
            fascia(u, 0.137, 0.664, 0.36, 0.659, blue, steel, 0.47)
            part(u, 0.157, 0.391, 0.216, 0.006, 0.012, status)
            part(u * 2.35, 0.14, 1.346, 0.018, 0.009, 0.549, status)
        fascia(0, 0.137, 1.567, 0.68, 0.40, gun, bronze)
        part(0, 0.173, 1.41, 0.569, 0.02, 0.312, black)
        for j in range(7):
            part(0, 0.187, 1.424 + j * 0.041, 0.55, 0.026, 0.017, gun)
        label(0, 0.142, 1.235, text, 0.096, black if office else white)
        part(0.397, 0.159, 1.016, 0.124, 0.048, 0.165, black)
        part(0.31, 0.201, 1.064, 0.245, 0.043, 0.046, bronze)
        part(0, 0.143, 0.102, 0.82, 0.018, 0.105, black)
        for j in range(10):
            stripe = part(0, 0, -0.0465, 0.036, 0.008, 0.093, yellow, 0.001)
            stripe.location = loc((j - 4.5) * 0.078, 0.155, 0.1545)
            stripe.rotation_euler.y = 0.46
        for ob in list(sc.objects)[leaf:]:
            ob["layer"] = "leaf"

    def door(shut, text, dr):
        finish = steel if profile["door"]["finish"] == "steel" else wall
        color = tuple(profile["door"]["lamp"])
        if (lab and dr.get("look", {}).get("type") == "swing") or (
            lab and dr.get("to") == "lz_decontamination"
        ):
            return swing(
                text if len(text) < 14 else "DECON",
                s["id"] == "lz_office" or dr.get("to") == "lz_office",
            )
        if dr.get("passage", "").startswith("lift_"):
            destination = {"lz_north_b3": "B3", "lz_stairwell": "B4"}.get(
                dr.get("to"), "UP" if dr["passage"] == "lift_up" else "DN"
            )
            standby = profile.get("powered")
            status = mat(
                "Lift indicator",
                (1, 0.028, 0.012) if standby else (0.03, 0.78, 1),
                0.26,
                0,
                2.1,
            )
            part(0, 0.045, 0, 1.38, 0.09, 2.24, black)["layer"] = "backing"
            for side in (-1, 1):
                u = side * 0.263
                part(u, 0.104, 0.024, 0.522, 0.048, 1.98, steel, 0.006)["layer"] = (
                    "leaf"
                )
                for height, depth, finish in [
                    (0.082, 0.064, gun),
                    (0.5, 0.054, yellow),
                    (0.47, 0.02, dark),
                    (1.93, 0.028, gun),
                ]:
                    part(u, 0.13, height, 0.52, 0.008, depth, finish, 0.001)[
                        "layer"
                    ] = "leaf"
                for i in range(4):
                    part(u, 0.133, 1.694 + i * 0.039, 0.29, 0.012, 0.017, black, 0.002)[
                        "layer"
                    ] = "leaf"
                part(side * 0.012, 0.131, 0.028, 0.015, 0.008, 1.97, gun, 0.001)[
                    "layer"
                ] = "leaf"
                part(side * 0.61, 0.134, 0, 0.176, 0.129, 2.22, gun, 0.013)
                part(side * 0.55, 0.2, 0, 0.023, 0.02, 2.04, steel, 0.005)
                for y in (0.16, 1.91):
                    part(side * 0.628, 0.204, y, 0.102, 0.017, 0.041, dark)
            part(0, 0.143, 2, 1.39, 0.155, 0.237, gun, 0.018)
            part(0, 0.225, 2.026, 1.06, 0.027, 0.175, black, 0.012)
            caption = "EXIT SHAFT" if s["id"] == "lz_exit_shaft" else "LIFT    /    " + destination
            label(0, 0.246, 2.114, caption, 0.141, status)[
                "powered_lamp"
            ] = True
            part(0, 0.17, 0.002, 1.05, 0.212, 0.025, steel)
            for k in range(3):
                part(0, 0.157 + 0.034 * k, 0.027, 1.04, 0.01, 0.004, black, 0.001)
            part(0.626, 0.211, 0.88, 0.126, 0.055, 0.47, black, 0.009)
            part(0.626, 0.244, 1.22, 0.092, 0.012, 0.077, status)["powered_lamp"] = True
            for y in (1.01, 1.125):
                pipe((0.626, 0.233, y), (0.626, 0.252, y), 0.04, steel)
                pipe((0.626, 0.253, y), (0.626, 0.259, y), 0.027, status)[
                    "powered_lamp"
                ] = True
            if s["id"] == "lz_stairwell":
                from stairwell import prints
                start = len(sc.objects)
                prints()
                for obj in list(sc.objects)[start:]:
                    obj["layer"] = "leaf"
            return
        signal = mat("Door status", color, 0.21, 0, 4.2)
        if not shut and profile["door"].get("model") == "pressure":
            from pressure_door import pressure_door

            pressure_door(sc, D, part, label, text, color, steel, dark, black, yellow)
            return
        part(0, 0.044, 0, 1.23, 0.09, 2.24, black)["layer"] = "backing"
        for u in [-0.566, 0.566]:
            part(u, 0.081, 0, 0.084, 0.085, 2.19, blue, 0.013)
            part(u, 0.13, 0.06, 0.018, 0.014, 2.08, steel)
            for h in [0.22, 1.87]:
                part(u, 0.134, h, 0.092, 0.03, 0.118, steel)
        part(0, 0.101, 2, 1.2, 0.142, 0.2, dark, 0.026)
        if shut:
            for i in range(13):
                part(0, 0.102, i * 0.15 + 0.04, 1.04, 0.05, 0.14, dark, 0.012)
                part(0, 0.135, i * 0.15 + 0.148, 1.04, 0.015, 0.013, steel)
            for i in range(12):
                part(-0.486 + i * 0.088, 0.138, 0.012, 0.042, 0.02, 0.113, yellow)
            for x in [-0.44, 0, 0.44]:
                part(x, 0.18, 2.04, 0.072, 0.014, 0.066, red)
                lamp(x, 0.25, 2.07, (1, 0.018, 0.004), 4, 0.055)
        else:
            leaf = len(sc.objects)
            for x in [-0.261, 0.261]:
                part(x, 0.084, 0.024, 0.514, 0.052, 1.971, finish, 0.012)
            part(0, 0.112, 1.17, 0.403, 0.045, 0.45, blue, 0.04)
            part(0, 0.138, 1.22, 0.324, 0.018, 0.35, black, 0.038)
            for ob in list(sc.objects)[leaf:]:
                ob["layer"] = "leaf"
            part(0, 0.172, 2.027, 0.61, 0.038, 0.127, black, 0.012)
            part(0, 0.196, 2.06, 0.5, 0.012, 0.058, signal)
            part(0.57, 0.158, 0.9, 0.085, 0.042, 0.212, black)
            part(0.57, 0.181, 0.94, 0.037, 0.012, 0.086, signal)
            leaf = len(sc.objects)
            for x in [-0.24, 0.24]:
                part(x, 0.124, 0.24, 0.376, 0.026, 0.55, finish, 0.012)
                part(x, 0.124, 1.72, 0.38, 0.026, 0.16, finish)
                for dx in [-0.155, 0.155]:
                    for y in [0.29, 0.74, 1.76]:
                        pipe((x + dx, 0.138, y), (x + dx, 0.146, y), 0.011, dark)
            label(0, 0.119, 1.005, text, min(0.14, 1.35 / max(1, len(text))), black)
            for ob in list(sc.objects)[leaf:]:
                ob["layer"] = "leaf"
            lamp(0, 0.272, 2.08, color, 6, 0.14)
            part(0, 0.115, 0, 1.05, 0.014, 0.086, dark)
            for j in range(11):
                part(-0.47 + j * 0.094, 0.127, 0.036, 0.049, 0.01, 0.039, yellow)

    classic = profile.get("facility") not in (None, "exit_shaft", "server")

    custom_room = None
    if profile.get("facility") == "tank_hall":
        from containment import TankHall
        custom_room = TankHall(sc, s, D, part, group, image, label, material, wall, steel, gun, black, bronze, yellow)
    if profile.get("facility") == "research":
        from research import Research
        custom_room = Research(sc, s, D, part, group, image, label, material, wall, steel, gun, black, bronze, yellow)
    if profile.get("facility") == "checkpoint":
        from checkpoint import Checkpoint
        custom_room = Checkpoint(sc, s, D, part, group, image, label, material, wall, steel, gun, black, bronze, yellow)
        custom_room.bags = lambda prop: sandbags(prop)
    if profile.get("facility") == "office":
        from executive import Suite
        custom_room = Suite(sc, part, group, image, label, black, steel)

    elif profile.get("facility") == "service":
        from overhaul import Bay
        custom_room = Bay(sc, s, D, part, group, image, label, material, wall, steel, gun, black, bronze, yellow)

    elif profile.get("facility") == "east_b4":
        from utilities import Utilities
        custom_room = Utilities(sc, s, D, part, group, image, label, material, wall, steel, gun, black, bronze, yellow)

    def wallrun(length, openings, blocked):
        shaft_window = profile.get("facility") == "north_b3" and tag == "North"
        if shaft_window:
            # Four panels open onto the mapped shaft (local x 0 to 4 m).
            for u, span in ((-4, 8), (5.6, 4.8)):
                part(u, -.055, 0, span, .103, H, black)
        else:
            part(0, -0.055, 0, length, 0.103, 3.5, black)
        count = max(1, round(length / 0.81))
        width = length / count
        for j in range(count):
            x = -length / 2 + width * (j + 0.5)
            if shaft_window and 0 < x < 3.2:
                part(x, -.04, 0, width-.004, .09, .96, cladding)
                part(x, -.04, 2.32, width-.004, .09, H-2.32, cladding)
                continue
            part(x, -0.01, 0, width - 0.006, 0.023, H - 0.02, cladding, 0.003)
            if lab and not classic and not env.get("wall"):
                part(x, 0.003, 0, width - 0.006, 0.009, 1.12, blue)
                if all(abs(x - u) > 0.68 + width / 2 for u in openings):
                    fascia(x, 0.009, 0.632, width - 0.025, 0.916, gun, steel, 0.65)
                    part(x, 0.032, 0.949, width * 0.68, 0.012, 0.043, black)
                    part(
                        x,
                        0.039,
                        0.961,
                        width * 0.6,
                        0.005,
                        0.012,
                        lume if j % 3 != 1 else steel,
                    )
                    for k in range(5):
                        part(
                            x + width * 0.29,
                            0.034,
                            0.319 + k * 0.036,
                            width * 0.127,
                            0.007,
                            0.018,
                            black,
                            0.002,
                        )
                    if j % 2 == 0:
                        part(x, 0.026, 1.134, width - 0.005, 0.047, 0.048, dark)
                if (
                    j % 2 == 0
                    and j + 1 < count
                    and all(abs(x + width / 2 - u) > 0.8 + width for u in openings)
                ):
                    u = x + width / 2
                    fascia(u, 0.003, 1.739, width * 1.93, 1.011, cladding, gun, 0.52)
                    for k in (-1, 1):
                        part(
                            u + k * width * 0.79,
                            0.028,
                            1.539,
                            0.014,
                            0.009,
                            0.369,
                            blue,
                        )
                    if tank and (tag, j) in (("South", 4), ("East", 2)):
                        fascia(u, 0.026, 1.744, 1.132, 0.564, blue, steel)
                        if tag == "South":
                            screen(u - 0.123, 0.065, 1.571)
                            label(
                                u - 0.122,
                                0.067,
                                1.944,
                                "LINK    /    DIAGNOSTICS",
                                0.042,
                                white,
                            )
                            for i in range(6):
                                part(
                                    u + 0.351,
                                    0.065,
                                    1.584 + 0.057 * i,
                                    0.17,
                                    0.007,
                                    0.035,
                                    black,
                                )
                                part(
                                    u + 0.351,
                                    0.071,
                                    1.594 + 0.057 * i,
                                    0.115 - 0.011 * i,
                                    0.004,
                                    0.011,
                                    lume if i < 5 else warm,
                                )
                        else:
                            label(
                                u,
                                0.066,
                                1.923,
                                "C O N T A I N M E N T     /     0 4",
                                0.055,
                                white,
                            )
                            for i in range(3):
                                v = u + 0.302 * (i - 1)
                                fascia(v, 0.062, 1.706, 0.277, 0.265, dark, steel, 0.48)
                                label(v, 0.083, 1.728, "0" + str(i + 1), 0.099, white)
                                part(
                                    v,
                                    0.084,
                                    1.627,
                                    0.147,
                                    0.005,
                                    0.013,
                                    lume if i == 0 else red,
                                )
                    if tank and tag == "North":
                        label(
                            u,
                            0.029,
                            2.081,
                            "V A T    /    0" + str(j // 2 + 1),
                            0.073,
                            black,
                        )
            for h in [0.19, 1.38, 2.17, 2.78]:
                for dx in [-width / 2 + 0.033, width / 2 - 0.033]:
                    pipe((x + dx, 0.001, h), (x + dx, 0.006, h), 0.011, dark)
            if j % 4 == 1 and not blocked and not lab:
                for dx in [-0.043, 0.043]:
                    pipe((x + dx, 0.032, 2.02), (x + dx, 0.032, 2.947), 0.014, dark)
                part(x, 0.044, 2.09, 0.21, 0.091, 0.245, blue)
                part(x, 0.093, 2.101, 0.18, 0.018, 0.213, steel)
            if any(abs(x - u) < 0.65 + width * 0.5 for u in [*openings, *blocked]):
                continue
            if lab and not classic:
                # Flush service spine above the upper cabinets.
                if j % 3 == 1 and not (tag == "West" and abs(x - cz) < 1.02):
                    fascia(x, 0.021, 2.268, 0.56, 0.165, dark)
                    for i in range(8):
                        part(
                            x + (i - 3.5) * 0.051,
                            0.061,
                            2.221,
                            0.029,
                            0.007,
                            0.082,
                            blue,
                            0.001,
                        )
                continue
            if detailed and s["id"] == "lz_cafeteria":
                part(x, 0.004, 0, width - 0.006, 0.007, 0.93, gun)
                for z1 in (0.17, 0.24, 0.31):
                    part(x, 0.018, z1, width - 0.022, 0.022, 0.021, dark)
                if j % 3 == 0:
                    inset(
                        "lz_trim",
                        x,
                        0.021,
                        1.23,
                        width * 0.83,
                        0.227,
                        [(1, 46), (319, 46), (319, 88), (1, 88)],
                        lit=0.04,
                    )
                if j % 3 == 2:
                    for side in (-1, 1):
                        pipe(
                            (x + side * 0.04, 0.036, 2.24),
                            (x + side * 0.04, 0.036, H - 0.118),
                            0.019,
                            dark,
                        )
                    part(x, 0.047, 2.03, 0.22, 0.103, 0.25, gun, 0.017)
                    for side in (-1, 1):
                        part(x + side * 0.081, 0.106, 2.193, 0.018, 0.02, 0.018, steel)
                part(x, 0.012, 0.89, width, 0.017, 0.031, steel)
                if j % 3 == 1:
                    inset(
                        "lz_trim",
                        x,
                        0.015,
                        0.42,
                        width * 0.8,
                        0.196,
                        [(1, 1), (319, 1), (319, 44), (1, 44)],
                        lit=0.06,
                    )
            if (
                detailed
                and profile.get("facility") == "medbay"
                and tag in ("East", "West")
            ):
                if j == 3:
                    for k in (0, 0.056):
                        pipe((x + k, 0.048, 0.15), (x + k, 0.048, H - 0.41), 0.018, gun)
                    part(x, 0.048, 1.22, 0.19, 0.09, 0.26, steel)
                continue
            if detailed and H > 4 and j % 2 == 1 and tag in ("South", "North"):
                inset(
                    "lz_trim",
                    x,
                    0.032,
                    2.67,
                    width * 1.77,
                    0.33,
                    [(1, 1), (319, 1), (319, 44), (1, 44)],
                    lit=0.08,
                )
            if detailed and j % 4 == 0 and utility and H < 4:
                inset(
                    "lz_trim",
                    x,
                    0.021,
                    0.42,
                    width * 0.82,
                    0.33,
                    [(2, 137), (105, 137), (105, 179), (2, 179)],
                    lit=0.07,
                )
            if detailed and H > 4 and tag in ("East", "West", "South"):
                if j % 5 == 1 and tag == "South":
                    part(x, 0.032, 0.774, 0.584, 0.071, 0.104, dark)
                    part(x, 0.076, 0.801, 0.49, 0.014, 0.033, cyan)
                    lamp(x, 0.18, 0.82, (0.35, 0.8, 1), 3, 0.106)["bounce"] = True
                continue
            if classic and (
                tag in ("North", "South")
                and length < 4
                or profile["facility"]
                in ("decontamination", "kitchen", "cafeteria", "lift_lobby", "generator")
                or (
                    profile["facility"]
                    in (
                        "pharmacy",
                        "research",
                        "service",
                        "generator",
                        "armory",
                        "dorms",
                    )
                    and tag in ("East", "West")
                )
                or profile["facility"] == "security"
                or (profile["facility"] == "observation" and tag != "South")
                or (
                    profile["facility"]
                    in (
                        "west_b3",
                        "east_b3",
                        "east_b4",
                        "north_b4",
                        "north_b3",
                        "corridor",
                    )
                    and tag in ("South", "West")
                )
            ):
                continue
            part(x, 0.034, 1.53, width - 0.006, 0.074, 0.47, dark, 0.013)
            for h in [1.525, 1.982]:
                part(x, 0.081, h, width, 0.023, 0.024, steel)
            if j % (5 if classic else 3) == 2:
                screen(x, 0.084, 1.594)
            else:
                if detailed:
                    v = 1 if (j % 3 or utility) else 46
                    inset(
                        "lz_trim",
                        x,
                        0.116,
                        1.76,
                        width - 0.036,
                        0.369,
                        [(1, v), (319, v), (319, v + 42), (1, v + 42)],
                        lit=0.07,
                    )
                part(x, 0.08, 1.66, 0.405, 0.026, 0.215, black)
                for i in range(6):
                    part(x, 0.101, 1.665 + 0.034 * i, 0.392, 0.018, 0.014, blue)
                for dx in [-0.299, 0.299]:
                    part(x + dx, 0.086, 1.691, 0.062, 0.025, 0.13, steel)
            if (
                not (
                    detailed and profile.get("facility") == "medbay" and tag == "North"
                )
                and s["id"] != "lz_stairwell"
                and j % 3 != 1
                and (not classic or (length > 4 and j % 5 in (0, 1, 3)))
            ):
                part(x, 0.032, 0.774, 0.584, 0.071, 0.104, dark)
                part(x, 0.076, 0.801, 0.49, 0.014, 0.033, cyan)
                pool = lamp(
                    x, 0.205, 0.82, (0.35, 0.8, 1), 4.6 if detailed else 2, 0.106
                )
                if detailed:
                    pool["bounce"] = True
        if detailed:
            if H > 4 and s["id"] != "lz_stairwell":
                for u in (-length * 0.32, length * 0.32):
                    lamp(u, 0.227, 3.54, (0.59, 0.71, 0.86), 15, 0.38)["bounce"] = True
                    part(u, 0.105, 3.57, 0.96, 0.16, 0.085, gun)
                    part(u, 0.105, 3.55, 0.88, 0.155, 0.029, tube)
            if H > 4:
                for y in (2.91, 3.01, 3.06):
                    pipe((-length / 2, 0.045, y), (length / 2, 0.045, y), 0.027, gun)
            for u, (_, _, key, dr) in openings.items():
                col = (
                    (1, 0.028, 0.011)
                    if dr.get("passage") == "lift_up" and profile.get("powered")
                    else (0.07, 0.74, 1)
                )
                pool = lamp(u, 0.33, 2.16, col, 20 if H > 4 else 6.6, 0.132)
                if H > 4:
                    foot = lamp(u, 0.38, 0.84, col, 3, 0.157, (u, 1.3, 0))
                    foot["bounce"] = True
                    if col[0] == 1:
                        foot["lift_signal"] = True
                pool["bounce"] = True
                if col[0] == 1:
                    pool["lift_signal"] = True
        upper = len(sc.objects)
        for h, r, m in (
            []
            if detailed and s["id"] == "lz_cafeteria"
            else [
                (3.01, 0.066, dark),
                (3.139, 0.05, teal),
                (3.268, 0.065, steel),
                (3.392, 0.041, black),
            ]
        ):
            pipe((-length / 2, 0.095, h), (length / 2, 0.095, h), r, m)
        if detailed and s["id"] == "lz_cafeteria":
            for y1 in (3.14, 3.195, 3.26):
                pipe((-length / 2, 0.045, y1), (length / 2, 0.045, y1), 0.021, dark)
            for u in (-2.9, 0, 2.9):
                part(u, 0.074, 2.993, 1.15, 0.082, 0.09, gun)
                part(u, 0.118, 3.012, 1.1, 0.025, 0.028, dark if profile.get("failed_fixtures") else lume)
        if detailed and s["id"] != "lz_cafeteria":
            bays = max(2, round(length / 2))
            for k in range(bays):
                u = (k + 0.5) * length / bays - length / 2
                inset(
                    "lz_trim",
                    u,
                    0.174,
                    3.2,
                    length / bays - 0.01,
                    0.423,
                    [(1, 91), (319, 91), (319, 134), (1, 134)],
                    lit=0.04,
                )
        if lab and not (detailed and s["id"] == "lz_cafeteria"):
            part(0, 0.173, 2.911, length, 0.055, 0.135, gun)
            for i in range(4):
                u = (i - 1.5) * length / 4
                part(u, 0.203, 2.94, length / 4 - 0.14, 0.02, 0.045, black)
                part(u, 0.216, 2.953, length / 4 - 0.23, 0.008, 0.016, lume)
                part(u, 0.132, 3.015, 0.136, 0.18, 0.475, gun, 0.02)
                for k in (-1, 1):
                    part(u + k * 0.047, 0.226, 3.09, 0.013, 0.011, 0.302, steel)
        for i in range(0 if lab else 6):
            u = (i - 2.5) * length / 6
            part(u, 0.16, 2.936, 0.124, 0.12, 0.48, blue, 0.014)
            part(u, 0.222, 3, 0.072, 0.015, 0.312, steel)
            part(u, 0.125, 2.836, 0.76, 0.184, 0.076, dark)
            part(u, 0.159, 2.829, 0.582, 0.104, 0.018, violet)
            lamp(u, 0.22, 2.77, tuple(profile["accent"]), 3.7, 0.35, (u, 0, 2.19))
        part(0, 0.023, 2.91, length, 0.056, 0.046, dark)
        for obj in list(sc.objects)[upper:]:
            obj.location.z += H - 3.5
            if lab:
                obj["overhead"] = True
        for u, v in zip(
            [-length / 2] + [a + 0.61 for a in sorted(openings)],
            [a - 0.61 for a in sorted(openings)] + [length / 2],
        ):
            if v > u:
                part((u + v) / 2, 0.046, 0.023, v - u, 0.066, 0.087, blue)
                pipe((u, 0.048, 0.165), (v, 0.048, 0.165), 0.021, dark)
        for u, (shut, text, key, dr) in openings.items():
            start = len(sc.objects)
            door(shut, text, dr)
            # Seat the pressure frame in the wall rebate. Move the entire
            # assembly, including its portrait anchor and practical light.
            rebate = (
                0.065 if not shut and profile["door"].get("model") == "pressure" else 0
            )
            group(start, u, -rebate, 0, "door")
            for obj in list(sc.objects)[start:]:
                obj["door_id"] = key
                if (
                    profile.get("powered")
                    and dr.get("passage", "").startswith("lift")
                    and obj.type == "MESH"
                    and obj.active_material
                    and "reader" in obj.active_material.name
                ):
                    obj["powered_lamp"] = True
                obj["layer"] = obj.get("layer", "frame")

    xs, zs = zip(*s["floor"])
    X = (max(xs) - min(xs)) / 2
    Z = (max(zs) - min(zs)) / 2
    cx, cz = (max(xs) + min(xs)) / 2, (max(zs) + min(zs)) / 2
    outline = list(s["floor"])

    def runs():
        return list(zip(outline, outline[1:] + outline[:1]))

    if sum(x * b - z * a for (x, z), (a, b) in runs()) < 0:
        outline.reverse()
    edges = []
    for (x, z), (a, b) in runs():
        if (x == a) == (z == b):
            raise ValueError("Industrial floor edges must follow the grid")
        angle, side = (
            (0, "North")
            if a > x
            else (pi, "South")
            if a < x
            else (-pi / 2, "East")
            if b > z
            else (pi / 2, "West")
        )
        edges.append(((x + a) / 2, (z + b) / 2, angle, abs(a - x) + abs(b - z), side))
    if len(edges) == 4:
        edges.sort(key=lambda e: ("North", "East", "South", "West").index(e[4]))

    def nearest(x, z):
        def distance(e):
            across = (x - e[0]) * sin(e[2]) + (z - e[1]) * cos(e[2])
            beyond = max(0, abs(coord(x, z, e)) - e[3] / 2)
            return across**2 + beyond**2

        return min(edges, key=distance)

    def coord(x, z, e):
        return (x - e[0]) * cos(e[2]) - (z - e[1]) * sin(e[2])

    def kind(p):
        if p.get("art"):
            return p["art"]["asset"]
        return profile.get("props", {}).get(p["name"], p.get("relief", "box"))

    doors = {}
    used = set()
    for dr in s.get("doors", []):
        if dr.get("passage", "").startswith("ladder"):
            continue
        pos = props.get("door_" + dr["to"])
        if pos and pos["name"] not in used:
            x, _, z = pos["pos"]
            used.add(pos["name"])
        else:
            x, z = [sum(a) / len(a) for a in zip(*dr["zone"])]
        e = nearest(x, z)
        doors[dr["id"]] = (e, coord(x, z, e), dr)
    removable = {name for names in profile.get("sets", {}).values() for name in names}

    def bore(target, cutter):
        cut = target.modifiers.new("Cold cell opening", "BOOLEAN")
        cut.operation = "DIFFERENCE"
        cut.object = cutter
        cut.solver = "EXACT"
        target.modifiers.move(len(target.modifiers) - 1, 0)
        with bpy.context.temp_override(object=target, active_object=target):
            bpy.ops.object.modifier_apply(modifier=cut.name)

    for name in removable:
        if name in props and props[name].get("art"):
            raise ValueError(
                f"{name} has scripted states. Restore its automatic art before rendering."
            )
    for edge in edges:
        x, z, ang, length, tag = edge
        start = len(sc.objects)
        openings = {}
        blocked = []
        for key, (e, u, dr) in doors.items():
            if e == edge:
                openings[u] = (False, dr.get("sign", ""), key, dr)
        for p in props.values():
            px, _, pz = p["pos"]
            if nearest(px, pz) != edge:
                continue
            u = coord(px, pz, edge)
            if p["name"].startswith("shut_"):
                openings[u] = (
                    kind(p) == "shutter",
                    p["name"][5:].replace("_", " ").upper(),
                    p["name"],
                    {},
                )
            elif kind(p) in ("cold", "clipboard", "tickets", "vending", "banner"):
                blocked.append(u)
        if custom_room:
            custom_room.wall(tag, length, H)
            for u, (shut, text, key, dr) in openings.items():
                anchor = len(sc.objects)
                if profile.get("facility") in ("research","tank_hall"):
                    custom_room.door(text)
                else:
                    door(shut, text, dr)
                group(anchor, u, 0, 0, "door")
                for obj in list(sc.objects)[anchor:]:
                    obj["door_id"] = key
                    obj["layer"] = obj.get("layer", "frame")
            group(start, x, z, ang, tag)
            continue
        wallrun(length, openings, blocked)
        facility = profile.get("facility")
        if facility in {
            "armory",
            "research",
            "cafeteria",
            "kitchen",
            "medbay",
            "dorms",
            "maintenance",
            "generator",
            "security",
            "office",
            "stairwell",
            "service",
            "pharmacy",
            "observation",
            "tank_hall",
            "lift_lobby",
            "north_b3",
            "north_b4",
            "east_b3",
            "east_b4",
            "west_b3",
            "corridor",
        }:
            # Dress empty stretches only. Keep the door openings and signs unobstructed.
            for j in range(max(1, round(length / 3.15))):
                u = (j + 0.5) * length / max(1, round(length / 3.15)) - length / 2
                if facility == "north_b3" and tag == "North" and -1 < u < 3.5:
                    continue
                if any(abs(u - a) < 1.44 for a in openings):
                    continue
                if facility in {
                    "armory",
                    "cafeteria",
                    "research",
                    "medbay",
                    "kitchen",
                    "dorms",
                    "office",
                } and tag in ("South", "North"):
                    continue
                if (
                    facility
                    in {
                        "corridor",
                        "east_b3",
                        "east_b4",
                        "west_b3",
                        "north_b3",
                        "north_b4",
                    }
                    and length > 9
                ):
                    if j % 2 == 0:
                        pipe((u, 0.065, 0.17), (u, 0.065, 2.52), 0.027, steel)
                        fascia(u, 0.064, 1.951, 0.294, 0.468, dark)
                        for a in [-1, 0, 1]:
                            part(u, 0.109, 1.94 + a * 0.067, 0.178, 0.018, 0.02, steel)
                    continue
                if classic:
                    continue
                fascia(u, 0.05, 1.66, 1.28, 0.4, dark)
                screen(u - 0.144, 0.09, 1.496)
                for k in range(6):
                    part(
                        u + 0.377,
                        0.094,
                        1.53 + k * 0.045,
                        0.254,
                        0.015,
                        0.022,
                        steel if k != 1 else lume,
                    )
            if facility == "cafeteria" and tag == "North":
                fascia(-1, 0.11, 1.705, 4.84, 1.37, gun)
                inset(
                    "cafeteria",
                    -1,
                    0.154,
                    1.706,
                    4.74,
                    1.266,
                    [(112, 34), (181, 34), (181, 56), (114, 56)],
                )
            if facility == "research" and tag == "South":
                fascia(0, 0.077, 1.66, 2.16, 1.09, gun)
                inset(
                    "research",
                    0,
                    0.126,
                    1.66,
                    2.07,
                    1.005,
                    [(134, 24), (195, 24), (194, 54), (134, 54)],
                )
            if facility == "medbay" and tag == "North":
                for i, u in enumerate([-2.2, 0, 2.2]):
                    label(
                        u, 0.092, 2.186, "0" + str(i + 1), 0.244, dark
                    ).visible_shadow = False
                    fascia(u, 0.085, 1.316, 1.24, 0.21, dark)
                    for k in range(5):
                        pipe(
                            (u - 0.49 + k * 0.11, 0.119, 1.31),
                            (u - 0.49 + k * 0.11, 0.142, 1.31),
                            0.041,
                            red if k == 1 else teal,
                        )
                    part(u + 0.297, 0.139, 1.29, 0.389, 0.012, 0.032, lume)
                    part(u, 0.119, 1.09, 1.02, 0.022, 0.03, cyan)
            if facility == "medbay" and tag == "South":
                part(-1.78, 0.139, 1.979, 2.38, 0.22, 0.076, gun)
                part(-1.78, 0.246, 1.964, 2.1, 0.018, 0.036, tube if detailed else cyan)
                if detailed:
                    for side in (-1, 1):
                        pipe(
                            (-1.78 + side * 1.04, 0.082, 1.076),
                            (-1.78 + side * 1.04, 0.082, 1.99),
                            0.02,
                            gun,
                        )
                    for vent_x in (-2.85, 0.34):
                        inset(
                            "lz_trim",
                            vent_x,
                            0.056,
                            2.49,
                            0.98,
                            0.239,
                            [(1, 1), (319, 1), (319, 44), (1, 44)],
                            lit=0.058,
                        )
                lamp(-1.78, 0.39, 1.92, (0.56, 0.86, 1), 12, 0.31, (-1.78, 0.61, 1.02))
            if facility == "kitchen" and tag == "West":
                part(.31,.065,1.055,1.34,.104,.91,gun,.024)
                inset(
                    "commissary",
                    0.31,
                    0.121,
                    1.51,
                    1.26,
                    0.825,
                    [(u/4.2, v/4.2) for u, v in [(1176,145),(1296,121),(1308,198),(1184,213)]],
                    lit=0.87,
                )
                for i in range(4):
                    part(-2.41 + i * 1.45, 0.02, 1.92, 0.94, 0.062, 0.032, lume)
            if facility == "pharmacy" and tag == "West":
                inset(
                    "pharmacy",
                    0.01,
                    0.066,
                    1.63,
                    0.65,
                    0.82,
                    [(0, 65), (15, 61), (26, 91), (3, 101)],
                    lit=0.52,
                )
            if facility == "medbay" and tag == "East":
                inset(
                    "pharmacy",
                    -1.6,
                    0.086,
                    1.61,
                    0.46,
                    0.59,
                    [(0, 65), (15, 61), (26, 91), (3, 101)],
                    lit=0.5,
                )
            if facility == "maintenance" and tag == "North":
                u = props["door_lz_pharmacy"]["pos"][0]
                part(u, .113, 1.46, 1.03, .055, .27, gun)
                label(u, .145, 1.60, "B4   /   PHARMACY", .098, white)
            sign = {
                ("cafeteria", "South"): "MESS     /     04",

                ("medbay", "South"): "04    /    TRIAGE",
                ("dorms", "North"): "CREW    /    B3",
                ("dorms", "South"): "REST   AREA",
                ("research", "North"): "RESEARCH    /    B3",
            }.get((facility, tag))
            if sign:
                u = 2.1 if facility in {"dorms", "medbay"} else 0
                if detailed and facility == "cafeteria":
                    part(0, 0.034, 1.63, 3.782, 0.065, 0.887, steel, 0.016)
                    label(0, 0.073, 1.76, "M E S S    /    0 4", 0.41, black)
                    label(
                        0,
                        0.073,
                        1.367,
                        "L A Z A R E T      /      S T A F F   O N L Y",
                        0.072,
                        black,
                    )
                    part(0, 0.091, 1.097, 4.622, 0.041, 0.013, lume)
                    for u in (-2.41, 2.41):
                        fascia(u, 0.033, 1.73, 0.79, 0.596, gun)
                        screen(u, 0.088, 1.55)
                elif facility == "medbay":
                    label(-1.78, 0.104, 2.244, sign, 0.165, gun)
                else:
                    fascia(u, 0.067, 1.83, 2.45, 0.554, blue)
                    label(u, 0.11, 1.83, sign, 0.19, white)
            if facility == "generator" and tag in ["North", "South"]:
                for a in range(5):
                    pipe(
                        (-length / 2, 0.095, 3.04 + a * 0.121),
                        (length / 2, 0.095, 3.04 + a * 0.121),
                        0.048,
                        steel if a % 2 else blue,
                    )
        if profile.get("facility") == "generator":
            import power_array
            power_array.wall_bay(tag, length, fascia, label, steel, gun, black, bronze, white)
        if profile.get("facility") == "decontamination" and tag in ("East", "West"):
            for u in [-3.23, 0, 3.23]:
                part(u, 0.064, 0.125, 0.129, 0.054, 2.4, gun)
                part(u, 0.105, 0.15, 0.035, 0.01, 2.38, red)
                for side in (-1, 1):
                    a = u + side * 0.095
                    pipe((a, 0.092, 0.075), (a, 0.092, 2.57), 0.031, steel)
                for y in [0.35, 1.56, 2.31]:
                    pipe((u, 0.095, y), (u, 0.149, y), 0.09, bronze)
                    pipe((u, 0.15, y), (u, 0.16, y), 0.061, black)
            part(0, 0.14, 0.003, length, 0.162, 0.006, dark)
            for i in range(90):
                part((i - 44.5) * length / 90, 0.14, 0.01, 0.021, 0.15, 0.002, steel)
        if (
            profile.get("facility")
            in {"corridor", "east_b4", "north_b4", "north_b3", "east_b3", "west_b3"}
            and length > 9
        ):
            deckname = "B3" if s["id"].endswith("b3") else "B4"
            for side in [-1, 1]:
                part(
                    side * length * 0.25,
                    0.5,
                    0.001,
                    length * 0.49,
                    0.043,
                    0.002,
                    yellow if deckname == "B4" or facility == "east_b3" else steel,
                )
            for i in range(0 if facility in ("east_b3","north_b3") else round(length / 4)):
                u = -length / 2 + 2 + 4 * i
                if all(abs(a - u) > 1.05 for a in openings):
                    fascia(u, 0.064, 1.54, 0.627, 0.408, blue)
                    label(
                        u, 0.102, 1.57, deckname + "  /  %02d" % (i + 1), 0.115, white
                    )
                    part(u, 0.102, 1.41, 0.4, 0.01, 0.018, violet)
                    if facility == "west_b3":
                        pipe(
                            (u - 0.92, 0.108, 0.97),
                            (u + 0.92, 0.108, 0.97),
                            0.039,
                            steel,
                        )
                        for off in (-0.81, 0.81):
                            pipe((u + off, 0, 0.97), (u + off, 0.11, 0.97), 0.029, dark)
                    if facility == "north_b4":
                        part(u, 0.06, 0.432, 1.07, 0.084, 0.049, red)
                    if facility == "east_b3":
                        part(u + 0.81, 0.057, 1.19, 0.176, 0.095, 0.384, dark)
                        part(u + 0.81, 0.113, 1.408, 0.117, 0.012, 0.103, lume)
        if profile.get("facility") == "server" and tag == "South":
            # Return air handling on the wall opposite the banks.
            for u in (-1.68, 1.68):
                fascia(u, 0.057, 1.736, 1.52, 1.065, gun)
                part(u, 0.098, 1.304, 1.36, 0.017, 0.842, black)
                for k in range(13):
                    part(
                        u,
                        0.123,
                        1.33 + k * 0.064,
                        1.32,
                        0.052,
                        0.025,
                        steel if k % 4 == 0 else blue,
                    )
                for y in (0.22, 0.64, 1.04):
                    part(u, 0.084, y, 1.45, 0.113, 0.046, gun)
            fascia(0, 0.076, 1.699, 1.54, 0.815, dark)
            label(0, 0.116, 1.92, "COOLING   /   B3", 0.122, white)
            screen(-0.25, 0.117, 1.448)
            for i in range(6):
                part(
                    0.366,
                    0.121,
                    1.46 + i * 0.053,
                    0.368,
                    0.009,
                    0.023,
                    lume if i < 4 else steel,
                )
            for u in (-2.82, -2.62, 2.62, 2.82):
                pipe((u, 0.095, 0), (u, 0.095, H - 0.5), 0.081, gun)
                for h in (0.18, 1.03, 2.28):
                    pipe((u, 0.095, h), (u, 0.095, h + 0.085), 0.094, steel)
        if profile.get("facility") == "exit_shaft" and tag in ("East", "West"):
            pipe((-1.94, 0.152, 0.873), (1.94, 0.152, 0.873), 0.032, steel)
            for u in (-1.78, -0.6, 0.6, 1.78):
                pipe((u, 0.03, 0.873), (u, 0.16, 0.873), 0.039, gun)
            if tag == "West":
                fascia(-0.42, 0.085, 1.826, 1.63, 0.589, dark)
                label(-0.42, 0.124, 1.905, "L A Z A R E T", 0.166, white)
                label(
                    -0.42, 0.124, 1.707, "SERVICE   LIFT     /     800 KG", 0.069, warm
                )
                for u in (-1.64, 1.64):
                    part(u, 0.077, 1.11, 0.12, 0.08, 1.28, gun)
                    part(u, 0.123, 1.16, 0.045, 0.02, 1.18, warm)
            else:
                fascia(0.31, 0.081, 1.47, 1.04, 0.351, dark)
                label(0.31, 0.122, 1.47, "SURFACE    ^", 0.112, white)
                for u in (-1.68, 1.68):
                    pipe((u, 0.095, 0), (u, 0.095, H - 0.45), 0.06, steel)

        if hall and tag == "West" and length > 5:
            # Close off the exposed rack ends on the outside corner.
            part(-length / 2 - 0.117, 0.104, H - 0.912, 0.249, 0.25, 0.923, gun, 0.018)
            for y in (H - 0.87, H - 0.137):
                part(-length / 2 - 0.117, 0.104, y, 0.268, 0.268, 0.086, steel)
        if hall and tag == "North" and length > 6:
            for v in (-2.72, 0.896):
                fascia(v, 0.052, 1.708, 1.13, 0.53, blue)
                screen(v - 0.105, 0.092, 1.541)
                for k in range(5):
                    part(v + 0.361, 0.095, 1.562 + k * 0.064, 0.137, 0.01, 0.034, black)
                    part(v + 0.36, 0.102, 1.573 + k * 0.064, 0.102, 0.008, 0.01, lume)

            u = length / 2 - 1.08
            fascia(u, 0.076, 1.8, 1.63, 0.536, dark)
            label(u, 0.119, 1.878, "OFFICE      /      B4    >", 0.117, white)
            label(u, 0.119, 1.714, "SERVICE    /    BAY   >", 0.105, warm)
        if hall and tag == "South" and length > 6:
            fascia(length / 2 - 1.42, 0.037, 2.081, 1.42, 0.56, gun)
            for i in range(8):
                part(
                    length / 2 - 1.42,
                    0.078,
                    1.866 + i * 0.058,
                    1.264,
                    0.029,
                    0.03,
                    black,
                )
            fascia(0, 0.06, 1.67, 1.83, 0.63, blue)
            screen(-0.46, 0.103, 1.506)
            label(0.37, 0.105, 1.715, "LAZARET", 0.142, white)
            label(0.37, 0.105, 1.565, "B4    /    RELAY", 0.071, lume)
        if tank and tag == "South":
            # The face of the south wall points north.
            sign_x = cx - next(
                (o["pos"][0] for o in s.get("meshes", []) if o["type"] == "vr_chair"),
                cx,
            )
            fascia(sign_x, 0.109, 2.21, 1.51, 0.322, dark)
            part(sign_x, 0.149, 2.091, 1.14, 0.006, 0.012, lume)
            label(sign_x, 0.149, 2.23, "NEURAL   /   LINK", 0.125, white)
            for u in (-0.674, 0.674):
                for v in (2.125, 2.298):
                    pipe((sign_x + u, 0.14, v), (sign_x + u, 0.15, v), 0.013, bronze)
        if tank and tag == "West":
            bay = cz - next(
                (o["pos"][2] for o in s.get("meshes", []) if o["type"] == "armor_case"),
                cz,
            )
            fascia(bay, 0.079, 2.195, 1.24, 0.273, dark)
            label(bay, 0.12, 2.192, "SUIT   /   04", 0.117, white)
            part(bay, 0.097, 2.345, 1.23, 0.18, 0.067, dark)
            part(bay, 0.19, 2.354, 1.12, 0.02, 0.02, lume)
        if facility == "north_b3":
            import north_b3
            north_b3.signs(openings, label, gun, steel, white)
        # Clear the wall skin behind working drawers in wall-local coordinates.
        for name in sorted(removable):
            p = props.get(name)
            if not p or kind(p) != "cold":
                continue
            px, ph, pz = p["pos"]
            if nearest(px, pz) != edge:
                continue
            u = coord(px, pz, edge)
            width = p["size"][2 if abs(ang) == pi / 2 else 0]
            top = ph + p["size"][1] - 0.07
            cutter = part(
                u, 0, ph + 0.07, width - 0.14, 0.42, top - ph - 0.07, black, 0
            )
            for obj in list(sc.objects)[start:-1]:
                if obj.type != "MESH":
                    continue
                pts = [obj.matrix_basis @ Vector(v) for v in obj.bound_box]
                if (
                    min(v.x for v in pts) < u + width / 2
                    and max(v.x for v in pts) > u - width / 2
                    and min(v.z for v in pts) < top
                    and max(v.z for v in pts) > ph + 0.07
                ):
                    bore(obj, cutter)
            bpy.data.objects.remove(cutter, do_unlink=True)
        group(start, x, z, ang, tag)
        if len(edges) > 4:
            for ob in list(sc.objects)[start:]:
                ob["edge_plane"] = x if tag in ("West", "East") else z

    def deck(cx, cz, X, Z):
        if custom_room:
            custom_room.deck(cx, cz, X, Z, H)
            return
        if profile.get("facility") and len(edges) == 4:
            # Continue the floor and ceiling past a cutaway wall for exterior fight views.
            lo = min([cz - Z] + [c["pos"][2] for c in s["cameras"]])
            hi = max([cz + Z] + [c["pos"][2] for c in s["cameras"]])
            if lo < cz - Z:
                part(cx, (lo + cz - Z) / 2, -0.08, 2 * X, cz - Z - lo, 0.08, floor)
            if hi > cz + Z:
                part(cx, (hi + cz + Z) / 2, -0.08, 2 * X, hi - cz - Z, 0.08, floor)
            if hi - lo > 2 * Z + 0.01:
                part(cx, (hi + lo) / 2, H + 0.09, 2 * X, hi - lo, 0.08, ceiling)
                for side in (-1, 1):
                    part(
                        cx + side * (X + 0.09),
                        (hi + lo) / 2,
                        0,
                        0.04,
                        hi - lo,
                        H + 0.1,
                        cladding,
                    )
        nx, nz = (
            ((16, 15) if lab else (7, 9))
            if len(edges) == 4
            else (max(1, round(4 * X)), max(1, round(4 * Z)))
        )
        if detailed:
            unit = 0.697 if s["id"] == "lz_cafeteria" else 1.26
            nx, nz = round(2 * X / unit), round(2 * Z / unit)
        if routes:
            nx, nz = round(2 * X / .45), round(2 * Z / .45)
            if profile["facility"] == "server":
                nx, nz = 16, 15  # Match the punched deck panels.
        deck_start = len(sc.objects)
        for i in range(nx):
            for j in range(nz):
                part(
                    cx + ((2 * i + 1) / nx - 1) * X,
                    cz + ((2 * j + 1) / nz - 1) * Z,
                    -0.08,
                    2 * X / nx - (0.005 if hall else 0.003),
                    2 * Z / nz - (0.005 if hall else 0.003),
                    0.08,
                    floor,
                    0.002,
                )
        part(cx, cz, -0.15, 2 * X, 2 * Z, 0.065, black)
        if profile.get("facility") == "maintenance":
            import service_routes
            service_routes.open_hatch(props["door_lz_pharmacy"], list(sc.objects)[deck_start:],
                                      bore, steel, gun, black, yellow)
        part(cx, cz, H, 2 * X, 2 * Z, 0.08, ceiling)
        for i in range(-4, 5):
            part(cx + i * X / 5, cz, H - 0.008, 0.013, 2 * Z, 0.009, dark)

    # Pair crossings of each horizontal band so the deck never spans a recess.
    levels = sorted(set(zs))
    for lo, hi in zip(levels, levels[1:]):
        mid = (lo + hi) / 2
        cuts = sorted(x for (x, z), (_, b) in runs() if min(z, b) < mid < max(z, b))
        for a, b in zip(cuts[::2], cuts[1::2]):
            deck((a + b) / 2, mid, (b - a) / 2, (hi - lo) / 2)
    synced = env.get("lights") == "sync"
    if synced and not custom_room and profile.get("facility") not in ("dorms", "armory", "security"):
        for i, source in enumerate(s.get("lights", [])):
            x, h, z = source["pos"]
            if profile.get("facility") == "exit_shaft":
                continue  # Caged bulb below the mesh in service_routes.
            if h < H - 0.65 or h > H or source.get("energy", 1) <= 0:
                continue
            bulb = mat(
                f"Ceiling diffuser {i}",
                synced_lights.linear(source.get("color", [1] * 3)),
                0.27,
                0,
                3.2 * env.get("brightness", 1),
            )
            w = min(1.48, 0.5 * X)
            part(x, z, H - 0.036, w, 0.38, 0.033, black)
            for dz in (-0.11, 0.11):
                part(x, z + dz, H - 0.047, w - 0.10, 0.062, 0.02, bulb)
    for z in [] if synced else [cz - round(Z * 2 / 3, 2), cz + round(Z * 2 / 3, 2)]:
        for x in [cx - round(X * 2 / 3, 3), cx, cx + round(X * 2 / 3, 3)]:
            w = min(2.48, 0.57 * X)
            part(x, z, H - 0.036, w, 0.46, 0.033, black)
            for dz in [-0.145, 0.145]:
                part(x, z + dz, H - 0.047, w - 0.15, 0.074, 0.02, tube)
            lamp(
                x,
                z,
                H - 0.113,
                tuple(profile["key"]),
                46 * X * Z / 25.2 * env.get("intensity", 1),
                0.62,
                (x, z, 0),
            )

    def sandbags(p):
        x, h, z = p["pos"]
        w, t, d = p["size"]
        for row in range(6):
            n = round(w / 0.58)
            cuts = (
                [0]
                + [(j - 0.5 * float(row % 2)) * w / n for j in range(1, n + row % 2)]
                + [w]
            )
            for a, b in zip(cuts, cuts[1:]):
                vs = []
                fs = []
                N = 24
                R = 14

                def curve(v, k):
                    return copysign(abs(v) ** k, v)

                seed = random.random() * 6
                for i in range(R + 1):
                    a0 = pi * (i / R - 0.5)
                    k = curve(cos(a0), 0.36)
                    xx = curve(sin(a0), 0.55)
                    for j in range(N):
                        angle = tau * j / N
                        yy = curve(cos(angle), 0.63)
                        zz = curve(sin(angle), 0.63)
                        r = k * (
                            1
                            + 0.081 * sin(i * 2 + angle * 5 + seed)
                            + 0.063 * sin(12 * angle + seed)
                            + 0.043 * sin(19 * angle - i)
                        )
                        vs.append(
                            loc(
                                x - w / 2 + (a + b) / 2 + xx * (b - a) * 0.514,
                                z + yy * r * d * 0.484 + 0.018 * sin(seed),
                                h
                                + (
                                    row
                                    + 0.5
                                    + zz * r * 0.575
                                    + 0.072 * sin(i + seed)
                                    + 0.07 * xx * sin(seed)
                                )
                                * t
                                / 6,
                            )
                        )
                for i in range(R):
                    for j in range(N):
                        k = i * N + j
                        l = i * N + (j + 1) % N
                        fs.append([k, k + N, l + N, l])
                o = make("Ballistic sandbag", vs, fs, sand, 0)
                for poly in o.data.polygons:
                    poly.use_smooth = True
                cu = bpy.data.curves.new("Welt", "CURVE")
                cu.dimensions = "3D"
                cu.bevel_depth = 0.004
                cu.bevel_resolution = 1
                sp = cu.splines.new("POLY")
                sp.points.add(R)
                for i, pt in enumerate(sp.points):
                    pt.co = (*(Vector(vs[i * N]) + Vector((0, -0.002, 0.002))), 1)
                ob = bpy.data.objects.new("Canvas seam", cu)
                sc.collection.objects.link(ob)
                cu.materials.append(seam)

    def banner(p):
        from orison import insignia
        x, h, z = p["pos"]
        w, t, d = p["size"]
        part(x, z + 0.05, h, w, 0.105, t, blue, 0.023)
        part(x, z + 0.109, h + 0.042, w - 0.09, 0.019, t - 0.084, blue)
        porcelain = mat("Orison opal glass", (.77,.89,1), .26, .18, 1.65)
        insignia(x, z+.149, h+.616*t, .36*w, porcelain)
        label(x, z+.139, h+.247*t, "O R I S O N", .142*t, porcelain)
        for dx in [-1.4, 1.4]:
            for dh in [0.09, 1.41]:
                pipe(
                    (x + dx, z + 0.12, h + dh),
                    (x + dx, z + 0.138, h + dh),
                    0.023,
                    steel,
                )

    def console(p):
        x, h, z = p["pos"]
        part(x, z, 0, 0.6, 0.4, 1.2, blue, 0.029)
        part(x, z + 0.207, 0.08, 0.54, 0.026, 1.034, dark)
        part(x, z + 0.23, 0.55, 0.44, 0.038, 0.44, black, 0.012)
        for i in range(3):
            part(x, z + 0.252, 0.65 + i * 0.079, 0.33 - i * 0.064, 0.01, 0.015, cyan)
        for i in range(3):
            part(
                x - 0.11 + i * 0.11,
                z + 0.23,
                0.29,
                0.035,
                0.025,
                0.035,
                red if i == 2 else steel,
            )

    def counter(p):
        x, h, z = p["pos"]
        part(x, z, 0, 1.94, 1.94, 1.22, blue, 0.021)
        part(x, z, 1.184, 2, 2, 0.066, steel, 0.016)
        for j in range(4):
            start = len(sc.objects)
            for i in range(3):
                u = (i - 1) * 0.605
                if i != 0:
                    for row in range(4):
                        v = 0.093 + row * 0.263
                        part(u, 0.971, v, 0.594, 0.039, 0.249, wall)
                        part(u, 0.997, v + 0.138, 0.265, 0.022, 0.059, black)
                else:
                    part(u, 0.97, 0.093, 0.598, 0.04, 1.04, wall)
                    part(u, 0.998, 0.475, 0.561, 0.014, 0.15, blue)
                    label(u, 1.007, 0.55, "OR / 03", 0.08, steel)
            for u in [-0.934, 0.934]:
                part(u, 0.963, 0.031, 0.053, 0.064, 1.14, steel)
            group(start, x, z, j * pi / 2, "Counter")
        for dx in [-0.91, 0.91]:
            for i in range(7):
                pipe(
                    (x + dx, z - 0.86 + i * 0.28, 1.247),
                    (x + dx, z - 0.86 + i * 0.28, 1.252),
                    0.019,
                    dark,
                )

    def vent(p):
        x, h, z = p["pos"]
        bpy.ops.import_scene.gltf(filepath=D + "/vent.glb")
        o = next(k for k in bpy.context.selected_objects if k.type == "MESH")
        o.data.materials.clear()
        o.data.materials.append(steel)
        o.location = loc(x, z, 0.125)
        part(x, z, 0.063, 1.87, 0.91, 0.12, black)
        for side in [-1, 1]:
            for j in range(4):
                part(x, z + side * 0.492, 0.075 + j * 0.027, 1.83, 0.012, 0.011, blue)
        for dx in [-0.94, 0.94]:
            for dz in [-0.443, 0.443]:
                pipe((x + dx, z + dz, 0.247), (x + dx, z + dz, 0.251), 0.016, black)
        for edge in [z - 0.24, z + 0.24]:
            part(x, edge, 0.247, 1.96, 0.008, 0.003, dark, 0.001)
        for i in [-1, 1]:
            for j in range(6):
                part(
                    x + i * 0.922,
                    z - 0.18 + j * 0.06,
                    0.248,
                    0.075,
                    0.026,
                    0.002,
                    black,
                    0.0004,
                )

    def flood(p):
        side = 0 if p.get("template") else (1 if p["pos"][0] < 0 else -1)
        x, h, z = p["pos"]
        start = len(sc.objects)
        part(0, 0, h, 0.56, 0.4, 0.62, blue, 0.025)
        part(0, 0.201, h + 0.049, 0.49, 0.024, 0.522, black)
        for j in range(2):
            part(0, 0.216, h + 0.202 + j * 0.164, 0.43, 0.01, 0.049, tube)
        for j in range(7):
            part(0, 0.222, h + 0.054 + j * 0.08, 0.535, 0.016, 0.018, steel)
        group(start, x, z, side * pi / 2, "Flood")
        lamp(
            x + side * 0.34,
            z if side else z + 0.34,
            h + 0.236,
            (0.86, 0.932, 1),
            90,
            0.56,
            (x + side * 2.99, z if side else z + 2.99, 0),
        )

    if any(kind(p) == "cold" for p in s["props"]):
        worn = image("drawers")
        brushed = material(
            "Cold storage | stainless",
            (0, 0),
            (0.68, 0.66, 0.61),
            (0.23, 0.43),
            0.00073,
            0.53,
            0.51,
            worn,
        )
        rim = material(
            "Cold storage | casing",
            (0, 0),
            (0.49, 0.45, 0.41),
            (0.19, 0.35),
            0.00059,
            0.71,
            0.64,
            worn,
        )
        pull = mat("Cold storage | blackened steel", (0.022, 0.023, 0.024), 0.28, 0.68)
        amber = mat("Cold storage | latch", (0.62, 0.069, 0.002), 0.28, 0, 0.48)
        strip = mat("Cold storage | cooling", (0.025, 0.19, 0.21), 0.31, 0, 0.25)
        tag = material(
            "Cold storage | label",
            (0, 0),
            (0.87, 0.72, 0.56),
            (0.7, 0.9),
            0.0004,
            1.9,
            0,
            worn,
        )

    def cold_cell(case, w, t, f):
        clear = w - 0.15
        tool = part(0, 0, 0.076, clear, 2 * f + 0.1, t - 0.152, black, 0)
        bore(case, tool)
        bpy.data.objects.remove(tool, do_unlink=True)
        for mod in case.modifiers:
            mod.width = 0.009
        # Run the liner through the wall, terminating behind the tray.
        depth = 1.98
        mid = f - depth * 0.5
        end = f - depth
        half = clear * 0.5
        liner = mat("Cold storage | lining", (0.019, 0.023, 0.024), 0.42, 0.51)
        part(0, end, 0.07, clear, 0.025, t - 0.14, black)
        part(0, mid, 0.074, clear, depth, 0.028, liner)
        part(0, mid, t - 0.104, clear, depth, 0.028, liner)
        part(0, mid - 0.023, 0.116, clear - 0.098, depth - 0.072, 0.028, brushed, 0.004)
        part(0, f - 0.06, 0.14, clear - 0.103, 0.013, 0.012, steel, 0.002)
        # Narrow reflection on the tray from the open end of the cell.
        lamp(0.24, f - 0.44, 0.30, (0.96, 0.98, 1), 0.14, 0.22, (0, f - 0.15, 0.14))
        for side in (-1, 1):
            part(side * (half - 0.009), mid, 0.077, 0.023, depth, t - 0.154, liner)
            part(
                side * (half - 0.044),
                mid - 0.031,
                0.133,
                0.017,
                depth - 0.063,
                0.119,
                rim,
                0.003,
            )
            for offset in (0.036, 0.079):
                part(
                    side * (half - offset),
                    mid - 0.013,
                    0.246,
                    0.023,
                    depth - 0.031,
                    0.034,
                    pull,
                    0.004,
                )
                part(
                    side * (half - offset),
                    mid - 0.013,
                    0.278,
                    0.021,
                    depth - 0.031,
                    0.006,
                    steel,
                    0.002,
                )
                pipe(
                    (side * (half - offset), f - 0.006, 0.264),
                    (side * (half - offset), f - 0.001, 0.264),
                    0.009,
                    steel,
                )
            part(
                side * (half + 0.003),
                f + 0.002,
                0.065,
                0.028,
                0.012,
                t - 0.13,
                black,
                0.003,
            )
            for height in (0.11, t - 0.11):
                pipe(
                    (side * (half + 0.002), f + 0.007, height),
                    (side * (half + 0.002), f + 0.011, height),
                    0.007,
                    steel,
                )
        for height in (0.064, t - 0.085):
            part(0, f + 0.004, height, clear + 0.031, 0.014, 0.021, pull, 0.002)
        for height in (t * 0.256, t * 0.735):
            part(-half - 0.014, f + 0.012, height - 0.025, 0.036, 0.027, 0.05, rim)
            pipe(
                (-half, f + 0.028, height - 0.03),
                (-half, f + 0.028, height + 0.03),
                0.009,
                steel,
            )

    def wall_item(p):
        x, h, z = p["pos"]
        e = edges[0] if p.get("template") else nearest(x, z)
        w, t, d = p["size"]
        if abs(e[2]) == pi / 2:
            w, d = d, w
        start = len(sc.objects)
        if kind(p) == "cold":
            # Bridge only adjacent modules along this wall and within each stack.
            axis = 2 if abs(e[2]) == pi / 2 else 0
            for other in [] if p.get("template") else s["props"]:
                if other is p or kind(other) != "cold" or other["size"] != p["size"]:
                    continue
                q = other["pos"]
                if abs(q[2 - axis] - p["pos"][2 - axis]) > 0.001:
                    continue
                delta = q[axis] - p["pos"][axis]
                rise = q[1] - h
                if abs(delta) < 0.001 and t < rise < t + 0.25:
                    part(
                        0,
                        0,
                        t - 0.005,
                        w - 0.054,
                        d * 0.68,
                        rise - t + 0.01,
                        rim,
                        0.008,
                    )
                if abs(rise) < 0.001 and w < delta < w + 0.5:
                    dx = coord(q[0], q[2], e) - coord(x, z, e)
                    part(
                        dx * 0.5,
                        -d * 0.14,
                        0.005,
                        delta - w + 0.01,
                        d * 0.42,
                        t - 0.01,
                        rim,
                        0.01,
                    )
            if 0 < h < 0.3:
                part(0, 0, -h, w - 0.044, d * 0.68, h, rim, 0.008)
            front = d * 0.41
            case = part(0, 0, 0, w, d * 0.82, t, rim, 0.027)
            if p["name"] in removable:
                cold_cell(case, w, t, front)
            else:
                part(0, front, 0.06, w - 0.12, 0.009, t - 0.12, black)
            for side in (-1, 1):
                for y in (0.043, t - 0.043):
                    bx = side * (w * 0.5 - 0.045)
                    pipe((bx, front - 0.002, y), (bx, front + 0.008, y), 0.014, pull)
                    pipe((bx, front + 0.008, y), (bx, front + 0.011, y), 0.009, steel)
            part(0, front + 0.006, t - 0.066, w * 0.31, 0.016, 0.06, pull, 0.006)
            part(0, front + 0.015, t - 0.044, w * 0.2, 0.004, 0.011, strip, 0.001)
            for i in range(10):
                part(
                    w * (-0.384 + 0.019 * i),
                    front + 0.002,
                    t - 0.054,
                    0.008,
                    0.006,
                    0.035,
                    black,
                    0.001,
                )
            part(0, front + 0.004, 0.016, w - 0.143, 0.009, 0.035, rim, 0.003)
            for side in (-1, 1):
                part(
                    side * (w * 0.5 - 0.135),
                    front + 0.012,
                    0.018,
                    0.1,
                    0.011,
                    0.029,
                    pull,
                    0.002,
                )
                for j in range(6):
                    part(
                        side * (w * 0.5 - 0.172 + 0.014 * j),
                        front + 0.019,
                        0.024,
                        0.007,
                        0.004,
                        0.016,
                        steel,
                        0.001,
                    )
            face_start = len(sc.objects)
            part(0, front + 0.01, 0.064, w - 0.116, 0.021, t - 0.13, black, 0.012)
            face = front + 0.046
            part(0, face - 0.015, 0.085, w - 0.164, 0.03, t - 0.17, brushed, 0.009)
            for y in (t * 0.256, t * 0.735):
                bx = -w * 0.5 + 0.074
                part(bx, face, y - 0.032, 0.108, 0.023, 0.064, rim, 0.005)
                pipe(
                    (bx - 0.02, face + 0.012, y - 0.037),
                    (bx - 0.02, face + 0.012, y + 0.037),
                    0.014,
                    pull,
                )
                pipe(
                    (bx + 0.03, face + 0.01, y),
                    (bx + 0.03, face + 0.016, y),
                    0.009,
                    pull,
                )
            for side in (-1, 1):
                bx = side * w * 0.206
                part(
                    bx, face + 0.006, t * 0.37 - 0.033, 0.054, 0.022, 0.066, rim, 0.006
                )
                part(bx, face + 0.03, t * 0.37 - 0.02, 0.037, 0.063, 0.04, pull, 0.006)
            part(0, face + 0.057, t * 0.37 - 0.021, w * 0.44, 0.036, 0.042, pull, 0.009)
            part(0, face + 0.001, t * 0.64 - 0.086, 0.212, 0.003, 0.172, tag, 0.001)
            stamp = label(
                0,
                face + 0.003,
                t * 0.64,
                "C-"
                + (
                    p["name"].split("_")[-1]
                    if p["name"].split("_")[-1].isdigit()
                    else "01"
                ).zfill(2),
                0.075,
                black,
            )
            stamp.data.offset = 0.0015
            part(w * 0.29, face + 0.003, t * 0.76 - 0.006, 0.053, 0.013, 0.055, rim)
            part(w * 0.29, face + 0.013, t * 0.76, 0.04, 0.012, 0.042, amber)
            for ob in list(sc.objects)[face_start:]:
                ob["removable"] = p["name"]
        else:
            part(0, 0, 0, w, d, t, dark)
            part(
                0,
                d * 0.52,
                0.025,
                w * 0.88,
                0.007,
                t * 0.86,
                mat("Paper", (0.68, 0.6, 0.44)),
            )
            part(0, d * 0.7, t * 0.86, w * 0.46, 0.017, 0.052, steel)
            for j in range(10):
                part(
                    0,
                    d * 0.7,
                    0.067 + j * 0.027,
                    w * (0.72 if j % 3 else 0.51),
                    0.003,
                    0.004,
                    black,
                )
        group(start, x, z, e[2], p["name"])
        for o in list(sc.objects)[start:]:
            o.location.z += h

    def bench(p):
        x, h, z = p["pos"]
        w, t, d = p["size"]
        start = len(sc.objects)
        part(0, 0, 0, w * 0.87, d * 0.93, 0.085, black)
        part(0, 0, 0.074, w - 0.044, d - 0.057, t - 0.16, blue, 0.026)
        part(0, 0, t - 0.095, w, d, 0.076, steel, 0.012)
        part(0, 0, t - 0.017, w - 0.135, d - 0.132, 0.014, steel, 0.005)
        for side in [-1, 1]:
            part(side * (w / 2 - 0.022), 0, t - 0.02, 0.044, d, 0.02, steel)
            part(0, side * (d / 2 - 0.022), t - 0.02, w - 0.086, 0.044, 0.02, steel)
            part(0, side * (d / 2 - 0.03), 0.145, w - 0.146, 0.027, t - 0.32, steel)
            part(0, side * (d / 2 - 0.013), t * 0.6, 0.22, 0.021, 0.081, black)
            part(0.31 * w, side * (d / 2 - 0.008), t * 0.705, 0.041, 0.025, 0.048, red)
            for j in range(42):
                pipe(
                    (side * (w / 2 - 0.055), (j - 20.5) * (d - 0.15) / 42, t - 0.02),
                    (side * (w / 2 - 0.055), (j - 20.5) * (d - 0.15) / 42, t - 0.015),
                    0.009,
                    black,
                )
            for j in range(2):
                part(
                    side * (w / 2 - 0.019),
                    (0.5 - j) * d * 0.465,
                    0.133,
                    0.029,
                    d * 0.45,
                    t - 0.276,
                    steel,
                )
                part(
                    side * (w / 2 - 0.007),
                    (0.5 - j) * d * 0.465,
                    t * 0.713,
                    0.018,
                    0.29,
                    0.038,
                    black,
                )
        for r, hh, mm in [(0.065, 0.001, blue), (0.046, 0.0015, black)]:
            pipe((0, -d * 0.33, t - 0.003), (0, -d * 0.33, t - 0.003 + hh), r, mm)
        group(start, x, z, radians(p.get("rot", 0)), p["name"])
        for o in list(sc.objects)[start:]:
            o.location.z += h

    def operator():
        before = len(sc.objects)
        bpy.ops.import_scene.gltf(filepath=D + "/facility.glb")
        finishes = {
            "left": wall,
            "right": wall,
            "deck": blue,
            "gasket": lume,
            "rim": steel,
            "bridge": dark,
            "footl": blue,
            "footr": blue,
        }
        for ob in list(sc.objects)[before:]:
            if ob.type != "MESH":
                continue
            ob.data.materials.clear()
            ob.data.materials.append(finishes[ob.name.split(".")[0]])
            bevel = ob.modifiers.new("Machined radius", "BEVEL")
            bevel.width = 0.005
            bevel.segments = 3
            bevel.limit_method = "ANGLE"
        for sign in (-1, 1):
            u = sign * 0.644
            part(sign * 0.884, 0, 0.75, 0.015, 0.528, 0.002, steel, 0)
            for k in (-1, 1):
                pipe(
                    (sign * 0.857, k * 0.281, 0.75),
                    (sign * 0.857, k * 0.281, 0.752),
                    0.009,
                    bronze,
                )
            part(sign * 0.73, 0.111, 0.079, 0.055, 0.45, 0.055, gun)
            for j in range(3):
                part(
                    sign * 0.731, 0.27 - j * 0.04, 0.133, 0.036, 0.012, 0.003, bronze, 0
                )
            part(u, 0.313, 0.192, 0.115, 0.014, 0.346, blue, 0.009)
            for i in range(8):
                part(u, 0.324, 0.259 + 0.026 * i, 0.084, 0.008, 0.013, black, 0.001)
            part(u, 0.324, 0.214, 0.058, 0.01, 0.015, lume)
            for j in range(7):
                part(
                    sign * 0.675, 0, 0.316 + 0.016 * j, 0.016, 0.49, 0.008, dark, 0.002
                )
            part(u, 0.378, 0.023, 0.264, 0.009, 0.012, lume)
            part(sign * 0.657, 0.148, 0.749, 0.223, 0.327, 0.011, black)
            part(sign * 0.657, 0.15, 0.759, 0.193, 0.225, 0.003, blue)
            for j in range(6):
                part(
                    sign * 0.657,
                    0.079 + j * 0.029,
                    0.762,
                    0.136 - 0.017 * (j % 3),
                    0.005,
                    0.002,
                    lume,
                    0,
                )
            for j in range(3):
                pipe(
                    (sign * 0.657 + 0.055 * (j - 1), 0.289, 0.757),
                    (sign * 0.657 + 0.055 * (j - 1), 0.289, 0.77),
                    0.015,
                    bronze if j == 2 else steel,
                )
            for i in range(4):
                part(
                    sign * 0.811, -0.23 + i * 0.04, 0.75, 0.052, 0.017, 0.002, black, 0
                )
        part(0, 0.193, 0.75, 0.532, 0.186, 0.019, black, 0.008)
        for j in range(5):
            for i in range(15):
                if j == 4 and 4 < i < 10:
                    continue
                space = j == 4 and i == 4
                part(
                    (i - 7) * 0.033 + (0.0825 if space else 0),
                    0.13 + 0.031 * j,
                    0.769,
                    0.194 if space else 0.029,
                    0.026,
                    0.008,
                    steel if i < 14 else bronze,
                    0.002,
                )
        part(0, 0.089, 0.751, 0.457, 0.007, 0.005, lume)
        for i in range(18):
            part((i - 8.5) * 0.05, -0.34, 0.435, 0.024, 0.024, 0.127, gun)
        part(0, -0.351, 0.586, 0.79, 0.012, 0.008, lume)

    def workstation(p):
        # Assemble stock worktops, drawer banks and telemetry in the prop's bounds.
        x, h, z = p["pos"]
        w, t, d = p["size"]
        role = kind(p)
        angle = radians(p.get("rot", 0))
        if d > w:
            w, d = d, w
            angle += pi / 2 if x < cx else -pi / 2
        start = len(sc.objects)
        face = d / 2
        if role == "operator" and profile.get("facility") == "office":
            part(0, 0, t - 0.058, w, d, 0.058, steel, 0.016)
            part(0, -d * 0.427, 0.066, w - 0.089, 0.058, t - 0.124, gun)
            for side in (-1, 1):
                u = side * w * 0.374
                part(u, 0, 0, w * 0.217, d - 0.054, t - 0.058, gun, 0.012)
                for j in range(3):
                    v = 0.059 + j * 0.205
                    part(u, face - 0.024, v, w * 0.207, 0.047, 0.196, wall, 0.012)
                    part(u, face + 0.003, v + 0.123, 0.192, 0.023, 0.042, dark)
                for j in range(5):
                    part(u, -face + 0.027, 0.128 + j * 0.025, 0.231, 0.009, 0.012, dark)
            part(0, 0.134, t, 0.453, 0.158, 0.019, black)
            for j in range(5):
                part(0, 0.075 + j * 0.029, t + 0.018, 0.419, 0.019, 0.009, steel)
        elif role == "operator":
            operator()
            fit = Matrix.Diagonal((w / 1.8, d / 0.9, t / 0.75, 1))
            for ob in list(sc.objects)[start:]:
                ob.matrix_world = fit @ ob.matrix_basis
        elif role == "trace":
            # Keep the full glass envelope aligned with the editor's glass mask.
            glass = mat("Scope", (0.014, 0.135, 0.19), 0.18, 0.35, 0.69)
            # The glass depth test uses the editor's square corners. Keep the
            # trim flush and partition the face to avoid coplanar surfaces.
            trim = 0.016
            part(0, 0, trim, w - 2 * trim, d, t - 2 * trim, glass, 0)
            for u in (-1, 1):
                part(u * (w - trim) / 2, 0, trim, trim, d, t - 2 * trim, steel, 0)
                part(0, 0, t - trim if u > 0 else 0, w, d, trim, steel, 0)
            bank = w > 1
            display_start = len(sc.objects)
            if not bank:
                for side in (-1, 1):
                    part(side * w * 0.389, 0, 0, 0.083, d + 0.001, 0.022, gun)
                    part(side * w * 0.389, 0, 0.022, 0.041, d + 0.001, 0.039, bronze)
                part(0, -face, t / 2 - 0.002, w - 0.068, 0.001, 0.004, lume, 0)
                for side in (-1, 1):
                    part(
                        side * (w / 2 - 0.009),
                        0,
                        0.042,
                        0.017,
                        d + 0.001,
                        t - 0.084,
                        blue,
                        0.001,
                    )
                    part(
                        side * (w / 2 - 0.009),
                        face + 0.001,
                        0.065,
                        0.005,
                        0.002,
                        0.095,
                        lume,
                        0,
                    )
            part(0, face + 0.001, t - 0.077, w - 0.032, 0.003, 0.06, blue, 0)
            label(
                -w * 0.219,
                face + 0.003,
                t - 0.047,
                "NEURAL    /    ARRAY"
                if bank
                else ("01   /   LINK" if x < cx else "02   /   SYNC"),
                0.035 if not bank else 0.044,
                white,
            )
            for i in range(5):
                part(
                    w * 0.36 + i * 0.013,
                    face + 0.003,
                    t - 0.055,
                    0.007,
                    0.002,
                    0.017,
                    lume if i < 4 else warm,
                    0,
                )
            for j in range(5):
                part(0, face, t * (0.16 + 0.14 * j), w * 0.89, 0.001, 0.0015, lume, 0)
            bars = 84 if bank else 42
            for i in range(bars):
                a = (i + 0.5) / bars
                v = t * (
                    0.04
                    + 0.52 * abs(sin(i * 0.32 + x) * cos(i * 0.19 + x))
                    + 0.084 * sin(i * 1.72) ** 2
                )
                u = (a - 0.5) * w * 0.88
                part(
                    u,
                    face + 0.0007,
                    (t * 0.92 - v) / 2 if bank else 0.069,
                    w / (bars * 2.35),
                    0.001,
                    v,
                    lume if i % 7 else white,
                    0,
                )
                if i % 3 == 0:
                    part(u, face, 0.032, 0.002, 0.001, 0.014, white, 0)
            if profile.get("facility") == "office":
                at = len(sc.objects)
                inset(
                    "servers",
                    0,
                    face + 0.002,
                    t * 0.5,
                    w - 0.033,
                    t - 0.033,
                    [(159, 77), (180, 83), (180, 98), (159, 92)],
                    lit=0.7,
                    glazed=True,
                )
                group(at, 0, 0, pi, "readthrough")
            # The glass shader needs the depth of the pane itself. At grazing
            # angles a raised pixel or trim can otherwise cover the next pane.
            if p.get("glass"):
                for detail in list(sc.objects)[display_start:]:
                    detail["glass_overlay"] = True
        elif role == "strip":
            part(0, 0, 0, w, d, t, gun)
            part(0, 0.082, -0.016, w * 0.95, 0.041, 0.026, lume)
        elif role == "toolboard":
            part(0, 0, 0, w, d, t, gun)
            for side in (-1, 1):
                part(side * (w / 2 - 0.029), face, 0, 0.058, 0.072, t, blue)
                part(
                    side * (w / 2 - 0.029),
                    face + 0.039,
                    0.062,
                    0.013,
                    0.007,
                    t - 0.137,
                    lume,
                )
            for i in range(12):
                v = 0.09 + i * 0.065
                part(0, face + 0.013, v, w - 0.086, 0.039, 0.041, dark)
                part(0, face + 0.036, v + 0.027, w - 0.119, 0.009, 0.012, steel)
            fascia(0, face + 0.001, t - 0.188, w - 0.129, 0.196, blue)
            label(0, face + 0.04, t - 0.192, "EQUIPMENT     /     04", 0.104, white)
        else:
            rack = role == "array"
            top = t - 0.065
            part(0, 0, top, w, d, 0.052, steel, 0.01)
            part(0, 0, t - 0.013, w - 0.038, d - 0.038, 0.013, dark)
            for sign in (-1, 1):
                part(0, sign * (face - 0.009), top, w, 0.018, 0.065, blue)
                part(0, sign * face, top + 0.012, w - 0.096, 0.006, 0.009, lume)
                part(sign * (w / 2 - 0.009), 0, top, 0.018, d - 0.037, 0.065, steel)
            if rack:
                part(0, 0, 0.8, w - 0.05, d - 0.04, top - 0.8, dark)
                part(0, face - 0.011, 0.834, w - 0.16, 0.015, 0.014, bronze)
                top = 0.8
            count = 2 if p["name"] == "phone_desk" else 3
            span = (w - 0.06) / count
            for j in range(count):
                u = (j - (count - 1) / 2) * (w - span - 0.06) / (count - 1)
                part(u, 0, 0, span - 0.036, d - 0.14, 0.085, black)
                part(
                    u,
                    -0.016,
                    0.078,
                    span - 0.006,
                    d - 0.066,
                    top - 0.078,
                    blue,
                    0.012,
                )
                rows = 5 if rack else 3
                step = (top - 0.1) / rows
                for i in range(rows):
                    v = 0.089 + i * step
                    fascia(
                        u,
                        face - 0.048,
                        v + step * 0.49,
                        span - 0.017,
                        step - 0.009,
                        gun if rack else wall,
                        steel,
                        0.75,
                    )
                    for side in (-1, 1):
                        pipe(
                            (u + side * span * 0.427, face - 0.02, v + step * 0.5),
                            (u + side * span * 0.427, face - 0.014, v + step * 0.5),
                            0.007,
                            steel,
                        )
                    part(
                        u,
                        face - 0.017,
                        v + step * 0.57,
                        span * 0.51,
                        0.015,
                        0.038,
                        black,
                    )
                    part(
                        u,
                        face - 0.009,
                        v + step * 0.69,
                        span * 0.45,
                        0.014,
                        0.018,
                        steel,
                    )
                    if rack:
                        part(
                            u + span * 0.37,
                            face - 0.016,
                            v + 0.04,
                            0.024,
                            0.01,
                            0.016,
                            lume,
                        )
        group(start, x, z, angle, p["name"])
        for obj in list(sc.objects)[start:]:
            obj.location.z += h

    def corridor(p):
        x, h, z = p["pos"]
        w, t, d = p["size"]
        role = kind(p)
        start = len(sc.objects)
        ang = 0
        if role == "cargo" and profile.get("facility") == "cafeteria":
            ang = radians(p.get("rot", 0))
            part(0, 0, 0.026, w, d, t - 0.052, gun, 0.024)
            if detailed:
                for u in (-w * 0.46, w * 0.46):
                    for v in (-d * 0.46, d * 0.46):
                        part(u, v, 0.013, 0.096, 0.117, t - 0.026, steel, 0.01)
                    part(u, 0, t - 0.021, 0.064, d, 0.024, gun)
                for v in (-d * 0.5, d * 0.5):
                    part(0, v, t - 0.134, 0.242, 0.034, 0.071, black)
                    for k in range(13):
                        part((k - 6) * 0.086, v, t - 0.278, 0.064, 0.021, 0.017, gun)
            for y in (0.02, t - 0.19, t - 0.071):
                part(
                    0,
                    0,
                    y,
                    w + 0.01,
                    d + 0.01,
                    0.048,
                    yellow if y == t - 0.19 else steel,
                )
            for side in (-1, 1):
                for i in range(19):
                    part(
                        (i - 9) * w * 0.049,
                        side * d / 2,
                        t - 0.135,
                        0.044,
                        0.022,
                        0.046,
                        black,
                    )
                part(0.317 * side, 0, t - 0.026, 0.045, d, 0.008, bronze)
        elif role == "cargo":
            part(0, 0, 0.022, w - 0.04, d - 0.04, t - 0.044, blue, 0.032)
            for y in (0.01, t - 0.09):
                part(0, 0, y, w, d, 0.08, gun, 0.017)
            for u in (-w * 0.34, w * 0.34):
                part(u, 0, 0.015, 0.063, d + 0.009, t - 0.03, steel, 0.009)
                part(u, d / 2, 0.67 * t, 0.07, 0.022, 0.103, bronze)
            fascia(0, d / 2 - 0.02, t * 0.48, w * 0.52, t * 0.48, dark)
            label(
                0,
                d / 2 + 0.022,
                t * 0.49,
                "LZ  /  " + ("12" if h else "09"),
                0.064,
                white,
            )
            for side in (-1, 1):
                part(side * w * 0.49, 0, t * 0.53, 0.027, d * 0.5, 0.1, black)
                part(side * w * 0.51, 0, t * 0.59, 0.02, d * 0.35, 0.017, yellow)
                for offset in (-1, 1):
                    part(
                        side * w * 0.49,
                        d * 0.392 * offset,
                        0.088,
                        0.044,
                        0.058,
                        t - 0.176,
                        steel,
                    )
                    for y in (0.072, t - 0.12):
                        part(
                            side * w * 0.49,
                            d * 0.392 * offset,
                            y,
                            0.051,
                            0.082,
                            0.047,
                            bronze,
                        )
                for y in (0.24, 0.32, 0.4):
                    part(side * w * 0.493, 0, t * y, 0.032, d * 0.48, 0.016, dark)
        elif role == "tube":
            ang = pi if z > 0 else 0
            part(0, 0.046, 0, w, 0.09, t + 0.056, gun, 0.012)
            n = max(1, round(w / 1.26))
            for i in range(n):
                u = (i + 0.5) * w / n - w / 2
                part(u, 0.095, 0.044, w / n - 0.065, 0.019, t * 0.59, cyan if hall and z > 0 else violet)
        elif role == "seat":
            ang = pi
            if d > w:
                w, d, ang = d, w, pi / 2 if x < cx else -pi / 2
            for u in (-w * 0.36, w * 0.36):
                part(u, 0, 0, 0.106, d * 0.74, t - 0.1, gun, 0.022)
                part(u, 0, 0, 0.16, d * 0.84, 0.054, steel)
            part(0, 0, t - 0.17, w, d, 0.091, dark, 0.023)
            part(0, d / 2, t - 0.144, w * 0.85, 0.012, 0.014, lume)
            for i in (-1, 0, 1):
                part(i * w / 3, 0, t - 0.09, w / 3 - 0.016, d, 0.09, blue, 0.026)
        elif role == "column":
            part(0, 0, 0, w - 0.03, d - 0.03, t, gun, 0.038)
            for y in (0, 0.23, 2.48, t - 0.16):
                part(0, 0, y, w + 0.025, d + 0.025, 0.15, steel, 0.012)
            for i in range(4):
                first = len(sc.objects)
                fascia(0, d / 2 - 0.021, 1.416, w - 0.071, 2.04, wall)
                part(0, d / 2 + 0.02, 0.63, 0.094, 0.01, 1.57, black)
                part(0, d / 2 + 0.029, 0.66, 0.025, 0.007, 1.52, lume)
                group(first, 0, 0, i * pi / 2, "trim")
        elif role == "kiosk" and profile.get("facility") == "cafeteria":
            part(0, 0, 0, w, d, t, gun, 0.036)
            part(0, d / 2, 0.016, w - 0.045, 0.02, t - 0.045, black)
            if detailed:
                at = len(sc.objects)
                inset(
                    "mess_b",
                    0,
                    w / 2 + 0.011,
                    t * 0.514,
                    d - 0.035,
                    t * 0.94,
                    [(123, 43), (135, 43), (135, 83), (123, 83)],
                    lit=0.68,
                    glazed=True,
                )
                for u in (-d * 0.445, d * 0.445):
                    part(u, w / 2 + 0.013, 0.079, 0.026, 0.043, t - 0.146, steel)
                group(at, 0, 0, -pi / 2, "Drinks")
            inset(
                "cafeteria",
                0,
                d / 2 + 0.015,
                t / 2,
                w - 0.05,
                t - 0.05,
                [(230, 46), (251, 47), (242, 83), (224, 82)],
                lit=0.9,
            )
            part(
                0,
                d / 2 + 0.02,
                1.026,
                w - 0.076,
                0.012,
                0.06,
                mat("Fault red", (0.96, 0.004, 0.001), 0.3, 0, 2),
            )
            for k in range(12):
                part(-w / 2, -0.01, 0.22 + k * 0.052, 0.018, 0.49, 0.022, dark)
        elif role == "kiosk":
            ang = -pi / 2
            w, d = d, w
            part(0, 0, 0, w - 0.09, d - 0.1, t - 0.03, gun, 0.043)
            for y in (0, t - 0.092):
                part(0, 0, y, w, d, 0.09, steel, 0.018)
            part(0, 0, t, 0.91, 0.562, 0.009, dark, 0.003)
            for i in range(18):
                part(
                    (i - 8.5) * 0.043,
                    -0.092,
                    t + 0.009,
                    0.024,
                    0.232,
                    0.006,
                    gun,
                    0.002,
                )
            for i in range(3):
                part(
                    0.304 - i * 0.119,
                    0.194,
                    t + 0.009,
                    0.079,
                    0.019,
                    0.004,
                    lume if i == 0 else steel,
                )
            for u in (-w * 0.242, w * 0.242):
                fascia(u, d / 2 - 0.05, 0.352, w * 0.462, 0.47, blue)
                part(u, d / 2 - 0.012, 0.468, 0.206, 0.014, 0.026, black)
            fascia(0, d / 2 - 0.05, 0.849, w - 0.127, 0.457, dark)
            screen(-0.107, d / 2 - 0.009, 0.692)
            for i in range(5):
                part(
                    0.366,
                    d / 2 - 0.008,
                    0.717 + i * 0.059,
                    0.136,
                    0.01,
                    0.024,
                    warm if i == 4 else lume,
                )
        elif role == "riser":
            for j in range(5):
                u = (j - 2) * d * 0.19
                pipe((0, u, 0), (0, u, t), w * 0.36, steel if j % 2 else gun)
                for y in (0.16, 1.24, 2.46, t - 0.18):
                    pipe(
                        (0, u, y),
                        (0, u, y + 0.086),
                        w * 0.423,
                        bronze if j == 2 else dark,
                    )
        group(start, x, z, ang, p["name"])
        for ob in list(sc.objects)[start:]:
            ob.location.z += h

    def equipment(p):
        x, h, z = p["pos"]
        w, t, d = p["size"]
        start = len(sc.objects)
        asset = kind(p)
        ang = 0
        if asset == "server_bank":
            part(0, 0, 0, w, d - 0.08, t, gun, 0.024)
            for i in range(2):
                u = (i - 0.5) * w / 2
                face = d / 2 - 0.039
                fascia(u, face, t / 2, w / 2 - 0.036, t - 0.064, dark)
                label(
                    u,
                    face + 0.043,
                    t - 0.135,
                    "ORISON   /   " + p["name"][-1] + str(i + 1),
                    0.061,
                    white,
                )
                for k in range(10):
                    y = 0.115 + k * (t - 0.35) / 10
                    part(u, face + 0.048, y, w * 0.437, 0.044, 0.14, blue, 0.006)
                    part(u, face + 0.073, y + 0.03, w * 0.31, 0.012, 0.083, black)
                    for j in range(5):
                        part(
                            u + (j - 2) * 0.103,
                            face + 0.081,
                            y + 0.039,
                            0.088,
                            0.012,
                            0.064,
                            gun,
                            0.003,
                        )
                        part(
                            u + (j - 2) * 0.103,
                            face + 0.089,
                            y + 0.081,
                            0.03,
                            0.004,
                            0.009,
                            steel if (k + j + i) % 4 else lume,
                            0.001,
                        )
                    for side in (-1, 1):
                        part(
                            u + side * w * 0.186,
                            face + 0.087,
                            y + 0.02,
                            0.029,
                            0.038,
                            0.102,
                            steel,
                        )
                    part(
                        u - 0.205,
                        face + 0.094,
                        y + 0.012,
                        0.098,
                        0.006,
                        0.009,
                        warm if k == 6 else cyan,
                    )
        elif asset == "conduits":
            ang = -pi / 2
            for i in range(15):
                u = (i - 7) * d / 16
                pipe((u, 0.098, 0), (u, 0.098, t), 0.044, teal if i % 4 == 0 else gun)
            for y in (0.22, 1.96, 2.52):
                part(0, 0.141, y, d, 0.063, 0.078, steel)
            fascia(0, 0.142, 2.279, d * 0.84, 0.364, dark)
            label(0, 0.184, 2.28, "RELAY    /    B3", 0.16, lume)
        elif asset == "ceiling_mesh":
            for i in range(37):
                u = (i - 18) / 38
                part(w * u, 0, h - 0.006, 0.011, d, 0.017, gun, 0.001)
                part(0, d * u, h + 0.011, w, 0.011, 0.014, gun, 0.001)
            for u in (-0.38, -0.16, 0.16, 0.38):
                part(w * u, 0, h - 0.04, 0.064, d, 0.05, dark)
        elif asset == "call_panel":
            ang = -pi / 2
            fascia(0, 0.006, h + t / 2, d, t, gun)
            part(0, 0.049, h + 0.42, d * 0.76, 0.018, 0.28, black)
            label(0, 0.063, h + 0.57, "B4", 0.173, warm)
            for i in range(3):
                u = 0.122 * (i - 1)
                pipe((u, 0.046, h + 0.219), (u, 0.077, h + 0.219), 0.043, steel)
                pipe(
                    (u, 0.078, h + 0.219),
                    (u, 0.081, h + 0.219),
                    0.029,
                    lume if i == 0 else black,
                )
            part(0, 0.047, h + 0.079, 0.282, 0.018, 0.023, cyan)
        group(start, x, z, ang, p["name"])

    def fixture(p):
        """Local coordinates: front faces +z. Side-wall units turn into the room."""
        role = kind(p)
        x, h, z = p["pos"]
        w, t, d = p["size"]
        start = len(sc.objects)
        ang = radians(p.get("rot", 0))

        def plate(u, v, y, width, height, text, m=white):
            part(u, v, y - height / 2, width, 0.022, height, dark, 0.008)
            label(
                u, v + 0.014, y, text, min(0.56 * height, 1.49 * width / len(text)), m
            )

        if role in {
            "weapons",
            "lockers",
            "tools",
            "books",
            "board",
            "switch",
            "hose",
            "safe",
            "placard",
            "dispensary",
            "telemetry",
            "vests",
            "shutterpanel",
            "hatch",
            "lever",
            "medicine",
            "purge",
        }:
            if d > w:
                w, d = d, w
                ang = pi / 2 if x < cx else -pi / 2
            elif z > cz and role == "switch":
                ang = pi
            f = (
                max(0.109, d / 2)
                if role in {"placard", "board", "switch", "lever", "safe", "hose"}
                else d / 2
            )
            part(
                0,
                0,
                0,
                w,
                d,
                t,
                gun if role != "hose" else bronze,
                min(0.025, d * 0.16),
            )
            if role == "vests" and profile.get("facility") == "armory":
                inset(
                    "armory",
                    0,
                    f + 0.008,
                    t / 2,
                    w * 0.98,
                    t * 0.98,
                    [(260, 53), (292, 62), (275, 105), (251, 87)],
                    lit=0.76,
                    glazed=True,
                )
                for side in (-1, 1):
                    part(side * w * 0.39, f + 0.025, 0, 0.06, 0.062, t, gun)
                    for k in range(5):
                        part(
                            side * w * 0.39,
                            f + 0.06,
                            0.09 + 0.24 * k,
                            0.025,
                            0.008,
                            0.024,
                            steel,
                        )
            elif role in {
                "weapons",
                "lockers",
                "tools",
                "books",
                "dispensary",
                "vests",
                "medicine",
            }:
                count = max(1, round(w / 0.61))
                span = w / count
                for i in range(count):
                    u = (i - (count - 1) / 2) * span
                    fascia(
                        u,
                        f - 0.022,
                        t * 0.5,
                        span - 0.024,
                        t - 0.082,
                        blue if role != "lockers" else wall,
                        steel,
                        0.65,
                    )
                    if role == "lockers":
                        for j in range(6):
                            part(
                                u,
                                f + 0.01,
                                t * 0.75 + j * 0.035,
                                span * 0.55,
                                0.014,
                                0.017,
                                black,
                            )
                        part(
                            u - span * 0.33, f + 0.025, t * 0.42, 0.04, 0.05, 0.22, dark
                        )
                        plate(u, f + 0.018, t * 0.63, 0.24, 0.096, "%02d" % (i + 1))
                    elif role in {"weapons", "tools", "vests"}:
                        for j in range(9):
                            part(
                                u,
                                f + 0.008,
                                0.16 + j * (t - 0.3) / 9,
                                span * 0.79,
                                0.01,
                                0.024,
                                gun,
                            )
                        for j in [-1, 1]:
                            a = u + j * span * 0.19
                            if role == "vests":
                                part(
                                    a,
                                    f + 0.042,
                                    t * 0.27,
                                    span * 0.3,
                                    0.08,
                                    t * 0.41,
                                    sand,
                                    0.03,
                                )
                                part(
                                    a, f + 0.064, t * 0.62, 0.064, 0.06, t * 0.16, sand
                                )
                            else:
                                pipe(
                                    (a, f + 0.04, t * 0.23),
                                    (a, f + 0.04, t * 0.72),
                                    0.022,
                                    steel,
                                )
                                for q in [0.23, 0.42, 0.71]:
                                    part(
                                        a,
                                        f + 0.05,
                                        t * q,
                                        0.106,
                                        0.08,
                                        0.08,
                                        bronze if q == 0.42 else black,
                                    )
                        plate(
                            u,
                            f + 0.02,
                            t * 0.88,
                            span * 0.7,
                            0.115,
                            ("ARM" if role == "weapons" else "KIT")
                            + " / %02d" % (i + 1),
                        )
                    else:
                        rows = 3 if t < 1.6 else 5
                        step = (t - 0.15) / rows
                        for j in range(rows):
                            y = 0.065 + j * step
                            part(u, f + 0.029, y, span - 0.018, 0.12, 0.028, steel)
                            for q in range(5):
                                a = u + (q - 2) * span * 0.169
                                ht = step * random.uniform(0.39, 0.84)
                                part(
                                    a,
                                    f + 0.043,
                                    y + 0.028,
                                    span * 0.143,
                                    0.084,
                                    ht,
                                    random.choice([wall, teal, steel, sand, bronze]),
                                )
                                part(
                                    a,
                                    f + 0.086,
                                    y + 0.04 + ht * 0.48,
                                    span * 0.134,
                                    0.006,
                                    0.034,
                                    random.choice([blue, white, teal]),
                                )
                    part(u, f + 0.011, t - 0.06, span * 0.68, 0.014, 0.015, lume)
                if role == "medicine":
                    # Stock both faces. Live pickups use the clear top surface.
                    for obj in list(sc.objects)[start + 1 :]:
                        reverse = obj.copy()
                        sc.collection.objects.link(reverse)
                        reverse.matrix_world = (
                            Matrix.Rotation(pi, 4, "Z") @ obj.matrix_basis
                        )

            elif role in {"switch", "safe", "telemetry", "purge", "hose"}:
                fascia(0, f, t / 2, w * 0.91, t * 0.94, blue)
                if role == "purge":
                    for side in (-1, 1):
                        ix = side * (w/2 + .008)
                        part(ix,0,.038,.023,d-.064,t-.076,steel)
                        part(ix+side*.014,0,.067,.012,d-.126,t-.135,gun)
                        for j in range(9):
                            part(ix+side*.023,.029,.141+j*.031,.016,.274,.016,black)
                        for dz in (-.235,.235):
                            for high in (.092,.509):
                                pipe((ix,dz,high),(ix+side*.032,dz,high),.013,steel)
                        part(ix+side*.021,-.207,.13,.01,.092,.237,yellow)
                        for j in range(5):
                            part(ix+side*.029,-.207,.149+j*.043,.008,.093,.017,black)
                    part(0,0,t,.53,.42,.019,gun)
                    for j in range(12):
                        part((j-5.5)*.037,0,t+.019,.015,.32,.009,black)
                    inset(
                        "decon",
                        0,
                        f + 0.041,
                        t / 2,
                        w * 0.94,
                        t * 0.96,
                        [(74, 56), (100, 54), (99, 85), (74, 85)],
                        lit=0.54,
                    )
                    pipe(
                        (0.133, f + 0.045, t * 0.68),
                        (0.133, f + 0.079, t * 0.68),
                        0.077,
                        red,
                    )
                elif role == "hose" and detailed:
                    enamel = mat("Fire main", (0.23, 0.021, 0.014), 0.36, 0.41)
                    part(0, f + 0.025, 0, w, 0.091, t, enamel, 0.014)
                    part(0, f + 0.075, 0.048, w - 0.08, 0.033, t - 0.096, gun)
                    part(0, f + 0.095, 0.06, w - 0.1, 0.022, t - 0.12, enamel)
                    part(-w * 0.26, f + 0.121, 0.59, 0.19, 0.031, 0.179, gun)
                    part(-w * 0.26, f + 0.143, 0.6, 0.16, 0.022, 0.156, enamel)
                    label(0, f + 0.111, 0.837, "F I R E", 0.061, white)
                    for k in range(5):
                        part(
                            0.13,
                            f + 0.114,
                            0.184 + 0.031 * k,
                            0.247,
                            0.012,
                            0.014,
                            black,
                        )
                    pipe(
                        (w * 0.31, f + 0.11, 0.47),
                        (w * 0.31, f + 0.149, 0.47),
                        0.049,
                        steel,
                    )
                    for y in (0.16, 0.8):
                        part(-w * 0.45, f + 0.102, y, 0.053, 0.036, 0.088, steel)
                elif role == "hose":
                    reel = mat("Red hose housing", (0.42, 0.015, 0.008), 0.52, 0.14)
                    part(0, f + 0.031, 0.03, w - 0.029, 0.084, t - 0.06, reel, 0.017)
                    part(0, f + 0.083, 0.135, w - 0.16, 0.022, t - 0.32, black)
                    label(0, f + 0.082, t - 0.106, "F I R E", 0.071, white)
                    for r in range(6):
                        pipe(
                            (0, f + 0.094 + r * 0.004, t * 0.52),
                            (0, f + 0.10 + r * 0.004, t * 0.52),
                            0.28 - 0.043 * r,
                            bronze if r % 2 else black,
                        )
                else:
                    part(0, f + 0.032, t * 0.55, w * 0.65, 0.021, t * 0.27, black)
                    plate(
                        0,
                        f + 0.047,
                        t * 0.689,
                        w * 0.59,
                        t * 0.19,
                        dict(switch="B3", purge="PURGE", safe="LOCK", telemetry="LINK")[
                            role
                        ],
                        cyan,
                    )
                    if role == "safe":
                        pipe(
                            (w * 0.35, f + 0.055, 0.125),
                            (w * 0.35, f + 0.055, 0.465),
                            0.029,
                            steel,
                        )
                        part(0, f + 0.051, t * 0.075, 0.06, 0.022, 0.031, lume)
                    for i in range(3):
                        for j in range(3):
                            part(
                                (i - 1) * w * 0.121,
                                f + 0.045,
                                t * (0.19 + j * 0.095),
                                w * 0.09,
                                0.024,
                                t * 0.066,
                                lume if j == 2 else steel,
                            )
            elif role == "board" and p["name"] in ("map", "note_board", "noticeboard"):
                key, uv = {
                    "map": ("lift", [(350, 14), (429, 16), (423, 72), (347, 66)]),
                    "note_board": (
                        "medbay",
                        [(504, 105), (547, 113), (535, 156), (495, 140)],
                    ),
                    "noticeboard": (
                        "cafeteria",
                        [(10, 120), (83, 105), (97, 155), (32, 176)],
                    ),
                }[p["name"]]
                part(0, f, t * 0.01, w, 0.031, t * 0.98, dark)
                inset(
                    key,
                    0,
                    f + 0.019,
                    t / 2,
                    w * 0.97,
                    t * 0.95,
                    [(x / 2, y / 2) for x, y in uv],
                    lit=0.29,
                )
            elif role == "board":
                fascia(0, f, t / 2, w * 0.98, t * 0.97, blue)
                for i in range(4):
                    u = (i - 1.5) * w * 0.218
                    y = 0.21 * t + random.uniform(0, 0.134)
                    part(u, f + 0.043, y, w * 0.2, 0.011, t * 0.48, wall)
                    for j in range(6):
                        part(
                            u,
                            f + 0.05,
                            y + t * (0.07 + j * 0.049),
                            w * 0.142,
                            0.004,
                            0.009,
                            gun,
                        )
                plate(
                    0,
                    f + 0.048,
                    t * 0.84,
                    w * 0.63,
                    0.102,
                    "EVACUATION" if s["id"] == "lz_lift_lobby" else "NOTICES",
                )
            elif role == "placard" and p["name"] == "neon_sign":
                plate(
                    0,
                    f + 0.01,
                    t * 0.36,
                    w * 0.96,
                    t * 0.76,
                    "ORISON    /    B4",
                    mat("Office neon", (1, 0.12, 0.46), 0.25, 0, 4),
                )
                lamp(0, f + 0.143, t * 0.61, (1, 0.04, 0.5), 9, 0.27, (0, 0, t + 0.26))
            elif role in {"placard", "lever"}:
                text = {
                    "neon_sign": "ORISON    /    B4",
                    "mark_b4": "B4",
                    "sign_b4": "B4",
                    "lever_plate": "COOLANT    /    RESEARCH",
                }[p["name"]]
                plate(
                    0,
                    f + 0.01,
                    t * 0.84 if role == "lever" else t * 0.5,
                    w * 0.9,
                    t * 0.18 if role == "lever" else t * 0.8,
                    text,
                    lume,
                )
            else:
                for j in range(18):
                    part(0, f, (j + 0.16) * t / 18, w - 0.06, 0.045, t / 22, steel)
                plate(0, f + 0.044, t * 0.58, w * 0.62, 0.23, "SEALED")
        elif role in {"specimens", "meal", "worktop", "serving", "cooker", "nursing"}:
            if d > w:
                w, d, ang = d, w, pi / 2
            if role == "nursing":
                ang = pi
            part(0, 0, t - 0.09, w, d, 0.076, steel, 0.018)
            part(
                0,
                0,
                t - 0.014,
                w - 0.035,
                d - 0.035,
                0.014,
                steel,
            )
            for k in (-1, 1):
                part(
                    0,
                    k * (d / 2 - 0.003),
                    t - 0.066,
                    w - 0.04,
                    0.012,
                    0.014,
                    lume if role != "meal" else bronze,
                )
                if role == "meal":
                    part(0, k * d * 0.40, 0.26, w - 0.15, 0.156, 0.095, gun)
                    for side in (-1, 1):
                        part(
                            k * w * 0.435,
                            side * d * 0.411,
                            0.016,
                            0.122,
                            0.113,
                            t - 0.09,
                            gun,
                        )
                    part(0, k * d * 0.411, t - 0.216, w - 0.11, 0.105, 0.148, steel)
            if role == "worktop" and profile.get("facility") == "armory":
                for u in (-0.43, 0.22):
                    part(u, -0.108, t, 0.461, 0.31, 0.173, teal)
                    part(u, -0.108, t + 0.17, 0.417, 0.26, 0.012, black)
                    for k in range(10):
                        pipe(
                            (u + (k - 4.5) * 0.037, -0.194, t + 0.192),
                            (u + (k - 4.5) * 0.037, -0.026, t + 0.192),
                            0.013,
                            bronze,
                        )
            if detailed and role == "meal":
                for side in (-1, 1):
                    part(side * w * 0.432, 0, 0.097, 0.083, d * 0.85, 0.102, steel)
                    part(side * w * 0.435, 0, 0.038, 0.14, d * 0.73, 0.04, black)
                    part(0, d * 0.492 * side, t - 0.094, w - 0.022, 0.024, 0.044, gun)
                    for z1 in (-0.39, 0.39):
                        for h1 in (0.136, 0.583):
                            part(
                                side * w * 0.467, z1 * d, h1, 0.018, 0.031, 0.038, steel
                            )
                    for i in range(7):
                        part(
                            (i - 3) * w * 0.15,
                            d * 0.51 * side,
                            t - 0.063,
                            0.021,
                            0.015,
                            0.013,
                            bronze,
                        )
            if detailed and role == "serving":
                for k in range(6):
                    u = w * (k - 2.5) / 6
                    part(u, 0, 0.026, w / 6 - 0.014, d - 0.03, t - 0.123, gun)
                    part(u, d * 0.494, 0.084, w / 6 - 0.052, 0.021, 0.708, dark, 0.015)
                    for z1 in (-0.263, 0.283):
                        part(u + z1, 0.414, 0.65, 0.039, 0.023, 0.084, steel)
                    part(u, 0, t, 0.696, 0.471, 0.03, gun)
                    part(u, 0, t + 0.03, 0.627, 0.396, 0.028, steel)
                    part(u, 0, t + 0.062, 0.163, 0.032, 0.036, dark)
                for k in range(4):
                    u = w * (k - 1.5) / 3.12
                    pipe((u, 0.23, t), (u, 0.23, t + 0.526), 0.023, steel)
                    part(u, 0.23, t, 0.113, 0.11, 0.041, dark)
                part(0, 0.229, t + 0.522, w, 0.06, 0.037, steel)
                part(0, 0.233, t + 0.499, w, 0.04, 0.021, warm)
            elif role != "meal":
                n = max(2, round(w / 0.78))
                for i in range(n):
                    u = (i - (n - 1) / 2) * w / n
                    part(u, 0, 0.02, w / n - 0.014, d - 0.076, t - 0.115, gun, 0.015)
                    for sign in (-1, 1):
                        if (profile.get("facility") == "kitchen" and p["name"] == "prep_1"
                                and sign == 1 and k in (1, 2)):
                            continue  # open tray bank and thermal control module
                        for j in range(3):
                            ht = (t - 0.18) / 3
                            y = 0.055 + ht * j
                            part(
                                u,
                                sign * (d / 2 - 0.032),
                                y,
                                w / n - 0.04,
                                0.04,
                                ht - 0.012,
                                wall if role != "cooker" else dark,
                            )
                            part(
                                u,
                                sign * (d / 2 - 0.007),
                                y + ht * 0.69,
                                0.234,
                                0.035,
                                0.035,
                                black,
                            )
            for i in range(max(1, round(w / 1.45))):
                u = (i - (max(1, round(w / 1.45)) - 1) / 2) * 1.12
                if role == "meal":
                    if detailed:
                        index = int(p["name"][-1])
                        u = [-0.25, 0.32, 0.113, 0.335][index]
                        part(u, 0.074, t + 0.008, 0.54, 0.369, 0.023, steel)
                        part(u, 0.074, t + 0.031, 0.506, 0.343, 0.006, gun)
                        if index != 1:
                            pipe(
                                (u - 0.198, 0.05, t + 0.038),
                                (u - 0.198, 0.05, t + 0.137),
                                0.044,
                                mat(
                                    "Juice",
                                    (0.46, 0.045, 0.009)
                                    if index != 3
                                    else (0.48, 0.44, 0.38),
                                    0.3,
                                    0.24,
                                ),
                            )
                            pipe(
                                (u - 0.198, 0.05, t + 0.138),
                                (u - 0.198, 0.05, t + 0.142),
                                0.041,
                                steel,
                            )
                        if index == 2:
                            part(-0.578, 0.05, t + 0.006, 0.482, 0.321, 0.023, steel)
                            pipe(
                                (-0.592, 0.05, t + 0.03),
                                (-0.592, 0.05, t + 0.061),
                                0.105,
                                wall,
                            )
                        if index != 3:
                            for k in range(8):
                                pipe(
                                    (
                                        u + 0.04 * sin(k * 2),
                                        0.05 + 0.048 * cos(k * 2),
                                        t + 0.042,
                                    ),
                                    (
                                        u + 0.05 * sin(k * 2),
                                        0.05 + 0.033 * cos(k * 2),
                                        t + 0.062 + 0.01 * sin(k),
                                    ),
                                    0.029,
                                    bronze if k % 3 else teal,
                                )
                    u += (0 if detailed else 0.178) * sin(
                        int(p["name"][-1]) * 4 + i * 2
                    )
                if role == "worktop" or role == "serving":
                    continue
                if role == "cooker":
                    for a in [-0.24, 0.24]:
                        for b in [-0.18, 0.18]:
                            pipe((u + a, b, t), (u + a, b, t + 0.018), 0.155, black)
                            pipe(
                                (u + a, b, t + 0.018), (u + a, b, t + 0.023), 0.11, dark
                            )
                else:
                    part(u, 0.054, t, 0.47, 0.29, 0.023, gun, 0.007)
                    if role in {"specimens", "nursing"}:
                        for j in range(5):
                            a = u + (j - 2) * 0.072
                            pipe(
                                (a, 0.054, t + 0.023),
                                (a, 0.054, t + 0.148),
                                0.028,
                                bronze if j % 2 else teal,
                            )
                            pipe(
                                (a, 0.054, t + 0.148),
                                (a, 0.054, t + 0.169),
                                0.029,
                                steel,
                            )
                    else:
                        pipe((u, 0.054, t + 0.023), (u, 0.054, t + 0.04), 0.108, wall)
                        pipe(
                            (u + 0.165, 0.05, t + 0.02),
                            (u + 0.165, 0.05, t + 0.126),
                            0.038,
                            steel,
                        )
        elif role == "sofa":
            ang = pi
            part(0, 0, 0, w, d, 0.224, dark, 0.026)
            part(0, -d * 0.394, 0.19, w, d * 0.21, t - 0.19, teal, 0.047)
            for a in (-1, 1):
                part(a * w * 0.45, 0, 0.159, w * 0.1, d, 0.412, gun, 0.034)
                part(
                    a * w * 0.2,
                    d * 0.083,
                    0.224,
                    w * 0.394,
                    d * 0.77,
                    0.164,
                    teal,
                    0.049,
                )
                part(a * w * 0.2, -d * 0.213, 0.361, w * 0.392, 0.16, 0.29, teal, 0.055)
        elif role in {"cot", "cart", "gurney"}:
            for a in [-1, 1]:
                for b in [-1, 1]:
                    part(
                        a * w * 0.437,
                        b * d * 0.45,
                        0.04,
                        0.047,
                        0.047,
                        t - 0.057,
                        steel,
                    )
                    pipe(
                        (a * w * 0.437 - 0.028, b * d * 0.45, 0.07),
                        (a * w * 0.437 + 0.028, b * d * 0.45, 0.07),
                        0.069,
                        black,
                    )
            if role == "cot" and detailed and t < 1:
                part(0, 0, 0.135, w * 0.86, d * 0.81, 0.095, gun, 0.024)
                for side in (-1, 1):
                    pipe(
                        (side * w * 0.43, -0.89, t + 0.045),
                        (side * w * 0.43, 0.89, t + 0.045),
                        0.024,
                        steel,
                    )
                    for k in (-1, 1):
                        pipe(
                            (side * 0.294, k * 0.712, 0.17),
                            (-side * 0.294, k * 0.712, t - 0.19),
                            0.034,
                            gun,
                        )
                        part(side * 0.387, k * 0.86, 0.128, 0.081, 0.114, 0.081, dark)
                part(0, -0.965, 0.298, w, 0.042, 0.583, steel, 0.016)
                part(0, -0.949, 0.622, w * 0.76, 0.043, 0.205, teal)
                part(0, 0.962, 0.362, w, 0.055, 0.084, steel)
            if role == "cot" and t > 1.4:
                orient = pi / 2 if x < cx else -pi / 2
                at = len(sc.objects)
                part(0, 0, 0.03, d - 0.045, w - 0.043, t - 0.15, gun)
                inset(
                    "bunks",
                    0,
                    w / 2 - 0.014,
                    t * 0.475,
                    d - 0.06,
                    t - 0.19,
                    [(133.5, 59), (163, 59), (163, 88), (133.5, 88)],
                    lit=0.36,
                )
                group(at, 0, 0, orient, "slatted berth")
            beds = [t]
            for y in beds:
                part(0, 0, y - 0.205, w, d, 0.092, gun, 0.023)
                if role == "cart":
                    part(0, 0, t - 0.021, w, d, 0.021, steel)
                    for v in [0.22, 0.5, 0.94]:
                        part(0, 0, v, w, d, 0.04, steel, 0.01)
                    for i in [-1, 0, 1]:
                        part(
                            i * w * 0.29,
                            0,
                            0.54,
                            w * 0.254,
                            d * 0.76,
                            0.24,
                            blue,
                            0.018,
                        )
                else:
                    part(0, 0, y - 0.115, w - 0.045, d - 0.027, 0.115, sand, 0.045)
                    if role == "cot":
                        dressing.blanket(
                            w,
                            d,
                            y,
                            x + z,
                            mat(
                                "Washed cotton", (0.32, 0.33, 0.295), 0.91, 0, bump=0.03
                            ),
                            image("inset_medbay")
                            if profile.get("facility") == "medbay"
                            else None,
                        )
                        if profile.get("facility") == "medbay":
                            part(0, d * 0.491, y - 0.19, w, 0.064, 0.186, gun, 0.024)
                            part(0, d * 0.51, y - 0.16, w * 0.81, 0.05, 0.128, black)
                            label(
                                0,
                                d * 0.54,
                                y - 0.092,
                                "+    /    0" + str(int(p["name"][-1]) + 1),
                                0.072,
                                lume,
                            )
                            for k in range(12):
                                part(
                                    -0.32 + k * 0.016,
                                    d * 0.538,
                                    y - 0.112,
                                    0.012,
                                    0.005,
                                    0.033 + 0.028 * sin(k * 2),
                                    lume,
                                )
                    else:
                        part(
                            0,
                            d * 0.094,
                            y - 0.023,
                            w - 0.04,
                            d * 0.694,
                            0.042,
                            dark,
                            0.019,
                        )
                    part(
                        0,
                        -d * 0.366,
                        y - 0.01,
                        w * 0.76,
                        d * 0.19,
                        0.132 if detailed else 0.074,
                        sand,
                        0.057 if detailed else 0.034,
                    )
                    for a in [-1, 1]:
                        pipe(
                            (-w * 0.425, a * d * 0.449, y + 0.035),
                            (w * 0.425, a * d * 0.449, y + 0.035),
                            0.025,
                            steel,
                        )
            if role == "cot" and profile.get("facility") == "dorms" and t < 1:
                part(0, 0, 0.019, w - 0.04, d - 0.05, 0.431, gun)
                for side in (-1, 1):
                    part(
                        side * (w * 0.5 - 0.017),
                        0,
                        0.085,
                        0.029,
                        d - 0.14,
                        0.314,
                        steel,
                    )
                    part(side * w * 0.5, 0, 0.27, 0.016, 0.334, 0.028, black)
            if p["name"] == "photo_bunk":
                part(0.12, 0.37, t + 0.081, 0.17, 0.22, 0.006, white)
        elif role == "drape":
            pipe((0, -d / 2, t - 0.04), (0, d / 2, t - 0.04), 0.021, steel)
            # Irregular remnants at the rail. One continuous folded fabric mesh.
            vertices, faces = [], []
            for i in range(85):
                v = (i / 84 - 0.5) * d
                drop = (
                    0.075
                    + random.uniform(0.045, 0.15)
                    + 0.176 * max(0, sin(i * 0.61)) ** 2
                )
                for j in range(5):
                    vertices.append(
                        loc(
                            0.032 * sin(i * 1.52 + j * 0.12) + 0.008 * sin(j),
                            v + 0.021 * sin(j + i * 0.1),
                            t - 0.038 - drop * j / 4,
                        )
                    )
                    a = len(vertices) - 1
                    if i and j:
                        faces.append((a - 6, a - 1, a, a - 5))
            make("Torn screen", vertices, faces, sand, 0)
        elif role in {"bundle", "riserpipe"}:
            if role == "riserpipe":
                for j in range(3):
                    a = (j - 1) * 0.134
                    pipe((0, a, 0), (0, a, t), 0.052, steel if j != 1 else teal)
            else:
                if d > w:
                    w, d, ang = d, w, pi / 2
                n = max(1, round(d / 0.118))
                r = min(t * 0.41, d / n * 0.435)
                for i in range(n):
                    a = (i - (n - 1) / 2) * d / n
                    pipe((-w / 2, a, r), (w / 2, a, r), r, teal if i == 1 else gun)
                    for j in range(round(w / 1.41)):
                        b = -w / 2 + 0.42 + j * 1.41
                        pipe((b, a, r), (b + 0.06, a, r), r * 1.15, steel)
        elif role == "pool" and p["name"] == "puddle":
            wet = mat("Runoff", (0.03, 0.057, 0.063), 0.139, 0.34)
            for i in range(22):
                a = random.uniform(-0.35, 0.35)
                b = random.uniform(-0.68, 0.68)
                pipe(
                    (a, b, 0),
                    (a, b, 0.0004 + i * 0.00006),
                    random.uniform(0.045, 0.316),
                    wet,
                )
        elif role in {"grate", "pool", "landing", "base"}:
            part(
                0,
                0,
                0,
                w,
                d,
                t,
                gun
                if role != "pool"
                else mat("Wet glass", (0.046, 0.089, 0.092), 0.118, 0.56),
                0.003,
            )
            if role == "landing":

                def guard(a, b):
                    dressing.guard(a, b, t, gun, steel, steel if s["id"] == "lz_stairwell" else yellow)

                edge = w / 2 - 0.05
                front = d / 2 - 0.05
                if detailed and p["name"] in ("bridge", "turn") and not (s["id"] == "lz_stairwell" and p["name"] == "turn"):
                    part(0, 0, -h, w - 0.01, d - 0.01, h, cladding, 0.012)
                    part(0, 0, -h, w, d, 0.104, gun)
                if p["name"] == "turn":
                    guard((-edge, front), (edge, front))
                    for u in (-edge, edge):
                        guard((u, front), (u, -d / 2))
                if p["name"] == "bridge":
                    for u in (-edge, edge):
                        guard((u, d / 2), (u, -d / 2))
                if p["name"] == "landing":
                    guard((-edge + 1.06, front), (edge, front))
                    for u in (-2.01, -0.84, 0.04, 3.33):
                        pipe((u, -front, -0.966), (u, front, -0.09), 0.056, gun)
                        part(u, 0, -0.153, 0.125, d, 0.154, gun)
                        part(u, -front, -1, 0.152, 0.096, 1, steel)
                    guard((edge, front), (edge, -front))
                part(0, d / 2, t - 0.06, w, 0.02, 0.046, yellow)
                for k in range(round(w / 0.07)):
                    part(
                        k * 0.07 - w / 2,
                        d / 2 + 0.011,
                        0.012,
                        0.011,
                        0.025,
                        0.11,
                        steel,
                        0.001,
                    )
            if role == "grate":
                if p["name"] == "grate":
                    for i in range(46):
                        part((i - 22.5) * w / 46, 0, t + 0.006, 0.014, d, 0.004, black)

                    for a in (-0.06, 0.06):
                        part(a, 0, t + 0.006, 0.04, d, 0.006, yellow)
                    for j in range(9):
                        part(0, (j - 4) * d / 9, t + 0.005, w, 0.036, 0.012, dark)
                for j in range(round(d / 0.058)):
                    part(0, -d / 2 + 0.03 + j * 0.058, t, w, 0.015, 0.006, steel)
                for a in [-1, 1]:
                    part(a * w * 0.47, 0, t, 0.045, d, 0.008, yellow)
            elif role == "base":
                for y in [0.066, 0.245, 0.35]:
                    part(0, 0, y, w + 0.016, d + 0.016, 0.027, steel)
                for a in [-1, 1]:
                    part(a * w / 2, 0, 0.165, 0.015, d * 0.78, 0.027, lume)
        elif role in {"ladder", "bars"}:
            if role == "bars":
                for i in range(15):
                    a = -d * 0.48 + i * d * 0.96 / 14
                    pipe((w / 2, a, 0), (w / 2, a, t), 0.034, steel)
                for i in range(9):
                    pipe(
                        (-w * 0.48 + i * w * 0.12, -d * 0.48, 0),
                        (-w * 0.48 + i * w * 0.12, -d * 0.48, t),
                        0.032,
                        steel,
                    )
                for y in [0.065, 1.15, t - 0.083]:
                    part(w / 2, 0, y, 0.077, d, 0.076, blue)
                    part(0, -d * 0.48, y, w, 0.077, 0.076, blue)
            else:
                for a in [-w * 0.44, w * 0.44]:
                    pipe((a, 0, 0), (a, 0, t), 0.034, yellow)
                for j in range(10):
                    pipe(
                        (-w * 0.44, 0, 0.18 + j * 0.28),
                        (w * 0.44, 0, 0.18 + j * 0.28),
                        0.024,
                        steel,
                    )
                part(0, 0.27, t - 0.065, w + 0.19, 0.87, 0.064, black)
        elif role == "motor" and profile.get("facility") == "generator":
            import power_array
            power_array.stack(w,d,H,steel,gun,black,bronze,screen,red)
        elif role == "motor":
            ang = pi / 2
            w, d = d, w
            part(0, 0, 0.05, w - 0.03, d - 0.03, t - 0.09, gun, 0.044)
            lamp(
                0,
                d * 0.5 + 0.55,
                t + 0.105,
                (1, 0.69, 0.34),
                43,
                0.54,
                (0, d * 0.48, 1),
            )
            for side in [-1, 1]:
                part(side * w * 0.49, 0, 0.067, 0.041, d - 0.1, t - 0.16, yellow)
                for y in (0.22, 0.42, 0.62, 0.82, 1.02, 1.22, 1.42, 1.62, 1.82):
                    part(side * w * 0.506, 0, y, 0.048, d - 0.16, 0.053, gun)
                for v in [] if side == (-1 if z < cz else 1) else [-0.63, 0.61]:
                    pipe(
                        (side * w * 0.53, v, 0.13),
                        (side * w * 0.53, v, t - 0.07),
                        0.054,
                        steel,
                    )
                    part(side * w * 0.54, v + 0.09, 0.21, 0.062, 0.052, t - 0.42, red)[
                        "powered_lamp"
                    ] = True
            for k in range(2):
                at = len(sc.objects)
                if not k:
                    face = d / 2
                    inset(
                        "generator",
                        0,
                        face + 0.012,
                        t * 0.5,
                        w * 0.98,
                        t * 0.975,
                        [(183, 34), (201, 41), (196, 89), (180, 72)],
                        lit=0.58,
                    )
                    for u in (-0.68, 0.64):
                        pipe(
                            (u, face + 0.06, 0.12),
                            (u, face + 0.06, t - 0.08),
                            0.047,
                            steel,
                        )
                        part(u + 0.068, face + 0.06, 0.42, 0.032, 0.03, 1.37, red)[
                            "powered_lamp"
                        ] = True
                    continue
                face = w / 2
                fascia(0, face - 0.021, t / 2, w - 0.05, t - 0.05, yellow, steel)
                part(0, face + 0.03, 0.61, w * 0.78, 0.056, t - 0.87, black)
                for j in range(13):
                    part(0, face + 0.057, 0.66 + j * 0.099, w * 0.74, 0.053, 0.048, gun)
                plate(0, face + 0.055, 0.357, 1.26, 0.19, "GEN   /   0" + p["name"][-1])
                inset(
                    "generator",
                    0,
                    face + 0.089,
                    t * 0.508,
                    w * 0.942,
                    t * 0.91,
                    [(204, 40), (253, 39), (242, 86), (200, 90)],
                    lit=0.86,
                )
                for a in [-1, 1]:
                    part(a * w * 0.442, face + 0.05, 0.62, 0.045, 0.02, 1.12, red)[
                        "powered_lamp"
                    ] = True
                group(
                    at,
                    0,
                    0,
                    -pi / 2 if z < cz else pi / 2,
                    "generator grill",
                )
        elif role == "overturned_cart":
            import north_b3
            north_b3.cart(steel, gun, black, white)
        elif role == "lift_disconnect":
            part(0, 0, 0, w, d, t, gun)
            part(0, d/2, .04, w-.05, .038, t-.08, wall)
            for i in range(7):
                part(0, d/2+.03, .14+i*.036, w-.2, .03, .021, black)
            plate(0, d/2+.03, t*.78, w*.64, .082, "HV  /  03")
            for side in (-1, 1):
                for y in (.09, t-.09):
                    pipe((side*w*.38, d/2+.02, y), (side*w*.38, d/2+.03, y), .013, steel)
        elif role == "steps":
            # Use the editor wedge direction. The low end of a wedge is local +Z.
            dressing.flight(p, part, plate, gun, steel, dark, steel if s["id"] == "lz_stairwell" else yellow, collapsed=s["id"] == "lz_stairwell")
        elif role == "support":
            for a in [-1, 1]:
                for b in [-1, 1]:
                    part(a * w * 0.46, b * d * 0.4, 0, 0.095, 0.095, t, gun)
        elif role == "truck":
            part(0, 0, 0.2, w, d, 0.38, blue, 0.055)
            part(0, d * 0.19, 0.58, w, d * 0.62, 0.57, dark, 0.034)
            for a in [-1, 1]:
                for b in [-1, 1]:
                    pipe(
                        (a * w * 0.38, b * d * 0.326, 0.226),
                        (a * w * 0.51, b * d * 0.326, 0.226),
                        0.219,
                        black,
                    )
                    pipe(
                        (a * w * 0.51, b * d * 0.326, 0.226),
                        (a * w * 0.52, b * d * 0.326, 0.226),
                        0.12,
                        steel,
                    )
                part(a * w * 0.41, 0, 0.503, 0.023, d, 0.062, yellow)
                part(a * w * 0.326, -d / 2, 0.445, 0.216, 0.018, 0.076, warm)
            part(0, d * 0.19, 1.15, w - 0.07, d * 0.62, 0.05, steel)
            part(0, -d * 0.22, 0.59, w * 0.74, 0.55, 0.16, black, 0.056)
            part(0, -d * 0.14, 0.73, w * 0.74, 0.125, 0.441, black, 0.044)
        elif role == "collapse":
            part(0, 1.05, 0, w, d - 2.1, t, dark)
            for i in range(54):
                a = random.uniform(-1.32, 1.32)
                b = random.uniform(0.45, 2.38)
                o = part(
                    0,
                    0,
                    -0.17,
                    random.uniform(0.26, 0.86),
                    random.uniform(0.35, 0.8),
                    random.uniform(0.23, 0.71),
                    random.choice([wall, gun, floor, blue]),
                    0.018,
                )
                o.location = loc(a, b - d / 2, random.uniform(0.05, b * 1.35))
                o.rotation_euler = [random.uniform(-0.58, 0.58) for _ in range(3)]
        elif role in {"viewport", "surveillance"}:
            if z > cz:
                ang = pi
            part(0, 0, 0, w, d, t, black)
            n = 4 if role == "surveillance" else 3
            f = d / 2
            for i in range(n):
                u = (i - (n - 1) / 2) * w / n
                if role == "surveillance":
                    for j in range(2):
                        v = t * (0.25 + 0.5 * j)
                        fascia(u, f, v, 0.946, t * 0.47, gun)
                        screen(u, f + 0.04, v - 0.146)
                        part(u, f + 0.04, v - 0.247, 0.4, 0.01, 0.012, lume)
                else:
                    glass = mat(
                        "Smoked observation glass",
                        (0.015, 0.096, 0.083),
                        0.176,
                        0.48,
                        0.34,
                    )
                    part(u, f, 0.04, w / n - 0.04, 0.012, t - 0.08, glass)
                    for j in [-1, 0, 1]:
                        a = u + j * w / n * 0.29
                        part(
                            a,
                            f + 0.012,
                            0.21,
                            w / n * 0.175,
                            0.01,
                            t * 0.59,
                            teal if z < cz else blue,
                        )
                        part(a, f + 0.018, t * 0.733, w / n * 0.18, 0.015, 0.026, lume)
                    part(u, f + 0.02, 0.057, w / n, 0.04, 0.109, gun)
            if role == "surveillance":
                inset(
                    "security",
                    0,
                    f + 0.066,
                    t * 0.5,
                    w - 0.047,
                    t - 0.057,
                    [(121, 34), (188, 34), (185, 59), (123, 59)],
                )
            elif z < cz:
                inset(
                    "observation",
                    0,
                    f + 0.066,
                    t * 0.5,
                    w - 0.09,
                    t - 0.09,
                    [(91, 20), (228, 20), (221, 58), (99, 58)],
                )
            else:
                inset(
                    "tank_hall",
                    0,
                    f + 0.066,
                    t * 0.5,
                    w - 0.09,
                    t - 0.09,
                    [(107, 6), (213, 6), (211, 28), (110, 28)],
                )
        elif role == "dossier":
            part(0, 0, 0, w, d, t, gun)
            if p["name"] == "diagram":
                paper = mat("Marked bypass chart", (0.66, 0.59, 0.429), 0.84, 0, 0.15)
                pencil = mat("Red correction", (0.64, 0.032, 0.018), 0.7, 0, 0.27)
                part(0, d / 2, 0.017, w - 0.031, 0.006, t - 0.034, paper)
                label(0, d / 2 + 0.006, 0.335, "EMERGENCY BYPASS", 0.041, gun)
                for j, sign in enumerate((-1, 1, -1)):
                    u = (j - 1) * 0.153
                    label(u, d / 2 + 0.007, 0.258, "ABC"[j], 0.05, gun)
                    tip = (u, d / 2 + 0.008, 0.143 + sign * 0.063)
                    pipe((u, d / 2 + 0.008, 0.143 - sign * 0.063), tip, 0.008, pencil)
                    for side in (-1, 1):
                        pipe(
                            tip,
                            (u + side * 0.037, d / 2 + 0.008, 0.143 + sign * 0.02),
                            0.008,
                            pencil,
                        )
            else:
                part(0, 0, t, w * 0.85, d * 0.86, 0.004, white)
                for j in range(6):
                    part(0, (j - 3) * 0.022, t + 0.004, 0.202, 0.005, 0.001, gun)
        elif role == "pump":
            for j in range(16):
                a = j * pi/8
                u,v = .28*cos(a),.28*sin(a)
                pipe((u,v,.17),(u,v,.75),.014,steel if j%4 else yellow)
            pipe((0, 0, 0), (0, 0, t), w * 0.465, gun)
            for y in [0.11, 0.75, 0.93]:
                pipe((0, 0, y), (0, 0, y + 0.045), w * 0.5, steel)
        elif role == "extractor":
            part(0, 0, 0, w, d, t, steel)
            for j in range(33):
                part((j - 16) * w / 35, d * 0.5, 0.021, 0.051, 0.022, 0.226, black)
            for j in range(15):
                part(0, j * d / 16 - d * 0.44, -0.01, w * 0.88, 0.023, 0.013, black)
            part(0, d * 0.47, 0, w * 0.84, 0.034, 0.025, warm)
        elif role == "protective_suits":
            washbay.garments(round(w / 0.76), label, steel, gun, black, white, 3 if w > 1 else 6, stock if detailed else atlas)
        elif role == "rinse":
            washbay.washbay(D, label, steel, gun, dark, black, white, yellow)
        elif role == "archive_box":
            dressing.populate(s, [(role, "floor", 0, 0, 0)], part, group, palette)
        elif role == "plant":
            pipe((0, 0, 0), (0, 0, 0.56), 0.242, steel)
            for i in range(19):
                a = i * 2.39
                pipe(
                    (0, 0, 0.54),
                    (0.24 * cos(a), 0.24 * sin(a), random.uniform(0.78, 1.18)),
                    0.027,
                    teal,
                )
        elif role == "cctv":
            pipe((0, -0.11, t), (0, 0, 0.16), 0.04, gun)
            part(0, 0, 0.051, 0.192, 0.28, 0.126, wall)
            pipe((0, 0.14, 0.12), (0, 0.194, 0.12), 0.049, black)
            part(0.069, 0.145, 0.131, 0.017, 0.01, 0.017, red)
        elif role == "trail" and profile.get("clean_lab"):
            # Project the drag toward the junction from the authored smear.
            for mark, dx, dz, width, length, angle, alpha in (
                ("pool", -0.28, 0.60, 1.49, 0.89, 73, 0.96),
                ("spray", -0.22, 0.69, 0.79, 1.07, 29, 0.94),
                ("spray", 0.02, -0.26, 0.66, 1.4, -34, 0.82),
                ("print", 0.14, -0.83, 0.32, 0.38, -14, 0.85),
                ("print", 0.057, -1.28, -0.32, 0.37, 4, 0.63),
                ("print", 0.25, -1.75, 0.31, 0.375, -14, 0.37),
            ):
                profile.setdefault("incidents", []).append(
                    [mark, "floor", x + dx, 0, z + dz, width, length, angle, alpha]
                )
        elif role == "trail":
            stain = mat("Dried streak", (0.081, 0.012, 0.008), 0.31)
            for i in range(25):
                a = random.uniform(-0.29, 0.29)
                b = random.uniform(-1.28, 1.28)
                pipe(
                    (a, b, 0.0002),
                    (a, b, 0.0005 + i * 0.00006),
                    random.uniform(0.012, 0.088),
                    stain,
                )
        else:
            raise ValueError("Missing fixture " + role)
        group(start, x, z, ang, p["name"])
        for ob in list(sc.objects)[start:]:
            ob.location.z += h

    def fitted_asset(p):
        key = kind(p)
        if key.startswith("dress_"):
            dressing.populate(s, [(key[6:], "floor", 0, 0, 0)], part, group, palette)
        else:
            fittings.cabinet(
                key,
                dict(p, size=fittings.SIZES[key]),
                0,
                0,
                part,
                group,
                inset,
                label,
                palette,
                (cyan, red, wall),
            )

    builders = {
        **dict.fromkeys(fittings.SIZES, fitted_asset),
        **dict.fromkeys(
            ("server_bank", "conduits", "ceiling_mesh", "call_panel"), equipment
        ),
        **dict.fromkeys(
            ("cargo", "seat", "column", "tube", "kiosk", "riser"), corridor
        ),
        **dict.fromkeys(
            ("operator", "array", "sideboard", "trace", "strip", "toolboard"),
            workstation,
        ),
        "bench": bench,
        "cold": wall_item,
        "clipboard": wall_item,
        "console": console,
        "vent": vent,
        "counter": counter,
        "sandbags": sandbags,
        "flood": flood,
        "worklight": lambda p: worksite.tripod(sc, D),
        "banner": banner,
    }
    for key, control in s.get("panels", {}).items():
        if (
            key in props
            and control.get("type") == "keypad"
            and profile.get("props", {}).get(key) == "medlock"
            and kind(props[key]) != "medlock"
        ):
            raise ValueError(
                f"{key} requires the locked medicine cabinet with a keypad. Restore automatic art or choose Locked meds."
            )
    for p in props.values():
        name = p["name"]
        asset = kind(p)
        if (
            name in used
            or name.startswith("shut_")
            or (profile.get("facility") and name.startswith("door_"))
            or p.get("model")
            or p.get("dynamic")
            or asset == "omit"
        ):
            continue
        if custom_room and not p.get("art") and custom_room.furnish(p):
            continue
        if asset in fittings.FACES and not p.get("art"):
            fittings.cabinet(
                asset, p, cx, cz, part, group, inset, label, palette, (lume, red, white)
            )
        elif p.get("art"):
            assemblies.place(sc, p, builders, palette, D, cache)
        elif (
            profile.get("facility")
            and asset in profile.get("props", {}).values()
            and asset not in builders
        ):
            first = len(sc.objects)
            fixture(p)
            if profile.get("facility") == "tank_hall" and asset == "viewport":
                for ob in list(sc.objects)[first:]:
                    ob["module"] = "South"
        elif asset in builders:
            builders[asset](p)
        else:
            if not p.get("relief") and asset == "box":
                assemblies.place(
                    sc, dict(p, art={"asset": "primitive"}), builders, palette, D, cache
                )
                continue
            warnings.append(name + " rendered as a box")
            x, h, z = p["pos"]
            w, t, d = p["size"]
            start = len(sc.objects)
            part(0, 0, h, w, d, t, steel)
            group(start, x, z, radians(p.get("rot", 0)), name)
    # Do not silently leave old accessories hovering above a replacement prop.
    arrangements = [
        e
        for e in profile.get("dressing", [])
        if e[1] == "floor" or (e[1] in props and not props[e[1]].get("art"))
    ]
    dressing.populate(s, arrangements, part, group, palette)
    if profile.get("facility") == "decontamination":
        washbay.plumbing(cx, cz, H, steel, gun, black, yellow, label, group)
    if profile.get("incidents"):
        marks = image("outbreak")
        incidents(cladding, [e for e in profile["incidents"] if e[1] != "floor"], marks)
    for name, dx, dz, count in profile.get("fragments", []):
        if name not in props:
            continue
        x, _, z = props[name]["pos"]
        rng = random.Random(name)
        for j in range(count):
            r = rng.uniform(0.016, 0.145)
            a = rng.uniform(0, tau)
            dist = rng.uniform(0, 0.8) * (1 - r * 3)
            px = x + dx + cos(a) * dist
            pz = z + dz + sin(a) * dist * 1.72
            pts = [
                loc(px + cos(k) * r * rng.uniform(0.6, 1), pz + sin(k) * r * 0.6, 0)
                for k in (0, 1.35, 3.3, 4.7)
            ]
            pts.append(loc(px + r * 0.23, pz, r * 0.55))
            make(
                "Spalled concrete",
                pts,
                [(3, 2, 1, 0), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)],
                rng.choice([wall, gun, dark]),
                0.001,
            )
    for name, dx, dz in profile.get("fallen_cups", []):
        if name in props:
            x, _, z = props[name]["pos"]
            x += dx
            z += dz
            pipe((x, z, 0.048), (x + 0.124, z + 0.062, 0.048), 0.048, white)
            pipe(
                (x + 0.123, z + 0.061, 0.048),
                (x + 0.126, z + 0.063, 0.048),
                0.041,
                dark,
            )
    if env.get("lights") is True:
        for light in s.get("lights", []):
            x, h, z = light["pos"]
            lamp(
                x,
                z,
                h,
                tuple(light.get("color", [1, 1, 1])),
                light.get("power", 300),
                0.18,
            )
    if detailed:
        if s["id"] == "lz_stairwell":
            # The landing encloses the outside stringer. The marker faces the floor.
            i = len(sc.objects)
            part(0, 0, 0, 0.81, 0.032, 0.804, gun, 0.018)
            label(0, 0.026, 0.55, "B4", 0.331, white)
            label(0, 0.026, 0.283, "UTILITIES", 0.118, steel)
            group(i, -2.71, -1.37, pi / 2, "West landing marker")
            for ob in list(sc.objects)[i:]:
                ob.location.z += 1.34
            for x, z in ((-1.6, -1.7), (1.54, -1.7)):
                lamp(x, z, 2.65, (0.64, 0.77, 0.94), 22, 0.31)["bounce"] = True
        if s["id"] == "lz_medbay":
            for k in (-2.2, 0, 2.2):
                part(k, -3.29, 1.088, 0.98, 0.066, 0.059, dark)
                part(k, -3.25, 1.104, 0.87, 0.018, 0.026, tube)

                inset(
                    "lz_trim",
                    k,
                    -3.47,
                    2.524,
                    1.002,
                    0.214,
                    [(1, 1), (319, 1), (319, 44), (1, 44)],
                    lit=0.058,
                )
        if s["id"] == "lz_medbay":
            for k in (-2.2, 0, 2.2):
                pool = lamp(k, -2.973, 1.153, (0.66, 0.86, 1), 9.2, 0.176)
                pool["bounce"] = True
            pool = lamp(1.8, 2.75, 1.93, (0.66, 0.92, 1), 22, 0.325)
            pool["bounce"] = True
        if s["id"] == "lz_cafeteria":
            for k in range(8):
                for v in (-0.56, 0.86):
                    part(-3.6 + k * 1.04, v, 0.002, 0.148, 0.012, 0.003, lume, 0.001)
            part(-4.33, 1.62, 2.13, 0.14, 1.013, 0.079, gun)
            part(-4.297, 1.62, 2.106, 0.094, 0.94, 0.037, warm)
            for k in (-2.16, 0, 2.16):
                part(k, -3.73, 2.565, 1.396, 0.065, 0.09, gun)
                part(k, -3.674, 2.603, 1.294, 0.037, 0.023, lume)
                lamp(k, -3.54, 2.52, (0.24, 0.71, 1), 12, 0.215)["bounce"] = True
            for x, z, h, col in [
                (3.88, -1.03, 1, (1, 0.04, 0.32)),
                (-1, -2.49, 1.68, (1, 0.51, 0.17)),
                (-4.11, 1.6, 2.3, (1, 0.56, 0.29)),
            ]:
                lamp(x, z, h, col, 7, 0.19)["bounce"] = True
    if hall:
        import hall_trim
        if profile.get("crawl_path"):
            hall_trim.crawl(profile["crawl_path"])
        hall_trim.install(sc, props, part, group, steel, gun, black, white, bronze)
    if synced:
        synced_lights.build(sc, s, warnings)
    for light in [] if synced else profile.get("lights", []):
        lamp(*light)
    for j, (xx, zz) in enumerate(profile.get("markings", [])):
        start = len(sc.objects)
        for i in [-1, 0, 1]:
            part(i * 0.059, 0, 0.0001, 0.047, 0.13, 0.0003, wall, 0.00004)
        group(start, xx, zz, 0.52 + j * 0.81, "Scuffed markings")

    for o in sc.objects:
        if o.type == "LIGHT" and o.data.type == "AREA" and o.location.z > 3:
            o.data.shape = "RECTANGLE"
            o.data.size = 1.36
            o.data.size_y = 0.21
    for n in floor.node_tree.nodes:
        if n.type == "TEX_NOISE" and n.inputs["Scale"].default_value == 8:
            n.inputs["Scale"].default_value = 31
    if profile.get('facility') == 'medbay':
        ward.dress(sc, props, part, group, label, steel, gun, dark, sand, white, warm, cyan)
    if profile.get("facility") == "cafeteria":
        mess.interrupted_meal(sc, props, part, group, steel, gun, white, bronze, teal)
    if profile.get("facility") == "kitchen":
        commissary.dress(sc, props, part, group, label, inset, steel, gun, dark, black, wall, white, warm, cyan)
    if profile.get("facility") == "north_b3":
        import north_b3
        north_b3.bay(steel, gun, wall, black, white, label)
    if profile.get("failed_fixtures"):
        worksite.broken_fixtures(s, profile["failed_fixtures"])
    if profile.get("facility") == "stairwell":
        import stairwell
        spall = wall.copy()
        finish_surface(spall, stock, (1, 1), 1.77, (.29,.265,.23), (.63,.84), .008)
        stairwell.dress(props, steel, gun, black, wall, bronze, white, label, spall)
    if profile.get("facility") == "security":
        import custody
        custody.dress(s, props, D, steel, gun, black, wall, white, label, inset, group)
    if profile.get("facility") == "armory":
        import armory
        armory.dress(s, props, D, steel, gun, black, wall, white, label, inset, group, fascia)
    if profile.get("facility") == "dorms":
        import dorms
        dorms.dress(s, props, D, steel, gun, black, wall, white, label, inset, group, fascia)
    if profile.get("facility") == "observation":
        import observation
        observation.dress(props, steel, gun, black, wall, white, label, inset, group, fascia)
    if profile.get("mortuary"):
        import mortuary
        mortuary.dress(s, props, steel, dark, black, label, screen)
    if profile.get("facility") == "generator":
        import power_array
        power_array.services(s, steel, gun, black, bronze, label, screen)
    if profile.get("facility") == "east_b3":
        import evacuation
        stock = image("lz_surface")
        spall = wall.copy()
        finish_surface(spall, stock, (1, 1), 1.77, (.29,.265,.23), (.63,.84), .008)
        evacuation.dress(s, props, steel, gun, black, spall, yellow, label, group)
    if routes:
        import service_routes
        service_routes.dress(profile["facility"], steel, gun, black, wall, white, yellow, label, inset, group, props)
    if profile.get('broken_lights'):
        worksite.blackout(sc, s, profile['broken_lights'], profile.get('powered_from_z'))
    return None if env.get("floor") and env["floor"] != "concrete" else floor

