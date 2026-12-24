"""Generate inspector thumbnails using the same fitted assemblies as final renders."""

import sys
from pathlib import Path
import bpy
from mathutils import Vector

here = Path(__file__).resolve().parent
sys.path.insert(0, str(here))
from compiler import industrial, configure, camera, lamp, materials

from fittings import SIZES

sizes = {
    **SIZES,
    "primitive": [1, 1, 1],
    "bench": [1, 0.9, 2],
    "cold": [0.9, 0.85, 0.3],
    "clipboard": [0.4, 0.56, 0.05],
    "banner": [3, 1.5, 0.15],
    "counter": [2, 1.25, 2],
    "worklight": [0.8, 1.42, 0.59],
    "flood": [0.56, 0.62, 0.44],
    "sandbags": [2.8, 1.35, 0.65],
    "vent": [2, 0.25, 1],
    "console": [0.6, 1.2, 0.46],
    "turnstile": [0.34, 1.1, 1.2],
    "vending": [0.97, 2.1, 1],
    "tickets": [0.97, 2.1, 1],
}
if "--fittings" in sys.argv:
    sizes = SIZES
if "--worklight" in sys.argv:
    sizes = {"worklight": sizes["worklight"]}
out = here.parents[1] / "editor/client/public/room-art"
out.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
spec = {
    "id": "thumbnail",
    "props": [
        dict(name=k + "_01", pos=[0, 0, 0], size=v, art={"asset": k})
        for k, v in sizes.items()
    ],
    "floor": [[-4, -4], [-4, 4], [4, 4], [4, -4]],
    "wall_h": 3.5,
}
industrial.build(
    spec, sc, str(here / "library"), dict(accent=[0.2, 0.7, 1], key=[1, 1, 1]), []
)
materials.apply(sc)
configure(sc)
sc.render.resolution_x = 240
sc.render.resolution_y = 180
sc.render.resolution_percentage = 100
sc.cycles.samples = 6
sc.render.film_transparent = True
items = list(sc.objects)
cam = camera(sc, "Asset")
sc.camera = cam
cam.data.type = "ORTHO"
lamp(1.7, 2.5, 3.8, (1, 0.9, 0.81), 270, 3, (0, 0, 0.7))
lamp(-2, 1, 1.8, (0.62, 0.82, 1), 145, 2, (0, 0, 0.65))
lamp(0, -2, 3, (0.77, 0.88, 1), 330, 2, (0, 0, 0.6))
for key, (w, h, d) in sizes.items():
    for ob in items:
        ob.hide_render = ob.get("art_prop") != key + "_01"
    focus = Vector((0, 0, h * 0.5))
    cam.location = focus + Vector(
        (2.3, -5, 6 if key.startswith("dress_") else 4 if key == "vent" else 1.65)
    )
    cam.rotation_euler = (focus - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.ortho_scale = (
        max(w * 0.91 + d * 0.42, h * 1.29 + d * 0.54 + w * 0.19) * 1.12
    )
    sc.render.filepath = str(out / (key + ".png"))
    bpy.ops.render.render(write_still=True)
