"""Fits an act's rooms together on the map (D-297): every door meets the door it
links to, wall to wall, and no two rooms overlap, so the place could be built.

Each drafted room may be turned (0, 90, 180 or 270 degrees on the map) and moved;
the director's painted rooms stay where world.json has them. Where two rooms
can't meet without overlapping a third, a passage is added between their doors:
a corridor room of its own, straight or with turns, that the drafting kit makes
like any other room (cameras, lights, BACKDROP.md). The two rooms keep their
doors (and the doors' ids, so the events that name them still work); each door
now leads into the passage.

The search tries rooms in the order of most doors to rooms already placed, and
for each the ways to reach it (straight through a door, or down a passage of a
few lengths), keeping the layout with the least passage.
"""
import math

from kit import Room, DOOR_W, DOOR_D, INSET, LAZARET, LOWTIDE, MAST, COLD, WARM, NEON_CYAN, r

HW = 1.2                     # half a passage's width
LENS = (0.0, 2.4, 4.0, 6.0, 8.0, 11.0)   # passage lengths tried for a room reached through a door
STUBS = (1.2, 2.4, 4.0, 6.0)   # how far a passage that closes a loop leaves each door before it turns
EPS = 0.02
BUDGET = 60000               # search steps per act
DIRS = [(0, -1), (1, 0), (0, 1), (-1, 0)]


def rot_v(v, rot):
    a = math.radians(rot)
    c, s = round(math.cos(a)), round(math.sin(a))
    return (v[0] * c - v[1] * s, v[0] * s + v[1] * c)


def to_map(pos, rot, p):
    q = rot_v(p, rot)
    return (pos[0] + q[0], pos[1] + q[1])


def bbox(poly):
    xs = [p[0] for p in poly]
    zs = [p[1] for p in poly]
    return (min(xs), min(zs), max(xs), max(zs))


def door_wall(floor, zone):
    """A door's point on its wall and the wall's outward normal, room-local."""
    x0, z0, x1, z1 = bbox(floor)
    cx = sum(p[0] for p in zone) / len(zone)
    cz = sum(p[1] for p in zone) / len(zone)
    sides = [(abs(cz - z0), (cx, z0), (0, -1)), (abs(cz - z1), (cx, z1), (0, 1)),
             (abs(cx - x0), (x0, cz), (-1, 0)), (abs(cx - x1), (x1, cz), (1, 0))]
    _, w, n = min(sides)
    return w, n


def overlap(a, b):
    return a[0] < b[2] - EPS and b[0] < a[2] - EPS and a[1] < b[3] - EPS and b[1] < a[3] - EPS


def map_rect(node, pos, rot):
    pts = [to_map(pos, rot, p) for p in ((node["rect"][0], node["rect"][1]), (node["rect"][2], node["rect"][3]))]
    return (min(p[0] for p in pts), min(p[1] for p in pts), max(p[0] for p in pts), max(p[1] for p in pts))


def leg_rects(pts):
    """The floor of a passage along `pts`, as rectangles: each leg widened by HW, and
    run on by HW where it turns (so the turns are square)."""
    out = []
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        dx, dz = b[0] - a[0], b[1] - a[1]
        ln = math.hypot(dx, dz)
        ux, uz = dx / ln, dz / ln
        s = HW if i > 0 else 0.0
        e = HW if i < len(pts) - 2 else 0.0
        p0 = (a[0] - ux * s, a[1] - uz * s)
        p1 = (b[0] + ux * e, b[1] + uz * e)
        if abs(ux) > 0.5:
            out.append((min(p0[0], p1[0]), a[1] - HW, max(p0[0], p1[0]), a[1] + HW))
        else:
            out.append((a[0] - HW, min(p0[1], p1[1]), a[0] + HW, max(p0[1], p1[1])))
    return out


def simplify(pts):
    out = [pts[0]]
    for p in pts[1:]:
        if math.hypot(p[0] - out[-1][0], p[1] - out[-1][1]) < 1e-6:
            continue
        if len(out) >= 2:
            a, b = out[-2], out[-1]
            if abs((b[0] - a[0]) * (p[1] - b[1]) - (b[1] - a[1]) * (p[0] - b[0])) < 1e-6:
                if (b[0] - a[0]) * (p[0] - b[0]) + (b[1] - a[1]) * (p[1] - b[1]) < 0:
                    return None   # doubles back on itself
                out[-1] = p
                continue
        out.append(p)
    return out


