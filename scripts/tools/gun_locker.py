"""Blender finishing pass for the Forma sidearm case. See assets/CREDITS.md."""
from pathlib import Path
from math import sin, cos, pi
import bpy
from mathutils import Matrix, Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
ops = bpy.ops
ops.import_scene.gltf(filepath=str(Path("assets/source/locker_shell.glb").resolve()))
objects = bpy.data.objects
atlas = bpy.data.images.load(str(Path("scripts/room_art/library/lz_surface.png").resolve()))

def finish(name, rgb, metal=.5, rough=.35, glow=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*rgb,1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if glow:
        b.inputs["Emission Color"].default_value = (*rgb,1)
        b.inputs["Emission Strength"].default_value = glow
    return m

alloy = finish("Brushed housing",(.3,.4,.5),.64)
tex = alloy.node_tree.nodes.new("ShaderNodeTexImage")
tex.image = atlas
alloy.node_tree.links.new(tex.outputs[0],alloy.node_tree.nodes.get("Principled BSDF").inputs[0])
rubber = finish("Gasket",(.012,.017,.024),0,.76)
steel = finish("Machined chamfer",(.38,.47,.54),.78,.27)
navy = finish("Blued metal",(.036,.073,.11))
foam = finish("EVA",(.19,.26,.31),0,.85)
led = finish("RF",(.015,.65,1),0,.2,2)
amber = finish("Release",(.95,.29,.035),.35)
glass = finish("Cobalt safety glass",(.009,.17,.48),.08,.17,.09)
glass.node_tree.nodes.get("Principled BSDF").inputs["Alpha"].default_value = .19
glass.surface_render_method = 'BLENDED'
glass.use_backface_culling = True
top = []
def dress(o, mat, bevel=0, moving=False):
    o.data.materials.clear()
    o.data.materials.append(mat)
    if bevel:
        b = o.modifiers.new('Milled edge','BEVEL')
        b.width = bevel
        b.segments = 2
        b.harden_normals = True
    if moving: top.append(o)
    return o

for name, m in [('base',alloy),('insert',foam),('lid',alloy),('window',glass)]:
    o = objects[name]
    if m in (alloy,foam):
        if m == foam:
            layer=foam.node_tree.nodes.new('ShaderNodeTexImage')
            layer.image=atlas
            foam.node_tree.links.new(layer.outputs[0],foam.node_tree.nodes.get('Principled BSDF').inputs[0])
        uv = o.data.uv_layers.new()
        for f in o.data.polygons:
            axes = sorted(range(3),key=lambda j: abs(f.normal[j]))[:2]
            for i in f.loop_indices:
                p = o.data.vertices[o.data.loops[i].vertex_index].co
                uv.data[i].uv = ((.25 if m==foam else .75)+p[axes[0]]*.64,.25+p[axes[1]]*.64)
    dress(o,m,.002 if m!=glass else 0,name in ['lid','window'])

def box(x,y,z,w,d,h,m,r=.002,lid=False,a=0):
    ops.mesh.primitive_cube_add(size=1, location=(x,y,z))
    o=bpy.context.object
    o.data.transform(Matrix.Diagonal((w,d,h,1)))
    o.rotation_euler.z=a
    return dress(o,m,r,lid)

def pin(x,y,z,r,h,m,axis='z',lid=False,n=16):
    ops.mesh.primitive_cylinder_add(vertices=n,radius=r,depth=h,location=(x,y,z),
        rotation=(pi/2 if axis=='y' else 0,pi/2 if axis=='x' else 0,0))
    return dress(bpy.context.object,m,.0006,lid)

# Glass front, illuminated lower channel and protected rear hinge.
box(0,-.196,.116,.552,.007,.062,glass,0,True)
box(0,.195,.116,.55,.026,.062,navy)
for s in [-1,1]:
    box(s*.317,0,.116,.034,.327,.06,navy)
    box(s*.319,0,.116,.039,.266,.045,rubber)
    for i in range(10):
        box(s*.34,(i-4.5)*.026,.116,.012,.013,.047,steel)
    for t in [-1,1]:
        x,y=s*.301,t*.176
        box(x,y,.012,.077,.068,.024,rubber,.007)
        box(x,y,.114,.065,.044,.069,navy,.006,False,-s*t*pi/4)
        box(x,y,.171,.067,.048,.014,steel,.004,True,-s*t*pi/4)
        pin(x,y,.18,.009,.005,rubber,'z',True,6)
        box(x,y,.183,.011,.002,.001,steel,0,True)
    pin(s*.193,.212,.149,.022,.146,rubber,'x')
    for j in [-1,0,1]:
        pin(s*.193+j*.046,.212,.149,.024,.041,steel,'x',j==0)
    box(s*.193,.193,.173,.041,.045,.009,navy,.002,True)
    box(s*.196,-.209,.057,.177,.019,.042,navy)
    box(s*.196,-.22,.058,.143,.005,.009,led)
    for j in [-1,1]:
        pin(s*.196+j*.08,-.219,.058,.005,.005,steel,'y',False,6)
    box(s*.144,-.189,.175,.206,.013,.003,rubber,.001,True)
    box(s*.144,-.189,.177,.188,.005,.002,led,0,True)
    box(s*.27,0,.077,.036,.29,.013,navy)
    for j in range(8):
        box(s*.27,(j-3.5)*.034,.085,.029,.018,.006,steel)
    box(s*.232,0,.075,.005,.284,.006,led)
# Fitted insert. Local x points towards -Z in the room.
for x,y,w,d in [(-.061,.12,.23,.015),(-.061,-.053,.23,.015),(-.178,.03,.013,.15),(.057,.03,.013,.15)]:
    box(x,y,.077,w,d,.012,rubber)
for i in range(11):
    box(-.061,(i-5)*.014+.033,.072,.202,.012,.002,navy,.0006)
for i in range(2):
    box(-.133+i*.082,-.008,.079,.06,.062,.015,rubber,.005)
for i in range(7):
    box(.153,(i-3)*.035,.076,.085,.021,.01,navy)
    box(.184,(i-3)*.035,.082,.009,.02,.004,amber)
box(0,-.216,.066,.148,.037,.093,rubber,.008)
box(0,-.239,.066,.129,.015,.077,steel,.005)
box(0,-.248,.066,.113,.008,.066,navy)
for i in [-1,1]:
    box(i*.071,-.219,.116,.018,.036,.097,amber,.003,True)
    box(i*.071,-.216,.164,.023,.042,.019,steel,.003,True)
    pin(i*.071,-.239,.148,.005,.006,rubber,'y',True,6)
pin(-.028,-.254,.066,.005,.005,led,'y')
for r in [.014,.026,.038]:
    for j in range(9):
        a=(j-4)*.16
        o=box(-.028+r*cos(a),-.254,.066+r*sin(a),.003,.003,r*.18,led,0)
        o.rotation_euler.y=-a
for j in range(3):
    box(.034,-.254,.049+j*.016,.02,.004,.006,steel if j else led,0)

# Etched equipment index and laser-cut serial bars on the fascia.
ops.object.text_add(location=(0,.192,.1745))
o=bpy.context.object
o.data.body="LZ   /   SECURITY      +      04"
o.data.size=.018
o.data.align_x='CENTER'
o.data.align_y='CENTER'
o.data.extrude=.0003
ops.object.convert(target='MESH')
dress(bpy.context.object,rubber,0,True)
for j in range(27):
    box(.316,j*.003-.04,.175,.024 if j%3 else .019,.0015,.001,rubber,0,True)
# Batch stationary and moving parts separately for export.
for moving in [False,True]:
    ops.object.select_all(action='DESELECT')
    parts=[o for o in objects if (o in top)==moving]
    for o in parts: o.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    ops.object.convert(target='MESH')
    ops.object.join()
    part=bpy.context.object
    part.name='Lid' if moving else 'Chassis'
    ops.object.transform_apply(location=True,rotation=True,scale=True)
for suffix in ['', '_open']:
    if suffix:
        h=Matrix.Translation((0,.212,.149))
        part.matrix_world=h @ Matrix.Rotation(-1.43,4,'X') @ h.inverted()
    ops.export_scene.gltf(filepath=str(Path('assets/models/items/gun_locker'+suffix+'.glb').resolve()),
        export_format='GLB',export_yup=True)

