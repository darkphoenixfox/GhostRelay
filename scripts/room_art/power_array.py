"""B4 power conversion plant. Stack coordinates local to the motor sockets."""
from math import sin, cos, pi, tau
from pathlib import Path
import bpy
from geometry import box, pipe, mat


def line(points, radius, finish):
    for a,b in zip(points,points[1:]):
        pipe(a,b,radius,finish)


def stack(w,d,H,steel,gun,black,copper,screen,red):
    from mathutils import Vector
    off=mat("Capacitor standby",(.013,.077,.102),.2,.38,.28)
    def drum(h,t,r,m):
        return pipe((0,0,h),(0,0,h+t),r,m)
    for h,t,r,m in [(0,.12,1.04,black),(.1,.12,1,steel),(.2,.62,.86,gun),
                    (.82,.33,.68,black),(1.14,1.52,.39,off),(2.65,.53,.62,gun),
                    (3.15,H-3.15,.74,black)]:
        obj=drum(h,t,r,m)
        if m==off:
            obj["powered_lamp"]=True
    bpy.ops.import_scene.gltf(filepath=str(Path(__file__).parent/"library/rotor.glb"))
    rotor=next(o for o in bpy.context.selected_objects if o.type=="MESH")
    rotor.data.materials.clear()
    rotor.data.materials.append(steel)
    bevel=rotor.modifiers.new("Machined flange","BEVEL")
    bevel.width=.008
    bevel.segments=2
    for j,h in enumerate((.87,1.29,2.54,3.04,H-.12)):
        ring=rotor if not j else rotor.copy()
        if j:
            bpy.context.scene.collection.objects.link(ring)
        ring.location=Vector((0,0,h))
    for h in (1.43,1.52,2.29,2.38):
        drum(h,.055,.5,copper)
    for i in range(12):
        a=tau*i/12
        def at(r,h):
            return (r*cos(a),r*sin(a),h)
        pipe(at(.54,1.31),at(.54,2.55),.033,steel)
        pipe(at(.89,.22),at(.89,.8),.05,black)
        if i%2==0:
            line([at(.6,1.14),at(.84,1.04),at(1.01,.8),at(1.01,.23)],.084,steel)
            for h in (.28,.72):
                pipe(at(1.01,h),at(1.01,h+.065),.112,gun)
            pipe(at(1.01,.4),at(1.01,.64),.09,red)["powered_lamp"]=True
        line([at(.69,2.74),at(.96,2.49),at(1.01,2.51),at(1.06,2.68),at(1.06,H-.1)],.038,black)
        pipe(at(.64,1.36),at(.64,1.42),.037,steel)
    box(.92,0,.24,.25,.63,.66,gun,.027)
    for j in range(7):
        box(1.05,0,.31+.044*j,.02,.47,.02,black)
    box(1.051,0,.73,.02,.39,.036,red)["powered_lamp"]=True


