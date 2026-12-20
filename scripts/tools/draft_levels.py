"""Writes the drafted rooms of every act (D-290) from scripts/tools/levels/act*.py:

    python scripts/tools/draft_levels.py            # specs, BACKDROP.md, world.json, ToDo/backdrops
    python scripts/tools/draft_levels.py --force    # also rooms edited since they were drafted
    python scripts/tools/draft_levels.py --act II   # one act only

New rooms get spec.json (primitives, cameras, doors, spawns, lights, items,
enemies, events) and BACKDROP.md (what each camera sees, for painting). A room
already painted (keep=True) only gets its new doors, spawns, meshes and events
added. A drafted room whose spec.json was changed in the editor since the last
draft is left alone (its hash is in .draft) unless --force.

Prints the rooms whose greybox must be (re)built with build_room.py.
"""
import hashlib
import importlib
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(HERE, "levels"))
import fit  # noqa: E402
import plan  # noqa: E402
ROOMS = os.path.join(ROOT, "assets", "rooms")
TODO = os.path.join(ROOT, "ToDo")
ACTS = [("act1", "I", "The Lazaret"), ("act2", "II", "Lowtide"), ("act3", "III", "The Mast")]
ACT_X = {"I": 0.0, "II": 160.0, "III": 320.0}   # each act's map is laid out apart from the others


def dump(v):
    return json.dumps(v, indent=1, ensure_ascii=False) + "\n"


def digest(text):
    return hashlib.sha1(text.encode("utf-8")).hexdigest()


def merge_keep(room):
    """An existing room: its spec with this draft's new doors, spawns, meshes, items, enemies and events."""
    path = os.path.join(ROOMS, room.id, "spec.json")
    spec = json.load(open(path, encoding="utf-8"))
    mine = {d["id"]: d for d in room.doors}   # the draft's own doors (and their spawns) follow the draft
    spec["doors"] = [mine.pop(d["id"], d) for d in spec.get("doors", [])] + list(mine.values())
    for k, v in room.spawns.items():
        spec.setdefault("spawns", {})[k] = v
    for key, idk in (("meshes", "id"), ("items", "id"), ("enemies", "id")):
        have = {x.get(idk) for x in spec.get(key, []) if x.get(idk)}
        for x in getattr(room, key):
            if x.get(idk) and x[idk] in have:
                continue
            spec.setdefault(key, []).append(x)
    names = {json.dumps(e, sort_keys=True) for e in spec.get("events", [])}
    for e in room.events:
        if json.dumps(e, sort_keys=True) not in names:
            spec.setdefault("events", []).append(e)
    for k, v in room.panels.items():
        spec.setdefault("panels", {}).setdefault(k, v)
    return spec


# --- what a camera sees ---------------------------------------------------------
def basis(pos, look):
    f = [look[i] - pos[i] for i in range(3)]
    n = math.sqrt(sum(v * v for v in f)) or 1.0
    f = [v / n for v in f]
    rt = [f[2] * 1.0 - 0.0, 0.0, 0.0 - f[0] * 1.0]   # forward x up(0,1,0) -> right = (-f.z, 0, f.x) flipped below
    rt = [-f[2], 0.0, f[0]]
    n = math.sqrt(sum(v * v for v in rt)) or 1.0
    rt = [v / n for v in rt]
    up = [rt[1] * f[2] - rt[2] * f[1], rt[2] * f[0] - rt[0] * f[2], rt[0] * f[1] - rt[1] * f[0]]
    return f, rt, up


def in_view(cam, p, fov):
    pos, look = cam[1], cam[2]
    f, rt, up = basis(pos, look)
    d = [p[i] - pos[i] for i in range(3)]
    z = sum(d[i] * f[i] for i in range(3))
    if z <= 0.2:
        return False, 0
    x = sum(d[i] * rt[i] for i in range(3)) / z
    y = sum(d[i] * up[i] for i in range(3)) / z
    tv = math.tan(math.radians(fov) / 2)
    th = tv * 16 / 9
    return abs(x) <= th * 1.05 and abs(y) <= tv * 1.05, z


def where(x, room):
    """Left / centre / right as the camera sees a point (screen x)."""
    return "left" if x < -0.33 else ("right" if x > 0.33 else "centre")


