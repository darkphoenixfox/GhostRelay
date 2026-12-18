"""The drafting kit for the game's rooms (D-290): a short description of each
room in Python, made into the editor's spec.json, a BACKDROP.md that says what
each camera sees, and the ToDo files for what is still a placeholder.

Rooms are drafts: primitives only, ready for their backdrops to be painted
over the greybox renders (build_room.py). Once a room is generated, the
director owns it in the editor; `draft_levels.py` never overwrites a room whose
spec.json has been edited since it wrote it (it keeps a hash in .draft).

Coordinates are the game's: x right, y up, z toward the viewer, metres. A
rectangular room is centred on 0, 0: its north wall is at z = -d/2, its south
wall at z = +d/2, west at x = -w/2, east at x = +w/2.
"""
import math

# Palettes (floor, wall) by place.
LAZARET = {"floor": [0.13, 0.135, 0.14], "wall": [0.27, 0.29, 0.3]}
LAZ_DARK = {"floor": [0.08, 0.085, 0.09], "wall": [0.16, 0.17, 0.18]}
LOWTIDE = {"floor": [0.07, 0.08, 0.09], "wall": [0.14, 0.13, 0.16]}
MAST = {"floor": [0.15, 0.15, 0.16], "wall": [0.3, 0.3, 0.32]}
CHOIR = {"floor": [0.05, 0.05, 0.06], "wall": [0.1, 0.1, 0.12]}

# Prop colours.
STEEL = [0.32, 0.34, 0.37]
DARK = [0.1, 0.1, 0.12]
WOOD = [0.32, 0.22, 0.14]
WHITE = [0.75, 0.77, 0.78]
RED = [0.6, 0.08, 0.06]
GLASS = [0.6, 0.85, 0.95]
SCREEN = [0.3, 0.75, 1.0]
GREEN = [0.25, 0.9, 0.45]
AMBER = [1.0, 0.6, 0.15]
PINK = [1.0, 0.3, 0.75]
CABLE = [0.04, 0.04, 0.05]
CONCRETE = [0.35, 0.34, 0.32]
RUST = [0.4, 0.2, 0.1]
WATER = [0.05, 0.12, 0.16]

# Light colours.
COLD = [0.75, 0.88, 1.0]
WARM = [1.0, 0.82, 0.62]
EMERGENCY = [1.0, 0.18, 0.12]
NEON_PINK = [1.0, 0.35, 0.8]
NEON_CYAN = [0.3, 0.9, 1.0]
SICK = [0.6, 1.0, 0.55]

WALLS = ("n", "s", "e", "w")
DOOR_W = 1.2
DOOR_D = 0.55
INSET = 0.9   # a spawn stands this far in from its door


