"""Lazaret pressure door. Local coordinates are across, into room, up (metres)."""

from math import pi, sin, cos
import bpy
from geometry import loc, make, pipe, mat, lamp


def skins(library):
    # One non-tiling atlas in door coordinates. Map the two rails and the leaf
    # to separate regions and rotate the header along the right steel strip.
    atlas = bpy.data.images.load(library + "/lazaret_door.png", check_existing=True)
    if not atlas.packed_file:
        atlas.pack()

    def surface(name, gain, metal):
        m = mat("Pressure door | " + name, (0.24, 0.25, 0.26), 0.45, metal)
        nt = m.node_tree
        add = nt.nodes.new
        link = nt.links.new
        shader = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        tex = add("ShaderNodeTexImage")
        tex.image = atlas
        tex.extension = "EXTEND"
        rgb = add("ShaderNodeMixRGB")
        rgb.blend_type = "MULTIPLY"
        rgb.inputs[0].default_value = 1
        rgb.inputs[2].default_value = (*gain, 1)
        link(tex.outputs[0], rgb.inputs[1])
        link(rgb.outputs[0], shader.inputs["Base Color"])
        bump = add("ShaderNodeBump")
        bump.inputs["Distance"].default_value = 0.00047
        bump.inputs["Strength"].default_value = 0.36
        link(tex.outputs[0], bump.inputs["Height"])
        link(bump.outputs[0], shader.inputs["Normal"])
        rough = add("ShaderNodeMapRange")
        rough.inputs["From Max"].default_value = 0.6
        rough.inputs["To Min"].default_value = 0.54
        rough.inputs["To Max"].default_value = 0.29
        link(tex.outputs[0], rough.inputs[0])
        link(rough.outputs[0], shader.inputs["Roughness"])
        return m

    return surface("ceramic enamel", (0.61, 0.62, 0.61), 0.27), surface(
        "gunmetal", (0.64, 0.76, 0.82), 0.64
    )


def unwrap(ob, enamel, cast):
    if ob.type != "MESH" or ob.active_material not in (enamel, cast):
        return
    mesh = ob.data
    uv = mesh.uv_layers.new(name="Door skin")
    mesh.uv_layers.active = uv
    uv.active_render = True
    basis = ob.matrix_basis
    for polygon in mesh.polygons:
        normal = basis.to_3x3() @ polygon.normal
        for index in polygon.loop_indices:
            x, y, h = basis @ mesh.vertices[mesh.loops[index].vertex_index].co
            if ob.active_material == enamel:
                u = 0.5 + 0.758 * x / 1.024
                v = (h - 0.069) / 1.9
            elif ob.name.startswith("Header"):
                u = 0.889 + 0.104 * (h - 1.80) / 0.41
                v = 0.5 + x * 0.63
            elif ob.name.startswith("Armoured jamb"):
                u = 0.89 + 0.105 * (abs(x) - 0.38) / 0.27
                v = h / 2.2
            elif abs(x) < 0.51:
                # The inspection ring and narrow retainers use a continuous crop.
                u = 0.058 + 0.29 * x
                v = 0.4 + h * 0.24
            else:
                width = max(0, min(1, (abs(x) - 0.518) / 0.13))
                u = 0.887 + 0.11 * width if x > 0 else 0.113 - 0.11 * width
                v = h / 2.2
            # Return faces project in depth, including the inside of both recesses.
            if abs(normal.x) > 0.7:
                u = (0.89 if x > 0 else 0.007) + 0.51 * abs(y)
            elif abs(normal.z) > 0.7:
                if ob.name.startswith("Header"):
                    u = 0.89 + 0.51 * abs(y)
                else:
                    v = 0.2 + abs(y) * 0.6
            uv.data[index].uv = (u, v)