def screen_x(cam, p):
    pos, look = cam[1], cam[2]
    f, rt, up = basis(pos, look)
    d = [p[i] - pos[i] for i in range(3)]
    z = sum(d[i] * f[i] for i in range(3)) or 1e-6
    return sum(d[i] * rt[i] for i in range(3)) / z / (math.tan(math.radians(60) / 2) * 16 / 9)


def placed(room, pos, look, text, fight=False):
    """The camera's description, opening with where it really hangs and looks (the kit may move
    a camera to see more of its zone, D-291): its own "From ...:" is replaced."""
    x, z = pos[0], pos[2]
    ns = "north" if z < -room.d / 6 else "south" if z > room.d / 6 else ""
    ew = "west" if x < -room.w / 6 else "east" if x > room.w / 6 else ""
    if ns and ew:
        spot = f"high in the {ns}-{ew} corner"
    elif ns or ew:
        wall = ns or ew
        along = (("west end" if x < -room.w / 6 else "east end" if x > room.w / 6 else "middle") if ns
                 else ("north end" if z < -room.d / 6 else "south end" if z > room.d / 6 else "middle"))
        spot = f"high on the {wall} wall, at its {along}" if along != "middle" else f"high over the middle of the {wall} wall"
    else:
        spot = "high over the middle of the room"
    a = math.degrees(math.atan2(look[0] - pos[0], -(look[2] - pos[2]))) % 360   # 0 = north, 90 = east
    names = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
    head = f"From {spot}, looking {names[int((a + 22.5) // 45) % 8]}"
    fight = fight or text.startswith(("A fight camera", "FIGHT"))
    i = text.find(":")
    if 0 < i < 200 and ("looking" in text[:i] or text[:i].lower().startswith(("from", "high", "a fight", "fight"))):   # its own "From ... looking ...:" goes
        text = text[i + 1:].lstrip()
    return f"{'A fight camera, wide. ' if fight else ''}{head}: {text}"


def backdrop_md(room, rooms_by_id, act_name):
    lines = [f"# {room.title} (`{room.id}`)", "",
             f"Act {room.act}, {act_name}. Draft room (D-290): primitives only, ready for its backdrops.", ""]
    if room.purpose:
        lines += [f"**In play:** {room.purpose}", ""]
    w = round(room.w, 2)
    d = round(room.d, 2)
    lines += ["## The room", "", room.look, "",
              f"Size: {w} m wide (x) by {d} m deep (z), walls {room.h} m high. North is the far wall (z = -{d / 2}), south the near wall (z = +{d / 2}).", "",
              "Doors:"]
    for dr in room.doors:
        other = rooms_by_id.get(dr["to"])
        lab = room.desc.get("door_" + dr["to"], "a door")
        state = " (starts locked)" if dr.get("locked") else ""
        lines.append(f"- to **{other.title if other else dr['to']}**: {lab}{state}")
    lines.append("")
    lines += ["Not part of the backdrop (3D models drawn live over it, listed in ToDo): enemies, pickups, "
              "and meshes (" + (", ".join(sorted({m['type'] for m in room.meshes})) or "none") + ").", ""]
    for cam in room.camera_list():
        cid, pos, look, zone = cam[:4]
        extra = cam[4] if len(cam) > 4 else {}
        fov = extra.get("fov", room.fov)
        lines += [f"## Camera {cid}", "",
                  f"From ({pos[0]}, {pos[1]}, {pos[2]}) looking at ({look[0]}, {look[1]}, {look[2]}), field of view {fov} degrees vertical. Render colour at 2560x1440 against the registered 1920x1080 depth grid."
                  + (" A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up." if extra.get("combat") else ""), ""]
        if room.see.get(cid):
            lines += [placed(room, pos, look, room.see[cid], extra.get("combat", False)), ""]
        seen = []
        for p in room.props:
            c = [p["pos"][0], p["pos"][1] + p["size"][1] / 2, p["pos"][2]]
            ok, dist = in_view(cam, c, fov)
            if ok and p["name"] in room.desc:
                seen.append((dist, f"- {room.desc[p['name']]} ({where(screen_x(cam, c), room)}, {dist:.1f} m)"))
        if seen:
            lines += ["In view, nearest first:"] + [s for _, s in sorted(seen)] + [""]
    lines += ["## Paint notes", "",
              "- Keep the greybox framing: the depth map (`cam_<id>_depth.png`) is made from these primitives, so walls, "
              "floor and large furniture must stay where they are. Detail, texture, dirt and light are free.",
              "- Doors are painted closed; the door transition shows them opening.",
              "- Glass props (see-through) need the glass layer in the PSD (D-042)."]
    return "\n".join(lines) + "\n"


