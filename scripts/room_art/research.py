"""Lazaret research suite. Local coordinates are x, z, height in metres."""

from math import cos, pi, sin, tau
from random import Random

from checkpoint import Checkpoint
from geometry import loc, make, mat, pipe, slab
from materials import incidents
from mathutils import Matrix
from orison import insignia
from overhaul import route


class Research(Checkpoint):
    def __init__(
        self,
        sc,
        spec,
        library,
        part,
        group,
        image,
        label,
        material,
        wall,
        steel,
        gun,
        black,
        bronze,
        yellow,
    ):
        self.sc, self.spec, self.p, self.group, self.label = (
            sc,
            spec,
            part,
            group,
            label,
        )
        self.s, self.g, self.b, self.c, self.y = steel, gun, black, bronze, yellow
        self.rng = Random(53)
        self.sheet = image("biolab")
        self.s = self.finish(
            material(
                "Rolled alloy",
                (0, 1),
                (0.89, 0.97, 1),
                (0.29, 0.44),
                0.00019,
                0.76,
                0.65,
            ),
            (0.227, 0.238, 0.239),
            0.27,
        )
        self.cast = self.finish(
            material(
                "Wall liner",
                (0, 0),
                (0.78, 0.78, 0.72),
                (0.46, 0.61),
                0.00032,
                0.23,
                0.12,
                image("wall"),
            ),
            (0.209, 0.217, 0.202),
            0.18,
        )
        self.pale = self.finish(
            material(
                "Enamel",
                (0, 0),
                (1.05, 1.08, 1.02),
                (0.31, 0.48),
                0.00023,
                0.49,
                0.21,
                image("wall"),
            ),
            (0.32, 0.335, 0.319),
            0.23,
        )
        self.dark = material(
            "Service void", (1, 0), (0.17, 0.18, 0.18), (0.4, 0.65), 0.00058, 0.33, 0.31
        )
        if spec["id"] == "lz_research":
            incidents(
                self.cast,
                [
                    ("gouge", "east", 7.53, 0.61, -2.36, 1.76, 0.46, 13, 0.63),
                    ("gouge", "north", -1.38, 1.16, -5.9, 0.68, 0.81, 26, 0.41),
                    ("spray", "east", 7.53, 0.91, -3.22, 0.93, 0.84, 0, 0.53),
                ],
                image("outbreak"),
            )
        # Worn stainless work surfaces. Reduce the contrast of the metal grain
        # and project stains only around the actual work and injury positions.
        self.worktop = material(
            "Brushed preparation surface",
            (0, 1),
            (0.89, 0.926, 0.928),
            (0.31, 0.52),
            0.00029,
            1.08,
            0.38,
        )
        nt = self.worktop.node_tree
        base = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs[
            "Base Color"
        ]
        blend = nt.nodes.new("ShaderNodeMixRGB")
        blend.inputs[0].default_value = 0.49
        blend.inputs[2].default_value = (0.235, 0.242, 0.226, 1)
        nt.links.new(base.links[0].from_socket, blend.inputs[1])
        nt.links.new(blend.outputs[0], base)
        marks = []
        for prop in spec["props"]:
            if not prop["name"].startswith("bench_"):
                continue
            i = int(prop["name"][-1])
            x, _, z = prop["pos"]
            h = prop["size"][1]
            marks.append(
                ("gouge", "floor", x - 0.446, h, z - 0.421, 0.51, 0.76, i * 49, 0.57)
            )
            if i == 2:
                marks.extend(
                    [
                        (
                            "pool",
                            "floor",
                            x + 0.428,
                            h,
                            z - 0.227,
                            0.68,
                            0.59,
                            22,
                            0.95,
                        ),
                        ("spray", "floor", x + 0.41, h, z - 0.188, 1.1, 1.37, 36, 0.94),
                    ]
                )
            if i in (0, 3):
                k = 1 if i == 0 else -1
                marks.append(
                    (
                        "spill",
                        "floor",
                        x + k * 0.431,
                        h,
                        z + k * 0.941,
                        0.644,
                        0.723,
                        -22,
                        0.71,
                    )
                )
        incidents(self.worktop, marks, image("outbreak"))
        self.deckmat = mat("Vitrified tile", (0.15, 0.15, 0.15), 0.47, 0.04)
        nt = self.deckmat.node_tree
        bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image("clinical_tiles")
        tint = nt.nodes.new("ShaderNodeMixRGB")
        tint.blend_type = "MULTIPLY"
        tint.inputs[0].default_value = 1
        tint.inputs[2].default_value = (0.264, 0.271, 0.266, 1)
        nt.links.new(tex.outputs[0], tint.inputs[1])
        nt.links.new(tint.outputs[0], bs.inputs["Base Color"])
        # Derive the recessed joint and matte grout from the supplied image.
        mask = nt.nodes.new("ShaderNodeMapRange")
        mask.inputs[1].default_value = 0.18
        mask.inputs[2].default_value = 0.48
        nt.links.new(tex.outputs[0], mask.inputs[0])
        bump = nt.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.45
        bump.inputs["Distance"].default_value = 0.002
        nt.links.new(mask.outputs[0], bump.inputs["Height"])
        nt.links.new(bump.outputs[0], bs.inputs["Normal"])
        gloss = nt.nodes.new("ShaderNodeMapRange")
        gloss.inputs[3].default_value = 0.72
        gloss.inputs[4].default_value = 0.438
        nt.links.new(mask.outputs[0], gloss.inputs[0])
        nt.links.new(gloss.outputs[0], bs.inputs["Roughness"])
        self.red = mat("Interlock", (1, 0.046, 0.017), 0.23, 0, 9)
        self.cyan = mat("Radiography", (0.42, 0.81, 1), 0.2, 0, 3.8)
        self.tube = mat("Daylight", (0.81, 0.94, 1), 0.23, 0, 6)
        self.ink = mat("Paper", (0.57, 0.53, 0.45), 0.66)
        self.edge = mat("Fissure", (0.45, 0.58, 0.61), 0.35, 0.2, 0.17)
        self.glass = mat("Tint", (0.054, 0.128, 0.145), 0.14, 0.36)
        self.resin = mat("Fixative", (0.113, 0.06, 0.008), 0.144, 0.25)
        self.blood = mat("Rust", (0.063, 0.006, 0.003), 0.39)
        self.bag = mat("Polythene", (0.017, 0.024, 0.022), 0.32, 0.19)
        self.blue = mat("Cobalt", (0.017, 0.094, 0.156), 0.37)
        incidents(
            self.deckmat,
            self.floor_marks()
            if hasattr(self, "floor_marks")
            else [
                ("gouge", "floor", 4.87, -0.001, -1.04, 1.11, 1.86, 31, 0.49),
                ("gouge", "floor", -1.64, 0, 4.52, 1.23, 0.74, 72, 0.51),
                ("spill", "floor", 0.45, 0, 3.83, 2, 1.76, 33, 1),
                ("pool", "floor", -2.34, 0, 3.6, 0.79, 0.68, 17, 0.92),
                ("spray", "floor", -2, 0, 3.41, 1.63, 1.12, -29, 0.95),
                ("spill", "floor", 6.31, 0, 2.6, 1.4, 2.19, 7, 0.95),
            ],
            image("outbreak"),
        )

    @staticmethod
    def finish(stock, tint, amount):
        """Keep most of the enamel intact. Favour the edge around each panel."""
        nt = stock.node_tree
        bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")

        def op(kind, a, b):
            node = nt.nodes.new("ShaderNodeMath")
            node.operation = kind
            for i, value in enumerate((a, b)):
                if isinstance(value, float):
                    node.inputs[i].default_value = value
                else:
                    nt.links.new(value, node.inputs[i])
            return node.outputs[0]

        xyz = nt.nodes.new("ShaderNodeSeparateXYZ")
        nt.links.new(
            nt.nodes.new("ShaderNodeTexCoord").outputs["Generated"], xyz.inputs[0]
        )
        base = bs.inputs["Base Color"]
        blend = nt.nodes.new("ShaderNodeMixRGB")
        blend.inputs[1].default_value = (*tint, 1)
        nt.links.new(base.links[0].from_socket, blend.inputs[2])
        z = xyz.outputs[2]
        rim = op("MAXIMUM", z, op("SUBTRACT", 1.0, z))
        weight = op("ADD", amount, op("MULTIPLY", 0.63, op("POWER", rim, 18.0)))
        nt.links.new(weight, blend.inputs[0])
        nt.links.new(blend.outputs[0], base)
        return stock

    def door(self, text):
        p, g, b = self.p, self.g, self.b
        led = self.red if "TANK" in text.upper() else self.cyan
        # The compiler uses the backing transform for the 1.4 x 2.3 m portrait.
        anchor = p(0, 0.055, 0, 1.354, 0.11, 2.08, b)
        anchor["layer"] = "backing"
        anchor.scale = (1.2, 1, 1.225)
        for k in (-1, 1):
            p(0.752 * k, 0.106, 0, 0.148, 0.19, 2.37, g, 0.026)
            pipe((0.757 * k, 0.115, 2.31), (0.596 * k, 0.115, 2.474), 0.097, g)
            for h in (0.18, 0.83, 1.78, 2.19):
                p(0.75 * k, 0.212, h, 0.162, 0.042, 0.093, self.s)
                pipe((0.75 * k, 0.23, h + 0.046), (0.75 * k, 0.25, h + 0.046), 0.022, b)
            start = len(self.sc.objects)
            p(0.333 * k, 0.122, 0, 0.654, 0.07, 2.329, self.s, 0.024)
            for h, t in ((0.09, 0.73), (0.937, 0.89), (1.92, 0.289)):
                p(0.335 * k, 0.162, h, 0.537, 0.014, t, b, 0.009)
                p(0.335 * k, 0.174, h + 0.017, 0.5, 0.018, t - 0.034, g, 0.008)
            pipe((0.048 * k, 0.195, 1.29), (0.573 * k, 0.195, 1.86), 0.064, self.s)
            p(0.335 * k, 0.211, 1.04, 0.55, 0.045, 0.235, g)
            for rad, dx, m in (
                (0.104, 0.24, b),
                (0.077, 0.27, self.c),
                (0.041, 0.28, self.s),
            ):
                pipe((0.33 * k, 0.23, 1.16), (0.33 * k, dx, 1.16), rad, m)
            for ob in list(self.sc.objects)[start:]:
                ob["layer"] = "leaf"
        p(0, 0.136, 2.326, 1.271, 0.16, 0.22, g, 0.027)
        self.label(0, 0.221, 2.426, text, 0.095, self.ink)
        p(0, 0.111, 2.6, 0.86, 0.158, 0.147, b)
        p(0, 0.203, 2.632, 0.716, 0.042, 0.082, led)
        p(-1, 0.117, 1.07, 0.21, 0.17, 0.34, g)
        p(-1, 0.206, 1.3, 0.15, 0.02, 0.057, led)
        for i in range(3):
            for j in range(3):
                p(
                    -1 + 0.046 * (i - 1),
                    0.21,
                    1.11 + 0.05 * j,
                    0.034,
                    0.02,
                    0.033,
                    self.s,
                )

    def manifold(self):
        p, g, b = self.p, self.g, self.b
        for i, control in enumerate(
            m for m in self.spec["meshes"] if m["type"] == "coolant_lever"
        ):
            x, h, z = control["pos"]
            z += 5.9
            for k in (-1, 1):
                u = x + k * 0.237
                y = 3.12 + i * 0.32 + k * 0.072
                route(
                    [
                        (u, 0.128, 0),
                        (u, 0.128, y - 0.17),
                        (u - 0.045, 0.128, y - 0.06),
                        (u - 0.17, 0.128, y),
                        (-7.52, 0.128, y),
                    ],
                    0.064,
                    self.s if k == 1 else g,
                )
                for a in (0.28, 0.58, 2.12, 2.73):
                    pipe((u, 0.128, a), (u, 0.128, a + 0.059), 0.086, self.c)
            p(x, z - 0.153, h - 0.56, 0.772, 0.224, 1.38, g, 0.032)
            p(x, z - 0.06, h - 0.523, 0.702, 0.046, 1.303, self.s)
            for k in (-1, 1):
                u = x + k * 0.204
                for d, r, m in (
                    (0.016, 0.113, b),
                    (0.036, 0.094, self.c),
                    (0.047, 0.077, self.ink),
                ):
                    pipe((u, z - 0.038, h + 0.57), (u, z + d, h + 0.57), r, m)
                pipe(
                    (u, z + 0.05, h + 0.57),
                    (u + 0.05 * k, z + 0.05, h + 0.601),
                    0.007,
                    b,
                )
                for a in (-0.441, 0.705):
                    pipe(
                        (x + 0.304 * k, z - 0.04, h + a),
                        (x + 0.304 * k, z - 0.018, h + a),
                        0.016,
                        b,
                    )
            p(x, z - 0.018, h + 0.45, 0.137, 0.025, 0.248, b)
            self.label(
                x, z + 0.004, h + 0.565, control["id"][-1].upper(), 0.159, self.ink
            )
            for k in (-1, 1):
                p(x + k * 0.271, z - 0.02, h - 0.375, 0.064, 0.043, 0.746, g)
                for j in range(6):
                    p(
                        x + k * 0.271,
                        z + 0.004,
                        h - 0.32 + 0.121 * j,
                        0.043,
                        0.012,
                        0.018,
                        self.y,
                    )
            self.label(x, z - 0.015, h - 0.467, "BYPASS", 0.063, b)

    def wall(self, tag, L, H):
        p, g, b = self.p, self.g, self.b
        p(0, -0.078, 0, L, 0.135, H, self.dark)
        n = round(L / 1.26)
        for j in range(n):
            x = L * ((j + 0.5) / n - 0.5)
            for h in (0.18, 2.967):
                for k in (-1, 1):
                    pipe(
                        (x + k * (L / n / 2 - 0.056), 0.005, h),
                        (x + k * (L / n / 2 - 0.056), 0.014, h),
                        0.014,
                        g,
                    )
            p(x, -0.018, 0.116, L / n - 0.004, 0.048, 2.92, self.cast, 0.002)
        p(0, 0.019, 0, L, 0.052, 0.129, g)
        p(0, 0.012, 3.015, L, 0.026, 0.032, self.s)
        for y in (3.15, 3.21, 3.27):
            pipe((-L / 2, 0.048, y), (L / 2, 0.048, y), 0.018, b)
        if tag == "North":
            self.manifold()
        elif tag == "West":
            x = 0.52
            insignia(x, 0.07, 2.451, 1.18, self.cyan)
            self.label(x, 0.074, 1.93, "ORISON", 0.257, self.cyan)
            self.label(x, 0.072, 1.724, "ADVANCED BIOENGINEERING", 0.071, self.cyan)
            for k, uv in [(-1, (457, 254, 495, 297)), (1, (335, 246, 364, 303))]:
                p(x + k * 1.152, 0.061, 1.69, 0.67, 0.092, 1.08, b)
                self.plate(x + k * 1.152, 0.113, 2.23, 0.599, 0.946, uv)
        elif tag == "East":
            p(-3, 0.049, 0.95, 3.26, 0.082, 1.98, g)
            p(-3, 0.096, 1.04, 3.09, 0.036, 1.79, self.glass)
            for k in (-1, 1):
                p(-3 + k * 0.86, 0.116, 1.04, 0.034, 0.023, 1.79, g)
                self.crack(-3 + k * 0.89, 0.14, 1.61, 0.456)
            p(-3, 0.121, 2.33, 2.94, 0.014, 0.028, self.edge)
            self.label(-3, 0.146, 1.225, "ISOLATION   /   04", 0.079, self.edge)
            self.crack(-2.51, 0.132, 1.93, 0.74)
            for i in range(3):
                pipe(
                    (-3.6 + i * 0.09, 0.14, 1.59),
                    (-3.84 + i * 0.12, 0.14, 2.23),
                    0.013,
                    self.blood,
                )
        else:
            for x in (-5.85, -2, 2, 5.86):
                p(x, 0.054, 1.4, 2.91, 0.094, 1.19, g)
                for i in range(4):
                    p(x - 0.984 + i * 0.655, 0.109, 1.45, 0.64, 0.035, 1.08, self.pale)
                    p(x - 1.19 + i * 0.655, 0.148, 1.55, 0.026, 0.067, 0.29, b)
                p(x, 0.04, 1.104, 1.22, 0.029, 0.192, g)
                self.label(
                    x, 0.062, 1.2, "BIOLOGICAL STORAGE    /    04", 0.076, self.ink
                )

    def tile_floor(self, cx, cz, width, depth, pitch=0.59):
        # One continuous mesh, independent loops for each tile in the 5x5 atlas.
        from math import ceil

        rng = Random(104)
        verts, faces, uvs = [], [], []
        nx, nz = ceil(width / pitch), ceil(depth / pitch)
        prev = {}
        for i in range(nx):
            for j in range(nz):
                avoid = {prev.get((i - 1, j)), prev.get((i, j - 1))}
                k = rng.choice([t for t in range(25) if t not in avoid])
                prev[i, j] = k
                rotate = rng.randrange(4)
                corners = [(0, 0), (1, 0), (1, 1), (0, 1)]
                faces.append(tuple(range(len(verts), len(verts) + 4)))
                for a, (u, v) in enumerate(corners):
                    verts.append(
                        loc(
                            cx + (i + u - nx / 2) * pitch,
                            cz - (j + v - nz / 2) * pitch,
                            0,
                        )
                    )
                    x, y = corners[(a + rotate) % 4]
                    uvs.append(((k % 5 + x) / 5, (k // 5 + y) / 5))
        floor = make("Clinical tile", verts, faces, self.deckmat, 0)
        layer = floor.data.uv_layers.new()
        for loop, uv in zip(layer.data, uvs):
            loop.uv = uv

    def deck(self, cx, cz, X, Z, H):
        p, g, b, r = self.p, self.g, self.b, self.rng
        X, Z = X * 2, Z * 2
        self.tile_floor(cx, cz + 2, X + 5, Z + 4)
        p(cx, cz + 2, H, X, Z + 4, 0.13, self.dark)
        for x in (-6.25, -2.53, 2.7, 6.42):
            p(x, 0, H - 0.34, 0.54, Z, 0.36, g)
            for i in range(-5, 6):
                p(x, i, H - 0.369, 0.58, 0.057, 0.374, self.s)
            for j in range(3):
                pipe(
                    (x + 0.4 + 0.135 * j, -Z / 2, H - 0.175),
                    (x + 0.4 + 0.135 * j, Z / 2, H - 0.175),
                    0.058,
                    g if j else self.c,
                )
        for x in (-4.38, 0.22, 4.52):
            for z in (-2.46, 0.21, 2.76):
                h = 3.89
                for a in (-0.77, 0.77):
                    pipe((x + a, z, h), (x + a, z, H), 0.011, b)
                p(x, z, h, 1.87, 0.292, 0.097, g)
                for k in (-1, 1):
                    pipe(
                        (x - 0.86, z + k * 0.071, h - 0.023),
                        (x + 0.86, z + k * 0.071, h - 0.023),
                        0.036,
                        self.tube,
                    )
                if z < 0 and x == 0.22:
                    continue
                route(
                    [
                        (
                            x - 0.77 + 1.54 * i / 18,
                            z + 0.145,
                            h + 0.05 - 0.32 * sin(pi * i / 18),
                        )
                        for i in range(19)
                    ],
                    0.009,
                    b,
                )
        for x, z in [
            (-2, 3.04),
            (-4.22, 2.1),
            (3.4, -1.7),
            (-5.4, -4.32),
            (0.12, 3.9),
            (5.76, 3.6),
        ]:
            for j in range(8):
                p(
                    x + r.uniform(-0.6, 0.6),
                    z + r.uniform(-0.76, 0.76),
                    0.003 + j * 0.001,
                    0.18,
                    0.263,
                    0.001,
                    r.choice([self.ink, self.pale, self.cast]),
                    0,
                ).rotation_euler.z = r.random() * pi
        for i in range(37):
            x, z = r.choice([(-1.91, 3.8), (0.42, 3.14), (-4.27, -1.48), (5.7, 2.11)])
            x += r.uniform(-0.49, 0.49)
            z += r.uniform(-0.86, 0.86)
            a = r.random() * tau
            u, v = x + 0.115 * cos(a), z + 0.115 * sin(a)
            pipe(
                (x, z, 0.039),
                (u, v, 0.039),
                0.036,
                r.choice([self.pale, self.glass, self.blood]),
            )
            pipe(
                (u, v, 0.039),
                (u + 0.029 * cos(a), v + 0.029 * sin(a), 0.039),
                0.029,
                self.blue,
            )
        for j in range(62):
            x, z = (
                (6.76 - r.random() * 1.49, 2.37 + r.uniform(-1.32, 1.32))
                if j < 40
                else (0.32 + r.uniform(-0.77, 0.56), 3.7 + r.uniform(-0.71, 0.89))
            )
            slab(
                "Shards",
                [
                    (x, z),
                    (x + r.uniform(0.031, 0.163), z + 0.035),
                    (x + 0.02, z + r.uniform(0.02, 0.177)),
                ],
                0.012,
                0.006,
                r.choice([self.glass, self.s, self.edge]),
                b=0.001,
            )
        for x, z, a, d in [
            (0.41, 3.84, 0.42, 0.49),
            (0.08, 4.24, 0.23, 0.49),
            (-0.19, 4.64, 0.075, 0.29),
        ]:
            slab(
                "Fixative",
                [
                    (
                        x + a * r.uniform(0.65, 1.29) * cos(j * tau / 56),
                        z + d * r.uniform(0.72, 1.27) * sin(j * tau / 56),
                    )
                    for j in range(56)
                ],
                0.002,
                0.003,
                self.resin,
                b=0,
            )
        pipe((0.37, 3.31, 0.192), (0.63, 3.91, 0.192), 0.167, self.glass)
        for i in (0, 0.05, 0.53, 0.58):
            x, z = 0.37 + 0.4 * i, 3.31 + 0.92 * i
            pipe(
                (x, z, 0.192),
                (x + 0.019, z + 0.044, 0.192),
                0.191,
                self.s if i in (0, 0.58) else b,
            )

    def bottles(self, x, z, h, n, dx, dz=0):
        r = self.rng
        for j in range(n):
            if r.random() < 0.26:
                continue
            u, v = (
                x + j * dx + r.uniform(-0.026, 0.026),
                z + j * dz + r.uniform(-0.038, 0.038),
            )
            m = r.choice([self.blue, self.blood, self.glass, self.pale, self.resin])
            a = r.uniform(0.019, 0.046)
            t = r.uniform(0.064, 0.207)
            for y, q, rad, c in [
                (0, t, a, m),
                (0.23 * t, 0.68 * t, a + 0.001, self.ink),
                (
                    t,
                    t + 0.036,
                    a * 0.81,
                    r.choice([self.b, self.pale, self.blue, self.blood]),
                ),
            ]:
                pipe((u, v, h + y), (u, v, h + q), rad, c)

    def specimen(self, x, z):
        for h, t, r, m in [
            (0.92, 1.59, 0.195, self.resin),
            (0.92, 1.008, 0.224, self.g),
            (1, 1.034, 0.213, self.c),
            (1.54, 1.61, 0.216, self.s),
            (1.61, 1.64, 0.195, self.g),
        ]:
            pipe((x, z, h), (x, z, t), r, m)
        for j in range(12):
            a = tau * j / 12
            if j % 3 == 0:
                pipe(
                    (x + 0.199 * cos(a), z + 0.199 * sin(a), 1),
                    (x + 0.199 * cos(a), z + 0.199 * sin(a), 1.56),
                    0.009,
                    self.s,
                )
        for j in range(4):
            start = len(self.sc.objects)
            self.plate(0, 0.198, 1.285, 0.25, 0.49, (830, 397, 856, 442))
            self.group(start, x, z, j * pi / 2, "sample")

    def instrument(self, x, z):
        p = self.p
        p(x, z, 0.92, 0.283, 0.325, 0.061, self.s, 0.019)
        route(
            [
                (x, z - 0.063, 0.98),
                (x, z - 0.07, 1.19),
                (x + 0.156, z, 1.356),
                (x + 0.064, z + 0.075, 1.55),
            ],
            0.036,
            self.pale,
        )
        for a, h in [(0, 1.19), (0.156, 1.356), (0.064, 1.55)]:
            pipe((x + a, z - 0.079, h), (x + a, z + 0.095, h), 0.055, self.g)
            pipe((x + a, z + 0.095, h), (x + a, z + 0.112, h), 0.031, self.s)
        pipe((x + 0.064, z + 0.075, 1.55), (x - 0.023, z + 0.09, 1.386), 0.052, self.b)
        pipe((x - 0.023, z + 0.09, 1.386), (x - 0.086, z + 0.09, 1.274), 0.022, self.s)
        p(x, z + 0.075, 1.16, 0.19, 0.12, 0.021, self.b)

    def tray(self, x, z, h, kind):
        """Raised-lip steel trays with prepared slides, tubes or dismantled probes."""
        p = self.p
        p(x, z, h, 0.368, 0.449, 0.021, self.s, 0.009)
        p(x, z, h + 0.021, 0.341, 0.425, 0.003, self.bag)
        for k in (-1, 1):
            p(x + k * 0.179, z, h, 0.009, 0.45, 0.054, self.s)
            p(x, z + k * 0.22, h, 0.36, 0.009, 0.054, self.s)
        y = h + 0.024
        if kind == "slides":
            for j in range(5):
                a = z - 0.15 + 0.073 * j
                p(x - 0.041, a, y, 0.197, 0.061, 0.006, self.edge)
                p(x - 0.113, a, y + 0.006, 0.04, 0.055, 0.003, self.ink)
                pipe((x, a, y + 0.006), (x, a, y + 0.01), 0.019, self.blood)
            for k in (-1, 1):
                pipe(
                    (x + 0.087, z - 0.142, y + 0.009),
                    (x + 0.11 + k * 0.021, z + 0.154, y + 0.009),
                    0.007,
                    self.s,
                )
        elif kind == "probes":
            for j in range(3):
                u = x - 0.1 + 0.102 * j
                pipe(
                    (u, z - 0.126, y + 0.024),
                    (u + 0.031, z + 0.093, y + 0.024),
                    0.023,
                    self.s,
                )
                pipe(
                    (u + 0.031, z + 0.093, y + 0.024),
                    (u + 0.036, z + 0.165, y + 0.024),
                    0.008,
                    self.edge,
                )
                pipe(
                    (u, z - 0.164, y + 0.024),
                    (u, z - 0.104, y + 0.024),
                    0.028,
                    self.blue,
                )
            for k in (-1, 1):
                pipe(
                    (x + 0.146, z + k * 0.134, y),
                    (x + 0.146, z + k * 0.134, y + 0.033),
                    0.022,
                    self.c,
                )
        else:
            for j in range(4):
                for k in range(3):
                    a, b = x - 0.102 + k * 0.097, z - 0.149 + j * 0.098
                    pipe((a, b, y), (a, b, y + 0.125), 0.028, self.glass)
                    pipe((a, b, y + 0.092), (a, b, y + 0.13), 0.029, self.ink)
                    pipe(
                        (a, b, y + 0.13),
                        (a, b, y + 0.157),
                        0.03,
                        self.blood if j == 2 else self.blue,
                    )
            for t in (0.046, 0.098):
                p(x, z, y + t, 0.303, 0.383, 0.009, self.s)

    def bench_work(self, i):
        p = self.p
        rng = Random(87 + i)
        # One spill per affected station. Keep the end of the bench free for circulation.
        if i in (0, 3):
            x, z = (0.451, 0.91) if not i else (-0.446, -0.923)
            for j in range(2):
                route(
                    [
                        (
                            x + 0.126 * cos(a * 0.125) + j * 0.014,
                            z + 0.126 * sin(a * 0.125) + 0.042 * j,
                            0.922,
                        )
                        for a in range(43)
                    ],
                    0.0035,
                    self.resin,
                )
            for j in range(13):
                a, b = x + rng.uniform(-0.17, 0.179), z + rng.uniform(-0.216, 0.124)
                pipe(
                    (a, b, 0.921), (a, b, 0.923), rng.uniform(0.004, 0.023), self.resin
                )
        if i == 2:
            for j in range(8):
                z = -0.21 + rng.uniform(-0.16, 0.19)
                pipe(
                    (0.714, z, 0.919),
                    (0.714, z, 0.914 - rng.uniform(0.026, 0.231)),
                    rng.uniform(0.002, 0.009),
                    self.blood,
                )
        # Low items below the hanging shelves. Avoid the contact area under the body.
        self.tray(-0.435, -0.517, 0.92, ("slides", "probes", "tubes", "slides")[i])
        if i == 1:
            self.tray(-0.424, -1.167, 0.92, "tubes")
        elif i == 2:
            for j in range(3):
                p(
                    -0.421,
                    -1.119,
                    0.921 + 0.043 * j,
                    0.292,
                    0.441,
                    0.041,
                    self.blue if j == 0 else self.ink,
                ).rotation_euler.z = 0.12 * j
            p(-0.42, -1.079, 1.051, 0.193, 0.294, 0.022, self.b)
            p(-0.42, -1.079, 1.074, 0.167, 0.246, 0.004, self.glass)
        elif i == 3:
            pipe((-0.556, -1.272, 0.963), (-0.301, -1.179, 0.963), 0.043, self.resin)
            pipe((-0.303, -1.18, 0.963), (-0.251, -1.16, 0.963), 0.027, self.s)
            self.tray(0.413, -0.715, 0.92, "probes")
        if i in (0, 1, 3):
            # Service umbilical curling across the operator's side.
            route(
                [
                    (
                        -0.263 + 0.067 * sin(j * 0.39),
                        -0.29 + 0.026 * j,
                        0.931 + 0.01 * cos(j * 0.39),
                    )
                    for j in range(41)
                ],
                0.008,
                self.b,
            )
            for j in range(2):
                x = -0.598 + 0.088 * j
                pipe((x, -0.223, 0.936), (x + 0.04, 0.031, 0.936), 0.015, self.pale)
                pipe((x + 0.04, 0.031, 0.936), (x + 0.063, 0.099, 0.936), 0.006, self.s)
                pipe((x, -0.223, 0.936), (x, -0.26, 0.936), 0.017, self.blue)
        for j in range(4):
            x = -0.377 + 0.027 * j
            z = 1.167 + j * 0.041
            p(
                x, z, 0.921 + 0.005 * j, 0.291, 0.211, 0.004, self.ink
            ).rotation_euler.z = -0.19 + 0.105 * j
        p(-0.334, 1.285, 0.942, 0.174, 0.071, 0.003, self.blue)
        for j in range(3):
            pipe(
                (-0.566, 1.32, 0.924 + j * 0.029),
                (-0.566, 1.32, 0.951 + j * 0.029),
                0.075,
                self.s,
            )
        # Small end-of-bench centrifuge console, socket bank and hanging leads.
        p(0, -1.315, 0.92, 0.306, 0.17, 0.174, self.g)
        for k in range(4):
            pipe(
                (-0.099 + k * 0.065, -1.399, 1.032),
                (-0.099 + k * 0.065, -1.415, 1.032),
                0.019,
                self.c,
            )
        route(
            [
                (
                    -0.094 + 0.194 * j / 24,
                    -1.422 - 0.137 * sin(pi * j / 24),
                    1.032 - 0.354 * sin(pi * j / 24) ** 2,
                )
                for j in range(25)
            ],
            0.009,
            self.b,
        )
        for k in (-1, 1):
            for j in range(3):
                x = k * (0.701 - j * 0.002)
                a = rng.uniform(-1.25, 1.24)
                pipe((x, a, 0.919), (x, a + 0.111, 0.919), 0.002, self.edge)

    def island(self, i):
        p, b, g = self.p, self.b, self.g
        p(0, 0, 0.032, 1.23, 2.771, 0.141, g)
        p(0, 0, 0.142, 1.327, 2.832, 0.702, self.pale)
        p(0, 0, 0.839, 1.43, 2.95, 0.081, self.worktop, 0.013)
        self.bench_work(i)
        p(0, 0, 0.823, 1.432, 2.951, 0.022, b)
        for k in (-1, 1):
            for z in (-1.099, 1.099):
                for j in range(4):
                    p(
                        k * 0.687,
                        z - 0.175,
                        0.19 + j * 0.168,
                        0.007,
                        0.101,
                        0.042,
                        self.ink,
                    )
                    p(k * 0.691, z - 0.175, 0.209 + j * 0.168, 0.003, 0.067, 0.006, b)
                p(k * 0.65, z, 0.134, 0.042, 0.607, 0.681, g)
                for j in range(4):
                    p(k * 0.669, z, 0.142 + j * 0.168, 0.031, 0.581, 0.16, self.pale)
                    p(k * 0.699, z, 0.25 + j * 0.168, 0.042, 0.217, 0.022, g)
                p(0, z, 0.92, 0.064, 0.057, 0.756, self.s)
            p(k * 0.314, 1.425, 0.143, 0.61, 0.038, 0.655, self.pale)
            p(k * 0.059, 1.456, 0.58, 0.023, 0.024, 0.185, g)
        for h in (1.331, 1.62):
            p(0, 0, h, 0.391, 2.292, 0.046, self.s)
            self.bottles(0.041, -1.01, h + 0.046, 16, 0, 0.129)
            self.bottles(-0.09, -1.01, h + 0.046, 11, 0, 0.138)
            u = 0.79 if i % 2 else -0.68
            p(0, u, h + 0.046, 0.293, 0.277, 0.146, self.ink)
            p(0, u, h + 0.119, 0.297, 0.28, 0.036, self.blue)
            p(0, 0, h - 0.021, 0.321, 1.87, 0.017, self.edge)
        if i != 2:
            self.instrument(0.438, -0.31)
        if i % 2:
            self.instrument(0.487, -1.15)
        else:
            p(0.44, -0.92, 0.92, 0.35, 0.34, 0.08, self.g)
            for a in range(5):
                for j in range(3):
                    x, z = 0.31 + 0.061 * a, -1.02 + 0.094 * j
                    pipe((x, z, 1), (x, z, 1.13), 0.022, self.glass)
                    pipe((x, z, 1.13), (x, z, 1.153), 0.024, self.blood)
        route(
            [
                (0.54 + 0.066 * sin(tau * j / 15), 0.19 + 0.051 * j, 0.932)
                for j in range(16)
            ],
            0.008,
            b,
        )
        for j in range(3):
            u = 0.354 + 0.086 * j
            pipe((u, 0.11, 0.942), (u + 0.054, 0.31, 0.944), 0.014, self.s)
            pipe((u, 0.11, 0.942), (u - 0.014, 0.045, 0.944), 0.018, self.blood)
        start = len(self.sc.objects)
        p(0, 0, 0.924, 0.271, 0.199, 0.028, b)
        p(0, 0, 0.935, 0.056, 0.031, 0.243, g)
        p(0, 0, 1.036, 0.473, 0.043, 0.283, b)
        self.plate(0, 0.024, 1.177, 0.45, 0.254, (416, 348, 466, 372))
        self.group(start, 0.19, 0.695, pi / 2, "display")
        self.bottles(-0.48, 0.67, 0.92, 6, 0, 0.127)
        for j in range(5):
            p(
                0.442, 0.51, 0.925 + j * 0.004, 0.259, 0.175, 0.003, self.ink
            ).rotation_euler.z = self.rng.random() * 0.43
        if i in (0, 3):
            self.specimen(0.44, 1.133)
            if i == 0:
                self.specimen(-0.46, -1.12)
        else:
            p(0.44, 1.12, 0.92, 0.396, 0.42, 0.23, self.pale, 0.031)
            pipe((0.44, 1.12, 1.15), (0.44, 1.12, 1.209), 0.179, g)
            self.plate(0.44, 1.334, 1.06, 0.228, 0.119, (468, 389, 506, 410))
        p(-0.438, 0.22, 0.92, 0.213, 0.185, 0.049, g)
        p(-0.438, 0.22, 0.95, 0.056, 0.031, 0.29, g)
        p(-0.438, 0.22, 1.112, 0.483, 0.06, 0.298, b)
        self.plate(-0.438, 0.255, 1.262, 0.447, 0.253, (468, 389, 506, 410))
        p(-0.438, 0.49, 0.92, 0.432, 0.147, 0.024, b)

    def furnish(self, prop):
        p, g, b = self.p, self.g, self.b
        x, _h, z = prop["pos"]
        w, t, d = prop["size"]
        name = prop["name"]
        start = len(self.sc.objects)
        ang = 0
        if name.startswith("bench_"):
            self.island(int(name[-1]))
            if name == "bench_2":
                for ob in list(self.sc.objects)[start:]:
                    ob.matrix_world = (
                        Matrix.Diagonal((1, 1, t / 0.92, 1)) @ ob.matrix_basis
                    )
        elif name in ("hoods", "second_hood", "wash", "terminal"):
            ang = pi / 2
            p(0, 0, 0, d, w - 0.08, 0.909, self.cast)
            p(0, 0, 0.905, d, w, 0.044, self.worktop)
            for i in range(4):
                u = (i - 1.5) * d / 4
                p(u, w / 2 - 0.039, 0.089, d / 4 - 0.013, 0.045, 0.789, self.pale)
                p(u, w / 2, 0.661, 0.119, 0.039, 0.025, g)
            if name == "wash":
                self.bottles(-0.134, -0.16, 0.949, 3, 0.123)
                for k in (-1, 1):
                    for j in range(4):
                        u = k * 1.14
                        v = -0.154 + 0.102 * j
                        pipe((u, v, 0.949), (u, v, 1.09), 0.043, self.glass)
                        pipe((u, v, 1.083), (u, v, 1.101), 0.046, self.s)
            if name == "wash":
                for u in (-0.62, 0.62):
                    p(u, 0, 0.949, 0.813, 0.504, 0.008, b)
                    route(
                        [
                            (u, -0.28, 0.946),
                            (u, -0.28, 1.28),
                            (u, -0.035, 1.28),
                            (u, -0.035, 1.23),
                        ],
                        0.023,
                        self.s,
                    )
            elif name == "terminal":
                p(0, 0, 0.953, 0.084, 0.085, 0.38, g)
                p(0, 0.111, 1.105, 0.816, 0.09, 0.495, b)
                self.plate(0, 0.16, 1.35, 0.775, 0.446, (468, 389, 506, 410))
                p(0, 0.166, 0.95, 0.51, 0.14, 0.026, b)
            else:
                p(0, -0.331, 0.95, d, 0.11, 1.39, g)
                for k in (-1, 1):
                    p(k * (d / 2 - 0.041), 0, 0.95, 0.08, 0.738, 1.36, self.s)
                p(0, 0, 1.966, d, 0.79, 0.416, self.s)
                p(0, 0.396, 2, d - 0.122, 0.021, 0.111, g)
                for i in range(21):
                    p((i - 10) * 0.071, 0.411, 2.012, 0.033, 0.014, 0.078, b)
                p(0, 0, 1.932, d - 0.27, 0.17, 0.029, self.edge)
                p(0, -0.113, 2.38, 0.45, 0.481, 2.056, g)
                self.tray(
                    -0.525, 0.101, 0.949, "tubes" if name == "hoods" else "slides"
                )
                self.tray(0.225, 0.101, 0.949, "probes")
                for j in range(3):
                    pipe(
                        (0.584, 0.141, 0.949 + j * 0.049),
                        (0.584, 0.141, 0.996 + j * 0.049),
                        0.104,
                        self.s,
                    )
                self.bottles(-0.71, -0.147, 0.949, 10, 0.149)
                self.plate(0.34, -0.219, 1.295, 0.431, 0.287, (225, 351, 251, 376))
        elif name in ("stores", "fridges"):
            if name == "fridges":
                ang = -pi / 2
            width = d if ang else w
            p(0, -0.256, 0, width, 0.124, t, g)
            for k in (-1, 1):
                p(k * width / 2, 0, 0, 0.045, 0.663, t, self.s)
            p(0, 0, t - 0.039, width, 0.66, 0.041, self.s)
            for j in range(3):
                u = width * (j - 1) / 3
                p(u, -0.201, 0.21, width / 3 - 0.04, 0.049, t - 0.296, self.glass)
                for k in range(4):
                    p(u, 0, 0.22 + 0.392 * k, width / 3, 0.55, 0.033, self.s)
                    self.bottles(u - 0.243, 0.096, 0.253 + 0.392 * k, 5, 0.114)
                for k in (-1, 1):
                    p(
                        u + k * (width / 6 - 0.017),
                        0.274,
                        0.18,
                        0.039,
                        0.095,
                        t - 0.18,
                        g,
                    )
                    if ang:
                        p(
                            u + k * (width / 6 - 0.049),
                            0.25,
                            0.25,
                            0.019,
                            0.022,
                            1.55,
                            self.tube,
                        )
                p(u, 0.309, 0.79, 0.042, 0.058, 0.399, self.s)
                p(u, 0, 0, width / 3 - 0.009, 0.61, 0.221, self.s)
                for k in range(4):
                    p(u, 0.31, 0.043 + k * 0.041, width / 3 - 0.11, 0.023, 0.018, b)
                p(u, 0, t - 0.17, width / 3 - 0.009, 0.61, 0.17, self.pale)
                p(u, 0.312, t - 0.12, 0.268, 0.015, 0.062, self.cyan if ang else g)
            if ang:
                self.crack(0.067, 0.345, 1.29, 0.49)
                for k in (-1, 1):
                    for j in range(3):
                        p(
                            k * 0.72,
                            0.307,
                            0.44 + 0.395 * j,
                            0.578,
                            0.014,
                            0.032,
                            self.g,
                        )
            else:
                self.label(
                    0, 0.321, t - 0.085, "SPECIMEN     /     COLD STORE", 0.071, b
                )
        elif name == "gurney":
            p(0, 0, 0.802, w, d, 0.076, self.s)
            p(0, 0, 0.289, w - 0.15, d - 0.21, 0.035, g)
            for k in (-1, 1):
                for a in (-0.76, 0.76):
                    pipe((k * 0.294, a, 0.093), (k * 0.294, a, 0.82), 0.024, self.s)
                    pipe(
                        (k * 0.294 - 0.042, a, 0.086),
                        (k * 0.294 + 0.042, a, 0.086),
                        0.082,
                        b,
                    )
            verts = []
            for a, r in [
                (-0.93, 0.025),
                (-0.81, 0.16),
                (-0.63, 0.163),
                (-0.48, 0.302),
                (-0.21, 0.316),
                (0.06, 0.274),
                (0.48, 0.217),
                (0.83, 0.176),
                (0.94, 0.043),
            ]:
                for j in range(17):
                    q = j * pi / 16
                    verts.append(
                        loc(
                            r * cos(q),
                            a,
                            0.879 + r * sin(q) * self.rng.uniform(0.78, 1.12),
                        )
                    )
            make(
                "Recovery pouch",
                verts,
                [(j, j + 1, j + 18, j + 17) for j in range(136) if j % 17 != 16],
                self.bag,
                0.003,
            )
            route([(v[0], -v[1], v[2] + 0.006) for v in verts[8::17]], 0.008, self.s)
        else:
            return name in ("lever_plate", "terminal_screen")
        self.group(start, x, z, ang, name)
        return True
