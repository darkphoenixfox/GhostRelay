"""An act laid out from its floor plans (D-299): every room the size and in the place the
plan draws it, every door where two of the plan's spaces share a wall, and the spaces
no one enters (sealed, collapsed, plant) on the editor's map as zones.

The plan (levels/map_act1.py) is the source: FLOORS {level: [(id, label, kind, shape)]}
and DOORS [(level, a, b, kind)]. A room on two floors (a stairwell, a shaft, a two-storey
hall) lives on its HOME floor; on the other floor the plan's shape is drawn as a zone.

    open / locked  a door both ways (the act's own events lock it and say why)
    blocked        a door that never opens: a prop on the room's wall with a line to say
                   why (rubble, a weld, a sealed room), as every locked door is (director)
    window         nothing here: the rooms' own props show it
"""
import math

from kit import DOOR_W, INSET, link, keep_link, msg, r, when_prop

PLAYABLE = ("room", "corridor", "painted", "vertical")
WHY = {
    "sealed": "The door is sealed shut. Hazard tape, a quarantine notice and a dead lock: there's no way through.",
    "collapsed": "The doorway is choked with rubble and twisted steel. There's no way through.",
    "plant": "A plant room door, welded shut. Machinery hums somewhere behind it.",
    "vertical": "The doors are welded shut.",
}


ACT1_BLOCKED = {
    "shut_sec_lock": "Three red lights. The security shutter won't budge.",
    "shut_cold_store": "The cold store is under quarantine. The latch won't move.",
    "shut_lab4b": "Lab 4B is sealed. The reader stays red.",
    "shut_records": "Records is locked. The doors won't slide apart.",
    "shut_showers": "The showers are sealed off. The lock light is red.",
    "shut_offices": "The office doors are locked. The reader stays red.",
    "shut_pumps": "The shutter to the pump room is locked down.",
    "shut_water": "The water plant shutter won't lift.",
    "shut_coolant": "The coolant plant shutter is locked down.",
    "shut_exit_shaft": "The shutter blocks the lift shaft. No way up from here.",
    "shut_north_b4": "The shutter to B4 won't lift."
}


def rect(shape):
    if isinstance(shape, tuple):
        return shape
    xs = [p[0] for p in shape]
    zs = [p[1] for p in shape]
    return (min(xs), min(zs), max(xs), max(zs))


def poly(shape):
    if isinstance(shape, tuple):
        x0, z0, x1, z1 = shape
        return [[x0, z0], [x1, z0], [x1, z1], [x0, z1]]
    return [list(p) for p in shape]


def shared(a, b):
    """The wall rectangles a and b share: ("x" or "z", the wall's line, lo, hi) along the other axis."""
    ax0, az0, ax1, az1 = a
    bx0, bz0, bx1, bz1 = b
    for line_a, line_b, axis in ((ax1, bx0, "x"), (ax0, bx1, "x"), (az1, bz0, "z"), (az0, bz1, "z")):
        if abs(line_a - line_b) < 0.06:
            lo, hi = ((max(az0, bz0), min(az1, bz1)) if axis == "x" else (max(ax0, bx0), min(ax1, bx1)))
            if hi - lo > DOOR_W + 0.2:
                return axis, line_a, lo, hi
    return None


def resize(room, w, d):
    """The room at its plan size: things within 0.8 m of a wall keep their distance from it,
    the rest spread or close in with the room."""
    ow, od = room.w, room.d

    def fx(x):
        return _fit(x, ow / 2, w / 2)

    def fz(z):
        return _fit(z, od / 2, d / 2)

    for p in room.props + room.items + room.meshes + room.emitters + room.lights:
        p["pos"] = [r(fx(p["pos"][0])), p["pos"][1], r(fz(p["pos"][2]))]
    for p in room.props:   # nothing longer than the room is now (pipes and ducts the room's length)
        sx, sy, sz = p["size"]
        if not p.get("rot"):
            p["size"] = [r(min(sx, w - 0.1)), sy, r(min(sz, d - 0.1))]
    for e in room.enemies:
        e["pos"] = [r(fx(e["pos"][0])), r(fz(e["pos"][1]))]
        if "patrol" in e:
            e["patrol"] = [[r(fx(x)), r(fz(z))] for x, z in e["patrol"]]
    for a in room.areas:
        a["poly"] = [[r(fx(x)), r(fz(z))] for x, z in a["poly"]]
    for k, v in room.spawns.items():
        room.spawns[k] = [r(fx(v[0])), r(fz(v[1])), v[2]]
    if room.cams:
        room.cams = [(c[0], [r(fx(c[1][0])), c[1][1], r(fz(c[1][2]))], [r(fx(c[2][0])), c[2][1], r(fz(c[2][2]))],
                      [[r(w / 2 * math.copysign(1, x)), r(d / 2 * math.copysign(1, z))] for x, z in c[3]]) + tuple(c[4:])
                     for c in room.cams]
    room.w, room.d = w, d
    room.floor = [[-w / 2, d / 2], [w / 2, d / 2], [w / 2, -d / 2], [-w / 2, -d / 2]]