def fit_act(rooms, act):
    """Places the act's rooms on the map so the place could be built (D-297): doors meet
    wall to wall, nothing overlaps; drafted rooms may turn; passages are added where
    two rooms can't meet. Returns the passage rooms (already linked in) and the map
    places {id: (pos, rot)}."""
    world = json.load(open(os.path.join(ROOMS, "world.json"), encoding="utf-8"))
    by = {r.id: r for r in rooms}

    def floor_of(id):
        if id in by and not by[id].keep:
            return by[id].floor
        return json.load(open(os.path.join(ROOMS, id, "spec.json"), encoding="utf-8"))["floor"]

    nodes, edges, fixed = {}, {}, {}
    for room in rooms:
        fl = floor_of(room.id)
        nodes[room.id] = {"rect": fit.bbox(fl), "doors": {}}
        edges.setdefault(room.id, [])
    for room in rooms:
        for d in room.doors:
            if d["to"] in nodes and d["to"] != room.id:
                nodes[room.id]["doors"][d["to"]] = fit.door_wall(floor_of(room.id), d["zone"])
                for x, y in ((room.id, d["to"]), (d["to"], room.id)):
                    if y not in edges[x]:
                        edges[x].append(y)
    # A pair needs a door on both sides.
    for k in edges:
        edges[k] = [o for o in edges[k] if o in nodes[k]["doors"] and k in nodes[o]["doors"]]
    for room in rooms:
        if room.keep:
            w = world["rooms"][room.id]
            fixed[room.id] = (tuple(w["pos"]), w.get("rot", 0))
    if not fixed:
        fixed[rooms[0].id] = ((ACT_X[act], 0.0), 0)
    obstacles = []
    for k, v in world.get("rooms", {}).items():
        if k in nodes or not os.path.exists(os.path.join(ROOMS, k, "spec.json")):
            continue
        if os.path.exists(os.path.join(ROOMS, k, ".draft")) and not k.startswith(("lz_", "lt_", "mt_")):
            continue
        if os.path.exists(os.path.join(ROOMS, k, ".draft")):
            continue   # a drafted room of another act: laid out with its own act, far away
        obstacles.append(fit.map_rect({"rect": fit.bbox(floor_of(k))}, tuple(v["pos"]), v.get("rot", 0)))
    solver = fit.Fit(nodes, edges, fixed, obstacles)
    best = solver.solve()
    if best is None:
        raise SystemExit(f"Act {act}: the rooms can't be fitted together")
    cost, placed, passages = best
    print(f"Act {act}: fitted with {len(passages)} passages, cost {round(cost, 1)} ({solver.steps} steps)")
    made = []
    for a, b, pts in passages:
        room, lp = fit.make_passage(act, a, b, pts, by)
        for end, other, nxt, near in ((lp[0], a, lp[1], b), (lp[-1], b, lp[-2], a)):
            inward = (nxt[0] - end[0], nxt[1] - end[1])
            n = math.hypot(*inward)
            inward = (inward[0] / n, inward[1] / n)
            door = next(d for d in by[other].doors if d["to"] == near)
            fit.passage_door(room, end, inward, other, "from_" + near, "from_" + other, f"the door to {by[other].title}")
            door["to"] = room.id   # its id stays, so the events that name it still work
            door["spawn"] = "from_" + other
        placed[room.id] = (pts[0], 0)
        made.append(room)
    return made, placed


