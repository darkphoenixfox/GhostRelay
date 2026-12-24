"""Room-specific face artwork, in clockwise 640 x 360 painting coordinates.
The rigid case, trim, glazing, reader and hardware remain scene geometry.
"""

from math import pi
import bpy
from geometry import mat, pipe

SIZES = {
    "medlock": [1.4, 1.9, 0.4],
    "triage": [2.2, 1.05, 0.8],
    "pharmacy": [3.7, 1.22, 0.6],
    "servers": [2.4, 2.4, 0.7],
    "files": [2.2, 2, 0.6],
    "service": [4.14, 2, 0.6],
    "hood": [2.6, 2.3, 0.8],
    "chiller": [2.2, 2, 0.7],
    "freezer": [2.96, 2.3, 0.8],
    "arms": [3.6, 2, 0.4],
    "bunks": [2, 1.8, 1],
    "dress_charts": [0.4, 0.01, 0.4],
    "dress_kidney": [0.35, 0.05, 0.246],
    "dress_specimens": [0.387, 0.156, 0.18],
    "dress_hoses": [0.94, 0.04, 0.5],
    "dress_soup": [1.47, 0.23, 0.34],
    "dress_board": [0.38, 0.043, 0.26],
    "dress_mug": [0.35, 0.105, 0.32],
    "dress_ceramics": [0.8, 0.145, 0.264],
}

# image, four corners, horizontal bays, case finish
FACES = {
    "medlock": ("medbay", ((49, 135), (123, 114), (152, 225), (96, 275)), 2, "wall"),
    "triage": ("medbay", ((192, 145), (290, 144), (290, 186), (197, 186)), 3, "wall"),
    "servers": ("servers", ((143, 79), (259, 77), (262, 174), (158, 199)), 3, "dark"),
    "service": ("service", ((406, 69), (516, 104), (482, 238), (400, 145)), 5, "steel"),
    "files": ("files", ((122, 101), (233, 95), (235, 179), (135, 204)), 3, "canvas"),
    "freezer": ("freezer", ((416, 58), (496, 75), (464, 220), (406, 156)), 3, "steel"),
    "hood": ("hood", ((288, 92), (430, 92), (431, 199), (288, 199)), 2, "wall"),
    "chiller": ("chiller", ((254, 81), (384, 81), (384, 198), (254, 198)), 2, "steel"),
    "pharmacy": (
        "pharmacy",
        ((189, 175), (444, 178), (436, 248), (195, 241)),
        2,
        "steel",
    ),
    "arms": ("armory", ((257, 74), (392, 74), (384, 157), (266, 157)), 3, "dark"),
    "bunks": ("bunks", ((267, 118), (326, 118), (326, 176), (267, 176)), 1, "steel"),
}
GLAZED = {"medlock", "pharmacy", "hood", "freezer", "chiller"}


def cabinet(role, p, cx, cz, part, group, inset, label, materials, lights):
    x, h, z = p["pos"]
    w, t, d = p["size"]
    ang = 0 if z <= cz else pi
    if w < d:
        w, d = d, w
        ang = pi / 2 if x < cx else -pi / 2
    source, uv, bays, finish = FACES[role]
    sc = bpy.context.scene
    start = len(sc.objects)
    steel, dark = materials["steel"], materials["dark"]
    cyan, red, ivory = lights
    case = materials[finish]
    f = d / 2
    part(0, 0, 0, w - 0.048, d - 0.045, 0.063, dark)
    if role == "medlock":
        medicine_bay(part, w, d, t, steel)
    else:
        part(0, 0, 0.06, w, d - 0.074, t - 0.072, case, 0.016)
    part(0, 0, t - 0.021, w, d, 0.021, steel, 0.007)
    for side in (-1, 1):
        part(side * (w / 2 - 0.014), 0, 0.05, 0.028, d, t - 0.062, case)
    if role == "freezer":
        # Door-side fault annunciator faces the prep aisle.
        i = len(sc.objects)
        inset(
            "freezer",
            0,
            w / 2 + 0.002,
            1.34,
            0.57,
            0.72,
            [(248, 55), (268, 55), (261, 77), (242, 76)],
        )
        group(i, 0, 0, pi / 2, "fault")
    for back in range(2 if role == "pharmacy" else 1):
        i = len(sc.objects)
        if role != "medlock":
            inset(
                source,
                0,
                f - 0.032,
                (t + 0.042) / 2,
                w - 0.05,
                t - 0.084,
                [(u / 2, v / 2) for u, v in uv],
                lit=0.38,
                glazed=role in GLAZED,
            )
        for y in (0.045, t - 0.043):
            part(0, f - 0.018, y, w - 0.04, 0.035, 0.034, case)
        for j in range(1, bays):
            u = w * (j / bays - 0.5)
            if role in {"files", "arms", "bunks"}:
                continue
            part(u, f - 0.022, 0.064, 0.023, 0.023, t - 0.12, dark)
            part(u, f - 0.009, 0.064, 0.012, 0.007, t - 0.12, steel)
        if role == "files":
            # The painted desk overlaps the corner of the original bottom shelf.
            part(w * 0.395, f - 0.017, 0.046, w * 0.184, 0.04, 0.281, dark)
            part(w * 0.395, f + 0.005, 0.195, 0.133, 0.011, 0.036, steel)
        if role == "medlock":
            # The glass doors meet behind one physical code lock. Never bake the code.
            part(0, f - 0.007, t - 0.213, w - 0.05, 0.029, 0.175, case)
            part(0, f + 0.011, t - 0.202, w * 0.72, 0.009, 0.145, dark)
            label(0, f + 0.018, t - 0.128, "+   M E D S", 0.099, ivory)
            part(0, f + 0.008, 0.79, 0.193, 0.065, 0.37, dark, 0.014)
            part(0, f + 0.043, 1.065, 0.149, 0.01, 0.054, red)
            for row in range(4):
                for col in range(3):
                    part(
                        (col - 1) * 0.046,
                        f + 0.047,
                        1.002 - row * 0.054,
                        0.032,
                        0.011,
                        0.033,
                        ivory,
                        0.003,
                    )
            for sign in (-1, 1):
                u = sign * 0.136
                pipe((u, f + 0.034, 0.88), (u, f + 0.034, 1.12), 0.012, steel)
                for y in (0.88, 1.12):
                    pipe((u, f - 0.02, y), (u, f + 0.035, y), 0.011, steel)
            for y in (0.32, 1.45):
                for sign in (-1, 1):
                    part(sign * (w / 2 - 0.04), f, y, 0.056, 0.036, 0.13, steel)
        if role == "triage":
            part(0, f, 0.026, w * 0.82, 0.016, 0.018, cyan)
        if role in {"servers", "service"}:
            for j in range(bays):
                for k in range(8):
                    part(
                        w * ((j + 0.27) / bays - 0.5),
                        f - 0.024,
                        0.21 + k * t * 0.107,
                        0.028,
                        0.011,
                        0.012,
                        cyan if k % 3 else red,
                    )
        if back:
            group(i, 0, 0, pi, "reverse")
    group(start, x, z, ang, p["name"])
    if role == "medlock":
        # The lock and its markings stay legible on backup power.
        for ob in list(sc.objects)[start:]:
            ob["backup_power"] = True
    for o in list(sc.objects)[start:]:
        o.location.z += h


