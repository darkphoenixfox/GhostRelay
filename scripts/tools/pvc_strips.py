"""Export articulated PVC panels from the GhostRelay root with background Blender."""
import bpy
import sys
from pathlib import Path
from math import cos, sin

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "room_art"))
from geometry import box, make, loc, mat, pipe

bpy.ops.wm.read_factory_settings(use_empty=True)
torn = "--torn" in sys.argv
metal = mat("Runners", (.14,.17,.19), .31,.74)
steel = mat("Clamp", (.44,.51,.56), .25,.76)
vinyl = mat("Blue smoke PVC", (.27,.44,.49), .23)
vinyl.diffuse_color = (.27,.44,.49,.25)
vinyl.node_tree.nodes.get("Principled BSDF").inputs["Alpha"].default_value = .25
vinyl.use_backface_culling = False
box(0,0,2.44,2.64,.092,.11,metal)
for side in (-1,1):
    box(0,side*.048,2.49,2.64,.009,.014,steel)
    box(side*1.29,0,2.405,.058,.164,.171,metal)
    pipe((side*1.25,0,2.5),(side*1.25,0,2.89),.019,steel)
for i in range(14):
    x = (i-6.5)*.186
    box(x,0,2.385,.179,.038,.061,steel)
    for dx in (-.06,.06):
        pipe((x+dx,-.024,2.417),(x+dx,.024,2.417),.009,metal)
    vs, uv, faces = [], [], []
    for j in range(33):
        t = j/32
        for k in range(9):
            u = k/8
            z = (-1)**i*.007 + .014*(2*u-1)**2 + .019*t*sin(i*.7+t*6)
            if torn:
                # Keep the original UV distances for the articulated links.
                drop = [32,32,28,21,6,4,3,5,4,7,12,30,32,32][i]
                if drop < 32 and j == drop:
                    t = (drop-.6+.55*sin(11*u+3*i)+.28*cos(24*u))/32
            vs.append(loc((u-.5)*.201 + t*t*.011*sin(i),z,2.402-t*(2.34+.017*cos(i*7))))
            uv.append((u,1-t))
            a = len(vs)-1
            if j and k:
                faces.append((a-10,a-1,a,a-9))
        if torn and j == drop:
            break
    ob = make("Strip_%02d"%i,vs,faces,vinyl,0)
    ob.location.x = x
    layer = ob.data.uv_layers.new()
    for loop in ob.data.loops:
        layer.data[loop.index].uv = uv[loop.vertex_index]
    for poly in ob.data.polygons:
        poly.use_smooth = True

bpy.ops.export_scene.gltf(filepath=str(Path("assets/models/props/pvc_torn.glb" if torn else "assets/models/props/pvc_strips.glb").resolve()),
                           export_format="GLB",export_apply=True,export_yup=True)