def apply_plan(rooms, act, plan):
    """Lays the act out as its plan says (D-297): each room's place (its north-west corner
    on the map), turn and size; every door then sits in the middle of the wall the two
    rooms share, or at the ends of the passage the plan draws between them. The door
    ids stay, so the events that name them still work. Returns the passage rooms and
    the map places {id: (centre, rot)}."""
    world = json.load(open(os.path.join(ROOMS, "world.json"), encoding="utf-8"))
    by = {r.id: r for r in rooms}
    places, rects = {}, {}
    for room in rooms:
        if room.keep:
            w = world["rooms"][room.id]
            fl = json.load(open(os.path.join(ROOMS, room.id, "spec.json"), encoding="utf-8"))["floor"]
            node = {"rect": fit.bbox(fl)}
            places[room.id] = (tuple(w["pos"]), w.get("rot", 0))
            rects[room.id] = fit.map_rect(node, *places[room.id])
            continue
        x0, z0, rot, *size = plan["rooms"][room.id]
        if size:
            room.w, room.d = size[0]
            room.floor = [[-room.w / 2, room.d / 2], [room.w / 2, room.d / 2], [room.w / 2, -room.d / 2], [-room.w / 2, -room.d / 2]]
        mw, md = (room.d, room.w) if rot in (90, 270) else (room.w, room.d)
        places[room.id] = ((x0 + mw / 2, z0 + md / 2), rot)
        rects[room.id] = (x0, z0, x0 + mw, z0 + md)
    bad = [f"{a} overlaps {b}" for i, a in enumerate(rects) for b in list(rects)[i + 1:]
           if fit.overlap(rects[a], rects[b]) and not (by[a].keep and by[b].keep)]   # the painted rooms are the director's

    def local(id, p, n):
        (cx, cz), rot = places[id]
        q = fit.rot_v((p[0] - cx, p[1] - cz), -rot)
        m = fit.rot_v(n, -rot)
        wall = {(0, -1): "n", (0, 1): "s", (-1, 0): "w", (1, 0): "e"}[(round(m[0]), round(m[1]))]
        return wall, round(q[0] if wall in "ns" else q[1], 3)

    def kept_door(id, other):
        spec = json.load(open(os.path.join(ROOMS, id, "spec.json"), encoding="utf-8"))
        d = next((d for d in by[id].doors if d["to"] == other), None) or next(d for d in spec["doors"] if d["to"] == other)
        w, n = fit.door_wall(spec["floor"], d["zone"])
        return fit.to_map(*places[id], w), fit.rot_v(n, places[id][1])

    made = []
    done = set()
    for room in rooms:
        for d in list(room.doors):
            a, b = room.id, d["to"]
            if b not in by or (b, a) in done or (a, b) in done:
                continue
            done.add((a, b))
            route = plan.get("passages", {}).get((a, b)) or (plan.get("passages", {}).get((b, a)) or [])[::-1]
            if route:
                pts = [tuple(p) for p in route]
                ends = {a: (pts[0], (pts[1][0] - pts[0][0], pts[1][1] - pts[0][1])), b: (pts[-1], (pts[-2][0] - pts[-1][0], pts[-2][1] - pts[-1][1]))}
                for k, (p, v) in ends.items():
                    n = math.hypot(*v)
                    ends[k] = (p, (-round(v[0] / n), -round(v[1] / n)))   # the wall's outward normal faces the passage
            else:
                A, B = rects[a], rects[b]
                if abs(A[2] - B[0]) < 0.05 or abs(B[2] - A[0]) < 0.05:
                    lo, hi = max(A[1], B[1]), min(A[3], B[3])
                    x = A[2] if abs(A[2] - B[0]) < 0.05 else A[0]
                    p, na = (x, (lo + hi) / 2), ((1, 0) if abs(A[2] - B[0]) < 0.05 else (-1, 0))
                elif abs(A[3] - B[1]) < 0.05 or abs(B[3] - A[1]) < 0.05:
                    lo, hi = max(A[0], B[0]), min(A[2], B[2])
                    z = A[3] if abs(A[3] - B[1]) < 0.05 else A[1]
                    p, na = ((lo + hi) / 2, z), ((0, 1) if abs(A[3] - B[1]) < 0.05 else (0, -1))
                else:
                    bad.append(f"{a} and {b} don't touch")
                    continue
                if hi - lo < 1.3:
                    bad.append(f"{a} and {b} share only {round(hi - lo, 2)} m of wall")
                ends = {a: (p, na), b: (p, (-na[0], -na[1]))}
            for k in (a, b):   # a painted room's door stays put: the other side lines up with it
                if by[k].keep:
                    kp, kn = kept_door(k, b if k == a else a)
                    o = b if k == a else a
                    if route:
                        if math.hypot(kp[0] - ends[k][0][0], kp[1] - ends[k][0][1]) > 0.05:
                            bad.append(f"the passage {a}-{b} doesn't start at {k}'s door {kp}")
                    else:
                        ends = {k: (kp, kn), o: (kp, (-kn[0], -kn[1]))}
            for k, o in ((a, b), (b, a)):
                if not by[k].keep:
                    wall, off = local(k, *ends[k])
                    by[k].redoor(o, wall, off)
            if route:
                room_p, lp = fit.make_passage(act, a, b, pts, by)
                for end, other, nxt, near in ((lp[0], a, lp[1], b), (lp[-1], b, lp[-2], a)):
                    inward = (nxt[0] - end[0], nxt[1] - end[1])
                    n = math.hypot(*inward)
                    door = next(x for x in by[other].doors if x["to"] == near)
                    fit.passage_door(room_p, end, (inward[0] / n, inward[1] / n), other, "from_" + near, "from_" + other, f"the door to {by[other].title}")
                    door["to"] = room_p.id
                    door["spawn"] = "from_" + other
                places[room_p.id] = (pts[0], 0)
                made.append(room_p)
    for room_p in made:   # a passage runs clear of every room but its two ends
        pts = [(x + places[room_p.id][0][0], z + places[room_p.id][0][1]) for x, z in room_p.route]
        for rc in fit.leg_rects(pts):
            bad += [f"{room_p.id} runs through {k}" for k, o in rects.items() if fit.overlap(rc, o)]
    if bad:
        raise SystemExit(f"Act {act}'s plan doesn't fit:\n  " + "\n  ".join(bad))
    print(f"Act {act}: laid out from its plan, {len(made)} passages")
    return made, places


