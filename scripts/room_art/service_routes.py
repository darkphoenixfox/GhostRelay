"""Act I service routes. Inset coordinates are fractions of each generated study."""

from math import cos, pi, sin, tau
from random import Random

import bpy
from geometry import box, loc, make, mat, pipe, slab


def open_hatch(prop, deck, bore, steel, gun, black, yellow):
    """Use the editor's blocked rectangle as the outside of the B4 access frame."""
    x, _, z = prop["pos"]
    w, _, d = prop["size"]
    a, b = w / 2 - 0.085, d / 2 - 0.075
    cutter = box(x, z, -0.35, 2 * a, 2 * b, 0.52, black, 0)
    for tile in deck:
        xs, zs, _ = zip(*(v.co for v in tile.data.vertices))
        if (
            min(xs) < x + a
            and max(xs) > x - a
            and min(zs) < -z + b
            and max(zs) > -z - b
        ):
            bore(tile, cutter)
    bpy.data.objects.remove(cutter, do_unlink=True)

    # A deep lined well, with a steel curb and tread markings on the approach.
    box(x, z, -2.54, w, d, 0.04, black)
    guide = mat("Shaft marker", (0.95, 0.29, 0.046), 0.32, 0, 3.2)
    for side in (-1, 1):
        box(x + side * (a + 0.02), z, -2.5, 0.04, d, 2.50, gun)
        box(x, z + side * (b + 0.02), -2.5, 2 * a, 0.04, 2.50, gun)
        box(x + side * (a + 0.04), z, 0.001, 0.094, d, 0.046, steel)
        box(x, z + side * (b + 0.032), 0.001, 2 * a, 0.08, 0.046, steel)
        box(x + side * (a - 0.012), z, -0.115, 0.024, 2 * b, 0.046, guide)
        for i in range(4):
            box(
                x + side * (a + 0.04),
                z - 0.33 + i * 0.22,
                0.048,
                0.073,
                0.125,
                0.003,
                yellow,
                0,
            )
    for i in range(9):
        u = x - 0.47 + i * 0.105
        slab(
            "Hazard tread",
            [
                (u, z + b),
                (u + 0.058, z + b),
                (u + 0.115, z + b + 0.069),
                (u + 0.057, z + b + 0.069),
            ],
            0.048,
            0.003,
            yellow,
            b=0,
        )

    # The open lid is pinned upright against the wall, behind the handholds.
    first = len(bpy.context.scene.objects)
    rear = z - b + 0.025
    box(x, rear, 0.05, 2 * a, 0.06, 0.85, steel, 0.015)
    box(x, rear + 0.035, 0.105, 2 * a - 0.10, 0.026, 0.74, gun)
    for side in (-1, 1):
        u = x + side * 0.36
        pipe((u - 0.078, rear, 0.066), (u + 0.078, rear, 0.066), 0.048, black)
        # Continuous grab rails bend back into sockets on the rim.
        rail = z - b + 0.19
        pipe((u, rail, -2.46), (u, rail, 0.89), 0.039, yellow)

        def bend(i, u=u, rail=rail):
            t = pi * i / 16
            return (u, rail + 0.157 * (1 - cos(t)), 0.89 + 0.157 * sin(t))

        for i in range(16):
            pipe(bend(i), bend(i + 1), 0.039, yellow)
        pipe(bend(16), (u, rail + 0.314, 0.05), 0.039, yellow)
        box(u + side * 0.06, rail + 0.314, 0.04, 0.206, 0.105, 0.044, gun)
        pipe((u, rail + 0.314, 0.05), (u, rail + 0.314, 0.14), 0.056, steel)
    for i in range(11):
        y = 0.603 - i * 0.286
        pipe((x - 0.362, rail, y), (x + 0.362, rail, y), 0.032, steel)
        box(x, rail, y + 0.025, 0.59, 0.056, 0.012, black, 0.002)
        for side in (-1, 1):
            pipe((x + side * 0.30, rail, y), (x + side * 0.36, rail, y), 0.037, gun)
    for obj in list(bpy.context.scene.objects)[first:]:
        obj["module"] = "North"