class Room:
    """One room. `w` along x, `d` along z; or `floor` for any outline (then give `cams`)."""

    def __init__(self, id, act, title, w=6.0, d=6.0, h=3.0, colors=None, floor=None,
                 look="", purpose="", cams=None, fov=60, keep=False):
        self.id = id
        self.act = act
        self.title = title
        self.w = w
        self.d = d
        self.h = h
        self.look = look          # the room as a whole: era, materials, light, mood (for BACKDROP.md)
        self.purpose = purpose    # what the room is for in play (for LEVELS and BACKDROP.md)
        self.keep = keep          # an existing room: only its new doors and spawns are added
        self.floor = floor or [[-w / 2, d / 2], [w / 2, d / 2], [w / 2, -d / 2], [-w / 2, -d / 2]]
        self.colors = colors or LAZARET
        self.fov = fov
        self.props = []
        self.desc = {}            # prop name -> what it is, for the painter
        self.lights = []
        self.cams = cams          # [(id, pos, look, zone)] or None: placed from the room's shape
        self.see = {}             # camera id -> what it sees, for the painter
        self.doors = []
        self.spawns = {}
        self.items = []
        self.meshes = []
        self.enemies = []
        self.areas = []
        self.events = []
        self.panels = {}
        self.emitters = []
        self.extra = {}           # any other spec keys (reflect, shadow)
        self.todo_models = []     # (name, text): 3D models this room needs that don't exist yet

    # -- building ----------------------------------------------------------
    def prop(self, name, x, z, w, d, h, color=STEEL, y=0.0, desc="", block=None, **kw):
        p = {"name": name, "pos": [r(x), r(y), r(z)], "size": [r(w), r(h), r(d)], "color": color}
        if block is None:
            block = y < 0.5 and h > 0.25
        if block:
            p["block"] = True
        p.update(kw)
        self.props.append(p)
        if desc:
            self.desc[name] = desc
        return p

    def light(self, x, z, color=COLD, power=250, energy=1.0, range_=7.0, y=None, name=None):
        li = {"pos": [r(x), r(self.h - 0.3 if y is None else y), r(z)], "color": color, "power": power, "energy": energy, "range": range_}
        if name:
            li["name"] = name
        self.lights.append(li)

    def item(self, kind, x, z, y=0.0, yaw=0, id=None):
        it = {"kind": kind, "pos": [r(x), r(y), r(z)], "yaw": yaw}
        if id:
            it["id"] = id
        self.items.append(it)

    def mesh(self, id, type, x, z, y=0.0, yaw=0, state=None, scale=None):
        m = {"id": id, "type": type, "pos": [r(x), r(y), r(z)], "yaw": yaw}
        if state:
            m["state"] = state
        if scale:
            m["scale"] = [scale, scale, scale]
        self.meshes.append(m)

    def enemy(self, kind, x, z, yaw=0, id=None, **kw):
        e = {"kind": kind, "pos": [r(x), r(z)], "yaw": yaw}
        if id:
            e["id"] = id
        e.update(kw)
        pt = e.get("patrol")
        if pt and len(pt) == 2:   # a line to walk: a thin strip round it (a patrol is a polygon)
            (ax, az), (bx, bz) = pt
            L = math.hypot(bx - ax, bz - az) or 1.0
            nx, nz = -(bz - az) / L * 0.3, (bx - ax) / L * 0.3
            e["patrol"] = [[r(ax + nx), r(az + nz)], [r(bx + nx), r(bz + nz)], [r(bx - nx), r(bz - nz)], [r(ax - nx), r(az - nz)]]
        self.enemies.append(e)

    def area(self, id, x0, z0, x1, z1):
        self.areas.append({"id": id, "poly": [[r(x0), r(z1)], [r(x1), r(z1)], [r(x1), r(z0)], [r(x0), r(z0)]]})

    def on(self, when, *do, cond=None, once=False, name=None):
        ev = {}
        if name:
            ev["name"] = name
        ev["when"] = when
        if cond:
            ev["if"] = list(cond)
        ev["do"] = list(do)
        if once:
            ev["once"] = True
        self.events.append(ev)

    def spawn(self, id, x, z, yaw):
        self.spawns[id] = [r(x), r(z), yaw]

    def emitter(self, id, preset, x, z, y=0.0, normal=(0, 1, 0)):
        self.emitters.append({"id": id, "preset": preset, "pos": [r(x), r(y), r(z)], "normal": list(normal)})

    # -- doors -------------------------------------------------------------
    def wall_point(self, wall, off, inset=0.0):
        """A point on a wall (`off` along it from its middle, x for n/s, z for e/w), `inset` metres into the room."""
        hw, hd = self.w / 2, self.d / 2
        if wall == "n":
            return off, -hd + inset
        if wall == "s":
            return off, hd - inset
        if wall == "w":
            return -hw + inset, off
        return hw - inset, off

    def add_door(self, id, wall, off, to, spawn, locked=False, label="", prop=True, width=DOOR_W):
        hw = width / 2
        x0, z0 = self.wall_point(wall, off)
        if wall in ("n", "s"):
            zi = z0 + (DOOR_D if wall == "n" else -DOOR_D)
            zone = [[x0 - hw, z0], [x0 + hw, z0], [x0 + hw, zi], [x0 - hw, zi]]
        else:
            xi = x0 + (DOOR_D if wall == "w" else -DOOR_D)
            zone = [[x0, z0 - hw], [x0, z0 + hw], [xi, z0 + hw], [xi, z0 - hw]]
        d = {"id": id, "zone": [[r(a), r(b)] for a, b in zone], "to": to, "spawn": spawn}
        if locked:
            d["locked"] = True
        self.doors.append(d)
        if prop and not self.keep:   # the door leaf, a thin slab on the wall, and its frame light
            px, pz = self.wall_point(wall, off, 0.04)
            rot = 0 if wall in ("n", "s") else 90
            self.prop("door_" + to, px, pz, width, 0.08, 2.2, DARK, rot=rot, block=False)
            self.desc["door_" + to] = label or "a door"
        return d

    def door_meta(self):
        return {d["id"]: d for d in self.doors}

    # -- cameras -----------------------------------------------------------
    def camera_list(self):
        """[(id, pos, look, zone)]: given, or one per stretch along the room's long side."""
        if self.cams:
            return self.cams
        out = []
        along_z = self.d >= self.w
        L, S = (self.d, self.w) if along_z else (self.w, self.d)
        n = 1 if (L <= 7.5 and S <= 7.5) else max(1, math.ceil(L / 7.0))
        h = self.h - 0.25
        for i in range(n):
            a = -L / 2 + L * i / n
            b = -L / 2 + L * (i + 1) / n
            near = b if (a + b) / 2 >= 0 or n == 1 else a   # the camera hangs at its stretch's outer end
            far = a if near == b else b
            side = -1 if i % 2 == 0 else 1
            lat = side * (S / 2 - 0.35)
            near_in = near - 0.3 * (1 if near > far else -1)
            look_lat = -side * S * 0.12
            look_along = far + (near - far) * 0.15
            if along_z:
                pos = [lat, h, near_in]
                look = [look_lat, 0.7, look_along]
                zone = [[-S / 2, b], [S / 2, b], [S / 2, a], [-S / 2, a]]
            else:
                pos = [near_in, h, lat]
                look = [look_along, 0.7, look_lat]
                zone = [[a, -S / 2], [a, S / 2], [b, S / 2], [b, -S / 2]]
            out.append((chr(ord("a") + i), [r(v) for v in pos], [r(v) for v in look], [[r(x), r(z)] for x, z in zone]))
        return out

    # -- output ------------------------------------------------------------
    def spec(self):
        cams = [{"id": c[0], "pos": c[1], "look": c[2], "fov": self.fov, "zone": c[3]} for c in self.camera_list()]
        s = {"id": self.id, "floor": [[r(x), r(z)] for x, z in self.floor], "wall_h": self.h, "colors": self.colors,
             "props": self.props, "lights": self.lights, "cameras": cams, "doors": self.doors, "spawns": self.spawns}
        for k, v in (("items", self.items), ("meshes", self.meshes), ("enemies", self.enemies), ("areas", self.areas),
                     ("events", self.events), ("panels", self.panels), ("emitters", self.emitters)):
            if v:
                s[k] = v
        s.update(self.extra)
        return s