LAID = {}


def write_places(rooms, placed, zones=None, names=None):
    world = json.load(open(os.path.join(ROOMS, "world.json"), encoding="utf-8"))
    ids = {r.id for r in rooms}
    for k in list(world.get("rooms", {})):   # passages from an earlier fit that are gone now
        if "_pass_" in k and k not in ids and k[:3] == {"I": "lz_", "II": "lt_", "III": "mt_"}[rooms[0].act]:
            del world["rooms"][k]
    for room in rooms:   # every room of the act is on its act's map (D-298)
        world.setdefault("rooms", {}).setdefault(room.id, {"pos": [0, 0]})["act"] = room.act
    for room in rooms:   # and a room of no act that one of them leads to joins it (the director's office)
        own = json.load(open(os.path.join(ROOMS, room.id, "spec.json"), encoding="utf-8")).get("doors", []) if room.keep else []
        for d in room.doors + own:
            o = world["rooms"].get(d["to"])
            if o is not None and "act" not in o and os.path.exists(os.path.join(ROOMS, d["to"], "spec.json")):
                o["act"] = room.act
    for room in rooms:
        if room.keep:
            continue
        pos, rot = placed[room.id]
        e = world["rooms"][room.id]
        e["pos"] = [round(pos[0], 3), round(pos[1], 3)]
        if rot:
            e["rot"] = rot
        else:
            e.pop("rot", None)
    if names:   # the plan's labels, kinds and floors (D-299)
        for id, n in names.items():
            e = world["rooms"].setdefault(id, {"pos": [0, 0]})
            e["name"] = n["name"]
            e["level"] = n["level"]
            if n["kind"] != "room":
                e["kind"] = n["kind"]
            else:
                e.pop("kind", None)
    if zones is not None:
        act = rooms[0].act
        world["zones"] = {k: v for k, v in world.get("zones", {}).items() if v.get("act") != act}
        world["zones"].update(zones)
    with open(os.path.join(ROOMS, "world.json"), "w", encoding="utf-8", newline="\n") as f:
        f.write(dump(world))