def routes(wa, na, wb, nb):
    """Passages from door a (wall point, outward normal) to door b, shortest first."""
    out = []
    for t1 in STUBS:
        for t2 in STUBS:
            p1 = (wa[0] + na[0] * t1, wa[1] + na[1] * t1)
            p2 = (wb[0] + nb[0] * t2, wb[1] + nb[1] * t2)
            for mid in ((p2[0], p1[1]), (p1[0], p2[1])):
                pts = simplify([wa, p1, mid, p2, wb])
                if pts is None or len(pts) < 2:
                    continue
                # Leaves each door straight out, and comes in straight.
                d0 = (pts[1][0] - pts[0][0], pts[1][1] - pts[0][1])
                d1 = (pts[-1][0] - pts[-2][0], pts[-1][1] - pts[-2][1])
                if d0[0] * na[0] + d0[1] * na[1] <= 0 or d1[0] * nb[0] + d1[1] * nb[1] >= 0:
                    continue
                if any(math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) < 1.2 for i in range(len(pts) - 1)):
                    continue   # no leg shorter than a door is wide
                ln = sum(math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]) for i in range(len(pts) - 1))
                out.append((ln + 4.0 + 3.0 * (len(pts) - 2), pts))
    out.sort(key=lambda x: x[0])
    seen, uniq = set(), []
    for c, p in out:
        k = tuple((round(a, 2), round(b, 2)) for a, b in p)
        if k not in seen:
            seen.add(k)
            uniq.append((c, p))
    return uniq


class Fit:
    def __init__(self, nodes, edges, fixed, obstacles):
        self.nodes = nodes            # id -> {rect, doors: {other: (wall point, normal)}}
        self.edges = edges            # id -> [other]
        self.fixed = fixed            # id -> (pos, rot)
        self.obstacles = obstacles    # map rects of rooms outside the act
        self.best = None
        self.steps = 0

    def door(self, id, other, pos, rot):
        w, n = self.nodes[id]["doors"][other]
        return to_map(pos, rot, w), rot_v(n, rot)

    def free(self, rect, rects, skip=()):
        return not any(overlap(rect, o) for k, o in rects if k not in skip)

    def close(self, a, b, placed, rects):
        """The cheapest way to join two placed rooms' doors: (cost, points) or None."""
        wa, na = self.door(a, b, *placed[a])
        wb, nb = self.door(b, a, *placed[b])
        if math.hypot(wa[0] - wb[0], wa[1] - wb[1]) < 0.05 and na[0] == -nb[0] and na[1] == -nb[1]:
            return (0.0, None)
        for cost, pts in routes(wa, na, wb, nb):
            if all(self.free(rc, rects) for rc in leg_rects(pts)):
                return (cost, pts)
        return None

    def solve(self):
        placed = dict(self.fixed)
        rects = [("#", o) for o in self.obstacles] + [(k, map_rect(self.nodes[k], *v)) for k, v in placed.items()]
        joined, passages, cost = set(), [], 0.0
        self.dfs(placed, rects, joined, passages, cost)
        return self.best

    def dfs(self, placed, rects, joined, passages, cost):
        self.steps += 1
        if self.best and cost >= self.best[0]:
            return
        todo = [k for k in self.nodes if k not in placed]
        if not todo:
            self.best = (cost, dict(placed), list(passages))
            return
        if self.steps > BUDGET and self.best:
            return
        # The room with most doors to placed rooms; one with none starts a new cluster.
        u = max(todo, key=lambda k: (sum(1 for o in self.edges[k] if o in placed), -len(self.edges[k]), k))
        if not any(o in placed for o in self.edges[u]):
            x = max([rc[2] for _, rc in rects] + [0.0]) + 6.0
            nd = self.nodes[u]
            pos = (x - nd["rect"][0], -nd["rect"][1])
            placed[u] = (pos, 0)
            rects.append((u, map_rect(nd, pos, 0)))
            self.dfs(placed, rects, joined, passages, cost + 50.0)
            del placed[u]
            rects.pop()
            return
        options = []
        for a in sorted(o for o in self.edges[u] if o in placed):
            wa, na = self.door(a, u, *placed[a])
            wl, nl = self.nodes[u]["doors"][a]
            for rot in (0, 90, 180, 270):
                nb = rot_v(nl, rot)
                if nb[0] != -na[0] or nb[1] != -na[1]:
                    continue
                for L in LENS:
                    wb = (wa[0] + na[0] * L, wa[1] + na[1] * L)
                    q = rot_v(wl, rot)
                    pos = (round(wb[0] - q[0], 3), round(wb[1] - q[1], 3))
                    rect = map_rect(self.nodes[u], pos, rot)
                    if not self.free(rect, rects):
                        continue
                    new = [("~", rc) for rc in leg_rects([wa, wb])] if L > 0 else []
                    if not all(self.free(rc, rects) and not overlap(rc, rect) for _, rc in new):
                        continue
                    c = (L + 4.0) if L > 0 else 0.0
                    options.append((c, a, rot, pos, rect, L, wa, wb, new))
        if len(options) < 3:   # few ways straight out: also down a passage that turns (D-297)
            for a in sorted(o for o in self.edges[u] if o in placed):
                wa, na = self.door(a, u, *placed[a])
                wl, nl = self.nodes[u]["doors"][a]
                side = (-na[1], na[0])
                for L in (3.0, 6.0, 9.0, 14.0):
                    for K in (-16.0, -12.0, -9.0, -6.0, -3.0, 3.0, 6.0, 9.0, 12.0, 16.0):
                        for rot in (0, 90, 180, 270):
                            nb = rot_v(nl, rot)
                            if nb[0] == na[0] and nb[1] == na[1]:
                                continue
                            wb = (wa[0] + na[0] * L + side[0] * K, wa[1] + na[1] * L + side[1] * K)
                            q = rot_v(wl, rot)
                            pos = (round(wb[0] - q[0], 3), round(wb[1] - q[1], 3))
                            rect = map_rect(self.nodes[u], pos, rot)
                            if not self.free(rect, rects):
                                continue
                            rs = rects + [(u, rect)]
                            for c, pts in routes(wa, na, wb, nb)[:12]:
                                new = [("~", rc) for rc in leg_rects(pts)]
                                if all(self.free(rc, rs) for _, rc in new):
                                    options.append((c, a, rot, pos, rect, -1, wa, pts, new))
                                    break
        options.sort(key=lambda o: (o[0], o[1], o[2]))
        for c, a, rot, pos, rect, L, wa, wb, new in options:
            placed[u] = (pos, rot)
            rs = rects + [(u, rect)] + new
            ps = passages + ([(a, u, wb if L < 0 else [wa, wb])] if L != 0 else [])
            js = set(joined) | {(a, u)}
            total = cost + c
            ok = True
            # Its doors to the other placed rooms: they meet, or a passage joins them.
            for b in sorted(o for o in self.edges[u] if o in placed and o != a):
                cl = self.close(u, b, placed, rs)
                if cl is None:
                    ok = False
                    break
                js.add((u, b))
                total += cl[0]
                if cl[1]:
                    ps = ps + [(u, b, cl[1])]
                    rs = rs + [("~", rc) for rc in leg_rects(cl[1])]
            if ok:
                self.dfs(placed, rs, js, ps, total)
            del placed[u]
            if self.steps > BUDGET and self.best:
                return


