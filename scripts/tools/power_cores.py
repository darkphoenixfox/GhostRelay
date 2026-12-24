"""Run with blender -b --factory-startup --python scripts/tools/power_cores.py."""
import bpy, json, struct, sys
from pathlib import Path
from math import pi, sin, cos, tau
from mathutils import Matrix
ROOT=Path(__file__).resolve().parents[2]
KIT=ROOT/"scripts/room_art"
sys.path.insert(0,str(KIT))
from geometry import box, pipe, mat, loc

bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
iron=mat("Graphite",(.064,.091,.108),.36,.6)
silver=mat("Machined nickel",(.47,.52,.52),.28,.73)
gold=mat("Copper",(.67,.293,.074),.29,.62)
rubber=mat("Rubber",(.013,.021,.027),.57)
arc=mat("Plasma",(.015,.68,.94),.21,0,1.9)
red=mat("Vacant",(.96,.025,.004),.26,0,2.1)
green=mat("Lift online",(.03,.94,.33),.25,0,2)
white=mat("Lettering",(.8,.83,.76),.35,0,.25)

def legend(x,z,h,text,size,m):
    bpy.ops.object.text_add(location=loc(x,z,h),rotation=(pi/2,0,0))
    ob=bpy.context.object
    ob.data.body=text
    ob.data.align_x='CENTER'
    ob.data.align_y='CENTER'
    ob.data.size=size
    ob.data.materials.append(m)
    bpy.ops.object.convert(target="MESH")

def combine(name):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in list(sc.objects):
        if obj.get("done"):
            continue
        obj.select_set(True)
        bpy.context.view_layer.objects.active=obj
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    obj=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.name=name
    obj["done"]=True
    return obj

def export(path):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=False,
                              use_selection=True,export_yup=True)

bpy.ops.import_scene.gltf(filepath=str(KIT/"library/power_core.glb"))
for obj in list(sc.objects):
    obj.data.materials.clear()
    obj.data.materials.append(arc if obj.name=="cell" else gold if obj.name.startswith(("rim","plug")) else iron)
for sign in (-1,1):
    for i in range(12):
        a=tau*i/12
        x,z=.058*cos(a),.058*sin(a)
        pipe((x,z,sign*.172),(x,z,sign*.177),.004,silver)
    for h in (.097,.16):
        pipe((0,0,sign*h),(0,0,sign*(h+.006)),.0725,silver)
    pipe((0,0,sign*.194),(0,0,sign*.196),.032,rubber)
    pipe((0,0,sign*.196),(0,0,sign*.197),.018,arc)
for i in range(7):
    pipe((0,0,-.076+i*.024),(0,0,-.069+i*.024),.049,iron)
box(0,.061,-.044,.069,.014,.088,iron)
legend(0,.069,.014,"B4",.032,white)
for i in range(3):
    box(0,.07,-.029+i*.009,.046,.002,.004,arc)
cell=combine("PowerCore")
# Open service hatch, edge seals and a separate indicator for each live socket.
box(0,-.066,.64,.795,.195,1.15,iron,.036)
box(0,.038,.69,.741,.023,1.05,silver,.02)
box(0,.054,.709,.697,.023,1.01,rubber,.015)
for sign in (-1,1):
    box(sign*.373,.073,.705,.034,.14,1.03,iron)
    for j in range(8):
        pipe((sign*.374,.14,.759+j*.129),(sign*.374,.149,.759+j*.129),.009,silver)
    for i in range(2):
        pipe((sign*(.09+.069*i),-.07,.01),(sign*(.09+.069*i),-.07,.66),.027,iron)
box(0,.085,1.539,.64,.054,.134,iron)
legend(0,.116,1.607,"CORE   /   ARRAY",.057,white)
legend(-.04,.086,.801,"STAIRWELL  LIFT",.042,white)
box(.252,.09,.778,.078,.016,.047,red)
for i,x in enumerate((-.224,0,.224)):
    box(x,.063,.87,.198,.032,.641,iron,.014)
    box(x,.085,.942,.178,.018,.5,rubber)
    for h in (.936,1.4):
        box(x,.127,h,.169,.102,.056,silver)
        box(x,.164,h+.012,.145,.05,.031,gold)
    for sign in (-1,1):
        box(x+sign*.087,.099,1.026,.007,.012,.34,silver)
    box(x,.115,1.461,.128,.018,.018,red)
    legend(x,.127,.902,"0"+str(i+1),.039,white)
