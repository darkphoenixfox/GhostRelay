"""Postmortem stations. All coordinates in room metres, x/z/height."""
from math import sin, cos, pi, exp
from geometry import box, mat, make, loc, pipe
from pathlib import Path
import bpy
from mathutils import Matrix


def manipulator(rail, z, ceiling, side, tip, steel, dark, rubber, alert):
    """Rail carriage, parallel links, hydraulic return and interchangeable head."""
    x, h = tip
    enamel = mat("Surgical enamel", (.52,.56,.52), .37, .16, bump=.0003)
    box(rail, z, ceiling-.27, .29, .32, .13, dark, .018)
    box(rail, z, ceiling-.24, .31, .23, .046, steel)
    joints = [(rail, ceiling-.3), (rail-.56*side, ceiling-.54),
              (x+.49*side, h+.375), (x, h+.068)]
    for i, ((a,b),(c,d)) in enumerate(zip(joints, joints[1:])):
        for offset in (-.052,.052):
            pipe((a,z+offset,b),(c,z+offset,d),.039, enamel if i!=1 else steel)
        pipe((a,z,b),(c,z,d),.022,steel)
        # A slack cable follows the links on the outside of each elbow.
        def line(t):
            return (a+(c-a)*t, z+.105*side, b+(d-b)*t-.14*sin(pi*t))
        for k in range(16):
            pipe(line(k/16),line((k+1)/16),.011,rubber)
    for a,b in joints:
        for r,l,m in [(.092,.091,dark),(.071,.102,enamel),(.048,.11,rubber),(.02,.116,steel)]:
            pipe((a,z-l,b),(a,z+l,b),r,m)
    pipe((x,z-.118,h+.068),(x,z+.118,h+.068),.012,alert)
    bpy.ops.import_scene.gltf(filepath=str(Path(__file__).parent/"library/retractor.glb"))
    pose = Matrix.Translation(loc(x,z,h+.068)) @ Matrix.Rotation(.4*side,4,"Y") @ Matrix.Translation((0,0,-.068))
    for obj in bpy.context.selected_objects:
        if obj.type != "MESH":
            continue
        obj.matrix_world = pose @ obj.matrix_world
        obj.data.materials.clear()
        obj.data.materials.append({"drive":dark,"signal":alert,"axle":rubber}.get(obj.name.split(".")[0],steel))
        edge = obj.modifiers.new("Ground edge","BEVEL")
        edge.width, edge.segments = .002, 2


def covered(x, z, h, vinyl):
    # Cross-sections from crown to toes. The bag falls to the pan on both sides.
    sections = [(-.93,.01),(-.86,.18),(-.79,.215),(-.71,.19),(-.63,.12),
                (-.53,.22),(-.39,.27),(-.28,.25),(-.08,.18),(.08,.19),
                (.29,.15),(.47,.13),(.67,.085),(.81,.196),(.88,.14),(.93,.01)]
    verts, faces = [], []
    for i in range(151):
        v = -.93+1.86*i/150
        a,b = next((a,b) for a,b in zip(sections,sections[1:]) if v<=b[0]+1e-6)
        k = (v-a[0])/(b[0]-a[0])
        rise = a[1]+(b[1]-a[1])*k*k*(3-2*k)
        width = .30+.043*cos(4*v+1)+.012*sin(v*23)
        for j in range(81):
            u = (j-40)/40
            mid = abs(u+.048*sin(6*v))
            spread = .49+.3*exp(-((v+.32)/.44)**2)-.24*exp(-((v+.77)/.14)**2)
            profile = exp(-(mid/spread)**3)
            if v>.08:
                profile *= 1-min(1,(v-.08)*2)*.43*exp(-(u/.15)**2)
            fold = sin(38*v+15*mid+3*sin(6*v))+ .44*sin(61*u+20*v)+.28*cos(103*v-33*u)
            height = .009+max(0,rise*profile+.006*fold*(.4+mid)+.004*cos(28*u+4*sin(11*v)))
            verts.append(loc(x+width*u,z+v,h+height))
            n=len(verts)-1
            if i and j:
                faces.append((n-82,n-1,n,n-81))
    bag=make("Sealed transfer shroud",verts,faces,vinyl,0)
    for face in bag.data.polygons:
        face.use_smooth=True
    bag.modifiers.new("Rolled edge","SOLIDIFY").thickness=.006
    seam=mat("Heat seal",(.008,.013,.012),.41)
    for i in range(150):
        a,b=verts[i*81+40],verts[(i+1)*81+40]
        pipe((a[0],-a[1],a[2]+.003),(b[0],-b[1],b[2]+.003),.006,seam)
    tag=mat("Identification card",(.69,.61,.42),.63)
    box(x+.35,z-.55,h+.007,.108,.174,.003,tag,.001)
    for i in range(17):
        box(x+.31+.005*i,z-.59,h+.011,.001+i%3*.001,.044,.001,seam,0)
    for i in range(4):
        box(x+.35,z-.54+i*.016,h+.011,.076,.002,.001,seam,0)