def r(v):
    return round(float(v), 3)


# -- links -------------------------------------------------------------------
def link(a, wa, oa, b, wb, ob, lock_a=False, lock_b=False, label_a="", label_b="", width=DOOR_W):
    """A door between two rooms: in `a` on wall `wa` (offset `oa`), in `b` on `wb` (`ob`).
    Door ids are `to_<other>`; she arrives at spawn `from_<other>`, facing in."""
    for (me, w, o, other, lk, lab) in ((a, wa, oa, b, lock_a, label_a), (b, wb, ob, a, lock_b, label_b)):
        me.add_door("to_" + other.id, w, o, other.id, "from_" + me.id, lk, lab, width=width)
    for (me, w, o, other) in ((a, wa, oa, b), (b, wb, ob, a)):
        x, z = me.wall_point(w, o, INSET)
        me.spawn("from_" + other.id, x, z, {"n": 0, "s": 180, "w": 90, "e": -90}[w])


def keep_link(a, door_id, b, wb, ob, lock_a=False, lock_b=False, label_b="", zone=None, spawn=None):
    """A door from an existing room `a` (kept as it is, painted) to a new room `b`.
    `zone` is the door's zone in `a`, `spawn` [x, z, yaw] where she arrives in `a`."""
    d = {"id": door_id, "zone": zone, "to": b.id, "spawn": "from_" + a.id}
    if lock_a:
        d["locked"] = True
    a.doors.append(d)
    a.spawns["from_" + b.id] = spawn
    b.add_door("to_" + a.id, wb, ob, a.id, "from_" + b.id, lock_b, label_b)
    x, z = b.wall_point(wb, ob, INSET)
    b.spawn("from_" + a.id, x, z, {"n": 0, "s": 180, "w": 90, "e": -90}[wb])


# -- event pieces --------------------------------------------------------------
def when_door(id):
    return {"on": "interact", "what": "door", "id": id}


def when_prop(id):
    return {"on": "interact", "what": "prop", "id": id}


def when_mesh(id):
    return {"on": "interact", "what": "mesh", "id": id}


def has(item, n=1, neg=False):
    c = {"is": "has", "item": item, "count": n}
    if neg:
        c["not"] = True
    return c


