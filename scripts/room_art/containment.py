"""Tank Hall architecture and service equipment. Live vessels belong to Godot."""

from math import cos, pi, sin, tau

from geometry import mat, pipe
from orison import insignia
from overhaul import route
from research import Research


class TankHall(Research):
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
        super().__init__(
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
        )
        self.cast = self.finish(
            material(
                "Sealed containment",
                (0, 0),
                (0.66, 0.65, 0.56),
                (0.38, 0.6),
                0.001,
                0.205,
                0.28,
                image("wall"),
            ),
            (0.146, 0.148, 0.136),
            0.34,
        )
        self.iron = material(
            "Passivated steel",
            (0, 1),
            (0.296, 0.339, 0.321),
            (0.26, 0.45),
            0.00065,
            0.48,
            0.68,
        )
        self.duct = material(
            "Chilled return",
            (0, 1),
            (0.57, 0.655, 0.623),
            (0.25, 0.39),
            0.00041,
            0.57,
            0.53,
        )
        self.amber = mat("Maintenance lamp", (1, 0.49, 0.088), 0.31, 0, 3.8)
        self.sign = mat("Ivory paint", (0.42, 0.41, 0.335), 0.59, 0.08, 0.137)
        self.screen = mat("Phosphor", (0.19, 0.37, 0.354), 0.21, 0.36, 1.9)
        self.sheet = image("containment")
        for n in self.deckmat.node_tree.nodes:
            if n.type == "MIX_RGB" and n.blend_type == "MULTIPLY":
                n.inputs[2].default_value = (0.235, 0.219, 0.193, 1)
        self.pane = material(
            "Glass cover",
            (0, 1),
            (0.5, 0.63, 0.54),
            (0.182, 0.262),
            0.00009,
            0.49,
            0.52,
        )
        nt = self.pane.node_tree
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        mix = nt.nodes.new("ShaderNodeMixShader")
        mix.inputs[0].default_value = 0.21
        nt.links.new(
            nt.nodes.new("ShaderNodeBsdfTransparent").outputs[0], mix.inputs[1]
        )
        nt.links.new(out.inputs[0].links[0].from_socket, mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs[0])

    def floor_marks(self):
        return [
            ("spill", "floor", -2.78, 0, 2.38, 1.33, 1.76, 12, 0.63),
            ("spill", "floor", 3.41, 0, 2.11, 1.56, 1.6, 29, 0.55),
            ("spill", "floor", 2.69, 0, -1.03, 1.53, 1.29, -22, 0.42),
            ("gouge", "floor", -2.32, 0, -1.57, 0.82, 1.74, 16, 0.47),
        ]

    def wall(self, tag, L, H):
        p, g, b = self.p, self.iron, self.b
        p(0, -0.099, 0, L, 0.161, H, self.dark)
        n = round(L / 1.26)
        for i in range(n):
            x = L * ((i + 0.5) / n - 0.5)
            for h, t in ((0.09, 1.39), (1.58, 2.12), (3.8, 1.19)):
                p(x, -0.036, h, L / n - 0.012, 0.079, t, self.cast)
                for k in (-1, 1):
                    for y in (h + 0.066, h + t - 0.066):
                        pipe(
                            (x + k * (L / n / 2 - 0.068), 0, y),
                            (x + k * (L / n / 2 - 0.068), 0.012, y),
                            0.017,
                            g,
                        )
        for h in (0.06, 1.49, 3.72):
            p(0, 0.026, h, L, 0.093, 0.083, g)
            p(0, 0.079, h + 0.062, L, 0.021, 0.014, self.s)
        for x in (-L * 0.448, -L * 0.206, L * 0.206, L * 0.448):
            p(x, 0.047, 0, 0.256, 0.192, H, g)
            p(x, 0.153, 0.11, 0.166, 0.024, H - 0.21, self.dark)
            for j in range(5):
                p(x, 0.174, 0.26 + j, 0.243, 0.047, 0.045, self.duct)
        if tag == "North":
            p(0, 0.049, 1.63, 3.79, 0.084, 2.041, self.cast)
            insignia(0, 0.106, 2.92, 1.97, self.sign)
            self.label(0, 0.107, 2.026, "ORISON", 0.451, self.sign)
            for x in (-1.52, 1.56):
                p(x, 0.112, 0.131, 0.618, 0.074, 0.346, b)
                for j in range(7):
                    p(x, 0.158, 0.15 + j * 0.047, 0.59, 0.041, 0.016, g)

        elif tag in ("East", "West"):
            for h in (0.46, 1.32, 2.68, 2.79, 4.23):
                pipe((-L / 2, 0.112, h), (L / 2, 0.112, h), 0.037, g)
            for x in (-3.05, 0.47, 3.87):
                p(x, 0.186, 0.75, 0.66, 0.239, 1.16, g)
                p(x, 0.313, 0.794, 0.58, 0.033, 1.06, self.duct)
                p(x, 0.343, 1.27, 0.41, 0.046, 0.33, b)
                self.plate(x, 0.37, 1.435, 0.363, 0.27, (317, 423, 335, 438))
                for j in range(4):
                    p(x - 0.182 + j * 0.116, 0.362, 1.073, 0.067, 0.053, 0.08, b)
                p(x, 0.34, 1.707, 0.16, 0.031, 0.048, self.amber)
                for j in range(3):
                    u = x - 0.2 + j * 0.138
                    route(
                        [
                            (u, 0.195, 0.84),
                            (u, 0.195, 0.41),
                            (u + 0.06, 0.167, 0.29),
                            (u + 0.301, 0.134, 0.22),
                        ],
                        0.023,
                        b,
                    )
        else:
            for x in (-3.61, 3.61):
                for i in range(3):
                    pipe(
                        (x + 0.139 * i, 0.119, 0),
                        (x + 0.139 * i, 0.119, H),
                        0.057,
                        self.duct,
                    )
            self.label(0, 0.028, 2.836, "CONTAINMENT    /    04", 0.135, self.ink)

    def monitor_cart(self, x, z):
        p = self.p
        for k in (-1, 1):
            for a in (-1, 1):
                u, v = x + k * 0.275, z + a * 0.193
                pipe((u, v, 0.079), (u, v, 0.918), 0.016, self.s)
                pipe((u - 0.031, v, 0.061), (u + 0.031, v, 0.061), 0.061, self.b)
        for h in (0.157, 0.49, 0.826):
            p(x, z, h, 0.595, 0.433, 0.039, self.duct)
            p(x, z + 0.211, h, 0.58, 0.032, 0.069, self.iron)
        p(x, z, 0.872, 0.419, 0.319, 0.307, self.s, 0.022)
        p(x, z + 0.166, 0.91, 0.362, 0.025, 0.233, self.b)
        self.plate(x, z + 0.182, 1.025, 0.313, 0.189, (315, 423, 334, 438))
        p(x, z, 0.212, 0.412, 0.331, 0.213, self.iron)
        self.bottles(x - 0.23, z, 0.531, 4, 0.13)
        route(
            [
                (x + 0.221, z + 0.156, 1.02),
                (x + 0.321, z + 0.179, 0.963),
                (x + 0.368, z + 0.218, 0.577),
                (x + 0.329, z + 0.186, 0.503),
                (x + 0.24, z + 0.184, 0.604),
            ],
            0.012,
            self.b,
        )

    def trench(self, w, length):
        p, g, b = self.p, self.iron, self.b
        p(0, 0, -0.715, w, 0.001 + length, 0.061, b)
        for k in (-1, 1):
            p(k * (w / 2 - 0.025), 0, -0.68, 0.084, length, 0.663, g)
            for j, r in enumerate((0.047, 0.098, 0.067, 0.117, 0.042, 0.076, 0.024)):
                x = k * (0.128 + j * 0.178)
                y = -0.318 - 0.108 * (j % 2)
                pipe(
                    (x, -length / 2, y),
                    (x, length / 2, y),
                    r,
                    self.duct if j % 3 else self.c,
                )
                for i in range(-3, 4):
                    z = i * 1.52 + 0.24 * (j % 2)
                    pipe((x, z, y), (x, z + 0.056, y), r + 0.018, self.s)
            p(k * (w / 2 - 0.071), 0, -0.107, 0.023, length, 0.014, self.screen)
            for i in (-3, -1, 1, 3):
                p(k * 0.524, i, -0.548, 0.779, 0.056, 0.022, self.screen)
        n = 10
        for i in range(n):
            z = (i + 0.5) * length / n - length / 2
            for k in (-1, 1):
                p(
                    k * w * 0.25,
                    z,
                    -0.022,
                    w / 2 - 0.051,
                    length / n - 0.05,
                    0.019,
                    self.pane,
                    0.004,
                )
                for j in (-1, 1):
                    x = k * (w / 2 - 0.122)
                    pipe(
                        (x, z + j * 0.44, -0.007),
                        (x, z + j * 0.44, 0.001),
                        0.012,
                        self.s,
                    )
            p(0, z - length / n / 2, -0.088, w, 0.068, 0.091, self.duct)
            for k in (-1, 1):
                for x in (0.064, w / 2 - 0.117):
                    pipe(
                        (k * x, z - length / n / 2, 0.002),
                        (k * x, z - length / n / 2, 0.006),
                        0.014,
                        self.s,
                    )
            p(0, z, -0.58, w, 0.061, 0.092, self.iron)
        p(0, length / 2, -0.088, w, 0.057, 0.091, g)
        p(0, 0, -0.088, 0.062, length, 0.092, self.duct)
        for k in (-1, 1):
            p(k * w / 2, 0, -0.041, 0.119, length, 0.047, g)
            p(k * (w / 2 + 0.102), 0, 0.001, 0.099, length, 0.004, b)
            for j in range(158):
                p(
                    k * (w / 2 + 0.102),
                    (j - 78.5) * length / 158,
                    0.005,
                    0.112,
                    0.025,
                    0.005,
                    self.duct,
                    0,
                )

    def deck(self, cx, cz, X, Z, H):
        p, g, b = self.p, self.iron, self.b
        # The two tile runs meet the outer stainless rails.
        for k in (-1, 1):
            self.tile_floor(k * 3.295, 0.66, 3.48, 12.76, 0.44)
        self.tile_floor(0, -5.04, 3.08, 1.43, 0.44)
        p(0, 0, H, 2 * X, 2 * Z, 0.143, self.dark)
        p(0, 6.661, -0.115, 3.086, 2, 0.112, g)
        for i in range(-8, 9):
            x = i * 0.257
            r = (0.059, 0.087, 0.11)[i % 3]
            pipe((x, -Z, H - 0.182), (x, Z, H - 0.182), r, self.duct if i % 2 else g)
            for j in (-4.65, -2.14, 0.837, 3.91):
                pipe((x, j, H - 0.182), (x, j + 0.091, H - 0.182), r + 0.022, b)
        for k in (-1, 1):
            for x, r in ((2.43, 0.18), (2.83, 0.153), (3.23, 0.109), (4.57, 0.177)):
                pipe((x * k, -Z, H - 0.278), (x * k, Z, H - 0.278), r, self.iron)
            for j in range(6):
                x = k * (1.365 + 0.061 * j)
                pipe((x, -Z, H - 0.375), (x, Z, H - 0.375), 0.022, b)
        for j in range(-3, 4):
            z = j * 1.558
            p(0, z, H - 0.502, 7.88, 0.113, 0.11, g)
            for k in (-1, 1):
                p(k * 2.235, z, H - 0.449, 0.083, 0.194, 0.458, self.duct)
        # Loose service hoses sit outside the central walking line.
        for k in (-1, 1):
            route(
                [
                    (
                        k * (3.25 + 0.926 * cos(j * 0.096)),
                        4.711 + 0.86 * sin(j * 0.096),
                        0.032,
                    )
                    for j in range(52)
                ],
                0.029,
                b,
            )
            for x, z in [(2.66, 2.4), (2.83, -1.23)]:
                for j in range(4):
                    self.p(
                        k * x + 0.044 * j,
                        z + 0.06 * j,
                        0.003 + 0.001 * j,
                        0.127,
                        0.218,
                        0.001,
                        self.ink,
                    ).rotation_euler.z = 0.4 * j
        for k, z in [(-1, 3.62), (1, 3.87), (1, -1.17), (-1, -2.28)]:
            route(
                [
                    (
                        k * (3.25 + 0.97 * cos(j * 0.128)),
                        z + 0.55 * sin(j * 0.128),
                        0.025,
                    )
                    for j in range(42)
                ],
                0.025,
                b,
            )
        for x, z in [(-2.51, 2.65), (2.391, -0.42), (-2.31, -3.69)]:
            self.tray(x, z, 0.004, "probes")
        pipe((-3.05, 0.92, 0.113), (-2.31, 0.731, 0.113), 0.11, self.duct)
        pipe((-2.31, 0.731, 0.113), (-2.233, 0.711, 0.113), 0.051, g)

    def furnish(self, prop):
        name = prop["name"]
        x, _h, z = prop["pos"]
        w, t, d = prop["size"]
        start = len(self.sc.objects)
        if name == "glass_floor":
            self.trench(w, d)
        elif name.startswith("scope_"):
            self.monitor_cart(0, 0)
        elif prop.get("vessel"):
            for a, r, m in [
                (0, 0.948, self.iron),
                (0.084, 0.91, self.duct),
                (0.147, 0.877, self.b),
                (0.211, 0.854, self.iron),
                (0.316, 0.805, self.duct),
            ]:
                pipe((0, 0, a), (0, 0, min(t, a + 0.103)), r, m)
            for j in range(8):
                idx = len(self.sc.objects)
                self.p(0, 0.906, 0.004, 0.293, 0.311, 0.257, self.iron, 0.029)
                self.p(0, 1.056, 0.067, 0.21, 0.023, 0.118, self.duct)
                self.p(0, 0.917, 0.254, 0.178, 0.239, 0.027, self.s)
                for k in (-1, 1):
                    pipe(
                        (k * 0.07, 0.981, 0.268),
                        (k * 0.07, 0.981, 0.296),
                        0.019,
                        self.b,
                    )
                self.group(idx, 0, 0, j * tau / 8, "shoe")
            for y, r, tall, m in [
                (4.56, 0.826, 0.44, self.iron),
                (4.49, 0.738, 0.12, self.duct),
                (4.37, 0.59, 0.16, self.b),
                (3.799, 0.413, 0.59, self.iron),
                (3.706, 0.505, 0.108, self.duct),
            ]:
                pipe((0, 0, y), (0, 0, y + tall), r, m)
            for j in range(8):
                u, v = 0.475 * cos(j * tau / 8), 0.475 * sin(j * tau / 8)
                pipe((u, v, 3.76), (u, v, 4.51), 0.031, self.s)
            for k in (-1, 1):
                route(
                    [
                        (
                            k * (0.288 + 0.61 * sin(pi * j / 24)),
                            0.12 + 0.115 * j / 24,
                            4.69 - 1.467 * sin(pi * j / 30),
                        )
                        for j in range(25)
                    ],
                    0.042,
                    self.b,
                )
        else:
            return name == "feeds"
        self.group(start, x, z, 0, name)
        return True
