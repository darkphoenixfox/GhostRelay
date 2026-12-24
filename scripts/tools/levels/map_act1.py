"""Act I, the Lazaret: the building's floor plans, for the director to approve before
any room is furnished (D-299). Two floors of one rectangular block, 40 x 45.5 m:
B4 (where you wake) and B3 above it. The stairwell, the lift shaft and the tank hall
run through both. Corridors ring each floor; rooms open off them. Spaces that can't
be entered are part of the building too: sealed (a blocked door), collapsed (rubble
in the doorway) or plant (machinery, no door on the player's side).

    python scripts/tools/levels/map_act1.py     # writes docs/maps/act1.svg

Rectangles are (x0, z0, x1, z1) on the map: x east, z south, metres. The painted
rooms (start, hall, lab_storage, office) are where world.json has them.
"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "..", "docs", "maps", "act1.svg")

# kind: room (playable), corridor, sealed, collapsed, plant, vertical (through both floors), painted (the director's)
B4 = [
    ("lz_tank_room", "Tank room", "painted", [(-14.1, 5.8), (-6, 5.8), (-6, 13.5), (-14.1, 13.5)]),
    ("lz_hall", "Hall", "painted", [(-6, 10.5), (3, 10.5), (3, 4), (6, 4), (6, 13.5), (-6, 13.5)]),
    ("lz_decontamination", "Decontamination corridor", "painted", [(-8.63, -3.91), (-5.88, -3.91), (-5.88, 5.84), (-8.63, 5.84)]),
    ("lz_office", "Office", "painted", [(0.5, -2), (8.5, -2), (8.5, 4), (0.5, 4)]),
    ("lz_intake", "Patient intake", "sealed", (-24, 5.8, -14.1, 13.5)),
    ("lz_isolation", "Isolation ward", "collapsed", (-24, -3.91, -8.63, 5.8)),
    ("lz_corridor", "West corridor", "corridor", (-8.93, -20.71, -5.73, -3.91)),
    ("lz_kitchen", "Kitchen", "room", (-24, -11.91, -18, -3.91)),
    ("lz_cafeteria", "Cafeteria", "room", (-18, -11.91, -8.93, -3.91)),
    ("lz_cold_store", "Cold store", "sealed", (-24, -20.71, -14.93, -11.91)),
    ("lz_morgue", "Morgue", "room", (-14.93, -20.71, -8.93, -11.91)),
    ("lz_medbay", "Medbay", "room", (-5.73, -10.91, 1.27, -3.91)),
    ("lz_generator", "Generator room", "room", (1.27, -12.91, 8.5, -3.91)),
    ("lz_lab4b", "Sterile lab 4B", "sealed", (-5.73, -20.71, 1.27, -10.91)),
    ("lz_pharmacy", "Pharmacy store", "room", (1.27, -20.71, 8.5, -12.91)),
    ("lz_atrium", "Central atrium", "sealed", (-5, -2, 0.5, 4)),
    ("lz_air", "Air handling", "plant", [(-5.88, -3.91), (8.5, -3.91), (8.5, -2), (-5, -2), (-5, 4), (3, 4), (3, 10.5), (-5.88, 10.5)]),
    ("lz_north_b4", "North corridor", "corridor", (-8.93, -23.91, 11.7, -20.71)),
    ("lz_east_b4", "East service corridor", "corridor", (8.5, -20.71, 11.7, 4)),
    ("lz_service", "Service bay", "room", (6, 4, 11.7, 13.5)),
    ("lz_pumps", "Coolant pumps", "plant", (11.7, 4, 16, 13.5)),
    ("lz_water", "Water treatment", "plant", (11.7, -23.91, 16, 4)),
    ("lz_stairwell", "Stairwell (to B3)", "vertical", (-8.93, -32, -0.93, -23.91)),
    ("lz_exit_shaft", "Lift shaft (B4 doors welded)", "vertical", (-0.93, -27.91, 3.07, -23.91)),
    ("lz_tank_hall", "Tank hall, floor (entered from B3)", "vertical", (-24, -32, -14, -20.71)),
    ("lz_coolant", "Coolant plant", "plant", (-14, -32, -8.93, -20.71)),
    ("lz_freight", "Freight bay", "collapsed", [(-0.93, -32), (16, -32), (16, -23.91), (3.07, -23.91), (3.07, -27.91), (-0.93, -27.91)]),
]

B3 = [
    ("lz_tank_hall", "Tank hall, gantry (open to below)", "vertical", (-24, -32, -14, -20.71)),
    ("lz_coolant_ctrl", "Coolant control", "sealed", (-14, -32, -8.93, -26)),
    ("lz_observation", "Observation room", "room", (-14, -26, -8.93, -20.71)),
    ("lz_stairwell", "Stairwell (to B4)", "vertical", (-8.93, -32, -0.93, -23.91)),
    ("lz_exit_shaft", "Lift shaft (up to Lowtide)", "vertical", (-0.93, -27.91, 3.07, -23.91)),
    ("lz_lift_lobby", "Lift lobby", "room", (-0.93, -32, 7.07, -27.91)),
    ("lz_sec_lock", "Security lock", "sealed", (3.07, -27.91, 7.07, -23.91)),
    ("lz_checkpoint", "Orison checkpoint", "room", (7.07, -32, 16, -20.71)),
    ("lz_north_b3", "North corridor", "corridor", (-8.93, -23.91, 7.07, -20.71)),
    ("lz_research", "Research lab", "room", (-24, -20.71, -8.93, -8.91)),
    ("lz_dorms", "Staff dorms", "room", (-24, -8.91, -8.93, 1)),
    ("lz_showers", "Showers and lockers", "sealed", (-24, 1, -8.93, 13.5)),
    ("lz_west_b3", "West corridor", "corridor", (-8.93, -20.71, -5.73, -3.91)),
    ("lz_armory", "Armory", "room", (-5.73, -20.71, 1.27, -10.91)),
    ("lz_server", "Server room", "room", (-5.73, -10.91, 1.27, -3.91)),
    ("lz_maintenance", "Maintenance (hatch to B4)", "room", (1.27, -20.71, 8.5, -14.91)),
    ("lz_security", "Security wing", "room", (1.27, -14.91, 8.5, -3.91)),
    ("lz_east_b3", "East corridor", "corridor", (8.5, -20.71, 11.7, 13.5)),
    ("lz_offices", "Admin offices", "collapsed", (11.7, -20.71, 16, 13.5)),
    ("lz_records", "Records and conference", "sealed", (-8.93, -3.91, 8.5, 13.5)),
]

# Doors: (floor, room a, room b, kind) - open, locked (a puzzle or key opens it), blocked (never opens:
# rubble, welded, or a sealed room), hatch (between floors), window (see through, no way through).
DOORS = [
    ("B4", "lz_office", "lz_atrium", "window"),
    ("B4", "lz_tank_room", "lz_hall", "open"), ("B4", "lz_tank_room", "lz_decontamination", "open"), ("B4", "lz_hall", "lz_office", "open"),
    ("B4", "lz_tank_room", "lz_intake", "blocked"), ("B4", "lz_decontamination", "lz_isolation", "blocked"),
    ("B4", "lz_decontamination", "lz_corridor", "open"),
    ("B4", "lz_corridor", "lz_cafeteria", "open"), ("B4", "lz_cafeteria", "lz_kitchen", "open"),
    ("B4", "lz_corridor", "lz_morgue", "open"), ("B4", "lz_morgue", "lz_cold_store", "blocked"),
    ("B4", "lz_corridor", "lz_medbay", "open"), ("B4", "lz_corridor", "lz_lab4b", "blocked"),
    ("B4", "lz_corridor", "lz_north_b4", "open"),
    ("B4", "lz_north_b4", "lz_stairwell", "open"), ("B4", "lz_north_b4", "lz_exit_shaft", "blocked"),
    ("B4", "lz_north_b4", "lz_coolant", "blocked"),
    ("B4", "lz_north_b4", "lz_east_b4", "open"), ("B4", "lz_north_b4", "lz_pharmacy", "locked"),
    ("B4", "lz_east_b4", "lz_generator", "open"), ("B4", "lz_east_b4", "lz_water", "blocked"),
    ("B4", "lz_hall", "lz_service", "locked"), ("B4", "lz_service", "lz_east_b4", "open"),
    ("B4", "lz_service", "lz_pumps", "blocked"),
    ("B3", "lz_stairwell", "lz_north_b3", "locked"),
    ("B3", "lz_north_b3", "lz_observation", "open"), ("B3", "lz_observation", "lz_tank_hall", "window"),
    ("B3", "lz_north_b3", "lz_west_b3", "open"), ("B3", "lz_north_b3", "lz_checkpoint", "open"),
    ("B3", "lz_north_b3", "lz_maintenance", "open"),
    ("B3", "lz_west_b3", "lz_research", "open"), ("B3", "lz_research", "lz_tank_hall", "locked"),
    ("B3", "lz_west_b3", "lz_dorms", "open"), ("B3", "lz_west_b3", "lz_server", "open"),
    ("B3", "lz_west_b3", "lz_records", "blocked"), ("B3", "lz_dorms", "lz_showers", "blocked"),
    ("B3", "lz_east_b3", "lz_security", "locked"), ("B3", "lz_security", "lz_armory", "locked"),
    ("B3", "lz_east_b3", "lz_checkpoint", "open"), ("B3", "lz_east_b3", "lz_offices", "blocked"),
    ("B3", "lz_maintenance", "lz_east_b3", "open"),
    ("B3", "lz_checkpoint", "lz_lift_lobby", "locked"), ("B3", "lz_lift_lobby", "lz_exit_shaft", "locked"),
    ("B3", "lz_checkpoint", "lz_sec_lock", "blocked"),
]
HATCHES = [("lz_maintenance", "lz_pharmacy", "hatch down to the pharmacy store")]

FILL = {"room": "#3a3f47", "painted": "#2f5a6e", "corridor": "#26303d", "sealed": "#1b1b1f",
        "collapsed": "#2a1a18", "plant": "#1d2420", "vertical": "#3b3352"}
LABEL = {"room": "#e8e8ea", "painted": "#d9f3ff", "corridor": "#9fb2c8", "sealed": "#8a8a92",
         "collapsed": "#c79286", "plant": "#86a08e", "vertical": "#cbbcf0"}
DOORC = {"open": "#4ade80", "locked": "#fbbf24", "blocked": "#ef4444", "window": "#7dd3fc"}


def poly(shape):
    if isinstance(shape, tuple):
        x0, z0, x1, z1 = shape
        return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
    return shape


def edges(p):
    return [(p[i], p[(i + 1) % len(p)]) for i in range(len(p))]


def shared(pa, pb):
    """The middle of the longest stretch of wall two room outlines share, and its direction."""
    best = None
    for a0, a1 in edges(pa):
        for b0, b1 in edges(pb):
            if abs(a0[0] - a1[0]) < 1e-6 and abs(b0[0] - b1[0]) < 1e-6 and abs(a0[0] - b0[0]) < 0.06:
                lo = max(min(a0[1], a1[1]), min(b0[1], b1[1]))
                hi = min(max(a0[1], a1[1]), max(b0[1], b1[1]))
                if hi - lo > 0.5 and (best is None or hi - lo > best[0]):
                    best = (hi - lo, (a0[0], (lo + hi) / 2), "v")
            if abs(a0[1] - a1[1]) < 1e-6 and abs(b0[1] - b1[1]) < 1e-6 and abs(a0[1] - b0[1]) < 0.06:
                lo = max(min(a0[0], a1[0]), min(b0[0], b1[0]))
                hi = min(max(a0[0], a1[0]), max(b0[0], b1[0]))
                if hi - lo > 0.5 and (best is None or hi - lo > best[0]):
                    best = (hi - lo, ((lo + hi) / 2, a0[1]), "h")
    return best


def centroid(p):
    a = cx = cz = 0.0
    for (x0, z0), (x1, z1) in edges(p):
        c = x0 * z1 - x1 * z0
        a += c
        cx += (x0 + x1) * c
        cz += (z0 + z1) * c
    return (cx / (3 * a), cz / (3 * a))


def floor_svg(name, rooms, ox, S):
    out = []
    X = lambda x: ox + (x + 24) * S
    Z = lambda z: 70 + (z + 32) * S
    shapes = {rid: poly(sh) for rid, _, _, sh in rooms}
    for rid, label, kind, sh in rooms:
        p = shapes[rid]
        pts = " ".join(f"{X(x):.1f},{Z(z):.1f}" for x, z in p)
        hatch = ' fill-opacity="1"'
        out.append(f'<polygon points="{pts}" fill="{FILL[kind]}" stroke="#0b0b0d" stroke-width="2"{hatch}/>')
        if kind in ("sealed", "collapsed", "plant"):
            out.append(f'<polygon points="{pts}" fill="url(#h_{kind})" stroke="none"/>')
    # The building's outer wall.
    out.append(f'<rect x="{X(-24):.1f}" y="{Z(-32):.1f}" width="{40 * S:.1f}" height="{45.5 * S:.1f}" fill="none" stroke="#e5e7eb" stroke-width="4"/>')
    for fl, a, b, kind in DOORS:
        if fl != name or a not in shapes or b not in shapes:
            continue
        s = shared(shapes[a], shapes[b])
        if not s:
            out.append(f'<!-- no shared wall {a} {b} -->')
            continue
        (x, z), d = s[1], s[2]
        w = (4.22 if b == "lz_atrium" else 1.2) * S
        if d == "v":
            out.append(f'<rect x="{X(x) - 4:.1f}" y="{Z(z) - w / 2:.1f}" width="8" height="{w:.1f}" fill="{DOORC[kind]}"/>')
        else:
            out.append(f'<rect x="{X(x) - w / 2:.1f}" y="{Z(z) - 4:.1f}" width="{w:.1f}" height="8" fill="{DOORC[kind]}"/>')
        if kind == "blocked":
            out.append(f'<text x="{X(x):.1f}" y="{Z(z) + 5:.1f}" font-size="15" font-weight="bold" fill="#fff" text-anchor="middle">×</text>')
    for rid, label, kind, sh in rooms:
        cx, cz = centroid(shapes[rid])
        if rid == "lz_air":
            cx, cz = -1.5, 6.5
        if rid == "lz_east_b4":
            cx, cz = 10.1, -8
        if rid == "lz_freight":
            cx, cz = 9.5, -28
        if rid == "lz_hall":
            cx, cz = -1.5, 12
        vertical = rid in ("lz_corridor", "lz_west_b3", "lz_east_b4", "lz_east_b3")
        tr = f' transform="rotate(-90 {X(cx):.1f} {Z(cz):.1f})"' if vertical else ""
        tag = {"sealed": " · sealed", "collapsed": " · collapsed", "plant": " · plant, no access"}.get(kind, "")
        words = label.split(" (")
        lines = [words[0]] + ([("(" + words[1])] if len(words) > 1 else [])
        if tag:
            lines.append(tag.strip(" ·"))
        for i, ln in enumerate(lines):
            y = Z(cz) + (i - (len(lines) - 1) / 2) * 15
            out.append(f'<text x="{X(cx):.1f}" y="{y + 5:.1f}" font-size="{13 if i == 0 else 11}" fill="{LABEL[kind]}" '
                       f'text-anchor="middle" font-family="Segoe UI, Arial"{tr}>{ln}</text>')
    out.append(f'<text x="{X(-24):.1f}" y="52" font-size="22" font-weight="bold" fill="#e5e7eb" font-family="Segoe UI, Arial">{name}'
               + (" · where you wake" if name == "B4" else " · one floor up") + '</text>')
    return out


def main():
    S = 17.0
    W = int(2 * 40 * S + 160)
    H = int(45.5 * S + 230)
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
           '<defs>']
    for k, c in (("sealed", "#55555c"), ("collapsed", "#7a3a30"), ("plant", "#3d5a46")):
        out.append(f'<pattern id="h_{k}" width="10" height="10" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">'
                   f'<line x1="0" y1="0" x2="0" y2="10" stroke="{c}" stroke-width="3"/></pattern>')
    out.append('</defs>')
    out.append(f'<rect width="{W}" height="{H}" fill="#0f1115"/>')
    out.append('<text x="40" y="28" font-size="24" font-weight="bold" fill="#f4f4f5" font-family="Segoe UI, Arial">'
               'Act I · The Lazaret: one building, two floors, 40 × 45.5 m</text>')
    out += floor_svg("B4", B4, 40, S)
    out += floor_svg("B3", B3, 40 + 40 * S + 80, S)
    # Legend.
    y = int(70 + 45.5 * S + 40)
    x = 40
    for kind, name in (("painted", "your painted room"), ("room", "room"), ("corridor", "corridor"), ("vertical", "through both floors"),
                       ("sealed", "sealed"), ("collapsed", "collapsed"), ("plant", "plant, no access")):
        out.append(f'<rect x="{x}" y="{y}" width="22" height="16" fill="{FILL[kind]}" stroke="#555"/>')
        if kind in ("sealed", "collapsed", "plant"):
            out.append(f'<rect x="{x}" y="{y}" width="22" height="16" fill="url(#h_{kind})"/>')
        out.append(f'<text x="{x + 30}" y="{y + 13}" font-size="13" fill="#d4d4d8" font-family="Segoe UI, Arial">{name}</text>')
        x += 40 + len(name) * 7
    y += 34
    x = 40
    for kind, name in (("open", "door"), ("locked", "locked door (puzzle or key)"), ("blocked", "blocked door: rubble, welded or sealed"), ("window", "observation window")):
        out.append(f'<rect x="{x}" y="{y + 4}" width="22" height="8" fill="{DOORC[kind]}"/>')
        out.append(f'<text x="{x + 30}" y="{y + 13}" font-size="13" fill="#d4d4d8" font-family="Segoe UI, Arial">{name}</text>')
        x += 40 + len(name) * 7
    y += 30
    out.append(f'<text x="40" y="{y}" font-size="13" fill="#a1a1aa" font-family="Segoe UI, Arial">'
               'Between floors: the stairwell, the lift shaft (the way out, up to Lowtide), the double-height tank hall, '
               'and a maintenance hatch from B3 down into the B4 pharmacy store.</text>')
    out.append('</svg>')
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
    print(os.path.abspath(OUT))


if __name__ == "__main__":
    main()