# -- passages as rooms ----------------------------------------------------------
PASSAGE_LOOK = {
    "I": ("A service passage of the Lazaret, Orison's underground quarantine lab: bare concrete walls with white "
          "composite panels half torn off, cable trays and pipes along the ceiling, a grey epoxy floor with yellow hazard "
          "lines, dead strip lights and red emergency lamps. Late 22nd century, cyberpunk, abandoned for weeks.", LAZARET, COLD),
    "II": ("A narrow covered way in Lowtide, the flooded lower city: wet concrete underfoot, corrugated sheeting and "
           "tangled cables overhead, puddles reflecting a few cyan and pink neon tubes, graffiti on stained walls. Late "
           "22nd century, cyberpunk, rain somewhere close.", LOWTIDE, NEON_CYAN),
    "III": ("A service corridor of the Mast, Orison's tower: brushed steel and white panels, a dark rubber floor, "
            "recessed light strips half of them off, a ventilation hum. Late 22nd century, corporate cyberpunk.", MAST, WARM),
}


def outline(pts):
    """The floor polygon of a passage along `pts`, HW wide, square at its turns."""
    def off(i, side):
        # The point beside pts[i], `side` (+1 left / -1 right) of the way through it.
        def n(a, b):
            dx, dz = b[0] - a[0], b[1] - a[1]
            ln = math.hypot(dx, dz)
            return (-dz / ln * side * HW, dx / ln * side * HW)
        if i == 0:
            o = n(pts[0], pts[1])
            return (pts[0][0] + o[0], pts[0][1] + o[1])
        if i == len(pts) - 1:
            o = n(pts[-2], pts[-1])
            return (pts[-1][0] + o[0], pts[-1][1] + o[1])
        o1, o2 = n(pts[i - 1], pts[i]), n(pts[i], pts[i + 1])
        return (pts[i][0] + o1[0] + o2[0], pts[i][1] + o1[1] + o2[1])
    left = [off(i, 1) for i in range(len(pts))]
    right = [off(i, -1) for i in range(len(pts))]
    poly = left + right[::-1]
    # Clockwise as the kit's floors are (seen from above, x right, z down).
    area = sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))
    return poly if area > 0 else poly[::-1]


def short(id):
    return id.split("_", 1)[1] if "_" in id else id