def _fit(v, old, new):
    if abs(v) > old - 0.8:
        return math.copysign(max(new - (old - abs(v)), 0.0), v)
    return v * (new - 0.8) / max(old - 0.8, 0.01)


def build(rooms, floors, doors, home, keep_doors):
    """Lays the act out. Returns {id: (pos, rot)} for the rooms and the map's zones
    {id: {name, kind, act, level, poly}} and room labels {id: {name, kind, level}}."""
    by_id = {room.id: room for room in rooms}
    level_of = dict(home)
    shape, label, kind = {}, {}, {}
    for lv, entries in floors.items():
        for id, name, k, sh in entries:
            if id in by_id and k in PLAYABLE:
                level_of.setdefault(id, lv)
                if level_of[id] == lv:
                    shape[id], label[id], kind[id] = sh, name, k
    placed, zones = {}, {}
    for lv, entries in floors.items():
        for id, name, k, sh in entries:
            if id in shape and level_of[id] == lv:
                continue
            zid = id if id not in by_id else f"{id}_{lv.lower()}"
            zones[zid] = {"name": name, "kind": "vertical" if k == "vertical" else k, "act": rooms[0].act, "level": lv, "poly": [[r(x), r(z)] for x, z in poly(sh)]}
    for id, room in by_id.items():
        if id not in shape:
            continue
        x0, z0, x1, z1 = rect(shape[id])
        if not room.keep:
            resize(room, x1 - x0, z1 - z0)
            placed[id] = ((x0 + x1) / 2, (z0 + z1) / 2), 0
    used = {}   # room id -> [(wall, offset)] of its doors so far

    def centre(id):
        x0, z0, x1, z1 = rect(shape[id])
        return (x0 + x1) / 2, (z0 + z1) / 2

    def wall_of(id, axis, line):
        cx, cz = centre(id)
        if axis == "x":   # the wall, and the room's middle along it (doors are offset from there)
            return ("e" if line > cx else "w"), cz
        return ("s" if line > cz else "n"), cx

    def spot(ids, axis, lo, hi):
        """A free place along the shared wall: its middle, else the nearest place 1.6 m clear of the doors there."""
        mid = (lo + hi) / 2
        for step in [0] + [s * k * 0.4 for k in range(1, 40) for s in (1, -1)]:
            at = mid + step
            if at - DOOR_W / 2 < lo + 0.3 or at + DOOR_W / 2 > hi - 0.3:
                continue
            if all(abs(at - u) >= 1.6 for id in ids for (wl, u) in used.get(id, []) if wl == (axis, round(_line(id, axis), 2))):
                return at
        return mid

    lines = {}

    def _line(id, axis):
        return lines[(id, axis)]

    for lv, a, b, k in doors:
        if k == "window":
            continue
        ra, rb = rect(_shape_on(floors, lv, a)), rect(_shape_on(floors, lv, b))
        sh = shared(ra, rb)
        if sh is None:
            raise SystemExit(f"plan: {a} and {b} share no wall wide enough for a door")
        axis, line, lo, hi = sh
        live = [x for x in (a, b) if x in shape]   # a room through two floors has doors on both
        if k == "blocked" or len(live) < 2:
            for x in live:
                room = by_id[x]
                if room.keep:
                    continue
                other = b if x == a else a
                lines[(x, axis)] = line
                at = spot([x], axis, lo, hi)
                wall, c = wall_of(x, axis, line)
                off = at - (centre(x)[1] if axis == "x" else centre(x)[0])
                name = "shut_" + other.replace("lz_", "")
                if x == "lz_morgue" and name == "shut_cold_store":
                    off = 2.65  # south of the drawer bank
                    at = centre(x)[1] + off
                px, pz = room.wall_point(wall, off, 0.04)
                ok = _kind_on(floors, lv, other)
                line_text = ACT1_BLOCKED.get(name) if x.startswith("lz_") else None
                room.prop(name, px, pz, DOOR_W, 0.08, 2.2, [0.12, 0.12, 0.13], rot=0 if wall in ("n", "s") else 90, block=False,
                          desc=line_text or f"a shut door to the {_label_on(floors, lv, other).lower()}: " + {"sealed": "hazard tape, a quarantine notice", "collapsed": "rubble spilling through its frame", "plant": "a plant room door, welded"}.get(ok, "welded shut"))
                room.on(when_prop(name), msg(line_text or WHY.get(ok, WHY["vertical"])), name=f"The way to the {_label_on(floors, lv, other).lower()} is shut")
                used.setdefault(x, []).append(((axis, round(line, 2)), at))
            continue
        ka = keep_doors.get((a, b))
        kb = keep_doors.get((b, a))
        if not (ka or kb) and (by_id[a].keep or by_id[b].keep):
            continue   # the director's rooms keep their own doors
        for x in (a, b):
            lines[(x, axis)] = line
        at = spot([a, b], axis, lo, hi)
        wa, ca = wall_of(a, axis, line)
        wb, cb = wall_of(b, axis, line)
        ka = keep_doors.get((a, b))
        kb = keep_doors.get((b, a))
        if ka or kb:
            kr, other, did = (by_id[a], by_id[b], ka) if ka else (by_id[b], by_id[a], kb)
            import json, os
            spec = json.load(open(os.path.join(os.path.dirname(__file__), "..", "..", "..", "assets", "rooms", kr.id, "spec.json"), encoding="utf-8"))
            d = next(d for d in spec["doors"] if d["id"] == did)
            kx = sum(p[0] for p in d["zone"]) / len(d["zone"])
            kz = sum(p[1] for p in d["zone"]) / len(d["zone"])
            ow, oc = wall_of(other.id, axis, line)
            # the keep room's door, on the map, decides where the other side's door is
            kpos = _keep_pos(kr.id)
            at = (kz + kpos[1]) if axis == "x" else (kx + kpos[0])
            sp = spec.get("spawns", {}).get(d.get("spawn_back", ""), None)
            keep_link(kr, did, other, ow, at - oc, zone=d["zone"], spawn=_keep_spawn(spec, d, kr, other))
            used.setdefault(other.id, []).append(((axis, round(line, 2)), at))
            continue
        link(by_id[a], wa, at - ca, by_id[b], wb, at - cb, width=DOOR_W)
        for x in (a, b):
            used.setdefault(x, []).append(((axis, round(line, 2)), at))
    names = {id: {"name": label[id], "kind": "room" if kind[id] == "painted" else kind[id], "level": level_of[id]} for id in shape}
    return placed, zones, names


