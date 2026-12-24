"""Render reference-only colour guides from the saved editor cameras."""
import sys,json,bpy
from pathlib import Path
sys.path.insert(0,str(Path("scripts/tools").resolve()))
import build_room as br
room=sys.argv[sys.argv.index("--")+1]
assert Path(room).name == room and room not in ("", "..")
p=Path("assets/rooms")/room
out=Path("temp/guides")/room
if "--floor-check" in sys.argv: out=out/"diagnostics"
out.mkdir(parents=True,exist_ok=True)
s=json.loads((p/"spec.json").read_text())
br.build(s)
sc=bpy.context.scene
sc.render.engine="BLENDER_WORKBENCH"
sc.display.shading.light="FLAT"
sc.display.shading.color_type="OBJECT"
sc.display.shading.show_object_outline=True
sc.display.shading.object_outline_color=(.015,.01,.01)
sc.view_settings.view_transform="Standard"
for o in sc.objects:
 if o.type!="MESH":continue
 # Keep each authored face colour, including repeated Blender object names.
 bsdf=o.active_material.node_tree.nodes.get("Principled BSDF")
 o.color=bsdf.inputs["Base Color"].default_value
 if "--floor-check" in sys.argv and o.name.split(".")[0]=="floor":
  o.color=(1,.01,.01,1)
sc.display.shading.light="STUDIO"
sc.display.shading.show_specular_highlight=False
if room=="lt_subway":
 def box(pos,size,col):
  bpy.ops.mesh.primitive_cube_add(size=1,location=br.b(pos))
  m=bpy.context.object
  m.dimensions=(size[0],size[2],size[1])
  m.color=(*col,1)
 from math import ceil, floor
 from mathutils import Vector

 # Metres. Tile faces plus one full joint form the repeating pitch.
 joint=.004
 vertices=[]
 faces=[]
 def clip(poly,axis,limit,sign):
  result=[]
  for a,b in zip(poly,poly[1:]+poly[:1]):
   da=sign*(axis.dot(a)-limit)
   db=sign*(axis.dot(b)-limit)
   if (da>=0)!=(db>=0):
    result.append(a.lerp(b,da/(da-db)))
   if db>=0:
    result.append(b)
  return result

 def stripes(poly,axis,origin,pitch,normal):
  coords=[axis.dot(v) for v in poly]
  for i in range(ceil((min(coords)-origin-joint/2)/pitch),
                 floor((max(coords)-origin+joint/2)/pitch)+1):
   mid=origin+i*pitch
   strip=clip(clip(poly,axis,mid-joint/2,1),axis,mid+joint/2,-1)
   if len(strip)<3:continue
   # Face winding varies between shell and baked solids.
   for offset in (-.0005,.0005):
    faces.append(tuple(range(len(vertices),len(vertices)+len(strip))))
    vertices.extend(v+normal*offset for v in strip)

 sc.view_layers[0].update()
 up=Vector((0,0,1))
 for obj in list(sc.objects):
  if obj.type!="MESH":continue
  name=obj.name.split(".")[0]
  if not (name.startswith("wall") or name in {"counter","parapet","stair_back","stair_wall","stair_side","floor"}):continue
  vertices.clear()
  faces.clear()
  for tri in obj.data.loop_triangles:
   poly=[obj.matrix_world @ obj.data.vertices[i].co for i in tri.vertices]
   n=(poly[1]-poly[0]).cross(poly[2]-poly[0]).normalized()
   if name=="floor":
    for axis in (Vector((1,0,0)),Vector((0,1,0))):
     stripes(poly,axis,0,.45+joint,n)
   elif abs(n.z)<.001 and n.length>.99:
    stripes(poly,up,0,.15+joint,n)
    axis=up.cross(n).normalized()
    # Unroll the booth perimeter so grout wraps even around its bevel.
    origin=0
    if name=="counter":
     points=[br.b((x,0,z)) for x,z in next(t for t in s["architecture"]["steps"] if t["id"]=="counter")["points"]]
     distance=0
     for a,b in zip(points,points[1:]+points[:1]):
      direction=(b-a).normalized()
      if abs(direction.dot(axis))>.99999 and abs(n.dot(poly[0]-a))<.0001:
       axis=direction
       origin=axis.dot(a)-distance
       break
      distance+=(b-a).length
    stripes(poly,axis,origin,.15+joint,n)
  if faces:
   grout=br.mesh_object("guide_grout_"+obj.name,vertices,faces,br.material("joint",(.009,.011,.012)))
   grout.color=(.009,.011,.012,1)
   if "edge" in obj: grout["edge"]=list(obj["edge"])
 # security bank against rear wall and corner hazard band
 for j in range(3):
  for k in range(2):
   box((2.96,1.54+k*.23,.49+j*.28),(.12,.21,.26),(.04,.51,.7))
 box((2.15,1.53,.37),(.045,.8,.046),(.9,.6,.01))
 bpy.ops.mesh.primitive_cylinder_add(radius=.056,depth=.117,location=br.b((2.16,1.183,.61)))
 bpy.context.object.color=(.92,.88,.78,1)
 # same fixtures projected at both angles
 box((1.96,3.2,-4.03),(1.68,.34,.06),(.96,.93,.72))
 box((3.54,2.69,-4.51),(.09,.99,.67),(1,.32,.01))
 box((.14,2.69,-3.91),(.4,.42,.18),(.55,.53,.45))
 box((.14,1.52,-3.91),(.22,.32,.18),(.55,.53,.45))
 box((3.79,1.5,-3.94),(.085,3,.09),(.22,.14,.08))
 box((3.94,1.39,-3.43),(.02,.37,.31),(.85,.82,.71))
for c in s["cameras"]:
 sc.camera=br.camera(c)
 sc.render.filepath=str((out/("cam_"+c["id"]+".png")).resolve())
 bpy.ops.render.render(write_still=True)
