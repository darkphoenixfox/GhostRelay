"""Place a library assembly in an editor prop's base-centred bounds."""

import sys
from math import radians
from pathlib import Path
import bpy
from mathutils import Matrix, Vector
from geometry import loc, mat

TRANSIT = ("turnstile", "tickets", "vending")


def transit(sc, library, key, cache):
    if key not in cache:
        with bpy.data.libraries.load(str(Path(library) / "transit.blend")) as (_, dst):
            dst.collections = [key]
        cache[key] = dst.collections[0]
    for src in cache[key].objects:
        obj = src.copy()
        obj.data = src.data.copy()
        sc.collection.objects.link(obj)


def surface_variant(source, art):
    m = source.copy()
    nt = m.node_tree
    bs = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if not bs:
        return m
    p = bs.inputs
    if "wear" in art:
        clean = art["wear"] == "clean"
        rough = p["Roughness"]
        if rough.is_linked:
            nt.links.remove(rough.links[0])
        rough.default_value = 0.22 if clean else 0.56
        for n in nt.nodes:
            if n.type == "BUMP":
                n.inputs["Strength"].default_value = 0.08 if clean else 0.78
        # Vary surface oxidation without baking wear into any shared material.
        color = p["Base Color"]
        noise = nt.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 7
        noise.inputs["Detail"].default_value = 6
        mix = nt.nodes.new("ShaderNodeMixRGB")
        mix.blend_type = "SCREEN" if clean else "MULTIPLY"
        mix.inputs[0].default_value = 0.075 if clean else 0.77
        if color.is_linked:
            nt.links.new(color.links[0].from_socket, mix.inputs[1])
        else:
            mix.inputs[1].default_value = color.default_value
        nt.links.new(noise.outputs["Fac"], mix.inputs[2])
        nt.links.new(mix.outputs[0], color)
    if "glow" in art:
        p["Emission Strength"].default_value = art["glow"]
        col = p["Emission Color"]
        if col.is_linked:
            nt.links.remove(col.links[0])
        col.default_value = (*art.get("tint", [0.08, 0.72, 1]), 1)
    return m


def finish(objects, art, palette, p):
    meshes = [o for o in objects if o.type == "MESH" and o.active_material]
    areas = {}
    for o in meshes:
        m = o.active_material
        areas[m] = areas.get(m, 0) + sum(f.area for f in o.data.polygons)
    if not areas:
        return
    body = max(areas, key=areas.get)
    override = art.get("material")
    base = palette.get(override, body)
    if override == "colour":
        base = mat("Prop colour", p.get("color", [0.35] * 3), p.get("rough", 0.45))
    emit = set()
    for m in areas:
        if m.node_tree and any(
            n.type == "BSDF_PRINCIPLED"
            and n.inputs["Emission Strength"].default_value > 0
            for n in m.node_tree.nodes
        ):
            emit.add(m)
    variants = {}
    for source in areas:
        opts = {}
        if source == body and "wear" in art:
            opts["wear"] = art["wear"]
        if "glow" in art and (source in emit or (not emit and source == body)):
            opts.update(glow=art["glow"], tint=art.get("tint", [0.08, 0.72, 1]))
        target = base if source == body else source
        variants[source] = surface_variant(target, opts) if opts else target
    for o in meshes:
        target = variants[o.active_material]
        if target != o.active_material:
            o.material_slots[0].link = "OBJECT"
            o.material_slots[0].material = target
    if "glow" in art:
        for obj in objects:
            if obj.type == "LIGHT":
                obj.data.energy *= art["glow"]
                obj.data.color = art.get("tint", [0.08, 0.72, 1])


def place(sc, p, build, palette, library, cache):
    art = p["art"]
    asset = art["asset"]
    x, h, z = p["pos"]
    w, t, d = p["size"]
    count = art.get("count", 2) if art.get("fit") == "repeat" else 1
    if min(w, t, d) <= 0:
        raise ValueError(p["name"] + " needs positive dimensions")
    start = len(sc.objects)
    if asset in TRANSIT:
        transit(sc, library, asset, cache)
    elif asset == "primitive":
        sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
        import build_room

        build_room.prop(p["name"], dict(p, pos=[0, 0, 0], rot=0), palette["steel"])
    else:
        size = {
            "cold": [0.9, 0.85, 0.3],
            "bench": [1, 0.9, 2],
            "sandbags": [2.8, 1.35, 0.65],
            "banner": [3, 1.5, 0.15],
            "clipboard": [0.4, 0.56, 0.05],
        }.get(asset, [1, 1, 1])
        build[asset](dict(p, pos=[0, 0, 0], size=size, rot=0, template=True))
    objects = list(sc.objects)[start:]
    bpy.context.view_layer.update()
    finish(objects, art, palette, p)
    vs = [
        o.matrix_world @ Vector(v)
        for o in objects
        if o.type in ("MESH", "CURVE", "FONT")
        for v in o.bound_box
    ]
    lo, hi = [Vector(fn(axis) for axis in zip(*vs)) for fn in (min, max)]
    origin = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    scale = [a / max(b, 0.00001) for a, b in zip((w / count, d, t), hi - lo)]
    if art.get("fit") == "contain":
        scale = [min(scale)] * 3
    if asset == "primitive":
        origin = Vector((0, 0, 0))
        scale = [1 / count, 1, 1]
    # Keep rotations and nonuniform scales on separate transforms to avoid shear.
    for i in range(count):
        parent = bpy.data.objects.new(p["name"], None)
        sc.collection.objects.link(parent)
        parent.matrix_world = (
            Matrix.Translation(loc(x, z, h))
            @ Matrix.Rotation(radians(p.get("rot", 0)), 4, "Z")
            @ Matrix.Translation(((i + 0.5) * w / count - w / 2, 0, 0))
            @ Matrix.Diagonal((*scale, 1))
            @ Matrix.Translation(-origin)
        )
        for original in objects:
            o = original if i == 0 else original.copy()
            if i:
                sc.collection.objects.link(o)
            o.parent = parent
            o["art_prop"] = p["name"]
