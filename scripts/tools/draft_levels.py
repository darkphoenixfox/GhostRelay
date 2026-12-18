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
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(HERE, "levels"))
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
                  f"From ({pos[0]}, {pos[1]}, {pos[2]}) looking at ({look[0]}, {look[1]}, {look[2]}), field of view {fov} degrees vertical, 1920x1080."
                  + (" A fight camera: used while fighting in its zone (the room's middle), so it shows the whole floor from high up." if extra.get("combat") else ""), ""]
        if room.see.get(cid):
            lines += [room.see[cid], ""]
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


def layout(rooms, act):
    """Map positions (world.json) from the doors: two rooms sharing a door meet at it."""
    world = json.load(open(os.path.join(ROOMS, "world.json"), encoding="utf-8"))
    pos = {k: v["pos"] for k, v in world.get("rooms", {}).items()}
    by = {r.id: r for r in rooms}

    def door_at(room, other):
        for d in room.doors:
            if d["to"] == other:
                return [sum(p[0] for p in d["zone"]) / 4, sum(p[1] for p in d["zone"]) / 4]
        if room.keep:   # an existing room's own door
            spec = json.load(open(os.path.join(ROOMS, room.id, "spec.json"), encoding="utf-8"))
            for d in spec.get("doors", []):
                if d["to"] == other:
                    return [sum(p[0] for p in d["zone"]) / len(d["zone"]), sum(p[1] for p in d["zone"]) / len(d["zone"])]
        return None

    queue = [r.id for r in rooms if r.id in pos]
    if not queue:
        first = rooms[0].id
        pos[first] = [ACT_X[act], 0.0]
        queue = [first]
    seen = set(queue)
    while queue:
        a = queue.pop(0)
        ra = by.get(a)
        if ra is None:
            continue
        for d in ra.doors:
            b = d["to"]
            if b in seen or b not in by:
                continue
            da, db = door_at(ra, b), door_at(by[b], a)
            if da is None or db is None:
                continue
            pos[b] = [round(pos[a][0] + da[0] - db[0], 2), round(pos[a][1] + da[1] - db[1], 2)]
            seen.add(b)
            queue.append(b)
    for r in rooms:
        if r.id not in pos:
            pos[r.id] = [ACT_X[act] + 40.0, 40.0 + 12 * rooms.index(r)]
        world.setdefault("rooms", {}).setdefault(r.id, {})["pos"] = pos[r.id]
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
        all_rooms += m.rooms
    by_id = {r.id: r for r in all_rooms}
    build, json_only, skipped = [], [], []
    only = sys.argv[sys.argv.index("--act") + 1] if "--act" in sys.argv else ""   # --act II: that act's rooms only
    if only:
        acts = [a for a in acts if a[0] == only]
    for act, name, rooms in acts:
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
        layout(rooms, act)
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
                text.append(f"- `cam_{c}_paint.png` (1920x1080) over `cam_{c}.png`, keeping its framing and depth")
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