def dress(room, steel, gun, black, wall, white, yellow, label, inset, group, props):
    rng = Random(107)
    brass = mat("Valve brass", (0.43, 0.23, 0.061), 0.39, 0.68)
    red = mat("Fire enamel", (0.3, 0.017, 0.007), 0.39, 0.42)
    ice = mat("Task strip", (0.50, 0.83, 1), 0.3, 0, 2.1)
    amber = mat("Sodium", (1, 0.39, 0.066), 0.32, 0, 5)
    alarm = mat("Alarm", (1, 0.025, 0.004), 0.31, 0, 5)
    kraft = mat("Shipping carton", (0.31, 0.19, 0.09), 0.85)
    paper = mat("Intake slips", (0.62, 0.60, 0.48), 0.82)

    def start():
        return len(bpy.context.scene.objects)

    def image(x, z, y, w, h, quad, gain=0.65):
        inset(
            "study_" + room,
            x,
            z,
            y,
            w,
            h,
            [(u * 320 / 1672, v * 180 / 941) for u, v in quad],
            gain,
        )

    def sign(x, z, h, w, t, text, ang=0, m=None, ink=None):
        n = start()
        box(0, 0, h - t / 2, w, 0.028, t, m or gun)
        label(0, 0.016, h, text, min(t * 0.49, w * 1.38 / len(text)), ink or white)
        group(n, x, z, ang, text)

    def guard(x, z, h, bulb, angle=0):
        n = start()
        box(0, 0, h - 0.154, 0.19, 0.06, 0.31, gun)
        pipe((0, 0.082, h - 0.10), (0, 0.082, h + 0.10), 0.063, bulb)
        for v in [-0.112, -0.04, 0.04, 0.112]:
            pipe((0, 0.082, h + v - 0.006), (0, 0.082, h + v + 0.006), 0.079, gun)
        for j in range(7):
            a = pi * j / 6
            u, v = 0.076 * cos(a), 0.082 + 0.076 * sin(a)
            pipe((u, v, h - 0.114), (u, v, h + 0.114), 0.005, steel)
        group(n, x, z, angle, "Caged utility lamp")

    def vial(x, z, h):
        for y, r, t, m in [
            (0, 0.028, 0.106, brass),
            (0.027, 0.029, 0.054, paper),
            (0.106, 0.022, 0.021, gun),
        ]:
            pipe((x, z, h + y), (x, z, h + y + t), r, m)

    def carton(x, z, h):
        box(x, z, h, 0.36, 0.25, 0.012, kraft)
        for s in [-1, 1]:
            box(x + s * 0.18, z, h, 0.009, 0.25, 0.20, kraft)
            box(x, z + s * 0.125, h, 0.36, 0.009, 0.20, kraft)
            flap = box(0, 0, 0, 0.36, 0.13, 0.006, kraft)
            flap.location = loc(x, z + s * 0.184, h + 0.229)
            flap.rotation_euler.x = -s * 0.47
        for i in range(5):
            box(
                x - 0.135 + 0.066 * i,
                z,
                h + 0.012,
                0.06,
                0.16,
                rng.uniform(0.17, 0.21),
                paper,
            )
        box(x - 0.05, z + 0.132, h + 0.06, 0.16, 0.002, 0.083, paper, 0)
        label(x - 0.05, z + 0.135, h + 0.102, "B4   /   RX", 0.023, black)

    if room == "pharmacy":
        for s in [-1, 1]:
            n = start()
            box(0, 0, 1.05, 2.36, 0.18, 1.14, gun)
            coords = (
                [(329, 261), (436, 238), (436, 319), (329, 355)]
                if s < 0
                else [(1253, 228), (1451, 267), (1451, 392), (1253, 327)]
            )
            image(0, 0.094, 1.62, 2.29, 1.07, coords, 1.17)
            for k in range(4):
                box(0, 0.098, 1.055 + k * 0.365, 2.34, 0.11, 0.033, steel)
            box(0, 0.095, 1.025, 2.16, 0.06, 0.023, ice)
            group(n, s * 3.51, -2.16, -s * pi / 2, "Satellite pharmacy stock")
            n = start()
            box(0, 0, 1.03, 1.09, 0.035, 1.25, steel)
            image(
                0,
                0.02,
                1.656,
                1.06,
                1.22,
                [(135, 250), (288, 222), (302, 429), (154, 508)]
                if s < 0
                else [(1498, 263), (1668, 300), (1668, 524), (1498, 454)],
                0.98,
            )
            group(n, s * 3.58, 0.99, -s * pi / 2, "Dispensing manifest")
            for x in [s * 3.38, s * 3.46]:
                box(x, 0, 0.002, 0.036, 7.77, 0.004, gun, 0.001)
        sign(-2.41, -3.74, 2.12, 1.31, 0.22, "+ PHARMACY", 0, gun, white)
        sign(1.64, -3.74, 2.11, 1.54, 0.21, "ORISON  /  RX", 0, gun, white)
        guard(-1.91, -3.78, 2.35, amber)
        for x, z in [(-1.21, -0.61), (1.29, 1.76)]:
            carton(x, z, 1.223)
            for j in range(3):
                vial(x + 0.33 + j * 0.064, z + 0.08 * sin(j * 4), 1.224)
        for x, z in [(0.74, -0.53), (0.02, 1.83)]:
            for i in range(4):
                o = box(x, z, 1.224 + i * 0.002, 0.24, 0.31, 0.002, paper, 0)
                o.rotation_euler.z = rng.uniform(-0.17, 0.17)
            pipe((x - 0.1, z, 1.242), (x + 0.063, z + 0.05, 1.242), 0.006, black)

    if room == "maintenance":
        if "pump_skid" in props:
            x, _, z = props["pump_skid"]["pos"]
            n = start()
            cast = mat("Cast iron", (0.076, 0.092, 0.084), 0.47, 0.7, 0, 0.002)
            box(0, 0, 0, 0.85, 1.05, 0.14, gun, 0.024)
            for u in (-0.35, 0.35):
                box(u, 0, 0.14, 0.08, 1, 0.04, yellow)
                for v in (-0.45, 0.45):
                    pipe((u, v, 0.18), (u, v, 0.208), 0.024, steel)
            # Axial motor with cooling fins and a bolted impeller cover.
            for a, b, r, m in [
                (-0.48, 0.46, 0.212, cast),
                (-0.49, -0.41, 0.25, gun),
                (0.14, 0.40, 0.274, cast),
                (0.38, 0.435, 0.291, steel),
                (0.435, 0.48, 0.235, gun),
                (0.48, 0.52, 0.112, brass),
            ]:
                pipe((0.06, a, 0.46), (0.06, b, 0.46), r, m)
            for i in range(24):
                a = i * tau / 24
                u, v = cos(a), sin(a)
                pipe(
                    (0.06 + 0.215 * u, -0.39, 0.46 + 0.215 * v),
                    (0.06 + 0.215 * u, 0.1, 0.46 + 0.215 * v),
                    0.014,
                    steel,
                )
                if i % 2 == 0:
                    pipe(
                        (0.06 + 0.261 * u, 0.434, 0.46 + 0.261 * v),
                        (0.06 + 0.261 * u, 0.46, 0.46 + 0.261 * v),
                        0.019,
                        gun,
                    )
            for v in (-0.28, 0.27):
                box(0.06, v, 0.14, 0.45, 0.12, 0.17, cast)
            pipe((0.06, 0.27, 0.54), (0.06, 0.27, 1.81), 0.106, steel)
            for y in (0.8, 0.89, 1.52, 1.74):
                pipe(
                    (0.06, 0.27, y),
                    (0.06, 0.27, y + 0.044),
                    0.146,
                    brass if y == 1.52 else gun,
                )
            pipe((0.06, 0.27, 1.8), (-0.43, 0.27, 1.8), 0.117, steel)
            pipe((0.06, 0.27, 1.18), (0.34, 0.27, 1.18), 0.034, brass)
            for j in range(32):

                def wheel(i):
                    return (
                        0.34,
                        0.27 + 0.204 * cos(i * tau / 32),
                        1.18 + 0.204 * sin(i * tau / 32),
                    )

                pipe(wheel(j), wheel(j + 1), 0.019, red)
                if j % 8 == 0:
                    pipe((0.34, 0.27, 1.18), wheel(j), 0.014, red)
            group(n, x, z, 0, "Pump return")
        # Return header and split collars sit above the relay node.
        for u, y, r in [(-3.13, 2.38, 0.208), (-2.71, 2.64, 0.114)]:
            pipe((u, -2.86, y), (u, 2.87, y), r, steel)
            for v in (-2.05, -0.36, 1.48):
                for dz in (0, 0.075):
                    pipe((u, v + dz, y), (u, v + dz + 0.065, y), r + 0.039, gun)
                box(u, v + 0.07, y, 0.046, 0.048, 2.98 - y, brass)
        for u in (1.29, 2.71):
            box(u, -2.62, 0, 0.121, 0.46, 2.22, gun)
            box(u, -2.38, 0.16, 0.052, 0.025, 1.85, steel)
        box(2, -2.81, 0.04, 1.36, 0.1, 2.07, black)
        box(2, -2.55, 2.07, 1.54, 0.66, 0.17, gun)
        box(2, -2.34, 2.05, 1.16, 0.065, 0.028, ice)
        for y in (0.25, 1.78, 1.88):
            box(2, -2.745, y, 1.32, 0.04, 0.034, steel)
        for u in (0.33, 0.68, 0.99):
            pipe((u, -2.83, 1.47), (u, -2.64, 1.47), 0.119, gun)
            pipe((u, -2.64, 1.47), (u, -2.633, 1.47), 0.094, paper)
            pipe((u, -2.63, 1.47), (u + 0.06 * sin(8 * u), -2.63, 1.52), 0.008, black)
            pipe((u, -2.73, 0.19), (u, -2.73, 1.38), 0.023, brass)
        for j in range(3):
            for i in range(32):

                def hose(k, j=j):
                    return (
                        2.64 + 0.27 * cos(k * tau / 32),
                        -1.24 + 0.23 * sin(k * tau / 32),
                        0.018 + 0.032 * j,
                    )

                pipe(hose(i), hose(i + 1), 0.017, red if j == 2 else black)
        edge_start = start()
        for x in [-1.88, 0.44, 2.77]:
            guard(x, -2.81, 2.3, amber)
        for x, w in [(-3.31, 0.48), (-1.61, 0.39), (1.54, 2.93)]:
            box(x, -2.87, 0.74, w, 0.016, 0.083, yellow)
        sign(2, -2.19, 2.155, 1.45, 0.144, "B3   /   RELAY", 0, yellow, black)
        for obj in list(bpy.context.scene.objects)[edge_start:]:
            obj["module"] = "North"
        edge_start = start()
        for y, r in [(0.37, 0.154), (0.74, 0.098), (2.14, 0.085)]:
            pipe((-3.5, 2.69, y), (3.48, 2.69, y), r, steel)
            for u in (-1.35, 0.04, 1.56, 2.82):
                pipe((u, 2.69, y), (u + 0.08, 2.69, y), r + 0.028, gun)
                pipe((u + 0.08, 2.69, y), (u + 0.1, 2.69, y), r + 0.018, brass)
        sign(0.1, 2.78, 1.55, 1.9, 0.34, "04   /   SERVICE RETURN", pi)
        for obj in list(bpy.context.scene.objects)[edge_start:]:
            obj["module"] = "South"
        for i, z in enumerate([1.15, 2.63]):
            x = -3.37
            pipe((x, z, 0), (x, z, 2.94), 0.141, steel)
            for y in [0.18, 0.87, 1.23, 1.93, 2.5]:
                pipe((x, z, y), (x, z, y + 0.041), 0.181, brass if y == 1.93 else gun)
            pipe((x, z, 1.14), (x + 0.27, z, 1.14), 0.036, steel)
            for j in range(24):
                a = tau * j / 24

                def rim(t, x=x, z=z):
                    return x + 0.27, z + 0.179 * cos(t), 1.14 + 0.179 * sin(t)

                pipe(rim(a), rim(a + tau / 24), 0.017, red)
                if j % 6 == 0:
                    pipe((x + 0.27, z, 1.14), rim(a), 0.011, red)
            n = start()
            pipe((0, 0, 1.62), (0, 0.075, 1.62), 0.1, gun)
            pipe((0, 0.075, 1.62), (0, 0.08, 1.62), 0.081, paper)
            pipe(
                (0, 0.081, 1.62),
                (0.05 * cos(i + 1), 0.081, 1.62 + 0.05 * sin(i + 1)),
                0.005,
                black,
            )
            group(n, x + 0.13, z, pi / 2, "Return manometer")
        for s in [-1, 1]:
            pipe(
                (3.29, -2.84, 2.33 + s * 0.081),
                (3.29, 2.84, 2.33 + s * 0.081),
                0.059,
                steel,
            )
            for z in [-2, -1, 0.37, 1.88]:
                pipe(
                    (3.29, z, 2.33 + s * 0.081),
                    (3.29, z + 0.05, 2.33 + s * 0.081),
                    0.073,
                    brass,
                )
        oil = mat("Sump seep", (0.045, 0.037, 0.027), 0.115, 0.38)
        for side in (-1, 1):
            box(side * 1.52, 0.40, 0.003, 0.026, 4, 0.008, yellow)
            for j in range(12):
                z = rng.uniform(-1.18, 2.18)
                r = rng.uniform(0.08, 0.27)
                pts = [
                    loc(
                        side * 1.44 + cos(a) * r * rng.uniform(0.65, 1.25),
                        z + sin(a) * r * 1.5,
                        0.001 + j * 0.00008,
                    )
                    for a in [tau * i / 36 for i in range(36)]
                ]
                make("Overflow", pts, [list(reversed(range(36)))], oil, 0)

    if room == "north_b4":
        # Backlit directory at the blind end, beyond the East turn.
        n = start()
        box(0, 0, 0.47, 2.66, 0.08, 1.66, gun, 0.024)
        box(0, 0.046, 0.53, 2.56, 0.014, 1.53, black)
        for h in (0.64, 1.32, 1.94):
            box(0, 0.06, h, 2.4, 0.011, 0.014, steel)
        label(-0.43, 0.063, 1.68, "THE LAZARET", 0.18, white)
        label(-0.43, 0.063, 0.99, "NORTH   B4", 0.18, ice)
        for j, t in enumerate(("PHARMACY", "EAST B4   >", "STAIRWELL")):
            label(0.78, 0.063, 1.69 - j * 0.33, t, 0.082, white)
        box(0, 0.075, 2.03, 1.92, 0.1, 0.036, ice)
        group(n, 10.14, 0, -pi / 2, "Ward directory")
        # Dress the cart shelves, leaving the pickup at the near end clear.
        for y in (0.16, 0.54):
            box(5.65, 1.19, y, 0.92, 0.54, 0.028, steel)
            for x in (5.39, 5.86):
                box(x, 1.23, y + 0.03, 0.354, 0.38, 0.21, kraft if y < 0.3 else wall)
                box(x, 1.032, y + 0.08, 0.22, 0.01, 0.095, paper)
                box(x, 1.02, y + 0.136, 0.17, 0.008, 0.018, red)
        for x in (5.22, 6.08):
            for z in (0.97, 1.43):
                pipe((x, z, 0.09), (x, z, 1.16), 0.018, steel)
            pipe((x, 0.97, 1.16), (x, 1.43, 1.16), 0.021, steel)
        for x in (5.27, 5.35, 5.99):
            for z in (1.22, 1.31, 1.4):
                vial(x, z, 1.025)
        for j in range(4):
            box(5.71, 1.35, 1.023 + j * 0.039, 0.26, 0.14, 0.037, paper)
        for j in range(8):
            x, z = 4.55 + rng.uniform(-0.45, 0.42), rng.uniform(0.52, 1.18)
            a = rng.random() * tau
            pipe(
                (x, z, 0.023),
                (x + 0.12 * cos(a), z + 0.12 * sin(a), 0.023),
                0.022,
                paper,
            )
            pipe(
                (x, z, 0.023),
                (x + 0.028 * cos(a), z + 0.028 * sin(a), 0.023),
                0.023,
                red,
            )
        for x, s in [(-8, -1), (-4, 1), (-1.6, 1), (3, -1), (6.37, 1), (8.64, -1)]:
            guard(x, s * 1.50, 2.13, alarm, pi if s == 1 else 0)
        for s in [-1, 1]:
            pipe((-10, s * 1.43, 2.39), (10, s * 1.43, 2.39), 0.036, gun)
            for x in range(-9, 10, 2):
                pipe((x, s * 1.43, 2.39), (x + 0.048, s * 1.43, 2.39), 0.051, steel)
        sign(4.67, 1.55, 1.82, 1.04, 0.18, "+  PHARMACY", pi)
        for j in range(4):
            vial(5.47 + j * 0.097, 1.17 + 0.083 * sin(j * 2), 1.02)
        blood = mat("Discarded gauze", (0.145, 0.012, 0.007), 0.51)
        # A dropped kidney tray and a trailing strip of bloodied dressing.
        n = start()
        box(0, 0, 0.005, 0.325, 0.215, 0.012, steel)
        for side in (-1, 1):
            box(0, side * 0.102, 0.016, 0.32, 0.01, 0.031, steel)
            box(side * 0.156, 0, 0.016, 0.012, 0.2, 0.031, steel)
        group(n, 4.32, 0.48, 0.41, "Spill tray")
        for i in range(23):
            x = 4.36 - i * 0.044
            z = 0.49 + 0.119 * sin(i * 0.36)
            h = (
                0.025 + 0.048 * abs(cos(i * 0.53))
                if i < 6
                else 0.009 + 0.025 * abs(cos(i * 0.53))
            )
            o = box(x, z, h, 0.085, 0.123, 0.012, paper if i % 7 > 1 else blood, 0.003)
            o.rotation_euler.z = 0.72 * cos(i * 0.36)
        for j in range(33):
            x, z = rng.gauss(3.75, 0.175), rng.gauss(0.42, 0.083)
            pipe(
                (x, z, 0.001),
                (x, z, 0.002 + j * 0.00005),
                rng.uniform(0.016, 0.065),
                blood,
            )
        for j in range(91):
            f = rng.random()
            x = 2.27 + f * 1.16
            z = 0.88 - 0.56 * f * f + rng.gauss(0, 0.067)
            r = rng.uniform(0.004, 0.036) * (1.08 - f * 0.7)
            pipe((x, z, 0.001), (x, z, 0.002 + j * 0.000016), r, blood)
        for j in range(13):
            o = box(
                2.26 + 0.10 * sin(j),
                0.83 + j * 0.011,
                0.003 + j * 0.004,
                0.19,
                0.12,
                0.006,
                paper if j % 3 == 0 else blood,
                0.002,
            )
            o.rotation_euler.z = j
        for x, z in [(1.98, 0.52), (2.47, 1.04), (3.72, 0.44)]:
            pipe((x, z, 0.032), (x + 0.11, z + 0.06, 0.032), 0.029, steel)
            pipe((x + 0.11, z + 0.06, 0.032), (x + 0.13, z + 0.071, 0.032), 0.021, red)

    if room == "west_b3":
        sign(0, 8.197, 2.22, 1.49, 0.19, "RECORDS   /   SEALED", pi)
        for s in [-1, 1]:
            box(1.09 * s, 0, 0.001, 0.04, 16.56, 0.002, paper, 0)
            for z in [-6, -0.62, 3.8, 7.36]:
                box(s * 1.47, z, 2.27, 0.14, 1.32, 0.092, gun)
                box(s * 1.396, z, 2.289, 0.012, 1.24, 0.043, ice)
        sign(-1.54, 3.43, 1.12, 1.16, 0.22, "DORMS   >", pi / 2)
        sign(1.54, 3.41, 1.12, 1.18, 0.22, "<   SERVER", -pi / 2, red)
        wool = mat("Insulation", (0.39, 0.247, 0.078), 0.87, 0, 0, 0.08)
        for i in range(17):
            x = 1.19 + rng.uniform(-0.24, 0.21)
            z = rng.uniform(1.26, 2.67)
            length = rng.uniform(0.21, 0.76)
            verts = []
            faces = []
            for j in range(9):
                for k in range(6):
                    verts.append(
                        loc(
                            x + 0.068 * sin(j * 0.7 + i) + rng.uniform(-0.032, 0.032),
                            z + (k - 2.5) * 0.043,
                            2.61 - length * j / 8 + rng.uniform(-0.053, 0.053),
                        )
                    )
                    q = j * 6 + k
                    if j * k:
                        faces.append((q - 7, q - 6, q, q - 1))
            make("Torn insulation", verts, faces, steel if i % 3 == 1 else wool, 0)
        for j in range(27):
            x = rng.uniform(0.53, 1.35)
            z = rng.uniform(1, 2.99)
            verts = [
                loc(
                    x + rng.uniform(0.033, 0.128) * cos(a),
                    z + rng.uniform(0.024, 0.09) * sin(a),
                    rng.uniform(0.002, 0.036),
                )
                for a in [tau * k / 9 for k in range(9)]
            ]
            verts.append(loc(x, z, rng.uniform(0.024, 0.068)))
            make(
                "Loose batting",
                verts,
                [(9, (k + 1) % 9, k) for k in range(9)],
                wool if j % 4 else steel,
                0,
            )

    if room == "server":
        if "diagnostic_wing" in props:
            n = start()
            x, _, z = props["diagnostic_wing"]["pos"]
            box(0, 0, 0.745, 0.83, 0.648, 0.046, steel)
            box(0, 0, 0.791, 0.8, 0.62, 0.009, black)
            for u in (-0.37, 0.37):
                for v in (-0.26, 0.26):
                    box(u, v, 0, 0.047, 0.05, 0.75, gun)
            box(0, -0.238, 0.09, 0.78, 0.062, 0.28, gun)
            for i in range(3):
                box(0.22, -0.09, 0.8 + i * 0.091, 0.286, 0.28, 0.085, gun)
                for j in range(6):
                    box(
                        0.115 + j * 0.039,
                        0.054,
                        0.83 + i * 0.091,
                        0.023,
                        0.011,
                        0.016,
                        amber if j == i else steel,
                    )
            box(-0.115, 0.207, 0.8, 0.434, 0.166, 0.024, gun)
            for i in range(12):
                for j in range(4):
                    box(
                        -0.304 + i * 0.034,
                        0.148 + 0.034 * j,
                        0.824,
                        0.03,
                        0.029,
                        0.009,
                        steel,
                        0.002,
                    )
            for j in range(6):
                box(
                    -0.28 + j * 0.053,
                    -0.205,
                    0.8,
                    0.048,
                    0.21,
                    0.272 - (j % 2) * 0.04,
                    gun if j % 3 else kraft,
                )
                box(-0.28 + j * 0.053, -0.095, 0.864, 0.033, 0.01, 0.087, paper)
            pipe((0.27, 0.21, 0.8), (0.27, 0.21, 0.94), 0.051, steel)
            pipe((0.27, 0.21, 0.94), (0.27, 0.21, 0.943), 0.043, black)
            pipe((0.29, -0.245, 0.81), (0.29, -0.245, 1.45), 0.019, gun)
            pipe((0.29, -0.245, 1.45), (-0.11, -0.13, 1.36), 0.022, gun)
            pipe((-0.11, -0.13, 1.29), (-0.11, -0.13, 1.38), 0.104, gun)
            pipe((-0.11, -0.13, 1.284), (-0.11, -0.13, 1.29), 0.088, amber)
            group(n, x, z, 0, "Diagnostic wing")
        # Open-front security bay. Side return stops short of the chair approach.
        for v in (0.87, 2.43):
            box(3.28, v, 0.02, 0.08, 0.08, 2.13, gun)
            box(2.84, v, 2.07, 1.02, 0.08, 0.09, steel)
            for j in range(13):
                u = 2.41 + j * 0.069
                pipe((u, v, 1.83), (u, v, 2.08), 0.009, gun)
            box(2.85, v, 1.8, 0.98, 0.041, 0.039, gun)
        box(2.86, 1.65, 2.14, 1.1, 1.69, 0.062, gun)
        box(2.57, 1.65, 2.116, 0.065, 1.29, 0.025, ice)
        for j in range(32):
            v = 0.91 + j * 0.047
            pipe((3.275, v, 0.13), (3.275, v, 2.09), 0.008, steel)
        for h in (0.14, 0.84, 1.66, 2.09):
            box(3.256, 1.65, h, 0.05, 1.57, 0.045, gun)
        for u in (-1.05, 1.12):
            box(u, -2.945, 2.005, 1.68, 0.46, 0.095, gun)
            for j in range(12):
                box(u - 0.743 + 0.135 * j, -2.708, 2.025, 0.105, 0.02, 0.04, black)
        for j in range(9):
            x = -0.09 + 0.018 * j
            prev = (x, -2.63, 0.32)
            for k in range(1, 21):
                f = k / 20
                cur = (
                    x + 0.42 * sin(f * pi) + 0.072 * j * f,
                    -2.16 - 0.47 * cos(tau * f),
                    0.021 + 0.299 * (1 - f) ** 12,
                )
                pipe(prev, cur, 0.012, brass if j % 4 == 0 else black)
                prev = cur
        # The return lines rise behind the tank and feed a ceiling manifold.
        for i in range(4):
            u = 2.27 + 0.241 * i
            pipe((u, -3.28, 0.04), (u, -3.28, 2.77), 0.086, steel)
            pipe((u, -3.28, 2.76), (u, 2.14, 2.76), 0.09, gun)
            for h in (0.18, 0.94, 1.98, 2.65):
                pipe(
                    (u, -3.28, h),
                    (u, -3.28, h + 0.072),
                    0.114,
                    brass if h == 0.94 else gun,
                )
        for v in (-1.88, -0.25, 1.6):
            box(2.64, v, 2.63, 1.1, 0.063, 0.045, steel)
        for j in range(3):
            box(-2.51, -2.79, 0.009 + j * 0.065, 0.42, 0.29, 0.061, gun)
            box(-2.51, -2.64, 0.025 + j * 0.065, 0.36, 0.018, 0.022, steel)
            for k in range(3):
                box(
                    -2.66 + k * 0.024, -2.628, 0.03 + j * 0.065, 0.013, 0.008, 0.01, ice
                )
        for j in range(4):
            o = box(
                -2.89 + j * 0.088,
                -2.32 + 0.14 * sin(j * 4),
                0.004 + j * 0.002,
                0.156,
                0.211,
                0.002,
                paper,
                0,
            )
            o.rotation_euler.z = j * 1.72
        # Cooling deck perforations share a single mesh.
        vs, fs = [], []
        for i in range(16):
            for j in range(15):
                for a in range(9):
                    for b in range(9):
                        x = (i - 7.5 + (a - 4) / 11) * 7 / 16
                        z = (j - 7 + (b - 4) / 11) * 7 / 15
                        q = len(vs)
                        vs.extend(
                            loc(
                                x + 0.009 * cos(t * tau / 6),
                                z + 0.009 * sin(t * tau / 6),
                                0.0008,
                            )
                            for t in range(6)
                        )
                        fs.append(tuple(range(q + 5, q - 1, -1)))
        make("Raised air return", vs, fs, black, 0)
        for x in [-1.5, -0.6, 0.67, 1.57]:
            for j in range(8):
                u = x + (j - 3.5) * 0.043
                pipe((u, -2.91, 2), (u, -2.91, 2.086), 0.021, steel)
                prev = (u, -2.91, 2.06)
                for k in range(1, 9):
                    f = k / 8
                    cur = (
                        u - 0.11 * f,
                        -2.91 - 0.47 * f * f,
                        2.06 + 0.54 * sin(f * 1.49),
                    )
                    pipe(prev, cur, 0.016, gun if j % 4 else black)
                    prev = cur
            for y in [0.21, 1.22]:
                image(
                    x,
                    -2.453,
                    y + 0.221,
                    0.71,
                    0.44,
                    [(260, 322), (403, 322), (403, 440), (260, 440)],
                    1.35,
                )
        for s in [-1, 1]:
            for j in range(106):
                # Clip the diagonal weave to the cage frame.
                u = -1.05 + j * 0.037
                lo = max(0.0, u - 1.05)
                hi = min(1.79, u + 1.05)
                if hi > lo:
                    pipe(
                        (3.326, s * (u - lo), 0.18 + lo),
                        (3.326, s * (u - hi), 0.18 + hi),
                        0.003,
                        steel,
                    )
        for z in [-1.095, 0, 1.095]:
            box(3.315, z, 0.042, 0.063, 0.071, 2, gun)
        for y in [0.055, 1.01, 1.98]:
            box(3.315, 0, y, 0.07, 2.21, 0.048, gun)
        for j in range(5):
            prev = (-0.19 + j * 0.034, -2.65, 0.18)
            for k in range(1, 22):
                f = k / 21
                cur = (
                    -0.19 + j * 0.034 + 2.42 * f * f,
                    -2.65 + 1.12 * sin(f * 1.75) + j * 0.041,
                    0.023 + 0.157 * (1 - f) ** 23,
                )
                pipe(prev, cur, 0.016, red if j == 1 else gun)
                prev = cur
        box(2.31, -1.465, 0.002, 0.32, 0.33, 0.045, gun)
        for i in range(6):
            box(2.31, -1.59 + i * 0.05, 0.047, 0.28, 0.016, 0.006, steel)
        sign(-2.73, -3.436, 1.79, 1.32, 0.19, "THE LAZARET")
        n = start()
        box(0, 0, 1.12, 0.52, 0.057, 0.31, gun)
        image(
            0,
            0.034,
            1.274,
            0.49,
            0.28,
            [(122, 469), (215, 465), (220, 518), (123, 525)],
            1.9,
        )
        group(n, -3.14, -2.84, 0.29, "System log")
        guard(-3.39, -2.9, 1.76, amber, pi / 2)

    if room == "lift_lobby":
        n = start()
        box(0, 0, 1.12, 1.51, 0.055, 0.95, gun)
        image(
            0,
            0.031,
            1.59,
            1.45,
            0.89,
            [(886, 51), (1177, 52), (1168, 231), (885, 226)],
            0.82,
        )
        group(n, -3.846, -0.283, pi / 2, "Evacuation map")
        n = start()
        box(0, 0, 0.68, 0.94, 0.037, 1.53, wall)
        label(0, 0.024, 2.01, "THE LAZARET", 0.102, black)
        label(0, 0.024, 1.86, "ORISON  /  BIOTECH", 0.067, black)
        box(0, 0.023, 1.36, 0.74, 0.01, 0.37, gun)
        label(0, 0.031, 1.55, "B3", 0.32, white)
        for j, text in enumerate(["LIFT LOBBY", "CHECKPOINT   >", "BIOSECURITY  >"]):
            label(0, 0.025, 1.23 - j * 0.158, text, 0.082, black)
        group(n, 0.24, 1.977, pi, "Lift directory")
        sign(-0.77, 1.929, 1.89, 0.59, 0.22, "KEY SWITCH", pi, gun, amber)
        sign(0, -2.002, 1.58, 2.34, 0.39, "ORISON   /   BIOTECH", 0, wall, red)
        for x, w in [(-0.59, 0.66), (1.89, 2.26)]:
            box(x, 2.012, 0.98, w, 0.024, 0.062, red)
        for x in [-2.71, -1.28]:
            box(x, 1.795, 0.021, 0.081, 0.099, 2.36, gun)
            for y in [0.09, 0.86, 2.18]:
                box(x, 1.785, y, 0.126, 0.118, 0.074, steel)
        box(-2, 1.784, 2.391, 1.61, 0.14, 0.12, gun)
        box(-2, 1.704, 2.418, 1.21, 0.023, 0.052, amber)
        for i in range(9):
            n = start()
            box(0, 0, 0.001 + i * 0.001, 0.18, 0.091, 0.001, paper, 0)
            box(0.055, 0, 0.002 + i * 0.001, 0.019, 0.089, 0.001, red, 0)
            group(
                n,
                -2.99 + rng.random() * 0.93,
                0.24 + rng.random() * 0.82,
                rng.uniform(-1, 1),
                "Boarding pass",
            )

    if room == "exit_shaft":
        pipe((0, 0, 2.81), (0, 0, 2.95), 0.201, gun)
        pipe(
            (0, 0, 2.708),
            (0, 0, 2.81),
            0.14,
            mat("Lift tungsten", (1, 0.64, 0.31), 0.2, 0, 4),
        )
        for i in range(12):
            a = tau * i / 12
            pipe(
                (0.164 * cos(a), 0.164 * sin(a), 2.82),
                (0.114 * cos(a), 0.114 * sin(a), 2.68),
                0.009,
                gun,
            )
        for h, r in [(2.679, 0.12), (2.746, 0.146)]:
            for i in range(24):
                a = tau * i / 24
                pipe(
                    (r * cos(a), r * sin(a), h),
                    (r * cos(a + tau / 24), r * sin(a + tau / 24), h),
                    0.007,
                    gun,
                )
        n = start()
        image(
            0,
            0,
            1.45,
            1.084,
            0.352,
            [(870, 342), (1087, 337), (1088, 406), (870, 411)],
            0.92,
        )
        group(n, 1.861, 0.31, -pi / 2, "Surface evacuation route")
        for s in [-1, 1]:
            for z in [-1.55, -0.56, 0.68, 1.49]:
                for j in range(4):
                    box(
                        1.862 * s, z, 0.17 + j * 0.032, 0.018, 0.21, 0.018, black, 0.002
                    )
            for z in [-1.6, 1.59]:
                for j in range(4):
                    pipe(
                        (1.848 * s, z + 0.06 * j, 0.873),
                        (1.848 * s, z + 0.06 * j + 0.03, 0.873),
                        0.034,
                        yellow,
                    )
        mark = mat("Rubber transfer", (0.021, 0.017, 0.013), 0.7)
        for r in [0.74, 0.77, 0.79, 1.44, 1.49]:
            for i in range(40):
                a = 0.022 * i
                if rng.random() < 0.23:
                    continue
                pipe(
                    (0.99 - r * cos(a), -1.91 + r * sin(a), -0.001),
                    (0.99 - r * cos(a + 0.022), -1.91 + r * sin(a + 0.022), -0.001),
                    0.006,
                    mark,
                )
        sign(1.91, 0.24, 1.93, 1.14, 0.20, "ORISON  /  BIO", -pi / 2, wall, black)