def pressure_door(sc, library, part, label, text, color, steel, dark, black, yellow):
    first = len(sc.objects)
    enamel, cast = skins(library)
    glass = mat(
        "Pressure door | smoked glass", (0.006, 0.026, 0.032), 0.105, 0.53, 0.17
    )
    ink = mat("Pressure door | stencil", (0.012, 0.017, 0.021), 0.59)
    signal = mat("Pressure door | reader", color, 0.22, 0, 0.88)
    light = mat(
        "Pressure door | diffuser", tuple(0.36 + 0.64 * v for v in color), 0.23, 0, 3.8
    )

    def plate(name, loop, z, depth, material, bevel=0.003):
        # Clockwise and counterclockwise profiles are both used for paired stampings.
        n = len(loop)
        if (
            sum(
                x * loop[(i + 1) % n][1] - h * loop[(i + 1) % n][0]
                for i, (x, h) in enumerate(loop)
            )
            < 0
        ):
            loop = loop[::-1]
        vs = [loc(x, k, h) for k in (z - depth, z) for x, h in loop]
        fs = [list(reversed(range(n))), list(range(n, 2 * n))]
        fs.extend([i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n))
        return make(name, vs, fs, material, bevel)

    def pocket(target, x, z, h, width, depth, height, radius):
        # Cut before the edge bevel. Bake only this subtraction so the cutter
        # never enters a depth bake, a portrait or the reusable room file.
        tool = part(x, z, h, width, depth, height, black, radius)
        cut = target.modifiers.new("Machined recess", "BOOLEAN")
        cut.operation = "DIFFERENCE"
        cut.object = tool
        cut.solver = "EXACT"
        target.modifiers.move(len(target.modifiers) - 1, 0)
        with bpy.context.temp_override(object=target, active_object=target):
            bpy.ops.object.modifier_apply(modifier=cut.name)
        bpy.data.objects.remove(tool, do_unlink=True)
        # A large bevel on the narrow rim can fold over the keys.
        for mod in target.modifiers:
            if mod.type == "BEVEL":
                mod.width = 0.0012
                mod.segments = 1

    def bolt(x, z, h, r=0.009):
        pipe((x, z - 0.001, h), (x, z + 0.002, h), r, black)
        pipe((x, z + 0.002, h), (x, z + 0.004, h), r * 0.63, steel)

    # The portal and transition mask share the same angled shoulders.
    plate(
        "Rebate",
        [
            (-0.64, 0),
            (0.64, 0),
            (0.64, 1.966),
            (0.506, 2.2),
            (-0.506, 2.2),
            (-0.64, 1.966),
        ],
        0.086,
        0.072,
        black,
    )["layer"] = "backing"
    # Recessed track and stepped armour cheeks.
    for side in (-1, 1):

        def cheek(points, z, depth, m):
            return plate(
                "Armoured jamb", [(side * x, h) for x, h in points], z, depth, m, 0.005
            )

        part(side * 0.582, 0.073, 0, 0.123, 0.114, 1.96, dark, 0.009)
        part(side * 0.535, 0.133, 0.012, 0.022, 0.022, 1.79, cast)
        jamb = cheek(
            [(0.548, 0), (0.646, 0), (0.646, 1.966), (0.55, 2.121), (0.548, 1.93)],
            0.164,
            0.045,
            cast,
        )
        if side == 1:
            pocket(jamb, 0.597, 0.174, 0.922, 0.081, 0.071, 0.309, 0.007)
        cheek(
            [
                (0.55, 1.235),
                (0.62, 1.32),
                (0.646, 1.36),
                (0.646, 1.87),
                (0.599, 1.806),
                (0.55, 1.778),
            ],
            0.181,
            0.021,
            cast,
        )
        cheek(
            [(0.55, 0.009), (0.645, 0.009), (0.645, 0.48), (0.55, 0.58)],
            0.179,
            0.021,
            cast,
        )
        for h, z in [
            (0.09, 0.179),
            (0.46, 0.179),
            (0.634, 0.164),
            (1.39, 0.181),
            (1.743, 0.181),
            (1.931, 0.164),
        ]:
            bolt(side * 0.598, z, h, 0.011)
        part(side * 0.55, 0.164, 0.59, 0.006, 0.003, 0.62, steel, 0.001)
        # Fixed mitred guides overlap the moving corners on both faces.
        cheek(
            [(0.404, 1.978), (0.546, 1.75), (0.555, 1.785), (0.555, 2.003)],
            0.166,
            0.065,
            cast,
        )
        cheek(
            [(0.375, 1.978), (0.515, 1.74), (0.552, 1.74), (0.419, 1.99)],
            0.139,
            0.034,
            black,
        )
        cheek([(0.47, 0.052), (0.526, 0.052), (0.526, 0.13)], 0.137, 0.034, black)
    header_start = len(sc.objects)
    header = plate(
        "Header",
        [
            (-0.646, 1.966),
            (-0.549, 1.785),
            (-0.444, 1.975),
            (0.444, 1.975),
            (0.549, 1.785),
            (0.646, 1.966),
            (0.504, 2.206),
            (-0.504, 2.206),
        ],
        0.188,
        0.112,
        cast,
        0.012,
    )
    pocket(header, 0, 0.191, 2.044, 0.417, 0.080, 0.112, 0.013)
    for side in (-1, 1):
        part(side * 0.411, 0.194, 2.052, 0.128, 0.018, 0.105, black, 0.005)
        for i in range(-4, 5):
            part(
                side * 0.411 + i * 0.013, 0.204, 2.056, 0.006, 0.007, 0.097, cast, 0.001
            )
        for h in (2.05, 2.151):
            bolt(side * 0.533, 0.189, h)
    part(0, 0.189, 2.185, 1.016, 0.005, 0.006, steel, 0.001)
    # 19 mm setback from the header lip.
    part(0, 0.154, 2.046, 0.412, 0.009, 0.107, cast, 0.004)
    part(0, 0.159, 2.05, 0.405, 0.009, 0.1, black, 0.004)
    part(0, 0.164, 2.063, 0.383, 0.006, 0.074, signal, 0.003)
    part(0, 0.166, 2.071, 0.365, 0.006, 0.058, light, 0.003)
    for ob in list(sc.objects)[header_start:]:
        ob.location.y += 0.014
    lamp(0, 0.278, 2.066, color, 2.2, 0.28, (0, 0.11, 1.77))
    # Blackened reader case with a fine chamfer at the top. The keys
    # sit 3 mm below the jamb, surrounded by an unlit rubber margin.
    reader_start = len(sc.objects)
    reader = mat("Pressure door | blackened reader", (0.023, 0.026, 0.027), 0.39, 0.45)
    key = mat("Pressure door | phosphor", tuple(0.7 * v for v in color), 0.31, 0, 0.52)
    for side in (-1, 1):
        part(0.597 + side * 0.039, 0.165, 0.906, 0.009, 0.009, 0.286, reader, 0.002)
    part(0.597, 0.165, 1.187, 0.086, 0.009, 0.012, reader, 0.002)
    part(0.597, 0.17, 1.196, 0.08, 0.002, 0.003, steel, 0.0008)
    part(0.597, 0.165, 0.894, 0.086, 0.009, 0.035, reader, 0.002)
    part(0.597, 0.147, 0.897, 0.078, 0.008, 0.301, reader, 0.003)
    part(0.597, 0.152, 0.902, 0.074, 0.009, 0.291, black, 0.004)
    part(0.597, 0.159, 1.123, 0.039, 0.004, 0.026, key, 0.001)
    for row in range(4):
        for col in range(3):
            part(
                0.597 + (col - 1) * 0.014,
                0.158,
                1.083 - row * 0.021,
                0.008,
                0.006,
                0.011,
                key,
                0.001,
            )
    bolt(0.597, 0.169, 0.913, 0.005)
    for ob in list(sc.objects)[reader_start:]:
        ob.location.z += 0.029
    part(0, 0.123, 0, 1.065, 0.093, 0.076, cast, 0.006)
    part(0, 0.172, 0.011, 1.02, 0.007, 0.051, black, 0.002)
    for j in range(16):
        x = -0.495 + j * 0.062
        plate(
            "Sill marking",
            [(x + 0.029, 0.015), (x + 0.058, 0.015), (x + 0.029, 0.058), (x, 0.058)],
            0.177,
            0.002,
            yellow,
            0.0005,
        )

    start = len(sc.objects)
    for side in (-1, 1):

        def panel(points, z, depth, m):
            plate(
                "Pressed leaf", [(side * x, h) for x, h in points], z, depth, m, 0.002
            )

        panel(
            [
                (0.002, 0.066),
                (0.473, 0.066),
                (0.521, 0.132),
                (0.521, 1.75),
                (0.389, 1.97),
                (0.002, 1.97),
            ],
            0.105,
            0.042,
            cast,
        )
        panel(
            [
                (0.002, 0.076),
                (0.465, 0.076),
                (0.51, 0.139),
                (0.51, 1.749),
                (0.386, 1.95),
                (0.002, 1.95),
            ],
            0.11,
            0.009,
            enamel,
        )
        panel(
            [
                (0.002, 0.085),
                (0.454, 0.085),
                (0.49, 0.143),
                (0.49, 1.735),
                (0.394, 1.899),
                (0.002, 1.899),
            ],
            0.114,
            0.005,
            dark,
        )
        panel(
            [
                (0.002, 0.089),
                (0.45, 0.089),
                (0.485, 0.145),
                (0.485, 1.733),
                (0.39, 1.891),
                (0.002, 1.891),
            ],
            0.118,
            0.005,
            enamel,
        )

        def inset(d):
            return [
                (0.002, 0.101),
                (0.345 - d, 0.101),
                (0.345 - d, 0.80),
                (0.44 - d, 0.964),
                (0.44 - d, 1.624),
                (0.347 - d, 1.784 - d),
                (0.002, 1.784 - d),
            ]

        panel(inset(0), 0.122, 0.006, cast)
        panel(inset(0.008), 0.126, 0.005, enamel)
        for x, h in [
            (0.456, 0.134),
            (0.456, 0.79),
            (0.453, 1.697),
            (0.39, 1.848),
            (0.192, 1.847),
        ]:
            bolt(side * x, 0.118, h)
        # Small flush access hatches above the kick rail.
        for bottom, top in [(0.127, 0.312), (0.319, 0.655)]:
            panel(
                [
                    (0.36, bottom),
                    (0.453, bottom),
                    (0.453, top - 0.026),
                    (0.428, top),
                    (0.36, top),
                ],
                0.121,
                0.004,
                enamel,
            )
            bolt(side * 0.432, 0.121, bottom + 0.021, 0.006)
        for h in (0.727, 1.005):
            part(side * 0.464, 0.119, h, 0.021, 0.005, 0.066, cast, 0.002)
            for dy in (0.014, 0.05):
                bolt(side * 0.464, 0.122, h + dy, 0.006)
        for h in (0.25, 0.594, 0.972, 1.63):
            part(side * 0.497, 0.111, h, 0.017, 0.007, 0.048, dark, 0.002)
            bolt(side * 0.497, 0.115, h + 0.025, 0.005)
    part(0, 0.123, 0.078, 0.005, 0.006, 1.888, black, 0.0004)
    sign = label(0, 0.128, 1.061, text, min(0.126, 1.32 / max(1, len(text))), ink)
    sign.data.offset = -0.00115
    sign.data.extrude = 0.0002
    sign.data.space_character = 1.05
    # Rounded glass and a second gasket inside the machined rim.
    window_start = len(sc.objects)
    h = 1.38
    loop = []
    for i, (x, y) in enumerate(
        [(0.111, 0.096), (-0.111, 0.096), (-0.111, -0.096), (0.111, -0.096)]
    ):
        for j in range(6):
            a = (i + j / 5) * pi / 2
            loop.append((x + 0.036 * cos(a), h + y + 0.036 * sin(a)))
    # Tinted laminated pane over the internal grille.
    part(0, 0.129, h - 0.115, 0.256, 0.003, 0.23, black, 0.001)
    inside = mat("Pressure door | view slit", (0.038, 0.088, 0.096), 0.16, 0.65, 0.19)
    for x in [-0.087, -0.027, 0.049, 0.092]:
        pipe((x, 0.131, h - 0.11), (x, 0.131, h + 0.11), 0.004, inside)
    glint = mat("Glass | reflected strip", (0.32, 0.68, 0.71), 0.24, 0.42, 2.3)
    for dh, length in [(-0.019, 0.043), (0.051, 0.098)]:
        part(-0.044, 0.134, h + dh, length, 0.002, 0.003, glint, 0.0004)
        part(-0.028, 0.135, h + dh, 0.017, 0.002, 0.006, signal, 0.0005)
    pipe((-0.033, 0.132, h - 0.106), (-0.033, 0.132, h + 0.105), 0.005, steel)
    pane = next(n for n in glass.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    pane.inputs["Transmission Weight"].default_value = 0.75
    pane.inputs["Base Color"].default_value = (0.017, 0.037, 0.043, 1)
    pane.inputs["Metallic"].default_value = 0.15
    nt = glass.node_tree
    # Off-axis cool reflection across the curved inspection glass.
    uv = nt.nodes.new("ShaderNodeTexCoord")
    axis = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(uv.outputs["Generated"], axis.inputs[0])
    shine = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(axis.outputs[0], shine.inputs[0])
    band = shine.color_ramp
    band.elements[0].color = band.elements[1].color = (0, 0, 0, 1)
    for pos, intensity in [
        (0.22, 0.003),
        (0.36, 0.091),
        (0.44, 0.028),
        (0.65, 0),
        (0.81, 0.021),
    ]:
        band.elements.new(pos).color = (
            intensity * 0.36,
            intensity * 0.84,
            intensity,
            1,
        )
    nt.links.new(shine.outputs[0], pane.inputs["Emission Color"])
    pane.inputs["Emission Strength"].default_value = 1
    mix = nt.nodes.new("ShaderNodeMixShader")
    transparent = nt.nodes.new("ShaderNodeBsdfTransparent")
    mix.inputs[0].default_value = 0.36
    nt.links.new(pane.outputs[0], mix.inputs[1])
    nt.links.new(transparent.outputs[0], mix.inputs[2])
    nt.links.new(
        mix.outputs[0],
        next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL").inputs[0],
    )
    plate("Safety glass", loop, 0.141, 0.005, glass, 0.001)
    bpy.ops.import_scene.gltf(filepath=library + "/inspection.glb")
    rim = next(o for o in bpy.context.selected_objects if o.type == "MESH")
    rim.data.materials.clear()
    rim.data.materials.append(cast)
    rim.parent = None
    rim.rotation_mode = "XYZ"
    rim.rotation_euler = (pi / 2, 0, 0)
    rim.scale = (1, 1, 0.66)
    rim.location = loc(0, 0.134, h)
    lip = rim.copy()
    lip.data = rim.data.copy()
    sc.collection.objects.link(lip)
    lip.data.materials[0] = steel
    lip.scale = (1.047, 1.047, 0.45)
    lip.location = loc(0, 0.128, h)
    seal = rim.copy()
    seal.data = rim.data.copy()
    sc.collection.objects.link(seal)
    seal.data.materials[0] = black
    seal.scale = (0.93, 0.93, 0.4)
    seal.location = loc(0, 0.137, h)
    for ob in list(sc.objects)[window_start:]:
        ob.scale.x *= 0.91
        if ob in (lip, rim, seal):
            ob.scale.y *= 0.91
        else:
            ob.scale.z *= 0.91
        ob.location.x *= 0.91
        ob.location.z = h + 0.91 * (ob.location.z - h)
    for ob in list(sc.objects)[first:]:
        unwrap(ob, enamel, cast)
    for ob in list(sc.objects)[start:]:
        ob["layer"] = "leaf"