def dress(s, props, steel, dark, black, label, screen):
    rubber=mat("Drain hose",(.012,.017,.017),.47)
    vinyl=mat("Mortuary vinyl",(.028,.044,.043),.55,.015,bump=.00035)
    lens=mat("Opal surgical glass",(.8,1,.91),.22,0,4)
    alert=mat("Cell fault",(.98,.05,.009),.3,0,3)
    ice=mat("Cold chain",(.12,.67,.91),.3,0,2)
    H=s["wall_h"]
    lights={p.get("name"):p["pos"] for p in s["lights"]}
    for i in (1,2):
        table=props[f"table_{i}"]
        x,y,z=table["pos"]
        h=y+table["size"][1]
        if i==1:
            covered(x,z,h,vinyl)
        side=1 if i==1 else -1
        # Stainless floor channel and removable anti-slip grille.
        box(x+.64*side,z,.001,.169,1.77,.003,steel)
        box(x+.64*side,z,.004,.144,1.73,.002,black)
        for j in range(48):
            box(x+.64*side,z+(j-23.5)*.036,.006,.15,.012,.003,dark,.001)
        for j in range(2):
            def hose(t):
                return (x+side*(.45+.19*sin(pi*t)), z-.55+.55*t+.09*j,
                        h-.12-(.51-.1*j)*sin(pi*t))
            for k in range(20):
                pipe(hose(k/20),hose((k+1)/20),.014-.004*j,rubber)
        source=lights.get(f"postmortem_{i}")
        if not source:
            continue
        a,b,c=source
        b+=.18
        rail=a+side*.86
        # Park the south tool higher so camera A sees the fuse interaction.
        manipulator(rail, c-.72*side, H, side, (x+.28, 1.75) if i==1 else (x+.25, 2.17),
                    steel, dark, rubber, alert)
        for offset in (-.075,.075):
            box(rail+offset,c,H-.16,.045,2.38,.085,dark)
            box(rail+offset,c,H-.17,.057,2.38,.015,steel)
        for dz in (-1,0,1):
            box(rail,c+dz,H-.09,.21,.08,.09,steel)
        box(rail,c,H-.25,.25,.32,.11,dark,.015)
        joints=[(rail,c,H-.27),(a+.32*side,c,H-.56),(a,c,b+.21)]
        for p,q in zip(joints,joints[1:]):
            for d in (-.047,.047):
                pipe((p[0],c+d,p[2]),(q[0],c+d,q[2]),.029,steel)
            pipe(p,q,.017,rubber)
        for u,v,w in joints:
            for r,l,m in [(.084,.082,dark),(.059,.09,steel),(.027,.095,black)]:
                pipe((u,v-l,w),(u,v+l,w),r,m)
        for low,high,r,m in [(.11,.21,.041,dark),(.08,.12,.12,steel),(.026,.09,.18,dark),
                             (0,.036,.217,steel),(-.014,.002,.2,rubber),(-.02,-.013,.177,lens)]:
            pipe((a,c,b+low),(a,c,b+high),r,m)
        for j in range(12):
            t=j*pi/6
            pipe((a+.18*cos(t),c+.18*sin(t),b+.04),(a+.18*cos(t),c+.18*sin(t),b+.07),.011,steel)
    for j in range(1,5):
        x,y,z=props[f"drawer_{j}"]["pos"]
        x+=.19
        box(x,z,2.12,.14,.83,.082,dark)
        box(x+.071,z,2.14,.015,.52,.028,alert if j==3 else ice)
        for k in range(6):
            box(x+.073,z+.29+k*.018,2.135,.018,.009,.05,black,.001)

    # Wall mounted case register above the cart, clear of the playable floor.
    amber=mat("Register phosphor",(.97,.45,.097),.31,0,1.5)
    x,z=1.48,min(p[1] for p in s["floor"])+.16
    box(x,z,1.08,1.65,.14,.93,dark,.026)
    for dx in (-.39,.39):
        box(x+dx,z+.073,1.14,.73,.027,.75,black)
        screen(x+dx,z+.091,1.51)
        label(x+dx,z+.095,1.435,"B4  /  PATHOLOGY" if dx<0 else "C-03   /   FAULT",.065,ice if dx<0 else amber)
        for k in range(5):
            box(x+dx-.09,z+.094,1.19+k*.043,.32+.1*sin(k*7+dx),.004,.008,ice if dx<0 else amber)
            box(x+dx+.234,z+.094,1.19+k*.043,.09,.004,.012,dark if k%2 else amber)
    for dx in (-.68,-.58,.65):
        pipe((x+dx,z,2),(x+dx,z,H-.18),.026,black)