def make_passage(act, a, b, pts, by_id):
    """A passage room from room a's door to room b's, along map points `pts`. Its own
    coordinates are the map's moved to its first point (it is not turned)."""
    look, colors, tone = PASSAGE_LOOK[act]
    prefix = a.split("_", 1)[0] if a.startswith(("lz_", "lt_", "mt_")) else b.split("_", 1)[0]
    pid = f"{prefix}_pass_{short(a)}_{short(b)}"
    ox, oz = pts[0]
    lp = [(p[0] - ox, p[1] - oz) for p in pts]
    floor = outline(lp)
    x0, z0, x1, z1 = bbox(floor)
    ln = sum(math.hypot(lp[i + 1][0] - lp[i][0], lp[i + 1][1] - lp[i][1]) for i in range(len(lp) - 1))
    ta, tb = by_id[a].title, by_id[b].title
    room = Room(pid, act, f"Passage: {ta} to {tb}", w=x1 - x0, d=z1 - z0, h=3.0, colors=colors, floor=[list(p) for p in floor],
                look=look, purpose=f"Joins {ta} and {tb} ({round(ln, 1)} m). Nothing to find here yet: a place for a scare or a loose thing later.")
    room.tone = tone
    # Cameras: one per leg (two on a long one), high at its start, looking along it.
    cams, see = [], {}
    k = 0
    for i in range(len(lp) - 1):
        a0, a1 = lp[i], lp[i + 1]
        dx, dz = a1[0] - a0[0], a1[1] - a0[1]
        L = math.hypot(dx, dz)
        ux, uz = dx / L, dz / L
        parts = 2 if L > 9.0 else 1
        for j in range(parts):
            s0 = L * j / parts
            s1 = L * (j + 1) / parts
            e0 = s0 - (HW if i > 0 and j == 0 else 0.0)
            e1 = s1 + (HW if i < len(lp) - 2 and j == parts - 1 else 0.0)
            back = max(e0 + 0.3, s0 + 0.3 if j == 0 and i == 0 else e0 + 0.3)
            cx, cz = a0[0] + ux * back, a0[1] + uz * back
            px, pz = -uz * (HW - 0.35), ux * (HW - 0.35)   # to one side, so it looks a little across
            pos = [r(cx + px), 2.65, r(cz + pz)]
            tgt = s0 + (e1 - s0) * 0.75
            look = [r(a0[0] + ux * tgt - px * 0.6), 0.6, r(a0[1] + uz * tgt - pz * 0.6)]
            c0 = (a0[0] + ux * e0, a0[1] + uz * e0)
            c1 = (a0[0] + ux * e1, a0[1] + uz * e1)
            zone = [[r(c0[0] - uz * HW), r(c0[1] + ux * HW)], [r(c1[0] - uz * HW), r(c1[1] + ux * HW)],
                    [r(c1[0] + uz * HW), r(c1[1] - ux * HW)], [r(c0[0] + uz * HW), r(c0[1] - ux * HW)]]
            cid = chr(ord("a") + k)
            k += 1
            cams.append((cid, pos, look, zone))
            ends = []
            if i == 0 and j == 0:
                ends.append(f"the door to {ta} just below the camera")
            if i == len(lp) - 2 and j == parts - 1:
                ends.append(f"the door to {tb} at the far end")
            elif j == parts - 1:
                ends.append("the turn at the far end")
            see[cid] = (f"High at one end of a stretch of the passage, looking along it: the bare walls and ceiling pipes running away, "
                        + (", ".join(ends) if ends else "more passage ahead") + ".")
    room.route = lp
    room.cams = cams
    room.see = see
    # Lights along it.
    for i in range(len(lp) - 1):
        a0, a1 = lp[i], lp[i + 1]
        L = math.hypot(a1[0] - a0[0], a1[1] - a0[1])
        n = max(1, round(L / 4.0))
        for j in range(n):
            t = (j + 0.5) / n
            room.light(a0[0] + (a1[0] - a0[0]) * t, a0[1] + (a1[1] - a0[1]) * t, tone, power=140, energy=0.8, range_=5.0, y=2.7)
    return room, lp


def passage_door(room, end, inward, to, spawn, other_spawn_name, label):
    """A door at `end` of the passage (on its end wall), leading `to` that room."""
    hw = DOOR_W / 2
    ex, ez = end
    ux, uz = inward
    zone = [[ex - uz * hw, ez + ux * hw], [ex + uz * hw, ez - ux * hw],
            [ex + uz * hw + ux * DOOR_D, ez - ux * hw + uz * DOOR_D], [ex - uz * hw + ux * DOOR_D, ez + ux * hw + uz * DOOR_D]]
    room.doors.append({"id": "to_" + to, "zone": [[r(a), r(b)] for a, b in zone], "to": to, "spawn": spawn})
    room.desc["door_" + to] = label
    yaw = math.degrees(math.atan2(ux, uz))
    room.spawns[other_spawn_name] = [r(ex + ux * INSET), r(ez + uz * INSET), r(yaw)]