def medicine_bay(part, w, d, t, steel):
    # Local +Z in the fitting plan faces the player. Keep stock behind the lock.
    from random import Random
    rng = Random(417)
    f = d / 2
    liner = mat("Enamel liner", (0.08, 0.17, 0.19), 0.42, 0.15, 0.21)
    milk = mat("Prescription labels", (0.65, 0.75, 0.77), 0.54, 0, 0.34)
    amber = mat("Amber vial", (0.25, 0.065, 0.014), 0.28, 0, 0.20)
    blue = mat("Pharmacy blue", (0.016, 0.20, 0.31), 0.43, 0, 0.34)
    teal = mat("Sterile green", (0.034, 0.34, 0.33), 0.46, 0, 0.30)
    strip = mat("Shelf LED", (0.47, 0.85, 1.0), 0.32, 0, 3.0)
    part(0, -f + 0.022, 0.06, w - 0.05, 0.04, t - 0.08, liner)
    part(0, 0, t - 0.21, w - 0.05, d - 0.05, 0.18, liner)
    pitch = (t - 0.30) / 6
    for row in range(6):
        base = 0.09 + row * pitch
        part(0, -0.006, base - 0.022, w - 0.055, d - 0.075, 0.022, liner)
        part(0, f - 0.05, base - 0.022, w - 0.06, 0.012, 0.023, steel)
        part(0, f - 0.077, base + pitch - 0.033, w - 0.09, 0.013, 0.009, strip)
        for side in (-1, 1):
            accent = rng.choice([teal, blue, amber])
            for i in range(5):
                if rng.random() < 0.17:
                    continue
                x = side * w * (0.054 + i * 0.09)
                z = f - rng.uniform(0.135, 0.205)
                h = pitch * rng.uniform(0.46, 0.76)
                if (row + side + i // 3) % 3 == 0:
                    radius = w * 0.031
                    def vial(lo, hi, r, material):
                        pipe((x, z, base + h * lo), (x, z, base + h * hi), r, material)
                    vial(0, 0.84, radius, amber)
                    vial(0.12, 0.70, radius + 0.001, milk)
                    vial(0.84, 1, radius * 0.82, accent)
                else:
                    width = w * 0.073
                    part(x, z, base, width, 0.13, h, milk if i % 3 else blue)
                    part(x, z + 0.066, base + h * 0.6, width, 0.003, h * 0.19, accent, 0)
    glass = mat("Frosted pharmacy glass", (0.76, 0.92, 0.96), 0.31)
    bsdf = next(n for n in glass.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Transmission Weight"].default_value = 1.0
    bsdf.inputs["Coat Weight"].default_value = 0.24
    bsdf.inputs["Coat Roughness"].default_value = 0.17
    for side in (-1, 1):
        part(side * (w / 4 - 0.012), f - 0.029, 0.076, w / 2 - 0.033,
             0.007, t - 0.286, glass, 0.002)