_KEEP_POS = {}


def _keep_pos(id):
    if id not in _KEEP_POS:
        import json, os
        w = json.load(open(os.path.join(os.path.dirname(__file__), "..", "..", "..", "assets", "rooms", "world.json"), encoding="utf-8"))
        _KEEP_POS[id] = w["rooms"][id]["pos"]
    return _KEEP_POS[id]


def _keep_spawn(spec, d, kr, other):
    """Where she arrives in the kept room through this door: its old spawn by the door, if any."""
    cx = sum(p[0] for p in d["zone"]) / len(d["zone"])
    cz = sum(p[1] for p in d["zone"]) / len(d["zone"])
    best = None
    for k, v in spec.get("spawns", {}).items():
        dist = math.hypot(v[0] - cx, v[1] - cz)
        if dist < 1.6 and (best is None or dist < best[0]):
            best = (dist, v)
    return best[1] if best else [r(cx), r(cz), 0]


def _shape_on(floors, lv, id):
    for i, _, _, sh in floors[lv]:
        if i == id:
            return sh
    raise SystemExit(f"plan: {id} is not on {lv}")


def _kind_on(floors, lv, id):
    return next(k for i, _, k, _ in floors[lv] if i == id)


def _label_on(floors, lv, id):
    return next(n for i, n, _, _ in floors[lv] if i == id).split(" (")[0]
