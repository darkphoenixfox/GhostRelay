import bpy
from mathutils import Vector
from math import sin, cos, tau


def loc(x, z, y):
    return (x, -z, y)


def make(name, vs, fs, m=None, b=0.008):
    me = bpy.data.meshes.new(name)
    me.from_pydata(vs, [], fs)
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    if m:
        me.materials.append(m)
    if b:
        mod = o.modifiers.new("Edge highlights", "BEVEL")
        mod.width = b
        mod.segments = 2
        mod.harden_normals = True
    return o


def slab(name, pts, h, t, m=None, side=False, b=0.008):
    n = len(pts)
    v = [loc(k, x, y) if side else loc(x, y, k) for k in (h, h + t) for x, y in pts]
    f = [list(range(n)), list(reversed(range(n, 2 * n)))] + [
        [(i + 1) % n, i, i + n, (i + 1) % n + n] for i in range(n)
    ]
    if (
        sum(
            x * pts[(i + 1) % n][1] - y * pts[(i + 1) % n][0]
            for i, (x, y) in enumerate(pts)
        )
        < 0
    ):
        f = [face[::-1] for face in f]
    return make(name, v, f, m, b)


def box(x, z, h, w, d, t, m=None, b=0.006, name="Panel"):
    return slab(
        name,
        [
            (x - w / 2, z - d / 2),
            (x + w / 2, z - d / 2),
            (x + w / 2, z + d / 2),
            (x - w / 2, z + d / 2),
        ],
        h,
        t,
        m,
        False,
        b,
    )


def mat(name, c, r=0.3, metal=0, e=0, bump=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.diffuse_color = (*c, 1)
    nt = m.node_tree
    P = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs
    for k, val in [
        ("Base Color", (*c, 1)),
        ("Roughness", r),
        ("Metallic", metal),
        ("Emission Color", (*c, 1)),
        ("Emission Strength", e),
    ]:
        P[k].default_value = val
    if bump:
        N = nt.nodes.new
        L = nt.links.new
        tex = N("ShaderNodeTexNoise")
        tex.inputs["Scale"].default_value = 25 if metal > 0.5 else 9
        tex.inputs["Detail"].default_value = 6
        L(N("ShaderNodeNewGeometry").outputs["Position"], tex.inputs[0])
        a = N("ShaderNodeBump")
        a.inputs["Strength"].default_value = 0.32
        a.inputs["Distance"].default_value = bump
        L(tex.outputs[0], a.inputs["Height"])
        L(a.outputs[0], P["Normal"])
        f = N("ShaderNodeMath")
        f.operation = "MULTIPLY_ADD"
        f.inputs[1].default_value = 0.56
        f.inputs[2].default_value = r - 0.28
        L(tex.outputs[0], f.inputs[0])
        L(f.outputs[0], P["Roughness"])
    return m


def pipe(a, b, r, m):
    p, q = Vector(loc(*a)), Vector(loc(*b))
    d = q - p
    u = d.orthogonal().normalized() * r
    v = d.normalized().cross(u)
    N = 16
    vs = [
        pt + u * cos(i * tau / N) + v * sin(i * tau / N)
        for pt in [p, q]
        for i in range(N)
    ]
    return make(
        "Conduit",
        vs,
        [list(reversed(range(N))), list(range(N, N * 2))]
        + [[i, (i + 1) % N, (i + 1) % N + N, i + N] for i in range(N)],
        m,
        min(0.002, r / 4),
    )


def lamp(x, z, h, col, power, size=0.5, dest=None):
    data = bpy.data.lights.new("Practical", "AREA" if dest else "POINT")
    data.color = col
    data.energy = power
    if dest:
        data.shape = "DISK"
        data.size = size
    else:
        data.shadow_soft_size = size
    o = bpy.data.objects.new("Pool of light", data)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc(x, z, h)
    if dest:
        o.rotation_euler = (
            (Vector(loc(*dest)) - o.location).to_track_quat("-Z", "Y").to_euler()
        )
    return o