def var(name, op="==", value=1, neg=False):
    c = {"is": "var", "var": name, "op": op, "value": value}
    if neg:
        c["not"] = True
    return c


def door_locked(id, locked=True):
    return {"is": "state", "what": "door", "id": id, "state": "locked" if locked else "unlocked"}


def mesh_is(id, state):
    return {"is": "state", "what": "mesh", "id": id, "state": state}


def msg(text, arg=""):
    return {"do": "message", "text": text, "arg": arg}


def read(text, note=True):
    return {"do": "read", "text": text, "note": note}


def unlock(door, room=""):
    return {"do": "unlock", "door": door, "room": room}


def lock(door, room=""):
    return {"do": "lock", "door": door, "room": room}


def setv(name, value=1):
    return {"do": "set", "var": name, "value": value}


def addv(name, value=1):
    return {"do": "add", "var": name, "value": value}


def give(item, n=1):
    return {"do": "give", "item": item, "count": n}


def take(item, n=1):
    return {"do": "take", "item": item, "count": n}


def state(mesh, st, room=""):
    return {"do": "state", "mesh": mesh, "state": st, "room": room}


def stop():
    return {"do": "stop"}


def ask(text):
    return {"do": "ask", "text": text, "no_var": ""}


def music(track):
    return {"do": "music", "track": track}


def backdrop(name):
    return {"do": "backdrop", "set": name}


def spawn_enemy(id):
    return {"do": "spawn", "enemy": id}


def wake(id):
    return {"do": "wake", "enemy": id}


def sound(file):
    return {"do": "sound", "file": file}


def item_door(room, door, item, take_it=False, used="LOCK_USED"):
    """A door that opens with an item she carries (a card, a key): used once, it stays open."""
    do = [unlock(door), msg(used, item)]
    if take_it:
        do.insert(0, take(item))
    room.on(when_door(door), *do, stop(), cond=[door_locked(door), has(item)])
    room.on(when_door(door), msg("LOCK_NEEDS", item), stop(), cond=[door_locked(door)])


def bolted(a, b):
    """The door between rooms a and b is bolted on b's side: from a it won't open,
    from b she slides the bolt back (a shortcut, opened from the far side)."""
    da, db = "to_" + b.id, "to_" + a.id
    for d in a.doors:
        if d["id"] == da:
            d["locked"] = True
    for d in b.doors:
        if d["id"] == db:
            d["locked"] = True
    a.on(when_door(da), msg("It won't open. It's bolted from the other side."), stop(), cond=[door_locked(da)])
    b.on(when_door(db), unlock(db), unlock(da, a.id), msg("You slide the heavy bolt back. The way through is open."), stop(), cond=[door_locked(db)])


def relay_node(room, x, z, yaw=0, spawn=None):
    """A relay node (D-288): syncing saves the game, and a new body wakes beside it."""
    mid = "relay_node"
    room.mesh(mid, "relay_node", x, z, yaw=yaw)
    if spawn is None:
        spawn = "relay"
        fx, fz = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
        room.spawn("relay", x + fx * 1.0, z + fz * 1.0, yaw)
    room.on(when_mesh(mid), ask("RELAY_ASK"), {"do": "sync", "spawn": spawn}, msg("RELAY_SYNCED"), name="Relay node: sync and save")


def note(room, prop_name, text, once_name=None):
    room.on(when_prop(prop_name), read(text), name=once_name)


def look_at(room, prop_name, text):
    room.on(when_prop(prop_name), msg(text))


def lever_set(room, levers, solution, on_solved, flag):
    """Levers (meshes "lever", state up/down) that do something when set as `solution` {id: "up"|"down"}.
    Each one flips when used; when all match, `on_solved` runs once and `flag` is set."""
    for lid in levers:
        room.on(when_mesh(lid), state(lid, "down"), addv(flag + "_moves"), sound("room/lever.mp3"), stop(), cond=[mesh_is(lid, "up"), var(flag, neg=True)])
        room.on(when_mesh(lid), state(lid, "up"), addv(flag + "_moves"), sound("room/lever.mp3"), stop(), cond=[mesh_is(lid, "down"), var(flag, neg=True)])
        room.on(when_mesh(lid), msg("It won't move any more."), cond=[var(flag)])
    conds = [mesh_is(lid, st) for lid, st in solution.items()] + [var(flag, neg=True)]
    room.on({"on": "var", "var": flag + "_moves"}, setv(flag), *on_solved, cond=conds, name="Levers set right")
