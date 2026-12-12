"""Cloth bone chains for a character's loose cloth (D-044): headband tails,
sash tails and the like get their own chains of bones, so the game can swing
them with spring bones instead of gluing them to the nearest limb.

Used by split_parts.py (`--cloth <spec.json>`), after the body is scaled to
height with its feet on the ground. Coordinates are Blender's in that space:
x = the character's left, y = behind, z = up, metres.

Spec: {"chains": [{
    "name":    bone name prefix (bones are <name>_0 .. <name>_<n-1>)
    "parent":  the Mixamo bone the chain hangs from, e.g. "Head", "Hips"
    "part":    the body part its faces go to (split_parts.PARTS), e.g. "head"
    "anchor":  [x, y, z] where it is tied on: the chain runs away from here
    "box":     [[x0, y0, z0], [x1, y1, z1]] loose pieces whose centre is inside...
    "min_red": ...and whose faces are at least this share cloth-red in the texture
    "bones":   how many bones
    "each":    true: one chain per piece found (named <name><k>)
}]}

The mesh is many loose pieces (kitbashed); cloth pieces are picked whole, so
no piece is split between a limb and a chain.
"""
import bmesh
import numpy as np
from mathutils import Vector


def _red(c):
    return c[0] > 0.3 and c[0] > c[1] * 2.0 and c[0] > c[2] * 1.3


def _texture(body):
    for m in body.data.materials:
        if m and m.use_nodes:
            for n in m.node_tree.nodes:
                if n.type == "TEX_IMAGE" and n.image:
                    w, h = n.image.size
                    return np.array(n.image.pixels[:]).reshape(h, w, 4)
    return None


def _pieces(bm):
    """Loose pieces: lists of face indices."""
    seen = set()
    out = []
    for f in bm.faces:
        if f.index in seen:
            continue
        seen.add(f.index)
        stack, piece = [f], []
        while stack:
            g = stack.pop()
            piece.append(g.index)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen:
                        seen.add(h.index)
                        stack.append(h)
        out.append(piece)
    return out


def rig(arm, body, spec, bone_prefix):
    """Adds the chains' bones to `arm` and moves the cloth's weights onto
    them. Returns {bone name: part} for split_parts.part_of_bone."""
    import bpy
    me = body.data
    px = _texture(body)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    uvl = bm.loops.layers.uv.active
    red = set()
    if px is not None and uvl is not None:
        h, w = px.shape[:2]
        for f in bm.faces:
            n = sum(1 for l in f.loops if _red(px[min(h - 1, int(l[uvl].uv.y % 1 * h)), min(w - 1, int(l[uvl].uv.x % 1 * w))]))
            if n >= 2:
                red.add(f.index)
    co = np.array([tuple(v.co) for v in me.vertices])   # transforms are applied by now
    pieces = [(p, sorted({v.index for fi in p for v in bm.faces[fi].verts})) for p in _pieces(bm)]
    bm.free()

    chains = []   # (name, parent, part, anchor, vertex indices, bones)
    for c in spec["chains"]:
        lo, hi = np.array(c["box"][0]), np.array(c["box"][1])
        found = []
        for faces, verts in pieces:
            cen = co[verts].mean(axis=0)
            if np.all(cen >= lo) and np.all(cen <= hi) and sum(1 for f in faces if f in red) / len(faces) >= c.get("min_red", 0.0):
                found.append(verts)
        if not found:
            print("cloth: chain", c["name"], "found no pieces")
            continue
        groups = [[v] for v in found] if c.get("each") else [found]
        for k, g in enumerate(groups):
            name = c["name"] + (str(k) if c.get("each") else "")
            verts = sorted({i for piece in g for i in piece})
            chains.append((name, c["parent"], c.get("part", "torso"), np.array(c["anchor"]), verts, int(c.get("bones", 3))))

    parts = {}
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.data.edit_bones
    plan = []
    for name, parent, part, anchor, verts, n in chains:
        p = co[verts]
        # The chain's line: its main axis, pointing away from the knot.
        cen = p.mean(axis=0)
        u, s, vt = np.linalg.svd(p - cen, full_matrices=False)
        d = vt[0]
        if np.dot(cen - anchor, d) < 0:
            d = -d
        t = (p - anchor) @ d
        t0, t1 = t.min(), t.max()
        span = max(t1 - t0, 1e-4)
        joints = []
        for k in range(n + 1):
            tk = t0 + span * k / n
            near = np.abs(t - tk) <= span / (2 * n) + 1e-6
            joints.append(p[near].mean(axis=0) if near.any() else anchor + d * tk)
        par = eb[bone_prefix + parent]
        for k in range(n):
            b = eb.new("%s_%d" % (name, k))
            b.head = Vector(joints[k])
            b.tail = Vector(joints[k + 1])
            if (b.tail - b.head).length < 1e-3:
                b.tail = b.head + Vector(d) * 0.02
            b.parent = par
            b.use_connect = k > 0
            par = b
            parts[b.name] = part
        plan.append((name, parent, verts, (t - t0) / span * n, n))
        print("cloth: chain", name, "on", parent, "->", part, "%d verts, %.2f m, %d bones" % (len(verts), span, n))
    bpy.ops.object.mode_set(mode="OBJECT")

    # Weights: along the chain each vertex blends the two nearest bones; the
    # first bit by the knot also holds to the parent, so it stays tied on.
    for name, parent, verts, u, n in plan:
        groups = [body.vertex_groups.get("%s_%d" % (name, k)) or body.vertex_groups.new(name="%s_%d" % (name, k)) for k in range(n)]
        pg = body.vertex_groups[bone_prefix + parent]
        for vi, uu in zip(verts, u):
            for g in list(me.vertices[vi].groups):
                body.vertex_groups[g.group].remove([vi])
            w = np.array([max(0.0, 1.0 - abs(uu - (k + 0.5))) for k in range(n)])
            if uu < 0.5:
                w[0] = 1.0
            hold = max(0.0, 1.0 - uu / 0.35) * 0.8
            tot = w.sum()
            for k in range(n):
                if w[k] > 0:
                    groups[k].add([vi], float(w[k] / tot * (1.0 - hold)), "REPLACE")
            if hold > 0:
                pg.add([vi], hold, "REPLACE")
    return parts
