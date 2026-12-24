import bpy
from mathutils import Vector

sc = bpy.context.scene


def region(x, z, w, d, height):
    objects = []
    for o in sc.objects:
        if o.type not in ("MESH", "FONT", "CURVE", "LIGHT"):
            continue
        vs = (
            [o.matrix_world @ Vector(v) for v in o.bound_box]
            if o.type != "LIGHT"
            else [o.location]
        )
        if all(
            abs(v.x - x) < w / 2 and abs(-v.y - z) < d / 2 and -0.045 <= v.z < height
            for v in vs
        ):
            objects.append(o)
    return objects


groups = {
    "turnstile": region(-0.3, -1.99, 0.53, 1.52, 1.3),
    "vending": region(-2.32, -3.48, 1.029, 1.14, 2.18),
    "tickets": region(-1.28, -3.48, 1.028, 1.14, 2.18),
}
from pathlib import Path

collections = set()
for k, obs in groups.items():
    coll = bpy.data.collections.new(k)
    for o in obs:
        coll.objects.link(o)
    collections.add(coll)
    print(k, len(obs))
bpy.data.libraries.write(
    str(Path(__file__).resolve().parent / "library" / "transit.blend"),
    collections,
    compress=True,
)
