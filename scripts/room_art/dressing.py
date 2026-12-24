"""Small, authored arrangements on surfaces. The room profile owns placement."""

import bpy
import random
from math import cos, sin, pi, radians
from geometry import loc, make, mat, pipe


def blanket(w, d, y, seed, fabric, sheet=None):
    # Draped sides, an uneven tuck at the pillow and compressed diagonal folds.
    verts, faces = [], []
    for j in range(53):
        v = j / 52
        for i in range(41):
            u = (i - 20) / 20
            ripple = sin(27 * v + 8 * u + seed) + 0.47 * cos(
                43 * v - 11 * u + sin(7 * u)
            )
            drop = max(0, abs(u) - 0.82)
            x = w * (u * 0.58 - (1 if u > 0 else -1) * drop * 0.53)
            z = d * (0.68 * v - 0.245) + 0.036 * sin(5 * u + seed) * (1 - v)
            high = (
                0.04
                + 0.014 * ripple
                + 0.012 * sin(13 * u + v * 5)
                + 0.004 * cos(31 * u + 63 * v)
            )
            verts.append(loc(x, z, y + high - drop * 1.04))
            a = len(verts) - 1
            if i and j:
                faces.append((a - 42, a - 1, a, a - 41))
    ob = make("Folded ward linen", verts, faces, fabric, 0)
    if sheet:
        texture = fabric.node_tree.nodes.new("ShaderNodeTexImage")
        texture.image = sheet
        shader = next(n for n in fabric.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        fabric.node_tree.links.new(texture.outputs[0], shader.inputs["Base Color"])
        layer = ob.data.uv_layers.new()
        # A separate swatch from each bed, preserving its original creases.
        for loop in ob.data.loops:
            j, i = divmod(loop.vertex_index, 41)
            u, v = i / 40, j / 52
            mid = (
                597 - 12 * v
                if seed < -3
                else 66 + 18 * v
                if seed > -1
                else 363 - 11 * v
            )
            layer.data[loop.index].uv = (
                (mid + (u - 0.5) * (85 - 17 * v)) / 640,
                (3 + 49 * v) / 360,
            )
    for poly in ob.data.polygons:
        poly.use_smooth = True
    ob.modifiers.new("Hem", "SOLIDIFY").thickness = 0.004


def populate(spec, entries, part, group, palette):
    scene = bpy.context.scene
    props = {p["name"]: p for p in spec["props"]}
    paper = mat("Old stock", (0.57, 0.51, 0.38), 0.88, 0)
    ink = mat("Carbon black", (0.026, 0.021, 0.017), 0.76, 0)
    rust = mat("Faded vermilion", (0.44, 0.063, 0.023), 0.74, 0)
    rubber = mat("Aged insulation", (0.021, 0.017, 0.013), 0.66, 0)
    steel, teal, dark = [palette[m] for m in ("steel", "teal", "dark")]

    def disc(x, z, y, r, t, m):
        pipe((x, z, y), (x, z, y + t), r, m)

    def form(x, z, y, a, shade):
        i = len(scene.objects)
        part(0, 0, 0, 0.207, 0.28, 0.001, shade, 0)
        part(-0.029, -0.111, 0.001, 0.109, 0.013, 0.0007, rust, 0)
        for j in range(9):
            part(
                -0.008,
                -0.068 + j * 0.019,
                0.001,
                0.125 + 0.033 * sin(j),
                0.004,
                0.0006,
                ink,
                0,
            )
        group(i, x, z, a, "invoice")
        for ob in list(scene.objects)[i:]:
            ob.location.z += y

    for idx, (kind, anchor, dx, dz, angle) in enumerate(entries):
        if anchor == "floor":
            x, z, y = dx, dz, 0.002
        else:
            p = props[anchor]
            if p.get("dynamic") or p.get("model"):
                raise ValueError(f"Static dressing needs a fixed support: {anchor}")
            x, y, z = p["pos"]
            x += dx
            z += dz
            y += p["size"][1] + 0.002
        rng = random.Random(spec["id"] + kind + str(idx))
        first = len(scene.objects)
        if kind in {"reports", "charts", "files"}:
            n = {"reports": 3, "charts": 2, "files": 5}[kind]
            for j in range(n):
                form(
                    rng.uniform(-0.135, 0.135),
                    rng.uniform(-0.108, 0.108),
                    j * 0.0025,
                    rng.uniform(-0.7, 0.7),
                    paper if j else teal,
                )
        elif kind == "spill":
            # Fired brass with the primer end picked out.
            for j in range(13):
                a, b = rng.uniform(-0.23, 0.23), rng.uniform(-0.15, 0.15)
                v = rng.random() * pi
                pipe(
                    (a, b, 0.008),
                    (a + 0.039 * cos(v), b + 0.039 * sin(v), 0.008),
                    0.007,
                    paper,
                )
                disc(a, b, 0, 0.008, 0.01, dark)
        elif kind in {"wire", "hoses", "leads"}:
            r = {"wire": 0.14, "hoses": 0.32, "leads": 0.19}[kind]
            prev = None
            for j in range(73):
                a = j * 0.245
                k = r * (1 - j / 155) + 0.014 * sin(a * 3)
                pt = (k * cos(a), k * 0.74 * sin(a), 0.012)
                if prev:
                    pipe(
                        prev,
                        pt,
                        0.013 if kind == "hoses" else 0.009,
                        rubber if kind != "leads" else rust,
                    )
                prev = pt
            for sign in (-1, 1):
                pipe(
                    (sign * r, 0, 0.014), (sign * r * 1.38, 0.088, 0.015), 0.012, rubber
                )
                part(sign * r * 1.4, 0.091, 0, 0.061, 0.035, 0.034, steel)
        elif kind in {"ceramics", "soup"}:
            for j in range(2 if kind == "ceramics" else 3):
                u = (j - 1) * 0.52
                if kind == "ceramics":
                    for k in range(5 + j * 3):
                        disc(u, 0, k * 0.018, 0.132, 0.016, paper)
                else:
                    disc(u, 0, 0, 0.157, 0.18 if j != 1 else 0.105, steel)
                    y0 = 0.18 if j != 1 else 0.105
                    disc(u, 0, y0, 0.167, 0.016, dark)
                    disc(u, 0, y0 + 0.016, 0.041, 0.035, rubber)
                    part(u, 0, y0 * 0.73, 0.43, 0.037, 0.026, rubber)
        elif kind == "board":
            part(0, 0, 0, 0.38, 0.26, 0.02, paper, 0.009)
            part(0.05, 0, 0.021, 0.208, 0.056, 0.005, steel)
            part(-0.108, 0, 0.021, 0.127, 0.031, 0.023, rubber)
        elif kind == "specimens":
            part(0, 0, 0, 0.387, 0.18, 0.018, dark)
            for i in range(5):
                a = (i - 2) * 0.07
                disc(a, 0, 0.018, 0.026, 0.097, rust)
                disc(a, 0, 0.043, 0.027, 0.039, paper)
                disc(a, 0, 0.115, 0.021, 0.023, rubber)
        elif kind == "kidney":
            part(0, 0, 0, 0.35, 0.246, 0.027, steel, 0.012)
            part(0, 0, 0.026, 0.317, 0.22, 0.003, dark)
            for i in range(3):
                part(0, 0.049 * i - 0.053, 0.03, 0.225, 0.012, 0.014, steel)
                disc(-0.11, 0.049 * i - 0.053, 0.029, 0.02, 0.012, steel)
        elif kind == "casework":
            # Stagger the covers and tabs so the stack reads from either side.
            for j, cover in enumerate((teal, rust, dark)):
                base = j * 0.033
                start = len(scene.objects)
                for h in (0, 0.029):
                    part(0, 0, base + h, 0.277, 0.35, 0.004, cover, 0.001)
                part(0, 0, base + 0.004, 0.263, 0.34, 0.025, paper, 0.001)
                part(-0.136, 0, base, 0.007, 0.35, 0.032, cover, 0.002)
                part(0.142, -0.093 + j * 0.081, base + 0.024, 0.026, 0.063, 0.003, rust if j else paper, 0)
                group(start, j * 0.01, 0, -0.08 * j, "Case folder")
            form(0.018, 0, 0.1, -0.21, paper)
            pipe((-0.108, 0.09, 0.109), (0.035, 0.063, 0.109), 0.006, ink)
            pipe((-0.12, 0.092, 0.109), (-0.108, 0.09, 0.109), 0.0065, steel)
        elif kind == "archive_box":
            # Open carton with an uneven row of numbered dividers.
            kraft = mat("Archive kraft", (0.308, 0.186, 0.081), 0.86, 0)
            part(0, 0, 0, 0.51, 0.39, 0.016, kraft)
            for sign in (-1, 1):
                part(0, sign * 0.19, 0, 0.51, 0.013, 0.297, kraft)
                part(sign * 0.25, 0, 0, 0.012, 0.37, 0.295, kraft)
                part(sign * 0.257, 0, 0.128, 0.003, 0.195, 0.093, paper, 0)
                for j in range(3):
                    part(sign * 0.26, 0, 0.148 + j * 0.021, 0.003, 0.14 - j * 0.02, 0.007, ink, 0)
            for j in range(14):
                u = -0.209 + 0.032 * j
                high = rng.uniform(0.295, 0.365)
                part(u, 0, 0.016, 0.028, 0.345, high, paper, 0.002)
                part(u - 0.014, 0, 0.02, 0.004, 0.353, high, teal if j % 3 else rust, 0)
                part(u, rng.choice((-0.1, 0.0, 0.1)), high + 0.016, 0.008, 0.082, 0.023, paper, 0)
        elif kind == "mug":
            disc(0, 0, 0, 0.053, 0.104, paper)
            disc(0, 0, 0.104, 0.045, 0.002, ink)
            part(0.061, 0, 0.035, 0.039, 0.018, 0.05, paper)
            form(0.164, 0.008, 0.001, 0.08, paper)
        elif kind == "rubble":
            for j in range(20):
                a, b = rng.uniform(-0.5, 0.5), rng.uniform(-0.28, 0.28)
                r = rng.uniform(0.016, 0.09)
                chunk = part(
                    a,
                    b,
                    0,
                    r,
                    r * 0.79,
                    r * 0.55,
                    steel if j % 5 == 1 else palette["concrete"],
                    0.006,
                )
                chunk.rotation_euler.y = rng.uniform(-0.09, 0.09)
        elif kind == "wraps":
            for j in range(7):
                part(
                    rng.uniform(-0.217, 0.217),
                    rng.uniform(-0.17, 0.17),
                    j * 0.002,
                    0.092,
                    0.043,
                    0.002,
                    [paper, teal, steel][j % 3],
                    0.0004,
                )
        elif kind == "tracks":
            for j in range(7):
                u, v = (-1) ** j * 0.119, j * 0.29
                for i in range(6):
                    part(
                        u,
                        v + i * 0.026,
                        0,
                        0.084 - 0.012 * abs(i - 3),
                        0.015,
                        0.0005,
                        rubber,
                        0,
                    )
                part(u, v + 0.206, 0, 0.059, 0.054, 0.001, rubber, 0.001)
        elif kind == "hazard":
            for sign in (-1, 1):
                for i in range(6):
                    part(
                        sign * 0.18,
                        i * 0.11,
                        0,
                        0.092,
                        0.09,
                        0.003,
                        rust if i % 2 else paper,
                    )
        else:
            raise ValueError("Unknown arrangement " + kind)
        group(first, x, z, radians(angle), kind)
        for ob in list(scene.objects)[first:]:
            ob.location.z += y


def flight(p, part, plate, gun, steel, dark, yellow, collapsed=False):
    w, t, d = p["size"]
    broken = p["name"] == "flight_1"
    n = round(t / 0.18)
    step = d / n
    paint = mat("Signal red paint", (0.51, 0.025, 0.009), 0.51, 0.32)
    for j in range(n):
        if broken and (3 if collapsed else 4) <= j < 7:
            continue
        a = d / 2 - (j + 0.5) * step
        y = (j + 1) * t / n
        part(0, a, y - 0.073, w, step, 0.073, gun)
        part(0, a + step * 0.45, y - 0.029, w, 0.028, 0.031, yellow)
        for k in (-1, 0, 1):
            part(0, a + k * step * 0.2, y, w * 0.94, 0.012, 0.003, steel, 0.001)
    for side in (-1, 1):
        x = side * (w / 2 - 0.05)
        for first, end in [(0, 3 if collapsed else 4), (7, n)] if broken else [(0, n)]:
            a = d / 2 - first * step
            b = d / 2 - end * step
            lo = first * t / n
            hi = end * t / n
            pipe((x, a, max(0.01, lo)), (x, b, hi), 0.087, dark)
            for offset, r, metal in ((0.93, 0.035, yellow), (0.49, 0.019, steel)):
                pipe((x, a, lo + offset), (x, b, hi + offset), r, metal)
            for i in range(first, end + 1):
                if i not in (first, end) and (i - first) % 3:
                    continue
                y = t * i / n
                v = d / 2 - i * step
                pipe((x, v, y), (x, v, y + 0.93), 0.029, gun)
                pipe((x, v, y + 0.86), (x, v, y + 0.92), 0.041, steel)
            if broken:
                z, y = (b, hi) if first == 0 else (a, lo)
                sign = 1 if first else -1
                pipe(
                    (x, z, y + 0.93),
                    (x - 0.075 * side, z + sign * 0.22, y + 0.66 + 0.12 * side),
                    0.034,
                    yellow,
                )
                part(x, z, y - 0.14, 0.104, 0.116, 0.22, gun)
    if broken and not collapsed:
        for i in (0, 3, 7):
            for side in (-1, 1):
                x = side * (w / 2 - 0.06)
                y = (i + 1) * t / n
                z = d / 2 - (i + 0.55) * step
                part(x, z, 0, 0.088, 0.088, y, gun)
                part(x, z, 0, 0.15, 0.15, 0.04, steel)
        for side in (-1, 1):
            pipe(
                (side * (w / 2 - 0.05), d / 2 - 3 * step, 0.64),
                (-side * (w / 2 - 0.05), d / 2 - 3 * step, 1.43),
                0.063,
                paint,
            )
        plate(0, d / 2 - 3 * step + 0.078, 1.07, 0.69, 0.19, "CLOSED", yellow)
        for i in range(2):
            ob = part(0, 0, 0, w * 0.84, step - 0.04, 0.07, gun)
            ob.location = loc(0, d / 2 - (4.8 + i) * step, 0.12 + i * 0.11)
            ob.rotation_euler = (0.32, -0.17 - i * 0.18, 0.1 - i * 0.26)


def guard(a, b, y, gun, steel, yellow):
    n = max(1, round(((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2) ** 0.5 / 1.05))
    for k in range(n + 1):
        x, z = [u + (v - u) * k / n for u, v in zip(a, b)]
        pipe((x, z, y), (x, z, y + 0.93), 0.027, gun)
    for offset, material in ((0.49, steel), (0.93, yellow)):
        pipe((*a, y + offset), (*b, y + offset), 0.031, material)
