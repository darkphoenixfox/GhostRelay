import bpy


# Object-independent, metre-scaled wrapping for meshes without UVs.
def finish_surface(
    m, atlas, quadrant, scale, gain, rough, relief, wet=False, retain=0.0
):
    nt = m.node_tree
    N = nt.nodes.new
    L = nt.links.new
    P = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs
    previous = {}
    if retain:
        for key in ("Base Color", "Roughness", "Normal"):
            previous[key] = P[key].links[0].from_socket
    for n in list(nt.nodes):
        if not retain and n.type not in ["BSDF_PRINCIPLED", "OUTPUT_MATERIAL"]:
            nt.nodes.remove(n)

    def calc(op, a, b):
        t = N("ShaderNodeMath")
        t.operation = op
        for i, q in enumerate([a, b]):
            if isinstance(q, (int, float)):
                t.inputs[i].default_value = q
            else:
                L(q, t.inputs[i])
        return t.outputs[0]

    geom = N("ShaderNodeNewGeometry")
    pos = geom.outputs["Position"]
    xyz = N("ShaderNodeSeparateXYZ")
    L(pos, xyz.inputs[0])
    x, y, z = xyz.outputs
    nor = N("ShaderNodeSeparateXYZ")
    L(geom.outputs["Normal"], nor.inputs[0])

    def planar(a, b, k):
        return calc(
            "ADD", calc("MULTIPLY", a, calc("SUBTRACT", 1, k)), calc("MULTIPLY", b, k)
        )

    u = planar(x, y, calc("ABSOLUTE", nor.outputs[0], 0))
    v = planar(z, y, calc("ABSOLUTE", nor.outputs[2], 0))
    uv = N("ShaderNodeCombineXYZ")
    for i, val in enumerate([u, v]):
        t = calc("PINGPONG", calc("MULTIPLY", val, scale), 1)
        L(
            calc("ADD", calc("MULTIPLY", t, 0.488), 0.006 + 0.5 * quadrant[i]),
            uv.inputs[i],
        )
    tex = N("ShaderNodeTexImage")
    tex.image = atlas
    L(uv.outputs[0], tex.inputs[0])
    mix = N("ShaderNodeMixRGB")
    mix.blend_type = "MULTIPLY"
    mix.inputs[0].default_value = 1
    L(tex.outputs[0], mix.inputs[1])
    mix.inputs[2].default_value = (*gain, 1)
    if m.get("painted_panel"):
        # Preserve panel seams and relief while muting uniform baked grime.
        coat = N("ShaderNodeMixRGB")
        coat.inputs[0].default_value = 0.23 if m.get("clean_lab") else 0.51
        L(mix.outputs[0], coat.inputs[1])
        coat.inputs[2].default_value = (0.165, 0.18, 0.193, 1)
        L(coat.outputs[0], P["Base Color"])
    else:
        L(mix.outputs[0], P["Base Color"])

    def noise(scale, det):
        n = N("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = det
        n.inputs["Roughness"].default_value = 0.63
        L(pos, n.inputs[0])
        return n.outputs[0]

    n = noise(2.2 if wet else 8, 6)
    ramp = N("ShaderNodeValToRGB")
    L(n, ramp.inputs[0])
    r = ramp.color_ramp
    for e, p, val in zip(r.elements, [0.41, 0.56], rough):
        e.position = p
        e.color = (val, val, val, 1)
    L(ramp.outputs[0], P["Roughness"])
    bump = N("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.42
    bump.inputs["Distance"].default_value = relief
    L(
        calc(
            "ADD",
            tex.outputs[0],
            calc("MULTIPLY", noise(48 if wet else 28, 4), 0.25 if wet else 0.085),
        ),
        bump.inputs["Height"],
    )
    L(bump.outputs[0], P["Normal"])
    for key, original in previous.items():
        # Mix in scene-linear space before lights and incident masks.
        layer = N("ShaderNodeMix")
        layer.data_type = {
            "Base Color": "RGBA",
            "Roughness": "FLOAT",
            "Normal": "VECTOR",
        }[key]
        layer.inputs[0].default_value = retain
        a, b = [s for s in layer.inputs if s.enabled and s.name in ("A", "B")]
        L(P[key].links[0].from_socket, a)
        L(original, b)
        L(next(o for o in layer.outputs if o.enabled), P[key])
    if wet:
        P["Coat Weight"].default_value = 0.27
        P["Coat Roughness"].default_value = 0.045
        top = N("ShaderNodeBump")
        top.inputs["Distance"].default_value = 0.0036
        top.inputs["Strength"].default_value = 0.46
        L(noise(21, 5), top.inputs["Height"])
        L(top.outputs[0], P["Coat Normal"])


def arrange(nt):
    levels = {}

    def visit(node, d):
        if levels.get(node, -1) >= d:
            return
        levels[node] = d
        for a in node.inputs:
            for link in a.links:
                visit(link.from_node, d + 1)

    for n in nt.nodes:
        if n.type == "OUTPUT_MATERIAL":
            visit(n, 0)
    rows = {}
    for n, d in levels.items():
        n.location = (-d * 315, rows.get(d, 0))
        rows[d] = n.location.y - 560


def apply(scene):
    # Emissive texture cards only. Preserve materials with independent albedo.
    group = bpy.data.node_groups.new("Display response", "ShaderNodeTree")
    for key in ["Artwork", "Response", "Peak"]:
        sock = group.interface.new_socket(
            name=key,
            in_out="INPUT",
            socket_type="NodeSocketColor" if key == "Artwork" else "NodeSocketFloat",
        )
        if key != "Artwork":
            sock.default_value = 1.65 if key == "Response" else 1.26
    group.interface.new_socket(
        name="Surface", in_out="OUTPUT", socket_type="NodeSocketShader"
    )
    N = group.nodes.new
    L = group.links.new
    a = N("NodeGroupInput")
    a.location = (-450, 0)
    b = N("ShaderNodeGamma")
    b.location = (-220, 0)
    e = N("ShaderNodeEmission")
    out = N("NodeGroupOutput")
    out.location = (220, 0)
    L(a.outputs[0], b.inputs[0])
    L(a.outputs[1], b.inputs[1])
    L(b.outputs[0], e.inputs[0])
    L(a.outputs[2], e.inputs[1])
    L(e.outputs[0], out.inputs[0])
    count = 0
    for m in {
        o.active_material
        for o in scene.objects
        if o.type == "MESH" and len(o.data.polygons) == 1
    }:
        if not m or not m.node_tree:
            continue
        nt = m.node_tree
        for output in [
            n for n in nt.nodes if n.type == "OUTPUT_MATERIAL" and n.inputs[0].is_linked
        ]:
            p = output.inputs[0].links[0].from_node
            if p.type != "BSDF_PRINCIPLED":
                continue
            base = p.inputs["Base Color"]
            light = p.inputs["Emission Color"]
            power = p.inputs["Emission Strength"]
            if (
                power.is_linked
                or power.default_value <= 0
                or not base.is_linked
                or not light.is_linked
            ):
                continue
            src = light.links[0].from_socket
            if src != base.links[0].from_socket or src.node.type != "TEX_IMAGE":
                continue
            g = nt.nodes.new("ShaderNodeGroup")
            g.node_tree = group
            g.location = p.location.copy()
            p.location.y -= 410
            g.inputs[1].default_value = 1.02 + 0.65 * max(
                0, min(1, (power.default_value - 1.6) / 1.4)
            )
            g.inputs[2].default_value = min(1.55, power.default_value * 1.14)
            nt.links.new(src, g.inputs[0])
            nt.links.new(g.outputs[0], output.inputs[0])
            count += 1
    print("Shared display materials:", count)
    return group


def wear(m, D, lab):
    nt = m.node_tree
    N = nt.nodes.new
    L = nt.links.new
    P = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs
    pos = next(n for n in nt.nodes if n.type == "NEW_GEOMETRY").outputs["Position"]

    def op(mode, *args):
        n = N("ShaderNodeMath")
        n.operation = mode
        for i, a in enumerate(args):
            if isinstance(a, (float, int)):
                n.inputs[i].default_value = a
            else:
                L(a, n.inputs[i])
        return n.outputs[0]

    def mul(x, y):
        return op("MULTIPLY", x, y)

    def plus(x, y):
        return op("ADD", x, y)

    def mapping(angle, w, h):
        n = N("ShaderNodeMapping")
        L(pos, n.inputs["Vector"])
        n.inputs["Rotation"].default_value[2] = angle
        n.inputs["Scale"].default_value = (w, h, 1)
        return n.outputs[0]

    def noise(v, scale):
        n = N("ShaderNodeTexNoise")
        L(v, n.inputs[0])
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = 5
        n.inputs["Roughness"].default_value = 0.63
        return n.outputs[0]

    def blend(x, y, f, mode="MIX"):
        n = N("ShaderNodeMixRGB")
        n.blend_type = mode
        for i, a in enumerate([f, x, y]):
            if isinstance(a, (int, float, tuple)):
                n.inputs[i].default_value = a
            else:
                L(a, n.inputs[i])
        return n.outputs[0]

    def curve(v, a, b):
        n = N("ShaderNodeMapRange")
        L(v, n.inputs[0])
        n.inputs[1].default_value = a
        n.inputs[2].default_value = b
        return n.outputs[0]

    tex = N("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(D + "/wear.png")
    tex.image.pack()
    tex.extension = "MIRROR"
    L(mapping(0.46, 0.48, 0.54), tex.inputs[0])
    grain = tex.outputs[0]
    patch = noise(pos, 1.3)
    chip = curve(grain, 0.12, 0.32)
    scratches = 0
    for angle in [0.53, -0.7, 1.63]:
        v = mapping(angle, 1.8, 28)
        streak = curve(noise(v, 4), 0.635, 0.76)
        scratches = plus(scratches, mul(streak, curve(noise(v, 0.42), 0.43, 0.68)))
    old = P["Base Color"].links[0].from_socket
    base = blend(old, (1.84, 1.8, 1.78, 1), 1, "MULTIPLY")
    base = blend(base, grain, 0.19 if lab else 0.115)
    base = blend(base, (0.43, 0.398, 0.345, 1), mul(0.76, scratches))
    base = blend(
        base, (0.26, 0.237, 0.194, 1), mul(curve(patch, 0.42, 0.67), mul(0.32, chip))
    )
    if lab:
        base = blend(base, (0.695, 0.695, 0.695, 1), 1, "MULTIPLY")
    if lab:
        # Dry facility slab. Keep the traffic marks in diffuse light even when
        # a camera looks away from the lamps. All masks use world metres.
        dirt = curve(plus(mul(0.65, noise(pos, 0.81)), mul(0.35, grain)), 0.31, 0.48)
        pitting = curve(noise(pos, 36), 0.58, 0.69)
        stain = curve(plus(mul(0.8, patch), mul(0.2, pitting)), 0.51, 0.56)
        base = blend(base, (1.24, 1.21, 1.16, 1), 1, "MULTIPLY")
        base = blend(base, (0.36, 0.31, 0.24, 1), dirt, "MULTIPLY")
        base = blend(base, (0.62, 0.53, 0.45, 1), stain, "MULTIPLY")
        base = blend(base, (0.25, 0.22, 0.19, 1), pitting, "MULTIPLY")
        # Accumulated dust against equipment and along the skirting.
        ao = N("ShaderNodeAmbientOcclusion")
        ao.samples = 4
        ao.inputs["Distance"].default_value = 0.54
        edge = curve(op("SUBTRACT", 1, ao.outputs["AO"]), 0.03, 0.46)
        base = blend(base, (0.39, 0.31, 0.23, 1), edge, "MULTIPLY")
    if m.get("resin"):
        slab = N("ShaderNodeTexImage")
        slab.image = bpy.data.images.load(D + "/lz_paving.png")
        slab.image.pack()
        L(mapping(0.27, 0.225, 0.225), slab.inputs[0])
        base = blend(base, slab.outputs[0], 0.72)
        base = blend(base, (0.117, 0.12, 0.125, 1), 0.29)
        base = blend(base, (0.84, 0.84, 0.83, 1), 1, "MULTIPLY")
        base = blend(base, (0.34, 0.32, 0.29, 1), edge, "MULTIPLY")
    if m.get("clean_lab"):
        original = base
        retain = m.get("weathering", 0.0)
        slab = N("ShaderNodeTexImage")
        slab.image = bpy.data.images.load(D + "/lz_paving.png")
        slab.image.pack()
        L(mapping(0.08, 0.26, 0.26), slab.inputs[0])
        base = blend((0.098, 0.131, 0.163, 1), slab.outputs[0], 0.49)
        base = blend(base, (0.43, 0.39, 0.33, 1), mul(edge, grain), "MULTIPLY")
        base = blend(
            base,
            (0.62, 0.65, 0.68, 1),
            mul(0.47, curve(noise(pos, 0.82), 0.32, 0.68)),
            "MULTIPLY",
        )
        base = blend(base, (0.71, 0.76, 0.81, 1), mul(0.47, scratches), "MULTIPLY")
        base = blend(base, (0.39, 0.38, 0.35, 1), edge, "MULTIPLY")
        base = blend(base, original, retain)
        if m.get("sealed_tile"):
            base = blend(base, (.082,.091,.092,1), .38)
    L(base, P["Base Color"])
    r = plus(
        0.058 if lab else 0.045,
        plus(mul(0.11, chip), mul(0.12, curve(patch, 0.4, 0.59))),
    )
    if lab:
        r = plus(0.46, plus(mul(0.16, dirt), mul(0.14, chip)))
    if m.get("resin"):
        r = plus(0.163, plus(mul(0.067, dirt), mul(0.146, curve(patch, 0.465, 0.585))))
    if m.get("clean_lab"):
        sealed = plus(0.303, plus(mul(0.108, grain), mul(0.13, edge)))
        r = plus(mul(1 - retain, sealed), mul(retain, r))
    if m.get("sealed_tile"):
        r = plus(.208, plus(mul(.082, grain), mul(.135, edge)))
    if m.get("mess"):
        r = plus(r, 0.19)
    L(plus(r, mul(0.15, scratches)), P["Roughness"])
    b = N("ShaderNodeBump")
    b.inputs["Strength"].default_value = 0.47
    b.inputs["Distance"].default_value = 0.013 if lab else 0.005
    L(
        plus(
            plus(
                mul(0.22, grain),
                plus(
                    mul(0.38, noise(pos, 24)),
                    mul(0.78 if lab else 0.47, noise(mapping(0.13, 1, 2.4), 5)),
                ),
            ),
            mul(-0.13, scratches),
        ),
        b.inputs["Height"],
    )
    L(P["Normal"].links[0].from_socket, b.inputs["Normal"])
    L(b.outputs[0], P["Normal"])
    P["Metallic"].default_value = 0 if lab else 0.1
    P["Specular IOR Level"].default_value = 0.19 if lab else 0.29
    P["Anisotropic"].default_value = 0 if lab else 0.22
    if m.get("resin"):
        P["Specular IOR Level"].default_value = 0.38
        b.inputs["Distance"].default_value = 0.012
        if m.get("mess"):
            P["Specular IOR Level"].default_value = 0.445
            b.inputs["Distance"].default_value = 0.016
    if m.get("clean_lab"):
        b.inputs["Distance"].default_value = 0.009 + 0.004 * retain
        P["Specular IOR Level"].default_value = 0.275 - 0.085 * retain
    if m.get("sealed_tile"):
        b.inputs["Distance"].default_value = .013
        b.inputs["Strength"].default_value = .62
        P["Specular IOR Level"].default_value = .245
    arrange(nt)


def expand_steps(marks):
    """Expand a floor path from start XZ to end XZ, count and initial saturation."""
    from math import atan2, degrees, hypot
    for mark in marks:
        if mark[0] != "blood_steps":
            yield mark
            continue
        _, face, x, h, z, end_x, end_z, count, strength = mark
        length = hypot(end_x-x, end_z-z)
        if face != "floor" or length <= 0 or count < 2:
            raise ValueError("Blood trail needs two distinct floor points and at least two steps")
        dx, dz = (end_x-x)/length, (end_z-z)/length
        # The toe is +V (room -Z). The tread fills 38% x 90% of its atlas tile.
        yaw = degrees(atan2(-dx, -dz))
        for i in range(count):
            side = -1 if i%2 == 0 else 1
            offset = side * (.091, .105, .078)[i%3]
            t = (i + (0,.056,-.041,.025)[i%4])/(count-1) if 0 < i < count-1 else i/(count-1)
            yield ("sole", face, x+dx*t*length-dz*offset, h, z+dz*t*length+dx*offset,
                   -side*.306, .326, yaw-side*(7,5,9)[i%3], strength*(1-.83*t))


def incidents(material, marks, atlas):
    """Project onto the actual finish in world metres. No extra depth geometry."""
    from math import radians, cos, sin
    from mathutils import Vector

    if not marks:
        return
    nt = material.node_tree
    N, L = nt.nodes.new, nt.links.new
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs
    pos = N("ShaderNodeNewGeometry").outputs["Position"]

    def dot(axis):
        a = N("ShaderNodeVectorMath")
        a.operation = "DOT_PRODUCT"
        a.inputs[1].default_value = axis
        L(pos, a.inputs[0])
        return a.outputs["Value"]

    def mathnode(op, x, y, clip=False):
        a = N("ShaderNodeMath")
        a.operation = op
        a.use_clamp = clip
        L(x, a.inputs[0])
        if isinstance(y, (float, int)):
            a.inputs[1].default_value = y
        else:
            L(y, a.inputs[1])
        return a.outputs[0]

    def layer(key, ink, mask):
        sock = p[key]
        mix = N("ShaderNodeMixRGB")
        L(mask, mix.inputs[0])
        L(sock.links[0].from_socket, mix.inputs[1])
        mix.inputs[2].default_value = (*ink, 1)
        L(mix.outputs[0], sock)

    styles = {
        "pool": (0, 1, (0.093, 0.004, 0.002), 0.33),
        "spray": (1, 1, (0.125, 0.006, 0.003), 0.46),
        "print": (0, 0, (0.121, 0.007, 0.003), 0.49),
        "gouge": (1, 0, (0.012, 0.009, 0.007), 0.69),
        "spill": (0, 1, (0.054, 0.022, 0.005), 0.12),
    }
    for kind, face, x, h, z, w, height, degrees, strength in expand_steps(marks):
        col, row, color, rough = styles["print" if kind == "sole" else kind]
        center = Vector((x, -z, h))
        u = Vector(
            {
                "floor": (1, 0, 0),
                "north": (1, 0, 0),
                "south": (-1, 0, 0),
                "west": (0, 1, 0),
                "east": (0, -1, 0),
            }[face]
        )
        v = Vector((0, 1, 0) if face == "floor" else (0, 0, 1))
        a = radians(degrees)
        uv = N("ShaderNodeCombineXYZ")
        for i, (axis, tile) in enumerate(
            (
                ((cos(a) * u + sin(a) * v) / w, col),
                ((cos(a) * v - sin(a) * u) / height, row),
            )
        ):
            t = mathnode("ADD", dot(axis), 0.5 - center.dot(axis), True)
            L(
                mathnode("ADD", mathnode("MULTIPLY", t, 0.494), 0.003 + 0.5 * tile),
                uv.inputs[i],
            )
        tex = N("ShaderNodeTexImage")
        tex.image = atlas
        tex.label = kind
        L(uv.outputs[0], tex.inputs[0])
        inv = mathnode("ADD", mathnode("MULTIPLY", tex.outputs[0], -1.08), 1.04, True)
        if kind == "sole":
            # Incomplete transfer varies across the tread in world space.
            noise = N("ShaderNodeTexNoise")
            L(pos, noise.inputs["Vector"])
            noise.inputs["Scale"].default_value = 33
            transfer = mathnode("MULTIPLY", noise.outputs["Fac"], 4.0)
            inv = mathnode("MULTIPLY", inv, mathnode("ADD", transfer, -1.03, True))
        normal = u.cross(v)
        dist = mathnode(
            "ABSOLUTE", mathnode("ADD", dot(normal), -normal.dot(center)), 0
        )
        mask = mathnode("MULTIPLY", inv, mathnode("LESS_THAN", dist, 0.13))
        mask = mathnode("MULTIPLY", mask, strength)
        layer("Base Color", color, mask)
        layer("Roughness", (rough,) * 3, mask)
        if kind == "gouge":
            b = N("ShaderNodeBump")
            b.invert = True
            b.inputs["Distance"].default_value = 0.003
            L(mask, b.inputs["Height"])
            L(p["Normal"].links[0].from_socket, b.inputs["Normal"])
            L(b.outputs[0], p["Normal"])
    arrange(nt)
