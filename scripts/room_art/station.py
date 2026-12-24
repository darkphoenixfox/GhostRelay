import bpy
import random
from math import pi, sin, cos, tau, ceil
from geometry import box, slab, mat, make, pipe, lamp, loc
from materials import finish_surface, arrange


def build(s, sc, D):
    random.seed(8)
    for p in s["architecture"]["steps"]:
        n = p["id"]
        if n.startswith(("sketch", "rotor", "lazaret", "turnstile")):
            continue
        slab(
            n,
            p["points"],
            p["offset"],
            p["depth"],
            None,
            n in ["street_steps", "rake", "sloped_fascia"],
        )
    for p in s["props"]:
        if p["name"] == "stair_limit":
            continue
        box(
            *[p["pos"][i] for i in [0, 2, 1]],
            *[p["size"][i] for i in [0, 2, 1]],
            name=p["name"],
        )
    for q in [
        (1.275, 0.275, -0.1, 5.45, 8.55, 0.1),
        (-2.725, 3.55, -0.1, 2.55, 2.1, 0.1),
        (-2.725, -2.35, -0.1, 2.55, 3.3, 0.1),
        (-4.05, 0, 0, 0.1, 10, 3.6),
        (-1.725, -4.05, 0, 4.55, 0.1, 3.6),
        (3.65, -5.25, 0, 0.1, 2.5, 3.6),
        (0.5, -5.25, 0, 0.1, 2.5, 3.6),
        (4.05, 0, 0, 0.1, 9, 3.6),
        (0, 0, 3.6, 8, 10, 0.1),
    ]:
        box(*q)
    bpy.ops.import_scene.gltf(filepath=D + "/gate.glb")
    g = next(o for o in bpy.context.selected_objects if o.type == "MESH")
    for x in [-0.3, 0.77, 1.84]:
        o = g.copy()
        sc.collection.objects.link(o)
        o.parent = None
        o.rotation_euler = (0, 0, 0)
        o.location = (x, 1.51, 0)
    bpy.data.objects.remove(g, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    black = mat("Gunmetal", (0.035, 0.042, 0.044), 0.32, 0.68, 0, 0.002)
    steel = mat("Nickel", (0.36, 0.34, 0.29), 0.21, 0.84, 0, 0.00032)
    brass = mat("Antique bronze", (0.39, 0.21, 0.08), 0.29, 0.8, 0, 0.003)
    grout = mat("Mortar", (0.022, 0.028, 0.032), 0.65)
    tile = mat("Petrol glaze", (0.012, 0.115, 0.118), 0.16, 0.29, 0, 0.0013)
    floor = mat("Wet basalt", (0.04, 0.045, 0.052), 0.15, 0.32, 0, 0.002)
    white = mat("Enamel", (0.19, 0.168, 0.119), 0.34, 0.26, 0, 0.0007)
    warm = mat("Sodium", (1, 0.34, 0.055), 0.3, 0, 9)
    cool = mat("Arc", (0.03, 0.59, 1), 0.3, 0, 4)
    tube = mat("Fluorescent", (1, 0.82, 0.59), 0.3, 0, 5)
    for o in list(sc.objects):
        if o.type != "MESH":
            continue
        n = o.name
        m = (
            grout
            if n.startswith(("Panel", "parapet", "counter", "stair_"))
            else steel
            if n.startswith(("gate", "canopy", "sloped", "mullion", "end_post"))
            else floor
            if n in ["street_steps", "rake"]
            else white
            if n in ["vending_1", "terminal"]
            else black
        )
        if n == "counter_lip":
            m = steel
        o.data.materials.clear()
        o.data.materials.append(m)

    def tiles(x, z, h, w, H, axis="z", size=0.15, m=tile):
        vs = []
        fs = []
        for i in range(ceil(w / size - 1e-5)):
            for j in range(ceil(H / size - 1e-5)):
                u = i * size + 0.002
                v = j * size + 0.002
                U = min(w, (i + 1) * size) - 0.002
                V = min(H, (j + 1) * size) - 0.002
                if U <= u or V <= v:
                    continue
                k = len(vs)
                for t in [-0.008, random.uniform(0.003, 0.005)]:
                    for a, b in [(u, v), (U, v), (U, V), (u, V)]:
                        vs.append(
                            loc(x + a, z + t, h + b)
                            if axis == "z"
                            else loc(x + t, z - a, h + b)
                            if axis == "x"
                            else loc(x + a, z - b, h + t)
                        )
                for f in [
                    [0, 3, 2, 1],
                    [4, 5, 6, 7],
                    [0, 1, 5, 4],
                    [1, 2, 6, 5],
                    [2, 3, 7, 6],
                    [3, 0, 4, 7],
                ]:
                    fs.append([k + l for l in f])
        make("Glazed modules", vs, fs, m, 0.0025)

    tiles(-4, 4.55, 0, 8.55, 3.6, "x")
    tiles(-4, -4, 0, 4.55, 3.6)
    tiles(3.59, -4, 0, 2.5, 3.6, "x")
    tiles(0.55, -4, 0, 2.5, 3.6, "x")
    tiles(-4, -0.45, 0, 2.55, 1)
    tiles(-1.459, 2.5, 0, 2.95, 1, "x")
    tiles(-1.2, 2.5, 0, 3.2, 1, "x")
    tiles(-1.45, 2.5, 0, 0.25, 1)
    tiles(1.981, 3.02, 0, 2.78, 1.04, "x")
    tiles(2.45, 3.48, 0, 1.55, 1.04)
    for x, z, w, d in [
        (-1.45, 4.55, 5.45, 8.55),
        (-4, 4.55, 2.55, 2.05),
        (-4, -0.45, 2.55, 3.55),
    ]:
        tiles(x, z, 0, w, d, "h", 0.45, floor)
    box(-2.725, -0.575, 0.98, 2.55, 0.26, 0.025, steel)
    box(-1.325, 0.9, 0.98, 0.26, 3.21, 0.025, steel)
    for x in [-0.3, 0.77]:
        for end in [
            (x + 0.91, -2.06, 0.825),
            (x + 0.36, -1.63, 0.37),
            (x + 0.36, -2.47, 0.37),
        ]:
            pipe((x + 0.22, -2.06, 0.81), end, 0.032, steel)
    for x in [-0.3, 0.77, 1.84]:
        for dx in [-0.145, 0.145]:
            box(x + dx, -1.507, 0.08, 0.012, 0.014, 0.84, brass)
        box(x, -1.502, 0.1, 0.26, 0.018, 0.8, steel)
    for i in range(9):
        box(2.075, -4 - i * 2.5 / 9, 0.15 * (i + 1) - 0.027, 3.05, 0.048, 0.03, steel)
        box(-2.685, 2.5 - (i + 1) * 2.95 / 9, -0.1 * i - 0.027, 2.47, 0.04, 0.03, brass)
    for x in [-3.8, -1.57]:
        pipe((x, -0.32, -0.22), (x, 2.4, 0.62), 0.038, brass)
    for i in range(4):
        z = -4.1 - i * 0.74
        pipe(
            (3.41, z, 0.15 * (1 + int(i * 0.74 / 0.278))),
            (3.41, z, 1.05 + i * 0.4),
            0.027,
            steel,
        )
    pipe((3.41, -4.1, 1.05), (3.41, -6.32, 2.25), 0.037, brass)
    for i in range(12):
        x = -3.85 + i * 0.16 if i < 7 else 0.4 + i * 0.16
        pipe(
            (x, 4, 3.43),
            (x, -3.94, 3.43),
            0.045 + 0.014 * (i % 3),
            black if i % 3 else brass,
        )
        for z in range(-3, 4):
            pipe((x, z, 3.43), (x, z + 0.05, 3.43), 0.055 + 0.014 * (i % 3), steel)
    for x in [-3.55, -3.43, 0.2, 0.3]:
        pipe((x, -3.91, 0.04), (x, -3.91, 3.56), 0.04, black)
        for h in [0.2, 1.3, 2.55, 3.3]:
            pipe((x, -3.91, h), (x, -3.91, h + 0.05), 0.053, steel)
        box(x, -3.84, 1.24, 0.24, 0.14, 0.32, steel)
    for i in range(11):
        box(1.982, 1.09, 1.89 + i * 0.044, 0.045, 1.52, 0.04, steel)
    atlas = bpy.data.images.load(D + "/atlas.png")
    atlas.pack()

    def card(name, x, z, h, w, H, crop, e=1, axis="z", slope=0):
        m = mat(name, (0.1, 0.12, 0.13), 0.35, 0, e)
        nt = m.node_tree
        P = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = atlas
        for k in ["Base Color", "Emission Color"]:
            nt.links.new(tex.outputs[0], P[k])
        vs = [
            loc(x + w * u, z + slope * v, h + H * v)
            if axis == "z"
            else loc(x + slope * v, z + w * u, h + H * v)
            for u, v in [(0, 0), (1, 0), (1, 1), (0, 1)]
        ]
        o = make(name, vs, [[0, 1, 2, 3]], m, 0)
        uv = o.data.uv_layers.new()
        if len(crop) == 4:
            a, b, c, d = crop
            crop = [a, b, c, b, c, d, a, d]
        for i, j in enumerate([3, 2, 1, 0]):
            uv.data[i].uv = (crop[j * 2] / 1672, 1 - crop[j * 2 + 1] / 941)
        return o

    box(-1.83, -3.84, 2.18, 3.37, 0.16, 1.08, black, 0.04)
    card(
        "Orison public transport",
        -3.48,
        -3.75,
        2.2,
        3.3,
        1.04,
        [418, 92, 836, 250],
        2.1,
    )
    box(-3.871, 1.54, 1.02, 0.246, 3.88, 1.87, black)
    card(
        "Synthetic human",
        -3.742,
        3.45,
        1.04,
        -3.82,
        1.83,
        [93, 55, 331, 172, 332, 481, 92, 586],
        1.25,
        "x",
    )
    for i, x in enumerate([-2.32, -1.28]):
        card(
            "Vending",
            x - 0.466,
            -2.975,
            0.12,
            0.932,
            1.94,
            [[510, 280, 651, 473], [662, 280, 781, 472]][i],
            1.1,
        )
        box(x, -2.977, 1.735, 0.8, 0.025, 0.014, cool)
        box(x, -2.972, 0.72, 0.7, 0.07, 0.058, steel)
    for i, x in enumerate([-0.3, 0.77, 1.84]):
        card(
            "Access",
            x - 0.093,
            -1.469,
            0.65,
            0.186,
            0.19,
            [862, 455, 886, 481] if i < 2 else [1116, 451, 1144, 479],
            3,
        )
        card(
            "Reader",
            x - 0.128,
            -1.498,
            0.939,
            0.256,
            0.16,
            [850, 416, 883, 416, 891, 440, 858, 441],
            3,
            "z",
            -0.139,
        )
    box(-2.7, -0.431, 0.09, 1.78, 0.05, 0.35, black)
    card("Lazaret", -3.55, -0.4, 0.11, 1.7, 0.31, [416, 579, 694, 614], 2)
    card("Rain exterior", 0.47, -6.52, 1.32, 3.18, 2.37, [895, 178, 1080, 322], 2.1)
    box(2.07, -5.75, 2.93, 2.1, 0.07, 0.38, black)
    card("Station Road", 1.04, -5.7, 2.96, 2.06, 0.32, [940, 144, 1103, 174], 1.7)
    card("Amber neon", 3.31, -4.01, 1.53, 0.39, 1.75, [1137, 139, 1175, 276], 3)
    card(
        "Fascia",
        1.909,
        0.21,
        2.61,
        3.28,
        0.44,
        [1284, 197, 1668, 159, 1668, 236, 1261, 251],
        0.68,
        "x",
    )
    box(2.34, 1.09, 1.31, 0.16, 1.34, 0.53, black)
    card("Surveillance", 2.25, 0.47, 1.29, 1.23, 0.58, [1325, 348, 1455, 413], 2.1, "x")
    card(
        "Terminal",
        2.192,
        2.04,
        1.16,
        0.38,
        0.35,
        [1509, 404, 1563, 417, 1554, 490, 1499, 477],
        1.25,
        "x",
    )
    pipe((2.02, 0.76, 1.127), (2.02, 0.76, 1.26), 0.052, white)
    for i in range(10):
        a = tau * i / 10
        b = tau * (i + 1) / 10
        pipe(
            (2.02, 0.818 + 0.035 * cos(a), 1.2 + 0.034 * sin(a)),
            (2.02, 0.818 + 0.035 * cos(b), 1.2 + 0.034 * sin(b)),
            0.007,
            white,
        )
    amber = (1, 0.29, 0.042)
    blue = (0.045, 0.52, 1)
    for x, z in [(-0.28, 1.9), (1.62, -2.92), (-2.12, -2.5)]:
        box(x, z, 3.29, 1.85, 0.29, 0.1, black)
        for dz in [-0.062, 0.062]:
            pipe((x - 0.84, z + dz, 3.27), (x + 0.84, z + dz, 3.27), 0.033, tube)
        for j in range(9):
            box(x - 0.8 + j * 0.2, z, 3.201, 0.018, 0.29, 0.022, brass)
        lamp(x, z, 3.19, (1, 0.72, 0.45), 78, 1.18, (x, z, 0))
    for h in [1.1, 2.81]:
        pipe((-3.714, -0.1, h), (-3.714, 3.24, h), 0.019, cool)
    lamp(-3.74, 1.1, 1.83, blue, 140, 1.7, (-1, 1, 1))
    lamp(-2.74, 0.22, -0.22, amber, 30, 0.35)
    lamp(2, -5.8, 2.18, blue, 75, 1.85, (2, -2, 0))
    lamp(3.21, -3.79, 2.32, amber, 42, 0.35)
    lamp(-1.83, -3.4, 2.32, amber, 26, 0.42)
    lamp(-0.2, 4, 2.85, (0.45, 0.64, 1), 70, 3, (0, -2, 1))
    for z in [1.69, 2.7]:
        pipe((2.24, z, 2.37), (2.24, z, 2.09), 0.009, black)
        pipe((2.24, z, 2.08), (2.24, z, 2.14), 0.13, brass)
        pipe((2.24, z, 2.07), (2.24, z, 2.08), 0.118, warm)
        lamp(2.24, z, 2.03, amber, 23, 0.21, (2.2, z, 1))
    for x in [-0.3, 0.77, 1.84]:
        lamp(x, -1.4, 0.91, blue, 1.7, 0.12)
    sc.world = bpy.data.worlds.new("Midnight")
    sc.world.color = (0.021, 0.038, 0.06)
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Medium High Contrast"

    # Architectural trim
    tiles(0, 0, 0, 0.65, 1.04)
    corner = list(sc.objects)[-1]
    corner.rotation_euler.z = -pi / 4
    corner.location = loc(1.984, 3.025, 0)
    tiles(0, 0, 1.1, 0.65, 1.28)
    corner = list(sc.objects)[-1]
    corner.rotation_euler.z = -pi / 4
    corner.location = loc(2.01, 3.005, 0)
    tiles(1.99, 3.48, 1.12, 2.01, 1.27)
    tiles(3.96, -0.01, 0, 4.0, 3.6, "x")
    tiles(3.6, -4, 0, 0.4, 3.6)
    tiles(-3.92, -0.441, -1, 2.47, 1)
    tiles(-3.915, 2.5, -1, 2.95, 1, "x")
    tiles(-1.459, 2.5, -1, 2.95, 1, "x")
    for x in [-3.76, -1.62]:
        pipe((x, -0.32, -0.22), (x, -0.4, -0.23), 0.038, steel)
        for i in range(4):
            z = 0.18 + i * 0.69
            h = -0.22 + (z + 0.32) * 0.308
            pipe((x, z, h), (x, z, h - 0.08), 0.018, steel)
            pipe(
                (x, z, h - 0.08),
                (x + (-0.15 if x < -2 else 0.16), z, h - 0.08),
                0.02,
                steel,
            )
    for i in range(5):
        pipe(
            (-3.9, -0.35, -0.06 - i * 0.057),
            (-1.45, -0.35, -0.06 - i * 0.057),
            0.026,
            black,
        )
    for x in [-3.68, -1.71]:
        pipe((x, -0.28, -0.45), (x, -0.28, -0.12), 0.048, warm)
        for h in [-0.45, -0.35, -0.24, -0.14]:
            pipe((x, -0.28, h), (x, -0.28, h + 0.018), 0.072, brass)
        for dx in [-0.052, 0, 0.052]:
            pipe((x + dx, -0.331, -0.45), (x + dx, -0.331, -0.12), 0.007, black)
        lamp(x, -0.17, -0.28, amber, 9, 0.14)
    for x in [-0.3, 0.77, 1.84]:
        for side in [-1, 1]:
            box(x + side * 0.161, -2.085, 0.12, 0.008, 0.94, 0.81, steel)
            for z in [-2.49, -1.67]:
                for h in [0.18, 0.87]:
                    pipe(
                        (x + side * 0.166, z, h), (x + side * 0.17, z, h), 0.014, black
                    )
        for h in [0.09, 0.61, 0.871]:
            box(x, -1.486, h, 0.302, 0.027, 0.014, black)
        for j in range(6):
            box(x, -1.487, 0.18 + j * 0.027, 0.18, 0.018, 0.011, black)
        for dx in [-0.12, 0.12]:
            for h in [0.14, 0.55, 0.9]:
                pipe((x + dx, -1.49, h), (x + dx, -1.479, h), 0.009, brass)
        lamp(x, -1.36, 0.72, (1, 0.018, 0.004) if x < 1 else (0.02, 1, 0.16), 1.6, 0.09)
    for x in [-2.32, -1.28]:
        box(x, -2.984, 0.31, 0.64, 0.06, 0.22, black)
        for j in range(5):
            box(x, -2.945, 0.233 + j * 0.032, 0.58, 0.02, 0.012, steel)
        for dx in [-0.45, 0.45]:
            box(x + dx, -2.986, 0.04, 0.027, 0.02, 2.02, brass)
    for z in [0.345, 1.95, 3.05]:
        for i in range(13):
            box(
                1.979,
                z,
                1.16 + i * 0.092,
                0.009,
                0.084,
                0.047,
                brass if i % 2 else black,
            )
    for i in range(7):
        box(2.41, 2.445, 1.22 + i * 0.035, 0.233, 0.015, 0.013, black)
    box(2.159, 2.24, 1.125, 0.19, 0.38, 0.032, black)
    for i in range(4):
        for j in range(10):
            box(
                2.09 + i * 0.043,
                2.085 + j * 0.033,
                1.157,
                0.036,
                0.027,
                0.008,
                steel,
                0.002,
            )
    for z in [1.73, 2.79]:
        lamp(1.98, z, 1.98, amber, 8, 0.16)
    for j in range(3):
        pipe(
            (-3.6, -3.69, 3.33 + j * 0.088),
            (3.96, -3.69, 3.33 + j * 0.088),
            0.037,
            brass if j == 0 else black,
        )
    for i in range(6):
        x = -2.44 + i * 0.19
        pipe((x, -3.6, 3.49), (x, 4.5, 3.49), 0.066, black)
        for z in [-3, -1, 1, 3]:
            pipe((x, z, 3.49), (x, z + 0.06, 3.49), 0.076, steel)
    for z in [-3, -1, 1, 3]:
        box(0, z, 3.36, 8, 0.08, 0.075, black)
    for z in [3.62, -0.55]:
        pipe((-3.89, z, 0), (-3.89, z, 3.48), 0.066, black)
        for h in [0.1, 0.92, 1.84, 2.76, 3.34]:
            pipe((-3.89, z, h), (-3.89, z, h + 0.05), 0.082, brass)
    for i in range(9):
        box(2.075, -4 - i * 2.5 / 9, 0.15 * (i + 1) - 0.059, 3.05, 0.014, 0.025, black)
    lamp(3.25, -3.89, 2, amber, 32, 0.16, (2.3, -1, 0))
    lamp(-3.5, 2.61, 1.28, blue, 34, 0.21, (-2, 3.34, 0))
    lamp(-0.83, -1.66, 2.35, amber, 30, 0.32, (0.64, -1.8, 0.72))
    lamp(0.83, 2.32, 2.7, amber, 22, 0.24, (0.52, 2.43, 0))
    box(3.319, -3.97, 1.49, 0.47, 0.12, 1.88, black)
    card("Neon", 3.31, -3.9, 1.53, 0.39, 1.75, [1137, 139, 1175, 276], 3)

    card("Platform passage", -3.52, -0.318, -0.9, 1.66, 0.85, [422, 645, 715, 788], 1.2)
    for x in [-3.52, -1.86]:
        box(x, -0.316, -0.9, 0.05, 0.058, 0.82, brass)
    for z in [1.32, 2.52]:
        pipe((2.06, z, 2.36), (2.06, z, 1.998), 0.011, black)
        for i in range(7):
            pipe(
                (2.06, z, 1.99 + i * 0.013),
                (2.06, z, 2.005 + i * 0.013),
                0.117 - 0.012 * i,
                brass,
            )
        pipe((2.06, z, 1.98), (2.06, z, 1.993), 0.1, warm)
        lamp(2.06, z, 1.955, amber, 5, 0.12)
    box(2.87, 1.77, 1.16, 0.22, 0.62, 0.56, black, 0.07)
    for j in range(4):
        box(2.73, 1.55 + j * 0.15, 1.19, 0.09, 0.145, 0.49, brass, 0.036)
    for j in range(8):
        z = 0.32 + 0.38 * j
        for h in [1.06, 2.445, 2.58]:
            pipe((1.91, z, h), (1.922, z, h), 0.014, brass)
    for j in range(17):
        x = -3.9 + j * 0.15
        pipe((x, -0.43, 0.994), (x, -0.71, 0.994), 0.004, brass)
    for j in range(21):
        z = -0.6 + j * 0.15
        pipe((-1.456, z, 0.994), (-1.196, z, 0.994), 0.004, brass)

    def load(name):
        im = bpy.data.images.load(D + "/" + name + ".png")
        im.pack()
        return im

    surfaces = load("surfaces")
    stickers = load("station")
    sky = load("skyline")
    for m, idx, scale, gain, rough, relief in [
        (steel, (0, 1), 1.2, (1.02, 1.08, 1.18), (0.16, 0.33), 0.00065),
        (black, (1, 0), 0.7, (0.47, 0.54, 0.56), (0.22, 0.38), 0.0014),
        (brass, (0, 1), 1.35, (1.18, 0.69, 0.27), (0.17, 0.3), 0.0007),
        (tile, (1, 1), 0.94, (0.73, 1.26, 1.42), (0.08, 0.26), 0.0016),
        (floor, (0, 0), 0.67, (0.67, 0.66, 0.59), (0.032, 0.153), 0.0038),
    ]:
        finish_surface(m, surfaces, idx, scale, gain, rough, relief, m == floor)

    def decal(name, rect, strength, img=stickers):
        o = bpy.data.objects[name]
        m = o.data.materials[0]
        nt = m.node_tree
        next(n for n in nt.nodes if n.type == "TEX_IMAGE").image = img
        p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs
        p["Emission Strength"].default_value = strength
        p["Specular IOR Level"].default_value = 0.06
        a, b, c, d = rect
        for i, (x, y) in enumerate([(a, d), (c, d), (c, b), (a, b)]):
            o.data.uv_layers.active.data[i].uv = (x / 1254, 1 - y / 1254)

    decal("Synthetic human", (3, 3, 622, 590), 1.3)
    decal("Vending", (5, 599, 328, 1247), 1.05)
    decal("Vending.001", (334, 599, 624, 1248), 0.75)
    decal("Surveillance", (634, 65, 1246, 555), 1.65)
    decal("Platform passage", (638, 817, 1240, 1095), 1.35)
    decal("Rain exterior", (20, 0, 1240, 719), 1.75, sky)
    for o in sc.objects:
        if o.type == "LIGHT":
            o.data.energy *= 0.68
    sc.view_settings.look = "AgX - Medium High Contrast"
    sc.view_settings.exposure = 0.06
    blue = (0.012, 0.47, 1)
    amber = (1, 0.31, 0.043)
    for o in list(sc.objects):
        if o.type == "LIGHT":
            l = o.data
            if l.type == "AREA":
                if o.location.z > 3:
                    l.energy *= 0.64
                    l.size = 0.55
                    l.specular_factor = 0.18
                if o.location.x < -3:
                    l.energy *= 0.36
            else:
                l.shadow_soft_size = min(l.shadow_soft_size, 0.095)
    # line highlights and housing details
    bpy.ops.import_scene.gltf(filepath=D + "/bezel.glb")
    bezel = next(o for o in bpy.context.selected_objects if o.type == "MESH")
    bezel.data.materials.clear()
    bezel.data.materials.append(brass)
    for x in [-0.3, 0.77, 1.84]:
        f = bezel.copy()
        sc.collection.objects.link(f)
        f.location = loc(x, -1.47, 0.745)
        f.parent = None
        for dx in [-0.133, 0.133]:
            pipe((x + dx, -1.49, 0.088), (x + dx, -1.49, 0.944), 0.008, steel)
            pipe((x + dx, -1.49, 0.944), (x + dx, -1.636, 1.095), 0.008, steel)
            pipe((x + dx, -1.636, 1.095), (x + dx, -2.51, 1.095), 0.008, steel)
        for h in [0.613, 0.901]:
            box(x, -1.477, h, 0.26, 0.025, 0.01, brass)
        for i in range(3):
            box(x, -1.472, 0.28 + 0.045 * i, 0.145, 0.013, 0.018, black)
        for side in [-1, 1]:
            for h in [0.11, 0.9]:
                pipe(
                    (x + 0.164 * side, -1.62, h),
                    (x + 0.164 * side, -2.5, h),
                    0.006,
                    brass,
                )
        lamp(x, -1.32, 0.725, (1, 0.006, 0.003) if x < 1 else (0.02, 1, 0.08), 3, 0.042)
        lamp(x, -1.48, 1.11, blue, 0.11, 0.035)
    bpy.data.objects.remove(bezel, do_unlink=True)
    for x, z in [(-0.28, 1.9), (1.62, -2.92), (-2.12, -2.5)]:
        for dx in [-0.89, 0.89]:
            box(x + dx, z, 3.215, 0.065, 0.30, 0.103, steel)
        for dz in [-0.136, 0.136]:
            pipe((x - 0.9, z + dz, 3.211), (x + 0.9, z + dz, 3.211), 0.014, brass)
        for k in range(12):
            u = x - 0.84 + k * 0.15
            pipe((u, z - 0.13, 3.211), (u, z + 0.13, 3.211), 0.008, black)
    for z in [1.73, 2.79]:
        pipe((2.025, z, 2.37), (2.025, z, 2.12), 0.009, black)
    for i in range(14):
        z = 0.29 + i * 0.205
        for h in [2.41, 2.56]:
            pipe((1.89, z, h), (1.924, z, h), 0.012, brass)
    for i in range(10):
        z = 0.405 + i * 0.278
        pipe((1.97, z, 0.04), (1.97, z, 0.086), 0.012, black)
    box(1.979, 1.626, 0.019, 0.027, 2.776, 0.059, steel)
    for h in [0.033, 0.995]:
        box(-2.735, -0.437, h, 2.46, 0.025, 0.021, brass)
    for x in [-3.775, -1.6]:
        for i in range(6):
            z = -0.17 + i * 0.48
            h = -0.22 + (z + 0.32) * 0.308
            pipe((x, z, h), (x, z + 0.04, h + 0.012), 0.044, steel)
    for j in range(2):
        x = -3.27 + j * 3.1
        for h in [1.32, 2.42]:
            box(x, -3.816, h, 0.21, 0.122, 0.27, black)
            box(x, -3.746, h + 0.017, 0.185, 0.022, 0.23, steel)
            for dx in [-0.077, 0.077]:
                for dz in [0.04, 0.21]:
                    pipe(
                        (x + dx, -3.733, h + dz), (x + dx, -3.723, h + dz), 0.008, brass
                    )
    for j in range(3):
        pipe(
            (-3.75, -3.82, 2.02 + 0.047 * j),
            (0.44, -3.82, 2.02 + 0.047 * j),
            0.018,
            black,
        )
    # Warm and cold practical pools
    lamp(-1.95, -0.32, 2.6, (0.43, 0.68, 0.87), 52, 0.9, (-2.6, -0.52, 0.62))
    lamp(-2.64, 0.8, 2.19, amber, 23, 0.54, (-2.75, -0.43, 0.64))
    lamp(-2.5, 2.65, 0.53, blue, 9, 0.12, (-3.76, 2.1, 1.1))
    lamp(0.5, 0.8, 1.62, (0.17, 0.54, 0.79), 17, 0.76, (2, 1.3, 0.55))
    lamp(1.55, 2.76, 1.33, amber, 13, 0.22, (2, 2.55, 1.15))
    lamp(-0.52, 1.94, 1.41, amber, 9, 0.24, (-1.22, 1, 0.48))
    lamp(-1.79, -2.81, 1.42, blue, 10, 0.12)
    lamp(1.63, -3.63, 1.75, blue, 12, 0.12)
    lamp(3.35, -3.55, 1.84, amber, 18, 0.14)
    lamp(0.33, -3.19, 2.93, amber, 8, 0.08)
    lamp(-3.61, 2.18, 1.21, blue, 8, 0.085)
    lamp(-2.65, 0.18, 0.16, amber, 11, 0.10)
    lamp(0.18, -0.34, 2.65, (1, 0.69, 0.36), 33, 0.68, (0.77, -1.63, 0.69))
    lamp(1.8, 1.01, 1.35, amber, 4, 0.075)
    lamp(-1.42, 2.35, 0.49, amber, 4, 0.088)
    lamp(-2, 3.6, 2.6, (0.3, 0.55, 0.72), 32, 1.8, (-1.33, 2.44, 0.55))
    lamp(-2.37, -2.72, 1.33, blue, 4, 0.1)
    lamp(-0.27, -1, 1.85, (1, 0.65, 0.29), 7, 0.055)
    lamp(-1.1, 1.55, 2.14, (0.012, 0.48, 1), 10, 0.09)
    lamp(-1.6, 2.15, 0.81, amber, 4, 0.09)
    lamp(1.87, 2.96, 1.28, amber, 5, 0.075)

    def bsdf(m):
        return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs

    for o in list(sc.objects):
        if o.name.startswith(
            (
                "Reader",
                "Access",
                "Orison public",
                "Station Road",
                "Fascia",
                "Rain exterior",
            )
        ):
            P = bsdf(o.data.materials[0])
            P["Specular IOR Level"].default_value = 0.016
            if o.name.startswith("Reader"):
                P["Emission Strength"].default_value = 0.94
            if o.name.startswith("Fascia"):
                P["Emission Strength"].default_value = 0.45
            if o.name.startswith("Orison"):
                P["Emission Strength"].default_value = 1.38
            if o.name.startswith("Rain"):
                P["Emission Strength"].default_value = 1.36
    for m in [floor, tile]:
        nt = m.node_tree
        P = bsdf(m)
        N = nt.nodes.new
        L = nt.links.new
        v = N("ShaderNodeTexVoronoi")
        v.inputs["Scale"].default_value = 56 if m == floor else 82
        L(
            next(n for n in nt.nodes if n.type == "NEW_GEOMETRY").outputs["Position"],
            v.inputs[0],
        )
        mask = N("ShaderNodeValToRGB")
        L(v.outputs[0], mask.inputs[0])
        r = mask.color_ramp
        r.elements[0].position = 0.02
        r.elements[1].position = 0.17 if m == floor else 0.103
        bump = N("ShaderNodeBump")
        bump.invert = True
        bump.inputs["Distance"].default_value = 0.00085
        bump.inputs["Strength"].default_value = 0.54
        L(mask.outputs[0], bump.inputs["Height"])
        L(P["Normal"].links[0].from_socket, bump.inputs["Normal"])
        L(bump.outputs[0], P["Normal"])
        if m == floor:
            P["Coat Weight"].default_value = 0.115
            for n in nt.nodes:
                if n.type == "TEX_NOISE" and n.inputs["Scale"].default_value == 48:
                    n.inputs["Scale"].default_value = 17
    # Worn trim and edge highlights
    for i in range(12):
        z = 0.26 + i * 0.25
        for h in [2.403, 2.577]:
            pipe((1.90, z, h), (1.928, z, h), 0.009, steel)
    for x in [-3.45, -0.21]:
        for h in [2.23, 3.187]:
            pipe((x, -3.76, h), (x, -3.727, h), 0.026, steel)
    for x in [-2.32, -1.28]:
        for dx in [-0.46, 0.46]:
            pipe((x + dx, -2.962, 0.72), (x + dx, -2.962, 2.035), 0.014, steel)
        box(x, -2.96, 2.045, 0.944, 0.054, 0.03, steel)
    for x in [-3.8, -1.57]:
        pipe((x, 2.4, 0.62), (x, 2.5, 0.57), 0.038, brass)
        pipe((x, 2.5, 0.57), (x, 2.5, 0.365), 0.038, brass)
        pipe(
            (x, 2.5, 0.365), (x + (-0.12 if x < -2 else 0.12), 2.5, 0.365), 0.03, steel
        )
    for x in [-0.3, 0.77, 1.84]:
        lamp(x, -1.08, 0.94, (0.02, 0.54, 1), 0.45, 0.055, (x, -1.5, 0.9))
    for i in range(9):
        z = -4.06 - i * 0.277
        box(2.075, z, 0.149 + i * 0.15, 3.05, 0.012, 0.005, brass, 0.001)
    for i in range(5):
        box(2.625, 2.14 + i * 0.036, 1.19, 0.018, 0.018, 0.29, black)
    # contact lighting
    lamp(-1.36, 2.9, 1.6, (0.09, 0.54, 1), 9, 0.13, (-1.31, 2.49, 0.47))
    lamp(-3.48, 1.18, 0.86, blue, 8, 0.22, (-3.96, 2, 0.63))
    lamp(1.09, -3.44, 2.1, blue, 22, 0.24, (1.67, -4.88, 0.5))
    lamp(2.86, -4.1, 2.06, amber, 16, 0.21, (3.49, -4.86, 0.55))
    lamp(1.93, 2.29, 1.45, amber, 2.2, 0.059)
    lamp(-0.68, 1.87, 1.37, blue, 6, 0.06)
    lamp(-2.69, 1.53, 0.56, amber, 4, 0.09)
    lamp(-2.26, 1.76, 0.51, amber, 3, 0.076)
    # Optical bloom
    g = bpy.data.node_groups.new("Practical glow", "CompositorNodeTree")
    sc.compositing_node_group = g
    g.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    inp = g.nodes.new("CompositorNodeRLayers")
    fx = g.nodes.new("CompositorNodeGlare")
    out = g.nodes.new("NodeGroupOutput")
    inp.location = (-400, 0)
    out.location = (300, 0)
    for k, val in [
        ("Type", "Fog Glow"),
        ("Strength", 0.19),
        ("Size", 0.43),
        ("Threshold", 1.45),
        ("Quality", "High"),
    ]:
        fx.inputs[k].default_value = val
    g.links.new(inp.outputs[0], fx.inputs[0])
    g.links.new(fx.outputs[0], out.inputs[0])
    for i in range(3):
        x = -0.3 + 1.07 * i
        for j in range(4):
            lamp(
                x,
                -1.34,
                0.4 + j * 0.087,
                (1, 0.004, 0.001) if i < 2 else (0.02, 1, 0.04),
                0.105,
                0.022,
            )
    for x, z, color in [
        (0.35, -2.61, blue),
        (1.6, -2.7, blue),
        (2.14, -1.44, amber),
        (1.53, 0.81, amber),
        (-1.35, 1.6, blue),
        (-1.43, 2.4, amber),
    ]:
        for j in range(5):
            lamp(x, z, 0.58 + j * 0.24, color, 0.57, 0.033)
    for o in sc.objects:
        if o.type == "LIGHT" and o.data.type == "AREA" and o.location.z > 3:
            o.data.energy *= 0.67
        if o.name.startswith("Synthetic human"):
            bsdf(o.data.materials[0])["Specular IOR Level"].default_value = 0.002
    for x, z in [(-0.28, 1.9), (1.62, -2.92), (-2.12, -2.5)]:
        for i in range(12):
            u = x - 0.84 + i * 0.15
            pipe((u, z + 0.16, 3.193), (u, z + 0.16, 3.32), 0.009, black)
            pipe((u, z + 0.16, 3.193), (u, z - 0.16, 3.193), 0.009, black)
        pipe((x - 0.9, z + 0.16, 3.211), (x + 0.9, z + 0.16, 3.211), 0.012, brass)
    for m in bpy.data.materials:
        if m.node_tree:
            arrange(m.node_tree)
    sc.view_settings.exposure += 0.28
    m = bpy.data.materials["Wet basalt"].copy()
    m.name = "Damp basalt"
    for o in sc.objects:
        if (
            o.name.startswith("Glazed modules")
            and o.active_material
            and o.active_material.name == "Wet basalt"
        ):
            o.active_material = m
    print("floor users", m.users)
    p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs
    p["Specular IOR Level"].default_value = 0.29
    p["Metallic"].default_value = 0.14
    p["Coat Weight"].default_value = 0.065
    p["Coat Roughness"].default_value = 0.085
    for a, v in zip(
        p["Roughness"].links[0].from_node.color_ramp.elements, [0.055, 0.186]
    ):
        a.color = (v, v, v, 1)

    return m