def main():
    force = "--force" in sys.argv
    all_rooms = []
    acts = []
    for mod, act, name in ACTS:
        try:
            m = importlib.import_module(mod)
        except ModuleNotFoundError:
            continue
        acts.append((act, name, m.rooms))
        LAID[act] = getattr(m, "PLACED", None), getattr(m, "ZONES", {}), getattr(m, "NAMES", {})   # an act laid out from its floor plans (D-299)
        all_rooms += m.rooms
    by_id = {r.id: r for r in all_rooms}
    build, json_only, skipped = [], [], []
    only = sys.argv[sys.argv.index("--act") + 1] if "--act" in sys.argv else ""   # --act II: that act's rooms only
    if only:
        acts = [a for a in acts if a[0] == only]
    for i, (act, name, rooms) in enumerate(acts):
        if LAID.get(act, (None,))[0] is not None:
            made, placed = [], LAID[act][0]
        else:
            made, placed = apply_plan(rooms, act, plan.PLANS[act]) if act in plan.PLANS else fit_act(rooms, act)
        rooms = rooms + made
        acts[i] = (act, name, rooms)
        for room in made:
            by_id[room.id] = room
        for room in rooms:
            folder = os.path.join(ROOMS, room.id)
            os.makedirs(folder, exist_ok=True)
            spec_path = os.path.join(folder, "spec.json")
            if room.keep:
                text = dump(merge_keep(room))
                if open(spec_path, encoding="utf-8").read().rstrip() != text.rstrip():
                    open(spec_path, "w", encoding="utf-8", newline="\n").write(text)
                    json_only.append(room.id)
                continue
            text = dump(room.spec())
            mark = os.path.join(folder, ".draft")
            if os.path.exists(spec_path) and not force:
                old = open(spec_path, encoding="utf-8").read()
                drafted = open(mark).read().strip() if os.path.exists(mark) else ""
                if digest(old) != drafted:
                    skipped.append(room.id)
                    continue
            open(os.path.join(folder, "BACKDROP.md"), "w", encoding="utf-8", newline="\n").write(backdrop_md(room, by_id, name))
            if os.path.exists(spec_path) and open(spec_path, encoding="utf-8").read() == text:
                continue
            open(spec_path, "w", encoding="utf-8", newline="\n").write(text)
            open(mark, "w", newline="\n").write(digest(text) + "\n")
            build.append(room.id)
        write_places(rooms, placed, *LAID.get(act, (None, {}, {}))[1:])
    write_todo_backdrops(acts)
    print("build:", " ".join(build))
    print("json-only:", " ".join(json_only))
    if skipped:
        print("edited in the editor, left alone:", " ".join(skipped))


def write_todo_backdrops(acts):
    out = os.path.join(TODO, "backdrops")
    os.makedirs(out, exist_ok=True)
    for act, name, rooms in acts:
        for room in rooms:
            if room.keep:
                continue
            cams = [c[0] for c in room.camera_list()]
            doors = [d for d in room.doors]
            text = [f"# Backdrops: {room.title} (`{room.id}`)", "",
                    f"Act {act}, {name}. Status: **placeholder** (greybox renders `cam_<id>.png`).", "",
                    f"What each camera sees: [`assets/rooms/{room.id}/BACKDROP.md`](../../assets/rooms/{room.id}/BACKDROP.md).", "",
                    "To make:"]
            for c in cams:
                text.append(f"- `cam_{c}_paint.png` (2560x1440) over `cam_{c}.png`, keeping its framing and depth")
            variants = sorted({a["set"] for e in room.events for a in e.get("do", []) if a.get("do") == "backdrop" and a.get("set")})
            for v in variants:
                for c in cams:
                    text.append(f"- variant `{v}`: `cam_{c}_paint_{v}.png` (see BACKDROP.md)")
            if any(p.get("glass") for p in room.props):
                text.append("- the glass layer in the PSD for the see-through props (D-042)")
            text.append("- `env.png` follows from the paintings (room_env.py, D-160)")
            text += ["", "Door transitions (one painting per door, `door_<id>.png` + `door_<id>_frame.png`, D-129):"]
            for d in doors:
                text.append(f"- `{d['id']}`: {room.desc.get('door_' + d['to'], 'a door')}")
            open(os.path.join(out, f"{room.id}.md"), "w", encoding="utf-8", newline="\n").write("\n".join(text) + "\n")


if __name__ == "__main__":
    main()