def services(s,steel,gun,black,copper,label,screen):
    alarm=mat("Trip lamp",(1,.037,.008),.25,0,4)
    white=mat("Service text",(.78,.82,.77),.43,0,.3)
    H=s["wall_h"]
    for side in (-1,1):
        z=side*4.5
        for j in range(4):
            h=2.76+j*.216
            pipe((-3.5,z-side*.29,h),(3.45,z-side*.29,h),.086,steel if j%2 else black)
            for x in (-1.25,0,1.25,2.54):
                pipe((x,z-side*.29,h),(x+.07,z-side*.29,h),.11,gun)
        for x in (-.97,2.94):
            box(x,z-side*.16,.01,.16,.28,2.74,gun)
            for j in range(3):
                pipe((x-.15+j*.15,z-side*.24,.06),(x-.15+j*.15,z-side*.24,2.77),.042,steel)
        for j in range(3 if side==1 else 0):
            x=-1.05+j*.25
            pipe((x,-4.39,H-.33),(x,4.39,H-.33),.095,gun)
        for j in range(4):
            def cable(t):
                return (-2.44+3.46*t,side*(3.25-j*.13),H-.16-(.49+j*.118)*sin(pi*t))
            line([cable(k/20) for k in range(21)],.024+j*.004,black)
        box(-1.23,side*2.39,2.13,.37,.31,.32,gun,.03)
        line([(-1.23,side*2.39,2.38),(-1.23,side*2.39,2.8),(-1.85,side*2.83,2.95)],.063,steel)
        box(-1.03,side*2.39,2.16,.06,.22,.24,alarm)["powered_lamp"]=True
        for j in range(4):
            box(-.986,side*2.39,2.17+j*.07,.026,.26,.012,black)
    # Recessed floor service trench, kept flush along the patrol route.
    for sign in (-1,1):
        z=sign*2.15+.23
        box(.626,z,.002,.96,2.93,.006,black)
        for i in range(45):
            box(.626,z+(i-22)*.064,.009,.92,.026,.007,gun,.002)
        for j in (-.47,-.22,.22,.47):
            box(.626+j,z,.014,.024,2.93,.006,steel)
    for x in (-.31,.45,1.21,1.97):
        box(x,-4.29,1.02,.739,.091,.97,gun,.02)
        for y in (1.1,1.55):
            screen(x,-4.23,y)
    col=next(p for p in s["props"] if p["name"]=="array_column")
    x,_,z=col["pos"]
    x-=col["size"][0]/2
    box(x-.12,z,1.89,.12,1.02,.37,gun,.014)
    for h,title,size in [(2.14,"MAIN POWER ARRAY",.082),(2,"B4  /  THREE CORES",.062)]:
        label(x-.185,z,h,title,size,white).rotation_euler.z=-pi/2
    for dz in (-.45,.45):
        pipe((x-.1,z+dz,.04),(x-.1,z+dz,1.88),.042,black)
    box(x-.27,z,2.35,.53,.88,.13,gun)
    box(x-.39,z,2.328,.25,.68,.025,mat("Inspection",(.52,.8,1),.3,0,3))
    # Live cable break and the grounded return.
    for i in range(3):
        line([(-1.81,2.68,.75),(-1.22,2.48,.65),(-.98,2.46+i*.042,.47)],.024,black)
        line([(-1.92,-2.36+i*.05,.56),(-1.39,-1.75,.04),(-.56,-2+i*.08,.038),
              (-.36,-1.16+i*.1,.04),(-.39-i*.09,-.61,.23)],.021,black)


def wall_bay(tag,length,fascia,label,steel,gun,black,copper,white):
    if tag=="North":
        return
    for j in range(3):
        h=2.67+.19*j
        pipe((-length/2,.165,h),(length/2,.165,h),.071,steel if j==1 else black)
    for i in range(-3,4):
        x=i*1.14
        if abs(x)+.56>length/2 or (tag=="East" and abs(x)<1.6):
            continue
        if tag=="South" and x<-1.7:
            continue
        box(x-.55,.09,0,.089,.16,3.32,gun)
        for h in (.28,1.3,2.38,2.84):
            box(x-.55,.18,h,.139,.135,.079,steel)
        fascia(x,.027,.69,1.035,1.18,gun,steel)
        fascia(x,.027,1.89,1.035,1.11,gun,steel)
        if i%2:
            for k in range(9):
                box(x,.119,.44+k*.064,.76,.072,.036,black)
            for k in range(4):
                pipe((x-.3+k*.18,.161,1.38),(x-.3+k*.18,.161,2.39),.045,copper if k==1 else steel)
        else:
            label(x,.131,1.98,"HV  /  %02d"%(4+i),.126,white)
            for k in range(7):
                box(x,.114,1.51+k*.04,.7,.027,.018,black)
            box(x,.105,.76,.46,.085,.19,black)
            box(x,.154,.83,.31,.02,.042,copper)