for h in (.78,1.51):
    pipe((.404,.091,h),(.404,.091,h+.155),.034,silver)
box(.697,.088,.705,.54,.046,1.035,iron,.016)
box(.697,.118,.74,.49,.023,.96,silver)
box(.697,.139,.784,.433,.017,.868,iron)
legend(.695,.151,1.528,"WARNING",.066,gold)
legend(.695,.151,1.436,"HIGH VOLTAGE",.047,white)
for i in range(9):
    stripe=box(.495+i*.05,.15,.82,.024,.004,.079,gold,.001)
    # Rotate about the centre of each stripe.
    stripe.data.transform(Matrix.Translation((- .495-i*.05,0,-.86)))
    stripe.location=(.495+i*.05,0,.86)
    stripe.rotation_euler.y=.43
for h in (.97,1.36):
    box(.696,.151,h,.354,.009,.009,silver)
for i in range(3):
    x=.587+i*.11
    box(x,.151,1.12,.063,.008,.103,silver)
    box(x,.157,1.133,.045,.006,.077,iron)
    box(x,.152,1.221,.009,.008,.064,gold)
    legend(x,.158,1.07,"0"+str(i+1),.038,white)
box(.697,.152,1.284,.227,.008,.009,gold)
legend(.697,.158,1.323,"B4  BUS",.033,white)
combine("Array")
for i,x in enumerate((-.224,0,.224)):
    ob=cell.copy()
    sc.collection.objects.link(ob)
    ob.name="Slot"+str(i)
    ob.location=loc(x,.166,1.196)
    box(x,.131,1.458,.132,.014,.025,arc)
    if i==2:
        box(.252,.105,.776,.081,.017,.052,green)
    combine("Status"+str(i))
bpy.data.objects.remove(cell,do_unlink=True)
out=ROOT/"assets/models/props/power_array.glb"
export(out)

# Encode three absolute stage poses so skipping to the end also restores a save.
data=out.read_bytes()
n=struct.unpack_from("<I",data,12)[0]
doc=json.loads(data[20:20+n])
blob=bytearray(data[28+n:])
def keys(values,kind,count):
    off=len(blob)
    blob.extend(struct.pack("<%df"%len(values),*values))
    doc["bufferViews"].append(dict(buffer=0,byteOffset=off,byteLength=len(blob)-off))
    acc=dict(bufferView=len(doc["bufferViews"])-1,componentType=5126,count=count,type=kind)
    if kind=="SCALAR":
        acc.update(min=[min(values)],max=[max(values)])
    doc["accessors"].append(acc)
    return len(doc["accessors"])-1

time=keys([0,.1,.2],"SCALAR",3)
hidden=[.0001]*3
shown=[1]*3
doc["animations"]=[]
for stage,name in enumerate(["one","two","live"]):
    channels=[]
    samplers=[]
    for j,node in enumerate(doc["nodes"]):
        if not node["name"].startswith(("Slot","Status")):
            continue
        i=int(node["name"][-1])
        node["scale"]=hidden
        track=(shown if i<stage else hidden)+(shown if i<=stage else hidden)*2
        channels.append(dict(sampler=len(samplers),target=dict(node=j,path="scale")))
        samplers.append(dict(input=time,output=keys(track,"VEC3",3),interpolation="STEP"))
    doc["animations"].append(dict(name=name,channels=channels,samplers=samplers))
doc["buffers"][0]["byteLength"]=len(blob)
raw=json.dumps(doc,separators=(',',':')).encode()
raw+=b' '*(-len(raw)%4)
out.write_bytes(struct.pack("<4sIII4s",b"glTF",2,28+len(raw)+len(blob),len(raw),b"JSON")+raw+
                struct.pack("<I4s",len(blob),b"BIN\0")+blob)
